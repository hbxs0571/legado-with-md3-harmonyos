import { relationalStore } from '@kit.ArkData';
import {
  AiArtifact, AiChatConversation, AiChatMessage, AiMemory, AiModelProfile,
  AiPromptPreset, AiProviderProfile, AiTaskPreset, AI_ARTIFACT_STATUS_SUCCESS
} from '../model/AiAssistant';
import { RdbStore } from './RdbStore';
import { RdbCodec } from './RdbCodec';

/** 上游 `AiChatDao.BranchCount`：按父消息聚合的分支数。 */
export interface AiBranchCount {
  parentMessageId: string;
  count: number;
}

/**
 * AI 助手域仓储，逐方法对齐上游五个 DAO：
 * - `data/dao/AiProfileDao.kt`      → 本类 `loadProviders` / `loadModels` / `loadTaskPresets` 等
 * - `data/dao/AiChatDao.kt`         → 本类 `loadConversations` / `loadMessages` / `selectBranch` 等
 * - `data/dao/AiMemoryDao.kt`       → 本类 `loadMemory` / `upsertMemory` / `deleteMemory` 等
 * - `data/dao/AiArtifactDao.kt`     → 本类 `getCachedArtifact` / `queryArtifacts` 等
 * - `data/dao/AiPromptPresetDao.kt` → 本类 `loadPromptPresets` / `upsertPromptPreset` 等
 *
 * 上游用 Room 的 Flow 做观察，本地没有 Flow：调用方按需 load 并在写后重新 load，
 * 与工程里其它仓储（ReaderBookmarkRepository / CastRepository 等）同一套做法。
 * 所有写方法都返回 Promise，且整表重写用事务，保证并发调用不互相踩。
 */
export class AiRepository {
  // ---------------- 服务商 / 模型 / 任务预设（AiProfileDao） ----------------

  /** 上游 `AiProfileDao.observeProviders`：按 createdAt 升序。 */
  static async loadProviders(context: Context): Promise<AiProviderProfile[]> {
    return AiRepository.queryProviders(context, 'SELECT * FROM ai_provider_profiles ORDER BY createdAt');
  }

  static async getProvider(context: Context, id: string): Promise<AiProviderProfile | undefined> {
    const rows = await AiRepository.queryProviders(
      context, 'SELECT * FROM ai_provider_profiles WHERE id = ? LIMIT 1', [id]);
    return rows.length > 0 ? rows[0] : undefined;
  }

  /** 上游 `AiProfileDao.countProviders`。 */
  static async countProviders(context: Context): Promise<number> {
    try {
      const store = await RdbStore.getStore(context);
      const resultSet = await store.querySql('SELECT COUNT(*) FROM ai_provider_profiles');
      try {
        return resultSet.goToFirstRow() ? resultSet.getLong(0) : 0;
      } finally {
        resultSet.close();
      }
    } catch (error) {
      AiRepository.logError('统计 AI 服务商失败', error);
      return 0;
    }
  }

  static async saveProvider(context: Context, provider: AiProviderProfile): Promise<void> {
    const values: relationalStore.ValuesBucket = {
      'id': provider.id,
      'name': provider.name,
      'protocol': provider.protocol,
      'baseUrl': provider.baseUrl,
      'modelsUrl': AiRepository.nullable(provider.modelsUrl),
      'apiKey': provider.apiKey,
      'authType': provider.authType,
      'secretRef': AiRepository.nullable(provider.secretRef),
      'headersJson': AiRepository.nullable(provider.headersJson),
      'chatPath': AiRepository.nullable(provider.chatPath),
      'responsesPath': AiRepository.nullable(provider.responsesPath),
      'messagesPath': AiRepository.nullable(provider.messagesPath),
      'modelsPath': AiRepository.nullable(provider.modelsPath),
      'customHeadersJson': AiRepository.nullable(provider.customHeadersJson),
      'enabled': provider.enabled ? 1 : 0,
      'createdAt': provider.createdAt,
      'updatedAt': provider.updatedAt
    };
    await AiRepository.insert(context, 'ai_provider_profiles', values);
  }

  static async deleteProvider(context: Context, providerId: string): Promise<void> {
    await AiRepository.execute(context,
      'DELETE FROM ai_provider_profiles WHERE id = ?', [providerId]);
  }

  /** 上游 `AiProfileDao.observeModels`：按 sortNumber、createdAt 升序。 */
  static async loadModels(context: Context): Promise<AiModelProfile[]> {
    return AiRepository.queryModels(context,
      'SELECT * FROM ai_model_profiles ORDER BY sortNumber, createdAt');
  }

  static async getModel(context: Context, id: string): Promise<AiModelProfile | undefined> {
    const rows = await AiRepository.queryModels(context,
      'SELECT * FROM ai_model_profiles WHERE id = ? LIMIT 1', [id]);
    return rows.length > 0 ? rows[0] : undefined;
  }

  static async loadModelsByProvider(context: Context, providerId: string): Promise<AiModelProfile[]> {
    return AiRepository.queryModels(context,
      'SELECT * FROM ai_model_profiles WHERE providerId = ? ORDER BY sortNumber, createdAt', [providerId]);
  }

