/**
 * AI 消息分段模型，逐条对齐上游
 * `app/src/main/java/io/legado/app/domain/model/AiMessageParts.kt`。
 *
 * 上游用 kotlinx.serialization 的多态序列化（`classDiscriminator = "type"`，
 * `ignoreUnknownKeys = true`、`explicitNulls = false`、`encodeDefaults = true`）。
 * 本地没有多态序列化，改成「`type` 判别字段 + 手工 encode/decode」，
 * 输出的 JSON 形状与上游逐字段一致，因此 Android 备份里的 partsJson 能直接读回来。
 */

/** 上游 `AiToolApprovalState` 五个取值。 */
export const AI_APPROVAL_AUTO: string = 'auto';
export const AI_APPROVAL_PENDING: string = 'pending';
export const AI_APPROVAL_APPROVED: string = 'approved';
export const AI_APPROVAL_DENIED: string = 'denied';
export const AI_APPROVAL_ANSWERED: string = 'answered';

/** 上游 `AiToolApprovalState.canResumeExecution()`。 */
export function aiApprovalCanResumeExecution(state: string): boolean {
  return state === AI_APPROVAL_APPROVED || state === AI_APPROVAL_DENIED ||
    state === AI_APPROVAL_ANSWERED;
}

/** 分段类型判别值（上游 `@SerialName`）。 */
export const AI_PART_TEXT: string = 'text';
export const AI_PART_REASONING: string = 'reasoning';
export const AI_PART_TOOL: string = 'tool';
export const AI_PART_BOOK_RESULT: string = 'book_result';

/** 上游 `AiMessagePart.Text`。 */
export interface AiPartText {
  type: string;
  text: string;
}

/** 上游 `AiMessagePart.Reasoning`。 */
export interface AiPartReasoning {
  type: string;
  text: string;
}

/**
 * 上游 `AiMessagePart.Tool`：一个工具调用的完整生命周期。
 * 模型请求工具时 `input` 有值、`output` 为空；执行后 `output` 有值，`approvalState` 反映结果。
 */
export interface AiPartTool {
  type: string;
  toolCallId: string;
  toolName: string;
  input: string;
  output: string;
  approvalState: string;
  rawType: string;
  metadata?: string;
}

/** 上游 `AiMessagePart.BookResult`。 */
export interface AiPartBookResult {
  type: string;
  bookUrl: string;
  name: string;
  author: string;
  origin?: string;
  coverPath?: string;
  latestChapterTitle?: string;
  currentChapterTitle?: string;
  intro?: string;
}

/** 分段联合体（用 `type` 判别）。 */
export type AiMessagePart = AiPartText | AiPartReasoning | AiPartTool | AiPartBookResult;

/** 构造 Text 分段。 */
export function aiPartText(text: string): AiPartText {
  return { type: AI_PART_TEXT, text: text };
}

/** 构造 Reasoning 分段。 */
export function aiPartReasoning(text: string): AiPartReasoning {
  return { type: AI_PART_REASONING, text: text };
}

/** 构造 Tool 分段（默认与上游一致：output 空、AUTO、rawType 为 tool_call）。 */
export function aiPartTool(toolCallId: string, toolName: string, input: string, output: string,
  approvalState: string, rawType: string, metadata?: string): AiPartTool {
  return {
    type: AI_PART_TOOL,
    toolCallId: toolCallId,
    toolName: toolName,
    input: input,
    output: output,
    approvalState: approvalState,
    rawType: rawType,
    metadata: metadata
  };
}

/** 构造 BookResult 分段。 */
export function aiPartBookResult(bookUrl: string, name: string, author: string,
  origin: string | undefined, coverPath: string | undefined, latestChapterTitle: string | undefined,
  currentChapterTitle: string | undefined, intro: string | undefined): AiPartBookResult {
  return {
    type: AI_PART_BOOK_RESULT,
    bookUrl: bookUrl,
    name: name,
    author: author,
    origin: origin,
    coverPath: coverPath,
    latestChapterTitle: latestChapterTitle,
    currentChapterTitle: currentChapterTitle,
    intro: intro
  };
}

/** 取全部 Text 分段拼成的正文（上游 `textContent()`：双换行连接后 trim）。 */
export function aiTextContent(parts: AiMessagePart[]): string {
  const texts: string[] = [];
  for (let index = 0; index < parts.length; index++) {
    const part = parts[index];
    if (part !== undefined && part.type === AI_PART_TEXT) {
      texts.push((part as AiPartText).text);
    }
  }
  return texts.join('\n\n').trim();
}

/** 取全部 Reasoning 分段拼成的思考内容（上游 `reasoningContent()`，空则 undefined）。 */
export function aiReasoningContent(parts: AiMessagePart[]): string | undefined {
  const texts: string[] = [];
  for (let index = 0; index < parts.length; index++) {
    const part = parts[index];
    if (part !== undefined && part.type === AI_PART_REASONING) {
      texts.push((part as AiPartReasoning).text);
    }
  }
  const joined = texts.join('\n\n').trim();
  return joined.length > 0 ? joined : undefined;
}

/** 取全部 Tool 分段（上游 `toolParts()`）。 */
export function aiToolParts(parts: AiMessagePart[]): AiPartTool[] {
  const result: AiPartTool[] = [];
  for (let index = 0; index < parts.length; index++) {
    const part = parts[index];
    if (part !== undefined && part.type === AI_PART_TOOL) {
      result.push(part as AiPartTool);
    }
  }
  return result;
}

