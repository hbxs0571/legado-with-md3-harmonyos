/**
 * 书源登录页的界面契约。
 *
 * 逐项对齐上游 ui/login/SourceLoginContract.kt（117 行）：表单模式与网页模式两套界面、
 * 动态行（文本/下拉/按钮/开关）、已填值、Cookie 校验、登录头与日志弹层。
 *
 * 三处平台适配：
 * 1. **`ImmutableList` / `ImmutableMap` → 普通数组 / `Map`**。本地不引
 *    `kotlinx.collections.immutable`，约定「状态整体替换、不就地改」。
 * 2. **`LoginRowUi` 是 sealed 四分支** → 本地用 `kind` 判别 + 每分支自己的字段（全部可选）。
 *    ArkTS 无密封类，且不能按分支改字段集，只能把四类字段并集放一起。
 * 3. **`Initialize(sourceKey?, bookUrl?)` 的 `String?` → 可选字段**。
 */

/** 上游 `SourceLoginType`：登录的是哪类对象。 */
export enum SourceLoginType {
  BookSource = 0,
  RssSource = 1,
  HttpTts = 2,
  ReadingBook = 3,
  AudioBook = 4
}

/** 上游 `SourceLoginMode`：表单填还是打开网页。 */
export enum SourceLoginMode {
  Form = 0,
  Web = 1
}

/** 上游 `LoginRowLayoutUi`：一行的弹性布局参数（来自登录 UI 的 JSON 描述）。 */
export interface LoginRowLayoutUi {
  flexGrow: number;
  /** `-1` = 不指定百分比（上游 `-1f`）。 */
  basisPercent: number;
  wrapBefore: boolean;
  /** `'auto'` / `'start'` / `'center'` / `'end'`（上游 `justify: String`）。 */
  justify: string;
}

export function loginRowLayoutUiDefault(): LoginRowLayoutUi {
  return { flexGrow: 0, basisPercent: -1, wrapBefore: false, justify: 'auto' };
}

/**
 * 上游 `LoginRowUi` 的四个分支，用 `kind` 判别：
 * `'Text'`（带 `password`）、`'Select'`（带 `options`）、`'Button'`、`'Toggle'`（带 `options` 与
 * `valueOnStart`）。
 */
export interface LoginRowUi {
  kind: string;
  key: string;
  title: string;
  /** 该行右侧动作按钮的标识；`null` = 无动作（上游 `String?`）。 */
  action?: string;
  layout: LoginRowLayoutUi;
  /** 仅 `Text`：是否密码框。 */
  password: boolean;
  /** 仅 `Select` / `Toggle`：可选项。 */
  options: string[];
  /** 仅 `Toggle`：初始是否打开。 */
  valueOnStart: boolean;
}

export function loginRowUiText(key: string, title: string, action: string | undefined,
  layout: LoginRowLayoutUi, password: boolean): LoginRowUi {
  return {
    kind: 'Text', key: key, title: title, action: action, layout: layout,
    password: password, options: [], valueOnStart: false
  };
}

export function loginRowUiSelect(key: string, title: string, action: string | undefined,
  layout: LoginRowLayoutUi, options: string[]): LoginRowUi {
  return {
    kind: 'Select', key: key, title: title, action: action, layout: layout,
    password: false, options: options, valueOnStart: false
  };
}

export function loginRowUiButton(key: string, title: string, action: string | undefined,
  layout: LoginRowLayoutUi): LoginRowUi {
  return {
    kind: 'Button', key: key, title: title, action: action, layout: layout,
    password: false, options: [], valueOnStart: false
  };
}

export function loginRowUiToggle(key: string, title: string, action: string | undefined,
  layout: LoginRowLayoutUi, options: string[], valueOnStart: boolean): LoginRowUi {
  return {
    kind: 'Toggle', key: key, title: title, action: action, layout: layout,
    password: false, options: options, valueOnStart: valueOnStart
  };
}

/** 上游 `SourceLoginSheet` 三分支，用 `kind` 判别。 */
export interface SourceLoginSheet {
  kind: string;
  /** 仅 `LoginHeader` 的内容。 */
  content: string;
}

export function sourceLoginSheetForm(): SourceLoginSheet {
  return { kind: 'Form', content: '' };
}

export function sourceLoginSheetLoginHeader(content: string): SourceLoginSheet {
  return { kind: 'LoginHeader', content: content };
}

export function sourceLoginSheetLog(): SourceLoginSheet {
  return { kind: 'Log', content: '' };
}

/** 上游 `SourceLoginUiState`。 */
export interface SourceLoginUiState {
  /** 上游默认 `true`：进页面先显示加载中。 */
  loading: boolean;
  title: string;
  mode: SourceLoginMode;
  rows: LoginRowUi[];
  /** 已填值，键是行的 `key`。 */
  values: Map<string, string>;
  /** 网页模式的目标地址；`null` = 未进网页模式（上游 `String?`）。 */
  webUrl?: string;
  /** 网页模式截到的请求头。 */
  headers: Map<string, string>;
  webProgress: number;
  checkingCookie: boolean;
  activeSheet?: SourceLoginSheet;
}

