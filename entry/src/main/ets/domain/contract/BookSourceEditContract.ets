/**
 * 书源编辑页契约（状态 / Intent / Effect / 六个 Tab）。
 *
 * 逐项对齐上游 `ui/book/source/edit/BookSourceEditContract.kt`（97 行，全文）。
 * `RssSourceEditContract.kt` 直接复用本文件的 `BookSourceEditFieldUi`，
 * 所以这份先落，RSS 那份再 import 它 —— 与上游的依赖方向一致。
 *
 * **三处平台适配**：
 * 1. `@StringRes titleRes: Int` / `@StringRes labelRes: Int?` 是 Android 资源 id，
 *    鸿蒙没有；本地一律换成中文字面量（取自上游 `values-zh-rCN/strings.xml` 的原文，
 *    不是按语义自写）：`source_tab_base`=基本、`search`=搜索、`find`=发现、
 *    `info`=详情、`toc`=目录、`content`=正文、`list`=列表、`start`=启动、`web_view`=网页。
 * 2. `ImmutableMap<BookSourceEditTab, ImmutableList<BookSourceEditFieldUi>>` → `Map<string, BookSourceEditFieldUi[]>`
 *    （键用 Tab 名；本地不引 kotlinx.collections.immutable）。
 * 3. `VariableEditorUiState` 本地没有独立文件，但 `pages/BookInfoPage.ets:340` 已按上游
 *    `VariableEditorSheet.kt` 的口径用过 title/key/value/comment 四字段；这里落成正式接口，
 *    与上游 `ui/widget/components/variable/VariableEditorSheet.kt:23-28` 逐字段对齐。
 */

/** 上游 `VariableEditorSheet.kt:23-28 VariableEditorUiState`（4 字段）。 */
export interface VariableEditorUiState {
  title: string;
  key: string;
  value: string;
  comment: string;
}

/** 上游 `VariableEditorUiState(title, key, value, comment)`。 */
export function variableEditorUiState(title: string, key: string, value: string,
  comment: string): VariableEditorUiState {
  return { title: title, key: key, value: value, comment: comment };
}

/**
 * 上游 `:11-18 BookSourceEditTab` 六个 Tab（顺序即界面顺序）。
 *
 * 文案取上游 `values-zh-rCN/strings.xml` 原文：
 * `source_tab_base`(723)=基本、`source_tab_search`(724)=搜索、`source_tab_find`(725)=发现、
 * `source_tab_info`(727)=详情、`source_tab_toc`(728)=目录、`source_tab_content`(729)=正文。
 */
export const BOOK_SOURCE_EDIT_TABS: string[] = ['Base', 'Search', 'Explore', 'Info', 'Toc', 'Content'];

/** 上游 `BookSourceEditTab.titleRes` 的中文原文。 */
export function bookSourceEditTabTitle(tab: string): string {
  if (tab === 'Base') { return '基本'; }
  if (tab === 'Search') { return '搜索'; }
  if (tab === 'Explore') { return '发现'; }
  if (tab === 'Info') { return '详情'; }
  if (tab === 'Toc') { return '目录'; }
  if (tab === 'Content') { return '正文'; }
  return tab;
}

/**
 * 上游 `:20-26 BookSourceEditFieldUi`（4 字段）。
 *
 * `path` 是字段在书源 JSON 里的路径（如 `searchUrl` / `ruleSearch.name`），
 * `label` 为空时用 `labelRes` 对应的文案；本地两者合一成 `label`，
 * 另留 `path` 作更新时的定位键。
 */
export interface BookSourceEditFieldUi {
  path: string;
  label: string;
  value: string;
}

/** 上游 `BookSourceEditFieldUi(path, label, value)`。 */
export function bookSourceEditFieldUi(path: string, label: string, value: string): BookSourceEditFieldUi {
  return { path: path, label: label, value: value };
}

/**
 * 上游 `:28-44 BookSourceEditUiState`（13 字段）。
 *
 * 默认值逐项照抄：`loading=true`（进页先加载）、`saving=false`、
 * `enabled`/`enabledExplore`/`enabledCookieJar` 三个 true、`eventListener`/`customButton` false、
 * `bookSourceType=0`（文本）、`autoComplete=false`、`dirty=false`。
 */
