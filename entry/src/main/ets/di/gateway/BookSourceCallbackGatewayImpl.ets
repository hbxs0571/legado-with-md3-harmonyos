/**
 * `BookSourceCallbackGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/BookSourceCallbackRepository.kt`：
 *
 * ```kotlin
 * class BookSourceCallbackRepository(private val bookDao: BookDao, private val bookSourceDao: BookSourceDao)
 *     : BookSourceCallbackGateway {
 *     override suspend fun onDeleteFromShelf(bookUrl: String) {
 *         val book = bookDao.getBook(bookUrl) ?: return
 *         val source = bookSourceDao.getBookSource(book.origin)
 *         SourceCallBack.callBackBook(SourceCallBack.DEL_BOOK_SHELF, source, book)
 *     }
 * }
 * ```
 *
 * 上游把「书源对象」交给回调；本地 `bookSource/BookSourceCallback.ets:87` 的
 * `callBackBook(event, sourceUrl, book)` 自己按 `sourceUrl` 取源
 * （内部查 `BookSourceRepository`，查不到就短路），
 * 因此这里只需把 `book.origin` 传下去——等价，且不会因为多取一次源而多一次查询。
 */
import { BookSourceCallbackGateway } from '../../domain/gateway/BookSourceCallbackGateway';
import { BookSourceCallback, CALLBACK_EVENT_DEL_BOOK_SHELF } from '../../bookSource/BookSourceCallback';
import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';

export class BookSourceCallbackGatewayImpl implements BookSourceCallbackGateway {
  async onDeleteFromShelf(bookUrl: string): Promise<void> {
    const context = appContext();
    const book = await appContainer().book.getBookByUrl(context, bookUrl);
    if (book === undefined) {
      return;
    }
    BookSourceCallback.callBackBook(CALLBACK_EVENT_DEL_BOOK_SHELF, book.origin ?? '', book);
  }
}
