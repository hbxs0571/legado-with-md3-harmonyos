/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/ChangeSourceSettingsGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { ChangeSourceMigrationOptions } from '../../bookSource/ChangeSourceCoordinator';
import { ChangeSourceSettings } from '../model/settings/ChangeSourceSettings';

export interface ChangeSourceSettingsGateway {
  readonly currentSettings: ChangeSourceSettings;
  readonly settings: Promise<ChangeSourceSettings>;
  update(transform: (value: ChangeSourceSettings) => ChangeSourceSettings): Promise<void>;
  setMigrationOptions(options: ChangeSourceMigrationOptions): Promise<void>;
}