export interface BookSourceEditUiState {
  loading: boolean;
  saving: boolean;
  selectedTab: string;
  /** 键是 Tab 名（`BOOK_SOURCE_EDIT_TABS` 之一）。 */
  fieldGroups: Map<string, BookSourceEditFieldUi[]>;
  enabled: boolean;
  enabledExplore: boolean;
  enabledCookieJar: boolean;
  eventListener: boolean;
  customButton: boolean;
  bookSourceType: number;
  autoComplete: boolean;
  dirty: boolean;
  activeSheet: BookSourceEditSheet | undefined;
  activeDialog: BookSourceEditDialog | undefined;
}

/** 上游 `BookSourceEditUiState()` 的默认值。 */
export function emptyBookSourceEditUiState(): BookSourceEditUiState {
  return {
    loading: true,
    saving: false,
    selectedTab: 'Base',
    fieldGroups: new Map<string, BookSourceEditFieldUi[]>(),
    enabled: true,
    enabledExplore: true,
    enabledCookieJar: true,
    eventListener: false,
    customButton: false,
    bookSourceType: 0,
    autoComplete: false,
    dirty: false,
    activeSheet: undefined,
    activeDialog: undefined
  };
}

/** 上游 `:46-48 BookSourceEditDialog`：只有 `ConfirmDiscard`。 */
export interface BookSourceEditDialog {
  kind: string;
}

/** 上游 `ConfirmDiscard`：有未保存改动时返回要确认。 */
export function bookSourceEditDialogConfirmDiscard(): BookSourceEditDialog {
  return { kind: 'ConfirmDiscard' };
}

/**
 * 上游 `:50-54 BookSourceEditSheet` 三支。
 *
 * 参数承载：`Help(content)` → `content`；`Variable(editor)` → `editor`。
 */
export interface BookSourceEditSheet {
  kind: string;
  content: string;
  editor: VariableEditorUiState | undefined;
}

/** 上游 `Log`。 */
export function bookSourceEditSheetLog(): BookSourceEditSheet {
  return { kind: 'Log', content: '', editor: undefined };
}

/** 上游 `Help(content)`。 */
export function bookSourceEditSheetHelp(content: string): BookSourceEditSheet {
  return { kind: 'Help', content: content, editor: undefined };
}

/** 上游 `Variable(editor)`。 */
export function bookSourceEditSheetVariable(editor: VariableEditorUiState): BookSourceEditSheet {
  return { kind: 'Variable', content: '', editor: editor };
}

/** 上游 `:56-85 BookSourceEditIntent` 29 类的判别值。 */
export type BookSourceEditIntentKind =
  | 'Load' | 'SelectTab' | 'UpdateField' | 'SetEnabled' | 'SetExploreEnabled'
  | 'SetCookieJarEnabled' | 'SetEventListener' | 'SetCustomButton' | 'SetSourceType'
  | 'ImportText' | 'ToggleAutoComplete' | 'Save' | 'SaveAndDebug' | 'SaveAndLogin'
  | 'SaveAndSearch' | 'Copy' | 'Share' | 'Paste' | 'ClearCookie' | 'ShowLog' | 'ShowHelp'
  | 'DismissSheet' | 'SaveAndSetVariable' | 'UpdateVariable' | 'SaveVariable'
  | 'RequestBack' | 'DismissDialog' | 'DiscardChanges';

/**
 * 上游 `BookSourceEditIntent`。
 *
 * 参数承载：
 * - `Load(sourceUrl?)` → `textValue`（空串 = 新建）；
 * - `SelectTab(tab)` → `textValue`；
 * - `UpdateField(path, value)` → `textValue` = path、`secondText` = value；
 * - `SetEnabled` / `SetExploreEnabled` / `SetCookieJarEnabled` / `SetEventListener`
 *   / `SetCustomButton` → `boolValue`；
 * - `SetSourceType(value)` → `numberValue`；
 * - `ImportText(text)` → `textValue`；`UpdateVariable(value)` → `textValue`。
 */
export interface BookSourceEditIntent {
  kind: BookSourceEditIntentKind;
  textValue: string;
  secondText: string;
  numberValue: number;
  boolValue: boolean;
}

/** 构造只带 `kind` 的意图（无参分支）。 */
function sourceEditIntent(kind: BookSourceEditIntentKind): BookSourceEditIntent {
  return { kind: kind, textValue: '', secondText: '', numberValue: 0, boolValue: false };
}

