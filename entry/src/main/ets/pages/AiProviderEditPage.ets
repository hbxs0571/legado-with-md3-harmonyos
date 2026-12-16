import { HEADER_COLLAPSE_THRESHOLD, HEADER_EXPAND_THRESHOLD } from '../components/UiTokens';
import curves from '@ohos.curves';
import { CollapsingSettingsHeader } from '../components/CollapsingSettingsHeader';
import { UiSection } from '../components/settings/UiSection';
import { UiAction } from '../components/settings/UiAction';
import { UiInput } from '../components/settings/UiInput';
import { UiDropdown } from '../components/settings/UiDropdown';
import { AppGlyph } from '../components/AppGlyph';
import { AppAlertDialog } from '../components/AppAlertDialog';
import {
  AiProviderEditEffect, AiProviderEditIntent, AiProviderEditUiState,
  AiProviderHeaderUi, AiProviderModelEditorUi, AiProviderModelUi, AiProviderPresetUi,
  aiProviderEditIntentAddModel, aiProviderEditIntentApplyProviderPreset,
  aiProviderEditIntentDeleteModel, aiProviderEditIntentDeleteProvider,
  aiProviderEditIntentDismissModelEditor, aiProviderEditIntentEditModel,
  aiProviderEditIntentSaveEditingModel, aiProviderEditIntentSaveProvider,
  aiProviderEditIntentSyncModels, aiProviderEditIntentTestConnection,
  aiProviderEditIntentUpdateApiKey, aiProviderEditIntentUpdateBaseUrl,
  aiProviderEditIntentUpdateCustomHeaders, aiProviderEditIntentUpdateEditingContextWindow,
  aiProviderEditIntentUpdateEditingMaxOutputTokens, aiProviderEditIntentUpdateEditingModelId,
  aiProviderEditIntentUpdateEditingModelName, aiProviderEditIntentUpdateEditingReasoningLevel,
  aiProviderEditIntentUpdateEditingTemperature, aiProviderEditIntentUpdateModelsUrl,
  aiProviderEditIntentUpdateProviderName, aiProviderEditIntentUpdateProtocol,
  emptyAiProviderEditUiState
} from '../domain/contract/AiProviderEditContract';
import {
  AI_PROTOCOL_ANTHROPIC, AI_PROTOCOL_OPENAI_CHAT, AI_PROTOCOL_OPENAI_RESPONSES,
  AI_REASONING_HIGH, AI_REASONING_LOW, AI_REASONING_MAX, AI_REASONING_MEDIUM, AI_REASONING_XHIGH
} from '../model/AiGeneration';
import { BODY_MEDIUM, LABEL_LARGE, LABEL_MEDIUM, LABEL_SMALL, TITLE_MEDIUM } from '../components/typography/TypographyTokens';
import { AiProviderEditViewModel } from '../viewmodel/AiProviderEditViewModel';
import { Strings } from '../lib/Strings';

const FAB_SIZE: number = 56;

/** 上游 `AiProviderEditScreen.kt:175-180` 的协议下拉三项，顺序逐条照抄。 */
const PROTOCOL_VALUES: string[] = [
  AI_PROTOCOL_OPENAI_CHAT, AI_PROTOCOL_OPENAI_RESPONSES, AI_PROTOCOL_ANTHROPIC
];
const PROTOCOL_LABELS: string[] = [
  'OpenAI Chat Completions', 'OpenAI Responses', 'Anthropic Messages'
];

/** 上游 `R.string.ai_custom_provider`：预设下拉的第一项；运行时取值，避免模块级常量早于 AppContext 初始化。 */
function customProviderLabel(): string {
  return Strings.get('ai_custom_provider');
}

/** 上游 `formatTokenLimit`（`AiModelEditScreen.kt:252-259`）：0 / 整 M / 整 K / 原值。 */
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

/** 上游 `formatFetchedLimit`（`AiProviderEditScreen.kt:494-501`）：上下文 / 输出两个数拼一行。 */
function formatFetchedLimit(contextWindow: number, maxOutputTokens: number): string {
  if (contextWindow > 0 && maxOutputTokens > 0) {
    return `${formatTokenLimit(contextWindow)} / ${formatTokenLimit(maxOutputTokens)}`;
  }
  if (contextWindow > 0) {
    return formatTokenLimit(contextWindow);
  }
  if (maxOutputTokens > 0) {
    return formatTokenLimit(maxOutputTokens);
  }
  return '';
}

