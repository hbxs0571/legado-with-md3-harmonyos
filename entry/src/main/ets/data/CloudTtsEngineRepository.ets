import { relationalStore } from '@kit.ArkData';
import { RdbStore } from './RdbStore';
import { RdbSchema } from './RdbSchema';
import { RdbCodec } from './RdbCodec';
import {
  decryptCloudTtsCredential,
  encryptCloudTtsCredential,
  isEncryptedCloudTtsCredential
} from './CloudTtsCredentialCipher';
import { CloudTtsEngine, CloudTtsProviderType, cloudTtsProviderFromStorage } from '../model/CloudTtsModels';

/**
 * 云 TTS 引擎仓储，对应上游 `data/repository/CloudTtsEngineRepository.kt`
 * 与 `data/dao/CloudTtsEngineDao.kt`。
 *
 * 表结构在 `RdbSchema.ets` 的 v14 批（`createCloudTtsEngines`），13 列逐列对齐上游
 * `CloudTtsEngineEntity.kt`。
 *
 * 三条与上游同口径的行为：
 * 1. 排序是 `order by enabled desc, name collate nocase`——启用的排前面，同名按大小写不敏感。
 * 2. 落库前 apiKey/secretKey 经 `CloudTtsCredentialCipher` 加密，读出来再解密；
 *    解不开时（换设备、密钥被清）返回空串而不是抛错，上层当成「凭证未填」。
 * 3. 读到历史明文（不带 `enc:v1:` 前缀）时顺手加密回写一次，对齐上游
 *    `encryptLegacyCredentials` 的一次性迁移语义。
 */
export class CloudTtsEngineRepository {
  /** 上游 `getAll`：全表，启用优先、名称大小写不敏感升序。 */
  static async getAll(context: Context): Promise<CloudTtsEngine[]> {
    const sql = 'SELECT * FROM cloud_tts_engines ORDER BY enabled DESC, name COLLATE NOCASE';
    const args: relationalStore.ValueType[] = [];
    const rows = await CloudTtsEngineRepository.query(context, sql, args);
    const engines: CloudTtsEngine[] = [];
    // 逐行解密：解密是异步的，不能放在 query 的行映射里，故在拿到密文行后再走一遍。
    for (let index = 0; index < rows.length; index++) {
      const row = rows[index];
      const decrypted = await CloudTtsEngineRepository.toDomain(row);
      if (!isEncryptedCloudTtsCredential(row.apiKey) && row.apiKey.length > 0) {
        await CloudTtsEngineRepository.upsert(context, decrypted);
      } else if (!isEncryptedCloudTtsCredential(row.secretKey) && row.secretKey.length > 0) {
        await CloudTtsEngineRepository.upsert(context, decrypted);
      }
      engines.push(decrypted);
    }
    return engines;
  }

  /** 上游 `get(id)`：按主键取一行，取不到返回 undefined。 */
  static async get(context: Context, id: string): Promise<CloudTtsEngine | undefined> {
    const sql = 'SELECT * FROM cloud_tts_engines WHERE id = ? LIMIT 1';
    const args: relationalStore.ValueType[] = [id];
    const rows = await CloudTtsEngineRepository.query(context, sql, args);
    if (rows.length === 0) {
      return undefined;
    }
    const row = rows[0];
    const engine = await CloudTtsEngineRepository.toDomain(row);
    if (!isEncryptedCloudTtsCredential(row.apiKey) && row.apiKey.length > 0) {
      await CloudTtsEngineRepository.upsert(context, engine);
    } else if (!isEncryptedCloudTtsCredential(row.secretKey) && row.secretKey.length > 0) {
      await CloudTtsEngineRepository.upsert(context, engine);
    }
    return engine;
  }

  /** 上游 `@Insert(onConflict = REPLACE) upsert`：主键冲突整行覆盖，凭证加密后落盘。 */
  static async upsert(context: Context, engine: CloudTtsEngine): Promise<void> {
    const apiKey = await encryptCloudTtsCredential(engine.apiKey);
    const secretKey = await encryptCloudTtsCredential(engine.secretKey);
    const sql = 'INSERT OR REPLACE INTO cloud_tts_engines ' +
      '(id, name, provider, baseUrl, apiKey, secretKey, region, appId, model, optionsJson, ' +
      'enabled, createdAt, updatedAt) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    const args: relationalStore.ValueType[] = [
      engine.id, engine.name, engine.provider, engine.baseUrl, apiKey, secretKey,
      engine.region, engine.appId, engine.model, engine.optionsJson,
      engine.enabled ? 1 : 0, engine.createdAt, engine.updatedAt
    ];
    const store = await CloudTtsEngineRepository.store(context);
    await store.executeSql(sql, args);
  }

  /** 上游 `@Delete delete`：按主键删一行。 */
  static async delete(context: Context, id: string): Promise<void> {
    const sql = 'DELETE FROM cloud_tts_engines WHERE id = ?';
    const args: relationalStore.ValueType[] = [id];
    const store = await CloudTtsEngineRepository.store(context);
    await store.executeSql(sql, args);
  }

  /**
   * 把密文行转成领域对象（apiKey/secretKey 已解密）。
   * provider 走 `cloudTtsProviderFromStorage`，认不出的存储值退 Mimo——与上游
   * `CloudTtsProviderType.fromStorage` 的兜底一致。
   */
  private static async toDomain(row: CloudTtsEngineRow): Promise<CloudTtsEngine> {
    const provider: CloudTtsProviderType = cloudTtsProviderFromStorage(row.provider);
    return {
      id: row.id,
      name: row.name,
      provider: provider,
      baseUrl: row.baseUrl,
      apiKey: await decryptCloudTtsCredential(row.apiKey),
      secretKey: await decryptCloudTtsCredential(row.secretKey),
      region: row.region,
      appId: row.appId,
      model: row.model,
      optionsJson: row.optionsJson,
      enabled: row.enabled,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt
    };
  }

  private static async store(context: Context): Promise<relationalStore.RdbStore> {
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    return store;
  }

  private static async query(context: Context, sql: string,
    args: relationalStore.ValueType[]): Promise<CloudTtsEngineRow[]> {
    const result: CloudTtsEngineRow[] = [];
    const store = await CloudTtsEngineRepository.store(context);
    const resultSet = await store.querySql(sql, args);
    try {
      while (resultSet.goToNextRow()) {
        result.push({
          id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id'), ''),
          name: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name'), ''),
          provider: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'provider'), ''),
          baseUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'baseUrl'), ''),
          apiKey: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'apiKey'), ''),
          secretKey: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'secretKey'), ''),
          region: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'region'), ''),
          appId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'appId'), ''),
          model: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'model'), ''),
          optionsJson: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'optionsJson'), '{}'),
          enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled'), true),
          createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt'), 0),
          updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt'), 0)
        });
      }
    } finally {
      resultSet.close();
    }
    return result;
  }
}

/** 表行：provider 与凭证都保持磁盘原样（字符串），解密在 `toDomain` 里做。 */
interface CloudTtsEngineRow {
  id: string;
  name: string;
  provider: string;
  baseUrl: string;
  apiKey: string;
  secretKey: string;
  region: string;
  appId: string;
  model: string;
  optionsJson: string;
  enabled: boolean;
  createdAt: number;
  updatedAt: number;
}
