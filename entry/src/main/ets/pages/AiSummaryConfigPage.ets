import { HEADER_COLLAPSE_THRESHOLD, HEADER_EXPAND_THRESHOLD } from '../components/UiTokens';
import { CollapsingSettingsHeader } from '../components/CollapsingSettingsHeader';
import { UiSection } from '../components/settings/UiSection';
import { UiAction } from '../components/settings/UiAction';
import { UiInput } from '../components/settings/UiInput';
import { UiSlider } from '../components/settings/UiSlider';
import { AppGlyph } from '../components/AppGlyph';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { BODY_MEDIUM, LABEL_MEDIUM } from '../components/typography/TypographyTokens';
import { appContainer } from '../di/AppContainer';
import {
  AiSummaryConfigDialog,
  AiSummaryConfigEffect,
  AiSummaryConfigIntent,
  AiSummaryConfigUiState,
  aiSummaryConfigIntentCloseDialog,
  aiSummaryConfigIntentOpenPromptDialog,
  aiSummaryConfigIntentResetPrompt,
  aiSummaryConfigIntentSave,
  aiSummaryConfigIntentUpdateDialogPrompt,
  aiSummaryConfigIntentUpdateMaxOutputTokens,
  aiSummaryConfigIntentUpdatePrompt,
  aiSummaryConfigIntentUpdateTemperature,
  emptyAiSummaryConfigUiState
} from '../domain/contract/AiSummaryConfigContract';
import { MAX_TEMPERATURE, MIN_TEMPERATURE } from '../domain/model/TranslationConstants';
import { AiSummaryConfigUiStateModel, AiSummaryConfigViewModel } from '../viewmodel/AiSummaryConfigViewModel';
import { Strings } from '../lib/Strings';

const FAB_SIZE: number = 56;

/** 上游 `AiSummaryConfigScreen.kt:198-206 formatTokenLimit`：0 / 整 M / 整 K / 原值。 */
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

/**
 * 章节摘要配置页，对齐上游 `ui/config/ai/summary/AiSummaryConfigScreen.kt`（157 行）。
 *
 * 上游形态 `AiSummaryConfigScreen(state, effects, onIntent, onBackClick)` —— 页面不持有业务状态、
 * 不直连网关：两个提示词入口与两个参数控件都只发 Intent，保存走右下 FAB。
 *
 * 本地差异只有布局层：上游 `AppScaffold` + `GlassMediumFlexibleTopAppBar` + `LazyColumn`，
 * 本地设置子页统一用 `CollapsingSettingsHeader` + `Scroll`（与 `AppTranslationSettingsPage` 一致）。
 */
@Component
export struct AiSummaryConfigPage {
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;

  onBack: () => void = () => {};
  onToast: (message: string) => void = (_message: string) => {};

  @State uiState: AiSummaryConfigUiState = emptyAiSummaryConfigUiState();
  @State collapsedHeader: boolean = false;

  private settingsScroller: Scroller = new Scroller();
  private model: AiSummaryConfigViewModel | undefined = undefined;

  aboutToAppear(): void {
    this.bindModel();
    this.model?.initialize();
  }

  aboutToDisappear(): void {
    this.model?.dispose();
    this.model = undefined;
  }

  /** 上游 `AiSummaryConfigViewModel` 由 Koin 注入；本地在页面里建一次并绑两个出口。 */
  private bindModel(): void {
    if (this.model !== undefined) {
      return;
    }
    const model = new AiSummaryConfigViewModel(appContainer().aiProfileGateway);
    model.bindStateSink((state: AiSummaryConfigUiState) => {
      this.uiState = new AiSummaryConfigUiStateModel(state);
    });
    model.bindEffectSink((effect: AiSummaryConfigEffect) => this.onEffect(effect));
    this.model = model;
  }

  /** 上游 `effects.collectLatest`：`ShowMessage` 弹提示、`NavigateBack` 返回上一页。 */
  private onEffect(effect: AiSummaryConfigEffect): void {
    if (effect.kind === 'NavigateBack') {
      this.onBack();
      return;
    }
    if (effect.message.length > 0) {
      this.onToast(effect.message);
    }
  }

  private send(intent: AiSummaryConfigIntent): void {
    this.model?.onIntent(intent);
  }

  private updateHeader(): void {
    const offset = this.settingsScroller.currentOffset().yOffset;
    const shouldCollapse = offset > HEADER_COLLAPSE_THRESHOLD ? true
      : offset < HEADER_EXPAND_THRESHOLD ? false : this.collapsedHeader;
    if (shouldCollapse !== this.collapsedHeader) {
      this.collapsedHeader = shouldCollapse;
    }
  }

