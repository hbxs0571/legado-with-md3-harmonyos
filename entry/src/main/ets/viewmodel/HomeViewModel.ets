/**
 * 首页状态容器（阶段B 状态容器方向，r463）。
 *
 * 上游：`ui/main/home/HomeViewModel.kt`（384 行）+ `ui/main/homepage/HomepageViewModel.kt`（1197 行）。
 * 本地 `entry/src/main/ets/pages/HomePage.ets`（977 行）此前把首页 Feed 模块加载、排行榜选中源、
 * 下拉刷新、折叠头、面板显隐、目标设定与错误详情等业务状态内联在 struct 并直连 appContainer() /
 * 各仓储 / 剪贴板，属容器化缺口。本容器照 r453–r462 已验证范式收口：
 *
 * - 权威状态整份回推（snapshot）：页面同名镜像 @State，只读、不写 getter（E-060）。
 * - 写操作走 VM：页面 UI 的每次状态写入改为 `vm.update({ ... })`，由 VM 权威发布。
 * - 页面输入（books / goalMinutes / 回调）经 HomePageHost 实时读，避免 @Prop 过期。
 *
 * 不直接套 `domain/contract/HomeContract.ets`：那份是上游投影（HomeUiState / HomeIntent），
 * 与页面现用的 HomepageModuleUi / ModuleLoadState / selectedRankingTitles 等本地类型不通，
 * 强行对齐会牵动 build() 大量渲染表达式。故本容器定义「页面镜像视图模型」HomeSnapshot，
 * 逐字段照页面 11 个业务 @State。
 */
import { Context } from '@kit.AbilityKit';
import { Book } from '../model/Book';
import { HomepageCoordinator } from '../bookSource/HomepageCoordinator';
import {
  HomepageFeedActions,
  HomepageModuleUi,
  ModuleLoadState
} from '../data/model/HomepageContract';
import { HomepageModule } from '../model/HomepageModule';
import { SearchBookItem } from '../bookSource/SourceModels';
import { AppLog } from '../lib/AppLog';
import { appContainer } from '../di/AppContainer';
import { pasteboard } from '@kit.BasicServicesKit';
import { UiStateStore, UiStateValue } from '../lib/UiStateStore';
import { MAX_DAILY_READING_GOAL_MINUTES } from '../data/repository/HomeDashboardSettingsRepository';

/** 界面态命名空间（批11e）。上游 `HomepageModuleFeed.kt:104` 的 `selectedRankingSources`。 */
const HOME_UI_NAMESPACE: string = 'home';
/** 排行榜选中源的落盘分隔符：记录用换行，字段用制表符（globalId 与标题都不会含这两个字符）。 */
const RANKING_SOURCE_RECORD_SEP: string = '\n';
const RANKING_SOURCE_FIELD_SEP: string = '\t';

/**
 * 页面镜像权威快照：11 个业务 @State 一一对应（字段名与页面保持一致，便于 applySnapshot 核对）。
 * Map / 数组在 ArkTS 里必须整体替换才触发 @State 刷新，每次 patch 都新建。
 */
export interface HomeSnapshot {
  showHomeOptions: boolean;
  moreMenuVisible: boolean;
  refreshing: boolean;
  refreshArmed: boolean;
  refreshPullOffset: number;
  collapsedHeader: boolean;
  showGoalDialog: boolean;
  goalDraft: string;
  homepageModules: HomepageModuleUi[];
  selectedRankingTitles: Map<string, string>;
  errorDetailMessage: string;
}

function emptySnapshot(): HomeSnapshot {
  return {
    showHomeOptions: false,
    moreMenuVisible: false,
    refreshing: false,
    refreshArmed: false,
    refreshPullOffset: 0,
    collapsedHeader: false,
    showGoalDialog: false,
    goalDraft: '',
    homepageModules: [],
    selectedRankingTitles: new Map<string, string>(),
    errorDetailMessage: ''
  };
}

/**
 * 宿主注入：Context、页面输入 getter（@Prop 实时读）、页面回调转发。
 * 全部用函数类型属性，避开 arkts-no-untyped-obj-literals。
 */
export interface HomePageHost {
  getContext: () => Context | undefined;
  getBooks: () => Book[];
  getGoalMinutes: () => number;
  onOpenBook: (book: Book) => void;
  onOpenBookInfo: (book: Book) => void;
  onOpenBookshelf: () => void;
  onOpenReadRecords: () => void;
  onUnavailableAction: (message: string) => void;
  onPullRefresh: () => Promise<void>;
  onGoalChange: (minutes: number) => void;
  onDismissBackupSheet: () => void;
  onOpenExploreShow: (title: string, sourceUrl: string, exploreUrl: string) => void;
  onOpenOnlineBookWithKey: (book: SearchBookItem, sharedCoverKey: string) => void;
}

export class HomeViewModel {
  private s: HomeSnapshot = emptySnapshot();
  private stateSink: ((state: HomeSnapshot) => void) | undefined = undefined;
  private host: HomePageHost | undefined = undefined;
  private disposed: boolean = false;

