/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/OtherSettingsGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { OtherSettings } from '../model/settings/OtherSettings';

export interface OtherSettingsGateway {
  readonly currentSettings: OtherSettings;
  readonly settings: Promise<OtherSettings>;
  update(transform: (value: OtherSettings) => OtherSettings): Promise<void>;
}
