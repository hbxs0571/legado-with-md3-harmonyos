/**
 * 上游 `data/dao/RegexCastRuleDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { RegexCastGroup } from '../repository/RegexCastRepository';
import { RegexCastRule } from '../repository/RegexCastRepository';

export class RegexCastRuleDao {
  /**
   * 上游 `@Query("SELECT * FROM regex_cast_rules ORDER BY `order` ASC, id ASC")`
   * `suspend fun all(): List<RegexCastRule>`
   */
  static async all(context: Context): Promise<RegexCastRule[]> {
    const sql: string = 'SELECT * FROM regex_cast_rules ORDER BY `order` ASC, id ASC';
    const resultSet = await RdbQuery.query(context, sql);
    const list: RegexCastRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(RegexCastRuleDao.readRegexCastRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM regex_cast_rules WHERE enabled = 1         AND (scope IS NULL OR scope = '' OR scope LIKE '%' || :name || '%' OR scope LIKE '%' || :origin || '%')         AND (excludeScope IS NULL OR excludeScope = ''             OR (excludeScope NOT LIKE '%' || :name || '%' AND excludeScope NOT LIKE '%' || :origin || '%'))         ORDER BY `order` ASC, id ASC")`
   * `suspend fun findEnabledForBook(name: String, origin: String): List<RegexCastRule>`
   */
  static async findEnabledForBook(context: Context, name: string, origin: string): Promise<RegexCastRule[]> {
    const sql: string = 'SELECT * FROM regex_cast_rules WHERE enabled = 1\n        AND (scope IS NULL OR scope = \'\' OR scope LIKE \'%\' || ? || \'%\' OR scope LIKE \'%\' || ? || \'%\')\n        AND (excludeScope IS NULL OR excludeScope = \'\'\n            OR (excludeScope NOT LIKE \'%\' || ? || \'%\' AND excludeScope NOT LIKE \'%\' || ? || \'%\'))\n        ORDER BY `order` ASC, id ASC';
    const args: RdbValue[] = [name, origin, name, origin];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: RegexCastRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(RegexCastRuleDao.readRegexCastRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("UPDATE regex_cast_rules SET enabled = :enabled WHERE id = :id")`
   * `suspend fun setEnabled(id: Long, enabled: Boolean)`
   */
  static async setEnabled(context: Context, id: number, enabled: boolean): Promise<void> {
    const sql: string = 'UPDATE regex_cast_rules SET enabled = ? WHERE id = ?';
    const args: RdbValue[] = [enabled, id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("SELECT * FROM regex_cast_groups ORDER BY `order` ASC, name COLLATE NOCASE")`
   * `suspend fun getGroups(): List<RegexCastGroup>`
   */
  static async getGroups(context: Context): Promise<RegexCastGroup[]> {
    const sql: string = 'SELECT * FROM regex_cast_groups ORDER BY `order` ASC, name COLLATE NOCASE';
    const resultSet = await RdbQuery.query(context, sql);
    const list: RegexCastGroup[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(RegexCastRuleDao.readRegexCastGroup(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM regex_cast_groups WHERE id = :id")`
   * `suspend fun getGroup(id: String): RegexCastGroup?`
   */
  static async getGroup(context: Context, id: string): Promise<RegexCastGroup | undefined> {
    const sql: string = 'SELECT * FROM regex_cast_groups WHERE id = ?';
    const args: RdbValue[] = [id];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return RegexCastRuleDao.readRegexCastGroup(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT * FROM regex_cast_groups WHERE parentId = :parentId AND name = :name LIMIT 1")`
   * `suspend fun getGroupByName(parentId: String, name: String): RegexCastGroup?`
   */
  static async getGroupByName(context: Context, parentId: string, name: string): Promise<RegexCastGroup | undefined> {
    const sql: string = 'SELECT * FROM regex_cast_groups WHERE parentId = ? AND name = ? LIMIT 1';
    const args: RdbValue[] = [parentId, name];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return RegexCastRuleDao.readRegexCastGroup(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("UPDATE regex_cast_groups SET enabled = :enabled WHERE id = :id")`
   * `suspend fun setGroupEnabled(id: String, enabled: Boolean)`
   */
  static async setGroupEnabled(context: Context, id: string, enabled: boolean): Promise<void> {
    const sql: string = 'UPDATE regex_cast_groups SET enabled = ? WHERE id = ?';
    const args: RdbValue[] = [enabled, id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("DELETE FROM regex_cast_groups WHERE id = :id")`
   * `suspend fun deleteGroupById(id: String)`
   */
  static async deleteGroupById(context: Context, id: string): Promise<void> {
    const sql: string = 'DELETE FROM regex_cast_groups WHERE id = ?';
    const args: RdbValue[] = [id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("UPDATE regex_cast_rules SET groupId = :to WHERE groupId = :from")`
   * `suspend fun moveRulesOutOfGroup(from: String, to: String)`
   */
  static async moveRulesOutOfGroup(context: Context, from: string, to: string): Promise<void> {
    const sql: string = 'UPDATE regex_cast_rules SET groupId = ? WHERE groupId = ?';
    const args: RdbValue[] = [to, from];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("UPDATE regex_cast_groups SET parentId = :to WHERE parentId = :from")`
   * `suspend fun moveChildGroupsOutOfGroup(from: String, to: String)`
   */
  static async moveChildGroupsOutOfGroup(context: Context, from: string, to: string): Promise<void> {
    const sql: string = 'UPDATE regex_cast_groups SET parentId = ? WHERE parentId = ?';
    const args: RdbValue[] = [to, from];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insert(rule: RegexCastRule)`
   */
  static async insert(context: Context, rule: RegexCastRule): Promise<void> {
    const sql: string = 'insert or replace into `regex_cast_rules` (`id`, `name`, `pattern`, `useRegex`, `poolKind`, `poolId`, `itemId`, `voiceEffect`, `groupId`, `enabled`, `order`, `scope`, `excludeScope`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      rule.id === undefined || rule.id === 0 ? null : rule.id,
      rule.name,
      rule.pattern,
      rule.useRegex,
      rule.poolKind,
      rule.poolId,
      rule.itemId,
      rule.voiceEffect,
      rule.groupId,
      rule.enabled,
      rule.order,
      rule.scope ?? null,
      rule.excludeScope ?? null,
      rule.createdAt,
      rule.updatedAt,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Update fun update(rule: RegexCastRule)`
   */
  static async update(context: Context, rule: RegexCastRule): Promise<void> {
    const sql: string = 'update `regex_cast_rules` set `name` = ?, `pattern` = ?, `useRegex` = ?, `poolKind` = ?, `poolId` = ?, `itemId` = ?, `voiceEffect` = ?, `groupId` = ?, `enabled` = ?, `order` = ?, `scope` = ?, `excludeScope` = ?, `createdAt` = ?, `updatedAt` = ? where `id` = ?';
    const args: RdbValue[] = [
      rule.name,
      rule.pattern,
      rule.useRegex,
      rule.poolKind,
      rule.poolId,
      rule.itemId,
      rule.voiceEffect,
      rule.groupId,
      rule.enabled,
      rule.order,
      rule.scope ?? null,
      rule.excludeScope ?? null,
      rule.createdAt,
      rule.updatedAt,
      rule.id,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Update fun updateRules(rules: List<RegexCastRule>)`
   */
  static async updateRules(context: Context, rules: RegexCastRule[]): Promise<void> {
    const sql: string = 'update `regex_cast_rules` set `name` = ?, `pattern` = ?, `useRegex` = ?, `poolKind` = ?, `poolId` = ?, `itemId` = ?, `voiceEffect` = ?, `groupId` = ?, `enabled` = ?, `order` = ?, `scope` = ?, `excludeScope` = ?, `createdAt` = ?, `updatedAt` = ? where `id` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of rules) {
        const args: RdbValue[] = [
          item.name,
          item.pattern,
          item.useRegex,
          item.poolKind,
          item.poolId,
          item.itemId,
          item.voiceEffect,
          item.groupId,
          item.enabled,
          item.order,
          item.scope ?? null,
          item.excludeScope ?? null,
          item.createdAt,
          item.updatedAt,
          item.id,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Delete fun delete(rule: RegexCastRule)`
   */
  static async delete(context: Context, rule: RegexCastRule): Promise<void> {
    const sql: string = 'delete from `regex_cast_rules` where `id` = ?';
    const args: RdbValue[] = [rule.id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insertGroup(group: RegexCastGroup)`
   */
  static async insertGroup(context: Context, group: RegexCastGroup): Promise<void> {
    const sql: string = 'insert or replace into `regex_cast_groups` (`id`, `name`, `parentId`, `order`, `enabled`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      group.id,
      group.name,
      group.parentId,
      group.order,
      group.enabled,
      group.createdAt,
      group.updatedAt,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Update fun updateGroups(groups: List<RegexCastGroup>)`
   */
  static async updateGroups(context: Context, groups: RegexCastGroup[]): Promise<void> {
    const sql: string = 'update `regex_cast_groups` set `name` = ?, `parentId` = ?, `order` = ?, `enabled` = ?, `createdAt` = ?, `updatedAt` = ? where `id` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of groups) {
        const args: RdbValue[] = [
          item.name,
          item.parentId,
          item.order,
          item.enabled,
          item.createdAt,
          item.updatedAt,
          item.id,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 本地扩展（上游 `RegexCastRuleDao` 没有）：清空整表。
   *
   * 上游的「整表替换」是在 ViewModel 里调 `deleteAll` 之类的派生方法，
   * 本地仓储的 save / restore / import 路径统一走「先清空再逐条写」，
   * 需要一条明确的清空语句（而不是在仓储里裸写 SQL）。
   */
  static async deleteAll(context: Context): Promise<void> {
    const sql: string = 'delete from `regex_cast_rules`';
    await RdbQuery.execute(context, sql);
  }

  /**
   * 本地扩展（上游 `RegexCastRuleDao` 没有）：按主键取一条，给编辑弹窗回读用。
   */
  static async getRule(context: Context, id: number): Promise<RegexCastRule | undefined> {
    const sql: string = 'select * from `regex_cast_rules` where `id` = ?';
    const args: RdbValue[] = [id];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return RegexCastRuleDao.readRegexCastRule(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 本地扩展（上游 `RegexCastRuleDao` 没有）：写入一条规则并回读自增主键。
   *
   * 上游 `insert` 声明返回 `Long`，Room 把 rowid 直接回给调用方；本地 `executeSql`
   * 不返回影响行数，只能写完再查一次 `last_insert_rowid()`。界面存完立刻要拿 id 做列表 key，
   * 所以这条查询必须留在 DAO 里，不能让仓储裸写 SQL。
   */
  static async insertReturningId(context: Context, rule: RegexCastRule): Promise<number> {
    await RegexCastRuleDao.insert(context, rule);
    if (rule.id !== undefined && rule.id !== 0) {
      return rule.id;
    }
    const rows = await RdbQuery.queryRows(context, 'select last_insert_rowid() as newId');
    if (rows.length === 0) {
      return 0;
    }
    const value = rows[0]['newId'];
    return typeof value === 'number' ? value : 0;
  }

  /**
   * 本地扩展（上游 `RegexCastRuleDao` 没有）：按主键删一条规则。
   *
   * 上游 `delete(rule)` 收整条实体，本地仓储的删除入口只拿到 id（列表行传下来的就是 id），
   * 为它拼一条只填了 id 的实体没有意义，直接给一个按主键删的方法。
   */
  static async deleteById(context: Context, id: number): Promise<void> {
    const sql: string = 'delete from `regex_cast_rules` where `id` = ?';
    const args: RdbValue[] = [id];
    await RdbQuery.execute(context, sql, args);
  }

  private static readRegexCastGroup(resultSet: relationalStore.ResultSet): RegexCastGroup {
    return {
      id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id')),
      name: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name')),
      parentId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'parentId')),
      order: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'order')),
      enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled')),
      createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt')),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt')),
    };
  }
  private static readRegexCastRule(resultSet: relationalStore.ResultSet): RegexCastRule {
    return {
      id: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'id')),
      name: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name')),
      pattern: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'pattern')),
      useRegex: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'useRegex')),
      poolKind: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'poolKind')),
      poolId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'poolId')),
      itemId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'itemId')),
      voiceEffect: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'voiceEffect')),
      groupId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'groupId')),
      enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled')),
      order: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'order')),
      scope: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'scope')),
      excludeScope: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'excludeScope')),
      createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt')),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt')),
    };
  }
}
