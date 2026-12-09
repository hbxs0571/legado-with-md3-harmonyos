/**
 * 通用「AI 文本加工」用例，逐条对齐上游 `domain/usecase/AiTextFactoryUseCase.kt`（410 行）。
 *
 * 上游是 `start()`（提交 AiTaskManager）+ `execute()` + `executeStream()` 三入口。本地没有
 * AiTaskManager（relationalStore 无变更订阅），只保留 `executeStream(...)` 一个入口：
 * 流式回调交给调用方，末尾返回 `{ output, reasoning }`。
 *
 * 四段行为逐字照抄上游，不能改：
 * - `resolvePreset(taskType)`：任务预设 → TEXT_FACTORY → CHAT → SUMMARIZE_CHAPTER → TRANSLATE_CHAPTER 五级回退；
 * - `buildSystemPrompt(preset, userInstruction)`：预设提示词（空则用 DEFAULT_TEXT_FACTORY）+ 固定六条
 *   Output contract + User instruction 三段拼接；
 * - `buildUserInput(chapterTitle, text, referenceText)`：Chapter title 段 + Reference excerpts 段 + Text to process 段；
 * - 分块策略：`ContentChunker.chunk(inputText, maxCharsPerChunk.coerceAtLeast(1000))`，单块直跑，
 *   多块逐块生成后**再跑一次合并请求**（`buildMergeUserInput`），最后拼成最终正文。
 *
 * 与 `CleanSelectedTextUseCase` 的一处刻意差异（上游本就不同）：这里**不改 maxOutputTokens**，
 * 只改 reasoningLevel。
 */

import { Context } from '@kit.AbilityKit';
import {
  AI_PROMPT_DEFAULT_TEXT_FACTORY,
  AI_PROMPT_DEFAULT_CHAPTER_SUMMARY,
  AI_REASONING_AUTO,
  AI_ROLE_SYSTEM,
  AI_ROLE_USER,
  AI_TASK_CHAT,
  AI_TASK_SUMMARIZE_CHAPTER,
  AI_TASK_TEXT_FACTORY,
  AI_TASK_TRANSLATE_CHAPTER,
  AiGenerateRequest,
  AiMessage,
  AiToolContext
} from '../../model/AiGeneration';
import { AiArtifact, AI_ARTIFACT_STATUS_SUCCESS } from '../../model/AiAssistant';
import { AiProfileRepository, AiTaskPresetConfig } from '../../ai/AiProfileRepository';
import { AiRepository } from '../../data/repository/AiRepository';
import { AiTextGateway, aiTextGateway } from '../../ai/AiTextGateway';
import { AiToolAwareGenerationUseCase } from './AiToolAwareGenerationUseCase';
import { ContentChunker } from '../../model/ContentChunker';
import { TextChunk } from '../../model/AiReadTextModels';
import { md5Hex32 } from '../../data/security/BackupCrypto';
import { appContainer } from '../../di/AppContainer';

/** 上游 `AiTextFactoryUseCase.DEFAULT_MAX_CHARS_PER_CHUNK`。 */
const DEFAULT_MAX_CHARS_PER_CHUNK: number = 8000;

/** 上游 `AiTextFactoryUseCase.Request`（`skipCache` 的用途见 `buildArtifactId`）。 */
export interface AiTextFactoryRequest {
  bookUrl: string;
  chapterIndex?: number;
  chapterTitle: string;
  inputText: string;
  taskType: string;
  userInstruction: string;
  referenceText: string;
  maxCharsPerChunk: number;
  skipCache: boolean;
  artifactContentHash?: string;
  reasoningLevel: string;
}

/** 上游 `StreamEvent` 的本地简化：只有内容与思考两种回调。 */
export interface AiTextFactoryHandlers {
  onContent: (text: string) => void;
  onReasoning: (text: string) => void;
}

/** `executeStream` 的返回：最终正文与思考文本。 */
export interface AiTextFactoryResult {
  output: string;
  reasoning: string;
}

/** 上游 `AiTextFactoryUseCase.buildSystemPrompt` 的六条 Output contract（逐字）。 */
const OUTPUT_CONTRACT: string[] = [
  '- Return only the final text that should replace the original "Text to process".\n',
  '- Do not output the chapter title, book title, headings, subtitles, labels, or section names unless they already appear inside "Text to process" and must remain part of the body.\n',
  '- Treat "Chapter title" and reference excerpts as context metadata, not as content to copy into the result.\n',
  '- Do not add Markdown fences, bullet labels, explanations, summaries, notes, or prefaces.\n',
  '- Preserve intentional paragraph breaks and ordinary prose formatting. Do not wrap the whole result in quotes.\n\n'
];

