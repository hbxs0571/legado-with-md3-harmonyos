/**
 * 工具调用循环，逐条对齐上游
 * `app/src/main/java/io/legado/app/domain/usecase/AiToolAwareGenerationUseCase.kt`（115 行）。
 *
 * 这一层的职责是把「一次生成」变成「带工具的生成」：
 * ① 只把「不需要用户确认」的只读工具交给模型（写工具必须走人工确认，不能进自动循环）；
 * ② 每轮把流式 tool_call delta 攒成完整调用，本轮结束后逐个执行，
 *    结果作为 TOOL 消息回灌，再发起下一轮；
 * ③ 直到某一轮没有任何新工具调用才结束。
 *
 * 与上游的一处必然差异：上游 `generateStream` 是 Kotlin Flow，可以边发边收；
 * 本地是 async/await + 回调。为了保持「同一轮的 Content 先全部发完、再执行工具」的语义，
 * 这里也是「一轮一轮来」，每轮内部按事件顺序回调，行为等价。
 */

import { Context } from '@kit.AbilityKit';
import { AiToolRepository } from '../../data/repository/AiToolRepository';
import { AiGenerateRequest, AiMessage, AiStreamEvent, AiToolCallRef, AiToolContext,
  AiToolDefinitionRef, AI_ROLE_ASSISTANT, AI_ROLE_SYSTEM, AI_ROLE_TOOL, AI_STREAM_CONTENT,
  AI_STREAM_REASONING, AI_STREAM_TOOL_CALL_DELTA } from '../../model/AiGeneration';
import { AiToolCall, AiToolResult } from '../../model/AiAssistant';
import { AiTextGateway } from '../../ai/AiTextGateway';
import { ToolTraceBuilder } from '../../ai/ToolTraceBuilder';
import { appContainer } from '../../di/AppContainer';

/** 上游 `AiToolAwareGenerationUseCase.CACHE_PROMPT_VERSION`。 */
export const AI_TOOL_AWARE_CACHE_PROMPT_VERSION: string = 'tool-aware-generation-v1';

/** 上游 `MAX_TOOL_OUTPUT_CHARS`：工具输出回灌模型前的截断上限。 */
const MAX_TOOL_OUTPUT_CHARS: number = 8000;

/**
 * 上游 `truncateToolOutput()`：超长工具输出截断并注明原长度。
 * 之所以必须截：一次 `get_chapter_window` 就可能吐出上万字，直接回灌会撑爆上下文。
 */
export function aiTruncateToolOutput(content: string): string {
  if (content.length <= MAX_TOOL_OUTPUT_CHARS) {
    return content;
  }
  return `${content.substring(0, MAX_TOOL_OUTPUT_CHARS)}\n\n[...truncated from ${content.length} chars]`;
}

/** 上游 `TOOL_CONTEXT_MESSAGE`：告诉模型「有只读工具可用，且要静默使用」。 */
const TOOL_CONTEXT_MESSAGE: string =
  'Read-only local book tools are available. Use them when needed to inspect the current book, ' +
    'list chapters, search cached chapter text by character or plot keyword, read cached ' +
    'neighboring chapters for continuity, or look up saved character profiles, relationships, ' +
    'world-book entries, and outlines. Use tools silently; the final response must still follow ' +
    'the original task output format.';

/** 一轮生成里收集到的结果。 */
export interface AiToolAwareRoundResult {
  /** 本轮模型输出的正文（不含思考）。 */
  content: string;
  /** 本轮攒出的待执行工具调用。 */
  toolCalls: AiToolCall[];
}

/** 工具调用循环的对外回调集合。 */
export interface AiToolAwareHandlers {
  /** 正文增量。 */
  onContent: (text: string) => void;
  /** 思考增量。 */
  onReasoning: (text: string) => void;
  /** 工具调用增量（UI 用它在气泡里实时长出一条工具卡）。 */
  onToolCallDelta: (event: AiStreamEvent) => void;
  /** 一轮结束、工具即将执行前回调（UI 可在此把待执行调用标成运行中）。 */
  onRoundFinished?: (toolCalls: AiToolCall[]) => void;
}

