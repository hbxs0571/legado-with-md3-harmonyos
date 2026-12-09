/**
 * 首页 Feed 容器，对齐上游 `ui/main/homepage/HomepageModuleFeed.kt`（584 行）。
 *
 * 上游是一个 `LazyVerticalStaggeredGrid(columns = Fixed(gridColumns))`，每个模块先出一个
 * `span = FullLine` 的标题行，再按 `ModuleLoadState` 分派内容：
 * - Loading → `HomepageModuleSkeleton`（按 type 出不同骨架）
 * - Error → 错误卡（可点开详情、可重试）
 * - Buttons → 按钮组
 * - Loaded → 按 type 分派 Banner / Grid / Card / Ranking / GridRanking / Waterfall / InfiniteGrid
 * - Rankings → 每个排行榜源各一套内容，标题行右侧出现源切换 tab
 *
 * 本地的差异只有一处：ArkUI 没有 `LazyVerticalStaggeredGrid` 的同名能力，
 * 用 `Column` 顺序排（每个模块一个块），无限模块内部用 `WaterFlow` 做交错两列。
 * 这个差异只影响「多个模块的块高度互相穿插」这一视觉效果，
 * 模块内的布局与上游逐项一致。
 */
import { CoverSettings, DEFAULT_COVER_SETTINGS } from '../../data/repository/CoverSettingsRepository';
import { AppGlyph } from '../AppGlyph';
import { BODY_SMALL, LABEL_MEDIUM, LABEL_SMALL_EMPHASIZED, TITLE_MEDIUM } from '../typography/TypographyTokens';
import { LoadMoreFooter } from '../booksource/LoadMoreFooter';
import { BookShelfState, SearchBookGridItem } from '../booksource/SearchBookItems';
import {
  HomepageBookItemUi,
  HomepageFeedActions,
  HomepageModuleUi,
  HomepageRankingSourceUi,
  ModuleLoadState,
  homepageConfigInt
} from '../../data/model/HomepageContract';
import { ExploreKind } from '../../bookSource/ExploreKind';
import {
  HomepageBannerModule,
  HomepageButtonGroupModule,
  HomepageCardModule,
  HomepageGridModule,
  HomepageGridRankingModule,
  HomepageModuleSkeleton,
  HomepageRankingModule,
  HomepageWaterfallItem
} from './HomepageModules';
import { Strings } from '../../lib/Strings';

/** 上游 `HomepageModuleFeed.kt:117` `verticalItemSpacing: Dp = 16.dp`。 */
const MODULE_GAP: number = 16;
/** 上游 `:120` `horizontalArrangement = spacedBy(12.dp)`。 */
const MODULE_COLUMN_GAP: number = 12;
/** 上游 `:121` 无限模块默认两列（`gridColumns` 默认 2）。 */
const DEFAULT_GRID_COLUMNS: number = 2;
/** 上游 `:293` 按钮组默认五列。 */
const DEFAULT_BUTTON_COLUMNS: number = 5;
/** 上游 `:334` Grid 默认三列两行。 */
const DEFAULT_GRID_MODULE_COLUMNS: number = 3;
const DEFAULT_GRID_MODULE_ROWS: number = 2;
/** 上游 `:473` GridRanking 默认四行。 */
const DEFAULT_GRID_RANKING_ROWS: number = 4;

/**
 * 模块标题行，对齐上游 `ModuleHeader`（`HomepageModuleFeed.kt:503-555`）。
 *
 * - 有多个排行榜源时，标题位置换成可横滑的源 tab（选中项高亮 primary）
 * - 右侧箭头：`onNavigate` 为空时不出现（上游按钮组不给箭头）
 */
@Component
export struct HomepageModuleHeader {
  @StorageProp('themeColorPrimary') themeColorPrimary: string = '#4C662B';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#4A4C55';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F7F8FA';
  @Prop title: string = '';
  /** 排行榜的源列表；空表示这个模块没有源切换。 */
  @Prop sourceTabs: HomepageRankingSourceUi[] = [];
  @Prop selectedSourceTitle: string = '';
  /** 是否显示右侧「查看全部」箭头；上游按钮组不给箭头。 */
  @Prop showNavigate: boolean = true;
  onSourceSelected: (title: string) => void = (_title: string) => {};
  onNavigate: () => void = () => {};

