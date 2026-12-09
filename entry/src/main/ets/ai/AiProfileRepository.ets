/**
 * AI 配置的读写与「落库形状 → 请求形状」的组装，逐条对齐上游
 * `app/src/main/java/io/legado/app/data/repository/AiProfileRepository.kt`。
 *
 * 核心职责有三个：
 * ① 把 `AiProviderProfile` + `AiModelProfile` + `AiTaskPreset` 组装成
 *    `AiProviderConfig` + `AiModelConfig`（协议处理器只认后者）；
 * ② 参数合并走 `aiMergeGenerationParams`（预设 → 模型 → 任务级默认）；
 * ③ 预设行与「我选的 AI」的跟随规则——只有翻译/摘要/对话三行有自己的选择界面，
 *    其余任务类型是第一次落库时的快照，读的时候要顺手对齐当前默认模型，
 *    否则用户换了默认 AI，分配角色/人物识别这些还在调旧模型。
 */

import { Context } from '@kit.AbilityKit';
import { AiRepository } from '../data/repository/AiRepository';
import { md5Hex32 } from '../data/security/BackupCrypto';
import { AiModelProfile, AiProviderProfile, AiTaskPreset } from '../model/AiAssistant';
import { AiGenerationParams, AiModelConfig, AiProviderConfig, AI_CAPABILITY_STREAMING,
  AI_CAPABILITY_TOOLS, AI_CAPABILITY_REASONING, AI_CAPABILITY_VISION, AI_REASONING_MEDIUM,
  aiDefaultGenerationParams, aiMergeGenerationParams } from '../model/AiGeneration';
import { appContainer } from '../di/AppContainer';

/** 上游三个固定预设行的 id（`AiProfileRepository` 的 companion object）。 */
export const AI_DEFAULT_TRANSLATE_PRESET_ID: string = 'default_translate_chapter';
export const AI_DEFAULT_SUMMARY_PRESET_ID: string = 'default_summarize_chapter';
export const AI_DEFAULT_CHAT_PRESET_ID: string = 'default_chat';

/** 上游 `AiProviderConfig` 三个路径的默认值（`AiModels.kt:141-156`）。 */
const DEFAULT_CHAT_PATH: string = '/chat/completions';
const DEFAULT_RESPONSES_PATH: string = '/responses';
const DEFAULT_MESSAGES_PATH: string = '/v1/messages';

/** 上游 `AiPromptTemplate` 里 chat 预设的提示词（`AiProfileRepository` 写死的）。 */
const DEFAULT_CHAT_PROMPT: string = 'You are a helpful AI assistant.';

/** 上游 `TranslationConstants.DEFAULT_PROMPT`（翻译预设的提示词）。 */
const DEFAULT_TRANSLATE_PROMPT: string =
  'Translate the following fiction text into the target language. Preserve paragraph breaks, ' +
    'names, and formatting. Return only the translation.';

/** 组装好的任务预设：模型配置 + 提示词 + 合并后的参数。 */
export interface AiTaskPresetConfig {
  id: string;
  taskType: string;
  name: string;
  model: AiModelConfig;
  promptTemplate: string;
  params: AiGenerationParams;
}

/** 上游 `AiModelRegistry.inferCapabilities` 的模式表一项。 */
interface AiModelPattern {
  tokens: string[];
  notTokens: string[];
  capabilities: string[];
}

/**
 * 上游 `AiModelRegistry` 的模式表（`AiModelRegistry.kt:19-103`），顺序与内容逐条照抄。
 * 匹配规则：`notTokens` 任一命中即跳过；`tokens` 全部命中才算匹配；
 * 多个模式都命中时取「tokens 数最多」的那个；全都不命中回落到只有 STREAMING。
 */
