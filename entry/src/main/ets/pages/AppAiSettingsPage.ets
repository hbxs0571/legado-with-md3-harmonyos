import { HEADER_COLLAPSE_THRESHOLD, HEADER_EXPAND_THRESHOLD } from '../components/UiTokens';
import curves from '@ohos.curves';
import { CollapsingSettingsHeader } from '../components/CollapsingSettingsHeader';
import { UiSection } from '../components/settings/UiSection';
import { UiAction } from '../components/settings/UiAction';
import { AppGlyph } from '../components/AppGlyph';
import { AiRepository } from '../data/AiRepository';
import { AiProfileRepository, AI_DEFAULT_TRANSLATE_PRESET_ID } from '../ai/AiProfileRepository';
import { AiModelProfile, AiProviderProfile, AiTaskPreset } from '../model/AiAssistant';
import { AiModelRow, AiProviderRow } from '../model/AiSettingsModels';
import { AI_TASK_TRANSLATE_CHAPTER } from '../model/AiGeneration';
import { BODY_MEDIUM, LABEL_MEDIUM, LABEL_SMALL, TITLE_MEDIUM } from '../components/typography/TypographyTokens';
import { appContainer } from '../di/AppContainer';

/**
 * AI 设置页，逐条对齐上游 `ui/config/ai/AiConfigScreen.kt`（201 行）+ `AiConfigViewModel.kt`（107 行）：
 *   - 顶栏「AI 设置」+ 返回；
 *   - 四组：供应商（逐条 provider，附「新建供应商」）、模型（「当前模型」一行）、
 *     任务（翻译设置 / 章节梗概 / 提示词设置）、Skills（「新建 Skill」）；
 *   - 底部模型选择弹层：按供应商分组，未导入模型的供应商显示「未导入模型」+「获取并保存模型列表」。
 *
 * 当前模型口径照 `AiConfigViewModel.kt:70-78`：优先取 `taskType == translate_chapter` 且
 * `isDefault` 的预设的 `modelProfileId`，取不到再退到第一个模型。
 *
 * 上游第 4 组「Skills」的 `onClick` 本身是空实现（`AiConfigScreen.kt:150`），本地同样不接动作，
 * 但保留这一行，不因为「点了没反应」就删掉上游有的入口。
 */
@Component
export struct AppAiSettingsPage {
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;