  static async saveModel(context: Context, model: AiModelProfile): Promise<void> {
    const values: relationalStore.ValuesBucket = {
      'id': model.id,
      'providerId': model.providerId,
      'displayName': model.displayName,
      'modelId': model.modelId,
      'contextWindow': model.contextWindow,
      'maxOutputTokens': model.maxOutputTokens,
      'capabilities': model.capabilities,
      'defaultParamsJson': AiRepository.nullable(model.defaultParamsJson),
      'enabled': model.enabled ? 1 : 0,
      'sortNumber': model.sortNumber,
      'createdAt': model.createdAt,
      'updatedAt': model.updatedAt
    };
    await AiRepository.insert(context, 'ai_model_profiles', values);
  }

  static async deleteModel(context: Context, modelId: string): Promise<void> {
    await AiRepository.execute(context, 'DELETE FROM ai_model_profiles WHERE id = ?', [modelId]);
  }

  static async deleteModelsByProvider(context: Context, providerId: string): Promise<void> {
    await AiRepository.execute(context,
      'DELETE FROM ai_model_profiles WHERE providerId = ?', [providerId]);
  }

  /** 上游 `AiProfileDao.observePresets`：按 taskType、sortNumber、createdAt 升序。 */
  static async loadTaskPresets(context: Context): Promise<AiTaskPreset[]> {
    return AiRepository.queryTaskPresets(context,
      'SELECT * FROM ai_task_presets ORDER BY taskType, sortNumber, createdAt');
  }

  static async getTaskPreset(context: Context, id: string): Promise<AiTaskPreset | undefined> {
    const rows = await AiRepository.queryTaskPresets(context,
      'SELECT * FROM ai_task_presets WHERE id = ? LIMIT 1', [id]);
    return rows.length > 0 ? rows[0] : undefined;
  }

  /** 上游 `AiProfileDao.getDefaultPreset`：enabled = 1，按 isDefault 降序优先。 */
  static async getDefaultTaskPreset(context: Context, taskType: string): Promise<AiTaskPreset | undefined> {
    const rows = await AiRepository.queryTaskPresets(context,
      'SELECT * FROM ai_task_presets WHERE taskType = ? AND enabled = 1 ' +
      'ORDER BY isDefault DESC, sortNumber, createdAt LIMIT 1', [taskType]);
    return rows.length > 0 ? rows[0] : undefined;
  }

  static async saveTaskPreset(context: Context, preset: AiTaskPreset): Promise<void> {
    const values: relationalStore.ValuesBucket = {
      'id': preset.id,
      'taskType': preset.taskType,
      'name': preset.name,
      'modelProfileId': preset.modelProfileId,
      'promptTemplate': preset.promptTemplate,
      'paramsJson': AiRepository.nullable(preset.paramsJson),
      'chunkPolicyJson': AiRepository.nullable(preset.chunkPolicyJson),
      'enabled': preset.enabled ? 1 : 0,
      'isDefault': preset.isDefault ? 1 : 0,
      'sortNumber': preset.sortNumber,
      'createdAt': preset.createdAt,
      'updatedAt': preset.updatedAt
    };
    await AiRepository.insert(context, 'ai_task_presets', values);
  }

  static async deleteTaskPreset(context: Context, id: string): Promise<void> {
    await AiRepository.execute(context, 'DELETE FROM ai_task_presets WHERE id = ?', [id]);
  }

  // ---------------- 会话与消息（AiChatDao） ----------------

  /** 上游 `AiChatDao.observeConversations`：按 updatedAt 降序。 */
  static async loadConversations(context: Context): Promise<AiChatConversation[]> {
    return AiRepository.queryConversations(context,
      'SELECT * FROM ai_chat_conversations ORDER BY updatedAt DESC');
  }

  static async getConversation(context: Context, id: string): Promise<AiChatConversation | undefined> {
    const rows = await AiRepository.queryConversations(context,
      'SELECT * FROM ai_chat_conversations WHERE id = ? LIMIT 1', [id]);
    return rows.length > 0 ? rows[0] : undefined;
  }

  static async saveConversation(context: Context, conversation: AiChatConversation): Promise<void> {
    const values: relationalStore.ValuesBucket = {
      'id': conversation.id,
      'title': conversation.title,
      'reasoningLevel': conversation.reasoningLevel,
      'modelProfileId': AiRepository.nullable(conversation.modelProfileId),
      'createdAt': conversation.createdAt,
      'updatedAt': conversation.updatedAt
    };
    await AiRepository.insert(context, 'ai_chat_conversations', values);
  }

  static async updateConversationTitle(context: Context, conversationId: string,
    title: string, updatedAt: number): Promise<void> {
    await AiRepository.execute(context,
      'UPDATE ai_chat_conversations SET title = ?, updatedAt = ? WHERE id = ?',
      [title, updatedAt, conversationId]);
  }

  static async updateConversationReasoningLevel(context: Context, conversationId: string,
    reasoningLevel: string, updatedAt: number): Promise<void> {
    await AiRepository.execute(context,
      'UPDATE ai_chat_conversations SET reasoningLevel = ?, updatedAt = ? WHERE id = ?',
      [reasoningLevel, updatedAt, conversationId]);
  }

  static async touchConversation(context: Context, conversationId: string, updatedAt: number): Promise<void> {
    await AiRepository.execute(context,
      'UPDATE ai_chat_conversations SET updatedAt = ? WHERE id = ?', [updatedAt, conversationId]);
  }

  static async deleteConversation(context: Context, conversationId: string): Promise<void> {
    await AiRepository.execute(context,
      'DELETE FROM ai_chat_conversations WHERE id = ?', [conversationId]);
  }

