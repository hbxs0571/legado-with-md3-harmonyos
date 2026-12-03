/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/ReadingProgressGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { ReadingProgress } from '../model/ReadingProgress';

export interface ReadingProgressGateway {
  readonly isConfigured: boolean;
  /**
   * 云端进度同步可用性的变更流。
   * 只读一次 isConfigured 会拿到快照：后端的网络初始化晚到或失败时，
   * UI 侧的状态会永久停留在「未配置」。故显式建模成流。
   */
  readonly isConfiguredFlow: Promise<boolean>;
  /**
   * 补齐缺失的云端配置（幂等；已初始化成功时为 no-op）。
   */
  ensureConfigured(): Promise<void>;
  getProgress(name: string, author: string): Promise<ReadingProgress | undefined>;
  uploadProgress(progress: ReadingProgress): Promise<number | undefined>;
}
