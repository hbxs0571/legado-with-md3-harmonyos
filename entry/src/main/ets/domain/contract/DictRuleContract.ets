/**
 * 词典规则列表页契约（状态 / Intent / Effect / 渲染态）。
 *
 * 逐项对齐上游 `ui/dict/rule/DictRuleContract.kt`（73 行，全文）。
 *
 * 两处平台适配：
 * 1. 上游 `DictRuleItemUi : SelectableItem<String>` / `DictRuleUiState : ListUiState<DictRuleItemUi>`
 *    用继承表达，本地用 `domain/contract/UiStateBasics.ets` 的同名接口 + `extends` 表达，
 *    `isSearch` / `isLoading` 两个派生属性写成 `dictRuleUiIsSearch()` / `dictRuleUiIsLoading()` 函数
 *    （接口不能有 getter，存字段会与 `interaction` 两份真相）。
 * 2. 上游 `ExportSelection(uri: Uri)` 的 `Uri` 是 Android 平台类型，本地换成 `string`（picker 返回的 URI 串）。
 */
import { BaseImportUiState, InteractionState, ListUiState, SelectableItem } from './UiStateBasics';
import { interactionStateDefault } from './UiStateBasics';
import { DictRule } from '../../model/DictRule';

/**
 * 上游 `:15-22 DictRuleItemUi`（5 字段 + 继承来的 `id`）。
 *
 * `rule` 是整条实体原样带上 —— 编辑、删除、启用都直接用它，不必再按 id 反查。
 */
export interface DictRuleItemUi extends SelectableItem<string> {
  urlRule: string;
  showRule: string;
  isEnabled: boolean;
  rule: DictRule;
}

/**
 * 上游 `:24-33 DictRuleUiState`（4 字段 + 继承来的 `items`/`selectedIds`/`searchKey`）。
 */
export interface DictRuleUiState extends ListUiState<DictRuleItemUi> {
}

/** 上游 `DictRuleUiState()` 的默认值：空列表、无选中、无搜索、三态全关。 */
export function emptyDictRuleUiState(): DictRuleUiState {
  return {
    items: [],
    selectedIds: [],
    searchKey: '',
    interaction: interactionStateDefault()
  };
}

/** 上游 `ListUiState.isSearch` 派生属性（取 `interaction.isSearchMode`）。 */
export function dictRuleUiIsSearch(state: DictRuleUiState): boolean {
  return state.interaction.isSearchMode;
}

/** 上游 `ListUiState.isLoading` 派生属性（注意上游取的是 `interaction.isUploading`）。 */
export function dictRuleUiIsLoading(state: DictRuleUiState): boolean {
  return state.interaction.isUploading;
}

/** 上游 `:35-64 DictRuleIntent` 24 类的判别值。 */
export type DictRuleIntentKind =
  | 'SetSearchMode' | 'UpdateSearchQuery' | 'ClearSelection' | 'SelectAll' | 'InvertSelection'
  | 'SetSelection' | 'ToggleSelection' | 'EnableSelection' | 'DisableSelection'
  | 'DeleteSelection' | 'UploadSelection' | 'ExportSelection' | 'MoveItem' | 'SaveSortOrder'
  | 'SaveRule' | 'DeleteRule' | 'SetRuleEnabled' | 'CopyRule' | 'ImportSource' | 'CancelImport'
  | 'ToggleImportSelection' | 'ToggleImportAll' | 'UpdateImportItem' | 'SaveImportedRules';

/**
 * 上游 `DictRuleIntent`。
 *
 * 参数承载：
 * - `SetSearchMode(active)` / `SetRuleEnabled(rule, enabled)` / `ToggleImportAll(isSelected)`
 *   → `boolValue`；
 * - `UpdateSearchQuery(query)` / `ExportSelection(uri)` / `ImportSource(text)` → `textValue`；
 * - `ToggleSelection(id)` → `textValue`；`SetSelection(ids)` → `ids`；
 * - `MoveItem(from, to)` → `numberValue` + `secondNumber`；
 * - `ToggleImportSelection(index)` / `UpdateImportItem(index, rule)` → `numberValue` + `rule`；
 * - `SaveRule(rule, isNew, originalName?)` → `rule` + `boolValue` + `textValue`；
 * - `DeleteRule(rule)` / `SetRuleEnabled(rule, enabled)` / `CopyRule(rule)` → `rule`。
 */
