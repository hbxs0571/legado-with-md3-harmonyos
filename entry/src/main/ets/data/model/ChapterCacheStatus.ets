import { Strings } from '../../lib/Strings';
// 章节缓存状态的 8 档判定（第十一表 A-4 / F-3 / I-6 / I-7）。
//
// 逐行对齐上游 `ui/book/cache/ChapterCacheStatus.kt`（34 行）：
// 上游把「这一章现在是什么状态」收成一个枚举 + 一个顺序判定函数，
// 界面只按枚举取文案与颜色，不在各处自己 if-else。本地照抄这套分层，
// 免得书级档位（CacheBookCard 的六档）与章级档位各写一份判据而互相漂移。

/**
 * 章节缓存状态键，对齐上游 `enum class ChapterCacheStatusKey`（8 值）。
 *
 * 比本地队列的 `DownloadState`（6 值）多两档：
 * - `ProgressLabel`：下载中且有实时进度标签（上游显示「图片 3/10」这类文字）；
 * - `ErrorWaitingRetry`：失败但仍在等待重试（上游 `isWaiting && isError`）。
 */
export type ChapterCacheStatusKey =
  | 'ProgressLabel'
  | 'Downloading'
  | 'ErrorWaitingRetry'
  | 'Waiting'
  | 'Paused'
  | 'Error'
  | 'Cached'
  | 'NotCached';

/**
 * 顺序判定，逐条对齐上游 `resolveChapterCacheStatusKey(isDownloading, isWaiting, isPaused, isError, isCached, hasProgressLabel)`。
 *
 * 判定顺序是有意义的（上游 :16-33 同样自上而下 return）：先看「正在下载」，
 * 再看「在等待」，最后才看暂停/失败/已缓存。顺序换了会出现「失败章在下载中显示已缓存」这类矛盾。
 */
export function resolveChapterCacheStatusKey(isDownloading: boolean, isWaiting: boolean,
  isPaused: boolean, isError: boolean, isCached: boolean, hasProgressLabel: boolean): ChapterCacheStatusKey {
  if (isDownloading && hasProgressLabel) {
    return 'ProgressLabel';
  }
  if (isDownloading) {
    return 'Downloading';
  }
  if (isWaiting && isError) {
    return 'ErrorWaitingRetry';
  }
  if (isWaiting) {
    return 'Waiting';
  }
  if (isPaused) {
    return 'Paused';
  }
  if (isError) {
    return 'Error';
  }
  if (isCached) {
    return 'Cached';
  }
  return 'NotCached';
}

/**
 * 状态文案，对齐上游 `BookCacheManageScreen.kt:627-649 chapterStatusText`。
 *
 * `ProgressLabel` 一档不用固定文案，直接用调用方传进来的实时标签（上游 `item.progressLabel.orEmpty()`）。
 * 其余七档取上游 R.string 的中文（`values-zh-rCN/strings.xml` 实测）：
 * downloading=下载中 / download_error_waiting_retry=下载失败，等待重试 / wait_download=待下载 /
 * download_paused=已暂停 / download_error=下载失败 / download_success=下载完成 / not_cached=未缓存。
 */
export function chapterStatusText(key: ChapterCacheStatusKey, progressLabel: string): string {
  if (key === 'ProgressLabel') {
    return progressLabel;
  }
  if (key === 'Downloading') {
    return '下载中';
  }
  if (key === 'ErrorWaitingRetry') {
    return Strings.get('download_error_waiting_retry');
  }
  if (key === 'Waiting') {
    return Strings.get('wait_download');
  }
  if (key === 'Paused') {
    return Strings.get('download_paused');
  }
  if (key === 'Error') {
    return '下载失败';
  }
  if (key === 'Cached') {
    return Strings.get('download_success');
  }
  return Strings.get('not_cached');
}

/**
 * 章节项，对齐上游 `BookCacheManageViewModel.kt:71-82 data class BookCacheChapterItem` 的 10 个字段：
 * chapterUrl / title / index / isCached / isWaiting / isDownloading / isPaused / isError /
 * downloadProgress / progressLabel。
 */
export interface BookCacheChapterItem {
  chapterUrl: string;
  title: string;
  index: number;
  isCached: boolean;
  isWaiting: boolean;
  isDownloading: boolean;
  isPaused: boolean;
  isError: boolean;
  /** 0..1；无进度时为 undefined（上游 `Float?`）。 */
  downloadProgress?: number;
  /** 实时进度标签（「下载正文」/「正文已下载」/「图片 3/10」）；无则空串。 */
  progressLabel: string;
}

/**
 * 章节状态键（由上面 10 字段派生），对齐上游 `BookCacheChapterItem` 在 Screen 里的用法：
 * `resolveChapterCacheStatusKey(item.isDownloading, item.isWaiting, item.isPaused, item.isError, item.isCached, item.progressLabel.isNotBlank())`。
 */
export function chapterKeyOf(item: BookCacheChapterItem): ChapterCacheStatusKey {
  return resolveChapterCacheStatusKey(item.isDownloading, item.isWaiting, item.isPaused,
    item.isError, item.isCached, item.progressLabel.length > 0);
}
