/**
 * 高亮标签规则管理页契约。
 *
 * 上游 `ui/highlightTagRule/HighlightTagRuleContract.kt`（68 行）逐条对齐。
 * 与 `TagGroupRuleContract` 同构（上游两者也几乎逐行相同），差异只有
 * 条目多一个 `isEnabled`、Intent 多 `EnableSelection` / `DisableSelection` /
 * `SetRuleEnabled` 三支，以及 Effect 非空（多 `ShowMessage`）。
 */
import { HighlightTagRule } from '../../model/HighlightTagRule';
import { InteractionState, interactionStateDefault } from './UiStateBasics';

/** 上游 `HighlightTagRuleContract.kt:14-21 HighlightTagRuleItemUi`。 */
export interface HighlightTagRuleItemUi {
  id: number;
  displayName: string;
  pattern: string;
  isEnabled: boolean;
  rule: HighlightTagRule;
}

/** 上游 `HighlightTagRuleContract.kt:23-32 HighlightTagRuleUiState`。 */
export interface HighlightTagRuleUiState {
  items: HighlightTagRuleItemUi[];
  selectedIds: Set<number>;
  searchKey: string;
  interaction: InteractionState;
}

export function emptyHighlightTagRuleUiState(): HighlightTagRuleUiState {
  return {
    items: [],
    selectedIds: new Set<number>(),
    searchKey: '',
    interaction: interactionStateDefault()
  };
}

/** 上游 `isSearch get() = interaction.isSearchMode`。 */
export function highlightTagRuleUiIsSearch(state: HighlightTagRuleUiState): boolean {
  return state.interaction.isSearchMode;
}

/** 上游 `isLoading get() = interaction.isUploading`。 */
export function highlightTagRuleUiIsLoading(state: HighlightTagRuleUiState): boolean {
  return state.interaction.isUploading;
}

/** 上游 `HighlightTagRuleIntent`（24 支）。 */
export type HighlightTagRuleIntentKind =
  'SetSearchMode' | 'UpdateSearchQuery' | 'ClearSelection' | 'SelectAll' | 'InvertSelection' |
  'SetSelection' | 'ToggleSelection' | 'EnableSelection' | 'DisableSelection' |
  'DeleteSelection' | 'UploadSelection' | 'ExportSelection' |
  'MoveItem' | 'SaveSortOrder' | 'SaveRule' | 'DeleteRule' | 'SetRuleEnabled' | 'CopyRule' |
  'ImportSource' | 'CancelImport' | 'ToggleImportSelection' | 'ToggleImportAll' |
  'UpdateImportItem' | 'SaveImportedRules';

export interface HighlightTagRuleIntent {
  kind: HighlightTagRuleIntentKind;
  textValue: string;
  boolValue: boolean;
  numberValue: number;
  secondNumberValue: number;
  ids: number[];
  rule: HighlightTagRule | undefined;
}

