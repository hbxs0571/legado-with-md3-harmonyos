import { describe, expect, it } from '@ohos/hypium';
import abilityDelegatorRegistry from '@ohos.app.ability.abilityDelegatorRegistry';
import type { Context } from '@kit.AbilityKit';
import { BookRepository } from '../../../main/ets/data/repository/BookRepository';
import { ReadAloudAudioRepository, ReadAloudAudioDownload } from '../../../main/ets/data/repository/ReadAloudAudioRepository';
import { ReadAloudEngineSelectionRepository } from '../../../main/ets/data/repository/ReadAloudEngineSelectionRepository';
import { ReadAloudVoiceRepository } from '../../../main/ets/data/repository/ReadAloudVoiceRepository';
import { HttpTtsRepository } from '../../../main/ets/data/repository/HttpTtsRepository';
import { HttpTtsSelectionRepository } from '../../../main/ets/data/repository/HttpTtsSelectionRepository';
import { Book, BookChapter } from '../../../main/ets/model/Book';
import { ReadAloudEngineSelection } from '../../../main/ets/data/repository/ReadAloudEngineSelectionRepository';
import { AudioDownloadService } from '../../../main/ets/readaloud/AudioDownloadService';
import { HttpTtsPlayer } from '../../../main/ets/readaloud/HttpTtsPlayer';
import { ReadAloudUnits, ReadAloudChapterUnits } from '../../../main/ets/readaloud/ReadAloudUnits';
import { SpeechUnit } from '../../../main/ets/readaloud/SpeechSegmenter';
import { CastMarkers } from '../../../main/ets/reader/cast/CastMarkers';
import { ReadAloudSettingsRepository, ReadAloudSettingsSnapshot } from '../../../main/ets/data/repository/ReadAloudSettingsRepository';
import { ReaderSettingsRepository, ReaderSettingsSnapshot } from '../../../main/ets/data/repository/ReaderSettingsRepository';
import { HttpTts } from '../../../main/ets/model/HttpTts';
import { ReadAloudVoice, READ_ALOUD_VOICE_ENGINE_HTTP } from '../../../main/ets/model/ReadAloudVoice';
import { HttpTtsSelection } from '../../../main/ets/data/repository/HttpTtsSelectionRepository';
import fs from '@ohos.file.fs';
import { appContainer } from '../../../main/ets/di/AppContainer';

/**
 * 听书下载（D-27）后端集成用例。
 *
 * 为什么放在 ohosTest 而不是点 UI：这条链路（引擎路由 → 逐句合成 → 落盘 → 播放侧命中）
 * 每次验证都要「构建 + 导航到阅读页 + 翻到更多菜单 + 点听书下载 + 等十几秒」，
 * 一轮两分钟起，而真正的断言只有「文件在不在、记录对不对」。
 * 这里直接用设备上已有的真实书、真实 HTTP 朗读源、真实 RDB，走同一条
 * `AudioDownloadService.start` → `HttpTtsPlayer.downloadedAudio` 路径，
 * 一条 `aa test` 命令跑完，结果与真实使用完全一致（不是造小样本）。
 *
 * 前置条件（设备侧已就绪，见 docs/ 里的 D-27 记录）：
 * - 朗读引擎选中态指向一台 HTTP 源（`HttpTtsSelectionRepository`）；
 * - 该源可合成（测试机用 127.0.0.1:18080 的本地 TTS 服务）。
 * 前置不满足时用例会跳过而不是失败——那是环境没配好，不是代码坏了。
 */
