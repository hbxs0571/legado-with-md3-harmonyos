/**
 * 其他设置页的界面契约。
 *
 * 逐项对齐上游 ui/config/otherConfig/OtherConfigContract.kt（130 行）：语言、更新、Web 服务、
 * 自动刷新、目录、媒体按钮、缓存清理、直链上传规则、电池优化、各类覆盖层与提示消息队列。
 *
 * 两处平台适配：
 * 1. **`OtherConfigMessage(resId: Int?, text: String?)` → 用 `messageResKey` 表达资源**。ArkTS 无
 *    Android 资源 id，换成资源语义键由界面层映射文案（与 `BackupConfigContract`/`ThemeConfigContract`
 *    同一口径）。上游 `init { require((resId == null) != (text == null)) }` 的「二者恰有其一」约束
 *    保留为 `otherConfigMessageIsResource(msg)` 判别函数。
 * 2. **`OtherConfigOverlay` / `OtherConfigEffect` 的 sealed 分支 → `kind` 判别接口**。
 */

/** 上游 `DirectLinkRuleUi`：一条直链上传规则预设。 */
export interface DirectLinkRuleUi {
  uploadUrl: string;
  downloadUrlRule: string;
  summary: string;
  compress: boolean;
}

/** 上游 `DirectLinkRuleUi.toString() = summary`：界面下拉里显示的就是 `summary`。 */
export function directLinkRuleUiSummary(rule: DirectLinkRuleUi): string {
  return rule.summary;
}

/**
 * 上游 `OtherConfigMessage`：一条待展示的提示。
 *
 * `messageResKey` 与 `text` 恰有其一非空（上游用 `require` 保证），判别见
 * `otherConfigMessageIsResource`。
 */
export interface OtherConfigMessage {
  id: number;
  /** 资源语义键；空串表示走 `text`（上游 `resId: Int?`）。 */
  messageResKey: string;
  /** 直接文案；空串表示走 `messageResKey`（上游 `text: String?`）。 */
  text: string;
}

export function otherConfigMessageResource(id: number, messageResKey: string): OtherConfigMessage {
  return { id: id, messageResKey: messageResKey, text: '' };
}

export function otherConfigMessageText(id: number, text: string): OtherConfigMessage {
  return { id: id, messageResKey: '', text: text };
}

/** 上游 `resId != null` 的判别：为 true 表示这条消息走资源键。 */
export function otherConfigMessageIsResource(message: OtherConfigMessage): boolean {
  return message.messageResKey !== '';
}

/** 上游 `OtherConfigOverlay` 四分支，用 `kind` 判别（无附加字段）。 */
export interface OtherConfigOverlay {
  kind: string;
}

export function otherConfigOverlayFilePicker(): OtherConfigOverlay {
  return { kind: 'FilePicker' };
}

export function otherConfigOverlayDirectLinkUpload(): OtherConfigOverlay {
  return { kind: 'DirectLinkUpload' };
}

export function otherConfigOverlayClearWebViewConfirmation(): OtherConfigOverlay {
  return { kind: 'ClearWebViewConfirmation' };
}

export function otherConfigOverlayBatteryOptimizationGuide(): OtherConfigOverlay {
  return { kind: 'BatteryOptimizationGuide' };
}

/** 上游 `OtherConfigUiState`。 */
export interface OtherConfigUiState {
  language: string;
  updateToVariant: string;
  autoCheckUpdateOnStart: boolean;
  webServiceAutoStart: boolean;
  autoRefresh: boolean;
  defaultToRead: boolean;
  /** 默认书籍目录；`null` = 未指定（上游 `String? = null`）。 */
  defaultBookTreeUri?: string;
  antiAlias: boolean;
  replaceEnableDefault: boolean;
  mediaButtonOnExit: boolean;
  readAloudByMediaButton: boolean;
  ignoreAudioFocus: boolean;
  autoClearExpired: boolean;
  showAddToShelfAlert: boolean;
  showMangaUi: boolean;
  webServiceWakeLock: boolean;
  blockSourceBrowser: boolean;
  /** 上游默认 `Int.MAX_VALUE`。 */
  sourceEditMaxLine: number;
  webPort: number;
  processText: boolean;
  recordLog: boolean;
  recordHeapDump: boolean;
  directUploadUrl: string;
  directDownloadUrlRule: string;
  directSummary: string;
  directCompress: boolean;
  directRulePresets: DirectLinkRuleUi[];
  /** 直链测试结果；`null` = 没测过（上游 `String? = null`）。 */
  directTestResult?: string;
  isBatteryIgnored: boolean;
  activeOverlay?: OtherConfigOverlay;
  pendingMessages: OtherConfigMessage[];
}