const AI_MODEL_PATTERNS: AiModelPattern[] = [
  { tokens: ['gpt-5'], notTokens: [],
    capabilities: [AI_CAPABILITY_TOOLS, AI_CAPABILITY_REASONING, AI_CAPABILITY_VISION,
      AI_CAPABILITY_STREAMING] },
  { tokens: ['gpt'], notTokens: ['gpt-5'],
    capabilities: [AI_CAPABILITY_TOOLS, AI_CAPABILITY_VISION, AI_CAPABILITY_STREAMING] },
  { tokens: ['o1'], notTokens: ['mini'],
    capabilities: [AI_CAPABILITY_TOOLS, AI_CAPABILITY_REASONING, AI_CAPABILITY_STREAMING] },
  { tokens: ['o3'], notTokens: [],
    capabilities: [AI_CAPABILITY_TOOLS, AI_CAPABILITY_REASONING, AI_CAPABILITY_STREAMING] },
  { tokens: ['o4'], notTokens: [],
    capabilities: [AI_CAPABILITY_TOOLS, AI_CAPABILITY_REASONING, AI_CAPABILITY_STREAMING] },
  { tokens: ['claude'], notTokens: [],
    capabilities: [AI_CAPABILITY_TOOLS, AI_CAPABILITY_REASONING, AI_CAPABILITY_VISION,
      AI_CAPABILITY_STREAMING] },
  { tokens: ['deepseek', 'reasoner'], notTokens: [],
    capabilities: [AI_CAPABILITY_REASONING, AI_CAPABILITY_STREAMING] },
  { tokens: ['deepseek'], notTokens: ['reasoner'],
    capabilities: [AI_CAPABILITY_TOOLS, AI_CAPABILITY_REASONING, AI_CAPABILITY_STREAMING] },
  { tokens: ['gemini'], notTokens: [],
    capabilities: [AI_CAPABILITY_TOOLS, AI_CAPABILITY_REASONING, AI_CAPABILITY_VISION,
      AI_CAPABILITY_STREAMING] },
  { tokens: ['mimo'], notTokens: [],
    capabilities: [AI_CAPABILITY_TOOLS, AI_CAPABILITY_REASONING, AI_CAPABILITY_STREAMING] },
  { tokens: ['qwen'], notTokens: [],
    capabilities: [AI_CAPABILITY_TOOLS, AI_CAPABILITY_STREAMING] },
  { tokens: ['grok'], notTokens: [],
    capabilities: [AI_CAPABILITY_TOOLS, AI_CAPABILITY_VISION, AI_CAPABILITY_STREAMING] },
  { tokens: ['doubao'], notTokens: [],
    capabilities: [AI_CAPABILITY_TOOLS, AI_CAPABILITY_STREAMING] },
  { tokens: ['kimi'], notTokens: [],
    capabilities: [AI_CAPABILITY_TOOLS, AI_CAPABILITY_STREAMING] },
  { tokens: ['step'], notTokens: [],
    capabilities: [AI_CAPABILITY_TOOLS, AI_CAPABILITY_STREAMING] },
  { tokens: ['glm'], notTokens: [],
    capabilities: [AI_CAPABILITY_TOOLS, AI_CAPABILITY_STREAMING] }
];

/** 上游 `AiModelRegistry.inferCapabilities(modelId)`。 */
export function aiInferCapabilities(modelId: string): string[] {
  const lower = modelId.toLowerCase();
  let best: string[] | undefined = undefined;
  let bestScore = -1;
  for (let index = 0; index < AI_MODEL_PATTERNS.length; index++) {
    const pattern = AI_MODEL_PATTERNS[index];
    if (pattern === undefined) {
      continue;
    }
    let skipped = false;
    for (let cursor = 0; cursor < pattern.notTokens.length; cursor++) {
      const notToken = pattern.notTokens[cursor];
      if (notToken !== undefined && lower.indexOf(notToken) >= 0) {
        skipped = true;
        break;
      }
    }
    if (skipped) {
      continue;
    }
    let allMatched = true;
    for (let cursor = 0; cursor < pattern.tokens.length; cursor++) {
      const token = pattern.tokens[cursor];
      if (token === undefined || lower.indexOf(token) < 0) {
        allMatched = false;
        break;
      }
    }
    if (!allMatched) {
      continue;
    }
    if (pattern.tokens.length > bestScore) {
      bestScore = pattern.tokens.length;
      best = pattern.capabilities;
    }
  }
  if (best === undefined) {
    return [AI_CAPABILITY_STREAMING];
  }
  return best;
}

/** 生成带前缀的 id（上游 `newId(prefix)`）。本地无 UUID API，用时间戳 + 随机串。 */
function newAiId(prefix: string): string {
  const stamp = Date.now().toString(36);
  const random = Math.floor(Math.random() * 1e12).toString(36);
  return `${prefix}_${stamp}${random}`;
}

/**
 * 上游 `stableModelId(providerId, modelId)`：同一个「服务商 + 模型 id」永远得到同一个主键，
 * 这样重复导入模型列表不会产生重复行。上游用 `nameUuidFromBytes`（UUID v3），
 * 本地用 MD5 前 32 位（同样稳定、同样定长，且备份里本来就只当不透明 id 用）。
 */
