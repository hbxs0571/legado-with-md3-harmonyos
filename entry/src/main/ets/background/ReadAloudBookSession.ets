/**
 * 朗读会话：播放侧自己持有书与章，即使阅读页正在显示另一本书。
 *
 * ## 上游对应
 * `service/readaloud/ReadAloudBookSession.kt`（279 行）。上游注释原文：
 * 「Android playback owns its book and chapter even while the reader displays another book.」
 *
 * 上游把它注册成 Koin 单例，由 `model/ReadAloud.kt:39` 持有：
 * ```
 * val bookSession = ReadAloudBookSession()
 * // :197
 * val request = if (fromReader) ReadAloudBookSession.captureReader() else bookSession.state.value
 * // :202
 * internal fun playRequest(context, request: Snapshot, play = true, pageIndex = 0, startPos = 0,
 *     chapterPosition = null)
 * ```
 * `playRequest` 里若已有别的书在播，先停旧服务并最多等 2 秒，然后 `bookSession.adopt(request)`。
 *
 * ## 本地怎么落
 * 逐条对应上游的 10 个公开成员，语义与阈值一律照抄：
 * - `adopt` / `selectChapter` / `syncReaderInput` / `prepareChapter`
 * - `updateProgress`（**1 秒节流**、阅读器前台时让位、窄更新）
 * - `uploadProgress`
 * - `upReadTime`（**2 分钟强制结算**）/ `finishReadTime`（**10 秒门槛**）
 * - `captureReader`
 *
 * 平台适配三处，都在下面就地注明：
 * 1. **没有 `ReadBook` 单例**。上游 `syncReaderInput()` / `captureReader()` /
 *    `updateProgress()` 直接读 `ReadBook.book`、`ReadBook.durChapterIndex`、
 *    `ReadBook.isUiActive` 等静态成员。本地阅读状态全在 `pages/ReaderPage.ets` 的
 *    `@State` 里，组件外部够不到，因此改用 `reader/ReaderPaginationEnvironment.ets`
 *    里的两个静态壳（`ReaderPaginationEnvironmentStore` / `ReaderPaginationSnapshotStore`）
 *    由阅读页写入，本类只读。
 * 2. **没有 `CoroutineScope`**。上游 `persistenceScope.launch { ... }` 的落盘是「不阻塞
 *    调用方、失败只记日志」。本地用 `Promise` 链 + `catch` 表达同一语义，不引入定时器，
 *    也不轮询。
 * 3. **没有 `TranslationManager` / `CacheDownloadRepository`**。本地
 *    `BookRepository.readChapter()` 已经把「在线书走内容提供器、本地书按 start/end seek」
 *    两条路径合并成一个入口，并且内部就包含缓存与网络兜底，所以正文获取只有这一处。
 *    本地也没有「翻译后再朗读」的链路，`translated` 分支因此不存在——这是能力缺失，
 *    不是简化：上游 `book.getTranslationMode()` 为真时会先取译文，本地没有译文存储，
 *    取不到也无处可取，故不做假分支。
 */
import { Context } from '@kit.AbilityKit';
import { Book, BookChapter } from '../model/Book';
import { BookSource } from '../model/BookSource';
import { ReadRecordSession } from '../model/ReadRecord';
import { BookProgress, createBookProgress } from '../model/BookProgress';
import { LocalSemanticDocument, LocalTextSemantics } from '../data/model/LocalTextSemantics';
import { LocalReaderPage } from '../pages/LocalReaderPaginator';
import { BookDao } from '../data/dao/BookDao';
import { BookChapterDao } from '../data/dao/BookChapterDao';
import { appContainer } from '../di/AppContainer';
import { appContext } from '../di/AppContext';
import { AppLog } from '../lib/AppLog';
import { WebDavSync } from '../lib/WebDavSync';
import { BookSourceCallback } from '../bookSource/BookSourceCallback';
import {
  ReaderChapterPaginationSnapshot,
  buildPaginationSnapshot
} from '../reader/core/navigation/ReaderChapterPaginationSnapshot';
import {
  ReaderChapterInput,
  ReaderChapterInputWindow
} from '../reader/ReaderChapterInput';
import {
  ReaderPaginationEnvironment,
  ReaderPaginationEnvironmentStore,
  ReaderPaginationSnapshotStore
} from '../reader/ReaderPaginationEnvironment';

