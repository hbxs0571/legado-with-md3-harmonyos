/**
 * 阅读页「划词 AI」逻辑：文本净化（AI clean）与文本改写（AI rewrite）两条链。
 *
 * 批 12 判据③（`ReaderPage.ets` ≤3000 行）的拆分产物：这一簇 33 个方法原本全在
 * `pages/ReaderPage.ets` 的 `:8414-9248`，只依赖页面 6 个 `@State`、4 个私有字段
 * 与 12 个页面方法，边界干净，整簇搬出后调用点只剩菜单分发（`menu_ai_clean` /
 * `menu_ai_rewrite`）与 build 里的三个面板挂载点。
 *
 * 与页面的接线方式照仓库既有范式（`viewmodel/` 下 20 个 `new Xxx(this)` 先例）：
 * 页面实现 {@link ReaderAiTextHost}，本类持有该接口引用。
 * **`@State` 字段不能通过接口直接读写** —— ArkUI 的刷新靠编译器对 `this.xxx = ...`
 * 插桩，经接口间接赋值不会触发重渲染，所以接口给的是一组 get/set 方法对，
 * 页面侧的 setter 体就是一行 `this.xxx = value;`，插桩照常生效。
 *
 * 行为与搬迁前逐行一致：本文件不含任何逻辑改动，只把 `this.` 换成 `this.host.`
 * （@State 与页面方法）或留作本类成员（挂起请求与计时起点，它们只在簇内使用）。
 */

import { Context } from '@kit.AbilityKit';
import { Book, BookChapter } from '../../../model/Book';
import {
  AiTextCleanUiState, AiTextRewriteUiState, AiRewritePresetConfigUiState, AiRewritePresetUi,
  AiRewriteHistoryUi, PendingAiTextCleanRequest, PendingAiTextRewriteRequest,
  AiRewriteReferenceContext, emptyAiTextCleanState, emptyAiTextRewriteState,
  emptyAiRewritePresetConfigState, emptyAiRewriteReferenceContext
} from '../../../model/AiReadTextModels';
import { CleanSelectedTextUseCase } from '../../../domain/usecase/CleanSelectedTextUseCase';
import { AiTextFactoryUseCase } from '../../../domain/usecase/AiTextFactoryUseCase';
import {
  buildSelectionContext, normalizeAiReplacementText, buildAiRewriteInstruction,
  buildAiRewriteSourceContentHash, buildAiRewriteReferenceContext, loadAiRewritePresets,
  aiErrorMessage, AiReferenceChapter
} from '../../../ai/ReadAiTextSupport';
import {
  AI_TASK_REWRITE_TEXT, AI_REASONING_AUTO
} from '../../../model/AiGeneration';
import {
  ChapterSummaryUiState, emptyChapterSummaryUiState
} from '../../../domain/contract/ReadAiContract';
import {
  GenerateChapterSummaryUseCase, ChapterSummaryEvent, CHAPTER_SUMMARY_DONE
} from '../../../domain/usecase/GenerateChapterSummaryUseCase';
import { md5Hex32 } from '../../../data/security/BackupCrypto';
import { AiArtifact, AiPromptPreset } from '../../../model/AiAssistant';
import {
  BookContentProcess,
  CONTENT_PROCESS_KIND_AI_CLEAN, CONTENT_PROCESS_KIND_AI_REWRITE,
  CONTENT_PROCESS_STAGE_CONTENT, CONTENT_PROCESS_TARGET_SELECTION,
  CONTENT_PROCESS_SOURCE_AI, CONTENT_PROCESS_STATUS_ACTIVE, TextProcessAnchor, TextProcessAction
} from '../../../model/BookContentProcess';
import { appContainer } from '../../../di/AppContainer';
import { Strings } from '../../../lib/Strings';

/**
 * 阅读页向本类暴露的宿主能力。
 *
 * 分三类：只读状态（书、章节标题、正文、缩进、选区）、页面动作（取章节号、提示、
 * 重绘、刷新正文处理表）、以及 6 个 `@State` 的读写方法对（见文件头说明）。
 */
export interface ReaderAiTextHost {
  /** 当前书（`@Prop book`）。 */
  book: Book;
  /** 章节标题（`@State displayChapterTitle`）。 */
  displayChapterTitle: string;
  /** 未过替换规则的正文（`@State localSemanticContent`）。 */
  localSemanticContent: string;
  /** 段首缩进（`@Prop paragraphIndent`）。 */
  paragraphIndent: string;
  /** 选区起点（页面 `private pendingMarkingStart`，私有字段只能经方法取）。 */
  getPendingMarkingStart(): number;
  /** 正文处理开关回调（`onContentProcessToggle`）。 */
  onContentProcessToggle: (id: string, enabled: boolean) => void;

  /** `this.getUIContext().getHostContext()`。 */
  getHostContext(): Context | undefined;
  /** 当前章节序号。 */
  readerChapterIndex(): number;
  /** 轻提示。 */
  showAiToast(message: string): void;
  /** 重绘画布。 */
  repaintReaderCanvas(): void;
  /** 重读正文处理表。 */
  reloadContentProcesses(): Promise<void>;
  /** 当前选中的正文文本。 */
  currentSelectionText(): string;
  /** 关闭阅读菜单（上游 `closeReadMenu()`，打开 AI 面板时调用）。 */
  closeReadMenu(): void;

  getChapterSummaryState(): ChapterSummaryUiState;
  setChapterSummaryState(value: ChapterSummaryUiState): void;
  getChapterSummaryVisible(): boolean;
  setChapterSummaryVisible(value: boolean): void;

  getAiTextCleanState(): AiTextCleanUiState;
  setAiTextCleanState(value: AiTextCleanUiState): void;
  getAiTextCleanVisible(): boolean;
  setAiTextCleanVisible(value: boolean): void;
  getAiTextRewriteState(): AiTextRewriteUiState;
  setAiTextRewriteState(value: AiTextRewriteUiState): void;
  getAiTextRewriteVisible(): boolean;
  setAiTextRewriteVisible(value: boolean): void;
  getAiRewritePresetConfigState(): AiRewritePresetConfigUiState;
  setAiRewritePresetConfigState(value: AiRewritePresetConfigUiState): void;
  getAiRewritePresetConfigVisible(): boolean;
  setAiRewritePresetConfigVisible(value: boolean): void;
}

