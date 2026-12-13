/**
 * AI 模型编辑页容器，逐项对齐上游
 * `app/src/main/java/io/legado/app/ui/config/ai/AiModelEditViewModel.kt`（179 行）。
 *
 * 与上游的形态差异（都是本地没有 Flow 造成的，不改变行为）：
 * - 上游 `init` 里用 `combine(observeProviders(), observeModels())` 持续观察，每轮都重算
 *   `providerOptions`；本地无 Flow，改成 `initialize(context)` 后拉一次全量，
 *   保存成功后重新拉（`reload()`），界面看到的最终状态与上游一致。
 * - 上游 `AiModelEditUiState.initialized` 为 `true` 之后只更新 `providers`、不再覆盖表单字段；
 *   本地照抄这个分支，避免后台重拉把用户正在编辑的名称冲掉。
 * - 上游 `LocalNetworkAccess`（Android 17+ 本地网络权限）鸿蒙没有对应运行时权限，
 *   因此 `RequestLocalNetworkPermission` 这一支永不发出（与 `AiProviderEditViewModel.ets:11-13`
 *   同一口径，契约保留该支是为了让两端同形）。
 *
 * 上游两处硬编码英文文案（`"Default AI model saved"` / `"Failed to save AI model"` /
 * `"AI connection test succeeded"` / `"AI connection test failed"`）不是资源，本地照抄。
 */
import { Context } from '@kit.AbilityKit';
import {
  AiModelEditEffect, AiModelEditIntent, AiModelEditUiState, AiModelProviderOptionUi,
  aiModelEditEffectNavigateBack, aiModelEditEffectShowMessage,
  emptyAiModelEditUiState
} from '../domain/contract/AiModelEditContract';
import {
  AiGenerateRequest, AiGenerationParams, AiMessage, AiModelDraft,
  AI_DEFAULT_TEMPERATURE, AI_REASONING_AUTO, AI_REASONING_HIGH, AI_REASONING_LOW,
  AI_REASONING_MAX, AI_REASONING_MEDIUM, AI_REASONING_XHIGH, AI_ROLE_SYSTEM, AI_ROLE_USER,
  aiDefaultGenerationParams
} from '../model/AiGeneration';
import { AiModelProfile, AiProviderProfile } from '../model/AiAssistant';
import { AiTaskPresetConfig } from '../ai/AiProfileRepository';
import { appContainer } from '../di/AppContainer';

/** 上游 `AiReasoningLevel.modelConfigEntries` 五档，模型配置里只允许这五档。 */
const MODEL_REASONING_LEVELS: string[] = [
  AI_REASONING_LOW, AI_REASONING_MEDIUM, AI_REASONING_HIGH, AI_REASONING_XHIGH, AI_REASONING_MAX
];

/** 上游 `aiTextGateway.generate(...)` 用的两条消息（`AiModelEditViewModel.kt:135-136`）。 */
const TEST_SYSTEM_PROMPT: string = 'Reply with OK only.';
const TEST_USER_PROMPT: string = 'Connection test';
/** 上游 `params = preset.params.copy(maxOutputTokens = 16)`。 */
const TEST_MAX_OUTPUT_TOKENS: number = 16;

/** 上游四处 `tryEmit(ShowMessage(...))` 的字面量。 */
const MESSAGE_SAVED: string = 'Default AI model saved';
const MESSAGE_SAVE_FAILED: string = 'Failed to save AI model';
const MESSAGE_TEST_SUCCEEDED: string = 'AI connection test succeeded';
const MESSAGE_TEST_FAILED: string = 'AI connection test failed';

/** 上游 `AiReasoningLevel.toModelConfigLevel()`：不在五档内一律回落 MEDIUM。 */
function toModelConfigLevel(level: string): string {
  return MODEL_REASONING_LEVELS.indexOf(level) >= 0 ? level : AI_REASONING_MEDIUM;
}

/**
 * 上游 `parseParams(json)`：模型 `defaultParamsJson` → 生成参数。
 *
 * 空值或解析失败都返回 `AiGenerationParams()`，其 `reasoningLevel` 默认是 `AUTO`（不是 MEDIUM）；
 * `AUTO` 随后会被 `toModelConfigLevel()` 落到 MEDIUM。
 */
function parseParams(json: string | undefined): AiGenerationParams {
  if (json === undefined || json.trim().length === 0) {
    return aiDefaultGenerationParams();
  }
  try {
    const raw: Record<string, Object> = JSON.parse(json) as Record<string, Object>;
    const temperatureRaw: Object | undefined = raw['temperature'];
    const reasoningRaw: Object | undefined = raw['reasoningLevel'];
    const params: AiGenerationParams = {
      temperature: typeof temperatureRaw === 'number' ? temperatureRaw as number : undefined,
      reasoningLevel: typeof reasoningRaw === 'string' ? reasoningRaw as string : AI_REASONING_AUTO
    };
    return params;
  } catch (error) {
    return aiDefaultGenerationParams();
  }
}

