/**
 * 上游 `data/dao/AiChatDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { BranchCount } from '../entities/BranchCount';
import { AiChatConversation } from '../../model/AiAssistant';
import { AiChatMessage } from '../../model/AiAssistant';

export class AiChatDao {
  /**
   * 上游 `@Query("SELECT * FROM ai_chat_conversations ORDER BY updatedAt DESC")`
   * `fun observeConversations(): Flow<List<AiChatConversation>>`
   */
  static async observeConversations(context: Context): Promise<AiChatConversation[]> {
    const sql: string = 'SELECT * FROM ai_chat_conversations ORDER BY updatedAt DESC';
    const resultSet = await RdbQuery.query(context, sql);
    const list: AiChatConversation[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(AiChatDao.readAiChatConversation(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM ai_chat_messages WHERE conversationId = :conversationId ORDER BY createdAt ASC")`
   * `fun observeMessages(conversationId: String): Flow<List<AiChatMessage>>`
   */
  static async observeMessages(context: Context, conversationId: string): Promise<AiChatMessage[]> {
    const sql: string = 'SELECT * FROM ai_chat_messages WHERE conversationId = ? ORDER BY createdAt ASC';
    const args: RdbValue[] = [conversationId];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: AiChatMessage[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(AiChatDao.readAiChatMessage(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM ai_chat_messages WHERE conversationId = :conversationId AND isSelected = 1 ORDER BY createdAt ASC")`
   * `fun observeSelectedMessages(conversationId: String): Flow<List<AiChatMessage>>`
   */
  static async observeSelectedMessages(context: Context, conversationId: string): Promise<AiChatMessage[]> {
    const sql: string = 'SELECT * FROM ai_chat_messages WHERE conversationId = ? AND isSelected = 1 ORDER BY createdAt ASC';
    const args: RdbValue[] = [conversationId];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: AiChatMessage[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(AiChatDao.readAiChatMessage(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT COUNT(*) FROM ai_chat_messages WHERE parentMessageId = :parentMessageId")`
   * `suspend fun countBranches(parentMessageId: String): Int`
   */
  static async countBranches(context: Context, parentMessageId: string): Promise<number> {
    const sql: string = 'SELECT COUNT(*) FROM ai_chat_messages WHERE parentMessageId = ?';
    const args: RdbValue[] = [parentMessageId];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return 0;
      }
      return RdbCodec.integer(resultSet, 0);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT * FROM ai_chat_messages WHERE parentMessageId = :parentMessageId ORDER BY branchIndex ASC")`
   * `suspend fun getBranches(parentMessageId: String): List<AiChatMessage>`
   */
  static async getBranches(context: Context, parentMessageId: string): Promise<AiChatMessage[]> {
    const sql: string = 'SELECT * FROM ai_chat_messages WHERE parentMessageId = ? ORDER BY branchIndex ASC';
    const args: RdbValue[] = [parentMessageId];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: AiChatMessage[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(AiChatDao.readAiChatMessage(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT parentMessageId, COUNT(*) as cnt FROM ai_chat_messages WHERE conversationId = :conversationId AND parentMessageId IS NOT NULL GROUP BY parentMessageId")`
   * `suspend fun getBranchCounts(conversationId: String): List<BranchCount>`
   */
  static async getBranchCounts(context: Context, conversationId: string): Promise<BranchCount[]> {
    const sql: string = 'SELECT parentMessageId, COUNT(*) as cnt FROM ai_chat_messages WHERE conversationId = ? AND parentMessageId IS NOT NULL GROUP BY parentMessageId';
    const args: RdbValue[] = [conversationId];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BranchCount[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(AiChatDao.readBranchCount(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("UPDATE ai_chat_messages SET isSelected = 0 WHERE conversationId = :conversationId AND createdAt > :afterTimestamp AND role = 'assistant'")`
   * `suspend fun deselectAssistantAfter(conversationId: String, afterTimestamp: Long)`
   */
  static async deselectAssistantAfter(context: Context, conversationId: string, afterTimestamp: number): Promise<void> {
    const sql: string = 'UPDATE ai_chat_messages SET isSelected = 0 WHERE conversationId = ? AND createdAt > ? AND role = \'assistant\'';
    const args: RdbValue[] = [conversationId, afterTimestamp];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("UPDATE ai_chat_messages SET isSelected = 1 WHERE id = :messageId")`
   * `suspend fun selectBranch(messageId: String)`
   */
  static async selectBranch(context: Context, messageId: string): Promise<void> {
    const sql: string = 'UPDATE ai_chat_messages SET isSelected = 1 WHERE id = ?';
    const args: RdbValue[] = [messageId];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("UPDATE ai_chat_messages SET isSelected = 0 WHERE conversationId = :conversationId")`
   * `suspend fun deselectAll(conversationId: String)`
   */
  static async deselectAll(context: Context, conversationId: string): Promise<void> {
    const sql: string = 'UPDATE ai_chat_messages SET isSelected = 0 WHERE conversationId = ?';
    const args: RdbValue[] = [conversationId];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("SELECT * FROM ai_chat_conversations WHERE id = :id")`
   * `suspend fun getConversation(id: String): AiChatConversation?`
   */
  static async getConversation(context: Context, id: string): Promise<AiChatConversation | undefined> {
    const sql: string = 'SELECT * FROM ai_chat_conversations WHERE id = ?';
    const args: RdbValue[] = [id];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return AiChatDao.readAiChatConversation(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT * FROM ai_chat_messages WHERE id = :id")`
   * `suspend fun getMessage(id: String): AiChatMessage?`
   */
  static async getMessage(context: Context, id: string): Promise<AiChatMessage | undefined> {
    const sql: string = 'SELECT * FROM ai_chat_messages WHERE id = ?';
    const args: RdbValue[] = [id];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return AiChatDao.readAiChatMessage(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("UPDATE ai_chat_conversations SET title = :title, updatedAt = :updatedAt WHERE id = :conversationId")`
   * `suspend fun updateConversationTitle(conversationId: String, title: String, updatedAt: Long)`
   */
  static async updateConversationTitle(context: Context, conversationId: string, title: string, updatedAt: number): Promise<void> {
    const sql: string = 'UPDATE ai_chat_conversations SET title = ?, updatedAt = ? WHERE id = ?';
    const args: RdbValue[] = [title, updatedAt, conversationId];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("UPDATE ai_chat_conversations         SET reasoningLevel = :reasoningLevel, updatedAt = :updatedAt         WHERE id = :conversationId")`
   * `suspend fun updateConversationReasoningLevel(conversationId: String, reasoningLevel: String, updatedAt: Long)`
   */
  static async updateConversationReasoningLevel(context: Context, conversationId: string, reasoningLevel: string, updatedAt: number): Promise<void> {
    const sql: string = 'UPDATE ai_chat_conversations\n        SET reasoningLevel = ?, updatedAt = ?\n        WHERE id = ?';
    const args: RdbValue[] = [reasoningLevel, updatedAt, conversationId];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("UPDATE ai_chat_conversations SET updatedAt = :updatedAt WHERE id = :conversationId")`
   * `suspend fun touchConversation(conversationId: String, updatedAt: Long)`
   */
  static async touchConversation(context: Context, conversationId: string, updatedAt: number): Promise<void> {
    const sql: string = 'UPDATE ai_chat_conversations SET updatedAt = ? WHERE id = ?';
    const args: RdbValue[] = [updatedAt, conversationId];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("DELETE FROM ai_chat_conversations WHERE id = :conversationId")`
   * `suspend fun deleteConversation(conversationId: String)`
   */
  static async deleteConversation(context: Context, conversationId: string): Promise<void> {
    const sql: string = 'DELETE FROM ai_chat_conversations WHERE id = ?';
    const args: RdbValue[] = [conversationId];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("DELETE FROM ai_chat_messages WHERE conversationId = :conversationId")`
   * `suspend fun deleteMessagesByConversation(conversationId: String)`
   */
  static async deleteMessagesByConversation(context: Context, conversationId: string): Promise<void> {
    const sql: string = 'DELETE FROM ai_chat_messages WHERE conversationId = ?';
    const args: RdbValue[] = [conversationId];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insertConversation(conversation: AiChatConversation)`
   */
  static async insertConversation(context: Context, conversation: AiChatConversation): Promise<void> {
    const sql: string = 'insert or replace into `ai_chat_conversations` (`id`, `title`, `reasoningLevel`, `modelProfileId`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      conversation.id,
      conversation.title,
      conversation.reasoningLevel,
      conversation.modelProfileId ?? null,
      conversation.createdAt,
      conversation.updatedAt,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insertMessage(message: AiChatMessage)`
   */
  static async insertMessage(context: Context, message: AiChatMessage): Promise<void> {
    const sql: string = 'insert or replace into `ai_chat_messages` (`id`, `conversationId`, `role`, `partsJson`, `createdAt`, `branchIndex`, `isSelected`, `parentMessageId`, `thinkingDuration`) values (?, ?, ?, ?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      message.id,
      message.conversationId,
      message.role,
      message.partsJson,
      message.createdAt,
      message.branchIndex,
      message.isSelected,
      message.parentMessageId ?? null,
      message.thinkingDuration,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  private static readAiChatConversation(resultSet: relationalStore.ResultSet): AiChatConversation {
    return {
      id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id')),
      title: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'title')),
      reasoningLevel: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'reasoningLevel')),
      modelProfileId: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'modelProfileId')),
      createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt')),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt')),
    };
  }
  private static readAiChatMessage(resultSet: relationalStore.ResultSet): AiChatMessage {
    return {
      id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id')),
      conversationId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'conversationId')),
      role: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'role')),
      partsJson: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'partsJson')),
      createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt')),
      branchIndex: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'branchIndex')),
      isSelected: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'isSelected')),
      parentMessageId: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'parentMessageId')),
      thinkingDuration: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'thinkingDuration')),
    };
  }
  private static readBranchCount(resultSet: relationalStore.ResultSet): BranchCount {
    return {
      parentMessageId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'parentMessageId')),
      cnt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'cnt')),
    };
  }
}
