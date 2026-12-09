/**
 * 搜索页。
 *
 * 逐项对齐上游 `ui/book/search/`：
 *   - `SearchContract.kt`（173 行）：`SearchUiState` 41 字段 / `SearchIntent` 45 类 / `SearchEffect` 3 类
 *   - `SearchScreen.kt`（1209 行）：顶栏三动作、`SearchBar`、FAB、建议面板、两布局、计数卡、六个 Sheet
 *   - `SearchViewModel.kt`（1105 行）：`onIntent` 45 分支、提交/加载更多/内容质量/展开源/范围编解码
 *   - `SearchBooksUseCase.kt`（399 行）：筛源 / 限流并发 / 合并 / `hasMore`
 *
 * ArkTS 没有 ViewModel 与 Flow，所以状态源留在页面 struct 内（同第七表 ExploreShowPage 的做法），
 * 但字段与分支逐条按上游建镜像：`state: SearchUiState` 承载 41 字段，`onIntent` 承载 45 类。
 */
import { Book } from '../model/Book';
import { BookGroup } from '../model/BookGroup';
import { BookSource } from '../model/BookSource';
import { BookRepository } from '../data/repository/BookRepository';
import { BookSourceRepository } from '../data/repository/BookSourceRepository';
import { CoverSettings, DEFAULT_COVER_SETTINGS } from '../data/repository/CoverSettingsRepository';
import { SearchKeyword } from '../model/SearchKeyword';
import { SearchKeywordRepository } from '../data/repository/SearchKeywordRepository';
import { SearchBookRepository } from '../data/repository/SearchBookRepository';
import { LocalPreferencesRepository, LocalPreferencesKeys } from '../data/local/LocalPreferencesRepository';
import { PrivateAccessRepository, isPrivateBook } from '../data/repository/PrivateAccessRepository';
import { bookCoverSharedElementKey } from '../data/model/BookCoverSharedElement';
import { BookSearchControl, SearchBooksUseCase, SearchProgress, SearchOutcome,
  SearchScopeFilter } from '../domain/usecase/SearchBooksUseCase';
import { MergedBook } from '../bookSource/SearchResultMerger';
import { SearchBookItem } from '../bookSource/SourceModels';
import { ChangeSourceMigrationOptions, defaultMigrationOptions } from '../domain/usecase/ChangeSourceSearchUseCase';
import {
  ContentQualityResultUi, ContentQualityStage, ContentQualityUiState, SearchEffect, SearchIntent,
  SearchIntentKind, SearchResultItemUi, SearchShelfHint, SearchUiState, SearchEmptyScopeAction,
  emptyContentQualityUiState, emptySearchUiState, openBookInfoEffect, qualityKeyOf, searchEffect,
  searchIntent, showMessageEffect
} from '../bookSource/SearchContract';
import {
  encodeGroups, encodeSourceScope, encodeSources,
  scopeDisplay, scopeDisplayNames, scopeGroupNames, scopeIsAll, scopeIsSource,
  scopeRemove, scopeSourceUrls
} from '../bookSource/SearchScopeCodec';
import { CheckBookContentQualityUseCase, ContentQualityConfig, ContentQualityProgress } from '../domain/usecase/CheckBookContentQualityUseCase';
import { AppGlyph, AppGlyphName } from '../components/AppGlyph';
import { AppTopBar, TopBarButton, TopBarBackButton, TOP_BAR_COLLAPSED_HEIGHT, TOP_BAR_EXPANDED_HEIGHT, TOP_BAR_EXPANDED_HEIGHT_SUBTITLE } from '../components/TopBar';
import { AppFab } from '../components/booksource/AppFab';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { SearchBar } from '../components/booksource/SearchBar';
import { SelectionItemCard, SmallPlainIconButton } from '../components/booksource/SelectionItemCard';
import { ScopeSelectSheet, ScopeSelection, ScopeSourceChoice } from '../components/booksource/ScopeSelectSheet';
import { ContentQualitySheet } from '../components/booksource/ContentQualitySheet';
import { ExpandedSourceContent } from '../components/booksource/ExpandedSourceContent';
import { SearchSettingsSheet } from '../components/booksource/SearchSettingsSheet';
import {
  BookShelfState, SearchBookGridItem, SearchBookListItem, searchBookToBook
} from '../components/booksource/SearchBookItems';
import { SearchBookPreviewSheet } from '../components/booksource/SearchBookPreviewSheet';
import {
  BookshelfConflict, BookshelfConflictSheet, ConflictBookSummary
} from '../components/booksource/BookshelfConflictSheet';
import { LoadMoreFooter } from '../components/booksource/LoadMoreFooter';
import {
  BODY_MEDIUM, BODY_SMALL, LABEL_LARGE, LABEL_MEDIUM, LABEL_SMALL, TITLE_SMALL
} from '../components/typography/TypographyTokens';
import {
  SPACE_12, SPACE_16, SPACE_24, SPACE_4, SPACE_8
} from '../components/UiTokens';
import { appContainer } from '../di/AppContainer';
import { Strings } from '../lib/Strings';
import { UiStateStore, UiStateValue } from '../lib/UiStateStore';

/**
 * 界面态命名空间（批11e）。上游 `SearchScreen.kt:160` `queryInput` 与 `:162`
 * `keepResultsPinnedToTop` 都是 `rememberSaveable`——进程回收后返回、或页面重建时要活下来。
 * `:161` 的 `ignoreNextDebouncedQuery` 本地已退场（`updateQuery` 不再有防抖，见那里的注释），不存。
 */
const SEARCH_UI_NAMESPACE: string = 'search';

/** 上游 `SearchScreen.kt:187` 的 `debounce(200)`。 */
/** 上游 `SearchScreen.kt:531` 的列表 `contentPadding(top = 48.dp, bottom = 8.dp)`。 */
const RESULT_LIST_TOP_PADDING: number = 48;
const RESULT_LIST_BOTTOM_PADDING: number = 8;
/** 上游平铺列表 `spacedBy(8.dp)`，分组列表 `spacedBy(4.dp)`。 */
const FLAT_ITEM_GAP: number = 8;
const GROUPED_ITEM_GAP: number = 4;
/** 上游 `SearchSourceSection.kt:108` 的横向卡片宽 100dp。 */
const SOURCE_SECTION_ITEM_WIDTH: number = 100;
/** 上游 `SearchSourceSection.kt:86` 的 `spacedBy(12.dp)` 与 `gradientWidth = 16.dp`。 */
const SOURCE_SECTION_GAP: number = 12;
const SOURCE_SECTION_FADE: number = 16;
/** 上游 `SearchScreen.kt:592` 的计数卡 `padding(top = 6.dp)`。 */
const FLOATING_SUMMARY_TOP: number = 6;
/** 上游 `SearchViewModel.kt:52` 的 `EXACT_SEARCH_SINGLE_PAGE_RESULT_THRESHOLD = 3`。 */
const EXACT_SEARCH_SINGLE_PAGE_RESULT_THRESHOLD: number = 3;
/** 空书源占位（`SearchBookItem` 无默认值构造，ArkTS 需要显式给一个）。 */
const EMPTY_SEARCH_BOOK: SearchBookItem = {
  bookUrl: '', origin: '', originName: '', name: '', author: '', kind: '',
  coverUrl: '', intro: '', lastChapter: '', wordCount: '', updateTime: '', tocUrl: ''
};

/** 一个「按来源分组」的结果段：对齐上游 `SourceGroup(origin, sourceName, items)`。 */
interface SourceGroup {
  origin: string;
  sourceName: string;
  items: SearchResultItemUi[];
}

/**
 * 搜索结果平铺列表的数据源（`flatResults()` 用）。
 *
 * 对齐上游 `SearchScreen.kt:531-587` 的 `LazyColumn + itemsIndexed(key = …)`：只构建
 * 视口内的项。数据整批换（`onDataReloaded`），不做逐项 diff —— 搜索结果是整批替换的。
 * 与 `BookshelfPage.ets:107-135` 的 `BookshelfBookDataSource` 同一套写法。
 */
class SearchResultDataSource implements IDataSource {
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

@Component
export struct SearchPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#4A4C55';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceContainer') themeColorSurfaceContainer: string = '#F1F2F6';
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F7F7FB';
  @StorageProp('themeColorOnCardContainer') themeColorOnCardContainer: string = '#4C662B';
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#DDE1F5';
  @StorageProp('themeColorOnSecondaryContainer') themeColorOnSecondaryContainer: string = '#00174B';
  @StorageProp('themeColorOutlineVariant') themeColorOutlineVariant: string = '#C6C7D0';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;

  /** 书架全量（提示区与书架状态判定都读它）。 */
  @Prop books: Book[] = [];
  /** 分组定义（私密分组集合用来过滤提示区）。 */
  @Prop groups: BookGroup[] = [];
  /** 进页时的初始关键词（上游从导航参数带入）。 */
  @Prop initialQuery: string = '';
  /**
   * 进页时的临时搜索范围（上游 `MainRouteSearch.scopeRaw` → `SearchIntent.Initialize(key, scopeRaw)`）。
   *
   * 上游语义（`SearchViewModel.kt:450-469`）：非空时作为**本次会话**的范围覆盖持久化值，
   * 且 `searchScope.update(temporaryScope, postValue = false)` 不落盘；退出后下次进入回到
   * 持久化范围。本地每次进页重新挂载，等价于「本次进入期间不落盘」，所以这里只 applyScope
   * 不写偏好。发现页顶栏搜索、书源列表长按「搜索」都带当前源范围进来。
   */
  @Prop initialScope: string = '';
  @Prop coverSettings: CoverSettings = DEFAULT_COVER_SETTINGS;
  @Prop isNight: boolean = false;

  onBack: () => void = () => {};
  /** 上游 `SearchEffect.OpenBookInfo` → `onBookClick(SearchBook, sharedCoverKey)`。 */
  onOpenBookInfo: (item: SearchBookItem, sharedCoverKey: string) => void =
    (_item: SearchBookItem, _sharedCoverKey: string) => {};
  /** 上游 `SearchIntent.AddToShelf`：返回该书的全部副本，非空即需要弹冲突面板。 */
  onAddToShelf: (item: SearchBookItem) => Promise<ConflictBookSummary[]> =
    (_item: SearchBookItem) => Promise.resolve([]);
  /** 上游冲突面板的四种处置。空串表示成功。 */
  onResolveShelfConflict: (existingBookUrl: string, incomingBookUrl: string, mode: string,
    options: ChangeSourceMigrationOptions) => Promise<string> =
    (_existing: string, _incoming: string, _mode: string, _options: ChangeSourceMigrationOptions) => Promise.resolve('');
  onOpenSourceManage: () => void = () => {};
  /** 建议区点书架里的书 → 打开阅读（上游 `SearchIntent.OpenBookshelfBook`）。 */
  onOpenBookshelfBook: (book: Book) => void = (_book: Book) => {};
  /** 上游 `SearchEffect.ShowMessage`。 */
  onMessage: (message: string) => void = (_message: string) => {};
  /** 关键词/范围变化回写给 Index 做持久化（跨页返回保持）。 */
  onQueryPersist: (query: string) => void = (_query: string) => {};
  onScopePersist: (scopeRaw: string) => void = (_scopeRaw: string) => {};

