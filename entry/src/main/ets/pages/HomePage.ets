import { HEADER_COLLAPSE_THRESHOLD, HEADER_EXPAND_THRESHOLD } from '../components/UiTokens';
import { cardRadiusOf } from '../data/model/ThemeCardStyle';
import curves from '@ohos.curves';
import { Book } from '../model/Book';
import { BookRepository } from '../data/repository/BookRepository';
import { BookSourceRepository } from '../data/repository/BookSourceRepository';
import { BookCover } from '../components/BookCover';
import { AppGlyph, AppGlyphName } from '../components/AppGlyph';
import { AppTopBar, TopBarButton } from '../components/TopBar';
import { HomeDashboardSection, HOME_DASHBOARD_SECTIONS } from '../data/repository/HomeDashboardSettingsRepository';
import { UiMenuItem, UiMenuPanel } from '../components/UiMenu';
import { UiSwitchControl } from '../components/UiSwitchControl';
import { PullRefreshIndicator } from '../components/PullRefreshIndicator';
import { DEFAULT_DAILY_READING_GOAL_MINUTES, MAX_DAILY_READING_GOAL_MINUTES } from '../data/repository/HomeDashboardSettingsRepository';
import { BODY_MEDIUM, BODY_SMALL, HEADLINE_MEDIUM, LABEL_LARGE, LABEL_MEDIUM, LABEL_SMALL, TITLE_MEDIUM, TITLE_SMALL } from '../components/typography/TypographyTokens';
import { i18n, intl } from '@kit.LocalizationKit';
import { HomepageFeed } from '../components/homepage/HomepageFeed';
import { HomepageCoordinator } from '../bookSource/HomepageCoordinator';
import {
  HomepageFeedActions,
  HomepageModuleUi,
  ModuleLoadState
} from '../data/model/HomepageContract';
import { HomepageModule } from '../model/HomepageModule';
import { HomepageModuleRepository } from '../data/repository/HomepageModuleRepository';
import { SearchBookItem } from '../bookSource/SourceModels';
import { AppLog } from '../lib/AppLog';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { CoverSettings, DEFAULT_COVER_SETTINGS } from '../data/repository/CoverSettingsRepository';
import { pasteboard } from '@kit.BasicServicesKit';
import { appContainer } from '../di/AppContainer';
import { Strings } from '../lib/Strings';
import { UiStateStore, UiStateValue } from '../lib/UiStateStore';

/** 首页右上角菜单的宽度，与详情页溢出菜单同口径。 */
const HOME_MENU_WIDTH: number = 260;

/**
 * 界面态命名空间（批11e）。上游 `HomepageModuleFeed.kt:104` 的 `selectedRankingSources`
 * 是 `rememberSaveable { mutableStateOf(hashMapOf<String, String>()) }`——排行榜模块里
 * 用户手动切过的源标题，进程回收后回来还要停在那个源上。
 */
const HOME_UI_NAMESPACE: string = 'home';

/** 排行榜选中源的落盘分隔符：记录用换行，字段用制表符（globalId 与标题都不会含这两个字符）。 */
const RANKING_SOURCE_RECORD_SEP: string = '\n';
const RANKING_SOURCE_FIELD_SEP: string = '\t';

