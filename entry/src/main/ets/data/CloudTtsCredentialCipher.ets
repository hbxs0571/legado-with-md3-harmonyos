import { huks } from '@kit.UniversalKeystoreKit';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { util } from '@kit.ArkTS';

/**
 * 云 TTS 凭证的落盘加密，对应上游 `data/security/CloudTtsCredentialCipher.kt`。
 *
 * 上游用 AndroidKeyStore 里一把**不可导出**的 AES-256-GCM 密钥加密 apiKey/secretKey，
 * 密文格式是 `"enc:v1:" + Base64(iv ‖ cipherText ‖ tag)`（Java 的 `Cipher.doFinal`
 * 把 16 字节 GCM tag 追加在密文尾部，`iv` 是 12 字节）。
 *
 * 鸿蒙没有 AndroidKeyStore，等价物是 HUKS（`@kit.UniversalKeystoreKit`）：
 * 密钥同样生成在安全环境里、同样不可导出，算法同样是 AES-256-GCM。
 * 密文布局刻意与上游**逐字节一致**（`iv(12) ‖ cipherText ‖ tag(16)`），
 * 这样同一份数据库备份在两端之间搬动时前缀与载荷都能被对方读懂。
 *
 * 与上游的三处平台差异：
 * 1. HUKS 的 GCM tag 由 `finishSession` 单独返回（`HUKS_TAG_AE_TAG`），
 *    不像 Java 那样自动追加在密文尾部，所以这里手工拼接与拆解。
 * 2. HUKS 的 IV 必须由调用方给（`HUKS_TAG_NONCE`），这里用系统 CSPRNG 生成 12 字节。
 * 3. 上游方法同步；HUKS 只有异步会话 API，故本文件导出的是 `Promise`。
 *
 * 降级口径照抄上游：`decrypt` 里任何失败（密钥丢失、载荷损坏、设备迁移后
 * 旧密文解不开）都返回空串，让上层把该引擎当成「凭证未填」处理，而不是让页面崩掉。
 */

/** 密文前缀，与上游 `CloudTtsCredentialCipher.PREFIX` 完全一致。 */
export const CLOUD_TTS_CREDENTIAL_PREFIX: string = 'enc:v1:';

/** HUKS 密钥别名，与上游 `KEY_ALIAS` 同名（换设备不冲突，各设备独立生成）。 */
const CLOUD_TTS_KEY_ALIAS: string = 'legado_cloud_tts_credentials_v1';

/** GCM 的 IV 长度，与上游 `IV_LENGTH_BYTES` 一致。 */
const CLOUD_TTS_IV_LENGTH_BYTES: number = 12;

/** GCM 的 tag 长度（128 位），与上游 `GCM_TAG_LENGTH_BITS` 一致。 */
const CLOUD_TTS_GCM_TAG_LENGTH_BYTES: number = 16;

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

/** 生成 n 字节密码学随机数（用作 GCM 的 IV）。 */
function randomBytes(length: number): Uint8Array {
  const random = cryptoFramework.createRandom();
  const blob = random.generateRandomSync(length);
  return blob.data;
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
  for (let index = 0; index < params.length; index++) {
    const param = params[index];
    if (param.tag === tag) {
      const value = param.value;
      if (value instanceof Uint8Array) {
        return value;
      }
    }
  }
  return new Uint8Array(0);
}

/**
 * 确保 HUKS 里存在那把 AES-256-GCM 密钥。
 * 用模块级 Promise 缓存，避免并发首次调用时生成两把同名密钥（HUKS 会拒绝重复生成）。
 */
let cloudTtsKeyReady: Promise<void> | undefined = undefined;

async function ensureCloudTtsKey(): Promise<void> {
  if (cloudTtsKeyReady === undefined) {
    cloudTtsKeyReady = createKeyIfAbsent();
  }
  return cloudTtsKeyReady;
}

