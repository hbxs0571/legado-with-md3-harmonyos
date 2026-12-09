import { fileIo as fs } from '@kit.CoreFileKit';
import { Book, BookChapter } from '../model/Book';
import { HttpTts } from '../model/HttpTts';
import { ReadAloudVoice, READ_ALOUD_VOICE_ENGINE_CLOUD, READ_ALOUD_VOICE_ENGINE_HTTP,
  READ_ALOUD_VOICE_ENGINE_SYSTEM } from '../model/ReadAloudVoice';
import { CloudTtsEngine } from '../model/CloudTtsModels';
import { BookRepository } from '../data/repository/BookRepository';
import { ReadAloudAudioRepository, ReadAloudAudioProgress } from '../data/repository/ReadAloudAudioRepository';
import { ReadAloudSettingsRepository, ReadAloudSettingsSnapshot } from '../data/repository/ReadAloudSettingsRepository';
import { ReaderSettingsRepository } from '../data/repository/ReaderSettingsRepository';
import { ReadAloudEngineSelectionRepository, ReadAloudEngineSelection } from '../data/repository/ReadAloudEngineSelectionRepository';
import { HttpTtsSelectionRepository } from '../data/repository/HttpTtsSelectionRepository';
import { HttpTtsRepository } from '../data/repository/HttpTtsRepository';
import { ReadAloudVoiceRepository } from '../data/repository/ReadAloudVoiceRepository';
import { CloudTtsEngineRepository } from '../data/repository/CloudTtsEngineRepository';
import { BookVoiceBinding, BookVoiceBindingRepository } from '../data/repository/CastRepository';
import { CastMarkers } from '../reader/cast/CastMarkers';
import { SpeechUnit } from './SpeechSegmenter';
import { ReadAloudUnits, ReadAloudChapterUnits } from './ReadAloudUnits';
import { HttpTtsPlayer } from './HttpTtsPlayer';
import { CueEngineCatalog, buildCueQueue, defaultRouteOf, indexCloudEngines, indexHttpSources,
  routeCueVoice, CUE_SUPPORTED_ALL_ENGINES } from './ReadAloudCueRouter';
import { ReadAloudPlaybackQueue } from '../model/readaloud/ReadAloudPlaybackQueue';
import { CloudTtsAudioSynthesizer } from './CloudTtsAudioSynthesizer';
import { SystemTtsFileSynthesizer } from './SystemTtsFileSynthesizer';
import { systemTtsVoiceConfigFromJson } from '../model/readaloud/ReadAloudStartPosition';
import { appContainer } from '../di/AppContainer';

/** 单句合成上限（上游 `AUDIO_DOWNLOAD_SENTENCE_TIMEOUT_MS = 120_000L`，`HttpReadAloudService.kt:2143`）。 */
const AUDIO_DOWNLOAD_SENTENCE_TIMEOUT_MS: number = 120000;

/** 连续失败这么多章就整批停下（上游 `consecutiveFailures >= 5`）。 */
const AUDIO_DOWNLOAD_CHAPTER_FAILURE_LIMIT: number = 5;

/** 下载用的合成路由：一句话该用哪个引擎、哪个源、哪个音色。 */
export interface DownloadRoute {
  engineType: string;
  source: HttpTts | null;
  engine: CloudTtsEngine | null;
  voice: ReadAloudVoice | null;
}

/** 一章准备好的朗读单元（与实时朗读同一份切分结果）。 */
export interface PreparedChapter {
  title: string;
  units: SpeechUnit[];
}

/**
 * 听书音频下载服务（对齐上游 `HttpReadAloudService.startAudioDownload` 那一段）。
 *
 * 完全复用实时朗读那一条链路——同一个切分（`ReadAloudUnits.build`）、同一个文件名算法
 * （`HttpTtsPlayer.downloadFileName`，即上游 `md5SpeakFileName`）、同一套引擎分派，
 * 只是不播。每句先合成进缓存目录，再把文件复制进下载区：缓存会被清、下载区不会。
 *
 * 上游是「朗读服务里的一个协程任务」，本地没有后台服务这一层，所以做成进程内单例：
 * 同一时刻只允许一批下载在跑，新一批会先取消旧的（对齐 `previous?.cancel()`）。
 */
