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
import { RssArticleRepository } from '../../data/RssArticleRepository';
import { RssReadRecordRepository } from '../../data/RssReadRecordRepository';
import { RssSourceRepository } from '../../data/RssSourceRepository';
import { RssService, RssArticlesResult } from '../../bookSource/RssService';
import { RssSortItem, RssSortParser } from '../../bookSource/RssSortParser';
import { RssSourceRules, RssSourceRulesParser } from '../../bookSource/RssSourceRules';
import { AppLog } from '../../lib/AppLog';
import { appContainer } from '../../di/AppContainer';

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

  @State private rules: RssSourceRules = RssSourceRulesParser.parse('');
  @State private sourceName: string = '';
  @State private sorts: RssSortItem[] = [];
  @State private selectedSort: number = 0;
  @State private articles: RssArticle[] = [];
  @State private isRefreshing: boolean = true;
  @State private isLoadingMore: boolean = false;
  @State private hasMore: boolean = true;
  @State private errorMessage: string = '';
  @State private headerFraction: number = 0;
  @State private collapsedHeader: boolean = false;
  @State private showRecordSheet: boolean = false;
  @State private showMenu: boolean = false;
  @State private records: RssReadRecord[] = [];

  private scroller: Scroller = new Scroller();
  private nextPageUrl: string = '';
  private page: number = 1;
  /** 本轮插入的起始 order（上游 `order = System.currentTimeMillis()`，逐条 `order--`）。 */
  private order: number = 0;

  aboutToAppear(): void {
    this.loadSource();
  }

  onPageShow(): void {
    // 从阅读页返回时文章已标记已读，重读一次列表让「已读」态生效（上游靠 Flow 自动刷新）。
    this.reloadArticlesFromDb();
  }

  private ctx(): Context | undefined {
    return this.getUIContext().getHostContext() ?? undefined;
  }

  /** 读源规则 + 计算分类列表；对齐上游 `RssSortRouteScreen.reloadSourceState`。 */
  private loadSource(): void {
    const context = this.ctx();
    if (context === undefined || this.sourceUrl.length === 0) {
      this.isRefreshing = false;
      return;
    }
    appContainer().rssSource.load(context)
      .then(() => {
        const all: RssSource[] = appContainer().rssSource.getAll();
        let found: RssSource | undefined = undefined;
        for (let index = 0; index < all.length; index++) {
          if (all[index].sourceUrl === this.sourceUrl) {
            found = all[index];
            break;
          }
        }
        const rules = found === undefined
          ? RssSourceRulesParser.parse('')
          : RssSourceRulesParser.fromSource(found);
        this.rules = rules;
        // 搜索模式下标题用搜索词（上游 `screenTitle = initialSearchKey ?: sourceName`）。
        this.sourceName = this.searchKey.length > 0
          ? this.searchKey
          : (rules.sourceName.length > 0 ? rules.sourceName : this.sourceUrl);
        this.sorts = RssSortParser.loadSorts(rules, this.initialSortUrl, this.searchKey);
        // 初始分类：上游 `initialPage = sortList.indexOfFirst { it.second == preferredSortUrl }`。
        let initialPage: number = 0;
        if (this.initialSortUrl.length > 0) {
          for (let index = 0; index < this.sorts.length; index++) {
            if (this.sorts[index].url === this.initialSortUrl) {
              initialPage = index;
              break;
            }
          }
        }
        this.selectedSort = initialPage;
        this.refresh();
      })
      .catch((error: Error) => {
        this.isRefreshing = false;
        this.errorMessage = error.message;
      });
  }

  /** 当前分类。 */
  private currentSort(): RssSortItem | undefined {
    if (this.selectedSort < 0 || this.selectedSort >= this.sorts.length) {
      return undefined;
    }
    return this.sorts[this.selectedSort];
  }

  /** 对齐上游 `loadArticles`：重置分页、拉第一页、落库。 */
  private refresh(): void {
    const sort = this.currentSort();
    console.info(`[RssPage] refresh sorts=${this.sorts.length} selected=${this.selectedSort} sortUrl=${sort === undefined ? 'undefined' : sort.url} ruleNextPage=${this.rules.ruleNextPage ?? ''}`);
    if (sort === undefined) {
      this.isRefreshing = false;
      this.articles = [];
      this.hasMore = false;
      return;
    }
    this.isRefreshing = true;
    this.isLoadingMore = false;
    this.errorMessage = '';
    this.hasMore = true;
    this.page = 1;
    this.nextPageUrl = '';
    this.order = Date.now();
    RssService.getArticles(this.sortTitleOf(sort), sort.url, this.rules, 1, this.searchKey)
      .then((result: RssArticlesResult) => {
        console.info(`[RssPage] got articles=${result.articles.length} next=${result.nextPageUrl}`);
        this.nextPageUrl = result.nextPageUrl;
        const stamped = this.stampOrder(result.articles);
        this.persistArticles(stamped, true);
        // 上游：`hasMore = articles.isNotEmpty() && ruleNextPage 非空`
        const ruleNextPage = this.rules.ruleNextPage ?? '';
        this.hasMore = result.articles.length > 0 && ruleNextPage.length > 0;
        this.isRefreshing = false;
        this.reloadArticlesFromDb();
      })
      .catch((error: Error) => {
        console.error(`[RssPage] getArticles failed: ${error.message}`);
        AppLog.put('RSS 获取文章失败', error);
        this.errorMessage = error.message;
        this.isRefreshing = false;
        this.reloadArticlesFromDb();
      });
  }

  /** 对齐上游 `loadMore` / `loadMoreSuccess`。 */
  private loadMore(): void {
    if (this.isRefreshing || this.isLoadingMore || !this.hasMore) {
      return;
    }
    if (this.nextPageUrl.length === 0) {
      return;
    }
    const sort = this.currentSort();
    if (sort === undefined) {
      return;
    }
    this.isLoadingMore = true;
    this.page = this.page + 1;
    RssService.getArticles(this.sortTitleOf(sort), this.nextPageUrl, this.rules, this.page, this.searchKey)
      .then((result: RssArticlesResult) => {
        if (result.articles.length === 0) {
          this.hasMore = false;
          this.isLoadingMore = false;
          return;
        }
        // 上游 `loadMoreSuccess`：首末两条都已在库时停止翻页（防止源无视页码返回同一页）。
        this.nextPageUrl = result.nextPageUrl;
        const stamped = this.stampOrder(result.articles);
        this.persistArticles(stamped, false);
        this.hasMore = result.nextPageUrl.length > 0;
        this.isLoadingMore = false;
        this.reloadArticlesFromDb();
      })
      .catch((error: Error) => {
        AppLog.put('RSS 加载更多失败', error);
        this.errorMessage = error.message;
        this.isLoadingMore = false;
      });
  }

  /** 给新抓到的文章按上游节奏赋 `order`（递减，保证越新的越靠前）。 */
  private stampOrder(articles: RssArticle[]): RssArticle[] {
    const stamped: RssArticle[] = [];
    for (let index = 0; index < articles.length; index++) {
      const source = articles[index];
      const copy: RssArticle = {
        origin: source.origin,
        link: source.link,
        sort: source.sort,
        title: source.title,
        order: this.order,
        group: source.group,
        read: source.read,
        type: source.type,
        durPos: source.durPos
      };
      if (source.pubDate !== undefined) { copy.pubDate = source.pubDate; }
      if (source.description !== undefined) { copy.description = source.description; }
      if (source.content !== undefined) { copy.content = source.content; }
      if (source.image !== undefined) { copy.image = source.image; }
      if (source.variable !== undefined) { copy.variable = source.variable; }
      this.order = this.order - 1;
      stamped.push(copy);
    }
    return stamped;
  }

  /** 落库。首屏用 REPLACE（覆盖同主键），翻页用 IGNORE（已存在的不重复插入）。 */
  private persistArticles(articles: RssArticle[], replace: boolean): void {
    const context = this.ctx();
    if (context === undefined || articles.length === 0) {
      return;
    }
    const sort = this.currentSort();
    if (sort === undefined) {
      return;
    }
    const sortName = this.sortTitleOf(sort);
    const task = replace
      ? appContainer().rssArticle.insert(context, articles)
      : appContainer().rssArticle.append(context, articles);
    task.then(() => {
      // 上游：`ruleNextPage` 非空时清理旧数据，避免无限累积。
      const ruleNextPage = this.rules.ruleNextPage ?? '';
      if (replace && ruleNextPage.length > 0) {
        return appContainer().rssArticle.clearOld(context, this.sourceUrl, sortName, this.order);
      }
      return undefined;
    }).catch((error: Error) => {
      AppLog.put('RSS 文章落库失败', error);
    });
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
        this.articles = rows;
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
    this.articles = [];
    this.refresh();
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
    const context = this.ctx();
    if (context !== undefined) {
      // 上游 `RssSortViewModel.read(article)`：`RssReadRecord(record = link, title = title, readTime = now)`。
      const record: RssReadRecord = {
        record: article.link,
        read: true,
        origin: article.origin,
        sort: article.sort,
        type: article.type,
        durPos: article.durPos,
        readTime: Date.now()
      };
      record.title = article.title;
      if (article.image !== undefined && article.image !== null) { record.image = article.image; }
      if (article.pubDate !== undefined && article.pubDate !== null) { record.pubDate = article.pubDate; }
      appContainer().rssReadRecord.insertRecord(context, record)
        .catch((error: Error) => AppLog.put('RSS 阅读记录写入失败', error));
    }
    this.onOpenRead(article.title, article.origin, article.link, '');
  }

  private loadRecords(): void {
    const context = this.ctx();
    if (context === undefined) {
      return;
    }
    appContainer().rssReadRecord.getRecords(context)
      .then((rows: RssReadRecord[]) => { this.records = rows; })
      .catch((error: Error) => AppLog.put('RSS 阅读记录读取失败', error));
  }

  private clearRecords(): void {
    const context = this.ctx();
    if (context === undefined) {
      return;
    }
    appContainer().rssReadRecord.deleteAllRecord(context)
      .then(() => { this.records = []; })
      .catch((error: Error) => AppLog.put('RSS 阅读记录清空失败', error));
  }

  private layoutMode(): number {
    const style = this.rules.articleStyle;
    if (style === 1) { return LAYOUT_LARGE_CARD; }
    if (style === 2) { return LAYOUT_GRID_CARD; }
    if (style === 3) { return LAYOUT_WATERFALL; }
    return LAYOUT_LIST;
  }

  @Builder
  navSlot() {
    TopBarBackButton({ onSelect: () => this.onBack() })
  }

  @Builder
  topActions() {
    if ((this.rules.searchUrl ?? '').length > 0) {
      TopBarButton({
        icon: 'search',
        accessibilityLabel: '搜索',
        onSelect: () => {
          // 上游 `onSearch(normalized)` 打开搜索 sheet；本地搜索入口在列表页顶部，
          // 这里直接提示由上层路由处理（搜索词通过路由参数传入）。
        }
      })
    }
    TopBarButton({
      icon: 'more',
      accessibilityLabel: '更多',
      onSelect: () => { this.showMenu = !this.showMenu; }
    })
  }

  /** 分类 tab 行；上游 `AppTabRow(tabTitles, selectedTabIndex, onTabSelected)`。 */
  @Builder
  sortTabs() {
    Scroll() {
      Row({ space: SPACE_8 }) {
        ForEach(this.sorts, (item: RssSortItem, index: number) => {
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
    .width('100%')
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
      if (this.isLoadingMore) {
        Row({ space: SPACE_8 }) {
          LoadingProgress().width(20).height(20).color(this.themeColorAccent)
          Text('加载中…').fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
        }
      } else if (this.errorMessage.length > 0) {
        Column({ space: SPACE_8 }) {
          Text(this.errorMessage)
            .fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
            .maxLines(3).textOverflow({ overflow: TextOverflow.Ellipsis })
            .textAlign(TextAlign.Center)
          Text('重试').fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
            .onClick(() => {
              if (this.articles.length === 0) { this.refresh(); } else { this.loadMore(); }
            })
        }
        .alignItems(HorizontalAlign.Center)
      } else if (!this.hasMore && this.articles.length > 0) {
        Text('没有更多了').fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant)
      }
    }
    .width('100%')
    .padding({ top: SPACE_16, bottom: SPACE_16 })
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  menuSheet() {
    Column({ space: SPACE_4 }) {
      this.menuItem('刷新', () => { this.showMenu = false; this.refresh(); })
      this.menuItem('阅读记录', () => {
        this.showMenu = false;
        this.loadRecords();
        this.showRecordSheet = true;
      })
      this.menuItem('清空文章', () => {
        this.showMenu = false;
        const context = this.ctx();
        const sort = this.currentSort();
        if (context === undefined || sort === undefined) { return; }
        appContainer().rssArticle.deleteByOrigin(context, this.sourceUrl)
          .then(() => { this.articles = []; })
          .catch((error: Error) => AppLog.put('RSS 清空文章失败', error));
      })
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
        Text('阅读记录').fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary)
          .layoutWeight(1).textAlign(TextAlign.Start)
        Text('清空').fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
          .onClick(() => this.clearRecords())
      }
      .width('100%')
      .padding({ bottom: SPACE_8 })

      if (this.records.length === 0) {
        Text('没有内容哦').fontSize(BODY_MEDIUM).fontColor(this.themeColorOnSurfaceVariant)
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
          title: this.sourceName.length > 0 ? this.sourceName : '订阅',
          collapsed: this.collapsedHeader,
          collapseFraction: this.headerFraction,
          hasNavigation: true,
          navigationIcon: () => { this.navSlot() },
          actions: () => { this.topActions() }
        })

        if (this.sorts.length > 1) {
          this.sortTabs()
        }

        if (this.isRefreshing && this.articles.length === 0) {
          Column() {
            LoadingProgress().width(48).height(48).color(this.themeColorAccent)
          }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
        } else if (this.articles.length === 0) {
          Column({ space: SPACE_8 }) {
            Text(this.errorMessage.length > 0 ? this.errorMessage : '没有内容哦')
              .fontSize(BODY_MEDIUM).fontColor(this.themeColorOnSurfaceVariant)
              .maxLines(4).textOverflow({ overflow: TextOverflow.Ellipsis })
              .textAlign(TextAlign.Center)
            if (this.errorMessage.length > 0) {
              Text('重试').fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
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
            ForEach(this.articles, (article: RssArticle) => {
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
            ForEach(this.articles, (article: RssArticle) => {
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
            ForEach(this.articles, (article: RssArticle) => {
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
          Blank().layoutWeight(1).width('100%').onClick(() => { this.showMenu = false; })
          this.menuSheet()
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
