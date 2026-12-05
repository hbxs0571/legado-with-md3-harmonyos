/**
 * 章节摘要配置页状态容器。
 *
 * 逐项对齐上游 `ui/config/ai/summary/AiSummaryConfigViewModel.kt`（107 行，全文）：
 *   - `init` 读一次 `SUMMARIZE_CHAPTER` 预设，把提示词 / 温度 / 最大输出写进状态，
 *     读失败时回落到内置默认值并提示「使用默认参数」；
 *   - 八个 Intent 里七个只改内存状态（含对话框里的草稿），只有 `Save` 走网关；
 *   - `Save` 成功后用**保存后的值**回填状态（上游 `savedConfig.promptTemplate` 等），
 *     再连发「已保存」与「返回」两个 Effect。
 *
 * 本地与上游的两处形态差异（都是平台差异，不是简化）：
 *   1. 上游 `state.activeDialog` 是密封接口，本地用 `kind` 判别字段承载；
 *   2. 上游 `appCtx.getString(R.string.xxx)`，本地直接写中文文案（与其余容器一致）。
 */

import {
  AiSummaryConfigDialog,
  AiSummaryConfigEffect,
  AiSummaryConfigIntent,
  AiSummaryConfigUiState,
  aiSummaryConfigDialogEditPrompt,
  aiSummaryConfigEffectNavigateBack,
  aiSummaryConfigEffectShowMessage,
  emptyAiSummaryConfigUiState
} from '../domain/contract/AiSummaryConfigContract';
import { AiProfileGateway } from '../domain/gateway/AiProfileGateway';
import { AiTaskPresetConfig } from '../ai/AiProfileRepository';
import { AI_PROMPT_DEFAULT_CHAPTER_SUMMARY, AI_TASK_SUMMARIZE_CHAPTER } from '../model/AiGeneration';
import { DEFAULT_TEMPERATURE } from '../domain/model/TranslationConstants';
import { AppLog } from '../lib/AppLog';

/** 上游 `R.string.ai_config_saved_success`。 */
const SAVED_TEXT = '章节摘要配置已保存';
/** 上游 `R.string.ai_config_save_failed`。 */
const SAVE_FAILED_TEXT = '保存配置失败';
/** 上游 `R.string.ai_prompt_reset_success`。 */
const RESET_TEXT = '提示词已恢复默认';
/** 上游 `"加载章节摘要配置失败: ..."` 的前半段。 */
const LOAD_FAILED_PREFIX = '加载章节摘要配置失败';

/** 状态的本地可变实现（`AiSummaryConfigUiState` 的字段全部可写，供容器内部更新）。 */
export class AiSummaryConfigUiStateModel implements AiSummaryConfigUiState {
  loading: boolean = true;
  promptTemplate: string = AI_PROMPT_DEFAULT_CHAPTER_SUMMARY;
  temperature: number = DEFAULT_TEMPERATURE;
  maxOutputTokens: number = 0;
  defaultPrompt: string = AI_PROMPT_DEFAULT_CHAPTER_SUMMARY;
  initialized: boolean = false;
  activeDialog: AiSummaryConfigDialog | undefined = undefined;

  constructor(source?: AiSummaryConfigUiState) {
    if (source !== undefined) {
      this.loading = source.loading;
      this.promptTemplate = source.promptTemplate;
      this.temperature = source.temperature;
      this.maxOutputTokens = source.maxOutputTokens;
      this.defaultPrompt = source.defaultPrompt;
      this.initialized = source.initialized;
      this.activeDialog = source.activeDialog === undefined ? undefined : copyDialog(source.activeDialog);
    }
  }
}

export type AiSummaryConfigStateSink = (state: AiSummaryConfigUiState) => void;
export type AiSummaryConfigEffectSink = (effect: AiSummaryConfigEffect) => void;

