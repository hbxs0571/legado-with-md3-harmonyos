import { DURATION_FADE, HEADER_COLLAPSE_THRESHOLD, HEADER_EXPAND_THRESHOLD } from '../components/UiTokens';
import { ThemeItemDivider } from '../components/ThemeItemDivider';
import curves from '@ohos.curves';
import { UiSection } from '../components/settings/UiSection';
import { CollapsingSettingsHeader } from '../components/CollapsingSettingsHeader';
import { BODY_SMALL, HEADLINE_SMALL, LABEL_MEDIUM, TITLE_MEDIUM } from '../components/typography/TypographyTokens';
import {
  TranslationConfigIntent,
  TranslationConfigUiState,
  emptyTranslationConfigUiState,
  translationConfigIntentSetMaxCharsPerChunk,
  translationConfigIntentSetProvider,
  translationConfigIntentSetTargetLanguage
} from '../domain/contract/TranslationConfigContract';
import {
  PROVIDER_APP_AI, PROVIDER_DISPLAY_NAMES, PROVIDER_VALUES, TARGET_LANGUAGES
} from '../domain/model/TranslationConstants';
import { Strings } from '../lib/Strings';

/**
 * 翻译设置页，对齐上游 `ui/config/translation/TranslationConfigScreen.kt`。
 *
 * 上游形态 `TranslationConfigScreen(state, onIntent, onBackClick, onNavigateToAi)`
 * —— 页面不持有业务状态、不直连网关：三个控件都只发 Intent，由
 * `TranslationConfigViewModel` 走 `TranslationSettingsGateway.update` 写盘。
 * `onNavigateToAi` 是上游 Screen 的独立参数（不是 Effect），本地同样由宿主回调承担。
 *
 * 本地差异只有布局层：上游 `AppScaffold` + `GlassMediumFlexibleTopAppBar` + `LazyColumn`，
 * 本地设置子页统一用 `CollapsingSettingsHeader` + `Scroll`。
 */
@Component
export struct AppTranslationSettingsPage {
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;

  /** 唯一业务状态，对应上游 `TranslationConfigViewModel.uiState`。 */
  @Prop state: TranslationConfigUiState = emptyTranslationConfigUiState();
  /** 唯一业务入口，对应上游 `onIntent = viewModel::onIntent`。 */
  onIntent: (intent: TranslationConfigIntent) => void = (_intent: TranslationConfigIntent): void => {};
  onBack: () => void = () => {};
  /** 上游 Screen 的独立参数 `onNavigateToAi`。 */
  onNavigateToAi: () => void = () => {};

  @State collapsedHeader: boolean = false;
  private settingsScroller: Scroller = new Scroller();

  /** 上游 `TranslationConstants.providerDisplayNames`，与 `providerValues` 同下标。 */
  private readonly providers: string[] = PROVIDER_DISPLAY_NAMES;
  /** 上游 `targetLanguages.map { it.second }`。 */
  private readonly languages: string[] = TARGET_LANGUAGES.map((item) => item.label);

  /** 上游 `settings.provider` 存的是值（`google` / `app_ai`），下拉要显示下标。 */
  private providerIndex(): number {
    const current = this.state.settings.provider;
    const index = PROVIDER_VALUES.indexOf(current === undefined ? '' : current);
    return index < 0 ? 0 : index;
  }

  /** 上游 `settings.targetLanguage` 存的是语言码，下拉要显示下标。 */
  private languageIndex(): number {
    const current = this.state.settings.targetLanguage;
    for (let index = 0; index < TARGET_LANGUAGES.length; index++) {
      if (TARGET_LANGUAGES[index].code === current) {
        return index;
      }
    }
    return 0;
  }

  private maxCharsPerChunk(): number {
    const value = this.state.settings.maxCharsPerChunk;
    return value === undefined ? 10000 : value;
  }

