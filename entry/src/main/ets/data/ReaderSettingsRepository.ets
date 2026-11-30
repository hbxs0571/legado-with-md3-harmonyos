import { preferences } from '@kit.ArkData';
import { ReaderMoreActionConfig, READER_MORE_ACTION_DEFAULTS } from './ReaderMoreActionsRepository';

export interface ReaderInfoSettings {
  headerMode: number;
  footerMode: number;
  showHeaderLine: boolean;
  showFooterLine: boolean;
  tipHeaderLeft: number;
  tipHeaderMiddle: number;
  tipHeaderRight: number;
  tipFooterLeft: number;
  tipFooterMiddle: number;
  tipFooterRight: number;
  customTipHeaderLeft: string;
  customTipHeaderMiddle: string;
  customTipHeaderRight: string;
  customTipFooterLeft: string;
  customTipFooterMiddle: string;
  customTipFooterRight: string;
  headerFont: string;
  footerFont: string;
  headerFontSize: number;
  footerFontSize: number;
  applyHeaderStyle: boolean;
  tipHeaderColor: number;
  tipHeaderColorNight: number;
  tipFooterColor: number;
  tipFooterColorNight: number;
  tipDividerColor: number;
}

export interface ReaderInfoSettingsUpdate {
  headerMode?: number;
  footerMode?: number;
  showHeaderLine?: boolean;
  showFooterLine?: boolean;
  tipHeaderLeft?: number;
  tipHeaderMiddle?: number;
  tipHeaderRight?: number;
  tipFooterLeft?: number;
  tipFooterMiddle?: number;
  tipFooterRight?: number;
  customTipHeaderLeft?: string;
  customTipHeaderMiddle?: string;
  customTipHeaderRight?: string;
  customTipFooterLeft?: string;
  customTipFooterMiddle?: string;
  customTipFooterRight?: string;
  headerFont?: string;
  footerFont?: string;
  headerFontSize?: number;
  footerFontSize?: number;
  applyHeaderStyle?: boolean;
  tipHeaderColor?: number;
  tipHeaderColorNight?: number;
  tipFooterColor?: number;
  tipFooterColorNight?: number;
  tipDividerColor?: number;
}

export function updateReaderInfoSettings(
  current: ReaderInfoSettings,
  update: ReaderInfoSettingsUpdate
): ReaderInfoSettings {
  return {
    headerMode: update.headerMode ?? current.headerMode,
    footerMode: update.footerMode ?? current.footerMode,
    showHeaderLine: update.showHeaderLine ?? current.showHeaderLine,
    showFooterLine: update.showFooterLine ?? current.showFooterLine,
    tipHeaderLeft: update.tipHeaderLeft ?? current.tipHeaderLeft,
    tipHeaderMiddle: update.tipHeaderMiddle ?? current.tipHeaderMiddle,
    tipHeaderRight: update.tipHeaderRight ?? current.tipHeaderRight,
    tipFooterLeft: update.tipFooterLeft ?? current.tipFooterLeft,
    tipFooterMiddle: update.tipFooterMiddle ?? current.tipFooterMiddle,
    tipFooterRight: update.tipFooterRight ?? current.tipFooterRight,
    customTipHeaderLeft: update.customTipHeaderLeft ?? current.customTipHeaderLeft,
    customTipHeaderMiddle: update.customTipHeaderMiddle ?? current.customTipHeaderMiddle,
    customTipHeaderRight: update.customTipHeaderRight ?? current.customTipHeaderRight,
    customTipFooterLeft: update.customTipFooterLeft ?? current.customTipFooterLeft,
    customTipFooterMiddle: update.customTipFooterMiddle ?? current.customTipFooterMiddle,
    customTipFooterRight: update.customTipFooterRight ?? current.customTipFooterRight,
    headerFont: update.headerFont ?? current.headerFont,
    footerFont: update.footerFont ?? current.footerFont,
    headerFontSize: update.headerFontSize ?? current.headerFontSize,
    footerFontSize: update.footerFontSize ?? current.footerFontSize,
    applyHeaderStyle: update.applyHeaderStyle ?? current.applyHeaderStyle,
    tipHeaderColor: update.tipHeaderColor ?? current.tipHeaderColor,
    tipHeaderColorNight: update.tipHeaderColorNight ?? current.tipHeaderColorNight,
    tipFooterColor: update.tipFooterColor ?? current.tipFooterColor,
    tipFooterColorNight: update.tipFooterColorNight ?? current.tipFooterColorNight,
    tipDividerColor: update.tipDividerColor ?? current.tipDividerColor
  };
}

export function copyReaderInfoSettings(current: ReaderInfoSettings): ReaderInfoSettings {
  return updateReaderInfoSettings(current, {});
}

export interface ReaderPaddingSettings {
  paddingTop: number;
  paddingBottom: number;
  paddingLeft: number;
  paddingRight: number;
  headerPaddingTop: number;
  headerPaddingBottom: number;
  headerPaddingLeft: number;
  headerPaddingRight: number;
  footerPaddingTop: number;
  footerPaddingBottom: number;
  footerPaddingLeft: number;
  footerPaddingRight: number;
}

/** 调色板样式的九个合法取值，与上游 `array_values.xml:101-111` 的 paletteStyle_value 一致。 */
const PALETTE_STYLE_VALUES: string[] = [
  'tonalSpot', 'neutral', 'vibrant', 'expressive', 'rainbow', 'fruitSalad', 'monochrome', 'fidelity', 'content'
];

/**
 * 内边距默认值取上游「无数据」那一层：`assets/defaultData/readConfig.json` 第 0 份预设
 * （「微信读书」）。注意不是 `ReadBookConfig.kt:609-620` 的构造默认值——新装用户走的是
 * `ReadStyleRepository.kt:38-49` 的「配置文件不存在 → DefaultData.readConfigs」分支，
 * 见表头说明。
 */
export const DEFAULT_READER_PADDING_SETTINGS: ReaderPaddingSettings = {
  paddingTop: 5, paddingBottom: 4, paddingLeft: 22, paddingRight: 22,
  headerPaddingTop: 10, headerPaddingBottom: 0, headerPaddingLeft: 19, headerPaddingRight: 16,
  footerPaddingTop: 0, footerPaddingBottom: 10, footerPaddingLeft: 13, footerPaddingRight: 17
};

export function copyReaderPaddingSettings(settings: ReaderPaddingSettings): ReaderPaddingSettings {
  return {
    paddingTop: settings.paddingTop,
    paddingBottom: settings.paddingBottom,
    paddingLeft: settings.paddingLeft,
    paddingRight: settings.paddingRight,
    headerPaddingTop: settings.headerPaddingTop,
    headerPaddingBottom: settings.headerPaddingBottom,
    headerPaddingLeft: settings.headerPaddingLeft,
    headerPaddingRight: settings.headerPaddingRight,
    footerPaddingTop: settings.footerPaddingTop,
    footerPaddingBottom: settings.footerPaddingBottom,
    footerPaddingLeft: settings.footerPaddingLeft,
    footerPaddingRight: settings.footerPaddingRight
  };
}

