/**
 * 主界面（壳层）状态容器。逐项对齐上游
 * `ui/main/MainViewModel.kt`（129 行，全文）。
 *
 * 上游成员与本地对应：
 * - `_uiState` / `_effects` → 本类的 `state` 与两个 sink；
 * - `init` 里 `combine(appShellSettingsGateway.settings, themeSettingsGateway.settings, ::buildMainUiState)`
 *   → 本地没有 Flow，改由 `refresh()` 现读两个网关的 `currentSettings` 重新拼一次；
 *   宿主在设置写盘之后调 `refresh()`（上游由 Flow 自动触发）；
 * - `init` 里 `appStartupMaintenanceUseCase.deleteNotShelfBooks()` → `initialize()` 首次调用时跑一次；
 * - `onIntent(SetNavigationRailExpanded)` → `setNavExtended`，写 `appShellSettingsGateway.update`；
 * - `onIntent(HandlePreferenceClick(event))` → `handlePrefClick`，转成 `MainEffect`；
 * - `upAllBookToc()` → `EventBus.post(UP_ALL_BOOK_TOC, true)`（上游 `FlowEventBus.post`）；
 * - `restoreWebDav(name)` / `getLatestWebDavBackup()` → 走 `WebDavBackupUseCase`。
 *
 * 一处形态差异（不是行为差异）：上游 `MainUiState.destinations` 是
 * `MainDestination.ordered(order).filter{...}` 的结果，本地用
 * `data/MainNavigationSettings.ets` 的 `visibleMainNavigation(order, showHome, showDiscovery, showRss)`
 * ——两者逐条等价（`ordered` 先按给定顺序取已知项去重再补齐，`visible` 再按三个 show* 过滤）。
 */
import { AppShellSettings } from '../domain/model/settings/AppShellSettings';
import { ThemeSettings } from '../domain/model/settings/ThemeSettings';
import { AppShellSettingsGateway } from '../domain/gateway/AppShellSettingsGateway';
import { ThemeSettingsGateway } from '../domain/gateway/ThemeSettingsGateway';
import { AppStartupMaintenanceUseCase } from '../domain/usecase/AppStartupMaintenanceUseCase';
import { WebDavBackupUseCase } from '../domain/usecase/WebDavBackupUseCase';
import { WebDavBackup } from '../domain/model/WebDavBackup';
import {
  MainEffect, MainUiIntent, MainUiState, PrefClickEvent, emptyMainUiState,
  mainEffectCopyUrl, mainEffectExitApp, mainEffectNavigateToAbout,
  mainEffectNavigateToHighlightTagRule, mainEffectNavigateToReadRecord,
  mainEffectOpenUrl, mainEffectStartActivity
} from '../domain/contract/MainContract';
import { visibleMainNavigation } from '../data/model/MainNavigationSettings';
import { UP_ALL_BOOK_TOC } from '../constant/EventBus';
import { EventBus } from '../help/event/EventBusChannel';
import { AppLog } from '../lib/AppLog';

/**
 * 上游 `:95-129 buildMainUiState(appShell, theme)`。
 *
 * 逐字段照抄：`destinations` 走 `ordered` + 三个 show* 过滤；
 * `deepPersonalizationActive` 是 `theme.appTheme == "12" && theme.enableDeepPersonalization`
 * （"12" 是自定义主题档，见上游 `AppThemeMode` 取值）；两个次要主题色原样带出（0 = 未设置）。
 */
