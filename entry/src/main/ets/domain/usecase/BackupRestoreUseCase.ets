/**
 * 由上游 `app/src/main/java/io/legado/app/domain/usecase/BackupRestoreUseCase.kt` 逐条转换。
 *
 * 上游全文（15 行）：
 * ```
 * class BackupRestoreUseCase(private val gateway: BackupRestoreGateway) {
 *     suspend fun backup(path: String?, mode: String) { gateway.backup(path, mode) }
 *     suspend fun restoreLocal(uri: String) { gateway.restoreLocal(uri) }
 * }
 * ```
 */

import { BackupRestoreGateway } from '../gateway/BackupRestoreGateway';

export class BackupRestoreUseCase {
  private readonly gateway: BackupRestoreGateway;

  constructor(gateway: BackupRestoreGateway) {
    this.gateway = gateway;
  }

  async backup(path: string | undefined, mode: string): Promise<void> {
    await this.gateway.backup(path, mode);
  }

  async restoreLocal(uri: string): Promise<void> {
    await this.gateway.restoreLocal(uri);
  }
}
