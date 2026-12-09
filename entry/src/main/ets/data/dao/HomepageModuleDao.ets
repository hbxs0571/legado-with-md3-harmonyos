/**
 * 上游 `data/dao/HomepageModuleDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { HomepageModule } from '../../model/HomepageModule';

export class HomepageModuleDao {
  /**
   * 上游 `@Query("SELECT * FROM homepage_modules WHERE isEnabled = 1 ORDER BY sortOrder ASC")`
   * `fun flowEnabled(): Flow<List<HomepageModule>>`
   */
  static async flowEnabled(context: Context): Promise<HomepageModule[]> {
    const sql: string = 'SELECT * FROM homepage_modules WHERE isEnabled = 1 ORDER BY sortOrder ASC';
    const resultSet = await RdbQuery.query(context, sql);
    const list: HomepageModule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(HomepageModuleDao.readHomepageModule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM homepage_modules WHERE sourceUrl = :sourceUrl ORDER BY sortOrder ASC")`
   * `fun flowBySource(sourceUrl: String): Flow<List<HomepageModule>>`
   */
  static async flowBySource(context: Context, sourceUrl: string): Promise<HomepageModule[]> {
    const sql: string = 'SELECT * FROM homepage_modules WHERE sourceUrl = ? ORDER BY sortOrder ASC';
    const args: RdbValue[] = [sourceUrl];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: HomepageModule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(HomepageModuleDao.readHomepageModule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM homepage_modules WHERE id = :id")`
   * `suspend fun getById(id: String): HomepageModule?`
   */
  static async getById(context: Context, id: string): Promise<HomepageModule | undefined> {
    const sql: string = 'SELECT * FROM homepage_modules WHERE id = ?';
    const args: RdbValue[] = [id];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return HomepageModuleDao.readHomepageModule(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("UPDATE homepage_modules SET isEnabled = :enabled WHERE id = :id")`
   * `suspend fun setEnabled(id: String, enabled: Boolean)`
   */
  static async setEnabled(context: Context, id: string, enabled: boolean): Promise<void> {
    const sql: string = 'UPDATE homepage_modules SET isEnabled = ? WHERE id = ?';
    const args: RdbValue[] = [enabled, id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("UPDATE homepage_modules SET sortOrder = :order WHERE id = :id")`
   * `suspend fun setSortOrder(id: String, order: Int)`
   */
  static async setSortOrder(context: Context, id: string, order: number): Promise<void> {
    const sql: string = 'UPDATE homepage_modules SET sortOrder = ? WHERE id = ?';
    const args: RdbValue[] = [order, id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("UPDATE homepage_modules SET customSetTitle = :title WHERE id = :id")`
   * `suspend fun setCustomSetTitle(id: String, title: String?)`
   */
  static async setCustomSetTitle(context: Context, id: string, title: string | undefined): Promise<void> {
    const sql: string = 'UPDATE homepage_modules SET customSetTitle = ? WHERE id = ?';
    const args: RdbValue[] = [title ?? null, id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("UPDATE homepage_modules SET customSetId = :setId WHERE id = :id")`
   * `suspend fun setCustomSetId(id: String, setId: String?)`
   */
  static async setCustomSetId(context: Context, id: string, setId: string | undefined): Promise<void> {
    const sql: string = 'UPDATE homepage_modules SET customSetId = ? WHERE id = ?';
    const args: RdbValue[] = [setId ?? null, id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("DELETE FROM homepage_modules WHERE id = :id")`
   * `suspend fun delete(id: String)`
   */
  static async delete(context: Context, id: string): Promise<void> {
    const sql: string = 'DELETE FROM homepage_modules WHERE id = ?';
    const args: RdbValue[] = [id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("DELETE FROM homepage_modules WHERE customSetId = :setId")`
   * `suspend fun deleteByCustomSetId(setId: String)`
   */
  static async deleteByCustomSetId(context: Context, setId: string): Promise<void> {
    const sql: string = 'DELETE FROM homepage_modules WHERE customSetId = ?';
    const args: RdbValue[] = [setId];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("DELETE FROM homepage_modules WHERE sourceUrl = :sourceUrl AND isUserCreated = 0 AND id NOT IN (:currentIds)")`
   * `suspend fun deleteStale(sourceUrl: String, currentIds: List<String>)`
   */
  static async deleteStale(context: Context, sourceUrl: string, currentIds: string[]): Promise<void> {
    const currentIdsPlaceholders: string = currentIds.map(() => '?').join(', ');
    const sql: string = 'DELETE FROM homepage_modules WHERE sourceUrl = ? AND isUserCreated = 0 AND id NOT IN ' + '(' + currentIdsPlaceholders + ')';
    const args: RdbValue[] = [sourceUrl, ...currentIds];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("SELECT * FROM homepage_modules ORDER BY sortOrder ASC")`
   * `fun flowAll(): Flow<List<HomepageModule>>`
   */
  static async flowAll(context: Context): Promise<HomepageModule[]> {
    const sql: string = 'SELECT * FROM homepage_modules ORDER BY sortOrder ASC';
    const resultSet = await RdbQuery.query(context, sql);
    const list: HomepageModule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(HomepageModuleDao.readHomepageModule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM homepage_modules ORDER BY sortOrder ASC")`
   * `fun getAll(): List<HomepageModule>`
   */
  static async getAll(context: Context): Promise<HomepageModule[]> {
    const sql: string = 'SELECT * FROM homepage_modules ORDER BY sortOrder ASC';
    const resultSet = await RdbQuery.query(context, sql);
    const list: HomepageModule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(HomepageModuleDao.readHomepageModule(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("DELETE FROM homepage_modules")`
   * `fun deleteAll()`
   */
  static async deleteAll(context: Context): Promise<void> {
    const sql: string = 'DELETE FROM homepage_modules';
    await RdbQuery.execute(context, sql);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun upsertAll(modules: List<HomepageModule>)`
   */
  static async upsertAll(context: Context, modules: HomepageModule[]): Promise<void> {
    const sql: string = 'insert or replace into `homepage_modules` (`id`, `sourceUrl`, `moduleKey`, `type`, `title`, `args`, `layoutConfig`, `url`, `isEnabled`, `sortOrder`, `customSetId`, `isUserCreated`, `customTitle`, `customSetTitle`, `sourceJsonHash`, `syncedAt`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const row of modules) {
        const args: RdbValue[] = [
          row.id,
          row.sourceUrl,
          row.moduleKey,
          row.type,
          row.title,
          row.args ?? null,
          row.layoutConfig ?? null,
          row.url ?? null,
          row.isEnabled,
          row.sortOrder,
          row.customSetId ?? null,
          row.isUserCreated,
          row.customTitle ?? null,
          row.customSetTitle ?? null,
          row.sourceJsonHash ?? null,
          row.syncedAt,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }


  /**
   * 上游 `HomepageModuleDao.kt:31-34` `suspend fun batchSetSortOrders(orders: Map<String, Int>)`：
   * 逐项按 id 写 sortOrder。
   */
  static async batchSetSortOrders(context: Context, orders: Map<string, number>): Promise<void> {
    const ids: string[] = Array.from(orders.keys());
    await RdbQuery.inTransaction(context, async () => {
      for (const id of ids) {
        const order: number | undefined = orders.get(id);
        await HomepageModuleDao.setSortOrder(context, id, order === undefined ? 0 : order);
      }
    });
  }

  /**
   * 上游 `HomepageModuleDao.kt:59-66` `@Transaction suspend fun replaceAll(modules)`：
   * 清表后整批 upsert，空列表时只清表。
   */
  static async replaceAll(context: Context, modules: HomepageModule[]): Promise<void> {
    await RdbQuery.inTransaction(context, async () => {
      await HomepageModuleDao.deleteAll(context);
      if (modules.length > 0) {
        await HomepageModuleDao.upsertAll(context, modules);
      }
    });
  }

  private static readHomepageModule(resultSet: relationalStore.ResultSet): HomepageModule {
    return {
      id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id')),
      sourceUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'sourceUrl')),
      moduleKey: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'moduleKey')),
      type: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'type')),
      title: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'title')),
      args: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'args')),
      layoutConfig: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'layoutConfig')),
      url: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'url')),
      isEnabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'isEnabled')),
      sortOrder: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'sortOrder')),
      customSetId: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'customSetId')),
      isUserCreated: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'isUserCreated')),
      customTitle: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'customTitle')),
      customSetTitle: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'customSetTitle')),
      sourceJsonHash: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'sourceJsonHash')),
      syncedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'syncedAt')),
    };
  }
}