/**
 * 上游 `AiToolContext.toMessage()`：把当前阅读上下文拼成一条 SYSTEM 消息。
 * 上下文全空时返回 undefined（不塞一条空消息进请求）。
 */
export function aiToolContextMessage(context: AiToolContext | undefined): string | undefined {
  if (context === undefined) {
    return undefined;
  }
  const lines: string[] = [];
  if (context.bookUrl !== undefined && context.bookUrl.length > 0) {
    lines.push(`bookUrl: ${context.bookUrl}`);
  }
  if (context.bookName !== undefined && context.bookName.length > 0) {
    lines.push(`bookName: ${context.bookName}`);
  }
  if (context.chapterIndex !== undefined) {
    lines.push(`chapterIndex: ${context.chapterIndex}`);
  }
  if (context.chapterTitle !== undefined && context.chapterTitle.length > 0) {
    lines.push(`chapterTitle: ${context.chapterTitle}`);
  }
  if (lines.length === 0) {
    return undefined;
  }
  return `Current local book context for read-only tools:\n${lines.join('\n')}\n` +
    'When calling book tools, prefer these exact identifiers unless the user explicitly asks for ' +
    'another book.';
}

/**
 * 上游 `withReadOnlyTools()`：只把不需要确认的工具交给模型，
 * 并在消息最前面插一条工具说明 + 一条阅读上下文。
 */
export function aiWithReadOnlyTools(request: AiGenerateRequest): AiGenerateRequest {
  const allTools = appContainer().aiTool.availableTools();
  const readOnlyTools: AiToolDefinitionRef[] = [];
  for (let index = 0; index < allTools.length; index++) {
    const tool = allTools[index];
    if (tool !== undefined && !appContainer().aiTool.requiresConfirmation(tool.name)) {
      readOnlyTools.push({ name: tool.name, description: tool.description, inputSchema: tool.inputSchema });
    }
  }
  if (readOnlyTools.length === 0) {
    return request;
  }
  const prefixed: AiMessage[] = [{
    role: AI_ROLE_SYSTEM,
    content: TOOL_CONTEXT_MESSAGE,
    toolCalls: []
  }];
  const contextMessage = aiToolContextMessage(request.toolContext);
  if (contextMessage !== undefined) {
    prefixed.push({ role: AI_ROLE_SYSTEM, content: contextMessage, toolCalls: [] });
  }
  for (let index = 0; index < request.messages.length; index++) {
    const message = request.messages[index];
    if (message !== undefined) {
      prefixed.push(message);
    }
  }
  return {
    model: request.model,
    messages: prefixed,
    params: request.params,
    tools: readOnlyTools,
    toolContext: request.toolContext,
    sessionId: request.sessionId
  };
}

/**
 * 工具调用循环本体。
 *
 * 上游是一个无限 `while (true)` 的 Flow；本地改成显式 `while`，
 * 每一轮：跑一次流式生成 → 攒工具调用 → 没有就结束 → 有就执行并回灌消息 → 下一轮。
 * 安全阀：最多 `maxRounds` 轮（上游没有上限，靠模型自己收敛；本地加一个防止死循环）。
 */