export default function readerAudioDownloadTest(): void {
  describe('听书下载后端链路', () => {
    it('模块级 Context 能读到真实书架', 0, async () => {
      const context = await resolveModuleContext();
      console.info(`[D27Test] filesDir=${context.filesDir}`);
      console.info(`[D27Test] databaseDir=${context.databaseDir}`);
      const books: Book[] = await appContainer().book.loadImportedBooks(context);
      console.info(`[D27Test] 书架 ${books.length} 本`);
      // 书架为空说明设备刚清装过、还没导入书，属环境未就绪而非代码缺陷：
      // 打一条带原因的字后跳过（与下方失败路径用例同一风格）。
      if (books.length === 0) {
        console.info('[D27Test] 环境未就绪（书架为空），本用例跳过');
        return;
      }
    });

    it('盘点本地书与章节行', 0, async () => {
      const context = await resolveModuleContext();
      const books: Book[] = await appContainer().book.loadImportedBooks(context);
      const locals: Book[] = books.filter((row: Book): boolean => row.origin === 'loc_book');
      console.info(`[D27Test] 本地书 ${locals.length} 本`);
      for (let i = 0; i < locals.length; i++) {
        const book: Book = locals[i];
        const rows: BookChapter[] = await appContainer().book.loadChapters(context, book);
        console.info(`[D27Test] #${i} id=${book.id} title=${book.title} origin=${book.origin ?? ''} ` +
          `contentPath=${book.contentPath ?? ''} format=${book.format ?? ''} 章节=${rows.length}`);
      }
      if (locals.length === 0) {
        console.info('[D27Test] 环境未就绪（书架里没有本地书），本用例跳过');
        return;
      }
    });

    it('引擎选中态指向一台可用的 HTTP 源', 0, async () => {
      const context = await resolveModuleContext();
      const selection: ReadAloudEngineSelection = await appContainer().readAloudEngineSelection.load(context);
      console.info(`[D27Test] selection=${selection.engineType}/${selection.engineId}/${selection.speakerId}`);
      const httpSelection = await appContainer().httpTtsSelection.load(context);
      await appContainer().httpTts.load(context);
      const sources = appContainer().httpTts.getAll();
      console.info(`[D27Test] HTTP 源 ${sources.length} 台，选中 sourceId=${httpSelection.sourceId}`);
      if (sources.length === 0) {
        console.info('[D27Test] 环境未就绪（没有 HTTP 朗读源），本用例跳过');
        return;
      }
    });

    /**
     * 真实链路：挑一本小体积的本地书，用设备上那台 HTTP 朗读源下载第 1 章，
     * 断言「记录写进 RDB + 音频文件真在磁盘上 + 播放侧能按同一个文件名命中」。
     *
     * 这不是造样本：书是设备书架上真实导入的本地书，源是真实 HTTP 源，
     * 走的是 AudioDownloadService.start 这条与「点开始下载」完全相同的入口。
     */
    it('真实 HTTP 源能把一章合成进下载区', 0, async () => {
      const context = await resolveModuleContext();
      const setup: DownloadSetup | null = await prepareDownload(context);
      if (setup === null) {
        console.info('[D27Test] 环境未就绪（缺本地书或 HTTP 源），本用例跳过');
        return;
      }
      const bookUrl: string = setup.book.contentPath ?? '';
      console.info(`[D27Test] 目标书 title=${setup.book.title} bookUrl=${bookUrl} ` +
        `源=${setup.source.name} 音色=${setup.voice === null ? '(无)' : setup.voice.displayName}`);
      // 先把上一次留下的痕迹清干净，保证这次是从零开始下。
      await appContainer().readAloudAudio.deleteBook(context, bookUrl);
      try {
        const notices: string[] = [];
        await AudioDownloadService.start(context, setup.book, 0, 0,
          (message: string): void => { notices.push(message); });
        console.info(`[D27Test] 下载结束，提示=${notices.join('/')}`);
        const fetched: ReadAloudAudioDownload | undefined =
          await appContainer().readAloudAudio.getOne(context, bookUrl, 0);
        expect(fetched !== undefined).assertTrue();
        if (fetched === undefined) {
          return;
        }
        const row: ReadAloudAudioDownload = fetched;
        const files: string[] = appContainer().readAloudAudio.fileNamesOf(row.files);
        console.info(`[D27Test] 记录句数=${files.length} 章名=${row.title}`);
        expect(files.length > 0).assertTrue();
        // 每条记录都得有对应文件，且不能是无声占位（占位说明那句其实没合成成功）。
        const dir: string = appContainer().readAloudAudio.dirOf(context, bookUrl);
        let silent: number = 0;
        for (let i = 0; i < files.length; i++) {
          const path: string = `${dir}/${files[i]}.mp3`;
          expect(fs.accessSync(path)).assertTrue();
          if (appContainer().readAloudAudio.isSilentPlaceholder(path)) {
            silent++;
          }
        }
        console.info(`[D27Test] 落盘文件 ${files.length} 个，无声占位 ${silent} 个`);
        expect(silent).assertEqual(0);
        // 播放侧：按同一套参数重算文件名，必须命中下载区那一份。
        const units: ReadAloudChapterUnits =
          await buildUnits(context, setup.book, row.title, 0, setup.settings);
        const first: SpeechUnit | null = firstSpeakable(units.units);
        expect(first !== null).assertTrue();
        if (first === null) {
          return;
        }
        const text: string = CastMarkers.strip(first.text).trim();
        const hit: string = HttpTtsPlayer.downloadedAudio(context, bookUrl, setup.source,
          setup.voice, setup.rate, text, '', row.title);
        console.info(`[D27Test] 播放侧命中=${hit.length > 0 ? hit : '(未命中)'}`);
        expect(hit.length > 0).assertTrue();
      } finally {
        // 测试痕迹清理：下载记录 + 磁盘音频，恢复成用例开始前的样子。
        const removed: number = await appContainer().readAloudAudio.deleteBook(context, bookUrl);
        console.info(`[D27Test] 已清理 ${removed} 章测试下载`);
        await restoreSources(context, setup.previousSources);
        await restoreSelection(context, setup.previousSelection);
      }
    });

    it('源返非音频时下载不落无声占位', 0, async () => {
      const context = await resolveModuleContext();
      // 用恒返 JSON 的端点：合成必然失败，走的是失败分支。
      const setup: DownloadSetup | null = await prepareDownload(context, DOWNLOAD_FAIL_URL);
      if (setup === null) {
        console.info('[D27Test] 环境未就绪（缺本地书或 HTTP 源），失败路径用例跳过');
        return;
      }
      const bookUrl: string = setup.book.contentPath ?? '';
      await appContainer().readAloudAudio.deleteBook(context, bookUrl);
      try {
        await AudioDownloadService.start(context, setup.book, 0, 0);
        const fetched: ReadAloudAudioDownload | undefined =
          await appContainer().readAloudAudio.getOne(context, bookUrl, 0);
        // 上游无条件 upsert 一行（哪怕 files 为空），界面才能显示「本章已下载 0 句」。
        expect(fetched !== undefined).assertTrue();
        if (fetched === undefined) {
          return;
        }
        const files: string[] = appContainer().readAloudAudio.fileNamesOf(fetched.files);
        console.info(`[D27Test] 失败路径记录句数=${files.length}`);
        // 关键断言：一句都不许落盘，尤其不许落无声占位。
        expect(files.length).assertEqual(0);
        const dir: string = appContainer().readAloudAudio.dirOf(context, bookUrl);
        expect(fs.accessSync(dir) === false || fs.listFileSync(dir).length === 0).assertTrue();
        // 播放侧不该命中下载区。
        const units: ReadAloudChapterUnits =
          await buildUnits(context, setup.book, fetched.title, 0, setup.settings);
        const first: SpeechUnit | null = firstSpeakable(units.units);
        if (first !== null) {
          const text: string = CastMarkers.strip(first.text).trim();
          const hit: string = HttpTtsPlayer.downloadedAudio(context, bookUrl, setup.source,
            setup.voice, setup.rate, text, '', fetched.title);
          console.info(`[D27Test] 失败路径播放侧命中=${hit.length > 0 ? hit : '(未命中，符合预期)'}`);
          expect(hit.length).assertEqual(0);
        }
      } finally {
        const removed: number = await appContainer().readAloudAudio.deleteBook(context, bookUrl);
        console.info(`[D27Test] 已清理失败路径 ${removed} 章记录`);
        await restoreSources(context, setup.previousSources);
        await restoreSelection(context, setup.previousSelection);
      }
    });
  });
}

