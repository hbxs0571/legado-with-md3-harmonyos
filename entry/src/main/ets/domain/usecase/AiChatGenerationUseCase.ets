/**
 * 对话生成用例，逐条对齐上游
 * `app/src/main/java/io/legado/app/domain/usecase/AiChatGenerationUseCase.kt`（430 行）。
 *
 * ViewModel 只负责收事件改 UI，请求怎么拼、历史怎么裁、系统提示怎么组装全在这里。
 * 与上游的一处差异：上游 `buildRequest` 走 `aiProfileGateway.getTaskPreset(...)`，
 * 本地是 `AiProfileRepository.getTaskPreset(context, taskType)`，多一个 context 参数。
 */

import { Context } from '@kit.AbilityKit';
import { AiProfileRepository, AiTaskPresetConfig } from '../../ai/AiProfileRepository';
import { AiToolRepository } from '../../data/repository/AiToolRepository';
import { AiRepository } from '../../data/repository/AiRepository';
import { AiChatMessage } from '../../model/AiAssistant';
import { AiGenerateRequest, AiGenerationParams, AiMessage, AiToolCallRef, AiToolContext, AiToolDefinitionRef,
  AI_REASONING_AUTO, AI_ROLE_ASSISTANT, AI_ROLE_SYSTEM, AI_ROLE_TOOL, AI_ROLE_USER,
  AI_TASK_CHAT, AI_TASK_TRANSLATE_CHAPTER } from '../../model/AiGeneration';
import { AiMessagePart, AiPartTool, aiPartText, aiPartReasoning, aiToolParts,
  aiTextContent, decodeAiMessageParts, AI_APPROVAL_AUTO } from '../../model/AiMessageParts';
import { AiToolCall } from '../../model/AiAssistant';
import { ToolTraceBuilder } from '../../ai/ToolTraceBuilder';
import { aiTruncateToolOutput } from './AiToolAwareGenerationUseCase';
import { aiTextGateway } from '../../ai/AiTextGateway';
import { appContainer } from '../../di/AppContainer';

/** 上游 `MAX_HISTORY_MESSAGES`：带进请求的历史消息条数上限。 */
export const AI_MAX_HISTORY_MESSAGES: number = 12;

/** 上游 `AiReadingContext`：打开 AI 对话时正在读的那本书。 */
export interface AiReadingContext {
  bookUrl: string;
  bookName: string;
  bookAuthor: string;
  chapterIndex?: number;
  chapterTitle: string;
}

/** 对话生成用例。 */
export class AiChatGenerationUseCase {
  /**
   * 上游 `buildRequest`：拼出一次对话请求。
   *
   * 模型优先级：CHAT 预设 → TRANSLATE_CHAPTER 预设 → 报错「请先配置默认 AI 模型」。
   * 推理档：用户选 AUTO 时用预设的档位（`resolveModelDefault`），否则用用户选的。
   */
  static async buildRequest(context: Context, userContent: string,
    history: AiChatMessage[], reasoningLevel: string, conversationId?: string,
    readingContext?: AiReadingContext): Promise<AiGenerateRequest> {
    let preset = await appContainer().aiProfile.getTaskPreset(context, AI_TASK_CHAT);
    if (preset === undefined) {
      preset = await appContainer().aiProfile.getTaskPreset(context, AI_TASK_TRANSLATE_CHAPTER);
    }
    if (preset === undefined) {
      throw new Error('Please configure a default AI model first');
    }
    const messages = await AiChatGenerationUseCase.buildRequestMessages(context, userContent,
      history, conversationId, readingContext);
    const params: AiGenerationParams = {
      temperature: preset.params.temperature,
      maxOutputTokens: preset.params.maxOutputTokens,
      topP: preset.params.topP,
      reasoningLevel: resolveModelDefault(reasoningLevel, preset.params.reasoningLevel)
    };
    const tools: AiToolCallRef[] = [];
    const allTools = appContainer().aiTool.availableTools();
    const toolDefs: AiToolDefinitionRef[] = [];
    for (let index = 0; index < allTools.length; index++) {
      const tool = allTools[index];
      if (tool !== undefined) {
        const def: AiToolDefinitionRef = {
          name: tool.name,
          description: tool.description,
          inputSchema: tool.inputSchema
        };
        toolDefs.push(def);
      }
    }
    const toolContext: AiToolContext | undefined = readingContext === undefined ? undefined : {
      bookUrl: readingContext.bookUrl,
      bookName: readingContext.bookName,
      chapterIndex: readingContext.chapterIndex,
      chapterTitle: readingContext.chapterTitle
    };
    return {
      model: preset.model,
      messages: messages,
      params: params,
      tools: toolDefs,
      toolContext: toolContext,
      sessionId: conversationId
    };
  }

