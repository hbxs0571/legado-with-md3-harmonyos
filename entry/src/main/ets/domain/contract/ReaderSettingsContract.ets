/**
 * 阅读设置页（`pages/ReaderSettingsPage.ets`）的状态与意图契约。
 *
 * 由脚本生成，勿手改：
 *  - `tmp/_rsp_scan.py` + `tmp/_rsp_cb_scan.py` 从页面现有 `@Prop` / 回调声明采集；
 *  - `tmp/_gen_rsp_contract.py` 生成状态接口与默认值；
 *  - `tmp/_gen_rsp_intent.py` 生成 Intent 枚举与工厂；
 *  - `tmp/_build_rsp_contract.py`（本脚本）合成整份文件。
 *
 * 与上游 `ui/config/readConfig/ReadConfigContract.kt` 的关系：上游把阅读设置拆成
 * `ReadConfigUiState`（47 字段，只管 `ReadSettings`）与 `ReadBookStyleConfig`（样式/
 * 排版/页眉页脚，由 `ReadBookViewModel` 持有）两块；本地 `ReaderSettingsPage` 把两者
 * 合并在一个页面里，所以本契约是「阅读设置页」整页的快照，字段比上游 `ReadConfigUiState`
 * 多。其中属于 `ReadSettings` 的那部分，写入路径仍走 `viewmodel/ReadConfigViewModel.ets`
 * （对齐上游 `ReadConfigViewModel.kt` 的 50 支 Intent）；属于样式/排版的那部分，写入
 * 路径是 `pages/Index.ets` 既有的 `setReader*` 方法。
 *
 * 三个 `@Prop` 保留在页面自身、不进本接口（它们是页面形态参数，不是业务状态）：
 *  - `asSheet`：作为 sheet 弹出还是整页；
 *  - `embedded`：是否嵌在宿主里（影响返回按钮与高度）；
 *  - `openBottomActionConfigOnAppear`：进页即展开底部动作配置。
 * 另外 `onBack` 也不进 Intent：四个挂载点各传不同的返回实现（设置栈/资料栈/阅读菜单）。
 */

import {
  ReaderBottomActionConfig, ReaderInfoSettings, DEFAULT_READER_INFO_SETTINGS,
  ReaderPaddingSettings, DEFAULT_READER_PADDING_SETTINGS,
  ReaderBackgroundStyle, READER_BACKGROUND_STYLES,
  READER_LOCAL_BOTTOM_ACTION_DEFAULTS, READER_LOCAL_TOP_ACTION_DEFAULTS,
  READER_CLICK_REGION_DEFAULTS
} from '../../data/repository/ReaderSettingsRepository';

/**
 * 阅读设置页状态契约。
 *
 * 上游没有一份「阅读设置页 = 一个 UiState」的对应物：这一页在本地上游合并了四块来源
 * （`ui/config/readConfig/ReadConfigContract.kt` 的 ReadSettings、`ui/book/read/
 * ReadBookContract.kt:424-434` 的 EyeProtectionUiState、`ReadBookStyleConfig` 的样式
 * 与排版、`ReaderInfoSettings`/`ReaderPaddingSettings` 的页眉页脚与内边距）。
 * 因此本文件的字段表不是从某个上游 UiState 抄来的，而是**逐一照抄
 * `pages/ReaderSettingsPage.ets` 现有的 @Prop 声明**（名称、类型、默认值三项全等），
 * 目的是让页面从 165 个散落 @Prop 收敛成 1 个 state 入参时，
 * 每一项取值语义零变化。
 *
 * 字段归属（分派依据，见 `viewmodel/ReaderSettingsViewModel.ets` 的注释）：
 *  - 约 40 项属于上游 `ReadSettings`（走 ReadSettingsGateway，写 readConfig）；
 *  - 6 项护眼属于 `ThemeSettings`（走 ThemeSettingsGateway）；
 *  - 其余约 115 项属于 `ReadBookStyleConfig` / 页眉页脚 / 内边距
 *    （走 `data/ReaderSettingsRepository`，本地同一个类已同时承载这三类）。
 *
 * 四个形态参数（`asSheet`/`embedded`/`openBottomActionConfigOnAppear`/`onBack`）
 * 不是业务状态，仍作为页面自己的 @Prop。
 */


