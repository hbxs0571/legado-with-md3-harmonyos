/**
 * 搜索页状态容器（阶段B「补状态容器到103个」）。
 *
 * 对齐上游 `ui/book/search/SearchViewModel.kt`（1105 行）：41 字段状态 + 45 类 Intent +
 * 3 类 Effect，单一 `onIntent` 入口，clone → patch → publish。
 * 沿用 `RemoteBookViewModel.ets` 的本地范式：bindStateSink 绑定即回推（整份替换，因为
 * ArkTS 的 @State 只跟踪一层，就地改字段不会重绘）、bindEffectSink 推一次性效果、
 * dispose 断开两个 sink。
 *
 * ## 与页面的边界
 * - 41 字段 `SearchUiState` 与全部业务方法都归属本容器；页面只保留 ArkUI 组件树、
 *   15 个 @StorageProp 主题字段、Scroller 实例、预览面板与顶栏折叠等纯 UI 态。
 * - 页面用 `@State uiState` 读状态（直接 `this.uiState.xxx`，E-060：struct 内禁止写
 *   读 @State 的自定义 getter，编译器会静默丢弃 → 运行时 undefined）。
 * - 需要 context 的仓储调用一律走 `onIntent(context, ...)` 的参数注入，容器不拿全局 context。
 * - 宿主回调（加入书架/冲突处置/打开书架书/关键词与范围回写）通过 `SearchHost` 注入，
 *   一次性效果（打开详情/打开书源管理/消息）走 effectSink。
 */
import { Context } from '@kit.AbilityKit';
import { Book } from '../model/Book';
import { BookGroup } from '../model/BookGroup';
import { BookSource } from '../model/BookSource';
import { BookSearchControl, SearchBooksUseCase, SearchProgress, SearchOutcome,
  SearchScopeFilter } from '../domain/usecase/SearchBooksUseCase';
import { MergedBook } from '../bookSource/SearchResultMerger';
import { SearchBookItem } from '../bookSource/SourceModels';
import { ChangeSourceMigrationOptions, defaultMigrationOptions } from '../domain/usecase/ChangeSourceSearchUseCase';
import {
  ContentQualityResultUi, ContentQualityStage, ContentQualityUiState, SearchEffect,
  SearchIntent, SearchResultItemUi, SearchShelfHint, SearchUiState, SearchEmptyScopeAction,
  emptyContentQualityUiState, emptySearchUiState, openBookInfoEffect, qualityKeyOf,
  searchEffect, searchIntent, showMessageEffect
} from '../bookSource/SearchContract';
import {
  encodeGroups, encodeSourceScope, encodeSources,
  scopeDisplay, scopeDisplayNames, scopeGroupNames, scopeIsAll, scopeIsSource,
  scopeRemove, scopeSourceUrls
} from '../bookSource/SearchScopeCodec';
import { CheckBookContentQualityUseCase, ContentQualityConfig, ContentQualityProgress } from '../domain/usecase/CheckBookContentQualityUseCase';
import { AppGlyphName } from '../components/AppGlyph';
import { BookShelfState, searchBookToBook } from '../components/booksource/SearchBookItems';
import {
  BookshelfConflict, ConflictBookSummary
} from '../components/booksource/BookshelfConflictSheet';
import { ScopeSourceChoice } from '../components/booksource/ScopeSelectSheet';
import { appContainer } from '../di/AppContainer';
import { Strings } from '../lib/Strings';
import { UiStateStore, UiStateValue } from '../lib/UiStateStore';
import { LocalPreferencesKeys } from '../data/local/LocalPreferencesRepository';
import { isPrivateBook } from '../data/repository/PrivateAccessRepository';

/** 上游 `SearchScreen.kt:160` 的 `rememberSaveable` 界面态命名空间。 */
const SEARCH_UI_NAMESPACE: string = 'search';
/** 上游 `SearchViewModel.kt:52` 的 `EXACT_SEARCH_SINGLE_PAGE_RESULT_THRESHOLD = 3`。 */
const EXACT_SEARCH_SINGLE_PAGE_RESULT_THRESHOLD: number = 3;

/**
 * 一个「按来源分组」的结果段：对齐上游 `SourceGroup(origin, sourceName, items)`。
 * 由页面 `groupedResults()` 消费，故导出。
 */
export interface SourceGroup {
  origin: string;
  sourceName: string;
  items: SearchResultItemUi[];
}

/** 宿主注入：加入书架、冲突处置、打开书架书、关键词/范围回写。 */
export interface SearchHost {
  addToShelf: (item: SearchBookItem) => Promise<ConflictBookSummary[]>;
  resolveShelfConflict: (existingBookUrl: string, incomingBookUrl: string, mode: string,
    options: ChangeSourceMigrationOptions) => Promise<string>;
  openBookshelfBook: (book: Book) => void;
  persistQuery: (query: string) => void;
  persistScope: (scopeRaw: string) => void;
}

/**
 * 搜索结果平铺列表的数据源（`resultsOf()` 走 LazyForEach）。
 * 对齐上游 `SearchScreen.kt:531-587` 的 `LazyColumn + itemsIndexed(key=…)`：整批换数据，
 * 不做逐项 diff —— 搜索结果是整批替换的。与 `BookshelfPage.ets` 同一套写法。
 */
export class SearchResultDataSource implements IDataSource {
  private items: SearchResultItemUi[] = [];
  private listeners: DataChangeListener[] = [];

  totalCount(): number {
    return this.items.length;
  }

  getData(index: number): SearchResultItemUi {
    return this.items[index];
  }

  registerDataChangeListener(listener: DataChangeListener): void {
    if (this.listeners.indexOf(listener) < 0) { this.listeners.push(listener); }
  }

  unregisterDataChangeListener(listener: DataChangeListener): void {
    const position = this.listeners.indexOf(listener);
    if (position >= 0) { this.listeners.splice(position, 1); }
  }

  /** 整批换数据；引用没变就不通知，避免每帧白重建。 */
  setItems(items: SearchResultItemUi[]): void {
    if (this.items === items) { return; }
    this.items = items;
    this.listeners.forEach((listener: DataChangeListener) => listener.onDataReloaded());
  }
}

export class SearchViewModel {
  private state: SearchUiState = emptySearchUiState();
  private stateSink: ((state: SearchUiState) => void) | undefined = undefined;
  private effectSink: ((effect: SearchEffect) => void) | undefined = undefined;
  private disposed: boolean = false;

  /** 页面注入的书架全量与分组（提示区/书架状态/私密过滤都读它们）。 */
  private books: Book[] = [];
  private groups: BookGroup[] = [];

  /** 页面注入的三个 Scroller（滚动保存/恢复/吸顶由容器驱动）。 */
  private flatScroller: Scroller | undefined = undefined;
  private groupedScroller: Scroller | undefined = undefined;
  private expandedScroller: Scroller | undefined = undefined;

  /** LazyForEach 的数据源：稳定引用，由页面 `resultData()` 读取。 */
  readonly resultData: SearchResultDataSource = new SearchResultDataSource();
  /** 结果是否吸顶（上游 `keepResultsPinnedToTop`）：页面滚动时由 `updatePinState` 更新。 */
  pinResults: boolean = true;
  /** 平铺/分组列表首个可见项（页面 `.onScrollIndex` 回填，供滚动保存用）。 */
  flatFirstIndex: number = 0;
  groupedFirstIndex: number = 0;