export class ReaderAiTextController {
  private host: ReaderAiTextHost;
  /** 上游 `pendingAiTextCleanRequest`：确认保存时要用的原始选区与上下文。 */
  private pendingAiTextCleanRequest: PendingAiTextCleanRequest | undefined = undefined;
  /** 上游 `pendingAiTextRewriteRequest`。 */
  private pendingAiTextRewriteRequest: PendingAiTextRewriteRequest | undefined = undefined;
  /** 上游 `aiTextCleanStartAt` / `aiTextRewriteStartAt`：流式思考耗时的起点。 */
  private aiTextCleanStartAt: number = 0;
  private aiTextRewriteStartAt: number = 0;
  /** 上游 `chapterSummaryJob.cancel()` 的本地等价：递增序号让在途生成的回调失效。 */
  private chapterSummaryGeneration: number = 0;

  constructor(host: ReaderAiTextHost) {
    this.host = host;
  }

  /**
   * 上游 `openAiTextClean(text, chapterIndex, chapterPosition)`：
   * 校验选区与章节 → 取选区上下文 → 关阅读菜单 → 弹净化面板 → 立即开跑。
   */
  async openAiTextClean(): Promise<void> {
    const text = this.host.currentSelectionText();
    if (text.trim().length === 0) {
      this.host.showAiToast('请先选择需要净化的文字');
      return;
    }
    const chapterIndex = this.host.readerChapterIndex();
    const context = this.host.getHostContext();
    if (context === undefined) {
      this.host.showAiToast('无法读取当前章节正文');
      return;
    }
    const chapterPosition = Math.max(0, this.host.getPendingMarkingStart());
    // 上游取 `readerChapterInputWindow.current.source.semanticContent`；
    // 本地同语义的字段就是 `localSemanticContent`（未过替换规则的正文）。
    const selection = buildSelectionContext(this.host.localSemanticContent, text, chapterPosition);
    const request: PendingAiTextCleanRequest = {
      bookUrl: this.host.book.id,
      chapterIndex: chapterIndex,
      chapterTitle: this.host.displayChapterTitle,
      chapterPosition: chapterPosition,
      originalText: text,
      contextBefore: selection.contextBefore,
      contextAfter: selection.contextAfter
    };
    this.pendingAiTextCleanRequest = request;
    const initial = emptyAiTextCleanState();
    initial.bookUrl = request.bookUrl;
    initial.chapterIndex = request.chapterIndex;
    initial.chapterTitle = request.chapterTitle;
    initial.reasoningLevel = this.host.getAiTextRewriteState().reasoningLevel;
    initial.isLoading = true;
    initial.originalText = text;
    this.host.setAiTextCleanState(initial);
    this.host.setAiTextCleanVisible(true);
    await this.runAiTextClean();
  }

  /**
   * 上游 `generateAiTextClean(request)`。本地 use case 一次返回最终结果，
   * 没有上游那种 taskId + observeTaskById 的中间态流，所以「运行中」的流式文本
   * 靠 `onContent` 累积，最终态由返回值覆盖。
   */
  async runAiTextClean(): Promise<void> {
    const request = this.pendingAiTextCleanRequest;
    if (request === undefined) {
      return;
    }
    const context = this.host.getHostContext();
    if (context === undefined) {
      this.host.setAiTextCleanState(this.withAiTextCleanError(this.host.getAiTextCleanState(), '无法读取当前章节正文'));
      return;
    }
    this.aiTextCleanStartAt = Date.now();
    let streamed = '';
    try {
      const result = await CleanSelectedTextUseCase.executeStream(
        context, request.bookUrl, request.chapterIndex, request.chapterTitle,
        request.originalText, request.contextBefore, request.contextAfter,
        this.host.getAiTextCleanState().reasoningLevel,
        {
          onContent: (chunk: string) => {
            streamed += chunk;
            const next = this.copyAiTextCleanState(this.host.getAiTextCleanState());
            next.isLoading = true;
            next.streamingText = streamed;
            next.thinkingDuration = Date.now() - this.aiTextCleanStartAt;
            this.host.setAiTextCleanState(next);
          },
          onReasoning: (chunk: string) => {
            const next = this.copyAiTextCleanState(this.host.getAiTextCleanState());
            next.isLoading = true;
            next.reasoningText = next.reasoningText + chunk;
            next.thinkingDuration = Date.now() - this.aiTextCleanStartAt;
            this.host.setAiTextCleanState(next);
          }
        }
      );
      const done = this.copyAiTextCleanState(this.host.getAiTextCleanState());
      done.isLoading = false;
      done.replacementText = result.replacement;
      done.streamingText = '';
      done.reasoningText = result.reasoning;
      done.thinkingDuration = Date.now() - this.aiTextCleanStartAt;
      this.host.setAiTextCleanState(done);
    } catch (error) {
      const failed = this.copyAiTextCleanState(this.host.getAiTextCleanState());
      failed.isLoading = false;
      failed.streamingText = '';
      failed.errorMessage = aiErrorMessage(error as Object);
      failed.thinkingDuration = Date.now() - this.aiTextCleanStartAt;
      this.host.setAiTextCleanState(failed);
    }
  }

  /** 上游 `confirmAiTextClean()`：把结果保存成一条可撤销的正文处理。 */
  async confirmAiTextClean(): Promise<void> {
    const state = this.host.getAiTextCleanState();
    if (state.isLoading || state.isApplying || state.errorMessage.length > 0) {
      return;
    }
    const request = this.pendingAiTextCleanRequest;
    if (request === undefined) {
      return;
    }
    if (request.bookUrl !== this.host.book.id || request.chapterIndex !== this.host.readerChapterIndex()) {
      this.host.setAiTextCleanState(this.withAiTextCleanError(state, Strings.get('ai_chapter_changed')));
      return;
    }
    const pattern = normalizeAiReplacementText(state.originalText, this.host.paragraphIndent);
    const replacement = normalizeAiReplacementText(state.replacementText, this.host.paragraphIndent);
    if (pattern.length === 0) {
      this.host.setAiTextCleanState(this.withAiTextCleanError(state, Strings.get('ai_text_clean_empty_selection')));
      return;
    }
    if (pattern === replacement) {
      this.host.setAiTextCleanState(this.withAiTextCleanError(state, Strings.get('ai_text_clean_no_change')));
      return;
    }
    const applying = this.copyAiTextCleanState(state);
    applying.isApplying = true;
    this.host.setAiTextCleanState(applying);
    const saved = await this.saveAiTextReplacement(
      request.bookUrl, request.chapterIndex, request.chapterPosition,
      pattern, request.contextBefore, request.contextAfter, replacement,
      CONTENT_PROCESS_KIND_AI_CLEAN
    );
    if (!saved) {
      const back = this.copyAiTextCleanState(this.host.getAiTextCleanState());
      back.isApplying = false;
      this.host.setAiTextCleanState(back);
      return;
    }
    this.pendingAiTextCleanRequest = undefined;
    this.host.setAiTextCleanVisible(false);
    this.host.setAiTextCleanState(emptyAiTextCleanState());
    this.host.showAiToast(Strings.get('ai_text_clean_rule_created'));
  }

