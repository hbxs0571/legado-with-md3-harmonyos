/**
 * `MangaReaderDataGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/manga/MangaReaderDataRepository.kt`（268 行）
 * 与 `MangaChapterPageLoader.kt`。
 *
 * 逐方法对照：
 *
 * | 上游 | 本地落地 |
 * | --- | --- |
 * | `observeBookPresentation` = `bookDao.flowGetBook().map{…}` | 一次性读库取 `mangaScrollMode` / `webtoonSidePaddingDp` |
 * | `openBook` 十步 | 见 `openBook` 内逐条注释 |
 * | `loadChapter` = `chapterDao.getChapter ?: throw` + `chapterPageLoader.load` | 见 `loadChapter` |
 * | `prefetchChapter` = `bookCacheDownloadGateway.start(ReadPreload)` | 同左 |
 * | `retainChapterResources` / `releaseAllChapterResources` | 保留窗口记账（见下） |
 * | `persistProgress` = 写四个字段 + `bookDao.update` | `BookDao.upReadAloudProgress`（窄更新，不覆盖整行） |
 * | `resume` / `pause` / `syncProgress` | 见对应方法 |
 *
 * ## 三处必须说明的本地差异（都不是「简化」，是平台/本仓形态决定的）
 *
 * 1. **`LocalMangaLoader` 不移植**。上游它负责把 cbz/zip/目录形式的漫画拆成章节、按需解压出图片。
 *    本地漫画书（`data/ArchiveImporter.ets:222 importComicArchive`）在**导入时**就已经拆成
 *    「一章一图」的 TXT：正文里直接是 `[[EPUB_IMAGE:file://…]]` 标记，图片落在
 *    `${filesDir}/book-images/<bookId>/`。所以 `loadChapter` 只要从正文抽标记即可，
 *    既不需要解压 CBZ，也不需要移植 `LocalMangaLoader` 与 `local-manga` 目录。
 *
 * 2. **`retainChapterResources` / `releaseAllChapterResources` 只做窗口记账，不删磁盘缓存**。
 *    上游 `MangaChapterPageLoader.retain` 关闭的是**内存里已解码的章节位图**
 *    （`retainedChapters` 里的 `LoadedChapter`），**不动磁盘 `.nb` 缓存**——删了会把离线缓存
 *    一起清掉。本地阅读器没有「已解码位图常驻池」（图片由 ArkUI `Image` 按 URI 自行管理），
 *    因此这里如实只维护保留窗口集合，`releaseAllChapterResources` 清空它。
 *    若日后本地引入位图池，挂在这里即可，调用方语义不变。
 *
 * 3. **`isLocalModified` 无对应物**。上游 `BookExtensions.kt:618`
 *    `isLocal && LocalBook.getLastModified(this) > latestChapterTime` 依赖 Android 的文件
 *    最后修改时间与本地书的 `latestChapterTime` 比较。本地 `Book.latestChapterTime` 在
 *    导入时写 `Date.now()`（`ArchiveImporter.ets:297`），本地 TXT 导入后不会原地改写
 *    （重复导入走「先删旧副本再拷新文件」，`BookRepository.ets:917`），因此这个条件在本地
 *    恒为 false。这里**保留判断位置并写成 `false` 注释说明**，而不是删掉分支——将来若引入
 *    「外部改写本地书」的路径，改这一处即可。
 */
import { fileIo } from '@kit.CoreFileKit';
import { Book, BookChapter } from '../../model/Book';
import { MangaBookState, MangaBookPresentation, MangaChapterContent, MangaPageContent,
  MangaProgressState, OpenedMangaBook } from '../../domain/model/manga/MangaReaderSessionModels';
import { MangaReaderDataGateway } from '../../domain/gateway/MangaReaderDataGateway';
import { ReadingProgress } from '../../domain/model/ReadingProgress';
import { ReadRecordSession } from '../../model/ReadRecord';
import { appContainer } from '../AppContainer';
import { appContext } from '../AppContext';
import { AppLog } from '../../lib/AppLog';
import { BookChapterDao } from '../../data/dao/BookChapterDao';
import { BookDao } from '../../data/dao/BookDao';
import { BookSourceRuntime } from '../../bookSource/BookSourceRuntime';
import { OnlineBookService } from '../../bookSource/OnlineBookService';
import { RefreshTocUseCase } from '../../domain/usecase/RefreshTocUseCase';
import { AddBookUseCase } from '../../domain/usecase/AddBookUseCase';
import { RemoteBookDetail } from '../../bookSource/SourceModels';
import { cacheDownloadRequest, chapterSelectionSingle, CACHE_DOWNLOAD_SOURCE_READ_PRELOAD } from '../../model/cache/CacheDownloadModels';
import { WebDavConfigStore, WebDavSettings } from '../../lib/WebDavConfig';
import { BackupRunner, BACKUP_MODE_BOTH } from '../../help/storage/BackupRunner';

