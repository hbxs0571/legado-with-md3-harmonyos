/**
 * 生成章节梗概（上游 `domain/usecase/GenerateChapterSummaryUseCase.kt`，320 行）。
 *
 * 职责：读一章正文 → 按字数切块 → 逐块让模型写梗概 → 多块时再跑一次「合并梗概」
 * → 结果落 `AiArtifact`（带内容/提示词双哈希，下次同章同模型直接命中缓存）。
 *
 * **与上游的四处结构差异**（都不是简化）：
 * 1. **`Flow<StreamEvent>` → 回调**。上游 `executeStream` 返回 Flow；本地 `AiTextGateway.generateStream`
 *    就是回调形态（`ai/AiTextGateway.ets:23`），所以这里也改成传 handlers 进去。
 * 2. **`Result<T>` → 异常**。ArkTS 无 `Result`，「成功返回 / 失败 `throw`」与上游
 *    `runCatching{...}.onFailure{ if (it is CancellationException) throw it }` 同义。
 * 3. **`aiTaskManager.submit/observeTask` 无等价物**。本地 `AiTaskManager` 不存在（relationalStore
 *    没有变更订阅），上游 `start()` 的「入队 + 观察进度」拆成「调用方自己拿 artifactId 再轮询」；
 *    本类只保留 `execute`（同步等结果）与 `executeStream`（流式）两条路径，与
 *    `ai/AiTextFactoryUseCase.ets`、`ai/CleanSelectedTextUseCase.ets` 的处理一致。
 * 4. **`StringBuilder` → `string[]` 累加**。ArkTS 字符串不可变，逐字 `+=` 在整章正文上是平方复杂度。
 */
import { common } from '@kit.AbilityKit';
import { appContainer } from '../../di/AppContainer';
import { Book, BookChapter } from '../../model/Book';
import { ContentChunker } from '../../model/ContentChunker';
import { TextChunk } from '../../model/AiReadTextModels';
import { md5Hex32 } from '../../data/security/BackupCrypto';
import {
  AiGenerateRequest, AiGenerationParams, AiMessage, AiStreamEvent, AiToolContext,
  AI_REASONING_AUTO, AI_ROLE_SYSTEM, AI_ROLE_USER, AI_TASK_SUMMARIZE_CHAPTER
} from '../../model/AiGeneration';
import { AiArtifact, AI_ARTIFACT_STATUS_SUCCESS } from '../../model/AiAssistant';
import { AiTaskPresetConfig } from '../../ai/AiProfileRepository';
import { aiTextGateway } from '../../ai/AiTextGateway';
import {
  AiToolAwareGenerationUseCase, AiToolAwareHandlers, AI_TOOL_AWARE_CACHE_PROMPT_VERSION
} from './AiToolAwareGenerationUseCase';

/** 上游 `DEFAULT_MAX_CHARS_PER_CHUNK`。 */
export const CHAPTER_SUMMARY_MAX_CHARS_PER_CHUNK: number = 8000;

/** 上游 `StreamEvent` 三分支的判别值。 */
export const CHAPTER_SUMMARY_CONTENT: string = 'content';
export const CHAPTER_SUMMARY_REASONING: string = 'reasoning';
export const CHAPTER_SUMMARY_DONE: string = 'done';

/** 上游 `sealed interface StreamEvent`。 */
export interface ChapterSummaryEvent {
  kind: string;
  text: string;
  /** 仅 `done` 事件带完整思考文本。 */
  reasoning?: string | undefined;
}

/** 流式回调集合（上游 `Flow<StreamEvent>` 的订阅方）。 */
export interface ChapterSummaryHandlers {
  onContent?: (text: string) => void;
  onReasoning?: (text: string) => void;
  onDone?: (event: ChapterSummaryEvent) => void;
}

