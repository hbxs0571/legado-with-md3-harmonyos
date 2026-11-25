import { relationalStore } from '@kit.ArkData';
import { RssReadRecord } from '../model/RssReadRecord';
import { RdbCodec } from './RdbCodec';
import { RdbSchema } from './RdbSchema';
import { RdbStore } from './RdbStore';

/**
 * RSS 阅读记录仓储，对齐上游 `data/dao/RssReadRecordDao.kt`（27 行）。
 *
 * 四个方法逐一照抄：insertRecord（IGNORE）/ getRecords（按 readTime 倒序）/ countRecords / deleteAllRecord。
 * 另外补两个上游 RssSortViewModel 直接用到、但 DAO 里没有的查询：
 * ① `insertRecord` 之外还需要「按 record 查一条」用于阅读页回填进度（上游走 `rssReadRecordDao.get`，
 *    实际定义在 `RssStarDao` 的姊妹查询里，本地单独补）；
 * ② 文章列表左连接读 read 标记，靠 rssReadRecords 的 origin 索引（见 RdbSchema）。
 */
export class RssReadRecordRepository {
  private static readonly insertSql: string =
    'INSERT OR IGNORE INTO `rssReadRecords` ' +
    '(`record`, `title`, `readTime`, `read`, `origin`, `sort`, `image`, `type`, `durPos`, `pubDate`) ' +
    'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
  private static readonly upsertSql: string =
    'INSERT OR REPLACE INTO `rssReadRecords` ' +
    '(`record`, `title`, `readTime`, `read`, `origin`, `sort`, `image`, `type`, `durPos`, `pubDate`) ' +
    'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';

  /** 插入阅读记录；对齐上游 insertRecord（OnConflictStrategy.IGNORE，已读过不覆盖首次时间）。 */
  static async insertRecord(context: Context, record: RssReadRecord): Promise<void> {
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    await store.executeSql(RssReadRecordRepository.insertSql, RssReadRecordRepository.argsOf(record));
  }

  /** 覆盖写阅读记录；上游没有同名方法，本地阅读页回填 durPos 需要它（语义同 @Update 全字段覆盖）。 */
  static async upsertRecord(context: Context, record: RssReadRecord): Promise<void> {
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    await store.executeSql(RssReadRecordRepository.upsertSql, RssReadRecordRepository.argsOf(record));
  }

  /** 全部记录，按 readTime 倒序；对齐上游 getRecords。 */
  static async getRecords(context: Context): Promise<RssReadRecord[]> {
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    const resultSet = await store.querySql(
      'SELECT `record`, `title`, `readTime`, `read`, `origin`, `sort`, `image`, `type`, `durPos`, `pubDate` ' +
        'FROM `rssReadRecords` ORDER BY `readTime` DESC');
    try {
      return RssReadRecordRepository.readAll(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /** 按 record 取单条；阅读页回填 durPos / sort 用。 */
  static async find(context: Context, record: string): Promise<RssReadRecord | undefined> {
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    const resultSet = await store.querySql(
      'SELECT `record`, `title`, `readTime`, `read`, `origin`, `sort`, `image`, `type`, `durPos`, `pubDate` ' +
        'FROM `rssReadRecords` WHERE `record` = ? LIMIT 1', [record]);
    try {
      const rows = RssReadRecordRepository.readAll(resultSet);
      return rows.length > 0 ? rows[0] : undefined;
    } finally {
      resultSet.close();
    }
  }

  /** 记录总数；对齐上游 countRecords。 */
  static async countRecords(context: Context): Promise<number> {
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    const resultSet = await store.querySql('SELECT count(1) AS `total` FROM `rssReadRecords`');
    try {
      if (!resultSet.goToNextRow()) {
        return 0;
      }
      return RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'total'), 0);
    } finally {
      resultSet.close();
    }
  }

  /** 清空全部记录；对齐上游 deleteAllRecord。 */
  static async deleteAllRecord(context: Context): Promise<void> {
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    await store.executeSql('DELETE FROM `rssReadRecords`');
  }

  private static argsOf(record: RssReadRecord): (string | number | null)[] {
    return [
      record.record, record.title ?? null, record.readTime ?? null, record.read ? 1 : 0,
      record.origin, record.sort, record.image ?? null, record.type, record.durPos,
      record.pubDate ?? null
    ];
  }

  private static readAll(resultSet: relationalStore.ResultSet): RssReadRecord[] {
    const recordIndex = RdbCodec.column(resultSet, 'record');
    const titleIndex = RdbCodec.column(resultSet, 'title');
    const readTimeIndex = RdbCodec.column(resultSet, 'readTime');
    const readIndex = RdbCodec.column(resultSet, 'read');
    const originIndex = RdbCodec.column(resultSet, 'origin');
    const sortIndex = RdbCodec.column(resultSet, 'sort');
    const imageIndex = RdbCodec.column(resultSet, 'image');
    const typeIndex = RdbCodec.column(resultSet, 'type');
    const durPosIndex = RdbCodec.column(resultSet, 'durPos');
    const pubDateIndex = RdbCodec.column(resultSet, 'pubDate');
    const records: RssReadRecord[] = [];
    while (resultSet.goToNextRow()) {
      const record: RssReadRecord = {
        record: RdbCodec.text(resultSet, recordIndex),
        title: RdbCodec.optionalText(resultSet, titleIndex),
        readTime: RdbCodec.optionalInteger(resultSet, readTimeIndex),
        read: RdbCodec.boolean(resultSet, readIndex, true),
        origin: RdbCodec.text(resultSet, originIndex),
        sort: RdbCodec.text(resultSet, sortIndex),
        image: RdbCodec.optionalText(resultSet, imageIndex),
        type: RdbCodec.integer(resultSet, typeIndex, 0),
        durPos: RdbCodec.integer(resultSet, durPosIndex, 0),
        pubDate: RdbCodec.optionalText(resultSet, pubDateIndex)
      };
      records.push(record);
    }
    return records;
  }
}
