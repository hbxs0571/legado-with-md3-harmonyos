/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/AiArtifactGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { AiArtifact } from '../../model/AiAssistant';

export interface AiArtifactGateway {
  observeBookArtifacts(bookUrl: string, taskType: string): Promise<AiArtifact[]>;
  getCachedArtifact(bookUrl: string, chapterIndex: number | undefined, taskType: string, contentHash: string, promptHash: string, modelProfileId: string): Promise<AiArtifact | undefined>;
  getArtifactsByContentHash(bookUrl: string, chapterIndex: number, taskType: string, contentHash: string, limit?: number | undefined): Promise<AiArtifact[]>;
  upsertArtifact(artifact: AiArtifact): Promise<void>;
}
