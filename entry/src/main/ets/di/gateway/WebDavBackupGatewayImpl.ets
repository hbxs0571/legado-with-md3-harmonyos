/**
 * `WebDavBackupGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/WebDavBackupRepository.kt`：
 *
 * ```kotlin
 * class WebDavBackupRepository : WebDavBackupGateway {
 *     override val isJianGuoYun: Boolean get() = AppWebDav.isJianGuoYun
 *     override suspend fun syncConfig() = withContext(IO) { AppWebDav.upConfig() }
 *     override suspend fun test(): Boolean = withContext(IO) { AppWebDav.testWebDav() }
 *     override suspend fun backup() = withContext(IO) { Backup.backupLocked(appCtx, path = null, mode = "webdav") }
 *     override suspend fun getBackupNames(): List<String> = withContext(IO) { AppWebDav.getBackupNames() }
 *     override suspend fun getLatestBackup(): WebDavBackup? =
 *         withContext(IO) { AppWebDav.lastBackUp().getOrThrow()?.let { WebDavBackup(it.displayName, it.lastModify) } }
 *     override suspend fun restore(name: String) = withContext(IO) { AppWebDav.restoreWebDav(name) }
 * }
 * ```
 *
 * 本地对应物：
 * - `lib/WebDavConfig.ets` 的 `WebDavConfigStore` + `buildWebDavRootUrl`（等价 `AppWebDav` 的配置侧）；
 * - `lib/WebDavSync.ets`（等价 `AppWebDav` 的协议侧：`testWebDav` / `getBackupNames` /
 *   `lastBackUp` / `restoreWebDav` 的等价物都在这里）；
 * - `help/storage/BackupRunner.ets`（等价 `Backup.kt`，`backup()` 走 `mode = "webdav"` 那一支）。
 *
 * 两处不是直转：
 * - `syncConfig()`：上游 `AppWebDav.upConfig()` 的作用是「配置变更时重建授权对象并把四个目录建好」。
 *   本地每次操作都新建 `WebDav` 会话（没有长驻授权对象），所以配置侧无需初始化；
 *   建目录的副作用由 `WebDavSync.test()` 承担，这里转发它，行为等价。
 * - `getLatestBackup()`：上游 `lastBackUp()` 返回 `Result`，失败 `.getOrThrow()` 抛出；
 *   本地 `WebDavSync.latestBackup` 已经把失败包成 `WebDavError` 抛出，语义一致。
 *   字段名 `lastModified` → `lastModify`（领域模型沿用上游命名）。
 *
 * `isJianGuoYun` 是同步 getter，而本地配置是异步读 preferences，所以维护一份静态缓存：
 * 每次异步方法入口刷新它；从未刷新过时按「空串」处理（空 url 走默认地址，就是坚果云）。
 */
import { fileIo } from '@kit.CoreFileKit';
import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';
import { BackupRunner, BACKUP_MODE_WEBDAV } from '../../help/storage/BackupRunner';
import { WebDavSync, WebDavBackupInfo, WebDavTestResult } from '../../lib/WebDavSync';
import {
  WebDavConfigStore,
  WebDavSettings,
  buildWebDavRootUrl,
  WEBDAV_DEFAULT_URL
} from '../../lib/WebDavConfig';
import { WebDavBackup } from '../../domain/model/WebDavBackup';
import { WebDavBackupGateway } from '../../domain/gateway/WebDavBackupGateway';

export class WebDavBackupGatewayImpl implements WebDavBackupGateway {
  /**
   * 最近一次读到的根地址，供同步 getter `isJianGuoYun` 使用。
   * 空串表示还没读过——此时 `buildWebDavRootUrl` 会用默认地址，等价于坚果云。
   */
  private static cachedRootUrl: string = '';

  /** 上游 `AppWebDav.isJianGuoYun get() = rootWebDavUrl.startsWith(defaultWebDavUrl, true)`。 */
  get isJianGuoYun(): boolean {
    if (WebDavBackupGatewayImpl.cachedRootUrl.length === 0) {
      return true;
    }
    return WebDavBackupGatewayImpl.cachedRootUrl.startsWith(WEBDAV_DEFAULT_URL);
  }

  /** 读取当前配置并刷新同步缓存。 */
  private static async refreshConfig(context: Context): Promise<WebDavSettings> {
    const settings: WebDavSettings = await WebDavConfigStore.load(context);
    WebDavBackupGatewayImpl.cachedRootUrl = buildWebDavRootUrl(settings);
    return settings;
  }

  async syncConfig(): Promise<void> {
    const context: Context = appContext();
    await WebDavBackupGatewayImpl.refreshConfig(context);
    // 上游 `upConfig()` 成功路径会把四个目录建好；本地等价动作用 `WebDavSync.test()`。
    // 失败不影响后续操作（每次操作都新建会话），所以只记日志。
    const result: WebDavTestResult = await WebDavSync.test(context);
    if (!result.ok) {
      console.error(`[WebDavBackupGatewayImpl] 初始化 WebDAV 配置失败: ${result.message}`);
    }
  }

  async test(): Promise<boolean> {
    const context: Context = appContext();
    await WebDavBackupGatewayImpl.refreshConfig(context);
    const result: WebDavTestResult = await WebDavSync.test(context);
    return result.ok;
  }

  async backup(): Promise<void> {
    const context: Context = appContext();
    await WebDavBackupGatewayImpl.refreshConfig(context);
    await BackupRunner.backupLocked(context, undefined, BACKUP_MODE_WEBDAV);
  }

  async getBackupNames(): Promise<string[]> {
    const context: Context = appContext();
    await WebDavBackupGatewayImpl.refreshConfig(context);
    return await WebDavSync.listBackups(context);
  }

  async getLatestBackup(): Promise<WebDavBackup | undefined> {
    const context: Context = appContext();
    await WebDavBackupGatewayImpl.refreshConfig(context);
    const info: WebDavBackupInfo | undefined = await WebDavSync.latestBackup(context);
    if (info === undefined) {
      return undefined;
    }
    return { name: info.name, lastModify: info.lastModified };
  }

  async restore(name: string): Promise<void> {
    const context: Context = appContext();
    await WebDavBackupGatewayImpl.refreshConfig(context);
    const zipPath: string = `${context.cacheDir}/legado-webdav-restore-${Date.now()}.zip`;
    try {
      await WebDavSync.downloadBackup(context, name, zipPath);
      const selection = await appContainer().backup.prepareBackupArchive(context, zipPath);
      try {
        await BackupRunner.restoreSelectionLocked(context, selection);
      } finally {
        await appContainer().backup.discardSelection(selection);
      }
    } finally {
      try {
        fileIo.unlinkSync(zipPath);
      } catch (error) {
        console.error(`[WebDavBackupGatewayImpl] 清理临时 zip 失败: ${error}`);
      }
    }
  }
}
