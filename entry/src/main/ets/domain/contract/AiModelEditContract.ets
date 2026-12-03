/**
 * AI 模型编辑页契约（状态 / Intent / Effect）。
 *
 * 逐项对齐上游 `ui/config/ai/AiModelEditContract.kt`（54 行，全文）。
 */
import { AI_DEFAULT_TEMPERATURE } from '../../model/AiGeneration';
import { AI_REASONING_MEDIUM } from '../../model/AiGeneration';

/**
 * 上游 `:9-23 AiModelEditUiState`（12 字段）。
 *
 * `temperature` 默认取 `TranslationConstants.DEFAULT_TEMPERATURE`（0.7），
 * `reasoningLevel` 默认 `MEDIUM` —— 两处都是上游显式默认值，不是随手选的。
 * `initialized` 用于「首次进入时把传入的模型值灌进表单」，避免重进页面时覆盖用户改动。
 */
export interface AiModelEditUiState {
  providers: AiModelProviderOptionUi[];
  providerId: string | undefined;
  modelProfileId: string | undefined;
  modelName: string;
  modelId: string;
  contextWindow: number;
  maxOutputTokens: number;
  temperature: number;
  reasoningLevel: string;
  isSaving: boolean;
  isTesting: boolean;
  initialized: boolean;
}

/** 上游 `AiModelEditUiState()` 的默认值。 */
export function emptyAiModelEditUiState(): AiModelEditUiState {
  return {
    providers: [],
    providerId: undefined,
    modelProfileId: undefined,
    modelName: '',
    modelId: '',
    contextWindow: 0,
    maxOutputTokens: 0,
    temperature: AI_DEFAULT_TEMPERATURE,
    reasoningLevel: AI_REASONING_MEDIUM,
    isSaving: false,
    isTesting: false,
    initialized: false
  };
}

/** 上游 `:25-31 AiModelProviderOptionUi`（4 字段）。 */
export interface AiModelProviderOptionUi {
  id: string;
  name: string;
  protocol: string;
  baseUrl: string;
}

/** 上游 `:33-43 AiModelEditIntent` 9 类的判别值。 */
export type AiModelEditIntentKind =
  | 'SelectProvider' | 'UpdateModelName' | 'UpdateModelId' | 'UpdateContextWindow'
  | 'UpdateMaxOutputTokens' | 'UpdateTemperature' | 'UpdateReasoningLevel' | 'Save'
  | 'TestConnection';

/**
 * 上游 `AiModelEditIntent`。
 *
 * 参数承载：
 * - `SelectProvider(providerId)` / `UpdateModelName(value)` / `UpdateModelId(value)`
 *   / `UpdateReasoningLevel(value)` → `textValue`；
 * - `UpdateContextWindow(value)` / `UpdateMaxOutputTokens(value)` → `numberValue`；
 * - `UpdateTemperature(value)` → `temperature`（上游是 `Float`）。
 */
export interface AiModelEditIntent {
  kind: AiModelEditIntentKind;
  textValue: string;
  numberValue: number;
  temperature: number;
}

/** 上游 `SelectProvider(providerId)`。 */
export function aiModelEditIntentSelectProvider(providerId: string): AiModelEditIntent {
  return { kind: 'SelectProvider', textValue: providerId, numberValue: 0, temperature: 0 };
}

/** 上游 `UpdateModelName(value)`。 */
export function aiModelEditIntentUpdateModelName(value: string): AiModelEditIntent {
  return { kind: 'UpdateModelName', textValue: value, numberValue: 0, temperature: 0 };
}

/** 上游 `UpdateModelId(value)`。 */
export function aiModelEditIntentUpdateModelId(value: string): AiModelEditIntent {
  return { kind: 'UpdateModelId', textValue: value, numberValue: 0, temperature: 0 };
}

/** 上游 `UpdateContextWindow(value)`。 */
export function aiModelEditIntentUpdateContextWindow(value: number): AiModelEditIntent {
  return { kind: 'UpdateContextWindow', textValue: '', numberValue: value, temperature: 0 };
}

/** 上游 `UpdateMaxOutputTokens(value)`。 */
export function aiModelEditIntentUpdateMaxOutputTokens(value: number): AiModelEditIntent {
  return { kind: 'UpdateMaxOutputTokens', textValue: '', numberValue: value, temperature: 0 };
}

/** 上游 `UpdateTemperature(value)`。 */
export function aiModelEditIntentUpdateTemperature(value: number): AiModelEditIntent {
  return { kind: 'UpdateTemperature', textValue: '', numberValue: 0, temperature: value };
}

/** 上游 `UpdateReasoningLevel(value)`。 */
export function aiModelEditIntentUpdateReasoningLevel(value: string): AiModelEditIntent {
  return { kind: 'UpdateReasoningLevel', textValue: value, numberValue: 0, temperature: 0 };
}

/** 上游 `Save`。 */
export function aiModelEditIntentSave(): AiModelEditIntent {
  return { kind: 'Save', textValue: '', numberValue: 0, temperature: 0 };
}

/** 上游 `TestConnection`。 */
export function aiModelEditIntentTestConnection(): AiModelEditIntent {
  return { kind: 'TestConnection', textValue: '', numberValue: 0, temperature: 0 };
}

/** 上游 `:45-54 AiModelEditEffect`：三支。 */
export interface AiModelEditEffect {
  kind: string;
  message: string;
}

/** 上游 `ShowMessage(message)`。 */
export function aiModelEditEffectShowMessage(message: string): AiModelEditEffect {
  return { kind: 'ShowMessage', message: message };
}

/** 上游 `NavigateBack`。 */
export function aiModelEditEffectNavigateBack(): AiModelEditEffect {
  return { kind: 'NavigateBack', message: '' };
}

/**
 * 上游 `RequestLocalNetworkPermission`：供应商地址在局域网内，但系统尚未授予
 * 本地网络权限（Android 17+）。宿主申请到权限后重试测试连接，**这不是失败，不提示**。
 *
 * 鸿蒙侧对应的是 `ohos.permission.INTERNET`（已默认授予）与局域网访问，
 * 契约保留这一支是为了让 impl 能如实表达「等权限」这个中间态。
 */
export function aiModelEditEffectRequestLocalNetworkPermission(): AiModelEditEffect {
  return { kind: 'RequestLocalNetworkPermission', message: '' };
}
