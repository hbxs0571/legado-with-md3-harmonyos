/**
 * TXT 目录规则管理页契约（状态 / Intent / Effect）。
 *
 * 逐项对齐上游 `ui/book/toc/rule/TxtTocRuleContract.kt`（65 行，全文）。
 *
 * 上游这里用了 `ListUiState<T>` / `SelectableItem<Long>` / `InteractionState` /
 * `BaseImportUiState<T>` 四个通用组件接口。本地 `domain/contract/UiStateBasics.ets`
 * 已有前三个的等价物（`InteractionState` / `ImportState` 等），`ListUiState` 与
 * `BaseImportUiState` 的两个泛型基类本地没有 —— 那两处是上游 Compose 组件库的类型，
 * 本地列表状态直接展开成字段，不引入泛型继承（ArkTS 无结构类型，继承泛型接口只会
 * 让调用方多绕一圈）。
 */
import { InteractionState, interactionStateDefault } from './UiStateBasics';
import { TxtTocRule } from '../../model/TxtTocRule';

/**
 * 上游 `:11-18 TxtTocRuleItemUi`（5 字段）：列表里一条规则。
 *
 * `id` 上游来自 `SelectableItem<Long>` 的覆写，本地直接作为字段。
 * `example` 是规则匹配到的示例章节名（空 = 没匹配到）。
 */
export interface TxtTocRuleItemUi {
  id: number;
  name: string;
  isEnabled: boolean;
  rule: TxtTocRule;
  example: string;
}

/**
 * 上游 `:20-28 TxtTocRuleUiState`（4 字段）。
 *
 * 上游 `isSearch` / `isLoading` 是从 `interaction` 派生的只读属性
 * （`interaction.isSearchMode` / `interaction.isUploading`），本地同样派生，
 * 不另存一份布尔 —— 存两份会在某条路径上漏更新。
 */
export interface TxtTocRuleUiState {
  items: TxtTocRuleItemUi[];
  selectedIds: number[];
  searchKey: string;
  interaction: InteractionState;
}

/** 上游 `TxtTocRuleUiState()` 的默认值。 */
export function emptyTxtTocRuleUiState(): TxtTocRuleUiState {
  return {
    items: [],
    selectedIds: [],
    searchKey: '',
    interaction: interactionStateDefault()
  };
}

/** 上游 `ListUiState.isSearch`：`interaction.isSearchMode`。 */
export function txtTocRuleIsSearch(state: TxtTocRuleUiState): boolean {
  return state.interaction.isSearchMode;
}

/** 上游 `ListUiState.isLoading`：`interaction.isUploading`。 */
export function txtTocRuleIsLoading(state: TxtTocRuleUiState): boolean {
  return state.interaction.isUploading;
}

/** 上游 `:30-56 TxtTocRuleIntent` 24 类的判别值。 */
export type TxtTocRuleIntentKind =
  | 'SetSearchMode' | 'UpdateSearchQuery' | 'ClearSelection' | 'SelectAll'
  | 'InvertSelection' | 'SetSelection' | 'ToggleSelection' | 'EnableSelection'
  | 'DisableSelection' | 'DeleteSelection' | 'UploadSelection' | 'ExportSelection'
  | 'MoveItem' | 'SaveSortOrder' | 'SaveRule' | 'DeleteRule' | 'SetRuleEnabled'
  | 'CopyRule' | 'ImportSource' | 'CancelImport' | 'ToggleImportSelection'
  | 'ToggleImportAll' | 'UpdateImportItem' | 'SaveImportedRules' | 'ImportBuiltInRules';

/**
 * 上游 `TxtTocRuleIntent`。
 *
 * 参数承载：
 * - `SetSearchMode(active)` / `ToggleImportAll(isSelected)` / `SetRuleEnabled(enabled)`
 *   → `boolValue`；
 * - `UpdateSearchQuery(query)` / `ImportSource(text)` / `ExportSelection(uri)`
 *   → `textValue`；
 * - `SetSelection(ids)` → `ids`；
 * - `ToggleSelection(id)` → `id`；
 * - `MoveItem(from, to)` → `fromIndex` + `toIndex`；
 * - `SaveRule(rule, isNew)` → `rule` + `boolValue`（`isNew`）；
 * - `DeleteRule(rule)` / `CopyRule(rule)` / `SetRuleEnabled(rule, …)` → `rule`；
 * - `ToggleImportSelection(index)` → `index`；
 * - `UpdateImportItem(index, rule)` → `index` + `rule`。
 */
