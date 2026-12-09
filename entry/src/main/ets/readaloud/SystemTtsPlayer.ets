import { textToSpeech } from '@kit.CoreSpeechKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { SpeechUnit } from './SpeechSegmenter';
import { HttpTtsPlayer } from './HttpTtsPlayer';
import { HttpTts } from '../model/HttpTts';
import { CloudTtsEngine } from '../model/CloudTtsModels';
import { CloudTtsAudioSynthesizer } from './CloudTtsAudioSynthesizer';
import { CloudTtsPreviewPlayer } from './CloudTtsPreviewPlayer';
import { ReadAloudVoice } from '../model/ReadAloudVoice';
import { CastMarkers } from '../reader/cast/CastMarkers';
import { CueEngineCatalog, routeCueVoice } from './ReadAloudCueRouter';
import { ReadAloudPlaybackQueue } from '../model/readaloud/ReadAloudPlaybackQueue';
import { READ_ALOUD_VOICE_ENGINE_CLOUD, READ_ALOUD_VOICE_ENGINE_HTTP } from '../model/ReadAloudVoice';
import { CueSound, ReaderCueSounds } from './ReaderCueSounds';
import { Strings } from '../lib/Strings';

/**
 * 正在朗读的正文区间（语义内容坐标，与画布 LocalReaderLineItem.startPosition 同源）。
 * start < 0 表示当前没有朗读段。revision 每次变化触发 ReaderPage 跟随重绘。
 */
export interface ReadAloudSpan {
  start: number;
  end: number;
  revision: number;
}

/** 空区间的共享常量：ArkTS 禁止无类型对象字面量，Index/ReaderPage 都用它初始化。 */
export const EMPTY_READ_ALOUD_SPAN: ReadAloudSpan = { start: -1, end: -1, revision: 0 };

/** 朗读播放状态，与上游 service 的播放/暂停/空闲三态对应。 */
export enum ReadAloudState {
  IDLE = 0,
  PLAYING = 1,
  PAUSED = 2
}

const TTS_MAX_CHARS: number = 10000;
const TTS_ENGINE_BUSY: number = 1002300005;
const TTS_TEXT_INVALID: number = 1002300001;
const ENGINE_SHUTDOWN_DELAY_MS: number = 60000;
const BUSY_RETRY_DELAY_MS: number = 500;

/**
 * 系统 TTS 朗读播放器。
 *
 * 分层对齐上游：本类只做「取段组装后的串行播放调度 + 出声」，切段由 SpeechSegmenter
 * 完成，位置/高亮由 ReaderPage 消费 onUnitAdvance。上游 BaseReadAloudService 的抽象
 * 基类本批不建——抽象的价值在于两个子类共用，目前只有系统 TTS 一个实现，HTTP 那条
 * 到批 8 再看能否真共用，提前抽象等于赌一个还不存在的第二实现。
 *
 * 关键约束（实测，见 readaloud-evidence.md 11.x）：
 * - 引擎全设备最多 3 个，故单例持有，stop 后延迟 60s 才 shutdown，期间 play 复用。
 * - 系统 TTS 无 setSpeechRate / setVolume，故本类不碰语速音量（那是 HTTP 源的事）。
 * - speak 之后必须等 onComplete 才发下一句：onStart 只表示「开始合成」，
 *   onComplete 才表示「念完了」。
 */
export class SystemTtsPlayer {
  private static instance: SystemTtsPlayer | null = null;

  private engine: textToSpeech.TextToSpeechEngine | null = null;
  private engineCreating: Promise<textToSpeech.TextToSpeechEngine> | null = null;
  private units: SpeechUnit[] = [];
  private index: number = 0;
  private stateValue: ReadAloudState = ReadAloudState.IDLE;
  private paragraphInterval: number = 0;
  private requestSeq: number = 0;
  /** 当前 await 的 requestId；onComplete 只认它，避免乱序回调推进两次。 */
  private activeRequestId: string = '';
  private shutdownTimerId: number = -1;
  private busyRetryTimerId: number = -1;
  private generation: number = 0;
  /** 当前正在硬切的句子队列（一段 >10000 字符时拆成多句）。 */
  private chunkQueue: string[] = [];
  private chunkIndex: number = 0;
  /** 当前朗读段区间每次变化递增，交给 ReaderPage 判断是否需要重绘/跟随。 */
  private spanRevision: number = 0;
  /** 系统 TTS 人声 person 值；听书页切换音色时更新并重建引擎（平台只 3 个音色）。 */
  private voicePerson: number = 13;
  /**
   * 批8：HTTP 朗读源与音色。非空时 speak 走 HttpTtsPlayer（AVPlayer 播合成音频），
   * 空时走系统 TTS。统一门面让 Index/高亮/句序/面板状态零改动复用。
   */
  private httpSource: HttpTts | null = null;
  private httpVoice: ReadAloudVoice | null = null;
  private httpContext: Context | null = null;
  private httpRate: number = 5;
  /**
   * 当前朗读的书标识与章名。听书下载过的句子要在下载区按同名文件命中
   * （上游 `speakFileForPlay` 先认下载区），文件名第一段是章名 md5、目录按书分，
   * 所以这两项必须透传给 `HttpTtsPlayer`。
   */
  private bookUrl: string = '';
  private bookChapterTitle: string = '';
  /** 预合成并发数（上游 ttsPreSynthesisConcurrency，1..8）：念当前段时预取下 N 段。 */
  private httpPreloadCount: number = 3;
  /** HTTP 源 pause 后 play 时标记「恢复当前段」而非重新合成。 */
  private httpResumePending: boolean = false;
  /**
   * 云 TTS 引擎与音色。非空时 speak 走 CloudTtsAudioSynthesizer 合成到 cacheDir，
   * 再由 CloudTtsPreviewPlayer 播放；与 httpSource 互斥，后配置的覆盖前者。
   */
  private cloudEngine: CloudTtsEngine | null = null;
  private cloudVoice: ReadAloudVoice | null = null;
  private cloudContext: Context | null = null;
  private readonly cloudSynthesizer: CloudTtsAudioSynthesizer = new CloudTtsAudioSynthesizer();
  /**
   * cue 级引擎路由：非空时每一句按 `voice.engineType` 分派自己的引擎（HTTP 源 / 云引擎 / 系统 TTS），
   * 空时沿用整章单引擎语义（`configureHttp` / `configureCloud` 配的那一路）。
   *
   * 上游 `HttpReadAloudService.kt:1700-1756 voiceForCue` 是同一件事：三条播放路径
   * （`downloadAndPlayAudios` / `downloadAndPlayAudiosStream` / `playNextParagraph`）
   * 每推进一句都重新路由一次音色，而不是起播时定一次。
   */
  private cueCatalog: CueEngineCatalog | null = null;
  private cueQueue: ReadAloudPlaybackQueue | null = null;

