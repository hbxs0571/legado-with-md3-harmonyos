/**
 * 缓存管理页的数据契约，逐项对齐上游
 * `app/src/main/java/io/legado/app/ui/book/cache/manage/BookCacheManageViewModel.kt`。
 *
 * 为什么要单独建这个文件：ArkTS 没有 ViewModel / StateFlow / sealed interface，
 * 上游「单 UiState + 单 Intent 入口 + 单 Effect 出口」的分层在页面里会被摊平成十几个
 * @State 与十几个直接调用的方法（第十一表 A-2/A-5/A-9 记的正是这处偏差）。
 * 这里把契约原样搬过来，页面只保留一份 `uiState` 与一个 `dispatch(intent)`，
 * 让后续对照上游时字段与分支能一一对上。
 */

/** 上游 `BookCacheManageUiState`（9 字段），见 `BookCacheManageViewModel.kt:38-48`。 */
export class BookCacheManageUiState {
  isLoading: boolean = true;
  /** 书架内书籍（已按上游 `shouldShowItem` 过滤、按 `sortBookCacheItems` 排序）。 */
  shelfBooks: BookCacheBookItem[] = [];
  /** 未在书架的书籍（同上）。 */
  notShelfBooks: BookCacheBookItem[] = [];
  /** 可选分组，上游只留 `groupId > 0`，见 `:171`。 */
  groups: string[] = [];
  /** 已展开的书（上游 `expandedBookUrls`）。 */
  expandedBookUrls: string[] = [];
  /** 已展开书籍的章节行（上游 `chaptersByBookUrl`）。 */
  chaptersByBookUrl: Map<string, BookCacheChapterItem[]> = new Map<string, BookCacheChapterItem[]>();
  /** 顶栏副标题文案（上游 `buildDownloadSummary`，竖线分隔五段）。 */
  downloadSummary: string = '';
  hasPausedDownloads: boolean = false;
  /** 每次重载自增，供视图侧判断「这份状态是新的一份」。 */
  version: number = 0;
}

/** 上游 `BookCacheBookItem`（12 字段 + 5 个派生 getter），见 `BookCacheManageViewModel.kt:50-69`。 */
export class BookCacheBookItem {
  bookUrl: string = '';
  name: string = '';
  author: string = '';
  totalCount: number = 0;
  cachedCount: number = 0;
  cachedFileCount: number = 0;
  waitingCount: number = 0;
  downloadingCount: number = 0;
  pausedCount: number = 0;
  errorCount: number = 0;
  isNotShelf: boolean = false;
  /** 上游 `group: Long` 位掩码。 */
  group: number = 0;

  /** 上游 `progress`：`if (totalCount == 0) 0f else cachedCount/totalCount`。 */
  progressOf(): number {
    return this.totalCount === 0 ? 0 : this.cachedCount / this.totalCount;
  }

  /** 上游 `hasActiveDownload`：`waitingCount > 0 || downloadingCount > 0`。 */
  hasActiveDownloadOf(): boolean {
    return this.waitingCount > 0 || this.downloadingCount > 0;
  }

  /** 上游 `isPaused`：`pausedCount > 0`。 */
  isPausedOf(): boolean {
    return this.pausedCount > 0;
  }

  /** 上游 `hasDownloadTask`：`hasActiveDownload || isPaused`。 */
  hasDownloadTaskOf(): boolean {
    return this.hasActiveDownloadOf() || this.isPausedOf();
  }

  /** 上游 `isDownloading`：等同 `hasActiveDownload`。 */
  isDownloadingOf(): boolean {
    return this.hasActiveDownloadOf();
  }
}

/** 上游 `BookCacheChapterItem`（10 字段），见 `BookCacheManageViewModel.kt:71-82`。 */
export class BookCacheChapterItem {
  chapterUrl: string = '';
  title: string = '';
  index: number = 0;
  isCached: boolean = false;
  isWaiting: boolean = false;
  isDownloading: boolean = false;
  isPaused: boolean = false;
  isError: boolean = false;
  /** 上游 `downloadProgress: Float?`；`-1` 表示 null（ArkTS 无可选数值语义时用它占位）。 */
  downloadProgress: number = -1;
  /** 上游 `progressLabel: String?`；空串表示 null。 */
  progressLabel: string = '';

