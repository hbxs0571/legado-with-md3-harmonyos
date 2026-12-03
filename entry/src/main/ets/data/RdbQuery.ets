import { relationalStore } from '@kit.ArkData';
import { RdbSchema } from './RdbSchema';

/** SQL 绑定参数类型，对齐 relationalStore.ValueType。 */
export type RdbValue = number | string | boolean | Uint8Array | null;

/**
 * 关系型数据库唯一入口。
 *
 * 全工程只从这里取 RdbStore 并执行 SQL，对齐上游 Room 的 `AppDatabase` 单一实例语义。
 * 取代原先散在 40 个仓储里的 `RdbStore.getStore(context)` 直接调用——
 * 那样每处都要自己 `await RdbSchema.ensure(store)`，漏一处就在老库上炸。
 *
 * 三条约束：
 * 1. 开库必须 `setLocale('zh')`。relationalStore 的中文排序规则名是 LOCALES（不是 SQLite 文档的 LOCALIZED），
 *    且未设 locale 时 `ORDER BY x COLLATE LOCALES` 不报错但返回空结果集。那种静默失败会让界面显示「没有数据」。
 * 2. 开库后必须 `RdbSchema.ensure()`，它全是 IF NOT EXISTS + 吞 duplicate column 的幂等语句。
 * 3. 写操作走 `inTransaction()`，不要把 beginTransaction/commit/rollBack 散到业务里——
 *    上游每个写方法都是 `@Transaction` 或单条 `@Insert`，事务边界由 DAO 声明。
 */
export class RdbQuery {
  /** 库文件名，落在 context.databaseDir 下。 */
  private static readonly storeName: string = 'legado.db';
  /** 打开中的 Promise，并发调用共享同一个，避免重复开库（SDK 注释明确不支持并发打开）。 */
  private static opening: Promise<relationalStore.RdbStore> | null = null;
  /** 已打开的实例。 */
  private static opened: relationalStore.RdbStore | null = null;
  /** 写操作串行队列，避免同表并发写互相踩事务。 */
  private static writeQueue: Promise<void> = Promise.resolve();
  /** 当前事务嵌套深度；>0 表示已在事务里，内层直接并入外层事务。 */
  private static depth: number = 0;

  /**
   * 取库实例；首次调用时打开、设 locale、建表。
   *
   * 这是全工程唯一的 RdbStore 获取点。仓储、DAO、迁移一律经由本方法，
   * 不允许在别处直接调用 `relationalStore.getRdbStore`。
   */
  static store(context: Context): Promise<relationalStore.RdbStore> {
    if (RdbQuery.opened !== null) {
      return Promise.resolve(RdbQuery.opened);
    }
    if (RdbQuery.opening !== null) {
      return RdbQuery.opening;
    }
    const opening = RdbQuery.open(context);
    RdbQuery.opening = opening;
    return opening;
  }

  private static async open(context: Context): Promise<relationalStore.RdbStore> {
    try {
      const store = await relationalStore.getRdbStore(context, {
        name: RdbQuery.storeName,
        securityLevel: relationalStore.SecurityLevel.S2
      });
      // 必须先设 locale，否则 COLLATE LOCALES 会静默返回空结果集
      await store.setLocale('zh');
      await RdbSchema.ensure(store);
      RdbQuery.opened = store;
      return store;
    } finally {
      // 无论成败都清掉 opening，失败后允许重试
      RdbQuery.opening = null;
    }
  }

  /**
   * 执行一条查询，返回 ResultSet。调用方负责 `close()`。
   *
   * 不在这里 close 是因为 DAO 需要逐行读；由 DAO 的 `finally` 关闭，
   * 对齐上游 Room 的游标生命周期。
   */
  static async query(
    context: Context,
    sql: string,
    bindArgs?: RdbValue[]
  ): Promise<relationalStore.ResultSet> {
    const store = await RdbQuery.store(context);
    return bindArgs === undefined ? store.querySql(sql) : store.querySql(sql, bindArgs);
  }