export function aiStableModelId(providerId: string, modelId: string): string {
  return `model_${md5Hex32(`${providerId}:${modelId}`)}`;
}

/** 上游 `parseParams(json)`：解析失败回默认参数。 */
export function aiParseGenerationParams(json: string | undefined): AiGenerationParams {
  if (json === undefined || json.trim().length === 0) {
    return aiDefaultGenerationParams();
  }
  try {
    const raw = JSON.parse(json) as Record<string, Object>;
    const params = aiDefaultGenerationParams();
    const temperature = raw['temperature'];
    if (typeof temperature === 'number' && Number.isFinite(temperature)) {
      params.temperature = temperature;
    }
    const maxOutputTokens = raw['maxOutputTokens'];
    if (typeof maxOutputTokens === 'number' && Number.isFinite(maxOutputTokens)) {
      params.maxOutputTokens = Math.trunc(maxOutputTokens);
    }
    const topP = raw['topP'];
    if (typeof topP === 'number' && Number.isFinite(topP)) {
      params.topP = topP;
    }
    const reasoningLevel = raw['reasoningLevel'];
    if (typeof reasoningLevel === 'string' && reasoningLevel.length > 0) {
      params.reasoningLevel = reasoningLevel;
    }
    return params;
  } catch (_) {
    return aiDefaultGenerationParams();
  }
}

/** 上游 `parseHeaders(json)`：解析失败回空表。 */
export function aiParseHeaders(json: string | undefined): Record<string, string> {
  const result: Record<string, string> = {};
  if (json === undefined || json.trim().length === 0) {
    return result;
  }
  try {
    const raw = JSON.parse(json) as Record<string, Object>;
    const keys = Object.keys(raw);
    for (let index = 0; index < keys.length; index++) {
      const key = keys[index];
      if (key !== undefined) {
        result[key] = String(raw[key]);
      }
    }
  } catch (_) {
    // 解析失败当没有自定义头
  }
  return result;
}

/** 上游 `Map.toHeadersJson()`：空表返回 undefined（落库写 NULL）。 */
export function aiHeadersToJson(headers: Record<string, string>): string | undefined {
  const keys = Object.keys(headers);
  if (keys.length === 0) {
    return undefined;
  }
  return JSON.stringify(headers);
}

/** 上游 `mergeCapabilities(existing, modelId)`：已有能力 + 推断能力去重合并成逗号串。 */
export function aiMergeCapabilities(existing: string | undefined, modelId: string): string {
  const merged: string[] = [];
  const push = (value: string): void => {
    const trimmed = value.trim();
    if (trimmed.length > 0 && merged.indexOf(trimmed) < 0) {
      merged.push(trimmed);
    }
  };
  if (existing !== undefined && existing.length > 0) {
    const parts = existing.split(',');
    for (let index = 0; index < parts.length; index++) {
      const part = parts[index];
      if (part !== undefined) {
        push(part);
      }
    }
  }
  const inferred = aiInferCapabilities(modelId);
  for (let index = 0; index < inferred.length; index++) {
    const item = inferred[index];
    if (item !== undefined) {
      push(item);
    }
  }
  return merged.join(',');
}

/** 上游 `AiModelProfile.toConfig(provider)`：落库形状转成协议处理器认的请求形状。 */
function toModelConfig(model: AiModelProfile, provider: AiProviderProfile): AiModelConfig {
  const capabilities: string[] = [];
  const parts = model.capabilities.split(',');
  for (let index = 0; index < parts.length; index++) {
    const part = parts[index];
    if (part !== undefined) {
      const trimmed = part.trim();
      if (trimmed.length > 0) {
        capabilities.push(trimmed);
      }
    }
  }
  const providerConfig: AiProviderConfig = {
    id: provider.id,
    name: provider.name,
    protocol: provider.protocol,
    baseUrl: provider.baseUrl,
    apiKey: provider.apiKey,
    modelsUrl: provider.modelsUrl,
    headers: aiParseHeaders(provider.headersJson),
    chatPath: provider.chatPath ?? DEFAULT_CHAT_PATH,
    responsesPath: provider.responsesPath ?? DEFAULT_RESPONSES_PATH,
    messagesPath: provider.messagesPath ?? DEFAULT_MESSAGES_PATH,
    modelsPath: provider.modelsPath,
    customHeaders: aiParseHeaders(provider.customHeadersJson)
  };
  return {
    id: model.id,
    provider: providerConfig,
    displayName: model.displayName,
    modelId: model.modelId,
    contextWindow: model.contextWindow,
    maxOutputTokens: model.maxOutputTokens,
    capabilities: capabilities,
    defaultParams: aiParseGenerationParams(model.defaultParamsJson)
  };
}