async function createKeyIfAbsent(): Promise<void> {
  const empty: huks.HuksOptions = { properties: [] };
  const exists: boolean = await huks.hasKeyItem(CLOUD_TTS_KEY_ALIAS, empty);
  if (exists) {
    return;
  }
  // 用途要两段：一个 HuksParam 只能承载一个 tag，加密与解密各写一条。
  const purposeEncrypt: huks.HuksParam = {
    tag: huks.HuksTag.HUKS_TAG_PURPOSE,
    value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_ENCRYPT
  };
  const purposeDecrypt: huks.HuksParam = {
    tag: huks.HuksTag.HUKS_TAG_PURPOSE,
    value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_DECRYPT
  };
  const options: huks.HuksOptions = { properties: withExtra([purposeEncrypt, purposeDecrypt]) };
  await huks.generateKeyItem(CLOUD_TTS_KEY_ALIAS, options);
}

/** 加密结果：密文与 tag 分开返回（HUKS 的 GCM 语义如此）。 */
interface GcmEncryptResult {
  cipher: Uint8Array;
  tag: Uint8Array;
}

/** 走一次完整的 HUKS GCM 加密会话。 */
async function gcmEncrypt(iv: Uint8Array, plain: Uint8Array): Promise<GcmEncryptResult> {
  const purpose: huks.HuksParam = {
    tag: huks.HuksTag.HUKS_TAG_PURPOSE,
    value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_ENCRYPT
  };
  const nonce: huks.HuksParam = { tag: huks.HuksTag.HUKS_TAG_NONCE, value: iv };
  const properties: huks.HuksParam[] = withExtra([purpose, nonce]);

  const initOptions: huks.HuksOptions = { properties: properties };
  const session: huks.HuksSessionHandle = await huks.initSession(CLOUD_TTS_KEY_ALIAS, initOptions);

  const updateOptions: huks.HuksOptions = { properties: properties, inData: plain };
  const updated: huks.HuksReturnResult = await huks.updateSession(session.handle, updateOptions);

  const finishOptions: huks.HuksOptions = { properties: properties };
  const finished: huks.HuksReturnResult = await huks.finishSession(session.handle, finishOptions);

  // 密文可能落在 update 或 finish 的 outData 上（数据量与实现相关），两处都收。
  const cipher = concatBytes([
    updated.outData !== undefined ? updated.outData : new Uint8Array(0),
    finished.outData !== undefined ? finished.outData : new Uint8Array(0)
  ]);
  // tag 优先取 finish 的 HUKS_TAG_AE_TAG，其次取 update 的（不同版本落点不同）。
  let tag = findBytesParam(finished.properties, huks.HuksTag.HUKS_TAG_AE_TAG);
  if (tag.length === 0) {
    tag = findBytesParam(updated.properties, huks.HuksTag.HUKS_TAG_AE_TAG);
  }
  if (tag.length === 0) {
    // 再兜一层：部分实现把 tag 直接追加在 finish 的 outData 尾部。
    const tail = finished.outData;
    if (tail !== undefined && tail.length >= CLOUD_TTS_GCM_TAG_LENGTH_BYTES) {
      const body = new Uint8Array(tail.length - CLOUD_TTS_GCM_TAG_LENGTH_BYTES);
      body.set(tail.subarray(0, body.length));
      const appended = new Uint8Array(CLOUD_TTS_GCM_TAG_LENGTH_BYTES);
      appended.set(tail.subarray(body.length));
      return { cipher: concatBytes([cipher, body]), tag: appended };
    }
  }
  return { cipher: cipher, tag: tag };
}