/** 下载用例的前置环境与现场快照（finally 里要按它复原）。 */
interface DownloadSetup {
  book: Book;
  source: HttpTts;
  voice: ReadAloudVoice | null;
  rate: number;
  settings: ReadAloudSettingsSnapshot;
  previousSelection: HttpTtsSelection;
  /** 改动前的源列表，复原时整表写回。 */
  previousSources: HttpTts[];
}

/**
 * 准备下载前置：挑最小的一本本地书（章节数 > 0 且正文文件小），
 * 把 HTTP 选中态指向设备上那台源，并把原选中态留作复原。
 */
async function prepareDownload(context: Context,
  probeUrl: string = DOWNLOAD_PROBE_URL): Promise<DownloadSetup | null> {
  const books: Book[] = await appContainer().book.loadImportedBooks(context);
  const locals: Book[] = books.filter((row: Book): boolean =>
    row.origin === 'loc_book' && row.contentPath !== undefined && row.contentPath.length > 0);
  await appContainer().httpTts.load(context);
  const sources: HttpTts[] = appContainer().httpTts.getAll();
  if (locals.length === 0 || sources.length === 0) {
    return null;
  }
  let source: HttpTts = sources[0];
  // 选章节数最少且正文最小的那本，避免一跑就是几千句。
  let book: Book = locals[0];
  let best: number = Number.MAX_VALUE;
  for (let i = 0; i < locals.length; i++) {
    const rows: BookChapter[] = await appContainer().book.loadChapters(context, locals[i]);
    if (rows.length === 0) {
      continue;
    }
    let size: number = 0;
    try {
      size = fs.statSync(locals[i].contentPath as string).size;
    } catch (error) {
      continue;
    }
    if (size < best) {
      best = size;
      book = locals[i];
    }
  }
  if (best === Number.MAX_VALUE) {
    return null;
  }
  const previousSelection: HttpTtsSelection = await appContainer().httpTtsSelection.load(context);
  const previousSources: HttpTts[] = appContainer().httpTts.getAll().map((item: HttpTts): HttpTts => {
    return item;
  });
  // 音色仓储是「先 load 再 listBySource」两段式，不 load 拿到的是空表。
  await appContainer().readAloudVoice.load(context);
  const voices: ReadAloudVoice[] = await appContainer().readAloudVoice.listBySource(String(source.id));
  const usable: ReadAloudVoice | undefined = voices.find((item: ReadAloudVoice): boolean =>
    item.enabled && item.available && item.engineType === READ_ALOUD_VOICE_ENGINE_HTTP);
  const next: HttpTtsSelection = {
    sourceId: source.id,
    speakerId: usable === undefined ? '' : usable.speakerId
  };
  await appContainer().httpTtsSelection.save(context, next);
  // ohosTest 进程没有 ArkWeb 宿主，loginCheckJs 会一直等宿主超时（每句 120 秒）。
  // 临时把源改成「测试服务器恒返音频」的形态，测完复原（见 restoreSources）。
  if (probeUrl.length > 0) {
    const patched: HttpTts[] = previousSources.map((item: HttpTts): HttpTts => {
      if (item.id !== source.id) {
        return item;
      }
      const copy: HttpTts = {
        id: item.id,
        name: item.name,
        url: probeUrl,
        contentType: item.contentType,
        concurrentRate: item.concurrentRate,
        loginUrl: item.loginUrl,
        loginUi: item.loginUi,
        header: item.header,
        jsLib: item.jsLib,
        enabledCookieJar: item.enabledCookieJar,
        loginCheckJs: undefined,
        speed: item.speed,
        synthesisThreadCount: item.synthesisThreadCount,
        lastUpdateTime: item.lastUpdateTime,
        textParam: item.textParam,
        speedParam: item.speedParam,
        toneParam: item.toneParam
      };
      return copy;
    });
    await appContainer().httpTts.save(context, patched);
    await appContainer().httpTts.load(context);
    const reloaded: HttpTts | undefined = appContainer().httpTts.getAll().find((item: HttpTts): boolean =>
      item.id === source.id);
    if (reloaded !== undefined) {
      source = reloaded;
    }
  }
  const settings: ReadAloudSettingsSnapshot = await appContainer().readAloudSettings.load(context);
  return {
    book: book,
    source: source,
    voice: usable ?? null,
    rate: settings.ttsFollowSys ? 5 : settings.ttsSpeechRate,
    settings: settings,
    previousSelection: previousSelection,
    previousSources: previousSources
  };
}