/** 上游 `AiTaskPreset.toConfig()`：模型 + 服务商 + 三级参数合并。 */
async function toPresetConfig(context: Context, preset: AiTaskPreset): Promise<AiTaskPresetConfig | undefined> {
  const model = await appContainer().ai.getModel(context, preset.modelProfileId);
  if (model === undefined) {
    return undefined;
  }
  const provider = await appContainer().ai.getProvider(context, model.providerId);
  if (provider === undefined) {
    return undefined;
  }
  const presetParams = aiParseGenerationParams(preset.paramsJson);
  const modelParams = aiParseGenerationParams(model.defaultParamsJson);
  const mergedParams = aiMergeGenerationParams(presetParams, modelParams, model.maxOutputTokens,
    preset.taskType);
  return {
    id: preset.id,
    taskType: preset.taskType,
    name: preset.name,
    model: toModelConfig(model, provider),
    promptTemplate: preset.promptTemplate,
    params: mergedParams
  };
}

/**
 * 上游 `followCurrentDefaultModel()`：三个 canonical 预设保持自己的模型选择，
 * 其余任务类型对齐 `default_translate_chapter` 当前指向的模型并写回。
 */
async function followCurrentDefaultModel(context: Context,
  preset: AiTaskPreset): Promise<AiTaskPreset> {
  if (preset.id === AI_DEFAULT_TRANSLATE_PRESET_ID || preset.id === AI_DEFAULT_SUMMARY_PRESET_ID ||
    preset.id === AI_DEFAULT_CHAT_PRESET_ID) {
    return preset;
  }
  const current = await appContainer().ai.getTaskPreset(context, AI_DEFAULT_TRANSLATE_PRESET_ID);
  const currentModelId = current === undefined ? '' : current.modelProfileId;
  if (currentModelId.length === 0 || preset.modelProfileId === currentModelId) {
    return preset;
  }
  const updated: AiTaskPreset = {
    id: preset.id,
    taskType: preset.taskType,
    name: preset.name,
    modelProfileId: currentModelId,
    promptTemplate: preset.promptTemplate,
    paramsJson: preset.paramsJson,
    chunkPolicyJson: preset.chunkPolicyJson,
    enabled: preset.enabled,
    isDefault: preset.isDefault,
    sortNumber: preset.sortNumber,
    createdAt: preset.createdAt,
    updatedAt: Date.now()
  };
  await appContainer().ai.saveTaskPreset(context, updated);
  return updated;
}

/** AI 配置仓储：对齐上游 `AiProfileRepository` 的公开方法面。 */
export class AiProfileRepository {
  private readonly ai: AiRepository;

  /** 构造注入：依赖由 `di/AppContainer` 装配（对齐上游 Koin `single { XxxRepository(get()) }`）。 */
  constructor(ai: AiRepository) {
    this.ai = ai;
  }

  /** 上游 `getTaskPreset(taskType)`：取该任务类型的默认预设并组装成请求形状。 */
  async getTaskPreset(context: Context, taskType: string): Promise<AiTaskPresetConfig | undefined> {
    const preset = await this.ai.getDefaultTaskPreset(context, taskType);
    if (preset === undefined) {
      return undefined;
    }
    const followed = await followCurrentDefaultModel(context, preset);
    return await toPresetConfig(context, followed);
  }

  /** 上游 `getProviderApiKey(providerId)`。 */
  async getProviderApiKey(context: Context, providerId: string): Promise<string> {
    const provider = await this.ai.getProvider(context, providerId);
    return provider === undefined ? '' : provider.apiKey;
  }

