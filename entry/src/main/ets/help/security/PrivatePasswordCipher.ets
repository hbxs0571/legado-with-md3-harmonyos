import { huks } from '@kit.UniversalKeystoreKit';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { util } from '@kit.ArkTS';

/**
 * 私密内容解锁的密码学工具，对应上游 `help/security/PrivatePasswordCipher.kt`。
 *
 * 上游的设计要点，逐条在本地成立：
 * - 本地密码是唯一权威凭据，这里只额外保存「校验值」而非密码本身；
 * - 校验值走 PBKDF2-HMAC-SHA256 + 随机 salt，杜绝明文比对；
 * - 生物快捷解锁不是「回调返回成功就解锁」，而是用安全环境里
 *   「每次使用都需生物验证」的密钥把密码封装成信封；只有系统验证拿着
 *   HUKS 会话的 challenge 换到 authToken，信封才解得出密码。回调被伪造也拿不到密钥。
 *
 * 与上游的平台差异（每条都是能力边界，不是简化）：
 * 1. 上游用 AndroidKeyStore + `setUserAuthenticationParameters(0, AUTH_BIOMETRIC_STRONG)`
 *    生成 auth-per-use 密钥；鸿蒙的等价物是 HUKS 的
 *    `HUKS_TAG_AUTH_TIMEOUT=0` + `HUKS_TAG_USER_AUTH_TYPE` + `HUKS_TAG_CHALLENGE_TYPE=NORMAL`。
 * 2. 上游的 `Cipher` 是可复用对象；HUKS 的等价物是「一次 initSession 得到的会话句柄」，
 *    认证拿到的 token 必须回传给 updateSession / finishSession。所以本文件导出的是
 *    `PrivateCipherSession`（handle + challenge + iv）而不是 Cipher。
 * 3. 上游 `doFinal` 把 GCM tag 追加在密文尾部；HUKS 的 tag 由 finishSession 的
 *    `HUKS_TAG_AE_TAG` 单独返回，这里手工拼接成 `cipher ‖ tag`，与上游落盘格式等价。
 *
 * 官方约束（developer.android.com/identity/sign-in/biometric-auth 同义）：
 * 时间有效期密钥不能与 CryptoObject 同时使用，允许锁屏凭据回退时也不能用 CryptoObject。
 * 因此这里只接受「每次使用验证」的密钥，锁屏凭据回退由应用内密码承担。
 */

/** HUKS 密钥别名，与上游 `KEY_ALIAS` 同名（换设备不冲突，各设备独立生成）。 */
export const PRIVATE_KEY_ALIAS: string = 'legado_private_vault';

/** GCM 的 IV 长度，与上游 `IV_LENGTH_BYTES` 一致。 */
const PRIVATE_IV_LENGTH_BYTES: number = 12;

/** GCM 的 tag 长度（128 位），与上游 `GCM_TAG_BITS` 一致。 */
const PRIVATE_GCM_TAG_LENGTH_BYTES: number = 16;

/** PBKDF2 迭代次数，照抄上游 `PBKDF2_ITERATIONS`。 */
const PRIVATE_PBKDF2_ITERATIONS: number = 210000;

/** PBKDF2 派生长度（256 位），照抄上游 `PBKDF2_KEY_BITS`。 */
const PRIVATE_PBKDF2_KEY_BITS: number = 256;

/** salt 长度，照抄上游 `SALT_LENGTH_BYTES`。 */
const PRIVATE_SALT_LENGTH_BYTES: number = 16;

/**
 * 设备是否支持「每次使用都要生物验证」的密钥。
 *
 * 上游按 `Build.VERSION.SDK_INT >= R` 判定；鸿蒙侧看 HUKS 的 Extension syscap
 * （认证相关 tag 全部标注在 `SystemCapability.Security.Huks.Extension` 上）。
 * 基线 26.0.0 恒为 true，但仍如实探测——能力不可用时调用方要把状态标成
 * `UnsupportedSystem` 并回退到手输密码，不能假装支持。
 */