function protocolLabel(protocol: string): string {
  const index = PROTOCOL_VALUES.indexOf(protocol);
  return index >= 0 ? PROTOCOL_LABELS[index] : protocol;
}

/** 上游 `R.string.ai_reasoning_level_*` 五档中文。 */
function reasoningLabel(level: string): string {
  if (level === AI_REASONING_LOW) {
    return Strings.get('ai_reasoning_level_low');
  }
  if (level === AI_REASONING_MEDIUM) {
    return Strings.get('ai_reasoning_level_medium');
  }
  if (level === AI_REASONING_HIGH) {
    return Strings.get('ai_reasoning_level_high');
  }
  if (level === AI_REASONING_XHIGH) {
    return Strings.get('ai_reasoning_level_xhigh');
  }
  if (level === AI_REASONING_MAX) {
    return Strings.get('ai_reasoning_level_max');
  }
  return level;
}

/** 上游 `AiReasoningLevel.modelConfigEntries` 五档，模型配置里只允许这五档。 */
const MODEL_REASONING_LEVELS: string[] = [
  AI_REASONING_LOW, AI_REASONING_MEDIUM, AI_REASONING_HIGH, AI_REASONING_XHIGH, AI_REASONING_MAX
];

/**
 * AI 服务商配置页，界面逐条对齐上游 `ui/config/ai/AiProviderEditScreen.kt`（501 行），
 * 状态与动作全部走 `AiProviderEditViewModel`（对应上游同名 ViewModel，410 行）。
 *
 * 页面只做三件事：把 `AiProviderEditUiState` 摊成界面、把点击派发成 `AiProviderEditIntent`、
 * 把 `AiProviderEditEffect` 落成宿主动作（提示 / 返回）。
 *
 * 平台边界：上游在 `testConnection()` / `syncModels()` 前会申请 Android 17+ 的
 * `ACCESS_LOCAL_NETWORK` 权限（`AiProviderEditScreen.kt:116-124`）。鸿蒙没有对应的运行时权限，
 * 容器不会发出 `RequestLocalNetworkPermission`，本地直接发起请求。
 */
@Component
export struct AiProviderEditPage {
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;

  /** 空串表示新建供应商（上游构造参数 `initialProviderId`）。 */
  @Prop @Watch('onProviderIdChanged') providerId: string = '';
  onBack: () => void = () => {};
  onToast: (message: string) => void = (_message: string) => {};

  @State uiState: AiProviderEditUiState = emptyAiProviderEditUiState();
  @State collapsedHeader: boolean = false;

  /** API Key 弹窗（上游 `showApiKeyDialog` + `apiKeyDraft` + `apiKeyVisible`）。 */
  @State apiKeyDialogVisible: boolean = false;
  @State apiKeyDraft: string = '';
  @State apiKeyVisible: boolean = false;
  /** 删除供应商确认（上游 `showDeleteProviderDialog`）。 */
  @State deleteProviderDialogVisible: boolean = false;
  /** 删除模型确认（上游 `showDeleteModelDialog: String?`，空串表示关闭）。 */
  @State deleteModelId: string = '';
  /** 自定义请求头弹窗（上游 `showHeadersDialog` + `headerRows`）。 */
  @State headersDialogVisible: boolean = false;
  @State headerDraft: AiProviderHeaderUi[] = [];

  private model: AiProviderEditViewModel | undefined = undefined;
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

  /** 上游用 `koinViewModel(key = providerId.orEmpty())` 重建，本地在 id 变化时重绑。 */
  onProviderIdChanged(): void {
    this.aboutToDisappear();
    this.bindModel();
  }

  private bindModel(): void {
    const model = new AiProviderEditViewModel(this.providerId.length > 0 ? this.providerId : undefined);
    this.model = model;
    model.bindStateSink((state: AiProviderEditUiState): void => {
      this.applyUiState(state);
    });
    model.bindEffectSink((effect: AiProviderEditEffect): void => {
      this.handleEffect(effect);
    });
    model.initialize(this.getUIContext().getHostContext());
  }

  private applyUiState(state: AiProviderEditUiState): void {
    this.uiState = state;
  }

  private dispatch(intent: AiProviderEditIntent): void {
    const model = this.model;
    if (model === undefined) {
      return;
    }
    model.onIntent(intent);
  }

