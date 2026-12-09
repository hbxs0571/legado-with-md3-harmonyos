import { fileIo } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { AppLog } from '../../lib/AppLog';
import { BookImageService } from '../../bookSource/BookImageService';
import { COVER_CACHE_VERSION } from '../../lib/AppStateKeys';

/** 缓存版本号在 `AppStorage` 里的键，`BookCover` 用 `@StorageProp` 订阅它。 */
// 键名统一收在 `lib/AppStateKeys.ets`，避免同一字符串两处定义后改一处漏一处。
// 旧名字 `COVER_CACHE_VERSION_KEY` 保留为对外别名，调用点不必逐个改。
export const COVER_CACHE_VERSION_KEY: string = COVER_CACHE_VERSION;

/**
 * 封面落盘缓存。
 *
 * 对齐上游 `help/coil/CoverFileCache.kt`（134 行）+ `help/coil/CoverFetcher.kt`（264 行）的三级顺序：
 *   ① `data:` 形式的封面 → 直接交给 Image，不落盘（上游 `CoverFetcher.kt` 的 Base64 分支）；
 *   ② 本地持久缓存（精确键 = 原始封面地址的 MD5；别名键 = 书籍地址的 MD5 → 指向精确键文件）；
 *   ③ 都 miss 才走网络，成功后双写精确键与别名键。
 *
 * 上游类注释写明了这层缓存的必要性：封面最终地址常带时效 token / 签名，每次解析都不一样，
 * 所以按「最终地址」做缓存键永远 miss；必须用书架里存下的**原始封面地址**当键。
 * 另外弱网/断网时回退到别名键的旧字节，仍显示上次的封面而不是灰图
 * （`CoverFetcher.kt` 网络失败分支 `CoverFileCache.readByBookUrl(bookUrl)`）。
 */

/** 单张封面上限，对齐上游 `MAX_CACHE_FILE_BYTES = 20L * 1024 * 1024`。 */
const MAX_CACHE_FILE_BYTES: number = 20 * 1024 * 1024;
/** 缓存总量上限，对齐上游 `CACHE_MAX_BYTES = 100L * 1024L * 1024L`。 */
const CACHE_MAX_BYTES: number = 100 * 1024 * 1024;
/** 修剪目标，对齐上游 `CACHE_TRIM_TO_BYTES = 80L * 1024L * 1024L`。 */
const CACHE_TRIM_TO_BYTES: number = 80 * 1024 * 1024;
/** 修剪节流，对齐上游 `TRIM_INTERVAL_MS = 30 * 60 * 1000L`。 */
const TRIM_INTERVAL_MS: number = 30 * 60 * 1000;
/** 失败冷却，对齐上游 `CoverFetcher.FAIL_CACHE_TTL_MS = 5 * 60 * 1000L`。 */
const FAIL_CACHE_TTL_MS: number = 5 * 60 * 1000;
/** 缓存目录名，对齐上游 `File(appCtx.filesDir, "cover_cache")`。 */
const CACHE_DIR_NAME: string = 'cover_cache';
/** 别名文件前缀，对齐上游 `"bk_" + MD5Utils.md5Encode(bookUrl) + ".lnk"`。 */
const ALIAS_PREFIX: string = 'bk_';
const ALIAS_SUFFIX: string = '.lnk';
const IMAGE_SUFFIX: string = '.img';
/** 缓存版本号在 `AppStorage` 里的键，`BookCover` 用 `@StorageProp` 订阅它。 */
// 键名统一收在 `lib/AppStateKeys.ets`，避免同一字符串两处定义后改一处漏一处。
// 旧名字 `COVER_CACHE_VERSION_KEY` 保留为对外别名，调用点不必逐个改。

