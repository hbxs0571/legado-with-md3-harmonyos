/**
 * AI 对话页，对应上游 `ui/ai/chat/AiChatScreen.kt`（1045 行）+ `AiChatViewModel.kt`（807 行）
 * + `AiGeneratedMessageContent.kt`（411 行）+ `AiThinkingCard.kt`（211 行）
 * + `AiChatMessageParts.kt`（57 行）+ `ui/ai/AiReasoningModeButton.kt`（87 行）。
 *
 * 结构对照：
 * - 顶栏：上游 `AiChatScreen.kt:120-180` 是「返回钮 + 标题胶囊（会话标题 + 模型名）+ 菜单 + 新建」，
 *   本地沿用同一排布，标题胶囊用 `themeColorSurfaceSecondary` 圆角 20。
 * - 消息列表：上游 `LazyColumn(spacedBy(12.dp))`，本地 `List` + `space: 12`。
 * - 消息气泡：上游用户消息靠右 `fillMaxWidth(0.86f)` + secondaryContainer；
 *   助手消息整宽、带 `assistantLabel` 小标题。本地按此实现。
 * - 思考/工具卡：上游 `AiThinkingCard` 是「统一卡片」，连续 Reasoning/Tool 合并成一个块
 *   （`AiChatMessageParts.kt:groupMessageParts`）；本地用 `aiGroupMessageParts` 分组后同构渲染。
 * - 待确认工具卡：上游 `PendingToolConfirmationCard`（`AiChatScreen.kt:595-643`），
 *   本地同样放在输入区上方，两个按钮「取消 / 确认」。
 * - 阅读上下文条：上游 `ReadingContextBar`（`:851-918`），本地同构。
 * - 输入区：上游 `ChatInputBar`（`:919-1016`）= 思考模式钮 + 输入框 + 发送/停止。
 * - 历史抽屉：上游 `ModalNavigationDrawer` + `RecentChatsDrawer`（`:644-778`）；
 *   本地没有 drawer 组件，用左侧 82% 宽浮层 + 遮罩实现（与上游同为「从左侧滑出」）。
 *
 * 平台差异（三处，逐条说明）：
 * 1. 上游 `AiChatViewModel` 用 Room Flow 订阅数据库变更（`observeConversations`/`observeMessages`）；
 *    本地 relationalStore 没有变更订阅，改为「每次写入后主动重载」。
 * 2. 上游用 `Job.cancel()` 中断流式生成；本地无协程取消，改用自增 `runToken`：
 *    每轮 async 循环开头比对 token，不一致就直接 return（等价于取消）。
 * 3. 上游 `AiReasoningModeButton` 用 `AppModalBottomSheet` 承载滑杆；本地用 `bindSheet`。
 */
import { common } from '@kit.AbilityKit';
import { AiChatRepository } from '../data/AiChatRepository';
import { AiRepository } from '../data/AiRepository';
import { AiChatGenerationUseCase, AiReadingContext } from '../domain/usecase/AiChatGenerationUseCase';
import { AiTextGateway, aiTextGateway } from '../ai/AiTextGateway';
import { ToolTraceBuilder } from '../ai/ToolTraceBuilder';
import { AiProfileRepository, AiTaskPresetConfig } from '../ai/AiProfileRepository';
import {
  AiChatBookResultUi,
  AiChatConversationUi,
  AiChatMessageUi,
  AiMessagePartBlock,
  AiThinkingStep,
  AiToolConfirmationUi,
  aiContentBlocks,
  aiConversationUi,
  aiFormatRelativeTime,
  aiGroupMessageParts,
  aiMessageUi,
  aiReasoningSteps,
  aiThinkingSteps,
  aiToolSteps,
  aiWithDisplayParts
} from '../model/AiChatModels';
import {
  AiMessagePart,
  AiPartText,
  AiPartTool,
  aiPartText,
  aiPartTool,
  aiTextContent,
  decodeAiMessageParts,
  AI_APPROVAL_DENIED,
  AI_PART_TEXT,
  AI_PART_BOOK_RESULT
} from '../model/AiMessageParts';
import { AiChatConversation, AiChatMessage, AiToolCall } from '../model/AiAssistant';
import {
  AiGenerateRequest,
  AiStreamEvent,
  AI_REASONING_AUTO,
  AI_REASONING_LOW,
  AI_REASONING_MEDIUM,
  AI_REASONING_HIGH,
  AI_REASONING_XHIGH,
  AI_REASONING_MAX,
  AI_REASONING_OFF,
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
  BODY_LARGE,
  BODY_MEDIUM,
  BODY_SMALL,
  LABEL_MEDIUM,
  LABEL_MEDIUM_EMPHASIZED,
  LABEL_SMALL,
  TITLE_MEDIUM,
  TITLE_SMALL
} from '../components/typography/TypographyTokens';
import { MarkdownIntro } from '../components/MarkdownIntro';
import { AppGlyph } from '../components/AppGlyph';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { appContainer } from '../di/AppContainer';

/** 历史抽屉宽度占屏比，上游 `ModalDrawerSheet(width = 280.dp)`。 */
const CHAT_DRAWER_WIDTH_RATIO: number = 0.82;
/** 用户气泡最大宽度占屏比，上游 `fillMaxWidth(0.86f)`。 */
const CHAT_USER_BUBBLE_RATIO: number = 0.86;
/** 待确认工具描述的最大长度，上游 `toolTrace.toString().take(2000)`。 */
const CHAT_CONFIRM_DESCRIPTION_LIMIT: number = 2000;
/** 拒绝执行工具时的固定说明，逐字照抄上游 `AiChatViewModel.kt:rejectPendingTool`。 */
const CHAT_TOOL_REJECTED_TEXT: string = '工具调用已被你拒绝，我不会执行这些操作。还需要我继续帮你做什么？';
/** 被拒绝工具的结果占位，逐字照抄上游。 */
const CHAT_TOOL_DENIED_OUTPUT: string = '用户拒绝执行此工具调用。';
/** 生成失败时的前缀，逐字照抄上游 `"请求失败：$failureMessage"`。 */
const CHAT_FAILURE_PREFIX: string = '请求失败：';
/** 思考模式七档文案，对应上游 `AiReasoningModeButton.kt:label()` 与 `strings.xml:2374-2375`。 */
const CHAT_REASONING_LABELS: string[] = ['关闭', '自动', '轻度', '中', '高', '极高', '最高'];
/** 七档档位名，顺序与上游 `AiReasoningLevel.entries` 一致（`model/AiGeneration.ets` 的 `AI_REASONING_LEVELS` 是模块私有，不能 import）。 */
const CHAT_REASONING_LEVELS: string[] = [AI_REASONING_OFF, AI_REASONING_AUTO, AI_REASONING_LOW,
  AI_REASONING_MEDIUM, AI_REASONING_HIGH, AI_REASONING_XHIGH, AI_REASONING_MAX];

/** 取思考模式在七档表里的下标（找不到按「自动」=1）。 */
function reasoningIndexOf(level: string): number {
  const index = CHAT_REASONING_LEVELS.indexOf(level);
  return index < 0 ? 1 : index;
}

/** 取七档表里的档位名（越界夹到合法区间）。 */
function reasoningLevelAt(index: number): string {
  const safe = Math.min(Math.max(0, Math.round(index)), CHAT_REASONING_LEVELS.length - 1);
  const level = CHAT_REASONING_LEVELS[safe];
  return level === undefined ? AI_REASONING_AUTO : level;
}