  /** 上游 `AiChatDao.observeMessages`：全部消息，按 createdAt 升序。 */
  static async loadMessages(context: Context, conversationId: string): Promise<AiChatMessage[]> {
    return AiRepository.queryMessages(context,
      'SELECT * FROM ai_chat_messages WHERE conversationId = ? ORDER BY createdAt ASC', [conversationId]);
  }

  /** 上游 `AiChatDao.observeSelectedMessages`：只取当前选中分支，按 createdAt 升序。 */
  static async loadSelectedMessages(context: Context, conversationId: string): Promise<AiChatMessage[]> {
    return AiRepository.queryMessages(context,
      'SELECT * FROM ai_chat_messages WHERE conversationId = ? AND isSelected = 1 ORDER BY createdAt ASC',
      [conversationId]);
  }

  static async getMessage(context: Context, id: string): Promise<AiChatMessage | undefined> {
    const rows = await AiRepository.queryMessages(context,
      'SELECT * FROM ai_chat_messages WHERE id = ? LIMIT 1', [id]);
    return rows.length > 0 ? rows[0] : undefined;
  }

  static async saveMessage(context: Context, message: AiChatMessage): Promise<void> {
    const values: relationalStore.ValuesBucket = {
      'id': message.id,
      'conversationId': message.conversationId,
      'role': message.role,
      'partsJson': message.partsJson,
      'createdAt': message.createdAt,
      'branchIndex': message.branchIndex,
      'isSelected': message.isSelected ? 1 : 0,
      'parentMessageId': AiRepository.nullable(message.parentMessageId),
      'thinkingDuration': message.thinkingDuration
    };
    await AiRepository.insert(context, 'ai_chat_messages', values);
  }

  static async deleteMessagesByConversation(context: Context, conversationId: string): Promise<void> {
    await AiRepository.execute(context,
      'DELETE FROM ai_chat_messages WHERE conversationId = ?', [conversationId]);
  }

  /** 上游 `AiChatDao.countBranches`：某个父消息下有几个分支。 */
  static async countBranches(context: Context, parentMessageId: string): Promise<number> {
    try {
      const store = await RdbStore.getStore(context);
      const resultSet = await store.querySql(
        'SELECT COUNT(*) FROM ai_chat_messages WHERE parentMessageId = ?', [parentMessageId]);
      try {
        return resultSet.goToFirstRow() ? resultSet.getLong(0) : 0;
      } finally {
        resultSet.close();
      }
    } catch (error) {
      AiRepository.logError('统计 AI 消息分支失败', error);
      return 0;
    }
  }

  /** 上游 `AiChatDao.getBranches`：某个父消息的全部分支，按 branchIndex 升序。 */
  static async getBranches(context: Context, parentMessageId: string): Promise<AiChatMessage[]> {
    return AiRepository.queryMessages(context,
      'SELECT * FROM ai_chat_messages WHERE parentMessageId = ? ORDER BY branchIndex ASC', [parentMessageId]);
  }

  /** 上游 `AiChatDao.getBranchCounts`：按 parentMessageId 聚合分支数。 */
  static async getBranchCounts(context: Context, conversationId: string): Promise<AiBranchCount[]> {
    const counts: AiBranchCount[] = [];
    try {
      const store = await RdbStore.getStore(context);
      const resultSet = await store.querySql(
        'SELECT parentMessageId, COUNT(*) AS cnt FROM ai_chat_messages ' +
        'WHERE conversationId = ? AND parentMessageId IS NOT NULL GROUP BY parentMessageId',
        [conversationId]);
      try {
        const parentIndex = RdbCodec.column(resultSet, 'parentMessageId');
        const countIndex = RdbCodec.column(resultSet, 'cnt');
        while (resultSet.goToNextRow()) {
          counts.push({
            parentMessageId: RdbCodec.text(resultSet, parentIndex),
            count: RdbCodec.integer(resultSet, countIndex)
          });
        }
      } finally {
        resultSet.close();
      }
    } catch (error) {
      AiRepository.logError('读取 AI 消息分支计数失败', error);
    }
    return counts;
  }

  /** 上游 `AiChatDao.deselectAssistantAfter`：把某时间点之后的助手消息取消选中。 */
  static async deselectAssistantAfter(context: Context, conversationId: string,
    afterTimestamp: number): Promise<void> {
    await AiRepository.execute(context,
      'UPDATE ai_chat_messages SET isSelected = 0 ' +
      'WHERE conversationId = ? AND createdAt > ? AND role = \'assistant\'',
      [conversationId, afterTimestamp]);
  }

  /** 上游 `AiChatDao.selectBranch`：按 id 选中某条分支。 */
  static async selectBranch(context: Context, messageId: string): Promise<void> {
    await AiRepository.execute(context,
      'UPDATE ai_chat_messages SET isSelected = 1 WHERE id = ?', [messageId]);
  }

  /** 上游 `AiChatDao.deselectAll`：把某会话的全部消息取消选中。 */
  static async deselectAll(context: Context, conversationId: string): Promise<void> {
    await AiRepository.execute(context,
      'UPDATE ai_chat_messages SET isSelected = 0 WHERE conversationId = ?', [conversationId]);
  }

  // ---------------- 长期记忆（AiMemoryDao） ----------------

