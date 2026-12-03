import { HEADER_COLLAPSE_THRESHOLD, HEADER_EXPAND_THRESHOLD } from '../components/UiTokens';
import curves from '@ohos.curves';
import { CollapsingSettingsHeader } from '../components/CollapsingSettingsHeader';
import { UiSection } from '../components/settings/UiSection';
import { UiAction } from '../components/settings/UiAction';
import { UiInput } from '../components/settings/UiInput';
import { UiDropdown } from '../components/settings/UiDropdown';
import { AppGlyph } from '../components/AppGlyph';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { AiRepository } from '../data/AiRepository';
import { AiProfileRepository, aiParseHeaders, AiAvailableModelInput } from '../ai/AiProfileRepository';
import { AiAvailableModel, AiProviderConfig } from '../model/AiGeneration';
import { AiModelProfile, AiProviderProfile, AiTaskPreset } from '../model/AiAssistant';
import { AiProviderModelRow, AiProviderHeaderRow, AiProviderModelEditorRow } from '../model/AiSettingsModels';
import { AI_PROVIDER_PRESETS, AiProviderPreset } from '../model/AiProviderPresets';
import { AI_PROTOCOL_ANTHROPIC, AI_PROTOCOL_OPENAI_CHAT, AI_PROTOCOL_OPENAI_RESPONSES,
  AI_REASONING_LOW, AI_REASONING_MEDIUM, AI_REASONING_HIGH, AI_REASONING_XHIGH, AI_REASONING_MAX,
  aiReasoningEffort, aiReasoningFromEffort, aiDefaultGenerationParams } from '../model/AiGeneration';
import { defaultAiProviderRegistry } from '../ai/AiProviderRegistry';
import { BODY_MEDIUM, LABEL_LARGE, LABEL_MEDIUM, LABEL_SMALL, TITLE_MEDIUM } from '../components/typography/TypographyTokens';
import { appContainer } from '../di/AppContainer';

const FAB_SIZE: number = 56;
/** 上游 `AiReasoningLevel.modelConfigEntries` 五档，模型配置里只允许这五档。 */
const MODEL_REASONING_LEVELS: string[] = [
  AI_REASONING_LOW, AI_REASONING_MEDIUM, AI_REASONING_HIGH, AI_REASONING_XHIGH, AI_REASONING_MAX
];
/** 上游 `AiProviderEditScreen.kt:172-180` 的协议下拉三项，顺序逐条照抄。 */
const PROTOCOL_VALUES: string[] = [
  AI_PROTOCOL_OPENAI_CHAT, AI_PROTOCOL_OPENAI_RESPONSES, AI_PROTOCOL_ANTHROPIC
];
const PROTOCOL_LABELS: string[] = [
  'OpenAI Chat Completions', 'OpenAI Responses', 'Anthropic Messages'
];
/** 与上游 `AiProviderConfig` 的默认路径一致（`AiModels.kt:141-156`）。 */
const DEFAULT_CHAT_PATH: string = '/chat/completions';
const DEFAULT_RESPONSES_PATH: string = '/responses';
const DEFAULT_MESSAGES_PATH: string = '/v1/messages';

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

function reasoningLabel(level: string): string {
  if (level === AI_REASONING_LOW) {
    return '轻度';
  }
  if (level === AI_REASONING_MEDIUM) {
    return '中';
  }
  if (level === AI_REASONING_HIGH) {
    return '高';
  }
  if (level === AI_REASONING_XHIGH) {
    return '极高';
  }
  if (level === AI_REASONING_MAX) {
    return '最高';
  }
  return level;
}

