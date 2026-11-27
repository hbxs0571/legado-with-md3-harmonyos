import {
  AiChatConversation, AiChatMessage
} from '../model/AiAssistant';
import { AiMessagePart, encodeAiMessageParts } from '../model/AiMessageParts';
import { AiRepository } from './AiRepository';

/** 上游 `AiChatRepository.createConversation` 的默认标题。 */
export const AI_CHAT_DEFAULT_TITLE: string = 'New Chat';

/**
 * 生成消息/会话主键。上游用 `Uuid.random().toString().replace("-", "")`，
 * 本地没有公开的 UUID API，改用「时间戳 base36 + 随机 base36」保证同一毫秒内也不撞。
 */
function newChatId(prefix: string): string {
  const time = Date.now().toString(36);
  const salt = Math.floor(Math.random() * 1e12).toString(36);
  return `${prefix}_${time}${salt}`;
}

/**
 * AI 对话仓储，逐方法对齐上游 `data/repository/AiChatRepository.kt`（135 行）：
 * 会话与消息的增删改、分支（同一父消息下多个助手回答）的选中切换。
 *
 * 与上游的三处差异都源于平台能力：
 * - 上游 `observeConversations` / `observeMessages` 返回 Room 的 Flow（数据库变更自动推送）；
 *   本地 relationalStore 没有变更订阅，改为一次性读，UI 在写入后自己重新加载。
 * - 上游 `getBranchCounts` 返回 `Map<String, Int>`，本地 `AiRepository.getBranchCounts` 返回数组，
 *   这里转成 Map 让调用方与上游写法一致。
 * - 上游 `saveRegeneratedMessage` / `selectBranch` 用 `insertMessage(sibling.copy(...))` 覆盖写，
 *   本地 `AiRepository.saveMessage` 是 `INSERT OR REPLACE`，语义相同。
 */
export class AiChatRepository {
  /** 上游 `AiChatGateway.observeConversations`：按 updatedAt 降序。 */
  static async loadConversations(context: Context): Promise<AiChatConversation[]> {
    return AiRepository.loadConversations(context);
  }

  /** 上游 `AiChatGateway.observeMessages`：全部消息，含未选中的分支。 */
  static async loadMessages(context: Context, conversationId: string): Promise<AiChatMessage[]> {
    return AiRepository.loadMessages(context, conversationId);
  }

  /** 上游 `AiChatGateway.observeSelectedMessages`：只取当前选中的分支。 */
  static async loadSelectedMessages(context: Context, conversationId: string): Promise<AiChatMessage[]> {
    return AiRepository.loadSelectedMessages(context, conversationId);
  }

  static async getConversation(context: Context, id: string): Promise<AiChatConversation | undefined> {
    return AiRepository.getConversation(context, id);
  }

  /** 上游 `createConversation(title = "New Chat")`。 */
  static async createConversation(context: Context,
    title: string = AI_CHAT_DEFAULT_TITLE): Promise<AiChatConversation> {
    const now = Date.now();
    const conversation: AiChatConversation = {
      id: newChatId('chat'),
      title: title,
      reasoningLevel: 'auto',
      modelProfileId: undefined,
      createdAt: now,
      updatedAt: now
    };
    await AiRepository.saveConversation(context, conversation);
    return conversation;
  }

  /**
   * 上游 `saveMessage(conversationId, role, parts, parentMessageId, thinkingDuration)`：
   * 新消息固定 `branchIndex = 0`、`isSelected = true`，写完顺手把会话的 updatedAt 推到当前。
   */
  static async saveMessage(context: Context, conversationId: string, role: string,
    parts: AiMessagePart[], parentMessageId?: string,
    thinkingDuration: number = 0): Promise<AiChatMessage> {
    const now = Date.now();
    const message: AiChatMessage = {
      id: newChatId('message'),
      conversationId: conversationId,
      role: role,
      partsJson: encodeAiMessageParts(parts),
      createdAt: now,
      branchIndex: 0,
      isSelected: true,
      parentMessageId: parentMessageId,
      thinkingDuration: thinkingDuration
    };
    await AiRepository.saveMessage(context, message);
    await AiRepository.touchConversation(context, conversationId, now);
    return message;
  }

