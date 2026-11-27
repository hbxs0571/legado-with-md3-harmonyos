/**
 * AI 设置页与服务商编辑页共用的视图形状，逐条对齐上游
 * `ui/config/ai/AiConfigContract.kt`（51 行）的 `AiConfigUiState` /
 * `AiProviderListItemUi` / `AiModelListItemUi`，以及
 * `AiProviderEditContract.kt`（115 行）的 `AiProviderPresetUi` / `AiProviderHeaderUi` /
 * `AiFetchedModelUi` / `AiProviderModelUi` / `AiProviderModelEditorUi`。
 *
 * 放在单独文件里是为了让两个页面共用同一套行形状，避免各写一份后字段漂移。
 */

/** 上游 `AiProviderListItemUi`：供应商一行（带它的模型，供模型选择弹层分组用）。 */
export interface AiProviderRow {
  providerId: string;
  providerName: string;
  protocol: string;
  baseUrl: string;
  modelCount: number;
  enabled: boolean;
  models: AiModelRow[];
}

/** 上游 `AiModelListItemUi`：模型一行。 */
export interface AiModelRow {
  providerId: string;
  modelProfileId: string;
  providerName: string;
  protocol: string;
  baseUrl: string;
  modelName: string;
  modelId: string;
  contextWindow: number;
  maxOutputTokens: number;
  enabled: boolean;
  isCurrent: boolean;
}

/** 上游 `AiFetchedModelUi`：从服务商拉回来但还没落库的模型。 */
export interface AiFetchedModelRow {
  id: string;
  name: string;
  contextWindow: number;
  maxOutputTokens: number;
}

/** 上游 `AiProviderHeaderUi`：自定义请求头一行。 */
export interface AiProviderHeaderRow {
  name: string;
  value: string;
}

/** 上游 `AiProviderModelUi`：已落库的模型在编辑页里的行。 */
export interface AiProviderModelRow {
  modelProfileId: string;
  providerId: string;
  modelName: string;
  modelId: string;
  contextWindow: number;
  maxOutputTokens: number;
  temperature: number;
  reasoningLevel: string;
}

/** 上游 `AiProviderModelEditorUi`：模型编辑弹层里的草稿（温度是字符串，可编辑到一半）。 */
export interface AiProviderModelEditorRow {
  modelProfileId: string;
  modelName: string;
  modelId: string;
  contextWindow: string;
  maxOutputTokens: string;
  temperature: string;
  reasoningLevel: string;
}
