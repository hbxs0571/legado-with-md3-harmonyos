import { fileIo as fs } from '@kit.CoreFileKit';
import { Book, BookChapter } from '../model/Book';
import { HttpTts } from '../model/HttpTts';
import { ReadAloudVoice, READ_ALOUD_VOICE_ENGINE_CLOUD, READ_ALOUD_VOICE_ENGINE_HTTP,
  READ_ALOUD_VOICE_ENGINE_SYSTEM } from '../model/ReadAloudVoice';
import { BookRepository } from '../data/repository/BookRepository';
import { ReadAloudAudioRepository } from '../data/repository/ReadAloudAudioRepository';
import { ReadAloudSettingsRepository, ReadAloudSettingsSnapshot } from '../data/repository/ReadAloudSettingsRepository';
import { ReadAloudEngineSelectionRepository, ReadAloudEngineSelection } from '../data/repository/ReadAloudEngineSelectionRepository';
import { HttpTtsRepository } from '../data/repository/HttpTtsRepository';
import { CastMarkers } from '../reader/cast/CastMarkers';
import { SpeechUnit } from './SpeechSegmenter';
import { HttpTtsPlayer } from './HttpTtsPlayer';
import { TtsCacheTextIndex } from './TtsCacheTextIndex';
import { CueEngineCatalog, buildCueQueue, defaultRouteOf, routeCueVoice,
  CUE_SUPPORTED_ALL_ENGINES } from './ReadAloudCueRouter';
import { ReadAloudPlaybackQueue } from '../model/readaloud/ReadAloudPlaybackQueue';
import { AudioDownloadService, DownloadRoute, PreparedChapter } from './AudioDownloadService';
import { appContainer } from '../di/AppContainer';

/**
 * 跨章音频预合成（对齐上游 `HttpReadAloudService.preDownloadAudios`，`:1100-1123`）。
 *
 * 与「手动整章下载」（`AudioDownloadService`）不是一回事，两者在上下游也各自独立：
 * - `AudioDownloadService` 是用户点「开始下载」时把选定章范围**复制进下载区**（不会被缓存清理删掉）；
 * - 本服务是**朗读进行中**在后台把后续 N 章的音频合成进缓存目录，为的是翻到下一章时
 *   不必再等 TTS 响应。写的是缓存，会被 `audioCacheCleanTime` 清理，这是上游本来的语义。
 *
 * 上游触发点两处（`HttpReadAloudService.kt:1094-1100` 文件合成路径与 `:1360-1370` 流式路径）：
 * 当前章所有段落都送进合成/媒体通道之后 `launch(Main) { launchPreDownload(httpTts) }`，
 * **与当前章播放并行、不持有 `downloadTaskActiveLock`**。
 *
 * 上游行为要点（`preDownloadAudios` + `synthesizeChapterCues`，`:1100-1215`）：
 * - `for (i in 1..limit)`，`limit = readAloudSettings.audioPreDownloadNum`；
 * - `targetIndex = currentIdx + i`，**取不到章节就 `break`**（已到书末）；
 * - `getPreDownloadChapter` 为 null（正文读不出来/切分不出单元）则 `continue`（不计失败）；
 * - 每章合成后若失败率超过一半判该章失败，**连续失败 3 章整体停下**（`:1106`）；
 * - 逐 cue `voiceForCue` 路由，**路由到系统引擎的 cue 直接跳过**（`:1148-1150`，
 *   系统 TTS 不落文件，预合成无意义）；
 * - 已存在同名缓存（`hasSpeakFile`）则跳过，不重复请求 TTS；
 * - 单 cue 失败重试 1 次（间隔 500ms），仍失败则写一份静音占位（`:1161-1164`）：
 *   占位不是命中（`hasSpeakFile` 不认它），只是让后续章节的失败率统计有据可依。
 */
export class ReadAloudPreSynthesizer {
  /** 连续这么多章合成失败就整体停下（上游 `preDownloadAudios` 里写死的 3）。 */
  private static readonly CONSECUTIVE_FAILURE_LIMIT: number = 3;

  /** 单句合成的失败重试次数（上游 `synthesizeSingleCueWithRetry` 只重试一次）。 */
  private static readonly RETRY_TIMES: number = 1;

  /** 重试前的等待毫秒数（上游 `delay(500)`）。 */
  private static readonly RETRY_DELAY_MS: number = 500;