export interface ReaderSettingsSnapshot extends ReaderInfoSettings {
  paddingSettings: ReaderPaddingSettings;
  fontSize: number;
  paragraphSpacing: number;
  lineSpacing: number;
  letterSpacing: number;
  paragraphIndent: string;
  textFont: string;
  titleFont: string;
  systemTypefaces: number;
  /**
   * 用户自选的字体文件夹（目录路径），对应上游 `ReadSettings.kt:79 fontFolder: String = ""`
   * （落盘键 `PreferKey.kt:77 fontFolder`）。空串表示未配置；读不到时由
   * `data/AppFontLibrary.ets` 的 `AppFontFolderState` 区分「未配置/空/不可读」三种情况。
   */
  fontFolder: string;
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
  /** 下划线离字间距，对应上游 underlinePadding（ReadBookConfig.kt:322）。0-20，默认 10；绘制时取 (值 - 10) 作为相对偏移。 */
  underlinePadding: number;
  /** 下划线是否撑满整行，对应上游 underlineExtend（ReadBookConfig.kt:325）。 */
  underlineExtend: boolean;
  /** 总是用下划线表示强调文本，对应上游 useUnderline（PreferKey.kt:113，默认 false）。 */
  useUnderline: boolean;
  /** 章名点击时用系统浏览器打开源网页，对应上游 readUrlInBrowser（ReadSettings.kt:64，默认 false）。 */
  readUrlInBrowser: boolean;
  /** 目录/书籍信息在阅读页内开 Sheet（真）还是走全屏页（假），对应上游 useNewTocSheet（ReadSettings.kt:37，默认 true）。 */
  useNewTocSheet: boolean;
  /** 绘制优化，对应上游 optimizeRender（PreferKey.kt:211，默认 false）。
   *  上游消费点只有 LegacyReaderPaginationStyleFactory.kt:49 的 `linearText`，
   *  本地 SDK 的 text.TextStyle 没有 isLinearText，渲染侧用不上，但键与默认值按上游保留。 */
  optimizeRender: boolean;
  /** 虚线段长，对应上游 dottedBase（ReadBookConfig.kt:331）。0-20，默认 6。 */
  dottedBase: number;
  /** 虚线空隙长度，对应上游 dottedRatio（ReadBookConfig.kt:334）。0-20，默认 6。 */
  dottedRatio: number;
  textFullJustify: boolean;
  textBottomJustify: boolean;
  paperIndex: number;
  /**
   * 主题列表网格列数，对应上游 themeGridColumns（PreferKey.kt:448、ReadSettings.kt:40 默认 4）。
   * 上游 ReadSettingsRepository.kt:407 读默认 4，界面按 2..6 夹取（ThemeListContent.kt:370/:465）。
   */
  themeGridColumns: number;
  dayPaperIndex: number;
  nightPaperIndex: number;
  /**
   * 背景样式列表，对应上游 `ReadStyleState.items`（`ReadStyleState.kt:6`）。
   * 前 `READER_STYLE_PRESET_COUNT` 份是钉死的预设，其后的都是用户自建、可增删排序。
   * `paperIndex`/`dayPaperIndex`/`nightPaperIndex` 就是这张表的下标。
   */
  backgroundStyles: ReaderBackgroundStyle[];
  readerNightMode: boolean;
  shareLayout: boolean;
  showBottomActionText: boolean;
  bottomIconStyle: number;
  bottomItemsPerRow: number;
  bottomRowCount: number;
  bottomActions: ReaderBottomActionConfig[];
  topActions: ReaderBottomActionConfig[];
  progressBehavior: string;
  readSliderMode: string;
  pageTouchSlop: number;
  /**
   * 上一次用过的标记样式，存上游 TextProcessStyle 的 JSON 字符串（默认空串 = 没有历史）。
   * 上游 ReadSettings.kt:54 `lastMarkingStyle: String = ""`，只在
   * ReadBookViewModel.kt:1519 的 ApplyQuickMarking 分支写入。
   */
  lastMarkingStyle: string;
  tocUseReplace: boolean;
  tocShowWordCount: boolean;
  clickImageBehavior: string;
  clickRegionActions: string[];
  hideStatusBar: boolean;
  hideNavigationBar: boolean;
  showQuickActions: boolean;
  autoReadSpeed: number;
  pageAnimation: number;
  /**
   * 电子书主题（appTheme == "4"）下独立的翻页动画档，对应上游 `pageAnimEInk`，默认 4 = 淡入淡出。
   * 见 app/src/main/java/io/legado/app/help/config/ReadBookConfig.kt:562。
   */
  pageAnimationEInk: number;
  animationSpeed: number;
  screenOrientation: string;
  keepLight: string;
  volumeKeyPage: boolean;
  /** 朗读期间是否允许音量键翻页，对齐上游 volumeKeyPageOnPlay（ReadSettings.kt:30）。 */
  volumeKeyPageOnPlay: boolean;
  keyPageOnLongPress: boolean;
  noAnimScrollPage: boolean;
  /**
   * 上一页按键，英文逗号分隔的键值串，对应上游 `ReadSettings.prevKeys`
   * （`ReadSettings.kt:60`；存储键是 `prevKeyCodes`，见 `PreferKey.kt:48`）。空串表示不额外映射。
   */
  prevKeys: string;
  /** 下一页按键，规则同 `prevKeys`（`ReadSettings.kt:61`；存储键 `nextKeyCodes`，见 `PreferKey.kt:49`）。 */
  nextKeys: string;
  /** 鼠标滚轮是否翻页，对应上游 `ReadSettings.mouseWheelPage`（`ReadSettings.kt:28`），默认开。 */
  mouseWheelPage: boolean;
  /**
   * 划词菜单是否展开成多行，对应上游 `ReadSettings.expandTextMenu`（`ReadSettings.kt:51`），默认关。
   * 上游 `TextActionSelectionMenu.kt:166` 为真时走 `MultiLineMenuView`，为假时走「一行 + 更多」。
   */
  expandTextMenu: boolean;
  /** 划词菜单是否在条目旁显示图标，对应上游 `ReadSettings.showSelectMenuIcon`（`ReadSettings.kt:52`），默认开。 */
  showSelectMenuIcon: boolean;
  /**
   * 划词菜单条目配置的 JSON 串，对应上游 `ReadSettings.textSelectMenuConfig`（`ReadSettings.kt:53`）。
   * 上游格式是 `[{"id":"menu_copy","enabled":true,"showState":0}]`（`ReadBookController.kt:3351` 的
   * `SelectionMenuConfigItem`），showState 0=一级 / 1=折叠 / 2=隐藏。空串表示沿用内置顺序。
   */
  textSelectMenuConfig: string;
  /**
   * 双页模式，对应上游 `ReadSettings.doubleHorizontalPage`（`ReadSettings.kt:26`），默认 `'0'`。
   * 四档与 `ReaderColumnMode.fromPreference` 一致：`'0'` 全局单页 / `'1'` 全局双页 /
   * `'2'` 横屏双页 / `'3'` 平板或横屏双页。存储键用上游偏好键名 `doubleHorizontalPage`
   * （`PreferKey.kt:157` 的 `doublePageHorizontal`）。
   */
  doubleHorizontalPage: string;
  /** 按环境光提醒切换日夜；上游 `autoSuggestDayNight`（`ReadSettings.kt:43`），存储键同名（`PreferKey.kt:120`）。 */
  autoSuggestDayNight: boolean;
  /** 禁用返回键；上游 `disableReturnKey`（`ReadSettings.kt:50`），存储键同名（`PreferKey.kt:420`）。 */
  disableReturnKey: boolean;
  /** 当前书源失效时自动换源；上游 `autoChangeSource`（`ReadSettings.kt:42`），存储键同名（`PreferKey.kt:119`）。 */
  autoChangeSource: boolean;
  /** 换源按钮默认整书换源（true）还是单章换源（false）；上游 `defaultSourceChangeAll`（`ReadSettings.kt:15`），存储键同名（`PreferKey.kt:432`）。 */
  defaultSourceChangeAll: boolean;
  /**
   * 阅读亮度；上游 `readBrightness: Int = 100`（`ReadSettings.kt:22`），
   * 窗口亮度取 `readBrightness / 100` 应用（`ReadBookController.kt:3179-3187 applyReadBrightness`），
   * 存储键 `brightness`（`PreferKey.kt:151`，不在 `BackupConfig.readPrefKeys` 忽略清单里，随 config.xml 备份）。
   */
  readBrightness: number;
  /**
   * 是否在阅读菜单里显示亮度条；上游 `showBrightnessView: String = "0"`（`ReadSettings.kt:20`），
   * 三档 `"0"` 关闭 / `"1"` 横排 / `"2"` 竖排（`array_values.xml` 的 `brightness_bar_mode_value`）。
   * 存储键 `readBrightnessMode`（`PreferKey.kt:112`），上游列入 `readPrefKeys` 忽略清单，不随备份导出。
   */
  showBrightnessView: string;
  /**
   * 竖排亮度条贴哪一侧；上游 `brightnessVwPos: String = "1"`（`ReadSettings.kt:21`），
   * `"0"` 左 / `"1"` 右。存储键 `readBrightnessControlPosition`（`PreferKey.kt:193`），同样不随备份导出。
   */
  brightnessVwPos: string;
  /**
   * 亮度是否跟随系统；上游 `brightnessAuto: Boolean = true`（`ReadSettings.kt:23`），
   * 为真时窗口用 `BRIGHTNESS_OVERRIDE_NONE` 交回系统（`ReadBookController.kt:3183`）。
   * 存储键 `brightnessAuto`（`PreferKey.kt:194`），不在 `BackupConfig.readPrefKeys` 忽略清单里，随 config.xml 备份。
   */
  brightnessAuto: boolean;
  /**
   * 正文行高是否按行高适配；上游 `readBodyToLh: Boolean = true`（`ReadSettings.kt:14`），
   * 存储键同名（`PreferKey.kt:104`）。上游只把它映射成 `ReadBookConfig.readBodyToLh` 只读快照
   * （`ReadBookConfig.kt:67`），全仓没有任何渲染消费点，本地同样只做可配 + 落库 + 随备份。
   */
  readBodyToLh: boolean;
  /**
   * 是否用自定义中文分行；上游 `useZhLayout: Boolean = false`（`ReadSettings.kt:19`），
   * 存储键同名（`PreferKey.kt:150`）。上游的 `ChineseLineBreaker` 已是唯一断行实现，
   * 这个开关实际只进 `PageEstimateConfig` 的布局签名（`PageEstimateConfig.kt:23/61`），
   * 即改动它会触发重新分页。本地照此语义接：只参与分页输入签名。
   */
  useZhLayout: boolean;
  /**
   * 正文是否避让屏幕显示缺口（刘海/挖孔）；上游 `paddingDisplayCutouts: Boolean = false`
   * （`ReadSettings.kt:11`），存储键同名（`PreferKey.kt:337`）。
   * 消费点 `ReaderContentAvoidancePolicy.padding()`：开启时把 cutout inset 加进正文内边距。
   */
  paddingDisplayCutouts: boolean;
  /**
   * 是否适配书籍自带的特殊样式；上游 `adaptSpecialStyle: Boolean = true`（`ReadSettings.kt:18`），
   * 存储键同名（`PreferKey.kt:117`）。开启时 `[newpage]` 变成换页、`<usehtml>` 变成富文本块
   * （`ReaderChapterSource.kt:158-166`、`ContentProcessor.kt:173`）；关闭时两者按字面文字显示。
   */
  adaptSpecialStyle: boolean;
  /**
   * 底栏圆角（vp）；上游 `readMenuBottomCornerRadius: Int = 32`（`ReadSettings.kt:94`），
   * 存储键同名（`PreferKey.kt:393`），消费前 `coerceIn(0, 32)`（`ReadBookConfig.kt:104`）。
   */
  readMenuBottomCornerRadius: number;
  /**
   * 底栏是否悬浮；上游 `readMenuFloatingBottomBar: Boolean = true`（`ReadSettings.kt:95`），
   * 存储键同名（`PreferKey.kt:394`）。悬浮时左右各留 16dp、底部留 16dp + 导航栏高度
   * （`ReadBookMenuBar.kt:416-420`）；不悬浮时铺满宽度、只有顶角圆（`:437-440`）。
   */
  readMenuFloatingBottomBar: boolean;
  /**
   * 底栏模糊模式；上游 `readMenuBottomBarBlurMode: Int = ReadMenuBlurMode.None`（`ReadSettings.kt:97`），
   * 存储键同名（`PreferKey.kt:396`）。0 关闭 / 1 液态玻璃 / 2 雾化（`PreferKey.kt:498-502`）。
   */
  readMenuBottomBarBlurMode: number;
  /**
   * 底栏模糊样式；上游 `readMenuBottomBarBlurStyle: Int = ReadMenuBlurStyle.Solid`（`ReadSettings.kt:104`），
   * 存储键同名（`PreferKey.kt:403`）。0 填充 / 1 渐变（`PreferKey.kt:504-507`）。
   */
  readMenuBottomBarBlurStyle: number;
  /**
   * 底栏按钮是否用液态玻璃表面；上游 `readMenuBottomBarLiquidGlassButtons: Boolean = false`
   * （`ReadSettings.kt:101`），存储键同名（`PreferKey.kt:400`）。
   */
  readMenuBottomBarLiquidGlassButtons: boolean;
  /**
   * 菜单不透明度（0-100）；上游 `readMenuBlurAlpha: Int = 85`（`ReadSettings.kt:106`），
   * 存储键同名（`PreferKey.kt:405`），消费前 `coerceIn(0, 100)`（`ReadBookConfig.kt:110`）。
   * 底栏与顶栏共用同一个字段（`ReadBookMenuBar.kt:482`、`ReadBookMenuBarTitle.kt:95`）。
   */
  readMenuBlurAlpha: number;
  /**
   * 标题栏是否把书名与章节名合并成胶囊；上游 `readMenuTopBarTitleCapsule: Boolean = false`
   * （`ReadSettings.kt:100`），存储键同名（`PreferKey.kt:399`）。
   */
  readMenuTopBarTitleCapsule: boolean;
  /**
   * 标题栏显示方式；上游 `titleBarMode: String = "1"`（`ReadSettings.kt:12`），
   * 存储键同名（`PreferKey.kt:426`）。四值见 `array_values.xml:146-151` 的
   * `title_bar_mode_value`："0" 书名在应用栏 + 章节名在下一行 / "1" 书名独立一行 +
   * 章节名再一行 / "2" 仅书名 / "3" 都不显示（消费点 `ReadBookMenuBarTitle.kt:198-262`）。
   */
  titleBarMode: string;
  /**
   * 标题栏是否精简；上游 `titleBarCompact: Boolean = false`（`ReadSettings.kt:120`），
   * 存储键同名（`PreferKey.kt:418`）。为真时顶栏只保留「更多」按钮
   * （`ReadMenuActionDefs.kt:506`）。
   */
  titleBarCompact: boolean;
  /**
   * 标题栏图标样式；上游 `titleBarIconStyle: Int = 0`（`ReadSettings.kt:91`），
   * 存储键同名（`PreferKey.kt:390`），消费前 `coerceIn(0, 2)`（`ReadBookConfig.kt:101`）。
   * 0 纯色 / 1 色调 / 2 描边。
   */
  titleBarIconStyle: number;
  /**
   * 顶栏模糊模式；上游 `readMenuTopBarBlurMode: Int = ReadMenuBlurMode.None`
   * （`ReadSettings.kt:96`），存储键同名（`PreferKey.kt:395`），夹 0-2（`ReadBookConfig.kt:105`）。
   * 注意与底栏不同：顶栏的开关只认 `Haze = 2`（`SystemMenuPage.kt` TopBarTab）。
   */
  readMenuTopBarBlurMode: number;
  /**
   * 顶栏模糊样式；上游 `readMenuTopBarBlurStyle: Int = ReadMenuBlurStyle.Solid`
   * （`ReadSettings.kt:103`），存储键同名（`PreferKey.kt:402`），夹 0-1（`ReadBookConfig.kt:107`）。
   */
  readMenuTopBarBlurStyle: number;
  /**
   * 顶栏按钮是否用液态玻璃表面；上游 `readMenuTopBarLiquidGlassButtons: Boolean = false`
   * （`ReadSettings.kt:98`），存储键同名（`PreferKey.kt:397`）。
   */
  readMenuTopBarLiquidGlassButtons: boolean;
  /**
   * 顶栏相邻按钮是否合并成一组；上游 `readMenuTopBarMergeButtons: Boolean = false`
   * （`ReadSettings.kt:99`），存储键同名（`PreferKey.kt:398`）。
   */
  readMenuTopBarMergeButtons: boolean;
  /**
   * 菜单工具栏样式；上游 `readBarStyle: Int = 1`（`ReadSettings.kt:69`），
   * `0` 跟随系统 / `1` 跟随阅读背景 / `2` 自定义（`ReadBookConfig.kt:157-177` 的 `resolvedMenuBgColor`）。
   */
  readBarStyle: number;
  /**
   * 调色板样式；上游 `readMenuPaletteStyle: String = ""`（`ReadSettings.kt:109`），
   * 空串表示「跟随系统」，其余取值见 `array_values.xml:101-111` 的 paletteStyle_value。
   */
  readMenuPaletteStyle: string;
  /** 色板来源；上游 `readMenuColorMode: Int = 1`（`ReadSettings.kt:88`），`0` 种子色 / `1` 自定义颜色。 */
  readMenuColorMode: number;
  /**
   * 菜单背景色；上游 `readMenuBgColor: Int = 0`（`ReadSettings.kt:80`），0 表示未设置、
   * 回落主题默认。本地用空串承载「未设置」，与 `normalizeOptionalHexColor` 的语义一致。
   */
  readMenuBgColor: string;
  /** 菜单背景色（夜间）；上游 `readMenuBgColorNight: Int = 0`（`ReadSettings.kt:83`）。 */
  readMenuBgColorNight: string;
  /** 菜单容器色；上游 `readMenuContainerColor: Int = 0`（`ReadSettings.kt:82`），为 0 时回落菜单背景色。 */
  readMenuContainerColor: string;
  /** 菜单容器色（夜间）；上游 `readMenuContainerColorNight: Int = 0`（`ReadSettings.kt:85`）。 */
  readMenuContainerColorNight: string;
  /** 菜单强调色；上游 `readMenuAccentColor: Int = 0`（`ReadSettings.kt:81`），「种子色」项与它共用同一字段。 */
  readMenuAccentColor: string;
  /** 菜单强调色（夜间）；上游 `readMenuAccentColorNight: Int = 0`（`ReadSettings.kt:84`）。 */
  readMenuAccentColorNight: string;
  // 菜单栏边框宽度 0–4，0 表示不显示边框（上游 ReadSettings.kt:111 默认 1、ReadBookConfig.kt:115 夹 0–4）
  readMenuBorderWidth: number;
  // 菜单栏边框颜色日间值，空串表示未设置、回落到主题 outlineVariant（上游 ReadSettings.kt:112）
  readMenuBorderColor: string;
  // 菜单栏边框颜色夜间值（上游 ReadSettings.kt:113）
  readMenuBorderColorNight: string;
  // 菜单模糊半径 0–32（上游 ReadSettings.kt:105 默认 24、ReadBookConfig.kt:109 夹 0–32）
  readMenuBlurRadius: number;
  // 菜单文字与图标颜色日间值，空串表示未设置、回落到主题 onSurface（上游 ReadSettings.kt:86）
  readMenuTextColor: string;
  // 菜单文字与图标颜色夜间值（上游 ReadSettings.kt:87）
  readMenuTextColorNight: string;
  // 菜单模糊层着色日间值，空串表示未设置（上游 ReadSettings.kt:107）
  readMenuBlurColor: string;
  // 菜单模糊层着色夜间值（上游 ReadSettings.kt:108）
  readMenuBlurColorNight: string;
  /** 显示浮动图标（上游 `showTitleBarIcons`，ReadSettings.kt:117，默认 false）。 */
  showTitleBarIcons: boolean;
  /**
   * 浮动图标位置（上游 `titleBarIconPosition`，ReadSettings.kt:116，默认 3）：
   * 0 左上 / 1 右上 / 2 左下 / 3 右下（values-zh-rCN/strings.xml:2486-2489）。
   */
  titleBarIconPosition: number;
  /** 浮动图标液态玻璃按钮（上游 `readMenuFloatingIconLiquidGlass`，ReadSettings.kt:102，默认 false）。 */
  readMenuFloatingIconLiquidGlass: boolean;
  /**
   * 浮动图标行的按钮池。上游 `ReadBookMenuBarFloating.kt:411` 直接读 `menuConfig.titleBarButtons`，
   * 即浮动图标行与顶栏操作按钮同池；本地两份独立保存，默认值同样是 search/autoPage/catalog/voice/settings。
   */
  floatingIcons: ReaderBottomActionConfig[];
  /** 浮动图标自定义图标路径表（`id,path;` 编码），上游 `titleBarCustomIcons`（ReadSettings.kt:115）。 */
  titleBarCustomIcons: string;
  /** 底栏菜单图标自定义路径表（`id,path;` 编码），上游 `readMenuCustomIcons`（ReadSettings.kt:114）。 */
  readMenuCustomIcons: string;
  /**
   * 菜单镜头半径（dp），上游 `readMenuLensRadius`（ReadSettings.kt:110，默认 24，夹 0–48）。
   * 上游只有字段与落库：`grep -rn MenuLensRadius app/src/main/java/io/legado/app/` 全仓
   * 只有 PreferKey / ReadSettingsRepository / ReadSettings / ReadBookConfig / 契约 /
   * ReadConfigUpdateDelegate / 渲染消费，**没有任何 UI 发送点**，因此本地同样只落库、
   * 不上屏（与 KI-A3 `disableReturnKey`、KI-A7 两项振动同一判据）。
   * 上游消费点 `ReadBookMenuBarShared.kt:78 lensRadius = menuConfig.readMenuLensRadius.dp`，
   * 只在 API 33+ 的液态玻璃材质下生效，ArkUI 无对应材质。
   */
  readMenuLensRadius: number;
  /**
   * 阅读栏样式是否跟随页面，上游 `readBarStyleFollowPage`（ReadSettings.kt:68，默认 false）。
   * 上游同样只有字段与落库、没有 UI 发送点（grep 只在 ReadStyleDelegate.kt:446 与
   * ReadConfig.kt:56 的只读快照命中）。它控制的是「文字色/强调色/背景色变化后是否刷新
   * 动作栏」，本地 `ReaderPage.ets:readerMenuBaseColor()` 直接由 `@Prop paperColor` 等
   * 响应式重算，天然等价，因此本地只落库、不加额外开关。
   */
  readBarStyleFollowPage: boolean;
  /**
   * 「更多」面板条目配置（`id,enabled;` 编码），上游 `moreActionsConfig`（ReadSettings.kt:121，默认空串）。
   * 上游空串表示全部默认开启（`ReadButtonConfigDelegate.kt:86-98`），本地运行时真源是
   * `ReaderMoreActionsRepository`（独立 prefs `legado_reader_more_actions`）；本字段是它的
   * 备份投影：写回时由 Index 用 `readerMoreActions` 编码，恢复时再解码回该仓储。
   */
  moreActionsConfig: string;
  /**
   * 「更多」下拉菜单是否显示每项的前置图标，上游 `showMenuIcon`（ReadSettings.kt:119，默认 false）。
   * 上游消费点 `ReadBookMenuBarFloating.kt:174`（`OverflowDropdownMenu` 里 `val showIcon = state.menuConfig.showMenuIcon`，
   * 为 true 才给 `RoundDropdownMenuItem` 传 `leadingIcon`）；设置入口 `MoreConfigSheet.kt:463` 与
   * `ReadConfigScreen.kt:426`（中文串「展示菜单项图标」`values-zh-rCN/strings.xml:1324`）。
   */
  showMenuIcon: boolean;
  /**
   * 顶部工具栏附加区域是否显示，上游 `showReadTitleAddition`（ReadSettings.kt:55，默认 **true**）。
   * 上游只有字段、落库、契约与两处设置界面（`MoreConfigSheet.kt:458` / `ReadConfigScreen.kt:418`），
   * **全仓没有任何渲染消费点**（grep 29 处全是键名/落库/映射/字段/契约/界面/只读快照/单测），
   * 因此本地只做可配 + 落库，不造渲染效果。
   */
  showReadTitleAddition: boolean;
  /**
   * 菜单不透明度 0-100，上游 `menuAlpha`（ReadSettings.kt:13，默认 100）。
   * 上游同样**没有任何渲染消费点**（`ReadBookMenuBar.kt:484-492` 的 `dragMenuAlpha` 与
   * `TextActionSelectionMenu.kt:197` 的 `quickMenuAlpha` 都是局部变量，与设置字段无关；
   * `pref_config_read.xml:53` 那份旧 xml 全仓已无引用），本地只做可落库，不上屏。
   */
  menuAlpha: number;
  readingAnchorEnabled: boolean;
  /** 朗读脱离提示；上游 PreferKey.kt:122 的 readAloudDetachReminderEnabled，默认 false。 */
  readAloudDetachReminderEnabled: boolean;
  swipeToAddBookmark: boolean;
  /** 阅读页书签角标宽度（dp）；0 表示不显示角标，对齐上游 `bookmarkBadgeSize`。 */
  bookmarkBadgeSize: number;
  /** 自定义书签角标图片在应用私有目录的路径；空串表示用默认黄色丝带，对齐上游 `bookmarkBadgeImage`。 */
  bookmarkBadgeImage: string;
  selectText: boolean;
  /**
   * 滑动进度条时震动。上游 ReadSettings.kt:36 `sliderVibrator: Boolean = false`。
   * 注意：上游该开关只有设置项与落库，UI 侧没有任何消费点（全仓 grep sliderVibrator
   * 只命中 PreferKey / ReadSettingsRepository / ReadSettings / MoreConfigSheet /
   * ReadConfig* 这些存储与设置项，feature/reader 里一处都没有），因此本地同样只做到
   * 「可配、落库、随备份走」，不额外发明振动效果——对齐「上游没有就不要这个效果」。
   */
  sliderVibrator: boolean;
  /**
   * 选择正文时震动。上游 ReadSettings.kt:41 `selectVibrator: Boolean = false`，
   * 消费点在 ReaderCanvasSurface.kt:1109（长按选中首个词）与 :1225（拖动手柄改变选区），
   * 由 ReadBookRouteScreen.kt:755 以 `selectionHapticsEnabled` 传入。
   */
  selectVibrator: boolean;
  /**
   * 中文简繁体转换档位，对齐上游 ReadSettings.kt:118 `chineseConverterType: Int = 0`：
   * 0 = 不转换、1 = 繁体转简体、2 = 简体转繁体（上游 arrays.xml 的 chinese_mode 三档，
   * 设置项在 ui/book/read/sheet/TypographyTabs.kt:310-321）。
   */
  chineseConverterType: number;
  /**
   * 正文日间颜色，对齐上游 ReadBookConfig.kt:55 `textColor`（`durConfig.curTextColor()`）。
   * 上游可配任意色，默认取自样式里的 textColor；本地为空串时回落到既有硬编码色。
   */
  textColor: string;
  /** 正文夜间颜色，对齐上游 ReadBookConfig.kt:56 `textColorNight`（异常时上游回落 0xFFADADAD）。 */
  textColorNight: string;
  /**
   * 正文强调色，对齐上游 ReadBookConfig.kt:62 `textAccentColor`（默认 #834E00，夜间 #FE4D55）。
   * 上游消费点：ReaderCanvasSurface.kt:2044 把链接、搜索结果、朗读中段落的文字色换成强调色。
   */
  textAccentColor: string;
  textAccentColorNight: string;
  /**
   * 自定义背景颜色，对齐上游 ReadBookConfig.kt:537 `bgStr` / `bgStrNight`。
   * 空串表示没有自定义，沿用 paperIndex 指向的六个内置方案。
   */
  bgStr: string;
  bgStrNight: string;
  /** 背景类型，对齐上游 ReadBookConfig.kt:549：0 = 颜色、2 = 自选图片（1 的 assets 图本地没有）。 */
  bgType: number;
  bgTypeNight: number;
  /** 背景不透明度百分比，对齐上游 ReadBookConfig.kt:548 `bgAlpha`（默认 100，0..100）。 */
  bgAlpha: number;
  /** 白天是否用暗色状态栏图标，对齐上游 ReadBookConfig.kt:552 `darkStatusIcon`。 */
  darkStatusIcon: boolean;
  darkStatusIconNight: boolean;
  /**
   * 标题位置模式，对齐上游 help/config/ReadBookConfig.kt:267 `titleMode`（默认 0）：
   * 0 = 居左、1 = 居中、2 = 隐藏。
   */
  titleMode: number;
  /**
   * 标题字号，对齐上游 ReadBookConfig.kt:269 `titleSize`（默认 4）。
   * 相对模式是「相对正文的偏移」，绝对模式是「绝对 sp」，由 titleSizeRelative 决定。
   */
  titleSize: number;
  /**
   * 标题字号是否相对正文，对齐上游 ReadBookConfig.kt:270 `titleSizeRelative`。
   * 上游该字段可为 null，null 时按旧约定自动识别：`titleSize < 8` 视为相对（ReadBookConfig.kt:669）。
   * 本地没有 null 语义，用显式布尔值 + 默认 true 表达「沿用旧约定识别的结果」。
   */
  titleSizeRelative: boolean;
  /** 标题上间距，对齐上游 ReadBookConfig.kt:298 `titleTopSpacing`（默认 0）。 */
  titleTopSpacing: number;
  /** 标题下间距，对齐上游 ReadBookConfig.kt:301 `titleBottomSpacing`（默认 0）。 */
  titleBottomSpacing: number;
  /**
   * 标题日间/夜间颜色，对齐上游 ReadBookConfig.kt:304/:307 `titleColor`/`titleColorNight`。
   * 上游默认 0（未设置），此时回落正文色（LegacyReaderPaginationStyleFactory.kt:52
   * `resolvedTitleColor.takeIf { it != 0 } ?: bodyStyle.colorArgb`）；本地同样用空串表示回落。
   */
  titleColor: string;
  titleColorNight: string;
  /** 标题字重，对齐上游 ReadBookConfig.kt:228 `titleBold`（默认 500，口径同 textBold）。 */
  titleBold: number;
  /** 标题行距附加，对齐上游 ReadBookConfig.kt:255 `titleLineSpacingExtra`（默认 12，按十分之一行高）。 */
  titleLineSpacingExtra: number;
  /** 标题行距子项，对齐上游 ReadBookConfig.kt:258 `titleLineSpacingSub`（默认 12）。 */
  titleLineSpacingSub: number;
  /** 标题分段模式，对齐上游 ReadBookConfig.kt:280 `titleSegType`（默认 0）：0 不分段/1 按字数/2 按分隔符/3 按正则。 */
  titleSegType: number;
  /** 标题分段缩放，对齐上游 ReadBookConfig.kt:283 `titleSegScaling`（默认 1f，负值非法回落 1、上限 2）。 */
  titleSegScaling: number;
  /** 标题分段起始位置，对齐上游 ReadBookConfig.kt:287 `titleSegDistance`（默认 4）。 */
  titleSegDistance: number;
  /** 标题分段识别字符，对齐上游 ReadBookConfig.kt:290 `titleSegFlag`（默认空串）。 */
  titleSegFlag: string;
  maxLengthWithNoToc: number;
  eyeProtectionEnabled: boolean;
  eyeProtectionAutoNight: boolean;
  eyeProtectionSchedule: boolean;
  eyeProtectionIntensity: number;
  eyeProtectionStartTime: string;
  eyeProtectionEndTime: string;
}

export interface ReaderBottomActionConfig {
  id: string;
  enabled: boolean;
}

/**
 * 页眉/页脚默认值取上游「无数据」那一层：`assets/defaultData/readConfig.json` 第 0 份预设。
 * 即左侧章名(1)、右侧时间(2)、页脚左侧书名(7)、页脚右侧页码/总数(6)，且页眉有分割线。
 * 上游 ReadTipType 取值见 `constant/ReadTipType.kt`。
 */