  // ===== 章节梗概（上游 ReadAiDelegate.generateChapterSummary 一条链）=====

  /** 上游 `openChapterSummary()`：关菜单 → 立即置 loading → 弹面板 → 起生成。 */
  async openChapterSummary(): Promise<void> {
    const book = this.host.book;
    if (book === undefined || book === null) {
      return;
    }
    const chapterIndex = this.host.readerChapterIndex();
    this.host.closeReadMenu();
    const fresh = emptyChapterSummaryUiState();
    fresh.bookUrl = book.id;
    fresh.chapterIndex = chapterIndex;
    fresh.chapterTitle = this.host.displayChapterTitle;
    fresh.reasoningLevel = this.host.getChapterSummaryState().reasoningLevel;
    fresh.isLoading = true;
    this.host.setChapterSummaryState(fresh);
    this.host.setChapterSummaryVisible(true);
    await this.generateChapterSummary(book.id, chapterIndex);
  }

  /** 上游 `retryChapterSummary()`：清结果/思考/耗时/错误，再原书原章重跑。 */
  async retryChapterSummary(): Promise<void> {
    const state = this.host.getChapterSummaryState();
    if (state.bookUrl.length === 0 || state.chapterIndex < 0) {
      return;
    }
    const next = this.copyChapterSummaryState(state);
    next.isLoading = true;
    next.summary = '';
    next.reasoningText = '';
    next.thinkingDuration = 0;
    next.errorMessage = '';
    this.host.setChapterSummaryState(next);
    await this.generateChapterSummary(state.bookUrl, state.chapterIndex);
  }

  /**
   * 上游 `generateChapterSummary(bookUrl, chapterIndex)`。
   *
   * 本地无 `AiTaskManager` 的变更订阅：上游的 `start + observeTask.collect` 合并为
   * `executeStream` 一边收流一边写状态（与 `CleanSelectedTextUseCase` 同一范式）。
   * 过期回调用 generation 计数丢弃，等价于上游的 `isCurrentChapterSummary` + job.cancel。
   */
  private async generateChapterSummary(bookUrl: string, chapterIndex: number): Promise<void> {
    const generation = ++this.chapterSummaryGeneration;
    const context = this.host.getHostContext();
    const book = this.host.book;
    if (book === undefined || book === null || book.id !== bookUrl || context === undefined) {
      this.updateChapterSummaryError(bookUrl, chapterIndex, Strings.get('ai_chapter_changed'));
      return;
    }
    let chapters: BookChapter[] = [];
    try {
      // chapters 表以完整路径（books.bookUrl → Book.contentPath）为关联键；
      // book.id 只是「文件名去扩展名」的短 id，用它查必然得到空列表（面板报「无章节」）。
      // 上游对应物是 host.findChapter(book.bookUrl, chapterIndex)，用的是完整 bookUrl。
      chapters = await appContainer().book.getChapterList(context, book.contentPath ?? book.id);
    } catch (_) {
      chapters = [];
    }
    let chapter: BookChapter | undefined = undefined;
    for (let index = 0; index < chapters.length; index++) {
      if (chapters[index].index === chapterIndex) {
        chapter = chapters[index];
        break;
      }
    }
    if (chapter === undefined) {
      this.updateChapterSummaryError(bookUrl, chapterIndex, Strings.get('no_chapter'));
      return;
    }
    let content = '';
    try {
      content = await appContainer().book.readChapter(book, chapter.title, chapterIndex, undefined, chapters);
    } catch (_) {
      content = '';
    }
    if (content.trim().length === 0) {
      this.updateChapterSummaryError(bookUrl, chapterIndex,
        Strings.get('ai_chapter_content_unavailable'));
      return;
    }
    const startAt = Date.now();
    const useCase = new GenerateChapterSummaryUseCase();
    try {
      await useCase.executeStream(context, book, chapter, {
        onContent: (text: string) => {
          if (!this.isCurrentChapterSummary(bookUrl, chapterIndex, generation)) {
            return;
          }
          const current = this.host.getChapterSummaryState();
          const next = this.copyChapterSummaryState(current);
          next.isLoading = true;
          next.summary = current.summary + text;
          next.errorMessage = '';
          this.host.setChapterSummaryState(next);
        },
        onReasoning: (text: string) => {
          if (!this.isCurrentChapterSummary(bookUrl, chapterIndex, generation)) {
            return;
          }
          const next = this.copyChapterSummaryState(this.host.getChapterSummaryState());
          next.reasoningText += text;
          next.thinkingDuration = Date.now() - startAt;
          this.host.setChapterSummaryState(next);
        },
        onDone: (event: ChapterSummaryEvent) => {
          if (!this.isCurrentChapterSummary(bookUrl, chapterIndex, generation)) {
            return;
          }
          const next = this.copyChapterSummaryState(this.host.getChapterSummaryState());
          next.isLoading = false;
          next.thinkingDuration = Date.now() - startAt;
          next.errorMessage = '';
          if (event.kind === CHAPTER_SUMMARY_DONE) {
            next.summary = event.text;
            if (event.reasoning !== undefined) {
              next.reasoningText = event.reasoning;
            }
          }
          this.host.setChapterSummaryState(next);
        }
      }, content, undefined, this.host.getChapterSummaryState().reasoningLevel);
    } catch (error) {
      if (!this.isCurrentChapterSummary(bookUrl, chapterIndex, generation)) {
        return;
      }
      const next = this.copyChapterSummaryState(this.host.getChapterSummaryState());
      next.isLoading = false;
      next.thinkingDuration = Date.now() - startAt;
      next.errorMessage = aiErrorMessage(error);
      this.host.setChapterSummaryState(next);
    }
  }