  onStateChange: (state: ReadAloudState) => void = (_state: ReadAloudState): void => {};
  onUnitAdvance: (index: number) => void = (_index: number): void => {};
  /** 进入新朗读段时上报语义正文区间（批 4 位置回写 + 高亮消费）。 */
  onSpanChange: (span: ReadAloudSpan) => void = (_span: ReadAloudSpan): void => {};
  onError: (message: string) => void = (_message: string): void => {};
  /**
   * 本章最后一个单元念完时上报，由宿主决定「停」还是「续下一章」。
   *
   * 上游 `TTSReadAloudService.kt:725` / `:738` 的 `if (naturalCompletion) completeCurrentChapter() else nextChapter()`：
   * 引擎自然念到章末时走 `completeCurrentChapter()` 做三态判定，而不是直接停服务。
   * 本地以前在这里直接 `stop()`，导致章末必 IDLE → 宿主收掉长时任务与 AVSession，
   * 通知条活不过一秒。现在只上报，停止与否交给宿主。
   */
  onChapterEnd: () => void = (): void => {};
  /** 听书页用：进入新朗读段时上报当前句/下一句原文与句序，与高亮段同源。 */
  onTextChange: (current: string, next: string, index: number) => void =
    (_current: string, _next: string, _index: number): void => {};

  static getInstance(): SystemTtsPlayer {
    if (SystemTtsPlayer.instance === null) {
      SystemTtsPlayer.instance = new SystemTtsPlayer();
    }
    return SystemTtsPlayer.instance;
  }

  /** 准备要念的单元序列；切段在 SpeechSegmenter 完成，这里只接结果。 */
  load(units: SpeechUnit[], startIndex: number): void {
    this.units = units.slice();
    this.index = Math.max(0, Math.min(startIndex, this.units.length));
    // 换单元序列就是换章：上一章的切片队列、切片下标与在途请求必须一起清掉。
    // 不清的后果是 play() 的守卫 `activeRequestId.length === 0 && chunkQueue.length === 0`
    // 不成立，新章只 load 不发音——章末自动续章时表现为「停在上一章最后一句不动」。
    this.chunkQueue = [];
    this.chunkIndex = 0;
    this.activeRequestId = '';
    console.info(`[ReadAloud] load units=${this.units.length} start=${this.index}`);
  }

  /** 设段落间隔毫秒数（ttsParagraphInterval）。 */
  setParagraphInterval(ms: number): void {
    this.paragraphInterval = Math.max(0, Math.trunc(ms));
  }

  /**
   * 批9：预合成并发数（上游 ttsPreSynthesisConcurrency，clamp 1..8）。
   * 念当前段时预下载后续 N 段；改设置后立即生效到下一次切段。
   */
  setPreSynthesisConcurrency(count: number): void {
    this.httpPreloadCount = Math.max(1, Math.min(8, Math.trunc(count)));
  }

  /**
   * 批8：配置 HTTP 合成源。source 为 null 时切回系统 TTS。
   * context 用于合成临时文件（cacheDir），rate 为 ttsSpeechRate(1..10)，HTTP 下真调速。
   */
  configureHttp(context: Context | null, source: HttpTts | null, voice: ReadAloudVoice | null,
    rate: number): void {
    this.httpSource = source;
    this.httpVoice = voice;
    this.httpContext = context;
    this.httpRate = rate;
    if (source !== null) {
      // 两种合成源互斥：配了 HTTP 就清掉云引擎，避免 speakCurrent 分派歧义。
      this.cloudEngine = null;
      this.cloudVoice = null;
      this.cloudContext = null;
    }
    if (source !== null) {
      // 配置时把已知的书上下文同步过去，避免第一次 speak 前下载区命中算错目录。
      const player = HttpTtsPlayer.getInstance();
      player.setBookUrl(this.bookUrl);
      player.setChapterTitle(this.bookChapterTitle);
    }
    console.info(`[ReadAloud] configureHttp source=${source === null ? 'none' : source.name}`);
  }

