/**
 * AI 对话页的视图模型与分组工具，逐条对齐上游
 * `app/src/main/java/io/legado/app/ui/ai/chat/AiChatContract.kt`（91 行）与
 * `app/src/main/java/io/legado/app/ui/ai/chat/AiChatMessageParts.kt`（57 行）。
 *
 * 本地没有 Kotlin 的 sealed interface + 判别联合，因此：
 * - `AiThinkingStep` 用一个 `kind` 字段区分 reasoning / tool；
 * - `AiMessagePartBlock` 用一个 `kind` 字段区分 thinking / content。
 * 这与上游 `when (part)` 的分派语义一一对应，只是换成了字符串判别。
 */

import { AiChatConversation, AiChatMessage } from './AiAssistant';
import { AiMessagePart, AiPartReasoning, AiPartTool, AI_PART_BOOK_RESULT, AI_PART_REASONING,
  AI_PART_TEXT, AI_PART_TOOL, aiBookResultParts, aiReasoningContent, aiTextContent, aiToolParts,
  decodeAiMessageParts } from './AiMessageParts';

/** 上游 `AiReadingContext`（阅读上下文）。 */
export interface AiReadingContext {
  bookUrl: string;
  bookName: string;
  bookAuthor: string;
  chapterIndex?: number;
  chapterTitle: string;
}

/** 上游 `AiChatBookResultUi`。 */
export interface AiChatBookResultUi {
  bookUrl: string;
  name: string;
  author: string;
  origin?: string;
  coverPath?: string;
  latestChapterTitle?: string;
  currentChapterTitle?: string;
  intro?: string;
}

/** 上游 `AiChatConversationUi`。 */
export interface AiChatConversationUi {
  id: string;
  title: string;
  updatedAt: number;
  isSelected: boolean;
  providerName: string;
  modelName: string;
}

/** 上游 `AiChatMessageUi`。 */
export interface AiChatMessageUi {
  id: string;
  role: string;
  parts: AiMessagePart[];
  content: string;
  reasoning?: string;
  toolTrace?: string;
  createdAt: number;
  thinkingDuration: number;
  bookResults: AiChatBookResultUi[];
  branchIndex: number;
  totalBranches: number;
  parentMessageId?: string;
}

/** 上游 `AiToolConfirmationUi`。 */
export interface AiToolConfirmationUi {
  title: string;
  description: string;
}

/**
 * 上游 `PendingToolRun`：需要用户确认才能继续执行时的完整现场。
 * 本地把它放进页面状态，确认/拒绝后从这里续跑。
 */
export interface AiPendingToolRun {
  conversationId: string;
  assistantTextStart: number;
  round: number;
  parentMessageId?: string;
  fullText: string;
  fullReasoning: string;
  toolCallNames: string;
  toolCallIds: string;
  toolCallArgs: string;
  toolTraceText: string;
}

/** 上游 `AiThinkingStep.ReasoningStep` / `ToolStep` 的合并形态。 */
export interface AiThinkingStep {
  /** 'reasoning' 或 'tool'。 */
  kind: string;
  /** reasoning 段的文本。 */
  text: string;
  /** tool 段对应的分段（kind 为 'tool' 时有效）。 */
  tool?: AiPartTool;
}

/** 上游 `AiMessagePartBlock.ThinkingBlock` / `ContentBlock` 的合并形态。 */
export interface AiMessagePartBlock {
  /** 'thinking' 或 'content'。 */
  kind: string;
  /** thinking 块里的步骤（kind 为 'thinking' 时有效）。 */
  steps: AiThinkingStep[];
  /** thinking 块的思考秒数。 */
  durationSeconds: number;
  /** content 块对应的分段（kind 为 'content' 时有效）。 */
  part?: AiMessagePart;
  /** content 块在原分段数组里的下标。 */
  index: number;
}

/** 构造 reasoning 步骤。 */
export function aiReasoningStep(text: string): AiThinkingStep {
  return { kind: 'reasoning', text: text };
}

/** 构造 tool 步骤。 */
export function aiToolStep(tool: AiPartTool): AiThinkingStep {
  return { kind: 'tool', text: '', tool: tool };
}

/**
 * 上游 `List<AiMessagePart>.groupMessageParts(thinkingDurationSeconds)`：
 * 连续的 Reasoning / Tool 合并成一个 ThinkingBlock，遇到其它分段先 flush 再作为 ContentBlock。
 */
export function aiGroupMessageParts(parts: AiMessagePart[], thinkingDurationSeconds: number): AiMessagePartBlock[] {
  const result: AiMessagePartBlock[] = [];
  let steps: AiThinkingStep[] = [];
  const flush = (): void => {
    if (steps.length > 0) {
      result.push({ kind: 'thinking', steps: steps, durationSeconds: thinkingDurationSeconds, index: -1 });
      steps = [];
    }
  };
  for (let index = 0; index < parts.length; index++) {
    const part = parts[index];
    if (part === undefined) {
      continue;
    }
    if (part.type === AI_PART_REASONING) {
      steps.push(aiReasoningStep((part as AiPartReasoning).text));
      continue;
    }
    if (part.type === AI_PART_TOOL) {
      steps.push(aiToolStep(part as AiPartTool));
      continue;
    }
    flush();
    result.push({ kind: 'content', steps: [], durationSeconds: 0, part: part, index: index });
  }
  flush();
  return result;
}

