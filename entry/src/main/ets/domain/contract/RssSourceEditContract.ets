/**
 * RSS 源编辑页契约（状态 / Intent / Effect / 四个 Tab）。
 *
 * 逐项对齐上游 `ui/rss/source/edit/RssSourceEditContract.kt`（60 行，全文）。
 *
 * **与上游的依赖方向一致**：上游 `RssSourceEditContract.kt:5` 直接
 * `import io.legado.app.ui.book.source.edit.BookSourceEditFieldUi`，
 * 本地同样 import `BookSourceEditContract.ets` 的 `BookSourceEditFieldUi` 与
 * `VariableEditorUiState`，不另立一套同形接口（ArkTS 名义类型，两套不可互赋）。
 *
 * 两处平台适配：`@StringRes title: Int` 换成中文原文（`values-zh-rCN/strings.xml`：
 * `source_tab_base`=基本、`source_tab_start`=启动、`source_tab_list`=列表、`source_tab_web_view`=网页）；
 * `ImmutableMap` → `Map<string, BookSourceEditFieldUi[]>`（键是 Tab 名）。
 */
import { BookSourceEditFieldUi, VariableEditorUiState } from './BookSourceEditContract';

/**
 * 上游 `:11-16 RssSourceEditTab` 四个 Tab（顺序即界面顺序）。
 *
 * 注意与书源编辑的差异：RSS 是 Base/Start/List/WebView，书源是 Base/Search/Explore/Info/Toc/Content。
 */
export const RSS_SOURCE_EDIT_TABS: string[] = ['Base', 'Start', 'List', 'WebView'];

/** 上游 `RssSourceEditTab.title` 的中文原文。 */
export function rssSourceEditTabTitle(tab: string): string {
  if (tab === 'Base') { return '基本'; }
  if (tab === 'Start') { return '启动'; }
  if (tab === 'List') { return '列表'; }
  if (tab === 'WebView') { return '网页'; }
  return tab;
}

/**
 * 上游 `:17-25 RssSourceEditUiState`（14 字段）。
 *
 * 默认值逐项照抄：`loading=true`、`selectedTab=Base`、`enabled=true`、`singleUrl=false`、
 * `cookieJar=true`、`preload=false`、`type=0`、`articleStyle=0`、`autoComplete=false`、
 * `dirty=false`、`selectedField=undefined`。
 */
export interface RssSourceEditUiState {
  loading: boolean;
  selectedTab: string;
  /** 键是 Tab 名（`RSS_SOURCE_EDIT_TABS` 之一）。 */
  fields: Map<string, BookSourceEditFieldUi[]>;
  enabled: boolean;
  singleUrl: boolean;
  cookieJar: boolean;
  preload: boolean;
  type: number;
  articleStyle: number;
  autoComplete: boolean;
  dirty: boolean;
  selectedField: string | undefined;
  activeSheet: RssSourceEditSheet | undefined;
  activeDialog: RssSourceEditDialog | undefined;
}

/** 上游 `RssSourceEditUiState()` 的默认值。 */
export function emptyRssSourceEditUiState(): RssSourceEditUiState {
  return {
    loading: true,
    selectedTab: 'Base',
    fields: new Map<string, BookSourceEditFieldUi[]>(),
    enabled: true,
    singleUrl: false,
    cookieJar: true,
    preload: false,
    type: 0,
    articleStyle: 0,
    autoComplete: false,
    dirty: false,
    selectedField: undefined,
    activeSheet: undefined,
    activeDialog: undefined
  };
}

/** 上游 `:27-29 RssSourceEditDialog`：只有 `ConfirmDiscard`。 */
export interface RssSourceEditDialog {
  kind: string;
}

/** 上游 `ConfirmDiscard`。 */
export function rssSourceEditDialogConfirmDiscard(): RssSourceEditDialog {
  return { kind: 'ConfirmDiscard' };
}

/**
 * 上游 `:31-35 RssSourceEditSheet` 三支。
 *
 * 参数承载：`Help(content)` → `content`；`Variable(editor)` → `editor`。
 */
export interface RssSourceEditSheet {
  kind: string;
  content: string;
  editor: VariableEditorUiState | undefined;
}

/** 上游 `Log`。 */
export function rssSourceEditSheetLog(): RssSourceEditSheet {
  return { kind: 'Log', content: '', editor: undefined };
}

/** 上游 `Help(content)`。 */
export function rssSourceEditSheetHelp(content: string): RssSourceEditSheet {
  return { kind: 'Help', content: content, editor: undefined };
}

/** 上游 `Variable(editor)`。 */
export function rssSourceEditSheetVariable(editor: VariableEditorUiState): RssSourceEditSheet {
  return { kind: 'Variable', content: '', editor: editor };
}