  /** 上游 `buildRequestMessages`：系统提示 + 裁剪后的历史 + 本轮用户输入。 */
  private static async buildRequestMessages(context: Context, newContent: string,
    history: AiChatMessage[], conversationId: string | undefined,
    readingContext: AiReadingContext | undefined): Promise<AiMessage[]> {
    const system = await AiChatGenerationUseCase.buildSystemPrompt(context, conversationId,
      readingContext);
    const trimmed = AiChatGenerationUseCase.trimForRequest(history, AI_MAX_HISTORY_MESSAGES);
    const messages: AiMessage[] = [{ role: AI_ROLE_SYSTEM, content: system, toolCalls: [] }];
    for (let index = 0; index < trimmed.length; index++) {
      const message = trimmed[index];
      if (message === undefined) {
        continue;
      }
      if (message.role === AI_ROLE_USER) {
        // 上游 `AiMessage(AiMessageRole.USER, it.content)`：content 是解码后的正文，
        // 不是 partsJson —— 把分段 JSON 塞进请求会让模型读到一堆花括号。
        messages.push({ role: AI_ROLE_USER,
          content: aiTextContent(decodePartsOf(message)), toolCalls: [] });
      } else if (message.role === AI_ROLE_ASSISTANT) {
        const converted = AiChatGenerationUseCase.toRequestMessages(message);
        for (let cursor = 0; cursor < converted.length; cursor++) {
          const item = converted[cursor];
          if (item !== undefined) {
            messages.push(item);
          }
        }
      }
    }
    messages.push({ role: AI_ROLE_USER, content: newContent, toolCalls: [] });
    return messages;
  }

  /**
   * 上游 `trimForRequest`：带工具的裁剪。
   *
   * 关键约束——tool_call 与 tool_result 必须成对出现，不能只留结果不留调用：
   * 裁完之后找第一条「它自己带输出、且那些输出的 toolCallId 在同批里都能找到无输出的同 id 调用」
   * 的消息，从它开始截。找不到安全点就整批保留。
   */
  private static trimForRequest(history: AiChatMessage[], maxMessages: number): AiChatMessage[] {
    if (history.length <= maxMessages) {
      return history;
    }
    const trimmed: AiChatMessage[] = history.slice(history.length - maxMessages);
    let firstSafe = -1;
    for (let index = 0; index < trimmed.length; index++) {
      const message = trimmed[index];
      if (message === undefined) {
        continue;
      }
      const tools = aiToolParts(decodePartsOf(message));
      const withOutput: AiPartTool[] = [];
      for (let cursor = 0; cursor < tools.length; cursor++) {
        const tool = tools[cursor];
        if (tool !== undefined && tool.output.trim().length > 0) {
          withOutput.push(tool);
        }
      }
      if (withOutput.length === 0) {
        continue;
      }
      let allPaired = true;
      for (let cursor = 0; cursor < withOutput.length; cursor++) {
        const tool = withOutput[cursor];
        if (tool === undefined) {
          continue;
        }
        let paired = false;
        for (let other = 0; other < trimmed.length; other++) {
          const candidate = trimmed[other];
          if (candidate === undefined) {
            continue;
          }
          const candidateTools = aiToolParts(decodePartsOf(candidate));
          for (let k = 0; k < candidateTools.length; k++) {
            const item = candidateTools[k];
            if (item !== undefined && item.toolCallId === tool.toolCallId &&
              item.output.trim().length === 0) {
              paired = true;
              break;
            }
          }
          if (paired) {
            break;
          }
        }
        if (!paired) {
          allPaired = false;
          break;
        }
      }
      if (allPaired) {
        firstSafe = index;
        break;
      }
    }
    if (firstSafe > 0) {
      return trimmed.slice(firstSafe);
    }
    return trimmed;
  }