  /** 上游 `downloadProgress` 是否为 null。 */
  hasProgressOf(): boolean {
    return this.downloadProgress >= 0;
  }
}

/**
 * 上游 `BookCacheManageIntent`（11 类），见 `BookCacheManageViewModel.kt:84-101`。
 * ArkTS 没有 sealed interface，用字符串字面量联合 + 一个扁平载体类表达：
 * 只有 kind 相关的字段有值，其余留默认。
 */
export type CacheManageIntentKind =
  'Initialize' |
  'Refresh' |
  'StartAllDownloads' |
  'StopAllDownloads' |
  'StartBookDownload' |
  'StopBookDownload' |
  'ToggleBookExpanded' |
  'DeleteBookCache' |
  'DownloadChapter' |
  'StopChapterDownload' |
  'DeleteChapterCache';

export class CacheManageIntent {
  kind: CacheManageIntentKind = 'Initialize';
  bookUrl: string = '';
  chapterIndex: number = 0;
  chapterUrl: string = '';
  chapterTitle: string = '';
}

export function cacheManageIntent(kind: CacheManageIntentKind): CacheManageIntent {
  const intent = new CacheManageIntent();
  intent.kind = kind;
  return intent;
}

export function cacheBookIntent(kind: CacheManageIntentKind, bookUrl: string): CacheManageIntent {
  const intent = new CacheManageIntent();
  intent.kind = kind;
  intent.bookUrl = bookUrl;
  return intent;
}

export function cacheChapterIntent(kind: CacheManageIntentKind, bookUrl: string,
  chapterIndex: number): CacheManageIntent {
  const intent = new CacheManageIntent();
  intent.kind = kind;
  intent.bookUrl = bookUrl;
  intent.chapterIndex = chapterIndex;
  return intent;
}

export function cacheDeleteChapterIntent(bookUrl: string, chapterUrl: string, chapterTitle: string,
  chapterIndex: number): CacheManageIntent {
  const intent = new CacheManageIntent();
  intent.kind = 'DeleteChapterCache';
  intent.bookUrl = bookUrl;
  intent.chapterUrl = chapterUrl;
  intent.chapterTitle = chapterTitle;
  intent.chapterIndex = chapterIndex;
  return intent;
}

/** 上游 `BookCacheManageEffect`（唯一一类 `ShowMessage`），见 `:103-105`。 */
export class CacheManageEffect {
  message: string = '';
}

export function cacheMessageEffect(message: string): CacheManageEffect {
  const effect = new CacheManageEffect();
  effect.message = message;
  return effect;
}

/** 上游 `DOWNLOAD_BATCH_SIZE`，见 `:115`。 */
export const CACHE_DOWNLOAD_BATCH_SIZE: number = 512;

/**
 * 上游 `DOWNLOAD_STATUS_REFRESH_INTERVAL_MILLIS`，见 `:116`。
 * 上游用 2 秒定时器把积攒的待刷新书单一次性 flush（`:221` 的 `while (isActive) { delay(...); flush() }`），
 * 本地页面同样按这个节拍定时重算下载状态。
 */
export const CACHE_STATUS_REFRESH_INTERVAL_MS: number = 2000;

/**
 * 上游 `buildDownloadSummary`，见 `BookCacheManageViewModel.kt:863-871`。
 *
 * 注意这里用**竖线**分隔，而书卡内的 `R.string.cache_download_status_summary` 用中点
 * ——两者在上游是两个不同的文案，不能合并（第十一表 B-2）。
 */
export function buildCacheDownloadSummary(items: BookCacheBookItem[]): string {
  if (items.length === 0) {
    return '';
  }
  let downloading = 0;
  let waiting = 0;
  let paused = 0;
  let error = 0;
  let cached = 0;
  for (const item of items) {
    downloading += item.downloadingCount;
    waiting += item.waitingCount;
    paused += item.pausedCount;
    error += item.errorCount;
    cached += item.cachedCount;
  }
  return `下载中:${downloading} | 等待:${waiting} | 暂停:${paused} | 失败:${error} | 已缓存:${cached}`;
}
