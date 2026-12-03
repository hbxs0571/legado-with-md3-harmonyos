/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/HomepageModulesGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { CustomSetItem, ModuleItem } from '../model/HomepageModels';

export interface HomepageModulesGateway {
  flowEnabled(): Promise<ModuleItem[]>;
  flowAll(): Promise<ModuleItem[]>;
  flowBySource(sourceUrl: string): Promise<ModuleItem[]>;
  getById(id: string): Promise<ModuleItem | undefined>;
  upsertAll(modules: ModuleItem[]): Promise<void>;
  setEnabled(id: string, enabled: boolean): Promise<void>;
  setSortOrder(id: string, order: number): Promise<void>;
  batchSetSortOrders(orders: Record<string, number>): Promise<void>;
  setCustomSetId(id: string, setId: string | undefined): Promise<void>;
  setCustomSetTitle(id: string, title: string | undefined): Promise<void>;
  delete(id: string): Promise<void>;
  deleteStale(sourceUrl: string, currentIds: string[]): Promise<void>;
  flowCustomSets(): Promise<CustomSetItem[]>;
  getCustomSetById(id: string): Promise<CustomSetItem | undefined>;
  upsertCustomSet(set: CustomSetItem): Promise<void>;
  setCustomSetSortOrder(id: string, order: number): Promise<void>;
  batchSetCustomSetSortOrders(orders: Record<string, number>): Promise<void>;
  createCustomSet(name: string): Promise<CustomSetItem>;
  renameCustomSet(id: string, name: string): Promise<void>;
  deleteCustomSet(id: string): Promise<void>;
}
