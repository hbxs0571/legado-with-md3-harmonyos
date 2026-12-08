/**
 * AI 对话页容器，对应上游 `ui/ai/chat/AiChatViewModel.kt`（807 行）。
 *
 * 行为逐条对齐上游：
 * - `observeConversations` / `observeCurrentMessages` 的订阅语义改为「每次写入后主动重载」
 *   （本地 relationalStore 没有变更订阅），入口是 `initialize(context)` 与各写入方法末尾的 `reloadAll()`。
 * - `Job.cancel()` 改为自增 `runToken`：每轮 async 循环开头比对 token，不一致直接退出（等价于取消）。
 * - `lastMessages` → `rawMessages`；`PendingToolRun` → 同名字段，字段与上游一一对应。
 *
 * 平台差异（三处）：
 * 1. 上游 `stopGenerating()` 只 `streamingJob?.cancel()`，`isSending`/`streamingMessage` 由 finally 收尾；
 *    本地没有协程取消，被 token 拦下的收尾块不会再执行，所以 `stopGenerating()` 必须自己把这两个状态写回
 *    （否则界面会永远停在「发送中」）。
 * 2. 上游 `switchBranch` 只调 `selectBranch(messageId)`，方向与夹紧在 Screen 里算；本地同样把「算兄弟」
 *    留在页面（`AiChatPage.switchBranchTarget`），容器只负责落库与重载。
 * 3. 上游 effect 走 Snackbar（带「详情」按钮，点了才弹错误详情框）；本地无 Snackbar 组件，页面把
 *    `ShowMessage` 落成 toast + 详情框（见 `AiChatPage.handleEffect`）。
 */
import { AiChatGateway } from '../domain/gateway/AiChatGateway';
import { AiChatGenerationUseCase } from '../domain/usecase/AiChatGenerationUseCase';
import { AiReadingContext as AiGenerationReadingContext } from '../domain/usecase/AiChatGenerationUseCase';
import { ToolTraceBuilder } from '../ai/ToolTraceBuilder';
import { AiTaskPresetConfig } from '../ai/AiProfileRepository';
import { AiChatMessage, AiToolCall } from '../model/AiAssistant';
import {
  AiGenerateRequest,
  AiStreamEvent,
  AI_REASONING_AUTO,
  AI_ROLE_ASSISTANT,
  AI_ROLE_USER,
  AI_STREAM_CONTENT,
  AI_STREAM_REASONING,
  AI_STREAM_TOOL_CALL_DELTA,
  AI_TASK_CHAT,
  AI_TASK_TRANSLATE_CHAPTER,
  aiReasoningFromStorage
} from '../model/AiGeneration';
import {
  AiChatConversationUi,
  AiChatMessageUi,
  AiReadingContext,
  AiToolConfirmationUi,
  aiConversationUi,
  aiMessageUi,
  aiWithDisplayParts
} from '../model/AiChatModels';
import {
  AiMessagePart,
  AiPartTool,
  AI_APPROVAL_DENIED,
  AI_PART_TOOL,
  aiPartReasoning,
  aiPartText,
  aiPartTool,
  aiTextContent,
  decodeAiMessageParts
} from '../model/AiMessageParts';
import {
  AiChatEffect,
  AiChatIntent,
  AiChatUiState,
  aiChatEffectShowMessage,
  emptyAiChatUiState
} from '../domain/contract/AiChatContract';
import { appContainer } from '../di/AppContainer';

/** 待确认工具描述的最大长度，上游 `toolTrace.toString().take(2000)`。 */
const CHAT_CONFIRM_DESCRIPTION_LIMIT: number = 2000;
/** 拒绝执行工具时的固定说明，逐字照抄上游 `rejectPendingTool`。 */
const CHAT_TOOL_REJECTED_TEXT: string = '工具调用已被你拒绝，我不会执行这些操作。还需要我继续帮你做什么？';
/** 被拒绝工具的结果占位，逐字照抄上游。 */
const CHAT_TOOL_DENIED_OUTPUT: string = '用户拒绝执行此工具调用。';
/** 生成失败时的前缀，逐字照抄上游 `"请求失败：$failureMessage"`。 */
const CHAT_FAILURE_PREFIX: string = '请求失败：';
/** 流式占位消息 id，上游 `setStreamingPlaceholder`。 */
const CHAT_STREAMING_ID: string = 'streaming_temp';
/** 拒绝工具时先上屏的占位消息 id，上游 `rejectPendingTool`。 */
const CHAT_TOOL_REJECTED_ID: string = 'tool_rejected_temp';
/** 起标题失败时的兜底长度，上游 `userContent.take(24)`。 */
const CHAT_TITLE_FALLBACK_LENGTH: number = 24;

/** 上游 `AiChatViewModel.PendingToolRun`：需要确认时把已攒到的内容与待执行调用一起挂起。 */
class PendingToolRun {
  conversationId: string = '';
  assistantTextStart: number = 0;
  round: number = 0;
  parentMessageId: string = '';
  fullText: string = '';
  fullReasoning: string = '';
  toolCalls: AiToolCall[] = [];
  trace: ToolTraceBuilder = new ToolTraceBuilder();
  /** 挂起时的请求体：确认后要拿它去执行工具并继续下一轮。 */
  request: AiGenerateRequest | undefined = undefined;
}

