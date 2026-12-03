/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/ReadAloudSettingsGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { ReadAloudSettings } from '../model/settings/ReadAloudSettings';

export interface ReadAloudSettingsGateway {
  readonly currentSettings: ReadAloudSettings;
  readonly settings: Promise<ReadAloudSettings>;
  update(transform: (value: ReadAloudSettings) => ReadAloudSettings): Promise<void>;
}