export interface DictRuleIntent {
  kind: DictRuleIntentKind;
  textValue: string;
  numberValue: number;
  secondNumber: number;
  boolValue: boolean;
  ids: string[];
  rule: DictRule | undefined;
}

/** 构造只带 `kind` 的意图（无参分支）。 */
function dictRuleIntent(kind: DictRuleIntentKind): DictRuleIntent {
  return {
    kind: kind, textValue: '', numberValue: 0, secondNumber: 0,
    boolValue: false, ids: [], rule: undefined
  };
}

/** 构造带布尔参数的意图。 */
function dictRuleIntentBool(kind: DictRuleIntentKind, value: boolean): DictRuleIntent {
  const intent = dictRuleIntent(kind);
  intent.boolValue = value;
  return intent;
}

/** 构造带单个字符串参数的意图。 */
function dictRuleIntentText(kind: DictRuleIntentKind, value: string): DictRuleIntent {
  const intent = dictRuleIntent(kind);
  intent.textValue = value;
  return intent;
}

/** 上游 `SetSearchMode(active)`。 */
export function dictRuleIntentSetSearchMode(active: boolean): DictRuleIntent {
  return dictRuleIntentBool('SetSearchMode', active);
}

/** 上游 `UpdateSearchQuery(query)`。 */
export function dictRuleIntentUpdateSearchQuery(query: string): DictRuleIntent {
  return dictRuleIntentText('UpdateSearchQuery', query);
}

/** 上游 `ClearSelection`。 */
export function dictRuleIntentClearSelection(): DictRuleIntent {
  return dictRuleIntent('ClearSelection');
}

/** 上游 `SelectAll`。 */
export function dictRuleIntentSelectAll(): DictRuleIntent {
  return dictRuleIntent('SelectAll');
}

/** 上游 `InvertSelection`。 */
export function dictRuleIntentInvertSelection(): DictRuleIntent {
  return dictRuleIntent('InvertSelection');
}

/** 上游 `SetSelection(ids)`：整体替换选中集。 */
export function dictRuleIntentSetSelection(ids: string[]): DictRuleIntent {
  const intent = dictRuleIntent('SetSelection');
  intent.ids = ids;
  return intent;
}

/** 上游 `ToggleSelection(id)`。 */
export function dictRuleIntentToggleSelection(id: string): DictRuleIntent {
  return dictRuleIntentText('ToggleSelection', id);
}

/** 上游 `EnableSelection`。 */
export function dictRuleIntentEnableSelection(): DictRuleIntent {
  return dictRuleIntent('EnableSelection');
}

/** 上游 `DisableSelection`。 */
export function dictRuleIntentDisableSelection(): DictRuleIntent {
  return dictRuleIntent('DisableSelection');
}

/** 上游 `DeleteSelection`。 */
export function dictRuleIntentDeleteSelection(): DictRuleIntent {
  return dictRuleIntent('DeleteSelection');
}

/** 上游 `UploadSelection`。 */
export function dictRuleIntentUploadSelection(): DictRuleIntent {
  return dictRuleIntent('UploadSelection');
}

/** 上游 `ExportSelection(uri)`：本地 `Uri` 换成字符串。 */
export function dictRuleIntentExportSelection(uri: string): DictRuleIntent {
  return dictRuleIntentText('ExportSelection', uri);
}

/** 上游 `MoveItem(from, to)`。 */
export function dictRuleIntentMoveItem(from: number, to: number): DictRuleIntent {
  const intent = dictRuleIntent('MoveItem');
  intent.numberValue = from;
  intent.secondNumber = to;
  return intent;
}

/** 上游 `SaveSortOrder`。 */
export function dictRuleIntentSaveSortOrder(): DictRuleIntent {
  return dictRuleIntent('SaveSortOrder');
}

/**
 * 上游 `SaveRule(rule, isNew, originalName)`。
 *
 * `originalName` 只在「改名」时非空 —— 主键是 `name`，改名等于换主键，得先按旧名删。
 */