  /** 上游 `hasSourceTabs = sourceTabItems.size > 1`。 */
  private hasSourceTabs(): boolean {
    return this.sourceTabs.length > 1;
  }

  private tabTitleOf(source: HomepageRankingSourceUi): string {
    return source.title;
  }

  private isSelected(title: string): boolean {
    return this.selectedSourceTitle === title;
  }

  /**
   * 上游 `ModuleHeaderTab` 的配色三态：
   * 选中且需要高亮 → primary；选中但不高亮 → 默认前景；未选中 → onSurfaceVariant 0.72 透明度。
   * ArkTS 没有 `Color.Unspecified`，未选中用 onSurfaceVariant 兑 72% 的方式直接给实色。
   */
  private tabColorOf(title: string, highlightSelected: boolean): string {
    if (this.isSelected(title)) {
      return highlightSelected ? this.themeColorPrimary : this.themeColorTextPrimary;
    }
    return this.themeColorOnSurfaceVariant;
  }

  private tabOpacityOf(title: string): number {
    return this.isSelected(title) ? 1 : 0.72;
  }

  build() {
    Row() {
      if (this.hasSourceTabs()) {
        Scroll() {
          Row({ space: 12 }) {
            ForEach(this.sourceTabs, (source: HomepageRankingSourceUi) => {
              Text(this.tabTitleOf(source))
                .fontSize(TITLE_MEDIUM)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.tabColorOf(source.title, true))
                .opacity(this.tabOpacityOf(source.title))
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .padding({ top: 4, bottom: 4 })
                .onClick(() => {
                  this.onSourceSelected(source.title);
                })
            }, (source: HomepageRankingSourceUi, index: number) => `${source.title}_${index}`)
          }
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .layoutWeight(1)
        .align(Alignment.Start)
      } else {
        Text(this.title)
          .fontSize(TITLE_MEDIUM)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.tabColorOf(this.title, false))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .padding({ top: 4, bottom: 4 })
          .layoutWeight(1)
      }

      if (this.showNavigate) {
        // 上游 `SmallTonalButton(icon = Icons.AutoMirrored.Filled.ArrowForward)`：40×40 圆形 tonal 按钮。
        Row() {
          AppGlyph({ name: 'arrowForward', tint: this.themeColorTextPrimary, glyphSize: 20 })
        }
        .width(40)
        .height(40)
        .borderRadius(20)
        .backgroundColor(this.themeColorSurfaceContainerLow)
        .justifyContent(FlexAlign.Center)
        .alignItems(VerticalAlign.Center)
        .margin({ left: 8 })
        .accessibilityText(Strings.get('view_all'))
        .onClick(() => {
          this.onNavigate();
        })
      }
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
    .padding({ top: 4, bottom: 4 })
  }
}

/**
 * 模块错误卡，对齐上游 `HomepageModuleFeed.kt:196-274`：
 * `errorContainer` 兑 60% 透明度作底，上方一行错误文案，分隔线，下方「重试」。
 * 点整张卡把完整报错交给页面（上游 `onErrorClick(message)` 弹可复制的详情框）。
 */
@Component
export struct HomepageModuleErrorCard {
  @StorageProp('themeColorError') themeColorError: string = '#BA1A1A';
  @StorageProp('themeColorErrorContainer') themeColorErrorContainer: string = '#FFDAD6';
  @Prop message: string = '';
  onRetry: () => void = () => {};
  onOpenDetail: (message: string) => void = (_message: string) => {};

