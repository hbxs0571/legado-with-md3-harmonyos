/**
 * 高亮规则域的状态契约。
 *
 * 逐项对齐上游 `ui/book/read/ReadHighlightRuleContract.kt`（22 行 UiState）与
 * `ReadBookContract.kt:807-833`（22 支 Intent）/ `:1267-1268`（两支 Effect）。
 * 上游注释：该域由 `ReadHighlightRuleDelegate` 独立持有，不再挂在 `ReadBookUiState` 上；
 * sheet 的开合仍由 `ReadBookUiState.sheetStack` 统一持有，所以这里没有「弹层开关」字段。
 *
 * 上游 Intent 是 `ReadBookIntent` 的子类型（阅读页只有一个 onIntent 入口）。本地阅读页
 * 的容器还没拆分，这一域先独立成自己的 Intent 类型，字段与上游一一对应，将来并入
 * `ReadBookIntent` 时只换外层类型。
 */
import { ReaderHighlightRule } from '../../model/ReaderHighlightRule';
import { BaseImportUiState, importStateIdle } from './UiStateBasics';

/**
 * 上游 `ReadHighlightRuleContract.kt:13-22 HighlightRuleConfigUiState`（6 字段）。
 *
 * 字段语义照抄上游：
 * - `rules`：全部规则；
 * - `editingRule`：正在编辑的那条（新建时为空）；
 * - `showNewRule`：新建表单是否展开；
 * - `deleteRule`：待确认删除的那条（非空即弹确认框）；
 * - `importState`：批量导入流程状态；
 * - `presetImport`：当前批量弹层来自「预设规则」而非文件/URL 导入，**只影响标题与默认勾选**。
 */
export interface HighlightRuleConfigUiState {
  rules: ReaderHighlightRule[];
  editingRule: ReaderHighlightRule | undefined;
  showNewRule: boolean;
  deleteRule: ReaderHighlightRule | undefined;
  importState: BaseImportUiState<ReaderHighlightRule>;
  presetImport: boolean;
}

/** 上游 `HighlightRuleConfigUiState()` 的默认值。 */
export function emptyHighlightRuleConfigUiState(): HighlightRuleConfigUiState {
  return {
    rules: [],
    editingRule: undefined,
    showNewRule: false,
    deleteRule: undefined,
    importState: importStateIdle<ReaderHighlightRule>(),
    presetImport: false
  };
}

/**
 * 上游 `ReadBookContract.kt:807-833` 的 22 支高亮规则意图。
 *
 * `ExportHighlightRulesToFile` / `HighlightRuleImportFileSelected` 在上游带 Android `Uri`；
 * 本地文件选择器返回的是沙箱路径字符串，改放 `path` 槽位，语义不变。
 */
export type ReadHighlightRuleIntentKind =
  'AddHighlightRule' | 'EditHighlightRule' | 'ToggleHighlightRule' | 'SaveHighlightRule' |
  'DismissHighlightRuleEdit' | 'RequestDeleteHighlightRule' | 'ConfirmDeleteHighlightRule' |
  'DismissDeleteHighlightRule' | 'MoveHighlightRule' | 'SaveHighlightRuleOrder' |
  'ImportHighlightRuleSource' | 'OpenHighlightRuleImportPicker' |
  'HighlightRuleImportFileSelected' | 'CancelHighlightRuleImport' |
  'ToggleHighlightRuleImportSelection' | 'ToggleHighlightRuleImportAll' |
  'UpdateHighlightRuleImportItem' | 'SaveImportedHighlightRules' |
  'ShowHighlightRulePresets' | 'ExportHighlightRules' | 'ExportHighlightRulesAsUrl' |
  'ExportHighlightRulesToFile';

export interface ReadHighlightRuleIntent {
  kind: ReadHighlightRuleIntentKind;
  /** `EditHighlightRule` / `ToggleHighlightRule` / `SaveHighlightRule` 等要操作的规则。 */
  rule: ReaderHighlightRule | undefined;
  /** `ImportHighlightRuleSource` 的原文 / 导入导出的沙箱路径。 */
  textValue: string;
  /** `ToggleHighlightRule` 的目标启用值 / `ToggleHighlightRuleImportAll` 的全选值。 */
  boolValue: boolean;
  /** `MoveHighlightRule` 的源下标。 */
  fromIndex: number;
  /** `MoveHighlightRule` 的目标下标。 */
  toIndex: number;
  /** `ToggleHighlightRuleImportSelection` / `UpdateHighlightRuleImportItem` 的行下标。 */
  index: number;
}

