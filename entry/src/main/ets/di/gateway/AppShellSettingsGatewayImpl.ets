/**
 * `AppShellSettingsGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/FeatureSettingsRepositories.kt:32-47` 的 `AppShellSettingsRepository`。
 *
 * 上游三件套：
 * - `currentSettings` = `AppConfigStore.preferences.toAppShellSettings()`（同步读当前值）
 * - `settings` = `AppConfigStore.preferencesFlow.map { it.toAppShellSettings() }.distinctUntilChanged()`
 * - `update(transform)` = `AppConfigStore.atomicUpdate(read, toPrefMap, transform)`
 *
 * 本地落位说明（**与上一版不同，见下**）：
 *
 * 上游 `AppShellSettings` 与 `ThemeSettings` 是同一份 DataStore 上的两个视图，共用一个
 * preferences 文件。本地拆成了两个仓储：`data/ThemeSettingsRepository.ets`（库 `legado_theme`）
 * 与 `data/AppShellSettingsRepository.ets`（库 `settings`）。
 *
 * 实测（模拟器 `preferences/legado_theme` 与 `preferences/settings` 两个文件）：
 * - 壳层的 25 个字段**全部落在 `legado_theme`**（`showHome` / `mainNavigationOrder` /
 *   `labelVisibilityMode` / `navIcon*` 十项 … 都在），由 `pages/Index.ets` 的
 *   `saveThemeSettings()` 写、`restoreThemeSettings()` 读；
 * - `settings` 库里只有 `llmProvider` / `bitmapCacheSize` 这类阅读与 AI 键，**一个壳层字段都没有**。
 *
 * 也就是说：本网关以前读 `appShellSettings`（→ `settings` 库）拿到的是**全默认值**，
 * `update` 则把壳层键写进一个界面从来不读的库 —— 写进去等于丢失。
 * `MainViewModel` 的 `navExtended` 与 `buildMainUiState` 一旦接上去，读到的就是这份假数据。
 *
 * 因此这里改为**以 `ThemeSettingsRepository` 为壳层设置的唯一真相**：
 * - 读：`themeSettings.load(context)` → 映射成 `AppShellSettings`；
 * - 写：`load` → `transform` → 把壳层字段写回同一份快照 → `themeSettings.save`。
 *
 * 上游 `atomicUpdate` 是「读全量 → transform → 差量写回」，这里 `save` 写的是整份快照，
 * 语义一致（`ThemeSettingsRepository` 没有 `update(transform)`，而 `save` 已经是全量写入）。
 *
 * 字段映射（30 项，与上游 `AppShellSettings.kt` 一一对应）：
 * - 同名同义 27 项（`themeMode` / `fontScale` / `composeEngine` / `showHome` / … / `navExtended` / `navIcon*`）；
 * - 改名 2 项：`predictiveBackEnabled ↔ predictiveBack`、`readerSharedElementEnabled ↔ readerSharedElement`；
 * - 默认值口径 1 项：上游 `launcherIcon` 默认 `"ic_launcher"`，本地 `launcherIconId` 空串表示默认图标
 *   （`ThemePackageSettingsGatewayImpl.kt` 的本地对应物已经用这个口径，见其 `:103`）。
 *
 * `data/AppShellSettingsRepository.ets` 保留不删：它仍是 `settings` 库的类型化读写器，
 * `ThemePackageSettingsGatewayImpl` 的主题包导出路径还在用它（那条路径同样受本缺陷影响，
 * 属后续单独修的范围，本文件不动它）。
 */
import { AppShellSettings } from '../../domain/model/settings/AppShellSettings';
import { AppShellSettingsGateway } from '../../domain/gateway/AppShellSettingsGateway';
import { ThemeSnapshot } from '../../data/repository/ThemeSettingsRepository';
import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';

/** 上游 `launcherIcon` 的默认值；本地空串表示「用内置图标」。 */
const LAUNCHER_ICON_DEFAULT: string = 'ic_launcher';

/** 上游 `composeEngine` 的默认值。 */
const COMPOSE_ENGINE_DEFAULT: string = 'material';

/** 把主题快照里的壳层字段摊成 `AppShellSettings`。 */
function toAppShellSettings(snapshot: ThemeSnapshot): AppShellSettings {
  return {
    themeMode: snapshot.themeMode,
    fontScale: snapshot.fontScale,
    composeEngine: snapshot.composeEngine,
    showHome: snapshot.showHome,
    showDiscovery: snapshot.showDiscovery,
    showRss: snapshot.showRss,
    showStatusBar: snapshot.showStatusBar,
    swipeAnimation: snapshot.swipeAnimation,
    predictiveBackEnabled: snapshot.predictiveBack,
    readerSharedElementEnabled: snapshot.readerSharedElement,
    showBottomView: snapshot.showBottomView,
    useFloatingBottomBar: snapshot.useFloatingBottomBar,
    useFloatingBottomBarLiquidGlass: snapshot.useFloatingBottomBarLiquidGlass,
    tabletInterface: snapshot.tabletInterface,
    multiPaneMode: snapshot.multiPaneMode,
    labelVisibilityMode: snapshot.labelVisibilityMode,
    defaultHomePage: snapshot.defaultHomePage,
    mainNavigationOrder: snapshot.mainNavigationOrder,
    navExtended: snapshot.navExtended,
    navIconHome: snapshot.navIconHome,
    navIconBookshelf: snapshot.navIconBookshelf,
    navIconExplore: snapshot.navIconExplore,
    navIconRss: snapshot.navIconRss,
    navIconMy: snapshot.navIconMy,
    navIconHomeSelected: snapshot.navIconHomeSelected,
    navIconBookshelfSelected: snapshot.navIconBookshelfSelected,
    navIconExploreSelected: snapshot.navIconExploreSelected,
    navIconRssSelected: snapshot.navIconRssSelected,
    navIconMySelected: snapshot.navIconMySelected,
    launcherIcon: snapshot.launcherIconId.length > 0 ? snapshot.launcherIconId : LAUNCHER_ICON_DEFAULT
  };
}