  /** 上游 `:82-88`：`if (state.maxOutputTokens > 0) "Current: X" else "Not Set"`。 */
  private maxTokensDescription(): string {
    const value = this.uiState.maxOutputTokens;
    return value > 0 ? `当前：${formatTokenLimit(value)}` : '未设置';
  }

  private editPromptDialog(): AiSummaryConfigDialog | undefined {
    const dialog = this.uiState.activeDialog;
    return dialog !== undefined && dialog.kind === 'EditPrompt' ? dialog : undefined;
  }

  @Builder
  private SaveFab() {
    Stack({ alignContent: Alignment.Center }) {
      AppGlyph({ name: 'profileSave', glyphSize: 24, tint: '#FFFFFF' })
    }
    .width(FAB_SIZE).height(FAB_SIZE).borderRadius(16)
    .backgroundColor(this.themeColorAccent)
    .shadow({ radius: 6, color: '#33000000', offsetX: 0, offsetY: 3 })
    .accessibilityText(Strings.get('save'))
    .onClick(() => this.send(aiSummaryConfigIntentSave()));
  }

  /** 上游 `:150-192` 的提示词编辑对话框（多行、限高 160..320dp）。 */
  @Builder
  private PromptDialogContent() {
    TextArea({
      text: this.editPromptDialog() === undefined ? '' : (this.editPromptDialog() as AiSummaryConfigDialog).currentPrompt,
      placeholder: ''
    })
      .fontSize(BODY_MEDIUM)
      .width('100%')
      .constraintSize({ minHeight: 160, maxHeight: 320 })
      .backgroundColor(this.themeColorSurfaceTertiary)
      .borderRadius(8)
      .onChange((text: string) => this.send(aiSummaryConfigIntentUpdateDialogPrompt(text)))
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        CollapsingSettingsHeader({
          title: '章节摘要配置',
          collapsed: this.collapsedHeader,
          onBack: () => this.onBack()
        })

        Scroll(this.settingsScroller) {
          Column() {
            // 上游第一块：`SplicedColumnGroup(title = ai_prompt_setting)` 两个可点行。
            UiSection({ title: '提示词设置' }) {
              UiAction({
                title: Strings.get('ai_custom_prompt'),
                detail: '点击查看或编辑章节摘要提示词',
                onSelect: () => this.send(aiSummaryConfigIntentOpenPromptDialog(this.uiState.promptTemplate))
              })
              UiAction({
                showDivider: false,
                title: Strings.get('ai_reset_prompt'),
                detail: Strings.get('ai_prompt_template'),
                onSelect: () => this.send(aiSummaryConfigIntentResetPrompt())
              })
            }

            // 上游第二块：`SplicedColumnGroup(title = ai_param_setting)` 温度滑块 + 最大输出输入。
            UiSection({ title: Strings.get('ai_param_setting') }) {
              // 上游 `valueRange = MIN_TEMPERATURE..MAX_TEMPERATURE` + `steps = 19`：20 段、步长 0.1。
              UiSlider({
                title: '温度',
                detail: this.uiState.temperature.toFixed(2),
                value: this.uiState.temperature,
                minValue: MIN_TEMPERATURE,
                maxValue: MAX_TEMPERATURE,
                stepValue: 0.1,
                onChange: (value: number) => {
                  this.send(aiSummaryConfigIntentUpdateTemperature(Math.round(value * 10) / 10));
                }
              })
              UiInput({
                showDivider: false,
                title: '最大输出 Token',
                detail: this.maxTokensDescription(),
                value: this.uiState.maxOutputTokens > 0 ? `${this.uiState.maxOutputTokens}` : '',
                defaultValue: '0',
                onConfirm: (text: string) => {
                  const trimmed = text.trim();
                  const parsed = Number.parseInt(trimmed, 10);
                  this.send(aiSummaryConfigIntentUpdateMaxOutputTokens(Number.isNaN(parsed) ? 0 : parsed));
                }
              })
            }
          }.width('100%').padding({ top: 6, bottom: 120 })
        }
        .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
        .layoutWeight(1).scrollBar(BarState.Off)
        .onScroll(() => this.updateHeader())
      }.width('100%').height('100%')

      this.SaveFab()

      if (this.editPromptDialog() !== undefined) {
        AppAlertDialog({
          title: Strings.get('ai_custom_prompt'),
          confirmText: '确认',
          dismissText: '取消',
          onConfirm: () => {
            const dialog = this.editPromptDialog();
            if (dialog !== undefined) {
              // 上游 `onConfirm` 把对话框里的草稿提交成正式提示词，同时关面板。
              this.send(aiSummaryConfigIntentUpdatePrompt(dialog.currentPrompt));
            }
          },
          onDismiss: () => this.send(aiSummaryConfigIntentCloseDialog()),
          content: () => { this.PromptDialogContent() }
        })
      }
    }
    .width('100%').height('100%')
    .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent
      : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
  }
}