  /** 上游 `AiMemoryDao.getByConversation`：按 updatedAt 降序。 */
  static async loadMemory(context: Context, conversationId: string): Promise<AiMemory[]> {
    return AiRepository.queryMemory(context,
      'SELECT * FROM ai_memory WHERE conversationId = ? ORDER BY updatedAt DESC', [conversationId]);
  }

  /** 上游 `AiMemoryDao.getGlobal`：conversationId 为空串的全局记忆。 */
  static async loadGlobalMemory(context: Context): Promise<AiMemory[]> {
    return AiRepository.queryMemory(context,
      'SELECT * FROM ai_memory WHERE conversationId = \'\' ORDER BY updatedAt DESC');
  }

  /** 上游 `AiMemoryDao.upsert`：复合主键冲突即替换。 */
  static async upsertMemory(context: Context, memory: AiMemory): Promise<void> {
    const values: relationalStore.ValuesBucket = {
      'conversationId': memory.conversationId,
      'key': memory.key,
      'value': memory.value,
      'updatedAt': memory.updatedAt
    };
    await AiRepository.insert(context, 'ai_memory', values);
  }

  /** 上游 `AiMemoryDao.delete`：按复合主键删一条。 */
  static async deleteMemory(context: Context, conversationId: string, key: string): Promise<void> {
    await AiRepository.execute(context,
      'DELETE FROM ai_memory WHERE conversationId = ? AND `key` = ?', [conversationId, key]);
  }

  /** 上游 `AiMemoryDao.deleteAllForConversation`。 */
  static async deleteMemoryForConversation(context: Context, conversationId: string): Promise<void> {
    await AiRepository.execute(context,
      'DELETE FROM ai_memory WHERE conversationId = ?', [conversationId]);
  }

  // ---------------- 任务产物（AiArtifactDao） ----------------

  /** 上游 `AiArtifactDao.getCachedArtifact`：命中缓存键且成功的那一条。 */
  static async getCachedArtifact(context: Context, bookUrl: string, chapterIndex: number | undefined,
    taskType: string, contentHash: string, promptHash: string,
    modelProfileId: string): Promise<AiArtifact | undefined> {
    // 上游 SQL 是 `(:chapterIndex is null or chapterIndex = :chapterIndex)`：
    // 传 null 表示不限章节。本地用两条 SQL 表达同一个语义，避免拼 NULL 比较。
    const sql = chapterIndex === undefined
      ? 'SELECT * FROM ai_artifacts WHERE bookUrl = ? AND taskType = ? AND contentHash = ? ' +
        'AND promptHash = ? AND modelProfileId = ? AND status = ? ORDER BY updatedAt DESC LIMIT 1'
      : 'SELECT * FROM ai_artifacts WHERE bookUrl = ? AND chapterIndex = ? AND taskType = ? ' +
        'AND contentHash = ? AND promptHash = ? AND modelProfileId = ? AND status = ? ' +
        'ORDER BY updatedAt DESC LIMIT 1';
    const args: relationalStore.ValueType[] = chapterIndex === undefined
      ? [bookUrl, taskType, contentHash, promptHash, modelProfileId, AI_ARTIFACT_STATUS_SUCCESS]
      : [bookUrl, chapterIndex, taskType, contentHash, promptHash, modelProfileId, AI_ARTIFACT_STATUS_SUCCESS];
    const rows = await AiRepository.queryArtifactRows(context, sql, args);
    return rows.length > 0 ? rows[0] : undefined;
  }

  /** 上游 `AiArtifactDao.queryArtifacts`：三个条件都可空，按 updatedAt 降序取前 limit 条。 */
  static async queryArtifacts(context: Context, bookUrl: string | undefined,
    taskType: string | undefined, chapterIndex: number | undefined,
    limit: number): Promise<AiArtifact[]> {
    const clauses: string[] = [];
    const args: relationalStore.ValueType[] = [];
    if (bookUrl !== undefined) { clauses.push('bookUrl = ?'); args.push(bookUrl); }
    if (taskType !== undefined) { clauses.push('taskType = ?'); args.push(taskType); }
    if (chapterIndex !== undefined) { clauses.push('chapterIndex = ?'); args.push(chapterIndex); }
    const where = clauses.length > 0 ? ` WHERE ${clauses.join(' AND ')}` : '';
    args.push(limit);
    return AiRepository.queryArtifactRows(context,
      `SELECT * FROM ai_artifacts${where} ORDER BY updatedAt DESC LIMIT ?`, args);
  }

  /** 上游 `AiArtifactDao.queryArtifactsByContentHash`。 */
  static async queryArtifactsByContentHash(context: Context, bookUrl: string, taskType: string,
    chapterIndex: number, contentHash: string, limit: number): Promise<AiArtifact[]> {
    return AiRepository.queryArtifactRows(context,
      'SELECT * FROM ai_artifacts WHERE bookUrl = ? AND taskType = ? AND chapterIndex = ? ' +
      'AND contentHash = ? AND status = ? ORDER BY updatedAt DESC LIMIT ?',
      [bookUrl, taskType, chapterIndex, contentHash, AI_ARTIFACT_STATUS_SUCCESS, limit]);
  }