/** 可变的界面状态实现，字段与契约接口逐项对应。 */
export class AiModelEditUiStateModel implements AiModelEditUiState {
  providers: AiModelProviderOptionUi[] = [];
  providerId: string | undefined = undefined;
  modelProfileId: string | undefined = undefined;
  modelName: string = '';
  modelId: string = '';
  contextWindow: number = 0;
  maxOutputTokens: number = 0;
  temperature: number = AI_DEFAULT_TEMPERATURE;
  reasoningLevel: string = AI_REASONING_MEDIUM;
  isSaving: boolean = false;
  isTesting: boolean = false;
  initialized: boolean = false;

  constructor(state?: AiModelEditUiState) {
    if (state === undefined) {
      return;
    }
    this.providers = AiModelEditUiStateModel.copyProviders(state.providers);
    this.providerId = state.providerId;
    this.modelProfileId = state.modelProfileId;
    this.modelName = state.modelName;
    this.modelId = state.modelId;
    this.contextWindow = state.contextWindow;
    this.maxOutputTokens = state.maxOutputTokens;
    this.temperature = state.temperature;
    this.reasoningLevel = state.reasoningLevel;
    this.isSaving = state.isSaving;
    this.isTesting = state.isTesting;
    this.initialized = state.initialized;
  }

  clone(): AiModelEditUiStateModel {
    return new AiModelEditUiStateModel(this);
  }

  /**
   * 上游 `AiModelEditUiState.toDraft()`（`AiModelEditViewModel.kt:156-167`）。
   *
   * `modelName` / `modelId` 上游取 `.trim()`；`providerId` 上游是 `?: ""`。
   */
  toDraft(): AiModelDraft {
    return {
      modelProfileId: this.modelProfileId,
      providerId: this.providerId !== undefined ? this.providerId : '',
      modelName: this.modelName.trim(),
      modelId: this.modelId.trim(),
      contextWindow: this.contextWindow,
      maxOutputTokens: this.maxOutputTokens,
      temperature: this.temperature,
      reasoningLevel: this.reasoningLevel
    };
  }

  /** 上游 `providers` 是 `ImmutableList`，本地用新数组承载，避免共享引用。 */
  static copyProviders(source: AiModelProviderOptionUi[]): AiModelProviderOptionUi[] {
    const list: AiModelProviderOptionUi[] = [];
    for (let index = 0; index < source.length; index++) {
      const item = source[index];
      if (item === undefined) {
        continue;
      }
      list.push({
        id: item.id,
        name: item.name,
        protocol: item.protocol,
        baseUrl: item.baseUrl
      });
    }
    return list;
  }
}

export class AiModelEditViewModel {
  private state: AiModelEditUiStateModel = new AiModelEditUiStateModel(emptyAiModelEditUiState());
  private stateSink: ((state: AiModelEditUiState) => void) | undefined = undefined;
  private effectSink: ((effect: AiModelEditEffect) => void) | undefined = undefined;
  /** 上游构造参数 `initialProviderId`：进入页面时带的供应商 id。 */
  private initialProviderId: string | undefined = undefined;
  /** 上游构造参数 `initialModelProfileId`：进入页面时带的模型 id，空表示新建。 */
  private initialModelProfileId: string | undefined = undefined;
  private context: Context | undefined = undefined;
  private disposed: boolean = false;
  /** 异步动作串行链：保存与测试连接都不允许并发改写状态。 */
  private chain: Promise<void> = Promise.resolve();

  /**
   * 上游构造参数 `initialProviderId` / `initialModelProfileId`
   * （`AiModelEditViewModel.kt:36-39`）。
   *
   * 上游靠 `init` 里的 `combine` 自动加载，本地在 `initialize(context)` 里显式触发一次。
   */
  constructor(initialProviderId: string | undefined, initialModelProfileId: string | undefined) {
    this.initialProviderId = initialProviderId !== undefined && initialProviderId.length > 0
      ? initialProviderId : undefined;
    this.initialModelProfileId = initialModelProfileId !== undefined && initialModelProfileId.length > 0
      ? initialModelProfileId : undefined;
    const initial: AiModelEditUiStateModel = new AiModelEditUiStateModel(emptyAiModelEditUiState());
    initial.providerId = this.initialProviderId;
    this.state = initial;
  }

  bindStateSink(sink: (state: AiModelEditUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: AiModelEditEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): AiModelEditUiState {
    return this.snapshot();
  }

  /** 页面 `aboutToDisappear` 调；上游对应 `onCleared()`，本容器没有需要取消的协程。 */
  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.effectSink = undefined;
    this.context = undefined;
  }