  /**
   * 上游 `AiChatMessageUi.toRequestMessages()`：一条助手消息拆成
   * 「带 tool_calls 的 assistant 消息」+「若干 tool 结果消息」。
   *
   * 只把「有输出」或「状态为 AUTO」的工具调用塞进 tool_calls——
   * 被用户拒绝（DENIED）的调用不能出现在请求里，否则模型会以为它执行过了。
   */
  private static toRequestMessages(message: AiChatMessage): AiMessage[] {
    const tools = aiToolParts(decodePartsOf(message));
    const toolCalls: AiToolCallRef[] = [];
    const toolResults: AiMessage[] = [];
    for (let index = 0; index < tools.length; index++) {
      const tool = tools[index];
      if (tool === undefined) {
        continue;
      }
      if (tool.output.trim().length > 0 || tool.approvalState === AI_APPROVAL_AUTO) {
        toolCalls.push({ id: tool.toolCallId, name: tool.toolName, arguments: tool.input });
      }
      if (tool.output.trim().length > 0) {
        toolResults.push({
          role: AI_ROLE_TOOL,
          content: tool.output,
          toolCalls: [],
          toolCallId: tool.toolCallId,
          name: tool.toolName
        });
      }
    }
    const result: AiMessage[] = [{
      role: AI_ROLE_ASSISTANT,
      // 上游 `content = content`（解码后的正文），不是 partsJson。
      content: aiTextContent(decodePartsOf(message)),
      toolCalls: toolCalls
    }];
    for (let index = 0; index < toolResults.length; index++) {
      const item = toolResults[index];
      if (item !== undefined) {
        result.push(item);
      }
    }
    return result;
  }

  /**
   * 上游 `buildSystemPrompt`：基础提示 + 当前阅读上下文 + 长期记忆三段。
   *
   * 记忆块只在传了 conversationId 且库里真有记忆时才追加——
   * 没有记忆时不要塞一个空标题进提示词。
   */
  static async buildSystemPrompt(context: Context, conversationId?: string,
    readingContext?: AiReadingContext): Promise<string> {
    const base: string = 'You are a helpful AI assistant inside a reading app.\n' +
      'Render answers in complete Markdown when structure helps.\n' +
      'Use local reading tools when the user asks about bookshelf books, current reading ' +
      'progress, chapters, bookmarks, reading statistics, existing AI notes, character ' +
      'profiles, relationships, world-book entries, or outlines.\n' +
      'For requests like summarizing, explaining, or continuing from the current chapter, use ' +
      'the local book and chapter tools before answering.\n' +
      'If a tool says content is missing or unavailable, state that limitation clearly and do ' +
      'not invent book content.\n' +
      'Save notes or summaries only when the user explicitly asks to save them.\n' +
      'Do not reveal hidden chain-of-thought. If reasoning is useful, provide a brief reasoning ' +
      'summary.';
    let contextBlock: string = '';
    if (readingContext !== undefined) {
      const ctx = readingContext;
      contextBlock = '\n\n## Current Reading Context\n' +
        'The user opened AI chat while reading:\n' +
        `- Book: ${ctx.bookName.length > 0 ? ctx.bookName : 'Unknown'}`;
      if (ctx.bookAuthor.length > 0) {
        contextBlock += ` (Author: ${ctx.bookAuthor})`;
      }
      contextBlock += `\n- bookUrl: ${ctx.bookUrl}`;
      if (ctx.chapterIndex !== undefined || ctx.chapterTitle.length > 0) {
        contextBlock += '\n- Current Chapter: ';
        if (ctx.chapterTitle.length > 0) {
          contextBlock += ctx.chapterTitle;
        }
        if (ctx.chapterIndex !== undefined) {
          contextBlock += ` (0-based chapterIndex: ${ctx.chapterIndex})`;
        }
      }
      contextBlock += '\nWhen the user refers to the current book or chapter without naming ' +
        'another book, use this exact bookUrl and chapterIndex with local reading tools.';
    }
    const promptWithContext = base + contextBlock;
    if (conversationId === undefined || conversationId.length === 0) {
      return promptWithContext;
    }
    const globalMemories = await appContainer().ai.loadGlobalMemory(context);
    const scopedMemories = await appContainer().ai.loadMemory(context, conversationId);
    const lines: string[] = [];
    for (let index = 0; index < globalMemories.length; index++) {
      const memory = globalMemories[index];
      if (memory !== undefined) {
        lines.push(`- ${memory.key}: ${memory.value}`);
      }
    }
    for (let index = 0; index < scopedMemories.length; index++) {
      const memory = scopedMemories[index];
      if (memory !== undefined) {
        lines.push(`- ${memory.key}: ${memory.value}`);
      }
    }
    if (lines.length === 0) {
      return promptWithContext;
    }
    return `${promptWithContext}\n\n## User Memory\n` +
      'The following facts about the user have been remembered from prior conversations:\n' +
      lines.join('\n');
  }

