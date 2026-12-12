import { deviceInfo } from '@kit.BasicServicesKit';
import { Context } from '@kit.AbilityKit';
import { CacheDao } from '../dao/CacheDao';
import { Cache } from '../entities/Cache';
import { aesEcbDecryptFromBase64, aesEcbEncryptToBase64, md5Hex32 } from '../security/BackupCrypto';
import { AppLog } from '../../lib/AppLog';

/**
 * 上游 `help/CacheManager.kt` 的本地等价物，外加 `BaseSource` 里那套「三载体」方法。
 *
 * 上游把书源的 `variable` / `loginHeader` / `loginInfo` 存在 `caches` 表里，
 * 键分别是 `sourceVariable_<key>` / `loginHeader_<key>` / `userInfo_<key>`
 * （`BaseSource.kt:137-276`），`key` 就是 `bookSourceUrl`。
 * 本地此前把它们塞进 `book_sources.sourceJson` 的 JSON 键里，那是错的：
 * ①上游 `book_sources` 没有这三列；②`CacheManager` 明确说这些是短期令牌、不进备份。
 *
 * 内存层对齐上游的 LruCache：命中内存就不再查库；`delete` 同时清内存与库。
 * 上游内存缓存不限容量上限（LruCache 50MB），这里用 Map 且不主动淘汰——
 * 单条登录态体积远小于 50MB，量级不构成问题。
 */
export class CacheManager {
  /** 内存缓存，键与库中一致。 */
  private static readonly memory: Map<string, string> = new Map<string, string>();

  /**
   * 上游 `CacheManager.put(key, value, saveTime = 0)`：
   * `saveTime` 单位是秒，0 表示不过期；非 0 时 deadline = now + saveTime * 1000。
   */
  static async put(context: Context, key: string, value: string, saveTime: number = 0): Promise<void> {
    CacheManager.memory.set(key, value);
    const deadline: number = saveTime === 0 ? 0 : Date.now() + saveTime * 1000;
    const cache: Cache = { key: key, value: value, deadline: deadline };
    await CacheDao.insert(context, cache);
  }

  /** 上游 `CacheManager.get(key)`：先内存，再查库（deadline 未过期才算命中，并回填内存）。 */
  static async get(context: Context, key: string): Promise<string | undefined> {
    const cached: string | undefined = CacheManager.memory.get(key);
    if (cached !== undefined) {
      return cached;
    }
    const row: Cache | undefined = await CacheDao.get(context, key);
    if (row === undefined) {
      return undefined;
    }
    if (row.deadline !== 0 && row.deadline <= Date.now()) {
      return undefined;
    }
    if (row.value !== undefined && row.value !== null) {
      CacheManager.memory.set(key, row.value);
      return row.value;
    }
    return undefined;
  }

  /** 上游 `CacheManager.delete(key)`：库与内存一起清。 */
  static async delete(context: Context, key: string): Promise<void> {
    CacheManager.memory.delete(key);
    await CacheDao.delete(context, key);
  }

  // ---- 纯内存层：逐条对齐上游 CacheManager.kt:72-83 ----

  /**
   * 上游 `CacheManager.putMemory(key, value)`（`CacheManager.kt:72`）：
   * `memoryLruCache.put(key, value)`，**不落库**。用于校验结果这类
   * 只在进程内活一段时间的临时信息（上游 `SourceVerificationHelp` 就走它）。
   */
  static putMemory(key: string, value: string): void {
    CacheManager.memory.set(key, value);
  }

  /** 上游 `CacheManager.getFromMemory(key)`（`CacheManager.kt:77`）：只查内存，不查库。 */
  static getFromMemory(key: string): string | undefined {
    return CacheManager.memory.get(key);
  }

  /** 上游 `CacheManager.deleteMemory(key)`（`CacheManager.kt:81`）：只删内存。 */
  static deleteMemory(key: string): void {
    CacheManager.memory.delete(key);
  }

  // ---- 三载体：逐条对齐 BaseSource.kt ----

  /** 上游 `BaseSource.getLoginHeader()`（:137-141）：`CacheManager.get("loginHeader_${key}")`。 */
  static async getLoginHeader(context: Context, sourceKey: string): Promise<string> {
    const value: string | undefined = await CacheManager.get(context, 'loginHeader_' + sourceKey);
    return value === undefined ? '' : value;
  }

  /**
   * 上游 `BaseSource.putLoginHeader(header)`（:152-160）：先把 header 里的 Cookie 交给
   * `CookieStore.replaceCookie(getKey(), it)`，再 `CacheManager.put("loginHeader_${key}", header)`。
   * Cookie 的落盘由调用方用引擎的 CookieStore 完成（本地引擎自带该实现），这里只负责缓存与库。
   */
  static async putLoginHeader(context: Context, sourceKey: string, header: string): Promise<void> {
    await CacheManager.put(context, 'loginHeader_' + sourceKey, header);
  }

  /** 上游 `BaseSource.removeLoginHeader()`（:158-161）：删缓存 + 删 Cookie（Cookie 由调用方清）。 */
  static async removeLoginHeader(context: Context, sourceKey: string): Promise<void> {
    await CacheManager.delete(context, 'loginHeader_' + sourceKey);
  }

