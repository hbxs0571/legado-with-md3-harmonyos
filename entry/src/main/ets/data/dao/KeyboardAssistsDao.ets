/**
 * 上游 `data/dao/KeyboardAssistsDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { KeyboardAssist } from '../repository/KeyboardAssistRepository';

export class KeyboardAssistsDao {
  /**
   * 上游 `@Query("select * from keyboardAssists order by serialNo")`
   * `val all: List<KeyboardAssist>`
   */
  static async all(context: Context): Promise<KeyboardAssist[]> {
    const sql: string = 'select * from keyboardAssists order by serialNo';
    const resultSet = await RdbQuery.query(context, sql);
    const list: KeyboardAssist[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(KeyboardAssistsDao.readKeyboardAssist(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from keyboardAssists where type = :type order by serialNo")`
   * `fun getByType(type: Int): List<KeyboardAssist>`
   */
  static async getByType(context: Context, type: number): Promise<KeyboardAssist[]> {
    const sql: string = 'select * from keyboardAssists where type = ? order by serialNo';
    const args: RdbValue[] = [type];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: KeyboardAssist[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(KeyboardAssistsDao.readKeyboardAssist(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from keyboardAssists order by serialNo")`
   * `val flowAll: Flow<List<KeyboardAssist>>`
   */
  static async flowAll(context: Context): Promise<KeyboardAssist[]> {
    const sql: string = 'select * from keyboardAssists order by serialNo';
    const resultSet = await RdbQuery.query(context, sql);
    const list: KeyboardAssist[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(KeyboardAssistsDao.readKeyboardAssist(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from keyboardAssists where type = :type order by serialNo")`
   * `fun flowByType(type: Int): Flow<List<KeyboardAssist>>`
   */
  static async flowByType(context: Context, type: number): Promise<KeyboardAssist[]> {
    const sql: string = 'select * from keyboardAssists where type = ? order by serialNo';
    const args: RdbValue[] = [type];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: KeyboardAssist[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(KeyboardAssistsDao.readKeyboardAssist(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select max(serialNo) from keyboardAssists order by serialNo")`
   * `val maxSerialNo: Int`
   */
  static async maxSerialNo(context: Context): Promise<number> {
    const sql: string = 'select max(serialNo) from keyboardAssists order by serialNo';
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
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insert(vararg keyboardAssist: KeyboardAssist)`
   */
  static async insert(context: Context, keyboardAssist: KeyboardAssist[]): Promise<void> {
    const sql: string = 'insert or replace into `keyboardAssists` (`type`, `key`, `value`, `serialNo`) values (?, ?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of keyboardAssist) {
        const args: RdbValue[] = [
          item.type,
          item.key,
          item.value,
          item.serialNo,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Update fun update(vararg keyboardAssist: KeyboardAssist)`
   */
  static async update(context: Context, keyboardAssist: KeyboardAssist[]): Promise<void> {
    const sql: string = 'update `keyboardAssists` set `value` = ?, `serialNo` = ? where `type` = ? and `key` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of keyboardAssist) {
        const args: RdbValue[] = [
          item.value,
          item.serialNo,
          item.type,
          item.key,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Delete fun delete(vararg keyboardAssist: KeyboardAssist)`
   */
  static async delete(context: Context, keyboardAssist: KeyboardAssist[]): Promise<void> {
    const sql: string = 'delete from `keyboardAssists` where `type` = ? and `key` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of keyboardAssist) {
        const args: RdbValue[] = [item.type, item.key];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 本地扩展（上游 `KeyboardAssistsDao` 没有）：清空整表。
   *
   * 上游的「整表替换」是在 ViewModel 里调 `deleteAll` 之类的派生方法，
   * 本地仓储的 save / restore / import 路径统一走「先清空再逐条写」，
   * 需要一条明确的清空语句（而不是在仓储里裸写 SQL）。
   */
  static async deleteAll(context: Context): Promise<void> {
    const sql: string = 'delete from `keyboardAssists`';
    await RdbQuery.execute(context, sql);
  }

  /** 本地扩展：上游灌默认数据前用 count(*) 判空（AppDatabase.kt:460-470），DAO 无此查询，补一条。 */
  static async countAll(context: Context): Promise<number> {
    const sql: string = 'SELECT count(*) FROM `keyboardAssists`';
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

  private static readKeyboardAssist(resultSet: relationalStore.ResultSet): KeyboardAssist {
    return {
      type: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'type')),
      key: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'key')),
      value: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'value')),
      serialNo: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'serialNo')),
    };
  }
}
