/**
 * 由上游 `app/src/main/java/io/legado/app/domain/usecase/ShrinkDatabaseUseCase.kt` 逐条转换。
 *
 * 上游全文（11 行）：
 * ```
 * class ShrinkDatabaseUseCase(private val databaseMaintenanceGateway: DatabaseMaintenanceGateway) {
 *     fun execute() {
 *         databaseMaintenanceGateway.shrink()
 *     }
 * }
 * ```
 * 上游 `shrink()` 同步；本地网关返回 `Promise<void>`（`relationalStore` 无同步 `executeSql`，
 * 见 `DatabaseMaintenanceGateway.ets` 文件头），所以这里也返回 Promise。
 */

import { DatabaseMaintenanceGateway } from '../gateway/DatabaseMaintenanceGateway';

export class ShrinkDatabaseUseCase {
  private readonly gateway: DatabaseMaintenanceGateway;

  constructor(gateway: DatabaseMaintenanceGateway) {
    this.gateway = gateway;
  }

  async execute(): Promise<void> {
    await this.gateway.shrink();
  }
}