export class GenerateChapterSummaryUseCase {
  /**
   * 上游 `execute(...)`：先查缓存产物，未命中才真正跑模型，跑完落库。
   *
   * 缓存键四段：`bookUrl + chapterIndex + taskType + contentHash + promptHash + modelProfileId`，
   * 任一段变了都不命中 —— 换了模型或改了提示词就该重算，不能拿旧梗概顶。
   */
  async execute(context: common.Context, book: Book, bookChapter: BookChapter,
    contentOverride: string | undefined = undefined,
    maxCharsPerChunk: number = CHAPTER_SUMMARY_MAX_CHARS_PER_CHUNK,
    reasoningLevel: string = AI_REASONING_AUTO): Promise<string> {
    const content: string = await this.readContent(book, bookChapter, contentOverride);
    const preset: AiTaskPresetConfig = await this.requirePreset();
    const contentHash: string = md5Hex32(content);
    const promptHash: string = md5Hex32(preset.promptTemplate + AI_TOOL_AWARE_CACHE_PROMPT_VERSION);
    const artifactGateway = appContainer().aiArtifactGateway;

    const cached: AiArtifact | undefined = await artifactGateway.getCachedArtifact(book.contentPath ?? '',
      bookChapter.index, AI_TASK_SUMMARIZE_CHAPTER, contentHash, promptHash, preset.model.id);
    if (cached !== undefined && cached.output !== undefined) {
      return cached.output;
    }

    const chunks: TextChunk[] = ContentChunker.chunk(content, maxCharsPerChunk);
    if (chunks.length === 0) {
      throw new Error('Failed to chunk chapter content');
    }
    const toolContext: AiToolContext = GenerateChapterSummaryUseCase.toolContextOf(book, bookChapter);
    const partials: string[] = [];
    for (let index = 0; index < chunks.length; index++) {
      partials.push(await this.generate(context, preset,
        'Chapter title: ' + bookChapter.title + '\n\nText:\n' + chunks[index].content,
        toolContext, reasoningLevel));
    }
    // 单块直接用；多块必须再跑一次「合并」——直接把几段梗概拼起来会得到重复的开头结尾。
    const summary: string = partials.length === 1 ? partials[0]
      : await this.generate(context, preset,
        'Merge these partial summaries into one chapter summary:\n\n' + partials.join('\n\n'),
        toolContext, reasoningLevel);

    await artifactGateway.upsertArtifact(
      GenerateChapterSummaryUseCase.buildArtifact(book, bookChapter, contentHash, promptHash,
        preset.model.id, summary));
    return summary;
  }