  /** 注入宿主上下文并触发首屏加载（上游 `init` 的 `combine` 观察）。 */
  initialize(context: Context | undefined): void {
    this.context = context;
    this.enqueue((): Promise<void> => this.loadAll());
  }

  onIntent(intent: AiModelEditIntent): void {
    if (this.disposed) {
      return;
    }
    const kind: string = intent.kind;
    if (kind === 'SelectProvider') {
      this.mutate((state: AiModelEditUiStateModel): void => {
        state.providerId = intent.textValue;
      });
      return;
    }
    if (kind === 'UpdateModelName') {
      this.mutate((state: AiModelEditUiStateModel): void => {
        state.modelName = intent.textValue;
      });
      return;
    }
    if (kind === 'UpdateModelId') {
      this.mutate((state: AiModelEditUiStateModel): void => {
        state.modelId = intent.textValue;
      });
      return;
    }
    if (kind === 'UpdateContextWindow') {
      this.mutate((state: AiModelEditUiStateModel): void => {
        state.contextWindow = intent.numberValue;
      });
      return;
    }
    if (kind === 'UpdateMaxOutputTokens') {
      this.mutate((state: AiModelEditUiStateModel): void => {
        state.maxOutputTokens = intent.numberValue;
      });
      return;
    }
    if (kind === 'UpdateTemperature') {
      this.mutate((state: AiModelEditUiStateModel): void => {
        state.temperature = intent.temperature;
      });
      return;
    }
    if (kind === 'UpdateReasoningLevel') {
      this.mutate((state: AiModelEditUiStateModel): void => {
        state.reasoningLevel = intent.textValue;
      });
      return;
    }
    if (kind === 'Save') {
      this.enqueue((): Promise<void> => this.save(true));
      return;
    }
    if (kind === 'TestConnection') {
      this.enqueue((): Promise<void> => this.testConnection());
      return;
    }
  }

  /** 上游 `init` 的 `combine(observeProviders(), observeModels())` 首轮。 */
  private async loadAll(): Promise<void> {
    try {
      await this.reload();
    } catch (error) {
      this.emit(aiModelEditEffectShowMessage(this.errorText(error, MESSAGE_SAVE_FAILED)));
    }
  }

  /** 保存成功后重新取全量（上游是 Flow 自动推送，本地手动拉）。 */
  private async reload(): Promise<void> {
    const providers: AiProviderProfile[] = await appContainer().aiProfileGateway.observeProviders();
    const models: AiModelProfile[] = await appContainer().aiProfileGateway.observeModels();
    this.applySnapshot(providers, models);
  }

  /**
   * 上游 `combine` 的 `_uiState.update { ... }` 块，逐行照抄。
   *
   * `initialized == true` 之后只更新 `providers`；否则把模型字段一次性灌进表单。
   */
  private applySnapshot(providers: AiProviderProfile[], models: AiModelProfile[]): void {
    this.mutate((state: AiModelEditUiStateModel): void => {
      const options: AiModelProviderOptionUi[] = [];
      for (let index = 0; index < providers.length; index++) {
        const provider = providers[index];
        if (provider === undefined) {
          continue;
        }
        options.push({
          id: provider.id,
          name: provider.name,
          protocol: provider.protocol,
          baseUrl: provider.baseUrl
        });
      }

      let model: AiModelProfile | undefined = undefined;
      if (this.initialModelProfileId !== undefined) {
        for (let index = 0; index < models.length; index++) {
          const candidate = models[index];
          if (candidate !== undefined && candidate.id === this.initialModelProfileId) {
            model = candidate;
            break;
          }
        }
      }
      const params: AiGenerationParams = parseParams(model !== undefined ? model.defaultParamsJson : undefined);
      // 上游 `current.providerId ?: model?.providerId ?: initialProviderId ?: providers.firstOrNull()?.id`。
      let selectedProviderId: string | undefined = state.providerId;
      if (selectedProviderId === undefined) {
        selectedProviderId = model !== undefined ? model.providerId : this.initialProviderId;
      }
      if (selectedProviderId === undefined && providers.length > 0) {
        selectedProviderId = providers[0].id;
      }

      if (state.initialized) {
        state.providers = options;
        return;
      }
      state.providers = options;
      state.providerId = selectedProviderId;
      state.modelProfileId = model !== undefined ? model.id : state.modelProfileId;
      state.modelName = model !== undefined ? model.displayName : '';
      state.modelId = model !== undefined ? model.modelId : '';
      state.contextWindow = model !== undefined ? model.contextWindow : 0;
      state.maxOutputTokens = model !== undefined ? model.maxOutputTokens : 0;
      // 上游 `params.temperature ?: current.temperature`（默认 0.7）。
      state.temperature = params.temperature !== undefined ? params.temperature : state.temperature;
      state.reasoningLevel = toModelConfigLevel(params.reasoningLevel);
      state.initialized = true;
    });
  }

