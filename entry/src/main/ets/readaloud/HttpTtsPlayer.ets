import { media } from '@kit.MediaKit';
import { audio } from '@kit.AudioKit';
import { fileIo as fs } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { BusinessError } from '@kit.BasicServicesKit';
import { HttpTts } from '../model/HttpTts';
import { ReadAloudVoice } from '../model/ReadAloudVoice';
import { md5Hex32 } from '../data/security/BackupCrypto';
import { BookRepository } from '../data/repository/BookRepository';
import { ReadAloudAudioRepository } from '../data/repository/ReadAloudAudioRepository';
import { coerceReadAloudSpeed, readAloudPlaybackRate } from './PlaybackTimer';
import { VoiceEffectStore } from '../reader/cast/VoiceEffectStore';
import { transformToWav as transformAudioPitch } from 'liblegadosonic.so';
import { HttpTtsEmotionMapper, HTTP_TTS_EMOTION_VERSION } from './HttpTtsEmotionMapper';
import { HttpTtsLoginStore, HttpTtsLoginState } from './HttpTtsLoginStore';
import { TtsCacheTextIndex } from './TtsCacheTextIndex';
import {
  AnalyzeUrl, BookSource, BookSourceStageWebRuntime, HttpClient, HttpBinaryResponse, HttpRequest,
  JsRuntime, SourceRuntimeStage, StageWebRuntimeRequest
} from '@legado/sourceengine';
import { appContainer } from '../di/AppContainer';
import { Strings } from '../lib/Strings';

/**
 * 批8：HTTP 朗读源的合成与播放（对齐上游 HttpTtsAudioSynthesizer + AVPlayer）。
 *
 * 与系统 TTS 的关键差异：
 * - 系统 TTS 的 speak 只能吃文本、且无调速；HTTP 源返回的是音频字节，
 *   本类把每段的音频下载到 cacheDir 临时文件，用 AVPlayer(fdSrc) 播放。
 * - 只有这里真生效：ttsSpeechRate(0..80) 经 (speed + 5) / 10 换成实际倍率，交给
 *   AVPlayer.setPlaybackRate 连续调速（上游 HttpReadAloudService.kt:137-145 同一换算）。
 *   这是批5「系统朗读不支持调速，此设置用于 HTTP 朗读源」那句话的落点。
 *
 * URL 构建（对齐上游 HttpTtsAudioSynthesizer.openStream 构造的 AnalyzeUrl）：
 * - url 含 {{ }} 时走模板求值：用引擎 JsRuntime 注入上游那六个朗读变量
 *   （speakText / speakSpeed / currentToneID / currentSpeakerName /
 *   currentEmotionName / currentEmotionTag，见 AnalyzeUrl.kt:387-392），
 *   再 evalTemplate 求值。例：`?v={{currentToneID}}&t={{speakText}}`。
 * - url 不含 {{ }} 时按参数名拼：{url}?{textParam}={编码正文}&{speedParam}={speakSpeed}&{toneParam}={speakerId}；
 *   参数名为空串时不发该项；url 已含 ? 时用 & 追加。
 * - 请求头：`source.header` 支持 JSON 对象与按行 `k: v` 两种写法，解析后挂到独立的
 *   rcp 会话上（`SessionConfiguration.headers`，见 @hms.collaboration.rcp.d.ts:4481），
 *   对齐上游 `AnalyzeUrl.kt:148-156` 的 `source.getHeaderMap(...)` → `headerMap.putAll(it)`。
 * 抓取与登录校验（对齐上游 HttpTtsAudioSynthesizer.openStream）：
 * - 抓取改走引擎 `AnalyzeUrl.fetchBinary`——它内部完成 `@js:` 头规则求值、`url,{json}` 选项解析
 *   （method/body/headers）、Cookie 注入与登录头合并，比原先的 rcp 会话直连多了整条书源语义。
 * - `loginCheckJs` 用引擎的脚本宿主 `BookSourceStageWebRuntime` 跑：首次响应作为 seed 交给脚本的
 *   `result`，脚本里的 `java.ajax()` / `java.getResponse()` 经 binaryFetcher 真发请求，末尾返回的
 *   Response 取代原响应（上游 HttpTtsAudioSynthesizer.kt:100-106 同一语义）。`jsLib` 由宿主按
 *   上游口径拼在脚本头部执行（BookSourceStageWebRuntime.ts:1140-1143）。
 * - 登录态（loginHeader / loginInfo / variable）落在 HttpTtsLoginStore：TTS 源不是 LocalBookSource，
 *   走不到 BookSourceRuntimePersistenceImpl，只能自己存一份偏好。
 * - 响应校验照上游 HttpTtsAudioSynthesizer.kt:110-118：Content-Type 去掉 `;` 参数后命中
 *   `application/json`、`text/*`，或与源声明的 contentType 正则不符，都算合成失败。
 */
export interface HttpTtsSpeakCallbacks {
  onComplete: () => void;
  onError: (message: string) => void;
  /**
   * 可选：这一句音频 prepared 后上报总时长（毫秒）。
   * 上游 `HttpReadAloudService.kt:200` 的音效排期读的就是 `exoPlayer.duration`；
   * 拿不到时给 0，调度端按「立刻响」处理（上游 `C.TIME_UNSET || durationMs <= 0L`）。
   */
  onDuration?: (durationMs: number) => void;
}

/*
 * 音色目录：上游 `CloudTtsViewModel.kt:478-492 discoverVoices()` 的 ENGINE_HTTP 分支
 * **不拉任何远程目录**，只返回一条虚拟项「引擎默认音色」（`DEFAULT_ENGINE_VOICE_ID = "__engine_default__"`，
 * `CloudTtsViewModel.kt:1314`；文案 values-zh-rCN/strings.xml:3441）。
 * HTTP 源的真实音色只从导入的 `speakersJson` 同步（`SyncReadAloudVoicesUseCase`）。
 * 本地此前走自造约定 `{url}?catalog=1` 运行时拉目录，与上游不符，已删除；
 * 该占位项由 `pages/ReadAloudEnginePage.ets` 的 `discoverVoices()` 生成。
 */

export class HttpTtsPlayer {
  private static instance: HttpTtsPlayer | null = null;
  private player: media.AVPlayer | null = null;
  /** 单次合成的传输超时：上游 readTimeout 300 秒（HttpTtsAudioSynthesizer.kt:88）。 */
  private static readonly HTTP_TTS_TIMEOUT_MS: number = 300000;
  /** 单段音频上限 32MB，与引擎 HttpClient 的默认响应上限同量级。 */
  private static readonly HTTP_TTS_MAX_BYTES: number = 32 * 1024 * 1024;
  private tempFile: string = '';
  /** 变调后另存的临时 WAV；与 `tempFile` 分开记，两者都要清理。 */
  private pitchedFile: string = '';
  private tempIsCache: boolean = false;
  private currentFd: number = -1;
  private generation: number = 0;
  private callbacks: HttpTtsSpeakCallbacks | null = null;
  /**
   * 当前朗读的书标识（= `book.contentPath`），下载区按它分目录。
   * 上游从 `ReadBook.bookUrl` 直接取；本地没有全局当前书，由调用方在读起时设进来。
   */
  private bookUrl: string = '';
  /** 当前朗读的章名，下载区文件名第一段就是它的 md5（上游 `md5SpeakFileName`）。 */
  private bookChapterTitle: string = '';

  /** 设当前朗读的书标识（= `book.contentPath`），下载区按它分目录查。 */
  setBookUrl(bookUrl: string): void {
    this.bookUrl = bookUrl;
  }

  /** 设当前朗读的章名，供下载区文件名计算（与 `setBookUrl` 一起在读起时设）。 */
  setChapterTitle(chapterTitle: string): void {
    this.bookChapterTitle = chapterTitle;
  }

