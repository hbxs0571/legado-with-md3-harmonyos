/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/CloudTtsEngineGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { CloudTtsEngine } from '../../model/CloudTtsModels';

export interface CloudTtsEngineGateway {
  observeAll(): Promise<CloudTtsEngine[]>;
  getAll(): Promise<CloudTtsEngine[]>;
  get(id: string): Promise<CloudTtsEngine | undefined>;
  upsert(engine: CloudTtsEngine): Promise<void>;
  delete(engine: CloudTtsEngine): Promise<void>;
}
