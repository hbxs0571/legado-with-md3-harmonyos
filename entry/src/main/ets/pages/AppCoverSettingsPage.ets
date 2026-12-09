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
import { CoverAlbumImageUi, CoverAlbumItemUi } from '../domain/contract/CoverAlbumContract';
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
import { BODY_SMALL, HEADLINE_SMALL, LABEL_LARGE, LABEL_LARGE_EMPHASIZED, LABEL_MEDIUM, TITLE_MEDIUM, TITLE_SMALL } from '../components/typography/TypographyTokens';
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
 * - 上游相册管理是独立页面（`CoverAlbumManageScreen`），本地塞进同一个 sheet 的
 *   `albumView` 分支里（选择 → 管理 → 编辑器 → 名称输入），管理动作仍走
 *   `CoverAlbumRepository`，做完调容器的 `refresh()` 重取。
 */
@Component
export struct AppCoverSettingsPage {
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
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
  @State collapsedHeader: boolean = false;
  @State uiState: CoverConfigUiState = emptyCoverConfigUiState();
  /**
   * 相册 sheet 内部再用 albumView 分四层：select（选择）/ manage（管理页）/
   * editor（图片编辑器）/ name（新建·改名输入）。切换时 activeSheet 保持 Album
   * 不变，bindSheet 的 isShow 就一直为 true，不会因为分支切换被 onDisappear 关掉。
   */
  @State albumView: string = 'select';
  /** 'create' | 'rename'，与上游 CoverAlbumDialog.Create / Rename 对应。 */
  @State nameDialogMode: string = '';
  @State nameDraft: string = '';
  /** 改名/编辑器正在操作的相册 id。 */
  @State editingAlbumId: string = '';
  /** 编辑器页签：0 白天、1 夜间，对应上游 selectedTab（CoverAlbumManageScreen.kt:306-307）。 */
  @State editorTab: number = 0;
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
    if (album === undefined) { return '应用内置封面'; }
    return `${album.name} · 日间 ${album.lightImages.length} · 夜间 ${album.darkImages.length}`;
  }

  /** 上游 `CoverAlbumSelectSheet`：白天优先，取不到再取夜间。 */
  private albumPreviewPath(album: CoverAlbumItemUi): string {
    if (album.lightImages.length > 0) { return album.lightImages[0].path; }
    if (album.darkImages.length > 0) { return album.darkImages[0].path; }
    return '';
  }

  private openAlbumSelect(): void {
    this.albumView = 'select';
    this.dispatch(coverConfigIntentShowSheet(coverConfigSheetAlbum()));
  }

  /** B1/B2：空串表示「无」（上游 onSelect(null)），非空串表示选中某相册。 */
  private selectAlbum(albumId: string): void {
    this.dispatch(coverConfigIntentSelectAlbum(albumId.length === 0 ? undefined : albumId));
    // 上游 CoverAlbumSelectSheet 的 onClick 是 onSelect 后紧跟 onDismissRequest。
    this.dispatch(coverConfigIntentDismissSheet());
  }

  /** 相册管理动作做完重取一次容器里的相册列表。 */
  private refreshAlbums(): void {
    this.model?.refresh();
  }

  /** B3/B6：新建与改名共用同一个名字输入视图（上游共用 saveName）。 */
  private openNameDialog(mode: string, albumId: string, name: string): void {
    this.nameDialogMode = mode;
    this.editingAlbumId = albumId;
    this.nameDraft = name;
    this.albumView = 'name';
  }

  private async saveAlbumName(): Promise<void> {
    const name = this.nameDraft.trim();
    if (name.length === 0) {
      this.showToast('相册名称不能为空');
      return;
    }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    if (this.nameDialogMode === 'rename') {
      await appContainer().coverAlbum.renameAlbum(context, this.editingAlbumId, name);
    } else {
      await appContainer().coverAlbum.createAlbum(context, name);
    }
    this.refreshAlbums();
    this.albumView = 'manage';
  }

  /** B7：删除相册的二次确认，文案带相册名（上游 cover_album_delete_confirmation(name)）。 */
  private confirmDeleteAlbum(albumId: string, name: string): void {
    this.getUIContext().showAlertDialog({
      title: '删除相册',
      message: `删除相册「${name}」？该相册中的图片也会被删除`,
      autoCancel: true,
      primaryButton: { value: '删除', action: () => { this.doDeleteAlbum(albumId); } },
      secondaryButton: { value: '取消', fontColor: this.themeColorTextTertiary, action: () => {} }
    });
  }

  private async doDeleteAlbum(albumId: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    await appContainer().coverAlbum.deleteAlbum(context, albumId);
    this.refreshAlbums();
  }

  /** B5 点卡片进 B8 编辑器：默认停在白天页签。 */
  private openEditor(albumId: string): void {
    this.editingAlbumId = albumId;
    this.editorTab = 0;
    this.albumView = 'editor';
  }

  private currentEditorAlbum(): CoverAlbumItemUi | undefined {
    return this.uiState.albumSelection.albums.find(
      (item: CoverAlbumItemUi) => item.id === this.editingAlbumId);
  }

  /** B8：按当前页签取那一套图（isDark = selectedTab == 1，上游 :328）。 */
  private editorImages(): CoverAlbumImageUi[] {
    const album = this.currentEditorAlbum();
    if (album === undefined) { return []; }
    return this.editorTab === 1 ? album.darkImages : album.lightImages;
  }

  /** B9：添加图片只加到当前页签那一套。 */
  private async addEditorImages(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    await appContainer().coverAlbum.addImages(context, this.editingAlbumId, this.editorTab === 1);
    this.refreshAlbums();
  }

  /** B10：删除单图不弹确认（与 B7 删相册不同，上游 :358-376）。 */
  private async removeEditorImage(imageId: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    await appContainer().coverAlbum.removeImage(
      context, this.editingAlbumId, this.editorTab === 1, imageId);
    this.refreshAlbums();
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
        if (this.albumView === 'select') {
          // B1/B2：选择 sheet。顶栏「管理相册」进管理页，对应上游 onManage。
          Row() {
            Text('选择封面相册').fontSize(HEADLINE_SMALL).fontWeight(FontWeight.Medium)
              .fontColor(this.themeColorTextPrimary).layoutWeight(1)
            Text('管理相册').fontSize(LABEL_LARGE).fontColor(this.themeColorAccent)
              .onClick(() => this.albumView = 'manage')
          }.width('100%').padding({ left: 18, right: 18, top: 8, bottom: 12 })

          Scroll() {
            Column() {
              // B1「无」项：清空选择、不使用任何相册（上游写 null，本地写空串）。
              Row() {
                CoverAlbumThumb({ path: '', w: 44, h: 60 })
                Column() {
                  Text('无').fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
                  Text('不使用相册，回落到随机默认封面').fontSize(BODY_SMALL)
                    .fontColor(this.themeColorTextTertiary).margin({ top: 4 })
                }.alignItems(HorizontalAlign.Start).layoutWeight(1).margin({ left: 12 })
                if ((this.uiState.albumSelection.selectedAlbumId ?? '').length === 0) {
                  AppGlyph({ name: 'profileCheck', glyphSize: 18, tint: this.themeColorAccent })
                }
              }.width('100%').padding(10).margin({ bottom: 8 })
                .backgroundColor(this.themeColorSurfaceSecondary).borderRadius(12)
                .onClick(() => { this.selectAlbum(''); })

              // B2 相册项：44×60 缩略图 + 名称 + 日夜计数 + 选中勾；B14 空相册照样列出。
              ForEach(this.uiState.albumSelection.albums, (album: CoverAlbumItemUi) => {
                Row() {
                  CoverAlbumThumb({ path: this.albumPreviewPath(album), w: 44, h: 60 })
                  Column() {
                    Text(album.name.length > 0 ? album.name : '未命名相册').fontSize(TITLE_MEDIUM)
                      .fontColor(this.themeColorTextPrimary).maxLines(1)
                    Text(`日间 ${album.lightImages.length} · 夜间 ${album.darkImages.length}`)
                      .fontSize(BODY_SMALL).fontColor(this.themeColorTextTertiary).margin({ top: 4 })
                  }.alignItems(HorizontalAlign.Start).layoutWeight(1).margin({ left: 12 })
                  if (this.uiState.albumSelection.selectedAlbumId === album.id) {
                    AppGlyph({ name: 'profileCheck', glyphSize: 18, tint: this.themeColorAccent })
                  }
                }.width('100%').padding(10).margin({ bottom: 8 })
                  .backgroundColor(this.themeColorSurfaceSecondary).borderRadius(12)
                  .onClick(() => { this.selectAlbum(album.id); })
              }, (album: CoverAlbumItemUi) => album.id)
            }.width('100%').padding({ left: 16, right: 16, top: 4 })
          }.edgeEffect(EdgeEffect.None).layoutWeight(1).scrollBar(BarState.Off)
        } else if (this.albumView === 'manage') {
          // B3/B4/B5/B6/B7：管理页。顶栏返回选择 sheet、右侧「+」新建。
          Row() {
            Text('返回').fontSize(LABEL_LARGE).fontColor(this.themeColorAccent)
              .onClick(() => this.albumView = 'select')
            Text('封面相册').fontSize(HEADLINE_SMALL).fontWeight(FontWeight.Medium)
              .fontColor(this.themeColorTextPrimary).layoutWeight(1).textAlign(TextAlign.Center)
            Stack({ alignContent: Alignment.Center }) {
              AppGlyph({ name: 'add', glyphSize: 20, tint: this.themeColorAccent })
            }.width(32).height(32)
              .onClick(() => this.openNameDialog('create', '', ''))
              // 上游取 CoverAlbumManageScreen.kt:138 cover_album_create
              .accessibilityText(Strings.get('cover_album_create'))
          }.width('100%').padding({ left: 18, right: 18, top: 8, bottom: 12 })

          if (this.uiState.albumSelection.albums.length === 0) {
            // B4 空态：仅整个列表为空时出现，居中集合图标 + 一行提示。
            Column() {
              AppGlyph({ name: 'folder', glyphSize: 48, tint: this.themeColorTextTertiary })
              Text('暂无相册').fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
                .margin({ top: 12 })
            }.width('100%').height('100%').justifyContent(FlexAlign.Center)
          } else {
            Scroll() {
              Column() {
                ForEach(this.uiState.albumSelection.albums, (album: CoverAlbumItemUi) => {
                  // B5 管理页卡片：缩略图 64×88（与选择 sheet 的 44×60 是上游实测的两套尺寸）。
                  Row() {
                    CoverAlbumThumb({ path: this.albumPreviewPath(album), w: 64, h: 88 })
                    Column() {
                      Text(album.name.length > 0 ? album.name : '未命名相册').fontSize(TITLE_MEDIUM)
                        .fontColor(this.themeColorTextPrimary).maxLines(1)
                      Text(`日间 ${album.lightImages.length} · 夜间 ${album.darkImages.length}`)
                        .fontSize(BODY_SMALL).fontColor(this.themeColorTextTertiary).margin({ top: 4 })
                      if (this.uiState.albumSelection.selectedAlbumId === album.id) {
                        Text('使用中').fontSize(BODY_SMALL).fontColor(this.themeColorAccent).margin({ top: 4 })
                      }
                    }.alignItems(HorizontalAlign.Start).layoutWeight(1).margin({ left: 12 })
                  }.width('100%').padding(10).margin({ bottom: 8 })
                    .backgroundColor(this.themeColorSurfaceSecondary).borderRadius(12)
                    .onClick(() => this.openEditor(album.id))

                  // B6 改名（铅笔）、B7 删除（垃圾桶，带二次确认）。
                  // 描述取自上游 `CoverAlbumManageScreen.kt:287`/`:292` 的 contentDescription。
                  Row() {
                    Stack({ alignContent: Alignment.Center }) {
                      AppGlyph({ name: 'pencil', glyphSize: 18, tint: this.themeColorTextSecondary })
                    }.width(32).height(32)
                      .accessibilityText(Strings.get('cover_album_rename'))
                      .onClick(() => this.openNameDialog('rename', album.id, album.name))
                    Stack({ alignContent: Alignment.Center }) {
                      AppGlyph({ name: 'delete', glyphSize: 18, tint: this.themeColorTextSecondary })
                    }.width(32).height(32).margin({ left: 8 })
                      .accessibilityText(Strings.get('cover_album_delete'))
                      .onClick(() => this.confirmDeleteAlbum(album.id, album.name))
                  }.width('100%').justifyContent(FlexAlign.End).margin({ bottom: 16 })
                }, (album: CoverAlbumItemUi) => album.id)
              }.width('100%').padding({ left: 16, right: 16, top: 4 })
            }.edgeEffect(EdgeEffect.None).layoutWeight(1).scrollBar(BarState.Off)
          }
        } else if (this.albumView === 'editor') {
          // B8/B9/B10：图片编辑器，日夜两套独立列表。
          Row() {
            Text('返回').fontSize(LABEL_LARGE).fontColor(this.themeColorAccent)
              .onClick(() => this.albumView = 'manage')
            Text(this.currentEditorAlbum()?.name ?? '相册').fontSize(HEADLINE_SMALL).fontWeight(FontWeight.Medium)
              .fontColor(this.themeColorTextPrimary).layoutWeight(1).textAlign(TextAlign.Center)
            AppGlyph({ name: 'add', glyphSize: 20, tint: this.themeColorAccent })
              .onClick(() => { this.addEditorImages(); })
              .accessibilityText(Strings.get('cover_album_add_images'))
          }.width('100%').padding({ left: 18, right: 18, top: 8, bottom: 12 })

          // B8 页签：默认白天（0）；切换后下方网格换成另一套图。
          Row() {
            Text(Strings.get('day')).fontSize(LABEL_LARGE_EMPHASIZED)
              .fontColor(this.editorTab === 0 ? this.themeColorAccent : this.themeColorTextTertiary)
              .layoutWeight(1).textAlign(TextAlign.Center).padding({ top: 8, bottom: 8 })
              .onClick(() => this.editorTab = 0)
            Text('夜间').fontSize(LABEL_LARGE_EMPHASIZED)
              .fontColor(this.editorTab === 1 ? this.themeColorAccent : this.themeColorTextTertiary)
              .layoutWeight(1).textAlign(TextAlign.Center).padding({ top: 8, bottom: 8 })
              .onClick(() => this.editorTab = 1)
          }.width('100%').margin({ bottom: 8 })

          Scroll() {
            Flex({ wrap: FlexWrap.Wrap }) {
              ForEach(this.editorImages(), (image: CoverAlbumImageUi) => {
                Stack({ alignContent: Alignment.TopEnd }) {
                  Image(image.path).width(76).aspectRatio(5 / 7).objectFit(ImageFit.Cover)
                    .borderRadius(8)
                  // B10 删除单图：右上角「×」，不弹确认。
                  Stack({ alignContent: Alignment.Center }) {
                    AppGlyph({ name: 'profileClose', glyphSize: 14, tint: '#FFFFFF' })
                  }.width(22).height(22).borderRadius(11).backgroundColor('#66000000')
                    .onClick(() => { this.removeEditorImage(image.id); })
                }.width(76).margin({ right: 8, bottom: 8 })
              }, (image: CoverAlbumImageUi) => image.id)
              Text(Strings.get('cover_album_add_images')).fontSize(LABEL_LARGE).fontColor(this.themeColorAccent)
                .padding({ left: 12, right: 12, top: 10, bottom: 10 })
                .onClick(() => { this.addEditorImages(); })
            }.width('100%').padding({ left: 16, right: 16, top: 4 })
          }.edgeEffect(EdgeEffect.None).layoutWeight(1).scrollBar(BarState.Off)
        } else {
          // B3/B6 名称输入：上游新建与改名共用 saveName；showAlertDialog 带不了输入框，
          // 所以用这一层页面内面板（上游 :420-449 的 CoverAlbumNameDialog）。
          Column() {
            Text(this.nameDialogMode === 'rename' ? '重命名相册' : '新建相册')
              .fontSize(HEADLINE_SMALL).fontWeight(FontWeight.Medium)
              .fontColor(this.themeColorTextPrimary).margin({ bottom: 16 })
            TextInput({ text: this.nameDraft, placeholder: '相册名称' })
              .fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary)
              .backgroundColor(this.themeColorSurfacePrimary).borderRadius(8).padding(10)
              .onChange((value: string) => this.nameDraft = value)
            Row() {
              Text('取消').fontSize(LABEL_LARGE).fontColor(this.themeColorTextSecondary)
                .layoutWeight(1).textAlign(TextAlign.Center).padding({ top: 12, bottom: 12 })
                .onClick(() => this.albumView = 'manage')
              Text(Strings.get('dialog_confirm')).fontSize(LABEL_LARGE).fontColor(this.themeColorAccent)
                .layoutWeight(1).textAlign(TextAlign.Center).padding({ top: 12, bottom: 12 })
                .onClick(() => { this.saveAlbumName(); })
            }.width('100%').margin({ top: 20 })
          }.width('100%').padding(24)
        }
      }
    }.width('100%').height('100%').padding({ top: 8 })
  }
}

/** 相册缩略图：有图裁切铺满，无图显示集合图标。选择 sheet 44×60、管理页 64×88 由调用方传。 */
@Component
struct CoverAlbumThumb {
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @Prop path: string = '';
  @Prop w: number = 44;
  @Prop h: number = 60;
  build() {
    Stack({ alignContent: Alignment.Center }) {
      if (this.path.length > 0) {
        Image(this.path).width('100%').height('100%').objectFit(ImageFit.Cover)
          .borderRadius(8)
      } else {
        AppGlyph({ name: 'folder', glyphSize: 28, tint: this.themeColorTextTertiary })
      }
    }.width(this.w).height(this.h).borderRadius(8).backgroundColor('#2A2B32').clip(true)
  }
}
