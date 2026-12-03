/**
 * AI 提示词设置页契约（状态 / Intent / Effect）。
 *
 * 逐项对齐上游 `ui/config/ai/prompt/AiPromptConfigContract.kt`（46 行，全文）。
 */
import { AI_PROMPT_DEFAULT_CHAPTER_SUMMARY } from '../../model/AiGeneration';

/**
 * 上游 `:10-17 AiPromptTaskItem`：一行任务类型。
 *
 * `nameResId`/`descResId` 是 Android 资源 id；**本地没有资源 id 概念**（文案走
 * `resources/base/element/string.json`），改成两个字符串字段承载已解析的文案。
 * 这是平台适配层，不是简化：上游这里存 id 是为了让 `stringResource()` 能按语言取文案，
 * 本地在构造 item 时就已经取好。
 */
export interface AiPromptTaskItem {
  taskType: string;
  name: string;
  description: string;
  defaultPrompt: string;
  currentPrompt: string;
}

/**
 * 上游 `:26-30 AiPromptConfigDialog`：编辑单条提示词 / 确认全部恢复默认。
 */
export interface AiPromptConfigDialog {
  kind: string;
  taskType: string;
  currentPrompt: string;
}

/** 上游 `EditPrompt(taskType, currentPrompt)`。 */
export function aiPromptConfigDialogEditPrompt(taskType: string,
  currentPrompt: string): AiPromptConfigDialog {
  return { kind: 'EditPrompt', taskType: taskType, currentPrompt: currentPrompt };
}

/** 上游 `RestoreAllConfirm`。 */
export function aiPromptConfigDialogRestoreAllConfirm(): AiPromptConfigDialog {
  return { kind: 'RestoreAllConfirm', taskType: '', currentPrompt: '' };
}

/** 上游 `:19-24 AiPromptConfigUiState`（3 字段）。 */
export interface AiPromptConfigUiState {
  loading: boolean;
  items: AiPromptTaskItem[];
  activeDialog: AiPromptConfigDialog | undefined;
}

/** 上游 `AiPromptConfigUiState()` 的默认值。 */
export function emptyAiPromptConfigUiState(): AiPromptConfigUiState {
  return { loading: true, items: [], activeDialog: undefined };
}

/**
 * 上游 `:11-17` 的 `defaultPrompt` 初值来源 `AiPromptTemplate`。
 *
 * 本地只把章节摘要那条提到模块级常量，供构造 item 时兜底；其余任务类型的默认提示词
 * 由 `ai/AiProfileRepository.ets` 提供（那边才是提示词模板的唯一来源）。
 */
export const AI_PROMPT_CONFIG_DEFAULT_CHAPTER_SUMMARY: string = AI_PROMPT_DEFAULT_CHAPTER_SUMMARY;

/** 上游 `:32-42 AiPromptConfigIntent` 8 类的判别值。 */
export type AiPromptConfigIntentKind =
  | 'OpenPromptDialog' | 'UpdateDialogPrompt' | 'CloseDialog' | 'SavePrompt'
  | 'ResetPrompt' | 'OpenRestoreAllDialog' | 'RestoreAllDefaults';

/** 上游 `AiPromptConfigIntent`。 */
export interface AiPromptConfigIntent {
  kind: AiPromptConfigIntentKind;
  taskType: string;
  prompt: string;
}

/** 上游 `OpenPromptDialog(taskType, currentPrompt)`。 */
export function aiPromptConfigIntentOpenPromptDialog(taskType: string,
  currentPrompt: string): AiPromptConfigIntent {
  return { kind: 'OpenPromptDialog', taskType: taskType, prompt: currentPrompt };
}

/** 上游 `UpdateDialogPrompt(prompt)`。 */
export function aiPromptConfigIntentUpdateDialogPrompt(prompt: string): AiPromptConfigIntent {
  return { kind: 'UpdateDialogPrompt', taskType: '', prompt: prompt };
}

/** 上游 `CloseDialog`。 */
export function aiPromptConfigIntentCloseDialog(): AiPromptConfigIntent {
  return { kind: 'CloseDialog', taskType: '', prompt: '' };
}

/** 上游 `SavePrompt(taskType, prompt)`。 */
export function aiPromptConfigIntentSavePrompt(taskType: string,
  prompt: string): AiPromptConfigIntent {
  return { kind: 'SavePrompt', taskType: taskType, prompt: prompt };
}

/** 上游 `ResetPrompt(taskType)`。 */
export function aiPromptConfigIntentResetPrompt(taskType: string): AiPromptConfigIntent {
  return { kind: 'ResetPrompt', taskType: taskType, prompt: '' };
}

/** 上游 `OpenRestoreAllDialog`。 */
export function aiPromptConfigIntentOpenRestoreAllDialog(): AiPromptConfigIntent {
  return { kind: 'OpenRestoreAllDialog', taskType: '', prompt: '' };
}

/** 上游 `RestoreAllDefaults`。 */
export function aiPromptConfigIntentRestoreAllDefaults(): AiPromptConfigIntent {
  return { kind: 'RestoreAllDefaults', taskType: '', prompt: '' };
}

/** 上游 `:44-46 AiPromptConfigEffect`：只有 `ShowMessage` 一支。 */
export interface AiPromptConfigEffect {
  kind: string;
  message: string;
}

/** 上游 `ShowMessage(message)`。 */
export function aiPromptConfigEffectShowMessage(message: string): AiPromptConfigEffect {
  return { kind: 'ShowMessage', message: message };
}