  /** 41 字段统一状态；上游是 `MutableStateFlow<SearchUiState>`。 */
  @State state: SearchUiState = emptySearchUiState();
  @State collapsedHeader: boolean = false;
  /**
   * 连续折叠进度 0..1，对齐 M3 `TopAppBarState.collapsedFraction = heightOffset / heightOffsetLimit`
   * （androidx AppBar.kt:2106-2110）。上游由 nestedScroll 直接驱动 heightOffset，
   * 这里拿 ArkUI 的 Scroll 偏移折算：滚过下行（展开标题区）的全部高度即视为完全收起。
   * 不挂 animateTo —— 上游随手指连续变化，加动画反而滞后。
   */
  @State headerFraction: number = 0;

  /** `shelfBooksCache()` 的缓存键（上一次的 `books` 引用）与缓存值。 */
  private shelfBooksSource: Book[] = [];
  private shelfBooksValue: Book[] = [];
  /** 书架索引（对齐上游 `Set<BookShelfKey>`）：地址集合与「书名|作者 → 地址集合」。 */
  private shelfUrlSource: Book[] = [];
  private shelfUrlSet: Set<string> = new Set<string>();
  private shelfNameAuthorSource: Book[] = [];
  private shelfNameAuthorMap: Map<string, Set<string>> = new Map<string, Set<string>>();

  /** 当前搜索页号（上游 ViewModel 私有字段 `currentSearchPage`）。 */
  private currentSearchPage: number = 1;
  /**
   * 本页开始前的已合并结果数（上游 `SearchViewModel.kt:118 resultCountBeforeCurrentPage`）。
   *
   * 上游在 `startSearch` 里先记下 `searchResultBooks.size`（`:640`），Finished 时用它判
   * `searchResultBooks.size > resultCountBeforeCurrentPage`（`:700`），即「本页比开始前
   * 多出了结果」。第 2 页若全是第 1 页已有的重复书，这个判据为假 → 不再有下一页。
   */
  private resultCountBeforePage: number = 0;
  /** 加载代次：换关键词/换范围时自增，回来对不上就丢弃（上游 `searchJob?.cancel()`）。 */
  private generation: number = 0;
  /** 手动停止标记：`shouldCancel` 读它。 */
  private stopFlag: boolean = false;
  /**
   * 引擎暂停开关（上游 `SearchViewModel.kt:109 private val searchControl = BookSearchControl()`）。
   *
   * 与 `stopFlag` 是两件事，别合并：
   *   - `stopFlag`（上游 `searchJob?.cancel()`）**终止**本轮搜索，已派发的请求被取消；
   *   - `control`（上游 `searchControl.pause()/resume()`）**挂起**派发，在途请求跑完，
   *     恢复后从断点继续，页面回到前台时靠它续上（`SearchScreen.kt:218-237`
   *     把 `ON_PAUSE`/`ON_RESUME` 映射到 `PauseEngine`/`ResumeEngine`）。
   */
  private searchControl: BookSearchControl = new BookSearchControl();
  /** 离开页面时是否正在搜（上游 `wasSearching`）：回前台据此决定要不要续跑。 */
  private wasSearching: boolean = false;
  /** 输入框文本（`SearchBar` 自持，这里留一份用于提交归一化）。 */
  private queryInput: string = '';
  /**
   * 结果是否吸顶（上游 `keepResultsPinnedToTop`）。
   *
   * 语义完整还原上游 `SearchScreen.kt:162 / :262 / :271-281 / :286-292` 三处：
   *   ① 提交新关键词时置 true（`LaunchedEffect(state.committedQuery)`）；
   *   ② 用户滚动就置 false，滚回顶部再置 true（`snapshotFlow` 收 `firstVisibleItemIndex`
   *      / `firstVisibleItemScrollOffset` / `isScrollInProgress`）；
   *   ③ 只在 `isSearching` 且结果为非空时执行吸顶。
   *
   * 早先本地只做了 ①，没有 ② —— 用户滚到下面看结果，边搜边出或翻页完成时又把列表
   * 拽回顶部，观感就是「搜索状态不稳、反复跳」。
   */
  private keepResultsPinnedToTop: boolean = true;
  /** 提示区缓存：`books` 变化才重算，避免每帧过滤 900 本书。 */
  private hintCacheKey: string = '';
  private hintCache: SearchShelfHint[] = [];
  private flatScroller: Scroller = new Scroller();
  private groupedScroller: Scroller = new Scroller();
  private expandedScroller: Scroller = new Scroller();

  // ───────────────────────── 生命周期 ─────────────────────────

  aboutToAppear(): void {
    // 批11e：上游 `SearchScreen.kt:160 queryInput` 与 `:162 keepResultsPinnedToTop` 是
    // `rememberSaveable`，进程回收后返回时要活下来。本地 `queryInput` 原先只取 `initialQuery`
    // （那是「这次从别的页面带进来的关键词」），进程回收后 `Index` 的 `searchPageQuery` 也复位成空，
    // 输入框就丢了上次输入的内容。带关键词进来时以它为准，否则回落到上次的界面态。
    UiStateStore.open(this.getUIContext().getHostContext() as Context);
    this.queryInput = this.initialQuery.trim().length > 0
      ? this.initialQuery
      : UiStateStore.getString(SEARCH_UI_NAMESPACE, 'queryInput', '');
    this.keepResultsPinnedToTop =
      UiStateStore.getBoolean(SEARCH_UI_NAMESPACE, 'keepResultsPinnedToTop', true);
    // 输入框显示的是 `state.query`（`SearchBar({ query: this.state.query })`），不是 `queryInput`。
    // 上游那两条能对上，是因为 Activity 重建时 ViewModel 存活、`state.query` 本来就在；
    // 本地页面整体重挂载，`state` 会重置成空。所以恢复界面态之后要把值回填进 `state.query`，
    // 否则输入框仍空——那就等于没存。
    this.patch((next: SearchUiState) => {
      next.query = this.queryInput;
      next.showSuggestions = this.queryInput.trim().length === 0;
    });
    this.restorePreferences();
    void this.loadHistory();
    this.refreshHints();
    if (this.initialQuery.trim().length > 0) {
      this.submitSearch(this.initialQuery);
    }
  }

  aboutToDisappear(): void {
    // 上游 `SearchScreen.kt:218-219` 把生命周期 ON_PAUSE 映射到 `PauseEngine`：
    // 离开页面挂起派发（不是取消），回到页面由 ON_RESUME → `ResumeEngine` 续上。
    this.wasSearching = this.wasSearching || this.state.isSearching;
    this.searchControl.pause();
    this.saveScrollState();
    // 批11e：与 `aboutToAppear` 的读取成对，写回两条 `rememberSaveable` 的界面态。
    const values = new Map<string, UiStateValue>();
    values.set('queryInput', this.queryInput);
    values.set('keepResultsPinnedToTop', this.keepResultsPinnedToTop);
    void UiStateStore.commit(this.getUIContext().getHostContext() as Context, SEARCH_UI_NAMESPACE, values);
  }

  /**
   * 回到页面：上游 `SearchScreen.kt:218` 把 `ON_RESUME` 映射到 `ResumeEngine`。
   * 与 `aboutToDisappear` 成对，恢复派发并从断点续跑。
   */
  onPageShow(): void {
    this.searchControl.resume();
    if (this.wasSearching) {
      if (this.state.committedQuery.length > 0 && !this.state.isSearching) {
        this.startSearch(this.state.committedQuery, this.currentSearchPage);
      }
      this.wasSearching = false;
    }
  }

  /** 读持久化的布局模式 / 范围 / 精准开关（上游 `SearchViewModel.kt:442-490`）。 */
  private restorePreferences(): void {
    const context = getContext(this);
    try {
      const mode = appContainer().localPreferences.getInt(LocalPreferencesKeys.SEARCH_LAYOUT_MODE, 0);
      const scopeRaw = appContainer().localPreferences.getString(LocalPreferencesKeys.SEARCH_SCOPE, '');
      const exact = appContainer().localPreferences.getBoolean(LocalPreferencesKeys.MATCH_MODE, false);
      this.applyLayoutMode(mode);
      // 上游 `initializeAfterScopeLoaded`：非空 `scopeRaw` 覆盖持久化范围且不落盘；
      // 空则回落到持久化值。本地进页即挂载，等价于「本次进入期间不落盘」。
      const temporary = this.initialScope.trim();
      this.applyScope(temporary.length > 0 ? temporary : scopeRaw);
      this.patch((next: SearchUiState) => { next.exactMatch = exact; });
    } catch (error) {
      console.error(`搜索偏好读取失败：${error instanceof Error ? error.message : String(error)}`);
    }
    // 首次进入时把默认值也落一次，保证后续读到的是显式值。
    void this.persistLayoutMode(this.state.layoutMode);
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
    // `flatResults()` 走 LazyForEach，数据源要跟着换；`setItems` 内部按引用判等，
    // 没换数组时不会触发 `onDataReloaded`。
    this.resultData.setItems(next.results);
  }

  private intentOf(kind: SearchIntentKind): SearchIntent {
    return searchIntent(kind);
  }

  // ───────────────────────── 派生值（@Builder 里只能用方法，不能用 getter） ─────────────────────────

  private resultsOf(): SearchResultItemUi[] {
    return this.state.results;
  }

  private layoutModeOf(): number {
    return this.state.layoutMode;
  }

  private isSourceGroupedMode(): boolean {
    return this.state.layoutMode === 1;
  }

  private showSuggestionsOf(): boolean {
    return this.state.showSuggestions;
  }

  private isSearchingOf(): boolean {
    return this.state.isSearching;
  }

  private hasMoreOf(): boolean {
    return this.state.hasMore;
  }

  private committedQueryOf(): string {
    return this.state.committedQuery;
  }

  private processedSourcesOf(): number {
    return this.state.processedSources;
  }

  private totalSourcesOf(): number {
    return this.state.totalSources;
  }

