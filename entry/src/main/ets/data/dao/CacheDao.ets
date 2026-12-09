import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { Cache } from '../entities/Cache';

/**
 * 上游 `CacheDao`（`app/src/main/java/io/legado/app/data/dao/CacheDao.kt`）的本地实现。
 *
 * 上游是 Room `@Dao` 接口，方法体由注解处理器生成；本地没有注解处理器，
 * 因此每个方法在这里手写 SQL 与结果映射，**SQL 原文照搬上游，不改写**。
 *
 * 表 `caches` 的主键列名 `key` 是 SQL 关键字，所有语句里都必须加反引号。
 */
export class CacheDao {
  /** 上游 `@Query("select * from caches where \`key\` = :key") fun get(key: String): Cache?`。 */
  static async get(context: Context, key: string): Promise<Cache | undefined> {
    const resultSet = await RdbQuery.query(context,
      'select * from caches where `key` = ?', [key]);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return CacheDao.readCache(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select value from caches where \`key\` = :key and (deadline = 0 or deadline > :now)")
   * fun get(key: String, now: Long): String?`。
   */
  static async getValue(context: Context, key: string, now: number): Promise<string | undefined> {
    const resultSet = await RdbQuery.query(context,
      'select value from caches where `key` = ? and (deadline = 0 or deadline > ?)', [key, now]);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'value'));
    } finally {
      resultSet.close();
    }
  }

  /** 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insert(vararg cache: Cache)`。 */
  static async insert(context: Context, ...caches: Cache[]): Promise<void> {
    await RdbQuery.inTransaction(context, async () => {
      for (const cache of caches) {
        await RdbQuery.execute(context,
          'insert or replace into caches (`key`, `value`, `deadline`) values (?, ?, ?)',
          [cache.key, cache.value, cache.deadline]);
      }
    });
  }

  /** 上游 `@Query("delete from caches where \`key\` = :key") fun delete(key: String)`。 */
  static async delete(context: Context, key: string): Promise<void> {
    await RdbQuery.execute(context, 'delete from caches where `key` = ?', [key]);
  }

  /**
   * 上游 `@Query("delete from caches where \`key\` like 'v_' || :key || '_%'
   * or \`key\` = 'userInfo_' || :key or \`key\` = 'loginHeader_' || :key
   * or \`key\` = 'sourceVariable_' || :key") fun deleteSourceVariables(key: String)`。
   *
   * 书源被删/改时清掉它的全部变量与登录态。
   */
  static async deleteSourceVariables(context: Context, key: string): Promise<void> {
    await RdbQuery.execute(context,
      "delete from caches where `key` like 'v_' || ? || '_%'" +
        " or `key` = 'userInfo_' || ?" +
        " or `key` = 'loginHeader_' || ?" +
        " or `key` = 'sourceVariable_' || ?",
      [key, key, key, key]);
  }

  /** 上游 `@Query("delete from caches where deadline > 0 and deadline < :now") fun clearDeadline(now: Long)`。 */
  static async clearDeadline(context: Context, now: number): Promise<void> {
    await RdbQuery.execute(context, 'delete from caches where deadline > 0 and deadline < ?', [now]);
  }

  /** 按列名读出一行 `caches`（key, value, deadline）。 */
  private static readCache(resultSet: relationalStore.ResultSet): Cache {
    return {
      key: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'key')),
      // caches.value 可空（上游 `Cache.value: String?`），optionalText 的 undefined 在这里要还原成 null。
      value: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'value')) ?? null,
      deadline: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'deadline'))
    };
  }
}