  /**
   * 上游 `executeStream(...)`：与 `execute` 同构，但逐字往外推。
   *
   * 两处与 `execute` 不同的行为，都照抄上游：
   * - **缓存命中时也发两个事件**（`Content` + `Done`）而不是直接 return —— 订阅方靠 `Done`
   *   收尾，静默返回会让界面永远停在「生成中」。
   * - 多块时**前几块的梗概不流式外推**（只有最后合并那一步流式），否则界面会看到
   *   三份互相矛盾的梗概接连刷出来。
   */
  async executeStream(context: common.Context, book: Book, bookChapter: BookChapter,
    handlers: ChapterSummaryHandlers, contentOverride: string | undefined = undefined,
    maxCharsPerChunk: number = CHAPTER_SUMMARY_MAX_CHARS_PER_CHUNK,
    reasoningLevel: string = AI_REASONING_AUTO): Promise<void> {
    const content: string = await this.readContent(book, bookChapter, contentOverride);
    const preset: AiTaskPresetConfig = await this.requirePreset();
    const contentHash: string = md5Hex32(content);
    const promptHash: string = md5Hex32(preset.promptTemplate + AI_TOOL_AWARE_CACHE_PROMPT_VERSION);
    const artifactGateway = appContainer().aiArtifactGateway;

    const cached: AiArtifact | undefined = await artifactGateway.getCachedArtifact(book.contentPath ?? '',
      bookChapter.index, AI_TASK_SUMMARIZE_CHAPTER, contentHash, promptHash, preset.model.id);
    if (cached !== undefined && cached.output !== undefined) {
      const cachedText: string = cached.output;
      if (handlers.onContent !== undefined) {
        handlers.onContent(cachedText);
      }
      if (handlers.onDone !== undefined) {
        handlers.onDone({ kind: CHAPTER_SUMMARY_DONE, text: cachedText, reasoning: '' });
      }
      return;
    }

    const chunks: TextChunk[] = ContentChunker.chunk(content, maxCharsPerChunk);
    if (chunks.length === 0) {
      throw new Error('Failed to chunk chapter content');
    }
    const toolContext: AiToolContext = GenerateChapterSummaryUseCase.toolContextOf(book, bookChapter);
    const contentParts: string[] = [];
    const reasoningParts: string[] = [];

    if (chunks.length === 1) {
      await this.collectStream(context, preset,
        'Chapter title: ' + bookChapter.title + '\n\nText:\n' + content,
        toolContext, contentParts, reasoningParts, handlers, reasoningLevel);
    } else {
      const partials: string[] = [];
      for (let index = 0; index < chunks.length; index++) {
        partials.push(await this.generate(context, preset,
          'Chapter title: ' + bookChapter.title + '\n\nText:\n' + chunks[index].content,
          toolContext, reasoningLevel));
      }
      await this.collectStream(context, preset,
        'Merge these partial summaries into one chapter summary:\n\n' + partials.join('\n\n'),
        toolContext, contentParts, reasoningParts, handlers, reasoningLevel);
    }

    const summary: string = contentParts.join('').trim();
    if (summary.length === 0) {
      throw new Error('AI returned an empty chapter summary');
    }
    const reasoning: string = reasoningParts.join('');
    await artifactGateway.upsertArtifact(
      GenerateChapterSummaryUseCase.buildArtifact(book, bookChapter, contentHash, promptHash,
        preset.model.id, summary));
    if (handlers.onDone !== undefined) {
      handlers.onDone({ kind: CHAPTER_SUMMARY_DONE, text: summary, reasoning: reasoning });
    }
  }

  /** 上游 `Book.toToolContext(bookChapter)`：只给四段定位信息，不给正文（工具自己读）。 */
  private static toolContextOf(book: Book, bookChapter: BookChapter): AiToolContext {
    return {
      bookUrl: book.contentPath ?? '',
      bookName: book.title,
      chapterIndex: bookChapter.index,
      chapterTitle: bookChapter.title
    } as AiToolContext;
  }

  /**
   * 上游 `AiArtifact(id = "${bookUrl}_${chapterIndex}_${taskType}_${contentHash}_${modelId}", ...)`。
   *
   * `status = STATUS_SUCCESS` 与 `schemaVersion` 都要写：前者决定 `getCachedArtifact` 能否命中，
   * 后者是将来改产物形状时的迁移依据。
   */
  private static buildArtifact(book: Book, bookChapter: BookChapter, contentHash: string,
    promptHash: string, modelProfileId: string, summary: string): AiArtifact {
    const bookUrl: string = book.contentPath ?? '';
    const now: number = Date.now();
    return {
      id: `${bookUrl}_${bookChapter.index}_${AI_TASK_SUMMARIZE_CHAPTER}_${contentHash}_${modelProfileId}`,
      taskType: AI_TASK_SUMMARIZE_CHAPTER,
      bookUrl: bookUrl,
      chapterIndex: bookChapter.index,
      contentHash: contentHash,
      promptHash: promptHash,
      modelProfileId: modelProfileId,
      status: AI_ARTIFACT_STATUS_SUCCESS,
      output: summary,
      schemaVersion: 1,
      createdAt: now,
      updatedAt: now
    };
  }

