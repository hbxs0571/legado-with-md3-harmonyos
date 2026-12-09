/**
 * 上游 `data/dao/ReplaceRuleDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { ReplaceRule } from '../../model/ReplaceRule';

export class ReplaceRuleDao {
  /**
   * 上游 `@Query("SELECT * FROM replace_rules ORDER BY sortOrder ASC")`
   * `fun flowAll(): Flow<List<ReplaceRule>>`
   */
  static async flowAll(context: Context): Promise<ReplaceRule[]> {
    const sql: string = 'SELECT * FROM replace_rules ORDER BY sortOrder ASC';
    const resultSet = await RdbQuery.query(context, sql);
    const list: ReplaceRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReplaceRuleDao.readReplaceRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM replace_rules ORDER BY sortOrder ASC")`
   * `fun flowAllAsc(): Flow<List<ReplaceRule>>`
   */
  static async flowAllAsc(context: Context): Promise<ReplaceRule[]> {
    const sql: string = 'SELECT * FROM replace_rules ORDER BY sortOrder ASC';
    const resultSet = await RdbQuery.query(context, sql);
    const list: ReplaceRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReplaceRuleDao.readReplaceRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM replace_rules ORDER BY sortOrder DESC")`
   * `fun flowAllDesc(): Flow<List<ReplaceRule>>`
   */
  static async flowAllDesc(context: Context): Promise<ReplaceRule[]> {
    const sql: string = 'SELECT * FROM replace_rules ORDER BY sortOrder DESC';
    const resultSet = await RdbQuery.query(context, sql);
    const list: ReplaceRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReplaceRuleDao.readReplaceRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM replace_rules ORDER BY name COLLATE NOCASE ASC")`
   * `fun flowAllNameAsc(): Flow<List<ReplaceRule>>`
   */
  static async flowAllNameAsc(context: Context): Promise<ReplaceRule[]> {
    const sql: string = 'SELECT * FROM replace_rules ORDER BY name COLLATE NOCASE ASC';
    const resultSet = await RdbQuery.query(context, sql);
    const list: ReplaceRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReplaceRuleDao.readReplaceRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM replace_rules ORDER BY name COLLATE NOCASE DESC")`
   * `fun flowAllNameDesc(): Flow<List<ReplaceRule>>`
   */
  static async flowAllNameDesc(context: Context): Promise<ReplaceRule[]> {
    const sql: string = 'SELECT * FROM replace_rules ORDER BY name COLLATE NOCASE DESC';
    const resultSet = await RdbQuery.query(context, sql);
    const list: ReplaceRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReplaceRuleDao.readReplaceRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM replace_rules WHERE `group` LIKE :key OR name LIKE :key OR pattern LIKE :key OR replacement LIKE :key OR scope LIKE :key ORDER BY sortOrder ASC")`
   * `fun flowSearchAsc(key: String): Flow<List<ReplaceRule>>`
   */
  static async flowSearchAsc(context: Context, key: string): Promise<ReplaceRule[]> {
    const sql: string = 'SELECT * FROM replace_rules WHERE `group` LIKE ? OR name LIKE ? OR pattern LIKE ? OR replacement LIKE ? OR scope LIKE ? ORDER BY sortOrder ASC';
    const args: RdbValue[] = [key, key, key, key, key];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ReplaceRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReplaceRuleDao.readReplaceRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM replace_rules WHERE `group` LIKE :key OR name LIKE :key OR pattern LIKE :key OR replacement LIKE :key OR scope LIKE :key ORDER BY sortOrder DESC")`
   * `fun flowSearchDesc(key: String): Flow<List<ReplaceRule>>`
   */
  static async flowSearchDesc(context: Context, key: string): Promise<ReplaceRule[]> {
    const sql: string = 'SELECT * FROM replace_rules WHERE `group` LIKE ? OR name LIKE ? OR pattern LIKE ? OR replacement LIKE ? OR scope LIKE ? ORDER BY sortOrder DESC';
    const args: RdbValue[] = [key, key, key, key, key];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ReplaceRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReplaceRuleDao.readReplaceRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM replace_rules WHERE `group` LIKE :key OR name LIKE :key OR pattern LIKE :key OR replacement LIKE :key OR scope LIKE :key ORDER BY name COLLATE NOCASE ASC")`
   * `fun flowSearchNameAsc(key: String): Flow<List<ReplaceRule>>`
   */
  static async flowSearchNameAsc(context: Context, key: string): Promise<ReplaceRule[]> {
    const sql: string = 'SELECT * FROM replace_rules WHERE `group` LIKE ? OR name LIKE ? OR pattern LIKE ? OR replacement LIKE ? OR scope LIKE ? ORDER BY name COLLATE NOCASE ASC';
    const args: RdbValue[] = [key, key, key, key, key];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ReplaceRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReplaceRuleDao.readReplaceRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM replace_rules WHERE `group` LIKE :key OR name LIKE :key OR pattern LIKE :key OR replacement LIKE :key OR scope LIKE :key ORDER BY name COLLATE NOCASE DESC")`
   * `fun flowSearchNameDesc(key: String): Flow<List<ReplaceRule>>`
   */
  static async flowSearchNameDesc(context: Context, key: string): Promise<ReplaceRule[]> {
    const sql: string = 'SELECT * FROM replace_rules WHERE `group` LIKE ? OR name LIKE ? OR pattern LIKE ? OR replacement LIKE ? OR scope LIKE ? ORDER BY name COLLATE NOCASE DESC';
    const args: RdbValue[] = [key, key, key, key, key];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ReplaceRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReplaceRuleDao.readReplaceRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM replace_rules WHERE `group` LIKE '%' || :key || '%' ORDER BY sortOrder ASC")`
   * `fun flowGroupSearchAsc(key: String): Flow<List<ReplaceRule>>`
   */
  static async flowGroupSearchAsc(context: Context, key: string): Promise<ReplaceRule[]> {
    const sql: string = 'SELECT * FROM replace_rules WHERE `group` LIKE \'%\' || ? || \'%\' ORDER BY sortOrder ASC';
    const args: RdbValue[] = [key];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ReplaceRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReplaceRuleDao.readReplaceRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM replace_rules WHERE `group` LIKE '%' || :key || '%' ORDER BY sortOrder DESC")`
   * `fun flowGroupSearchDesc(key: String): Flow<List<ReplaceRule>>`
   */
  static async flowGroupSearchDesc(context: Context, key: string): Promise<ReplaceRule[]> {
    const sql: string = 'SELECT * FROM replace_rules WHERE `group` LIKE \'%\' || ? || \'%\' ORDER BY sortOrder DESC';
    const args: RdbValue[] = [key];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ReplaceRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReplaceRuleDao.readReplaceRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM replace_rules WHERE `group` LIKE '%' || :key || '%' ORDER BY name COLLATE NOCASE ASC")`
   * `fun flowGroupSearchNameAsc(key: String): Flow<List<ReplaceRule>>`
   */
  static async flowGroupSearchNameAsc(context: Context, key: string): Promise<ReplaceRule[]> {
    const sql: string = 'SELECT * FROM replace_rules WHERE `group` LIKE \'%\' || ? || \'%\' ORDER BY name COLLATE NOCASE ASC';
    const args: RdbValue[] = [key];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ReplaceRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReplaceRuleDao.readReplaceRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM replace_rules WHERE `group` LIKE '%' || :key || '%' ORDER BY name COLLATE NOCASE DESC")`
   * `fun flowGroupSearchNameDesc(key: String): Flow<List<ReplaceRule>>`
   */
  static async flowGroupSearchNameDesc(context: Context, key: string): Promise<ReplaceRule[]> {
    const sql: string = 'SELECT * FROM replace_rules WHERE `group` LIKE \'%\' || ? || \'%\' ORDER BY name COLLATE NOCASE DESC';
    const args: RdbValue[] = [key];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ReplaceRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReplaceRuleDao.readReplaceRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM replace_rules WHERE `group` IS NULL OR trim(`group`) = '' OR trim(`group`) LIKE '%未分组%' ORDER BY sortOrder ASC")`
   * `fun flowNoGroupAsc(): Flow<List<ReplaceRule>>`
   */
  static async flowNoGroupAsc(context: Context): Promise<ReplaceRule[]> {
    const sql: string = 'SELECT * FROM replace_rules WHERE `group` IS NULL OR trim(`group`) = \'\' OR trim(`group`) LIKE \'%未分组%\' ORDER BY sortOrder ASC';
    const resultSet = await RdbQuery.query(context, sql);
    const list: ReplaceRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReplaceRuleDao.readReplaceRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM replace_rules WHERE `group` IS NULL OR trim(`group`) = '' OR trim(`group`) LIKE '%未分组%' ORDER BY sortOrder DESC")`
   * `fun flowNoGroupDesc(): Flow<List<ReplaceRule>>`
   */
  static async flowNoGroupDesc(context: Context): Promise<ReplaceRule[]> {
    const sql: string = 'SELECT * FROM replace_rules WHERE `group` IS NULL OR trim(`group`) = \'\' OR trim(`group`) LIKE \'%未分组%\' ORDER BY sortOrder DESC';
    const resultSet = await RdbQuery.query(context, sql);
    const list: ReplaceRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReplaceRuleDao.readReplaceRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM replace_rules WHERE `group` IS NULL OR trim(`group`) = '' OR trim(`group`) LIKE '%未分组%' ORDER BY name COLLATE NOCASE ASC")`
   * `fun flowNoGroupNameAsc(): Flow<List<ReplaceRule>>`
   */
  static async flowNoGroupNameAsc(context: Context): Promise<ReplaceRule[]> {
    const sql: string = 'SELECT * FROM replace_rules WHERE `group` IS NULL OR trim(`group`) = \'\' OR trim(`group`) LIKE \'%未分组%\' ORDER BY name COLLATE NOCASE ASC';
    const resultSet = await RdbQuery.query(context, sql);
    const list: ReplaceRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReplaceRuleDao.readReplaceRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM replace_rules WHERE `group` IS NULL OR trim(`group`) = '' OR trim(`group`) LIKE '%未分组%' ORDER BY name COLLATE NOCASE DESC")`
   * `fun flowNoGroupNameDesc(): Flow<List<ReplaceRule>>`
   */
  static async flowNoGroupNameDesc(context: Context): Promise<ReplaceRule[]> {
    const sql: string = 'SELECT * FROM replace_rules WHERE `group` IS NULL OR trim(`group`) = \'\' OR trim(`group`) LIKE \'%未分组%\' ORDER BY name COLLATE NOCASE DESC';
    const resultSet = await RdbQuery.query(context, sql);
    const list: ReplaceRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReplaceRuleDao.readReplaceRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM replace_rules where `group` like :key or name like :key or pattern like :key or replacement like :key or scope like :key ORDER BY sortOrder ASC")`
   * `fun flowSearch(key: String): Flow<List<ReplaceRule>>`
   */
  static async flowSearch(context: Context, key: string): Promise<ReplaceRule[]> {
    const sql: string = 'SELECT * FROM replace_rules where `group` like ? or name like ? or pattern like ? or replacement like ? or scope like ? ORDER BY sortOrder ASC';
    const args: RdbValue[] = [key, key, key, key, key];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ReplaceRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReplaceRuleDao.readReplaceRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM replace_rules where `group` like '%' || :key || '%' ORDER BY sortOrder ASC")`
   * `fun flowGroupSearch(key: String): Flow<List<ReplaceRule>>`
   */
  static async flowGroupSearch(context: Context, key: string): Promise<ReplaceRule[]> {
    const sql: string = 'SELECT * FROM replace_rules where `group` like \'%\' || ? || \'%\' ORDER BY sortOrder ASC';
    const args: RdbValue[] = [key];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ReplaceRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReplaceRuleDao.readReplaceRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select `group` from replace_rules where `group` is not null and `group` <> ''")`
   * `fun flowGroupsUnProcessed(): Flow<List<String>>`
   */
  static async flowGroupsUnProcessed(context: Context): Promise<(string | undefined)[]> {
    const sql: string = 'select `group` from replace_rules where `group` is not null and `group` <> \'\'';
    const resultSet = await RdbQuery.query(context, sql);
    try {
      const list: (string | undefined)[] = [];
      while (resultSet.goToNextRow()) {
        list.push(RdbCodec.optionalText(resultSet, 0));
      }
      return list;
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select * from replace_rules where `group` is null or trim(`group`) = '' or trim(`group`) like '%未分组%'")`
   * `fun flowNoGroup(): Flow<List<ReplaceRule>>`
   */
  static async flowNoGroup(context: Context): Promise<ReplaceRule[]> {
    const sql: string = 'select * from replace_rules where `group` is null or trim(`group`) = \'\' or trim(`group`) like \'%未分组%\'';
    const resultSet = await RdbQuery.query(context, sql);
    const list: ReplaceRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReplaceRuleDao.readReplaceRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT MIN(sortOrder) FROM replace_rules")`
   * `val minOrder: Int`
   */
  static async minOrder(context: Context): Promise<number> {
    const sql: string = 'SELECT MIN(sortOrder) FROM replace_rules';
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
   * 上游 `@Query("SELECT MAX(sortOrder) FROM replace_rules")`
   * `val maxOrder: Int`
   */
  static async maxOrder(context: Context): Promise<number> {
    const sql: string = 'SELECT MAX(sortOrder) FROM replace_rules';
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
   * 上游 `@Query("SELECT * FROM replace_rules ORDER BY sortOrder ASC")`
   * `val all: List<ReplaceRule>`
   */
  static async all(context: Context): Promise<ReplaceRule[]> {
    const sql: string = 'SELECT * FROM replace_rules ORDER BY sortOrder ASC';
    const resultSet = await RdbQuery.query(context, sql);
    const list: ReplaceRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReplaceRuleDao.readReplaceRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select distinct `group` from replace_rules where trim(`group`) <> ''")`
   * `val allGroupsUnProcessed: List<String>`
   */
  static async allGroupsUnProcessed(context: Context): Promise<(string | undefined)[]> {
    const sql: string = 'select distinct `group` from replace_rules where trim(`group`) <> \'\'';
    const resultSet = await RdbQuery.query(context, sql);
    try {
      const list: (string | undefined)[] = [];
      while (resultSet.goToNextRow()) {
        list.push(RdbCodec.optionalText(resultSet, 0));
      }
      return list;
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT * FROM replace_rules WHERE isEnabled = 1 ORDER BY sortOrder ASC")`
   * `val allEnabled: List<ReplaceRule>`
   */
  static async allEnabled(context: Context): Promise<ReplaceRule[]> {
    const sql: string = 'SELECT * FROM replace_rules WHERE isEnabled = 1 ORDER BY sortOrder ASC';
    const resultSet = await RdbQuery.query(context, sql);
    const list: ReplaceRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReplaceRuleDao.readReplaceRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM replace_rules WHERE id = :id")`
   * `fun findById(id: Long): ReplaceRule?`
   */
  static async findById(context: Context, id: number): Promise<ReplaceRule | undefined> {
    const sql: string = 'SELECT * FROM replace_rules WHERE id = ?';
    const args: RdbValue[] = [id];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return ReplaceRuleDao.readReplaceRule(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT * FROM replace_rules WHERE id in (:ids)")`
   * `fun findByIds(vararg ids: Long): List<ReplaceRule>`
   */
  static async findByIds(context: Context, ...ids: number[]): Promise<ReplaceRule[]> {
    const idsPlaceholders: string = ids.map(() => '?').join(', ');
    const sql: string = 'SELECT * FROM replace_rules WHERE id in ' + '(' + idsPlaceholders + ')';
    const args: RdbValue[] = [...ids];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ReplaceRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReplaceRuleDao.readReplaceRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM replace_rules WHERE isEnabled = 1 and scopeContent = 1         AND (scope LIKE '%' || :name || '%' or scope LIKE '%' || :origin || '%' or scope is null or scope = '')         and (excludeScope is null or (excludeScope not LIKE '%' || :name || '%' and excludeScope not LIKE '%' || :origin || '%'))         order by sortOrder")`
   * `fun findEnabledByContentScope(name: String, origin: String): List<ReplaceRule>`
   */
  static async findEnabledByContentScope(context: Context, name: string, origin: string): Promise<ReplaceRule[]> {
    const sql: string = 'SELECT * FROM replace_rules WHERE isEnabled = 1 and scopeContent = 1\n        AND (scope LIKE \'%\' || ? || \'%\' or scope LIKE \'%\' || ? || \'%\' or scope is null or scope = \'\')\n        and (excludeScope is null or (excludeScope not LIKE \'%\' || ? || \'%\' and excludeScope not LIKE \'%\' || ? || \'%\'))\n        order by sortOrder';
    const args: RdbValue[] = [name, origin, name, origin];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ReplaceRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReplaceRuleDao.readReplaceRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM replace_rules WHERE isEnabled = 1 and scopeTitle = 1         AND (scope LIKE '%' || :name || '%' or scope LIKE '%' || :origin || '%' or scope is null or scope = '')         and (excludeScope is null or (excludeScope not LIKE '%' || :name || '%' and excludeScope not LIKE '%' || :origin || '%'))         order by sortOrder")`
   * `fun findEnabledByTitleScope(name: String, origin: String): List<ReplaceRule>`
   */
  static async findEnabledByTitleScope(context: Context, name: string, origin: string): Promise<ReplaceRule[]> {
    const sql: string = 'SELECT * FROM replace_rules WHERE isEnabled = 1 and scopeTitle = 1\n        AND (scope LIKE \'%\' || ? || \'%\' or scope LIKE \'%\' || ? || \'%\' or scope is null or scope = \'\')\n        and (excludeScope is null or (excludeScope not LIKE \'%\' || ? || \'%\' and excludeScope not LIKE \'%\' || ? || \'%\'))\n        order by sortOrder';
    const args: RdbValue[] = [name, origin, name, origin];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ReplaceRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReplaceRuleDao.readReplaceRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("UPDATE replace_rules SET isEnabled = :enabled WHERE id = :id")`
   * `suspend fun updateEnabled(id: Long, enabled: Boolean)`
   */
  static async updateEnabledByIds(context: Context, id: number, enabled: boolean): Promise<void> {
    const sql: string = 'UPDATE replace_rules SET isEnabled = ? WHERE id = ?';
    const args: RdbValue[] = [enabled, id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("UPDATE replace_rules SET isEnabled = :enabled WHERE id IN (:ids)")`
   * `suspend fun updateEnabled(ids: List<Long>, enabled: Boolean)`
   */
  static async updateEnabledByIds_127(context: Context, ids: number[], enabled: boolean): Promise<void> {
    const idsPlaceholders: string = ids.map(() => '?').join(', ');
    const sql: string = 'UPDATE replace_rules SET isEnabled = ? WHERE id IN ' + '(' + idsPlaceholders + ')';
    const args: RdbValue[] = [enabled, ...ids];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("DELETE FROM replace_rules WHERE id IN (:ids)")`
   * `suspend fun deleteByIds(ids: List<Long>)`
   */
  static async deleteByIds(context: Context, ids: number[]): Promise<void> {
    const idsPlaceholders: string = ids.map(() => '?').join(', ');
    const sql: string = 'DELETE FROM replace_rules WHERE id IN ' + '(' + idsPlaceholders + ')';
    const args: RdbValue[] = [...ids];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("UPDATE replace_rules SET sortOrder = :order WHERE id = :id")`
   * `suspend fun updateOrder(id: Long, order: Int)`
   */
  static async updateOrder(context: Context, id: number, order: number): Promise<void> {
    const sql: string = 'UPDATE replace_rules SET sortOrder = ? WHERE id = ?';
    const args: RdbValue[] = [order, id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("SELECT * FROM replace_rules WHERE id IN (:ids)")`
   * `fun getByIds(ids: Set<Long>): List<ReplaceRule>`
   */
  static async getByIds(context: Context, ids: number[]): Promise<ReplaceRule[]> {
    const idsPlaceholders: string = ids.map(() => '?').join(', ');
    const sql: string = 'SELECT * FROM replace_rules WHERE id IN ' + '(' + idsPlaceholders + ')';
    const args: RdbValue[] = [...ids];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ReplaceRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReplaceRuleDao.readReplaceRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("UPDATE replace_rules SET `group` = NULL WHERE `group` IN (:groups)")`
   * `suspend fun clearGroups(groups: List<String>)`
   */
  static async clearGroups(context: Context, groups: string[]): Promise<void> {
    const groupsPlaceholders: string = groups.map(() => '?').join(', ');
    const sql: string = 'UPDATE replace_rules SET `group` = NULL WHERE `group` IN ' + '(' + groupsPlaceholders + ')';
    const args: RdbValue[] = [...groups];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("select * from replace_rules where `group` like '%' || :group || '%'")`
   * `fun getByGroup(group: String): List<ReplaceRule>`
   */
  static async getByGroup(context: Context, group: string): Promise<ReplaceRule[]> {
    const sql: string = 'select * from replace_rules where `group` like \'%\' || ? || \'%\'';
    const args: RdbValue[] = [group];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ReplaceRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReplaceRuleDao.readReplaceRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from replace_rules where `group` is null or `group` = ''")`
   * `val noGroup: List<ReplaceRule>`
   */
  static async noGroup(context: Context): Promise<ReplaceRule[]> {
    const sql: string = 'select * from replace_rules where `group` is null or `group` = \'\'';
    const resultSet = await RdbQuery.query(context, sql);
    const list: ReplaceRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReplaceRuleDao.readReplaceRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT COUNT(*) - SUM(isEnabled) FROM replace_rules")`
   * `val summary: Int`
   */
  static async summary(context: Context): Promise<number> {
    const sql: string = 'SELECT COUNT(*) - SUM(isEnabled) FROM replace_rules';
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
   * 上游 `@Query("UPDATE replace_rules SET isEnabled = :enable")`
   * `fun enableAll(enable: Boolean)`
   */
  static async enableAll(context: Context, enable: boolean): Promise<void> {
    const sql: string = 'UPDATE replace_rules SET isEnabled = ?';
    const args: RdbValue[] = [enable];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insert(vararg replaceRule: ReplaceRule)`
   */
  static async insert(context: Context, replaceRule: ReplaceRule[]): Promise<void> {
    const sql: string = 'insert or replace into `replace_rules` (`id`, `name`, `group`, `pattern`, `replacement`, `scope`, `scopeTitle`, `scopeContent`, `excludeScope`, `isEnabled`, `isRegex`, `timeoutMillisecond`, `sortOrder`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const row of replaceRule) {
        const args: RdbValue[] = [
          row.id === undefined || row.id === 0 ? null : row.id,
          row.name,
          row.group ?? null,
          row.pattern,
          row.replacement,
          row.scope ?? null,
          row.scopeTitle,
          row.scopeContent,
          row.excludeScope ?? null,
          row.isEnabled,
          row.isRegex,
          row.timeoutMillisecond,
          row.order,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Update fun update(vararg replaceRules: ReplaceRule)`
   */
  static async update(context: Context, replaceRules: ReplaceRule[]): Promise<void> {
    const sql: string = 'update `replace_rules` set `name` = ?, `group` = ?, `pattern` = ?, `replacement` = ?, `scope` = ?, `scopeTitle` = ?, `scopeContent` = ?, `excludeScope` = ?, `isEnabled` = ?, `isRegex` = ?, `timeoutMillisecond` = ?, `sortOrder` = ? where `id` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const row of replaceRules) {
        const args: RdbValue[] = [
          row.name,
          row.group ?? null,
          row.pattern,
          row.replacement,
          row.scope ?? null,
          row.scopeTitle,
          row.scopeContent,
          row.excludeScope ?? null,
          row.isEnabled,
          row.isRegex,
          row.timeoutMillisecond,
          row.order,
          row.id,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Delete fun delete(vararg replaceRules: ReplaceRule)`
   */
  static async delete(context: Context, replaceRules: ReplaceRule[]): Promise<void> {
    const sql: string = 'delete from `replace_rules` where `id` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const row of replaceRules) {
        const args: RdbValue[] = [row.id];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 本地扩展（上游 `ReplaceRuleDao` 没有）：清空整表。
   *
   * 上游的「整表替换」是在 ViewModel 里调 `deleteAll` 之类的派生方法，
   * 本地仓储的 save / restore / import 路径统一走「先清空再逐条写」，
   * 需要一条明确的清空语句（而不是在仓储里裸写 SQL）。
   */
  static async deleteAll(context: Context): Promise<void> {
    const sql: string = 'delete from `replace_rules`';
    await RdbQuery.execute(context, sql);
  }


  /**
   * 上游 `ReplaceRuleDao.kt:170-180` `private fun dealGroups(list: List<String>): List<String>`：
   * 每项按 `[,;，；]` 拆开、trim、丢空，去重后按中文排序。
   */
  private static dealGroups(list: (string | undefined)[]): string[] {
    const groups: Set<string> = new Set<string>();
    for (const raw of list) {
      if (raw === undefined) {
        continue;
      }
      for (const piece of raw.split(ReplaceRuleDao.SPLIT_GROUP_PATTERN)) {
        const trimmed: string = piece.trim();
        if (trimmed.length > 0) {
          groups.add(trimmed);
        }
      }
    }
    const out: string[] = Array.from(groups);
    out.sort((left: string, right: string) => left.localeCompare(right, 'zh-Hans-CN'));
    return out;
  }

  /** 上游 `AppPattern.kt:39` `val splitGroupRegex = Regex("[,;，；]")`（含全角逗号/分号）。 */
  private static readonly SPLIT_GROUP_PATTERN: RegExp = /[,;，；]/;

  /** 上游 `ReplaceRuleDao.kt:182` `fun allGroups(): List<String> = dealGroups(allGroupsUnProcessed)`。 */
  static async allGroups(context: Context): Promise<string[]> {
    return ReplaceRuleDao.dealGroups(await ReplaceRuleDao.allGroupsUnProcessed(context));
  }

  /** 上游 `ReplaceRuleDao.kt:184-188` `fun flowGroups(): Flow<List<String>>`（`map { dealGroups(it) }`）。 */
  static async flowGroups(context: Context): Promise<string[]> {
    return ReplaceRuleDao.dealGroups(await ReplaceRuleDao.flowGroupsUnProcessed(context));
  }

  /**
   * 上游 `ReplaceRuleDao.kt:163-168` `@Transaction suspend fun updateAllOrders(rules)`：
   * 按传入顺序把 sortOrder 依次写成 1、2、3……
   */
  static async updateAllOrders(context: Context, rules: ReplaceRule[]): Promise<void> {
    await RdbQuery.inTransaction(context, async () => {
      for (let index: number = 0; index < rules.length; index++) {
        await ReplaceRuleDao.updateOrder(context, rules[index].id, index + 1);
      }
    });
  }

  private static readReplaceRule(resultSet: relationalStore.ResultSet): ReplaceRule {
    return {
      id: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'id')),
      name: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name')),
      group: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'group')),
      pattern: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'pattern')),
      replacement: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'replacement')),
      scope: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'scope')),
      scopeTitle: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'scopeTitle')),
      scopeContent: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'scopeContent')),
      excludeScope: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'excludeScope')),
      isEnabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'isEnabled')),
      isRegex: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'isRegex')),
      timeoutMillisecond: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'timeoutMillisecond')),
      order: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'sortOrder')),
    };
  }
}
