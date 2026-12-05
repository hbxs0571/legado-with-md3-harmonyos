/**
 * AI 配置总览页状态容器。
 *
 * 逐项对齐上游 `ui/config/ai/AiConfigViewModel.kt`（107 行，全文）：
 *   - `init` 里 `combine(observeProviders(), observeModels(), observePresets())`
 *     把三个来源摊平成「供应商行 + 模型行 + 当前模型」写进状态；
 *   - `onIntent(SetDefaultModel)` 只调网关并把结果转成一条提示，不自己改状态
 *     （状态由网关落库后重读刷新，与上游 `setDefaultModel` 后不手动 update 一致）。
 *
 * 本地与上游的两处形态差异（都是平台差异，不是简化）：
 *   1. 上游 `combine` 是响应式的，网关一改就自动重算；本地没有 Flow，
 *      改为「网关写完 → 容器重读一次」，语义等价（`reload()`）。
 *   2. 上游 `currentModelProfileId: String?`，本地用 `undefined` 承载「没选」。
 */

import { AiConfigEffect, AiConfigIntent, AiConfigUiState, AiModelListItemUi,
  AiProviderListItemUi, aiConfigEffectShowMessage, emptyAiConfigUiState } from '../domain/contract/AiConfigContract';
import { AiProfileGateway } from '../domain/gateway/AiProfileGateway';
import { AiModelProfile, AiProviderProfile, AiTaskPreset } from '../model/AiAssistant';
import { AI_TASK_TRANSLATE_CHAPTER } from '../model/AiGeneration';
import { AppLog } from '../lib/AppLog';

/** 上游 `AiConfigViewModel.kt:100` 的 `"Default AI model saved"`。 */
const SAVED_TEXT = '默认 AI 模型已保存';
/** 上游 `:102` 的 `"Failed to save default AI model"`。 */
const SAVE_FAILED_TEXT = '保存默认 AI 模型失败';

/** 状态的本地可变实现（`AiConfigUiState` 的字段全部可写，供容器内部更新）。 */
export class AiConfigUiStateModel implements AiConfigUiState {
  providers: AiProviderListItemUi[] = [];
  models: AiModelListItemUi[] = [];
  currentModelProfileId: string | undefined = undefined;
  currentModelName: string = '';
  providerCount: number = 0;
  modelCount: number = 0;
  presetCount: number = 0;

  constructor(source?: AiConfigUiState) {
    if (source !== undefined) {
      this.providers = source.providers;
      this.models = source.models;
      this.currentModelProfileId = source.currentModelProfileId;
      this.currentModelName = source.currentModelName;
      this.providerCount = source.providerCount;
      this.modelCount = source.modelCount;
      this.presetCount = source.presetCount;
    }
  }
}

export type AiConfigStateSink = (state: AiConfigUiState) => void;
export type AiConfigEffectSink = (effect: AiConfigEffect) => void;

export class AiConfigViewModel {
  private gateway: AiProfileGateway;
  private state: AiConfigUiStateModel = new AiConfigUiStateModel(emptyAiConfigUiState());
  private stateSink: AiConfigStateSink | undefined = undefined;
  private effectSink: AiConfigEffectSink | undefined = undefined;
  private disposed: boolean = false;
  private initialized: boolean = false;
  private taskChain: Promise<void> = Promise.resolve();

  constructor(gateway: AiProfileGateway) {
    this.gateway = gateway;
  }

