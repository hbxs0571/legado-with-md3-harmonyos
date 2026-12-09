import { AppSettingsStore, SettingsValue } from '../local/AppSettingsStore';
import { AppShellSettings } from '../../domain/model/settings/AppShellSettings';

/**
 * 应用外壳设置（对应上游 `FeatureSettingsRepositories.kt:32-47` 的
 * `AppShellSettingsRepository` 与同文件 `toAppShellSettings` / `toPrefMap`，共 30 项）。
 *
 * 键名逐条照抄上游 `PreferKey`。导航项的顺序与默认首页的合法取值由
 * `data/MainNavigationSettings.ets` 定义，这里只负责存取，不做取值校验——
 * 上游 `AppShellSettings` 也只是原样存字符串。
 */

const KEY_THEME_MODE: string = 'themeMode';
const KEY_FONT_SCALE: string = 'fontScale';
const KEY_COMPOSE_ENGINE: string = 'composeEngine';
const KEY_SHOW_HOME: string = 'showHome';
const KEY_SHOW_DISCOVERY: string = 'showDiscovery';
const KEY_SHOW_RSS: string = 'showRss';
const KEY_SHOW_STATUS_BAR: string = 'showStatusBar';
const KEY_SWIPE_ANIMATION: string = 'swipeAnimation';
const KEY_PREDICTIVE_BACK_ENABLED: string = 'isPredictiveBackEnabled';
const KEY_READER_SHARED_ELEMENT_ENABLED: string = 'readerSharedElementEnabled';
const KEY_SHOW_BOTTOM_VIEW: string = 'showBottomView';
const KEY_USE_FLOATING_BOTTOM_BAR: string = 'useFloatingBottomBar';
const KEY_USE_FLOATING_BOTTOM_BAR_LIQUID_GLASS: string = 'useFloatingBottomBarLiquidGlass';
const KEY_TABLET_INTERFACE: string = 'tabletInterface';
const KEY_MULTI_PANE_MODE: string = 'multiPaneMode';
const KEY_LABEL_VISIBILITY_MODE: string = 'labelVisibilityMode';
const KEY_DEFAULT_HOME_PAGE: string = 'defaultHomePage';
const KEY_MAIN_NAVIGATION_ORDER: string = 'mainNavigationOrder';
const KEY_NAV_EXTENDED: string = 'navExtended';
const KEY_NAV_ICON_HOME: string = 'navIconHome';
const KEY_NAV_ICON_BOOKSHELF: string = 'navIconBookshelf';
const KEY_NAV_ICON_EXPLORE: string = 'navIconExplore';
const KEY_NAV_ICON_RSS: string = 'navIconRss';
const KEY_NAV_ICON_MY: string = 'navIconMy';
const KEY_NAV_ICON_HOME_SELECTED: string = 'navIconHomeSelected';
const KEY_NAV_ICON_BOOKSHELF_SELECTED: string = 'navIconBookshelfSelected';
const KEY_NAV_ICON_EXPLORE_SELECTED: string = 'navIconExploreSelected';
const KEY_NAV_ICON_RSS_SELECTED: string = 'navIconRssSelected';
const KEY_NAV_ICON_MY_SELECTED: string = 'navIconMySelected';
const KEY_LAUNCHER_ICON: string = 'launcherIcon';

export function defaultAppShellSettings(): AppShellSettings {
  return {
    themeMode: '0',
    fontScale: 10,
    composeEngine: 'material',
    showHome: true,
    showDiscovery: true,
    showRss: true,
    showStatusBar: true,
    swipeAnimation: true,
    predictiveBackEnabled: true,
    readerSharedElementEnabled: true,
    showBottomView: true,
    useFloatingBottomBar: false,
    useFloatingBottomBarLiquidGlass: false,
    tabletInterface: 'auto',
    multiPaneMode: 'auto',
    labelVisibilityMode: 'auto',
    defaultHomePage: 'bookshelf',
    mainNavigationOrder: 'home,bookshelf,explore,rss,my',
    navExtended: false,
    navIconHome: '',
    navIconBookshelf: '',
    navIconExplore: '',
    navIconRss: '',
    navIconMy: '',
    navIconHomeSelected: '',
    navIconBookshelfSelected: '',
    navIconExploreSelected: '',
    navIconRssSelected: '',
    navIconMySelected: '',
    launcherIcon: 'ic_launcher'
  };
}