/** 上游 `MangaReaderDataRepository` 里的阈值：会话短于 10 秒不记阅读记录。 */
const MIN_READ_SESSION_MS: number = 10000;
/** 自动备份间隔（上游 `Backup.kt:114` 的 `TimeUnit.DAYS.toMillis(1)`）。 */
const AUTO_BACKUP_INTERVAL_MS: number = 86400000;
/** 正文里的图片标记（与 `pages/ReaderPage.ets:9837` 同一份正则）。 */
const IMAGE_MARK_PATTERN: RegExp = /\[\[EPUB_IMAGE:([^;\]\r\n]+)(?:;[^\]\r\n]*)?\]\]/g;

export class MangaReaderDataGatewayImpl implements MangaReaderDataGateway {
  /**
   * 阅读计时起点（上游 `private var readingStartedAt: Long? = null`）。
   * 进程级共享，且**上游 `resume` 不看 bookUrl**——只记第一次进入的时间。
   */
  private readingStartedAt: number | undefined = undefined;

  /**
   * 保留窗口：bookUrl → 当前会话认为「活着」的章节下标集合。
   * 上游是 `retainedChapters: MutableMap<Pair<String, Int>, LoadedChapter>`，
   * 本地只记下标（理由见文件头第 2 条）。
   */
  private retained: Map<string, Set<number>> = new Map<string, Set<number>>();

  /**
   * 上游 `observeBookPresentation`：`flowGetBook(bookUrl)` 映射成两个排版字段。
   * 本地没有 Flow，一次性取；调用方在打开时读一次即可。
   */
  async observeBookPresentation(bookUrl: string): Promise<MangaBookPresentation> {
    const book: Book | undefined = await appContainer().book.getBookByUrl(appContext(), bookUrl);
    return {
      scrollMode: book === undefined ? undefined : book.mangaScrollMode,
      sidePaddingDp: book === undefined ? undefined : book.webtoonSidePaddingDp
    };
  }