  /** 上游 `:308-310`：计数卡在「已提交或正在搜」时出现；进度卡在「有源总数」时出现。 */
  private showResultCountCard(): boolean {
    return this.state.committedQuery.length > 0 || this.state.isSearching;
  }

  private showSourceProgressCard(): boolean {
    return this.state.totalSources > 0;
  }

  private resultCountText(): string {
    return `结果 ${this.state.results.length}`;
  }

  private sourceProgressText(): string {
    return ` · 进度 ${this.state.processedSources}/${this.state.totalSources}`;
  }

  /** 上游 `:392` `showFab = isSearching || (committedQuery.isNotBlank() && hasMore)`。 */
  private showFab(): boolean {
    return this.state.isSearching || (this.state.committedQuery.length > 0 && this.state.hasMore);
  }

  private fabIconOf(): AppGlyphName {
    return this.state.isSearching ? 'stop' : 'playArrow';
  }

  private fabTooltipOf(): string {
    return this.state.isSearching ? '停止' : Strings.get('start');
  }

  private fabLabelOf(): string {
    return this.state.isSearching ? '停止搜索' : Strings.get('load_more');
  }

  /** 上游 `SearchScreen.kt:203-212`：允许触底加载的四个条件。 */
  private readyToLoad(): boolean {
    return !this.state.isSearching && this.state.hasMore && !this.state.isManualStop && !this.state.showSuggestions;
  }

  /** 上游 `:170-183` 的 `shouldLoadMore`：`total > 0 && lastVisible >= total - 3`。 */
  private shouldLoadMore(lastVisible: number, total: number): boolean {
    return total > 0 && lastVisible >= total - 3;
  }

  private isAllScopeOf(): boolean {
    return this.state.isAllScope;
  }

  private scopeDisplayOf(): string {
    return this.state.scopeDisplay;
  }

  private selectedScopeSourceUrlsOf(): string[] {
    return this.state.selectedScopeSourceUrls;
  }

  private scopeDisplayNamesOf(): string[] {
    return this.state.scopeDisplayNames;
  }

  private isSourceScopeOf(): boolean {
    return this.state.isSourceScope;
  }

  private contentQualityOf(): ContentQualityUiState {
    return this.state.contentQuality;
  }

  /** 内容质量检测阶段：-1 表示未开始（`ContentQualityStage` 是枚举，用 -1 当哨兵）。 */
  private contentQualityStageOf(): number {
    const quality = this.state.contentQuality;
    if (!quality.isRunning && quality.results.size === 0 && quality.processedBooks === 0) {
      return -1;
    }
    return quality.stage as number;
  }

  private excludedCountOf(): number {
    let count = 0;
    this.state.contentQuality.results.forEach((value: ContentQualityResultUi) => {
      if (value.excluded) { count += 1; }
    });
    return count;
  }

  private isQualityMasked(book: SearchBookItem): boolean {
    const hit = this.state.contentQuality.results.get(qualityKeyOf(book));
    return hit !== undefined && hit.excluded;
  }

  // ───────────────────────── 书架提示区与私密过滤 ─────────────────────────

  /** 私密分组 id 集合（上游 `rememberPrivateLockedBookUrls` 的入参来源）。 */
  private privateGroupIds(): number[] {
    const ids: number[] = [];
    for (const group of this.groups) {
      if (group.isPrivate) { ids.push(group.groupId); }
    }
    return ids;
  }

  /** 私密书在提示区必须过滤掉，否则会把书名/作者泄漏给未解锁用户（上游 A-6/E-7）。 */
  private isHintLocked(book: Book): boolean {
    return isPrivateBook(book, this.privateGroupIds());
  }