/** 上游 `Preferences.toAppShellSettings()` 的等价物。 */
export function appShellSettingsFromValues(values: Map<string, SettingsValue>): AppShellSettings {
  const d = defaultAppShellSettings();
  return {
    themeMode: AppSettingsStore.readString(values, KEY_THEME_MODE, d.themeMode as string),
    fontScale: AppSettingsStore.readInt(values, KEY_FONT_SCALE, d.fontScale as number),
    composeEngine: AppSettingsStore.readString(values, KEY_COMPOSE_ENGINE, d.composeEngine as string),
    showHome: AppSettingsStore.readBoolean(values, KEY_SHOW_HOME, d.showHome as boolean),
    showDiscovery: AppSettingsStore.readBoolean(values, KEY_SHOW_DISCOVERY, d.showDiscovery as boolean),
    showRss: AppSettingsStore.readBoolean(values, KEY_SHOW_RSS, d.showRss as boolean),
    showStatusBar: AppSettingsStore.readBoolean(values, KEY_SHOW_STATUS_BAR, d.showStatusBar as boolean),
    swipeAnimation: AppSettingsStore.readBoolean(values, KEY_SWIPE_ANIMATION, d.swipeAnimation as boolean),
    predictiveBackEnabled: AppSettingsStore.readBoolean(
      values, KEY_PREDICTIVE_BACK_ENABLED, d.predictiveBackEnabled as boolean),
    readerSharedElementEnabled: AppSettingsStore.readBoolean(
      values, KEY_READER_SHARED_ELEMENT_ENABLED, d.readerSharedElementEnabled as boolean),
    showBottomView: AppSettingsStore.readBoolean(values, KEY_SHOW_BOTTOM_VIEW, d.showBottomView as boolean),
    useFloatingBottomBar: AppSettingsStore.readBoolean(
      values, KEY_USE_FLOATING_BOTTOM_BAR, d.useFloatingBottomBar as boolean),
    useFloatingBottomBarLiquidGlass: AppSettingsStore.readBoolean(
      values, KEY_USE_FLOATING_BOTTOM_BAR_LIQUID_GLASS, d.useFloatingBottomBarLiquidGlass as boolean),
    tabletInterface: AppSettingsStore.readString(values, KEY_TABLET_INTERFACE, d.tabletInterface as string),
    multiPaneMode: AppSettingsStore.readString(values, KEY_MULTI_PANE_MODE, d.multiPaneMode as string),
    labelVisibilityMode: AppSettingsStore.readString(
      values, KEY_LABEL_VISIBILITY_MODE, d.labelVisibilityMode as string),
    defaultHomePage: AppSettingsStore.readString(values, KEY_DEFAULT_HOME_PAGE, d.defaultHomePage as string),
    mainNavigationOrder: AppSettingsStore.readString(
      values, KEY_MAIN_NAVIGATION_ORDER, d.mainNavigationOrder as string),
    navExtended: AppSettingsStore.readBoolean(values, KEY_NAV_EXTENDED, d.navExtended as boolean),
    navIconHome: AppSettingsStore.readString(values, KEY_NAV_ICON_HOME, d.navIconHome as string),
    navIconBookshelf: AppSettingsStore.readString(values, KEY_NAV_ICON_BOOKSHELF, d.navIconBookshelf as string),
    navIconExplore: AppSettingsStore.readString(values, KEY_NAV_ICON_EXPLORE, d.navIconExplore as string),
    navIconRss: AppSettingsStore.readString(values, KEY_NAV_ICON_RSS, d.navIconRss as string),
    navIconMy: AppSettingsStore.readString(values, KEY_NAV_ICON_MY, d.navIconMy as string),
    navIconHomeSelected: AppSettingsStore.readString(
      values, KEY_NAV_ICON_HOME_SELECTED, d.navIconHomeSelected as string),
    navIconBookshelfSelected: AppSettingsStore.readString(
      values, KEY_NAV_ICON_BOOKSHELF_SELECTED, d.navIconBookshelfSelected as string),
    navIconExploreSelected: AppSettingsStore.readString(
      values, KEY_NAV_ICON_EXPLORE_SELECTED, d.navIconExploreSelected as string),
    navIconRssSelected: AppSettingsStore.readString(
      values, KEY_NAV_ICON_RSS_SELECTED, d.navIconRssSelected as string),
    navIconMySelected: AppSettingsStore.readString(
      values, KEY_NAV_ICON_MY_SELECTED, d.navIconMySelected as string),
    launcherIcon: AppSettingsStore.readString(values, KEY_LAUNCHER_ICON, d.launcherIcon as string)
  };
}

