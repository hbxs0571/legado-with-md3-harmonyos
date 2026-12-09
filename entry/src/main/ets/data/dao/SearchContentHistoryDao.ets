/**
 * 上游 `data/dao/SearchContentHistoryDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { SearchContentHistory } from '../entities/SearchContentHistory';

export class SearchContentHistoryDao {
  /**
   * 上游 `@Query("SELECT * FROM search_content_history ORDER BY time DESC")`
   * `fun getAll(): Flow<List<SearchContentHistory>>`
   */
  static async getAll(context: Context): Promise<SearchContentHistory[]> {
    const sql: string = 'SELECT * FROM search_content_history ORDER BY time DESC';
    const resultSet = await RdbQuery.query(context, sql);
    const list: SearchContentHistory[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(SearchContentHistoryDao.readSearchContentHistory(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM search_content_history WHERE bookName = :bookName AND bookAuthor = :bookAuthor ORDER BY time DESC")`
   * `fun getByBook(bookName: String, bookAuthor: String): Flow<List<SearchContentHistory>>`
   */
  static async getByBook(context: Context, bookName: string, bookAuthor: string): Promise<SearchContentHistory[]> {
    const sql: string = 'SELECT * FROM search_content_history WHERE bookName = ? AND bookAuthor = ? ORDER BY time DESC';
    const args: RdbValue[] = [bookName, bookAuthor];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: SearchContentHistory[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(SearchContentHistoryDao.readSearchContentHistory(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("DELETE FROM search_content_history WHERE id = :id")`
   * `suspend fun delete(id: Long)`
   */
  static async delete(context: Context, id: number): Promise<void> {
    const sql: string = 'DELETE FROM search_content_history WHERE id = ?';
    const args: RdbValue[] = [id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("DELETE FROM search_content_history WHERE bookName = :bookName AND bookAuthor = :bookAuthor")`
   * `suspend fun deleteByBook(bookName: String, bookAuthor: String)`
   */
  static async deleteByBook(context: Context, bookName: string, bookAuthor: string): Promise<void> {
    const sql: string = 'DELETE FROM search_content_history WHERE bookName = ? AND bookAuthor = ?';
    const args: RdbValue[] = [bookName, bookAuthor];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("DELETE FROM search_content_history")`
   * `suspend fun deleteAll()`
   */
  static async deleteAll(context: Context): Promise<void> {
    const sql: string = 'DELETE FROM search_content_history';
    await RdbQuery.execute(context, sql);
  }

  /**
   * 上游 `@Query("SELECT * FROM search_content_history WHERE bookName = :bookName AND bookAuthor = :bookAuthor AND `query` = :query")`
   * `suspend fun get(bookName: String, bookAuthor: String, query: String): SearchContentHistory?`
   */
  static async get(context: Context, bookName: string, bookAuthor: string, query: string): Promise<SearchContentHistory | undefined> {
    const sql: string = 'SELECT * FROM search_content_history WHERE bookName = ? AND bookAuthor = ? AND `query` = ?';
    const args: RdbValue[] = [bookName, bookAuthor, query];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return SearchContentHistoryDao.readSearchContentHistory(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insert(searchContentHistory: SearchContentHistory)`
   */
  static async insert(context: Context, searchContentHistory: SearchContentHistory): Promise<void> {
    const sql: string = 'insert or replace into `search_content_history` (`id`, `bookName`, `bookAuthor`, `query`, `time`) values (?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      searchContentHistory.id === undefined || searchContentHistory.id === 0 ? null : searchContentHistory.id,
      searchContentHistory.bookName ?? null,
      searchContentHistory.bookAuthor ?? null,
      searchContentHistory.query,
      searchContentHistory.time,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  private static readSearchContentHistory(resultSet: relationalStore.ResultSet): SearchContentHistory {
    return {
      id: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'id')),
      bookName: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'bookName')) ?? null,
      bookAuthor: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'bookAuthor')) ?? null,
      query: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'query')),
      time: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'time')),
    };
  }
}