export function buildMainUiState(appShell: AppShellSettings, theme: ThemeSettings): MainUiState {
  const destinations: string[] = visibleMainNavigation(
    appShell.mainNavigationOrder ?? '',
    appShell.showHome ?? true,
    appShell.showDiscovery ?? true,
    appShell.showRss ?? true
  );
  const state: MainUiState = {
    destinations: destinations,
    defaultHomePage: appShell.defaultHomePage ?? 'bookshelf',
    showBottomView: appShell.showBottomView ?? true,
    useFloatingBottomBar: appShell.useFloatingBottomBar ?? false,
    useFloatingBottomBarLiquidGlass: appShell.useFloatingBottomBarLiquidGlass ?? false,
    labelVisibilityMode: appShell.labelVisibilityMode ?? 'auto',
    navExtended: appShell.navExtended ?? false,
    navIconHome: appShell.navIconHome ?? '',
    navIconBookshelf: appShell.navIconBookshelf ?? '',
    navIconExplore: appShell.navIconExplore ?? '',
    navIconRss: appShell.navIconRss ?? '',
    navIconMy: appShell.navIconMy ?? '',
    navIconHomeSelected: appShell.navIconHomeSelected ?? '',
    navIconBookshelfSelected: appShell.navIconBookshelfSelected ?? '',
    navIconExploreSelected: appShell.navIconExploreSelected ?? '',
    navIconRssSelected: appShell.navIconRssSelected ?? '',
    navIconMySelected: appShell.navIconMySelected ?? '',
    deepPersonalizationActive: (theme.appTheme ?? '') === '12' && (theme.enableDeepPersonalization ?? false),
    secondaryThemeColor: theme.secondaryThemeColor ?? 0,
    secondaryThemeColorNight: theme.secondaryThemeColorNight ?? 0
  };
  return state;
}

/** `MainUiState` 的本地可变镜像（ArkTS 不能 spread，逐字段重建）。 */
export class MainUiStateModel implements MainUiState {
  destinations: string[];
  defaultHomePage: string;
  showBottomView: boolean;
  useFloatingBottomBar: boolean;
  useFloatingBottomBarLiquidGlass: boolean;
  labelVisibilityMode: string;
  navExtended: boolean;
  navIconHome: string;
  navIconBookshelf: string;
  navIconExplore: string;
  navIconRss: string;
  navIconMy: string;
  navIconHomeSelected: string;
  navIconBookshelfSelected: string;
  navIconExploreSelected: string;
  navIconRssSelected: string;
  navIconMySelected: string;
  deepPersonalizationActive: boolean;
  secondaryThemeColor: number;
  secondaryThemeColorNight: number;

  constructor(source?: MainUiState) {
    const base: MainUiState = source === undefined ? emptyMainUiState() : source;
    this.destinations = base.destinations.slice();
    this.defaultHomePage = base.defaultHomePage;
    this.showBottomView = base.showBottomView;
    this.useFloatingBottomBar = base.useFloatingBottomBar;
    this.useFloatingBottomBarLiquidGlass = base.useFloatingBottomBarLiquidGlass;
    this.labelVisibilityMode = base.labelVisibilityMode;
    this.navExtended = base.navExtended;
    this.navIconHome = base.navIconHome;
    this.navIconBookshelf = base.navIconBookshelf;
    this.navIconExplore = base.navIconExplore;
    this.navIconRss = base.navIconRss;
    this.navIconMy = base.navIconMy;
    this.navIconHomeSelected = base.navIconHomeSelected;
    this.navIconBookshelfSelected = base.navIconBookshelfSelected;
    this.navIconExploreSelected = base.navIconExploreSelected;
    this.navIconRssSelected = base.navIconRssSelected;
    this.navIconMySelected = base.navIconMySelected;
    this.deepPersonalizationActive = base.deepPersonalizationActive;
    this.secondaryThemeColor = base.secondaryThemeColor;
    this.secondaryThemeColorNight = base.secondaryThemeColorNight;
  }

  clone(): MainUiStateModel {
    return new MainUiStateModel(this);
  }
}

export class MainViewModel {
  private state: MainUiStateModel;
  private stateSink: ((state: MainUiState) => void) | undefined = undefined;
  private effectSink: ((effect: MainEffect) => void) | undefined = undefined;
  private shellGateway: AppShellSettingsGateway | undefined = undefined;
  private themeGateway: ThemeSettingsGateway | undefined = undefined;
  private startupMaintenance: AppStartupMaintenanceUseCase | undefined = undefined;
  private webDavBackup: WebDavBackupUseCase | undefined = undefined;
  private disposed: boolean = false;
  private initialized: boolean = false;
  /** 串行链：状态写入按调用顺序执行，避免并发点开关时后到的旧结果覆盖新状态。 */
  private taskChain: Promise<void> = Promise.resolve();

