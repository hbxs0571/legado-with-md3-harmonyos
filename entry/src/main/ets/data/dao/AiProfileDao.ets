/**
 * 上游 `data/dao/AiProfileDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { AiModelProfile } from '../../model/AiAssistant';
import { AiProviderProfile } from '../../model/AiAssistant';
import { AiTaskPreset } from '../../model/AiAssistant';

export class AiProfileDao {
  /**
   * 上游 `@Query("select * from ai_provider_profiles order by createdAt")`
   * `fun observeProviders(): Flow<List<AiProviderProfile>>`
   */
  static async observeProviders(context: Context): Promise<AiProviderProfile[]> {
    const sql: string = 'select * from ai_provider_profiles order by createdAt';
    const resultSet = await RdbQuery.query(context, sql);
    const list: AiProviderProfile[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(AiProfileDao.readAiProviderProfile(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from ai_model_profiles order by sortNumber, createdAt")`
   * `fun observeModels(): Flow<List<AiModelProfile>>`
   */
  static async observeModels(context: Context): Promise<AiModelProfile[]> {
    const sql: string = 'select * from ai_model_profiles order by sortNumber, createdAt';
    const resultSet = await RdbQuery.query(context, sql);
    const list: AiModelProfile[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(AiProfileDao.readAiModelProfile(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from ai_task_presets order by taskType, sortNumber, createdAt")`
   * `fun observePresets(): Flow<List<AiTaskPreset>>`
   */
  static async observePresets(context: Context): Promise<AiTaskPreset[]> {
    const sql: string = 'select * from ai_task_presets order by taskType, sortNumber, createdAt';
    const resultSet = await RdbQuery.query(context, sql);
    const list: AiTaskPreset[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(AiProfileDao.readAiTaskPreset(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from ai_provider_profiles where id = :id")`
   * `suspend fun getProvider(id: String): AiProviderProfile?`
   */
  static async getProvider(context: Context, id: string): Promise<AiProviderProfile | undefined> {
    const sql: string = 'select * from ai_provider_profiles where id = ?';
    const args: RdbValue[] = [id];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return AiProfileDao.readAiProviderProfile(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select * from ai_model_profiles where id = :id")`
   * `suspend fun getModel(id: String): AiModelProfile?`
   */
  static async getModel(context: Context, id: string): Promise<AiModelProfile | undefined> {
    const sql: string = 'select * from ai_model_profiles where id = ?';
    const args: RdbValue[] = [id];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return AiProfileDao.readAiModelProfile(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select * from ai_model_profiles where providerId = :providerId order by sortNumber, createdAt")`
   * `suspend fun getModelsByProvider(providerId: String): List<AiModelProfile>`
   */
  static async getModelsByProvider(context: Context, providerId: string): Promise<AiModelProfile[]> {
    const sql: string = 'select * from ai_model_profiles where providerId = ? order by sortNumber, createdAt';
    const args: RdbValue[] = [providerId];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: AiModelProfile[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(AiProfileDao.readAiModelProfile(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from ai_task_presets where id = :id")`
   * `suspend fun getPreset(id: String): AiTaskPreset?`
   */
  static async getPreset(context: Context, id: string): Promise<AiTaskPreset | undefined> {
    const sql: string = 'select * from ai_task_presets where id = ?';
    const args: RdbValue[] = [id];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return AiProfileDao.readAiTaskPreset(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select * from ai_task_presets where taskType = :taskType and enabled = 1 order by isDefault desc, sortNumber, createdAt limit 1")`
   * `suspend fun getDefaultPreset(taskType: String): AiTaskPreset?`
   */
  static async getDefaultPreset(context: Context, taskType: string): Promise<AiTaskPreset | undefined> {
    const sql: string = 'select * from ai_task_presets where taskType = ? and enabled = 1 order by isDefault desc, sortNumber, createdAt limit 1';
    const args: RdbValue[] = [taskType];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return AiProfileDao.readAiTaskPreset(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select count(*) from ai_provider_profiles")`
   * `suspend fun countProviders(): Int`
   */
  static async countProviders(context: Context): Promise<number> {
    const sql: string = 'select count(*) from ai_provider_profiles';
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
   * 上游 `@Query("DELETE FROM ai_provider_profiles WHERE id = :providerId")`
   * `suspend fun deleteProvider(providerId: String)`
   */
  static async deleteProvider(context: Context, providerId: string): Promise<void> {
    const sql: string = 'DELETE FROM ai_provider_profiles WHERE id = ?';
    const args: RdbValue[] = [providerId];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("DELETE FROM ai_model_profiles WHERE id = :modelId")`
   * `suspend fun deleteModel(modelId: String)`
   */
  static async deleteModel(context: Context, modelId: string): Promise<void> {
    const sql: string = 'DELETE FROM ai_model_profiles WHERE id = ?';
    const args: RdbValue[] = [modelId];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("DELETE FROM ai_model_profiles WHERE providerId = :providerId")`
   * `suspend fun deleteModelsByProvider(providerId: String)`
   */
  static async deleteModelsByProvider(context: Context, providerId: string): Promise<void> {
    const sql: string = 'DELETE FROM ai_model_profiles WHERE providerId = ?';
    const args: RdbValue[] = [providerId];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insertProvider(provider: AiProviderProfile)`
   */
  static async insertProvider(context: Context, provider: AiProviderProfile): Promise<void> {
    const sql: string = 'insert or replace into `ai_provider_profiles` (`id`, `name`, `protocol`, `baseUrl`, `modelsUrl`, `apiKey`, `authType`, `secretRef`, `headersJson`, `chatPath`, `responsesPath`, `messagesPath`, `modelsPath`, `customHeadersJson`, `enabled`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      provider.id,
      provider.name,
      provider.protocol,
      provider.baseUrl,
      provider.modelsUrl ?? null,
      provider.apiKey,
      provider.authType,
      provider.secretRef ?? null,
      provider.headersJson ?? null,
      provider.chatPath ?? null,
      provider.responsesPath ?? null,
      provider.messagesPath ?? null,
      provider.modelsPath ?? null,
      provider.customHeadersJson ?? null,
      provider.enabled,
      provider.createdAt,
      provider.updatedAt,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insertModel(model: AiModelProfile)`
   */
  static async insertModel(context: Context, model: AiModelProfile): Promise<void> {
    const sql: string = 'insert or replace into `ai_model_profiles` (`id`, `providerId`, `displayName`, `modelId`, `contextWindow`, `maxOutputTokens`, `capabilities`, `defaultParamsJson`, `enabled`, `sortNumber`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      model.id,
      model.providerId,
      model.displayName,
      model.modelId,
      model.contextWindow,
      model.maxOutputTokens,
      model.capabilities,
      model.defaultParamsJson ?? null,
      model.enabled,
      model.sortNumber,
      model.createdAt,
      model.updatedAt,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insertPreset(preset: AiTaskPreset)`
   */
  static async insertPreset(context: Context, preset: AiTaskPreset): Promise<void> {
    const sql: string = 'insert or replace into `ai_task_presets` (`id`, `taskType`, `name`, `modelProfileId`, `promptTemplate`, `paramsJson`, `chunkPolicyJson`, `enabled`, `isDefault`, `sortNumber`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      preset.id,
      preset.taskType,
      preset.name,
      preset.modelProfileId,
      preset.promptTemplate,
      preset.paramsJson ?? null,
      preset.chunkPolicyJson ?? null,
      preset.enabled,
      preset.isDefault,
      preset.sortNumber,
      preset.createdAt,
      preset.updatedAt,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Update(onConflict = OnConflictStrategy.REPLACE) fun updateProvider(provider: AiProviderProfile)`
   */
  static async updateProvider(context: Context, provider: AiProviderProfile): Promise<void> {
    const sql: string = 'update or replace `ai_provider_profiles` set `name` = ?, `protocol` = ?, `baseUrl` = ?, `modelsUrl` = ?, `apiKey` = ?, `authType` = ?, `secretRef` = ?, `headersJson` = ?, `chatPath` = ?, `responsesPath` = ?, `messagesPath` = ?, `modelsPath` = ?, `customHeadersJson` = ?, `enabled` = ?, `createdAt` = ?, `updatedAt` = ? where `id` = ?';
    const args: RdbValue[] = [
      provider.name,
      provider.protocol,
      provider.baseUrl,
      provider.modelsUrl ?? null,
      provider.apiKey,
      provider.authType,
      provider.secretRef ?? null,
      provider.headersJson ?? null,
      provider.chatPath ?? null,
      provider.responsesPath ?? null,
      provider.messagesPath ?? null,
      provider.modelsPath ?? null,
      provider.customHeadersJson ?? null,
      provider.enabled,
      provider.createdAt,
      provider.updatedAt,
      provider.id,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Update(onConflict = OnConflictStrategy.REPLACE) fun updateModel(model: AiModelProfile)`
   */
  static async updateModel(context: Context, model: AiModelProfile): Promise<void> {
    const sql: string = 'update or replace `ai_model_profiles` set `providerId` = ?, `displayName` = ?, `modelId` = ?, `contextWindow` = ?, `maxOutputTokens` = ?, `capabilities` = ?, `defaultParamsJson` = ?, `enabled` = ?, `sortNumber` = ?, `createdAt` = ?, `updatedAt` = ? where `id` = ?';
    const args: RdbValue[] = [
      model.providerId,
      model.displayName,
      model.modelId,
      model.contextWindow,
      model.maxOutputTokens,
      model.capabilities,
      model.defaultParamsJson ?? null,
      model.enabled,
      model.sortNumber,
      model.createdAt,
      model.updatedAt,
      model.id,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Update(onConflict = OnConflictStrategy.REPLACE) fun updatePreset(preset: AiTaskPreset)`
   */
  static async updatePreset(context: Context, preset: AiTaskPreset): Promise<void> {
    const sql: string = 'update or replace `ai_task_presets` set `taskType` = ?, `name` = ?, `modelProfileId` = ?, `promptTemplate` = ?, `paramsJson` = ?, `chunkPolicyJson` = ?, `enabled` = ?, `isDefault` = ?, `sortNumber` = ?, `createdAt` = ?, `updatedAt` = ? where `id` = ?';
    const args: RdbValue[] = [
      preset.taskType,
      preset.name,
      preset.modelProfileId,
      preset.promptTemplate,
      preset.paramsJson ?? null,
      preset.chunkPolicyJson ?? null,
      preset.enabled,
      preset.isDefault,
      preset.sortNumber,
      preset.createdAt,
      preset.updatedAt,
      preset.id,
    ];
    await RdbQuery.execute(context, sql, args);
  }


  /**
   * 上游 `AiProfileDao.kt:72-80` `suspend fun upsertProfile(provider, model, preset)`：
   * 三张表各写一行，包一个事务保证要么全成要么全不成。
   */
  static async upsertProfile(context: Context, provider: AiProviderProfile,
    model: AiModelProfile, preset: AiTaskPreset): Promise<void> {
    await RdbQuery.inTransaction(context, async () => {
      await AiProfileDao.insertProvider(context, provider);
      await AiProfileDao.insertModel(context, model);
      await AiProfileDao.insertPreset(context, preset);
    });
  }

  private static readAiModelProfile(resultSet: relationalStore.ResultSet): AiModelProfile {
    return {
      id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id')),
      providerId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'providerId')),
      displayName: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'displayName')),
      modelId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'modelId')),
      contextWindow: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'contextWindow')),
      maxOutputTokens: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'maxOutputTokens')),
      capabilities: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'capabilities')),
      defaultParamsJson: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'defaultParamsJson')),
      enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled')),
      sortNumber: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'sortNumber')),
      createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt')),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt')),
    };
  }
  private static readAiProviderProfile(resultSet: relationalStore.ResultSet): AiProviderProfile {
    return {
      id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id')),
      name: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name')),
      protocol: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'protocol')),
      baseUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'baseUrl')),
      modelsUrl: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'modelsUrl')),
      apiKey: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'apiKey')),
      authType: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'authType')),
      secretRef: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'secretRef')),
      headersJson: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'headersJson')),
      chatPath: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'chatPath')),
      responsesPath: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'responsesPath')),
      messagesPath: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'messagesPath')),
      modelsPath: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'modelsPath')),
      customHeadersJson: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'customHeadersJson')),
      enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled')),
      createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt')),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt')),
    };
  }
  private static readAiTaskPreset(resultSet: relationalStore.ResultSet): AiTaskPreset {
    return {
      id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id')),
      taskType: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'taskType')),
      name: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name')),
      modelProfileId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'modelProfileId')),
      promptTemplate: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'promptTemplate')),
      paramsJson: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'paramsJson')),
      chunkPolicyJson: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'chunkPolicyJson')),
      enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled')),
      isDefault: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'isDefault')),
      sortNumber: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'sortNumber')),
      createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt')),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt')),
    };
  }
}
