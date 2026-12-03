/**
 * `AiProfileGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/AiProfileRepository.kt`。
 *
 * 本地把「落库形状」放在 `data/AiRepository.ets`（对应上游 `AiProfileDao`），
 * 把「落库形状 → 请求形状」的组装放在 `ai/AiProfileRepository.ets`。
 * 本网关按上游的方法面把两者拼起来，不重抄映射。
 */

import { Context } from '@kit.AbilityKit';
import { AiProfileGateway } from '../../domain/gateway/AiProfileGateway';
import {
  AiAvailableModel, AiModelDraft, AiProfileDraft, AiProviderDraft, AiTaskRuntimeOptions, AI_REASONING_AUTO
} from '../../model/AiGeneration';
import { AiModelProfile, AiProviderProfile, AiTaskPreset } from '../../model/AiAssistant';
import {
  AiAvailableModelInput, AiProfileRepository, AiTaskPresetConfig, AI_DEFAULT_TRANSLATE_PRESET_ID
} from '../../ai/AiProfileRepository';
import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';

/** 上游 `AiTaskType.TRANSLATE_CHAPTER`，`setDefaultModel` 取回配置时用它。 */
const TASK_TYPE_TRANSLATE: string = 'translate_chapter';

/** 本地 `AiTaskRuntimeOptions` 的默认值（上游 `AiModels.kt:355-358`）。 */
function defaultRuntimeOptions(draft: AiProfileDraft): AiTaskRuntimeOptions {
  return {
    targetLanguage: draft.translationTargetLanguage,
    maxInputChars: draft.maxInputChars,
    concurrentRequests: draft.concurrentRequests,
    retryCount: draft.retryCount
  };
}

/**
 * 上游 `saveDefaultChatProfile` 在写三个 canonical 预设时，
 * 会把 `AiProfileDraft` 里的四个运行时参数写进翻译预设的 `chunkPolicyJson`。
 * 本地 `AiTaskPresetConfig` 不含 `runtimeOptions`，`chunkPolicyJson` 也还没有消费方，
 * 因此这里只把四个参数落成 JSON 存档，读侧行为与上游一致（上游也是原样存 JSON）。
 */
function runtimeOptionsJson(options: AiTaskRuntimeOptions): string {
  return JSON.stringify(options);
}

export class AiProfileGatewayImpl implements AiProfileGateway {
  private readonly profiles: AiProfileRepository = appContainer().aiProfile;

  /** 上游 `getProvider(id)`。 */
  async getProvider(id: string): Promise<AiProviderProfile | undefined> {
    return await appContainer().ai.getProvider(appContext(), id);
  }

  /** 上游 `getModel(id)`。 */
  async getModel(id: string): Promise<AiModelProfile | undefined> {
    return await appContainer().ai.getModel(appContext(), id);
  }

  /** 上游 `observeProviders()`：上游是 `Flow`，本地一次性取全量。 */
  async observeProviders(): Promise<AiProviderProfile[]> {
    return await appContainer().ai.loadProviders(appContext());
  }

  /** 上游 `observeModels()`。 */
  async observeModels(): Promise<AiModelProfile[]> {
    return await appContainer().ai.loadModels(appContext());
  }

  /** 上游 `observePresets()`。 */
  async observePresets(): Promise<AiTaskPreset[]> {
    return await appContainer().ai.loadTaskPresets(appContext());
  }

  /** 上游 `getTaskPreset(taskType)`。 */
  async getTaskPreset(taskType: string): Promise<AiTaskPresetConfig | undefined> {
    return await this.profiles.getTaskPreset(appContext(), taskType);
  }

  /** 上游 `getProviderApiKey(providerId)`。 */
  async getProviderApiKey(providerId: string): Promise<string> {
    return await this.profiles.getProviderApiKey(appContext(), providerId);
  }

  /** 上游 `saveProvider(draft)`：空 apiKey 表示沿用库里已有值。 */
  async saveProvider(draft: AiProviderDraft): Promise<AiProviderProfile> {
    return await this.profiles.saveProvider(appContext(), draft.providerName, draft.protocol,
      draft.baseUrl, draft.apiKey, draft.modelsUrl, draft.customHeaders, draft.providerId);
  }

  /** 上游 `saveModel(draft)`：主键按「服务商 + 模型 id」稳定生成。 */
  async saveModel(draft: AiModelDraft): Promise<AiModelProfile> {
    return await this.profiles.saveModel(appContext(), draft.providerId, draft.modelId,
      draft.modelName, draft.contextWindow, draft.maxOutputTokens, draft.temperature,
      draft.reasoningLevel, draft.modelProfileId);
  }

  /** 上游 `importProviderModels(providerId, models)`：已存在的保留原有配置。 */
  async importProviderModels(providerId: string, models: AiAvailableModel[]): Promise<AiModelProfile[]> {
    const inputs: AiAvailableModelInput[] = [];
    for (let index = 0; index < models.length; index++) {
      const model = models[index];
      if (model === undefined) {
        continue;
      }
      inputs.push({
        id: model.id,
        name: model.name,
        contextWindow: model.contextWindow,
        maxOutputTokens: model.maxOutputTokens
      });
    }
    return await this.profiles.importProviderModels(appContext(), providerId, inputs);
  }

