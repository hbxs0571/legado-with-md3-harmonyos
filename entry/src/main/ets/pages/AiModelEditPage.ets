import { HEADER_COLLAPSE_THRESHOLD, HEADER_EXPAND_THRESHOLD } from '../components/UiTokens';
import curves from '@ohos.curves';
import { CollapsingSettingsHeader } from '../components/CollapsingSettingsHeader';
import { UiSection } from '../components/settings/UiSection';
import { UiAction } from '../components/settings/UiAction';
import { UiInput } from '../components/settings/UiInput';
import { UiDropdown } from '../components/settings/UiDropdown';
import { UiSlider } from '../components/settings/UiSlider';
import { AppGlyph } from '../components/AppGlyph';
import {
  AiModelEditEffect, AiModelEditIntent, AiModelEditUiState, AiModelProviderOptionUi,
  aiModelEditIntentSave, aiModelEditIntentSelectProvider,
  aiModelEditIntentUpdateContextWindow, aiModelEditIntentUpdateMaxOutputTokens,
  aiModelEditIntentUpdateModelId, aiModelEditIntentUpdateModelName,
  aiModelEditIntentUpdateReasoningLevel, aiModelEditIntentUpdateTemperature,
  emptyAiModelEditUiState
} from '../domain/contract/AiModelEditContract';
import {
  AI_REASONING_HIGH, AI_REASONING_LOW, AI_REASONING_MAX,
  AI_REASONING_MEDIUM, AI_REASONING_XHIGH, aiReasoningEffort, aiReasoningFromEffort
} from '../model/AiGeneration';
import { AiModelEditViewModel } from '../viewmodel/AiModelEditViewModel';
import { Strings } from '../lib/Strings';

const FAB_SIZE: number = 56;

/** 上游 `TranslationConstants.MIN_TEMPERATURE` / `MAX_TEMPERATURE`。 */
const MIN_TEMPERATURE: number = 0;
const MAX_TEMPERATURE: number = 2;
/** 上游 `SliderSettingItem(steps = 19)`：0..2 之间 19 个中间档，即 0.1 一档。 */
const TEMPERATURE_STEPS: number = 19;

/**
 * 上游 `AiReasoningLevel.modelConfigEntries.map { it.effort }`（`AiModelEditScreen.kt:207-209`）：
 * 强度下拉的取值侧是 `effort`（`low` / `medium` / `high` / `xhigh` / `max`），不是内部 level 常量。
 * 五项顺序与 `modelConfigEntries` 一致，也就是 `low` 起、`max` 止。
 */
const REASONING_EFFORTS: string[] = ['low', 'medium', 'high', 'xhigh', 'max'];

/**
 * 上游 `AiModelEditScreen.kt:236-250 buildLimitOptions` 的基础档位表。
 *
 * 第一项是 `0 to ai_not_set`，其余是「数值 + 人类可读标签」。
 */
interface LimitOption {
  value: number;
  label: string;
}

/** 上游 `formatTokenLimit(value)`（`AiModelEditScreen.kt:252-259`）：0 / 整 M / 整 K / 原值。 */
function formatTokenLimit(value: number): string {
  if (value <= 0) {
    return '0';
  }
  if (value >= 1000000 && value % 1000000 === 0) {
    return `${value / 1000000}M`;
  }
  if (value >= 1000 && value % 1000 === 0) {
    return `${value / 1000}K`;
  }
  return `${value}`;
}

/** 上游 `R.string.ai_not_set`（「未设置」）。 */
function notSetLabel(): string {
  return Strings.get('ai_not_set');
}

/** 上游 `R.string.ai_current_value`（「当前：%1$s」）。 */
function currentValueLabel(value: number): string {
  return Strings.format('ai_current_value', [formatTokenLimit(value)]);
}

/** 上游 `buildLimitOptions(baseOptions, currentValue, currentLabel)`：当前值不在表里时追加一项。 */
function buildLimitOptions(baseOptions: LimitOption[], currentValue: number,
  currentLabel: string): LimitOption[] {
  const options: LimitOption[] = [];
  for (let index = 0; index < baseOptions.length; index++) {
    options.push(baseOptions[index]);
  }
  if (currentValue > 0) {
    let found = false;
    for (let index = 0; index < baseOptions.length; index++) {
      if (baseOptions[index].value === currentValue) {
        found = true;
        break;
      }
    }
    if (!found) {
      options.push({ value: currentValue, label: currentLabel });
    }
  }
  return options;
}