export class AudioDownloadService {
  private static running: boolean = false;
  private static cancelled: boolean = false;
  /** 当前这批的结束信号，新一批要等旧批收尾后再开始，避免两批同时写下载区。 */
  private static current: Promise<void> | null = null;
  private static readonly synthesizer: CloudTtsAudioSynthesizer = new CloudTtsAudioSynthesizer();
  /**
   * 系统引擎的文件合成器（上游 `systemTtsFileSynthesizer`）。
   *
   * 上游注释写明「预合成那份分派不认系统引擎（系统音色是直读的），下载必须认，
   * 否则用系统音色的书一句都下不来」，所以下载链路必须单独接它。
   */
  private static readonly systemSynthesizer: SystemTtsFileSynthesizer = new SystemTtsFileSynthesizer();
  /** 系统 TTS 默认音色（`SystemTtsPlayer.voicePerson` 的默认值，平台只 3 个音色）。 */
  private static readonly DEFAULT_SYSTEM_PERSON: number = 13;

  /** 是否有下载在跑（面板据此禁用「开始下载」）。 */
  static isRunning(): boolean {
    return AudioDownloadService.running;
  }

  /**
   * 取消当前这批（上游 `ReadAloud.cancelDownloadAudio`）：
   * 已经在合成的那一句会自然结束，之后的句子不再发起。
   */
  static cancel(): void {
    if (!AudioDownloadService.running) {
      return;
    }
    AudioDownloadService.cancelled = true;
    console.info('[AudioDownload] 收到取消请求');
  }

  /**
   * 把 `start`..`end` 章的朗读音频合成进下载区（含只有本章：start == end）。
   * `onNotice` 用于把上游那几句 toast 交给调用方显示。
   */
  static async start(context: Context, book: Book, start: number, end: number,
    onNotice: (message: string) => void = (_message: string): void => {}): Promise<void> {
    // 上游 `previous = audioDownloadTask; audioDownloadTask = null; previous?.cancel()`：
    // 先取消旧批、等它收尾，再起新批。
    if (AudioDownloadService.running) {
      AudioDownloadService.cancelled = true;
      const previous = AudioDownloadService.current;
      if (previous !== null) {
        try {
          await previous;
        } catch (error) {
          console.warn('[AudioDownload] 旧批收尾异常');
        }
      }
    }
    AudioDownloadService.cancelled = false;
    AudioDownloadService.running = true;
    const task = AudioDownloadService.run(context, book, start, end, onNotice);
    AudioDownloadService.current = task;
    try {
      await task;
    } finally {
      // 上游 `invokeOnCompletion` 里先判 `audioDownloadTask !== task` 再收尾，
      // 本地用 current 引用判断：被新批顶掉时不能清别人的进度。
      if (AudioDownloadService.current === task) {
        AudioDownloadService.current = null;
        AudioDownloadService.running = false;
        appContainer().readAloudAudio.finishProgress();
      }
    }
  }

