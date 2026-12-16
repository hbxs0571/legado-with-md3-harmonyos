import { HEADER_COLLAPSE_THRESHOLD, HEADER_EXPAND_THRESHOLD } from '../components/UiTokens';
import curves from '@ohos.curves';
import { CollapsingSettingsHeader } from '../components/CollapsingSettingsHeader';
import { UiSection } from '../components/settings/UiSection';
import { UiAction } from '../components/settings/UiAction';
import { AppGlyph } from '../components/AppGlyph';
import { AiModelRow, AiProviderRow } from '../model/AiSettingsModels';
import { BODY_MEDIUM, LABEL_MEDIUM, LABEL_SMALL, TITLE_MEDIUM } from '../components/typography/TypographyTokens';
import { appContainer } from '../di/AppContainer';
import { AiConfigEffect, AiConfigUiState, aiConfigIntentSetDefaultModel } from '../domain/contract/AiConfigContract';
import { AiConfigUiStateModel, AiConfigViewModel } from '../viewmodel/AiConfigViewModel';
import { Strings } from '../lib/Strings';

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
  @State configState: AiConfigUiStateModel = new AiConfigUiStateModel();
  @State showModelSheet: boolean = false;
  @State loading: boolean = true;

  private settingsScroller: Scroller = new Scroller();
  private model: AiConfigViewModel | undefined = undefined;

  aboutToAppear(): void {
    this.bindModel();
    this.model?.initialize();
  }

  onPageShow(): void {
    // 从服务商编辑页返回时数据可能已变（新增供应商/模型、切换默认模型），每次显示都重读。
    this.model?.refresh();
  }

  aboutToDisappear(): void {
    this.model?.dispose();
    this.model = undefined;
  }

  /** 上游 `AiConfigViewModel` 由 Koin 注入；本地在页面里建一次并绑两个出口。 */
  private bindModel(): void {
    if (this.model !== undefined) {
      return;
    }
    const model = new AiConfigViewModel(appContainer().aiProfileGateway);
    model.bindStateSink((state: AiConfigUiState) => {
      this.configState = new AiConfigUiStateModel(state);
      this.loading = false;
    });
    model.bindEffectSink((effect: AiConfigEffect) => {
      if (effect.kind === 'ShowMessage') {
        this.onToast(effect.message);
      }
    });
    this.model = model;
  }

  /** 供应商行：容器已按上游口径摊平，这里只做形状转换。 */
  private providerRows(): AiProviderRow[] {
    const rows: AiProviderRow[] = [];
    const providers = this.configState.providers;
    for (let index = 0; index < providers.length; index++) {
      const provider = providers[index];
      if (provider === undefined) {
        continue;
      }
      const own: AiModelRow[] = [];
      for (let inner = 0; inner < provider.models.length; inner++) {
        const item = provider.models[inner];
        if (item !== undefined) {
          // ArkTS 不支持结构化类型：逐字段转成页面用的行形状。
          own.push({
            providerId: item.providerId,
            modelProfileId: item.modelProfileId,
            providerName: item.providerName,
            protocol: item.protocol,
            baseUrl: item.baseUrl,
            modelName: item.modelName,
            modelId: item.modelId,
            contextWindow: item.contextWindow,
            maxOutputTokens: item.maxOutputTokens,
            enabled: item.enabled,
            isCurrent: item.isCurrent
          });
        }
      }
      rows.push({
        providerId: provider.providerId,
        providerName: provider.providerName,
        protocol: provider.protocol,
        baseUrl: provider.baseUrl,
        modelCount: provider.modelCount,
        enabled: provider.enabled,
        models: own
      });
    }
    return rows;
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

  /** 上游 `AiConfigScreen.kt:120-130`：模型为空直接去新建供应商，否则开模型选择弹层。 */
  private openModelPicker(): void {
    if (this.configState.models.length === 0) {
      this.onOpenProviderEdit('');
      return;
    }
    this.showModelSheet = true;
  }

  private selectModel(modelProfileId: string): void {
    this.showModelSheet = false;
    this.model?.onIntent(aiConfigIntentSetDefaultModel(modelProfileId));
  }

  /** 上游 `AiConfigScreen.kt:170-200` 的模型选择弹层内容。 */
  @Builder
  private ModelSheet() {
    Column() {
      Text(Strings.get('ai_select_model')).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
        .width('100%').padding({ left: 18, right: 18, top: 14, bottom: 10 })
      Scroll() {
        Column() {
          ForEach(this.providerRows(), (provider: AiProviderRow) => {
            Text(provider.providerName).fontSize(LABEL_SMALL).fontColor(this.themeColorAccent)
              .width('100%').padding({ left: 18, right: 18, top: 12, bottom: 6 })
            if (provider.models.length === 0) {
              Row() {
                Text(Strings.get('ai_no_models_imported')).fontSize(BODY_MEDIUM).fontColor(this.themeColorTextTertiary).layoutWeight(1)
              }.width('100%').padding({ left: 18, right: 18, top: 10, bottom: 4 })
              Row() {
                Text(Strings.get('ai_fetch_and_save_models')).fontSize(BODY_MEDIUM).fontColor(this.themeColorAccent).layoutWeight(1)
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
                    Text(Strings.get('ai_current')).fontSize(LABEL_SMALL).fontColor(this.themeColorAccent)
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
      CollapsingSettingsHeader({ title: Strings.get('ai_config'), collapsed: this.collapsedHeader, onBack: () => this.onBack() })

      Scroll(this.settingsScroller) {
        Column() {
          UiSection({ title: Strings.get('ai_provider_database') }) {
            ForEach(this.providerRows(), (provider: AiProviderRow) => {
              UiAction({
                title: provider.providerName,
                detail: provider.baseUrl,
                option: `${provider.protocol} / ${provider.modelCount}`,
                onSelect: () => this.onOpenProviderEdit(provider.providerId)
              })
            }, (provider: AiProviderRow) => `${provider.providerId}-${provider.modelCount}-${provider.baseUrl}`)
            UiAction({
              showDivider: false,
              title: Strings.get('ai_new_provider'),
              onSelect: () => this.onOpenProviderEdit('')
            })
          }

          UiSection({ title: Strings.get('ai_model_database') }) {
            UiAction({
              showDivider: false,
              title: Strings.get('ai_current_model'),
              detail: this.configState.currentModelName.length > 0 ? this.configState.currentModelName : Strings.get('ai_model_not_configured'),
              onSelect: () => this.openModelPicker()
            })
          }

          UiSection({ title: Strings.get('ai_tasks') }) {
            UiAction({ title: Strings.get('translation_config'), onSelect: () => this.onOpenTranslation() })
            UiAction({ title: Strings.get('ai_chapter_summary'), onSelect: () => this.onOpenAiSummary() })
            UiAction({
              showDivider: false,
              title: Strings.get('ai_prompt_config'),
              detail: Strings.get('ai_prompt_config_desc'),
              onSelect: () => this.onOpenAiPrompt()
            })
          }

          UiSection({ title: 'Skills' }) {
            // 上游 `AiConfigScreen.kt:150` 这一行的 onClick 是空实现，本地照旧不接动作。
            UiAction({ showDivider: false, title: Strings.get('ai_new_skill'), onSelect: () => {} })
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