  /**
   * 上游 `openBook(bookUrl, inBookshelf, chapterChanged)`（`MangaReaderDataRepository.kt:60-142`）。
   * 十步顺序逐条照搬，见每步注释。
   */
  async openBook(bookUrl: string | undefined, inBookshelf: boolean,
    chapterChanged: boolean): Promise<OpenedMangaBook> {
    const context = appContext();
    const repository = appContainer().book;
    // ① bookUrl 为空/空串时回退「最近阅读的那本」，两处都没有就是没书可读。
    let book: Book | undefined = undefined;
    if (bookUrl !== undefined && bookUrl.length > 0) {
      book = await repository.getBookByUrl(context, bookUrl);
    }
    if (book === undefined) {
      book = await repository.lastReadBook(context);
    }
    if (book === undefined) {
      throw new Error('No books');
    }
    // ② 本地书要确认副本文件还在（上游 `LocalBook.getBookInputStream` 成功即算存在）。
    if (book.isLocal && !MangaReaderDataGatewayImpl.localBookExists(book)) {
      throw new Error('No books');
    }
    const key: string = repository.bookUrlOf(book);
    const sourceUrl: string = book.origin ?? '';
    const sourceExists: boolean = sourceUrl.length > 0 && BookSourceRuntime.resolve(sourceUrl) !== null;
    let working: Book = repository.copyBook(book);
    // ④ 在线书目录地址为空时先取详情（上游 `WebBook.getBookInfoAwait(source, book, canReName=false)`）。
    if (!working.isLocal && (working.tocUrl ?? '').length === 0) {
      if (!sourceExists) {
        throw new Error('Failed to load details');
      }
      const detail: RemoteBookDetail = await BookSourceRuntime.detail(sourceUrl, key, null, working.infoHtml ?? '');
      const merged: Book = AddBookUseCase.mergeInto(working, detail);
      // 上游 bookUrl 可能因详情页重定向而变化：变了就换主键（删旧行插新行 + 搬缓存目录）。
      const newKey: string = repository.bookUrlOf(merged);
      if (newKey === key) {
        await repository.saveImportedBooks(context, [merged]);
      } else {
        await repository.changeSourceBook(context, key, merged);
        OnlineBookService.moveCacheFolder(context, working, merged);
      }
      working = merged;
    }
    const bookKey: string = repository.bookUrlOf(working);
    // ⑤ 先数一遍库里已有的章节。
    let chapterCount: number = await BookChapterDao.getChapterCount(context, bookKey);
    // ⑥ 没有目录就重建。上游条件还有 `|| book.isLocalModified()`，本地恒 false（见文件头第 3 条）。
    if (chapterCount === 0) {
      chapterCount = await this.rebuildChapters(context, working, sourceUrl, sourceExists);
    }
    // ⑦ 重建后仍为空时再查一次（上游同款二次确认，防止 count 与 insert 之间的时序差）。
    if (chapterCount === 0) {
      chapterCount = await BookChapterDao.getChapterCount(context, bookKey);
    }
    // ⑧ 模拟追读下的「可读章数」。
    const simulatedCount: number = MangaReaderDataGatewayImpl.simulatedChapterCount(working, chapterCount);
    // ⑨ 落回安全章号（书可能被别处改过进度，或模拟追读让总章数变少）。
    const rawIndex: number = working.chapterIndex ?? 0;
    const safeChapter: number = Math.max(0, Math.min(Math.max(simulatedCount - 1, 0), rawIndex));
    // ⑩ 只有「不是外部目录选章」时才去比云端进度：外部选章已由目录页落库，
    //    这里再比一次会把用户刚选的章冲掉（上游 `externallySelectedSameBook` 同义）。
    const newerProgress: MangaProgressState | undefined =
      chapterChanged ? undefined : await this.findNewerProgress(working);
    // 目录标题全量带上：章节切换时图片还没解码，先靠标题占位。
    const chapters: BookChapter[] = await repository.getChapterList(context, bookKey);
    const titles: string[] = [];
    for (let index = 0; index < chapters.length; index++) {
      titles.push(chapters[index].title);
    }
    const source = BookSourceRuntime.resolve(sourceUrl);
    const state: MangaBookState = {
      bookUrl: bookKey,
      name: working.title,
      author: working.author,
      coverUrl: working.coverUri,
      customCoverUrl: working.customCoverUri,
      sourceOrigin: working.origin,
      sourceName: source === null ? '' : source.bookSourceName,
      sourceType: source === null ? undefined : source.bookSourceType,
      inBookshelf: inBookshelf,
      scrollMode: working.mangaScrollMode,
      sidePaddingDp: working.webtoonSidePaddingDp,
      isLocal: working.isLocal,
      chapterTitles: titles
    };
    return {
      book: state,
      chapterIndex: safeChapter,
      pageIndex: Math.max(0, working.androidCharacterPosition ?? 0),
      chapterCount: simulatedCount,
      newerProgress: newerProgress
    };
  }

  /**
   * 上游第 ⑥ 步：重建目录。
   * 在线书走 `RefreshTocUseCase`（它已实现「取详情 → preUpdateJs → 取目录 → 五计数 → sync → 落库」
   * 全套，见 `data/RefreshTocUseCase.ets:50`）；本地书走 TXT 目录重切（`refreshToc`）。
   */
  private async rebuildChapters(context: Context, book: Book, sourceUrl: string,
    sourceExists: boolean): Promise<number> {
    const repository = appContainer().book;
    if (book.isLocal) {
      // 上游本地分支：`LocalBook.getChapterList(book)` 后整本重建。
      // 本地等价物是 `refreshToc`（按当前启用的 TXT 目录规则重切并落库），只对本地 txt 有效。
      if (book.format !== 'txt') {
        return 0;
      }
      const refreshed = await repository.refreshToc(book);
      return refreshed.chapters.length;
    }
    if (!sourceExists) {
      throw new Error('Failed to load chapters list');
    }
    const outcome = await RefreshTocUseCase.execute(context, repository.bookUrlOf(book));
    return outcome.chapters.length;
  }