  private static async run(context: Context, book: Book, start: number, end: number,
    onNotice: (message: string) => void): Promise<void> {
    const bookUrl: string = book.contentPath ?? '';
    if (bookUrl.length === 0) {
      onNotice('找不到这本书，听书下载已取消');
      return;
    }
    const last: number = Math.max(start, end);
    // 上游 `beginDownload(bookUrl, last - start + 1)`：进度的总章数在这里定下来。
    appContainer().readAloudAudio.beginDownload(bookUrl, last - start + 1);
    const settings: ReadAloudSettingsSnapshot = await appContainer().readAloudSettings.load(context);
    const route: DownloadRoute | null = await AudioDownloadService.resolveRoute(context);
    if (route === null) {
      onNotice('听书下载要用文件合成引擎：请选 HTTP/云端引擎，或打开多角色朗读');
      return;
    }
    const rate: number = settings.ttsFollowSys ? 5 : settings.ttsSpeechRate;
    // cue 级引擎路由：整批下载与实时朗读同一套逐句路由（上游下载路径同样调 voiceForCue）。
    const catalog: CueEngineCatalog = await AudioDownloadService.downloadCatalog(context);
    const selection: ReadAloudEngineSelection = await appContainer().readAloudEngineSelection.load(context);
    const chapters: BookChapter[] = appContainer().book.cachedChapters(book);
    let chapterDone: number = 0;
    let consecutiveFailures: number = 0;
    for (let index = start; index <= last; index++) {
      if (AudioDownloadService.cancelled) {
        console.info('[AudioDownload] 已取消，停止后续章节');
        break;
      }
      const chapter: BookChapter | undefined =
        chapters.find((row: BookChapter): boolean => row.index === index);
      if (chapter === undefined) {
        break;
      }
      const prepared: PreparedChapter | null =
        await AudioDownloadService.prepareChapter(context, book, chapter, settings);
      chapterDone++;
      if (prepared === null) {
        // 上游：prepared 为 null 计一次连续失败，连错 5 章才放弃整批。
        consecutiveFailures++;
        if (consecutiveFailures >= AUDIO_DOWNLOAD_CHAPTER_FAILURE_LIMIT) {
          console.warn(`[AudioDownload] 连续 ${consecutiveFailures} 章准备失败，停止`);
          break;
        }
        continue;
      }
      consecutiveFailures = 0;
      // 每章的队列按该章自己的 units 造：章与章之间没有连续的字符坐标，只能按章建。
      // 发声开关取 `useMultiSpeaker`，理由同 `Index.configureCueRouting`。
      const cueQueue: ReadAloudPlaybackQueue = await buildCueQueue(context, bookUrl,
        prepared.units, selection.engineId, settings.useMultiSpeaker);
      await AudioDownloadService.downloadChapter(context, bookUrl, chapter, prepared,
        route, chapterDone, rate, settings, catalog, cueQueue);
    }
    onNotice('听书音频下载结束');
    console.info(`[AudioDownload] 结束 章节=${chapterDone}`);
  }

  /**
   * 一章的朗读单元：正文 → 语义文本 → 切段 → 按台词边界再切。
   * 与实时朗读共用 `ReadAloudUnits.build`，否则下载好的音频与实际朗读单元对不上
   * （上游 `HttpReadAloudService.kt:1069-1070` 注释原文）。
   */
  static async prepareChapter(context: Context, book: Book, chapter: BookChapter,
    settings: ReadAloudSettingsSnapshot): Promise<PreparedChapter | null> {
    try {
      const readerSettings = await appContainer().readerSettings.load(context);
      const rawBody: string = await appContainer().book.readChapter(book, chapter.title, chapter.index);
      if (rawBody.trim().length === 0) {
        return null;
      }
      const built: ReadAloudChapterUnits = await ReadAloudUnits.build(context, {
        rawBody: rawBody,
        paragraphIndent: readerSettings.paragraphIndent,
        adaptSpecialStyle: readerSettings.adaptSpecialStyle,
        contentSplitMode: settings.contentSplitMode,
        contentSplitSymbols: settings.contentSplitSymbols,
        multiRoleCast: settings.multiRoleCast,
        useMultiSpeaker: settings.useMultiSpeaker,
        speechAnalysisMode: settings.speechAnalysisMode,
        speechAnalysisReasoningLevel: settings.speechAnalysisReasoningLevel,
        bgmAssign: settings.bgmAssign,
        bookUrl: book.contentPath ?? '',
        chapterIndex: chapter.index
      });
      if (built.units.length === 0) {
        return null;
      }
      return { title: chapter.title, units: built.units };
    } catch (error) {
      console.warn(`[AudioDownload] 准备章节失败 ${chapter.title}: ${error instanceof Error ? error.message : String(error)}`);
      return null;
    }
  }

