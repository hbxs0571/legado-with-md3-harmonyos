/**
 * AI 配置总览页契约（状态 / Intent / Effect）。
 *
 * 逐项对齐上游 `ui/config/ai/AiConfigContract.kt`（51 行，全文）。
 */

/**
 * 上游 `:7-16 AiConfigUiState`（7 字段）。
 *
 * `currentModelProfileId` 上游是 `String?`，用 `undefined` 承载「没选」。
 * 三个计数字段（`providerCount` / `modelCount` / `presetCount`）是派生值，
 * 上游在 ViewModel 里算好写进状态，本地同样 —— 界面不重复统计。
 */
export interface AiConfigUiState {
  providers: AiProviderListItemUi[];
  models: AiModelListItemUi[];
  currentModelProfileId: string | undefined;
  currentModelName: string;
  providerCount: number;
  modelCount: number;
  presetCount: number;
}

/** 上游 `AiConfigUiState()` 的默认值。 */
export function emptyAiConfigUiState(): AiConfigUiState {
  return {
    providers: [],
    models: [],
    currentModelProfileId: undefined,
    currentModelName: '',
    providerCount: 0,
    modelCount: 0,
    presetCount: 0
  };
}

/**
 * 上游 `:18-27 AiProviderListItemUi`（7 字段）：一个供应商。
 *
 * `models` 是该供应商下的模型，内嵌而不是另查 —— 上游注释未明说，但从
 * `modelCount` 与 `models` 并存可见：`modelCount` 是全量计数，`models` 是当前展示的子集。
 */
export interface AiProviderListItemUi {
  providerId: string;
  providerName: string;
  protocol: string;
  baseUrl: string;
  modelCount: number;
  enabled: boolean;
  models: AiModelListItemUi[];
}

/** 上游 `:29-42 AiModelListItemUi`（11 字段）：一个模型。 */
export interface AiModelListItemUi {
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

/** 上游 `:44-47 AiConfigIntent`：只有 `SetDefaultModel`。 */
export interface AiConfigIntent {
  kind: string;
  /** `SetDefaultModel.modelProfileId`。 */
  modelProfileId: string;
}

/** 上游 `SetDefaultModel(modelProfileId)`。 */
export function aiConfigIntentSetDefaultModel(modelProfileId: string): AiConfigIntent {
  return { kind: 'SetDefaultModel', modelProfileId: modelProfileId };
}

/** 上游 `:49-51 AiConfigEffect`：只有 `ShowMessage`。 */
export interface AiConfigEffect {
  kind: string;
  message: string;
}

/** 上游 `ShowMessage(message)`。 */
export function aiConfigEffectShowMessage(message: string): AiConfigEffect {
  return { kind: 'ShowMessage', message: message };
}