export class CoverCacheService {
  /** 上次修剪时间（毫秒），对齐上游 `@Volatile private var lastTrimTime`。 */
  private static lastTrimTime: number = 0;
  /** 失败冷却表：地址 → 失败时间戳，对齐上游 `ConcurrentHashMap<String, Long> failCache`。 */
  private static failCache: Map<string, number> = new Map<string, number>();
  /** 正在下载的地址，避免同一张封面被多个组件同时抓。 */
  private static inflight: Set<string> = new Set<string>();
  /**
   * 内存缓存：原始封面地址 → 已确认的本地路径（空串表示确认无缓存）。
   *
   * `BookCover.effectiveCoverUri()` 在 build 里每帧都会调用，若每次都 `accessSync` + `statSync`
   * 同步打文件系统，书架满屏时会把主线程拖死（本仓搜索页曾因同款写法触发 THREAD_BLOCK_6S）。
   * 这里缓存一次查询结果；`write()` / `clear()` 时清空对应项。
   */
  private static resolvedCache: Map<string, string> = new Map<string, string>();
  /** 缓存版本号（见 `bumpVersion`）。 */
  private static version: number = 0;

  /** 缓存目录，不存在则创建（对齐上游 `cacheDir` 的 lazy + mkdirs）。 */
  static dirOf(context: Context): string {
    const dir = `${context.filesDir}/${CACHE_DIR_NAME}`;
    try {
      if (!fileIo.accessSync(dir)) {
        fileIo.mkdirSync(dir, true);
      }
    } catch (error) {
      AppLog.put(`封面缓存目录创建失败 ${error instanceof Error ? error.message : String(error)}`);
    }
    return dir;
  }

  /** 精确键文件名，对齐上游 `fileFor(keyUrl) = File(cacheDir, MD5(keyUrl) + ".img")`。 */
  static fileFor(context: Context, keyUrl: string): string {
    return `${CoverCacheService.dirOf(context)}/${CoverCacheService.md5(keyUrl)}${IMAGE_SUFFIX}`;
  }

  /** 别名键文件名，对齐上游 `aliasFileFor(bookUrl) = File(cacheDir, "bk_" + MD5(bookUrl) + ".lnk")`。 */
  private static aliasFileFor(context: Context, bookUrl: string): string {
    return `${CoverCacheService.dirOf(context)}/${ALIAS_PREFIX}${CoverCacheService.md5(bookUrl)}${ALIAS_SUFFIX}`;
  }

  /** 按原始封面地址读缓存；命中返回 `file://` 本地地址，否则空串（对齐上游 `read(keyUrl)` 的长度校验）。 */
  static read(context: Context, keyUrl: string): string {
    if (keyUrl.length === 0) { return ''; }
    const file = CoverCacheService.fileFor(context, keyUrl);
    return CoverCacheService.validFile(file);
  }

  /** 按书籍地址读缓存（别名键），对齐上游 `readByBookUrl(bookUrl)`。 */
  static readByBookUrl(context: Context, bookUrl: string): string {
    if (bookUrl.length === 0) { return ''; }
    const alias = CoverCacheService.aliasFileFor(context, bookUrl);
    try {
      if (!fileIo.accessSync(alias)) { return ''; }
      const name = fileIo.readTextSync(alias).trim();
      if (name.length === 0) { return ''; }
      return CoverCacheService.validFile(`${CoverCacheService.dirOf(context)}/${name}`);
    } catch (error) {
      AppLog.put(`封面别名读取失败 ${error instanceof Error ? error.message : String(error)}`);
      return '';
    }
  }

