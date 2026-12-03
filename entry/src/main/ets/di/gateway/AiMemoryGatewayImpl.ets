/**
 * `AiMemoryGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/AiMemoryRepository.kt`。
 *
 * 上游除了转发 DAO 之外只有两处真实语义，都在这里照做：
 *
 * 1. `upsert` 会先 `memory.copy(updatedAt = System.currentTimeMillis())` 再落库
 *    （`AiMemoryRepository.kt:37`）。本地 `data/AiRepository.ets:224 upsertMemory`
 *    直接落传入对象、不刷新时间戳，所以时间戳在这一层补——**不补的话记忆排序
 *    （DAO 按 updatedAt 降序）会一直停在写入时的旧值，等于排序失效**。
 * 2. `getForPrompt` 返回「全局记忆 + 本会话记忆」，会话 id 为空白时只取全局
 *    （`AiMemoryRepository.kt:40-50`）。
 *
 * `observeByConversation` / `observeGlobal` 上游是 Room `Flow`，本地一次性读取
 * （契约已改成 `Promise`），与 `getByConversation` / `getGlobal` 等价。
 */
import { AiMemory } from '../../model/AiAssistant';
import { AiMemoryGateway } from '../../domain/gateway/AiMemoryGateway';
import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';

export class AiMemoryGatewayImpl implements AiMemoryGateway {
  async observeByConversation(conversationId: string): Promise<AiMemory[]> {
    return appContainer().ai.loadMemory(appContext(), conversationId);
  }

  async observeGlobal(): Promise<AiMemory[]> {
    return appContainer().ai.loadGlobalMemory(appContext());
  }

  async getByConversation(conversationId: string): Promise<AiMemory[]> {
    return appContainer().ai.loadMemory(appContext(), conversationId);
  }

  async getGlobal(): Promise<AiMemory[]> {
    return appContainer().ai.loadGlobalMemory(appContext());
  }

  /** 上游 `AiMemoryRepository.kt:40-50`：`global + scoped`，会话 id 空白时只取全局。 */
  async getForPrompt(conversationId: string): Promise<AiMemory[]> {
    const global: AiMemory[] = await appContainer().ai.loadGlobalMemory(appContext());
    if (conversationId.trim().length === 0) {
      return global;
    }
    const scoped: AiMemory[] = await appContainer().ai.loadMemory(appContext(), conversationId);
    return global.concat(scoped);
  }

  /** 上游 `AiMemoryRepository.kt:37`：写入前把 `updatedAt` 刷成当前时间。 */
  async upsert(memory: AiMemory): Promise<void> {
    const next: AiMemory = {
      conversationId: memory.conversationId,
      key: memory.key,
      value: memory.value,
      updatedAt: Date.now(),
    };
    await appContainer().ai.upsertMemory(appContext(), next);
  }

  async delete(conversationId: string, key: string): Promise<void> {
    await appContainer().ai.deleteMemory(appContext(), conversationId, key);
  }

  async deleteAllForConversation(conversationId: string): Promise<void> {
    await appContainer().ai.deleteMemoryForConversation(appContext(), conversationId);
  }
}