  /**
   * 上游 `executeToolCalls`：执行一批工具调用并把结果回灌进请求。
   * 返回「可以继续下一轮」的新请求。
   */
  static async executeToolCalls(context: Context, request: AiGenerateRequest,
    assistantContent: string, trace: ToolTraceBuilder, toolCalls: AiToolCall[],
    onToolTraceUpdate: () => void): Promise<AiGenerateRequest> {
    const toolResultMessages: AiMessage[] = [];
    for (let index = 0; index < toolCalls.length; index++) {
      const toolCall = toolCalls[index];
      if (toolCall === undefined) {
        continue;
      }
      const result = await appContainer().aiTool.execute(context, toolCall);
      const truncated = aiTruncateToolOutput(result.content);
      trace.appendResult(result.callId, truncated);
      onToolTraceUpdate();
      toolResultMessages.push({
        role: AI_ROLE_TOOL,
        content: truncated,
        toolCalls: [],
        toolCallId: result.callId,
        name: result.name
      });
    }
    const messages: AiMessage[] = [];
    for (let index = 0; index < request.messages.length; index++) {
      const message = request.messages[index];
      if (message !== undefined) {
        messages.push(message);
      }
    }
    const toolCallRefs: AiToolCallRef[] = [];
    for (let index = 0; index < toolCalls.length; index++) {
      const call = toolCalls[index];
      if (call !== undefined) {
        toolCallRefs.push({ id: call.id, name: call.name, arguments: call.arguments });
      }
    }
    messages.push({ role: AI_ROLE_ASSISTANT, content: assistantContent, toolCalls: toolCallRefs });
    for (let index = 0; index < toolResultMessages.length; index++) {
      const message = toolResultMessages[index];
      if (message !== undefined) {
        messages.push(message);
      }
    }
    return {
      model: request.model,
      messages: messages,
      params: request.params,
      tools: request.tools,
      toolContext: request.toolContext,
      sessionId: request.sessionId
    };
  }

  /** 上游 `requiresConfirmation(toolName)`。 */
  static requiresConfirmation(toolName: string): boolean {
    return appContainer().aiTool.requiresConfirmation(toolName);
  }

  /**
   * 上游 `buildAssistantParts`：把一轮生成的思考/正文/工具整理成消息分段。
   * 顺序固定：思考 → 正文 → 工具卡 → 书卡（UI 按这个顺序渲染）。
   */
  static buildAssistantParts(text: string, reasoning: string,
    trace: ToolTraceBuilder): AiMessagePart[] {
    const parts: AiMessagePart[] = [];
    if (reasoning.trim().length > 0) {
      parts.push(aiPartReasoning(reasoning));
    }
    if (text.trim().length > 0) {
      parts.push(aiPartText(text));
    }
    const toolParts = trace.toParts();
    for (let index = 0; index < toolParts.length; index++) {
      const part = toolParts[index];
      if (part !== undefined) {
        parts.push(part);
      }
    }
    const bookParts = trace.bookResults();
    for (let index = 0; index < bookParts.length; index++) {
      const part = bookParts[index];
      if (part !== undefined) {
        parts.push(part);
      }
    }
    return parts;
  }

  /**
   * 上游 `generateTitle`：让模型给会话起个短标题。
   * 失败时退回「用户输入前 20 字」，不要让标题生成失败挡住整个对话。
   */
  static async generateTitle(context: Context, userContent: string, assistantContent: string,
    reasoningLevel: string, conversationId?: string): Promise<string> {
    const preset: AiTaskPresetConfig | undefined =
      await appContainer().aiProfile.getTaskPreset(context, AI_TASK_CHAT);
    if (preset === undefined) {
      throw new Error('No AI model configured');
    }
    const prompt = '请根据以下对话内容，生成一个简短的中文标题（不超过20个字）。\n' +
      '只输出标题，不要任何解释或前缀。\n\n' +
      `用户：${userContent.substring(0, 500)}\n` +
      `助手：${assistantContent.substring(0, 500)}`;
    const params: AiGenerationParams = {
      temperature: preset.params.temperature,
      maxOutputTokens: preset.params.maxOutputTokens,
      topP: preset.params.topP,
      reasoningLevel: resolveModelDefault(reasoningLevel, preset.params.reasoningLevel)
    };
    const request: AiGenerateRequest = {
      model: preset.model,
      messages: [{ role: AI_ROLE_USER, content: prompt, toolCalls: [] }],
      params: params,
      tools: [],
      sessionId: conversationId
    };
    try {
      const gateway = aiTextGateway();
      const result = await gateway.generate(request);
      const title = result.text.trim();
      if (title.length > 0) {
        return title.substring(0, 30);
      }
      return userContent.substring(0, 20);
    } catch (_) {
      return userContent.substring(0, 20);
    }
  }
}

/** 上游 `resolveModelDefault`：AUTO 时用预设档位，否则用用户选的。 */
function resolveModelDefault(level: string, presetLevel: string): string {
  return level === AI_REASONING_AUTO ? presetLevel : level;
}

/** 取消息的分段（解析失败回空表）。 */
function decodePartsOf(message: AiChatMessage): AiMessagePart[] {
  return decodeAiMessageParts(message.partsJson);
}
