/**
 * `MangaReaderSession` 的实现，逐分支对齐上游
 * `app/src/main/java/io/legado/app/data/repository/manga/DefaultMangaReaderSession.kt`（447 行）。
 *
 * ## 平台形态映射（不是简化，是 ArkTS 没有对应原语）
 *
 * | 上游（kotlinx.coroutines） | 本地 |
 * | --- | --- |
 * | `Channel<MangaSessionCommand>(UNLIMITED)` + `for (command in commands)` | `pending: MangaSessionCommand[]` + 单飞 `drain()` 循环 |
 * | `MutableStateFlow<MangaSessionState>` + `asStateFlow()` | `stateValue` 字段 + 订阅者数组（`onStateChanged`） |
 * | `MutableSharedFlow(extraBufferCapacity = 16)` | `eventListeners` 数组，`emit` 时逐个回调 |
 * | `Job.cancel()` 取消在途加载 | `loadGeneration` 递增，异步结果回来时比对代数，过期即丢弃 |
 * | `delay(ms)` | `setTimeout` + `clearTimeout` |
 * | `SupervisorJob` + `sessionScope` | `closed` 标志（`shutdown` 后不再接受命令） |
 *
 * **单条命令失败不能终止命令循环**（上游 init 里那段 `catch (error: Throwable)` 的注释）：
 * 这里 `drain()` 的每条命令都包 `try/catch`，失败只 emit 一条 `Message` 事件，循环继续。
 *
 * ## 上游语义里最容易写错的三处（都已照搬）
 * 1. `open` 里 `externallySelectedSameBook`：外部目录选章**已经落库**，此时再 `persistProgress`
 *    会用「跳转前最后可见的那一页」覆盖掉用户刚选的章。
 * 2. `promoteVisibleChapter`：目标方向那章不是 `Ready` 时**不改三章窗口**（UI 已经越过过渡页，
 *    重置窗口会跳回章首），只在它是 `Empty` 时按需补加载。
 * 3. `visiblePageChanged` 的相邻章预加载受 `prefetchPrevCount` / `prefetchNextCount` 分别控制，
 *    对应方向配成 0 就不预加载那个方向。
 */
import {
  MangaApplyProgressCommand,
  MangaBookState,
  MangaBookPresentation,
  MangaChapterCommand,
  MangaChapterContent,
  MangaChapterFailedState,
  MangaChapterLoadedCommand,
  MangaChapterLoadingState,
  MangaChapterReadyState,
  MangaChapterState,
  MangaConfirmProgressEvent,
  MangaLoadToken,
  MangaMessageEvent,
  MangaOpenCommand,
  MangaOpenChapterCommand,
  MangaPrefetchCountCommand,
  MangaPresentationCommand,
  MangaProgressState,
  MangaSessionCommand,
  MangaSessionEvent,
  MangaSessionId,
  MangaSessionState,
  MangaSimpleCommand,
  MangaVisibleChapterCommand,
  MANGA_CHAPTER_EMPTY,
  MANGA_CHAPTER_FAILED,
  MANGA_CHAPTER_LOADING,
  MANGA_CHAPTER_READY,
  MANGA_CMD_APPLY_PROGRESS,
  MANGA_CMD_BOOK_PRESENTATION_OBSERVED,
  MANGA_CMD_CHAPTER_LOADED,
  MANGA_CMD_CLOSE,
  MANGA_CMD_NETWORK_AVAILABLE,
  MANGA_CMD_NEXT_CHAPTER,
  MANGA_CMD_OPEN,
  MANGA_CMD_OPEN_CHAPTER,
  MANGA_CMD_PAUSE,
  MANGA_CMD_PERSIST_VISIBLE_PROGRESS,
  MANGA_CMD_PREFETCH_COUNT_CHANGED,
  MANGA_CMD_PREVIOUS_CHAPTER,
  MANGA_CMD_PROMOTE_VISIBLE_CHAPTER,
  MANGA_CMD_REQUEST_ADJACENT_CHAPTER,
  MANGA_CMD_RESUME,
  MANGA_CMD_RETRY_CHAPTER,
  MANGA_CMD_VISIBLE_PAGE_CHANGED,
  MANGA_EVT_CONFIRM_PROGRESS,
  MANGA_EVT_MESSAGE,
  MangaChapterEmptyState,
  OpenedMangaBook,
  createMangaSessionId,
  mangaChapterEmpty,
  mangaChapterFailed,
  mangaChapterLoading,
  mangaChapterReady,
  mangaSessionAccepts,
  mangaSessionTokenFor
} from '../../domain/model/manga/MangaReaderSessionModels';
import { MangaReaderSession } from '../../domain/gateway/MangaReaderSession';
import { MangaReaderDataGateway } from '../../domain/gateway/MangaReaderDataGateway';
import { appContainer } from '../AppContainer';

