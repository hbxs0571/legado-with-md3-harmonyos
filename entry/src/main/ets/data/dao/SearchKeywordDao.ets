/**
 * 上游 `data/dao/SearchKeywordDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { SearchKeyword } from '../../model/SearchKeyword';

export class SearchKeywordDao {
  /**
   * 上游 `@Query("SELECT * FROM search_keywords")`
   * `val all: List<SearchKeyword>`
   */
  static async all(context: Context): Promise<SearchKeyword[]> {
    const sql: string = 'SELECT * FROM search_keywords';
    const resultSet = await RdbQuery.query(context, sql);
    const list: SearchKeyword[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(SearchKeywordDao.readSearchKeyword(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM search_keywords ORDER BY usage DESC")`
   * `fun flowByUsage(): Flow<List<SearchKeyword>>`
   */
  static async flowByUsage(context: Context): Promise<SearchKeyword[]> {
    const sql: string = 'SELECT * FROM search_keywords ORDER BY usage DESC';
    const resultSet = await RdbQuery.query(context, sql);
    const list: SearchKeyword[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(SearchKeywordDao.readSearchKeyword(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM search_keywords ORDER BY lastUseTime DESC")`
   * `fun flowByTime(): Flow<List<SearchKeyword>>`
   */
  static async flowByTime(context: Context): Promise<SearchKeyword[]> {
    const sql: string = 'SELECT * FROM search_keywords ORDER BY lastUseTime DESC';
    const resultSet = await RdbQuery.query(context, sql);
    const list: SearchKeyword[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(SearchKeywordDao.readSearchKeyword(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM search_keywords where word like '%'||:key||'%' ORDER BY usage DESC")`
   * `fun flowSearch(key: String): Flow<List<SearchKeyword>>`
   */
  static async flowSearch(context: Context, key: string): Promise<SearchKeyword[]> {
    const sql: string = 'SELECT * FROM search_keywords where word like \'%\'||?||\'%\' ORDER BY usage DESC';
    const args: RdbValue[] = [key];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: SearchKeyword[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(SearchKeywordDao.readSearchKeyword(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from search_keywords where word = :key")`
   * `fun get(key: String): SearchKeyword?`
   */
  static async get(context: Context, key: string): Promise<SearchKeyword | undefined> {
    const sql: string = 'select * from search_keywords where word = ?';
    const args: RdbValue[] = [key];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return SearchKeywordDao.readSearchKeyword(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("DELETE FROM search_keywords")`
   * `fun deleteAll()`
   */
  static async deleteAll(context: Context): Promise<void> {
    const sql: string = 'DELETE FROM search_keywords';
    await RdbQuery.execute(context, sql);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insert(vararg keywords: SearchKeyword)`
   */
  static async insert(context: Context, keywords: SearchKeyword[]): Promise<void> {
    const sql: string = 'insert or replace into `search_keywords` (`word`, `usage`, `lastUseTime`) values (?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of keywords) {
        const args: RdbValue[] = [
          item.word,
          item.usage,
          item.lastUseTime,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Update fun update(vararg keywords: SearchKeyword)`
   */
  static async update(context: Context, keywords: SearchKeyword[]): Promise<void> {
    const sql: string = 'update `search_keywords` set `usage` = ?, `lastUseTime` = ? where `word` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of keywords) {
        const args: RdbValue[] = [
          item.usage,
          item.lastUseTime,
          item.word,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Delete fun delete(vararg keywords: SearchKeyword)`
   */
  static async delete(context: Context, keywords: SearchKeyword[]): Promise<void> {
    const sql: string = 'delete from `search_keywords` where `word` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of keywords) {
        const args: RdbValue[] = [item.word];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  private static readSearchKeyword(resultSet: relationalStore.ResultSet): SearchKeyword {
    return {
      word: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'word')),
      usage: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'usage')),
      lastUseTime: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'lastUseTime')),
    };
  }
}
