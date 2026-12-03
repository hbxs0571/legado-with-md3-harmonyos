/**
 * 书源管理页的界面契约。
 *
 * 逐项对齐上游 ui/book/source/manage/BookSourceContract.kt（127 行）：
 * 列表项、勾选态、分组、排序、校验进度与选项、导入流程、上传与导出。
 *
 * 三处平台适配（理由见下，均不改语义）：
 * 1. **`selectedIds: ImmutableSet<String>` → `string[]`**。本地 `domain/contract/UiStateBasics.ets`
 *    的 `ListUiState<T>` 已约定选中主键用数组（状态整体替换、不就地改），本契约继承它就必须同形，
 *    否则同一页里两份选中态不能互赋。Intent 里的 `ids` 参数同样用数组。
 * 2. **`Export(uri: Uri, ...)` → 路径字符串**。本地文件选择返回沙箱路径，没有 `content://` 形态。
 * 3. **`BaseImportUiState<BookSource>` 直接用本地同名的判别联合**（`kind` 字段），
 *    泛型参数是 `BookSource` 实体，与上游一致。
 */

import { BookSource } from '../../model/BookSource';
import {
  BaseImportUiState, ImportStatus, InteractionState, ListUiState,
  importStateIdle, interactionStateDefault
} from './UiStateBasics';

/** 上游 `ui/book/source/manage/BookSourceSort.kt` 的排序方式，顺序即菜单顺序。 */
export enum BookSourceSort {
  Default = 0,
  Name = 1,
  Url = 2,
  Weight = 3,
  Update = 4,
  Enable = 5,
  Respond = 6
}

/** 上游 `BookSourceItemUi`：列表里的一行书源。 */
export interface BookSourceItemUi {
  /** 上游 `SelectableItem<String>` 的主键，即书源 URL。 */
  id: string;
  domain: string;
  name: string;
  /** 分组名；`null` = 未分组（上游 `String?`）。 */
  group?: string;
  enabled: boolean;
  enabledExplore: boolean;
  hasLoginUrl: boolean;
  hasExploreUrl: boolean;
  /** 校验失败原因；`null` = 没校验过或通过（上游 `String? = null`）。 */
  checkMessage?: string;
  customOrder: number;
}

/** 上游 `BookSourceCheckOptionsUi`：校验前的选项，默认值逐项照抄。 */
export interface BookSourceCheckOptionsUi {
  timeoutSeconds: number;
  checkSearch: boolean;
  checkDiscovery: boolean;
  checkInfo: boolean;
  checkCategory: boolean;
  checkContent: boolean;
}

/** 上游 `BookSourceCheckOptionsUi()` 的默认值。 */
export function bookSourceCheckOptionsUiDefault(): BookSourceCheckOptionsUi {
  return {
    timeoutSeconds: 180,
    checkSearch: true,
    checkDiscovery: true,
    checkInfo: true,
    checkCategory: true,
    checkContent: true
  };
}

/** 上游 `BookSourceUiState`。 */
export interface BookSourceUiState extends ListUiState<BookSourceItemUi> {
  /** 按分组筛选；`null` = 不筛（上游 `String?`）。 */
  groupFilterName?: string;
  /** 按状态筛选（启用/停用/有发现…）；`null` = 不筛（上游 `String?`）。 */
  activeFilter?: string;
  groups: string[];
  sort: BookSourceSort;
  sortAscending: boolean;
  groupByDomain: boolean;
  importState: BaseImportUiState<BookSource>;
  /** 校验进度文案；`null` = 未在校验（上游 `String?`）。 */
  checkProgress?: string;
  checkOptions: BookSourceCheckOptionsUi;
}

/** 上游 `BookSourceUiState()` 的默认值（`interaction` 的 `isLoading` 默认 true）。 */
export function emptyBookSourceUiState(): BookSourceUiState {
  const interaction: InteractionState = interactionStateDefault();
  interaction.isLoading = true;
  return {
    items: [],
    selectedIds: [],
    searchKey: '',
    groupFilterName: undefined,
    activeFilter: undefined,
    groups: [],
    sort: BookSourceSort.Default,
    sortAscending: true,
    groupByDomain: false,
    importState: importStateIdle<BookSource>(),
    checkProgress: undefined,
    checkOptions: bookSourceCheckOptionsUiDefault(),
    interaction: interaction
  };
}

/** 上游 `BookSourceUiState.isSearch get() = interaction.isSearchMode`。 */
export function bookSourceIsSearch(state: BookSourceUiState): boolean {
  return state.interaction.isSearchMode;
}

/** 上游 `BookSourceUiState.isLoading get() = interaction.isLoading`（注意与本页 `ListUiState` 的通用派生不同）。 */
export function bookSourceIsLoading(state: BookSourceUiState): boolean {
  return state.interaction.isLoading;
}

