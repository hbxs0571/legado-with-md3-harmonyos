/**
 * 由上游 `app/src/main/java/io/legado/app/domain/usecase/FindBookshelfConflictUseCase.kt`
 * 逐条转换。
 *
 * 上游全文（56 行，核心语义）：
 * ```
 * class FindBookshelfConflictUseCase(private val bookRepository: BookRepository) {
 *     suspend fun execute(incoming: Book): BookshelfConflict? = withContext(Dispatchers.IO) {
 *         val name = bookKey(incoming.name)
 *         val author = bookKey(incoming.author)
 *         if (name.isBlank()) return@withContext null
 *         val candidates = bookRepository.getShelfBookSummaries()
 *             .filter { it.bookUrl != incoming.bookUrl }
 *             .filter { bookKey(it.name) == name }
 *             .filter { authorCompatible(author, bookKey(it.author)) }
 *             .sortedByDescending { it.durChapterTime }
 *             .map { it.toConflictSummary() }
 *         if (candidates.isEmpty()) return@withContext null
 *         BookshelfConflict(incoming = incoming.toConflictSummary(),
 *                           candidates = candidates.toImmutableList())
 *     }
 *     private fun bookKey(value: String): String = BookMatchKey.of(value)
 *     private fun authorCompatible(incoming: String, existing: String): Boolean =
 *         BookMatchKey.authorCompatible(incoming, existing)
 * }
 * ```
 * 判定规则（上游注释原文）：
 * - 书名经 `ReadRecordIdentity.bookName` 规范化后相同；
 * - 作者经 `ReadRecordIdentity.author` 规范化后相同；**任一方作者为空时视为疑似，仅按书名判定**；
 * - 已下架的作品（带 notShelf 标记）不算冲突。
 *
 * 本地对应：`domain/model/BookMatchKey.ets` 的 `bookMatchKeyOf` / `authorCompatible`
 * （逐条对齐上游 `BookMatchKey`），`BookDao.getShelfBookSummaries` 的 SQL 已带
 * `WHERE type & 1024 = 0`（notShelf 过滤在 DAO 层，不需要在 UseCase 里再滤一遍）。
 */

import { Context } from '@kit.AbilityKit';

import { BookDao } from '../../data/dao/BookDao';
import { ShelfBookSummary } from '../../data/entities/ShelfBookSummary';
import { appContext } from '../../di/AppContext';

import { authorCompatible, bookMatchKeyOf } from '../model/BookMatchKey';
import { BookshelfConflict, ConflictBookSummary } from '../model/BookshelfConflict';
import { Book } from '../../model/Book';

export class FindBookshelfConflictUseCase {
  private context(): Context {
    return appContext();
  }

  /**
   * 返回 `undefined` 表示没有冲突（上游 `BookshelfConflict?`）。
   * `incoming` 用领域 `Book`（上游是 `data.entities.Book`，本地领域模型同名不同形）。
   */
  async execute(incoming: Book): Promise<BookshelfConflict | undefined> {
    const name = bookMatchKeyOf(incoming.title);
    const author = bookMatchKeyOf(incoming.author);
    if (name.length === 0) {
      return undefined;
    }
    const incomingUrl = this.bookUrlOf(incoming);
    const summaries = await BookDao.getShelfBookSummaries(this.context());

    const matched: ShelfBookSummary[] = [];
    for (let index = 0; index < summaries.length; index++) {
      const summary = summaries[index];
      if (summary.bookUrl === incomingUrl) {
        continue;
      }
      if (bookMatchKeyOf(summary.name) !== name) {
        continue;
      }
      if (!authorCompatible(author, bookMatchKeyOf(summary.author))) {
        continue;
      }
      matched.push(summary);
    }
    if (matched.length === 0) {
      return undefined;
    }

    // 上游 `sortedByDescending { it.durChapterTime }`：最近读的排前面。
    matched.sort((left: ShelfBookSummary, right: ShelfBookSummary): number =>
      right.durChapterTime - left.durChapterTime);

    const conflict = new BookshelfConflict();
    conflict.incoming = this.summaryOfBook(incoming);
    const candidates: ConflictBookSummary[] = [];
    for (let index = 0; index < matched.length; index++) {
      candidates.push(this.summaryOfShelf(matched[index]));
    }
    conflict.candidates = candidates;
    return conflict;
  }

  /** 上游 `Book.toConflictSummary()`。 */
  private summaryOfBook(book: Book): ConflictBookSummary {
    const summary = new ConflictBookSummary();
    summary.bookUrl = this.bookUrlOf(book);
    summary.name = book.title;
    summary.author = book.author;
    summary.coverUrl = book.coverUri !== undefined ? book.coverUri : '';
    summary.customCoverUrl = book.customCoverUri !== undefined ? book.customCoverUri : '';
    summary.origin = book.origin !== undefined ? book.origin : '';
    // 上游 `sourceName = originName.ifBlank { origin }`
    const originName = book.originName !== undefined ? book.originName : '';
    summary.sourceName = originName.trim().length > 0 ? originName : summary.origin;
    const chapterCount = book.chapterCount !== undefined ? Number.parseInt(book.chapterCount, 10) : 0;
    summary.totalChapterNum = Number.isNaN(chapterCount) ? 0 : chapterCount;
    summary.latestChapterTitle = book.latestChapterTitle !== undefined ? book.latestChapterTitle : '';
    return summary;
  }

  /** 上游 `ShelfBookSummary.toConflictSummary()`。 */
  private summaryOfShelf(row: ShelfBookSummary): ConflictBookSummary {
    const summary = new ConflictBookSummary();
    summary.bookUrl = row.bookUrl;
    summary.name = row.name;
    summary.author = row.author;
    summary.coverUrl = row.coverUrl !== null ? row.coverUrl : '';
    summary.customCoverUrl = row.customCoverUrl !== null ? row.customCoverUrl : '';
    summary.origin = row.origin;
    summary.sourceName = row.originName.trim().length > 0 ? row.originName : row.origin;
    summary.totalChapterNum = row.totalChapterNum;
    summary.latestChapterTitle = row.latestChapterTitle !== null ? row.latestChapterTitle : '';
    return summary;
  }

  /** 上游 `Book.bookUrl`。本地领域 `Book` 的等价物是 `contentPath`（在线书）或 `id`。 */
  private bookUrlOf(book: Book): string {
    if (book.contentPath !== undefined && book.contentPath.length > 0) {
      return book.contentPath;
    }
    return book.id;
  }
}