/** 上游 `:36-54 RssSourceEditIntent` 28 类的判别值。 */
export type RssSourceEditIntentKind =
  | 'Load' | 'SelectTab' | 'UpdateField' | 'EditField' | 'SetEnabled' | 'SetSingleUrl'
  | 'SetCookieJar' | 'SetPreload' | 'SetType' | 'SetArticleStyle' | 'ToggleAutoComplete'
  | 'Save' | 'SaveDebug' | 'SaveLogin' | 'Copy' | 'Paste' | 'Import' | 'Share'
  | 'ClearCookie' | 'SetVariable' | 'ShowLog' | 'Help' | 'DismissSheet'
  | 'UpdateVariable' | 'SaveVariable' | 'DismissDialog' | 'DiscardChanges' | 'Back';

/**
 * 上游 `RssSourceEditIntent`。
 *
 * 参数承载：
 * - `Load(url?)` / `SelectTab(tab)` / `Import(text)` / `UpdateVariable(value)` → `textValue`；
 * - `UpdateField(key, value)` → `textValue` = key、`secondText` = value；
 * - `EditField(key?)` → `textValue`（空串 = undefined）；
 * - `SetEnabled` / `SetSingleUrl` / `SetCookieJar` / `SetPreload` → `boolValue`；
 * - `SetType(value)` / `SetArticleStyle(value)` → `numberValue`。
 */
export interface RssSourceEditIntent {
  kind: RssSourceEditIntentKind;
  textValue: string;
  secondText: string;
  numberValue: number;
  boolValue: boolean;
}

/** 构造只带 `kind` 的意图（无参分支）。 */
function rssIntent(kind: RssSourceEditIntentKind): RssSourceEditIntent {
  return { kind: kind, textValue: '', secondText: '', numberValue: 0, boolValue: false };
}

/** 上游 `Load(url)`。 */
export function rssSourceEditIntentLoad(url: string | undefined): RssSourceEditIntent {
  const intent = rssIntent('Load');
  intent.textValue = url === undefined ? '' : url;
  return intent;
}

/** 上游 `SelectTab(tab)`。 */
export function rssSourceEditIntentSelectTab(tab: string): RssSourceEditIntent {
  const intent = rssIntent('SelectTab');
  intent.textValue = tab;
  return intent;
}

/** 上游 `UpdateField(key, value)`。 */
export function rssSourceEditIntentUpdateField(key: string, value: string): RssSourceEditIntent {
  const intent = rssIntent('UpdateField');
  intent.textValue = key;
  intent.secondText = value;
  return intent;
}

/** 上游 `EditField(key)`：打开单字段编辑弹层；`undefined` 表示新建字段。 */
export function rssSourceEditIntentEditField(key: string | undefined): RssSourceEditIntent {
  const intent = rssIntent('EditField');
  intent.textValue = key === undefined ? '' : key;
  return intent;
}

/** 上游 `SetEnabled(value)`。 */
export function rssSourceEditIntentSetEnabled(value: boolean): RssSourceEditIntent {
  const intent = rssIntent('SetEnabled');
  intent.boolValue = value;
  return intent;
}

/** 上游 `SetSingleUrl(value)`。 */
export function rssSourceEditIntentSetSingleUrl(value: boolean): RssSourceEditIntent {
  const intent = rssIntent('SetSingleUrl');
  intent.boolValue = value;
  return intent;
}

/** 上游 `SetCookieJar(value)`。 */
export function rssSourceEditIntentSetCookieJar(value: boolean): RssSourceEditIntent {
  const intent = rssIntent('SetCookieJar');
  intent.boolValue = value;
  return intent;
}

/** 上游 `SetPreload(value)`。 */
export function rssSourceEditIntentSetPreload(value: boolean): RssSourceEditIntent {
  const intent = rssIntent('SetPreload');
  intent.boolValue = value;
  return intent;
}

/** 上游 `SetType(value)`。 */
export function rssSourceEditIntentSetType(value: number): RssSourceEditIntent {
  const intent = rssIntent('SetType');
  intent.numberValue = value;
  return intent;
}

/** 上游 `SetArticleStyle(value)`。 */
export function rssSourceEditIntentSetArticleStyle(value: number): RssSourceEditIntent {
  const intent = rssIntent('SetArticleStyle');
  intent.numberValue = value;
  return intent;
}

/** 上游 `ToggleAutoComplete`。 */
export function rssSourceEditIntentToggleAutoComplete(): RssSourceEditIntent {
  return rssIntent('ToggleAutoComplete');
}

