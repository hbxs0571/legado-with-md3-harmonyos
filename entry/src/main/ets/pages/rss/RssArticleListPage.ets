// RSS 文章列表页。
//
// 上游：`app/src/main/java/io/legado/app/ui/rss/article/RssSortScreen.kt`（440 行）
//     + `RssSortRouteScreen.kt`（192 行）+ `RssArticlesCompose.kt`（534 行）
//     + `RssArticlesViewModel.kt`（161 行）+ `RssSortViewModel.kt`（145 行）。
//
// 与上游的形态对应：
// - 顶栏：返回 + 标题（源名或搜索词）+ [搜索（源有 searchUrl 时）] + [更多]。
// - 分类 tab：`sortList.size > 1` 时才有，横向可滚。
// - 四种文章布局：列表 / 大卡 / 网格 / 瀑布，由源的 `articleStyle` 决定（0..3）。
// - 触底加载更多：阈值 `isPreload ? 5 : 3`（对齐上游 preloadThreshold）。
// - 空态、加载中、错误 + 重试。
//
// 说明：上游用 `HorizontalPager` 一次持有多页，本地用「当前选中分类」单页加载——
// 因为 ArkUI 的 `Swiper` 会把每页都实例化，而每个分类都要发一次网络请求，
// 预加载会在进页瞬间打满请求。切换分类时清空列表重新加载，行为与上游翻页一致。
import { AppTopBar, TopBarBackButton, TopBarButton } from '../../components/TopBar';
import { AppFab } from '../../components/booksource/AppFab';
import { SPACE_12, SPACE_16, SPACE_4, SPACE_8 } from '../../components/UiTokens';
import { BODY_MEDIUM, BODY_SMALL, LABEL_MEDIUM, TITLE_SMALL } from '../../components/typography/TypographyTokens';
import { AppGlyph, AppGlyphName } from '../../components/AppGlyph';
import { RssArticle } from '../../model/RssArticle';
import { RssReadRecord } from '../../model/RssReadRecord';
import { RssSource } from '../../model/RssSource';
import { RssArticleRepository } from '../../data/repository/RssArticleRepository';
import { RssReadRecordRepository } from '../../data/repository/RssReadRecordRepository';
import { RssSourceRepository } from '../../data/repository/RssSourceRepository';
import { RssSortItem, RssSortParser } from '../../bookSource/RssSortParser';
import { RssSourceRules, RssSourceRulesParser } from '../../bookSource/RssSourceRules';
import { AppLog } from '../../lib/AppLog';
import { appContainer } from '../../di/AppContainer';
import {
  RssArticlesEffect,
  RssArticlesLoadState,
  emptyRssArticlesLoadState,
  rssArticlesIntentInit,
  rssArticlesIntentLoadArticles,
  rssArticlesIntentLoadMore
} from '../../domain/contract/RssArticlesContract';
import { RssArticlesLoadStateModel, RssArticlesViewModel } from '../../viewmodel/RssArticlesViewModel';
import {
  RssSortEffect,
  RssSortUiState,
  emptyRssSortUiState,
  rssSortIntentClearArticles,
  rssSortIntentClearSortCache,
  rssSortIntentDeleteAllRecord,
  rssSortIntentInitDataSource,
  rssSortIntentLoadRecords,
  rssSortIntentLoadSorts,
  rssSortIntentRead,
  rssSortIntentRefreshSettings,
  rssSortIntentSetSourceVariable,
  rssSortIntentSwitchLayout,
  rssSortIntentUpdateRedirectPolicy
} from '../../domain/contract/RssSortContract';
import { RssSortUiStateModel, RssSortViewModel } from '../../viewmodel/RssSortViewModel';
import { RSS_REDIRECT_POLICIES, RssRedirectPolicy, rssRedirectPolicyTitle } from '../../bookSource/RssRedirectPolicy';
import { Strings } from '../../lib/Strings';

/** 卡片圆角；上游 `GlassCard(cornerRadius = 12.dp)`。 */
const ARTICLE_CARD_RADIUS: number = 12;
/** 列表卡片内边距；上游 `padding(8.dp)`。 */
const ARTICLE_CARD_PADDING: number = 8;
/** 标题与日期的间距；上游 `Spacer(8.dp)` / `Spacer(4.dp)`。 */
const ARTICLE_TITLE_GAP: number = 8;
const ARTICLE_DATE_GAP: number = 4;
/** 列表布局右侧缩略图；上游 `110.dp × 68.dp`。 */
const ARTICLE_THUMB_WIDTH: number = 110;
const ARTICLE_THUMB_HEIGHT: number = 68;
/** 列表与网格的间距；上游 `spacedBy(8.dp)`。 */
const ARTICLE_LIST_SPACED: number = 8;
/** 底部留白；上游 `adaptiveContentPadding(bottom = 120.dp)`。 */
const ARTICLE_LIST_BOTTOM: number = 120;
/** 触底阈值；上游 `preloadThreshold = if (isPreload) 5 else 3`。 */
const ARTICLE_PRELOAD_NEAR: number = 3;
const ARTICLE_PRELOAD_FAR: number = 5;
/** 网格列数；上游 `GridCells.Fixed(2)`。 */
const ARTICLE_GRID_COLUMNS: number = 2;
/** 大卡封面最小高度；上游 `heightIn(min = 160.dp)`。 */
const ARTICLE_LARGE_MIN_HEIGHT: number = 160;
/** 瀑布流封面最小高度；上游 `heightIn(min = 80.dp)`。 */
const ARTICLE_WATERFALL_MIN_HEIGHT: number = 80;

/**
 * 文章列表惰性数据源。
 *
 * 上游 RssArticlesCompose.kt 用 LazyVerticalGrid / LazyVerticalStaggeredGrid / LazyColumn，
 * 屏幕外的文章不组合。本地原来三布局都用 ForEach 全量构建，文章一多（预加载会累积
 * 数百上千条）进页就要给每条建节点，滑动卡顿。这里照 CatalogPage 的
 * CatalogChapterDataSource 范式实现 IDataSource：整批 setItems 时通知 onDataReloaded，
 * 让 LazyForEach 只重建进入视口的项。对齐上游 DAO Flow 推整批列表的形态。
 */