/** 从分组结果里取出全部 thinking 块的步骤（上游 `reasoningSteps` / `toolSteps` 的来源）。 */
export function aiThinkingSteps(blocks: AiMessagePartBlock[]): AiThinkingStep[] {
  const steps: AiThinkingStep[] = [];
  for (let index = 0; index < blocks.length; index++) {
    const block = blocks[index];
    if (block === undefined || block.kind !== 'thinking') {
      continue;
    }
    for (let stepIndex = 0; stepIndex < block.steps.length; stepIndex++) {
      const step = block.steps[stepIndex];
      if (step !== undefined) {
        steps.push(step);
      }
    }
  }
  return steps;
}

/** 从步骤里过滤出 reasoning 步骤。 */
export function aiReasoningSteps(steps: AiThinkingStep[]): AiThinkingStep[] {
  const result: AiThinkingStep[] = [];
  for (let index = 0; index < steps.length; index++) {
    const step = steps[index];
    if (step !== undefined && step.kind === 'reasoning') {
      result.push(step);
    }
  }
  return result;
}

/** 从步骤里过滤出 tool 步骤。 */
export function aiToolSteps(steps: AiThinkingStep[]): AiThinkingStep[] {
  const result: AiThinkingStep[] = [];
  for (let index = 0; index < steps.length; index++) {
    const step = steps[index];
    if (step !== undefined && step.kind === 'tool') {
      result.push(step);
    }
  }
  return result;
}

/** 从分组结果里取出全部 content 块。 */
export function aiContentBlocks(blocks: AiMessagePartBlock[]): AiMessagePartBlock[] {
  const result: AiMessagePartBlock[] = [];
  for (let index = 0; index < blocks.length; index++) {
    const block = blocks[index];
    if (block !== undefined && block.kind === 'content') {
      result.push(block);
    }
  }
  return result;
}

/**
 * 上游 `List<AiMessagePart>.toolTraceText()`：工具区的纯文本摘要，
 * 存进 `AiChatMessageUi.toolTrace` 供兜底展示。
 */
export function aiToolTraceText(parts: AiMessagePart[]): string | undefined {
  const tools = aiToolParts(parts);
  if (tools.length === 0) {
    return undefined;
  }
  const blocks: string[] = [];
  for (let index = 0; index < tools.length; index++) {
    const tool = tools[index];
    if (tool === undefined) {
      continue;
    }
    let block = `Tool: ${tool.toolName}\nID: ${tool.toolCallId}`;
    if (tool.input.length > 0) {
      block = `${block}\n${tool.input}`;
    }
    if (tool.approvalState.length > 0) {
      block = `${block}\nApproval: ${tool.approvalState}`;
    }
    if (tool.output.length > 0) {
      block = `${block}\nResult: ${tool.output.substring(0, 2000)}`;
    }
    blocks.push(block);
  }
  const joined = blocks.join('\n\n').trim();
  return joined.length > 0 ? joined : undefined;
}

/**
 * 上游 `List<AiMessagePart>.bookResults()`：优先取显式 BookResult 分段，
 * 没有则从工具输出 JSON 里挖 `books` 数组与 `book` 对象。
 */
export function aiMessageBookResults(parts: AiMessagePart[]): AiChatBookResultUi[] {
  const explicit = aiBookResultParts(parts);
  const result: AiChatBookResultUi[] = [];
  const seen: Set<string> = new Set<string>();
  if (explicit.length > 0) {
    for (let index = 0; index < explicit.length; index++) {
      const part = explicit[index];
      if (part === undefined || seen.has(part.bookUrl)) {
        continue;
      }
      seen.add(part.bookUrl);
      result.push({
        bookUrl: part.bookUrl,
        name: part.name,
        author: part.author,
        origin: part.origin,
        coverPath: part.coverPath,
        latestChapterTitle: part.latestChapterTitle,
        currentChapterTitle: part.currentChapterTitle,
        intro: part.intro
      });
    }
    return result;
  }
  const tools = aiToolParts(parts);
  for (let index = 0; index < tools.length; index++) {
    const tool = tools[index];
    if (tool === undefined || tool.output.length === 0) {
      continue;
    }
    collectBooksFromJson(tool.output, result, seen);
  }
  return result;
}

