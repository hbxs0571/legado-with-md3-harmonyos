/**
 * RSS 订阅源管理页契约。
 *
 * 逐项对齐上游 `ui/rss/source/manage/RssSourceViewModel.kt`（422 行）：
 *   - `RssSourceItemUi(id, name, group, isEnabled, source)`，`id` 就是 `sourceUrl`；
 *   - `RssSourceUiState` 在基类 `ListUiState` 的四个字段之外补
 *     `groupFilterName` / `groups` / `importState`；
 *   - 27 支 intent，一支 effect（`ShowSnackbar`，带可选的动作文案与链接，
 *     上传成功时用来「复制链接」）。
 *
 * 平台差异（本文件内注明，不散落到别处）：
 *   上游 `Export(uri: Uri, items, ids)` 里的 `uri` 在本地是路径字符串——
 *   ArkTS 的 `fileIo` 用路径 + fd，不引入 `Uri` 类型。
 */

import { RssSource } from '../../model/RssSource';
import {
  BaseImportUiState,
  ImportItemWrapper,
  InteractionState,
  ListUiState,
  SelectableItem,
  importStateIdle,
  interactionStateDefault
} from './UiStateBasics';

/** 上游 `FILTER_ENABLED`：分组过滤下拉里的「已启用」伪分组。 */
export const RSS_SOURCE_FILTER_ENABLED: string = '@enabled';
/** 上游 `FILTER_DISABLED`。 */
export const RSS_SOURCE_FILTER_DISABLED: string = '@disabled';
/** 上游 `FILTER_LOGIN`。 */
export const RSS_SOURCE_FILTER_LOGIN: string = '@login';
/** 上游 `FILTER_NO_GROUP`。 */
export const RSS_SOURCE_FILTER_NO_GROUP: string = '@noGroup';
/** 上游 `PREFIX_GROUP`：真实分组在过滤值里带这个前缀。 */
export const RSS_SOURCE_PREFIX_GROUP: string = 'group:';

/** 上游 `RssSourceItemUi`。 */
export interface RssSourceItemUi extends SelectableItem<string> {
  id: string;
  name: string;
  group: string | undefined;
  isEnabled: boolean;
  source: RssSource;
}

/** 上游 `RssSourceItemUi(sourceUrl, sourceName, sourceGroup, enabled, this)`。 */
export function rssSourceItemUi(source: RssSource): RssSourceItemUi {
  return {
    id: source.sourceUrl,
    name: source.sourceName,
    group: source.sourceGroup === null ? undefined : source.sourceGroup,
    isEnabled: source.enabled,
    source: source
  };
}

/** 上游 `RssSourceUiState`。 */
export interface RssSourceUiState extends ListUiState<RssSourceItemUi> {
  /** 当前分组过滤的**显示名**（上游 `_groupFilterName`），`undefined` 表示「全部」。 */
  groupFilterName: string | undefined;
  /** 全部分组名（上游 `groupsFlow`）。 */
  groups: string[];
  /** 批量导入面板状态。 */
  importState: BaseImportUiState<RssSource>;
}

/** 上游 `RssSourceUiState(interaction = InteractionState(isLoading = true))`。 */
export function emptyRssSourceUiState(): RssSourceUiState {
  const interaction: InteractionState = interactionStateDefault();
  interaction.isLoading = true;
  return {
    items: [],
    selectedIds: [],
    searchKey: '',
    interaction: interaction,
    groupFilterName: undefined,
    groups: [],
    importState: importStateIdle<RssSource>()
  };
}

/** 上游 `isSearch` = `interaction.isSearchMode`。 */
export function rssSourceIsSearch(state: RssSourceUiState): boolean {
  return state.interaction.isSearchMode;
}

/**
 * 上游 `isLoading` = `interaction.isUploading`。
 *
 * 注意上游的 `composeUiState` 把 `importState is Loading` 也并进 `isUploading`，
 * 所以导入面板转圈时标题栏也会显示加载中——这个合成在容器里做，不在这里重复判断。
 */
export function rssSourceIsLoading(state: RssSourceUiState): boolean {
  return state.interaction.isUploading;
}

/** 上游 27 支 intent 的 kind 常量。 */
export enum RssSourceIntentKind {
  SET_SEARCH_MODE = 'SetSearchMode',
  SET_SEARCH_QUERY = 'SetSearchQuery',
  SET_SELECTION = 'SetSelection',
  TOGGLE_SELECTION = 'ToggleSelection',
  SET_GROUP_FILTER = 'SetGroupFilter',
  MOVE_ITEM = 'MoveItem',
  IMPORT = 'Import',
  EXPORT = 'Export',
  UPLOAD = 'Upload',
  TOGGLE_IMPORT_ITEM = 'ToggleImportItem',
  TOGGLE_IMPORT_ALL = 'ToggleImportAll',
  UPDATE_IMPORT_ITEM = 'UpdateImportItem',
  DELETE = 'Delete',
  DELETE_SELECTION = 'DeleteSelection',
  UPDATE = 'Update',
  ENABLE_SELECTION = 'EnableSelection',
  DISABLE_SELECTION = 'DisableSelection',
  ADD_SELECTION_TO_GROUP = 'AddSelectionToGroup',
  REMOVE_SELECTION_FROM_GROUP = 'RemoveSelectionFromGroup',
  UPDATE_GROUP = 'UpdateGroup',
  DELETE_GROUP = 'DeleteGroup',
  DELETE_GROUPS = 'DeleteGroups',
  CHECK_SELECTED_INTERVAL = 'CheckSelectedInterval',
  CANCEL_IMPORT = 'CancelImport',
  SAVE_IMPORTED_RULES = 'SaveImportedRules',
  SAVE_SORT_ORDER = 'SaveSortOrder',
  IMPORT_DEFAULT = 'ImportDefault'
}

