/**
 * 由上游 `app/src/main/java/io/legado/app/model/cache/CacheDownloadModels.kt` 逐条转换。
 *
 * 落位对齐上游：上游这份模型在 `model/cache/`，不在 `domain/model/`，
 * `BookCacheDownloadGateway.kt:5` 也是从 `io.legado.app.model.cache.CacheDownloadRequest` import。
 *
 * 转换约定（与 `tmp/_d_gwgen.py` 一致）：
 * - `sealed interface ChapterSelection` 的三个 `data class` 变体 → 带 `kind` 判别字段的联合类型
 *   （ArkTS 没有 sealed，也没有智能类型收窄）；
 * - `Set<Int>` → `number[]`（本地无不可变集合）；`Map<K, V>` → `Record<K, V>`；
 * - 可空 → `| undefined`；`Float` → `number`；
 * - 无显式值的 `enum class` → 小写字符串联合 + 常量（与 `bookSource/ChapterDownloadQueue.ets`
 *   的 `DownloadState` / `ChapterDownloadPhase` 同一风格，那两个也是从 Kotlin enum 转来的）。
 *
 * 与本地已有实现的关系：`bookSource/ChapterDownloadQueue.ets` 是队列执行侧
 * （上游 `CacheDownloadQueue.kt` / `CacheDownloadRepository.kt` 的等价物），它用「书 + 章节数组」
 * 的入队口径；这里的 `CacheDownloadRequest` 是上游契约层与队列层之间的请求对象，
 * 网关实现负责把 `selection` 展开成章节数组后再入队。
 */

/** 上游 `enum class CacheDownloadSource { Manual, Batch, ReadPreload }`。 */
export type CacheDownloadSource = 'manual' | 'batch' | 'readPreload';

export const CACHE_DOWNLOAD_SOURCE_MANUAL: CacheDownloadSource = 'manual';
export const CACHE_DOWNLOAD_SOURCE_BATCH: CacheDownloadSource = 'batch';
export const CACHE_DOWNLOAD_SOURCE_READ_PRELOAD: CacheDownloadSource = 'readPreload';

/** 上游 `ChapterSelection.Range(start, end)`。 */
export interface ChapterSelectionRange {
  readonly kind: 'range';
  readonly start: number;
  readonly end: number;
}

/** 上游 `ChapterSelection.Indices(values)`。 */
export interface ChapterSelectionIndices {
  readonly kind: 'indices';
  readonly values: number[];
}

/** 上游 `ChapterSelection.Single(index)`。 */
export interface ChapterSelectionSingle {
  readonly kind: 'single';
  readonly index: number;
}

/** 上游 `sealed interface ChapterSelection` 的三个变体。 */
export type ChapterSelection =
  ChapterSelectionRange | ChapterSelectionIndices | ChapterSelectionSingle;

export function chapterSelectionRange(start: number, end: number): ChapterSelectionRange {
  return { kind: 'range', start: start, end: end };
}

export function chapterSelectionIndices(values: number[]): ChapterSelectionIndices {
  return { kind: 'indices', values: values };
}

export function chapterSelectionSingle(index: number): ChapterSelectionSingle {
  return { kind: 'single', index: index };
}

/** 上游 `data class CacheDownloadRequest(bookUrl, selection, source = Manual)`。 */
export interface CacheDownloadRequest {
  bookUrl: string;
  selection: ChapterSelection;
  source: CacheDownloadSource;
}

export function cacheDownloadRequest(bookUrl: string, selection: ChapterSelection,
  source: CacheDownloadSource = CACHE_DOWNLOAD_SOURCE_MANUAL):
  CacheDownloadRequest {
  return { bookUrl: bookUrl, selection: selection, source: source };
}

/** 上游 `data class CacheDownloadCandidate(bookUrl, chapterIndex)`。 */
export interface CacheDownloadCandidate {
  bookUrl: string;
  chapterIndex: number;
}

/** 上游 `data class CacheDownloadQueueSnapshot(waitingCount)`。 */
export interface CacheDownloadQueueSnapshot {
  waitingCount: number;
}

/** 上游 `enum class CacheChapterProgressPhase { CONTENT, IMAGES }`。 */
export type CacheChapterProgressPhase = 'content' | 'images';

export const CACHE_CHAPTER_PROGRESS_CONTENT: CacheChapterProgressPhase = 'content';
export const CACHE_CHAPTER_PROGRESS_IMAGES: CacheChapterProgressPhase = 'images';

/**
 * 上游 `data class CacheChapterProgress(phase, completed, total)` 的派生属性
 * `val fraction get() = if (total <= 0) 0f else completed.toFloat() / total`。
 */
export interface CacheChapterProgress {
  phase: CacheChapterProgressPhase;
  completed: number;
  total: number;
}

/** 上游 `CacheChapterProgress.fraction` 的本地写法：total 为 0 时按 0 算。 */
export function cacheChapterProgressFraction(progress: CacheChapterProgress): number {
  if (progress.total <= 0) {
    return 0;
  }
  return progress.completed / progress.total;
}

/** 上游 `data class CacheBookDownloadState`。 */
export interface CacheBookDownloadState {
  bookUrl: string;
  waitingCount: number;
  runningIndices: number[];
  pausedIndices: number[];
  failedIndices: number[];
  successCount: number;
  failureMessage?: string;
  chapterProgress: Record<number, CacheChapterProgress>;
}

export function defaultCacheBookDownloadState(bookUrl: string): CacheBookDownloadState {
  return {
    bookUrl: bookUrl,
    waitingCount: 0,
    runningIndices: [],
    pausedIndices: [],
    failedIndices: [],
    successCount: 0,
    failureMessage: undefined,
    chapterProgress: {} as Record<number, CacheChapterProgress>
  };
}

/** 上游 `data class CacheDownloadState`。 */
export interface CacheDownloadState {
  isRunning: boolean;
  totalWaiting: number;
  totalRunning: number;
  totalPaused: number;
  totalSuccess: number;
  totalFailure: number;
  books: Record<string, CacheBookDownloadState>;
}

export function defaultCacheDownloadState(): CacheDownloadState {
  return {
    isRunning: false,
    totalWaiting: 0,
    totalRunning: 0,
    totalPaused: 0,
    totalSuccess: 0,
    totalFailure: 0,
    books: {} as Record<string, CacheBookDownloadState>
  };
}