/** 从一段工具输出 JSON 里收集书卡。 */
function collectBooksFromJson(raw: string, result: AiChatBookResultUi[], seen: Set<string>): void {
  let parsed: Record<string, Object>;
  try {
    parsed = JSON.parse(raw) as Record<string, Object>;
  } catch (_) {
    return;
  }
  if (parsed === null || typeof parsed !== 'object') {
    return;
  }
  const booksValue = parsed['books'];
  if (Array.isArray(booksValue)) {
    const books = booksValue as Object[];
    for (let index = 0; index < books.length; index++) {
      pushBookUi(books[index], result, seen);
    }
  }
  const single = parsed['book'];
  if (single !== undefined && single !== null && !Array.isArray(single)) {
    pushBookUi(single, result, seen);
  }
}

/** 把一个 JSON 对象转成书卡（`bookUrl` 必填，重复的按先到先得跳过）。 */
function pushBookUi(value: Object, result: AiChatBookResultUi[], seen: Set<string>): void {
  if (value === null || typeof value !== 'object') {
    return;
  }
  const raw = value as Record<string, Object>;
  const bookUrl = readString(raw, 'bookUrl');
  if (bookUrl === undefined || bookUrl.length === 0 || seen.has(bookUrl)) {
    return;
  }
  seen.add(bookUrl);
  const origin = readString(raw, 'origin');
  const originName = readString(raw, 'originName');
  const coverPath = readString(raw, 'coverPath');
  const coverUrl = readString(raw, 'coverUrl');
  result.push({
    bookUrl: bookUrl,
    name: readString(raw, 'name') ?? '',
    author: readString(raw, 'author') ?? '',
    origin: origin !== undefined ? origin : originName,
    coverPath: coverPath !== undefined ? coverPath : coverUrl,
    latestChapterTitle: readString(raw, 'latestChapterTitle'),
    currentChapterTitle: readString(raw, 'currentChapterTitle'),
    intro: readString(raw, 'intro')
  });
}

/** 从 JSON 对象里读字符串字段。 */
function readString(raw: Record<string, Object>, key: string): string | undefined {
  const value = raw[key];
  if (typeof value === 'string') {
    return value as string;
  }
  return undefined;
}

/**
 * 上游 `AiChatMessageUi.withDisplayParts()`：把 tool / bookResult 分段重排成
 * `[Reasoning?, Text?, ...toolParts]`，供流式过程中逐帧展示。
 */
export function aiWithDisplayParts(parts: AiMessagePart[]): AiMessagePart[] {
  const result: AiMessagePart[] = [];
  for (let index = 0; index < parts.length; index++) {
    const part = parts[index];
    if (part !== undefined && part.type === AI_PART_REASONING) {
      result.push(part);
      break;
    }
  }
  for (let index = 0; index < parts.length; index++) {
    const part = parts[index];
    if (part !== undefined && part.type === AI_PART_TEXT) {
      result.push(part);
      break;
    }
  }
  for (let index = 0; index < parts.length; index++) {
    const part = parts[index];
    if (part !== undefined && (part.type === AI_PART_TOOL || part.type === AI_PART_BOOK_RESULT)) {
      result.push(part);
    }
  }
  return result;
}

/** 从存储的会话行构造视图行（providerName / modelName 由调用方补）。 */
export function aiConversationUi(conversation: AiChatConversation, isSelected: boolean,
  providerName: string, modelName: string): AiChatConversationUi {
  return {
    id: conversation.id,
    title: conversation.title,
    updatedAt: conversation.updatedAt,
    isSelected: isSelected,
    providerName: providerName,
    modelName: modelName
  };
}

/** 从存储的消息行构造视图行（上游 `observeCurrentMessages` 的组装口径）。 */
export function aiMessageUi(message: AiChatMessage): AiChatMessageUi {
  const parts = decodeAiMessageParts(message.partsJson);
  const reasoning = aiReasoningContent(parts);
  return {
    id: message.id,
    role: message.role,
    parts: parts,
    content: aiTextContent(parts),
    reasoning: reasoning,
    toolTrace: aiToolTraceText(parts),
    createdAt: message.createdAt,
    thinkingDuration: message.thinkingDuration,
    bookResults: aiMessageBookResults(parts),
    branchIndex: message.branchIndex,
    totalBranches: 1,
    parentMessageId: message.parentMessageId
  };
}

/** 上游 `formatRelativeTime(timestamp)`：刚刚 / N分钟前 / N小时前 / N天前 / N周前 / MM/dd。 */
export function aiFormatRelativeTime(timestamp: number): string {
  const now = Date.now();
  const diff = now - timestamp;
  if (diff < 0) {
    return '刚刚';
  }
  const minutes = Math.floor(diff / 60000);
  if (minutes < 1) {
    return '刚刚';
  }
  if (minutes < 60) {
    return `${minutes}分钟前`;
  }
  const hours = Math.floor(minutes / 60);
  if (hours < 24) {
    return `${hours}小时前`;
  }
  const days = Math.floor(hours / 24);
  if (days < 7) {
    return `${days}天前`;
  }
  if (days < 30) {
    return `${Math.floor(days / 7)}周前`;
  }
  const date = new Date(timestamp);
  const month = date.getMonth() + 1;
  const day = date.getDate();
  return `${month < 10 ? '0' : ''}${month}/${day < 10 ? '0' : ''}${day}`;
}
