/**
 * RSS 首页（订阅页）的界面契约。
 *
 * 逐项对齐上游 `ui/main/rss/RssUiState.kt`、`ui/main/rss/RssViewModel.kt` 里的
 * `RssUiState` / `RssIntent` / `RssEffect` 三处声明，以及 `ui/main/rss/RssScreen.kt`
 * 的 406 行页面形态。
 *
 * 与上游的形态对应：
 * - 上游 `RssUiState : ListUiState<RssSource>` 把公共字段（items/selectedIds/searchKey/
 *   isSearch/isLoading）放在基类里，本地展开成显式字段，与 RssFavoritesContract 同口径。
 * - 上游 `RssIntent` 是 sealed interface，14 个成员里 8 个带 `RssSource` 载荷；
 *   ArkTS 的联合类型不会按 `kind` 自动收窄，所以载荷展开成可选字段。
 * - 上游 `RssEffect` 是 9 个成员的 sealed interface（3 个 data object），本地用
 *   `kind` + 平铺字段承载，宿主按 `kind` 分发。
 */
import { RssSource } from '../../model/RssSource';

/** 上游 `RssUiState`（`RssUiState.kt:10-18`）。 */
export interface RssUiState {
  /** 上游 `items`：当前分组 + 搜索词过滤后的启用源。 */
  items: RssSource[];
  /** 上游 `selectedIds`：选中项 id（sourceUrl 集合）。 */
  selectedIds: string[];
  /** 上游 `searchKey`。 */
  searchKey: string;
  /** 上游 `isSearch`。 */
  isSearch: boolean;
  /** 上游 `isLoading`：首屏加载中为 true，取到列表后置 false。 */
  isLoading: boolean;
  /** 上游 `groups`：启用源的分组名列表。 */
  groups: string[];
  /** 上游 `group`：当前分组，空串表示「全部」。 */
  group: string;
}

/** 上游 `RssUiState()` 默认值。 */
export function emptyRssUiState(): RssUiState {
  return {
    items: [],
    selectedIds: [],
    searchKey: '',
    isSearch: false,
    isLoading: false,
    groups: [],
    group: ''
  };
}

/** 意图种类，与上游 `sealed interface RssIntent` 的 12 个成员一一对应。 */
export type RssIntentKind =
  | 'Search'
  | 'ToggleSearch'
  | 'SetGroup'
  | 'OpenSource'
  | 'TopSource'
  | 'EditSource'
  | 'DeleteSource'
  | 'DisableSource'
  | 'Login'
  | 'OpenRuleSub'
  | 'OpenFavorites'
  | 'OpenSourceManage';

/**
 * 单接口承载全部意图。
 *
 * 上游每个 `data class` 的参数在这里展开成可选字段，由容器按 `kind` 取用。
 */
export interface RssIntent {
  kind: RssIntentKind;
  /** `Search` 的 `query`；`SetGroup` 的 `group`；`ToggleSearch` 的 `visible` 走 enabled。 */
  textValue: string;
  /** `ToggleSearch` 的 `visible`。 */
  enabled: boolean;
  /** 带 `RssSource` 载荷的意图共用的源。 */
  source: RssSource | undefined;
}

function rssIntent(kind: RssIntentKind): RssIntent {
  return { kind: kind, textValue: '', enabled: false, source: undefined };
}

export function rssIntentSearch(query: string): RssIntent {
  const intent = rssIntent('Search');
  intent.textValue = query;
  return intent;
}

export function rssIntentToggleSearch(visible: boolean): RssIntent {
  const intent = rssIntent('ToggleSearch');
  intent.enabled = visible;
  return intent;
}

export function rssIntentSetGroup(group: string): RssIntent {
  const intent = rssIntent('SetGroup');
  intent.textValue = group;
  return intent;
}

export function rssIntentOpenSource(source: RssSource): RssIntent {
  const intent = rssIntent('OpenSource');
  intent.source = source;
  return intent;
}

export function rssIntentTopSource(source: RssSource): RssIntent {
  const intent = rssIntent('TopSource');
  intent.source = source;
  return intent;
}

export function rssIntentEditSource(source: RssSource): RssIntent {
  const intent = rssIntent('EditSource');
  intent.source = source;
  return intent;
}

export function rssIntentDeleteSource(source: RssSource): RssIntent {
  const intent = rssIntent('DeleteSource');
  intent.source = source;
  return intent;
}

