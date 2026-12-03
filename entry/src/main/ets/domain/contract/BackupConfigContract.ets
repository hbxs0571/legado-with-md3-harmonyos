/**
 * 备份与恢复配置页契约。
 *
 * 上游 `ui/config/backupConfig/BackupConfigContract.kt`（97 行）逐条对齐。
 * 本地差异：
 *  - `ImmutableList` 用普通数组；
 *  - 上游 `@StringRes val titleRes: Int` / `messageRes: Int` 是 Android 资源 id，
 *    本地没有这套资源编号体系，改用**资源语义键**字符串（`'backup_loading'` 这类），
 *    由界面层映射成文案——不写死中文，也不伪造一个不存在的资源 id；
 *  - `BackupSettings` 复用 `domain/model/settings/BackupSettings.ets`（字段全可选，
 *    空字面量即默认）。
 */
import { BackupSettings } from '../model/settings/BackupSettings';

/** 上游 `BackupConfigContract.kt:21-26 BackupIgnoreItem`。 */
export interface BackupIgnoreItem {
  key: string;
  title: string;
  checked: boolean;
}

/** 上游 `BackupConfigSheet`（7 支）。 */
export type BackupConfigSheetKind =
  'ChooseBackupPath' | 'ChooseBackupAndRun' | 'BackupOptions' | 'RestoreOptions' |
  'RestoreFiles' | 'IgnoreRestoreItems' | 'IgnoreBackupItems';

export interface BackupConfigSheet {
  kind: BackupConfigSheetKind;
}

export function backupConfigSheet(kind: BackupConfigSheetKind): BackupConfigSheet {
  return { kind: kind };
}

/** 上游 `BackupConfigDialog`（3 支）。 */
export type BackupConfigDialogKind = 'WebDavAuth' | 'ConfirmLocalRestoreFallback' | 'Loading';

export interface BackupConfigDialog {
  kind: BackupConfigDialogKind;
  /** `WebDavAuth` 的账号。 */
  account: string;
  /** `WebDavAuth` 的密码。 */
  password: string;
  /** `WebDavAuth` 的密码是否明文显示。 */
  passwordVisible: boolean;
  /** `ConfirmLocalRestoreFallback` 的错误说明（无错时为 undefined）。 */
  error: string | undefined;
  /**
   * `Loading` 的标题资源键。
   *
   * 上游是 `@StringRes val titleRes: Int`（Android 资源 id）。本地没有这套编号，
   * 用资源语义键承载，由界面层映射成文案。
   */
  titleResKey: string;
}

export function backupConfigDialogWebDavAuth(
  account: string, password: string, passwordVisible: boolean): BackupConfigDialog {
  return {
    kind: 'WebDavAuth',
    account: account,
    password: password,
    passwordVisible: passwordVisible,
    error: undefined,
    titleResKey: ''
  };
}

export function backupConfigDialogConfirmLocalRestoreFallback(error: string | undefined): BackupConfigDialog {
  return {
    kind: 'ConfirmLocalRestoreFallback',
    account: '',
    password: '',
    passwordVisible: false,
    error: error,
    titleResKey: ''
  };
}

export function backupConfigDialogLoading(titleResKey: string): BackupConfigDialog {
  return {
    kind: 'Loading',
    account: '',
    password: '',
    passwordVisible: false,
    error: undefined,
    titleResKey: titleResKey
  };
}

/** 上游 `BackupConfigContract.kt:9-19 BackupConfigUiState`。 */
export interface BackupConfigUiState {
  settings: BackupSettings;
  activeSheet: BackupConfigSheet | undefined;
  activeDialog: BackupConfigDialog | undefined;
  backupNames: string[];
  ignoreItems: BackupIgnoreItem[];
  backupIgnoreItems: BackupIgnoreItem[];
  dbIgnoreItems: BackupIgnoreItem[];
  backupDbIgnoreItems: BackupIgnoreItem[];
}