  private updateHeader(): void {
    const offset = this.settingsScroller.currentOffset().yOffset;
    const shouldCollapse = offset > HEADER_COLLAPSE_THRESHOLD ? true : offset < HEADER_EXPAND_THRESHOLD ? false : this.collapsedHeader;
    if (shouldCollapse !== this.collapsedHeader) {
      // 顶部折叠是位移，用弹簧收尾更自然；弹簧不吃 duration，删掉（写了也不生效）。
      this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
        this.collapsedHeader = shouldCollapse;
      });
    }
  }

  build() {
    Column() {
      CollapsingSettingsHeader({ title: Strings.get('translation_config'), collapsed: this.collapsedHeader, onBack: () => this.onBack() })

      Scroll(this.settingsScroller) {
        Column() {
          // 上游第一块：`SplicedColumnGroup(title = translation_provider) { DropdownListSettingItem(provider) }`
          UiSection({ title: Strings.get('translation_provider') }) {
            TranslationSettingsChoice({
              title: Strings.get('llm_provider'),
              options: this.providers,
              selected: this.providerIndex(),
              onSelect: (index: number) => {
                const value = PROVIDER_VALUES[index];
                if (value !== undefined) {
                  this.onIntent(translationConfigIntentSetProvider(value));
                }
              }
            })
          }

          // 上游第二块：`SplicedColumnGroup(title = translation_options) { DropdownListSettingItem(targetLanguage)
          // SliderSettingItem(maxCharsPerChunk, 1000..10000, steps = 17) }`
          UiSection({ title: Strings.get('translation_options') }) {
            TranslationSettingsChoice({
              title: '目标语言',
              options: this.languages,
              selected: this.languageIndex(),
              onSelect: (index: number) => {
                const item = TARGET_LANGUAGES[index];
                if (item !== undefined) {
                  this.onIntent(translationConfigIntentSetTargetLanguage(item.code));
                }
              }
            })
            ThemeItemDivider()
            Column() {
              Row() {
                Text(Strings.get('llm_max_chars_per_chunk')).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextSecondary).layoutWeight(1)
                Text(`${Math.round(this.maxCharsPerChunk())}`).fontSize(BODY_SMALL).fontColor(this.themeColorAccent)
              }
              // 上游 `valueRange = 1000f..10000f` + `steps = 17`：18 段、步长 500。
              Slider({ value: this.maxCharsPerChunk(), min: 1000, max: 10000, step: 500 })
                .selectedColor(this.themeColorAccent).trackColor('#454750')
                .onChange((value: number) => this.onIntent(translationConfigIntentSetMaxCharsPerChunk(Math.round(value))))
            }.padding({ left: 14, right: 14, top: 9, bottom: 9 })
          }

          // 上游第三块：`if (settings.provider == PROVIDER_APP_AI) { SplicedColumnGroup(title = ai_config) { ... } }`
          if (this.state.settings.provider === PROVIDER_APP_AI) {
            Column() {
              UiSection({ title: '应用 AI 接口' }) {
                Row() {
                  Column() {
                    Text(Strings.get('translation_app_ai_provider')).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextSecondary)
                    Text(Strings.get('translation_app_ai_provider_summary')).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary).margin({ top: 3 })
                  }.alignItems(HorizontalAlign.Start).layoutWeight(1)
                  Image($r('app.media.reader_next')).width(15).height(15).fillColor(this.themeColorTextTertiary)
                }.padding({ left: 14, right: 14, top: 13, bottom: 13 }).onClick(() => this.onNavigateToAi())
              }
            }.transition(TransitionEffect.OPACITY.animation({ duration: DURATION_FADE, curve: Curve.EaseInOut }))
          }
        }.width('100%').padding({ top: 6 })
      }.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false }).layoutWeight(1).scrollBar(BarState.Off).onScroll(() => this.updateHeader())
    }.width('100%').height('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
  }
}

@Component
struct TranslationSettingsChoice {
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @Prop title: string = '';
  @Prop options: string[] = [];
  @Prop selected: number = 0;
  /** 上游 `DropdownListSettingItem` 没有禁用态；保留入参供未接线的页面沿用。 */
  @Prop disabled: boolean = false;
  @State showOptions: boolean = false;
  onSelect: (index: number) => void = (_index: number) => {};
  private getSelectedLabel(): string {
    if (this.options.length === 0) { return ''; }
    return this.options[Math.min(this.selected, this.options.length - 1)];
  }

  @Builder
  private ChoiceSheet() {
    Column() {
      Text(this.title).fontSize(HEADLINE_SMALL).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
        .width('100%').padding({ left: 18, right: 18, top: 12, bottom: 14 })
      Scroll() {
        Column() {
          ForEach(this.options, (option: string, index: number) => {
            Row() {
              Text(option).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextSecondary).layoutWeight(1)
              if (this.selected === index) {
                Image($r('app.media.app_check')).width(18).height(18).fillColor(this.themeColorAccent)
              }
            }.width('100%').padding({ left: 18, right: 18, top: 13, bottom: 13 })
              .onClick(() => { this.onSelect(index); this.showOptions = false; })
          }, (option: string, index: number) => `${index}-${option}`)
        }
      }.edgeEffect(EdgeEffect.None).constraintSize({ maxHeight: 440 }).scrollBar(BarState.Off)
    }.width('100%').padding({ bottom: 16 })
  }
  build() {
    Row() {
      Text(this.title).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextSecondary).layoutWeight(1)
      Text(this.getSelectedLabel()).fontSize(BODY_SMALL).fontColor(this.themeColorAccent)
      Image($r('app.media.reader_next')).width(15).height(15).fillColor(this.themeColorTextTertiary).margin({ left: 6 })
    }.padding({ left: 14, right: 14, top: 12, bottom: 12 })
      .opacity(this.disabled ? 0.38 : 1)
      .onClick(() => { if (!this.disabled) { this.showOptions = true; } })
      .bindSheet(this.showOptions, this.ChoiceSheet(), {
        height: SheetSize.FIT_CONTENT,
        dragBar: true, showClose: false, backgroundColor: this.themeColorSurfaceTertiary,
        onDisappear: () => this.showOptions = false
      })
  }
}