export class AiTextFactoryUseCase {
  /** 上游 `resolvePreset(taskType)`：任务预设 → TEXT_FACTORY → CHAT → SUMMARIZE_CHAPTER → TRANSLATE_CHAPTER。 */
  private static async resolvePreset(context: Context, taskType: string): Promise<AiTaskPresetConfig> {
    const chain: string[] = [taskType, AI_TASK_TEXT_FACTORY, AI_TASK_CHAT, AI_TASK_SUMMARIZE_CHAPTER, AI_TASK_TRANSLATE_CHAPTER];
    const seen: Set<string> = new Set<string>();
    for (let index = 0; index < chain.length; index++) {
      const key = chain[index];
      if (seen.has(key)) {
        continue;
      }
      seen.add(key);
      const preset = await appContainer().aiProfile.getTaskPreset(context, key);
      if (preset !== undefined) {
        return preset;
      }
    }
    throw new Error('No AI model configured');
  }

  /** 上游 `buildSystemPrompt(preset, userInstruction)`。 */
  static buildSystemPrompt(preset: AiTaskPresetConfig, userInstruction: string): string {
    const base = preset.promptTemplate.trim().length > 0
      ? preset.promptTemplate.trim() : AI_PROMPT_DEFAULT_TEXT_FACTORY;
    let prompt = base + '\n\nOutput contract:\n';
    for (let index = 0; index < OUTPUT_CONTRACT.length; index++) {
      prompt += OUTPUT_CONTRACT[index];
    }
    return prompt + '\n\nUser instruction:\n' + userInstruction;
  }

  /** 上游 `buildUserInput(chapterTitle, text, referenceText)`：三段按需拼接。 */
  static buildUserInput(chapterTitle: string, text: string, referenceText: string): string {
    let content = '';
    if (chapterTitle.length > 0) {
      content += 'Chapter title: ' + chapterTitle + '\n\n';
    }
    if (referenceText.length > 0) {
      content += 'Reference excerpts from other chapters. Use them only for continuity, names, relationships, timeline, and tone. Do not rewrite or summarize these excerpts:\n'
        + referenceText + '\n\n';
    }
    return content + 'Text to process:\n' + text;
  }

  /** 上游 `buildMergeUserInput(partialOutputs)`。 */
  static buildMergeUserInput(partialOutputs: string[]): string {
    return 'Merge these processed text chunks into one coherent replacement text. Return only the merged body text; do not add a chapter title, heading, label, or explanation.\n\n'
      + partialOutputs.join('\n\n');
  }

  /**
   * 上游 `buildArtifactId(contentHash, modelProfileId, createdAt)`。
   * `skipCache` 时把 createdAt 拼进 id，这样同一份原文每次改写都产生新行（改写历史列表靠它）。
   */
  private static buildArtifactId(request: AiTextFactoryRequest, contentHash: string,
    modelProfileId: string, createdAt: number): string {
    const chapterPart = request.chapterIndex === undefined ? '' : `${request.chapterIndex}`;
    const base = `${request.bookUrl}_${chapterPart}_${request.taskType}_${contentHash}_${modelProfileId}`;
    return request.skipCache ? `${base}_${createdAt}` : base;
  }

  /** 上游 `toToolContext()`：章节标题为空时不传。 */
  private static toToolContext(request: AiTextFactoryRequest): AiToolContext {
    const toolContext: AiToolContext = {
      bookUrl: request.bookUrl,
      chapterIndex: request.chapterIndex,
      chapterTitle: request.chapterTitle.length > 0 ? request.chapterTitle : undefined
    };
    return toolContext;
  }

  /** 上游 `buildRequest(...)` 的公共段：消息、参数、工具上下文。 */
  private static buildRequest(preset: AiTaskPresetConfig, request: AiTextFactoryRequest,
    systemPrompt: string, userContent: string): AiGenerateRequest {
    const messages: AiMessage[] = [
      { role: AI_ROLE_SYSTEM, content: systemPrompt, toolCalls: [] },
      { role: AI_ROLE_USER, content: userContent, toolCalls: [] }
    ];
    // 上游只改 reasoningLevel，maxOutputTokens 沿用预设（与 CleanSelectedTextUseCase 不同）。
    const effectiveReasoning = request.reasoningLevel === AI_REASONING_AUTO || request.reasoningLevel.length === 0
      ? preset.params.reasoningLevel : request.reasoningLevel;
    const generateRequest: AiGenerateRequest = {
      model: preset.model,
      messages: messages,
      params: {
        temperature: preset.params.temperature,
        maxOutputTokens: preset.params.maxOutputTokens,
        topP: preset.params.topP,
        reasoningLevel: effectiveReasoning
      },
      tools: [],
      toolContext: AiTextFactoryUseCase.toToolContext(request)
    };
    return generateRequest;
  }

