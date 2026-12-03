/**
 * 私密配置页契约。
 *
 * 上游 `ui/config/privateConfig/PrivateConfigContract.kt`（70 行）逐条对齐。
 * `PrivateBiometricStatus` / `PrivateUnlockScope` / `PrivateAccessSettings`
 * 全部复用 `domain/model/` 下已有的同名类型——上游也是从 `domain.model` 直接引用，
 * 这里不能另造一套同形接口（ArkTS 名义类型，两套同形接口不能互赋）。
 */
import { PrivateBiometricStatus, PrivateUnlockScope } from '../model/PrivateAccess';
import { PrivateAccessSettings, defaultPrivateAccessSettings } from '../model/settings/PrivateAccessSettings';

/** 上游 `PrivateConfigContract.kt:8-21 PrivateConfigUiState`。 */
export interface PrivateConfigUiState {
  hasLocalPassword: boolean;
  biometricEnabled: boolean;
  biometricStatus: PrivateBiometricStatus;
  settings: PrivateAccessSettings;
  firebaseEnable: boolean;
  showPasswordDialog: boolean;
  isBatteryIgnored: boolean;
}

/**
 * 上游 `biometricSupported get() = biometricStatus == PrivateBiometricStatus.Available`。
 *
 * 设备具备加密绑定的生物识别能力时才允许开启快捷解锁——写成派生函数，
 * 不另存一个布尔，避免 status 变了而它没跟着变。
 */
export function privateConfigBiometricSupported(state: PrivateConfigUiState): boolean {
  return state.biometricStatus === PrivateBiometricStatus.Available;
}

export function emptyPrivateConfigUiState(): PrivateConfigUiState {
  return {
    hasLocalPassword: false,
    biometricEnabled: false,
    biometricStatus: PrivateBiometricStatus.Unavailable,
    settings: defaultPrivateAccessSettings(),
    firebaseEnable: true,
    showPasswordDialog: false,
    isBatteryIgnored: false
  };
}

/** 上游 `PrivateConfigIntent`（15 支）。 */
export type PrivateConfigIntentKind =
  'RefreshBatteryStatus' | 'ShowPasswordDialog' | 'DismissPasswordDialog' | 'SavePassword' |
  'SetBiometricShortcutEnabled' | 'StoreBiometricEnvelope' | 'SetPrivateEnabled' |
  'SetVerifyOnEnterGroup' | 'SetVerifyOnOpenBook' | 'SetVerifyOnAppStart' |
  'SetUnlockScope' | 'SetBackgroundGraceSeconds' | 'RequestNotificationPermission' |
  'RequestBatteryPermission' | 'SetFirebaseEnabled';

export interface PrivateConfigIntent {
  kind: PrivateConfigIntentKind;
  textValue: string;
  /** `SavePassword` 的旧密码（只有已设过本地密码时才参与校验）。 */
  secondText: string;
  boolValue: boolean;
  numberValue: number;
  scope: PrivateUnlockScope | undefined;
}

function privateConfigIntent(kind: PrivateConfigIntentKind): PrivateConfigIntent {
  return {
    kind: kind,
    textValue: '',
    secondText: '',
    boolValue: false,
    numberValue: 0,
    scope: undefined
  };
}

export function privateConfigIntentRefreshBatteryStatus(): PrivateConfigIntent {
  return privateConfigIntent('RefreshBatteryStatus');
}

export function privateConfigIntentShowPasswordDialog(): PrivateConfigIntent {
  return privateConfigIntent('ShowPasswordDialog');
}

export function privateConfigIntentDismissPasswordDialog(): PrivateConfigIntent {
  return privateConfigIntent('DismissPasswordDialog');
}

/**
 * 上游 `SavePassword(password, currentPassword = "")`。
 *
 * 改密码必须先证明知道旧密码：本地密码是私密内容的唯一凭据，拿到一台已解锁手机的人
 * 若能直接把它改成自己的，私密保险箱就等于没锁。
 */