  constructor() {
    this.state = new MainUiStateModel(emptyMainUiState());
  }

  bindStateSink(sink: (state: MainUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: MainEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): MainUiState {
    return this.snapshot();
  }

  /**
   * 上游 `init`：先按两个网关的当前值拼一次状态（上游是 `MutableStateFlow(buildMainUiState(...))`），
   * 再跑一次启动维护 `deleteNotShelfBooks()`。
   */
  initialize(shellGateway: AppShellSettingsGateway, themeGateway: ThemeSettingsGateway,
    startupMaintenance: AppStartupMaintenanceUseCase, webDavBackup: WebDavBackupUseCase): void {
    this.shellGateway = shellGateway;
    this.themeGateway = themeGateway;
    this.startupMaintenance = startupMaintenance;
    this.webDavBackup = webDavBackup;
    this.applyCurrentSettings();
    if (this.initialized) {
      return;
    }
    this.initialized = true;
    this.enqueue((): Promise<void> => this.deleteNotShelfBooks());
  }

  /** 上游 `combine(...)` 的等价物：设置变化后由宿主调一次，重拼 `MainUiState`。 */
  refresh(): void {
    if (this.disposed) {
      return;
    }
    this.applyCurrentSettings();
  }

  onIntent(intent: MainUiIntent): void {
    if (this.disposed) {
      return;
    }
    if (intent.kind === 'SetNavigationRailExpanded') {
      this.setNavExtended(intent.boolValue);
      return;
    }
    const event: PrefClickEvent | undefined = intent.event;
    if (event === undefined) {
      return;
    }
    this.handlePrefClick(event);
  }

  /**
   * 上游 `:58-60 upAllBookToc()`：`FlowEventBus.post(EventBus.UP_ALL_BOOK_TOC, Unit)`。
   *
   * 本地 `EventBus.post` 对应非粘性 `LiveEventBus.post`；上游这里用的是
   * `FlowEventBus.post`（`MutableSharedFlow(replay = 1)` 的 `emit`），所以本地走 `postSticky`。
   */
  upAllBookToc(): void {
    EventBus.postSticky(UP_ALL_BOOK_TOC, true);
  }

  /** 上游 `:62-64 restoreWebDav(name)`。 */
  restoreWebDav(name: string): void {
    const useCase = this.webDavBackup;
    if (useCase === undefined) {
      return;
    }
    this.enqueue((): Promise<void> => useCase.restore(name));
  }

  /** 上游 `:66 suspend fun getLatestWebDavBackup() = webDavBackupUseCase.getLatestBackup()`。 */
  async getLatestWebDavBackup(): Promise<WebDavBackup | undefined> {
    const useCase = this.webDavBackup;
    if (useCase === undefined) {
      return undefined;
    }
    return await useCase.getLatestBackup();
  }

  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.effectSink = undefined;
  }

  /**
   * 上游 `:68-73 setNavExtended(expanded)`：同值早退（上游 `if (_uiState.value.navExtended == expanded) return`），
   * 否则写 `appShellSettingsGateway.update { it.copy(navExtended = expanded) }`。
   */
  private setNavExtended(expanded: boolean): void {
    if (this.state.navExtended === expanded) {
      return;
    }
    this.mutate((state: MainUiStateModel): void => {
      state.navExtended = expanded;
    });
    const gateway = this.shellGateway;
    if (gateway === undefined) {
      return;
    }
    this.enqueue((): Promise<void> => gateway.update((value: AppShellSettings): AppShellSettings => {
      const next: AppShellSettings = value;
      next.navExtended = expanded;
      return next;
    }));
  }