  /**
   * 设忽略音频焦点（上游 `ReadAloudSettings.ignoreAudioFocus`）。
   * 生效时点是每次建 AVPlayer 后、第一次 play 之前（`audioInterruptMode` 是动态属性，
   * 只能在 prepared/playing/paused/completed 状态写，且首次 play 前设才生效）。
   */
  setIgnoreAudioFocus(ignore: boolean): void {
    this.ignoreAudioFocus = ignore;
  }

  /**
   * 流式播放开关（上游 `readAloudSettings.streamReadAloudAudio`）。
   * 上游判据 `HttpReadAloudService.kt:438-439`：`streamReadAloudAudio && !hasFileSynthesisCue()`，
   * 后一半在本地天然成立——本类只在 HTTP 源路径上被调用，系统 TTS 与云引擎各自走自己的播放器。
   */
  setStreamReadAloud(enabled: boolean): void {
    this.streamReadAloud = enabled;
  }

  isStreamMode(): boolean {
    return this.streamReadAloud;
  }

  /** 当前这段播放器该用的中断模式；上游「忽略音频焦点」= 不与其它应用互相打断。 */
  private interruptMode(): audio.InterruptMode {
    return this.ignoreAudioFocus ? audio.InterruptMode.INDEPENDENT_MODE
      : audio.InterruptMode.SHARE_MODE;
  }

  /**
   * 挂音频焦点事件，逐条对齐上游 `BaseReadAloudService.kt:1568-1600 onAudioFocusChange`：
   * - `ignoreAudioFocus` 为真：整段不处理（上游同样先 `if (ReadConfig.ignoreAudioFocus) return`）；
   * - `INTERRUPT_HINT_PAUSE` / `INTERRUPT_HINT_MUTE` 对应 AUDIOFOCUS_LOSS_TRANSIENT：暂停并记下待续播；
   * - `INTERRUPT_HINT_STOP` 对应 AUDIOFOCUS_LOSS：暂停且不续播；
   * - `INTERRUPT_HINT_RESUME` / `INTERRUPT_HINT_UNMUTE` 对应 AUDIOFOCUS_GAIN：仅当之前是暂时丢失才续播；
   * - `INTERRUPT_HINT_DUCK` / `INTERRUPT_HINT_UNDUCK` 对应 AUDIOFOCUS_LOSS_TRANSIENT_CAN_DUCK：
   *   上游明确「不做处理」，本地同样不动（不走 MPVolume 压低音量）。
   *
   * `forceType` 是 `INTERRUPT_FORCE` 时系统已经代为暂停/压低，本地不再重复调 pause。
   */
  private attachAudioInterrupt(player: media.AVPlayer, generation: number): void {
    player.on('audioInterrupt', (event: audio.InterruptEvent): void => {
      if (generation !== this.generation) {
        return;
      }
      if (this.ignoreAudioFocus) {
        console.info('[HttpTts] 音频焦点变化：按设置忽略处理');
        return;
      }
      const forced = event.forceType === audio.InterruptForceType.INTERRUPT_FORCE;
      if (event.hintType === audio.InterruptHint.INTERRUPT_HINT_PAUSE
        || event.hintType === audio.InterruptHint.INTERRUPT_HINT_MUTE) {
        this.resumeOnFocusGain = true;
        if (!forced) {
          this.pauseByFocusLoss();
        }
        console.info('[HttpTts] 音频焦点暂时丢失，暂停朗读并等待恢复');
      } else if (event.hintType === audio.InterruptHint.INTERRUPT_HINT_STOP) {
        this.resumeOnFocusGain = false;
        if (!forced) {
          this.pauseByFocusLoss();
        }
        console.info('[HttpTts] 音频焦点丢失，暂停朗读且不自动恢复');
      } else if (event.hintType === audio.InterruptHint.INTERRUPT_HINT_RESUME
        || event.hintType === audio.InterruptHint.INTERRUPT_HINT_UNMUTE) {
        if (this.resumeOnFocusGain) {
          this.resumeOnFocusGain = false;
          this.resumeByFocusGain();
          console.info('[HttpTts] 音频焦点恢复，继续朗读');
        }
      }
    });
  }

  /** 焦点丢失时暂停；不改 `this.paused`，那是用户手动暂停的语义。 */
  private pauseByFocusLoss(): void {
    if (this.player === null) {
      return;
    }
    try {
      this.player.pause();
    } catch (error) {
      console.warn(`[HttpTts] 焦点丢失暂停失败: ${(error as BusinessError).message}`);
    }
  }

  /** 焦点恢复时续播（只对 INTERRUPT_HINT_PAUSE 的那一次，STOP 不恢复）。 */
  private resumeByFocusGain(): void {
    if (this.player === null) {
      return;
    }
    try {
      this.player.play();
    } catch (error) {
      console.warn(`[HttpTts] 焦点恢复续播失败: ${(error as BusinessError).message}`);
    }
  }
  private paused: boolean = false;
  /**
   * 忽略音频焦点（上游 `ReadAloudSettings.ignoreAudioFocus`，`readAloudAudioFocus` 的上游语义是
   * 「允许与其他应用同时播放音频」）。鸿蒙侧落到 AVPlayer 的 `audioInterruptMode`：
   * `SHARE_MODE`（默认，被其他应用打断）↔ `INDEPENDENT_MODE`（互不打断）。
   * 见 `@ohos.multimedia.media.d.ts:2960-2971` 与 `@ohos.multimedia.audio.d.ts:1583-1601`。
   */
  private ignoreAudioFocus: boolean = false;
  /**
   * 焦点丢失是「暂时性的、等会要续播」时为真（对齐上游 `BaseReadAloudService.kt:1590-1597`
   * 的 `needResumeOnAudioFocusGain`）：`INTERRUPT_HINT_PAUSE` / `INTERRUPT_HINT_MUTE` 置真，
   * `INTERRUPT_HINT_STOP` 置假（上游 AUDIOFOCUS_LOSS 分支不恢复）。
   */
  private resumeOnFocusGain: boolean = false;
  /** 最近一次 speak 的上下文，流式路径取登录态要用。 */
  private static currentContext: Context | null = null;
  /** 流式播放（边下边播）：为真时不经磁盘缓存，直接把 URL 交给 AVPlayer。 */
  private streamReadAloud: boolean = false;
  /** 当前这一段的段级变声器预设名（上游 cue.voiceEffect），供 applyRate 重算倍率。 */
  private currentEffect: string = '';
  /** 当前这一段所属角色 id（上游 cue.characterId）。 */
  private currentCharacterId: string = '';
  // 批9 9.1-2：并发限流 Map<sourceId, active> + 等待队列，上限 coerceIn(1,8)。
  private activeBySource: Map<number, number> = new Map();
  private waitQueue: Array<() => void> = [];
  // 批9 9.1-3：预合成——当前段播放时预下载下一段音频到缓存，键含源/语速/正文三要素。
  private audioCache: Map<string, string> = new Map();
  private preloadPending: string = '';

  static getInstance(): HttpTtsPlayer {
    if (HttpTtsPlayer.instance === null) {
      HttpTtsPlayer.instance = new HttpTtsPlayer();
    }
    return HttpTtsPlayer.instance;
  }

