/**
 * AI 对话页，对应上游 `ui/ai/chat/AiChatScreen.kt`（1045 行）+ `AiChatViewModel.kt`（807 行）
 * + `AiGeneratedMessageContent.kt`（411 行）+ `AiThinkingCard.kt`（211 行）
 * + `AiChatMessageParts.kt`（57 行）+ `ui/ai/AiReasoningModeButton.kt`（87 行）。
 *
 * 本页为容器驱动：业务逻辑全部在 `viewmodel/AiChatViewModel.ets`，页面只保留纯 UI 状态
 * （草稿、抽屉开合、搜索词、待删除会话、错误详情、思考弹层、是否贴底）。
 *
 * 结构对照：
 * - 顶栏：上游 `AiChatScreen.kt:120-180` 是「返回钮 + 标题胶囊（会话标题 + 模型名）+ 菜单 + 新建」，
 *   本地沿用同一排布，标题胶囊用 `themeColorSurfaceSecondary` 圆角 20。
 * - 消息列表：上游 `LazyColumn(spacedBy(12.dp))`，本地 `List` + `space: 12`。
 * - 消息气泡：上游用户消息靠右 `fillMaxWidth(0.86f)` + secondaryContainer；
 *   助手消息整宽、带 `assistantLabel` 小标题（为空时不显示）。本地按此实现。
 * - 思考/工具卡：上游 `AiThinkingCard` 是「统一卡片」，连续 Reasoning/Tool 合并成一个块
 *   （`AiChatMessageParts.kt:groupMessageParts`）；本地用 `aiGroupMessageParts` 分组后同构渲染。
 * - 待确认工具卡：上游 `PendingToolConfirmationCard`（`AiChatScreen.kt:595-643`），
 *   本地同样放在输入区上方，两个按钮「取消 / 确认」。
 * - 阅读上下文条：上游 `ReadingContextBar`（`:851-918`），本地同构。
 * - 输入区：上游 `ChatInputBar`（`:919-1016`）= 思考模式钮 + 输入框 + 发送/停止。
 * - 历史抽屉：上游 `ModalNavigationDrawer` + `RecentChatsDrawer`（`:644-778`）；
 *   本地没有 drawer 组件，用左侧 82% 宽浮层 + 遮罩实现（与上游同为「从左侧滑出」），
 *   长按行弹「删除对话」确认框（上游 `conversationToDelete` + `AppAlertDialog`）。
 *
 * 平台差异（四处，逐条说明）：
 * 1. 上游 `AiChatViewModel` 用 Room Flow 订阅数据库变更（`observeConversations`/`observeMessages`）；
 *    本地 relationalStore 没有变更订阅，改为「每次写入后主动重载」（容器内 `reloadAll` 系列）。
 * 2. 上游用 `Job.cancel()` 中断流式生成；本地无协程取消，容器改用自增 `runToken`：
 *    每轮 async 循环开头比对 token，不一致就直接 return（等价于取消）。
 * 3. 上游 `AiReasoningModeButton` 用 `AppModalBottomSheet` 承载滑杆；本地用 `bindSheet`。
 * 4. 上游 effect 走 Snackbar（`showSnackbar(message, actionLabel = R.string.details)`，点「详情」才弹
 *    `error_details` 框）；本地没有 Snackbar 组件，改为 toast 提示 + 直接弹错误详情框（等价于把
 *    snackbar 与「详情」两步并成一步），文案仍取上游 `ShowMessage` 的原文。
 */
import { common } from '@kit.AbilityKit';
import {
  AiChatBookResultUi,
  AiChatConversationUi,
  AiChatMessageUi,
  AiMessagePartBlock,
  AiReadingContext,
  AiThinkingStep,
  AiToolConfirmationUi,
  aiContentBlocks,
  aiFormatRelativeTime,
  aiGroupMessageParts,
  aiReasoningSteps,
  aiThinkingSteps,
  aiToolSteps
} from '../model/AiChatModels';
import { AiPartText, AI_PART_BOOK_RESULT, AI_PART_TEXT } from '../model/AiMessageParts';
import {
  AI_REASONING_AUTO,
  AI_REASONING_LOW,
  AI_REASONING_MEDIUM,
  AI_REASONING_HIGH,
  AI_REASONING_XHIGH,
  AI_REASONING_MAX,
  AI_REASONING_OFF,
  AI_ROLE_ASSISTANT,
  AI_ROLE_USER
} from '../model/AiGeneration';
import {
  AiChatEffect,
  AiChatIntent,
  AiChatUiState,
  aiChatIntentDeleteConversation,
  aiChatIntentNewConversation,
  aiChatIntentRegenerateMessage,
  aiChatIntentRejectPendingTool,
  aiChatIntentConfirmPendingTool,
  aiChatIntentSelectConversation,
  aiChatIntentSendMessage,
  aiChatIntentSetReadingContext,
  aiChatIntentStopGenerating,
  aiChatIntentSwitchBranch,
  aiChatIntentUpdateReasoningLevel,
  emptyAiChatUiState
} from '../domain/contract/AiChatContract';
import { AiChatViewModel } from '../viewmodel/AiChatViewModel';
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
import { Strings } from '../lib/Strings';
import { UiStateStore, UiStateValue } from '../lib/UiStateStore';

