/**
 * 欢迎引导流程契约（状态 / Intent / Effect）。
 *
 * 逐项对齐上游 `feature/onboarding/OnboardingContract.kt`（62 行，全文）。
 * 引导四步：隐私政策 → WebDav 备份恢复 → 书籍文件夹 → 主题。
 * 页面文案见上游 `strings.xml` 的 `onboarding_*` 资源。
 */
import { ThemeSettings } from '../model/settings/ThemeSettings';

/**
 * 上游 `ThemeSettings()` 全字段带默认值，Kotlin 里空构造即默认。
 * 本地 `ThemeSettings` 字段全可选，空字面量即等价物；显式标注类型是 ArkTS
 * `arkts-no-untyped-obj-literals` 的要求。
 */
function defaultOnboardingTheme(): ThemeSettings {
  const empty: ThemeSettings = {};
  return empty;
}

/**
 * 上游 `:11-27 OnboardingUiState`（13 字段）。
 *
 * 三处需要留意：
 * - `bookFolderUri`、`busyText`、`backupNames`、`restoreErrorMessage` 上游都是可空，
 *   用 `undefined` 承载「没有」；
 * - `backupNames` 为 `undefined` 表示还没拉取过备份列表（空数组表示拉到了但没有备份）；
 * - `themeMode` 是字符串而非数字 —— 上游旧实现存的就是字符串。
 */
export interface OnboardingUiState {
  page: number;
  pageCount: number;
  privacyPolicy: string;
  disclaimer: string;
  webDavUrl: string;
  webDavAccount: string;
  webDavPassword: string;
  appAccessPassword: string;
  bookFolderUri: string | undefined;
  theme: ThemeSettings;
  themeMode: string;
  busyText: string | undefined;
  backupNames: string[] | undefined;
  restoreErrorMessage: string | undefined;
}

/** 上游 `OnboardingUiState()` 的默认值。 */
export function emptyOnboardingUiState(): OnboardingUiState {
  return {
    page: 0,
    pageCount: 4,
    privacyPolicy: '',
    disclaimer: '',
    webDavUrl: '',
    webDavAccount: '',
    webDavPassword: '',
    appAccessPassword: '',
    bookFolderUri: undefined,
    theme: defaultOnboardingTheme(),
    themeMode: '0',
    busyText: undefined,
    backupNames: undefined,
    restoreErrorMessage: undefined
  };
}

/** 上游 `:30-51 OnboardingIntent` 18 类的判别值。 */
export type OnboardingIntentKind =
  | 'Next' | 'Prev' | 'UpdateWebDavUrl' | 'UpdateWebDavAccount' | 'UpdateWebDavPassword'
  | 'UpdateAppAccessPassword' | 'SaveAndTestWebDav' | 'FetchBackups' | 'RestoreBackup'
  | 'DismissBackupSelector' | 'StartLocalRestore' | 'RestoreLocalFile' | 'SelectFolder'
  | 'SelectBookFolder' | 'SelectTheme' | 'SetThemeMode' | 'DismissRestoreError'
  | 'CancelBusy';

/**
 * 上游 `OnboardingIntent`。
 *
 * 带参数的四类（`UpdateWebDavUrl`/`UpdateWebDavAccount`/`UpdateWebDavPassword`/
 * `UpdateAppAccessPassword`/`RestoreBackup`/`RestoreLocalFile`/`SelectBookFolder`/
 * `SelectTheme`/`SetThemeMode`）用 `textValue` 承载。
 */
export interface OnboardingIntent {
  kind: OnboardingIntentKind;
  textValue: string;
}

/** 上游 `Next`。 */
export function onboardingIntentNext(): OnboardingIntent {
  return { kind: 'Next', textValue: '' };
}

/** 上游 `Prev`。 */
export function onboardingIntentPrev(): OnboardingIntent {
  return { kind: 'Prev', textValue: '' };
}

/** 上游 `UpdateWebDavUrl(value)`。 */
export function onboardingIntentUpdateWebDavUrl(value: string): OnboardingIntent {
  return { kind: 'UpdateWebDavUrl', textValue: value };
}

/** 上游 `UpdateWebDavAccount(value)`。 */
export function onboardingIntentUpdateWebDavAccount(value: string): OnboardingIntent {
  return { kind: 'UpdateWebDavAccount', textValue: value };
}

/** 上游 `UpdateWebDavPassword(value)`。 */
export function onboardingIntentUpdateWebDavPassword(value: string): OnboardingIntent {
  return { kind: 'UpdateWebDavPassword', textValue: value };
}

