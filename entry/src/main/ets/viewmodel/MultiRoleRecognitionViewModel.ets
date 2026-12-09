/**
 * 多角色识别页状态容器。逐项对齐上游
 * `ui/book/readaloud/cast/MultiRoleRecognitionViewModel.kt`（96 行，全文）。
 *
 * 上游 `init { execute { ... } }` 读配置 + 生成预览；本地换成幂等的 `initialize(context)`，
 * 因为鸿蒙侧的 `Context` 只能由宿主传入（ArkTS 没有全局 Application 上下文）。
 * 其余逐条对应：
 * - `onIntent(SetSymbol(field, value))` → `save(config.with(field, value))`
 * - `onIntent(Reset)` → `save(CastSyntaxStore.Config())`
 * - `save(config)`：`CastSyntaxStore.save(config)` 返回 `NONE` 才刷新 `config`/`preview`，
 *   否则只回填错误文案、配置保持原值。
 *
 * 读写仍然收口在 `CastSyntaxStore`（UI 不碰 preferences），与上游同一道护栏。
 */
import { CastSyntaxConfig, CastSyntaxStore, CastSyntaxValidationError, defaultCastSyntaxConfig, withCastSymbol } from '../data/repository/CastSyntaxStore';
import {
  CastSymbolField,
  MultiRoleRecognitionEffect,
  MultiRoleRecognitionIntent,
  MultiRoleRecognitionUiState,
  castErrorText,
  emptyMultiRoleRecognitionUiState,
  multiRoleEffectRejected,
  multiRoleEffectSaved
} from '../domain/contract/MultiRoleRecognitionContract';

export class MultiRoleRecognitionViewModel {
  private state: MultiRoleRecognitionUiState = emptyMultiRoleRecognitionUiState();
  private notifyState: ((state: MultiRoleRecognitionUiState) => void) | undefined = undefined;
  private notifyEffect: ((effect: MultiRoleRecognitionEffect) => void) | undefined = undefined;
  private context: Context | undefined = undefined;
  private disposed: boolean = false;
  private initialized: boolean = false;
  private taskChain: Promise<void> = Promise.resolve();

  bindStateSink(sink: (state: MultiRoleRecognitionUiState) => void): void {
    this.notifyState = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: MultiRoleRecognitionEffect) => void): void {
    this.notifyEffect = sink;
  }

  currentState(): MultiRoleRecognitionUiState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    this.notifyState = undefined;
    this.notifyEffect = undefined;
  }

  /** 上游 `init { execute { config + preview } }`。幂等。 */
  initialize(context: Context): void {
    if (this.initialized) {
      return;
    }
    this.initialized = true;
    this.context = context;
    this.enqueue((): Promise<void> => this.reload());
  }

  onIntent(intent: MultiRoleRecognitionIntent): void {
    if (this.disposed) {
      return;
    }
    this.enqueue((): Promise<void> => this.applyIntent(intent));
  }

  private async applyIntent(intent: MultiRoleRecognitionIntent): Promise<void> {
    if (intent.kind === 'SetSymbol') {
      // 上游 `save(_uiState.value.config.with(intent.field, intent.value))`。
      await this.save(withCastSymbol(this.state.config, intent.field, intent.value));
    } else if (intent.kind === 'Reset') {
      // 上游 `save(CastSyntaxStore.Config())`。
      await this.save(defaultCastSyntaxConfig());
    }
  }

  private async reload(): Promise<void> {
    const context = this.context;
    if (context === undefined) {
      return;
    }
    const config: CastSyntaxConfig = await CastSyntaxStore.config(context);
    this.mutate((state: MultiRoleRecognitionUiState): void => {
      state.config = config;
      state.preview = CastSyntaxStore.preview(config);
    });
  }

  /** 上游 `save(config)`：合法才刷新状态，非法只回填错误。 */
  private async save(config: CastSyntaxConfig): Promise<void> {
    const context = this.context;
    if (context === undefined) {
      return;
    }
    const error: CastSyntaxValidationError = await CastSyntaxStore.save(context, config);
    if (this.disposed) {
      return;
    }
    if (error === 'none') {
      const saved: CastSyntaxConfig = await CastSyntaxStore.config(context);
      if (this.disposed) {
        return;
      }
      this.mutate((state: MultiRoleRecognitionUiState): void => {
        state.config = saved;
        state.preview = CastSyntaxStore.preview(saved);
        state.errorText = '';
      });
      this.emit(multiRoleEffectSaved());
      return;
    }
    // 上游 `_uiState.update { it.copy(errorRes = error.stringRes()) }` —— config 不动。
    const message = castErrorText(error);
    this.mutate((state: MultiRoleRecognitionUiState): void => {
      state.errorText = message;
    });
    this.emit(multiRoleEffectRejected(message));
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain.then(task).catch((error: Error): void => {
      console.error(`[MultiRoleRecognition] 动作失败：${error.message}`);
    });
  }

  private snapshot(): MultiRoleRecognitionUiState {
    const config = this.state.config;
    return {
      config: {
        markStart: config.markStart,
        markEnd: config.markEnd,
        poolStart: config.poolStart,
        poolEnd: config.poolEnd
      },
      preview: this.state.preview,
      errorText: this.state.errorText
    };
  }

  private mutate(change: (state: MultiRoleRecognitionUiState) => void): void {
    const next: MultiRoleRecognitionUiState = this.snapshot();
    change(next);
    this.state = next;
    const sink = this.notifyState;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
  }

  private emit(effect: MultiRoleRecognitionEffect): void {
    const sink = this.notifyEffect;
    if (sink !== undefined) {
      sink(effect);
    }
  }
}

/** 供页面把字符串位名转成契约里的字段（`UiInput` 回调给的是字符串）。 */
export function castSymbolFieldOf(name: string): CastSymbolField {
  if (name === 'markEnd') {
    return 'markEnd';
  }
  if (name === 'poolStart') {
    return 'poolStart';
  }
  if (name === 'poolEnd') {
    return 'poolEnd';
  }
  return 'markStart';
}
