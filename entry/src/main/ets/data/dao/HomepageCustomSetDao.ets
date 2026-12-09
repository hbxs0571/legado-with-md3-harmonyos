/**
 * 上游 `data/dao/HomepageCustomSetDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { HomepageCustomSet } from '../../model/HomepageCustomSet';

export class HomepageCustomSetDao {
  /**
   * 上游 `@Query("SELECT * FROM homepage_custom_sets ORDER BY sortOrder ASC")`
   * `fun flowAll(): Flow<List<HomepageCustomSet>>`
   */
  static async flowAll(context: Context): Promise<HomepageCustomSet[]> {
    const sql: string = 'SELECT * FROM homepage_custom_sets ORDER BY sortOrder ASC';
    const resultSet = await RdbQuery.query(context, sql);
    const list: HomepageCustomSet[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(HomepageCustomSetDao.readHomepageCustomSet(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM homepage_custom_sets WHERE id = :id")`
   * `suspend fun getById(id: String): HomepageCustomSet?`
   */
  static async getById(context: Context, id: string): Promise<HomepageCustomSet | undefined> {
    const sql: string = 'SELECT * FROM homepage_custom_sets WHERE id = ?';
    const args: RdbValue[] = [id];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return HomepageCustomSetDao.readHomepageCustomSet(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("UPDATE homepage_custom_sets SET name = :name WHERE id = :id")`
   * `suspend fun rename(id: String, name: String)`
   */
  static async rename(context: Context, id: string, name: string): Promise<void> {
    const sql: string = 'UPDATE homepage_custom_sets SET name = ? WHERE id = ?';
    const args: RdbValue[] = [name, id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("UPDATE homepage_custom_sets SET sortOrder = :order WHERE id = :id")`
   * `suspend fun setSortOrder(id: String, order: Int)`
   */
  static async setSortOrder(context: Context, id: string, order: number): Promise<void> {
    const sql: string = 'UPDATE homepage_custom_sets SET sortOrder = ? WHERE id = ?';
    const args: RdbValue[] = [order, id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("DELETE FROM homepage_custom_sets WHERE id = :id")`
   * `suspend fun delete(id: String)`
   */
  static async delete(context: Context, id: string): Promise<void> {
    const sql: string = 'DELETE FROM homepage_custom_sets WHERE id = ?';
    const args: RdbValue[] = [id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("SELECT * FROM homepage_custom_sets ORDER BY sortOrder ASC")`
   * `fun getAll(): List<HomepageCustomSet>`
   */
  static async getAll(context: Context): Promise<HomepageCustomSet[]> {
    const sql: string = 'SELECT * FROM homepage_custom_sets ORDER BY sortOrder ASC';
    const resultSet = await RdbQuery.query(context, sql);
    const list: HomepageCustomSet[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(HomepageCustomSetDao.readHomepageCustomSet(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("DELETE FROM homepage_custom_sets")`
   * `fun deleteAll()`
   */
  static async deleteAll(context: Context): Promise<void> {
    const sql: string = 'DELETE FROM homepage_custom_sets';
    await RdbQuery.execute(context, sql);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun upsert(customSet: HomepageCustomSet)`
   */
  static async upsert(context: Context, customSet: HomepageCustomSet): Promise<void> {
    const sql: string = 'insert or replace into `homepage_custom_sets` (`id`, `name`, `sortOrder`) values (?, ?, ?)';
    const args: RdbValue[] = [
      customSet.id,
      customSet.name,
      customSet.sortOrder,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insertAll(sets: List<HomepageCustomSet>)`
   */
  static async insertAll(context: Context, sets: HomepageCustomSet[]): Promise<void> {
    const sql: string = 'insert or replace into `homepage_custom_sets` (`id`, `name`, `sortOrder`) values (?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const row of sets) {
        const args: RdbValue[] = [
          row.id,
          row.name,
          row.sortOrder,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }


  /**
   * 上游 `HomepageCustomSetDao.kt:28-31` `suspend fun batchSetSortOrders(orders: Map<String, Int>)`：
   * 逐项按 id 写 sortOrder。
   */
  static async batchSetSortOrders(context: Context, orders: Map<string, number>): Promise<void> {
    const ids: string[] = Array.from(orders.keys());
    await RdbQuery.inTransaction(context, async () => {
      for (const id of ids) {
        const order: number | undefined = orders.get(id);
        await HomepageCustomSetDao.setSortOrder(context, id, order === undefined ? 0 : order);
      }
    });
  }

  /**
   * 上游 `HomepageCustomSetDao.kt:45-51` `@Transaction fun replaceAll(sets)`：
   * 清表后整批写回，空列表时只清表。
   */
  static async replaceAll(context: Context, sets: HomepageCustomSet[]): Promise<void> {
    await RdbQuery.inTransaction(context, async () => {
      await HomepageCustomSetDao.deleteAll(context);
      if (sets.length > 0) {
        await HomepageCustomSetDao.insertAll(context, sets);
      }
    });
  }

  private static readHomepageCustomSet(resultSet: relationalStore.ResultSet): HomepageCustomSet {
    return {
      id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id')),
      name: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name')),
      sortOrder: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'sortOrder')),
    };
  }
}