  /**
   * 实际播放倍率 = 朗读语速倍率 × 这一段变声器预设的语速倍率。
   *
   * 对齐上游 `HttpReadAloudService.kt:222-223` 的
   * `VoiceEffectAudio.parameters(cueEffect(index), globalPlaybackSpeed)`：
   * 先把 0..80 的档位换算成 (speed + 5) / 10 的倍率，再乘预设的 `speed` 并夹到
   * `[MIN_SPEED, MAX_SPEED]`（0.5..2），最后按 AVPlayer 的取值区间 [0.125, 8] 兜一次底。
   *
   * 音高（上游同一个 `PlaybackParameters.pitch`）在 AVPlayer 没有对应 API
   * （`@ohos.multimedia.media.d.ts` 只有 `setPlaybackRate`），只落语速。
   */
  private static playbackRateWithEffect(rate: number, effect: string,
    characterId: string): number {
    const base = (coerceReadAloudSpeed(rate) + 5) / 10;
    const preset = VoiceEffectStore.ofSpeech(
      effect.length > 0 ? effect : undefined,
      characterId.length > 0 ? characterId : undefined);
    const withEffect = VoiceEffectStore.speedOf(preset, base);
    return Math.max(0.125, Math.min(8, withEffect));
  }

  /**
   * 这一段要用的音高倍率 = 变声器预设的 `pitch`，夹到 [MIN_PITCH, MAX_PITCH]。
   *
   * 对齐上游 `VoiceEffectAudio.kt:144-145`
   * `PlaybackParameters(speedOf(preset, baseSpeed), pitchOf(preset))` 的第二个分量。
   * 上游由 Media3 内置的 Sonic 在解码链上实现，本地由自编 Sonic 离线变调实现
   * （AVPlayer 与 OHAudio 都只有变速、没有变调）。
   */
  private static pitchWithEffect(effect: string, characterId: string): number {
    const preset = VoiceEffectStore.ofSpeech(
      effect.length > 0 ? effect : undefined,
      characterId.length > 0 ? characterId : undefined);
    return VoiceEffectStore.pitchOf(preset);
  }

  /**
   * 把 `input` 的音频变调到 `pitch` 倍，写到 `output`。
   *
   * 音高约等于 1 时不做任何处理，直接返回空串表示「用原文件」——
   * 既省一次解码，也避免无谓的临时文件。
   */
  private static applyPitch(input: string, output: string, pitch: number): string {
    if (Math.abs(pitch - 1) < 0.001) {
      return '';
    }
    let code = 0;
    try {
      code = transformAudioPitch(input, output, pitch);
    } catch (error) {
      console.warn(`[HttpTts] 变调调用异常: ${(error as BusinessError).message}`);
      return '';
    }
    if (code !== 0) {
      // 变调失败不该让整段朗读失败：退回原音频，只是音高不生效。
      console.warn(`[HttpTts] 变调失败 code=${code}，改用原音频`);
      HttpTtsPlayer.safeUnlink(output);
      return '';
    }
    console.info(`[HttpTts] 变调完成 pitch=${pitch}`);
    return output;
  }

  /**
   * 合成缓存的源键，逐条对齐上游 `HttpTtsAudioSynthesizer.kt:150-159 httpTtsAudioCacheSourceKey`。
   *
   * 上游注释原文：「保留旧默认音色在默认合成语速下的离线缓存。」——旧默认音色
   * （`speakerId` 空、无情绪、源语速为 5 或缺省、情绪目录解析为空）直接退化成源 URL，
   * 这样升级后原来的缓存还能命中。
   *
   * 其余情况把**九个要素**全拼进键：音色 id / 音色 revision / 源 id / 音色 speakerId /
   * 情绪 / 情绪目录版本 / 情绪目录 JSON / 源语速 / 源 lastUpdateTime / 源 header /
   * 源 jsLib / 源 url。上游注释专门写了为什么要带音色与情绪：`currentToneID` 这些变量
   * 会拼进 URL，只认 URL 的话同一句换角色会命中上一句用别的音色合成好的缓存。
   */
  private static cacheSourceKey(source: HttpTts, voice: ReadAloudVoice | null,
    emotion: string): string {
    const speakerId = voice === null ? '' : voice.speakerId;
    const catalogJson = voice === null ? '' : voice.emotionCatalogJson;
    const sourceSpeed = source.speed === undefined ? 5 : source.speed;
    const catalog = HttpTtsEmotionMapper.parseCatalog(catalogJson);
    if (speakerId.length === 0 && emotion.length === 0 && sourceSpeed === 5 &&
      catalog.length === 0) {
      return source.url;
    }
    const voiceId = voice === null ? '' : voice.id;
    const revision = voice === null ? 0 : voice.revision;
    const header = source.header === undefined ? '' : source.header;
    const jsLib = source.jsLib === undefined ? '' : source.jsLib;
    return `http:${voiceId}:${revision}:${source.id}:${speakerId}:${emotion}:` +
      `${HTTP_TTS_EMOTION_VERSION}:${catalogJson}:${sourceSpeed}:${source.lastUpdateTime}:` +
      `${header}:${jsLib}:${source.url}`;
  }

  /**
   * 缓存 key = md5(源键 连字符 speechRate 连字符 正文)，对齐上游
   * `HttpReadAloudService.kt:1564-1573 md5SpeakFileName` 的第二个 md5（第一个是章名，
   * 本地不落章节级音频文件，只有单段缓存，所以不带章名）。
   */
  static cacheKey(source: HttpTts, voice: ReadAloudVoice | null, rate: number,
    text: string, emotion: string = ''): string {
    const sourceKey = HttpTtsPlayer.cacheSourceKey(source, voice, emotion);
    const speechRate = HttpTtsPlayer.speakSpeed(source) + rate;
    return md5Hex32(`${sourceKey}-|-${speechRate}-|-${text}`);
  }

  /**
   * 下载区文件名，逐字对齐上游 `HttpReadAloudService.kt:1564-1573 md5SpeakFileName`：
   * `md5Encode16(chapterTitle) + "_" + md5Encode16("$sourceKey-|-$speechRate-|-$content")`。
   *
   * 与 `cacheKey` 的差别是**多一段章名 md5**：上游朗读缓存按「章名 + 源键 + 语速 + 正文」
   * 命名，下载区沿用同一套名字，这样朗读时按同一个名字就能在下载区命中，
   * 不必再合成一遍（上游 `speakFileForPlay` 先认下载区、再认缓存）。
   *
   * `speechRate` 取 `speakSpeed(source) + rate`，与 `cacheKey` 同一个换算
   * （上游 `speechRate = speechRatePlay + 5`，本地 `speakSpeed` 已含 +5）。
   */
  static downloadFileName(chapterTitle: string, source: HttpTts | null,
    voice: ReadAloudVoice | null, rate: number, text: string, emotion: string = ''): string {
    const sourceKey = source === null ? '' : HttpTtsPlayer.cacheSourceKey(source, voice, emotion);
    const speechRate = source === null ? rate : HttpTtsPlayer.speakSpeed(source) + rate;
    const titlePart = appContainer().book.md5Encode16(chapterTitle);
    const bodyPart = md5Hex32(`${sourceKey}-|-${speechRate}-|-${text}`);
    return `${titlePart}_${bodyPart}`;
  }

  /**
   * 下载区里这一句的音频路径；没有就返回空串。
   * 对齐上游 `HttpReadAloudService.kt:1781 speakFileForPlay`：
   * `ReadAloudAudioStore.downloadedFile(bookUrl, name) ?: getSpeakFileAsMd5(name)` ——
   * **播放先认下载区、再认缓存**。听书下载过的句子直接播本地那份，不联网也不重新合成。
   */
  static downloadedAudio(context: Context, bookUrl: string, source: HttpTts | null,
    voice: ReadAloudVoice | null, rate: number, text: string, emotion: string = '',
    chapterTitle: string = ''): string {
    if (bookUrl.length === 0) {
      return '';
    }
    const fileName = HttpTtsPlayer.downloadFileName(chapterTitle, source, voice, rate, text, emotion);
    return appContainer().readAloudAudio.downloadedFile(context, bookUrl, fileName);
  }

