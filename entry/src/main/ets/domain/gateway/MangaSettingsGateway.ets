/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/MangaSettingsGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { MangaSettings } from '../model/settings/MangaSettings';

export interface MangaSettingsGateway {
  readonly currentSettings: MangaSettings;
  readonly settings: Promise<MangaSettings>;
  update(transform: (value: MangaSettings) => MangaSettings): Promise<void>;
}
