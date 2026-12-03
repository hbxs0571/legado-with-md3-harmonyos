/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/BackupSettingsGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { BackupSettings } from '../model/settings/BackupSettings';

export interface BackupSettingsGateway {
  readonly currentSettings: BackupSettings;
  readonly settings: Promise<BackupSettings>;
  update(transform: (value: BackupSettings) => BackupSettings): Promise<void>;
}