/** 上游 `Save`。 */
export function rssSourceEditIntentSave(): RssSourceEditIntent {
  return rssIntent('Save');
}

/** 上游 `SaveDebug`。 */
export function rssSourceEditIntentSaveDebug(): RssSourceEditIntent {
  return rssIntent('SaveDebug');
}

/** 上游 `SaveLogin`。 */
export function rssSourceEditIntentSaveLogin(): RssSourceEditIntent {
  return rssIntent('SaveLogin');
}

/** 上游 `Copy`。 */
export function rssSourceEditIntentCopy(): RssSourceEditIntent {
  return rssIntent('Copy');
}

/** 上游 `Paste`。 */
export function rssSourceEditIntentPaste(): RssSourceEditIntent {
  return rssIntent('Paste');
}

/** 上游 `Import(text)`。 */
export function rssSourceEditIntentImport(text: string): RssSourceEditIntent {
  const intent = rssIntent('Import');
  intent.textValue = text;
  return intent;
}

/** 上游 `Share`。 */
export function rssSourceEditIntentShare(): RssSourceEditIntent {
  return rssIntent('Share');
}

/** 上游 `ClearCookie`。 */
export function rssSourceEditIntentClearCookie(): RssSourceEditIntent {
  return rssIntent('ClearCookie');
}

/** 上游 `SetVariable`。 */
export function rssSourceEditIntentSetVariable(): RssSourceEditIntent {
  return rssIntent('SetVariable');
}

/** 上游 `ShowLog`。 */
export function rssSourceEditIntentShowLog(): RssSourceEditIntent {
  return rssIntent('ShowLog');
}

/** 上游 `Help`。 */
export function rssSourceEditIntentHelp(): RssSourceEditIntent {
  return rssIntent('Help');
}

/** 上游 `DismissSheet`。 */
export function rssSourceEditIntentDismissSheet(): RssSourceEditIntent {
  return rssIntent('DismissSheet');
}

/** 上游 `UpdateVariable(value)`。 */
export function rssSourceEditIntentUpdateVariable(value: string): RssSourceEditIntent {
  const intent = rssIntent('UpdateVariable');
  intent.textValue = value;
  return intent;
}

/** 上游 `SaveVariable`。 */
export function rssSourceEditIntentSaveVariable(): RssSourceEditIntent {
  return rssIntent('SaveVariable');
}

/** 上游 `DismissDialog`。 */
export function rssSourceEditIntentDismissDialog(): RssSourceEditIntent {
  return rssIntent('DismissDialog');
}

/** 上游 `DiscardChanges`。 */
export function rssSourceEditIntentDiscardChanges(): RssSourceEditIntent {
  return rssIntent('DiscardChanges');
}

/** 上游 `Back`。 */
export function rssSourceEditIntentBack(): RssSourceEditIntent {
  return rssIntent('Back');
}

/** 上游 `:55-60 RssSourceEditEffect` 8 支的判别值。 */
export type RssSourceEditEffectKind =
  | 'Finish' | 'Debug' | 'Login' | 'Copy' | 'Share' | 'ReadClipboard' | 'Variable' | 'Message';

/** 上游 `RssSourceEditEffect`。参数一律走 `textValue`。 */
export interface RssSourceEditEffect {
  kind: RssSourceEditEffectKind;
  textValue: string;
}

/** 上游 `Finish(url)`。 */
export function rssSourceEditEffectFinish(url: string): RssSourceEditEffect {
  return { kind: 'Finish', textValue: url };
}

/** 上游 `Debug(url)`。 */
export function rssSourceEditEffectDebug(url: string): RssSourceEditEffect {
  return { kind: 'Debug', textValue: url };
}

/** 上游 `Login(url)`。 */
export function rssSourceEditEffectLogin(url: string): RssSourceEditEffect {
  return { kind: 'Login', textValue: url };
}

/** 上游 `Copy(text)`。 */
export function rssSourceEditEffectCopy(text: string): RssSourceEditEffect {
  return { kind: 'Copy', textValue: text };
}

/** 上游 `Share(text)`。 */
export function rssSourceEditEffectShare(text: string): RssSourceEditEffect {
  return { kind: 'Share', textValue: text };
}

/** 上游 `ReadClipboard`。 */
export function rssSourceEditEffectReadClipboard(): RssSourceEditEffect {
  return { kind: 'ReadClipboard', textValue: '' };
}

/** 上游 `Variable(url)`。 */
export function rssSourceEditEffectVariable(url: string): RssSourceEditEffect {
  return { kind: 'Variable', textValue: url };
}

/** 上游 `Message(text)`。 */
export function rssSourceEditEffectMessage(text: string): RssSourceEditEffect {
  return { kind: 'Message', textValue: text };
}