function readHighlightRuleIntent(kind: ReadHighlightRuleIntentKind): ReadHighlightRuleIntent {
  return {
    kind: kind,
    rule: undefined,
    textValue: '',
    boolValue: false,
    fromIndex: 0,
    toIndex: 0,
    index: 0
  };
}

/** 上游 `AddHighlightRule`：展开新建表单。 */
export function readHighlightRuleIntentAdd(): ReadHighlightRuleIntent {
  return readHighlightRuleIntent('AddHighlightRule');
}

/** 上游 `EditHighlightRule(rule)`：展开编辑表单并载入该条。 */
export function readHighlightRuleIntentEdit(rule: ReaderHighlightRule): ReadHighlightRuleIntent {
  const it = readHighlightRuleIntent('EditHighlightRule');
  it.rule = rule;
  return it;
}

/** 上游 `ToggleHighlightRule(rule, enabled)`：列表开关。 */
export function readHighlightRuleIntentToggle(rule: ReaderHighlightRule,
  enabled: boolean): ReadHighlightRuleIntent {
  const it = readHighlightRuleIntent('ToggleHighlightRule');
  it.rule = rule;
  it.boolValue = enabled;
  return it;
}

/** 上游 `SaveHighlightRule(rule)`：表单保存（同 id 替换，否则追加）。 */
export function readHighlightRuleIntentSave(rule: ReaderHighlightRule): ReadHighlightRuleIntent {
  const it = readHighlightRuleIntent('SaveHighlightRule');
  it.rule = rule;
  return it;
}

/** 上游 `DismissHighlightRuleEdit`：关掉编辑/新建表单。 */
export function readHighlightRuleIntentDismissEdit(): ReadHighlightRuleIntent {
  return readHighlightRuleIntent('DismissHighlightRuleEdit');
}

/** 上游 `RequestDeleteHighlightRule(rule)`：弹删除确认。 */
export function readHighlightRuleIntentRequestDelete(rule: ReaderHighlightRule): ReadHighlightRuleIntent {
  const it = readHighlightRuleIntent('RequestDeleteHighlightRule');
  it.rule = rule;
  return it;
}

/** 上游 `ConfirmDeleteHighlightRule`：确认删除待删那条。 */
export function readHighlightRuleIntentConfirmDelete(): ReadHighlightRuleIntent {
  return readHighlightRuleIntent('ConfirmDeleteHighlightRule');
}

/** 上游 `DismissDeleteHighlightRule`：关掉删除确认。 */
export function readHighlightRuleIntentDismissDelete(): ReadHighlightRuleIntent {
  return readHighlightRuleIntent('DismissDeleteHighlightRule');
}

/** 上游 `MoveHighlightRule(from, to)`：拖动过程中的一次挪动，只改内存。 */
export function readHighlightRuleIntentMove(from: number, to: number): ReadHighlightRuleIntent {
  const it = readHighlightRuleIntent('MoveHighlightRule');
  it.fromIndex = from;
  it.toIndex = to;
  return it;
}

/** 上游 `SaveHighlightRuleOrder`：松手后把顺序落库。 */
export function readHighlightRuleIntentSaveOrder(): ReadHighlightRuleIntent {
  return readHighlightRuleIntent('SaveHighlightRuleOrder');
}

/** 上游 `ImportHighlightRuleSource(text)`：粘贴的 JSON 文本或 URL。 */
export function readHighlightRuleIntentImportSource(text: string): ReadHighlightRuleIntent {
  const it = readHighlightRuleIntent('ImportHighlightRuleSource');
  it.textValue = text;
  return it;
}

/** 上游 `OpenHighlightRuleImportPicker`：拉起系统文件选择器（页面侧处理）。 */
export function readHighlightRuleIntentOpenImportPicker(): ReadHighlightRuleIntent {
  return readHighlightRuleIntent('OpenHighlightRuleImportPicker');
}