  /** 跨章预合成落盘的文件路径（`ReadAloudPreSynthesizer` 写的同一个名字）。 */
  static preloadPath(context: Context, source: HttpTts, voice: ReadAloudVoice | null,
    rate: number, text: string, emotion: string = ''): string {
    return `${context.cacheDir}/legado_preload_${HttpTtsPlayer.cacheKey(source, voice, rate, text, emotion)}.audio`;
  }

  /**
   * 预合成目录里这一句的音频路径；没有就返回空串。
   *
   * 对齐上游 `HttpReadAloudService.kt:1781 speakFileForPlay` 的**第二个查找位**
   * （`getSpeakFileAsMd5`）——上游先认下载区、再认 ttsFolderPath，跨章预合成写的就是
   * ttsFolderPath。本地没有独立 ttsFolderPath，缓存目录里的 `legado_preload_` 文件
   * 就是它的等价物；不查这一处，预合成白做——产物永远不会被播到，每次还得重新合成。
   */
  static preloadedAudio(context: Context, source: HttpTts, voice: ReadAloudVoice | null,
    rate: number, text: string, emotion: string = ''): string {
    const path = HttpTtsPlayer.preloadPath(context, source, voice, rate, text, emotion);
    try {
      if (!fs.accessSync(path)) { return ''; }
      const stat = fs.statSync(path);
      if (stat.size <= 0) { return ''; }
      // 静音占位不算命中（上游 `hasSpeakFile` 同样把占位排除在外）。
      if (appContainer().readAloudAudio.isSilentPlaceholder(path)) { return ''; }
      return path;
    } catch (error) {
      return '';
    }
  }

  /** 并发上限：source.synthesisThreadCount 夹到 1..8（对齐上游 coerceIn(1,8)）。 */
  private static limitOf(source: HttpTts): number {
    const raw = source.synthesisThreadCount === undefined ? 1 : source.synthesisThreadCount;
    return Math.max(1, Math.min(8, raw));
  }

  /** 申请一个并发槽；满时入队等待，释放后 FIFO 放行。 */
  private acquire(source: HttpTts): Promise<void> {
    return new Promise<void>((resolve: () => void): void => {
      const id = source.id;
      const active = this.activeBySource.get(id) ?? 0;
      if (active < HttpTtsPlayer.limitOf(source)) {
        this.activeBySource.set(id, active + 1);
        resolve();
      } else {
        this.waitQueue.push((): void => {
          this.activeBySource.set(id, (this.activeBySource.get(id) ?? 0) + 1);
          resolve();
        });
      }
    });
  }

  /** 释放并发槽并唤醒队首（每段只调用一次，配合 generation 防重复释放）。 */
  private release(source: HttpTts): void {
    const id = source.id;
    const active = this.activeBySource.get(id) ?? 0;
    this.activeBySource.set(id, Math.max(0, active - 1));
    const next = this.waitQueue.shift();
    if (next !== undefined) {
      next();
    }
  }

  /** 批9 9.1-5：预合成下一段——后台下载并按三要素 key 缓存，念到时直接命中。 */
  preload(context: Context, source: HttpTts, voice: ReadAloudVoice | null,
    text: string, rate: number, emotion: string = ''): void {
    const key = HttpTtsPlayer.cacheKey(source, voice, rate, text, emotion);
    if (this.audioCache.has(key) || key === this.preloadPending) {
      return;
    }
    // 上游 `speakFileForPlay` 的同一优先级：下载区有这份音频就直接指过去，不再预合成。
    const downloaded = HttpTtsPlayer.downloadedAudio(context, this.bookUrl, source, voice, rate,
      text, emotion, this.bookChapterTitle);
    if (downloaded.length > 0) {
      this.audioCache.set(key, downloaded);
      return;
    }
    this.preloadPending = key;
    const url = HttpTtsPlayer.buildUrl(source, text, voice, emotion);
    const file = `${context.cacheDir}/legado_preload_${key}.audio`;
    HttpTtsPlayer.synthesizeTo(context, source, url, file).then((ok: boolean): void => {
      if (ok) {
        this.audioCache.set(key, file);
      } else {
        HttpTtsPlayer.safeUnlink(file);
      }
    }).catch((): void => {
      HttpTtsPlayer.safeUnlink(file);
    }).finally((): void => {
      if (this.preloadPending === key) {
        this.preloadPending = '';
      }
    });
  }

  /**
   * 合成一段音频到文件（预合成与正式合成共用）。
   * 返回 false 表示「按上游口径这次响应不是可用音频」，调用方按失败处理。
   */
  private static async synthesizeTo(context: Context, source: HttpTts,
    url: string, file: string): Promise<boolean> {
    const login = await HttpTtsLoginStore.load(context, source.id);
    const first = await HttpTtsPlayer.fetchAudio(source, login, url);
    const audio = await HttpTtsPlayer.applyLoginCheckJs(context, source, login, url, first);
    if (audio.statusCode < 200 || audio.statusCode >= 300) {
      return false;
    }
    if (HttpTtsPlayer.audioRejection(source, audio).length > 0) {
      return false;
    }
    if (audio.data.length === 0) {
      return false;
    }
    HttpTtsPlayer.writeBytes(file, audio.data);
    return true;
  }

  /**
   * 上游 `HttpTtsAudioSynthesizer.synthesize(voice, text, output)`：试听、实时、后台共用
   * 同一条「源 → 文件」路径。正式朗读走 speak（多一层并发槽、代次校验与 AVPlayer），
   * 试听只要一次落盘，所以单独公开这一层。
   * 失败时抛错，文案照上游：非 2xx 报状态码、Content-Type 不符报 `TTS服务器返回错误：…`、
   * 空音频报 `cloud_tts_no_audio`（上游 :608-610 的 HTTP 分支用的就是这条资源）。
   */
  static async synthesizeToFile(context: Context, source: HttpTts,
    voice: ReadAloudVoice | null, text: string, emotion: string, file: string): Promise<void> {
    const url = HttpTtsPlayer.buildUrl(source, text, voice, emotion);
    const login = await HttpTtsLoginStore.load(context, source.id);
    const first = await HttpTtsPlayer.fetchAudio(source, login, url);
    const audio = await HttpTtsPlayer.applyLoginCheckJs(context, source, login, url, first);
    if (audio.statusCode < 200 || audio.statusCode >= 300) {
      throw new Error(`合成失败（HTTP ${audio.statusCode}）`);
    }
    const rejected = HttpTtsPlayer.audioRejection(source, audio);
    if (rejected.length > 0) {
      throw new Error(rejected);
    }
    if (audio.data.length === 0) {
      throw new Error('云 TTS 没有返回有效音频');
    }
    // 上游 :51 的 `output.parentFile?.mkdirs()`：试听目录可能是第一次用。
    const slash = file.lastIndexOf('/');
    if (slash > 0) {
      const dir = file.substring(0, slash);
      if (!fs.accessSync(dir)) {
        // 上游 `File.mkdirs()` 递归建目录，多级父目录一次建全。
        fs.mkdirSync(dir, true);
      }
    }
    HttpTtsPlayer.writeBytes(file, audio.data);
    // 试听与预合成也走这条落盘路径，索引同样要写：上游
    // `HttpReadAloudService.kt:990/1249` 在实时与预合成两处都调 `writeTextIndexEntry`。
    TtsCacheTextIndex.put(context, HttpTtsPlayer.baseNameOf(file), text);
  }

  /** 缓存文件名去掉目录与扩展名（索引的键口径，与缓存管理页查表一致）。 */
  private static baseNameOf(path: string): string {
    const slash: number = path.lastIndexOf('/');
    const name: string = slash >= 0 ? path.substring(slash + 1) : path;
    const dot: number = name.lastIndexOf('.');
    return dot > 0 ? name.substring(0, dot) : name;
  }

