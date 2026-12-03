/**
 * 阅读页 AI 域契约（章节摘要 / 划词净化 / 划词重写 / 重写预设）。
 *
 * 上游 `ui/book/read/ReadAiContract.kt`（95 行）。
 *
 * 上游该文件只有状态类，没有 Intent / Effect（AI 动作由 `ReadAiDelegate` 直接驱动），
 * 所以这里也只承载状态，不凭空造 Intent。
 *
 * 净化 / 改写 / 预设三套状态在本地已存在（`model/AiReadTextModels.ets`，
 * 头注释即声明逐条对齐同一份上游契约），这里直接复用，不另造同形接口
 * ——ArkTS 是名义类型，两套同形接口不能互赋。本文件只补上游有、本地缺的
 * `ChapterSummaryUiState` 与最外层的 `ReadAiUiState` 容器。
 */
import {
  AiTextCleanUiState, AiTextRewriteUiState, AiRewritePresetConfigUiState,
  emptyAiTextCleanState, emptyAiTextRewriteState, emptyAiRewritePresetConfigState
} from '../../model/AiReadTextModels';
import { AI_REASONING_AUTO } from '../../model/AiGeneration';

/** 上游 `ReadAiContract.kt:23-34 ChapterSummaryUiState`。 */
export interface ChapterSummaryUiState {
  bookUrl: string;
  chapterIndex: number;
  chapterTitle: string;
  /** 上游 `AiReasoningLevel`；本地是字符串常量（见 `model/AiGeneration.ets`）。 */
  reasoningLevel: string;
  isLoading: boolean;
  summary: string;
  reasoningText: string;
  thinkingDuration: number;
  errorMessage: string;
}

export function emptyChapterSummaryUiState(): ChapterSummaryUiState {
  return {
    bookUrl: '',
    chapterIndex: -1,
    chapterTitle: '',
    reasoningLevel: AI_REASONING_AUTO,
    isLoading: false,
    summary: '',
    reasoningText: '',
    thinkingDuration: 0,
    errorMessage: ''
  };
}

/**
 * 上游 `ReadAiContract.kt:15-21 ReadAiUiState`。
 *
 * 上游注释点明的理由同样成立：AI 流式输出每秒刷新多次，若挂在阅读态上
 * 会让整个阅读状态反复重建，所以单独成域。
 */
export interface ReadAiUiState {
  chapterSummary: ChapterSummaryUiState;
  aiTextClean: AiTextCleanUiState;
  aiTextRewrite: AiTextRewriteUiState;
  aiRewritePresetConfig: AiRewritePresetConfigUiState;
}

export function emptyReadAiUiState(): ReadAiUiState {
  return {
    chapterSummary: emptyChapterSummaryUiState(),
    aiTextClean: emptyAiTextCleanState(),
    aiTextRewrite: emptyAiTextRewriteState(),
    aiRewritePresetConfig: emptyAiRewritePresetConfigState()
  };
}