  /** 书架提示区与书架状态的缓存键（上一次的 books 引用）与缓存值。 */
  private shelfBooksSource: Book[] = [];
  private shelfBooksValue: Book[] = [];
  /** 书架索引：地址集合与「书名|作者 → 地址集合」。 */
  private shelfUrlSource: Book[] = [];
  private shelfUrlSet: Set<string> = new Set<string>();
  private shelfNameAuthorSource: Book[] = [];
  private shelfNameAuthorMap: Map<string, Set<string>> = new Map<string, Set<string>>();

  /** 当前搜索页号（上游 ViewModel 私有字段 `currentSearchPage`）。 */
  private currentSearchPage: number = 1;
  /** 本页开始前的已合并结果数（上游 `resultCountBeforeCurrentPage`）。 */
  private resultCountBeforePage: number = 0;
  /** 加载代次：换关键词/换范围时自增，回来对不上就丢弃（上游 `searchJob?.cancel()`）。 */
  private generation: number = 0;
  /** 手动停止标记：`shouldCancel` 读它。 */
  private stopFlag: boolean = false;
  /**
   * 引擎暂停开关（上游 `searchControl`）。与 `stopFlag` 是两件事：
   * `stopFlag` 终止本轮搜索，`control` 挂起派发、恢复后从断点继续。
   */
  private searchControl: BookSearchControl = new BookSearchControl();
  /** 离开页面时是否正在搜（上游 `wasSearching`）：回前台据此决定要不要续跑。 */
  private wasSearching: boolean = false;
  /** 输入框文本（`SearchBar` 自持，这里留一份用于提交归一化与界面态持久化）。 */
  private queryInput: string = '';

  /** 提示区缓存：`books`/关键词变化才重算，避免每帧过滤全书架。 */
  private hintCacheKey: string = '';
  private hintCache: SearchShelfHint[] = [];

  constructor() {
  }

  // ───────────────────────── 绑定 / 生命周期 ─────────────────────────

  /** 宿主书架/分组变化时同步进来（`@Prop` 单向，页面需显式转发）。 */
  attachBooks(books: Book[]): void {
    this.books = books.slice(0);
  }

  attachGroups(groups: BookGroup[]): void {
    this.groups = groups.slice(0);
  }

  bindScrollers(flat: Scroller, grouped: Scroller, expanded: Scroller): void {
    this.flatScroller = flat;
    this.groupedScroller = grouped;
    this.expandedScroller = expanded;
  }

  /** 绑定状态出口；绑定即回推当前值。 */
  bindStateSink(sink: (state: SearchUiState) => void): void {
    this.stateSink = sink;
    sink(this.state);
  }

  bindEffectSink(sink: (effect: SearchEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): SearchUiState {
    return this.state;
  }

  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.effectSink = undefined;
    this.flatScroller = undefined;
    this.groupedScroller = undefined;
    this.expandedScroller = undefined;
  }

  /**
   * 恢复两条 `rememberSaveable` 界面态（上游 `SearchScreen.kt:160/162`）：
   * 带关键词进来时以 `initialQuery` 为准，否则回落到上次存的输入。
   * 读完后回填 `state.query` / `showSuggestions`，否则输入框仍空。
   */
  restoreUiState(context: Context, initialQuery: string): void {
    UiStateStore.open(context);
    this.queryInput = initialQuery.trim().length > 0
      ? initialQuery
      : UiStateStore.getString(SEARCH_UI_NAMESPACE, 'queryInput', '');
    this.pinResults = UiStateStore.getBoolean(SEARCH_UI_NAMESPACE, 'keepResultsPinnedToTop', true);
    this.patch((next: SearchUiState) => {
      next.query = this.queryInput;
      next.showSuggestions = this.queryInput.trim().length === 0;
    });
  }

  /** 与 `restoreUiState` 成对：离开页面写回两条界面态。 */
  saveUiState(context: Context): void {
    const values = new Map<string, UiStateValue>();
    values.set('queryInput', this.queryInput);
    values.set('keepResultsPinnedToTop', this.pinResults);
    void UiStateStore.commit(context, SEARCH_UI_NAMESPACE, values);
  }

  // ───────────────────────── 状态工具 ─────────────────────────

  /** 41 字段整体拷贝；上游每个 Intent 都走 `_state.update { it.copy(...) }`。 */
  private cloneState(): SearchUiState {
    const src = this.state;
    const next = emptySearchUiState();
    next.query = src.query;
    next.committedQuery = src.committedQuery;
    next.results = src.results;
    next.history = src.history;
    next.bookshelfHints = src.bookshelfHints;
    next.enabledGroups = src.enabledGroups;
    next.enabledSources = src.enabledSources;
    next.scopeDisplay = src.scopeDisplay;
    next.scopeDisplayNames = src.scopeDisplayNames;
    next.selectedScopeSourceUrls = src.selectedScopeSourceUrls;
    next.isAllScope = src.isAllScope;
    next.isSourceScope = src.isSourceScope;
    next.exactMatch = src.exactMatch;
    next.isSearching = src.isSearching;
    next.isManualStop = src.isManualStop;
    next.hasMore = src.hasMore;
    next.processedSources = src.processedSources;
    next.totalSources = src.totalSources;
    next.selectedSourceTypes = src.selectedSourceTypes;
    next.showScopeSheet = src.showScopeSheet;
    next.showSettingsSheet = src.showSettingsSheet;
    next.showClearHistoryDialog = src.showClearHistoryDialog;
    next.showSuggestions = src.showSuggestions;
    next.emptyScopeAction = src.emptyScopeAction;
    next.savedScrollIndex = src.savedScrollIndex;
    next.savedScrollOffset = src.savedScrollOffset;
    next.expandedSourceUrl = src.expandedSourceUrl;
    next.expandedSourceName = src.expandedSourceName;
    next.expandedSourceBooks = src.expandedSourceBooks;
    next.expandedSourceLoading = src.expandedSourceLoading;
    next.expandedSourceEnd = src.expandedSourceEnd;
    next.expandedSourceError = src.expandedSourceError;
    next.expandedSourcePage = src.expandedSourcePage;
    next.showExpandedSource = src.showExpandedSource;
    next.layoutMode = src.layoutMode;
    next.expandedSourceSavedScrollIndex = src.expandedSourceSavedScrollIndex;
    next.expandedSourceSavedScrollOffset = src.expandedSourceSavedScrollOffset;
    next.contentQuality = src.contentQuality;
    next.bookshelfConflict = src.bookshelfConflict;
    next.isResolvingBookshelfConflict = src.isResolvingBookshelfConflict;
    return next;
  }

  /** 统一改状态入口：拷一份 → 交给回调改 → 整体替换（触发 ArkUI 重渲染）。 */
  private patch(updater: (next: SearchUiState) => void): void {
    const next = this.cloneState();
    updater(next);
    this.state = next;
    this.resultData.setItems(next.results);
    // 对齐 RemoteBookViewModel 的 clone → patch → publish：每次状态变更都整份回推，
    // ArkTS 的 @State 只跟踪一层，就地改字段不会重绘。
    this.publish();
  }

  private publish(): void {
    if (this.disposed) {
      return;
    }
    const sink = this.stateSink;
    if (sink !== undefined) {
      sink(this.state);
    }
  }

  /** 三类 Effect 的统一出口；构造交给页面，容器只推一次性效果。 */
  private emitEffect(effect: SearchEffect): void {
    if (this.disposed) {
      return;
    }
    const sink = this.effectSink;
    if (sink !== undefined) {
      sink(effect);
    }
  }

