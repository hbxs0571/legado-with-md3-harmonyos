/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/BookExportSettingsGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { BookExportSettings } from '../model/settings/BookExportSettings';

export interface BookExportSettingsGateway {
  readonly currentSettings: BookExportSettings;
  readonly settings: Promise<BookExportSettings>;
  update(transform: (value: BookExportSettings) => BookExportSettings): Promise<void>;
}