  /** 设当前朗读的书标识与章名，供下载区命中（`HttpTtsPlayer.setBookUrl/setChapterTitle`）。 */
  setBookContext(bookUrl: string, chapterTitle: string): void {
    this.bookUrl = bookUrl;
    this.bookChapterTitle = chapterTitle;
    const player = HttpTtsPlayer.getInstance();
    player.setBookUrl(bookUrl);
    player.setChapterTitle(chapterTitle);
  }

  /**
   * 启用 cue 级引擎路由。`catalog` 给出可用引擎目录与默认路由，`queue` 是本章逐句的音色计划。
   *
   * 上游没有对应的「开关」，它永远走 `voiceForCue`；本地保留空队列这一档，是为了让
   * 尚未装配队列的入口（例如设置页试听、旧的单引擎配置路径）行为完全不变。
   */
  configureCueRouting(catalog: CueEngineCatalog, queue: ReadAloudPlaybackQueue): void {
    this.cueCatalog = catalog;
    this.cueQueue = queue;
    console.info(`[ReadAloud] cue 路由启用 cues=${queue.cues.length} `
      + `default=${catalog.defaultRoute.engineType}/${catalog.defaultRoute.engineId}`);
  }

  /** 关掉 cue 路由，回到整章单引擎语义。 */
  clearCueRouting(): void {
    this.cueCatalog = null;
    this.cueQueue = null;
  }

  /** 当前是否处于 HTTP 合成模式，供界面显示真实能力（调速是否生效）。 */
  isHttpMode(): boolean {
    return this.httpSource !== null;
  }

  /**
   * 配置云 TTS 引擎。engine 为 null 时切回系统 TTS。
   * 与 configureHttp 互斥：配了云引擎就清掉 HTTP 源。
   */
  configureCloud(context: Context | null, engine: CloudTtsEngine | null,
    voice: ReadAloudVoice | null): void {
    this.cloudEngine = engine;
    this.cloudVoice = voice;
    this.cloudContext = context;
    if (engine !== null) {
      this.httpSource = null;
      this.httpVoice = null;
      this.httpContext = null;
    }
    console.info(`[ReadAloud] configureCloud engine=${engine === null ? 'none' : engine.name}`);
  }

  /** 当前是否处于云 TTS 模式。 */
  isCloudMode(): boolean {
    return this.cloudEngine !== null;
  }

  /** 开始/恢复朗读。 */
  play(): void {
    if (this.units.length === 0) {
      console.warn('[ReadAloud] play 但无单元，忽略');
      return;
    }
    this.cancelShutdown();
    this.stateValue = ReadAloudState.PLAYING;
    this.emitState();
    if (this.activeRequestId.length === 0 && this.chunkQueue.length === 0) {
      if (this.httpResumePending && this.httpSource !== null) {
        // HTTP 源从 PAUSED 恢复：AVPlayer.resume 继续当前段，不重新合成。
        this.httpResumePending = false;
        HttpTtsPlayer.getInstance().resume();
        return;
      }
      this.generation++;
      this.speakCurrent();
    }
  }

  /** 暂停：停掉引擎当前合成，状态转 PAUSED；不在 onStop 里推进。 */
  pause(): void {
    if (this.stateValue !== ReadAloudState.PLAYING) {
      return;
    }
    this.stateValue = ReadAloudState.PAUSED;
    this.activeRequestId = '';
    this.chunkQueue = [];
    this.chunkIndex = 0;
    this.generation++;
    if (this.httpSource !== null) {
      // HTTP 源：AVPlayer.pause 保留当前段，不删临时文件（resume 需要）。
      this.httpResumePending = true;
      HttpTtsPlayer.getInstance().pause();
      this.emitState();
      return;
    }
    const engine = this.engine;
    if (engine !== null && engine.isBusy()) {
      try {
        engine.stop();
      } catch (error) {
        console.warn(`[ReadAloud] pause stop 失败: ${SystemTtsPlayer.errorText(error as BusinessError)}`);
      }
    }
    this.emitState();
  }

  /** 停止：清状态、停引擎、延迟 shutdown（期间再 play 复用）。 */
  stop(): void {
    // 第三条音轨一起停：上游服务销毁时 readAloudEffect 整个释放，重播重新算 soundedCue。
    ReaderCueSounds.getInstance().reset();
    this.stateValue = ReadAloudState.IDLE;
    this.activeRequestId = '';
    this.generation++;
    this.chunkQueue = [];
    this.chunkIndex = 0;
    this.httpResumePending = false;
    if (this.httpSource !== null) {
      HttpTtsPlayer.getInstance().stop();
    }
    if (this.cloudEngine !== null) {
      CloudTtsPreviewPlayer.getInstance().release();
    }
    if (this.busyRetryTimerId >= 0) {
      clearTimeout(this.busyRetryTimerId);
      this.busyRetryTimerId = -1;
    }
    const engine = this.engine;
    if (engine !== null && engine.isBusy()) {
      try {
        engine.stop();
      } catch (error) {
        console.warn(`[ReadAloud] stop stop 失败: ${SystemTtsPlayer.errorText(error as BusinessError)}`);
      }
    }
    this.scheduleShutdown();
    this.clearSpan();
    this.emitState();
  }