/** 上游 `ADJACENT_LOAD_DISTANCE`：离章首/章尾还有 5 页就开始预加载相邻章。 */
const ADJACENT_LOAD_DISTANCE: number = 5;
/** 上游 `PROGRESS_PERSIST_INTERVAL_MS`：进度落盘节流 3 秒。 */
const PROGRESS_PERSIST_INTERVAL_MS: number = 3000;

/** 状态订阅者（替代上游 `StateFlow.collect`）。 */
export type MangaStateListener = (state: MangaSessionState) => void;
/** 事件订阅者（替代上游 `SharedFlow.collect`）。 */
export type MangaEventListener = (event: MangaSessionEvent) => void;

export class MangaReaderSessionImpl implements MangaReaderSession {
  private readonly dataGateway: MangaReaderDataGateway;

  /** 待处理命令队列（上游 `Channel(UNLIMITED)`）。 */
  private pending: MangaSessionCommand[] = [];
  /** 是否正在消费队列（保证单飞，避免两条命令并发改状态）。 */
  private draining: boolean = false;
  /** `shutdown` 后置 true，之后 `execute` 直接忽略（上游 `commands.close()`）。 */
  private closed: boolean = false;

  private stateValue: MangaSessionState;
  private readonly stateListeners: MangaStateListener[] = [];
  private readonly eventListeners: MangaEventListener[] = [];

  /** 上游 `loadJob.cancel()` 的等价物：每次 `resetLoadScope` 递增，异步结果按代数校验。 */
  private loadGeneration: number = 0;

  private prefetchNextCount: number = 0;
  private prefetchPrevCount: number = 0;
  private autoOfflineCache: boolean = false;
  /** 在途预取任务的代数（`prefetchJob?.cancel()` 的等价物）。 */
  private prefetchGeneration: number = 0;
  private prefetchTimer: number | undefined = undefined;

  private lastProgressPersistAt: number = 0;
  private progressTimer: number | undefined = undefined;

  constructor(dataGateway: MangaReaderDataGateway) {
    this.dataGateway = dataGateway;
    this.stateValue = MangaReaderSessionImpl.initialState(createMangaSessionId());
  }

  // ---------------------------------------------------------------- 对外接口

  /** 当前状态快照（上游 `state: StateFlow<MangaSessionState>`）。 */
  get state(): Promise<MangaSessionState> {
    return Promise.resolve(MangaReaderSessionImpl.copyState(this.stateValue));
  }

  /**
   * 最近一条事件（上游 `events: SharedFlow<MangaSessionEvent>`）。
   * 本地接口签名是一次性 Promise，真正的订阅走 `onEvent`。
   */
  get events(): Promise<MangaSessionEvent> {
    return Promise.resolve({ kind: MANGA_EVT_MESSAGE, message: '' } as MangaMessageEvent);
  }

  /** 订阅状态变化（替代 `state.collect`）。返回取消订阅函数。 */
  onStateChanged(listener: MangaStateListener): () => void {
    this.stateListeners.push(listener);
    listener(MangaReaderSessionImpl.copyState(this.stateValue));
    return (): void => {
      const index = this.stateListeners.indexOf(listener);
      if (index >= 0) { this.stateListeners.splice(index, 1); }
    };
  }

  /** 订阅一次性事件（替代 `events.collect`）。返回取消订阅函数。 */
  onEvent(listener: MangaEventListener): () => void {
    this.eventListeners.push(listener);
    return (): void => {
      const index = this.eventListeners.indexOf(listener);
      if (index >= 0) { this.eventListeners.splice(index, 1); }
    };
  }

  /** 上游 `execute(command)` = `commands.send(command)`。 */
  async execute(command: MangaSessionCommand): Promise<void> {
    if (this.closed) {
      return;
    }
    this.pending.push(command);
    await this.drain();
  }

  /** 上游 `close()` = `commands.trySend(MangaSessionCommand.Close)`。 */
  async close(): Promise<void> {
    await this.execute({ kind: MANGA_CMD_CLOSE } as MangaSimpleCommand);
  }

  // ---------------------------------------------------------------- 命令循环