  /**
   * 合成一章的每一句。分批跑：整章一次性发出去几百句会同时压住引擎，
   * 批大小给到并发的两倍（上游 `batchSize = (concurrency * 2).coerceAtLeast(2)`）。
   */
  private static async downloadChapter(context: Context, bookUrl: string, chapter: BookChapter,
    prepared: PreparedChapter, route: DownloadRoute, chapterDone: number,
    rate: number, settings: ReadAloudSettingsSnapshot,
    catalog: CueEngineCatalog, cueQueue: ReadAloudPlaybackQueue): Promise<void> {
    const concurrency: number = Math.max(1, Math.min(8, Math.trunc(settings.preSynthesisConcurrency)));
    const total: number = prepared.units.length;
    // 上游 `updateProgress { chapterDone - 1, currentChapter, sentenceTotal, sentenceDone = 0 }`。
    appContainer().readAloudAudio.updateProgress((progress: ReadAloudAudioProgress): ReadAloudAudioProgress => {
      const next: ReadAloudAudioProgress = {
        running: progress.running, bookUrl: progress.bookUrl, chapterTotal: progress.chapterTotal,
        chapterDone: chapterDone - 1, currentChapter: prepared.title,
        sentenceTotal: total, sentenceDone: 0, failed: progress.failed
      };
      return next;
    });
    const bindings: Map<string, string> = await AudioDownloadService.voiceBindings(context, bookUrl);
    const files: string[] = [];
    let sentenceDone: number = 0;
    let failed: number = 0;
    const batchSize: number = Math.max(2, concurrency * 2);
    let base: number = 0;
    while (base < total) {
      if (AudioDownloadService.cancelled) {
        break;
      }
      const end: number = Math.min(base + batchSize, total);
      const batch: SpeechUnit[] = prepared.units.slice(base, end);
      const results: string[] = await AudioDownloadService.runLimited(batch, concurrency,
        async (unit: SpeechUnit, offset: number): Promise<string> => {
          if (AudioDownloadService.cancelled) {
            return '';
          }
          // 逐句路由：本句的音色决定用哪个引擎，找不到源就退回整章默认路由。
          const absolute: number = base + offset;
          const cueVoice: ReadAloudVoice = routeCueVoice(cueQueue, absolute, catalog);
          const unitRoute: DownloadRoute =
            AudioDownloadService.routeForVoice(catalog, cueVoice, route) ?? route;
          const saved: string = await AudioDownloadService.downloadSentence(context, bookUrl,
            prepared.title, unit, unitRoute, cueVoice, rate, bindings);
          if (saved.length === 0) {
            failed++;
            appContainer().readAloudAudio.updateProgress((progress: ReadAloudAudioProgress): ReadAloudAudioProgress => {
              const next: ReadAloudAudioProgress = {
                running: progress.running, bookUrl: progress.bookUrl, chapterTotal: progress.chapterTotal,
                chapterDone: progress.chapterDone, currentChapter: progress.currentChapter,
                sentenceTotal: progress.sentenceTotal, sentenceDone: progress.sentenceDone,
                failed: failed
              };
              return next;
            });
            return '';
          }
          sentenceDone++;
          appContainer().readAloudAudio.updateProgress((progress: ReadAloudAudioProgress): ReadAloudAudioProgress => {
            const next: ReadAloudAudioProgress = {
              running: progress.running, bookUrl: progress.bookUrl, chapterTotal: progress.chapterTotal,
              chapterDone: progress.chapterDone, currentChapter: progress.currentChapter,
              sentenceTotal: total, sentenceDone: sentenceDone, failed: progress.failed
            };
            return next;
          });
          return saved;
        });
      for (let i = 0; i < results.length; i++) {
        const name: string = results[i];
        if (name.length > 0) {
          files.push(name);
        }
      }
      base = end;
    }
    await appContainer().readAloudAudio.record(context, bookUrl, chapter.index, prepared.title, files);
    appContainer().readAloudAudio.updateProgress((progress: ReadAloudAudioProgress): ReadAloudAudioProgress => {
      const next: ReadAloudAudioProgress = {
        running: progress.running, bookUrl: progress.bookUrl, chapterTotal: progress.chapterTotal,
        chapterDone: chapterDone, currentChapter: progress.currentChapter,
        sentenceTotal: progress.sentenceTotal, sentenceDone: progress.sentenceDone,
        failed: failed
      };
      return next;
    });
  }

