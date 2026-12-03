/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/BookshelfSettingsGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { BookshelfSettings } from '../model/settings/BookshelfSettings';

export interface BookshelfSettingsGateway {
  readonly currentSettings: BookshelfSettings;
  readonly settings: Promise<BookshelfSettings>;
  update(transform: (value: BookshelfSettings) => BookshelfSettings): Promise<void>;
}
