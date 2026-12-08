/**
 * AI 供应商编辑页容器，逐项对齐上游
 * `app/src/main/java/io/legado/app/ui/config/ai/AiProviderEditViewModel.kt`（410 行）。
 *
 * 与上游的形态差异（都是本地没有 Flow 造成的，不改变行为）：
 * - 上游 `init` 里用 `combine(observeProviders(), observeModels())` 持续观察；本地无 Flow，
 *   改成 `initialize(context)` 后拉一次全量 + 每次保存/删除成功后重新拉（`reloadModels()`），
 *   界面看到的最终状态与上游一致。
 * - 上游 `AiProviderEditUiState.providerModels` 在 `initialized == true` 后只更新模型列表、
 *   不再覆盖服务商字段；本地照抄这个分支，避免保存模型后把用户正在编辑的名称冲掉。
 * - 上游 `LocalNetworkAccess`（Android 17+ 本地网络权限）鸿蒙没有对应运行时权限，
 *   因此 `RequestLocalNetworkPermission` 这一支永不发出，`RetryAfterLocalNetworkPermission`
 *   保留为无副作用的空操作（契约与页面共用，删掉会破坏两端的对称性）。
 */
import { Context } from '@kit.AbilityKit';
import {
  AiFetchedModelUi, AiProviderEditEffect, AiProviderEditIntent, AiProviderEditUiState,
  AiProviderHeaderUi, AiProviderModelEditorUi, AiProviderModelUi, AiProviderPresetUi,
  aiProviderEditEffectNavigateBack, aiProviderEditEffectNavigateBackAfterDelete,
  aiProviderEditEffectShowMessage,
  emptyAiProviderEditUiState, emptyAiProviderModelEditorUi
} from '../domain/contract/AiProviderEditContract';
import {
  AiAvailableModel, AiGenerationParams, AiProviderConfig,
  AI_DEFAULT_TEMPERATURE, AI_REASONING_AUTO,
  AI_REASONING_HIGH, AI_REASONING_LOW, AI_REASONING_MAX, AI_REASONING_MEDIUM, AI_REASONING_XHIGH,
  aiDefaultGenerationParams
} from '../model/AiGeneration';
import { AiModelProfile, AiProviderProfile } from '../model/AiAssistant';
import { AI_PROVIDER_PRESETS, AiProviderPreset } from '../model/AiProviderPresets';
import { aiParseHeaders } from '../ai/AiProfileRepository';
import { appContainer } from '../di/AppContainer';

/** 上游 `AiReasoningLevel.modelConfigEntries` 五档，模型配置里只允许这五档。 */
const MODEL_REASONING_LEVELS: string[] = [
  AI_REASONING_LOW, AI_REASONING_MEDIUM, AI_REASONING_HIGH, AI_REASONING_XHIGH, AI_REASONING_MAX
];

/** 与上游 `AiProviderConfig` 的默认路径一致（`AiModels.kt:141-156`）。 */
const DEFAULT_CHAT_PATH: string = '/chat/completions';
const DEFAULT_RESPONSES_PATH: string = '/responses';
const DEFAULT_MESSAGES_PATH: string = '/v1/messages';

/** 上游 `toProviderConfig(id = providerId ?: "test_connection_id")` 的兜底 id。 */
const TEST_CONNECTION_ID: string = 'test_connection_id';

/**
 * 上游 `TranslationConstants.DEFAULT_TEMPERATURE.toString()`（`TranslationConstants.kt:10`，0.7f）。
 *
 * 注意：`AiProviderModelEditorUi.temperature` 的契约默认值是 `"0.3"`，但 `AddModel` 分支
 * 显式传 `DEFAULT_TEMPERATURE.toString()`（`AiProviderEditViewModel.kt:123`），两者不要混用。
 */
const DEFAULT_TEMPERATURE_TEXT: string = `${AI_DEFAULT_TEMPERATURE}`;

/** 上游 `applyFetchedModels` 的两种文案（上游 ViewModel 里硬编码英文，不是资源）。 */
const MESSAGE_NO_MODELS_FOUND: string = 'No models found';
const MESSAGE_FETCHED_MODELS_PREFIX: string = 'Fetched and saved ';
const MESSAGE_FETCHED_MODELS_SUFFIX: string = ' models';