function highlightTagRuleIntent(kind: HighlightTagRuleIntentKind): HighlightTagRuleIntent {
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

export function highlightTagRuleIntentSetSearchMode(active: boolean): HighlightTagRuleIntent {
  const it = highlightTagRuleIntent('SetSearchMode');
  it.boolValue = active;
  return it;
}

export function highlightTagRuleIntentUpdateSearchQuery(query: string): HighlightTagRuleIntent {
  const it = highlightTagRuleIntent('UpdateSearchQuery');
  it.textValue = query;
  return it;
}

export function highlightTagRuleIntentClearSelection(): HighlightTagRuleIntent {
  return highlightTagRuleIntent('ClearSelection');
}

export function highlightTagRuleIntentSelectAll(): HighlightTagRuleIntent {
  return highlightTagRuleIntent('SelectAll');
}

export function highlightTagRuleIntentInvertSelection(): HighlightTagRuleIntent {
  return highlightTagRuleIntent('InvertSelection');
}

export function highlightTagRuleIntentSetSelection(ids: number[]): HighlightTagRuleIntent {
  const it = highlightTagRuleIntent('SetSelection');
  it.ids = ids;
  return it;
}

export function highlightTagRuleIntentToggleSelection(id: number): HighlightTagRuleIntent {
  const it = highlightTagRuleIntent('ToggleSelection');
  it.numberValue = id;
  return it;
}

export function highlightTagRuleIntentEnableSelection(): HighlightTagRuleIntent {
  return highlightTagRuleIntent('EnableSelection');
}

export function highlightTagRuleIntentDisableSelection(): HighlightTagRuleIntent {
  return highlightTagRuleIntent('DisableSelection');
}

export function highlightTagRuleIntentDeleteSelection(): HighlightTagRuleIntent {
  return highlightTagRuleIntent('DeleteSelection');
}

export function highlightTagRuleIntentUploadSelection(): HighlightTagRuleIntent {
  return highlightTagRuleIntent('UploadSelection');
}

/** 上游参数是 `android.net.Uri`；本地用导出路径字符串承载。 */
export function highlightTagRuleIntentExportSelection(uri: string): HighlightTagRuleIntent {
  const it = highlightTagRuleIntent('ExportSelection');
  it.textValue = uri;
  return it;
}

export function highlightTagRuleIntentMoveItem(from: number, to: number): HighlightTagRuleIntent {
  const it = highlightTagRuleIntent('MoveItem');
  it.numberValue = from;
  it.secondNumberValue = to;
  return it;
}

export function highlightTagRuleIntentSaveSortOrder(): HighlightTagRuleIntent {
  return highlightTagRuleIntent('SaveSortOrder');
}

export function highlightTagRuleIntentSaveRule(rule: HighlightTagRule, isNew: boolean): HighlightTagRuleIntent {
  const it = highlightTagRuleIntent('SaveRule');
  it.rule = rule;
  it.boolValue = isNew;
  return it;
}

export function highlightTagRuleIntentDeleteRule(rule: HighlightTagRule): HighlightTagRuleIntent {
  const it = highlightTagRuleIntent('DeleteRule');
  it.rule = rule;
  return it;
}

export function highlightTagRuleIntentSetRuleEnabled(
  rule: HighlightTagRule, enabled: boolean): HighlightTagRuleIntent {
  const it = highlightTagRuleIntent('SetRuleEnabled');
  it.rule = rule;
  it.boolValue = enabled;
  return it;
}

export function highlightTagRuleIntentCopyRule(rule: HighlightTagRule): HighlightTagRuleIntent {
  const it = highlightTagRuleIntent('CopyRule');
  it.rule = rule;
  return it;
}

export function highlightTagRuleIntentImportSource(text: string): HighlightTagRuleIntent {
  const it = highlightTagRuleIntent('ImportSource');
  it.textValue = text;
  return it;
}

export function highlightTagRuleIntentCancelImport(): HighlightTagRuleIntent {
  return highlightTagRuleIntent('CancelImport');
}

export function highlightTagRuleIntentToggleImportSelection(index: number): HighlightTagRuleIntent {
  const it = highlightTagRuleIntent('ToggleImportSelection');
  it.numberValue = index;
  return it;
}

export function highlightTagRuleIntentToggleImportAll(isSelected: boolean): HighlightTagRuleIntent {
  const it = highlightTagRuleIntent('ToggleImportAll');
  it.boolValue = isSelected;
  return it;
}

export function highlightTagRuleIntentUpdateImportItem(
  index: number, rule: HighlightTagRule): HighlightTagRuleIntent {
  const it = highlightTagRuleIntent('UpdateImportItem');
  it.numberValue = index;
  it.rule = rule;
  return it;
}

export function highlightTagRuleIntentSaveImportedRules(): HighlightTagRuleIntent {
  return highlightTagRuleIntent('SaveImportedRules');
}

/**
 * 上游 `HighlightTagRuleEffect`（1 支）。
 *
 * `actionLabel` / `url` 对齐上游 `BaseRuleEvent.ShowSnackbar(message, actionLabel, url)`：
 * 上传规则成功后 `actionLabel = "复制链接"`、`url` 是直链（`BaseRuleViewModel.kt:214-220`），
 * 页面据此把提示改成带「复制链接」的对话框。其余消息这两个字段留空。
 */
export interface HighlightTagRuleEffect {
  kind: string;
  message: string;
  /** 右侧动作文案（上传成功时为「复制链接」）。 */
  actionLabel: string;
  /** 动作要复制的链接。 */
  url: string;
}

export function highlightTagRuleEffectShowMessage(message: string, actionLabel: string = '',
  url: string = ''): HighlightTagRuleEffect {
  return { kind: 'ShowMessage', message: message, actionLabel: actionLabel, url: url };
}

/** 上游 `HighlightTagRuleContract.kt:65-68 HighlightTagRuleRenderState`。 */
export interface HighlightTagRuleImportItemUi {
  index: number;
  selected: boolean;
  rule: HighlightTagRule;
}

export interface HighlightTagRuleRenderState {
  uiState: HighlightTagRuleUiState;
  importItems: HighlightTagRuleImportItemUi[];
  importSelectedCount: number;
  importError: string | undefined;
}

export function emptyHighlightTagRuleRenderState(): HighlightTagRuleRenderState {
  return {
    uiState: emptyHighlightTagRuleUiState(),
    importItems: [],
    importSelectedCount: 0,
    importError: undefined
  };
}