/** `AiChatUiState` 的可变实现：容器内部改字段，对外只给快照。 */
export class AiChatUiStateModel implements AiChatUiState {
  conversations: AiChatConversationUi[] = [];
  messages: AiChatMessageUi[] = [];
  currentConversationId: string | undefined = undefined;
  reasoningLevel: string = AI_REASONING_AUTO;
  isSending: boolean = false;
  streamingMessage: AiChatMessageUi | undefined = undefined;
  pendingToolConfirmation: AiToolConfirmationUi | undefined = undefined;
  readingContext: AiReadingContext | undefined = undefined;

  constructor(state?: AiChatUiState) {
    if (state === undefined) {
      return;
    }
    this.conversations = state.conversations.slice();
    this.messages = state.messages.slice();
    this.currentConversationId = state.currentConversationId;
    this.reasoningLevel = state.reasoningLevel;
    this.isSending = state.isSending;
    this.streamingMessage = state.streamingMessage === undefined
      ? undefined : AiChatUiStateModel.copyMessage(state.streamingMessage);
    this.pendingToolConfirmation = state.pendingToolConfirmation === undefined
      ? undefined : AiChatUiStateModel.copyConfirmation(state.pendingToolConfirmation);
    this.readingContext = state.readingContext === undefined
      ? undefined : AiChatUiStateModel.copyReadingContext(state.readingContext);
  }

  clone(): AiChatUiState {
    return new AiChatUiStateModel(this);
  }

  /** ArkTS 没有展开运算符，逐字段重建。 */
  static copyMessage(message: AiChatMessageUi): AiChatMessageUi {
    const copy: AiChatMessageUi = {
      id: message.id,
      role: message.role,
      parts: message.parts.slice(),
      content: message.content,
      reasoning: message.reasoning,
      toolTrace: message.toolTrace,
      createdAt: message.createdAt,
      thinkingDuration: message.thinkingDuration,
      bookResults: message.bookResults.slice(),
      branchIndex: message.branchIndex,
      totalBranches: message.totalBranches,
      parentMessageId: message.parentMessageId
    };
    return copy;
  }

  static copyConfirmation(confirmation: AiToolConfirmationUi): AiToolConfirmationUi {
    const copy: AiToolConfirmationUi = {
      title: confirmation.title,
      description: confirmation.description
    };
    return copy;
  }

  static copyReadingContext(context: AiReadingContext): AiReadingContext {
    const copy: AiReadingContext = {
      bookUrl: context.bookUrl,
      bookName: context.bookName,
      bookAuthor: context.bookAuthor,
      chapterIndex: context.chapterIndex,
      chapterTitle: context.chapterTitle
    };
    return copy;
  }
}

/** AI 对话页容器。 */
export class AiChatViewModel {
  private state: AiChatUiStateModel = new AiChatUiStateModel(emptyAiChatUiState());
  private stateSink: ((state: AiChatUiState) => void) | undefined = undefined;
  private effectSink: ((effect: AiChatEffect) => void) | undefined = undefined;
  private context: Context | undefined = undefined;
  private disposed: boolean = false;
  /** 异步动作串行链：只串行非流式动作（加载、切会话、删除、重命名）。 */
  private chain: Promise<void> = Promise.resolve();
  /** 上游 `lastMessages`：用于「首轮才起标题」与重新生成时的历史切片。 */
  private rawMessages: AiChatMessage[] = [];
  /** 上游 `pendingToolRun`。 */
  private pendingToolRun: PendingToolRun | undefined = undefined;
  /** 流式生成期间的累积正文与思考（避免每帧都从 state 里取）。 */
  private fullText: string = '';
  private fullReasoning: string = '';
  /** 上游 `thinkingStartTime`：第一个正文 delta 到来时冻结思考耗时。 */
  private thinkingStartTime: number = 0;
  /** 取消令牌：每次发送/停止/切会话都自增，异步循环比对不一致即退出。 */
  private runToken: number = 0;
  /** 本轮工具轨迹：收尾落库时要用它拼工具分段（上游 `saveMessage(..., toolTrace)`）。 */
  private activeTrace: ToolTraceBuilder = new ToolTraceBuilder();
  /** 当前生效的供应商名 / 模型名，上游存在 `conversations[].providerName/modelName` 上。 */
  private providerName: string = '';
  private modelName: string = '';

