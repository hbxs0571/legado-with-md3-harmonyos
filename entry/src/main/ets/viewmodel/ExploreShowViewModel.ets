/**
 * 探索结果页状态容器（阶段B「补状态容器到103个」）。
 *
 * 对齐上游 `ui/book/explore/ExploreShowViewModel.kt`（472 行）：16 字段 UiState +
 * 16 类 Intent + 2 类 Effect，单一 onIntent 入口，四个状态源合成后整份回推。
 * 沿用 `SearchViewModel.ets` 的本地范式：bindStateSink 绑定即回推（整份替换，因为
 * ArkTS 的 @State 只跟踪一层，就地改字段不会重绘）、bindEffectSink 推一次性效果、
 * dispose 断开 sink。
 *
 * ## 与页面的边界
 * - 16 字段 `ExploreShowUiState`、四个状态源（load/kind/display/page）、books 与全部
 *   业务方法都归属本容器；页面只保留 ArkUI 组件树、主题 `@StorageProp`、Scroller、
 *   预览/下拉/跳页/滚动位置等纯 UI 态。
 * - 需要 context 的仓储调用一律走 `onIntent(context, ...)` 的参数注入，容器不拿全局 context；
 *   异步续页回调用首次注入的 context（由页面给出，不是全局获取）。
 * - 宿主回调（加入书架/冲突处置）通过 `ExploreShowHost` 注入，一次性效果
 *   （打开详情/消息）走 effectSink。
 */
import { Context } from '@kit.AbilityKit';
import { BookSource } from '@legado/sourceengine';
import { Book } from '../model/Book';
import { BookSource as LocalBookSource } from '../model/BookSource';
import { LegadoSourceMapper } from '../bookSource/LegadoSourceMapper';
import { ExploreCoordinator, ExploreOutcome } from '../bookSource/ExploreCoordinator';
import { ExploreKind, ExploreKindParser } from '../bookSource/ExploreKind';
import { supportsPageSelection } from '../bookSource/PageSelection';
import { SearchBookItem } from '../bookSource/SourceModels';
import { bookCoverSharedElementKey } from '../data/model/BookCoverSharedElement';
import {
  EXPLORE_GRID_COUNT_MAX,
  EXPLORE_GRID_COUNT_MIN,
  EXPLORE_GRID_LANDSCAPE_DEFAULT,
  EXPLORE_GRID_PORTRAIT_DEFAULT,
  EXPLORE_LAYOUT_MODE_GRID,
  EXPLORE_LAYOUT_MODE_LIST
} from '../data/repository/ExploreLayoutSettings';
import { BookShelfState } from '../components/booksource/SearchBookItems';
import { BookshelfConflict, ConflictBookSummary } from '../components/booksource/BookshelfConflictSheet';
import { ChangeSourceMigrationOptions } from '../domain/usecase/ChangeSourceSearchUseCase';
import {
  combineExploreShowUiState,
  emptyExplorePageState,
  emptyExploreShowDisplayState,
  emptyExploreShowKindState,
  emptyExploreShowLoadState,
  emptyExploreShowUiState,
  ExploreBookItemUi,
  ExplorePageState,
  ExploreShowDisplayState,
  ExploreShowEffect,
  ExploreShowIntent,
  ExploreShowKindState,
  ExploreShowLoadState,
  ExploreShowSheet,
  ExploreShowUiState,
  openBookInfoEffect,
  showMessageEffect
} from '../bookSource/ExploreShowContract';
import { appContainer } from '../di/AppContainer';
import { Strings } from '../lib/Strings';

/** 一页结果条数；上游没有显式常量，本地沿用发现页的 20 条口径。 */
const PAGE_SIZE: number = 20;
/** 自动续页上限，对齐上游 `ExploreShowViewModel.kt:84 MAX_AUTO_PAGES = 3`。 */
const MAX_AUTO_PAGES: number = 3;
/** 自动续页间隔，对齐上游 `ExploreShowViewModel.kt:85 AUTO_PAGE_DELAY_MS = 500L`。 */
const AUTO_PAGE_DELAY_MS: number = 500;

