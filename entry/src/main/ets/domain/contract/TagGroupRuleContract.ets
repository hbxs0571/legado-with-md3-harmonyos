/**
 * 标签分组规则管理页契约。
 *
 * 上游 `ui/tagGroupRule/TagGroupRuleContract.kt`（64 行）逐条对齐。
 * 本地差异：`ImmutableList`/`ImmutableSet` 用普通数组（`selectedIds` 用 Set<number>），
 * `ListUiState` 的 `isSearch`/`isLoading` 仍写成派生函数而不是另存布尔
 * （存两份会漏更新）；`ExportSelection(uri: android.net.Uri)` 的 Uri 换成
 * 本地 `textValue` 承载的导出路径。
 */
import { TagGroupRule } from '../../model/TagGroupRule';
import { InteractionState, interactionStateDefault } from './UiStateBasics';

/** 上游 `TagGroupRuleContract.kt:14-21 TagGroupRuleItemUi`。 */
export interface TagGroupRuleItemUi {
  id: number;
  displayName: string;
  pattern: string;
  groupName: string;
  rule: TagGroupRule;
}

/** 上游 `TagGroupRuleContract.kt:23-32 TagGroupRuleUiState`。 */
export interface TagGroupRuleUiState {
  items: TagGroupRuleItemUi[];
  selectedIds: Set<number>;
  searchKey: string;
  interaction: InteractionState;
}

export function emptyTagGroupRuleUiState(): TagGroupRuleUiState {
  return {
    items: [],
    selectedIds: new Set<number>(),
    searchKey: '',
    interaction: interactionStateDefault()
  };
}

/** 上游 `isSearch get() = interaction.isSearchMode`。 */
export function tagGroupRuleUiIsSearch(state: TagGroupRuleUiState): boolean {
  return state.interaction.isSearchMode;
}

/** 上游 `isLoading get() = interaction.isUploading`。 */
export function tagGroupRuleUiIsLoading(state: TagGroupRuleUiState): boolean {
  return state.interaction.isUploading;
}

/** 上游 `TagGroupRuleIntent`（22 支）。 */
export type TagGroupRuleIntentKind =
  'SetSearchMode' | 'UpdateSearchQuery' | 'ClearSelection' | 'SelectAll' | 'InvertSelection' |
  'SetSelection' | 'ToggleSelection' | 'DeleteSelection' | 'UploadSelection' | 'ExportSelection' |
  'MoveItem' | 'SaveSortOrder' | 'SaveRule' | 'DeleteRule' | 'CopyRule' |
  'ImportSource' | 'CancelImport' | 'ToggleImportSelection' | 'ToggleImportAll' |
  'UpdateImportItem' | 'SaveImportedRules' | 'SyncGroups';

export interface TagGroupRuleIntent {
  kind: TagGroupRuleIntentKind;
  textValue: string;
  boolValue: boolean;
  /** 单个 id、移动的 from/to、导入项下标用这个槽位。 */
  numberValue: number;
  /** `MoveItem` 的 to 用这个槽位；其余为 0。 */
  secondNumberValue: number;
  ids: number[];
  rule: TagGroupRule | undefined;
}

function tagGroupRuleIntent(kind: TagGroupRuleIntentKind): TagGroupRuleIntent {
  return {
    kind: kind,
    textValue: '',
    boolValue: false,
    numberValue: 0,
    secondNumberValue: 0,
    ids: [],
    rule: undefined
  };
}

export function tagGroupRuleIntentSetSearchMode(active: boolean): TagGroupRuleIntent {
  const it = tagGroupRuleIntent('SetSearchMode');
  it.boolValue = active;
  return it;
}

export function tagGroupRuleIntentUpdateSearchQuery(query: string): TagGroupRuleIntent {
  const it = tagGroupRuleIntent('UpdateSearchQuery');
  it.textValue = query;
  return it;
}

export function tagGroupRuleIntentClearSelection(): TagGroupRuleIntent {
  return tagGroupRuleIntent('ClearSelection');
}

export function tagGroupRuleIntentSelectAll(): TagGroupRuleIntent {
  return tagGroupRuleIntent('SelectAll');
}

export function tagGroupRuleIntentInvertSelection(): TagGroupRuleIntent {
  return tagGroupRuleIntent('InvertSelection');
}

export function tagGroupRuleIntentSetSelection(ids: number[]): TagGroupRuleIntent {
  const it = tagGroupRuleIntent('SetSelection');
  it.ids = ids;
  return it;
}

export function tagGroupRuleIntentToggleSelection(id: number): TagGroupRuleIntent {
  const it = tagGroupRuleIntent('ToggleSelection');
  it.numberValue = id;
  return it;
}

