/**
 * 上游 `data/dao/CookieDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { Cookie } from '../entities/Cookie';

export class CookieDao {
  /**
   * 上游 `@Query("SELECT * FROM cookies Where url = :url")`
   * `fun get(url: String): Cookie?`
   */
  static async get(context: Context, url: string): Promise<Cookie | undefined> {
    const sql: string = 'SELECT * FROM cookies Where url = ?';
    const args: RdbValue[] = [url];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return CookieDao.readCookie(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select * from cookies where url like '%|%'")`
   * `fun getOkHttpCookies(): List<Cookie>`
   */
  static async getOkHttpCookies(context: Context): Promise<Cookie[]> {
    const sql: string = 'select * from cookies where url like \'%|%\'';
    const resultSet = await RdbQuery.query(context, sql);
    const list: Cookie[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(CookieDao.readCookie(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("delete from cookies where url = :url")`
   * `fun delete(url: String)`
   */
  static async delete(context: Context, url: string): Promise<void> {
    const sql: string = 'delete from cookies where url = ?';
    const args: RdbValue[] = [url];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("delete from cookies where url like '%|%'")`
   * `fun deleteOkHttp()`
   */
  static async deleteOkHttp(context: Context): Promise<void> {
    const sql: string = 'delete from cookies where url like \'%|%\'';
    await RdbQuery.execute(context, sql);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insert(vararg cookie: Cookie)`
   */
  static async insert(context: Context, cookie: Cookie[]): Promise<void> {
    const sql: string = 'insert or replace into `cookies` (`url`, `cookie`) values (?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of cookie) {
        const args: RdbValue[] = [
          item.url,
          item.cookie,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Update fun update(vararg cookie: Cookie)`
   */
  static async update(context: Context, cookie: Cookie[]): Promise<void> {
    const sql: string = 'update `cookies` set `cookie` = ? where `url` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of cookie) {
        const args: RdbValue[] = [
          item.cookie,
          item.url,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  private static readCookie(resultSet: relationalStore.ResultSet): Cookie {
    return {
      url: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'url')),
      cookie: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'cookie')),
    };
  }
}