/** 上下文长度档位（上游 `AiModelEditScreen.kt` 里 `contextWindowOptions` 的 baseOptions）。 */
function contextWindowBaseOptions(): LimitOption[] {
  const notSet: string = notSetLabel();
  return [
    { value: 0, label: notSet },
    { value: 8000, label: '8K' },
    { value: 16000, label: '16K' },
    { value: 32000, label: '32K' },
    { value: 64000, label: '64K' },
    { value: 128000, label: '128K' },
    { value: 200000, label: '200K' },
    { value: 256000, label: '256K' },
    { value: 512000, label: '512K' },
    { value: 1000000, label: '1M' },
    { value: 2000000, label: '2M' }
  ];
}

/** 最大输出档位。 */
function maxOutputBaseOptions(): LimitOption[] {
  const notSet: string = notSetLabel();
  return [
    { value: 0, label: notSet },
    { value: 1000, label: '1K' },
    { value: 2000, label: '2K' },
    { value: 4000, label: '4K' },
    { value: 8000, label: '8K' },
    { value: 16000, label: '16K' },
    { value: 32000, label: '32K' },
    { value: 64000, label: '64K' },
    { value: 128000, label: '128K' }
  ];
}

/** 上游 `R.string.ai_reasoning_level_*` 五档中文，按 `effort` 取值（与 `AiProviderEditPage.ets` 同口径）。 */
function reasoningLabel(effort: string): string {
  if (effort === aiReasoningEffort(AI_REASONING_LOW)) {
    return Strings.get('ai_reasoning_level_low');
  }
  if (effort === aiReasoningEffort(AI_REASONING_MEDIUM)) {
    return Strings.get('ai_reasoning_level_medium');
  }
  if (effort === aiReasoningEffort(AI_REASONING_HIGH)) {
    return Strings.get('ai_reasoning_level_high');
  }
  if (effort === aiReasoningEffort(AI_REASONING_XHIGH)) {
    return Strings.get('ai_reasoning_level_xhigh');
  }
  if (effort === aiReasoningEffort(AI_REASONING_MAX)) {
    return Strings.get('ai_reasoning_level_max');
  }
  return effort;
}

/**
 * AI 模型配置页，界面逐条对齐上游 `ui/config/ai/AiModelEditScreen.kt`（259 行），
 * 状态与动作全部走 `AiModelEditViewModel`（对应上游同名 ViewModel，179 行）。
 *
 * 页面只做三件事：把 `AiModelEditUiState` 摊成七行设置、把点击派发成 `AiModelEditIntent`、
 * 把 `AiModelEditEffect` 落成宿主动作（提示 / 返回）。
 *
 * 平台边界：上游在 `testConnection()` 前会申请 Android 17+ 的 `ACCESS_LOCAL_NETWORK` 权限
 * （`AiModelEditViewModel.kt:124-128`）。鸿蒙没有对应的运行时权限，容器不会发出
 * `RequestLocalNetworkPermission`，本地直接发起请求。
 *
 * 与上游的一处形态差异：上游把「供应商 / 模型名称 / 模型 ID / 上下文 / 最大输出 / 强度 / 温度」
 * 七行放在同一个 `SplicedColumnGroup` 里，本地用 `UiSection`（等价物）承载，分组标题取
 * `ai_model_config`，七行顺序与分组关系不变。
 */
@Component
export struct AiModelEditPage {
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;

  /** 空串表示新建模型（上游构造参数 `initialProviderId`）。 */
  @Prop @Watch('onRouteChanged') providerId: string = '';
  /** 空串表示新建模型（上游构造参数 `initialModelProfileId`）。 */
  @Prop @Watch('onRouteChanged') modelProfileId: string = '';
  onBack: () => void = () => {};
  onToast: (message: string) => void = (_message: string) => {};

  @State uiState: AiModelEditUiState = emptyAiModelEditUiState();
  @State collapsedHeader: boolean = false;

  private model: AiModelEditViewModel | undefined = undefined;
  private settingsScroller: Scroller = new Scroller();

  aboutToAppear(): void {
    this.bindModel();
  }

  aboutToDisappear(): void {
    const model = this.model;
    if (model !== undefined) {
      model.dispose();
    }
    this.model = undefined;
  }

  /** 上游用 `koinViewModel(key = "${providerId}_${modelProfileId}")` 重建，本地在参数变化时重绑。 */
  onRouteChanged(): void {
    this.aboutToDisappear();
    this.bindModel();
  }