/**
 * AI 服务商配置页，逐条对齐上游 `ui/config/ai/AiProviderEditScreen.kt`（501 行）+
 * `AiProviderEditViewModel.kt`（410 行）：
 *   - 顶栏「供应商配置」+ 返回 + 右下保存 FAB（`Icons.Default.Save`）；
 *   - 三组：供应商（名称 / 协议 / 预设 / 基础 URL / API Key / 测试连接）、
 *     供应商模型（逐模型 + 手动添加 + 获取并保存模型列表）、高级（模型列表 URL / 自定义请求头）；
 *   - 已有供应商时底部多一行「删除供应商」；
 *   - 五个弹窗：API Key 输入（带显隐切换）、模型编辑（六个字段 + 强度 + 删除模型）、
 *     删除供应商确认、删除模型确认、自定义请求头编辑（增删行）。
 *
 * 平台边界：上游 `testConnection()` 前会请求 Android 17+ 的 `ACCESS_LOCAL_NETWORK` 权限
 * （`AiProviderEditScreen.kt:121-137`），鸿蒙没有对应的运行时权限模型，本地直接发起请求；
 * 请求失败按上游同口径报「AI 连接测试失败: …」。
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

  /** 空串表示新建供应商。 */
  @Prop providerId: string = '';
  onBack: () => void = () => {};
  onToast: (message: string) => void = (_message: string) => {};

  @State collapsedHeader: boolean = false;
  @State providerName: string = 'OpenAI Compatible';
  @State protocol: string = AI_PROTOCOL_OPENAI_CHAT;
  @State selectedPresetId: string = '';
  @State baseUrl: string = '';
  @State modelsUrl: string = '';
  @State apiKey: string = '';
  @State modelRows: AiProviderModelRow[] = [];
  @State headerRows: AiProviderHeaderRow[] = [];
  @State isTesting: boolean = false;
  @State isSaving: boolean = false;
  @State isFetchingModels: boolean = false;

  @State showApiKeyDialog: boolean = false;
  @State apiKeyDraft: string = '';
  @State apiKeyVisible: boolean = false;
  @State showModelEditor: boolean = false;
  @State editingModelProfileId: string = '';
  @State editingModelName: string = '';
  @State editingModelId: string = '';
  @State editingContextWindow: string = '';
  @State editingMaxOutputTokens: string = '';
  @State editingTemperature: string = '0.3';
  @State editingReasoningLevel: string = AI_REASONING_MEDIUM;
  @State showDeleteProviderDialog: boolean = false;
  @State deleteModelId: string = '';
  @State showHeadersDialog: boolean = false;
  @State headerDraft: AiProviderHeaderRow[] = [];

  private settingsScroller: Scroller = new Scroller();

  aboutToAppear(): void {
    this.reload();
  }

  private updateHeader(): void {
    const offset = this.settingsScroller.currentOffset().yOffset;
    const shouldCollapse = offset > HEADER_COLLAPSE_THRESHOLD ? true : offset < HEADER_EXPAND_THRESHOLD ? false : this.collapsedHeader;
    if (shouldCollapse !== this.collapsedHeader) {
      this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
        this.collapsedHeader = shouldCollapse;
      });
    }
  }

  private async reload(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    if (this.providerId.length === 0) {
      return;
    }
    try {
      const provider: AiProviderProfile | undefined = await appContainer().ai.getProvider(context, this.providerId);
      if (provider === undefined) {
        return;
      }
      this.providerName = provider.name;
      this.protocol = provider.protocol;
      this.baseUrl = provider.baseUrl;
      this.modelsUrl = provider.modelsUrl === undefined ? '' : provider.modelsUrl;
      this.apiKey = provider.apiKey;
      this.headerRows = this.toHeaderRows(provider.customHeadersJson);
      const models: AiModelProfile[] = await appContainer().ai.loadModelsByProvider(context, this.providerId);
      const rows: AiProviderModelRow[] = [];
      for (let index = 0; index < models.length; index++) {
        const model = models[index];
        if (model === undefined) {
          continue;
        }
        rows.push({
          modelProfileId: model.id,
          providerId: model.providerId,
          modelName: model.displayName,
          modelId: model.modelId,
          contextWindow: model.contextWindow,
          maxOutputTokens: model.maxOutputTokens,
          temperature: 0.3,
          reasoningLevel: AI_REASONING_MEDIUM
        });
      }
      this.modelRows = rows;
    } catch (error) {
      this.onToast('读取供应商配置失败：' + String(error));
    }
  }

  /** `customHeadersJson` → 行（上游 `parseHeaderList`）。 */
  private toHeaderRows(json: string | undefined): AiProviderHeaderRow[] {
    const parsed = aiParseHeaders(json);
    const rows: AiProviderHeaderRow[] = [];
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

  /** 行 → `Record<string,string>`，忽略空名行（上游只发 `name.isNotBlank()` 的行）。 */
  private headersFromRows(rows: AiProviderHeaderRow[]): Record<string, string> {
    const result: Record<string, string> = {};
    for (let index = 0; index < rows.length; index++) {
      const row = rows[index];
      if (row === undefined || row.name.trim().length === 0) {
        continue;
      }
      result[row.name.trim()] = row.value;
    }
    return result;
  }

  /** 上游 `applyProviderPreset`：把预设的协议/地址/模型名一次填好。 */
  private applyPreset(presetId: string): void {
    this.selectedPresetId = presetId;
    if (presetId.length === 0) {
      return;
    }
    for (let index = 0; index < AI_PROVIDER_PRESETS.length; index++) {
      const preset = AI_PROVIDER_PRESETS[index];
      if (preset === undefined || preset.id !== presetId) {
        continue;
      }
      this.providerName = preset.name;
      this.protocol = preset.protocol;
      this.baseUrl = preset.baseUrl;
      this.modelsUrl = preset.modelsUrl;
      return;
    }
  }

  /** 当前协议下可选的预设（上游 `filter { it.protocol == state.protocol }`）。 */
  private presetOptions(): string[] {
    const options: string[] = [''];
    for (let index = 0; index < AI_PROVIDER_PRESETS.length; index++) {
      const preset = AI_PROVIDER_PRESETS[index];
      if (preset !== undefined && preset.protocol === this.protocol) {
        options.push(preset.id);
      }
    }
    return options;
  }

  private presetLabel(presetId: string): string {
    if (presetId.length === 0) {
      return '自定义供应商';
    }
    for (let index = 0; index < AI_PROVIDER_PRESETS.length; index++) {
      const preset = AI_PROVIDER_PRESETS[index];
      if (preset !== undefined && preset.id === presetId) {
        return preset.name;
      }
    }
    return '自定义供应商';
  }

  /** 上游 `toDraft()`：保存供应商本体。 */
  private async saveProvider(): Promise<AiProviderProfile | undefined> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return undefined;
    }
    try {
      const saved = await appContainer().aiProfile.saveProvider(context, this.providerName, this.protocol,
        this.baseUrl, this.apiKey, this.modelsUrl, this.headersFromRows(this.headerRows),
        this.providerId.length > 0 ? this.providerId : undefined);
      return saved;
    } catch (error) {
      this.onToast('保存 AI 供应商失败：' + String(error));
      return undefined;
    }
  }

  /** 上游 `saveProvider()`：成功提示「AI provider saved」+ 返回。 */
  private async onSaveProvider(): Promise<void> {
    if (this.isSaving) {
      return;
    }
    this.isSaving = true;
    const saved = await this.saveProvider();
    this.isSaving = false;
    if (saved !== undefined) {
      this.onToast('AI 供应商已保存');
      this.onBack();
    }
  }

  /** 上游 `toProviderConfig()`：测试连接用的请求形状（新建时 id 固定 `test_connection_id`）。 */
  private buildProviderConfig(id: string): AiProviderConfig {
    const headers: Record<string, string> = {};
    const config: AiProviderConfig = {
      id: id,
      name: this.providerName,
      protocol: this.protocol,
      baseUrl: this.baseUrl,
      apiKey: this.apiKey,
      modelsUrl: this.modelsUrl.length > 0 ? this.modelsUrl : undefined,
      headers: headers,
      chatPath: DEFAULT_CHAT_PATH,
      responsesPath: DEFAULT_RESPONSES_PATH,
      messagesPath: DEFAULT_MESSAGES_PATH,
      modelsPath: undefined,
      customHeaders: this.headersFromRows(this.headerRows)
    };
    return config;
  }

  /** 上游 `testConnection()`：成功按模型数报两种文案，失败报「AI 连接测试失败: …」。 */
  private async testConnection(): Promise<void> {
    if (this.isTesting || this.isSaving || this.isFetchingModels) {
      return;
    }
    this.isTesting = true;
    try {
      const registry = defaultAiProviderRegistry();
      const handler = registry.handlerFor(this.protocol);
      const models: AiAvailableModel[] = await handler.fetchModels(
        this.buildProviderConfig(this.providerId.length > 0 ? this.providerId : 'test_connection_id'));
      if (models.length === 0) {
        this.onToast('AI 连接测试成功，但未找到任何模型');
      } else {
        this.onToast(`AI 连接测试成功（共找到 ${models.length} 个模型）`);
      }
    } catch (error) {
      this.onToast('AI 连接测试失败：' + String(error));
    }
    this.isTesting = false;
  }

  /** 上游 `syncModels()`：先保存供应商，再拉模型并落库。 */
  private async syncModels(): Promise<void> {
    if (this.isFetchingModels || this.isSaving) {
      return;
    }
    this.isFetchingModels = true;
    const saved = await this.saveProvider();
    if (saved === undefined) {
      this.isFetchingModels = false;
      return;
    }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.isFetchingModels = false;
      return;
    }
    try {
      const registry = defaultAiProviderRegistry();
      const handler = registry.handlerFor(this.protocol);
      const models: AiAvailableModel[] = await handler.fetchModels(
        this.buildProviderConfig(saved.id));
      const inputs: AiAvailableModelInput[] = models.map((model: AiAvailableModel) => {
        const row: AiAvailableModelInput = {
          id: model.id,
          name: model.name,
          contextWindow: model.contextWindow,
          maxOutputTokens: model.maxOutputTokens
        };
        return row;
      });
      const imported: AiModelProfile[] = await appContainer().aiProfile.importProviderModels(context, saved.id, inputs);
      if (imported.length === 0) {
        this.onToast('AI 供应商已保存，但未找到任何模型');
      } else {
        this.onToast(`AI 供应商已保存，已同步 ${imported.length} 个模型`);
      }
      await this.reload();
    } catch (error) {
      this.onToast('AI 供应商已保存，但获取模型列表失败：' + String(error));
    }
    this.isFetchingModels = false;
  }

  private openAddModel(): void {
    this.editingModelProfileId = '';
    this.editingModelName = '';
    this.editingModelId = '';
    this.editingContextWindow = '0';
    this.editingMaxOutputTokens = '0';
    this.editingTemperature = '0.3';
    this.editingReasoningLevel = AI_REASONING_MEDIUM;
    this.showModelEditor = true;
  }

  private openEditModel(row: AiProviderModelRow): void {
    this.editingModelProfileId = row.modelProfileId;
    this.editingModelName = row.modelName;
    this.editingModelId = row.modelId;
    this.editingContextWindow = `${row.contextWindow}`;
    this.editingMaxOutputTokens = `${row.maxOutputTokens}`;
    this.editingTemperature = `${row.temperature}`;
    this.editingReasoningLevel = MODEL_REASONING_LEVELS.indexOf(row.reasoningLevel) >= 0
      ? row.reasoningLevel : AI_REASONING_MEDIUM;
    this.showModelEditor = true;
  }

  private parseIntOr(text: string, fallback: number): number {
    const value = Number.parseInt(text, 10);
    return Number.isFinite(value) ? value : fallback;
  }

  private parseFloatOr(text: string, fallback: number): number {
    const value = Number.parseFloat(text);
    return Number.isFinite(value) ? value : fallback;
  }

  /**
   * 上游 `saveEditingModel()`：供应商还没落库时先存供应商拿 id，再存模型。
   * 温度只允许模型配置五档推理强度，`OFF`/`AUTO` 落回 `MEDIUM`（`toModelConfigLevel()`）。
   */
  private async saveEditingModel(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      let providerId = this.providerId;
      if (providerId.length === 0) {
        const saved = await this.saveProvider();
        if (saved === undefined) {
          return;
        }
        providerId = saved.id;
      }
      const level = MODEL_REASONING_LEVELS.indexOf(this.editingReasoningLevel) >= 0
        ? this.editingReasoningLevel : AI_REASONING_MEDIUM;
      await appContainer().aiProfile.saveModel(context, providerId, this.editingModelId,
        this.editingModelName, this.parseIntOr(this.editingContextWindow, 0),
        this.parseIntOr(this.editingMaxOutputTokens, 0),
        this.parseFloatOr(this.editingTemperature, 0.3), level,
        this.editingModelProfileId.length > 0 ? this.editingModelProfileId : undefined);
      this.showModelEditor = false;
      this.onToast('AI 模型已保存');
      if (this.providerId.length === 0) {
        // 新建供应商时模型已随供应商一起落库，回上一页让列表刷新。
        this.onBack();
        return;
      }
      await this.reload();
    } catch (error) {
      this.onToast('保存 AI 模型失败：' + String(error));
    }
  }

  private async deleteProvider(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined || this.providerId.length === 0) {
      return;
    }
    try {
      await appContainer().aiProfile.deleteProvider(context, this.providerId);
      this.onToast('AI 供应商已删除');
      this.onBack();
    } catch (error) {
      this.onToast('删除 AI 供应商失败：' + String(error));
    }
  }

  private async deleteModel(modelId: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      await appContainer().aiProfile.deleteModel(context, modelId);
      this.onToast('AI 模型已删除');
      await this.reload();
    } catch (error) {
      this.onToast('删除 AI 模型失败：' + String(error));
    }
  }

  @Builder
  private SaveFab() {
    Stack({ alignContent: Alignment.Center }) {
      AppGlyph({ name: 'profileSave', glyphSize: 24, tint: '#FFFFFF' })
    }
    .width(FAB_SIZE).height(FAB_SIZE).borderRadius(16)
    .backgroundColor(this.themeColorAccent)
    .shadow({ radius: 6, color: '#33000000', offsetX: 0, offsetY: 3 })
    .opacity(this.isSaving ? 0.5 : 1)
    .accessibilityText('保存供应商')
    .onClick(() => { void this.onSaveProvider(); });
  }

  /** 自定义请求头编辑（上游 `HeaderRowsEditor`）：每行两个输入框 + 删除，底部「添加请求头」。 */
  @Builder
  private HeaderRowsEditor() {
    Column() {
      ForEach(this.headerDraft, (row: AiProviderHeaderRow, index: number) => {
        Row({ space: 8 }) {
          TextInput({ text: row.name, placeholder: '请求头名称' })
            .fontSize(LABEL_MEDIUM).layoutWeight(1)
            .backgroundColor(this.themeColorSurfaceTertiary).borderRadius(8)
            .onChange((text: string) => { this.updateHeaderDraft(index, text, row.value); });
          TextInput({ text: row.value, placeholder: '请求头值' })
            .fontSize(LABEL_MEDIUM).layoutWeight(1)
            .backgroundColor(this.themeColorSurfaceTertiary).borderRadius(8)
            .onChange((text: string) => { this.updateHeaderDraft(index, row.name, text); });
          Row() {
            AppGlyph({ name: 'delete', glyphSize: 20, tint: this.themeColorTextTertiary })
          }.padding(6).onClick(() => { this.removeHeaderDraft(index); });
        }.width('100%').margin({ bottom: 8 })
      }, (row: AiProviderHeaderRow, index: number) => `${index}-${row.name}-${row.value}`)
      Row() {
        AppGlyph({ name: 'add', glyphSize: 18, tint: this.themeColorAccent })
        Text('添加请求头').fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent).margin({ left: 8 })
      }.width('100%').padding({ top: 6, bottom: 6 })
        .onClick(() => {
          const next: AiProviderHeaderRow[] = this.headerDraft.slice();
          next.push({ name: '', value: '' });
          this.headerDraft = next;
        })
    }.width('100%')
  }

  private updateHeaderDraft(index: number, name: string, value: string): void {
    const next: AiProviderHeaderRow[] = this.headerDraft.slice();
    if (index < 0 || index >= next.length) {
      return;
    }
    next[index] = { name: name, value: value };
    this.headerDraft = next;
  }

  private removeHeaderDraft(index: number): void {
    const next: AiProviderHeaderRow[] = [];
    for (let cursor = 0; cursor < this.headerDraft.length; cursor++) {
      if (cursor !== index) {
        const row = this.headerDraft[cursor];
        if (row !== undefined) {
          next.push(row);
        }
      }
    }
    this.headerDraft = next;
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        CollapsingSettingsHeader({
          title: '供应商配置',
          collapsed: this.collapsedHeader,
          onBack: () => this.onBack()
        })

        Scroll(this.settingsScroller) {
          Column() {
            UiSection({ title: '供应商' }) {
              UiInput({
                title: '供应商名称',
                value: this.providerName,
                onConfirm: (text: string) => { this.providerName = text; }
              })
              UiDropdown({
                title: '协议',
                option: this.protocol,
                options: PROTOCOL_VALUES,
                labelOf: (value: string) => protocolLabel(value),
                onSelect: (value: string) => {
                  this.protocol = value;
                  // 上游切换协议时把预设清空重选（预设按协议过滤）。
                  this.selectedPresetId = '';
                }
              })
              UiDropdown({
                title: '供应商预设',
                option: this.selectedPresetId,
                options: this.presetOptions(),
                labelOf: (value: string) => this.presetLabel(value),
                onSelect: (value: string) => { this.applyPreset(value); }
              })
              UiInput({
                title: '基础 URL',
                value: this.baseUrl,
                onConfirm: (text: string) => { this.baseUrl = text; }
              })
              UiAction({
                title: 'API Key',
                detail: '保存在本地。留空会保留已保存的密钥。',
                onSelect: () => {
                  this.apiKeyDraft = this.apiKey;
                  this.apiKeyVisible = false;
                  this.showApiKeyDialog = true;
                }
              })
              UiAction({
                showDivider: false,
                title: this.isTesting ? '测试连接...' : '测试连接',
                onSelect: () => { void this.testConnection(); }
              })
            }

            UiSection({ title: '供应商模型' }) {
              ForEach(this.modelRows, (row: AiProviderModelRow) => {
                UiAction({
                  title: row.modelName,
                  detail: row.modelId,
                  option: formatFetchedLimit(row.contextWindow, row.maxOutputTokens),
                  onSelect: () => this.openEditModel(row)
                })
              }, (row: AiProviderModelRow) => `${row.modelProfileId}-${row.contextWindow}-${row.maxOutputTokens}`)
              UiAction({ title: '手动添加模型', onSelect: () => this.openAddModel() })
              UiAction({
                showDivider: false,
                title: '获取并保存模型列表',
                detail: '获取模型列表',
                onSelect: () => { void this.syncModels(); }
              })
            }

            UiSection({ title: '高级' }) {
              UiInput({
                title: '模型列表 URL',
                detail: '可选。留空时使用该协议默认的模型列表端点。',
                value: this.modelsUrl,
                onConfirm: (text: string) => { this.modelsUrl = text; }
              })
              UiAction({
                showDivider: false,
                title: '自定义请求头',
                detail: this.countNamedHeaders() === 0
                  ? '可选。随每次请求发送的额外 HTTP 请求头；同名时覆盖内置请求头。'
                  : `已配置 ${this.countNamedHeaders()} 项`,
                onSelect: () => {
                  this.headerDraft = this.headerRows.slice();
                  this.showHeadersDialog = true;
                }
              })
            }

            if (this.providerId.length > 0) {
              UiSection({ title: '' }) {
                UiAction({
                  showDivider: false,
                  title: '删除供应商',
                  onSelect: () => { this.showDeleteProviderDialog = true; }
                })
              }
            }
          }.width('100%').padding({ top: 6, bottom: 120 })
        }.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false }).layoutWeight(1).scrollBar(BarState.Off)
          .onScroll(() => this.updateHeader())
      }.width('100%').height('100%')

      this.SaveFab()

      if (this.showApiKeyDialog) {
        AppAlertDialog({
          title: 'API Key',
          confirmText: '确认',
          dismissText: '取消',
          onConfirm: () => {
            this.apiKey = this.apiKeyDraft;
            this.showApiKeyDialog = false;
          },
          onDismiss: () => { this.showApiKeyDialog = false; },
          content: () => { this.ApiKeyDialogContent() }
        })
      }

      if (this.showModelEditor) {
        AppAlertDialog({
          title: '模型配置',
          confirmText: '保存模型',
          dismissText: '取消',
          onConfirm: () => { void this.saveEditingModel(); },
          onDismiss: () => { this.showModelEditor = false; },
          content: () => { this.ModelEditorContent() }
        })
      }

      if (this.showDeleteProviderDialog) {
        AppAlertDialog({
          title: '删除供应商',
          text: '确定要删除此供应商及其所有模型吗？',
          confirmText: '删除',
          dismissText: '取消',
          onConfirm: () => {
            this.showDeleteProviderDialog = false;
            void this.deleteProvider();
          },
          onDismiss: () => { this.showDeleteProviderDialog = false; }
        })
      }

      if (this.deleteModelId.length > 0) {
        AppAlertDialog({
          title: '删除模型',
          text: '确定要删除此模型吗？',
          confirmText: '删除',
          dismissText: '取消',
          onConfirm: () => {
            const target = this.deleteModelId;
            this.deleteModelId = '';
            void this.deleteModel(target);
          },
          onDismiss: () => { this.deleteModelId = ''; }
        })
      }

      if (this.showHeadersDialog) {
        AppAlertDialog({
          title: '自定义请求头',
          confirmText: '确认',
          dismissText: '取消',
          onConfirm: () => {
            this.headerRows = this.headerDraft.slice();
            this.showHeadersDialog = false;
          },
          onDismiss: () => { this.showHeadersDialog = false; },
          content: () => { this.HeaderRowsEditor() }
        })
      }
    }
    .width('100%').height('100%')
    .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent
      : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
  }

  private countNamedHeaders(): number {
    let count = 0;
    for (let index = 0; index < this.headerRows.length; index++) {
      const row = this.headerRows[index];
      if (row !== undefined && row.name.trim().length > 0) {
        count++;
      }
    }
    return count;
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
          .accessibilityText(this.apiKeyVisible ? '隐藏密码' : '显示密码')
          .onClick(() => { this.apiKeyVisible = !this.apiKeyVisible; });
      }.width('100%')
    }.width('100%')
  }

  /** 上游模型编辑弹窗：名称 / ID / 上下文 / 输出 / 温度 / 强度 + 删除模型。 */
  @Builder
  private ModelEditorContent() {
    Column() {
      TextInput({ text: this.editingModelName, placeholder: '模型名称' })
        .fontSize(LABEL_MEDIUM).width('100%')
        .backgroundColor(this.themeColorSurfaceSecondary).borderRadius(8).margin({ bottom: 8 })
        .onChange((text: string) => { this.editingModelName = text; });
      TextInput({ text: this.editingModelId, placeholder: '模型 ID' })
        .fontSize(LABEL_MEDIUM).width('100%')
        .backgroundColor(this.themeColorSurfaceSecondary).borderRadius(8).margin({ bottom: 8 })
        .onChange((text: string) => { this.editingModelId = text; });
      TextInput({ text: this.editingContextWindow, placeholder: '上下文长度' })
        .type(InputType.Number).fontSize(LABEL_MEDIUM).width('100%')
        .backgroundColor(this.themeColorSurfaceSecondary).borderRadius(8).margin({ bottom: 8 })
        .onChange((text: string) => { this.editingContextWindow = text; });
      TextInput({ text: this.editingMaxOutputTokens, placeholder: '最大输出 Tokens' })
        .type(InputType.Number).fontSize(LABEL_MEDIUM).width('100%')
        .backgroundColor(this.themeColorSurfaceSecondary).borderRadius(8).margin({ bottom: 8 })
        .onChange((text: string) => { this.editingMaxOutputTokens = text; });
      TextInput({ text: this.editingTemperature, placeholder: '温度' })
        .fontSize(LABEL_MEDIUM).width('100%')
        .backgroundColor(this.themeColorSurfaceSecondary).borderRadius(8).margin({ bottom: 8 })
        .onChange((text: string) => { this.editingTemperature = text; });
      Row() {
        Text('强度').fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextSecondary).layoutWeight(1)
        Row({ space: 6 }) {
          ForEach(MODEL_REASONING_LEVELS, (level: string) => {
            Text(reasoningLabel(level))
              .fontSize(LABEL_SMALL)
              .fontColor(this.editingReasoningLevel === level ? '#FFFFFF' : this.themeColorTextSecondary)
              .backgroundColor(this.editingReasoningLevel === level
                ? this.themeColorAccent : this.themeColorSurfaceSecondary)
              .borderRadius(8).padding({ left: 8, right: 8, top: 4, bottom: 4 })
              .onClick(() => { this.editingReasoningLevel = level; })
          }, (level: string) => `${level}-${this.editingReasoningLevel}`)
        }
      }.width('100%').margin({ bottom: 8 })
      if (this.editingModelProfileId.length > 0) {
        Text('删除模型').fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
          .width('100%').padding({ top: 8, bottom: 8 })
          .onClick(() => {
            const target = this.editingModelProfileId;
            this.showModelEditor = false;
            this.deleteModelId = target;
          })
      }
    }.width('100%')
  }
}
