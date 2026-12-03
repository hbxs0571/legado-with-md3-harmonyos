/**
 * `LocalBookGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/LocalBookRepository.kt`。
 *
 * 上游：
 * ```
 * override suspend fun deleteBook(bookUrl: String, deleteOriginal: Boolean) {
 *     val book = bookDao.getBook(bookUrl) ?: return
 *     LocalBook.deleteBook(book, deleteOriginal)
 * }
 * ```
 * 即：按 url 取书，取不到就静默返回（删一本不存在的书不是错误）；
 * 取到后走 `LocalBook.deleteBook`（清章节缓存、删封面文件、按开关删原始文件）。
 *
 * 本地对应关系：
 * - `bookDao.getBook` → `BookRepository.getBookByUrl`
 * - `LocalBook.deleteBook` 的「清缓存 + 删章节/书目行 + 清内嵌图」→ `BookRepository.deleteBook`
 *   （本地把它合成了一个方法，内部已按上游 DeleteBooksUseCase 的顺序先删章节再删书目）
 * - `deleteOriginal` → `BookRepository.deleteBooks` 的 `deleteSource` 分支
 *   （`discardImportedCopy`，只删应用内导入副本，用户的原始文件从不删）
 */
import { Book } from '../../model/Book';
import { LocalBookGateway } from '../../domain/gateway/LocalBookGateway';
import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';

export class LocalBookGatewayImpl implements LocalBookGateway {
  async deleteBook(bookUrl: string, deleteOriginal: boolean): Promise<void> {
    const book: Book | undefined = await appContainer().book.getBookByUrl(appContext(), bookUrl);
    if (book === undefined) {
      // 上游 `?: return`：书已经不在了，删书请求视为已完成。
      return;
    }
    await appContainer().book.deleteBooks(appContext(), [book], deleteOriginal);
  }
}
