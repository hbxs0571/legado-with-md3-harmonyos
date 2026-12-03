/**
 * `AiChatGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/AiChatRepository.kt`。
 *
 * 上游 `AiChatRepository(aiChatDao)` 是 13 个方法的薄转发层，业务规则（新消息
 * `branchIndex = 0`、重新生成时把旧分支全部取消选中、`selectBranch` 先取消兄弟再选中）
 * 全部写在仓储里。本地 `data/AiChatRepository.ets` 已逐条对齐，所以这里只做两件事：
 *
 * 1. `observeXxx()` → 本地 `loadXxx(appContext())`。上游是 Room 的 `Flow`，
 *    本地 relationalStore 没有变更订阅，网关契约已在转换时改成 `Promise` 一次性取全量
 *    （见 `tmp/_d_gwgen.py` 的约定），语义差异只在「不会自动推送更新」。
 * 2. `getBranchCounts` 的形状：上游返回 `Map<String, Int>`，本地仓储返回
 *    `Map<string, number>`，而网关契约声明的是 `Record<string, number>`。
 *    这里做一次显式转换——`Record` 走 JSON 序列化路径时不会被展开成 `{}`，
 *    直接塞 `Map` 会得到空对象。
 */
import { AiChatConversation, AiChatMessage } from '../../model/AiAssistant';
import { AiMessagePart } from '../../model/AiMessageParts';
import { AiChatGateway } from '../../domain/gateway/AiChatGateway';
import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';

export class AiChatGatewayImpl implements AiChatGateway {
  async observeConversations(): Promise<AiChatConversation[]> {
    return appContainer().aiChat.loadConversations(appContext());
  }

  async observeMessages(conversationId: string): Promise<AiChatMessage[]> {
    return appContainer().aiChat.loadMessages(appContext(), conversationId);
  }

  async observeSelectedMessages(conversationId: string): Promise<AiChatMessage[]> {
    return appContainer().aiChat.loadSelectedMessages(appContext(), conversationId);
  }

  async getConversation(id: string): Promise<AiChatConversation | undefined> {
    return appContainer().aiChat.getConversation(appContext(), id);
  }

  /** 上游默认标题 `"New Chat"` 由本地仓储的 `AI_CHAT_DEFAULT_TITLE` 提供。 */
  async createConversation(title?: string | undefined): Promise<AiChatConversation> {
    return title === undefined
      ? appContainer().aiChat.createConversation(appContext())
      : appContainer().aiChat.createConversation(appContext(), title);
  }

  async saveMessage(conversationId: string, role: string, parts: AiMessagePart[],
    parentMessageId?: string | undefined, thinkingDuration?: number | undefined): Promise<AiChatMessage> {
    return appContainer().aiChat.saveMessage(appContext(), conversationId, role, parts,
      parentMessageId, thinkingDuration ?? 0);
  }

  async saveRegeneratedMessage(conversationId: string, role: string, parts: AiMessagePart[],
    parentMessageId: string, thinkingDuration?: number | undefined): Promise<AiChatMessage> {
    return appContainer().aiChat.saveRegeneratedMessage(appContext(), conversationId, role, parts,
      parentMessageId, thinkingDuration ?? 0);
  }

  async selectBranch(messageId: string): Promise<void> {
    await appContainer().aiChat.selectBranch(appContext(), messageId);
  }

  async getBranches(parentMessageId: string): Promise<AiChatMessage[]> {
    return appContainer().aiChat.getBranches(appContext(), parentMessageId);
  }

  /** `Map<string, number>` → `Record<string, number>`，见文件头第 2 条。 */
  async getBranchCounts(conversationId: string): Promise<Record<string, number>> {
    const counts: Map<string, number> =
      await appContainer().aiChat.getBranchCounts(appContext(), conversationId);
    const record: Record<string, number> = {};
    counts.forEach((value: number, key: string) => {
      record[key] = value;
    });
    return record;
  }

  async updateConversationTitle(conversationId: string, title: string): Promise<void> {
    await appContainer().aiChat.updateConversationTitle(appContext(), conversationId, title);
  }

  async updateReasoningLevel(conversationId: string, reasoningLevel: string): Promise<void> {
    await appContainer().aiChat.updateReasoningLevel(appContext(), conversationId, reasoningLevel);
  }

  async deleteConversation(conversationId: string): Promise<void> {
    await appContainer().aiChat.deleteConversation(appContext(), conversationId);
  }
}
