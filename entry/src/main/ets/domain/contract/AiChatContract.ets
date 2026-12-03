/**
 * AI 对话页契约（状态 / Intent / Effect）。
 *
 * 逐项对齐上游 `ui/ai/chat/AiChatContract.kt`（91 行，全文）。
 *
 * 本地 `model/AiChatModels.ets` 已经有 `AiReadingContext` / `AiChatBookResultUi` /
 * `AiChatConversationUi` / `AiChatMessageUi` / `AiToolConfirmationUi` 五个同形接口
 * （该文件头注释即声明逐条对齐同一份上游契约）。契约层直接复用它们，不另起一套同形类型 ——
 * ArkTS 是名义类型，两套同形接口不能互赋。
 */
import { AiChatConversationUi, AiChatMessageUi, AiReadingContext,
  AiToolConfirmationUi } from '../../model/AiChatModels';
import { AI_REASONING_AUTO } from '../../model/AiGeneration';

/**
 * 上游 `:9-19 AiChatUiState`（8 字段）。
 *
 * `currentConversationId`、`streamingMessage`、`pendingToolConfirmation`、
 * `readingContext` 上游都可空，用 `undefined` 承载。
 */
export interface AiChatUiState {
  conversations: AiChatConversationUi[];
  messages: AiChatMessageUi[];
  currentConversationId: string | undefined;
  reasoningLevel: string;
  isSending: boolean;
  streamingMessage: AiChatMessageUi | undefined;
  pendingToolConfirmation: AiToolConfirmationUi | undefined;
  readingContext: AiReadingContext | undefined;
}

/** 上游 `AiChatUiState()` 的默认值。 */
export function emptyAiChatUiState(): AiChatUiState {
  return {
    conversations: [],
    messages: [],
    currentConversationId: undefined,
    reasoningLevel: AI_REASONING_AUTO,
    isSending: false,
    streamingMessage: undefined,
    pendingToolConfirmation: undefined,
    readingContext: undefined
  };
}

/** 上游 `:74-87 AiChatIntent` 12 类的判别值。 */
export type AiChatIntentKind =
  | 'NewConversation' | 'SelectConversation' | 'SendMessage' | 'StopGenerating'
  | 'ConfirmPendingTool' | 'RejectPendingTool' | 'UpdateReasoningLevel'
  | 'RegenerateMessage' | 'SwitchBranch' | 'DeleteConversation' | 'RenameConversation'
  | 'SetReadingContext';

/**
 * 上游 `AiChatIntent`。
 *
 * 各支参数：
 * - `SelectConversation(id)` / `SendMessage(content)` / `RegenerateMessage(messageId)` /
 *   `SwitchBranch(messageId)` / `DeleteConversation(id)` → `textValue`；
 * - `RenameConversation(id, title)` → `textValue` + `secondText`；
 * - `UpdateReasoningLevel(level)` → `reasoningLevel`；
 * - `SetReadingContext(context)` → `readingContext`（`undefined` 表示清空）。
 */
export interface AiChatIntent {
  kind: AiChatIntentKind;
  textValue: string;
  secondText: string;
  reasoningLevel: string;
  readingContext: AiReadingContext | undefined;
}

/** 上游 `NewConversation`。 */
export function aiChatIntentNewConversation(): AiChatIntent {
  return {
    kind: 'NewConversation', textValue: '', secondText: '', reasoningLevel: AI_REASONING_AUTO,
    readingContext: undefined
  };
}

/** 上游 `SelectConversation(id)`。 */
export function aiChatIntentSelectConversation(id: string): AiChatIntent {
  return {
    kind: 'SelectConversation', textValue: id, secondText: '', reasoningLevel: AI_REASONING_AUTO,
    readingContext: undefined
  };
}

/** 上游 `SendMessage(content)`。 */
export function aiChatIntentSendMessage(content: string): AiChatIntent {
  return {
    kind: 'SendMessage', textValue: content, secondText: '', reasoningLevel: AI_REASONING_AUTO,
    readingContext: undefined
  };
}

/** 上游 `StopGenerating`。 */
export function aiChatIntentStopGenerating(): AiChatIntent {
  return {
    kind: 'StopGenerating', textValue: '', secondText: '', reasoningLevel: AI_REASONING_AUTO,
    readingContext: undefined
  };
}

/** 上游 `ConfirmPendingTool`。 */
export function aiChatIntentConfirmPendingTool(): AiChatIntent {
  return {
    kind: 'ConfirmPendingTool', textValue: '', secondText: '', reasoningLevel: AI_REASONING_AUTO,
    readingContext: undefined
  };
}

/** 上游 `RejectPendingTool`。 */
export function aiChatIntentRejectPendingTool(): AiChatIntent {
  return {
    kind: 'RejectPendingTool', textValue: '', secondText: '', reasoningLevel: AI_REASONING_AUTO,
    readingContext: undefined
  };
}

/** 上游 `UpdateReasoningLevel(level)`。 */
export function aiChatIntentUpdateReasoningLevel(level: string): AiChatIntent {
  return {
    kind: 'UpdateReasoningLevel', textValue: '', secondText: '', reasoningLevel: level,
    readingContext: undefined
  };
}

/** 上游 `RegenerateMessage(messageId)`。 */
export function aiChatIntentRegenerateMessage(messageId: string): AiChatIntent {
  return {
    kind: 'RegenerateMessage', textValue: messageId, secondText: '',
    reasoningLevel: AI_REASONING_AUTO, readingContext: undefined
  };
}

/** 上游 `SwitchBranch(messageId)`。 */
export function aiChatIntentSwitchBranch(messageId: string): AiChatIntent {
  return {
    kind: 'SwitchBranch', textValue: messageId, secondText: '', reasoningLevel: AI_REASONING_AUTO,
    readingContext: undefined
  };
}

/** 上游 `DeleteConversation(id)`。 */
export function aiChatIntentDeleteConversation(id: string): AiChatIntent {
  return {
    kind: 'DeleteConversation', textValue: id, secondText: '', reasoningLevel: AI_REASONING_AUTO,
    readingContext: undefined
  };
}

/** 上游 `RenameConversation(id, title)`。 */
export function aiChatIntentRenameConversation(id: string, title: string): AiChatIntent {
  return {
    kind: 'RenameConversation', textValue: id, secondText: title,
    reasoningLevel: AI_REASONING_AUTO, readingContext: undefined
  };
}

/** 上游 `SetReadingContext(context)`；传 `undefined` 表示清空阅读上下文。 */
export function aiChatIntentSetReadingContext(context: AiReadingContext | undefined): AiChatIntent {
  return {
    kind: 'SetReadingContext', textValue: '', secondText: '', reasoningLevel: AI_REASONING_AUTO,
    readingContext: context
  };
}

/** 上游 `:89-91 AiChatEffect`：只有 `ShowMessage`。 */
export interface AiChatEffect {
  kind: string;
  message: string;
}

/** 上游 `ShowMessage(message)`。 */
export function aiChatEffectShowMessage(message: string): AiChatEffect {
  return { kind: 'ShowMessage', message: message };
}