  /** 上一句：越界返回 false，由调用方决定换章。 */
  previous(): boolean {
    if (this.index <= 0) {
      return false;
    }
    this.index -= 1;
    this.jumpTo(this.index);
    return true;
  }

  /** 下一句：越界返回 false，由调用方决定换章。 */
  next(): boolean {
    if (this.index >= this.units.length - 1) {
      return false;
    }
    this.index += 1;
    this.jumpTo(this.index);
    return true;
  }

  /** 当前念到第几个单元。界面与高亮都读这个。 */
  currentIndex(): number {
    return this.index;
  }

  /** 当前单元总数，供面板显示「第几句/共几句」。 */
  totalUnits(): number {
    return this.units.length;
  }

  /** 当前状态。 */
  state(): ReadAloudState {
    return this.stateValue;
  }

  /**
   * 送进引擎/上屏的那一份文本：角色标记整段删掉。
   *
   * 对齐上游 `BaseReadAloudService.kt:681-695` 的 `speechText` / `spokenFor`：多角色朗读
   * 往正文注入的 `<<角色名（声音池）>>` 是给测量与胶囊用的，念出来就是噪音；上游在
   * 偏移算完、马上要发声的最后一步才去掉它。本地不做引擎回传下标换算（`emitSpan` 用的是
   * 单元的 body 绝对 start/end），所以删掉标记不影响高亮与翻页跟随。
   */
  private spokenText(text: string): string {
    return CastMarkers.strip(text).trim();
  }

  /** 听书页取第 index 句原文（已去角色标记、已 trim），供当前句/下一句/正文列表显示。 */
  unitText(index: number): string {
    const unit = this.units[index];
    return unit === undefined ? '' : this.spokenText(unit.text);
  }

  /** 每句在整章正文里的起始字符位置（听书页底栏进度条按字符位置呈现）。 */
  unitStarts(): number[] {
    const starts: number[] = [];
    for (const unit of this.units) {
      starts.push(unit.start);
    }
    return starts;
  }

  /** 整章正文总字符数（上游 state.chapterLength）：最后一句的结束位置。 */
  chapterLength(): number {
    if (this.units.length === 0) { return 0; }
    const last = this.units[this.units.length - 1];
    return last === undefined ? 0 : last.end;
  }

  /** 听书页正文列表：导出全部单元文本（正文页跟随高亮用，已去角色标记）。 */
  allUnitTexts(): string[] {
    const texts: string[] = [];
    for (const unit of this.units) {
      texts.push(this.spokenText(unit.text));
    }
    return texts;
  }

  /**
   * 跳到第 index 句并从该处续播（听书页进度条/正文点选 seek）。
   * 与 previous/next 的 jumpTo 同一路径：越界钳住，暂停态只挪位置不出声。
   */
  seekTo(index: number): void {
    if (this.units.length === 0) {
      return;
    }
    const target = Math.max(0, Math.min(index, this.units.length - 1));
    this.jumpTo(target);
  }

  /**
   * 切换系统人声（听书页音色选择）。person 为 SDK 音色值，如 13/21/8。
   * 重建引擎：先停当前合成并 shutdown 旧实例，再让 ensureEngine 用新 person 创建。
   * 系统 TTS 全设备最多 3 引擎，重建只持有一个，符合上限。
   */
  setVoicePerson(person: number): void {
    if (person === this.voicePerson) {
      return;
    }
    this.voicePerson = person;
    this.stop();
    const engine = this.engine;
    if (engine !== null) {
      try {
        engine.shutdown();
      } catch (error) {
        console.warn(`[ReadAloud] 切音色 shutdown 失败: ${SystemTtsPlayer.errorText(error as BusinessError)}`);
      }
      this.engine = null;
    }
    this.cancelShutdown();
    console.info(`[ReadAloud] setVoicePerson=${person}`);
  }

  /** 手动上下句：flush 当前、从新位置起播。 */
  private jumpTo(target: number): void {
    this.index = target;
    this.activeRequestId = '';
    this.chunkQueue = [];
    this.chunkIndex = 0;
    this.httpResumePending = false;
    this.generation++;
    if (this.stateValue === ReadAloudState.PAUSED) {
      // 暂停态下跳句只更新位置，不自动出声（与上游手动切段后仍需 play 一致）。
      this.emitProgress();
      return;
    }
    this.stateValue = ReadAloudState.PLAYING;
    this.emitState();
    this.speakCurrent();
  }

