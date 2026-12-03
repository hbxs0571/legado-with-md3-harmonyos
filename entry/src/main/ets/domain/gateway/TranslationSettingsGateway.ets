/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/TranslationSettingsGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { TranslationSettings } from '../model/settings/TranslationSettings';

export interface TranslationSettingsGateway {
  readonly currentSettings: TranslationSettings;
  readonly settings: Promise<TranslationSettings>;
  update(transform: (value: TranslationSettings) => TranslationSettings): Promise<void>;
}
