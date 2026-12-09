import curves from '@ohos.curves';
import { UiSwitch } from '../components/settings/UiSwitch';
import { UiAction } from '../components/settings/UiAction';
import { UiSection } from '../components/settings/UiSection';
import { CollapsingSettingsHeader } from '../components/CollapsingSettingsHeader';
import { HEADER_COLLAPSE_THRESHOLD, HEADER_EXPAND_THRESHOLD } from '../components/UiTokens';
import { BODY_SMALL } from '../components/typography/TypographyTokens';
import {
  LabConfigIntent,
  LabConfigUiState,
  emptyLabConfigUiState,
  labConfigIntentExportPageEstimateDiagnostics,
  labConfigIntentSetEInkDisplay,
  labConfigIntentSetEnabled
} from '../domain/contract/LabConfigContract';
import { Strings } from '../lib/Strings';

/**
 * 实验室设置页，对齐上游 `ui/config/labConfig/LabConfigScreen.kt`。
 *
 * 上游形态是 `LabConfigScreen(state: LabConfigUiState, onIntent: (LabConfigIntent) -> Unit, onBackClick: () -> Unit)`
 * —— 页面不持有业务状态、不直连网关，两个开关与「导出诊断」都只发 Intent，
 * 由 `LabConfigViewModel` 写 `LabSettingsGateway` 并发 `SharePageEstimateDiagnostics` Effect。
 *
 * 本地差异只有布局层：上游用 `AppScaffold` + `GlassMediumFlexibleTopAppBar` + `LazyColumn`，
 * 本地设置子页统一用 `CollapsingSettingsHeader` + `Scroll`（与其余 15 个设置子页同一套样板）。
 */
@Component
export struct AppLabSettingsPage {
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;

  /** 唯一业务状态，对应上游 `LabConfigViewModel.uiState`。 */
  @Prop state: LabConfigUiState = emptyLabConfigUiState();
  /** 唯一业务入口，对应上游 `onIntent = viewModel::onIntent`。 */
  onIntent: (intent: LabConfigIntent) => void = (_intent: LabConfigIntent): void => {};
  onBack: () => void = () => {};

  @State collapsedHeader: boolean = false;
  private settingsScroller: Scroller = new Scroller();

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
      CollapsingSettingsHeader({ title: Strings.get('lab_setting'), collapsed: this.collapsedHeader, onBack: () => this.onBack() })

      Scroll(this.settingsScroller) {
        Column() {
          // 上游第一块：`SwitchSettingItem(lab_enabled_title, lab_enabled_summary, checked = settings.enabled)`
          UiSection() {
            UiSwitch({
              title: Strings.get('lab_enabled_title'),
              detail: Strings.get('lab_enabled_summary'),
              value: this.state.settings.enabled === true,
              onChange: (value: boolean) => this.onIntent(labConfigIntentSetEnabled(value))
            })
          }

          // 上游第二块：`AnimatedVisibility(visible = settings.enabled) { SplicedColumnGroup(title = lab_display) { ... } }`
          if (this.state.settings.enabled === true) {
            UiSection({ title: '显示' }) {
              UiSwitch({
                title: Strings.get('lab_eink_display_title'),
                detail: Strings.get('lab_eink_display_summary'),
                value: this.state.settings.eInkDisplay === true,
                onChange: (value: boolean) => this.onIntent(labConfigIntentSetEInkDisplay(value))
              })
              // 上游 `HintText(lab_eink_display_hint)`：强调色小字，横向 16vp、纵向 4vp。
              if (this.state.settings.eInkDisplay === true) {
                Text(Strings.get('lab_eink_display_hint'))
                  .fontSize(BODY_SMALL)
                  .fontColor(this.themeColorAccent)
                  .width('100%')
                  .padding({ left: 16, right: 16, top: 4, bottom: 4 })
              }
            }
          }

          // 上游第三块：`ClickableSettingItem(lab_page_estimate_diagnostics_title,
          // lab_page_estimate_diagnostics_summary, option = stringResource(count, state.pageEstimateDiagnosticCount))`
          UiSection({ title: Strings.get('lab_diagnostics') }) {
            UiAction({
              title: Strings.get('lab_page_estimate_diagnostics_title'),
              detail: Strings.get('lab_page_estimate_diagnostics_summary'),
              option: `${this.state.pageEstimateDiagnosticCount} 条`,
              showDivider: false,
              onSelect: () => this.onIntent(labConfigIntentExportPageEstimateDiagnostics())
            })
          }
        }.width('100%').padding({ top: 6, bottom: 24 })
      }.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false }).layoutWeight(1).scrollBar(BarState.Off).onScroll(() => this.updateHeader())
    }.width('100%').height('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
  }
}
