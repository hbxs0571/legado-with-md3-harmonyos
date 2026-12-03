import userAuth from '@ohos.userIAM.userAuth';
import { util } from '@kit.ArkTS';
import {
  PrivateCipherSession,
  PrivateSealedEnvelope,
  decryptPassword,
  isBiometricCryptoSupported,
  openDecryptSession,
  openEncryptSession,
  resetSecretKey,
  sealPassword
} from './PrivatePasswordCipher';

/**
 * 系统生物验证弹框的宿主封装，对应上游
 * `help/security/BiometricEnvelopeWriter.kt` 与 `help/security/BiometricUnlockLauncher.kt`。
 *
 * 上游是两个 object（写入侧 / 读取侧），本地合并成一个文件但保留两个类，
 * 因为两侧的失败语义不同：
 * - 写入侧失败一律不改开关（宁可不开启，也不留「开关亮着、信封是空的」）；
 * - 读取侧失败要区分「密钥被生物特征变更作废」与「环境不可用」——前者必须清掉凭据，
 *   后者不能。
 *
 * 只做两件事：探测设备能力，以及在拿到 authToken 的前提下完成信封的封装 / 解封。
 * 校验与解锁仍然由 `PrivateAccessGateway` 用密码完成，生物路径不会绕过密码。
 *
 * 与上游的平台差异（能力边界，不是简化）：
 * 1. 上游 `BiometricPrompt` 直接把 `Cipher` 当 `CryptoObject` 传进去，回调里拿到
 *    「已认证的 cipher」；鸿蒙的等价物是「已认证的 HUKS 会话」——认证用的是
 *    initSession 返回的 challenge，认证成功后 `UserAuthResult.token` 就是 HUKS
 *    需要的 `HUKS_TAG_AUTH_TOKEN`。所以本地把 challenge 与 session 一起传下去。
 * 2. 上游只允许 BIOMETRIC_STRONG；鸿蒙用 `AuthTrustLevel.ATL2`（生物识别达到
 *    Class 3 的门槛）+ 只列 FACE / FINGERPRINT，不允许 PIN——锁屏凭据回退由应用内密码承担。
 * 3. 上游 `BiometricPrompt` 的负向按钮（"使用密码"）由 `ERROR_NEGATIVE_BUTTON` 表达；
 *    鸿蒙的验证组件没有独立负向按钮，`CANCELED`（12500003）与
 *    `CANCELED_FROM_WIDGET`（12500011）都按「用户放弃」处理，回退到应用内密码。
 */

/** 生物识别能力状态，与 `domain/model/PrivateAccess.ets` 的枚举一一对应。 */
export type BiometricCapability = 'Available' | 'NotEnrolled' | 'NoHardware' | 'Unavailable'
  | 'UnsupportedSystem';

/**
 * 探测设备生物识别能力。
 *
 * 上游 `detectStatus` 走 `BiometricManager.canAuthenticate(BIOMETRIC_STRONG)` 并映射
 * 五个错误码；鸿蒙 `userAuth.getAvailableStatus` 抛的码映射如下：
 * - `12500010 NOT_ENROLLED` → NotEnrolled（有硬件但没录）
 * - `12500005 TYPE_NOT_SUPPORT` → NoHardware（无硬件）
 * - `12500006 TRUST_LEVEL_NOT_SUPPORT` → Unavailable（有硬件但达不到 ATL2）
 * - 其余 → Unavailable
 *
 * 「没设过本地密码」那一档不在这里判定：上游 `NOT_SET_PASSWORD` 由
 * `PrivateAccessRepository.detectBiometricStatus` 在调本函数前先查 hasPassword 得出，
 * 本地保持同一条分工（能力探测只回答「设备行不行」）。
 */
export function detectBiometricCapability(): BiometricCapability {
  if (!isBiometricCryptoSupported()) {
    return 'UnsupportedSystem';
  }
  try {
    userAuth.getAvailableStatus(userAuth.UserAuthType.FACE, userAuth.AuthTrustLevel.ATL2);
    return 'Available';
  } catch (error) {
    const code = readErrorCode(error);
    if (code === 12500010) {
      return 'NotEnrolled';
    }
    if (code === 12500005) {
      return 'NoHardware';
    }
    return 'Unavailable';
  }
}

/** 从 BusinessError 里取数字错误码；取不到返回 -1。 */
function readErrorCode(error: Object | undefined): number {
  if (error === undefined) {
    return -1;
  }
  const code = (error as Record<string, Object>)['code'];
  return typeof code === 'number' ? code : -1;
}

/** 系统验证的三个终局：成功（带 token）、用户放弃、真正的错误。 */
export type BiometricAuthOutcomeKind = 'Success' | 'Canceled' | 'Error';

export interface BiometricAuthSuccess {
  readonly kind: 'Success';
  readonly token: Uint8Array;
}

export interface BiometricAuthCanceled {
  readonly kind: 'Canceled';
}

export interface BiometricAuthError {
  readonly kind: 'Error';
  readonly message: string;
}