  // ───────────────────────── 派生值 ─────────────────────────

  resultsOf(): SearchResultItemUi[] { return this.state.results; }
  layoutModeOf(): number { return this.state.layoutMode; }
  isSourceGroupedMode(): boolean { return this.state.layoutMode === 1; }
  showSuggestionsOf(): boolean { return this.state.showSuggestions; }
  isSearchingOf(): boolean { return this.state.isSearching; }
  hasMoreOf(): boolean { return this.state.hasMore; }
  committedQueryOf(): string { return this.state.committedQuery; }
  processedSourcesOf(): number { return this.state.processedSources; }
  totalSourcesOf(): number { return this.state.totalSources; }

  /** 上游 `:308-310`：计数卡在「已提交或正在搜」时出现；进度卡在「有源总数」时出现。 */
  showResultCountCard(): boolean {
    return this.state.committedQuery.length > 0 || this.state.isSearching;
  }
  showSourceProgressCard(): boolean { return this.state.totalSources > 0; }
  resultCountText(): string { return `结果 ${this.state.results.length}`; }
  sourceProgressText(): string {
    return ` · 进度 ${this.state.processedSources}/${this.state.totalSources}`;
  }

  /** 上游 `:392 showFab = isSearching || (committedQuery.isNotBlank() && hasMore)`。 */
  showFab(): boolean {
    return this.state.isSearching || (this.state.committedQuery.length > 0 && this.state.hasMore);
  }
  fabIconOf(): AppGlyphName { return this.state.isSearching ? 'stop' : 'playArrow'; }
  fabTooltipOf(): string { return this.state.isSearching ? '停止' : Strings.get('start'); }
  fabLabelOf(): string {
    return this.state.isSearching ? '停止搜索' : Strings.get('load_more');
  }

  /** 上游 `SearchScreen.kt:203-212`：允许触底加载的四个条件。 */
  readyToLoad(): boolean {
    return !this.state.isSearching && this.state.hasMore &&
      !this.state.isManualStop && !this.state.showSuggestions;
  }
  /** 上游 `:170-183` 的 `shouldLoadMore`。 */
  shouldLoadMore(lastVisible: number, total: number): boolean {
    return total > 0 && lastVisible >= total - 3;
  }

  isAllScopeOf(): boolean { return this.state.isAllScope; }
  scopeDisplayOf(): string { return this.state.scopeDisplay; }
  selectedScopeSourceUrlsOf(): string[] { return this.state.selectedScopeSourceUrls; }
  scopeDisplayNamesOf(): string[] { return this.state.scopeDisplayNames; }
  isSourceScopeOf(): boolean { return this.state.isSourceScope; }
  contentQualityOf(): ContentQualityUiState { return this.state.contentQuality; }

  /** 内容质量检测阶段：-1 表示未开始（`ContentQualityStage` 是枚举，用 -1 当哨兵）。 */
  contentQualityStageOf(): number {
    const quality = this.state.contentQuality;
    if (!quality.isRunning && quality.results.size === 0 && quality.processedBooks === 0) {
      return -1;
    }
    return quality.stage as number;
  }
  excludedCountOf(): number {
    let count = 0;
    this.state.contentQuality.results.forEach((value: ContentQualityResultUi) => {
      if (value.excluded) { count += 1; }
    });
    return count;
  }
  isQualityMasked(book: SearchBookItem): boolean {
    const hit = this.state.contentQuality.results.get(qualityKeyOf(book));
    return hit !== undefined && hit.excluded;
  }

  // ───────────────────────── 书架提示区与私密过滤 ─────────────────────────

  /** 私密分组 id 集合（上游 `rememberPrivateLockedBookUrls` 的入参来源）。 */
  privateGroupIds(): number[] {
    const ids: number[] = [];
    for (const group of this.groups) {
      if (group.isPrivate) { ids.push(group.groupId); }
    }
    return ids;
  }

  /** 私密书在提示区必须过滤掉，否则会把书名/作者泄漏给未解锁用户（上游 A-6/E-7）。 */
  isHintLocked(book: Book): boolean {
    return isPrivateBook(book, this.privateGroupIds());
  }

  /**
   * 书架提示：按当前关键词过滤可持久化的书，去掉私密书。
   * 对齐上游 `observeQueryBookshelfHints()` + `SearchRepository.searchBookshelf()`：
   * 关键词为空时提示区必须是空表，默认态只显示「搜索历史」。
   */
  refreshHints(): void {
    const keyword = this.state.query.trim();
    const shelf = keyword.length === 0
      ? []
      : this.books.filter((book: Book) => appContainer().book.isPersistableBook(book));
    let key = `${keyword}|${shelf.length}|${this.privateGroupIds().length}`;
    for (const book of shelf) {
      key += `|${book.id}:${book.title}:${book.author}`;
    }
    if (key === this.hintCacheKey) { return; }
    this.hintCacheKey = key;
    const hints: SearchShelfHint[] = [];
    for (const book of shelf) {
      if (this.isHintLocked(book)) { continue; }
      if (!SearchViewModel.hintMatches(book, keyword)) { continue; }
      hints.push({ bookUrl: book.contentPath ?? book.id, name: book.title, author: book.author });
    }
    this.hintCache = hints;
    this.patch((next: SearchUiState) => { next.bookshelfHints = hints; });
  }

  /** 上游 `flowBookShelfSearch`：书名或作者包含关键词（忽略大小写）。 */
  private static hintMatches(book: Book, keyword: string): boolean {
    const needle = keyword.toLowerCase();
    return book.title.toLowerCase().indexOf(needle) >= 0
      || book.author.toLowerCase().indexOf(needle) >= 0;
  }

  /** 可持久化书架书列表的缓存（用 `books` 引用当缓存键，父页面换整份数组时重建）。 */
  private shelfBooksCache(): Book[] {
    if (this.shelfBooksSource !== this.books) {
      this.shelfBooksSource = this.books;
      this.shelfBooksValue = this.books.filter((book: Book) => appContainer().book.isPersistableBook(book));
    }
    return this.shelfBooksValue;
  }

  /** `shelfUrlIndex()`：地址集合，查询 O(1)。 */
  private shelfUrlIndex(): Set<string> {
    const shelf = this.shelfBooksCache();
    if (this.shelfUrlSource !== shelf) {
      this.shelfUrlSource = shelf;
      const byUrl: Set<string> = new Set<string>();
      for (const book of shelf) {
        const url = book.contentPath ?? '';
        if (url.length > 0) { byUrl.add(url); }
      }
      this.shelfUrlSet = byUrl;
    }
    return this.shelfUrlSet;
  }

  /** `书名|作者` 索引：值是该书名作者对在书架里对应的地址集合。 */
  private shelfNameAuthorIndex(): Map<string, Set<string>> {
    const shelf = this.shelfBooksCache();
    if (this.shelfNameAuthorSource !== shelf) {
      this.shelfNameAuthorSource = shelf;
      const byNameAuthor: Map<string, Set<string>> = new Map<string, Set<string>>();
      for (const book of shelf) {
        const key = `${book.title}\u0001${book.author}`;
        const urls = byNameAuthor.get(key);
        const url = book.contentPath ?? '';
        if (urls === undefined) {
          byNameAuthor.set(key, new Set<string>([url]));
        } else {
          urls.add(url);
        }
      }
      this.shelfNameAuthorMap = byNameAuthor;
    }
    return this.shelfNameAuthorMap;
  }

