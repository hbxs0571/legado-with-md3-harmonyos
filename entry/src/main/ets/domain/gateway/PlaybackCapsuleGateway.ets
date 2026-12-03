/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/PlaybackCapsuleGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { PlaybackCapsuleSource, PlaybackCapsuleState } from '../model/PlaybackCapsuleState';

export interface PlaybackCapsuleGateway {
  readonly state: Promise<PlaybackCapsuleState>;
  setSessionAvailable(source: PlaybackCapsuleSource, available: boolean): void;
  /**
   * 已加载但尚未启动服务的有声书，作为可恢复的暂停会话。
   */
  prepareAudioBook(bookUrl: string): void;
  clearPreparedAudioBook(bookUrl: string): void;
  togglePause(source: PlaybackCapsuleSource): void;
  stop(source: PlaybackCapsuleSource): void;
}