export const DEFAULT_READER_INFO_SETTINGS: ReaderInfoSettings = {
  headerMode: 0,
  footerMode: 0,
  showHeaderLine: true,
  showFooterLine: true,
  tipHeaderLeft: 1,
  tipHeaderMiddle: 0,
  tipHeaderRight: 2,
  tipFooterLeft: 7,
  tipFooterMiddle: 0,
  tipFooterRight: 6,
  customTipHeaderLeft: '',
  customTipHeaderMiddle: '',
  customTipHeaderRight: '',
  customTipFooterLeft: '',
  customTipFooterMiddle: '',
  customTipFooterRight: '',
  headerFont: '',
  footerFont: '',
  headerFontSize: 12,
  footerFontSize: 12,
  applyHeaderStyle: true,
  tipHeaderColor: 0,
  tipHeaderColorNight: 0,
  tipFooterColor: 0,
  tipFooterColorNight: 0,
  tipDividerColor: -1
};

export const READER_CLICK_REGION_ACTIONS: string[] = [
  '无操作', '菜单', '下一页', '上一页', '下一章', '上一章', '朗读上一段', '朗读下一段',
  '添加书签', '编辑内容', '替换(启用/禁用)', '目录', '全文搜索', '同步阅读进度', '朗读暂停/继续'
];
export const READER_CLICK_REGION_DEFAULTS: string[] = [
  '上一页', '上一页', '下一页', '上一页', '菜单', '下一页', '上一页', '下一页', '下一页'
];

export type ReaderControlKind = 'download' | 'refresh' | 'change_source' | 'audio_download' |
  'source_custom_button' | 'toc_rule' | 'charset' | 'source_login' | 'source_pay' | 'edit_source' |
  'disable_source' | 'ai_chat' | 'ai_summary' | 'ai_rewrite' | 'more_actions' |
  'search' | 'autoPage' | 'catalog' | 'voice' | 'eye_protection' | 'settings' | 'addBookmark' |
  'theme' | 'prev_chapter' | 'next_chapter' | 'replace' | 'replace_badge' | 'translate' |
  'refresh_current' | 'multi_role_read' | 'multi_role_cast' | 'cast_table' | 'ai_cast';

export interface ReaderActionOption {
  id: ReaderControlKind;
  label: string;
  scopeLabel: string;
  migrated: boolean;
}

// 按 Android ReadMenuActionIds 顺序保留完整配置池；执行状态由 ReaderPage 如实处理。
export const READER_ACTION_OPTIONS: ReaderActionOption[] = [
  { id: 'download', label: '离线缓存', scopeLabel: '仅网络书', migrated: true },
  { id: 'refresh', label: '刷新', scopeLabel: '仅网络书', migrated: true },
  { id: 'change_source', label: '换源', scopeLabel: '仅网络书', migrated: true },
  { id: 'audio_download', label: '听书下载', scopeLabel: '', migrated: false },
  { id: 'source_custom_button', label: '书源自定义按钮', scopeLabel: '仅支持该按钮的网络书', migrated: false },
  { id: 'toc_rule', label: 'TXT目录规则', scopeLabel: '仅本地TXT', migrated: false },
  { id: 'charset', label: '设置编码', scopeLabel: '仅本地书', migrated: true },
  // 上游 `ReadMenuActionDefs.kt:53-68` 的 `ReadBookTopBarOnlyActionIds` 第 8-11 位，
  // 只进顶栏/浮动图标行/底栏/更多操作四处的配置池，适用条件见 `isReadMenuActionApplicable`。
  { id: 'source_login', label: '登录', scopeLabel: '仅在线书籍', migrated: true },
  { id: 'source_pay', label: '购买', scopeLabel: '仅在线书籍', migrated: true },
  { id: 'edit_source', label: '编辑源', scopeLabel: '仅在线书籍', migrated: true },
  { id: 'disable_source', label: '禁用源', scopeLabel: '仅在线书籍', migrated: true },
  // 上游 `ReadBookButtonIds` 首位 ai_chat，点击派 `ReadBookIntent.OpenAiChat`。
  { id: 'ai_chat', label: 'AI 对话', scopeLabel: '', migrated: true },
  { id: 'ai_summary', label: '章节总结', scopeLabel: '', migrated: false },
  { id: 'ai_rewrite', label: '文本改写', scopeLabel: '', migrated: false },
  { id: 'more_actions', label: '更多操作', scopeLabel: '', migrated: true },
  { id: 'search', label: '全文搜索', scopeLabel: '', migrated: true },
  { id: 'autoPage', label: '自动翻页', scopeLabel: '', migrated: true },
  { id: 'catalog', label: '目录', scopeLabel: '', migrated: true },
  { id: 'voice', label: '朗读', scopeLabel: '', migrated: false },
  { id: 'eye_protection', label: '护眼模式', scopeLabel: '', migrated: false },
  { id: 'settings', label: '设置', scopeLabel: '', migrated: true },
  { id: 'addBookmark', label: '添加书签', scopeLabel: '', migrated: true },
  { id: 'theme', label: '日夜切换', scopeLabel: '', migrated: true },
  { id: 'prev_chapter', label: '上一章', scopeLabel: '', migrated: true },
  { id: 'next_chapter', label: '下一章', scopeLabel: '', migrated: true },
  { id: 'replace', label: '文本处理', scopeLabel: '', migrated: true },
  { id: 'replace_badge', label: '文本处理标记', scopeLabel: '', migrated: false },
  { id: 'translate', label: '翻译', scopeLabel: '', migrated: false },
  { id: 'refresh_current', label: '刷新当前章节', scopeLabel: '', migrated: true },
  { id: 'multi_role_read', label: '多人朗读', scopeLabel: '', migrated: false },
  { id: 'multi_role_cast', label: '多人配音', scopeLabel: '', migrated: false },
  { id: 'cast_table', label: '配音表', scopeLabel: '', migrated: false },
  { id: 'ai_cast', label: 'AI角色配音', scopeLabel: '', migrated: false }
];

const DEFAULT_ENABLED_READER_ACTIONS: string[] = ['search', 'autoPage', 'catalog', 'voice', 'settings'];

export const READER_LOCAL_BOTTOM_ACTION_DEFAULTS: ReaderBottomActionConfig[] = READER_ACTION_OPTIONS.map(
  (option: ReaderActionOption): ReaderBottomActionConfig => ({
    id: option.id,
    enabled: DEFAULT_ENABLED_READER_ACTIONS.includes(option.id)
  })
);

const DEFAULT_ENABLED_READER_TOP_ACTIONS: string[] = [
  'download', 'refresh', 'change_source', 'toc_rule', 'charset', 'more_actions'
];

/**
 * 动作适用性判定需要的书籍/书源状态。
 * 对齐上游 `ReadBookUiState` 里 `isLocalBook` / `bookSource` / `chapterPayable` 三个来源
 * （`ReadMenuActionDefs.kt:104-116`）。
 */
export interface ReaderActionContext {
  /** 上游 `state.isLocalBook`。 */
  isLocalBook: boolean;
  /** 上游 `state.bookSource?.customButton == true`；没有书源时 false。 */
  sourceCustomButton: boolean;
  /** 上游 `state.bookSource?.loginUrl`；没有书源或没配登录地址时为空串。 */
  sourceLoginUrl: string;
  /** 上游 `state.chapterPayable`（`ReaderChapterInput.isPayable`）。 */
  chapterPayable: boolean;
  /** 本地书格式；上游 `state.isLocalTxt` 由它推出。 */
  format?: string;
}

/**
 * 动作是否适用，逐条对齐上游 `isReadMenuActionApplicable`（`ReadMenuActionDefs.kt:104-116`）。
 * 顶栏、浮动图标行、底栏、「更多操作」四处共用这一个判定，与上游「避免两处判定不一致」同口径。
 */
export function isReaderActionApplicable(id: ReaderControlKind, context: ReaderActionContext): boolean {
  if (id === 'source_custom_button') {
    return !context.isLocalBook && context.sourceCustomButton;
  }
  if (id === 'change_source' || id === 'refresh' || id === 'download') {
    return !context.isLocalBook;
  }
  if (id === 'source_login') {
    return !context.isLocalBook && context.sourceLoginUrl.length > 0;
  }
  if (id === 'source_pay') { return context.chapterPayable; }
  if (id === 'edit_source' || id === 'disable_source') { return !context.isLocalBook; }
  if (id === 'toc_rule') { return context.isLocalBook && context.format === 'txt'; }
  if (id === 'charset') { return context.isLocalBook; }
  return true;
}

export function getReaderActionScopeLabel(id: ReaderControlKind): string {
  const option = READER_ACTION_OPTIONS.find((item: ReaderActionOption) => item.id === id);
  return option?.scopeLabel ?? '';
}

export function isReaderActionMigrated(id: ReaderControlKind): boolean {
  const option = READER_ACTION_OPTIONS.find((item: ReaderActionOption) => item.id === id);
  return option?.migrated ?? false;
}

export const READER_LOCAL_TOP_ACTION_DEFAULTS: ReaderBottomActionConfig[] = READER_ACTION_OPTIONS.map(
  (option: ReaderActionOption): ReaderBottomActionConfig => ({
    id: option.id,
    enabled: DEFAULT_ENABLED_READER_TOP_ACTIONS.includes(option.id)
  })
);

/**
 * 一个阅读背景样式，对应上游 `ReadStyleItem`（`domain/model/settings/ReadStyleState.kt:21`）里
 * 与背景有关的那几个字段。
 *
 * 上游的 `ReadStyleItem` 还带 `bgType`/`*EInk` 等字段：本地 `bgType` 与正文文字颜色
 * 是全局单份（`bgStr`/`bgType`/`textColor`，见 `ReaderSettingsSnapshot`），不随样式独立。
 * 这里多带两个文字色，只驱动背景样式卡片标签的字体色（对齐上游 `readStyleTextColor`，
 * `ui/book/read/sheet/ThemeListContent.kt:869`），正文文字色仍是全局单份。
 */
export interface ReaderBackgroundStyle {
  /** 稳定身份。拖动排序、删除后选中项要跟着走，靠名字会认错（允许重名）。 */
  id: string;
  name: string;
  dayColor: string;
  nightColor: string;
  /** 日间文字色。上游 ReadStyleItem.textColor（ReadStyleState.kt:30），只驱动卡片标签。 */
  textColor: string;
  /** 夜间文字色。上游 ReadStyleItem.textColorNight（同上 :31）。 */
  textColorNight: string;
}

/**
 * 前这么多份是内置预设：不可删、不可拖、不可勾选。
 * 对齐上游 `READ_STYLE_PRESET_COUNT`（`ReadStyleState.kt:41`）——预设是「配置缺斤少两时的补齐来源」，
 * 位置与数量都不能变。注意默认列表是 6 份（`readConfig.json` 就是 6 条），
 * 所以第 6 份「预设5」在上游也算自建、可删，这里保持一致。
 */
export const READER_STYLE_PRESET_COUNT: number = 5;

/**
 * 新建样式的默认背景色。取上游 `ReadBookConfig.Config()` 的构造默认值
 * （`ReadBookConfig.kt:537-539`：`bgStr = "#EEEEEE"`、`bgStrNight = "#000000"`），
 * `asNewStyle()` 就是靠「回到构造默认值」实现「新样式不继承任何背景」的。
 */
export const READER_STYLE_NEW_DAY_COLOR: string = '#EEEEEE';
export const READER_STYLE_NEW_NIGHT_COLOR: string = '#000000';
/** 新样式文字色，取上游 ReadBookConfig.kt:555-556 的全局默认 #3E3D3B / #ADADAD。 */
export const READER_STYLE_NEW_TEXT_COLOR: string = '#3E3D3B';
export const READER_STYLE_NEW_TEXT_COLOR_NIGHT: string = '#ADADAD';

// 来源于 Android 原项目 assets/defaultData/readConfig.json 的六个默认阅读样式。
export const READER_BACKGROUND_STYLES: ReaderBackgroundStyle[] = [
  { id: 'preset-0', name: '微信读书', dayColor: '#ffc0edc6', nightColor: '#000000',
    textColor: '#ff0b0b0b', textColorNight: '#ADADAD' },
  { id: 'preset-1', name: '预设1', dayColor: '#FFFFFF', nightColor: '#000000',
    textColor: '#000000', textColorNight: '#FFFFFF' },
  { id: 'preset-2', name: '预设2', dayColor: '#DDC090', nightColor: '#3C3F43',
    textColor: '#3E3422', textColorNight: '#DCDFE1' },
  { id: 'preset-3', name: '预设3', dayColor: '#C2D8AA', nightColor: '#3C3F43',
    textColor: '#596C44', textColorNight: '#88C16F' },
  { id: 'preset-4', name: '预设4', dayColor: '#DBB8E2', nightColor: '#3C3F43',
    textColor: '#68516C', textColorNight: '#F6AEAE' },
  { id: 'preset-5', name: '预设5', dayColor: '#ABCEE0', nightColor: '#3C3F43',
    textColor: '#3D4C54', textColorNight: '#90BFF5' }
];

/** 复制一份样式列表，避免 @State 直接持有常量数组实例后被就地改写。 */
export function copyReaderBackgroundStyles(styles: ReaderBackgroundStyle[]): ReaderBackgroundStyle[] {
  return styles.map((style: ReaderBackgroundStyle): ReaderBackgroundStyle => ({
    id: style.id,
    name: style.name,
    dayColor: style.dayColor,
    nightColor: style.nightColor,
    textColor: style.textColor,
    textColorNight: style.textColorNight
  }));
}

export class ReaderSettingsRepository {
  private static readonly preferenceName: string = 'legado_reader_settings';
  /**
   * `adaptSpecialStyle` 的进程内快照，供拿不到 Context 的调用方同步读取。
   *
   * 上游 `readSettingsGateway.currentSettings` 是全局单例，`BookContent.analyzeContent`（抓取侧）
   * 直接同步读它；本地设置存在 preferences 里、读要 Context 且是异步的，而正文抓取
   * （`WebBookService.getContent`）没有 Context 也不该为一次读设置去开库。
   * 所以 `load`/`save` 各写一份到这里，读侧同步取——语义与上游单例一致，只是快照时机明确。
   * 默认 `true` 对齐上游 `ReadSettings.adaptSpecialStyle: Boolean = true`（`ReadSettings.kt:18`）。
   */
  private static adaptSpecialStyleSnapshot: boolean = true;
  private static saveQueue: Promise<void> = Promise.resolve();

