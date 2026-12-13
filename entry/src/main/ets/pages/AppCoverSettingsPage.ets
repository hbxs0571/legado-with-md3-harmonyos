import { HEADER_COLLAPSE_THRESHOLD, HEADER_EXPAND_THRESHOLD } from '../components/UiTokens';
import curves from '@ohos.curves';
import { UiSection } from '../components/settings/UiSection';
import { UiSwitch } from '../components/settings/UiSwitch';
import { UiAction } from '../components/settings/UiAction';
import { UiChoice } from '../components/settings/UiChoice';
import { UiColorSheet } from '../components/settings/UiColorSheet';
import { CollapsingSettingsHeader } from '../components/CollapsingSettingsHeader';
import { AppGlyph } from '../components/AppGlyph';
import {
  CoverSettings, DEFAULT_COVER_SETTINGS, androidIntToCoverColor, coverColorToAndroidInt
} from '../data/repository/CoverSettingsRepository';
import { CoverAlbumItemUi } from '../domain/contract/CoverAlbumContract';
import {
  CoverColorField, CoverConfigEffect, CoverConfigIntent, CoverConfigUiState,
  coverConfigIntentDismissSheet, coverConfigIntentRestoreDefaultRule,
  coverConfigIntentSaveRule, coverConfigIntentSelectAlbum,
  coverConfigIntentSetExploreFilterState, coverConfigIntentSetInfoOrientation,
  coverConfigIntentSetLoadOnlyOnWifi, coverConfigIntentSetRestrictCoverRatio,
  coverConfigIntentSetRuleEnabled, coverConfigIntentSetRuleExpression,
  coverConfigIntentSetRuleSearchUrl, coverConfigIntentSetShadowColor,
  coverConfigIntentSetShadowColorDark, coverConfigIntentSetShowAuthor,
  coverConfigIntentSetShowAuthorDark, coverConfigIntentSetShowName,
  coverConfigIntentSetShowNameDark, coverConfigIntentSetShowShadow,
  coverConfigIntentSetShowStroke, coverConfigIntentSetTextColor,
  coverConfigIntentSetTextColorDark, coverConfigIntentSetUseDefaultColor,
  coverConfigIntentSetUseDefaultCover, coverConfigIntentShowSheet,
  coverConfigSheetAlbum, coverConfigSheetColor, coverConfigSheetRule,
  emptyCoverConfigUiState
} from '../domain/contract/CoverConfigContract';
import { CoverConfigUiStateModel, CoverConfigViewModel } from '../viewmodel/CoverConfigViewModel';
import { BODY_SMALL, HEADLINE_SMALL, LABEL_LARGE, LABEL_MEDIUM, TITLE_MEDIUM, TITLE_SMALL } from '../components/typography/TypographyTokens';
import { appContainer } from '../di/AppContainer';
import { Strings } from '../lib/Strings';

/** 上游 `CoverSettings()` 的颜色默认值（ARGB Int），用作取色面板的「重置」目标。 */
const DEFAULT_TEXT_COLOR: number = -16777216;
const DEFAULT_TEXT_COLOR_DARK: number = -1;

/**
 * 封面设置页，对齐上游 `ui/config/coverConfig/CoverConfigScreen.kt`（372 行）。
 *
 * 上游形态 `CoverConfigScreen(state, onIntent, onNavigateToCoverAlbums, onBack)`：
 * 页面不持有业务状态、不直连网关，所有开关与取色都只发 Intent，落盘由
 * `CoverConfigViewModel` 经 `CoverSettingsGateway` 完成。
 *
 * 本地两处平台差异：
 * - 上游三个 sheet（规则 / 相册选择 / 取色）各自独立；本地 ArkUI 同一节点叠多个
 *   `bindSheet` 只有最后一个生效，所以收成一个 `bindSheet`，按 `activeSheet.kind` 分支。
 * - 相册管理按上游拆成独立页 `CoverAlbumManagePage`（对应 `MainRouteSettingsCoverAlbums`），
 *   本页只保留「选择封面相册」弹层；弹层右上按钮走 `onOpenCoverAlbums` 请宿主切页，
 *   与上游 `onManage = { DismissSheet; onNavigateToCoverAlbums() }` 同序。
 */