  build() {
    Column() {
      Row({ space: 12 }) {
        AppGlyph({ name: 'info', tint: this.themeColorError, glyphSize: 20 })
        Text(this.message)
          .fontSize(BODY_SMALL)
          .fontColor(this.themeColorError)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 16, bottom: 16 })
      .alignItems(VerticalAlign.Top)

      Row()
        .width('100%')
        .height(1)
        .backgroundColor(this.themeColorError)
        .opacity(0.3)

      Row({ space: 8 }) {
        AppGlyph({ name: 'profileRefresh', tint: this.themeColorError, glyphSize: 18 })
        Text(Strings.get('retry'))
          .fontSize(LABEL_MEDIUM)
          .fontColor(this.themeColorError)
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .alignItems(VerticalAlign.Center)
      .padding({ top: 10, bottom: 10 })
      .onClick(() => {
        this.onRetry();
      })
      .accessibilityText(Strings.get('retry'))
    }
    .width('100%')
    .backgroundColor(this.themeColorErrorContainer)
    .opacity(0.6)
    .borderRadius(16)
    .clip(true)
    .onClick(() => {
      this.onOpenDetail(this.message);
    })
  }
}

/**
 * 首页 Feed 本体。
 *
 * 调用方给出 `modules`（已按当前书源集过滤）与 `actions`；本组件只负责渲染与把用户动作回抛。
 * `state` 的推进（加载、翻页、重试）在 `data/HomepageCoordinator.ets` 与页面侧完成。
 */
@Component
export struct HomepageFeed {
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @Prop modules: HomepageModuleUi[] = [];
  @Prop actions: HomepageFeedActions = new HomepageFeedActions();
  @Prop coverSettings: CoverSettings = DEFAULT_COVER_SETTINGS;
  @Prop isNight: boolean = false;
  /** 每个模块当前选中的排行榜源标题（globalId → title）。 */
  @Prop selectedRankingTitles: Map<string, string> = new Map<string, string>();
  /** 瀑布流容器的实测宽度（vp），用于按列宽给每个卡片显式宽度。 */
  @State private flowWidth: number = 0;
  onSourceSelected: (globalId: string, title: string) => void = (_globalId: string, _title: string) => {};
  onErrorDetail: (message: string) => void = (_message: string) => {};

  /**
   * 上游 `:94-103 processedModules`：把第一个无限模块挪到末尾。
   * 顺序只影响视觉（无限模块承担「继续下滑」的角色），内容不变。
   */
  private orderedModules(): HomepageModuleUi[] {
    const finite: HomepageModuleUi[] = [];
    const infinite: HomepageModuleUi[] = [];
    for (const module of this.modules) {
      if (module.type === 'waterfall' || module.type === 'infiniteGrid') {
        infinite.push(module);
      } else {
        finite.push(module);
      }
    }
    const result: HomepageModuleUi[] = finite.slice(0);
    if (infinite.length > 0) {
      result.push(infinite[0]);
    }
    return result;
  }

  /** 上游 `:134-141`：排行榜模块按选中源取显示状态。 */
  private displayStateOf(module: HomepageModuleUi): ModuleLoadState {
    if (module.state.kind !== 'rankings') {
      return module.state;
    }
    const sources = module.state.rankings;
    const selectedTitle = this.selectedRankingTitles.get(module.globalId);
    if (selectedTitle !== undefined && selectedTitle.length > 0) {
      for (const source of sources) {
        if (source.title === selectedTitle) {
          return source.state;
        }
      }
    }
    if (sources.length > 0) {
      return sources[0].state;
    }
    return ModuleLoadState.loading();
  }

  /** 上游 `:143`：标题行在排行榜态下显示「第一个源的名字」，否则显示模块标题。 */
  private headerTitleOf(module: HomepageModuleUi): string {
    if (module.state.kind === 'rankings' && module.state.rankings.length > 0) {
      return module.state.rankings[0].title;
    }
    return module.title;
  }

  private rankingTabsOf(module: HomepageModuleUi): HomepageRankingSourceUi[] {
    return module.state.kind === 'rankings' ? module.state.rankings : [];
  }

  private selectedRankingTitleOf(module: HomepageModuleUi): string {
    const selected = this.selectedRankingTitles.get(module.globalId);
    if (selected !== undefined && selected.length > 0) {
      return selected;
    }
    if (module.state.kind === 'rankings' && module.state.rankings.length > 0) {
      return module.state.rankings[0].title;
    }
    return '';
  }