/** 上游 `Int.MAX_VALUE`：书源编辑框默认不限行。 */
export const OTHER_CONFIG_SOURCE_EDIT_MAX_LINE: number = 2147483647;

/** 上游 `OtherConfigUiState()` 的默认值（逐项照抄）。 */
export function emptyOtherConfigUiState(): OtherConfigUiState {
  return {
    language: 'auto',
    updateToVariant: 'official_version',
    autoCheckUpdateOnStart: false,
    webServiceAutoStart: false,
    autoRefresh: false,
    defaultToRead: false,
    defaultBookTreeUri: undefined,
    antiAlias: false,
    replaceEnableDefault: true,
    mediaButtonOnExit: true,
    readAloudByMediaButton: false,
    ignoreAudioFocus: false,
    autoClearExpired: true,
    showAddToShelfAlert: true,
    showMangaUi: true,
    webServiceWakeLock: false,
    blockSourceBrowser: false,
    sourceEditMaxLine: OTHER_CONFIG_SOURCE_EDIT_MAX_LINE,
    webPort: 1122,
    processText: true,
    recordLog: false,
    recordHeapDump: false,
    directUploadUrl: '',
    directDownloadUrlRule: '',
    directSummary: '',
    directCompress: false,
    directRulePresets: [],
    directTestResult: undefined,
    isBatteryIgnored: false,
    activeOverlay: undefined,
    pendingMessages: []
  };
}

/** 上游 `OtherConfigIntent` 的用户动作。 */
export interface OtherConfigIntent {
  kind: string;
  /** 字符串槽：`LanguageChanged`/`UpdateToVariantChanged`/`DirectUploadUrlChanged` 等的新值。 */
  textValue: string;
  /** 数值槽：`SourceEditMaxLineChanged`/`WebPortChanged`/`MessageShown` 的值。 */
  numberValue: number;
  /** 布尔槽：各 `*Changed` 开关。 */
  boolValue: boolean;
  /** `DefaultBookTreeUriChanged` 的路径；`null` = 清空（上游 `String?`）。 */
  pathValue?: string;
  /** `ShowOverlay` 的覆盖层。 */
  overlay?: OtherConfigOverlay;
  /** `DirectRuleChanged` 的四个字段（对应上游同名的四个参数）。 */
  directRule?: DirectLinkRuleUi;
}

function intent(kind: string): OtherConfigIntent {
  return {
    kind: kind, textValue: '', numberValue: 0, boolValue: false,
    pathValue: undefined, overlay: undefined, directRule: undefined
  };
}

export function otherConfigIntentRefreshBatteryStatus(): OtherConfigIntent {
  return intent('RefreshBatteryStatus');
}

export function otherConfigIntentLanguageChanged(value: string): OtherConfigIntent {
  const it = intent('LanguageChanged');
  it.textValue = value;
  return it;
}

export function otherConfigIntentUpdateToVariantChanged(value: string): OtherConfigIntent {
  const it = intent('UpdateToVariantChanged');
  it.textValue = value;
  return it;
}

export function otherConfigIntentAutoCheckUpdateOnStartChanged(value: boolean): OtherConfigIntent {
  const it = intent('AutoCheckUpdateOnStartChanged');
  it.boolValue = value;
  return it;
}

export function otherConfigIntentWebServiceAutoStartChanged(value: boolean): OtherConfigIntent {
  const it = intent('WebServiceAutoStartChanged');
  it.boolValue = value;
  return it;
}

export function otherConfigIntentAutoRefreshChanged(value: boolean): OtherConfigIntent {
  const it = intent('AutoRefreshChanged');
  it.boolValue = value;
  return it;
}

export function otherConfigIntentDefaultToReadChanged(value: boolean): OtherConfigIntent {
  const it = intent('DefaultToReadChanged');
  it.boolValue = value;
  return it;
}

export function otherConfigIntentDefaultBookTreeUriChanged(path: string | undefined): OtherConfigIntent {
  const it = intent('DefaultBookTreeUriChanged');
  it.pathValue = path;
  return it;
}

export function otherConfigIntentAntiAliasChanged(value: boolean): OtherConfigIntent {
  const it = intent('AntiAliasChanged');
  it.boolValue = value;
  return it;
}

export function otherConfigIntentReplaceEnableDefaultChanged(value: boolean): OtherConfigIntent {
  const it = intent('ReplaceEnableDefaultChanged');
  it.boolValue = value;
  return it;
}

export function otherConfigIntentMediaButtonOnExitChanged(value: boolean): OtherConfigIntent {
  const it = intent('MediaButtonOnExitChanged');
  it.boolValue = value;
  return it;
}

export function otherConfigIntentReadAloudByMediaButtonChanged(value: boolean): OtherConfigIntent {
  const it = intent('ReadAloudByMediaButtonChanged');
  it.boolValue = value;
  return it;
}