@Component
export struct AppCoverSettingsPage {
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceContainerHigh') themeColorSurfaceContainerHigh: string = '#E6E8EF';
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#E8DEF8';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#45464F';
  @StorageProp('themeColorPrimary') themeColorPrimary: string = '#3F5BD9';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  onBack: () => void = () => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};
  /** 设置变化回调，由 Index 同步给书架等仍持本地快照的页面。 */
  onChange: (settings: CoverSettings) => void = (_settings: CoverSettings) => {};
  /**
   * 打开相册管理页（上游 `onNavigateToCoverAlbums`，`CoverConfigScreen.kt:340`）。
   *
   * 上游相册管理是独立路由页 `MainRouteSettingsCoverAlbums`，入口在「选择封面相册」
   * 弹层右上角；本地由 Index 切到 `ProfileRoute.COVER_ALBUMS`。
   */
  onOpenCoverAlbums: () => void = () => {};
  @State collapsedHeader: boolean = false;
  @State uiState: CoverConfigUiState = emptyCoverConfigUiState();
  private settingsScroller: Scroller = new Scroller();
  private model: CoverConfigViewModel | undefined = undefined;
  /** 上一次交给 onChange 的设置签名，用来避免相册刷新也触发一次无意义的落盘。 */
  private lastNotifiedSignature: string = '';

  aboutToAppear(): void {
    this.bindModel();
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.onUnavailableAction('封面设置加载失败');
      return;
    }
    this.model?.initialize(context, appContainer().coverSettingsGateway,
      appContainer().coverAlbumUseCase, appContainer().coverRule);
  }

  aboutToDisappear(): void {
    this.model?.dispose();
    this.model = undefined;
  }

  /** 上游 `CoverConfigViewModel` 由 Koin 注入；本地在页面里建一次并绑两个出口。 */
  private bindModel(): void {
    if (this.model !== undefined) {
      return;
    }
    const model = new CoverConfigViewModel();
    model.bindStateSink((state: CoverConfigUiState) => {
      this.uiState = new CoverConfigUiStateModel(state);
      this.notifySettings();
    });
    model.bindEffectSink((effect: CoverConfigEffect) => this.onEffect(effect));
    this.model = model;
  }

  /** 上游 `effects.collectLatest`：`ShowToast(stringRes)` 换成资源语义键，这里映射成中文。 */
  private onEffect(effect: CoverConfigEffect): void {
    if (effect.kind !== 'ShowToast') {
      return;
    }
    if (effect.stringResKey === 'restore_default') {
      this.showToast('已恢复默认规则，点保存后生效');
      return;
    }
    if (effect.stringResKey === 'cover_rule_fields_required') {
      this.showToast(Strings.get('cover_rule_fields_required'));
    }
  }

  /**
   * 把容器里的设置转成本地字符串形态交给 Index。
   *
   * 只在与上次不同时才回调：容器每次写操作都会重取全量，相册刷新也会推一帧，
   * 不判重会让 Index 反复落盘同一份设置。
   */
  private notifySettings(): void {
    const settings = this.localSettings();
    const signature = `${settings.loadOnlyOnWifi}|${settings.useDefaultCover}|${settings.restrictCoverRatio}`
      + `|${settings.showShadow}|${settings.showStroke}|${settings.useDefaultColor}`
      + `|${settings.textColor}|${settings.shadowColor}|${settings.showName}|${settings.showAuthor}`
      + `|${settings.textColorDark}|${settings.shadowColorDark}|${settings.showNameDark}|${settings.showAuthorDark}`
      + `|${settings.infoOrientation}|${settings.exploreFilterState}`;
    if (signature === this.lastNotifiedSignature) {
      return;
    }
    this.lastNotifiedSignature = signature;
    this.onChange(settings);
  }

  /** 上游 `CoverSettings`（ARGB Int）→ 本地 `CoverSettings`（'#RRGGBB'）。 */
  private localSettings(): CoverSettings {
    const state = this.uiState.settings;
    return {
      loadOnlyOnWifi: state.loadOnlyOnWifi ?? false,
      useDefaultCover: state.useDefaultCover ?? false,
      restrictCoverRatio: state.restrictCoverRatio ?? true,
      showShadow: state.showShadow ?? false,
      showStroke: state.showStroke ?? true,
      useDefaultColor: state.useDefaultColor ?? true,
      textColor: androidIntToCoverColor(state.textColor ?? DEFAULT_TEXT_COLOR),
      shadowColor: androidIntToCoverColor(state.shadowColor ?? DEFAULT_TEXT_COLOR),
      showName: state.showName ?? true,
      showAuthor: state.showAuthor ?? true,
      textColorDark: androidIntToCoverColor(state.textColorDark ?? DEFAULT_TEXT_COLOR_DARK),
      shadowColorDark: androidIntToCoverColor(state.shadowColorDark ?? DEFAULT_TEXT_COLOR_DARK),
      showNameDark: state.showNameDark ?? true,
      showAuthorDark: state.showAuthorDark ?? true,
      infoOrientation: state.infoOrientation ?? '0',
      exploreFilterState: state.exploreFilterState ?? 0,
      defaultCover: state.defaultCover ?? '',
      defaultCoverDark: state.defaultCoverDark ?? ''
    };
  }

  private dispatch(intent: CoverConfigIntent): void {
    this.model?.onIntent(intent);
  }

  private showToast(message: string): void {
    try {
      this.getUIContext().getPromptAction().showToast({ message: message });
    } catch (_) {}
  }

  /** 当前打开的 sheet 类型：'' / 'Rule' / 'Album' / 'Color'。 */
  private activeSheetKind(): string {
    const sheet = this.uiState.activeSheet;
    return sheet === undefined ? '' : sheet.kind;
  }

  private activeColorField(): CoverColorField {
    const sheet = this.uiState.activeSheet;
    return sheet === undefined ? CoverColorField.Text : sheet.field;
  }

  private openColorSheet(field: CoverColorField): void {
    this.dispatch(coverConfigIntentShowSheet(coverConfigSheetColor(field)));
  }

  /** 取色面板的当前值：按 activeSheet.field 从设置里取。 */
  private colorFieldValue(): string {
    const field = this.activeColorField();
    if (field === CoverColorField.Text) { return androidIntToCoverColor(this.uiState.settings.textColor ?? DEFAULT_TEXT_COLOR); }
    if (field === CoverColorField.Shadow) { return androidIntToCoverColor(this.uiState.settings.shadowColor ?? DEFAULT_TEXT_COLOR); }
    if (field === CoverColorField.TextDark) { return androidIntToCoverColor(this.uiState.settings.textColorDark ?? DEFAULT_TEXT_COLOR_DARK); }
    return androidIntToCoverColor(this.uiState.settings.shadowColorDark ?? DEFAULT_TEXT_COLOR_DARK);
  }

  /** 取色面板的「重置」目标值，取上游这几个键的默认值。 */
  private colorFieldDefault(): string {
    const field = this.activeColorField();
    if (field === CoverColorField.Text) { return androidIntToCoverColor(DEFAULT_TEXT_COLOR); }
    if (field === CoverColorField.Shadow) { return androidIntToCoverColor(DEFAULT_TEXT_COLOR); }
    if (field === CoverColorField.TextDark) { return androidIntToCoverColor(DEFAULT_TEXT_COLOR_DARK); }
    return androidIntToCoverColor(DEFAULT_TEXT_COLOR_DARK);
  }

  /** 取色面板的标题，用界面上的行名，与上游 ColorField 的文案一致。 */
  private colorFieldTitle(): string {
    const field = this.activeColorField();
    if (field === CoverColorField.Text || field === CoverColorField.TextDark) { return '正文'; }
    return Strings.get('text_shadow_color');
  }

  /**
   * 取色确认：先发对应的 Set，再关 sheet。
   *
   * 上游 `CoverConfigScreen.kt:352-371` 的顺序就是 `onColorSelected` 里先
   * `SetXxxColor` 后 `DismissSheet`，这里照抄。
   */
  private applyColor(color: string): void {
    const value = coverColorToAndroidInt(color);
    const field = this.activeColorField();
    if (field === CoverColorField.Text) {
      this.dispatch(coverConfigIntentSetTextColor(value));
    } else if (field === CoverColorField.Shadow) {
      this.dispatch(coverConfigIntentSetShadowColor(value));
    } else if (field === CoverColorField.TextDark) {
      this.dispatch(coverConfigIntentSetTextColorDark(value));
    } else {
      this.dispatch(coverConfigIntentSetShadowColorDark(value));
    }
    this.dispatch(coverConfigIntentDismissSheet());
  }

  /** 打开规则 sheet：容器在 ShowSheet(Rule) 时会顺带重读一次封面规则。 */
  private openRuleSheet(): void {
    this.dispatch(coverConfigIntentShowSheet(coverConfigSheetRule()));
  }

  /** 摘要行：上游 `cover_album_day_night_count`「日间 N · 夜间 M」，未选为 `cover_album_none`。 */
  private albumSummary(): string {
    const selection = this.uiState.albumSelection;
    const album = selection.albums.find((item: CoverAlbumItemUi) => item.id === selection.selectedAlbumId);
    if (album === undefined) { return Strings.get('cover_album_none'); }
    return `${album.name} · ${Strings.format('cover_album_day_night_count',
      [album.lightImages.length, album.darkImages.length])}`;
  }

  /** 上游 `CoverAlbumSelectSheet`：白天优先，取不到再取夜间。 */
  private albumPreviewPath(album: CoverAlbumItemUi): string {
    if (album.lightImages.length > 0) { return album.lightImages[0].path; }
    if (album.darkImages.length > 0) { return album.darkImages[0].path; }
    return '';
  }

  private openAlbumSelect(): void {
    this.dispatch(coverConfigIntentShowSheet(coverConfigSheetAlbum()));
  }

  /** B1/B2：空串表示「无」（上游 onSelect(null)），非空串表示选中某相册。 */
  private selectAlbum(albumId: string): void {
    this.dispatch(coverConfigIntentSelectAlbum(albumId.length === 0 ? undefined : albumId));
    // 上游 CoverAlbumSelectSheet 的 onClick 是 onSelect 后紧跟 onDismissRequest。
    this.dispatch(coverConfigIntentDismissSheet());
  }

  /**
   * 上游 `CoverAlbumSelectSheet` 的 `onManage`：
   * `onIntent(DismissSheet)` 后 `onNavigateToCoverAlbums()`（`CoverConfigScreen.kt:343`）。
   *
   * 相册管理页已按上游拆成独立页 `CoverAlbumManagePage`，这里先关弹层再请宿主跳转。
   */
  private openCoverAlbumManage(): void {
    this.dispatch(coverConfigIntentDismissSheet());
    this.onOpenCoverAlbums();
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

  /**
   * 色行的 option 文案。上游 CoverConfigScreen.kt 用的是
   * "#" + Integer.toHexString(color).uppercase()，是 8 位 ARGB；本地这些字段存的是
   * 6 位 #RRGGBB（见 CoverSettingsRepository 的 coverColorToAndroidInt），
   * 所以这里只做大写规范化，不补 alpha 位，免得显示与实际存储不一致。
   */
  private colorOption(color: string): string {
    return color.toUpperCase();
  }

  build() {
    Column() {
      CollapsingSettingsHeader({ title: Strings.get('cover_config'), collapsed: this.collapsedHeader, onBack: () => this.onBack() })

      Scroll(this.settingsScroller) {
        Column() {
          UiSection({ title: '' }) {
            UiSwitch({
              title: Strings.get('only_wifi'), detail: Strings.get('only_wifi_summary'),
              value: this.uiState.settings.loadOnlyOnWifi ?? false,
              onChange: (value: boolean) => this.dispatch(coverConfigIntentSetLoadOnlyOnWifi(value))
            })
            UiAction({ title: '封面规则', detail: Strings.get('cover_rule_summary'), onSelect: () => this.openRuleSheet() })
            UiSwitch({
              title: Strings.get('use_default_cover'), detail: Strings.get('use_default_cover_s'),
              value: this.uiState.settings.useDefaultCover ?? false,
              onChange: (value: boolean) => this.dispatch(coverConfigIntentSetUseDefaultCover(value))
            })
            UiAction({ title: Strings.get('default_cover'), detail: this.albumSummary(), onSelect: () => this.openAlbumSelect() })
            UiSwitch({
              title: Strings.get('cover_show_shadow'),
              value: this.uiState.settings.showShadow ?? false,
              onChange: (value: boolean) => this.dispatch(coverConfigIntentSetShowShadow(value))
            })
            UiSwitch({
              title: Strings.get('cover_show_stroke'),
              value: this.uiState.settings.showStroke ?? true,
              onChange: (value: boolean) => this.dispatch(coverConfigIntentSetShowStroke(value))
            })
            UiSwitch({
              title: Strings.get('default_color'),
              value: this.uiState.settings.useDefaultColor ?? true,
              onChange: (value: boolean) => this.dispatch(coverConfigIntentSetUseDefaultColor(value))
            })
            UiSwitch({showDivider: false,
              title: Strings.get('cover_restrict_ratio'), detail: Strings.get('cover_restrict_ratio_summary'),
              value: this.uiState.settings.restrictCoverRatio ?? true,
              onChange: (value: boolean) => this.dispatch(coverConfigIntentSetRestrictCoverRatio(value))
            })
          }

          UiSection({ title: '' }) {
            UiChoice({
              title: Strings.get('cover_info_orientation'), options: ['竖向', Strings.get('screen_landscape')],
              selectedIndex: (this.uiState.settings.infoOrientation ?? '0') === '1' ? 1 : 0,
              onSelect: (index: number) => this.dispatch(coverConfigIntentSetInfoOrientation(index === 1 ? '1' : '0'))
            })
            UiChoice({showDivider: false,
              title: Strings.get('network_book_badge_setting'), options: ['全部显示', Strings.get('filter_hide_in_shelf'), Strings.get('filter_hide_same_name_author'), Strings.get('filter_show_not_in_shelf_only')],
              selectedIndex: this.uiState.settings.exploreFilterState ?? 0,
              onSelect: (index: number) => this.dispatch(coverConfigIntentSetExploreFilterState(index))
            })
          }

          UiSection({ title: Strings.get('day') }) {
            UiAction({
              title: '正文', option: this.colorOption(androidIntToCoverColor(this.uiState.settings.textColor ?? DEFAULT_TEXT_COLOR)),
              swatchColor: androidIntToCoverColor(this.uiState.settings.textColor ?? DEFAULT_TEXT_COLOR),
              swatchDisabled: this.uiState.settings.useDefaultColor ?? true,
              onSelect: () => this.openColorSheet(CoverColorField.Text)
            })
            UiAction({
              title: Strings.get('text_shadow_color'), option: this.colorOption(androidIntToCoverColor(this.uiState.settings.shadowColor ?? DEFAULT_TEXT_COLOR)),
              swatchColor: androidIntToCoverColor(this.uiState.settings.shadowColor ?? DEFAULT_TEXT_COLOR),
              swatchDisabled: !(this.uiState.settings.showShadow ?? false),
              onSelect: () => this.openColorSheet(CoverColorField.Shadow)
            })
            UiSwitch({
              title: Strings.get('cover_show_name'), detail: Strings.get('cover_show_name_summary'),
              value: this.uiState.settings.showName ?? true,
              onChange: (value: boolean) => this.dispatch(coverConfigIntentSetShowName(value))
            })
            UiSwitch({showDivider: false,
              title: Strings.get('cover_show_author'), detail: Strings.get('cover_show_author_summary'),
              value: this.uiState.settings.showAuthor ?? true,
              disabled: !(this.uiState.settings.showName ?? true),
              onChange: (value: boolean) => this.dispatch(coverConfigIntentSetShowAuthor(value))
            })
          }

          UiSection({ title: '夜间' }) {
            UiAction({
              title: '正文', option: this.colorOption(androidIntToCoverColor(this.uiState.settings.textColorDark ?? DEFAULT_TEXT_COLOR_DARK)),
              swatchColor: androidIntToCoverColor(this.uiState.settings.textColorDark ?? DEFAULT_TEXT_COLOR_DARK),
              swatchDisabled: this.uiState.settings.useDefaultColor ?? true,
              onSelect: () => this.openColorSheet(CoverColorField.TextDark)
            })
            UiAction({
              title: Strings.get('text_shadow_color'), option: this.colorOption(androidIntToCoverColor(this.uiState.settings.shadowColorDark ?? DEFAULT_TEXT_COLOR_DARK)),
              swatchColor: androidIntToCoverColor(this.uiState.settings.shadowColorDark ?? DEFAULT_TEXT_COLOR_DARK),
              swatchDisabled: !(this.uiState.settings.showShadow ?? false),
              onSelect: () => this.openColorSheet(CoverColorField.ShadowDark)
            })
            UiSwitch({
              title: Strings.get('cover_show_name'), detail: Strings.get('cover_show_name_summary'),
              value: this.uiState.settings.showNameDark ?? true,
              onChange: (value: boolean) => this.dispatch(coverConfigIntentSetShowNameDark(value))
            })
            UiSwitch({showDivider: false,
              title: Strings.get('cover_show_author'), detail: Strings.get('cover_show_author_summary'),
              value: this.uiState.settings.showAuthorDark ?? true,
              disabled: !(this.uiState.settings.showNameDark ?? true),
              onChange: (value: boolean) => this.dispatch(coverConfigIntentSetShowAuthorDark(value))
            })
          }
        }.width('100%').padding({ top: 6 })
      }.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false }).layoutWeight(1).scrollBar(BarState.Off).onScroll(() => this.updateHeader())
    }.width('100%').height('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
      .bindSheet(this.activeSheetKind().length > 0, this.CoverSettingsSheetContent(), {
        height: 620,
        dragBar: true,
        showClose: false,
        backgroundColor: this.themeColorSurfaceTertiary,
        onDisappear: () => this.dispatch(coverConfigIntentDismissSheet())
      })
  }

  /** 一个 bindSheet 承载所有设置页 sheet：按 activeSheet.kind 分支。 */
  @Builder
  private CoverSettingsSheetContent() {
    Column() {
      if (this.activeSheetKind() === 'Color') {
        // 取色面板：对应上游 ColorPickerSheet。四行色共用这一个分支，
        // 改哪个字段由 activeSheet.field 决定。
        UiColorSheet({
          title: this.colorFieldTitle(),
          initialColor: this.colorFieldValue(),
          resetColor: this.colorFieldDefault(),
          onCancel: () => this.dispatch(coverConfigIntentDismissSheet()),
          onConfirm: (color: string) => this.applyColor(color)
        })
      } else if (this.activeSheetKind() === 'Rule') {
        Row() {
          Text('封面规则').fontSize(HEADLINE_SMALL).fontWeight(FontWeight.Medium)
            .fontColor(this.themeColorTextPrimary).layoutWeight(1)
          Text('恢复默认').fontSize(LABEL_LARGE).fontColor(this.themeColorAccent)
            .onClick(() => this.dispatch(coverConfigIntentRestoreDefaultRule()))
          Text('保存').fontSize(LABEL_LARGE).fontColor(this.themeColorAccent).margin({ left: 18 })
            .onClick(() => this.dispatch(coverConfigIntentSaveRule()))
        }.width('100%').padding({ left: 18, right: 18, top: 8, bottom: 12 })

        Scroll() {
          Column() {
            Row() {
              Text('启用').fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary).layoutWeight(1)
              Toggle({ type: ToggleType.Checkbox, isOn: this.uiState.rule.enabled })
                .onChange((value: boolean) => this.dispatch(coverConfigIntentSetRuleEnabled(value)))
            }.width('100%').padding({ top: 8, bottom: 8 })

            Column() {
              Text('搜索 URL').fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
                .alignSelf(ItemAlign.Start).margin({ bottom: 6 })
              TextInput({ text: this.uiState.rule.searchUrl, placeholder: '搜索 URL' })
                .fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary)
                .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : this.themeColorSurfacePrimary)
                .borderRadius(8).padding(10)
                .onChange((value: string) => this.dispatch(coverConfigIntentSetRuleSearchUrl(value)))
            }.width('100%').margin({ bottom: 12 })

            Column() {
              Text('规则表达式').fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
                .alignSelf(ItemAlign.Start).margin({ bottom: 6 })
              TextArea({ text: this.uiState.rule.coverRule, placeholder: '规则表达式' })
                .width('100%').height(300).fontSize(BODY_SMALL).fontColor(this.themeColorTextPrimary)
                .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : this.themeColorSurfacePrimary)
                .borderRadius(8).padding(10)
                .onChange((value: string) => this.dispatch(coverConfigIntentSetRuleExpression(value)))
            }.width('100%')
          }.width('100%').padding({ left: 16, right: 16, top: 4 })
        }.edgeEffect(EdgeEffect.None).layoutWeight(1).scrollBar(BarState.Off)
      } else if (this.activeSheetKind() === 'Album') {
        // 上游 `CoverAlbumSelectSheet`：标题 `select_cover_album`，右上 `MediumTonalButton(Settings,
        // manage_cover_albums)` 进独立的管理页（`CoverConfigScreen.kt:337-346`）。
        Row() {
          Text(Strings.get('select_cover_album')).fontSize(HEADLINE_SMALL).fontWeight(FontWeight.Medium)
            .fontColor(this.themeColorTextPrimary).layoutWeight(1)
          // 上游 `MediumTonalButton` 图标态：40×40 全圆、图标 24dp、`surfaceContainerLow` 底、
          // `onSurfaceVariant` 内容色（与 `CoverAlbumManagePage` 的 `mediumTonalIconButton` 同口径）。
          Stack({ alignContent: Alignment.Center }) {
            AppGlyph({ name: 'settings', glyphSize: 24, tint: this.themeColorOnSurfaceVariant })
          }.width(40).height(40).borderRadius(20)
            .backgroundColor(this.themeColorSurfaceSecondary)
            .accessibilityText(Strings.get('manage_cover_albums'))
            .onClick(() => this.openCoverAlbumManage())
        }.width('100%').padding({ left: 18, right: 18, top: 8, bottom: 12 })

        Scroll() {
          Column({ space: 8 }) {
            // 上游 `CoverAlbumSelectionItem(name = cover_album_none, imagePath = null, counts = null,
            // selected = selectedId == null)`：没有副标题，选中打勾。
            Row({ space: 12 }) {
              CoverAlbumThumb({ path: '', w: 44, h: 60 })
              Column() {
                Text(Strings.get('cover_album_none')).fontSize(TITLE_SMALL)
                  .fontColor(this.themeColorTextPrimary).maxLines(1)
              }.alignItems(HorizontalAlign.Start).layoutWeight(1)
              if ((this.uiState.albumSelection.selectedAlbumId ?? '').length === 0) {
                AppGlyph({ name: 'profileCheck', glyphSize: 24, tint: this.themeColorPrimary })
              }
            }.width('100%').padding(12)
              .backgroundColor((this.uiState.albumSelection.selectedAlbumId ?? '').length === 0
                ? this.themeColorSecondaryContainer : this.themeColorSurfaceContainerHigh)
              .borderRadius(16)
              .onClick(() => { this.selectAlbum(''); })

            // 上游相册项：44×60 缩略图 + 名称 + 日夜计数 + 选中勾；空相册照样列出。
            ForEach(this.uiState.albumSelection.albums, (album: CoverAlbumItemUi) => {
              Row({ space: 12 }) {
                CoverAlbumThumb({ path: this.albumPreviewPath(album), w: 44, h: 60 })
                Column() {
                  Text(album.name).fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary).maxLines(1)
                  Text(Strings.format('cover_album_day_night_count',
                    [album.lightImages.length, album.darkImages.length]))
                    .fontSize(BODY_SMALL).fontColor(this.themeColorOnSurfaceVariant).margin({ top: 4 })
                }.alignItems(HorizontalAlign.Start).layoutWeight(1)
                if (this.uiState.albumSelection.selectedAlbumId === album.id) {
                  AppGlyph({ name: 'profileCheck', glyphSize: 24, tint: this.themeColorPrimary })
                }
              }.width('100%').padding(12)
                .backgroundColor(this.uiState.albumSelection.selectedAlbumId === album.id
                  ? this.themeColorSecondaryContainer : this.themeColorSurfaceContainerHigh)
                .borderRadius(16)
                .onClick(() => { this.selectAlbum(album.id); })
            }, (album: CoverAlbumItemUi) => album.id)
          }.width('100%').padding({ left: 16, right: 16, top: 4 })
        }.edgeEffect(EdgeEffect.None).layoutWeight(1).scrollBar(BarState.Off)
      }
    }.width('100%').height('100%').padding({ top: 8 })
  }
}

/**
 * 相册缩略图，对齐上游 `CoverAlbumSelectionItem` 里的
 * `Box(size(width 44.dp, height 60.dp) + clip(RoundedCornerShape(8.dp)), Center)`：
 * 有图 `AsyncImage(matchParentSize, Crop)`，无图 `AppIcon(Collections, null, onSurfaceVariant)`；
 * 上游这一层**不画背景**，图标直接浮在卡片底色上。
 */
@Component
struct CoverAlbumThumb {
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#45464F';
  @Prop path: string = '';
  @Prop w: number = 44;
  @Prop h: number = 60;
  build() {
    Stack({ alignContent: Alignment.Center }) {
      if (this.path.length > 0) {
        Image(this.path).width('100%').height('100%').objectFit(ImageFit.Cover)
          .borderRadius(8)
      } else {
        // 上游 `AppIcon(Icons.Outlined.Collections, null, tint = onSurfaceVariant)`，默认 24dp。
        AppGlyph({ name: 'folder', glyphSize: 24, tint: this.themeColorOnSurfaceVariant })
      }
    }.width(this.w).height(this.h).borderRadius(8).clip(true)
  }
}