  /**
   * 第 index 句该用的音色。未启用 cue 路由时返回 null，调用方走整章单引擎分支。
   * 上游同位置是 `voiceForCue(prepared.queue, index, httpTts)`。
   */
  private routedVoiceAt(index: number): ReadAloudVoice | null {
    const catalog = this.cueCatalog;
    const queue = this.cueQueue;
    if (catalog === null || queue === null) {
      return null;
    }
    return routeCueVoice(queue, index, catalog);
  }

  /**
   * 路由音色对应的 HTTP 源。上游 `httpSourceForVoice` 找不到引擎时直接抛错，
   * 本地退回整章配置的那一个源并 warn——朗读是长流程，一句配置缺失不该让整章停死。
   */
  private httpSourceForVoice(voice: ReadAloudVoice | null): HttpTts | null {
    if (voice === null || this.cueCatalog === null) {
      return this.httpSource;
    }
    const source = this.cueCatalog.httpSources.get(voice.engineId);
    if (source === undefined) {
      console.warn(`[ReadAloud] 音色所属 HTTP 源不存在 id=${voice.engineId}，回落当前源`);
      return this.httpSource;
    }
    return source;
  }

  /** 路由音色对应的云引擎；找不到时回落整章配置的那一个（同上游偏差处理）。 */
  private cloudEngineForVoice(voice: ReadAloudVoice | null): CloudTtsEngine | null {
    if (voice === null || this.cueCatalog === null) {
      return this.cloudEngine;
    }
    const engine = this.cueCatalog.cloudEngines.get(voice.engineId);
    if (engine === undefined) {
      console.warn(`[ReadAloud] 音色所属云引擎不存在 id=${voice.engineId}，回落当前引擎`);
      return this.cloudEngine;
    }
    return engine;
  }

  /**
   * 按路由结果分派到三条播放路径之一。
   *
   * 上游 `HttpReadAloudService` 的三条路径在 Kotlin 里是散在 :915（下载区）/
   * :1211（文件合成）/:1423（流式）三处的 `when (routedVoice.engineType)`；
   * 本地合成一处，判据同源。
   */
  private speakRouted(voice: ReadAloudVoice, text: string, unit: SpeechUnit): void {
    if (voice.engineType === READ_ALOUD_VOICE_ENGINE_CLOUD) {
      const engine = this.cloudEngineForVoice(voice);
      const context = this.cloudContext;
      if (engine === null || context === null) {
        console.warn(`[ReadAloud] 云音色不可达 ${voice.id}，本句退回系统 TTS`);
        this.speakWithSystemTts(text, unit);
        return;
      }
      this.speakViaCloud(engine, voice, context, text, unit);
      return;
    }
    if (voice.engineType === READ_ALOUD_VOICE_ENGINE_HTTP) {
      const source = this.httpSourceForVoice(voice);
      const context = this.httpContext;
      if (source === null || context === null) {
        console.warn(`[ReadAloud] HTTP 音色不可达 ${voice.id}，本句退回系统 TTS`);
        this.speakWithSystemTts(text, unit);
        return;
      }
      this.speakViaHttp(source, voice, context, text, unit);
      return;
    }
    // 系统 TTS：上游同一分支还要按 `voice.speakerId` 换 person，本地 person 是 createEngine 入参，
    // 中途换人声要重建引擎（3 实例上限），因此沿用当前 person，不逐句重建。差异已在报告标注。
    this.speakWithSystemTts(text, unit);
  }

  /** 取当前单元文本，按 10000 字上限硬切后逐句 speak。 */
  private speakCurrent(): void {
    if (this.stateValue !== ReadAloudState.PLAYING) {
      return;
    }
    const unit = this.units[this.index];
    if (unit === undefined) {
      // 念完最后一单元：停止，不自动换章（换章由 ReaderPage 的章末推进负责）。
      console.info('[ReadAloud] 全部单元念完');
      this.stop();
      return;
    }
    // 进入新段即上报区间：高亮与翻页跟随都拿它当权威位置（用含标记的 body 绝对坐标）。
    this.emitSpan(unit);
    const text = this.spokenText(unit.text);
    if (text.length === 0) {
      // 上游 TTSReadAloudService.kt:246-251：全标点段落不进引擎（会静默不回调卡死链）。
      console.info(`[ReadAloud] 空白单元跳过 index=${this.index}`);
      this.advance();
      return;
    }
    // cue 级路由优先：每句按自己的音色决定走哪个引擎（上游三条播放路径都先取 voiceForCue）。
    const routed = this.routedVoiceAt(this.index);
    if (routed !== null) {
      this.speakRouted(routed, text, unit);
      return;
    }
    if (this.cloudEngine !== null && this.cloudContext !== null) {
      this.speakViaCloud(this.cloudEngine, this.cloudVoice, this.cloudContext, text, unit);
      return;
    }
    if (this.httpSource !== null && this.httpContext !== null) {
      this.speakViaHttp(this.httpSource, this.httpVoice, this.httpContext, text, unit);
      return;
    }
    this.speakWithSystemTts(text, unit);
  }

