/**
 * 上游 `data/dao/AiMemoryDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { AiMemory } from '../../model/AiAssistant';

export class AiMemoryDao {
  /**
   * 上游 `@Query("SELECT * FROM ai_memory WHERE conversationId = :conversationId ORDER BY updatedAt DESC")`
   * `fun observeByConversation(conversationId: String): Flow<List<AiMemory>>`
   */
  static async observeByConversation(context: Context, conversationId: string): Promise<AiMemory[]> {
    const sql: string = 'SELECT * FROM ai_memory WHERE conversationId = ? ORDER BY updatedAt DESC';
    const args: RdbValue[] = [conversationId];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: AiMemory[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(AiMemoryDao.readAiMemory(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM ai_memory WHERE conversationId = '' ORDER BY updatedAt DESC")`
   * `fun observeGlobal(): Flow<List<AiMemory>>`
   */
  static async observeGlobal(context: Context): Promise<AiMemory[]> {
    const sql: string = 'SELECT * FROM ai_memory WHERE conversationId = \'\' ORDER BY updatedAt DESC';
    const resultSet = await RdbQuery.query(context, sql);
    const list: AiMemory[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(AiMemoryDao.readAiMemory(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM ai_memory WHERE conversationId = :conversationId")`
   * `suspend fun getByConversation(conversationId: String): List<AiMemory>`
   */
  static async getByConversation(context: Context, conversationId: string): Promise<AiMemory[]> {
    const sql: string = 'SELECT * FROM ai_memory WHERE conversationId = ?';
    const args: RdbValue[] = [conversationId];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: AiMemory[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(AiMemoryDao.readAiMemory(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM ai_memory WHERE conversationId = ''")`
   * `suspend fun getGlobal(): List<AiMemory>`
   */
  static async getGlobal(context: Context): Promise<AiMemory[]> {
    const sql: string = 'SELECT * FROM ai_memory WHERE conversationId = \'\'';
    const resultSet = await RdbQuery.query(context, sql);
    const list: AiMemory[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(AiMemoryDao.readAiMemory(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("DELETE FROM ai_memory WHERE conversationId = :conversationId AND `key` = :key")`
   * `suspend fun delete(conversationId: String, key: String)`
   */
  static async delete(context: Context, conversationId: string, key: string): Promise<void> {
    const sql: string = 'DELETE FROM ai_memory WHERE conversationId = ? AND `key` = ?';
    const args: RdbValue[] = [conversationId, key];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("DELETE FROM ai_memory WHERE conversationId = :conversationId")`
   * `suspend fun deleteAllForConversation(conversationId: String)`
   */
  static async deleteAllForConversation(context: Context, conversationId: string): Promise<void> {
    const sql: string = 'DELETE FROM ai_memory WHERE conversationId = ?';
    const args: RdbValue[] = [conversationId];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun upsert(memory: AiMemory)`
   */
  static async upsert(context: Context, memory: AiMemory): Promise<void> {
    const sql: string = 'insert or replace into `ai_memory` (`conversationId`, `key`, `value`, `updatedAt`) values (?, ?, ?, ?)';
    const args: RdbValue[] = [
      memory.conversationId,
      memory.key,
      memory.value,
      memory.updatedAt,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  private static readAiMemory(resultSet: relationalStore.ResultSet): AiMemory {
    return {
      conversationId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'conversationId')),
      key: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'key')),
      value: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'value')),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt')),
    };
  }
}