  /** 上游 `LaunchedEffect(Unit) { effects.collectLatest { ... } }`。 */
  private handleEffect(effect: AiProviderEditEffect): void {
    if (effect.kind === 'ShowMessage') {
      this.onToast(effect.message);
      return;
    }
    if (effect.kind === 'NavigateBack' || effect.kind === 'NavigateBackAfterDelete') {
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

  /** 上游 `providerPresetValues`：`arrayOf("") + presets.filter { protocol }.map { id }`。 */
  private presetValues(): string[] {
    const values: string[] = [''];
    const presets: AiProviderPresetUi[] = this.uiState.providerPresets;
    for (let index = 0; index < presets.length; index++) {
      const preset = presets[index];
      if (preset.protocol === this.uiState.protocol) {
        values.push(preset.id);
      }
    }
    return values;
  }

  /** 上游 `providerPresetEntries` 的标签侧。 */
  private presetLabel(value: string): string {
    if (value.length === 0) {
      return customProviderLabel();
    }
    const presets: AiProviderPresetUi[] = this.uiState.providerPresets;
    for (let index = 0; index < presets.length; index++) {
      const preset = presets[index];
      if (preset.id === value) {
        return preset.name;
      }
    }
    return customProviderLabel();
  }

  /** 上游 `state.customHeaders.count { it.name.isNotBlank() }`。 */
  private namedHeaderCount(): number {
    let count = 0;
    const headers: AiProviderHeaderUi[] = this.uiState.customHeaders;
    for (let index = 0; index < headers.length; index++) {
      const header = headers[index];
      if (header.name.trim().length > 0) {
        count++;
      }
    }
    return count;
  }

  /** 上游 `HeaderRowsEditor` 的 `onRowsChange(rows.toMutableList().also { it[index] = ... })`。 */
  private updateHeaderDraft(index: number, name: string, value: string): void {
    const next: AiProviderHeaderUi[] = [];
    for (let cursor = 0; cursor < this.headerDraft.length; cursor++) {
      const row = this.headerDraft[cursor];
      next.push(cursor === index ? { name: name, value: value } : { name: row.name, value: row.value });
    }
    this.headerDraft = next;
  }

  /** 上游 `HeaderRowsEditor` 的 `onRowsChange(rows.filterIndexed { i, _ -> i != index })`。 */
  private removeHeaderDraft(index: number): void {
    const next: AiProviderHeaderUi[] = [];
    for (let cursor = 0; cursor < this.headerDraft.length; cursor++) {
      const row = this.headerDraft[cursor];
      if (cursor !== index) {
        next.push({ name: row.name, value: row.value });
      }
    }
    this.headerDraft = next;
  }

  @Builder
  private SaveFab() {
    Stack({ alignContent: Alignment.Center }) {
      AppGlyph({ name: 'profileSave', glyphSize: 24, tint: '#FFFFFF' })
    }
    .width(FAB_SIZE).height(FAB_SIZE).borderRadius(16)
    .backgroundColor(this.themeColorAccent)
    .shadow({ radius: 6, color: '#33000000', offsetX: 0, offsetY: 3 })
    .opacity(this.uiState.isSaving ? 0.5 : 1)
    .accessibilityText(Strings.get('ai_save_provider'))
    .onClick(() => { this.dispatch(aiProviderEditIntentSaveProvider()); });
  }

  /** 上游 `HeaderRowsEditor`：每行两个输入框 + 删除，底部「添加请求头」。 */
  @Builder
  private HeaderRowsEditor() {
    Column() {
      ForEach(this.headerDraft, (row: AiProviderHeaderUi, index: number) => {
        Row({ space: 8 }) {
          TextInput({ text: row.name, placeholder: Strings.get('ai_header_name') })
            .fontSize(LABEL_MEDIUM).layoutWeight(1)
            .backgroundColor(this.themeColorSurfaceTertiary).borderRadius(8)
            .onChange((text: string) => { this.updateHeaderDraft(index, text, row.value); });
          TextInput({ text: row.value, placeholder: Strings.get('ai_header_value') })
            .fontSize(LABEL_MEDIUM).layoutWeight(1)
            .backgroundColor(this.themeColorSurfaceTertiary).borderRadius(8)
            .onChange((text: string) => { this.updateHeaderDraft(index, row.name, text); });
          Row() {
            AppGlyph({ name: 'delete', glyphSize: 20, tint: this.themeColorTextTertiary })
          }.padding(6).accessibilityText(Strings.get('ai_delete_header')).onClick(() => { this.removeHeaderDraft(index); });
        }.width('100%').margin({ bottom: 8 })
      }, (row: AiProviderHeaderUi, index: number) => `${index}-${row.name}-${row.value}`)
      Row() {
        AppGlyph({ name: 'add', glyphSize: 18, tint: this.themeColorAccent })
        Text(Strings.get('ai_add_header')).fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent).margin({ left: 8 })
      }.width('100%').padding({ top: 6, bottom: 6 })
        .onClick(() => {
          const next: AiProviderHeaderUi[] = [];
          for (let cursor = 0; cursor < this.headerDraft.length; cursor++) {
            const row = this.headerDraft[cursor];
            next.push({ name: row.name, value: row.value });
          }
          next.push({ name: '', value: '' });
          this.headerDraft = next;
        })
    }.width('100%')
  }

  /** 上游 API Key 弹窗：输入框 + 显隐切换按钮。 */
  @Builder
  private ApiKeyDialogContent() {
    Column() {
      Row() {
        TextInput({ text: this.apiKeyDraft, placeholder: 'API Key' })
          .type(this.apiKeyVisible ? InputType.Normal : InputType.Password)
          .fontSize(LABEL_LARGE).layoutWeight(1)
          .backgroundColor(this.themeColorSurfaceSecondary).borderRadius(8)
          .onChange((text: string) => { this.apiKeyDraft = text; });
        Row() {
          AppGlyph({
            name: this.apiKeyVisible ? 'visibility' : 'visibilityOff',
            glyphSize: 20,
            tint: this.themeColorTextTertiary
          })
        }.padding(8)
          .accessibilityText(this.apiKeyVisible ? Strings.get('hide_password') : Strings.get('show_password'))
          .onClick(() => { this.apiKeyVisible = !this.apiKeyVisible; });
      }.width('100%')
    }.width('100%')
  }

  /** 上游模型编辑弹窗：名称 / ID / 上下文 / 输出 / 温度 / 强度 + 删除模型。 */
  @Builder
  private ModelEditorContent() {
    Column() {
      TextInput({ text: this.editingModel().modelName, placeholder: Strings.get('ai_model_name') })
        .fontSize(LABEL_MEDIUM).width('100%')
        .backgroundColor(this.themeColorSurfaceSecondary).borderRadius(8).margin({ bottom: 8 })
        .onChange((text: string) => {
          this.dispatch(aiProviderEditIntentUpdateEditingModelName(text));
        });
      TextInput({ text: this.editingModel().modelId, placeholder: Strings.get('ai_model_id') })
        .fontSize(LABEL_MEDIUM).width('100%')
        .backgroundColor(this.themeColorSurfaceSecondary).borderRadius(8).margin({ bottom: 8 })
        .onChange((text: string) => {
          this.dispatch(aiProviderEditIntentUpdateEditingModelId(text));
        });
      TextInput({ text: this.editingModel().contextWindow, placeholder: Strings.get('ai_context_window') })
        .type(InputType.Number).fontSize(LABEL_MEDIUM).width('100%')
        .backgroundColor(this.themeColorSurfaceSecondary).borderRadius(8).margin({ bottom: 8 })
        .onChange((text: string) => {
          this.dispatch(aiProviderEditIntentUpdateEditingContextWindow(text));
        });
      TextInput({ text: this.editingModel().maxOutputTokens, placeholder: Strings.get('ai_max_output_tokens') })
        .type(InputType.Number).fontSize(LABEL_MEDIUM).width('100%')
        .backgroundColor(this.themeColorSurfaceSecondary).borderRadius(8).margin({ bottom: 8 })
        .onChange((text: string) => {
          this.dispatch(aiProviderEditIntentUpdateEditingMaxOutputTokens(text));
        });
      TextInput({ text: this.editingModel().temperature, placeholder: Strings.get('ai_temperature') })
        .fontSize(LABEL_MEDIUM).width('100%')
        .backgroundColor(this.themeColorSurfaceSecondary).borderRadius(8).margin({ bottom: 8 })
        .onChange((text: string) => {
          this.dispatch(aiProviderEditIntentUpdateEditingTemperature(text));
        });
      Row() {
        Text(Strings.get('ai_thinking_strength')).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextSecondary).layoutWeight(1)
        Row({ space: 6 }) {
          ForEach(MODEL_REASONING_LEVELS, (level: string) => {
            Text(reasoningLabel(level))
              .fontSize(LABEL_SMALL)
              .fontColor(this.editingModel().reasoningLevel === level ? '#FFFFFF' : this.themeColorTextSecondary)
              .backgroundColor(this.editingModel().reasoningLevel === level
                ? this.themeColorAccent : this.themeColorSurfaceSecondary)
              .borderRadius(8).padding({ left: 8, right: 8, top: 4, bottom: 4 })
              .onClick(() => {
                this.dispatch(aiProviderEditIntentUpdateEditingReasoningLevel(level));
              })
          }, (level: string) => `${level}-${this.editingModel().reasoningLevel}`)
        }
      }.width('100%').margin({ bottom: 8 })
      if (this.editingModel().modelProfileId !== undefined) {
        Text(Strings.get('ai_delete_model')).fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
          .width('100%').padding({ top: 8, bottom: 8 })
          .onClick(() => {
            const target: string | undefined = this.editingModel().modelProfileId;
            this.dispatch(aiProviderEditIntentDismissModelEditor());
            this.deleteModelId = target === undefined ? '' : target;
          })
      }
    }.width('100%')
  }