  /**
   * 上游 init 里的 `for (command in commands)` 循环。
   * 单飞 + 逐条 try/catch：**一条命令失败不能终止后续命令**，否则阅读器失去响应。
   */
  private async drain(): Promise<void> {
    if (this.draining) {
      return;
    }
    this.draining = true;
    try {
      while (this.pending.length > 0) {
        const command: MangaSessionCommand = this.pending.shift() as MangaSessionCommand;
        try {
          await this.reduce(command);
        } catch (error) {
          this.emit({
            kind: MANGA_EVT_MESSAGE,
            message: MangaReaderSessionImpl.messageOf(error)
          } as MangaMessageEvent);
        }
      }
    } finally {
      this.draining = false;
    }
  }

  /** 上游 `reduce(command)` 的 17 个分支。 */
  private async reduce(command: MangaSessionCommand): Promise<void> {
    switch (command.kind) {
      case MANGA_CMD_OPEN:
        await this.open(command as MangaOpenCommand);
        return;
      case MANGA_CMD_OPEN_CHAPTER: {
        const open = command as MangaOpenChapterCommand;
        await this.moveTo(open.chapterIndex, open.pageIndex, true);
        return;
      }
      case MANGA_CMD_PREVIOUS_CHAPTER:
        await this.moveTo(this.stateValue.chapterIndex - 1, 0, true);
        return;
      case MANGA_CMD_NEXT_CHAPTER:
        await this.moveTo(this.stateValue.chapterIndex + 1, 0, true);
        return;
      case MANGA_CMD_PROMOTE_VISIBLE_CHAPTER:
        this.promoteVisibleChapter(command as MangaVisibleChapterCommand);
        return;
      case MANGA_CMD_VISIBLE_PAGE_CHANGED:
        await this.visiblePageChanged(command as MangaVisibleChapterCommand);
        return;
      case MANGA_CMD_PERSIST_VISIBLE_PROGRESS:
        this.progressTimer = undefined;
        await this.persistProgress();
        return;
      case MANGA_CMD_RETRY_CHAPTER:
        this.retryChapter((command as MangaChapterCommand).chapterIndex);
        return;
      case MANGA_CMD_REQUEST_ADJACENT_CHAPTER: {
        const adjacent = command as MangaChapterCommand;
        const distance: number = adjacent.chapterIndex - this.stateValue.chapterIndex;
        const target: MangaChapterState | undefined = MangaReaderSessionImpl.chapterStateAt(this.stateValue, adjacent.chapterIndex);
        if ((distance === -1 || distance === 1) && target !== undefined && target.kind === MANGA_CHAPTER_EMPTY) {
          this.loadChapter(adjacent.chapterIndex);
        }
        return;
      }
      case MANGA_CMD_PREFETCH_COUNT_CHANGED: {
        const counts = command as MangaPrefetchCountCommand;
        this.prefetchNextCount = Math.max(0, counts.nextCount);
        this.prefetchPrevCount = Math.max(0, counts.prevCount);
        this.autoOfflineCache = counts.autoOfflineCache;
        this.prefetch(this.stateValue.chapterIndex);
        return;
      }
      case MANGA_CMD_BOOK_PRESENTATION_OBSERVED: {
        const observed = command as MangaPresentationCommand;
        const book: MangaBookState | undefined = this.stateValue.book;
        if (book === undefined || book.bookUrl !== observed.bookUrl) {
          return;
        }
        const nextBook: MangaBookState = MangaReaderSessionImpl.copyBook(book);
        nextBook.scrollMode = observed.presentation.scrollMode;
        nextBook.sidePaddingDp = observed.presentation.sidePaddingDp;
        this.updateState(MangaReaderSessionImpl.withBook(this.stateValue, nextBook));
        return;
      }
      case MANGA_CMD_APPLY_PROGRESS:
        await this.applyProgress(command as MangaApplyProgressCommand);
        return;
      case MANGA_CMD_CHAPTER_LOADED:
        this.chapterLoaded(command as MangaChapterLoadedCommand);
        return;
      case MANGA_CMD_RESUME: {
        const book: MangaBookState | undefined = this.stateValue.book;
        if (book !== undefined) {
          await this.dataGateway.resume(book.bookUrl);
        }
        const next: MangaSessionState = MangaReaderSessionImpl.copyState(this.stateValue);
        next.resumed = true;
        this.updateState(next);
        return;
      }
      case MANGA_CMD_PAUSE: {
        this.cancelScheduledProgressPersist();
        await this.persistProgress();
        const book: MangaBookState | undefined = this.stateValue.book;
        if (book !== undefined) {
          await this.dataGateway.pause(book.bookUrl, book.inBookshelf);
        }
        const next: MangaSessionState = MangaReaderSessionImpl.copyState(this.stateValue);
        next.resumed = false;
        this.updateState(next);
        return;
      }
      case MANGA_CMD_NETWORK_AVAILABLE:
        await this.syncProgress();
        return;
      case MANGA_CMD_CLOSE:
        await this.shutdown();
        return;
      default:
        return;
    }
  }