  /** 上游 `:153-158`：点标题箭头时带上「选中排行榜源的 url / 标题」回退到模块自身的。 */
  private navigateOf(module: HomepageModuleUi): void {
    let exploreUrl = module.exploreUrl;
    let title = module.title;
    if (module.state.kind === 'rankings') {
      const selectedTitle = this.selectedRankingTitleOf(module);
      for (const source of module.state.rankings) {
        if (source.title === selectedTitle) {
          if (source.url.length > 0) {
            exploreUrl = source.url;
          }
          title = source.title;
          break;
        }
      }
    }
    this.actions.onModuleHeaderClick(module.sourceUrl, exploreUrl, title);
  }

  private gridColumnsOf(module: HomepageModuleUi): number {
    return homepageConfigInt(module.config, 'layout_columns', DEFAULT_GRID_COLUMNS);
  }

  private gridModuleRowsOf(module: HomepageModuleUi): number {
    return homepageConfigInt(module.config, 'layout_rows', DEFAULT_GRID_MODULE_ROWS);
  }

  private gridModuleColumnsOf(module: HomepageModuleUi): number {
    return homepageConfigInt(module.config, 'layout_columns', DEFAULT_GRID_MODULE_COLUMNS);
  }

  private gridRankingRowsOf(module: HomepageModuleUi): number {
    return homepageConfigInt(module.config, 'layout_rows', DEFAULT_GRID_RANKING_ROWS);
  }

  private buttonColumnsOf(module: HomepageModuleUi): number {
    return homepageConfigInt(module.config, 'layout_columns', DEFAULT_BUTTON_COLUMNS);
  }

  /**
   * 按钮组图标表：上游 `ButtonGroupModule.kt:83-96` 从 `layoutConfig` 的 `icons` 映射与 `icon` 单值里取。
   * `layoutConfig` 本身是 JSON，`config` 是加了 `layout_` 前缀的扁平表，所以图标表要回头解析原串。
   */
  private buttonIconMapOf(module: HomepageModuleUi): Map<string, string> {
    const map: Map<string, string> = new Map<string, string>();
    if (module.layoutConfig.length === 0) {
      return map;
    }
    try {
      const root = JSON.parse(module.layoutConfig) as Record<string, Object>;
      const icons = root['icons'];
      if (icons !== undefined && icons !== null && typeof icons === 'object') {
        const record = icons as Record<string, Object>;
        for (const key of Object.keys(record)) {
          const value = record[key];
          if (typeof value === 'string' && (value as string).length > 0) {
            map.set(key, value as string);
          }
        }
      }
    } catch (_) {
      return map;
    }
    return map;
  }

  private buttonDefaultIconOf(module: HomepageModuleUi): string {
    if (module.layoutConfig.length === 0) {
      return '';
    }
    try {
      const root = JSON.parse(module.layoutConfig) as Record<string, Object>;
      const single = root['icon'];
      return typeof single === 'string' ? single as string : '';
    } catch (_) {
      return '';
    }
  }

  private loadedBooksOf(state: ModuleLoadState): HomepageBookItemUi[] {
    return state.kind === 'loaded' ? state.books : [];
  }

  private buttonKindsOf(state: ModuleLoadState): ExploreKind[] {
    return state.kind === 'buttons' ? state.kinds : [];
  }

  /** 点书：把 sharedCoverKey 一并回抛，供共享元素转场。 */
  private openBook(item: HomepageBookItemUi, sharedCoverKey: string): void {
    this.actions.onBookClick(item.book, sharedCoverKey);
  }

  private openBookLong(item: HomepageBookItemUi, sharedCoverKey: string): void {
    this.actions.onBookClick(item.book, sharedCoverKey);
  }