  /**
   * 执行一条查询并把所有行读成对象数组，自动关闭 ResultSet。
   *
   * 只用于「列名在运行时已知」的通用场景（如备份导出、结构自检）。
   * 强类型读取仍走 DAO 里的 `RdbCodec` 逐列取，避免类型漂移。
   *
   * 值域用 `RdbValue` 而不是 `Object`：SQL 里 NULL 是合法列值，
   * 而 `Object` 不含 null，ArkTS 严格模式会直接拒绝赋值（10605999）。
   */
  static async queryRows(
    context: Context,
    sql: string,
    bindArgs?: RdbValue[]
  ): Promise<Record<string, RdbValue>[]> {
    const resultSet = await RdbQuery.query(context, sql, bindArgs);
    try {
      const rows: Record<string, RdbValue>[] = [];
      const columnNames = resultSet.getColumnNames();
      while (resultSet.goToNextRow()) {
        const row: Record<string, RdbValue> = {};
        for (let index = 0; index < columnNames.length; index++) {
          const name = columnNames[index];
          if (name === undefined) { continue; }
          if (resultSet.isColumnNull(index)) {
            // NULL 列直接写 null，不经过 getValue（其返回 ValueType 含 bigint/Asset，收窄不安全）
            row[name] = null;
          } else {
            // 列类型在运行时才知，按 getColumnTypeSync 分派；未识别的类型退回字符串。
            // 注意 getColumnType 返回 Promise，这里必须用同步版，否则比较的是 Promise 与枚举。
            const columnType = resultSet.getColumnTypeSync(index);
            if (columnType === relationalStore.ColumnType.INTEGER) {
              row[name] = resultSet.getLong(index);
            } else if (columnType === relationalStore.ColumnType.REAL) {
              row[name] = resultSet.getDouble(index);
            } else {
              row[name] = resultSet.getString(index);
            }
          }
        }
        rows.push(row);
      }
      return rows;
    } finally {
      resultSet.close();
    }
  }

  /** 执行一条写语句（INSERT/UPDATE/DELETE/DDL）。 */
  static async execute(context: Context, sql: string, bindArgs?: RdbValue[]): Promise<void> {
    const store = await RdbQuery.store(context);
    if (bindArgs === undefined) {
      await store.executeSql(sql);
    } else {
      await store.executeSql(sql, bindArgs);
    }
  }

  /**
   * 在一个事务里执行 `body`，成功提交、失败回滚并抛出。
   *
   * 串行化：并发调用会排队，避免两个事务交错（relationalStore 的事务是连接级的，
   * 交叉 begin 会直接报错）。
   *
   * 可嵌套：已经在事务里（depth > 0）时直接并入外层事务，不再排进写队列——
   * 否则外层事务还占着队列，内层永远等不到，直接死锁。
   * 需要嵌套的真实场景：`RdbMigration` 先开事务，再调仓储的 `migrateFromPreferences`，
   * 而后者调用的 DAO 写方法自带 `inTransaction`。
   */
  static inTransaction(context: Context, body: () => Promise<void>): Promise<void> {
    if (RdbQuery.depth > 0) {
      return RdbQuery.nested(context, body);
    }
    const operation = RdbQuery.writeQueue.then(async (): Promise<void> => {
      const store = await RdbQuery.store(context);
      store.beginTransaction();
      RdbQuery.depth = 1;
      try {
        await body();
        RdbQuery.depth = 0;
        store.commit();
      } catch (error) {
        RdbQuery.depth = 0;
        store.rollBack();
        throw new Error(`事务执行失败：${error instanceof Error ? error.message : String(error)}`);
      }
    });
    RdbQuery.writeQueue = operation.then((): void => {}, (_error: Error): void => {});
    return operation;
  }

  /**
   * 在一个事务里执行 `body` 并返回其值（用于「先查后写」的原子操作）。
   */
  static inTransactionWith<T>(context: Context, body: () => Promise<T>): Promise<T> {
    if (RdbQuery.depth > 0) {
      return RdbQuery.nestedWith(context, body);
    }
    const operation = RdbQuery.writeQueue.then(async (): Promise<T> => {
      const store = await RdbQuery.store(context);
      store.beginTransaction();
      RdbQuery.depth = 1;
      try {
        const value = await body();
        RdbQuery.depth = 0;
        store.commit();
        return value;
      } catch (error) {
        RdbQuery.depth = 0;
        store.rollBack();
        throw new Error(`事务执行失败：${error instanceof Error ? error.message : String(error)}`);
      }
    });
    RdbQuery.writeQueue = operation.then((): void => {}, (_error: Error): void => {});
    return operation;
  }