export interface TxtTocRuleIntent {
  kind: TxtTocRuleIntentKind;
  textValue: string;
  boolValue: boolean;
  ids: number[];
  id: number;
  fromIndex: number;
  toIndex: number;
  index: number;
  rule: TxtTocRule | undefined;
}

function emptyTxtTocRuleIntent(kind: TxtTocRuleIntentKind): TxtTocRuleIntent {
  return {
    kind: kind,
    textValue: '',
    boolValue: false,
    ids: [],
    id: -1,
    fromIndex: -1,
    toIndex: -1,
    index: -1,
    rule: undefined
  };
}

/** 上游 `SetSearchMode(active)`。 */
export function txtTocRuleIntentSetSearchMode(active: boolean): TxtTocRuleIntent {
  const intent = emptyTxtTocRuleIntent('SetSearchMode');
  intent.boolValue = active;
  return intent;
}

/** 上游 `UpdateSearchQuery(query)`。 */
export function txtTocRuleIntentUpdateSearchQuery(query: string): TxtTocRuleIntent {
  const intent = emptyTxtTocRuleIntent('UpdateSearchQuery');
  intent.textValue = query;
  return intent;
}

/** 上游 `ClearSelection`。 */
export function txtTocRuleIntentClearSelection(): TxtTocRuleIntent {
  return emptyTxtTocRuleIntent('ClearSelection');
}

/** 上游 `SelectAll`。 */
export function txtTocRuleIntentSelectAll(): TxtTocRuleIntent {
  return emptyTxtTocRuleIntent('SelectAll');
}

/** 上游 `InvertSelection`。 */
export function txtTocRuleIntentInvertSelection(): TxtTocRuleIntent {
  return emptyTxtTocRuleIntent('InvertSelection');
}

/** 上游 `SetSelection(ids)`。 */
export function txtTocRuleIntentSetSelection(ids: number[]): TxtTocRuleIntent {
  const intent = emptyTxtTocRuleIntent('SetSelection');
  intent.ids = ids;
  return intent;
}

/** 上游 `ToggleSelection(id)`。 */
export function txtTocRuleIntentToggleSelection(id: number): TxtTocRuleIntent {
  const intent = emptyTxtTocRuleIntent('ToggleSelection');
  intent.id = id;
  return intent;
}

/** 上游 `EnableSelection`。 */
export function txtTocRuleIntentEnableSelection(): TxtTocRuleIntent {
  return emptyTxtTocRuleIntent('EnableSelection');
}

/** 上游 `DisableSelection`。 */
export function txtTocRuleIntentDisableSelection(): TxtTocRuleIntent {
  return emptyTxtTocRuleIntent('DisableSelection');
}

/** 上游 `DeleteSelection`。 */
export function txtTocRuleIntentDeleteSelection(): TxtTocRuleIntent {
  return emptyTxtTocRuleIntent('DeleteSelection');
}

/** 上游 `UploadSelection`。 */
export function txtTocRuleIntentUploadSelection(): TxtTocRuleIntent {
  return emptyTxtTocRuleIntent('UploadSelection');
}

/** 上游 `ExportSelection(uri)`；本地传 uri 字符串。 */
export function txtTocRuleIntentExportSelection(uri: string): TxtTocRuleIntent {
  const intent = emptyTxtTocRuleIntent('ExportSelection');
  intent.textValue = uri;
  return intent;
}

/** 上游 `MoveItem(from, to)`。 */
export function txtTocRuleIntentMoveItem(from: number, to: number): TxtTocRuleIntent {
  const intent = emptyTxtTocRuleIntent('MoveItem');
  intent.fromIndex = from;
  intent.toIndex = to;
  return intent;
}

