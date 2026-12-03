/**
 * 由上游 `app/src/main/java/io/legado/app/domain/usecase/AppStartupMaintenanceUseCase.kt`
 * 逐条转换。
 *
 * 上游全文（12 行）：
 * ```
 * class AppStartupMaintenanceUseCase(private val appStartupGateway: AppStartupGateway) {
 *     suspend fun deleteNotShelfBooks() {
 *         appStartupGateway.deleteNotShelfBooks()
 *     }
 * }
 * ```
 */

import { AppStartupGateway } from '../gateway/AppStartupGateway';

export class AppStartupMaintenanceUseCase {
  private readonly gateway: AppStartupGateway;

  constructor(gateway: AppStartupGateway) {
    this.gateway = gateway;
  }

  async deleteNotShelfBooks(): Promise<void> {
    await this.gateway.deleteNotShelfBooks();
  }
}