  /**
   * 上游 `loadChapter` + `MangaChapterPageLoader.load`。
   *
   * 上游从 `BookHelp.getContent` 拿正文、`BookHelp.flowImages` 抽图片 URL；
   * 本地 `BookRepository.readChapter` 已经走完「缓存优先 + 网络兜底 + 图片落盘改写」，
   * 正文里的 `<img>` 已被换成 `[[EPUB_IMAGE:本地路径]]`（在线书由 `ensureChapterImages`
   * 做，本地漫画书导入时就是这个形态），所以这里按标记抽页面。
   */
  async loadChapter(bookUrl: string, chapterIndex: number): Promise<MangaChapterContent> {
    const context = appContext();
    const repository = appContainer().book;
    const book: Book | undefined = await repository.getBookByUrl(context, bookUrl);
    if (book === undefined) {
      throw new Error('No books');
    }
    const chapter: BookChapter | undefined = await BookChapterDao.getChapterByIndex(context, bookUrl, chapterIndex);
    if (chapter === undefined) {
      throw new Error('Failed to load chapters list');
    }
    const body: string = await repository.readChapter(book, chapter.title, chapterIndex, undefined, [chapter]);
    const pages: MangaPageContent[] = MangaReaderDataGatewayImpl.pagesOf(body);
    // 上游：`imageUrls.isEmpty() && !chapter.isVolume` 抛 content_empty；卷标题允许没有图。
    if (pages.length === 0 && chapter.isVolume !== true) {
      throw new Error('No content');
    }
    return {
      chapterIndex: chapter.index,
      chapterTitle: chapter.title,
      chapterUrl: chapter.url.length > 0 ? chapter.url : undefined,
      pages: pages,
      isVolume: chapter.isVolume === true,
      chapterSubject: MangaReaderDataGatewayImpl.chapterSubjectOf(chapter)
    };
  }

  /**
   * 上游 `prefetchChapter`：本地书直接 return（本地书没有「下载」这一步），
   * 在线书丢给缓存下载队列，来源标 `readPreload`。
   */
  async prefetchChapter(bookUrl: string, chapterIndex: number): Promise<void> {
    const context = appContext();
    const book: Book | undefined = await appContainer().book.getBookByUrl(context, bookUrl);
    if (book === undefined) {
      return;
    }
    if (book.isLocal) {
      return;
    }
    await appContainer().bookCacheDownloadGateway.start(
      cacheDownloadRequest(bookUrl, chapterSelectionSingle(chapterIndex), CACHE_DOWNLOAD_SOURCE_READ_PRELOAD));
  }

  /** 见文件头第 2 条：只记账，不删磁盘缓存。 */
  async retainChapterResources(bookUrl: string, chapterIndexes: number[]): Promise<void> {
    this.retained.set(bookUrl, new Set<number>(chapterIndexes));
  }

  /** 见文件头第 2 条。 */
  async releaseAllChapterResources(): Promise<void> {
    this.retained.clear();
  }

  /**
   * 上游 `persistProgress`：写 `durChapterIndex/durChapterPos/durChapterTitle/durChapterTime`。
   * 上游是 `bookDao.update(book)` 整行写；本地改用 `BookDao.upReadAloudProgress` 窄更新，
   * 净效果一致（四个字段 + `lastCheckCount = 0`）且不会把别人并发改的列冲掉。
   */
  async persistProgress(bookUrl: string, chapterIndex: number, pageIndex: number): Promise<void> {
    const context = appContext();
    const chapter: BookChapter | undefined = await BookChapterDao.getChapterByIndex(context, bookUrl, chapterIndex);
    const title: string | undefined = chapter === undefined ? undefined : chapter.title;
    await BookDao.upReadAloudProgress(context, bookUrl, chapterIndex, pageIndex, title, Date.now());
  }

  /** 上游 `applyProgress` = `persistProgress(progress.chapterIndex, progress.pageIndex)`。 */
  async applyProgress(bookUrl: string, progress: MangaProgressState): Promise<void> {
    await this.persistProgress(bookUrl, progress.chapterIndex, progress.pageIndex);
  }

  /** 上游 `resume`：只记第一次进入的时间，**不看 bookUrl**。 */
  async resume(bookUrl: string): Promise<void> {
    if (this.readingStartedAt === undefined) {
      this.readingStartedAt = Date.now();
    }
  }

