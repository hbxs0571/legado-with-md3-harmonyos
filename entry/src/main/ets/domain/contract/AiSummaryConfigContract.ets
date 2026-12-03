/**
 * AI 章节摘要设置页契约（状态 / Intent / Effect）。
 *
 * 逐项对齐上游 `ui/config/ai/summary/AiSummaryConfigContract.kt`（38 行，全文）。
 */
import { AI_PROMPT_DEFAULT_CHAPTER_SUMMARY } from '../../model/AiGeneration';
import { DEFAULT_TEMPERATURE } from '../model/TranslationConstants';

/**
 * 上游 `:7-11 AiSummaryConfigDialog`：目前只有「编辑提示词」一支。
 *
 * 本地用判别字段表达；`currentPrompt` 是打开对话框那一刻的快照 ——
 * 用户在对话框里改字不该立刻反映到页面状态，取消时要能回到快照值。
 */
export interface AiSummaryConfigDialog {
  kind: string;
  currentPrompt: string;
}

/** 上游 `EditPrompt(currentPrompt)`。 */
export function aiSummaryConfigDialogEditPrompt(currentPrompt: string): AiSummaryConfigDialog {
  return { kind: 'EditPrompt', currentPrompt: currentPrompt };
}

/**
 * 上游 `:13-22 AiSummaryConfigUiState`（7 字段）。
 *
 * `defaultPrompt` 与 `promptTemplate` 初值都是内置章节摘要提示词；
 * 前者是「恢复默认」按钮的落点，后者是用户当前值。`initialized` 用来区分
 * 「还没从仓储读到」与「读到了但用户把提示词清空了」。
 */
export interface AiSummaryConfigUiState {
  loading: boolean;
  promptTemplate: string;
  temperature: number;
  maxOutputTokens: number;
  defaultPrompt: string;
  initialized: boolean;
  activeDialog: AiSummaryConfigDialog | undefined;
}

/** 上游 `AiSummaryConfigUiState()` 的默认值。 */
export function emptyAiSummaryConfigUiState(): AiSummaryConfigUiState {
  return {
    loading: true,
    promptTemplate: AI_PROMPT_DEFAULT_CHAPTER_SUMMARY,
    temperature: DEFAULT_TEMPERATURE,
    maxOutputTokens: 0,
    defaultPrompt: AI_PROMPT_DEFAULT_CHAPTER_SUMMARY,
    initialized: false,
    activeDialog: undefined
  };
}

/** 上游 `:24-33 AiSummaryConfigIntent` 8 类的判别值。 */
export type AiSummaryConfigIntentKind =
  | 'UpdatePrompt' | 'OpenPromptDialog' | 'UpdateDialogPrompt' | 'CloseDialog'
  | 'UpdateTemperature' | 'UpdateMaxOutputTokens' | 'ResetPrompt' | 'Save';

/**
 * 上游 `AiSummaryConfigIntent`：八类，两类带数值、两类带字符串、四类无参。
 */
export interface AiSummaryConfigIntent {
  kind: AiSummaryConfigIntentKind;
  textValue: string;
  numberValue: number;
}

/** 上游 `UpdatePrompt(prompt)`。 */
export function aiSummaryConfigIntentUpdatePrompt(prompt: string): AiSummaryConfigIntent {
  return { kind: 'UpdatePrompt', textValue: prompt, numberValue: 0 };
}

/** 上游 `OpenPromptDialog(currentPrompt)`。 */
export function aiSummaryConfigIntentOpenPromptDialog(currentPrompt: string): AiSummaryConfigIntent {
  return { kind: 'OpenPromptDialog', textValue: currentPrompt, numberValue: 0 };
}

/** 上游 `UpdateDialogPrompt(prompt)`。 */
export function aiSummaryConfigIntentUpdateDialogPrompt(prompt: string): AiSummaryConfigIntent {
  return { kind: 'UpdateDialogPrompt', textValue: prompt, numberValue: 0 };
}

/** 上游 `CloseDialog`。 */
export function aiSummaryConfigIntentCloseDialog(): AiSummaryConfigIntent {
  return { kind: 'CloseDialog', textValue: '', numberValue: 0 };
}

/** 上游 `UpdateTemperature(temperature)`。 */
export function aiSummaryConfigIntentUpdateTemperature(temperature: number): AiSummaryConfigIntent {
  return { kind: 'UpdateTemperature', textValue: '', numberValue: temperature };
}

/** 上游 `UpdateMaxOutputTokens(tokens)`。 */
export function aiSummaryConfigIntentUpdateMaxOutputTokens(tokens: number): AiSummaryConfigIntent {
  return { kind: 'UpdateMaxOutputTokens', textValue: '', numberValue: tokens };
}

/** 上游 `ResetPrompt`。 */
export function aiSummaryConfigIntentResetPrompt(): AiSummaryConfigIntent {
  return { kind: 'ResetPrompt', textValue: '', numberValue: 0 };
}

/** 上游 `Save`。 */
export function aiSummaryConfigIntentSave(): AiSummaryConfigIntent {
  return { kind: 'Save', textValue: '', numberValue: 0 };
}

/** 上游 `:35-38 AiSummaryConfigEffect`：两支。 */
export interface AiSummaryConfigEffect {
  kind: string;
  message: string;
}

/** 上游 `ShowMessage(message)`。 */
export function aiSummaryConfigEffectShowMessage(message: string): AiSummaryConfigEffect {
  return { kind: 'ShowMessage', message: message };
}

/** 上游 `NavigateBack`。 */
export function aiSummaryConfigEffectNavigateBack(): AiSummaryConfigEffect {
  return { kind: 'NavigateBack', message: '' };
}