export function tagGroupRuleIntentDeleteSelection(): TagGroupRuleIntent {
  return tagGroupRuleIntent('DeleteSelection');
}

export function tagGroupRuleIntentUploadSelection(): TagGroupRuleIntent {
  return tagGroupRuleIntent('UploadSelection');
}

/** 上游参数是 `android.net.Uri`；本地用导出路径字符串承载。 */
export function tagGroupRuleIntentExportSelection(uri: string): TagGroupRuleIntent {
  const it = tagGroupRuleIntent('ExportSelection');
  it.textValue = uri;
  return it;
}

export function tagGroupRuleIntentMoveItem(from: number, to: number): TagGroupRuleIntent {
  const it = tagGroupRuleIntent('MoveItem');
  it.numberValue = from;
  it.secondNumberValue = to;
  return it;
}

export function tagGroupRuleIntentSaveSortOrder(): TagGroupRuleIntent {
  return tagGroupRuleIntent('SaveSortOrder');
}

export function tagGroupRuleIntentSaveRule(rule: TagGroupRule, isNew: boolean): TagGroupRuleIntent {
  const it = tagGroupRuleIntent('SaveRule');
  it.rule = rule;
  it.boolValue = isNew;
  return it;
}

export function tagGroupRuleIntentDeleteRule(rule: TagGroupRule): TagGroupRuleIntent {
  const it = tagGroupRuleIntent('DeleteRule');
  it.rule = rule;
  return it;
}

export function tagGroupRuleIntentCopyRule(rule: TagGroupRule): TagGroupRuleIntent {
  const it = tagGroupRuleIntent('CopyRule');
  it.rule = rule;
  return it;
}

export function tagGroupRuleIntentImportSource(text: string): TagGroupRuleIntent {
  const it = tagGroupRuleIntent('ImportSource');
  it.textValue = text;
  return it;
}

export function tagGroupRuleIntentCancelImport(): TagGroupRuleIntent {
  return tagGroupRuleIntent('CancelImport');
}

export function tagGroupRuleIntentToggleImportSelection(index: number): TagGroupRuleIntent {
  const it = tagGroupRuleIntent('ToggleImportSelection');
  it.numberValue = index;
  return it;
}

export function tagGroupRuleIntentToggleImportAll(isSelected: boolean): TagGroupRuleIntent {
  const it = tagGroupRuleIntent('ToggleImportAll');
  it.boolValue = isSelected;
  return it;
}

export function tagGroupRuleIntentUpdateImportItem(index: number, rule: TagGroupRule): TagGroupRuleIntent {
  const it = tagGroupRuleIntent('UpdateImportItem');
  it.numberValue = index;
  it.rule = rule;
  return it;
}

export function tagGroupRuleIntentSaveImportedRules(): TagGroupRuleIntent {
  return tagGroupRuleIntent('SaveImportedRules');
}

export function tagGroupRuleIntentSyncGroups(): TagGroupRuleIntent {
  return tagGroupRuleIntent('SyncGroups');
}

/**
 * 上游 `sealed interface TagGroupRuleEffect` 为空（没有一次性副作用）。
 *
 * 本地需要三条提示：`syncGroups` 的「同步完成」（上游 `context.toastOnUi`）、
 * `pasteRule` 的两条失败提示（上游同样直接 toast）、导入成功的条数。
 * 上游把它们写在 ViewModel 里直接 toast，本地没有全局 Context，统一走这条通道，
 * 形状与 `ReplaceRuleEffect` 一致（`message` + 可选的复制动作）。
 */
export interface TagGroupRuleEffect {
  kind: string;
  message: string;
  /** 右侧动作文案（如「复制链接」）；空串表示纯提示。 */
  actionLabel: string;
  /** 动作要复制的链接；空串表示没有。 */
  url: string;
}

export function tagGroupRuleEffectShowMessage(message: string, actionLabel: string = '',
  url: string = ''): TagGroupRuleEffect {
  return { kind: 'ShowMessage', message: message, actionLabel: actionLabel, url: url };
}

/** 上游 `TagGroupRuleContract.kt:61-64 TagGroupRuleRenderState`。 */
export interface TagGroupRuleImportItemUi {
  /** 导入项下标，对应 `ToggleImportSelection` / `UpdateImportItem` 的 index。 */
  index: number;
  selected: boolean;
  rule: TagGroupRule;
}

export interface TagGroupRuleRenderState {
  uiState: TagGroupRuleUiState;
  importItems: TagGroupRuleImportItemUi[];
  importSelectedCount: number;
  importError: string | undefined;
}

export function emptyTagGroupRuleRenderState(): TagGroupRuleRenderState {
  return {
    uiState: emptyTagGroupRuleUiState(),
    importItems: [],
    importSelectedCount: 0,
    importError: undefined
  };
}
