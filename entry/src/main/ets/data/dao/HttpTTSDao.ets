/**
 * 上游 `data/dao/HttpTTSDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { HttpTts } from '../../model/HttpTts';

export class HttpTTSDao {
  /**
   * 上游 `@Query("select * from httpTTS order by name")`
   * `fun getAllSources(): List<HttpTTS>`
   */
  static async getAllSources(context: Context): Promise<HttpTts[]> {
    const sql: string = 'select * from httpTTS order by name';
    const resultSet = await RdbQuery.query(context, sql);
    const list: HttpTts[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(HttpTTSDao.readHttpTts(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from httpTTS order by name")`
   * `fun flowAll(): Flow<List<HttpTTS>>`
   */
  static async flowAll(context: Context): Promise<HttpTts[]> {
    const sql: string = 'select * from httpTTS order by name';
    const resultSet = await RdbQuery.query(context, sql);
    const list: HttpTts[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(HttpTTSDao.readHttpTts(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select id from httpTTS")`
   * `fun getIds(): List<Long>`
   */
  static async getIds(context: Context): Promise<number[]> {
    const sql: string = 'select id from httpTTS';
    const resultSet = await RdbQuery.query(context, sql);
    try {
      const list: number[] = [];
      while (resultSet.goToNextRow()) {
        list.push(RdbCodec.integer(resultSet, 0));
      }
      return list;
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select count(*) from httpTTS")`
   * `val count: Int`
   */
  static async count(context: Context): Promise<number> {
    const sql: string = 'select count(*) from httpTTS';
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
   * 上游 `@Query("select * from httpTTS where id = :id")`
   * `fun get(id: Long): HttpTTS?`
   */
  static async get(context: Context, id: number): Promise<HttpTts | undefined> {
    const sql: string = 'select * from httpTTS where id = ?';
    const args: RdbValue[] = [id];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return HttpTTSDao.readHttpTts(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select name from httpTTS where id = :id")`
   * `fun getName(id: Long): String?`
   */
  static async getName(context: Context, id: number): Promise<string | undefined> {
    const sql: string = 'select name from httpTTS where id = ?';
    const args: RdbValue[] = [id];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return RdbCodec.optionalText(resultSet, 0);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("delete from httpTTS where id < 0")`
   * `fun deleteDefault()`
   */
  static async deleteDefault(context: Context): Promise<void> {
    const sql: string = 'delete from httpTTS where id < 0';
    await RdbQuery.execute(context, sql);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insert(vararg httpTTS: HttpTTS)`
   */
  static async insert(context: Context, httpTTS: HttpTts[]): Promise<void> {
    const sql: string = 'insert or replace into `httpTTS` (`id`, `name`, `url`, `contentType`, `concurrentRate`, `loginUrl`, `loginUi`, `header`, `jsLib`, `enabledCookieJar`, `loginCheckJs`, `speed`, `synthesisThreadCount`, `lastUpdateTime`, `textParam`, `speedParam`, `toneParam`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of httpTTS) {
        const args: RdbValue[] = [
          item.id,
          item.name,
          item.url,
          item.contentType ?? null,
          item.concurrentRate ?? null,
          item.loginUrl ?? null,
          item.loginUi ?? null,
          item.header ?? null,
          item.jsLib ?? null,
          item.enabledCookieJar ?? null,
          item.loginCheckJs ?? null,
          item.speed ?? null,
          item.synthesisThreadCount,
          item.lastUpdateTime,
          item.textParam ?? null,
          item.speedParam ?? null,
          item.toneParam ?? null,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Delete fun delete(vararg httpTTS: HttpTTS)`
   */
  static async delete(context: Context, httpTTS: HttpTts[]): Promise<void> {
    const sql: string = 'delete from `httpTTS` where `id` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of httpTTS) {
        const args: RdbValue[] = [item.id];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Update fun update(vararg httpTTS: HttpTTS)`
   */
  static async update(context: Context, httpTTS: HttpTts[]): Promise<void> {
    const sql: string = 'update `httpTTS` set `name` = ?, `url` = ?, `contentType` = ?, `concurrentRate` = ?, `loginUrl` = ?, `loginUi` = ?, `header` = ?, `jsLib` = ?, `enabledCookieJar` = ?, `loginCheckJs` = ?, `speed` = ?, `synthesisThreadCount` = ?, `lastUpdateTime` = ?, `textParam` = ?, `speedParam` = ?, `toneParam` = ? where `id` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of httpTTS) {
        const args: RdbValue[] = [
          item.name,
          item.url,
          item.contentType ?? null,
          item.concurrentRate ?? null,
          item.loginUrl ?? null,
          item.loginUi ?? null,
          item.header ?? null,
          item.jsLib ?? null,
          item.enabledCookieJar ?? null,
          item.loginCheckJs ?? null,
          item.speed ?? null,
          item.synthesisThreadCount,
          item.lastUpdateTime,
          item.textParam ?? null,
          item.speedParam ?? null,
          item.toneParam ?? null,
          item.id,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 本地扩展（上游 `HttpTTSDao` 没有）：清空整表。
   *
   * 上游的「整表替换」是在 ViewModel 里调 `deleteAll` 之类的派生方法，
   * 本地仓储的 save / restore / import 路径统一走「先清空再逐条写」，
   * 需要一条明确的清空语句（而不是在仓储里裸写 SQL）。
   */
  static async deleteAll(context: Context): Promise<void> {
    const sql: string = 'delete from `httpTTS`';
    await RdbQuery.execute(context, sql);
  }

  private static readHttpTts(resultSet: relationalStore.ResultSet): HttpTts {
    return {
      id: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'id')),
      name: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name')),
      url: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'url')),
      contentType: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'contentType')),
      concurrentRate: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'concurrentRate')),
      loginUrl: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'loginUrl')),
      loginUi: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'loginUi')),
      header: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'header')),
      jsLib: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'jsLib')),
      enabledCookieJar: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'enabledCookieJar')) === undefined ? undefined : RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'enabledCookieJar')) !== 0,
      loginCheckJs: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'loginCheckJs')),
      speed: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'speed')),
      synthesisThreadCount: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'synthesisThreadCount')),
      lastUpdateTime: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'lastUpdateTime')),
      textParam: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'textParam')),
      speedParam: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'speedParam')),
      toneParam: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'toneParam')),
    };
  }
}
