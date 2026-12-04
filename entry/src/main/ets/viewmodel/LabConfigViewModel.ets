/**
 * 实验室设置页状态容器。逐项对齐上游 `ui/config/labConfig/LabConfigViewModel.kt`（53 行，全文）。
 *
 * 上游三件套：
 * - `_uiState = MutableStateFlow(LabConfigUiState(settings = settingsGateway.currentSettings,
 *   pageEstimateDiagnosticCount = LocalPageEstimateMetrics.size()))`
 * - `init { viewModelScope.launch { settingsGateway.settings.collect { _uiState.update { it.copy(settings = it) } } } }`
 * - `onIntent(intent)`：`ExportPageEstimateDiagnostics` 直接发 Effect（不写盘），其余
 *   `settingsGateway.update { settings -> when (intent) { SetEnabled -> copy(enabled = value);
 *   SetEInkDisplay -> copy(eInkDisplay = value); ExportPageEstimateDiagnostics -> settings } }`
 *
 * 本地差异（都有实证，不是取近似）：
 *   ① 上游 `settings` 是 `Flow`，本地网关只有一次性 `Promise`（见
 *      `domain/gateway/LabSettingsGateway.ets` 的转换约定）。所以「持续回读」用
 *      `initialize(context)` 读一次 + 每次 Intent 写回后重新同步表达，语义等价：
 *      本页是这些设置的唯一写者，页面存活期间不会有外部改动。
 *   ② 上游 `viewModelScope.launch` 的取消由 ViewModel 生命周期负责；本地容器没有协程作用域，
 *      用 `disposed` 标志 + 串行 `taskChain`（与 `AboutViewModel.ets` 同一范式）保证
 *      销毁后不再推状态、两次点击不交叉。
 *   ③ 上游 `LabConfigEffect.SharePageEstimateDiagnostics(text)` 由 RouteScreen 转成
 *      `Intent.ACTION_SEND` + `createChooser`。本地由宿主（`pages/Index.ets`）接 Effect 后
 *      调 `lib/SystemShare.ets` 的 `sharePlainText`——鸿蒙对等物，见该文件头注释。
 */
import { appContainer } from '../di/AppContainer';
import { AppLog } from '../lib/AppLog';
import {
  LabConfigEffect,
  LabConfigIntent,
  LabConfigUiState,
  emptyLabConfigUiState,
  labConfigEffectSharePageEstimateDiagnostics
} from '../domain/contract/LabConfigContract';
import { LabSettings } from '../domain/model/settings/LabSettings';
import { LocalPageEstimateMetrics } from '../reader/PageEstimateMetrics';

export class LabConfigViewModel {
  private state: LabConfigUiState;
  private notifyState: ((state: LabConfigUiState) => void) | undefined = undefined;
  private notifyEffect: ((effect: LabConfigEffect) => void) | undefined = undefined;
  private context: Context | undefined = undefined;
  private disposed: boolean = false;
  /** `initialize` 是否已跑过（宿主每次发 Intent 都会调它拿 context）。 */
  private initialized: boolean = false;
  /** 串行化异步动作，避免两次开关快速点击交叉写盘。 */
  private taskChain: Promise<void> = Promise.resolve();

  constructor() {
    this.state = emptyLabConfigUiState();
    // 上游 `_uiState` 初值直接读 `settingsGateway.currentSettings` 与
    // `LocalPageEstimateMetrics.size()`，本地同样在构造时同步取。
    this.state.settings = this.currentSettingsSnapshot();
    this.state.pageEstimateDiagnosticCount = LocalPageEstimateMetrics.size();
  }

