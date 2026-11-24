import { Context } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import { Book } from '../model/Book';
import { realAuthorOf } from './BookExportSettings';
import { LocalBookRestorePlanner } from './LocalBookRestorePlanner';
import { ChapterDownloadQueue, DownloadSnapshot } from '../bookSource/ChapterDownloadQueue';
import { OnlineBookService } from '../bookSource/OnlineBookService';

/**
 * 缓存管理页里每本书的统计（第十一表 A-3）。
 *
 * 对齐上游 `BookCacheManageViewModel.kt:50-69 data class BookCacheBookItem` 的 12 个字段：
 * bookUrl / name / author / totalCount / cachedCount / cachedFileCount /
 * waitingCount / downloadingCount / pausedCount / errorCount / isNotShelf / group。
 * 上游那 5 个派生（progress / hasActiveDownload / isPaused / hasDownloadTask / isDownloading）
 * 在这里也做成 getter，保证页面与排序用的是同一份判据。
 *
 * 本地没有「本地书也要下载」这回事：本地书正文是一整个 txt/epub 文件，导入即全部已缓存，
 * 所以 imported 为真时 cachedCount 恒等于 totalCount、进度恒 100%——这是本地事实，不是算错。
 */
export interface BookCacheStat {
  bookUrl: string;
  name: string;
  author: string;
  totalCount: number;
  cachedCount: number;
  cachedFileCount: number;
  waitingCount: number;
  downloadingCount: number;
  pausedCount: number;
  errorCount: number;
  isNotShelf: boolean;
  /** 本地没有分组位掩码，这里存分组名数组；判「无分组」用 `group.length === 0`。 */
  group: string[];
  /** 本地书：正文在应用内是一整份文件，缓存即整本。 */
  imported: boolean;
  /** 占用字节（本地书是文件大小，在线书是 .nb 缓存目录总大小）。 */
  sizeBytes: number;
  /** 失败章号（对齐上游 `errorIndices`）。 */
  errorIndices: number[];
}

/** 进度比例 0..1（对齐上游 `BookCacheBookItem.progress`）。 */
export function cacheProgressOf(item: BookCacheStat): number {
  if (item.totalCount <= 0) {
    return 0;
  }
  return Math.min(1, item.cachedCount / item.totalCount);
}

/** 是否有在跑或排队的章（对齐上游 `hasActiveDownload = waitingCount > 0 || downloadingCount > 0`）。 */
export function cacheHasActiveDownload(item: BookCacheStat): boolean {
  return item.waitingCount > 0 || item.downloadingCount > 0;
}

/** 是否整本暂停（对齐上游 `isPaused`）。 */
export function cacheIsPaused(item: BookCacheStat): boolean {
  return item.pausedCount > 0;
}

/** 是否有下载任务（对齐上游 `hasDownloadTask = waitingCount + downloadingCount + pausedCount > 0`）。 */
export function cacheHasDownloadTask(item: BookCacheStat): boolean {
  return item.waitingCount + item.downloadingCount + item.pausedCount > 0;
}

/** 是否正在下载（对齐上游 `isDownloading`）。 */
export function cacheIsDownloading(item: BookCacheStat): boolean {
  return item.downloadingCount > 0;
}

export class CacheStatsRepository {
  /**
   * 逐本算统计。章节数与缓存文件数都按磁盘实况取，
   * 下载相关四个计数取队列快照（对齐上游把 `downloadStateFlow` 合进 BookCacheBookItem 的做法）。
   */
  static async load(context: Context, books: Book[]): Promise<Map<string, BookCacheStat>> {
    const result: Map<string, BookCacheStat> = new Map<string, BookCacheStat>();
    for (let index = 0; index < books.length; index++) {
      const book = books[index];
      if (book === undefined) { continue; }
      result.set(LocalBookRestorePlanner.bookUrlOf(book), CacheStatsRepository.statOf(context, book));
    }
    return result;
  }

  /** 单本统计；页面增量刷新（A-10 reloadBook）用它，避免整表重算。 */
  static statOf(context: Context, book: Book): BookCacheStat {
    const key = LocalBookRestorePlanner.bookUrlOf(book);
    const chapterCount = Number(book.chapterCount ?? '0');
    const totalCount = Number.isNaN(chapterCount) ? 0 : chapterCount;
    const path = book.contentPath;
    const isLocal = book.isLocal === true;

    // 本地书：正文是应用内一整份文件，「导入」就等于全部已缓存。
    let imported = false;
    let sizeBytes = 0;
    if (path !== undefined && path.length > 0) {
      try { imported = fileIo.accessSync(path); } catch (_error) { imported = false; }
    }
    if (imported && path !== undefined) {
      try { sizeBytes = fileIo.statSync(path).size; } catch (_error) { sizeBytes = 0; }
    }

    // 在线书：按缓存目录里的 .nb 文件数算已缓存章数（I-10）。
    let cachedFileCount = 0;
    let onlineSize = 0;
    if (!isLocal) {
      cachedFileCount = OnlineBookService.countCachedChapterFiles(context, book);
      onlineSize = OnlineBookService.cacheDirSizeOf(context, book);
    }

    const snapshot: DownloadSnapshot = ChapterDownloadQueue.snapshot(key);
    const cachedCount = isLocal
      ? (imported ? totalCount : 0)
      : Math.min(cachedFileCount, totalCount);

    // A-2：上游 `BookCacheManageViewModel.kt:444-452` 的计数折叠——
    // 全局暂停时（`CacheBook.hasPausedDownloads`），一本书的 waiting/downloading 一律归零、
    // 全部计入 pausedCount，书卡因此显示「暂停 N」而不是「下载中 N · 等待 M」。
    // 本地的「全局暂停」等价物是 `ChapterDownloadQueue.pauseAll()`。
    const rawWaiting = snapshot.waiting;
    const rawDownloading = snapshot.running;
    const isBookPaused = snapshot.paused || ChapterDownloadQueue.hasPausedDownloads();
    const pausedCount = isBookPaused ? rawWaiting + rawDownloading + snapshot.pausedCount : snapshot.pausedCount;
    const waitingCount = isBookPaused ? 0 : rawWaiting;
    const downloadingCount = isBookPaused ? 0 : rawDownloading;

    return {
      bookUrl: key,
      name: book.title,
      // E-5：上游 `BookCacheManageViewModel.kt:463 author = book.getRealAuthor()`
      // （`Book.kt:179 author.replace(AppPattern.authorRegex, "")` 去掉「作者:」前缀）。
      author: realAuthorOf(book.author),
      totalCount: totalCount,
      cachedCount: cachedCount,
      cachedFileCount: cachedFileCount,
      waitingCount: waitingCount,
      downloadingCount: downloadingCount,
      pausedCount: pausedCount,
      errorCount: snapshot.failed,
      isNotShelf: book.notShelf === true,
      group: (book.groupNames ?? []).slice(0),
      imported: imported,
      sizeBytes: isLocal ? sizeBytes : onlineSize,
      errorIndices: snapshot.errorIndices.slice(0)
    };
  }
}