export function isBiometricCryptoSupported(): boolean {
  return canIUse('SystemCapability.Security.Huks.Extension');
}

/** 生成 16 字节 salt，Base64 编码后落盘（与上游 `generateSalt` 同口径）。 */
export function generateSalt(): string {
  const salt = cryptoFramework.createRandom().generateRandomSync(PRIVATE_SALT_LENGTH_BYTES).data;
  return encodeBase64(salt);
}

/**
 * 由密码与 salt 派生校验值；salt 非法或算法缺失时返回 undefined，由调用方按失败处理。
 * 与上游 `deriveVerifier` 同口径：同样的 password + salt 必然得到同样的 Base64 校验值。
 */
export function deriveVerifier(password: string, salt: string): string | undefined {
  const saltBytes = decodeBase64(salt);
  if (saltBytes === undefined) {
    return undefined;
  }
  try {
    const kdf = cryptoFramework.createKdf('PBKDF2|SHA256');
    const spec: cryptoFramework.PBKDF2Spec = {
      algName: 'PBKDF2',
      password: password,
      salt: saltBytes,
      iterations: PRIVATE_PBKDF2_ITERATIONS,
      keySize: PRIVATE_PBKDF2_KEY_BITS / 8
    };
    const secret = kdf.generateSecretSync(spec);
    return encodeBase64(secret.data);
  } catch (error) {
    return undefined;
  }
}

/**
 * 定长比较，避免按字节提前 return 造成的时间差。
 * 上游用 `MessageDigest.isEqual`，这里自己实现同一个语义。
 */
function constantTimeEquals(left: Uint8Array, right: Uint8Array): boolean {
  let diff = left.length === right.length ? 0 : 1;
  const limit = Math.min(left.length, right.length);
  for (let index = 0; index < limit; index += 1) {
    diff |= (left[index] ?? 0) ^ (right[index] ?? 0);
  }
  return diff === 0;
}

/** 校验密码。salt 或校验值为空一律 false，不区分「没设」与「不对」，避免泄露状态。 */
export function verifyPasswordVerifier(password: string, salt: string, verifier: string): boolean {
  if (salt.length === 0 || verifier.length === 0) {
    return false;
  }
  const expected = decodeBase64(verifier);
  if (expected === undefined) {
    return false;
  }
  const derived = deriveVerifier(password, salt);
  if (derived === undefined) {
    return false;
  }
  const actual = decodeBase64(derived);
  if (actual === undefined) {
    return false;
  }
  return constantTimeEquals(expected, actual);
}

/* ------------------------------------------------------------------ *
 * HUKS 密钥与 GCM 会话
 * ------------------------------------------------------------------ */

/** 生成密钥与加解密共用的基础属性：AES-256 + GCM + 无填充。 */
function baseProperties(): huks.HuksParam[] {
  const algorithm: huks.HuksParam = {
    tag: huks.HuksTag.HUKS_TAG_ALGORITHM,
    value: huks.HuksKeyAlg.HUKS_ALG_AES
  };
  const keySize: huks.HuksParam = {
    tag: huks.HuksTag.HUKS_TAG_KEY_SIZE,
    value: huks.HuksKeySize.HUKS_AES_KEY_SIZE_256
  };
  const blockMode: huks.HuksParam = {
    tag: huks.HuksTag.HUKS_TAG_BLOCK_MODE,
    value: huks.HuksCipherMode.HUKS_MODE_GCM
  };
  const padding: huks.HuksParam = {
    tag: huks.HuksTag.HUKS_TAG_PADDING,
    value: huks.HuksKeyPadding.HUKS_PADDING_NONE
  };
  return [algorithm, keySize, blockMode, padding];
}

/** 拼属性数组：基础四项 + 调用方追加项。 */
function withExtra(extra: huks.HuksParam[]): huks.HuksParam[] {
  const params: huks.HuksParam[] = baseProperties();
  extra.forEach((param: huks.HuksParam) => {
    params.push(param);
  });
  return params;
}

