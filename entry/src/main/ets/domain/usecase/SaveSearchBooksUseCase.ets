/**
 * 由上游 `app/src/main/java/io/legado/app/domain/usecase/SaveSearchBooksUseCase.kt` 逐条转换。
 *
 * 上游全文（11 行）：
 * ```
 * class SaveSearchBooksUseCase(private val searchRepository: SearchRepository) {
 *     suspend fun save(book: SearchBook) = save(listOf(book))
 *     suspend fun save(books: List<SearchBook>) = searchRepository.saveSearchBooks(books)
 * }
 * ```
 * 上游两个 `save` 重载本地合并成一个：ArkTS 不允许同名重载，
 * 单本调用方传 `[book]` 即可，落库口径完全相同（网关内部 `books.isEmpty()` 直接返回）。
 */

import { SearchBook } from '../../data/entities/SearchBook';
import { BookSearchGateway } from '../gateway/BookSearchGateway';

export class SaveSearchBooksUseCase {
  private readonly searchGateway: BookSearchGateway;

  constructor(searchGateway: BookSearchGateway) {
    this.searchGateway = searchGateway;
  }

  async save(books: SearchBook[]): Promise<void> {
    await this.searchGateway.saveSearchBooks(books);
  }

  /** 上游 `save(book: SearchBook)`：单本只是 `listOf(book)` 的简写。 */
  async saveOne(book: SearchBook): Promise<void> {
    await this.searchGateway.saveSearchBooks([book]);
  }
}
