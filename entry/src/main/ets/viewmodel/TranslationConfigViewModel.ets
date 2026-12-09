/**
 * 翻译设置页状态容器。逐项对齐上游 `ui/config/translation/TranslationConfigViewModel.kt`（全文）。
 *
 * 上游三件套：
 * - `_uiState = MutableStateFlow(TranslationConfigUiState(settings = settingsGateway.currentSettings))`
 * - `init { viewModelScope.launch { settingsGateway.settings.collect { settings -> _uiState.update { it.copy(settings = settings) } } } }`
 * - `onIntent(intent)`：`settingsGateway.update { settings -> when (intent) { SetProvider -> copy(provider = value);
 *   SetTargetLanguage -> copy(targetLanguage = value); SetMaxCharsPerChunk -> copy(maxCharsPerChunk = value) } }`
 *
 * 本地差异（都有实证，不是取近似）：
 *   ① 上游 `settings` 是 `Flow`，本地网关只有一次性 `Promise`（见
 *      `domain/gateway/TranslationSettingsGateway.ets`）。「持续回读」用
 *      `initialize(context)` 读一次 + 每次 Intent 写回后重新同步表达，语义等价：
 *      本页是这些设置的唯一写者，页面存活期间不会有外部改动。
 *   ② 上游 `viewModelScope.launch` 的取消由 ViewModel 生命周期负责；本地容器没有协程作用域，
 *      用 `disposed` 标志 + 串行 `taskChain`（与 `LabConfigViewModel.ets` 同一范式）保证
 *      销毁后不再推状态、两次改动不交叉写盘。
 *   ③ 上游 `TranslationConfigEffect` 是**空接口**，本容器不发 Effect；`onNavigateToAi` 是
 *      Screen 的独立参数（不是 Effect），由宿主页面回调承担。
 */
import { appContainer } from '../di/AppContainer';
import { AppLog } from '../lib/AppLog';
import {
  TranslationConfigIntent,
  TranslationConfigUiState,
  emptyTranslationConfigUiState
} from '../domain/contract/TranslationConfigContract';
import {
  defaultTranslationSettings
} from '../data/repository/TranslationSettingsRepository';
import { TranslationSettings } from '../domain/model/settings/TranslationSettings';

export class TranslationConfigViewModel {
  private state: TranslationConfigUiState;
  private notifyState: ((state: TranslationConfigUiState) => void) | undefined = undefined;
  private context: Context | undefined = undefined;
  private disposed: boolean = false;
  /** `initialize` 是否已跑过（宿主每次发 Intent 都会调它拿 context）。 */
  private initialized: boolean = false;
  /** 串行化异步动作，避免滑块的连续拖动交叉写盘。 */
  private taskChain: Promise<void> = Promise.resolve();

  constructor() {
    this.state = emptyTranslationConfigUiState();
    // 上游 `_uiState` 初值直接读 `settingsGateway.currentSettings`，本地同样在构造时同步取。
    this.state.settings = this.currentSettingsSnapshot();
  }

  bindStateSink(sink: (state: TranslationConfigUiState) => void): void {
    this.notifyState = sink;
    sink(this.snapshot());
  }

  currentState(): TranslationConfigUiState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    this.notifyState = undefined;
    this.context = undefined;
  }

  /** 上游 `init` 里的 `settings.collect`：进页面时把落盘值读进状态。幂等。 */
  initialize(context: Context): void {
    this.context = context;
    if (this.initialized) {
      return;
    }
    this.initialized = true;
    this.enqueue((): Promise<void> => this.reload());
  }

  /** 上游 `onIntent` 三分支，全部走 `settingsGateway.update`。 */
  onIntent(intent: TranslationConfigIntent): void {
    if (this.disposed) {
      return;
    }
    this.enqueue((): Promise<void> => this.applyIntent(intent));
  }

  private async applyIntent(intent: TranslationConfigIntent): Promise<void> {
    const gateway = appContainer().translationSettingsGateway;
    try {
      await gateway.update((settings: TranslationSettings): TranslationSettings => {
        const next: TranslationSettings = {
          provider: settings.provider,
          targetLanguage: settings.targetLanguage,
          maxCharsPerChunk: settings.maxCharsPerChunk,
          concurrentChunks: settings.concurrentChunks,
          retryCount: settings.retryCount
        };
        if (intent.kind === 'SetProvider') {
          next.provider = intent.textValue;
        } else if (intent.kind === 'SetTargetLanguage') {
          next.targetLanguage = intent.textValue;
        } else if (intent.kind === 'SetMaxCharsPerChunk') {
          next.maxCharsPerChunk = intent.numberValue;
        }
        return next;
      });
    } catch (error) {
      AppLog.put(`翻译设置保存失败\n${error instanceof Error ? error.message : String(error)}`,
        error instanceof Error ? error : undefined);
      return;
    }
    if (this.disposed) {
      return;
    }
    this.mutate((next: TranslationConfigUiState): void => {
      next.settings = this.currentSettingsSnapshot();
    });
  }

  /** 上游 `settings.collect { _uiState.update { it.copy(settings = it) } }` 的一次性等价物。 */
  private async reload(): Promise<void> {
    const context = this.context;
    if (context === undefined) {
      return;
    }
    try {
      await appContainer().translationSettingsGateway.settings;
    } catch (error) {
      AppLog.put(`翻译设置读取失败\n${error instanceof Error ? error.message : String(error)}`,
        error instanceof Error ? error : undefined);
    }
    if (this.disposed) {
      return;
    }
    this.mutate((next: TranslationConfigUiState): void => {
      next.settings = this.currentSettingsSnapshot();
    });
  }

  /** 网关的同步当前值，补成五字段齐全的形状（上游 `TranslationSettings` 全字段有默认值）。 */
  private currentSettingsSnapshot(): TranslationSettings {
    const settings = appContainer().translationSettingsGateway.currentSettings;
    const defaults = defaultTranslationSettings();
    return {
      provider: settings.provider ?? defaults.provider,
      targetLanguage: settings.targetLanguage ?? defaults.targetLanguage,
      maxCharsPerChunk: settings.maxCharsPerChunk ?? defaults.maxCharsPerChunk,
      concurrentChunks: settings.concurrentChunks ?? defaults.concurrentChunks,
      retryCount: settings.retryCount ?? defaults.retryCount
    };
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain.then(task).catch((error: Error): void => {
      AppLog.put(`翻译设置页动作失败\n${error.message}`, error);
    });
  }

  private snapshot(): TranslationConfigUiState {
    const settings = this.state.settings;
    return {
      settings: {
        provider: settings.provider,
        targetLanguage: settings.targetLanguage,
        maxCharsPerChunk: settings.maxCharsPerChunk,
        concurrentChunks: settings.concurrentChunks,
        retryCount: settings.retryCount
      }
    };
  }

  private mutate(change: (state: TranslationConfigUiState) => void): void {
    const next = this.snapshot();
    change(next);
    this.state = next;
    const sink = this.notifyState;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
  }
}