/** 生成 n 字节密码学随机数。 */
function randomBytes(length: number): Uint8Array {
  return cryptoFramework.createRandom().generateRandomSync(length).data;
}

/** 拼接任意段字节。 */
function concatBytes(parts: Uint8Array[]): Uint8Array {
  let total: number = 0;
  parts.forEach((part: Uint8Array) => {
    total += part.length;
  });
  const out = new Uint8Array(total);
  let offset: number = 0;
  parts.forEach((part: Uint8Array) => {
    out.set(part, offset);
    offset += part.length;
  });
  return out;
}

/** 从 `HuksReturnResult.properties` 里取某个 tag 的字节值。 */
function findBytesParam(params: huks.HuksParam[] | undefined, tag: huks.HuksTag): Uint8Array {
  if (params === undefined) {
    return new Uint8Array(0);
  }
  for (let index = 0; index < params.length; index += 1) {
    const param = params[index];
    if (param !== undefined && param.tag === tag) {
      const value = param.value;
      if (value instanceof Uint8Array) {
        return value;
      }
    }
  }
  return new Uint8Array(0);
}

function encodeBase64(bytes: Uint8Array): string {
  return new util.Base64Helper().encodeToStringSync(bytes);
}

function decodeBase64(text: string): Uint8Array | undefined {
  try {
    return new util.Base64Helper().decodeSync(text);
  } catch (error) {
    return undefined;
  }
}

/** 用途参数：一个 HuksParam 只能承载一个 tag，加密与解密各写一条。 */
function purposeParam(purpose: huks.HuksKeyPurpose): huks.HuksParam {
  return { tag: huks.HuksTag.HUKS_TAG_PURPOSE, value: purpose };
}

/** nonce（GCM 的 IV）参数。 */
function nonceParam(iv: Uint8Array): huks.HuksParam {
  return { tag: huks.HuksTag.HUKS_TAG_NONCE, value: iv };
}

/** AE tag 参数（只在解密侧作入参）。 */
function aeTagParam(tag: Uint8Array): huks.HuksParam {
  return { tag: huks.HuksTag.HUKS_TAG_AE_TAG, value: tag };
}

/**
 * 认证相关属性：与上游 `setUserAuthenticationParameters(0, AUTH_BIOMETRIC_STRONG)`
 * + `setInvalidatedByBiometricEnrollment(true)` 逐条对应。
 *
 * - `HUKS_TAG_AUTH_TIMEOUT = 0`：每次使用都要验证（0 表示 auth-per-use）；
 * - `HUKS_TAG_USER_AUTH_TYPE`：只允许指纹与人脸，不允许 PIN——锁屏凭据回退由应用内密码承担；
 * - `HUKS_TAG_KEY_AUTH_ACCESS_TYPE = HUKS_AUTH_ACCESS_INVALID_NEW_BIO_ENROLL`：
 *   新增/变更生物特征即失效，与上游 `setInvalidatedByBiometricEnrollment(true)` 同义；
 * - `HUKS_TAG_CHALLENGE_TYPE = HUKS_CHALLENGE_TYPE_NORMAL`：challenge 由 HUKS 生成并随
 *   initSession 返回，调用方拿它去 userAuth 认证换 authToken。
 */
function authKeyProperties(): huks.HuksParam[] {
  const userAuthType: huks.HuksParam = {
    tag: huks.HuksTag.HUKS_TAG_USER_AUTH_TYPE,
    value: huks.HuksUserAuthType.HUKS_USER_AUTH_TYPE_FINGERPRINT |
      huks.HuksUserAuthType.HUKS_USER_AUTH_TYPE_FACE
  };
  const authTimeout: huks.HuksParam = {
    tag: huks.HuksTag.HUKS_TAG_AUTH_TIMEOUT,
    value: 0
  };
  const authAccessType: huks.HuksParam = {
    tag: huks.HuksTag.HUKS_TAG_KEY_AUTH_ACCESS_TYPE,
    value: huks.HuksAuthAccessType.HUKS_AUTH_ACCESS_INVALID_NEW_BIO_ENROLL
  };
  const challengeType: huks.HuksParam = {
    tag: huks.HuksTag.HUKS_TAG_CHALLENGE_TYPE,
    value: huks.HuksChallengeType.HUKS_CHALLENGE_TYPE_NORMAL
  };
  return [userAuthType, authTimeout, authAccessType, challengeType];
}