export function dictRuleIntentSaveRule(rule: DictRule, isNew: boolean,
  originalName: string | undefined = undefined): DictRuleIntent {
  const intent = dictRuleIntent('SaveRule');
  intent.rule = rule;
  intent.boolValue = isNew;
  intent.textValue = originalName === undefined ? '' : originalName;
  return intent;
}

/** 上游 `DeleteRule(rule)`。 */
export function dictRuleIntentDeleteRule(rule: DictRule): DictRuleIntent {
  const intent = dictRuleIntent('DeleteRule');
  intent.rule = rule;
  return intent;
}

/** 上游 `SetRuleEnabled(rule, enabled)`。 */
export function dictRuleIntentSetRuleEnabled(rule: DictRule, enabled: boolean): DictRuleIntent {
  const intent = dictRuleIntentBool('SetRuleEnabled', enabled);
  intent.rule = rule;
  return intent;
}

/** 上游 `CopyRule(rule)`。 */
export function dictRuleIntentCopyRule(rule: DictRule): DictRuleIntent {
  const intent = dictRuleIntent('CopyRule');
  intent.rule = rule;
  return intent;
}

/** 上游 `ImportSource(text)`：从剪贴板/文件读来的整段 JSON。 */
export function dictRuleIntentImportSource(text: string): DictRuleIntent {
  return dictRuleIntentText('ImportSource', text);
}

/** 上游 `CancelImport`。 */
export function dictRuleIntentCancelImport(): DictRuleIntent {
  return dictRuleIntent('CancelImport');
}

/** 上游 `ToggleImportSelection(index)`。 */
export function dictRuleIntentToggleImportSelection(index: number): DictRuleIntent {
  const intent = dictRuleIntent('ToggleImportSelection');
  intent.numberValue = index;
  return intent;
}

/** 上游 `ToggleImportAll(isSelected)`。 */
export function dictRuleIntentToggleImportAll(isSelected: boolean): DictRuleIntent {
  return dictRuleIntentBool('ToggleImportAll', isSelected);
}

/** 上游 `UpdateImportItem(index, rule)`。 */
export function dictRuleIntentUpdateImportItem(index: number, rule: DictRule): DictRuleIntent {
  const intent = dictRuleIntent('UpdateImportItem');
  intent.numberValue = index;
  intent.rule = rule;
  return intent;
}

/** 上游 `SaveImportedRules`。 */
export function dictRuleIntentSaveImportedRules(): DictRuleIntent {
  return dictRuleIntent('SaveImportedRules');
}

/**
 * 上游 `:66-68 DictRuleEffect` 只有 `ShowMessage`，但页面同时消费 `events`
 * （`DictRuleScreen.kt:114-136` 的 `BaseRuleEvent.ShowSnackbar`），上传成功那一条带
 * `actionLabel = "复制链接"` 与 `url`（`BaseRuleViewModel.kt:208-220`）。
 *
 * 本地没有 snackbar，两条通道合成一条 effect 通道，所以这里补上两个字段承载 Snackbar 那部分；
 * 其余消息这两个字段留空。与批9-E 的 `HighlightTagRuleEffect` 同型。
 */
export interface DictRuleEffect {
  kind: string;
  message: string;
  /** 右侧动作文案（上传成功时为「复制链接」）。 */
  actionLabel: string;
  /** 动作要复制的链接。 */
  url: string;
}

/** 上游 `ShowMessage(message)`；带 `actionLabel` + `url` 时等价于带动作的 Snackbar。 */
export function dictRuleEffectShowMessage(message: string, actionLabel: string = '',
  url: string = ''): DictRuleEffect {
  return { kind: 'ShowMessage', message: message, actionLabel: actionLabel, url: url };
}

/**
 * 上游 `:70-73 DictRuleRenderState`：界面渲染时把主状态与导入态并在一起传。
 *
 * 上游这么拆是因为导入态由另一个 ViewModel 管；本地同样保留两层，
 * 不合并成一个大状态 —— 导入态的 `version` 语义（每次成功导入自增）与列表状态无关。
 */
export interface DictRuleRenderState {
  uiState: DictRuleUiState;
  importState: BaseImportUiState<DictRule>;
}