  /**
   * 云引擎一路：合成到 cacheDir 再由预览播放器播放。逐句取云音色，
   * 与上游 `synthesizeSpeakFile` 的 `ENGINE_CLOUD` 分支同源。
   */
  private speakViaCloud(engine: CloudTtsEngine, voice: ReadAloudVoice | null,
    context: Context, text: string, unit: SpeechUnit): void {
    const myGeneration = this.generation;
    if (voice === null) {
      // 云引擎必须有音色才能合成（traitsJson 在音色行上），缺音色直接报错停下。
      this.onError('云 TTS 引擎缺少音色预设');
      this.stop();
      return;
    }
    console.info(`[ReadAloud] speak via cloud idx=${this.index} voice=${voice.id}`);
    // 第三条音轨：这一单元挂的音效先预读，等音频时长出来再按千分位排（上游 scheduleCueSounds）。
    const cueSounds: CueSound[] = ReaderCueSounds.getInstance().take(unit.start, unit.soundEffect ?? '');
    if (cueSounds.length > 0) {
      const paths: string[] = [];
      for (let i = 0; i < cueSounds.length; i++) {
        const sound = cueSounds[i];
        if (sound !== undefined) { paths.push(sound.path); }
      }
      ReaderCueSounds.getInstance().prime(paths);
    }
    const dir = `${context.cacheDir}/cloud_tts_speech`;
    const output = `${dir}/${this.index}-${Date.now()}.audio`;
    // 上游 `synthesizeSpeakFile` 把 cue 的情绪与角色演出档案一并传给合成器；
    // 本地 emotion 为空（SpeechUnit 没有该字段），角色档案本地无表，故传 null。
    this.cloudSynthesizer.synthesizeVoice(engine, voice, text, output, '', null)
      .then((done: boolean): void => {
        if (myGeneration !== this.generation || this.stateValue !== ReadAloudState.PLAYING) {
          return;
        }
        if (!done) {
          this.onError(Strings.get('cloud_tts_no_audio'));
          this.stop();
          return;
        }
        CloudTtsPreviewPlayer.getInstance().play(output, this.httpRate,
          (): void => {
            if (myGeneration === this.generation && this.stateValue === ReadAloudState.PLAYING) {
              this.advance();
            }
          },
          (message: string): void => {
            if (myGeneration === this.generation) {
              this.onError(message);
              this.stop();
            }
          },
          (durationMs: number): void => {
            if (myGeneration !== this.generation) { return; }
            ReaderCueSounds.getInstance().schedule(cueSounds, durationMs,
              (message: string): void => { console.warn(`[CueSounds] ${message}`); });
          });
      })
      .catch((error: Error): void => {
        if (myGeneration === this.generation) {
          this.onError(error.message);
          this.stop();
        }
      });
  }

  /**
   * HTTP 源一路：AVPlayer 播合成音频，setSpeed 真调速；播完 completed 走同一 advance 链。
   *
   * 预取后续 N 段时逐段重新路由，取该句自己的源与音色 —— 上游 `downloadAndPlayAudios`
   * 的预取同样按 cue 路由，否则预合成出来的音频与真正播的那一句不是同一个音色。
   */
  private speakViaHttp(source: HttpTts, voice: ReadAloudVoice | null,
    context: Context, text: string, unit: SpeechUnit): void {
    const myGeneration = this.generation;
    console.info(`[ReadAloud] speak via HTTP idx=${this.index} source=${source.id} `
      + `voice=${voice === null ? 'default' : voice.id}`);
    for (let step = 1; step <= this.httpPreloadCount; step++) {
      const nextIndex = this.index + step;
      const nextUnit = this.units[nextIndex];
      if (nextUnit === undefined) { break; }
      const nextText = this.spokenText(nextUnit.text);
      if (nextText.length === 0) { continue; }
      const nextVoice = this.routedVoiceAt(nextIndex) ?? voice;
      const nextSource = this.httpSourceForVoice(nextVoice);
      if (nextSource === null) { continue; }
      HttpTtsPlayer.getInstance().preload(context, nextSource, nextVoice, nextText, this.httpRate);
    }
    // 第三条音轨：这一单元挂的音效先预读，等音频时长出来再按千分位排（上游 scheduleCueSounds）。
    const cueSounds: CueSound[] = ReaderCueSounds.getInstance().take(unit.start, unit.soundEffect ?? '');
    if (cueSounds.length > 0) {
      const paths: string[] = [];
      for (let i = 0; i < cueSounds.length; i++) {
        const sound = cueSounds[i];
        if (sound !== undefined) { paths.push(sound.path); }
      }
      ReaderCueSounds.getInstance().prime(paths);
    }
    HttpTtsPlayer.getInstance().speak(context, source, voice, text, this.httpRate, {
      onComplete: (): void => {
        if (myGeneration === this.generation && this.stateValue === ReadAloudState.PLAYING) {
          this.advance();
        }
      },
      onError: (message: string): void => {
        if (myGeneration === this.generation) {
          this.onError(message);
          this.stop();
        }
      },
      onDuration: (durationMs: number): void => {
        if (myGeneration !== this.generation) { return; }
        ReaderCueSounds.getInstance().schedule(cueSounds, durationMs,
          (message: string): void => { console.warn(`[CueSounds] ${message}`); });
      }
    }, unit.voiceEffect ?? '', unit.characterId ?? '');
  }