/** 阅读设置页的业务状态。字段与 `pages/ReaderSettingsPage.ets` 的 @Prop 一一对应。 */
export interface ReaderSettingsUiState {
  fontSize: number;
  paragraphSpacing: number;
  lineSpacing: number;
  letterSpacing: number;
  paragraphIndent: string;
  textFont: string;
  titleFont: string;
  systemTypefaces: number;
  textItalic: boolean;
  textBold: number;
  textShadow: boolean;
  shadowRadius: number;
  shadowDx: number;
  shadowDy: number;
  textShadowColor: string;
  textShadowColorN: string;
  underline: boolean;
  dottedLine: boolean;
  underlineColor: string;
  underlineColorNight: string;
  underlineHeight: number;
  underlinePadding: number;
  underlineExtend: boolean;
  useUnderline: boolean;
  readUrlInBrowser: boolean;
  useNewTocSheet: boolean;
  optimizeRender: boolean;
  dottedBase: number;
  dottedRatio: number;
  textFullJustify: boolean;
  textBottomJustify: boolean;
  paperIndex: number;
  backgroundStyles: ReaderBackgroundStyle[];
  shareLayout: boolean;
  readerNightMode: boolean;
  eyeProtectionActive: boolean;
  eyeProtectionEnabled: boolean;
  eyeProtectionAutoNight: boolean;
  eyeProtectionSchedule: boolean;
  eyeProtectionIntensity: number;
  eyeProtectionStartTime: string;
  eyeProtectionEndTime: string;
  showBottomActionText: boolean;
  bottomIconStyle: number;
  bottomItemsPerRow: number;
  bottomRowCount: number;
  bottomActions: ReaderBottomActionConfig[];
  topActions: ReaderBottomActionConfig[];
  progressBehavior: string;
  readSliderMode: string;
  pageTouchSlop: number;
  screenOrientation: string;
  keepLight: string;
  volumeKeyPage: boolean;
  volumeKeyPageOnPlay: boolean;
  keyPageOnLongPress: boolean;
  noAnimScrollPage: boolean;
  prevKeys: string;
  nextKeys: string;
  mouseWheelPage: boolean;
  readingAnchorEnabled: boolean;
  readAloudDetachReminderEnabled: boolean;
  swipeToAddBookmark: boolean;
  bookmarkBadgeSize: number;
  bookmarkBadgeImage: string;
  selectText: boolean;
  sliderVibrator: boolean;
  selectVibrator: boolean;
  chineseConverterType: number;
  textColor: string;
  textColorNight: string;
  textAccentColor: string;
  textAccentColorNight: string;
  bgStr: string;
  bgStrNight: string;
  bgType: number;
  bgTypeNight: number;
  bgAlpha: number;
  darkStatusIcon: boolean;
  darkStatusIconNight: boolean;
  titleMode: number;
  titleSize: number;
  titleSizeRelative: boolean;
  titleTopSpacing: number;
  titleBottomSpacing: number;
  titleColor: string;
  titleColorNight: string;
  titleBold: number;
  titleLineSpacingExtra: number;
  titleLineSpacingSub: number;
  titleSegType: number;
  titleSegScaling: number;
  titleSegDistance: number;
  titleSegFlag: string;
  removeRepeatedTitle: boolean;
  expandTextMenu: boolean;
  showSelectMenuIcon: boolean;
  doubleHorizontalPage: string;
  autoSuggestDayNight: boolean;
  disableReturnKey: boolean;
  autoChangeSource: boolean;
  defaultSourceChangeAll: boolean;
  readBrightness: number;
  showBrightnessView: string;
  brightnessVwPos: string;
  brightnessAuto: boolean;
  readBodyToLh: boolean;
  useZhLayout: boolean;
  paddingDisplayCutouts: boolean;
  adaptSpecialStyle: boolean;
  readMenuBottomCornerRadius: number;
  readMenuFloatingBottomBar: boolean;
  readMenuBottomBarBlurMode: number;
  readMenuBottomBarBlurStyle: number;
  readMenuBottomBarLiquidGlassButtons: boolean;
  readMenuBlurAlpha: number;
  readMenuTopBarTitleCapsule: boolean;
  titleBarMode: string;
  titleBarCompact: boolean;
  titleBarIconStyle: number;
  readMenuTopBarBlurMode: number;
  readMenuTopBarBlurStyle: number;
  readMenuTopBarLiquidGlassButtons: boolean;
  readMenuTopBarMergeButtons: boolean;
  readBarStyle: number;
  readMenuPaletteStyle: string;
  readMenuColorMode: number;
  readMenuBgColor: string;
  readMenuBgColorNight: string;
  readMenuContainerColor: string;
  readMenuContainerColorNight: string;
  readMenuAccentColor: string;
  readMenuAccentColorNight: string;
  readMenuBorderWidth: number;
  readMenuBorderColor: string;
  readMenuBorderColorNight: string;
  readMenuBlurRadius: number;
  readMenuTextColor: string;
  readMenuTextColorNight: string;
  readMenuBlurColor: string;
  readMenuBlurColorNight: string;
  showTitleBarIcons: boolean;
  titleBarIconPosition: number;
  readMenuFloatingIconLiquidGlass: boolean;
  floatingIcons: ReaderBottomActionConfig[];
  titleBarCustomIcons: string;
  readMenuCustomIcons: string;
  showMenuIcon: boolean;
  showReadTitleAddition: boolean;
  menuAlpha: number;
  textSelectMenuConfig: string;
  maxLengthWithNoToc: number;
  clickImageBehavior: string;
  clickRegionActions: string[];
  hideStatusBar: boolean;
  hideNavigationBar: boolean;
  infoSettings: ReaderInfoSettings;
  paddingSettings: ReaderPaddingSettings;
  themeGridColumns: number;
  pageAnimationIndex: number;
  pageAnimationEInkIndex: number;
  animationSpeedIndex: number;
}