  // ---------------------------------------------------------------- 打开 / 换章

  /**
   * 上游 `open(command)`。
   * 换书前先把上一本的进度存掉——**除非这次换章是外部目录选的同一本书**
   * （那时库里已经是用户选的章，再存会把它覆盖成跳转前那页）。
   */
  private async open(command: MangaOpenCommand): Promise<void> {
    this.resetLoadScope();
    this.cancelScheduledProgressPersist();
    const old: MangaSessionState = this.stateValue;
    if (old.book !== undefined) {
      const externallySelectedSameBook: boolean = command.chapterChanged
        && command.bookUrl === old.book.bookUrl;
      if (!externallySelectedSameBook) {
        await this.persistProgress();
      }
      if (old.resumed) {
        await this.dataGateway.pause(old.book.bookUrl, old.book.inBookshelf);
      }
    }
    const fresh: MangaSessionState = MangaReaderSessionImpl.initialState(old.sessionId);
    fresh.revision = old.revision + 1;
    fresh.resumed = old.resumed;
    this.updateState(fresh);
    try {
      const opened: OpenedMangaBook = await this.dataGateway.openBook(
        command.bookUrl, command.inBookshelf, command.chapterChanged);
      const next: MangaSessionState = MangaReaderSessionImpl.copyState(this.stateValue);
      next.book = opened.book;
      next.chapterIndex = opened.chapterIndex;
      next.pageIndex = opened.pageIndex;
      next.chapterCount = opened.chapterCount;
      this.updateState(next);
      // 上游 `presentationJob`：订阅排版变化。本地 `observeBookPresentation` 是一次性取，
      // 取到就投一条 `BookPresentationObserved`，等价于「打开后收到第一帧」。
      this.observePresentation(opened.book.bookUrl, this.loadGeneration);
      const newer: MangaProgressState | undefined = opened.newerProgress;
      if (newer !== undefined) {
        this.emit({ kind: MANGA_EVT_CONFIRM_PROGRESS, progress: newer } as MangaConfirmProgressEvent);
      }
      if (this.stateValue.resumed) {
        await this.dataGateway.resume(opened.book.bookUrl);
      }
      this.loadWindow(opened.chapterIndex);
    } catch (error) {
      const message: string = MangaReaderSessionImpl.messageOf(error);
      const next: MangaSessionState = MangaReaderSessionImpl.copyState(this.stateValue);
      next.openError = message;
      this.updateState(next);
      this.emit({ kind: MANGA_EVT_MESSAGE, message: message } as MangaMessageEvent);
    }
  }

  /**
   * 上游 `presentationJob` 的本地等价：取一次排版并投事件。
   * 用代数校验，`resetLoadScope` 之后旧书的结果不再写回。
   */
  private observePresentation(bookUrl: string, generation: number): void {
    this.dataGateway.observeBookPresentation(bookUrl).then((presentation: MangaBookPresentation): void => {
      if (generation !== this.loadGeneration || this.closed) {
        return;
      }
      this.pending.push({
        kind: MANGA_CMD_BOOK_PRESENTATION_OBSERVED,
        bookUrl: bookUrl,
        presentation: presentation
      } as MangaPresentationCommand);
      this.drain().catch((): void => {});
    }).catch((): void => {
      // 排版读失败不影响阅读，上游 `collect` 抛错也只是终止这个订阅。
    });
  }

  /**
   * 上游 `moveTo(chapterIndex, pageIndex, persist)`。
   * 三章状态**全部重置为 Empty**：换章后旧章的内容不再适用。
   */
  private async moveTo(chapterIndex: number, pageIndex: number, persist: boolean): Promise<void> {
    const state: MangaSessionState = this.stateValue;
    if (chapterIndex < 0 || chapterIndex >= state.chapterCount) {
      return;
    }
    this.resetLoadScope();
    this.cancelScheduledProgressPersist();
    const next: MangaSessionState = MangaReaderSessionImpl.copyState(state);
    next.revision = state.revision + 1;
    next.chapterIndex = chapterIndex;
    next.pageIndex = Math.max(0, pageIndex);
    next.previousChapter = mangaChapterEmpty();
    next.currentChapter = mangaChapterEmpty();
    next.nextChapter = mangaChapterEmpty();
    this.updateState(next);
    if (persist) {
      await this.persistProgress();
    }
    this.loadWindow(chapterIndex);
  }

