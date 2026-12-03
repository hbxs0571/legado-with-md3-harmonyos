/**
 * AI 供应商编辑页契约（状态 / Intent / Effect）。
 *
 * 逐项对齐上游 `ui/config/ai/AiProviderEditContract.kt`（115 行，全文）。
 */
import { AI_PROTOCOL_OPENAI_CHAT, AI_REASONING_MEDIUM } from '../../model/AiGeneration';

/**
 * 上游 `:9-27 AiProviderEditUiState`（16 字段）。
 *
 * `providerName` 默认 `"OpenAI Compatible"`、`protocol` 默认 `AiProtocol.OPENAI_CHAT_COMPLETIONS`、
 * `modelName`/`modelId` 在预设里、`temperature` 默认 `0.3`（注意与模型编辑页的 0.7 不同）——
 * 三处默认值都是上游显式写的，不是随手取的。
 *
 * `editingModel` 为 `undefined` 表示模型编辑弹层关闭。
 */
export interface AiProviderEditUiState {
  providerPresets: AiProviderPresetUi[];
  fetchedModels: AiFetchedModelUi[];
  selectedProviderPresetId: string;
  providerId: string | undefined;
  providerName: string;
  protocol: string;
  baseUrl: string;
  modelsUrl: string;
  apiKey: string;
  customHeaders: AiProviderHeaderUi[];
  providerModels: AiProviderModelUi[];
  editingModel: AiProviderModelEditorUi | undefined;
  isTesting: boolean;
  isSaving: boolean;
  isFetchingModels: boolean;
  initialized: boolean;
}

/** 上游 `AiProviderEditUiState()` 的默认值。 */
export function emptyAiProviderEditUiState(): AiProviderEditUiState {
  return {
    providerPresets: [],
    fetchedModels: [],
    selectedProviderPresetId: '',
    providerId: undefined,
    providerName: 'OpenAI Compatible',
    protocol: AI_PROTOCOL_OPENAI_CHAT,
    baseUrl: '',
    modelsUrl: '',
    apiKey: '',
    customHeaders: [],
    providerModels: [],
    editingModel: undefined,
    isTesting: false,
    isSaving: false,
    isFetchingModels: false,
    initialized: false
  };
}

/** 上游 `:29-38 AiProviderPresetUi`（7 字段）：内置供应商模板。 */
export interface AiProviderPresetUi {
  id: string;
  name: string;
  protocol: string;
  baseUrl: string;
  modelsUrl: string;
  modelName: string;
  modelId: string;
}

/** 上游 `:40-44 AiProviderHeaderUi`（2 字段，均默认空串）。 */
export interface AiProviderHeaderUi {
  name: string;
  value: string;
}

/** 上游 `AiProviderHeaderUi()` 的默认值。 */
export function emptyAiProviderHeaderUi(): AiProviderHeaderUi {
  return { name: '', value: '' };
}

/** 上游 `:46-52 AiFetchedModelUi`（4 字段）：从 `modelsUrl` 拉回来的模型。 */
export interface AiFetchedModelUi {
  id: string;
  name: string;
  contextWindow: number;
  maxOutputTokens: number;
}

/** 上游 `:54-64 AiProviderModelUi`（8 字段）：已保存到该供应商下的模型。 */
export interface AiProviderModelUi {
  modelProfileId: string;
  providerId: string;
  modelName: string;
  modelId: string;
  contextWindow: number;
  maxOutputTokens: number;
  temperature: number;
  reasoningLevel: string;
}

/**
 * 上游 `:66-75 AiProviderModelEditorUi`（7 字段）：模型编辑弹层的表单值。
 *
 * `contextWindow` / `maxOutputTokens` / `temperature` 在上游是 **String** 而非数值 ——
 * 输入框允许中间态（空串、只有小数点），保存时才解析。本地照抄这个设计，
 * 不要改成 number 让输入过程丢字。
 */
export interface AiProviderModelEditorUi {
  modelProfileId: string | undefined;
  modelName: string;
  modelId: string;
  contextWindow: string;
  maxOutputTokens: string;
  temperature: string;
  reasoningLevel: string;
}

/** 上游 `AiProviderModelEditorUi()` 的默认值（`temperature` 字符串 `"0.3"`）。 */
export function emptyAiProviderModelEditorUi(): AiProviderModelEditorUi {
  return {
    modelProfileId: undefined,
    modelName: '',
    modelId: '',
    contextWindow: '',
    maxOutputTokens: '',
    temperature: '0.3',
    reasoningLevel: AI_REASONING_MEDIUM
  };
}