export class AiSummaryConfigViewModel {
  private gateway: AiProfileGateway;
  private state: AiSummaryConfigUiStateModel = new AiSummaryConfigUiStateModel(emptyAiSummaryConfigUiState());
  private stateSink: AiSummaryConfigStateSink | undefined = undefined;
  private effectSink: AiSummaryConfigEffectSink | undefined = undefined;
  private disposed: boolean = false;
  private initialized: boolean = false;
  private taskChain: Promise<void> = Promise.resolve();

  constructor(gateway: AiProfileGateway) {
    this.gateway = gateway;
  }

  /** 绑状态出口；立刻回灌一次当前快照，对齐上游 `StateFlow` 的「订阅即得当前值」。 */
  bindStateSink(sink: AiSummaryConfigStateSink): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: AiSummaryConfigEffectSink): void {
    this.effectSink = sink;
  }

  currentState(): AiSummaryConfigUiState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.effectSink = undefined;
  }

  /** 上游 `init { viewModelScope.launch { runCatching { getTaskPreset(...) } } }`。 */
  initialize(): void {
    if (this.initialized || this.disposed) {
      return;
    }
    this.initialized = true;
    this.enqueue(async () => {
      await this.load();
    });
  }

  onIntent(intent: AiSummaryConfigIntent): void {
    if (this.disposed) {
      return;
    }
    this.enqueue(async () => {
      await this.applyIntent(intent);
    });
  }

  private async applyIntent(intent: AiSummaryConfigIntent): Promise<void> {
    if (this.disposed) {
      return;
    }
    if (intent.kind === 'UpdatePrompt') {
      // 上游 `it.copy(promptTemplate = intent.prompt, activeDialog = null)`：确认后同时关面板。
      this.state.promptTemplate = intent.textValue;
      this.state.activeDialog = undefined;
      this.notifyState();
      return;
    }
    if (intent.kind === 'OpenPromptDialog') {
      this.state.activeDialog = aiSummaryConfigDialogEditPrompt(intent.textValue);
      this.notifyState();
      return;
    }
    if (intent.kind === 'UpdateDialogPrompt') {
      const current = this.state.activeDialog;
      // 上游 `as? EditPrompt`：不是编辑态就什么也不做。
      if (current !== undefined && current.kind === 'EditPrompt') {
        this.state.activeDialog = aiSummaryConfigDialogEditPrompt(intent.textValue);
        this.notifyState();
      }
      return;
    }
    if (intent.kind === 'CloseDialog') {
      this.state.activeDialog = undefined;
      this.notifyState();
      return;
    }
    if (intent.kind === 'UpdateTemperature') {
      this.state.temperature = intent.numberValue;
      this.notifyState();
      return;
    }
    if (intent.kind === 'UpdateMaxOutputTokens') {
      this.state.maxOutputTokens = intent.numberValue;
      this.notifyState();
      return;
    }
    if (intent.kind === 'ResetPrompt') {
      this.state.promptTemplate = AI_PROMPT_DEFAULT_CHAPTER_SUMMARY;
      this.notifyState();
      this.emit(aiSummaryConfigEffectShowMessage(RESET_TEXT));
      return;
    }
    if (intent.kind === 'Save') {
      await this.save();
    }
  }

  /** 上游 `init` 的 `runCatching` 体：失败也写默认值，只额外发一条提示。 */
  private async load(): Promise<void> {
    try {
      const config: AiTaskPresetConfig | undefined =
        await this.gateway.getTaskPreset(AI_TASK_SUMMARIZE_CHAPTER);
      if (this.disposed) {
        return;
      }
      this.state.loading = false;
      this.state.promptTemplate =
        config === undefined ? AI_PROMPT_DEFAULT_CHAPTER_SUMMARY : config.promptTemplate;
      this.state.temperature = readTemperature(config);
      this.state.maxOutputTokens = readMaxOutputTokens(config);
      this.state.defaultPrompt = AI_PROMPT_DEFAULT_CHAPTER_SUMMARY;
      this.state.initialized = true;
      this.notifyState();
    } catch (error) {
      if (this.disposed) {
        return;
      }
      const message = errorMessageOf(error);
      AppLog.put(`加载章节摘要配置失败：${message}`, error);
      // 上游 onFailure 分支：六个字段与成功分支的「无配置」情形一致，只多一条 Effect。
      this.state.loading = false;
      this.state.promptTemplate = AI_PROMPT_DEFAULT_CHAPTER_SUMMARY;
      this.state.temperature = DEFAULT_TEMPERATURE;
      this.state.maxOutputTokens = 0;
      this.state.defaultPrompt = AI_PROMPT_DEFAULT_CHAPTER_SUMMARY;
      this.state.initialized = true;
      this.notifyState();
      this.emit(aiSummaryConfigEffectShowMessage(
        `${LOAD_FAILED_PREFIX}: ${message.length > 0 ? message : '使用默认参数'}`
      ));
    }
  }

  /** 上游 `save()`：写盘 → 用返回值回填 → 连发两个 Effect。 */
  private async save(): Promise<void> {
    try {
      const saved: AiTaskPresetConfig = await this.gateway.saveTaskPreset(
        AI_TASK_SUMMARIZE_CHAPTER,
        this.state.promptTemplate,
        this.state.temperature,
        this.state.maxOutputTokens
      );
      if (this.disposed) {
        return;
      }
      this.state.promptTemplate = saved.promptTemplate;
      this.state.temperature = readTemperature(saved);
      this.state.maxOutputTokens = readMaxOutputTokens(saved);
      this.notifyState();
      this.emit(aiSummaryConfigEffectShowMessage(SAVED_TEXT));
      this.emit(aiSummaryConfigEffectNavigateBack());
    } catch (error) {
      if (this.disposed) {
        return;
      }
      const message = errorMessageOf(error);
      AppLog.put(`保存章节摘要配置失败：${message}`, error);
      this.emit(aiSummaryConfigEffectShowMessage(message.length > 0 ? message : SAVE_FAILED_TEXT));
    }
  }

  /** 逐字段重建快照（ArkTS 不能对 interface 做对象展开）。 */
  private snapshot(): AiSummaryConfigUiState {
    const source = this.state;
    return {
      loading: source.loading,
      promptTemplate: source.promptTemplate,
      temperature: source.temperature,
      maxOutputTokens: source.maxOutputTokens,
      defaultPrompt: source.defaultPrompt,
      initialized: source.initialized,
      activeDialog: source.activeDialog === undefined ? undefined : copyDialog(source.activeDialog)
    };
  }

  private notifyState(): void {
    if (this.stateSink !== undefined) {
      this.stateSink(this.snapshot());
    }
  }

  private emit(effect: AiSummaryConfigEffect): void {
    if (this.effectSink !== undefined) {
      this.effectSink(effect);
    }
  }

  /** 串行化，避免两个 Intent 并发改同一份状态。 */
  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain.then(task).catch((error: Error) => {
      AppLog.put(`章节摘要配置容器任务失败：${error.message}`, error);
    });
  }
}

function copyDialog(source: AiSummaryConfigDialog): AiSummaryConfigDialog {
  return aiSummaryConfigDialogEditPrompt(source.currentPrompt);
}

/** 上游 `config?.params?.temperature ?: TranslationConstants.DEFAULT_TEMPERATURE`。 */
function readTemperature(config: AiTaskPresetConfig | undefined): number {
  if (config === undefined) {
    return DEFAULT_TEMPERATURE;
  }
  const value = config.params.temperature;
  return value === undefined ? DEFAULT_TEMPERATURE : value;
}

/** 上游 `config?.params?.maxOutputTokens ?: 0`。 */
function readMaxOutputTokens(config: AiTaskPresetConfig | undefined): number {
  if (config === undefined) {
    return 0;
  }
  const value = config.params.maxOutputTokens;
  return value === undefined ? 0 : value;
}

function errorMessageOf(error: Object): string {
  if (error instanceof Error) {
    return error.message;
  }
  return String(error);
}
