/**
 * 上游 `data/dao/RssReadRecordDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { RssReadRecord } from '../../model/RssReadRecord';

export class RssReadRecordDao {
  /**
   * 上游 `@Query("select * from rssReadRecords order by readTime desc")`
   * `fun getRecords(): List<RssReadRecord>`
   */
  static async getRecords(context: Context): Promise<RssReadRecord[]> {
    const sql: string = 'select * from rssReadRecords order by readTime desc';
    const resultSet = await RdbQuery.query(context, sql);
    const list: RssReadRecord[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(RssReadRecordDao.readRssReadRecord(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select count(1) from rssReadRecords")`
   * `val countRecords: Int`
   */
  static async countRecords(context: Context): Promise<number> {
    const sql: string = 'select count(1) from rssReadRecords';
    const resultSet = await RdbQuery.query(context, sql);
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
   * 上游 `@Query("delete from rssReadRecords")`
   * `fun deleteAllRecord()`
   */
  static async deleteAllRecord(context: Context): Promise<void> {
    const sql: string = 'delete from rssReadRecords';
    await RdbQuery.execute(context, sql);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.IGNORE) fun insertRecord(vararg rssReadRecord: RssReadRecord)`
   */
  static async insertRecord(context: Context, rssReadRecord: RssReadRecord[]): Promise<void> {
    const sql: string = 'insert or ignore into `rssReadRecords` (`record`, `title`, `readTime`, `read`, `origin`, `sort`, `image`, `type`, `durPos`, `pubDate`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of rssReadRecord) {
        const args: RdbValue[] = [
          item.record,
          item.title ?? null,
          item.readTime ?? null,
          item.read,
          item.origin,
          item.sort,
          item.image ?? null,
          item.type,
          item.durPos,
          item.pubDate ?? null,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 本地扩展（上游 `RssReadRecordDao` 没有）：按主键 record 取单条。
   *
   * 上游阅读页回填 durPos / sort 时是在 `getRecords()` 的结果里按 record 找，
   * 本地阅读页只关心当前这一篇，全表读一遍代价过大；record 是主键，本身即索引。
   */
  static async find(context: Context, record: string): Promise<RssReadRecord | undefined> {
    const sql: string = 'select * from rssReadRecords where record = ? limit 1';
    const args: RdbValue[] = [record];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return RssReadRecordDao.readRssReadRecord(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 本地扩展（上游 `RssReadRecordDao` 没有）：覆盖写一条阅读记录。
   *
   * 上游阅读页改 durPos 走 `@Update` 全字段覆盖；本地没有 Room 的 `@Update`，
   * 用 `insert or replace` 表达同一语义（主键相同即整行替换）。
   */
  static async upsertRecord(context: Context, rssReadRecord: RssReadRecord): Promise<void> {
    const sql: string = 'insert or replace into `rssReadRecords` (`record`, `title`, `readTime`, `read`, `origin`, `sort`, `image`, `type`, `durPos`, `pubDate`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      rssReadRecord.record,
      rssReadRecord.title ?? null,
      rssReadRecord.readTime ?? null,
      rssReadRecord.read,
      rssReadRecord.origin,
      rssReadRecord.sort,
      rssReadRecord.image ?? null,
      rssReadRecord.type,
      rssReadRecord.durPos,
      rssReadRecord.pubDate ?? null,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  private static readRssReadRecord(resultSet: relationalStore.ResultSet): RssReadRecord {
    return {
      record: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'record')),
      title: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'title')),
      readTime: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'readTime')),
      read: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'read')),
      origin: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'origin')),
      sort: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'sort')),
      image: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'image')),
      type: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'type')),
      durPos: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'durPos')),
      pubDate: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'pubDate')),
    };
  }
}