/** 上游 `SourceLoginUiState()` 的默认值。 */
export function emptySourceLoginUiState(): SourceLoginUiState {
  return {
    loading: true,
    title: '',
    mode: SourceLoginMode.Form,
    rows: [],
    values: new Map<string, string>(),
    webUrl: undefined,
    headers: new Map<string, string>(),
    webProgress: 0,
    checkingCookie: false,
    activeSheet: undefined
  };
}

/** 上游 `SourceLoginIntent` 的用户动作。 */
export interface SourceLoginIntent {
  kind: string;
  /** 第一个字符串槽：行的 key / 网页地址 / 登录头内容。 */
  textValue: string;
  /** 第二个字符串槽：`ValueChanged` 的值。 */
  secondText: string;
  /** 数值槽：`WebProgressChanged` 的进度。 */
  numberValue: number;
  /** 布尔槽：`RunAction` 的长按。 */
  boolValue: boolean;
  /** `Initialize` 的对象类型。 */
  type: SourceLoginType;
  /** `Initialize` 的书源键；`null` = 未指定（上游 `String? = null`）。 */
  sourceKey?: string;
  /** `Initialize` 的书 URL；`null` = 未指定（上游 `String? = null`）。 */
  bookUrl?: string;
}

function intent(kind: string): SourceLoginIntent {
  return {
    kind: kind, textValue: '', secondText: '', numberValue: 0, boolValue: false,
    type: SourceLoginType.BookSource, sourceKey: undefined, bookUrl: undefined
  };
}

export function sourceLoginIntentInitialize(type: SourceLoginType, sourceKey: string | undefined = undefined,
  bookUrl: string | undefined = undefined): SourceLoginIntent {
  const it = intent('Initialize');
  it.type = type;
  it.sourceKey = sourceKey;
  it.bookUrl = bookUrl;
  return it;
}

export function sourceLoginIntentValueChanged(key: string, value: string): SourceLoginIntent {
  const it = intent('ValueChanged');
  it.textValue = key;
  it.secondText = value;
  return it;
}

export function sourceLoginIntentValueCommitted(key: string): SourceLoginIntent {
  const it = intent('ValueCommitted');
  it.textValue = key;
  return it;
}

export function sourceLoginIntentRunAction(key: string, longClick: boolean = false): SourceLoginIntent {
  const it = intent('RunAction');
  it.textValue = key;
  it.boolValue = longClick;
  return it;
}

export function sourceLoginIntentWebProgressChanged(progress: number): SourceLoginIntent {
  const it = intent('WebProgressChanged');
  it.numberValue = progress;
  return it;
}

export function sourceLoginIntentWebPageStarted(url: string): SourceLoginIntent {
  const it = intent('WebPageStarted');
  it.textValue = url;
  return it;
}

export function sourceLoginIntentWebPageFinished(url: string): SourceLoginIntent {
  const it = intent('WebPageFinished');
  it.textValue = url;
  return it;
}

export function sourceLoginIntentConfirm(): SourceLoginIntent {
  return intent('Confirm');
}

export function sourceLoginIntentShowLoginHeader(): SourceLoginIntent {
  return intent('ShowLoginHeader');
}

export function sourceLoginIntentDeleteLoginHeader(): SourceLoginIntent {
  return intent('DeleteLoginHeader');
}

export function sourceLoginIntentShowLog(): SourceLoginIntent {
  return intent('ShowLog');
}

export function sourceLoginIntentCopyLoginHeader(content: string): SourceLoginIntent {
  const it = intent('CopyLoginHeader');
  it.textValue = content;
  return it;
}

export function sourceLoginIntentDismissSheet(): SourceLoginIntent {
  return intent('DismissSheet');
}

export function sourceLoginIntentBack(): SourceLoginIntent {
  return intent('Back');
}

/** 上游 `SourceLoginEffect` 的一次性副作用。 */
export interface SourceLoginEffect {
  kind: string;
  /** `ShowMessage` 的文案。 */
  message: string;
  /** `OpenExternalUrl` 的地址。 */
  url: string;
  /** `CopyText` 的文本。 */
  text: string;
}

export function sourceLoginEffectFinish(): SourceLoginEffect {
  return { kind: 'Finish', message: '', url: '', text: '' };
}

export function sourceLoginEffectShowMessage(message: string): SourceLoginEffect {
  return { kind: 'ShowMessage', message: message, url: '', text: '' };
}

export function sourceLoginEffectOpenExternalUrl(url: string): SourceLoginEffect {
  return { kind: 'OpenExternalUrl', message: '', url: url, text: '' };
}

export function sourceLoginEffectCopyText(text: string): SourceLoginEffect {
  return { kind: 'CopyText', message: '', url: '', text: text };
}