/**
 * 确保 HUKS 里存在那把 auth-per-use 的 AES-256-GCM 密钥。
 * 用模块级 Promise 缓存，避免并发首次调用时生成两把同名密钥（HUKS 会拒绝重复生成）。
 *
 * 上游 `getOrCreateSecretKey` 在 `getKey` 抛 `UnrecoverableKeyException`（密钥被指纹变更
 * 作废时部分机型在这一步暴露）时会先 `deleteEntry` 再重建；本地 `hasKeyItem` 不抛这类错误，
 * 但同样保留「已存在即复用、不存在才生成」的语义——作废判定交给 initSession 的错误码。
 */
let privateKeyReady: Promise<boolean> | undefined = undefined;

function ensureSecretKey(): Promise<boolean> {
  if (privateKeyReady === undefined) {
    privateKeyReady = createKeyIfAbsent();
  }
  return privateKeyReady;
}

async function createKeyIfAbsent(): Promise<boolean> {
  try {
    const empty: huks.HuksOptions = { properties: [] };
    const exists: boolean = await huks.hasKeyItem(PRIVATE_KEY_ALIAS, empty);
    if (exists) {
      return true;
    }
    const purposeEncrypt = purposeParam(huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_ENCRYPT);
    const purposeDecrypt = purposeParam(huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_DECRYPT);
    const properties: huks.HuksParam[] = withExtra([purposeEncrypt, purposeDecrypt]);
    authKeyProperties().forEach((param: huks.HuksParam) => {
      properties.push(param);
    });
    const options: huks.HuksOptions = { properties: properties };
    await huks.generateKeyItem(PRIVATE_KEY_ALIAS, options);
    return true;
  } catch (error) {
    console.error(`[PrivateCipher] 生成私密密钥失败：${error instanceof Error ? error.message : error}`);
    privateKeyReady = undefined;
    return false;
  }
}

/**
 * 删掉 HUKS 里的私密密钥。
 *
 * 上游 `resetSecretKey` 的用途：密钥被「新增/变更指纹」永久作废后只能删掉重建，
 * 并要求用户重新输一次密码重建信封。加密侧可以自愈（重建不会让任何已有数据变得不可读），
 * 解密侧不能（已落盘的信封是用旧密钥封的）。
 */
export async function resetSecretKey(): Promise<void> {
  privateKeyReady = undefined;
  try {
    const empty: huks.HuksOptions = { properties: [] };
    const exists: boolean = await huks.hasKeyItem(PRIVATE_KEY_ALIAS, empty);
    if (exists) {
      await huks.deleteKeyItem(PRIVATE_KEY_ALIAS, empty);
    }
  } catch (error) {
    console.error(`[PrivateCipher] 删除私密密钥失败：${error instanceof Error ? error.message : error}`);
  }
}

/**
 * 判断一个错误是否「密钥被生物特征变更永久作废」。
 * 上游逐个 cause 找 `KeyPermanentlyInvalidatedException`；本地对 HUKS 的
 * `HUKS_ERR_CODE_KEY_AUTH_PERMANENTLY_INVALIDATED`（12000007）做同样判定。
 */
export function isKeyPermanentlyInvalidated(error: Object | undefined): boolean {
  if (error === undefined) {
    return false;
  }
  const code = (error as Record<string, Object>)['code'];
  if (typeof code === 'number' && code === huks.HuksExceptionErrCode.HUKS_ERR_CODE_KEY_AUTH_PERMANENTLY_INVALIDATED) {
    return true;
  }
  const message = (error as Record<string, Object>)['message'];
  if (typeof message === 'string' && message.indexOf('12000007') >= 0) {
    return true;
  }
  return false;
}

