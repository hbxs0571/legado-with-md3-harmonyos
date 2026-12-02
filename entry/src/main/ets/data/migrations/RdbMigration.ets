import { relationalStore } from '@kit.ArkData';

/**
 * 单版迁移的契约。
 *
 * 对齐上游 Room 的 `Migration(from, to)`：一版一个文件、一个对象，只描述
 * 「从 version-1 升到 version 要做什么」。RdbSchema.ensure() 负责建表，
 * 这里只负责**补列与改数据**——建表语句全是 IF NOT EXISTS，补列不是。
 *
 * 为什么必须与 ensure() 分开：
 * 1. `CREATE TABLE IF NOT EXISTS` 对老库里的既有表不生效，新加的列不会被补上；
 * 2. 补列语句在 SQLite 里只能靠 `ALTER TABLE ... ADD COLUMN`，重复执行会抛
 *    duplicate column，靠吞异常做幂等虽然能跑，但**看不出这一列是哪一版加的**，
 *    也没法回答「用户的库现在停在哪一版」。
 *
 * 因此规则是：建表归 RdbSchema，补列/改数据归 migrations，一版一个文件，
 * 文件名前缀即目标版本号（`v23_xxx.ets` 表示「升到 23 要做的」）。
 */
export interface RdbMigration {
  /** 本迁移完成后库应处于的版本号。 */
  readonly toVersion: number;
  /** 一句话说明这一版做了什么，写进升级日志便于事后排查。 */
  readonly description: string;
  /**
   * 执行迁移。必须幂等：同一版本被重复执行不应报错。
   *
   * 实现方式由各版本自己决定（吞 duplicate column 或先查 PRAGMA），
   * 但**不许**假设「只会跑一次」——用户可能从任意旧版本直接升到最新。
   */
  run(store: relationalStore.RdbStore): Promise<void>;
}