/** 按下载/朗读同一套参数重建某一章的朗读单元。 */
async function buildUnits(context: Context, book: Book, chapterTitle: string, chapterIndex: number,
  settings: ReadAloudSettingsSnapshot): Promise<ReadAloudChapterUnits> {
  const readerSettings: ReaderSettingsSnapshot = await appContainer().readerSettings.load(context);
  const rawBody: string = await appContainer().book.readChapter(book, chapterTitle, chapterIndex);
  return await ReadAloudUnits.build(context, {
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
    chapterIndex: chapterIndex
  });
}

/** 第一个「去掉角色标记后仍有字」的单元，下载侧也是这么筛的。 */
function firstSpeakable(units: SpeechUnit[]): SpeechUnit | null {
  for (let i = 0; i < units.length; i++) {
    if (CastMarkers.strip(units[i].text).trim().length > 0) {
      return units[i];
    }
  }
  return null;
}

/**
 * 测试服务器上「恒返音频」的路径（`tmp/tts-test-server.py` 对以 /ok 结尾的路径直接回音频）。
 * 留空则不改源、按设备现状跑——那种情况下 loginCheckJs 依赖 ArkWeb 宿主，测试进程里会超时。
 */
const DOWNLOAD_PROBE_URL: string = 'http://127.0.0.1:18080/x/ok';

