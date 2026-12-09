/**
 * 首页模块契约，对齐上游两份文件：
 * - `ui/main/homepage/HomepageContract.kt`（140 行）：UiState / ModuleLoadState / FeedActions；
 * - `domain/model/HomepageModels.kt`（75 行）：HomepageModuleType 九值 / ModuleDef.globalIdOf / CustomSetItem。
 *
 * ArkTS 没有 sealed interface，`ModuleLoadState` 用一个带 `kind` 判别字段的 class 承载五个分支，
 * 消费方先看 `kind` 再取对应字段——与 Kotlin 的 `when (state) { is Loaded -> ... }` 一一对应。
 */
import { SearchBookItem } from '../../bookSource/SourceModels';
import { BookShelfState } from '../../components/booksource/SearchBookItems';
import { ExploreKind } from '../../bookSource/ExploreKind';

/** 上游 `HomepageViewModel.kt` companion：自定义分组的伪 sourceUrl 前缀。 */
export const CUSTOM_SET_URL_PREFIX: string = 'custom://';
/** 上游 `HOMEPAGE_DEFAULT_GRID_ROWS = 2`。 */
export const HOMEPAGE_DEFAULT_GRID_ROWS: number = 2;
/** 上游 `HOMEPAGE_MAX_BUTTON_GROUP_KINDS = 5`。 */
export const HOMEPAGE_MAX_BUTTON_GROUP_KINDS: number = 5;

/** 上游 `customSetUrl(id) = "custom://$id"`。 */
export function customSetUrl(id: string): string {
  return `${CUSTOM_SET_URL_PREFIX}${id}`;
}

/** 上游 `isCustomSetUrl(url) = url.startsWith(CUSTOM_SET_URL_PREFIX)`。 */
export function isCustomSetUrl(url: string): boolean {
  return url.startsWith(CUSTOM_SET_URL_PREFIX);
}

/** 上游 `customSetIdFromUrl(url) = url.removePrefix(CUSTOM_SET_URL_PREFIX)`。 */
export function customSetIdFromUrl(url: string): string {
  return isCustomSetUrl(url) ? url.substring(CUSTOM_SET_URL_PREFIX.length) : url;
}

/**
 * 上游 `HomepageModels.kt` 的 `enum class HomepageModuleType(val key, val title)` 九值。
 * 本地用字符串联合类型表达 key，title 走 `homepageModuleTypeTitle()`。
 */
export type HomepageModuleType =
  | 'banner'
  | 'ranking'
  | 'gridRanking'
  | 'grid'
  | 'card'
  | 'infiniteGrid'
  | 'buttonGroup'
  | 'waterfall'
  | 'unknown';

/** 上游 `HomepageModuleType.fromKey(key)`：找不到回落 Unknown（key 为空串）。 */
export function homepageModuleTypeOfKey(key: string): HomepageModuleType {
  if (key === 'banner') { return 'banner'; }
  if (key === 'ranking') { return 'ranking'; }
  if (key === 'gridRanking') { return 'gridRanking'; }
  if (key === 'grid') { return 'grid'; }
  if (key === 'card') { return 'card'; }
  if (key === 'infiniteGrid') { return 'infiniteGrid'; }
  if (key === 'buttonGroup') { return 'buttonGroup'; }
  if (key === 'waterfall') { return 'waterfall'; }
  return 'unknown';
}

/** 上游 `HomepageModuleType.key`；Unknown 的 key 是空串。 */
export function homepageModuleTypeKey(type: HomepageModuleType): string {
  return type === 'unknown' ? '' : type;
}

/** 上游 `HomepageModuleType.title`，取值照 `values-zh-rCN` 里的九条。 */
export function homepageModuleTypeTitle(type: HomepageModuleType): string {
  if (type === 'banner') { return '横滑轮播'; }
  if (type === 'ranking') { return '排行榜'; }
  if (type === 'gridRanking') { return '网格排行榜'; }
  if (type === 'grid') { return '网格'; }
  if (type === 'card') { return '推荐卡片'; }
  if (type === 'infiniteGrid') { return '无限网格'; }
  if (type === 'buttonGroup') { return '按钮组'; }
  if (type === 'waterfall') { return '错位瀑布流'; }
  return '未知';
}