export type BiometricAuthOutcome = BiometricAuthSuccess | BiometricAuthCanceled
  | BiometricAuthError;

/**
 * 用给定 challenge 发起一次系统生物验证。
 *
 * 每个 `UserAuthInstance` 只能用一次（上游 `BiometricPrompt` 也是），所以每次都新建。
 * 结果通过 Promise 返回而不是回调：调用方在 `await` 之后紧接着要拿 token 去 updateSession，
 * 中间隔一层回调只会让「会话句柄在哪个作用域里有效」变得含糊。
 */
export function authenticateWithChallenge(challenge: Uint8Array,
  title: string): Promise<BiometricAuthOutcome> {
  return new Promise<BiometricAuthOutcome>((resolve: (value: BiometricAuthOutcome) => void) => {
    let settled = false;
    const settle = (outcome: BiometricAuthOutcome): void => {
      if (settled) {
        return;
      }
      settled = true;
      resolve(outcome);
    };
    try {
      const authParam: userAuth.AuthParam = {
        challenge: challenge,
        authType: [userAuth.UserAuthType.FACE, userAuth.UserAuthType.FINGERPRINT],
        authTrustLevel: userAuth.AuthTrustLevel.ATL2
      };
      const widgetParam: userAuth.WidgetParam = { title: title };
      const instance = userAuth.getUserAuthInstance(authParam, widgetParam);
      instance.on('result', {
        onResult: (result: userAuth.UserAuthResult) => {
          if (result.result === userAuth.UserAuthResultCode.SUCCESS) {
            const token = result.token;
            if (token === undefined || token.length === 0) {
              // 认证成功但没给 token：HUKS 的 auth-per-use 会话用不了，按错误处理，
              // 让调用方回退到密码输入，而不是拿一个空 token 去撞 updateSession。
              settle({ kind: 'Error', message: '认证成功但未返回 token' });
              return;
            }
            settle({ kind: 'Success', token: token });
            return;
          }
          if (result.result === userAuth.UserAuthResultCode.CANCELED ||
            result.result === userAuth.UserAuthResultCode.CANCELED_FROM_WIDGET) {
            settle({ kind: 'Canceled' });
            return;
          }
          settle({ kind: 'Error', message: authResultMessage(result.result) });
        }
      });
      instance.start();
    } catch (error) {
      settle({ kind: 'Error', message: error instanceof Error ? error.message : '生物识别不可用' });
    }
  });
}

/** 把 `UserAuthResultCode` 翻成给人看的中文，与上游 `errString` 的角色一致。 */
function authResultMessage(code: number): string {
  if (code === userAuth.UserAuthResultCode.FAIL) {
    return '生物识别未通过';
  }
  if (code === userAuth.UserAuthResultCode.TIMEOUT) {
    return '生物识别超时';
  }
  if (code === userAuth.UserAuthResultCode.LOCKED) {
    return '生物识别已被锁定，请稍后再试或改用密码';
  }
  if (code === userAuth.UserAuthResultCode.BUSY) {
    return '生物识别正忙，请稍后再试';
  }
  return `生物识别失败（${code}）`;
}

/* ------------------------------------------------------------------ *
 * 写入侧：开启生物快捷
 * ------------------------------------------------------------------ */

/** 开启生物快捷的结果。 */
export type SealEnvelopeOutcomeKind = 'Sealed' | 'Canceled' | 'Error';

export interface SealEnvelopeSealed {
  readonly kind: 'Sealed';
  readonly envelope: PrivateSealedEnvelope;
}

export interface SealEnvelopeCanceled {
  readonly kind: 'Canceled';
}

export interface SealEnvelopeError {
  readonly kind: 'Error';
  readonly message: string;
}

export type SealEnvelopeOutcome = SealEnvelopeSealed | SealEnvelopeCanceled | SealEnvelopeError;

/**
 * 「开启生物快捷」的写入侧：用 auth-per-use 密钥加密本地密码，产出信封。
 *
 * 加密同样需要一次认证——CryptoObject 流程里 ENCRYPT_MODE 的 cipher 也要交给认证，
 * 认证通过后 doFinal 才成立。所以开启开关是一次真实的生物验证动作，
 * 而不是「写个空信封把开关点亮」。
 *
 * 职责边界照抄上游：本组件只做「认证 + 产出信封」，不落盘、不改开关。
 * 落盘与开关状态由 `PrivateAccessGateway.storeBiometricEnvelope` 决定，
 * 这样「信封是否真的写成功」才有唯一的事实来源。
 *
 * @param password 本地密码明文（上游从 `LocalPreferencesKeys.PASSWORD` 读）
 */
