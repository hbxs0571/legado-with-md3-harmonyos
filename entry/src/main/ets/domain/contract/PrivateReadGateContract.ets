/**
 * 阅读器入口私密闸门契约（状态 / Intent / Effect）。
 *
 * 逐项对齐上游 `ui/widget/components/privacy/PrivateReadGate.kt` 的
 * `PrivateReadGateUiState` + `PrivateReadGateEffect`（`PrivateReadGate.kt:52-72`）。
 *
 * 与上游的一处结构差异：上游 `PrivateReadGateUiState.isLocked` 与 `target` 是 data class 的
 * 派生属性；ArkTS 的 interface 不能带实现体，这里改成纯函数 `privateReadGateIsLocked(state)` /
 * `privateReadGateTarget(state)`，语义逐字对应上游判定式。
 */

import {
  PrivateAccessState,
  PrivateBiometricStatus,
  PrivateBookFacts,
  PrivateUnlockTarget,
  isTargetGranted,
  privateUnlockBook
} from '../model/PrivateAccess';
import { PrivateAccessSettings, defaultPrivateAccessSettings as domainDefaultPrivateAccessSettings }
  from '../model/settings/PrivateAccessSettings';

/**
 * 上游 `PrivateReadGateUiState`（`PrivateReadGate.kt:52-72`）。
 *
 * `isChecking` 初值为 true：判定期间不渲染任何内容（上游 `state.isChecking -> Box(...)`），
 * 绝不能先渲染阅读器再遮住。
 */
export interface PrivateReadGateUiState {
  isChecking: boolean;
  /** 判定目标书；空串表示「还没解析出书」。上游是 `String?`。 */
  bookUrl: string;
  facts: PrivateBookFacts;
  access: PrivateAccessState;
  settings: PrivateAccessSettings;
}

/** 上游 `PrivateBookFacts(isPrivate = false, groupMask = 0L)` 的默认值。 */
export function defaultPrivateBookFacts(): PrivateBookFacts {
  return { isPrivate: false, groupMask: 0 };
}

/** 上游 `PrivateAccessState()` 的默认值（全部未解锁、无密码、无生物识别）。 */
export function defaultPrivateAccessState(): PrivateAccessState {
  return {
    isUnlocked: false,
    hasPassword: false,
    isAppStartVerified: false,
    biometricStatus: PrivateBiometricStatus.Unavailable,
    biometricEnabled: false,
    grantedBookUrls: new Set<string>(),
    grantedGroupIds: new Set<number>(),
    isEnabled: false
  };
}

/**
 * 上游 `PrivateAccessSettings()` 的默认值。
 *
 * 直接复用领域模型的 `defaultPrivateAccessSettings()`，不在这里再抄一份默认值——
 * 两处各写一份必然漂移。
 */
export function defaultPrivateReadGateSettings(): PrivateAccessSettings {
  return domainDefaultPrivateAccessSettings();
}

/** 上游 `PrivateReadGateUiState()` 的默认值。 */
export function emptyPrivateReadGateUiState(): PrivateReadGateUiState {
  return {
    isChecking: true,
    bookUrl: '',
    facts: defaultPrivateBookFacts(),
    access: defaultPrivateAccessState(),
    settings: defaultPrivateReadGateSettings()
  };
}

/** 上游 `target: PrivateUnlockTarget? get() = bookUrl?.let(PrivateUnlockTarget::Book)`。 */
export function privateReadGateTarget(state: PrivateReadGateUiState): PrivateUnlockTarget | undefined {
  if (state.bookUrl.length === 0) {
    return undefined;
  }
  return privateUnlockBook(state.bookUrl);
}

/**
 * 上游 `isLocked` 派生属性（`PrivateReadGate.kt:67-71`）：
 * ```
 * !isChecking && bookUrl != null && facts.isPrivate &&
 * settings.verifyOnOpenBook && !access.isTargetGranted(bookUrl, facts.groupMask)
 * ```
 *
 * 注意这是**派生**的而不是一次判定的结果：解锁成功后 `access` 变化，判定自然翻假，
 * 「验证成功后自动进阅读器」不需要额外的回调管道。
 */
export function privateReadGateIsLocked(state: PrivateReadGateUiState): boolean {
  if (state.isChecking) {
    return false;
  }
  if (state.bookUrl.length === 0) {
    return false;
  }
  if (!state.facts.isPrivate) {
    return false;
  }
  if (!state.settings.verifyOnOpenBook) {
    return false;
  }
  return !isTargetGranted(state.access, state.bookUrl, state.facts.groupMask);
}

/** 上游 `PrivateReadGateIntent`：容器只有四个公开动作。 */
export type PrivateReadGateIntentKind = 'Resolve' | 'SubmitPassword' | 'OpenLocalPasswordSettings' | 'RevokeGrant';

/**
 * 上游 `PrivateReadGateIntent`。
 *
 * 上游这四个是 ViewModel 的公开方法（`resolve`/`submitPassword`/`openLocalPasswordSettings`/
 * `revokeGrant`），没有 sealed Intent 类型；本地为了与其它容器同一套派发形态，包成 Intent。
 */
export interface PrivateReadGateIntent {
  kind: PrivateReadGateIntentKind;
  /** `Resolve` 的目标书 url；空串表示「按阅读器自己的回退规则解析」。 */
  bookUrl: string;
  /** `SubmitPassword` 的密码明文。 */
  password: string;
  /** `RevokeGrant` 要撤销的书 url。 */
  revokeBookUrl: string;
}

/** 上游 `resolve(bookUrl: String?)`。 */
export function privateReadGateIntentResolve(bookUrl: string): PrivateReadGateIntent {
  return { kind: 'Resolve', bookUrl: bookUrl, password: '', revokeBookUrl: '' };
}

/** 上游 `submitPassword(password: String)`。 */
export function privateReadGateIntentSubmitPassword(password: string): PrivateReadGateIntent {
  return { kind: 'SubmitPassword', bookUrl: '', password: password, revokeBookUrl: '' };
}

/** 上游 `openLocalPasswordSettings()`。 */
export function privateReadGateIntentOpenLocalPasswordSettings(): PrivateReadGateIntent {
  return { kind: 'OpenLocalPasswordSettings', bookUrl: '', password: '', revokeBookUrl: '' };
}

/** 上游 `revokeGrant(bookUrl: String)`。 */
export function privateReadGateIntentRevokeGrant(bookUrl: string): PrivateReadGateIntent {
  return { kind: 'RevokeGrant', bookUrl: '', password: '', revokeBookUrl: bookUrl };
}

/** 上游 `PrivateReadGateEffect` 两值。 */
export type PrivateReadGateEffectKind = 'ShowMessage' | 'NavigateToLocalPasswordSettings';

/** 上游 `PrivateReadGateEffect`。 */
export interface PrivateReadGateEffect {
  kind: PrivateReadGateEffectKind;
  message: string;
}

/** 上游 `PrivateReadGateEffect.ShowMessage(message)`。 */
export function privateReadGateEffectShowMessage(message: string): PrivateReadGateEffect {
  return { kind: 'ShowMessage', message: message };
}

/** 上游 `PrivateReadGateEffect.NavigateToLocalPasswordSettings`。 */
export function privateReadGateEffectNavigateToLocalPasswordSettings(): PrivateReadGateEffect {
  return { kind: 'NavigateToLocalPasswordSettings', message: '' };
}

/** 上游 `R.string.private_unlock_password_error`（`values-zh-rCN/strings.xml:1537`）。 */
export const PRIVATE_UNLOCK_PASSWORD_ERROR: string = '密码错误';