/**
 * 把 `AppShellSettings` 的壳层字段写回主题快照（就地改，快照由调用方持有）。
 *
 * 只碰壳层 30 项，主题自己的字段（`paletteIndex` / `containerOpacity` / 背景图 …）原样保留 ——
 * 这与上游 `toPrefMap()` 只写壳层键、不碰主题键同义。
 */
function applyShellSettings(target: ThemeSnapshot, value: AppShellSettings): void {
  if (value.themeMode !== undefined) { target.themeMode = value.themeMode; }
  if (value.fontScale !== undefined) { target.fontScale = value.fontScale; }
  if (value.composeEngine !== undefined) { target.composeEngine = value.composeEngine; }
  if (value.showHome !== undefined) { target.showHome = value.showHome; }
  if (value.showDiscovery !== undefined) { target.showDiscovery = value.showDiscovery; }
  if (value.showRss !== undefined) { target.showRss = value.showRss; }
  if (value.showStatusBar !== undefined) { target.showStatusBar = value.showStatusBar; }
  if (value.swipeAnimation !== undefined) { target.swipeAnimation = value.swipeAnimation; }
  if (value.predictiveBackEnabled !== undefined) { target.predictiveBack = value.predictiveBackEnabled; }
  if (value.readerSharedElementEnabled !== undefined) {
    target.readerSharedElement = value.readerSharedElementEnabled;
  }
  if (value.showBottomView !== undefined) { target.showBottomView = value.showBottomView; }
  if (value.useFloatingBottomBar !== undefined) { target.useFloatingBottomBar = value.useFloatingBottomBar; }
  if (value.useFloatingBottomBarLiquidGlass !== undefined) {
    target.useFloatingBottomBarLiquidGlass = value.useFloatingBottomBarLiquidGlass;
  }
  if (value.tabletInterface !== undefined) { target.tabletInterface = value.tabletInterface; }
  if (value.multiPaneMode !== undefined) { target.multiPaneMode = value.multiPaneMode; }
  if (value.labelVisibilityMode !== undefined) { target.labelVisibilityMode = value.labelVisibilityMode; }
  if (value.defaultHomePage !== undefined) { target.defaultHomePage = value.defaultHomePage; }
  if (value.mainNavigationOrder !== undefined) { target.mainNavigationOrder = value.mainNavigationOrder; }
  if (value.navExtended !== undefined) { target.navExtended = value.navExtended; }
  if (value.navIconHome !== undefined) { target.navIconHome = value.navIconHome; }
  if (value.navIconBookshelf !== undefined) { target.navIconBookshelf = value.navIconBookshelf; }
  if (value.navIconExplore !== undefined) { target.navIconExplore = value.navIconExplore; }
  if (value.navIconRss !== undefined) { target.navIconRss = value.navIconRss; }
  if (value.navIconMy !== undefined) { target.navIconMy = value.navIconMy; }
  if (value.navIconHomeSelected !== undefined) { target.navIconHomeSelected = value.navIconHomeSelected; }
  if (value.navIconBookshelfSelected !== undefined) {
    target.navIconBookshelfSelected = value.navIconBookshelfSelected;
  }
  if (value.navIconExploreSelected !== undefined) { target.navIconExploreSelected = value.navIconExploreSelected; }
  if (value.navIconRssSelected !== undefined) { target.navIconRssSelected = value.navIconRssSelected; }
  if (value.navIconMySelected !== undefined) { target.navIconMySelected = value.navIconMySelected; }
  if (value.launcherIcon !== undefined) {
    // 上游默认 `ic_launcher` 对应本地「空串 = 用内置图标」。
    target.launcherIconId = value.launcherIcon === LAUNCHER_ICON_DEFAULT ? '' : value.launcherIcon;
  }
}

export class AppShellSettingsGatewayImpl implements AppShellSettingsGateway {
  get currentSettings(): AppShellSettings {
    return toAppShellSettings(appContainer().themeSettings.currentSettings());
  }

  get settings(): Promise<AppShellSettings> {
    return this.loadSettings();
  }

  async update(transform: (value: AppShellSettings) => AppShellSettings): Promise<void> {
    const context = appContext();
    const repository = appContainer().themeSettings;
    // 上游 `atomicUpdate` 语义：读全量 → transform → 写回。
    const snapshot = await repository.load(context);
    applyShellSettings(snapshot, transform(toAppShellSettings(snapshot)));
    await repository.save(context, snapshot);
  }

  private async loadSettings(): Promise<AppShellSettings> {
    const snapshot = await appContainer().themeSettings.load(appContext());
    return toAppShellSettings(snapshot);
  }
}

/** 供测试与其它网关复用的映射入口。 */
export { toAppShellSettings as appShellSettingsFromThemeSnapshot };
export { applyShellSettings as applyAppShellSettingsToThemeSnapshot };
export { COMPOSE_ENGINE_DEFAULT as APP_SHELL_COMPOSE_ENGINE_DEFAULT };