  /** 书架状态（对齐上游 `ResolveBookShelfStateUseCase.execute`）。 */
  shelfStateOf(item: SearchBookItem): BookShelfState {
    const url = item.bookUrl;
    if (url.length > 0 && this.shelfUrlIndex().has(url)) { return BookShelfState.IN_SHELF; }
    const urls = this.shelfNameAuthorIndex().get(`${item.name}\u0001${item.author}`);
    if (urls === undefined) { return BookShelfState.NOT_IN_SHELF; }
    if (urls.has(url)) { return BookShelfState.IN_SHELF; }
    return BookShelfState.SAME_NAME_AUTHOR;
  }

  /** 把合并结果包成 `SearchResultItemUi`（上游 `mergeSearchResults`）。 */
  private wrapResults(merged: MergedBook[]): SearchResultItemUi[] {
    const list: SearchResultItemUi[] = [];
    for (const item of merged) {
      list.push({ book: item.book, shelfState: this.shelfStateOf(item.book), originCount: item.originCount });
    }
    return list;
  }

  // ───────────────────────── 历史 ─────────────────────────

  async loadHistory(context: Context): Promise<void> {
    try {
      const history = await appContainer().searchKeyword.loadAll(context);
      this.patch((next: SearchUiState) => { next.history = history; });
    } catch (error) {
      console.error(`搜索历史读取失败：${error instanceof Error ? error.message : String(error)}`);
      this.patch((next: SearchUiState) => { next.history = []; });
    }
  }