/** 上游 `isInfinite(type, layoutConfig) = type == Waterfall.key || type == InfiniteGrid.key`。 */
export function isInfiniteModule(type: HomepageModuleType): boolean {
  return type === 'waterfall' || type === 'infiniteGrid';
}

/**
 * 上游 `ModuleDef.globalIdOf(sourceUrl, key, setId)`：
 * `val targetSetId = setId ?: "src_$sourceUrl"; return "$targetSetId::$sourceUrl::$key"`。
 */
export function moduleGlobalIdOf(sourceUrl: string, key: string, setId: string = ''): string {
  const targetSetId = setId.length > 0 ? setId : `src_${sourceUrl}`;
  return `${targetSetId}::${sourceUrl}::${key}`;
}

/**
 * 上游 `HomepageViewModel.kt:316-340` 的 layoutConfig 解析：
 * 把 JSON 对象的每个键加 `layout_` 前缀塞进 config；数字是整数值时转成长整型字符串
 * （上游 `if (v % 1.0 == 0.0) v.toLong().toString() else v.toString()`）。
 * 解析失败返回空 Map，不让一个坏配置把整个模块打挂。
 */
export function homepageLayoutConfigOf(raw: string): Map<string, string> {
  const config: Map<string, string> = new Map<string, string>();
  if (raw.length === 0) { return config; }
  let parsed: Object | null = null;
  try {
    parsed = JSON.parse(raw) as Object;
  } catch (_) {
    return config;
  }
  if (parsed === null || typeof parsed !== 'object' || Array.isArray(parsed)) { return config; }
  const record = parsed as Record<string, Object>;
  for (const key of Object.keys(record)) {
    const value = record[key];
    if (typeof value === 'number') {
      const numeric = value as number;
      config.set(`layout_${key}`, Number.isInteger(numeric) ? `${Math.trunc(numeric)}` : `${numeric}`);
    } else if (typeof value === 'string') {
      config.set(`layout_${key}`, value as string);
    } else if (typeof value === 'boolean') {
      config.set(`layout_${key}`, (value as boolean) ? 'true' : 'false');
    }
  }
  return config;
}

/** 从 config 读一个整数，缺省或非法时返回 fallback；对齐上游 `config["layout_x"]?.toIntOrNull() ?: fallback`。 */
export function homepageConfigInt(config: Map<string, string>, key: string, fallback: number): number {
  const raw = config.get(key);
  if (raw === undefined) { return fallback; }
  const parsed = parseInt(raw, 10);
  return Number.isFinite(parsed) ? parsed : fallback;
}

/** 上游 `HomepageBookItemUi(book: SearchBook, shelfState = NOT_IN_SHELF)`。 */
export class HomepageBookItemUi {
  book: SearchBookItem;
  shelfState: BookShelfState;

  constructor(book: SearchBookItem, shelfState: BookShelfState = BookShelfState.NOT_IN_SHELF) {
    this.book = book;
    this.shelfState = shelfState;
  }
}

/** 上游 `HomepageRankingSourceUi(title, url?, state)`：排行榜模块里的一个书源页签。 */
export class HomepageRankingSourceUi {
  title: string;
  url: string;
  state: ModuleLoadState;

  constructor(title: string, url: string, state: ModuleLoadState) {
    this.title = title;
    this.url = url;
    this.state = state;
  }
}

/** `ModuleLoadState` 的五个分支判别值，对应上游 sealed interface 的五个子类型。 */
export type ModuleLoadKind = 'loading' | 'loaded' | 'buttons' | 'rankings' | 'error';

/**
 * 上游 `sealed interface ModuleLoadState { Loading; Loaded; Buttons; Rankings; Error }`。
 * 五个分支共用一个 class，未用到的字段保持默认值。
 */
