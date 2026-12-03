/**
 * 由上游 `app/src/main/java/io/legado/app/domain/usecase/WebDavBackupUseCase.kt`
 * 逐条转换。
 *
 * 上游全文（41 行）：
 * ```
 * class WebDavBackupUseCase(private val webDavBackupGateway: WebDavBackupGateway) {
 *     val isJianGuoYun: Boolean get() = webDavBackupGateway.isJianGuoYun
 *     suspend fun refreshConfig() { webDavBackupGateway.syncConfig() }
 *     suspend fun test(): Boolean { webDavBackupGateway.syncConfig(); return webDavBackupGateway.test() }
 *     suspend fun backup() { webDavBackupGateway.syncConfig(); webDavBackupGateway.backup() }
 *     suspend fun getBackupNames(): List<String> {
 *         webDavBackupGateway.syncConfig(); return webDavBackupGateway.getBackupNames()
 *     }
 *     suspend fun getLatestBackup(): WebDavBackup? {
 *         webDavBackupGateway.syncConfig(); return webDavBackupGateway.getLatestBackup()
 *     }
 *     suspend fun restore(name: String) { webDavBackupGateway.syncConfig(); webDavBackupGateway.restore(name) }
 * }
 * ```
 * **每个方法先 `syncConfig()` 再动作**，不是冗余：配置可能在别处改过
 * （设置页/恢复流程），不先同步就会拿旧账号发请求。
 */

import { WebDavBackupGateway } from '../gateway/WebDavBackupGateway';
import { WebDavBackup } from '../model/WebDavBackup';

export class WebDavBackupUseCase {
  private readonly gateway: WebDavBackupGateway;

  constructor(gateway: WebDavBackupGateway) {
    this.gateway = gateway;
  }

  get isJianGuoYun(): boolean {
    return this.gateway.isJianGuoYun;
  }

  async refreshConfig(): Promise<void> {
    await this.gateway.syncConfig();
  }

  async test(): Promise<boolean> {
    await this.gateway.syncConfig();
    return await this.gateway.test();
  }

  async backup(): Promise<void> {
    await this.gateway.syncConfig();
    await this.gateway.backup();
  }

  async getBackupNames(): Promise<string[]> {
    await this.gateway.syncConfig();
    return await this.gateway.getBackupNames();
  }

  async getLatestBackup(): Promise<WebDavBackup | undefined> {
    await this.gateway.syncConfig();
    return await this.gateway.getLatestBackup();
  }

  async restore(name: string): Promise<void> {
    await this.gateway.syncConfig();
    await this.gateway.restore(name);
  }
}