class ArticleDataSource implements IDataSource {
  private items: RssArticle[] = [];
  private listeners: DataChangeListener[] = [];

  totalCount(): number {
    return this.items.length;
  }

  getData(index: number): RssArticle {
    return this.items[index];
  }

  registerDataChangeListener(listener: DataChangeListener): void {
    if (this.listeners.indexOf(listener) < 0) {
      this.listeners.push(listener);
    }
  }

  unregisterDataChangeListener(listener: DataChangeListener): void {
    const position = this.listeners.indexOf(listener);
    if (position >= 0) {
      this.listeners.splice(position, 1);
    }
  }

  /** 整批换数据：本地从数据库回读后一次性替换，不逐项 diff。 */
  setItems(items: RssArticle[]): void {
    this.items = items;
    this.listeners.forEach((listener: DataChangeListener) => listener.onDataReloaded());
  }
}

/** 四种文章布局；上游 `enum RssArticleLayout`。 */
const LAYOUT_LIST: number = 0;
const LAYOUT_LARGE_CARD: number = 1;
const LAYOUT_GRID_CARD: number = 2;
const LAYOUT_WATERFALL: number = 3;

@Component
export struct RssArticleListPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#45464F';
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F1F2F7';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#FBF8FD';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @StorageProp('themeAppBackground') themeAppBackground: string = '';

  /** 源地址；空串表示没有可用源，直接显示空态。 */
  @Prop sourceUrl: string = '';
  /** 显式指定的分类地址（来自路由参数），空串表示用源自己的 sortUrl。 */
  @Prop initialSortUrl: string = '';
  /** 搜索词，非空表示搜索模式。 */
  @Prop searchKey: string = '';
  onBack: () => void = () => {};
  /** 打开阅读页：标题 / 源地址 / 文章链接 / 直开地址（openUrl）。 */
  onOpenRead: (title: string, origin: string, link: string, openUrl: string) => void =
    (_title: string, _origin: string, _link: string, _openUrl: string) => {};
  /**
   * 提交搜索词（上游 `onSearch(normalized)`，由 `RssSortRouteScreen` 接到 `MainNavGraph` 的
   * `onNavigateToRoute(MainRouteRssSort(sourceUrl, searchKey = key))`）。
   */
  onSearch: (searchKey: string) => void = (_searchKey: string) => {};
  /**
   * 打开订阅源编辑页。上游 `RssSortRouteScreen` 把 `viewModel.rssSource?.sourceUrl`
   * 交给 `MainNavGraph` 的 `onNavigateToRoute(MainRouteRssSourceEdit(it))`。
   */
  onEditSource: (sourceUrl: string) => void = (_sourceUrl: string) => {};
  /**
   * 打开订阅源登录弹层。上游 `RssSortRouteScreen.kt:97-99` 把 `viewModel.rssSource?.sourceUrl`
   * 交给 `MainNavGraph.kt:1276` 的 `MainRouteSourceLogin(SourceLoginType.RssSource, it)`。
   */
  onLogin: (sourceUrl: string) => void = (_sourceUrl: string) => {};

  /** 源状态由容器持有（上游 `RssSortViewModel`）；这里只是镜像。 */
  @State private sortState: RssSortUiStateModel = new RssSortUiStateModel(emptyRssSortUiState());
  @State private selectedSort: number = 0;
  @State private articles: RssArticle[] = [];
  /** 文章列表惰性数据源，与 articles 同步，供三布局的 LazyForEach 共用。 */
  private articleDataSource: ArticleDataSource = new ArticleDataSource();
  /** 加载状态由容器持有（上游 `viewModel.loadState`）；这里只是镜像。 */
  @State private loadState: RssArticlesLoadStateModel = new RssArticlesLoadStateModel();
  @State private headerFraction: number = 0;
  @State private collapsedHeader: boolean = false;
  @State private showRecordSheet: boolean = false;
  @State private showMenu: boolean = false;
  /** 上游 `showRedirectMenu`：重定向策略二级菜单。 */
  @State private showRedirectMenu: boolean = false;
  /** 上游 `showSearchSheet`。 */
  @State private showSearchSheet: boolean = false;
  /** 上游 `showGroupMenu`：分类折叠菜单（`shouldShowExpandButton` 为真时才有按钮）。 */
  @State private showGroupMenu: boolean = false;
  /** 上游 `sourceVariableSheet` 非空即弹源变量编辑面板。 */
  @State private showVariableSheet: boolean = false;
  /** 上游 `searchQuery`。 */
  @State private searchQuery: string = '';
  /** 源变量编辑框的当前值。 */
  @State private variableValue: string = '';
  @State private records: RssReadRecord[] = [];

  private scroller: Scroller = new Scroller();
  /** 文章加载容器（对齐上游 `RssArticlesViewModel`）。 */
  private model: RssArticlesViewModel | undefined = undefined;
  /** 源与分类容器（对齐上游 `RssSortViewModel`）。 */
  private sortModel: RssSortViewModel | undefined = undefined;
  /**
   * 当前源规则。
   *
   * 上游页面直接读 `viewModel.rssSource` 实体；本地容器持有实体、页面要的是规则投影，
   * 所以容器算一次、页面存一份，`refresh` / `loadMore` / `layoutMode` 都用它。
   */
  private rules: RssSourceRules = RssSourceRulesParser.parse('');

  aboutToAppear(): void {
    this.bindModel();
    this.bindSortModel();
    this.loadSource();
  }

  onPageShow(): void {
    // 从阅读页返回时文章已标记已读，重读一次列表让「已读」态生效（上游靠 Flow 自动刷新）。
    this.reloadArticlesFromDb();
    // 上游 `DisposableEffect` 的 `ON_RESUME → reloadSourceState()`：书架设置可能变过。
    this.sortModel?.onIntent(rssSortIntentRefreshSettings());
  }

  aboutToDisappear(): void {
    const model = this.model;
    if (model !== undefined) {
      model.dispose();
    }
    this.model = undefined;
    const sortModel = this.sortModel;
    if (sortModel !== undefined) {
      sortModel.dispose();
    }
    this.sortModel = undefined;
  }

  /**
   * 建源容器并绑两个 sink。
   *
   * 状态 sink 里把 `sortList` 灌进页面、把规则投影缓存下来 —— 上游这些值都是页面在
   * `reloadSourceState()` 里一次性从 ViewModel 读出来存进 `remember` 的，等价。
   */
  private bindSortModel(): void {
    if (this.sortModel !== undefined) {
      return;
    }
    const model = new RssSortViewModel();
    const context = this.ctx();
    if (context !== undefined) {
      model.initialize(
        context,
        appContainer().rssSource,
        appContainer().rssArticle,
        appContainer().rssReadRecord,
        appContainer().bookshelfLayout
      );
    }
    model.bindStateSink((state: RssSortUiState) => {
      this.sortState = new RssSortUiStateModel(state);
      const nextRules = model.currentRules();
      if (nextRules !== undefined) {
        this.rules = nextRules;
      }
    });
    model.bindEffectSink((effect: RssSortEffect) => {
      this.onSortEffect(effect);
    });
    this.sortModel = model;
  }

  /** 源容器 Effect：`ShowToast` 直接弹，`RecordsLoaded` 打开阅读记录面板。 */
  private onSortEffect(effect: RssSortEffect): void {
    if (effect.kind === 'ShowToast' && effect.message.length > 0) {
      this.getUIContext().getPromptAction().showToast({ message: effect.message });
      return;
    }
    if (effect.kind === 'RecordsLoaded') {
      const model = this.sortModel;
      if (model === undefined) {
        return;
      }
      this.records = model.currentRecords();
      this.showRecordSheet = true;
    }
  }

  /**
   * 建容器并绑两个 sink。
   *
   * 状态 sink 里只镜像 `loadState`，不碰文章数组 —— 文章由 `reloadArticlesFromDb` 回读，
   * 与上游「ViewModel 管加载状态、页面收 DAO Flow」的分工一致。
   */
  private bindModel(): void {
    if (this.model !== undefined) {
      return;
    }
    const model = new RssArticlesViewModel();
    const context = this.ctx();
    if (context !== undefined) {
      model.initialize(context, appContainer().rssArticle);
    }
    model.bindStateSink((state: RssArticlesLoadState) => {
      // 上游 `RssArticlesPage` 的文章数组来自 `rssArticleDao.flowByOriginSort`，
      // 容器只管加载状态；本地没有 Flow，所以在「一次抓取结束」这一刻回读数据库，
      // 等价于上游收到落库后的那次推送。首屏与翻页分别看 isRefreshing / isLoadingMore
      // 的 true→false 边沿，两者都覆盖。
      const wasRefreshing: boolean = this.loadState.isRefreshing;
      const wasLoadingMore: boolean = this.loadState.isLoadingMore;
      this.loadState = new RssArticlesLoadStateModel(state);
      if ((wasRefreshing && !state.isRefreshing) || (wasLoadingMore && !state.isLoadingMore)) {
        this.reloadArticlesFromDb();
      }
    });
    model.bindEffectSink((effect: RssArticlesEffect) => {
      this.onLoadEffect(effect);
    });
    this.model = model;
  }

  /** 容器 Effect：上游 `LaunchedEffect(loadState.errorMessage) { toastOnUi(...) }`。 */
  private onLoadEffect(effect: RssArticlesEffect): void {
    if (effect.kind === 'ShowToast' && effect.message.length > 0) {
      this.getUIContext().getPromptAction().showToast({ message: effect.message });
    }
  }

  private ctx(): Context | undefined {
    return this.getUIContext().getHostContext() ?? undefined;
  }

  /**
   * 读源 + 算分类；对齐上游 `RssSortRouteScreen.reloadSourceState`。
   *
   * 上游这一段是 `initDataSource(sourceUrl)` → `loadSorts(initialSortUrl, initialSearchKey)`
   * → `articleStyle` / `title` / `redirectPolicy` 一起回填。本地容器同样两步走：
   * 先发 `InitDataSource` 让它查源（查不到会造空壳，不报错），再发 `LoadSorts`
   * ——后者在 `sortUrl` 为空时走源的 `sortUrls()`，那条链路含 `@js:` 求值与 `&&` 切分，
   * 是分类 tab 能出来的关键。两个 Intent 走同一个 `taskChain`，顺序有保证。
   */
  private loadSource(): void {
    const model = this.sortModel;
    if (model === undefined || this.sourceUrl.length === 0) {
      return;
    }
    // 搜索模式下标题用搜索词（上游 `screenTitle = initialSearchKey ?: sourceName`）。
    this.searchQuery = this.searchKey;
    model.onIntent(rssSortIntentInitDataSource(this.sourceUrl));
    model.onIntent(rssSortIntentLoadSorts(this.initialSortUrl, this.searchKey));
    // 两个 Intent 都排在 taskChain 上，等它们跑完再决定初始分类与首屏加载。
    this.waitSourceReady(0);
  }

  /**
   * 等源与分类都就绪后再定初始分类并加载首屏。
   *
   * 容器是串行队列，`LoadSorts` 完成后 `sortState.sortList` 才有值；这里用轮询而不是
   * 回调，是因为 `bindStateSink` 每次 mutate 都会触发，无法区分是哪一步完成的。
   * 轮询上限 50 次 × 40ms = 2s，超时也照样走一次 `refresh()`（空列表会显示空态）。
   */
  private waitSourceReady(attempt: number): void {
    const sorts = this.sortState.sortList;
    const ready = this.sortState.url.length > 0;
    if (!ready && attempt < 50) {
      setTimeout(() => this.waitSourceReady(attempt + 1), 40);
      return;
    }
    // 初始分类：上游 `initialPage = sortList.indexOfFirst { it.second == preferredSortUrl }`。
    let initialPage: number = 0;
    if (this.initialSortUrl.length > 0) {
      for (let index = 0; index < sorts.length; index++) {
        if (sorts[index].url === this.initialSortUrl) {
          initialPage = index;
          break;
        }
      }
    }
    this.selectedSort = initialPage;
    this.refresh();
  }

  /** 当前分类。 */
  private currentSort(): RssSortItem | undefined {
    const sorts = this.sortState.sortList;
    if (this.selectedSort < 0 || this.selectedSort >= sorts.length) {
      return undefined;
    }
    return sorts[this.selectedSort];
  }

  /**
   * 对齐上游 `loadArticles`：把分页游标与抓取落库全交给容器。
   *
   * 页面这边只做两件上游也由页面做的事：`init` 告诉容器「当前分类是谁」，
   * 抓完回读一次数据库（上游是 DAO Flow 自动推，本地手动回读）。
   */
  private refresh(): void {
    const sort = this.currentSort();
    if (sort === undefined) {
      this.setArticles([]);
      return;
    }
    const model = this.model;
    if (model === undefined) {
      return;
    }
    const sortName = this.sortTitleOf(sort);
    // 上游 `viewModel.init(sortName, sortUrl, searchKey)`（同参短路）。
    model.onIntent(rssArticlesIntentInit(sortName, sort.url, this.searchKey), undefined);
    model.onIntent(rssArticlesIntentLoadArticles(), this.rules);
    this.reloadArticlesFromDb();
  }

  /** 对齐上游 `loadMore`；守卫与 `shouldStop` 都在容器里。 */
  private loadMore(): void {
    const model = this.model;
    if (model === undefined) {
      return;
    }
    model.onIntent(rssArticlesIntentLoadMore(), this.rules);
  }

  /** 从库读回当前分类的文章（带 read 标记），对齐上游 `flowByOriginSort`。 */
  private reloadArticlesFromDb(): void {
    const context = this.ctx();
    if (context === undefined) {
      return;
    }
    const sort = this.currentSort();
    if (sort === undefined) {
      return;
    }
    appContainer().rssArticle.listByOriginSort(context, this.sourceUrl, this.sortTitleOf(sort))
      .then((rows: RssArticle[]) => {
        this.setArticles(rows);
      })
      .catch((error: Error) => {
        AppLog.put('RSS 文章读取失败', error);
      });
  }

  /** 分类名：上游把 sortName 写进 `article.sort`，名称空时用占位标签保持一致。 */
  private sortTitleOf(sort: RssSortItem): string {
    return RssSortParser.titleOf(sort);
  }

  private switchSort(index: number): void {
    if (index === this.selectedSort) {
      return;
    }
    this.selectedSort = index;
    this.setArticles([]);
    this.refresh();
  }

  /** 统一更新文章列表：@State 镜像与惰性数据源必须同步，否则三布局读到旧数据。 */
  private setArticles(rows: RssArticle[]): void {
    this.articles = rows;
    this.articleDataSource.setItems(rows);
  }

  private updateHeader(): void {
    const limit: number = 48;
    const offset: number = this.scroller.currentOffset().yOffset;
    const next: number = Math.min(1, Math.max(0, offset / limit));
    if (Math.abs(next - this.headerFraction) > 0.001) { this.headerFraction = next; }
    const shouldCollapse: boolean = offset > limit * 0.5;
    if (shouldCollapse !== this.collapsedHeader) { this.collapsedHeader = shouldCollapse; }
  }

  /** 触底判断：上游 `lastVisible >= totalItemsCount - preloadThreshold`。 */
  private checkLoadMore(lastVisible: number): void {
    const threshold = this.rules.preload ? ARTICLE_PRELOAD_FAR : ARTICLE_PRELOAD_NEAR;
    if (this.articles.length > 0 && lastVisible >= this.articles.length - threshold) {
      this.loadMore();
    }
  }

  /** 打开阅读页并记阅读记录（对齐上游 `viewModel.read(article)` + `onOpenRead`）。 */
  private openRead(article: RssArticle): void {
    // 上游 `RssSortViewModel.read(rssArticle)`：写一条 `RssReadRecord(record=link, title, readTime=now)`。
    this.sortModel?.onIntent(rssSortIntentRead(article.link, article.title));
    this.onOpenRead(article.title, article.origin, article.link, '');
  }

  /** 上游 `onReadRecord`：先 await 取记录，再由 Effect `RecordsLoaded` 打开面板。 */
  private loadRecords(): void {
    this.sortModel?.onIntent(rssSortIntentLoadRecords());
  }

  /** 上游 `onClearReadRecord`：清空记录并把面板里的列表清掉。 */
  private clearRecords(): void {
    this.records = [];
    this.sortModel?.onIntent(rssSortIntentDeleteAllRecord());
  }

  private layoutMode(): number {
    const style = this.sortState.articleStyle;
    if (style === 1) { return LAYOUT_LARGE_CARD; }
    if (style === 2) { return LAYOUT_GRID_CARD; }
    if (style === 3) { return LAYOUT_WATERFALL; }
    return LAYOUT_LIST;
  }

  /** 标题：搜索模式下用搜索词，否则源名，都没有时退回源地址（上游 `screenTitle`）。 */
  private screenTitle(): string {
    if (this.searchKey.length > 0) {
      return this.searchKey;
    }
    const name = this.sortState.sourceName;
    if (name.length > 0) {
      return name;
    }
    return this.sourceUrl.length > 0 ? this.sourceUrl : Strings.get('rss');
  }

  @Builder
  navSlot() {
    TopBarBackButton({ onSelect: () => this.onBack() })
  }

  @Builder
  topActions() {
    if (this.sortState.hasSearch) {
      TopBarButton({
        icon: 'search',
        accessibilityLabel: '搜索',
        onSelect: () => {
          // 上游 `onClick = { showSearchSheet = true }`。
          this.showSearchSheet = true;
        }
      })
    }
    TopBarButton({
      icon: 'more',
      accessibilityLabel: '更多',
      onSelect: () => { this.showMenu = !this.showMenu; }
    })
  }

  /**
   * 分类 tab 行；上游 `AppTabRow(tabTitles, selectedTabIndex, onTabSelected)` +
   * 右侧「分类管理」按钮（`shouldShowExpandButton` 为真时）。
   */
  @Builder
  sortTabs() {
    Row() {
      Scroll() {
        Row({ space: SPACE_8 }) {
          ForEach(this.sortState.sortList, (item: RssSortItem, index: number) => {
            Text(this.sortTitleOf(item))
              .fontSize(LABEL_MEDIUM)
              .fontColor(index === this.selectedSort ? this.themeColorAccent : this.themeColorOnSurfaceVariant)
              .padding({ left: SPACE_12, right: SPACE_12, top: SPACE_8, bottom: SPACE_8 })
              .borderRadius(16)
              .backgroundColor(index === this.selectedSort
                ? this.themeColorSurfaceContainerLow
                : Color.Transparent)
              .onClick(() => this.switchSort(index))
          }, (item: RssSortItem) => `${item.title}\u0000${item.url}`)
        }
        .padding({ left: SPACE_16, right: SPACE_16 })
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .layoutWeight(1)

      if (this.sortState.shouldShowExpandButton) {
        Row() {
          AppGlyph({ name: 'menu', glyphSize: 18, tint: this.themeColorOnSurfaceVariant })
        }
        .width(32)
        .height(32)
        .justifyContent(FlexAlign.Center)
        .borderRadius(16)
        .backgroundColor(this.showGroupMenu ? this.themeColorSurfaceContainerLow : Color.Transparent)
        .accessibilityText('分类管理')
        .onClick(() => { this.showGroupMenu = !this.showGroupMenu; })
      }
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }

  /** 文章封面：有图才渲染，无图时列表布局不占位（上游 `showPlaceholder=false`）。 */
  @Builder
  articleImage(article: RssArticle, width: number, height: number, fillWidth: boolean) {
    if ((article.image ?? '').length > 0) {
      Image(article.image)
        .width(fillWidth ? '100%' : width)
        .height(fillWidth ? undefined : height)
        .borderRadius(8)
        .objectFit(ImageFit.Cover)
        .constraintSize(fillWidth ? { minHeight: height } : {})
    }
  }

  /** 列表布局：左文字右缩略图；上游 `RssArticleItem(List)`。 */
  @Builder
  listItem(article: RssArticle) {
    Row() {
      Column({ space: ARTICLE_DATE_GAP }) {
        Text(article.title)
          .fontSize(TITLE_SMALL)
          .fontColor(article.read ? this.themeColorOnSurfaceVariant : this.themeColorTextPrimary)
          .width('100%')
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .textAlign(TextAlign.Start)
        if ((article.pubDate ?? '').length > 0) {
          Text(article.pubDate)
            .fontSize(BODY_SMALL)
            .fontColor(this.themeColorOnSurfaceVariant)
            .width('100%')
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .textAlign(TextAlign.Start)
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      if ((article.image ?? '').length > 0) {
        Row().width(SPACE_12)
        this.articleImage(article, ARTICLE_THUMB_WIDTH, ARTICLE_THUMB_HEIGHT, false)
      }
    }
    .width('100%')
    .padding(ARTICLE_CARD_PADDING)
    .borderRadius(ARTICLE_CARD_RADIUS)
    .backgroundColor(this.themeColorSurfaceContainerLow)
    .alignItems(VerticalAlign.Top)
    .accessibilityGroup(true)
    .accessibilityDescription((article.pubDate ?? '').length > 0
      ? `${article.title}，${article.pubDate}`
      : article.title)
    .onClick(() => this.openRead(article))
  }

  /** 大卡布局：上图下文字；上游 `RssArticleItem(LargeCard)`。 */
  @Builder
  largeCardItem(article: RssArticle) {
    Column({ space: ARTICLE_DATE_GAP }) {
      this.articleImage(article, 0, ARTICLE_LARGE_MIN_HEIGHT, true)
      Text(article.title)
        .fontSize(TITLE_SMALL)
        .fontColor(article.read ? this.themeColorOnSurfaceVariant : this.themeColorTextPrimary)
        .width('100%')
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .textAlign(TextAlign.Start)
      if ((article.pubDate ?? '').length > 0) {
        Text(article.pubDate)
          .fontSize(BODY_SMALL)
          .fontColor(this.themeColorOnSurfaceVariant)
          .width('100%')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .textAlign(TextAlign.Start)
      }
    }
    .width('100%')
    .padding(ARTICLE_CARD_PADDING)
    .borderRadius(ARTICLE_CARD_RADIUS)
    .backgroundColor(this.themeColorSurfaceContainerLow)
    .alignItems(HorizontalAlign.Start)
    .onClick(() => this.openRead(article))
  }

  /** 网格卡：3:4 封面 + 文字；上游 `RssArticleItem(GridCard)`。 */
  @Builder
  gridCardItem(article: RssArticle) {
    Column({ space: ARTICLE_DATE_GAP }) {
      if ((article.image ?? '').length > 0) {
        Image(article.image)
          .width('100%')
          .aspectRatio(3 / 4)
          .borderRadius(10)
          .objectFit(ImageFit.Cover)
      }
      Text(article.title)
        .fontSize(BODY_MEDIUM)
        .fontColor(article.read ? this.themeColorOnSurfaceVariant : this.themeColorTextPrimary)
        .width('100%')
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .textAlign(TextAlign.Start)
      if ((article.pubDate ?? '').length > 0) {
        Text(article.pubDate)
          .fontSize(BODY_SMALL)
          .fontColor(this.themeColorOnSurfaceVariant)
          .width('100%')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .textAlign(TextAlign.Start)
      }
    }
    .width('100%')
    .padding(ARTICLE_CARD_PADDING)
    .borderRadius(ARTICLE_CARD_RADIUS)
    .backgroundColor(this.themeColorSurfaceContainerLow)
    .alignItems(HorizontalAlign.Start)
    .onClick(() => this.openRead(article))
  }

  /** 瀑布流卡：封面 + 文字，标题 3 行；上游 `RssArticleItem(Waterfall)`。 */
  @Builder
  waterfallItem(article: RssArticle) {
    Column() {
      if ((article.image ?? '').length > 0) {
        Image(article.image)
          .width('100%')
          .constraintSize({ minHeight: ARTICLE_WATERFALL_MIN_HEIGHT })
          .borderRadius({ topLeft: ARTICLE_CARD_RADIUS, topRight: ARTICLE_CARD_RADIUS })
          .objectFit(ImageFit.Cover)
      }
      Column({ space: ARTICLE_DATE_GAP }) {
        Text(article.title)
          .fontSize(TITLE_SMALL)
          .fontColor(article.read ? this.themeColorOnSurfaceVariant : this.themeColorTextPrimary)
          .width('100%')
          .maxLines(3)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .textAlign(TextAlign.Start)
        if ((article.pubDate ?? '').length > 0) {
          Text(article.pubDate)
            .fontSize(BODY_SMALL)
            .fontColor(this.themeColorOnSurfaceVariant)
            .width('100%')
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .textAlign(TextAlign.Start)
        }
      }
      .width('100%')
      .padding({ left: SPACE_8, right: SPACE_8, top: 6, bottom: SPACE_8 })
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .borderRadius(ARTICLE_CARD_RADIUS)
    .backgroundColor(this.themeColorSurfaceContainerLow)
    .clip(true)
    .onClick(() => this.openRead(article))
  }

  /** 底部状态：加载中 / 错误 / 没有更多（上游 `showLoadMoreFooter` 三态）。 */
  @Builder
  listFooter() {
    Column() {
      if (this.loadState.isLoadingMore) {
        Row({ space: SPACE_8 }) {
          LoadingProgress().width(20).height(20).color(this.themeColorAccent)
          Text('加载中…').fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
        }
      } else if (this.loadState.errorMessage.length > 0) {
        Column({ space: SPACE_8 }) {
          Text(this.loadState.errorMessage)
            .fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
            .maxLines(3).textOverflow({ overflow: TextOverflow.Ellipsis })
            .textAlign(TextAlign.Center)
          Text(Strings.get('retry')).fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
            .onClick(() => {
              if (this.articles.length === 0) { this.refresh(); } else { this.loadMore(); }
            })
        }
        .alignItems(HorizontalAlign.Center)
      } else if (!this.loadState.hasMore && this.articles.length > 0) {
        Text('没有更多了').fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
      }
    }
    .width('100%')
    .padding({ top: SPACE_16, bottom: SPACE_16 })
    .alignItems(HorizontalAlign.Center)
  }

  /**
   * 顶栏「更多」菜单；上游 `RssSortScreen.kt:168-250` 八项按序：
   * 登录（仅 `hasLogin`）/ 刷新分类 / 源变量 / 编辑源 / 切换布局 / 阅读记录 / 清空 / 重定向策略。
   */
  @Builder
  menuSheet() {
    Column({ space: SPACE_4 }) {
      if (this.sortState.hasLogin) {
        this.menuItem(Strings.get('login'), () => {
          this.showMenu = false;
          // 上游 `RssSortRouteScreen.kt:97-99`：`rssSource?.sourceUrl?.let(onLogin)`。
          const model = this.sortModel;
          const sourceUrl = model === undefined ? '' : model.currentSourceUrl();
          if (sourceUrl.length > 0) {
            this.onLogin(sourceUrl);
          }
        })
      }
      this.menuItem(Strings.get('refresh_sort'), () => {
        this.showMenu = false;
        // 上游 `onRefreshSort`：先 `clearSortCache()`，再重新 `loadSorts`。
        const model = this.sortModel;
        if (model === undefined) {
          return;
        }
        model.onIntent(rssSortIntentClearSortCache());
        model.onIntent(rssSortIntentLoadSorts(this.initialSortUrl, this.searchKey));
      })
      this.menuItem('源变量', () => {
        this.showMenu = false;
        const model = this.sortModel;
        if (model === undefined) {
          return;
        }
        // 上游 `source.getVariable()` 预填进编辑框。
        model.currentSourceVariable()
          .then((value: string) => {
            this.variableValue = value;
            this.showVariableSheet = true;
          })
          .catch((error: Error) => AppLog.put('RSS 源变量读取失败', error));
      })
      this.menuItem(Strings.get('edit_source'), () => {
        this.showMenu = false;
        // 上游 `RssSortRouteScreen.kt:132-134`：`rssSource?.sourceUrl?.let(onEditSource)`。
        const model = this.sortModel;
        const sourceUrl = model === undefined ? '' : model.currentSourceUrl();
        if (sourceUrl.length > 0) {
          this.onEditSource(sourceUrl);
        }
      })
      this.menuItem('切换布局', () => {
        this.showMenu = false;
        // 上游 `onSwitchLayout`：`viewModel.switchLayout()` 后回填 `articleStyle`。
        this.sortModel?.onIntent(rssSortIntentSwitchLayout());
      })
      this.menuItem(Strings.get('read_record'), () => {
        this.showMenu = false;
        this.loadRecords();
      })
      this.menuItem('清空', () => {
        this.showMenu = false;
        // 上游 `onClearArticles`：`viewModel.clearArticles()` + 页面清列表。
        this.setArticles([]);
        this.sortModel?.onIntent(rssSortIntentClearArticles());
      })
      this.menuItem('重定向策略', () => {
        this.showMenu = false;
        this.showRedirectMenu = true;
      })
    }
    .width('100%')
    .padding(SPACE_16)
    .backgroundColor(this.themeColorSurfacePrimary)
    .borderRadius({ topLeft: 28, topRight: 28 })
  }

  /**
   * 重定向策略二级菜单；上游 `RedirectPolicy.entries.forEach` + `isSelected = policy == redirectPolicy`。
   *
   * 上游把菜单宽度写死 `280.dp`，这里按 `layoutWeight(1)` 内对齐右侧面板宽度。
   */
  @Builder
  redirectMenu() {
    Column({ space: SPACE_4 }) {
      ForEach(RSS_REDIRECT_POLICIES, (policy: RssRedirectPolicy) => {
        Row() {
          Text(rssRedirectPolicyTitle(policy))
            .fontSize(BODY_MEDIUM)
            .fontColor(this.themeColorTextPrimary)
            .layoutWeight(1)
            .textAlign(TextAlign.Start)
          if (policy === this.sortState.redirectPolicy) {
            AppGlyph({ name: 'profileCheck', glyphSize: 18, tint: this.themeColorAccent })
          }
        }
        .width('100%')
        .padding({ top: SPACE_12, bottom: SPACE_12 })
        .onClick(() => {
          this.showRedirectMenu = false;
          // 上游 `onRedirectPolicyChanged(policy)` → 容器落库 + toast「重定向策略已更新」。
          this.sortModel?.onIntent(rssSortIntentUpdateRedirectPolicy(policy));
          this.getUIContext().getPromptAction().showToast({ message: '重定向策略已更新' });
        })
      }, (policy: RssRedirectPolicy) => policy)
    }
    .width('100%')
    .padding(SPACE_16)
    .backgroundColor(this.themeColorSurfacePrimary)
    .borderRadius({ topLeft: 28, topRight: 28 })
  }

  /** 分类折叠菜单；上游 `showGroupMenu` 里逐 `sortList` 项 + 选中项打勾。 */
  @Builder
  groupMenu() {
    Column({ space: SPACE_4 }) {
      ForEach(this.sortState.sortList, (item: RssSortItem, index: number) => {
        Row() {
          Text(this.sortTitleOf(item))
            .fontSize(BODY_MEDIUM)
            .fontColor(this.themeColorTextPrimary)
            .layoutWeight(1)
            .textAlign(TextAlign.Start)
          if (index === this.selectedSort) {
            AppGlyph({ name: 'profileCheck', glyphSize: 18, tint: this.themeColorAccent })
          }
        }
        .width('100%')
        .padding({ top: SPACE_12, bottom: SPACE_12 })
        .onClick(() => {
          this.showGroupMenu = false;
          this.switchSort(index);
        })
      }, (item: RssSortItem) => `g${item.title}\u0000${item.url}`)
    }
    .width('100%')
    .padding(SPACE_16)
    .backgroundColor(this.themeColorSurfacePrimary)
    .borderRadius({ topLeft: 28, topRight: 28 })
  }

  /** 搜索面板；上游 `RssSearchSheet`（标题「搜索」+ 输入框 + 提交按钮）。 */
  @Builder
  searchSheet() {
    Column({ space: SPACE_12 }) {
      Row() {
        Text('搜索').fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary).layoutWeight(1)
          .textAlign(TextAlign.Start)
        Text('搜索').fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
          .onClick(() => this.submitSearch(this.searchQuery))
      }
      .width('100%')

      TextInput({ text: this.searchQuery, placeholder: '搜索' })
        .width('100%')
        .height(48)
        .borderRadius(12)
        .backgroundColor(this.themeColorSurfaceContainerLow)
        .fontColor(this.themeColorTextPrimary)
        .onChange((value: string) => { this.searchQuery = value; })
        .onSubmit(() => this.submitSearch(this.searchQuery))
    }
    .width('100%')
    .padding(SPACE_16)
    .backgroundColor(this.themeColorSurfacePrimary)
    .borderRadius({ topLeft: 28, topRight: 28 })
  }

  /** 提交搜索；上游 `submitSearch`：trim 后为空直接 return，否则关面板并回调上层。 */
  private submitSearch(query: string): void {
    const normalized = query.trim();
    if (normalized.length === 0) {
      return;
    }
    this.showSearchSheet = false;
    this.onSearch(normalized);
  }

  /** 源变量编辑面板；上游 `VariableEditorSheet`（标题 + 输入框 + 保存）。 */
  @Builder
  variableSheet() {
    Column({ space: SPACE_12 }) {
      Row() {
        Text('源变量').fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary).layoutWeight(1)
          .textAlign(TextAlign.Start)
        Text('保存').fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
          .onClick(() => {
            this.showVariableSheet = false;
            // 上游 `onSaveSourceVariable`：`viewModel.setSourceVariable(sheet.value)` + toast。
            this.sortModel?.onIntent(rssSortIntentSetSourceVariable(this.variableValue));
            this.getUIContext().getPromptAction().showToast({ message: Strings.get('save_success') });
          })
      }
      .width('100%')

      TextInput({ text: this.variableValue, placeholder: '源变量' })
        .width('100%')
        .height(48)
        .borderRadius(12)
        .backgroundColor(this.themeColorSurfaceContainerLow)
        .fontColor(this.themeColorTextPrimary)
        .onChange((value: string) => { this.variableValue = value; })
    }
    .width('100%')
    .padding(SPACE_16)
    .backgroundColor(this.themeColorSurfacePrimary)
    .borderRadius({ topLeft: 28, topRight: 28 })
  }

  @Builder
  menuItem(label: string, action: () => void) {
    Text(label)
      .fontSize(BODY_MEDIUM)
      .fontColor(this.themeColorTextPrimary)
      .width('100%')
      .padding({ top: SPACE_12, bottom: SPACE_12 })
      .textAlign(TextAlign.Start)
      .onClick(action)
  }

  @Builder
  recordSheet() {
    Column({ space: SPACE_8 }) {
      Row() {
        Text(Strings.get('read_record')).fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary)
          .layoutWeight(1).textAlign(TextAlign.Start)
        Text('清空').fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
          .onClick(() => this.clearRecords())
      }
      .width('100%')
      .padding({ bottom: SPACE_8 })

      if (this.records.length === 0) {
        Text(Strings.get('search_empty')).fontSize(BODY_MEDIUM).fontColor(this.themeColorOnSurfaceVariant)
          .width('100%').padding({ top: 48, bottom: 48 }).textAlign(TextAlign.Center)
      } else {
        List({ space: SPACE_8 }) {
          ForEach(this.records, (record: RssReadRecord) => {
            ListItem() {
              Column({ space: 4 }) {
                Text(record.title ?? record.record)
                  .fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary)
                  .width('100%').maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
                  .textAlign(TextAlign.Start)
                Text(record.record)
                  .fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
                  .width('100%').maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                  .textAlign(TextAlign.Start)
              }
              .width('100%')
              .padding({ left: 14, right: 14, top: SPACE_12, bottom: SPACE_12 })
              .borderRadius(ARTICLE_CARD_RADIUS)
              .backgroundColor(this.themeColorSurfaceContainerLow)
              .alignItems(HorizontalAlign.Start)
              .onClick(() => {
                this.showRecordSheet = false;
                // 上游 `onOpenReadRecord`：record 作为 openUrl 直开，origin 为空时用当前源。
                const origin = record.origin.length > 0 ? record.origin : this.sourceUrl;
                this.onOpenRead(record.title ?? record.record, origin, '', record.record);
              })
            }
          }, (record: RssReadRecord) => record.record)
        }
        .width('100%')
        .constraintSize({ maxHeight: 480 })
        .scrollBar(BarState.Off)
      }
    }
    .width('100%')
    .padding(SPACE_16)
    .backgroundColor(this.themeColorSurfacePrimary)
    .borderRadius({ topLeft: 28, topRight: 28 })
  }

  build() {
    Stack() {
      Column() {
        AppTopBar({
          title: this.screenTitle(),
          collapsed: this.collapsedHeader,
          collapseFraction: this.headerFraction,
          hasNavigation: true,
          navigationIcon: () => { this.navSlot() },
          actions: () => { this.topActions() }
        })

        if (this.sortState.sortList.length > 1) {
          this.sortTabs()
        }

        if (this.loadState.isRefreshing && this.articles.length === 0) {
          Column() {
            LoadingProgress().width(48).height(48).color(this.themeColorAccent)
          }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
        } else if (this.articles.length === 0) {
          Column({ space: SPACE_8 }) {
            Text(this.loadState.errorMessage.length > 0 ? this.loadState.errorMessage : Strings.get('search_empty'))
              .fontSize(BODY_MEDIUM).fontColor(this.themeColorOnSurfaceVariant)
              .maxLines(4).textOverflow({ overflow: TextOverflow.Ellipsis })
              .textAlign(TextAlign.Center)
            if (this.loadState.errorMessage.length > 0) {
              Text(Strings.get('retry')).fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
                .onClick(() => this.refresh())
            }
          }
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
          .padding({ left: SPACE_16, right: SPACE_16 })
        } else if (this.layoutMode() === LAYOUT_GRID_CARD) {
          // 网格：两列，用 Grid 承载（上游 LazyVerticalGrid(Fixed(2))）。
          Grid() {
            LazyForEach(this.articleDataSource, (article: RssArticle) => {
              GridItem() { this.gridCardItem(article) }
            }, (article: RssArticle) => `${article.origin}\u0000${article.link}`)
            GridItem() { this.listFooter() }
              .columnStart(0).columnEnd(ARTICLE_GRID_COLUMNS - 1)
          }
          .columnsTemplate('1fr '.repeat(ARTICLE_GRID_COLUMNS).trim())
          .columnsGap(ARTICLE_LIST_SPACED)
          .rowsGap(ARTICLE_LIST_SPACED)
          .width('100%')
          .layoutWeight(1)
          .padding({ left: SPACE_16, right: SPACE_16, top: SPACE_12 })
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.None)
          .onDidScroll(() => {
            this.updateHeader();
            this.checkLoadMore(this.articles.length - 1);
          })
        } else if (this.layoutMode() === LAYOUT_WATERFALL) {
          // 瀑布流：两列错位（上游 LazyVerticalStaggeredGrid(Fixed(2))）。
          WaterFlow() {
            LazyForEach(this.articleDataSource, (article: RssArticle) => {
              FlowItem() { this.waterfallItem(article) }
            }, (article: RssArticle) => `${article.origin}\u0000${article.link}`)
          }
          .columnsTemplate('1fr 1fr')
          .columnsGap(ARTICLE_LIST_SPACED)
          .rowsGap(ARTICLE_LIST_SPACED)
          .width('100%')
          .layoutWeight(1)
          .padding({ left: SPACE_16, right: SPACE_16, top: SPACE_12 })
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.None)
          .onDidScroll(() => {
            this.updateHeader();
            this.checkLoadMore(this.articles.length - 1);
          })
        } else {
          List({ space: ARTICLE_LIST_SPACED, scroller: this.scroller }) {
            LazyForEach(this.articleDataSource, (article: RssArticle) => {
              ListItem() {
                if (this.layoutMode() === LAYOUT_LARGE_CARD) {
                  this.largeCardItem(article)
                } else {
                  this.listItem(article)
                }
              }
            }, (article: RssArticle) => `${article.origin}\u0000${article.link}`)
            ListItem() { this.listFooter() }
          }
          .width('100%')
          .layoutWeight(1)
          .padding({ left: SPACE_16, right: SPACE_16, top: SPACE_12 })
          .contentEndOffset(ARTICLE_LIST_BOTTOM)
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.None)
          .onDidScroll(() => this.updateHeader())
          .onReachEnd(() => this.loadMore())
        }
      }
      .width('100%')
      .height('100%')

      if (this.showMenu) {
        Column() {
          Blank().layoutWeight(1).width('100%').accessibilityLevel('no').onClick(() => { this.showMenu = false; })
          this.menuSheet()
        }
        .width('100%')
        .height('100%')
      }

      if (this.showRedirectMenu) {
        Column() {
          Blank().layoutWeight(1).width('100%').accessibilityLevel('no').onClick(() => { this.showRedirectMenu = false; })
          this.redirectMenu()
        }
        .width('100%')
        .height('100%')
      }

      if (this.showGroupMenu) {
        Column() {
          Blank().layoutWeight(1).width('100%').accessibilityLevel('no').onClick(() => { this.showGroupMenu = false; })
          this.groupMenu()
        }
        .width('100%')
        .height('100%')
      }

      if (this.showSearchSheet) {
        Column() {
          Blank().layoutWeight(1).width('100%').accessibilityLevel('no').onClick(() => { this.showSearchSheet = false; })
          this.searchSheet()
        }
        .width('100%')
        .height('100%')
      }

      if (this.showVariableSheet) {
        Column() {
          Blank().layoutWeight(1).width('100%').accessibilityLevel('no').onClick(() => { this.showVariableSheet = false; })
          this.variableSheet()
        }
        .width('100%')
        .height('100%')
      }

      if (this.showRecordSheet) {
        Column() {
          Blank().layoutWeight(1).width('100%').accessibilityLevel('no').onClick(() => { this.showRecordSheet = false; })
          this.recordSheet()
        }
        .width('100%')
        .height('100%')
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.themeAppBackground.length > 0
      ? Color.Transparent
      : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
  }
}