  static async load(context: Context): Promise<ReaderSettingsSnapshot> {
    const defaults: ReaderSettingsSnapshot = {
      paddingSettings: copyReaderPaddingSettings(DEFAULT_READER_PADDING_SETTINGS),
      headerMode: DEFAULT_READER_INFO_SETTINGS.headerMode,
      footerMode: DEFAULT_READER_INFO_SETTINGS.footerMode,
      showHeaderLine: DEFAULT_READER_INFO_SETTINGS.showHeaderLine,
      showFooterLine: DEFAULT_READER_INFO_SETTINGS.showFooterLine,
      tipHeaderLeft: DEFAULT_READER_INFO_SETTINGS.tipHeaderLeft,
      tipHeaderMiddle: DEFAULT_READER_INFO_SETTINGS.tipHeaderMiddle,
      tipHeaderRight: DEFAULT_READER_INFO_SETTINGS.tipHeaderRight,
      tipFooterLeft: DEFAULT_READER_INFO_SETTINGS.tipFooterLeft,
      tipFooterMiddle: DEFAULT_READER_INFO_SETTINGS.tipFooterMiddle,
      tipFooterRight: DEFAULT_READER_INFO_SETTINGS.tipFooterRight,
      customTipHeaderLeft: DEFAULT_READER_INFO_SETTINGS.customTipHeaderLeft,
      customTipHeaderMiddle: DEFAULT_READER_INFO_SETTINGS.customTipHeaderMiddle,
      customTipHeaderRight: DEFAULT_READER_INFO_SETTINGS.customTipHeaderRight,
      customTipFooterLeft: DEFAULT_READER_INFO_SETTINGS.customTipFooterLeft,
      customTipFooterMiddle: DEFAULT_READER_INFO_SETTINGS.customTipFooterMiddle,
      customTipFooterRight: DEFAULT_READER_INFO_SETTINGS.customTipFooterRight,
      headerFont: DEFAULT_READER_INFO_SETTINGS.headerFont,
      footerFont: DEFAULT_READER_INFO_SETTINGS.footerFont,
      headerFontSize: DEFAULT_READER_INFO_SETTINGS.headerFontSize,
      footerFontSize: DEFAULT_READER_INFO_SETTINGS.footerFontSize,
      applyHeaderStyle: DEFAULT_READER_INFO_SETTINGS.applyHeaderStyle,
      tipHeaderColor: DEFAULT_READER_INFO_SETTINGS.tipHeaderColor,
      tipHeaderColorNight: DEFAULT_READER_INFO_SETTINGS.tipHeaderColorNight,
      tipFooterColor: DEFAULT_READER_INFO_SETTINGS.tipFooterColor,
      tipFooterColorNight: DEFAULT_READER_INFO_SETTINGS.tipFooterColorNight,
      tipDividerColor: DEFAULT_READER_INFO_SETTINGS.tipDividerColor,
      fontSize: 24,
      paragraphSpacing: 6,
      lineSpacing: 10,
      letterSpacing: 0,
      paragraphIndent: '　　',
      textFont: '',
      titleFont: '',
      systemTypefaces: 0,
      fontFolder: '',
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
      themeGridColumns: 4,
      dayPaperIndex: 0,
      nightPaperIndex: 0,
      // 首次启动用内置六份样式；用户之后增删的结果会整表存进 preferences。
      backgroundStyles: copyReaderBackgroundStyles(READER_BACKGROUND_STYLES),
      readerNightMode: true,
      shareLayout: false,
      showBottomActionText: false,
      bottomIconStyle: 0,
      bottomItemsPerRow: 5,
      bottomRowCount: 1,
      bottomActions: READER_LOCAL_BOTTOM_ACTION_DEFAULTS.map(
        (item: ReaderBottomActionConfig): ReaderBottomActionConfig => ({ id: item.id, enabled: item.enabled })
      ),
      topActions: READER_LOCAL_TOP_ACTION_DEFAULTS.map(
        (item: ReaderBottomActionConfig): ReaderBottomActionConfig => ({ id: item.id, enabled: item.enabled })
      ),
      progressBehavior: 'page',
      readSliderMode: '0',
      pageTouchSlop: 0,
      lastMarkingStyle: '',
      tocUseReplace: false,
      tocShowWordCount: true,
      clickImageBehavior: '2',
      clickRegionActions: [...READER_CLICK_REGION_DEFAULTS],
      hideStatusBar: false,
      hideNavigationBar: false,
      showQuickActions: false,
      autoReadSpeed: 10,
      pageAnimation: 0,
      pageAnimationEInk: 4,
      animationSpeed: 2,
      screenOrientation: '0',
      keepLight: '0',
      volumeKeyPage: true,
      volumeKeyPageOnPlay: true,
      keyPageOnLongPress: false,
      noAnimScrollPage: false,
      // 上游默认值：prevKeys/nextKeys 空串、mouseWheelPage 开（ReadSettings.kt:28/60/61）
      prevKeys: '',
      nextKeys: '',
      mouseWheelPage: true,
      // 上游默认值：expandTextMenu 关、showSelectMenuIcon 开、textSelectMenuConfig 空串（ReadSettings.kt:51-53）
      expandTextMenu: false,
      showSelectMenuIcon: true,
      textSelectMenuConfig: '',
      // 上游默认值是字符串 "0"，不是数字（ReadSettings.kt:26）。
      doubleHorizontalPage: '0',
  autoSuggestDayNight: false,
  disableReturnKey: false,
  // 上游两个换源开关默认都开（ReadSettings.kt:15 / :42）。
  autoChangeSource: true,
  defaultSourceChangeAll: true,
  // 上游默认亮度 100（ReadSettings.kt:22），亮度条默认不显示、竖排时贴右侧。
  readBrightness: 100,
  showBrightnessView: '0',
  brightnessVwPos: '1',
  brightnessAuto: true,
  // 上游默认：正文行高适配开、中文分行关、避让缺口关、适配特殊样式开（ReadSettings.kt:11-19）。
  readBodyToLh: true,
  useZhLayout: false,
  paddingDisplayCutouts: false,
  adaptSpecialStyle: true,
      // 底栏外观六项默认值对齐上游 ReadSettings.kt:94-106。
      readMenuBottomCornerRadius: 32,
      readMenuFloatingBottomBar: true,
      readMenuBottomBarBlurMode: 0,
      readMenuBottomBarBlurStyle: 0,
      readMenuBottomBarLiquidGlassButtons: false,
      readMenuBlurAlpha: 85,
      // 标题栏形态八项默认值对齐上游 ReadSettings.kt:12/91/96/98-100/103/120。
      readMenuTopBarTitleCapsule: false,
      titleBarMode: '1',
      titleBarCompact: false,
      titleBarIconStyle: 0,
      readMenuTopBarBlurMode: 0,
      readMenuTopBarBlurStyle: 0,
      readMenuTopBarLiquidGlassButtons: false,
      readMenuTopBarMergeButtons: false,
      // 配色七项默认值对齐上游 ReadSettings.kt:69/88/80-85/109。
      readBarStyle: 1,
      readMenuPaletteStyle: '',
      readMenuColorMode: 1,
      readMenuBgColor: '',
      readMenuBgColorNight: '',
      readMenuContainerColor: '',
      readMenuContainerColorNight: '',
      readMenuAccentColor: '',
      readMenuAccentColorNight: '',
      // 边框与模糊七项默认值对齐上游 ReadSettings.kt:86-87/105/107-108/111-113。
      readMenuBorderWidth: 1,
      readMenuBorderColor: '',
      readMenuBorderColorNight: '',
      readMenuBlurRadius: 24,
      readMenuTextColor: '',
      readMenuTextColorNight: '',
      readMenuBlurColor: '',
      readMenuBlurColorNight: '',
      // 浮动图标四项默认值对齐上游 ReadSettings.kt:102/114-117。
      showTitleBarIcons: false,
      titleBarIconPosition: 3,
      readMenuFloatingIconLiquidGlass: false,
      floatingIcons: READER_LOCAL_BOTTOM_ACTION_DEFAULTS.map(
        (item: ReaderBottomActionConfig): ReaderBottomActionConfig => ({ id: item.id, enabled: item.enabled })
      ),
      titleBarCustomIcons: '',
      readMenuCustomIcons: '',
      // 菜单镜头半径默认 24（上游 ReadSettings.kt:110）；另两项上游默认 false / 空串。
      readMenuLensRadius: 24,
      readBarStyleFollowPage: false,
      moreActionsConfig: '',
      // 「展示菜单项图标」默认 false、「展示顶部工具栏附加区域」默认 true、「菜单不透明度」默认 100（ReadSettings.kt:119/55/13）
      showMenuIcon: false,
      showReadTitleAddition: true,
      menuAlpha: 100,
      readingAnchorEnabled: true,
      readAloudDetachReminderEnabled: false,
      swipeToAddBookmark: false,
      // 与上游 ReadSettings.bookmarkBadgeSize 默认值一致（10dp）。
      bookmarkBadgeSize: 10,
      // 上游 ReadSettings.bookmarkBadgeImage 默认空串，即使用默认丝带。
      bookmarkBadgeImage: '',
      selectText: true,
      sliderVibrator: false,
      selectVibrator: false,
      // 上游 ReadSettings.chineseConverterType 默认 0（不转换）。
      chineseConverterType: 0,
      // 正文颜色取上游无数据层的 readConfig.json[0]（#ff0b0b0b / #ADADAD）。
      textColor: '#ff0b0b0b',
      textColorNight: '#ADADAD',
      // 上游 ReadBookConfig.kt:558-559 的默认强调色。
      textAccentColor: '#834E00',
      textAccentColorNight: '#FE4D55',
      // 上游无数据层的背景色本身就是颜色值（readConfig.json[0]）；bgStr 非空时优先于 paperIndex。
      bgStr: '#ffc0edc6',
      bgStrNight: '#000000',
      bgType: 0,
      bgTypeNight: 0,
      // 上游 ReadBookConfig.kt:548 默认 100（完全不透明）。
      bgAlpha: 100,
      // 上游 ReadBookConfig.kt:552-553：白天用暗色状态栏图标，夜间不用。
      darkStatusIcon: true,
      darkStatusIconNight: false,
      // 标题排版默认值全部取上游 ReadBookConfig.kt:596-608 的声明值。
      // titleSize 默认 4 + titleSizeRelative 默认 true，等价于本地原先的「正文 + 4」。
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
      maxLengthWithNoToc: 3000,
      eyeProtectionEnabled: false,
      eyeProtectionAutoNight: false,
      eyeProtectionSchedule: false,
      eyeProtectionIntensity: 50,
      eyeProtectionStartTime: '22:00',
      eyeProtectionEndTime: '07:00'
    };
    try {
      const store = await preferences.getPreferences(context, ReaderSettingsRepository.preferenceName);
      const fontSizeValue = await store.get('fontSize', defaults.fontSize);
      const paragraphSpacingValue = await store.get('paragraphSpacing', defaults.paragraphSpacing);
      const lineSpacingValue = await store.get('lineSpacingExtra', defaults.lineSpacing);
      const letterSpacingValue = await store.get('letterSpacing', defaults.letterSpacing);
      const paragraphIndentValue = await store.get('paragraphIndent', defaults.paragraphIndent);
      const textFontValue = await store.get('textFont', defaults.textFont);
      const titleFontValue = await store.get('titleFont', defaults.titleFont);
      const systemTypefacesValue = await store.get('system_typefaces', defaults.systemTypefaces);
      const fontFolderValue = await store.get('fontFolder', defaults.fontFolder);
      const textItalicValue = await store.get('textItalic', defaults.textItalic);
      const textBoldValue = await store.get('textBold', defaults.textBold);
      const textShadowValue = await store.get('textShadow', defaults.textShadow);
      const shadowRadiusValue = await store.get('shadowRadius', defaults.shadowRadius);
      const shadowDxValue = await store.get('shadowDx', defaults.shadowDx);
      const shadowDyValue = await store.get('shadowDy', defaults.shadowDy);
      const textShadowColorValue = await store.get('shadowColor', defaults.textShadowColor);
      const textShadowColorNightValue = await store.get('shadowColorN', defaults.textShadowColorN);
      const underlineValue = await store.get('underline', defaults.underline);
      const dottedLineValue = await store.get('dottedLine', defaults.dottedLine);
      const underlineColorValue = await store.get('underlineColor', defaults.underlineColor);
      const underlineColorNightValue = await store.get('underlineColorNight', defaults.underlineColorNight);
      const underlineHeightValue = await store.get('underlineHeight', defaults.underlineHeight);
      const underlinePaddingValue = await store.get('underlinePadding', defaults.underlinePadding);
      const underlineExtendValue = await store.get('underlineExtend', defaults.underlineExtend);
      const useUnderlineValue = await store.get('useUnderline', defaults.useUnderline);
      const readUrlInBrowserValue = await store.get('readUrlInBrowser', defaults.readUrlInBrowser);
      const useNewTocSheetValue = await store.get('useNewTocSheet', defaults.useNewTocSheet);
      const optimizeRenderValue = await store.get('optimizeRender', defaults.optimizeRender);
      const dottedBaseValue = await store.get('dottedBase', defaults.dottedBase);
      const dottedRatioValue = await store.get('dottedRatio', defaults.dottedRatio);
      const textFullJustifyValue = await store.get('textFullJustify', defaults.textFullJustify);
      const textBottomJustifyValue = await store.get('textBottomJustify', defaults.textBottomJustify);
      const paperIndexValue = await store.get('paperIndex', defaults.paperIndex);
      const themeGridColumnsValue = await store.get('themeGridColumns', defaults.themeGridColumns);
      // 区分「从没存过」与「存过 0」：前者是全新安装，应当直接用默认样式下标 0；
      // 后者才需要走下面的旧索引迁移，否则新装的用户会被迁移表推到 1。
      const hasStoredPaperIndex = await store.has('paperIndex');
      const styleVersionValue = await store.get('paperStyleVersion', 0);
      const backgroundStylesValue = await store.get('backgroundStyles',
        ReaderSettingsRepository.encodeBackgroundStyles(defaults.backgroundStyles));
      const dayPaperIndexValue = await store.get('dayPaperIndex', paperIndexValue);
      const nightPaperIndexValue = await store.get('nightPaperIndex', paperIndexValue);
      const nightModeValue = await store.get('readerNightMode', defaults.readerNightMode);
      const shareLayoutValue = await store.get('shareLayout', defaults.shareLayout);
      const bottomActionTextValue = await store.get('showBottomActionText', defaults.showBottomActionText);
      const bottomIconStyleValue = await store.get('bottomIconStyle', defaults.bottomIconStyle);
      const bottomItemsPerRowValue = await store.get('bottomItemsPerRow', defaults.bottomItemsPerRow);
      const bottomRowCountValue = await store.get('bottomRowCount', defaults.bottomRowCount);
      const bottomActionsValue = await store.get('bottomActions', ReaderSettingsRepository.encodeBottomActions(defaults.bottomActions));
      const topActionsValue = await store.get('topActions', ReaderSettingsRepository.encodeTopActions(defaults.topActions));
      const progressBehaviorValue = await store.get('progressBehavior', defaults.progressBehavior);
      const readSliderModeValue = await store.get('readSliderMode', defaults.readSliderMode);
      const pageTouchSlopValue = await store.get('pageTouchSlop', defaults.pageTouchSlop);
    const lastMarkingStyleValue = await store.get('lastMarkingStyle', defaults.lastMarkingStyle);
      const tocUseReplaceValue = await store.get('tocUiUseReplace', defaults.tocUseReplace);
      const tocShowWordCountValue = await store.get('tocCountWords', defaults.tocShowWordCount);
      const clickImageBehaviorValue = await store.get('clickImgWay', defaults.clickImageBehavior);
      const clickRegionActionsValue = await store.get('clickRegionActions', JSON.stringify(defaults.clickRegionActions));
      const hideStatusBarValue = await store.get('hideStatusBar', defaults.hideStatusBar);
      const hideNavigationBarValue = await store.get('hideNavigationBar', defaults.hideNavigationBar);
      const quickActionsValue = await store.get('showQuickActions', defaults.showQuickActions);
      const autoReadSpeedValue = await store.get('autoReadSpeed', defaults.autoReadSpeed);
      const pageAnimationValue = await store.get('pageAnimation', defaults.pageAnimation);
      const pageAnimationEInkValue = await store.get('pageAnimationEInk', defaults.pageAnimationEInk);
      const animationSpeedValue = await store.get('animationSpeed', defaults.animationSpeed);
      const screenOrientationValue = await store.get('screenOrientation', defaults.screenOrientation);
      const keepLightValue = await store.get('keep_light', defaults.keepLight);
      const volumeKeyPageValue = await store.get('volumeKeyPage', defaults.volumeKeyPage);
      const volumeKeyPageOnPlayValue = await store.get('volumeKeyPageOnPlay', defaults.volumeKeyPageOnPlay);
      const keyPageOnLongPressValue = await store.get('keyPageOnLongPress', defaults.keyPageOnLongPress);
      const noAnimScrollPageValue = await store.get('noAnimScrollPage', defaults.noAnimScrollPage);
      // 存储键沿用上游偏好键名 prevKeyCodes / nextKeyCodes（PreferKey.kt:48-49），备份才能互通
      const prevKeysValue = await store.get('prevKeyCodes', defaults.prevKeys);
      const nextKeysValue = await store.get('nextKeyCodes', defaults.nextKeys);
      const mouseWheelPageValue = await store.get('mouseWheelPage', defaults.mouseWheelPage);
      const expandTextMenuValue = await store.get('expandTextMenu', defaults.expandTextMenu);
      const showSelectMenuIconValue = await store.get('showSelectMenuIcon', defaults.showSelectMenuIcon);
      const textSelectMenuConfigValue = await store.get('textSelectMenuConfig', defaults.textSelectMenuConfig);
      const doubleHorizontalPageValue = await store.get('doubleHorizontalPage', defaults.doubleHorizontalPage);
    const autoSuggestDayNightValue = await store.get('autoSuggestDayNight', defaults.autoSuggestDayNight);
    const disableReturnKeyValue = await store.get('disableReturnKey', defaults.disableReturnKey);
    const autoChangeSourceValue = await store.get('autoChangeSource', defaults.autoChangeSource);
    const defaultSourceChangeAllValue = await store.get('defaultSourceChangeAll', defaults.defaultSourceChangeAll);
    const readBrightnessValue = await store.get('brightness', defaults.readBrightness);
    const showBrightnessViewValue = await store.get('readBrightnessMode', defaults.showBrightnessView);
    const brightnessVwPosValue = await store.get('readBrightnessControlPosition', defaults.brightnessVwPos);
    const brightnessAutoValue = await store.get('brightnessAuto', defaults.brightnessAuto);
    const readBodyToLhValue = await store.get('readBodyToLh', defaults.readBodyToLh);
    const useZhLayoutValue = await store.get('useZhLayout', defaults.useZhLayout);
    const paddingDisplayCutoutsValue = await store.get('paddingDisplayCutouts', defaults.paddingDisplayCutouts);
    const adaptSpecialStyleValue = await store.get('adaptSpecialStyle', defaults.adaptSpecialStyle);
    const readMenuBottomCornerRadiusValue = await store.get('readMenuBottomCornerRadius', defaults.readMenuBottomCornerRadius);
    const readMenuFloatingBottomBarValue = await store.get('readMenuFloatingBottomBar', defaults.readMenuFloatingBottomBar);
    const readMenuBottomBarBlurModeValue = await store.get('readMenuBottomBarBlurMode', defaults.readMenuBottomBarBlurMode);
    const readMenuBottomBarBlurStyleValue = await store.get('readMenuBottomBarBlurStyle', defaults.readMenuBottomBarBlurStyle);
    const readMenuBottomBarLiquidGlassButtonsValue = await store.get('readMenuBottomBarLiquidGlassButtons', defaults.readMenuBottomBarLiquidGlassButtons);
    const readMenuBlurAlphaValue = await store.get('readMenuBlurAlpha', defaults.readMenuBlurAlpha);
    const readMenuTopBarTitleCapsuleValue = await store.get('readMenuTopBarTitleCapsule', defaults.readMenuTopBarTitleCapsule);
    const titleBarModeValue = await store.get('titleBarMode', defaults.titleBarMode);
    const titleBarCompactValue = await store.get('titleBarCompact', defaults.titleBarCompact);
    const titleBarIconStyleValue = await store.get('titleBarIconStyle', defaults.titleBarIconStyle);
    const readMenuTopBarBlurModeValue = await store.get('readMenuTopBarBlurMode', defaults.readMenuTopBarBlurMode);
    const readMenuTopBarBlurStyleValue = await store.get('readMenuTopBarBlurStyle', defaults.readMenuTopBarBlurStyle);
    const readMenuTopBarLiquidGlassButtonsValue =
      await store.get('readMenuTopBarLiquidGlassButtons', defaults.readMenuTopBarLiquidGlassButtons);
    const readMenuTopBarMergeButtonsValue = await store.get('readMenuTopBarMergeButtons', defaults.readMenuTopBarMergeButtons);
    const readBarStyleValue = await store.get('readBarStyle', defaults.readBarStyle);
    const readMenuPaletteStyleValue = await store.get('readMenuPaletteStyle', defaults.readMenuPaletteStyle);
    const readMenuColorModeValue = await store.get('readMenuColorMode', defaults.readMenuColorMode);
    const readMenuBgColorValue = await store.get('readMenuBgColor', defaults.readMenuBgColor);
    const readMenuBgColorNightValue = await store.get('readMenuBgColorNight', defaults.readMenuBgColorNight);
    const readMenuContainerColorValue = await store.get('readMenuContainerColor', defaults.readMenuContainerColor);
    const readMenuContainerColorNightValue =
      await store.get('readMenuContainerColorNight', defaults.readMenuContainerColorNight);
    const readMenuAccentColorValue = await store.get('readMenuAccentColor', defaults.readMenuAccentColor);
    const readMenuAccentColorNightValue =
      await store.get('readMenuAccentColorNight', defaults.readMenuAccentColorNight);
    const readMenuBorderWidthValue = await store.get('readMenuBorderWidth', defaults.readMenuBorderWidth);
    const readMenuBorderColorValue = await store.get('readMenuBorderColor', defaults.readMenuBorderColor);
    const readMenuBorderColorNightValue =
      await store.get('readMenuBorderColorNight', defaults.readMenuBorderColorNight);
    const readMenuBlurRadiusValue = await store.get('readMenuBlurRadius', defaults.readMenuBlurRadius);
    const readMenuTextColorValue = await store.get('readMenuTextColor', defaults.readMenuTextColor);
    const readMenuTextColorNightValue =
      await store.get('readMenuTextColorNight', defaults.readMenuTextColorNight);
    const readMenuBlurColorValue = await store.get('readMenuBlurColor', defaults.readMenuBlurColor);
    const readMenuBlurColorNightValue =
      await store.get('readMenuBlurColorNight', defaults.readMenuBlurColorNight);
    const showTitleBarIconsValue = await store.get('showTitleBarIcons', defaults.showTitleBarIcons);
    const titleBarIconPositionValue = await store.get('titleBarIconPosition', defaults.titleBarIconPosition);
    const readMenuFloatingIconLiquidGlassValue =
      await store.get('readMenuFloatingIconLiquidGlass', defaults.readMenuFloatingIconLiquidGlass);
    const floatingIconsValue =
      await store.get('floatingIcons', ReaderSettingsRepository.encodeTopActions(defaults.floatingIcons));
    const titleBarCustomIconsValue = await store.get('titleBarCustomIcons', defaults.titleBarCustomIcons);
    const readMenuCustomIconsValue = await store.get('readMenuCustomIcons', defaults.readMenuCustomIcons);
    const readMenuLensRadiusValue = await store.get('readMenuLensRadius', defaults.readMenuLensRadius);
    const readBarStyleFollowPageValue = await store.get('readBarStyleFollowPage', defaults.readBarStyleFollowPage);
    const moreActionsConfigValue = await store.get('moreActionsConfig', defaults.moreActionsConfig);
    const showMenuIconValue = await store.get('showMenuIcon', defaults.showMenuIcon);
    const showReadTitleAdditionValue = await store.get('showReadTitleAddition', defaults.showReadTitleAddition);
    const menuAlphaValue = await store.get('menuAlpha', defaults.menuAlpha);
      const readingAnchorEnabledValue = await store.get('readingAnchorEnabled', defaults.readingAnchorEnabled);
      const readAloudDetachReminderEnabledValue =
        await store.get('readAloudDetachReminderEnabled', defaults.readAloudDetachReminderEnabled);
      const swipeToAddBookmarkValue = await store.get('swipeToAddBookmark', defaults.swipeToAddBookmark);
      const bookmarkBadgeSizeValue = await store.get('bookmarkBadgeSize', defaults.bookmarkBadgeSize);
      const bookmarkBadgeImageValue = await store.get('bookmarkBadgeImage', defaults.bookmarkBadgeImage);
      const selectTextValue = await store.get('selectText', defaults.selectText);
      const sliderVibratorValue = await store.get('sliderVibrator', defaults.sliderVibrator);
      const selectVibratorValue = await store.get('selectVibrator', defaults.selectVibrator);
      const chineseConverterTypeValue = await store.get('chineseConverterType', defaults.chineseConverterType);
      const textColorValue = await store.get('textColor', defaults.textColor);
      const textColorNightValue = await store.get('textColorNight', defaults.textColorNight);
      const textAccentColorValue = await store.get('textAccentColor', defaults.textAccentColor);
      const textAccentColorNightValue = await store.get('textAccentColorNight', defaults.textAccentColorNight);
      const bgStrValue = await store.get('bgStr', defaults.bgStr);
      const bgStrNightValue = await store.get('bgStrNight', defaults.bgStrNight);
      const bgTypeValue = await store.get('bgType', defaults.bgType);
      const bgTypeNightValue = await store.get('bgTypeNight', defaults.bgTypeNight);
      const bgAlphaValue = await store.get('bgAlpha', defaults.bgAlpha);
      const darkStatusIconValue = await store.get('darkStatusIcon', defaults.darkStatusIcon);
      const darkStatusIconNightValue = await store.get('darkStatusIconNight', defaults.darkStatusIconNight);
      // 标题排版十四个字段，对齐上游 ReadBookConfig.kt:596-608。
      const titleModeValue = await store.get('titleMode', defaults.titleMode);
      const titleSizeValue = await store.get('titleSize', defaults.titleSize);
      const titleSizeRelativeValue = await store.get('titleSizeRelative', defaults.titleSizeRelative);
      const titleTopSpacingValue = await store.get('titleTopSpacing', defaults.titleTopSpacing);
      const titleBottomSpacingValue = await store.get('titleBottomSpacing', defaults.titleBottomSpacing);
      const titleColorValue = await store.get('titleColor', defaults.titleColor);
      const titleColorNightValue = await store.get('titleColorNight', defaults.titleColorNight);
      const titleBoldValue = await store.get('titleBold', defaults.titleBold);
      const titleLineSpacingExtraValue = await store.get('titleLineSpacingExtra', defaults.titleLineSpacingExtra);
      const titleLineSpacingSubValue = await store.get('titleLineSpacingSub', defaults.titleLineSpacingSub);
      const titleSegTypeValue = await store.get('titleSegType', defaults.titleSegType);
      const titleSegScalingValue = await store.get('titleSegScaling', defaults.titleSegScaling);
      const titleSegDistanceValue = await store.get('titleSegDistance', defaults.titleSegDistance);
      const titleSegFlagValue = await store.get('titleSegFlag', defaults.titleSegFlag);
      const maxLengthWithNoTocValue = await store.get('maxLengthWithNoToc', defaults.maxLengthWithNoToc);
      const eyeProtectionEnabledValue = await store.get('eyeProtectionEnabled', defaults.eyeProtectionEnabled);
      const eyeProtectionAutoNightValue = await store.get('eyeProtectionAutoNight', defaults.eyeProtectionAutoNight);
      const eyeProtectionScheduleValue = await store.get('eyeProtectionSchedule', defaults.eyeProtectionSchedule);
      const eyeProtectionIntensityValue = await store.get('eyeProtectionIntensity', defaults.eyeProtectionIntensity);
      const eyeProtectionStartTimeValue = await store.get('eyeProtectionStartTime', defaults.eyeProtectionStartTime);
      const eyeProtectionEndTimeValue = await store.get('eyeProtectionEndTime', defaults.eyeProtectionEndTime);
      const paddingTopValue = await store.get('paddingTop', defaults.paddingSettings.paddingTop);
      const paddingBottomValue = await store.get('paddingBottom', defaults.paddingSettings.paddingBottom);
      const paddingLeftValue = await store.get('paddingLeft', defaults.paddingSettings.paddingLeft);
      const paddingRightValue = await store.get('paddingRight', defaults.paddingSettings.paddingRight);
      const headerPaddingTopValue = await store.get('headerPaddingTop', defaults.paddingSettings.headerPaddingTop);
      const headerPaddingBottomValue = await store.get('headerPaddingBottom', defaults.paddingSettings.headerPaddingBottom);
      const headerPaddingLeftValue = await store.get('headerPaddingLeft', defaults.paddingSettings.headerPaddingLeft);
      const headerPaddingRightValue = await store.get('headerPaddingRight', defaults.paddingSettings.headerPaddingRight);
      const footerPaddingTopValue = await store.get('footerPaddingTop', defaults.paddingSettings.footerPaddingTop);
      const footerPaddingBottomValue = await store.get('footerPaddingBottom', defaults.paddingSettings.footerPaddingBottom);
      const footerPaddingLeftValue = await store.get('footerPaddingLeft', defaults.paddingSettings.footerPaddingLeft);
      const footerPaddingRightValue = await store.get('footerPaddingRight', defaults.paddingSettings.footerPaddingRight);
      const headerModeValue = await store.get('headerMode', defaults.headerMode);
      const footerModeValue = await store.get('footerMode', defaults.footerMode);
      const showHeaderLineValue = await store.get('showHeaderLine', defaults.showHeaderLine);
      const showFooterLineValue = await store.get('showFooterLine', defaults.showFooterLine);
      const tipHeaderLeftValue = await store.get('tipHeaderLeft', defaults.tipHeaderLeft);
      const tipHeaderMiddleValue = await store.get('tipHeaderMiddle', defaults.tipHeaderMiddle);
      const tipHeaderRightValue = await store.get('tipHeaderRight', defaults.tipHeaderRight);
      const tipFooterLeftValue = await store.get('tipFooterLeft', defaults.tipFooterLeft);
      const tipFooterMiddleValue = await store.get('tipFooterMiddle', defaults.tipFooterMiddle);
      const tipFooterRightValue = await store.get('tipFooterRight', defaults.tipFooterRight);
      const customTipHeaderLeftValue = await store.get('customTipHeaderLeft', defaults.customTipHeaderLeft);
      const customTipHeaderMiddleValue = await store.get('customTipHeaderMiddle', defaults.customTipHeaderMiddle);
      const customTipHeaderRightValue = await store.get('customTipHeaderRight', defaults.customTipHeaderRight);
      const customTipFooterLeftValue = await store.get('customTipFooterLeft', defaults.customTipFooterLeft);
      const customTipFooterMiddleValue = await store.get('customTipFooterMiddle', defaults.customTipFooterMiddle);
      const customTipFooterRightValue = await store.get('customTipFooterRight', defaults.customTipFooterRight);
      const headerFontValue = await store.get('headerFont', defaults.headerFont);
      const footerFontValue = await store.get('footerFont', defaults.footerFont);
      const headerFontSizeValue = await store.get('headerFontSize', defaults.headerFontSize);
      const footerFontSizeValue = await store.get('footerFontSize', defaults.footerFontSize);
      const applyHeaderStyleValue = await store.get('applyHeaderStyle', defaults.applyHeaderStyle);
      const tipHeaderColorValue = await store.get('tipHeaderColor', defaults.tipHeaderColor);
      const tipHeaderColorNightValue = await store.get('tipHeaderColorNight', defaults.tipHeaderColorNight);
      const tipFooterColorValue = await store.get('tipFooterColor', defaults.tipFooterColor);
      const tipFooterColorNightValue = await store.get('tipFooterColorNight', defaults.tipFooterColorNight);
      const tipDividerColorValue = await store.get('tipDividerColor', defaults.tipDividerColor);
      const fontSize = typeof fontSizeValue === 'number' && Number.isInteger(fontSizeValue)
        ? Math.max(5, Math.min(50, fontSizeValue)) : defaults.fontSize;
      const paragraphSpacing = typeof paragraphSpacingValue === 'number' && Number.isInteger(paragraphSpacingValue) ? Math.max(0, Math.min(20, paragraphSpacingValue)) : defaults.paragraphSpacing;
      const lineSpacing = typeof lineSpacingValue === 'number' && Number.isInteger(lineSpacingValue) ? Math.max(0, Math.min(20, lineSpacingValue)) : defaults.lineSpacing;
      const letterSpacing = typeof letterSpacingValue === 'number' && Number.isFinite(letterSpacingValue)
        ? Math.round(Math.max(-0.5, Math.min(0.5, letterSpacingValue)) * 100) / 100 : defaults.letterSpacing;
      const paragraphIndent = typeof paragraphIndentValue === 'string' ? paragraphIndentValue : defaults.paragraphIndent;
      const textFont = typeof textFontValue === 'string' ? textFontValue : defaults.textFont;
      const titleFont = typeof titleFontValue === 'string' ? titleFontValue : defaults.titleFont;
      const systemTypefaces = ReaderSettingsRepository.normalizeInteger(
        systemTypefacesValue, 0, 2, defaults.systemTypefaces);
      const textItalic = typeof textItalicValue === 'boolean' ? textItalicValue : defaults.textItalic;
      const textBold = ReaderSettingsRepository.normalizeInteger(textBoldValue, 0, 1000, defaults.textBold);
      const textShadow = typeof textShadowValue === 'boolean' ? textShadowValue : defaults.textShadow;
      const shadowRadius = typeof shadowRadiusValue === 'number' && Number.isFinite(shadowRadiusValue)
        ? Math.max(0, Math.min(100, shadowRadiusValue)) : defaults.shadowRadius;
      const shadowDx = typeof shadowDxValue === 'number' && Number.isFinite(shadowDxValue)
        ? Math.max(-50, Math.min(50, shadowDxValue)) : defaults.shadowDx;
      const shadowDy = typeof shadowDyValue === 'number' && Number.isFinite(shadowDyValue)
        ? Math.max(-50, Math.min(50, shadowDyValue)) : defaults.shadowDy;
      const textShadowColor = ReaderSettingsRepository.normalizeHexColor(
        textShadowColorValue, defaults.textShadowColor);
      const textShadowColorN = ReaderSettingsRepository.normalizeHexColor(
        textShadowColorNightValue, defaults.textShadowColorN);
      const underline = typeof underlineValue === 'boolean' ? underlineValue : defaults.underline;
      const dottedLine = typeof dottedLineValue === 'boolean' ? dottedLineValue : defaults.dottedLine;
      const underlineColor = ReaderSettingsRepository.normalizeHexColor(
        underlineColorValue, defaults.underlineColor);
      const underlineColorNight = ReaderSettingsRepository.normalizeHexColor(
        underlineColorNightValue, defaults.underlineColorNight);
      // 上游 UnderlineConfigSheet.kt:97-105 的线段高度上限是 20，本地原先只到 10。
      const underlineHeight = ReaderSettingsRepository.normalizeInteger(
        underlineHeightValue, 0, 20, defaults.underlineHeight);
      const underlinePadding = ReaderSettingsRepository.normalizeInteger(
        underlinePaddingValue, 0, 20, defaults.underlinePadding);
      const dottedBase = ReaderSettingsRepository.normalizeInteger(
        dottedBaseValue, 0, 20, defaults.dottedBase);
      const dottedRatio = ReaderSettingsRepository.normalizeInteger(
        dottedRatioValue, 0, 20, defaults.dottedRatio);
      const textFullJustify = typeof textFullJustifyValue === 'boolean'
        ? textFullJustifyValue : defaults.textFullJustify;
      const textBottomJustify = typeof textBottomJustifyValue === 'boolean'
        ? textBottomJustifyValue : defaults.textBottomJustify;
      const backgroundStyles = ReaderSettingsRepository.decodeBackgroundStyles(
        backgroundStylesValue, defaults.backgroundStyles);
      const storedPaperIndex = typeof paperIndexValue === 'number' && Number.isInteger(paperIndexValue)
        ? Math.max(0, Math.min(backgroundStyles.length - 1, paperIndexValue)) : defaults.paperIndex;
      const styleVersion = typeof styleVersionValue === 'number' ? styleVersionValue : 0;
      // 有旧数据（存过 paperIndex）且没做过迁移时才走旧索引映射；全新安装直接用默认下标。
      const initialPaperIndex = styleVersion >= 1 || !hasStoredPaperIndex
        ? storedPaperIndex : ReaderSettingsRepository.migrateLegacyPaperIndex(storedPaperIndex);
      const dayPaperIndex = styleVersion >= 1 && typeof dayPaperIndexValue === 'number' &&
        Number.isInteger(dayPaperIndexValue)
        ? ReaderSettingsRepository.clampStyleIndex(dayPaperIndexValue, initialPaperIndex,
          backgroundStyles.length) : initialPaperIndex;
      const nightPaperIndex = styleVersion >= 1 && typeof nightPaperIndexValue === 'number' &&
        Number.isInteger(nightPaperIndexValue)
        ? ReaderSettingsRepository.clampStyleIndex(nightPaperIndexValue, initialPaperIndex,
          backgroundStyles.length) : initialPaperIndex;
      const readerNightMode = typeof nightModeValue === 'boolean' ? nightModeValue : defaults.readerNightMode;
      const shareLayout = typeof shareLayoutValue === 'boolean' ? shareLayoutValue : defaults.shareLayout;
      const paperIndex = readerNightMode ? nightPaperIndex : dayPaperIndex;
      if (styleVersion < 1) {
        await store.put('paperIndex', paperIndex);
        await store.put('dayPaperIndex', dayPaperIndex);
        await store.put('nightPaperIndex', nightPaperIndex);
        await store.put('readerNightMode', readerNightMode);
        await store.put('shareLayout', shareLayout);
        await store.put('paperStyleVersion', 1);
        await store.flush();
      }
      const snapshot: ReaderSettingsSnapshot = {
        backgroundStyles: backgroundStyles,
        paddingSettings: {
          paddingTop: ReaderSettingsRepository.normalizeInteger(paddingTopValue, 0, 300, defaults.paddingSettings.paddingTop),
          paddingBottom: ReaderSettingsRepository.normalizeInteger(paddingBottomValue, 0, 300, defaults.paddingSettings.paddingBottom),
          paddingLeft: ReaderSettingsRepository.normalizeInteger(paddingLeftValue, 0, 300, defaults.paddingSettings.paddingLeft),
          paddingRight: ReaderSettingsRepository.normalizeInteger(paddingRightValue, 0, 300, defaults.paddingSettings.paddingRight),
          headerPaddingTop: ReaderSettingsRepository.normalizeInteger(headerPaddingTopValue, 0, 300, defaults.paddingSettings.headerPaddingTop),
          headerPaddingBottom: ReaderSettingsRepository.normalizeInteger(headerPaddingBottomValue, 0, 300, defaults.paddingSettings.headerPaddingBottom),
          headerPaddingLeft: ReaderSettingsRepository.normalizeInteger(headerPaddingLeftValue, 0, 300, defaults.paddingSettings.headerPaddingLeft),
          headerPaddingRight: ReaderSettingsRepository.normalizeInteger(headerPaddingRightValue, 0, 300, defaults.paddingSettings.headerPaddingRight),
          footerPaddingTop: ReaderSettingsRepository.normalizeInteger(footerPaddingTopValue, 0, 300, defaults.paddingSettings.footerPaddingTop),
          footerPaddingBottom: ReaderSettingsRepository.normalizeInteger(footerPaddingBottomValue, 0, 300, defaults.paddingSettings.footerPaddingBottom),
          footerPaddingLeft: ReaderSettingsRepository.normalizeInteger(footerPaddingLeftValue, 0, 300, defaults.paddingSettings.footerPaddingLeft),
          footerPaddingRight: ReaderSettingsRepository.normalizeInteger(footerPaddingRightValue, 0, 300, defaults.paddingSettings.footerPaddingRight)
        },
        headerMode: typeof headerModeValue === 'number' && Number.isInteger(headerModeValue)
          ? Math.max(0, Math.min(2, headerModeValue)) : defaults.headerMode,
        footerMode: typeof footerModeValue === 'number' && Number.isInteger(footerModeValue)
          ? Math.max(0, Math.min(1, footerModeValue)) : defaults.footerMode,
        showHeaderLine: typeof showHeaderLineValue === 'boolean' ? showHeaderLineValue : defaults.showHeaderLine,
        showFooterLine: typeof showFooterLineValue === 'boolean' ? showFooterLineValue : defaults.showFooterLine,
        tipHeaderLeft: ReaderSettingsRepository.normalizeTipValue(tipHeaderLeftValue, defaults.tipHeaderLeft),
        tipHeaderMiddle: ReaderSettingsRepository.normalizeTipValue(tipHeaderMiddleValue, defaults.tipHeaderMiddle),
        tipHeaderRight: ReaderSettingsRepository.normalizeTipValue(tipHeaderRightValue, defaults.tipHeaderRight),
        tipFooterLeft: ReaderSettingsRepository.normalizeTipValue(tipFooterLeftValue, defaults.tipFooterLeft),
        tipFooterMiddle: ReaderSettingsRepository.normalizeTipValue(tipFooterMiddleValue, defaults.tipFooterMiddle),
        tipFooterRight: ReaderSettingsRepository.normalizeTipValue(tipFooterRightValue, defaults.tipFooterRight),
        customTipHeaderLeft: typeof customTipHeaderLeftValue === 'string' ? customTipHeaderLeftValue : defaults.customTipHeaderLeft,
        customTipHeaderMiddle: typeof customTipHeaderMiddleValue === 'string' ? customTipHeaderMiddleValue : defaults.customTipHeaderMiddle,
        customTipHeaderRight: typeof customTipHeaderRightValue === 'string' ? customTipHeaderRightValue : defaults.customTipHeaderRight,
        customTipFooterLeft: typeof customTipFooterLeftValue === 'string' ? customTipFooterLeftValue : defaults.customTipFooterLeft,
        customTipFooterMiddle: typeof customTipFooterMiddleValue === 'string' ? customTipFooterMiddleValue : defaults.customTipFooterMiddle,
        customTipFooterRight: typeof customTipFooterRightValue === 'string' ? customTipFooterRightValue : defaults.customTipFooterRight,
        headerFont: typeof headerFontValue === 'string' ? headerFontValue : defaults.headerFont,
        footerFont: typeof footerFontValue === 'string' ? footerFontValue : defaults.footerFont,
        headerFontSize: ReaderSettingsRepository.normalizeInteger(headerFontSizeValue, 0, 100, defaults.headerFontSize),
        footerFontSize: ReaderSettingsRepository.normalizeInteger(footerFontSizeValue, 0, 100, defaults.footerFontSize),
        applyHeaderStyle: typeof applyHeaderStyleValue === 'boolean' ? applyHeaderStyleValue : defaults.applyHeaderStyle,
        tipHeaderColor: ReaderSettingsRepository.normalizeColor(tipHeaderColorValue, defaults.tipHeaderColor),
        tipHeaderColorNight: ReaderSettingsRepository.normalizeColor(tipHeaderColorNightValue, defaults.tipHeaderColorNight),
        tipFooterColor: ReaderSettingsRepository.normalizeColor(tipFooterColorValue, defaults.tipFooterColor),
        tipFooterColorNight: ReaderSettingsRepository.normalizeColor(tipFooterColorNightValue, defaults.tipFooterColorNight),
        tipDividerColor: ReaderSettingsRepository.normalizeColor(tipDividerColorValue, defaults.tipDividerColor),
        fontSize: fontSize,
        paragraphSpacing: paragraphSpacing,
        lineSpacing: lineSpacing,
        letterSpacing: letterSpacing,
        paragraphIndent: paragraphIndent,
        textFont: textFont,
        titleFont: titleFont,
        systemTypefaces: systemTypefaces,
        fontFolder: typeof fontFolderValue === 'string' ? fontFolderValue : defaults.fontFolder,
        textItalic: textItalic,
        textBold: textBold,
        textShadow: textShadow,
        shadowRadius: shadowRadius,
        shadowDx: shadowDx,
        shadowDy: shadowDy,
        textShadowColor: textShadowColor,
        textShadowColorN: textShadowColorN,
        underline: underline,
        dottedLine: underline && dottedLine,
        underlineColor: underlineColor,
        underlineColorNight: underlineColorNight,
        underlineHeight: underlineHeight,
        underlinePadding: underlinePadding,
        underlineExtend: typeof underlineExtendValue === 'boolean' ? underlineExtendValue : defaults.underlineExtend,
        useUnderline: typeof useUnderlineValue === 'boolean' ? useUnderlineValue : defaults.useUnderline,
        readUrlInBrowser: typeof readUrlInBrowserValue === 'boolean' ? readUrlInBrowserValue :
          defaults.readUrlInBrowser,
        useNewTocSheet: typeof useNewTocSheetValue === 'boolean' ? useNewTocSheetValue :
          defaults.useNewTocSheet,
        optimizeRender: typeof optimizeRenderValue === 'boolean' ? optimizeRenderValue :
          defaults.optimizeRender,
        dottedBase: dottedBase,
        dottedRatio: dottedRatio,
        textFullJustify: textFullJustify,
        textBottomJustify: textBottomJustify,
        paperIndex: paperIndex,
        themeGridColumns: ReaderSettingsRepository.normalizeInteger(
          themeGridColumnsValue, 2, 6, defaults.themeGridColumns),
        dayPaperIndex: dayPaperIndex,
        nightPaperIndex: nightPaperIndex,
        readerNightMode: readerNightMode,
        shareLayout: shareLayout,
        showBottomActionText: typeof bottomActionTextValue === 'boolean'
          ? bottomActionTextValue : defaults.showBottomActionText,
        bottomIconStyle: typeof bottomIconStyleValue === 'number'
          ? Math.max(0, Math.min(2, Math.round(bottomIconStyleValue))) : defaults.bottomIconStyle,
        bottomItemsPerRow: typeof bottomItemsPerRowValue === 'number'
          ? Math.max(2, Math.min(8, Math.round(bottomItemsPerRowValue))) : defaults.bottomItemsPerRow,
        bottomRowCount: typeof bottomRowCountValue === 'number'
          ? Math.max(1, Math.min(2, Math.round(bottomRowCountValue))) : defaults.bottomRowCount,
        bottomActions: ReaderSettingsRepository.normalizeBottomActions(
          typeof bottomActionsValue === 'string' ? bottomActionsValue : ''
        ),
        topActions: ReaderSettingsRepository.normalizeTopActions(
          typeof topActionsValue === 'string' ? topActionsValue : ''
        ),
        progressBehavior: progressBehaviorValue === 'chapter' ? 'chapter' : 'page',
        readSliderMode: readSliderModeValue === '1' ? '1' : '0',
        pageTouchSlop: ReaderSettingsRepository.normalizeInteger(pageTouchSlopValue, 0, 1000, defaults.pageTouchSlop),
        lastMarkingStyle: typeof lastMarkingStyleValue === 'string' ? lastMarkingStyleValue : defaults.lastMarkingStyle,
        tocUseReplace: typeof tocUseReplaceValue === 'boolean' ? tocUseReplaceValue : defaults.tocUseReplace,
        tocShowWordCount: typeof tocShowWordCountValue === 'boolean'
          ? tocShowWordCountValue : defaults.tocShowWordCount,
        clickImageBehavior: typeof clickImageBehaviorValue === 'string' &&
          ['0', '1', '2', '3', '4'].includes(clickImageBehaviorValue)
          ? clickImageBehaviorValue : defaults.clickImageBehavior,
        clickRegionActions: ReaderSettingsRepository.normalizeClickRegionActions(clickRegionActionsValue),
        hideStatusBar: typeof hideStatusBarValue === 'boolean' ? hideStatusBarValue : defaults.hideStatusBar,
        hideNavigationBar: typeof hideNavigationBarValue === 'boolean'
          ? hideNavigationBarValue : defaults.hideNavigationBar,
        showQuickActions: typeof quickActionsValue === 'boolean' ? quickActionsValue : defaults.showQuickActions,
        autoReadSpeed: typeof autoReadSpeedValue === 'number' && Number.isInteger(autoReadSpeedValue)
          ? Math.max(1, Math.min(120, autoReadSpeedValue)) : defaults.autoReadSpeed,
        pageAnimation: typeof pageAnimationValue === 'number' && Number.isInteger(pageAnimationValue)
          ? Math.max(0, Math.min(5, pageAnimationValue)) : defaults.pageAnimation,
        pageAnimationEInk: typeof pageAnimationEInkValue === 'number' && Number.isInteger(pageAnimationEInkValue)
          ? Math.max(0, Math.min(5, pageAnimationEInkValue)) : defaults.pageAnimationEInk,
        animationSpeed: typeof animationSpeedValue === 'number' && Number.isInteger(animationSpeedValue)
          ? Math.max(0, Math.min(3, animationSpeedValue)) : defaults.animationSpeed,
        screenOrientation: typeof screenOrientationValue === 'string' && ['0', '1', '2', '3', '4', '5'].includes(screenOrientationValue)
          ? screenOrientationValue : defaults.screenOrientation,
        keepLight: typeof keepLightValue === 'string' && ['0', '60', '300', '600', '-1'].includes(keepLightValue)
          ? keepLightValue : defaults.keepLight,
        volumeKeyPage: typeof volumeKeyPageValue === 'boolean' ? volumeKeyPageValue : defaults.volumeKeyPage,
        volumeKeyPageOnPlay: typeof volumeKeyPageOnPlayValue === 'boolean'
          ? volumeKeyPageOnPlayValue : defaults.volumeKeyPageOnPlay,
        keyPageOnLongPress: typeof keyPageOnLongPressValue === 'boolean'
          ? keyPageOnLongPressValue : defaults.keyPageOnLongPress,
        noAnimScrollPage: typeof noAnimScrollPageValue === 'boolean'
          ? noAnimScrollPageValue : defaults.noAnimScrollPage,
        prevKeys: ReaderSettingsRepository.normalizeKeyCodes(prevKeysValue),
        nextKeys: ReaderSettingsRepository.normalizeKeyCodes(nextKeysValue),
        mouseWheelPage: typeof mouseWheelPageValue === 'boolean' ? mouseWheelPageValue : defaults.mouseWheelPage,
        expandTextMenu: typeof expandTextMenuValue === 'boolean' ? expandTextMenuValue : defaults.expandTextMenu,
        showSelectMenuIcon: typeof showSelectMenuIconValue === 'boolean' ? showSelectMenuIconValue : defaults.showSelectMenuIcon,
        textSelectMenuConfig: typeof textSelectMenuConfigValue === 'string' ? textSelectMenuConfigValue : defaults.textSelectMenuConfig,
        // 只认上游那四档，其他值一律按全局单页（对齐 ReaderColumnMode.fromPreference 的 else 分支）。
        doubleHorizontalPage: ReaderSettingsRepository.normalizeColumnMode(doubleHorizontalPageValue, defaults.doubleHorizontalPage),
      autoSuggestDayNight: typeof autoSuggestDayNightValue === 'boolean' ? autoSuggestDayNightValue : defaults.autoSuggestDayNight,
      disableReturnKey: typeof disableReturnKeyValue === 'boolean' ? disableReturnKeyValue : defaults.disableReturnKey,
      autoChangeSource: typeof autoChangeSourceValue === 'boolean' ? autoChangeSourceValue : defaults.autoChangeSource,
      defaultSourceChangeAll: typeof defaultSourceChangeAllValue === 'boolean' ? defaultSourceChangeAllValue : defaults.defaultSourceChangeAll,
      // 亮度夹 0..100：上游 `ReadSettingsRepository.kt:390 readBrightness = compatDsValue(Keys.ReadBrightness, 100)`
      // 不设下限，`ReadBookController.kt:3184 readBrightness / 100f` 允许 0（全黑）。
      readBrightness: ReaderSettingsRepository.normalizeInteger(readBrightnessValue, 0, 100, defaults.readBrightness),
      showBrightnessView: typeof showBrightnessViewValue === 'string' &&
        (showBrightnessViewValue === '1' || showBrightnessViewValue === '2') ? showBrightnessViewValue : defaults.showBrightnessView,
      brightnessVwPos: typeof brightnessVwPosValue === 'string' && brightnessVwPosValue === '0' ? '0' : defaults.brightnessVwPos,
      brightnessAuto: typeof brightnessAutoValue === 'boolean' ? brightnessAutoValue : defaults.brightnessAuto,
      readBodyToLh: typeof readBodyToLhValue === 'boolean' ? readBodyToLhValue : defaults.readBodyToLh,
      useZhLayout: typeof useZhLayoutValue === 'boolean' ? useZhLayoutValue : defaults.useZhLayout,
      paddingDisplayCutouts: typeof paddingDisplayCutoutsValue === 'boolean' ? paddingDisplayCutoutsValue : defaults.paddingDisplayCutouts,
      adaptSpecialStyle: typeof adaptSpecialStyleValue === 'boolean' ? adaptSpecialStyleValue : defaults.adaptSpecialStyle,
          readMenuBottomCornerRadius: ReaderSettingsRepository.normalizeInteger(
            readMenuBottomCornerRadiusValue, 0, 32, defaults.readMenuBottomCornerRadius),
          readMenuFloatingBottomBar: typeof readMenuFloatingBottomBarValue === 'boolean'
            ? readMenuFloatingBottomBarValue : defaults.readMenuFloatingBottomBar,
          readMenuBottomBarBlurMode: ReaderSettingsRepository.normalizeInteger(
            readMenuBottomBarBlurModeValue, 0, 2, defaults.readMenuBottomBarBlurMode),
          readMenuBottomBarBlurStyle: ReaderSettingsRepository.normalizeInteger(
            readMenuBottomBarBlurStyleValue, 0, 1, defaults.readMenuBottomBarBlurStyle),
          readMenuBottomBarLiquidGlassButtons: typeof readMenuBottomBarLiquidGlassButtonsValue === 'boolean'
            ? readMenuBottomBarLiquidGlassButtonsValue : defaults.readMenuBottomBarLiquidGlassButtons,
          readMenuBlurAlpha: ReaderSettingsRepository.normalizeInteger(
            readMenuBlurAlphaValue, 0, 100, defaults.readMenuBlurAlpha),
          readMenuTopBarTitleCapsule: typeof readMenuTopBarTitleCapsuleValue === 'boolean'
            ? readMenuTopBarTitleCapsuleValue : defaults.readMenuTopBarTitleCapsule,
          // titleBarMode 是字符串四态（"0"-"3"），非法值退回默认 "1"。
          titleBarMode: titleBarModeValue === '0' || titleBarModeValue === '1' ||
            titleBarModeValue === '2' || titleBarModeValue === '3'
            ? titleBarModeValue : defaults.titleBarMode,
          titleBarCompact: typeof titleBarCompactValue === 'boolean'
            ? titleBarCompactValue : defaults.titleBarCompact,
          titleBarIconStyle: ReaderSettingsRepository.normalizeInteger(
            titleBarIconStyleValue, 0, 2, defaults.titleBarIconStyle),
          readMenuTopBarBlurMode: ReaderSettingsRepository.normalizeInteger(
            readMenuTopBarBlurModeValue, 0, 2, defaults.readMenuTopBarBlurMode),
          readMenuTopBarBlurStyle: ReaderSettingsRepository.normalizeInteger(
            readMenuTopBarBlurStyleValue, 0, 1, defaults.readMenuTopBarBlurStyle),
          readMenuTopBarLiquidGlassButtons: typeof readMenuTopBarLiquidGlassButtonsValue === 'boolean'
            ? readMenuTopBarLiquidGlassButtonsValue : defaults.readMenuTopBarLiquidGlassButtons,
          readMenuTopBarMergeButtons: typeof readMenuTopBarMergeButtonsValue === 'boolean'
            ? readMenuTopBarMergeButtonsValue : defaults.readMenuTopBarMergeButtons,
          readBarStyle: ReaderSettingsRepository.normalizeInteger(
            readBarStyleValue, 0, 2, defaults.readBarStyle),
          // 空串「跟随系统」是合法值，非空时只认上游 paletteStyle_value 的九个取值。
          readMenuPaletteStyle: ReaderSettingsRepository.normalizePaletteStyle(readMenuPaletteStyleValue),
          readMenuColorMode: ReaderSettingsRepository.normalizeInteger(
            readMenuColorModeValue, 0, 1, defaults.readMenuColorMode),
          readMenuBgColor: ReaderSettingsRepository.normalizeOptionalHexColor(readMenuBgColorValue),
          readMenuBgColorNight: ReaderSettingsRepository.normalizeOptionalHexColor(readMenuBgColorNightValue),
          readMenuContainerColor: ReaderSettingsRepository.normalizeOptionalHexColor(readMenuContainerColorValue),
          readMenuContainerColorNight:
            ReaderSettingsRepository.normalizeOptionalHexColor(readMenuContainerColorNightValue),
          readMenuAccentColor: ReaderSettingsRepository.normalizeOptionalHexColor(readMenuAccentColorValue),
          readMenuAccentColorNight: ReaderSettingsRepository.normalizeOptionalHexColor(readMenuAccentColorNightValue),
          readMenuBorderWidth: ReaderSettingsRepository.normalizeInteger(readMenuBorderWidthValue, 0, 4, defaults.readMenuBorderWidth),
          readMenuBorderColor: ReaderSettingsRepository.normalizeOptionalHexColor(readMenuBorderColorValue),
          readMenuBorderColorNight: ReaderSettingsRepository.normalizeOptionalHexColor(readMenuBorderColorNightValue),
          readMenuBlurRadius: ReaderSettingsRepository.normalizeInteger(readMenuBlurRadiusValue, 0, 32, defaults.readMenuBlurRadius),
          readMenuTextColor: ReaderSettingsRepository.normalizeOptionalHexColor(readMenuTextColorValue),
          readMenuTextColorNight: ReaderSettingsRepository.normalizeOptionalHexColor(readMenuTextColorNightValue),
          readMenuBlurColor: ReaderSettingsRepository.normalizeOptionalHexColor(readMenuBlurColorValue),
          readMenuBlurColorNight: ReaderSettingsRepository.normalizeOptionalHexColor(readMenuBlurColorNightValue),
          showTitleBarIcons: typeof showTitleBarIconsValue === 'boolean'
            ? showTitleBarIconsValue : defaults.showTitleBarIcons,
          titleBarIconPosition: ReaderSettingsRepository.normalizeInteger(
            titleBarIconPositionValue, 0, 3, defaults.titleBarIconPosition),
          readMenuFloatingIconLiquidGlass: typeof readMenuFloatingIconLiquidGlassValue === 'boolean'
            ? readMenuFloatingIconLiquidGlassValue : defaults.readMenuFloatingIconLiquidGlass,
          floatingIcons: ReaderSettingsRepository.normalizeActions(
            typeof floatingIconsValue === 'string' ? floatingIconsValue : '', defaults.floatingIcons),
          titleBarCustomIcons: ReaderSettingsRepository.normalizeCustomIconMap(titleBarCustomIconsValue),
          readMenuCustomIcons: ReaderSettingsRepository.normalizeCustomIconMap(readMenuCustomIconsValue),
          readMenuLensRadius: ReaderSettingsRepository.normalizeInteger(
            readMenuLensRadiusValue, 0, 48, defaults.readMenuLensRadius),
          readBarStyleFollowPage: typeof readBarStyleFollowPageValue === 'boolean'
            ? readBarStyleFollowPageValue : defaults.readBarStyleFollowPage,
          moreActionsConfig: typeof moreActionsConfigValue === 'string'
            ? moreActionsConfigValue : defaults.moreActionsConfig,
          showMenuIcon: typeof showMenuIconValue === 'boolean' ? showMenuIconValue : defaults.showMenuIcon,
          showReadTitleAddition: typeof showReadTitleAdditionValue === 'boolean'
            ? showReadTitleAdditionValue : defaults.showReadTitleAddition,
          menuAlpha: ReaderSettingsRepository.normalizeInteger(menuAlphaValue, 0, 100, defaults.menuAlpha),
          readingAnchorEnabled: typeof readingAnchorEnabledValue === 'boolean'
            ? readingAnchorEnabledValue : defaults.readingAnchorEnabled,
          readAloudDetachReminderEnabled:
            typeof readAloudDetachReminderEnabledValue === 'boolean'
              ? readAloudDetachReminderEnabledValue : defaults.readAloudDetachReminderEnabled,
            swipeToAddBookmark: typeof swipeToAddBookmarkValue === 'boolean'
              ? swipeToAddBookmarkValue : defaults.swipeToAddBookmark,
            bookmarkBadgeSize: typeof bookmarkBadgeSizeValue === 'number' && Number.isInteger(bookmarkBadgeSizeValue)
              ? Math.max(0, Math.min(50, bookmarkBadgeSizeValue)) : defaults.bookmarkBadgeSize,
            bookmarkBadgeImage: typeof bookmarkBadgeImageValue === 'string'
              ? bookmarkBadgeImageValue : defaults.bookmarkBadgeImage,
            selectText: typeof selectTextValue === 'boolean' ? selectTextValue : defaults.selectText,
            sliderVibrator: typeof sliderVibratorValue === 'boolean' ? sliderVibratorValue : defaults.sliderVibrator,
            selectVibrator: typeof selectVibratorValue === 'boolean' ? selectVibratorValue : defaults.selectVibrator,
          chineseConverterType: ReaderSettingsRepository.normalizeInteger(
            chineseConverterTypeValue, 0, 2, defaults.chineseConverterType),
          textColor: ReaderSettingsRepository.normalizeHexColor(textColorValue, defaults.textColor),
          textColorNight: ReaderSettingsRepository.normalizeHexColor(textColorNightValue, defaults.textColorNight),
          textAccentColor: ReaderSettingsRepository.normalizeHexColor(textAccentColorValue, defaults.textAccentColor),
          textAccentColorNight: ReaderSettingsRepository.normalizeHexColor(
            textAccentColorNightValue, defaults.textAccentColorNight),
          // 背景色既可能是颜色串也可能是图片路径，空串表示「没有自定义」，
          // 因此不能走 normalizeHexColor（它会把空串判成非法并回落默认值）。
          bgStr: typeof bgStrValue === 'string' ? bgStrValue : defaults.bgStr,
          bgStrNight: typeof bgStrNightValue === 'string' ? bgStrNightValue : defaults.bgStrNight,
          bgType: ReaderSettingsRepository.normalizeInteger(bgTypeValue, 0, 2, defaults.bgType),
          bgTypeNight: ReaderSettingsRepository.normalizeInteger(bgTypeNightValue, 0, 2, defaults.bgTypeNight),
          bgAlpha: ReaderSettingsRepository.normalizeInteger(bgAlphaValue, 0, 100, defaults.bgAlpha),
          darkStatusIcon: typeof darkStatusIconValue === 'boolean' ? darkStatusIconValue : defaults.darkStatusIcon,
          darkStatusIconNight: typeof darkStatusIconNightValue === 'boolean'
            ? darkStatusIconNightValue : defaults.darkStatusIconNight,
          // 标题排版：颜色用空串表示「回落正文色」，所以不能走 normalizeHexColor。
          titleMode: ReaderSettingsRepository.normalizeInteger(titleModeValue, 0, 2, defaults.titleMode),
          titleSize: ReaderSettingsRepository.normalizeInteger(titleSizeValue, 0, 100, defaults.titleSize),
          titleSizeRelative: typeof titleSizeRelativeValue === 'boolean'
            ? titleSizeRelativeValue : defaults.titleSizeRelative,
          titleTopSpacing: ReaderSettingsRepository.normalizeInteger(titleTopSpacingValue, 0, 100, defaults.titleTopSpacing),
          titleBottomSpacing: ReaderSettingsRepository.normalizeInteger(
            titleBottomSpacingValue, 0, 100, defaults.titleBottomSpacing),
          titleColor: ReaderSettingsRepository.normalizeOptionalHexColor(titleColorValue),
          titleColorNight: ReaderSettingsRepository.normalizeOptionalHexColor(titleColorNightValue),
          titleBold: ReaderSettingsRepository.normalizeInteger(titleBoldValue, 0, 900, defaults.titleBold),
          titleLineSpacingExtra: ReaderSettingsRepository.normalizeInteger(
            titleLineSpacingExtraValue, 0, 20, defaults.titleLineSpacingExtra),
          titleLineSpacingSub: ReaderSettingsRepository.normalizeInteger(
            titleLineSpacingSubValue, 0, 20, defaults.titleLineSpacingSub),
          titleSegType: ReaderSettingsRepository.normalizeInteger(titleSegTypeValue, 0, 3, defaults.titleSegType),
          // 上游 titleSegScaling 负值非法回落 1、上限 2（ReadBookConfig.kt:283-286）。
          titleSegScaling: ReaderSettingsRepository.normalizeFraction(
            titleSegScalingValue, 1, 2, defaults.titleSegScaling),
          titleSegDistance: ReaderSettingsRepository.normalizeInteger(
            titleSegDistanceValue, 0, 100, defaults.titleSegDistance),
          titleSegFlag: typeof titleSegFlagValue === 'string' ? titleSegFlagValue : defaults.titleSegFlag,
          maxLengthWithNoToc: typeof maxLengthWithNoTocValue === 'number' && Number.isInteger(maxLengthWithNoTocValue)
            ? Math.max(3000, Math.min(100000, maxLengthWithNoTocValue)) : defaults.maxLengthWithNoToc,
          eyeProtectionEnabled: typeof eyeProtectionEnabledValue === 'boolean'
            ? eyeProtectionEnabledValue : defaults.eyeProtectionEnabled,
          eyeProtectionAutoNight: typeof eyeProtectionAutoNightValue === 'boolean'
            ? eyeProtectionAutoNightValue : defaults.eyeProtectionAutoNight,
          eyeProtectionSchedule: typeof eyeProtectionScheduleValue === 'boolean'
            ? eyeProtectionScheduleValue : defaults.eyeProtectionSchedule,
          eyeProtectionIntensity: ReaderSettingsRepository.normalizeInteger(
            eyeProtectionIntensityValue, 0, 100, defaults.eyeProtectionIntensity),
          eyeProtectionStartTime: ReaderSettingsRepository.normalizeTime(
            eyeProtectionStartTimeValue, defaults.eyeProtectionStartTime),
          eyeProtectionEndTime: ReaderSettingsRepository.normalizeTime(
            eyeProtectionEndTimeValue, defaults.eyeProtectionEndTime)
      };
      ReaderSettingsRepository.adaptSpecialStyleSnapshot = snapshot.adaptSpecialStyle;
      return snapshot;
    } catch (_) {
      return defaults;
    }
  }