/** 上游 `SaveSortOrder`。 */
export function txtTocRuleIntentSaveSortOrder(): TxtTocRuleIntent {
  return emptyTxtTocRuleIntent('SaveSortOrder');
}

/** 上游 `SaveRule(rule, isNew)`。 */
export function txtTocRuleIntentSaveRule(rule: TxtTocRule, isNew: boolean): TxtTocRuleIntent {
  const intent = emptyTxtTocRuleIntent('SaveRule');
  intent.rule = rule;
  intent.boolValue = isNew;
  return intent;
}

/** 上游 `DeleteRule(rule)`。 */
export function txtTocRuleIntentDeleteRule(rule: TxtTocRule): TxtTocRuleIntent {
  const intent = emptyTxtTocRuleIntent('DeleteRule');
  intent.rule = rule;
  return intent;
}

/** 上游 `SetRuleEnabled(rule, enabled)`。 */
export function txtTocRuleIntentSetRuleEnabled(rule: TxtTocRule,
  enabled: boolean): TxtTocRuleIntent {
  const intent = emptyTxtTocRuleIntent('SetRuleEnabled');
  intent.rule = rule;
  intent.boolValue = enabled;
  return intent;
}

/** 上游 `CopyRule(rule)`。 */
export function txtTocRuleIntentCopyRule(rule: TxtTocRule): TxtTocRuleIntent {
  const intent = emptyTxtTocRuleIntent('CopyRule');
  intent.rule = rule;
  return intent;
}

/** 上游 `ImportSource(text)`。 */
export function txtTocRuleIntentImportSource(text: string): TxtTocRuleIntent {
  const intent = emptyTxtTocRuleIntent('ImportSource');
  intent.textValue = text;
  return intent;
}

/** 上游 `CancelImport`。 */
export function txtTocRuleIntentCancelImport(): TxtTocRuleIntent {
  return emptyTxtTocRuleIntent('CancelImport');
}

/** 上游 `ToggleImportSelection(index)`。 */
export function txtTocRuleIntentToggleImportSelection(index: number): TxtTocRuleIntent {
  const intent = emptyTxtTocRuleIntent('ToggleImportSelection');
  intent.index = index;
  return intent;
}

/** 上游 `ToggleImportAll(isSelected)`。 */
export function txtTocRuleIntentToggleImportAll(isSelected: boolean): TxtTocRuleIntent {
  const intent = emptyTxtTocRuleIntent('ToggleImportAll');
  intent.boolValue = isSelected;
  return intent;
}

/** 上游 `UpdateImportItem(index, rule)`。 */
export function txtTocRuleIntentUpdateImportItem(index: number,
  rule: TxtTocRule): TxtTocRuleIntent {
  const intent = emptyTxtTocRuleIntent('UpdateImportItem');
  intent.index = index;
  intent.rule = rule;
  return intent;
}

/** 上游 `SaveImportedRules`。 */
export function txtTocRuleIntentSaveImportedRules(): TxtTocRuleIntent {
  return emptyTxtTocRuleIntent('SaveImportedRules');
}

/** 上游 `ImportBuiltInRules`。 */
export function txtTocRuleIntentImportBuiltInRules(): TxtTocRuleIntent {
  return emptyTxtTocRuleIntent('ImportBuiltInRules');
}

/**
 * 上游 `:58-60 TxtTocRuleEffect`：只有 `ShowMessage`。
 * `BaseRuleEvent.ShowSnackbar(message, actionLabel, url)`（上传成功带「复制链接」）
 * 本地也并到这一支，`actionLabel`/`url` 非空时页面弹带副按钮的对话框。
 * 与 `DictRuleEffect`/`ReplaceRuleEffect` 同型。
 */
export interface TxtTocRuleEffect {
  kind: string;
  message: string;
  actionLabel: string;
  url: string;
}

/** 上游 `ShowMessage(message)`。 */
export function txtTocRuleEffectShowMessage(message: string, actionLabel: string = '',
  url: string = ''): TxtTocRuleEffect {
  return { kind: 'ShowMessage', message: message, actionLabel: actionLabel, url: url };
}