export function otherConfigIntentIgnoreAudioFocusChanged(value: boolean): OtherConfigIntent {
  const it = intent('IgnoreAudioFocusChanged');
  it.boolValue = value;
  return it;
}

export function otherConfigIntentAutoClearExpiredChanged(value: boolean): OtherConfigIntent {
  const it = intent('AutoClearExpiredChanged');
  it.boolValue = value;
  return it;
}

export function otherConfigIntentShowAddToShelfAlertChanged(value: boolean): OtherConfigIntent {
  const it = intent('ShowAddToShelfAlertChanged');
  it.boolValue = value;
  return it;
}

export function otherConfigIntentShowMangaUiChanged(value: boolean): OtherConfigIntent {
  const it = intent('ShowMangaUiChanged');
  it.boolValue = value;
  return it;
}

export function otherConfigIntentWebServiceWakeLockChanged(value: boolean): OtherConfigIntent {
  const it = intent('WebServiceWakeLockChanged');
  it.boolValue = value;
  return it;
}

export function otherConfigIntentBlockSourceBrowserChanged(value: boolean): OtherConfigIntent {
  const it = intent('BlockSourceBrowserChanged');
  it.boolValue = value;
  return it;
}

export function otherConfigIntentSourceEditMaxLineChanged(value: number): OtherConfigIntent {
  const it = intent('SourceEditMaxLineChanged');
  it.numberValue = value;
  return it;
}

export function otherConfigIntentWebPortChanged(value: number): OtherConfigIntent {
  const it = intent('WebPortChanged');
  it.numberValue = value;
  return it;
}

export function otherConfigIntentProcessTextChanged(value: boolean): OtherConfigIntent {
  const it = intent('ProcessTextChanged');
  it.boolValue = value;
  return it;
}

export function otherConfigIntentRecordLogChanged(value: boolean): OtherConfigIntent {
  const it = intent('RecordLogChanged');
  it.boolValue = value;
  return it;
}

export function otherConfigIntentRecordHeapDumpChanged(value: boolean): OtherConfigIntent {
  const it = intent('RecordHeapDumpChanged');
  it.boolValue = value;
  return it;
}

export function otherConfigIntentDirectUploadUrlChanged(value: string): OtherConfigIntent {
  const it = intent('DirectUploadUrlChanged');
  it.textValue = value;
  return it;
}

export function otherConfigIntentDirectDownloadUrlRuleChanged(value: string): OtherConfigIntent {
  const it = intent('DirectDownloadUrlRuleChanged');
  it.textValue = value;
  return it;
}

export function otherConfigIntentDirectSummaryChanged(value: string): OtherConfigIntent {
  const it = intent('DirectSummaryChanged');
  it.textValue = value;
  return it;
}

export function otherConfigIntentDirectCompressChanged(value: boolean): OtherConfigIntent {
  const it = intent('DirectCompressChanged');
  it.boolValue = value;
  return it;
}

export function otherConfigIntentDirectRuleChanged(rule: DirectLinkRuleUi): OtherConfigIntent {
  const it = intent('DirectRuleChanged');
  it.directRule = rule;
  return it;
}

export function otherConfigIntentConfirmDirectLinkRule(): OtherConfigIntent {
  return intent('ConfirmDirectLinkRule');
}

export function otherConfigIntentTestDirectLinkRule(): OtherConfigIntent {
  return intent('TestDirectLinkRule');
}

export function otherConfigIntentDismissDirectTestResult(): OtherConfigIntent {
  return intent('DismissDirectTestResult');
}

export function otherConfigIntentShowOverlay(overlay: OtherConfigOverlay): OtherConfigIntent {
  const it = intent('ShowOverlay');
  it.overlay = overlay;
  return it;
}

export function otherConfigIntentDismissOverlay(): OtherConfigIntent {
  return intent('DismissOverlay');
}

export function otherConfigIntentRequestSystemDirectory(): OtherConfigIntent {
  return intent('RequestSystemDirectory');
}

export function otherConfigIntentConfirmClearWebViewData(): OtherConfigIntent {
  return intent('ConfirmClearWebViewData');
}

export function otherConfigIntentMessageShown(id: number): OtherConfigIntent {
  const it = intent('MessageShown');
  it.numberValue = id;
  return it;
}

/** 上游 `OtherConfigEffect` 三分支，用 `kind` 判别（无附加字段）。 */
export interface OtherConfigEffect {
  kind: string;
}

export function otherConfigEffectOpenSystemDirectory(): OtherConfigEffect {
  return { kind: 'OpenSystemDirectory' };
}

export function otherConfigEffectRestartWebService(): OtherConfigEffect {
  return { kind: 'RestartWebService' };
}

export function otherConfigEffectRestartApp(): OtherConfigEffect {
  return { kind: 'RestartApp' };
}