  /**
   * 同步读「适配书籍自带特殊样式」，对齐上游 `readSettingsGateway.currentSettings.adaptSpecialStyle`。
   * 供没有 Context 的抓取侧（`WebBookService`）判定要不要保留 `<usehtml>` 富文本块。
   */
  static adaptSpecialStyleEnabled(): boolean {
    return ReaderSettingsRepository.adaptSpecialStyleSnapshot;
  }

  static save(context: Context, settings: ReaderSettingsSnapshot): Promise<void> {
    const operation = ReaderSettingsRepository.saveQueue.then(async (): Promise<void> => {
      const store = await preferences.getPreferences(context, ReaderSettingsRepository.preferenceName);
      await store.put('fontSize', Math.max(5, Math.min(50, Math.round(settings.fontSize))));
      await store.put('paragraphSpacing', Math.max(0, Math.min(20, Math.round(settings.paragraphSpacing))));
      await store.put('lineSpacingExtra', Math.max(0, Math.min(20, Math.round(settings.lineSpacing))));
      await store.put('letterSpacing', Math.round(Math.max(-0.5, Math.min(0.5, settings.letterSpacing)) * 100) / 100);
      await store.put('paragraphIndent', settings.paragraphIndent);
      await store.put('textFont', settings.textFont);
      await store.put('titleFont', settings.titleFont);
      await store.put('system_typefaces', Math.max(0, Math.min(2, Math.round(settings.systemTypefaces))));
      await store.put('fontFolder', settings.fontFolder);
      await store.put('textItalic', settings.textItalic);
      await store.put('textBold', ReaderSettingsRepository.normalizeInteger(settings.textBold, 0, 1000, 500));
      await store.put('textShadow', settings.textShadow);
      await store.put('shadowRadius', Math.max(0, Math.min(100, settings.shadowRadius)));
      await store.put('shadowDx', Math.max(-50, Math.min(50, settings.shadowDx)));
      await store.put('shadowDy', Math.max(-50, Math.min(50, settings.shadowDy)));
      await store.put('shadowColor', ReaderSettingsRepository.normalizeHexColor(
        settings.textShadowColor, '#3E3D3B'));
      await store.put('shadowColorN', ReaderSettingsRepository.normalizeHexColor(
        settings.textShadowColorN, '#3E3D3B'));
      await store.put('underline', settings.underline);
      await store.put('dottedLine', settings.underline && settings.dottedLine);
      await store.put('underlineColor', ReaderSettingsRepository.normalizeHexColor(
        settings.underlineColor, '#3E3D3B'));
      await store.put('underlineColorNight', ReaderSettingsRepository.normalizeHexColor(
        settings.underlineColorNight, '#ADADAD'));
      await store.put('underlineHeight', Math.max(0, Math.min(20, Math.round(settings.underlineHeight))));
      await store.put('underlinePadding', Math.max(0, Math.min(20, Math.round(settings.underlinePadding))));
      await store.put('underlineExtend', settings.underlineExtend === true);
      await store.put('useUnderline', settings.useUnderline === true);
      await store.put('readUrlInBrowser', settings.readUrlInBrowser === true);
      await store.put('useNewTocSheet', settings.useNewTocSheet === true);
      await store.put('optimizeRender', settings.optimizeRender === true);
      await store.put('dottedBase', Math.max(0, Math.min(20, Math.round(settings.dottedBase))));
      await store.put('dottedRatio', Math.max(0, Math.min(20, Math.round(settings.dottedRatio))));
      await store.put('textFullJustify', settings.textFullJustify);
      await store.put('textBottomJustify', settings.textBottomJustify);
      await store.put('paddingTop', Math.max(0, Math.min(300, Math.round(settings.paddingSettings.paddingTop))));
      await store.put('paddingBottom', Math.max(0, Math.min(300, Math.round(settings.paddingSettings.paddingBottom))));
      await store.put('paddingLeft', Math.max(0, Math.min(300, Math.round(settings.paddingSettings.paddingLeft))));
      await store.put('paddingRight', Math.max(0, Math.min(300, Math.round(settings.paddingSettings.paddingRight))));
      await store.put('headerPaddingTop', Math.max(0, Math.min(300, Math.round(settings.paddingSettings.headerPaddingTop))));
      await store.put('headerPaddingBottom', Math.max(0, Math.min(300, Math.round(settings.paddingSettings.headerPaddingBottom))));
      await store.put('headerPaddingLeft', Math.max(0, Math.min(300, Math.round(settings.paddingSettings.headerPaddingLeft))));
      await store.put('headerPaddingRight', Math.max(0, Math.min(300, Math.round(settings.paddingSettings.headerPaddingRight))));
      await store.put('footerPaddingTop', Math.max(0, Math.min(300, Math.round(settings.paddingSettings.footerPaddingTop))));
      await store.put('footerPaddingBottom', Math.max(0, Math.min(300, Math.round(settings.paddingSettings.footerPaddingBottom))));
      await store.put('footerPaddingLeft', Math.max(0, Math.min(300, Math.round(settings.paddingSettings.footerPaddingLeft))));
      await store.put('footerPaddingRight', Math.max(0, Math.min(300, Math.round(settings.paddingSettings.footerPaddingRight))));
      await store.put('backgroundStyles',
        ReaderSettingsRepository.encodeBackgroundStyles(settings.backgroundStyles));
      const styleUpperBound = Math.max(0, settings.backgroundStyles.length - 1);
      await store.put('paperIndex', Math.max(0, Math.min(styleUpperBound, Math.round(settings.paperIndex))));
      await store.put('themeGridColumns', Math.max(2, Math.min(6, Math.round(settings.themeGridColumns))));
      await store.put('dayPaperIndex', Math.max(0, Math.min(styleUpperBound, Math.round(settings.dayPaperIndex))));
      await store.put('nightPaperIndex', Math.max(0, Math.min(styleUpperBound, Math.round(settings.nightPaperIndex))));
      await store.put('readerNightMode', settings.readerNightMode);
      await store.put('shareLayout', settings.shareLayout);
      await store.put('showBottomActionText', settings.showBottomActionText);
      await store.put('bottomIconStyle', Math.max(0, Math.min(2, Math.round(settings.bottomIconStyle))));
      await store.put('bottomItemsPerRow', Math.max(2, Math.min(8, Math.round(settings.bottomItemsPerRow))));
      await store.put('bottomRowCount', Math.max(1, Math.min(2, Math.round(settings.bottomRowCount))));
      await store.put('bottomActions', ReaderSettingsRepository.encodeBottomActions(settings.bottomActions));
      await store.put('topActions', ReaderSettingsRepository.encodeTopActions(settings.topActions));
      await store.put('progressBehavior', settings.progressBehavior === 'chapter' ? 'chapter' : 'page');
      await store.put('readSliderMode', settings.readSliderMode === '1' ? '1' : '0');
      await store.put('pageTouchSlop', Math.max(0, Math.min(1000, Math.round(settings.pageTouchSlop))));
    await store.put('lastMarkingStyle', settings.lastMarkingStyle);
      await store.put('tocUiUseReplace', settings.tocUseReplace);
      await store.put('tocCountWords', settings.tocShowWordCount);
      await store.put('clickImgWay', ['0', '1', '2', '3', '4'].includes(settings.clickImageBehavior)
        ? settings.clickImageBehavior : '2');
      await store.put('clickRegionActions', JSON.stringify(
        ReaderSettingsRepository.normalizeClickRegionActions(JSON.stringify(settings.clickRegionActions))));
      await store.put('hideStatusBar', settings.hideStatusBar);
      await store.put('hideNavigationBar', settings.hideNavigationBar);
      await store.put('paperStyleVersion', 1);
      await store.put('showQuickActions', settings.showQuickActions);
      await store.put('autoReadSpeed', Math.max(1, Math.min(120, Math.round(settings.autoReadSpeed))));
      await store.put('pageAnimation', Math.max(0, Math.min(5, Math.round(settings.pageAnimation))));
      await store.put('pageAnimationEInk', Math.max(0, Math.min(5, Math.round(settings.pageAnimationEInk))));
      await store.put('animationSpeed', Math.max(0, Math.min(3, Math.round(settings.animationSpeed))));
      await store.put('screenOrientation', ['0', '1', '2', '3', '4', '5'].includes(settings.screenOrientation)
        ? settings.screenOrientation : '0');
      await store.put('keep_light', ['0', '60', '300', '600', '-1'].includes(settings.keepLight)
        ? settings.keepLight : '0');
      await store.put('volumeKeyPage', settings.volumeKeyPage);
      await store.put('volumeKeyPageOnPlay', settings.volumeKeyPageOnPlay === true);
      await store.put('keyPageOnLongPress', settings.keyPageOnLongPress);
      await store.put('noAnimScrollPage', settings.noAnimScrollPage);
      await store.put('prevKeyCodes', ReaderSettingsRepository.normalizeKeyCodes(settings.prevKeys));
      await store.put('nextKeyCodes', ReaderSettingsRepository.normalizeKeyCodes(settings.nextKeys));
      await store.put('mouseWheelPage', settings.mouseWheelPage === true);
      await store.put('expandTextMenu', settings.expandTextMenu === true);
      await store.put('showSelectMenuIcon', settings.showSelectMenuIcon !== false);
      await store.put('textSelectMenuConfig', typeof settings.textSelectMenuConfig === 'string' ? settings.textSelectMenuConfig : '');
      await store.put('doubleHorizontalPage', ReaderSettingsRepository.normalizeColumnMode(settings.doubleHorizontalPage, '0'));
      await store.put('autoSuggestDayNight', settings.autoSuggestDayNight === true);
      await store.put('disableReturnKey', settings.disableReturnKey === true);
      await store.put('autoChangeSource', settings.autoChangeSource !== false);
      await store.put('defaultSourceChangeAll', settings.defaultSourceChangeAll !== false);
      await store.put('brightness', Math.max(0, Math.min(100, Math.round(settings.readBrightness))));
      await store.put('readBrightnessMode', settings.showBrightnessView === '1' || settings.showBrightnessView === '2'
        ? settings.showBrightnessView : '0');
      await store.put('readBrightnessControlPosition', settings.brightnessVwPos === '0' ? '0' : '1');
      await store.put('brightnessAuto', settings.brightnessAuto !== false);
      await store.put('readBodyToLh', settings.readBodyToLh !== false);
      await store.put('useZhLayout', settings.useZhLayout === true);
      await store.put('paddingDisplayCutouts', settings.paddingDisplayCutouts === true);
      await store.put('adaptSpecialStyle', settings.adaptSpecialStyle !== false);
      // 抓取侧读的是快照，保存后立刻同步，避免「刚改完设置、下一章还按旧值净化」。
      ReaderSettingsRepository.adaptSpecialStyleSnapshot = settings.adaptSpecialStyle !== false;
      await store.put('readMenuBottomCornerRadius',
        Math.max(0, Math.min(32, Math.round(settings.readMenuBottomCornerRadius))));
      await store.put('readMenuFloatingBottomBar', settings.readMenuFloatingBottomBar !== false);
      await store.put('readMenuBottomBarBlurMode',
        Math.max(0, Math.min(2, Math.round(settings.readMenuBottomBarBlurMode))));
      await store.put('readMenuBottomBarBlurStyle',
        settings.readMenuBottomBarBlurStyle === 1 ? 1 : 0);
      await store.put('readMenuBottomBarLiquidGlassButtons',
        settings.readMenuBottomBarLiquidGlassButtons === true);
      await store.put('readMenuBlurAlpha', Math.max(0, Math.min(100, Math.round(settings.readMenuBlurAlpha))));
      await store.put('readMenuTopBarTitleCapsule', settings.readMenuTopBarTitleCapsule === true);
      await store.put('titleBarMode', ['0', '1', '2', '3'].includes(settings.titleBarMode)
        ? settings.titleBarMode : '1');
      await store.put('titleBarCompact', settings.titleBarCompact === true);
      await store.put('titleBarIconStyle', Math.max(0, Math.min(2, Math.round(settings.titleBarIconStyle))));
      await store.put('readMenuTopBarBlurMode', Math.max(0, Math.min(2, Math.round(settings.readMenuTopBarBlurMode))));
      await store.put('readMenuTopBarBlurStyle', settings.readMenuTopBarBlurStyle === 1 ? 1 : 0);
      await store.put('readMenuTopBarLiquidGlassButtons', settings.readMenuTopBarLiquidGlassButtons === true);
      await store.put('readMenuTopBarMergeButtons', settings.readMenuTopBarMergeButtons === true);
      await store.put('readBarStyle', Math.max(0, Math.min(2, Math.round(settings.readBarStyle))));
      await store.put('readMenuPaletteStyle',
        ReaderSettingsRepository.normalizePaletteStyle(settings.readMenuPaletteStyle));
      await store.put('readMenuColorMode', Math.max(0, Math.min(1, Math.round(settings.readMenuColorMode))));
      await store.put('readMenuBgColor', ReaderSettingsRepository.normalizeOptionalHexColor(settings.readMenuBgColor));
      await store.put('readMenuBgColorNight',
        ReaderSettingsRepository.normalizeOptionalHexColor(settings.readMenuBgColorNight));
      await store.put('readMenuContainerColor',
        ReaderSettingsRepository.normalizeOptionalHexColor(settings.readMenuContainerColor));
      await store.put('readMenuContainerColorNight',
        ReaderSettingsRepository.normalizeOptionalHexColor(settings.readMenuContainerColorNight));
      await store.put('readMenuAccentColor',
        ReaderSettingsRepository.normalizeOptionalHexColor(settings.readMenuAccentColor));
      await store.put('readMenuAccentColorNight',
        ReaderSettingsRepository.normalizeOptionalHexColor(settings.readMenuAccentColorNight));
      await store.put('readMenuBorderWidth',
        Math.max(0, Math.min(4, Math.round(settings.readMenuBorderWidth))));
      await store.put('readMenuBorderColor',
        ReaderSettingsRepository.normalizeOptionalHexColor(settings.readMenuBorderColor));
      await store.put('readMenuBorderColorNight',
        ReaderSettingsRepository.normalizeOptionalHexColor(settings.readMenuBorderColorNight));
      await store.put('readMenuBlurRadius',
        Math.max(0, Math.min(32, Math.round(settings.readMenuBlurRadius))));
      await store.put('readMenuTextColor',
        ReaderSettingsRepository.normalizeOptionalHexColor(settings.readMenuTextColor));
      await store.put('readMenuTextColorNight',
        ReaderSettingsRepository.normalizeOptionalHexColor(settings.readMenuTextColorNight));
      await store.put('readMenuBlurColor',
        ReaderSettingsRepository.normalizeOptionalHexColor(settings.readMenuBlurColor));
      await store.put('readMenuBlurColorNight',
        ReaderSettingsRepository.normalizeOptionalHexColor(settings.readMenuBlurColorNight));
      await store.put('showTitleBarIcons', settings.showTitleBarIcons === true);
      await store.put('titleBarIconPosition',
        Math.max(0, Math.min(3, Math.round(settings.titleBarIconPosition))));
      await store.put('readMenuFloatingIconLiquidGlass', settings.readMenuFloatingIconLiquidGlass === true);
      await store.put('floatingIcons', ReaderSettingsRepository.encodeTopActions(settings.floatingIcons));
      await store.put('titleBarCustomIcons',
        ReaderSettingsRepository.normalizeCustomIconMap(settings.titleBarCustomIcons));
      await store.put('readMenuCustomIcons',
        ReaderSettingsRepository.normalizeCustomIconMap(settings.readMenuCustomIcons));
      await store.put('readMenuLensRadius',
        Math.max(0, Math.min(48, Math.round(settings.readMenuLensRadius))));
      await store.put('readBarStyleFollowPage', settings.readBarStyleFollowPage === true);
      await store.put('moreActionsConfig', settings.moreActionsConfig);
      await store.put('showMenuIcon', settings.showMenuIcon === true);
      await store.put('showReadTitleAddition', settings.showReadTitleAddition === true);
      await store.put('menuAlpha', Math.max(0, Math.min(100, Math.round(settings.menuAlpha))));
      await store.put('readingAnchorEnabled', settings.readingAnchorEnabled);
      await store.put('readAloudDetachReminderEnabled', settings.readAloudDetachReminderEnabled === true);
      await store.put('swipeToAddBookmark', settings.swipeToAddBookmark);
      await store.put('bookmarkBadgeSize', Math.max(0, Math.min(50, Math.round(settings.bookmarkBadgeSize))));
      await store.put('bookmarkBadgeImage', settings.bookmarkBadgeImage);
      await store.put('selectText', settings.selectText);
      await store.put('sliderVibrator', settings.sliderVibrator);
      await store.put('selectVibrator', settings.selectVibrator);
      await store.put('chineseConverterType', Math.max(0, Math.min(2, Math.round(settings.chineseConverterType))));
      // 颜色统一存成大写 #RRGGBB / #AARRGGBB，与 normalizeHexColor 的判定一致。
      await store.put('textColor', settings.textColor);
      await store.put('textColorNight', settings.textColorNight);
      await store.put('textAccentColor', settings.textAccentColor);
      await store.put('textAccentColorNight', settings.textAccentColorNight);
      await store.put('bgStr', settings.bgStr);
      await store.put('bgStrNight', settings.bgStrNight);
      await store.put('bgType', Math.max(0, Math.min(2, Math.round(settings.bgType))));
      await store.put('bgTypeNight', Math.max(0, Math.min(2, Math.round(settings.bgTypeNight))));
      await store.put('bgAlpha', Math.max(0, Math.min(100, Math.round(settings.bgAlpha))));
      await store.put('darkStatusIcon', settings.darkStatusIcon);
      await store.put('darkStatusIconNight', settings.darkStatusIconNight);
      await store.put('titleMode', Math.max(0, Math.min(2, Math.round(settings.titleMode))));
      await store.put('titleSize', Math.max(0, Math.min(100, Math.round(settings.titleSize))));
      await store.put('titleSizeRelative', settings.titleSizeRelative);
      await store.put('titleTopSpacing', Math.max(0, Math.min(100, Math.round(settings.titleTopSpacing))));
      await store.put('titleBottomSpacing', Math.max(0, Math.min(100, Math.round(settings.titleBottomSpacing))));
      await store.put('titleColor', settings.titleColor);
      await store.put('titleColorNight', settings.titleColorNight);
      await store.put('titleBold', Math.max(0, Math.min(900, Math.round(settings.titleBold))));
      await store.put('titleLineSpacingExtra', Math.max(0, Math.min(20, Math.round(settings.titleLineSpacingExtra))));
      await store.put('titleLineSpacingSub', Math.max(0, Math.min(20, Math.round(settings.titleLineSpacingSub))));
      await store.put('titleSegType', Math.max(0, Math.min(3, Math.round(settings.titleSegType))));
      await store.put('titleSegScaling', Math.max(1, Math.min(2, settings.titleSegScaling)));
      await store.put('titleSegDistance', Math.max(0, Math.min(100, Math.round(settings.titleSegDistance))));
      await store.put('titleSegFlag', settings.titleSegFlag);
      await store.put('maxLengthWithNoToc', Math.max(3000, Math.min(100000, Math.round(settings.maxLengthWithNoToc))));
      await store.put('eyeProtectionEnabled', settings.eyeProtectionEnabled);
      await store.put('eyeProtectionAutoNight', settings.eyeProtectionAutoNight);
      await store.put('eyeProtectionSchedule', settings.eyeProtectionSchedule);
      await store.put('eyeProtectionIntensity', Math.max(0, Math.min(100, Math.round(settings.eyeProtectionIntensity))));
      await store.put('eyeProtectionStartTime', ReaderSettingsRepository.normalizeTime(
        settings.eyeProtectionStartTime, '22:00'));
      await store.put('eyeProtectionEndTime', ReaderSettingsRepository.normalizeTime(
        settings.eyeProtectionEndTime, '07:00'));
      await store.put('headerMode', Math.max(0, Math.min(2, Math.round(settings.headerMode))));
      await store.put('footerMode', Math.max(0, Math.min(1, Math.round(settings.footerMode))));
      await store.put('showHeaderLine', settings.showHeaderLine);
      await store.put('showFooterLine', settings.showFooterLine);
      await store.put('tipHeaderLeft', settings.tipHeaderLeft);
      await store.put('tipHeaderMiddle', settings.tipHeaderMiddle);
      await store.put('tipHeaderRight', settings.tipHeaderRight);
      await store.put('tipFooterLeft', settings.tipFooterLeft);
      await store.put('tipFooterMiddle', settings.tipFooterMiddle);
      await store.put('tipFooterRight', settings.tipFooterRight);
      await store.put('customTipHeaderLeft', settings.customTipHeaderLeft);
      await store.put('customTipHeaderMiddle', settings.customTipHeaderMiddle);
      await store.put('customTipHeaderRight', settings.customTipHeaderRight);
      await store.put('customTipFooterLeft', settings.customTipFooterLeft);
      await store.put('customTipFooterMiddle', settings.customTipFooterMiddle);
      await store.put('customTipFooterRight', settings.customTipFooterRight);
      await store.put('headerFont', settings.headerFont);
      await store.put('footerFont', settings.footerFont);
      await store.put('headerFontSize', Math.max(0, Math.min(100, Math.round(settings.headerFontSize))));
      await store.put('footerFontSize', Math.max(0, Math.min(100, Math.round(settings.footerFontSize))));
      await store.put('applyHeaderStyle', settings.applyHeaderStyle);
      await store.put('tipHeaderColor', settings.tipHeaderColor);
      await store.put('tipHeaderColorNight', settings.tipHeaderColorNight);
      await store.put('tipFooterColor', settings.tipFooterColor);
      await store.put('tipFooterColorNight', settings.tipFooterColorNight);
      await store.put('tipDividerColor', settings.tipDividerColor);
      await store.flush();
    });
    ReaderSettingsRepository.saveQueue = operation.then((): void => {}, (_error: Error): void => {});
    return operation;
  }