/** 宿主注入：加入书架、冲突处置。 */
export interface ExploreShowHost {
  addToShelf: (item: SearchBookItem) => Promise<ConflictBookSummary[]>;
  resolveShelfConflict: (existingBookUrl: string, incomingBookUrl: string, mode: string,
    options: ChangeSourceMigrationOptions) => Promise<string>;
}

/**
 * 回推给页面的状态快照：16 字段 UiState + 页面方法仍需镜像的四个状态源与本地派生值。
 * 页面保留原 getter/UI 读点，靠这份快照整份刷新；所有写操作都改走容器 Intent。
 */
export interface ExploreShowSnapshot {
  uiState: ExploreShowUiState;
  loadState: ExploreShowLoadState;
  kindState: ExploreShowKindState;
  displayState: ExploreShowDisplayState;
  pageState: ExplorePageState;
  gridPortrait: number;
  gridLandscape: number;
  landscape: boolean;
  kindUrl: string;
  bookshelfConflict: BookshelfConflict | undefined;
  isResolvingBookshelfConflict: boolean;
}

export class ExploreShowViewModel {
  // ---- 四个状态源（对齐上游 `_loadState`/`_kindState`/`_displayState`/`_pageState`） ----
  private loadState: ExploreShowLoadState = emptyExploreShowLoadState();
  private kindState: ExploreShowKindState = emptyExploreShowKindState();
  private displayState: ExploreShowDisplayState = emptyExploreShowDisplayState();
  private pageState: ExplorePageState = emptyExplorePageState();
  /** 已装载的结果项（书架状态已在装载时折进元素）。 */
  private books: ExploreBookItemUi[] = [];
  /** 16 字段合成状态（对齐上游 `_uiState`）。 */
  private uiState: ExploreShowUiState = emptyExploreShowUiState();

  /** 封面设置里的探索页过滤档位（页面 `@Prop exploreFilterState` 注入）。 */
  private filterStateId: number = 0;
  private bookshelfConflict: BookshelfConflict | undefined = undefined;
  private isResolvingBookshelfConflict: boolean = false;

  /** 书架快照（页面 `@Prop shelfBooks` 注入）。 */
  private shelfBooks: Book[] = [];

  /** 横竖屏各存一份的列数偏好（上游是 localPreferences 的两条 key）。 */
  private gridPortrait: number = EXPLORE_GRID_PORTRAIT_DEFAULT;
  private gridLandscape: number = EXPLORE_GRID_LANDSCAPE_DEFAULT;
  private landscape: boolean = false;

  /** 当前分类地址（上游 `exploreUrl`）。 */
  private kindUrl: string = '';
  /** 加载代次：切分类/刷新/跳页都自增，回来对不上就丢弃（上游 `loadGeneration`）。 */
  private generation: number = 0;
  /** 已自动续页次数（上游 `autoPageCount`）。 */
  private autoPageCount: number = 0;
  /** 下一页页码（上游 `page`）。 */
  private nextPage: number = 1;
  /** 触发冲突的那本书（上游 `pendingBook`）。 */
  private pendingShelfBook: SearchBookItem | undefined = undefined;
  /** 重入保护（上游 `initialized`）与记下的 url 对。 */
  private initialized: boolean = false;
  private loadedSourceUrl: string = '';
  private loadedExploreUrl: string = '';
  /** 页面注入的 context（用于异步续页落库），只在 onIntent/attach 时由页面给。 */
  private context: Context | undefined = undefined;

  /** 过滤缓存（对齐上游 `remember(state.books, filterStateId)`）。 */
  private filterCacheBooks: ExploreBookItemUi[] | undefined = undefined;
  private filterCacheStateId: number = -1;
  private filterCacheResult: ExploreBookItemUi[] = [];

  private stateSink: ((snapshot: ExploreShowSnapshot) => void) | undefined = undefined;
  private effectSink: ((effect: ExploreShowEffect) => void) | undefined = undefined;
  private host: ExploreShowHost | undefined = undefined;
  private disposed: boolean = false;

  constructor() {
  }

  // ───────────────────────── 绑定 / 生命周期 ─────────────────────────