/** 上游 `Load(sourceUrl)`。 */
export function bookSourceEditIntentLoad(sourceUrl: string | undefined): BookSourceEditIntent {
  const intent = sourceEditIntent('Load');
  intent.textValue = sourceUrl === undefined ? '' : sourceUrl;
  return intent;
}

/** 上游 `SelectTab(tab)`。 */
export function bookSourceEditIntentSelectTab(tab: string): BookSourceEditIntent {
  const intent = sourceEditIntent('SelectTab');
  intent.textValue = tab;
  return intent;
}

/** 上游 `UpdateField(path, value)`：按 `path` 定位，不按索引 —— 字段顺序会随 Tab 变。 */
export function bookSourceEditIntentUpdateField(path: string, value: string): BookSourceEditIntent {
  const intent = sourceEditIntent('UpdateField');
  intent.textValue = path;
  intent.secondText = value;
  return intent;
}

/** 上游 `SetEnabled(value)`。 */
export function bookSourceEditIntentSetEnabled(value: boolean): BookSourceEditIntent {
  const intent = sourceEditIntent('SetEnabled');
  intent.boolValue = value;
  return intent;
}

/** 上游 `SetExploreEnabled(value)`。 */
export function bookSourceEditIntentSetExploreEnabled(value: boolean): BookSourceEditIntent {
  const intent = sourceEditIntent('SetExploreEnabled');
  intent.boolValue = value;
  return intent;
}

/** 上游 `SetCookieJarEnabled(value)`。 */
export function bookSourceEditIntentSetCookieJarEnabled(value: boolean): BookSourceEditIntent {
  const intent = sourceEditIntent('SetCookieJarEnabled');
  intent.boolValue = value;
  return intent;
}

/** 上游 `SetEventListener(value)`。 */
export function bookSourceEditIntentSetEventListener(value: boolean): BookSourceEditIntent {
  const intent = sourceEditIntent('SetEventListener');
  intent.boolValue = value;
  return intent;
}

/** 上游 `SetCustomButton(value)`。 */
export function bookSourceEditIntentSetCustomButton(value: boolean): BookSourceEditIntent {
  const intent = sourceEditIntent('SetCustomButton');
  intent.boolValue = value;
  return intent;
}

/** 上游 `SetSourceType(value)`：0=文本、1=音频、2=图片、3=文件（上游 `bookSourceType`）。 */
export function bookSourceEditIntentSetSourceType(value: number): BookSourceEditIntent {
  const intent = sourceEditIntent('SetSourceType');
  intent.numberValue = value;
  return intent;
}

/** 上游 `ImportText(text)`：从剪贴板导入整段书源 JSON。 */
export function bookSourceEditIntentImportText(text: string): BookSourceEditIntent {
  const intent = sourceEditIntent('ImportText');
  intent.textValue = text;
  return intent;
}

/** 上游 `ToggleAutoComplete`。 */
export function bookSourceEditIntentToggleAutoComplete(): BookSourceEditIntent {
  return sourceEditIntent('ToggleAutoComplete');
}

/** 上游 `Save`。 */
export function bookSourceEditIntentSave(): BookSourceEditIntent {
  return sourceEditIntent('Save');
}

/** 上游 `SaveAndDebug`。 */
export function bookSourceEditIntentSaveAndDebug(): BookSourceEditIntent {
  return sourceEditIntent('SaveAndDebug');
}

/** 上游 `SaveAndLogin`。 */
export function bookSourceEditIntentSaveAndLogin(): BookSourceEditIntent {
  return sourceEditIntent('SaveAndLogin');
}

/** 上游 `SaveAndSearch`。 */
export function bookSourceEditIntentSaveAndSearch(): BookSourceEditIntent {
  return sourceEditIntent('SaveAndSearch');
}

/** 上游 `Copy`。 */
export function bookSourceEditIntentCopy(): BookSourceEditIntent {
  return sourceEditIntent('Copy');
}

/** 上游 `Share`。 */
export function bookSourceEditIntentShare(): BookSourceEditIntent {
  return sourceEditIntent('Share');
}

/** 上游 `Paste`。 */
export function bookSourceEditIntentPaste(): BookSourceEditIntent {
  return sourceEditIntent('Paste');
}

