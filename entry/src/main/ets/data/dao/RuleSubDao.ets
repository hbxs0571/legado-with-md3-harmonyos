/**
 * 上游 `data/dao/RuleSubDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { RuleSub } from '../../model/RuleSub';

export class RuleSubDao {
  /**
   * 上游 `@Query("select * from ruleSubs order by customOrder")`
   * `val all: List<RuleSub>`
   */
  static async all(context: Context): Promise<RuleSub[]> {
    const sql: string = 'select * from ruleSubs order by customOrder';
    const resultSet = await RdbQuery.query(context, sql);
    const list: RuleSub[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(RuleSubDao.readRuleSub(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from ruleSubs order by customOrder")`
   * `fun flowAll(): Flow<List<RuleSub>>`
   */
  static async flowAll(context: Context): Promise<RuleSub[]> {
    const sql: string = 'select * from ruleSubs order by customOrder';
    const resultSet = await RdbQuery.query(context, sql);
    const list: RuleSub[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(RuleSubDao.readRuleSub(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select customOrder from ruleSubs order by customOrder limit 0,1")`
   * `val maxOrder: Int`
   */
  static async maxOrder(context: Context): Promise<number> {
    const sql: string = 'select customOrder from ruleSubs order by customOrder limit 0,1';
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
   * 上游 `@Query("select * from ruleSubs where url = :url")`
   * `fun findByUrl(url: String): RuleSub?`
   */
  static async findByUrl(context: Context, url: string): Promise<RuleSub | undefined> {
    const sql: string = 'select * from ruleSubs where url = ?';
    const args: RdbValue[] = [url];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return RuleSubDao.readRuleSub(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insert(vararg ruleSub: RuleSub)`
   */
  static async insert(context: Context, ruleSub: RuleSub[]): Promise<void> {
    const sql: string = 'insert or replace into `ruleSubs` (`id`, `name`, `url`, `type`, `customOrder`, `autoUpdate`, `update`) values (?, ?, ?, ?, ?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of ruleSub) {
        const args: RdbValue[] = [
          item.id,
          item.name,
          item.url,
          item.type,
          item.customOrder,
          item.autoUpdate,
          item.update,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Delete fun delete(vararg ruleSub: RuleSub)`
   */
  static async delete(context: Context, ruleSub: RuleSub[]): Promise<void> {
    const sql: string = 'delete from `ruleSubs` where `id` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of ruleSub) {
        const args: RdbValue[] = [item.id];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Update fun update(vararg ruleSub: RuleSub)`
   */
  static async update(context: Context, ruleSub: RuleSub[]): Promise<void> {
    const sql: string = 'update `ruleSubs` set `name` = ?, `url` = ?, `type` = ?, `customOrder` = ?, `autoUpdate` = ?, `update` = ? where `id` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of ruleSub) {
        const args: RdbValue[] = [
          item.name,
          item.url,
          item.type,
          item.customOrder,
          item.autoUpdate,
          item.update,
          item.id,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 本地扩展（上游 `RuleSubDao` 没有）：清空整表。
   *
   * 上游的「整表替换」是在 ViewModel 里调 `deleteAll` 之类的派生方法，
   * 本地仓储的 save / restore / import 路径统一走「先清空再逐条写」，
   * 需要一条明确的清空语句（而不是在仓储里裸写 SQL）。
   */
  static async deleteAll(context: Context): Promise<void> {
    const sql: string = 'delete from `ruleSubs`';
    await RdbQuery.execute(context, sql);
  }

  private static readRuleSub(resultSet: relationalStore.ResultSet): RuleSub {
    return {
      id: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'id')),
      name: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name')),
      url: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'url')),
      type: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'type')),
      customOrder: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'customOrder')),
      autoUpdate: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'autoUpdate')),
      update: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'update')),
    };
  }
}
