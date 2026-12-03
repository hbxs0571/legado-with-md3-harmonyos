/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/DatabaseMaintenanceGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 *
 * 唯一偏离上游签名的一处：上游 `shrink(): Unit` 是同步的
 * （`DatabaseMaintenanceRepository.kt:14` 直接 `execSQL("VACUUM")`），
 * 本地 `relationalStore` 只有异步的 `executeSql`（`RdbStore.executeSql` 返回 `Promise<void>`，
 * 无同步版本），因此这里返回 `Promise<void>`。这是平台能力差异，不是语义放松：
 * 调用方照旧「发起后不依赖返回值」，只是能拿到失败。
 */

export interface DatabaseMaintenanceGateway {
  shrink(): Promise<void>;
}