/**
 * 上游 `ReadAloudBookSession.Snapshot`（14 字段，顺序与默认值逐一对应）。
 *
 * 字段可空性与上游一致：`book` / `bookSource` / `input` / `pagination` / `environment`
 * 都可为 `undefined`，其余为值类型默认值。
 */
export interface ReadAloudSessionSnapshot {
  book?: Book;
  bookSource?: BookSource;
  chapterIndex: number;
  chapterPosition: number;
  input?: ReaderChapterInput;
  pagination?: ReaderChapterPaginationSnapshot;
  environment?: ReaderPaginationEnvironment;
  generation: number;
  titleMode: number;
  paragraphIndent: string;
  textFullJustify: boolean;
  styleName: string;
  headerExtent: number;
  footerExtent: number;
}

/** 上游 `Snapshot()` 的无参构造：全部取默认值。 */
export function defaultReadAloudSessionSnapshot(): ReadAloudSessionSnapshot {
  return {
    book: undefined,
    bookSource: undefined,
    chapterIndex: -1,
    chapterPosition: 0,
    input: undefined,
    pagination: undefined,
    environment: undefined,
    generation: 0,
    titleMode: 0,
    paragraphIndent: '',
    textFullJustify: false,
    styleName: '',
    headerExtent: 0,
    footerExtent: 0
  };
}

/** 浅拷贝一份快照：本地没有 `data class copy()`，但快照字段全是值类型或不可变引用。 */
function copySnapshot(source: ReadAloudSessionSnapshot): ReadAloudSessionSnapshot {
  return {
    book: source.book,
    bookSource: source.bookSource,
    chapterIndex: source.chapterIndex,
    chapterPosition: source.chapterPosition,
    input: source.input,
    pagination: source.pagination,
    environment: source.environment,
    generation: source.generation,
    titleMode: source.titleMode,
    paragraphIndent: source.paragraphIndent,
    textFullJustify: source.textFullJustify,
    styleName: source.styleName,
    headerExtent: source.headerExtent,
    footerExtent: source.footerExtent
  };
}

/** 上游 `Book.copy()`：本类只改进度四字段，其余原样带过。 */
function copyBookProgress(book: Book, chapterIndex: number, chapterPosition: number,
  chapterTitle: string, chapterTime: number): Book {
  // ArkTS 不允许对象展开，改用 `BookRepository.copyBook`——它逐字段列出 Book 的全部属性，
  // 与上游 `data class copy()` 同语义（新增字段时会一起被带过来）。
  const next: Book = appContainer().book.copyBook(book);
  next.chapterIndex = chapterIndex;
  next.chapterProgress = chapterPosition;
  next.lastChapter = chapterTitle;
  return next;
}

/** 书标识：本地 `bookUrlOf(book)` 同口径（`contentPath ?? androidOriginalPath ?? ''`）。 */
function bookUrlOf(book: Book): string {
  return book.contentPath ?? book.androidOriginalPath ?? '';
}

export class ReadAloudBookSession {
  /**
   * 上游 `private val _state = MutableStateFlow(Snapshot())`。
   *
   * 本地用静态字段持有：上游这个类是 Koin 单例，`ReadAloud.kt` 里只有一份；
   * 本地 `ReadAloudBackgroundTask` 与页面都可能要读它，做成静态成员才能保持「同一份状态」
   * （与 `readaloud/ReadAloudSessionStore.ets` 的做法一致）。
   */
  private static state: ReadAloudSessionSnapshot = defaultReadAloudSessionSnapshot();
  /** 上游 `lastSavedAt = 0L`。 */
  private static lastSavedAt: number = 0;
  /** 上游 `lastSavedChapterIndex = -1`。 */
  private static lastSavedChapterIndex: number = -1;
  /** 上游 `readRecord: ReadRecordSession?`。 */
  private static readRecord: ReadRecordSession | undefined = undefined;
  /**
   * 上游 `persistenceScope = CoroutineScope(SupervisorJob() + Dispatchers.IO)`。
   *
   * 本地不需要显式 scope：落盘用 `Promise` 链发起，调用方不 await，失败只记日志。
   * 这里留一个计数器只是为了让「有未完成的落盘」这件事可观测（测试与诊断用）。
   */
  private static pendingPersistCount: number = 0;

