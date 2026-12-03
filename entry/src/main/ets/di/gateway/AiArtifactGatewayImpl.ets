/**
 * `AiArtifactGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/AiArtifactRepository.kt`。
 *
 * 上游 `AiArtifactRepository(aiArtifactDao)` 是纯转发层，没有任何业务规则
 * （缓存键比对、状态判定都在 DAO 的 SQL 里）。本地 `data/AiRepository.ets` 已逐条
 * 转发到 `AiArtifactDao`，所以这里只做形状适配：
 *
 * - `observeBookArtifacts()` 上游是 Room `Flow`，本地是一次性读取（契约已改成 `Promise`）。
 * - `getArtifactsByContentHash` 的 `limit` 上游默认 `20`，接口里是可选参数，
 *   缺省时补 20——不能传 0，`limit 0` 会一条都不返回。
 */
import { AiArtifact } from '../../model/AiAssistant';
import { AiArtifactGateway } from '../../domain/gateway/AiArtifactGateway';
import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';

/** 上游 `AiArtifactGateway.getArtifactsByContentHash(..., limit: Int = 20)` 的默认值。 */
const DEFAULT_CONTENT_HASH_LIMIT = 20;

export class AiArtifactGatewayImpl implements AiArtifactGateway {
  async observeBookArtifacts(bookUrl: string, taskType: string): Promise<AiArtifact[]> {
    return appContainer().ai.observeBookArtifacts(appContext(), bookUrl, taskType);
  }

  async getCachedArtifact(bookUrl: string, chapterIndex: number | undefined, taskType: string,
    contentHash: string, promptHash: string, modelProfileId: string): Promise<AiArtifact | undefined> {
    return appContainer().ai.getCachedArtifact(appContext(), bookUrl, chapterIndex, taskType,
      contentHash, promptHash, modelProfileId);
  }

  async getArtifactsByContentHash(bookUrl: string, chapterIndex: number, taskType: string,
    contentHash: string, limit?: number | undefined): Promise<AiArtifact[]> {
    return appContainer().ai.queryArtifactsByContentHash(appContext(), bookUrl, taskType,
      chapterIndex, contentHash, limit ?? DEFAULT_CONTENT_HASH_LIMIT);
  }

  async upsertArtifact(artifact: AiArtifact): Promise<void> {
    await appContainer().ai.saveArtifact(appContext(), artifact);
  }
}