  /**
   * 上游 `save(navigateBack)`：先存模型，再把它设为默认模型，成功提示后可选返回。
   *
   * `setDefaultModel` 失败与 `saveModel` 失败走同一个 `onFailure` 分支（上游 `runCatching`
   * 包住两步），本地照抄：任一步抛错都只发一条 `Failed to save AI model` 或错误原文。
   */
  private async save(navigateBack: boolean): Promise<void> {
    this.mutate((state: AiModelEditUiStateModel): void => {
      state.isSaving = true;
    });
    try {
      const draft = this.state.toDraft();
      const model: AiModelProfile = await appContainer().aiProfileGateway.saveModel(draft);
      await appContainer().aiProfileGateway.setDefaultModel(model.id);
      this.mutate((state: AiModelEditUiStateModel): void => {
        state.modelProfileId = model.id;
      });
      this.emit(aiModelEditEffectShowMessage(MESSAGE_SAVED));
      if (navigateBack) {
        this.emit(aiModelEditEffectNavigateBack());
      }
      await this.reload();
    } catch (error) {
      this.emit(aiModelEditEffectShowMessage(this.errorText(error, MESSAGE_SAVE_FAILED)));
    }
    this.mutate((state: AiModelEditUiStateModel): void => {
      state.isSaving = false;
    });
  }

  /**
   * 上游 `testConnection()`：先存模型并设为默认，再用 `maxOutputTokens = 16` 发一次最小请求。
   *
   * 上游在这一步之前会检查 `LocalNetworkAccess.isGranted(appCtx) && baseUrl.targetsLocalNetwork()`，
   * 未授权时发 `RequestLocalNetworkPermission` 并**直接返回（不算失败、不提示）**。
   * 鸿蒙没有本地网络运行时权限（`ohos.permission.INTERNET` 默认授予），该分支永不成立，
   * 因此这里不做判断 —— 这是平台能力差异，不是省略。
   */
  private async testConnection(): Promise<void> {
    if (this.state.isTesting || this.state.isSaving) {
      return;
    }
    this.mutate((state: AiModelEditUiStateModel): void => {
      state.isTesting = true;
    });
    try {
      const model: AiModelProfile = await appContainer().aiProfileGateway.saveModel(this.state.toDraft());
      const preset: AiTaskPresetConfig = await appContainer().aiProfileGateway.setDefaultModel(model.id);
      const params: AiGenerationParams = {
        temperature: preset.params.temperature,
        maxOutputTokens: TEST_MAX_OUTPUT_TOKENS,
        topP: preset.params.topP,
        reasoningLevel: preset.params.reasoningLevel
      };
      const messages: AiMessage[] = [
        { role: AI_ROLE_SYSTEM, content: TEST_SYSTEM_PROMPT, toolCalls: [] },
        { role: AI_ROLE_USER, content: TEST_USER_PROMPT, toolCalls: [] }
      ];
      const request: AiGenerateRequest = {
        model: preset.model,
        messages: messages,
        params: params,
        tools: []
      };
      await appContainer().aiTextGateway.generate(request);
      this.emit(aiModelEditEffectShowMessage(MESSAGE_TEST_SUCCEEDED));
    } catch (error) {
      this.emit(aiModelEditEffectShowMessage(this.errorText(error, MESSAGE_TEST_FAILED)));
    }
    this.mutate((state: AiModelEditUiStateModel): void => {
      state.isTesting = false;
    });
  }

  /** 上游 `error.message ?: fallback`。 */
  private errorText(error: Object, fallback: string): string {
    if (error instanceof Error) {
      const message: string = error.message;
      return message.length > 0 ? message : fallback;
    }
    const text: string = String(error);
    return text.length > 0 ? text : fallback;
  }

  private mutate(change: (state: AiModelEditUiStateModel) => void): void {
    if (this.disposed) {
      return;
    }
    const next: AiModelEditUiStateModel = this.state.clone();
    change(next);
    this.state = next;
    const sink = this.stateSink;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
  }

  private snapshot(): AiModelEditUiState {
    return this.state.clone();
  }

  private emit(effect: AiModelEditEffect): void {
    const sink = this.effectSink;
    if (sink !== undefined) {
      sink(effect);
    }
  }

  /** 异步动作串行链：前一个失败不阻断后一个，但失败原因要报出去。 */
  private enqueue(task: () => Promise<void>): void {
    this.chain = this.chain.then(task).catch((error: Object): void => {
      this.emit(aiModelEditEffectShowMessage(this.errorText(error, MESSAGE_SAVE_FAILED)));
    });
  }
}