  /**
   * 无限模块的交错两列：上游用 `LazyVerticalStaggeredGrid` 让两列高度自然穿插。
   * 本地用 `WaterFlow`（`columnsTemplate` 按 `layout_columns` 生成）承载，
   * 每个 `FlowItem` 就是一条瀑布流卡。
   */
  @Builder
  InfiniteContent(module: HomepageModuleUi, state: ModuleLoadState) {
    Column() {
      WaterFlow() {
        ForEach(this.loadedBooksOf(state), (item: HomepageBookItemUi, index: number) => {
          FlowItem() {
            HomepageWaterfallItem({
              item: item,
              // WaterFlow 里子项的 width('100%') 参照的是 WaterFlow 总宽而不是列宽，
              // 会横向溢出到整行（实测 FlowItem 563px 而卡片内部 1168px）。
              // 这里按列宽显式给宽度，量不到时退回 '100%'。
              itemWidth: this.waterfallItemWidthOf(module),
              coverSettings: this.coverSettings,
              isNight: this.isNight,
              sharedKey: `book-cover:home:${module.globalId}:${index}:${item.book.bookUrl}`,
              onSelect: () => {
                this.openBook(item, `book-cover:home:${module.globalId}:${index}:${item.book.bookUrl}`);
              },
              onLongPress: () => {
                this.openBookLong(item, `book-cover:home:${module.globalId}:${index}:${item.book.bookUrl}`);
              }
            })
          }
        }, (item: HomepageBookItemUi, index: number) => `${module.globalId}_${item.book.bookUrl}_${index}`)
      }
      .columnsTemplate(this.columnsTemplateOf(module))
      .columnsGap(MODULE_COLUMN_GAP)
      .rowsGap(MODULE_GAP)
      .width('100%')
      .cachedCount(2)
      .onAreaChange((_oldValue: Area, newValue: Area) => {
        const width = Number(newValue.width);
        if (width > 0 && Math.abs(width - this.flowWidth) > 0.5) {
          this.flowWidth = width;
        }
      })

      if (state.kind === 'loaded') {
        LoadMoreFooter({
          isLoading: state.isLoadingMore,
          errorMsg: '',
          isEnd: !state.hasMore,
          autoLoad: false,
          onRetry: () => {
            this.actions.onLoadMoreModule(module.globalId);
          }
        })
      }
    }
    .width('100%')
  }

  /**
   * 瀑布流单列宽度：`(总宽 - 列间距 × (列数-1)) / 列数`。
   * 还没量到宽度时返回 0，交给调用方退回 `'100%'`。
   */
  private waterfallItemWidthOf(module: HomepageModuleUi): number {
    if (this.flowWidth <= 0) {
      return 0;
    }
    const columns = Math.max(1, this.gridColumnsOf(module));
    const gaps = MODULE_COLUMN_GAP * (columns - 1);
    return Math.max(1, (this.flowWidth - gaps) / columns);
  }

  /** 生成 `1fr 1fr …` 形式的列模板，列数来自 `layout_columns`。 */
  private columnsTemplateOf(module: HomepageModuleUi): string {
    const columns = this.gridColumnsOf(module);
    const parts: string[] = [];
    for (let index = 0; index < columns; index++) {
      parts.push('1fr');
    }
    return parts.join(' ');
  }