  /** 弹层未打开时返回一份空表单，避免 `undefined` 检查散落各处。 */
  private editingModel(): AiProviderModelEditorUi {
    const editor = this.uiState.editingModel;
    if (editor !== undefined) {
      return editor;
    }
    const fallback: AiProviderModelEditorUi = {
      modelProfileId: undefined,
      modelName: '',
      modelId: '',
      contextWindow: '',
      maxOutputTokens: '',
      temperature: '',
      reasoningLevel: AI_REASONING_MEDIUM
    };
    return fallback;
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        CollapsingSettingsHeader({
          title: Strings.get('ai_provider_edit'),
          collapsed: this.collapsedHeader,
          onBack: () => this.onBack()
        })

        Scroll(this.settingsScroller) {
          Column() {
            UiSection({ title: Strings.get('ai_provider') }) {
              UiInput({
                title: Strings.get('ai_provider_name'),
                value: this.uiState.providerName,
                onConfirm: (text: string) => {
                  this.dispatch(aiProviderEditIntentUpdateProviderName(text));
                }
              })
              UiDropdown({
                title: Strings.get('ai_protocol'),
                option: this.uiState.protocol,
                options: PROTOCOL_VALUES,
                labelOf: (value: string) => protocolLabel(value),
                onSelect: (value: string) => {
                  this.dispatch(aiProviderEditIntentUpdateProtocol(value));
                }
              })
              UiDropdown({
                title: Strings.get('ai_provider_preset'),
                option: this.uiState.selectedProviderPresetId,
                options: this.presetValues(),
                labelOf: (value: string) => this.presetLabel(value),
                onSelect: (value: string) => {
                  this.dispatch(aiProviderEditIntentApplyProviderPreset(value));
                }
              })
              UiInput({
                title: Strings.get('ai_base_url'),
                value: this.uiState.baseUrl,
                onConfirm: (text: string) => {
                  this.dispatch(aiProviderEditIntentUpdateBaseUrl(text));
                }
              })
              UiAction({
                title: Strings.get('ai_api_key'),
                detail: Strings.get('ai_api_key_summary'),
                onSelect: () => {
                  this.apiKeyDraft = this.uiState.apiKey;
                  this.apiKeyVisible = false;
                  this.apiKeyDialogVisible = true;
                }
              })
              UiAction({
                showDivider: false,
                title: this.uiState.isTesting ? `${Strings.get('ai_test_connection')}...` : Strings.get('ai_test_connection'),
                onSelect: () => {
                  if (!this.uiState.isTesting && !this.uiState.isSaving && !this.uiState.isFetchingModels) {
                    this.dispatch(aiProviderEditIntentTestConnection());
                  }
                }
              })
            }

            UiSection({ title: Strings.get('ai_provider_models') }) {
              ForEach(this.uiState.providerModels, (model: AiProviderModelUi) => {
                UiAction({
                  title: model.modelName,
                  detail: model.modelId,
                  option: formatFetchedLimit(model.contextWindow, model.maxOutputTokens),
                  onSelect: () => {
                    this.dispatch(aiProviderEditIntentEditModel(model.modelProfileId));
                  }
                })
              }, (model: AiProviderModelUi) => `${model.modelProfileId}-${model.contextWindow}-${model.maxOutputTokens}`)
              UiAction({
                title: Strings.get('ai_add_model_manually'),
                onSelect: () => { this.dispatch(aiProviderEditIntentAddModel()); }
              })
              UiAction({
                showDivider: false,
                title: Strings.get('ai_fetch_and_save_models'),
                detail: Strings.get('ai_fetch_models'),
                onSelect: () => { this.dispatch(aiProviderEditIntentSyncModels()); }
              })
            }

            UiSection({ title: Strings.get('ai_advanced') }) {
              UiInput({
                title: Strings.get('ai_models_url'),
                detail: Strings.get('ai_models_url_summary'),
                value: this.uiState.modelsUrl,
                onConfirm: (text: string) => {
                  this.dispatch(aiProviderEditIntentUpdateModelsUrl(text));
                }
              })
              UiAction({
                showDivider: false,
                title: Strings.get('ai_custom_headers'),
                detail: this.namedHeaderCount() === 0
                  ? Strings.get('ai_custom_headers_summary')
                  : `已配置 ${this.namedHeaderCount()} 项`,
                onSelect: () => {
                  const rows: AiProviderHeaderUi[] = [];
                  const headers: AiProviderHeaderUi[] = this.uiState.customHeaders;
                  for (let index = 0; index < headers.length; index++) {
                    const header = headers[index];
                    rows.push({ name: header.name, value: header.value });
                  }
                  this.headerDraft = rows;
                  this.headersDialogVisible = true;
                }
              })
            }

            if (this.uiState.providerId !== undefined) {
              UiSection({ title: '' }) {
                UiAction({
                  showDivider: false,
                  title: Strings.get('ai_delete_provider'),
                  onSelect: () => { this.deleteProviderDialogVisible = true; }
                })
              }
            }
          }.width('100%').padding({ top: 6, bottom: 120 })
        }.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false }).layoutWeight(1).scrollBar(BarState.Off)
          .onScroll(() => this.updateHeader())
      }.width('100%').height('100%')

      this.SaveFab()

      if (this.apiKeyDialogVisible) {
        AppAlertDialog({
          title: Strings.get('ai_api_key'),
          confirmText: Strings.get('ok'),
          dismissText: Strings.get('cancel'),
          onConfirm: () => {
            this.dispatch(aiProviderEditIntentUpdateApiKey(this.apiKeyDraft));
            this.apiKeyDialogVisible = false;
          },
          onDismiss: () => { this.apiKeyDialogVisible = false; },
          content: () => { this.ApiKeyDialogContent() }
        })
      }

      if (this.uiState.editingModel !== undefined) {
        AppAlertDialog({
          title: Strings.get('ai_model_edit'),
          confirmText: Strings.get('ai_save_model'),
          dismissText: Strings.get('cancel'),
          onConfirm: () => { this.dispatch(aiProviderEditIntentSaveEditingModel()); },
          onDismiss: () => { this.dispatch(aiProviderEditIntentDismissModelEditor()); },
          content: () => { this.ModelEditorContent() }
        })
      }

      if (this.deleteProviderDialogVisible) {
        AppAlertDialog({
          title: Strings.get('ai_delete_provider'),
          text: Strings.get('ai_delete_provider_confirm'),
          confirmText: Strings.get('delete'),
          dismissText: Strings.get('cancel'),
          onConfirm: () => {
            this.deleteProviderDialogVisible = false;
            this.dispatch(aiProviderEditIntentDeleteProvider());
          },
          onDismiss: () => { this.deleteProviderDialogVisible = false; }
        })
      }

      if (this.deleteModelId.length > 0) {
        AppAlertDialog({
          title: Strings.get('ai_delete_model'),
          text: Strings.get('ai_delete_model_confirm'),
          confirmText: Strings.get('delete'),
          dismissText: Strings.get('cancel'),
          onConfirm: () => {
            const target: string = this.deleteModelId;
            this.deleteModelId = '';
            this.dispatch(aiProviderEditIntentDeleteModel(target));
          },
          onDismiss: () => { this.deleteModelId = ''; }
        })
      }

      if (this.headersDialogVisible) {
        AppAlertDialog({
          title: Strings.get('ai_custom_headers'),
          confirmText: Strings.get('ok'),
          dismissText: Strings.get('cancel'),
          onConfirm: () => {
            const rows: AiProviderHeaderUi[] = [];
            for (let index = 0; index < this.headerDraft.length; index++) {
              const row = this.headerDraft[index];
              rows.push({ name: row.name, value: row.value });
            }
            this.dispatch(aiProviderEditIntentUpdateCustomHeaders(rows));
            this.headersDialogVisible = false;
          },
          onDismiss: () => { this.headersDialogVisible = false; },
          content: () => { this.HeaderRowsEditor() }
        })
      }
    }
    .width('100%').height('100%')
    .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent
      : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
  }
}
