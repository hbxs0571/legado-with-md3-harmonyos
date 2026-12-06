/**
 * RSS 分类页契约（源状态 / 分类列表 / Intent / Effect）。
 *
 * 逐项对齐上游 `ui/rss/article/RssSortViewModel.kt`（145 行，全文）。
 *
 * 与上游的形态对应：
 * - 上游 `url` / `rssSource` / `titleLiveData` / `order` / `isGridLayout` / `isWaterLayout`
 *   都是 ViewModel 上的可变字段，页面在 `reloadSourceState()` 里读它们再写进自己的
 *   `remember` 状态。本地没有「页面局部 remember」这一层，直接把这些字段放进 UiState，
 *   页面只读 UiState —— 语义相同（都是「容器的当前快照」），少一次手工同步。
 * - 上游 `shouldShowExpandButton` 是 `bookshelfSettingsGateway.settings.map{...}.stateIn(...)`，
 *   一个订阅式的布尔。本地 `BookshelfLayoutRepository.get()` 是同步快照，容器初始化时读一次；
 *   书架设置改动后要刷新，由页面 `onPageShow` 触发 `RefreshSettings`。
 * - `sortList` 在上游是页面自己的 `mutableStateOf`（因为 `loadSorts` 是 suspend 且返回列表），
 *   本地同样把它放状态里 —— 页面要拿它渲染 tab 与判断空态。
 */
import { RssSortItem } from '../../bookSource/RssSortParser';
import { RssRedirectPolicy } from '../../bookSource/RssRedirectPolicy';

/** 上游 `RssSortViewModel` 的可观察部分（字段名尽量贴上游）。 */
export interface RssSortUiState {
  /** 上游 `var url: String?`，本地空串表示「没有源」。 */
  url: string;
  /** 上游 `rssSource?.sourceUrl.orEmpty()`。 */
  sourceUrl: string;
  /** 上游 `rssSource?.sourceName.orEmpty()`；搜索模式下页面用搜索词覆盖显示。 */
  sourceName: string;
  /** 上游 `rssSource?.searchUrl.isNullOrBlank()` 取反。 */
  hasSearch: boolean;
  /** 上游 `rssSource?.loginUrl.isNullOrBlank()` 取反。 */
  hasLogin: boolean;
  /** 上游 `rssSource?.sortUrl`（原样保留，源变量编辑与重定向策略都要用）。 */
  sourceSortUrl: string;
  /** 上游 `loadSorts()` 的返回。 */
  sortList: RssSortItem[];
  /** 上游 `currentArticleStyle()`。 */
  articleStyle: number;
  /** 上游 `RedirectPolicy.fromString(rssSource?.redirectPolicy)`。 */
  redirectPolicy: RssRedirectPolicy;
  /** 上游 `shouldShowExpandButton`。 */
  shouldShowExpandButton: boolean;
}

/** 上游构造完成前的初值（`url = null`、`rssSource = null`、`articleStyle = 0`）。 */
export function emptyRssSortUiState(): RssSortUiState {
  return {
    url: '',
    sourceUrl: '',
    sourceName: '',
    hasSearch: false,
    hasLogin: false,
    sourceSortUrl: '',
    sortList: [],
    articleStyle: 0,
    redirectPolicy: 'ALLOW_ALL',
    shouldShowExpandButton: false
  };
}

/**
 * 容器 Intent。
 *
 * 上游这些方法都由 `RssSortRouteScreen` 直接调（不是密封接口）。本地包成 Intent 是为了
 * 与其余容器一致；`Read` / `UpdateRedirectPolicy` 的载荷各带一个字段。
 */
export type RssSortIntentKind =
  | 'InitDataSource'
  | 'LoadSorts'
  | 'RefreshSettings'
  | 'ClearSortCache'
  | 'SwitchLayout'
  | 'Read'
  | 'ClearArticles'
  | 'SetSourceVariable'
  | 'LoadRecords'
  | 'DeleteAllRecord'
  | 'UpdateRedirectPolicy';