/** 历史抽屉宽度占屏比，上游 `ModalDrawerSheet(width = 280.dp)`。 */
const CHAT_DRAWER_WIDTH_RATIO: number = 0.82;
/** 用户气泡最大宽度占屏比，上游 `fillMaxWidth(0.86f)`。 */
const CHAT_USER_BUBBLE_RATIO: number = 0.86;
/** 流式占位消息 id，与容器 `CHAT_STREAMING_ID` 一致（用于「思考中」与省略号判定）。 */
const CHAT_STREAMING_ID: string = 'streaming_temp';
/** 会话标题兜底，上游 `R.string.ai_chat`。 */
const CHAT_TITLE_FALLBACK: string = 'AI 对话';
/** 模型名兜底，上游 `R.string.ai_select_model`（「选择模型」）。 */
const CHAT_MODEL_FALLBACK: string = '选择模型';
/** 思考模式七档文案，对应上游 `AiReasoningModeButton.kt:label()` 与 `strings.xml:2374-2375`。 */
const CHAT_REASONING_LABELS: string[] = ['关闭', '自动', '轻度', '中', '高', '极高', '最高'];
/** 七档档位名，顺序与上游 `AiReasoningLevel.entries` 一致。 */
const CHAT_REASONING_LEVELS: string[] = [AI_REASONING_OFF, AI_REASONING_AUTO, AI_REASONING_LOW,
  AI_REASONING_MEDIUM, AI_REASONING_HIGH, AI_REASONING_XHIGH, AI_REASONING_MAX];
/**
 * 界面态命名空间（批11e，批11f 补一处）。本页有四处上游用 `rememberSaveable`：
 * `AiChatScreen.kt:140` 草稿、`:146` 错误详情、`:651` 历史抽屉搜索词，
 * 以及 `AiReasoningModeButton.kt:33` 的思考档位面板显隐（`showReasoningSheet`）。
 * `AiChatScreen.kt:652` 的 `showSearch` 本地没有对应开关（搜索框常驻抽屉），故不存。
 */
