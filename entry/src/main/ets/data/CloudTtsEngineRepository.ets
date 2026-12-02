import { CloudTtsEngineDao } from './dao/CloudTtsEngineDao';
import {
  decryptCloudTtsCredential,
  encryptCloudTtsCredential,
  isEncryptedCloudTtsCredential
} from './CloudTtsCredentialCipher';
import { CloudTtsEngine } from '../model/CloudTtsModels';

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
 *
 * SQL 全部在 `CloudTtsEngineDao` 里；本仓储只负责凭证的加解密与历史明文回写。
 */
export class CloudTtsEngineRepository {
  /** 上游 `getAll`：全表，启用优先、名称大小写不敏感升序。 */
  static async getAll(context: Context): Promise<CloudTtsEngine[]> {
    const rows = await CloudTtsEngineDao.observeAll(context);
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
    const row = await CloudTtsEngineDao.get(context, id);
    if (row === undefined) {
      return undefined;
    }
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
    const stored: CloudTtsEngine = {
      id: engine.id,
      name: engine.name,
      provider: engine.provider,
      baseUrl: engine.baseUrl,
      apiKey: apiKey,
      secretKey: secretKey,
      region: engine.region,
      appId: engine.appId,
      model: engine.model,
      optionsJson: engine.optionsJson,
      enabled: engine.enabled,
      createdAt: engine.createdAt,
      updatedAt: engine.updatedAt
    };
    await CloudTtsEngineDao.upsert(context, stored);
  }

  /** 上游 `@Delete delete`：按主键删一行。 */
  static async delete(context: Context, id: string): Promise<void> {
    await CloudTtsEngineDao.deleteById(context, id);
  }

  /**
   * 把密文行转成领域对象（apiKey/secretKey 已解密）。
   * provider 已由 DAO 的读取器走 `cloudTtsProviderFromStorage` 转好，认不出的存储值退 Mimo——
   * 与上游 `CloudTtsProviderType.fromStorage` 的兜底一致。
   */
  private static async toDomain(row: CloudTtsEngine): Promise<CloudTtsEngine> {
    return {
      id: row.id,
      name: row.name,
      provider: row.provider,
      baseUrl: row.baseUrl,
      apiKey: await decryptCloudTtsCredential(row.apiKey),
      secretKey: await decryptCloudTtsCredential(row.secretKey),
      region: row.region,
      appId: row.appId,
      model: row.model,
      optionsJson: row.optionsJson.length === 0 ? '{}' : row.optionsJson,
      enabled: row.enabled,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt
    };
  }
}