/** 上游 `:77-103 AiProviderEditIntent` 23 类的判别值。 */
export type AiProviderEditIntentKind =
  | 'ApplyProviderPreset' | 'UpdateProviderName' | 'UpdateProtocol' | 'UpdateBaseUrl'
  | 'UpdateModelsUrl' | 'UpdateApiKey' | 'UpdateCustomHeaders' | 'AddModel' | 'EditModel'
  | 'DismissModelEditor' | 'UpdateEditingModelName' | 'UpdateEditingModelId'
  | 'UpdateEditingContextWindow' | 'UpdateEditingMaxOutputTokens' | 'UpdateEditingTemperature'
  | 'UpdateEditingReasoningLevel' | 'SaveEditingModel' | 'TestConnection' | 'SaveProvider'
  | 'SyncModels' | 'DeleteProvider' | 'DeleteModel' | 'RetryAfterLocalNetworkPermission';

/**
 * 上游 `AiProviderEditIntent`。
 *
 * 参数承载（一个意图最多带一种参数）：
 * - `ApplyProviderPreset(id)` / `UpdateProviderName` / `UpdateProtocol` / `UpdateBaseUrl`
 *   / `UpdateModelsUrl` / `UpdateApiKey` / `EditModel(modelProfileId)` / `DeleteModel(modelProfileId)`
 *   / `UpdateEditingModelName` / `UpdateEditingModelId` / `UpdateEditingContextWindow`
 *   / `UpdateEditingMaxOutputTokens` / `UpdateEditingTemperature` / `UpdateEditingReasoningLevel`
 *   → `textValue`；
 * - `UpdateCustomHeaders(headers)` → `headers`。
 */
export interface AiProviderEditIntent {
  kind: AiProviderEditIntentKind;
  textValue: string;
  headers: AiProviderHeaderUi[];
}

/** 构造只带 `kind` 的意图（无参分支）。 */
function providerIntent(kind: AiProviderEditIntentKind): AiProviderEditIntent {
  return { kind: kind, textValue: '', headers: [] };
}

/** 构造带单个字符串参数的意图。 */
function providerIntentText(kind: AiProviderEditIntentKind, value: string): AiProviderEditIntent {
  return { kind: kind, textValue: value, headers: [] };
}

/** 上游 `ApplyProviderPreset(id)`。 */
export function aiProviderEditIntentApplyProviderPreset(id: string): AiProviderEditIntent {
  return providerIntentText('ApplyProviderPreset', id);
}

/** 上游 `UpdateProviderName(value)`。 */
export function aiProviderEditIntentUpdateProviderName(value: string): AiProviderEditIntent {
  return providerIntentText('UpdateProviderName', value);
}

/** 上游 `UpdateProtocol(value)`。 */
export function aiProviderEditIntentUpdateProtocol(value: string): AiProviderEditIntent {
  return providerIntentText('UpdateProtocol', value);
}

/** 上游 `UpdateBaseUrl(value)`。 */
export function aiProviderEditIntentUpdateBaseUrl(value: string): AiProviderEditIntent {
  return providerIntentText('UpdateBaseUrl', value);
}

/** 上游 `UpdateModelsUrl(value)`。 */
export function aiProviderEditIntentUpdateModelsUrl(value: string): AiProviderEditIntent {
  return providerIntentText('UpdateModelsUrl', value);
}

/** 上游 `UpdateApiKey(value)`。 */
export function aiProviderEditIntentUpdateApiKey(value: string): AiProviderEditIntent {
  return providerIntentText('UpdateApiKey', value);
}

/** 上游 `UpdateCustomHeaders(headers)`：整体替换，不是逐条增删。 */
export function aiProviderEditIntentUpdateCustomHeaders(headers: AiProviderHeaderUi[]): AiProviderEditIntent {
  return { kind: 'UpdateCustomHeaders', textValue: '', headers: headers };
}

/** 上游 `AddModel`。 */
export function aiProviderEditIntentAddModel(): AiProviderEditIntent {
  return providerIntent('AddModel');
}

/** 上游 `EditModel(modelProfileId)`。 */
export function aiProviderEditIntentEditModel(modelProfileId: string): AiProviderEditIntent {
  return providerIntentText('EditModel', modelProfileId);
}

/** 上游 `DismissModelEditor`。 */
export function aiProviderEditIntentDismissModelEditor(): AiProviderEditIntent {
  return providerIntent('DismissModelEditor');
}

