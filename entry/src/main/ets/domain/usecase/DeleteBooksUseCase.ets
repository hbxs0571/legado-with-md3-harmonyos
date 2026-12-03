/**
 * 由上游 `app/src/main/java/io/legado/app/domain/usecase/DeleteBooksUseCase.kt`
 * 逐条转换。
 *
 * 上游全文（27 行）：
 * ```
 * class DeleteBooksUseCase(
 *     private val bookRepository: BookDomainRepository,
 *     private val localBookGateway: LocalBookGateway,
 *     private val bookSourceCallbackGateway: BookSourceCallbackGateway
 * ) {
 *     suspend fun execute(bookUrls: Set<String>, deleteOriginal: Boolean): List<String> {
 *         if (bookUrls.isEmpty()) return emptyList()
 *         val books = bookRepository.getDeletableBooks(bookUrls)
 *         books.forEach { book ->
 *             if (book.isLocal) {
 *                 localBookGateway.deleteBook(book.bookUrl, deleteOriginal)
 *             } else {
 *                 bookSourceCallbackGateway.onDeleteFromShelf(book.bookUrl)
 *             }
 *             bookRepository.deleteChaptersByBook(book.bookUrl)
 *         }
 *         bookRepository.deleteBooks(books.map { it.bookUrl }.toSet())
 *         return books.map { it.bookUrl }
 *     }
 * }
 * ```
 * 顺序必须照抄：**先逐本清源/回调 + 删章节，最后才删书行**。
 * 反过来的话，删完书行就查不到 `isLocal`/`origin`，本地书的原文件就删不掉了。
 */

import { BookDomainRepository } from '../repository/BookDomainRepository';
import { LocalBookGateway } from '../gateway/LocalBookGateway';
import { BookSourceCallbackGateway } from '../gateway/BookSourceCallbackGateway';

export class DeleteBooksUseCase {
  private readonly bookRepository: BookDomainRepository;
  private readonly localBookGateway: LocalBookGateway;
  private readonly bookSourceCallbackGateway: BookSourceCallbackGateway;

  constructor(bookRepository: BookDomainRepository,
    localBookGateway: LocalBookGateway,
    bookSourceCallbackGateway: BookSourceCallbackGateway) {
    this.bookRepository = bookRepository;
    this.localBookGateway = localBookGateway;
    this.bookSourceCallbackGateway = bookSourceCallbackGateway;
  }

  async execute(bookUrls: string[], deleteOriginal: boolean): Promise<string[]> {
    if (bookUrls.length === 0) {
      return [];
    }
    const books = await this.bookRepository.getDeletableBooks(bookUrls);
    const deleted: string[] = [];
    for (let index = 0; index < books.length; index++) {
      const book = books[index];
      if (book.isLocal) {
        await this.localBookGateway.deleteBook(book.bookUrl, deleteOriginal);
      } else {
        await this.bookSourceCallbackGateway.onDeleteFromShelf(book.bookUrl);
      }
      await this.bookRepository.deleteChaptersByBook(book.bookUrl);
      deleted.push(book.bookUrl);
    }
    await this.bookRepository.deleteBooks(deleted);
    return deleted;
  }
}