  /** 绑定状态出口；绑定即回推当前值。 */
  bindStateSink(sink: (snapshot: ExploreShowSnapshot) => void): void {
    this.stateSink = sink;
    this.publish();
  }

  bindEffectSink(sink: (effect: ExploreShowEffect) => void): void {
    this.effectSink = sink;
  }

  bindHost(host: ExploreShowHost): void {
    this.host = host;
  }

  currentState(): ExploreShowUiState {
    return this.uiState;
  }

  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.effectSink = undefined;
    this.host = undefined;
    this.context = undefined;
  }

  /** 书架快照变化（`@Prop` 单向，页面需显式转发；对齐上游 `observeBookshelf`）。 */
  attachBooks(books: Book[]): void {
    this.shelfBooks = books.slice(0);
    this.recomputeShelfStates();
  }

  /** 过滤档位变化（页面 `@Prop exploreFilterState` 注入）。 */
  attachFilterState(filterStateId: number): void {
    this.filterStateId = filterStateId;
    this.combineState();
  }

  /**
   * 读布局偏好（上游 `loadLayoutMode` + `loadGridCount`）。
   * 横竖屏由页面用 `getUIContext().px2vp` 算好后传入——容器不持有 UIContext，
   * 也不使用 `display.px2vp`（该命名空间无此换算），避免换算口径与页面不一致。
   */
  loadLayoutSettings(context: Context, landscape: boolean): void {
    this.context = context;
    this.landscape = landscape;
    appContainer().exploreLayoutSettings.load(context).then((settings): void => {
      this.patchDisplay(undefined, settings.layoutMode, undefined, undefined);
      this.gridPortrait = settings.gridPortrait;
      this.gridLandscape = settings.gridLandscape;
    }).catch((): void => {
      // 读失败就用默认值，界面不因此中断。
    });
  }

  /** 外部改了布局偏好（上游共享 ViewModel 的 layoutState/gridCount）：重读一次。 */
  reloadLayoutSettings(): void {
    const context = this.context;
    if (context !== undefined) { this.loadLayoutSettings(context, this.landscape); }
  }

  // ───────────────────────── 状态合成 / 回推 ─────────────────────────

  /** 四个状态源 + 书架/冲突合成 16 字段 UiState（上游 `combineUiState` :198-257）。 */
  private combineState(): void {
    this.uiState = combineExploreShowUiState(this.loadState, this.kindState, this.displayState,
      this.books, this.pageState, this.filterStateId, this.bookshelfConflict,
      this.isResolvingBookshelfConflict);
    this.publish();
  }

  /** 整份回推快照；ArkTS 的 @State 只跟踪一层，就地改字段不会重绘。 */
  private publish(): void {
    if (this.disposed) { return; }
    const sink = this.stateSink;
    if (sink === undefined) { return; }
    const snapshot: ExploreShowSnapshot = {
      uiState: this.uiState,
      loadState: this.loadState,
      kindState: this.kindState,
      displayState: this.displayState,
      pageState: this.pageState,
      gridPortrait: this.gridPortrait,
      gridLandscape: this.gridLandscape,
      landscape: this.landscape,
      kindUrl: this.kindUrl,
      bookshelfConflict: this.bookshelfConflict,
      isResolvingBookshelfConflict: this.isResolvingBookshelfConflict
    };
    sink(snapshot);
  }

  private emitEffect(effect: ExploreShowEffect): void {
    if (this.disposed) { return; }
    const sink = this.effectSink;
    if (sink !== undefined) { sink(effect); }
  }

  // ---- 四个状态源的整对象写入（对齐上游 `_xxx.update { it.copy(...) }`） ----

  private patchLoad(isLoading: number | undefined, isRefreshing: number | undefined,
    isEnd: number | undefined, errorMsg: string | undefined): void {
    const next: ExploreShowLoadState = {
      isLoading: isLoading === undefined ? this.loadState.isLoading : isLoading !== 0,
      isRefreshing: isRefreshing === undefined ? this.loadState.isRefreshing : isRefreshing !== 0,
      isEnd: isEnd === undefined ? this.loadState.isEnd : isEnd !== 0,
      errorMsg: errorMsg === undefined ? this.loadState.errorMsg : errorMsg
    };
    this.loadState = next;
    this.combineState();
  }

  private patchPage(currentPage: number | undefined, canJumpPage: number | undefined): void {
    const next: ExplorePageState = {
      currentPage: currentPage === undefined ? this.pageState.currentPage : currentPage,
      canJumpPage: canJumpPage === undefined ? this.pageState.canJumpPage : canJumpPage !== 0
    };
    this.pageState = next;
    this.combineState();
  }

  private patchKind(kinds: ExploreKind[] | undefined, selectedKindTitle: string | undefined): void {
    const next: ExploreShowKindState = {
      kinds: kinds === undefined ? this.kindState.kinds : kinds,
      selectedKindTitle: selectedKindTitle === undefined
        ? this.kindState.selectedKindTitle : selectedKindTitle
    };
    this.kindState = next;
    this.combineState();
  }

  private patchDisplay(sourceUrl: string | undefined, layoutState: number | undefined,
    gridCount: number | undefined, sheet: ExploreShowSheet | undefined): void {
    const next: ExploreShowDisplayState = {
      sourceUrl: sourceUrl === undefined ? this.displayState.sourceUrl : sourceUrl,
      layoutState: layoutState === undefined ? this.displayState.layoutState : layoutState,
      gridCount: gridCount === undefined ? this.displayState.gridCount : gridCount,
      sheet: sheet === undefined ? this.displayState.sheet : sheet
    };
    this.displayState = next;
    this.combineState();
  }

  // ───────────────────────── Intent 分派（上游 :113-165） ─────────────────────────

  onIntent(context: Context, intent: ExploreShowIntent): void {
    this.context = context;
    const kind = intent.kind;
    if (kind === 'InitData') {
      this.initData(intent.sourceUrl, intent.exploreUrl);
    } else if (kind === 'LoadMore') {
      this.loadMore(false, false);
    } else if (kind === 'JumpToPage') {
      this.jumpToPage(intent.value);
    } else if (kind === 'ForceLoadNext') {
      this.loadMore(false, true);
    } else if (kind === 'Refresh') {
      this.loadMore(true, false);
    } else if (kind === 'SwitchKind') {
      const target = intent.kind_;
      if (target !== undefined) { this.switchKind(target); }
    } else if (kind === 'ToggleLayout') {
      this.toggleLayout();
    } else if (kind === 'SaveGridCount') {
      this.saveGridCount(intent.value);
    } else if (kind === 'ShowSheet') {
      this.patchDisplay(undefined, undefined, undefined, intent.sheet);
    } else if (kind === 'DismissSheet') {
      this.patchDisplay(undefined, undefined, undefined, ExploreShowSheet.None);
    } else if (kind === 'OpenBook') {
      const book = intent.book;
      if (book !== undefined) { this.emitEffect(openBookInfoEffect(book, intent.sharedCoverKey)); }
    } else if (kind === 'AddToShelf') {
      const book = intent.book;
      if (book !== undefined) { this.requestAddToShelf(book); }
    } else if (kind === 'DismissBookshelfConflict') {
      this.dismissBookshelfConflict();
    } else if (kind === 'OpenBookshelfConflictBook') {
      this.openBookshelfConflictBook();
    } else if (kind === 'CoexistWithBookshelfConflict') {
      this.resolveBookshelfConflict(intent.existingBookUrl, intent.options, true);
    } else if (kind === 'MigrateBookshelfConflict') {
      this.resolveBookshelfConflict(intent.existingBookUrl, intent.options, false);
    }
  }

  // ───────────────────────── 业务方法 ─────────────────────────

  /** 初始化（上游 `initData` :259-292）。 */
  private initData(sourceUrl: string, exploreUrl: string): void {
    if (this.initialized && this.loadedSourceUrl === sourceUrl
      && this.loadedExploreUrl === exploreUrl) {
      return;
    }
    this.initialized = true;
    this.loadedSourceUrl = sourceUrl;
    this.loadedExploreUrl = exploreUrl;
    this.kindUrl = exploreUrl;
    // findSource 从 displayState.sourceUrl 取地址，先写进去再发加载。
    this.patchDisplay(sourceUrl, undefined, undefined, undefined);
    this.patchKind(ExploreKindParser.parseForSource(sourceUrl), '');
    this.patchPage(1, supportsPageSelection(exploreUrl) ? 1 : 0);
    this.loadMore(true, false);
  }

  /** 切分类（上游 `switchKind` :298-310）。 */
  private switchKind(kind: ExploreKind): void {
    this.generation++;
    this.patchKind(undefined, kind.title);
    this.kindUrl = kind.url;
    this.patchPage(undefined, supportsPageSelection(kind.url) ? 1 : 0);
    this.books = [];
    this.patchLoad(0, undefined, 0, '');
    this.nextPage = 1;
    this.autoPageCount = 0;
    this.loadMore(true, false);
  }

  /** 跳页（上游 `jumpToPage` :360-373）。 */
  private jumpToPage(target: number): void {
    if (!this.pageState.canJumpPage) { return; }
    this.generation++;
    this.books = [];
    this.patchLoad(0, undefined, 0, '');
    this.nextPage = Math.max(1, Math.round(target));
    this.patchPage(this.nextPage, undefined);
    this.autoPageCount = 0;
    this.loadMore(false, true);
  }

  /** 切换布局并落盘（上游 `toggleLayout` :312-321）。 */
  private toggleLayout(): void {
    const next = this.displayState.layoutState === EXPLORE_LAYOUT_MODE_GRID
      ? EXPLORE_LAYOUT_MODE_LIST : EXPLORE_LAYOUT_MODE_GRID;
    this.pendingScrollIndex = this.isGridMode() ? this.gridFirstIndex : this.listFirstIndex;
    this.patchDisplay(undefined, next, undefined, undefined);
    const context = this.context;
    if (context === undefined) { return; }
    appContainer().exploreLayoutSettings.saveLayoutMode(context, next).catch((): void => {
      // 落盘失败不影响本次切换，下次进来回到旧值。
    });
  }

  /** 改列数并落盘（上游 `saveGridCount` :347-358）。 */
  private saveGridCount(count: number): void {
    const clamped = appContainer().exploreLayoutSettings.clampGridCount(count);
    if (this.landscape) { this.gridLandscape = clamped; } else { this.gridPortrait = clamped; }
    const context = this.context;
    if (context === undefined) { return; }
    appContainer().exploreLayoutSettings.saveGridCount(context, clamped, this.landscape).catch((): void => {
      // 同上。
    });
    this.patchDisplay(undefined, undefined, this.gridCount(), undefined);
  }

  /** 是否网格态（上游 `isGridMode = state.layoutState == 1`）。 */
  isGridMode(): boolean {
    return this.displayState.layoutState === EXPLORE_LAYOUT_MODE_GRID;
  }

  /** 当前朝向该用的列数（上游 `gridCount`，横屏竖屏各存一份）。 */
  gridCount(): number {
    return appContainer().exploreLayoutSettings.gridCountFor({
      layoutMode: this.displayState.layoutState,
      gridPortrait: this.gridPortrait,
      gridLandscape: this.gridLandscape
    }, this.landscape);
  }

  /** 网格列模板，例如 3 列 → `1fr 1fr 1fr`。 */
  columnsTemplate(): string {
    const count = Math.min(Math.max(this.gridCount(), EXPLORE_GRID_COUNT_MIN), EXPLORE_GRID_COUNT_MAX);
    const parts: string[] = [];
    for (let index = 0; index < count; index++) { parts.push('1fr'); }
    return parts.join(' ');
  }

  /** 取书源（上游 `repository.getBookSource(sourceUrl)`）。 */
  private findSource(): BookSource | null {
    const all: LocalBookSource[] = appContainer().bookSource.getAll();
    for (const source of all) {
      if (source.bookSourceUrl === this.uiState.sourceUrl) {
        return LegadoSourceMapper.fromLocal(source);
      }
    }
    return null;
  }

  /**
   * 续页（上游 `loadMore` :375-404）：加载中、或已到底且不是刷新/强制，直接返回。
   */
  private loadMore(isRefresh: boolean, forceLoad: boolean): void {
    if (this.loadState.isLoading) { return; }
    if (this.loadState.isEnd && !isRefresh && !forceLoad) { return; }
    const source = this.findSource();
    if (source === null) {
      this.patchLoad(0, undefined, undefined, '找不到这本书的书源，无法继续加载');
      return;
    }
    if (this.kindUrl.length === 0) {
      // 上游 `incomingExploreUrl == null` 的路径：先列分类，让用户选。
      this.patchDisplay(undefined, undefined, undefined, ExploreShowSheet.KindSelect);
      this.patchLoad(0, undefined, undefined, undefined);
      return;
    }
    this.generation++;
    const generation = this.generation;
    this.patchLoad(1, isRefresh ? 1 : 0, (isRefresh || forceLoad) ? 0 : undefined, '');
    if (isRefresh) {
      this.nextPage = 1;
      this.autoPageCount = 0;
      this.books = [];
    }
    if (forceLoad) { this.autoPageCount = 0; }
    const requestPage = this.nextPage;
    ExploreCoordinator.explore(source, this.kindUrl, requestPage).then((outcome: ExploreOutcome): void => {
      if (generation !== this.generation) { return; }
      if (outcome.error.length > 0) {
        this.patchLoad(undefined, undefined, undefined, outcome.error);
        this.finishLoading();
        return;
      }
      // 上游 `fetchPage` 在去重之前就把整页结果落 searchBooks 表。
      this.saveSearchBooks(outcome.books);
      const existing: Set<string> = new Set<string>();
      for (const entry of this.books) {
        if (entry.book.bookUrl.length > 0) { existing.add(entry.book.bookUrl); }
      }
      const fresh: SearchBookItem[] = [];
      for (const item of outcome.books) {
        if (item.bookUrl.length > 0 && existing.has(item.bookUrl)) { continue; }
        existing.add(item.bookUrl);
        fresh.push(item);
      }
      if (fresh.length === 0) {
        this.fetchNextAutoPageOrFinish(source, generation);
        return;
      }
      this.books = this.books.concat(this.wrapBooks(fresh));
      this.patchPage(requestPage, undefined);
      this.nextPage = requestPage + 1;
      this.autoPageCount = 0;
      this.patchLoad(undefined, undefined, outcome.books.length < PAGE_SIZE ? 1 : 0, undefined);
      this.finishLoading();
    }).catch((error: Error): void => {
      if (generation !== this.generation) { return; }
      this.patchLoad(undefined, undefined, undefined, error.message);
      this.finishLoading();
    });
  }

  /** 本页被去重后为空：再抓一页，最多 3 页（上游 `fetchNextAutoPageOrFinish` :438-452）。 */
  private fetchNextAutoPageOrFinish(source: BookSource, generation: number): void {
    this.nextPage++;
    this.autoPageCount++;
    if (this.autoPageCount >= MAX_AUTO_PAGES) {
      this.patchLoad(undefined, undefined, 1, undefined);
      this.finishLoading();
      return;
    }
    setTimeout((): void => {
      if (generation !== this.generation) { return; }
      this.patchLoad(0, undefined, undefined, undefined);
      this.loadMore(false, true);
    }, AUTO_PAGE_DELAY_MS);
  }

  /** 结果落 searchBooks 缓存（上游 `saveSearchBooksUseCase.save`）；失败只记日志。 */
  private saveSearchBooks(books: SearchBookItem[]): void {
    if (books.length === 0) { return; }
    const context = this.context;
    if (context === undefined) { return; }
    appContainer().searchBook.save(context, books).catch((error: Error): void => {
      console.error(`探索结果落库失败：${error.message}`);
    });
  }

  private finishLoading(): void {
    this.patchLoad(0, 0, undefined, undefined);
  }

  /** 一本书在书架里的状态（对齐上游 `ResolveBookShelfStateUseCase`）。 */
  private shelfStateOf(item: SearchBookItem): BookShelfState {
    if (item.bookUrl.length > 0) {
      for (const book of this.shelfBooks) {
        if ((book.contentPath ?? '') === item.bookUrl) { return BookShelfState.IN_SHELF; }
      }
    }
    for (const book of this.shelfBooks) {
      if (book.title === item.name && book.author === item.author) {
        return BookShelfState.SAME_NAME_AUTHOR;
      }
    }
    return BookShelfState.NOT_IN_SHELF;
  }

  /** 把一批搜索结果包成 `ExploreBookItemUi`。 */
  private wrapBooks(items: SearchBookItem[]): ExploreBookItemUi[] {
    const wrapped: ExploreBookItemUi[] = [];
    for (const item of items) {
      wrapped.push({ book: item, shelfState: this.shelfStateOf(item) });
    }
    return wrapped;
  }

  /** 按当前书架重算所有结果项的 shelfState。 */
  private recomputeShelfStates(): void {
    const next: ExploreBookItemUi[] = [];
    let changed = false;
    for (const entry of this.books) {
      const state = this.shelfStateOf(entry.book);
      if (state !== entry.shelfState) { changed = true; }
      next.push({ book: entry.book, shelfState: state });
    }
    if (changed) {
      this.books = next;
      this.combineState();
    }
  }

  /** 四档过滤（上游 `BookFilterState.fromId`）。 */
  filteredBooks(): ExploreBookItemUi[] {
    const mode = this.filterStateId;
    if (mode !== 1 && mode !== 2 && mode !== 3) { return this.books; }
    if (this.filterCacheBooks === this.books && this.filterCacheStateId === mode) {
      return this.filterCacheResult;
    }
    const result: ExploreBookItemUi[] = [];
    for (const entry of this.books) {
      const state = entry.shelfState;
      if (mode === 1 && state !== BookShelfState.IN_SHELF) { result.push(entry); }
      else if (mode === 2 && state !== BookShelfState.SAME_NAME_AUTHOR) { result.push(entry); }
      else if (mode === 3 && state === BookShelfState.NOT_IN_SHELF) { result.push(entry); }
    }
    this.filterCacheBooks = this.books;
    this.filterCacheStateId = mode;
    this.filterCacheResult = result;
    return result;
  }

  /** 共享元素键：网格 `explore:grid:N`、列表 `explore:list:N`（上游同名）。 */
  sharedKeyOf(item: SearchBookItem, index: number): string {
    const scope = this.isGridMode() ? `explore:grid:${index}` : `explore:list:${index}`;
    return bookCoverSharedElementKey(item.bookUrl, scope);
  }

  /** 滚动到接近底部就续页（上游 `shouldLoadMore`）。 */
  shouldLoadMore(index: number, total: number): boolean {
    if (total === 0 || this.loadState.isLoading || this.loadState.isRefreshing
      || this.loadState.isEnd) { return false; }
    if (this.loadState.errorMsg.length > 0) { return false; }
    return this.isGridMode() ? index >= total - 1 : index >= total - 3;
  }

  /** 预览面板的书架状态（上游 `ExploreShowScreen.kt:482-498`）。 */
  previewShelfState(item: SearchBookItem): BookShelfState {
    const url = item.bookUrl;
    for (const entry of this.books) {
      if (entry.book.bookUrl === url) { return entry.shelfState; }
    }
    return BookShelfState.NOT_IN_SHELF;
  }

  // ---- 滚动位置：页面 `.onScrollIndex` 回填，容器在切布局时搬运（上游 LaunchedEffect） ----

  private listScroller: Scroller | undefined = undefined;
  private gridScroller: Scroller | undefined = undefined;
  private listFirstIndex: number = 0;
  private gridFirstIndex: number = 0;
  private pendingScrollIndex: number = -1;

  bindScrollers(list: Scroller, grid: Scroller): void {
    this.listScroller = list;
    this.gridScroller = grid;
  }

  setListFirstIndex(index: number): void {
    this.listFirstIndex = index;
  }

  setGridFirstIndex(index: number): void {
    this.gridFirstIndex = index;
  }

  /** 切布局后把新布局滚到旧布局的位置（上游 `ExploreShowScreen.kt:216-226`）。 */
  applyPendingScroll(): void {
    const target = this.pendingScrollIndex;
    if (target < 0) { return; }
    this.pendingScrollIndex = -1;
    if (target === 0) { return; }
    if (this.isGridMode()) {
      this.gridScroller?.scrollToIndex(target, true);
    } else {
      this.listScroller?.scrollToIndex(target, true);
    }
  }

  // ---- 加架冲突（对齐上游 `BookshelfConflictController`） ----

  /** 把一条搜索结果转成冲突面板的摘要。 */
  private summaryOf(item: SearchBookItem): ConflictBookSummary {
    const summary = new ConflictBookSummary();
    summary.bookUrl = item.bookUrl;
    summary.name = item.name;
    summary.author = item.author;
    summary.coverUrl = item.coverUrl;
    summary.customCoverUrl = '';
    summary.origin = item.origin;
    summary.sourceName = item.originName;
    summary.totalChapterNum = 0;
    summary.latestChapterTitle = item.lastChapter;
    return summary;
  }

  /** 加架（上游 `addToShelf` :46-58）。 */
  private requestAddToShelf(item: SearchBookItem): void {
    this.pendingShelfBook = item;
    const host = this.host;
    if (host === undefined) { return; }
    host.addToShelf(item).then((candidates: ConflictBookSummary[]): void => {
      if (candidates.length === 0) {
        this.pendingShelfBook = undefined;
        this.emitEffect(showMessageEffect(Strings.get('book_added_to_shelf')));
        return;
      }
      const conflict = new BookshelfConflict();
      conflict.incoming = this.summaryOf(item);
      conflict.candidates = candidates;
      this.bookshelfConflict = conflict;
      this.publish();
    }).catch((error: Error): void => {
      this.pendingShelfBook = undefined;
      this.emitEffect(showMessageEffect('加入书架失败：' + error.message));
    });
  }

  /** 收起冲突面板并清掉 pending（上游 `dismiss`）。 */
  private dismissBookshelfConflict(): void {
    this.bookshelfConflict = undefined;
    this.pendingShelfBook = undefined;
    this.publish();
  }

  /** 打开冲突里的已有副本（上游 `OpenBookshelfConflictBook`）：先收起再导航。 */
  private openBookshelfConflictBook(): void {
    const conflict = this.bookshelfConflict;
    if (conflict === undefined) { return; }
    const summary = conflict.candidates.length > 0 ? conflict.candidates[0] : conflict.incoming;
    this.dismissBookshelfConflict();
    const item: SearchBookItem = {
      bookUrl: summary.bookUrl,
      origin: summary.origin,
      originName: summary.sourceName,
      name: summary.name,
      author: summary.author,
      kind: '',
      coverUrl: summary.displayCover(),
      intro: '',
      lastChapter: summary.latestChapterTitle,
      wordCount: '',
      updateTime: '',
      tocUrl: summary.bookUrl
    };
    this.emitEffect(openBookInfoEffect(item, ''));
  }

  /** 处置冲突（上游 `BookshelfConflictController.resolve` :73-121）。 */
  private resolveBookshelfConflict(existingBookUrl: string,
    options: ChangeSourceMigrationOptions | undefined, coexist: boolean): void {
    const pending = this.pendingShelfBook;
    const host = this.host;
    if (pending === undefined || options === undefined || host === undefined) { return; }
    this.isResolvingBookshelfConflict = true;
    this.publish();
    const mode = coexist ? 'coexist' : 'migrate';
    host.resolveShelfConflict(existingBookUrl, pending.bookUrl, mode, options).then((error: string): void => {
      this.isResolvingBookshelfConflict = false;
      this.bookshelfConflict = undefined;
      this.pendingShelfBook = undefined;
      this.publish();
      this.emitEffect(showMessageEffect(error.length === 0
        ? (coexist ? '已加入书架（与原书共存）' : '已迁移进度') : error));
    }).catch((failure: Error): void => {
      this.isResolvingBookshelfConflict = false;
      this.bookshelfConflict = undefined;
      this.pendingShelfBook = undefined;
      this.publish();
      this.emitEffect(showMessageEffect('处理书架冲突出错\n' + failure.message));
    });
  }
}
