/**
 * 阅读页 AI 净化 / AI 改写两套状态与请求模型。
 *
 * 逐条对齐上游：
 * - `ui/book/read/ReadAiContract.kt:37-50` 的 `AiTextCleanUiState`
 * - `ui/book/read/ReadAiContract.kt:66-83` 的 `AiTextRewriteUiState`
 * - `ui/book/read/ReadAiContract.kt:53-57` 的 `AiRewritePresetUi`
 * - `ui/book/read/ReadAiContract.kt:60-64` 的 `AiRewriteHistoryUi`
 * - `ui/book/read/ReadAiContract.kt` 的 `AiRewritePresetConfigUiState`
 * - `ui/book/read/ReadAiDelegate.kt` 的 `PendingAiTextCleanRequest` / `PendingAiTextRewriteRequest`
 * - `domain/model/ContentChunker.kt` 的 `TextChunk`
 *
 * 上游用 Kotlin 可空类型与 data class copy；本地一律用显式 undefined 与整对象重建，
 * 因为 ArkTS 的 @State 只对顶层赋值触发刷新，逐字段 copy 反而容易漏。
 */

import { AI_REASONING_AUTO } from './AiGeneration';

/** 上游 `AiTextCleanUiState`。 */
export interface AiTextCleanUiState {
  bookUrl: string;
  chapterIndex: number;
  chapterTitle: string;
  reasoningLevel: string;
  isLoading: boolean;
  isApplying: boolean;
  originalText: string;
  replacementText: string;
  streamingText: string;
  reasoningText: string;
  thinkingDuration: number;
  errorMessage: string;
}

/** 上游 `AiTextRewriteUiState`。 */
export interface AiTextRewriteUiState {
  bookUrl: string;
  chapterIndex: number;
  chapterTitle: string;
  reasoningLevel: string;
  isLoading: boolean;
  isApplying: boolean;
  originalText: string;
  rewrittenText: string;
  reasoningText: string;
  thinkingDuration: number;
  selectedPresetId: string;
  presets: AiRewritePresetUi[];
  temporaryInstruction: string;
  history: AiRewriteHistoryUi[];
  referenceCount: number;
  errorMessage: string;
}

/** 上游 `AiRewritePresetUi`。 */
export interface AiRewritePresetUi {
  id: string;
  name: string;
  instruction: string;
}

/** 上游 `AiRewriteHistoryUi`。 */
export interface AiRewriteHistoryUi {
  artifactId: string;
  text: string;
  timeText: string;
}

/** 上游 `AiRewritePresetConfigUiState`。 */
export interface AiRewritePresetConfigUiState {
  presets: AiRewritePresetUi[];
  editing: boolean;
  editingPresetId?: string;
  editingName: string;
  editingInstruction: string;
  deletePreset?: AiRewritePresetUi;
  errorMessage: string;
}

/** 上游 `ReadAiDelegate.kt` 的 `PendingAiTextCleanRequest`。 */
export interface PendingAiTextCleanRequest {
  bookUrl: string;
  chapterIndex: number;
  chapterTitle: string;
  chapterPosition: number;
  originalText: string;
  contextBefore: string;
  contextAfter: string;
}

/** 上游 `ReadAiDelegate.kt` 的 `PendingAiTextRewriteRequest`。 */
export interface PendingAiTextRewriteRequest {
  bookUrl: string;
  chapterIndex: number;
  chapterTitle: string;
  chapterPosition: number;
  originalText: string;
  sourceContentHash: string;
  contextBefore: string;
  contextAfter: string;
}

/** 上游 `ReadAiDelegate.kt` 的 `AiRewriteReferenceContext`。 */
export interface AiRewriteReferenceContext {
  text: string;
  count: number;
}

/** 上游 `ContentChunker.kt` 的 `TextChunk`。 */
export interface TextChunk {
  index: number;
  content: string;
  paragraphIndices: number[];
}

/** 上游 `AiTextCleanUiState()` 的默认值（`ReadAiContract.kt:37-50`）。 */
export function emptyAiTextCleanState(): AiTextCleanUiState {
  return {
    bookUrl: '',
    chapterIndex: -1,
    chapterTitle: '',
    reasoningLevel: AI_REASONING_AUTO,
    isLoading: false,
    isApplying: false,
    originalText: '',
    replacementText: '',
    streamingText: '',
    reasoningText: '',
    thinkingDuration: 0,
    errorMessage: ''
  };
}

/** 上游 `AiTextRewriteUiState()` 的默认值（`ReadAiContract.kt:66-83`；reasoningLevel 默认 OFF）。 */
export function emptyAiTextRewriteState(): AiTextRewriteUiState {
  return {
    bookUrl: '',
    chapterIndex: -1,
    chapterTitle: '',
    reasoningLevel: 'off',
    isLoading: false,
    isApplying: false,
    originalText: '',
    rewrittenText: '',
    reasoningText: '',
    thinkingDuration: 0,
    selectedPresetId: '',
    presets: [],
    temporaryInstruction: '',
    history: [],
    referenceCount: 0,
    errorMessage: ''
  };
}

/** 上游 `AiRewritePresetConfigUiState()` 的默认值。 */
export function emptyAiRewritePresetConfigState(): AiRewritePresetConfigUiState {
  return {
    presets: [],
    editing: false,
    editingPresetId: undefined,
    editingName: '',
    editingInstruction: '',
    deletePreset: undefined,
    errorMessage: ''
  };
}

/** 上游 `AiRewriteReferenceContext()` 的默认值（空参考）。 */
export function emptyAiRewriteReferenceContext(): AiRewriteReferenceContext {
  return { text: '', count: 0 };
}