const AI_CHAT_UI_NAMESPACE: string = 'aiChat';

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
  @Prop @Watch('onReadingContextChanged') readingBookUrl: string = '';
  @Prop readingBookName: string = '';
  @Prop readingBookAuthor: string = '';
  @Prop readingChapterIndex: number = -1;
  @Prop @Watch('onReadingContextChanged') readingChapterTitle: string = '';

  /** 容器状态：会话、消息、流式消息、待确认工具、思考档位、阅读上下文、发送中。 */
  @State private uiState: AiChatUiState = emptyAiChatUiState();

  /** 以下为纯 UI 状态，不进容器。 */
  @State private draft: string = '';
  @State private historyVisible: boolean = false;
  @State private searchKeyword: string = '';
  @State private conversationToDelete: string = '';
  @State private errorDialogMessage: string = '';
  @State private showReasoningSheet: boolean = false;
  @State private atBottom: boolean = true;

  private model: AiChatViewModel | undefined = undefined;
  private listScroller: Scroller = new Scroller();

  aboutToAppear(): void {
    // 批11e：上游 `AiChatScreen.kt:140` 草稿、`:146` 错误详情、`:651` 抽屉搜索词都是
    // `rememberSaveable`——进程回收后返回、或 Activity 重建时要活下来。平台没有等价 Bundle
    // 通道，改走 `UiStateStore` 落盘（理由见 `lib/UiStateStore.ets` 文件头）。
    UiStateStore.open(this.getUIContext().getHostContext() as Context);
    this.draft = UiStateStore.getString(AI_CHAT_UI_NAMESPACE, 'draft', '');
    this.errorDialogMessage = UiStateStore.getString(AI_CHAT_UI_NAMESPACE, 'errorDialogMessage', '');
    this.searchKeyword = UiStateStore.getString(AI_CHAT_UI_NAMESPACE, 'searchKeyword', '');
    // 批11f：`showReasoningSheet` 对应上游 `AiReasoningModeButton.kt:33 var showSheet by
    // rememberSaveable { mutableStateOf(false) }` —— 是无 key 的 `rememberSaveable`，
    // 重建/进程回收后思考档位面板该还开着。（批11e 的注释误把它记成普通 `remember`，已更正。）
    this.showReasoningSheet = UiStateStore.getBoolean(AI_CHAT_UI_NAMESPACE, 'showReasoningSheet', false);
    this.bindModel();
  }

  aboutToDisappear(): void {
    // 与上面四个 `rememberSaveable` 对应：离开页面时一次写完（只 flush 一次）。
    // `historyVisible` 上游是 `rememberDrawerState(DrawerValue.Closed)`（普通 `remember`），
    // `atBottom` / `conversationToDelete` 同样是普通 `remember`，按红线都不存。
    const values = new Map<string, UiStateValue>();
    values.set('draft', this.draft);
    values.set('errorDialogMessage', this.errorDialogMessage);
    values.set('searchKeyword', this.searchKeyword);
    values.set('showReasoningSheet', this.showReasoningSheet);
    void UiStateStore.commit(this.getUIContext().getHostContext() as Context, AI_CHAT_UI_NAMESPACE, values);
    const model = this.model;
    if (model !== undefined) {
      model.dispose();
    }
    this.model = undefined;
  }

  /** 页面重新可见时重载（上游靠 Room Flow 自动刷新，本地无订阅，见文件头差异 1）。 */
  onPageShow(): void {
    const model = this.model;
    if (model !== undefined) {
      model.refresh();
    }
  }

  /** 上游 `LaunchedEffect(readingContext) { onIntent(SetReadingContext(...)) }`。 */
  private onReadingContextChanged(): void {
    this.dispatch(aiChatIntentSetReadingContext(this.buildReadingContext()));
  }

  private bindModel(): void {
    const model = new AiChatViewModel();
    model.bindStateSink((state: AiChatUiState): void => this.applyUiState(state));
    model.bindEffectSink((effect: AiChatEffect): void => this.handleEffect(effect));
    this.model = model;
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    model.initialize(context);
    model.onIntent(aiChatIntentSetReadingContext(this.buildReadingContext()));
  }

  private applyUiState(state: AiChatUiState): void {
    this.uiState = state;
  }

  private handleEffect(effect: AiChatEffect): void {
    if (effect.kind === 'ShowMessage') {
      // 本地无 Snackbar：toast 提示 + 错误详情框（上游是 snackbar + 点「详情」才弹框）。
      this.onUnavailableAction(effect.message);
      this.errorDialogMessage = effect.message;
    }
  }

  private dispatch(intent: AiChatIntent): void {
    const model = this.model;
    if (model === undefined) {
      return;
    }
    model.onIntent(intent);
  }

  /** 由 `@Prop` 拼出上游 `AiReadingContext`；书名与书址都为空时视为「没有阅读上下文」。 */
  private buildReadingContext(): AiReadingContext | undefined {
    if (this.readingBookUrl.length === 0 && this.readingBookName.length === 0) {
      return undefined;
    }
    const context: AiReadingContext = {
      bookUrl: this.readingBookUrl,
      bookName: this.readingBookName,
      bookAuthor: this.readingBookAuthor,
      chapterIndex: this.readingChapterIndex >= 0 ? this.readingChapterIndex : undefined,
      chapterTitle: this.readingChapterTitle
    };
    return context;
  }

  /** 上游 `currentConversation = conversations.firstOrNull { it.id == currentConversationId } ?: firstOrNull { it.isSelected }`。 */
  private currentConversation(): AiChatConversationUi | undefined {
    const id = this.uiState.currentConversationId;
    if (id !== undefined) {
      const byId = this.uiState.conversations.find((item: AiChatConversationUi): boolean => item.id === id);
      if (byId !== undefined) {
        return byId;
      }
    }
    return this.uiState.conversations.find((item: AiChatConversationUi): boolean => item.isSelected);
  }

  private pageBackground(): string {
    if (this.themeAppBackground.length > 0) {
      return this.themeAppBackground;
    }
    return this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary;
  }

  /** 上游 `assistantLabel`：两者都有才拼，只有模型名就给模型名，没有会话则为空。 */
  private assistantLabel(): string {
    const current = this.currentConversation();
    if (current === undefined) {
      return '';
    }
    const provider = current.providerName;
    const model = current.modelName;
    if (provider.length > 0 && model.length > 0) {
      return `${provider} ${model}`;
    }
    return model;
  }

  private conversationTitle(): string {
    const current = this.currentConversation();
    if (current !== undefined && current.title.trim().length > 0) {
      return current.title;
    }
    return CHAT_TITLE_FALLBACK;
  }

  private modelCaption(): string {
    const current = this.currentConversation();
    if (current !== undefined && current.modelName.length > 0) {
      return current.modelName;
    }
    return CHAT_MODEL_FALLBACK;
  }

  private filteredConversations(): AiChatConversationUi[] {
    const keyword = this.searchKeyword.trim().toLowerCase();
    if (keyword.length === 0) {
      return this.uiState.conversations;
    }
    const result: AiChatConversationUi[] = [];
    for (let index = 0; index < this.uiState.conversations.length; index++) {
      const row = this.uiState.conversations[index];
      if (row !== undefined && row.title.toLowerCase().indexOf(keyword) >= 0) {
        result.push(row);
      }
    }
    return result;
  }

  private readingContextLabel(): string {
    const context = this.uiState.readingContext;
    if (context === undefined) {
      return '';
    }
    const chapter = context.chapterTitle;
    return chapter.length > 0 ? `${context.bookName} · ${chapter}` : context.bookName;
  }

  private hasContent(): boolean {
    return this.uiState.messages.length > 0 || this.uiState.streamingMessage !== undefined;
  }

  private scrollToBottom(): void {
    this.atBottom = true;
    this.listScroller.scrollEdge(Edge.Bottom);
  }

  private send(): void {
    const content = this.draft.trim();
    if (content.length === 0 || this.uiState.isSending) {
      return;
    }
    this.draft = '';
    this.dispatch(aiChatIntentSendMessage(content));
  }

  /**
   * 上游 `AiChatScreen.kt:335-366`：方向 ±1、夹紧不环绕，siblings 由「同父同角色」现算。
   * 容器只负责 `selectBranch` 与重载。
   */
  private switchBranch(message: AiChatMessageUi, forward: boolean): void {
    if (message.totalBranches <= 1) {
      return;
    }
    const parentId = message.parentMessageId;
    if (parentId === undefined) {
      return;
    }
    const siblings: AiChatMessageUi[] = [];
    for (let index = 0; index < this.uiState.messages.length; index++) {
      const row = this.uiState.messages[index];
      if (row !== undefined && row.parentMessageId === parentId && row.role === message.role) {
        siblings.push(row);
      }
    }
    if (siblings.length <= 1) {
      return;
    }
    let currentIdx = -1;
    for (let index = 0; index < siblings.length; index++) {
      const row = siblings[index];
      if (row !== undefined && row.id === message.id) {
        currentIdx = index;
        break;
      }
    }
    if (currentIdx < 0) {
      return;
    }
    const delta = forward ? 1 : -1;
    const targetIdx = Math.min(Math.max(currentIdx + delta, 0), siblings.length - 1);
    const target = siblings[targetIdx];
    if (target === undefined) {
      return;
    }
    this.dispatch(aiChatIntentSwitchBranch(target.id));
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
    if (message.id === CHAT_STREAMING_ID) {
      return Strings.get('ai_reasoning_streaming');
    }
    return Strings.get('ai_reasoning_trace');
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

  private bookChapterCaption(book: AiChatBookResultUi): string {
    if (book.currentChapterTitle !== undefined && book.currentChapterTitle.length > 0) {
      return book.currentChapterTitle;
    }
    if (book.latestChapterTitle !== undefined && book.latestChapterTitle.length > 0) {
      return book.latestChapterTitle;
    }
    return '';
  }

  private handleBack(): void {
    if (this.historyVisible) {
      this.historyVisible = false;
      return;
    }
    this.onBack();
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
        this.DialogMask()
        this.ErrorDialog()
      }

      if (this.conversationToDelete.length > 0) {
        this.DialogMask()
        this.DeleteConversationDialog()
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

  /** 弹窗遮罩：点空白关闭当前弹窗。 */
  @Builder
  private DialogMask() {
    Column()
      .width('100%').height('100%')
      .backgroundColor('#99000000')
      .accessibilityLevel('no')
      .onClick(() => {
        this.errorDialogMessage = '';
        this.conversationToDelete = '';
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
      .accessibilityText(Strings.get('back'))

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
      .accessibilityText(Strings.get('ai_recent_chats'))

      Row() {
        AppGlyph({ name: 'add', glyphSize: 19, tint: this.themeColorTextSecondary })
      }
      .width(36).height(36).borderRadius(18)
      .justifyContent(FlexAlign.Center)
      .onClick(() => {
        this.draft = '';
        this.dispatch(aiChatIntentNewConversation());
      })
      .accessibilityText(Strings.get('ai_new_chat'))
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 8, bottom: 8 })
    .alignItems(VerticalAlign.Center)
  }

  /** 消息列表：`space: 12` 对齐上游 `spacedBy(12.dp)`。 */
  @Builder
  private MessageList() {
    List({ space: 12, scroller: this.listScroller }) {
      ForEach(this.uiState.messages, (message: AiChatMessageUi) => {
        ListItem() {
          this.MessageItem(message)
        }
      }, (message: AiChatMessageUi) => message.id)

      if (this.uiState.streamingMessage !== undefined) {
        ListItem() {
          this.MessageItem(this.uiState.streamingMessage)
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
        if (this.assistantLabel().length > 0) {
          Text(this.assistantLabel())
            .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
            .width('100%')
            .margin({ bottom: 8 })
        }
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
          this.TextContent(message.content, message.role === AI_ROLE_USER, message.id === CHAT_STREAMING_ID)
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
        message.id === CHAT_STREAMING_ID)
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

  /** 书卡列表，对齐上游 `BookResultsList` + `ChatBookResultItem`。 */
  @Builder
  private BookResults(books: AiChatBookResultUi[]) {
    if (books.length > 0) {
      Column() {
        Text(Strings.get('ai_book_results'))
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

  /** 分支切换行 + 重新生成，对齐上游 `AiGeneratedMessageContent` 底部工具行。 */
  @Builder
  private BranchBar(message: AiChatMessageUi) {
    if (message.role === AI_ROLE_ASSISTANT && message.id !== CHAT_STREAMING_ID && !this.uiState.isSending) {
      Row() {
        if (message.totalBranches > 1) {
          Row() {
            Image($r('app.media.reader_back')).width(14).height(14).fillColor(this.themeColorTextTertiary)
          }
          .width(28).height(28).borderRadius(14)
          .justifyContent(FlexAlign.Center)
          // 上游 `AiChatScreen.kt:350` 的 `onSwitchBranch` 只有方向参数、没有给描述；
          // 这里按动作语义取上一个/下一个。
          .accessibilityText(Strings.get('previous'))
          .onClick(() => this.switchBranch(message, false))

          Text(`${message.branchIndex + 1}/${message.totalBranches}`)
            .fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary)
            .margin({ left: 4, right: 4 })

          Row() {
            AppGlyph({ name: 'arrowForward', glyphSize: 14, tint: this.themeColorTextTertiary })
          }
          .width(28).height(28).borderRadius(14)
          .justifyContent(FlexAlign.Center)
          .accessibilityText(Strings.get('next'))
          .onClick(() => this.switchBranch(message, true))
        }
        Blank()
        Row() {
          AppGlyph({ name: 'profileRefresh', glyphSize: 16, tint: this.themeColorTextTertiary })
        }
        .width(32).height(32).borderRadius(16)
        .justifyContent(FlexAlign.Center)
        .onClick(() => this.dispatch(aiChatIntentRegenerateMessage(message.id)))
        .accessibilityText(Strings.get('ai_regenerate'))
      }
      .width('100%')
      .margin({ top: 4 })
      .alignItems(VerticalAlign.Center)
    }
  }

  /** 空态，对齐上游 `EmptyChatHint`（`ai_chat_empty` = 开始一段对话，只有文字没有图标）。 */
  @Builder
  private EmptyHint() {
    Column() {
      Text(Strings.get('ai_chat_empty'))
        .fontSize(BODY_LARGE).fontColor(this.themeColorTextTertiary)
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
        .accessibilityText(Strings.get('theme_list_back_to_bottom'))
      }

      if (this.uiState.pendingToolConfirmation !== undefined) {
        this.PendingToolCard(this.uiState.pendingToolConfirmation)
      }

      if (this.uiState.readingContext !== undefined) {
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
      Text(Strings.get('ai_tool_confirmation'))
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
          .onClick(() => this.dispatch(aiChatIntentRejectPendingTool()))
        Text('确认')
          .fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
          .padding({ left: 12, right: 12, top: 6, bottom: 6 })
          .margin({ left: 8 })
          .onClick(() => this.dispatch(aiChatIntentConfirmPendingTool()))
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
      .onClick(() => this.dispatch(aiChatIntentSetReadingContext(undefined)))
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
          tint: this.uiState.reasoningLevel === AI_REASONING_AUTO
            ? this.themeColorTextTertiary : this.themeColorAccent
        })
      }
      .width(36).height(36).borderRadius(18)
      .justifyContent(FlexAlign.Center)
      .enabled(!this.uiState.isSending)
      .onClick(() => {
        if (!this.uiState.isSending) {
          this.showReasoningSheet = true;
        }
      })
      .accessibilityText(Strings.get('ai_thinking_mode'))

      TextArea({ text: this.draft, placeholder: Strings.get('ai_chat_input_hint') })
        .fontSize(BODY_MEDIUM)
        .fontColor(this.themeColorTextPrimary)
        .placeholderColor(this.themeColorTextTertiary)
        .backgroundColor(Color.Transparent)
        .layoutWeight(1)
        .constraintSize({ minHeight: 36, maxHeight: 160 })
        .onChange((value: string) => {
          this.draft = value;
        })

      if (this.uiState.isSending) {
        Row() {
          AppGlyph({ name: 'stop', glyphSize: 20, tint: '#FFFFFF' })
        }
        .width(36).height(36).borderRadius(18)
        .justifyContent(FlexAlign.Center)
        .backgroundColor(this.themeColorAccent)
        .onClick(() => this.dispatch(aiChatIntentStopGenerating()))
        .accessibilityText(Strings.get('stop'))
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
        .backgroundColor(this.draft.trim().length > 0
          ? this.themeColorAccent : this.themeColorSurfaceTertiary)
        .onClick(() => this.send())
        .accessibilityText(Strings.get('menu_send'))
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
        .accessibilityLevel('no')
        .onClick(() => {
          this.historyVisible = false;
        })

      Column() {
        Row() {
          Text(Strings.get('ai_recent_chats'))
            .fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
            .layoutWeight(1)
          Row() {
            AppGlyph({ name: 'add', glyphSize: 19, tint: this.themeColorTextSecondary })
          }
          .width(36).height(36).borderRadius(18)
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            this.historyVisible = false;
            this.dispatch(aiChatIntentNewConversation());
          })
          .accessibilityText(Strings.get('ai_new_chat'))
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
                Text(item.title.trim().length > 0 ? item.title : CHAT_TITLE_FALLBACK)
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
                this.dispatch(aiChatIntentSelectConversation(item.id));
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
      Text(Strings.get('ai_thinking_mode'))
        .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
      Text(reasoningLabelOf(this.uiState.reasoningLevel))
        .fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
        .margin({ top: 8 })
      Slider({
        value: reasoningIndexOf(this.uiState.reasoningLevel),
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
          this.dispatch(aiChatIntentUpdateReasoningLevel(reasoningLevelAt(value)));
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
        title: Strings.get('error_details'),
        text: this.errorDialogMessage,
        confirmText: '确认',
        showDismiss: false,
        onConfirm: () => {
          this.errorDialogMessage = '';
        }
      })
    }
    .width('90%')
    .margin({ top: 160 })
  }

  /** 删除会话确认框，对齐上游 `RecentChatsDrawer` 的 `AppAlertDialog`（`:740-760`）。 */
  @Builder
  private DeleteConversationDialog() {
    Column() {
      AppAlertDialog({
        title: '删除',
        text: Strings.get('sure_del'),
        confirmText: '删除',
        dismissText: '取消',
        showDismiss: true,
        onConfirm: () => {
          const id = this.conversationToDelete;
          this.conversationToDelete = '';
          if (id.length > 0) {
            this.dispatch(aiChatIntentDeleteConversation(id));
          }
        },
        onDismiss: () => {
          this.conversationToDelete = '';
        }
      })
    }
    .width('90%')
    .margin({ top: 160 })
  }
}
