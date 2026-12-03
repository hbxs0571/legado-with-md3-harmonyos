/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/ImportBookSettingsGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { ImportBookSettings } from '../model/settings/ImportBookSettings';

export interface ImportBookSettingsGateway {
  readonly currentSettings: ImportBookSettings;
  readonly settings: Promise<ImportBookSettings>;
  update(transform: (value: ImportBookSettings) => ImportBookSettings): Promise<void>;
}
