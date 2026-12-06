/**
 * RSS 文章列表页契约（加载状态 / Intent / Effect）。
 *
 * 逐项对齐上游 `ui/rss/article/RssArticlesViewModel.kt`（161 行，全文）。
 *
 * 与上游的形态对应：
 * - 上游把「文章数组」放在页面里用 `flowByOriginSort` 直接收数据库 Flow，ViewModel 只管
 *   **加载状态**（`RssArticlesLoadState` 4 字段 + `canLoadMore` 派生）。本地没有 Flow，
 *   文章数组由页面在每次落库后主动回读，同样不进容器 —— 这样容器与上游职责边界一致，
 *   不会因为「本地没 Flow」就把列表也塞进状态里。
 * - `init(sortName, sortUrl, searchKey)` 在上游是「同参不重入、异参重置分页」，
 *   本地照抄这个幂等语义，因为页面在 `onPageShow` 时会重复调用。
 */

/** 上游 `RssArticlesLoadState`（4 字段）。 */
export interface RssArticlesLoadState {
  isRefreshing: boolean;
  isLoadingMore: boolean;
  hasMore: boolean;
  /** 上游 `String?`，本地用空串表示「无错误」（`null` 在 ArkTS 里传递成本更高）。 */
  errorMessage: string;
}

/** 上游 `RssArticlesLoadState()` 的默认值（`hasMore` 默认 true）。 */
export function emptyRssArticlesLoadState(): RssArticlesLoadState {
  return { isRefreshing: false, isLoadingMore: false, hasMore: true, errorMessage: '' };
}

/** 上游 `RssArticlesLoadState.canLoadMore` 派生属性。 */
export function rssArticlesCanLoadMore(state: RssArticlesLoadState): boolean {
  return state.hasMore && !state.isRefreshing && !state.isLoadingMore && state.errorMessage.length === 0;
}

/** 上游 `RssArticlesViewModel.init` 的参数包（三字段一起重置，避免分批调用）。 */
export interface RssArticlesInitParams {
  sortName: string;
  sortUrl: string;
  searchKey: string;
}

/**
 * 容器 Intent。
 *
 * 上游没有 `RssArticlesIntent` 密封接口（这个 ViewModel 的方法由页面直接调），
 * 本地为了与其他容器统一，把三个入口方法包成 Intent。三支都是「命令」而不是
 * 「状态变更」，容器收到后各自走 `loadArticles` / `loadMore` / `init`。
 */
export type RssArticlesIntentKind = 'Init' | 'LoadArticles' | 'LoadMore';

export interface RssArticlesIntent {
  kind: RssArticlesIntentKind;
  /** `Init` 用。 */
  sortName: string;
  /** `Init` 用。 */
  sortUrl: string;
  /** `Init` 用。 */
  searchKey: string;
}

/** 上游 `init(sortName, sortUrl, searchKey)`。 */
export function rssArticlesIntentInit(
  sortName: string,
  sortUrl: string,
  searchKey: string
): RssArticlesIntent {
  return { kind: 'Init', sortName: sortName, sortUrl: sortUrl, searchKey: searchKey };
}

/** 上游 `loadArticles(rssSource)`（下拉刷新 / 首次加载）。 */
export function rssArticlesIntentLoadArticles(): RssArticlesIntent {
  return { kind: 'LoadArticles', sortName: '', sortUrl: '', searchKey: '' };
}

/** 上游 `loadMore(rssSource)`（触底翻页 / 重试）。 */
export function rssArticlesIntentLoadMore(): RssArticlesIntent {
  return { kind: 'LoadMore', sortName: '', sortUrl: '', searchKey: '' };
}

/**
 * 容器 Effect。
 *
 * 上游靠 `LaunchedEffect(loadState.errorMessage) { toastOnUi(...) }` 把错误弹出来 ——
 * 状态里留 `errorMessage` 是为了页脚显示，弹一次则必须是一次性事件，否则重组会重复弹。
 * 本地没有重组语义，所以「弹一次」直接做成 Effect，`errorMessage` 仍留在状态里给页脚用。
 */
export type RssArticlesEffectKind = 'ShowToast';

export interface RssArticlesEffect {
  kind: RssArticlesEffectKind;
  message: string;
}

/** 上游 `LaunchedEffect(loadState.errorMessage)` 的那次 `toastOnUi`。 */
export function rssArticlesEffectShowToast(message: string): RssArticlesEffect {
  return { kind: 'ShowToast', message: message };
}