export function emptyBackupConfigUiState(): BackupConfigUiState {
  const emptySettings: BackupSettings = {};
  return {
    settings: emptySettings,
    activeSheet: undefined,
    activeDialog: undefined,
    backupNames: [],
    ignoreItems: [],
    backupIgnoreItems: [],
    dbIgnoreItems: [],
    backupDbIgnoreItems: []
  };
}

/** 上游 `BackupConfigIntent`（39 支）。 */
export type BackupConfigIntentKind =
  'SetWebDavUrl' | 'SetWebDavDir' | 'SetWebDavDeviceName' |
  'SetSyncBookProgress' | 'SetSyncBookProgressPlus' |
  'SetAutoCheckNewBackup' | 'SetOnlyLatestBackup' | 'SetBackupSyncMode' |
  'OpenSheet' | 'DismissSheet' |
  'OpenWebDavAuth' | 'EditWebDavAccount' | 'EditWebDavPassword' |
  'TogglePasswordVisibility' | 'SaveWebDavAuth' | 'TestWebDav' |
  'OpenIgnoreDialog' | 'ToggleIgnoreItem' | 'SaveIgnoreItems' |
  'OpenBackupIgnoreDialog' | 'ToggleBackupIgnoreItem' | 'SaveBackupIgnoreItems' |
  'ToggleDbIgnoreItem' | 'SaveDbIgnoreItems' |
  'ToggleBackupDbIgnoreItem' | 'SaveBackupDbIgnoreItems' |
  'DismissDialog' | 'SelectBackupDirectory' | 'SelectBackupAndRunDirectory' |
  'BackupDirectorySelected' | 'RequestBackup' | 'PerformBackup' |
  'RequestLocalRestore' | 'RestoreLocal' | 'RequestNetworkRestore' |
  'RestoreNetwork' | 'ConfirmLocalRestoreFallback' | 'RequestImportOldData';

export interface BackupConfigIntent {
  kind: BackupConfigIntentKind;
  /** 文本框内容、忽略项 key、备份名、路径等。 */
  textValue: string;
  /** `BackupDirectorySelected` 的 runBackup、各 `Set*` 的布尔值。 */
  boolValue: boolean;
  /** 忽略项的勾选值（与 `textValue` 的 key 配对）。 */
  checked: boolean;
  /** `PerformBackup` 的 mode。 */
  secondText: string;
  /** `OpenSheet` 用这个槽位。 */
  sheet: BackupConfigSheet | undefined;
}

function backupConfigIntent(kind: BackupConfigIntentKind): BackupConfigIntent {
  return {
    kind: kind,
    textValue: '',
    boolValue: false,
    checked: false,
    secondText: '',
    sheet: undefined
  };
}

export function backupConfigIntentSetWebDavUrl(value: string): BackupConfigIntent {
  const it = backupConfigIntent('SetWebDavUrl');
  it.textValue = value;
  return it;
}

export function backupConfigIntentSetWebDavDir(value: string): BackupConfigIntent {
  const it = backupConfigIntent('SetWebDavDir');
  it.textValue = value;
  return it;
}

export function backupConfigIntentSetWebDavDeviceName(value: string): BackupConfigIntent {
  const it = backupConfigIntent('SetWebDavDeviceName');
  it.textValue = value;
  return it;
}

export function backupConfigIntentSetSyncBookProgress(value: boolean): BackupConfigIntent {
  const it = backupConfigIntent('SetSyncBookProgress');
  it.boolValue = value;
  return it;
}

export function backupConfigIntentSetSyncBookProgressPlus(value: boolean): BackupConfigIntent {
  const it = backupConfigIntent('SetSyncBookProgressPlus');
  it.boolValue = value;
  return it;
}

export function backupConfigIntentSetAutoCheckNewBackup(value: boolean): BackupConfigIntent {
  const it = backupConfigIntent('SetAutoCheckNewBackup');
  it.boolValue = value;
  return it;
}