  // ------------------------------------------------------------ 读

  /** 上游 `val state = _state.asStateFlow()`：本地返回快照副本，避免外部改写内部状态。 */
  static snapshot(): ReadAloudSessionSnapshot {
    return copySnapshot(ReadAloudBookSession.state);
  }

  /** 上游 `val book get() = _state.value.book`。 */
  static book(): Book | undefined {
    return ReadAloudBookSession.state.book;
  }

  /** 上游 `val chapterIndex get()`。 */
  static chapterIndex(): number {
    return ReadAloudBookSession.state.chapterIndex;
  }

  /** 上游 `val input get()`。 */
  static input(): ReaderChapterInput | undefined {
    return ReadAloudBookSession.state.input;
  }

  /** 上游 `val pagination get()`。 */
  static pagination(): ReaderChapterPaginationSnapshot | undefined {
    return ReadAloudBookSession.state.pagination;
  }

  /** 上游 `fun owns(bookUrl: String?): Boolean = bookUrl != null && bookUrl == book?.bookUrl`。 */
  static owns(bookUrl: string | undefined): boolean {
    if (bookUrl === undefined) { return false; }
    const book = ReadAloudBookSession.state.book;
    if (book === undefined) { return false; }
    return bookUrl === bookUrlOf(book);
  }

  /** 是否有未完成的落盘（本地补充，上游没有；仅用于诊断与测试等待）。 */
  static hasPendingPersist(): boolean {
    return ReadAloudBookSession.pendingPersistCount > 0;
  }

  // ------------------------------------------------------------ 写（上游 @Synchronized 语义）

  /**
   * 上游 `@Synchronized fun adopt(request: Snapshot)`：
   * 先结算上一次朗读时长，再把新请求装进来并自增 `generation`。
   *
   * 上游 `request.copy(book = request.book?.copy(), generation = _state.value.generation + 1)`：
   * 书对象要拷贝一份，避免与阅读页共享同一个实例被就地改写。
   */
  static adopt(request: ReadAloudSessionSnapshot): void {
    ReadAloudBookSession.finishReadTime();
    const next: ReadAloudSessionSnapshot = copySnapshot(request);
    next.book = request.book === undefined ? undefined : appContainer().book.copyBook(request.book);
    next.generation = ReadAloudBookSession.state.generation + 1;
    ReadAloudBookSession.state = next;
    ReadAloudBookSession.lastSavedAt = 0;
    ReadAloudBookSession.lastSavedChapterIndex =
      request.book?.chapterIndex === undefined ? -1 : request.book.chapterIndex;
  }

  /**
   * 上游 `@Synchronized fun selectChapter(index: Int)`：
   * 切章时清章内位置；`input` / `pagination` 只在本章匹配时保留，并自增 `generation`。
   */
  static selectChapter(index: number): void {
    const current = ReadAloudBookSession.state;
    const next: ReadAloudSessionSnapshot = copySnapshot(current);
    next.chapterIndex = index;
    next.chapterPosition = 0;
    next.input = current.input !== undefined && current.input.chapter.index === index
      ? current.input : undefined;
    next.pagination = current.pagination !== undefined && current.pagination.chapterIndex === index
      ? current.pagination : undefined;
    next.generation = current.generation + 1;
    ReadAloudBookSession.state = next;
  }

