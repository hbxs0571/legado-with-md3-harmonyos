/**
 * RSS 收藏页的界面契约。
 *
 * 逐项对齐上游 `ui/rss/favorites/RssFavoritesViewModel.kt`（161 行）里同文件内的
 * `RssFavoritesUiState` / `RssFavoritesIntent` / `RssFavoritesEffect` 三处声明。
 *
 * 与上游的差异只有一处：上游 `selectedIds: ImmutableSet<String>`，本地用 `string[]`
 * 承载同一个集合（ArkTS 没有 `persistentSetOf`，用数组 + 包含判断等价）。
 */
import { RssStar } from '../../model/RssStar';

/** 上游 `ListUiState<RssStar>` 的公共字段在本地展开成显式字段。 */
export interface RssFavoritesUiState {
  /** 上游 `items`：当前分组 + 搜索词过滤后的收藏。 */
  items: RssStar[];
  /** 上游 `selectedIds`：选中项 id，形如 `origin|link`。 */
  selectedIds: string[];
  /** 上游 `searchKey`。 */
  searchKey: string;
  /** 上游 `isSearch`。 */
  isSearch: boolean;
  /** 上游 `isLoading`：本地查表是即时的，恒为 false，保留字段与上游同形。 */
  isLoading: boolean;
  /** 上游 `currentGroup`：空串表示「全部」。 */
  currentGroup: string;
  /** 上游 `groups`：库里出现过的全部分组名。 */
  groups: string[];
}

export function emptyRssFavoritesUiState(): RssFavoritesUiState {
  return {
    items: [],
    selectedIds: [],
    searchKey: '',
    isSearch: false,
    isLoading: false,
    currentGroup: '',
    groups: []
  };
}

/** 上游 `itemId(star) = "${star.origin}|${star.link}"`。 */
export function rssFavoriteItemId(star: RssStar): string {
  return `${star.origin}|${star.link}`;
}

/**
 * 上游 `AddSelectedToGroup` / `RemoveSelectedFromGroup` 里的分组串处理：
 * 逗号分隔、去空、去重（上游 `.filter(String::isNotBlank).distinct().joinToString(",")`）。
 */
export function rssFavoriteAddGroup(current: string, group: string): string {
  const parts: string[] = [];
  const push = (value: string): void => {
    const trimmed: string = value.trim();
    if (trimmed.length > 0 && !parts.includes(trimmed)) {
      parts.push(trimmed);
    }
  };
  current.split(',').forEach((value: string) => push(value));
  push(group);
  return parts.join(',');
}

/** 上游 `RemoveSelectedFromGroup` 的分组串处理：去空、去掉指定分组。 */
export function rssFavoriteRemoveGroup(current: string, group: string): string {
  const parts: string[] = [];
  current.split(',').forEach((value: string) => {
    const trimmed: string = value.trim();
    if (trimmed.length > 0 && trimmed !== group && !parts.includes(trimmed)) {
      parts.push(trimmed);
    }
  });
  return parts.join(',');
}

/** 意图种类，与上游 `sealed interface RssFavoritesIntent` 的 14 个成员一一对应。 */
export type RssFavoritesIntentKind =
  | 'ToggleSearch'
  | 'Search'
  | 'ChangeGroup'
  | 'ToggleSelection'
  | 'SelectAll'
  | 'InvertSelection'
  | 'ClearSelection'
  | 'DeleteSelected'
  | 'AddSelectedToGroup'
  | 'RemoveSelectedFromGroup'
  | 'UpdateGroup'
  | 'DeleteGroup'
  | 'DeleteAll'
  | 'DeleteStar';

/**
 * 单接口承载全部意图。
 *
 * ArkTS 的联合类型不会按 `kind` 自动收窄到分支载荷，所以上游每个 `data class` 的参数
 * 在这里展开成可选字段，由容器按 `kind` 取用。
 */
export interface RssFavoritesIntent {
  kind: RssFavoritesIntentKind;
  /** `ToggleSearch` 的 `enabled`。 */
  enabled: boolean;
  /** `Search` 的 `query`；`ChangeGroup` / `DeleteGroup` / `AddSelectedToGroup` /
   *  `RemoveSelectedFromGroup` / `UpdateGroup` 的 `group`。 */
  textValue: string;
  /** `ToggleSelection` / `UpdateGroup` / `DeleteStar` 携带的收藏项。 */
  star: RssStar | undefined;
}

function rssFavoritesIntent(kind: RssFavoritesIntentKind): RssFavoritesIntent {
  return { kind: kind, enabled: false, textValue: '', star: undefined };
}

export function rssFavoritesIntentToggleSearch(enabled: boolean): RssFavoritesIntent {
  const intent = rssFavoritesIntent('ToggleSearch');
  intent.enabled = enabled;
  return intent;
}

export function rssFavoritesIntentSearch(query: string): RssFavoritesIntent {
  const intent = rssFavoritesIntent('Search');
  intent.textValue = query;
  return intent;
}

export function rssFavoritesIntentChangeGroup(group: string): RssFavoritesIntent {
  const intent = rssFavoritesIntent('ChangeGroup');
  intent.textValue = group;
  return intent;
}

export function rssFavoritesIntentToggleSelection(star: RssStar): RssFavoritesIntent {
  const intent = rssFavoritesIntent('ToggleSelection');
  intent.star = star;
  return intent;
}

export function rssFavoritesIntentSelectAll(): RssFavoritesIntent {
  return rssFavoritesIntent('SelectAll');
}

export function rssFavoritesIntentInvertSelection(): RssFavoritesIntent {
  return rssFavoritesIntent('InvertSelection');
}

export function rssFavoritesIntentClearSelection(): RssFavoritesIntent {
  return rssFavoritesIntent('ClearSelection');
}

export function rssFavoritesIntentDeleteSelected(): RssFavoritesIntent {
  return rssFavoritesIntent('DeleteSelected');
}

export function rssFavoritesIntentAddSelectedToGroup(group: string): RssFavoritesIntent {
  const intent = rssFavoritesIntent('AddSelectedToGroup');
  intent.textValue = group;
  return intent;
}

export function rssFavoritesIntentRemoveSelectedFromGroup(group: string): RssFavoritesIntent {
  const intent = rssFavoritesIntent('RemoveSelectedFromGroup');
  intent.textValue = group;
  return intent;
}

export function rssFavoritesIntentUpdateGroup(star: RssStar, group: string): RssFavoritesIntent {
  const intent = rssFavoritesIntent('UpdateGroup');
  intent.star = star;
  intent.textValue = group;
  return intent;
}

export function rssFavoritesIntentDeleteGroup(group: string): RssFavoritesIntent {
  const intent = rssFavoritesIntent('DeleteGroup');
  intent.textValue = group;
  return intent;
}

export function rssFavoritesIntentDeleteAll(): RssFavoritesIntent {
  return rssFavoritesIntent('DeleteAll');
}

export function rssFavoritesIntentDeleteStar(star: RssStar): RssFavoritesIntent {
  const intent = rssFavoritesIntent('DeleteStar');
  intent.star = star;
  return intent;
}

/** 上游 `sealed interface RssFavoritesEffect` 是空接口，本地留同形空壳。 */
export interface RssFavoritesEffect {
  kind: string;
}

export function emptyRssFavoritesEffect(): RssFavoritesEffect {
  return { kind: '' };
}
