/**
 * `BookContentProcessGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/BookContentProcessRepository.kt`：
 *
 * ```kotlin
 * override suspend fun getForChapter(bookUrl, chapterIndex) = dao.getForChapter(...)
 * override fun flowForChapter(...) = dao.flowForChapter(...)
 * override suspend fun nextOrder(bookUrl: String) = dao.maxOrder(bookUrl) + 1
 * override suspend fun upsert(process) = dao.upsert(process)
 * override suspend fun setEnabled(id, enabled) = dao.setEnabled(id, enabled, System.currentTimeMillis())
 * override suspend fun delete(id) = dao.markDeleted(id)
 * ```
 *
 * 两处不是直转：
 * - `nextOrder` = `maxOrder(bookUrl) + 1`（上游没有单独的 maxOrder 网关方法）；
 * - `delete` 走 `markDeleted`（软删，status 置 3），不是物理删行。
 *
 * 本地另有 `data/BookContentProcessRepository`，那是带内存缓存的仓储；
 * 网关这里直连 DAO，避免缓存与库两份状态（上游网关也只依赖 dao）。
 */
import { BookContentProcess } from '../../model/BookContentProcess';
import { BookContentProcessDao } from '../../data/dao/BookContentProcessDao';
import { BookContentProcessGateway } from '../../domain/gateway/BookContentProcessGateway';
import { appContext } from '../AppContext';

export class BookContentProcessGatewayImpl implements BookContentProcessGateway {
  async getForChapter(bookUrl: string, chapterIndex: number | undefined): Promise<BookContentProcess[]> {
    return BookContentProcessDao.getForChapter(appContext(), bookUrl, chapterIndex);
  }

  async flowForChapter(bookUrl: string, chapterIndex: number | undefined): Promise<BookContentProcess[]> {
    return BookContentProcessDao.flowForChapter(appContext(), bookUrl, chapterIndex);
  }

  /** 上游 `nextOrder(bookUrl) = dao.maxOrder(bookUrl) + 1`。 */
  async nextOrder(bookUrl: string): Promise<number> {
    const maxOrder: number = await BookContentProcessDao.maxOrder(appContext(), bookUrl);
    return maxOrder + 1;
  }

  async upsert(process: BookContentProcess): Promise<void> {
    await BookContentProcessDao.upsert(appContext(), process);
  }

  async setEnabled(id: string, enabled: boolean): Promise<void> {
    await BookContentProcessDao.setEnabled(appContext(), id, enabled, Date.now());
  }

  /** 上游 `delete(id) = dao.markDeleted(id)`：软删除，不物理删行。 */
  async delete(id: string): Promise<void> {
    await BookContentProcessDao.markDeleted(appContext(), id, Date.now());
  }
}