  /** 上游 `loadWindow` = `retainChapterResources` + `loadChapter` + `prefetch`。 */
  private loadWindow(chapterIndex: number): void {
    this.retainChapterResources(chapterIndex);
    this.loadChapter(chapterIndex);
    this.prefetch(chapterIndex);
  }

  /**
   * 上游 `promoteVisibleChapter`：把「已经可见的相邻章」变成当前章，**不重建三章窗口**。
   * UI 已经越过过渡页，这里重置列表会让它跳回章首。
   */
  private promoteVisibleChapter(command: MangaVisibleChapterCommand): void {
    const state: MangaSessionState = this.stateValue;
    if (command.chapterIndex < 0 || command.chapterIndex >= state.chapterCount
      || command.chapterIndex === state.chapterIndex) {
      return;
    }
    const movingForward: boolean = command.chapterIndex > state.chapterIndex;
    const target: MangaChapterState = movingForward ? state.nextChapter : state.previousChapter;
    if (target.kind !== MANGA_CHAPTER_READY) {
      // 该方向预下载关闭时相邻章没预加载，用户真滑到时按需补加载，避免卡在过渡页。
      if (target.kind === MANGA_CHAPTER_EMPTY) {
        this.loadChapter(command.chapterIndex);
      }
      return;
    }
    const next: MangaSessionState = MangaReaderSessionImpl.copyState(state);
    next.revision = state.revision + 1;
    next.chapterIndex = command.chapterIndex;
    next.pageIndex = Math.max(0, command.pageIndex);
    next.previousChapter = movingForward ? state.currentChapter : mangaChapterEmpty();
    next.currentChapter = target;
    next.nextChapter = movingForward ? mangaChapterEmpty() : state.currentChapter;
    this.updateState(next);
    if (movingForward && this.prefetchNextCount > 0) {
      this.loadChapter(command.chapterIndex + 1);
    } else if (!movingForward && this.prefetchPrevCount > 0) {
      this.loadChapter(command.chapterIndex - 1);
    }
    this.retainChapterResources(command.chapterIndex);
    this.prefetch(command.chapterIndex);
  }

  /** 上游 `prefetch(chapterIndex)`：只在前/后预下载数 > 0 且开了自动离线缓存时跑。 */
  private prefetch(chapterIndex: number): void {
    this.prefetchGeneration += 1;
    const generation: number = this.prefetchGeneration;
    if (!this.autoOfflineCache) {
      return;
    }
    const state: MangaSessionState = this.stateValue;
    const book: MangaBookState | undefined = state.book;
    if (book === undefined) {
      return;
    }
    const indexes: number[] = [];
    for (let index = chapterIndex + 1; index <= chapterIndex + this.prefetchNextCount; index++) {
      if (index >= 0 && index < state.chapterCount) { indexes.push(index); }
    }
    for (let index = chapterIndex - 1; index >= chapterIndex - this.prefetchPrevCount; index--) {
      if (index >= 0 && index < state.chapterCount) { indexes.push(index); }
    }
    const bookUrl: string = book.bookUrl;
    this.prefetchTimer = setTimeout((): void => {
      this.prefetchTimer = undefined;
      MangaReaderSessionImpl.runPrefetch(this.dataGateway, bookUrl, indexes, generation,
        (): number => this.prefetchGeneration,
        (): MangaSessionState => this.stateValue);
    }, 0);
  }

  /** 预取循环体：每章前校验代数与 token，过期就整批放弃。 */
  private static runPrefetch(dataGateway: MangaReaderDataGateway, bookUrl: string,
    indexes: number[], generation: number,
    currentGeneration: () => number,
    currentState: () => MangaSessionState): void {
    let cursor: number = 0;
    const step: () => void = (): void => {
      if (generation !== currentGeneration()) {
        return;
      }
      if (cursor >= indexes.length) {
        return;
      }
      const index: number = indexes[cursor];
      cursor += 1;
      const state: MangaSessionState = currentState();
      const token: MangaLoadToken | undefined = mangaSessionTokenFor(state, index);
      if (token === undefined || !mangaSessionAccepts(state, token)) {
        step();
        return;
      }
      dataGateway.prefetchChapter(bookUrl, index).then((): void => {
        step();
      }).catch((): void => {
        // 上游 `runCatching { prefetchChapter }`：单章预取失败继续下一章。
        step();
      });
    };
    step();
  }