  private static migrateLegacyPaperIndex(index: number): number {
    if (index === 0) { return 1; }
    if (index === 1) { return 3; }
    if (index === 2) { return 0; }
    return 2;
  }

  private static normalizeTipValue(value: number | boolean | string | bigint | Uint8Array | object, fallback: number): number {
    return typeof value === 'number' && Number.isInteger(value) ? Math.max(0, Math.min(20, value)) : fallback;
  }

  private static normalizeClickRegionActions(value: number | boolean | string | bigint | Uint8Array | object): string[] {
    let parsed: string[] = [];
    if (typeof value === 'string') {
      try {
        const result: string[] = JSON.parse(value);
        if (Array.isArray(result)) { parsed = result; }
      } catch (_) {
        parsed = [];
      }
    }
    return READER_CLICK_REGION_DEFAULTS.map((fallback: string, index: number): string => {
      const action = parsed[index];
      return typeof action === 'string' && READER_CLICK_REGION_ACTIONS.includes(action) ? action : fallback;
    });
  }

  private static normalizeInteger(value: number | boolean | string | bigint | Uint8Array | object, minimum: number, maximum: number, fallback: number): number {
    return typeof value === 'number' && Number.isInteger(value)
      ? Math.max(minimum, Math.min(maximum, value)) : fallback;
  }

