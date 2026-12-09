/**
 * 由上游 `app/src/main/java/io/legado/app/domain/usecase/AddToBookshelfUseCase.kt`
 * 逐条转换。
 *
 * 上游全文（41 行）：
 * ```
 * sealed interface AddToBookshelfResult {
 *     data object Added : AddToBookshelfResult
 *     data class Conflict(val conflict: BookshelfConflict) : AddToBookshelfResult
 * }
 *
 * class AddToBookshelfUseCase(
 *     private val bookRepository: BookRepository,
 *     private val findBookshelfConflictUseCase: FindBookshelfConflictUseCase,
 * ) {
 *     suspend fun execute(book: SearchBook): AddToBookshelfResult {
 *         val b = book.toBook()
 *         b.removeType(BookType.notShelf)
 *         val conflict = findBookshelfConflictUseCase.execute(b)
 *         if (conflict != null) return AddToBookshelfResult.Conflict(conflict)
 *         if (b.order == 0) b.order = bookRepository.getMinOrder() - 1
 *         bookRepository.insert(b)
 *         return AddToBookshelfResult.Added
 *     }
 * }
 * ```
 * `sealed interface` → 判别联合（`kind` 字段 + 两个接口），本地既有口径。
 * `BookType.notShelf` 位必须**在检测冲突之前**剥掉：待加入的书本来就带这个标记
 * （它是搜索结果暂存行转来的），不剥会让冲突检测把「自己」当成已下架的书漏判。
 */

import { BookDao } from '../../data/dao/BookDao';
import { SearchBook } from '../../data/entities/SearchBook';
import { BookRepository } from '../../data/repository/BookRepository';
import { appContext } from '../../di/AppContext';
import { BOOK_TYPE_NOT_SHELF, Book } from '../../model/Book';
import { BookshelfConflict } from '../model/BookshelfConflict';
import { FindBookshelfConflictUseCase } from './FindBookshelfConflictUseCase';

/** 上游 `sealed interface AddToBookshelfResult` 的两个变体。 */
export const ADD_TO_BOOKSHELF_RESULT_ADDED: string = 'added';
export const ADD_TO_BOOKSHELF_RESULT_CONFLICT: string = 'conflict';

/** 上游 `data object Added`。 */
export interface AddToBookshelfAdded {
  readonly kind: 'added';
}

/** 上游 `data class Conflict(val conflict: BookshelfConflict)`。 */
export interface AddToBookshelfConflict {
  readonly kind: 'conflict';
  readonly conflict: BookshelfConflict;
}

export type AddToBookshelfResult = AddToBookshelfAdded | AddToBookshelfConflict;

export function addToBookshelfAdded(): AddToBookshelfAdded {
  return { kind: 'added' };
}

export function addToBookshelfConflict(conflict: BookshelfConflict): AddToBookshelfConflict {
  return { kind: 'conflict', conflict: conflict };
}

export class AddToBookshelfUseCase {
  private readonly books: BookRepository;
  private readonly findConflict: FindBookshelfConflictUseCase;

  constructor(books: BookRepository, findConflict: FindBookshelfConflictUseCase) {
    this.books = books;
    this.findConflict = findConflict;
  }

  async execute(book: SearchBook): Promise<AddToBookshelfResult> {
    const target = this.toBook(book);
    // 上游 `b.removeType(BookType.notShelf)`：搜索暂存行本来就带这个位。
    const currentType = target.type !== undefined ? target.type : 0;
    target.type = currentType & ~BOOK_TYPE_NOT_SHELF;

    const conflict = await this.findConflict.execute(target);
    if (conflict !== undefined) {
      return addToBookshelfConflict(conflict);
    }

    // 上游 `if (b.order == 0) b.order = bookRepository.getMinOrder() - 1`
    if (target.order === undefined || target.order === 0) {
      const minOrder = await BookDao.minOrder(appContext());
      target.order = minOrder - 1;
    }

    await this.books.saveImportedBooks(appContext(), [target]);
    return addToBookshelfAdded();
  }

  /**
   * 上游 `SearchBook.toBook()`（`data/entities/SearchBook.kt:126-146`）：
   * 逐字段照搬，`listIntro = intro`，`infoHtml`/`tocHtml` 两个 `@Ignore` 字段单独赋值。
   */
  private toBook(book: SearchBook): Book {
    const target: Book = {
      id: book.bookUrl,
      title: book.name,
      author: book.author,
      category: book.kind !== null ? book.kind : '',
      groupName: undefined,
      groupNames: undefined,
      chapterIndex: 0,
      chapterProgress: 0,
      lastChapter: book.latestChapterTitle !== null ? book.latestChapterTitle : '',
      progress: 0,
      coverUri: book.coverUrl !== null ? book.coverUrl : undefined,
      customCoverUri: undefined,
      bookType: undefined,
      type: book.type,
      fixedType: false,
      contentPath: book.bookUrl.length > 0 ? book.bookUrl : undefined,
      format: undefined,
      chapterCount: undefined,
      imageStyle: undefined,
      pageAnim: undefined,
      readSimulating: undefined,
      startDate: undefined,
      startChapter: undefined,
      dailyChapters: undefined,
      mangaScrollMode: undefined,
      webtoonSidePaddingDp: undefined,
      reSegment: undefined,
      splitLongChapter: undefined,
      reverseToc: undefined,
      delTag: undefined,
      useReplaceRule: undefined,
      charset: undefined,
      description: book.intro !== null ? book.intro : '',
      customIntro: undefined,
      remark: undefined,
      customTag: undefined,
      androidOriginalPath: undefined,
      androidCharacterPosition: undefined,
      originFileName: undefined,
      sourceSize: undefined,
      tocRule: undefined,
      latestChapterTime: undefined,
      latestChapterTitle: book.latestChapterTitle !== null ? book.latestChapterTitle : undefined,
      lastCheckCount: undefined,
      canUpdate: undefined,
      lastCheckTime: undefined,
      upError: undefined,
      isPrivate: undefined,
      wordCount: book.wordCount !== null ? book.wordCount : undefined,
      durChapterTime: undefined,
      syncTime: undefined,
      order: book.originOrder,
      disableReadRecord: undefined,
      isLocal: false,
      origin: book.origin,
      originName: book.originName,
      notShelf: false,
      tocUrl: book.tocUrl !== undefined && book.tocUrl !== null ? book.tocUrl : undefined,
      infoHtml: book.infoHtml !== undefined && book.infoHtml !== null ? book.infoHtml : undefined,
      tocHtml: book.tocHtml !== undefined && book.tocHtml !== null ? book.tocHtml : undefined,
      variable: book.variable !== undefined && book.variable !== null ? book.variable : undefined,
    };
    return target;
  }
}
