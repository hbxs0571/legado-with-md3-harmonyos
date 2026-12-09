import {
  AiArtifact, AiChatConversation, AiChatMessage, AiMemory, AiModelProfile,
  AiPromptPreset, AiProviderProfile, AiTaskPreset
} from '../../model/AiAssistant';
import { AiProfileDao } from '../dao/AiProfileDao';
import { AiChatDao } from '../dao/AiChatDao';
import { AiMemoryDao } from '../dao/AiMemoryDao';
import { AiArtifactDao } from '../dao/AiArtifactDao';
import { AiPromptPresetDao } from '../dao/AiPromptPresetDao';

/** 上游 `AiChatDao.BranchCount`：按父消息聚合的分支数。 */
export interface AiBranchCount {
  parentMessageId: string;
  count: number;
}

/**
 * AI 助手域仓储：只做转发，逐方法对齐上游五个 DAO。
 * - `data/dao/AiProfileDao.kt`      → `AiProfileDao`
 * - `data/dao/AiChatDao.kt`         → `AiChatDao`
 * - `data/dao/AiMemoryDao.kt`       → `AiMemoryDao`
 * - `data/dao/AiArtifactDao.kt`     → `AiArtifactDao`
 * - `data/dao/AiPromptPresetDao.kt` → `AiPromptPresetDao`
 *
 * 上游用 Room 的 Flow 做观察，本地没有 Flow：DAO 把 Flow 落成一次性读，
 * 调用方按需 load 并在写后重新 load，与工程里其它仓储同一套做法。
 * SQL 全部收在 DAO 里，本类不再出现表名与语句。
 */
export class AiRepository {
  // ---------------- 服务商 / 模型 / 任务预设（AiProfileDao） ----------------

  /** 上游 `AiProfileDao.observeProviders`：按 createdAt 升序。 */
  async loadProviders(context: Context): Promise<AiProviderProfile[]> {
    return AiProfileDao.observeProviders(context);
  }

  /** 上游 `AiProfileDao.getProvider`。 */
  async getProvider(context: Context, id: string): Promise<AiProviderProfile | undefined> {
    return AiProfileDao.getProvider(context, id);
  }

  /** 上游 `AiProfileDao.countProviders`。 */
  async countProviders(context: Context): Promise<number> {
    return AiProfileDao.countProviders(context);
  }

  /** 上游 `AiProfileDao.insertProvider`（REPLACE）。 */
  async saveProvider(context: Context, provider: AiProviderProfile): Promise<void> {
    await AiProfileDao.insertProvider(context, provider);
  }

  /** 上游 `AiProfileDao.deleteProvider`。 */
  async deleteProvider(context: Context, providerId: string): Promise<void> {
    await AiProfileDao.deleteProvider(context, providerId);
  }

  /** 上游 `AiProfileDao.observeModels`：按 sortNumber、createdAt 升序。 */
  async loadModels(context: Context): Promise<AiModelProfile[]> {
    return AiProfileDao.observeModels(context);
  }

  /** 上游 `AiProfileDao.getModel`。 */
  async getModel(context: Context, id: string): Promise<AiModelProfile | undefined> {
    return AiProfileDao.getModel(context, id);
  }

  /** 上游 `AiProfileDao.getModelsByProvider`。 */
  async loadModelsByProvider(context: Context, providerId: string): Promise<AiModelProfile[]> {
    return AiProfileDao.getModelsByProvider(context, providerId);
  }

  /** 上游 `AiProfileDao.insertModel`（REPLACE）。 */
  async saveModel(context: Context, model: AiModelProfile): Promise<void> {
    await AiProfileDao.insertModel(context, model);
  }

  /** 上游 `AiProfileDao.deleteModel`。 */
  async deleteModel(context: Context, modelId: string): Promise<void> {
    await AiProfileDao.deleteModel(context, modelId);
  }

  /** 上游 `AiProfileDao.deleteModelsByProvider`。 */
  async deleteModelsByProvider(context: Context, providerId: string): Promise<void> {
    await AiProfileDao.deleteModelsByProvider(context, providerId);
  }

  /** 上游 `AiProfileDao.observePresets`：按 taskType、sortNumber、createdAt 升序。 */
  async loadTaskPresets(context: Context): Promise<AiTaskPreset[]> {
    return AiProfileDao.observePresets(context);
  }

  /** 上游 `AiProfileDao.getPreset`。 */
  async getTaskPreset(context: Context, id: string): Promise<AiTaskPreset | undefined> {
    return AiProfileDao.getPreset(context, id);
  }

  /** 上游 `AiProfileDao.getDefaultPreset`：enabled = 1，按 isDefault 降序优先。 */
  async getDefaultTaskPreset(context: Context, taskType: string): Promise<AiTaskPreset | undefined> {
    return AiProfileDao.getDefaultPreset(context, taskType);
  }

  /** 上游 `AiProfileDao.insertPreset`（REPLACE）。 */
  async saveTaskPreset(context: Context, preset: AiTaskPreset): Promise<void> {
    await AiProfileDao.insertPreset(context, preset);
  }

