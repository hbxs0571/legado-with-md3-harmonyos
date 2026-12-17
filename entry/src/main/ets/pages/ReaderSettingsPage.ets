import {
  ReaderBackgroundStyle, READER_BACKGROUND_STYLES, READER_STYLE_PRESET_COUNT
} from '../data/repository/ReaderSettingsRepository';
import { ReaderFontEntry, ReaderFontRepository } from '../data/repository/ReaderFontRepository';
import { READER_MENU_SLIDER_DRAGGING } from '../lib/AppStateKeys';
import { ReaderSettingsRepository } from '../data/repository/ReaderSettingsRepository';
import { fileIo, picker } from '@kit.CoreFileKit';
import { Context } from '@kit.AbilityKit';
import { accessibility } from '@kit.AccessibilityKit';
import { READER_COLUMN_MODE_TITLES, readerColumnModeTitle } from '../data/model/ReaderColumnMode';
import { UiSwitchControl } from '../components/UiSwitchControl';
import { UiMenuItem, UiMenuPanel } from '../components/UiMenu';
import { UiColorSheet } from '../components/settings/UiColorSheet';
import { AppGlyph } from '../components/AppGlyph';
import { UiColorModeRow } from '../components/settings/UiColorModeRow';
// G-08：应用级「阅读界面」页（上游 ReadConfigScreen.kt）用全尺寸族设置行，
// 与 components/settings/ 下的 Ui* 族、OtherSettingsPage.ets 同一套样板。
import { UiSection } from '../components/settings/UiSection';
import { UiSwitch } from '../components/settings/UiSwitch';
import { UiSlider } from '../components/settings/UiSlider';
import { UiDropdown } from '../components/settings/UiDropdown';
import { UiAction } from '../components/settings/UiAction';
import { CollapsingSettingsHeader } from '../components/CollapsingSettingsHeader';
import { HEADER_COLLAPSE_THRESHOLD, HEADER_EXPAND_THRESHOLD } from '../components/UiTokens';
import { ReaderHighlightRule } from '../model/ReaderHighlightRule';
import { ReaderHighlightRuleRepository } from '../data/repository/ReaderHighlightRuleRepository';
import { ReaderHighlightRuleSheet } from './ReaderHighlightRuleSheet';
import {
  defaultReaderSelectionMenuItems,
  parseReaderSelectionMenuConfig,
  ReaderSelectionMenuItem,
  serializeReaderSelectionMenuConfig
} from '../data/model/ReaderSelectionMenu';
import {
  ReaderActionOption, ReaderBottomActionConfig, READER_ACTION_OPTIONS,
  READER_LOCAL_BOTTOM_ACTION_DEFAULTS, READER_LOCAL_TOP_ACTION_DEFAULTS,
  ReaderInfoSettings, DEFAULT_READER_INFO_SETTINGS, ReaderPaddingSettings, DEFAULT_READER_PADDING_SETTINGS,
  copyReaderPaddingSettings, updateReaderInfoSettings,
  READER_CLICK_REGION_ACTIONS, READER_CLICK_REGION_DEFAULTS
} from '../data/repository/ReaderSettingsRepository';
import { readCardStyleSnapshot, resolveCardCornerRadius } from '../data/model/ThemeCardStyle';
import curves from '@ohos.curves';
import { ReaderSheetShell } from '../components/ReaderSheetShell';
import { BODY_LARGE, BODY_MEDIUM, BODY_SMALL, BODY_SMALL_EMPHASIZED, HEADLINE_SMALL, LABEL_LARGE, LABEL_MEDIUM, LABEL_MEDIUM_EMPHASIZED, LABEL_SMALL, TITLE_MEDIUM, TITLE_SMALL, TITLE_SMALL_EMPHASIZED } from '../components/typography/TypographyTokens';
import { appContainer } from '../di/AppContainer';
import {
  ReaderSettingsUiState, ReaderSettingsIntent, ReaderSettingsIntentKind,
  defaultReaderSettingsUiState, readerSettingsIntentAdaptSpecialStyleChanged, readerSettingsIntentAnimationSpeedChanged,
  readerSettingsIntentAutoChangeSourceChanged, readerSettingsIntentAutoSuggestDayNightChanged, readerSettingsIntentBackgroundColorChanged,
  readerSettingsIntentBackgroundImageChanged, readerSettingsIntentBgAlphaChanged, readerSettingsIntentBookmarkBadgeSizeChanged,
  readerSettingsIntentBottomActionTextChanged, readerSettingsIntentBottomActionsChanged, readerSettingsIntentBottomIconStyleChanged,
  readerSettingsIntentBottomItemsPerRowChanged, readerSettingsIntentBottomRowCountChanged, readerSettingsIntentBrightnessVwPosChanged,
  readerSettingsIntentChineseConverterTypeChanged, readerSettingsIntentClickImageBehaviorChanged, readerSettingsIntentClickRegionActionsChanged,
  readerSettingsIntentDarkStatusIconChanged, readerSettingsIntentDefaultSourceChangeAllChanged, readerSettingsIntentDisableReturnKeyChanged,
  readerSettingsIntentDottedBaseChanged, readerSettingsIntentDottedLineChanged, readerSettingsIntentDottedRatioChanged,
  readerSettingsIntentDoubleHorizontalPageChanged, readerSettingsIntentExpandTextMenuChanged, readerSettingsIntentEyeProtectionAutoNightChanged,
  readerSettingsIntentEyeProtectionEnabledChanged, readerSettingsIntentEyeProtectionEndTimeChanged, readerSettingsIntentEyeProtectionIntensityChanged,
  readerSettingsIntentEyeProtectionScheduleChanged, readerSettingsIntentEyeProtectionStartTimeChanged, readerSettingsIntentEyeProtectionToggle,
  readerSettingsIntentFloatingIconsChanged, readerSettingsIntentFontSizeChanged, readerSettingsIntentHideNavigationBarChanged,
  readerSettingsIntentHideStatusBarChanged, readerSettingsIntentInfoSettingsChanged, readerSettingsIntentKeepLightChanged,
  readerSettingsIntentKeyPageOnLongPressChanged, readerSettingsIntentLetterSpacingChanged, readerSettingsIntentLineSpacingChanged,
  readerSettingsIntentMaxLengthWithNoTocChanged, readerSettingsIntentMenuAlphaChanged, readerSettingsIntentMouseWheelPageChanged,
  readerSettingsIntentMoveBackgroundStyle, readerSettingsIntentNextKeysChanged, readerSettingsIntentNoAnimScrollPageChanged,
  readerSettingsIntentOptimizeRenderChanged, readerSettingsIntentPaddingDisplayCutoutsChanged, readerSettingsIntentPaddingSettingsChanged,
  readerSettingsIntentPageAnimationChanged, readerSettingsIntentPageAnimationEInkChanged, readerSettingsIntentPageTouchSlopChanged,
  readerSettingsIntentPaperChanged, readerSettingsIntentParagraphIndentCountChanged, readerSettingsIntentParagraphSpacingChanged,
  readerSettingsIntentPickBackgroundImage, readerSettingsIntentPickBookmarkBadgeImage, readerSettingsIntentPrevKeysChanged,
  readerSettingsIntentProgressBehaviorChanged, readerSettingsIntentReadAloudDetachReminderEnabledChanged, readerSettingsIntentReadBarStyleChanged,
  readerSettingsIntentReadBodyToLhChanged, readerSettingsIntentReadMenuAccentColorChanged, readerSettingsIntentReadMenuAccentColorNightChanged,
  readerSettingsIntentReadMenuBgColorChanged, readerSettingsIntentReadMenuBgColorNightChanged, readerSettingsIntentReadMenuBlurAlphaChanged,
  readerSettingsIntentReadMenuBlurColorChanged, readerSettingsIntentReadMenuBlurColorNightChanged, readerSettingsIntentReadMenuBlurRadiusChanged,
  readerSettingsIntentReadMenuBorderColorChanged, readerSettingsIntentReadMenuBorderColorNightChanged, readerSettingsIntentReadMenuBorderWidthChanged,
  readerSettingsIntentReadMenuBottomBarBlurModeChanged, readerSettingsIntentReadMenuBottomBarBlurStyleChanged, readerSettingsIntentReadMenuBottomBarLiquidGlassButtonsChanged,
  readerSettingsIntentReadMenuBottomCornerRadiusChanged, readerSettingsIntentReadMenuColorModeChanged, readerSettingsIntentReadMenuContainerColorChanged,
  readerSettingsIntentReadMenuContainerColorNightChanged, readerSettingsIntentReadMenuFloatingBottomBarChanged, readerSettingsIntentReadMenuFloatingIconLiquidGlassChanged,
  readerSettingsIntentReadMenuPaletteStyleChanged, readerSettingsIntentReadMenuTextColorChanged, readerSettingsIntentReadMenuTextColorNightChanged,
  readerSettingsIntentReadMenuTopBarBlurModeChanged, readerSettingsIntentReadMenuTopBarBlurStyleChanged, readerSettingsIntentReadMenuTopBarLiquidGlassButtonsChanged,
  readerSettingsIntentReadMenuTopBarMergeButtonsChanged, readerSettingsIntentReadMenuTopBarTitleCapsuleChanged, readerSettingsIntentReadSliderModeChanged,
  readerSettingsIntentReadUrlInBrowserChanged, readerSettingsIntentReadingAnchorEnabledChanged, readerSettingsIntentRemoveBackgroundStyle,
  readerSettingsIntentRemoveSameTitleChanged, readerSettingsIntentResetBookmarkBadgeImage, readerSettingsIntentScreenOrientationChanged,
  readerSettingsIntentSelectTextChanged, readerSettingsIntentSelectVibratorChanged, readerSettingsIntentShadowDxChanged,
  readerSettingsIntentShadowDyChanged, readerSettingsIntentShadowRadiusChanged, readerSettingsIntentShareLayoutChanged,
  readerSettingsIntentShowBrightnessViewChanged, readerSettingsIntentShowMenuIconChanged, readerSettingsIntentShowReadTitleAdditionChanged,
  readerSettingsIntentShowSelectMenuIconChanged, readerSettingsIntentShowTitleBarIconsChanged, readerSettingsIntentSliderVibratorChanged,
  readerSettingsIntentSwipeToAddBookmarkChanged, readerSettingsIntentSystemTypefacesChanged, readerSettingsIntentTextAccentColorChanged,
  readerSettingsIntentTextBoldChanged, readerSettingsIntentTextBottomJustifyChanged, readerSettingsIntentTextColorChanged,
  readerSettingsIntentTextFontChanged, readerSettingsIntentTextFullJustifyChanged, readerSettingsIntentTextItalicChanged,
  readerSettingsIntentTextSelectMenuConfigChanged, readerSettingsIntentTextShadowChanged, readerSettingsIntentTextShadowColorChanged,
  readerSettingsIntentThemeGridColumnsChanged, readerSettingsIntentTitleBarCompactChanged, readerSettingsIntentTitleBarCustomIconsChanged,
  readerSettingsIntentTitleBarIconPositionChanged, readerSettingsIntentTitleBarIconStyleChanged, readerSettingsIntentTitleBarModeChanged,
  readerSettingsIntentTitleBoldChanged, readerSettingsIntentTitleColorChanged, readerSettingsIntentTitleFontChanged,
  readerSettingsIntentTitleLineSpacingChanged, readerSettingsIntentTitleModeChanged, readerSettingsIntentTitleSegDistanceChanged,
  readerSettingsIntentTitleSegFlagChanged, readerSettingsIntentTitleSegScalingChanged, readerSettingsIntentTitleSegTypeChanged,
  readerSettingsIntentTitleSizeChanged, readerSettingsIntentTitleSizeRelativeChanged, readerSettingsIntentTitleSpacingChanged,
  readerSettingsIntentToggleNightMode, readerSettingsIntentTopActionsChanged, readerSettingsIntentUnavailableAction,
  readerSettingsIntentUnderlineChanged, readerSettingsIntentUnderlineColorChanged, readerSettingsIntentUnderlineExtendChanged,
  readerSettingsIntentUnderlineHeightChanged, readerSettingsIntentUnderlinePaddingChanged, readerSettingsIntentUpdateBackgroundStyle,
  readerSettingsIntentUseNewTocSheetChanged, readerSettingsIntentUseUnderlineChanged, readerSettingsIntentUseZhLayoutChanged,
  readerSettingsIntentVolumeKeyPageChanged, readerSettingsIntentVolumeKeyPageOnPlayChanged
} from '../domain/contract/ReaderSettingsContract';
import { Strings } from '../lib/Strings';

/** 下拉面板宽，与 `components/settings/UiDropdown.ets` 的 DROPDOWN_MENU_WIDTH 同口径。 */
const DROPDOWN_MENU_WIDTH: number = 260;

/**
 * 拖拽抬升：把「阴影半径」做成可插值属性。
 * 上游 `ui/widget/components/ReorderableConfigList.kt:89` 与
 * `ui/book/read/sheet/TextSelectMenuConfigSheet.kt:183/237` 都用
 * `val elevation by animateDpAsState(if (dragging) 4.dp else 0.dp)`——按下开始拖拽后
 * 阴影不是瞬间出现/消失，而是逐帧从 0 长到 4dp、松手再逐帧退回。
 * ArkUI 的 `.shadow()` 参数变化默认是跳变，所以用 `@AnimatableExtend` 声明成可动画属性，
 * 配合 `.animation({ duration: 120, curve: Curve.EaseOut })` 逐帧重算半径。
 * 颜色与偏移不参与插值：上游只插值 elevation，颜色是固定的黑。
 */
@AnimatableExtend(Row)
function dragLiftShadowRadius(radius: number) {
  .shadow({ radius: radius, color: radius > 0 ? '#66000000' : '#00000000', offsetX: 0, offsetY: 4 })
}


type ReaderInfoSlot = 'headerLeft' | 'headerMiddle' | 'headerRight' | 'footerLeft' | 'footerMiddle' | 'footerRight';
type ReaderFontTarget = 'body' | 'title' | 'header' | 'footer';

const READ_INFO_TIP_VALUES: number[] = [0, 7, 1, 12, 17, 2, 3, 15, 13, 14, 10, 4, 5, 11, 6, 8, 16, 9, 19, 20, 18];
const READER_INFO_COLOR_VALUES: number[] = [0, -1, -16777216, -8355712, -65536, -16711936, -16776961];
const READER_INFO_COLOR_CHOICES: string[] = ['跟随正文', '白色', '黑色', '灰色', '红色', '绿色', '蓝色'];
// 页眉/页脚「颜色」双色行的预设色板，去掉「跟随正文」（由 UiColorModeRow 的 showFollow 单独提供）。
const READER_INFO_COLOR_HEX: string[] = ['#FFFFFF', '#000000', '#808080', '#FF0000', '#00FF00', '#0000FF'];
const CLICK_REGION_NAMES: string[] = ['左上', '上中', '右上', '左中', '中间', '右中', '左下', '下中', '右下'];
// 排版页四个子页，顺序对齐上游 TypographyTabs：正文 → 标题 → 页眉 → 页脚。
/** 底栏按钮配置行的高度（含 8dp 下间距），拖拽换位按这个步长判定。 */
const BOTTOM_ACTION_ROW_HEIGHT: number = 68;
const TYPOGRAPHY_PAGE_LABELS: string[] = ['正文', '标题', '页眉', '页脚'];
const READER_BODY_WEIGHT_VALUES: number[] = [300, 400, 500, 700, 900];
// 标题取色候选：正文用的八色之外补上深浅两端，「跟随正文」由单独一行入口负责（空串不能画成色块）。
const READER_TITLE_COLORS: string[] = ['#38383B', '#000000', '#3C3F43', '#FFFFFF', '#D8D8DC', '#ADADAD', '#FF8C00', '#5A8DEE'];
// 上游 paletteStyle_value（values/array_values.xml:101-111）九项；索引 0 是「跟随系统」，
// 用空串承载（SystemMenuPage.kt:277-291 的 entryValues 第一个元素就是 ""）。
const MENU_PALETTE_VALUES: string[] = ['', 'tonalSpot', 'neutral', 'vibrant', 'expressive',
  'rainbow', 'fruitSalad', 'monochrome', 'fidelity', 'content'];
interface ReaderTextMenuEntry {
  id: string;
  title: string;
  group: number;
}
const READER_TEXT_MENU_DEFAULTS: ReaderTextMenuEntry[] = [
  { id: 'menu_copy', title: '复制', group: 0 },
  { id: 'menu_share_str', title: '分享', group: 0 },
  { id: 'menu_browser', title: '浏览器', group: 0 },
  { id: 'menu_aloud', title: '朗读', group: 0 },
  { id: 'menu_bookmark', title: '书签', group: 0 },
  { id: 'menu_mark', title: '笔记', group: 0 },
  { id: 'menu_dict', title: '字典', group: 0 },
  { id: 'menu_replace', title: '替换', group: 0 },
  { id: 'menu_edit', title: '编辑', group: 0 },
  { id: 'menu_ai_clean', title: 'AI 净化', group: 0 },
  { id: 'menu_ai_rewrite', title: 'AI 改写', group: 0 },
  { id: 'menu_search_content', title: '全文搜索', group: 0 },
  { id: 'menu_insert_bgm_before', title: '插入(前)', group: 0 },
  { id: 'menu_insert_bgm_after', title: '插入(后)', group: 0 }
];

interface ReaderMenuSettingsEntry {
  title: string;
  detail: string;
  section?: boolean;
}

interface ReaderUiSection {
  title: string;
  items: ReaderMenuSettingsEntry[];
}

@Component
export struct ReaderSettingsPage {
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  // 批 2：rsetChipBgAlt 改走 surfaceContainerHigh；原 struct 未声明该键，补上（草野夜档真值）。
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#282B24';
  // 批 2：rset 选中态与轨道改走真色位，默认值取本地默认配色「草野」夜档真值。
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#404A33';
  @StorageProp('themeColorOnSecondaryContainer') themeColorOnSecondaryContainer: string = '#DCE7C8';
  @StorageProp('themeColorOutlineVariant') themeColorOutlineVariant: string = '#44483D';
  @StorageProp('themeCardBackground') themeCardBackground: string = '';
  // 阅读设置页的两种形态共用同一批行组件：阅读器内浮层（asSheet=true，压在纸面上，
  // 保持深色）与设置里的全屏页（asSheet=false，跟随应用主题）。解析后的颜色由
  // publishReaderSetColors() 广播进 AppStorage，子 struct 用 @StorageProp 读。
  // 默认值一律等于改造前的深色字面量，发布函数没跑时外观不变。
  @StorageProp('rsetTextPrimary') rsetTextPrimary: string = '#E5E6EB';
  @StorageProp('rsetTextSecondary') rsetTextSecondary: string = '#D9DAE0';
  @StorageProp('rsetTextTertiary') rsetTextTertiary: string = '#AEB0B9';
  @StorageProp('rsetTextDisabled') rsetTextDisabled: string = '#777984';
  @StorageProp('rsetAccent') rsetAccent: string = '#C6D3FF';
  @StorageProp('rsetCardBg') rsetCardBg: string = '#202127';
  @StorageProp('rsetInnerBg') rsetInnerBg: string = '#292A31';
  @StorageProp('rsetChipBg') rsetChipBg: string = '#15161B';
  @StorageProp('rsetChipBgAlt') rsetChipBgAlt: string = '#1E1F25';
  @StorageProp('rsetSelectedBg') rsetSelectedBg: string = '#454B62';
  @StorageProp('rsetSelectedText') rsetSelectedText: string = '#ECECF0';
  @StorageProp('rsetTrack') rsetTrack: string = '#454751';
  @StorageProp('rsetHandle') rsetHandle: string = '#C5C6CD';
  // 订阅 8 形状键之一的 themeCardRadius（覆盖圆角开关/滑块变化时更新），
  // 借它的变化触发本组件重渲染；cardRadius() 再读回完整快照做逐处解析。
  @StorageProp('themeCardRadius') themeCardRadius: number = 16;
  // 正文排版声明默认对齐上游「无数据」层 readConfig.json[0]，实例化时由 Index.ets 显式传值覆盖。
  /**
   * 本页全部业务状态（162 字段）。
   *
   * 改造前这里是 165 个 `@Prop`（每个字段一份入参，四个挂载点各传 300+ 实参）；
   * 现在收成一份快照，body 里 `this.fontSize()` 这类读法由下面 162 个读取方法转发，
   * 所以页面内部只改了「属性读法 → 方法调用」这一层。
   *
   * 为什么用同名方法而不是 `get` 访问器：ArkTS struct 的 `get` 访问器编译能通过，
   * 但运行时返回 `undefined`（实测连 `get probeConst(): number { return 42; }` 也是
   * `undefined`，而同一 struct 里的普通方法正常）。2026-12-05 上机时由欢迎引导页
   * 与阅读设置页同时复现，所以全仓统一改用普通方法。
   *
   * 为什么不把 body 里的 `this.xxx` 全改成 `this.state.xxx`：674 处引用逐条改会引入
   * 大量无关 diff，且新增字段时容易漏改一处；同名方法让「页面读什么」与「快照有什么」
   * 保持一一对应。
   */
  @Prop state: ReaderSettingsUiState = defaultReaderSettingsUiState();
  fontSize(): number { return this.state.fontSize; }
  paragraphSpacing(): number { return this.state.paragraphSpacing; }
  lineSpacing(): number { return this.state.lineSpacing; }
  letterSpacing(): number { return this.state.letterSpacing; }
  paragraphIndent(): string { return this.state.paragraphIndent; }
  textFont(): string { return this.state.textFont; }
  titleFont(): string { return this.state.titleFont; }
  systemTypefaces(): number { return this.state.systemTypefaces; }
  textItalic(): boolean { return this.state.textItalic; }
  textBold(): number { return this.state.textBold; }
  textShadow(): boolean { return this.state.textShadow; }
  shadowRadius(): number { return this.state.shadowRadius; }
  shadowDx(): number { return this.state.shadowDx; }
  shadowDy(): number { return this.state.shadowDy; }
  textShadowColor(): string { return this.state.textShadowColor; }
  textShadowColorN(): string { return this.state.textShadowColorN; }
  underline(): boolean { return this.state.underline; }
  dottedLine(): boolean { return this.state.dottedLine; }
  underlineColor(): string { return this.state.underlineColor; }
  underlineColorNight(): string { return this.state.underlineColorNight; }
  underlineHeight(): number { return this.state.underlineHeight; }
  underlinePadding(): number { return this.state.underlinePadding; }
  underlineExtend(): boolean { return this.state.underlineExtend; }
  useUnderline(): boolean { return this.state.useUnderline; }
  readUrlInBrowser(): boolean { return this.state.readUrlInBrowser; }
  useNewTocSheet(): boolean { return this.state.useNewTocSheet; }
  optimizeRender(): boolean { return this.state.optimizeRender; }
  dottedBase(): number { return this.state.dottedBase; }
  dottedRatio(): number { return this.state.dottedRatio; }
  textFullJustify(): boolean { return this.state.textFullJustify; }
  textBottomJustify(): boolean { return this.state.textBottomJustify; }
  paperIndex(): number { return this.state.paperIndex; }
  backgroundStyles(): ReaderBackgroundStyle[] { return this.state.backgroundStyles; }
  shareLayout(): boolean { return this.state.shareLayout; }
  readerNightMode(): boolean { return this.state.readerNightMode; }
  eyeProtectionActive(): boolean { return this.state.eyeProtectionActive; }
  eyeProtectionEnabled(): boolean { return this.state.eyeProtectionEnabled; }
  eyeProtectionAutoNight(): boolean { return this.state.eyeProtectionAutoNight; }
  eyeProtectionSchedule(): boolean { return this.state.eyeProtectionSchedule; }
  eyeProtectionIntensity(): number { return this.state.eyeProtectionIntensity; }
  eyeProtectionStartTime(): string { return this.state.eyeProtectionStartTime; }
  eyeProtectionEndTime(): string { return this.state.eyeProtectionEndTime; }
  showBottomActionText(): boolean { return this.state.showBottomActionText; }
  bottomIconStyle(): number { return this.state.bottomIconStyle; }
  bottomItemsPerRow(): number { return this.state.bottomItemsPerRow; }
  bottomRowCount(): number { return this.state.bottomRowCount; }
  bottomActions(): ReaderBottomActionConfig[] { return this.state.bottomActions; }
  topActions(): ReaderBottomActionConfig[] { return this.state.topActions; }
  progressBehavior(): string { return this.state.progressBehavior; }
  readSliderMode(): string { return this.state.readSliderMode; }
  pageTouchSlop(): number { return this.state.pageTouchSlop; }
  screenOrientation(): string { return this.state.screenOrientation; }
  keepLight(): string { return this.state.keepLight; }
  volumeKeyPage(): boolean { return this.state.volumeKeyPage; }
  volumeKeyPageOnPlay(): boolean { return this.state.volumeKeyPageOnPlay; }
  keyPageOnLongPress(): boolean { return this.state.keyPageOnLongPress; }
  noAnimScrollPage(): boolean { return this.state.noAnimScrollPage; }
  prevKeys(): string { return this.state.prevKeys; }
  nextKeys(): string { return this.state.nextKeys; }
  mouseWheelPage(): boolean { return this.state.mouseWheelPage; }
  readingAnchorEnabled(): boolean { return this.state.readingAnchorEnabled; }
  readAloudDetachReminderEnabled(): boolean { return this.state.readAloudDetachReminderEnabled; }
  swipeToAddBookmark(): boolean { return this.state.swipeToAddBookmark; }
  bookmarkBadgeSize(): number { return this.state.bookmarkBadgeSize; }
  bookmarkBadgeImage(): string { return this.state.bookmarkBadgeImage; }
  selectText(): boolean { return this.state.selectText; }
  sliderVibrator(): boolean { return this.state.sliderVibrator; }
  selectVibrator(): boolean { return this.state.selectVibrator; }
  chineseConverterType(): number { return this.state.chineseConverterType; }
  textColor(): string { return this.state.textColor; }
  textColorNight(): string { return this.state.textColorNight; }
  textAccentColor(): string { return this.state.textAccentColor; }
  textAccentColorNight(): string { return this.state.textAccentColorNight; }
  bgStr(): string { return this.state.bgStr; }
  bgStrNight(): string { return this.state.bgStrNight; }
  bgType(): number { return this.state.bgType; }
  bgTypeNight(): number { return this.state.bgTypeNight; }
  bgAlpha(): number { return this.state.bgAlpha; }
  darkStatusIcon(): boolean { return this.state.darkStatusIcon; }
  darkStatusIconNight(): boolean { return this.state.darkStatusIconNight; }
  titleMode(): number { return this.state.titleMode; }
  titleSize(): number { return this.state.titleSize; }
  titleSizeRelative(): boolean { return this.state.titleSizeRelative; }
  titleTopSpacing(): number { return this.state.titleTopSpacing; }
  titleBottomSpacing(): number { return this.state.titleBottomSpacing; }
  titleColor(): string { return this.state.titleColor; }
  titleColorNight(): string { return this.state.titleColorNight; }
  titleBold(): number { return this.state.titleBold; }
  titleLineSpacingExtra(): number { return this.state.titleLineSpacingExtra; }
  titleLineSpacingSub(): number { return this.state.titleLineSpacingSub; }
  titleSegType(): number { return this.state.titleSegType; }
  titleSegScaling(): number { return this.state.titleSegScaling; }
  titleSegDistance(): number { return this.state.titleSegDistance; }
  titleSegFlag(): string { return this.state.titleSegFlag; }
  removeRepeatedTitle(): boolean { return this.state.removeRepeatedTitle; }
  expandTextMenu(): boolean { return this.state.expandTextMenu; }
  showSelectMenuIcon(): boolean { return this.state.showSelectMenuIcon; }
  doubleHorizontalPage(): string { return this.state.doubleHorizontalPage; }
  autoSuggestDayNight(): boolean { return this.state.autoSuggestDayNight; }
  disableReturnKey(): boolean { return this.state.disableReturnKey; }
  autoChangeSource(): boolean { return this.state.autoChangeSource; }
  defaultSourceChangeAll(): boolean { return this.state.defaultSourceChangeAll; }
  readBrightness(): number { return this.state.readBrightness; }
  showBrightnessView(): string { return this.state.showBrightnessView; }
  brightnessVwPos(): string { return this.state.brightnessVwPos; }
  brightnessAuto(): boolean { return this.state.brightnessAuto; }
  readBodyToLh(): boolean { return this.state.readBodyToLh; }
  useZhLayout(): boolean { return this.state.useZhLayout; }
  paddingDisplayCutouts(): boolean { return this.state.paddingDisplayCutouts; }
  adaptSpecialStyle(): boolean { return this.state.adaptSpecialStyle; }
  readMenuBottomCornerRadius(): number { return this.state.readMenuBottomCornerRadius; }
  readMenuFloatingBottomBar(): boolean { return this.state.readMenuFloatingBottomBar; }
  readMenuBottomBarBlurMode(): number { return this.state.readMenuBottomBarBlurMode; }
  readMenuBottomBarBlurStyle(): number { return this.state.readMenuBottomBarBlurStyle; }
  readMenuBottomBarLiquidGlassButtons(): boolean { return this.state.readMenuBottomBarLiquidGlassButtons; }
  readMenuBlurAlpha(): number { return this.state.readMenuBlurAlpha; }
  readMenuTopBarTitleCapsule(): boolean { return this.state.readMenuTopBarTitleCapsule; }
  titleBarMode(): string { return this.state.titleBarMode; }
  titleBarCompact(): boolean { return this.state.titleBarCompact; }
  titleBarIconStyle(): number { return this.state.titleBarIconStyle; }
  readMenuTopBarBlurMode(): number { return this.state.readMenuTopBarBlurMode; }
  readMenuTopBarBlurStyle(): number { return this.state.readMenuTopBarBlurStyle; }
  readMenuTopBarLiquidGlassButtons(): boolean { return this.state.readMenuTopBarLiquidGlassButtons; }
  readMenuTopBarMergeButtons(): boolean { return this.state.readMenuTopBarMergeButtons; }
  readBarStyle(): number { return this.state.readBarStyle; }
  readMenuPaletteStyle(): string { return this.state.readMenuPaletteStyle; }
  readMenuColorMode(): number { return this.state.readMenuColorMode; }
  readMenuBgColor(): string { return this.state.readMenuBgColor; }
  readMenuBgColorNight(): string { return this.state.readMenuBgColorNight; }
  readMenuContainerColor(): string { return this.state.readMenuContainerColor; }
  readMenuContainerColorNight(): string { return this.state.readMenuContainerColorNight; }
  readMenuAccentColor(): string { return this.state.readMenuAccentColor; }
  readMenuAccentColorNight(): string { return this.state.readMenuAccentColorNight; }
  readMenuBorderWidth(): number { return this.state.readMenuBorderWidth; }
  readMenuBorderColor(): string { return this.state.readMenuBorderColor; }
  readMenuBorderColorNight(): string { return this.state.readMenuBorderColorNight; }
  readMenuBlurRadius(): number { return this.state.readMenuBlurRadius; }
  readMenuTextColor(): string { return this.state.readMenuTextColor; }
  readMenuTextColorNight(): string { return this.state.readMenuTextColorNight; }
  readMenuBlurColor(): string { return this.state.readMenuBlurColor; }
  readMenuBlurColorNight(): string { return this.state.readMenuBlurColorNight; }
  showTitleBarIcons(): boolean { return this.state.showTitleBarIcons; }
  titleBarIconPosition(): number { return this.state.titleBarIconPosition; }
  readMenuFloatingIconLiquidGlass(): boolean { return this.state.readMenuFloatingIconLiquidGlass; }
  floatingIcons(): ReaderBottomActionConfig[] { return this.state.floatingIcons; }
  titleBarCustomIcons(): string { return this.state.titleBarCustomIcons; }
  readMenuCustomIcons(): string { return this.state.readMenuCustomIcons; }
  showMenuIcon(): boolean { return this.state.showMenuIcon; }
  showReadTitleAddition(): boolean { return this.state.showReadTitleAddition; }
  menuAlpha(): number { return this.state.menuAlpha; }
  textSelectMenuConfig(): string { return this.state.textSelectMenuConfig; }
  maxLengthWithNoToc(): number { return this.state.maxLengthWithNoToc; }
  clickImageBehavior(): string { return this.state.clickImageBehavior; }
  clickRegionActions(): string[] { return this.state.clickRegionActions; }
  hideStatusBar(): boolean { return this.state.hideStatusBar; }
  hideNavigationBar(): boolean { return this.state.hideNavigationBar; }
  infoSettings(): ReaderInfoSettings { return this.state.infoSettings; }
  paddingSettings(): ReaderPaddingSettings { return this.state.paddingSettings; }
  themeGridColumns(): number { return this.state.themeGridColumns; }
  pageAnimationIndex(): number { return this.state.pageAnimationIndex; }
  pageAnimationEInkIndex(): number { return this.state.pageAnimationEInkIndex; }
  animationSpeedIndex(): number { return this.state.animationSpeedIndex; }

  /** 用户动作统一入口：156 支逐条转到宿主既有 setter（见 `pages/Index.ets`）。 */
  onIntent: (intent: ReaderSettingsIntent) => void = (_intent: ReaderSettingsIntent) => {};
  // onAddBackgroundStyle 有返回值（新增样式的下标，调用方据此切过去），Intent 不返回值，
  // 所以保留为独立回调，不走 onIntent。上游 ReadConfigScreen 同样由宿主返回新下标。
  onAddBackgroundStyle: () => number = () => 0;
  /** 上游 readUrlInBrowser（ReadSettings.kt:64，默认 false）。 */
  /** 上游 useNewTocSheet（ReadSettings.kt:37，默认 true）：目录/书籍信息开阅读页内 Sheet 还是全屏页。 */
  // 上游 optimizeRender（PreferKey.kt:211，默认 false）：入口见 ReadConfigScreen.kt:390
  // 与 MoreConfigSheet.kt:429，两处写同一个键。
  /** 背景样式表，前 READER_STYLE_PRESET_COUNT 份是内置预设、其后是自建；paperIndex 是它的下标。 */
  // 上游 readSliderMode："0" 常驻 / "1" 不显示
  // 上游 pageTouchSlop：0 = 系统默认阈值，范围 0–1000
  /** 朗读期间是否允许音量键翻页，对齐上游 volumeKeyPageOnPlay（ReadSettings.kt:30）。 */
  /** 自定义「上一页」按键串，对齐上游 prevKeys（ReadSettings.kt:60）。 */
  /** 自定义「下一页」按键串，对齐上游 nextKeys（ReadSettings.kt:61）。 */
  /** 鼠标滚轮翻页开关，对齐上游 mouseWheelPage（ReadSettings.kt:28）。 */
  /** 朗读脱离提示；上游 PreferKey.kt:122 的 readAloudDetachReminderEnabled，默认 false。 */
  /** 自定义书签角标图片路径；空串表示默认丝带。 */
  /** 滑动进度条时震动；上游 ReadSettings.kt:36 sliderVibrator。 */
  /** 选择正文时震动；上游 ReadSettings.kt:41 selectVibrator。 */
  /** 中文简繁体转换档位：0 = 不转换、1 = 繁转简、2 = 简转繁。上游 ReadSettings.kt:118。 */
  /** 正文日间/夜间颜色；上游 ReadBookConfig.kt:55-56 textColor / textColorNight，默认取 readConfig.json[0]。 */
  /** 正文强调色；上游 ReadBookConfig.kt:62 textAccentColor。 */
  /**
   * 自定义背景；上游 ReadBookConfig.kt:537-551。bgType=0 且非空时 bgStr 本身就是颜色值
   * （上游「无数据」层 readConfig.json[0] 即 #ffc0edc6 / #000000），优先于 paperIndex。
   * 声明默认对齐该层，实例化时由 Index.ets 显式传值覆盖。
   */
  // 标题排版十四个字段，对齐上游 help/config/ReadBookConfig.kt:596-608。
  /** 「移除重复标题」按章节开关；对齐上游 MenuSameTitleRemoved，非持久化。 */
  /** 划词菜单是否展开成多行，对齐上游 expandTextMenu（ReadSettings.kt:51）。 */
  /** 划词菜单是否显示图标，对齐上游 showSelectMenuIcon（ReadSettings.kt:52）。 */
  /** 平板/横屏双页档位，对齐上游 doubleHorizontalPage（ReadSettings.kt:26），四档 '0'..'3'。 */
  /** 环境光日夜提醒开关；上游 `autoSuggestDayNight`（`ReadSettings.kt:43`）。 */
  /** 禁用返回键；上游 `disableReturnKey`（`ReadSettings.kt:50`）。 */
  /** 当前书源失效时自动换源；上游 `autoChangeSource`（`ReadSettings.kt:42`，默认 true）。 */
  /** 换源按钮默认整书换源；上游 `defaultSourceChangeAll`（`ReadSettings.kt:15`，默认 true）。 */
  /** 阅读亮度 1..100；上游 `readBrightness`（`ReadSettings.kt:22`，默认 100）。 */
  /** 亮度条形态；上游 `showBrightnessView`（`ReadSettings.kt:20`），"0" 关闭 / "1" 横排 / "2" 竖排。 */
  /** 竖排亮度条贴哪一侧；上游 `brightnessVwPos`（`ReadSettings.kt:21`），"0" 左 / "1" 右。 */
  /** 亮度是否跟随系统；上游 `brightnessAuto`（`ReadSettings.kt:23`，默认 true）。 */
  /** 正文行高适配；上游 `readBodyToLh`（默认 true）。上游只有配置没有渲染消费点，本地同样只落库。 */
  /** 自定义中文分行；上游 `useZhLayout`（默认 false），只参与分页签名。 */
  /** 填充刘海区域；上游 `paddingDisplayCutouts`（默认 false），见 `ReaderContentAvoidancePolicy`。 */
  /** 适配特殊样式；上游 `adaptSpecialStyle`（默认 true），控制 `[newpage]`/`<usehtml>` 的解释。 */
  /** 底栏圆角（vp）；上游 `readMenuBottomCornerRadius`（`ReadSettings.kt:94`，默认 32，夹 0-32）。 */
  /** 底栏是否悬浮；上游 `readMenuFloatingBottomBar`（`ReadSettings.kt:95`，默认 true）。 */
  /** 底栏模糊模式；0 关闭 / 1 液态玻璃 / 2 雾化（`ReadSettings.kt:97`、`PreferKey.kt:498`）。 */
  /** 底栏模糊样式；0 填充 / 1 渐变（`ReadSettings.kt:104`、`PreferKey.kt:504`）。 */
  /** 底栏按钮液态玻璃；上游 `readMenuBottomBarLiquidGlassButtons`（`ReadSettings.kt:101`）。 */
  /** 菜单不透明度 0-100；底栏与顶栏共用上游 `readMenuBlurAlpha`（`ReadSettings.kt:106`，默认 85）。 */
  /** 标题栏胶囊；上游 `readMenuTopBarTitleCapsule`（`ReadSettings.kt:100`）。 */
  /** 标题栏显示方式，上游四值 "0"-"3"（`ReadSettings.kt:12`）。 */
  /** 标题栏精简；上游 `titleBarCompact`（`ReadSettings.kt:120`）。 */
  /** 标题栏图标样式 0 纯色 / 1 色调 / 2 描边；上游 `titleBarIconStyle`（`ReadSettings.kt:91`）。 */
  /** 顶栏模糊模式 0/1/2；上游 `readMenuTopBarBlurMode`（`ReadSettings.kt:96`）。 */
  /** 顶栏模糊样式 0 填充 / 1 渐变；上游 `readMenuTopBarBlurStyle`（`ReadSettings.kt:103`）。 */
  /** 顶栏按钮液态玻璃；上游 `readMenuTopBarLiquidGlassButtons`（`ReadSettings.kt:98`）。 */
  /** 顶栏按钮合并；上游 `readMenuTopBarMergeButtons`（`ReadSettings.kt:99`）。 */
  /** 菜单工具栏样式 0 跟随系统 / 1 跟随阅读背景 / 2 自定义；上游 `readBarStyle`（`ReadSettings.kt:69`）。 */
  /** 菜单调色板样式，空串表示跟随系统；上游 `readMenuPaletteStyle`（`ReadSettings.kt:109`）。 */
  /** 菜单色板来源 0 种子色 / 1 自定义颜色；上游 `readMenuColorMode`（`ReadSettings.kt:88`）。 */
  /** 菜单背景色，空串表示未设置；上游 `readMenuBgColor`/`readMenuBgColorNight`（`ReadSettings.kt:80`/`:83`）。 */
  /** 菜单容器色，空串表示未设置；上游 `readMenuContainerColor`/`Night`（`ReadSettings.kt:82`/`:85`）。 */
  /** 菜单强调色，与「种子色」共用；上游 `readMenuAccentColor`/`Night`（`ReadSettings.kt:81`/`:84`）。 */
  /** 菜单栏边框宽度 0–4，0 = 无边框（上游 readMenuBorderWidth，夹 0–4）。 */
  /** 菜单栏边框颜色（日间），空串 = 未设置（上游 readMenuBorderColor）。 */
  /** 菜单栏边框颜色（夜间）（上游 readMenuBorderColorNight）。 */
  /** 菜单模糊半径 0–32（上游 readMenuBlurRadius，默认 24）。 */
  /** 菜单文字与图标颜色（日间），空串 = 未设置（上游 readMenuTextColor）。 */
  /** 菜单文字与图标颜色（夜间）（上游 readMenuTextColorNight）。 */
  /** 菜单模糊层着色（日间），空串 = 未设置（上游 readMenuBlurColor）。 */
  /** 菜单模糊层着色（夜间）（上游 readMenuBlurColorNight）。 */
  /** 显示浮动图标行（上游 showTitleBarIcons，ReadSettings.kt:117，默认 false）。 */
  /** 浮动图标位置 0 左上 / 1 右上 / 2 左下 / 3 右下（上游 titleBarIconPosition，默认 3）。 */
  /** 浮动图标液态玻璃按钮（上游 readMenuFloatingIconLiquidGlass，默认 false）。 */
  /** 浮动图标行的按钮池；上游与顶栏操作按钮同池（ReadBookMenuBarFloating.kt:411）。 */
  /** 浮动图标自定义图标路径表（`id,path;` 编码），上游 titleBarCustomIcons。 */
  /** 底栏菜单自定义图标路径表（`id,path;` 编码），上游 readMenuCustomIcons（ReadSettings.kt:114）。 */
  /** 「更多」下拉菜单是否显示每项前置图标，上游 `showMenuIcon`（ReadSettings.kt:119，默认 false）。 */
  /** 顶部工具栏附加区域，上游 `showReadTitleAddition`（ReadSettings.kt:55，默认 true）；上游无渲染消费点，只落库。 */
  /** 菜单不透明度 0-100，上游 `menuAlpha`（ReadSettings.kt:13，默认 100）；上游无渲染消费点，只落库。 */
  /** 划词菜单条目配置串，对齐上游 textSelectMenuConfig（ReadSettings.kt:53）。 */
  @Prop @Watch('onAsSheetChanged') asSheet: boolean = false;
  /**
   * 内嵌形态（C-32）：设置面板作为底栏 Surface 内部的 route 页渲染。
   * 上游 `ReadBookMenuBar.kt:634-740` 把「阅读设置」放在底栏 Surface 内部展开
   * （`AnimatedContent` 按 ReadBookMenuRoute 切内容，外壳在 Surface 上），
   * 不是独立页面也不是带 scrim 的底部弹层。此形态下本组件不画 scrim、抓手、
   * 圆角、底色与高度上限，全部交给底栏 Surface 承担，只输出内容。
   */
  @Prop embedded: boolean = false;
  @Prop openBottomActionConfigOnAppear: boolean = false;
  @State selectedSettingsTab: number = 0;
  @State previousMainSettingsTab: number = 0;
  // 批4：内容驱动高度。pageHeights 记 4 个页签页（0全局/1菜单/2信息/3更多）的实测内容高，
  // animatedHeight 由切页时 animateTo 驱动；>0 时外壳用动画高度，否则用 constraintSize 内容驱动兜底。
  @State pageHeights: number[] = [0, 0, 0, 0];
  @State animatedHeight: number = 0;
  @State selectedMenuSettingsTab: number = 0;
  @State bottomActionConfigVisible: boolean = false;
  @State topActionConfigVisible: boolean = false;
  /** 浮动图标配置面板（上游 FloatingBarIconConfigSheet），复用顶栏操作按钮的草稿与行渲染。 */
  @State floatingIconConfigVisible: boolean = false;
  @State detailSheetVisible: boolean = false;
  @State detailSheetTitle: string = '';
  @State detailSheetDescription: string = '';
  @State detailSelectedOption: string = '';
  // 取色面板（上游 ui/widget/components/dialog/ColorPickerSheet.kt）：从任一颜色行点开，
  // 面板本身是本地已有的 UiColorSheet（色板 8×12 + 预览块 + hex 输入 + 重置/保存）。
  @State colorSheetVisible: boolean = false;
  @State colorSheetTitle: string = '';
  @State colorSheetInitial: string = '';
  /** 取色确认后写回哪个字段，由 openColorPicker 的调用方给定。 */
  private colorSheetApply: (color: string) => void = (_color: string) => {};
  // 高亮规则编辑页（上游 HighlightRuleConfigSheet）：从正文页「高亮规则」入口直达，
  // 规则本身由 ReaderHighlightRuleRepository 真落盘，不依赖父组件回调。
  @State highlightRuleSheetVisible: boolean = false;
  @State highlightRules: ReaderHighlightRule[] = [];
  @State fontTarget: ReaderFontTarget = 'body';
  // 字体选择器是从哪个入口打开的：排版页还是页眉页脚，决定选完字体后回到哪里。
  @State fontPickerReturn: string = 'typography';
  @State fontEntries: ReaderFontEntry[] = [];
  @State detailCustomText: string = '';
  /** 「编辑背景样式」草稿：打开详情页时从当前样式灌入，保存时才回写。 */
  @State editingStyleIndex: number = 0;
  @State editingStyleName: string = '';
  @State editingStyleDayColor: string = '';
  @State editingStyleNightColor: string = '';
  /** 主题列表的列数档位下标（对应 2..6 列），对齐上游 ThemeListContent 的 gridColumns。 */
  /** 当前展开滑杆的步进器行标题；空串表示都收起（对齐上游点整行才展开滑杆）。 */
  /** 正在拖动的底栏按钮行下标（-1 表示没在拖）。 */
  /** 顶栏按钮/浮动图标配置面板的拖动行下标与已消费位移（与底栏那套同口径）。 */
  @State topDragIndex: number = -1;
  @State topDragOffset: number = 0;
  @State bottomDragIndex: number = -1;
  /** 拖动已经消费掉的纵向位移，用来把「每半行换一次位」的判定复位。 */
  @State bottomDragOffset: number = 0;
  /** 批10（:1403）：文字菜单拖拽——组号（0 主/1 折叠/2 隐藏）+ 组内下标，-1 表示没在拖。 */
  @State textMenuDragGroup: number = -1;
  @State textMenuDragIndex: number = -1;
  @State textMenuDragOffset: number = 0;
  @State menuStepperExpanded: string = '';
  /** 主题列表的「更多」菜单是否展开（上游 ThemeListContent.kt:305 的 SmallTonalButton + RoundDropdownMenu）。 */
  @State themeMenuVisible: boolean = false;
  /** 菜单原地翻页到列数列表（上游 ThemeListContent.kt:369 themeMenuShowsColumns）。 */
  @State themeMenuShowsColumns: boolean = false;
  /** 主题列表网格列数；上游 PreferKey.kt:448 的 themeGridColumns，默认 4，界面按 2..6 夹取。 */
  /** 主题列表管理态：进入后卡片可多选，改走批量动作。 */
  @State themeManageMode: boolean = false;
  /** 管理态已选中的样式下标集合。 */
  @State themeSelected: number[] = [];
  @State selectedClickRegionIndex: number = 4;
  // G-08：应用级形态（asSheet=false 且非 embedded）的折叠标题栏状态，
  // 与 pages/OtherSettingsPage.ets 同一套（HEADER_COLLAPSE_THRESHOLD / HEADER_EXPAND_THRESHOLD）。
  private appReadScroller: Scroller = new Scroller();
  @State private appReadHeaderCollapsed: boolean = false;
  @State previousPageKeys: string = '';
  @State nextPageKeys: string = '';
  @State primaryTextMenuExpanded: boolean = true;
  @State collapsedTextMenuExpanded: boolean = true;
  @State hiddenTextMenuExpanded: boolean = false;
  @State textMenuEntries: ReaderTextMenuEntry[] = READER_TEXT_MENU_DEFAULTS.map(
    (item: ReaderTextMenuEntry): ReaderTextMenuEntry => ({ id: item.id, title: item.title, group: item.group })
  );
  private detailInfoSlot: ReaderInfoSlot | undefined = undefined;
  /** 电子书主题独立的翻页动画档（上游 pageAnimEInk，默认 4 = 淡入淡出）。 */
  @State infoSubTab: number = 0;
  @State moreSubTab: number = 0;
  @State draftBottomActions: ReaderBottomActionConfig[] = READER_LOCAL_BOTTOM_ACTION_DEFAULTS.map(
    (item: ReaderBottomActionConfig): ReaderBottomActionConfig => ({ id: item.id, enabled: item.enabled })
  );
  @State draftTopActions: ReaderBottomActionConfig[] = READER_LOCAL_TOP_ACTION_DEFAULTS.map(
    (item: ReaderBottomActionConfig): ReaderBottomActionConfig => ({ id: item.id, enabled: item.enabled })
  );
  private backgroundScroller: Scroller = new Scroller();
  private menuSettingsScroller: Scroller = new Scroller();
  // 工具栏样式 / 色板来源 / 调色板风格的选中态不再用本地 @State 假值承载，
  // 一律读 @Prop（readBarStyle / readMenuColorMode / readMenuPaletteStyle）的真值。
  // 浮动图标显示开关改为读 @Prop showTitleBarIcons（上游 showTitleBarIcons 字段）。

  /**
   * 把 13 个颜色广播进 AppStorage，供本 struct 与 17 个私有行组件读取。
   *
   * 口径与 `pages/Index.ets` 的 `publishThemeCardStyle()` 一致。
   *
   * 浮层与全屏两种形态**取同一套主题色**，不按 asSheet 分叉。上游阅读域浮层统一走
   * `AppModalBottomSheet`（AppModalBottomSheet.kt:62）：`sheetContainerColor = colorScheme.surfaceContainer`，
   * 面板里的卡片取 `surfaceContainerLow`（ReorderableConfigList.kt:93 的 NormalCard），
   * 选中态取 `secondaryContainer`（ReadBookMenuBarTitle.kt:1008-1014），文字与强调色全走 `colorScheme`，
   * 没有一处字面量。
   */
  /**
   * 按上游逐处取值解析阅读域卡片圆角。
   *
   * 读 this.cardStyle（@StorageProp 订阅的快照对象），开关/滑块变化时本组件随之重渲染；
   * 未开「覆盖卡片圆角」时返回调用点的上游值（12/8），打开时由滑块值覆盖。
   */
  private cardRadius(perCardRadius: number): number {
    const snapshot = readCardStyleSnapshot();
    const resolved = resolveCardCornerRadius(snapshot, perCardRadius);
    // 无条件读 @StorageProp 建立响应式依赖：开关/滑块变化时 themeCardRadius 更新，
    // 本组件随之重渲染并重新读到最新快照（覆盖时用广播值，未覆盖时用上游 per-card 值）。
    const trigger: number = this.themeCardRadius;
    return snapshot.overrideBaseCardCornerRadius ? trigger : resolved;
  }

  private publishReaderSetColors(): void {
    const cardBg = this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary;
    AppStorage.setOrCreate('rsetTextPrimary', this.themeColorTextPrimary);
    AppStorage.setOrCreate('rsetTextSecondary', this.themeColorTextSecondary);
    AppStorage.setOrCreate('rsetTextTertiary', this.themeColorTextTertiary);
    AppStorage.setOrCreate('rsetTextDisabled', this.themeColorTextTertiary);
    AppStorage.setOrCreate('rsetAccent', this.themeColorAccent);
    AppStorage.setOrCreate('rsetCardBg', cardBg);
    AppStorage.setOrCreate('rsetInnerBg', this.themeColorSurfaceTertiary);
    AppStorage.setOrCreate('rsetChipBg', this.themeColorSurfaceTertiary);
    AppStorage.setOrCreate('rsetChipBgAlt', this.themeColorSurfaceElevated);
    AppStorage.setOrCreate('rsetSelectedBg', this.themeColorSecondaryContainer);
    AppStorage.setOrCreate('rsetSelectedText', this.themeColorOnSecondaryContainer);
    AppStorage.setOrCreate('rsetTrack', this.themeColorOutlineVariant);
    AppStorage.setOrCreate('rsetHandle', this.themeColorTextTertiary);
  }

  // asSheet 是 @Prop，父组件切形态时 aboutToAppear 不会再跑，必须靠 watch 重算。
  onAsSheetChanged(): void {
    this.publishReaderSetColors();
  }

  aboutToAppear(): void {
    this.publishReaderSetColors();
    this.syncTextMenuEntriesFromConfig();
    this.loadReaderFontEntries();
    if (this.openBottomActionConfigOnAppear) {
      this.selectedSettingsTab = 1;
      this.selectedMenuSettingsTab = 1;
      this.draftBottomActions = this.bottomActions().map(
        (item: ReaderBottomActionConfig): ReaderBottomActionConfig => ({ id: item.id, enabled: item.enabled })
      );
      this.bottomActionConfigVisible = true;
    }
  }

  onBack: () => void = () => {};
  /** 新增样式，返回新下标（调用方据此切过去）。 */
  /** 改某个样式的名字与日/夜背景色。 */
  /** 删掉一个自建样式。 */
  /** 把自建样式从 from 挪到 to。 */
  /** 书签角标宽度（dp）；0 表示不显示角标。 */
  /** 选择自定义角标图片；成功后由上层写入 `bookmarkBadgeImage`。 */
  /** 恢复默认角标（清空自定义图片）。 */
  /** 移除重复标题：改本章缓存状态并重载正文，对齐上游发 ReadBookIntent.MenuSameTitleRemoved。 */
  /** 自动换源开关变化；上游键 `autoChangeSource`（`PreferKey.kt:119`）。 */
  /** 整书换源开关变化；上游键 `defaultSourceChangeAll`（`PreferKey.kt:432`）。 */

  /** 某一组的背景图片路径；空串表示这一组没有自定义图片（bgType 为 0 时 bgStr 是纯色）。 */
  private getBackgroundImageOf(night: boolean): string {
    const type = night ? this.bgTypeNight() : this.bgType();
    return type !== 0 ? (night ? this.bgStrNight() : this.bgStr()) : '';
  }

  /** 背景图片一行：显示是否已选，并提供「选择图片」「清除」两个动作。 */
  @Builder
  private BackgroundImageRow(title: string, night: boolean) {
    Row() {
      Column() {
        Text(title).fontSize(LABEL_MEDIUM).fontColor(this.rsetTextPrimary)
        Text(this.getBackgroundImageOf(night).length > 0 ? '已选择图片' : '未选择图片')
          .fontSize(LABEL_SMALL).fontColor(this.rsetTextTertiary).margin({ top: 4 })
      }.alignItems(HorizontalAlign.Start).layoutWeight(1)
      Text(Strings.get('cloud_tts_select')).fontSize(LABEL_SMALL).fontColor(this.rsetAccent)
        .padding({ left: 12, right: 12, top: 7, bottom: 7 })
        .backgroundColor(this.rsetInnerBg).borderRadius(8)
        .onClick(() => this.onIntent(readerSettingsIntentPickBackgroundImage(night)))
      if (this.getBackgroundImageOf(night).length > 0) {
        Text(Strings.get('clear')).fontSize(LABEL_SMALL).fontColor(this.rsetAccent)
          .padding({ left: 12, right: 12, top: 7, bottom: 7 })
          .backgroundColor(this.rsetInnerBg).borderRadius(8).margin({ left: 8 })
          .onClick(() => this.onIntent(readerSettingsIntentBackgroundImageChanged('', night)))
      }
    }.width('100%').padding(12).backgroundColor(this.rsetCardBg).borderRadius(12)
  }

  /** 三段式选择器：点一次弹一个内联选择条，选中就落库。标题的对齐与字重都用它。 */
  @Builder
  private TitleChoiceRow(title: string, choices: string[], selectedIndex: number, onSelect: (index: number) => void) {
    Column() {
      Row() {
        Text(title).fontSize(LABEL_MEDIUM).fontColor(this.rsetTextPrimary).layoutWeight(1)
        Text(choices[selectedIndex] ?? choices[0] ?? '').fontSize(LABEL_SMALL).fontColor(this.rsetTextSecondary)
      }.width('100%')
      Row() {
        ForEach(choices, (label: string, index: number) => {
          Text(label).fontSize(LABEL_SMALL)
            .fontColor(selectedIndex === index ? this.rsetSelectedText : this.rsetTextTertiary)
            .layoutWeight(1).textAlign(TextAlign.Center).padding(8)
            .backgroundColor(selectedIndex === index ? this.rsetSelectedBg : this.rsetChipBg).borderRadius(8)
            .margin({ right: 4 })
            .onClick(() => onSelect(index))
        }, (label: string, index: number) => `${title}-${index}-${label}-${selectedIndex}`)
      }.width('100%').margin({ top: 8 })
    }.width('100%').padding(12).backgroundColor(this.rsetCardBg).borderRadius(12)
  }

  /** 标题排版：对齐上游 TypographyTabs 的标题页四分组 15 项。 */
  @Builder
  private TitleTypographySettings() {
    Scroll() {
    Column() {
      // 分组「字体」——上游第一项就是「选择字体」，标题页此前缺这个入口。
      MenuSettingSection({ title: Strings.get('text_font') })
      MenuSettingOption({ title: Strings.get('select_font'), detail: this.getTitleFontDisplayName(), onRowClick: () => this.openTitleFontSelection() })
      // 字重：上游四档「细体/常规/粗体/自定义」，非三档时出 100–900 自定义滑杆。
      this.TitleChoiceRow('字重', ['细体', Strings.get('read_aloud_settings_general_tab'), '粗体', '自定义'],
        this.getTitleWeightIndex(), (index: number) => this.onTitleWeightChoice(index))
      if (this.getTitleWeightIndex() === 3) {
        MenuSettingSlider({
          title: '自定义字重', value: this.titleBold(), minValue: 100, maxValue: 900, stepValue: 1,
          onChange: (value: number) => this.onIntent(readerSettingsIntentTitleBoldChanged(value))
        })
      }
      // 颜色：上游是一个 TinyColorModeSettingItem（日夜双色点），本地合成一行。
      UiColorModeRow({
        title: '颜色', dayColor: this.titleColor(), nightColor: this.titleColorNight(),
        colors: READER_TITLE_COLORS, showFollow: true,
        onDayChange: (color: string) => this.onIntent(readerSettingsIntentTitleColorChanged(color, false)),
        onNightChange: (color: string) => this.onIntent(readerSettingsIntentTitleColorChanged(color, true))
      })
      // 字号/字号偏移：括号里的动态值移到右侧 value 位（MenuSettingSlider 自带）。
      MenuSettingSlider({
        title: this.titleSizeRelative() ? '字号偏移' : '字号',
        value: this.titleSize(),
        minValue: this.titleSizeRelative() ? 0 : 5,
        maxValue: this.titleSizeRelative() ? 40 : 60,
        stepValue: 1,
        onChange: (value: number) => this.onIntent(readerSettingsIntentTitleSizeChanged(value))
      })
      MenuSettingSwitch({
        title: Strings.get('title_size_relative'), detail: Strings.get('title_size_relative_desc'),
        checked: this.titleSizeRelative(),
        onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentTitleSizeRelativeChanged(enabled))
      })

      // 分组「样式」。
      MenuSettingSection({ title: Strings.get('style') })
      this.TitleChoiceRow(Strings.get('title_position'), ['靠左', '居中', '隐藏'],
        Math.max(0, Math.min(2, this.titleMode())), (index: number) => this.onIntent(readerSettingsIntentTitleModeChanged(index)))
      this.TitleChoiceRow(Strings.get('split_title_mode'), ['关闭', Strings.get('split_title_by_position'), Strings.get('split_title_by_flag'), Strings.get('split_title_by_regex')],
        Math.max(0, Math.min(3, this.titleSegType())), (index: number) => this.onIntent(readerSettingsIntentTitleSegTypeChanged(index)))
      if (this.titleSegType() === 1) {
        MenuSettingSlider({
          title: Strings.get('split_title_position'), value: this.titleSegDistance(), minValue: 1, maxValue: 40, stepValue: 1,
          onChange: (value: number) => this.onIntent(readerSettingsIntentTitleSegDistanceChanged(value))
        })
      } else if (this.titleSegType() !== 0) {
        TextInput({ text: this.titleSegFlag(), placeholder: this.titleSegType() === 2 ? '分隔符，多个用英文逗号分隔' : '正则表达式' })
          .width('100%').height(44).backgroundColor(this.rsetCardBg).borderRadius(12)
          .fontSize(BODY_SMALL).fontColor(this.rsetTextPrimary).margin({ bottom: 8 })
          .onChange((value: string) => this.onIntent(readerSettingsIntentTitleSegFlagChanged(value)))
      }
      if (this.titleSegType() !== 0) {
        MenuSettingSlider({
          title: Strings.get('subtitle_scale'), value: this.titleSegScaling(), minValue: 1, maxValue: 2, stepValue: 0.1,
          onChange: (value: number) => this.onIntent(readerSettingsIntentTitleSegScalingChanged(value))
        })
      }
      MenuSettingSwitch({
        title: Strings.get('same_title_removed'), detail: '去掉章节正文开头重复的章节标题',
        checked: this.removeRepeatedTitle(),
        onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentRemoveSameTitleChanged(enabled))
      })

      // 分组「间距」。
      MenuSettingSection({ title: Strings.get('title_spacing') })
      MenuSettingSlider({
        title: Strings.get('heading_spacing'), value: this.titleLineSpacingExtra(), minValue: 0, maxValue: 20, stepValue: 1,
        onChange: (value: number) => this.onIntent(readerSettingsIntentTitleLineSpacingChanged(value, this.titleLineSpacingSub()))
      })
      MenuSettingSlider({
        title: Strings.get('subtitle_margin'), value: this.titleLineSpacingSub(), minValue: 0, maxValue: 20, stepValue: 1,
        onChange: (value: number) => this.onIntent(readerSettingsIntentTitleLineSpacingChanged(this.titleLineSpacingExtra(), value))
      })

      // 分组「标题边距」。
      MenuSettingSection({ title: Strings.get('title_padding') })
      MenuSettingSlider({
        title: '上边距', value: this.titleTopSpacing(), minValue: 0, maxValue: 60, stepValue: 1,
        onChange: (value: number) => this.onIntent(readerSettingsIntentTitleSpacingChanged(value, this.titleBottomSpacing()))
      })
      MenuSettingSlider({
        title: '下边距', value: this.titleBottomSpacing(), minValue: 0, maxValue: 60, stepValue: 1,
        onChange: (value: number) => this.onIntent(readerSettingsIntentTitleSpacingChanged(this.titleTopSpacing(), value))
      })
    }.width('100%').padding({ bottom: 16 })
    }.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false }).width('100%').scrollBar(BarState.Off)
  }

  /** 把设置里存的沙箱绝对路径转成 `Image()` 能读的 `file://` URI（裸路径会渲染空白）。 */
  private badgeImageSource(): string {
    const path = this.bookmarkBadgeImage();
    return path.startsWith('file://') ? path : `file://${path}`;
  }

  @Builder
  private settingsContent(showHandle: boolean) {
    Column() {
      // 内嵌形态由底栏 Surface 承担外壳，抓手由上游 `ReadBookMenuRoutePage` 的标题行替代。
      if (showHandle && !this.embedded) {
        Row().width(32).height(4).backgroundColor(this.rsetHandle).borderRadius(4).margin({ top: 10, bottom: 14 })
      }
      // 内嵌形态：标题行由底栏路由页（ReaderPage.readerMenuRoutePage）提供，
      // 对应上游 ReadBookMenuRoutePage（ReadBookMenuBar.kt:914-966）的 back + title + Spacer(48dp)。
      if (!this.embedded) {
        if (this.selectedSettingsTab === 2) {
          // 信息：上游是菜单内路由页（ReadBookMenuBar.kt:660-668 → OpenReadMenuRoute(InformationConfig)），
          // 外壳 ReadBookMenuRoutePage（:914-966）的标题行 = SmallTonalButton(back) + 标题(weight 1) + Spacer(48dp)。
          // SmallTonalButton 走 smallContainerSize() = 32dp、smallIconSize = 18dp（SmallPlainButton.kt:11-14），
          // 形状 RoundedCornerShape(50)（SeriesIconButton.kt:56）→ 半径一半的圆；
          // 底色 surfaceContainerLow（SeriesIconButton.kt:277-310）→ rsetChipBgAlt（不是更重一档的 rsetInnerBg）。
          Row() {
            Stack({ alignContent: Alignment.Center }) {
              Image($r('app.media.reader_back')).width(18).height(18).fillColor(this.rsetTextSecondary)
            }.width(32).height(32).borderRadius(16)
              .backgroundColor(this.rsetChipBgAlt)
              .onClick((): void => { this.selectedSettingsTab = this.previousMainSettingsTab; })
              // 上游取 ReadBookMenuRoutePage.kt:914-966 标题行 back
              .accessibilityText(Strings.get('back'))
            Text('信息')
              .fontSize(BODY_MEDIUM).fontColor(this.rsetTextPrimary).maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1).margin({ left: 12 })
            // 上游右端 Spacer(width = 48.dp)：没有它标题会被 layoutWeight 顶上偏左，不是真正居中。
            Row().width(48)
          }.width('100%').padding({ left: 16, right: 16, bottom: 16 })
        } else if (this.selectedSettingsTab === 3) {
          // 更多：上游是独立底部弹层（onOpenMoreConfig → ShowSheet(MoreConfig)），
          // AppModalBottomSheet 只画抓手 + 居中标题，没有返回钮（返回靠底部页签切回）。
          Text('更多设置')
            .fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium).fontColor(this.rsetTextPrimary)
            .textAlign(TextAlign.Center).width('100%')
            .padding({ left: 56, right: 56, bottom: 16 })
        } else {
          // 全局 / 菜单：上游 ReadStyleContent 自己不带标题行（标题在 ReadBookMenuRoutePage 上），
          // 本地这一层是全屏页与 sheet 共用的，保留返回钮但按路由页尺寸收口。
          Row() {
            Stack({ alignContent: Alignment.Center }) {
              Image($r('app.media.reader_back')).width(18).height(18).fillColor(this.rsetTextSecondary)
            }.width(32).height(32).borderRadius(16)
              .backgroundColor(this.rsetChipBgAlt)
              .onClick((): void => { this.onBack(); })
              // 上游取 ReadBookMenuRoutePage.kt:914-966 标题行 back
              .accessibilityText(Strings.get('back'))
            Text(Strings.get('read_config'))
              .fontSize(BODY_MEDIUM).fontColor(this.rsetTextPrimary).maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1).margin({ left: 12 })
            Row().width(48)
          }.width('100%').padding({ left: 16, right: 16, bottom: 16 })
        }
      }

      if (this.selectedSettingsTab < 2) {
        Swiper() {
          this.globalSettingsPage()
          this.menuSettingsContent()
        }
        .index(this.selectedSettingsTab)
        .loop(false)
        .indicator(false)
        .onChange((index: number) => this.selectSettingsTab(index))
        // 批4：浮层形态按内容驱动（不占满剩余空间），全屏形态仍撑满。
        .layoutWeight(this.asSheet || this.embedded ? 0 : 1)
        // 批4：对齐上游 ReadStyleSheet.kt:86 的 HorizontalPager.pagerHeight(animatedHeight)——
        // 弹簧动画高度作用在 Pager/Swiper 自身。animatedHeight=0（首帧未测到）时不设，按内容驱动兜底。
        .height((this.asSheet || this.embedded) && this.animatedHeight > 0 ? `${this.animatedHeight}vp` : undefined)
        .width('100%')
      } else if (this.selectedSettingsTab === 2) {
        this.informationSettingsContent()
      } else {
        this.moreSettingsContent()
      }

      if (this.selectedSettingsTab < 2) {
        Row() {
          ReaderTabRow({
            titles: ['全局', '菜单', '信息', '更多'],
            selectedIndex: this.selectedSettingsTab,
            onSelect: (index: number) => this.selectSettingsTab(index)
          })
        }.padding({ left: 14, right: 14, top: 10, bottom: 16 })
      }
    }.width('100%')
      // 批4：浮层形态不写死 height，让内容驱动（外壳 constraintSize 控 80% 上限）；全屏形态仍撑满。
      // 内嵌形态同样不写 height：高度上限由底栏 route 页容器（`readerMenuRoutePage`）约束。
      .height(this.asSheet || this.embedded ? undefined : '100%')
      // 浮层底与全屏底都取主题：上游 AppModalBottomSheet.kt:62 的 sheetContainerColor
      // 是 `colorScheme.surfaceContainer`（本地 themeColorSurfaceTertiary），不是固定深色。
      // 内嵌形态：底色与圆角由底栏 Surface 提供（上游 route 页本身是透明的）。
      .backgroundColor(this.embedded
        ? Color.Transparent
        : (this.asSheet ? this.themeColorSurfaceTertiary : this.themeColorSurfaceSecondary))
      .borderRadius(this.embedded ? 0 : (this.asSheet ? 22 : 0)).clip(!this.embedded && this.asSheet)
  }

  @Builder
  private globalSettingsPage() {
    // 整页纵向可滚动：字号卡 + 背景样式卡行 + 翻页动画行加起来比面板高，
    // 不滚的话最后一行会被底部 tab 栏盖住（上游 GlobalThemePage 也是 verticalScroll）。
    Scroll() {
      Column() {
        Row() {
          Column() {
            Row() {
              Text('字号').fontSize(TITLE_SMALL_EMPHASIZED).fontColor(this.rsetTextSecondary).layoutWeight(1)
              Text(this.fontSize().toString()).fontSize(BODY_SMALL).fontColor(this.rsetTextPrimary)
            }
            Slider({
              value: this.fontSize(),
              min: 5,
              max: 50,
              step: 1,
              style: SliderStyle.OutSet
            })
              .selectedColor(this.rsetAccent)
              .trackColor(this.rsetTrack)
              .blockColor(this.rsetAccent)
              .onChange((value: number, mode: SliderChangeMode) => {
                if (mode === SliderChangeMode.Moving || mode === SliderChangeMode.Click ||
                  mode === SliderChangeMode.End) {
                  this.onIntent(readerSettingsIntentFontSizeChanged(Math.round(value)))
                }
              })
          }
          .layoutWeight(1)
          // 排版卡：上游是 56dp 正方形、圆角 12dp、图标用 onSurfaceVariant 且无文字标签。
          Stack({ alignContent: Alignment.Center }) {
            Image($r('app.media.reader_info_text_fields'))
              .width(24)
              .height(24)
              .fillColor(this.rsetTextTertiary)
          }
          .width(56)
          .height(56)
          .backgroundColor(this.rsetInnerBg)
          .borderRadius(12)
          .margin({ left: 8 })
          .onClick(() => this.openDetailSheet('排版设置', ''))
          .accessibilityText(Strings.get('compose_type'))
        }
        .padding(12)
        .backgroundColor(this.rsetCardBg)
        // 上游 sheet/GlobalThemePage.kt:148 设置组卡 cornerRadius=12dp
        .borderRadius(this.cardRadius(12))

        Row() {
          Text('背景').fontSize(TITLE_SMALL_EMPHASIZED).fontColor(this.rsetTextSecondary).layoutWeight(1)
          Text(Strings.get('long_click_to_custom')).fontSize(LABEL_SMALL).fontColor(this.rsetTextTertiary)
            .onClick(() => this.openDetailSheet('自定义阅读背景', '背景图片、背景颜色与文字颜色设置'))
          Image($r('app.media.app_visibility')).width(18).height(18)
            .fillColor(this.eyeProtectionActive() ? this.rsetAccent : this.rsetTextSecondary).margin({ left: 10 })
            .onClick(() => this.onIntent(readerSettingsIntentEyeProtectionToggle()))
            // 上游取 GlobalThemePage.kt:179 eye_protection
            .accessibilityText(Strings.get('eye_protection'))
            .gesture(LongPressGesture({ duration: 500 }).onAction(() => {
              this.openDetailSheet(Strings.get('eye_protection'), '护眼模式与色温参数');
            }))
          Image(this.readerNightMode() ? $r('app.media.app_moon') : $r('app.media.app_daynight'))
            .width(18).height(18).fillColor(this.rsetTextSecondary).margin({ left: 9 })
            .onClick(() => this.onIntent(readerSettingsIntentToggleNightMode()))
            // 上游取 GlobalThemePage.kt:188 theme_mode
            .accessibilityText(Strings.get('dark_theme'))
        }.margin({ top: 13, bottom: 8 })

        Scroll(this.backgroundScroller) {
          Row() {
            BackgroundShareOption({ selected: this.shareLayout() })
              .margin({ right: 8 }).onClick(() => this.onIntent(readerSettingsIntentShareLayoutChanged(!this.shareLayout())))
              // 上游取 GlobalThemePage.kt:247 share_layout
              .accessibilityText(Strings.get('share_layout'))
            ForEach(this.backgroundStyles(), (style: ReaderBackgroundStyle, styleIndex: number) => {
              BackgroundOption({
                label: this.getBackgroundStyleLabel(style),
                color: this.readerNightMode() ? style.nightColor : style.dayColor,
                textColor: this.readerNightMode() ? style.textColorNight : style.textColor,
                selected: this.paperIndex() === styleIndex
              }).margin({ right: 8 })
                .onClick(() => this.onIntent(readerSettingsIntentPaperChanged(styleIndex)))
                .gesture(LongPressGesture({ duration: 500 }).onAction(() => {
                  // 长按进「改这一份样式」，对齐上游 StyleCard 的 onLongClick → onOpenBgTextConfig。
                  this.editingStyleIndex = styleIndex;
                  this.openDetailSheet('编辑背景样式', '修改这一份样式的名字与日间、夜间背景颜色');
                }))
            }, (style: ReaderBackgroundStyle) => `${style.id}|${style.name}|${style.dayColor}|${style.nightColor}`)
            BackgroundStyleActionCard({
              icon: $r('app.media.app_add'), selected: false
            }).margin({ right: 8 }).onClick(() => this.onAddBackgroundStyle())
            BackgroundStyleActionCard({
              icon: $r('app.media.reader_arrow_forward'), selected: false
            }).onClick(() => this.openDetailSheet(Strings.get('theme_list'), '管理全部背景样式：新增、删除、排序'))
          }.height(56)
        }.width('100%').height(56).scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off)

        Row() {
          Text('翻页动画').fontSize(BODY_SMALL).fontColor(this.rsetTextSecondary).layoutWeight(1)
          Text(this.getPageAnimationLabel()).fontSize(LABEL_SMALL).fontColor(this.rsetTextSecondary).padding(8)
            .backgroundColor(this.rsetInnerBg).borderRadius(8)
            .onClick(() => this.openDetailSheet('翻页动画', '覆盖、滑动、仿真、滚动、淡入淡出、无动画'))
          Image($r('app.media.app_anim_speed')).width(20).height(20).fillColor(this.rsetTextSecondary).margin({ left: 12 })
          .onClick(() => this.openDetailSheet(Strings.get('page_anim_speed'), ''))
          .accessibilityText(Strings.get('page_anim_speed'))
          Image($r('app.media.app_padding')).width(20).height(20).fillColor(this.rsetTextSecondary).margin({ left: 14 })
            .onClick(() => this.openDetailSheet('页边距', ''))
          .accessibilityText(Strings.get('padding'))
        // 上游 sheet/GlobalThemePage.kt:148 设置组卡 cornerRadius=12dp（翻页/电子翻页动画外卡）
        }.padding(13).backgroundColor(this.rsetCardBg)
        .borderRadius(this.cardRadius(12)).margin({ top: 13 })
        Row() {
          Text('电子书翻页动画').fontSize(BODY_SMALL).fontColor(this.rsetTextSecondary).layoutWeight(1)
          Text(this.getPageAnimationEInkLabel()).fontSize(LABEL_SMALL).fontColor(this.rsetTextSecondary).padding(8)
            .backgroundColor(this.rsetInnerBg).borderRadius(8)
            .onClick(() => this.openDetailSheet('电子书翻页动画', '仅电子书主题生效，默认淡入淡出'))
        // 上游 sheet/GlobalThemePage.kt:148 设置组卡 cornerRadius=12dp（翻页/电子翻页动画外卡）
        }.padding(13).backgroundColor(this.rsetCardBg)
        .borderRadius(this.cardRadius(12)).margin({ top: 13 })
      }.width('100%').padding({ left: 14, right: 14, bottom: 14 })
        // 批4：onAreaChange 挂 Scroll 内层 wrap-content Column 测真实内容高（探针2 已验，
        // 挂外层被 Swiper 拉伸的节点只能拿到 viewport 高）。
        .onAreaChange((_old: Area, now: Area) => this.recordPageHeight(0, now))
    }.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
    .width('100%')
    .scrollBar(BarState.Off)
    .align(Alignment.Top)
  }

  /**
   * 批4：记录某个页签页的真实内容高（onAreaChange 挂在 Scroll 内层 wrap-content Column 上，
   * 探针2 已证：挂外层 Swiper 子页根只能拿到 viewport 高）。对齐上游 ReadStyleSheet.kt:91-93
   * 的 Box.onSizeChanged { pageHeights[page] = size.height }：无条件持续测量，不因动画暂停。
   */
  private recordPageHeight(tab: number, area: Area): void {
    const h: number = Number(area.height);
    if (h <= 0) { return; }
    const measured: number = Math.round(h);
    if (this.pageHeights[tab] === measured) { return; }
    const next: number[] = this.pageHeights.slice();
    next[tab] = measured;
    this.pageHeights = next;
    if (this.selectedSettingsTab === tab) {
      this.animatePanelTo(measured);
    }
  }

  /**
   * 批4：animateTo 220ms Friction 驱动 Swiper 内容区高度，对齐上游 PagerHeight.kt:30 的弹簧过渡
   * （ReadStyleSheet.kt:86 把该高度作用到 HorizontalPager 自身，不是整个面板外壳）。
   */
  private animatePanelTo(target: number): void {
    animateTo({ duration: 220, curve: Curve.Friction }, () => {
      this.animatedHeight = target;
    });
  }

  private selectSettingsTab(index: number): void {
    if (index >= 2 && this.selectedSettingsTab < 2) {
      this.previousMainSettingsTab = this.selectedSettingsTab;
    }
    this.selectedSettingsTab = index;
    // 批4：切到已测过高度的页时平滑过渡；没测到（值为0）时保持 constraintSize 内容驱动兜底。
    const target: number = this.pageHeights[index];
    if (target > 0) { this.animatePanelTo(target); }
  }

  /** 步进器行：对齐上游 TinySliderSettingItem（行高 56dp、圆角 12dp、行内 − 数值 ＋）。 */
  /** 排版的正文/页眉/页脚子页共用同一组排版项（上游这三页字段相同，差异只在作用区块）。 */
  @Builder
  private TypographySettingsPage() {
    Scroll() {
      Column() {
        // 分组「字体」——对齐上游 TypographyBodyTab 的五个 SectionTitle 分组。
        MenuSettingSection({ title: Strings.get('text_font') })
        MenuSettingOption({ title: Strings.get('select_font'), detail: this.getCurrentFontDisplayName(), onRowClick: () => this.openFontSelection() })
        MenuSettingSwitch({ title: Strings.get('read_config_italic'), detail: '', checked: this.textItalic(),
          onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentTextItalicChanged(enabled)) })
        MenuSettingOption({ title: '字重', detail: this.getBodyWeightLabel(), onRowClick: () => this.openDetailSheet('文字效果', '配置文字效果') })
        MenuSettingOption({ title: Strings.get('chinese_converter'), detail: this.getChineseConverterLabel(), onRowClick: () => this.openDetailSheet(Strings.get('chinese_converter'), '按档位转换正文与章节标题的字形') })

        // 分组「颜色」——正文/强调拆两行，各自进信息颜色面板选日/夜色。
        MenuSettingSection({ title: '颜色' })
        MenuSettingOption({ title: '正文', detail: '', onRowClick: () => this.openDetailSheet('信息颜色', '选择文字颜色') })
        MenuSettingOption({ title: Strings.get('text_accent_color'), detail: '', onRowClick: () => this.openDetailSheet('信息颜色', '选择文字颜色') })

        // 分组「特效」——效果拆阴影/下划线/高亮规则三行，description 照抄上游。
        MenuSettingSection({ title: Strings.get('read_config_effects') })
        MenuSettingOption({ title: Strings.get('text_shadow_set'), detail: Strings.get('read_config_shadow_desc'), onRowClick: () => this.openDetailSheet('文字效果', '配置文字效果') })
        MenuSettingOption({ title: Strings.get('text_underline'), detail: Strings.get('read_config_underline_desc'), onRowClick: () => this.openDetailSheet(Strings.get('text_underline'), '配置下划线') })
        MenuSettingOption({ title: Strings.get('highlight_rule_config'), detail: Strings.get('read_config_regex_desc'), onRowClick: () => this.openHighlightRuleSheet() })

        // 分组「正文间距」——缩进/字距/段距/行距复用正文排版面板。
        MenuSettingSection({ title: '正文间距' })
        MenuSettingOption({ title: Strings.get('text_indent'), detail: '', onRowClick: () => this.openDetailSheet('正文排版', '调整正文排版') })
        MenuSettingOption({ title: Strings.get('text_letter_spacing'), detail: '', onRowClick: () => this.openDetailSheet('正文排版', '调整正文排版') })
        MenuSettingOption({ title: Strings.get('paragraph_size'), detail: '', onRowClick: () => this.openDetailSheet('正文排版', '调整正文排版') })
        MenuSettingOption({ title: Strings.get('line_size'), detail: '', onRowClick: () => this.openDetailSheet('正文排版', '调整正文排版') })

        // 分组「对齐」——两端/底部对齐拆两行开关，真接线。
        MenuSettingSection({ title: Strings.get('text_alignment') })
        MenuSettingSwitch({ title: Strings.get('text_full_justify'), detail: '', checked: this.textFullJustify(),
          onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentTextFullJustifyChanged(enabled)) })
        MenuSettingSwitch({ title: Strings.get('text_bottom_justify'), detail: '', checked: this.textBottomJustify(),
          onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentTextBottomJustifyChanged(enabled)) })
      }.width('100%').padding({ left: 18, right: 18, bottom: 16 })
    }.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false }).width('100%').scrollBar(BarState.Off)
  }

  // 正文页「字重」行的右值标签：与文字效果面板里的五档 chips 同一口径。
  private getBodyWeightLabel(): string {
    const labels: string[] = ['纤细', Strings.get('read_aloud_settings_general_tab'), '中等', '粗体', '特粗'];
    for (let i = 0; i < READER_BODY_WEIGHT_VALUES.length; i++) {
      if (this.textBold() === READER_BODY_WEIGHT_VALUES[i]) {
        return labels[i] ?? Strings.get('read_aloud_settings_general_tab');
      }
    }
    return `${this.textBold()}`;
  }

  // 正文页「高亮规则」入口：加载仓储规则后拉起自包含编辑页，保存走仓储真落盘。
  private async openHighlightRuleSheet(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context !== undefined) {
      this.highlightRules = await appContainer().readerHighlightRule.load(context);
    }
    this.highlightRuleSheetVisible = true;
  }

  private async saveHighlightRulesFromSettings(rules: ReaderHighlightRule[]): Promise<ReaderHighlightRule[]> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return rules; }
    return await appContainer().readerHighlightRule.save(context, rules);
  }

  @Builder
  private MenuStepperRow(title: string, value: number, minValue: number, maxValue: number,
    onChange: (value: number) => void) {
    Column() {
      Row() {
        Text(title).fontSize(LABEL_MEDIUM).fontColor(this.rsetTextPrimary).layoutWeight(1)
        Text('−').fontSize(TITLE_MEDIUM).fontColor(value > minValue ? this.rsetTextPrimary : this.rsetTextDisabled)
          .width(32).height(32).textAlign(TextAlign.Center)
          .backgroundColor(this.rsetInnerBg).borderRadius(8)
          .onClick(() => {
            if (value > minValue) { onChange(Math.max(minValue, value - 1)); }
          })
        Text(`${value}`).fontSize(LABEL_MEDIUM).fontColor(this.rsetTextPrimary).width(34).textAlign(TextAlign.Center)
          .margin({ left: 6, right: 6 })
        Text('＋').fontSize(TITLE_MEDIUM).fontColor(value < maxValue ? this.rsetTextPrimary : this.rsetTextDisabled)
          .width(32).height(32).textAlign(TextAlign.Center)
          .backgroundColor(this.rsetInnerBg).borderRadius(8)
          .onClick(() => {
            if (value < maxValue) { onChange(Math.min(maxValue, value + 1)); }
          })
      }.width('100%').height(56).padding({ left: 12, right: 12 })
        // 点标题区展开/收起滑杆（上游点整行展开 AppSlider）。
        .onClick(() => this.menuStepperExpanded = this.menuStepperExpanded === title ? '' : title)
      if (this.menuStepperExpanded === title) {
        Slider({ value: value, min: minValue, max: maxValue, step: 1, style: SliderStyle.InSet })
          .width('100%').padding({ left: 12, right: 12 })
          .selectedColor(this.themeColorAccent).trackColor(this.rsetTrack).blockColor(this.themeColorAccent)
          .showTips(false).margin({ bottom: 8 })
          .onChange((next: number, mode: SliderChangeMode) => onChange(Math.round(next)))
      }
    }.width('100%').backgroundColor(this.rsetCardBg).borderRadius(12)
      .margin({ left: 14, right: 14, bottom: 4 })
  }

  @Builder
  private menuSettingsContent() {
    Column() {
      Row() {
        ReaderTabRow({
          // 上游 SystemMenuPage.kt:119-123 的三个页签取 read_config_menu_system / read_menu_bottom_bar_layout / title_bar_layout，
          // 中文依次是「菜单」「底栏布局」「顶栏布局」（values-zh-rCN/strings.xml:1046、:2490、:2479）。
          titles: ['菜单', Strings.get('read_menu_bottom_bar_layout'), Strings.get('title_bar_layout')],
          selectedIndex: this.selectedMenuSettingsTab,
          onSelect: (index: number) => { this.selectedMenuSettingsTab = index; }
        })
      }.width('100%').padding({ left: 14, right: 14, bottom: 8 })

      // 上游 SystemMenuPage.kt:144-148 是 HorizontalPager：页签切换用动画滚到对应页，
      // 手势横滑也会回写选中页。这里用 Swiper 对齐这个形态。
      Swiper() {
        ForEach([0, 1, 2], (tab: number) => {
          this.MenuSettingsTabPage(tab)
        }, (tab: number) => `${tab}`)
      }
      .index(this.selectedMenuSettingsTab)
      .loop(false)
      .indicator(false)
      .width('100%')
      .layoutWeight(this.asSheet ? 0 : 1)
      .onChange((index: number) => this.selectedMenuSettingsTab = index)
    }.width('100%').layoutWeight(this.asSheet ? 0 : 1)
  }

  /** 菜单系统页的单个页签页（上游 GlobalMenuTab / BottomBarTab / TopBarTab）。 */
  @Builder
  private MenuSettingsTabPage(tab: number) {
      Scroll() {
        Column() {
          if (tab === 1) {
            // 上游 `SystemMenuPage.kt` 的 BottomBarTab 首项是 `TinyDropdownSettingItem(read_slider_mode)`。
            MenuSettingOption({
              title: Strings.get('read_slider_mode'),
              detail: '底栏是否显示进度滑动条',
              choices: this.getDetailChoices(Strings.get('read_slider_mode')),
              selectedIndex: this.readSliderMode() === '1' ? 1 : 0,
              onSelectChoice: (index: number) => this.onIntent(readerSettingsIntentReadSliderModeChanged(index === 1 ? '1' : '0'))
            }).margin({ left: 14, right: 14, bottom: 8 })
            // 上游 `SystemMenuPage.kt:589` 的 `SectionTitle(read_menu_icon_style)`「图标样式」
            // 就在 `read_menu_show_icon_text` 之前，本地原先漏了这个分组。
            MenuSettingSection({ title: Strings.get('read_menu_icon_style') })
            MenuSettingSwitch({
              title: Strings.get('read_menu_show_icon_text'),
              detail: '在阅读操作图标下显示文字',
              checked: this.showBottomActionText(),
              onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentBottomActionTextChanged(enabled))
            }).margin({ left: 14, right: 14, bottom: 8 })
            // 上游 `SystemMenuPage.kt:590-600` 是 `TinyDropdownSettingItem(read_menu_icon_container_style,
            // [plain, tonal, outlined], ["0","1","2"])`——下拉三项，不是三段并排按钮。
            MenuSettingSegments({
              title: Strings.get('read_menu_icon_container_style'),
              choices: [Strings.get('read_menu_icon_style_plain'), Strings.get('read_menu_icon_style_tonal'), Strings.get('read_menu_icon_style_outlined')],
              selectedIndex: this.bottomIconStyle(),
              onSelect: (index: number) => this.onIntent(readerSettingsIntentBottomIconStyleChanged(index))
            }).margin({ left: 14, right: 14, bottom: 8 })
            // 上游 TinySettingItems.kt:310、:324-364 是步进器行：行内只显示「− 数值 ＋」，
            // 点整行才展开滑杆。这里按同口径实现。
            this.MenuStepperRow(Strings.get('read_menu_icons_per_row'), this.bottomItemsPerRow(), 2, 8,
              (count: number) => this.onIntent(readerSettingsIntentBottomItemsPerRowChanged(count)))
            this.MenuStepperRow(Strings.get('read_menu_icon_row_count'), this.bottomRowCount(), 1, 2,
              (count: number) => this.onIntent(readerSettingsIntentBottomRowCountChanged(count)))
          }
          ForEach(this.getMenuSettingsEntries(tab), (entry: ReaderMenuSettingsEntry) => {
            this.menuSettingsEntry(entry)
          }, (entry: ReaderMenuSettingsEntry) => `${tab}-${entry.title}`)
        }.width('100%').padding({ top: 4, bottom: 8 })
        // 批4：菜单页内容高记到页签 1（全局页 0、菜单页 1 共用外层 Swiper）。
        .onAreaChange((_old: Area, now: Area) => this.recordPageHeight(1, now))
      }.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false }).width('100%')
        .layoutWeight(this.asSheet ? 0 : 1).scrollBar(BarState.Off)
  }

  @Builder
  private menuSettingsEntry(entry: ReaderMenuSettingsEntry) {
    if (entry.section === true) {
      MenuSettingSection({ title: this.menuEntryDisplayTitle(entry.title) })
    } else if (!this.isMenuSettingsEntryVisible(entry.title)) {
      Blank().height(0)
    } else if (entry.title === '底栏按钮配置' || entry.title === '标题栏操作按钮' || entry.title === '标题栏悬浮图标配置') {
      MenuSettingOption({ title: this.menuEntryDisplayTitle(entry.title), detail: entry.detail, onRowClick: () => this.handleMenuSettingsEntryClick(entry) })
    } else if (this.isMenuToggle(entry.title)) {
      MenuSettingSwitch({
        title: this.menuEntryDisplayTitle(entry.title),
        detail: entry.detail,
        checked: entry.title === '菜单栏边框'
          // 上游开关本体就是 readMenuBorderWidth > 0（SystemMenuPage.kt:398），没有独立布尔字段。
          ? this.readMenuBorderWidth() > 0
          : entry.title === '显示标题栏图标'
            ? this.showTitleBarIcons()
            : entry.title === '悬浮图标液态玻璃按钮'
              ? this.readMenuFloatingIconLiquidGlass()
            : entry.title === '底栏悬浮'
              ? this.readMenuFloatingBottomBar()
              : entry.title === '底栏模糊'
                // 上游「模糊效果」开关只看「是否不等于 None」，写回时固定 Haze（SystemMenuPage.kt:670-680）。
                ? this.readMenuBottomBarBlurMode() !== 0
                : entry.title === '底栏液态玻璃'
                  // 上游「液态玻璃背景」只在悬浮时出现，勾选写 LiquidGlass(1)（SystemMenuPage.kt:707-726）。
                  ? this.readMenuBottomBarBlurMode() === 1
                  : entry.title === '底栏按钮液态玻璃'
                    ? this.readMenuBottomBarLiquidGlassButtons()
                    : entry.title === '标题栏胶囊'
                      ? this.readMenuTopBarTitleCapsule()
                      : entry.title === '标题栏紧凑'
                        ? this.titleBarCompact()
                        : entry.title === '顶栏模糊'
                          // 上游「模糊效果」开关只认 Haze(2)（SystemMenuPage.kt:790-800）。
                          ? this.readMenuTopBarBlurMode() === 2
                          : entry.title === '顶栏液态玻璃按钮'
                            ? this.readMenuTopBarLiquidGlassButtons()
                            : entry.title === '合并标题栏按钮' ? this.readMenuTopBarMergeButtons() : false,
        onChange: (enabled: boolean) => {
          if (entry.title === '菜单栏边框') {
            // 打开时给上游默认宽度 1，关闭时写 0（SystemMenuPage.kt:401-406 的 BorderWidth(if (it) 1 else 0)）。
            this.onIntent(readerSettingsIntentReadMenuBorderWidthChanged(enabled ? 1 : 0));
          }
          else if (entry.title === '显示标题栏图标') { this.onIntent(readerSettingsIntentShowTitleBarIconsChanged(enabled)); }
          else if (entry.title === '悬浮图标液态玻璃按钮') { this.onIntent(readerSettingsIntentReadMenuFloatingIconLiquidGlassChanged(enabled)); }
          else if (entry.title === '底栏悬浮') { this.onIntent(readerSettingsIntentReadMenuFloatingBottomBarChanged(enabled)); }
          else if (entry.title === '底栏模糊') {
            // 打开写 Haze(2)、关闭写 None(0)，与上游开关的两个取值一致。
            this.onIntent(readerSettingsIntentReadMenuBottomBarBlurModeChanged(enabled ? 2 : 0));
          }
          else if (entry.title === '底栏液态玻璃') {
            // 上游：勾选写 LiquidGlass(1)；取消时若当前不是 None 就退回 Haze(2)，否则 None(0)。
            const next = enabled ? 1 : (this.effectiveBottomBarBlurMode() !== 0 ? 2 : 0);
            this.onIntent(readerSettingsIntentReadMenuBottomBarBlurModeChanged(next));
          }
          else if (entry.title === '底栏按钮液态玻璃') { this.onIntent(readerSettingsIntentReadMenuBottomBarLiquidGlassButtonsChanged(enabled)); }
          else if (entry.title === '标题栏胶囊') { this.onIntent(readerSettingsIntentReadMenuTopBarTitleCapsuleChanged(enabled)); }
          else if (entry.title === '标题栏紧凑') { this.onIntent(readerSettingsIntentTitleBarCompactChanged(enabled)); }
          else if (entry.title === '顶栏模糊') {
            // 上游：开写 Haze(2)、关写 None(0)，样式取当前值（SystemMenuPage.kt:790-805）。
            this.onIntent(readerSettingsIntentReadMenuTopBarBlurModeChanged(enabled ? 2 : 0));
          }
          else if (entry.title === '顶栏液态玻璃按钮') { this.onIntent(readerSettingsIntentReadMenuTopBarLiquidGlassButtonsChanged(enabled)); }
          else if (entry.title === '合并标题栏按钮') { this.onIntent(readerSettingsIntentReadMenuTopBarMergeButtonsChanged(enabled)); }
        }
      })
    } else if (this.isMenuSlider(entry.title)) {
      MenuSettingSlider({
        title: this.menuEntryDisplayTitle(entry.title),
        value: this.menuSliderValue(entry.title),
        minValue: this.menuSliderMinimum(entry.title),
        maxValue: this.menuSliderMaximum(entry.title),
        onChange: (value: number) => {
          if (entry.title === '底栏圆角') { this.onIntent(readerSettingsIntentReadMenuBottomCornerRadiusChanged(value)); }
          else if (entry.title === '菜单栏边框宽度') { this.onIntent(readerSettingsIntentReadMenuBorderWidthChanged(value)); }
          else if (entry.title === '菜单模糊半径') { this.onIntent(readerSettingsIntentReadMenuBlurRadiusChanged(value)); }
          // 上游只有 read_menu_blur_alpha 一个字段，菜单栏 tab 与底栏 tab 共用同一项（SystemMenuPage.kt:448-456），
          // 因此这里与「底栏模糊透明度」写同一个回调。
          else if (entry.title === '菜单模糊透明度') { this.onIntent(readerSettingsIntentReadMenuBlurAlphaChanged(value)); }
        }
      })
    } else if (this.getMenuChoices(entry.title).length > 0) {
      MenuSettingSegments({
        title: this.menuEntryDisplayTitle(entry.title),
        choices: this.getMenuChoices(entry.title),
        selectedIndex: this.getMenuSelectedIndex(entry.title),
        onSelect: (index: number) => {
          if (entry.title === '工具栏样式') { this.onIntent(readerSettingsIntentReadBarStyleChanged(index)); }
          if (entry.title === '菜单颜色来源') { this.onIntent(readerSettingsIntentReadMenuColorModeChanged(index)); }
          if (entry.title === '调色板风格') { this.onIntent(readerSettingsIntentReadMenuPaletteStyleChanged(MENU_PALETTE_VALUES[index] ?? '')); }
          if (entry.title === '显示亮度视图') { this.onIntent(readerSettingsIntentShowBrightnessViewChanged(['0', '1', '2'][index] ?? '0')); }
          if (entry.title === '亮度条位置') { this.onIntent(readerSettingsIntentBrightnessVwPosChanged(index === 0 ? '0' : '1')); }
          if (entry.title === '标题栏模式') { this.onIntent(readerSettingsIntentTitleBarModeChanged(['0', '1', '2', '3'][index] ?? '1')); }
          if (entry.title === '标题栏悬浮图标位置') { this.onIntent(readerSettingsIntentTitleBarIconPositionChanged(index)); }
          if (entry.title === '标题栏图标样式') { this.onIntent(readerSettingsIntentTitleBarIconStyleChanged(index)); }
          if (entry.title === '顶栏模糊样式') { this.onIntent(readerSettingsIntentReadMenuTopBarBlurStyleChanged(index === 1 ? 1 : 0)); }
          // 上游 TinyDropdownSettingItem 选完只写值、不叠开详情面板，这里同样不叠。
        }
      })
    } else if (this.isMenuColor(entry.title)) {
      MenuSettingColor({
        title: this.menuEntryDisplayTitle(entry.title),
        detail: entry.detail,
        dayColor: this.menuColorDay(entry.title),
        nightColor: this.menuColorNight(entry.title),
        readerNightMode: this.readerNightMode(),
        onColorTap: () => this.openDetailSheet(entry.title, entry.detail)
      })
        .onClick(() => this.openDetailSheet(entry.title, entry.detail))
    } else {
      MenuSettingOption({ title: this.menuEntryDisplayTitle(entry.title), detail: entry.detail, onRowClick: () => this.openDetailSheet(entry.title, entry.detail) })
    }
  }

  /**
   * 菜单系统 tab 的显示文案映射：内部仍用本地 title 作逻辑判断 key，
   * 这里把 29 项照上游 strings.xml 真值显示。撞名项（模糊效果/液态玻璃按钮等）
   * 上游本就共用名字，映射后显示一致而各判断链仍按内部名区分，功能不受影响。
   */
  private menuEntryDisplayTitle(title: string): string {
    if (title === '调色板风格') { return '调色板样式'; }
    if (title === '菜单颜色来源') { return '色板来源'; }
    if (title === '菜单背景颜色') { return '背景色'; }
    if (title === '菜单容器颜色') { return '容器背景色'; }
    if (title === '菜单强调颜色') { return '强调色'; }
    if (title === '菜单栏边框') { return '边框'; }
    if (title === '菜单栏边框宽度') { return '宽度'; }
    if (title === '菜单栏边框颜色') { return '颜色'; }
    if (title === '菜单模糊半径') { return '模糊半径'; }
    if (title === '菜单模糊透明度') { return '菜单不透明度'; }
    if (title === '菜单模糊颜色') { return '菜单着色'; }
    // 上游 `show_brightness_view` 的 SectionTitle 与下拉项用同一个 string
    // 「显示亮度调节控件」（`values-zh-rCN/strings.xml:1070`），本地内部 key 叫「显示亮度视图」。
    if (title === '显示亮度视图') { return '显示亮度调节控件'; }
    if (title === '显示标题栏图标') { return '显示浮动图标'; }
    if (title === '标题栏悬浮图标配置') { return '浮动图标'; }
    if (title === '标题栏悬浮图标位置') { return '浮动图标位置'; }
    if (title === '悬浮图标液态玻璃按钮') { return '液态玻璃按钮'; }
    if (title === '底栏按钮配置') { return '配置底部按钮'; }
    if (title === '底栏悬浮') { return '悬浮底栏'; }
    if (title === '底栏模糊') { return '模糊效果'; }
    if (title === '底栏模糊样式') { return '着色样式'; }
    if (title === '底栏液态玻璃') { return '液态玻璃背景'; }
    if (title === '底栏按钮液态玻璃') { return '液态玻璃按钮'; }
    if (title === '标题栏胶囊') { return '标题胶囊布局'; }
    if (title === '标题栏模式') { return '菜单标题显示方式'; }
    if (title === '标题栏操作按钮') { return '配置顶部按钮'; }
    if (title === '标题栏紧凑') { return '精简顶部按钮'; }
    if (title === '顶栏模糊') { return '模糊效果'; }
    if (title === '顶栏模糊样式') { return '着色样式'; }
    if (title === '顶栏液态玻璃按钮') { return '液态玻璃按钮'; }
    // 上游 `read_menu_icon_container_style` 中文是「图标容器样式」（`values-zh-rCN/strings.xml:2469`），
    // 与底栏页那一项同名，本地内部 key 叫「标题栏图标样式」。
    if (title === '标题栏图标样式') { return '图标容器样式'; }
    if (title === '合并标题栏按钮') { return '合并顶栏按钮'; }
    return title;
  }

  private handleMenuSettingsEntryClick(entry: ReaderMenuSettingsEntry): void {
    if (entry.title === '底栏按钮配置') {
      this.draftBottomActions = this.bottomActions().map(
        (item: ReaderBottomActionConfig): ReaderBottomActionConfig => ({ id: item.id, enabled: item.enabled })
      );
      this.bottomActionConfigVisible = true;
    } else if (entry.title === '标题栏操作按钮') {
      this.draftTopActions = this.topActions().map(
        (item: ReaderBottomActionConfig): ReaderBottomActionConfig => ({ id: item.id, enabled: item.enabled })
      );
      this.topActionConfigVisible = true;
    } else if (entry.title === '标题栏悬浮图标配置') {
      // 上游 FloatingBarIconConfigSheet 走通用按钮配置面板（排序 + 开关 + 自定义图标），
      // 这里复用顶栏操作按钮那套 sheet，只把草稿源换成浮动图标池。
      this.draftTopActions = this.floatingIcons().map(
        (item: ReaderBottomActionConfig): ReaderBottomActionConfig => ({ id: item.id, enabled: item.enabled })
      );
      this.floatingIconConfigVisible = true;
    }
  }

  /**
   * 实际生效的底栏模糊模式。对齐上游 `SystemMenuPage.kt:560-568`：
   * 非悬浮时如果存的是液态玻璃(1)，实际按雾化(2)渲染 —— 因为液态玻璃需要悬浮形状才成立。
   */
  private effectiveBottomBarBlurMode(): number {
    if (!this.readMenuFloatingBottomBar() && this.readMenuBottomBarBlurMode() === 1) { return 2; }
    return this.readMenuBottomBarBlurMode();
  }

  private isMenuToggle(title: string): boolean {
    return ['显示标题栏图标', '悬浮图标液态玻璃按钮', '标题栏胶囊', '标题栏紧凑', '顶栏液态玻璃按钮',
      '合并标题栏按钮', Strings.get('read_menu_show_icon_text'), '底栏悬浮', Strings.get('manga_reader_menu_bottom_bar_blur'), '顶栏模糊', Strings.get('manga_reader_menu_bottom_bar_liquid_glass'),
      '底栏按钮液态玻璃', '菜单栏边框'].includes(title);
  }

  private isMenuSlider(title: string): boolean {
    return title.includes('透明度') || title.includes('半径') || title.includes('边框宽度') || title.includes('圆角');
  }

  private isMenuColor(title: string): boolean {
    return title.includes('颜色') || title.includes('色');
  }

  private menuSliderValue(title: string): number {
    // 已接的两项读真值，其余仍是被 KI-E1/E2 接管的占位值。
    if (title === '底栏圆角') { return this.readMenuBottomCornerRadius(); }
    if (title === '菜单栏边框宽度') { return this.readMenuBorderWidth(); }
    if (title === '菜单模糊半径') { return this.readMenuBlurRadius(); }
    if (title === '菜单模糊透明度') { return this.readMenuBlurAlpha(); }
    if (title.includes('透明度')) { return 70; }
    if (title.includes('圆角')) { return 20; }
    if (title.includes('宽度')) { return 1; }
    return 8;
  }

  private menuSliderMaximum(title: string): number {
    // 底栏圆角上限对齐上游 0f..32f（SystemMenuPage.kt:645-655）。
    if (title === '底栏圆角') { return 32; }
    if (title.includes('透明度')) { return 100; }
    if (title.includes('边框宽度')) { return 4; }
    if (title.includes('宽度')) { return 10; }
    return 32;
  }

  private menuSliderMinimum(title: string): number {
    return title.includes('边框宽度') ? 1 : 0;
  }

  /**
   * 写回菜单颜色项的日/夜值。四项分别对应上游三个字段：
   * 「菜单背景颜色」→ readMenuBgColor / Night；「菜单容器颜色」→ readMenuContainerColor / Night；
   * 「种子色」与「菜单强调颜色」→ readMenuAccentColor / Night（上游两处 UI 共用这一对字段）。
   * 再点一次已选中的颜色 = 清除，回到上游的「0 = 未设置」。
   */
  private applyMenuColor(title: string, color: string, night: boolean): void {
    const current = night ? this.menuColorNight(title) : this.menuColorDay(title);
    const next = current.toUpperCase() === color.toUpperCase() ? '' : color;
    if (title === '菜单背景颜色') {
      if (night) { this.onIntent(readerSettingsIntentReadMenuBgColorNightChanged(next)); } else { this.onIntent(readerSettingsIntentReadMenuBgColorChanged(next)); }
      return;
    }
    if (title === '菜单容器颜色') {
      if (night) { this.onIntent(readerSettingsIntentReadMenuContainerColorNightChanged(next)); } else { this.onIntent(readerSettingsIntentReadMenuContainerColorChanged(next)); }
      return;
    }
    if (title === '菜单栏边框颜色') {
      if (night) { this.onIntent(readerSettingsIntentReadMenuBorderColorNightChanged(next)); } else { this.onIntent(readerSettingsIntentReadMenuBorderColorChanged(next)); }
      return;
    }
    if (title === '菜单文字颜色') {
      if (night) { this.onIntent(readerSettingsIntentReadMenuTextColorNightChanged(next)); } else { this.onIntent(readerSettingsIntentReadMenuTextColorChanged(next)); }
      return;
    }
    if (title === '菜单模糊颜色') {
      if (night) { this.onIntent(readerSettingsIntentReadMenuBlurColorNightChanged(next)); } else { this.onIntent(readerSettingsIntentReadMenuBlurColorChanged(next)); }
      return;
    }
    if (night) { this.onIntent(readerSettingsIntentReadMenuAccentColorNightChanged(next)); } else { this.onIntent(readerSettingsIntentReadMenuAccentColorChanged(next)); }
  }

  /**
   * 菜单颜色项的日间色。四项分别对应上游 `SystemMenuPage.kt:308-368` 的
   * `dayMenuAccentColor`（种子色与强调色共用）、`dayMenuBgColor`、`dayMenuContainerColor`；
   * 空串即上游的「0 = 未设置」。
   */
  private menuColorDay(title: string): string {
    if (title === '菜单背景颜色') { return this.readMenuBgColor(); }
    if (title === '菜单容器颜色') { return this.readMenuContainerColor(); }
    if (title === '菜单栏边框颜色') { return this.readMenuBorderColor(); }
    if (title === '菜单文字颜色') { return this.readMenuTextColor(); }
    if (title === '菜单模糊颜色') { return this.readMenuBlurColor(); }
    return this.readMenuAccentColor();
  }

  /** 菜单颜色项的夜间色，与 `menuColorDay` 一一对应，取上游的 xxxNight。 */
  private menuColorNight(title: string): string {
    if (title === '菜单背景颜色') { return this.readMenuBgColorNight(); }
    if (title === '菜单容器颜色') { return this.readMenuContainerColorNight(); }
    if (title === '菜单栏边框颜色') { return this.readMenuBorderColorNight(); }
    if (title === '菜单文字颜色') { return this.readMenuTextColorNight(); }
    if (title === '菜单模糊颜色') { return this.readMenuBlurColorNight(); }
    return this.readMenuAccentColorNight();
  }

  private getMenuChoices(title: string): string[] {
    if (title === '工具栏样式') { return ['跟随系统', '跟随阅读背景', '自定义']; }
    if (title === '调色板风格') { return ['跟随系统', '柔和', '中性', '鲜艳', '表现力', '彩虹', '水果拼盘', '单色', '仿真', '内容取色']; }
    if (title === '菜单颜色来源') { return ['种子色', '自定义颜色']; }
    if (title === '显示亮度视图') { return ['关闭', '横排', '竖排']; }
    if (title === '亮度条位置') { return ['左侧', '右侧']; }
    // 上游 title_bar_mode 四值（values-zh-rCN/arrays.xml:242-247、array_values.xml:146-151）：
    // "0" 书名在应用栏 + 章节名下一行；"1" 书名独立一行 + 章节名再一行；
    // "2" 只有书名（应用栏），无章节行；"3" 都不显示。
    if (title === '标题栏模式') {
      return ['在应用栏上显示', '在独立行上显示', '仅显示标题', '不显示'];
    }
    // 上游 title_bar_icon_position 四值（values-zh-rCN/strings.xml:2486-2489）。
    if (title === '标题栏悬浮图标位置') { return ['左上', '右上', '左下', '右下']; }
    if (title.includes('图标样式')) { return ['纯色', '色调', '描边']; }
    if (title.includes('模糊样式')) { return ['纯色', '渐变']; }
    return [];
  }

  private getMenuSelectedIndex(title: string): number {
    if (title === '工具栏样式') { return Math.max(0, Math.min(2, this.readBarStyle())); }
    if (title === '菜单颜色来源') { return Math.max(0, Math.min(1, this.readMenuColorMode())); }
    if (title === '调色板风格') {
      const paletteIndex = MENU_PALETTE_VALUES.indexOf(this.readMenuPaletteStyle());
      return paletteIndex >= 0 ? paletteIndex : 0;
    }
    if (title === '显示亮度视图') { return ['0', '1', '2'].indexOf(this.showBrightnessView()); }
    if (title === '亮度条位置') { return this.brightnessVwPos() === '0' ? 0 : 1; }
    if (title === '底栏模糊样式') { return this.readMenuBottomBarBlurStyle() === 1 ? 1 : 0; }
    if (title === '标题栏模式') { return Math.max(0, ['0', '1', '2', '3'].indexOf(this.titleBarMode())); }
    if (title === '标题栏悬浮图标位置') { return Math.max(0, Math.min(3, this.titleBarIconPosition())); }
    if (title === '标题栏图标样式') { return Math.max(0, Math.min(2, this.titleBarIconStyle())); }
    if (title === '顶栏模糊样式') { return this.readMenuTopBarBlurStyle() === 1 ? 1 : 0; }
    return 0;
  }

  private applyDetailChoicePreview(choice: string): void {
    this.detailSelectedOption = choice;
    const choices = this.getDetailChoices(this.detailSheetTitle);
    const choiceIndex = choices.indexOf(choice);
    if (this.detailSheetTitle === '显示模式' && choiceIndex >= 0) {
      this.onIntent(readerSettingsIntentInfoSettingsChanged(updateReaderInfoSettings(this.infoSettings(), {
        headerMode: this.infoSubTab === 0 ? choiceIndex : this.infoSettings().headerMode,
        footerMode: this.infoSubTab === 1 ? (choiceIndex === 1 ? 1 : 0) : this.infoSettings().footerMode
      })));
    }
    if (this.detailInfoSlot !== undefined && this.detailSheetTitle.endsWith('显示内容') && choiceIndex >= 0) {
      const tipValue = READ_INFO_TIP_VALUES[choiceIndex] ?? 0;
      if (tipValue === 18) {
        this.detailCustomText = this.getInfoTipTemplate(this.detailInfoSlot);
      } else {
        this.saveInfoTip(this.detailInfoSlot, tipValue);
      }
    }
    if (this.detailSheetTitle === '工具栏样式' && choiceIndex >= 0) {
      this.onIntent(readerSettingsIntentReadBarStyleChanged(choiceIndex));
    }
    if (this.detailSheetTitle === '菜单颜色来源' && choiceIndex >= 0) {
      this.onIntent(readerSettingsIntentReadMenuColorModeChanged(choiceIndex));
    }
    if (this.detailSheetTitle === '调色板风格' && choiceIndex >= 0) {
      this.onIntent(readerSettingsIntentReadMenuPaletteStyleChanged(MENU_PALETTE_VALUES[choiceIndex] ?? ''));
    }
    if (this.detailSheetTitle === '显示亮度视图' && choiceIndex >= 0) {
      this.onIntent(readerSettingsIntentShowBrightnessViewChanged(['0', '1', '2'][choiceIndex] ?? '0'));
    }
    if (this.detailSheetTitle === '亮度条位置' && choiceIndex >= 0) {
      this.onIntent(readerSettingsIntentBrightnessVwPosChanged(choiceIndex === 0 ? '0' : '1'));
    }
    if (this.detailSheetTitle === '底栏模糊样式' && choiceIndex >= 0) {
      this.onIntent(readerSettingsIntentReadMenuBottomBarBlurStyleChanged(choiceIndex === 1 ? 1 : 0));
    }
    if (this.detailSheetTitle === '标题栏模式' && choiceIndex >= 0) {
      this.onIntent(readerSettingsIntentTitleBarModeChanged(['0', '1', '2', '3'][choiceIndex] ?? '1'));
    }
    if (this.detailSheetTitle === '标题栏图标样式' && choiceIndex >= 0) {
      this.onIntent(readerSettingsIntentTitleBarIconStyleChanged(choiceIndex));
    }
    // 浮动图标位置四值（上游 title_bar_icon_position，SystemMenuPage.kt:512-520）。
    if (this.detailSheetTitle === '标题栏悬浮图标位置' && choiceIndex >= 0) {
      this.onIntent(readerSettingsIntentTitleBarIconPositionChanged(choiceIndex));
    }
    if (this.detailSheetTitle === '顶栏模糊样式' && choiceIndex >= 0) {
      this.onIntent(readerSettingsIntentReadMenuTopBarBlurStyleChanged(choiceIndex === 1 ? 1 : 0));
    }
    if (this.detailSheetTitle === '中文简繁体转换' && choiceIndex >= 0) {
      this.onIntent(readerSettingsIntentChineseConverterTypeChanged(choiceIndex));
    }
    if (this.detailSheetTitle === '翻页动画' && choiceIndex >= 0) { this.onIntent(readerSettingsIntentPageAnimationChanged(choiceIndex)); }
    if (this.detailSheetTitle === '电子书翻页动画' && choiceIndex >= 0) { this.onIntent(readerSettingsIntentPageAnimationEInkChanged(choiceIndex)); }
    if (this.detailSheetTitle === '翻页动画速度' && choiceIndex >= 0) { this.onIntent(readerSettingsIntentAnimationSpeedChanged(choiceIndex)); }
    if (this.detailSheetTitle === '屏幕方向' && choiceIndex >= 0) { this.onIntent(readerSettingsIntentScreenOrientationChanged(choiceIndex.toString())); }
    if (this.detailSheetTitle === '屏幕超时' && choiceIndex >= 0) {
      this.onIntent(readerSettingsIntentKeepLightChanged(['0', '60', '300', '600', '-1'][choiceIndex] ?? '0'));
    }
    if (this.detailSheetTitle === '平板/横屏双页' && choiceIndex >= 0) {
      this.onIntent(readerSettingsIntentDoubleHorizontalPageChanged(['0', '1', '2', '3'][choiceIndex] ?? '0'));
    }
    if (this.detailSheetTitle === '进度条行为' && choiceIndex >= 0) {
      this.onIntent(readerSettingsIntentProgressBehaviorChanged(choiceIndex === 1 ? 'chapter' : 'page'));
    }
    if (this.detailSheetTitle === '滑动条显示样式' && choiceIndex >= 0) {
      this.onIntent(readerSettingsIntentReadSliderModeChanged(choiceIndex === 1 ? '1' : '0'));
    }
    if (this.detailSheetTitle === '点击图片行为' && choiceIndex >= 0) {
      this.onIntent(readerSettingsIntentClickImageBehaviorChanged(choiceIndex.toString()));
    }
    if (choiceIndex >= 0 && this.detailSheetTitle === '页眉日间文字颜色') {
      this.onIntent(readerSettingsIntentInfoSettingsChanged(updateReaderInfoSettings(this.infoSettings(), {
        tipHeaderColor: READER_INFO_COLOR_VALUES[choiceIndex] ?? 0
      })));
    }
    if (choiceIndex >= 0 && this.detailSheetTitle === '页眉夜间文字颜色') {
      this.onIntent(readerSettingsIntentInfoSettingsChanged(updateReaderInfoSettings(this.infoSettings(), {
        tipHeaderColorNight: READER_INFO_COLOR_VALUES[choiceIndex] ?? 0
      })));
    }
    if (choiceIndex >= 0 && this.detailSheetTitle === '页脚日间文字颜色') {
      this.onIntent(readerSettingsIntentInfoSettingsChanged(updateReaderInfoSettings(this.infoSettings(), {
        tipFooterColor: READER_INFO_COLOR_VALUES[choiceIndex] ?? 0
      })));
    }
    if (choiceIndex >= 0 && this.detailSheetTitle === '页脚夜间文字颜色') {
      this.onIntent(readerSettingsIntentInfoSettingsChanged(updateReaderInfoSettings(this.infoSettings(), {
        tipFooterColorNight: READER_INFO_COLOR_VALUES[choiceIndex] ?? 0
      })));
    }
    if (choiceIndex >= 0 && this.detailSheetTitle === '分割线颜色') {
      const dividerColors: number[] = [-1, 0, -16777216, -8355712, -1, -65536, -16711936, -16776961];
      this.onIntent(readerSettingsIntentInfoSettingsChanged(updateReaderInfoSettings(this.infoSettings(), {
        tipDividerColor: dividerColors[choiceIndex] ?? -1
      })));
    }
  }

  private isMenuSettingsEntryVisible(title: string): boolean {
    // 底栏布局子页的两条互斥规则必须先判：下面那句 tab 短路会直接 return true，
    // 放在短路之后等于永不生效（本函数第一版就踩了这个坑）。
    // 与上游两个 AnimatedVisibility 一一对应 —— 非悬浮才显示「模糊样式」下拉，
    // 悬浮才显示「液态玻璃背景」开关（SystemMenuPage.kt:684-726）。
    // 上游 AnimatedVisibility(visible = !preferences.readMenuTopBarTitleCapsule)
    // 包住了「菜单标题显示方式」下拉（SystemMenuPage.kt:730 一带），胶囊开着就不显示。
    // 注意：必须写在下面 selectedMenuSettingsTab 短路之前，否则在标题栏 tab 里永不生效。
    if (title === '标题栏模式') { return !this.readMenuTopBarTitleCapsule(); }
    if (title === '底栏模糊样式') { return !this.readMenuFloatingBottomBar(); }
    if (title === '底栏液态玻璃') { return this.readMenuFloatingBottomBar(); }
    if (this.selectedMenuSettingsTab !== 0) { return true; }
    // 三条可见性逐条照上游 SystemMenuPage.kt:276-320 的 AnimatedVisibility：
    // 调色板风格 showPaletteStyle = bottomMode == 1 || (bottomMode == 2 && colorMode == 0)；
    // 色板来源 bottomMode == 2；种子色 = 色板来源为种子色；三个自定义颜色 = 色板来源为自定义颜色。
    if (title === '调色板风格') {
      return this.readBarStyle() === 1 || (this.readBarStyle() === 2 && this.readMenuColorMode() === 0);
    }
    if (title === '菜单颜色来源') { return this.readBarStyle() === 2; }
    if (title === '亮度条位置') { return this.showBrightnessView() === '2'; }
    if (title === '种子色') { return this.readBarStyle() === 2 && this.readMenuColorMode() === 0; }
    if (title === '菜单背景颜色' || title === '菜单容器颜色' || title === '菜单强调颜色') {
      return this.readBarStyle() === 2 && this.readMenuColorMode() === 1;
    }
    if (title === '标题栏悬浮图标配置' || title === '标题栏悬浮图标位置' || title === '悬浮图标液态玻璃按钮') {
      // 上游 SystemMenuPage.kt:497-500 用 AnimatedVisibility(visible = preferences.showTitleBarIcons) 包住这三项。
      return this.showTitleBarIcons();
    }
    // 上游 SystemMenuPage.kt:408-436 用 AnimatedVisibility(visible = borderEnabled) 包住宽度与颜色，
    // borderEnabled 就是 readMenuBorderWidth > 0。
    if (title === '菜单栏边框宽度' || title === '菜单栏边框颜色') { return this.readMenuBorderWidth() > 0; }
    return true;
  }

  private getInfoTipValue(slot: ReaderInfoSlot): number {
    if (slot === 'headerLeft') { return this.infoSettings().tipHeaderLeft; }
    if (slot === 'headerMiddle') { return this.infoSettings().tipHeaderMiddle; }
    if (slot === 'headerRight') { return this.infoSettings().tipHeaderRight; }
    if (slot === 'footerLeft') { return this.infoSettings().tipFooterLeft; }
    if (slot === 'footerMiddle') { return this.infoSettings().tipFooterMiddle; }
    return this.infoSettings().tipFooterRight;
  }

  private getInfoTipTemplate(slot: ReaderInfoSlot): string {
    if (slot === 'headerLeft') { return this.infoSettings().customTipHeaderLeft; }
    if (slot === 'headerMiddle') { return this.infoSettings().customTipHeaderMiddle; }
    if (slot === 'headerRight') { return this.infoSettings().customTipHeaderRight; }
    if (slot === 'footerLeft') { return this.infoSettings().customTipFooterLeft; }
    if (slot === 'footerMiddle') { return this.infoSettings().customTipFooterMiddle; }
    return this.infoSettings().customTipFooterRight;
  }

  private setInfoTipValue(settings: ReaderInfoSettings, slot: ReaderInfoSlot, value: number): ReaderInfoSettings {
    if (slot === 'headerLeft') { return updateReaderInfoSettings(settings, { tipHeaderLeft: value }); }
    if (slot === 'headerMiddle') { return updateReaderInfoSettings(settings, { tipHeaderMiddle: value }); }
    if (slot === 'headerRight') { return updateReaderInfoSettings(settings, { tipHeaderRight: value }); }
    if (slot === 'footerLeft') { return updateReaderInfoSettings(settings, { tipFooterLeft: value }); }
    if (slot === 'footerMiddle') { return updateReaderInfoSettings(settings, { tipFooterMiddle: value }); }
    return updateReaderInfoSettings(settings, { tipFooterRight: value });
  }

  private setInfoTipTemplate(settings: ReaderInfoSettings, slot: ReaderInfoSlot, value: string): ReaderInfoSettings {
    if (slot === 'headerLeft') { return updateReaderInfoSettings(settings, { customTipHeaderLeft: value }); }
    if (slot === 'headerMiddle') { return updateReaderInfoSettings(settings, { customTipHeaderMiddle: value }); }
    if (slot === 'headerRight') { return updateReaderInfoSettings(settings, { customTipHeaderRight: value }); }
    if (slot === 'footerLeft') { return updateReaderInfoSettings(settings, { customTipFooterLeft: value }); }
    if (slot === 'footerMiddle') { return updateReaderInfoSettings(settings, { customTipFooterMiddle: value }); }
    return updateReaderInfoSettings(settings, { customTipFooterRight: value });
  }

  private saveInfoTip(slot: ReaderInfoSlot, value: number, template: string = ''): void {
    let next: ReaderInfoSettings = this.infoSettings();
    const slots: ReaderInfoSlot[] = ['headerLeft', 'headerMiddle', 'headerRight', 'footerLeft', 'footerMiddle', 'footerRight'];
    if (value !== 0) {
      for (let index = 0; index < slots.length; index++) {
        const other = slots[index];
        if (other !== undefined && other !== slot && this.getInfoTipValue(other) === value) {
          next = this.setInfoTipValue(next, other, 0);
        }
      }
    }
    next = this.setInfoTipValue(next, slot, value);
    if (value === 18) { next = this.setInfoTipTemplate(next, slot, template); }
    this.onIntent(readerSettingsIntentInfoSettingsChanged(next));
  }

  private openInfoTipSheet(position: string, custom: boolean = false): void {
    const isHeader = this.infoSubTab === 0;
    const slot: ReaderInfoSlot = isHeader
      ? (position === '左侧' ? 'headerLeft' : position === '中间' ? 'headerMiddle' : 'headerRight')
      : (position === '左侧' ? 'footerLeft' : position === '中间' ? 'footerMiddle' : 'footerRight');
    this.openDetailSheet(`${position}显示内容`, '选择此位置显示的信息类型');
    this.detailInfoSlot = slot;
    const value = this.getInfoTipValue(slot);
    const index = READ_INFO_TIP_VALUES.indexOf(value);
    this.detailSelectedOption = custom ? '自定义' : (this.getInfoTipChoices()[index] ?? '无');
    this.detailCustomText = this.getInfoTipTemplate(slot);
  }

  /**
   * 信息页槽位下拉直选。上游 `TypographyPage.kt:125-136 handleTipChange`：
   * 选到 `tipCustom`（本地值 18）时不立即写配置，而是把该槽位记为待编辑的自定义目标、
   * 弹出 `TypographyCustomTipDialog` 让用户填模板；其余值先 `clearRepeat(value)` 清掉
   * 其它槽位的同值，再写本槽位。本地 `saveInfoTip` 已含 clearRepeat 语义（`:1781`）。
   */
  private selectInfoTip(slot: ReaderInfoSlot, position: string, tipValue: number): void {
    if (tipValue === 18) {
      this.openInfoTipSheet(position, true);
      return;
    }
    this.saveInfoTip(slot, tipValue);
  }

  private saveCustomInfoTip(): void {
    if (this.detailInfoSlot === undefined) { return; }
    this.saveInfoTip(this.detailInfoSlot, 18, this.detailCustomText);
    this.detailSheetVisible = false;
  }

  @Builder
  private informationSettingsContent() {
    Column() {
      Row() {
        ReaderTabRow({
          titles: [Strings.get('header'), '页脚'],
          selectedIndex: this.infoSubTab,
          trailingIcon: $r('app.media.app_padding'),
          onSelect: (index: number) => { this.infoSubTab = index; },
          onTrailing: (): void => { this.openDetailSheet('页边距', ''); }
        }).layoutWeight(1)
      }.width('100%').padding({ left: 14, right: 14, bottom: 8 })
      Scroll() {
        Column() {
          MenuSettingSection({ title: '内容' })
          // 上游 `TypographyTabs.kt:700-740`：`TinyDropdownSettingItem(title = header|footer,
          // imageVector = ViewHeadline|ViewAgenda)`，页眉三档、页脚两档，下拉直选。
          MenuSettingOption({
            icon: $r('app.media.reader_info_heading'),
            title: this.infoSubTab === 0 ? '页眉' : '页脚',
            choices: this.getDetailChoices(Strings.get('highlight_tag_display_mode')),
            selectedIndex: this.infoSubTab === 0
              ? Math.max(0, Math.min(2, this.infoSettings().headerMode))
              : Math.max(0, Math.min(1, this.infoSettings().footerMode)),
            onSelectChoice: (index: number) => this.onIntent(readerSettingsIntentInfoSettingsChanged(updateReaderInfoSettings(this.infoSettings(), {
              headerMode: this.infoSubTab === 0 ? index : this.infoSettings().headerMode,
              footerMode: this.infoSubTab === 1 ? index : this.infoSettings().footerMode
            })))
          })
          // 上游 `TypographyTabs.kt:745-790`：三个 `TipPositionDropdown(label = left|middle|right,
          // tipNames = R.array.read_tip, imageVector = AlignHorizontalLeft|Center|Right)`。
          MenuSettingOption({
            icon: $r('app.media.reader_info_align_left'),
            title: Strings.get('left'),
            choices: this.getInfoTipChoices(),
            selectedIndex: Math.max(0, READ_INFO_TIP_VALUES.indexOf(this.getInfoTipValue(
              this.infoSubTab === 0 ? 'headerLeft' : 'footerLeft'))),
            onSelectChoice: (index: number) => this.selectInfoTip(
              this.infoSubTab === 0 ? 'headerLeft' : 'footerLeft', '左', READ_INFO_TIP_VALUES[index] ?? 0)
          })
          MenuSettingOption({
            icon: $r('app.media.reader_info_align_center'),
            title: '中',
            choices: this.getInfoTipChoices(),
            selectedIndex: Math.max(0, READ_INFO_TIP_VALUES.indexOf(this.getInfoTipValue(
              this.infoSubTab === 0 ? 'headerMiddle' : 'footerMiddle'))),
            onSelectChoice: (index: number) => this.selectInfoTip(
              this.infoSubTab === 0 ? 'headerMiddle' : 'footerMiddle', '中', READ_INFO_TIP_VALUES[index] ?? 0)
          })
          MenuSettingOption({
            icon: $r('app.media.reader_info_align_right'),
            title: Strings.get('right'),
            choices: this.getInfoTipChoices(),
            selectedIndex: Math.max(0, READ_INFO_TIP_VALUES.indexOf(this.getInfoTipValue(
              this.infoSubTab === 0 ? 'headerRight' : 'footerRight'))),
            onSelectChoice: (index: number) => this.selectInfoTip(
              this.infoSubTab === 0 ? 'headerRight' : 'footerRight', '右', READ_INFO_TIP_VALUES[index] ?? 0)
          })
          MenuSettingSection({ title: '分隔线' })
          // 上游 `TypographyTabs.kt:800-830`：`TinySwitchSettingItem(showLine, imageVector = Minimize)`。
          MenuSettingSwitch({
            icon: $r('app.media.reader_info_minimize'),
            title: '显示分隔线',
            checked: this.infoSubTab === 0 ? this.infoSettings().showHeaderLine : this.infoSettings().showFooterLine,
            onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentInfoSettingsChanged(updateReaderInfoSettings(this.infoSettings(), {
              showHeaderLine: this.infoSubTab === 0 ? enabled : this.infoSettings().showHeaderLine,
              showFooterLine: this.infoSubTab === 1 ? enabled : this.infoSettings().showFooterLine
            })))
          })
          // 上游 `TypographyTabs.kt:835-860`：`TinyColorSettingItem(tip_divider_color,
          // description = tip_divider_color_shared_desc「页眉与页脚共用」, imageVector = Palette)`。
          MenuSettingPalette({
            icon: $r('app.media.reader_info_palette'),
            title: '分隔线',
            selectedColor: this.infoSettings().tipDividerColor === -1
              ? '' : this.infoColorToHex(this.infoSettings().tipDividerColor),
            onPick: () => this.openColorPicker('分隔线', this.infoSettings().tipDividerColor === -1
              ? '#00000000' : this.infoColorToHex(this.infoSettings().tipDividerColor),
              (color: string) => this.onIntent(readerSettingsIntentInfoSettingsChanged(updateReaderInfoSettings(this.infoSettings(), {
                tipDividerColor: color.length === 0 ? -1 : this.infoHexToColorValue(color)
              }))))
          })
          MenuSettingSection({ title: Strings.get('text_typeface') })
          if (this.infoSubTab === 1) {
            MenuSettingSwitch({
              title: Strings.get('apply_header_style'), checked: this.infoSettings().applyHeaderStyle,
              onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentInfoSettingsChanged(
                updateReaderInfoSettings(this.infoSettings(), { applyHeaderStyle: enabled })))
            })
          }
          if (this.infoSubTab === 0 || !this.infoSettings().applyHeaderStyle) {
            // 上游 `TypographyTabs.kt:865-885`：`TinyClickableSettingItem(select_font,
            // imageVector = TextFields)`，尾部是 ChevronRight（本组 choices 空即该形态）。
            MenuSettingOption({
              icon: $r('app.media.reader_info_text_fields'),
              title: Strings.get('select_font'),
              detail: this.getInfoFontDisplayName(), onRowClick: () => this.openInfoFontSelection() })
            // 上游 `TypographyTabs.kt:888-900`：`TinySliderSettingItem(font_size, 0f..100f,
            // imageVector = FormatSize)`——折叠态一行 + 尾部步进器，点开才出滑杆。
            MenuSettingSlider({
              icon: $r('app.media.reader_info_format_size'),
              title: '字号',
              value: this.infoSubTab === 0 ? this.infoSettings().headerFontSize : this.infoSettings().footerFontSize,
              minValue: 0, maxValue: 100,
              onChange: (value: number) => this.onIntent(readerSettingsIntentInfoSettingsChanged(updateReaderInfoSettings(this.infoSettings(), {
                headerFontSize: this.infoSubTab === 0 ? value : this.infoSettings().headerFontSize,
                footerFontSize: this.infoSubTab === 1 ? value : this.infoSettings().footerFontSize
              })))
            })
            UiColorModeRow({
              title: '颜色',
              dayColor: this.infoColorToHex(this.infoSubTab === 0
                ? this.infoSettings().tipHeaderColor : this.infoSettings().tipFooterColor),
              nightColor: this.infoColorToHex(this.infoSubTab === 0
                ? this.infoSettings().tipHeaderColorNight : this.infoSettings().tipFooterColorNight),
              colors: READER_INFO_COLOR_HEX,
              showFollow: true,
              onDayChange: (hex: string) => this.onIntent(readerSettingsIntentInfoSettingsChanged(updateReaderInfoSettings(this.infoSettings(), {
                tipHeaderColor: this.infoSubTab === 0
                  ? this.infoHexToColorValue(hex) : this.infoSettings().tipHeaderColor,
                tipFooterColor: this.infoSubTab === 1
                  ? this.infoHexToColorValue(hex) : this.infoSettings().tipFooterColor
              }))),
              onNightChange: (hex: string) => this.onIntent(readerSettingsIntentInfoSettingsChanged(updateReaderInfoSettings(this.infoSettings(), {
                tipHeaderColorNight: this.infoSubTab === 0
                  ? this.infoHexToColorValue(hex) : this.infoSettings().tipHeaderColorNight,
                tipFooterColorNight: this.infoSubTab === 1
                  ? this.infoHexToColorValue(hex) : this.infoSettings().tipFooterColorNight
              })))
            })
          }
        }.width('100%').padding({ left: 14, right: 14, bottom: 12 })
        // 批4：信息页内容高记到页签 2（内容少时面板应明显矮，验证内容驱动）。
        .onAreaChange((_old: Area, now: Area) => this.recordPageHeight(2, now))
      }.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
        .layoutWeight(this.asSheet ? 0 : 1).scrollBar(BarState.Off)
    }.width('100%').layoutWeight(this.asSheet ? 0 : 1)
  }

  // ===== G-08 应用级「阅读界面」页（上游 ReadConfigScreen.kt）=====
  // 上游这一页是独立的应用级路由页：单列 LazyColumn（无页签）+ 三个 SplicedColumnGroup
  // （screen_settings「屏幕显示与亮度」17 项 / page_control「翻页控制」8 项 / other「其它」17 项），
  // 全部用全尺寸族设置行（SettingItem / SwitchSettingItem / SliderSettingItem /
  // DropdownListSettingItem / ClickableSettingItem）。
  // 本地 asSheet=false 且非 embedded 时走的正是这一页（ProfileRoute.APP_READ_SETTINGS），
  // 因此单独用 components/settings/ 的 Ui* 全尺寸族渲染，不复用阅读页内的 Tiny 口径 MenuSetting*。
  private updateAppReadHeader(): void {
    const offset = this.appReadScroller.currentOffset().yOffset;
    this.appReadHeaderCollapsed = offset > HEADER_COLLAPSE_THRESHOLD
      ? true
      : offset < HEADER_EXPAND_THRESHOLD
        ? false
        : this.appReadHeaderCollapsed;
  }

  /** 下拉项的值→显示文案：上游 DropdownListSettingItem 的 displayEntries 与 entryValues 两张表。 */
  private appReadChoiceLabel(choices: string[], values: string[], value: string): string {
    const index = values.indexOf(value);
    return index < 0 ? '' : (choices[index] ?? '');
  }

  @Builder
  private appReadScreenSettings() {
    // 上游 ReadConfigScreen.kt:54-210 的 screen_settings 组，17 项，顺序逐条照抄。
    UiSection({ title: Strings.get('screen_settings') }) {
      UiDropdown({
        title: Strings.get('screen_direction'),
        option: this.screenOrientation(),
        options: ['0', '1', '2', '3', '4', '5'],
        labelOf: (value: string) => this.appReadChoiceLabel(
          this.getDetailChoices(Strings.get('screen_direction')), ['0', '1', '2', '3', '4', '5'], value),
        onSelect: (value: string) => this.onIntent(readerSettingsIntentScreenOrientationChanged(value))
      })
      UiDropdown({
        title: Strings.get('keep_light'),
        option: this.keepLight(),
        options: ['0', '60', '300', '600', '-1'],
        labelOf: (value: string) => this.appReadChoiceLabel(
          this.getDetailChoices(Strings.get('keep_light')), ['0', '60', '300', '600', '-1'], value),
        onSelect: (value: string) => this.onIntent(readerSettingsIntentKeepLightChanged(value))
      })
      UiSwitch({
        title: Strings.get('pt_hide_status_bar'),
        value: this.hideStatusBar(),
        onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentHideStatusBarChanged(enabled))
      })
      UiSwitch({
        title: Strings.get('pt_hide_navigation_bar'),
        value: this.hideNavigationBar(),
        onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentHideNavigationBarChanged(enabled))
      })
      UiSwitch({
        title: Strings.get('padding_display_cutouts'),
        value: this.paddingDisplayCutouts(),
        onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentPaddingDisplayCutoutsChanged(enabled))
      })
      UiDropdown({
        title: Strings.get('title_bar_mode'),
        option: this.titleBarMode(),
        options: ['0', '1', '2', '3'],
        labelOf: (value: string) => this.appReadChoiceLabel(
          this.getDetailChoices('标题栏模式'), ['0', '1', '2', '3'], value),
        onSelect: (value: string) => this.onIntent(readerSettingsIntentTitleBarModeChanged(value))
      })
      // 上游 menu_alpha：description = menu_alpha_sum（「当前 %d%%」），默认 60，范围 0..100。
      UiSlider({
        title: '菜单不透明度',
        detail: `当前 ${this.menuAlpha()}%`,
        value: this.menuAlpha(),
        minValue: 0,
        maxValue: 100,
        stepValue: 1,
        onChange: (value: number) => this.onIntent(readerSettingsIntentMenuAlphaChanged(value))
      })
      UiSwitch({
        title: Strings.get('read_body_to_lh'),
        value: this.readBodyToLh(),
        onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentReadBodyToLhChanged(enabled))
      })
      UiSwitch({
        title: Strings.get('read_change_all'),
        detail: Strings.get('read_change_all_s'),
        value: this.defaultSourceChangeAll(),
        onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentDefaultSourceChangeAllChanged(enabled))
      })
      UiSwitch({
        title: Strings.get('text_full_justify'),
        value: this.textFullJustify(),
        onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentTextFullJustifyChanged(enabled))
      })
      UiSwitch({
        title: Strings.get('text_bottom_justify'),
        value: this.textBottomJustify(),
        onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentTextBottomJustifyChanged(enabled))
      })
      UiSwitch({
        title: Strings.get('adapt_special_style'),
        value: this.adaptSpecialStyle(),
        onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentAdaptSpecialStyleChanged(enabled))
      })
      UiSwitch({
        title: Strings.get('use_zh_layout'),
        value: this.useZhLayout(),
        onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentUseZhLayoutChanged(enabled))
      })
      UiAction({
        title: Strings.get('eye_protection'),
        option: this.eyeProtectionSummary(),
        onSelect: () => this.openDetailSheet(Strings.get('eye_protection'), '配置护眼模式、色温与日夜参数')
      })
      UiDropdown({
        title: Strings.get('show_brightness_view'),
        option: this.showBrightnessView(),
        options: ['0', '1', '2'],
        labelOf: (value: string) => this.appReadChoiceLabel(
          this.getDetailChoices('显示亮度视图'), ['0', '1', '2'], value),
        onSelect: (value: string) => this.onIntent(readerSettingsIntentShowBrightnessViewChanged(value))
      })
      // 上游 ReadConfigScreen.kt:191 的 brightness_bar_position 外层是 if (settings.showBrightnessView == "2")，
      // 只有亮度条选「竖排」时才出现位置选项。
      if (this.showBrightnessView() === '2') {
        UiDropdown({
          title: Strings.get('brightness_bar_position'),
          option: this.brightnessVwPos(),
          options: ['0', '1'],
          labelOf: (value: string) => this.appReadChoiceLabel(
            this.getDetailChoices(Strings.get('brightness_bar_position')), ['0', '1'], value),
          onSelect: (value: string) => this.onIntent(readerSettingsIntentBrightnessVwPosChanged(value))
        })
      }
      UiSwitch({
        title: Strings.get('use_underline'),
        value: this.useUnderline(),
        showDivider: false,
        onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentUseUnderlineChanged(enabled))
      })
    }
  }

  @Builder
  private appReadPageControl() {
    // 上游 ReadConfigScreen.kt:212-286 的 page_control 组，8 项。
    UiSection({ title: Strings.get('page_control') }) {
      UiDropdown({
        title: Strings.get('read_slider_mode'),
        option: this.readSliderMode(),
        options: ['0', '1'],
        labelOf: (value: string) => this.appReadChoiceLabel(
          this.getDetailChoices(Strings.get('read_slider_mode')), ['0', '1'], value),
        onSelect: (value: string) => this.onIntent(readerSettingsIntentReadSliderModeChanged(value))
      })
      UiDropdown({
        title: Strings.get('double_page_horizontal'),
        option: this.doubleHorizontalPage(),
        options: ['0', '1', '2', '3'],
        labelOf: (value: string) => this.appReadChoiceLabel(
          READER_COLUMN_MODE_TITLES as string[], ['0', '1', '2', '3'], value),
        onSelect: (value: string) => this.onIntent(readerSettingsIntentDoubleHorizontalPageChanged(value))
      })
      UiDropdown({
        title: Strings.get('progress_bar_behavior'),
        option: this.progressBehavior(),
        options: ['page', 'chapter'],
        labelOf: (value: string) => this.appReadChoiceLabel(
          this.getDetailChoices(Strings.get('progress_bar_behavior')), ['page', 'chapter'], value),
        onSelect: (value: string) => this.onIntent(readerSettingsIntentProgressBehaviorChanged(value))
      })
      UiSwitch({
        title: Strings.get('mouse_wheel_page'),
        value: this.mouseWheelPage(),
        onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentMouseWheelPageChanged(enabled))
      })
      UiSwitch({
        title: '音量键翻页',
        value: this.volumeKeyPage(),
        onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentVolumeKeyPageChanged(enabled))
      })
      UiSwitch({
        title: Strings.get('volume_key_page_on_play'),
        value: this.volumeKeyPageOnPlay(),
        onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentVolumeKeyPageOnPlayChanged(enabled))
      })
      UiSwitch({
        title: Strings.get('key_page_on_long_press'),
        value: this.keyPageOnLongPress(),
        onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentKeyPageOnLongPressChanged(enabled))
      })
      // 上游 page_touch_slop_title：description = page_touch_slop_summary(pageTouchSlop)，默认 0，范围 0..1000。
      UiSlider({
        title: Strings.get('page_touch_slop_title'),
        detail: `滑动多长距离才会触发滑动翻页（系统默认值 ${this.pageTouchSlop()} px）`,
        value: this.pageTouchSlop(),
        minValue: 0,
        maxValue: 1000,
        stepValue: 1,
        showDivider: false,
        onChange: (value: number) => this.onIntent(readerSettingsIntentPageTouchSlopChanged(value))
      })
    }
  }

  @Builder
  private appReadOtherSettings() {
    // 上游 ReadConfigScreen.kt:290-430 的 other 组，17 项。
    UiSection({ title: Strings.get('other') }) {
      UiSwitch({
        title: Strings.get('enable_slider_vibrator'),
        value: this.sliderVibrator(),
        onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentSliderVibratorChanged(enabled))
      })
      UiSwitch({
        title: Strings.get('use_new_toc_sheet'),
        detail: '开启时目录与书籍信息以底部弹层呈现，关闭时打开全屏目录页',
        value: this.useNewTocSheet(),
        onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentUseNewTocSheetChanged(enabled))
      })
      // 上游 no_toc_split_length_title：description = no_toc_split_length_summary(maxLengthWithNoToc)，
      // 默认 3000，范围 3000..100000。
      UiSlider({
        title: Strings.get('no_toc_split_length_title'),
        detail: `未匹配到目录规则时每个章节的分割字数（当前 ${this.maxLengthWithNoToc()} 字）`,
        value: this.maxLengthWithNoToc(),
        minValue: 3000,
        maxValue: 100000,
        stepValue: 100,
        onChange: (value: number) => this.onIntent(readerSettingsIntentMaxLengthWithNoTocChanged(value))
      })
      UiSwitch({
        title: Strings.get('enable_select_vibrator'),
        value: this.selectVibrator(),
        onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentSelectVibratorChanged(enabled))
      })
      UiSwitch({
        title: Strings.get('auto_change_source'),
        value: this.autoChangeSource(),
        onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentAutoChangeSourceChanged(enabled))
      })
      UiSwitch({
        title: Strings.get('auto_switch_theme_reminder_title'),
        detail: Strings.get('auto_switch_theme_reminder_desc'),
        value: this.autoSuggestDayNight(),
        onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentAutoSuggestDayNightChanged(enabled))
      })
      UiSwitch({
        title: Strings.get('reading_anchor'),
        detail: Strings.get('reading_anchor_summary'),
        value: this.readingAnchorEnabled(),
        onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentReadingAnchorEnabledChanged(enabled))
      })
      UiSwitch({
        title: Strings.get('read_aloud_detach_reminder'),
        detail: '开启时朗读位置离开当前页会显示「回到朗读位置」悬浮按钮；关闭时手动翻页后朗读跟随新页面',
        value: this.readAloudDetachReminderEnabled(),
        onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentReadAloudDetachReminderEnabledChanged(enabled))
      })
      UiSwitch({
        title: Strings.get('selectText'),
        value: this.selectText(),
        onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentSelectTextChanged(enabled))
      })
      UiSwitch({
        title: Strings.get('no_anim_scroll_page'),
        value: this.noAnimScrollPage(),
        onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentNoAnimScrollPageChanged(enabled))
      })
      UiDropdown({
        title: Strings.get('click_image_way'),
        option: this.clickImageBehavior(),
        options: ['0', '1', '2', '3', '4'],
        labelOf: (value: string) => this.appReadChoiceLabel(
          this.getDetailChoices(Strings.get('click_image_way')), ['0', '1', '2', '3', '4'], value),
        onSelect: (value: string) => this.onIntent(readerSettingsIntentClickImageBehaviorChanged(value))
      })
      // 上游 enable_optimize_render（ReadConfigScreen.kt:390）：写 PreferKey.kt:211 的 optimizeRender，
      // 默认 false；消费点只有 LegacyReaderPaginationStyleFactory.kt:49 的 linearText，本地 SDK 无
      // isLinearText（G-60 已挂号），故只落库、不改渲染。
      UiSwitch({
        title: Strings.get('enable_optimize_render'),
        value: this.optimizeRender(),
        onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentOptimizeRenderChanged(enabled))
      })
      UiAction({
        title: Strings.get('click_regional_config'),
        onSelect: () => this.openDetailSheet(Strings.get('click_regional_config'), '配置九宫格点按动作，并应用到阅读界面。')
      })
      UiSwitch({
        title: Strings.get('disable_return_key'),
        value: this.disableReturnKey(),
        onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentDisableReturnKeyChanged(enabled))
      })
      UiAction({
        title: Strings.get('custom_page_key'),
        option: this.getPageKeysLabel(),
        onSelect: () => this.openDetailSheet(Strings.get('custom_page_key'), '录制物理按键作为上一页/下一页')
      })
      UiSwitch({
        title: Strings.get('show_read_title_addition'),
        value: this.showReadTitleAddition(),
        onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentShowReadTitleAdditionChanged(enabled))
      })
      UiSwitch({
        title: Strings.get('show_menu_icon'),
        detail: '在「更多」面板中显示每项图标',
        value: this.showMenuIcon(),
        showDivider: false,
        onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentShowMenuIconChanged(enabled))
      })
    }
  }

  @Builder
  private appReadConfigContent() {
    // 上游 ReadConfigScreen.kt 的外壳：GlassMediumFlexibleTopAppBar + 单列 LazyColumn（无页签）。
    Column() {
      CollapsingSettingsHeader({
        title: Strings.get('read_config'),
        collapsed: this.appReadHeaderCollapsed,
        onBack: () => this.onBack()
      })
      Scroll(this.appReadScroller) {
        Column() {
          this.appReadScreenSettings()
          this.appReadPageControl()
          this.appReadOtherSettings()
        }.width('100%').padding({ top: 4, bottom: 120 })
      }
      .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .onScroll(() => this.updateAppReadHeader())
    }
    .width('100%')
    .height('100%')
    // 上游 AppScaffold 的容器底色是 colorScheme.background；本地对应 themeColorSurfaceSecondary
    // （本组件没有 themeColorSurfacePrimary 这个 @StorageProp）。
    .backgroundColor(this.themeColorSurfaceSecondary)
  }

  @Builder
  private moreSettingsContent() {
    Column() {
      Scroll() {
        Column() {
          MenuSettingSection({ title: '屏幕设置' })
          // 上游 ReadConfigScreen.kt:68 是 DropdownListSettingItem(screen_direction)：标题 + 当前值 + 下拉勾选，
          // 不是点开一个独立详情面板。下面这些下拉项都按同一口径渲染（ListSettingItem.kt:19）。
          MenuSettingOption({
            title: Strings.get('screen_direction'),
            detail: '跟随系统 / 竖屏 / 横屏',
            choices: this.getDetailChoices(Strings.get('screen_direction')),
            selectedIndex: Math.max(0, ['0', '1', '2', '3', '4', '5'].indexOf(this.screenOrientation())),
            onSelectChoice: (index: number) => this.onIntent(readerSettingsIntentScreenOrientationChanged(index.toString()))
          })
          MenuSettingOption({
            title: Strings.get('keep_light'),
            detail: '阅读期间的屏幕超时',
            choices: this.getDetailChoices(Strings.get('keep_light')),
            selectedIndex: Math.max(0, ['0', '60', '300', '600', '-1'].indexOf(this.keepLight())),
            onSelectChoice: (index: number) => this.onIntent(readerSettingsIntentKeepLightChanged(['0', '60', '300', '600', '-1'][index] ?? '0'))
          })
          MenuSettingSwitch({ title: Strings.get('pt_hide_status_bar'), detail: '沉浸式阅读', checked: this.hideStatusBar(),
            onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentHideStatusBarChanged(enabled)) })
          MenuSettingSwitch({ title: Strings.get('pt_hide_navigation_bar'), detail: '沉浸式阅读', checked: this.hideNavigationBar(),
            onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentHideNavigationBarChanged(enabled)) })
          MenuSettingSwitch({ title: Strings.get('padding_display_cutouts'), detail: '把显示缺口算进正文可用区', checked: this.paddingDisplayCutouts(),
            onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentPaddingDisplayCutoutsChanged(enabled)) })
          MenuSettingSwitch({ title: Strings.get('read_body_to_lh'), checked: this.readBodyToLh(),
            onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentReadBodyToLhChanged(enabled)) })
          MenuSettingSwitch({ title: Strings.get('adapt_special_style'), detail: '按标记解释正文里的分段与富文本', checked: this.adaptSpecialStyle(),
            onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentAdaptSpecialStyleChanged(enabled)) })
          MenuSettingSwitch({ title: Strings.get('use_zh_layout'), detail: '改后重新计算分页', checked: this.useZhLayout(),
            onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentUseZhLayoutChanged(enabled)) })
          MenuSettingOption({ title: Strings.get('eye_protection'), detail: this.eyeProtectionSummary(), onRowClick: () => this.openDetailSheet(Strings.get('eye_protection'), '配置护眼模式、色温与日夜参数') })
          MenuSettingSection({ title: Strings.get('page_control') })
          // 上游 ReadConfigScreen.kt:253 把 page_touch_slop 的描述写成带占位符的动态串
          // `page_touch_slop_summary`（当前值嵌在描述里），不是滑杆下另起一行说明。
          MenuSettingSlider({
            title: Strings.get('page_touch_slop_title'),
            value: this.pageTouchSlop(),
            minValue: 0,
            maxValue: 1000,
            stepValue: 10,
            description: `当前阈值 ${this.pageTouchSlop()}（0 = 系统默认值）`,
            onChange: (value: number) => this.onIntent(readerSettingsIntentPageTouchSlopChanged(value))
          })
          MenuSettingOption({
            title: Strings.get('double_page_horizontal'),
            detail: '选择单页、双页以及双页生效的屏幕形态',
            choices: this.getDetailChoices(Strings.get('double_page_horizontal')),
            selectedIndex: Math.max(0, ['0', '1', '2', '3'].indexOf(this.doubleHorizontalPage())),
            onSelectChoice: (index: number) => this.onIntent(readerSettingsIntentDoubleHorizontalPageChanged(['0', '1', '2', '3'][index] ?? '0'))
          })
          MenuSettingOption({
            title: Strings.get('progress_bar_behavior'),
            detail: '设置拖动进度条的定位方式',
            choices: this.getDetailChoices(Strings.get('progress_bar_behavior')),
            selectedIndex: this.progressBehavior() === 'chapter' ? 1 : 0,
            onSelectChoice: (index: number) => this.onIntent(readerSettingsIntentProgressBehaviorChanged(index === 1 ? 'chapter' : 'page'))
          })
          MenuSettingSwitch({ title: Strings.get('mouse_wheel_page'), detail: '分页模式下用滚轮翻页', checked: this.mouseWheelPage(),
            onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentMouseWheelPageChanged(enabled)) })
          MenuSettingSwitch({ title: '音量键翻页', detail: '按音量键切换页面', checked: this.volumeKeyPage(),
            onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentVolumeKeyPageChanged(enabled)) })
          MenuSettingSwitch({ title: Strings.get('volume_key_page_on_play'), detail: '朗读期间使用音量键翻页', checked: this.volumeKeyPageOnPlay(),
            onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentVolumeKeyPageOnPlayChanged(enabled)) })
          MenuSettingSwitch({ title: Strings.get('key_page_on_long_press'), detail: '长按音量键连续翻页', checked: this.keyPageOnLongPress(),
            onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentKeyPageOnLongPressChanged(enabled)) })
          MenuSettingSwitch({ title: Strings.get('swipe_to_add_bookmark'), detail: '下滑翻动当前页以添加或取消书签', checked: this.swipeToAddBookmark(),
            onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentSwipeToAddBookmarkChanged(enabled)) })
          MenuSettingOption({ title: Strings.get('bookmark_badge'), detail: this.bookmarkBadgeImage().length > 0 ? '自定义图片' : '默认', onRowClick: () => this.openDetailSheet(Strings.get('bookmark_badge'), '选择书签角标图片或恢复默认') })
          MenuSettingSlider({
            title: Strings.get('bookmark_badge_size'), value: this.bookmarkBadgeSize(), minValue: 0, maxValue: 50,
            onChange: (value: number) => this.onIntent(readerSettingsIntentBookmarkBadgeSizeChanged(value))
          })
          MenuSettingSection({ title: '其他' })
          MenuSettingSwitch({ title: Strings.get('enable_slider_vibrator'), detail: '拖动时提供触觉反馈', checked: this.sliderVibrator(),
            onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentSliderVibratorChanged(enabled)) })
          // 上游 useNewTocSheet（ReadSettings.kt:37，默认 true）：开时目录/书籍信息在阅读页内开
          // Sheet，关时走全屏目录页（ReadBookViewModel.kt:190-207 的 openBookNavigation 二分支）。
          MenuSettingSwitch({
            title: Strings.get('use_new_toc_sheet'),
            detail: '开启时目录与书籍信息以底部弹层呈现，关闭时打开全屏目录页',
            checked: this.useNewTocSheet(),
            onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentUseNewTocSheetChanged(enabled))
          })
          MenuSettingSlider({ title: Strings.get('no_toc_split_length_title'), value: this.maxLengthWithNoToc(), minValue: 3000, maxValue: 100000, stepValue: 100,
            onChange: (value: number) => this.onIntent(readerSettingsIntentMaxLengthWithNoTocChanged(value)) })
          MenuSettingSwitch({ title: Strings.get('enable_select_vibrator'), detail: '选择正文时提供触觉反馈', checked: this.selectVibrator(),
            onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentSelectVibratorChanged(enabled)) })
          MenuSettingSwitch({ title: Strings.get('auto_change_source'), detail: '当前书源失效时尝试其它书源', checked: this.autoChangeSource(),
            onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentAutoChangeSourceChanged(enabled)) })
          MenuSettingSwitch({ title: Strings.get('read_change_all'), detail: Strings.get('read_change_all_s'), checked: this.defaultSourceChangeAll(),
            onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentDefaultSourceChangeAllChanged(enabled)) })
          MenuSettingSwitch({ title: Strings.get('auto_switch_theme_reminder_title'), detail: Strings.get('auto_switch_theme_reminder_desc'), checked: this.autoSuggestDayNight(), onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentAutoSuggestDayNightChanged(enabled)) })
          MenuSettingSwitch({ title: Strings.get('reading_anchor'), detail: '跳转章节两次及以上后可返回原阅读位置', checked: this.readingAnchorEnabled(),
            onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentReadingAnchorEnabledChanged(enabled)) })
          // 上游 readAloudDetachReminderEnabled（PreferKey.kt:122，默认 false）：
          // 开启时朗读位置离开当前页会显示「回到朗读位置」悬浮条；关闭时手动翻页后朗读跟随新页面
          // （ReadBook.kt:1031-1069 的 prepareManualNavigation / followReadAloudAfterManualNavigation）。
          MenuSettingSwitch({
            title: Strings.get('read_aloud_detach_reminder'),
            detail: '开启时朗读位置离开当前页会显示「回到朗读位置」悬浮条；关闭时手动翻页后朗读跟随新页面',
            checked: this.readAloudDetachReminderEnabled(),
            onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentReadAloudDetachReminderEnabledChanged(enabled))
          })
          MenuSettingSwitch({ title: Strings.get('selectText'), detail: '长按正文显示选择菜单', checked: this.selectText(),
            onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentSelectTextChanged(enabled)) })
          MenuSettingSwitch({ title: Strings.get('no_anim_scroll_page'), detail: '关闭滚动翻页过渡动画',
            checked: this.noAnimScrollPage(),
            onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentNoAnimScrollPageChanged(enabled)) })
          // 上游 enable_optimize_render（MoreConfigSheet.kt:429 checked = preferences.optimizeRender，
          // ReadConfigScreen.kt:390 应用级页也有同一项）：写 PreferKey.kt:211 的 optimizeRender，默认 false。
          // 上游消费点只有 LegacyReaderPaginationStyleFactory.kt:49 的 linearText；本地 SDK 的
          // text.TextStyle 无 isLinearText（G-60 已挂号），故本项只落库、不改渲染。
          MenuSettingSwitch({
            title: Strings.get('enable_optimize_render'),
            checked: this.optimizeRender(),
            onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentOptimizeRenderChanged(enabled))
          })
          MenuSettingOption({
            title: Strings.get('click_image_way'),
            detail: '选择正文图片的点击行为',
            choices: this.getDetailChoices(Strings.get('click_image_way')),
            selectedIndex: Math.max(0, ['0', '1', '2', '3', '4'].indexOf(this.clickImageBehavior())),
            onSelectChoice: (index: number) => this.onIntent(readerSettingsIntentClickImageBehaviorChanged(index.toString()))
          })
          MenuSettingOption({ title: Strings.get('click_regional_config'), detail: '设置屏幕各区域的触摸动作', onRowClick: () => this.openDetailSheet(Strings.get('click_regional_config'), '配置九宫格点按动作，并应用到阅读界面。') })
          MenuSettingSwitch({ title: Strings.get('disable_return_key'), detail: '阻止阅读时返回键退出', checked: this.disableReturnKey(), onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentDisableReturnKeyChanged(enabled)) })
          MenuSettingOption({ title: Strings.get('custom_page_key'), detail: this.getPageKeysLabel(), onRowClick: () => this.openDetailSheet(Strings.get('custom_page_key'), '录制物理按键作为上一页/下一页') })
          MenuSettingOption({ title: Strings.get('edit_select_menu'), detail: '配置文本选择后的操作', onRowClick: () => this.openDetailSheet(Strings.get('edit_select_menu'), '排序、分组与图标开关，保存后随备份同步') })
          // 上游 readUrlInBrowser（ReadSettings.kt:64，默认 false）：打开当前章源网页时，
          // true 走系统浏览器（ReadBookViewModel.kt:2541 context.openUrl），false 走内置 WebView
          // （ReadBookEffect.OpenWebView → MainRouteWebView）。上游没有这个设置项，切换入口是
          // 章名长按（ReadBookMenuBarTitle.kt:270-288）；本地保留这一项以便在不进阅读器时也能改，
          // 章名长按同样能切（ReaderPage.toggleReadUrlInBrowser）。
          MenuSettingSwitch({
            title: '在浏览器打开',
            detail: '点击章节名时用系统浏览器打开源网页',
            checked: this.readUrlInBrowser(),
            onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentReadUrlInBrowserChanged(enabled))
          })
          // 「展示顶部工具栏附加区域」上游 showReadTitleAddition（ReadSettings.kt:55，默认 true）：
          // 上游只有字段与设置界面（MoreConfigSheet.kt:458 / ReadConfigScreen.kt:418）、没有渲染消费点，本地只落库。
          MenuSettingSwitch({
            title: Strings.get('show_read_title_addition'),
            checked: this.showReadTitleAddition(),
            onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentShowReadTitleAdditionChanged(enabled))
          })
          // 「展示菜单项图标」上游 showMenuIcon（ReadSettings.kt:119，默认 false）：
          // 消费点 ReadBookMenuBarFloating.kt:174-186 的 OverflowDropdownMenu，本地对应「更多」网格面板的图标。
          MenuSettingSwitch({
            title: Strings.get('show_menu_icon'), detail: '在「更多」面板中显示每项图标',
            checked: this.showMenuIcon(),
            onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentShowMenuIconChanged(enabled))
          })
        }.width('100%').padding({ left: 14, right: 14, bottom: 12 })
        // 批4：更多页内容高记到页签 3。
        .onAreaChange((_old: Area, now: Area) => this.recordPageHeight(3, now))
      }.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
        .layoutWeight(this.asSheet ? 0 : 1).scrollBar(BarState.Off)
    }.width('100%').layoutWeight(this.asSheet ? 0 : 1)
  }

  /**
   * 用已保存的配置串重建条目表。
   * 上游 `ReadBookController.kt:2204` 读回时也是「按配置顺序排列 + 配置里没提到的追加到末尾」，
   * 空串或坏 JSON 回落内置顺序（`parseReaderSelectionMenuConfig` 内已处理）。
   */
  private syncTextMenuEntriesFromConfig(): void {
    const parsed = parseReaderSelectionMenuConfig(this.textSelectMenuConfig(), defaultReaderSelectionMenuItems());
    this.textMenuEntries = parsed.map(
      (item: ReaderSelectionMenuItem): ReaderTextMenuEntry => ({ id: item.id, title: item.title, group: item.group })
    );
  }

  /** 把当前条目表序列化落库，对齐上游 `saveMenuConfig` → `viewModel.setTextSelectMenuConfig(GSON.toJson(...))`。 */
  private saveTextMenuConfig(): void {
    const items: ReaderSelectionMenuItem[] = this.textMenuEntries.map(
      (item: ReaderTextMenuEntry): ReaderSelectionMenuItem => ({ id: item.id, title: item.title, group: item.group })
    );
    this.onIntent(readerSettingsIntentTextSelectMenuConfigChanged(serializeReaderSelectionMenuConfig(items)));
  }

  private getTextMenuEntries(group: number): ReaderTextMenuEntry[] {
    return this.textMenuEntries.filter((item: ReaderTextMenuEntry) => item.group === group);
  }

  private moveTextMenuEntry(id: string, targetGroup: number): void {
    this.textMenuEntries = this.textMenuEntries.map((item: ReaderTextMenuEntry) =>
      item.id === id ? { id: item.id, title: item.title, group: targetGroup } : item
    );
  }

  /**
   * 批10（:1403）：组内换位——照上游 TextSelectMenuConfigSheet.kt:89-100 的
   * moveWithinGroup「移除后插入」语义，不是交换（跨多位时交换结果不同）。
   * 跨组不生效（上游 :102-125 先判 showState 相同），返回 false 让拖动回调不作弊。
   */
  private moveTextMenuWithinGroup(id: string, targetId: string): boolean {
    const fromIndex = this.textMenuEntries.findIndex((item: ReaderTextMenuEntry) => item.id === id);
    const toIndex = this.textMenuEntries.findIndex((item: ReaderTextMenuEntry) => item.id === targetId);
    if (fromIndex < 0 || toIndex < 0) { return false; }
    const fromItem = this.textMenuEntries[fromIndex];
    const toItem = this.textMenuEntries[toIndex];
    if (fromItem === undefined || toItem === undefined) { return false; }
    if (fromItem.group !== toItem.group) { return false; }
    const next = this.textMenuEntries.slice();
    const moved = next.splice(fromIndex, 1)[0];
    if (moved === undefined) { return false; }
    next.splice(toIndex, 0, moved);
    this.textMenuEntries = next;
    this.announceReorder(moved.title, toIndex + 1);
    return true;
  }

  /**
   * 批10（:1403）：把手拖动时按位移换一格。group 限定只在本组内移动，
   * delta>0 向下、<0 向上；越界或跨组时返回 false 让调用方停掉 while。
   */
  private dragTextMenuWithinGroup(group: number, index: number, delta: number): boolean {
    const groupItems = this.getTextMenuEntries(group);
    const targetIndex = index + delta;
    if (targetIndex < 0 || targetIndex >= groupItems.length) { return false; }
    const current = groupItems[index];
    const target = groupItems[targetIndex];
    if (current === undefined || target === undefined) { return false; }
    return this.moveTextMenuWithinGroup(current.id, target.id);
  }

  /**
   * :252 菜单项排序后的无障碍播报。
   * 上游用 reorderAccessibility 给排序控件挂「上移/下移」自定义动作 +「调整X顺序」描述；
   * 本地批10（:1403）起改成行尾拖拽把手排序（与上游 LongPress 拖拽一致），
   * 排序落地后用 announceForAccessibility 主动播报新位置。
   * 无无障碍服务时此 API 静默无副作用（只是一次无监听的事件），不影响正常排序。
   */
  private announceReorder(title: string, newPosition: number): void {
    try {
      const event = new accessibility.EventInfo('announceForAccessibility', 'io.legado.harmony', 'click');
      event.textAnnouncedForAccessibility = `已调整${title}顺序，移到第${newPosition}位`;
      accessibility.sendAccessibilityEvent(event).catch(() => {
        // 无读屏服务或系统拒绝时忽略，不影响排序本身。
      });
    } catch (_) {
      // 老版本 SDK 不支持时静默降级。
    }
  }

  private isTextMenuGroupExpanded(group: number): boolean {
    if (group === 0) { return this.primaryTextMenuExpanded; }
    if (group === 1) { return this.collapsedTextMenuExpanded; }
    return this.hiddenTextMenuExpanded;
  }

  private toggleTextMenuGroup(group: number): void {
    if (group === 0) { this.primaryTextMenuExpanded = !this.primaryTextMenuExpanded; }
    else if (group === 1) { this.collapsedTextMenuExpanded = !this.collapsedTextMenuExpanded; }
    else { this.hiddenTextMenuExpanded = !this.hiddenTextMenuExpanded; }
  }

  @Builder
  private readerTextMenuIcon(id: string) {
    if (id === 'menu_copy') {
      Image($r('app.media.reader_menu_copy')).width(18).height(18).fillColor(this.rsetTextSecondary)
    } else if (id === 'menu_share_str') {
      Image($r('app.media.reader_menu_share')).width(18).height(18).fillColor(this.rsetTextSecondary)
    } else if (id === 'menu_browser') {
      Image($r('app.media.reader_menu_language')).width(18).height(18).fillColor(this.rsetTextSecondary)
    } else if (id === 'menu_aloud') {
      Image($r('app.media.reader_menu_volume_up')).width(18).height(18).fillColor(this.rsetTextSecondary)
    } else if (id === 'menu_bookmark') {
      Image($r('app.media.reader_menu_bookmark')).width(18).height(18).fillColor(this.rsetTextSecondary)
    } else if (id === 'menu_mark') {
      Image($r('app.media.reader_menu_border_color')).width(18).height(18).fillColor(this.rsetTextSecondary)
    } else if (id === 'menu_dict') {
      Image($r('app.media.reader_menu_book')).width(18).height(18).fillColor(this.rsetTextSecondary)
    } else if (id === 'menu_replace') {
      Image($r('app.media.reader_menu_find_replace')).width(18).height(18).fillColor(this.rsetTextSecondary)
    } else if (id === 'menu_edit') {
      Image($r('app.media.reader_menu_edit')).width(18).height(18).fillColor(this.rsetTextSecondary)
    } else if (id === 'menu_ai_clean' || id === 'menu_ai_rewrite') {
      Image($r('app.media.reader_menu_smart_toy')).width(18).height(18).fillColor(this.rsetTextSecondary)
    } else if (id === 'menu_search_content') {
      Image($r('app.media.reader_menu_search')).width(18).height(18).fillColor(this.rsetTextSecondary)
    } else if (id === 'menu_insert_bgm_before') {
      Image($r('app.media.reader_menu_queue_music')).width(18).height(18).fillColor(this.rsetTextSecondary)
    } else if (id === 'menu_insert_bgm_after') {
      Image($r('app.media.reader_menu_playlist_add')).width(18).height(18).fillColor(this.rsetTextSecondary)
    } else {
      Blank().width(18).height(18)
    }
  }

  private async loadReaderFontEntries(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    this.fontEntries = appContainer().readerFont.listFonts(context);
  }

  /** 2..6 列的选择，对齐上游 gridColumns.coerceIn(2, 6)。 */
  private themeGridTemplate(): string {
    const columns = Math.max(2, Math.min(6, this.themeGridColumns()));
    return new Array<string>(columns).fill('1fr').join(' ');
  }

  /**
   * 主题列表「更多」菜单的项。上游 ThemeListContent.kt:337-385 的两态单菜单：
   * 常态是「新增导入 / 新建主题 / 管理主题 / 网格列数」，点「网格列数」原地翻页成 2..6。
   * 本地没有「新增导入」与流式布局，故省去这两项（其余顺序与上游一致）。
   */
  private themeMenuItems(): UiMenuItem[] {
    const items: UiMenuItem[] = [];
    if (!this.themeMenuShowsColumns) {
      items.push({ key: 'add', title: Strings.get('theme_list_add_theme') });
      items.push({ key: 'manage', title: Strings.get('theme_list_manage') });
      items.push({ key: 'columns', title: Strings.get('a11y_grid_columns') });
      return items;
    }
    const current = Math.max(2, Math.min(6, this.themeGridColumns()));
    for (let columns = 2; columns <= 6; columns++) {
      items.push({ key: `${columns}`, title: `${columns}`, selected: columns === current });
    }
    return items;
  }

  private onThemeMenuItem(key: string): void {
    this.themeMenuVisible = false;
    if (key === 'columns') {
      // 不关菜单，原地翻页到列数列表（上游 onClick = { themeMenuShowsColumns = true }）。
      this.themeMenuVisible = true;
      this.themeMenuShowsColumns = true;
      return;
    }
    this.themeMenuShowsColumns = false;
    if (key === 'add') {
      this.onAddBackgroundStyle();
      return;
    }
    if (key === 'manage') {
      this.themeManageMode = true;
      return;
    }
    const columns = Number.parseInt(key, 10);
    if (!Number.isNaN(columns)) {
      this.onIntent(readerSettingsIntentThemeGridColumnsChanged(columns));
    }
  }

  @Builder
  ThemeListMenu() {
    UiMenuPanel({
      items: this.themeMenuItems(),
      panelWidth: 200,
      onSelect: (key: string) => this.onThemeMenuItem(key)
    })
  }

  private onThemeCardTap(styleIndex: number): void {
    if (!this.themeManageMode) {
      this.onIntent(readerSettingsIntentPaperChanged(styleIndex));
      return;
    }
    // 管理态下按「上游只允许选自建」处理：预设 5 份带锁，点它不选中。
    if (styleIndex < READER_STYLE_PRESET_COUNT) { return; }
    if (this.themeSelected.indexOf(styleIndex) >= 0) {
      this.themeSelected = this.themeSelected.filter((value: number) => value !== styleIndex);
    } else {
      this.themeSelected = this.themeSelected.concat([styleIndex]);
    }
  }

  private themeSelectAll(): void {
    const next: number[] = [];
    for (let index = READER_STYLE_PRESET_COUNT; index < this.backgroundStyles().length; index++) {
      next.push(index);
    }
    this.themeSelected = next;
  }

  private themeInvertSelection(): void {
    const next: number[] = [];
    for (let index = READER_STYLE_PRESET_COUNT; index < this.backgroundStyles().length; index++) {
      if (this.themeSelected.indexOf(index) < 0) { next.push(index); }
    }
    this.themeSelected = next;
  }

  /** 批量删除：从后往前删，避免下标错位。 */
  private themeDeleteSelected(): void {
    const targets = this.themeSelected.slice().sort((left: number, right: number) => right - left);
    for (const index of targets) {
      this.onIntent(readerSettingsIntentRemoveBackgroundStyle(index));
    }
    this.themeSelected = [];
    this.themeManageMode = false;
  }

  /** 置顶 = 移到自建区最前（下标 READER_STYLE_PRESET_COUNT）；置底 = 移到末尾。 */
  private themeMoveSelectedToEdge(toTop: boolean): void {
    const targets = this.themeSelected.slice().sort((left: number, right: number) => right - left);
    if (targets.length === 0) { return; }
    if (toTop) {
      // 从大到小依次前移，最后一次落在自建区首位。
      for (const index of targets) {
        this.onIntent(readerSettingsIntentMoveBackgroundStyle(index, READER_STYLE_PRESET_COUNT));
      }
    } else {
      for (const index of targets) {
        this.onIntent(readerSettingsIntentMoveBackgroundStyle(index, this.backgroundStyles().length - 1));
      }
    }
    this.themeSelected = [];
    this.themeManageMode = false;
  }

  /** 导出选中的样式为一段可复制的文本；不剪贴板也能看到内容。 */
  private themeExportSelected(): void {
    const picked = this.themeSelected
      .slice().sort((left: number, right: number) => left - right)
      .map((index: number) => this.backgroundStyles()[index])
      .filter((style: ReaderBackgroundStyle | undefined) => style !== undefined);
    if (picked.length === 0) {
      this.onIntent(readerSettingsIntentUnavailableAction('先选中要导出的样式'));
      return;
    }
    const rows: string[] = picked.map((style: ReaderBackgroundStyle) =>
      `${style.name} | ${style.dayColor} | ${style.nightColor}`);
    const header: string = `已导出 ${picked.length} 份样式：`;
    this.onIntent(readerSettingsIntentUnavailableAction(header + '\n' + rows.join('\n')));
  }

  private exitThemeManage(): void {
    this.themeManageMode = false;
    this.themeSelected = [];
  }

  /** 主题网格卡片：44:56 比例，底部 12dp 选中条，管理态右上角勾选徽章。 */
  @Builder
  private ThemeGridCard(style: ReaderBackgroundStyle, styleIndex: number) {
    Stack({ alignContent: Alignment.TopEnd }) {
      Column() {
        Column() {
          Text(this.getBackgroundStyleLabel(style)).fontSize(LABEL_SMALL).maxLines(2).textAlign(TextAlign.Center)
            .fontColor(this.readerNightMode() ? style.textColorNight : style.textColor)
        }
        .layoutWeight(1).width('100%').justifyContent(FlexAlign.Center)
        .backgroundColor(this.readerNightMode() ? style.nightColor : style.dayColor)
        .clip(true)
        // 上游网格卡片永不画线框，选中用底部 12dp 横条表示。
        Row().width('100%').height(12).visibility(
          !this.themeManageMode && this.paperIndex() === styleIndex ? Visibility.Visible : Visibility.Hidden)
          .backgroundColor(this.themeColorAccent)
      }
      .width('100%').aspectRatio(44 / 56).backgroundColor(this.rsetCardBg)
      // 上游 sheet/ThemeListContent.kt:611 主题网格卡 cornerRadius=8dp
      .borderRadius(this.cardRadius(8)).clip(true)
      .opacity(styleIndex < READER_STYLE_PRESET_COUNT ? 1 : 1)

      if (styleIndex < READER_STYLE_PRESET_COUNT) {
        // 预设 5 份不可删：管理态右下角显示锁并整体半透明（上游 alpha 0.5 + Lock 12dp）。
        Text('🔒').fontSize(LABEL_SMALL).margin({ right: 3, bottom: 3 })
          .align(Alignment.BottomEnd).opacity(this.themeManageMode ? 0.5 : 0)
      } else if (this.themeManageMode) {
        Stack({ alignContent: Alignment.Center }) {
          Text(this.themeSelected.indexOf(styleIndex) >= 0 ? '✓' : '')
            .fontSize(LABEL_SMALL).fontColor(this.rsetSelectedText)
        }
        .width(14).height(14).borderRadius(7).margin({ top: 4, right: 4 })
        .backgroundColor(this.themeSelected.indexOf(styleIndex) >= 0 ? this.themeColorAccent : '#66000000')
      }
    }
    .width('100%')
  }

  @Builder
  private ThemeManageAction(label: string, action: () => void) {
    Text(label).fontSize(BODY_SMALL).fontColor(this.rsetTextPrimary).layoutWeight(1).textAlign(TextAlign.Center)
      // 上游 sheet/ThemeListContent.kt:798 主题网格 NormalCard cornerRadius=8dp
      .padding({ top: 9, bottom: 9 }).backgroundColor(this.rsetCardBg)
      .borderRadius(this.cardRadius(8))
      .margin({ left: 3, right: 3 }).onClick(action)
  }

  /** 页眉/页脚字体入口：按当前信息子页直接定目标，不依赖排版页的 detailSelectedOption。 */
  private openInfoFontSelection(): void {
    this.fontPickerReturn = 'info';
    this.fontTarget = this.infoSubTab === 0 ? 'header' : 'footer';
    this.openDetailSheet(Strings.get('select_font'), `为${this.getFontTargetLabel()}选择字体`);
  }

  /** 页眉/页脚当前字体名，空串表示沿用默认字体（页脚可能继承页眉样式）。 */
  private getInfoFontDisplayName(): string {
    const path = this.infoSubTab === 0 ? this.infoSettings().headerFont : this.infoSettings().footerFont;
    if (path.length === 0) { return '默认字体'; }
    const selected = this.fontEntries.find((entry: ReaderFontEntry) => entry.path === path);
    return selected?.displayName ?? '字体文件不可用（点按“默认字体”清除）';
  }

  private openFontSelection(): void {
    this.fontPickerReturn = 'typography';
    const target = this.detailSelectedOption;
    if (target === '标题') { this.fontTarget = 'title'; }
    else if (target === '页眉') { this.fontTarget = 'header'; }
    else if (target === '页脚') { this.fontTarget = 'footer'; }
    else { this.fontTarget = 'body'; }
    const targetLabel = this.getFontTargetLabel();
    this.openDetailSheet(Strings.get('select_font'), `为${targetLabel}选择字体`);
  }

  private getFontTargetLabel(): string {
    if (this.fontTarget === 'title') { return '标题'; }
    if (this.fontTarget === 'header') { return '页眉'; }
    if (this.fontTarget === 'footer') { return '页脚'; }
    return '正文';
  }

  private getFontTargetPath(): string {
    if (this.fontTarget === 'title') { return this.titleFont(); }
    if (this.fontTarget === 'header') { return this.infoSettings().headerFont; }
    if (this.fontTarget === 'footer') { return this.infoSettings().footerFont; }
    return this.textFont();
  }

  /** 中文简繁体转换档位的显示文案，与详情面板的三个选项一一对应。 */
  /** 标题字号标签：相对模式显示成「正文 + n」，绝对模式直接显示 sp。 */
  private getTitleSizeLabel(): string {
    return this.titleSizeRelative() ? `正文 + ${this.titleSize()}` : `${this.titleSize()} 号`;
  }

  /** 标题颜色标签；空串表示未设置、跟随正文色（对齐上游 titleColor 取 0 时回落正文色）。 */
  private getTitleColorLabel(night: boolean): string {
    const configured = night ? this.titleColorNight() : this.titleColor();
    return configured.length > 0 ? configured : '跟随正文';
  }

  /** 标题分段模式标签，对齐上游 titleSegType（ReadBookConfig.kt:280）。 */
  private getTitleSegTypeLabel(): string {
    return ['不分段', '按字数分段', '按分隔符分段', '按正则分段'][Math.max(0, Math.min(3, this.titleSegType()))] ?? '不分段';
  }

  /** 标题字重档位：对齐上游 FontWeightSetting 的 entryValues 2/0/1/-1→索引 0/1/2/3。 */
  private getTitleWeightIndex(): number {
    if (this.titleBold() === 300) { return 0; }
    if (this.titleBold() === 400) { return 1; }
    if (this.titleBold() === 900) { return 2; }
    return 3;
  }

  /** 标题字重选档：细体 300 / 常规 400 / 粗体 900；自定义档沿用当前值或退到 900。 */
  private onTitleWeightChoice(index: number): void {
    if (index === 0) { this.onIntent(readerSettingsIntentTitleBoldChanged(300)); }
    else if (index === 1) { this.onIntent(readerSettingsIntentTitleBoldChanged(400)); }
    else if (index === 2) { this.onIntent(readerSettingsIntentTitleBoldChanged(900)); }
    else if (this.getTitleWeightIndex() !== 3) { this.onIntent(readerSettingsIntentTitleBoldChanged(900)); }
  }

  /** 标题页「选择字体」入口：直接锁定 fontTarget 为 title，不走详情面板的 option 判定。 */
  private openTitleFontSelection(): void {
    this.fontTarget = 'title';
    this.fontPickerReturn = 'typography';
    this.detailSelectedOption = '标题';
    this.openDetailSheet(Strings.get('select_font'), `为${this.getFontTargetLabel()}选择字体`);
  }

  /** 标题当前字体名，空串表示沿用默认字体。 */
  private getTitleFontDisplayName(): string {
    if (this.titleFont().length === 0) { return '默认字体'; }
    const selected = this.fontEntries.find((entry: ReaderFontEntry) => entry.path === this.titleFont());
    return selected?.displayName ?? '字体文件不可用（点按“默认字体”清除）';
  }

  private getChineseConverterLabel(): string {
    return ['关闭简繁转换', '繁体转简体', '简体转繁体'][Math.max(0, Math.min(2, this.chineseConverterType()))]
      ?? '关闭简繁转换';
  }

  /** 自定义翻页按键的副标题：未配置时显示「未配置」，否则显示两串原文。 */
  private getPageKeysLabel(): string {
    const prev = this.prevKeys().trim();
    const next = this.nextKeys().trim();
    if (prev.length === 0 && next.length === 0) { return '未配置'; }
    return `上 ${prev.length === 0 ? '—' : prev} / 下 ${next.length === 0 ? '—' : next}`;
  }

  private getCurrentFontDisplayName(): string {
    const selectedPath = this.getFontTargetPath();
    if (selectedPath.length === 0) {
      return ['默认字体', '衬线字体', '等宽字体'][Math.max(0, Math.min(2, this.systemTypefaces()))] ?? '默认字体';
    }
    const selected = this.fontEntries.find((entry: ReaderFontEntry) => entry.path === selectedPath);
    return selected?.displayName ?? '字体文件不可用（点按“默认字体”清除）';
  }

  private setFontPathForCurrentTarget(path: string): void {
    if (this.fontTarget === 'title') {
      this.onIntent(readerSettingsIntentTitleFontChanged(path));
    } else if (this.fontTarget === 'header') {
      this.onIntent(readerSettingsIntentInfoSettingsChanged(updateReaderInfoSettings(this.infoSettings(), { headerFont: path })));
    } else if (this.fontTarget === 'footer') {
      this.onIntent(readerSettingsIntentInfoSettingsChanged(updateReaderInfoSettings(this.infoSettings(), { footerFont: path })));
    } else {
      this.onIntent(readerSettingsIntentTextFontChanged(path));
    }
  }

  private returnToTypographyFromFontPicker(): void {
    if (this.fontPickerReturn === 'info') {
      // 从页眉/页脚字体入口进来的：选完直接收起面板回到信息页，不跳排版页。
      this.detailSheetVisible = false;
      return;
    }
    this.detailSheetTitle = '排版设置';
    this.detailSheetDescription = '';
    this.detailSelectedOption = this.getFontTargetLabel();
  }

  private async importReaderFontFile(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { this.onIntent(readerSettingsIntentUnavailableAction('无法访问本地字体文件')); return; }
    try {
      const imported = await appContainer().readerFont.importFont(context);
      if (imported === undefined) { return; }
      this.fontEntries = appContainer().readerFont.listFonts(context);
      appContainer().readerFont.resolveFamily(context, imported.path, this.systemTypefaces());
      this.onIntent(readerSettingsIntentUnavailableAction(`已导入字体：${imported.displayName}`));
    } catch (error) {
      this.onIntent(readerSettingsIntentUnavailableAction(error instanceof Error ? error.message : '导入字体失败'));
    }
  }

  private async importReaderFontFolder(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { this.onIntent(readerSettingsIntentUnavailableAction('无法访问本地字体文件')); return; }
    try {
      const importedCount = await appContainer().readerFont.importFontFolder(context);
      this.fontEntries = appContainer().readerFont.listFonts(context);
      this.onIntent(readerSettingsIntentUnavailableAction(importedCount > 0
        ? `已导入 ${importedCount} 个字体文件`
        : '所选目录没有 TTF 或 OTF 字体文件'));
    } catch (_) {
      this.onIntent(readerSettingsIntentUnavailableAction('此设备不能选择字体目录，请改用“导入字体文件”'));
    }
  }

  private chooseSystemTypeface(index: number): void {
    this.onIntent(readerSettingsIntentSystemTypefacesChanged(index));
    this.setFontPathForCurrentTarget('');
    this.returnToTypographyFromFontPicker();
  }

  private chooseReaderFont(font: ReaderFontEntry): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined || appContainer().readerFont.resolveFamily(context, font.path, this.systemTypefaces()) ===
      appContainer().readerFont.systemTypefaceFamily(this.systemTypefaces())) {
      this.onIntent(readerSettingsIntentUnavailableAction('字体文件无法加载，请重新导入'));
      return;
    }
    this.setFontPathForCurrentTarget(font.path);
    this.returnToTypographyFromFontPicker();
  }

  /**
   * detailSheet 里走专用面板（不靠通用 choices 列表）的 title。
   * 批 4.7：这些 title 的 getDetailChoices 返回空但是有真实内容，开浮层时应放行。
   */
  private hasDedicatedDetailPanel(title: string): boolean {
    return title === '种子色' || title === '菜单背景颜色' || title === '菜单容器颜色' ||
      title === '菜单强调颜色' || title === '菜单栏边框颜色' || title === '菜单文字颜色' ||
      title === '菜单模糊颜色' || title === '自定义阅读背景' || title === '编辑背景样式' ||
      title === '主题列表' || title === '选择字体' || title === '排版设置' ||
      title === '文字效果' || title === '文字下划线' || title === '文字对齐' ||
      title === '编辑选择菜单' || title === '点击区域设置' || title === '自定义翻页按键' ||
      title === '护眼模式' || title === '书签角标' || title === '页边距' || title === '正文排版' ||
      title === '信息颜色';
  }

  private openDetailSheet(title: string, description: string): void {
    this.detailSheetTitle = title;
    this.detailSheetDescription = description;
    this.detailInfoSlot = undefined;
    const choices = this.getDetailChoices(title);
    // 批 4.7：无选项又无专用面板的 title 不渲染空浮层（原「尚未迁移」兜底句的落点）。
    if (choices.length === 0 && !this.hasDedicatedDetailPanel(title)) { return; }
    // 自定义翻页按键面板是即时编辑式，打开时把已保存的键值串灌进输入框作为草稿。
    if (title === '自定义翻页按键') {
      this.previousPageKeys = this.prevKeys();
      this.nextPageKeys = this.nextKeys();
    }
    // 编辑选择菜单是草稿式编辑：每次打开都用已落库的配置重建条目表。
    if (title === '编辑选择菜单') {
      this.syncTextMenuEntriesFromConfig();
    }
    // 「编辑背景样式」用长按那一份当草稿，关闭不保存就丢弃。
    if (title === '编辑背景样式') {
      const index = Math.max(0, Math.min(this.backgroundStyles().length - 1, this.editingStyleIndex));
      const current = this.backgroundStyles()[index];
      this.editingStyleIndex = index;
      this.editingStyleName = current === undefined ? '' : current.name;
      this.editingStyleDayColor = current === undefined ? '' : current.dayColor;
      this.editingStyleNightColor = current === undefined ? '' : current.nightColor;
    }
    if (title === '排版设置') {
      this.detailSelectedOption = '正文';
    } else if (title === '页边距') {
      this.detailSelectedOption = '正文';
    } else if (title === '显示模式') {
      this.detailSelectedOption = this.infoSubTab === 0
        ? (choices[this.infoSettings().headerMode] ?? choices[0] ?? '')
        : (this.infoSettings().footerMode === 1 ? choices[1] ?? '' : choices[0] ?? '');
    } else if (title === '翻页动画') {
      this.detailSelectedOption = choices[this.pageAnimationIndex()] ?? choices[0] ?? '';
    } else if (title === '电子书翻页动画') {
      this.detailSelectedOption = choices[this.pageAnimationEInkIndex()] ?? choices[4] ?? '';
    } else if (title === '翻页动画速度') {
      this.detailSelectedOption = choices[this.animationSpeedIndex()] ?? choices[2] ?? '';
    } else if (title === '中文简繁体转换') {
      this.detailSelectedOption = choices[this.chineseConverterType()] ?? choices[0] ?? '';
    } else if (title === '平板/横屏双页') {
      const modeIndex = ['0', '1', '2', '3'].indexOf(this.doubleHorizontalPage());
      this.detailSelectedOption = choices[Math.max(0, modeIndex)] ?? choices[0] ?? '';
    } else if (title === '进度条行为') {
      this.detailSelectedOption = this.progressBehavior() === 'chapter'
        ? (choices[1] ?? choices[0] ?? '') : (choices[0] ?? '');
    } else if (title === '滑动条显示样式') {
      this.detailSelectedOption = this.readSliderMode() === '1'
        ? (choices[1] ?? choices[0] ?? '') : (choices[0] ?? '');
    } else if (title === '屏幕方向') {
      const orientationIndex = Math.max(0, Math.min(5, Number.parseInt(this.screenOrientation(), 10)));
      this.detailSelectedOption = choices[orientationIndex] ?? choices[0] ?? '';
    } else if (title === '屏幕超时') {
      this.detailSelectedOption = choices[Math.max(0, ['0', '60', '300', '600', '-1'].indexOf(this.keepLight()))] ?? choices[0] ?? '';
    } else if (title === '点击图片行为') {
      const behaviorIndex = Math.max(0, ['0', '1', '2', '3', '4'].indexOf(this.clickImageBehavior()));
      this.detailSelectedOption = choices[behaviorIndex] ?? choices[0] ?? '';
    } else if (title === '分割线颜色' || title.endsWith('文字颜色')) {
      const values: number[] = title === '分割线颜色'
        ? [-1, 0, -16777216, -8355712, -1, -65536, -16711936, -16776961]
        : READER_INFO_COLOR_VALUES;
      const configuredValue = this.getReaderInfoColorValue(title);
      const selectedIndex = values.indexOf(configuredValue);
      this.detailSelectedOption = choices[selectedIndex >= 0 ? selectedIndex : 0] ?? choices[0] ?? '';
    } else {
      this.detailSelectedOption = choices[0] ?? '';
    }
    this.detailSheetVisible = true;
  }

  /**
   * 打开取色面板。上游 `TinyColorSettingItem`（TinySettingItems.kt:439）点尾部色块直接弹
   * `ColorPickerSheet.kt:51`，确认后写回该字段；本地照此实现，取色器本体复用 UiColorSheet。
   */
  private openColorPicker(title: string, initialColor: string, apply: (color: string) => void): void {
    this.colorSheetTitle = title;
    this.colorSheetInitial = initialColor;
    this.colorSheetApply = apply;
    this.colorSheetVisible = true;
  }

  /** 取色面板本体：叠在设置面板之上，遮罩与外壳沿用 M3 底部弹层口径。 */
  @Builder
  private colorPickerSheet() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column().width('100%').height('100%').backgroundColor('#52000000')
        .onClick(() => this.colorSheetVisible = false)
        .accessibilityLevel('no')
      Column() {
        // 抓手：上游 AppModalBottomSheet.kt:150 恒画，几何取 SheetDefaults.kt:570-590 + 788-789。
        Row().width(32).height(4).backgroundColor(this.rsetHandle).borderRadius(28)
          .alignSelf(ItemAlign.Center).margin({ top: 22, bottom: 22 })
        UiColorSheet({
          title: this.colorSheetTitle,
          initialColor: this.colorSheetInitial,
          // 上游 ColorPickerSheet.kt:66 的「重置」固定写 Color.Transparent，即 #00000000。
          resetColor: '#00000000',
          textPrimary: this.rsetTextPrimary,
          textSecondary: this.rsetTextSecondary,
          textTertiary: this.rsetTextTertiary,
          accentColor: this.rsetAccent,
          surfacePrimary: this.rsetInnerBg,
          surfaceTertiary: this.rsetCardBg,
          onCancel: () => this.colorSheetVisible = false,
          onConfirm: (color: string) => {
            this.colorSheetApply(color);
            this.colorSheetVisible = false;
          }
        })
      }.width(this.settingsSheetWidth()).constraintSize({ maxHeight: '80%' })
        .backgroundColor(this.themeColorSurfaceTertiary).borderRadius(28)
        .margin({ left: 8, right: 8, bottom: 16 })
    }.width('100%').height('100%')
  }

  private showEyeProtectionTimePicker(isStart: boolean): void {
    const current = isStart ? this.eyeProtectionStartTime() : this.eyeProtectionEndTime();
    const parts: string[] = current.split(':');
    const hour: number = Number(parts[0]);
    const minute: number = Number(parts[1]);
    const selected: Date = new Date();
    selected.setHours(hour, minute, 0, 0);
    this.getUIContext().showTimePickerDialog({
      selected: selected,
      useMilitaryTime: true,
      onAccept: (value: TimePickerResult): void => {
        const hourText = value.hour < 10 ? `0${value.hour}` : `${value.hour}`;
        const minuteText = value.minute < 10 ? `0${value.minute}` : `${value.minute}`;
        const time = `${hourText}:${minuteText}`;
        if (isStart) {
          this.onIntent(readerSettingsIntentEyeProtectionStartTimeChanged(time));
        } else {
          this.onIntent(readerSettingsIntentEyeProtectionEndTimeChanged(time));
        }
      }
    });
  }

  private getPageAnimationLabel(): string {
    const choices = this.getDetailChoices('翻页动画');
    return choices[this.pageAnimationIndex()] ?? choices[0] ?? Strings.get('page_anim_cover');
  }

  private getPageAnimationEInkLabel(): string {
    const choices = this.getDetailChoices('电子书翻页动画');
    return choices[this.pageAnimationEInkIndex()] ?? choices[4] ?? '淡入淡出';
  }

  private getAnimationSpeedLabel(): string {
    const choices = this.getDetailChoices(Strings.get('page_anim_speed'));
    return choices[this.animationSpeedIndex()] ?? choices[2] ?? Strings.get('page_anim_speed_moderate');
  }

  /** 亮度条形态的回显文案，取值对齐上游 brightness_bar_off/horizontal/vertical。 */
  private getBrightnessViewDetail(): string {
    const choices = ['关闭', Strings.get('brightness_bar_horizontal'), Strings.get('brightness_bar_vertical')];
    const index = ['0', '1', '2'].indexOf(this.showBrightnessView());
    return choices[Math.max(0, index)] ?? choices[0] ?? '';
  }

  /** 亮度条位置的回显文案，对齐上游 brightness_bar_left/right。 */
  private getBrightnessPositionDetail(): string {
    return this.brightnessVwPos() === '0' ? '左侧' : '右侧';
  }

  /**
   * 样式卡上的名字。新建样式的名字是空的（上游 `asNewStyle()` 把 name 清空留给用户起），
   * 卡片上回落成「背景样式」，与上游 `StyleCard` 的 `config.name.ifBlank { "背景样式" }` 一致。
   */
  private getBackgroundStyleLabel(style: ReaderBackgroundStyle): string {
    return style.name.length > 0 ? style.name : '背景样式';
  }

  private getDetailChoices(title: string): string[] {
    if (title === '工具栏样式') { return ['跟随系统', '跟随阅读背景', '自定义']; }
    if (title === '调色板风格') { return ['跟随系统', '柔和', '中性', '鲜艳', '表现力', '彩虹', '水果拼盘', '单色', '仿真', '内容取色']; }
    if (title === '菜单颜色来源') { return ['种子色', '自定义颜色']; }
    if (title === '显示亮度视图') { return ['关闭', '横排', '竖排']; }
    if (title === '亮度条位置') { return ['左侧', '右侧']; }
    // 上游 title_bar_mode 四值（values-zh-rCN/arrays.xml:242-247、array_values.xml:146-151）：
    // "0" 书名在应用栏 + 章节名下一行；"1" 书名独立一行 + 章节名再一行；
    // "2" 只有书名（应用栏），无章节行；"3" 都不显示。
    if (title === '标题栏模式') {
      return ['在应用栏上显示', '在独立行上显示', '仅显示标题', '不显示'];
    }
    // 上游 title_bar_icon_position 四值（values-zh-rCN/strings.xml:2486-2489）。
    if (title === '标题栏悬浮图标位置') { return ['左上', '右上', '左下', '右下']; }
    if (title.includes('图标样式')) { return ['纯色', '色调', '描边']; }
    if (title.includes('模糊样式')) { return ['纯色', '渐变']; }
    if (title === '中文简繁体转换') { return ['关闭简繁转换', '繁体转简体', '简体转繁体']; }
    if (title === '翻页动画' || title === '电子书翻页动画') { return ['覆盖', '滑动', '仿真', '滚动', '淡入淡出', '无动画']; }
    if (title === '翻页动画速度') { return ['极速', '快速', '适中', '优雅']; }
    if (title === '显示模式') {
      return this.infoSubTab === 0 ? ['状态栏显示时隐藏', '显示', '隐藏'] : ['显示', '隐藏'];
    }
    if (title === '页眉日间文字颜色' || title === '页眉夜间文字颜色' ||
      title === '页脚日间文字颜色' || title === '页脚夜间文字颜色') {
      return READER_INFO_COLOR_CHOICES;
    }
    if (title === '分割线颜色') {
      return ['默认分隔线', '跟随正文', Strings.get('black'), '灰色', '白色', Strings.get('manga_reader_filter_red'), Strings.get('manga_reader_filter_green'), Strings.get('manga_reader_filter_blue')];
    }
    if (title === '左侧显示内容' || title === '中间显示内容' || title === '右侧显示内容') {
      return this.getInfoTipChoices();
    }
    if (title === '屏幕方向') { return ['跟随系统', '竖屏', '横屏', '传感器自动', '反向竖屏', '反向横屏']; }
    if (title === '屏幕超时') { return ['默认', '1分钟', '5分钟', '10分钟', '常亮']; }
    if (title === '平板/横屏双页') { return READER_COLUMN_MODE_TITLES; }
    if (title === '进度条行为') { return ['页码进度', '章节进度']; }
    if (title === '滑动条显示样式') { return ['常驻', '不显示']; }
    if (title === '点击图片行为') { return ['新版行为', '预览图片', '经典', '禁用点击', '双击']; }
    if (title === '信息字体' || title === '选择字体') { return ['默认字体', '系统字体', '选择本地字体']; }
    if (title === '分割线颜色' || title === '文字颜色' || title === '信息颜色') {
      return ['跟随正文', '默认颜色', '自定义颜色'];
    }
    if (title === '自定义提示') { return ['书名', '章节名', '页码', '时间', '自定义文本']; }
    return [];
  }

  private getClickImageBehaviorLabel(): string {
    const choices = this.getDetailChoices(Strings.get('click_image_way'));
    const behaviorIndex = Math.max(0, ['0', '1', '2', '3', '4'].indexOf(this.clickImageBehavior()));
    return choices[behaviorIndex] ?? choices[2] ?? '经典';
  }

  /**
   * 上游 `ReadConfigScreen.kt` 的 `ClickableSettingItem(eye_protection, option = enabled/disabled, ...)`：
   * 尾部只显示「开启 / 关闭」，不是描述句。
   */
  private eyeProtectionSummary(): string {
    return this.eyeProtectionEnabled() ? '已开启' : '已关闭';
  }

  private getReaderInfoColorValue(title: string): number {
    if (title === '页眉日间文字颜色') { return this.infoSettings().tipHeaderColor; }
    if (title === '页眉夜间文字颜色') { return this.infoSettings().tipHeaderColorNight; }
    if (title === '页脚日间文字颜色') { return this.infoSettings().tipFooterColor; }
    if (title === '页脚夜间文字颜色') { return this.infoSettings().tipFooterColorNight; }
    return this.infoSettings().tipDividerColor;
  }

  /** 信息颜色数值（0=跟随正文）转双色行 hex 色值；跟随正文回空串。 */
  private infoColorToHex(value: number): string {
    const idx = READER_INFO_COLOR_VALUES.indexOf(value);
    return idx >= 1 ? (READER_INFO_COLOR_HEX[idx - 1] ?? '') : '';
  }

  /** 双色行 hex 色值转回信息颜色数值；空串或预设外的值回 0（跟随正文）。 */
  private infoHexToColorValue(hex: string): number {
    const idx = READER_INFO_COLOR_HEX.indexOf(hex);
    return idx >= 0 ? (READER_INFO_COLOR_VALUES[idx + 1] ?? 0) : 0;
  }

  private getPaddingValue(side: string): number {
    if (this.detailSelectedOption === '页眉') {
      if (side === '上') { return this.paddingSettings().headerPaddingTop; }
      if (side === '下') { return this.paddingSettings().headerPaddingBottom; }
      if (side === '左') { return this.paddingSettings().headerPaddingLeft; }
      return this.paddingSettings().headerPaddingRight;
    }
    if (this.detailSelectedOption === '页脚') {
      if (side === '上') { return this.paddingSettings().footerPaddingTop; }
      if (side === '下') { return this.paddingSettings().footerPaddingBottom; }
      if (side === '左') { return this.paddingSettings().footerPaddingLeft; }
      return this.paddingSettings().footerPaddingRight;
    }
    if (side === '上') { return this.paddingSettings().paddingTop; }
    if (side === '下') { return this.paddingSettings().paddingBottom; }
    if (side === '左') { return this.paddingSettings().paddingLeft; }
    return this.paddingSettings().paddingRight;
  }

  private updatePadding(side: string, value: number): void {
    const next: ReaderPaddingSettings = copyReaderPaddingSettings(this.paddingSettings());
    if (this.detailSelectedOption === '页眉') {
      if (side === '上') { next.headerPaddingTop = value; }
      else if (side === '下') { next.headerPaddingBottom = value; }
      else if (side === '左') { next.headerPaddingLeft = value; }
      else { next.headerPaddingRight = value; }
    } else if (this.detailSelectedOption === '页脚') {
      if (side === '上') { next.footerPaddingTop = value; }
      else if (side === '下') { next.footerPaddingBottom = value; }
      else if (side === '左') { next.footerPaddingLeft = value; }
      else { next.footerPaddingRight = value; }
    } else {
      if (side === '上') { next.paddingTop = value; }
      else if (side === '下') { next.paddingBottom = value; }
      else if (side === '左') { next.paddingLeft = value; }
      else { next.paddingRight = value; }
    }
    this.onIntent(readerSettingsIntentPaddingSettingsChanged(next));
  }

  private getInfoTipChoices(): string[] {
    return ['无', '书名', '标题', '带箭头的标题（系统字体）', '带箭头的标题', Strings.get('placeholder_time'), '电量', '经典电量',
      '电量内显', '仅电量图标', '电量%', '页数', '进度(%)', '进度(xx/yyy)', '页数及进度', '时间及电量',
      '经典电量及时间', '时间及电量%', Strings.get('placeholder_full_page_size'), '全文页数及进度', '自定义'];
  }

  private settingsSheetWidth(): string {
    return this.selectedSettingsTab === 3 ? '100%' : '88%';
  }

  @Builder
  private detailSheet() {
    Stack({ alignContent: Alignment.Center }) {
      Column().width('100%').height('100%').backgroundColor('#66000000').accessibilityLevel('no').onClick(() => this.detailSheetVisible = false)
      Column() {
        Row().width(32).height(4).backgroundColor(this.rsetHandle).borderRadius(4).margin({ top: 10, bottom: 14 })
        Row() {
          Text(this.menuEntryDisplayTitle(this.detailSheetTitle)).fontSize(BODY_LARGE).fontColor(this.rsetTextPrimary).layoutWeight(1)
          Text('关闭').fontSize(LABEL_MEDIUM).fontColor(this.rsetAccent).onClick(() => this.detailSheetVisible = false)
        }.width('100%').padding({ left: 18, right: 18, bottom: 12 })
        if (this.detailSheetDescription.length > 0) {
          Text(this.detailSheetDescription).fontSize(LABEL_MEDIUM).fontColor(this.rsetTextSecondary).width('100%').padding({ left: 18, right: 18, top: 10, bottom: 18 })
        }
        if (this.detailSheetTitle === '种子色' || this.detailSheetTitle === '菜单背景颜色' ||
          this.detailSheetTitle === '菜单容器颜色' || this.detailSheetTitle === '菜单强调颜色' ||
          this.detailSheetTitle === '菜单栏边框颜色' || this.detailSheetTitle === '菜单文字颜色' ||
          this.detailSheetTitle === '菜单模糊颜色') {
          Scroll() {
            Column() {
              // 上游 SystemMenuPage.kt:308-368 的 TinyColorModeSettingItem 是「日间 + 夜间」双色点，
              // 点任一侧都弹同一个取色器（COLOR_MENU_ACCENT / COLOR_MENU_BG / COLOR_MENU_CONTAINER），
              // 这里照抄成日/夜两块并列色板。「种子色」与「菜单强调颜色」在上游共用 readMenuAccentColor，
              // 因此两块色板读写同一对字段（日间 readMenuAccentColor / 夜间 readMenuAccentColorNight）。
              MenuSettingPalette({
                title: this.menuEntryDisplayTitle(this.detailSheetTitle) + '（日间）',
                selectedColor: this.menuColorDay(this.detailSheetTitle),
                onPick: () => this.openColorPicker(this.menuEntryDisplayTitle(this.detailSheetTitle) + '（日间）',
                  this.menuColorDay(this.detailSheetTitle),
                  (color: string) => this.applyMenuColor(this.detailSheetTitle, color, false))
              })
              MenuSettingPalette({
                title: this.menuEntryDisplayTitle(this.detailSheetTitle) + '（夜间）',
                selectedColor: this.menuColorNight(this.detailSheetTitle),
                onPick: () => this.openColorPicker(this.menuEntryDisplayTitle(this.detailSheetTitle) + '（夜间）',
                  this.menuColorNight(this.detailSheetTitle),
                  (color: string) => this.applyMenuColor(this.detailSheetTitle, color, true))
              })
            }.width('100%').padding({ left: 18, right: 18, bottom: 16 })
          }.edgeEffect(EdgeEffect.None).height(360).scrollBar(BarState.Off)
        } else if (this.detailSheetTitle === '自定义阅读背景' || this.detailSheetTitle === '信息颜色') {
          // 「信息颜色」由正文页的颜色组（正文/强调两行）复用：日/夜文字色 + 日/夜强调色都在这里改。
          Scroll() {
            Column() {
              // 上游 BgTextConfigSheet 是日/夜两组并列（TinyColorModeSettingItem 日间+夜间双色、
              // TinyBgImageModeSettingItem 日/夜双图），这里同样两组同时显示，不做「编辑哪一组」切换。
              MenuSettingPalette({
                title: '日间背景颜色',
                selectedColor: this.bgType() === 0 ? this.bgStr() : '',
                onPick: () => this.openColorPicker('日间背景颜色', this.bgType() === 0 ? this.bgStr() : '',
                  (color: string) => this.onIntent(readerSettingsIntentBackgroundColorChanged(color, false)))
              })
              MenuSettingPalette({
                title: '夜间背景颜色',
                selectedColor: this.bgTypeNight() === 0 ? this.bgStrNight() : '',
                onPick: () => this.openColorPicker('夜间背景颜色', this.bgTypeNight() === 0 ? this.bgStrNight() : '',
                  (color: string) => this.onIntent(readerSettingsIntentBackgroundColorChanged(color, true)))
              })
              this.BackgroundImageRow('日间背景图片', false)
              this.BackgroundImageRow('夜间背景图片', true)
              MenuSettingSlider({
                title: Strings.get('bg_alpha'),
                value: this.bgAlpha(),
                minValue: 0,
                maxValue: 100,
                stepValue: 5,
                onChange: (value: number) => this.onIntent(readerSettingsIntentBgAlphaChanged(value))
              })
              MenuSettingSwitch({
                title: '日间深色状态栏图标',
                detail: '状态栏图标改用深色，浅色背景更清楚',
                checked: this.darkStatusIcon(),
                onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentDarkStatusIconChanged(enabled, false))
              })
              MenuSettingSwitch({
                title: '夜间深色状态栏图标',
                detail: '状态栏图标改用深色，浅色背景更清楚',
                checked: this.darkStatusIconNight(),
                onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentDarkStatusIconChanged(enabled, true))
              })
              MenuSettingPalette({
                title: '日间文字颜色',
                selectedColor: this.textColor(),
                onPick: () => this.openColorPicker('日间文字颜色', this.textColor(),
                  (color: string) => this.onIntent(readerSettingsIntentTextColorChanged(color, false)))
              })
              MenuSettingPalette({
                title: '夜间文字颜色',
                selectedColor: this.textColorNight(),
                onPick: () => this.openColorPicker('夜间文字颜色', this.textColorNight(),
                  (color: string) => this.onIntent(readerSettingsIntentTextColorChanged(color, true)))
              })
              MenuSettingPalette({
                title: '日间强调色',
                selectedColor: this.textAccentColor(),
                onPick: () => this.openColorPicker('日间强调色', this.textAccentColor(),
                  (color: string) => this.onIntent(readerSettingsIntentTextAccentColorChanged(color, false)))
              })
              MenuSettingPalette({
                title: '夜间强调色',
                selectedColor: this.textAccentColorNight(),
                onPick: () => this.openColorPicker('夜间强调色', this.textAccentColorNight(),
                  (color: string) => this.onIntent(readerSettingsIntentTextAccentColorChanged(color, true)))
              })
              Text('强调色用于链接、搜索结果与朗读中的段落；背景透明度只作用于背景图片。')
                .fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary).width('100%').padding(10)
            }.width('100%').padding({ left: 18, right: 18, bottom: 16 })
          }.edgeEffect(EdgeEffect.None).height(460).scrollBar(BarState.Off)
        } else if (this.detailSheetTitle === '编辑背景样式') {
          Scroll() {
            Column() {
              Text(Strings.get('style_name')).fontSize(BODY_SMALL).fontColor(this.rsetTextTertiary).width('100%').padding({ top: 6, bottom: 6 })
              TextInput({ text: this.editingStyleName, placeholder: '给这份样式起个名字' })
                .fontSize(LABEL_MEDIUM).fontColor(this.rsetTextPrimary).placeholderColor(this.themeColorTextTertiary)
                .backgroundColor(this.rsetInnerBg).borderRadius(10).padding(12)
                .onChange((value: string) => this.editingStyleName = value)
              MenuSettingPalette({
                title: '日间背景颜色',
                selectedColor: this.editingStyleDayColor,
                onPick: () => this.openColorPicker('日间背景颜色', this.editingStyleDayColor,
                  (color: string) => { this.editingStyleDayColor = color; })
              }).margin({ top: 12 })
              MenuSettingPalette({
                title: '夜间背景颜色',
                selectedColor: this.editingStyleNightColor,
                onPick: () => this.openColorPicker('夜间背景颜色', this.editingStyleNightColor,
                  (color: string) => { this.editingStyleNightColor = color; })
              }).margin({ top: 12 })
              Text('改名与改色只影响这一份样式；其余样式与自定义背景图不受影响。')
                .fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary).width('100%').padding(10)
              Text('保存').fontSize(LABEL_MEDIUM).fontColor(this.rsetSelectedText).textAlign(TextAlign.Center)
                .width('100%').padding({ top: 11, bottom: 11 })
                .backgroundColor(this.themeColorAccent).borderRadius(10)
                .onClick(() => {
                  this.onIntent(readerSettingsIntentUpdateBackgroundStyle(this.editingStyleIndex, this.editingStyleName,
                    this.editingStyleDayColor, this.editingStyleNightColor));
                  this.detailSheetVisible = false;
                })
            }.width('100%').padding({ left: 18, right: 18, bottom: 16 })
          }.edgeEffect(EdgeEffect.None).height(460).scrollBar(BarState.Off)
        } else if (this.detailSheetTitle === '主题列表') {
          // 对齐上游 ThemeListContent：网格卡片（44:56）+ 管理态多选。
          Column() {
            Row() {
              if (this.themeManageMode) {
                Text('取消').fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
                  .onClick(() => this.exitThemeManage())
                Text(this.themeSelected.length === 0 ? '选择主题' : `已选中 ${this.themeSelected.length}`)
                  .fontSize(LABEL_MEDIUM).fontColor(this.rsetTextPrimary).fontWeight(FontWeight.Medium)
                  .layoutWeight(1).textAlign(TextAlign.Center)
                Text('完成').fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
                  .onClick(() => this.exitThemeManage())
              } else {
                Text(Strings.get('theme_list')).fontSize(LABEL_MEDIUM).fontColor(this.rsetTextPrimary).layoutWeight(1)
                // 标题行右侧「更多」：上游 ThemeListContent.kt:304-385 的 SmallTonalButton + RoundDropdownMenu。
                // 布局入口只在非管理态出现（上游管理态隐去）。
                Row() {
                  AppGlyph({ name: 'more', glyphSize: 20, tint: this.themeColorTextTertiary })
                }
                .padding({ left: 8, right: 8 })
                .accessibilityText(Strings.get('more'))
                .onClick(() => {
                  this.themeMenuShowsColumns = false;
                  this.themeMenuVisible = !this.themeMenuVisible;
                })
                .bindPopup(this.themeMenuVisible, {
                  builder: this.ThemeListMenu,
                  placement: Placement.Bottom,
                  popupColor: '#00000000',
                  enableArrow: false,
                  autoCancel: true,
                  width: 200,
                  onStateChange: (event: PopupStateChangeParam) => {
                    this.themeMenuVisible = event.isVisible;
                    if (!event.isVisible) { this.themeMenuShowsColumns = false; }
                  }
                })
              }
            }.width('100%').padding({ top: 10, bottom: 10 })

            Scroll() {
              Column() {
                Grid() {
                  ForEach(this.backgroundStyles(), (style: ReaderBackgroundStyle, styleIndex: number) => {
                    GridItem() {
                      this.ThemeGridCard(style, styleIndex)
                    }.onClick(() => this.onThemeCardTap(styleIndex))
                  }, (style: ReaderBackgroundStyle) => `${style.id}|${style.name}|${style.dayColor}|${style.nightColor}`)
                }.edgeEffect(EdgeEffect.None)
                .columnsTemplate(this.themeGridTemplate())
                .columnsGap(8)
                .rowsGap(8)
                .width('100%')

                if (this.themeManageMode) {
                  // 管理态 7 个动作，对齐上游 ThemeListContent.kt:702-739。
                  Row() {
                    this.ThemeManageAction(Strings.get('select_all'), () => this.themeSelectAll())
                    this.ThemeManageAction('反选', () => this.themeInvertSelection())
                    this.ThemeManageAction('删除', () => this.themeDeleteSelected())
                  }.width('100%').margin({ top: 12 })
                  Row() {
                    this.ThemeManageAction(Strings.get('to_top'), () => this.themeMoveSelectedToEdge(true))
                    this.ThemeManageAction(Strings.get('to_bottom'), () => this.themeMoveSelectedToEdge(false))
                    this.ThemeManageAction('导出', () => this.themeExportSelected())
                  }.width('100%').margin({ top: 8 })
                } else {
                  Row() {
                    Text('新建样式').fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
                      .padding({ left: 10, right: 10, top: 9, bottom: 9 }).margin({ top: 12 })
                      .backgroundColor(this.rsetCardBg).borderRadius(10)
                      .onClick(() => this.onAddBackgroundStyle())
                    Text('前 5 份是内置预设，不能删除也不能移动；自建样式可以删掉、可以置顶置底。')
                      .fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary).layoutWeight(1).margin({ left: 10 })
                  }.width('100%').alignItems(VerticalAlign.Center)
                }
              }.width('100%')
            }.edgeEffect(EdgeEffect.None).height(400).scrollBar(BarState.Off).align(Alignment.Top)
          }.width('100%').padding({ left: 18, right: 18, bottom: 16 })
        } else if (this.detailSheetTitle === '选择字体') {
          Scroll() {
            Column() {
              Text('当前字体').fontSize(BODY_SMALL).fontColor(this.themeColorAccent).width('100%').padding({ top: 8, bottom: 6 })
              Text(this.getCurrentFontDisplayName()).fontSize(TITLE_SMALL).fontColor(this.rsetTextPrimary).width('100%')
                .padding(12).backgroundColor(this.rsetCardBg).borderRadius(10)
              Text('系统字体').fontSize(BODY_SMALL).fontColor(this.themeColorAccent).width('100%').padding({ top: 14, bottom: 6 })
              Row() {
                ForEach(['默认字体', '衬线字体', '等宽字体'], (label: string, index: number) => {
                  Text(label).fontSize(LABEL_SMALL).fontColor(this.getFontTargetPath().length === 0 && this.systemTypefaces() === index
                    ? this.rsetSelectedText : this.rsetTextTertiary)
                    .textAlign(TextAlign.Center).layoutWeight(1).padding({ top: 10, bottom: 10 })
                    .backgroundColor(this.getFontTargetPath().length === 0 && this.systemTypefaces() === index
                      ? this.rsetSelectedBg : this.rsetCardBg).borderRadius(10).margin({ right: 5 })
                    .onClick(() => this.chooseSystemTypeface(index))
                }, (label: string) => label)
              }.width('100%')
              Row() {
                Text(Strings.get('font_import')).fontSize(LABEL_MEDIUM).fontColor(this.rsetTextPrimary).layoutWeight(1)
                Text('选择 TTF/OTF').fontSize(LABEL_SMALL).fontColor(this.themeColorAccent)
              }.width('100%').padding(12).backgroundColor(this.rsetCardBg).borderRadius(10)
                .margin({ top: 12, bottom: 6 }).onClick(() => this.importReaderFontFile())
              Row() {
                Text('导入字体目录').fontSize(LABEL_MEDIUM).fontColor(this.rsetTextPrimary).layoutWeight(1)
                Text('支持时可用').fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary)
              }.width('100%').padding(12).backgroundColor(this.rsetCardBg).borderRadius(10)
                .margin({ bottom: 8 }).onClick(() => this.importReaderFontFolder())
              if (this.fontEntries.length === 0) {
                Text('尚无导入字体。可选择单个字体文件；已选字体复制到应用私有目录。')
                  .fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary).width('100%').padding(12)
              } else {
                Text('已导入字体').fontSize(BODY_SMALL).fontColor(this.themeColorAccent).width('100%').padding({ top: 10, bottom: 6 })
                ForEach(this.fontEntries, (font: ReaderFontEntry) => {
                  Row() {
                    Column() {
                      Text(font.displayName).fontSize(LABEL_MEDIUM).fontColor(this.rsetTextPrimary).maxLines(1)
                      Text(font.familyName).fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary).maxLines(1).margin({ top: 3 })
                    }.alignItems(HorizontalAlign.Start).layoutWeight(1)
                    if (this.getFontTargetPath() === font.path) {
                      Image($r('app.media.app_check')).width(18).height(18).fillColor(this.themeColorAccent)
                    } else {
                      Text(Strings.get('cloud_tts_select')).fontSize(LABEL_SMALL).fontColor(this.themeColorAccent)
                    }
                  }.width('100%').padding(12).backgroundColor(this.rsetCardBg).borderRadius(10).margin({ bottom: 6 })
                    .onClick(() => this.chooseReaderFont(font))
                }, (font: ReaderFontEntry) => font.familyName)
              }
            }.width('100%').padding({ left: 18, right: 18, bottom: 16 })
          }.edgeEffect(EdgeEffect.None).width('100%').layoutWeight(1).scrollBar(BarState.Off)
        } else if (this.detailSheetTitle === '排版设置') {
          Column() {
            Row() {
              ForEach(TYPOGRAPHY_PAGE_LABELS, (label: string) => {
                Text(label).fontSize(LABEL_SMALL)
                  .fontColor(this.detailSelectedOption === label ? this.rsetSelectedText : this.rsetTextTertiary)
                  .layoutWeight(1).textAlign(TextAlign.Center).padding(9)
                  .backgroundColor(this.detailSelectedOption === label ? this.rsetSelectedBg : this.rsetInnerBg)
                  .borderRadius(8).margin({ right: 4 })
                  .onClick(() => this.detailSelectedOption = label)
              }, (label: string) => label)
              // 上游 TypographyPage.kt:182-204：页签右侧 56dp 方形「边距」卡。
              Stack({ alignContent: Alignment.Center }) {
                Image($r('app.media.app_padding')).width(20).height(20).fillColor(this.rsetTextTertiary)
              // 上游 sheet/TypographyPage.kt:190 边距卡 cornerRadius=12dp
              }.width(40).height(40).backgroundColor(this.rsetInnerBg)
              .borderRadius(this.cardRadius(12)).margin({ left: 4 })
                .onClick(() => this.openDetailSheet('页边距', ''))
                // 上游取 TypographyPage.kt:190 padding
                .accessibilityText(Strings.get('padding'))
            }.width('100%').padding({ left: 18, right: 18, bottom: 8 })
            // 上游是 CardTabRow + HorizontalPager：点页签切页，也可以直接横滑。
            Swiper() {
              ForEach(TYPOGRAPHY_PAGE_LABELS, (label: string) => {
                if (label === '标题') {
                  this.TitleTypographySettings()
                } else {
                  this.TypographySettingsPage()
                }
              }, (label: string) => label)
            }
              .index(Math.max(0, TYPOGRAPHY_PAGE_LABELS.indexOf(this.detailSelectedOption)))
              .loop(false).indicator(false)
              .onChange((index: number) => {
                const label: string | undefined = TYPOGRAPHY_PAGE_LABELS[index];
                if (label !== undefined) { this.detailSelectedOption = label; }
              })
              .layoutWeight(1).width('100%')
          }.width('100%').layoutWeight(1)
        } else if (this.detailSheetTitle === '文字效果') {
          Scroll() {
            Column() {
              MenuSettingSwitch({
                title: Strings.get('read_config_italic'), detail: '正文使用斜体字形', checked: this.textItalic(),
                onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentTextItalicChanged(enabled))
              })
              Column() {
                Text('字重').fontSize(LABEL_MEDIUM).fontColor(this.rsetTextPrimary).width('100%').margin({ bottom: 8 })
                Row() {
                  ForEach(['纤细', Strings.get('read_aloud_settings_general_tab'), '中等', '粗体', '特粗'], (label: string, index: number) => {
                    Text(label).fontSize(LABEL_SMALL).fontColor(this.textBold() === (READER_BODY_WEIGHT_VALUES[index] ?? 500) ? this.rsetSelectedText : this.rsetTextTertiary)
                      .layoutWeight(1).textAlign(TextAlign.Center).padding(8)
                      .backgroundColor(this.textBold() === (READER_BODY_WEIGHT_VALUES[index] ?? 500) ? this.rsetSelectedBg : this.rsetChipBg).borderRadius(8)
                      .margin({ right: 4 }).onClick(() => this.onIntent(readerSettingsIntentTextBoldChanged(READER_BODY_WEIGHT_VALUES[index] ?? 500)))
                  }, (label: string) => label)
                }.width('100%')
              }.width('100%').padding(12).backgroundColor(this.rsetCardBg).borderRadius(12)
              MenuSettingSwitch({
                title: '文字阴影', detail: '为正文绘制阴影', checked: this.textShadow(),
                onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentTextShadowChanged(enabled))
              })
              if (this.textShadow()) {
                MenuSettingPalette({
                  title: this.readerNightMode() ? '夜间阴影颜色' : '日间阴影颜色',
                  selectedColor: this.readerNightMode() ? this.textShadowColorN() : this.textShadowColor(),
                  onPick: () => this.openColorPicker(this.readerNightMode() ? '夜间阴影颜色' : '日间阴影颜色',
                    this.readerNightMode() ? this.textShadowColorN() : this.textShadowColor(),
                    (color: string) => this.onIntent(readerSettingsIntentTextShadowColorChanged(color, this.readerNightMode())))
                })
                MenuSettingSlider({ title: Strings.get('text_shadow_radius'), value: this.shadowRadius(), minValue: 0, maxValue: 100,
                  onChange: (value: number) => this.onIntent(readerSettingsIntentShadowRadiusChanged(value)) })
                MenuSettingSlider({ title: '阴影横向偏移', value: this.shadowDx(), minValue: -50, maxValue: 50,
                  onChange: (value: number) => this.onIntent(readerSettingsIntentShadowDxChanged(value)) })
                MenuSettingSlider({ title: '阴影纵向偏移', value: this.shadowDy(), minValue: -50, maxValue: 50,
                  onChange: (value: number) => this.onIntent(readerSettingsIntentShadowDyChanged(value)) })
              }
              // 下划线细调搬进独立面板（上游 UnderlineConfigSheet.kt），这里只留入口。
              MenuSettingOption({
                title: Strings.get('text_underline'),
                detail: this.underline() ? (this.dottedLine() ? '虚线' : Strings.get('solid_border')) : '关闭', onRowClick: () => this.openDetailSheet(Strings.get('text_underline'), '下划线开关、颜色与虚线细节') })
            }.width('100%').padding({ left: 18, right: 18, bottom: 16 })
          }.edgeEffect(EdgeEffect.None).height(440).scrollBar(BarState.Off)
        } else if (this.detailSheetTitle === '文字下划线') {
          // 对齐上游 UnderlineConfigSheet.kt：8 项，5/6 与 7/8 之间插「下划虚线」分区标题。
          Scroll() {
            Column() {
              MenuSettingSwitch({
                title: Strings.get('text_underline'), detail: '对每行正文添加下划线', checked: this.underline(),
                onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentUnderlineChanged(enabled))
              })
              MenuSettingPalette({
                title: this.readerNightMode() ? '夜间下划线颜色' : '日间下划线颜色',
                selectedColor: this.readerNightMode() ? this.underlineColorNight() : this.underlineColor(),
                onPick: () => this.openColorPicker(this.readerNightMode() ? '夜间下划线颜色' : '日间下划线颜色',
                  this.readerNightMode() ? this.underlineColorNight() : this.underlineColor(),
                  (color: string) => this.onIntent(readerSettingsIntentUnderlineColorChanged(color, this.readerNightMode())))
              })
              MenuSettingSwitch({
                title: Strings.get('underline_dashed'), detail: '将正文下划线显示为虚线', checked: this.dottedLine(),
                onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentDottedLineChanged(enabled))
              })
              MenuSettingSwitch({
                title: Strings.get('underline_extend'), detail: '下划线延伸到页面左右边距',
                checked: this.underlineExtend(),
                onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentUnderlineExtendChanged(enabled))
              })
              MenuSettingSwitch({
                title: Strings.get('use_underline'),
                detail: '朗读中与搜索命中的行整行画一条下划线',
                checked: this.useUnderline(),
                onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentUseUnderlineChanged(enabled))
              })
              MenuSettingSlider({ title: Strings.get('underline_height'), value: this.underlineHeight(), minValue: 0, maxValue: 20,
                onChange: (value: number) => this.onIntent(readerSettingsIntentUnderlineHeightChanged(value)) })
              MenuSettingSlider({ title: Strings.get('underline_padding'), value: this.underlinePadding(), minValue: 0, maxValue: 20,
                onChange: (value: number) => this.onIntent(readerSettingsIntentUnderlinePaddingChanged(value)) })
              Text(Strings.get('text_dottedline')).fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary)
                .width('100%').textAlign(TextAlign.Center).padding({ top: 8, bottom: 8 })
              MenuSettingSlider({ title: Strings.get('dotted_line_black'), value: this.dottedBase(), minValue: 0, maxValue: 20,
                onChange: (value: number) => this.onIntent(readerSettingsIntentDottedBaseChanged(value)) })
              MenuSettingSlider({ title: '空隙长度', value: this.dottedRatio(), minValue: 0, maxValue: 20,
                onChange: (value: number) => this.onIntent(readerSettingsIntentDottedRatioChanged(value)) })
            }.width('100%').padding({ left: 18, right: 18, bottom: 16 })
          }.edgeEffect(EdgeEffect.None).height(440).scrollBar(BarState.Off)
        } else if (this.detailSheetTitle === '文字对齐') {
          Column() {
            MenuSettingSwitch({
              title: '两端对齐',
              detail: '将换行行的文字间距拉伸至正文宽度',
              checked: this.textFullJustify(),
              onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentTextFullJustifyChanged(enabled))
            })
            MenuSettingSwitch({
              title: '底部对齐',
              detail: '将适量的页底留白分配到各行之间',
              checked: this.textBottomJustify(),
              onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentTextBottomJustifyChanged(enabled))
            })
            Text('设置会立即保存并应用。两端对齐改变行内间距；底部对齐只移动本页文字，不改章节位置。')
              .fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary).width('100%').padding(12)
          }.width('100%').padding({ left: 18, right: 18, bottom: 16 })
        } else if (this.detailSheetTitle === '编辑选择菜单') {
          Scroll() {
            Column() {
              MenuSettingSwitch({
                title: '展开文字菜单', detail: '折叠菜单项是否与一级菜单同排展开',
                checked: this.expandTextMenu(),
                onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentExpandTextMenuChanged(enabled))
              })
              MenuSettingSwitch({
                title: '显示菜单图标', detail: '在文字菜单操作项旁显示图标',
                checked: this.showSelectMenuIcon(),
                onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentShowSelectMenuIconChanged(enabled))
              })
              Row() {
                Text(Strings.get('main_menu')).fontSize(LABEL_MEDIUM).fontColor(this.rsetTextPrimary).layoutWeight(1)
                Text(`${this.getTextMenuEntries(0).length}`).fontSize(LABEL_SMALL).fontColor(this.rsetTextTertiary)
                Image($r('app.media.profile_expand_more')).width(18).height(18).fillColor(this.rsetTextTertiary)
                  .rotate({ angle: this.primaryTextMenuExpanded ? 180 : 0 }).margin({ left: 8 })
              }.width('100%').padding(12).backgroundColor(this.rsetInnerBg).borderRadius(10).margin({ top: 8, bottom: 5 })
                .onClick(() => this.toggleTextMenuGroup(0))
              if (this.primaryTextMenuExpanded) {
                ForEach(this.getTextMenuEntries(0), (item: ReaderTextMenuEntry, index: number) => {
                  Row() {
                    if (this.showSelectMenuIcon()) { this.readerTextMenuIcon(item.id) }
                    Text(item.title).fontSize(BODY_SMALL).fontColor(this.rsetTextPrimary).layoutWeight(1).margin({ left: 8 })
                    Image($r('app.media.app_reduce')).width(17).height(17).fillColor(this.rsetTextSecondary)
                      .padding(5).onClick(() => this.moveTextMenuEntry(item.id, 1))
                      // 上游取 strings.xml:2760 a11y_move_up
                      .accessibilityText(Strings.get('a11y_move_up'))
                    Image($r('app.media.reader_visibility_off')).width(17).height(17).fillColor(this.rsetTextSecondary)
                      .padding(5).onClick(() => this.moveTextMenuEntry(item.id, 2))
                      // 上游取 TextSelectMenuConfigSheet.kt:363 hidden_items（「已隐藏项目」）
                      .accessibilityText(Strings.get('hidden_items'))
                    // 批10（:1403）：删掉自造上下箭头，改行尾拖拽把手（照本文件 bottom/top 配置面板范式）。
                    Stack({ alignContent: Alignment.Center }) {
                      Image($r('app.media.reader_drag_handle')).width(24).height(24).fillColor(this.rsetTextTertiary)
                    }.width(32).height(36).margin({ left: 4 })
                      .hitTestBehavior(HitTestMode.Block)
                      .gesture(
                        PanGesture({ direction: PanDirection.Vertical, distance: 1 })
                          .onActionStart(() => {
                            this.textMenuDragGroup = 0;
                            this.textMenuDragIndex = index;
                            this.textMenuDragOffset = 0;
                          })
                          .onActionUpdate((event: GestureEvent) => {
                            const offset: number = event.offsetY;
                            const rowHeight: number = 40;
                            while (offset - this.textMenuDragOffset > rowHeight / 2) {
                              if (!this.dragTextMenuWithinGroup(0, this.textMenuDragIndex, 1)) { break; }
                              this.textMenuDragIndex = this.textMenuDragIndex + 1;
                              this.textMenuDragOffset = this.textMenuDragOffset + rowHeight;
                            }
                            while (offset - this.textMenuDragOffset < -rowHeight / 2) {
                              if (!this.dragTextMenuWithinGroup(0, this.textMenuDragIndex, -1)) { break; }
                              this.textMenuDragIndex = this.textMenuDragIndex - 1;
                              this.textMenuDragOffset = this.textMenuDragOffset - rowHeight;
                            }
                          })
                          .onActionEnd(() => {
                            this.textMenuDragGroup = -1;
                            this.textMenuDragIndex = -1;
                            this.textMenuDragOffset = 0;
                            this.saveTextMenuConfig();
                          })
                      )
                  }.width('100%').padding({ left: 10, right: 5, top: 5, bottom: 5 })
                    .backgroundColor(this.rsetCardBg).borderRadius(9).margin({ bottom: 4 })
                    // 拖拽抬升用可插值属性：上游 `TextSelectMenuConfigSheet.kt:183` 是
                    // `animateDpAsState(if (isDragging) 4.dp else 0.dp)`，逐帧过渡而不是跳变。
                    .dragLiftShadowRadius(this.textMenuDragGroup === 0 && this.textMenuDragIndex === index ? 4 : 0)
                    .animation({ duration: 120, curve: Curve.EaseOut })
                }, (item: ReaderTextMenuEntry) => item.id)
              }
              Row() {
                Text(Strings.get('collapsed_menu')).fontSize(LABEL_MEDIUM).fontColor(this.rsetTextPrimary).layoutWeight(1)
                Text(`${this.getTextMenuEntries(1).length}`).fontSize(LABEL_SMALL).fontColor(this.rsetTextTertiary)
                Image($r('app.media.profile_expand_more')).width(18).height(18).fillColor(this.rsetTextTertiary)
                  .rotate({ angle: this.collapsedTextMenuExpanded ? 180 : 0 }).margin({ left: 8 })
              }.width('100%').padding(12).backgroundColor(this.rsetInnerBg).borderRadius(10).margin({ top: 5, bottom: 5 })
                .onClick(() => this.toggleTextMenuGroup(1))
              if (this.collapsedTextMenuExpanded) {
                ForEach(this.getTextMenuEntries(1), (item: ReaderTextMenuEntry, index: number) => {
                  Row() {
                    if (this.showSelectMenuIcon()) { this.readerTextMenuIcon(item.id) }
                    Text(item.title).fontSize(BODY_SMALL).fontColor(this.rsetTextPrimary).layoutWeight(1).margin({ left: 8 })
                    Image($r('app.media.app_add')).width(17).height(17).fillColor(this.rsetTextSecondary)
                      .padding(5).onClick(() => this.moveTextMenuEntry(item.id, 0))
                      // 上游取 strings.xml:2761 a11y_move_down
                      .accessibilityText(Strings.get('a11y_move_down'))
                    Image($r('app.media.reader_visibility_off')).width(17).height(17).fillColor(this.rsetTextSecondary)
                      .padding(5).onClick(() => this.moveTextMenuEntry(item.id, 2))
                      // 上游取 TextSelectMenuConfigSheet.kt:363 hidden_items（「已隐藏项目」）
                      .accessibilityText(Strings.get('hidden_items'))
                    // 批10（:1403）：折叠菜单同样改拖拽把手，组内换位。
                    Stack({ alignContent: Alignment.Center }) {
                      Image($r('app.media.reader_drag_handle')).width(24).height(24).fillColor(this.rsetTextTertiary)
                    }.width(32).height(36).margin({ left: 4 })
                      .hitTestBehavior(HitTestMode.Block)
                      .gesture(
                        PanGesture({ direction: PanDirection.Vertical, distance: 1 })
                          .onActionStart(() => {
                            this.textMenuDragGroup = 1;
                            this.textMenuDragIndex = index;
                            this.textMenuDragOffset = 0;
                          })
                          .onActionUpdate((event: GestureEvent) => {
                            const offset: number = event.offsetY;
                            const rowHeight: number = 40;
                            while (offset - this.textMenuDragOffset > rowHeight / 2) {
                              if (!this.dragTextMenuWithinGroup(1, this.textMenuDragIndex, 1)) { break; }
                              this.textMenuDragIndex = this.textMenuDragIndex + 1;
                              this.textMenuDragOffset = this.textMenuDragOffset + rowHeight;
                            }
                            while (offset - this.textMenuDragOffset < -rowHeight / 2) {
                              if (!this.dragTextMenuWithinGroup(1, this.textMenuDragIndex, -1)) { break; }
                              this.textMenuDragIndex = this.textMenuDragIndex - 1;
                              this.textMenuDragOffset = this.textMenuDragOffset - rowHeight;
                            }
                          })
                          .onActionEnd(() => {
                            this.textMenuDragGroup = -1;
                            this.textMenuDragIndex = -1;
                            this.textMenuDragOffset = 0;
                            this.saveTextMenuConfig();
                          })
                      )
                  }.width('100%').padding({ left: 10, right: 5, top: 5, bottom: 5 })
                    .backgroundColor(this.rsetCardBg).borderRadius(9).margin({ bottom: 4 })
                    // 折叠菜单组同理（上游 `TextSelectMenuConfigSheet.kt:237`）。
                    .dragLiftShadowRadius(this.textMenuDragGroup === 1 && this.textMenuDragIndex === index ? 4 : 0)
                    .animation({ duration: 120, curve: Curve.EaseOut })
                }, (item: ReaderTextMenuEntry) => item.id)
              }
              Row() {
                Text('隐藏项目').fontSize(LABEL_MEDIUM).fontColor(this.rsetTextPrimary).layoutWeight(1)
                Text(`${this.getTextMenuEntries(2).length}`).fontSize(LABEL_SMALL).fontColor(this.rsetTextTertiary)
                Image($r('app.media.profile_expand_more')).width(18).height(18).fillColor(this.rsetTextTertiary)
                  .rotate({ angle: this.hiddenTextMenuExpanded ? 180 : 0 }).margin({ left: 8 })
              }.width('100%').padding(12).backgroundColor(this.rsetInnerBg).borderRadius(10).margin({ top: 5, bottom: 5 })
                .onClick(() => this.toggleTextMenuGroup(2))
              if (this.hiddenTextMenuExpanded) {
                ForEach(this.getTextMenuEntries(2), (item: ReaderTextMenuEntry) => {
                  Row() {
                    if (this.showSelectMenuIcon()) { this.readerTextMenuIcon(item.id) }
                    Text(item.title).fontSize(BODY_SMALL).fontColor(this.rsetTextPrimary).layoutWeight(1).margin({ left: 8 })
                    Image($r('app.media.app_add')).width(17).height(17).fillColor(this.rsetTextSecondary)
                      .padding(5).onClick(() => this.moveTextMenuEntry(item.id, 0))
                  }.width('100%').padding({ left: 10, right: 5, top: 5, bottom: 5 })
                    .backgroundColor(this.rsetCardBg).borderRadius(9).margin({ bottom: 4 })
                }, (item: ReaderTextMenuEntry) => item.id)
              }
              Row() {
                Blank()
                // 上游 TextSelectMenuConfigSheet.kt:129-137 的 endAction 是
                // `MediumTonalButton(icon = Icons.Default.Save, contentDescription = save)`。
                // 尺寸与配色照 MediumTonalButton.kt:28-35 + SeriesIconButton.kt:52-53、:280-310 实测：
                // text 为 null 时 size = MediumSeriesIconButtonSize = DpSize(40.dp, 40.dp)，
                // shape = IconButtonDefaults.extraSmallRoundShape（XSmallIconButtonTokens.ContainerShapeRound
                // = ShapeKeyTokens.CornerFull，全圆角 = 40/2 = 20），图标 MediumSeriesIconSize = 24dp，
                // Tonal 容器色 surfaceContainerLow、无描边、内容色 onSurfaceVariant。
                // 上游点完直接 onDismissRequest 关面板，不另弹提示。
                Row() {
                  Image($r('app.media.menu_save')).width(24).height(24).fillColor(this.rsetTextSecondary)
                }
                .width(40).height(40).borderRadius(20)
                .backgroundColor(this.rsetCardBg)
                .justifyContent(FlexAlign.Center)
                .onClick(() => {
                  this.saveTextMenuConfig();
                  this.detailSheetVisible = false;
                })
                .accessibilityText(Strings.get('save'))
              }.width('100%').padding({ top: 10 })
            }.width('100%').padding({ left: 18, right: 18, bottom: 16 })
          }.edgeEffect(EdgeEffect.None).layoutWeight(1).scrollBar(BarState.Off)
        } else if (this.detailSheetTitle === '点击区域设置') {
          Scroll() {
            Column() {
              Text('点击阅读页面的分区，再选择该区域的动作。')
                .fontSize(BODY_SMALL).fontColor(this.rsetTextTertiary).width('100%').padding({ top: 4, bottom: 10 })
              ForEach([0, 1, 2], (rowIndex: number) => {
                Row() {
                  ForEach([0, 1, 2], (columnIndex: number) => {
                    Column() {
                      Text(CLICK_REGION_NAMES[rowIndex * 3 + columnIndex] ?? '')
                        .fontSize(LABEL_SMALL).fontColor(this.rsetTextTertiary).margin({ bottom: 4 })
                      Text(this.clickRegionActions()[rowIndex * 3 + columnIndex] ?? Strings.get('non_action'))
                        .fontSize(BODY_SMALL).fontColor(this.rsetTextPrimary).textAlign(TextAlign.Center)
                    }.layoutWeight(1).height(58).justifyContent(FlexAlign.Center)
                      .backgroundColor(this.selectedClickRegionIndex === rowIndex * 3 + columnIndex ? this.rsetSelectedBg : this.rsetInnerBg)
                      .borderRadius(10).margin({ right: columnIndex < 2 ? 6 : 0, bottom: 6 })
                      .onClick(() => this.selectedClickRegionIndex = rowIndex * 3 + columnIndex)
                  }, (columnIndex: number) => `column-${columnIndex}`)
                }.width('100%')
              }, (rowIndex: number) => `row-${rowIndex}`)
              Text(`设置${CLICK_REGION_NAMES[this.selectedClickRegionIndex] ?? ''}区域动作`)
                .fontSize(BODY_SMALL).fontColor(this.themeColorAccent).width('100%').padding({ top: 8, bottom: 6 })
              ForEach(READER_CLICK_REGION_ACTIONS, (action: string) => {
                Row() {
                  Text(action).fontSize(LABEL_MEDIUM).fontColor(this.rsetTextPrimary).layoutWeight(1)
                  if ((this.clickRegionActions()[this.selectedClickRegionIndex] ?? '') === action) {
                    Image($r('app.media.app_check')).width(18).height(18).fillColor(this.themeColorAccent)
                  }
                }.width('100%').padding(10).backgroundColor(
                  (this.clickRegionActions()[this.selectedClickRegionIndex] ?? '') === action ? this.rsetSelectedBg : this.rsetCardBg
                ).borderRadius(9).margin({ bottom: 5 }).onClick(() => {
                  const nextActions: string[] = this.clickRegionActions().map((current: string, index: number) =>
                    index === this.selectedClickRegionIndex ? action : current
                  );
                  this.onIntent(readerSettingsIntentClickRegionActionsChanged(nextActions));
                })
              }, (action: string) => action)
            }.width('100%').padding({ left: 18, right: 18, bottom: 16 })
          }.edgeEffect(EdgeEffect.None).layoutWeight(1).scrollBar(BarState.Off)
        } else if (this.detailSheetTitle === '自定义翻页按键') {
          Scroll() {
            Column() {
              Text(Strings.get('prev_page_key')).fontSize(BODY_SMALL).fontColor(this.rsetTextTertiary).width('100%').padding({ top: 6, bottom: 6 })
              TextInput({ text: this.previousPageKeys, placeholder: '按键码，多个用英文逗号分隔' })
                .fontSize(LABEL_MEDIUM).fontColor(this.rsetTextPrimary).placeholderColor(this.themeColorTextTertiary)
                .backgroundColor(this.rsetInnerBg).borderRadius(10).padding(12)
                .onChange((value: string) => this.previousPageKeys = value)
              Text(Strings.get('next_page_key')).fontSize(BODY_SMALL).fontColor(this.rsetTextTertiary).width('100%').padding({ top: 12, bottom: 6 })
              TextInput({ text: this.nextPageKeys, placeholder: '按键码，多个用英文逗号分隔' })
                .fontSize(LABEL_MEDIUM).fontColor(this.rsetTextPrimary).placeholderColor(this.themeColorTextTertiary)
                .backgroundColor(this.rsetInnerBg).borderRadius(10).padding(12)
                .onChange((value: string) => this.nextPageKeys = value)
              Text(Strings.get('page_key_set_help'))
                .fontSize(LABEL_SMALL).fontColor(this.rsetTextTertiary).width('100%').padding({ top: 10, bottom: 6 })
              Text('当前可由系统接管翻页的按键只有音量键与媒体键（上一曲/下一曲/播放暂停）；其余键值会被保存并随备份同步，但按下时只有应用窗口持有焦点才会生效。')
                .fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary).width('100%').padding({ bottom: 14 })
              Row() {
                Text('重置').fontSize(LABEL_MEDIUM).fontColor(this.rsetTextSecondary).padding({ left: 18, right: 18, top: 10, bottom: 10 })
                  .backgroundColor(this.rsetInnerBg).borderRadius(18)
                  .onClick(() => { this.previousPageKeys = ''; this.nextPageKeys = ''; })
                Blank()
                Text(Strings.get('dialog_confirm')).fontSize(LABEL_MEDIUM).fontColor(this.rsetSelectedText).padding({ left: 20, right: 20, top: 10, bottom: 10 })
                  .backgroundColor(this.rsetAccent).borderRadius(18)
                  .onClick(() => {
                    this.onIntent(readerSettingsIntentPrevKeysChanged(this.previousPageKeys));
                    this.onIntent(readerSettingsIntentNextKeysChanged(this.nextPageKeys));
                    this.detailSheetVisible = false;
                  })
              }.width('100%')
            }.width('100%').padding({ left: 18, right: 18, bottom: 16 })
          }.edgeEffect(EdgeEffect.None).layoutWeight(1).scrollBar(BarState.Off)
        } else if (this.detailSheetTitle === '护眼模式') {
          Scroll() {
            Column() {
              MenuSettingSwitch({
                title: Strings.get('eye_protection_enabled'), detail: Strings.get('eye_protection_enabled_summary'),
                checked: this.eyeProtectionEnabled(),
                onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentEyeProtectionEnabledChanged(enabled))
              })
              MenuSettingSwitch({
                title: Strings.get('eye_protection_auto_night'), detail: Strings.get('eye_protection_auto_night_summary'),
                checked: this.eyeProtectionAutoNight(),
                onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentEyeProtectionAutoNightChanged(enabled))
              })
              if (this.eyeProtectionEnabled() || this.eyeProtectionAutoNight()) {
                MenuSettingSlider({
                  title: Strings.get('eye_protection_intensity'), value: this.eyeProtectionIntensity(), minValue: 0, maxValue: 100,
                  onChange: (value: number) => this.onIntent(readerSettingsIntentEyeProtectionIntensityChanged(value))
                })
                MenuSettingSwitch({
                  title: Strings.get('eye_protection_schedule'), detail: Strings.get('eye_protection_schedule_summary'),
                  checked: this.eyeProtectionSchedule(),
                  onChange: (enabled: boolean) => this.onIntent(readerSettingsIntentEyeProtectionScheduleChanged(enabled))
                })
                if (this.eyeProtectionSchedule()) {
                  Row() {
                    Text(Strings.get('eye_protection_start_time')).fontSize(BODY_SMALL).fontColor(this.rsetTextSecondary)
                    Blank()
                    Text(this.eyeProtectionStartTime()).fontSize(BODY_SMALL).fontColor(this.rsetAccent)
                    Text('›').fontSize(HEADLINE_SMALL).fontColor(this.themeColorTextTertiary).margin({ left: 8 })
                  }.width('100%').padding({ top: 10, bottom: 6 }).onClick(() => this.showEyeProtectionTimePicker(true))
                  Row() {
                    Text(Strings.get('eye_protection_end_time')).fontSize(BODY_SMALL).fontColor(this.rsetTextSecondary)
                    Blank()
                    Text(this.eyeProtectionEndTime()).fontSize(BODY_SMALL).fontColor(this.rsetAccent)
                    Text('›').fontSize(HEADLINE_SMALL).fontColor(this.themeColorTextTertiary).margin({ left: 8 })
                  }.width('100%').padding({ top: 6, bottom: 8 }).onClick(() => this.showEyeProtectionTimePicker(false))
                }
              }
              Text('设置会立即保存并应用到阅读页面；定时支持跨越午夜。')
                .fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary).width('100%').textAlign(TextAlign.Center).padding(12)
            }.width('100%').padding({ left: 18, right: 18, bottom: 16 })
          }.edgeEffect(EdgeEffect.None).layoutWeight(1).scrollBar(BarState.Off)
        } else if (this.detailSheetTitle === '书签角标') {
          Column() {
            Text('当前标记').fontSize(BODY_SMALL).fontColor(this.themeColorAccent).width('100%').padding({ top: 4, bottom: 8 })
            Row() {
              Stack({ alignContent: Alignment.Center }) {
                // 有自定义图片时预览真实图片，否则用内置书签图标示意默认丝带。
                if (this.bookmarkBadgeImage().length > 0) {
                  Image(this.badgeImageSource())
                    .width(Math.max(12, Math.min(58, this.bookmarkBadgeSize() * 2)))
                    .height(Math.max(12, Math.min(58, this.bookmarkBadgeSize() * 2)))
                    .objectFit(ImageFit.Contain)
                } else {
                  Image($r('app.media.app_bookmark')).width(Math.max(8, this.bookmarkBadgeSize()))
                    .height(Math.max(8, this.bookmarkBadgeSize())).fillColor(this.rsetAccent)
                }
              }.width(62).height(62).backgroundColor(this.rsetInnerBg).borderRadius(12)
              Column() {
                Text(this.bookmarkBadgeImage().length > 0 ? '自定义图片' : '默认')
                  .fontSize(TITLE_SMALL).fontColor(this.rsetTextPrimary)
                Text('角标大小：' + this.bookmarkBadgeSize().toString() + 'dp')
                  .fontSize(LABEL_SMALL).fontColor(this.rsetTextTertiary).margin({ top: 5 })
              }.alignItems(HorizontalAlign.Start).margin({ left: 12 })
              Blank()
            }.width('100%').padding(12).backgroundColor(this.rsetCardBg).borderRadius(12)
            MenuSettingOption({ title: '选择书签角标图片', detail: '使用本地图片作为阅读页角标', onRowClick: () => this.onIntent(readerSettingsIntentPickBookmarkBadgeImage()) })
            if (this.bookmarkBadgeImage().length > 0) {
              MenuSettingOption({ title: '恢复默认', detail: '移除自定义角标图片', onRowClick: () => this.onIntent(readerSettingsIntentResetBookmarkBadgeImage()) })
            }
            MenuSettingSlider({
              title: '角标大小（dp）', value: this.bookmarkBadgeSize(), minValue: 0, maxValue: 50,
              onChange: (value: number) => this.onIntent(readerSettingsIntentBookmarkBadgeSizeChanged(value))
            })
            Text('角标大小会立即保存并应用到阅读页右上角；0 表示不显示角标。自定义图片保存在应用内，可随时恢复默认。')
              .fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary).width('100%').padding(12)
          }.width('100%').padding({ left: 18, right: 18, bottom: 16 })
        } else if (this.detailSheetTitle === '页边距') {
          Column() {
            Row() {
              ForEach(['正文', Strings.get('header'), '页脚'], (label: string) => {
                Text(label).fontSize(LABEL_SMALL).fontColor(this.rsetTextSecondary).layoutWeight(1).textAlign(TextAlign.Center)
                  .padding(9).backgroundColor(this.rsetInnerBg).borderRadius(8).margin({ right: 4 })
                  .onClick(() => this.detailSelectedOption = label)
              }, (label: string) => label)
            }.width('100%').padding({ bottom: 8 })
            MenuSettingSlider({ title: '上边距', value: this.getPaddingValue(Strings.get('top')), minValue: 0,
              maxValue: this.detailSelectedOption === '正文' ? 200 : 300,
              onChange: (value: number) => this.updatePadding(Strings.get('top'), value) })
            MenuSettingSlider({ title: '下边距', value: this.getPaddingValue(Strings.get('bottom')), minValue: 0,
              maxValue: this.detailSelectedOption === '正文' ? 200 : 300,
              onChange: (value: number) => this.updatePadding(Strings.get('bottom'), value) })
            MenuSettingSlider({ title: Strings.get('padding_left'), value: this.getPaddingValue(Strings.get('left')), minValue: 0,
              maxValue: this.detailSelectedOption === '正文' ? 200 : 300,
              onChange: (value: number) => this.updatePadding(Strings.get('left'), value) })
            MenuSettingSlider({ title: Strings.get('padding_right'), value: this.getPaddingValue(Strings.get('right')), minValue: 0,
              maxValue: this.detailSelectedOption === '正文' ? 200 : 300,
              onChange: (value: number) => this.updatePadding(Strings.get('right'), value) })
            Text('边距会立即保存并应用到阅读页。').fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary).width('100%').padding(12)
          }.width('100%').padding({ left: 18, right: 18, bottom: 16 })
        } else if (this.detailSheetTitle === '正文排版') {
          Column() {
            Row() {
              Text(Strings.get('text_indent')).fontSize(LABEL_MEDIUM).fontColor(this.rsetTextPrimary).layoutWeight(1)
              Text(this.paragraphIndent().length.toString()).fontSize(BODY_SMALL).fontColor(this.rsetTextSecondary)
            }.width('100%')
            Slider({ value: this.paragraphIndent().length, min: 0, max: 4, step: 1, style: SliderStyle.InSet })
              .width('100%').selectedColor(this.themeColorAccent).trackColor(this.rsetTrack).blockColor(this.themeColorAccent)
              .onChange((value: number, mode: SliderChangeMode) => {
                if (mode === SliderChangeMode.Moving || mode === SliderChangeMode.Click || mode === SliderChangeMode.End) {
                  this.onIntent(readerSettingsIntentParagraphIndentCountChanged(Math.max(0, Math.min(4, Math.round(value)))));
                }
              })
            Row() {
              Text(Strings.get('text_letter_spacing')).fontSize(LABEL_MEDIUM).fontColor(this.rsetTextPrimary).layoutWeight(1)
              Text(this.letterSpacing().toFixed(2)).fontSize(BODY_SMALL).fontColor(this.rsetTextSecondary)
            }.width('100%').margin({ top: 12 })
            Slider({ value: this.letterSpacing() * 100 + 50, min: 0, max: 100, step: 1, style: SliderStyle.InSet })
              .width('100%').selectedColor(this.themeColorAccent).trackColor(this.rsetTrack).blockColor(this.themeColorAccent)
              .onChange((value: number, mode: SliderChangeMode) => {
                if (mode === SliderChangeMode.Moving || mode === SliderChangeMode.Click || mode === SliderChangeMode.End) {
                  this.onIntent(readerSettingsIntentLetterSpacingChanged((Math.round(value) - 50) / 100));
                }
              })
            Row() {
              Text(Strings.get('paragraph_size')).fontSize(LABEL_MEDIUM).fontColor(this.rsetTextPrimary).layoutWeight(1)
              Text((this.paragraphSpacing() / 10).toFixed(1)).fontSize(BODY_SMALL).fontColor(this.rsetTextSecondary)
            }.width('100%').margin({ top: 12 })
            Slider({ value: this.paragraphSpacing(), min: 0, max: 20, step: 1, style: SliderStyle.InSet })
              .width('100%').selectedColor(this.themeColorAccent).trackColor(this.rsetTrack).blockColor(this.themeColorAccent)
              .onChange((value: number, mode: SliderChangeMode) => {
                if (mode === SliderChangeMode.Moving || mode === SliderChangeMode.Click || mode === SliderChangeMode.End) {
                  this.onIntent(readerSettingsIntentParagraphSpacingChanged(Math.max(0, Math.min(20, Math.round(value)))));
                }
              })
            Row() {
              Text(Strings.get('line_size')).fontSize(LABEL_MEDIUM).fontColor(this.rsetTextPrimary).layoutWeight(1)
              Text(((this.lineSpacing() - 10) / 10).toFixed(1)).fontSize(BODY_SMALL).fontColor(this.rsetTextSecondary)
            }.width('100%').margin({ top: 12 })
            Slider({ value: this.lineSpacing(), min: 0, max: 20, step: 1, style: SliderStyle.InSet })
              .width('100%').selectedColor(this.themeColorAccent).trackColor(this.rsetTrack).blockColor(this.themeColorAccent)
              .onChange((value: number, mode: SliderChangeMode) => {
                if (mode === SliderChangeMode.Moving || mode === SliderChangeMode.Click || mode === SliderChangeMode.End) {
                  this.onIntent(readerSettingsIntentLineSpacingChanged(Math.max(0, Math.min(20, Math.round(value)))));
                }
              })
          }.width('100%').padding({ left: 18, right: 18, bottom: 16 })
        } else {
          Scroll() {
            Column() {
              ForEach(this.getDetailChoices(this.detailSheetTitle), (choice: string) => {
                Row() {
                  Text(choice).fontSize(LABEL_MEDIUM).fontColor(this.rsetTextPrimary).layoutWeight(1)
                  if (this.detailSelectedOption === choice) {
                    Image($r('app.media.app_check')).width(18).height(18).fillColor(this.themeColorAccent)
                  }
                }.width('100%').padding(12).backgroundColor(
                  this.detailSelectedOption === choice ? this.rsetSelectedBg : this.rsetCardBg
                ).borderRadius(10).margin({ bottom: 6 }).onClick(() => this.applyDetailChoicePreview(choice))
              }, (choice: string) => choice)
              if (this.detailInfoSlot !== undefined && this.detailSelectedOption === '自定义') {
                TextInput({ text: this.detailCustomText, placeholder: '输入自定义提示内容' })
                  .fontSize(LABEL_MEDIUM).fontColor(this.rsetTextPrimary).placeholderColor(this.themeColorTextTertiary)
                  .backgroundColor(this.rsetInnerBg).borderRadius(10).padding(12)
                  .onChange((value: string) => this.detailCustomText = value)
                Text('可用变量：{BookName}、{ChapterTitle}、{Time}、{BatteryPercent}、{ChapterIndex}、{ChapterSize}、{PageIndex}、{PageSize}、{PageRemaining}、{ReadProgress}、{FullPageIndex}、{FullPageSize}')
                  .fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary).width('100%').padding({ top: 8, bottom: 8 })
                Text('保存').fontSize(LABEL_MEDIUM).fontColor(this.rsetSelectedText).padding({ left: 18, right: 18, top: 9, bottom: 9 })
                  .backgroundColor(this.rsetAccent).borderRadius(18).alignSelf(ItemAlign.End)
                  .onClick(() => this.saveCustomInfoTip())
              }
              // 批 4.7：空 choices 的 title 已在 openDetailSheet 里被 guard 掉，这里不必再渲染兜底句。
              Text(this.detailSheetTitle === '自定义阅读背景' ||
                this.detailSheetTitle === '编辑背景样式' ||
                this.detailSheetTitle === '主题列表' ||
                this.detailSheetTitle === '翻页动画' || this.detailSheetTitle === '电子书翻页动画' ||
                this.detailSheetTitle === '翻页动画速度' ||
                this.detailSheetTitle === '平板/横屏双页' ||
                this.detailSheetTitle === '进度条行为' || this.detailSheetTitle === '滑动条显示样式' ||
                this.detailSheetTitle === '中文简繁体转换' ||
                this.detailSheetTitle === '点击图片行为' ||
                this.detailSheetTitle === '屏幕方向' ||
                this.detailSheetTitle === '标题栏模式' ||
                this.detailSheetTitle === '标题栏图标样式' ||
                this.detailSheetTitle === '顶栏模糊样式' ||
                this.detailSheetTitle === '底栏模糊样式' ||
                this.detailSheetTitle === '工具栏样式' ||
                this.detailSheetTitle === '调色板风格' ||
                this.detailSheetTitle === '菜单颜色来源' ||
                this.detailSheetTitle === '种子色' ||
                this.detailSheetTitle === '菜单背景颜色' ||
                this.detailSheetTitle === '菜单容器颜色' ||
                this.detailSheetTitle === '菜单强调颜色' ||
                this.detailSheetTitle === '菜单栏边框颜色' ||
                this.detailSheetTitle === '菜单文字颜色' ||
                this.detailSheetTitle === '菜单模糊颜色' ||
                this.detailSheetTitle === '显示模式' ||
                this.detailSheetTitle === '正文排版' ||
                this.detailInfoSlot !== undefined
                ? '选择后立即应用并保存；自定义内容需点击保存。' : '')
                .fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary)
                .width('100%').textAlign(TextAlign.Center).padding(12)
            }.width('100%').padding({ left: 18, right: 18, bottom: 16 })
          }.edgeEffect(EdgeEffect.None).width('100%').layoutWeight(1).scrollBar(BarState.Off)
        }
      }.width('88%').height('86%').backgroundColor('#F21A1B21').borderRadius(22)
    }.width('100%').height('100%')
  }

  /** 取某个页签下的设置条目；不传就用当前选中页（上游三页各自一份列表）。 */
  private getMenuSettingsEntries(tab: number = this.selectedMenuSettingsTab): ReaderMenuSettingsEntry[] {
    if (tab === 0) {
      return [
        { title: Strings.get('tool_bar_style'), detail: '跟随系统 / 跟随阅读背景 / 自定义' },
        { title: '调色板风格', detail: '跟随系统颜色 / 固定风格' },
        { title: '菜单颜色来源', detail: '种子色 / 自定义颜色' },
        { title: Strings.get('seed_color'), detail: '日间强调色 / 夜间强调色' },
        { title: '菜单背景颜色', detail: '日间与夜间背景色' },
        { title: '菜单容器颜色', detail: '日间与夜间容器色' },
        { title: '菜单强调颜色', detail: '日间与夜间强调色' },
        { title: Strings.get('show_brightness_view'), detail: '', section: true },
        { title: '显示亮度视图', detail: this.getBrightnessViewDetail() },
        { title: Strings.get('brightness_bar_position'), detail: this.getBrightnessPositionDetail() },
        { title: '菜单栏边框', detail: '显示菜单栏边框' },
        { title: '菜单栏边框宽度', detail: '1–4 dp' },
        { title: '菜单栏边框颜色', detail: '日间 / 夜间' },
        { title: '菜单模糊半径', detail: '0–32 dp' },
        { title: '菜单模糊透明度', detail: '0–100%' },
        { title: Strings.get('read_menu_text_color'), detail: '日间 / 夜间' },
        { title: '菜单模糊颜色', detail: '日间 / 夜间' },
        { title: Strings.get('show_title_bar_icons'), detail: '', section: true },
        { title: '显示标题栏图标', detail: '显示/隐藏悬浮操作图标' },
        { title: '标题栏悬浮图标配置', detail: '图标内容与显示位置' },
        { title: '标题栏悬浮图标位置', detail: '顶栏左侧 / 右侧 / 底栏左侧 / 右侧' },
        { title: '悬浮图标液态玻璃按钮', detail: '开 / 关' }
      ];
    }
    if (tab === 1) {
      return [
        { title: '底栏按钮配置', detail: '排序、显示与长按动作' },
        { title: Strings.get('read_menu_bottom_bar_layout'), detail: '', section: true },
        { title: Strings.get('read_menu_bottom_corner_radius'), detail: '设置底栏卡片圆角' },
        { title: '底栏悬浮', detail: '悬浮显示与位置' },
        { title: Strings.get('manga_reader_menu_bottom_bar_blur'), detail: '开关雾化背景' },
        { title: '底栏模糊样式', detail: '纯色 / 渐变' },
        { title: Strings.get('manga_reader_menu_bottom_bar_liquid_glass'), detail: '悬浮底栏背景效果' },
        { title: '底栏按钮液态玻璃', detail: '按钮表面效果' }
      ];
    }
    return [
      { title: '标题栏胶囊', detail: '合并标题与章节信息' },
      { title: '标题栏模式', detail: '标题与正文信息展示' },
      { title: '标题栏操作按钮', detail: '按钮配置与排序' },
      { title: '标题栏紧凑', detail: '开 / 关' },
      { title: '标题栏图标样式', detail: '纯色 / 色调 / 描边' },
        { title: '顶栏模糊', detail: '开启 / 关闭' },
        { title: '顶栏模糊样式', detail: '纯色 / 渐变' },
        { title: '顶栏液态玻璃按钮', detail: '开 / 关' },
      { title: '合并标题栏按钮', detail: '开 / 关' }
    ];
  }

  private getBottomActionLabel(id: string): string {
    const option = READER_ACTION_OPTIONS.find((item: ReaderActionOption) => item.id === id);
    return option?.label ?? id;
  }

  private getBottomActionOption(id: string): ReaderActionOption | undefined {
    return READER_ACTION_OPTIONS.find((item: ReaderActionOption) => item.id === id);
  }

  /** 草稿内换位（拖拽用）：成功返回 true，越界返回 false。 */
  private moveDraftBottomAction(from: number, delta: number): boolean {
    const to: number = from + delta;
    if (from < 0 || from >= this.draftBottomActions.length) { return false; }
    if (to < 0 || to >= this.draftBottomActions.length) { return false; }
    const next: ReaderBottomActionConfig[] = this.draftBottomActions.slice();
    const moved: ReaderBottomActionConfig | undefined = next.splice(from, 1)[0];
    if (moved === undefined) { return false; }
    next.splice(to, 0, moved);
    this.draftBottomActions = next;
    return true;
  }

  private moveBottomAction(index: number, delta: number): void {
    const target = index + delta;
    if (target < 0 || target >= this.draftBottomActions.length) { return; }
    const updated = this.draftBottomActions.map(
      (item: ReaderBottomActionConfig): ReaderBottomActionConfig => ({ id: item.id, enabled: item.enabled })
    );
    const current = updated[index];
    const neighbor = updated[target];
    if (current === undefined || neighbor === undefined) { return; }
    updated[index] = neighbor;
    updated[target] = current;
    this.draftBottomActions = updated;
  }

  private toggleBottomAction(id: string, enabled: boolean): void {
    this.draftBottomActions = this.draftBottomActions.map((item: ReaderBottomActionConfig): ReaderBottomActionConfig => ({
      id: item.id,
      enabled: item.id === id ? enabled : item.enabled
    }));
  }

  private getTopActionLabel(id: string): string {
    return this.getBottomActionLabel(id);
  }

  private moveTopAction(index: number, delta: number): boolean {
    const target = index + delta;
    if (index < 0 || index >= this.draftTopActions.length) { return false; }
    if (target < 0 || target >= this.draftTopActions.length) { return false; }
    const updated = this.draftTopActions.map(
      (item: ReaderBottomActionConfig): ReaderBottomActionConfig => ({ id: item.id, enabled: item.enabled })
    );
    const moved = updated.splice(index, 1)[0];
    if (moved === undefined) { return false; }
    updated.splice(target, 0, moved);
    this.draftTopActions = updated;
    return true;
  }

  private toggleTopAction(id: string, enabled: boolean): void {
    const toggled = this.draftTopActions.map((item: ReaderBottomActionConfig): ReaderBottomActionConfig => ({
      id: item.id,
      enabled: item.id === id ? enabled : item.enabled
    }));
    // 上游 ReorderableConfigList.toggleEnabled(reorderEnabledFirst = true)：打开的把这一项
    // 挪到「最后一个已启用项」的后面，关闭的挪到第一个未启用项之前，列表始终启用项在前。
    this.draftTopActions = this.reorderEnabledFirst(toggled, id);
  }

  /** 启用项排前面（上游 ReorderableConfigList.kt:265-290）。 */
  private reorderEnabledFirst(items: ReaderBottomActionConfig[], movedId: string): ReaderBottomActionConfig[] {
    const index = items.findIndex((item: ReaderBottomActionConfig) => item.id === movedId);
    if (index < 0) { return items; }
    const moved = items[index];
    if (moved === undefined) { return items; }
    const rest: ReaderBottomActionConfig[] = items.filter((item: ReaderBottomActionConfig) => item.id !== movedId);
    if (moved.enabled) {
      let insert = 0;
      for (let i = 0; i < rest.length; i++) {
        const candidate = rest[i];
        if (candidate !== undefined && candidate.enabled) { insert = i + 1; }
      }
      rest.splice(insert, 0, moved);
    } else {
      let insert = -1;
      for (let i = 0; i < rest.length; i++) {
        const candidate = rest[i];
        if (candidate !== undefined && !candidate.enabled) { insert = i; break; }
      }
      rest.splice(insert < 0 ? rest.length : insert, 0, moved);
    }
    return rest;
  }

  @Builder
  private bottomActionConfigurationSheet() {
    ReaderSheetShell({
      scrimColor: '#52000000',
      panelColor: '#D91A1B21',
      panelHeight: '62%',
      onDismiss: () => this.bottomActionConfigVisible = false
    }) {
        Row() {
          Text('底栏按钮配置').fontSize(BODY_LARGE).fontColor(this.rsetTextPrimary).layoutWeight(1)
          Text('取消').fontSize(LABEL_MEDIUM).fontColor(this.rsetTextSecondary).margin({ right: 18 })
            .onClick(() => this.bottomActionConfigVisible = false)
          Text('保存').fontSize(LABEL_MEDIUM).fontColor(this.rsetAccent)
            .onClick(() => {
              this.onIntent(readerSettingsIntentBottomActionsChanged(this.draftBottomActions.map(
                (item: ReaderBottomActionConfig): ReaderBottomActionConfig => ({ id: item.id, enabled: item.enabled })
              )));
              this.bottomActionConfigVisible = false;
            })
        }.width('100%').padding({ left: 18, right: 18, bottom: 12 })
        Scroll() {
          Column() {
            ForEach(this.draftBottomActions, (item: ReaderBottomActionConfig, index: number) => {
              Row() {
                this.BottomActionConfigIcon(item.id, item.enabled)
                Column() {
                  Text(this.getBottomActionLabel(item.id)).fontSize(TITLE_SMALL)
                    .fontColor(item.enabled ? this.rsetTextPrimary : this.rsetTextDisabled)
                  if (this.getBottomActionOption(item.id)?.scopeLabel) {
                    Text(this.getBottomActionOption(item.id)?.scopeLabel ?? '')
                      .fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary).margin({ top: 2 })
                  }
                }.layoutWeight(1).alignItems(HorizontalAlign.Start)
                Stack({ alignContent: Alignment.Center }) {
                  Image(item.enabled ? $r('app.media.app_visibility') : $r('app.media.reader_visibility_off'))
                    .width(20).height(20).fillColor(item.enabled ? this.rsetTextSecondary : this.rsetTextDisabled)
                // 上游 widgets/ReorderableConfigList.kt:92 可重排配置行 NormalCard cornerRadius=12dp
                }.width(36).height(36).borderRadius(this.cardRadius(12)).backgroundColor(this.rsetInnerBg)
                  .onClick(() => this.toggleBottomAction(item.id, !item.enabled))
                // 上游 ReorderableConfigList.kt:239-249 只有拖拽把手，没有上下箭头；
                // 拖动时整行抬升 4dp（:65-131 的 animateDpAsState），松手才落到草稿顺序里。
                Stack({ alignContent: Alignment.Center }) {
                  Image($r('app.media.reader_drag_handle')).width(20).height(20).fillColor(this.rsetTextTertiary)
                }.width(36).height(36).margin({ left: 4 })
                  .hitTestBehavior(HitTestMode.Block)
                  .gesture(
                    PanGesture({ direction: PanDirection.Vertical, distance: 1 })
                      .onActionStart(() => {
                        this.bottomDragIndex = index;
                        this.bottomDragOffset = 0;
                      })
                      .onActionUpdate((event: GestureEvent) => {
                        const offset: number = event.offsetY;
                        // 每越过一行高度就换一次位置，并把已消费的位移扣掉，避免一次拖动跳多格。
                        while (offset - this.bottomDragOffset > BOTTOM_ACTION_ROW_HEIGHT / 2) {
                          if (!this.moveDraftBottomAction(this.bottomDragIndex, 1)) { break; }
                          this.bottomDragIndex = this.bottomDragIndex + 1;
                          this.bottomDragOffset = this.bottomDragOffset + BOTTOM_ACTION_ROW_HEIGHT;
                        }
                        while (offset - this.bottomDragOffset < -BOTTOM_ACTION_ROW_HEIGHT / 2) {
                          if (!this.moveDraftBottomAction(this.bottomDragIndex, -1)) { break; }
                          this.bottomDragIndex = this.bottomDragIndex - 1;
                          this.bottomDragOffset = this.bottomDragOffset - BOTTOM_ACTION_ROW_HEIGHT;
                        }
                      })
                      .onActionEnd(() => {
                        this.bottomDragIndex = -1;
                        this.bottomDragOffset = 0;
                      })
                  )
              }.width('100%').padding({ left: 14, right: 14, top: 8, bottom: 8 })
                .backgroundColor(this.rsetCardBg).borderRadius(12).margin({ bottom: 8 })
                // 关闭态整行透明度 0.38（上游 ReorderableConfigList 关态口径）。
                .opacity(item.enabled ? 1 : 0.38)
                // 拖动中的行抬升 4dp。
                .translate({ y: this.bottomDragIndex === index ? 0 : 0 })
                // 拖拽抬升用可插值属性：上游 `ReorderableConfigList.kt:89` 是
                // `animateDpAsState(if (dragging) 4.dp else 0.dp)`。
                .dragLiftShadowRadius(this.bottomDragIndex === index ? 4 : 0)
                .animation({ duration: 120, curve: Curve.EaseOut })
            }, (item: ReaderBottomActionConfig) => item.id)
          }.width('100%').padding({ left: 14, right: 14, bottom: 12 })
        }.edgeEffect(EdgeEffect.None).width('100%').layoutWeight(1).scrollBar(BarState.Off)
      }
  }

  @Builder
  private BottomActionConfigIcon(id: string, enabled: boolean) {
    if (id === 'search') {
      Image($r('app.media.reader_search')).width(20).height(20).fillColor(enabled ? this.rsetTextSecondary : this.rsetTextDisabled).margin({ right: 12 })
    } else if (id === 'autoPage') {
      Image($r('app.media.reader_play')).width(20).height(20).fillColor(enabled ? this.rsetTextSecondary : this.rsetTextDisabled).margin({ right: 12 })
    } else if (id === 'catalog') {
      Image($r('app.media.reader_toc')).width(20).height(20).fillColor(enabled ? this.rsetTextSecondary : this.rsetTextDisabled).margin({ right: 12 })
    } else if (id === 'voice') {
      Image($r('app.media.reader_voice')).width(20).height(20).fillColor(enabled ? this.rsetTextSecondary : this.rsetTextDisabled).margin({ right: 12 })
    } else if (id === 'settings') {
      Image($r('app.media.reader_settings')).width(20).height(20).fillColor(enabled ? this.rsetTextSecondary : this.rsetTextDisabled).margin({ right: 12 })
    } else if (id === 'addBookmark') {
      Image($r('app.media.app_bookmark')).width(20).height(20).fillColor(enabled ? this.rsetTextSecondary : this.rsetTextDisabled).margin({ right: 12 })
    } else if (id === 'theme') {
      Image($r('app.media.app_daynight')).width(20).height(20).fillColor(enabled ? this.rsetTextSecondary : this.rsetTextDisabled).margin({ right: 12 })
    } else if (id === 'eye_protection') {
      Image($r('app.media.app_visibility')).width(20).height(20).fillColor(enabled ? this.rsetTextSecondary : this.rsetTextDisabled).margin({ right: 12 })
    } else if (id === 'prev_chapter') {
      Image($r('app.media.app_previous')).width(20).height(20).fillColor(enabled ? this.rsetTextSecondary : this.rsetTextDisabled).margin({ right: 12 })
    } else if (id === 'next_chapter') {
      Image($r('app.media.reader_arrow_forward')).width(20).height(20).fillColor(enabled ? this.rsetTextSecondary : this.rsetTextDisabled).margin({ right: 12 })
    } else if (id === 'replace' || id === 'replace_badge') {
      Image($r('app.media.profile_find_replace')).width(20).height(20).fillColor(enabled ? this.rsetTextSecondary : this.rsetTextDisabled).margin({ right: 12 })
    } else if (id === 'translate' || id === 'charset') {
      Image($r('app.media.reader_translate')).width(20).height(20).fillColor(enabled ? this.rsetTextSecondary : this.rsetTextDisabled).margin({ right: 12 })
    } else if (id === 'refresh_current' || id === 'refresh') {
      Image($r('app.media.app_refresh')).width(20).height(20).fillColor(enabled ? this.rsetTextSecondary : this.rsetTextDisabled).margin({ right: 12 })
    } else if (id === 'change_source') {
      Image($r('app.media.app_swap')).width(20).height(20).fillColor(enabled ? this.rsetTextSecondary : this.rsetTextDisabled).margin({ right: 12 })
    } else if (id === 'download' || id === 'audio_download') {
      Image($r('app.media.app_download')).width(20).height(20).fillColor(enabled ? this.rsetTextSecondary : this.rsetTextDisabled).margin({ right: 12 })
    } else if (id === 'toc_rule') {
      Image($r('app.media.profile_rule')).width(20).height(20).fillColor(enabled ? this.rsetTextSecondary : this.rsetTextDisabled).margin({ right: 12 })
    } else if (id === 'source_custom_button' || id === 'more_actions') {
      Image($r('app.media.reader_more')).width(20).height(20).fillColor(enabled ? this.rsetTextSecondary : this.rsetTextDisabled).margin({ right: 12 })
    } else if (id === 'ai_summary' || id === 'ai_cast') {
      Image($r('app.media.profile_auto_awesome')).width(20).height(20).fillColor(enabled ? this.rsetTextSecondary : this.rsetTextDisabled).margin({ right: 12 })
    } else if (id === 'ai_rewrite') {
      Image($r('app.media.app_edit')).width(20).height(20).fillColor(enabled ? this.rsetTextSecondary : this.rsetTextDisabled).margin({ right: 12 })
    } else if (id === 'multi_role_read' || id === 'multi_role_cast') {
      Image($r('app.media.app_group')).width(20).height(20).fillColor(enabled ? this.rsetTextSecondary : this.rsetTextDisabled).margin({ right: 12 })
    } else if (id === 'cast_table') {
      Image($r('app.media.app_list')).width(20).height(20).fillColor(enabled ? this.rsetTextSecondary : this.rsetTextDisabled).margin({ right: 12 })
    } else {
      Image($r('app.media.reader_more')).width(20).height(20).fillColor(enabled ? this.rsetTextSecondary : this.rsetTextDisabled).margin({ right: 12 })
    }
  }

  /** 该按钮是否已设置自定义图标（上游 ConfigListEntry.hasCustomIcon）。 */
  private hasButtonCustomIcon(id: string): boolean {
    const icons: Map<string, string> =
      appContainer().readerSettings.decodeCustomIconMap(this.titleBarCustomIcons());
    const path: string | undefined = icons.get(id);
    return path !== undefined && path.length > 0;
  }

  /**
   * 编辑某一项的自定义图标：已设置就清掉，未设置就选一张图并复制进应用沙箱。
   * 上游同一个按钮两态（Add / Close），见 `ReorderableConfigList.kt:203-228`。
   */
  private async editButtonCustomIcon(id: string): Promise<void> {
    if (this.hasButtonCustomIcon(id)) {
      this.applyButtonCustomIcon(id, '');
      return;
    }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    try {
      const uri = await this.pickCustomIconUri(context);
      if (uri.length === 0) { return; }
      this.applyButtonCustomIcon(id, uri);
    } catch (error) {
      this.onIntent(readerSettingsIntentUnavailableAction(error instanceof Error ? error.message : '选择图标失败'));
    }
  }

  /** 选一张图并复制到沙箱：上游 AsyncImage 直接吃 uri，本地画布/图标行只认文件路径。 */
  private async pickCustomIconUri(context: Context): Promise<string> {
    const options = new picker.DocumentSelectOptions();
    options.fileSuffixFilters = ['图片|.png,.jpg,.jpeg,.webp,.svg'];
    options.maxSelectNumber = 1;
    const uris: string[] = await new picker.DocumentViewPicker(context).select(options);
    const uri: string | undefined = uris[0];
    if (uri === undefined) { return ''; }
    const folder = `${context.filesDir}/reader-icons`;
    try { fileIo.mkdirSync(folder); } catch (_) {}
    const rawName = uri.substring(uri.lastIndexOf('/') + 1);
    const extension = rawName.indexOf('.') >= 0 ? rawName.substring(rawName.lastIndexOf('.') + 1).toLowerCase() : 'png';
    const targetPath = `${folder}/icon-${Date.now().toString(36)}.${extension}`;
    const source = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
    try {
      fileIo.copyFileSync(source.fd, targetPath);
    } finally {
      fileIo.closeSync(source);
    }
    return targetPath;
  }

  /** 把某个按钮的自定义图标写回 `id,path;` 编码串（上游 titleBarCustomIcons）。 */
  private applyButtonCustomIcon(id: string, path: string): void {
    const icons: Map<string, string> =
      appContainer().readerSettings.decodeCustomIconMap(this.titleBarCustomIcons());
    if (path.length === 0) {
      icons.delete(id);
    } else {
      icons.set(id, path);
    }
    const pieces: string[] = [];
    icons.forEach((value: string, key: string) => { pieces.push(`${key},${value}`); });
    this.onIntent(readerSettingsIntentTitleBarCustomIconsChanged(pieces.join(';')));
  }

  /** 关闭按钮配置面板：顶栏操作按钮与浮动图标共用一个 sheet，两个标志一起复位。 */
  private closeButtonConfigSheet(): void {
    this.topActionConfigVisible = false;
    this.floatingIconConfigVisible = false;
  }

  @Builder
  private topActionConfigurationSheet() {
    ReaderSheetShell({
      scrimColor: '#52000000',
      panelColor: '#D91A1B21',
      panelHeight: '62%',
      onDismiss: () => this.closeButtonConfigSheet()
    }) {
        Row() {
          // 同一个 sheet 服务两个入口：顶栏操作按钮与浮动图标（上游 FloatingBarIconConfigSheet
          // 同样复用 ButtonIconConfigSheet，只换标题与保存目标）。
          Text(this.floatingIconConfigVisible ? '浮动图标' : '顶栏按钮配置')
            .fontSize(BODY_LARGE).fontColor(this.rsetTextPrimary).layoutWeight(1)
          Text('取消').fontSize(LABEL_MEDIUM).fontColor(this.rsetTextSecondary).margin({ right: 18 })
            .onClick(() => this.closeButtonConfigSheet())
          Text('保存').fontSize(LABEL_MEDIUM).fontColor(this.rsetAccent)
            .onClick(() => {
              const saved = this.draftTopActions.map(
                (item: ReaderBottomActionConfig): ReaderBottomActionConfig => ({ id: item.id, enabled: item.enabled })
              );
              if (this.floatingIconConfigVisible) {
                this.onIntent(readerSettingsIntentFloatingIconsChanged(saved));
              } else {
                this.onIntent(readerSettingsIntentTopActionsChanged(saved));
              }
              this.closeButtonConfigSheet();
            })
        }.width('100%').padding({ left: 18, right: 18, bottom: 12 })
        Scroll() {
          Column() {
          ForEach(this.draftTopActions, (item: ReaderBottomActionConfig, index: number) => {
            Row() {
              this.BottomActionConfigIcon(item.id, item.enabled)
              Column() {
                Text(this.getTopActionLabel(item.id)).fontSize(TITLE_SMALL)
                  .fontColor(item.enabled ? this.rsetTextPrimary : this.rsetTextDisabled)
                if (this.getBottomActionOption(item.id)?.scopeLabel) {
                  Text(this.getBottomActionOption(item.id)?.scopeLabel ?? '')
                    .fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary).margin({ top: 2 })
                }
              }.layoutWeight(1).alignItems(HorizontalAlign.Start)
              // 自定义图标：启用态才出现，未设置显示「+」、已设置显示「×」（上游
              // ReorderableConfigList.kt:203-228 的 SmallTonalButton / SmallPlainButton）。
              if (item.enabled) {
                Stack({ alignContent: Alignment.Center }) {
                  Image(this.hasButtonCustomIcon(item.id)
                    ? $r('app.media.profile_close') : $r('app.media.app_add'))
                    .width(16).height(16).fillColor(this.rsetTextSecondary)
                // 上游 widgets/ReorderableConfigList.kt:92 NormalCard cornerRadius=12dp
                }.width(32).height(32).borderRadius(this.cardRadius(12)).backgroundColor(this.rsetInnerBg).margin({ right: 6 })
                  // 上游 `ReorderableConfigList.kt:206-217`：已设置图标时是清除键、取 `R.string.delete`；
                  // 未设置时是添加键、取 `R.string.add`。
                  .accessibilityText(Strings.get(this.hasButtonCustomIcon(item.id) ? 'delete' : 'add'))
                  .onClick(() => { this.editButtonCustomIcon(item.id); })
              }
              Stack({ alignContent: Alignment.Center }) {
                Image(item.enabled ? $r('app.media.app_visibility') : $r('app.media.reader_visibility_off'))
                  .width(20).height(20).fillColor(item.enabled ? this.rsetTextSecondary : this.rsetTextDisabled)
              // 上游 widgets/ReorderableConfigList.kt:92 同组可重排行 NormalCard cornerRadius=12dp
              }.width(36).height(36).borderRadius(this.cardRadius(12)).backgroundColor(this.rsetInnerBg)
                .onClick(() => this.toggleTopAction(item.id, !item.enabled))
              // 上游 ReorderableConfigList.kt:239-249 只有拖拽把手，没有上下箭头；
              // 拖动时整行抬升 4dp（:65-131），松手才落进草稿顺序。
              Stack({ alignContent: Alignment.Center }) {
                Image($r('app.media.reader_drag_handle')).width(20).height(20).fillColor(this.rsetTextTertiary)
              }.width(36).height(36).margin({ left: 4 })
                .hitTestBehavior(HitTestMode.Block)
                // distance 用 1vp：把手很窄，默认阈值在细长把手上经常量不到位移，
                // 拖动会整个被外层 Scroll 吃掉，表现为「怎么拖都不动」。
                .gesture(
                  PanGesture({ direction: PanDirection.Vertical, distance: 1 })
                    .onActionStart(() => {
                      this.topDragIndex = index;
                      this.topDragOffset = 0;
                    })
                    .onActionUpdate((event: GestureEvent) => {
                      const offset: number = event.offsetY;
                      while (offset - this.topDragOffset > BOTTOM_ACTION_ROW_HEIGHT / 2) {
                        if (!this.moveTopAction(this.topDragIndex, 1)) { break; }
                        this.topDragIndex = this.topDragIndex + 1;
                        this.topDragOffset = this.topDragOffset + BOTTOM_ACTION_ROW_HEIGHT;
                      }
                      while (offset - this.topDragOffset < -BOTTOM_ACTION_ROW_HEIGHT / 2) {
                        if (!this.moveTopAction(this.topDragIndex, -1)) { break; }
                        this.topDragIndex = this.topDragIndex - 1;
                        this.topDragOffset = this.topDragOffset - BOTTOM_ACTION_ROW_HEIGHT;
                      }
                    })
                    .onActionEnd(() => {
                      this.topDragIndex = -1;
                      this.topDragOffset = 0;
                    })
                )
            }.width('100%').padding({ left: 14, right: 14, top: 8, bottom: 8 })
              .backgroundColor(this.rsetCardBg).borderRadius(12).margin({ bottom: 8 })
              // 关闭态整行透明度 0.38（上游 ReorderableConfigList 关态口径）。
              .opacity(item.enabled ? 1 : 0.38)
              // 拖动中的行抬升 4dp，逐帧插值（上游 `ReorderableConfigList.kt:89`）。
              .dragLiftShadowRadius(this.topDragIndex === index ? 4 : 0)
              .animation({ duration: 120, curve: Curve.EaseOut })
          }, (item: ReaderBottomActionConfig) => item.id)
          }.width('100%').padding({ left: 14, right: 14, bottom: 12 })
        }.edgeEffect(EdgeEffect.None).width('100%').layoutWeight(1).scrollBar(BarState.Off)
      }
  }

  build() {
    if (this.embedded) {
      // 内嵌形态：底栏 Surface 已经提供了圆角、底色、模糊与高度上限，
      // 这里只输出 route 页内容（标题行由 ReaderPage 的 `readerMenuRoutePage` 画）。
      //
      // 子浮层（设置项详情 / 底部动作配置 / 顶部图标配置 / 高亮规则 / 取色器）必须一起挂：
      // 上游 `SystemMenuPage` / `ReadStyleSheet` 里它们都是独立的 `AppModalBottomSheet`，
      // 叠在页面之上；本地内嵌形态若只输出内容列，点「翻页动画」这类有详情面板的项会
      // 出现「状态置真但什么都不弹」的假死（r374 修）。
      // 顶层用 TopStart 对齐：内嵌形态的父级是 ReaderPage 的 Scroll（wrap-content），
      // 若这里用 Bottom 对齐，内容列会被整体拉到 Stack 底部、上面留一片空白（实测现象）。
      Stack({ alignContent: Alignment.TopStart }) {
        Column() {
          this.settingsContent(false)
        }.width('100%')
        if (this.bottomActionConfigVisible) {
          this.bottomActionConfigurationSheet()
        }
        if (this.topActionConfigVisible || this.floatingIconConfigVisible) {
          this.topActionConfigurationSheet()
        }
        if (this.detailSheetVisible) {
          this.detailSheet()
        }
        if (this.highlightRuleSheetVisible) {
          ReaderHighlightRuleSheet({
            rules: this.highlightRules,
            chapterLength: 0,
            onDismiss: () => this.highlightRuleSheetVisible = false,
            onSave: (rules: ReaderHighlightRule[]): Promise<ReaderHighlightRule[]> =>
              this.saveHighlightRulesFromSettings(rules)
          })
        }
        if (this.colorSheetVisible) {
          this.colorPickerSheet()
        }
      }.width('100%')
    } else if (this.asSheet) {
      Stack({ alignContent: this.selectedSettingsTab === 2 ? Alignment.Center : Alignment.Bottom }) {
        // 上游 scrim 平台默认；此遮罩是点击关闭类，统一 #66000000。
        Column().width('100%').height('100%').backgroundColor('#66000000').accessibilityLevel('no').onClick(() => this.onBack())
        Column() {
          this.settingsContent(true)
        }.width(this.settingsSheetWidth())
          // 批4：外壳高度纯内容驱动 + 80% 上限，对齐上游 AppModalBottomSheet.kt:134-137/165 的
          // heightIn(max=容器高*0.8)。切页过渡由内层 Swiper 的动画高度负责（对齐 ReadStyleSheet.kt:86
          // 的 HorizontalPager.pagerHeight(animatedHeight)），不在这里叠加。
          .constraintSize({ maxHeight: '80%' }).alignSelf(ItemAlign.Center)
          // 与内层同一口径（surfaceContainer）；圆角对齐上游 Shapes() extraLarge = 28。
          .backgroundColor(this.themeColorSurfaceTertiary).borderRadius(28)
          .margin({ left: 8, right: 8, bottom: this.selectedSettingsTab === 2 ? 0 : 16 })
          // 信息页在上游不是底部弹层，而是菜单内的路由页（ReadBookMenuBar.kt:660-668），
          // 所以它在本地居中显示、不贴底；-18 只是把居中位置往视觉中心再抬一点，
          // 让「抓手 + 标题 + 内容」的整体重心不偏下，不是历史遗留的乱写值。
          .offset({ x: 0, y: this.selectedSettingsTab === 2 ? -18 : 0 })
        if (this.bottomActionConfigVisible) {
          this.bottomActionConfigurationSheet()
        }
        if (this.topActionConfigVisible || this.floatingIconConfigVisible) {
          this.topActionConfigurationSheet()
        }
        if (this.detailSheetVisible) {
          this.detailSheet()
        }
        if (this.highlightRuleSheetVisible) {
          ReaderHighlightRuleSheet({
            rules: this.highlightRules,
            chapterLength: 0,
            onDismiss: () => this.highlightRuleSheetVisible = false,
            onSave: (rules: ReaderHighlightRule[]): Promise<ReaderHighlightRule[]> =>
              this.saveHighlightRulesFromSettings(rules)
          })
        }
        if (this.colorSheetVisible) {
          this.colorPickerSheet()
        }
      }.width('100%').height('100%')
    } else {
      // G-08：asSheet=false 且非 embedded = 应用级「阅读界面」页，走上游 ReadConfigScreen.kt 的
      // 单列三组 + 全尺寸族形态，不再是阅读页内的四页签 Tiny 形态。
      Stack({ alignContent: Alignment.Center }) {
        this.appReadConfigContent()
        if (this.bottomActionConfigVisible) {
          this.bottomActionConfigurationSheet()
        }
        if (this.topActionConfigVisible || this.floatingIconConfigVisible) {
          this.topActionConfigurationSheet()
        }
        if (this.detailSheetVisible) {
          this.detailSheet()
        }
        if (this.highlightRuleSheetVisible) {
          ReaderHighlightRuleSheet({
            rules: this.highlightRules,
            chapterLength: 0,
            onDismiss: () => this.highlightRuleSheetVisible = false,
            onSave: (rules: ReaderHighlightRule[]): Promise<ReaderHighlightRule[]> =>
              this.saveHighlightRulesFromSettings(rules)
          })
        }
        if (this.colorSheetVisible) {
          this.colorPickerSheet()
        }
      }.width('100%').height('100%')
    }
  }
}

@Component
struct BackgroundShareOption {
  // 颜色由主 struct 的 publishReaderSetColors() 广播：浮层形态保持深色，全屏形态跟随主题。
  @StorageProp('rsetAccent') rsetAccent: string = '#C6D3FF';
  @StorageProp('rsetTextPrimary') rsetTextPrimary: string = '#E5E6EB';
  @StorageProp('rsetSelectedBg') rsetSelectedBg: string = '#454B62';
  @StorageProp('rsetChipBg') rsetChipBg: string = '#15161B';
  @StorageProp('rsetTrack') rsetTrack: string = '#454751';
  @StorageProp('themeCardRadius') themeCardRadius: number = 16;
  @Prop selected: boolean = false;

  private cardRadius(perCardRadius: number): number {
    const snapshot = readCardStyleSnapshot();
    const resolved = resolveCardCornerRadius(snapshot, perCardRadius);
    // 无条件读 @StorageProp 建立响应式依赖：开关/滑块变化时 themeCardRadius 更新，
    // 本组件随之重渲染并重新读到最新快照（覆盖时用广播值，未覆盖时用上游 per-card 值）。
    const trigger: number = this.themeCardRadius;
    return snapshot.overrideBaseCardCornerRadius ? trigger : resolved;
  }

  build() {
    Column() {
      Image($r('app.media.menu_grid')).width(20).height(20).fillColor(this.rsetTextPrimary)
    }.width(40).height(56).justifyContent(FlexAlign.Center)
      .backgroundColor(this.selected ? this.rsetSelectedBg : this.rsetChipBg)
      // 上游 sheet/ThemeListContent.kt:611 主题网格卡 cornerRadius=8dp
      .borderRadius(this.cardRadius(8))
      .border({ width: this.selected ? 2 : 1, color: this.selected ? this.rsetAccent : this.rsetTrack })
  }
}

/** 样式行末尾的纯动作卡：「+」新增样式与「>」进主题列表，两者都不代表某个具体样式。 */
@Component
struct BackgroundStyleActionCard {
  // 颜色由主 struct 的 publishReaderSetColors() 广播：浮层形态保持深色，全屏形态跟随主题。
  @StorageProp('rsetTextPrimary') rsetTextPrimary: string = '#E5E6EB';
  @StorageProp('rsetChipBg') rsetChipBg: string = '#15161B';
  @StorageProp('rsetTrack') rsetTrack: string = '#454751';
  @Prop icon: Resource = $r('app.media.app_add');
  @Prop selected: boolean = false;

  build() {
    Column() {
      Image(this.icon).width(18).height(18).fillColor(this.rsetTextPrimary)
    }.width(40).height(56).justifyContent(FlexAlign.Center)
      .backgroundColor(this.rsetChipBg)
      .borderRadius(9)
      .border({ width: 1, color: this.rsetTrack })
  }
}

@Component
struct MenuSettingSlider {
  // 颜色由主 struct 的 publishReaderSetColors() 广播：浮层形态保持深色，全屏形态跟随主题。
  @StorageProp('rsetAccent') rsetAccent: string = '#C6D3FF';
  @StorageProp('rsetTextPrimary') rsetTextPrimary: string = '#E5E6EB';
  @StorageProp('rsetTextSecondary') rsetTextSecondary: string = '#D9DAE0';
  @StorageProp('rsetTextTertiary') rsetTextTertiary: string = '#AEB0B9';
  @StorageProp('rsetTrack') rsetTrack: string = '#454751';
  @StorageProp('rsetCardBg') rsetCardBg: string = '#202127';
  @StorageProp('rsetInnerBg') rsetInnerBg: string = '#292A31';
  @Prop title: string = '';
  @Prop value: number = 5;
  @Prop minValue: number = 1;
  @Prop maxValue: number = 8;
  @Prop stepValue: number = 1;
  /**
   * 折叠态第二行描述。上游 `SliderSettingItem.kt:48` 的 `description` 显示在标题下方
   * （`SettingItem.kt` 的 supportingContent），本地原来是滑杆下另起一行独立 Text，
   * 与上游「描述属于条目本身」的结构不一致。
   */
  @Prop description: string = '';
  /** 行首图标；undefined 不画（上游 `imageVector` 可空）。 */
  @Prop icon: Resource | undefined = undefined;
  onChange: (value: number) => void = (_value: number) => {};
  /** 折叠态默认收起，点整行才出滑杆（上游 TinySliderSettingItem 的 expanded）。 */
  @State expanded: boolean = false;

  /** 拖动中的预览值：不写设置，松手才落盘（上游 `TinySettingItems.kt:349-356` 同口径）。 */
  @State previewValue: number = 5;

  private clamp(v: number): number {
    return Math.max(this.minValue, Math.min(this.maxValue, Math.round(v)));
  }

  build() {
    // 上游 `TinySettingItems.kt` 的 `TinySliderSettingItem`：折叠态是一行
    // title + 尾部 `ValueStepper`（− 数值 ＋）；点整行展开才出 `AppSlider`，
    // 展开区底下还有「编辑 / 默认」两个按钮（`SliderSettingItem.kt:120-150` 的
    // `ConfirmDismissButtonsRow`）。本地原来是常驻滑杆，行高与交互都与上游不同。
    Column() {
      Row() {
        // 上游 `TinySettingItems.kt:145-153` 的行首图标位。
        if (this.icon !== undefined) {
          Image(this.icon).width(18).height(18).fillColor(this.rsetTextTertiary).margin({ right: 8 })
        }
        Column() {
          Text(this.title).fontSize(TITLE_SMALL_EMPHASIZED).fontColor(this.rsetTextPrimary)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          // 上游 `SettingItem.kt:118-142` 的 supportingContent：description 在标题下方，
          // 空串不占位。
          if (this.description.length > 0) {
            Text(this.description).fontSize(LABEL_SMALL).fontColor(this.rsetTextTertiary).margin({ top: 2 })
              .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          }
        }.alignItems(HorizontalAlign.Start).layoutWeight(1)
        // ValueStepper：− 数值 ＋
        Row() {
          Text('−').fontSize(BODY_LARGE).fontColor(this.rsetTextPrimary)
            .width(32).height(32).textAlign(TextAlign.Center)
            .backgroundColor(this.rsetInnerBg).borderRadius(8)
            .onClick(() => {
              const next: number = this.clamp(this.value - this.stepValue);
              if (next !== this.value) { this.onChange(next); }
            })
          Text(`${this.value}`).fontSize(LABEL_MEDIUM_EMPHASIZED).fontColor(this.rsetTextPrimary)
            .width(34).textAlign(TextAlign.Center)
          Text('＋').fontSize(BODY_LARGE).fontColor(this.rsetTextPrimary)
            .width(32).height(32).textAlign(TextAlign.Center)
            .backgroundColor(this.rsetInnerBg).borderRadius(8)
            .onClick(() => {
              const next: number = this.clamp(this.value + this.stepValue);
              if (next !== this.value) { this.onChange(next); }
            })
        }.alignItems(VerticalAlign.Center)
      }.width('100%').constraintSize({ minHeight: 56 })
        .padding({ left: 12, right: 12, top: 8, bottom: 8 })
        .onClick(() => {
          if (!this.expanded) { this.previewValue = this.value; }
          this.expanded = !this.expanded;
        })

      if (this.expanded) {
        Column() {
          Slider({ value: this.previewValue, min: this.minValue, max: this.maxValue, step: this.stepValue,
            style: SliderStyle.InSet })
            .width('100%').selectedColor(this.rsetAccent).trackColor(this.rsetTrack).blockColor(this.rsetAccent)
            .showSteps(true).stepColor(this.rsetAccent).stepSize(3)
            // 拖动期把「滑块正在拖」广播到 AppStorage，阅读页据此把顶栏/底栏压到 30% 以下，
            // 让用户能看见背后正文的实时变化（上游 `LocalSliderDragState` 同口径）。
            .onTouch((event: TouchEvent) => {
              if (event.type === TouchType.Down) {
                AppStorage.setOrCreate(READER_MENU_SLIDER_DRAGGING, true);
              } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
                AppStorage.setOrCreate(READER_MENU_SLIDER_DRAGGING, false);
              }
            })
            // 拖动中只更新预览，松手才写设置：拖动中每帧写设置会与 value 回流打架、滑块来回跳
            // （`TinySettingItems.kt:340-348` 注释同口径）。
            .onChange((value: number, mode: SliderChangeMode) => {
              if (mode === SliderChangeMode.Moving || mode === SliderChangeMode.Click) {
                this.previewValue = this.clamp(value);
              } else if (mode === SliderChangeMode.End) {
                const next: number = this.clamp(value);
                this.previewValue = next;
                if (next !== this.value) { this.onChange(next); }
              }
            })
          Row() {
            Text('默认').fontSize(LABEL_MEDIUM_EMPHASIZED).fontColor(this.rsetAccent)
              .padding({ left: 14, right: 14, top: 6, bottom: 6 })
              .borderRadius(16).backgroundColor(this.rsetInnerBg)
              .onClick(() => {
                this.previewValue = this.minValue;
                if (this.minValue !== this.value) { this.onChange(this.minValue); }
              })
          }.width('100%').justifyContent(FlexAlign.End).margin({ top: 4 })
        }.width('100%').padding({ left: 12, right: 12, bottom: 12 })
      }
    }.width('100%').backgroundColor(this.rsetCardBg).borderRadius(12)
      .onAppear(() => { this.previewValue = this.value; })
  }
}

@Component
struct MenuSettingSwitch {
  // 颜色由主 struct 的 publishReaderSetColors() 广播：浮层形态保持深色，全屏形态跟随主题。
  @StorageProp('rsetTextPrimary') rsetTextPrimary: string = '#E5E6EB';
  @StorageProp('rsetTextTertiary') rsetTextTertiary: string = '#AEB0B9';
  @StorageProp('rsetCardBg') rsetCardBg: string = '#202127';
  @Prop title: string = '';
  @Prop detail: string = '';
  @Prop checked: boolean = false;
  /** 行首图标；undefined 不画（上游 imageVector 可空）。 */
  @Prop icon: Resource | undefined = undefined;
  onChange: (enabled: boolean) => void = (_enabled: boolean) => {};

  build() {
    // 上游 `SwitchSettingItem.kt:20` 的 Material 分支把 onClick 挂在整个 SettingItem 上
    // （`semanticRole = Role.Switch`），开关本体只是 `trailingContent` 的展示件——点标题、
    // 点空白、点开关任意位置都切换。所以这里整行可点，UiSwitchControl 传 `interactive: false`
    // 只做展示；否则内层 onClick 会先消费点击、外层收不到（`UiSwitchControl.ets:246-248` 注释）。
    Row() {
      // 上游 `TinySettingItems.kt:145-153`：imageVector 非空时行首画 18dp 图标
      //（tint onSurfaceVariant），本地由调用方传 Resource。
      if (this.icon !== undefined) {
        Image(this.icon).width(18).height(18).fillColor(this.rsetTextTertiary).margin({ right: 8 })
      }
      Column() {
        Text(this.title).fontSize(LABEL_MEDIUM).fontColor(this.rsetTextPrimary)
        // 上游 `SettingItem.kt` 的 supportingContent 只在 description 非空时渲染，
        // 空串不占位（本地原来 detail 为空也画一个空 Text + 4vp 上边距）。
        if (this.detail.length > 0) {
          Text(this.detail).fontSize(LABEL_SMALL).fontColor(this.rsetTextTertiary).margin({ top: 4 })
        }
      }.alignItems(HorizontalAlign.Start).layoutWeight(1)
      UiSwitchControl({
        checked: this.checked,
        interactive: false,
        onChange: (enabled: boolean) => this.onChange(enabled)
      })
    }.width('100%').padding(12).backgroundColor(this.rsetCardBg).borderRadius(12)
      .onClick(() => this.onChange(!this.checked))
  }
}

/**
 * 颜色设置行，对齐上游 `ui/widget/components/settingItem/TinySettingItems.kt:439 TinyColorSettingItem`：
 * 一行「标题 + 尾部色块按钮」，点按钮弹取色面板（上游是 `ColorPickerSheet.kt:51`，本地等价物 UiColorSheet）。
 * 色块几何照上游私有 `TinyColorSwatch`：28dp 圆；`color == 0`（本地空串）时描边 + 中央「A」。
 * 本地原来是把一整行色块铺在面板里（自造的色板行），上游没有这种形态。
 */
@Component
struct MenuSettingPalette {
  // 颜色由主 struct 的 publishReaderSetColors() 广播：浮层形态保持深色，全屏形态跟随主题。
  @StorageProp('rsetTextPrimary') rsetTextPrimary: string = '#E5E6EB';
  @StorageProp('rsetTextTertiary') rsetTextTertiary: string = '#AEB0B9';
  @StorageProp('rsetCardBg') rsetCardBg: string = '#202127';
  @Prop title: string = '';
  @Prop selectedColor: string = '';
  /** 行首图标；undefined 不画（上游 `imageVector` 可空）。 */
  @Prop icon: Resource | undefined = undefined;
  onPick: () => void = () => {};

  build() {
    Row() {
      // 上游 `TinySettingItems.kt:145-153` 的行首图标位（`TinyColorSettingItem` 传 Palette）。
      if (this.icon !== undefined) {
        Image(this.icon).width(18).height(18).fillColor(this.rsetTextTertiary).margin({ right: 8 })
      }
      Text(this.title).fontSize(LABEL_MEDIUM).fontColor(this.rsetTextPrimary).layoutWeight(1)
      Stack({ alignContent: Alignment.Center }) {
        Circle().width(28).height(28)
          .fill(this.selectedColor.length > 0 ? this.selectedColor : Color.Transparent)
          .stroke(this.selectedColor.length > 0 ? Color.Transparent : this.rsetTextTertiary)
          .strokeWidth(1.5)
        if (this.selectedColor.length === 0) {
          Text('A').fontSize(LABEL_MEDIUM).fontColor(this.rsetTextTertiary)
        }
      }.width(32).height(32).onClick(() => this.onPick())
    }.width('100%').padding(12).backgroundColor(this.rsetCardBg).borderRadius(12)
  }
}

@Component
struct MenuSettingSection {
  // 颜色由主 struct 的 publishReaderSetColors() 广播：浮层形态保持深色，全屏形态跟随主题。
  @StorageProp('rsetTextPrimary') rsetTextPrimary: string = '#E5E6EB';
  @Prop title: string = '';

  build() {
    // 上游 `ui/widget/components/SectionTitle.kt:14-25`：
    // `Text(style = labelMediumEmphasized, modifier = fillMaxWidth().padding(vertical = 8.dp),
    // textAlign = TextAlign.Center)`。字号 13sp Medium（`LegadoTheme.kt:111`），
    // 颜色不传 → 继承 MaterialTheme 的 contentColor = onSurface（本地 rsetTextPrimary），
    // 不是强调色；本地原来用 rsetAccent + 左对齐 + 4/10/4 内边距，三处都与上游不同。
    Text(this.title).fontSize(LABEL_MEDIUM_EMPHASIZED).fontColor(this.rsetTextPrimary).width('100%')
      .textAlign(TextAlign.Center).padding({ top: 8, bottom: 8 })
  }
}

@Component
struct MenuSettingSegments {
  // 颜色由主 struct 的 publishReaderSetColors() 广播：浮层形态保持深色，全屏形态跟随主题。
  @StorageProp('rsetTextPrimary') rsetTextPrimary: string = '#E5E6EB';
  @StorageProp('rsetTextSecondary') rsetTextSecondary: string = '#D9DAE0';
  @StorageProp('rsetInnerBg') rsetInnerBg: string = '#292A31';
  @StorageProp('rsetTextTertiary') rsetTextTertiary: string = '#AEB0B9';
  @StorageProp('rsetCardBg') rsetCardBg: string = '#202127';
  @Prop title: string = '';
  @Prop choices: string[] = [];
  @Prop selectedIndex: number = 0;
  onSelect: (index: number) => void = (_index: number) => {};
  /** 菜单开闭，驱动右侧箭头旋转（bindPopup 的 onStateChange 与整行点击都写它）。 */
  @State menuVisible: boolean = false;

  /** choices → 面板条目：菜单显示文案，key 是下标，当前值带勾。 */
  private menuItems(): UiMenuItem[] {
    const result: UiMenuItem[] = [];
    for (let i = 0; i < this.choices.length; i++) {
      result.push({ key: `${i}`, title: this.choices[i], selected: i === this.selectedIndex });
    }
    return result;
  }

  @Builder
  OptionMenu() {
    UiMenuPanel({
      items: this.menuItems(),
      panelWidth: DROPDOWN_MENU_WIDTH,
      onSelect: (key: string) => {
        this.menuVisible = false;
        const index: number = Number(key);
        if (!Number.isNaN(index)) { this.onSelect(index); }
      }
    })
  }

  build() {
    // 上游 `TinySettingItems.kt` 的 `TinyDropdownSettingItem`：
    // 行 = title + 尾部 `TextCard(cornerRadius = 8.dp, horizontalPadding = 8.dp,
    // verticalPadding = 4.dp, text = currentEntry, backgroundColor = surfaceContainerHigh)`
    // + `RoundDropdownMenu`（点整行弹菜单，选中项 `AppIcon(Check, 18.dp)`）。
    // 本地原来点整行只回传当前下标、由调用方另开详情面板，不是下拉——这里补成真下拉。
    Row() {
      Text(this.title).fontSize(TITLE_SMALL_EMPHASIZED).fontColor(this.rsetTextPrimary)
        .layoutWeight(1).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      Text(this.choices[this.selectedIndex] ?? this.choices[0] ?? '')
        .fontSize(LABEL_MEDIUM_EMPHASIZED).fontColor(this.rsetTextPrimary).maxLines(1)
        .padding({ left: 8, right: 8, top: 4, bottom: 4 })
        .backgroundColor(this.rsetInnerBg).borderRadius(8)
      AppGlyph({ name: 'profileExpandMore', glyphSize: 20, tint: this.rsetTextTertiary })
        .rotate({ angle: this.menuVisible ? 180 : 0 })
        .animation({ curve: curves.springMotion(0.35, 0.9) })
        .margin({ left: 4 })
    }.width('100%').constraintSize({ minHeight: 56 })
      .padding({ left: 12, right: 12, top: 8, bottom: 8 })
      .backgroundColor(this.rsetCardBg).borderRadius(12)
      .onClick(() => { this.menuVisible = !this.menuVisible; })
      // 整行合并成一个无障碍节点：上游 `SettingItem.kt:84` 的 `.semantics(mergeDescendants = true)`。
      .accessibilityGroup(true)
      .bindPopup(this.menuVisible, {
        builder: this.OptionMenu,
        placement: Placement.Bottom,
        popupColor: '#00000000',
        enableArrow: false,
        autoCancel: true,
        width: DROPDOWN_MENU_WIDTH,
        onStateChange: (event: PopupStateChangeParam) => { this.menuVisible = event.isVisible; }
      })
  }
}

@Component
struct MenuSettingColor {
  // 批3：日色未设置时的占位块改走 rsetChipBgAlt。
  @StorageProp('rsetChipBgAlt') rsetChipBgAlt: string = '#1E1F25';
  // 颜色由主 struct 的 publishReaderSetColors() 广播：浮层形态保持深色，全屏形态跟随主题。
  @StorageProp('rsetTextPrimary') rsetTextPrimary: string = '#E5E6EB';
  @StorageProp('rsetTextTertiary') rsetTextTertiary: string = '#AEB0B9';
  @StorageProp('rsetTrack') rsetTrack: string = '#454751';
  @StorageProp('rsetCardBg') rsetCardBg: string = '#202127';
  @Prop title: string = '';
  @Prop detail: string = '';
  /** 日间色；空串表示上游「0 = 未设置」，knob 上画加号。 */
  @Prop dayColor: string = '';
  /** 夜间色；空串同上。 */
  @Prop nightColor: string = '';
  /** pill 当前朝向的初值；上游 `TinyColorModeSettingItem` 取 `LegadoTheme.isDark`，本地由调用方传当前日夜。 */
  @Prop readerNightMode: boolean = true;
  /** 点 knob（色块本体）时触发，上游是 `onClickColor(isNightMode)`。 */
  onColorTap: () => void = () => {};
  @State isNightMode: boolean = true;

  aboutToAppear(): void {
    this.isNightMode = this.readerNightMode;
  }

  private currentColor(): string {
    return this.isNightMode ? this.nightColor : this.dayColor;
  }

  build() {
    Row() {
      Column() {
        Text(this.title).fontSize(LABEL_MEDIUM).fontColor(this.rsetTextPrimary)
        Text(this.detail).fontSize(LABEL_SMALL).fontColor(this.rsetTextTertiary).margin({ top: 4 })
      }.alignItems(HorizontalAlign.Start).layoutWeight(1)
      // 上游 `TinySettingItems.kt:511-600 ColorModePill`：60×32 pill，底色 surfaceContainerHigh
      //（本地 rsetChipBgAlt），内左右两枚 16dp 日夜图标（当前朝向那枚用 onSurface、另一枚
      // onSurfaceVariant），24dp 圆 knob 左右各留 4dp 内边距并随朝向平移 200ms，
      // knob 显示当前朝向的颜色，未设置（0）时画加号。pill 本身点击切朝向，knob 点击进选色。
      Stack({ alignContent: Alignment.Start }) {
        Row() {
          AppGlyph({
            name: 'dark_mode', glyphSize: 16,
            tint: this.isNightMode ? this.rsetTextPrimary : this.rsetTextTertiary
          })
          AppGlyph({
            name: 'light_mode', glyphSize: 16,
            tint: this.isNightMode ? this.rsetTextTertiary : this.rsetTextPrimary
          })
        }.width('100%').height('100%').justifyContent(FlexAlign.SpaceAround).alignItems(VerticalAlign.Center)
        Stack({ alignContent: Alignment.Center }) {
          if (this.currentColor().length === 0) {
            AppGlyph({ name: 'add', glyphSize: 16, tint: this.rsetTextTertiary })
          }
        }
        .width(24).height(24).borderRadius(12)
        .backgroundColor(this.currentColor().length > 0 ? this.currentColor() : this.rsetChipBgAlt)
        .border({ width: this.currentColor().length > 0 ? 0 : 1, color: this.rsetTrack })
        .margin({ left: 4 })
        .offset({ x: this.isNightMode ? 28 : 0, y: 0 })
        .animation({ duration: 200, curve: Curve.EaseInOut })
        .onClick(() => this.onColorTap())
      }
      .width(60).height(32).borderRadius(16)
      .backgroundColor(this.rsetChipBgAlt)
      .clip(true)
      .onClick(() => { this.isNightMode = !this.isNightMode; })
    }.width('100%').padding(12).backgroundColor(this.rsetCardBg).borderRadius(12)
  }
}

@Component
struct MenuSettingOption {
  // 颜色由主 struct 的 publishReaderSetColors() 广播：浮层形态保持深色，全屏形态跟随主题。
  @StorageProp('rsetTextPrimary') rsetTextPrimary: string = '#E5E6EB';
  @StorageProp('rsetTextTertiary') rsetTextTertiary: string = '#AEB0B9';
  @StorageProp('rsetAccent') rsetAccent: string = '#C6D3FF';
  @StorageProp('rsetCardBg') rsetCardBg: string = '#202127';
  @Prop title: string = '';
  @Prop detail: string = '';
  /** 行首图标；undefined 不画（上游 `imageVector` 可空）。 */
  @Prop icon: Resource | undefined = undefined;
  /**
   * 候选值；非空时按上游 `ListSettingItem.kt:19 DropdownListSettingItem` 渲染——
   * 标题 + 描述 + 当前值三段（当前值取 `primary` 色），点整行弹 `RoundDropdownMenu`，
   * 选中项带勾。空数组时按上游 `ClickableSettingItem.kt` 渲染——尾部一枚右箭头。
   */
  @Prop choices: string[] = [];
  /** 当前选中下标；-1 表示无选中（下拉形态下当前值留空）。 */
  @Prop selectedIndex: number = -1;
  onSelectChoice: (index: number) => void = (_index: number) => {};
  /**
   * 非下拉形态（choices 为空）的整行点击回调。
   *
   * 上游 `TinySettingItems.kt:409-437` 的 `TinyClickableSettingItem` 整行只有一个 onClick；
   * 本地此前把点击写在调用方外层 `.onClick(...)` 上，但内层 Row 的 onClick 会消费事件
   * （ArkUI 子组件 onClick 不冒泡到父级链式修饰符），choices 为空时外层回调永不触发。
   * 这里把回调收进组件，由内层统一分派：有 choices 弹下拉，无 choices 调 onRowClick。
   */
  onRowClick: () => void = () => {};
  @State menuVisible: boolean = false;

  private currentEntry(): string {
    if (this.selectedIndex >= 0 && this.selectedIndex < this.choices.length) {
      return this.choices[this.selectedIndex];
    }
    return '';
  }

  private menuItems(): UiMenuItem[] {
    return this.choices.map((choice: string, index: number): UiMenuItem => {
      return { key: `${index}`, title: choice, selected: index === this.selectedIndex };
    });
  }

  @Builder
  OptionMenu() {
    UiMenuPanel({
      items: this.menuItems(),
      panelWidth: DROPDOWN_MENU_WIDTH,
      onSelect: (key: string) => {
        this.menuVisible = false;
        const index = Number(key);
        if (!Number.isNaN(index)) {
          this.onSelectChoice(index);
        }
      }
    })
  }

  build() {
    Row() {
      // 上游 `TinySettingItems.kt:145-153` 的行首图标位。
      if (this.icon !== undefined) {
        Image(this.icon).width(18).height(18).fillColor(this.rsetTextTertiary).margin({ right: 8 })
      }
      Column() {
        Text(this.title).fontSize(LABEL_MEDIUM).fontColor(this.rsetTextPrimary)
        // 上游 `SettingItem.kt:118-142` 的 supportingContent：描述在上（bodySmallEmphasized、
        // onSurface 0.7 透明），当前值在下（labelMediumEmphasized、primary 色），两行间距 2dp。
        if (this.detail.length > 0) {
          Text(this.detail).fontSize(BODY_SMALL_EMPHASIZED).fontWeight(FontWeight.Medium)
            .fontColor(this.rsetTextTertiary).margin({ top: 2 })
        }
        if (this.choices.length > 0) {
          Text(this.currentEntry()).fontSize(LABEL_MEDIUM_EMPHASIZED).fontWeight(FontWeight.Medium)
            .fontColor(this.rsetAccent).margin({ top: 2 })
        }
      }.alignItems(HorizontalAlign.Start).layoutWeight(1)
      if (this.choices.length === 0) {
        // 上游 `ClickableSettingItem.kt` 的默认 trailingContent 就是 ChevronRight。
        Text('›').fontSize(HEADLINE_SMALL).fontColor(this.rsetTextTertiary)
      } else {
        AppGlyph({ name: 'profileExpandMore', glyphSize: 20, tint: this.rsetTextTertiary })
          .rotate({ angle: this.menuVisible ? 180 : 0 })
          .animation({ curve: curves.springMotion(0.35, 0.9) })
          .margin({ left: 8 })
      }
    }
    .width('100%').padding(12).backgroundColor(this.rsetCardBg).borderRadius(12)
    .onClick(() => {
      if (this.choices.length > 0) {
        this.menuVisible = !this.menuVisible;
      } else {
        this.onRowClick();
      }
    })
    .accessibilityGroup(true)
    .bindPopup(this.menuVisible, {
      builder: this.OptionMenu,
      placement: Placement.Bottom,
      popupColor: '#00000000',
      enableArrow: false,
      autoCancel: true,
      width: DROPDOWN_MENU_WIDTH,
      onStateChange: (event: PopupStateChangeParam) => {
        this.menuVisible = event.isVisible;
      }
    })
  }
}

@Component
struct BackgroundOption {
  // 批3：选中勾图标（画在 rsetAccent 底上）改走 onPrimary，默认值取草野夜档真值。
  @StorageProp('themeColorOnPrimary') themeColorOnPrimary: string = '#1F3701';
  // 颜色由主 struct 的 publishReaderSetColors() 广播：浮层形态保持深色，全屏形态跟随主题。
  @StorageProp('rsetAccent') rsetAccent: string = '#C6D3FF';
  @StorageProp('rsetTrack') rsetTrack: string = '#454751';
  @Prop label: string = '';
  @Prop color: string = '#000000';
  @Prop textColor: string = '#ff0b0b0b';
  @Prop selected: boolean = false;

  build() {
    // 选中态对齐上游 `StyleCard`（GlobalThemePage.kt:540-560）：不是卡片下方挂个勾，
    // 而是底部一条满宽横带，勾画在横带里。横带用 secondaryContainer 色、勾用 onSecondaryContainer。
    Column() {
      Stack({ alignContent: Alignment.Center }) {
        Text(this.label).fontSize(LABEL_SMALL).maxLines(2).textAlign(TextAlign.Center)
          .fontColor(this.textColor)
          .padding({ left: 2, right: 2 })
      }.width('100%').layoutWeight(1)
      if (this.selected) {
        Column() {
          Image($r('app.media.app_check')).width(10).height(10).fillColor(this.themeColorOnPrimary)
        }.width('100%').height(12).justifyContent(FlexAlign.Center)
          .backgroundColor(this.rsetAccent)
      }
    }.width(44).height(56).justifyContent(FlexAlign.Center).backgroundColor(this.color)
      .borderRadius(11).clip(true)
      .border({ width: this.selected ? 2 : 1, color: this.selected ? this.rsetAccent : this.rsetTrack })
  }
}

/**
 * 统一页签行。对齐上游 `ui/widget/components/tabRow/CardTabRow.kt`：
 * `:72-79` 外层 `Row(fillMaxWidth, spacedBy(8.dp))`；
 * `:80-113` 每项底色 `selected ? secondaryContainer : surfaceContainerLow`（未选中也有底色，不是透明）、
 * 圆角 12dp、非滚动模式 `Modifier.weight(1f)`；
 * `:115-121` 内层 `padding(horizontal = 8.dp, vertical = 8.dp)`；
 * `:122-140` 文字 `labelMediumEmphasized` = 13sp（`ui/theme/Typography.kt:37`）、选中 Bold、未选 Normal。
 * 本地原本三套自绘页签行（字号 10/11/11、圆角 15/15/14、间距各异），收敛成这一个组件。
 */
@Component
struct ReaderTabRow {
  @Prop titles: string[] = [];
  @Prop selectedIndex: number = 0;
  // 右侧方形附加钮（上游 CardTabRow 的 tabEndContent，信息页「页边距」入口用到）。
  @Prop trailingIcon: Resource | undefined = undefined;
  onSelect: (index: number) => void = () => {};
  onTrailing: () => void = () => {};
  // 颜色由主 struct 的 publishReaderSetColors() 广播：浮层形态保持深色，全屏形态跟随主题。
  @StorageProp('rsetSelectedBg') rsetSelectedBg: string = '#454B62';
  @StorageProp('rsetSelectedText') rsetSelectedText: string = '#ECECF0';
  @StorageProp('rsetChipBgAlt') rsetChipBgAlt: string = '#1E1F25';
  @StorageProp('rsetTextTertiary') rsetTextTertiary: string = '#AEB0B9';
  @StorageProp('rsetTextPrimary') rsetTextPrimary: string = '#E5E6EB';

  build() {
    Row({ space: 8 }) {
      ForEach(this.titles, (title: string, index: number) => {
        Text(title)
          .fontSize(LABEL_MEDIUM)
          .fontWeight(index === this.selectedIndex ? FontWeight.Bold : FontWeight.Medium)
          .fontColor(index === this.selectedIndex ? this.rsetSelectedText : this.rsetTextTertiary)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .textAlign(TextAlign.Center)
          .layoutWeight(1)
          .padding({ left: 8, right: 8, top: 8, bottom: 8 })
          .backgroundColor(index === this.selectedIndex ? this.rsetSelectedBg : this.rsetChipBgAlt)
          .borderRadius(12)
          // ArkUI 的 .animation() 只在属性变化时生效，首次挂载直接落终值，
          // 与上游 CardTabRow.kt:63-70「首次 snap、换选中才 tween(200)」语义相同，不需要额外判首次。
          .animation({ duration: 200, curve: Curve.EaseOut })
          .onClick(() => this.onSelect(index))
      }, (title: string, index: number) => index.toString() + '-' + title)

      if (this.trailingIcon !== undefined) {
        Stack({ alignContent: Alignment.Center }) {
          Image(this.trailingIcon).width(18).height(18).fillColor(this.rsetTextPrimary)
        }
        .width(36).height(36).borderRadius(12)
        .backgroundColor(this.rsetChipBgAlt)
        .onClick(() => this.onTrailing())
        // 上游取 TypographyPage.kt:190 padding（页眉页脚行的边距键）
        .accessibilityText(Strings.get('padding'))
      }
    }
    .width('100%')
  }
}
