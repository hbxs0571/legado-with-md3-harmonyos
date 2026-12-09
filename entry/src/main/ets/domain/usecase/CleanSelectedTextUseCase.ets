/**
 * 选中文字净化用例，逐条对齐上游 `domain/usecase/CleanSelectedTextUseCase.kt`（346 行）。
 *
 * 上游是 `start()`（提交给 AiTaskManager，靠 observeTaskById 推送进度）+ `execute()`（一次性）
 * + `executeStream()`（Flow 流式）三入口。本地没有 AiTaskManager（relationalStore 无变更订阅），
 * 改成单一 `executeStream(...)`：流式回调交给调用方，末尾一次性返回
 * `{ replacement, rawText, reasoning }`，UI 自己在 await 前后维护 isLoading 等状态。
 *
 * 三处关键值逐字照抄上游，不能改：
 * - `MAX_SELECTED_TEXT_CHARS = 6000`、`MAX_CONTEXT_CHARS = 1000`、`MAX_OUTPUT_TOKENS = 1200`；
 * - 提示词固定用 `AI_PROMPT_DEFAULT_CLEAN_SELECTION`（上游 `executeStream` 就是硬编码这个，
 *   只有 `execute` 才读预设的 promptTemplate）；
 * - `parseCleanReplacement` 的四步：去 ``` 围栏 → 取第一个 { 与最后一个 } → require 区间合法
 *   → `replacement` 必须是 JSON 字符串原始值。
 */

import { Context } from '@kit.AbilityKit';
import {
  AI_ROLE_SYSTEM,
  AI_ROLE_USER,
  AI_PROMPT_DEFAULT_CLEAN_SELECTION,
  AI_REASONING_AUTO,
  AI_TASK_CLEAN_SELECTION,
  AI_TASK_CHAT,
  AI_TASK_SUMMARIZE_CHAPTER,
  AI_TASK_TRANSLATE_CHAPTER,
  AiGenerateRequest,
  AiMessage,
  AiToolContext,
  aiReasoningFromStorage
} from '../../model/AiGeneration';
import { AiArtifact, AI_ARTIFACT_STATUS_SUCCESS } from '../../model/AiAssistant';
import { AiProfileRepository, AiTaskPresetConfig } from '../../ai/AiProfileRepository';
import { AiRepository } from '../../data/repository/AiRepository';
import { AiTextGateway, aiTextGateway } from '../../ai/AiTextGateway';
import { AiToolAwareGenerationUseCase, AI_TOOL_AWARE_CACHE_PROMPT_VERSION } from './AiToolAwareGenerationUseCase';
import { md5Hex32 } from '../../data/security/BackupCrypto';
import { appContainer } from '../../di/AppContainer';

/** 上游 `CleanSelectedTextUseCase.companion` 三个常量。 */
const MAX_SELECTED_TEXT_CHARS: number = 6000;
const MAX_CONTEXT_CHARS: number = 1000;
const MAX_OUTPUT_TOKENS: number = 1200;

/** 上游 `StreamEvent.Content` / `StreamEvent.Reasoning` 的回调形状。 */
export interface AiCleanStreamHandlers {
  onContent: (text: string) => void;
  onReasoning: (text: string) => void;
}

/** 上游 `StreamEvent.Done(replacement, rawText, reasoning)`。 */
export interface AiCleanResult {
  replacement: string;
  rawText: string;
  reasoning: string;
}

/**
 * 上游 `parseCleanReplacement(rawResponse)`（`CleanSelectedTextUseCase.kt:310-346`）。
 * 模型被要求返回 `{"replacement": "..."}`，但常常套一层 ``` 围栏或前后带解释文字，
 * 所以这里做四步容错；任何一步不满足都抛 `AI returned an invalid replacement`。
 */