  static async saveArtifact(context: Context, artifact: AiArtifact): Promise<void> {
    const values: relationalStore.ValuesBucket = {
      'id': artifact.id,
      'taskType': artifact.taskType,
      'bookUrl': artifact.bookUrl,
      'chapterIndex': artifact.chapterIndex === undefined ? null : artifact.chapterIndex,
      'contentHash': artifact.contentHash,
      'promptHash': artifact.promptHash,
      'modelProfileId': artifact.modelProfileId,
      'status': artifact.status,
      'output': AiRepository.nullable(artifact.output),
      'errorMessage': AiRepository.nullable(artifact.errorMessage),
      'schemaVersion': artifact.schemaVersion,
      'createdAt': artifact.createdAt,
      'updatedAt': artifact.updatedAt
    };
    await AiRepository.insert(context, 'ai_artifacts', values);
  }

  static async deleteBookArtifacts(context: Context, bookUrl: string, taskType: string): Promise<void> {
    await AiRepository.execute(context,
      'DELETE FROM ai_artifacts WHERE bookUrl = ? AND taskType = ?', [bookUrl, taskType]);
  }

  // ---------------- 提示词预设（AiPromptPresetDao） ----------------

  /** 上游 `AiPromptPresetDao.getEnabledByTaskType`：只取 enabled，按 sortNumber、createdAt 升序。 */
  static async loadEnabledPromptPresets(context: Context, taskType: string): Promise<AiPromptPreset[]> {
    return AiRepository.queryPromptPresets(context,
      'SELECT * FROM ai_prompt_presets WHERE taskType = ? AND enabled = 1 ORDER BY sortNumber, createdAt',
      [taskType]);
  }

  static async loadPromptPresetsByTask(context: Context, taskType: string): Promise<AiPromptPreset[]> {
    return AiRepository.queryPromptPresets(context,
      'SELECT * FROM ai_prompt_presets WHERE taskType = ?', [taskType]);
  }

  static async getPromptPreset(context: Context, id: string): Promise<AiPromptPreset | undefined> {
    const rows = await AiRepository.queryPromptPresets(context,
      'SELECT * FROM ai_prompt_presets WHERE id = ? LIMIT 1', [id]);
    return rows.length > 0 ? rows[0] : undefined;
  }

  static async countPromptPresets(context: Context, taskType: string): Promise<number> {
    try {
      const store = await RdbStore.getStore(context);
      const resultSet = await store.querySql(
        'SELECT COUNT(*) FROM ai_prompt_presets WHERE taskType = ?', [taskType]);
      try {
        return resultSet.goToFirstRow() ? resultSet.getLong(0) : 0;
      } finally {
        resultSet.close();
      }
    } catch (error) {
      AiRepository.logError('统计 AI 提示词预设失败', error);
      return 0;
    }
  }

  static async savePromptPreset(context: Context, preset: AiPromptPreset): Promise<void> {
    const values: relationalStore.ValuesBucket = {
      'id': preset.id,
      'taskType': preset.taskType,
      'name': preset.name,
      'instruction': preset.instruction,
      'enabled': preset.enabled ? 1 : 0,
      'builtIn': preset.builtIn ? 1 : 0,
      'sortNumber': preset.sortNumber,
      'createdAt': preset.createdAt,
      'updatedAt': preset.updatedAt
    };
    await AiRepository.insert(context, 'ai_prompt_presets', values);
  }

  /** 上游 `AiPromptPresetDao.upsertAll`：整批写入，单事务。 */
  static async savePromptPresets(context: Context, presets: AiPromptPreset[]): Promise<void> {
    const store = await RdbStore.getStore(context);
    store.beginTransaction();
    try {
      for (let index = 0; index < presets.length; index++) {
        const preset = presets[index];
        if (preset === undefined) { continue; }
        const values: relationalStore.ValuesBucket = {
          'id': preset.id,
          'taskType': preset.taskType,
          'name': preset.name,
          'instruction': preset.instruction,
          'enabled': preset.enabled ? 1 : 0,
          'builtIn': preset.builtIn ? 1 : 0,
          'sortNumber': preset.sortNumber,
          'createdAt': preset.createdAt,
          'updatedAt': preset.updatedAt
        };
        await store.insert('ai_prompt_presets', values,
          relationalStore.ConflictResolution.ON_CONFLICT_REPLACE);
      }
      store.commit();
    } catch (error) {
      store.rollBack();
      throw error as Error;
    }
  }

  static async deletePromptPreset(context: Context, id: string): Promise<void> {
    await AiRepository.execute(context, 'DELETE FROM ai_prompt_presets WHERE id = ?', [id]);
  }

  // ---------------- 内部：查询与写入辅助 ----------------

  private static nullable(value: string | undefined): relationalStore.ValueType {
    return value === undefined ? null : value;
  }

  private static async insert(context: Context, table: string,
    values: relationalStore.ValuesBucket): Promise<void> {
    const store = await RdbStore.getStore(context);
    await store.insert(table, values, relationalStore.ConflictResolution.ON_CONFLICT_REPLACE);
  }

  private static async execute(context: Context, sql: string,
    args: relationalStore.ValueType[] = []): Promise<void> {
    const store = await RdbStore.getStore(context);
    await store.executeSql(sql, args);
  }

  private static logError(action: string, error: Object): void {
    console.error(`${action}：${error instanceof Error ? error.message : String(error)}`);
  }