  bindStateSink(sink: (state: LabConfigUiState) => void): void {
    this.notifyState = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: LabConfigEffect) => void): void {
    this.notifyEffect = sink;
  }

  currentState(): LabConfigUiState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    this.notifyState = undefined;
    this.notifyEffect = undefined;
    this.context = undefined;
  }

  /**
   * 上游 `init` 里的 `settings.collect`：进页面时把落盘值读进状态。
   *
   * 同时刷新诊断条数——上游 `pageEstimateDiagnosticCount` 只在 ViewModel 构造时取一次，
   * 但本地进页面是「从设置列表进、返回再进」的路径，构造时可能早于阅读器记录诊断，
   * 所以在进页面这个时点重取一次，语义是「展示当前实际条数」，与上游展示的是同一个量。
   *
   * 幂等：宿主每次发 Intent 前都会调一次（拿 context），只有首次真正读盘，
   * 否则「读盘」会排在「写盘」前面把刚写的值再读一遍，白白多一轮。
   */
  initialize(context: Context): void {
    this.context = context;
    if (this.initialized) {
      return;
    }
    this.initialized = true;
    this.enqueue((): Promise<void> => this.reload());
  }

  /** 上游 `onIntent` 三分支。 */
  onIntent(intent: LabConfigIntent): void {
    if (this.disposed) {
      return;
    }
    if (intent.kind === 'ExportPageEstimateDiagnostics') {
      // 上游这一支直接发 Effect，不经过 `settingsGateway.update`。
      this.emit(labConfigEffectSharePageEstimateDiagnostics(LocalPageEstimateMetrics.export()));
      return;
    }
    this.enqueue((): Promise<void> => this.applySwitch(intent));
  }

  /** 上游 `settingsGateway.update { settings -> settings.copy(...) }` 的两个开关分支。 */
  private async applySwitch(intent: LabConfigIntent): Promise<void> {
    const gateway = appContainer().labSettingsGateway;
    try {
      await gateway.update((settings: LabSettings): LabSettings => {
        const next: LabSettings = {
          enabled: settings.enabled === true,
          eInkDisplay: settings.eInkDisplay === true,
          eyeProtection: settings.eyeProtection === true
        };
        if (intent.kind === 'SetEnabled') {
          next.enabled = intent.value;
        } else if (intent.kind === 'SetEInkDisplay') {
          next.eInkDisplay = intent.value;
        }
        return next;
      });
    } catch (error) {
      AppLog.put(`实验室设置保存失败\n${error instanceof Error ? error.message : String(error)}`,
        error instanceof Error ? error : undefined);
      this.emitToast('实验室设置保存失败');
      return;
    }
    this.mutate((next: LabConfigUiState): void => {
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
      await appContainer().labSettingsGateway.settings;
    } catch (error) {
      AppLog.put(`实验室设置读取失败\n${error instanceof Error ? error.message : String(error)}`,
        error instanceof Error ? error : undefined);
    }
    if (this.disposed) {
      return;
    }
    this.mutate((next: LabConfigUiState): void => {
      next.settings = this.currentSettingsSnapshot();
      next.pageEstimateDiagnosticCount = LocalPageEstimateMetrics.size();
    });
  }

  /** 网关的同步当前值，补成三字段齐全的形状（上游 `LabSettings` 全字段有默认值）。 */
  private currentSettingsSnapshot(): LabSettings {
    const settings = appContainer().labSettingsGateway.currentSettings;
    return {
      enabled: settings.enabled === true,
      eInkDisplay: settings.eInkDisplay === true,
      eyeProtection: settings.eyeProtection === true
    };
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain.then(task).catch((error: Error): void => {
      AppLog.put(`实验室页动作失败\n${error.message}`, error);
    });
  }

  private emit(effect: LabConfigEffect): void {
    const sink = this.notifyEffect;
    if (sink !== undefined) {
      sink(effect);
    }
  }

  /** 上游页面的失败提示走 `toastOnUi`；契约里没有对应 Effect，用日志 + 状态回读表达。 */
  private emitToast(message: string): void {
    AppLog.put(message);
  }

  private snapshot(): LabConfigUiState {
    return {
      settings: {
        enabled: this.state.settings.enabled === true,
        eInkDisplay: this.state.settings.eInkDisplay === true,
        eyeProtection: this.state.settings.eyeProtection === true
      },
      pageEstimateDiagnosticCount: this.state.pageEstimateDiagnosticCount
    };
  }

  private mutate(change: (state: LabConfigUiState) => void): void {
    const next = this.snapshot();
    change(next);
    this.state = next;
    const sink = this.notifyState;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
  }
}
