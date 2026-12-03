/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/AiMemoryGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { AiMemory } from '../../model/AiAssistant';

export interface AiMemoryGateway {
  observeByConversation(conversationId: string): Promise<AiMemory[]>;
  observeGlobal(): Promise<AiMemory[]>;
  getByConversation(conversationId: string): Promise<AiMemory[]>;
  getGlobal(): Promise<AiMemory[]>;
  getForPrompt(conversationId: string): Promise<AiMemory[]>;
  upsert(memory: AiMemory): Promise<void>;
  delete(conversationId: string, key: string): Promise<void>;
  deleteAllForConversation(conversationId: string): Promise<void>;
}