  /**
   * 上游 `loadChapter(chapterIndex)`：Loading/Ready 或窗口外直接返回，
   * 否则置 Loading 并发起加载，结果通过 `ChapterLoaded` 命令回到循环里。
   */
  private loadChapter(chapterIndex: number): void {
    const state: MangaSessionState = this.stateValue;
    if (chapterIndex < 0 || chapterIndex >= state.chapterCount) {
      return;
    }
    const existing: MangaChapterState | undefined = MangaReaderSessionImpl.chapterStateAt(state, chapterIndex);
    if (existing === undefined) {
      return;
    }
    if (existing.kind === MANGA_CHAPTER_LOADING || existing.kind === MANGA_CHAPTER_READY) {
      return;
    }
    const token: MangaLoadToken | undefined = mangaSessionTokenFor(state, chapterIndex);
    if (token === undefined) {
      return;
    }
    this.setChapterState(chapterIndex, mangaChapterLoading(token));
    const generation: number = this.loadGeneration;
    this.dataGateway.loadChapter(token.bookUrl, token.chapterIndex).then((content: MangaChapterContent): void => {
      if (generation !== this.loadGeneration) {
        return;
      }
      this.pending.push({
        kind: MANGA_CMD_CHAPTER_LOADED,
        token: token,
        result: { ok: true, chapter: content }
      } as MangaChapterLoadedCommand);
      this.drain().catch((): void => {});
    }).catch((error: Error): void => {
      if (generation !== this.loadGeneration) {
        return;
      }
      this.pending.push({
        kind: MANGA_CMD_CHAPTER_LOADED,
        token: token,
        result: { ok: false, message: MangaReaderSessionImpl.messageOf(error) }
      } as MangaChapterLoadedCommand);
      this.drain().catch((): void => {});
    });
  }

  /** 上游 `chapterLoaded`：token 过期就丢弃；Ready 且是当前章时把页码夹回最后一页。 */
  private chapterLoaded(command: MangaChapterLoadedCommand): void {
    if (!mangaSessionAccepts(this.stateValue, command.token)) {
      return;
    }
    let chapterState: MangaChapterState;
    if (command.result.ok && command.result.chapter !== undefined) {
      chapterState = mangaChapterReady(command.token, command.result.chapter);
    } else {
      chapterState = mangaChapterFailed(command.token, command.result.message ?? '', true);
    }
    this.setChapterState(command.token.chapterIndex, chapterState);
    if (chapterState.kind === MANGA_CHAPTER_READY
      && command.token.chapterIndex === this.stateValue.chapterIndex) {
      const ready = chapterState as MangaChapterReadyState;
      const lastPageIndex: number = Math.max(0, ready.chapter.pages.length - 1);
      const next: MangaSessionState = MangaReaderSessionImpl.copyState(this.stateValue);
      next.pageIndex = Math.max(0, Math.min(lastPageIndex, next.pageIndex));
      this.updateState(next);
    }
  }

  /** 上游 `setChapterState`：按 -1/0/1 写 previous/current/next，其它下标不动。 */
  private setChapterState(chapterIndex: number, chapter: MangaChapterState): void {
    const state: MangaSessionState = this.stateValue;
    const distance: number = chapterIndex - state.chapterIndex;
    if (distance !== -1 && distance !== 0 && distance !== 1) {
      return;
    }
    const next: MangaSessionState = MangaReaderSessionImpl.copyState(state);
    if (distance === -1) {
      next.previousChapter = chapter;
    } else if (distance === 0) {
      next.currentChapter = chapter;
    } else {
      next.nextChapter = chapter;
    }
    this.updateState(next);
  }

  /** 上游 `retryChapter`：正在加载就忽略，否则重新发起。 */
  private retryChapter(chapterIndex: number): void {
    const existing: MangaChapterState | undefined =
      MangaReaderSessionImpl.chapterStateAt(this.stateValue, chapterIndex);
    if (existing === undefined) {
      return;
    }
    if (existing.kind === MANGA_CHAPTER_LOADING) {
      return;
    }
    this.loadChapter(chapterIndex);
  }