/** 上游默认值：逐项照抄页面 @Prop 声明的初始值（`ReaderSettingsPage.ets` 原 :155-498 区）。 */
export function defaultReaderSettingsUiState(): ReaderSettingsUiState {
  return {
    fontSize: 24,
    paragraphSpacing: 6,
    lineSpacing: 10,
    letterSpacing: 0,
    paragraphIndent: '　　',
    textFont: '',
    titleFont: '',
    systemTypefaces: 0,
    textItalic: false,
    textBold: 0,
    textShadow: false,
    shadowRadius: 16,
    shadowDx: 1,
    shadowDy: 1,
    textShadowColor: '#3E3D3B',
    textShadowColorN: '#3E3D3B',
    underline: false,
    dottedLine: false,
    underlineColor: '#3E3D3B',
    underlineColorNight: '#ADADAD',
    underlineHeight: 1,
    underlinePadding: 10,
    underlineExtend: false,
    useUnderline: false,
    readUrlInBrowser: false,
    useNewTocSheet: true,
    optimizeRender: false,
    dottedBase: 6,
    dottedRatio: 6,
    textFullJustify: true,
    textBottomJustify: true,
    paperIndex: 0,
    backgroundStyles: READER_BACKGROUND_STYLES,
    shareLayout: false,
    readerNightMode: true,
    eyeProtectionActive: false,
    eyeProtectionEnabled: false,
    eyeProtectionAutoNight: false,
    eyeProtectionSchedule: false,
    eyeProtectionIntensity: 50,
    eyeProtectionStartTime: '22:00',
    eyeProtectionEndTime: '07:00',
    showBottomActionText: true,
    bottomIconStyle: 1,
    bottomItemsPerRow: 5,
    bottomRowCount: 1,
    bottomActions: READER_LOCAL_BOTTOM_ACTION_DEFAULTS,
    topActions: READER_LOCAL_TOP_ACTION_DEFAULTS,
    progressBehavior: 'page',
    readSliderMode: '0',
    pageTouchSlop: 0,
    screenOrientation: '0',
    keepLight: '0',
    volumeKeyPage: true,
    volumeKeyPageOnPlay: true,
    keyPageOnLongPress: false,
    noAnimScrollPage: false,
    prevKeys: '',
    nextKeys: '',
    mouseWheelPage: true,
    readingAnchorEnabled: true,
    readAloudDetachReminderEnabled: false,
    swipeToAddBookmark: false,
    bookmarkBadgeSize: 10,
    bookmarkBadgeImage: '',
    selectText: true,
    sliderVibrator: false,
    selectVibrator: false,
    chineseConverterType: 0,
    textColor: '#ff0b0b0b',
    textColorNight: '#ADADAD',
    textAccentColor: '#834E00',
    textAccentColorNight: '#FE4D55',
    bgStr: '#ffc0edc6',
    bgStrNight: '#000000',
    bgType: 0,
    bgTypeNight: 0,
    bgAlpha: 100,
    darkStatusIcon: true,
    darkStatusIconNight: false,
    titleMode: 0,
    titleSize: 4,
    titleSizeRelative: true,
    titleTopSpacing: 0,
    titleBottomSpacing: 0,
    titleColor: '',
    titleColorNight: '',
    titleBold: 500,
    titleLineSpacingExtra: 12,
    titleLineSpacingSub: 12,
    titleSegType: 0,
    titleSegScaling: 1,
    titleSegDistance: 4,
    titleSegFlag: '',
    removeRepeatedTitle: true,
    expandTextMenu: false,
    showSelectMenuIcon: true,
    doubleHorizontalPage: '0',
    autoSuggestDayNight: false,
    disableReturnKey: false,
    autoChangeSource: true,
    defaultSourceChangeAll: true,
    readBrightness: 100,
    showBrightnessView: '0',
    brightnessVwPos: '1',
    brightnessAuto: true,
    readBodyToLh: true,
    useZhLayout: false,
    paddingDisplayCutouts: false,
    adaptSpecialStyle: true,
    readMenuBottomCornerRadius: 32,
    readMenuFloatingBottomBar: true,
    readMenuBottomBarBlurMode: 0,
    readMenuBottomBarBlurStyle: 0,
    readMenuBottomBarLiquidGlassButtons: false,
    readMenuBlurAlpha: 85,
    readMenuTopBarTitleCapsule: false,
    titleBarMode: '1',
    titleBarCompact: false,
    titleBarIconStyle: 0,
    readMenuTopBarBlurMode: 0,
    readMenuTopBarBlurStyle: 0,
    readMenuTopBarLiquidGlassButtons: false,
    readMenuTopBarMergeButtons: false,
    readBarStyle: 1,
    readMenuPaletteStyle: '',
    readMenuColorMode: 1,
    readMenuBgColor: '',
    readMenuBgColorNight: '',
    readMenuContainerColor: '',
    readMenuContainerColorNight: '',
    readMenuAccentColor: '',
    readMenuAccentColorNight: '',
    readMenuBorderWidth: 1,
    readMenuBorderColor: '',
    readMenuBorderColorNight: '',
    readMenuBlurRadius: 24,
    readMenuTextColor: '',
    readMenuTextColorNight: '',
    readMenuBlurColor: '',
    readMenuBlurColorNight: '',
    showTitleBarIcons: false,
    titleBarIconPosition: 3,
    readMenuFloatingIconLiquidGlass: false,
    floatingIcons: READER_LOCAL_BOTTOM_ACTION_DEFAULTS,
    titleBarCustomIcons: '',
    readMenuCustomIcons: '',
    showMenuIcon: false,
    showReadTitleAddition: true,
    menuAlpha: 100,
    textSelectMenuConfig: '',
    maxLengthWithNoToc: 3000,
    clickImageBehavior: '2',
    clickRegionActions: READER_CLICK_REGION_DEFAULTS,
    hideStatusBar: false,
    hideNavigationBar: false,
    infoSettings: DEFAULT_READER_INFO_SETTINGS,
    paddingSettings: DEFAULT_READER_PADDING_SETTINGS,
    themeGridColumns: 4,
    pageAnimationIndex: 0,
    pageAnimationEInkIndex: 4,
    animationSpeedIndex: 2,
  };
}

/**
 * 阅读设置页 Intent（由 `tmp/_gen_rsp_intent.py` 从 `pages/ReaderSettingsPage.ets`
 * 的 158 个 on*Change 回调机械生成，勿手改；改回调请改生成脚本重跑）。
 *
 * 为什么用「扁平槽位」而不是每支一个 data class：ArkTS 没有 Kotlin 的 sealed
 * interface 子类型判别，同形接口又不能互赋；40 余份既有契约（如
 * `domain/contract/AudioPlayContract.ets`）都用 kind + 共用槽位，这里沿用同一写法。
 *
 * 只有一支不迁（与上游一致）：
 *  - `onBack`：页面形态参数，仍是页面自己的 @Prop（四个挂载点各传不同的返回实现）。
 *
 * `onUnavailableAction`（未实现动作提示）与 `onToggleNightMode`（切全局 themeMode）
 * 都进 Intent：两者都是用户动作，页面只该发意图，不该依赖宿主怎么实现。
 */


/** Intent 的槽位载体：所有参数类型共用一个扁平结构。 */
export interface ReaderSettingsIntent {
  kind: ReaderSettingsIntentKind;
  boolValue: boolean;
  secondBool: boolean;
  thirdBool: boolean;
  numberValue: number;
  secondNumber: number;
  thirdNumber: number;
  textValue: string;
  secondText: string;
  thirdText: string;
  items: ReaderBottomActionConfig[];
  items2: ReaderBottomActionConfig[];
  items3: ReaderBottomActionConfig[];
  strings: string[];
  strings2: string[];
  strings3: string[];
  infoSettings: ReaderInfoSettings;
  infoSettings2: ReaderInfoSettings;
  infoSettings3: ReaderInfoSettings;
  paddingSettings: ReaderPaddingSettings;
  paddingSettings2: ReaderPaddingSettings;
  paddingSettings3: ReaderPaddingSettings;
}

