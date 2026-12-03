/**
 * 由上游 `AppShellSettings.kt` 逐条转换（见 tmp/_d_modelgen.py 的转换规则）。
 */

export interface AppShellSettings {
  themeMode?: string;
  fontScale?: number;
  composeEngine?: string;
  showHome?: boolean;
  showDiscovery?: boolean;
  showRss?: boolean;
  showStatusBar?: boolean;
  swipeAnimation?: boolean;
  predictiveBackEnabled?: boolean;
  readerSharedElementEnabled?: boolean;
  showBottomView?: boolean;
  useFloatingBottomBar?: boolean;
  useFloatingBottomBarLiquidGlass?: boolean;
  tabletInterface?: string;
  multiPaneMode?: string;
  labelVisibilityMode?: string;
  defaultHomePage?: string;
  mainNavigationOrder?: string;
  navExtended?: boolean;
  navIconHome?: string;
  navIconBookshelf?: string;
  navIconExplore?: string;
  navIconRss?: string;
  navIconMy?: string;
  navIconHomeSelected?: string;
  navIconBookshelfSelected?: string;
  navIconExploreSelected?: string;
  navIconRssSelected?: string;
  navIconMySelected?: string;
  launcherIcon?: string;
}