@Component
export struct HomePage {
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  /** WebDAV 卡副标题的常态色，上游 `onSurfaceVariant`。 */
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#45483D';
  /** WebDAV 卡副标题的失败色，上游 `colorScheme.error`。 */
  @StorageProp('themeColorError') themeColorError: string = '#BA1A1A';
  /**
   * 三个按钮的容器色。上游 `SmallTonalButton` 走 `SeriesIconButtonStyle.Tonal`，
   * 容器色解析成 `surfaceContainerLow`（`SeriesIconButton.kt:280`），禁用态换成 `outlineVariant`
   * （`SeriesIconButton.kt:288-292`）。本地 `themeColorSurfaceSecondary` 就是 surfaceContainerLow，
   * `themeColorOutlineVariant` 就是 outlineVariant（`data/ThemePalette.ets:1174`/`:1155`）。
   */
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#F0F1F5';
  @StorageProp('themeColorOutlineVariant') themeColorOutlineVariant: string = '#C5C8BA';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @StorageProp('themeItemBackground') themeItemBackground: string = '';
  /**
   * 底部内缩档的两个输入，由 `pages/Index.ets` 的 `publishTopBottomBarStyle()` 广播。
   * 上游 `HomepageModuleFeed.kt:126`：`contentPadding(bottom = if (useFloatingBottomBar || enableBlur) 120.dp else 8.dp)`。
   */
  @StorageProp('themeUseFloatingBottomBar') themeUseFloatingBottomBar: boolean = false;
  @StorageProp('themeEnableBlur') themeEnableBlur: boolean = false;
  /**
   * 形状两键。首页四张卡在上游都是 `GlassCard`（`HomepageModuleFeed.kt:193` 等）且不传
   * `cornerRadius`，走默认值；`GlassCard.kt:78-82` 在「覆盖卡片圆角」打开时用全局值覆盖。
   * 本地这四张卡各写了一个接近值，未覆盖时保留它们，覆盖时统一跟随。
   */
  @StorageProp('themeCardOverride') themeCardOverride: boolean = false;
  @StorageProp('themeCardRadius') themeCardRadius: number = 16;
  @Prop books: Book[] = [];
  /** 封面显示偏好，透传给首页 Feed 的书卡（上游走 LocalCoverSettings 组合本地）。 */
  @Prop coverSettings: CoverSettings = DEFAULT_COVER_SETTINGS;
  @Prop totalReadTimeMs: number = 0;
  // 今日阅读目标：由 Index 从偏好与今日阅读记录灌入，本页只显示与编辑（回写走 onGoalChange）。
  @Prop goalMinutes: number = DEFAULT_DAILY_READING_GOAL_MINUTES;
  @Prop todayReadMinutes: number = 0;
  /**
   * WebDAV 卡四态，照上游 `HomeViewModel.kt:363-368` 的 `HomeBackupState`：
   * `latestBackupName` 非空即有备份（`latest != null`），`backupLoading` 是 `isLoading`，
   * `backupLoadError` 是 `isLoadError`，`backupActionRunning` 是 `isActionRunning`。
   * 副标题文案的先后顺序也照上游 `HomeScreen.kt:1173-1195` 的 when 分支：加载中 → 有备份 → 失败 → 无备份。
   */
  @Prop latestBackupName: string = '';
  /** 最新备份的毫秒时间戳，0 表示没有；上游显示的是格式化后的时间而不是文件名。 */
  @Prop latestBackupTime: number = 0;
  @Prop backupLoading: boolean = false;
  @Prop backupLoadError: boolean = false;
  @Prop backupActionRunning: boolean = false;
  /** 上游 `HomeIntent.BackupClick` / `RestoreClick` / `BackupSettingsClick` / `RetryBackupInfo`。 */
  onBackupClick: () => void = () => {};
  onRestoreClick: () => void = () => {};
  onRetryBackupInfo: () => void = () => {};
  /**
   * 备份/恢复选项弹层：'' 关闭 / 'backup' 备份三选一 / 'restore' 恢复二选一。
   * 上游是 `HomeSheet.BackupOptions` 与 `HomeSheet.RestoreOptions` 两个 sheet
   * （`HomeScreen.kt:1375-1399`），本地复用本组件已有的那一个 bindSheet（同组件只能挂一个）。
   */
  @Prop backupSheet: string = '';
  onSelectBackupDestination: (destination: string) => void = (_destination: string) => {};
  onSelectRestoreDestination: (destination: string) => void = (_destination: string) => {};
  onDismissBackupSheet: () => void = () => {};
  onGoalChange: (minutes: number) => void = (_minutes: number) => {};
  onOpenBook: (book: Book) => void = () => {};
  onOpenBookInfo: (book: Book) => void = () => {};
  onOpenBookshelf: () => void = () => {};
  onOpenReadRecords: () => void = () => {};
  onOpenBackup: () => void = () => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};
  @Prop visibleSections: HomeDashboardSection[] = [...HOME_DASHBOARD_SECTIONS];
  onSectionVisibilityChange: (section: HomeDashboardSection, visible: boolean) => void = (_section: HomeDashboardSection, _visible: boolean) => {};
  /** 下拉刷新：由 Index 重读 books 与阅读记录后返回。 */
  onPullRefresh: () => Promise<void> = async () => {};
  /**
   * 首页 Feed 模块标题箭头 / 按钮组分类：跳到探索结果页。
   * 上游 `HomeScreen.kt:147-151` 的 `onOpenExploreShow(title, sourceUrl, exploreUrl)`。
   */
  onOpenExploreShow: (title: string, sourceUrl: string, exploreUrl: string) => void =
    (_title: string, _sourceUrl: string, _exploreUrl: string) => {};
  /**
   * 首页 Feed 点一本书：带共享封面键进详情页。
   * 上游 `HomepageFeedActions.onBookClick(book, sharedCoverKey)` 最终走 `onBookClick`，
   * 与探索结果页同一条链路。
   */
  onOpenOnlineBookWithKey: (book: SearchBookItem, sharedCoverKey: string) => void =
    (_book: SearchBookItem, _sharedCoverKey: string) => {};
  @State showHomeOptions: boolean = false;
  @State moreMenuVisible: boolean = false;
  @State refreshing: boolean = false;
  /** 下拉已过触发阈值（松手就会刷新），只喂给自绘指示器换图标用。 */
  @State refreshArmed: boolean = false;
  /** 当前下拉距离（vp），来自 Refresh.onOffsetChange，用来驱动指示器齿轮跟手旋转。 */
  @State refreshPullOffset: number = 0;
  @State collapsedHeader: boolean = false;
  // 设定阅读目标对话框：铅笔按钮打开，确认回写偏好。
  @State showGoalDialog: boolean = false;
  @State goalDraft: string = '';
  /**
   * 首页 Feed 的模块列表（上游 `HomepageUiState.modules`）。
   * 每个 `HomepageModuleUi.state` 承载该模块的加载态/内容，整体替换数组才触发重绘
   * （ArkTS 的 `@State` 数组不跟踪元素内部字段）。
   */
  @State homepageModules: HomepageModuleUi[] = [];
  /** 每个模块当前选中的排行榜源标题（上游 `selectedRankingSources`，按 globalId 索引）。 */
  @State selectedRankingTitles: Map<string, string> = new Map<string, string>();
  /** 错误详情对话框的正文；空串表示不显示（上游 `errorMessage`）。 */
  @State errorDetailMessage: string = '';
  private homeScroller: Scroller = new Scroller();

  /**
   * 首页 Feed：进页时同步模块定义并逐个加载首屏。
   *
   * 对齐上游 `HomepageViewModel.kt:420-464 syncModulesFromSource` + `:466-582 loadModule`：
   * 先按书源 JSON 的 `homepageModules` 把模块行写进库（用户自建/未变化的跳过），
   * 再把模块行投影成界面模型，然后并发把每个模块的首屏内容取回来。
   */
  aboutToAppear(): void {
    // 批11e：上游 `HomepageModuleFeed.kt:104` 的 `selectedRankingSources` 是 `rememberSaveable`。
    // 落盘形态是「globalId<TAB>标题」逐行拼接——`preferences` 只收标量，装不下 Map。
    UiStateStore.open(this.getUIContext().getHostContext() as Context);
    const saved = UiStateStore.getString(HOME_UI_NAMESPACE, 'selectedRankingTitles', '');
    if (saved.length > 0) {
      const restored: Map<string, string> = new Map<string, string>();
      for (const record of saved.split(RANKING_SOURCE_RECORD_SEP)) {
        const fields: string[] = record.split(RANKING_SOURCE_FIELD_SEP);
        if (fields.length === 2 && fields[0].length > 0) {
          restored.set(fields[0], fields[1]);
        }
      }
      this.selectedRankingTitles = restored;
    }
    this.reloadHomepageModules();
  }

  aboutToDisappear(): void {
    // 批11e：与 `aboutToAppear` 的读取成对。
    const records: string[] = [];
    this.selectedRankingTitles.forEach((title: string, globalId: string) => {
      records.push(`${globalId}${RANKING_SOURCE_FIELD_SEP}${title}`);
    });
    const values = new Map<string, UiStateValue>();
    values.set('selectedRankingTitles', records.join(RANKING_SOURCE_RECORD_SEP));
    void UiStateStore.commit(this.getUIContext().getHostContext() as Context, HOME_UI_NAMESPACE, values);
  }

  /** 重读模块行 → 同步 → 重新投影 → 逐个加载；下拉刷新也走这里。 */
  private async reloadHomepageModules(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    try {
      // 同步要遍历书源表，而 `BookSourceRepository` 的缓存只在 `load()` 后非空。
      // 首页是应用启动后的第一屏之一，用户可能从没进过发现页/搜索页，不在这里读一次
      // 就会拿到空列表，模块永远同步不进来。
      await appContainer().bookSource.load(context);
      await appContainer().homepageModule.load(context);
      await HomepageCoordinator.syncAllSources(context);
    } catch (error) {
      // 同步失败不该让首页整块空白：下面仍按库里已有的模块渲染。
      AppLog.put('首页模块同步失败：' + (error instanceof Error ? error.message : String(error)));
    }
    const rows: HomepageModule[] = appContainer().homepageModule.getAll();
    const states: Map<string, ModuleLoadState> = new Map<string, ModuleLoadState>();
    for (const module of this.homepageModules) {
      states.set(module.globalId, module.state);
    }
    this.homepageModules = HomepageCoordinator.modulesOf(rows, states);
    // 上游 `loadModule` 是每个模块各自独立加载，一个失败不影响其他。
    for (const module of this.homepageModules) {
      this.loadModuleState(module);
    }
  }

  /** 取单个模块的首屏内容并替换它的 `state`（整体换数组触发重绘）。 */
  private loadModuleState(module: HomepageModuleUi): void {
    HomepageCoordinator.loadModule(module, this.books).then((state: ModuleLoadState) => {
      this.replaceModuleState(module.globalId, state);
    }).catch((error: Error) => {
      this.replaceModuleState(module.globalId, ModuleLoadState.error(error.message));
    });
  }

  /** 按 globalId 替换某个模块的加载态。 */
  private replaceModuleState(globalId: string, state: ModuleLoadState): void {
    const next: HomepageModuleUi[] = [];
    let changed = false;
    for (const module of this.homepageModules) {
      if (module.globalId !== globalId) {
        next.push(module);
        continue;
      }
      const updated = new HomepageModuleUi();
      updated.sourceUrl = module.sourceUrl;
      updated.setName = module.setName;
      updated.globalId = module.globalId;
      updated.type = module.type;
      updated.title = module.title;
      updated.exploreUrl = module.exploreUrl;
      updated.customSetId = module.customSetId;
      updated.layoutConfig = module.layoutConfig;
      updated.config = module.config;
      updated.state = state;
      next.push(updated);
      changed = true;
    }
    if (changed) {
      this.homepageModules = next;
    }
  }

  private moduleOf(globalId: string): HomepageModuleUi | undefined {
    for (const module of this.homepageModules) {
      if (module.globalId === globalId) { return module; }
    }
    return undefined;
  }

  /** 无限模块触底翻页（上游 `loadMoreModule(globalId)`）。 */
  private async loadMoreModule(globalId: string): Promise<void> {
    const module = this.moduleOf(globalId);
    if (module === undefined) { return; }
    const current = module.state;
    if (current.kind !== 'loaded' || current.isLoadingMore || !current.hasMore) { return; }
    this.replaceModuleState(globalId, ModuleLoadState.loaded(current.books, current.hasMore, true, current.page));
    const state = await HomepageCoordinator.loadMoreModule(module, this.books);
    this.replaceModuleState(globalId, state);
  }

  /** 重试某个模块（上游 `retryModule(globalId)`）。 */
  private retryModule(globalId: string): void {
    const module = this.moduleOf(globalId);
    if (module === undefined) { return; }
    this.replaceModuleState(globalId, ModuleLoadState.loading());
    this.loadModuleState(module);
  }

  /** 点模块标题箭头：带当前选中的排行榜源跳到探索结果页。 */
  private openModuleExplore(sourceUrl: string, exploreUrl: string, title: string): void {
    this.onOpenExploreShow(title, sourceUrl, exploreUrl);
  }

  /** 点按钮组里的一个分类。 */
  private openModuleKind(sourceUrl: string, url: string, title: string): void {
    this.onOpenExploreShow(title, sourceUrl, url);
  }

  /**
   * 首页 Feed 的六个回调（上游 `HomepageFeedActions`）。
   * 每次 build 现造一份：它只是闭包集合，不持有状态。
   */
  private homepageActions(): HomepageFeedActions {
    const actions = new HomepageFeedActions();
    actions.onModuleHeaderClick = (sourceUrl: string, exploreUrl: string, title: string) => {
      this.openModuleExplore(sourceUrl, exploreUrl, title);
    };
    actions.onRetryModule = (globalId: string) => {
      this.retryModule(globalId);
    };
    actions.onLoadMoreModule = (globalId: string) => {
      this.loadMoreModule(globalId);
    };
    actions.onBookClick = (book: SearchBookItem, sharedCoverKey: string) => {
      this.onOpenOnlineBookWithKey(book, sharedCoverKey);
    };
    actions.onKindUrlClick = (sourceUrl: string, url: string, title: string) => {
      this.openModuleKind(sourceUrl, url, title);
    };
    actions.onRefreshButtonGroup = (globalId: string) => {
      this.retryModule(globalId);
    };
    return actions;
  }

  /** 切换某个模块的排行榜源。 */
  private selectRankingSource(globalId: string, title: string): void {
    const next: Map<string, string> = new Map<string, string>();
    this.selectedRankingTitles.forEach((value: string, key: string) => {
      next.set(key, value);
    });
    next.set(globalId, title);
    this.selectedRankingTitles = next;
  }

  /**
   * 下拉刷新。
   *
   * 上游对应 HomepageViewModel.kt:648-663 的 onRefresh()：取消在途加载、重新从各模块
   * 拉一遍、全部结束后把 isRefreshing 置回 false。本地首页的数据源是 books 表、
   * read_record 表与 homepage_modules 表，所以除了 Index.refreshHomeFromPull 重读前两张，
   * 这里还要把模块定义重新同步并逐个重拉。
   */
  private async handlePullToRefresh(): Promise<void> {
    if (this.refreshing) { return; }
    this.refreshing = true;
    try {
      await this.onPullRefresh();
      await this.reloadHomepageModules();
    } catch (_) {
      // 刷新失败不该把界面卡在转圈状态，只收掉指示器。
    } finally {
      this.refreshing = false;
    }
  }

  /**
   * 自绘指示器。
   *
   * `Refresh` 的自定义入口有 `builder`（CustomBuilder，API 10）与 `refreshingContent`
   * （ComponentContent，API 12）两个，同时设时 builder 不生效。
   * 这里选 builder：它的类型就是箭头函数，在 struct 里直接写最省事；
   * refreshingContent 要另外构造 ComponentContent，在 @Component 里用不方便。
   * 代价是 API 12 的注记说 builder 在刷新过程中可能被销毁重建——对本地这个
   * 只有一个静态圆片的指示器没有影响（重建后状态从 @State 重读，画面一致）。
   */
  @Builder
  private RefreshIndicatorBuilder() {
    PullRefreshIndicator({
      armed: this.refreshArmed,
      refreshing: this.refreshing,
      pullDistance: this.refreshPullOffset
    });
  }

  private sectionTitle(section: HomeDashboardSection): string {
    if (section === 'recentBook') { return '最近阅读'; }
    if (section === 'totalBooks') { return '累计阅读'; }
    if (section === 'totalTime') { return '阅读时长'; }
    if (section === 'recentBooks') { return '最近阅读记录'; }
    if (section === 'dailyGoal') { return '今日阅读目标'; }
    return Strings.get('home_webdav_backup');
  }

  @Builder
  private MoreMenu() {
    // 菜单内容交给 UiMenuPanel 画（浅容器 + 深卡片），不再用系统 Menu。
    UiMenuPanel({
      items: this.moreMenuItems(),
      panelWidth: HOME_MENU_WIDTH,
      onSelect: (key: string) => {
        this.moreMenuVisible = false;
        if (key === 'home_sections') { this.showHomeOptions = true; }
      }
    })
  }

  private moreMenuItems(): UiMenuItem[] {
    return [{ key: 'home_sections', title: Strings.get('home_dashboard_settings') }];
  }

  @Builder homeTopActions() {
    // 上游 `HomeScreen.kt:448-452`：设置图标对应首页模块管理，文案取 `R.string.homepage_module_manage`。
    TopBarButton({
      icon: 'settings',
      showDivider: false,
      accessibilityLabel: Strings.get('homepage_module_manage'),
      onSelect: () => { this.showHomeOptions = !this.showHomeOptions; }
    })
    // menuMode: true 让 TopBarButton 不注册自己的 onClick，点击手势交给外层 bindPopup。
    // 上游 `HomeScreen.kt:454-457`：溢出菜单入口取 `R.string.more_menu`。
    TopBarButton({ icon: 'more', menuMode: true, accessibilityLabel: Strings.get('more_menu') })
      .onClick(() => { this.moreMenuVisible = !this.moreMenuVisible; })
      .bindPopup(this.moreMenuVisible, {
        builder: this.MoreMenu,
        placement: Placement.BottomRight,
        popupColor: '#00000000',
        enableArrow: false,
        autoCancel: true,
        width: HOME_MENU_WIDTH,
        onStateChange: (event: PopupStateChangeParam) => { this.moreMenuVisible = event.isVisible; }
      })
  }

  private getLocalBooks(): Book[] {
    return this.books.filter((book: Book) => appContainer().book.isPersistableBook(book));
  }

  /**
   * 首页卡片圆角。四张卡（最近阅读 / 今日目标 / WebDAV 备份 / 摘要）在上游都不传
   * `cornerRadius`，走 `MiuixCardDefaults.CornerRadius`；本地此前分别写死 17/16/16/14。
   * 未开「覆盖卡片圆角」时保留这些值（与上游「不传即默认」的观感一致），
   * 打开后统一由全局值接管（`GlassCard.kt:78-82`）。
   */
  private homeCardRadius(perCardRadius: number): number {
    return cardRadiusOf(this.themeCardOverride, this.themeCardRadius, perCardRadius);
  }

  private getRecentBook(): Book {
    const localBooks = this.getLocalBooks();
    for (let index = localBooks.length - 1; index >= 0; index--) {
      const book = localBooks[index];
      if (book !== undefined && book.contentPath !== undefined) {
        return book;
      }
    }
    const localBook = localBooks[localBooks.length - 1];
    if (localBook !== undefined) {
      return localBook;
    }
    return this.books[0] ?? {
      id: '', title: '', author: '', category: '', lastChapter: '', progress: 0, isLocal: true
    };
  }

  /** 最近阅读卡副标题：EPUB 显示元数据作者，其余按本地格式给不写死兜底的标签。 */
  private recentBookSubtitle(): string {
    const book = this.getRecentBook();
    if (book.format === 'epub') { return book.author.length > 0 ? book.author : '本地 EPUB'; }
    if (book.format === 'pdf') { return '本地 PDF'; }
    if (book.format === 'mobi') { return '本地 MOBI'; }
    if (book.format === 'umd') { return '本地 UMD'; }
    if (book.format === 'txt') { return '本地 TXT'; }
    return Strings.get('local');
  }

  private getRecentBooks(): Book[] {
    const localBooks = this.getLocalBooks();
    const start = Math.max(0, localBooks.length - 6);
    return localBooks.slice(start).reverse();
  }

  private openBook(book: Book): void {
    if (appContainer().book.isBodyMissing(book)) {
      this.onOpenBookInfo(book);
    } else {
      this.onOpenBook(book);
    }
  }

  private getRecentBookProgress(book: Book): number {
    return Math.max(0, Math.min(100, book.progress));
  }

  private getLocalBookCount(): number {
    return this.getLocalBooks().length;
  }

  private getReadTimeLabel(): string {
    const totalHours = this.totalReadTimeMs / 3600000;
    return totalHours.toFixed(1);
  }

  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private goalContext: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);

  private drawGoalArc(): void {
    const width = this.goalContext.width;
    const height = this.goalContext.height;
    const centerX = width / 2;
    const centerY = height - 10;
    const radius = Math.min(width * 0.4, height * 0.82);
    const progress = this.goalMinutes > 0 ? Math.min(1, this.todayReadMinutes / this.goalMinutes) : 0;
    this.goalContext.clearRect(0, 0, width, height);
    this.goalContext.beginPath();
    this.goalContext.arc(centerX, centerY, radius, Math.PI, 0, false);
    this.goalContext.strokeStyle = '#353741';
    this.goalContext.lineWidth = width * 0.044;
    this.goalContext.lineCap = 'round';
    this.goalContext.stroke();
    this.goalContext.beginPath();
    this.goalContext.arc(centerX, centerY, radius, Math.PI, Math.PI * (1 - progress), false);
    this.goalContext.strokeStyle = '#AFC2FF';
    this.goalContext.lineWidth = width * 0.044;
    this.goalContext.lineCap = 'round';
    this.goalContext.stroke();
  }

  build() {
    Column() {
      AppTopBar({
        title: Strings.get('home'),
        collapsed: this.collapsedHeader,
        actions: () => { this.homeTopActions() }
      })
      Refresh({
        refreshing: this.refreshing,
        builder: () => { this.RefreshIndicatorBuilder(); }
      }) {
        // 内容层用 `.position({ x: 0, y: 0 })`（见链首）钉在本来的位置：不设它，Refresh
        // 会依据下拉距离把整个子组件往下推，观感是「整页被拖下去」。上游 PullToRefreshBox
        // 只有指示器进出、内容不动（refresh.d.ts:100-104 的原话：给子组件设 position 后，
        // 子组件相对 Refresh 的位置固定，不随下拉手势下移）。
        Scroll(this.homeScroller) {
        Column() {
          if (this.visibleSections.includes('recentBook') && this.getLocalBooks().length > 0) {
            Stack({ alignContent: Alignment.Bottom }) {
            Column() {
              Row() {
                AppGlyph({ name: 'book', tint: this.themeColorAccent, glyphSize: 20 })
                Text(appContainer().book.isBodyMissing(this.getRecentBook()) ? '已恢复书目 · 缺少正文' : '最近阅读')
                  .fontSize(BODY_MEDIUM).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextSecondary).margin({ left: 10 })
              }.margin({ bottom: 10 })
              Row() {
                BookCover({ book: this.getRecentBook(), mini: true, displayWidth: 56, displayHeight: 78 })
                Column() {
                  Text(this.getRecentBook().title).fontSize(BODY_MEDIUM).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
                  Text(this.recentBookSubtitle()).fontSize(BODY_SMALL).fontColor('#B6B8C2').margin({ top: 6 })
                  Text(this.getRecentBook().lastChapter).fontSize(BODY_SMALL).fontColor('#B6B8C2').margin({ top: 6 })
                }.alignItems(HorizontalAlign.Start).layoutWeight(1).margin({ left: 14 })
                Text(`${Math.round(this.getRecentBookProgress(this.getRecentBook()))}%`).fontSize(LABEL_SMALL).fontColor('#D7DFFB').padding({ left: 9, right: 9, top: 6, bottom: 6 }).backgroundColor('#383D50').borderRadius(8)
              }.width('100%')
            }.width('100%').padding({ left: 16, right: 16, top: 16, bottom: 14 })
            Progress({ value: this.getRecentBookProgress(this.getRecentBook()), total: 100, type: ProgressType.Linear })
              .width('100%').height(3).color(this.themeColorAccent).backgroundColor('#3A3B43')
              .animation({ duration: 300, curve: Curve.EaseInOut })
            }.width('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)).borderRadius(this.homeCardRadius(17)).backgroundImage(this.themeItemBackground.length > 0 ? `file://${this.themeItemBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
              .onClick(() => this.openBook(this.getRecentBook()))
          } else if (this.visibleSections.includes('recentBook')) {
            Column() {
              Row() {
                AppGlyph({ name: 'book', tint: this.themeColorAccent, glyphSize: 20 })
                Text('最近阅读').fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextSecondary).margin({ left: 10 })
              }.alignSelf(ItemAlign.Start)
              Blank().layoutWeight(1)
              Text(Strings.get('home_no_recent_reading')).fontSize(TITLE_SMALL).fontColor('#AEB0BA').alignSelf(ItemAlign.Center)
              Blank().layoutWeight(1)
            }.width('100%').height(160).padding({ left: 16, right: 16, top: 16, bottom: 14 }).justifyContent(FlexAlign.Center)
              .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)).borderRadius(this.homeCardRadius(17)).alignItems(HorizontalAlign.Center).backgroundImage(this.themeItemBackground.length > 0 ? `file://${this.themeItemBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
          }
          if (this.visibleSections.includes('totalBooks') || this.visibleSections.includes('totalTime')) {
            Row() {
              if (this.visibleSections.includes('totalBooks')) {
                SummaryCard({ icon: 'chart', title: Strings.get('home_total_read_books'), value: `${this.getLocalBookCount()}`, unit: Strings.get('unit_books'), onSelect: () => this.onOpenBookshelf() }).layoutWeight(1)
              }
              if (this.visibleSections.includes('totalTime')) {
                SummaryCard({ icon: 'accessTime', title: Strings.get('home_total_reading_time'), value: this.getReadTimeLabel(), unit: Strings.get('unit_hours'), onSelect: () => this.onOpenReadRecords() }).layoutWeight(1)
                  .margin({ left: this.visibleSections.includes('totalBooks') ? 12 : 0 })
              }
            }.margin({ top: 12 })
          }
          if (this.visibleSections.includes('recentBooks') && this.getRecentBooks().length > 0) {
            Scroll() {
              Row() {
                ForEach(this.getRecentBooks(), (book: Book) => {
                  BookCover({ book: book, mini: true, displayWidth: 60, displayHeight: 84, cornerRadius: 12 })
                    .margin({ right: 8 }).onClick(() => this.openBook(book))
                    // 上游取 HomeScreen.kt:1031 bookAccessibilityLabel(name, author)
                    .accessibilityText(`${book.title}，${book.author}`)
                }, (book: Book) => book.id)
              }
            }.width('100%').scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off).margin({ top: 12 })
          }
          if (this.visibleSections.includes('dailyGoal')) {
          Column() {
            Row() {
              AppGlyph({ name: 'goal', tint: this.themeColorAccent, glyphSize: 20 })
              Text(Strings.get('home_today_reading_goal')).fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextSecondary).margin({ left: 10 })
              Blank()
              Stack({ alignContent: Alignment.Center }) { AppGlyph({ name: 'pencil', glyphSize: 18 }) }.width(36).height(36).backgroundColor('#24252C').borderRadius(22)
                .onClick(() => {
                  this.goalDraft = `${this.goalMinutes}`;
                  this.showGoalDialog = true;
                })
                // 上游取 HomeScreen.kt:1085 home_set_goal
                .accessibilityText(Strings.get('home_set_goal'))
            }.width('100%')
            Stack({ alignContent: Alignment.Bottom }) {
              Canvas(this.goalContext).width(240).height(120).onReady(() => this.drawGoalArc())
              Column() {
                Text(`${this.todayReadMinutes} / ${this.goalMinutes}`).fontSize(HEADLINE_MEDIUM).fontWeight(FontWeight.Bold).fontColor(this.themeColorTextPrimary)
                Text(Strings.get('home_minutes')).fontSize(BODY_SMALL).fontColor('#B6B8C2').margin({ top: 3 })
              }.width('100%').alignItems(HorizontalAlign.Center).margin({ bottom: 20 })
          }.width('100%').height(136)
          }.width('100%').padding(16).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)).borderRadius(this.homeCardRadius(16)).margin({ top: 12 }).backgroundImage(this.themeItemBackground.length > 0 ? `file://${this.themeItemBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
          }
          if (this.visibleSections.includes('backup')) {
          Column({ space: 12 }) {
            Row({ space: 10 }) {
              // 上游 `HomeScreen.kt:1198` 的 `AppIcon(CloudSync, tint = primary, offset y = 1.dp)`。
              AppGlyph({ name: 'cloudSync', tint: this.themeColorAccent, glyphSize: 20 }).margin({ top: 1 })
              Column({ space: 2 }) {
                Text(Strings.get('home_webdav_backup')).fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextSecondary)
                // 四态顺序照上游 `HomeScreen.kt:1173-1195` 的 when：加载中 → 有备份 → 失败 → 无备份。
                // 有备份时上游显示的是 `DateFormat.getDateTimeInstance(MEDIUM, SHORT)` 格式化的时间，
                // 不是文件名；失败态用 colorScheme.error。
                Text(this.backupSubtitleText())
                  .fontSize(BODY_SMALL)
                  .fontColor(this.backupLoadError && !this.backupLoading ? this.themeColorError : this.themeColorOnSurfaceVariant)
              }.alignItems(HorizontalAlign.Start).layoutWeight(1)
              if (this.backupLoading || this.backupActionRunning) {
                // 上游 `AppContainedLoadingIndicator(size = 24.dp)`。
                LoadingProgress().width(24).height(24).color(this.themeColorAccent)
              }
            }.width('100%').alignItems(VerticalAlign.Center)
            if (this.backupLoadError && !this.backupLoading) {
              // 上游 `:1235-1241`：加载失败时整行只给一个「重试」按钮，不给备份/恢复/设置，
              // 且该按钮是 `SmallTonalButton(modifier = Modifier.fillMaxWidth())`——只填宽度、高度自适应。
              this.BackupTonalButton('profileRefresh', Strings.get('retry'), !this.backupActionRunning,
                () => this.onRetryBackupInfo(), true)
            } else {
              // 上游 `:1243-1268`：三按钮各 `Modifier.weight(1f)`，横向平分。
              Row({ space: 8 }) {
                this.BackupTonalButton('cloudUpload', Strings.get('backup'), !this.backupActionRunning,
                  () => this.onBackupClick(), false)
                this.BackupTonalButton('cloudDownload', '恢复', !this.backupActionRunning,
                  () => this.onRestoreClick(), false)
                this.BackupTonalButton('settings', Strings.get('setting'), !this.backupActionRunning,
                  () => this.onOpenBackup(), false)
              }.width('100%')
            }
          }.width('100%').alignItems(HorizontalAlign.Start).padding(16).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)).borderRadius(this.homeCardRadius(16)).margin({ top: 12, bottom: 18 }).backgroundImage(this.themeItemBackground.length > 0 ? `file://${this.themeItemBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
          }
          // 首页 Feed：上游 `HomeScreen.kt:585-593` 的 HomepageModuleFeed。
          // 上游按 `selectedSets` 分页（HorizontalPager），本地暂无自定义集合分页，
          // 直接铺当前书源的全部模块；infinite 模块由 Feed 内部挪到末尾。
          HomepageFeed({
            modules: this.homepageModules,
            actions: this.homepageActions(),
            coverSettings: this.coverSettings,
            isNight: this.themePureBlack,
            selectedRankingTitles: this.selectedRankingTitles,
            onSourceSelected: (globalId: string, title: string) => this.selectRankingSource(globalId, title),
            onErrorDetail: (message: string) => { this.errorDetailMessage = message; }
          }).margin({ top: 12 })
        }.width('100%').alignItems(HorizontalAlign.Start).justifyContent(FlexAlign.Start)
          // 底部内缩：上游 `HomepageModuleFeed.kt:126` 是
          // `contentPadding(bottom = if (useFloatingBottomBar || enableBlur) 120.dp else 8.dp)`。
          // 抬起档（120）照做；未抬起档本地原本是 14（与首页顶部 8 的卡片间距配套），
          // 这一档不改，只在注释里登记与上游 8.dp 的差异。
          .padding({
            left: 16, right: 16, top: 8,
            bottom: this.themeUseFloatingBottomBar || this.themeEnableBlur ? 120 : 14
          })
          .constraintSize({ minHeight: '100%' })
        }.position({ x: 0, y: 0 })
        .edgeEffect(EdgeEffect.Spring).width('100%').height('100%').scrollBar(BarState.Off).onScroll(() => {
          const offset = this.homeScroller.currentOffset().yOffset;
          const shouldCollapse = offset > HEADER_COLLAPSE_THRESHOLD ? true : offset < HEADER_EXPAND_THRESHOLD ? false : this.collapsedHeader;
          if (shouldCollapse !== this.collapsedHeader) {
            // 顶部折叠是位移，用弹簧收尾更自然；弹簧不吃 duration，删掉（写了也不生效）。
            this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
              this.collapsedHeader = shouldCollapse;
            });
          }
        })
      }.layoutWeight(1).refreshOffset(64)
        // 内容层已被 position 钉住不动，跟着下拉走的只有指示器，所以这里要 1（完全跟手）：
        // 压小比例会让指示器能拉出的距离也变短，上游不是这个手感
        // （refresh.d.ts 的 pullDownRatio：1 = 完全跟手）。
        .pullDownRatio(1)
        // 指示器最多下移 120vp：内容已被 position 钉住，只有指示器跟手，不封顶的话
        // 一拉就能滑到屏幕中部（实测到了 y≈1984），上游是「从顶部探出一小段」。
        .maxPullDownDistance(120)
        .onRefreshing(() => { this.handlePullToRefresh(); })
        // RefreshStatus: Inactive / Drag / OverDrag / Refresh / Done。
        // OverDrag 就是「已拉过阈值、松手会刷」，用它驱动指示器换对勾。
        .onStateChange((state: RefreshStatus) => {
          const armed = state === RefreshStatus.OverDrag;
          if (armed !== this.refreshArmed) { this.refreshArmed = armed; }
        })
        // 每帧报当前下拉距离（vp），喂给指示器做跟手旋转。
        .onOffsetChange((offset: number) => {
          this.refreshPullOffset = offset;
        })
    }.width('100%').height('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
      // 同一组件只挂一个 bindSheet（项目已踩过挂多个只有最后一个生效的坑），
      // 首页组件面板、设定阅读目标对话框、备份三选一、恢复二选一共用，按状态切换内容。
      // 上游这四个是独立组件：`HomeSheet`（组件面板）、`HomeDialog.SetReadingGoal`、
      // `HomeSheet.BackupOptions`、`HomeSheet.RestoreOptions`（`HomeScreen.kt:1375-1399`）。
      .bindSheet(this.showHomeOptions || this.showGoalDialog || this.backupSheet.length > 0, this.homeSheetContent(), {
        height: SheetSize.FIT_CONTENT,
        dragBar: true,
        showClose: false,
        backgroundColor: this.themeColorSurfaceTertiary,
        onDisappear: () => { this.showHomeOptions = false; this.showGoalDialog = false; this.onDismissBackupSheet(); }
      })
      .bindContentCover(this.errorDetailMessage.length > 0, this.errorDetailDialog(), {
        modalTransition: ModalTransition.NONE,
        onDisappear: () => { this.errorDetailMessage = ''; }
      })
  }

  /**
   * 首页模块错误详情（上游 `HomeScreen.kt:618-630`）：把完整错误文本交给用户复制。
   *
   * 上游是 `AppAlertDialog(data = errorMessage, title = error_details,
   * confirmText = copy_text, onConfirm = { context.sendTo(match) }, dismissText = close)`；
   * 本地 `AppAlertDialog` 用 `text` 承载错误原文，确认按钮照上游是「复制」。
   */
  @Builder
  private errorDetailDialog() {
    Column() {
      AppAlertDialog({
        title: Strings.get('error_details'),
        text: this.errorDetailMessage,
        confirmText: Strings.get('ai_cast_copy_request'),
        dismissText: '关闭',
        onConfirm: () => { this.copyErrorDetail(); },
        onDismiss: () => { this.errorDetailMessage = ''; }
      })
    }.width('100%').height('100%').justifyContent(FlexAlign.Center)
      .backgroundColor('#66000000')
  }

  /** 复制错误详情到剪贴板后关闭对话框（上游 `context.sendTo(match)`）。 */
  private copyErrorDetail(): void {
    const text = this.errorDetailMessage;
    this.errorDetailMessage = '';
    if (text.length === 0) { return; }
    const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
    pasteboard.getSystemPasteboard().setData(data).then(() => {
      this.onUnavailableAction('已复制错误详情');
    }).catch(() => {
      this.onUnavailableAction('复制失败，剪贴板不可用');
    });
  }

  /** 确认设定阅读目标：解析输入、钳到 [1, 1440]（与上游 coerceIn 同口径）后回写偏好。 */
  private confirmGoal(): void {
    const parsed: number = parseInt(this.goalDraft, 10);
    const minutes: number = isNaN(parsed)
      ? this.goalMinutes
      : Math.min(MAX_DAILY_READING_GOAL_MINUTES, Math.max(1, parsed));
    this.onGoalChange(minutes);
    this.showGoalDialog = false;
  }

  /**
   * WebDAV 卡副标题四态文案，照上游 `HomeScreen.kt:1173-1195` 的 when 顺序：
   * `isLoading` → 加载中；`latestBackup != null` → 「最近备份：<时间>」；
   * `isLoadError` → 加载失败；否则 → 无备份。
   */
  private backupSubtitleText(): string {
    if (this.backupLoading) {
      return Strings.get('home_loading_webdav_backup');
    }
    if (this.latestBackupTime > 0) {
      return `最近备份：${this.formatBackupTime(this.latestBackupTime)}`;
    }
    if (this.backupLoadError) {
      return Strings.get('home_webdav_backup_load_error');
    }
    return Strings.get('home_no_webdav_backup');
  }

  /**
   * 备份时间格式化。上游用 `DateFormat.getDateTimeInstance(DateFormat.MEDIUM, DateFormat.SHORT)`，
   * 中文环境下的形态是「2026年11月23日 23:15」。这里走 `@ohos.intl` 的
   * `DateTimeFormat`（`@ohos.intl.d.ts:791`），`dateStyle`/`timeStyle` 两档见 `:435-488`；
   * 不用 `toLocaleString()`：它拿不到 MEDIUM/SHORT 这两档粒度。
   */
  private formatBackupTime(timestamp: number): string {
    try {
      const options: intl.DateTimeOptions = { dateStyle: 'medium', timeStyle: 'short' };
      const formatter: intl.DateTimeFormat = new intl.DateTimeFormat(i18n.System.getSystemLocale(), options);
      return formatter.format(new Date(timestamp));
    } catch (_) {
      // 老设备没有 dateStyle/timeStyle 时退到逐字段拼，形态与 MEDIUM/SHORT 一致。
      const d: Date = new Date(timestamp);
      const p2 = (v: number): string => v < 10 ? '0' + v : String(v);
      return `${d.getFullYear()}年${d.getMonth() + 1}月${d.getDate()}日 ${p2(d.getHours())}:${p2(d.getMinutes())}`;
    }
  }

  /**
   * 卡上的一颗 `SmallTonalButton`（上游 `SmallTonalButton.kt:12-51`）：
   * 文字 + 18dp 图标、`labelMedium`、内距 8/4、间距 4、圆角 `RoundedCornerShape(50)`（胶囊）、
   * 容器 `surfaceContainerLow`、内容 `onSurfaceVariant`；禁用时容器换 `outlineVariant`、
   * 内容 alpha 0.38（`SeriesIconButton.kt:288-303`）。
   *
   * `fillRow` 对应上游两处不同的 modifier：错误态「重试」传 `fillMaxWidth()`（只填宽、高随内容），
   * 三按钮态各传 `weight(1f)`（横向平分）。`layoutWeight` 沿父容器主轴分配空间
   * （`common.d.ts:17448-17457`），挂在 Column 下会去分垂直剩余空间把整张卡撑满，
   * 所以 fillRow 时不加它、改用 `width('100%')`。
   */
  @Builder
  private BackupTonalButton(icon: AppGlyphName, label: string, buttonEnabled: boolean, action: () => void,
    fillRow: boolean) {
    Row({ space: 4 }) {
      AppGlyph({ name: icon, glyphSize: 18, tint: buttonEnabled ? this.themeColorOnSurfaceVariant : this.themeColorOnSurfaceVariant })
        .opacity(buttonEnabled ? 1 : 0.38)
      Text(label).fontSize(LABEL_MEDIUM).fontColor(this.themeColorOnSurfaceVariant).opacity(buttonEnabled ? 1 : 0.38)
    }
    .layoutWeight(fillRow ? 0 : 1)
    .width(fillRow ? '100%' : undefined)
    .justifyContent(FlexAlign.Center)
    .padding({ left: 8, right: 8, top: 4, bottom: 4 })
    .backgroundColor(buttonEnabled ? this.themeColorSurfaceSecondary : this.themeColorOutlineVariant)
    .borderRadius(50)
    .onClick(() => { if (buttonEnabled) { action(); } })
  }

  @Builder
  private homeSheetContent() {
    if (this.showGoalDialog) {
      this.goalDialogContent();
    } else if (this.backupSheet === 'backup') {
      this.backupOptionSheetContent();
    } else if (this.backupSheet === 'restore') {
      this.restoreOptionSheetContent();
    } else {
      this.homeOptionsSheetContent();
    }
  }

  /**
   * 备份三选一，对齐上游 `HomeScreen.kt:1375-1386` 的 `BackupOptionSheet`：
   * 标题「备份」，三张卡分别是「备份至本地」「备份至网络」「备份至本地与网络」
   * （文案取 `strings.xml:1045`/`:1046`/`:1044`）。
   */
  @Builder
  private backupOptionSheetContent() {
    Column() {
      Text(Strings.get('backup')).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
        .alignSelf(ItemAlign.Start).padding({ left: 18, top: 16, bottom: 8 })
      Row({ space: 12 }) {
        this.BackupOptionCard('folder', Strings.get('backup_to_local'), () => this.onSelectBackupDestination('local'))
        this.BackupOptionCard('cloud', Strings.get('backup_to_network'), () => this.onSelectBackupDestination('webdav'))
      }.width('100%').padding({ left: 18, right: 18 })
      Row({ space: 12 }) {
        this.BackupOptionCard('grid', Strings.get('backup_to_local_and_network'), () => this.onSelectBackupDestination('both'))
        Blank().layoutWeight(1)
      }.width('100%').padding({ left: 18, right: 18, top: 12, bottom: 24 })
    }.width('100%').alignItems(HorizontalAlign.Start)
  }

  /**
   * 恢复二选一，对齐上游 `HomeScreen.kt:1387-1399` 的 `RestoreOptionSheet`：
   * 「从本地恢复」「从网络恢复」两张卡（文案取 `strings.xml:205` 与 `:190`）。
   */
  @Builder
  private restoreOptionSheetContent() {
    Column() {
      Text('恢复').fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
        .alignSelf(ItemAlign.Start).padding({ left: 18, top: 16, bottom: 8 })
      Row({ space: 12 }) {
        this.BackupOptionCard('folder', '从本地恢复', () => this.onSelectRestoreDestination('local'))
        this.BackupOptionCard('cloud', '从网络恢复', () => this.onSelectRestoreDestination('webdav'))
      }.width('100%').padding({ left: 18, right: 18, bottom: 24 })
    }.width('100%').alignItems(HorizontalAlign.Start)
  }

  /** 弹层里的 100vp 方卡，对齐上游 `OptionCard`（`OptionSheet.kt:55-87`）。 */
  @Builder
  private BackupOptionCard(icon: AppGlyphName, label: string, action: () => void) {
    Column({ space: 8 }) {
      AppGlyph({ name: icon, glyphSize: 32, tint: this.themeColorAccent })
      Text(label).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary)
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).textAlign(TextAlign.Center)
    }.layoutWeight(1).height(100).justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
      .backgroundColor(this.themeColorSurfaceSecondary).borderRadius(12)
      .onClick(action)
  }

  /** 设定阅读目标对话框（上游 SetReadingGoal）：标题/标签照抄 strings.xml。 */
  @Builder
  private goalDialogContent() {
    Column() {
      Text(Strings.get('home_set_reading_goal')).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
        .alignSelf(ItemAlign.Start).padding({ left: 18, top: 16, bottom: 8 })
      Row() {
        Text(Strings.get('home_goal_minutes_label')).fontSize(TITLE_SMALL).fontColor(this.themeColorTextSecondary).width(100)
        TextInput({ text: this.goalDraft, placeholder: '30' })
          .type(InputType.Number).fontSize(TITLE_SMALL).height(44).layoutWeight(1)
          .backgroundColor('#22232A').borderRadius(9)
          .onChange((value: string) => { this.goalDraft = value; })
      }.width('100%').padding({ left: 18, right: 18, top: 8, bottom: 8 })
      Row() {
        Text('取消').fontSize(LABEL_LARGE).fontColor(this.themeColorTextSecondary).padding(10)
          .onClick(() => { this.showGoalDialog = false; this.goalDraft = ''; })
        Blank()
        Text(Strings.get('dialog_confirm')).fontSize(LABEL_LARGE).fontColor(this.themeColorAccent).padding(10)
          .onClick(() => this.confirmGoal())
      }.width('100%').padding({ left: 10, right: 10, top: 6, bottom: 16 })
    }.width('100%').alignItems(HorizontalAlign.Start)
  }

  @Builder
  private homeOptionsSheetContent() {
    Column() {
      ForEach(HOME_DASHBOARD_SECTIONS, (section: HomeDashboardSection) => {
        // 整行可点（对齐上游 SwitchSettingItem），开关本身 interactive: false 只画不点。
        Row() {
          Text(this.sectionTitle(section)).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextSecondary).layoutWeight(1)
          UiSwitchControl({
            checked: this.visibleSections.includes(section),
            interactive: false,
            onChange: (visible: boolean) => this.onSectionVisibilityChange(section, visible)
          })
        }
        .width('100%').padding({ left: 16, right: 16, top: 10, bottom: 10 })
        .onClick(() => this.onSectionVisibilityChange(section, !this.visibleSections.includes(section)))
      }, (section: HomeDashboardSection) => section)
    }.width('100%').padding({ top: 8, bottom: 8 })
  }
}

@Component
struct SummaryCard {
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @Prop icon: AppGlyphName = 'chart';
  @Prop title: string = '';
  @Prop value: string = '';
  @Prop unit: string = '';
  onSelect: () => void = () => {};
  @StorageProp('themeItemBackground') themeItemBackground: string = '';
  /** 形状两键：摘要卡在上游也是不传 cornerRadius 的 GlassCard，理由见 HomePage.homeCardRadius()。 */
  @StorageProp('themeCardOverride') themeCardOverride: boolean = false;
  @StorageProp('themeCardRadius') themeCardRadius: number = 16;
  build() {
    Row() {
      AppGlyph({ name: this.icon, tint: this.themeColorAccent, glyphSize: 20 }).margin({ right: 12 })
      Column() {
        Text(this.title).fontSize(BODY_SMALL).fontColor('#B6B8C2')
        Row() {
          Text(this.value).fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextSecondary)
          Text(this.unit).fontSize(BODY_SMALL).fontColor('#B6B8C2').margin({ left: 2 })
        }
      }.alignItems(HorizontalAlign.Start)
    }.width('100%').padding({ left: 16, right: 16, top: 10, bottom: 8 })
      .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)).borderRadius(cardRadiusOf(this.themeCardOverride, this.themeCardRadius, 14)).onClick(() => this.onSelect()).backgroundImage(this.themeItemBackground.length > 0 ? `file://${this.themeItemBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
  }
}