/**
 * 一次已 init 的 HUKS 会话。
 *
 * `handle` 要原样回传给 updateSession / finishSession；`challenge` 交给系统验证换 authToken；
 * `iv` 是这次会话的 GCM nonce（加密侧由本组件生成，解密侧来自信封）。
 */
export interface PrivateCipherSession {
  handle: number;
  challenge: Uint8Array;
  iv: Uint8Array;
}

/** 加解密会话的开启结果：Ready / 密钥作废 / 环境不可用三分支。 */
export type PrivateSessionResultKind = 'Ready' | 'KeyInvalidated' | 'Unavailable';

export interface PrivateSessionReady {
  readonly kind: 'Ready';
  readonly session: PrivateCipherSession;
}

export interface PrivateSessionKeyInvalidated {
  readonly kind: 'KeyInvalidated';
}

export interface PrivateSessionUnavailable {
  readonly kind: 'Unavailable';
}

export type PrivateSessionResult =
  PrivateSessionReady | PrivateSessionKeyInvalidated | PrivateSessionUnavailable;

/** 封装好的信封：密文（cipher ‖ tag）与 iv，都是 Base64。 */
export interface PrivateSealedEnvelope {
  ciphertext: string;
  iv: string;
}

/**
 * 开一次加密会话（写入信封时调用）。
 *
 * 上游 `createEncryptCipher` 在密钥被作废时会删掉重建再试一次——加密的目的是产出**新的**
 * 信封，重建不会让任何已有数据变得不可读，所以自愈是安全的。这里照做。
 */
export async function openEncryptSession(): Promise<PrivateSessionResult> {
  if (!isBiometricCryptoSupported()) {
    return { kind: 'Unavailable' };
  }
  const first = await openSessionOnce(huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_ENCRYPT);
  if (first.kind === 'Ready' || first.kind === 'Unavailable') {
    return first;
  }
  // 密钥作废：删掉重建再试一次（只在加密侧自愈）。
  await resetSecretKey();
  return openSessionOnce(huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_ENCRYPT);
}

/**
 * 开一次解密会话（读信封时调用）。
 *
 * 与加密侧不同，这里**不能**靠重建密钥自愈：已落盘的信封是用旧密钥封的，新密钥一样解不开。
 * 所以只如实报告 `KeyInvalidated`，由调用方清掉信封、关闭开关、回退到手输密码。
 */
export async function openDecryptSession(ivBase64: string): Promise<PrivateSessionResult> {
  if (!isBiometricCryptoSupported()) {
    return { kind: 'Unavailable' };
  }
  const iv = decodeBase64(ivBase64);
  if (iv === undefined || iv.length !== PRIVATE_IV_LENGTH_BYTES) {
    return { kind: 'Unavailable' };
  }
  return openSessionOnce(huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_DECRYPT, iv);
}

/** 真正 initSession 一次。 */
async function openSessionOnce(purpose: huks.HuksKeyPurpose,
  iv?: Uint8Array): Promise<PrivateSessionResult> {
  const keyReady = await ensureSecretKey();
  if (!keyReady) {
    return { kind: 'Unavailable' };
  }
  const nonce = iv === undefined ? randomBytes(PRIVATE_IV_LENGTH_BYTES) : iv;
  const properties: huks.HuksParam[] = withExtra([purposeParam(purpose), nonceParam(nonce)]);
  try {
    const session: huks.HuksSessionHandle = await huks.initSession(PRIVATE_KEY_ALIAS,
      { properties: properties });
    const challenge = session.challenge;
    if (challenge === undefined || challenge.length === 0) {
      // auth-per-use 密钥必须由 HUKS 生成 challenge；拿不到说明密钥属性没生效，
      // 这时继续下去只会在 update 阶段静默失败，不如如实报告不可用。
      console.error('[PrivateCipher] initSession 未返回 challenge，密钥可能不是 auth-per-use');
      return { kind: 'Unavailable' };
    }
    return {
      kind: 'Ready',
      session: { handle: session.handle, challenge: challenge, iv: nonce }
    };
  } catch (error) {
    if (isKeyPermanentlyInvalidated(error)) {
      return { kind: 'KeyInvalidated' };
    }
    console.error(`[PrivateCipher] 开启加解密会话失败：${error instanceof Error ? error.message : error}`);
    return { kind: 'Unavailable' };
  }
}

