/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/BookshelfAutoGroupGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { BookshelfAutoGroupApplyResult, BookshelfAutoGroupOptions, BookshelfAutoGroupPlan, BookshelfAutoGroupSource } from '../model/BookshelfAutoGroup';

export interface BookshelfAutoGroupGateway {
  loadSource(): Promise<BookshelfAutoGroupSource>;
  /**
   * Applies the complete plan atomically.
   */
  applyPlan(plan: BookshelfAutoGroupPlan, options: BookshelfAutoGroupOptions): Promise<BookshelfAutoGroupApplyResult>;
}