  /**
   * 上游 `visiblePageChanged`：先更新页码；当前章已 Ready 时按 `ADJACENT_LOAD_DISTANCE`
   * 决定要不要补加载前后章；最后排一次进度落盘。
   */
  private async visiblePageChanged(command: MangaVisibleChapterCommand): Promise<void> {
    const state: MangaSessionState = this.stateValue;
    if (command.chapterIndex !== state.chapterIndex) {
      return;
    }
    const pageIndex: number = Math.max(0, command.pageIndex);
    const next: MangaSessionState = MangaReaderSessionImpl.copyState(state);
    next.pageIndex = pageIndex;
    this.updateState(next);
    if (state.currentChapter.kind !== MANGA_CHAPTER_READY) {
      return;
    }
    const ready = state.currentChapter as MangaChapterReadyState;
    const lastPageIndex: number = ready.chapter.pages.length - 1;
    // 相邻章跟随「向前/向后预下载」设置：对应方向为 0 就不预加载该方向。
    if (this.prefetchPrevCount > 0 && pageIndex < ADJACENT_LOAD_DISTANCE) {
      this.loadChapter(state.chapterIndex - 1);
    }
    if (this.prefetchNextCount > 0 && pageIndex >= lastPageIndex - ADJACENT_LOAD_DISTANCE + 1) {
      this.loadChapter(state.chapterIndex + 1);
    }
    await this.scheduleProgressPersist();
  }

  /** 上游 `applyProgress`：先落库，再按进度换章（`persist = false`，刚才已落过）。 */
  private async applyProgress(command: MangaApplyProgressCommand): Promise<void> {
    const book: MangaBookState | undefined = this.stateValue.book;
    if (book === undefined) {
      return;
    }
    await this.dataGateway.applyProgress(book.bookUrl, command.progress);
    const chapterCount: number = this.stateValue.chapterCount;
    if (chapterCount === 0) {
      return;
    }
    const target: number = Math.max(0, Math.min(chapterCount - 1, command.progress.chapterIndex));
    await this.moveTo(target, command.progress.pageIndex, false);
  }

  /** 上游 `persistProgress`：把当前章/页写进书行，并记下这次落盘时间。 */
  private async persistProgress(): Promise<void> {
    const state: MangaSessionState = this.stateValue;
    const book: MangaBookState | undefined = state.book;
    if (book === undefined) {
      return;
    }
    await this.dataGateway.persistProgress(book.bookUrl, state.chapterIndex, state.pageIndex);
    this.lastProgressPersistAt = Date.now();
  }

  /**
   * 上游 `scheduleProgressPersist`：3 秒内只落一次。
   * 距上次落盘已满 3 秒就立刻落，否则排一个定时器，到点投 `PersistVisibleProgress` 命令。
   */
  private async scheduleProgressPersist(): Promise<void> {
    if (this.progressTimer !== undefined) {
      return;
    }
    const remaining: number = Math.max(0, this.lastProgressPersistAt + PROGRESS_PERSIST_INTERVAL_MS - Date.now());
    if (remaining === 0) {
      await this.persistProgress();
      return;
    }
    this.progressTimer = setTimeout((): void => {
      this.progressTimer = undefined;
      if (this.closed) {
        return;
      }
      this.pending.push({ kind: MANGA_CMD_PERSIST_VISIBLE_PROGRESS } as MangaSimpleCommand);
      this.drain().catch((): void => {});
    }, remaining);
  }

  /** 上游 `cancelScheduledProgressPersist`。 */
  private cancelScheduledProgressPersist(): void {
    if (this.progressTimer !== undefined) {
      clearTimeout(this.progressTimer);
      this.progressTimer = undefined;
    }
  }

  /**
   * 上游 `resetLoadScope()`：取消在途加载。
   * 本地用代数递增实现：旧代数的异步结果回来时直接丢弃，不写状态。
   */
  private resetLoadScope(): void {
    this.loadGeneration += 1;
    this.prefetchGeneration += 1;
    if (this.prefetchTimer !== undefined) {
      clearTimeout(this.prefetchTimer);
      this.prefetchTimer = undefined;
    }
  }

  /** 上游 `retainChapterResources`：把 `[i-1, i+1]` 交给网关做保留窗口记账。 */
  private retainChapterResources(chapterIndex: number): void {
    const state: MangaSessionState = this.stateValue;
    const book: MangaBookState | undefined = state.book;
    if (book === undefined) {
      return;
    }
    const retained: number[] = [];
    for (let index = chapterIndex - 1; index <= chapterIndex + 1; index++) {
      if (index >= 0 && index < state.chapterCount) {
        retained.push(index);
      }
    }
    const bookUrl: string = book.bookUrl;
    this.dataGateway.retainChapterResources(bookUrl, retained).catch((): void => {
      // 保留窗口只是内存记账，失败不影响阅读。
    });
  }