/** 上游 `BookSourceIntent` 的用户动作。 */
export interface BookSourceIntent {
  kind: string;
  /** 第一个字符串槽：搜索词 / 筛选值 / 分组名 / 校验关键词 / 导入文本 / 导出文件名。 */
  textValue: string;
  /** 第二个字符串槽：`UpdateGroup` 的新分组名。 */
  secondText: string;
  /** 数值槽：`ToggleImportItem`/`UpdateImportItem` 的下标、`MoveItem` 的 from。 */
  numberValue: number;
  /** 第二个数值槽：`MoveItem` 的 to。 */
  secondNumber: number;
  /** 布尔槽：`SetSearchMode`/`SetEnabled`/`ToggleImportAll`/`SetImportKeep*` 的开头。 */
  boolValue: boolean;
  /** 主键集合：批量操作的目标。 */
  ids: string[];
  /** 单个主键：`ToggleSelection`/`SetEnabled`/`UpdateImportItem` 等的目标。 */
  id: string;
  /** 排序方式：`SetSort`。 */
  sort: BookSourceSort;
  /** 校验选项：`StartCheck`/`UpdateCheckOptions`。 */
  options?: BookSourceCheckOptionsUi;
  /** 导入项状态筛选：`SelectImportStatus`。 */
  importStatus: ImportStatus;
  /** 自定义分组：`SetImportCustomGroup`。 */
  customGroup?: string;
  /** `SetImportCustomGroup` 的「加组」开关。 */
  addGroup: boolean;
  /** `CommitSortOrder` 的方向。 */
  ascending: boolean;
  /** `MoveToEdge` 的方向（true = 置顶）。 */
  toTop: boolean;
  /** `UpdateImportItem` 修改后的书源。 */
  importSource?: BookSource;
}

function intent(kind: string): BookSourceIntent {
  return {
    kind: kind, textValue: '', secondText: '', numberValue: 0, secondNumber: 0,
    boolValue: false, ids: [], id: '', sort: BookSourceSort.Default, importStatus: ImportStatus.New,
    addGroup: false, ascending: true, toTop: false
  };
}

export function bookSourceIntentSetSearchMode(enabled: boolean): BookSourceIntent {
  const it = intent('SetSearchMode');
  it.boolValue = enabled;
  return it;
}

export function bookSourceIntentSetSearchQuery(query: string): BookSourceIntent {
  const it = intent('SetSearchQuery');
  it.textValue = query;
  return it;
}

export function bookSourceIntentSetSelection(ids: string[]): BookSourceIntent {
  const it = intent('SetSelection');
  it.ids = ids;
  return it;
}

export function bookSourceIntentToggleSelection(id: string): BookSourceIntent {
  const it = intent('ToggleSelection');
  it.id = id;
  return it;
}

export function bookSourceIntentSetFilter(filter: string | undefined): BookSourceIntent {
  const it = intent('SetFilter');
  it.textValue = filter === undefined ? '' : filter;
  it.customGroup = filter;
  return it;
}

export function bookSourceIntentSetSort(sort: BookSourceSort): BookSourceIntent {
  const it = intent('SetSort');
  it.sort = sort;
  return it;
}

export function bookSourceIntentToggleSortDirection(): BookSourceIntent {
  return intent('ToggleSortDirection');
}

export function bookSourceIntentToggleGroupByDomain(): BookSourceIntent {
  return intent('ToggleGroupByDomain');
}

export function bookSourceIntentSetEnabled(id: string, enabled: boolean): BookSourceIntent {
  const it = intent('SetEnabled');
  it.id = id;
  it.boolValue = enabled;
  return it;
}

export function bookSourceIntentSetEnabledForSelection(ids: string[], enabled: boolean): BookSourceIntent {
  const it = intent('SetEnabledForSelection');
  it.ids = ids;
  it.boolValue = enabled;
  return it;
}

export function bookSourceIntentSetExploreEnabled(ids: string[], enabled: boolean): BookSourceIntent {
  const it = intent('SetExploreEnabled');
  it.ids = ids;
  it.boolValue = enabled;
  return it;
}

export function bookSourceIntentDelete(ids: string[]): BookSourceIntent {
  const it = intent('Delete');
  it.ids = ids;
  return it;
}

export function bookSourceIntentMoveToEdge(ids: string[], toTop: boolean): BookSourceIntent {
  const it = intent('MoveToEdge');
  it.ids = ids;
  it.toTop = toTop;
  return it;
}

export function bookSourceIntentMoveItem(from: number, to: number): BookSourceIntent {
  const it = intent('MoveItem');
  it.numberValue = from;
  it.secondNumber = to;
  return it;
}

export function bookSourceIntentSaveSortOrder(): BookSourceIntent {
  return intent('SaveSortOrder');
}

export function bookSourceIntentCommitSortOrder(ids: string[], ascending: boolean): BookSourceIntent {
  const it = intent('CommitSortOrder');
  it.ids = ids;
  it.ascending = ascending;
  return it;
}

export function bookSourceIntentAddToGroup(ids: string[], group: string): BookSourceIntent {
  const it = intent('AddToGroup');
  it.ids = ids;
  it.textValue = group;
  return it;
}

export function bookSourceIntentRemoveFromGroup(ids: string[], group: string): BookSourceIntent {
  const it = intent('RemoveFromGroup');
  it.ids = ids;
  it.textValue = group;
  return it;
}