export enum ReaderSettingsIntentKind {
  TextItalicChanged = 'TextItalicChanged',
  TextBoldChanged = 'TextBoldChanged',
  TextShadowChanged = 'TextShadowChanged',
  ShadowRadiusChanged = 'ShadowRadiusChanged',
  ShadowDxChanged = 'ShadowDxChanged',
  ShadowDyChanged = 'ShadowDyChanged',
  TextShadowColorChanged = 'TextShadowColorChanged',
  UnderlineChanged = 'UnderlineChanged',
  DottedLineChanged = 'DottedLineChanged',
  UnderlineColorChanged = 'UnderlineColorChanged',
  UnderlineHeightChanged = 'UnderlineHeightChanged',
  UnderlinePaddingChanged = 'UnderlinePaddingChanged',
  UnderlineExtendChanged = 'UnderlineExtendChanged',
  UseUnderlineChanged = 'UseUnderlineChanged',
  ReadUrlInBrowserChanged = 'ReadUrlInBrowserChanged',
  UseNewTocSheetChanged = 'UseNewTocSheetChanged',
  OptimizeRenderChanged = 'OptimizeRenderChanged',
  ThemeGridColumnsChanged = 'ThemeGridColumnsChanged',
  DottedBaseChanged = 'DottedBaseChanged',
  DottedRatioChanged = 'DottedRatioChanged',
  FontSizeChanged = 'FontSizeChanged',
  TextFontChanged = 'TextFontChanged',
  TitleFontChanged = 'TitleFontChanged',
  SystemTypefacesChanged = 'SystemTypefacesChanged',
  TextFullJustifyChanged = 'TextFullJustifyChanged',
  TextBottomJustifyChanged = 'TextBottomJustifyChanged',
  ParagraphSpacingChanged = 'ParagraphSpacingChanged',
  LineSpacingChanged = 'LineSpacingChanged',
  LetterSpacingChanged = 'LetterSpacingChanged',
  ParagraphIndentCountChanged = 'ParagraphIndentCountChanged',
  PaperChanged = 'PaperChanged',
  AddBackgroundStyle = 'AddBackgroundStyle',
  UpdateBackgroundStyle = 'UpdateBackgroundStyle',
  RemoveBackgroundStyle = 'RemoveBackgroundStyle',
  MoveBackgroundStyle = 'MoveBackgroundStyle',
  ShareLayoutChanged = 'ShareLayoutChanged',
  ToggleNightMode = 'ToggleNightMode',
  EyeProtectionToggle = 'EyeProtectionToggle',
  EyeProtectionEnabledChanged = 'EyeProtectionEnabledChanged',
  EyeProtectionAutoNightChanged = 'EyeProtectionAutoNightChanged',
  EyeProtectionScheduleChanged = 'EyeProtectionScheduleChanged',
  EyeProtectionIntensityChanged = 'EyeProtectionIntensityChanged',
  EyeProtectionStartTimeChanged = 'EyeProtectionStartTimeChanged',
  EyeProtectionEndTimeChanged = 'EyeProtectionEndTimeChanged',
  BottomActionTextChanged = 'BottomActionTextChanged',
  BottomIconStyleChanged = 'BottomIconStyleChanged',
  BottomItemsPerRowChanged = 'BottomItemsPerRowChanged',
  BottomRowCountChanged = 'BottomRowCountChanged',
  BottomActionsChanged = 'BottomActionsChanged',
  TopActionsChanged = 'TopActionsChanged',
  ProgressBehaviorChanged = 'ProgressBehaviorChanged',
  ReadSliderModeChanged = 'ReadSliderModeChanged',
  PageTouchSlopChanged = 'PageTouchSlopChanged',
  ScreenOrientationChanged = 'ScreenOrientationChanged',
  KeepLightChanged = 'KeepLightChanged',
  VolumeKeyPageChanged = 'VolumeKeyPageChanged',
  VolumeKeyPageOnPlayChanged = 'VolumeKeyPageOnPlayChanged',
  KeyPageOnLongPressChanged = 'KeyPageOnLongPressChanged',
  NoAnimScrollPageChanged = 'NoAnimScrollPageChanged',
  PrevKeysChanged = 'PrevKeysChanged',
  NextKeysChanged = 'NextKeysChanged',
  MouseWheelPageChanged = 'MouseWheelPageChanged',
  ReadingAnchorEnabledChanged = 'ReadingAnchorEnabledChanged',
  ReadAloudDetachReminderEnabledChanged = 'ReadAloudDetachReminderEnabledChanged',
  SwipeToAddBookmarkChanged = 'SwipeToAddBookmarkChanged',
  BookmarkBadgeSizeChanged = 'BookmarkBadgeSizeChanged',
  PickBookmarkBadgeImage = 'PickBookmarkBadgeImage',
  ResetBookmarkBadgeImage = 'ResetBookmarkBadgeImage',
  MaxLengthWithNoTocChanged = 'MaxLengthWithNoTocChanged',
  ClickImageBehaviorChanged = 'ClickImageBehaviorChanged',
  ClickRegionActionsChanged = 'ClickRegionActionsChanged',
  HideStatusBarChanged = 'HideStatusBarChanged',
  HideNavigationBarChanged = 'HideNavigationBarChanged',
  PageAnimationChanged = 'PageAnimationChanged',
  PageAnimationEInkChanged = 'PageAnimationEInkChanged',
  AnimationSpeedChanged = 'AnimationSpeedChanged',
  InfoSettingsChanged = 'InfoSettingsChanged',
  PaddingSettingsChanged = 'PaddingSettingsChanged',
  UnavailableAction = 'UnavailableAction',
  SelectTextChanged = 'SelectTextChanged',
  SliderVibratorChanged = 'SliderVibratorChanged',
  SelectVibratorChanged = 'SelectVibratorChanged',
  ChineseConverterTypeChanged = 'ChineseConverterTypeChanged',
  TextColorChanged = 'TextColorChanged',
  TextAccentColorChanged = 'TextAccentColorChanged',
  BackgroundColorChanged = 'BackgroundColorChanged',
  BackgroundImageChanged = 'BackgroundImageChanged',
  BgAlphaChanged = 'BgAlphaChanged',
  DarkStatusIconChanged = 'DarkStatusIconChanged',
  PickBackgroundImage = 'PickBackgroundImage',
  TitleModeChanged = 'TitleModeChanged',
  TitleSizeChanged = 'TitleSizeChanged',
  TitleSizeRelativeChanged = 'TitleSizeRelativeChanged',
  TitleSpacingChanged = 'TitleSpacingChanged',
  TitleColorChanged = 'TitleColorChanged',
  TitleBoldChanged = 'TitleBoldChanged',
  TitleLineSpacingChanged = 'TitleLineSpacingChanged',
  TitleSegTypeChanged = 'TitleSegTypeChanged',
  TitleSegScalingChanged = 'TitleSegScalingChanged',
  TitleSegDistanceChanged = 'TitleSegDistanceChanged',
  TitleSegFlagChanged = 'TitleSegFlagChanged',
  RemoveSameTitleChanged = 'RemoveSameTitleChanged',
  ExpandTextMenuChanged = 'ExpandTextMenuChanged',
  ShowSelectMenuIconChanged = 'ShowSelectMenuIconChanged',
  DoubleHorizontalPageChanged = 'DoubleHorizontalPageChanged',
  AutoSuggestDayNightChanged = 'AutoSuggestDayNightChanged',
  AutoChangeSourceChanged = 'AutoChangeSourceChanged',
  DefaultSourceChangeAllChanged = 'DefaultSourceChangeAllChanged',
  DisableReturnKeyChanged = 'DisableReturnKeyChanged',
  ReadBrightnessChanged = 'ReadBrightnessChanged',
  ShowBrightnessViewChanged = 'ShowBrightnessViewChanged',
  BrightnessVwPosChanged = 'BrightnessVwPosChanged',
  BrightnessAutoChanged = 'BrightnessAutoChanged',
  ReadBodyToLhChanged = 'ReadBodyToLhChanged',
  UseZhLayoutChanged = 'UseZhLayoutChanged',
  PaddingDisplayCutoutsChanged = 'PaddingDisplayCutoutsChanged',
  AdaptSpecialStyleChanged = 'AdaptSpecialStyleChanged',
  ReadMenuBottomCornerRadiusChanged = 'ReadMenuBottomCornerRadiusChanged',
  ReadMenuFloatingBottomBarChanged = 'ReadMenuFloatingBottomBarChanged',
  ReadMenuBottomBarBlurModeChanged = 'ReadMenuBottomBarBlurModeChanged',
  ReadMenuBottomBarBlurStyleChanged = 'ReadMenuBottomBarBlurStyleChanged',
  ReadMenuBottomBarLiquidGlassButtonsChanged = 'ReadMenuBottomBarLiquidGlassButtonsChanged',
  ReadMenuBlurAlphaChanged = 'ReadMenuBlurAlphaChanged',
  ReadMenuTopBarTitleCapsuleChanged = 'ReadMenuTopBarTitleCapsuleChanged',
  TitleBarModeChanged = 'TitleBarModeChanged',
  TitleBarCompactChanged = 'TitleBarCompactChanged',
  TitleBarIconStyleChanged = 'TitleBarIconStyleChanged',
  ReadMenuTopBarBlurModeChanged = 'ReadMenuTopBarBlurModeChanged',
  ReadMenuTopBarBlurStyleChanged = 'ReadMenuTopBarBlurStyleChanged',
  ReadMenuTopBarLiquidGlassButtonsChanged = 'ReadMenuTopBarLiquidGlassButtonsChanged',
  ReadMenuTopBarMergeButtonsChanged = 'ReadMenuTopBarMergeButtonsChanged',
  ReadBarStyleChanged = 'ReadBarStyleChanged',
  ReadMenuPaletteStyleChanged = 'ReadMenuPaletteStyleChanged',
  ReadMenuColorModeChanged = 'ReadMenuColorModeChanged',
  ReadMenuBgColorChanged = 'ReadMenuBgColorChanged',
  ReadMenuBgColorNightChanged = 'ReadMenuBgColorNightChanged',
  ReadMenuContainerColorChanged = 'ReadMenuContainerColorChanged',
  ReadMenuContainerColorNightChanged = 'ReadMenuContainerColorNightChanged',
  ReadMenuAccentColorChanged = 'ReadMenuAccentColorChanged',
  ReadMenuAccentColorNightChanged = 'ReadMenuAccentColorNightChanged',
  ReadMenuBorderWidthChanged = 'ReadMenuBorderWidthChanged',
  ReadMenuBorderColorChanged = 'ReadMenuBorderColorChanged',
  ReadMenuBorderColorNightChanged = 'ReadMenuBorderColorNightChanged',
  ReadMenuBlurRadiusChanged = 'ReadMenuBlurRadiusChanged',
  ReadMenuTextColorChanged = 'ReadMenuTextColorChanged',
  ReadMenuTextColorNightChanged = 'ReadMenuTextColorNightChanged',
  ReadMenuBlurColorChanged = 'ReadMenuBlurColorChanged',
  ReadMenuBlurColorNightChanged = 'ReadMenuBlurColorNightChanged',
  ShowTitleBarIconsChanged = 'ShowTitleBarIconsChanged',
  TitleBarIconPositionChanged = 'TitleBarIconPositionChanged',
  ReadMenuFloatingIconLiquidGlassChanged = 'ReadMenuFloatingIconLiquidGlassChanged',
  FloatingIconsChanged = 'FloatingIconsChanged',
  TitleBarCustomIconsChanged = 'TitleBarCustomIconsChanged',
  ReadMenuCustomIconsChanged = 'ReadMenuCustomIconsChanged',
  ShowMenuIconChanged = 'ShowMenuIconChanged',
  ShowReadTitleAdditionChanged = 'ShowReadTitleAdditionChanged',
  MenuAlphaChanged = 'MenuAlphaChanged',
  TextSelectMenuConfigChanged = 'TextSelectMenuConfigChanged',
}