  /** 上游 `syncProgress`：查云端有没有更新的进度，有就发 `ConfirmProgress` 让 UI 询问。 */
  private async syncProgress(): Promise<void> {
    const book: MangaBookState | undefined = this.stateValue.book;
    if (book === undefined) {
      return;
    }
    const newer: MangaProgressState | undefined = await this.dataGateway.syncProgress(book.bookUrl);
    if (newer !== undefined) {
      this.emit({ kind: MANGA_EVT_CONFIRM_PROGRESS, progress: newer } as MangaConfirmProgressEvent);
    }
  }

  /** 上游 `shutdown()`：收尾（存进度、暂停、释放资源）后关闭会话。 */
  private async shutdown(): Promise<void> {
    this.cancelScheduledProgressPersist();
    await this.persistProgress();
    const book: MangaBookState | undefined = this.stateValue.book;
    if (book !== undefined) {
      await this.dataGateway.pause(book.bookUrl, book.inBookshelf);
    }
    await this.dataGateway.releaseAllChapterResources();
    this.closed = true;
    this.pending = [];
    if (this.prefetchTimer !== undefined) {
      clearTimeout(this.prefetchTimer);
      this.prefetchTimer = undefined;
    }
    this.resetLoadScope();
  }

  // ---------------------------------------------------------------- 状态/事件分发

  private updateState(next: MangaSessionState): void {
    this.stateValue = next;
    const snapshot: MangaSessionState = MangaReaderSessionImpl.copyState(next);
    const listeners: MangaStateListener[] = this.stateListeners.slice();
    for (let index = 0; index < listeners.length; index++) {
      try {
        listeners[index](snapshot);
      } catch (_) {
        // 单个订阅者抛错不影响其他订阅者（上游 Flow 的 collect 各自独立）。
      }
    }
  }

  private emit(event: MangaSessionEvent): void {
    const listeners: MangaEventListener[] = this.eventListeners.slice();
    for (let index = 0; index < listeners.length; index++) {
      try {
        listeners[index](event);
      } catch (_) {
        // 同上。
      }
    }
  }

  // ---------------------------------------------------------------- 纯函数

  private static initialState(sessionId: MangaSessionId): MangaSessionState {
    return {
      sessionId: sessionId,
      revision: 0,
      book: undefined,
      chapterIndex: 0,
      pageIndex: 0,
      chapterCount: 0,
      previousChapter: mangaChapterEmpty(),
      currentChapter: mangaChapterEmpty(),
      nextChapter: mangaChapterEmpty(),
      resumed: false,
      openError: undefined
    };
  }

  /** 逐字段复制（ArkTS 不能用对象展开）。章节状态对象本身不可变，可以直接共享。 */
  private static copyState(state: MangaSessionState): MangaSessionState {
    return {
      sessionId: state.sessionId,
      revision: state.revision,
      book: state.book === undefined ? undefined : MangaReaderSessionImpl.copyBook(state.book),
      chapterIndex: state.chapterIndex,
      pageIndex: state.pageIndex,
      chapterCount: state.chapterCount,
      previousChapter: state.previousChapter,
      currentChapter: state.currentChapter,
      nextChapter: state.nextChapter,
      resumed: state.resumed,
      openError: state.openError
    };
  }

  private static copyBook(book: MangaBookState): MangaBookState {
    return {
      bookUrl: book.bookUrl,
      name: book.name,
      author: book.author,
      coverUrl: book.coverUrl,
      customCoverUrl: book.customCoverUrl,
      sourceOrigin: book.sourceOrigin,
      sourceName: book.sourceName,
      sourceType: book.sourceType,
      inBookshelf: book.inBookshelf,
      scrollMode: book.scrollMode,
      sidePaddingDp: book.sidePaddingDp,
      isLocal: book.isLocal,
      chapterTitles: book.chapterTitles.slice()
    };
  }

  private static withBook(state: MangaSessionState, book: MangaBookState): MangaSessionState {
    const next: MangaSessionState = MangaReaderSessionImpl.copyState(state);
    next.book = book;
    return next;
  }

  /** 上游 `MangaSessionState.chapterStateAt(chapterIndex)`：窗口外返回 null。 */
  private static chapterStateAt(state: MangaSessionState, chapterIndex: number): MangaChapterState | undefined {
    const distance: number = chapterIndex - state.chapterIndex;
    if (distance === -1) { return state.previousChapter; }
    if (distance === 0) { return state.currentChapter; }
    if (distance === 1) { return state.nextChapter; }
    return undefined;
  }

  private static messageOf(error: Object): string {
    if (error instanceof Error) {
      return error.message.length > 0 ? error.message : 'Action failed';
    }
    const text: string = String(error);
    return text.length > 0 ? text : 'Action failed';
  }
}