/** 取全部 BookResult 分段。 */
export function aiBookResultParts(parts: AiMessagePart[]): AiPartBookResult[] {
  const result: AiPartBookResult[] = [];
  for (let index = 0; index < parts.length; index++) {
    const part = parts[index];
    if (part !== undefined && part.type === AI_PART_BOOK_RESULT) {
      result.push(part as AiPartBookResult);
    }
  }
  return result;
}

/** 待批准的工具调用（上游 `pendingToolCalls()`：output 空且状态为 PENDING）。 */
export function aiPendingApprovalToolCalls(parts: AiMessagePart[]): AiPartTool[] {
  const tools = aiToolParts(parts);
  const result: AiPartTool[] = [];
  for (let index = 0; index < tools.length; index++) {
    const tool = tools[index];
    if (tool !== undefined && tool.output.trim().length === 0 &&
      tool.approvalState === AI_APPROVAL_PENDING) {
      result.push(tool);
    }
  }
  return result;
}

/** 可执行（或可继续执行）的工具调用（上游 `executableToolCalls()`）。 */
export function aiExecutableToolCalls(parts: AiMessagePart[]): AiPartTool[] {
  const tools = aiToolParts(parts);
  const result: AiPartTool[] = [];
  for (let index = 0; index < tools.length; index++) {
    const tool = tools[index];
    if (tool !== undefined && tool.output.trim().length === 0 &&
      aiApprovalCanResumeExecution(tool.approvalState)) {
      result.push(tool);
    }
  }
  return result;
}

/** 从 `Record<string, Object>` 里安全取字符串（非字符串或缺失回默认值）。 */
function readString(raw: Record<string, Object>, key: string, fallback: string): string {
  const value = raw[key];
  return typeof value === 'string' ? value : fallback;
}

/** 从 `Record<string, Object>` 里安全取可选字符串。 */
function readOptionalString(raw: Record<string, Object>, key: string): string | undefined {
  const value = raw[key];
  return typeof value === 'string' ? value : undefined;
}

/** 单个分段的反序列化（上游 `migrateLegacy()` 之后的结果形状）。 */
function decodePart(raw: Record<string, Object>): AiMessagePart | undefined {
  const type = readString(raw, 'type', '');
  if (type === AI_PART_TEXT) {
    return aiPartText(readString(raw, 'text', ''));
  }
  if (type === AI_PART_REASONING) {
    return aiPartReasoning(readString(raw, 'text', ''));
  }
  if (type === AI_PART_TOOL) {
    return aiPartTool(readString(raw, 'toolCallId', ''), readString(raw, 'toolName', ''),
      readString(raw, 'input', ''), readString(raw, 'output', ''),
      readString(raw, 'approvalState', AI_APPROVAL_AUTO), readString(raw, 'rawType', 'tool_call'),
      readOptionalString(raw, 'metadata'));
  }
  // 上游已废弃的 tool_call / tool_result 两种旧分段，统一迁移成 Tool（`migrateLegacy()`）。
  if (type === 'tool_call') {
    return aiPartTool(readString(raw, 'id', ''), readString(raw, 'name', ''),
      readString(raw, 'arguments', ''), '', readString(raw, 'approvalState', AI_APPROVAL_AUTO),
      readString(raw, 'rawType', 'tool_call'), undefined);
  }
  if (type === 'tool_result') {
    return aiPartTool(readString(raw, 'callId', ''), readString(raw, 'name', ''), '',
      readString(raw, 'content', ''), AI_APPROVAL_AUTO, 'tool_call', undefined);
  }
  if (type === AI_PART_BOOK_RESULT) {
    const part: AiPartBookResult = {
      type: AI_PART_BOOK_RESULT,
      bookUrl: readString(raw, 'bookUrl', ''),
      name: readString(raw, 'name', ''),
      author: readString(raw, 'author', ''),
      origin: readOptionalString(raw, 'origin'),
      coverPath: readOptionalString(raw, 'coverPath'),
      latestChapterTitle: readOptionalString(raw, 'latestChapterTitle'),
      currentChapterTitle: readOptionalString(raw, 'currentChapterTitle'),
      intro: readOptionalString(raw, 'intro')
    };
    return part;
  }
  return undefined;
}

/** 分段列表 → partsJson（上游 `AiMessagePartJson.encode`）。 */
export function encodeAiMessageParts(parts: AiMessagePart[]): string {
  return JSON.stringify(parts);
}

/** partsJson → 分段列表（上游 `AiMessagePartJson.decode`：解析失败回空表）。 */
export function decodeAiMessageParts(partsJson: string): AiMessagePart[] {
  if (partsJson.trim().length === 0) {
    return [];
  }
  let parsed: Object | null = null;
  try {
    parsed = JSON.parse(partsJson) as Object;
  } catch (_) {
    return [];
  }
  if (!Array.isArray(parsed)) {
    return [];
  }
  const raw = parsed as Object[];
  const result: AiMessagePart[] = [];
  for (let index = 0; index < raw.length; index++) {
    const item = raw[index];
    if (item === undefined || item === null || typeof item !== 'object') {
      continue;
    }
    const part = decodePart(item as Record<string, Object>);
    if (part !== undefined) {
      result.push(part);
    }
  }
  return result;
}