  /**
   * 上游 `pause(bookUrl, inBookshelf)`（`MangaReaderDataRepository.kt:194-214`）：
   * ① 取计时起点并清空；② 短于 10 秒不记；③ 记一条阅读会话；
   * ④ 开了「增强同步」才上传进度；⑤ 在架书才跑自动备份。
   */
  async pause(bookUrl: string, inBookshelf: boolean): Promise<void> {
    const start: number | undefined = this.readingStartedAt;
    if (start === undefined) {
      return;
    }
    this.readingStartedAt = undefined;
    const context = appContext();
    const repository = appContainer().book;
    const book: Book | undefined = await repository.getBookByUrl(context, bookUrl);
    if (book === undefined) {
      return;
    }
    const end: number = Date.now();
    // ③ 短会话不记：上游 `if (end - start >= 10_000)`。
    if (end - start >= MIN_READ_SESSION_MS) {
      const session: ReadRecordSession = {
        deviceId: '',
        bookName: book.title,
        bookAuthor: book.author,
        bookUrl: bookUrl,
        startTime: start,
        endTime: end,
        chapterIndex: book.chapterIndex ?? 0
      };
      try {
        await appContainer().readRecord.saveSession(context, session);
      } catch (error) {
        AppLog.put(`保存阅读会话失败：${error instanceof Error ? error.message : String(error)}`);
      }
    }
    // ④ 只有「增强同步」开着才上传（上游 `syncBookProgressPlus`）。
    if (appContainer().backupSettings.current().syncBookProgressPlus === true) {
      try {
        await appContainer().readingProgressGateway.uploadProgress(MangaReaderDataGatewayImpl.toProgressState(book));
      } catch (error) {
        AppLog.put(`上传阅读进度失败：${error instanceof Error ? error.message : String(error)}`);
      }
    }
    // ⑤ 在架书才自动备份（上游 `inBookshelf && !BuildConfig.DEBUG`；本地没有 BuildConfig，调试态不区分）。
    if (inBookshelf) {
      await this.autoBackupIfDue(context);
    }
  }

  /**
   * 上游 `syncProgress(bookUrl)`：没开「增强同步」就不查；书不在就不查；否则比对并可能上传。
   */
  async syncProgress(bookUrl: string): Promise<MangaProgressState | undefined> {
    if (appContainer().backupSettings.current().syncBookProgressPlus !== true) {
      return undefined;
    }
    const book: Book | undefined = await appContainer().book.getBookByUrl(appContext(), bookUrl);
    if (book === undefined) {
      return undefined;
    }
    return await this.syncOrUpload(book);
  }

  /** 上游 `findNewerProgress`：看的是 `syncBookProgress`（基础同步），与上面那个开关不是同一个。 */
  private async findNewerProgress(book: Book): Promise<MangaProgressState | undefined> {
    if (appContainer().backupSettings.current().syncBookProgress !== true) {
      return undefined;
    }
    return await this.syncOrUpload(book);
  }

  /**
   * 上游 `syncOrUpload`：云端更新就返回云端进度（调用方弹「是否跳到最新」），
   * 云端不新（或没有）就把本机进度推上去。
   */
  private async syncOrUpload(book: Book): Promise<MangaProgressState | undefined> {
    let remote: ReadingProgress | undefined = undefined;
    try {
      remote = await appContainer().readingProgressGateway.getProgress(book.title, book.author);
    } catch (error) {
      AppLog.put(`读取云端进度失败：${error instanceof Error ? error.message : String(error)}`);
      return undefined;
    }
    const newer: MangaProgressState | undefined = MangaReaderDataGatewayImpl.compareProgress(book, remote);
    if (newer === undefined) {
      try {
        await appContainer().readingProgressGateway.uploadProgress(MangaReaderDataGatewayImpl.toProgressState(book));
      } catch (error) {
        AppLog.put(`上传阅读进度失败：${error instanceof Error ? error.message : String(error)}`);
      }
    }
    return newer;
  }