export async function sealPasswordEnvelope(password: string, title: string,
  subtitle: string | undefined): Promise<SealEnvelopeOutcome> {
  if (!isBiometricCryptoSupported()) {
    return { kind: 'Error', message: '当前系统不支持生物加密解锁' };
  }
  if (password.length === 0) {
    // 没有本地密码就无从封装：生物快捷本来就只是「免手输密码」。
    return { kind: 'Error', message: '尚未设置本地密码' };
  }
  const opened = await openEncryptSession();
  if (opened.kind === 'KeyInvalidated') {
    // 加密侧自愈已在 openEncryptSession 内做过一次重建，仍失败说明密钥环境异常。
    return { kind: 'Error', message: '密钥不可用，请重试' };
  }
  if (opened.kind === 'Unavailable') {
    return { kind: 'Error', message: '生物加密不可用' };
  }
  const session: PrivateCipherSession = opened.session;
  const auth = await authenticateWithChallenge(session.challenge,
    subtitle === undefined || subtitle.length === 0 ? title : `${title}\n${subtitle}`);
  if (auth.kind === 'Canceled') {
    return { kind: 'Canceled' };
  }
  if (auth.kind === 'Error') {
    return { kind: 'Error', message: auth.message };
  }
  const envelope = await sealPassword(session, auth.token, password);
  if (envelope === undefined) {
    return { kind: 'Error', message: '封装密码失败' };
  }
  return { kind: 'Sealed', envelope: envelope };
}

/* ------------------------------------------------------------------ *
 * 读取侧：用生物快捷解锁
 * ------------------------------------------------------------------ */

/** 用生物快捷解锁的结果。 */
export type UnlockByBiometricOutcomeKind = 'Password' | 'Fallback' | 'Canceled' | 'Error';

export interface UnlockByBiometricPassword {
  readonly kind: 'Password';
  readonly password: string;
}

export interface UnlockByBiometricFallback {
  readonly kind: 'Fallback';
  /** 需要清掉已失效信封时为 true（密钥被生物特征变更作废）。 */
  readonly credentialCleared: boolean;
}

export interface UnlockByBiometricCanceled {
  readonly kind: 'Canceled';
}

export interface UnlockByBiometricError {
  readonly kind: 'Error';
  readonly message: string;
}

export type UnlockByBiometricOutcome = UnlockByBiometricPassword | UnlockByBiometricFallback
  | UnlockByBiometricCanceled | UnlockByBiometricError;

/**
 * 发起验证并解出密码。
 *
 * @param ciphertext 信封密文（Base64，`cipher ‖ tag`）
 * @param iv 信封 iv（Base64）
 *
 * 失败语义照抄上游 `BiometricUnlockLauncher.launch`：
 * - 信封或 iv 为空 → Fallback（不是错误：只是没开过）
 * - 密钥被作废 → 清凭据 + Fallback（`credentialCleared: true`，调用方据此关掉开关）
 * - 环境不可用 → Fallback
 * - 用户放弃 → Canceled（上游区分 `ERROR_USER_CANCELED` 与 `ERROR_CANCELED`，
 *   前者是「明确放弃」，后者是「系统取消，不是用户放弃」；鸿蒙侧两者都按放弃处理，
 *   并在注释里写明这一档合并——启动门槛上「转个屏就退出应用」不可接受，
 *   但本地没有旋转销毁 Activity 这回事，所以合并不会带来该风险）
 * - 真正的错误（次数锁定等）→ Error
 */
export async function unlockByBiometric(ciphertext: string, iv: string, title: string,
  subtitle: string | undefined): Promise<UnlockByBiometricOutcome> {
  if (ciphertext.length === 0 || iv.length === 0) {
    return { kind: 'Fallback', credentialCleared: false };
  }
  if (!isBiometricCryptoSupported()) {
    return { kind: 'Fallback', credentialCleared: false };
  }
  const opened = await openDecryptSession(iv);
  if (opened.kind === 'KeyInvalidated') {
    // 密钥被「新增/变更指纹」永久作废：信封已经解不开，重建密钥也救不回来。
    // 不清掉的话开关会一直显示「已开启」，而每次解锁都在这里静默回退。
    await resetSecretKey();
    return { kind: 'Fallback', credentialCleared: true };
  }
  if (opened.kind === 'Unavailable') {
    return { kind: 'Fallback', credentialCleared: false };
  }
  const session: PrivateCipherSession = opened.session;
  const auth = await authenticateWithChallenge(session.challenge,
    subtitle === undefined || subtitle.length === 0 ? title : `${title}\n${subtitle}`);
  if (auth.kind === 'Canceled') {
    return { kind: 'Canceled' };
  }
  if (auth.kind === 'Error') {
    return { kind: 'Error', message: auth.message };
  }
  const password = await decryptPassword(session, auth.token, ciphertext);
  if (password === undefined || password.length === 0) {
    return { kind: 'Fallback', credentialCleared: false };
  }
  return { kind: 'Password', password: password };
}

/** 供外部在设置页展示用：把 Base64 信封长度折算成「有没有信封」。 */
export function hasEnvelopeContent(ciphertext: string, iv: string): boolean {
  return ciphertext.length > 0 && iv.length > 0;
}

/** 把字节数组转 Base64（上游 `BiometricEnvelopeWriter` 不导出，这里留给测试用）。 */
export function toBase64(bytes: Uint8Array): string {
  return new util.Base64Helper().encodeToStringSync(bytes);
}