  /**
   * 上游 `executeStream(request)` 的本地版。
   *
   * 缓存键说明：上游把「原文」的 contentHash 由调用方传入（改写场景传 `artifactContentHash`
   * = 原文归一化后的 md5），这样同一段原文的多份改写结果共享同一个 contentHash、按 updatedAt 排序
   * 就是改写历史。`skipCache` 为真时既不读缓存也不覆盖旧行（id 里带 createdAt）。
   */
  static async executeStream(context: Context, request: AiTextFactoryRequest,
    handlers: AiTextFactoryHandlers, gateway: AiTextGateway = aiTextGateway()): Promise<AiTextFactoryResult> {
    const preset = await AiTextFactoryUseCase.resolvePreset(context, request.taskType);
    const systemPrompt = AiTextFactoryUseCase.buildSystemPrompt(preset, request.userInstruction);
    const contentHash = request.artifactContentHash !== undefined && request.artifactContentHash.length > 0
      ? request.artifactContentHash : md5Hex32(request.inputText);

    if (!request.skipCache) {
      const cached = await appContainer().ai.getCachedArtifact(context, request.bookUrl, request.chapterIndex,
        request.taskType, contentHash, md5Hex32(systemPrompt), preset.model.id);
      if (cached !== undefined && cached.output !== undefined && cached.output.length > 0) {
        handlers.onContent(cached.output);
        return { output: cached.output, reasoning: '' };
      }
    }

    const maxChars = request.maxCharsPerChunk > 0 ? request.maxCharsPerChunk : DEFAULT_MAX_CHARS_PER_CHUNK;
    const chunks: TextChunk[] = ContentChunker.chunk(request.inputText, Math.max(1000, maxChars));
    if (chunks.length === 0) {
      throw new Error('Failed to chunk input text');
    }

    const reasoningParts: string[] = [];
    const collectReasoning = (text: string): void => {
      reasoningParts.push(text);
      handlers.onReasoning(text);
    };

    let output = '';
    if (chunks.length === 1) {
      // 单块：直接流式生成，正文边收边回调。
      const userContent = AiTextFactoryUseCase.buildUserInput(request.chapterTitle, chunks[0].content,
        request.referenceText);
      const generateRequest = AiTextFactoryUseCase.buildRequest(preset, request, systemPrompt, userContent);
      output = await AiToolAwareGenerationUseCase.generateStream(context, gateway, generateRequest, {
        onContent: handlers.onContent,
        onReasoning: collectReasoning,
        onToolCallDelta: () => {}
      });
    } else {
      // 多块：逐块一次性生成（不流式，避免多块正文交叉回调打乱 UI），再跑一次合并请求。
      const partialOutputs: string[] = [];
      for (let index = 0; index < chunks.length; index++) {
        const userContent = AiTextFactoryUseCase.buildUserInput(request.chapterTitle, chunks[index].content,
          request.referenceText);
        const chunkRequest = AiTextFactoryUseCase.buildRequest(preset, request, systemPrompt, userContent);
        const part = await AiToolAwareGenerationUseCase.generate(context, gateway, chunkRequest);
        partialOutputs.push(part);
      }
      const mergeContent = AiTextFactoryUseCase.buildMergeUserInput(partialOutputs);
      const mergeRequest = AiTextFactoryUseCase.buildRequest(preset, request, systemPrompt, mergeContent);
      const merged = await AiToolAwareGenerationUseCase.generate(context, gateway, mergeRequest);
      output = merged;
      handlers.onContent(merged);
    }

    const finalOutput = output.trim();
    if (finalOutput.length === 0) {
      throw new Error('AI returned empty text');
    }
    const now = Date.now();
    const artifact: AiArtifact = {
      id: AiTextFactoryUseCase.buildArtifactId(request, contentHash, preset.model.id, now),
      taskType: request.taskType,
      bookUrl: request.bookUrl,
      chapterIndex: request.chapterIndex,
      contentHash: contentHash,
      promptHash: md5Hex32(systemPrompt),
      modelProfileId: preset.model.id,
      status: AI_ARTIFACT_STATUS_SUCCESS,
      output: finalOutput,
      schemaVersion: 1,
      createdAt: now,
      updatedAt: now
    };
    await appContainer().ai.saveArtifact(context, artifact);
    return { output: finalOutput, reasoning: reasoningParts.join('') };
  }

  /** 上游 `generate(...)`：一次性生成，空串报错。 */
  static async generate(context: Context, request: AiTextFactoryRequest,
    gateway: AiTextGateway = aiTextGateway()): Promise<string> {
    const result = await AiTextFactoryUseCase.executeStream(context, request, {
      onContent: () => {},
      onReasoning: () => {}
    }, gateway);
    return result.output;
  }
}

/** 上游 `AiPromptTemplate.DEFAULT_CHAPTER_SUMMARY` 的本地别名（章节摘要任务要用）。 */
export const AI_TEXT_FACTORY_SUMMARY_PROMPT: string = AI_PROMPT_DEFAULT_CHAPTER_SUMMARY;