  /** 上游 `:75-92 handlePrefClick(event)`：七支转 Effect，其余不处理。 */
  private handlePrefClick(event: PrefClickEvent): void {
    if (event.kind === 'OpenUrl') {
      this.emit(mainEffectOpenUrl(event.textValue));
      return;
    }
    if (event.kind === 'CopyUrl') {
      this.emit(mainEffectCopyUrl(event.textValue));
      return;
    }
    if (event.kind === 'StartActivity') {
      const configTag: string | undefined = event.secondText.length === 0 ? undefined : event.secondText;
      this.emit(mainEffectStartActivity(event.textValue, configTag));
      return;
    }
    if (event.kind === 'ExitApp') {
      this.emit(mainEffectExitApp());
      return;
    }
    if (event.kind === 'OpenReadRecord') {
      this.emit(mainEffectNavigateToReadRecord());
      return;
    }
    if (event.kind === 'OpenHighlightTagRule') {
      this.emit(mainEffectNavigateToHighlightTagRule());
      return;
    }
    if (event.kind === 'OpenAbout') {
      this.emit(mainEffectNavigateToAbout());
    }
  }

  /** 上游 `:48 appStartupMaintenanceUseCase.deleteNotShelfBooks()`。 */
  private async deleteNotShelfBooks(): Promise<void> {
    const useCase = this.startupMaintenance;
    if (useCase === undefined) {
      return;
    }
    try {
      await useCase.deleteNotShelfBooks();
    } catch (error) {
      AppLog.put(`启动维护（清理不在书架的书）失败：${MainViewModel.errorText(error)}`);
    }
  }

  /** 现读两个网关的 `currentSettings` 重拼状态（上游 `combine` 的一次发射）。 */
  private applyCurrentSettings(): void {
    const shell = this.shellGateway;
    const theme = this.themeGateway;
    if (shell === undefined || theme === undefined) {
      return;
    }
    const built: MainUiState = buildMainUiState(shell.currentSettings, theme.currentSettings);
    this.state = new MainUiStateModel(built);
    const sink = this.stateSink;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
  }

  private static errorText(error: Object): string {
    if (error instanceof Error) {
      return error.message;
    }
    return String(error);
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain.then(task).catch((error: Error): void => {
      AppLog.put(`主界面容器动作失败：${error.message}`);
    });
  }

  private snapshot(): MainUiState {
    const source: MainUiStateModel = this.state;
    const copy: MainUiState = {
      destinations: source.destinations.slice(),
      defaultHomePage: source.defaultHomePage,
      showBottomView: source.showBottomView,
      useFloatingBottomBar: source.useFloatingBottomBar,
      useFloatingBottomBarLiquidGlass: source.useFloatingBottomBarLiquidGlass,
      labelVisibilityMode: source.labelVisibilityMode,
      navExtended: source.navExtended,
      navIconHome: source.navIconHome,
      navIconBookshelf: source.navIconBookshelf,
      navIconExplore: source.navIconExplore,
      navIconRss: source.navIconRss,
      navIconMy: source.navIconMy,
      navIconHomeSelected: source.navIconHomeSelected,
      navIconBookshelfSelected: source.navIconBookshelfSelected,
      navIconExploreSelected: source.navIconExploreSelected,
      navIconRssSelected: source.navIconRssSelected,
      navIconMySelected: source.navIconMySelected,
      deepPersonalizationActive: source.deepPersonalizationActive,
      secondaryThemeColor: source.secondaryThemeColor,
      secondaryThemeColorNight: source.secondaryThemeColorNight
    };
    return copy;
  }

  private mutate(change: (state: MainUiStateModel) => void): void {
    const next: MainUiStateModel = this.state.clone();
    change(next);
    this.state = next;
    const sink = this.stateSink;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
  }

  private emit(effect: MainEffect): void {
    const sink = this.effectSink;
    if (sink !== undefined) {
      sink(effect);
    }
  }
}