export function backupConfigIntentSetOnlyLatestBackup(value: boolean): BackupConfigIntent {
  const it = backupConfigIntent('SetOnlyLatestBackup');
  it.boolValue = value;
  return it;
}

export function backupConfigIntentSetBackupSyncMode(value: string): BackupConfigIntent {
  const it = backupConfigIntent('SetBackupSyncMode');
  it.textValue = value;
  return it;
}

export function backupConfigIntentOpenSheet(sheet: BackupConfigSheet): BackupConfigIntent {
  const it = backupConfigIntent('OpenSheet');
  it.sheet = sheet;
  return it;
}

export function backupConfigIntentDismissSheet(): BackupConfigIntent {
  return backupConfigIntent('DismissSheet');
}

export function backupConfigIntentOpenWebDavAuth(): BackupConfigIntent {
  return backupConfigIntent('OpenWebDavAuth');
}

export function backupConfigIntentEditWebDavAccount(value: string): BackupConfigIntent {
  const it = backupConfigIntent('EditWebDavAccount');
  it.textValue = value;
  return it;
}

export function backupConfigIntentEditWebDavPassword(value: string): BackupConfigIntent {
  const it = backupConfigIntent('EditWebDavPassword');
  it.textValue = value;
  return it;
}

export function backupConfigIntentTogglePasswordVisibility(): BackupConfigIntent {
  return backupConfigIntent('TogglePasswordVisibility');
}

export function backupConfigIntentSaveWebDavAuth(): BackupConfigIntent {
  return backupConfigIntent('SaveWebDavAuth');
}

export function backupConfigIntentTestWebDav(): BackupConfigIntent {
  return backupConfigIntent('TestWebDav');
}

export function backupConfigIntentOpenIgnoreDialog(): BackupConfigIntent {
  return backupConfigIntent('OpenIgnoreDialog');
}

export function backupConfigIntentToggleIgnoreItem(key: string, value: boolean): BackupConfigIntent {
  const it = backupConfigIntent('ToggleIgnoreItem');
  it.textValue = key;
  it.checked = value;
  return it;
}

export function backupConfigIntentSaveIgnoreItems(): BackupConfigIntent {
  return backupConfigIntent('SaveIgnoreItems');
}

export function backupConfigIntentOpenBackupIgnoreDialog(): BackupConfigIntent {
  return backupConfigIntent('OpenBackupIgnoreDialog');
}

export function backupConfigIntentToggleBackupIgnoreItem(key: string, value: boolean): BackupConfigIntent {
  const it = backupConfigIntent('ToggleBackupIgnoreItem');
  it.textValue = key;
  it.checked = value;
  return it;
}

export function backupConfigIntentSaveBackupIgnoreItems(): BackupConfigIntent {
  return backupConfigIntent('SaveBackupIgnoreItems');
}

export function backupConfigIntentToggleDbIgnoreItem(key: string, value: boolean): BackupConfigIntent {
  const it = backupConfigIntent('ToggleDbIgnoreItem');
  it.textValue = key;
  it.checked = value;
  return it;
}

export function backupConfigIntentSaveDbIgnoreItems(): BackupConfigIntent {
  return backupConfigIntent('SaveDbIgnoreItems');
}

export function backupConfigIntentToggleBackupDbIgnoreItem(key: string, value: boolean): BackupConfigIntent {
  const it = backupConfigIntent('ToggleBackupDbIgnoreItem');
  it.textValue = key;
  it.checked = value;
  return it;
}

export function backupConfigIntentSaveBackupDbIgnoreItems(): BackupConfigIntent {
  return backupConfigIntent('SaveBackupDbIgnoreItems');
}

export function backupConfigIntentDismissDialog(): BackupConfigIntent {
  return backupConfigIntent('DismissDialog');
}

export function backupConfigIntentSelectBackupDirectory(): BackupConfigIntent {
  return backupConfigIntent('SelectBackupDirectory');
}