/** 取思考模式中文名。 */
function reasoningLabelOf(level: string): string {
  const index = reasoningIndexOf(level);
  const label = CHAT_REASONING_LABELS[index];
  return label === undefined ? '自动' : label;
}

/**
 * 上游 `AiChatViewModel.kt` 的 `PendingToolRun`：工具调用需要用户确认时，
 * 把「已经攒到的正文/思考/轨迹」和「待执行的调用」一起存起来，等确认后继续。
 */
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

@Component
export struct AiChatPage {
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;

  onBack: () => void = () => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};
  /** 点书卡时打开书详情，对应上游 `onOpenBookInfo`；Index 未传时静默忽略。 */
  onOpenBookInfo: (bookUrl: string) => void = (_bookUrl: string) => {};
  /** 从阅读页进入时带上当前书与章节，对应上游 `AiChatRouteScreen(readingContext)`。 */
  @Prop readingBookUrl: string = '';
  @Prop readingBookName: string = '';
  @Prop readingBookAuthor: string = '';
  @Prop readingChapterIndex: number = -1;
  @Prop readingChapterTitle: string = '';

  @State private conversations: AiChatConversationUi[] = [];
  @State private messages: AiChatMessageUi[] = [];
  @State private currentConversationId: string = '';
  @State private reasoningLevel: string = AI_REASONING_AUTO;
  @State private isSending: boolean = false;
  @State private streamingMessage: AiChatMessageUi | undefined = undefined;
  @State private pendingConfirmation: AiToolConfirmationUi | undefined = undefined;
  @State private readingContext: AiReadingContext | undefined = undefined;
  @State private draft: string = '';
  @State private historyVisible: boolean = false;
  @State private searchKeyword: string = '';
  @State private conversationToDelete: string = '';
  @State private errorDialogMessage: string = '';
  @State private showReasoningSheet: boolean = false;
  @State private currentProviderName: string = '';
  @State private currentModelName: string = '';
  @State private atBottom: boolean = true;

  /** 上游 `lastMessages`：用于「首轮才起标题」的判定。 */
  private rawMessages: AiChatMessage[] = [];
  /** 上游 `pendingToolRun`。 */
  private pendingToolRun: PendingToolRun | undefined = undefined;
  /** 流式生成期间的累积正文与思考（避免每帧都从 state 里取）。 */
  private fullText: string = '';
  private fullReasoning: string = '';
  /** 上游 `thinkingStartTime`：第一个正文 delta 到来时冻结思考耗时。 */
  private thinkingStartTime: number = 0;
  /** 取消令牌：每次发送/停止都自增，异步循环比对不一致即退出。 */
  private runToken: number = 0;
  private listScroller: Scroller = new Scroller();

  aboutToAppear(): void {
    this.buildReadingContext();
    this.reloadAll();
  }

  onPageShow(): void {
    this.reloadAll();
  }

  private getContext(): common.UIAbilityContext {
    return this.getUIContext().getHostContext() as common.UIAbilityContext;
  }

  /** 由 `@Prop` 拼出上游 `AiReadingContext`；书名为空时视为「没有阅读上下文」。 */
  private buildReadingContext(): void {
    if (this.readingBookUrl.length === 0 && this.readingBookName.length === 0) {
      this.readingContext = undefined;
      return;
    }
    const context: AiReadingContext = {
      bookUrl: this.readingBookUrl,
      bookName: this.readingBookName,
      bookAuthor: this.readingBookAuthor,
      chapterIndex: this.readingChapterIndex >= 0 ? this.readingChapterIndex : undefined,
      chapterTitle: this.readingChapterTitle
    };
    this.readingContext = context;
  }

  /** 重载会话列表 + 当前会话消息 + 模型名（上游 `observeConversations`/`observeCurrentMessages` 的一次性版本）。 */
  private async reloadAll(): Promise<void> {
    const context = this.getContext();
    await this.reloadModelName(context);
    const rows = await appContainer().aiChat.loadConversations(context);
    const mapped: AiChatConversationUi[] = [];
    for (let index = 0; index < rows.length; index++) {
      const row = rows[index];
      if (row === undefined) {
        continue;
      }
      mapped.push(aiConversationUi(row, row.id === this.currentConversationId,
        this.currentProviderName, this.currentModelName));
    }
    this.conversations = mapped;
    if (this.currentConversationId.length === 0) {
      if (rows.length > 0) {
        const first = rows[0];
        if (first !== undefined) {
          await this.selectConversation(first.id);
          return;
        }
      }
      await this.createConversation();
      return;
    }
    await this.reloadMessages(context);
  }

  /** 上游 `selectConversation` 里的模型名取值：CHAT 预设优先，退 TRANSLATE_CHAPTER 预设。 */
  private async reloadModelName(context: common.UIAbilityContext): Promise<void> {
    let preset: AiTaskPresetConfig | undefined = undefined;
    try {
      preset = await appContainer().aiProfile.getTaskPreset(context, AI_TASK_CHAT);
    } catch (_) {
      preset = undefined;
    }
    if (preset === undefined) {
      try {
        preset = await appContainer().aiProfile.getTaskPreset(context, AI_TASK_TRANSLATE_CHAPTER);
      } catch (_) {
        preset = undefined;
      }
    }
    if (preset === undefined) {
      this.currentProviderName = '';
      this.currentModelName = '';
      return;
    }
    this.currentProviderName = preset.model.provider.name;
    this.currentModelName = preset.model.displayName.length > 0 ? preset.model.displayName : preset.model.modelId;
  }

  /** 上游 `observeCurrentMessages`：解码 partsJson + 补 totalBranches。 */
  private async reloadMessages(context: common.UIAbilityContext): Promise<void> {
    if (this.currentConversationId.length === 0) {
      this.messages = [];
      this.rawMessages = [];
      return;
    }
    const rows = await appContainer().aiChat.loadSelectedMessages(context, this.currentConversationId);
    let counts: Map<string, number> = new Map<string, number>();
    try {
      counts = await appContainer().aiChat.getBranchCounts(context, this.currentConversationId);
    } catch (_) {
      counts = new Map<string, number>();
    }
    const mapped: AiChatMessageUi[] = [];
    for (let index = 0; index < rows.length; index++) {
      const row = rows[index];
      if (row === undefined) {
        continue;
      }
      const ui = aiMessageUi(row);
      if (row.role === AI_ROLE_ASSISTANT && row.parentMessageId !== undefined) {
        const total = counts.get(row.parentMessageId);
        if (total !== undefined && total > 0) {
          ui.totalBranches = total;
        }
      }
      mapped.push(ui);
    }
    this.messages = mapped;
    this.rawMessages = rows;
  }

  private async createConversation(): Promise<void> {
    const context = this.getContext();
    try {
      const conversation = await appContainer().aiChat.createConversation(context);
      await this.selectConversation(conversation.id);
    } catch (error) {
      this.onUnavailableAction(`新建对话失败：${this.errorText(error, 'Failed to create chat')}`);
    }
  }

  /** 上游 `selectConversation(id)`：切会话、清流式态、按会话恢复思考档、补模型名。 */
  private async selectConversation(id: string): Promise<void> {
    this.runToken++;
    this.pendingToolRun = undefined;
    this.currentConversationId = id;
    this.streamingMessage = undefined;
    this.pendingConfirmation = undefined;
    this.isSending = false;
    const context = this.getContext();
    const conversation: AiChatConversation | undefined = await appContainer().aiChat.getConversation(context, id);
    if (conversation !== undefined) {
      this.reasoningLevel = aiReasoningFromStorage(conversation.reasoningLevel, AI_REASONING_AUTO);
    }
    await this.reloadModelName(context);
    await this.reloadMessages(context);
    const mapped: AiChatConversationUi[] = [];
    for (let index = 0; index < this.conversations.length; index++) {
      const row = this.conversations[index];
      if (row === undefined) {
        continue;
      }
      mapped.push(aiConversationUi(
        { id: row.id, title: row.title, reasoningLevel: '', modelProfileId: undefined,
          createdAt: row.updatedAt, updatedAt: row.updatedAt },
        row.id === id, this.currentProviderName, this.currentModelName));
    }
    this.conversations = mapped;
    this.scrollToBottom();
  }

  private async deleteConversation(id: string): Promise<void> {
    const context = this.getContext();
    try {
      await appContainer().aiChat.deleteConversation(context, id);
      if (id === this.currentConversationId) {
        this.currentConversationId = '';
        this.messages = [];
        this.rawMessages = [];
        this.streamingMessage = undefined;
        this.pendingConfirmation = undefined;
      }
      await this.reloadAll();
    } catch (error) {
      this.onUnavailableAction(`删除对话失败：${this.errorText(error, 'Failed to delete chat')}`);
    }
  }

  /** 上游 `updateReasoningLevel`：先更新界面，再落库到当前会话。 */
  private async updateReasoningLevel(level: string): Promise<void> {
    this.reasoningLevel = level;
    if (this.currentConversationId.length === 0) {
      return;
    }
    try {
      await appContainer().aiChat.updateReasoningLevel(this.getContext(), this.currentConversationId, level);
    } catch (_) {
      // 落库失败不影响本次对话，下一轮仍用内存里的档位。
    }
  }

  private stopGenerating(): void {
    this.runToken++;
    this.isSending = false;
    this.streamingMessage = undefined;
  }

  /**
   * 上游 `sendMessage`：建会话 → 存用户消息 → 组请求 → 占位流式消息 →
   * 逐轮收集流 → 需要确认就暂停 → 最后存助手消息 + 首轮起标题。
   */
  private async sendMessage(): Promise<void> {
    const content = this.draft.trim();
    if (content.length === 0 || this.isSending) {
      return;
    }
    const context = this.getContext();
    const historySnapshot = this.rawMessages.slice();
    const token = ++this.runToken;
    this.draft = '';
    this.isSending = true;
    let conversationId = this.currentConversationId;
    let assistantText: string | undefined = undefined;
    let parentMessageId: string = '';
    let waitingForConfirmation = false;
    try {
      if (conversationId.length === 0) {
        const conversation = await appContainer().aiChat.createConversation(context);
        conversationId = conversation.id;
        this.currentConversationId = conversationId;
      }
      const userParts: AiMessagePart[] = [aiPartText(content)];
      const userMessage = await appContainer().aiChat.saveMessage(context, conversationId, AI_ROLE_USER, userParts);
      parentMessageId = userMessage.id;
      await this.reloadMessages(context);
      if (token !== this.runToken) {
        return;
      }
      const request = await AiChatGenerationUseCase.buildRequest(context, content, historySnapshot,
        this.reasoningLevel, conversationId, this.readingContext);
      this.setStreamingPlaceholder();
      const trace = new ToolTraceBuilder();
      const nextRequest = await this.runRounds(context, request, trace, token, conversationId,
        0, 0, parentMessageId);
      if (token !== this.runToken) {
        return;
      }
      waitingForConfirmation = nextRequest === undefined;
      if (!waitingForConfirmation) {
        assistantText = this.fullText;
      }
    } catch (error) {
      if (token === this.runToken) {
        this.errorDialogMessage = this.errorText(error, 'AI request failed');
      }
    } finally {
      if (token === this.runToken) {
        this.isSending = false;
        this.streamingMessage = undefined;
        if (assistantText !== undefined && assistantText.trim().length > 0) {
          await this.saveAssistantMessage(context, conversationId, assistantText, parentMessageId);
        }
        await this.reloadMessages(context);
        this.scrollToBottom();
        const hasAssistant = historySnapshot.some((item) => item.role === AI_ROLE_ASSISTANT);
        if (!hasAssistant && assistantText !== undefined && assistantText.trim().length > 0) {
          await this.generateConversationTitle(context, conversationId, content, assistantText);
        }
      }
    }
  }

  /**
   * 上游 `continueToolRounds`：一轮流式收完后看有没有待执行的工具调用。
   * - 没有 → 结束（返回 undefined）
   * - 有且都需要自动执行 → 执行后带着工具结果再跑一轮
   * - 有任一需要确认 → 存 `PendingToolRun` 并暂停（返回 undefined，但界面弹确认卡）
   * 返回值：undefined 表示本轮结束（含「等确认」），非 undefined 表示可以继续的下一轮请求。
   */
  private async runRounds(context: common.UIAbilityContext, request: AiGenerateRequest,
    trace: ToolTraceBuilder, token: number, conversationId: string, startRound: number,
    assistantTextStart: number, parentMessageId: string): Promise<AiGenerateRequest | undefined> {
    let currentRequest = request;
    let round = startRound;
    let textStart = assistantTextStart;
    let currentTrace = trace;
    while (true) {
      if (token !== this.runToken) {
        return undefined;
      }
      currentTrace.beginResponse();
      await this.collectStream(currentRequest, currentTrace, token);
      if (token !== this.runToken) {
        return undefined;
      }
      const toolCalls = currentTrace.pendingToolCalls();
      if (toolCalls.length === 0) {
        return undefined;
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
        this.pendingConfirmation = confirmation;
        this.isSending = false;
        return undefined;
      }
      const assistantContent = this.fullText.substring(textStart);
      currentRequest = await AiChatGenerationUseCase.executeToolCalls(context, currentRequest,
        assistantContent, currentTrace, toolCalls, () => this.updateStreamingToolTrace(currentTrace));
      round += 1;
      textStart = this.fullText.length;
    }
  }

  /** 上游 `collectStream`：把三种流事件分别落到正文/思考/工具轨迹。 */
  private async collectStream(request: AiGenerateRequest, trace: ToolTraceBuilder, token: number): Promise<void> {
    const gateway: AiTextGateway = aiTextGateway();
    await gateway.generateStream(request, (event: AiStreamEvent) => {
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
    if (this.streamingMessage === undefined || this.thinkingStartTime <= 0) {
      return;
    }
    const seconds = Math.floor((Date.now() - this.thinkingStartTime) / 1000);
    this.streamingMessage.thinkingDuration = seconds;
  }

  /** 上游 `setStreamingPlaceholder`。 */
  private setStreamingPlaceholder(): void {
    this.fullText = '';
    this.fullReasoning = '';
    this.thinkingStartTime = 0;
    const placeholder: AiChatMessageUi = {
      id: 'streaming_temp',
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
    this.streamingMessage = placeholder;
  }

  /** 局部更新流式消息的正文/思考，并重排展示分段（上游 `withDisplayParts`）。 */
  private patchStreamingMessage(content: string | undefined, reasoning: string | undefined): void {
    const current = this.streamingMessage;
    if (current === undefined) {
      return;
    }
    const parts: AiMessagePart[] = [];
    const reasoningText = reasoning !== undefined ? reasoning : current.reasoning;
    if (reasoningText !== undefined && reasoningText.length > 0) {
      parts.push({ type: 'reasoning', text: reasoningText });
    }
    const contentText = content !== undefined ? content : current.content;
    if (contentText.length > 0) {
      parts.push(aiPartText(contentText));
    }
    current.parts = aiWithDisplayParts(parts);
    current.content = contentText;
    current.reasoning = reasoningText;
    this.streamingMessage = current;
  }

  /** 上游 `updateStreamingToolTrace`：把工具轨迹同步进流式消息的展示分段。 */
  private updateStreamingToolTrace(trace: ToolTraceBuilder): void {
    const current = this.streamingMessage;
    if (current === undefined) {
      return;
    }
    const traceText = trace.toString();
    const toolParts = trace.toParts();
    const parts: AiMessagePart[] = [];
    if (this.fullReasoning.length > 0) {
      parts.push({ type: 'reasoning', text: this.fullReasoning });
    }
    if (this.fullText.length > 0) {
      parts.push(aiPartText(this.fullText));
    }
    for (let index = 0; index < toolParts.length; index++) {
      const part = toolParts[index];
      if (part !== undefined) {
        parts.push(part);
      }
    }
    current.parts = parts;
    current.toolTrace = traceText.length > 0 ? traceText : undefined;
    this.streamingMessage = current;
  }

  /** 上游 `confirmPendingTool`：继续执行被挂起的工具调用。 */
  private async confirmPendingTool(): Promise<void> {
    const pending = this.pendingToolRun;
    if (pending === undefined) {
      return;
    }
    this.pendingToolRun = undefined;
    this.pendingConfirmation = undefined;
    const context = this.getContext();
    const token = ++this.runToken;
    this.isSending = true;
    try {
      this.fullText = pending.fullText;
      this.fullReasoning = pending.fullReasoning;
      const assistantContent = this.fullText.substring(pending.assistantTextStart);
      const baseRequest = pending.request;
      if (baseRequest === undefined) {
        return;
      }
      const followUpRequest = await AiChatGenerationUseCase.executeToolCalls(context, baseRequest,
        assistantContent, pending.trace, pending.toolCalls,
        () => this.updateStreamingToolTrace(pending.trace));
      if (token !== this.runToken) {
        return;
      }
      const nextStart = this.fullText.length;
      await this.runRounds(context, followUpRequest, pending.trace, token, pending.conversationId,
        pending.round + 1, nextStart, pending.parentMessageId);
    } catch (error) {
      if (token === this.runToken) {
        this.errorDialogMessage = this.errorText(error, 'Tool execution failed');
      }
    } finally {
      if (token === this.runToken) {
        this.isSending = false;
        this.streamingMessage = undefined;
        const text = this.fullText;
        if (text.trim().length > 0) {
          await this.saveAssistantMessage(context, pending.conversationId, text, pending.parentMessageId);
        }
        await this.reloadMessages(context);
        this.scrollToBottom();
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
    this.pendingConfirmation = undefined;
    const context = this.getContext();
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
      parts.push({ type: 'reasoning', text: pending.fullReasoning });
    }
    parts.push(aiPartText(assistantText));
    const toolParts = pending.trace.toParts();
    for (let index = 0; index < toolParts.length; index++) {
      const part = toolParts[index];
      if (part === undefined || part.type !== 'tool') {
        continue;
      }
      const tool = part as AiPartTool;
      if (deniedIds.indexOf(tool.toolCallId) >= 0 && tool.output.length === 0) {
        parts.push(aiPartTool(tool.toolCallId, tool.toolName, tool.input, CHAT_TOOL_DENIED_OUTPUT,
          AI_APPROVAL_DENIED, tool.rawType));
      } else {
        parts.push(part);
      }
    }
    this.isSending = false;
    try {
      await appContainer().aiChat.saveMessage(context, pending.conversationId, AI_ROLE_ASSISTANT, parts,
        pending.parentMessageId, 0);
      await this.reloadMessages(context);
      this.scrollToBottom();
    } catch (error) {
      this.onUnavailableAction(`保存失败：${this.errorText(error, 'Failed to save rejected tool response')}`);
    }
  }

  /** 上游 `regenerateMessage`：用父用户消息重跑一次，结果作为新分支写入。 */
  private async regenerateMessage(messageId: string): Promise<void> {
    const target = this.messages.find((item) => item.id === messageId);
    if (target === undefined || target.role !== AI_ROLE_ASSISTANT || target.parentMessageId === undefined) {
      return;
    }
    const parentId = target.parentMessageId;
    const parent = this.rawMessages.find((item) => item.id === parentId);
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
    const context = this.getContext();
    const token = ++this.runToken;
    this.isSending = true;
    let assistantText: string | undefined = undefined;
    let waitingForConfirmation = false;
    try {
      const request = await AiChatGenerationUseCase.buildRequest(context, parentContent, historyBeforeParent,
        this.reasoningLevel, this.currentConversationId, this.readingContext);
      this.setStreamingPlaceholder();
      const trace = new ToolTraceBuilder();
      await this.runRounds(context, request, trace, token, this.currentConversationId, 0, 0, parentId);
      if (token !== this.runToken) {
        return;
      }
      waitingForConfirmation = this.pendingConfirmation !== undefined;
      if (!waitingForConfirmation && this.fullText.length > 0) {
        assistantText = this.fullText;
      }
    } catch (error) {
      if (token === this.runToken) {
        this.errorDialogMessage = this.errorText(error, 'AI request failed');
      }
    } finally {
      if (token === this.runToken) {
        this.isSending = false;
        this.streamingMessage = undefined;
        if (assistantText !== undefined) {
          try {
            await appContainer().aiChat.saveRegeneratedMessage(context, this.currentConversationId,
              AI_ROLE_ASSISTANT, [aiPartText(assistantText)], parentId, 0);
          } catch (error) {
            this.onUnavailableAction(`保存失败：${this.errorText(error, 'Failed to save regenerated message')}`);
          }
        }
        await this.reloadMessages(context);
        this.scrollToBottom();
      }
    }
  }

  /** 上游 `SwitchBranch`：切到同父的下一条/上一条分支。 */
  private async switchBranch(messageId: string, forward: boolean): Promise<void> {
    const context = this.getContext();
    const target = this.messages.find((item) => item.id === messageId);
    if (target === undefined || target.parentMessageId === undefined) {
      return;
    }
    try {
      const siblings = await appContainer().aiChat.getBranches(context, target.parentMessageId);
      if (siblings.length <= 1) {
        return;
      }
      let index = siblings.findIndex((item) => item.id === messageId);
      if (index < 0) {
        return;
      }
      index = forward ? index + 1 : index - 1;
      if (index < 0) {
        index = siblings.length - 1;
      }
      if (index >= siblings.length) {
        index = 0;
      }
      const next = siblings[index];
      if (next === undefined) {
        return;
      }
      await appContainer().aiChat.selectBranch(context, next.id);
      await this.reloadMessages(context);
    } catch (_) {
      // 分支切换失败保持原样。
    }
  }

  private async saveAssistantMessage(context: common.UIAbilityContext, conversationId: string,
    text: string, parentMessageId: string): Promise<void> {
    const parts: AiMessagePart[] = [];
    if (this.fullReasoning.trim().length > 0) {
      parts.push({ type: 'reasoning', text: this.fullReasoning });
    }
    parts.push(aiPartText(text));
    const duration = this.streamingMessage !== undefined ? this.streamingMessage.thinkingDuration : 0;
    try {
      await appContainer().aiChat.saveMessage(context, conversationId, AI_ROLE_ASSISTANT, parts,
        parentMessageId.length > 0 ? parentMessageId : undefined, duration);
    } catch (error) {
      this.onUnavailableAction(`保存失败：${this.errorText(error, 'Failed to save assistant message')}`);
    }
  }

  /** 上游 `generateConversationTitle`：失败退「用户输入前 20 字」。 */
  private async generateConversationTitle(context: common.UIAbilityContext, conversationId: string,
    userContent: string, assistantContent: string): Promise<void> {
    try {
      const title = await AiChatGenerationUseCase.generateTitle(context, userContent, assistantContent,
        this.reasoningLevel, conversationId);
      if (title.trim().length > 0) {
        await appContainer().aiChat.updateConversationTitle(context, conversationId, title.trim());
      }
    } catch (_) {
      try {
        await appContainer().aiChat.updateConversationTitle(context, conversationId, userContent.substring(0, 20));
      } catch (_) {
        // 标题失败不影响对话本身。
      }
    }
    await this.reloadAll();
  }

  private scrollToBottom(): void {
    this.atBottom = true;
    this.listScroller.scrollEdge(Edge.Bottom);
  }

  private errorText(error: Object, fallback: string): string {
    if (error instanceof Error && error.message.length > 0) {
      return error.message;
    }
    const text = String(error);
    return text.length > 0 && text !== 'undefined' ? text : fallback;
  }

  private pageBackground(): string {
    if (this.themeAppBackground.length > 0) {
      return this.themeAppBackground;
    }
    return this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary;
  }

  private assistantLabel(): string {
    if (this.currentProviderName.length > 0 && this.currentModelName.length > 0) {
      return `${this.currentProviderName} ${this.currentModelName}`;
    }
    return this.currentModelName;
  }

  private conversationTitle(): string {
    const current = this.conversations.find((item) => item.id === this.currentConversationId);
    if (current !== undefined && current.title.trim().length > 0) {
      return current.title;
    }
    return 'AI 对话';
  }

  private modelCaption(): string {
    const current = this.conversations.find((item) => item.id === this.currentConversationId);
    if (current !== undefined && current.modelName.length > 0) {
      return current.modelName;
    }
    return this.currentModelName.length > 0 ? this.currentModelName : '未配置模型';
  }

  private filteredConversations(): AiChatConversationUi[] {
    const keyword = this.searchKeyword.trim().toLowerCase();
    if (keyword.length === 0) {
      return this.conversations;
    }
    const result: AiChatConversationUi[] = [];
    for (let index = 0; index < this.conversations.length; index++) {
      const row = this.conversations[index];
      if (row !== undefined && row.title.toLowerCase().indexOf(keyword) >= 0) {
        result.push(row);
      }
    }
    return result;
  }

  private readingContextLabel(): string {
    const context = this.readingContext;
    if (context === undefined) {
      return '';
    }
    const chapter = context.chapterTitle ?? '';
    return chapter.length > 0 ? `${context.bookName} · ${chapter}` : context.bookName;
  }

  private hasContent(): boolean {
    return this.messages.length > 0 || this.streamingMessage !== undefined;
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Column() {
        this.ChatTopBar()
        if (this.hasContent()) {
          this.MessageList()
        } else {
          this.EmptyHint()
        }
        this.BottomArea()
      }
      .width('100%')
      .height('100%')
      .backgroundColor(this.pageBackground())

      if (this.historyVisible) {
        this.ChatDrawer()
      }

      if (this.errorDialogMessage.length > 0) {
        Column() {
          Column()
            .width('100%').height('100%')
            .backgroundColor('#99000000')
            .onClick(() => {
              this.errorDialogMessage = '';
            })
          this.ErrorDialog()
        }
        .width('100%').height('100%')
        .justifyContent(FlexAlign.Center)
      }
    }
    .width('100%')
    .height('100%')
    .bindSheet(this.showReasoningSheet, this.ReasoningSheet(), {
      height: SheetSize.FIT_CONTENT,
      dragBar: true,
      showClose: false,
      backgroundColor: this.themeColorSurfaceTertiary,
      onDisappear: () => {
        this.showReasoningSheet = false;
      }
    })
  }

  /** 顶栏：返回 + 标题胶囊（会话标题 / 模型名）+ 历史 + 新建，对齐 `AiChatScreen.kt:120-180`。 */
  @Builder
  private ChatTopBar() {
    Row() {
      Row() {
        Image($r('app.media.reader_back')).width(20).height(20).fillColor(this.themeColorTextPrimary)
      }
      .width(36).height(36).borderRadius(18)
      .justifyContent(FlexAlign.Center)
      .onClick(() => this.handleBack())
      .accessibilityText('返回')

      Column() {
        Text(this.conversationTitle())
          .fontSize(LABEL_MEDIUM_EMPHASIZED).fontColor(this.themeColorTextPrimary)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.modelCaption())
          .fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          .margin({ top: 1 })
      }
      .alignItems(HorizontalAlign.Center)
      .layoutWeight(1)
      .padding({ left: 8, right: 8, top: 4, bottom: 4 })
      .backgroundColor(this.themeColorSurfaceSecondary)
      .borderRadius(20)
      .constraintSize({ minHeight: 40 })
      .justifyContent(FlexAlign.Center)

      Row() {
        AppGlyph({ name: 'menuOpen', glyphSize: 19, tint: this.themeColorTextSecondary })
      }
      .width(36).height(36).borderRadius(18)
      .justifyContent(FlexAlign.Center)
      .onClick(() => {
        this.historyVisible = true;
      })
      .accessibilityText('最近对话')

      Row() {
        AppGlyph({ name: 'add', glyphSize: 19, tint: this.themeColorTextSecondary })
      }
      .width(36).height(36).borderRadius(18)
      .justifyContent(FlexAlign.Center)
      .onClick(() => {
        this.draft = '';
        this.createConversation();
      })
      .accessibilityText('新建对话')
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 8, bottom: 8 })
    .alignItems(VerticalAlign.Center)
  }

  /** 消息列表：`space: 12` 对齐上游 `spacedBy(12.dp)`。 */
  @Builder
  private MessageList() {
    List({ space: 12, scroller: this.listScroller }) {
      ForEach(this.messages, (message: AiChatMessageUi) => {
        ListItem() {
          this.MessageItem(message)
        }
      }, (message: AiChatMessageUi) => message.id)

      if (this.streamingMessage !== undefined) {
        ListItem() {
          this.MessageItem(this.streamingMessage)
        }
      }

      ListItem() {
        Row().width('100%').height(1)
      }
    }
    .width('100%')
    .layoutWeight(1)
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
    .padding({ left: 8, right: 8, top: 8, bottom: 8 })
    .onReachEnd(() => {
      this.atBottom = true;
    })
    .onScrollIndex((_start: number, _end: number) => {
      this.atBottom = false;
    })
  }

  /** 单条消息：用户靠右窄气泡，助手整宽 + 小标题，对齐 `ChatMessageItem`（`:798-850`）。 */
  @Builder
  private MessageItem(message: AiChatMessageUi) {
    if (message.role === AI_ROLE_USER) {
      Row() {
        Column() {
          this.MessageBody(message)
        }
        .constraintSize({ maxWidth: `${CHAT_USER_BUBBLE_RATIO * 100}%` })
        .padding(12)
        .backgroundColor(this.themeColorSurfaceSecondary)
        .borderRadius(16)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .justifyContent(FlexAlign.End)
    } else {
      Column() {
        Text(this.assistantLabel().length > 0 ? this.assistantLabel() : '助手')
          .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
          .width('100%')
          .margin({ bottom: 8 })
        this.MessageBody(message)
        this.BranchBar(message)
      }
      .width('100%')
      .padding({ left: 4, right: 4, top: 2, bottom: 2 })
      .alignItems(HorizontalAlign.Start)
    }
  }

  /** 消息主体：思考卡 → 工具卡 → 正文/书卡，对齐 `AiGeneratedMessageContent` 的渲染顺序。 */
  @Builder
  private MessageBody(message: AiChatMessageUi) {
    Column() {
      if (aiReasoningSteps(aiThinkingSteps(aiGroupMessageParts(message.parts, message.thinkingDuration))).length > 0) {
        this.ThinkingCard(message, true)
      }
      if (aiToolSteps(aiThinkingSteps(aiGroupMessageParts(message.parts, message.thinkingDuration))).length > 0) {
        this.ThinkingCard(message, false)
      }
      ForEach(aiContentBlocks(aiGroupMessageParts(message.parts, message.thinkingDuration)),
        (block: AiMessagePartBlock) => {
          this.ContentBlockItem(block, message)
        }, (block: AiMessagePartBlock) => `${message.id}-${block.kind}-${block.index}`)
      if (message.parts.length === 0) {
        if (message.content.length > 0) {
          this.TextContent(message.content, message.role === AI_ROLE_USER, message.id === 'streaming_temp')
        } else if (message.reasoning !== undefined && message.reasoning.length > 0) {
          Text(message.reasoning)
            .fontSize(BODY_SMALL).fontColor(this.themeColorTextTertiary)
            .width('100%')
        }
        if (message.bookResults.length > 0) {
          this.BookResults(message.bookResults)
        }
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  /** 单个内容块：文本走 `TextContent`，书卡走 `BookResults`（上游 `contentBlocks.forEach` 的两支）。 */
  @Builder
  private ContentBlockItem(block: AiMessagePartBlock, message: AiChatMessageUi) {
    if (block.part !== undefined && block.part.type === AI_PART_TEXT) {
      this.TextContent((block.part as AiPartText).text, message.role === AI_ROLE_USER,
        message.id === 'streaming_temp')
    } else if (block.part !== undefined && block.part.type === AI_PART_BOOK_RESULT) {
      this.BookResults(message.bookResults)
    }
  }

  /** 正文：用户纯文本、助手 Markdown，流式空白时显示省略号（上游 `StreamingDots`）。 */
  @Builder
  private TextContent(text: string, isUser: boolean, isStreaming: boolean) {
    if (isUser) {
      Text(text)
        .fontSize(BODY_LARGE).fontColor(this.themeColorTextPrimary)
        .width('100%')
    } else if (text.length > 0) {
      MarkdownIntro({
        source: text,
        textColor: this.themeColorTextPrimary,
        bodySize: BODY_MEDIUM,
        onLinkClick: (url: string) => this.onOpenBookInfo(url)
      })
        .width('100%')
    } else if (isStreaming) {
      Text('...')
        .fontSize(BODY_LARGE).fontColor(this.themeColorTextTertiary)
    }
  }

  /**
   * 思考/工具卡，对齐 `AiThinkingCard.kt`：
   * - 标题：两者都有「思考与工具」/ 只有工具「工具调用」/ 流式中「思考中」/ 否则「思考」
   * - 只有思考才显示秒数
   * - 工具卡不自动展开（`autoExpandWhileStreaming = false`）
   */
  @Builder
  private ThinkingCard(message: AiChatMessageUi, reasoningOnly: boolean) {
    Column() {
      Row() {
        AppGlyph({ name: reasoningOnly ? 'sparkles' : 'settings', glyphSize: 14,
          tint: this.themeColorTextSecondary })
        Text(this.thinkingTitle(message, reasoningOnly))
          .fontSize(LABEL_SMALL).fontColor(this.themeColorTextSecondary)
          .margin({ left: 8 }).layoutWeight(1)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        if (reasoningOnly && message.thinkingDuration > 0) {
          Text(`${message.thinkingDuration}s`)
            .fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary)
            .margin({ right: 8 })
        }
        AppGlyph({ name: 'profileExpandMore', glyphSize: 16, tint: this.themeColorTextTertiary })
      }
      .width('100%')
      .padding({ left: 12, right: 12, top: 10, bottom: 10 })
      .alignItems(VerticalAlign.Center)

      Column() {
        if (reasoningOnly) {
          ForEach(aiReasoningSteps(aiThinkingSteps(aiGroupMessageParts(message.parts, message.thinkingDuration))),
            (step: AiThinkingStep) => {
              MarkdownIntro({
                source: step.text,
                textColor: this.themeColorTextTertiary,
                bodySize: BODY_SMALL,
                onLinkClick: (url: string) => this.onOpenBookInfo(url)
              })
                .width('100%')
                .padding({ left: 12, right: 12, top: 6, bottom: 6 })
            }, (step: AiThinkingStep, index: number) => `${message.id}-r-${index}`)
        } else {
          ForEach(aiToolSteps(aiThinkingSteps(aiGroupMessageParts(message.parts, message.thinkingDuration))),
            (step: AiThinkingStep) => {
              this.ToolStepContent(step)
            }, (step: AiThinkingStep, index: number) => `${message.id}-t-${index}`)
        }
      }
      .width('100%')
      .constraintSize({ maxHeight: 400 })
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .backgroundColor(this.themeColorSurfaceSecondary)
    .borderRadius(12)
    .margin({ bottom: 8 })
  }

  private thinkingTitle(message: AiChatMessageUi, reasoningOnly: boolean): string {
    const blocks = aiGroupMessageParts(message.parts, message.thinkingDuration);
    const steps = aiThinkingSteps(blocks);
    const hasTool = aiToolSteps(steps).length > 0;
    const hasReasoning = aiReasoningSteps(steps).length > 0;
    if (hasTool && hasReasoning) {
      return '思考与工具';
    }
    if (hasTool) {
      return '工具调用';
    }
    if (message.id === 'streaming_temp') {
      return '思考中';
    }
    return '思考';
  }

  /** 工具步骤内容，对齐上游 `ToolStepContent` + `buildToolContent`。 */
  @Builder
  private ToolStepContent(step: AiThinkingStep) {
    Column() {
      Row() {
        Text(step.tool !== undefined ? step.tool.toolName : '')
          .fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary)
        if (step.tool !== undefined && step.tool.output.length === 0 && step.tool.input.length === 0) {
          Text('· 无输出')
            .fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary)
            .margin({ left: 6 })
        }
      }
      .width('100%')
      if (step.tool !== undefined && (step.tool.output.length > 0 || step.tool.input.length > 0)) {
        MarkdownIntro({
          source: this.toolContentText(step),
          textColor: this.themeColorTextTertiary,
          bodySize: BODY_SMALL,
          onLinkClick: (url: string) => this.onOpenBookInfo(url)
        })
          .width('100%')
          .margin({ top: 4 })
      }
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 10, bottom: 10 })
    .alignItems(HorizontalAlign.Start)
  }

  private toolContentText(step: AiThinkingStep): string {
    const tool = step.tool;
    if (tool === undefined) {
      return '';
    }
    let text = '';
    if (tool.input.length > 0) {
      text += `**输入:**\n${tool.input}`;
      if (tool.output.length > 0) {
        text += '\n\n';
      }
    }
    if (tool.output.length > 0) {
      text += `**结果:**\n${tool.output}`;
    }
    return text;
  }

  /** 书卡列表，对齐上游 `BookResultsList` + `ChatBookResultItem`。 */
  @Builder
  private BookResults(books: AiChatBookResultUi[]) {
    if (books.length > 0) {
      Column() {
        Text('相关书籍')
          .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
          .width('100%')
          .margin({ bottom: 6 })
        ForEach(books.slice(0, 8), (book: AiChatBookResultUi) => {
          Row() {
            Column() {
              Text(book.name.length > 0 ? book.name : book.bookUrl)
                .fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary)
                .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
              if (book.author.length > 0) {
                Text(book.author)
                  .fontSize(BODY_SMALL).fontColor(this.themeColorTextSecondary)
                  .maxLines(1).margin({ top: 2 })
              }
              if (this.bookChapterCaption(book).length > 0) {
                Text(this.bookChapterCaption(book))
                  .fontSize(LABEL_SMALL).fontColor(this.themeColorTextSecondary)
                  .maxLines(1).margin({ top: 2 })
              }
              if (book.intro !== undefined && book.intro.length > 0) {
                Text(book.intro)
                  .fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary)
                  .maxLines(2).margin({ top: 2 })
              }
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
          }
          .width('100%')
          .padding(8)
          .backgroundColor(this.themeColorSurfaceSecondary)
          .borderRadius(6)
          .margin({ bottom: 6 })
          .onClick(() => this.onOpenBookInfo(book.bookUrl))
        }, (book: AiChatBookResultUi) => book.bookUrl)
      }
      .width('100%')
      .margin({ top: 10 })
      .alignItems(HorizontalAlign.Start)
    }
  }

  private bookChapterCaption(book: AiChatBookResultUi): string {
    if (book.currentChapterTitle !== undefined && book.currentChapterTitle.length > 0) {
      return book.currentChapterTitle;
    }
    if (book.latestChapterTitle !== undefined && book.latestChapterTitle.length > 0) {
      return book.latestChapterTitle;
    }
    return '';
  }

  /** 分支切换行 + 重新生成，对齐上游 `AiGeneratedMessageContent` 底部工具行。 */
  @Builder
  private BranchBar(message: AiChatMessageUi) {
    if (message.role === AI_ROLE_ASSISTANT && message.id !== 'streaming_temp' && !this.isSending) {
      Row() {
        if (message.totalBranches > 1) {
          Row() {
            Image($r('app.media.reader_back')).width(14).height(14).fillColor(this.themeColorTextTertiary)
          }
          .width(28).height(28).borderRadius(14)
          .justifyContent(FlexAlign.Center)
          .onClick(() => this.switchBranch(message.id, false))

          Text(`${message.branchIndex + 1}/${message.totalBranches}`)
            .fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary)
            .margin({ left: 4, right: 4 })

          Row() {
            AppGlyph({ name: 'arrowForward', glyphSize: 14, tint: this.themeColorTextTertiary })
          }
          .width(28).height(28).borderRadius(14)
          .justifyContent(FlexAlign.Center)
          .onClick(() => this.switchBranch(message.id, true))
        }
        Blank()
        Row() {
          AppGlyph({ name: 'profileRefresh', glyphSize: 16, tint: this.themeColorTextTertiary })
        }
        .width(32).height(32).borderRadius(16)
        .justifyContent(FlexAlign.Center)
        .onClick(() => this.regenerateMessage(message.id))
        .accessibilityText('重新生成')
      }
      .width('100%')
      .margin({ top: 4 })
      .alignItems(VerticalAlign.Center)
    }
  }

  /** 空态，对齐上游 `EmptyChatHint`（`ai_chat_empty` = 开始一段对话）。 */
  @Builder
  private EmptyHint() {
    Column() {
      AppGlyph({ name: 'sparkles', glyphSize: 40, tint: this.themeColorAccent })
      Text('开始一段对话')
        .fontSize(BODY_LARGE).fontColor(this.themeColorTextTertiary)
        .margin({ top: 16 })
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
    .padding({ top: 64 })
  }

  /** 底部区：回到底部钮 + 待确认工具卡 + 阅读上下文条 + 输入区。 */
  @Builder
  private BottomArea() {
    Column() {
      if (!this.atBottom && this.hasContent()) {
        Row() {
          AppGlyph({ name: 'unfoldMore', glyphSize: 18, tint: this.themeColorTextSecondary })
        }
        .width(36).height(36).borderRadius(18)
        .justifyContent(FlexAlign.Center)
        .backgroundColor(this.themeColorSurfaceSecondary)
        .margin({ bottom: 8 })
        .onClick(() => this.scrollToBottom())
        .accessibilityText('回到底部')
      }

      if (this.pendingConfirmation !== undefined) {
        this.PendingToolCard(this.pendingConfirmation)
      }

      if (this.readingContext !== undefined) {
        this.ReadingContextBar()
      }

      this.ChatInputBar()
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
    .padding({ top: 8, bottom: 12 })
  }

  /** 待确认工具卡，对齐上游 `PendingToolConfirmationCard`（`:595-643`）。 */
  @Builder
  private PendingToolCard(confirmation: AiToolConfirmationUi) {
    Column() {
      Text('确认工具操作')
        .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextSecondary)
        .width('100%')
      Text(confirmation.title)
        .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary)
        .width('100%').margin({ top: 4 })
        .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      Text(confirmation.description)
        .fontSize(BODY_SMALL).fontColor(this.themeColorTextSecondary)
        .width('100%').margin({ top: 4 })
        .maxLines(6).textOverflow({ overflow: TextOverflow.Ellipsis })
      Row() {
        Blank()
        Text('取消')
          .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextSecondary)
          .padding({ left: 12, right: 12, top: 6, bottom: 6 })
          .onClick(() => this.rejectPendingTool())
        Text('确认')
          .fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
          .padding({ left: 12, right: 12, top: 6, bottom: 6 })
          .margin({ left: 8 })
          .onClick(() => this.confirmPendingTool())
      }
      .width('100%')
      .margin({ top: 8 })
    }
    .width('100%')
    .padding(12)
    .backgroundColor(this.themeColorSurfaceSecondary)
    .borderRadius(12)
    .margin({ bottom: 8 })
    .alignItems(HorizontalAlign.Start)
  }

  /** 阅读上下文条，对齐上游 `ReadingContextBar`（`:851-918`）。 */
  @Builder
  private ReadingContextBar() {
    Row() {
      AppGlyph({ name: 'book', glyphSize: 16, tint: this.themeColorTextSecondary })
      Text(this.readingContextLabel())
        .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary)
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1).margin({ left: 6 })
      Row() {
        AppGlyph({ name: 'profileClose', glyphSize: 14, tint: this.themeColorTextSecondary })
      }
      .width(24).height(24).borderRadius(12)
      .justifyContent(FlexAlign.Center)
      .onClick(() => {
        this.readingContext = undefined;
      })
      .accessibilityText('清除阅读上下文')
    }
    .width('100%')
    .padding({ left: 12, right: 4, top: 4, bottom: 4 })
    .backgroundColor(this.themeColorSurfaceSecondary)
    .borderRadius(16)
    .margin({ bottom: 6, left: 46, right: 46 })
    .alignItems(VerticalAlign.Center)
  }

  /** 输入区，对齐上游 `ChatInputBar`（`:919-1016`）：思考模式钮 + 输入框 + 发送/停止。 */
  @Builder
  private ChatInputBar() {
    Row() {
      Row() {
        AppGlyph({
          name: 'sparkles',
          glyphSize: 18,
          tint: this.reasoningLevel === AI_REASONING_AUTO ? this.themeColorTextTertiary : this.themeColorAccent
        })
      }
      .width(36).height(36).borderRadius(18)
      .justifyContent(FlexAlign.Center)
      .enabled(!this.isSending)
      .onClick(() => {
        if (!this.isSending) {
          this.showReasoningSheet = true;
        }
      })
      .accessibilityText('思考模式')

      TextArea({ text: this.draft, placeholder: '输入问题…' })
        .fontSize(BODY_MEDIUM)
        .fontColor(this.themeColorTextPrimary)
        .placeholderColor(this.themeColorTextTertiary)
        .backgroundColor(Color.Transparent)
        .layoutWeight(1)
        .constraintSize({ minHeight: 36, maxHeight: 160 })
        .onChange((value: string) => {
          this.draft = value;
        })

      if (this.isSending) {
        Row() {
          AppGlyph({ name: 'stop', glyphSize: 20, tint: '#FFFFFF' })
        }
        .width(36).height(36).borderRadius(18)
        .justifyContent(FlexAlign.Center)
        .backgroundColor(this.themeColorAccent)
        .onClick(() => this.stopGenerating())
        .accessibilityText('停止')
      } else {
        Row() {
          AppGlyph({
            name: 'arrowForward',
            glyphSize: 20,
            tint: this.draft.trim().length > 0 ? '#FFFFFF' : this.themeColorTextTertiary
          })
        }
        .width(36).height(36).borderRadius(18)
        .justifyContent(FlexAlign.Center)
        .backgroundColor(this.draft.trim().length > 0 ? this.themeColorAccent : this.themeColorSurfaceTertiary)
        .onClick(() => this.sendMessage())
        .accessibilityText('发送')
      }
    }
    .width('100%')
    .padding(8)
    .backgroundColor(this.themeColorSurfaceSecondary)
    .borderRadius(32)
    .margin({ left: 16, right: 16 })
    .alignItems(VerticalAlign.Bottom)
  }

  /** 历史抽屉，对齐上游 `RecentChatsDrawer`（`:644-778`）。 */
  @Builder
  private ChatDrawer() {
    Stack({ alignContent: Alignment.TopStart }) {
      Column()
        .width('100%').height('100%')
        .backgroundColor('#99000000')
        .onClick(() => {
          this.historyVisible = false;
        })

      Column() {
        Row() {
          Text('最近对话')
            .fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
            .layoutWeight(1)
          Row() {
            AppGlyph({ name: 'add', glyphSize: 19, tint: this.themeColorTextSecondary })
          }
          .width(36).height(36).borderRadius(18)
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            this.historyVisible = false;
            this.createConversation();
          })
          .accessibilityText('新建对话')
        }
        .width('100%')
        .padding(16)
        .alignItems(VerticalAlign.Center)

        Row() {
          AppGlyph({ name: 'search', glyphSize: 16, tint: this.themeColorTextTertiary })
          TextInput({ text: this.searchKeyword, placeholder: '搜索' })
            .fontSize(BODY_MEDIUM)
            .fontColor(this.themeColorTextPrimary)
            .placeholderColor(this.themeColorTextTertiary)
            .backgroundColor(Color.Transparent)
            .layoutWeight(1)
            .onChange((value: string) => {
              this.searchKeyword = value;
            })
        }
        .width('100%')
        .padding({ left: 12, right: 12 })
        .backgroundColor(this.themeColorSurfaceSecondary)
        .borderRadius(20)
        .margin({ left: 16, right: 16, bottom: 8 })
        .alignItems(VerticalAlign.Center)

        List({ space: 4 }) {
          ForEach(this.filteredConversations(), (item: AiChatConversationUi) => {
            ListItem() {
              Column() {
                Text(item.title.trim().length > 0 ? item.title : 'AI 对话')
                  .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary)
                  .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
                  .width('100%')
                Text(aiFormatRelativeTime(item.updatedAt))
                  .fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary)
                  .width('100%').margin({ top: 2 })
              }
              .width('100%')
              .padding({ left: 12, right: 12, top: 10, bottom: 10 })
              .backgroundColor(item.isSelected ? this.themeColorSurfaceSecondary : Color.Transparent)
              .borderRadius(12)
              .alignItems(HorizontalAlign.Start)
              .onClick(() => {
                this.historyVisible = false;
                this.selectConversation(item.id);
              })
              .gesture(LongPressGesture().onAction(() => {
                this.conversationToDelete = item.id;
              }))
            }
          }, (item: AiChatConversationUi) => item.id)
        }
        .width('100%')
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .padding({ left: 12, right: 12 })
      }
      .width(`${CHAT_DRAWER_WIDTH_RATIO * 100}%`)
      .height('100%')
      .backgroundColor(this.themeColorSurfaceTertiary)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
  }

  /** 思考模式选择，对齐上游 `AiReasoningModeButton.kt` 的弹层（七档滑杆）。 */
  @Builder
  private ReasoningSheet() {
    Column() {
      Text('思考模式')
        .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
      Text(reasoningLabelOf(this.reasoningLevel))
        .fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
        .margin({ top: 8 })
      Slider({
        value: reasoningIndexOf(this.reasoningLevel),
        min: 0,
        max: CHAT_REASONING_LEVELS.length - 1,
        step: 1,
        style: SliderStyle.OutSet
      })
        .blockColor(this.themeColorAccent)
        .selectedColor(this.themeColorAccent)
        .trackColor(this.themeColorSurfaceSecondary)
        .showSteps(true)
        .showTips(false)
        .width('100%')
        .margin({ top: 16, bottom: 8 })
        .onChange((value: number) => {
          this.updateReasoningLevel(reasoningLevelAt(value));
        })
    }
    .width('100%')
    .padding({ left: 24, right: 24, top: 32, bottom: 32 })
    .alignItems(HorizontalAlign.Center)
  }

  /** 错误详情弹窗，对齐上游 `AppAlertDialog(title = error_details)`。 */
  @Builder
  private ErrorDialog() {
    Column() {
      AppAlertDialog({
        title: '错误详情',
        text: this.errorDialogMessage,
        confirmText: '确认',
        showDismiss: false,
        onConfirm: () => {
          this.errorDialogMessage = '';
        }
      })
    }
    .width('90%')
  }

  private handleBack(): void {
    if (this.historyVisible) {
      this.historyVisible = false;
      return;
    }
    this.onBack();
  }
}
