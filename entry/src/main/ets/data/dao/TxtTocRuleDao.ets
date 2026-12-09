/**
 * 上游 `data/dao/TxtTocRuleDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { TxtTocRule } from '../../model/TxtTocRule';

export class TxtTocRuleDao {
  /**
   * 上游 `@Query("select * from txtTocRules order by serialNumber")`
   * `fun observeAll(): Flow<List<TxtTocRule>>`
   */
  static async observeAll(context: Context): Promise<TxtTocRule[]> {
    const sql: string = 'select * from txtTocRules order by serialNumber';
    const resultSet = await RdbQuery.query(context, sql);
    const list: TxtTocRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(TxtTocRuleDao.readTxtTocRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from txtTocRules where name LIKE '%' || :key || '%' order by serialNumber")`
   * `fun flowSearch(key: String): Flow<List<TxtTocRule>>`
   */
  static async flowSearch(context: Context, key: string): Promise<TxtTocRule[]> {
    const sql: string = 'select * from txtTocRules where name LIKE \'%\' || ? || \'%\' order by serialNumber';
    const args: RdbValue[] = [key];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: TxtTocRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(TxtTocRuleDao.readTxtTocRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from txtTocRules where id in (:ids)")`
   * `fun getByIds(ids: Set<Long>): List<TxtTocRule>`
   */
  static async getByIds(context: Context, ids: number[]): Promise<TxtTocRule[]> {
    const idsPlaceholders: string = ids.map(() => '?').join(', ');
    const sql: string = 'select * from txtTocRules where id in ' + '(' + idsPlaceholders + ')';
    const args: RdbValue[] = [...ids];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: TxtTocRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(TxtTocRuleDao.readTxtTocRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from txtTocRules order by serialNumber")`
   * `val all: List<TxtTocRule>`
   */
  static async all(context: Context): Promise<TxtTocRule[]> {
    const sql: string = 'select * from txtTocRules order by serialNumber';
    const resultSet = await RdbQuery.query(context, sql);
    const list: TxtTocRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(TxtTocRuleDao.readTxtTocRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from txtTocRules where enable = 1 order by serialNumber")`
   * `val enabled: List<TxtTocRule>`
   */
  static async enabled(context: Context): Promise<TxtTocRule[]> {
    const sql: string = 'select * from txtTocRules where enable = 1 order by serialNumber';
    const resultSet = await RdbQuery.query(context, sql);
    const list: TxtTocRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(TxtTocRuleDao.readTxtTocRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from txtTocRules where enable != 1 order by serialNumber")`
   * `val disabled: List<TxtTocRule>`
   */
  static async disabled(context: Context): Promise<TxtTocRule[]> {
    const sql: string = 'select * from txtTocRules where enable != 1 order by serialNumber';
    const resultSet = await RdbQuery.query(context, sql);
    const list: TxtTocRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(TxtTocRuleDao.readTxtTocRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select count(*) from txtTocRules")`
   * `val count: Int`
   */
  static async count(context: Context): Promise<number> {
    const sql: string = 'select count(*) from txtTocRules';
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
   * 上游 `@Query("select * from txtTocRules where id = :id")`
   * `fun get(id: Long): TxtTocRule?`
   */
  static async get(context: Context, id: number): Promise<TxtTocRule | undefined> {
    const sql: string = 'select * from txtTocRules where id = ?';
    const args: RdbValue[] = [id];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return TxtTocRuleDao.readTxtTocRule(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select ifNull(min(serialNumber), 0) from txtTocRules")`
   * `val minOrder: Int`
   */
  static async minOrder(context: Context): Promise<number> {
    const sql: string = 'select ifNull(min(serialNumber), 0) from txtTocRules';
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
   * 上游 `@Query("select ifNull(max(serialNumber), 0) from txtTocRules")`
   * `val maxOrder: Int`
   */
  static async maxOrder(context: Context): Promise<number> {
    const sql: string = 'select ifNull(max(serialNumber), 0) from txtTocRules';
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
   * 上游 `@Query("delete from txtTocRules where id < 0")`
   * `fun deleteDefault()`
   */
  static async deleteDefault(context: Context): Promise<void> {
    const sql: string = 'delete from txtTocRules where id < 0';
    await RdbQuery.execute(context, sql);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insert(vararg rule: TxtTocRule)`
   */
  static async insert(context: Context, rule: TxtTocRule[]): Promise<void> {
    const sql: string = 'insert or replace into `txtTocRules` (`id`, `name`, `chapterRule`, `volumeRule`, `example`, `serialNumber`, `enable`) values (?, ?, ?, ?, ?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of rule) {
        const args: RdbValue[] = [
          item.id,
          item.name,
          item.chapterRule,
          item.volumeRule,
          item.example ?? null,
          item.serialNumber,
          item.enable,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Update(onConflict = OnConflictStrategy.REPLACE) fun update(vararg rule: TxtTocRule)`
   */
  static async update(context: Context, rule: TxtTocRule[]): Promise<void> {
    const sql: string = 'update or replace `txtTocRules` set `name` = ?, `chapterRule` = ?, `volumeRule` = ?, `example` = ?, `serialNumber` = ?, `enable` = ? where `id` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of rule) {
        const args: RdbValue[] = [
          item.name,
          item.chapterRule,
          item.volumeRule,
          item.example ?? null,
          item.serialNumber,
          item.enable,
          item.id,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Delete fun delete(vararg rule: TxtTocRule)`
   */
  static async delete(context: Context, rule: TxtTocRule[]): Promise<void> {
    const sql: string = 'delete from `txtTocRules` where `id` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of rule) {
        const args: RdbValue[] = [item.id];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 本地扩展（上游 `TxtTocRuleDao` 没有）：清空整表。
   *
   * 上游的「整表替换」是在 ViewModel 里调 `deleteAll` 之类的派生方法，
   * 本地仓储的 save / restore / import 路径统一走「先清空再逐条写」，
   * 需要一条明确的清空语句（而不是在仓储里裸写 SQL）。
   */
  static async deleteAll(context: Context): Promise<void> {
    const sql: string = 'delete from `txtTocRules`';
    await RdbQuery.execute(context, sql);
  }

  /**
   * 只改启用状态；本地扩展，上游在 `TxtTocRuleRepository` 里用 `dao.update(rule)` 整条写回。
   *
   * 本地列表页的批量启停会一次改几十行，整条写回要把整行先读出来再写回去，
   * 这里只动 `enable` 一列，语义与上游最终状态一致。
   */
  static async setEnabled(context: Context, id: number, enabled: boolean): Promise<void> {
    const sql: string = 'update `txtTocRules` set `enable` = ? where `id` = ?';
    const args: RdbValue[] = [enabled, id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 只改排序号；本地扩展，对齐上游 `TxtTocRuleRepository.updateAllOrders` 的逐条写法。
   */
  static async setSerialNumber(context: Context, id: number, serialNumber: number): Promise<void> {
    const sql: string = 'update `txtTocRules` set `serialNumber` = ? where `id` = ?';
    const args: RdbValue[] = [serialNumber, id];
    await RdbQuery.execute(context, sql, args);
  }

  private static readTxtTocRule(resultSet: relationalStore.ResultSet): TxtTocRule {
    return {
      id: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'id')),
      name: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name')),
      chapterRule: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'chapterRule')),
      volumeRule: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'volumeRule')),
      example: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'example')),
      serialNumber: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'serialNumber')),
      enable: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enable')),
    };
  }
}