export function bookSourceIntentUpdateGroup(oldName: string, newName: string): BookSourceIntent {
  const it = intent('UpdateGroup');
  it.textValue = oldName;
  it.secondText = newName;
  return it;
}

export function bookSourceIntentDeleteGroup(group: string): BookSourceIntent {
  const it = intent('DeleteGroup');
  it.textValue = group;
  return it;
}

export function bookSourceIntentDeleteGroups(groups: string[]): BookSourceIntent {
  const it = intent('DeleteGroups');
  it.ids = groups;
  return it;
}

export function bookSourceIntentCheckSelectedInterval(ids: string[]): BookSourceIntent {
  const it = intent('CheckSelectedInterval');
  it.ids = ids;
  return it;
}

export function bookSourceIntentStartCheck(ids: string[], keyword: string,
  options: BookSourceCheckOptionsUi): BookSourceIntent {
  const it = intent('StartCheck');
  it.ids = ids;
  it.textValue = keyword;
  it.options = options;
  return it;
}

export function bookSourceIntentUpdateCheckOptions(options: BookSourceCheckOptionsUi): BookSourceIntent {
  const it = intent('UpdateCheckOptions');
  it.options = options;
  return it;
}

export function bookSourceIntentCancelCheck(): BookSourceIntent {
  return intent('CancelCheck');
}

export function bookSourceIntentImport(text: string): BookSourceIntent {
  const it = intent('Import');
  it.textValue = text;
  return it;
}

export function bookSourceIntentExport(path: string, ids: string[]): BookSourceIntent {
  const it = intent('Export');
  it.textValue = path;
  it.ids = ids;
  return it;
}

export function bookSourceIntentUpload(ids: string[]): BookSourceIntent {
  const it = intent('Upload');
  it.ids = ids;
  return it;
}

export function bookSourceIntentToggleImportItem(index: number): BookSourceIntent {
  const it = intent('ToggleImportItem');
  it.numberValue = index;
  return it;
}

export function bookSourceIntentToggleImportAll(selected: boolean): BookSourceIntent {
  const it = intent('ToggleImportAll');
  it.boolValue = selected;
  return it;
}

export function bookSourceIntentUpdateImportItem(index: number, source: BookSource): BookSourceIntent {
  const it = intent('UpdateImportItem');
  it.numberValue = index;
  it.importSource = source;
  return it;
}

export function bookSourceIntentSelectImportStatus(status: ImportStatus): BookSourceIntent {
  const it = intent('SelectImportStatus');
  it.importStatus = status;
  return it;
}

export function bookSourceIntentSetImportKeepName(enabled: boolean): BookSourceIntent {
  const it = intent('SetImportKeepName');
  it.boolValue = enabled;
  return it;
}

export function bookSourceIntentSetImportKeepGroup(enabled: boolean): BookSourceIntent {
  const it = intent('SetImportKeepGroup');
  it.boolValue = enabled;
  return it;
}

export function bookSourceIntentSetImportKeepEnable(enabled: boolean): BookSourceIntent {
  const it = intent('SetImportKeepEnable');
  it.boolValue = enabled;
  return it;
}

export function bookSourceIntentSetImportCustomGroup(group: string | undefined, add: boolean): BookSourceIntent {
  const it = intent('SetImportCustomGroup');
  it.customGroup = group;
  it.addGroup = add;
  return it;
}

export function bookSourceIntentCancelImport(): BookSourceIntent {
  return intent('CancelImport');
}

export function bookSourceIntentSaveImportedSources(): BookSourceIntent {
  return intent('SaveImportedSources');
}

/** 上游 `BookSourceEffect` 的一次性副作用。 */
export interface BookSourceEffect {
  kind: string;
  /** `ShowSnackbar` 的文案。 */
  message: string;
  /** `ShowSnackbar` 的操作按钮文案；`null` = 无按钮（上游 `String? = null`）。 */
  actionLabel?: string;
  /** `ShowSnackbar` 的跳转地址；`null` = 不跳（上游 `String? = null`）。 */
  url?: string;
  /** `StartCheck` 的目标书源。 */
  ids: string[];
  /** `StartCheck` 的搜索关键词。 */
  keyword: string;
}

export function bookSourceEffectStartCheck(ids: string[], keyword: string): BookSourceEffect {
  return { kind: 'StartCheck', message: '', ids: ids, keyword: keyword };
}

export function bookSourceEffectCancelCheck(): BookSourceEffect {
  return { kind: 'CancelCheck', message: '', ids: [], keyword: '' };
}

export function bookSourceEffectImportFinished(): BookSourceEffect {
  return { kind: 'ImportFinished', message: '', ids: [], keyword: '' };
}

export function bookSourceEffectShowSnackbar(message: string, actionLabel: string | undefined = undefined,
  url: string | undefined = undefined): BookSourceEffect {
  return { kind: 'ShowSnackbar', message: message, actionLabel: actionLabel, url: url, ids: [], keyword: '' };
}
