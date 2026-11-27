/**
 * AI 助手域实体，逐字段对齐上游 `N:\HarmonyProjects\legado-with-MD3\app\src\main\java\io\legado\app\data\entities\`
 * 下的八个 Room 实体：
 * - `AiProviderProfile.kt`（表 ai_provider_profiles）
 * - `AiModelProfile.kt`（表 ai_model_profiles）
 * - `AiChatConversation.kt`（表 ai_chat_conversations）
 * - `AiChatMessage.kt`（表 ai_chat_messages）
 * - `AiMemory.kt`（表 ai_memory，复合主键 conversationId + key）
 * - `AiArtifact.kt`（表 ai_artifacts）
 * - `AiPromptPreset.kt`（表 ai_prompt_presets）
 * - `AiTaskPreset.kt`（表 ai_task_presets）
 *
 * 字段名、默认值、状态常量全部逐字照抄上游，这样 Android 备份里的 AI 配置能直接读回来。
 */

/** 上游 `AiProviderProfile.AUTH_TYPE_*` 三个取值。 */
export const AI_AUTH_TYPE_NONE: string = 'none';
export const AI_AUTH_TYPE_BEARER: string = 'bearer';
export const AI_AUTH_TYPE_HEADER: string = 'header';

/** 上游 `AiArtifact.STATUS_*` 四个取值。 */
export const AI_ARTIFACT_STATUS_PENDING: number = 0;
export const AI_ARTIFACT_STATUS_RUNNING: number = 1;
export const AI_ARTIFACT_STATUS_SUCCESS: number = 2;
export const AI_ARTIFACT_STATUS_FAILED: number = 3;

/** 上游 `AiProviderProfile`：一个服务商（协议 + 地址 + 鉴权 + 各协议路径）。 */
export interface AiProviderProfile {
  id: string;
  name: string;
  /** 协议标识，取值见 `AiProviderRegistry` 注册的 handler key（openai-chat / openai-responses / anthropic）。 */
  protocol: string;
  baseUrl: string;
  modelsUrl?: string;
  apiKey: string;
  /** `AI_AUTH_TYPE_NONE` / `AI_AUTH_TYPE_BEARER` / `AI_AUTH_TYPE_HEADER`。 */
  authType: string;
  secretRef?: string;
  headersJson?: string;
  chatPath?: string;
  responsesPath?: string;
  messagesPath?: string;
  modelsPath?: string;
  customHeadersJson?: string;
  enabled: boolean;
  createdAt: number;
  updatedAt: number;
}

/** 上游 `AiModelProfile`：某个服务商下的一个具体模型。 */
export interface AiModelProfile {
  id: string;
  providerId: string;
  displayName: string;
  modelId: string;
  contextWindow: number;
  maxOutputTokens: number;
  /** 逗号分隔的能力标识，取值见 `AiCapability`（reasoning / vision / tool …）。 */
  capabilities: string;
  defaultParamsJson?: string;
  enabled: boolean;
  sortNumber: number;
  createdAt: number;
  updatedAt: number;
}

/** 上游 `AiChatConversation`：一个会话。 */
export interface AiChatConversation {
  id: string;
  title: string;
  /** `auto` / `low` / `medium` / `high` 等推理档位。 */
  reasoningLevel: string;
  modelProfileId?: string;
  createdAt: number;
  updatedAt: number;
}

/** 上游 `AiChatMessage`：会话里的一条消息（支持分支与思考时长）。 */
export interface AiChatMessage {
  id: string;
  conversationId: string;
  /** `user` / `assistant` / `system` / `tool`。 */
  role: string;
  /** 消息内容的分段 JSON（文本 / 思考 / 工具调用等分段）。 */
  partsJson: string;
  createdAt: number;
  branchIndex: number;
  isSelected: boolean;
  parentMessageId?: string;
  /** 思考耗时（毫秒）。 */
  thinkingDuration: number;
}

/**
 * 上游 `AiMemory`：长期记忆键值对。
 * 复合主键是 (conversationId, key)，`conversationId` 为空串表示全局记忆。
 */
export interface AiMemory {
  conversationId: string;
  key: string;
  value: string;
  updatedAt: number;
}

/** 上游 `AiArtifact`：一次 AI 任务的产物（带内容/提示词双哈希做去重键）。 */
export interface AiArtifact {
  id: string;
  taskType: string;
  bookUrl: string;
  chapterIndex?: number;
  contentHash: string;
  promptHash: string;
  modelProfileId: string;
  status: number;
  output?: string;
  errorMessage?: string;
  schemaVersion: number;
  createdAt: number;
  updatedAt: number;
}

/** 上游 `AiPromptPreset`：提示词预设。 */
export interface AiPromptPreset {
  id: string;
  taskType: string;
  name: string;
  instruction: string;
  enabled: boolean;
  builtIn: boolean;
  sortNumber: number;
  createdAt: number;
  updatedAt: number;
}

/**
 * 上游 `AiToolDefinition`（`domain/model/AiModels.kt:415-420`）：
 * 交给模型的工具声明 —— 名字、自然语言说明、JSON Schema 入参。
 */
export interface AiToolDefinition {
  name: string;
  description: string;
  inputSchema: Record<string, Object>;
}

/**
 * 上游 `AiToolCall`（`domain/model/AiModels.kt:422-427`）：
 * 模型发起的一次工具调用，`arguments` 是原始 JSON 文本。
 */
export interface AiToolCall {
  id: string;
  name: string;
  arguments: string;
}

/**
 * 上游 `AiToolResult`（`domain/model/AiModels.kt:429-434`）：
 * 工具执行结果，`content` 是一段 JSON 文本，回灌给模型。
 */
export interface AiToolResult {
  callId: string;
  name: string;
  content: string;
}

/** 上游 `AiTaskPreset`：任务预设（模型 + 提示词模板 + 参数 + 分块策略）。 */
export interface AiTaskPreset {
  id: string;
  taskType: string;
  name: string;
  modelProfileId: string;
  promptTemplate: string;
  paramsJson?: string;
  chunkPolicyJson?: string;
  enabled: boolean;
  isDefault: boolean;
  sortNumber: number;
  createdAt: number;
  updatedAt: number;
}