  onBack: () => void = () => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};
  /** 进服务商编辑页，providerId 为空串表示「新建」。 */
  onOpenProviderEdit: (providerId: string) => void = (_providerId: string) => {};
  /** 进翻译设置页。 */
  onOpenTranslation: () => void = () => {};
  /** 进章节梗概配置页。 */
  onOpenAiSummary: () => void = () => {};
  /** 进提示词设置页。 */
  onOpenAiPrompt: () => void = () => {};
  onToast: (message: string) => void = (_message: string) => {};

  @State collapsedHeader: boolean = false;
  @State providerRows: AiProviderRow[] = [];
  @State modelRows: AiModelRow[] = [];
  @State currentModelProfileId: string = '';
  @State currentModelName: string = '';
  @State showModelSheet: boolean = false;
  @State loading: boolean = true;

  private settingsScroller: Scroller = new Scroller();

  aboutToAppear(): void {
    this.reload();
  }

  onPageShow(): void {
    // 从服务商编辑页返回时数据可能已变（新增供应商/模型、切换默认模型），每次显示都重读。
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

  /** 照 `AiConfigViewModel.kt:70-78` 重算当前模型，并把供应商/模型摊平成行。 */
  private async reload(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.loading = false;
      return;
    }
    try {
      const providers: AiProviderProfile[] = await appContainer().ai.loadProviders(context);
      const models: AiModelProfile[] = await appContainer().ai.loadModels(context);
      const presets: AiTaskPreset[] = await appContainer().ai.loadTaskPresets(context);
      let currentId = '';
      for (let index = 0; index < presets.length; index++) {
        const preset = presets[index];
        if (preset === undefined) {
          continue;
        }
        if (preset.taskType === AI_TASK_TRANSLATE_CHAPTER && preset.isDefault) {
          currentId = preset.modelProfileId;
          break;
        }
      }
      // 上游取不到默认翻译预设的模型时退到第一个模型（`models.firstOrNull()?.id`）。
      if (currentId.length === 0 && models.length > 0) {
        currentId = models[0].id;
      }
      const providerById: Map<string, AiProviderProfile> = new Map<string, AiProviderProfile>();
      for (let index = 0; index < providers.length; index++) {
        const provider = providers[index];
        if (provider !== undefined) {
          providerById.set(provider.id, provider);
        }
      }
      const rows: AiModelRow[] = [];
      let currentName = '';
      for (let index = 0; index < models.length; index++) {
        const model = models[index];
        if (model === undefined) {
          continue;
        }
        const provider = providerById.get(model.providerId);
        const row: AiModelRow = {
          providerId: model.providerId,
          modelProfileId: model.id,
          providerName: provider === undefined ? '' : provider.name,
          protocol: provider === undefined ? '' : provider.protocol,
          baseUrl: provider === undefined ? '' : provider.baseUrl,
          modelName: model.displayName,
          modelId: model.modelId,
          contextWindow: model.contextWindow,
          maxOutputTokens: model.maxOutputTokens,
          // 上游 `enabled = provider.enabled && model.enabled`。
          enabled: (provider === undefined ? false : provider.enabled) && model.enabled,
          isCurrent: model.id === currentId
        };
        if (row.isCurrent) {
          currentName = model.displayName;
        }
        rows.push(row);
      }
      const providerRows: AiProviderRow[] = [];
      for (let index = 0; index < providers.length; index++) {
        const provider = providers[index];
        if (provider === undefined) {
          continue;
        }
        const own: AiModelRow[] = [];
        for (let inner = 0; inner < rows.length; inner++) {
          const row = rows[inner];
          if (row !== undefined && row.providerId === provider.id) {
            own.push(row);
          }
        }
        const providerRow: AiProviderRow = {
          providerId: provider.id,
          providerName: provider.name,
          protocol: provider.protocol,
          baseUrl: provider.baseUrl,
          modelCount: own.length,
          enabled: provider.enabled,
          models: own
        };
        providerRows.push(providerRow);
      }
      this.providerRows = providerRows;
      this.modelRows = rows;
      this.currentModelProfileId = currentId;
      this.currentModelName = currentName;
      this.loading = false;
    } catch (error) {
      this.loading = false;
      this.onUnavailableAction('读取 AI 配置失败：' + String(error));
    }
  }

  /** 上游 `AiConfigScreen.kt:120-130`：模型为空直接去新建供应商，否则开模型选择弹层。 */
  private openModelPicker(): void {
    if (this.modelRows.length === 0) {
      this.onOpenProviderEdit('');
      return;
    }
    this.showModelSheet = true;
  }

  private async selectModel(modelProfileId: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    this.showModelSheet = false;
    try {
      await appContainer().aiProfile.setDefaultModel(context, modelProfileId);
      this.onToast('默认 AI 模型已保存');
      await this.reload();
    } catch (error) {
      this.onUnavailableAction('保存默认 AI 模型失败：' + String(error));
    }
  }

  /** 上游 `AiConfigScreen.kt:170-200` 的模型选择弹层内容。 */
  @Builder
  private ModelSheet() {
    Column() {
      Text('选择模型').fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
        .width('100%').padding({ left: 18, right: 18, top: 14, bottom: 10 })
      Scroll() {
        Column() {
          ForEach(this.providerRows, (provider: AiProviderRow) => {
            Text(provider.providerName).fontSize(LABEL_SMALL).fontColor(this.themeColorAccent)
              .width('100%').padding({ left: 18, right: 18, top: 12, bottom: 6 })
            if (provider.models.length === 0) {
              Row() {
                Text('未导入模型').fontSize(BODY_MEDIUM).fontColor(this.themeColorTextTertiary).layoutWeight(1)
              }.width('100%').padding({ left: 18, right: 18, top: 10, bottom: 4 })
              Row() {
                Text('获取并保存模型列表').fontSize(BODY_MEDIUM).fontColor(this.themeColorAccent).layoutWeight(1)
              }.width('100%').padding({ left: 18, right: 18, top: 4, bottom: 12 })
                .onClick(() => {
                  this.showModelSheet = false;
                  this.onOpenProviderEdit(provider.providerId);
                })
            } else {
              ForEach(provider.models, (model: AiModelRow) => {
                Row() {
                  Column() {
                    Text(model.modelName).fontSize(BODY_MEDIUM).fontColor(this.themeColorTextSecondary).width('100%')
                    Text(model.modelId).fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary)
                      .width('100%').margin({ top: 2 })
                  }.layoutWeight(1).alignItems(HorizontalAlign.Start)
                  if (model.isCurrent) {
                    // 上游 `TextCard(text = ai_current)`：当前模型带一枚「当前」标签。
                    Text('当前').fontSize(LABEL_SMALL).fontColor(this.themeColorAccent)
                      .backgroundColor(this.themeColorSurfaceTertiary)
                      .borderRadius(8).padding({ left: 8, right: 8, top: 3, bottom: 3 })
                  }
                }.width('100%').padding({ left: 18, right: 18, top: 11, bottom: 11 })
                  .onClick(() => { void this.selectModel(model.modelProfileId); })
              }, (model: AiModelRow) => `${model.modelProfileId}-${model.isCurrent}`)
            }
          }, (provider: AiProviderRow) => `${provider.providerId}-${provider.models.length}`)
        }.width('100%')
      }.edgeEffect(EdgeEffect.None).constraintSize({ maxHeight: 480 }).scrollBar(BarState.Off)
    }.width('100%').padding({ bottom: 20 })
  }

  build() {
    Column() {
      CollapsingSettingsHeader({ title: 'AI 设置', collapsed: this.collapsedHeader, onBack: () => this.onBack() })

      Scroll(this.settingsScroller) {
        Column() {
          UiSection({ title: '供应商' }) {
            ForEach(this.providerRows, (provider: AiProviderRow) => {
              UiAction({
                title: provider.providerName,
                detail: provider.baseUrl,
                option: `${provider.protocol} / ${provider.modelCount}`,
                onSelect: () => this.onOpenProviderEdit(provider.providerId)
              })
            }, (provider: AiProviderRow) => `${provider.providerId}-${provider.modelCount}-${provider.baseUrl}`)
            UiAction({
              showDivider: false,
              title: '新建供应商',
              onSelect: () => this.onOpenProviderEdit('')
            })
          }

          UiSection({ title: '模型' }) {
            UiAction({
              showDivider: false,
              title: '当前模型',
              detail: this.currentModelName.length > 0 ? this.currentModelName : '未配置模型',
              onSelect: () => this.openModelPicker()
            })
          }

          UiSection({ title: '任务' }) {
            UiAction({ title: '翻译设置', onSelect: () => this.onOpenTranslation() })
            UiAction({ title: '章节梗概', onSelect: () => this.onOpenAiSummary() })
            UiAction({
              showDivider: false,
              title: '提示词设置',
              detail: '编辑各 AI 工具的提示词',
              onSelect: () => this.onOpenAiPrompt()
            })
          }

          UiSection({ title: 'Skills' }) {
            // 上游 `AiConfigScreen.kt:150` 这一行的 onClick 是空实现，本地照旧不接动作。
            UiAction({ showDivider: false, title: '新建 Skill', onSelect: () => {} })
          }
        }.width('100%').padding({ top: 6, bottom: 120 })
      }.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false }).layoutWeight(1).scrollBar(BarState.Off).onScroll(() => this.updateHeader())
    }.width('100%').height('100%')
      .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
      .bindSheet(this.showModelSheet, this.ModelSheet(), {
        height: SheetSize.FIT_CONTENT,
        dragBar: true,
        showClose: false,
        backgroundColor: this.themeColorSurfaceTertiary,
        onDisappear: () => { this.showModelSheet = false; }
      })
  }
}
