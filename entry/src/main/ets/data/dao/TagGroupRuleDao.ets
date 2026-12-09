/**
 * 上游 `data/dao/TagGroupRuleDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { TagGroupRule } from '../../model/TagGroupRule';

export class TagGroupRuleDao {
  /**
   * 上游 `@Query("SELECT * FROM tag_group_rules ORDER BY `order`")`
   * `fun flowAll(): Flow<List<TagGroupRule>>`
   */
  static async flowAll(context: Context): Promise<TagGroupRule[]> {
    const sql: string = 'SELECT * FROM tag_group_rules ORDER BY `order`';
    const resultSet = await RdbQuery.query(context, sql);
    const list: TagGroupRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(TagGroupRuleDao.readTagGroupRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM tag_group_rules ORDER BY `order` ASC")`
   * `fun getAll(): List<TagGroupRule>`
   */
  static async getAll(context: Context): Promise<TagGroupRule[]> {
    const sql: string = 'SELECT * FROM tag_group_rules ORDER BY `order` ASC';
    const resultSet = await RdbQuery.query(context, sql);
    const list: TagGroupRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(TagGroupRuleDao.readTagGroupRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM tag_group_rules WHERE id = :id")`
   * `suspend fun getById(id: Long): TagGroupRule?`
   */
  static async getById(context: Context, id: number): Promise<TagGroupRule | undefined> {
    const sql: string = 'SELECT * FROM tag_group_rules WHERE id = ?';
    const args: RdbValue[] = [id];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return TagGroupRuleDao.readTagGroupRule(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT * FROM tag_group_rules WHERE id IN (:ids)")`
   * `suspend fun getByIds(ids: Set<Long>): List<TagGroupRule>`
   */
  static async getByIds(context: Context, ids: number[]): Promise<TagGroupRule[]> {
    const idsPlaceholders: string = ids.map(() => '?').join(', ');
    const sql: string = 'SELECT * FROM tag_group_rules WHERE id IN ' + '(' + idsPlaceholders + ')';
    const args: RdbValue[] = [...ids];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: TagGroupRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(TagGroupRuleDao.readTagGroupRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM tag_group_rules WHERE groupName = :groupName LIMIT 1")`
   * `suspend fun getByGroupName(groupName: String): TagGroupRule?`
   */
  static async getByGroupName(context: Context, groupName: string): Promise<TagGroupRule | undefined> {
    const sql: string = 'SELECT * FROM tag_group_rules WHERE groupName = ? LIMIT 1';
    const args: RdbValue[] = [groupName];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return TagGroupRuleDao.readTagGroupRule(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT COALESCE(MAX(`order`), -1) FROM tag_group_rules")`
   * `val maxOrder: Int`
   */
  static async maxOrder(context: Context): Promise<number> {
    const sql: string = 'SELECT COALESCE(MAX(`order`), -1) FROM tag_group_rules';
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
   * 上游 `@Query("DELETE FROM tag_group_rules")`
   * `suspend fun deleteAll()`
   */
  static async deleteAll(context: Context): Promise<void> {
    const sql: string = 'DELETE FROM tag_group_rules';
    await RdbQuery.execute(context, sql);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insert(vararg rule: TagGroupRule)`
   */
  static async insert(context: Context, rule: TagGroupRule[]): Promise<void> {
    const sql: string = 'insert or replace into `tag_group_rules` (`id`, `pattern`, `groupName`, `order`) values (?, ?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const row of rule) {
        const args: RdbValue[] = [
          row.id,
          row.pattern,
          row.groupName,
          row.order,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Update fun update(vararg rule: TagGroupRule)`
   */
  static async update(context: Context, rule: TagGroupRule[]): Promise<void> {
    const sql: string = 'update `tag_group_rules` set `pattern` = ?, `groupName` = ?, `order` = ? where `id` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const row of rule) {
        const args: RdbValue[] = [
          row.pattern,
          row.groupName,
          row.order,
          row.id,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Delete fun delete(vararg rule: TagGroupRule)`
   */
  static async delete(context: Context, rule: TagGroupRule[]): Promise<void> {
    const sql: string = 'delete from `tag_group_rules` where `id` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const row of rule) {
        const args: RdbValue[] = [row.id];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }


  /**
   * 上游 `TagGroupRuleDao.kt:45-51` `@Transaction suspend fun replaceAll(rules)`：
   * 清表后整批写回，空列表时只清表。
   */
  static async replaceAll(context: Context, rules: TagGroupRule[]): Promise<void> {
    await RdbQuery.inTransaction(context, async () => {
      await TagGroupRuleDao.deleteAll(context);
      if (rules.length > 0) {
        await TagGroupRuleDao.insert(context, rules);
      }
    });
  }

  private static readTagGroupRule(resultSet: relationalStore.ResultSet): TagGroupRule {
    return {
      id: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'id')),
      pattern: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'pattern')),
      groupName: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'groupName')),
      order: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'order')),
    };
  }
}