function readerSettingsIntentBase(kind: ReaderSettingsIntentKind): ReaderSettingsIntent {
  return {
    kind: kind,
    boolValue: false,
    secondBool: false,
    thirdBool: false,
    numberValue: 0,
    secondNumber: 0,
    thirdNumber: 0,
    textValue: '',
    secondText: '',
    thirdText: '',
    items: [],
    items2: [],
    items3: [],
    strings: [],
    strings2: [],
    strings3: [],
    infoSettings: DEFAULT_READER_INFO_SETTINGS,
    infoSettings2: DEFAULT_READER_INFO_SETTINGS,
    infoSettings3: DEFAULT_READER_INFO_SETTINGS,
    paddingSettings: DEFAULT_READER_PADDING_SETTINGS,
    paddingSettings2: DEFAULT_READER_PADDING_SETTINGS,
    paddingSettings3: DEFAULT_READER_PADDING_SETTINGS
  };
}

export function readerSettingsIntentTextItalicChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.TextItalicChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentTextBoldChanged(weight: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.TextBoldChanged);
  it.numberValue = weight;
  return it;
}

export function readerSettingsIntentTextShadowChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.TextShadowChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentShadowRadiusChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ShadowRadiusChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentShadowDxChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ShadowDxChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentShadowDyChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ShadowDyChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentTextShadowColorChanged(value: string, night: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.TextShadowColorChanged);
  it.textValue = value;
  it.boolValue = night;
  return it;
}

export function readerSettingsIntentUnderlineChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.UnderlineChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentDottedLineChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.DottedLineChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentUnderlineColorChanged(value: string, night: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.UnderlineColorChanged);
  it.textValue = value;
  it.boolValue = night;
  return it;
}

export function readerSettingsIntentUnderlineHeightChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.UnderlineHeightChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentUnderlinePaddingChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.UnderlinePaddingChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentUnderlineExtendChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.UnderlineExtendChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentUseUnderlineChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.UseUnderlineChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentReadUrlInBrowserChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadUrlInBrowserChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentUseNewTocSheetChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.UseNewTocSheetChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentOptimizeRenderChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.OptimizeRenderChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentThemeGridColumnsChanged(columns: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ThemeGridColumnsChanged);
  it.numberValue = columns;
  return it;
}

export function readerSettingsIntentDottedBaseChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.DottedBaseChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentDottedRatioChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.DottedRatioChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentFontSizeChanged(fontSize: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.FontSizeChanged);
  it.numberValue = fontSize;
  return it;
}

export function readerSettingsIntentTextFontChanged(path: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.TextFontChanged);
  it.textValue = path;
  return it;
}

export function readerSettingsIntentTitleFontChanged(path: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.TitleFontChanged);
  it.textValue = path;
  return it;
}

export function readerSettingsIntentSystemTypefacesChanged(index: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.SystemTypefacesChanged);
  it.numberValue = index;
  return it;
}

export function readerSettingsIntentTextFullJustifyChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.TextFullJustifyChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentTextBottomJustifyChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.TextBottomJustifyChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentParagraphSpacingChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ParagraphSpacingChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentLineSpacingChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.LineSpacingChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentLetterSpacingChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.LetterSpacingChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentParagraphIndentCountChanged(count: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ParagraphIndentCountChanged);
  it.numberValue = count;
  return it;
}

export function readerSettingsIntentPaperChanged(paperIndex: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.PaperChanged);
  it.numberValue = paperIndex;
  return it;
}

export function readerSettingsIntentAddBackgroundStyle(): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.AddBackgroundStyle);
  return it;
}

export function readerSettingsIntentUpdateBackgroundStyle(index: number, name: string, dayColor: string, nightColor: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.UpdateBackgroundStyle);
  it.numberValue = index;
  it.textValue = name;
  it.secondText = dayColor;
  it.thirdText = nightColor;
  return it;
}

export function readerSettingsIntentRemoveBackgroundStyle(index: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.RemoveBackgroundStyle);
  it.numberValue = index;
  return it;
}

export function readerSettingsIntentMoveBackgroundStyle(from: number, to: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.MoveBackgroundStyle);
  it.numberValue = from;
  it.secondNumber = to;
  return it;
}

export function readerSettingsIntentShareLayoutChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ShareLayoutChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentToggleNightMode(): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ToggleNightMode);
  return it;
}

export function readerSettingsIntentEyeProtectionToggle(): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.EyeProtectionToggle);
  return it;
}

export function readerSettingsIntentEyeProtectionEnabledChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.EyeProtectionEnabledChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentEyeProtectionAutoNightChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.EyeProtectionAutoNightChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentEyeProtectionScheduleChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.EyeProtectionScheduleChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentEyeProtectionIntensityChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.EyeProtectionIntensityChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentEyeProtectionStartTimeChanged(value: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.EyeProtectionStartTimeChanged);
  it.textValue = value;
  return it;
}

export function readerSettingsIntentEyeProtectionEndTimeChanged(value: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.EyeProtectionEndTimeChanged);
  it.textValue = value;
  return it;
}

export function readerSettingsIntentBottomActionTextChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.BottomActionTextChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentBottomIconStyleChanged(style: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.BottomIconStyleChanged);
  it.numberValue = style;
  return it;
}

export function readerSettingsIntentBottomItemsPerRowChanged(count: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.BottomItemsPerRowChanged);
  it.numberValue = count;
  return it;
}

export function readerSettingsIntentBottomRowCountChanged(count: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.BottomRowCountChanged);
  it.numberValue = count;
  return it;
}

export function readerSettingsIntentBottomActionsChanged(actions: ReaderBottomActionConfig[]): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.BottomActionsChanged);
  it.items = actions;
  return it;
}

export function readerSettingsIntentTopActionsChanged(actions: ReaderBottomActionConfig[]): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.TopActionsChanged);
  it.items = actions;
  return it;
}