  /**
   * 上游 `saveRegeneratedMessage`：重新生成时不是覆盖旧回答，而是把它作为同一父消息下的新分支
   * （`branchIndex = 已有分支数`），并把旧分支全部取消选中。
   */
  static async saveRegeneratedMessage(context: Context, conversationId: string, role: string,
    parts: AiMessagePart[], parentMessageId: string,
    thinkingDuration: number = 0): Promise<AiChatMessage> {
    const branchCount = await AiRepository.countBranches(context, parentMessageId);
    const now = Date.now();
    const siblings = await AiRepository.getBranches(context, parentMessageId);
    for (let index = 0; index < siblings.length; index++) {
      const sibling = siblings[index];
      if (sibling === undefined) {
        continue;
      }
      const deselected: AiChatMessage = {
        id: sibling.id,
        conversationId: sibling.conversationId,
        role: sibling.role,
        partsJson: sibling.partsJson,
        createdAt: sibling.createdAt,
        branchIndex: sibling.branchIndex,
        isSelected: false,
        parentMessageId: sibling.parentMessageId,
        thinkingDuration: sibling.thinkingDuration
      };
      await AiRepository.saveMessage(context, deselected);
    }
    const message: AiChatMessage = {
      id: newChatId('message'),
      conversationId: conversationId,
      role: role,
      partsJson: encodeAiMessageParts(parts),
      createdAt: now,
      branchIndex: branchCount,
      isSelected: true,
      parentMessageId: parentMessageId,
      thinkingDuration: thinkingDuration
    };
    await AiRepository.saveMessage(context, message);
    await AiRepository.touchConversation(context, conversationId, now);
    return message;
  }

  /** 上游 `selectBranch`：先取消同父的全部兄弟，再选中这一条。 */
  static async selectBranch(context: Context, messageId: string): Promise<void> {
    const message = await AiRepository.getMessage(context, messageId);
    if (message === undefined) {
      return;
    }
    const parentId = message.parentMessageId;
    if (parentId === undefined || parentId.length === 0) {
      return;
    }
    const siblings = await AiRepository.getBranches(context, parentId);
    for (let index = 0; index < siblings.length; index++) {
      const sibling = siblings[index];
      if (sibling === undefined) {
        continue;
      }
      const deselected: AiChatMessage = {
        id: sibling.id,
        conversationId: sibling.conversationId,
        role: sibling.role,
        partsJson: sibling.partsJson,
        createdAt: sibling.createdAt,
        branchIndex: sibling.branchIndex,
        isSelected: false,
        parentMessageId: sibling.parentMessageId,
        thinkingDuration: sibling.thinkingDuration
      };
      await AiRepository.saveMessage(context, deselected);
    }
    await AiRepository.selectBranch(context, messageId);
  }

  static async getBranches(context: Context, parentMessageId: string): Promise<AiChatMessage[]> {
    return AiRepository.getBranches(context, parentMessageId);
  }

  /** 上游返回 `Map<String, Int>`，本地 `AiRepository` 返回数组，这里转成 Map。 */
  static async getBranchCounts(context: Context, conversationId: string): Promise<Map<string, number>> {
    const rows = await AiRepository.getBranchCounts(context, conversationId);
    const counts: Map<string, number> = new Map<string, number>();
    for (let index = 0; index < rows.length; index++) {
      const row = rows[index];
      if (row === undefined) {
        continue;
      }
      counts.set(row.parentMessageId, row.count);
    }
    return counts;
  }

  static async updateConversationTitle(context: Context, conversationId: string, title: string): Promise<void> {
    await AiRepository.updateConversationTitle(context, conversationId, title, Date.now());
  }

  static async updateReasoningLevel(context: Context, conversationId: string,
    reasoningLevel: string): Promise<void> {
    await AiRepository.updateConversationReasoningLevel(context, conversationId, reasoningLevel, Date.now());
  }

  /** 上游 `deleteConversation`：先删消息再删会话（本地没有外键级联）。 */
  static async deleteConversation(context: Context, conversationId: string): Promise<void> {
    await AiRepository.deleteMessagesByConversation(context, conversationId);
    await AiRepository.deleteConversation(context, conversationId);
  }
}