  /** 上游 `isCurrentChapterSummary()` + generation 计数：面板关了或书/章变了都不接收旧回调。 */
  private isCurrentChapterSummary(bookUrl: string, chapterIndex: number, generation: number): boolean {
    const state = this.host.getChapterSummaryState();
    return this.host.getChapterSummaryVisible() &&
      generation === this.chapterSummaryGeneration &&
      state.bookUrl === bookUrl && state.chapterIndex === chapterIndex;
  }

  /** 上游 `updateChapterSummaryError()`：非当前面板的结果直接丢弃。 */
  private updateChapterSummaryError(bookUrl: string, chapterIndex: number, message: string): void {
    if (!this.host.getChapterSummaryVisible() ||
      this.host.getChapterSummaryState().bookUrl !== bookUrl ||
      this.host.getChapterSummaryState().chapterIndex !== chapterIndex) {
      return;
    }
    const next = this.copyChapterSummaryState(this.host.getChapterSummaryState());
    next.isLoading = false;
    next.errorMessage = message;
    this.host.setChapterSummaryState(next);
  }

  /** 上游 `setChapterSummaryReasoningLevel()`。 */
  setChapterSummaryReasoningLevel(level: string): void {
    const next = this.copyChapterSummaryState(this.host.getChapterSummaryState());
    next.reasoningLevel = level;
    this.host.setChapterSummaryState(next);
  }

  /** 上游 `onSheetDismissed(ChapterSummary)`：取消在途任务并清空子状态。 */
  closeChapterSummary(): void {
    this.chapterSummaryGeneration++;
    this.host.setChapterSummaryVisible(false);
    this.host.setChapterSummaryState(emptyChapterSummaryUiState());
  }

  /** 章节梗概状态的显式拷贝（ArkTS 名义类型，逐字段赋值）。 */
  copyChapterSummaryState(source: ChapterSummaryUiState): ChapterSummaryUiState {
    return {
      bookUrl: source.bookUrl,
      chapterIndex: source.chapterIndex,
      chapterTitle: source.chapterTitle,
      reasoningLevel: source.reasoningLevel,
      isLoading: source.isLoading,
      summary: source.summary,
      reasoningText: source.reasoningText,
      thinkingDuration: source.thinkingDuration,
      errorMessage: source.errorMessage
    };
  }

  /**
   * 上游 `openAiCurrentChapterRewrite()`：取整章有效正文 trim，空则 toast，否则按整章打开改写面板。
   * 本地取 `localSemanticContent`（未过替换规则，与梗概的正文口径一致）。
   */
  async openAiCurrentChapterRewrite(): Promise<void> {
    const text = this.host.localSemanticContent.trim();
    if (text.length === 0) {
      this.host.showAiToast(Strings.get('ai_chapter_content_unavailable'));
      return;
    }
    await this.openAiTextRewrite(text, 0);
  }

  /**
   * 上游 `openAiTextRewrite(text, chapterIndex, chapterPosition)`（suspend）：
   * 还要取章节标题、装载改写预设、按选区指纹查历史。
   * `text` / `chapterPosition` 仅在整章改写链路显式传入；划词链路继续取选区与插入点。
   */
  async openAiTextRewrite(text?: string, chapterPosition?: number): Promise<void> {
    const rewriteText = text !== undefined ? text : this.host.currentSelectionText();
    if (rewriteText.trim().length === 0) {
      this.host.showAiToast('请先选择需要改写的文字');
      return;
    }
    const context = this.host.getHostContext();
    if (context === undefined) {
      this.host.showAiToast('无法读取当前章节正文');
      return;
    }
    const chapterIndex = this.host.readerChapterIndex();
    const position = chapterPosition !== undefined ? chapterPosition : Math.max(0, this.host.getPendingMarkingStart());
    const selection = buildSelectionContext(this.host.localSemanticContent, rewriteText, position);
    let chapterTitle = this.host.displayChapterTitle;
    try {
      const chapters = await appContainer().book.getChapterList(context,
        this.host.book.contentPath ?? this.host.book.id);
      for (let index = 0; index < chapters.length; index++) {
        if (chapters[index].index === chapterIndex) {
          chapterTitle = chapters[index].title;
          break;
        }
      }
    } catch (_) {
      chapterTitle = this.host.displayChapterTitle;
    }
    const presets = await loadAiRewritePresets(context);
    const previous = this.host.getAiTextRewriteState();
    let selectedPresetId = '';
    for (let index = 0; index < presets.length; index++) {
      if (presets[index].id === previous.selectedPresetId) {
        selectedPresetId = presets[index].id;
        break;
      }
    }
    if (selectedPresetId.length === 0 && presets.length > 0) {
      selectedPresetId = presets[0].id;
    }
    const sourceContentHash = buildAiRewriteSourceContentHash(rewriteText, this.host.paragraphIndent);
    const request: PendingAiTextRewriteRequest = {
      bookUrl: this.host.book.id,
      chapterIndex: chapterIndex,
      chapterTitle: chapterTitle,
      chapterPosition: position,
      originalText: rewriteText,
      contextBefore: selection.contextBefore,
      contextAfter: selection.contextAfter,
      sourceContentHash: sourceContentHash
    };
    // 上游 `isSameRewriteTarget`：书 + 章 + 原文三者全同才复用旧状态（保留已生成结果与历史）。
    const same = previous.bookUrl === request.bookUrl &&
      previous.chapterIndex === request.chapterIndex &&
      previous.originalText === request.originalText;
    this.pendingAiTextRewriteRequest = request;
    if (same) {
      const kept = this.copyAiTextRewriteState(previous);
      kept.chapterTitle = chapterTitle;
      kept.presets = presets;
      kept.selectedPresetId = selectedPresetId;
      this.host.setAiTextRewriteState(kept);
    } else {
      const fresh = emptyAiTextRewriteState();
      fresh.bookUrl = request.bookUrl;
      fresh.chapterIndex = request.chapterIndex;
      fresh.chapterTitle = chapterTitle;
      fresh.reasoningLevel = previous.reasoningLevel;
      fresh.originalText = rewriteText;
      fresh.presets = presets;
      fresh.selectedPresetId = selectedPresetId;
      fresh.temporaryInstruction = previous.temporaryInstruction;
      this.host.setAiTextRewriteState(fresh);
    }
    this.host.setAiTextRewriteVisible(true);
    await this.loadAiTextRewriteHistory(request, !same);
  }