  bindStateSink(sink: (state: AiChatUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: AiChatEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): AiChatUiState {
    return this.snapshot();
  }

  /** 页面 `aboutToDisappear` 调；上游对应 `onCleared()`。 */
  dispose(): void {
    this.disposed = true;
    this.runToken++;
    this.stateSink = undefined;
    this.effectSink = undefined;
    this.context = undefined;
  }

  /** 注入宿主上下文并触发首屏加载（上游 `init` 里的两个 observe）。 */
  initialize(context: Context | undefined): void {
    this.context = context;
    this.enqueue((): Promise<void> => this.loadAll());
  }

  /** 页面重新可见时重载（上游靠 Room Flow 自动刷新，本地无订阅，见文件头差异 1）。 */
  refresh(): void {
    if (this.disposed) {
      return;
    }
    this.enqueue((): Promise<void> => this.loadAll());
  }

  onIntent(intent: AiChatIntent): void {
    if (this.disposed) {
      return;
    }
    const kind: string = intent.kind;
    if (kind === 'NewConversation') {
      this.enqueue((): Promise<void> => this.createConversation());
      return;
    }
    if (kind === 'SelectConversation') {
      this.enqueue((): Promise<void> => this.selectConversation(intent.textValue));
      return;
    }
    if (kind === 'SendMessage') {
      this.runDetached((): Promise<void> => this.sendMessage(intent.textValue));
      return;
    }
    if (kind === 'StopGenerating') {
      this.stopGenerating();
      return;
    }
    if (kind === 'ConfirmPendingTool') {
      this.runDetached((): Promise<void> => this.confirmPendingTool());
      return;
    }
    if (kind === 'RejectPendingTool') {
      this.runDetached((): Promise<void> => this.rejectPendingTool());
      return;
    }
    if (kind === 'UpdateReasoningLevel') {
      this.updateReasoningLevel(intent.reasoningLevel);
      return;
    }
    if (kind === 'RegenerateMessage') {
      this.runDetached((): Promise<void> => this.regenerateMessage(intent.textValue));
      return;
    }
    if (kind === 'SwitchBranch') {
      this.enqueue((): Promise<void> => this.switchBranch(intent.textValue));
      return;
    }
    if (kind === 'DeleteConversation') {
      this.enqueue((): Promise<void> => this.deleteConversation(intent.textValue));
      return;
    }
    if (kind === 'RenameConversation') {
      this.enqueue((): Promise<void> => this.renameConversation(intent.textValue, intent.secondText));
      return;
    }
    if (kind === 'SetReadingContext') {
      this.mutate((state: AiChatUiStateModel): void => {
        state.readingContext = intent.readingContext;
      });
      return;
    }
  }

  private gateway(): AiChatGateway {
    return appContainer().aiChatGateway;
  }

  /**
   * `model/AiChatModels` 与 `domain/usecase/AiChatGenerationUseCase` 各有一份同形
   * `AiReadingContext`，ArkTS 不支持结构类型，传参前必须显式逐字段构造。
   */
  private generationReadingContext(): AiGenerationReadingContext | undefined {
    const context = this.state.readingContext;
    if (context === undefined) {
      return undefined;
    }
    const mapped: AiGenerationReadingContext = {
      bookUrl: context.bookUrl,
      bookName: context.bookName,
      bookAuthor: context.bookAuthor,
      chapterIndex: context.chapterIndex,
      chapterTitle: context.chapterTitle
    };
    return mapped;
  }

  /** 上游 `observeConversations` + `observeCurrentMessages` 的一次性版本。 */
  private async loadAll(): Promise<void> {
    await this.reloadProviderNames();
    if (this.state.currentConversationId === undefined) {
      const rows = await this.gateway().observeConversations();
      const first = rows[0];
      if (first !== undefined) {
        await this.selectConversation(first.id);
        return;
      }
      await this.createConversation();
      return;
    }
    await this.reloadConversations();
    await this.reloadMessages();
  }

  /** 上游 `selectConversation` 里的模型名取值：CHAT 预设优先，退 TRANSLATE_CHAPTER 预设。 */
  private async reloadProviderNames(): Promise<void> {
    const profile = appContainer().aiProfileGateway;
    let preset: AiTaskPresetConfig | undefined = undefined;
    try {
      preset = await profile.getTaskPreset(AI_TASK_CHAT);
    } catch (_) {
      preset = undefined;
    }
    if (preset === undefined) {
      try {
        preset = await profile.getTaskPreset(AI_TASK_TRANSLATE_CHAPTER);
      } catch (_) {
        preset = undefined;
      }
    }
    if (preset === undefined) {
      this.providerName = '';
      this.modelName = '';
      return;
    }
    this.providerName = preset.model.provider.name;
    this.modelName = preset.model.displayName.length > 0 ? preset.model.displayName : preset.model.modelId;
  }

  /** 上游 `observeConversations`：重建列表并标出选中项。 */
  private async reloadConversations(): Promise<void> {
    const rows = await this.gateway().observeConversations();
    const currentId = this.state.currentConversationId;
    const mapped: AiChatConversationUi[] = [];
    for (let index = 0; index < rows.length; index++) {
      const row = rows[index];
      if (row === undefined) {
        continue;
      }
      mapped.push(aiConversationUi(row, row.id === currentId, this.providerName, this.modelName));
    }
    this.mutate((state: AiChatUiStateModel): void => {
      state.conversations = mapped;
    });
  }

  /** 上游 `observeCurrentMessages`：解码 partsJson + 补 totalBranches。 */
  private async reloadMessages(): Promise<void> {
    const conversationId = this.state.currentConversationId;
    if (conversationId === undefined) {
      this.rawMessages = [];
      this.mutate((state: AiChatUiStateModel): void => {
        state.messages = [];
      });
      return;
    }
    const rows = await this.gateway().observeSelectedMessages(conversationId);
    let counts: Record<string, number> = {};
    try {
      counts = await this.gateway().getBranchCounts(conversationId);
    } catch (_) {
      counts = {};
    }
    const mapped: AiChatMessageUi[] = [];
    for (let index = 0; index < rows.length; index++) {
      const row = rows[index];
      if (row === undefined) {
        continue;
      }
      const ui = aiMessageUi(row);
      if (row.role === AI_ROLE_ASSISTANT && row.parentMessageId !== undefined) {
        const total = AiChatViewModel.branchCountOf(counts, row.parentMessageId);
        if (total > 0) {
          ui.totalBranches = total;
        }
      }
      mapped.push(ui);
    }
    this.rawMessages = rows;
    this.mutate((state: AiChatUiStateModel): void => {
      state.messages = mapped;
    });
  }

  /** `Record<string, number>` 取值（ArkTS 下标访问不返回 `undefined`，改走键遍历）。 */
  private static branchCountOf(counts: Record<string, number>, key: string): number {
    const keys: string[] = Object.keys(counts);
    for (let index = 0; index < keys.length; index++) {
      const current = keys[index];
      if (current !== undefined && current === key) {
        return counts[current];
      }
    }
    return 0;
  }

  /** 上游 `createConversation`。 */
  private async createConversation(): Promise<void> {
    try {
      const conversation = await this.gateway().createConversation();
      await this.selectConversation(conversation.id);
    } catch (error) {
      this.emit(aiChatEffectShowMessage(this.errorText(error, 'Failed to create chat')));
    }
  }

  /** 上游 `selectConversation(id)`：切会话、清流式态、按会话恢复思考档、补模型名。 */
  private async selectConversation(id: string): Promise<void> {
    this.runToken++;
    this.pendingToolRun = undefined;
    this.mutate((state: AiChatUiStateModel): void => {
      state.currentConversationId = id;
      state.streamingMessage = undefined;
      state.pendingToolConfirmation = undefined;
      state.isSending = false;
    });
    const conversation = await this.gateway().getConversation(id);
    if (conversation !== undefined) {
      // 上游：`AiReasoningLevel.valueOf(it.uppercase())` 失败时保留当前值（不是抹成 AUTO）。
      const level = aiReasoningFromStorage(conversation.reasoningLevel, this.state.reasoningLevel);
      this.mutate((state: AiChatUiStateModel): void => {
        state.reasoningLevel = level;
      });
    }
    await this.reloadProviderNames();
    await this.reloadConversations();
    await this.reloadMessages();
  }

  /** 上游 `stopGenerating`：取消在途生成；本地还要自己把终态写回（见文件头差异 1）。 */
  private stopGenerating(): void {
    this.runToken++;
    this.mutate((state: AiChatUiStateModel): void => {
      state.isSending = false;
      state.streamingMessage = undefined;
    });
  }

  /** 上游 `updateReasoningLevel`：先更新界面，再落库到当前会话。 */
  private updateReasoningLevel(level: string): void {
    this.mutate((state: AiChatUiStateModel): void => {
      state.reasoningLevel = level;
    });
    const conversationId = this.state.currentConversationId;
    if (conversationId === undefined) {
      return;
    }
    this.enqueue((): Promise<void> => this.gateway().updateReasoningLevel(conversationId, level));
  }

  /** 上游 `deleteConversation`：删的是当前会话就清空并自动新建一个。 */
  private async deleteConversation(id: string): Promise<void> {
    try {
      await this.gateway().deleteConversation(id);
    } catch (error) {
      this.emit(aiChatEffectShowMessage(this.errorText(error, 'Failed to delete chat')));
      return;
    }
    if (id === this.state.currentConversationId) {
      this.runToken++;
      this.pendingToolRun = undefined;
      this.rawMessages = [];
      this.mutate((state: AiChatUiStateModel): void => {
        state.currentConversationId = undefined;
        state.messages = [];
        state.streamingMessage = undefined;
        state.pendingToolConfirmation = undefined;
        state.isSending = false;
      });
      await this.createConversation();
      return;
    }
    await this.loadAll();
  }

  /** 上游 `renameConversation`。 */
  private async renameConversation(id: string, title: string): Promise<void> {
    await this.gateway().updateConversationTitle(id, title);
    await this.reloadConversations();
  }

  /** 上游 `switchBranch`：只落库并重载，方向与夹紧由页面算。 */
  private async switchBranch(messageId: string): Promise<void> {
    try {
      await this.gateway().selectBranch(messageId);
      await this.reloadMessages();
    } catch (error) {
      this.emit(aiChatEffectShowMessage(this.errorText(error, 'Failed to switch branch')));
    }
  }

  /**
   * 上游 `sendMessage`：建会话 → 存用户消息 → 组请求 → 占位流式消息 →
   * 逐轮收集流 → 需要确认就暂停 → 最后存助手消息 + 首轮起标题。
   */
  private async sendMessage(rawContent: string): Promise<void> {
    const content = rawContent.trim();
    if (content.length === 0 || this.state.isSending) {
      return;
    }
    const context = this.requireContext();
    const historySnapshot: AiChatMessage[] = this.rawMessages.slice();
    const token = ++this.runToken;
    this.mutate((state: AiChatUiStateModel): void => {
      state.isSending = true;
    });
    let conversationId = this.state.currentConversationId;
    let parentMessageId: string = '';
    let assistantText: string | undefined = undefined;
    let failureMessage: string = '';
    let waitingForToolConfirmation: boolean = false;
    try {
      if (conversationId === undefined) {
        const created = await this.gateway().createConversation();
        conversationId = created.id;
        this.mutate((state: AiChatUiStateModel): void => {
          state.currentConversationId = conversationId;
        });
      }
      const userParts: AiMessagePart[] = [aiPartText(content)];
      const userMessage = await this.gateway().saveMessage(conversationId, AI_ROLE_USER, userParts);
      parentMessageId = userMessage.id;
      await this.reloadMessages();
      if (token !== this.runToken) {
        return;
      }
      const request = await AiChatGenerationUseCase.buildRequest(context, content, historySnapshot,
        this.state.reasoningLevel, conversationId, this.generationReadingContext());
      this.setStreamingPlaceholder();
      const trace = new ToolTraceBuilder();
      this.activeTrace = trace;
      waitingForToolConfirmation = await this.runRounds(context, request, trace, token, conversationId,
        0, 0, parentMessageId);
    } catch (error) {
      if (token === this.runToken) {
        failureMessage = this.errorText(error, 'AI chat failed');
        this.emit(aiChatEffectShowMessage(failureMessage));
      }
    } finally {
      if (token === this.runToken) {
        if (waitingForToolConfirmation) {
          assistantText = undefined;
        } else if (this.fullText.length > 0) {
          assistantText = this.fullText;
        } else if (failureMessage.length > 0) {
          assistantText = `${CHAT_FAILURE_PREFIX}${failureMessage}`;
        }
        if (!waitingForToolConfirmation) {
          this.mutate((state: AiChatUiStateModel): void => {
            state.isSending = false;
            state.streamingMessage = undefined;
          });
        }
        if (assistantText !== undefined && conversationId !== undefined) {
          await this.saveAssistantMessage(context, conversationId, assistantText, parentMessageId);
        }
        await this.reloadMessages();
        const hasAssistant = AiChatViewModel.hasAssistant(historySnapshot);
        if (!hasAssistant && assistantText !== undefined && conversationId !== undefined) {
          await this.generateConversationTitle(context, conversationId, content, assistantText);
        }
      }
    }
  }

  /** 上游 `historySnapshot.none { it.role == ASSISTANT }`。 */
  private static hasAssistant(history: AiChatMessage[]): boolean {
    for (let index = 0; index < history.length; index++) {
      const row = history[index];
      if (row !== undefined && row.role === AI_ROLE_ASSISTANT) {
        return true;
      }
    }
    return false;
  }

  /**
   * 上游 `continueToolRounds`：一轮流式收完后看有没有待执行的工具调用。
   * 返回值 true 表示「停下来等用户确认」。
   */
  private async runRounds(context: Context, request: AiGenerateRequest, trace: ToolTraceBuilder,
    token: number, conversationId: string, startRound: number, assistantTextStart: number,
    parentMessageId: string): Promise<boolean> {
    let currentRequest = request;
    let round = startRound;
    let textStart = assistantTextStart;
    const currentTrace = trace;
    while (true) {
      if (token !== this.runToken) {
        return false;
      }
      currentTrace.beginResponse();
      await this.collectStream(currentRequest, currentTrace, token);
      if (token !== this.runToken) {
        return false;
      }
      const toolCalls = currentTrace.pendingToolCalls();
      if (toolCalls.length === 0) {
        return false;
      }
      let needConfirm = false;
      for (let index = 0; index < toolCalls.length; index++) {
        const call = toolCalls[index];
        if (call !== undefined && AiChatGenerationUseCase.requiresConfirmation(call.name)) {
          needConfirm = true;
          break;
        }
      }
      if (needConfirm) {
        const pending = new PendingToolRun();
        pending.conversationId = conversationId;
        pending.assistantTextStart = textStart;
        pending.round = round;
        pending.parentMessageId = parentMessageId;
        pending.fullText = this.fullText;
        pending.fullReasoning = this.fullReasoning;
        pending.toolCalls = toolCalls;
        pending.trace = currentTrace;
        pending.request = currentRequest;
        this.pendingToolRun = pending;
        const names: string[] = [];
        for (let index = 0; index < toolCalls.length; index++) {
          const call = toolCalls[index];
          if (call !== undefined) {
            names.push(call.name);
          }
        }
        const traceText = currentTrace.toString();
        const confirmation: AiToolConfirmationUi = {
          title: names.join(', '),
          description: traceText.length > CHAT_CONFIRM_DESCRIPTION_LIMIT
            ? traceText.substring(0, CHAT_CONFIRM_DESCRIPTION_LIMIT) : traceText
        };
        this.mutate((state: AiChatUiStateModel): void => {
          state.pendingToolConfirmation = confirmation;
          state.isSending = false;
        });
        return true;
      }
      const assistantContent = this.fullText.substring(textStart);
      currentRequest = await AiChatGenerationUseCase.executeToolCalls(context, currentRequest,
        assistantContent, currentTrace, toolCalls, (): void => this.updateStreamingToolTrace(currentTrace));
      round += 1;
      textStart = this.fullText.length;
    }
  }

  /** 上游 `collectStream`：把三种流事件分别落到正文/思考/工具轨迹。 */
  private async collectStream(request: AiGenerateRequest, trace: ToolTraceBuilder, token: number): Promise<void> {
    const gateway = appContainer().aiTextGateway;
    await gateway.generateStream(request, (event: AiStreamEvent): void => {
      if (token !== this.runToken) {
        return;
      }
      if (event.kind === AI_STREAM_CONTENT) {
        const delta = event.text ?? '';
        if (this.fullText.length === 0 && this.thinkingStartTime > 0) {
          this.freezeThinkingDuration();
        }
        this.fullText += delta;
        this.patchStreamingMessage(this.fullText, undefined);
      } else if (event.kind === AI_STREAM_REASONING) {
        const delta = event.text ?? '';
        if (this.fullReasoning.length === 0) {
          this.thinkingStartTime = Date.now();
        }
        this.fullReasoning += delta;
        this.patchStreamingMessage(undefined, this.fullReasoning);
      } else if (event.kind === AI_STREAM_TOOL_CALL_DELTA) {
        trace.append(event);
        this.updateStreamingToolTrace(trace);
      }
    });
  }

  /** 上游 `collectStream` 里「第一个正文 delta 到来时冻结思考耗时」。 */
  private freezeThinkingDuration(): void {
    const current = this.state.streamingMessage;
    if (current === undefined || this.thinkingStartTime <= 0) {
      return;
    }
    const seconds = Math.floor((Date.now() - this.thinkingStartTime) / 1000);
    this.mutate((state: AiChatUiStateModel): void => {
      const streaming = state.streamingMessage;
      if (streaming !== undefined) {
        streaming.thinkingDuration = seconds;
      }
    });
  }

  /** 上游 `setStreamingPlaceholder`。 */
  private setStreamingPlaceholder(): void {
    this.fullText = '';
    this.fullReasoning = '';
    this.thinkingStartTime = 0;
    const placeholder: AiChatMessageUi = {
      id: CHAT_STREAMING_ID,
      role: AI_ROLE_ASSISTANT,
      parts: [],
      content: '',
      reasoning: undefined,
      toolTrace: undefined,
      createdAt: Date.now(),
      thinkingDuration: 0,
      bookResults: [],
      branchIndex: 0,
      totalBranches: 1,
      parentMessageId: undefined
    };
    this.mutate((state: AiChatUiStateModel): void => {
      state.streamingMessage = placeholder;
    });
  }

  /** 局部更新流式消息的正文/思考，并重排展示分段（上游 `withDisplayParts`）。 */
  private patchStreamingMessage(content: string | undefined, reasoning: string | undefined): void {
    this.mutate((state: AiChatUiStateModel): void => {
      const current = state.streamingMessage;
      if (current === undefined) {
        return;
      }
      const reasoningText = reasoning !== undefined ? reasoning : current.reasoning;
      const contentText = content !== undefined ? content : current.content;
      const parts: AiMessagePart[] = [];
      if (reasoningText !== undefined && reasoningText.length > 0) {
        parts.push(aiPartReasoning(reasoningText));
      }
      if (contentText.length > 0) {
        parts.push(aiPartText(contentText));
      }
      current.parts = aiWithDisplayParts(parts);
      current.content = contentText;
      current.reasoning = reasoningText;
      state.streamingMessage = current;
    });
  }

  /** 上游 `updateStreamingToolTrace`：把工具轨迹同步进流式消息的展示分段。 */
  private updateStreamingToolTrace(trace: ToolTraceBuilder): void {
    const traceText = trace.toString();
    const toolParts = trace.toParts();
    const fullReasoning = this.fullReasoning;
    const fullText = this.fullText;
    this.mutate((state: AiChatUiStateModel): void => {
      const current = state.streamingMessage;
      if (current === undefined) {
        return;
      }
      const parts: AiMessagePart[] = [];
      if (fullReasoning.length > 0) {
        parts.push(aiPartReasoning(fullReasoning));
      }
      if (fullText.length > 0) {
        parts.push(aiPartText(fullText));
      }
      for (let index = 0; index < toolParts.length; index++) {
        const part = toolParts[index];
        if (part !== undefined) {
          parts.push(part);
        }
      }
      current.parts = parts;
      current.toolTrace = traceText.length > 0 ? traceText : undefined;
      state.streamingMessage = current;
    });
  }

  /** 上游 `confirmPendingTool`：继续执行被挂起的工具调用。 */
  private async confirmPendingTool(): Promise<void> {
    const pending = this.pendingToolRun;
    if (pending === undefined) {
      return;
    }
    this.pendingToolRun = undefined;
    this.mutate((state: AiChatUiStateModel): void => {
      state.isSending = true;
      state.pendingToolConfirmation = undefined;
    });
    const context = this.requireContext();
    const token = ++this.runToken;
    let waitingForToolConfirmation = false;
    try {
      this.fullText = pending.fullText;
      this.fullReasoning = pending.fullReasoning;
      this.activeTrace = pending.trace;
      const assistantContent = this.fullText.substring(pending.assistantTextStart);
      const baseRequest = pending.request;
      if (baseRequest === undefined) {
        return;
      }
      const followUpRequest = await AiChatGenerationUseCase.executeToolCalls(context, baseRequest,
        assistantContent, pending.trace, pending.toolCalls,
        (): void => this.updateStreamingToolTrace(pending.trace));
      if (token !== this.runToken) {
        return;
      }
      const nextStart = this.fullText.length;
      waitingForToolConfirmation = await this.runRounds(context, followUpRequest, pending.trace, token,
        pending.conversationId, pending.round + 1, nextStart, pending.parentMessageId);
    } catch (error) {
      if (token === this.runToken) {
        this.emit(aiChatEffectShowMessage(this.errorText(error, 'AI tool failed')));
      }
    } finally {
      if (token === this.runToken) {
        if (!waitingForToolConfirmation) {
          this.mutate((state: AiChatUiStateModel): void => {
            state.isSending = false;
            state.streamingMessage = undefined;
          });
        }
        const text = this.fullText;
        if (!waitingForToolConfirmation && pending.conversationId.length > 0 && text.length > 0) {
          await this.saveAssistantMessage(context, pending.conversationId, text, pending.parentMessageId);
        }
        await this.reloadMessages();
      }
    }
  }

  /** 上游 `rejectPendingTool`：把命中调用标成 DENIED，并把固定说明追加到正文。 */
  private async rejectPendingTool(): Promise<void> {
    const pending = this.pendingToolRun;
    if (pending === undefined) {
      return;
    }
    this.pendingToolRun = undefined;
    const deniedIds: string[] = [];
    for (let index = 0; index < pending.toolCalls.length; index++) {
      const call = pending.toolCalls[index];
      if (call !== undefined) {
        deniedIds.push(call.id);
      }
    }
    const assistantText = pending.fullText.trim().length > 0
      ? `${pending.fullText.trim()}\n\n${CHAT_TOOL_REJECTED_TEXT}` : CHAT_TOOL_REJECTED_TEXT;
    const parts: AiMessagePart[] = [];
    if (pending.fullReasoning.trim().length > 0) {
      parts.push(aiPartReasoning(pending.fullReasoning));
    }
    parts.push(aiPartText(assistantText));
    const deniedParts = AiChatViewModel.deniedToolParts(pending.trace, deniedIds);
    for (let index = 0; index < deniedParts.length; index++) {
      const part = deniedParts[index];
      if (part !== undefined) {
        parts.push(part);
      }
    }
    // 上游先塞一条占位消息上屏，落库成功后再清掉。
    const placeholder: AiChatMessageUi = {
      id: CHAT_TOOL_REJECTED_ID,
      role: AI_ROLE_ASSISTANT,
      parts: aiWithDisplayParts(deniedParts),
      content: assistantText,
      reasoning: pending.fullReasoning.length > 0 ? pending.fullReasoning : undefined,
      toolTrace: undefined,
      createdAt: Date.now(),
      thinkingDuration: 0,
      bookResults: [],
      branchIndex: 0,
      totalBranches: 1,
      parentMessageId: pending.parentMessageId
    };
    this.mutate((state: AiChatUiStateModel): void => {
      state.streamingMessage = placeholder;
      state.pendingToolConfirmation = undefined;
      state.isSending = false;
    });
    try {
      await this.gateway().saveMessage(pending.conversationId, AI_ROLE_ASSISTANT, parts,
        pending.parentMessageId, 0);
      this.mutate((state: AiChatUiStateModel): void => {
        state.streamingMessage = undefined;
      });
      await this.reloadMessages();
    } catch (error) {
      this.emit(aiChatEffectShowMessage(
        this.errorText(error, 'Failed to save rejected tool response')));
    }
  }

  /** 上游 `deniedToolParts`：命中调用且 output 为空 → 改成 DENIED + 拒绝文案。 */
  private static deniedToolParts(trace: ToolTraceBuilder, deniedIds: string[]): AiMessagePart[] {
    const source = trace.toParts();
    const result: AiMessagePart[] = [];
    for (let index = 0; index < source.length; index++) {
      const part = source[index];
      if (part === undefined) {
        continue;
      }
      if (part.type !== AI_PART_TOOL) {
        result.push(part);
        continue;
      }
      const tool = part as AiPartTool;
      if (deniedIds.indexOf(tool.toolCallId) >= 0 && tool.output.length === 0) {
        result.push(aiPartTool(tool.toolCallId, tool.toolName, tool.input, CHAT_TOOL_DENIED_OUTPUT,
          AI_APPROVAL_DENIED, tool.rawType));
      } else {
        result.push(part);
      }
    }
    return result;
  }

  /** 上游 `regenerateMessage`：用父用户消息重跑一次，结果作为新分支写入。 */
  private async regenerateMessage(messageId: string): Promise<void> {
    const target = this.state.messages.find((item: AiChatMessageUi): boolean => item.id === messageId);
    if (target === undefined || target.role !== AI_ROLE_ASSISTANT || target.parentMessageId === undefined) {
      return;
    }
    const parentId = target.parentMessageId;
    const parent = this.rawMessages.find((item: AiChatMessage): boolean => item.id === parentId);
    if (parent === undefined) {
      return;
    }
    const parentContent = aiTextContent(decodeAiMessageParts(parent.partsJson));
    const historyBeforeParent: AiChatMessage[] = [];
    for (let index = 0; index < this.rawMessages.length; index++) {
      const row = this.rawMessages[index];
      if (row !== undefined && row.createdAt < parent.createdAt) {
        historyBeforeParent.push(row);
      }
    }
    const context = this.requireContext();
    const conversationId = this.state.currentConversationId;
    if (conversationId === undefined) {
      return;
    }
    const token = ++this.runToken;
    this.mutate((state: AiChatUiStateModel): void => {
      state.isSending = true;
    });
    let assistantText: string | undefined = undefined;
    let failureMessage: string = '';
    let waitingForToolConfirmation: boolean = false;
    try {
      const request = await AiChatGenerationUseCase.buildRequest(context, parentContent, historyBeforeParent,
        this.state.reasoningLevel, conversationId, this.generationReadingContext());
      this.setStreamingPlaceholder();
      const trace = new ToolTraceBuilder();
      this.activeTrace = trace;
      waitingForToolConfirmation = await this.runRounds(context, request, trace, token, conversationId,
        0, 0, parentId);
    } catch (error) {
      if (token === this.runToken) {
        failureMessage = this.errorText(error, 'AI chat failed');
        this.emit(aiChatEffectShowMessage(failureMessage));
      }
    } finally {
      if (token === this.runToken) {
        if (waitingForToolConfirmation) {
          assistantText = undefined;
        } else if (this.fullText.length > 0) {
          assistantText = this.fullText;
        } else if (failureMessage.length > 0) {
          assistantText = `${CHAT_FAILURE_PREFIX}${failureMessage}`;
        }
        if (!waitingForToolConfirmation) {
          this.mutate((state: AiChatUiStateModel): void => {
            state.isSending = false;
            state.streamingMessage = undefined;
          });
        }
        if (assistantText !== undefined) {
          await this.saveRegeneratedMessage(context, conversationId, assistantText, parentId);
        }
        await this.reloadMessages();
      }
    }
  }

  private async saveAssistantMessage(context: Context, conversationId: string, text: string,
    parentMessageId: string): Promise<void> {
    const parts = AiChatGenerationUseCase.buildAssistantParts(text, this.fullReasoning,
      this.activeTrace);
    const duration = this.state.streamingMessage !== undefined
      ? this.state.streamingMessage.thinkingDuration : 0;
    try {
      await this.gateway().saveMessage(conversationId, AI_ROLE_ASSISTANT, parts,
        parentMessageId.length > 0 ? parentMessageId : undefined, duration);
    } catch (error) {
      this.emit(aiChatEffectShowMessage(
        this.errorText(error, 'Failed to save assistant message')));
    }
  }

  private async saveRegeneratedMessage(context: Context, conversationId: string, text: string,
    parentMessageId: string): Promise<void> {
    const parts = AiChatGenerationUseCase.buildAssistantParts(text, this.fullReasoning,
      this.activeTrace);
    const duration = this.state.streamingMessage !== undefined
      ? this.state.streamingMessage.thinkingDuration : 0;
    try {
      await this.gateway().saveRegeneratedMessage(conversationId, AI_ROLE_ASSISTANT, parts,
        parentMessageId, duration);
    } catch (error) {
      this.emit(aiChatEffectShowMessage(
        this.errorText(error, 'Failed to save regenerated message')));
    }
  }

  /** 上游 `generateConversationTitle`：成功才写；失败退「用户输入前 24 字」。 */
  private async generateConversationTitle(context: Context, conversationId: string,
    userContent: string, assistantContent: string): Promise<void> {
    try {
      const title = await AiChatGenerationUseCase.generateTitle(context, userContent, assistantContent,
        this.state.reasoningLevel, conversationId);
      if (title.trim().length > 0) {
        await this.gateway().updateConversationTitle(conversationId, title.trim());
      }
    } catch (_) {
      try {
        await this.gateway().updateConversationTitle(conversationId,
          userContent.substring(0, CHAT_TITLE_FALLBACK_LENGTH));
      } catch (_) {
        // 标题失败不影响对话本身。
      }
    }
    await this.reloadConversations();
  }

  private requireContext(): Context {
    const context = this.context;
    if (context === undefined) {
      throw new Error('AiChatViewModel 尚未初始化上下文');
    }
    return context;
  }

  private errorText(error: Object, fallback: string = ''): string {
    if (error instanceof Error) {
      const message: string = error.message;
      return message.length > 0 ? message : fallback;
    }
    const text: string = String(error);
    return text.length > 0 && text !== 'undefined' ? text : fallback;
  }

  private mutate(change: (state: AiChatUiStateModel) => void): void {
    if (this.disposed) {
      return;
    }
    const next: AiChatUiStateModel = new AiChatUiStateModel(this.state);
    change(next);
    this.state = next;
    const sink = this.stateSink;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
  }

  private snapshot(): AiChatUiState {
    return new AiChatUiStateModel(this.state);
  }

  private emit(effect: AiChatEffect): void {
    const sink = this.effectSink;
    if (sink !== undefined) {
      sink(effect);
    }
  }

  /** 串行链：只给非流式动作用，保证状态改写不并发。 */
  private enqueue(task: () => Promise<void>): void {
    this.chain = this.chain.then(task).catch((error: Object): void => {
      this.emit(aiChatEffectShowMessage(this.errorText(error)));
    });
  }

  /** 流式动作不入串行链（否则 StopGenerating 要排队到生成结束才生效）。 */
  private runDetached(task: () => Promise<void>): void {
    task().catch((error: Object): void => {
      this.emit(aiChatEffectShowMessage(this.errorText(error)));
    });
  }
}