/** 上游 `ClearCookie`。 */
export function bookSourceEditIntentClearCookie(): BookSourceEditIntent {
  return sourceEditIntent('ClearCookie');
}

/** 上游 `ShowLog`。 */
export function bookSourceEditIntentShowLog(): BookSourceEditIntent {
  return sourceEditIntent('ShowLog');
}

/** 上游 `ShowHelp`。 */
export function bookSourceEditIntentShowHelp(): BookSourceEditIntent {
  return sourceEditIntent('ShowHelp');
}

/** 上游 `DismissSheet`。 */
export function bookSourceEditIntentDismissSheet(): BookSourceEditIntent {
  return sourceEditIntent('DismissSheet');
}

/** 上游 `SaveAndSetVariable`。 */
export function bookSourceEditIntentSaveAndSetVariable(): BookSourceEditIntent {
  return sourceEditIntent('SaveAndSetVariable');
}

/** 上游 `UpdateVariable(value)`。 */
export function bookSourceEditIntentUpdateVariable(value: string): BookSourceEditIntent {
  const intent = sourceEditIntent('UpdateVariable');
  intent.textValue = value;
  return intent;
}

/** 上游 `SaveVariable`。 */
export function bookSourceEditIntentSaveVariable(): BookSourceEditIntent {
  return sourceEditIntent('SaveVariable');
}

/** 上游 `RequestBack`。 */
export function bookSourceEditIntentRequestBack(): BookSourceEditIntent {
  return sourceEditIntent('RequestBack');
}

/** 上游 `DismissDialog`。 */
export function bookSourceEditIntentDismissDialog(): BookSourceEditIntent {
  return sourceEditIntent('DismissDialog');
}

/** 上游 `DiscardChanges`。 */
export function bookSourceEditIntentDiscardChanges(): BookSourceEditIntent {
  return sourceEditIntent('DiscardChanges');
}

/** 上游 `:87-97 BookSourceEditEffect` 9 支的判别值。 */
export type BookSourceEditEffectKind =
  | 'Finish' | 'OpenDebug' | 'OpenLogin' | 'OpenSearch' | 'CopyText' | 'ShareText'
  | 'ReadClipboard' | 'OpenVariable' | 'ShowMessage';

/** 上游 `BookSourceEditEffect`。参数一律走 `textValue`。 */
export interface BookSourceEditEffect {
  kind: BookSourceEditEffectKind;
  textValue: string;
}

/** 上游 `Finish(sourceUrl)`。 */
export function bookSourceEditEffectFinish(sourceUrl: string): BookSourceEditEffect {
  return { kind: 'Finish', textValue: sourceUrl };
}

/** 上游 `OpenDebug(sourceUrl)`。 */
export function bookSourceEditEffectOpenDebug(sourceUrl: string): BookSourceEditEffect {
  return { kind: 'OpenDebug', textValue: sourceUrl };
}

/** 上游 `OpenLogin(sourceUrl)`。 */
export function bookSourceEditEffectOpenLogin(sourceUrl: string): BookSourceEditEffect {
  return { kind: 'OpenLogin', textValue: sourceUrl };
}

/** 上游 `OpenSearch(sourceJson)`：带上刚保存的书源 JSON，搜索页不用再查库。 */
export function bookSourceEditEffectOpenSearch(sourceJson: string): BookSourceEditEffect {
  return { kind: 'OpenSearch', textValue: sourceJson };
}

/** 上游 `CopyText(text)`。 */
export function bookSourceEditEffectCopyText(text: string): BookSourceEditEffect {
  return { kind: 'CopyText', textValue: text };
}

/** 上游 `ShareText(text)`。 */
export function bookSourceEditEffectShareText(text: string): BookSourceEditEffect {
  return { kind: 'ShareText', textValue: text };
}

/** 上游 `ReadClipboard`。 */
export function bookSourceEditEffectReadClipboard(): BookSourceEditEffect {
  return { kind: 'ReadClipboard', textValue: '' };
}

/** 上游 `OpenVariable(sourceUrl)`。 */
export function bookSourceEditEffectOpenVariable(sourceUrl: string): BookSourceEditEffect {
  return { kind: 'OpenVariable', textValue: sourceUrl };
}

/** 上游 `ShowMessage(message)`。 */
export function bookSourceEditEffectShowMessage(message: string): BookSourceEditEffect {
  return { kind: 'ShowMessage', textValue: message };
}
