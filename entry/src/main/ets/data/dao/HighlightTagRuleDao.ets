/**
 * 上游 `data/dao/HighlightTagRuleDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { HighlightTagRule } from '../../model/HighlightTagRule';

export class HighlightTagRuleDao {
  /**
   * 上游 `@Query("SELECT * FROM highlight_tag_rules ORDER BY `order` ASC")`
   * `fun flowAll(): Flow<List<HighlightTagRule>>`
   */
  static async flowAll(context: Context): Promise<HighlightTagRule[]> {
    const sql: string = 'SELECT * FROM highlight_tag_rules ORDER BY `order` ASC';
    const resultSet = await RdbQuery.query(context, sql);
    const list: HighlightTagRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(HighlightTagRuleDao.readHighlightTagRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM highlight_tag_rules WHERE id = :id")`
   * `suspend fun getById(id: Long): HighlightTagRule?`
   */
  static async getById(context: Context, id: number): Promise<HighlightTagRule | undefined> {
    const sql: string = 'SELECT * FROM highlight_tag_rules WHERE id = ?';
    const args: RdbValue[] = [id];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return HighlightTagRuleDao.readHighlightTagRule(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT * FROM highlight_tag_rules WHERE id IN (:ids)")`
   * `suspend fun getByIds(ids: Set<Long>): List<HighlightTagRule>`
   */
  static async getByIds(context: Context, ids: number[]): Promise<HighlightTagRule[]> {
    const idsPlaceholders: string = ids.map(() => '?').join(', ');
    const sql: string = 'SELECT * FROM highlight_tag_rules WHERE id IN ' + '(' + idsPlaceholders + ')';
    const args: RdbValue[] = [...ids];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: HighlightTagRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(HighlightTagRuleDao.readHighlightTagRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM highlight_tag_rules WHERE enabled = 1 ORDER BY `order` ASC")`
   * `suspend fun getEnabled(): List<HighlightTagRule>`
   */
  static async getEnabled(context: Context): Promise<HighlightTagRule[]> {
    const sql: string = 'SELECT * FROM highlight_tag_rules WHERE enabled = 1 ORDER BY `order` ASC';
    const resultSet = await RdbQuery.query(context, sql);
    const list: HighlightTagRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(HighlightTagRuleDao.readHighlightTagRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("DELETE FROM highlight_tag_rules")`
   * `suspend fun deleteAll()`
   */
  static async deleteAll(context: Context): Promise<void> {
    const sql: string = 'DELETE FROM highlight_tag_rules';
    await RdbQuery.execute(context, sql);
  }

  /**
   * 上游 `@Query("SELECT * FROM highlight_tag_rules ORDER BY `order` ASC")`
   * `fun getAll(): List<HighlightTagRule>`
   */
  static async getAll(context: Context): Promise<HighlightTagRule[]> {
    const sql: string = 'SELECT * FROM highlight_tag_rules ORDER BY `order` ASC';
    const resultSet = await RdbQuery.query(context, sql);
    const list: HighlightTagRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(HighlightTagRuleDao.readHighlightTagRule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insert(vararg rules: HighlightTagRule)`
   */
  static async insert(context: Context, rules: HighlightTagRule[]): Promise<void> {
    const sql: string = 'insert or replace into `highlight_tag_rules` (`id`, `title`, `pattern`, `enabled`, `order`) values (?, ?, ?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const row of rules) {
        const args: RdbValue[] = [
          row.id,
          row.title,
          row.pattern,
          row.enabled,
          row.order,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Update fun update(vararg rules: HighlightTagRule)`
   */
  static async update(context: Context, rules: HighlightTagRule[]): Promise<void> {
    const sql: string = 'update `highlight_tag_rules` set `title` = ?, `pattern` = ?, `enabled` = ?, `order` = ? where `id` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const row of rules) {
        const args: RdbValue[] = [
          row.title,
          row.pattern,
          row.enabled,
          row.order,
          row.id,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Delete fun delete(vararg rules: HighlightTagRule)`
   */
  static async delete(context: Context, rules: HighlightTagRule[]): Promise<void> {
    const sql: string = 'delete from `highlight_tag_rules` where `id` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const row of rules) {
        const args: RdbValue[] = [row.id];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }


  /**
   * 上游 `HighlightTagRuleDao.kt:42-48` `@Transaction suspend fun replaceAll(rules)`：
   * 清表后整批写回，空列表时只清表。
   */
  static async replaceAll(context: Context, rules: HighlightTagRule[]): Promise<void> {
    await RdbQuery.inTransaction(context, async () => {
      await HighlightTagRuleDao.deleteAll(context);
      if (rules.length > 0) {
        await HighlightTagRuleDao.insert(context, rules);
      }
    });
  }

  private static readHighlightTagRule(resultSet: relationalStore.ResultSet): HighlightTagRule {
    return {
      id: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'id')),
      title: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'title')),
      pattern: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'pattern')),
      enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled')),
      order: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'order')),
    };
  }
}