  // ---------------- 会话与消息（AiChatDao） ----------------

  /** 上游 `AiChatDao.observeConversations`：按 updatedAt 降序。 */
  async loadConversations(context: Context): Promise<AiChatConversation[]> {
    return AiChatDao.observeConversations(context);
  }

  /** 上游 `AiChatDao.getConversation`。 */
  async getConversation(context: Context, id: string): Promise<AiChatConversation | undefined> {
    return AiChatDao.getConversation(context, id);
  }

  /** 上游 `AiChatDao.insertConversation`（REPLACE）。 */
  async saveConversation(context: Context, conversation: AiChatConversation): Promise<void> {
    await AiChatDao.insertConversation(context, conversation);
  }

  /** 上游 `AiChatDao.updateConversationTitle`。 */
  async updateConversationTitle(context: Context, conversationId: string,
    title: string, updatedAt: number): Promise<void> {
    await AiChatDao.updateConversationTitle(context, conversationId, title, updatedAt);
  }

  /** 上游 `AiChatDao.updateConversationReasoningLevel`。 */
  async updateConversationReasoningLevel(context: Context, conversationId: string,
    reasoningLevel: string, updatedAt: number): Promise<void> {
    await AiChatDao.updateConversationReasoningLevel(context, conversationId, reasoningLevel, updatedAt);
  }

  /** 上游 `AiChatDao.touchConversation`。 */
  async touchConversation(context: Context, conversationId: string, updatedAt: number): Promise<void> {
    await AiChatDao.touchConversation(context, conversationId, updatedAt);
  }

  /** 上游 `AiChatDao.deleteConversation`。 */
  async deleteConversation(context: Context, conversationId: string): Promise<void> {
    await AiChatDao.deleteConversation(context, conversationId);
  }

  /** 上游 `AiChatDao.observeMessages`：全部消息，按 createdAt 升序。 */
  async loadMessages(context: Context, conversationId: string): Promise<AiChatMessage[]> {
    return AiChatDao.observeMessages(context, conversationId);
  }

  /** 上游 `AiChatDao.observeSelectedMessages`：只取当前选中分支，按 createdAt 升序。 */
  async loadSelectedMessages(context: Context, conversationId: string): Promise<AiChatMessage[]> {
    return AiChatDao.observeSelectedMessages(context, conversationId);
  }

  /** 上游 `AiChatDao.getMessage`。 */
  async getMessage(context: Context, id: string): Promise<AiChatMessage | undefined> {
    return AiChatDao.getMessage(context, id);
  }

  /** 上游 `AiChatDao.insertMessage`（REPLACE）。 */
  async saveMessage(context: Context, message: AiChatMessage): Promise<void> {
    await AiChatDao.insertMessage(context, message);
  }

  /** 上游 `AiChatDao.deleteMessagesByConversation`。 */
  async deleteMessagesByConversation(context: Context, conversationId: string): Promise<void> {
    await AiChatDao.deleteMessagesByConversation(context, conversationId);
  }

  /** 上游 `AiChatDao.countBranches`：某个父消息下有几个分支。 */
  async countBranches(context: Context, parentMessageId: string): Promise<number> {
    return AiChatDao.countBranches(context, parentMessageId);
  }

  /** 上游 `AiChatDao.getBranches`：某个父消息的全部分支，按 branchIndex 升序。 */
  async getBranches(context: Context, parentMessageId: string): Promise<AiChatMessage[]> {
    return AiChatDao.getBranches(context, parentMessageId);
  }

  /** 上游 `AiChatDao.getBranchCounts`：按 parentMessageId 聚合分支数。 */
  async getBranchCounts(context: Context, conversationId: string): Promise<AiBranchCount[]> {
    const rows = await AiChatDao.getBranchCounts(context, conversationId);
    const counts: AiBranchCount[] = [];
    for (let index = 0; index < rows.length; index++) {
      const row = rows[index];
      if (row === undefined) {
        continue;
      }
      counts.push({ parentMessageId: row.parentMessageId, count: row.cnt });
    }
    return counts;
  }

  /** 上游 `AiChatDao.deselectAssistantAfter`：把某时间点之后的助手消息取消选中。 */
  async deselectAssistantAfter(context: Context, conversationId: string,
    afterTimestamp: number): Promise<void> {
    await AiChatDao.deselectAssistantAfter(context, conversationId, afterTimestamp);
  }

  /** 上游 `AiChatDao.selectBranch`：按 id 选中某条分支。 */
  async selectBranch(context: Context, messageId: string): Promise<void> {
    await AiChatDao.selectBranch(context, messageId);
  }

  /** 上游 `AiChatDao.deselectAll`：把某会话的全部消息取消选中。 */
  async deselectAll(context: Context, conversationId: string): Promise<void> {
    await AiChatDao.deselectAll(context, conversationId);
  }

  // ---------------- 长期记忆（AiMemoryDao） ----------------

  /** 上游 `AiMemoryDao.getByConversation`：按 updatedAt 降序。 */
  async loadMemory(context: Context, conversationId: string): Promise<AiMemory[]> {
    return AiMemoryDao.getByConversation(context, conversationId);
  }