  /**
   * 把一条 HTTP 朗读源映射成引擎的 BookSource，供 AnalyzeUrl 与脚本宿主使用。
   * 字段对齐上游 BaseSource：TTS 源没有真实站点，`bookSourceUrl` 只作身份与 Cookie 归属，
   * 用 `tts://<id>` 保证唯一；header/loginUrl/loginCheckJs/jsLib 逐字照搬。
   */
  private static engineSourceOf(source: HttpTts, login: HttpTtsLoginState): BookSource {
    const engine = new BookSource();
    engine.bookSourceUrl = `tts://${source.id}`;
    engine.bookSourceName = source.name;
    engine.bookSourceType = 1;
    engine.header = source.header === undefined ? '' : source.header;
    engine.loginUrl = source.loginUrl === undefined ? '' : source.loginUrl;
    engine.loginCheckJs = source.loginCheckJs === undefined ? '' : source.loginCheckJs;
    engine.jsLib = source.jsLib === undefined ? '' : source.jsLib;
    engine.loginHeader = login.loginHeader;
    engine.loginInfo = login.loginInfo;
    engine.variable = login.variable;
    engine.enabledCookieJar = source.enabledCookieJar !== false;
    return engine;
  }

  /**
   * 抓一次音频字节。走引擎 AnalyzeUrl.fetchBinary：`@js:` 头规则、`url,{json}` 选项
   * （method/body/headers）、Cookie 与登录头都在里面统一处理，对齐上游 analyzeUrl()。
   * `trustSourceAuthoredUrl()` 让登录头也发到 TTS 主机——地址是源作者写的，与上游
   * `hasLoginHeader = true`（AnalyzeUrl.kt:99）一致。
   */
  private static async fetchAudio(source: HttpTts, login: HttpTtsLoginState,
    spec: string): Promise<HttpBinaryResponse> {
    const analyze = new AnalyzeUrl(HttpTtsPlayer.engineSourceOf(source, login),
      new HttpClient(HttpTtsPlayer.HTTP_TTS_TIMEOUT_MS));
    analyze.trustSourceAuthoredUrl();
    return await analyze.fetchBinary(spec, HttpTtsPlayer.HTTP_TTS_MAX_BYTES);
  }

  /**
   * 跑源里的 loginCheckJs（对齐上游 HttpTtsAudioSynthesizer.kt:100-106）。
   * 上游拿到第一个 Response 后把它当 `result` 交给 evalJS，脚本末尾返回的 Response 取代原响应
   * （阿里云语音在令牌过期时正是靠这个重新登录再取一次）。本地把首次响应作为 seed 交给脚本宿主，
   * 脚本里的 java.ajax()/java.getResponse() 经 binaryFetcher 真发请求，跑完按 binarySpec 取回字节。
   * 脚本写出的 loginHeader/loginInfo/variable 立即落进 HttpTtsLoginStore，下一段朗读继续用。
   */
  private static async applyLoginCheckJs(context: Context, source: HttpTts,
    login: HttpTtsLoginState, spec: string,
    first: HttpBinaryResponse): Promise<HttpBinaryResponse> {
    const script = source.loginCheckJs === undefined ? '' : source.loginCheckJs.trim();
    if (script.length === 0) {
      return first;
    }
    const fetched: Map<string, HttpBinaryResponse> = new Map<string, HttpBinaryResponse>();
    const request = new StageWebRuntimeRequest();
    request.source = HttpTtsPlayer.engineSourceOf(source, login);
    request.code = script;
    request.stage = SourceRuntimeStage.LOGIN;
    request.baseUrl = request.source.bookSourceUrl;
    request.ownerId = `tts-login-check:${source.id}`;
    request.seedSpec = spec;
    request.seedBody = HttpTtsPlayer.decodeUtf8(first.data);
    request.seedHeaders = JSON.stringify(first.headers === undefined ? {} : first.headers);
    request.binaryFetcher = async (next: string): Promise<HttpBinaryResponse> => {
      const response = await HttpTtsPlayer.fetchAudio(source, login, next);
      fetched.set(next, response);
      return response;
    };
    const result = await BookSourceStageWebRuntime.get().execute(request);
    const nextLogin: HttpTtsLoginState = {
      loginHeader: request.source.loginHeader,
      loginInfo: request.source.loginInfo,
      variable: request.source.variable
    };
    await HttpTtsLoginStore.save(context, source.id, nextLogin);
    // 只在脚本报错或没拿到重发字节时留一行：正常情况每句都打会把日志刷满。
    if (result.errorMessage.length > 0 || result.binaryBody.length === 0) {
      console.warn(`[HttpTts] loginCheckJs 未取到音频 error=${result.errorMessage} ` +
        `binarySpec=${result.binarySpec} bytes=${result.binaryBody.length} firstStatus=${first.statusCode}`);
    }
    if (result.errorMessage.length > 0) {
      throw new Error(result.errorMessage);
    }
    if (result.binaryBody.length === 0) {
      return first;
    }
    const resendSpec = result.binarySpec;
    const resent = resendSpec.length > 0 && fetched.has(resendSpec)
      ? fetched.get(resendSpec) : undefined;
    const audio: HttpBinaryResponse = {
      url: resent === undefined ? spec : resent.url,
      statusCode: resent === undefined ? first.statusCode : resent.statusCode,
      headers: resent === undefined
        ? (first.headers === undefined ? {} : first.headers) : resent.headers,
      data: result.binaryBody,
      success: true
    };
    return audio;
  }

  /**
   * 上游 HttpTtsAudioSynthesizer.kt:110-118 的响应校验：Content-Type 去掉 `;` 后的参数，
   * 命中 `application/json`、`text/*`，或与源声明的 contentType 正则不符，都算合成失败。
   * 返回空串表示通过，否则返回可直接展示的失败文案。
   */
  private static audioRejection(source: HttpTts, audio: HttpBinaryResponse): string {
    const raw = HttpTtsPlayer.headerValue(audio.headers, 'content-type');
    if (raw.length === 0) {
      return '';
    }
    const contentType = raw.split(';')[0].trim();
    const expected = source.contentType === undefined ? '' : source.contentType.trim();
    let mismatch = false;
    if (expected.length > 0) {
      try {
        mismatch = !new RegExp(expected).test(contentType);
      } catch (_) {
        mismatch = false;
      }
    }
    if (contentType === 'application/json' || contentType.startsWith('text/') || mismatch) {
      const body = HttpTtsPlayer.decodeUtf8(audio.data);
      return `TTS服务器返回错误：${body.length > 0 ? body : contentType}`;
    }
    return '';
  }

  /** 大小写不敏感取响应头：rcp 与引擎各自规范化，键名大小写不保证。 */
  private static headerValue(headers: Record<string, string> | undefined, name: string): string {
    if (headers === undefined) {
      return '';
    }
    const lower = name.toLowerCase();
    const keys: string[] = Object.keys(headers);
    for (let index = 0; index < keys.length; index++) {
      if (keys[index].toLowerCase() === lower) {
        return String(headers[keys[index]]);
      }
    }
    return '';
  }

  /** UTF-8 解码响应体（喂给 loginCheckJs 的 `result.body().string()`）。 */
  private static decodeUtf8(data: Uint8Array): string {
    if (data.length === 0) {
      return '';
    }
    try {
      return util.TextDecoder.create('utf-8').decodeToString(data, { stream: false });
    } catch (_) {
      return '';
    }
  }

  /** 把字节写进文件（音频落盘）。 */
  private static writeBytes(path: string, data: Uint8Array): void {
    const handle = fs.openSync(path,
      fs.OpenMode.READ_WRITE | fs.OpenMode.CREATE | fs.OpenMode.TRUNC);
    try {
      fs.writeSync(handle.fd, data.buffer.slice(data.byteOffset, data.byteOffset + data.byteLength));
    } finally {
      fs.closeSync(handle);
    }
  }