  /** 上游 `BaseSource.getLoginInfo()`（:166-176）：读出后 AES 解密。 */
  static async getLoginInfo(context: Context, sourceKey: string): Promise<string> {
    const encrypted: string | undefined = await CacheManager.get(context, 'userInfo_' + sourceKey);
    if (encrypted === undefined || encrypted.length === 0) {
      return '';
    }
    try {
      return aesEcbDecryptFromBase64(encrypted, CacheManager.loginInfoKey());
    } catch (error) {
      // 上游 decryptStr 失败会抛；这里吞掉并返回空串，等价于「没有登录信息」，
      // 用户可以重新登录恢复，比让整个调用链崩掉更接近上游的容错边界。
      AppLog.put('登录信息解密失败：' + (error instanceof Error ? error.message : String(error)));
      return '';
    }
  }

  /** 上游 `BaseSource.putLoginInfo(info)`（:211-221）：`encryptBase64(info)` 后入缓存。 */
  static async putLoginInfo(context: Context, sourceKey: string, info: string): Promise<void> {
    if (info.length === 0) {
      await CacheManager.removeLoginInfo(context, sourceKey);
      return;
    }
    const encrypted: string = aesEcbEncryptToBase64(info, CacheManager.loginInfoKey());
    await CacheManager.put(context, 'userInfo_' + sourceKey, encrypted);
  }

  /** 上游 `BaseSource.removeLoginInfo()`：`CacheManager.delete("userInfo_${key}")`。 */
  static async removeLoginInfo(context: Context, sourceKey: string): Promise<void> {
    await CacheManager.delete(context, 'userInfo_' + sourceKey);
  }

  /** 上游 `BaseSource.getVariable()`（:258-263）：临时变量优先，其次 `sourceVariable_${key}`，都没有给空串。 */
  static async getVariable(context: Context, sourceKey: string): Promise<string> {
    const value: string | undefined = await CacheManager.get(context, 'sourceVariable_' + sourceKey);
    return value === undefined ? '' : value;
  }

  /** 上游 `BaseSource.setVariable(variable)` / `putVariable`（:230-253）：null 走删除，非 null 走写入。 */
  static async putVariable(context: Context, sourceKey: string, variable: string | null): Promise<void> {
    if (variable === null) {
      await CacheManager.delete(context, 'sourceVariable_' + sourceKey);
      return;
    }
    await CacheManager.put(context, 'sourceVariable_' + sourceKey, variable);
  }

  /** 上游 `BaseSource.put(key, value)`（:272-276）：`v_${sourceKey}_${key}`。 */
  static async putSourceVariable(context: Context, sourceKey: string, key: string, value: string): Promise<void> {
    await CacheManager.put(context, 'v_' + sourceKey + '_' + key, value);
  }

  /** 上游 `BaseSource.get(key)`（:278-282）：`v_${sourceKey}_${key}`，没有给空串。 */
  static async getSourceVariable(context: Context, sourceKey: string, key: string): Promise<string> {
    const value: string | undefined = await CacheManager.get(context, 'v_' + sourceKey + '_' + key);
    return value === undefined ? '' : value;
  }

  /** 上游 `CacheManager.clearSourceVariables()`：清该源的全部变量与登录态。 */
  static async clearSourceVariables(context: Context, sourceKey: string): Promise<void> {
    CacheManager.memory.delete('loginHeader_' + sourceKey);
    CacheManager.memory.delete('userInfo_' + sourceKey);
    CacheManager.memory.delete('sourceVariable_' + sourceKey);
    const prefix: string = 'v_' + sourceKey + '_';
    const stale: string[] = [];
    CacheManager.memory.forEach((_value: string, key: string) => {
      if (key.startsWith(prefix)) {
        stale.push(key);
      }
    });
    for (const key of stale) {
      CacheManager.memory.delete(key);
    }
    await CacheDao.deleteSourceVariables(context, sourceKey);
  }

  /** 上游 `CacheManager.clearDeadline(now)`：清掉已过期的定时条目。 */
  static async clearDeadline(context: Context): Promise<void> {
    await CacheDao.clearDeadline(context, Date.now());
  }

  /**
   * `userInfo` 的 AES 密钥。
   *
   * 上游用 `AppConst.androidId`（`constant/AppConst.kt:55-57`，`Settings.Secure.ANDROID_ID`）
   * 的前 16 字节做 key。HarmonyOS 没有等价的免权限设备唯一标识：`deviceInfo.udid` 需要
   * `ohos.permission.sec.ACCESS_UDID`（仅系统应用可申请），`ODID` 需要用户授权。
   *
   * 这里取不需要任何权限、且同机稳定的三个字段拼上固定盐做 MD5，取前 16 个 ASCII 字符
   * 作为 AES-128 密钥——与 `BackupCrypto.aesEcKeyFromPassword` 的取键口径一致。
   * 登录态不进备份、不跨设备，所以不需要与上游字节级互通；只要「本机写得进、本机读得出」。
   * 恢复出厂或换机后解不开，等价于上游 androidId 变化后重新登录。
   */
  private static loginInfoKey(): Uint8Array {
    const seed: string = deviceInfo.productModel + '|' + deviceInfo.brand + '|' +
      deviceInfo.hardwareModel + '|legado-harmony-login-info';
    const front16: string = md5Hex32(seed).substring(0, 16);
    const key = new Uint8Array(16);
    for (let index = 0; index < 16; index++) {
      key[index] = front16.charCodeAt(index) & 0xff;
    }
    return key;
  }
}