  /** 上游 `AiMemoryDao.getGlobal`：conversationId 为空串的全局记忆。 */
  async loadGlobalMemory(context: Context): Promise<AiMemory[]> {
    return AiMemoryDao.getGlobal(context);
  }

  /** 上游 `AiMemoryDao.upsert`：复合主键冲突即替换。 */
  async upsertMemory(context: Context, memory: AiMemory): Promise<void> {
    await AiMemoryDao.upsert(context, memory);
  }

  /** 上游 `AiMemoryDao.delete`：按复合主键删一条。 */
  async deleteMemory(context: Context, conversationId: string, key: string): Promise<void> {
    await AiMemoryDao.delete(context, conversationId, key);
  }

  /** 上游 `AiMemoryDao.deleteAllForConversation`。 */
  async deleteMemoryForConversation(context: Context, conversationId: string): Promise<void> {
    await AiMemoryDao.deleteAllForConversation(context, conversationId);
  }

  // ---------------- 任务产物（AiArtifactDao） ----------------

  /** 上游 `AiArtifactDao.getCachedArtifact`：命中缓存键且成功的那一条。 */
  async getCachedArtifact(context: Context, bookUrl: string, chapterIndex: number | undefined,
    taskType: string, contentHash: string, promptHash: string,
    modelProfileId: string): Promise<AiArtifact | undefined> {
    return AiArtifactDao.getCachedArtifact(context, bookUrl, chapterIndex, taskType,
      contentHash, promptHash, modelProfileId);
  }

  /** 上游 `AiArtifactDao.observeBookArtifacts`：整本书某任务类型的产物，按章节序、更新时间降序。 */
  async observeBookArtifacts(context: Context, bookUrl: string, taskType: string): Promise<AiArtifact[]> {
    return AiArtifactDao.observeBookArtifacts(context, bookUrl, taskType);
  }

  /** 上游 `AiArtifactDao.queryArtifacts`：三个条件都可空，按 updatedAt 降序取前 limit 条。 */
  async queryArtifacts(context: Context, bookUrl: string | undefined,
    taskType: string | undefined, chapterIndex: number | undefined,
    limit: number): Promise<AiArtifact[]> {
    return AiArtifactDao.queryArtifacts(context, bookUrl, taskType, chapterIndex, limit);
  }

  /** 上游 `AiArtifactDao.queryArtifactsByContentHash`。 */
  async queryArtifactsByContentHash(context: Context, bookUrl: string, taskType: string,
    chapterIndex: number, contentHash: string, limit: number): Promise<AiArtifact[]> {
    return AiArtifactDao.queryArtifactsByContentHash(context, bookUrl, taskType, chapterIndex,
      contentHash, limit);
  }

  /** 上游 `AiArtifactDao.upsert`（REPLACE）。 */
  async saveArtifact(context: Context, artifact: AiArtifact): Promise<void> {
    await AiArtifactDao.upsert(context, artifact);
  }

  /** 上游 `AiArtifactDao.deleteBookArtifacts`。 */
  async deleteBookArtifacts(context: Context, bookUrl: string, taskType: string): Promise<void> {
    await AiArtifactDao.deleteBookArtifacts(context, bookUrl, taskType);
  }

  // ---------------- 提示词预设（AiPromptPresetDao） ----------------

  /** 上游 `AiPromptPresetDao.getEnabledByTaskType`：只取 enabled，按 sortNumber、createdAt 升序。 */
  async loadEnabledPromptPresets(context: Context, taskType: string): Promise<AiPromptPreset[]> {
    return AiPromptPresetDao.getEnabledByTaskType(context, taskType);
  }

  /** 上游 `AiPromptPresetDao.getAllByTaskType`。 */
  async loadPromptPresetsByTask(context: Context, taskType: string): Promise<AiPromptPreset[]> {
    return AiPromptPresetDao.getAllByTaskType(context, taskType);
  }

  /** 上游 `AiPromptPresetDao.getSync`。 */
  async getPromptPreset(context: Context, id: string): Promise<AiPromptPreset | undefined> {
    return AiPromptPresetDao.getSync(context, id);
  }

  /** 上游 `AiPromptPresetDao.countByTaskType`。 */
  async countPromptPresets(context: Context, taskType: string): Promise<number> {
    return AiPromptPresetDao.countByTaskType(context, taskType);
  }

  /** 上游 `AiPromptPresetDao.upsert`（REPLACE）。 */
  async savePromptPreset(context: Context, preset: AiPromptPreset): Promise<void> {
    await AiPromptPresetDao.upsert(context, preset);
  }

  /** 上游 `AiPromptPresetDao.upsertAll`：整批写入，单事务。 */
  async savePromptPresets(context: Context, presets: AiPromptPreset[]): Promise<void> {
    await AiPromptPresetDao.upsertAll(context, presets);
  }

  /** 上游 `AiPromptPresetDao.delete`。 */
  async deletePromptPreset(context: Context, id: string): Promise<void> {
    await AiPromptPresetDao.delete(context, id);
  }
}
