/**
 * `DatabaseMaintenanceGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/DatabaseMaintenanceRepository.kt`：
 *
 * ```kotlin
 * class DatabaseMaintenanceRepository(private val appDatabase: AppDatabase) : DatabaseMaintenanceGateway {
 *     override fun shrink() {
 *         appDatabase.openHelper.writableDatabase.execSQL("VACUUM")
 *     }
 * }
 * ```
 *
 * 上游由 `DownloadCacheConfigViewModel.kt:24` 注入、`ShrinkDatabaseUseCase` 转发，
 * 触发点是「下载缓存设置页」的整理数据库按钮。
 *
 * 本地 `relationalStore` 无同步执行接口，走 `RdbQuery.execute(context, 'VACUUM')`
 * （全工程唯一 RdbStore 入口，`data/RdbQuery.ets:131`）；
 * `AppDownloadCacheSettingsPage.ets:131` 原本就是这么调的，这里只是把它收进网关。
 */
import { DatabaseMaintenanceGateway } from '../../domain/gateway/DatabaseMaintenanceGateway';
import { RdbQuery } from '../../data/repository/RdbQuery';
import { appContext } from '../AppContext';

export class DatabaseMaintenanceGatewayImpl implements DatabaseMaintenanceGateway {
  async shrink(): Promise<void> {
    await RdbQuery.execute(appContext(), 'VACUUM');
  }
}
