/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/HomepageSettingsGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { HomepageSettings } from '../model/settings/HomepageSettings';

export interface HomepageSettingsGateway {
  readonly currentSettings: HomepageSettings;
  readonly settings: Promise<HomepageSettings>;
  setHiddenSourceUrlsJson(value: string): Promise<void>;
}