export function privateConfigIntentSavePassword(password: string, currentPassword: string): PrivateConfigIntent {
  const it = privateConfigIntent('SavePassword');
  it.textValue = password;
  it.secondText = currentPassword;
  return it;
}

export function privateConfigIntentSetBiometricShortcutEnabled(enabled: boolean): PrivateConfigIntent {
  const it = privateConfigIntent('SetBiometricShortcutEnabled');
  it.boolValue = enabled;
  return it;
}

/** 生物认证通过、信封封装完成后回传；由 gateway 决定落盘与开关状态。 */
export function privateConfigIntentStoreBiometricEnvelope(ciphertext: string, iv: string): PrivateConfigIntent {
  const it = privateConfigIntent('StoreBiometricEnvelope');
  it.textValue = ciphertext;
  it.secondText = iv;
  return it;
}

/** 私密功能总开关：关掉即整体休眠（不验证、不脱敏），密码与标记都留着。 */
export function privateConfigIntentSetPrivateEnabled(enabled: boolean): PrivateConfigIntent {
  const it = privateConfigIntent('SetPrivateEnabled');
  it.boolValue = enabled;
  return it;
}

export function privateConfigIntentSetVerifyOnEnterGroup(enabled: boolean): PrivateConfigIntent {
  const it = privateConfigIntent('SetVerifyOnEnterGroup');
  it.boolValue = enabled;
  return it;
}

export function privateConfigIntentSetVerifyOnOpenBook(enabled: boolean): PrivateConfigIntent {
  const it = privateConfigIntent('SetVerifyOnOpenBook');
  it.boolValue = enabled;
  return it;
}

export function privateConfigIntentSetVerifyOnAppStart(enabled: boolean): PrivateConfigIntent {
  const it = privateConfigIntent('SetVerifyOnAppStart');
  it.boolValue = enabled;
  return it;
}

export function privateConfigIntentSetUnlockScope(scope: PrivateUnlockScope): PrivateConfigIntent {
  const it = privateConfigIntent('SetUnlockScope');
  it.scope = scope;
  return it;
}

/** 「离开应用前有效」频率下的宽限期（秒），0 = 离开即失效。 */
export function privateConfigIntentSetBackgroundGraceSeconds(seconds: number): PrivateConfigIntent {
  const it = privateConfigIntent('SetBackgroundGraceSeconds');
  it.numberValue = seconds;
  return it;
}

export function privateConfigIntentRequestNotificationPermission(): PrivateConfigIntent {
  return privateConfigIntent('RequestNotificationPermission');
}

export function privateConfigIntentRequestBatteryPermission(): PrivateConfigIntent {
  return privateConfigIntent('RequestBatteryPermission');
}

export function privateConfigIntentSetFirebaseEnabled(enabled: boolean): PrivateConfigIntent {
  const it = privateConfigIntent('SetFirebaseEnabled');
  it.boolValue = enabled;
  return it;
}

/** 上游 `PrivateConfigEffect`（4 支）。 */
export type PrivateConfigEffectKind =
  'ShowMessage' | 'RequestNotificationPermission' | 'RequestBatteryPermission' |
  'RequestBiometricEnvelope';

export interface PrivateConfigEffect {
  kind: PrivateConfigEffectKind;
  message: string;
}

export function privateConfigEffectShowMessage(message: string): PrivateConfigEffect {
  return { kind: 'ShowMessage', message: message };
}

export function privateConfigEffectRequestNotificationPermission(): PrivateConfigEffect {
  return { kind: 'RequestNotificationPermission', message: '' };
}

export function privateConfigEffectRequestBatteryPermission(): PrivateConfigEffect {
  return { kind: 'RequestBatteryPermission', message: '' };
}

/**
 * 开启生物快捷需要先过一次真实认证（auth-per-use 密钥加密也要认证），
 * 由宿主弹系统验证并回传信封。
 */
export function privateConfigEffectRequestBiometricEnvelope(): PrivateConfigEffect {
  return { kind: 'RequestBiometricEnvelope', message: '' };
}