/** 上游 `R.string.ai_test_success_no_models`（`values-zh-rCN/strings.xml`）。 */
const MESSAGE_TEST_NO_MODELS: string = 'AI 连接测试成功，但未找到任何模型';
/** 上游 `R.string.ai_test_success_with_models` 的模板。 */
const MESSAGE_TEST_WITH_MODELS_PREFIX: string = 'AI 连接测试成功（共找到 ';
const MESSAGE_TEST_WITH_MODELS_SUFFIX: string = ' 个模型）';
/** 上游 `R.string.ai_test_failed`。 */
const MESSAGE_TEST_FAILED: string = 'AI 连接测试失败';

/** 上游 `AiReasoningLevel.toModelConfigLevel()`：不在五档内一律回落 MEDIUM。 */
function toModelConfigLevel(level: string): string {
  return MODEL_REASONING_LEVELS.indexOf(level) >= 0 ? level : AI_REASONING_MEDIUM;
}

/** 上游 `Int.toIntOrNull() ?: 0`：空串与非数字都落 0。 */
function parseIntOr(text: string, fallback: number): number {
  const value = Number.parseInt(text, 10);
  return Number.isFinite(value) ? value : fallback;
}

/** 上游 `Float.toFloatOrNull() ?: DEFAULT_TEMPERATURE`。 */
function parseFloatOr(text: string, fallback: number): number {
  const value = Number.parseFloat(text);
  return Number.isFinite(value) ? value : fallback;
}

/** `AiProviderHeaderUi[]` → 请求头 map（上游 `toCustomHeaderMap()`：丢掉空名行）。 */
function headersToMap(headers: AiProviderHeaderUi[]): Record<string, string> {
  const result: Record<string, string> = {};
  for (let index = 0; index < headers.length; index++) {
    const header = headers[index];
    if (header === undefined || header.name.trim().length === 0) {
      continue;
    }
    result[header.name.trim()] = header.value;
  }
  return result;
}