/** 上游 `AppShellSettings.toPrefMap()` 的等价物。 */
export function appShellSettingsToValues(settings: AppShellSettings): Map<string, SettingsValue> {
  const d = defaultAppShellSettings();
  const values: Map<string, SettingsValue> = new Map<string, SettingsValue>();
  values.set(KEY_THEME_MODE, settings.themeMode ?? (d.themeMode as string));
  values.set(KEY_FONT_SCALE, settings.fontScale ?? (d.fontScale as number));
  values.set(KEY_COMPOSE_ENGINE, settings.composeEngine ?? (d.composeEngine as string));
  values.set(KEY_SHOW_HOME, settings.showHome ?? (d.showHome as boolean));
  values.set(KEY_SHOW_DISCOVERY, settings.showDiscovery ?? (d.showDiscovery as boolean));
  values.set(KEY_SHOW_RSS, settings.showRss ?? (d.showRss as boolean));
  values.set(KEY_SHOW_STATUS_BAR, settings.showStatusBar ?? (d.showStatusBar as boolean));
  values.set(KEY_SWIPE_ANIMATION, settings.swipeAnimation ?? (d.swipeAnimation as boolean));
  values.set(KEY_PREDICTIVE_BACK_ENABLED, settings.predictiveBackEnabled ?? (d.predictiveBackEnabled as boolean));
  values.set(KEY_READER_SHARED_ELEMENT_ENABLED,
    settings.readerSharedElementEnabled ?? (d.readerSharedElementEnabled as boolean));
  values.set(KEY_SHOW_BOTTOM_VIEW, settings.showBottomView ?? (d.showBottomView as boolean));
  values.set(KEY_USE_FLOATING_BOTTOM_BAR, settings.useFloatingBottomBar ?? (d.useFloatingBottomBar as boolean));
  values.set(KEY_USE_FLOATING_BOTTOM_BAR_LIQUID_GLASS,
    settings.useFloatingBottomBarLiquidGlass ?? (d.useFloatingBottomBarLiquidGlass as boolean));
  values.set(KEY_TABLET_INTERFACE, settings.tabletInterface ?? (d.tabletInterface as string));
  values.set(KEY_MULTI_PANE_MODE, settings.multiPaneMode ?? (d.multiPaneMode as string));
  values.set(KEY_LABEL_VISIBILITY_MODE, settings.labelVisibilityMode ?? (d.labelVisibilityMode as string));
  values.set(KEY_DEFAULT_HOME_PAGE, settings.defaultHomePage ?? (d.defaultHomePage as string));
  values.set(KEY_MAIN_NAVIGATION_ORDER, settings.mainNavigationOrder ?? (d.mainNavigationOrder as string));
  values.set(KEY_NAV_EXTENDED, settings.navExtended ?? (d.navExtended as boolean));
  values.set(KEY_NAV_ICON_HOME, settings.navIconHome ?? (d.navIconHome as string));
  values.set(KEY_NAV_ICON_BOOKSHELF, settings.navIconBookshelf ?? (d.navIconBookshelf as string));
  values.set(KEY_NAV_ICON_EXPLORE, settings.navIconExplore ?? (d.navIconExplore as string));
  values.set(KEY_NAV_ICON_RSS, settings.navIconRss ?? (d.navIconRss as string));
  values.set(KEY_NAV_ICON_MY, settings.navIconMy ?? (d.navIconMy as string));
  values.set(KEY_NAV_ICON_HOME_SELECTED, settings.navIconHomeSelected ?? (d.navIconHomeSelected as string));
  values.set(KEY_NAV_ICON_BOOKSHELF_SELECTED,
    settings.navIconBookshelfSelected ?? (d.navIconBookshelfSelected as string));
  values.set(KEY_NAV_ICON_EXPLORE_SELECTED, settings.navIconExploreSelected ?? (d.navIconExploreSelected as string));
  values.set(KEY_NAV_ICON_RSS_SELECTED, settings.navIconRssSelected ?? (d.navIconRssSelected as string));
  values.set(KEY_NAV_ICON_MY_SELECTED, settings.navIconMySelected ?? (d.navIconMySelected as string));
  values.set(KEY_LAUNCHER_ICON, settings.launcherIcon ?? (d.launcherIcon as string));
  return values;
}

export class AppShellSettingsRepository {
  current(): AppShellSettings {
    return appShellSettingsFromValues(AppSettingsStore.current());
  }

  async load(context: Context): Promise<AppShellSettings> {
    await AppSettingsStore.load(context);
    return this.current();
  }

  async update(
    context: Context,
    transform: (value: AppShellSettings) => AppShellSettings
  ): Promise<void> {
    await AppSettingsStore.update(context, (values: Map<string, SettingsValue>) => {
      const current = appShellSettingsFromValues(values);
      return appShellSettingsToValues(transform(current));
    });
  }
}