  private static normalizeTime(value: number | boolean | string | bigint | Uint8Array | object, fallback: string): string {
    if (typeof value !== 'string' || !/^\d{2}:\d{2}$/.test(value)) { return fallback; }
    const parts: string[] = value.split(':');
    const hour: number = Number(parts[0]);
    const minute: number = Number(parts[1]);
    return hour >= 0 && hour < 24 && minute >= 0 && minute < 60 ? value : fallback;
  }

  private static normalizeColor(value: number | boolean | string | bigint | Uint8Array | object, fallback: number): number {
    return typeof value === 'number' && Number.isInteger(value) ? value : fallback;
  }

  private static normalizeHexColor(value: number | boolean | string | bigint | Uint8Array | object, fallback: string): string {
    if (typeof value !== 'string') { return fallback; }
    const normalized = value.trim().toUpperCase();
    return /^#[0-9A-F]{6}$/.test(normalized) || /^#[0-9A-F]{8}$/.test(normalized)
      ? normalized : fallback;
  }

  /**
   * 可选颜色：空串是合法值（表示「未设置、回落正文色」），对齐上游 titleColor 默认 0 的语义。
   * 非空时必须是 #RRGGBB 或 #RRGGBBAA，否则回落到空串。
   */
  private static normalizeOptionalHexColor(value: number | boolean | string | bigint | Uint8Array | object): string {
    if (typeof value !== 'string') { return ''; }
    const normalized = value.trim().toUpperCase();
    if (normalized.length === 0) { return ''; }
    return /^#[0-9A-F]{6}$/.test(normalized) || /^#[0-9A-F]{8}$/.test(normalized)
      ? normalized : '';
  }