  private static async queryProviders(context: Context, sql: string,
    args: relationalStore.ValueType[] = []): Promise<AiProviderProfile[]> {
    const rows: AiProviderProfile[] = [];
    try {
      const store = await RdbStore.getStore(context);
      const resultSet = await store.querySql(sql, args);
      try {
        const idIndex = RdbCodec.column(resultSet, 'id');
        const nameIndex = RdbCodec.column(resultSet, 'name');
        const protocolIndex = RdbCodec.column(resultSet, 'protocol');
        const baseUrlIndex = RdbCodec.column(resultSet, 'baseUrl');
        const modelsUrlIndex = RdbCodec.column(resultSet, 'modelsUrl');
        const apiKeyIndex = RdbCodec.column(resultSet, 'apiKey');
        const authTypeIndex = RdbCodec.column(resultSet, 'authType');
        const secretRefIndex = RdbCodec.column(resultSet, 'secretRef');
        const headersJsonIndex = RdbCodec.column(resultSet, 'headersJson');
        const chatPathIndex = RdbCodec.column(resultSet, 'chatPath');
        const responsesPathIndex = RdbCodec.column(resultSet, 'responsesPath');
        const messagesPathIndex = RdbCodec.column(resultSet, 'messagesPath');
        const modelsPathIndex = RdbCodec.column(resultSet, 'modelsPath');
        const customHeadersIndex = RdbCodec.column(resultSet, 'customHeadersJson');
        const enabledIndex = RdbCodec.column(resultSet, 'enabled');
        const createdIndex = RdbCodec.column(resultSet, 'createdAt');
        const updatedIndex = RdbCodec.column(resultSet, 'updatedAt');
        while (resultSet.goToNextRow()) {
          rows.push({
            id: RdbCodec.text(resultSet, idIndex),
            name: RdbCodec.text(resultSet, nameIndex),
            protocol: RdbCodec.text(resultSet, protocolIndex),
            baseUrl: RdbCodec.text(resultSet, baseUrlIndex),
            modelsUrl: RdbCodec.optionalText(resultSet, modelsUrlIndex),
            apiKey: RdbCodec.text(resultSet, apiKeyIndex),
            authType: RdbCodec.text(resultSet, authTypeIndex),
            secretRef: RdbCodec.optionalText(resultSet, secretRefIndex),
            headersJson: RdbCodec.optionalText(resultSet, headersJsonIndex),
            chatPath: RdbCodec.optionalText(resultSet, chatPathIndex),
            responsesPath: RdbCodec.optionalText(resultSet, responsesPathIndex),
            messagesPath: RdbCodec.optionalText(resultSet, messagesPathIndex),
            modelsPath: RdbCodec.optionalText(resultSet, modelsPathIndex),
            customHeadersJson: RdbCodec.optionalText(resultSet, customHeadersIndex),
            enabled: RdbCodec.boolean(resultSet, enabledIndex, true),
            createdAt: RdbCodec.integer(resultSet, createdIndex),
            updatedAt: RdbCodec.integer(resultSet, updatedIndex)
          });
        }
      } finally {
        resultSet.close();
      }
    } catch (error) {
      AiRepository.logError('读取 AI 服务商失败', error);
    }
    return rows;
  }

  private static async queryModels(context: Context, sql: string,
    args: relationalStore.ValueType[] = []): Promise<AiModelProfile[]> {
    const rows: AiModelProfile[] = [];
    try {
      const store = await RdbStore.getStore(context);
      const resultSet = await store.querySql(sql, args);
      try {
        const idIndex = RdbCodec.column(resultSet, 'id');
        const providerIndex = RdbCodec.column(resultSet, 'providerId');
        const displayIndex = RdbCodec.column(resultSet, 'displayName');
        const modelIndex = RdbCodec.column(resultSet, 'modelId');
        const contextIndex = RdbCodec.column(resultSet, 'contextWindow');
        const outputIndex = RdbCodec.column(resultSet, 'maxOutputTokens');
        const capabilityIndex = RdbCodec.column(resultSet, 'capabilities');
        const paramsIndex = RdbCodec.column(resultSet, 'defaultParamsJson');
        const enabledIndex = RdbCodec.column(resultSet, 'enabled');
        const sortIndex = RdbCodec.column(resultSet, 'sortNumber');
        const createdIndex = RdbCodec.column(resultSet, 'createdAt');
        const updatedIndex = RdbCodec.column(resultSet, 'updatedAt');
        while (resultSet.goToNextRow()) {
          rows.push({
            id: RdbCodec.text(resultSet, idIndex),
            providerId: RdbCodec.text(resultSet, providerIndex),
            displayName: RdbCodec.text(resultSet, displayIndex),
            modelId: RdbCodec.text(resultSet, modelIndex),
            contextWindow: RdbCodec.integer(resultSet, contextIndex),
            maxOutputTokens: RdbCodec.integer(resultSet, outputIndex),
            capabilities: RdbCodec.text(resultSet, capabilityIndex),
            defaultParamsJson: RdbCodec.optionalText(resultSet, paramsIndex),
            enabled: RdbCodec.boolean(resultSet, enabledIndex, true),
            sortNumber: RdbCodec.integer(resultSet, sortIndex),
            createdAt: RdbCodec.integer(resultSet, createdIndex),
            updatedAt: RdbCodec.integer(resultSet, updatedIndex)
          });
        }
      } finally {
        resultSet.close();
      }
    } catch (error) {
      AiRepository.logError('读取 AI 模型失败', error);
    }
    return rows;
  }