  /** 上游：speakSpeed = (source.speed ?: 5) + 5。 */
  static speakSpeed(source: HttpTts): number {
    return (source.speed === undefined ? 5 : source.speed) + 5;
  }

  /**
   * 构建合成 URL。
   * url 含 {{ }} → 走模板求值（上游 AnalyzeUrl 那条路）；否则按参数名拼（本地既有约定）。
   */
  static buildUrl(source: HttpTts, text: string, voice: ReadAloudVoice | null,
    emotion: string = ''): string {
    const base = source.url.trim();
    if (base.includes('{{') && base.includes('}}')) {
      return HttpTtsPlayer.evalUrlTemplate(source, base, text, voice, emotion);
    }
    const parts: string[] = [];
    const textParam = (source.textParam === undefined || source.textParam.length === 0)
      ? 'text' : source.textParam;
    parts.push(`${textParam}=${encodeURIComponent(text)}`);
    const speedParam = source.speedParam === undefined ? 'speed' : source.speedParam;
    if (speedParam.length > 0) {
      parts.push(`${speedParam}=${HttpTtsPlayer.speakSpeed(source)}`);
    }
    const toneParam = source.toneParam === undefined ? 'tone' : source.toneParam;
    if (toneParam.length > 0 && voice !== null) {
      parts.push(`${toneParam}=${encodeURIComponent(voice.speakerId)}`);
    }
    return HttpTtsPlayer.appendQuery(base, parts.join('&'));
  }

  /**
   * 模板求值：注入上游那六个朗读变量后 evalTemplate。
   * 上游 AnalyzeUrl.kt:387-392 的 buildScriptBindings 里朗读相关的就是这六个，
   * 其余（java/baseUrl/cookie/cache/page/key/book/source/result/infoMap）在朗读场景没有语义。
   */
  private static evalUrlTemplate(source: HttpTts, template: string, text: string,
    voice: ReadAloudVoice | null, emotion: string): string {
    const catalog = HttpTtsEmotionMapper.parseCatalog(voice === null ? '' : voice.emotionCatalogJson);
    const mapped = HttpTtsEmotionMapper.map(emotion, catalog);
    const js = new JsRuntime();
    js.setVar('speakText', text);
    js.setVar('speakSpeed', String(HttpTtsPlayer.speakSpeed(source)));
    js.setVar('currentToneID', voice === null ? '' : voice.speakerId);
    js.setVar('currentSpeakerName', voice === null ? '' : voice.displayName);
    js.setVar('currentEmotionName', mapped.emotionName);
    js.setVar('currentEmotionTag', mapped.emotionTag);
    try {
      return js.evalTemplate(template);
    } catch (error) {
      console.warn(`[HttpTts] URL 模板求值失败: ${error instanceof Error ? error.message : String(error)}`);
      return template;
    }
  }

  private static appendQuery(base: string, query: string): string {
    return base + (base.includes('?') ? '&' : '?') + query;
  }

  /**
   * 合成并播放一段。下载→AVPlayer(completed) 全流程成功后回调 onComplete。
   * generation 版本号防止 stop/切段后旧回调回来误推进。
   */
  async speak(context: Context, source: HttpTts, voice: ReadAloudVoice | null,
    text: string, rate: number, callbacks: HttpTtsSpeakCallbacks,
    effect: string = '', characterId: string = '', emotion: string = ''): Promise<void> {
    this.stop();
    HttpTtsPlayer.currentContext = context;
    const generation = ++this.generation;
    this.callbacks = callbacks;
    this.paused = false;
    this.currentEffect = effect;
    this.currentCharacterId = characterId;
    const url = HttpTtsPlayer.buildUrl(source, text, voice, emotion);
    const cacheKey = HttpTtsPlayer.cacheKey(source, voice, rate, text, emotion);
    let file = this.audioCache.get(cacheKey) ?? '';
    let cached = file.length > 0;
    if (!cached) {
      // 上游 `speakFileForPlay`：先认下载区、再认缓存。听书下载过的句子
      // 已经有一份完整音频在下载区，没必要再合成一遍、也不该再占并发槽。
      file = HttpTtsPlayer.downloadedAudio(context, this.bookUrl, source, voice, rate, text,
        emotion, this.bookChapterTitle);
      cached = file.length > 0;
    }
    if (!cached) {
      // 第三位：跨章预合成的产物（上游 `speakFileForPlay` 的 `getSpeakFileAsMd5` 分支）。
      file = HttpTtsPlayer.preloadedAudio(context, source, voice, rate, text, emotion);
      cached = file.length > 0;
    }
    if (this.streamReadAloud && !cached) {
      // 流式播放：不落盘、不占合成并发槽、不产生缓存文件
      // （上游 `deleteCurrentSpeakFile()` 在 streamReadAloudAudio 为真时直接 return）。
      // 下载区已命中的句子仍是完整文件，照常走文件路径——那比流式更快且可复用。
      await this.speakStream(source, generation, url, rate, effect, characterId);
      return;
    }
    if (!cached) {
      file = `${context.cacheDir}/legado_tts_${Date.now()}_${generation}.audio`;
    }
    this.tempFile = file;
    this.tempIsCache = cached;
    console.info(`[HttpTts] speak gen=${generation} cache=${cached} url=${url}`);
    // 批9 9.1-2：并发限流——拿到槽才下载，任何提前返回都 release 一次。
    await this.acquire(source);
    let released = false;
    const releaseOnce = (): void => {
      if (!released) { released = true; this.release(source); }
    };
    try {
      if (!cached) {
        const login = await HttpTtsLoginStore.load(context, source.id);
        const first = await HttpTtsPlayer.fetchAudio(source, login, url);
        if (generation !== this.generation) { releaseOnce(); return; }
        // loginCheckJs 要能看到「非音频」的首次响应（令牌过期就是这种），
        // 所以校验放在脚本跑完之后，与上游 HttpTtsAudioSynthesizer.kt:96-118 同一顺序。
        const audio = await HttpTtsPlayer.applyLoginCheckJs(context, source, login, url, first);
        if (generation !== this.generation) { releaseOnce(); return; }
        if (audio.statusCode < 200 || audio.statusCode >= 300) {
          this.failOne(generation, `合成失败（HTTP ${audio.statusCode}）`);
          return;
        }
        const rejected = HttpTtsPlayer.audioRejection(source, audio);
        if (rejected.length > 0) {
          this.failOne(generation, rejected);
          return;
        }
        if (audio.data.length === 0) {
          this.failOne(generation, '合成失败（空音频文件）');
          return;
        }
        HttpTtsPlayer.writeBytes(file, audio.data);
        // 上游 `HttpReadAloudService.kt:785` 的 `if (synthesized) writeTextIndexEntry(fileName, speakText)`：
        // 合成成功才把「文件名 → 分片文字」写进索引，缓存管理页据此显示这段合成的是哪句话。
        TtsCacheTextIndex.put(context, HttpTtsPlayer.baseNameOf(file), text);
      }
      const stat = fs.statSync(file);
      if (stat.size <= 0) {
        this.failOne(generation, '合成失败（空音频文件）');
        return;
      }
      // 下载完成即可释放配额，播放阶段不占合成并发。
      releaseOnce();
      // 音高：上游由 Media3 内置 Sonic 在解码链上做（VoiceEffectAudio.kt:15），
      // 本地 AVPlayer 没有 pitch，用自编 Sonic 离线变调成 WAV 再播。
      let playFile = file;
      let playSize = stat.size;
      const pitch = HttpTtsPlayer.pitchWithEffect(effect, characterId);
      if (Math.abs(pitch - 1) >= 0.001) {
        const pitched = `${context.cacheDir}/legado_pitch_${Date.now()}_${generation}.wav`;
        const produced = HttpTtsPlayer.applyPitch(file, pitched, pitch);
        if (produced.length > 0) {
          this.pitchedFile = produced;
          playFile = produced;
          playSize = fs.statSync(produced).size;
        }
      }
      await this.playFile(generation, playFile, playSize, rate, effect, characterId);
    } catch (error) {
      console.warn(`[HttpTts] 合成异常: ${error instanceof Error ? error.message : String(error)}`);
      this.failOne(generation, '合成异常');
    } finally {
      releaseOnce();
    }
  }