/**
 * 上游 `RssSourceIntent`。
 *
 * 上游 27 个分支的参数形态各不相同，本地合成一个结构体：
 * `kind` 定分支，其余字段按分支取用（`index`/`from`/`to`/`boolValue`/`textValue`/
 * `ids`/`items`/`source`/`uri`）。
 */
export interface RssSourceIntent {
  kind: RssSourceIntentKind;
  /** `SetSearchMode` 的开关值。 */
  boolValue: boolean;
  /** `SetSearchQuery` 的搜索词 / `AddSelectionToGroup` 与 `RemoveSelectionFromGroup` 的分组串 / `UpdateGroup` 的旧名 / `Import` 的原文 / `Export` 的落盘路径。 */
  textValue: string;
  /** `UpdateGroup` 的新名。 */
  textValue2: string;
  /** `ToggleImportItem` / `UpdateImportItem` 的下标。 */
  index: number;
  /** `MoveItem` 的起止下标。 */
  from: number;
  to: number;
  /** 选中集合；`SetSelection`/`DeleteSelection`/`EnableSelection`/`DisableSelection`/`Export`/`Upload`/`CheckSelectedInterval` 用。 */
  ids: Set<string>;
  /** 当前列表项快照；`Export`/`Upload`/`CheckSelectedInterval` 用。 */
  items: RssSourceItemUi[];
  /** `Delete`/`Update`/`UpdateImportItem` 的实体。 */
  source: RssSource | undefined;
  /** `DeleteGroups` 的分组列表。 */
  groups: string[];
}

function rssSourceIntentOf(kind: RssSourceIntentKind): RssSourceIntent {
  return {
    kind: kind,
    boolValue: false,
    textValue: '',
    textValue2: '',
    index: -1,
    from: -1,
    to: -1,
    ids: new Set<string>(),
    items: [],
    source: undefined,
    groups: []
  };
}

export function rssSourceIntentSetSearchMode(enabled: boolean): RssSourceIntent {
  const intent = rssSourceIntentOf(RssSourceIntentKind.SET_SEARCH_MODE);
  intent.boolValue = enabled;
  return intent;
}

export function rssSourceIntentSetSearchQuery(query: string): RssSourceIntent {
  const intent = rssSourceIntentOf(RssSourceIntentKind.SET_SEARCH_QUERY);
  intent.textValue = query;
  return intent;
}

export function rssSourceIntentSetSelection(ids: Set<string>): RssSourceIntent {
  const intent = rssSourceIntentOf(RssSourceIntentKind.SET_SELECTION);
  intent.ids = ids;
  return intent;
}

export function rssSourceIntentToggleSelection(id: string): RssSourceIntent {
  const intent = rssSourceIntentOf(RssSourceIntentKind.TOGGLE_SELECTION);
  intent.textValue = id;
  return intent;
}

/** `filter` 为空串表示「全部」（上游传 `null`）。 */
export function rssSourceIntentSetGroupFilter(filter: string): RssSourceIntent {
  const intent = rssSourceIntentOf(RssSourceIntentKind.SET_GROUP_FILTER);
  intent.textValue = filter;
  return intent;
}

export function rssSourceIntentMoveItem(from: number, to: number): RssSourceIntent {
  const intent = rssSourceIntentOf(RssSourceIntentKind.MOVE_ITEM);
  intent.from = from;
  intent.to = to;
  return intent;
}

export function rssSourceIntentImport(text: string): RssSourceIntent {
  const intent = rssSourceIntentOf(RssSourceIntentKind.IMPORT);
  intent.textValue = text;
  return intent;
}

export function rssSourceIntentExport(uri: string, items: RssSourceItemUi[],
  ids: Set<string>): RssSourceIntent {
  const intent = rssSourceIntentOf(RssSourceIntentKind.EXPORT);
  intent.textValue = uri;
  intent.items = items;
  intent.ids = ids;
  return intent;
}

export function rssSourceIntentUpload(ids: Set<string>, items: RssSourceItemUi[]): RssSourceIntent {
  const intent = rssSourceIntentOf(RssSourceIntentKind.UPLOAD);
  intent.ids = ids;
  intent.items = items;
  return intent;
}

export function rssSourceIntentToggleImportItem(index: number): RssSourceIntent {
  const intent = rssSourceIntentOf(RssSourceIntentKind.TOGGLE_IMPORT_ITEM);
  intent.index = index;
  return intent;
}