  /**
   * 上游 `@Synchronized fun syncReaderInput()`，其注释原文：
   * 「Reuse visible pagination only when both book and chapter belong to playback.」
   *
   * 判据三条，缺一不可：①播放侧与阅读页是同一本书；②播放章号等于阅读页章号；
   * ③阅读页给出的输入确实属于这本书。任一不满足就原样返回，绝不复用别人的页。
   */
  static syncReaderInput(): void {
    const current = ReadAloudBookSession.state;
    const entry = ReaderPaginationSnapshotStore.current();
    if (entry === undefined) { return; }
    if (!ReadAloudBookSession.owns(entry.bookUrl)) { return; }
    if (current.chapterIndex !== entry.chapterIndex) { return; }
    const environment = ReaderPaginationEnvironmentStore.current();
    if (environment === undefined) { return; }
    const next: ReadAloudSessionSnapshot = copySnapshot(current);
    next.pagination = entry.snapshot;
    next.environment = environment;
    next.titleMode = environment.titleMode;
    next.paragraphIndent = environment.paragraphIndent;
    next.textFullJustify = environment.textFullJustify;
    next.styleName = environment.styleName;
    next.headerExtent = environment.headerExtent;
    next.footerExtent = environment.footerExtent;
    ReadAloudBookSession.state = next;
  }

  /**
   * 上游 `suspend fun prepareChapter(): Snapshot`：把本章正文取回来、解析成语义文档、
   * 排一版页，并把 `input` / `pagination` 写进状态。
   *
   * 上游在 `withContext(Dispatchers.IO)` 里跑；本地是 `async`，调用方不 await 就会
   * 并行跑（与上游协程同义）。
   *
   * 复用条件与上游一致：`input` 与 `pagination` 都在就直接返回，不重排。
   * 落回状态前再校验一次 `generation`，不符则抛「朗读请求已替换」（上游 `CancellationException`）。
   */
  static async prepareChapter(): Promise<ReadAloudSessionSnapshot> {
    const request = ReadAloudBookSession.state;
    if (request.input !== undefined && request.pagination !== undefined) { return request; }
    const book = request.book;
    if (book === undefined) { throw new Error('没有朗读书籍'); }
    const bookUrl = bookUrlOf(book);
    const context: Context = appContext();
    const chapter: BookChapter | undefined =
      await BookChapterDao.getChapterByIndex(context, bookUrl, request.chapterIndex);
    if (chapter === undefined) { throw new Error('朗读章节不存在'); }
    // 正文获取：本地 `readChapter` 合并了在线/本地两条路径，内部已含缓存与网络兜底
    // （上游是 `BookHelp.getContent` 再 `CacheDownloadRepository.downloadContentAwait`）。
    const content: string = await appContainer().book.readChapter(
      book, chapter.title, chapter.index);
    // 标题：上游 `chapter.getDisplayTitle(processor.getTitleReplaceRules(),
    // book.getUseReplaceRule(...), chineseConverterType = ...)`。
    // 本地 `ReplaceRuleRepository.applyTitle` 已内含简繁转换与逐条替换规则，
    // 与上游 `BookChapter.getDisplayTitle` 同口径（见该方法注释）。
    const displayTitle: string = appContainer().replaceRule.applyTitle(book, chapter.title);
    // 正文后处理：本地 `readChapter` 返回前已经过 `applyChapterContentAsync`
    // （替换规则 / 简繁 / 重分段 / 内容处理规则），这里不再重复套一遍。
    const environment = request.environment;
    if (environment === undefined) { throw new Error('朗读分页环境未就绪'); }
    const document: LocalSemanticDocument = await ReadAloudBookSession.parseDocument(
      content, environment);
    const pages: LocalReaderPage[] = environment.paginate(document, chapter.index);
    if (pages.length === 0) { throw new Error('朗读分页为空'); }
    const pagination: ReaderChapterPaginationSnapshot = buildPaginationSnapshot(
      pages, chapter.index, document.content.length, request.generation);
    const input: ReaderChapterInput = {
      book: book,
      bookSource: request.bookSource,
      chapter: chapter,
      displayTitle: displayTitle,
      rawBody: content,
      document: document,
      contentHash: ReadAloudBookSession.fnv1a(content),
      contentProcessesHash: ReadAloudBookSession.contentProcessesHash(book, chapter.index),
      sourceHash: ReadAloudBookSession.fnv1a(document.content),
      bookSourceHash: request.bookSource === undefined ? 0
        : ReadAloudBookSession.fnv1a(request.bookSource.bookSourceUrl),
      pageEstimateGeneration: request.generation,
      castRenderHash: 0
    };
    // 落回状态前再校验一次轮次：上游 `if (_state.value.generation != request.generation)
    // throw CancellationException("朗读请求已替换")`。
    if (ReadAloudBookSession.state.generation !== request.generation) {
      throw new Error('朗读请求已替换');
    }
    const next: ReadAloudSessionSnapshot = copySnapshot(ReadAloudBookSession.state);
    next.input = input;
    next.pagination = pagination;
    ReadAloudBookSession.state = next;
    return next;
  }

