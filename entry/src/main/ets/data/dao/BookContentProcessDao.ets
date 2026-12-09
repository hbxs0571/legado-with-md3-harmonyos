/**
 * 上游 `data/dao/BookContentProcessDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { BookContentProcess } from '../../model/BookContentProcess';

export class BookContentProcessDao {
  /**
   * 上游 `@Query("select * from book_content_processes         where bookUrl = :bookUrl           and (:chapterIndex is null or chapterIndex is null or chapterIndex = :chapterIndex)           and status != ${BookContentProcess.STATUS_DELETED}         order by sortOrder, createdAt")`
   * `suspend fun getForChapter(bookUrl: String, chapterIndex: Int?): List<BookContentProcess>`
   */
  static async getForChapter(context: Context, bookUrl: string, chapterIndex: number | undefined): Promise<BookContentProcess[]> {
    const sql: string = 'select * from book_content_processes\n        where bookUrl = ?\n          and (? is null or chapterIndex is null or chapterIndex = ?)\n          and status != 3\n        order by sortOrder, createdAt';
    const args: RdbValue[] = [bookUrl, chapterIndex ?? null, chapterIndex ?? null];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookContentProcess[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookContentProcessDao.readBookContentProcess(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_content_processes         where bookUrl = :bookUrl           and (:chapterIndex is null or chapterIndex is null or chapterIndex = :chapterIndex)           and status != ${BookContentProcess.STATUS_DELETED}         order by sortOrder, createdAt")`
   * `fun getForChapterSync(bookUrl: String, chapterIndex: Int?): List<BookContentProcess>`
   */
  static async getForChapterSync(context: Context, bookUrl: string, chapterIndex: number | undefined): Promise<BookContentProcess[]> {
    const sql: string = 'select * from book_content_processes\n        where bookUrl = ?\n          and (? is null or chapterIndex is null or chapterIndex = ?)\n          and status != 3\n        order by sortOrder, createdAt';
    const args: RdbValue[] = [bookUrl, chapterIndex ?? null, chapterIndex ?? null];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookContentProcess[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookContentProcessDao.readBookContentProcess(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_content_processes         where bookUrl = :bookUrl           and (:chapterIndex is null or chapterIndex is null or chapterIndex = :chapterIndex)           and status != ${BookContentProcess.STATUS_DELETED}         order by sortOrder, createdAt")`
   * `fun flowForChapter(bookUrl: String, chapterIndex: Int?): Flow<List<BookContentProcess>>`
   */
  static async flowForChapter(context: Context, bookUrl: string, chapterIndex: number | undefined): Promise<BookContentProcess[]> {
    const sql: string = 'select * from book_content_processes\n        where bookUrl = ?\n          and (? is null or chapterIndex is null or chapterIndex = ?)\n          and status != 3\n        order by sortOrder, createdAt';
    const args: RdbValue[] = [bookUrl, chapterIndex ?? null, chapterIndex ?? null];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookContentProcess[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookContentProcessDao.readBookContentProcess(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select coalesce(max(sortOrder), 0) from book_content_processes where bookUrl = :bookUrl")`
   * `suspend fun maxOrder(bookUrl: String): Int`
   */
  static async maxOrder(context: Context, bookUrl: string): Promise<number> {
    const sql: string = 'select coalesce(max(sortOrder), 0) from book_content_processes where bookUrl = ?';
    const args: RdbValue[] = [bookUrl];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return 0;
      }
      return RdbCodec.integer(resultSet, 0);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("update book_content_processes set enabled = :enabled, updatedAt = :updatedAt where id = :id")`
   * `suspend fun setEnabled(id: String, enabled: Boolean, updatedAt: Long = System.currentTimeMillis())`
   */
  static async setEnabled(context: Context, id: string, enabled: boolean, updatedAt: number): Promise<void> {
    const sql: string = 'update book_content_processes set enabled = ?, updatedAt = ? where id = ?';
    const args: RdbValue[] = [enabled, updatedAt, id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("update book_content_processes set status = ${BookContentProcess.STATUS_DELETED}, updatedAt = :updatedAt where id = :id")`
   * `suspend fun markDeleted(id: String, updatedAt: Long = System.currentTimeMillis())`
   */
  static async markDeleted(context: Context, id: string, updatedAt: number): Promise<void> {
    const sql: string = 'update book_content_processes set status = 3, updatedAt = ? where id = ?';
    const args: RdbValue[] = [updatedAt, id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun upsert(process: BookContentProcess)`
   */
  static async upsert(context: Context, process: BookContentProcess): Promise<void> {
    const sql: string = 'insert or replace into `book_content_processes` (`id`, `bookUrl`, `chapterIndex`, `kind`, `stage`, `target`, `anchorJson`, `actionJson`, `styleJson`, `source`, `aiArtifactId`, `sourceContentHash`, `enabled`, `sortOrder`, `status`, `schemaVersion`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      process.id,
      process.bookUrl,
      process.chapterIndex ?? null,
      process.kind,
      process.stage,
      process.target,
      process.anchorJson,
      process.actionJson,
      process.styleJson ?? null,
      process.source,
      process.aiArtifactId ?? null,
      process.sourceContentHash ?? null,
      process.enabled,
      process.sortOrder,
      process.status,
      process.schemaVersion,
      process.createdAt,
      process.updatedAt,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 本地扩展（上游 `BookContentProcessDao` 没有）：清空整表。
   *
   * 上游的「整表替换」是在 ViewModel 里调 `deleteAll` 之类的派生方法，
   * 本地仓储的 save / restore / import 路径统一走「先清空再逐条写」，
   * 需要一条明确的清空语句（而不是在仓储里裸写 SQL）。
   */
  static async deleteAll(context: Context): Promise<void> {
    const sql: string = 'delete from `book_content_processes`';
    await RdbQuery.execute(context, sql);
  }

  /**
   * 本地扩展（上游 `BookContentProcessDao` 没有全表查询）：整表读入缓存用。
   *
   * 本地仓储 `BookContentProcessRepository.load()` 要把整表装进内存缓存，
   * 再按 `getForChapter` 的语义在缓存上过滤；上游是每次查询直连 DB，
   * 所以上游不需要这条语句。排序与 `getForChapter` 一致（sortOrder, createdAt）。
   */
  static async all(context: Context): Promise<BookContentProcess[]> {
    const sql: string = 'select * from book_content_processes order by sortOrder, createdAt';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookContentProcess[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookContentProcessDao.readBookContentProcess(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  private static readBookContentProcess(resultSet: relationalStore.ResultSet): BookContentProcess {
    return {
      id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id')),
      bookUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookUrl')),
      chapterIndex: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'chapterIndex')) ?? null,
      kind: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'kind')),
      stage: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'stage')),
      target: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'target')),
      anchorJson: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'anchorJson')),
      actionJson: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'actionJson')),
      styleJson: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'styleJson')) ?? null,
      source: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'source')),
      aiArtifactId: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'aiArtifactId')) ?? null,
      sourceContentHash: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'sourceContentHash')) ?? null,
      enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled')),
      sortOrder: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'sortOrder')),
      status: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'status')),
      schemaVersion: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'schemaVersion')),
      createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt')),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt')),
    };
  }
}