export function rssIntentDisableSource(source: RssSource): RssIntent {
  const intent = rssIntent('DisableSource');
  intent.source = source;
  return intent;
}

export function rssIntentLogin(source: RssSource): RssIntent {
  const intent = rssIntent('Login');
  intent.source = source;
  return intent;
}

export function rssIntentOpenRuleSub(): RssIntent {
  return rssIntent('OpenRuleSub');
}

export function rssIntentOpenFavorites(): RssIntent {
  return rssIntent('OpenFavorites');
}

export function rssIntentOpenSourceManage(): RssIntent {
  return rssIntent('OpenSourceManage');
}

/**
 * 一次性副作用，对应上游 `sealed interface RssEffect`（`RssViewModel.kt:213-241`）。
 *
 * `kind` 取值：
 * - `ShowMessage`：`message`
 * - `OpenSort`：`sourceUrl` / `sortUrl` / `key`
 * - `OpenRead`：`title` / `origin` / `link` / `openUrl` / `startPage`
 * - `OpenExternalUrl`：`url`
 * - `OpenSourceEdit`：`sourceUrl`
 * - `Login`：`sourceUrl`
 * - `OpenRuleSub` / `OpenFavorites` / `OpenSourceManage`：无载荷
 */
export type RssEffectKind =
  | 'ShowMessage'
  | 'OpenSort'
  | 'OpenRead'
  | 'OpenExternalUrl'
  | 'OpenSourceEdit'
  | 'Login'
  | 'OpenRuleSub'
  | 'OpenFavorites'
  | 'OpenSourceManage';

export interface RssEffect {
  kind: RssEffectKind;
  message: string;
  sourceUrl: string;
  sortUrl: string;
  key: string;
  title: string;
  origin: string;
  link: string;
  openUrl: string;
  startPage: boolean;
  url: string;
}

export function emptyRssEffect(): RssEffect {
  return {
    kind: 'ShowMessage',
    message: '',
    sourceUrl: '',
    sortUrl: '',
    key: '',
    title: '',
    origin: '',
    link: '',
    openUrl: '',
    startPage: false,
    url: ''
  };
}

export function rssEffectShowMessage(message: string): RssEffect {
  const effect = emptyRssEffect();
  effect.kind = 'ShowMessage';
  effect.message = message;
  return effect;
}

/** 上游 `RssEffect.OpenSort(sourceUrl, sortUrl, key)`，两个可空参数在本地用空串表示 null。 */
export function rssEffectOpenSort(sourceUrl: string, sortUrl: string, key: string): RssEffect {
  const effect = emptyRssEffect();
  effect.kind = 'OpenSort';
  effect.sourceUrl = sourceUrl;
  effect.sortUrl = sortUrl;
  effect.key = key;
  return effect;
}

export function rssEffectOpenRead(title: string, origin: string, link: string, openUrl: string,
  startPage: boolean): RssEffect {
  const effect = emptyRssEffect();
  effect.kind = 'OpenRead';
  effect.title = title;
  effect.origin = origin;
  effect.link = link;
  effect.openUrl = openUrl;
  effect.startPage = startPage;
  return effect;
}

export function rssEffectOpenExternalUrl(url: string): RssEffect {
  const effect = emptyRssEffect();
  effect.kind = 'OpenExternalUrl';
  effect.url = url;
  return effect;
}

export function rssEffectOpenSourceEdit(sourceUrl: string): RssEffect {
  const effect = emptyRssEffect();
  effect.kind = 'OpenSourceEdit';
  effect.sourceUrl = sourceUrl;
  return effect;
}

export function rssEffectLogin(sourceUrl: string): RssEffect {
  const effect = emptyRssEffect();
  effect.kind = 'Login';
  effect.sourceUrl = sourceUrl;
  return effect;
}

export function rssEffectOpenRuleSub(): RssEffect {
  const effect = emptyRssEffect();
  effect.kind = 'OpenRuleSub';
  return effect;
}

export function rssEffectOpenFavorites(): RssEffect {
  const effect = emptyRssEffect();
  effect.kind = 'OpenFavorites';
  return effect;
}

export function rssEffectOpenSourceManage(): RssEffect {
  const effect = emptyRssEffect();
  effect.kind = 'OpenSourceManage';
  return effect;
}