  /**
   * 写缓存，对齐上游 `write(keyUrl, bytes, bookUrl)`。
   *
   * 上游用「先写 .tmp 再 rename」保证原子性：写到一半被杀进程也不会留下半张图被当成有效缓存。
   * `bookUrl` 非空时同步写别名键（发现页/搜索页的临时封面不传 bookUrl，不落盘）。
   */
  static write(context: Context, keyUrl: string, bytes: Uint8Array, bookUrl: string): void {
    if (bytes.length === 0 || bytes.length > MAX_CACHE_FILE_BYTES) { return; }
    const file = CoverCacheService.fileFor(context, keyUrl);
    try {
      const tmp = `${file}.${Date.now()}.tmp`;
      const handle = fileIo.openSync(tmp, fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
      try {
        fileIo.writeSync(handle.fd, bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength));
      } finally {
        fileIo.closeSync(handle);
      }
      // rename 前先删目标：部分文件系统上 rename 到已存在路径会失败。
      if (fileIo.accessSync(file)) {
        fileIo.unlinkSync(file);
      }
      fileIo.renameSync(tmp, file);
      // 落盘成功后清掉「确认未命中」的记录，下一帧就能读到本地路径。
      CoverCacheService.resolvedCache.delete(keyUrl);
      if (bookUrl.length > 0) {
        CoverCacheService.ensureAlias(context, bookUrl, `${CoverCacheService.md5(keyUrl)}${IMAGE_SUFFIX}`);
      }
      CoverCacheService.maybeTrim(context);
      CoverCacheService.bumpVersion();
    } catch (error) {
      AppLog.put(`封面缓存写入失败 ${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /**
   * 缓存版本号：每次有新封面落盘就加一，广播到 `AppStorage`。
   *
   * 为什么需要它：`Image()` 首次拿到的是未命中的原地址，走网络若失败会触发 `onError`，
   * `BookCover.imageFailed` 一旦为真就锁成文字兜底；等后台 `ensureCached` 把字节写完，
   * 组件并不知道该重试。上游 Coil 靠请求层重发解决，本地没有回调通道，只能用版本号
   * 通知已挂载的封面卡「缓存变了，重取一次」。
   */
  private static bumpVersion(): void {
    CoverCacheService.version += 1;
    AppStorage.setOrCreate(COVER_CACHE_VERSION_KEY, CoverCacheService.version);
  }

  /** 当前缓存版本号（`BookCover` 用它当 `@StorageProp` 的重取信号）。 */
  static currentVersion(): number {
    return CoverCacheService.version;
  }

  /** 写别名键；内容相同则跳过（对齐上游 `ensureAlias`）。 */
  static ensureAlias(context: Context, bookUrl: string, targetName: string): void {
    const alias = CoverCacheService.aliasFileFor(context, bookUrl);
    try {
      if (fileIo.accessSync(alias) && fileIo.readTextSync(alias).trim() === targetName) {
        return;
      }
      fileIo.writeSync(
        fileIo.openSync(alias, fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC).fd,
        targetName
      );
    } catch (error) {
      AppLog.put(`封面别名写入失败 ${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /**
   * 解析封面应显示的路径（三级顺序），命中返回 `file://` 本地地址或空串。
   *
   * 调用方拿到空串时仍应把原始地址交给 Image —— 首次加载靠 Image 自己走网络，
   * 本方法同时把字节落盘，下次启动就能命中本地缓存。这一点与上游略有不同：
   * 上游 Coil 自己抓字节再落盘，本地 `Image` 不给回调，只能「先显示 + 后台补缓存」。
   *
   * `loadOnlyWifi` 与失败冷却**只挡网络那一步**，不挡本地缓存读取
   * （上游注释明确：否则某地址一次失败后 5 分钟内连已有缓存都被置灰）。
   */
  static resolve(context: Context, originalUrl: string, bookUrl: string, loadOnlyWifi: boolean): string {
    if (originalUrl.length === 0) { return ''; }
    if (!CoverCacheService.isRemoteUrl(originalUrl)) { return ''; }
    // 先看内存缓存：确认命中或确认未命中都不再打文件系统（见 resolvedCache 注释）。
    const known = CoverCacheService.resolvedCache.get(originalUrl);
    if (known !== undefined) { return known; }
    const exact = CoverCacheService.read(context, originalUrl);
    if (exact.length > 0) {
      CoverCacheService.resolvedCache.set(originalUrl, exact);
      return exact;
    }
    const alias = CoverCacheService.readByBookUrl(context, bookUrl);
    if (alias.length > 0) {
      CoverCacheService.resolvedCache.set(originalUrl, alias);
      return alias;
    }
    // 确认未命中：记空串，避免每帧重复打文件系统；下载完成后 write() 会清掉这条。
    // 但「仅 WiFi」开关挡住下载时不能记 —— 否则切回 WiFi 后这张封面永远不再尝试。
    if (!loadOnlyWifi) {
      CoverCacheService.resolvedCache.set(originalUrl, '');
    }
    // 本地无缓存：后台补下载，不阻塞首帧。
    CoverCacheService.ensureCached(context, originalUrl, bookUrl, loadOnlyWifi);
    return '';
  }

  /** 后台把一张封面落盘（已在缓存或正在下载则跳过）。 */
  static ensureCached(context: Context, originalUrl: string, bookUrl: string, loadOnlyWifi: boolean): void {
    if (originalUrl.length === 0 || !CoverCacheService.isRemoteUrl(originalUrl)) { return; }
    if (CoverCacheService.read(context, originalUrl).length > 0) { return; }
    if (CoverCacheService.inflight.has(originalUrl)) { return; }
    // WiFi 限制：对齐上游 `if (loadOnlyWifi && !appCtx.isWifiConnect) throw IOException(...)`。
    if (loadOnlyWifi) { return; }
    // 失败冷却：对齐上游 `if (isFailed(url)) throw IOException("URL previously failed, skipping")`。
    if (CoverCacheService.isFailed(originalUrl)) { return; }
    CoverCacheService.inflight.add(originalUrl);
    BookImageService.fetchBytes('', originalUrl).then((bytes: Uint8Array) => {
      CoverCacheService.write(context, originalUrl, bytes, bookUrl);
      CoverCacheService.inflight.delete(originalUrl);
    }).catch((error: Error) => {
      CoverCacheService.markFailed(originalUrl);
      CoverCacheService.inflight.delete(originalUrl);
      AppLog.put(`封面下载失败 ${originalUrl} ${error.message}`);
    });
  }

  /** 清空缓存目录（对齐上游 `clear()`：删完重建）。 */
  static clear(context: Context): void {
    const dir = CoverCacheService.dirOf(context);
    try {
      const names = fileIo.listFileSync(dir);
      for (let index = 0; index < names.length; index++) {
        fileIo.unlinkSync(`${dir}/${names[index]}`);
      }
    } catch (error) {
      AppLog.put(`封面缓存清空失败 ${error instanceof Error ? error.message : String(error)}`);
    }
    CoverCacheService.lastTrimTime = 0;
    CoverCacheService.resolvedCache.clear();
  }

  /** 该地址是否在失败冷却期内。 */
  static isFailed(url: string): boolean {
    const at = CoverCacheService.failCache.get(url);
    if (at === undefined) { return false; }
    if (Date.now() - at > FAIL_CACHE_TTL_MS) {
      CoverCacheService.failCache.delete(url);
      return false;
    }
    return true;
  }

  /** 标记一次失败（对齐上游 `markFailed(url)`）。 */
  static markFailed(url: string): void {
    CoverCacheService.failCache.set(url, Date.now());
  }

  /** 清掉某地址的失败记录（对齐上游 `clearFailure`）。 */
  static clearFailure(url: string): void {
    CoverCacheService.failCache.delete(url);
  }

  /** 清空失败表（对齐上游 `clearFailCache`）。 */
  static clearFailCache(): void {
    CoverCacheService.failCache.clear();
  }

  /** 缓存目录当前总字节数（诊断与修剪共用）。 */
  static totalBytes(context: Context): number {
    const dir = CoverCacheService.dirOf(context);
    let total = 0;
    try {
      const names = fileIo.listFileSync(dir);
      for (let index = 0; index < names.length; index++) {
        total += fileIo.statSync(`${dir}/${names[index]}`).size;
      }
    } catch (error) {
      AppLog.put(`封面缓存统计失败 ${error instanceof Error ? error.message : String(error)}`);
    }
    return total;
  }

  /**
   * 超限修剪，对齐上游 `maybeTrim()`：30 分钟节流，超 100MB 时按修改时间升序删到 80MB 以内。
   */
  private static maybeTrim(context: Context): void {
    const now = Date.now();
    if (now - CoverCacheService.lastTrimTime < TRIM_INTERVAL_MS) { return; }
    CoverCacheService.lastTrimTime = now;
    const dir = CoverCacheService.dirOf(context);
    try {
      const names = fileIo.listFileSync(dir);
      const entries: CoverCacheEntry[] = [];
      let total = 0;
      for (let index = 0; index < names.length; index++) {
        const path = `${dir}/${names[index]}`;
        const stat = fileIo.statSync(path);
        total += stat.size;
        entries.push({ path: path, size: stat.size, mtime: stat.mtime * 1000 });
      }
      if (total <= CACHE_MAX_BYTES) { return; }
      entries.sort((left: CoverCacheEntry, right: CoverCacheEntry) => left.mtime - right.mtime);
      for (let index = 0; index < entries.length && total > CACHE_TRIM_TO_BYTES; index++) {
        try {
          fileIo.unlinkSync(entries[index].path);
          total -= entries[index].size;
        } catch (error) {
          AppLog.put(`封面缓存修剪失败 ${error instanceof Error ? error.message : String(error)}`);
        }
      }
    } catch (error) {
      AppLog.put(`封面缓存修剪异常 ${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /**
   * 校验文件存在且长度在 (0, 20MB] 内，返回**可直接交给 `Image()` 的 `file://` 地址**或空串。
   *
   * 必须带 `file://` 前缀：ArkUI 的 `Image` 不像上游 Coil 那样直接吃裸路径，沙箱文件不给
   * 前缀会加载失败（本仓既有铁证见 `components/theme/BackgroundImageManageSheet.ets:21`
   * 与 `data/BookRepository.ets:1083` 等处，所有本地封面都拼 `file://`）。
   * 早先这里返回裸路径，导致缓存命中的封面在 `Image` 里一律失败、`onError` 把
   * `BookCover.imageFailed` 锁死成文字兜底 —— 书架与搜索结果里除「本地导入封面」
   * 之外的封面全都刷不出来，就是这条。
   */
  private static validFile(path: string): string {
    try {
      if (!fileIo.accessSync(path)) { return ''; }
      const size = fileIo.statSync(path).size;
      if (size <= 0 || size > MAX_CACHE_FILE_BYTES) { return ''; }
      return `file://${path}`;
    } catch (error) {
      return '';
    }
  }

  private static isRemoteUrl(url: string): boolean {
    return url.startsWith('http://') || url.startsWith('https://');
  }

  /** 32 位 MD5，对齐上游 `MD5Utils.md5Encode`（封面缓存键用它，不是图片文件名用的中间 16 位）。 */
  private static md5(text: string): string {
    try {
      const md = cryptoFramework.createMd('MD5');
      md.updateSync({ data: new Uint8Array(new util.TextEncoder().encodeInto(text)) });
      const bytes = md.digestSync().data;
      let hex = '';
      for (let index = 0; index < bytes.length; index++) {
        hex += bytes[index].toString(16).padStart(2, '0');
      }
      return hex;
    } catch (error) {
      AppLog.put(`封面缓存键哈希失败 ${error instanceof Error ? error.message : String(error)}`);
      // 哈希不可用时退化为长度 + 末段，保证同名同址映射稳定。
      return `${text.length.toString(16)}${Math.abs(text.length * 31 % 0xffff).toString(16).padStart(4, '0')}`;
    }
  }
}

interface CoverCacheEntry {
  path: string;
  size: number;
  mtime: number;
}