export function rssSourceIntentToggleImportAll(selected: boolean): RssSourceIntent {
  const intent = rssSourceIntentOf(RssSourceIntentKind.TOGGLE_IMPORT_ALL);
  intent.boolValue = selected;
  return intent;
}

export function rssSourceIntentUpdateImportItem(index: number, source: RssSource): RssSourceIntent {
  const intent = rssSourceIntentOf(RssSourceIntentKind.UPDATE_IMPORT_ITEM);
  intent.index = index;
  intent.source = source;
  return intent;
}

export function rssSourceIntentDelete(source: RssSource): RssSourceIntent {
  const intent = rssSourceIntentOf(RssSourceIntentKind.DELETE);
  intent.source = source;
  return intent;
}

export function rssSourceIntentDeleteSelection(ids: Set<string>): RssSourceIntent {
  const intent = rssSourceIntentOf(RssSourceIntentKind.DELETE_SELECTION);
  intent.ids = ids;
  return intent;
}

export function rssSourceIntentUpdate(source: RssSource): RssSourceIntent {
  const intent = rssSourceIntentOf(RssSourceIntentKind.UPDATE);
  intent.source = source;
  return intent;
}

export function rssSourceIntentEnableSelection(ids: Set<string>): RssSourceIntent {
  const intent = rssSourceIntentOf(RssSourceIntentKind.ENABLE_SELECTION);
  intent.ids = ids;
  return intent;
}

export function rssSourceIntentDisableSelection(ids: Set<string>): RssSourceIntent {
  const intent = rssSourceIntentOf(RssSourceIntentKind.DISABLE_SELECTION);
  intent.ids = ids;
  return intent;
}

export function rssSourceIntentAddSelectionToGroup(ids: Set<string>, group: string): RssSourceIntent {
  const intent = rssSourceIntentOf(RssSourceIntentKind.ADD_SELECTION_TO_GROUP);
  intent.ids = ids;
  intent.textValue = group;
  return intent;
}

export function rssSourceIntentRemoveSelectionFromGroup(ids: Set<string>,
  group: string): RssSourceIntent {
  const intent = rssSourceIntentOf(RssSourceIntentKind.REMOVE_SELECTION_FROM_GROUP);
  intent.ids = ids;
  intent.textValue = group;
  return intent;
}

export function rssSourceIntentUpdateGroup(oldGroup: string, newGroup: string): RssSourceIntent {
  const intent = rssSourceIntentOf(RssSourceIntentKind.UPDATE_GROUP);
  intent.textValue = oldGroup;
  intent.textValue2 = newGroup;
  return intent;
}

export function rssSourceIntentDeleteGroup(group: string): RssSourceIntent {
  const intent = rssSourceIntentOf(RssSourceIntentKind.DELETE_GROUP);
  intent.textValue = group;
  return intent;
}

export function rssSourceIntentDeleteGroups(groups: string[]): RssSourceIntent {
  const intent = rssSourceIntentOf(RssSourceIntentKind.DELETE_GROUPS);
  intent.groups = groups;
  return intent;
}

export function rssSourceIntentCheckSelectedInterval(ids: Set<string>,
  items: RssSourceItemUi[]): RssSourceIntent {
  const intent = rssSourceIntentOf(RssSourceIntentKind.CHECK_SELECTED_INTERVAL);
  intent.ids = ids;
  intent.items = items;
  return intent;
}

export function rssSourceIntentCancelImport(): RssSourceIntent {
  return rssSourceIntentOf(RssSourceIntentKind.CANCEL_IMPORT);
}

export function rssSourceIntentSaveImportedRules(): RssSourceIntent {
  return rssSourceIntentOf(RssSourceIntentKind.SAVE_IMPORTED_RULES);
}

export function rssSourceIntentSaveSortOrder(): RssSourceIntent {
  return rssSourceIntentOf(RssSourceIntentKind.SAVE_SORT_ORDER);
}

export function rssSourceIntentImportDefault(): RssSourceIntent {
  return rssSourceIntentOf(RssSourceIntentKind.IMPORT_DEFAULT);
}

/** 上游 `RssSourceEffect`：目前只有 `ShowSnackbar` 一支。 */
export interface RssSourceEffect {
  kind: string;
  message: string;
  /** 右侧动作文案（上传成功时为「复制链接」）。 */
  actionLabel: string;
  /** 动作要复制的链接。 */
  url: string;
}

/** 上游 `RssSourceEffect.ShowSnackbar(message, actionLabel, url)`。 */
export function rssSourceEffectShowSnackbar(message: string, actionLabel: string = '',
  url: string = ''): RssSourceEffect {
  return { kind: 'ShowSnackbar', message: message, actionLabel: actionLabel, url: url };
}

/** 导入面板里「已选 n / m」的计数；与 `importRulesSelectedCount` 同义，单独留一份便于页面读。 */
export function rssSourceImportSelectedCount(items: ImportItemWrapper<RssSource>[]): number {
  let count = 0;
  for (let index = 0; index < items.length; index++) {
    if (items[index].isSelected) {
      count++;
    }
  }
  return count;
}