  /**
   * 系统 TTS 一路：一段超 10000 字切成多片连续念。
   *
   * 上游 `TTSReadAloudService.kt:261` 在引擎 speak 前就调 `playCueSounds(nowSpeak)`——
   * 系统 TTS 直读拿不到字级时间轴，也没有可排期的媒体时钟，所以命中就立刻响，不看千分位。
   * 切片重入不会叠音：`ReaderCueSounds.take` 按单元起点只给一次。
   */
  private speakWithSystemTts(text: string, unit: SpeechUnit): void {
    const soundEffect: string = unit.soundEffect ?? '';
    if (soundEffect.length > 0) {
      ReaderCueSounds.getInstance().playNow(unit.start, soundEffect,
        (message: string): void => { console.warn(`[CueSounds] ${message}`); });
    }
    this.chunkQueue = SystemTtsPlayer.chunkText(text);
    this.chunkIndex = 0;
    this.speakNextChunk();
  }

  /** 发下一切片；一段超 10000 字时切成多片连续念。 */
  private speakNextChunk(): void {
    if (this.stateValue !== ReadAloudState.PLAYING) {
      return;
    }
    const chunk = this.chunkQueue[this.chunkIndex];
    if (chunk === undefined) {
      this.advance();
      return;
    }
    const myGeneration = this.generation;
    const requestId = `ra-${Date.now()}-${this.requestSeq++}`;
    this.activeRequestId = requestId;
    const doSpeak = (engine: textToSpeech.TextToSpeechEngine): void => {
      if (this.generation !== myGeneration || this.stateValue !== ReadAloudState.PLAYING) {
        return;
      }
      const params: textToSpeech.SpeakParams = { requestId: requestId };
      console.info(`[ReadAloud] speak start idx=${this.index} len=${chunk.length} rid=${requestId}`);
      try {
        engine.speak(chunk, params);
      } catch (error) {
        const failure = error as BusinessError;
        const code = SystemTtsPlayer.errorCode(failure);
        console.error(`[ReadAloud] speak throw code=${code} msg=${SystemTtsPlayer.errorText(failure)}`);
        this.onChunkFailed(code, myGeneration, requestId);
      }
    };
    this.ensureEngine().then(doSpeak).catch((error: BusinessError) => {
      console.error(`[ReadAloud] ensureEngine 失败 code=${error.code} msg=${error.message}`);
      if (error.code === TTS_ENGINE_BUSY && this.generation === myGeneration) {
        // 引擎忙：500ms 后重试一次，仍失败就上报，不无限重试。
        if (this.busyRetryTimerId >= 0) {
          clearTimeout(this.busyRetryTimerId);
        }
        this.busyRetryTimerId = setTimeout((): void => {
          this.busyRetryTimerId = -1;
          if (this.generation === myGeneration && this.stateValue === ReadAloudState.PLAYING) {
            this.ensureEngine().then(doSpeak).catch((): void => {
              this.activeRequestId = '';
              this.onError('朗读引擎繁忙，请稍后重试');
            });
          }
        }, BUSY_RETRY_DELAY_MS);
      } else {
        this.activeRequestId = '';
        this.onError('朗读引擎不可用');
      }
    });
  }

  /** 一个切片失败：文本非法跳过该单元，其余停止上报。 */
  private onChunkFailed(code: number, myGeneration: number, requestId: string): void {
    if (this.generation !== myGeneration || this.activeRequestId !== requestId) {
      return;
    }
    this.activeRequestId = '';
    if (code === TTS_TEXT_INVALID) {
      console.warn('[ReadAloud] 文本超长或为空，跳过该单元');
      this.advance();
    } else {
      this.onError(`朗读出错（${code}）`);
      this.stop();
    }
  }

  /** onComplete：只有当前 requestId 才推进；同一单元还有切片则继续下一片。 */
  private handleComplete(requestId: string): void {
    if (requestId !== this.activeRequestId || this.stateValue !== ReadAloudState.PLAYING) {
      return;
    }
    console.info(`[ReadAloud] speak complete rid=${requestId}`);
    this.activeRequestId = '';
    if (this.chunkIndex < this.chunkQueue.length - 1) {
      this.chunkIndex++;
      this.speakNextChunk();
      return;
    }
    const advance = (): void => {
      if (this.stateValue === ReadAloudState.PLAYING) {
        this.advance();
      }
    };
    if (this.paragraphInterval > 0) {
      setTimeout(advance, this.paragraphInterval);
    } else {
      advance();
    }
  }

  /** 推进到下一单元并发音。 */
  private advance(): void {
    this.onUnitAdvance(this.index);
    this.index += 1;
    const unit = this.units[this.index];
    if (unit === undefined) {
      // 章末：不在这里 stop，上报给宿主按上游 `completeCurrentChapter()` 判定
      // （分钟档装了章末臂标就停，否则自动续下一章）。
      if (this.stateValue === ReadAloudState.PLAYING) {
        this.onChapterEnd();
      }
      return;
    }
    if (this.stateValue !== ReadAloudState.PLAYING) {
      return;
    }
    this.generation++;
    this.speakCurrent();
  }

  private emitState(): void {
    this.onStateChange(this.stateValue);
  }

