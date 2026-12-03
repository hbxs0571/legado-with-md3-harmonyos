/**
 * 批量缓存下载用例（上游 `domain/usecase/BatchCacheDownloadUseCase.kt`，44 行）。
 *
 * 上游全文：
 * ```
 * class BatchCacheDownloadUseCase(
 *     private val bookRepository: BookDomainRepository,
 *     private val bookCacheDownloadGateway: BookCacheDownloadGateway
 * ) {
 *     suspend fun execute(
 *         bookUrls: Set<String>, downloadAllChapters: Boolean, skipAudioBooks: Boolean = false
 *     ): Int {
 *         if (bookUrls.isEmpty()) return 0
 *         val requests = bookRepository.getCacheableBooks(bookUrls).mapNotNull { book ->
 *             createRequestIfNeeded(book, downloadAllChapters, skipAudioBooks)
 *         }
 *         bookCacheDownloadGateway.start(requests)
 *         return requests.size
 *     }
 *     private fun createRequestIfNeeded(book, downloadAllChapters, skipAudioBooks): CacheDownloadRequest? {
 *         if (book.isLocal) return null
 *         if (skipAudioBooks && book.isAudio) return null
 *         val startIndex = if (downloadAllChapters) 0 else book.durChapterIndex
 *         val endIndex = book.lastChapterIndex
 *         if (endIndex < startIndex) return null
 *         return CacheDownloadRequest(bookUrl, ChapterSelection.Range(startIndex, endIndex), CacheDownloadSource.Batch)
 *     }
 * }
 * ```
 *
 * 返回值是**实际排进队列的请求数**，不是书数 —— 本地书、音频书（`skipAudioBooks` 时）、
 * 空目录书都会被 `createRequestIfNeeded` 挡掉，调用方拿这个数报「已加入 N 本」。
 */
import { appContainer } from '../../di/AppContainer';
import { BookDomainRepository } from '../repository/BookDomainRepository';
import { BookCacheDownloadGateway } from '../gateway/BookCacheDownloadGateway';
import { CacheableBook } from '../../data/entities/CacheableBook';
import { CacheDownloadRequest, CACHE_DOWNLOAD_SOURCE_BATCH, cacheDownloadRequest,
  chapterSelectionRange } from '../../model/cache/CacheDownloadModels';

export class BatchCacheDownloadUseCase {

  private readonly bookRepository: BookDomainRepository;
  private readonly bookCacheDownloadGateway: BookCacheDownloadGateway;

  constructor(bookRepository: BookDomainRepository, bookCacheDownloadGateway: BookCacheDownloadGateway) {
    this.bookRepository = bookRepository;
    this.bookCacheDownloadGateway = bookCacheDownloadGateway;
  }

  /**
   * @param bookUrls 待下载的书（上游 `Set<String>`，本地用数组，重复项由仓储侧去重）
   * @param downloadAllChapters true 从第 0 章下起，false 从当前阅读章下起
   * @param skipAudioBooks 是否跳过音频书（上游默认 false）
   * @returns 实际排进队列的请求数
   */
  async execute(bookUrls: string[], downloadAllChapters: boolean,
    skipAudioBooks: boolean = false): Promise<number> {
    if (bookUrls.length === 0) {
      return 0;
    }
    const books: CacheableBook[] = await this.bookRepository
      .getCacheableBooks(bookUrls);
    const requests: CacheDownloadRequest[] = [];
    for (const book of books) {
      const request = this.createRequestIfNeeded(book, downloadAllChapters, skipAudioBooks);
      if (request !== undefined) {
        requests.push(request);
      }
    }
    // 上游 `start(requests)` 是 fire-and-forget（队列自己跑），这里同样是同步入队不等完成。
    this.bookCacheDownloadGateway.start(requests);
    return requests.length;
  }

  private createRequestIfNeeded(book: CacheableBook, downloadAllChapters: boolean,
    skipAudioBooks: boolean): CacheDownloadRequest | undefined {
    if (book.isLocal) {
      return undefined;
    }
    if (skipAudioBooks && book.isAudio) {
      return undefined;
    }
    const startIndex: number = downloadAllChapters ? 0 : book.durChapterIndex;
    const endIndex: number = book.lastChapterIndex;
    // 空目录书 `lastChapterIndex === -1`，`endIndex < startIndex` 一律挡掉。
    if (endIndex < startIndex) {
      return undefined;
    }
    return cacheDownloadRequest(book.bookUrl, chapterSelectionRange(startIndex, endIndex),
      CACHE_DOWNLOAD_SOURCE_BATCH);
  }
}
