/**
 * 替换规则编辑页契约（状态 / Intent / Effect）。
 *
 * 逐项对齐上游 `ui/replace/edit/ReplaceEditContract.kt`（48 行，全文）。
 */
/**
 * 上游 `:23 ActiveField`：当前哪个输入框有焦点。
 *
 * 用途是「插入文本到光标处」要知道插哪个框；`None` 表示没有框聚焦，此时插入无效。
 */
export enum ActiveField {
  Name = 0,
  None = 1,
  Pattern = 2,
  Replacement = 3,
  Scope = 4,
  Exclude = 5
}

/**
 * 上游 `:5-21 ReplaceEditUiState`（14 字段）。
 *
 * 默认值逐项照抄：`group` 默认「默认」、`timeout` 默认字符串 `'3000'`（上游就是字符串，
 * 因为要原样显示用户输入，允许中途是非法值）。
 */
export interface ReplaceEditUiState {
  id: number;
  name: string;
  group: string;
  pattern: string;
  replacement: string;
  isRegex: boolean;
  scope: string;
  scopeTitle: boolean;
  scopeContent: boolean;
  excludeScope: string;
  timeout: string;
  allGroups: string[];
  showGroupDialog: boolean;
  activeField: ActiveField;
}

/** 上游 `ReplaceEditUiState()` 的默认值。 */
export function emptyReplaceEditUiState(): ReplaceEditUiState {
  return {
    id: 0,
    name: '',
    group: '默认',
    pattern: '',
    replacement: '',
    isRegex: false,
    scope: '',
    scopeTitle: false,
    scopeContent: false,
    excludeScope: '',
    timeout: '3000',
    allGroups: [],
    showGroupDialog: false,
    activeField: ActiveField.None
  };
}

/** 上游 `:25-43 ReplaceEditIntent` 17 类的判别值。 */
export type ReplaceEditIntentKind =
  | 'OnNameChange' | 'OnPatternChange' | 'OnReplacementChange' | 'OnScopeChange'
  | 'OnExcludeScopeChange' | 'OnGroupChange' | 'OnRegexChange' | 'OnScopeTitleChange'
  | 'OnScopeContentChange' | 'OnTimeoutChange' | 'SetActiveField' | 'InsertTextAtCursor'
  | 'ToggleGroupDialog' | 'DeleteGroups' | 'CopyRule' | 'PasteRule' | 'Save';

/** 上游 `ReplaceEditIntent`。 */
export interface ReplaceEditIntent {
  kind: ReplaceEditIntentKind;
  textValue: string;
  boolValue: boolean;
  field: ActiveField;
  groups: string[];
}

/** 上游 `OnNameChange(value)`。 */
export function replaceEditIntentOnNameChange(value: string): ReplaceEditIntent {
  return { kind: 'OnNameChange', textValue: value, boolValue: false, field: ActiveField.None, groups: [] };
}

/** 上游 `OnPatternChange(value)`。 */
export function replaceEditIntentOnPatternChange(value: string): ReplaceEditIntent {
  return { kind: 'OnPatternChange', textValue: value, boolValue: false, field: ActiveField.None, groups: [] };
}

/** 上游 `OnReplacementChange(value)`。 */
export function replaceEditIntentOnReplacementChange(value: string): ReplaceEditIntent {
  return { kind: 'OnReplacementChange', textValue: value, boolValue: false, field: ActiveField.None, groups: [] };
}

/** 上游 `OnScopeChange(value)`。 */
export function replaceEditIntentOnScopeChange(value: string): ReplaceEditIntent {
  return { kind: 'OnScopeChange', textValue: value, boolValue: false, field: ActiveField.None, groups: [] };
}

/** 上游 `OnExcludeScopeChange(value)`。 */
export function replaceEditIntentOnExcludeScopeChange(value: string): ReplaceEditIntent {
  return { kind: 'OnExcludeScopeChange', textValue: value, boolValue: false, field: ActiveField.None, groups: [] };
}

/** 上游 `OnGroupChange(value)`。 */
export function replaceEditIntentOnGroupChange(value: string): ReplaceEditIntent {
  return { kind: 'OnGroupChange', textValue: value, boolValue: false, field: ActiveField.None, groups: [] };
}

/** 上游 `OnRegexChange(value)`。 */
export function replaceEditIntentOnRegexChange(value: boolean): ReplaceEditIntent {
  return { kind: 'OnRegexChange', textValue: '', boolValue: value, field: ActiveField.None, groups: [] };
}

/** 上游 `OnScopeTitleChange(value)`。 */
export function replaceEditIntentOnScopeTitleChange(value: boolean): ReplaceEditIntent {
  return { kind: 'OnScopeTitleChange', textValue: '', boolValue: value, field: ActiveField.None, groups: [] };
}

/** 上游 `OnScopeContentChange(value)`。 */
export function replaceEditIntentOnScopeContentChange(value: boolean): ReplaceEditIntent {
  return { kind: 'OnScopeContentChange', textValue: '', boolValue: value, field: ActiveField.None, groups: [] };
}

/** 上游 `OnTimeoutChange(value)`。 */
export function replaceEditIntentOnTimeoutChange(value: string): ReplaceEditIntent {
  return { kind: 'OnTimeoutChange', textValue: value, boolValue: false, field: ActiveField.None, groups: [] };
}

/** 上游 `SetActiveField(field)`。 */
export function replaceEditIntentSetActiveField(field: ActiveField): ReplaceEditIntent {
  return { kind: 'SetActiveField', textValue: '', boolValue: false, field: field, groups: [] };
}

/** 上游 `InsertTextAtCursor(text)`。 */
export function replaceEditIntentInsertTextAtCursor(text: string): ReplaceEditIntent {
  return { kind: 'InsertTextAtCursor', textValue: text, boolValue: false, field: ActiveField.None, groups: [] };
}

/** 上游 `ToggleGroupDialog(show)`。 */
export function replaceEditIntentToggleGroupDialog(show: boolean): ReplaceEditIntent {
  return { kind: 'ToggleGroupDialog', textValue: '', boolValue: show, field: ActiveField.None, groups: [] };
}

/** 上游 `DeleteGroups(groups)`。 */
export function replaceEditIntentDeleteGroups(groups: string[]): ReplaceEditIntent {
  return { kind: 'DeleteGroups', textValue: '', boolValue: false, field: ActiveField.None, groups: groups };
}

/** 上游 `CopyRule`。 */
export function replaceEditIntentCopyRule(): ReplaceEditIntent {
  return { kind: 'CopyRule', textValue: '', boolValue: false, field: ActiveField.None, groups: [] };
}

/** 上游 `PasteRule`。 */
export function replaceEditIntentPasteRule(): ReplaceEditIntent {
  return { kind: 'PasteRule', textValue: '', boolValue: false, field: ActiveField.None, groups: [] };
}

/** 上游 `Save`。 */
export function replaceEditIntentSave(): ReplaceEditIntent {
  return { kind: 'Save', textValue: '', boolValue: false, field: ActiveField.None, groups: [] };
}

/** 上游 `:45-48 ReplaceEditEffect`：两支。 */
export interface ReplaceEditEffect {
  kind: string;
  message: string;
}

/** 上游 `NavigateBack`。 */
export function replaceEditEffectNavigateBack(): ReplaceEditEffect {
  return { kind: 'NavigateBack', message: '' };
}

/** 上游 `ShowMessage(message)`。 */
export function replaceEditEffectShowMessage(message: string): ReplaceEditEffect {
  return { kind: 'ShowMessage', message: message };
}