  /** 单句合成上限，与整章下载同一条线（`AudioDownloadService` 的 120s）。 */
  private static readonly SENTENCE_TIMEOUT_MS: number = 120000;

  /** 当前在跑的预合成代次；取消时自增，旧循环看到代次变了就退。 */
  private static generation: number = 0;

  /**
   * 启动一轮预合成。**同一时刻只跑一轮**：新的一轮会先取消旧的
   * （对齐上游 `preDownloadJob?.cancel(); preDownloadJob = lifecycleScope.launch { ... }`）。
   *
   * 返回的 Promise 在本轮结束（跑完/被取消/异常）时 resolve，调用方**不要 await** ——
   * 上游也是 `launch` 出去就不管了，让当前章播放继续。
   */
  static start(context: Context, book: Book, chapterIndex: number,
    settings: ReadAloudSettingsSnapshot, catalog: CueEngineCatalog,
    selection: ReadAloudEngineSelection): Promise<void> {
    ReadAloudPreSynthesizer.generation++;
    const generation: number = ReadAloudPreSynthesizer.generation;
    const limit: number = Math.max(0, Math.min(100, Math.trunc(settings.audioPreDownloadNum)));
    if (limit === 0) {
      console.info('[PreSynthesis] audioPreDownloadNum=0，不预合成');
      return Promise.resolve();
    }
    return ReadAloudPreSynthesizer.run(context, book, chapterIndex, settings, catalog, selection,
      generation, limit);
  }

  /** 取消正在跑的预合成（停止朗读、换书、切章时调用）。 */
  static cancel(): void {
    ReadAloudPreSynthesizer.generation++;
  }

  private static async run(context: Context, book: Book, chapterIndex: number,
    settings: ReadAloudSettingsSnapshot, catalog: CueEngineCatalog,
    selection: ReadAloudEngineSelection, generation: number, limit: number): Promise<void> {
    const bookUrl: string = book.contentPath ?? '';
    if (bookUrl.length === 0) {
      return;
    }
    const concurrency: number = Math.max(1, Math.min(8, Math.trunc(settings.preSynthesisConcurrency)));
    // 与实时朗读同一套语速换算（上游 `speechRate` 在文件名里，算错就命不中缓存）。
    const rate: number = settings.ttsFollowSys ? 5 : settings.ttsSpeechRate;
    // 整章默认路由：某个 cue 的音色找不到引擎时退回它（上游 `voiceForCue` 的 defaultRoute）。
    const baseRoute: DownloadRoute = ReadAloudPreSynthesizer.baseRouteOf(selection, catalog);
    // 上游这里是 `appDb.bookChapterDao.getChapter(bookUrl, index)` —— 直接查库，不依赖
    // 页面有没有把章节读进内存。本地 `cachedChapters` 只读内存缓存，页面没加载过就是空，
    // 预合成会误判成「书末」一章都不做（真机实测 `[PreSynthesis] 结束 预合成 0 章`）。
    //
    // 两道来源：先查 chapters 表（本地书、已落库的在线书都走这条）；表里为空、或表里的
    // 章节数覆盖不到「当前章 + 1」时，再向书源取一次最新目录 —— 在线书的目录是会变的，
    // 库里那份可能停在入架当天，不刷新就永远预合成不了新增章节。两个来源都拿不到才放弃。
    let chapters: BookChapter[] = await appContainer().book.getChapterList(context, bookUrl);
    const coversNext: boolean = chapters.some((row: BookChapter): boolean =>
      row.index === chapterIndex + 1);
    if (!coversNext) {
      const fresh: BookChapter[] = await appContainer().book.loadChapters(context, book);
      if (fresh.length > chapters.length) {
        chapters = fresh;
      }
    }
    let consecutiveFailures: number = 0;
    let done: number = 0;

    for (let offset = 1; offset <= limit; offset++) {
      if (ReadAloudPreSynthesizer.generation !== generation) {
        console.info(`[PreSynthesis] 已取消，停在 +${offset - 1} 章`);
        return;
      }
      // 上游 `if (consecutiveFailures >= 3) break` 在取章之前判。
      if (consecutiveFailures >= ReadAloudPreSynthesizer.CONSECUTIVE_FAILURE_LIMIT) {
        console.warn(`[PreSynthesis] 连续失败 ${consecutiveFailures} 章，停止预合成`);
        break;
      }
      const targetIndex: number = chapterIndex + offset;
      const chapter: BookChapter | undefined =
        chapters.find((row: BookChapter): boolean => row.index === targetIndex);
      if (chapter === undefined) {
        // 上游 `getChapter(...) ?: break`：越界即书末。
        break;
      }
      const prepared: PreparedChapter | null =
        await AudioDownloadService.prepareChapter(context, book, chapter, settings);
      if (prepared === null) {
        // 上游 `?: continue`：准备失败不计入连续失败（正文读不出来不是引擎的问题）。
        continue;
      }
      if (ReadAloudPreSynthesizer.generation !== generation) {
        return;
      }
      const chapterFailed: boolean = await ReadAloudPreSynthesizer.synthesizeChapter(context,
        bookUrl, prepared, settings, catalog, baseRoute, rate, concurrency, generation,
        selection.engineId);
      if (ReadAloudPreSynthesizer.generation !== generation) {
        return;
      }
      consecutiveFailures = chapterFailed ? consecutiveFailures + 1 : 0;
      done++;
      console.info(`[PreSynthesis] +${offset} 章「${prepared.title}」`
        + `${chapterFailed ? '失败' : '完成'} cues=${prepared.units.length} 连续失败=${consecutiveFailures}`);
    }
    console.info(`[PreSynthesis] 结束 预合成 ${done} 章`);
  }

