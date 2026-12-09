/**
 * 主界面（底部导航 + 顶栏）契约。
 *
 * 逐项对齐上游 `ui/main/MainContract.kt`（60 行，全文）+ 它依赖的
 * `ui/main/my/MyViewModel.kt:25-40 PrefClickEvent`（13 支）。
 *
 * **两处平台适配**：
 * 1. `MainDestination` 上游是 `sealed class`（五支 + `mainDestinations` + `ordered(order)`），
 *    本地 `data/MainNavigationSettings.ets` 已用 route 字符串实现同一套语义
 *    （`MAIN_NAVIGATION_ROUTES` / `mainNavigationLabel` / `MAIN_NAVIGATION_ORDER_DEFAULT`），
 *    这里直接复用，不重定义 sealed class。
 * 2. `MainEffect.StartActivity(destination: Class<*>, configTag)` 里的 `Class<*>` 是 JVM 反射类型，
 *    鸿蒙没有对应物；本地改成路由语义键 `textValue`（页面路由名），`configTag` 放 `secondText`。
 */
import { MAIN_NAVIGATION_ROUTES } from '../../data/model/MainNavigationSettings';

/** 上游 `MainDestination.route` 的五项（顺序与 `mainDestinations` 一致）。 */
export const MAIN_DESTINATIONS: string[] = MAIN_NAVIGATION_ROUTES;

/**
 * 上游 `MainUiState`（18 字段）。
 *
 * 默认值逐项照抄：`defaultHomePage='bookshelf'`、`showBottomView=true`、`useFloatingBottomBar=false`、
 * `useFloatingBottomBarLiquidGlass=false`、`labelVisibilityMode='auto'`、`navExtended=false`、
 * 十个 `navIcon*` 全空串（空串 = 用内置图标）、`deepPersonalizationActive=false`、
 * 两个次要主题色 `0`（0 = 未设置）。
 */
export interface MainUiState {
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
}

/** 上游 `MainUiState()` 的默认值。 */
export function emptyMainUiState(): MainUiState {
  return {
    destinations: MAIN_DESTINATIONS.slice(),
    defaultHomePage: 'bookshelf',
    showBottomView: true,
    useFloatingBottomBar: false,
    useFloatingBottomBarLiquidGlass: false,
    labelVisibilityMode: 'auto',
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
    deepPersonalizationActive: false,
    secondaryThemeColor: 0,
    secondaryThemeColorNight: 0
  };
}

/** 上游 `MainUiState.customIconPath(destination)`：按 route 取自定义图标路径，空串表示用内置图标。 */
export function mainCustomIconPath(state: MainUiState, destination: string): string {
  if (destination === 'home') { return state.navIconHome; }
  if (destination === 'bookshelf') { return state.navIconBookshelf; }
  if (destination === 'explore') { return state.navIconExplore; }
  if (destination === 'rss') { return state.navIconRss; }
  if (destination === 'my') { return state.navIconMy; }
  return '';
}

/** 上游 `MainUiState.selectedCustomIconPath(destination)`。 */
export function mainSelectedCustomIconPath(state: MainUiState, destination: string): string {
  if (destination === 'home') { return state.navIconHomeSelected; }
  if (destination === 'bookshelf') { return state.navIconBookshelfSelected; }
  if (destination === 'explore') { return state.navIconExploreSelected; }
  if (destination === 'rss') { return state.navIconRssSelected; }
  if (destination === 'my') { return state.navIconMySelected; }
  return '';
}

/**
 * 上游 `MyViewModel.kt:25-40 PrefClickEvent` 13 支的判别值。
 *
 * 这是「我的」页设置项的点击事件，被 `MainUiIntent.HandlePreferenceClick` 承载后
 * 统一由主界面转成 `MainEffect`。本地照抄，不合并成字符串常量 —— 分支数一样多，
 * 合并只会让 `when` 变成字符串比较，丢掉编译期穷尽检查。
 */
export type PrefClickEventKind =
  | 'OpenUrl' | 'CopyUrl' | 'StartActivity' | 'OpenReadRecord' | 'OpenBookCacheManage'
  | 'OpenBookSourceManage' | 'OpenReplaceRules' | 'OpenHighlightTagRule' | 'OpenTxtTocRule'
  | 'OpenDictRule' | 'OpenAllBookmark' | 'OpenAbout' | 'ToggleWebService' | 'ExitApp';

/**
 * 上游 `PrefClickEvent`。
 *
 * 参数承载：
 * - `OpenUrl(url)` / `CopyUrl(url)` → `textValue`；
 * - `StartActivity(destination, configTag?)` → `textValue` = 路由名、`secondText` = configTag。
 */
export interface PrefClickEvent {
  kind: PrefClickEventKind;
  textValue: string;
  secondText: string;
}

/** 构造只带 `kind` 的事件（无参分支）。 */
function prefEvent(kind: PrefClickEventKind): PrefClickEvent {
  return { kind: kind, textValue: '', secondText: '' };
}

/** 上游 `OpenUrl(url)`。 */
export function prefClickEventOpenUrl(url: string): PrefClickEvent {
  return { kind: 'OpenUrl', textValue: url, secondText: '' };
}

/** 上游 `CopyUrl(url)`。 */
export function prefClickEventCopyUrl(url: string): PrefClickEvent {
  return { kind: 'CopyUrl', textValue: url, secondText: '' };
}