  /**
   * 上游 `Backup.autoBack`：距上次备份满一天才跑，进锁后**再判一次**
   * （两个入口同时到期时只跑一份），远端已有同名包则只刷本地记录。
   */
  private async autoBackupIfDue(context: Context): Promise<void> {
    try {
      const settings: WebDavSettings = await WebDavConfigStore.load(context);
      if (settings.lastBackupTime + AUTO_BACKUP_INTERVAL_MS >= Date.now()) {
        return;
      }
      await BackupRunner.backupLocked(context, settings.backupPath, BACKUP_MODE_BOTH);
    } catch (error) {
      // 上游 `.onError { AppLog.put("自动备份失败…") }`：自动备份失败不影响阅读。
      AppLog.put(`自动备份失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  // ------------------------------------------------------------------ 纯函数

  /** 上游 `Book.simulatedTotalChapterNum()`（`BookExtensions.kt:709-731`）。 */
  private static simulatedChapterCount(book: Book, realCount: number): number {
    if (book.readSimulating !== true) {
      return realCount;
    }
    const start: string | undefined = book.startDate;
    let daysPassed: number = 1;
    if (start !== undefined && start.length >= 10) {
      const parts: string[] = start.split('-');
      const year: number = Number(parts[0]);
      const month: number = Number(parts[1]);
      const day: number = Number(parts[2]);
      if (Number.isInteger(year) && Number.isInteger(month) && Number.isInteger(day)) {
        // 自己拆年月日再 Date.UTC：Date.parse('yyyy-MM-dd') 按 UTC 解析，
        // 与本地时区的「今天」混用会跨时区偏一天。
        const startUtc: number = Date.UTC(year, month - 1, day);
        const now: Date = new Date();
        const todayUtc: number = Date.UTC(now.getFullYear(), now.getMonth(), now.getDate());
        daysPassed = Math.max(1, Math.floor((todayUtc - startUtc) / 86400000) + 1);
      }
    }
    const startChapter: number = Math.max(0, book.startChapter ?? 0);
    const daily: number = Math.max(0, book.dailyChapters ?? 3);
    const unlock: number = Math.max(0, startChapter + daysPassed * daily);
    return Math.min(realCount, unlock);
  }

  /** 上游 `Book.toProgressState()`。 */
  private static toProgressState(book: Book): ReadingProgress {
    return {
      name: book.title,
      author: book.author,
      durChapterIndex: book.chapterIndex ?? 0,
      durChapterPos: book.androidCharacterPosition ?? 0,
      durChapterTime: book.durChapterTime ?? 0,
      durChapterTitle: book.lastChapter
    };
  }

  /** 上游 `compareProgress`：云端比本机新才返回云端进度。 */
  private static compareProgress(book: Book, progress: ReadingProgress | undefined): MangaProgressState | undefined {
    if (progress === undefined) {
      return undefined;
    }
    const localIndex: number = book.chapterIndex ?? 0;
    const localPos: number = book.androidCharacterPosition ?? 0;
    const remoteIsNewer: boolean = progress.durChapterIndex > localIndex
      || (progress.durChapterIndex === localIndex && progress.durChapterPos > localPos);
    if (!remoteIsNewer) {
      return undefined;
    }
    return {
      bookName: progress.name,
      bookAuthor: progress.author,
      chapterIndex: progress.durChapterIndex,
      pageIndex: progress.durChapterPos,
      chapterTitle: progress.durChapterTitle,
      updatedAt: progress.durChapterTime
    };
  }

  /** 本地书副本文件是否存在（上游 `LocalBook.getBookInputStream` 成功即算存在）。 */
  private static localBookExists(book: Book): boolean {
    const path: string = book.contentPath ?? '';
    if (path.length === 0) {
      return false;
    }
    try {
      return fileIo.accessSync(path);
    } catch (_) {
      return false;
    }
  }

  /** 从正文里按 `[[EPUB_IMAGE:…]]` 标记抽页面，顺序即正文顺序。 */
  private static pagesOf(body: string): MangaPageContent[] {
    const pages: MangaPageContent[] = [];
    const pattern: RegExp = new RegExp(IMAGE_MARK_PATTERN.source, 'g');
    let match: RegExpExecArray | null = pattern.exec(body);
    while (match !== null) {
      const uri: string = match[1] ?? '';
      if (uri.length > 0) {
        pages.push({ imageUrl: uri, pageIndex: pages.length, pageCount: 0 });
      }
      match = pattern.exec(body);
    }
    // pageCount 要等全部收齐才知道，补一遍（上游 `MangaPageContent(url, i, imageUrls.size)`）。
    const total: number = pages.length;
    for (let index = 0; index < total; index++) {
      pages[index].pageCount = total;
    }
    return pages;
  }

  /**
   * 上游 `chapter.getFileName().substringBeforeLast('.')`：
   * `%05d-md5(title).nb` 去掉 `.nb` 就是 `%05d-md5`。这里用上游同款 16 位 md5。
   */
  private static chapterSubjectOf(chapter: BookChapter): string {
    const padded: string = chapter.index.toString().padStart(5, '0');
    return `${padded}-${appContainer().book.md5Encode16(chapter.title)}`;
  }
}