  /**
   * 整章的默认路由。与 `AudioDownloadService.resolveRoute` 同构，但不需要它那套
   * 「HTTP 源没配就整批退出」的判据 —— 预合成的默认路由只是个兜底，
   * 真正决定每句用哪个引擎的是 `routeCueVoice`。
   */
  private static baseRouteOf(selection: ReadAloudEngineSelection,
    catalog: CueEngineCatalog): DownloadRoute {
    if (selection.engineType === READ_ALOUD_VOICE_ENGINE_CLOUD) {
      return {
        engineType: READ_ALOUD_VOICE_ENGINE_CLOUD,
        source: null,
        engine: catalog.cloudEngines.get(selection.engineId) ?? null,
        voice: null
      };
    }
    if (selection.engineType === READ_ALOUD_VOICE_ENGINE_HTTP) {
      return {
        engineType: READ_ALOUD_VOICE_ENGINE_HTTP,
        source: catalog.httpSources.get(selection.engineId) ?? null,
        engine: null,
        voice: null
      };
    }
    return {
      engineType: READ_ALOUD_VOICE_ENGINE_SYSTEM,
      source: null,
      engine: null,
      voice: null
    };
  }

  /**
   * 合成一章的所有 cue。返回 true 表示该章判为失败（失败句数超过一半）。
   *
   * 对齐上游 `synthesizeChapterCues`（`HttpReadAloudService.kt:1131-1168`）：
   * `Semaphore(concurrency)` 限并发，逐 cue 路由、跳过系统引擎、认缓存去重、
   * 失败重试一次、仍失败写静音占位并计失败。
   */
  private static async synthesizeChapter(context: Context, bookUrl: string,
    prepared: PreparedChapter, settings: ReadAloudSettingsSnapshot,
    catalog: CueEngineCatalog, baseRoute: DownloadRoute, rate: number,
    concurrency: number, generation: number, defaultVoiceId: string): Promise<boolean> {
    // 与实时朗读同一份切分结果，才能保证逐句的音色与文件名都对得上
    // （上游 `getPreDownloadChapter` 里 `buildPlaybackQueue(bookUrl, plan)` 也是同一套）。
    // 与实时朗读、整章下载同一套构造（`Index.configureCueRouting` / `AudioDownloadService.run`）：
    // 默认音色取引擎选中态的 engineId，多角色开关取设置。三处必须一致，否则
    // 预合成的音色与实际播放的音色不是同一条，缓存对不上。
    const queue: ReadAloudPlaybackQueue = await buildCueQueue(context, bookUrl, prepared.units,
      defaultVoiceId, settings.useMultiSpeaker);
    let failedCount: number = 0;
    let cursor: number = 0;
    const total: number = prepared.units.length;

    // 手写并发池：ArkTS 没有 Semaphore，用 N 条 lane 抢同一个游标。
    const laneCount: number = Math.max(1, Math.min(concurrency, total));
    const lanes: Promise<void>[] = [];
    for (let lane = 0; lane < laneCount; lane++) {
      lanes.push((async (): Promise<void> => {
        while (true) {
          if (ReadAloudPreSynthesizer.generation !== generation) {
            return;
          }
          const index: number = cursor;
          cursor++;
          if (index >= total) {
            return;
          }
          const unit: SpeechUnit | undefined = prepared.units[index];
          if (unit === undefined) {
            continue;
          }
          // 上游 `speechText(raw)`：送合成前去掉角色标记，否则会念出「<<角色名>>」。
          const content: string = CastMarkers.strip(unit.text).trim();
          if (content.length === 0) {
            continue;
          }
          const voice: ReadAloudVoice = routeCueVoice(queue, index, catalog);
          // 上游 `if (routedVoice.engineType == ENGINE_SYSTEM) return@async`：
          // 系统 TTS 直接播、不落文件，预合成没有意义。
          if (voice.engineType === READ_ALOUD_VOICE_ENGINE_SYSTEM) {
            continue;
          }
          const route: DownloadRoute =
            AudioDownloadService.routeForVoice(catalog, voice, baseRoute) ?? baseRoute;
          const ok: boolean = await ReadAloudPreSynthesizer.synthesizeCue(context, prepared.title,
            unit, content, voice, route, rate);
          if (!ok) {
            failedCount++;
          }
        }
      })());
    }
    await Promise.all(lanes);
    return failedCount > Math.trunc(total / 2);
  }