  private async rememberKeyword(context: Context, keyword: string): Promise<void> {
    try {
      await appContainer().searchKeyword.saveKeyword(context, keyword);
      await this.loadHistory(context);
    } catch (error) {
      console.error(`搜索历史写入失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  private async deleteHistory(context: Context, keyword: string): Promise<void> {
    try {
      await appContainer().searchKeyword.deleteKeyword(context, keyword);
      await this.loadHistory(context);
    } catch (error) {
      console.error(`搜索历史删除失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  private async clearHistory(context: Context): Promise<void> {
    try {
      await appContainer().searchKeyword.clearAll(context);
      await this.loadHistory(context);
    } catch (error) {
      console.error(`搜索历史清空失败：${error instanceof Error ? error.message : String(error)}`);
    }
    this.patch((next: SearchUiState) => { next.showClearHistoryDialog = false; });
  }

  // ───────────────────────── 范围编解码 ─────────────────────────

  /** 启用书源（排序按 `customOrder`，对齐上游 `getBookSourceParts()`）。 */
  enabledSources(): BookSource[] {
    const allSources = appContainer().bookSource.getAll();
    const enabled: BookSource[] = [];
    for (const source of allSources) {
      if (source.enabled) { enabled.push(source); }
    }
    enabled.sort((left: BookSource, right: BookSource) => left.customOrder - right.customOrder);
    return enabled;
  }

  /** 把 scope 原始串落到状态：组集合 / 源集合 / 全部 / 单源标志。 */
  applyScope(scopeRaw: string): void {
    const groupNames = scopeGroupNames(scopeRaw);
    const sourceUrls = scopeSourceUrls(scopeRaw);
    const enabled = this.enabledSources();
    this.patch((next: SearchUiState) => {
      next.enabledSources = enabled;
      next.enabledGroups = groupNames;
      next.selectedScopeSourceUrls = sourceUrls;
      next.scopeDisplay = scopeDisplay(scopeRaw, Strings.get('all_source'));
      next.scopeDisplayNames = scopeDisplayNames(scopeRaw);
      next.isAllScope = scopeIsAll(scopeRaw);
      next.isSourceScope = scopeIsSource(scopeRaw);
    });
  }

  /** 恢复持久化的布局模式 / 范围 / 精准开关（上游 `SearchViewModel.kt:442-490`）。 */
  private restorePreferences(context: Context, initialScope: string): void {
    try {
      const mode = appContainer().localPreferences.getInt(LocalPreferencesKeys.SEARCH_LAYOUT_MODE, 0);
      const persistedScope = appContainer().localPreferences.getString(LocalPreferencesKeys.SEARCH_SCOPE, '');
      const exact = appContainer().localPreferences.getBoolean(LocalPreferencesKeys.MATCH_MODE, false);
      this.applyLayoutMode(mode);
      // 非空 `initialScope` 覆盖持久化范围且不落盘（本次会话临时范围）。
      const temporary = initialScope.trim();
      this.applyScope(temporary.length > 0 ? temporary : persistedScope);
      this.patch((next: SearchUiState) => { next.exactMatch = exact; });
    } catch (error) {
      console.error(`搜索偏好读取失败：${error instanceof Error ? error.message : String(error)}`);
    }
    void this.persistLayoutMode(context, this.state.layoutMode);
  }

  /** 应用一次范围选择（上游 `ApplyScopeSelection`）。 */
  applyScopeSelection(context: Context, groupNames: string[], sources: ScopeSourceChoice[],
    isSourceScope: boolean): void {
    let raw = '';
    if (sources.length > 0) {
      raw = encodeSources(sources);
    } else if (groupNames.length > 0) {
      raw = encodeGroups(groupNames);
    }
    this.hostScopePersist(raw);
    void this.persistScope(context, raw);
    this.applyScope(raw);
    this.patch((next: SearchUiState) => { next.showScopeSheet = false; });
    // 上游 `restartCommittedSearchIfNeeded`：范围变了且已有关键词，就重搜。
    if (this.state.committedQuery.length > 0) {
      this.startSearch(context, this.state.committedQuery, 1);
    }
  }

  private hostScopePersist: (scopeRaw: string) => void = (_scopeRaw: string) => {};
  private hostQueryPersist: (query: string) => void = (_query: string) => {};
  private hostOpenBookshelfBook: (book: Book) => void = (_book: Book) => {};
  private hostAddToShelf: (item: SearchBookItem) => Promise<ConflictBookSummary[]> =
    async (_item: SearchBookItem) => [];
  private hostResolveConflict: (existingBookUrl: string, incomingBookUrl: string, mode: string,
    options: ChangeSourceMigrationOptions) => Promise<string> =
    async (_existing: string, _incoming: string, _mode: string,
      _options: ChangeSourceMigrationOptions) => '';

  /** 绑定宿主回调；页面建容器时注入一次。 */
  bindHost(host: SearchHost): void {
    this.hostAddToShelf = host.addToShelf;
    this.hostResolveConflict = host.resolveShelfConflict;
    this.hostOpenBookshelfBook = host.openBookshelfBook;
    this.hostQueryPersist = host.persistQuery;
    this.hostScopePersist = host.persistScope;
  }

  private async persistScope(context: Context, scopeRaw: string): Promise<void> {
    try {
      await appContainer().localPreferences.putString(context, LocalPreferencesKeys.SEARCH_SCOPE, scopeRaw);
    } catch (error) {
      console.error(`搜索范围保存失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  applyLayoutMode(mode: number): void {
    const normalized = mode === 1 ? 1 : 0;
    this.patch((next: SearchUiState) => { next.layoutMode = normalized; });
  }

  private async persistLayoutMode(context: Context, mode: number): Promise<void> {
    try {
      await appContainer().localPreferences.putInt(context, LocalPreferencesKeys.SEARCH_LAYOUT_MODE, mode);
    } catch (error) {
      console.error(`搜索布局保存失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  private async persistMatchMode(context: Context, exact: boolean): Promise<void> {
    try {
      await appContainer().localPreferences.putBoolean(context, LocalPreferencesKeys.MATCH_MODE, exact);
    } catch (error) {
      console.error(`精准搜索开关保存失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  // ───────────────────────── 搜索主流程 ─────────────────────────

  /**
   * 提交搜索（上游 `submitSearch()`）：归一化 → 关建议区 → 重置结果 → 从第 1 页开始。
   * 空关键词直接忽略。**注意**：只有 SubmitSearch 会启动搜索，updateQuery 永不启动。
   */
  submitSearch(context: Context, rawQuery: string): void {
    const normalized = rawQuery.trim();
    if (normalized.length === 0) { return; }
    this.queryInput = normalized;
    this.updateQuery(normalized, false);
    this.hostQueryPersist(normalized);
    void this.rememberKeyword(context, normalized);
    this.stopFlag = false;
    this.generation += 1;
    this.currentSearchPage = 1;
    this.pinResults = true;
    this.patch((next: SearchUiState) => {
      next.committedQuery = normalized;
      next.results = [];
      next.isSearching = false;
      next.isManualStop = false;
      next.hasMore = true;
      next.processedSources = 0;
      next.totalSources = 0;
      next.showSuggestions = false;
      next.emptyScopeAction = undefined;
      next.contentQuality = emptyContentQualityUiState();
      next.expandedSourceUrl = '';
      next.expandedSourceName = '';
      next.expandedSourceBooks = [];
      next.expandedSourcePage = 1;
      next.showExpandedSource = false;
    });
    this.startSearch(context, normalized, 1);
  }

  /** 执行一页搜索。第 1 页替换结果，后续页追加（mergeSearchResults）。 */
  async startSearch(context: Context, keyword: string, page: number): Promise<void> {
    const generation = this.generation;
    this.resultCountBeforePage = this.state.results.length;
    this.patch((next: SearchUiState) => {
      next.isSearching = true;
      next.isManualStop = false;
    });
    try {
      await appContainer().bookSource.load(context);
    } catch (error) {
      if (generation !== this.generation) { return; }
      this.patch((next: SearchUiState) => { next.isSearching = false; });
      this.emitEffect(showMessageEffect('书源载入失败'));
      return;
    }
    const scope: SearchScopeFilter = {
      groups: this.state.enabledGroups,
      sourceUrls: this.state.selectedScopeSourceUrls,
      types: this.state.selectedSourceTypes
    };
    if (!SearchBooksUseCase.hasSearchableSource(scope)) {
      if (generation !== this.generation) { return; }
      this.patch((next: SearchUiState) => { next.isSearching = false; next.hasMore = false; });
      this.emitEffect(showMessageEffect('没有可搜索的在线书源，请先到书源管理导入并启用'));
      return;
    }
    const outcome: SearchOutcome = await SearchBooksUseCase.search(
      keyword, page, this.state.exactMatch, scope,
      (progress: SearchProgress) => {
        if (generation !== this.generation) { return; }
        // 边搜边出：每完成一个源就把当前合并快照刷进结果。
        const liveResults = this.wrapResults(progress.books);
        this.patch((next: SearchUiState) => {
          next.results = liveResults;
          next.processedSources = progress.finished;
          next.totalSources = progress.total;
        });
        if (this.pinResults && liveResults.length > 0) {
          this.scrollResultsToTop();
        }
      },
      () => this.stopFlag,
      this.searchControl
    );
    if (generation !== this.generation) { return; }
    // 每页结果落 searchBooks 表。
    const pageBooks: SearchBookItem[] = [];
    for (const item of outcome.books) { pageBooks.push(item.book); }
    try {
      await appContainer().searchBook.save(context, pageBooks);
    } catch (error) {
      console.error(`搜索结果落库失败：${error instanceof Error ? error.message : String(error)}`);
    }
    const results = this.wrapResults(outcome.books);
    const hasNewPageResults = results.length > this.resultCountBeforePage;
    const exactShouldStop = this.state.exactMatch &&
      results.length < EXACT_SEARCH_SINGLE_PAGE_RESULT_THRESHOLD && page === 1;
    const more = outcome.supportsNextPage && hasNewPageResults &&
      !outcome.resultLimitReached && !exactShouldStop;
    this.patch((next: SearchUiState) => {
      next.results = results;
      next.isSearching = false;
      next.processedSources = outcome.sourceFinished;
      next.totalSources = outcome.sourceTotal;
      // 手动停止时不动 hasMore：上游 stopSearch 是 cancel()，Finished 不发，hasMore 保持取消前值。
      // 若这里覆盖成 false，FAB（显示条件依赖 hasMore）会消失，用户再也点不到「开始」。
      if (!outcome.cancelled) {
        next.hasMore = more;
      }
      next.isManualStop = outcome.cancelled;
      if (results.length === 0 && !outcome.cancelled && !next.isAllScope) {
        next.emptyScopeAction = {
          scopeDisplay: next.scopeDisplay, wasExactMatch: next.exactMatch
        } as SearchEmptyScopeAction;
      }
    });
  }

  /** 加载下一页（上游 `loadMore`）。 */
  loadMore(context: Context): void {
    if (this.state.committedQuery.length === 0) { return; }
    if (this.state.isSearching) { return; }
    if (!this.state.hasMore) { return; }
    this.currentSearchPage += 1;
    this.startSearch(context, this.state.committedQuery, this.currentSearchPage);
  }

  /** 停止搜索：只改 isManualStop/isSearching，绝不动 hasMore（否则 FAB 消失）。 */
  stopSearch(): void {
    this.stopFlag = true;
    this.patch((next: SearchUiState) => {
      next.isManualStop = true;
      next.isSearching = false;
    });
  }

  clearResults(): void {
    this.patch((next: SearchUiState) => {
      next.results = [];
      next.committedQuery = '';
      next.hasMore = true;
      next.isManualStop = false;
      next.processedSources = 0;
      next.totalSources = 0;
      next.emptyScopeAction = undefined;
    });
  }

  /**
   * 吸顶状态机（上游 `SearchScreen.kt:271-281`）：
   * 滚回顶部恢复吸顶，其余滚动取消吸顶。取消后结果陆续到达也不再拽回顶部。
   */
  updatePinState(firstIndex: number, offset: number, scrolling: boolean): void {
    if (firstIndex === 0 && offset === 0) {
      this.pinResults = true;
    } else if (scrolling) {
      this.pinResults = false;
    }
  }

  /** 滚回顶部（上游 `listState.scrollToItem(0)` 瞬时定位、无动画）。 */
  private scrollResultsToTop(): void {
    if (this.isSourceGroupedMode()) {
      this.groupedScroller?.scrollToIndex(0, false);
    } else {
      this.flatScroller?.scrollToIndex(0, false);
    }
  }

  /**
   * 读滚动偏移。`Scroller.currentOffset()` 在未绑定组件时返回 undefined（scroll.d.ts NOTE），
   * `aboutToDisappear` 阶段 List 已销毁、Scroller 已解绑，直接取 `.yOffset` 会抛
   * `TypeError: Cannot read property yOffset of undefined` 把页面带崩。必须兜住。
   */
  currentScrollOffset(scroller: Scroller | undefined): number {
    if (scroller === undefined) { return 0; }
    const offset: OffsetResult | undefined = scroller.currentOffset();
    if (offset === undefined || offset === null) { return 0; }
    return offset.yOffset;
  }

  /** 滚动位置保存（上游 `SaveScrollState`）。 */
  saveScrollState(): void {
    const offset = this.isSourceGroupedMode()
      ? this.currentScrollOffset(this.groupedScroller)
      : this.currentScrollOffset(this.flatScroller);
    if (offset <= 0) { return; }
    const index = this.isSourceGroupedMode() ? this.groupedFirstIndex : this.flatFirstIndex;
    this.patch((next: SearchUiState) => {
      next.savedScrollIndex = index;
      next.savedScrollOffset = Math.round(offset);
    });
  }

  /** 进页恢复滚动（上游 `:252-259`）。 */
  restoreScrollState(): void {
    const index = this.state.savedScrollIndex;
    const offset = this.state.savedScrollOffset;
    if (index <= 0 && offset <= 0) { return; }
    if (this.isSourceGroupedMode()) {
      this.groupedScroller?.scrollToIndex(index, false, ScrollAlign.START);
    } else {
      this.flatScroller?.scrollToIndex(index, false, ScrollAlign.START);
    }
    this.patch((next: SearchUiState) => {
      next.savedScrollIndex = 0;
      next.savedScrollOffset = 0;
    });
  }

  // ───────────────────────── 输入 / 打开 ─────────────────────────

  /**
   * 输入变化：只改 `query` 与 `showSuggestions`（上游 `SearchViewModel.kt:559-577`）。
   * 这里**绝不启动搜索** —— 搜索只由 SubmitSearch 触发（上游 debounce 发的是 UpdateQuery）。
   */
  updateQuery(query: string, showSuggestions: boolean = true): void {
    this.queryInput = query;
    this.patch((next: SearchUiState) => {
      next.query = query;
      next.showSuggestions = showSuggestions;
    });
    this.refreshHints();
    if (query.trim().length === 0) {
      this.clearResults();
    }
  }

  useHistoryKeyword(context: Context, keyword: string): void {
    this.queryInput = keyword;
    this.patch((next: SearchUiState) => { next.query = keyword; });
    this.submitSearch(context, keyword);
  }

  openSearchBook(book: SearchBookItem | undefined, sharedCoverKey: string): void {
    if (book === undefined) { return; }
    // openBookInfoEffect 工厂对齐上游 SearchContract.kt:161-168：不带 tocUrl。
    this.emitEffect(openBookInfoEffect(book, sharedCoverKey));
  }

  openBookshelfBook(book: Book | undefined): void {
    if (book === undefined) { return; }
    this.hostOpenBookshelfBook(book);
  }

  // ───────────────────────── 加入书架与冲突 ─────────────────────────

  async requestAddToShelf(book: SearchBookItem | undefined): Promise<void> {
    if (book === undefined) { return; }
    try {
      const copies = await this.hostAddToShelf(book);
      if (copies.length > 0) {
        const conflict: BookshelfConflict = new BookshelfConflict();
        conflict.incoming = this.summaryOf(book);
        conflict.candidates = copies;
        this.patch((next: SearchUiState) => { next.bookshelfConflict = conflict; });
        return;
      }
      this.emitEffect(showMessageEffect(Strings.get('book_added_to_shelf')));
    } catch (error) {
      this.emitEffect(showMessageEffect(`加入书架失败：${
        error instanceof Error ? error.message : String(error)}`));
    }
  }

  summaryOf(book: SearchBookItem): ConflictBookSummary {
    const summary: ConflictBookSummary = new ConflictBookSummary();
    summary.bookUrl = book.bookUrl;
    summary.name = book.name;
    summary.author = book.author;
    summary.coverUrl = book.coverUrl;
    summary.origin = book.origin;
    summary.sourceName = book.originName;
    return summary;
  }

  openBookshelfConflictBook(): void {
    const conflict = this.state.bookshelfConflict;
    if (conflict === undefined) { return; }
    this.patch((next: SearchUiState) => { next.bookshelfConflict = undefined; });
    const incoming = conflict.incoming;
    if (incoming !== undefined) {
      const item: SearchBookItem = {
        bookUrl: incoming.bookUrl, origin: incoming.origin, originName: incoming.sourceName,
        name: incoming.name, author: incoming.author, kind: '',
        coverUrl: incoming.coverUrl ?? '', intro: '', lastChapter: '', wordCount: '',
        // 上游 OpenBookInfo 不带 tocUrl，留空让详情页补（BookInfoViewModel.kt:1253）。
        updateTime: '', tocUrl: ''
      };
      this.emitEffect(openBookInfoEffect(item, ''));
    }
  }

  async resolveBookshelfConflict(existingBookUrl: string, options: ChangeSourceMigrationOptions,
    coexist: boolean): Promise<void> {
    const conflict = this.state.bookshelfConflict;
    if (conflict === undefined) { return; }
    this.patch((next: SearchUiState) => { next.isResolvingBookshelfConflict = true; });
    try {
      const failure = await this.hostResolveConflict(
        existingBookUrl, conflict.incoming.bookUrl, coexist ? 'coexist' : 'migrate', options);
      if (failure.length > 0) {
        this.emitEffect(showMessageEffect(failure));
      } else {
        this.emitEffect(showMessageEffect(coexist ? '已加入书架（与原书共存）' : '已迁移进度'));
      }
      this.patch((next: SearchUiState) => {
        next.bookshelfConflict = undefined;
        next.isResolvingBookshelfConflict = false;
      });
    } catch (error) {
      this.patch((next: SearchUiState) => { next.isResolvingBookshelfConflict = false; });
      this.emitEffect(showMessageEffect(`处理书架冲突出错\n${
        error instanceof Error ? error.message : String(error)}`));
    }
  }

  // ───────────────────────── 内容质量检测 ─────────────────────────

  private patchContentQuality(updater: (quality: ContentQualityUiState) => void): void {
    const current = this.state.contentQuality;
    const nextQuality = emptyContentQualityUiState();
    nextQuality.showSheet = current.showSheet;
    nextQuality.chapterSpec = current.chapterSpec;
    nextQuality.keywords = current.keywords;
    nextQuality.skipHeadChars = current.skipHeadChars;
    nextQuality.isRunning = current.isRunning;
    nextQuality.stage = current.stage;
    nextQuality.processedBooks = current.processedBooks;
    nextQuality.totalBooks = current.totalBooks;
    nextQuality.currentBookName = current.currentBookName;
    nextQuality.results = current.results;
    updater(nextQuality);
    this.patch((next: SearchUiState) => { next.contentQuality = nextQuality; });
  }

  openContentQuality(): void {
    this.patchContentQuality((quality: ContentQualityUiState) => { quality.showSheet = true; });
    this.patch((next: SearchUiState) => { next.showSettingsSheet = false; });
  }

  closeContentQuality(): void {
    this.patchContentQuality((quality: ContentQualityUiState) => { quality.showSheet = false; });
  }

  /** 页面 bindSheet onDisappear：原页面在这里关掉三个面板并重置整个内容质量态。 */
  closeAllSheets(): void {
    this.patch((next: SearchUiState) => {
      next.showScopeSheet = false;
      next.showSettingsSheet = false;
      next.showExpandedSource = false;
      next.contentQuality = emptyContentQualityUiState();
    });
  }

  /** 上游 `startContentQuality` :761-818：关键词按分隔符拆开去重，跳过字数兜底 300。 */
  async startContentQuality(): Promise<void> {
    const quality = this.state.contentQuality;
    const keywords: string[] = [];
    for (const raw of quality.keywords.split(/[,，;；\s]+/)) {
      const word = raw.trim();
      if (word.length > 0 && !keywords.includes(word)) { keywords.push(word); }
    }
    if (keywords.length === 0) { keywords.push('主角'); }
    const skip = Number.parseInt(quality.skipHeadChars, 10);
    const config: ContentQualityConfig = {
      chapterSpec: quality.chapterSpec,
      keywords: keywords,
      skipHeadChars: Number.isNaN(skip) ? 300 : Math.max(skip, 0)
    };
    const books: SearchBookItem[] = [];
    for (const item of this.state.results) { books.push(item.book); }
    this.patchContentQuality((state: ContentQualityUiState) => {
      state.isRunning = true;
      state.stage = ContentQualityStage.ChapterCount;
      state.processedBooks = 0;
      state.totalBooks = books.length;
      state.currentBookName = '';
      state.results = new Map<string, ContentQualityResultUi>();
    });
    const collected = new Map<string, ContentQualityResultUi>();
    await CheckBookContentQualityUseCase.execute(books, config, (progress: ContentQualityProgress) => {
      this.patchContentQuality((state: ContentQualityUiState) => {
        state.stage = progress.stage;
        state.processedBooks = progress.processedBooks;
        state.totalBooks = progress.totalBooks;
        state.currentBookName = progress.currentBookName;
        state.results = new Map<string, ContentQualityResultUi>(collected);
      });
    }, () => this.stopFlag, (result: ContentQualityResultUi, key: string) => {
      collected.set(key, result);
    });
    this.patchContentQuality((state: ContentQualityUiState) => {
      state.isRunning = false;
      state.stage = ContentQualityStage.Completed;
      state.results = new Map<string, ContentQualityResultUi>(collected);
    });
  }

  // ───────────────────────── 搜索类型与范围 ─────────────────────────

  toggleSourceType(type: number): void {
    const selected = this.state.selectedSourceTypes.slice();
    const index = selected.indexOf(type);
    if (index >= 0) {
      selected.splice(index, 1);
    } else {
      selected.push(type);
    }
    this.patch((next: SearchUiState) => { next.selectedSourceTypes = selected; });
  }

  clearAllSourceTypes(): void {
    this.patch((next: SearchUiState) => { next.selectedSourceTypes = []; });
  }

  choicesOf(sources: BookSource[]): ScopeSourceChoice[] {
    const choices: ScopeSourceChoice[] = [];
    for (const source of sources) {
      choices.push({ name: source.bookSourceName, url: source.bookSourceUrl });
    }
    return choices;
  }

  /** 上游 `toggleScopeGroup` :833-847：切到组范围并清空源范围。 */
  toggleScopeGroup(context: Context, groupName: string): void {
    const groups = this.state.enabledGroups.slice();
    const index = groups.indexOf(groupName);
    if (index >= 0) {
      groups.splice(index, 1);
    } else {
      groups.push(groupName);
    }
    this.applyScopeSelection(context, groups, [], false);
  }

  /** 上游 `toggleScopeSource` :849-873：切到源范围并清空组范围。 */
  toggleScopeSource(context: Context, source: BookSource | undefined): void {
    if (source === undefined) { return; }
    const urls = this.state.selectedScopeSourceUrls.slice();
    const index = urls.indexOf(source.bookSourceUrl);
    const choices: ScopeSourceChoice[] = [];
    if (index >= 0) {
      urls.splice(index, 1);
    } else {
      urls.push(source.bookSourceUrl);
    }
    for (const url of urls) {
      for (const candidate of this.state.enabledSources) {
        if (candidate.bookSourceUrl === url) {
          choices.push({ name: candidate.bookSourceName, url: url });
        }
      }
    }
    this.applyScopeSelection(context, [], choices, true);
  }

  removeScopeItem(context: Context, scopeName: string): void {
    const currentRaw = this.state.isSourceScope
      ? encodeSources(this.choicesOf(this.state.enabledSources.filter((source: BookSource) =>
        this.state.selectedScopeSourceUrls.includes(source.bookSourceUrl))))
      : encodeGroups(this.state.enabledGroups);
    const nextRaw = scopeRemove(currentRaw, scopeName);
    this.applyScopeSelection(context, scopeGroupNames(nextRaw),
      this.choicesOf(this.state.enabledSources.filter((source: BookSource) =>
        scopeSourceUrls(nextRaw).includes(source.bookSourceUrl))), scopeIsSource(nextRaw));
  }

  /** 上游 `handleEmptyScopeActionConfirmed` :875-893：切全部分组，或关掉精准搜索。 */
  async confirmEmptyScopeAction(context: Context): Promise<void> {
    const action = this.state.emptyScopeAction;
    if (action === undefined) { return; }
    this.patch((next: SearchUiState) => { next.emptyScopeAction = undefined; });
    if (action.wasExactMatch) {
      this.patch((next: SearchUiState) => { next.exactMatch = false; });
      void this.persistMatchMode(context, false);
      if (this.state.committedQuery.length > 0) {
        this.startSearch(context, this.state.committedQuery, 1);
      }
      return;
    }
    this.applyScopeSelection(context, [], [], false);
  }

  // ───────────────────────── 展开书源 ─────────────────────────

  /** 上游 `ExpandSource(origin, sourceName)`：打开面板并取第 1 页。 */
  async expandSource(origin: string): Promise<void> {
    let sourceName = origin;
    for (const item of this.state.results) {
      if (item.book.origin === origin && item.book.originName.length > 0) {
        sourceName = item.book.originName;
        break;
      }
    }
    const local: SearchBookItem[] = [];
    for (const item of this.state.results) {
      if (item.book.origin === origin) { local.push(item.book); }
    }
    this.patch((next: SearchUiState) => {
      next.expandedSourceUrl = origin;
      next.expandedSourceName = sourceName;
      next.expandedSourceBooks = local;
      next.expandedSourcePage = 1;
      next.expandedSourceEnd = local.length === 0;
      next.expandedSourceError = '';
      next.showExpandedSource = true;
    });
    await this.loadExpandedSourcePage();
  }

  /** 上游 `loadExpandedSourcePage` :1005-1034：用同一个关键词在该源上再取一页。 */
  async loadExpandedSourcePage(): Promise<void> {
    const origin = this.state.expandedSourceUrl;
    const keyword = this.state.committedQuery;
    if (origin.length === 0 || keyword.length === 0) { return; }
    if (this.state.expandedSourceLoading) { return; }
    if (this.state.expandedSourceEnd && this.state.expandedSourceBooks.length > 0) { return; }
    this.patch((next: SearchUiState) => {
      next.expandedSourceLoading = true;
      next.expandedSourceError = '';
    });
    const page = this.state.expandedSourcePage;
    const outcome = await SearchBooksUseCase.searchSingle(origin, keyword, page, this.state.exactMatch);
    if (outcome.error.length > 0) {
      this.patch((next: SearchUiState) => {
        next.expandedSourceLoading = false;
        next.expandedSourceError = outcome.error;
      });
      return;
    }
    const existing: SearchBookItem[] = this.state.expandedSourceBooks.slice();
    const seen: string[] = [];
    for (const book of existing) { seen.push(book.bookUrl); }
    let added = 0;
    for (const book of outcome.books) {
      if (seen.includes(book.bookUrl)) { continue; }
      existing.push(book);
      seen.push(book.bookUrl);
      added += 1;
    }
    const atEnd = added === 0 || !outcome.supportsNextPage;
    this.patch((next: SearchUiState) => {
      next.expandedSourceBooks = existing;
      next.expandedSourceLoading = false;
      next.expandedSourceEnd = atEnd;
      next.expandedSourcePage = atEnd ? page : page + 1;
    });
  }

  /** 按来源分组（上游 `SourceGroup`）。 */
  sourceGroups(): SourceGroup[] {
    const groups: SourceGroup[] = [];
    for (const item of this.state.results) {
      const origin = item.book.origin;
      let group: SourceGroup | undefined = undefined;
      for (const candidate of groups) {
        if (candidate.origin === origin) { group = candidate; break; }
      }
      if (group === undefined) {
        group = {
          origin: origin,
          sourceName: item.book.originName.length > 0 ? item.book.originName : origin,
          items: []
        };
        groups.push(group);
      }
      group.items.push(item);
    }
    return groups;
  }

  // ───────────────────────── 45 类 Intent ─────────────────────────

  /**
   * 单一意图入口。context 与宿主回调由页面在这里注入；容器不拿全局 context。
   * 45 个 kind 逐条覆盖 SearchContract 的 `SearchIntentKind`。
   */
  onIntent(context: Context, intent: SearchIntent): void {
    switch (intent.kind) {
      case 'Initialize':
        // intent.key 携带本页临时范围（非空则不落盘覆盖持久化范围）。
        this.restorePreferences(context, intent.key);
        void this.loadHistory(context);
        this.refreshHints();
        break;
      case 'UpdateQuery':
        this.updateQuery(intent.query, intent.showSuggestions);
        break;
      case 'SubmitSearch':
        // 搜索只由 SubmitSearch 触发；intent.query 携带输入框文本。
        this.submitSearch(context, intent.query.length > 0 ? intent.query : this.queryInput);
        break;
      case 'LoadMore':
        this.loadMore(context);
        break;
      case 'StopSearch':
        this.stopSearch();
        break;
      case 'ClearSearchResults':
        this.clearResults();
        break;
      case 'PauseEngine':
        // 上游：先记下「离开时确实在搜」，再挂起派发。
        this.wasSearching = this.wasSearching || this.state.isSearching;
        this.searchControl.pause();
        break;
      case 'ResumeEngine':
        this.searchControl.resume();
        if (this.wasSearching) {
          if (this.state.committedQuery.length > 0 && !this.state.isSearching) {
            this.startSearch(context, this.state.committedQuery, this.currentSearchPage);
          }
          this.wasSearching = false;
        }
        break;
      case 'UseHistoryKeyword':
        this.useHistoryKeyword(context, intent.keyword);
        break;
      case 'OpenSearchBook':
        this.openSearchBook(intent.book, intent.sharedCoverKey);
        break;
      case 'AddToShelf':
        void this.requestAddToShelf(intent.book);
        break;
      case 'OpenBookshelfBook':
        this.openBookshelfBook(intent.book === undefined ? undefined : searchBookToBook(intent.book));
        break;
      case 'ExpandSource':
        void this.expandSource(intent.key);
        break;
      case 'DismissExpandedSource':
        this.patch((next: SearchUiState) => { next.showExpandedSource = false; });
        break;
      case 'LoadMoreExpandedSource':
        void this.loadExpandedSourcePage();
        break;
      case 'OpenExpandedSourceBook':
        this.openSearchBook(intent.book, '');
        break;
      case 'DeleteHistory':
        void this.deleteHistory(context, intent.keyword);
        break;
      case 'SetClearHistoryDialogVisible':
        this.patch((next: SearchUiState) => { next.showClearHistoryDialog = intent.visible; });
        break;
      case 'ConfirmClearHistory':
        void this.clearHistory(context);
        break;
      case 'SetScopeSheetVisible':
        this.patch((next: SearchUiState) => { next.showScopeSheet = intent.visible; });
        break;
      case 'SetSettingsSheetVisible':
        this.patch((next: SearchUiState) => { next.showSettingsSheet = intent.visible; });
        break;
      case 'OpenContentQuality':
        this.openContentQuality();
        break;
      case 'CloseContentQuality':
        this.closeContentQuality();
        break;
      case 'UpdateContentQualityChapterSpec':
        this.patchContentQuality((quality: ContentQualityUiState) => { quality.chapterSpec = intent.value; });
        break;
      case 'UpdateContentQualityKeywords':
        this.patchContentQuality((quality: ContentQualityUiState) => { quality.keywords = intent.value; });
        break;
      case 'UpdateContentQualitySkipHeadChars':
        this.patchContentQuality((quality: ContentQualityUiState) => { quality.skipHeadChars = intent.value; });
        break;
      case 'StartContentQuality':
        void this.startContentQuality();
        break;
      case 'SetLayoutMode':
        this.applyLayoutMode(intent.mode);
        void this.persistLayoutMode(context, intent.mode);
        break;
      case 'ToggleSourceType':
        this.toggleSourceType(intent.type);
        break;
      case 'ClearAllSourceTypes':
        this.clearAllSourceTypes();
        break;
      case 'SelectAllScope':
        this.applyScopeSelection(context, [], [], false);
        break;
      case 'ApplyScopeSelection':
        this.applyScopeSelection(context, intent.groupNames, this.choicesOf(intent.sources),
          intent.isSourceScope);
        break;
      case 'ToggleScopeGroup':
        this.toggleScopeGroup(context, intent.groupName);
        break;
      case 'ToggleScopeSource':
        this.toggleScopeSource(context, intent.source);
        break;
      case 'RemoveScopeItem':
        this.removeScopeItem(context, intent.scopeName);
        break;
      case 'SetMatchMode':
        this.patch((next: SearchUiState) => { next.exactMatch = intent.mode === 1; });
        void this.persistMatchMode(context, intent.mode === 1);
        if (this.state.committedQuery.length > 0) {
          this.startSearch(context, this.state.committedQuery, 1);
        }
        break;
      case 'ConfirmEmptyScopeAction':
        void this.confirmEmptyScopeAction(context);
        break;
      case 'DismissEmptyScopeAction':
        this.patch((next: SearchUiState) => { next.emptyScopeAction = undefined; });
        break;
      case 'OpenSourceManage':
        this.emitEffect(searchEffect('OpenSourceManage'));
        break;
      case 'SaveScrollState':
        this.patch((next: SearchUiState) => {
          next.savedScrollIndex = intent.index;
          next.savedScrollOffset = intent.offset;
        });
        break;
      case 'SaveExpandedSourceScrollState':
        this.patch((next: SearchUiState) => {
          next.expandedSourceSavedScrollIndex = intent.index;
          next.expandedSourceSavedScrollOffset = intent.offset;
        });
        break;
      case 'DismissBookshelfConflict':
        this.patch((next: SearchUiState) => {
          next.bookshelfConflict = undefined;
          next.isResolvingBookshelfConflict = false;
        });
        break;
      case 'OpenBookshelfConflictBook':
        this.openBookshelfConflictBook();
        break;
      case 'CoexistWithBookshelfConflict':
        void this.resolveBookshelfConflict(intent.existingBookUrl,
          intent.options ?? defaultMigrationOptions(), true);
        break;
      case 'MigrateBookshelfConflict':
        void this.resolveBookshelfConflict(intent.existingBookUrl,
          intent.options ?? defaultMigrationOptions(), false);
        break;
      default:
        break;
    }
  }
}
