/**
 * 上游 `data/dao/CloudTtsEngineDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { CloudTtsEngine } from '../../model/CloudTtsModels';
import { cloudTtsProviderFromStorage } from '../../model/CloudTtsModels';

export class CloudTtsEngineDao {
  /**
   * 上游 `@Query("select * from cloud_tts_engines order by enabled desc, name collate nocase")`
   * `fun observeAll(): Flow<List<CloudTtsEngineEntity>>`
   */
  static async observeAll(context: Context): Promise<CloudTtsEngine[]> {
    const sql: string = 'select * from cloud_tts_engines order by enabled desc, name collate nocase';
    const resultSet = await RdbQuery.query(context, sql);
    const list: CloudTtsEngine[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(CloudTtsEngineDao.readCloudTtsEngine(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from cloud_tts_engines order by enabled desc, name collate nocase")`
   * `suspend fun getAll(): List<CloudTtsEngineEntity>`
   */
  static async getAll(context: Context): Promise<CloudTtsEngine[]> {
    const sql: string = 'select * from cloud_tts_engines order by enabled desc, name collate nocase';
    const resultSet = await RdbQuery.query(context, sql);
    const list: CloudTtsEngine[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(CloudTtsEngineDao.readCloudTtsEngine(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from cloud_tts_engines where id = :id limit 1")`
   * `suspend fun get(id: String): CloudTtsEngineEntity?`
   */
  static async get(context: Context, id: string): Promise<CloudTtsEngine | undefined> {
    const sql: string = 'select * from cloud_tts_engines where id = ? limit 1';
    const args: RdbValue[] = [id];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return CloudTtsEngineDao.readCloudTtsEngine(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun upsert(engine: CloudTtsEngineEntity)`
   */
  static async upsert(context: Context, engine: CloudTtsEngine): Promise<void> {
    const sql: string = 'insert or replace into `cloud_tts_engines` (`id`, `name`, `provider`, `baseUrl`, `apiKey`, `secretKey`, `region`, `appId`, `model`, `optionsJson`, `enabled`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      engine.id,
      engine.name,
      engine.provider,
      engine.baseUrl,
      engine.apiKey,
      engine.secretKey,
      engine.region,
      engine.appId,
      engine.model,
      engine.optionsJson,
      engine.enabled,
      engine.createdAt,
      engine.updatedAt,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Delete fun delete(engine: CloudTtsEngineEntity)`
   */
  static async delete(context: Context, engine: CloudTtsEngine): Promise<void> {
    const sql: string = 'delete from `cloud_tts_engines` where `id` = ?';
    const args: RdbValue[] = [engine.id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 本地扩展（上游 `CloudTtsEngineDao` 没有）：清空整表。
   *
   * 上游的「整表替换」是在 ViewModel 里调 `deleteAll` 之类的派生方法，
   * 本地仓储的 save / restore / import 路径统一走「先清空再逐条写」，
   * 需要一条明确的清空语句（而不是在仓储里裸写 SQL）。
   */
  static async deleteAll(context: Context): Promise<void> {
    const sql: string = 'delete from `cloud_tts_engines`';
    await RdbQuery.execute(context, sql);
  }

  /**
   * 本地扩展（上游 `CloudTtsEngineDao` 没有）：按主键删除。
   *
   * 上游 `@Delete suspend fun delete(engine: CloudTtsEngineEntity)` 收实体，
   * 本地界面只有 id（列表项回调传的就是 id），走实体要多读一次表。
   */
  static async deleteById(context: Context, id: string): Promise<void> {
    const sql: string = 'delete from `cloud_tts_engines` where `id` = ?';
    const args: RdbValue[] = [id];
    await RdbQuery.execute(context, sql, args);
  }

  private static readCloudTtsEngine(resultSet: relationalStore.ResultSet): CloudTtsEngine {
    return {
      id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id')),
      name: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name')),
      provider: cloudTtsProviderFromStorage(RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'provider'))),
      baseUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'baseUrl')),
      apiKey: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'apiKey')),
      secretKey: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'secretKey')),
      region: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'region')),
      appId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'appId')),
      model: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'model')),
      optionsJson: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'optionsJson')),
      enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled')),
      createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt')),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt')),
    };
  }
}