  /**
   * 合成单句并落进缓存，失败重试一次。返回 false 表示最终仍失败（已写静音占位）。
   *
   * 缓存文件名与实时朗读 `HttpTtsPlayer` 的缓存键同源：
   * 上游是 `md5SpeakFileName(content, chapterTitle, sourceKey)` 落到持久目录 `ttsFolderPath`；
   * 本地没有那个目录层，缓存是 `cacheDir/legado_preload_<cacheKey>.audio`，
   * `cacheKey` 与播放侧 `HttpTtsPlayer.cacheKey` 完全一致 —— 只有这样才能真命中。
   */
  private static async synthesizeCue(context: Context, chapterTitle: string, unit: SpeechUnit,
    content: string, voice: ReadAloudVoice, route: DownloadRoute, rate: number): Promise<boolean> {
    // 上游 `hasSpeakFile(fileName)` 先判：已经有完整缓存就不再请求 TTS。
    const cached: string = ReadAloudPreSynthesizer.cachedFile(context, route, voice, content, rate);
    if (cached.length > 0) {
      return true;
    }
    for (let attempt = 0; attempt <= ReadAloudPreSynthesizer.RETRY_TIMES; attempt++) {
      if (attempt > 0) {
        await ReadAloudPreSynthesizer.sleep(ReadAloudPreSynthesizer.RETRY_DELAY_MS);
      }
      const output: string = ReadAloudPreSynthesizer.partPath(context, route, voice, content, rate);
      try {
        const ok: boolean = await AudioDownloadService.withTimeout(
          AudioDownloadService.synthesize(context, route, voice, content, output),
          ReadAloudPreSynthesizer.SENTENCE_TIMEOUT_MS,
          `${chapterTitle} ${content.substring(0, 12)}`);
        if (!ok) {
          ReadAloudPreSynthesizer.safeUnlink(output);
          continue;
        }
        // 与上游 `commitSpeakPart` 同义：只有合成成功才把临时名改到正式缓存名，
        // 播放侧永远只会看到完整文件（半截文件会被 AVPlayer 判成 Source error）。
        const target: string = ReadAloudPreSynthesizer.cachePath(context, route, voice, content, rate);
        try {
          if (fs.accessSync(target)) {
            fs.unlinkSync(target);
          }
          fs.renameSync(output, target);
          // 上游 `HttpReadAloudService.kt:1249` 预合成成功后同样写索引，
          // 这样缓存管理页里预合成产物也能显示「合成的是哪段话」。
          TtsCacheTextIndex.put(context, ReadAloudPreSynthesizer.baseNameOf(target), content);
          return true;
        } catch (error) {
          console.warn(`[PreSynthesis] 落缓存失败 ${chapterTitle}: `
            + `${error instanceof Error ? error.message : String(error)}`);
          ReadAloudPreSynthesizer.safeUnlink(output);
          return false;
        }
      } catch (error) {
        console.warn(`[PreSynthesis] 合成失败 ${chapterTitle} 第 ${attempt + 1} 次: `
          + `${error instanceof Error ? error.message : String(error)}`);
        ReadAloudPreSynthesizer.safeUnlink(output);
      }
    }
    // 上游 `createSilentSound(fileName)`：重试仍失败就写一份静音占位。
    // 占位不被 `cachedFile` 认作命中（对齐上游 `hasSpeakFile` 有意不认占位），
    // 只是给「这一格确实失败了」留一个标记，避免同一轮反复重试。
    ReadAloudPreSynthesizer.createSilentPlaceholder(
      ReadAloudPreSynthesizer.cachePath(context, route, voice, content, rate));
    return false;
  }