  /**
   * 流式播放一段：把「带完整书源语义的 URL + 请求头」直接交给 AVPlayer 边下边播。
   *
   * 请求头由引擎 `AnalyzeUrl.prepareRequest()` 算出（合并 `source.header` 静态头、
   * `@js:` 头规则求值结果、登录头、Cookie、`RequestSessionSupport` 的会话头与 POST 的
   * Content-Type），等价上游 `HttpTtsAudioSynthesizer.openStream` 里那个 AnalyzeUrl 的产物。
   *
   * **与文件路径的两处能力差异**（平台所致，已在 h 表挂号）：
   * 1. Content-Type 校验拿不到响应头——`createMediaSourceWithUrl` 不暴露响应，
   *    只能由 `player.on('error')` 兜底。上游流式下靠 `getResponseAwait` 先拿到头再判。
   * 2. `loginCheckJs` 的重发通道拿不到首次响应字节，无法判定「令牌过期」，只能靠播放器报错。
   * 另外变调（Sonic）需要完整字节，流式下不生效——上游流式是把效果挂在 player 的
   * audioSessionId 上（`VoiceEffectAudio.attach`），本地 AVPlayer 无此能力。
   */
  private async speakStream(source: HttpTts, generation: number, url: string,
    rate: number, effect: string, characterId: string): Promise<void> {
    this.tempFile = '';
    this.tempIsCache = false;
    let request: HttpRequest;
    try {
      request = await HttpTtsPlayer.preparePlayRequest(source, url);
    } catch (error) {
      console.warn(`[HttpTts] 流式请求构造失败: ${error instanceof Error ? error.message : String(error)}`);
      this.failOne(generation, '合成异常');
      return;
    }
    if (generation !== this.generation) { return; }
    console.info(`[HttpTts] stream gen=${generation} url=${request.url} headers=${Object.keys(request.headers).length}`);
    await this.playStream(generation, request, rate, effect, characterId);
  }

  /** 用引擎算出「可直接交给播放器」的 URL 与请求头（不发送请求）。 */
  private static async preparePlayRequest(source: HttpTts, spec: string): Promise<HttpRequest> {
    const context = HttpTtsPlayer.currentContext;
    if (context === null) { throw new Error('流式播放缺少上下文'); }
    const login = await HttpTtsLoginStore.load(context, source.id);
    const analyze = new AnalyzeUrl(HttpTtsPlayer.engineSourceOf(source, login),
      new HttpClient(HttpTtsPlayer.HTTP_TTS_TIMEOUT_MS));
    analyze.trustSourceAuthoredUrl();
    return analyze.prepareRequest(spec);
  }

  private async playStream(generation: number, request: HttpRequest,
    rate: number, effect: string, characterId: string): Promise<void> {
    const player = await media.createAVPlayer();
    if (generation !== this.generation) {
      await player.release();
      return;
    }
    this.player = player;
    this.paused = false;
    player.on('stateChange', (state: string): void => {
      if (generation !== this.generation) { return; }
      if (state === 'initialized') {
        player.prepare();
      } else if (state === 'prepared') {
        try {
          player.audioInterruptMode = this.interruptMode();
        } catch (error) {
          console.warn(`[HttpTts] audioInterruptMode 设置失败: ${(error as BusinessError).message}`);
        }
        try {
          player.setPlaybackRate(
            HttpTtsPlayer.playbackRateWithEffect(rate, effect, characterId));
        } catch (error) {
          console.warn(`[HttpTts] setPlaybackRate 失败: ${(error as BusinessError).message}`);
        }
        player.play();
      } else if (state === 'completed') {
        this.finishOne(generation, true, '');
      } else if (state === 'error') {
        this.finishOne(generation, false, Strings.get('cast_bgm_play_failed'));
      }
    });
    player.on('error', (): void => { this.finishOne(generation, false, '播放错误'); });
    this.attachAudioInterrupt(player, generation);
    // `setMediaSource` 在 idle 态即可调（实测 `[STREAMEXP] after setMediaSource state=idle`），
    // 之后播放器自行进 initialized。`fileSize` 由 Content-Length 决定，
    // 因此 seek/setSpeed 依然可用——这与 AVDataSrcDescriptor 的 fileSize=-1 不同。
    const mediaSource = media.createMediaSourceWithUrl(request.url, request.headers);
    await player.setMediaSource(mediaSource);
    console.info(`[HttpTts] AVPlayer stream prepared, speed=${rate}`);
  }

  private async playFile(generation: number, file: string, size: number,
    rate: number, effect: string, characterId: string): Promise<void> {
    const player = await media.createAVPlayer();
    if (generation !== this.generation) {
      await player.release();
      return;
    }
    this.player = player;
    const fd = fs.openSync(file, fs.OpenMode.READ_ONLY);
    this.currentFd = fd.fd;
    player.on('stateChange', (state: string): void => {
      if (generation !== this.generation) { return; }
      if (state === 'initialized') {
        player.prepare();
      } else if (state === 'prepared') {
        const durationCallback = this.callbacks === null ? undefined : this.callbacks.onDuration;
        if (durationCallback !== undefined) {
          // 上游在媒体项切换时读 `exoPlayer.duration`；本地文件已就绪，prepared 即可读。
          try {
            const total: number = player.duration;
            durationCallback(total > 0 ? total : 0);
          } catch (error) {
            console.warn(`[HttpTts] 取时长失败: ${(error as BusinessError).message}`);
            durationCallback(0);
          }
        }
        try {
          // 忽略音频焦点：`audioInterruptMode` 只在 prepared/playing/paused/completed 可写，
          // 且必须在本段第一次 play() 之前设（@ohos.multimedia.media.d.ts:2960-2965）。
          player.audioInterruptMode = this.interruptMode();
        } catch (error) {
          console.warn(`[HttpTts] audioInterruptMode 设置失败: ${(error as BusinessError).message}`);
        }
        try {
          // 上游把档位换算成实际倍率后交给合成链路，本地音频已合成好，倍率作用在播放器上。
          // 再乘这一段的变声器语速倍率（上游 HttpReadAloudService.kt:222-234 的
          // VoiceEffectAudio.speedOf(cueEffect(index), globalPlaybackSpeed)）。
          player.setPlaybackRate(
            HttpTtsPlayer.playbackRateWithEffect(rate, effect, characterId));
        } catch (error) {
          console.warn(`[HttpTts] setPlaybackRate 失败: ${(error as BusinessError).message}`);
        }
        player.play();
      } else if (state === 'completed') {
        this.finishOne(generation, true, '');
      } else if (state === 'error') {
        this.finishOne(generation, false, Strings.get('cast_bgm_play_failed'));
      }
    });
    player.on('error', (): void => { this.finishOne(generation, false, '播放错误'); });
    this.attachAudioInterrupt(player, generation);
    player.fdSrc = { fd: fd.fd, offset: 0, length: size };
    console.info(`[HttpTts] AVPlayer prepared, speed=${rate}`);
  }