  /** 上游 `contentOverride ?: BookHelp.getContent(...) ?: error(...)`。 */
  private async readContent(book: Book, bookChapter: BookChapter,
    contentOverride: string | undefined): Promise<string> {
    if (contentOverride !== undefined && contentOverride.length > 0) {
      return contentOverride;
    }
    const content: string = await appContainer().book.readChapter(book, bookChapter.title,
      bookChapter.index, undefined, [bookChapter]);
    if (content.length === 0) {
      throw new Error('Failed to read chapter content');
    }
    return content;
  }

  /** 上游 `resolvePreset() ?: error("No AI model configured for chapter summary")`。 */
  private async requirePreset(): Promise<AiTaskPresetConfig> {
    const preset: AiTaskPresetConfig | undefined =
      await appContainer().aiProfileGateway.getTaskPreset(AI_TASK_SUMMARIZE_CHAPTER);
    if (preset === undefined) {
      throw new Error('No AI model configured for chapter summary');
    }
    return preset;
  }

  /**
   * 上游 `generate(...)`：非流式一次拿全。
   *
   * `reasoningLevel` 为 `AUTO` 时**沿用预设档位**（不是「关闭」）——
   * 上游 `reasoningLevel.takeUnless { it == AUTO } ?: preset.params.reasoningLevel` 就是这个意思。
   */
  private async generate(context: common.Context, preset: AiTaskPresetConfig, userContent: string,
    toolContext: AiToolContext, reasoningLevel: string): Promise<string> {
    const request: AiGenerateRequest = {
      model: preset.model,
      messages: GenerateChapterSummaryUseCase.messagesOf(preset.promptTemplate, userContent),
      params: GenerateChapterSummaryUseCase.paramsOf(preset, reasoningLevel),
      tools: [],
      toolContext: toolContext
    };
    return await AiToolAwareGenerationUseCase.generate(context, aiTextGateway(), request);
  }

  /**
   * 上游 `collectGenerateStream(...)`：边收边拼，同时把增量转给调用方。
   *
   * `onToolCallDelta` 上游也是 `Unit`（梗概任务不需要工具卡），这里给空实现占位。
   */
  private async collectStream(context: common.Context, preset: AiTaskPresetConfig,
    userContent: string, toolContext: AiToolContext, contentParts: string[],
    reasoningParts: string[], handlers: ChapterSummaryHandlers,
    reasoningLevel: string): Promise<void> {
    const request: AiGenerateRequest = {
      model: preset.model,
      messages: GenerateChapterSummaryUseCase.messagesOf(preset.promptTemplate, userContent),
      params: GenerateChapterSummaryUseCase.paramsOf(preset, reasoningLevel),
      tools: [],
      toolContext: toolContext
    };
    const streamHandlers: AiToolAwareHandlers = {
      onContent: (text: string) => {
        contentParts.push(text);
        if (handlers.onContent !== undefined) {
          handlers.onContent(text);
        }
      },
      onReasoning: (text: string) => {
        reasoningParts.push(text);
        if (handlers.onReasoning !== undefined) {
          handlers.onReasoning(text);
        }
      },
      onToolCallDelta: (_event: AiStreamEvent) => {}
    };
    await AiToolAwareGenerationUseCase.generateStream(context, aiTextGateway(), request, streamHandlers);
  }

  /** 上游两条消息：SYSTEM 用预设提示词，USER 是任务正文。 */
  private static messagesOf(systemPrompt: string, userContent: string): AiMessage[] {
    return [
      { role: AI_ROLE_SYSTEM, content: systemPrompt, toolCalls: [] },
      { role: AI_ROLE_USER, content: userContent, toolCalls: [] }
    ];
  }

  /** 上游 `params = preset.params.copy(reasoningLevel = ...)`。 */
  private static paramsOf(preset: AiTaskPresetConfig,
    reasoningLevel: string): AiGenerationParams {
    const level: string = reasoningLevel === AI_REASONING_AUTO
      ? preset.params.reasoningLevel : reasoningLevel;
    return {
      temperature: preset.params.temperature,
      maxOutputTokens: preset.params.maxOutputTokens,
      topP: preset.params.topP,
      reasoningLevel: level
    };
  }
}