  bindStateSink(sink: (state: HomeSnapshot) => void): void {
    this.stateSink = sink;
    this.publish();
  }

  bindHost(host: HomePageHost): void {
    this.host = host;
  }

  currentState(): HomeSnapshot {
    return this.s;
  }

  /**
   * 页面 aboutToAppear：读 rememberSaveable 的排行榜选中源（经 UiStateStore），
   * 再同步模块并逐个加载首屏。
   */
  attach(): void {
    const context = this.host !== undefined ? this.host.getContext() : undefined;
    if (context !== undefined) {
      UiStateStore.open(context);
      const saved = UiStateStore.getString(HOME_UI_NAMESPACE, 'selectedRankingTitles', '');
      if (saved.length > 0) {
        const restored: Map<string, string> = new Map<string, string>();
        for (const record of saved.split(RANKING_SOURCE_RECORD_SEP)) {
          const fields: string[] = record.split(RANKING_SOURCE_FIELD_SEP);
          if (fields.length === 2 && fields[0].length > 0) {
            restored.set(fields[0], fields[1]);
          }
        }
        this.s.selectedRankingTitles = restored;
      }
    }
    this.publish();
    void this.reloadHomepageModules();
  }

  /** 页面 aboutToDisappear：写回排行榜选中源。 */
  detach(): void {
    const context = this.host !== undefined ? this.host.getContext() : undefined;
    if (context === undefined) { return; }
    const records: string[] = [];
    this.s.selectedRankingTitles.forEach((title: string, globalId: string) => {
      records.push(`${globalId}${RANKING_SOURCE_FIELD_SEP}${title}`);
    });
    const values = new Map<string, UiStateValue>();
    values.set('selectedRankingTitles', records.join(RANKING_SOURCE_RECORD_SEP));
    void UiStateStore.commit(context, HOME_UI_NAMESPACE, values);
  }