/**
 * 上游 `StartActivity(destination: Class<*>, configTag: String?)`。
 *
 * 鸿蒙没有 `Class<*>`，本地用路由名（`route`）表达目标页；
 * `configTag` 保持原样（上游用它给部分设置页传变体）。
 */
export function prefClickEventStartActivity(route: string, configTag: string | undefined = undefined): PrefClickEvent {
  return { kind: 'StartActivity', textValue: route, secondText: configTag === undefined ? '' : configTag };
}

/** 上游 `OpenReadRecord`。 */
export function prefClickEventOpenReadRecord(): PrefClickEvent {
  return prefEvent('OpenReadRecord');
}

/** 上游 `OpenBookCacheManage`。 */
export function prefClickEventOpenBookCacheManage(): PrefClickEvent {
  return prefEvent('OpenBookCacheManage');
}

/** 上游 `OpenBookSourceManage`。 */
export function prefClickEventOpenBookSourceManage(): PrefClickEvent {
  return prefEvent('OpenBookSourceManage');
}

/** 上游 `OpenReplaceRules`。 */
export function prefClickEventOpenReplaceRules(): PrefClickEvent {
  return prefEvent('OpenReplaceRules');
}

/** 上游 `OpenHighlightTagRule`。 */
export function prefClickEventOpenHighlightTagRule(): PrefClickEvent {
  return prefEvent('OpenHighlightTagRule');
}

/** 上游 `OpenTxtTocRule`。 */
export function prefClickEventOpenTxtTocRule(): PrefClickEvent {
  return prefEvent('OpenTxtTocRule');
}

/** 上游 `OpenDictRule`。 */
export function prefClickEventOpenDictRule(): PrefClickEvent {
  return prefEvent('OpenDictRule');
}

/** 上游 `OpenAllBookmark`。 */
export function prefClickEventOpenAllBookmark(): PrefClickEvent {
  return prefEvent('OpenAllBookmark');
}

/** 上游 `OpenAbout`。 */
export function prefClickEventOpenAbout(): PrefClickEvent {
  return prefEvent('OpenAbout');
}

/** 上游 `ToggleWebService`。 */
export function prefClickEventToggleWebService(): PrefClickEvent {
  return prefEvent('ToggleWebService');
}

/** 上游 `ExitApp`。 */
export function prefClickEventExitApp(): PrefClickEvent {
  return prefEvent('ExitApp');
}

/** 上游 `:47-50 MainUiIntent` 2 类的判别值。 */
export type MainUiIntentKind = 'SetNavigationRailExpanded' | 'HandlePreferenceClick';

/**
 * 上游 `MainUiIntent`。
 *
 * 参数承载：`SetNavigationRailExpanded(expanded)` → `boolValue`；
 * `HandlePreferenceClick(event)` → `event`。
 */
export interface MainUiIntent {
  kind: MainUiIntentKind;
  boolValue: boolean;
  event: PrefClickEvent | undefined;
}

/** 上游 `SetNavigationRailExpanded(expanded)`。 */
export function mainUiIntentSetNavigationRailExpanded(expanded: boolean): MainUiIntent {
  return { kind: 'SetNavigationRailExpanded', boolValue: expanded, event: undefined };
}

/** 上游 `HandlePreferenceClick(event)`。 */
export function mainUiIntentHandlePreferenceClick(event: PrefClickEvent): MainUiIntent {
  return { kind: 'HandlePreferenceClick', boolValue: false, event: event };
}

/** 上游 `:52-60 MainEffect` 7 支的判别值。 */
export type MainEffectKind =
  | 'OpenUrl' | 'CopyUrl' | 'StartActivity' | 'ExitApp'
  | 'NavigateToReadRecord' | 'NavigateToHighlightTagRule' | 'NavigateToAbout';

/**
 * 上游 `MainEffect`。
 *
 * 参数承载：`OpenUrl(url)` / `CopyUrl(url)` → `textValue`；
 * `StartActivity(destination, configTag?)` → `textValue` = 路由名、`secondText` = configTag。
 */
export interface MainEffect {
  kind: MainEffectKind;
  textValue: string;
  secondText: string;
}

/** 上游 `OpenUrl(url)`。 */
export function mainEffectOpenUrl(url: string): MainEffect {
  return { kind: 'OpenUrl', textValue: url, secondText: '' };
}

/** 上游 `CopyUrl(url)`。 */
export function mainEffectCopyUrl(url: string): MainEffect {
  return { kind: 'CopyUrl', textValue: url, secondText: '' };
}

/** 上游 `StartActivity(destination, configTag?)`：`Class<*>` 换成路由名。 */
export function mainEffectStartActivity(route: string, configTag: string | undefined = undefined): MainEffect {
  return { kind: 'StartActivity', textValue: route, secondText: configTag === undefined ? '' : configTag };
}

/** 上游 `ExitApp`。 */
export function mainEffectExitApp(): MainEffect {
  return { kind: 'ExitApp', textValue: '', secondText: '' };
}

/** 上游 `NavigateToReadRecord`。 */
export function mainEffectNavigateToReadRecord(): MainEffect {
  return { kind: 'NavigateToReadRecord', textValue: '', secondText: '' };
}

/** 上游 `NavigateToHighlightTagRule`。 */
export function mainEffectNavigateToHighlightTagRule(): MainEffect {
  return { kind: 'NavigateToHighlightTagRule', textValue: '', secondText: '' };
}

/** 上游 `NavigateToAbout`。 */
export function mainEffectNavigateToAbout(): MainEffect {
  return { kind: 'NavigateToAbout', textValue: '', secondText: '' };
}
