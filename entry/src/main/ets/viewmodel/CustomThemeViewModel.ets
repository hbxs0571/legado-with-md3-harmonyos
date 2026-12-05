/**
 * 自定义主题（深度个性化）页状态容器。逐项对齐上游
 * `ui/config/customTheme/CustomThemeViewModel.kt`（118 行，全文）。
 *
 * 上游结构：
 * - `init` 收集 `themeSettingsGateway.settings`，每次变化都 `settings.toUiState(activePicker)` 整份重算，
 *   `activePicker` 从旧状态里带过来（所以改一个颜色不会把已打开的取色面板关掉）；
 * - 7 支 intent：四个直接 `update { copy(...) }` 写网关，`OpenPicker`/`DismissPicker` 只动本地状态，
 *   `ColorSelected` 按 `activePicker` 分派到 12 个色槽或两个种子色；
 * - `update(transform)` 里 `runCatching { gateway.update(transform) }` 失败发
 *   `SettingsUpdateFailed(message)`。
 *
 * 本地与上游的差异（都写在对应方法注释里）：
 * - 上游是 `StateFlow` + `collect`，本地没有 Flow，改成「写完网关后重读一次 `currentSettings` 刷状态」；
 *   由于网关 `update` 是「读-改-写」的同步快照语义，重读拿到的一定是刚写进去的值。
 * - 上游 `ApplyLegacyPrimarySeed` 的消费方是 `ThemeStore.editTheme(...).primaryColor(...)`，
 *   本地对应 `pages/Index.ets` 的 `saveCustomTheme` 重算整份配色，所以容器只把颜色原样发出去。
 */
import { CustomThemePicker, CustomThemeUiState, CustomThemeColorSlot, customThemeEffectApplyLegacyPrimarySeed, customThemeEffectSettingsUpdateFailed, emptyCustomThemeUiState } from '../domain/contract/CustomThemeContract';
import { ThemeSettings } from '../domain/model/settings/ThemeSettings';
import { ThemeSettingsGateway } from '../domain/gateway/ThemeSettingsGateway';
import { CustomThemeIntent, CustomThemeEffect } from '../domain/contract/CustomThemeContract';

/** 上游 `ThemeSettings.toUiState(activePicker)`（`CustomThemeViewModel.kt:98-118`）。 */
function toUiState(settings: ThemeSettings, activePicker: CustomThemePicker | undefined): CustomThemeUiState {
  const state = emptyCustomThemeUiState();
  state.enableDeepPersonalization = settings.enableDeepPersonalization === true;
  state.themeColor = settings.themeColor ?? 0;
  state.secondaryThemeColor = settings.secondaryThemeColor ?? 0;
  state.primaryTextColor = settings.primaryTextColor ?? 0;
  state.secondaryTextColor = settings.secondaryTextColor ?? 0;
  state.themeBackgroundColor = settings.themeBackgroundColor ?? 0;
  state.labelContainerColor = settings.labelContainerColor ?? 0;
  state.themeColorNight = settings.themeColorNight ?? 0;
  state.secondaryThemeColorNight = settings.secondaryThemeColorNight ?? 0;
  state.primaryTextColorNight = settings.primaryTextColorNight ?? 0;
  state.secondaryTextColorNight = settings.secondaryTextColorNight ?? 0;
  state.themeBackgroundColorNight = settings.themeBackgroundColorNight ?? 0;
  state.labelContainerColorNight = settings.labelContainerColorNight ?? 0;
  state.primarySeedColor = settings.customPrimary ?? 0;
  state.nightPrimarySeedColor = settings.customNightPrimary ?? 0;
  state.paletteStyle = settings.paletteStyle ?? 'tonalSpot';
  state.customContrast = settings.customContrast ?? 'Default';
  state.materialVersion = settings.materialVersion ?? 'material3';
  state.activePicker = activePicker;
  return state;
}