/** 上游 `UpdateEditingModelName(value)`。 */
export function aiProviderEditIntentUpdateEditingModelName(value: string): AiProviderEditIntent {
  return providerIntentText('UpdateEditingModelName', value);
}

/** 上游 `UpdateEditingModelId(value)`。 */
export function aiProviderEditIntentUpdateEditingModelId(value: string): AiProviderEditIntent {
  return providerIntentText('UpdateEditingModelId', value);
}

/** 上游 `UpdateEditingContextWindow(value)`。 */
export function aiProviderEditIntentUpdateEditingContextWindow(value: string): AiProviderEditIntent {
  return providerIntentText('UpdateEditingContextWindow', value);
}

/** 上游 `UpdateEditingMaxOutputTokens(value)`。 */
export function aiProviderEditIntentUpdateEditingMaxOutputTokens(value: string): AiProviderEditIntent {
  return providerIntentText('UpdateEditingMaxOutputTokens', value);
}

/** 上游 `UpdateEditingTemperature(value)`。 */
export function aiProviderEditIntentUpdateEditingTemperature(value: string): AiProviderEditIntent {
  return providerIntentText('UpdateEditingTemperature', value);
}

/** 上游 `UpdateEditingReasoningLevel(value)`。 */
export function aiProviderEditIntentUpdateEditingReasoningLevel(value: string): AiProviderEditIntent {
  return providerIntentText('UpdateEditingReasoningLevel', value);
}

/** 上游 `SaveEditingModel`。 */
export function aiProviderEditIntentSaveEditingModel(): AiProviderEditIntent {
  return providerIntent('SaveEditingModel');
}

/** 上游 `TestConnection`。 */
export function aiProviderEditIntentTestConnection(): AiProviderEditIntent {
  return providerIntent('TestConnection');
}

/** 上游 `SaveProvider`。 */
export function aiProviderEditIntentSaveProvider(): AiProviderEditIntent {
  return providerIntent('SaveProvider');
}

/** 上游 `SyncModels`。 */
export function aiProviderEditIntentSyncModels(): AiProviderEditIntent {
  return providerIntent('SyncModels');
}

/** 上游 `DeleteProvider`。 */
export function aiProviderEditIntentDeleteProvider(): AiProviderEditIntent {
  return providerIntent('DeleteProvider');
}

/** 上游 `DeleteModel(modelProfileId)`。 */
export function aiProviderEditIntentDeleteModel(modelProfileId: string): AiProviderEditIntent {
  return providerIntentText('DeleteModel', modelProfileId);
}

/**
 * 上游 `:101-102 RetryAfterLocalNetworkPermission`：本地网络权限授予后由界面触发，
 * 重跑因缺权限被打断的动作，避免再次进入申请分支。
 */
export function aiProviderEditIntentRetryAfterLocalNetworkPermission(): AiProviderEditIntent {
  return providerIntent('RetryAfterLocalNetworkPermission');
}

/** 上游 `:105-115 AiProviderEditEffect` 四支。 */
export interface AiProviderEditEffect {
  kind: string;
  message: string;
}

/** 上游 `ShowMessage(message)`。 */
export function aiProviderEditEffectShowMessage(message: string): AiProviderEditEffect {
  return { kind: 'ShowMessage', message: message };
}

/** 上游 `NavigateBack`。 */
export function aiProviderEditEffectNavigateBack(): AiProviderEditEffect {
  return { kind: 'NavigateBack', message: '' };
}

/** 上游 `NavigateBackAfterDelete`：删除供应商后返回，且不回填旧状态。 */
export function aiProviderEditEffectNavigateBackAfterDelete(): AiProviderEditEffect {
  return { kind: 'NavigateBackAfterDelete', message: '' };
}

/** 上游 `RequestLocalNetworkPermission`：不是失败，不提示；授权后回发 `RetryAfterLocalNetworkPermission`。 */
export function aiProviderEditEffectRequestLocalNetworkPermission(): AiProviderEditEffect {
  return { kind: 'RequestLocalNetworkPermission', message: '' };
}

/** 模型编辑弹层里 `temperature` 输入框的默认字符串（上游 `AiProviderModelEditorUi` 同值）。 */
export const AI_PROVIDER_EDITOR_DEFAULT_TEMPERATURE_TEXT: string = '0.3';

/** 上游 `AiProviderModelUi.temperature` 的默认值（`0.3f`，与模型编辑页的 `DEFAULT_TEMPERATURE` 0.7 不同）。 */
export const AI_PROVIDER_MODEL_DEFAULT_TEMPERATURE: number = 0.3;