  /** 页面 aboutToDisappear：断 sink/host（样板 dispose 语义）。 */
  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.host = undefined;
  }

  private publish(): void {
    if (this.disposed) { return; }
    if (this.stateSink !== undefined) { this.stateSink(this.s); }
  }

  /** 页面 UI 写入口：整份合并 + 回推（样板 update 语义）。 */
  update(p: Partial<HomeSnapshot>): void {
    this.patch(p);
    this.publish();
  }

  private patch(p: Partial<HomeSnapshot>): void {
    const s = this.s;
    s.showHomeOptions = p.showHomeOptions !== undefined ? p.showHomeOptions : s.showHomeOptions;
    s.moreMenuVisible = p.moreMenuVisible !== undefined ? p.moreMenuVisible : s.moreMenuVisible;
    s.refreshing = p.refreshing !== undefined ? p.refreshing : s.refreshing;
    s.refreshArmed = p.refreshArmed !== undefined ? p.refreshArmed : s.refreshArmed;
    s.refreshPullOffset = p.refreshPullOffset !== undefined ? p.refreshPullOffset : s.refreshPullOffset;
    s.collapsedHeader = p.collapsedHeader !== undefined ? p.collapsedHeader : s.collapsedHeader;
    s.showGoalDialog = p.showGoalDialog !== undefined ? p.showGoalDialog : s.showGoalDialog;
    s.goalDraft = p.goalDraft !== undefined ? p.goalDraft : s.goalDraft;
    s.homepageModules = p.homepageModules !== undefined ? p.homepageModules : s.homepageModules;
    s.selectedRankingTitles = p.selectedRankingTitles !== undefined ? p.selectedRankingTitles : s.selectedRankingTitles;
    s.errorDetailMessage = p.errorDetailMessage !== undefined ? p.errorDetailMessage : s.errorDetailMessage;
  }

  // ───────────────────────── 首页 Feed 模块 ─────────────────────────

  /**
   * 重读模块行 → 同步 → 重新投影 → 逐个加载；下拉刷新也走这里。
   * 对齐上游 `HomepageViewModel.kt:420-464 syncModulesFromSource` + `:466-582 loadModule`。
   */
  private async reloadHomepageModules(): Promise<void> {
    const context = this.host !== undefined ? this.host.getContext() : undefined;
    if (context === undefined) { return; }
    try {
      // 同步要遍历书源表，而 `BookSourceRepository` 的缓存只在 `load()` 后非空。
      await appContainer().bookSource.load(context);
      await appContainer().homepageModule.load(context);
      await HomepageCoordinator.syncAllSources(context);
    } catch (error) {
      // 同步失败不该让首页整块空白：下面仍按库里已有的模块渲染。
      AppLog.put('首页模块同步失败：' + (error instanceof Error ? error.message : String(error)));
    }
    const rows: HomepageModule[] = appContainer().homepageModule.getAll();
    const states: Map<string, ModuleLoadState> = new Map<string, ModuleLoadState>();
    for (const module of this.s.homepageModules) {
      states.set(module.globalId, module.state);
    }
    this.update({ homepageModules: HomepageCoordinator.modulesOf(rows, states) });
    // 上游 `loadModule` 是每个模块各自独立加载，一个失败不影响其他。
    for (const module of this.s.homepageModules) {
      this.loadModuleState(module);
    }
  }

  /** 取单个模块的首屏内容并替换它的 `state`（整体换数组触发重绘）。 */
  private loadModuleState(module: HomepageModuleUi): void {
    const books: Book[] = this.host !== undefined ? this.host.getBooks() : [];
    HomepageCoordinator.loadModule(module, books).then((state: ModuleLoadState) => {
      this.replaceModuleState(module.globalId, state);
    }).catch((error: Error) => {
      this.replaceModuleState(module.globalId, ModuleLoadState.error(error.message));
    });
  }

  /** 按 globalId 替换某个模块的加载态。 */
  private replaceModuleState(globalId: string, state: ModuleLoadState): void {
    const next: HomepageModuleUi[] = [];
    let changed = false;
    for (const module of this.s.homepageModules) {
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
      this.update({ homepageModules: next });
    }
  }

  private moduleOf(globalId: string): HomepageModuleUi | undefined {
    for (const module of this.s.homepageModules) {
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
    const books: Book[] = this.host !== undefined ? this.host.getBooks() : [];
    const state = await HomepageCoordinator.loadMoreModule(module, books);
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
    if (this.host !== undefined) { this.host.onOpenExploreShow(title, sourceUrl, exploreUrl); }
  }

  /** 点按钮组里的一个分类。 */
  private openModuleKind(sourceUrl: string, url: string, title: string): void {
    if (this.host !== undefined) { this.host.onOpenExploreShow(title, sourceUrl, url); }
  }

  /**
   * 首页 Feed 的六个回调（上游 `HomepageFeedActions`）。
   * 每次 build 现造一份：它只是闭包集合，不持有状态。
   */
  homepageActions(): HomepageFeedActions {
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
      if (this.host !== undefined) { this.host.onOpenOnlineBookWithKey(book, sharedCoverKey); }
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
  selectRankingSource(globalId: string, title: string): void {
    const next: Map<string, string> = new Map<string, string>();
    this.s.selectedRankingTitles.forEach((value: string, key: string) => {
      next.set(key, value);
    });
    next.set(globalId, title);
    this.update({ selectedRankingTitles: next });
  }

  /**
   * 下拉刷新。
   *
   * 上游对应 HomepageViewModel.kt:648-663 的 onRefresh()：取消在途加载、重新从各模块
   * 拉一遍、全部结束后把 isRefreshing 置回 false。本地首页的数据源是 books 表、
   * read_record 表与 homepage_modules 表，所以除了 Index.refreshHomeFromPull 重读前两张，
   * 这里还要把模块定义重新同步并逐个重拉。
   */
  async handlePullToRefresh(): Promise<void> {
    if (this.s.refreshing) { return; }
    this.update({ refreshing: true });
    try {
      if (this.host !== undefined) { await this.host.onPullRefresh(); }
      await this.reloadHomepageModules();
    } catch (_) {
      // 刷新失败不该把界面卡在转圈状态，只收掉指示器。
    } finally {
      this.update({ refreshing: false });
    }
  }

  // ───────────────────────── 卡片交互 / 对话框 ─────────────────────────

  /** 点一本书：缺正文进详情页，否则直接打开阅读（与页面原 `openBook` 同口径）。 */
  openBook(book: Book): void {
    if (this.host === undefined) { return; }
    if (appContainer().book.isBodyMissing(book)) {
      this.host.onOpenBookInfo(book);
    } else {
      this.host.onOpenBook(book);
    }
  }

  /** 确认设定阅读目标：解析输入、钳到 [1, 1440]（与上游 coerceIn 同口径）后回写偏好。 */
  confirmGoal(): void {
    const goalMinutes: number = this.host !== undefined ? this.host.getGoalMinutes() : 30;
    const parsed: number = parseInt(this.s.goalDraft, 10);
    const minutes: number = isNaN(parsed)
      ? goalMinutes
      : Math.min(MAX_DAILY_READING_GOAL_MINUTES, Math.max(1, parsed));
    if (this.host !== undefined) { this.host.onGoalChange(minutes); }
    this.update({ showGoalDialog: false });
  }

  /** 复制错误详情到剪贴板后关闭对话框（上游 `context.sendTo(match)`）。 */
  copyErrorDetail(): void {
    const text = this.s.errorDetailMessage;
    this.update({ errorDetailMessage: '' });
    if (text.length === 0) { return; }
    const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
    pasteboard.getSystemPasteboard().setData(data).then(() => {
      if (this.host !== undefined) { this.host.onUnavailableAction('已复制错误详情'); }
    }).catch(() => {
      if (this.host !== undefined) { this.host.onUnavailableAction('复制失败，剪贴板不可用'); }
    });
  }
}