/** 上游 `HighlightRuleImportFileSelected(uri)`：选择器回传的沙箱路径。 */
export function readHighlightRuleIntentImportFileSelected(path: string): ReadHighlightRuleIntent {
  const it = readHighlightRuleIntent('HighlightRuleImportFileSelected');
  it.textValue = path;
  return it;
}

/** 上游 `CancelHighlightRuleImport`。 */
export function readHighlightRuleIntentCancelImport(): ReadHighlightRuleIntent {
  return readHighlightRuleIntent('CancelHighlightRuleImport');
}

/** 上游 `ToggleHighlightRuleImportSelection(index)`。 */
export function readHighlightRuleIntentToggleImportSelection(index: number): ReadHighlightRuleIntent {
  const it = readHighlightRuleIntent('ToggleHighlightRuleImportSelection');
  it.index = index;
  return it;
}

/** 上游 `ToggleHighlightRuleImportAll(isSelected)`。 */
export function readHighlightRuleIntentToggleImportAll(isSelected: boolean): ReadHighlightRuleIntent {
  const it = readHighlightRuleIntent('ToggleHighlightRuleImportAll');
  it.boolValue = isSelected;
  return it;
}

/** 上游 `UpdateHighlightRuleImportItem(index, rule)`：批量弹层里逐条改内容。 */
export function readHighlightRuleIntentUpdateImportItem(index: number,
  rule: ReaderHighlightRule): ReadHighlightRuleIntent {
  const it = readHighlightRuleIntent('UpdateHighlightRuleImportItem');
  it.index = index;
  it.rule = rule;
  return it;
}

/** 上游 `SaveImportedHighlightRules`：把勾选的合并进规则集。 */
export function readHighlightRuleIntentSaveImported(): ReadHighlightRuleIntent {
  return readHighlightRuleIntent('SaveImportedHighlightRules');
}

/** 上游 `ShowHighlightRulePresets`：打开内置预设清单。 */
export function readHighlightRuleIntentShowPresets(): ReadHighlightRuleIntent {
  return readHighlightRuleIntent('ShowHighlightRulePresets');
}

/** 上游 `ExportHighlightRules`：拉起保存位置选择器（页面侧处理）。 */
export function readHighlightRuleIntentExport(): ReadHighlightRuleIntent {
  return readHighlightRuleIntent('ExportHighlightRules');
}

/** 上游 `ExportHighlightRulesAsUrl`：上传后把链接复制到剪贴板。 */
export function readHighlightRuleIntentExportAsUrl(): ReadHighlightRuleIntent {
  return readHighlightRuleIntent('ExportHighlightRulesAsUrl');
}

/** 上游 `ExportHighlightRulesToFile(uri)`：选择器回传的保存路径。 */
export function readHighlightRuleIntentExportToFile(path: string): ReadHighlightRuleIntent {
  const it = readHighlightRuleIntent('ExportHighlightRulesToFile');
  it.textValue = path;
  return it;
}

/**
 * 上游 `ReadBookEffect` 里属于本域的两支（`:1267-1268`），加上本地需要的三支：
 * - `ShowToast`：上游走 `Host.showToast`，本地容器用副作用回报；
 * - `OpenExportPicker`：上游在 Activity 侧拉起 `CreateDocument`，本地由页面调选择器；
 * - `CopyToClipboard`：上游 `context.sendToClip(url)`，本地由页面调剪贴板。
 */
export type ReadHighlightRuleEffectKind =
  'ShowToast' | 'OpenImportPicker' | 'OpenExportPicker' | 'CopyToClipboard';

export interface ReadHighlightRuleEffect {
  kind: ReadHighlightRuleEffectKind;
  message: string;
}

export function readHighlightRuleEffectShowToast(message: string): ReadHighlightRuleEffect {
  return { kind: 'ShowToast', message: message };
}

export function readHighlightRuleEffectOpenImportPicker(): ReadHighlightRuleEffect {
  return { kind: 'OpenImportPicker', message: '' };
}

export function readHighlightRuleEffectOpenExportPicker(): ReadHighlightRuleEffect {
  return { kind: 'OpenExportPicker', message: '' };
}

export function readHighlightRuleEffectCopyToClipboard(text: string): ReadHighlightRuleEffect {
  return { kind: 'CopyToClipboard', message: text };
}