/** 上游 `UpdateAppAccessPassword(value)`；旧实现即时写入 `LocalConfig.password`。 */
export function onboardingIntentUpdateAppAccessPassword(value: string): OnboardingIntent {
  return { kind: 'UpdateAppAccessPassword', textValue: value };
}

/** 上游 `SaveAndTestWebDav`。 */
export function onboardingIntentSaveAndTestWebDav(): OnboardingIntent {
  return { kind: 'SaveAndTestWebDav', textValue: '' };
}

/** 上游 `FetchBackups`。 */
export function onboardingIntentFetchBackups(): OnboardingIntent {
  return { kind: 'FetchBackups', textValue: '' };
}

/** 上游 `RestoreBackup(name)`。 */
export function onboardingIntentRestoreBackup(name: string): OnboardingIntent {
  return { kind: 'RestoreBackup', textValue: name };
}

/** 上游 `DismissBackupSelector`。 */
export function onboardingIntentDismissBackupSelector(): OnboardingIntent {
  return { kind: 'DismissBackupSelector', textValue: '' };
}

/** 上游 `StartLocalRestore`。 */
export function onboardingIntentStartLocalRestore(): OnboardingIntent {
  return { kind: 'StartLocalRestore', textValue: '' };
}

/** 上游 `RestoreLocalFile(uri)`。 */
export function onboardingIntentRestoreLocalFile(uri: string): OnboardingIntent {
  return { kind: 'RestoreLocalFile', textValue: uri };
}

/** 上游 `SelectFolder`。 */
export function onboardingIntentSelectFolder(): OnboardingIntent {
  return { kind: 'SelectFolder', textValue: '' };
}

/** 上游 `SelectBookFolder(uri)`。 */
export function onboardingIntentSelectBookFolder(uri: string): OnboardingIntent {
  return { kind: 'SelectBookFolder', textValue: uri };
}

/** 上游 `SelectTheme(value)`。 */
export function onboardingIntentSelectTheme(value: string): OnboardingIntent {
  return { kind: 'SelectTheme', textValue: value };
}

/** 上游 `SetThemeMode(value)`。 */
export function onboardingIntentSetThemeMode(value: string): OnboardingIntent {
  return { kind: 'SetThemeMode', textValue: value };
}

/** 上游 `DismissRestoreError`。 */
export function onboardingIntentDismissRestoreError(): OnboardingIntent {
  return { kind: 'DismissRestoreError', textValue: '' };
}

/** 上游 `CancelBusy`。 */
export function onboardingIntentCancelBusy(): OnboardingIntent {
  return { kind: 'CancelBusy', textValue: '' };
}

/**
 * 上游 `:53-62 OnboardingEffect`：六支。
 *
 * `ShowToast` 上游带的是 `resId: Int`（字符串资源 id）。本地没有 Android 资源 id，
 * 改用一个语义键（`textValue`），由界面层映射到具体文案 —— 这是平台差异，
 * 不是把文案写死在这里。
 */
export interface OnboardingEffect {
  kind: string;
  /** `ShowToast` 的资源语义键。 */
  textValue: string;
  /**
   * `ShowToast` 的格式化参数。
   *
   * 上游三条提示都带 `%1$s`（`onboarding_webdav_test_error` / `onboarding_webdav_restore_error` /
   * `onboarding_local_restore_error`），只传键会把错误原文丢掉，所以这里一并带出。
   */
  message: string;
}

/** 上游 `NavigateHome`。 */
export function onboardingEffectNavigateHome(): OnboardingEffect {
  return { kind: 'NavigateHome', textValue: '', message: '' };
}

/** 上游 `Finish`：首页按返回键时直接结束引导，不进入主界面。 */
export function onboardingEffectFinish(): OnboardingEffect {
  return { kind: 'Finish', textValue: '', message: '' };
}

/** 上游 `OpenBookFolderPicker`。 */
export function onboardingEffectOpenBookFolderPicker(): OnboardingEffect {
  return { kind: 'OpenBookFolderPicker', textValue: '', message: '' };
}

/** 上游 `OpenRestoreFilePicker`。 */
export function onboardingEffectOpenRestoreFilePicker(): OnboardingEffect {
  return { kind: 'OpenRestoreFilePicker', textValue: '', message: '' };
}

/** 上游 `ApplyDayNight`。 */
export function onboardingEffectApplyDayNight(): OnboardingEffect {
  return { kind: 'ApplyDayNight', textValue: '', message: '' };
}

/** 上游 `ShowToast(resId)`；本地传资源语义键，`message` 填 `%1$s` 的实参。 */
export function onboardingEffectShowToast(key: string, message: string = ''): OnboardingEffect {
  return { kind: 'ShowToast', textValue: key, message: message };
}