export interface RssSortIntent {
  kind: RssSortIntentKind;
  /** `InitDataSource` 用。 */
  sourceUrl: string;
  /** `LoadSorts` 用：路由带来的分类地址与搜索词。 */
  sortUrl: string;
  searchKey: string;
  /** `Read` 用：要记进阅读记录的文章链接。 */
  link: string;
  title: string;
  /** `SetSourceVariable` 用；空串表示清空变量（上游传 `null`）。 */
  variable: string;
  /** `UpdateRedirectPolicy` 用。 */
  redirectPolicy: string;
}

function rssSortIntent(kind: RssSortIntentKind): RssSortIntent {
  return {
    kind: kind,
    sourceUrl: '',
    sortUrl: '',
    searchKey: '',
    link: '',
    title: '',
    variable: '',
    redirectPolicy: ''
  };
}

/** 上游 `initDataSource(sourceUrl)`。 */
export function rssSortIntentInitDataSource(sourceUrl: string): RssSortIntent {
  const intent = rssSortIntent('InitDataSource');
  intent.sourceUrl = sourceUrl;
  return intent;
}

/** 上游 `loadSorts(sortUrl, searchKey)`。 */
export function rssSortIntentLoadSorts(sortUrl: string, searchKey: string): RssSortIntent {
  const intent = rssSortIntent('LoadSorts');
  intent.sortUrl = sortUrl;
  intent.searchKey = searchKey;
  return intent;
}

/** 重读书架设置里的 `shouldShowExpandButton`（上游靠 Flow 自动重发）。 */
export function rssSortIntentRefreshSettings(): RssSortIntent {
  return rssSortIntent('RefreshSettings');
}

/** 上游 `clearSortCache()`。 */
export function rssSortIntentClearSortCache(): RssSortIntent {
  return rssSortIntent('ClearSortCache');
}

/** 上游 `switchLayout()`。 */
export function rssSortIntentSwitchLayout(): RssSortIntent {
  return rssSortIntent('SwitchLayout');
}

/** 上游 `read(rssArticle)`。 */
export function rssSortIntentRead(link: string, title: string): RssSortIntent {
  const intent = rssSortIntent('Read');
  intent.link = link;
  intent.title = title;
  return intent;
}

/** 上游 `clearArticles()`。 */
export function rssSortIntentClearArticles(): RssSortIntent {
  return rssSortIntent('ClearArticles');
}

/** 上游 `setSourceVariable(variable)`；空串等价上游传 `null`（删除变量）。 */
export function rssSortIntentSetSourceVariable(variable: string): RssSortIntent {
  const intent = rssSortIntent('SetSourceVariable');
  intent.variable = variable;
  return intent;
}

/** 上游 `getRecords()`。 */
export function rssSortIntentLoadRecords(): RssSortIntent {
  return rssSortIntent('LoadRecords');
}

/** 上游 `deleteAllRecord()`。 */
export function rssSortIntentDeleteAllRecord(): RssSortIntent {
  return rssSortIntent('DeleteAllRecord');
}

/** 上游 `updateRssSourceRedirectPolicy(sourceUrl, redirectPolicy)`。 */
export function rssSortIntentUpdateRedirectPolicy(redirectPolicy: string): RssSortIntent {
  const intent = rssSortIntent('UpdateRedirectPolicy');
  intent.redirectPolicy = redirectPolicy;
  return intent;
}

/**
 * 容器 Effect。
 *
 * 上游只有两处一次性提示：`updateRssSourceRedirectPolicy` 的失败 toast、
 * 以及页面侧「重定向策略已更新」「源不存在」两条。本地统一成 `ShowToast`。
 */
export type RssSortEffectKind = 'ShowToast' | 'RecordsLoaded';

export interface RssSortEffect {
  kind: RssSortEffectKind;
  message: string;
}

/** 一次性提示。 */
export function rssSortEffectShowToast(message: string): RssSortEffect {
  return { kind: 'ShowToast', message: message };
}

/**
 * 阅读记录读回来了。
 *
 * 上游 `onReadRecord` 是「先 await 取记录、再 `showReadRecordSheet = true`」，
 * 也就是说弹面板的时机绑定在数据到达之后。本地没有协程回调，用 Effect 表达同一步。
 */
export function rssSortEffectRecordsLoaded(): RssSortEffect {
  return { kind: 'RecordsLoaded', message: '' };
}
