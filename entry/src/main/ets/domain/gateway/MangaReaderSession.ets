/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/MangaReaderSession.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { MangaSessionCommand, MangaSessionEvent, MangaSessionState } from '../model/manga/MangaReaderSessionModels';

export interface MangaReaderSession {
  readonly state: Promise<MangaSessionState>;
  readonly events: Promise<MangaSessionEvent>;
  execute(command: MangaSessionCommand): Promise<void>;
}