  /**
   * 书架提示：按当前关键词过滤可持久化的书，去掉私密书。
   *
   * 对齐上游 `SearchViewModel.kt:539-549 observeQueryBookshelfHints()` —— 它把
   * `queryFlow.map { it.trim() }.distinctUntilChanged().flatMapLatest { repository.searchBookshelf(it) }`
   * 的结果写进 `bookshelfHints`，而 `SearchRepository.kt:58-64 searchBookshelf()` 第一句就是
   * `if (keyword.isBlank()) flowOf(emptyList())`。也就是说**关键词为空时提示区必须是空表**，
   * 上游默认态只显示「搜索历史」。早先本地无视关键词直接塞全库，默认态就把书架书全列出来了。
   */
  private refreshHints(): void {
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
      // 上游 `flowBookShelfSearch` 是 SQL 的 `name LIKE %key% OR author LIKE %key%`。
      if (!SearchPage.hintMatches(book, keyword)) { continue; }
      hints.push({ bookUrl: book.contentPath ?? book.id, name: book.title, author: book.author });
    }
    this.hintCache = hints;
    this.patch((next: SearchUiState) => { next.bookshelfHints = hints; });
  }

  /** 上游 `flowBookShelfSearch` 的匹配口径：书名或作者包含关键词（忽略大小写）。 */
  private static hintMatches(book: Book, keyword: string): boolean {
    const needle = keyword.toLowerCase();
    return book.title.toLowerCase().indexOf(needle) >= 0
      || book.author.toLowerCase().indexOf(needle) >= 0;
  }

  /** 结果项的书架状态：先判在架（contentPath 相等），再判同名同作者。 */
  /**
   * 书架状态（对齐上游 `ResolveBookShelfStateUseCase.execute`，`domain/usecase/ResolveBookShelfStateUseCase.kt:12-33`）。
   *
   * 上游的 `shelf` 是 `Set<BookShelfKey>`，`any {}` 在集合上做；本地原来对 `books` 数组做
   * 两层 for 循环，而 `wrapResults()` 在搜索进度回调里每个源完成一次就整表重算
   * （448 个源 × 78 条结果 × 24 本 ≈ 84 万次字符串比较全在主线程），这是「搜索时上下滑动卡」
   * 的直接来源。这里改成与上游同形的两个索引集合，查询降到 O(1)。
   *
   * 索引与 `shelfBooksCache()` 用同一个引用键失效，父页面换整份数组时重建。
   */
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

  /** `书名|作者` 索引：`url` 值是该书名作者对在书架里对应的地址集合（用于判 SAME_NAME_AUTHOR）。 */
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

  private shelfStateOf(item: SearchBookItem): BookShelfState {
    const url = item.bookUrl;
    // 上游第一段：同地址即视为已在书架（书名可能在书架里被改过，不能作为唯一依据）。
    if (url.length > 0 && this.shelfUrlIndex().has(url)) { return BookShelfState.IN_SHELF; }
    // 上游第二、三段：先判「同名同作者同地址」，再判「同名同作者不同地址」。
    const urls = this.shelfNameAuthorIndex().get(`${item.name}\u0001${item.author}`);
    if (urls === undefined) { return BookShelfState.NOT_IN_SHELF; }
    if (urls.has(url)) { return BookShelfState.IN_SHELF; }
    return BookShelfState.SAME_NAME_AUTHOR;
  }

  /**
   * 可持久化书架书列表的缓存。
   *
   * 原来 `shelfStateOf` 每次都现算 `books.filter(isPersistableBook)`，而 `wrapResults`
   * 会为每条结果（上限 1000）调它一次；边搜边出时每完成一个源就整批重算一遍，
   * 903 个源跑下来是「源数 × 结果数 × 书架本数」的三重循环，主线程被占满，
   * 系统按 THREAD_BLOCK_6S 判应用无响应直接杀掉（上机实测复现）。
   *
   * `books` 是 `@Prop`，父页面换整份数组时引用才会变，用引用当缓存键即可；
   * 父页面原地改元素时这里读不到，但书架的增删改都会走父页面重排数组。
   */
  private shelfBooksCache(): Book[] {
    if (this.shelfBooksSource !== this.books) {
      this.shelfBooksSource = this.books;
      this.shelfBooksValue = this.books.filter((book: Book) => appContainer().book.isPersistableBook(book));
    }
    return this.shelfBooksValue;
  }

  /** 把合并结果包成 `SearchResultItemUi`（上游 `:1040-1063` 的 mergeSearchResults）。 */
  private wrapResults(merged: MergedBook[]): SearchResultItemUi[] {
    const list: SearchResultItemUi[] = [];
    for (const item of merged) {
      // `originCount` 直接取合并层的命中源数（上游 `book.origins.size`），不做回算。
      list.push({ book: item.book, shelfState: this.shelfStateOf(item.book), originCount: item.originCount });
    }
    return list;
  }

  // ───────────────────────── 历史 ─────────────────────────

  private async loadHistory(): Promise<void> {
    try {
      const history = await appContainer().searchKeyword.loadAll(getContext(this));
      this.patch((next: SearchUiState) => { next.history = history; });
    } catch (error) {
      console.error(`搜索历史读取失败：${error instanceof Error ? error.message : String(error)}`);
      this.patch((next: SearchUiState) => { next.history = []; });
    }
  }

  private async rememberKeyword(keyword: string): Promise<void> {
    try {
      await appContainer().searchKeyword.saveKeyword(getContext(this), keyword);
      await this.loadHistory();
    } catch (error) {
      console.error(`搜索历史写入失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  // ───────────────────────── 范围编解码 ─────────────────────────

  /** 把 scope 原始串落到状态：组集合 / 源集合 / 全部 / 单源标志。 */
  private applyScope(scopeRaw: string): void {
    const groupNames = scopeGroupNames(scopeRaw);
    const sourceUrls = scopeSourceUrls(scopeRaw);
    const allSources = appContainer().bookSource.getAll();
    const enabled: BookSource[] = [];
    for (const source of allSources) {
      if (source.enabled) { enabled.push(source); }
    }
    // 上游 `getBookSourceParts()` 最终 `sortedBy { it.customOrder }`。
    enabled.sort((left: BookSource, right: BookSource) => left.customOrder - right.customOrder);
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

  /** 应用一次范围选择（上游 `ApplyScopeSelection`）。 */
  private applyScopeSelection(groupNames: string[], sources: ScopeSourceChoice[], isSourceScope: boolean): void {
    let raw = '';
    if (sources.length > 0) {
      // 上游 `encodeSourceScope(name, url)` 逐项编码；本地 `encodeSources` 内部走同一规则。
      raw = encodeSources(sources);
    } else if (groupNames.length > 0) {
      raw = encodeGroups(groupNames);
    }
    this.onScopePersist(raw);
    void this.persistScope(raw);
    this.applyScope(raw);
    this.patch((next: SearchUiState) => { next.showScopeSheet = false; });
    // 上游 `restartCommittedSearchIfNeeded`：范围变了且已有关键词，就重搜。
    if (this.state.committedQuery.length > 0) {
      this.startSearch(this.state.committedQuery, 1);
    }
  }

  private async persistScope(scopeRaw: string): Promise<void> {
    try {
      await appContainer().localPreferences.putString(getContext(this), LocalPreferencesKeys.SEARCH_SCOPE, scopeRaw);
    } catch (error) {
      console.error(`搜索范围保存失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  private applyLayoutMode(mode: number): void {
    const normalized = mode === 1 ? 1 : 0;
    this.patch((next: SearchUiState) => { next.layoutMode = normalized; });
  }

  private async persistLayoutMode(mode: number): Promise<void> {
    try {
      await appContainer().localPreferences.putInt(getContext(this), LocalPreferencesKeys.SEARCH_LAYOUT_MODE, mode);
    } catch (error) {
      console.error(`搜索布局保存失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  private async persistMatchMode(exact: boolean): Promise<void> {
    try {
      await appContainer().localPreferences.putBoolean(getContext(this), LocalPreferencesKeys.MATCH_MODE, exact);
    } catch (error) {
      console.error(`精准搜索开关保存失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  // ───────────────────────── 搜索主流程 ─────────────────────────

  /**
   * 提交搜索（上游 `SearchViewModel.kt:579-619 submitSearch()`）：归一化 → 关建议区 →
   * 重置结果 → 从第 1 页开始。空关键词直接忽略。
   */
  private submitSearch(rawQuery: string): void {
    const normalized = rawQuery.trim();
    if (normalized.length === 0) { return; }
    this.queryInput = normalized;
    // 上游 `SearchViewModel.kt:583`：提交搜索时 `updateQuery(keyword, showSuggestions = false)`，
    // 关掉建议区改显示结果。
    this.updateQuery(normalized, false);
    this.onQueryPersist(normalized);
    void this.rememberKeyword(normalized);
    this.stopFlag = false;
    this.generation += 1;
    this.currentSearchPage = 1;
    this.keepResultsPinnedToTop = true;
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
    this.startSearch(normalized, 1);
  }

  /**
   * 执行一页搜索。上游 `startSearch(keyword, page)` → `SearchBooksUseCase.execute`。
   * 第 1 页替换结果，后续页追加（`mergeSearchResults`）。
   */
  private async startSearch(keyword: string, page: number): Promise<void> {
    const generation = this.generation;
    // 上游 `:640 resultCountBeforeCurrentPage = searchResultBooks.size`。
    this.resultCountBeforePage = this.state.results.length;
    this.patch((next: SearchUiState) => {
      next.isSearching = true;
      next.isManualStop = false;
    });
    try {
      await appContainer().bookSource.load(getContext(this));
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
        // 上游 `:286-292`：`if (isSearching && keepResultsPinnedToTop && results.isNotEmpty())`
        // 才滚回顶部。这里正处于「搜索中」，是吸顶唯一该发生的时机。
        if (this.keepResultsPinnedToTop && liveResults.length > 0) {
          this.scrollResultsToTop();
        }
      },
      () => this.stopFlag,
      this.searchControl
    );
    if (generation !== this.generation) { return; }
    // 上游 `:131 gateway.saveSearchBooks(result.books)`：每页结果落 searchBooks 表。
    const pageBooks: SearchBookItem[] = [];
    for (const item of outcome.books) { pageBooks.push(item.book); }
    try {
      await appContainer().searchBook.save(getContext(this), pageBooks);
    } catch (error) {
      console.error(`搜索结果落库失败：${error instanceof Error ? error.message : String(error)}`);
    }
    const results = this.wrapResults(outcome.books);
    // 上游 `:694 val hasNewPageResults = searchResultBooks.size > resultCountBeforeCurrentPage`
    // 表达的是「本页比搜索前多出了结果」，不是「本页有结果」。第 2 页若全是重复书，
    // 上游判 false（不再有下一页），本地只判 length>0 会误判成还有下一页。
    const hasNewPageResults = results.length > this.resultCountBeforePage;
    // 上游 `:669-715 handleSearchEvent(Finished)`：hasMore 由「有新增结果 + 支持下一页 + 未到上限」共同决定。
    const exactShouldStop = this.state.exactMatch &&
      results.length < EXACT_SEARCH_SINGLE_PAGE_RESULT_THRESHOLD && page === 1;
    const more = outcome.supportsNextPage && hasNewPageResults &&
      !outcome.resultLimitReached && !exactShouldStop;
    this.patch((next: SearchUiState) => {
      next.results = results;
      next.isSearching = false;
      next.processedSources = outcome.sourceFinished;
      next.totalSources = outcome.sourceTotal;
      // 手动停止时不动 hasMore：上游 `stopSearch` 是 `searchJob?.cancel()`，协程被取消后
      // Finished 事件根本不发，hasMore 保持取消前的值。本地 `SearchBooksUseCase.search`
      // 用返回值 `cancelled` 表达取消、仍会走到这里，若不跳过就会把 hasMore 覆盖成 false，
      // FAB 随之消失（它的显示条件依赖 hasMore），用户再也点不到「开始」继续加载。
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
    // 完成时不再吸顶：上游 `:286-292` 的条件含 `isSearching`，此刻它已是 false。
    // 吸顶只发生在上面进度回调里（边搜边出的过程中）。
  }

  /** 加载下一页（上游 `loadMore` :621-635）。 */
  private loadMore(): void {
    if (this.state.committedQuery.length === 0) { return; }
    if (this.state.isSearching) { return; }
    if (!this.state.hasMore) { return; }
    this.currentSearchPage += 1;
    this.startSearch(this.state.committedQuery, this.currentSearchPage);
  }

  private stopSearch(): void {
    this.stopFlag = true;
    this.patch((next: SearchUiState) => {
      // 上游 `SearchViewModel.kt:717-727 stopSearch(manualStop = true)` 只改这两项：
      // `isSearching = false` 与 `isManualStop = manualStop || it.isManualStop`。
      // **不能动 hasMore**——它表达的是「还有下一页可取」，与「这次搜索是否被手动停掉」
      // 是两件事。上游 FAB 的显示条件 `:392 showFab = isSearching || (committedQuery
      // .isNotBlank() && hasMore)` 正是靠 hasMore 在停止后仍为真，才把按钮从 Stop 换成
      // PlayArrow「开始」，让用户能继续加载下一页。这里若一并置 false，FAB 会直接消失，
      // 用户再也点不到「开始」。
      next.isManualStop = true;
      next.isSearching = false;
    });
  }

  private clearResults(): void {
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
   * 吸顶状态机，逐字对齐上游 `SearchScreen.kt:271-281`：
   *
   * ```kotlin
   * if (index == 0 && offset == 0) keepResultsPinnedToTop = true
   * else if (isScrollInProgress) keepResultsPinnedToTop = false
   * ```
   *
   * 只在这两条上改变状态：滚回最顶恢复吸顶，其余滚动一律取消吸顶。
   * 取消之后即使结果还在陆续到达，也不会再把列表拽回顶部。
   */
  private updatePinState(firstIndex: number, offset: number, scrolling: boolean): void {
    if (firstIndex === 0 && offset === 0) {
      this.keepResultsPinnedToTop = true;
    } else if (scrolling) {
      this.keepResultsPinnedToTop = false;
    }
  }

  /** 滚回顶部。上游 `listState.scrollToItem(0)` 是瞬时定位、无动画，这里同步不带动画。 */
  private scrollResultsToTop(): void {
    if (this.isSourceGroupedMode()) {
      this.groupedScroller.scrollToIndex(0, false);
    } else {
      this.flatScroller.scrollToIndex(0, false);
    }
  }

  /**
   * 读滚动偏移。
   *
   * `Scroller.currentOffset()` 在 Scroller 未绑定组件时**返回 undefined**（`scroll.d.ts:443-466`
   * 的 NOTE 原文：「If Scroller is not bound to a component, this API returns undefined, which is
   * not declared in the API」）。`aboutToDisappear` 阶段 List 已销毁、Scroller 已解绑，
   * 直接取 `.yOffset` 会抛 `TypeError: Cannot read property yOffset of undefined`，
   * 把整个页面带崩（实测 `jscrash-io.legado.harmony-...log` 栈顶就是这里）。
   * 上游 Compose 的 `listState.firstVisibleItemScrollOffset` 不存在这个坑，所以必须本地兜住。
   */
  private currentScrollOffset(scroller: Scroller): number {
    const offset: OffsetResult | undefined = scroller.currentOffset();
    if (offset === undefined || offset === null) { return 0; }
    return offset.yOffset;
  }

  /** 滚动位置保存（上游 `SaveScrollState`）。 */
  private saveScrollState(): void {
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

  private flatFirstIndex: number = 0;
  /** 平铺结果列表的数据源（`LazyForEach` 用，见 `SearchResultDataSource`）。 */
  private resultData: SearchResultDataSource = new SearchResultDataSource();
  private groupedFirstIndex: number = 0;

  /** 进页恢复滚动（上游 `:252-259`）。 */
  private restoreScrollState(): void {
    const index = this.state.savedScrollIndex;
    const offset = this.state.savedScrollOffset;
    if (index <= 0 && offset <= 0) { return; }
    if (this.isSourceGroupedMode()) {
      this.groupedScroller.scrollToIndex(index, false, ScrollAlign.START);
    } else {
      this.flatScroller.scrollToIndex(index, false, ScrollAlign.START);
    }
    this.patch((next: SearchUiState) => {
      next.savedScrollIndex = 0;
      next.savedScrollOffset = 0;
    });
  }

  // ───────────────────────── Effect ─────────────────────────

  /** 三类 Effect 的统一出口（上游 `SearchEffect`）。 */
  private emitEffect(effect: SearchEffect): void {
    if (effect.kind === 'OpenBookInfo') {
      // 上游 SearchEffect.OpenBookInfo（SearchContract.kt:161-168）只有 name/author/bookUrl/origin/
      // coverPath/sharedCoverKey 六个字段，**没有 tocUrl**。本地曾把 tocUrl 填成 bookUrl，导致
      // 详情页「tocUrl 为空才先取详情」的判据（上游 BookInfoViewModel.kt:1253）永远不成立，
      // 详情字段（简介/章节数/最新章）全空。这里必须留空，交给详情页去补。
      const item: SearchBookItem = {
        bookUrl: effect.bookUrl, origin: effect.origin, originName: '', name: effect.name,
        author: effect.author, kind: '', coverUrl: effect.coverPath, intro: '',
        lastChapter: '', wordCount: '', updateTime: '', tocUrl: ''
      };
      this.onOpenBookInfo(item, effect.sharedCoverKey);
      return;
    }
    if (effect.kind === 'OpenSourceManage') {
      this.onOpenSourceManage();
      return;
    }
    this.onMessage(effect.message);
  }

  // ───────────────────────── 45 类 Intent ─────────────────────────

  private onIntent(intent: SearchIntent): void {
    switch (intent.kind) {
      case 'Initialize':
        this.refreshHints();
        this.applyScope(intent.scopeRaw);
        break;
      case 'UpdateQuery':
        this.updateQuery(intent.query, intent.showSuggestions === undefined ? true : intent.showSuggestions);
        break;
      case 'SubmitSearch':
        this.submitSearch(this.queryInput);
        break;
      case 'LoadMore':
        this.loadMore();
        break;
      case 'StopSearch':
        this.stopSearch();
        break;
      case 'ClearSearchResults':
        this.clearResults();
        break;
      case 'PauseEngine':
        // 上游 `SearchViewModel.kt:170-173`：先记下「离开时确实在搜」，再挂起派发。
        this.wasSearching = this.wasSearching || this.state.isSearching;
        this.searchControl.pause();
        break;
      case 'ResumeEngine':
        // 上游 `SearchViewModel.kt:175-184`：恢复派发；若离开时正在搜且已没有活跃任务
        // （页面销毁导致 job 结束），就从当前页续跑一次。
        this.searchControl.resume();
        if (this.wasSearching) {
          if (this.state.committedQuery.length > 0 && !this.state.isSearching) {
            this.startSearch(this.state.committedQuery, this.currentSearchPage);
          }
          this.wasSearching = false;
        }
        break;
      case 'UseHistoryKeyword':
        this.useHistoryKeyword(intent.keyword);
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
        void this.deleteHistory(intent.keyword);
        break;
      case 'SetClearHistoryDialogVisible':
        this.patch((next: SearchUiState) => { next.showClearHistoryDialog = intent.visible; });
        break;
      case 'ConfirmClearHistory':
        void this.clearHistory();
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
        void this.persistLayoutMode(intent.mode);
        break;
      case 'ToggleSourceType':
        this.toggleSourceType(intent.type);
        break;
      case 'ClearAllSourceTypes':
        this.clearAllSourceTypes();
        break;
      case 'SelectAllScope':
        this.applyScopeSelection([], [], false);
        break;
      case 'ApplyScopeSelection':
        this.applyScopeSelection(intent.groupNames, this.choicesOf(intent.sources), intent.isSourceScope);
        break;
      case 'ToggleScopeGroup':
        this.toggleScopeGroup(intent.groupName);
        break;
      case 'ToggleScopeSource':
        this.toggleScopeSource(intent.source);
        break;
      case 'RemoveScopeItem':
        this.removeScopeItem(intent.scopeName);
        break;
      case 'SetMatchMode':
        this.patch((next: SearchUiState) => { next.exactMatch = intent.mode === 1; });
        void this.persistMatchMode(intent.mode === 1);
        if (this.state.committedQuery.length > 0) {
          this.startSearch(this.state.committedQuery, 1);
        }
        break;
      case 'ConfirmEmptyScopeAction':
        void this.confirmEmptyScopeAction();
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
        void this.resolveBookshelfConflict(intent.existingBookUrl, intent.options ?? defaultMigrationOptions(), true);
        break;
      case 'MigrateBookshelfConflict':
        void this.resolveBookshelfConflict(intent.existingBookUrl, intent.options ?? defaultMigrationOptions(), false);
        break;
      default:
        break;
    }
  }

  /**
   * 输入变化：只改 `query` 与 `showSuggestions`（上游 `SearchViewModel.kt:559-577`）。
   *
   * `showSuggestions` 由调用方给：输入期传 true（`SearchContract.kt:102` 的默认值），
   * 提交搜索时传 false（`:583 submitSearch()` 内部那句）。上游从不在这里启动搜索 ——
   * 搜索只由 `SubmitSearch` intent 触发。
   */
  private updateQuery(query: string, showSuggestions: boolean = true): void {
    this.queryInput = query;
    this.patch((next: SearchUiState) => {
      next.query = query;
      next.showSuggestions = showSuggestions;
    });
    // 上游提示区由 `queryFlow` 直接驱动（不经防抖），输入一变就重算。
    this.refreshHints();
    // 输入期**不启动搜索**：上游 `SearchScreen.kt:188-198` 的 200ms 防抖发的是
    // `SearchIntent.UpdateQuery`（默认 `showSuggestions = true`，见 `SearchContract.kt:102`），
    // 它只写 query / showSuggestions；搜索由 `SearchScreen.kt:292-302 submitSearch()`
    // 发 `SubmitSearch` 触发（输入法搜索键 / 点历史词 / 点书架命中项）。
    //
    // 早先这里直接调 `submitSearch(trimmed)`，等于边打字边搜，每停顿一次就重置结果并吸顶，
    // 观感就是「搜索状态不稳、反复跳」。
    //
    // 上游那个防抖是为了把 `queryInput`（Compose 本地状态）延迟写进 `queryFlow`；
    // 本地 `updateQuery` 是同步调用、`refreshHints()` 就在上面，提示区已经即时更新，
    // 所以不再需要定时器，`ignoreNextDebouncedQuery` 一并退场。
    if (query.trim().length === 0) {
      this.clearResults();
    }
  }

  private useHistoryKeyword(keyword: string): void {
    this.queryInput = keyword;
    this.patch((next: SearchUiState) => { next.query = keyword; });
    this.submitSearch(keyword);
  }

  private async deleteHistory(keyword: string): Promise<void> {
    try {
      await appContainer().searchKeyword.deleteKeyword(getContext(this), keyword);
      await this.loadHistory();
    } catch (error) {
      console.error(`搜索历史删除失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  private async clearHistory(): Promise<void> {
    try {
      await appContainer().searchKeyword.clearAll(getContext(this));
      await this.loadHistory();
    } catch (error) {
      console.error(`搜索历史清空失败：${error instanceof Error ? error.message : String(error)}`);
    }
    this.patch((next: SearchUiState) => { next.showClearHistoryDialog = false; });
  }

  private openSearchBook(book: SearchBookItem | undefined, sharedCoverKey: string): void {
    if (book === undefined) { return; }
    this.emitEffect(openBookInfoEffect(book, sharedCoverKey));
  }

  private openBookshelfBook(book: Book | undefined): void {
    if (book === undefined) { return; }
    this.onOpenBookshelfBook(book);
  }

  // ───────────────────────── 加入书架与冲突 ─────────────────────────

  private async requestAddToShelf(book: SearchBookItem | undefined): Promise<void> {
    if (book === undefined) { return; }
    try {
      const copies = await this.onAddToShelf(book);
      if (copies.length > 0) {
        const conflict: BookshelfConflict = new BookshelfConflict();
        conflict.incoming = this.summaryOf(book);
        conflict.candidates = copies;
        this.patch((next: SearchUiState) => { next.bookshelfConflict = conflict; });
        return;
      }
      this.emitEffect(showMessageEffect(Strings.get('book_added_to_shelf')));
    } catch (error) {
      this.emitEffect(showMessageEffect(`加入书架失败：${error instanceof Error ? error.message : String(error)}`));
    }
  }

  private summaryOf(book: SearchBookItem): ConflictBookSummary {
    const summary: ConflictBookSummary = new ConflictBookSummary();
    summary.bookUrl = book.bookUrl;
    summary.name = book.name;
    summary.author = book.author;
    summary.coverUrl = book.coverUrl;
    summary.origin = book.origin;
    summary.sourceName = book.originName;
    return summary;
  }

  private openBookshelfConflictBook(): void {
    const conflict = this.state.bookshelfConflict;
    if (conflict === undefined) { return; }
    this.patch((next: SearchUiState) => { next.bookshelfConflict = undefined; });
    const incoming = conflict.incoming;
    if (incoming !== undefined) {
      const item: SearchBookItem = {
        bookUrl: incoming.bookUrl, origin: incoming.origin, originName: incoming.sourceName,
        name: incoming.name, author: incoming.author, kind: '',
        coverUrl: incoming.coverUrl ?? '', intro: '', lastChapter: '', wordCount: '',
        // 同上：上游 OpenBookInfo 不带 tocUrl，留空让详情页补。
        updateTime: '', tocUrl: ''
      };
      this.emitEffect(openBookInfoEffect(item, ''));
    }
  }

  private async resolveBookshelfConflict(existingBookUrl: string, options: ChangeSourceMigrationOptions,
    coexist: boolean): Promise<void> {
    const conflict = this.state.bookshelfConflict;
    if (conflict === undefined) { return; }
    this.patch((next: SearchUiState) => { next.isResolvingBookshelfConflict = true; });
    try {
      const failure = await this.onResolveShelfConflict(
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
      this.emitEffect(showMessageEffect(`处理书架冲突出错\n${error instanceof Error ? error.message : String(error)}`));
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

  private openContentQuality(): void {
    this.patchContentQuality((quality: ContentQualityUiState) => { quality.showSheet = true; });
    this.patch((next: SearchUiState) => { next.showSettingsSheet = false; });
  }

  private closeContentQuality(): void {
    this.patchContentQuality((quality: ContentQualityUiState) => { quality.showSheet = false; });
  }

  /** 上游 `startContentQuality` :761-818：关键词按分隔符拆开去重，跳过字数兜底 300。 */
  private async startContentQuality(): Promise<void> {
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

  private toggleSourceType(type: number): void {
    const selected = this.state.selectedSourceTypes.slice();
    const index = selected.indexOf(type);
    if (index >= 0) {
      selected.splice(index, 1);
    } else {
      selected.push(type);
    }
    this.patch((next: SearchUiState) => { next.selectedSourceTypes = selected; });
  }

  private clearAllSourceTypes(): void {
    this.patch((next: SearchUiState) => { next.selectedSourceTypes = []; });
  }

  private choicesOf(sources: BookSource[]): ScopeSourceChoice[] {
    const choices: ScopeSourceChoice[] = [];
    for (const source of sources) {
      choices.push({ name: source.bookSourceName, url: source.bookSourceUrl });
    }
    return choices;
  }

  /** 上游 `toggleScopeGroup` :833-847：切到组范围并清空源范围。 */
  private toggleScopeGroup(groupName: string): void {
    const groups = this.state.enabledGroups.slice();
    const index = groups.indexOf(groupName);
    if (index >= 0) {
      groups.splice(index, 1);
    } else {
      groups.push(groupName);
    }
    const raw = encodeGroups(groups);
    this.applyScopeSelection(groups, [], false);
  }

  /** 上游 `toggleScopeSource` :849-873：切到源范围并清空组范围。 */
  private toggleScopeSource(source: BookSource | undefined): void {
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
    this.applyScopeSelection([], choices, true);
  }

  private removeScopeItem(scopeName: string): void {
    const currentRaw = this.state.isSourceScope
      ? encodeSources(this.choicesOf(this.state.enabledSources.filter((source: BookSource) =>
        this.state.selectedScopeSourceUrls.includes(source.bookSourceUrl))))
      : encodeGroups(this.state.enabledGroups);
    const nextRaw = scopeRemove(currentRaw, scopeName);
    this.applyScopeSelection(scopeGroupNames(nextRaw),
      this.choicesOf(this.state.enabledSources.filter((source: BookSource) =>
        scopeSourceUrls(nextRaw).includes(source.bookSourceUrl))), scopeIsSource(nextRaw));
  }

  /** 上游 `handleEmptyScopeActionConfirmed` :875-893：切全部分组，或关掉精准搜索。 */
  private async confirmEmptyScopeAction(): Promise<void> {
    const action = this.state.emptyScopeAction;
    if (action === undefined) { return; }
    this.patch((next: SearchUiState) => { next.emptyScopeAction = undefined; });
    if (action.wasExactMatch) {
      this.patch((next: SearchUiState) => { next.exactMatch = false; });
      void this.persistMatchMode(false);
      if (this.state.committedQuery.length > 0) {
        this.startSearch(this.state.committedQuery, 1);
      }
      return;
    }
    this.applyScopeSelection([], [], false);
  }

  // ───────────────────────── 展开书源 ─────────────────────────

  /** 上游 `ExpandSource(origin, sourceName)`：打开面板并取第 1 页。 */
  private async expandSource(origin: string): Promise<void> {
    console.error(`[T8DBG] expandSource origin=${origin}`);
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

  /**
   * 上游 `loadExpandedSourcePage` :1005-1034：用同一个关键词在该源上再取一页。
   * 本地 `SearchBooksUseCase.search` 是多源的，这里用单源搜索（`BookSourceRuntime.searchOne`）。
   */
  private async loadExpandedSourcePage(): Promise<void> {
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

  // ───────────────────────── 按来源分组 ─────────────────────────

  private sourceGroups(): SourceGroup[] {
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

  // ───────────────────────── 顶栏 ─────────────────────────

  /**
   * 顶栏折叠：按滚动偏移算连续进度，对齐 M3 `collapsedFraction = heightOffset / heightOffsetLimit`
   * （androidx AppBar.kt:2106-2110）。上游由 nestedScroll 直接驱动 heightOffset，
   * 这里拿 ArkUI 的 Scroll 偏移折算：滚过下行（展开标题区）的全部高度即视为完全收起。
   * 不再用固定阈值滞回 —— 上游没有阈值，折叠量就是偏移量除以展开高度。
   */
  private updateHeader(offset: number): void {
    const limit = this.collapsedHeaderLimit();
    const next = limit > 0 ? Math.min(1, Math.max(0, offset / limit)) : (offset > 0 ? 1 : 0);
    if (Math.abs(next - this.headerFraction) > 0.001) {
      this.headerFraction = next;
    }
    // 布尔折叠仍保留：其它依赖 collapsed 的判定（无障碍、点击区）继续可用。
    const shouldCollapse = offset > limit * 0.5;
    if (shouldCollapse !== this.collapsedHeader) {
      this.collapsedHeader = shouldCollapse;
    }
  }

  /**
   * 折叠分母：展开高与收起高的差（对齐 M3 `expansion = largeTitlePlaceable.height - collapsedHeight`，
   * miuix `TopAppBar.kt` 布局段）。搜索页无副标题，展开高 112，收起高 64，分母 48。
   */
  private collapsedHeaderLimit(): number {
    const expanded = this.subtitleVisible()
      ? TOP_BAR_EXPANDED_HEIGHT_SUBTITLE
      : TOP_BAR_EXPANDED_HEIGHT;
    return expanded - TOP_BAR_COLLAPSED_HEIGHT;
  }

  /**
   * 顶栏是否有副标题。上游 `SearchScreen.kt:308-310` 的副标题就是 `downloadSummary` 之类，
   * 搜索页把「结果 N / 进度 x/y」放进了浮动摘要卡而不是顶栏副标题，故此处恒为 false；
   * 保留方法是为了让分母与 `AppTopBar` 的 `expandedHeight()` 用同一判据。
   */
  private subtitleVisible(): boolean {
    return false;
  }

  /** 打开面板前先收焦点与软键盘（上游 `:328-329` / `:351-352`）。 */
  private hideKeyboard(): void {
    try {
      this.getUIContext().getFocusController().clearFocus();
    } catch (error) {
      console.error(`收键盘失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  @Builder
  private navSlot() {
    TopBarBackButton({ onSelect: () => { this.onBack(); } })
  }

  /**
   * 顶栏三动作（上游 `:312-391`）：设置 / 精准 / 筛选。
   * 上游用 `TopBarAnimatedActionButton(checked=...)`，本地 `TopBarButton` 没有 checked，
   * 选中态一律用 `tint` 表达（与 ExploreShowPage 的既有做法一致）。
   */
  @Builder
  private topActions() {
    TopBarButton({
      icon: 'settings',
      showDivider: false,
      tint: (this.isSourceGroupedMode() || this.state.selectedSourceTypes.length > 0)
        ? this.themeColorAccent : '',
      accessibilityLabel: Strings.get('setting'),
      onSelect: () => {
        this.hideKeyboard();
        const intent = this.intentOf('SetSettingsSheetVisible');
        intent.visible = true;
        this.onIntent(intent);
      }
    })
    TopBarButton({
      icon: this.state.exactMatch ? 'searchPrecisionOn' : 'searchPrecisionOff',
      tint: this.state.exactMatch ? this.themeColorAccent : '',
      accessibilityLabel: Strings.get('precision_search'),
      onSelect: () => {
        this.hideKeyboard();
        const intent = this.intentOf('SetMatchMode');
        intent.mode = this.state.exactMatch ? 0 : 1;
        this.onIntent(intent);
      }
    })
    TopBarButton({
      icon: 'profileFilterAlt',
      tint: !this.state.isAllScope ? this.themeColorAccent : '',
      accessibilityLabel: Strings.get('screen'),
      onSelect: () => {
        this.hideKeyboard();
        const intent = this.intentOf('SetScopeSheetVisible');
        intent.visible = true;
        this.onIntent(intent);
      }
    })
  }

  // ───────────────────────── 计数卡（上游 SearchFloatingSummary） ─────────────────────────

  @Builder
  private floatingSummary() {
    Row() {
      if (this.showResultCountCard()) {
        Text(this.resultCountText())
          .fontSize(LABEL_SMALL)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorOnCardContainer)
      }
      if (this.showSourceProgressCard()) {
        Text(this.sourceProgressText())
          .fontSize(LABEL_SMALL)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorOnCardContainer)
      }
    }
    .padding({ left: SPACE_12, right: SPACE_12, top: SPACE_8, bottom: SPACE_8 })
    .backgroundColor(this.themeColorSurfaceContainer)
    .borderRadius(16)
  }

  // ───────────────────────── 建议面板 ─────────────────────────

  @Builder
  private suggestionPanel() {
    List({ space: SPACE_4 }) {
      // 书架提示：图标 + 标题。整段只在有命中时出现 —— 上游 `SearchScreen.kt:957-1058`
      // 是 `if (visibleHints.isNotEmpty()) { …标题行… items(visibleHints) }`，
      // 关键词为空时 `visibleHints` 是空表，默认态只剩「搜索历史」。
      if (this.state.bookshelfHints.length > 0) {
        ListItem() {
          Row({ space: SPACE_8 }) {
            AppGlyph({ name: 'book', glyphSize: 18, tint: this.themeColorTextSecondary })
            Text(Strings.get('bookshelf'))
              .fontSize(TITLE_SMALL)
              .fontColor(this.themeColorTextSecondary)
              .layoutWeight(1)
          }
          .width('100%')
          .padding({ left: SPACE_16, right: SPACE_16, top: SPACE_12, bottom: SPACE_8 })
        }
      }
      ForEach(this.state.bookshelfHints, (hint: SearchShelfHint) => {
        ListItem() {
          SelectionItemCard({
            title: hint.name,
            subtitle: hint.author,
            inSelectionMode: false,
            onToggleSelection: () => {
              const book = this.books.find((candidate: Book) =>
                (candidate.contentPath ?? candidate.id) === hint.bookUrl);
              if (book !== undefined) { this.onOpenBookshelfBook(book); }
            }
          })
        }
        .padding({ left: SPACE_16, right: SPACE_16 })
      }, (hint: SearchShelfHint) => hint.bookUrl)

      // 历史：图标 + 标题 + 「清除所有」。
      ListItem() {
        Row({ space: SPACE_8 }) {
          AppGlyph({ name: 'profileHistory', glyphSize: 18, tint: this.themeColorTextSecondary })
          Text('搜索历史')
            .fontSize(TITLE_SMALL)
            .fontColor(this.themeColorTextSecondary)
            .layoutWeight(1)
          if (this.state.history.length > 0) {
            Text(Strings.get('clear_all'))
              .fontSize(LABEL_MEDIUM)
              .fontColor(this.themeColorAccent)
              .padding({ left: SPACE_8, right: SPACE_8, top: SPACE_4, bottom: SPACE_4 })
              .onClick(() => {
                const intent = this.intentOf('SetClearHistoryDialogVisible');
                intent.visible = true;
                this.onIntent(intent);
              })
          }
        }
        .width('100%')
        .padding({ left: SPACE_16, right: SPACE_16, top: SPACE_16, bottom: SPACE_8 })
      }
      if (this.state.history.length === 0) {
        ListItem() {
          Text(Strings.get('search_empty'))
            .fontSize(BODY_SMALL)
            .fontColor(this.themeColorTextTertiary)
            .width('100%')
            .textAlign(TextAlign.Center)
            .padding({ top: SPACE_12, bottom: SPACE_12 })
        }
      }
      ForEach(this.state.history, (keyword: SearchKeyword) => {
        ListItem() {
          SelectionItemCard({
            title: keyword.word,
            inSelectionMode: false,
            hasTrailingAction: true,
            onToggleSelection: () => {
              const intent = this.intentOf('UseHistoryKeyword');
              intent.keyword = keyword.word;
              this.onIntent(intent);
            },
            trailingAction: () => { this.historyDeleteSlot(keyword.word) }
          })
        }
        .padding({ left: SPACE_16, right: SPACE_16 })
      }, (keyword: SearchKeyword) => keyword.word)
    }
    .width('100%')
    .layoutWeight(1)
    .padding({ bottom: SPACE_16 })
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
  }

  @Builder
  private historyDeleteSlot(word: string) {
    SmallPlainIconButton({
      icon: 'profileClose',
      iconSize: 18,
      label: '删除',
      onSelect: () => {
        const intent = this.intentOf('DeleteHistory');
        intent.keyword = word;
        this.onIntent(intent);
      }
    })
  }

  // ───────────────────────── 结果区 ─────────────────────────

  /** 平铺布局（上游 `:531-587`）。 */
  @Builder
  private flatResults() {
    List({ space: FLAT_ITEM_GAP, scroller: this.flatScroller }) {
      LazyForEach(this.resultData, (entry: SearchResultItemUi, index: number) => {
        ListItem() {
          SearchBookListItem({
            item: entry.book,
            shelfState: entry.shelfState,
            sourceCount: entry.originCount,
            qualityMasked: this.isQualityMasked(entry.book),
            adaptCoverAspectRatio: true,
            coverSettings: this.coverSettings,
            isNight: this.isNight,
            sharedKey: bookCoverSharedElementKey(entry.book.bookUrl, `search:${entry.book.origin}`),
            onSelect: () => {
              if (this.isQualityMasked(entry.book)) { return; }
              const intent = this.intentOf('OpenSearchBook');
              intent.book = entry.book;
              intent.sharedCoverKey = bookCoverSharedElementKey(entry.book.bookUrl, `search:${entry.book.origin}`);
              this.onIntent(intent);
            },
            onLongPress: () => { this.openPreview(entry.book); }
          })
        }
        .padding({ left: SPACE_16, right: SPACE_16 })
        .onAppear(() => {
          if (this.readyToLoad() && this.shouldLoadMore(index, this.state.results.length)) {
            this.onIntent(this.intentOf('LoadMore'));
          }
        })
      }, (entry: SearchResultItemUi) => `${entry.book.origin}:${entry.book.bookUrl}`)
      ListItem() {
        this.footerSlot(true)
      }
      .width('100%')
    }
    .width('100%')
    .layoutWeight(1)
    .padding({ top: RESULT_LIST_TOP_PADDING, bottom: RESULT_LIST_BOTTOM_PADDING })
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
    .cachedCount(4)
    .onDidScroll(() => {
      const offset = this.currentScrollOffset(this.flatScroller);
      this.updateHeader(offset);
      this.updatePinState(this.flatFirstIndex, offset, true);
    })
    .onScrollIndex((first: number, _last: number) => { this.flatFirstIndex = first; })
    .onAppear(() => { this.restoreScrollState(); })
  }

  /** 分组布局（上游 `:476-529`）：每个源一段横向卡片列表。 */
  @Builder
  private groupedResults() {
    List({ space: GROUPED_ITEM_GAP, scroller: this.groupedScroller }) {
      ForEach(this.sourceGroups(), (group: SourceGroup, groupIndex: number) => {
        ListItem() {
          this.sourceSection(group, groupIndex)
        }
        .width('100%')
      }, (group: SourceGroup) => `header_${group.origin}`)
      ListItem() {
        this.footerSlot(true)
      }
      .width('100%')
    }
    .width('100%')
    .layoutWeight(1)
    .padding({ top: RESULT_LIST_TOP_PADDING, bottom: RESULT_LIST_BOTTOM_PADDING })
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
    .onDidScroll(() => {
      const offset = this.currentScrollOffset(this.groupedScroller);
      this.updateHeader(offset);
      this.updatePinState(this.groupedFirstIndex, offset, true);
    })
    .onScrollIndex((first: number, _last: number) => { this.groupedFirstIndex = first; })
    .onAppear(() => { this.restoreScrollState(); })
  }

  /** 上游 `SearchSourceSection`：标题行（源名 + 计数卡 + 查看全部）+ 横向 100vp 网格卡。 */
  @Builder
  private sourceSection(group: SourceGroup, groupIndex: number) {
    Column() {
      Row() {
        Text(group.sourceName)
          .fontSize(TITLE_SMALL)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.themeColorTextPrimary)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(`${group.items.length}`)
          .fontSize(LABEL_SMALL)
          .fontColor(this.themeColorTextSecondary)
          .padding({ left: SPACE_4, right: SPACE_4, top: 1, bottom: 1 })
          .backgroundColor(this.themeColorSurfaceContainer)
          .borderRadius(4)
          .margin({ left: SPACE_12 })
        Blank()
        Row({ space: SPACE_4 }) {
          Text('全部显示')
            .fontSize(LABEL_SMALL)
            .fontColor(this.themeColorOnSecondaryContainer)
          AppGlyph({ name: 'arrowForward', glyphSize: 14, tint: this.themeColorOnSecondaryContainer })
        }
        .padding({ left: SPACE_12, right: SPACE_12, top: SPACE_4, bottom: SPACE_4 })
        .backgroundColor(this.themeColorSecondaryContainer)
        .borderRadius(20)
        .onClick(() => {
          const intent = this.intentOf('ExpandSource');
          intent.key = group.origin;
          this.onIntent(intent);
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
      .padding({ left: SPACE_16, right: SPACE_16, top: SPACE_8, bottom: SPACE_8 })

      List({ space: SOURCE_SECTION_GAP }) {
        ForEach(group.items, (entry: SearchResultItemUi, index: number) => {
          ListItem() {
            SearchBookGridItem({
              item: entry.book,
              shelfState: entry.shelfState,
              qualityMasked: this.isQualityMasked(entry.book),
              coverSettings: this.coverSettings,
              isNight: this.isNight,
              sharedKey: bookCoverSharedElementKey(entry.book.bookUrl,
                `search_source:${groupIndex}:${index}`),
              onSelect: () => {
                if (this.isQualityMasked(entry.book)) { return; }
                const intent = this.intentOf('OpenSearchBook');
                intent.book = entry.book;
                intent.sharedCoverKey = bookCoverSharedElementKey(entry.book.bookUrl,
                  `search_source:${groupIndex}:${index}`);
                this.onIntent(intent);
              },
              onLongPress: () => { this.openPreview(entry.book); }
            })
          }
          .width(SOURCE_SECTION_ITEM_WIDTH)
        }, (entry: SearchResultItemUi) => `${entry.book.origin}:${entry.book.bookUrl}`)
      }
      .listDirection(Axis.Horizontal)
      .width('100%')
      .height(this.sectionListHeight())
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .fadingEdge(true)
      .contentStartOffset(SPACE_16)
      .contentEndOffset(SPACE_16)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  /** 横向卡片区高度：100vp 宽 5:7 封面 + 两行标题。 */
  private sectionListHeight(): number {
    return Math.round(SOURCE_SECTION_ITEM_WIDTH * 7 / 5) + 52;
  }

  /** 尾部三态（上游 `SearchResultFooter` :1062-1111）。 */
  @Builder
  private footerSlot(hasResult: boolean) {
    Column() {
      if (this.state.isSearching) {
        Row({ space: SPACE_8 }) {
          LoadingProgress().width(18).height(18).color(this.themeColorAccent)
          Text('加载中…')
            .fontSize(LABEL_MEDIUM)
            .fontColor(this.themeColorTextTertiary)
        }
        .justifyContent(FlexAlign.Center)
      } else if (!hasResult && this.state.committedQuery.length > 0) {
        Text(Strings.get('search_empty'))
          .fontSize(BODY_SMALL)
          .fontColor(this.themeColorTextTertiary)
      } else if (this.state.hasMore) {
        Text(Strings.get('search_has_more'))
          .fontSize(BODY_SMALL)
          .fontColor(this.themeColorTextTertiary)
      } else {
        Text(Strings.get('search_empty'))
          .fontSize(BODY_SMALL)
          .fontColor(this.themeColorTextTertiary)
      }
    }
    .width('100%')
    .padding({ top: SPACE_24, bottom: SPACE_24 })
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }

  // ───────────────────────── 预览 ─────────────────────────

  @State previewVisible: boolean = false;
  @State previewBook: SearchBookItem = EMPTY_SEARCH_BOOK;
  @State previewSharedKey: string = '';

  private openPreview(book: SearchBookItem): void {
    this.previewBook = book;
    this.previewSharedKey = bookCoverSharedElementKey(book.bookUrl, `search:${book.origin}`);
    this.previewVisible = true;
  }

  // ───────────────────────── Sheet 内容 ─────────────────────────

  @Builder
  private sheetContent() {
    if (this.state.contentQuality.showSheet) {
      ContentQualitySheet({
        chapterSpec: this.state.contentQuality.chapterSpec,
        keywords: this.state.contentQuality.keywords,
        skipHeadChars: this.state.contentQuality.skipHeadChars,
        isRunning: this.state.contentQuality.isRunning,
        stage: this.contentQualityStageOf(),
        processedBooks: this.state.contentQuality.processedBooks,
        totalBooks: this.state.contentQuality.totalBooks,
        currentBookName: this.state.contentQuality.currentBookName,
        resultCount: this.state.contentQuality.results.size,
        excludedCount: this.excludedCountOf(),
        onChapterSpecChange: (value: string) => {
          const intent = this.intentOf('UpdateContentQualityChapterSpec');
          intent.value = value;
          this.onIntent(intent);
        },
        onKeywordsChange: (value: string) => {
          const intent = this.intentOf('UpdateContentQualityKeywords');
          intent.value = value;
          this.onIntent(intent);
        },
        onSkipHeadCharsChange: (value: string) => {
          const intent = this.intentOf('UpdateContentQualitySkipHeadChars');
          intent.value = value;
          this.onIntent(intent);
        },
        onStart: () => { this.onIntent(this.intentOf('StartContentQuality')); },
        onDismissRequest: () => { this.onIntent(this.intentOf('CloseContentQuality')); }
      })
    } else if (this.state.showScopeSheet) {
      ScopeSelectSheet({
        initialIsAll: this.state.isAllScope,
        initialIsSourceScope: this.state.isSourceScope,
        initialGroupNames: this.state.enabledGroups,
        initialSourceUrls: this.state.selectedScopeSourceUrls,
        groups: this.enabledGroupNames(),
        sources: this.choicesOf(this.state.enabledSources),
        onOpenSourceManage: () => { this.onIntent(this.intentOf('OpenSourceManage')); },
        onApplyScope: (selection: ScopeSelection) => {
          const intent = this.intentOf('ApplyScopeSelection');
          intent.groupNames = selection.groupNames;
          intent.isSourceScope = selection.isSourceScope;
          const picked: BookSource[] = [];
          for (const choice of selection.sources) {
            for (const source of this.state.enabledSources) {
              if (source.bookSourceUrl === choice.url) { picked.push(source); }
            }
          }
          intent.sources = picked;
          this.onIntent(intent);
        },
        onDismissRequest: () => {
          const intent = this.intentOf('SetScopeSheetVisible');
          intent.visible = false;
          this.onIntent(intent);
        }
      })
    } else if (this.state.showSettingsSheet) {
      SearchSettingsSheet({
        layoutMode: this.state.layoutMode,
        selectedSourceTypes: this.state.selectedSourceTypes,
        onLayoutModeChange: (mode: number) => {
          const intent = this.intentOf('SetLayoutMode');
          intent.mode = mode;
          this.onIntent(intent);
        },
        onOpenContentQuality: () => { this.onIntent(this.intentOf('OpenContentQuality')); },
        onToggleSourceType: (type: number) => {
          const intent = this.intentOf('ToggleSourceType');
          intent.type = type;
          this.onIntent(intent);
        },
        onClearAllSourceTypes: () => { this.onIntent(this.intentOf('ClearAllSourceTypes')); }
      })
    } else if (this.state.showExpandedSource) {
      ExpandedSourceContent({
        sourceName: this.state.expandedSourceName,
        books: this.state.expandedSourceBooks,
        isLoading: this.state.expandedSourceLoading,
        isEnd: this.state.expandedSourceEnd,
        errorMsg: this.state.expandedSourceError,
        coverSettings: this.coverSettings,
        isNight: this.isNight,
        onLoadMore: () => { this.onIntent(this.intentOf('LoadMoreExpandedSource')); },
        onBookClick: (book: SearchBookItem) => {
          const intent = this.intentOf('OpenExpandedSourceBook');
          intent.book = book;
          this.onIntent(intent);
        },
        onBookLongClick: (book: SearchBookItem) => { this.openPreview(book); }
      })
    }
  }

  /** 范围选择面板要展示的分组名（只列非私密、可见的用户分组）。 */
  private enabledGroupNames(): string[] {
    const names: string[] = [];
    for (const group of this.groups) {
      if (group.groupId <= 0) { continue; }
      if (!group.show) { continue; }
      if (group.isPrivate) { continue; }
      names.push(group.groupName);
    }
    return names;
  }

  private sheetVisible(): boolean {
    return this.state.contentQuality.showSheet || this.state.showScopeSheet ||
      this.state.showSettingsSheet || this.state.showExpandedSource;
  }

  // ───────────────────────── 根布局 ─────────────────────────

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Column() {
        AppTopBar({
          title: '搜索',
          collapsed: this.collapsedHeader,
          collapseFraction: this.headerFraction,
          hasNavigation: true,
          navigationIcon: () => { this.navSlot() },
          actions: () => { this.topActions() }
        })

        Row() {
          SearchBar({
            query: this.state.query,
            placeholder: Strings.get('search_book_key'),
            showClear: this.state.query.length > 0,
            clearLabel: Strings.get('clear'),
            onQueryChange: (value: string) => {
              // 输入新关键词时顶栏回到完全展开（偏移量归零，连续进度也归零）。
              this.collapsedHeader = false;
              this.headerFraction = 0;
              const intent = this.intentOf('UpdateQuery');
              intent.query = value;
              this.onIntent(intent);
            },
            onSearch: (value: string) => { this.submitSearch(value); },
            onClear: () => {
              this.queryInput = '';
              const intent = this.intentOf('UpdateQuery');
              intent.query = '';
              this.onIntent(intent);
            }
          })
        }
        .width('100%')
        .padding({ left: SPACE_16, right: SPACE_16 })

        Stack({ alignContent: Alignment.Top }) {
          if (this.state.showSuggestions) {
            this.suggestionPanel()
          } else if (this.state.results.length === 0 && !this.state.isSearching) {
            Column() {
              this.footerSlot(false)
            }
            .width('100%')
            .layoutWeight(1)
            .justifyContent(FlexAlign.Center)
          } else if (this.isSourceGroupedMode()) {
            this.groupedResults()
          } else {
            this.flatResults()
          }

          // 顶部吸附计数卡（上游 `TopFloatingStickyItem`）。
          if (this.showResultCountCard() || this.showSourceProgressCard()) {
            Row() {
              this.floatingSummary()
            }
            .width('100%')
            .justifyContent(FlexAlign.Center)
            .padding({ top: FLOATING_SUMMARY_TOP })
            .hitTestBehavior(HitTestMode.Transparent)
          }
        }
        .width('100%')
        .layoutWeight(1)
      }
      .width('100%')
      .height('100%')
      .backgroundColor(this.themeAppBackground.length > 0
        ? Color.Transparent
        : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))

      // FAB：搜索中停止、空闲加载下一页。
      if (this.showFab()) {
        Row() {
          AppFab({
            icon: this.fabIconOf(),
            fabAccessibilityText: this.fabLabelOf(),
            onFabClick: () => {
              this.onIntent(this.intentOf(this.state.isSearching ? 'StopSearch' : 'LoadMore'));
            }
          })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.End)
        .alignItems(VerticalAlign.Bottom)
        .padding({ right: SPACE_16, bottom: 32 })
        .hitTestBehavior(HitTestMode.Transparent)
      }

      // 预览面板（上游 `SearchBookPreviewSheet`）。
      // 预览面板（上游 `SearchScreen.kt:1200-1207` 的 `SearchBookPreviewSheet`，
      // 上游由 `AppModalBottomSheet` 承载：遮罩在底层、面板贴底、面板自带 surface 底。
      // 本仓这里是自绘的，所以遮罩与面板必须用 `Stack` 叠放（`Column` 会把面板挤到
      // 遮罩下面且抢走高度），面板的 surface 底色也要自己补上。
      if (this.previewVisible) {
        Stack({ alignContent: Alignment.Bottom }) {
          Column()
            .width('100%')
            .height('100%')
            .backgroundColor('#99000000')
            .onClick(() => { this.previewVisible = false; })
            .accessibilityLevel('no')
          Column() {
            SearchBookPreviewSheet({
              item: this.previewBook,
              shelfState: this.shelfStateOf(this.previewBook),
              coverSettings: this.coverSettings,
              isNight: this.isNight,
              sharedKey: this.previewSharedKey,
              onOpenDetail: () => {
                this.previewVisible = false;
                const intent = this.intentOf('OpenSearchBook');
                intent.book = this.previewBook;
                intent.sharedCoverKey = this.previewSharedKey;
                this.onIntent(intent);
              },
              onAddToShelf: () => {
                this.previewVisible = false;
                const intent = this.intentOf('AddToShelf');
                intent.book = this.previewBook;
                this.onIntent(intent);
              }
            })
          }
          .width('100%')
          // 面板左右内边距由宿主提供（见 `SearchBookPreviewSheet` 末尾注释），
          // 底色对应上游 `AppModalBottomSheet` 的 `surfaceContainerLow`。
          .padding({ left: SPACE_16, right: SPACE_16, top: SPACE_16 })
          .backgroundColor(this.themeColorSurfaceContainerLow)
          .borderRadius({ topLeft: 28, topRight: 28 })
        }
        .width('100%')
        .height('100%')
      }

      // 冲突面板（上游 `BookshelfConflictSheet`）。
      if (this.state.bookshelfConflict !== undefined) {
        BookshelfConflictSheet({
          conflict: this.state.bookshelfConflict,
          isResolving: this.state.isResolvingBookshelfConflict,
          onDismissRequest: () => { this.onIntent(this.intentOf('DismissBookshelfConflict')); },
          onOpenExistingBook: (_summary: ConflictBookSummary) => {
            this.onIntent(this.intentOf('OpenBookshelfConflictBook'));
          },
          onCoexist: (existingBookUrl: string, options: ChangeSourceMigrationOptions) => {
            const intent = this.intentOf('CoexistWithBookshelfConflict');
            intent.existingBookUrl = existingBookUrl;
            intent.options = options;
            this.onIntent(intent);
          },
          onMigrate: (existingBookUrl: string, options: ChangeSourceMigrationOptions) => {
            const intent = this.intentOf('MigrateBookshelfConflict');
            intent.existingBookUrl = existingBookUrl;
            intent.options = options;
            this.onIntent(intent);
          }
        })
      }

      // 清空历史确认（上游 `AppAlertDialog(draw / sure_clear_search_history)`）。
      if (this.state.showClearHistoryDialog) {
        AppAlertDialog({
          title: Strings.get('draw'),
          text: Strings.get('sure_clear_search_history'),
          confirmText: '确认',
          dismissText: '取消',
          onConfirm: () => { this.onIntent(this.intentOf('ConfirmClearHistory')); },
          onDismiss: () => {
            const intent = this.intentOf('SetClearHistoryDialogVisible');
            intent.visible = false;
            this.onIntent(intent);
          }
        })
      }

      // 空范围提示（上游 `AppAlertDialog(emptyScopeAction)`）。
      if (this.state.emptyScopeAction !== undefined) {
        AppAlertDialog({
          title: Strings.get('draw'),
          text: this.emptyScopeText(),
          confirmText: '确认',
          dismissText: '取消',
          onConfirm: () => { this.onIntent(this.intentOf('ConfirmEmptyScopeAction')); },
          onDismiss: () => { this.onIntent(this.intentOf('DismissEmptyScopeAction')); }
        })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.themeAppBackground.length > 0
      ? Color.Transparent
      : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
    .bindSheet(this.sheetVisible(), this.sheetContent(), {
      // 展开源面板的内容是 `layoutWeight(1)` 的列表，高度必须由 Sheet 给定；
      // 若用 `FIT_CONTENT` 会形成「内容要高度、高度看内容」的循环，面板高度塌成 0
      // 而表现为「点了没反应」。上游 `ExpandedSourceSheet` 是整屏高的底部面板，
      // 这里对应 `LARGE`。范围选择面板固定 `MEDIUM`，其余内容自适应。
      height: this.state.showExpandedSource
        ? SheetSize.LARGE
        : (this.state.showScopeSheet ? SheetSize.MEDIUM : SheetSize.FIT_CONTENT),
      dragBar: true,
      showClose: false,
      backgroundColor: this.themeColorSurfaceTertiary,
      onDisappear: () => {
        this.patch((next: SearchUiState) => {
          next.showScopeSheet = false;
          next.showSettingsSheet = false;
          next.showExpandedSource = false;
          next.contentQuality = emptyContentQualityUiState();
        });
      }
    })
  }

  /** 空范围提示文案：精准搜索下问「是否关闭精准搜索」，否则问「是否切换到全部分组」。 */
  private emptyScopeText(): string {
    const action = this.state.emptyScopeAction;
    if (action === undefined) { return ''; }
    if (action.wasExactMatch) {
      return `${action.scopeDisplay}分组搜索结果为空，是否关闭精准搜索？`;
    }
    return `${action.scopeDisplay}分组搜索结果为空，是否切换到全部分组？`;
  }
}