  /** 缓存键：与播放侧 `HttpTtsPlayer.cacheKey` 必须逐字一致，否则预合成了也命不中。 */
  private static cacheKeyOf(route: DownloadRoute, voice: ReadAloudVoice, content: string,
    rate: number): string {
    // 云引擎与系统引擎没有 HttpTts 源对象，`cacheKey` 走不到；它们各自的合成器
    // 也不认这套键（云引擎按 `sourceKeyForCue` 分三支算，系统引擎根本不落文件）。
    // 预合成只对 HTTP 源有意义，这一点与上游 `hasFileSynthesisCue` 的判据一致。
    if (route.source === null) {
      return '';
    }
    return HttpTtsPlayer.cacheKey(route.source, voice, rate, content, '');
  }

  private static cachePath(context: Context, route: DownloadRoute, voice: ReadAloudVoice,
    content: string, rate: number): string {
    const key: string = ReadAloudPreSynthesizer.cacheKeyOf(route, voice, content, rate);
    if (key.length === 0) {
      return '';
    }
    // 前缀与 `HttpTtsPlayer.CACHE_PREFIXES` 里的 `legado_preload_` 一致：
    // 这样 `audioCacheCleanTime` 的定时清理与缓存占用统计都会把它算进去。
    return `${context.cacheDir}/legado_preload_${key}.audio`;
  }

  private static partPath(context: Context, route: DownloadRoute, voice: ReadAloudVoice,
    content: string, rate: number): string {
    const target: string = ReadAloudPreSynthesizer.cachePath(context, route, voice, content, rate);
    return target.length === 0 ? '' : `${target}.part`;
  }

  /** 缓存文件名去掉目录与扩展名（与 `TtsCacheTextIndex` 的键口径一致）。 */
  private static baseNameOf(path: string): string {
    const slash: number = path.lastIndexOf('/');
    const name: string = slash >= 0 ? path.substring(slash + 1) : path;
    const dot: number = name.lastIndexOf('.');
    return dot > 0 ? name.substring(0, dot) : name;
  }

  /** 已有完整缓存就返回路径；没有、半截、无声占位都返回空串（对齐上游 `hasSpeakFile`）。 */
  private static cachedFile(context: Context, route: DownloadRoute, voice: ReadAloudVoice,
    content: string, rate: number): string {
    const path: string = ReadAloudPreSynthesizer.cachePath(context, route, voice, content, rate);
    if (path.length === 0) {
      return '';
    }
    try {
      if (!fs.accessSync(path)) {
        return '';
      }
      if (fs.statSync(path).size <= 0) {
        return '';
      }
    } catch (error) {
      return '';
    }
    return appContainer().readAloudAudio.isSilentPlaceholder(path) ? '' : path;
  }

  /**
   * 写一份静音占位。上游 `createSilentSound` 拷的是 `R.raw.silent_sound`，
   * 本地没有那份资源，用同长度的空字节流代替 —— 判据只比较文件大小
   * （`ReadAloudAudioRepository.isSilentPlaceholder` 看 `SILENT_SOUND_BYTES`），
   * 内容不会被播放（播放侧 `hasSpeakFile` 不认占位，会重新合成）。
   */
  private static createSilentPlaceholder(path: string): void {
    if (path.length === 0) {
      return;
    }
    try {
      appContainer().readAloudAudio.writeSilentPlaceholder(path);
    } catch (error) {
      console.warn('[PreSynthesis] 写静音占位失败');
    }
  }

  private static safeUnlink(path: string): void {
    if (path.length === 0) {
      return;
    }
    try {
      if (fs.accessSync(path)) {
        fs.unlinkSync(path);
      }
    } catch (error) {
      // 删不掉不影响结果
    }
  }

  private static sleep(ms: number): Promise<void> {
    return new Promise<void>((resolve: () => void): void => {
      setTimeout(resolve, ms);
    });
  }
}