export class CustomThemeViewModel {
  private state: CustomThemeUiState = emptyCustomThemeUiState();
  private notifyState: ((state: CustomThemeUiState) => void) | undefined = undefined;
  private notifyEffect: ((effect: CustomThemeEffect) => void) | undefined = undefined;
  private gateway: ThemeSettingsGateway;
  private disposed: boolean = false;
  private initialized: boolean = false;
  private taskChain: Promise<void> = Promise.resolve();

  constructor(gateway: ThemeSettingsGateway) {
    this.gateway = gateway;
    // 构造即给一份初值：上游 `MutableStateFlow(CustomThemeUiState())` 也是默认空状态，
    // 真正的值要等 `init` 里那次 collect 回来。
    this.state = toUiState(gateway.currentSettings, undefined);
  }

  bindStateSink(sink: (state: CustomThemeUiState) => void): void {
    this.notifyState = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: CustomThemeEffect) => void): void {
    this.notifyEffect = sink;
  }

  currentState(): CustomThemeUiState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    this.notifyState = undefined;
    this.notifyEffect = undefined;
  }

  /** 上游 `init { viewModelScope.launch { gateway.settings.collect { ... } } }`。幂等。 */
  initialize(): void {
    if (this.initialized) {
      return;
    }
    this.initialized = true;
    this.enqueue((): Promise<void> => this.reload());
  }

  onIntent(intent: CustomThemeIntent): void {
    if (this.disposed) {
      return;
    }
    this.enqueue((): Promise<void> => this.applyIntent(intent));
  }

  private async applyIntent(intent: CustomThemeIntent): Promise<void> {
    if (intent.kind === 'DeepPersonalizationChanged') {
      await this.update((value: ThemeSettings): ThemeSettings => {
        const next: ThemeSettings = value;
        next.enableDeepPersonalization = intent.boolValue;
        return next;
      });
      return;
    }
    if (intent.kind === 'PaletteStyleChanged') {
      await this.update((value: ThemeSettings): ThemeSettings => {
        const next: ThemeSettings = value;
        next.paletteStyle = intent.textValue;
        return next;
      });
      return;
    }
    if (intent.kind === 'CustomContrastChanged') {
      await this.update((value: ThemeSettings): ThemeSettings => {
        const next: ThemeSettings = value;
        next.customContrast = intent.textValue;
        return next;
      });
      return;
    }
    if (intent.kind === 'MaterialVersionChanged') {
      await this.update((value: ThemeSettings): ThemeSettings => {
        const next: ThemeSettings = value;
        next.materialVersion = intent.textValue;
        return next;
      });
      return;
    }
    if (intent.kind === 'OpenPicker') {
      // 上游 `_uiState.update { it.copy(activePicker = intent.picker) }`：只动本地状态，不写盘。
      this.mutate((state: CustomThemeUiState): void => {
        state.activePicker = intent.picker;
      });
      return;
    }
    if (intent.kind === 'DismissPicker') {
      this.mutate((state: CustomThemeUiState): void => {
        state.activePicker = undefined;
      });
      return;
    }
    await this.selectColor(intent.numberValue);
  }

  /** 上游 `CustomThemeViewModel.kt:49-82 selectColor(color)`。 */
  private async selectColor(color: number): Promise<void> {
    const picker = this.state.activePicker;
    if (picker === undefined) {
      return;
    }
    if (picker.kind === 'DeepColor') {
      await this.update((value: ThemeSettings): ThemeSettings => {
        const next: ThemeSettings = value;
        switch (picker.slot) {
          case CustomThemeColorSlot.Primary: next.themeColor = color; break;
          case CustomThemeColorSlot.Secondary: next.secondaryThemeColor = color; break;
          case CustomThemeColorSlot.PrimaryText: next.primaryTextColor = color; break;
          case CustomThemeColorSlot.SecondaryText: next.secondaryTextColor = color; break;
          case CustomThemeColorSlot.Background: next.themeBackgroundColor = color; break;
          case CustomThemeColorSlot.LabelContainer: next.labelContainerColor = color; break;
          case CustomThemeColorSlot.PrimaryNight: next.themeColorNight = color; break;
          case CustomThemeColorSlot.SecondaryNight: next.secondaryThemeColorNight = color; break;
          case CustomThemeColorSlot.PrimaryTextNight: next.primaryTextColorNight = color; break;
          case CustomThemeColorSlot.SecondaryTextNight: next.secondaryTextColorNight = color; break;
          case CustomThemeColorSlot.BackgroundNight: next.themeBackgroundColorNight = color; break;
          default: next.labelContainerColorNight = color; break;
        }
        return next;
      });
    } else if (picker.kind === 'DaySeed') {
      await this.update((value: ThemeSettings): ThemeSettings => {
        const next: ThemeSettings = value;
        next.customPrimary = color;
        return next;
      });
      // 上游：日间种子色额外发一支 effect 给宿主改 `primaryColor`。
      this.emit(customThemeEffectApplyLegacyPrimarySeed(color));
    } else {
      await this.update((value: ThemeSettings): ThemeSettings => {
        const next: ThemeSettings = value;
        next.customNightPrimary = color;
        return next;
      });
    }
    // 上游：选完一律把 activePicker 清空（`_uiState.update { it.copy(activePicker = null) }`）。
    this.mutate((state: CustomThemeUiState): void => {
      state.activePicker = undefined;
    });
  }

  /** 上游 `CustomThemeViewModel.kt:84-95 update(transform)`。 */
  private async update(transform: (value: ThemeSettings) => ThemeSettings): Promise<void> {
    try {
      await this.gateway.update(transform);
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      this.emit(customThemeEffectSettingsUpdateFailed(message));
      return;
    }
    await this.reload();
  }

  private async reload(): Promise<void> {
    if (this.disposed) {
      return;
    }
    // 上游是 `settings.collect`，本地重读 `currentSettings`（同步快照，见文件头）。
    const settings: ThemeSettings = this.gateway.currentSettings;
    const activePicker = this.state.activePicker;
    this.state = toUiState(settings, activePicker);
    this.publish();
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain.then(task).catch((error: Object) => {
      const message = error instanceof Error ? error.message : String(error);
      this.emit(customThemeEffectSettingsUpdateFailed(message));
    });
  }

  private snapshot(): CustomThemeUiState {
    // ArkTS 不能用 spread，逐字段重建。
    const state = emptyCustomThemeUiState();
    state.enableDeepPersonalization = this.state.enableDeepPersonalization;
    state.themeColor = this.state.themeColor;
    state.secondaryThemeColor = this.state.secondaryThemeColor;
    state.primaryTextColor = this.state.primaryTextColor;
    state.secondaryTextColor = this.state.secondaryTextColor;
    state.themeBackgroundColor = this.state.themeBackgroundColor;
    state.labelContainerColor = this.state.labelContainerColor;
    state.themeColorNight = this.state.themeColorNight;
    state.secondaryThemeColorNight = this.state.secondaryThemeColorNight;
    state.primaryTextColorNight = this.state.primaryTextColorNight;
    state.secondaryTextColorNight = this.state.secondaryTextColorNight;
    state.themeBackgroundColorNight = this.state.themeBackgroundColorNight;
    state.labelContainerColorNight = this.state.labelContainerColorNight;
    state.primarySeedColor = this.state.primarySeedColor;
    state.nightPrimarySeedColor = this.state.nightPrimarySeedColor;
    state.paletteStyle = this.state.paletteStyle;
    state.customContrast = this.state.customContrast;
    state.materialVersion = this.state.materialVersion;
    state.activePicker = this.state.activePicker;
    return state;
  }

  private mutate(change: (state: CustomThemeUiState) => void): void {
    const next = this.snapshot();
    change(next);
    this.state = next;
    this.publish();
  }

  private publish(): void {
    const sink = this.notifyState;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
  }

  private emit(effect: CustomThemeEffect): void {
    const sink = this.notifyEffect;
    if (sink !== undefined) {
      sink(effect);
    }
  }
}
