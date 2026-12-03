/**
 * `BookMarkingGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/BookMarkingRepository.kt`：
 *
 * ```kotlin
 * class BookMarkingRepository(private val dao: BookMarkingDao) : BookMarkingGateway {
 *     override fun flowAll() = dao.flowAll().flowOn(Dispatchers.IO)
 *     override suspend fun getByBook(...) = withContext(Dispatchers.IO) { dao.getByBook(...) }
 *     ...
 *     override suspend fun setEnabled(id: String, enabled: Boolean) =
 *         dao.setEnabled(id, enabled, System.currentTimeMillis())
 * }
 * ```
 *
 * 七个方法全是 DAO 直转；`setEnabled` 的时间戳由这里补（上游是 DAO 参数的默认值）。
 * 本地 `BookMarkingDao` 的 `flowAll` / `flowByBook` 已经是一次性读取（没有 Flow），
 * 与上游 `flowOn(Dispatchers.IO)` 的取值语义一致。
 */
import { BookMarking } from '../../data/entities/BookMarking';
import { BookMarkingDao } from '../../data/dao/BookMarkingDao';
import { BookMarkingGateway } from '../../domain/gateway/BookMarkingGateway';
import { appContext } from '../AppContext';

export class BookMarkingGatewayImpl implements BookMarkingGateway {
  async flowAll(): Promise<BookMarking[]> {
    return BookMarkingDao.flowAll(appContext());
  }

  async getByBook(bookName: string, bookAuthor: string,
    chapterIndex: number | undefined): Promise<BookMarking[]> {
    return BookMarkingDao.getByBook(appContext(), bookName, bookAuthor, chapterIndex);
  }

  async flowByBook(bookName: string, bookAuthor: string): Promise<BookMarking[]> {
    return BookMarkingDao.flowByBook(appContext(), bookName, bookAuthor);
  }

  async getById(id: string): Promise<BookMarking | undefined> {
    return BookMarkingDao.getById(appContext(), id);
  }

  async upsert(bookMarking: BookMarking): Promise<void> {
    await BookMarkingDao.upsert(appContext(), bookMarking);
  }

  async setEnabled(id: string, enabled: boolean): Promise<void> {
    // 上游 DAO 签名 `setEnabled(id, enabled, updatedAt = System.currentTimeMillis())`。
    await BookMarkingDao.setEnabled(appContext(), id, enabled, Date.now());
  }

  async delete(id: string): Promise<void> {
    await BookMarkingDao.delete(appContext(), id);
  }
}