/** 走一次完整的 HUKS GCM 解密会话。 */
async function gcmDecrypt(iv: Uint8Array, cipher: Uint8Array, tag: Uint8Array): Promise<Uint8Array> {
  const purpose: huks.HuksParam = {
    tag: huks.HuksTag.HUKS_TAG_PURPOSE,
    value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_DECRYPT
  };
  const nonce: huks.HuksParam = { tag: huks.HuksTag.HUKS_TAG_NONCE, value: iv };
  const aeTag: huks.HuksParam = { tag: huks.HuksTag.HUKS_TAG_AE_TAG, value: tag };
  const properties: huks.HuksParam[] = withExtra([purpose, nonce, aeTag]);

  const initOptions: huks.HuksOptions = { properties: properties };
  const session: huks.HuksSessionHandle = await huks.initSession(CLOUD_TTS_KEY_ALIAS, initOptions);

  const updateOptions: huks.HuksOptions = { properties: properties, inData: cipher };
  const updated: huks.HuksReturnResult = await huks.updateSession(session.handle, updateOptions);

  const finishOptions: huks.HuksOptions = { properties: properties };
  const finished: huks.HuksReturnResult = await huks.finishSession(session.handle, finishOptions);

  return concatBytes([
    updated.outData !== undefined ? updated.outData : new Uint8Array(0),
    finished.outData !== undefined ? finished.outData : new Uint8Array(0)
  ]);
}

/**
 * 加密一条凭证。空串或已带前缀时原样返回，与上游一致。
 * HUKS 不可用时会抛错——上游 `encrypt` 同样不吞异常，保存引擎失败比静默存明文安全。
 */
export async function encryptCloudTtsCredential(value: string): Promise<string> {
  if (value.length === 0 || value.startsWith(CLOUD_TTS_CREDENTIAL_PREFIX)) {
    return value;
  }
  await ensureCloudTtsKey();
  const iv = randomBytes(CLOUD_TTS_IV_LENGTH_BYTES);
  const plain = new util.TextEncoder().encodeInto(value);
  const result = await gcmEncrypt(iv, plain);
  const payload = concatBytes([iv, result.cipher, result.tag]);
  return CLOUD_TTS_CREDENTIAL_PREFIX + new util.Base64Helper().encodeToStringSync(payload);
}

/**
 * 解密一条凭证。空串、不带前缀、或任何解密失败都返回原值/空串，与上游 `getOrDefault("")` 一致。
 * 不带前缀说明这一行是历史明文（或用户手工改过），上游也按明文返回。
 */
export async function decryptCloudTtsCredential(value: string): Promise<string> {
  if (value.length === 0 || !value.startsWith(CLOUD_TTS_CREDENTIAL_PREFIX)) {
    return value;
  }
  try {
    await ensureCloudTtsKey();
    const payload = new util.Base64Helper().decodeSync(
      value.substring(CLOUD_TTS_CREDENTIAL_PREFIX.length));
    if (payload.length <= CLOUD_TTS_IV_LENGTH_BYTES + CLOUD_TTS_GCM_TAG_LENGTH_BYTES) {
      return '';
    }
    const iv = new Uint8Array(CLOUD_TTS_IV_LENGTH_BYTES);
    iv.set(payload.subarray(0, CLOUD_TTS_IV_LENGTH_BYTES));
    const tagStart = payload.length - CLOUD_TTS_GCM_TAG_LENGTH_BYTES;
    const cipher = new Uint8Array(tagStart - CLOUD_TTS_IV_LENGTH_BYTES);
    cipher.set(payload.subarray(CLOUD_TTS_IV_LENGTH_BYTES, tagStart));
    const tag = new Uint8Array(CLOUD_TTS_GCM_TAG_LENGTH_BYTES);
    tag.set(payload.subarray(tagStart));
    const plain = await gcmDecrypt(iv, cipher, tag);
    return new util.TextDecoder('utf-8').decodeToString(plain);
  } catch (error) {
    return '';
  }
}

/** 该值是否已经是密文（供仓储判断要不要做一次性迁移）。 */
export function isEncryptedCloudTtsCredential(value: string): boolean {
  return value.startsWith(CLOUD_TTS_CREDENTIAL_PREFIX);
}
