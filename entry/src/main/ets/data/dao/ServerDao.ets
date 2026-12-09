/**
 * 上游 `data/dao/ServerDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { Server } from '../../model/Server';

export class ServerDao {
  /**
   * 上游 `@Query("select * from servers order by sortNumber")`
   * `fun observeAll(): Flow<List<Server>>`
   */
  static async observeAll(context: Context): Promise<Server[]> {
    const sql: string = 'select * from servers order by sortNumber';
    const resultSet = await RdbQuery.query(context, sql);
    const list: Server[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ServerDao.readServer(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from servers order by sortNumber")`
   * `val all: List<Server>`
   */
  static async all(context: Context): Promise<Server[]> {
    const sql: string = 'select * from servers order by sortNumber';
    const resultSet = await RdbQuery.query(context, sql);
    const list: Server[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ServerDao.readServer(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from servers where id = :id")`
   * `fun get(id: Long): Server?`
   */
  static async get(context: Context, id: number): Promise<Server | undefined> {
    const sql: string = 'select * from servers where id = ?';
    const args: RdbValue[] = [id];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return ServerDao.readServer(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("delete from servers where id = :id")`
   * `fun delete(id: Long)`
   */
  static async deleteById(context: Context, id: number): Promise<void> {
    const sql: string = 'delete from servers where id = ?';
    const args: RdbValue[] = [id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("delete from servers where id < 0")`
   * `fun deleteDefault()`
   */
  static async deleteDefault(context: Context): Promise<void> {
    const sql: string = 'delete from servers where id < 0';
    await RdbQuery.execute(context, sql);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insert(vararg server: Server)`
   */
  static async insert(context: Context, server: Server[]): Promise<void> {
    const sql: string = 'insert or replace into `servers` (`id`, `name`, `type`, `config`, `sortNumber`) values (?, ?, ?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of server) {
        const args: RdbValue[] = [
          item.id,
          item.name,
          item.type,
          item.config ?? null,
          item.sortNumber,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Update(onConflict = OnConflictStrategy.REPLACE) fun update(vararg server: Server)`
   */
  static async update(context: Context, server: Server[]): Promise<void> {
    const sql: string = 'update or replace `servers` set `name` = ?, `type` = ?, `config` = ?, `sortNumber` = ? where `id` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of server) {
        const args: RdbValue[] = [
          item.name,
          item.type,
          item.config ?? null,
          item.sortNumber,
          item.id,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Delete fun delete(vararg server: Server)`
   */
  static async delete(context: Context, server: Server[]): Promise<void> {
    const sql: string = 'delete from `servers` where `id` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of server) {
        const args: RdbValue[] = [item.id];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 本地扩展（上游 `ServerDao` 没有）：清空整表。
   *
   * 上游的「整表替换」是在 ViewModel 里调 `deleteAll` 之类的派生方法，
   * 本地仓储的 save / restore / import 路径统一走「先清空再逐条写」，
   * 需要一条明确的清空语句（而不是在仓储里裸写 SQL）。
   */
  static async deleteAll(context: Context): Promise<void> {
    const sql: string = 'delete from `servers`';
    await RdbQuery.execute(context, sql);
  }

  private static readServer(resultSet: relationalStore.ResultSet): Server {
    return {
      id: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'id')),
      name: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name')),
      type: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'type')),
      config: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'config')),
      sortNumber: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'sortNumber')),
    };
  }
}