  private static async queryConversations(context: Context, sql: string,
    args: relationalStore.ValueType[] = []): Promise<AiChatConversation[]> {
    const rows: AiChatConversation[] = [];
    try {
      const store = await RdbStore.getStore(context);
      const resultSet = await store.querySql(sql, args);
      try {
        const idIndex = RdbCodec.column(resultSet, 'id');
        const titleIndex = RdbCodec.column(resultSet, 'title');
        const reasoningIndex = RdbCodec.column(resultSet, 'reasoningLevel');
        const modelIndex = RdbCodec.column(resultSet, 'modelProfileId');
        const createdIndex = RdbCodec.column(resultSet, 'createdAt');
        const updatedIndex = RdbCodec.column(resultSet, 'updatedAt');
        while (resultSet.goToNextRow()) {
          rows.push({
            id: RdbCodec.text(resultSet, idIndex),
            title: RdbCodec.text(resultSet, titleIndex),
            reasoningLevel: RdbCodec.text(resultSet, reasoningIndex, 'auto'),
            modelProfileId: RdbCodec.optionalText(resultSet, modelIndex),
            createdAt: RdbCodec.integer(resultSet, createdIndex),
            updatedAt: RdbCodec.integer(resultSet, updatedIndex)
          });
        }
      } finally {
        resultSet.close();
      }
    } catch (error) {
      AiRepository.logError('读取 AI 会话失败', error);
    }
    return rows;
  }

  private static async queryMessages(context: Context, sql: string,
    args: relationalStore.ValueType[] = []): Promise<AiChatMessage[]> {
    const rows: AiChatMessage[] = [];
    try {
      const store = await RdbStore.getStore(context);
      const resultSet = await store.querySql(sql, args);
      try {
        const idIndex = RdbCodec.column(resultSet, 'id');
        const conversationIndex = RdbCodec.column(resultSet, 'conversationId');
        const roleIndex = RdbCodec.column(resultSet, 'role');
        const partsIndex = RdbCodec.column(resultSet, 'partsJson');
        const createdIndex = RdbCodec.column(resultSet, 'createdAt');
        const branchIndex = RdbCodec.column(resultSet, 'branchIndex');
        const selectedIndex = RdbCodec.column(resultSet, 'isSelected');
        const parentIndex = RdbCodec.column(resultSet, 'parentMessageId');
        const thinkingIndex = RdbCodec.column(resultSet, 'thinkingDuration');
        while (resultSet.goToNextRow()) {
          rows.push({
            id: RdbCodec.text(resultSet, idIndex),
            conversationId: RdbCodec.text(resultSet, conversationIndex),
            role: RdbCodec.text(resultSet, roleIndex),
            partsJson: RdbCodec.text(resultSet, partsIndex),
            createdAt: RdbCodec.integer(resultSet, createdIndex),
            branchIndex: RdbCodec.integer(resultSet, branchIndex),
            isSelected: RdbCodec.boolean(resultSet, selectedIndex, true),
            parentMessageId: RdbCodec.optionalText(resultSet, parentIndex),
            thinkingDuration: RdbCodec.integer(resultSet, thinkingIndex)
          });
        }
      } finally {
        resultSet.close();
      }
    } catch (error) {
      AiRepository.logError('读取 AI 消息失败', error);
    }
    return rows;
  }

  private static async queryMemory(context: Context, sql: string,
    args: relationalStore.ValueType[] = []): Promise<AiMemory[]> {
    const rows: AiMemory[] = [];
    try {
      const store = await RdbStore.getStore(context);
      const resultSet = await store.querySql(sql, args);
      try {
        const conversationIndex = RdbCodec.column(resultSet, 'conversationId');
        const keyIndex = RdbCodec.column(resultSet, 'key');
        const valueIndex = RdbCodec.column(resultSet, 'value');
        const updatedIndex = RdbCodec.column(resultSet, 'updatedAt');
        while (resultSet.goToNextRow()) {
          rows.push({
            conversationId: RdbCodec.text(resultSet, conversationIndex),
            key: RdbCodec.text(resultSet, keyIndex),
            value: RdbCodec.text(resultSet, valueIndex),
            updatedAt: RdbCodec.integer(resultSet, updatedIndex)
          });
        }
      } finally {
        resultSet.close();
      }
    } catch (error) {
      AiRepository.logError('读取 AI 记忆失败', error);
    }
    return rows;
  }

  private static async queryArtifactRows(context: Context, sql: string,
    args: relationalStore.ValueType[] = []): Promise<AiArtifact[]> {
    const rows: AiArtifact[] = [];
    try {
      const store = await RdbStore.getStore(context);
      const resultSet = await store.querySql(sql, args);
      try {
        const idIndex = RdbCodec.column(resultSet, 'id');
        const taskIndex = RdbCodec.column(resultSet, 'taskType');
        const bookIndex = RdbCodec.column(resultSet, 'bookUrl');
        const chapterIndex = RdbCodec.column(resultSet, 'chapterIndex');
        const contentHashIndex = RdbCodec.column(resultSet, 'contentHash');
        const promptHashIndex = RdbCodec.column(resultSet, 'promptHash');
        const modelIndex = RdbCodec.column(resultSet, 'modelProfileId');
        const statusIndex = RdbCodec.column(resultSet, 'status');
        const outputIndex = RdbCodec.column(resultSet, 'output');
        const errorIndex = RdbCodec.column(resultSet, 'errorMessage');
        const schemaIndex = RdbCodec.column(resultSet, 'schemaVersion');
        const createdIndex = RdbCodec.column(resultSet, 'createdAt');
        const updatedIndex = RdbCodec.column(resultSet, 'updatedAt');
        while (resultSet.goToNextRow()) {
          rows.push({
            id: RdbCodec.text(resultSet, idIndex),
            taskType: RdbCodec.text(resultSet, taskIndex),
            bookUrl: RdbCodec.text(resultSet, bookIndex),
            chapterIndex: RdbCodec.optionalInteger(resultSet, chapterIndex),
            contentHash: RdbCodec.text(resultSet, contentHashIndex),
            promptHash: RdbCodec.text(resultSet, promptHashIndex),
            modelProfileId: RdbCodec.text(resultSet, modelIndex),
            status: RdbCodec.integer(resultSet, statusIndex),
            output: RdbCodec.optionalText(resultSet, outputIndex),
            errorMessage: RdbCodec.optionalText(resultSet, errorIndex),
            schemaVersion: RdbCodec.integer(resultSet, schemaIndex, 1),
            createdAt: RdbCodec.integer(resultSet, createdIndex),
            updatedAt: RdbCodec.integer(resultSet, updatedIndex)
          });
        }
      } finally {
        resultSet.close();
      }
    } catch (error) {
      AiRepository.logError('读取 AI 任务产物失败', error);
    }
    return rows;
  }