  /** 上游 `loadAiRewriteHistory(request, selectLatest)`。 */
  private async loadAiTextRewriteHistory(request: PendingAiTextRewriteRequest, selectLatest: boolean): Promise<void> {
    const context = this.host.getHostContext();
    if (context === undefined) {
      return;
    }
    let rows: AiArtifact[] = [];
    try {
      rows = await appContainer().ai.queryArtifactsByContentHash(
        context, request.bookUrl, AI_TASK_REWRITE_TEXT, request.chapterIndex, request.sourceContentHash, 20
      );
    } catch (_) {
      rows = [];
    }
    const history: AiRewriteHistoryUi[] = [];
    for (let index = 0; index < rows.length; index++) {
      const output = rows[index].output ?? '';
      if (output.trim().length === 0) {
        continue;
      }
      const item: AiRewriteHistoryUi = {
        artifactId: rows[index].id,
        text: output,
        timeText: this.formatAiRewriteHistoryTime(rows[index].updatedAt)
      };
      history.push(item);
    }
    const current = this.host.getAiTextRewriteState();
    const pending = this.pendingAiTextRewriteRequest;
    // 上游：书 / 章 / 原文任一变了就丢弃这次结果。
    if (pending === undefined || pending.bookUrl !== current.bookUrl ||
      pending.chapterIndex !== current.chapterIndex || pending.originalText !== current.originalText) {
      return;
    }
    const next = this.copyAiTextRewriteState(current);
    next.history = history;
    if (selectLatest && !next.isLoading && next.rewrittenText.length === 0 && history.length > 0) {
      next.rewrittenText = history[0].text;
    }
    this.host.setAiTextRewriteState(next);
  }

  /** 上游 `formatAiRewriteHistoryTime(ts)`：日期 + 时间。 */
  private formatAiRewriteHistoryTime(timestamp: number): string {
    const date = new Date(timestamp);
    const pad = (value: number): string => value < 10 ? '0' + value : '' + value;
    return date.getFullYear() + '-' + pad(date.getMonth() + 1) + '-' + pad(date.getDate()) +
      ' ' + pad(date.getHours()) + ':' + pad(date.getMinutes());
  }

  /** 上游 `generateSelectedAiTextRewrite()`。 */
  async generateSelectedAiTextRewrite(): Promise<void> {
    const state = this.host.getAiTextRewriteState();
    let preset: AiRewritePresetUi | undefined = undefined;
    for (let index = 0; index < state.presets.length; index++) {
      if (state.presets[index].id === state.selectedPresetId) {
        preset = state.presets[index];
        break;
      }
    }
    if (preset === undefined) {
      const next = this.copyAiTextRewriteState(state);
      next.errorMessage = Strings.get('ai_rewrite_no_preset');
      this.host.setAiTextRewriteState(next);
      return;
    }
    const request = this.pendingAiTextRewriteRequest;
    if (request === undefined) {
      return;
    }
    await this.runAiTextRewrite(request, preset, state.temporaryInstruction);
  }

  /** 上游 `retryAiTextRewrite()`：先清空结果再重跑。 */
  async retryAiTextRewrite(): Promise<void> {
    const cleared = this.copyAiTextRewriteState(this.host.getAiTextRewriteState());
    cleared.isLoading = false;
    cleared.rewrittenText = '';
    cleared.reasoningText = '';
    cleared.thinkingDuration = 0;
    cleared.referenceCount = 0;
    cleared.errorMessage = '';
    this.host.setAiTextRewriteState(cleared);
    await this.generateSelectedAiTextRewrite();
  }

  /**
   * 上游 `generateAiTextRewrite(request, preset, temporaryInstruction)`。
   * 参考章节只读本地已缓存正文 —— 上游 `BookHelp.getContent` 同样不触网。
   */
  private async runAiTextRewrite(
    request: PendingAiTextRewriteRequest, preset: AiRewritePresetUi, temporaryInstruction: string
  ): Promise<void> {
    const context = this.host.getHostContext();
    if (context === undefined) {
      const next = this.copyAiTextRewriteState(this.host.getAiTextRewriteState());
      next.errorMessage = '无法读取当前章节正文';
      this.host.setAiTextRewriteState(next);
      return;
    }
    const cleared = this.copyAiTextRewriteState(this.host.getAiTextRewriteState());
    cleared.isLoading = true;
    cleared.rewrittenText = '';
    cleared.reasoningText = '';
    cleared.thinkingDuration = 0;
    cleared.referenceCount = 0;
    cleared.errorMessage = '';
    this.host.setAiTextRewriteState(cleared);
    this.aiTextRewriteStartAt = Date.now();
    const referenceContext = await this.buildAiRewriteReference(request);
    let streamed = '';
    try {
      const result = await AiTextFactoryUseCase.executeStream(context, {
        bookUrl: request.bookUrl,
        chapterIndex: request.chapterIndex,
        chapterTitle: request.chapterTitle,
        inputText: request.originalText,
        taskType: AI_TASK_REWRITE_TEXT,
        userInstruction: buildAiRewriteInstruction(preset.instruction, temporaryInstruction),
        referenceText: referenceContext.text,
        maxCharsPerChunk: 0,
        skipCache: true,
        artifactContentHash: request.sourceContentHash,
        reasoningLevel: this.host.getAiTextRewriteState().reasoningLevel
      }, {
        onContent: (chunk: string) => {
          streamed += chunk;
          const next = this.copyAiTextRewriteState(this.host.getAiTextRewriteState());
          next.isLoading = true;
          next.rewrittenText = streamed;
          next.referenceCount = referenceContext.count;
          next.thinkingDuration = Date.now() - this.aiTextRewriteStartAt;
          this.host.setAiTextRewriteState(next);
        },
        onReasoning: (chunk: string) => {
          const next = this.copyAiTextRewriteState(this.host.getAiTextRewriteState());
          next.isLoading = true;
          next.reasoningText = next.reasoningText + chunk;
          next.thinkingDuration = Date.now() - this.aiTextRewriteStartAt;
          this.host.setAiTextRewriteState(next);
        }
      });
      const done = this.copyAiTextRewriteState(this.host.getAiTextRewriteState());
      done.isLoading = false;
      done.rewrittenText = result.output;
      done.reasoningText = result.reasoning;
      done.referenceCount = referenceContext.count;
      done.thinkingDuration = Date.now() - this.aiTextRewriteStartAt;
      this.host.setAiTextRewriteState(done);
      await this.loadAiTextRewriteHistory(request, false);
    } catch (error) {
      const failed = this.copyAiTextRewriteState(this.host.getAiTextRewriteState());
      failed.isLoading = false;
      failed.errorMessage = aiErrorMessage(error as Object);
      failed.referenceCount = referenceContext.count;
      failed.thinkingDuration = Date.now() - this.aiTextRewriteStartAt;
      this.host.setAiTextRewriteState(failed);
    }
  }