  /** 上报当前朗读段区间；只读 units，play/stop 的 generation 已保证不串段。 */
  private emitSpan(unit: SpeechUnit): void {
    this.spanRevision++;
    const span: ReadAloudSpan = { start: unit.start, end: unit.end, revision: this.spanRevision };
    console.info(`[ReadAloud] span ${span.start}-${span.end} rev=${span.revision}`);
    this.onSpanChange(span);
    this.onTextChange(this.unitText(this.index), this.unitText(this.index + 1), this.index);
  }

  /** 清空高亮（停止/暂停时）：start<0 由消费方识别为「无朗读段」。 */
  private clearSpan(): void {
    this.spanRevision++;
    const span: ReadAloudSpan = { start: -1, end: -1, revision: this.spanRevision };
    this.onSpanChange(span);
  }

  private emitProgress(): void {
    this.onUnitAdvance(this.index);
    this.onTextChange(this.unitText(this.index), this.unitText(this.index + 1), this.index);
  }

  /** 单例持有引擎；创建中的 Promise 共享，避免并发 createEngine 撞 3 实例上限。 */
  private ensureEngine(): Promise<textToSpeech.TextToSpeechEngine> {
    if (this.engine !== null) {
      return Promise.resolve(this.engine);
    }
    if (this.engineCreating !== null) {
      return this.engineCreating;
    }
    console.info('[ReadAloud] createEngine begin');
    // extraParams 的 'isBackStage' 是平台侧的后台播放开关（@hms.ai.textToSpeech.d.ts:312-315
    // 原文「If this parameter is not set, playback in the background is not supported by
    // default」）。不传它时，应用一切到后台框架就发 OnPageHide 把合成停掉 —— 实测 hilog
    // `C02100/AI_TEXT: [(OnPageHide)]TtsStopFrameExecInner start`，紧接着朗读线程收到
    // onStop、AVSession 与长时任务被 end() 撤掉，通知条消失。上游是自建 TTS 服务，
    // 生命周期由 Service 持有，不存在这个问题；本地用系统 TTS 必须显式打开该开关。
    const creating = textToSpeech.createEngine({
      language: 'zh-CN',
      person: this.voicePerson,
      online: 1,
      extraParams: { 'isBackStage': true }
    }).then((engine: textToSpeech.TextToSpeechEngine): textToSpeech.TextToSpeechEngine => {
      this.engine = engine;
      this.engineCreating = null;
      engine.setListener({
        onStart: (requestId: string): void => {
          console.info(`[ReadAloud] onStart rid=${requestId}`);
        },
        onComplete: (requestId: string): void => this.handleComplete(requestId),
        onStop: (requestId: string): void => {
          console.info(`[ReadAloud] onStop rid=${requestId}`);
        },
        onError: (requestId: string, errorCode: number, errorMessage: string): void => {
          console.error(`[ReadAloud] onError rid=${requestId} code=${errorCode} msg=${errorMessage}`);
          if (requestId === this.activeRequestId) {
            this.onChunkFailed(errorCode, this.generation, requestId);
          }
        }
      });
      console.info('[ReadAloud] createEngine OK');
      return engine;
    }).catch((error: BusinessError): Promise<textToSpeech.TextToSpeechEngine> => {
      this.engineCreating = null;
      // ArkTS 不允许 throw 任意类型；转成 Error 再抛，调用侧 catch 已按 BusinessError.code 判忙。
      const wrapped = new Error(error.message ?? 'createEngine failed');
      throw wrapped;
    });
    this.engineCreating = creating;
    return creating;
  }

  /** 延迟 60s shutdown，期间 play 可取消复用（对齐上游 help/TTS.kt 的 60000L）。 */
  private scheduleShutdown(): void {
    this.cancelShutdown();
    this.shutdownTimerId = setTimeout((): void => {
      this.shutdownTimerId = -1;
      const engine = this.engine;
      if (engine !== null) {
        console.info('[ReadAloud] shutdown after idle');
        try {
          engine.shutdown();
        } catch (error) {
          console.warn(`[ReadAloud] shutdown 失败: ${SystemTtsPlayer.errorText(error as BusinessError)}`);
        }
        this.engine = null;
      }
    }, ENGINE_SHUTDOWN_DELAY_MS);
  }

  private cancelShutdown(): void {
    if (this.shutdownTimerId >= 0) {
      clearTimeout(this.shutdownTimerId);
      this.shutdownTimerId = -1;
    }
  }

  /** 一段正文按 10000 字上限硬切（speak 超长抛 1002300001）。 */
  private static chunkText(text: string): string[] {
    if (text.length <= TTS_MAX_CHARS) {
      return [text];
    }
    const chunks: string[] = [];
    for (let start = 0; start < text.length; start += TTS_MAX_CHARS) {
      chunks.push(text.substring(start, Math.min(start + TTS_MAX_CHARS, text.length)));
    }
    console.warn(`[ReadAloud] 超长单元切成 ${chunks.length} 片`);
    return chunks;
  }

  private static errorCode(error: BusinessError): number {
    const code = error.code;
    return typeof code === 'number' ? code : -1;
  }

  private static errorText(error: BusinessError): string {
    return error.message ?? String(error);
  }
}