  /**
   * 合成并落盘一句，返回文件名；失败返回空串。
   *
   * 文件名与实时朗读算出来的完全一致（`HttpTtsPlayer.downloadFileName`），
   * 这样朗读时先认下载区（`HttpTtsPlayer.speak` 的命中判断）就能直接播本地文件。
   */
  private static async downloadSentence(context: Context, bookUrl: string, chapterTitle: string,
    unit: SpeechUnit, route: DownloadRoute, cueVoice: ReadAloudVoice | null, rate: number,
    bindings: Map<string, string>): Promise<string> {
    // 上游 `speechText(raw)`：送引擎前把角色标记整段去掉，否则会念出「<<角色名>>」。
    const content: string = CastMarkers.strip(unit.text).trim();
    if (content.length === 0) {
      return '';
    }
    // cue 路由已经给出这一句的音色；没给出（队列为空）才回落到角色绑定/默认音色。
    const voice: ReadAloudVoice | null = cueVoice ??
      AudioDownloadService.voiceForUnit(route, unit, bindings);
    const fileName: string = HttpTtsPlayer.downloadFileName(chapterTitle,
      route.source, voice, rate, content, '');
    // 上游：下载区已有这一句就直接算完成，不重复合成。
    if (appContainer().readAloudAudio.downloadedFile(context, bookUrl, fileName).length > 0) {
      return fileName;
    }
    const cacheFile: string = `${context.cacheDir}/dl_${fileName}.audio`;
    try {
      const ok: boolean = await AudioDownloadService.withTimeout(
        AudioDownloadService.synthesize(context, route, voice, content, cacheFile),
        AUDIO_DOWNLOAD_SENTENCE_TIMEOUT_MS, `${chapterTitle} ${content.substring(0, 12)}`);
      if (!ok) {
        return '';
      }
      // 上游 `saveFrom(bookUrl, fileName, getSpeakFileAsMd5(fileName))`：
      // 合成说成功、缓存里却没有完整文件时同样算失败。
      const saved: string = appContainer().readAloudAudio.saveFrom(context, bookUrl, fileName, cacheFile);
      if (saved.length === 0) {
        console.warn(`[AudioDownload] 落进下载区失败：${chapterTitle}`);
        return '';
      }
      return fileName;
    } catch (error) {
      // 上游：合成失败什么都不写。落一份无声占位当「下载成功」会让这句永远播空白。
      console.warn(`[AudioDownload] 合成失败 ${chapterTitle}: ${error instanceof Error ? error.message : String(error)}`);
      return '';
    } finally {
      try {
        if (fs.accessSync(cacheFile)) {
          fs.unlinkSync(cacheFile);
        }
      } catch (error) {
        // 缓存副本删不掉不影响下载区那份。
      }
    }
  }