export function parseCleanReplacement(rawResponse: string): string {
  const trimmed = rawResponse.trim();
  let withoutFence = trimmed;
  if (trimmed.startsWith('```')) {
    // 上游：先按第一个换行切开（去掉 ```json 那行），再截到最后一个 ``` 之前。
    const afterFirstLine = trimmed.indexOf('\n') >= 0
      ? trimmed.substring(trimmed.indexOf('\n') + 1)
      : trimmed.replace(/^```/, '');
    const lastFence = afterFirstLine.lastIndexOf('```');
    withoutFence = (lastFence >= 0 ? afterFirstLine.substring(0, lastFence) : afterFirstLine).trim();
  }
  const objectStart = withoutFence.indexOf('{');
  const objectEnd = withoutFence.lastIndexOf('}');
  if (objectStart < 0 || objectEnd <= objectStart) {
    throw new Error('AI returned an invalid replacement');
  }
  const rawJson = withoutFence.substring(objectStart, objectEnd + 1);
  let parsed: Record<string, Object>;
  try {
    parsed = JSON.parse(rawJson) as Record<string, Object>;
  } catch (error) {
    throw new Error('AI returned an invalid replacement');
  }
  const replacement = parsed['replacement'];
  if (typeof replacement !== 'string') {
    throw new Error('AI returned an invalid replacement');
  }
  return replacement;
}

export class CleanSelectedTextUseCase {
  /**
   * 上游 `resolvePreset()`：CLEAN_SELECTION → SUMMARIZE_CHAPTER → CHAT → TRANSLATE_CHAPTER 四级回退。
   * 四级都没有才报 `No AI model configured`。
   */
  private static async resolvePreset(context: Context): Promise<AiTaskPresetConfig> {
    const chain: string[] = [AI_TASK_CLEAN_SELECTION, AI_TASK_SUMMARIZE_CHAPTER, AI_TASK_CHAT, AI_TASK_TRANSLATE_CHAPTER];
    for (let index = 0; index < chain.length; index++) {
      const preset = await appContainer().aiProfile.getTaskPreset(context, chain[index]);
      if (preset !== undefined) {
        return preset;
      }
    }
    throw new Error('No AI model configured');
  }

  /** 上游 `buildUserContent(...)`：四个字段拼成一个 JSON 对象，键名与顺序逐字照抄。 */
  private static buildUserContent(chapterTitle: string, selectedText: string,
    contextBefore: string, contextAfter: string): string {
    const payload: Record<string, Object> = {};
    payload['chapter_title'] = chapterTitle;
    payload['context_before'] = contextBefore;
    payload['selected_text'] = selectedText;
    payload['context_after'] = contextAfter;
    return JSON.stringify(payload);
  }

  /** 上游 `buildArtifactId` 的 CLEAN_SELECTION 形态。 */
  private static buildArtifactId(bookUrl: string, chapterIndex: number, contentHash: string,
    modelProfileId: string): string {
    return `${bookUrl}_${chapterIndex}_${AI_TASK_CLEAN_SELECTION}_${contentHash}_${modelProfileId}`;
  }

  /**
   * 上游 `executeStream(...)` 的本地版。
   *
   * 与上游一致的三件事：① 命中缓存直接回调一次 Content + 返回 Done；② `maxOutputTokens`
   * 夹到 1200 以内（`preset.params.maxOutputTokens?.coerceAtMost(1200) ?: 1200`）；
   * ③ 成功后把 replacement 写进 artifact 缓存。
   */
  static async executeStream(context: Context, bookUrl: string, chapterIndex: number, chapterTitle: string,
    selectedText: string, contextBefore: string, contextAfter: string,
    reasoningLevel: string, handlers: AiCleanStreamHandlers,
    gateway: AiTextGateway = aiTextGateway()): Promise<AiCleanResult> {
    if (selectedText.trim().length === 0) {
      throw new Error('Selected text is empty');
    }
    if (selectedText.length > MAX_SELECTED_TEXT_CHARS) {
      throw new Error('Selected text is too long');
    }
    const preset = await CleanSelectedTextUseCase.resolvePreset(context);
    const prompt = AI_PROMPT_DEFAULT_CLEAN_SELECTION;
    // 上游 contextBefore 取末尾 1000 字、contextAfter 取开头 1000 字。
    const trimmedBefore = contextBefore.length > MAX_CONTEXT_CHARS
      ? contextBefore.substring(contextBefore.length - MAX_CONTEXT_CHARS) : contextBefore;
    const trimmedAfter = contextAfter.length > MAX_CONTEXT_CHARS
      ? contextAfter.substring(0, MAX_CONTEXT_CHARS) : contextAfter;
    const input = CleanSelectedTextUseCase.buildUserContent(chapterTitle, selectedText, trimmedBefore, trimmedAfter);
    const contentHash = md5Hex32(input);
    const promptHash = md5Hex32(prompt + AI_TOOL_AWARE_CACHE_PROMPT_VERSION);
    const artifactId = CleanSelectedTextUseCase.buildArtifactId(bookUrl, chapterIndex, contentHash, preset.model.id);

    const cached = await appContainer().ai.getCachedArtifact(context, bookUrl, chapterIndex,
      AI_TASK_CLEAN_SELECTION, contentHash, promptHash, preset.model.id);
    if (cached !== undefined && cached.output !== undefined && cached.output.length > 0) {
      handlers.onContent(cached.output);
      return { replacement: cached.output, rawText: cached.output, reasoning: '' };
    }

    const maxOutputTokens = preset.params.maxOutputTokens !== undefined
      ? Math.min(preset.params.maxOutputTokens, MAX_OUTPUT_TOKENS) : MAX_OUTPUT_TOKENS;
    // 上游 `reasoningLevel.takeUnless { AUTO } ?: preset.params.reasoningLevel`。
    const effectiveReasoning = reasoningLevel === AI_REASONING_AUTO || reasoningLevel.length === 0
      ? preset.params.reasoningLevel : reasoningLevel;
    const messages: AiMessage[] = [
      { role: AI_ROLE_SYSTEM, content: prompt, toolCalls: [] },
      { role: AI_ROLE_USER, content: input, toolCalls: [] }
    ];
    const toolContext: AiToolContext = {
      bookUrl: bookUrl,
      chapterIndex: chapterIndex,
      chapterTitle: chapterTitle
    };
    const request: AiGenerateRequest = {
      model: preset.model,
      messages: messages,
      params: {
        temperature: preset.params.temperature,
        maxOutputTokens: maxOutputTokens,
        topP: preset.params.topP,
        reasoningLevel: effectiveReasoning
      },
      tools: [],
      toolContext: toolContext
    };

    const rawParts: string[] = [];
    const reasoningParts: string[] = [];
    await AiToolAwareGenerationUseCase.generateStream(context, gateway, request, {
      onContent: (text: string) => {
        rawParts.push(text);
        handlers.onContent(text);
      },
      onReasoning: (text: string) => {
        reasoningParts.push(text);
        handlers.onReasoning(text);
      },
      onToolCallDelta: () => {}
    });
    const rawText = rawParts.join('');
    const replacement = parseCleanReplacement(rawText);
    const now = Date.now();
    const artifact: AiArtifact = {
      id: artifactId,
      taskType: AI_TASK_CLEAN_SELECTION,
      bookUrl: bookUrl,
      chapterIndex: chapterIndex,
      contentHash: contentHash,
      promptHash: promptHash,
      modelProfileId: preset.model.id,
      status: AI_ARTIFACT_STATUS_SUCCESS,
      output: replacement,
      schemaVersion: 1,
      createdAt: now,
      updatedAt: now
    };
    await appContainer().ai.saveArtifact(context, artifact);
    return { replacement: replacement, rawText: rawText, reasoning: reasoningParts.join('') };
  }
}

/** 上游 `reasoningLevel` 在 UI 里是枚举，本地是字符串；这个辅助函数把存储值转成枚举值。 */
export function aiCleanReasoningLevel(stored: string): string {
  return aiReasoningFromStorage(stored);
}
