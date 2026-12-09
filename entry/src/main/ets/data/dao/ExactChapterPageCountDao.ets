/**
 * 上游 `data/dao/ExactChapterPageCountDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { ExactChapterPageCount } from '../entities/ExactChapterPageCount';

export class ExactChapterPageCountDao {
  /**
   * 上游 `@Query("select * from exact_chapter_page_counts where bookId = :bookId and layoutSignature = :layoutSignature and engineVersion = :engineVersion")`
   * `suspend fun getByLayout( bookId: String, layoutSignature: Long, engineVersion: Int, ): List<ExactChapterPageCountEntity>`
   */
  static async getByLayout(context: Context, bookId: string, layoutSignature: number, engineVersion: number): Promise<ExactChapterPageCount[]> {
    const sql: string = 'select * from exact_chapter_page_counts where bookId = ? and layoutSignature = ? and engineVersion = ?';
    const args: RdbValue[] = [bookId, layoutSignature, engineVersion];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ExactChapterPageCount[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ExactChapterPageCountDao.readExactChapterPageCount(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("delete from exact_chapter_page_counts where bookId = :bookId and chapterId = :chapterId")`
   * `suspend fun deleteChapter(bookId: String, chapterId: String)`
   */
  static async deleteChapter(context: Context, bookId: string, chapterId: string): Promise<void> {
    const sql: string = 'delete from exact_chapter_page_counts where bookId = ? and chapterId = ?';
    const args: RdbValue[] = [bookId, chapterId];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun upsert(entity: ExactChapterPageCountEntity)`
   */
  static async upsert(context: Context, entity: ExactChapterPageCount): Promise<void> {
    const sql: string = 'insert or replace into `exact_chapter_page_counts` (`bookId`, `chapterId`, `chapterIndex`, `contentHash`, `layoutSignature`, `engineVersion`, `pageCount`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      entity.bookId,
      entity.chapterId,
      entity.chapterIndex,
      entity.contentHash,
      entity.layoutSignature,
      entity.engineVersion,
      entity.pageCount,
      entity.updatedAt,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  private static readExactChapterPageCount(resultSet: relationalStore.ResultSet): ExactChapterPageCount {
    return {
      bookId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookId')),
      chapterId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'chapterId')),
      chapterIndex: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'chapterIndex')),
      contentHash: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'contentHash')),
      layoutSignature: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'layoutSignature')),
      engineVersion: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'engineVersion')),
      pageCount: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'pageCount')),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt')),
    };
  }
}