  /** 按路由分派合成：云引擎 / HTTP 源 / 系统引擎三路各走各的合成器。 */
  static async synthesize(context: Context, route: DownloadRoute,
    voice: ReadAloudVoice | null, content: string, output: string): Promise<boolean> {
    if (route.engineType === READ_ALOUD_VOICE_ENGINE_CLOUD) {
      const target: ReadAloudVoice | null = voice ?? route.voice;
      if (route.engine === null || target === null) {
        return false;
      }
      return AudioDownloadService.synthesizer.synthesizeVoice(route.engine, target, content, output);
    }
    if (route.engineType === READ_ALOUD_VOICE_ENGINE_HTTP) {
      if (route.source === null) {
        return false;
      }
      await HttpTtsPlayer.synthesizeToFile(context, route.source, voice, content, '', output);
      return true;
    }
    if (route.engineType === READ_ALOUD_VOICE_ENGINE_SYSTEM) {
      // 对齐上游 `synthesizeCueWithSystemFile`：音色的 `traitsJson` 里存着 speechRate/pitch，
      // 读不出来就用默认值（上游 `?: SystemTtsVoiceConfig()`）。
      const config = systemTtsVoiceConfigFromJson(voice === null ? '' : voice.traitsJson);
      const person: number = AudioDownloadService.systemPersonOf(voice);
      return AudioDownloadService.systemSynthesizer.synthesize(
        person, 1, content, output,
        config.hasSpeechRate ? config.speechRate : 1,
        config.hasPitch ? config.pitch : 1);
    }
    return false;
  }

  /**
   * 系统音色的 person 值：上游用 `routedVoice.speakerId` 当音色标识，
   * 本地系统音色行把 person 存在 `speakerId` 里（见 `groupReadAloudVoices` 的注释），
   * 解析不出数字就退回平台默认音色。
   */
  private static systemPersonOf(voice: ReadAloudVoice | null): number {
    if (voice === null || voice.speakerId.length === 0) {
      return AudioDownloadService.DEFAULT_SYSTEM_PERSON;
    }
    const parsed = Number(voice.speakerId);
    if (!Number.isFinite(parsed) || parsed <= 0) {
      return AudioDownloadService.DEFAULT_SYSTEM_PERSON;
    }
    return parsed;
  }

  /**
   * 包一层超时：超时返回 false（对齐上游 `withTimeoutOrNull` 的 null 语义）。
   * 异常也返回 false，但必须把原文打出来——否则「合成失败（HTTP 500）」会被
   * 记成「单句超时」，真实原因全丢。
   */
  static withTimeout(work: Promise<boolean>, timeoutMs: number, label: string): Promise<boolean> {
    return new Promise<boolean>((resolve: (value: boolean) => void): void => {
      let settled: boolean = false;
      const timer = setTimeout((): void => {
        if (!settled) {
          settled = true;
          console.warn(`[AudioDownload] 单句超时：${label}`);
          resolve(false);
        }
      }, timeoutMs);
      work.then((value: boolean): void => {
        if (!settled) {
          settled = true;
          clearTimeout(timer);
          resolve(value);
        }
      }).catch((error: Error): void => {
        if (!settled) {
          settled = true;
          clearTimeout(timer);
          console.warn(`[AudioDownload] 合成异常 ${label}: ${error.message}`);
          resolve(false);
        }
      });
    });
  }