  /**
   * 事务内嵌套：直接并入外层事务，不再单开子事务。
   *
   * 为什么不用 SAVEPOINT：relationalStore 不支持 `savepoint` 语句，
   * 执行时抛 `Capability not support.`（设备实测，见 `错误.txt` E-041）。
   * 因此这里采用「扁平化」——内层的写操作直接落在外层事务里，
   * 由最外层统一提交或回滚。
   *
   * 语义代价：内层无法单独回滚。本地全部嵌套场景（`RdbMigration` 三批、
   * `ChapterSpeechRepository.saveAnalysis` 等）都是「内层失败即整体失败」，
   * 没有「内层失败、外层继续」的需求，所以这个代价为零。
   *
   * 错误不在这里包装，让它冒泡到最外层统一包成「事务执行失败：…」，
   * 避免同一句话被包两层。
   */
  private static async nested(_context: Context, body: () => Promise<void>): Promise<void> {
    RdbQuery.depth += 1;
    try {
      await body();
    } finally {
      RdbQuery.depth -= 1;
    }
  }

  /** 事务内嵌套并返回值（同样扁平化，见 `nested`）。 */
  private static async nestedWith<T>(_context: Context, body: () => Promise<T>): Promise<T> {
    RdbQuery.depth += 1;
    try {
      return await body();
    } finally {
      RdbQuery.depth -= 1;
    }
  }

  /**
   * 串行执行一次写操作（不开显式事务，用于单条 INSERT/UPDATE/DELETE）。
   *
   * 与 `inTransaction` 共用队列，保证单条写与事务写不交错。
   * 已在事务里时直接执行，不再排队（否则死锁）。
   */
  static inWrite<T>(context: Context, body: () => Promise<T>): Promise<T> {
    if (RdbQuery.depth > 0) {
      return body();
    }
    const operation = RdbQuery.writeQueue.then((): Promise<T> => body());
    RdbQuery.writeQueue = operation.then((): void => {}, (_error: Error): void => {});
    return operation;
  }

  /**
   * 同步取已打开的库实例。
   *
   * 上游 Room 有一批同步 DAO 方法（`fun getEnabledByTaskType(...)`、
   * `fun countByTaskTypeSync(...)`、`fun deleteSync(...)`、`fun upsertAllSync(...)`），
   * 它们由 UI 线程直接调用、返回值即结果。本地对应物需要同步的库句柄。
   *
   * relationalStore 只有异步开库接口，所以这里只能取**已经打开**的实例；
   * 未打开时抛错而不是返回 null——返回 null 会让同步读悄悄读到空结果，
   * 那种静默失败在预设初始化上表现为「明明有预设却当成没有，于是重写一遍」。
   */
  static storeSync(): relationalStore.RdbStore {
    const store = RdbQuery.opened;
    if (store === null) {
      throw new Error('数据库尚未打开，无法执行同步操作');
    }
    return store;
  }

  /** 同步查询，返回 ResultSet（调用方负责 close）。语义同 `query`。 */
  static querySync(sql: string, bindArgs?: RdbValue[]): relationalStore.ResultSet {
    const store = RdbQuery.storeSync();
    return bindArgs === undefined ? store.querySqlSync(sql) : store.querySqlSync(sql, bindArgs);
  }

  /** 同步写，语义同 `execute`。 */
  static executeSync(sql: string, bindArgs?: RdbValue[]): void {
    const store = RdbQuery.storeSync();
    if (bindArgs === undefined) {
      store.executeSync(sql);
    } else {
      store.executeSync(sql, bindArgs);
    }
  }

  /**
   * 同步事务。语义同 `inTransaction`，供上游同步批量写（`upsertAllSync`）使用。
   *
   * `beginTransaction` / `commit` / `rollBack` 本身都是同步接口，所以这里能真正做到
   * 「整批成功或整批回滚」，不需要降级成逐条无事务写。
   *
   * 与异步写队列的关系：同步事务不排队，也不递增 `depth`。上游 Room 的同步 DAO
   * 同样是阻塞调用、不参与协程调度，语义一致；调用方必须保证不在异步写并发期间使用。
   */
  static inTransactionSync(body: () => void): void {
    const store = RdbQuery.storeSync();
    store.beginTransaction();
    try {
      body();
      store.commit();
    } catch (error) {
      store.rollBack();
      throw new Error(`事务执行失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /** 已打开的库实例；未打开时为 null（供结构自检等只读场景判断）。 */
  static openedStore(): relationalStore.RdbStore | null {
    return RdbQuery.opened;
  }

  /**
   * 关闭并清空单例。仅供测试与「清空数据」路径使用；
   * 生产流程不调用，避免界面持着旧实例。
   */
  static async close(): Promise<void> {
    const store = RdbQuery.opened;
    RdbQuery.opened = null;
    RdbQuery.opening = null;
    if (store !== null) {
      await store.close();
    }
  }
}
