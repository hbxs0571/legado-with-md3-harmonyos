import { RssReadRecord } from '../model/RssReadRecord';
import { RssReadRecordDao } from './dao/RssReadRecordDao';

/**
 * RSS 阅读记录仓储，对齐上游 `data/dao/RssReadRecordDao.kt`（27 行）。
 *
 * SQL 全部下沉到 `RssReadRecordDao`，本类只保留界面侧的组合语义：
 * ① `insertRecord`（IGNORE，已读过不覆盖首次时间）；
 * ② `upsertRecord` 供阅读页回填 durPos / sort（上游走 `@Update` 全字段覆盖）；
 * ③ `find` 按 record 取单条，阅读页只关心当前这一篇，不整表读；
 * ④ `getRecords`（按 readTime 倒序）/ `countRecords` / `deleteAllRecord` 照上游。
 */
export class RssReadRecordRepository {
  /** 插入阅读记录；对齐上游 insertRecord（OnConflictStrategy.IGNORE，已读过不覆盖首次时间）。 */
  static async insertRecord(context: Context, record: RssReadRecord): Promise<void> {
    await RssReadRecordDao.insertRecord(context, [record]);
  }

  /** 覆盖写阅读记录；语义同上游 `@Update` 全字段覆盖（主键相同即整行替换）。 */
  static async upsertRecord(context: Context, record: RssReadRecord): Promise<void> {
    await RssReadRecordDao.upsertRecord(context, record);
  }

  /** 全部记录，按 readTime 倒序；对齐上游 getRecords。 */
  static async getRecords(context: Context): Promise<RssReadRecord[]> {
    return RssReadRecordDao.getRecords(context);
  }

  /** 按 record 取单条；阅读页回填 durPos / sort 用。 */
  static async find(context: Context, record: string): Promise<RssReadRecord | undefined> {
    return RssReadRecordDao.find(context, record);
  }

  /** 记录总数；对齐上游 countRecords。 */
  static async countRecords(context: Context): Promise<number> {
    return RssReadRecordDao.countRecords(context);
  }

  /** 清空全部记录；对齐上游 deleteAllRecord。 */
  static async deleteAllRecord(context: Context): Promise<void> {
    await RssReadRecordDao.deleteAllRecord(context);
  }
}