  /**
   * 上游 `@Synchronized fun updateProgress(position, forceSave = false,
   * expectedChapterIndex = chapterIndex)`。
   *
   * 三条分支逐一照抄：
   * 1. 章号不是期望的那一章 → 直接返回（迟到的进度不写）。
   * 2. 阅读器正在前台显示同一本书 → 只记 `lastSavedChapterIndex` 并返回，
   *    由阅读器自己存盘（避免两处同时写同一行）。
   * 3. 否则按 **1 秒节流** 落盘，窄更新五列（上游注释：
   *    `// Narrow update: playback must not overwrite book settings changed in another screen.`）。
   */
  static updateProgress(position: number, forceSave: boolean = false,
    expectedChapterIndex: number = ReadAloudBookSession.state.chapterIndex): void {
    const current = ReadAloudBookSession.state;
    if (current.chapterIndex !== expectedChapterIndex) { return; }
    const book = current.book;
    if (book === undefined) { return; }
    const now = Date.now();
    const chapterTitle = current.input === undefined ? book.lastChapter : current.input.displayTitle;
    const updated: Book = copyBookProgress(book, current.chapterIndex,
      Math.max(0, position), chapterTitle, now);
    const next: ReadAloudSessionSnapshot = copySnapshot(current);
    next.book = updated;
    next.chapterPosition = Math.max(0, position);
    ReadAloudBookSession.state = next;
    // 分支 2：阅读器前台且是同一本书，交给阅读器存盘。
    const entry = ReaderPaginationSnapshotStore.current();
    if (entry !== undefined && ReadAloudBookSession.owns(entry.bookUrl) && ReadAloudBookSession.isReaderUiActive()) {
      ReadAloudBookSession.lastSavedChapterIndex = current.chapterIndex;
      return;
    }
    // 分支 3：1 秒节流。
    if (!forceSave && now - ReadAloudBookSession.lastSavedAt < 1000) { return; }
    ReadAloudBookSession.lastSavedAt = now;
    const chapterChanged = ReadAloudBookSession.lastSavedChapterIndex !== current.chapterIndex;
    ReadAloudBookSession.lastSavedChapterIndex = current.chapterIndex;
    const context: Context = appContext();
    const sourceUrl = current.bookSource === undefined ? '' : current.bookSource.bookSourceUrl;
    const chapterForCallback = current.input === undefined ? undefined : current.input.chapter;
    ReadAloudBookSession.pendingPersistCount++;
    void (async (): Promise<void> => {
      try {
        await BookDao.upReadAloudProgress(context, bookUrlOf(updated), updated.chapterIndex ?? 0,
          updated.chapterProgress ?? 0, chapterTitle, now);
        if (chapterChanged) {
          BookSourceCallback.callBackBook('saveRead', sourceUrl, updated, chapterForCallback);
        }
      } catch (error) {
        AppLog.put('保存朗读进度失败', error);
      } finally {
        ReadAloudBookSession.pendingPersistCount--;
      }
    })();
  }