  /** 暂停：AVPlayer.pause；与系统 TTS 的 pause 同语义（保留当前段高亮）。 */
  pause(): void {
    if (this.player !== null && !this.paused) {
      try {
        this.player.pause();
        this.paused = true;
      } catch (error) {
        console.warn(`[HttpTts] pause 失败: ${(error as BusinessError).message}`);
      }
    }
  }

  /** HTTP 模式下拖动语速滑杆即时生效：对正在播放的 AVPlayer 调 setPlaybackRate。 */
  applyRate(rate: number): void {
    if (this.player !== null) {
      try {
        this.player.setPlaybackRate(HttpTtsPlayer.playbackRateWithEffect(
          rate, this.currentEffect, this.currentCharacterId));
        console.info(`[HttpTts] applyRate=${rate}`);
      } catch (error) {
        console.warn(`[HttpTts] applyRate 失败: ${(error as BusinessError).message}`);
      }
    }
  }

  /** 暂停后恢复：AVPlayer.play。 */
  resume(): void {
    if (this.player !== null && this.paused) {
      try {
        this.player.play();
        this.paused = false;
      } catch (error) {
        console.warn(`[HttpTts] resume 失败: ${(error as BusinessError).message}`);
      }
    }
  }

  /** 停止：作废旧 generation、释放 player、关 fd、删临时文件。 */
  stop(): void {
    this.resumeOnFocusGain = false;
    this.generation++;
    this.callbacks = null;
    this.paused = false;
    const player = this.player;
    this.player = null;
    if (player !== null) {
      try {
        player.release();
      } catch (error) {
        console.warn(`[HttpTts] release 失败: ${(error as BusinessError).message}`);
      }
    }
    if (this.currentFd >= 0) {
      try {
        fs.closeSync(this.currentFd);
      } catch (_) {
        // fd 可能已被 AVPlayer 关闭，忽略
      }
      this.currentFd = -1;
    }
    // 缓存文件要复用，不能播一次就删；只有临时下载文件才清理。
    if (!this.tempIsCache) {
      HttpTtsPlayer.safeUnlink(this.tempFile);
    }
    this.tempFile = '';
    this.tempIsCache = false;
    // 变调产物永远是一次性的，无论源文件是不是缓存都要删。
    if (this.pitchedFile.length > 0) {
      HttpTtsPlayer.safeUnlink(this.pitchedFile);
      this.pitchedFile = '';
    }
  }

  private finishOne(generation: number, ok: boolean, message: string): void {
    if (generation !== this.generation) { return; }
    const callbacks = this.callbacks;
    this.stop();
    if (callbacks !== null) {
      if (ok) {
        callbacks.onComplete();
      } else {
        callbacks.onError(message);
      }
    }
  }

  private failOne(generation: number, message: string): void {
    this.finishOne(generation, false, message);
  }

  /** 缓存文件名前缀（合成临时 / 目录 / 预合成）。 */
  private static readonly CACHE_PREFIXES: string[] = [
    'legado_tts_', 'legado_catalog_', 'legado_preload_'
  ];

  private static isCacheFile(name: string): boolean {
    return HttpTtsPlayer.CACHE_PREFIXES.some((prefix: string): boolean => name.startsWith(prefix));
  }

  /** 朗读缓存占用字节数（上游 tts_cache_manage 显示缓存目录大小）。 */
  static cacheSizeBytes(context: Context): number {
    let total = 0;
    try {
      for (const name of fs.listFileSync(context.cacheDir)) {
        if (!HttpTtsPlayer.isCacheFile(name)) { continue; }
        try {
          total += fs.statSync(`${context.cacheDir}/${name}`).size;
        } catch (_) {
          // 单个文件 stat 失败跳过
        }
      }
    } catch (_) {
      // 缓存目录不可读时返回 0
    }
    return total;
  }

  /**
   * 定时清理超过 maxAgeMinutes 分钟的缓存（上游 audioCacheCleanTime，0 表示不清理）。
   * 返回删除的文件数。
   */
  static cleanExpiredCache(context: Context, maxAgeMinutes: number): number {
    if (maxAgeMinutes <= 0) { return 0; }
    const threshold = Date.now() - maxAgeMinutes * 60 * 1000;
    let removed = 0;
    try {
      for (const name of fs.listFileSync(context.cacheDir)) {
        if (!HttpTtsPlayer.isCacheFile(name)) { continue; }
        const path = `${context.cacheDir}/${name}`;
        try {
          if (fs.statSync(path).mtime < threshold) {
            HttpTtsPlayer.safeUnlink(path);
            removed++;
          }
        } catch (_) {
          // 单个文件 stat 失败跳过
        }
      }
    } catch (_) {
      // 缓存目录不可读时忽略
    }
    return removed;
  }

  /** 一条缓存文件记录，对应上游 TtsCacheFileUi 的文件三要素（名称 / 大小 / 修改时间）。 */
  static listCacheFiles(context: Context): HttpTtsCacheFile[] {
    const files: HttpTtsCacheFile[] = [];
    try {
      for (const name of fs.listFileSync(context.cacheDir)) {
        if (!HttpTtsPlayer.isCacheFile(name)) { continue; }
        const path = `${context.cacheDir}/${name}`;
        try {
          const stat = fs.statSync(path);
          files.push(new HttpTtsCacheFile(name, stat.size, stat.mtime));
        } catch (_) {
          // 单个文件 stat 失败跳过
        }
      }
    } catch (_) {
      // 缓存目录不可读时返回空清单
    }
    // 上游按 lastModified 倒序（TtsCacheViewModel.kt:loadCache 的 sortedByDescending）。
    files.sort((left: HttpTtsCacheFile, right: HttpTtsCacheFile): number => right.mtime - left.mtime);
    return files;
  }

  /** 删除单个缓存文件（上游 TtsCacheIntent.DeleteFile）。返回是否真的删掉了。 */
  static deleteCacheFile(context: Context, name: string): boolean {
    if (!HttpTtsPlayer.isCacheFile(name)) { return false; }
    const path = `${context.cacheDir}/${name}`;
    try {
      HttpTtsPlayer.safeUnlink(path);
      // 上游 `deleteFile` 删完文件还要 `removeFromTextIndex(name)`（TtsCacheViewModel.kt:150-160），
      // 否则索引里留下指向已删文件的孤儿条目。
      TtsCacheTextIndex.remove(context, HttpTtsPlayer.baseNameOf(name));
      return true;
    } catch (_) {
      return false;
    }
  }

  /** 退出朗读清整个缓存目录里的合成临时文件。 */
  clearCache(context: Context): void {
    try {
      for (const name of fs.listFileSync(context.cacheDir)) {
        if (HttpTtsPlayer.isCacheFile(name)) {
          HttpTtsPlayer.safeUnlink(`${context.cacheDir}/${name}`);
        }
      }
    } catch (_) {
      // 缓存目录不可读时忽略
    }
    // 上游 `clearAll` 在删完目录内容后还有 `textIndexFile?.delete()`（TtsCacheViewModel.kt:170-180）。
    TtsCacheTextIndex.clear(context);
    this.audioCache.clear();
  }

  private static safeUnlink(path: string): void {
    if (path.length === 0) { return; }
    try {
      if (fs.accessSync(path)) {
        fs.unlinkSync(path);
      }
    } catch (_) {
      // 文件可能已被删，忽略
    }
  }
}

/** 一条朗读缓存文件。字段与上游 `TtsCacheFileUi` 的 name/sizeBytes/lastModified 对齐。 */
export class HttpTtsCacheFile {
  readonly name: string;
  readonly sizeBytes: number;
  /** 毫秒时间戳（fs.Stat.mtime 即毫秒，见 @ohos.file.fs.d.ts:3511）。 */
  readonly mtime: number;

  constructor(name: string, sizeBytes: number, mtime: number) {
    this.name = name;
    this.sizeBytes = sizeBytes;
    this.mtime = mtime;
  }
}