  /**
   * 上游 `buildAiRewriteReferenceContext(request)` 的取数部分：
   * 按章距由近到远，只读已缓存正文，凑够上限就停。
   */
  private async buildAiRewriteReference(request: PendingAiTextRewriteRequest): Promise<AiRewriteReferenceContext> {
    const context = this.host.getHostContext();
    if (context === undefined) {
      return emptyAiRewriteReferenceContext();
    }
    let chapters: BookChapter[] = [];
    try {
      // 与章节总结同源：chapters 表按完整路径关联，request.bookUrl 是短 id，不能作查询键。
      chapters = await appContainer().book.getChapterList(context,
        this.host.book.contentPath ?? this.host.book.id);
    } catch (_) {
      return emptyAiRewriteReferenceContext();
    }
    const ordered = chapters.slice();
    ordered.sort((left: BookChapter, right: BookChapter): number => {
      const leftDistance = Math.abs(left.index - request.chapterIndex);
      const rightDistance = Math.abs(right.index - request.chapterIndex);
      if (leftDistance !== rightDistance) {
        return leftDistance - rightDistance;
      }
      return left.index - right.index;
    });
    const scan: AiReferenceChapter[] = [];
    for (let index = 0; index < ordered.length && scan.length < 80; index++) {
      const chapter = ordered[index];
      if (chapter.index === request.chapterIndex) {
        continue;
      }
      // 上游 `BookHelp.getContent` 只读本地缓存；本地先判缓存，避免在线阅读触网。
      if (!appContainer().book.isChapterCached(this.host.book, chapter)) {
        continue;
      }
      try {
        const content = await appContainer().book.readChapter(this.host.book, chapter.title, chapter.index);
        if (content.length === 0) {
          continue;
        }
        const entry: AiReferenceChapter = {
          chapterIndex: chapter.index,
          chapterTitle: chapter.title,
          content: content
        };
        scan.push(entry);
      } catch (_) {
        continue;
      }
    }
    return buildAiRewriteReferenceContext(request.originalText, request.chapterIndex, scan);
  }

  /** 上游 `confirmAiTextRewrite()`：保存成 KIND_AI_REWRITE 的正文处理。 */
  async confirmAiTextRewrite(): Promise<void> {
    const state = this.host.getAiTextRewriteState();
    if (state.isLoading || state.isApplying || state.errorMessage.length > 0) {
      return;
    }
    const request = this.pendingAiTextRewriteRequest;
    if (request === undefined) {
      return;
    }
    if (request.bookUrl !== this.host.book.id || request.chapterIndex !== this.host.readerChapterIndex()) {
      const next = this.copyAiTextRewriteState(state);
      next.errorMessage = Strings.get('ai_chapter_changed');
      this.host.setAiTextRewriteState(next);
      return;
    }
    const pattern = normalizeAiReplacementText(state.originalText, this.host.paragraphIndent);
    const replacement = normalizeAiReplacementText(state.rewrittenText, this.host.paragraphIndent);
    if (pattern.length === 0) {
      const next = this.copyAiTextRewriteState(state);
      next.errorMessage = '请先选择需要改写的文字。';
      this.host.setAiTextRewriteState(next);
      return;
    }
    if (replacement.length === 0) {
      const next = this.copyAiTextRewriteState(state);
      next.errorMessage = Strings.get('ai_rewrite_empty_result');
      this.host.setAiTextRewriteState(next);
      return;
    }
    if (pattern === replacement) {
      const next = this.copyAiTextRewriteState(state);
      next.errorMessage = Strings.get('ai_text_clean_no_change');
      this.host.setAiTextRewriteState(next);
      return;
    }
    const applying = this.copyAiTextRewriteState(state);
    applying.isApplying = true;
    this.host.setAiTextRewriteState(applying);
    const saved = await this.saveAiTextReplacement(
      request.bookUrl, request.chapterIndex, request.chapterPosition,
      pattern, request.contextBefore, request.contextAfter, replacement,
      CONTENT_PROCESS_KIND_AI_REWRITE
    );
    if (!saved) {
      const back = this.copyAiTextRewriteState(this.host.getAiTextRewriteState());
      back.isApplying = false;
      this.host.setAiTextRewriteState(back);
      return;
    }
    this.pendingAiTextRewriteRequest = undefined;
    this.host.setAiTextRewriteVisible(false);
    this.host.setAiTextRewriteState(emptyAiTextRewriteState());
    this.host.showAiToast(Strings.get('ai_text_rewrite_saved'));
  }