  private bindModel(): void {
    const model = new AiModelEditViewModel(
      this.providerId.length > 0 ? this.providerId : undefined,
      this.modelProfileId.length > 0 ? this.modelProfileId : undefined);
    this.model = model;
    model.bindStateSink((state: AiModelEditUiState): void => {
      this.applyUiState(state);
    });
    model.bindEffectSink((effect: AiModelEditEffect): void => {
      this.handleEffect(effect);
    });
    model.initialize(this.getUIContext().getHostContext());
  }

  private applyUiState(state: AiModelEditUiState): void {
    this.uiState = state;
  }

  private dispatch(intent: AiModelEditIntent): void {
    const model = this.model;
    if (model === undefined) {
      return;
    }
    model.onIntent(intent);
  }

  /** 上游 `LaunchedEffect(Unit) { effects.collectLatest { ... } }`。 */
  private handleEffect(effect: AiModelEditEffect): void {
    if (effect.kind === 'ShowMessage') {
      this.onToast(effect.message);
      return;
    }
    if (effect.kind === 'NavigateBack') {
      this.onBack();
      return;
    }
    // `RequestLocalNetworkPermission`：鸿蒙无对应运行时权限，容器不会发出，这里无需处理。
  }

  private updateHeader(): void {
    const offset = this.settingsScroller.currentOffset().yOffset;
    const shouldCollapse = offset > HEADER_COLLAPSE_THRESHOLD ? true
      : offset < HEADER_EXPAND_THRESHOLD ? false : this.collapsedHeader;
    if (shouldCollapse !== this.collapsedHeader) {
      this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
        this.collapsedHeader = shouldCollapse;
      });
    }
  }

  /** 上游 `providers.map { it.id }`：下拉的取值侧。 */
  private providerValues(): string[] {
    const values: string[] = [];
    const providers: AiModelProviderOptionUi[] = this.uiState.providers;
    for (let index = 0; index < providers.length; index++) {
      values.push(providers[index].id);
    }
    return values;
  }

  /** 上游 `providers.map { "${it.name} / ${it.protocol}" }`：下拉的显示侧。 */
  private providerLabel(providerId: string): string {
    const providers: AiModelProviderOptionUi[] = this.uiState.providers;
    for (let index = 0; index < providers.length; index++) {
      const provider = providers[index];
      if (provider.id === providerId) {
        return `${provider.name} / ${provider.protocol}`;
      }
    }
    return providerId;
  }

  /** 上游 `contextWindowOptions.entryValues`。 */
  private contextWindowValues(): string[] {
    const options: LimitOption[] = buildLimitOptions(contextWindowBaseOptions(),
      this.uiState.contextWindow, currentValueLabel(this.uiState.contextWindow));
    const values: string[] = [];
    for (let index = 0; index < options.length; index++) {
      values.push(`${options[index].value}`);
    }
    return values;
  }

  /** 上游 `contextWindowOptions.displayEntries`。 */
  private contextWindowLabel(value: string): string {
    const options: LimitOption[] = buildLimitOptions(contextWindowBaseOptions(),
      this.uiState.contextWindow, currentValueLabel(this.uiState.contextWindow));
    for (let index = 0; index < options.length; index++) {
      if (`${options[index].value}` === value) {
        return options[index].label;
      }
    }
    return value;
  }

  /** 上游 `maxOutputTokenOptions.entryValues`。 */
  private maxOutputValues(): string[] {
    const options: LimitOption[] = buildLimitOptions(maxOutputBaseOptions(),
      this.uiState.maxOutputTokens, currentValueLabel(this.uiState.maxOutputTokens));
    const values: string[] = [];
    for (let index = 0; index < options.length; index++) {
      values.push(`${options[index].value}`);
    }
    return values;
  }

  /** 上游 `maxOutputTokenOptions.displayEntries`。 */
  private maxOutputLabel(value: string): string {
    const options: LimitOption[] = buildLimitOptions(maxOutputBaseOptions(),
      this.uiState.maxOutputTokens, currentValueLabel(this.uiState.maxOutputTokens));
    for (let index = 0; index < options.length; index++) {
      if (`${options[index].value}` === value) {
        return options[index].label;
      }
    }
    return value;
  }

  /** 上游 `SliderSettingItem(description = state.temperature.toString())`。 */
  private temperatureDescription(): string {
    const value: number = this.uiState.temperature;
    return value % 1 === 0 ? `${Math.round(value)}` : `${value}`;
  }

  /** 上游 `AppFloatingActionButton(onClick = Save, icon = Icons.Default.Save, tooltipText = ai_save_default_model)`。 */
  @Builder
  private SaveFab() {
    Stack({ alignContent: Alignment.Center }) {
      AppGlyph({ name: 'profileSave', glyphSize: 24, tint: '#FFFFFF' })
    }
    .width(FAB_SIZE).height(FAB_SIZE).borderRadius(16)
    .backgroundColor(this.themeColorAccent)
    .shadow({ radius: 6, color: '#33000000', offsetX: 0, offsetY: 3 })
    .opacity(this.uiState.isSaving ? 0.5 : 1)
    .accessibilityText(Strings.get('ai_save_default_model'))
    .onClick(() => { this.dispatch(aiModelEditIntentSave()); });
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        CollapsingSettingsHeader({
          title: Strings.get('ai_model_edit'),
          collapsed: this.collapsedHeader,
          onBack: () => this.onBack()
        })

        Scroll(this.settingsScroller) {
          Column() {
            UiSection({ title: Strings.get('ai_model_config') }) {
              // 上游 `providers.isEmpty()` 时渲染一行不可点的提示，否则渲染供应商下拉。
              if (this.uiState.providers.length === 0) {
                UiAction({
                  title: Strings.get('ai_provider'),
                  detail: Strings.get('ai_no_provider_configured'),
                  onSelect: () => {}
                })
              } else {
                UiDropdown({
                  title: Strings.get('ai_provider'),
                  option: this.uiState.providerId !== undefined ? this.uiState.providerId : '',
                  options: this.providerValues(),
                  labelOf: (value: string) => this.providerLabel(value),
                  onSelect: (value: string) => {
                    this.dispatch(aiModelEditIntentSelectProvider(value));
                  }
                })
              }
              UiInput({
                title: Strings.get('ai_model_name'),
                value: this.uiState.modelName,
                onConfirm: (text: string) => {
                  this.dispatch(aiModelEditIntentUpdateModelName(text));
                }
              })
              UiInput({
                title: Strings.get('ai_model_id'),
                value: this.uiState.modelId,
                onConfirm: (text: string) => {
                  this.dispatch(aiModelEditIntentUpdateModelId(text));
                }
              })
              UiDropdown({
                title: Strings.get('ai_context_window'),
                option: `${this.uiState.contextWindow}`,
                options: this.contextWindowValues(),
                labelOf: (value: string) => this.contextWindowLabel(value),
                onSelect: (value: string) => {
                  const parsed = Number.parseInt(value, 10);
                  this.dispatch(aiModelEditIntentUpdateContextWindow(
                    Number.isFinite(parsed) ? parsed : 0));
                }
              })
              UiDropdown({
                title: Strings.get('ai_max_output_tokens'),
                option: `${this.uiState.maxOutputTokens}`,
                options: this.maxOutputValues(),
                labelOf: (value: string) => this.maxOutputLabel(value),
                onSelect: (value: string) => {
                  const parsed = Number.parseInt(value, 10);
                  this.dispatch(aiModelEditIntentUpdateMaxOutputTokens(
                    Number.isFinite(parsed) ? parsed : 0));
                }
              })
              UiDropdown({
                title: Strings.get('ai_thinking_strength'),
                // 上游 `selectedValue = state.reasoningLevel.effort`，取值侧是 effort 不是 level。
                option: aiReasoningEffort(this.uiState.reasoningLevel),
                options: REASONING_EFFORTS,
                labelOf: (value: string) => reasoningLabel(value),
                onSelect: (value: string) => {
                  this.dispatch(aiModelEditIntentUpdateReasoningLevel(aiReasoningFromEffort(value)));
                }
              })
              UiSlider({
                title: Strings.get('ai_temperature'),
                detail: this.temperatureDescription(),
                value: this.uiState.temperature,
                minValue: MIN_TEMPERATURE,
                maxValue: MAX_TEMPERATURE,
                stepValue: MAX_TEMPERATURE / TEMPERATURE_STEPS,
                // 上游 `SliderSettingItem(decimal = true)`：0..2 按 0.1 取整。
                decimal: true,
                showDivider: false,
                onChange: (value: number) => {
                  this.dispatch(aiModelEditIntentUpdateTemperature(value));
                }
              })
            }
          }.width('100%').padding({ top: 6, bottom: 120 })
        }.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false }).layoutWeight(1).scrollBar(BarState.Off)
          .onScroll(() => this.updateHeader())
      }.width('100%').height('100%')

      this.SaveFab()
    }
    .width('100%').height('100%')
    .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent
      : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
  }
}
