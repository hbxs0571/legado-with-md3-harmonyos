/**
 * 上游 `data/dao/DictRuleDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { DictRule } from '../../model/DictRule';

export class DictRuleDao {
  /**
   * 上游 `@Query("select * from dictRules order by sortNumber")`
   * `val all: List<DictRule>`
   */
  static async all(context: Context): Promise<DictRule[]> {
    const sql: string = 'select * from dictRules order by sortNumber';
    const resultSet = await RdbQuery.query(context, sql);
    const list: DictRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(DictRuleDao.readDictRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from dictRules where enabled = 1 order by sortNumber")`
   * `val enabled: List<DictRule>`
   */
  static async enabled(context: Context): Promise<DictRule[]> {
    const sql: string = 'select * from dictRules where enabled = 1 order by sortNumber';
    const resultSet = await RdbQuery.query(context, sql);
    const list: DictRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(DictRuleDao.readDictRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from dictRules order by sortNumber")`
   * `fun flowAll(): Flow<List<DictRule>>`
   */
  static async flowAll(context: Context): Promise<DictRule[]> {
    const sql: string = 'select * from dictRules order by sortNumber';
    const resultSet = await RdbQuery.query(context, sql);
    const list: DictRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(DictRuleDao.readDictRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from dictRules where name LIKE '%' || :key || '%' order by sortNumber")`
   * `fun flowSearch(key: String): Flow<List<DictRule>>`
   */
  static async flowSearch(context: Context, key: string): Promise<DictRule[]> {
    const sql: string = 'select * from dictRules where name LIKE \'%\' || ? || \'%\' order by sortNumber';
    const args: RdbValue[] = [key];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: DictRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(DictRuleDao.readDictRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from dictRules where name = :name")`
   * `fun getByName(name: String): DictRule?`
   */
  static async getByName(context: Context, name: string): Promise<DictRule | undefined> {
    const sql: string = 'select * from dictRules where name = ?';
    const args: RdbValue[] = [name];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return DictRuleDao.readDictRule(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT * FROM dictRules WHERE name IN (:names)")`
   * `fun getByNames(names: Set<String>): List<DictRule>`
   */
  static async getByNames(context: Context, names: string[]): Promise<DictRule[]> {
    const namesPlaceholders: string = names.map(() => '?').join(', ');
    const sql: string = 'SELECT * FROM dictRules WHERE name IN ' + '(' + namesPlaceholders + ')';
    const args: RdbValue[] = [...names];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: DictRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(DictRuleDao.readDictRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("UPDATE dictRules SET enabled = :enabled WHERE name IN (:names)")`
   * `suspend fun updateEnabled(names: Set<String>, enabled: Boolean)`
   */
  static async updateEnabled(context: Context, names: string[], enabled: boolean): Promise<void> {
    const namesPlaceholders: string = names.map(() => '?').join(', ');
    const sql: string = 'UPDATE dictRules SET enabled = ? WHERE name IN ' + '(' + namesPlaceholders + ')';
    const args: RdbValue[] = [enabled, ...names];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("DELETE FROM dictRules WHERE name IN (:names)")`
   * `suspend fun deleteByIds(names: Set<String>)`
   */
  static async deleteByIds(context: Context, names: string[]): Promise<void> {
    const namesPlaceholders: string = names.map(() => '?').join(', ');
    const sql: string = 'DELETE FROM dictRules WHERE name IN ' + '(' + namesPlaceholders + ')';
    const args: RdbValue[] = [...names];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("DELETE FROM dictRules WHERE name = :name")`
   * `fun deleteByName(name: String)`
   */
  static async deleteByName(context: Context, name: string): Promise<void> {
    const sql: string = 'DELETE FROM dictRules WHERE name = ?';
    const args: RdbValue[] = [name];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insert(vararg dictRule: DictRule)`
   */
  static async insert(context: Context, dictRule: DictRule[]): Promise<void> {
    const sql: string = 'insert or replace into `dictRules` (`name`, `urlRule`, `showRule`, `enabled`, `sortNumber`) values (?, ?, ?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const row of dictRule) {
        const args: RdbValue[] = [
          row.name,
          row.urlRule,
          row.showRule,
          row.enabled,
          row.sortNumber,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Update fun update(vararg dictRule: DictRule)`
   */
  static async update(context: Context, dictRule: DictRule[]): Promise<void> {
    const sql: string = 'update `dictRules` set `urlRule` = ?, `showRule` = ?, `enabled` = ?, `sortNumber` = ? where `name` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const row of dictRule) {
        const args: RdbValue[] = [
          row.urlRule,
          row.showRule,
          row.enabled,
          row.sortNumber,
          row.name,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Delete fun delete(vararg dictRule: DictRule)`
   */
  static async delete(context: Context, dictRule: DictRule[]): Promise<void> {
    const sql: string = 'delete from `dictRules` where `name` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const row of dictRule) {
        const args: RdbValue[] = [row.name];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 本地扩展（上游 `DictRuleDao` 没有）：清空整表。
   *
   * 上游的「整表替换」是在 ViewModel 里调 `deleteAll` 之类的派生方法，
   * 本地仓储的 save / restore / import 路径统一走「先清空再逐条写」，
   * 需要一条明确的清空语句（而不是在仓储里裸写 SQL）。
   */
  static async deleteAll(context: Context): Promise<void> {
    const sql: string = 'delete from `dictRules`';
    await RdbQuery.execute(context, sql);
  }


  /**
   * 上游 `DictRuleDao.kt:53-56` `fun replacePrimaryKey(oldName: String, rule: DictRule)`：
   * 主键（名称）改名时先删旧行再插新行。
   */
  static async replacePrimaryKey(context: Context, oldName: string, rule: DictRule): Promise<void> {
    await RdbQuery.inTransaction(context, async () => {
      await DictRuleDao.deleteByName(context, oldName);
      await DictRuleDao.insert(context, [rule]);
    });
  }

  private static readDictRule(resultSet: relationalStore.ResultSet): DictRule {
    return {
      name: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name')),
      urlRule: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'urlRule')),
      showRule: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'showRule')),
      enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled')),
      sortNumber: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'sortNumber')),
    };
  }
}