export class ModuleLoadState {
  kind: ModuleLoadKind = 'loading';
  /** Loaded 分支：书列表。 */
  books: HomepageBookItemUi[] = [];
  /** Loaded 分支：还有下一页（仅无限模块为 true）。 */
  hasMore: boolean = false;
  /** Loaded 分支：正在加载下一页。 */
  isLoadingMore: boolean = false;
  /** Loaded 分支：当前页码，从 1 开始。 */
  page: number = 1;
  /** Buttons 分支：分类按钮。 */
  kinds: ExploreKind[] = [];
  /** Rankings 分支：每个书源一个页签，各自带状态。 */
  rankings: HomepageRankingSourceUi[] = [];
  /** Error 分支：错误文案。 */
  message: string = '';

  static loading(): ModuleLoadState {
    return new ModuleLoadState();
  }

  static loaded(books: HomepageBookItemUi[], hasMore: boolean = false,
    isLoadingMore: boolean = false, page: number = 1): ModuleLoadState {
    const state = new ModuleLoadState();
    state.kind = 'loaded';
    state.books = books;
    state.hasMore = hasMore;
    state.isLoadingMore = isLoadingMore;
    state.page = page;
    return state;
  }

  static buttons(kinds: ExploreKind[]): ModuleLoadState {
    const state = new ModuleLoadState();
    state.kind = 'buttons';
    state.kinds = kinds;
    return state;
  }

  static rankings(rankings: HomepageRankingSourceUi[]): ModuleLoadState {
    const state = new ModuleLoadState();
    state.kind = 'rankings';
    state.rankings = rankings;
    return state;
  }

  static error(message: string): ModuleLoadState {
    const state = new ModuleLoadState();
    state.kind = 'error';
    state.message = message;
    return state;
  }
}

/**
 * 上游 `HomepageModuleUi(sourceUrl, setName, globalId, type, title, exploreUrl?, customSetId?,
 * layoutConfig?, state, config)`。`config` 是 `layoutConfig` 解析后的 `layout_*` 键值表。
 */
export class HomepageModuleUi {
  sourceUrl: string = '';
  setName: string = '';
  globalId: string = '';
  type: HomepageModuleType = 'unknown';
  title: string = '';
  exploreUrl: string = '';
  customSetId: string = '';
  layoutConfig: string = '';
  state: ModuleLoadState = ModuleLoadState.loading();
  config: Map<string, string> = new Map<string, string>();
}

/**
 * 上游 `HomepageFeedActions` 六个回调。
 * 用 class 而不是六个散参数：`@Prop` 传对象时 ArkTS 只做一层浅拷贝，回调闭包仍指向父组件。
 */
export class HomepageFeedActions {
  /** 点模块标题右侧箭头：`(sourceUrl, exploreUrl, title)`。 */
  onModuleHeaderClick: (sourceUrl: string, exploreUrl: string, title: string) => void =
    (_sourceUrl: string, _exploreUrl: string, _title: string) => {};
  /** 错误卡里的「重试」。 */
  onRetryModule: (globalId: string) => void = (_globalId: string) => {};
  /** 无限模块触底。 */
  onLoadMoreModule: (globalId: string) => void = (_globalId: string) => {};
  /** 点书：`(book, sharedCoverKey)`。 */
  onBookClick: (book: SearchBookItem, sharedCoverKey: string) => void =
    (_book: SearchBookItem, _sharedCoverKey: string) => {};
  /** 按钮组里点一个分类：`(sourceUrl, url, title)`。 */
  onKindUrlClick: (sourceUrl: string, url: string, title: string) => void =
    (_sourceUrl: string, _url: string, _title: string) => {};
  /** 按钮组里点刷新。 */
  onRefreshButtonGroup: (globalId: string) => void = (_globalId: string) => {};
}

/** 空动作集，供 `@Prop actions` 的默认值使用（ArkTS 要求字段有初值）。 */
export function emptyHomepageFeedActions(): HomepageFeedActions {
  return new HomepageFeedActions();
}

/** 把一组书按 `HomepageBookItemUi` 包装，书架状态由调用方给出的判定函数决定。 */
export function homepageBookItemsOf(books: SearchBookItem[],
  shelfStateOf: (book: SearchBookItem) => BookShelfState): HomepageBookItemUi[] {
  const items: HomepageBookItemUi[] = [];
  for (const book of books) {
    items.push(new HomepageBookItemUi(book, shelfStateOf(book)));
  }
  return items;
}