  /** 上游 `saveProvider(draft)`：空 apiKey 表示「不改」，沿用库里已有的 key。 */
  async saveProvider(context: Context, providerName: string, protocol: string, baseUrl: string,
    apiKey: string, modelsUrl: string | undefined, customHeaders: Record<string, string>,
    providerId?: string): Promise<AiProviderProfile> {
    if (providerName.trim().length === 0) {
      throw new Error('Provider name is required');
    }
    if (baseUrl.trim().length === 0) {
      throw new Error('Base URL is required');
    }
    const resolvedId = providerId !== undefined && providerId.trim().length > 0
      ? providerId : newAiId('provider');
    const existing = await this.ai.getProvider(context, resolvedId);
    const resolvedApiKey = apiKey.trim().length > 0 ? apiKey : (existing === undefined ? '' : existing.apiKey);
    const now = Date.now();
    const provider: AiProviderProfile = {
      id: resolvedId,
      name: providerName,
      protocol: protocol,
      baseUrl: baseUrl,
      modelsUrl: modelsUrl !== undefined && modelsUrl.trim().length > 0 ? modelsUrl : undefined,
      apiKey: resolvedApiKey,
      authType: existing === undefined ? 'bearer' : existing.authType,
      secretRef: existing === undefined ? undefined : existing.secretRef,
      headersJson: existing === undefined ? undefined : existing.headersJson,
      chatPath: existing === undefined ? undefined : existing.chatPath,
      responsesPath: existing === undefined ? undefined : existing.responsesPath,
      messagesPath: existing === undefined ? undefined : existing.messagesPath,
      modelsPath: existing === undefined ? undefined : existing.modelsPath,
      customHeadersJson: aiHeadersToJson(customHeaders),
      enabled: existing === undefined ? true : existing.enabled,
      createdAt: existing === undefined ? now : existing.createdAt,
      updatedAt: now
    };
    await this.ai.saveProvider(context, provider);
    return provider;
  }

  /** 上游 `saveModel(draft)`：主键按「服务商 + 模型 id」稳定生成，重复保存不新增行。 */
  async saveModel(context: Context, providerId: string, modelId: string, modelName: string,
    contextWindow: number, maxOutputTokens: number, temperature: number | undefined,
    reasoningLevel: string, modelProfileId?: string): Promise<AiModelProfile> {
    if (providerId.trim().length === 0) {
      throw new Error('Provider is required');
    }
    if (modelId.trim().length === 0) {
      throw new Error('Model is required');
    }
    const provider = await this.ai.getProvider(context, providerId);
    if (provider === undefined) {
      throw new Error('Provider is required');
    }
    const resolvedId = modelProfileId !== undefined && modelProfileId.trim().length > 0
      ? modelProfileId : aiStableModelId(providerId, modelId);
    const existing = await this.ai.getModel(context, resolvedId);
    const now = Date.now();
    const params: AiGenerationParams = {
      temperature: temperature,
      reasoningLevel: reasoningLevel
    };
    const model: AiModelProfile = {
      id: resolvedId,
      providerId: providerId,
      displayName: modelName.trim().length > 0 ? modelName : modelId,
      modelId: modelId,
      contextWindow: contextWindow,
      maxOutputTokens: maxOutputTokens,
      capabilities: aiMergeCapabilities(existing === undefined ? undefined : existing.capabilities, modelId),
      defaultParamsJson: JSON.stringify(params),
      enabled: existing === undefined ? true : existing.enabled,
      sortNumber: existing === undefined ? 0 : existing.sortNumber,
      createdAt: existing === undefined ? now : existing.createdAt,
      updatedAt: now
    };
    await this.ai.saveModel(context, model);
    return model;
  }

  /** 上游 `importProviderModels(providerId, models)`：拉到的模型逐个落库，已存在的保留原有配置。 */
  async importProviderModels(context: Context, providerId: string,
    models: AiAvailableModelInput[]): Promise<AiModelProfile[]> {
    const provider = await this.ai.getProvider(context, providerId);
    if (provider === undefined) {
      throw new Error('Provider is required');
    }
    const now = Date.now();
    const seen: string[] = [];
    const saved: AiModelProfile[] = [];
    for (let index = 0; index < models.length; index++) {
      const available = models[index];
      if (available === undefined || seen.indexOf(available.id) >= 0) {
        continue;
      }
      seen.push(available.id);
      const modelProfileId = aiStableModelId(providerId, available.id);
      const existing = await this.ai.getModel(context, modelProfileId);
      const defaultParams: AiGenerationParams = existing === undefined
        ? { reasoningLevel: AI_REASONING_MEDIUM }
        : aiParseGenerationParams(existing.defaultParamsJson);
      const model: AiModelProfile = {
        id: modelProfileId,
        providerId: providerId,
        displayName: available.name.trim().length > 0 ? available.name : available.id,
        modelId: available.id,
        contextWindow: available.contextWindow > 0 ? available.contextWindow
          : (existing === undefined ? 0 : existing.contextWindow),
        maxOutputTokens: available.maxOutputTokens > 0 ? available.maxOutputTokens
          : (existing === undefined ? 0 : existing.maxOutputTokens),
        capabilities: aiMergeCapabilities(existing === undefined ? undefined : existing.capabilities,
          available.id),
        defaultParamsJson: existing !== undefined && existing.defaultParamsJson !== undefined
          ? existing.defaultParamsJson : JSON.stringify(defaultParams),
        enabled: existing === undefined ? true : existing.enabled,
        sortNumber: existing === undefined ? 0 : existing.sortNumber,
        createdAt: existing === undefined ? now : existing.createdAt,
        updatedAt: now
      };
      await this.ai.saveModel(context, model);
      saved.push(model);
    }
    return saved;
  }