  /**
   * 默认路由：与实时朗读的 `Index.configureHttpSource` 同一套判定——
   * 系统引擎优先（选中态为空串或显式 'system'），其次云引擎，再次选中的 HTTP 源，
   * 都没有就算「没有文件合成引擎」。
   */
  private static async resolveRoute(context: Context): Promise<DownloadRoute | null> {
    const selection: ReadAloudEngineSelection = await appContainer().readAloudEngineSelection.load(context);
    await appContainer().readAloudVoice.load(context);
    // 上游 `SpeechVoiceRouter.route` 先认系统引擎：选中态是空串或显式 'system' 都算系统生效
    // （本地两种写法并存，见 `isReadAloudVoiceSelected` 的注释）。
    if (selection.engineType.length === 0 || selection.engineType === READ_ALOUD_VOICE_ENGINE_SYSTEM) {
      const systemVoice: ReadAloudVoice | undefined =
        appContainer().readAloudVoice.getAll().find((item: ReadAloudVoice): boolean =>
          item.engineType === READ_ALOUD_VOICE_ENGINE_SYSTEM &&
          item.speakerId.length > 0 &&
          item.speakerId === selection.speakerId);
      return {
        engineType: READ_ALOUD_VOICE_ENGINE_SYSTEM,
        source: null,
        engine: null,
        voice: systemVoice ?? null
      };
    }
    if (selection.engineType === READ_ALOUD_VOICE_ENGINE_CLOUD) {
      const engines: CloudTtsEngine[] = await appContainer().cloudTtsEngine.getAll(context);
      const engine: CloudTtsEngine | undefined =
        engines.find((item: CloudTtsEngine): boolean => item.id === selection.engineId);
      if (engine !== undefined) {
        const voice: ReadAloudVoice | undefined = appContainer().readAloudVoice.getAll().find((item: ReadAloudVoice): boolean =>
          item.engineType === READ_ALOUD_VOICE_ENGINE_CLOUD &&
          item.engineId === selection.engineId &&
          item.speakerId === selection.speakerId);
        return {
          engineType: READ_ALOUD_VOICE_ENGINE_CLOUD,
          source: null,
          engine: engine,
          voice: voice ?? null
        };
      }
    }
    const httpSelection = await appContainer().httpTtsSelection.load(context);
    await appContainer().httpTts.load(context);
    const source: HttpTts | undefined = appContainer().httpTts.getAll().find((item: HttpTts): boolean =>
      item.id === httpSelection.sourceId);
    if (source === undefined || httpSelection.sourceId === 0) {
      return null;
    }
    const voices: ReadAloudVoice[] = await appContainer().readAloudVoice.listBySource(String(source.id));
    const voice: ReadAloudVoice | undefined = voices.find((item: ReadAloudVoice): boolean =>
      item.speakerId === httpSelection.speakerId);
    return {
      engineType: READ_ALOUD_VOICE_ENGINE_HTTP,
      source: source,
      engine: null,
      voice: voice ?? null
    };
  }

  /**
   * 下载用的引擎目录：与实时朗读 `Index.configureCueRouting` 同一套构造。
   *
   * 上游 `HttpReadAloudService.kt:1700-1756` 的下载路径同样逐句 `voiceForCue`，
   * 所以整批下载也必须按句路由，不能先用一个引擎跑完整本。
   */
  static async downloadCatalog(context: Context): Promise<CueEngineCatalog> {
    await appContainer().httpTts.load(context);
    const sources: HttpTts[] = appContainer().httpTts.getAll();
    const engines: CloudTtsEngine[] = await appContainer().cloudTtsEngine.getAll(context);
    const selection: ReadAloudEngineSelection = await appContainer().readAloudEngineSelection.load(context);
    return {
      httpSources: indexHttpSources(sources),
      cloudEngines: indexCloudEngines(engines),
      supportedEngineTypes: CUE_SUPPORTED_ALL_ENGINES,
      defaultRoute: defaultRouteOf(selection.engineType, selection.engineId, selection.speakerId)
    };
  }

  /**
   * 把路由出来的音色还原成一条下载路由。上游 `httpSourceForVoice` 找不到源就抛错，
   * 本地返回 null 由调用方退回整章默认路由——一批几百句不该因为一个已删的源全废。
   */
  static routeForVoice(catalog: CueEngineCatalog, voice: ReadAloudVoice,
    fallback: DownloadRoute): DownloadRoute | null {
    if (voice.engineType === READ_ALOUD_VOICE_ENGINE_HTTP) {
      const source: HttpTts | undefined = catalog.httpSources.get(voice.engineId);
      if (source === undefined) {
        console.warn(`[AudioDownload] 音色所属 HTTP 源不存在 id=${voice.engineId}`);
        return null;
      }
      return { engineType: READ_ALOUD_VOICE_ENGINE_HTTP, source: source, engine: null, voice: voice };
    }
    if (voice.engineType === READ_ALOUD_VOICE_ENGINE_CLOUD) {
      const engine: CloudTtsEngine | undefined = catalog.cloudEngines.get(voice.engineId);
      if (engine === undefined) {
        console.warn(`[AudioDownload] 音色所属云引擎不存在 id=${voice.engineId}`);
        return null;
      }
      return { engineType: READ_ALOUD_VOICE_ENGINE_CLOUD, source: null, engine: engine, voice: voice };
    }
    if (voice.engineType === READ_ALOUD_VOICE_ENGINE_SYSTEM) {
      return { engineType: READ_ALOUD_VOICE_ENGINE_SYSTEM, source: null, engine: null, voice: voice };
    }
    return fallback;
  }