export function backupConfigIntentSelectBackupAndRunDirectory(): BackupConfigIntent {
  return backupConfigIntent('SelectBackupAndRunDirectory');
}

export function backupConfigIntentBackupDirectorySelected(path: string, runBackup: boolean): BackupConfigIntent {
  const it = backupConfigIntent('BackupDirectorySelected');
  it.textValue = path;
  it.boolValue = runBackup;
  return it;
}

export function backupConfigIntentRequestBackup(mode: string): BackupConfigIntent {
  const it = backupConfigIntent('RequestBackup');
  it.textValue = mode;
  return it;
}

export function backupConfigIntentPerformBackup(path: string, mode: string): BackupConfigIntent {
  const it = backupConfigIntent('PerformBackup');
  it.textValue = path;
  it.secondText = mode;
  return it;
}

export function backupConfigIntentRequestLocalRestore(): BackupConfigIntent {
  return backupConfigIntent('RequestLocalRestore');
}

export function backupConfigIntentRestoreLocal(uri: string): BackupConfigIntent {
  const it = backupConfigIntent('RestoreLocal');
  it.textValue = uri;
  return it;
}

export function backupConfigIntentRequestNetworkRestore(): BackupConfigIntent {
  return backupConfigIntent('RequestNetworkRestore');
}

export function backupConfigIntentRestoreNetwork(name: string): BackupConfigIntent {
  const it = backupConfigIntent('RestoreNetwork');
  it.textValue = name;
  return it;
}

export function backupConfigIntentConfirmLocalRestoreFallback(): BackupConfigIntent {
  return backupConfigIntent('ConfirmLocalRestoreFallback');
}

export function backupConfigIntentRequestImportOldData(): BackupConfigIntent {
  return backupConfigIntent('RequestImportOldData');
}

/** 上游 `BackupConfigEffect`（6 支）。 */
export type BackupConfigEffectKind =
  'LaunchBackupDirectoryPicker' | 'LaunchBackupAndRunDirectoryPicker' |
  'LaunchRestoreFilePicker' | 'LaunchImportOldDataPicker' |
  'RequestStoragePermission' | 'ShowMessage';

export interface BackupConfigEffect {
  kind: BackupConfigEffectKind;
  /** `RequestStoragePermission` 的路径。 */
  path: string;
  /** `RequestStoragePermission` 的 mode。 */
  mode: string;
  /** `ShowMessage` 的资源语义键（上游是 `@StringRes messageRes: Int`）。 */
  messageResKey: string;
  /** `ShowMessage` 的格式化参数（上游 `argument: String?`）。 */
  argument: string | undefined;
}

export function backupConfigEffectLaunchBackupDirectoryPicker(): BackupConfigEffect {
  return {
    kind: 'LaunchBackupDirectoryPicker', path: '', mode: '', messageResKey: '', argument: undefined
  };
}

export function backupConfigEffectLaunchBackupAndRunDirectoryPicker(): BackupConfigEffect {
  return {
    kind: 'LaunchBackupAndRunDirectoryPicker', path: '', mode: '', messageResKey: '', argument: undefined
  };
}

export function backupConfigEffectLaunchRestoreFilePicker(): BackupConfigEffect {
  return { kind: 'LaunchRestoreFilePicker', path: '', mode: '', messageResKey: '', argument: undefined };
}

export function backupConfigEffectLaunchImportOldDataPicker(): BackupConfigEffect {
  return {
    kind: 'LaunchImportOldDataPicker', path: '', mode: '', messageResKey: '', argument: undefined
  };
}

export function backupConfigEffectRequestStoragePermission(path: string, mode: string): BackupConfigEffect {
  return { kind: 'RequestStoragePermission', path: path, mode: mode, messageResKey: '', argument: undefined };
}

export function backupConfigEffectShowMessage(
  messageResKey: string, argument: string | undefined): BackupConfigEffect {
  return { kind: 'ShowMessage', path: '', mode: '', messageResKey: messageResKey, argument: argument };
}