/** 上游 `parseHeaderList(json)`：`customHeadersJson` → 有序行（对象键序即落库顺序）。 */
function parseHeaderList(json: string | undefined): AiProviderHeaderUi[] {
  const parsed = aiParseHeaders(json);
  const rows: AiProviderHeaderUi[] = [];
  const keys = Object.keys(parsed);
  for (let index = 0; index < keys.length; index++) {
    const key = keys[index];
    const value = parsed[key];
    if (value !== undefined) {
      rows.push({ name: key, value: value });
    }
  }
  return rows;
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
export class AiProviderEditUiStateModel implements AiProviderEditUiState {
  providerPresets: AiProviderPresetUi[] = [];
  fetchedModels: AiFetchedModelUi[] = [];
  selectedProviderPresetId: string = '';
  providerId: string | undefined = undefined;
  providerName: string = 'OpenAI Compatible';
  protocol: string = '';
  baseUrl: string = '';
  modelsUrl: string = '';
  apiKey: string = '';
  customHeaders: AiProviderHeaderUi[] = [];
  providerModels: AiProviderModelUi[] = [];
  editingModel: AiProviderModelEditorUi | undefined = undefined;
  isTesting: boolean = false;
  isSaving: boolean = false;
  isFetchingModels: boolean = false;
  initialized: boolean = false;

  constructor(state?: AiProviderEditUiState) {
    if (state !== undefined) {
      this.providerPresets = AiProviderEditUiStateModel.copyPresets(state.providerPresets);
      this.fetchedModels = AiProviderEditUiStateModel.copyFetched(state.fetchedModels);
      this.selectedProviderPresetId = state.selectedProviderPresetId;
      this.providerId = state.providerId;
      this.providerName = state.providerName;
      this.protocol = state.protocol;
      this.baseUrl = state.baseUrl;
      this.modelsUrl = state.modelsUrl;
      this.apiKey = state.apiKey;
      this.customHeaders = AiProviderEditUiStateModel.copyHeaders(state.customHeaders);
      this.providerModels = AiProviderEditUiStateModel.copyModels(state.providerModels);
      this.editingModel = AiProviderEditUiStateModel.copyEditor(state.editingModel);
      this.isTesting = state.isTesting;
      this.isSaving = state.isSaving;
      this.isFetchingModels = state.isFetchingModels;
      this.initialized = state.initialized;
    }
  }

  /** 深拷贝：状态快照不能与调用方共享引用。 */
  clone(): AiProviderEditUiStateModel {
    return new AiProviderEditUiStateModel(this);
  }

  static copyPresets(source: AiProviderPresetUi[]): AiProviderPresetUi[] {
    const copy: AiProviderPresetUi[] = [];
    for (let index = 0; index < source.length; index++) {
      const preset = source[index];
      copy.push({
        id: preset.id,
        name: preset.name,
        protocol: preset.protocol,
        baseUrl: preset.baseUrl,
        modelsUrl: preset.modelsUrl,
        modelName: preset.modelName,
        modelId: preset.modelId
      });
    }
    return copy;
  }

  static copyFetched(source: AiFetchedModelUi[]): AiFetchedModelUi[] {
    const copy: AiFetchedModelUi[] = [];
    for (let index = 0; index < source.length; index++) {
      const model = source[index];
      copy.push({
        id: model.id,
        name: model.name,
        contextWindow: model.contextWindow,
        maxOutputTokens: model.maxOutputTokens
      });
    }
    return copy;
  }

  static copyHeaders(source: AiProviderHeaderUi[]): AiProviderHeaderUi[] {
    const copy: AiProviderHeaderUi[] = [];
    for (let index = 0; index < source.length; index++) {
      const header = source[index];
      copy.push({ name: header.name, value: header.value });
    }
    return copy;
  }

  static copyModels(source: AiProviderModelUi[]): AiProviderModelUi[] {
    const copy: AiProviderModelUi[] = [];
    for (let index = 0; index < source.length; index++) {
      const model = source[index];
      copy.push({
        modelProfileId: model.modelProfileId,
        providerId: model.providerId,
        modelName: model.modelName,
        modelId: model.modelId,
        contextWindow: model.contextWindow,
        maxOutputTokens: model.maxOutputTokens,
        temperature: model.temperature,
        reasoningLevel: model.reasoningLevel
      });
    }
    return copy;
  }

  static copyEditor(source: AiProviderModelEditorUi | undefined): AiProviderModelEditorUi | undefined {
    if (source === undefined) {
      return undefined;
    }
    return {
      modelProfileId: source.modelProfileId,
      modelName: source.modelName,
      modelId: source.modelId,
      contextWindow: source.contextWindow,
      maxOutputTokens: source.maxOutputTokens,
      temperature: source.temperature,
      reasoningLevel: source.reasoningLevel
    };
  }
}

export class AiProviderEditViewModel {
  private state: AiProviderEditUiStateModel = new AiProviderEditUiStateModel(emptyAiProviderEditUiState());
  private stateSink: ((state: AiProviderEditUiState) => void) | undefined = undefined;
  private effectSink: ((effect: AiProviderEditEffect) => void) | undefined = undefined;
  /** 上游构造参数 `initialProviderId`：进入页面时带的供应商 id，空表示新建。 */
  private initialProviderId: string | undefined = undefined;
  private context: Context | undefined = undefined;
  private disposed: boolean = false;
  /** 异步动作串行链：保存、拉模型、删除都不允许并发改写状态。 */
  private chain: Promise<void> = Promise.resolve();

  /**
   * 上游构造参数 `initialProviderId`（`AiProviderEditViewModel.kt:33`）。
   *
   * 上游靠 `init` 里的 `combine` 自动加载，本地在 `initialize(context)` 里显式触发一次。
   */
  constructor(initialProviderId: string | undefined) {
    this.initialProviderId = initialProviderId !== undefined && initialProviderId.length > 0
      ? initialProviderId : undefined;
    const initial: AiProviderEditUiStateModel = new AiProviderEditUiStateModel(emptyAiProviderEditUiState());
    initial.providerPresets = AiProviderEditViewModel.presetList();
    initial.providerId = this.initialProviderId;
    this.state = initial;
  }

  /** 上游 `AiProviderPresets.items.map { ... }`。 */
  static presetList(): AiProviderPresetUi[] {
    const list: AiProviderPresetUi[] = [];
    for (let index = 0; index < AI_PROVIDER_PRESETS.length; index++) {
      const preset: AiProviderPreset = AI_PROVIDER_PRESETS[index];
      list.push({
        id: preset.id,
        name: preset.name,
        protocol: preset.protocol,
        baseUrl: preset.baseUrl,
        modelsUrl: preset.modelsUrl,
        modelName: preset.modelName,
        modelId: preset.modelId
      });
    }
    return list;
  }

  /** 上游 `AiProviderPresets.items.firstOrNull { it.id == id }`。 */
  static presetById(id: string): AiProviderPreset | undefined {
    for (let index = 0; index < AI_PROVIDER_PRESETS.length; index++) {
      const preset = AI_PROVIDER_PRESETS[index];
      if (preset !== undefined && preset.id === id) {
        return preset;
      }
    }
    return undefined;
  }

  bindStateSink(sink: (state: AiProviderEditUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: AiProviderEditEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): AiProviderEditUiState {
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

  onIntent(intent: AiProviderEditIntent): void {
    if (this.disposed) {
      return;
    }
    const kind: string = intent.kind;
    if (kind === 'ApplyProviderPreset') {
      this.applyProviderPreset(intent.textValue);
      return;
    }
    if (kind === 'UpdateProviderName') {
      this.mutate((state: AiProviderEditUiStateModel): void => {
        state.providerName = intent.textValue;
      });
      return;
    }
    if (kind === 'UpdateProtocol') {
      this.mutate((state: AiProviderEditUiStateModel): void => {
        state.protocol = intent.textValue;
        // 上游 `UpdateProtocol`：切换协议时清掉已选预设与已拉取的模型列表。
        state.selectedProviderPresetId = '';
        state.fetchedModels = [];
      });
      return;
    }
    if (kind === 'UpdateBaseUrl') {
      this.mutate((state: AiProviderEditUiStateModel): void => {
        state.baseUrl = intent.textValue;
        state.selectedProviderPresetId = '';
      });
      return;
    }
    if (kind === 'UpdateModelsUrl') {
      this.mutate((state: AiProviderEditUiStateModel): void => {
        state.modelsUrl = intent.textValue;
        state.selectedProviderPresetId = '';
      });
      return;
    }
    if (kind === 'UpdateApiKey') {
      this.mutate((state: AiProviderEditUiStateModel): void => {
        state.apiKey = intent.textValue;
      });
      return;
    }
    if (kind === 'UpdateCustomHeaders') {
      this.mutate((state: AiProviderEditUiStateModel): void => {
        state.customHeaders = AiProviderEditUiStateModel.copyHeaders(intent.headers);
      });
      return;
    }
    if (kind === 'AddModel') {
      this.mutate((state: AiProviderEditUiStateModel): void => {
        const editor: AiProviderModelEditorUi = emptyAiProviderModelEditorUi();
        // 上游 `AiProviderModelEditorUi(temperature = TranslationConstants.DEFAULT_TEMPERATURE.toString())`。
        editor.temperature = DEFAULT_TEMPERATURE_TEXT;
        state.editingModel = editor;
      });
      return;
    }
    if (kind === 'EditModel') {
      this.editModel(intent.textValue);
      return;
    }
    if (kind === 'DismissModelEditor') {
      this.mutate((state: AiProviderEditUiStateModel): void => {
        state.editingModel = undefined;
      });
      return;
    }
    if (kind === 'UpdateEditingModelName') {
      this.updateEditingModel((editor: AiProviderModelEditorUi): void => {
        editor.modelName = intent.textValue;
      });
      return;
    }
    if (kind === 'UpdateEditingModelId') {
      this.updateEditingModel((editor: AiProviderModelEditorUi): void => {
        editor.modelId = intent.textValue;
      });
      return;
    }
    if (kind === 'UpdateEditingContextWindow') {
      this.updateEditingModel((editor: AiProviderModelEditorUi): void => {
        editor.contextWindow = intent.textValue;
      });
      return;
    }
    if (kind === 'UpdateEditingMaxOutputTokens') {
      this.updateEditingModel((editor: AiProviderModelEditorUi): void => {
        editor.maxOutputTokens = intent.textValue;
      });
      return;
    }
    if (kind === 'UpdateEditingTemperature') {
      this.updateEditingModel((editor: AiProviderModelEditorUi): void => {
        editor.temperature = intent.textValue;
      });
      return;
    }
    if (kind === 'UpdateEditingReasoningLevel') {
      this.updateEditingModel((editor: AiProviderModelEditorUi): void => {
        editor.reasoningLevel = intent.textValue;
      });
      return;
    }
    if (kind === 'SaveEditingModel') {
      this.enqueue((): Promise<void> => this.saveEditingModel());
      return;
    }
    if (kind === 'TestConnection') {
      this.enqueue((): Promise<void> => this.testConnection());
      return;
    }
    if (kind === 'SaveProvider') {
      this.enqueue((): Promise<void> => this.saveProvider());
      return;
    }
    if (kind === 'SyncModels') {
      this.enqueue((): Promise<void> => this.syncModels());
      return;
    }
    if (kind === 'DeleteProvider') {
      this.enqueue((): Promise<void> => this.deleteProvider());
      return;
    }
    if (kind === 'DeleteModel') {
      this.enqueue((): Promise<void> => this.deleteModel(intent.textValue));
      return;
    }
    if (kind === 'RetryAfterLocalNetworkPermission') {
      // 上游从 `pendingLocalNetworkAction` 取回被打断的动作重放。鸿蒙没有本地网络权限，
      // 该动作永远不会被挂起，这里保持空实现（页面仍会派发，保持与上游同形）。
      return;
    }
  }

  /** 上游 `init` 的 `combine(observeProviders(), observeModels())` 首轮。 */
  private async loadAll(): Promise<void> {
    try {
      const providers: AiProviderProfile[] = await appContainer().aiProfileGateway.observeProviders();
      const models: AiModelProfile[] = await appContainer().aiProfileGateway.observeModels();
      this.applySnapshot(providers, models);
    } catch (error) {
      this.emit(aiProviderEditEffectShowMessage(this.errorText(error)));
    }
  }

  /** 保存/删除成功后重新取全量（上游是 Flow 自动推送，本地手动拉）。 */
  private async reloadModels(): Promise<void> {
    const providers: AiProviderProfile[] = await appContainer().aiProfileGateway.observeProviders();
    const models: AiModelProfile[] = await appContainer().aiProfileGateway.observeModels();
    this.applySnapshot(providers, models);
  }

  /**
   * 上游 `combine` 的 `_uiState.update { ... }` 块，逐行照抄。
   *
   * `initialized == true` 之后只更新 `providerModels`；否则把服务商字段一次性灌进去。
   */
  private applySnapshot(providers: AiProviderProfile[], models: AiModelProfile[]): void {
    this.mutate((state: AiProviderEditUiStateModel): void => {
      const providerId: string | undefined = state.providerId !== undefined ? state.providerId : this.initialProviderId;
      let provider: AiProviderProfile | undefined = undefined;
      if (providerId !== undefined) {
        for (let index = 0; index < providers.length; index++) {
          const candidate = providers[index];
          if (candidate.id === providerId) {
            provider = candidate;
            break;
          }
        }
      }
      const providerModels: AiProviderModelUi[] = [];
      for (let index = 0; index < models.length; index++) {
        const model = models[index];
        if (model.providerId !== providerId) {
          continue;
        }
        const params: AiGenerationParams = parseParams(model.defaultParamsJson);
        // 上游 `params.temperature ?: TranslationConstants.DEFAULT_TEMPERATURE`（0.7）。
        providerModels.push({
          modelProfileId: model.id,
          providerId: model.providerId,
          modelName: model.displayName,
          modelId: model.modelId,
          contextWindow: model.contextWindow,
          maxOutputTokens: model.maxOutputTokens,
          temperature: params.temperature !== undefined ? params.temperature : AI_DEFAULT_TEMPERATURE,
          reasoningLevel: toModelConfigLevel(params.reasoningLevel)
        });
      }
      if (state.initialized) {
        state.providerModels = providerModels;
        return;
      }
      state.providerId = provider !== undefined ? provider.id : state.providerId;
      state.providerName = provider !== undefined ? provider.name : state.providerName;
      state.protocol = provider !== undefined ? provider.protocol : state.protocol;
      state.baseUrl = provider !== undefined ? provider.baseUrl : '';
      state.modelsUrl = provider !== undefined && provider.modelsUrl !== undefined ? provider.modelsUrl : '';
      state.apiKey = provider !== undefined ? provider.apiKey : '';
      state.customHeaders = parseHeaderList(provider !== undefined ? provider.customHeadersJson : undefined);
      state.providerModels = providerModels;
      state.initialized = true;
    });
  }

  /** 上游 `applyProviderPreset(id)`。 */
  private applyProviderPreset(id: string): void {
    if (id.trim().length === 0) {
      this.mutate((state: AiProviderEditUiStateModel): void => {
        state.selectedProviderPresetId = '';
      });
      return;
    }
    const preset: AiProviderPreset | undefined = AiProviderEditViewModel.presetById(id);
    if (preset === undefined) {
      return;
    }
    this.mutate((state: AiProviderEditUiStateModel): void => {
      state.selectedProviderPresetId = preset.id;
      state.providerName = preset.name;
      state.protocol = preset.protocol;
      state.baseUrl = preset.baseUrl;
      state.modelsUrl = preset.modelsUrl;
      state.fetchedModels = [];
    });
  }

  /** 上游 `editModel(modelProfileId)`：把已存模型填进编辑弹层。 */
  private editModel(modelProfileId: string): void {
    const current = this.state;
    let model: AiProviderModelUi | undefined = undefined;
    for (let index = 0; index < current.providerModels.length; index++) {
      const candidate = current.providerModels[index];
      if (candidate.modelProfileId === modelProfileId) {
        model = candidate;
        break;
      }
    }
    if (model === undefined) {
      return;
    }
    // 闭包里 ArkTS 无法对 `model` 做类型收窄，先取出各字段。
    const profileId: string = model.modelProfileId;
    const modelName: string = model.modelName;
    const modelId: string = model.modelId;
    const contextWindow: number = model.contextWindow;
    const maxOutputTokens: number = model.maxOutputTokens;
    const temperature: number = model.temperature;
    const reasoningLevel: string = model.reasoningLevel;
    this.mutate((state: AiProviderEditUiStateModel): void => {
      state.editingModel = {
        modelProfileId: profileId,
        modelName: modelName,
        modelId: modelId,
        // 上游 `takeIf { value > 0 }?.toString().orEmpty()`：0 显示为空而不是 "0"。
        contextWindow: contextWindow > 0 ? `${contextWindow}` : '',
        maxOutputTokens: maxOutputTokens > 0 ? `${maxOutputTokens}` : '',
        temperature: `${temperature}`,
        reasoningLevel: reasoningLevel
      };
    });
  }

  /** 上游 `updateEditingModel { ... }`：弹层未打开时什么也不做。 */
  private updateEditingModel(update: (editor: AiProviderModelEditorUi) => void): void {
    const current = this.state;
    if (current.editingModel === undefined) {
      return;
    }
    this.mutate((state: AiProviderEditUiStateModel): void => {
      const editor = state.editingModel;
      if (editor === undefined) {
        return;
      }
      update(editor);
      state.editingModel = editor;
    });
  }

  /** 上游 `saveEditingModel()`：供应商还没落库时先存供应商拿 id，再存模型。 */
  private async saveEditingModel(): Promise<void> {
    const editor = this.state.editingModel;
    if (editor === undefined) {
      return;
    }
    this.mutate((state: AiProviderEditUiStateModel): void => {
      state.isSaving = true;
    });
    try {
      let providerId: string = this.state.providerId !== undefined ? this.state.providerId : '';
      if (providerId.length === 0) {
        const saved: AiProviderProfile = await this.saveProviderDraft();
        providerId = saved.id;
      }
      const model: AiModelProfile = await appContainer().aiProfileGateway.saveModel({
        modelProfileId: editor.modelProfileId,
        providerId: providerId,
        modelName: editor.modelName.trim(),
        modelId: editor.modelId.trim(),
        contextWindow: parseIntOr(editor.contextWindow, 0),
        maxOutputTokens: parseIntOr(editor.maxOutputTokens, 0),
        // 上游 `editor.temperature.toFloatOrNull() ?: TranslationConstants.DEFAULT_TEMPERATURE`（0.7）。
        temperature: parseFloatOr(editor.temperature, AI_DEFAULT_TEMPERATURE),
        reasoningLevel: editor.reasoningLevel
      });
      this.mutate((state: AiProviderEditUiStateModel): void => {
        state.editingModel = undefined;
        state.providerId = model.providerId;
      });
      this.emit(aiProviderEditEffectShowMessage('AI model saved'));
      await this.reloadModels();
    } catch (error) {
      this.emit(aiProviderEditEffectShowMessage(this.errorText(error, 'Failed to save AI model')));
    }
    this.mutate((state: AiProviderEditUiStateModel): void => {
      state.isSaving = false;
    });
  }

  /** 上游 `saveProvider()`：保存成功提示 + 返回上一页。 */
  private async saveProvider(): Promise<void> {
    this.mutate((state: AiProviderEditUiStateModel): void => {
      state.isSaving = true;
    });
    try {
      const provider: AiProviderProfile = await this.saveProviderDraft();
      this.mutate((state: AiProviderEditUiStateModel): void => {
        state.providerId = provider.id;
      });
      this.emit(aiProviderEditEffectShowMessage('AI provider saved'));
      this.emit(aiProviderEditEffectNavigateBack());
    } catch (error) {
      this.emit(aiProviderEditEffectShowMessage(this.errorText(error, 'Failed to save AI provider')));
    }
    this.mutate((state: AiProviderEditUiStateModel): void => {
      state.isSaving = false;
    });
  }

  /** 上游 `AiProviderEditUiState.toDraft()` → `aiProfileGateway.saveProvider(draft)`。 */
  private async saveProviderDraft(): Promise<AiProviderProfile> {
    const current = this.state;
    return await appContainer().aiProfileGateway.saveProvider({
      providerId: current.providerId,
      providerName: current.providerName,
      protocol: current.protocol,
      baseUrl: current.baseUrl,
      apiKey: current.apiKey,
      modelsUrl: current.modelsUrl,
      customHeaders: headersToMap(current.customHeaders)
    });
  }

  /** 上游 `testConnection()`：三种文案（无模型 / 有模型数 / 失败原因）。 */
  private async testConnection(): Promise<void> {
    const current = this.state;
    if (current.isTesting || current.isSaving || current.isFetchingModels) {
      return;
    }
    const config: AiProviderConfig = this.toProviderConfig(
      current.providerId !== undefined ? current.providerId : TEST_CONNECTION_ID);
    this.mutate((state: AiProviderEditUiStateModel): void => {
      state.isTesting = true;
    });
    try {
      const models: AiAvailableModel[] = await appContainer().aiTextGateway.fetchModels(config);
      if (models.length === 0) {
        this.emit(aiProviderEditEffectShowMessage(MESSAGE_TEST_NO_MODELS));
      } else {
        this.emit(aiProviderEditEffectShowMessage(
          `${MESSAGE_TEST_WITH_MODELS_PREFIX}${models.length}${MESSAGE_TEST_WITH_MODELS_SUFFIX}`));
      }
    } catch (error) {
      const message: string = this.errorText(error);
      this.emit(aiProviderEditEffectShowMessage(message.length === 0
        ? MESSAGE_TEST_FAILED : `${MESSAGE_TEST_FAILED}: ${message}`));
    }
    this.mutate((state: AiProviderEditUiStateModel): void => {
      state.isTesting = false;
    });
  }

  /**
   * 上游 `syncModels()`：先保存供应商，再拉模型并落库，最后把结果放进 `fetchedModels`。
   *
   * 两段失败文案不同：保存失败 `Failed to save AI provider`，
   * 保存成功但拉模型失败 `error.message ?: "AI provider saved, but failed to fetch models"`。
   */
  private async syncModels(): Promise<void> {
    this.mutate((state: AiProviderEditUiStateModel): void => {
      state.isSaving = true;
      state.isFetchingModels = true;
    });
    let provider: AiProviderProfile | undefined = undefined;
    try {
      provider = await this.saveProviderDraft();
    } catch (error) {
      this.emit(aiProviderEditEffectShowMessage(this.errorText(error, 'Failed to save AI provider')));
    }
    if (provider !== undefined) {
      this.mutate((state: AiProviderEditUiStateModel): void => {
        state.providerId = provider !== undefined ? provider.id : state.providerId;
      });
      try {
        const models: AiAvailableModel[] = await appContainer().aiTextGateway.fetchModels(
          this.toProviderConfig(provider.id));
        await appContainer().aiProfileGateway.importProviderModels(provider.id, models);
        this.applyFetchedModels(provider.id, models);
      } catch (error) {
        this.emit(aiProviderEditEffectShowMessage(
          this.errorText(error, 'AI provider saved, but failed to fetch models')));
      }
    }
    this.mutate((state: AiProviderEditUiStateModel): void => {
      state.isSaving = false;
      state.isFetchingModels = false;
    });
  }

  /** 上游 `applyFetchedModels(providerId, models)`。 */
  private applyFetchedModels(providerId: string, models: AiAvailableModel[]): void {
    const options: AiFetchedModelUi[] = [];
    for (let index = 0; index < models.length; index++) {
      const model = models[index];
      if (model === undefined) {
        continue;
      }
      options.push({
        id: model.id,
        name: model.name,
        contextWindow: model.contextWindow,
        maxOutputTokens: model.maxOutputTokens
      });
    }
    this.mutate((state: AiProviderEditUiStateModel): void => {
      state.providerId = providerId;
      state.fetchedModels = options;
    });
    const message: string = options.length === 0
      ? MESSAGE_NO_MODELS_FOUND
      : `${MESSAGE_FETCHED_MODELS_PREFIX}${options.length}${MESSAGE_FETCHED_MODELS_SUFFIX}`;
    this.emit(aiProviderEditEffectShowMessage(message));
  }

  /** 上游 `deleteProvider()`：删除后返回，且不回填旧状态。 */
  private async deleteProvider(): Promise<void> {
    const providerId: string | undefined = this.state.providerId;
    if (providerId === undefined || providerId.length === 0) {
      return;
    }
    try {
      await appContainer().aiProfileGateway.deleteProvider(providerId);
      this.emit(aiProviderEditEffectShowMessage('AI provider deleted'));
      this.emit(aiProviderEditEffectNavigateBackAfterDelete());
    } catch (error) {
      this.emit(aiProviderEditEffectShowMessage(this.errorText(error, 'Failed to delete AI provider')));
    }
  }

  /** 上游 `deleteModel(modelProfileId)`：删完关闭编辑弹层。 */
  private async deleteModel(modelProfileId: string): Promise<void> {
    try {
      await appContainer().aiProfileGateway.deleteModel(modelProfileId);
      this.mutate((state: AiProviderEditUiStateModel): void => {
        state.editingModel = undefined;
      });
      this.emit(aiProviderEditEffectShowMessage('AI model deleted'));
      await this.reloadModels();
    } catch (error) {
      this.emit(aiProviderEditEffectShowMessage(this.errorText(error, 'Failed to delete AI model')));
    }
  }

  /** 上游 `toProviderConfig(id)`：测试连接与拉模型列表共用的请求形状。 */
  private toProviderConfig(id: string): AiProviderConfig {
    const current = this.state;
    const headers: Record<string, string> = {};
    const config: AiProviderConfig = {
      id: id,
      name: current.providerName,
      protocol: current.protocol,
      baseUrl: current.baseUrl,
      apiKey: current.apiKey,
      modelsUrl: current.modelsUrl.trim().length > 0 ? current.modelsUrl : undefined,
      headers: headers,
      chatPath: DEFAULT_CHAT_PATH,
      responsesPath: DEFAULT_RESPONSES_PATH,
      messagesPath: DEFAULT_MESSAGES_PATH,
      modelsPath: undefined,
      customHeaders: headersToMap(current.customHeaders)
    };
    return config;
  }

  /** 上游 `error.message ?: fallback`。 */
  private errorText(error: Object, fallback: string = ''): string {
    if (error instanceof Error) {
      const message: string = error.message;
      return message.length > 0 ? message : fallback;
    }
    const text: string = String(error);
    return text.length > 0 ? text : fallback;
  }

  private mutate(change: (state: AiProviderEditUiStateModel) => void): void {
    if (this.disposed) {
      return;
    }
    const next: AiProviderEditUiStateModel = this.state.clone();
    change(next);
    this.state = next;
    const sink = this.stateSink;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
  }

  private snapshot(): AiProviderEditUiState {
    return this.state.clone();
  }

  private emit(effect: AiProviderEditEffect): void {
    const sink = this.effectSink;
    if (sink !== undefined) {
      sink(effect);
    }
  }

  /** 异步动作串行链：前一个失败不阻断后一个，但失败原因要报出去。 */
  private enqueue(task: () => Promise<void>): void {
    this.chain = this.chain.then(task).catch((error: Object): void => {
      this.emit(aiProviderEditEffectShowMessage(this.errorText(error)));
    });
  }
}