/**
 * 用**已通过生物认证**的会话把密码封进信封。
 *
 * 密钥是 auth-per-use，加密与解密一样受认证约束：未认证时 updateSession 会失败。
 * 所以信封只能在系统验证回调里产出（见 `BiometricEnvelopeWriter`），
 * 不能「在后台悄悄加密」——那样必然失败，而且很容易被误当成「功能已开启」。
 */
export async function sealPassword(session: PrivateCipherSession, authToken: Uint8Array,
  password: string): Promise<PrivateSealedEnvelope | undefined> {
  if (password.length === 0) {
    return undefined;
  }
  const properties: huks.HuksParam[] = withExtra([
    purposeParam(huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_ENCRYPT),
    nonceParam(session.iv)
  ]);
  try {
    const plain = new util.TextEncoder().encodeInto(password);
    const updated: huks.HuksReturnResult = await huks.updateSession(session.handle,
      { properties: properties, inData: plain }, authToken);
    const finished: huks.HuksReturnResult = await huks.finishSession(session.handle,
      { properties: properties }, authToken);
    const cipher = concatBytes([
      updated.outData === undefined ? new Uint8Array(0) : updated.outData,
      finished.outData === undefined ? new Uint8Array(0) : finished.outData
    ]);
    let tag = findBytesParam(finished.properties, huks.HuksTag.HUKS_TAG_AE_TAG);
    if (tag.length === 0) {
      tag = findBytesParam(updated.properties, huks.HuksTag.HUKS_TAG_AE_TAG);
    }
    if (tag.length !== PRIVATE_GCM_TAG_LENGTH_BYTES) {
      console.error(`[PrivateCipher] 封装密码失败：GCM tag 长度异常（${tag.length}）`);
      return undefined;
    }
    return {
      ciphertext: encodeBase64(concatBytes([cipher, tag])),
      iv: encodeBase64(session.iv)
    };
  } catch (error) {
    console.error(`[PrivateCipher] 封装密码失败：${error instanceof Error ? error.message : error}`);
    return undefined;
  }
}

/**
 * 生物验证通过后，用同一个会话解出密码。
 * 密文格式是 `cipher ‖ tag`（tag 固定在尾部 16 字节），与 `sealPassword` 对称。
 */
export async function decryptPassword(session: PrivateCipherSession, authToken: Uint8Array,
  ciphertextBase64: string): Promise<string | undefined> {
  const payload = decodeBase64(ciphertextBase64);
  if (payload === undefined || payload.length <= PRIVATE_GCM_TAG_LENGTH_BYTES) {
    return undefined;
  }
  const tagStart = payload.length - PRIVATE_GCM_TAG_LENGTH_BYTES;
  const cipher = payload.subarray(0, tagStart);
  const tag = payload.subarray(tagStart);
  const properties: huks.HuksParam[] = withExtra([
    purposeParam(huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_DECRYPT),
    nonceParam(session.iv),
    aeTagParam(tag)
  ]);
  try {
    const updated: huks.HuksReturnResult = await huks.updateSession(session.handle,
      { properties: properties, inData: cipher }, authToken);
    const finished: huks.HuksReturnResult = await huks.finishSession(session.handle,
      { properties: properties }, authToken);
    const plain = concatBytes([
      updated.outData === undefined ? new Uint8Array(0) : updated.outData,
      finished.outData === undefined ? new Uint8Array(0) : finished.outData
    ]);
    return new util.TextDecoder('utf-8').decodeToString(plain);
  } catch (error) {
    console.error(`[PrivateCipher] 解出密码失败：${error instanceof Error ? error.message : error}`);
    return undefined;
  }
}