  @Builder
  LoadedContent(module: HomepageModuleUi, state: ModuleLoadState) {
    if (module.type === 'waterfall' || module.type === 'infiniteGrid') {
      this.InfiniteContent(module, state)
    } else if (module.type === 'grid') {
      HomepageGridModule({
        books: this.loadedBooksOf(state),
        columns: this.gridModuleColumnsOf(module),
        maxRows: this.gridModuleRowsOf(module),
        coverSettings: this.coverSettings,
        isNight: this.isNight,
        keySourceId: `home:${module.globalId}:grid`,
        onSelect: (item: HomepageBookItemUi, sharedCoverKey: string) => {
          this.openBook(item, sharedCoverKey);
        },
        onLongPress: (item: HomepageBookItemUi, sharedCoverKey: string) => {
          this.openBookLong(item, sharedCoverKey);
        }
      })
    } else if (module.type === 'banner') {
      HomepageBannerModule({
        books: this.loadedBooksOf(state),
        coverSettings: this.coverSettings,
        isNight: this.isNight,
        keySourceId: `home:${module.globalId}:banner`,
        onSelect: (item: HomepageBookItemUi, sharedCoverKey: string) => {
          this.openBook(item, sharedCoverKey);
        },
        onLongPress: (item: HomepageBookItemUi, sharedCoverKey: string) => {
          this.openBookLong(item, sharedCoverKey);
        }
      })
    } else if (module.type === 'card') {
      HomepageCardModule({
        books: this.loadedBooksOf(state),
        coverSettings: this.coverSettings,
        isNight: this.isNight,
        keySourceId: `home:${module.globalId}:card`,
        onSelect: (item: HomepageBookItemUi, sharedCoverKey: string) => {
          this.openBook(item, sharedCoverKey);
        },
        onLongPress: (item: HomepageBookItemUi, sharedCoverKey: string) => {
          this.openBookLong(item, sharedCoverKey);
        }
      })
    } else if (module.type === 'ranking') {
      HomepageRankingModule({
        books: this.loadedBooksOf(state),
        coverSettings: this.coverSettings,
        isNight: this.isNight,
        keySourceId: `home:${module.globalId}:ranking`,
        onSelect: (item: HomepageBookItemUi, sharedCoverKey: string) => {
          this.openBook(item, sharedCoverKey);
        },
        onLongPress: (item: HomepageBookItemUi, sharedCoverKey: string) => {
          this.openBookLong(item, sharedCoverKey);
        }
      })
    } else if (module.type === 'gridRanking') {
      HomepageGridRankingModule({
        books: this.loadedBooksOf(state),
        rows: this.gridRankingRowsOf(module),
        coverSettings: this.coverSettings,
        isNight: this.isNight,
        keySourceId: `home:${module.globalId}:grid-ranking`,
        onSelect: (item: HomepageBookItemUi, sharedCoverKey: string) => {
          this.openBook(item, sharedCoverKey);
        },
        onLongPress: (item: HomepageBookItemUi, sharedCoverKey: string) => {
          this.openBookLong(item, sharedCoverKey);
        }
      })
    }
  }

  @Builder
  ModuleBlock(module: HomepageModuleUi) {
    Column({ space: 8 }) {
      HomepageModuleHeader({
        title: this.headerTitleOf(module),
        sourceTabs: this.rankingTabsOf(module),
        selectedSourceTitle: this.selectedRankingTitleOf(module),
        // 上游 `:157`：按钮组不给「查看全部」箭头。
        showNavigate: module.type !== 'buttonGroup',
        onSourceSelected: (title: string) => {
          this.onSourceSelected(module.globalId, title);
        },
        onNavigate: () => {
          this.navigateOf(module);
        }
      })

      if (this.displayStateOf(module).kind === 'loading') {
        HomepageModuleSkeleton({
          moduleType: module.type,
          columns: this.gridModuleColumnsOf(module),
          rows: this.gridModuleRowsOf(module)
        })
      } else if (this.displayStateOf(module).kind === 'error') {
        HomepageModuleErrorCard({
          message: this.displayStateOf(module).message,
          onRetry: () => {
            this.actions.onRetryModule(module.globalId);
          },
          onOpenDetail: (message: string) => {
            this.onErrorDetail(message);
          }
        })
      } else if (this.displayStateOf(module).kind === 'buttons') {
        HomepageButtonGroupModule({
          kinds: this.buttonKindsOf(this.displayStateOf(module)),
          columns: this.buttonColumnsOf(module),
          iconMap: this.buttonIconMapOf(module),
          defaultIcon: this.buttonDefaultIconOf(module),
          onKindClick: (kind: ExploreKind) => {
            this.actions.onKindUrlClick(module.sourceUrl, kind.url, kind.title);
          }
        })
      } else if (this.displayStateOf(module).kind === 'loaded') {
        this.LoadedContent(module, this.displayStateOf(module))
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Column() {
      if (this.orderedModules().length === 0) {
        // 上游 `:89-92`：模块为空时居中一行提示（`homepage_add_module_definition`）。
        Text('在书源管理中添加首页模块')
          .fontSize(BODY_SMALL)
          .fontColor(this.themeColorTextSecondary)
          .width('100%')
          .textAlign(TextAlign.Center)
          .padding({ top: 64, bottom: 64 })
      } else {
        ForEach(this.orderedModules(), (module: HomepageModuleUi) => {
          this.ModuleBlock(module)
        }, (module: HomepageModuleUi) => `${module.globalId}_${module.state.kind}`)
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}