  /**
   * 上游 `fun uploadProgress()`：把进度上传到 WebDAV，成功后回写 `syncTime`。
   *
   * 上游 `AppWebDav.uploadBookProgress(book) { ReadBook.onProgressUploaded(book) }`；
   * 本地 `lib/WebDavSync.uploadBookProgress(context, progress)` 在成功返回后由调用方
   * 自己回写 `syncTime`（见 `pages/Index.ets:1861` 的既有写法），这里照同一模式。
   */
  static uploadProgress(): void {
    const book = ReadAloudBookSession.state.book;
    if (book === undefined) { return; }
    ReadAloudBookSession.pendingPersistCount++;
    void (async (): Promise<void> => {
      try {
        const context: Context = appContext();
        // 上游 `AppWebDav.uploadBookProgress(book)` 用书的当前进度组包；本地
        // `readProgress(book)` 是同步的百分比派生值，组包要用 `createBookProgress`。
        const progress: BookProgress = createBookProgress(book.title, book.author,
          book.chapterIndex ?? 0, book.chapterProgress ?? 0, Date.now(), book.lastChapter);
        await WebDavSync.uploadBookProgress(context, progress);
      } catch (error) {
        AppLog.put('上传朗读进度失败', error);
      } finally {
        ReadAloudBookSession.pendingPersistCount--;
      }
    })();
  }

  /**
   * 上游 `@Synchronized fun upReadTime()`：累计本次朗读时长。
   *
   * 上游逻辑：阅读器前台同一本书 → 转交 `ReadBook.upReadTime()`；否则自己记会话，
   * 满 **2 分钟** 就结算一次（避免长时朗读只在退出时才写）。
   */
  static upReadTime(): void {
    const book = ReadAloudBookSession.state.book;
    if (book === undefined) { return; }
    const entry = ReaderPaginationSnapshotStore.current();
    if (entry !== undefined && ReadAloudBookSession.owns(entry.bookUrl) && ReadAloudBookSession.isReaderUiActive()) {
      // 阅读器前台时它自己记时长（`pages/Index.ets` 的 `readRecord.start/touch/commit`）。
      ReadAloudBookSession.finishReadTime();
      return;
    }
    const now = Date.now();
    const chapterIndex = ReadAloudBookSession.state.chapterIndex;
    let record = ReadAloudBookSession.readRecord;
    if (record === undefined) {
      record = {
        deviceId: '',
        bookName: book.title,
        bookAuthor: book.author,
        bookUrl: bookUrlOf(book),
        startTime: now,
        endTime: now,
        chapterIndex: chapterIndex
      };
    }
    const nextRecord: ReadRecordSession = {
      id: record.id,
      deviceId: record.deviceId,
      bookName: record.bookName,
      bookAuthor: record.bookAuthor,
      bookUrl: record.bookUrl,
      startTime: record.startTime,
      endTime: now,
      chapterIndex: chapterIndex
    };
    ReadAloudBookSession.readRecord = nextRecord;
    if (now - nextRecord.startTime >= 120000) { ReadAloudBookSession.finishReadTime(); }
  }

  /**
   * 上游 `@Synchronized fun finishReadTime()`：结算并落库，**不足 10 秒丢弃**。
   *
   * 10 秒门槛与本地 `data/ReadRecordRepository.ets:63 minimumReadDurationMs` 同值，
   * 但这里必须自己判一次：上游在会话侧就拦住短会话，不把它交给仓储
   * （仓储的门槛用于阅读器侧的 `commit`，两条路径各自独立）。
   */
  static finishReadTime(): void {
    const record = ReadAloudBookSession.readRecord;
    if (record === undefined) { return; }
    ReadAloudBookSession.readRecord = undefined;
    if (record.endTime - record.startTime < 10000) { return; }
    const context: Context = appContext();
    ReadAloudBookSession.pendingPersistCount++;
    void (async (): Promise<void> => {
      try {
        await appContainer().readRecord.saveSession(context, record);
      } catch (error) {
        AppLog.put('保存朗读时长失败', error);
      } finally {
        ReadAloudBookSession.pendingPersistCount--;
      }
    })();
  }

