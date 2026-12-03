/**
 * `AppStartupGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/AppStartupRepository.kt`：
 *
 * ```kotlin
 * class AppStartupRepository(private val appDatabase: AppDatabase) : AppStartupGateway {
 *     override suspend fun deleteNotShelfBooks() {
 *         appDatabase.bookDao.deleteNotShelfBook()
 *     }
 * }
 * ```
 *
 * 本地把 DAO 调用收在 `data/dao/BookDao.ets` 的 `deleteNotShelfBook(context)` 上，
 * SQL 与上游 `BookDao.kt` 同口径（`delete from books where type & 1024 > 0`，
 * `BookType.notShelf` = 0b100_0000_0000 = 1024）。
 */
import { AppStartupGateway } from '../../domain/gateway/AppStartupGateway';
import { BookDao } from '../../data/dao/BookDao';
import { appContext } from '../AppContext';

export class AppStartupGatewayImpl implements AppStartupGateway {
  async deleteNotShelfBooks(): Promise<void> {
    await BookDao.deleteNotShelfBook(appContext());
  }
}