  /** 上游 `setDefaultModel(modelProfileId)`：写三个 canonical 预设 + 其余预设跟随。 */
  async setDefaultModel(context: Context, modelProfileId: string): Promise<void> {
    const model = await this.ai.getModel(context, modelProfileId);
    if (model === undefined) {
      throw new Error('Model is required');
    }
    const params = aiParseGenerationParams(model.defaultParamsJson);
    await this.saveDefaultPresets(context, modelProfileId, params);
  }

  /** 上游 `saveDefaultPresets`：三行 canonical 预设 + 其余行跟随当前模型。 */
  async saveDefaultPresets(context: Context, modelProfileId: string,
    params: AiGenerationParams): Promise<void> {
    const now = Date.now();
    const existingTranslate = await this.ai.getTaskPreset(context, AI_DEFAULT_TRANSLATE_PRESET_ID);
    const translatePreset: AiTaskPreset = {
      id: AI_DEFAULT_TRANSLATE_PRESET_ID,
      taskType: 'translate_chapter',
      name: 'Default Translation',
      modelProfileId: modelProfileId,
      promptTemplate: DEFAULT_TRANSLATE_PROMPT,
      paramsJson: JSON.stringify(params),
      chunkPolicyJson: existingTranslate === undefined ? undefined : existingTranslate.chunkPolicyJson,
      enabled: true,
      isDefault: true,
      sortNumber: 0,
      createdAt: existingTranslate === undefined ? now : existingTranslate.createdAt,
      updatedAt: now
    };
    await this.ai.saveTaskPreset(context, translatePreset);

    const existingSummary = await this.ai.getTaskPreset(context, AI_DEFAULT_SUMMARY_PRESET_ID);
    const summaryPreset: AiTaskPreset = {
      id: AI_DEFAULT_SUMMARY_PRESET_ID,
      taskType: 'summarize_chapter',
      name: 'Default Chapter Summary',
      modelProfileId: modelProfileId,
      promptTemplate: existingSummary === undefined || existingSummary.promptTemplate.length === 0
        ? 'Summarize the following fiction chapter in the reader\'s language. Keep it concise, ' +
          'cover key events, character changes, conflicts, and unresolved hooks. Do not invent facts.'
        : existingSummary.promptTemplate,
      paramsJson: existingSummary === undefined ? JSON.stringify(params) : existingSummary.paramsJson,
      chunkPolicyJson: existingSummary === undefined ? undefined : existingSummary.chunkPolicyJson,
      enabled: true,
      isDefault: true,
      sortNumber: 0,
      createdAt: existingSummary === undefined ? now : existingSummary.createdAt,
      updatedAt: now
    };
    await this.ai.saveTaskPreset(context, summaryPreset);

    const existingChat = await this.ai.getTaskPreset(context, AI_DEFAULT_CHAT_PRESET_ID);
    const chatPreset: AiTaskPreset = {
      id: AI_DEFAULT_CHAT_PRESET_ID,
      taskType: 'chat',
      name: 'Default Chat',
      modelProfileId: modelProfileId,
      promptTemplate: DEFAULT_CHAT_PROMPT,
      paramsJson: JSON.stringify(params),
      chunkPolicyJson: existingChat === undefined ? undefined : existingChat.chunkPolicyJson,
      enabled: true,
      isDefault: true,
      sortNumber: 0,
      createdAt: existingChat === undefined ? now : existingChat.createdAt,
      updatedAt: now
    };
    await this.ai.saveTaskPreset(context, chatPreset);

    // 「我选的 AI」是全局选择：其余任务类型没有各自的模型选择界面，
    // 这里把它们全部对齐到当前模型，否则会永远停在第一次落库时的快照上。
    const allPresets = await this.ai.loadTaskPresets(context);
    for (let index = 0; index < allPresets.length; index++) {
      const preset = allPresets[index];
      if (preset === undefined) {
        continue;
      }
      if (preset.id === AI_DEFAULT_TRANSLATE_PRESET_ID || preset.id === AI_DEFAULT_SUMMARY_PRESET_ID ||
        preset.id === AI_DEFAULT_CHAT_PRESET_ID || preset.modelProfileId === modelProfileId) {
        continue;
      }
      const updated: AiTaskPreset = {
        id: preset.id,
        taskType: preset.taskType,
        name: preset.name,
        modelProfileId: modelProfileId,
        promptTemplate: preset.promptTemplate,
        paramsJson: preset.paramsJson,
        chunkPolicyJson: preset.chunkPolicyJson,
        enabled: preset.enabled,
        isDefault: preset.isDefault,
        sortNumber: preset.sortNumber,
        createdAt: preset.createdAt,
        updatedAt: now
      };
      await this.ai.saveTaskPreset(context, updated);
    }
  }