  /**
   * 一句话的音色：角色绑定了可用音色就用它，否则用默认音色
   * （对齐上游 `SpeechVoiceRouter.route` 的回落语义——绑定音色不可用时退回旁白）。
   */
  private static voiceForUnit(route: DownloadRoute, unit: SpeechUnit,
    bindings: Map<string, string>): ReadAloudVoice | null {
    const characterId: string = unit.characterId ?? '';
    if (characterId.length === 0) {
      return route.voice;
    }
    // 上游 `bindings.voice(SUBJECT_CHARACTER, characterId, voicesById)`：主角色的双键。
    const voiceId: string = bindings.get(`character\u0000${characterId}`) ?? '';
    if (voiceId.length === 0) {
      return route.voice;
    }
    const bound: ReadAloudVoice | undefined = appContainer().readAloudVoice.getAll().find((item: ReadAloudVoice): boolean =>
      item.id === voiceId);
    if (bound === undefined || !bound.enabled || !bound.available) {
      return route.voice;
    }
    // 跨引擎的绑定不能用：这一批走的是哪个引擎，就得用那个引擎的音色。
    if (bound.engineType !== route.engineType) {
      return route.voice;
    }
    if (route.engineType === READ_ALOUD_VOICE_ENGINE_HTTP &&
      bound.engineId !== String(route.source === null ? '' : route.source.id)) {
      return route.voice;
    }
    if (route.engineType === READ_ALOUD_VOICE_ENGINE_CLOUD &&
      bound.engineId !== (route.engine === null ? '' : route.engine.id)) {
      return route.voice;
    }
    return bound;
  }

  /**
   * 本书的角色音色绑定，整章查一次。
   *
   * 键必须是「主体类型 + 主体 id」双键（同 `SpeechPlanBuilder.bindingKey`）：上游
   * `BuildSpeechPlanUseCase.kt` 用 `associateBy { it.subjectType to it.subjectId }`，
   * 只按 subjectId 建 Map 会让同名角色与「无名角色」互相覆盖。
   */
  private static async voiceBindings(context: Context, bookUrl: string): Promise<Map<string, string>> {
    const map: Map<string, string> = new Map<string, string>();
    if (bookUrl.length === 0) {
      return map;
    }
    try {
      const rows: BookVoiceBinding[] = await appContainer().bookVoiceBinding.getBindings(context, bookUrl);
      for (let i = 0; i < rows.length; i++) {
        const row: BookVoiceBinding | undefined = rows[i];
        if (row !== undefined && row.voiceId.length > 0) {
          map.set(`${row.subjectType}\u0000${row.subjectId}`, row.voiceId);
        }
      }
    } catch (error) {
      console.warn('[AudioDownload] 读取角色音色绑定失败');
    }
    return map;
  }

  /** 限并发跑一批，结果顺序与输入一致；worker 的第二个参数是该项在本批里的下标。 */
  private static async runLimited(items: SpeechUnit[], limit: number,
    worker: (unit: SpeechUnit, index: number) => Promise<string>): Promise<string[]> {
    const results: string[] = new Array<string>(items.length).fill('');
    let cursor: number = 0;
    const lanes: Promise<void>[] = [];
    const laneCount: number = Math.max(1, Math.min(limit, items.length));
    for (let lane = 0; lane < laneCount; lane++) {
      lanes.push((async (): Promise<void> => {
        while (true) {
          const index: number = cursor;
          cursor++;
          if (index >= items.length) {
            return;
          }
          const unit: SpeechUnit | undefined = items[index];
          if (unit === undefined) {
            continue;
          }
          results[index] = await worker(unit, index);
        }
      })());
    }
    await Promise.all(lanes);
    return results;
  }
}
