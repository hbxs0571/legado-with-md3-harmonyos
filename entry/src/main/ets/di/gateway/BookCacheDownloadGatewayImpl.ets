/**
 * `BookCacheDownloadGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/CacheBookDownloadRepository.kt`：
 *
 * ```kotlin
 * override suspend fun start(request: CacheDownloadRequest) {
 *     val book = bookDao.getBook(request.bookUrl) ?: return
 *     CacheBook.start(appCtx, request, isLocal = book.isLocal)
 * }
 * override suspend fun start(requests: List<CacheDownloadRequest>) {
 *     if (requests.isEmpty()) return
 *     CacheBook.start(appCtx, requests)
 * }
 * override suspend fun start(bookUrl: String, chapterIndices: List<Int>) =
 *     start(CacheDownloadRequest(bookUrl, ChapterSelection.Indices(chapterIndices.toSet())))
 * override suspend fun start(bookUrl: String, startIndex: Int, endIndex: Int) =
 *     start(CacheDownloadRequest(bookUrl, ChapterSelection.Range(startIndex, endIndex)))
 * ```
 *
 * 上游的 `CacheBook.start` 落成本地是「书 + 章节数组」口径的
 * `bookSource/ChapterDownloadQueue.ets`，所以这里负责把 `selection` 展开成章节：
 * - 先 `BookRepository.getBookByUrl` 取书（取不到就整条跳过，与上游 `?: return` 同义）；
 * - 再 `loadChapters` 拿目录（在线书库里有就直接用，没有会去请求一次，与上游
 *   `CacheBook.start` 内部 `getChapterList` 同效）；
 * - 按 `selection` 过滤出目标章节后 `ChapterDownloadQueue.enqueue`。
 *
 * 上游 `start(requests)` 那支不看 `isLocal`（`CacheBook.start(appCtx, requests)` 内部逐条判断），
 * 本地 `enqueue` 对本地书同样会因「章节已在磁盘」被去重跳过，语义一致。
 */
import { Book } from '../../model/Book';
import { BookChapter } from '../../model/Book';
import { BookRepository } from '../../data/repository/BookRepository';
import { appContainer } from '../AppContainer';
import { appContext } from '../AppContext';
import { ChapterDownloadQueue } from '../../bookSource/ChapterDownloadQueue';
import {
  CacheDownloadRequest,
  ChapterSelection,
  ChapterSelectionIndices,
  ChapterSelectionRange,
  ChapterSelectionSingle,
  chapterSelectionIndices,
  chapterSelectionRange,
  cacheDownloadRequest
} from '../../model/cache/CacheDownloadModels';
import { BookCacheDownloadGateway } from '../../domain/gateway/BookCacheDownloadGateway';

export class BookCacheDownloadGatewayImpl implements BookCacheDownloadGateway {
  async start(request: CacheDownloadRequest | CacheDownloadRequest[]): Promise<void> {
    const requests: CacheDownloadRequest[] =
      Array.isArray(request) ? (request as CacheDownloadRequest[]) : [request as CacheDownloadRequest];
    if (requests.length === 0) {
      return;
    }
    for (const item of requests) {
      await this.enqueueOne(item);
    }
  }

  async startChapters(bookUrl: string, chapterIndices: number[]): Promise<void> {
    await this.start(cacheDownloadRequest(bookUrl, chapterSelectionIndices(chapterIndices)));
  }

  async startRange(bookUrl: string, startIndex: number, endIndex: number): Promise<void> {
    await this.start(cacheDownloadRequest(bookUrl, chapterSelectionRange(startIndex, endIndex)));
  }

  /**
   * 单条请求落地。上游 `start(request)` 在书不存在时静默返回，这里同样不抛。
   */
  private async enqueueOne(request: CacheDownloadRequest): Promise<void> {
    const context = appContext();
    const bookRepository: BookRepository = appContainer().book;
    const book: Book | undefined = await bookRepository.getBookByUrl(context, request.bookUrl);
    if (book === undefined) {
      return;
    }
    const all: BookChapter[] = await bookRepository.loadChapters(context, book);
    const targets = this.selectChapters(all, request.selection);
    if (targets.length === 0) {
      return;
    }
    ChapterDownloadQueue.enqueue(book, targets);
  }

  /**
   * 按 `ChapterSelection` 过滤章节。
   *
   * 上游 `CacheBook.start` 里 `Range` 是闭区间 `start..end`、`Indices` 是显式下标集合、
   * `Single` 是单章；三者都按章节的 `index` 字段匹配（不是数组下标——卷标题也占数组位）。
   */
  private selectChapters(chapters: BookChapter[], selection: ChapterSelection): BookChapter[] {
    if (selection.kind === 'single') {
      const single = selection as ChapterSelectionSingle;
      return chapters.filter((chapter: BookChapter): boolean => chapter.index === single.index);
    }
    if (selection.kind === 'indices') {
      const indices = selection as ChapterSelectionIndices;
      return chapters.filter((chapter: BookChapter): boolean => indices.values.includes(chapter.index));
    }
    const range = selection as ChapterSelectionRange;
    const low: number = range.start <= range.end ? range.start : range.end;
    const high: number = range.start <= range.end ? range.end : range.start;
    return chapters.filter((chapter: BookChapter): boolean =>
      chapter.index >= low && chapter.index <= high);
  }
}