  /**
   * 调色板样式归一：空串是合法值（上游默认 `""`，表示跟随系统）；
   * 非空时只保留 `array_values.xml:101-111` 列出的九个取值，脏数据一律回落空串。
   */
  private static normalizePaletteStyle(value: number | boolean | string | bigint | Uint8Array | object): string {
    if (typeof value !== 'string') { return ''; }
    const normalized = value.trim();
    if (normalized.length === 0) { return ''; }
    return PALETTE_STYLE_VALUES.includes(normalized) ? normalized : '';
  }

  /**
   * 小数归一：上游 titleSegScaling 的规则是「负值非法回落 1，上限 2」（ReadBookConfig.kt:283-286），
   * 与整数夹取语义不同，单列一个函数。
   */
  /**
   * 键值串归一：上游把键值存成英文逗号分隔的整数串（`ReadBookController.kt:3241-3247` 用
   * `split(",").contains(keyCode.toString())` 比对）。这里只保留能解析成非负整数的项并去重，
   * 顺带把分隔符统一成全角逗号与空格都认的写法，避免脏数据让整串失效。
   */
  private static normalizeKeyCodes(value: number | boolean | string | bigint | Uint8Array | object): string {
    if (typeof value !== 'string') { return ''; }
    const codes: number[] = [];
    for (const piece of value.split(',')) {
      const trimmed = piece.trim();
      if (trimmed.length === 0) { continue; }
      const parsed = Number(trimmed);
      if (!Number.isInteger(parsed) || parsed <= 0) { continue; }
      if (!codes.includes(parsed)) { codes.push(parsed); }
    }
    return codes.join(',');
  }

  /**
   * 双页模式只认上游四档（`ReaderColumnMode.fromPreference`）：
   * `'1'` 全局双页、`'2'` 横屏双页、`'3'` 平板或横屏双页、其他一律 `'0'` 全局单页。
   */
  private static normalizeColumnMode(value: number | boolean | string | bigint | Uint8Array | object,
    fallback: string): string {
    if (typeof value !== 'string') { return fallback; }
    return value === '1' || value === '2' || value === '3' ? value : '0';
  }

  private static normalizeFraction(value: number | boolean | string | bigint | Uint8Array | object,
    lower: number, upper: number, fallback: number): number {
    if (typeof value !== 'number' || !Number.isFinite(value)) { return fallback; }
    if (value < 0) { return 1; }
    return Math.max(lower, Math.min(upper, value));
  }

  private static clampStyleIndex(value: number, fallback: number, styleCount: number): number {
    if (typeof value !== 'number' || !Number.isInteger(value)) { return fallback; }
    return Math.max(0, Math.min(Math.max(0, styleCount - 1), value));
  }

  /**
   * 样式表编码成 preferences 字符串。用 JSON 而不是 `id,name,color;` 这种自造格式，
   * 是因为名字里可能出现任何字符（包括分隔符），JSON 不用管转义。
   */
  private static encodeBackgroundStyles(styles: ReaderBackgroundStyle[]): string {
    return JSON.stringify(styles);
  }

  /**
   * 解码样式表。存量设备上这个键还不存在，会拿到默认值；键存在但内容坏掉时也回落到默认，
   * 不让一份坏数据把设置页整个卡死。
   *
   * 落盘后 `READER_STYLE_PRESET_COUNT` 以内的条目理论上不会变，但为防外部改坏，
   * 这里只做「至少要有预设那么多条」的兜底补齐，不强行覆盖用户改名。
   */
  private static decodeBackgroundStyles(
    value: number | boolean | string | bigint | Uint8Array | object,
    fallback: ReaderBackgroundStyle[]
  ): ReaderBackgroundStyle[] {
    if (typeof value !== 'string' || value.length === 0) {
      return copyReaderBackgroundStyles(fallback);
    }
    let parsed: ReaderBackgroundStyle[];
    try {
      parsed = JSON.parse(value) as ReaderBackgroundStyle[];
    } catch (error) {
      console.warn(`[ReaderSettings] 解析背景样式失败: ${error}`);
      return copyReaderBackgroundStyles(fallback);
    }
    if (!Array.isArray(parsed)) {
      return copyReaderBackgroundStyles(fallback);
    }
    const styles: ReaderBackgroundStyle[] = [];
    for (let index = 0; index < parsed.length; index++) {
      const item = parsed[index];
      if (item === null || item === undefined) { continue; }
      const id = typeof item.id === 'string' && item.id.length > 0 ? item.id : `style-${index}`;
      const name = typeof item.name === 'string' ? item.name : '';
      const dayColor = ReaderSettingsRepository.normalizeHexColor(item.dayColor,
        READER_BACKGROUND_STYLES[0].dayColor);
      const nightColor = ReaderSettingsRepository.normalizeHexColor(item.nightColor,
        READER_BACKGROUND_STYLES[0].nightColor);
      const preset = READER_BACKGROUND_STYLES[Math.min(index, READER_BACKGROUND_STYLES.length - 1)];
      const textColor = ReaderSettingsRepository.normalizeHexColor(item.textColor, preset.textColor);
      const textColorNight = ReaderSettingsRepository.normalizeHexColor(item.textColorNight,
        preset.textColorNight);
      styles.push({ id: id, name: name, dayColor: dayColor, nightColor: nightColor,
        textColor: textColor, textColorNight: textColorNight });
    }
    // 预设不足时用内置表补齐，保证 paperIndex 的 0..PRESET_COUNT-1 语义始终成立。
    for (let index = styles.length; index < READER_STYLE_PRESET_COUNT; index++) {
      const preset = READER_BACKGROUND_STYLES[Math.min(index, READER_BACKGROUND_STYLES.length - 1)];
      styles.push({
        id: preset.id,
        name: preset.name,
        dayColor: preset.dayColor,
        nightColor: preset.nightColor,
        textColor: preset.textColor,
        textColorNight: preset.textColorNight
      });
    }
    return styles;
  }

  /**
   * 自定义图标路径表归一：上游 `ReadBookConfig.kt:146-150` 把偏好里的字符串解析成
   * `Map<String, String>`，这里保持同样的 `id,path;` 编码，只保留 id 合法且 path 非空的项。
   */
  private static normalizeCustomIconMap(value: number | boolean | string | bigint | Uint8Array | object): string {
    if (typeof value !== 'string') { return ''; }
    const allowed: string[] = READER_ACTION_OPTIONS.map((option: ReaderActionOption) => option.id as string);
    const entries: string[] = [];
    const seen: string[] = [];
    for (const piece of value.split(';')) {
      const trimmed = piece.trim();
      if (trimmed.length === 0) { continue; }
      const parts: string[] = trimmed.split(',');
      const id: string = (parts[0] ?? '').trim();
      const path: string = parts.slice(1).join(',').trim();
      if (!allowed.includes(id) || path.length === 0 || seen.includes(id)) { continue; }
      seen.push(id);
      entries.push(`${id},${path}`);
    }
    return entries.join(';');
  }

  /** 自定义图标路径表的读取：`id,path;` 解成 Map 语义的键值对数组。 */
  static decodeCustomIconMap(value: string): Map<string, string> {
    const result: Map<string, string> = new Map<string, string>();
    for (const piece of value.split(';')) {
      const trimmed = piece.trim();
      if (trimmed.length === 0) { continue; }
      const parts: string[] = trimmed.split(',');
      const id: string = (parts[0] ?? '').trim();
      const path: string = parts.slice(1).join(',').trim();
      if (id.length > 0 && path.length > 0) { result.set(id, path); }
    }
    return result;
  }

  private static encodeBottomActions(items: ReaderBottomActionConfig[]): string {
    return ReaderSettingsRepository.encodeActions(items);
  }

  private static encodeTopActions(items: ReaderBottomActionConfig[]): string {
    return ReaderSettingsRepository.encodeActions(items);
  }

  private static encodeActions(items: ReaderBottomActionConfig[]): string {
    return items.map((item: ReaderBottomActionConfig) => `${item.id},${item.enabled}`).join(';');
  }

  private static normalizeBottomActions(value: string): ReaderBottomActionConfig[] {
    return ReaderSettingsRepository.normalizeActions(value, READER_LOCAL_BOTTOM_ACTION_DEFAULTS);
  }

  private static normalizeTopActions(value: string): ReaderBottomActionConfig[] {
    return ReaderSettingsRepository.normalizeActions(value, READER_LOCAL_TOP_ACTION_DEFAULTS);
  }

  private static normalizeActions(value: string, defaults: ReaderBottomActionConfig[]): ReaderBottomActionConfig[] {
    const allowed = defaults.map((item: ReaderBottomActionConfig) => item.id);
    const result: ReaderBottomActionConfig[] = [];
    value.split(';').forEach((entry: string) => {
      const parts = entry.split(',');
      const storedId = parts[0] ?? '';
      const id = storedId === 'moreActions' ? 'more_actions' : storedId;
      if (allowed.includes(id) && !result.some((saved: ReaderBottomActionConfig) => saved.id === id)) {
        result.push({ id: id, enabled: parts[1] === 'true' });
      }
    });
    defaults.forEach((item: ReaderBottomActionConfig) => {
      if (!result.some((saved: ReaderBottomActionConfig) => saved.id === item.id)) {
        result.push({ id: item.id, enabled: item.enabled });
      }
    });
    return result;
  }

  /**
   * 把「更多」面板条目编码成上游 `moreActionsConfig` 的 `id,enabled;` 形式
   * （上游 `ReadButtonConfigDelegate.kt:75-84 saveMoreActions`）。
   */
  static encodeMoreActions(items: ReaderMoreActionConfig[]): string {
    return items.map((item: ReaderMoreActionConfig) => `${item.id},${item.enabled}`).join(';');
  }

  /**
   * 解析上游 `moreActionsConfig`（`ReadButtonConfigDelegate.kt:86-98 parseMoreActions`）：
   * 空串表示全部默认开启；非空时按 `;` 拆、只保留默认池里的 id 且去重，
   * **未出现在串里的项补默认值（上游补 true）** —— 与顶栏/底栏「默认关闭」相反。
   */
  static decodeMoreActions(value: string): ReaderMoreActionConfig[] {
    const allowed = READER_MORE_ACTION_DEFAULTS.map((item: ReaderMoreActionConfig) => item.id);
    const result: ReaderMoreActionConfig[] = [];
    value.split(';').forEach((entry: string) => {
      const parts = entry.split(',');
      const id = parts[0] ?? '';
      if (allowed.includes(id) && !result.some((saved: ReaderMoreActionConfig) => saved.id === id)) {
        result.push({ id: id, enabled: parts[1] !== 'false' });
      }
    });
    READER_MORE_ACTION_DEFAULTS.forEach((item: ReaderMoreActionConfig) => {
      if (!result.some((saved: ReaderMoreActionConfig) => saved.id === item.id)) {
        result.push({ id: item.id, enabled: item.enabled });
      }
    });
    return result;
  }
}