export function readerSettingsIntentProgressBehaviorChanged(value: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ProgressBehaviorChanged);
  it.textValue = value;
  return it;
}

export function readerSettingsIntentReadSliderModeChanged(value: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadSliderModeChanged);
  it.textValue = value;
  return it;
}

export function readerSettingsIntentPageTouchSlopChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.PageTouchSlopChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentScreenOrientationChanged(value: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ScreenOrientationChanged);
  it.textValue = value;
  return it;
}

export function readerSettingsIntentKeepLightChanged(value: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.KeepLightChanged);
  it.textValue = value;
  return it;
}

export function readerSettingsIntentVolumeKeyPageChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.VolumeKeyPageChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentVolumeKeyPageOnPlayChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.VolumeKeyPageOnPlayChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentKeyPageOnLongPressChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.KeyPageOnLongPressChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentNoAnimScrollPageChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.NoAnimScrollPageChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentPrevKeysChanged(value: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.PrevKeysChanged);
  it.textValue = value;
  return it;
}

export function readerSettingsIntentNextKeysChanged(value: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.NextKeysChanged);
  it.textValue = value;
  return it;
}

export function readerSettingsIntentMouseWheelPageChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.MouseWheelPageChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentReadingAnchorEnabledChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadingAnchorEnabledChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentReadAloudDetachReminderEnabledChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadAloudDetachReminderEnabledChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentSwipeToAddBookmarkChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.SwipeToAddBookmarkChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentBookmarkBadgeSizeChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.BookmarkBadgeSizeChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentPickBookmarkBadgeImage(): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.PickBookmarkBadgeImage);
  return it;
}

export function readerSettingsIntentResetBookmarkBadgeImage(): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ResetBookmarkBadgeImage);
  return it;
}

export function readerSettingsIntentMaxLengthWithNoTocChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.MaxLengthWithNoTocChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentClickImageBehaviorChanged(value: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ClickImageBehaviorChanged);
  it.textValue = value;
  return it;
}

export function readerSettingsIntentClickRegionActionsChanged(actions: string[]): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ClickRegionActionsChanged);
  it.strings = actions;
  return it;
}

export function readerSettingsIntentHideStatusBarChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.HideStatusBarChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentHideNavigationBarChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.HideNavigationBarChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentPageAnimationChanged(animation: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.PageAnimationChanged);
  it.numberValue = animation;
  return it;
}

export function readerSettingsIntentPageAnimationEInkChanged(animation: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.PageAnimationEInkChanged);
  it.numberValue = animation;
  return it;
}

export function readerSettingsIntentAnimationSpeedChanged(speed: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.AnimationSpeedChanged);
  it.numberValue = speed;
  return it;
}

export function readerSettingsIntentInfoSettingsChanged(settings: ReaderInfoSettings): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.InfoSettingsChanged);
  it.infoSettings = settings;
  return it;
}

export function readerSettingsIntentPaddingSettingsChanged(settings: ReaderPaddingSettings): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.PaddingSettingsChanged);
  it.paddingSettings = settings;
  return it;
}

export function readerSettingsIntentUnavailableAction(message: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.UnavailableAction);
  it.textValue = message;
  return it;
}

export function readerSettingsIntentSelectTextChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.SelectTextChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentSliderVibratorChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.SliderVibratorChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentSelectVibratorChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.SelectVibratorChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentChineseConverterTypeChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ChineseConverterTypeChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentTextColorChanged(value: string, night: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.TextColorChanged);
  it.textValue = value;
  it.boolValue = night;
  return it;
}

export function readerSettingsIntentTextAccentColorChanged(value: string, night: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.TextAccentColorChanged);
  it.textValue = value;
  it.boolValue = night;
  return it;
}

export function readerSettingsIntentBackgroundColorChanged(value: string, night: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.BackgroundColorChanged);
  it.textValue = value;
  it.boolValue = night;
  return it;
}

export function readerSettingsIntentBackgroundImageChanged(path: string, night: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.BackgroundImageChanged);
  it.textValue = path;
  it.boolValue = night;
  return it;
}

export function readerSettingsIntentBgAlphaChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.BgAlphaChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentDarkStatusIconChanged(enabled: boolean, night: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.DarkStatusIconChanged);
  it.boolValue = enabled;
  it.secondBool = night;
  return it;
}

export function readerSettingsIntentPickBackgroundImage(night: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.PickBackgroundImage);
  it.boolValue = night;
  return it;
}

export function readerSettingsIntentTitleModeChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.TitleModeChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentTitleSizeChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.TitleSizeChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentTitleSizeRelativeChanged(relative: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.TitleSizeRelativeChanged);
  it.boolValue = relative;
  return it;
}

export function readerSettingsIntentTitleSpacingChanged(top: number, bottom: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.TitleSpacingChanged);
  it.numberValue = top;
  it.secondNumber = bottom;
  return it;
}

export function readerSettingsIntentTitleColorChanged(value: string, night: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.TitleColorChanged);
  it.textValue = value;
  it.boolValue = night;
  return it;
}

export function readerSettingsIntentTitleBoldChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.TitleBoldChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentTitleLineSpacingChanged(extra: number, sub: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.TitleLineSpacingChanged);
  it.numberValue = extra;
  it.secondNumber = sub;
  return it;
}

export function readerSettingsIntentTitleSegTypeChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.TitleSegTypeChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentTitleSegScalingChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.TitleSegScalingChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentTitleSegDistanceChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.TitleSegDistanceChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentTitleSegFlagChanged(value: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.TitleSegFlagChanged);
  it.textValue = value;
  return it;
}

export function readerSettingsIntentRemoveSameTitleChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.RemoveSameTitleChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentExpandTextMenuChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ExpandTextMenuChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentShowSelectMenuIconChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ShowSelectMenuIconChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentDoubleHorizontalPageChanged(value: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.DoubleHorizontalPageChanged);
  it.textValue = value;
  return it;
}