  /** 上游 `saveTaskPreset(taskType, promptTemplate, temperature, maxOutputTokens)`。 */
  async saveTaskPreset(context: Context, taskType: string, promptTemplate: string,
    temperature: number, maxOutputTokens: number): Promise<void> {
    const existing = await this.ai.getDefaultTaskPreset(context, taskType);
    let presetId = existing === undefined ? '' : existing.id;
    if (presetId.length === 0) {
      if (taskType === 'translate_chapter') {
        presetId = AI_DEFAULT_TRANSLATE_PRESET_ID;
      } else if (taskType === 'summarize_chapter') {
        presetId = AI_DEFAULT_SUMMARY_PRESET_ID;
      } else if (taskType === 'chat') {
        presetId = AI_DEFAULT_CHAT_PRESET_ID;
      } else {
        presetId = newAiId('preset');
      }
    }
    const models = await this.ai.loadModels(context);
    const firstModelId = models.length > 0 ? models[0].id : '';
    const modelProfileId = existing !== undefined && existing.modelProfileId.length > 0
      ? existing.modelProfileId : firstModelId;
    const currentParams = aiParseGenerationParams(existing === undefined ? undefined : existing.paramsJson);
    const updatedParams: AiGenerationParams = {
      temperature: temperature,
      maxOutputTokens: maxOutputTokens,
      topP: currentParams.topP,
      reasoningLevel: currentParams.reasoningLevel
    };
    const now = Date.now();
    const preset: AiTaskPreset = {
      id: presetId,
      taskType: taskType,
      name: existing === undefined ? 'Default Preset' : existing.name,
      modelProfileId: modelProfileId,
      promptTemplate: promptTemplate.length > 0 ? promptTemplate : DEFAULT_CHAT_PROMPT,
      paramsJson: JSON.stringify(updatedParams),
      chunkPolicyJson: existing === undefined ? undefined : existing.chunkPolicyJson,
      enabled: existing === undefined ? true : existing.enabled,
      isDefault: existing === undefined ? true : existing.isDefault,
      sortNumber: existing === undefined ? 0 : existing.sortNumber,
      createdAt: existing === undefined ? now : existing.createdAt,
      updatedAt: now
    };
    await this.ai.saveTaskPreset(context, preset);
  }

  /** 上游 `deleteProvider(providerId)`：先删该服务商下的模型，再删服务商。 */
  async deleteProvider(context: Context, providerId: string): Promise<void> {
    await this.ai.deleteModelsByProvider(context, providerId);
    await this.ai.deleteProvider(context, providerId);
  }

  /** 上游 `deleteModel(modelId)`。 */
  async deleteModel(context: Context, modelId: string): Promise<void> {
    await this.ai.deleteModel(context, modelId);
  }
}

/** 导入模型时的输入形状（`AiAvailableModel` 的子集，避免与本文件循环 import）。 */
export interface AiAvailableModelInput {
  id: string;
  name: string;
  contextWindow: number;
  maxOutputTokens: number;
}
