/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/AiChatGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { AiChatConversation, AiChatMessage } from '../../model/AiAssistant';
import { AiMessagePart } from '../../model/AiMessageParts';

export interface AiChatGateway {
  observeConversations(): Promise<AiChatConversation[]>;
  observeMessages(conversationId: string): Promise<AiChatMessage[]>;
  observeSelectedMessages(conversationId: string): Promise<AiChatMessage[]>;
  getConversation(id: string): Promise<AiChatConversation | undefined>;
  createConversation(title?: string | undefined): Promise<AiChatConversation>;
  saveMessage(conversationId: string, role: string, parts: AiMessagePart[], parentMessageId?: string | undefined, thinkingDuration?: number | undefined): Promise<AiChatMessage>;
  saveRegeneratedMessage(conversationId: string, role: string, parts: AiMessagePart[], parentMessageId: string, thinkingDuration?: number | undefined): Promise<AiChatMessage>;
  selectBranch(messageId: string): Promise<void>;
  getBranches(parentMessageId: string): Promise<AiChatMessage[]>;
  getBranchCounts(conversationId: string): Promise<Record<string, number>>;
  updateConversationTitle(conversationId: string, title: string): Promise<void>;
  updateReasoningLevel(conversationId: string, reasoningLevel: string): Promise<void>;
  deleteConversation(conversationId: string): Promise<void>;
}