export function readerSettingsIntentAutoSuggestDayNightChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.AutoSuggestDayNightChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentAutoChangeSourceChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.AutoChangeSourceChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentDefaultSourceChangeAllChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.DefaultSourceChangeAllChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentDisableReturnKeyChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.DisableReturnKeyChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentReadBrightnessChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadBrightnessChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentShowBrightnessViewChanged(value: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ShowBrightnessViewChanged);
  it.textValue = value;
  return it;
}

export function readerSettingsIntentBrightnessVwPosChanged(value: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.BrightnessVwPosChanged);
  it.textValue = value;
  return it;
}

export function readerSettingsIntentBrightnessAutoChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.BrightnessAutoChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentReadBodyToLhChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadBodyToLhChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentUseZhLayoutChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.UseZhLayoutChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentPaddingDisplayCutoutsChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.PaddingDisplayCutoutsChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentAdaptSpecialStyleChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.AdaptSpecialStyleChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentReadMenuBottomCornerRadiusChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadMenuBottomCornerRadiusChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentReadMenuFloatingBottomBarChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadMenuFloatingBottomBarChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentReadMenuBottomBarBlurModeChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadMenuBottomBarBlurModeChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentReadMenuBottomBarBlurStyleChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadMenuBottomBarBlurStyleChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentReadMenuBottomBarLiquidGlassButtonsChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadMenuBottomBarLiquidGlassButtonsChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentReadMenuBlurAlphaChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadMenuBlurAlphaChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentReadMenuTopBarTitleCapsuleChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadMenuTopBarTitleCapsuleChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentTitleBarModeChanged(value: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.TitleBarModeChanged);
  it.textValue = value;
  return it;
}

export function readerSettingsIntentTitleBarCompactChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.TitleBarCompactChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentTitleBarIconStyleChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.TitleBarIconStyleChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentReadMenuTopBarBlurModeChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadMenuTopBarBlurModeChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentReadMenuTopBarBlurStyleChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadMenuTopBarBlurStyleChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentReadMenuTopBarLiquidGlassButtonsChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadMenuTopBarLiquidGlassButtonsChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentReadMenuTopBarMergeButtonsChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadMenuTopBarMergeButtonsChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentReadBarStyleChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadBarStyleChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentReadMenuPaletteStyleChanged(value: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadMenuPaletteStyleChanged);
  it.textValue = value;
  return it;
}

export function readerSettingsIntentReadMenuColorModeChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadMenuColorModeChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentReadMenuBgColorChanged(value: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadMenuBgColorChanged);
  it.textValue = value;
  return it;
}

export function readerSettingsIntentReadMenuBgColorNightChanged(value: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadMenuBgColorNightChanged);
  it.textValue = value;
  return it;
}

export function readerSettingsIntentReadMenuContainerColorChanged(value: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadMenuContainerColorChanged);
  it.textValue = value;
  return it;
}

export function readerSettingsIntentReadMenuContainerColorNightChanged(value: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadMenuContainerColorNightChanged);
  it.textValue = value;
  return it;
}

export function readerSettingsIntentReadMenuAccentColorChanged(value: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadMenuAccentColorChanged);
  it.textValue = value;
  return it;
}

export function readerSettingsIntentReadMenuAccentColorNightChanged(value: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadMenuAccentColorNightChanged);
  it.textValue = value;
  return it;
}

export function readerSettingsIntentReadMenuBorderWidthChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadMenuBorderWidthChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentReadMenuBorderColorChanged(value: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadMenuBorderColorChanged);
  it.textValue = value;
  return it;
}

export function readerSettingsIntentReadMenuBorderColorNightChanged(value: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadMenuBorderColorNightChanged);
  it.textValue = value;
  return it;
}

export function readerSettingsIntentReadMenuBlurRadiusChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadMenuBlurRadiusChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentReadMenuTextColorChanged(value: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadMenuTextColorChanged);
  it.textValue = value;
  return it;
}

export function readerSettingsIntentReadMenuTextColorNightChanged(value: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadMenuTextColorNightChanged);
  it.textValue = value;
  return it;
}

export function readerSettingsIntentReadMenuBlurColorChanged(value: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadMenuBlurColorChanged);
  it.textValue = value;
  return it;
}

export function readerSettingsIntentReadMenuBlurColorNightChanged(value: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadMenuBlurColorNightChanged);
  it.textValue = value;
  return it;
}

export function readerSettingsIntentShowTitleBarIconsChanged(value: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ShowTitleBarIconsChanged);
  it.boolValue = value;
  return it;
}

export function readerSettingsIntentTitleBarIconPositionChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.TitleBarIconPositionChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentReadMenuFloatingIconLiquidGlassChanged(value: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadMenuFloatingIconLiquidGlassChanged);
  it.boolValue = value;
  return it;
}

export function readerSettingsIntentFloatingIconsChanged(value: ReaderBottomActionConfig[]): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.FloatingIconsChanged);
  it.items = value;
  return it;
}

export function readerSettingsIntentTitleBarCustomIconsChanged(value: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.TitleBarCustomIconsChanged);
  it.textValue = value;
  return it;
}

export function readerSettingsIntentReadMenuCustomIconsChanged(value: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ReadMenuCustomIconsChanged);
  it.textValue = value;
  return it;
}

export function readerSettingsIntentShowMenuIconChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ShowMenuIconChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentShowReadTitleAdditionChanged(enabled: boolean): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.ShowReadTitleAdditionChanged);
  it.boolValue = enabled;
  return it;
}

export function readerSettingsIntentMenuAlphaChanged(value: number): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.MenuAlphaChanged);
  it.numberValue = value;
  return it;
}

export function readerSettingsIntentTextSelectMenuConfigChanged(value: string): ReaderSettingsIntent {
  const it = readerSettingsIntentBase(ReaderSettingsIntentKind.TextSelectMenuConfigChanged);
  it.textValue = value;
  return it;
}