  /** 绑状态出口；立刻回灌一次当前快照，对齐上游 `StateFlow` 的「订阅即得当前值」。 */
  bindStateSink(sink: AiConfigStateSink): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: AiConfigEffectSink): void {
    this.effectSink = sink;
  }

  currentState(): AiConfigUiState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.effectSink = undefined;
  }

  /** 上游 `init { combine(...) }`：首次进入就摊平一次。 */
  initialize(): void {
    if (this.initialized || this.disposed) {
      return;
    }
    this.initialized = true;
    this.enqueue(async () => {
      await this.reload();
    });
  }

  /** 网关写完后由页面或本容器调用，重算全部派生字段（对应上游 Flow 自动重发）。 */
  refresh(): void {
    if (this.disposed) {
      return;
    }
    this.enqueue(async () => {
      await this.reload();
    });
  }

  onIntent(intent: AiConfigIntent): void {
    if (this.disposed) {
      return;
    }
    this.enqueue(async () => {
      await this.applyIntent(intent);
    });
  }

  private async applyIntent(intent: AiConfigIntent): Promise<void> {
    if (intent.kind !== 'SetDefaultModel') {
      return;
    }
    try {
      await this.gateway.setDefaultModel(intent.modelProfileId);
      this.emit(aiConfigEffectShowMessage(SAVED_TEXT));
      await this.reload();
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      this.emit(aiConfigEffectShowMessage(message.length > 0 ? message : SAVE_FAILED_TEXT));
    }
  }

  /**
   * 上游 `:26-88` 的 combine 体，逐行对应：
   *   `providerMap` → 默认翻译预设 → `currentModelProfileId`（取不到退第一个模型）
   *   → `modelItems`（供应商缺失的模型直接丢弃）→ 按供应商分组
   *   → `providerItems`（内嵌自己的模型）→ `currentModelName`。
   */
  private async reload(): Promise<void> {
    let providers: AiProviderProfile[] = [];
    let models: AiModelProfile[] = [];
    let presets: AiTaskPreset[] = [];
    try {
      providers = await this.gateway.observeProviders();
      models = await this.gateway.observeModels();
      presets = await this.gateway.observePresets();
    } catch (error) {
      AppLog.put(`读取 AI 配置失败：${error instanceof Error ? error.message : String(error)}`, error);
      return;
    }
    if (this.disposed) {
      return;
    }

    const providerMap: Map<string, AiProviderProfile> = new Map<string, AiProviderProfile>();
    for (let index = 0; index < providers.length; index++) {
      const provider = providers[index];
      if (provider !== undefined) {
        providerMap.set(provider.id, provider);
      }
    }

    // 上游 `presets.firstOrNull { taskType == TRANSLATE_CHAPTER && isDefault }?.modelProfileId
    //       ?: models.firstOrNull()?.id`
    let currentModelProfileId: string | undefined = undefined;
    for (let index = 0; index < presets.length; index++) {
      const preset = presets[index];
      if (preset !== undefined && preset.taskType === AI_TASK_TRANSLATE_CHAPTER && preset.isDefault) {
        currentModelProfileId = preset.modelProfileId;
        break;
      }
    }
    if (currentModelProfileId === undefined && models.length > 0) {
      const first = models[0];
      if (first !== undefined) {
        currentModelProfileId = first.id;
      }
    }

    const modelItems: AiModelListItemUi[] = [];
    for (let index = 0; index < models.length; index++) {
      const model = models[index];
      if (model === undefined) {
        continue;
      }
      const provider = providerMap.get(model.providerId);
      if (provider === undefined) {
        continue; // 上游 `?: return@mapNotNull null`
      }
      modelItems.push({
        providerId: provider.id,
        modelProfileId: model.id,
        providerName: provider.name,
        protocol: provider.protocol,
        baseUrl: provider.baseUrl,
        modelName: model.displayName,
        modelId: model.modelId,
        contextWindow: model.contextWindow,
        maxOutputTokens: model.maxOutputTokens,
        enabled: provider.enabled && model.enabled,
        isCurrent: model.id === currentModelProfileId
      });
    }

    const providerItems: AiProviderListItemUi[] = [];
    for (let index = 0; index < providers.length; index++) {
      const provider = providers[index];
      if (provider === undefined) {
        continue;
      }
      const own: AiModelListItemUi[] = [];
      for (let inner = 0; inner < modelItems.length; inner++) {
        const item = modelItems[inner];
        if (item !== undefined && item.providerId === provider.id) {
          own.push(item);
        }
      }
      providerItems.push({
        providerId: provider.id,
        providerName: provider.name,
        protocol: provider.protocol,
        baseUrl: provider.baseUrl,
        modelCount: own.length,
        enabled: provider.enabled,
        models: own
      });
    }

    // 上游 `modelNameById[it].orEmpty()`：当前模型不在表里就是空串。
    let currentModelName = '';
    if (currentModelProfileId !== undefined) {
      for (let index = 0; index < models.length; index++) {
        const model = models[index];
        if (model !== undefined && model.id === currentModelProfileId) {
          currentModelName = model.displayName;
          break;
        }
      }
    }

    this.state.providers = providerItems;
    this.state.models = modelItems;
    this.state.currentModelProfileId = currentModelProfileId;
    this.state.currentModelName = currentModelName;
    this.state.providerCount = providers.length;
    this.state.modelCount = models.length;
    this.state.presetCount = presets.length;
    this.notifyState();
  }

  /** 逐字段重建快照（ArkTS 不能对 interface 做对象展开）。 */
  private snapshot(): AiConfigUiState {
    const source = this.state;
    const providers: AiProviderListItemUi[] = [];
    for (let index = 0; index < source.providers.length; index++) {
      const item = source.providers[index];
      if (item === undefined) {
        continue;
      }
      const models: AiModelListItemUi[] = [];
      for (let inner = 0; inner < item.models.length; inner++) {
        const model = item.models[inner];
        if (model !== undefined) {
          models.push(copyModelItem(model));
        }
      }
      providers.push({
        providerId: item.providerId,
        providerName: item.providerName,
        protocol: item.protocol,
        baseUrl: item.baseUrl,
        modelCount: item.modelCount,
        enabled: item.enabled,
        models: models
      });
    }
    const models: AiModelListItemUi[] = [];
    for (let index = 0; index < source.models.length; index++) {
      const model = source.models[index];
      if (model !== undefined) {
        models.push(copyModelItem(model));
      }
    }
    return {
      providers: providers,
      models: models,
      currentModelProfileId: source.currentModelProfileId,
      currentModelName: source.currentModelName,
      providerCount: source.providerCount,
      modelCount: source.modelCount,
      presetCount: source.presetCount
    };
  }

  private notifyState(): void {
    if (this.stateSink !== undefined) {
      this.stateSink(this.snapshot());
    }
  }

  private emit(effect: AiConfigEffect): void {
    if (this.effectSink !== undefined) {
      this.effectSink(effect);
    }
  }

  /** 串行化，避免两个 Intent 并发改同一份状态。 */
  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain.then(task).catch((error: Error) => {
      AppLog.put(`AI 配置容器任务失败：${error.message}`, error);
    });
  }
}

function copyModelItem(source: AiModelListItemUi): AiModelListItemUi {
  return {
    providerId: source.providerId,
    modelProfileId: source.modelProfileId,
    providerName: source.providerName,
    protocol: source.protocol,
    baseUrl: source.baseUrl,
    modelName: source.modelName,
    modelId: source.modelId,
    contextWindow: source.contextWindow,
    maxOutputTokens: source.maxOutputTokens,
    enabled: source.enabled,
    isCurrent: source.isCurrent
  };
}