  /**
   * 上游 `SaveBookContentProcessUseCase.saveReplacement(...)`：
   * 归一化后的选区作文本锚点，替换文本作动作，落一条正文处理记录。
   * 返回 false 表示保存失败（调用方负责把 isApplying 复位）。
   */
  private async saveAiTextReplacement(
    bookUrl: string, chapterIndex: number, chapterPosition: number,
    selectedText: string, contextBefore: string, contextAfter: string,
    replacementText: string, kind: string
  ): Promise<boolean> {
    const context = this.host.getHostContext();
    if (context === undefined) {
      return false;
    }
    if (selectedText.length === 0 || selectedText === replacementText) {
      return false;
    }
    const anchor: TextProcessAnchor = {
      chapterIndex: chapterIndex,
      chapterPosition: chapterPosition,
      selectedText: selectedText,
      contextBefore: contextBefore,
      contextAfter: contextAfter,
      normalizedTextHash: md5Hex32(selectedText)
    };
    const action: TextProcessAction = {
      type: replacementText.length === 0 ? 'delete' : 'replace',
      replacement: replacementText.length === 0 ? null : replacementText,
      text: null
    };
    const existing = appContainer().bookContentProcess.getForChapter(bookUrl, chapterIndex);
    let maxOrder = 0;
    for (let index = 0; index < existing.length; index++) {
      if (existing[index].sortOrder > maxOrder) {
        maxOrder = existing[index].sortOrder;
      }
    }
    const now = Date.now();
    const process: BookContentProcess = {
      id: 'ai_' + now + '_' + Math.floor(Math.random() * 1000000),
      bookUrl: bookUrl,
      chapterIndex: chapterIndex,
      kind: kind,
      stage: CONTENT_PROCESS_STAGE_CONTENT,
      target: CONTENT_PROCESS_TARGET_SELECTION,
      anchorJson: JSON.stringify(anchor),
      actionJson: JSON.stringify(action),
      styleJson: null,
      source: CONTENT_PROCESS_SOURCE_AI,
      aiArtifactId: null,
      sourceContentHash: null,
      enabled: true,
      sortOrder: maxOrder + 1,
      status: CONTENT_PROCESS_STATUS_ACTIVE,
      schemaVersion: 1,
      createdAt: now,
      updatedAt: now
    };
    try {
      await appContainer().bookContentProcess.upsert(context, process);
    } catch (error) {
      this.host.showAiToast('正文处理保存失败：' + aiErrorMessage(error as Object));
      return false;
    }
    // 上游 `host.reloadChapterAfterContentProcessChanged(bookUrl, chapterIndex)`：
    // 正文处理会改变正文，必须重排。本地重排入口是 `onReaderContentChanged` 那条链，
    // 这里先刷新处理表再让宿主重读本章。
    await this.host.reloadContentProcesses();
    this.host.onContentProcessToggle(process.id, true);
    this.host.repaintReaderCanvas();
    return true;
  }

  /** 上游 `openAiRewritePresetConfig()`。 */
  async openAiRewritePresetConfig(): Promise<void> {
    const context = this.host.getHostContext();
    if (context === undefined) {
      return;
    }
    const presets = await loadAiRewritePresets(context);
    const state = emptyAiRewritePresetConfigState();
    state.presets = presets;
    state.editing = false;
    this.host.setAiRewritePresetConfigState(state);
    this.host.setAiRewritePresetConfigVisible(true);
  }

  /** 上游 `closeAiRewritePresetConfig()`：有改写请求时回到改写面板，否则全关。 */
  closeAiRewritePresetConfig(): void {
    this.host.setAiRewritePresetConfigVisible(false);
    this.host.setAiRewritePresetConfigState(emptyAiRewritePresetConfigState());
    this.host.setAiTextRewriteVisible(this.pendingAiTextRewriteRequest !== undefined);
  }

  /** 上游 `startAddAiRewritePreset()`。 */
  startAddAiRewritePreset(): void {
    const next = this.copyAiRewritePresetConfigState(this.host.getAiRewritePresetConfigState());
    next.editing = true;
    next.editingPresetId = undefined;
    next.editingName = '';
    next.editingInstruction = '';
    next.errorMessage = '';
    this.host.setAiRewritePresetConfigState(next);
  }

  /** 上游 `startEditAiRewritePreset(preset)`。 */
  startEditAiRewritePreset(preset: AiRewritePresetUi): void {
    const next = this.copyAiRewritePresetConfigState(this.host.getAiRewritePresetConfigState());
    next.editing = true;
    next.editingPresetId = preset.id;
    next.editingName = preset.name;
    next.editingInstruction = preset.instruction;
    next.errorMessage = '';
    this.host.setAiRewritePresetConfigState(next);
  }

  /** 上游 `saveAiRewritePreset()`：名称为空报错；同 id 覆盖，否则新增。 */
  async saveAiRewritePreset(): Promise<void> {
    const context = this.host.getHostContext();
    if (context === undefined) {
      return;
    }
    const state = this.host.getAiRewritePresetConfigState();
    const name = state.editingName.trim();
    const instruction = state.editingInstruction.trim();
    if (name.length === 0) {
      const next = this.copyAiRewritePresetConfigState(state);
      next.errorMessage = '请填写名称。';
      this.host.setAiRewritePresetConfigState(next);
      return;
    }
    if (instruction.length === 0) {
      const next = this.copyAiRewritePresetConfigState(state);
      next.errorMessage = '请填写改写要求。';
      this.host.setAiRewritePresetConfigState(next);
      return;
    }
    const now = Date.now();
    const editingId = state.editingPresetId;
    const preset: AiPromptPreset = {
      id: editingId === undefined ? 'custom_' + now : editingId,
      taskType: AI_TASK_REWRITE_TEXT,
      name: name,
      instruction: instruction,
      enabled: true,
      builtIn: editingId === undefined ? false : editingId.startsWith('default_'),
      sortNumber: state.presets.length,
      createdAt: now,
      updatedAt: now
    };
    try {
      await appContainer().ai.savePromptPreset(context, preset);
    } catch (error) {
      const next = this.copyAiRewritePresetConfigState(state);
      next.errorMessage = '保存失败：' + aiErrorMessage(error as Object);
      this.host.setAiRewritePresetConfigState(next);
      return;
    }
    await this.reloadAiRewritePresets();
    this.syncAiTextRewritePresets();
  }

  /** 上游 `requestDeleteAiRewritePreset(preset)` / `dismissDeleteAiRewritePreset()`。 */
  requestDeleteAiRewritePreset(preset: AiRewritePresetUi): void {
    const next = this.copyAiRewritePresetConfigState(this.host.getAiRewritePresetConfigState());
    next.deletePreset = preset;
    this.host.setAiRewritePresetConfigState(next);
  }

  dismissDeleteAiRewritePreset(): void {
    const next = this.copyAiRewritePresetConfigState(this.host.getAiRewritePresetConfigState());
    next.deletePreset = undefined;
    this.host.setAiRewritePresetConfigState(next);
  }