export class AiToolAwareGenerationUseCase {
  /**
   * 跑完整个工具调用循环，返回最终正文（不含思考）。
   *
   * `context` 只用于执行工具（工具要查库），生成本身不需要它。
   */
  static async generateStream(context: Context, gateway: AiTextGateway, request: AiGenerateRequest,
    handlers: AiToolAwareHandlers, maxRounds: number = 8): Promise<string> {
    let currentRequest = aiWithReadOnlyTools(request);
    let finalContent: string = '';
    for (let round = 0; round < maxRounds; round++) {
      const trace = new ToolTraceBuilder();
      trace.beginResponse();
      const roundContent: string[] = [];
      const emit = (event: AiStreamEvent): void => {
        if (event.kind === AI_STREAM_CONTENT) {
          const text = event.text ?? '';
          roundContent.push(text);
          handlers.onContent(text);
        } else if (event.kind === AI_STREAM_REASONING) {
          handlers.onReasoning(event.text ?? '');
        } else if (event.kind === AI_STREAM_TOOL_CALL_DELTA) {
          trace.append(event);
          handlers.onToolCallDelta(event);
        }
      };
      await gateway.generateStream(currentRequest, emit);
      const toolCalls = trace.pendingToolCalls();
      const joinedContent = roundContent.join('');
      // 上游 `generate()` 收集的是「所有轮次」的 Content（不是最后一轮），
      // 因为模型在调用工具前往往先写一段说明，那段也要算进最终文本。
      finalContent = finalContent + joinedContent;
      if (toolCalls.length === 0) {
        return finalContent;
      }
      if (handlers.onRoundFinished !== undefined) {
        handlers.onRoundFinished(toolCalls);
      }
      // 执行工具：逐个跑，结果截断后作为 TOOL 消息回灌。
      const toolResultMessages: AiMessage[] = [];
      for (let index = 0; index < toolCalls.length; index++) {
        const toolCall = toolCalls[index];
        if (toolCall === undefined) {
          continue;
        }
        const result = await appContainer().aiTool.execute(context, toolCall);
        const truncated = aiTruncateToolOutput(result.content);
        trace.appendResult(result.callId, truncated);
        toolResultMessages.push({
          role: AI_ROLE_TOOL,
          content: truncated,
          toolCalls: [],
          toolCallId: result.callId,
          name: result.name
        });
      }
      // 回灌：助手消息带上本轮的工具调用，后面紧跟工具结果消息。
      const assistantMessage: AiMessage = {
        role: AI_ROLE_ASSISTANT,
        content: joinedContent,
        toolCalls: AiToolAwareGenerationUseCase.toToolCallRefs(toolCalls)
      };
      const nextMessages: AiMessage[] = [];
      for (let index = 0; index < currentRequest.messages.length; index++) {
        const message = currentRequest.messages[index];
        if (message !== undefined) {
          nextMessages.push(message);
        }
      }
      nextMessages.push(assistantMessage);
      for (let index = 0; index < toolResultMessages.length; index++) {
        const message = toolResultMessages[index];
        if (message !== undefined) {
          nextMessages.push(message);
        }
      }
      currentRequest = {
        model: currentRequest.model,
        messages: nextMessages,
        params: currentRequest.params,
        tools: currentRequest.tools,
        toolContext: currentRequest.toolContext,
        sessionId: currentRequest.sessionId
      };
    }
    return finalContent;
  }

  /** 一次性生成（上游 `generate()`）：把流式结果拼成整串，空串报错。 */
  static async generate(context: Context, gateway: AiTextGateway, request: AiGenerateRequest,
    maxRounds: number = 8): Promise<string> {
    const text = await AiToolAwareGenerationUseCase.generateStream(context, gateway, request, {
      onContent: () => {},
      onReasoning: () => {},
      onToolCallDelta: () => {}
    }, maxRounds);
    const trimmed = text.trim();
    if (trimmed.length === 0) {
      throw new Error('AI returned empty text');
    }
    return trimmed;
  }

  /** `AiToolCall[]` → 请求形状的 `AiToolCallRef[]`。 */
  static toToolCallRefs(toolCalls: AiToolCall[]): AiToolCallRef[] {
    const result: AiToolCallRef[] = [];
    for (let index = 0; index < toolCalls.length; index++) {
      const call = toolCalls[index];
      if (call !== undefined) {
        result.push({ id: call.id, name: call.name, arguments: call.arguments });
      }
    }
    return result;
  }
}