  private static async queryPromptPresets(context: Context, sql: string,
    args: relationalStore.ValueType[] = []): Promise<AiPromptPreset[]> {
    const rows: AiPromptPreset[] = [];
    try {
      const store = await RdbStore.getStore(context);
      const resultSet = await store.querySql(sql, args);
      try {
        const idIndex = RdbCodec.column(resultSet, 'id');
        const taskIndex = RdbCodec.column(resultSet, 'taskType');
        const nameIndex = RdbCodec.column(resultSet, 'name');
        const instructionIndex = RdbCodec.column(resultSet, 'instruction');
        const enabledIndex = RdbCodec.column(resultSet, 'enabled');
        const builtInIndex = RdbCodec.column(resultSet, 'builtIn');
        const sortIndex = RdbCodec.column(resultSet, 'sortNumber');
        const createdIndex = RdbCodec.column(resultSet, 'createdAt');
        const updatedIndex = RdbCodec.column(resultSet, 'updatedAt');
        while (resultSet.goToNextRow()) {
          rows.push({
            id: RdbCodec.text(resultSet, idIndex),
            taskType: RdbCodec.text(resultSet, taskIndex),
            name: RdbCodec.text(resultSet, nameIndex),
            instruction: RdbCodec.text(resultSet, instructionIndex),
            enabled: RdbCodec.boolean(resultSet, enabledIndex, true),
            builtIn: RdbCodec.boolean(resultSet, builtInIndex),
            sortNumber: RdbCodec.integer(resultSet, sortIndex),
            createdAt: RdbCodec.integer(resultSet, createdIndex),
            updatedAt: RdbCodec.integer(resultSet, updatedIndex)
          });
        }
      } finally {
        resultSet.close();
      }
    } catch (error) {
      AiRepository.logError('读取 AI 提示词预设失败', error);
    }
    return rows;
  }

  private static async queryTaskPresets(context: Context, sql: string,
    args: relationalStore.ValueType[] = []): Promise<AiTaskPreset[]> {
    const rows: AiTaskPreset[] = [];
    try {
      const store = await RdbStore.getStore(context);
      const resultSet = await store.querySql(sql, args);
      try {
        const idIndex = RdbCodec.column(resultSet, 'id');
        const taskIndex = RdbCodec.column(resultSet, 'taskType');
        const nameIndex = RdbCodec.column(resultSet, 'name');
        const modelIndex = RdbCodec.column(resultSet, 'modelProfileId');
        const templateIndex = RdbCodec.column(resultSet, 'promptTemplate');
        const paramsIndex = RdbCodec.column(resultSet, 'paramsJson');
        const chunkIndex = RdbCodec.column(resultSet, 'chunkPolicyJson');
        const enabledIndex = RdbCodec.column(resultSet, 'enabled');
        const defaultIndex = RdbCodec.column(resultSet, 'isDefault');
        const sortIndex = RdbCodec.column(resultSet, 'sortNumber');
        const createdIndex = RdbCodec.column(resultSet, 'createdAt');
        const updatedIndex = RdbCodec.column(resultSet, 'updatedAt');
        while (resultSet.goToNextRow()) {
          rows.push({
            id: RdbCodec.text(resultSet, idIndex),
            taskType: RdbCodec.text(resultSet, taskIndex),
            name: RdbCodec.text(resultSet, nameIndex),
            modelProfileId: RdbCodec.text(resultSet, modelIndex),
            promptTemplate: RdbCodec.text(resultSet, templateIndex),
            paramsJson: RdbCodec.optionalText(resultSet, paramsIndex),
            chunkPolicyJson: RdbCodec.optionalText(resultSet, chunkIndex),
            enabled: RdbCodec.boolean(resultSet, enabledIndex, true),
            isDefault: RdbCodec.boolean(resultSet, defaultIndex),
            sortNumber: RdbCodec.integer(resultSet, sortIndex),
            createdAt: RdbCodec.integer(resultSet, createdIndex),
            updatedAt: RdbCodec.integer(resultSet, updatedIndex)
          });
        }
      } finally {
        resultSet.close();
      }
    } catch (error) {
      AiRepository.logError('读取 AI 任务预设失败', error);
    }
    return rows;
  }
}
