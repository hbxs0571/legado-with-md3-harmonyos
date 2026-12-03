/**
 * `BookCacheCleanupGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/BookCacheCleanupRepository.kt`。
 *
 * 上游：
 * ```
 * override fun clearAll() { BookHelp.clearCache() }
 * override suspend fun clear(bookUrl: String): Boolean {
 *     val book = bookDao.getBook(bookUrl) ?: return false
 *     BookHelp.clearCache(book)
 *     return true
 * }
 * ```
 * 即「整库清」不需要书、「单本清」要先取书，取不到返回 false 而不是抛错。
 * `BookHelp.clearCache()` 清的是 `book_cache` 整个根目录、`clearCache(book)` 清的是
 * `book_cache/<书目录名>`（`help/book/BookHelp.kt:119-126`）。
 *
 * 本地对应物：`bookSource/OnlineBookService.ets` 的 `clearAllCache` / `clearBookCacheDir`
 * （缓存根目录常量 `online_book_cache`，`BookHelp.kt:80 cacheFolderName = "book_cache"`）。
 * 注意不要用 `OnlineBookService.clearBookCache(book)`：那是缓存管理页的口径，
 * 只删 `.nb` 与图片、保留外层目录，上游这里删的是整个书目录。
 */
import { OnlineBookService } from '../../bookSource/OnlineBookService';
import { BookCacheCleanupGateway } from '../../domain/gateway/BookCacheCleanupGateway';
import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';

export class BookCacheCleanupGatewayImpl implements BookCacheCleanupGateway {
  /** 上游 `clearAll()` 是同步 `fun`（只做一次目录删除，不涉及数据库）。 */
  clearAll(): void {
    OnlineBookService.clearAllCache(appContext());
  }

  async clear(bookUrl: string): Promise<boolean> {
    const book = await appContainer().book.getBookByUrl(appContext(), bookUrl);
    if (book === undefined) {
      // 上游 `?: return false`：书不存在不算错误，只是没清到东西。
      return false;
    }
    OnlineBookService.clearBookCacheDir(appContext(), book);
    return true;
  }
}