  /**
   * 上游 `setDefaultModel(modelProfileId)`：写三个 canonical 预设 + 其余预设跟随，
   * 返回翻译预设的配置。本地 `setDefaultModel` 只负责写，返回值要再取一次。
   */
  async setDefaultModel(modelProfileId: string): Promise<AiTaskPresetConfig> {
    const context: Context = appContext();
    await this.profiles.setDefaultModel(context, modelProfileId);
    const preset = await this.profiles.getTaskPreset(context, TASK_TYPE_TRANSLATE);
    if (preset === undefined) {
      throw new Error('保存默认模型失败：翻译预设未生成');
    }
    return preset;
  }

  /**
   * 上游 `saveDefaultChatProfile(draft)`：一次写服务商 + 模型 + 三个 canonical 预设。
   *
   * 上游在同一次 `withContext(IO)` 里做完四步并返回翻译预设的配置；
   * 本地三个写方法各自落库，因此按上游顺序串起来，最后取翻译预设。
   * 上游把 `AiProfileDraft` 的四个运行时参数写进翻译预设的 `chunkPolicyJson`，
   * 本地 `saveDefaultPresets` 不覆盖该列（保留既有值），这里显式补写一次。
   */
  async saveDefaultChatProfile(draft: AiProfileDraft): Promise<AiTaskPresetConfig> {
    if (draft.baseUrl.trim().length === 0) {
      throw new Error('Base URL is required');
    }
    if (draft.modelId.trim().length === 0) {
      throw new Error('Model is required');
    }
    const context: Context = appContext();
    const providerDraft: AiProviderDraft = {
      providerId: draft.providerId,
      providerName: draft.providerName.length > 0 ? draft.providerName : 'Default AI Provider',
      protocol: draft.protocol,
      baseUrl: draft.baseUrl,
      apiKey: draft.apiKey,
      customHeaders: {}
    };
    const provider = await this.profiles.saveProvider(context, providerDraft.providerName,
      providerDraft.protocol, providerDraft.baseUrl, providerDraft.apiKey, undefined,
      providerDraft.customHeaders, providerDraft.providerId);
    const model = await this.profiles.saveModel(context, provider.id, draft.modelId,
      draft.modelName, draft.contextWindow, draft.maxOutputTokens, draft.temperature,
      AI_REASONING_AUTO, draft.modelProfileId);
    // 上游 `AiGenerationParams(temperature = draft.temperature)`，其余字段取默认值（reasoningLevel = AUTO）。
    await this.profiles.saveDefaultPresets(context, model.id, {
      temperature: draft.temperature,
      reasoningLevel: AI_REASONING_AUTO
    });
    await this.writeTranslateRuntimeOptions(context, runtimeOptionsJson(defaultRuntimeOptions(draft)));
    const preset = await this.profiles.getTaskPreset(context, TASK_TYPE_TRANSLATE);
    if (preset === undefined) {
      throw new Error('Failed to save AI profile');
    }
    return preset;
  }

  /** 上游 `saveTaskPreset(taskType, promptTemplate, temperature, maxOutputTokens)`。 */
  async saveTaskPreset(taskType: string, promptTemplate: string, temperature: number,
    maxOutputTokens: number): Promise<AiTaskPresetConfig> {
    const context: Context = appContext();
    await this.profiles.saveTaskPreset(context, taskType, promptTemplate, temperature, maxOutputTokens);
    const preset = await this.profiles.getTaskPreset(context, taskType);
    if (preset === undefined) {
      throw new Error('保存 AI 预设配置失败：预设未生成');
    }
    return preset;
  }

  /** 上游 `deleteProvider(providerId)`：先删该服务商下的模型，再删服务商。 */
  async deleteProvider(providerId: string): Promise<void> {
    await this.profiles.deleteProvider(appContext(), providerId);
  }

  /** 上游 `deleteModel(modelId)`。 */
  async deleteModel(modelId: string): Promise<void> {
    await this.profiles.deleteModel(appContext(), modelId);
  }

  /** 把运行时参数写进翻译预设的 `chunkPolicyJson`（上游 `saveDefaultPresets` 的同一列）。 */
  private async writeTranslateRuntimeOptions(context: Context, json: string): Promise<void> {
    const existing = await appContainer().ai.getTaskPreset(context, AI_DEFAULT_TRANSLATE_PRESET_ID);
    if (existing === undefined) {
      return;
    }
    const updated: AiTaskPreset = {
      id: existing.id,
      taskType: existing.taskType,
      name: existing.name,
      modelProfileId: existing.modelProfileId,
      promptTemplate: existing.promptTemplate,
      paramsJson: existing.paramsJson,
      chunkPolicyJson: json,
      enabled: existing.enabled,
      isDefault: existing.isDefault,
      sortNumber: existing.sortNumber,
      createdAt: existing.createdAt,
      updatedAt: Date.now()
    };
    await appContainer().ai.saveTaskPreset(context, updated);
  }
}