  /** 会话整体复位（上游 `stop` 时由 `ReadAloud` 调 `bookSession.state.value` 归零的等价动作）。 */
  static reset(): void {
    ReadAloudBookSession.finishReadTime();
    ReadAloudBookSession.state = defaultReadAloudSessionSnapshot();
    ReadAloudBookSession.lastSavedAt = 0;
    ReadAloudBookSession.lastSavedChapterIndex = -1;
    ReadAloudBookSession.readRecord = undefined;
  }

  // ------------------------------------------------------------ captureReader

  /**
   * 上游 `companion object { fun captureReader(): Snapshot? }`：
   * 从阅读页当前状态抓一份快照，供「从阅读器起念」用。
   *
   * 本地对应：阅读页把当轮环境与页快照写进两个静态壳
   * （`ReaderPaginationEnvironmentStore` / `ReaderPaginationSnapshotStore`），
   * 这里读它们；阅读页不在（壳为空）时返回 `undefined`，与上游 `ReadBook.book == null` 同义。
   */
  static captureReader(): ReadAloudSessionSnapshot | undefined {
    const entry = ReaderPaginationSnapshotStore.current();
    const environment = ReaderPaginationEnvironmentStore.current();
    if (entry === undefined || environment === undefined) { return undefined; }
    const snapshot: ReadAloudSessionSnapshot = {
      book: undefined,
      bookSource: undefined,
      chapterIndex: entry.chapterIndex,
      chapterPosition: entry.snapshot.pageStarts.length === 0 ? 0 : entry.snapshot.pageStarts[0] ?? 0,
      input: undefined,
      pagination: entry.snapshot,
      environment: environment,
      generation: entry.snapshot.generation,
      titleMode: environment.titleMode,
      paragraphIndent: environment.paragraphIndent,
      textFullJustify: environment.textFullJustify,
      styleName: environment.styleName,
      headerExtent: environment.headerExtent,
      footerExtent: environment.footerExtent
    };
    return snapshot;
  }

  // ------------------------------------------------------------ 内部

  /**
   * 阅读器是否在前台且显示着这本书。
   *
   * 上游读 `ReadBook.isUiActive`；本地由阅读页在 `aboutToAppear` / `aboutToDisappear`
   * 维护 `ReaderPaginationEnvironmentStore`，因此「环境在册」即「阅读页在前台」。
   */
  private static isReaderUiActive(): boolean {
    return ReaderPaginationEnvironmentStore.current() !== undefined;
  }

  /**
   * 解析语义文档：本地 `LocalTextSemantics.parse` 直接替代上游
   * `ReaderChapterSourceParser.parse`。
   *
   * 上游还要传 `castLabels` / `bgmScenes` / `htmlSemanticTextResolver`。本地的
   * `paginate` 闭包在阅读页里构造，已经捕获了当轮的标题块与胶囊布局，
   * 但**语义解析**这一步必须在会话侧做（会话要拿到 `document.content.length` 做快照）。
   * 所以这里按本地阅读页同款参数解析：角色标签与配乐场景随环境带出，避免两处各读一次库。
   */
  private static async parseDocument(rawBody: string,
    environment: ReaderPaginationEnvironment): Promise<LocalSemanticDocument> {
    return LocalTextSemantics.parse(rawBody, environment.paragraphIndent,
      environment.adaptSpecialStyle);
  }

  /** 内容处理规则版本指纹：把本章生效的规则 id 串起来取 FNV。 */
  private static contentProcessesHash(book: Book, chapterIndex: number): number {
    const records = appContainer().bookContentProcess.getForChapter(book.id, chapterIndex);
    let seed = '';
    for (let index = 0; index < records.length; index++) {
      const record = records[index];
      if (record === undefined) { continue; }
      seed += `${record.id},`;
    }
    return ReadAloudBookSession.fnv1a(seed);
  }

  /** FNV-1a 32 位：与 `pages/ReaderPage.ets:6666 contentFingerprint` 同口径。 */
  private static fnv1a(text: string): number {
    let hash = 2166136261;
    for (let index = 0; index < text.length; index++) {
      hash ^= text.charCodeAt(index);
      hash = Math.imul(hash, 16777619) >>> 0;
    }
    return hash;
  }
}
