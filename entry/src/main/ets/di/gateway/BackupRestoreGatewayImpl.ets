/**
 * `BackupRestoreGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/BackupRestoreRepository.kt`：
 *
 * ```kotlin
 * override suspend fun backup(path: String?, mode: String) {
 *     withContext(Dispatchers.IO) { Backup.backupLocked(appCtx, path, mode) }
 * }
 * override suspend fun restoreLocal(uri: String) {
 *     withContext(Dispatchers.IO) { Restore.restore(appCtx, uri.toUri()) }
 * }
 * ```
 *
 * 真正的编排在 `help/storage/BackupRunner.ets`（等价上游 `help/storage/Backup.kt` +
 * `Restore.kt`），这里只做转发。之所以不让网关自己写编排：
 * `WebDavBackupGatewayImpl.backup()` 也要走同一条建包 + 上传流水线，
 * 两处各写一份必然漂移。
 */
import { appContext } from '../AppContext';
import { BackupRunner } from '../../help/storage/BackupRunner';
import { BackupRestoreGateway } from '../../domain/gateway/BackupRestoreGateway';

export class BackupRestoreGatewayImpl implements BackupRestoreGateway {
  async backup(path: string | undefined, mode: string): Promise<void> {
    await BackupRunner.backupLocked(appContext(), path, mode);
  }

  async restoreLocal(uri: string): Promise<void> {
    await BackupRunner.restoreLocalLocked(appContext(), uri);
  }
}