  /** 上游 `deleteAiRewritePreset()`。 */
  async deleteAiRewritePreset(): Promise<void> {
    const context = this.host.getHostContext();
    if (context === undefined) {
      return;
    }
    const state = this.host.getAiRewritePresetConfigState();
    const preset = state.deletePreset;
    if (preset === undefined) {
      return;
    }
    try {
      await appContainer().ai.deletePromptPreset(context, preset.id);
    } catch (error) {
      const next = this.copyAiRewritePresetConfigState(state);
      next.errorMessage = '删除失败：' + aiErrorMessage(error as Object);
      next.deletePreset = undefined;
      this.host.setAiRewritePresetConfigState(next);
      return;
    }
    this.dismissDeleteAiRewritePreset();
    await this.reloadAiRewritePresets();
    this.syncAiTextRewritePresets();
  }

  /** 重读预设列表并回填到配置面板。 */
  async reloadAiRewritePresets(): Promise<void> {
    const context = this.host.getHostContext();
    if (context === undefined) {
      return;
    }
    const presets = await loadAiRewritePresets(context);
    const next = this.copyAiRewritePresetConfigState(this.host.getAiRewritePresetConfigState());
    next.presets = presets;
    next.editing = false;
    next.editingPresetId = undefined;
    next.editingName = '';
    next.editingInstruction = '';
    next.errorMessage = '';
    this.host.setAiRewritePresetConfigState(next);
  }

  /** 预设增删后同步改写面板：选中的那条没了就退回第一条。 */
  syncAiTextRewritePresets(): void {
    const presets = this.host.getAiRewritePresetConfigState().presets;
    const current = this.host.getAiTextRewriteState();
    let selected = '';
    for (let index = 0; index < presets.length; index++) {
      if (presets[index].id === current.selectedPresetId) {
        selected = presets[index].id;
        break;
      }
    }
    if (selected.length === 0 && presets.length > 0) {
      selected = presets[0].id;
    }
    const next = this.copyAiTextRewriteState(current);
    next.presets = presets;
    next.selectedPresetId = selected;
    this.host.setAiTextRewriteState(next);
  }

  /** 改写面板的推理档位切换。 */
  setAiTextRewriteReasoningLevel(level: string): void {
    const next = this.copyAiTextRewriteState(this.host.getAiTextRewriteState());
    next.reasoningLevel = level;
    this.host.setAiTextRewriteState(next);
  }

  /** 净化面板的推理档位切换。 */
  setAiTextCleanReasoningLevel(level: string): void {
    const next = this.copyAiTextCleanState(this.host.getAiTextCleanState());
    next.reasoningLevel = level;
    this.host.setAiTextCleanState(next);
  }

  /** 关净化面板；上游 `setActiveSheet(null)` 同时清掉挂起请求。 */
  closeAiTextClean(): void {
    this.host.setAiTextCleanVisible(false);
    this.pendingAiTextCleanRequest = undefined;
    this.host.setAiTextCleanState(emptyAiTextCleanState());
  }

  /** 关改写面板。挂起请求保留，上游 `closeAiRewritePresetConfig` 还要靠它判断回退目标。 */
  closeAiTextRewrite(): void {
    this.host.setAiTextRewriteVisible(false);
  }

  /** 三个状态对象的显式拷贝：ArkTS 不做结构共享，逐字段抄一遍再改，避免直接改 @State 引用。 */
  copyAiTextCleanState(source: AiTextCleanUiState): AiTextCleanUiState {
    const next: AiTextCleanUiState = {
      bookUrl: source.bookUrl,
      chapterIndex: source.chapterIndex,
      chapterTitle: source.chapterTitle,
      reasoningLevel: source.reasoningLevel,
      isLoading: source.isLoading,
      isApplying: source.isApplying,
      originalText: source.originalText,
      replacementText: source.replacementText,
      streamingText: source.streamingText,
      reasoningText: source.reasoningText,
      thinkingDuration: source.thinkingDuration,
      errorMessage: source.errorMessage
    };
    return next;
  }

  private withAiTextCleanError(source: AiTextCleanUiState, message: string): AiTextCleanUiState {
    const next = this.copyAiTextCleanState(source);
    next.isLoading = false;
    next.errorMessage = message;
    return next;
  }

  copyAiTextRewriteState(source: AiTextRewriteUiState): AiTextRewriteUiState {
    const next: AiTextRewriteUiState = {
      bookUrl: source.bookUrl,
      chapterIndex: source.chapterIndex,
      chapterTitle: source.chapterTitle,
      reasoningLevel: source.reasoningLevel,
      isLoading: source.isLoading,
      isApplying: source.isApplying,
      originalText: source.originalText,
      rewrittenText: source.rewrittenText,
      reasoningText: source.reasoningText,
      thinkingDuration: source.thinkingDuration,
      selectedPresetId: source.selectedPresetId,
      presets: source.presets,
      temporaryInstruction: source.temporaryInstruction,
      history: source.history,
      referenceCount: source.referenceCount,
      errorMessage: source.errorMessage
    };
    return next;
  }

  copyAiRewritePresetConfigState(source: AiRewritePresetConfigUiState): AiRewritePresetConfigUiState {
    const next: AiRewritePresetConfigUiState = {
      presets: source.presets,
      editing: source.editing,
      editingPresetId: source.editingPresetId,
      editingName: source.editingName,
      editingInstruction: source.editingInstruction,
      deletePreset: source.deletePreset,
      errorMessage: source.errorMessage
    };
    return next;
  }

  /** 改写要求名称输入。 */
  setAiRewritePresetName(name: string): void {
    const next = this.copyAiRewritePresetConfigState(this.host.getAiRewritePresetConfigState());
    next.editingName = name;
    this.host.setAiRewritePresetConfigState(next);
  }

  /** 改写要求正文输入。 */
  setAiRewritePresetInstruction(instruction: string): void {
    const next = this.copyAiRewritePresetConfigState(this.host.getAiRewritePresetConfigState());
    next.editingInstruction = instruction;
    this.host.setAiRewritePresetConfigState(next);
  }

  /** 取消编辑：上游 `CancelAiRewritePresetEdit` 只退出编辑态，不删数据。 */
  cancelAiRewritePresetEdit(): void {
    const next = this.copyAiRewritePresetConfigState(this.host.getAiRewritePresetConfigState());
    next.editing = false;
    next.editingPresetId = undefined;
    next.editingName = '';
    next.editingInstruction = '';
    next.errorMessage = '';
    this.host.setAiRewritePresetConfigState(next);
  }
}