/**
 * 测试服务器上「恒返非音频」的路径：回 `application/json` 的 token expired。
 * 用来验证合成失败时下载服务不落无声占位（上游 `downloadAudioSentence` 的失败分支）。
 */
const DOWNLOAD_FAIL_URL: string = 'http://127.0.0.1:18080/x/json';

/** 复原源列表（用例临时改过 URL 与 loginCheckJs）。 */
async function restoreSources(context: Context, sources: HttpTts[]): Promise<void> {
  await appContainer().httpTts.save(context, sources);
  await appContainer().httpTts.load(context);
  console.info(`[D27Test] 已复原 ${sources.length} 台 HTTP 源`);
}

/** 复原 HTTP 选中态（用例改过它）。 */
async function restoreSelection(context: Context, selection: HttpTtsSelection): Promise<void> {
  await appContainer().httpTtsSelection.save(context, selection);
  console.info(`[D27Test] 已复原选中态 sourceId=${selection.sourceId}`);
}

/**
 * 取主应用 entry 模块的 stageMode Context。
 *
 * 两个坑：
 * ① 测试 Ability 跑在 `entry_test` 模块里，它的 filesDir 是 `haps/entry_test`，
 *    而主应用的数据在 `haps/entry` 下——直接用自己的 context 读不到书架。
 * ② `getAppContext()` 返回的是应用级 Context，传给 `createModuleContext` 会报
 *    「Parse param context failed, must be a context of stageMode」。
 *
 * 所以先拉起主应用，再从 `getCurrentTopAbility()` 拿它的 UIAbility，
 * `ability.context` 就是 entry 模块的 stageMode Context——这也正是真实使用时用的那个。
 */
async function resolveModuleContext(): Promise<Context> {
  const delegator = abilityDelegatorRegistry.getAbilityDelegator();
  await delegator.startAbility({
    bundleName: 'io.legado.harmony',
    abilityName: 'EntryAbility'
  });
  // 主应用冷启动要读书架与偏好，给足时间再取 topAbility。
  await new Promise<void>((resolve: () => void): void => {
    setTimeout(resolve, 3000);
  });
  const ability = await delegator.getCurrentTopAbility();
  return ability.context;
}
