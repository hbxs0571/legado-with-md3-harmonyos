/**
 * 阅读界面的契约（UiState / Intent / Effect / Sheet / Dialog / ConfigUpdate）。
 *
 * 上游：`app/src/main/java/io/legado/app/ui/book/read/ReadBookContract.kt`（2083 行）。
 * 逐条对齐，平台差异只有以下几处，别处不改名、不改默认值：
 *
 * 1. `android.net.Uri` → 沙箱路径字符串（本地文件选择返回 `file://` 或裸路径，没有 `content://`）。
 * 2. `ImmutableList/Map/Set` → 普通数组 / `Map` / `Set`（ArkTS 没有持久化集合，状态由调用方复制）。
 * 3. `Long` → `number`；`@StringRes Int` → 资源语义键字符串，文案由界面层映射。
 * 4. `Color`（Compose）→ ARGB `number`。
 * 5. 上游 sealed class 的每个 data class 分支 → 判别联合（`kind` 字符串 + 统一槽位），
 *    因为 ArkTS 不支持「带字段的密封接口继承」，也不支持结构类型互赋。
 * 6. 上游 data class 的 `get()` 派生属性 → 同文件导出的纯函数（`readBookMenuCurrentRoute` 等）。
 * 7. `ConfigUpdate` 每个分支自带的 `actions` 集合 → 由 `configUpdateActions(kind)` 表驱动，
 *    内容与上游逐行一致（含注释里记的旧 View 事件码）。
 *
 * 复用本地既有类型，不重复定义（ArkTS 名义类型，写两遍不能互赋）：
 * - `EyeProtectionUiState` / `eyeProtectionUiStateDefault` / `eyeProtectionConfigured` → `ReadConfigContract`
 * - `ContentProcessConfigUiState` / `ContentProcessItemUi` / `ReplaceRuleItemUi` → `ReplaceRuleContract`
 * - `TextProcessStyle` → `domain/model/BookContentProcessModels`
 * - `SpeechRoleType` / `SPEECH_ROLE_NARRATOR` → `model/readaloud/ReadAloudSpeechModels`
 * - `ReadAloudContentSplitMode` / `ReadAloudTimerMode` → `domain/model/settings/ReadAloudSettings`
 * - `ReadStyleItem` → `domain/model/settings/ReadStyleState`
 * - `BookmarkTargetVerdict` → `data/ReaderBookmarkTarget`
 * - `AiRewritePresetUi` → `model/AiReadTextModels`
 * - `Bookmark` → `data/entities/Bookmark`；`BookMarking` → `data/entities/BookMarking`
 * - `ReaderHighlightRule` → `model/ReaderHighlightRule`；`ReplaceRule` → `model/ReplaceRule`
 * - `BookProgress` → `model/BookProgress`；`Book` / `BookChapter` → `model/Book`；`BookSource` → `model/BookSource`
 */

import { Book, BookChapter } from '../../model/Book';
import { BookSource } from '../../model/BookSource';
import { BookProgress } from '../../model/BookProgress';
import { Bookmark } from '../../data/entities/Bookmark';
import { BookMarking } from '../../data/entities/BookMarking';
import { ReaderHighlightRule } from '../../model/ReaderHighlightRule';
import { ReplaceRule } from '../../model/ReplaceRule';
import { ReadStyleItem } from '../model/settings/ReadStyleState';
import { ReadAloudContentSplitMode, ReadAloudTimerMode } from '../model/settings/ReadAloudSettings';
import { BookmarkTargetVerdict } from '../../data/model/ReaderBookmarkTarget';
import { TextProcessStyle } from '../model/BookContentProcessModels';
import { SpeechRoleType, SPEECH_ROLE_NARRATOR } from '../../model/readaloud/ReadAloudSpeechModels';
import { AiRewritePresetUi } from '../../model/AiReadTextModels';
import { EyeProtectionUiState, eyeProtectionUiStateDefault } from './ReadConfigContract';
import {
  ContentProcessConfigUiState,
  ContentProcessItemUi,
  ReplaceRuleItemUi
} from './ReplaceRuleContract';
import { Strings } from '../../lib/Strings';

// ---------------------------------------------------------------------------
// 上游 `constant/PreferKey.kt:498-507` 的两个取值对象（本地无对应常量，就地定义）
// ---------------------------------------------------------------------------

/** 上游 `ReadMenuBlurMode.None`。 */
export const READ_MENU_BLUR_MODE_NONE: number = 0;
/** 上游 `ReadMenuBlurMode.LiquidGlass`。 */
export const READ_MENU_BLUR_MODE_LIQUID_GLASS: number = 1;
/** 上游 `ReadMenuBlurMode.Haze`。 */
export const READ_MENU_BLUR_MODE_HAZE: number = 2;

/** 上游 `ReadMenuBlurStyle.Solid`。 */
export const READ_MENU_BLUR_STYLE_SOLID: number = 0;
/** 上游 `ReadMenuBlurStyle.Progressive`。 */
export const READ_MENU_BLUR_STYLE_PROGRESSIVE: number = 1;

/** 上游 `ReadAloudSettingsRepository.DEFAULT_INTERFACE_CLASSIC`。 */
export const DEFAULT_READ_ALOUD_INTERFACE_CLASSIC: string = 'classic';
/** 上游 `ReadAloudSettingsRepository.DEFAULT_INTERFACE_PLAYER`。 */
export const DEFAULT_READ_ALOUD_INTERFACE_PLAYER: string = 'player';

/** 上游 `ReadBookUiState.speechAnalysisReasoningLevel` 默认 `AiReasoningLevel.OFF.storageValue`。 */
export const AI_REASONING_LEVEL_OFF_STORAGE: string = 'off';

// ---------------------------------------------------------------------------
// 翻译章节状态（上游 `model/translation/TranslationChapterState.kt:15`，本地无对应物）
// ---------------------------------------------------------------------------

/**
 * 单章翻译状态。上游 `TranslationChapterState.kt:15` 是无值枚举，Kotlin 按声明顺序取 0..4，
 * 这里必须用数字枚举保持同序（`TranslationManager` 把它当任务键的一部分比较，字符串值无法与之对齐）。
 */
export enum TranslationChapterStatus {
  Idle = 0,
  Translating = 1,
  Thinking = 2,
  Translated = 3,
  Failed = 4
}

// ---------------------------------------------------------------------------
// 全文搜索结果（上游 `ui/book/searchContent/SearchResult.kt`，本地 `model/ReaderSearchNav`
// 只带跳转所需的四项，缺 resultText/query 等展示字段，故在此完整定义）
// ---------------------------------------------------------------------------

/** 上游 `SearchResult` 11 字段。`getTitleAnnotatedString` / `getContentAnnotatedString`
 *  是 Compose 的富文本构造，属于渲染层，不进契约。 */
export interface ReadSearchResultUi {
  bookUrl: string;
  /** 该命中是本章第几个结果，阅读页定位用。 */
  resultCountWithinChapter: number;
  resultText: string;
  chapterTitle: string;
  query: string;
  chapterIndex: number;
  /** 命中在 `resultText` 内的字符下标。 */
  queryIndexInResult: number;
  /** 命中在本章正文内的字符下标。 */
  queryIndexInChapter: number;
  matchLength: number;
  isRegex: boolean;
  progressPercent: number;
}

/** 上游 `SearchResult()` 的默认值。 */
export function readSearchResultUiDefault(): ReadSearchResultUi {
  return {
    bookUrl: '',
    resultCountWithinChapter: 0,
    resultText: '',
    chapterTitle: '',
    query: '',
    chapterIndex: 0,
    queryIndexInResult: 0,
    queryIndexInChapter: 0,
    matchLength: 0,
    isRegex: false,
    progressPercent: 0
  };
}

// ---------------------------------------------------------------------------
// 阅读器抽屉 tab（上游 `ui/book/read/sheet/ReaderBookSheetTab`）
// ---------------------------------------------------------------------------

/** 书籍抽屉的四个 tab，序号与上游枚举声明顺序一致。 */
export enum ReaderBookSheetTab {
  Info = 0,
  Catalog = 1,
  Bookmark = 2,
  Marking = 3
}

// ---------------------------------------------------------------------------
// 提醒条
// ---------------------------------------------------------------------------

/** 上游 `ReminderType` 只有一个分支 `DayNightReminder`。 */
export type ReminderKind = 'DayNightReminder';

export interface ReminderType {
  kind: ReminderKind;
  /** 该提醒指向的目标模式是否为夜间。 */
  targetIsNight: boolean;
}

export function reminderDayNight(targetIsNight: boolean): ReminderType {
  return { kind: 'DayNightReminder', targetIsNight };
}

/** 上游 `ReminderUiState`。`actionIntent` 可为空。 */
export interface ReminderUiState {
  id: string;
  message: string;
  actionText: string;
  /** 空串表示没有动作。 */
  actionIntent: ReadBookIntent | undefined;
  type: ReminderType | undefined;
}

// ---------------------------------------------------------------------------
// 菜单路由与菜单状态
// ---------------------------------------------------------------------------

/** 上游 `ReadBookMenuRoute` 八个分支。 */
export type ReadBookMenuRoute =
  | 'Main'
  | 'ReadStyle'
  | 'ReadAloud'
  | 'AutoRead'
  | 'TypographyConfig'
  | 'InformationConfig'
  | 'PaddingConfig'
  | 'ThemeList';

/** 上游 `ReadBookMenuState`。`routeStack` 至少一项（`Main`）。 */
export interface ReadBookMenuState {
  visible: boolean;
  routeStack: ReadBookMenuRoute[];
}

export function readBookMenuStateDefault(): ReadBookMenuState {
  return { visible: false, routeStack: ['Main'] };
}

/** 上游 `ReadBookMenuState.currentRoute`。 */
export function readBookMenuCurrentRoute(state: ReadBookMenuState): ReadBookMenuRoute {
  if (state.routeStack.length === 0) {
    return 'Main';
  }
  return state.routeStack[state.routeStack.length - 1];
}

/** 上游 `ReadBookMenuState.canNavigateBack`。 */
export function readBookMenuCanNavigateBack(state: ReadBookMenuState): boolean {
  return state.routeStack.length > 1;
}

// ---------------------------------------------------------------------------
// 阅读样式配置
// ---------------------------------------------------------------------------

/** 上游 `ReadBookStyleConfig` 27 字段，默认值逐字照抄。 */
export interface ReadBookStyleConfig {
  styleSelect: number;
  styleName: string;
  bgAlpha: number;
  // 日间
  bgType: number;
  bgStr: string;
  darkStatusIcon: boolean;
  // 夜间
  bgTypeNight: number;
  bgStrNight: string;
  darkStatusIconNight: boolean;
  // 电子墨水
  bgTypeEInk: number;
  bgStrEInk: string;
  darkStatusIconEInk: boolean;
  // 正文
  textSize: number;
  textColor: string;
  textColorNight: string;
  textColorEInk: string;
  textFont: string;
  titleFont: string;
  // 翻页动画
  pageAnim: number;
  pageAnimEInk: number;
  /** 翻页速度挡位 0:极速 1:快速 2:适中(默认) 3:优雅。 */
  pageAnimSpeed: number;
  // 布局
  shareLayout: boolean;
  /** 阅读主题弹窗（背景网格）的列数，2..6。 */
  gridColumns: number;
  // 排版自带的菜单配色，DataStore 里 readMenu*Color 为 0 时的回退
  menuBgColorDay: number;
  menuBgColorNight: number;
  menuAccentColorDay: number;
  menuAccentColorNight: number;
  // 样式选择器的配置列表
  configCount: number;
  styleItems: ReadStyleItem[];
}

export function readBookStyleConfigDefault(): ReadBookStyleConfig {
  return {
    styleSelect: 0,
    styleName: Strings.get('text'),
    bgAlpha: 1,
    bgType: 0,
    bgStr: '#EEEEEE',
    darkStatusIcon: true,
    bgTypeNight: 0,
    bgStrNight: '#000000',
    darkStatusIconNight: false,
    bgTypeEInk: 0,
    bgStrEInk: '#FFFFFF',
    darkStatusIconEInk: true,
    textSize: 20,
    textColor: '#3E3D3B',
    textColorNight: '#CCCCCC',
    textColorEInk: '#000000',
    textFont: '',
    titleFont: '',
    pageAnim: 0,
    pageAnimEInk: 4,
    pageAnimSpeed: 2,
    shareLayout: false,
    gridColumns: 4,
    menuBgColorDay: 0,
    menuBgColorNight: 0,
    menuAccentColorDay: 0,
    menuAccentColorNight: 0,
    configCount: 1,
    styleItems: []
  };
}

/** 上游 `ReadBookStyleConfig.isDayBgImage`：`bgType != 0`。 */
export function readBookStyleIsDayBgImage(config: ReadBookStyleConfig): boolean {
  return config.bgType !== 0;
}

/** 上游 `ReadBookStyleConfig.isNightBgImage`：`bgTypeNight != 0`。 */
export function readBookStyleIsNightBgImage(config: ReadBookStyleConfig): boolean {
  return config.bgTypeNight !== 0;
}

// ---------------------------------------------------------------------------
// 排版面板状态
// ---------------------------------------------------------------------------

/** 上游 `ReadSheetConfigUiState` 88 字段，默认值逐字照抄。 */
export interface ReadSheetConfigUiState {
  /** 正文字号（sp）。正文排版与高亮预览用它。 */
  textSize: number;
  letterSpacing: number;
  lineSpacing: number;
  paragraphSpacing: number;
  paragraphIndentCount: number;
  textItalic: boolean;
  textBold: number;
  chineseConverterType: number;
  textColor: number;
  textAccentColor: number;
  titleMode: number;
  titleBold: number;
  titleSegType: number;
  titleSegDistance: number;
  titleSegFlag: string;
  titleSegScaling: number;
  titleLineSpacingExtra: number;
  titleLineSpacingSub: number;
  titleSize: number;
  titleSizeRelative: boolean;
  titleTopSpacing: number;
  titleBottomSpacing: number;
  titleColor: number;
  titleColorNight: number;
  textColorDay: number;
  textColorNight: number;
  textShadow: boolean;
  textShadowColor: number;
  shadowRadius: number;
  shadowDx: number;
  shadowDy: number;
  underline: boolean;
  dottedLine: boolean;
  underlineExtend: boolean;
  underlineColor: number;
  underlineHeight: number;
  underlinePadding: number;
  dottedBase: number;
  dottedRatio: number;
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
  // 页眉页脚字体
  headerFont: string;
  footerFont: string;
  headerFontSize: number;
  footerFontSize: number;
  applyHeaderStyle: boolean;
  /** -1 表示「跟随主题分割线」，0 表示「跟随正文颜色」。 */
  tipDividerColor: number;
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
  /** 0 表示「跟随正文颜色」，展示时回退到 `textColorDay` / `textColorNight`。 */
  tipHeaderColor: number;
  tipHeaderColorNight: number;
  tipFooterColor: number;
  tipFooterColorNight: number;
  textFullJustify: boolean;
  textBottomJustify: boolean;
  configNames: string[];
}

export function readSheetConfigUiStateDefault(): ReadSheetConfigUiState {
  return {
    textSize: 20,
    letterSpacing: 0,
    lineSpacing: 0,
    paragraphSpacing: 0,
    paragraphIndentCount: 2,
    textItalic: false,
    textBold: 0,
    chineseConverterType: 0,
    textColor: 0,
    textAccentColor: 0,
    titleMode: 0,
    titleBold: 0,
    titleSegType: 0,
    titleSegDistance: 0,
    titleSegFlag: '',
    titleSegScaling: 1,
    titleLineSpacingExtra: 0,
    titleLineSpacingSub: 0,
    titleSize: 0,
    titleSizeRelative: true,
    titleTopSpacing: 0,
    titleBottomSpacing: 0,
    titleColor: 0,
    titleColorNight: 0,
    textColorDay: 0,
    textColorNight: 0,
    textShadow: false,
    textShadowColor: 0,
    shadowRadius: 0,
    shadowDx: 0,
    shadowDy: 0,
    underline: false,
    dottedLine: false,
    underlineExtend: false,
    underlineColor: 0,
    underlineHeight: 0,
    underlinePadding: 0,
    dottedBase: 0,
    dottedRatio: 0,
    paddingTop: 0,
    paddingBottom: 0,
    paddingLeft: 0,
    paddingRight: 0,
    headerPaddingTop: 0,
    headerPaddingBottom: 0,
    headerPaddingLeft: 0,
    headerPaddingRight: 0,
    footerPaddingTop: 0,
    footerPaddingBottom: 0,
    footerPaddingLeft: 0,
    footerPaddingRight: 0,
    headerFont: '',
    footerFont: '',
    headerFontSize: 12,
    footerFontSize: 12,
    applyHeaderStyle: true,
    tipDividerColor: 0,
    headerMode: 0,
    footerMode: 0,
    showHeaderLine: false,
    showFooterLine: false,
    tipHeaderLeft: 0,
    tipHeaderMiddle: 0,
    tipHeaderRight: 0,
    tipFooterLeft: 0,
    tipFooterMiddle: 0,
    tipFooterRight: 0,
    customTipHeaderLeft: '',
    customTipHeaderMiddle: '',
    customTipHeaderRight: '',
    customTipFooterLeft: '',
    customTipFooterMiddle: '',
    customTipFooterRight: '',
    tipHeaderColor: 0,
    tipHeaderColorNight: 0,
    tipFooterColor: 0,
    tipFooterColorNight: 0,
    textFullJustify: true,
    textBottomJustify: true,
    configNames: []
  };
}

// ---------------------------------------------------------------------------
// 书签/笔记跳转的待确认目标
// ---------------------------------------------------------------------------

/** 上游 `PendingBookmarkTarget`：跳转前校验未通过时弹「仍跳转」确认框。 */
export interface PendingBookmarkTarget {
  chapterIndex: number;
  chapterPos: number;
  verdict: BookmarkTargetVerdict;
}

// ---------------------------------------------------------------------------
// 底栏进度条 / 阅读锚点胶囊的定位数据（独立成流，不并入 ReadBookUiState）
// ---------------------------------------------------------------------------

/** 上游 `ReadSeekUiState`。翻页、拖动、200ms 节流的 upSeekBar 都刷新它。 */
export interface ReadSeekUiState {
  seekProgress: number;
  seekMax: number;
  readingAnchorAvailable: boolean;
}

export function readSeekUiStateDefault(): ReadSeekUiState {
  return { seekProgress: 0, seekMax: 0, readingAnchorAvailable: false };
}

// ---------------------------------------------------------------------------
// 菜单配置
// ---------------------------------------------------------------------------

/** 上游 `ReadBookButtonConfigItem`。 */
export interface ReadBookButtonConfigItem {
  id: string;
  enabled: boolean;
}

/** 上游 `ReadMenuConfig` 48 字段，默认值逐字照抄。 */
export interface ReadMenuConfig {
  titleBarIconPosition: number;
  showTitleBarIcons: boolean;
  readMenuFloatingBottomBar: boolean;
  readMenuBottomCornerRadius: number;
  readMenuIconItemsPerRow: number;
  readMenuIconRowCount: number;
  readMenuBorderWidth: number;
  readMenuBorderColor: number;
  readMenuBorderColorNight: number;
  readMenuTextColor: number;
  readMenuTextColorNight: number;
  readMenuBlurAlpha: number;
  readMenuBlurColor: number;
  readMenuBlurColorNight: number;
  readMenuPaletteStyle: string;
  readMenuBlurRadius: number;
  readMenuLensRadius: number;
  readMenuTopBarBlurMode: number;
  readMenuBottomBarBlurMode: number;
  readMenuTopBarLiquidGlassButtons: boolean;
  readMenuTopBarMergeButtons: boolean;
  readMenuTopBarTitleCapsule: boolean;
  readMenuBottomBarLiquidGlassButtons: boolean;
  readMenuFloatingIconLiquidGlass: boolean;
  readMenuTopBarBlurStyle: number;
  readMenuBottomBarBlurStyle: number;
  readMenuIconStyle: number;
  titleBarIconStyle: number;
  readMenuIconShowText: boolean;
  readSliderMode: string;
  titleBarCustomIcons: Map<string, string>;
  readMenuCustomIcons: Map<string, string>;
  titleBarButtons: ReadBookButtonConfigItem[];
  bottomBarButtons: ReadBookButtonConfigItem[];
  /** 顶栏按钮配置。可选 id 见 `READ_BOOK_TOP_BAR_ACTION_IDS`，与 `titleBarButtons` 分开存。 */
  titleBarActions: ReadBookButtonConfigItem[];
  moreActionItems: ReadBookButtonConfigItem[];
  showBrightnessView: string;
  brightnessVwPos: string;
  readBrightness: number;
  brightnessAuto: boolean;
  showMenuIcon: boolean;
  titleBarCompact: boolean;
}

export function readMenuConfigDefault(): ReadMenuConfig {
  return {
    titleBarIconPosition: 3,
    showTitleBarIcons: false,
    readMenuFloatingBottomBar: true,
    readMenuBottomCornerRadius: 32,
    readMenuIconItemsPerRow: 5,
    readMenuIconRowCount: 1,
    readMenuBorderWidth: 1,
    readMenuBorderColor: 0,
    readMenuBorderColorNight: 0,
    readMenuTextColor: 0,
    readMenuTextColorNight: 0,
    readMenuBlurAlpha: 85,
    readMenuBlurColor: 0,
    readMenuBlurColorNight: 0,
    readMenuPaletteStyle: '',
    readMenuBlurRadius: 24,
    readMenuLensRadius: 24,
    readMenuTopBarBlurMode: READ_MENU_BLUR_MODE_NONE,
    readMenuBottomBarBlurMode: READ_MENU_BLUR_MODE_NONE,
    readMenuTopBarLiquidGlassButtons: false,
    readMenuTopBarMergeButtons: false,
    readMenuTopBarTitleCapsule: false,
    readMenuBottomBarLiquidGlassButtons: false,
    readMenuFloatingIconLiquidGlass: false,
    readMenuTopBarBlurStyle: READ_MENU_BLUR_STYLE_SOLID,
    readMenuBottomBarBlurStyle: READ_MENU_BLUR_STYLE_SOLID,
    readMenuIconStyle: 1,
    titleBarIconStyle: 1,
    readMenuIconShowText: false,
    readSliderMode: '0',
    titleBarCustomIcons: new Map<string, string>(),
    readMenuCustomIcons: new Map<string, string>(),
    titleBarButtons: [],
    bottomBarButtons: [],
    titleBarActions: [],
    moreActionItems: [],
    showBrightnessView: '0',
    brightnessVwPos: '1',
    readBrightness: 100,
    brightnessAuto: true,
    showMenuIcon: false,
    titleBarCompact: false
  };
}

/** 上游 `ReadBookButtonIds`：顶栏、浮动图标、底栏共用的通用按钮池（22 项，顺序照抄）。 */
export const READ_BOOK_BUTTON_IDS: string[] = [
  'ai_chat',
  'ai_summary',
  'ai_rewrite',
  'more_actions',
  'search',
  'auto_page',
  'catalog',
  'read_aloud',
  'eye_protection',
  'setting',
  'addBookmark',
  'theme',
  'prev_chapter',
  'next_chapter',
  'replace',
  'replace_badge',
  'translate',
  'refresh_current',
  'multi_role_read',
  'multi_role_cast',
  'cast_table',
  'ai_cast'
];

/** 上游 `MoreActionIds`：更多操作菜单的按钮池（28 项，顺序照抄）。 */
export const MORE_ACTION_IDS: string[] = [
  'source_custom_button',
  'source_login',
  'source_pay',
  'edit_source',
  'disable_source',
  'change_source',
  'refresh',
  'download',
  'audio_download',
  'ai_chat',
  'edit_content',
  'add_bookmark',
  'text_processing',
  'reverse_content',
  're_segment',
  'del_ruby',
  'del_h',
  'toc_rule',
  'charset',
  'image_style',
  'page_anim',
  'simulated_reading',
  'get_progress',
  'cover_progress',
  'highlight_rule',
  'read_style',
  'bottom_button_config',
  'log'
];

/** 上游 `ReadBookTopBarActionIds`（顶栏按钮配置的可选 id 池）。 */
export const READ_BOOK_TOP_BAR_ACTION_IDS: string[] = [
  'ai_chat',
  'ai_summary',
  'ai_rewrite',
  'more_actions',
  'search',
  'auto_page',
  'catalog',
  'read_aloud',
  'eye_protection',
  'setting',
  'addBookmark',
  'theme',
  'prev_chapter',
  'next_chapter',
  'replace',
  'replace_badge',
  'translate',
  'refresh_current',
  'multi_role_read',
  'multi_role_cast',
  'cast_table',
  'ai_cast'
];

// ---------------------------------------------------------------------------
// 初始化请求
// ---------------------------------------------------------------------------

/** 上游 `ReadBookInitRequest`。 */
export interface ReadBookInitRequest {
  /** 空串表示不指定（上游 `null`）。 */
  bookUrl: string;
  inBookshelf: boolean;
  chapterChanged: boolean;
  chapterIndex: number;
  chapterPos: number;
}

export function readBookInitRequestDefault(): ReadBookInitRequest {
  return { bookUrl: '', inBookshelf: true, chapterChanged: false, chapterIndex: -1, chapterPos: -1 };
}

// ---------------------------------------------------------------------------
// 朗读设置里可跳转的整屏子页
// ---------------------------------------------------------------------------

/** 上游 `ReadAloudSubPage`。序号与枚举声明顺序一致。 */
export enum ReadAloudSubPage {
  /** 角色声音池。 */
  VoicePool = 0,
  /** 背景音乐池。 */
  BgmPool = 1,
  /** 朗读胶囊外观。 */
  CapsuleStyle = 2
}

// ---------------------------------------------------------------------------
// 阅读界面主状态
// ---------------------------------------------------------------------------

/** 上游 `ReadBookUiState` 86 字段，默认值逐字照抄。 */
export interface ReadBookUiState {
  book: Book | undefined;
  inBookshelf: boolean;
  bookSource: BookSource | undefined;
  bookName: string;
  chapterName: string;
  chapterUrl: string;
  chapterSize: number;
  /**
   * 当前章是否可走书源付费：书源配了 payAction 且本章是 VIP 未购买章。
   * 顶栏胶囊、顶栏「章名 + 书源」行、书籍抽屉三处共用这一个判定。
   */
  chapterPayable: boolean;
  durChapterIndex: number;
  durChapterPos: number;
  isLocalBook: boolean;
  /** 空串表示没有消息（上游 `null`）。 */
  msg: string;
  isInitFinish: boolean;
  activeReminder: ReminderUiState | undefined;
  // 搜索
  searchMenuVisible: boolean;
  isShowingSearchResult: boolean;
  searchContentQuery: string;
  searchResultList: ReadSearchResultUi[];
  searchResultIndex: number;
  // 朗读 / 自动翻页
  isReadAloudRunning: boolean;
  isReadAloudPaused: boolean;
  /** 朗读位置是否跟随当前显示页；手动翻页/跳章后为 false（显示「回到朗读位置」悬浮条）。 */
  readAloudFollow: boolean;
  /** 朗读位置脱离当前页时的悬浮提示开关；关闭时手动翻页朗读跟随新页面。 */
  readAloudDetachReminderEnabled: boolean;
  readAloudEngineName: string;
  readAloudCharacterName: string;
  readAloudRoleType: SpeechRoleType;
  readAloudChapterPosition: number;
  readAloudChapterLength: number;
  isAutoPage: boolean;
  // 替换规则
  replaceRuleEnabled: boolean;
  effectiveReplaceCount: number;
  effectiveContentProcessCount: number;
  effectiveReplaceRules: ReplaceRule[];
  allReplaceRules: ReplaceRuleItemUi[];
  chineseConverterActive: boolean;
  // 翻译
  translationMode: boolean;
  translationStatus: TranslationChapterStatus;
  menuState: ReadBookMenuState;
  /** 有序浮层栈；打开子层保留父层。 */
  sheetStack: ReadBookSheet[];
  /** 保存后等待「换源」浮层重跑搜索的书源地址；空串表示没有。 */
  pendingEditedSource: string;
  /** 主题列表长按进「背景文字配置」时暂时收起菜单面板，浮层全关后凭此恢复。 */
  menuHiddenBySheet: boolean;
  activeDialog: ReadBookDialog | undefined;
  /** 书签/笔记跳转前校验不通过时的待确认目标（弹确认框）。 */
  pendingBookmarkTarget: PendingBookmarkTarget | undefined;
  // 菜单状态（溢出菜单用）
  isLocalTxt: boolean;
  isEpub: boolean;
  useReplaceRule: boolean;
  reSegment: boolean;
  delRubyTag: boolean;
  delHTag: boolean;
  sameTitleRemoved: boolean;
  isReadingProgressSyncConfigured: boolean;
  // 预下载 / 预合成 / 音频缓存
  preDownloadNum: number;
  preSynthesisConcurrency: number;
  audioCacheCleanTime: number;
  // 朗读设置
  readAloudIgnoreAudioFocus: boolean;
  readAloudPauseOnPhoneCall: boolean;
  readAloudWakeLock: boolean;
  readAloudKeepOnExit: boolean;
  showReadAloudCapsule: boolean;
  capsuleAutoCollapse: boolean;
  readAloudCapsuleOffsetX: number;
  readAloudCapsuleOffsetY: number;
  readAloudMediaButtonPerNext: boolean;
  readAloudByPage: boolean;
  /** 内容划分方式（`ReadAloudContentSplitMode` 的 storageValue）。 */
  readAloudContentSplitMode: string;
  /** 「按符号」划分方式选中的标点，空集合表示使用默认句末标点。 */
  readAloudContentSplitSymbols: Set<string>;
  readAloudSystemMediaCompat: boolean;
  readAloudAndroidMediaControl: boolean;
  readAloudStreamAudio: boolean;
  readAloudTtsFollowSys: boolean;
  readAloudTtsSpeechRate: number;
  readAloudTtsTimer: number;
  /** 分钟定时到点后读完本章再停；只对分钟模式有意义。 */
  readAloudFinishCurrentChapterAfterTimer: boolean;
  /** 定时模式：分钟 / 章节（`ReadAloudTimerMode` 的 storageValue）。 */
  readAloudTimerMode: string;
  /** 章节定时剩余章数；0 表示未开启。 */
  readAloudTimerChapters: number;
  speechAnalysisMode: string;
  speechAnalysisReasoningLevel: string;
  useMultiSpeaker: boolean;
  /** 多角色分配开关（胶囊渲染 + 点击分配），与多角色朗读独立。 */
  multiRoleCast: boolean;
  /** 背景音乐分配开关（正文段首配乐胶囊 + 朗读时的独立配乐轨）。 */
  bgmAssign: boolean;
  /** 背景音乐总音量（0–1），与曲目自身音量、段内音量相乘。 */
  bgmVolume: number;
  defaultReadAloudInterface: string;
  readAloudParagraphInterval: number;
  /** 朗读设置卡片当前停在哪个 tab（0 常规 / 1 引擎与音色 / 2 角色与配乐）。 */
  readAloudConfigTab: number;
  // 样式配置
  styleConfig: ReadBookStyleConfig;
  sheetConfig: ReadSheetConfigUiState;
  // 菜单配置（来自 ReadBookConfig 仓储）
  menuConfig: ReadMenuConfig;
  // 护眼模式（来源 ThemeSettings，与外观设置共用同一份值）
  eyeProtection: EyeProtectionUiState;
}

export function emptyReadBookUiState(): ReadBookUiState {
  return {
    book: undefined,
    inBookshelf: true,
    bookSource: undefined,
    bookName: '',
    chapterName: '',
    chapterUrl: '',
    chapterSize: 0,
    chapterPayable: false,
    durChapterIndex: 0,
    durChapterPos: 0,
    isLocalBook: true,
    msg: '',
    isInitFinish: false,
    activeReminder: undefined,
    searchMenuVisible: false,
    isShowingSearchResult: false,
    searchContentQuery: '',
    searchResultList: [],
    searchResultIndex: 0,
    isReadAloudRunning: false,
    isReadAloudPaused: false,
    readAloudFollow: true,
    readAloudDetachReminderEnabled: false,
    readAloudEngineName: '',
    readAloudCharacterName: '',
    readAloudRoleType: SPEECH_ROLE_NARRATOR,
    readAloudChapterPosition: 0,
    readAloudChapterLength: 0,
    isAutoPage: false,
    replaceRuleEnabled: false,
    effectiveReplaceCount: 0,
    effectiveContentProcessCount: 0,
    effectiveReplaceRules: [],
    allReplaceRules: [],
    chineseConverterActive: false,
    translationMode: false,
    translationStatus: TranslationChapterStatus.Idle,
    menuState: readBookMenuStateDefault(),
    sheetStack: [],
    pendingEditedSource: '',
    menuHiddenBySheet: false,
    activeDialog: undefined,
    pendingBookmarkTarget: undefined,
    isLocalTxt: false,
    isEpub: false,
    useReplaceRule: false,
    reSegment: false,
    delRubyTag: false,
    delHTag: false,
    sameTitleRemoved: false,
    isReadingProgressSyncConfigured: false,
    preDownloadNum: 10,
    preSynthesisConcurrency: 3,
    audioCacheCleanTime: 10,
    readAloudIgnoreAudioFocus: false,
    readAloudPauseOnPhoneCall: false,
    readAloudWakeLock: false,
    readAloudKeepOnExit: false,
    showReadAloudCapsule: true,
    capsuleAutoCollapse: true,
    readAloudCapsuleOffsetX: 0,
    readAloudCapsuleOffsetY: 0,
    readAloudMediaButtonPerNext: false,
    readAloudByPage: false,
    readAloudContentSplitMode: ReadAloudContentSplitMode.Default,
    readAloudContentSplitSymbols: new Set<string>(),
    readAloudSystemMediaCompat: true,
    readAloudAndroidMediaControl: false,
    readAloudStreamAudio: false,
    readAloudTtsFollowSys: false,
    readAloudTtsSpeechRate: 10,
    readAloudTtsTimer: 0,
    readAloudFinishCurrentChapterAfterTimer: false,
    readAloudTimerMode: ReadAloudTimerMode.Minute,
    readAloudTimerChapters: 0,
    speechAnalysisMode: 'rule',
    speechAnalysisReasoningLevel: AI_REASONING_LEVEL_OFF_STORAGE,
    useMultiSpeaker: true,
    multiRoleCast: false,
    bgmAssign: false,
    bgmVolume: 1,
    defaultReadAloudInterface: DEFAULT_READ_ALOUD_INTERFACE_CLASSIC,
    readAloudParagraphInterval: 0,
    readAloudConfigTab: 0,
    styleConfig: readBookStyleConfigDefault(),
    sheetConfig: readSheetConfigUiStateDefault(),
    menuConfig: readMenuConfigDefault(),
    eyeProtection: eyeProtectionUiStateDefault()
  };
}

/** 上游 `ReadBookUiState.activeSheet`：栈顶。 */
export function readBookActiveSheet(state: ReadBookUiState): ReadBookSheet | undefined {
  if (state.sheetStack.length === 0) {
    return undefined;
  }
  return state.sheetStack[state.sheetStack.length - 1];
}

/** 上游 `ReadBookUiState.menuVisible`。 */
export function readBookMenuVisible(state: ReadBookUiState): boolean {
  return state.menuState.visible;
}

/** 上游 `ReadBookUiState.isReadAloudConfigOpen`：栈里是否有朗读设置卡片。 */
export function readBookIsReadAloudConfigOpen(state: ReadBookUiState): boolean {
  for (let index = 0; index < state.sheetStack.length; index++) {
    const sheet = state.sheetStack[index];
    if (sheet !== undefined && sheet.kind === 'ReadAloudConfig') {
      return true;
    }
  }
  return false;
}

// ---------------------------------------------------------------------------
// 浮层（Sheet）
// ---------------------------------------------------------------------------

/** 上游 `ReadBookSheet` 45 个分支的 kind。 */
export type ReadBookSheetKind =
  | 'MoreActions'
  | 'BookNavigation'
  | 'PageAnim'
  | 'Download'
  | 'AudioDownload'
  | 'Charset'
  | 'SimulatedReading'
  | 'ToolButtonConfig'
  | 'EyeProtection'
  | 'FloatingBarIconConfig'
  | 'TitleBarActionConfig'
  | 'EffectiveReplaces'
  | 'ContentProcesses'
  | 'TextProcessing'
  | 'ContentEdit'
  | 'ChapterSummary'
  | 'AiTextClean'
  | 'AiTextRewrite'
  | 'AiRewritePresetConfig'
  | 'AppLog'
  | 'ChangeChapterSource'
  | 'ChangeBookSource'
  | 'ShadowSet'
  | 'AiCastDialog'
  | 'RoleCast'
  | 'BgmScene'
  | 'BgmSceneTable'
  | 'UnderlineConfig'
  | 'FontSelect'
  | 'TitleFontSelect'
  | 'HighlightRuleConfig'
  | 'Marking'
  | 'MoreConfig'
  | 'TextSelectMenuConfig'
  | 'BgTextConfig'
  | 'ReadAloudConfig'
  | 'PreDownloadConfig'
  | 'PreSynthesisConcurrencyConfig'
  | 'AudioCacheCleanConfig'
  | 'ParagraphIntervalConfig'
  | 'ClickActionConfig'
  | 'PageKeyConfig'
  | 'InfoConfig'
  | 'Dict'
  | 'Bookmark'
  | 'Photo';

/** 上游 `ReadBookSheet`。载荷只保留各分支真正用到的槽位。 */
export interface ReadBookSheet {
  kind: ReadBookSheetKind;
  /** `BookNavigation.initialTab`（`ReaderBookSheetTab` 序号）。 */
  numberValue: number;
  /** `ChangeChapterSource.chapterIndex` / `RoleCast.ordinal` / `BgmScene.paragraphIndex`。 */
  secondNumber: number;
  /** `ChangeChapterSource.chapterTitle` / `Dict.word` / `Photo.src`。 */
  textValue: string;
  /** `Photo.sourceOrigin`。 */
  secondText: string;
  /** `AiCastDialog.sceneOnly`。 */
  boolValue: boolean;
  /** `Bookmark.bookmark`。 */
  bookmark: Bookmark | undefined;
  /** `Bookmark.editPos`。 */
  thirdNumber: number;
}

function readBookSheetBase(kind: ReadBookSheetKind): ReadBookSheet {
  return {
    kind: kind,
    numberValue: 0,
    secondNumber: 0,
    textValue: '',
    secondText: '',
    boolValue: false,
    bookmark: undefined,
    thirdNumber: -1
  };
}

/** 无载荷浮层（`data object`）的通用工厂。 */
export function readBookSheetSimple(kind: ReadBookSheetKind): ReadBookSheet {
  return readBookSheetBase(kind);
}

/** 上游 `ReadBookSheet.BookNavigation(initialTab)`。 */
export function readBookSheetBookNavigation(initialTab: ReaderBookSheetTab): ReadBookSheet {
  const sheet = readBookSheetBase('BookNavigation');
  sheet.numberValue = initialTab;
  return sheet;
}

/** 上游 `ReadBookSheet.ChangeChapterSource(chapterIndex, chapterTitle)`。 */
export function readBookSheetChangeChapterSource(chapterIndex: number, chapterTitle: string): ReadBookSheet {
  const sheet = readBookSheetBase('ChangeChapterSource');
  sheet.secondNumber = chapterIndex;
  sheet.textValue = chapterTitle;
  return sheet;
}

/** 上游 `ReadBookSheet.AiCastDialog(sceneOnly = false)`。 */
export function readBookSheetAiCastDialog(sceneOnly: boolean): ReadBookSheet {
  const sheet = readBookSheetBase('AiCastDialog');
  sheet.boolValue = sceneOnly;
  return sheet;
}

/** 上游 `ReadBookSheet.RoleCast(ordinal)`。 */
export function readBookSheetRoleCast(ordinal: number): ReadBookSheet {
  const sheet = readBookSheetBase('RoleCast');
  sheet.secondNumber = ordinal;
  return sheet;
}

/** 上游 `ReadBookSheet.BgmScene(paragraphIndex)`。 */
export function readBookSheetBgmScene(paragraphIndex: number): ReadBookSheet {
  const sheet = readBookSheetBase('BgmScene');
  sheet.secondNumber = paragraphIndex;
  return sheet;
}

/** 上游 `ReadBookSheet.Dict(word)`。 */
export function readBookSheetDict(word: string): ReadBookSheet {
  const sheet = readBookSheetBase('Dict');
  sheet.textValue = word;
  return sheet;
}

/** 上游 `ReadBookSheet.Bookmark(bookmark, editPos = -1)`。 */
export function readBookSheetBookmark(bookmark: Bookmark, editPos: number): ReadBookSheet {
  const sheet = readBookSheetBase('Bookmark');
  sheet.bookmark = bookmark;
  sheet.thirdNumber = editPos;
  return sheet;
}

/** 上游 `ReadBookSheet.Photo(src, sourceOrigin?)`。 */
export function readBookSheetPhoto(src: string, sourceOrigin: string): ReadBookSheet {
  const sheet = readBookSheetBase('Photo');
  sheet.textValue = src;
  sheet.secondText = sourceOrigin;
  return sheet;
}

// ---------------------------------------------------------------------------
// 对话框（Dialog）
// ---------------------------------------------------------------------------

/** 上游 `ReadBookDialog` 七个分支的 kind。 */
export type ReadBookDialogKind =
  | 'ReadRecordAliasConflict'
  | 'ConfirmRestoreProgress'
  | 'SureSyncProgress'
  | 'RestoreLastBookProgress'
  | 'ConfirmSkipToChapter'
  | 'ConfirmChapterPay'
  | 'ConfirmAddToBookshelf';

/** 上游 `ReadBookDialog`。 */
export interface ReadBookDialog {
  kind: ReadBookDialogKind;
  /** `ReadRecordAliasConflict.bookName` / `ConfirmChapterPay.chapterTitle` / `ConfirmAddToBookshelf.bookName`。 */
  textValue: string;
  /** `ReadRecordAliasConflict.author`。 */
  secondText: string;
  /** `ReadRecordAliasConflict.readTime`。 */
  numberValue: number;
  /** `ConfirmRestoreProgress.progress` / `SureSyncProgress.progress`。 */
  progress: BookProgress | undefined;
}

function readBookDialogBase(kind: ReadBookDialogKind): ReadBookDialog {
  return { kind: kind, textValue: '', secondText: '', numberValue: 0, progress: undefined };
}

/** 无载荷对话框（`data object`）的通用工厂。 */
export function readBookDialogSimple(kind: ReadBookDialogKind): ReadBookDialog {
  return readBookDialogBase(kind);
}

/** 上游 `ReadBookDialog.ReadRecordAliasConflict(bookName, author, readTime)`。 */
export function readBookDialogReadRecordAliasConflict(
  bookName: string,
  author: string,
  readTime: number
): ReadBookDialog {
  const dialog = readBookDialogBase('ReadRecordAliasConflict');
  dialog.textValue = bookName;
  dialog.secondText = author;
  dialog.numberValue = readTime;
  return dialog;
}

/** 上游 `ReadBookDialog.ConfirmRestoreProgress(progress)`。 */
export function readBookDialogConfirmRestoreProgress(progress: BookProgress): ReadBookDialog {
  const dialog = readBookDialogBase('ConfirmRestoreProgress');
  dialog.progress = progress;
  return dialog;
}

/** 上游 `ReadBookDialog.SureSyncProgress(progress)`。 */
export function readBookDialogSureSyncProgress(progress: BookProgress): ReadBookDialog {
  const dialog = readBookDialogBase('SureSyncProgress');
  dialog.progress = progress;
  return dialog;
}

/** 上游 `ReadBookDialog.ConfirmChapterPay(chapterTitle)`。 */
export function readBookDialogConfirmChapterPay(chapterTitle: string): ReadBookDialog {
  const dialog = readBookDialogBase('ConfirmChapterPay');
  dialog.textValue = chapterTitle;
  return dialog;
}

/** 上游 `ReadBookDialog.ConfirmAddToBookshelf(bookName)`。 */
export function readBookDialogConfirmAddToBookshelf(bookName: string): ReadBookDialog {
  const dialog = readBookDialogBase('ConfirmAddToBookshelf');
  dialog.textValue = bookName;
  return dialog;
}

// ---------------------------------------------------------------------------
// Intent
// ---------------------------------------------------------------------------

/** 上游 `ReadBookIntent` 全部分支的 kind（约 250 个，顺序与上游声明顺序一致）。 */
export type ReadBookIntentKind =
  // 初始化
  | 'InitData'
  | 'InitReadBookConfig'
  | 'CheckSwitchDayNight'
  | 'DismissReminder'
  // 导航
  | 'NextPage'
  | 'PrevPage'
  | 'NextChapter'
  | 'PrevChapter'
  | 'OpenChapter'
  | 'SkipToPage'
  // 菜单
  | 'ToggleMenu'
  | 'ShowMenu'
  | 'HideMenu'
  | 'OpenReadMenuRoute'
  | 'SwitchReadMenuRoute'
  | 'ReadMenuBack'
  // 搜索
  | 'OpenSearch'
  | 'ExitSearch'
  | 'ShowSearchMenu'
  | 'HideSearchMenu'
  | 'SetSearchResults'
  | 'SetSearchResultIndex'
  | 'SetShowingSearchResult'
  | 'NavigateSearchResultByOffset'
  | 'NavigateToSearchResult'
  | 'RestoreLastBookProgress'
  | 'KeepCurrentBookProgress'
  // 朗读 / 自动翻页
  | 'ToggleReadAloud'
  | 'ToggleAutoPage'
  | 'StopAutoPage'
  // 内容操作
  | 'RefreshCurrentChapter'
  | 'RefreshAllChapters'
  | 'RefreshContentAfter'
  | 'ChangeReplaceRule'
  | 'SetReplaceRuleEnabled'
  | 'MoveReplaceRule'
  | 'ToggleTranslation'
  | 'OpenAiChat'
  | 'OpenChapterSummary'
  | 'OpenAiCurrentChapterRewrite'
  | 'RetryChapterSummary'
  | 'SetChapterSummaryReasoningLevel'
  | 'LoadContentProcesses'
  | 'ToggleContentProcess'
  | 'RequestDeleteContentProcess'
  | 'ConfirmDeleteContentProcess'
  | 'DismissDeleteContentProcess'
  // 换源
  | 'ChangeSourceBook'
  | 'ChangeSource'
  | 'AddSourceAsNewBook'
  // 外部页面返回
  | 'OpenChapterResult'
  | 'SourceEditResult'
  | 'SourceEditHandled'
  | 'ReplaceRuleResult'
  | 'BookInfoResult'
  | 'FontFolderSelected'
  // 进度同步
  | 'SureNewProgress'
  | 'SureSyncProgress'
  // 书签
  | 'AddBookmark'
  | 'ToggleBookmark'
  | 'SaveBookmark'
  | 'DeleteBookmark'
  // 选区
  | 'CancelSelect'
  // 系统 UI
  | 'UpSystemUiVisibility'
  | 'UpContent'
  // 亮度
  | 'SetBrightness'
  | 'ToggleBrightnessAuto'
  // 进度条跳转
  | 'SeekToChapter'
  // 浮层 / 对话框
  | 'ShowSheet'
  | 'DismissSheet'
  | 'DismissSheetIfTop'
  | 'SetActiveSheet'
  | 'ShowDialog'
  | 'ResolveReadRecordAlias'
  | 'ClearReadRecordAliasDecisions'
  | 'DismissDialog'
  // 书源动作
  | 'ShowLogin'
  | 'PayAction'
  | 'ConfirmPayAction'
  | 'DisableSource'
  | 'OpenSourceEdit'
  | 'OpenSourceEditByUrl'
  | 'OpenBookInfo'
  | 'OpenBookInfoDirect'
  | 'OpenChapterList'
  | 'OpenChapterUrl'
  | 'SourceCustomButton'
  | 'ToggleReadUrlInBrowser'
  // 正文编辑
  | 'OpenContentEdit'
  | 'LoadContentEdit'
  | 'SaveContentEdit'
  | 'ResetContentEdit'
  | 'SetContentEditText'
  | 'SetContentEditTitle'
  | 'SetContentEditBodyOnly'
  | 'SetContentEditSaveToSource'
  // 工具
  | 'RefreshImage'
  | 'SaveImage'
  | 'ReverseContent'
  | 'ReverseRemoveSameTitle'
  | 'RetranslateCurrentChapter'
  // 菜单动作（原 Activity 里的）
  | 'MenuUpdateToc'
  | 'MenuCoverProgress'
  | 'MenuSameTitleRemoved'
  | 'MenuImageStyle'
  | 'MenuGetProgress'
  | 'MenuChangeSource'
  | 'MenuBookChangeSource'
  | 'MenuChapterChangeSource'
  | 'MenuSettingReplace'
  | 'MenuTocRegex'
  | 'TocRegexResult'
  | 'MenuRefreshDur'
  | 'MenuRefreshAfter'
  | 'MenuRefreshAll'
  | 'MenuEnableReplace'
  | 'MenuReSegment'
  | 'MenuDelRubyTag'
  | 'MenuDelHTag'
  | 'MenuReverseContent'
  // 翻页动画配置
  | 'ShowPageAnimConfig'
  // 替换编辑器
  | 'OpenReplaceEditor'
  | 'ReplaceRuleChanged'
  | 'DisableEffectiveReplace'
  | 'DisableChineseConverter'
  | 'DisableReSegment'
  // 字体目录选择
  | 'OpenFontFolderPicker'
  // 阅读样式 SAF 动作
  | 'OpenReadStyleImagePicker'
  | 'OpenReadStyleImagePickerForMode'
  | 'OpenReadStyleImport'
  | 'OpenReadStyleImportAsNew'
  | 'OpenReadStyleExport'
  | 'ReadStyleImageSelected'
  | 'ReadStyleImageSelectedForMode'
  | 'BookmarkBadgeImageSelected'
  | 'ClearBookmarkBadgeImage'
  | 'ReadStyleConfigImportSelected'
  | 'ReadStyleConfigImportAsNewSelected'
  | 'ReadStyleConfigExportSelected'
  | 'ReadStyleConfigsExportSelected'
  | 'ExportReadStyleConfigs'
  | 'ShareReadStyleConfigs'
  | 'SaveReadStyleConfig'
  | 'AddReadStyleConfig'
  | 'SetThemeGridColumns'
  | 'DeleteCurrentReadStyleConfig'
  | 'MoveReadStyleConfig'
  | 'DeleteReadStyleConfigs'
  | 'MoveReadStylesToEdge'
  | 'ApplyPresetTheme'
  // 书架
  | 'RemoveFromBookshelf'
  // 配置变更（统一入口）
  | 'UpdateConfig'
  // 高亮规则
  | 'AddHighlightRule'
  | 'EditHighlightRule'
  | 'ToggleHighlightRule'
  | 'SaveHighlightRule'
  | 'DismissHighlightRuleEdit'
  | 'RequestDeleteHighlightRule'
  | 'ConfirmDeleteHighlightRule'
  | 'DismissDeleteHighlightRule'
  | 'MoveHighlightRule'
  | 'SaveHighlightRuleOrder'
  | 'ImportHighlightRuleSource'
  | 'OpenHighlightRuleImportPicker'
  | 'HighlightRuleImportFileSelected'
  | 'CancelHighlightRuleImport'
  | 'ToggleHighlightRuleImportSelection'
  | 'ToggleHighlightRuleImportAll'
  | 'UpdateHighlightRuleImportItem'
  | 'SaveImportedHighlightRules'
  | 'ShowHighlightRulePresets'
  | 'ExportHighlightRules'
  | 'ExportHighlightRulesAsUrl'
  | 'ExportHighlightRulesToFile'
  // 图标选择
  | 'SaveMenuCustomIcon'
  | 'SaveTitleBarCustomIcon'
  | 'OpenMenuCustomIconPicker'
  | 'OpenTitleBarCustomIconPicker'
  | 'SaveMenuButtonConfig'
  | 'SaveTitleBarButtonConfig'
  | 'SaveTitleBarActionConfig'
  | 'SaveMoreActionsConfig'
  // 背景文字配置
  | 'OpenBgTextConfig'
  // 日夜 / 护眼
  | 'ToggleDayNight'
  | 'ToggleEyeProtection'
  | 'EyeProtectionEnabledChanged'
  | 'EyeProtectionIntensityChanged'
  | 'EyeProtectionAutoNightChanged'
  | 'EyeProtectionScheduleChanged'
  | 'EyeProtectionStartTimeChanged'
  | 'EyeProtectionEndTimeChanged'
  // 正文选区菜单
  | 'TextActionAloud'
  | 'TextActionBookmark'
  | 'OpenMarking'
  | 'OpenQuickMarking'
  | 'OpenQuickMarkingEdit'
  | 'ApplyQuickMarking'
  | 'DismissQuickMarking'
  | 'EditMarking'
  | 'DismissMarking'
  | 'SaveMarking'
  | 'DeleteMarking'
  | 'NavigateToBookmark'
  | 'NavigateToMarking'
  | 'ConfirmBookmarkTargetJump'
  | 'CancelBookmarkTargetJump'
  | 'TextActionReplace'
  | 'TextActionSearchContent'
  | 'TextActionDict'
  | 'OpenAiTextClean'
  | 'RetryAiTextClean'
  | 'SetAiTextCleanReasoningLevel'
  | 'ConfirmAiTextClean'
  | 'OpenAiTextRewrite'
  | 'SelectAiRewritePreset'
  | 'SetAiRewriteTemporaryInstruction'
  | 'SelectAiRewriteHistory'
  | 'GenerateAiTextRewrite'
  | 'RetryAiTextRewrite'
  | 'SetAiTextRewriteReasoningLevel'
  | 'ConfirmAiTextRewrite'
  | 'OpenAiRewritePresetConfig'
  | 'CloseAiRewritePresetConfig'
  | 'AddAiRewritePreset'
  | 'EditAiRewritePreset'
  | 'SetAiRewritePresetName'
  | 'SetAiRewritePresetInstruction'
  | 'SaveAiRewritePreset'
  | 'CancelAiRewritePresetEdit'
  | 'RequestDeleteAiRewritePreset'
  | 'ConfirmDeleteAiRewritePreset'
  | 'DismissDeleteAiRewritePreset'
  // 屏幕 / 选区配置
  | 'KeepLightChanged'
  | 'SetOrientation'
  | 'TextSelectAbleChanged'
  // 媒体 / TTS
  | 'MediaButtonPressed'
  | 'TtsProgress'
  // 对话框回调桥
  | 'ReadAloudAction'
  | 'ConfirmAddCurrentBookToBookshelf'
  | 'ExitWithoutAddingCurrentBookToBookshelf'
  // 朗读配置
  | 'ShowReadAloudConfig'
  | 'OpenPreDownloadNumPicker'
  | 'OpenPreSynthesisConcurrencyPicker'
  | 'OpenParagraphIntervalPicker'
  | 'OpenCacheCleanTimePicker'
  | 'ApplyPreDownloadNum'
  | 'ApplyPreSynthesisConcurrency'
  | 'ApplyAudioCacheCleanTime'
  | 'ApplyParagraphInterval'
  | 'SetReadAloudIgnoreAudioFocus'
  | 'SetReadAloudPauseOnPhoneCall'
  | 'SetReadAloudWakeLock'
  | 'SetReadAloudKeepOnExit'
  | 'SetShowReadAloudCapsule'
  | 'SetCapsuleAutoCollapse'
  | 'ResetReadAloudCapsulePosition'
  | 'SetReadAloudCapsulePosition'
  | 'SetReadAloudMediaButtonPerNext'
  | 'SetReadAloudContentSplitMode'
  | 'SetReadAloudSystemMediaCompat'
  | 'SetReadAloudAndroidMediaControl'
  | 'SetReadAloudStreamAudio'
  | 'ReadAloudPrevParagraph'
  | 'ReadAloudTogglePause'
  | 'ReadAloudStop'
  | 'ReadAloudNextParagraph'
  | 'ReadAloudPrevChapter'
  | 'ReadAloudNextChapter'
  | 'BackToSpeakingPosition'
  | 'ReadAloudFromHere'
  | 'SetReadAloudTtsTimer'
  | 'SetReadAloudTimerMode'
  | 'SetReadAloudTimerChapters'
  | 'SetFinishCurrentChapterAfterTimer'
  | 'SetReadAloudTtsFollowSys'
  | 'SetReadAloudTtsSpeechRate'
  | 'SetSpeechAnalysisMode'
  | 'SetSpeechAnalysisReasoningLevel'
  | 'SetUseMultiSpeaker'
  | 'SetMultiRoleCast'
  | 'SetBgmAssign'
  | 'SetBgmVolume'
  | 'ConfirmRoleCast'
  | 'CreateRoleCast'
  | 'OpenAiCastDialog'
  | 'OpenAiSceneDialog'
  | 'StartAiCast'
  | 'CancelAiCast'
  | 'DeleteChapterCastAssignments'
  | 'UnassignRoleCast'
  | 'SetBgmScene'
  | 'ClearBgmScene'
  | 'UpdateBgmScene'
  | 'DeleteBgmScene'
  | 'SetDefaultReadAloudInterface'
  | 'OpenSystemTtsSettings'
  | 'ClearTtsCache'
  | 'OpenTtsEnginesAndVoices'
  | 'OpenTtsCache'
  | 'OpenBookVoiceCasting'
  | 'OpenReadAloudSubPage'
  | 'SetReadAloudConfigTab'
  | 'OpenReadAloudPlayer'
  | 'OpenClassicReadAloudControls'
  // 字体选择
  | 'SelectFont'
  | 'SelectTitleFont'
  | 'SelectTitleSystemTypeface'
  | 'SelectSystemTypeface'
  | 'ColorSelected'
  // 模拟朗读 / 翻页动画 / 下载 / 保存正文 / 生命周期
  | 'ApplySimulatedReading'
  | 'PageAnimChanged'
  | 'DownloadChapters'
  | 'SaveChapterContent'
  | 'OnResume'
  | 'OnPause'
  | 'OnDispose'
  | 'CloseReadBook'
  | 'OpenBooksDirPicker'
  | 'BooksDirSelected';

/**
 * 上游 `ReadBookIntent`。
 *
 * 槽位约定（ArkTS 无密封类，全部载荷走统一槽位）：
 * - `textValue` / `secondText` / `thirdText`：字符串载荷，按 kind 解释
 * - `numberValue` / `secondNumber` / `thirdNumber` / `fourthNumber`：数值载荷
 * - `boolValue` / `secondBool` / `thirdBool`：布尔载荷
 * - `texts` / `numbers`：数组载荷（如 `List<Int>` 的章节下标）
 * - 结构载荷各自一个字段，只有该 kind 会填
 */
export interface ReadBookIntent {
  kind: ReadBookIntentKind;
  textValue: string;
  secondText: string;
  thirdText: string;
  numberValue: number;
  secondNumber: number;
  thirdNumber: number;
  fourthNumber: number;
  boolValue: boolean;
  secondBool: boolean;
  thirdBool: boolean;
  texts: string[];
  numbers: number[];
  request: ReadBookInitRequest | undefined;
  route: ReadBookMenuRoute | undefined;
  sheet: ReadBookSheet | undefined;
  dialog: ReadBookDialog | undefined;
  book: Book | undefined;
  toc: BookChapter[] | undefined;
  progress: BookProgress | undefined;
  bookmark: Bookmark | undefined;
  marking: BookMarking | undefined;
  rule: ReaderHighlightRule | undefined;
  replaceRule: ReplaceRule | undefined;
  contentProcess: ContentProcessItemUi | undefined;
  preset: AiRewritePresetUi | undefined;
  searchResult: ReadSearchResultUi | undefined;
  searchResults: ReadSearchResultUi[] | undefined;
  buttonItems: ReadBookButtonConfigItem[] | undefined;
  update: ConfigUpdate | undefined;
  subPage: ReadAloudSubPage | undefined;
  processStyle: TextProcessStyle | undefined;
}

/** 所有 Intent 的零值基座；具体工厂只覆盖用到的槽位。 */
export function readBookIntentBase(kind: ReadBookIntentKind): ReadBookIntent {
  return {
    kind: kind,
    textValue: '',
    secondText: '',
    thirdText: '',
    numberValue: 0,
    secondNumber: 0,
    thirdNumber: 0,
    fourthNumber: 0,
    boolValue: false,
    secondBool: false,
    thirdBool: false,
    texts: [],
    numbers: [],
    request: undefined,
    route: undefined,
    sheet: undefined,
    dialog: undefined,
    book: undefined,
    toc: undefined,
    progress: undefined,
    bookmark: undefined,
    marking: undefined,
    rule: undefined,
    replaceRule: undefined,
    contentProcess: undefined,
    preset: undefined,
    searchResult: undefined,
    searchResults: undefined,
    buttonItems: undefined,
    update: undefined,
    subPage: undefined,
    processStyle: undefined
  };
}

/** 无载荷 Intent（上游 `data object`）的通用工厂。 */
export function readBookIntentSimple(kind: ReadBookIntentKind): ReadBookIntent {
  return readBookIntentBase(kind);
}

/** 单个数值载荷的通用工厂（如 `SetBrightness` / `SkipToPage`）。 */
export function readBookIntentNumber(kind: ReadBookIntentKind, value: number): ReadBookIntent {
  const intent = readBookIntentBase(kind);
  intent.numberValue = value;
  return intent;
}

/** 单个字符串载荷的通用工厂（如 `KeepLightChanged` / `SetOrientation`）。 */
export function readBookIntentText(kind: ReadBookIntentKind, value: string): ReadBookIntent {
  const intent = readBookIntentBase(kind);
  intent.textValue = value;
  return intent;
}

/** 单个布尔载荷的通用工厂（如 `TextSelectAbleChanged` / `SetUseMultiSpeaker`）。 */
export function readBookIntentBool(kind: ReadBookIntentKind, value: boolean): ReadBookIntent {
  const intent = readBookIntentBase(kind);
  intent.boolValue = value;
  return intent;
}

/** 上游 `ReadBookIntent.InitData(request)` / `InitReadBookConfig(request)`。 */
export function readBookIntentInit(kind: ReadBookIntentKind, request: ReadBookInitRequest): ReadBookIntent {
  const intent = readBookIntentBase(kind);
  intent.request = request;
  return intent;
}

/** 上游 `ReadBookIntent.OpenChapter(index, pos = 0)`。 */
export function readBookIntentOpenChapter(index: number, pos: number): ReadBookIntent {
  const intent = readBookIntentBase('OpenChapter');
  intent.numberValue = index;
  intent.secondNumber = pos;
  return intent;
}

/** 上游 `OpenReadMenuRoute(route)` / `SwitchReadMenuRoute(route)`。 */
export function readBookIntentMenuRoute(kind: ReadBookIntentKind, route: ReadBookMenuRoute): ReadBookIntent {
  const intent = readBookIntentBase(kind);
  intent.route = route;
  return intent;
}

/** 上游 `ReadBookIntent.OpenSearch(word?, autoFocus = true)`。 */
export function readBookIntentOpenSearch(word: string, autoFocus: boolean): ReadBookIntent {
  const intent = readBookIntentBase('OpenSearch');
  intent.textValue = word;
  intent.boolValue = autoFocus;
  return intent;
}

/** 上游 `ReadBookIntent.SetSearchResults(results, index, query?)`。 */
export function readBookIntentSetSearchResults(
  results: ReadSearchResultUi[],
  index: number,
  query: string
): ReadBookIntent {
  const intent = readBookIntentBase('SetSearchResults');
  intent.searchResults = results;
  intent.numberValue = index;
  intent.textValue = query;
  return intent;
}

/** 上游 `ReadBookIntent.NavigateToSearchResult(result, index)`。 */
export function readBookIntentNavigateToSearchResult(
  result: ReadSearchResultUi,
  index: number
): ReadBookIntent {
  const intent = readBookIntentBase('NavigateToSearchResult');
  intent.searchResult = result;
  intent.numberValue = index;
  return intent;
}

/** 上游 `ReadBookIntent.SetReplaceRuleEnabled(id, enabled)`。 */
export function readBookIntentSetReplaceRuleEnabled(id: number, enabled: boolean): ReadBookIntent {
  const intent = readBookIntentBase('SetReplaceRuleEnabled');
  intent.numberValue = id;
  intent.boolValue = enabled;
  return intent;
}

/** 上游 `ReadBookIntent.MoveReplaceRule(draggedId, anchorId, afterAnchor)`。 */
export function readBookIntentMoveReplaceRule(
  draggedId: number,
  anchorId: number,
  afterAnchor: boolean
): ReadBookIntent {
  const intent = readBookIntentBase('MoveReplaceRule');
  intent.numberValue = draggedId;
  intent.secondNumber = anchorId;
  intent.boolValue = afterAnchor;
  return intent;
}

/** 上游 `ReadBookIntent.ToggleContentProcess(id, enabled)`。 */
export function readBookIntentToggleContentProcess(id: string, enabled: boolean): ReadBookIntent {
  const intent = readBookIntentBase('ToggleContentProcess');
  intent.textValue = id;
  intent.boolValue = enabled;
  return intent;
}

/** 上游 `ReadBookIntent.RequestDeleteContentProcess(item)`。 */
export function readBookIntentRequestDeleteContentProcess(item: ContentProcessItemUi): ReadBookIntent {
  const intent = readBookIntentBase('RequestDeleteContentProcess');
  intent.contentProcess = item;
  return intent;
}

/** 上游 `ReadBookIntent.ChangeSourceBook(book)`。 */
export function readBookIntentChangeSourceBook(book: Book): ReadBookIntent {
  const intent = readBookIntentBase('ChangeSourceBook');
  intent.book = book;
  return intent;
}

/** 上游 `ChangeSource(book, toc)` / `AddSourceAsNewBook(book, toc)`。 */
export function readBookIntentChangeSource(
  kind: ReadBookIntentKind,
  book: Book,
  toc: BookChapter[]
): ReadBookIntent {
  const intent = readBookIntentBase(kind);
  intent.book = book;
  intent.toc = toc;
  return intent;
}

/** 上游 `ReadBookIntent.OpenChapterResult(index, chapterPos)`。 */
export function readBookIntentOpenChapterResult(index: number, chapterPos: number): ReadBookIntent {
  const intent = readBookIntentBase('OpenChapterResult');
  intent.numberValue = index;
  intent.secondNumber = chapterPos;
  return intent;
}

/** 上游 `ReadBookIntent.SureNewProgress(progress)` / `SureSyncProgress(progress)`。 */
export function readBookIntentProgress(kind: ReadBookIntentKind, progress: BookProgress): ReadBookIntent {
  const intent = readBookIntentBase(kind);
  intent.progress = progress;
  return intent;
}

/** 上游 `ReadBookIntent.SaveBookmark(bookmark)` / `DeleteBookmark(bookmark)`。 */
export function readBookIntentBookmark(kind: ReadBookIntentKind, bookmark: Bookmark): ReadBookIntent {
  const intent = readBookIntentBase(kind);
  intent.bookmark = bookmark;
  return intent;
}

/** 上游 `ReadBookIntent.ShowSheet(sheet)` / `DismissSheetIfTop(sheet)` / `SetActiveSheet(sheet?)`。 */
export function readBookIntentSheet(kind: ReadBookIntentKind, sheet: ReadBookSheet): ReadBookIntent {
  const intent = readBookIntentBase(kind);
  intent.sheet = sheet;
  return intent;
}

/** 上游 `ReadBookIntent.ShowDialog(dialog)`。 */
export function readBookIntentShowDialog(dialog: ReadBookDialog): ReadBookIntent {
  const intent = readBookIntentBase('ShowDialog');
  intent.dialog = dialog;
  return intent;
}

/** 上游 `ReadBookIntent.ResolveReadRecordAlias(merge, rememberChoice = false)`。 */
export function readBookIntentResolveReadRecordAlias(merge: boolean, rememberChoice: boolean): ReadBookIntent {
  const intent = readBookIntentBase('ResolveReadRecordAlias');
  intent.boolValue = merge;
  intent.secondBool = rememberChoice;
  return intent;
}

/** 上游 `ReadBookIntent.SaveContentEdit(content, saveToSource, chapterTitle)`。 */
export function readBookIntentSaveContentEdit(
  content: string,
  saveToSource: boolean,
  chapterTitle: string
): ReadBookIntent {
  const intent = readBookIntentBase('SaveContentEdit');
  intent.textValue = content;
  intent.boolValue = saveToSource;
  intent.secondText = chapterTitle;
  return intent;
}

/** 上游 `ReadBookIntent.OpenReplaceEditor(id, pattern?)`。 */
export function readBookIntentOpenReplaceEditor(id: number, pattern: string): ReadBookIntent {
  const intent = readBookIntentBase('OpenReplaceEditor');
  intent.numberValue = id;
  intent.textValue = pattern;
  return intent;
}

/** 上游 `ReadBookIntent.DisableEffectiveReplace(rule)`。 */
export function readBookIntentDisableEffectiveReplace(rule: ReplaceRule): ReadBookIntent {
  const intent = readBookIntentBase('DisableEffectiveReplace');
  intent.replaceRule = rule;
  return intent;
}

/** 上游 `ReadBookIntent.ReadStyleImageSelectedForMode(uri, isNight)`。 */
export function readBookIntentReadStyleImageSelectedForMode(path: string, isNight: boolean): ReadBookIntent {
  const intent = readBookIntentBase('ReadStyleImageSelectedForMode');
  intent.textValue = path;
  intent.boolValue = isNight;
  return intent;
}

/** 上游 `ReadBookIntent.ReadStyleConfigsExportSelected(uri, indices)`。 */
export function readBookIntentReadStyleConfigsExportSelected(
  path: string,
  indices: number[]
): ReadBookIntent {
  const intent = readBookIntentBase('ReadStyleConfigsExportSelected');
  intent.textValue = path;
  intent.numbers = indices;
  return intent;
}

/** 上游 `ReadBookIntent.MoveReadStyleConfig(from, to)`。 */
export function readBookIntentMoveReadStyleConfig(from: number, to: number): ReadBookIntent {
  const intent = readBookIntentBase('MoveReadStyleConfig');
  intent.numberValue = from;
  intent.secondNumber = to;
  return intent;
}

/** 上游 `ReadBookIntent.MoveReadStylesToEdge(indices, toTop)`。 */
export function readBookIntentMoveReadStylesToEdge(indices: number[], toTop: boolean): ReadBookIntent {
  const intent = readBookIntentBase('MoveReadStylesToEdge');
  intent.numbers = indices;
  intent.boolValue = toTop;
  return intent;
}

/** 上游 `ReadBookIntent.UpdateConfig(update)`。 */
export function readBookIntentUpdateConfig(update: ConfigUpdate): ReadBookIntent {
  const intent = readBookIntentBase('UpdateConfig');
  intent.update = update;
  return intent;
}

/** 上游 `EditHighlightRule(rule)` / `SaveHighlightRule(rule)` / `RequestDeleteHighlightRule(rule)`。 */
export function readBookIntentHighlightRule(
  kind: ReadBookIntentKind,
  rule: ReaderHighlightRule
): ReadBookIntent {
  const intent = readBookIntentBase(kind);
  intent.rule = rule;
  return intent;
}

/** 上游 `ReadBookIntent.ToggleHighlightRule(rule, enabled)`。 */
export function readBookIntentToggleHighlightRule(
  rule: ReaderHighlightRule,
  enabled: boolean
): ReadBookIntent {
  const intent = readBookIntentBase('ToggleHighlightRule');
  intent.rule = rule;
  intent.boolValue = enabled;
  return intent;
}

/** 上游 `ReadBookIntent.MoveHighlightRule(from, to)`。 */
export function readBookIntentMoveHighlightRule(from: number, to: number): ReadBookIntent {
  const intent = readBookIntentBase('MoveHighlightRule');
  intent.numberValue = from;
  intent.secondNumber = to;
  return intent;
}

/** 上游 `ReadBookIntent.ToggleHighlightRuleImportSelection(index)`。 */
export function readBookIntentToggleHighlightRuleImportSelection(index: number): ReadBookIntent {
  const intent = readBookIntentBase('ToggleHighlightRuleImportSelection');
  intent.numberValue = index;
  return intent;
}

/** 上游 `ReadBookIntent.UpdateHighlightRuleImportItem(index, rule)`。 */
export function readBookIntentUpdateHighlightRuleImportItem(
  index: number,
  rule: ReaderHighlightRule
): ReadBookIntent {
  const intent = readBookIntentBase('UpdateHighlightRuleImportItem');
  intent.numberValue = index;
  intent.rule = rule;
  return intent;
}

/** 上游 `ReadBookIntent.SaveMenuCustomIcon(id, uri)` / `SaveTitleBarCustomIcon(id, uri)`。 */
export function readBookIntentSaveCustomIcon(
  kind: ReadBookIntentKind,
  id: string,
  path: string
): ReadBookIntent {
  const intent = readBookIntentBase(kind);
  intent.textValue = id;
  intent.secondText = path;
  return intent;
}

/** 上游 `SaveMenuButtonConfig(items)` / `SaveTitleBarButtonConfig(items)` /
 *  `SaveTitleBarActionConfig(items)` / `SaveMoreActionsConfig(items)`。 */
export function readBookIntentSaveButtonConfig(
  kind: ReadBookIntentKind,
  items: ReadBookButtonConfigItem[]
): ReadBookIntent {
  const intent = readBookIntentBase(kind);
  intent.buttonItems = items;
  return intent;
}

/** 上游 `ReadBookIntent.TextActionAloud(text, chapterPosition?)`。 */
export function readBookIntentTextActionAloud(text: string, chapterPosition: number): ReadBookIntent {
  const intent = readBookIntentBase('TextActionAloud');
  intent.textValue = text;
  intent.numberValue = chapterPosition;
  return intent;
}

/** 上游 `ReadBookIntent.ApplyQuickMarking(style, note?)`。 */
export function readBookIntentApplyQuickMarking(style: TextProcessStyle, note: string): ReadBookIntent {
  const intent = readBookIntentBase('ApplyQuickMarking');
  intent.processStyle = style;
  intent.textValue = note;
  return intent;
}

/** 上游 `ReadBookIntent.SaveMarking(style, note)`。 */
export function readBookIntentSaveMarking(style: TextProcessStyle, note: string): ReadBookIntent {
  const intent = readBookIntentBase('SaveMarking');
  intent.processStyle = style;
  intent.textValue = note;
  return intent;
}

/** 上游 `ReadBookIntent.NavigateToBookmark(bookmark)`。 */
export function readBookIntentNavigateToBookmark(bookmark: Bookmark): ReadBookIntent {
  const intent = readBookIntentBase('NavigateToBookmark');
  intent.bookmark = bookmark;
  return intent;
}

/** 上游 `ReadBookIntent.NavigateToMarking(marking)`。 */
export function readBookIntentNavigateToMarking(marking: BookMarking): ReadBookIntent {
  const intent = readBookIntentBase('NavigateToMarking');
  intent.marking = marking;
  return intent;
}

/** 上游 `ReadBookIntent.OpenMarking(selection)` / `OpenQuickMarking(selection)`。 */
export function readBookIntentOpenMarking(kind: ReadBookIntentKind, selection: Bookmark): ReadBookIntent {
  const intent = readBookIntentBase(kind);
  intent.bookmark = selection;
  return intent;
}

/** 上游 `ReadBookIntent.OpenAiTextClean(text, chapterIndex, chapterPosition)`。 */
export function readBookIntentOpenAiTextClean(
  text: string,
  chapterIndex: number,
  chapterPosition: number
): ReadBookIntent {
  const intent = readBookIntentBase('OpenAiTextClean');
  intent.textValue = text;
  intent.numberValue = chapterIndex;
  intent.secondNumber = chapterPosition;
  return intent;
}

/** 上游 `ReadBookIntent.OpenAiTextRewrite(text, chapterIndex, chapterPosition)`。 */
export function readBookIntentOpenAiTextRewrite(
  text: string,
  chapterIndex: number,
  chapterPosition: number
): ReadBookIntent {
  const intent = readBookIntentBase('OpenAiTextRewrite');
  intent.textValue = text;
  intent.numberValue = chapterIndex;
  intent.secondNumber = chapterPosition;
  return intent;
}

/** 上游 `ReadBookIntent.EditAiRewritePreset(preset)`。 */
export function readBookIntentEditAiRewritePreset(preset: AiRewritePresetUi): ReadBookIntent {
  const intent = readBookIntentBase('EditAiRewritePreset');
  intent.preset = preset;
  return intent;
}

/** 上游 `ReadBookIntent.RequestDeleteAiRewritePreset(preset)`。 */
export function readBookIntentRequestDeleteAiRewritePreset(preset: AiRewritePresetUi): ReadBookIntent {
  const intent = readBookIntentBase('RequestDeleteAiRewritePreset');
  intent.preset = preset;
  return intent;
}

/** 上游 `ReadBookIntent.MediaButtonPressed(play)`。 */
export function readBookIntentMediaButtonPressed(play: boolean): ReadBookIntent {
  const intent = readBookIntentBase('MediaButtonPressed');
  intent.boolValue = play;
  return intent;
}

/** 上游 `ReadBookIntent.TtsProgress(chapterStart)`。 */
export function readBookIntentTtsProgress(chapterStart: number): ReadBookIntent {
  const intent = readBookIntentBase('TtsProgress');
  intent.numberValue = chapterStart;
  return intent;
}

/** 上游 `ReadBookIntent.SetReadAloudCapsulePosition(x, y)`。 */
export function readBookIntentSetReadAloudCapsulePosition(x: number, y: number): ReadBookIntent {
  const intent = readBookIntentBase('SetReadAloudCapsulePosition');
  intent.numberValue = x;
  intent.secondNumber = y;
  return intent;
}

/** 上游 `ReadBookIntent.ConfirmRoleCast(ordinal, selectedCharacterId, characterName,
 *  voicePoolLabel, voiceId, voiceEffect = "")`。 */
export function readBookIntentConfirmRoleCast(
  ordinal: number,
  selectedCharacterId: string,
  characterName: string,
  voicePoolLabel: string,
  voiceId: string,
  voiceEffect: string
): ReadBookIntent {
  const intent = readBookIntentBase('ConfirmRoleCast');
  intent.numberValue = ordinal;
  intent.textValue = selectedCharacterId;
  intent.secondText = characterName;
  intent.thirdText = voicePoolLabel;
  intent.texts = [voiceId, voiceEffect];
  return intent;
}

/** 上游 `ReadBookIntent.CreateRoleCast(ordinal, characterName, voicePoolLabel, voiceId, voiceEffect = "")`。 */
export function readBookIntentCreateRoleCast(
  ordinal: number,
  characterName: string,
  voicePoolLabel: string,
  voiceId: string,
  voiceEffect: string
): ReadBookIntent {
  const intent = readBookIntentBase('CreateRoleCast');
  intent.numberValue = ordinal;
  intent.textValue = characterName;
  intent.secondText = voicePoolLabel;
  intent.texts = [voiceId, voiceEffect];
  return intent;
}

/** 上游 `ReadBookIntent.StartAiCast(...)` 的九个参数。 */
export function readBookIntentStartAiCast(
  startChapter: number,
  count: number,
  reassign: boolean,
  presetId: string,
  temporaryInstruction: string,
  reasoningLevel: string,
  assignScene: boolean,
  rolesPass: boolean,
  endChapter: number,
  onlyChapters: number[]
): ReadBookIntent {
  const intent = readBookIntentBase('StartAiCast');
  intent.numberValue = startChapter;
  intent.secondNumber = count;
  intent.boolValue = reassign;
  intent.textValue = presetId;
  intent.secondText = temporaryInstruction;
  intent.thirdText = reasoningLevel;
  intent.secondBool = assignScene;
  intent.thirdBool = rolesPass;
  intent.thirdNumber = endChapter;
  intent.numbers = onlyChapters;
  return intent;
}

/** 上游 `ReadBookIntent.DeleteChapterCastAssignments(chapterIndex, alsoScenes = false)`。 */
export function readBookIntentDeleteChapterCastAssignments(
  chapterIndex: number,
  alsoScenes: boolean
): ReadBookIntent {
  const intent = readBookIntentBase('DeleteChapterCastAssignments');
  intent.numberValue = chapterIndex;
  intent.boolValue = alsoScenes;
  return intent;
}

/** 上游 `ReadBookIntent.UnassignRoleCast(ordinal)`。 */
export function readBookIntentUnassignRoleCast(ordinal: number): ReadBookIntent {
  const intent = readBookIntentBase('UnassignRoleCast');
  intent.numberValue = ordinal;
  return intent;
}

/** 上游 `ReadBookIntent.SetBgmScene(paragraphIndex, poolName, trackName, volume = 1f)`。 */
export function readBookIntentSetBgmScene(
  paragraphIndex: number,
  poolName: string,
  trackName: string,
  volume: number
): ReadBookIntent {
  const intent = readBookIntentBase('SetBgmScene');
  intent.numberValue = paragraphIndex;
  intent.textValue = poolName;
  intent.secondText = trackName;
  intent.secondNumber = volume;
  return intent;
}

/** 上游 `ReadBookIntent.UpdateBgmScene(paragraphIndex, poolName, trackName, volume)`。 */
export function readBookIntentUpdateBgmScene(
  paragraphIndex: number,
  poolName: string,
  trackName: string,
  volume: number
): ReadBookIntent {
  const intent = readBookIntentBase('UpdateBgmScene');
  intent.numberValue = paragraphIndex;
  intent.textValue = poolName;
  intent.secondText = trackName;
  intent.secondNumber = volume;
  return intent;
}

/** 上游 `ReadBookIntent.OpenReadAloudSubPage(page)`。 */
export function readBookIntentOpenReadAloudSubPage(page: ReadAloudSubPage): ReadBookIntent {
  const intent = readBookIntentBase('OpenReadAloudSubPage');
  intent.subPage = page;
  return intent;
}

/** 上游 `ReadBookIntent.ColorSelected(dialogId, color)`。 */
export function readBookIntentColorSelected(dialogId: number, color: number): ReadBookIntent {
  const intent = readBookIntentBase('ColorSelected');
  intent.numberValue = dialogId;
  intent.secondNumber = color;
  return intent;
}

/** 上游 `ReadBookIntent.DownloadChapters(start, end)`。 */
export function readBookIntentDownloadChapters(start: number, end: number): ReadBookIntent {
  const intent = readBookIntentBase('DownloadChapters');
  intent.numberValue = start;
  intent.secondNumber = end;
  return intent;
}

/** 上游 `ReadBookIntent.SaveChapterContent(content, chapterIndex)`。 */
export function readBookIntentSaveChapterContent(content: string, chapterIndex: number): ReadBookIntent {
  const intent = readBookIntentBase('SaveChapterContent');
  intent.textValue = content;
  intent.numberValue = chapterIndex;
  return intent;
}

/** 上游 `ReadBookIntent.CloseReadBook(keepReadAloud = false)`。 */
export function readBookIntentCloseReadBook(keepReadAloud: boolean): ReadBookIntent {
  const intent = readBookIntentBase('CloseReadBook');
  intent.boolValue = keepReadAloud;
  return intent;
}

// ---------------------------------------------------------------------------
// Effect
// ---------------------------------------------------------------------------

/** 上游 `ReadBookEffect` 全部分支的 kind（顺序与上游声明顺序一致）。 */
export type ReadBookEffectKind =
  // Toast
  | 'ShowToast'
  | 'LongToast'
  | 'TtsCacheCleared'
  // 导航 / 生命周期
  | 'Finish'
  // 渲染器操作（由 route/controller 边界处理）
  | 'UpdateReaderConfig'
  | 'UpContent'
  | 'UpPageAnim'
  | 'UpTime'
  | 'UpBattery'
  | 'UpAloudState'
  | 'UpSeekBar'
  | 'UpMenuView'
  | 'RefreshBookContent'
  // 菜单 / UI
  | 'AddBookmark'
  | 'UpBookmarkBadge'
  | 'CancelSelect'
  | 'UpSystemUiVisibility'
  | 'SetBrightness'
  | 'ToggleBrightnessAuto'
  // 朗读 / 自动翻页
  | 'ToggleReadAloud'
  | 'ToggleAutoPage'
  | 'StopAutoPage'
  // 搜索
  | 'OpenSearch'
  | 'NavigateToSearchResult'
  | 'ExitSearch'
  // 书源动作
  | 'ShowLogin'
  | 'OpenSourceEdit'
  | 'OpenBookInfo'
  | 'OpenChapterList'
  | 'OpenWebView'
  | 'RunSourceCustomButton'
  // 需要 Activity 的菜单动作
  | 'MenuChangeSource'
  | 'MenuBookChangeSource'
  | 'MenuChapterChangeSource'
  | 'MenuSettingReplace'
  | 'MenuTocRegex'
  | 'MenuImageStyleChanged'
  | 'SyncBookProgress'
  // 正文选区菜单（需要 Activity 做 View 操作）
  | 'TextActionAloudPosition'
  | 'TextActionSpeak'
  | 'TextActionReplace'
  // 屏幕 / 选区
  | 'UpScreenTimeOut'
  | 'UpTextSelectAble'
  // 对话框（Activity 驱动）
  | 'ShowConfirmSkipToChapter'
  // 替换编辑器
  | 'OpenReplaceEditor'
  // 字体目录选择
  | 'OpenFontFolderPicker'
  // 阅读样式 SAF 动作
  | 'OpenReadStyleImagePicker'
  | 'OpenReadStyleImagePickerForMode'
  | 'OpenReadStyleImport'
  | 'OpenReadStyleImportAsNew'
  | 'OpenReadStyleExport'
  | 'OpenReadStyleConfigsExport'
  | 'OpenMenuCustomIconPicker'
  | 'OpenTitleBarCustomIconPicker'
  | 'OpenSystemTtsSettings'
  | 'OpenTtsEnginesAndVoices'
  | 'OpenTtsCache'
  | 'OpenBookVoiceCasting'
  | 'OpenAiChat'
  | 'OpenReadAloudSubPage'
  | 'OpenHighlightRuleImportPicker'
  | 'OpenHighlightRuleExportPicker'
  // 日夜切换
  | 'ToggleDayNight'
  // 翻页动画
  | 'PageAnimChanged'
  | 'InvalidateReaderImage'
  | 'InvalidateReaderImages'
  // 下载
  | 'DownloadChapters'
  // 其他 route 级 Activity 操作
  | 'SetOrientation'
  | 'OpenBooksDirPicker'
  | 'BackupNow'
  // 导出
  | 'ExportJson';

/**
 * 上游 `ReadBookEffect`。
 *
 * 平台差异：上游 `UpContent(relativePosition, resetPageOffset, success: (() -> Unit)?)` 的
 * 完成回调是渲染器同步回调，ArkTS 判别联合不能带函数字段；改成 `expectsCallback` 布尔标记，
 * 由调用方在渲染完成后自行续接。
 *
 * 可空语义（上游 `String?` / `Int?`）一律用 `| undefined` 表达，不用空串冒充。
 */
export interface ReadBookEffect {
  kind: ReadBookEffectKind;
  message: string;
  textValue: string;
  secondText: string;
  thirdText: string;
  numberValue: number;
  secondNumber: number;
  thirdNumber: number;
  boolValue: boolean;
  secondBool: boolean;
  actions: Set<ConfigUpdateAction>;
  source: BookSource | undefined;
  book: Book | undefined;
  chapter: BookChapter | undefined;
  searchResult: ReadSearchResultUi | undefined;
  sources: Set<string> | undefined;
  indices: number[] | undefined;
  subPage: ReadAloudSubPage | undefined;
  sourceOrigin: string | undefined;
  sourceName: string | undefined;
  sourceType: number | undefined;
  html: string | undefined;
}

/** 所有 Effect 的零值基座。 */
export function readBookEffectBase(kind: ReadBookEffectKind): ReadBookEffect {
  return {
    kind: kind,
    message: '',
    textValue: '',
    secondText: '',
    thirdText: '',
    numberValue: 0,
    secondNumber: 0,
    thirdNumber: 0,
    boolValue: false,
    secondBool: false,
    actions: new Set<ConfigUpdateAction>(),
    source: undefined,
    book: undefined,
    chapter: undefined,
    searchResult: undefined,
    sources: undefined,
    indices: undefined,
    subPage: undefined,
    sourceOrigin: undefined,
    sourceName: undefined,
    sourceType: undefined,
    html: undefined
  };
}

/** 无载荷 Effect（上游 `data object`）的通用工厂。 */
export function readBookEffectSimple(kind: ReadBookEffectKind): ReadBookEffect {
  return readBookEffectBase(kind);
}

/** 单条文案的 Effect（`ShowToast` / `LongToast` / `TtsCacheCleared` / `ExportJson`）。 */
export function readBookEffectMessage(kind: ReadBookEffectKind, message: string): ReadBookEffect {
  const effect = readBookEffectBase(kind);
  effect.message = message;
  return effect;
}

/** 上游 `ReadBookEffect.UpdateReaderConfig(actions)`。 */
export function readBookEffectUpdateReaderConfig(actions: Set<ConfigUpdateAction>): ReadBookEffect {
  const effect = readBookEffectBase('UpdateReaderConfig');
  effect.actions = actions;
  return effect;
}

/** 上游 `ReadBookEffect.UpContent(relativePosition, resetPageOffset, success?)`。 */
export function readBookEffectUpContent(
  relativePosition: number,
  resetPageOffset: boolean,
  expectsCallback: boolean
): ReadBookEffect {
  const effect = readBookEffectBase('UpContent');
  effect.numberValue = relativePosition;
  effect.boolValue = resetPageOffset;
  effect.secondBool = expectsCallback;
  return effect;
}

/** 上游 `ReadBookEffect.UpPageAnim(upRecorder)`。 */
export function readBookEffectUpPageAnim(upRecorder: boolean): ReadBookEffect {
  const effect = readBookEffectBase('UpPageAnim');
  effect.boolValue = upRecorder;
  return effect;
}

/** 上游 `ReadBookEffect.UpBattery(level)`。 */
export function readBookEffectUpBattery(level: number): ReadBookEffect {
  const effect = readBookEffectBase('UpBattery');
  effect.numberValue = level;
  return effect;
}

/** 上游 `ReadBookEffect.SetBrightness(value)`。 */
export function readBookEffectSetBrightness(value: number): ReadBookEffect {
  const effect = readBookEffectBase('SetBrightness');
  effect.numberValue = value;
  return effect;
}

/** 上游 `ReadBookEffect.ToggleBrightnessAuto(auto, value)`。 */
export function readBookEffectToggleBrightnessAuto(auto: boolean, value: number): ReadBookEffect {
  const effect = readBookEffectBase('ToggleBrightnessAuto');
  effect.boolValue = auto;
  effect.numberValue = value;
  return effect;
}

/** 上游 `ReadBookEffect.OpenSearch(word, bookUrl, autoFocus)`。 */
export function readBookEffectOpenSearch(
  word: string,
  bookUrl: string,
  autoFocus: boolean
): ReadBookEffect {
  const effect = readBookEffectBase('OpenSearch');
  effect.textValue = word;
  effect.secondText = bookUrl;
  effect.boolValue = autoFocus;
  return effect;
}

/** 上游 `ReadBookEffect.NavigateToSearchResult(result)`。 */
export function readBookEffectNavigateToSearchResult(result: ReadSearchResultUi): ReadBookEffect {
  const effect = readBookEffectBase('NavigateToSearchResult');
  effect.searchResult = result;
  return effect;
}

/** 上游 `ReadBookEffect.ShowLogin(sourceUrl)` / `OpenSourceEdit(sourceUrl)`。 */
export function readBookEffectSourceUrl(kind: ReadBookEffectKind, sourceUrl: string): ReadBookEffect {
  const effect = readBookEffectBase(kind);
  effect.textValue = sourceUrl;
  return effect;
}

/** 上游 `ReadBookEffect.OpenBookInfo(name, author, bookUrl)`。 */
export function readBookEffectOpenBookInfo(
  name: string,
  author: string,
  bookUrl: string
): ReadBookEffect {
  const effect = readBookEffectBase('OpenBookInfo');
  effect.textValue = name;
  effect.secondText = author;
  effect.thirdText = bookUrl;
  return effect;
}

/** 上游 `ReadBookEffect.OpenChapterList(bookUrl)` / `OpenBookVoiceCasting(bookUrl)`。 */
export function readBookEffectBookUrl(kind: ReadBookEffectKind, bookUrl: string): ReadBookEffect {
  const effect = readBookEffectBase(kind);
  effect.textValue = bookUrl;
  return effect;
}

/** 上游 `ReadBookEffect.OpenWebView(title, url, sourceOrigin, sourceName, sourceType, html?)`。 */
export function readBookEffectOpenWebView(
  title: string,
  url: string,
  sourceOrigin: string | undefined,
  sourceName: string | undefined,
  sourceType: number | undefined,
  html: string | undefined
): ReadBookEffect {
  const effect = readBookEffectBase('OpenWebView');
  effect.textValue = title;
  effect.secondText = url;
  effect.sourceOrigin = sourceOrigin;
  effect.sourceName = sourceName;
  effect.sourceType = sourceType;
  effect.html = html;
  return effect;
}

/** 上游 `ReadBookEffect.RunSourceCustomButton(event, source, book, chapter?)`。 */
export function readBookEffectRunSourceCustomButton(
  event: string,
  source: BookSource,
  book: Book,
  chapter: BookChapter | undefined
): ReadBookEffect {
  const effect = readBookEffectBase('RunSourceCustomButton');
  effect.textValue = event;
  effect.source = source;
  effect.book = book;
  effect.chapter = chapter;
  return effect;
}

/** 上游 `ReadBookEffect.MenuTocRegex(bookUrl, tocRegex?)`。 */
export function readBookEffectMenuTocRegex(bookUrl: string, tocRegex: string): ReadBookEffect {
  const effect = readBookEffectBase('MenuTocRegex');
  effect.textValue = bookUrl;
  effect.secondText = tocRegex;
  return effect;
}

/** 上游 `ReadBookEffect.MenuImageStyleChanged(style)`。 */
export function readBookEffectMenuImageStyleChanged(style: string): ReadBookEffect {
  const effect = readBookEffectBase('MenuImageStyleChanged');
  effect.textValue = style;
  return effect;
}

/** 上游 `ReadBookEffect.SyncBookProgress(book)`。 */
export function readBookEffectSyncBookProgress(book: Book): ReadBookEffect {
  const effect = readBookEffectBase('SyncBookProgress');
  effect.book = book;
  return effect;
}

/** 上游 `ReadBookEffect.TextActionAloudPosition(chapterPosition)`。 */
export function readBookEffectTextActionAloudPosition(chapterPosition: number): ReadBookEffect {
  const effect = readBookEffectBase('TextActionAloudPosition');
  effect.numberValue = chapterPosition;
  return effect;
}

/** 上游 `ReadBookEffect.TextActionSpeak(text)`。 */
export function readBookEffectTextActionSpeak(text: string): ReadBookEffect {
  const effect = readBookEffectBase('TextActionSpeak');
  effect.textValue = text;
  return effect;
}

/** 上游 `ReadBookEffect.TextActionReplace(text, bookName?, bookSourceUrl?)`。 */
export function readBookEffectTextActionReplace(
  text: string,
  bookName: string,
  bookSourceUrl: string
): ReadBookEffect {
  const effect = readBookEffectBase('TextActionReplace');
  effect.textValue = text;
  effect.secondText = bookName;
  effect.thirdText = bookSourceUrl;
  return effect;
}

/** 上游 `ReadBookEffect.UpTextSelectAble(enabled)`。 */
export function readBookEffectUpTextSelectAble(enabled: boolean): ReadBookEffect {
  const effect = readBookEffectBase('UpTextSelectAble');
  effect.boolValue = enabled;
  return effect;
}

/** 上游 `ReadBookEffect.OpenReplaceEditor(id, pattern?)`。 */
export function readBookEffectOpenReplaceEditor(id: number, pattern: string): ReadBookEffect {
  const effect = readBookEffectBase('OpenReplaceEditor');
  effect.numberValue = id;
  effect.textValue = pattern;
  return effect;
}

/** 上游 `ReadBookEffect.OpenReadStyleImagePickerForMode(isNight)`。 */
export function readBookEffectOpenReadStyleImagePickerForMode(isNight: boolean): ReadBookEffect {
  const effect = readBookEffectBase('OpenReadStyleImagePickerForMode');
  effect.boolValue = isNight;
  return effect;
}

/** 单串载荷的 Effect（`OpenReadStyleExport` / `OpenMenuCustomIconPicker` 等）。 */
export function readBookEffectText(kind: ReadBookEffectKind, value: string): ReadBookEffect {
  const effect = readBookEffectBase(kind);
  effect.textValue = value;
  return effect;
}

/** 上游 `ReadBookEffect.OpenReadStyleConfigsExport(fileName, indices)`。 */
export function readBookEffectOpenReadStyleConfigsExport(
  fileName: string,
  indices: number[]
): ReadBookEffect {
  const effect = readBookEffectBase('OpenReadStyleConfigsExport');
  effect.textValue = fileName;
  effect.indices = indices;
  return effect;
}

/** 上游 `ReadBookEffect.OpenAiChat(bookUrl?, bookName?, bookAuthor?, chapterIndex?, chapterTitle?)`。 */
export function readBookEffectOpenAiChat(
  bookUrl: string | undefined,
  bookName: string | undefined,
  bookAuthor: string | undefined,
  chapterIndex: number | undefined,
  chapterTitle: string | undefined
): ReadBookEffect {
  const effect = readBookEffectBase('OpenAiChat');
  effect.textValue = bookUrl === undefined ? '' : bookUrl;
  effect.secondText = bookName === undefined ? '' : bookName;
  effect.thirdText = bookAuthor === undefined ? '' : bookAuthor;
  effect.numberValue = chapterIndex === undefined ? -1 : chapterIndex;
  effect.message = chapterTitle === undefined ? '' : chapterTitle;
  return effect;
}

/** 上游 `ReadBookEffect.OpenReadAloudSubPage(page)`。 */
export function readBookEffectOpenReadAloudSubPage(page: ReadAloudSubPage): ReadBookEffect {
  const effect = readBookEffectBase('OpenReadAloudSubPage');
  effect.subPage = page;
  return effect;
}

/** 上游 `ReadBookEffect.InvalidateReaderImage(source)`。 */
export function readBookEffectInvalidateReaderImage(source: string): ReadBookEffect {
  const effect = readBookEffectBase('InvalidateReaderImage');
  effect.textValue = source;
  return effect;
}

/** 上游 `ReadBookEffect.InvalidateReaderImages(sources)`。 */
export function readBookEffectInvalidateReaderImages(sources: Set<string>): ReadBookEffect {
  const effect = readBookEffectBase('InvalidateReaderImages');
  effect.sources = sources;
  return effect;
}

/** 上游 `ReadBookEffect.DownloadChapters(start, end)`。 */
export function readBookEffectDownloadChapters(start: number, end: number): ReadBookEffect {
  const effect = readBookEffectBase('DownloadChapters');
  effect.numberValue = start;
  effect.secondNumber = end;
  return effect;
}

// ---------------------------------------------------------------------------
// ConfigUpdateAction / ConfigUpdate
// ---------------------------------------------------------------------------

/**
 * 上游 `ConfigUpdateAction`（16 项）。
 *
 * 上游是 sealed interface 的 data object 集合，ArkTS 用字符串联合类型表达，
 * 配合 `Set<ConfigUpdateAction>` 与上游 `Set<ConfigUpdateAction>` 语义一致。
 */
export type ConfigUpdateAction =
  | 'UpdateSystemUi'
  | 'UpdateBackground'
  | 'UpdateStyle'
  | 'UpdateBackgroundAlpha'
  | 'UpdatePageSlopSquare'
  | 'RefreshInlineImages'
  | 'ReloadContent'
  | 'RelayoutContent'
  | 'UpdateContent'
  | 'UpdateChapterStyle'
  | 'InvalidateTextPage'
  | 'UpdateLayout'
  | 'RebuildWholeBookPageIndex'
  | 'UpdateWholeBookPageDemand'
  | 'SubmitRenderTask'
  | 'UpdatePageAnim';

/** 上游 `HEADER_FOOTER_TIP_ACTIONS`：页眉页脚占位符求值需要重算整书页码需求。 */
export const HEADER_FOOTER_TIP_ACTIONS: ConfigUpdateAction[] = [
  'UpdateStyle',
  'UpdateContent',
  'UpdateWholeBookPageDemand'
];

/** 上游 `ConfigUpdate` 全部分支的 kind（约 120 个，顺序与上游声明顺序一致）。 */
export type ConfigUpdateKind =
  // 正文样式
  | 'TextSize'
  | 'LetterSpacing'
  | 'LineSpacing'
  | 'ParagraphSpacing'
  | 'ParagraphIndent'
  | 'TextItalic'
  | 'TextBold'
  | 'TextColor'
  | 'TextAccentColor'
  // 标题样式
  | 'TitleMode'
  | 'TitleBold'
  | 'TitleSegScaling'
  | 'TitleLineSpacingExtra'
  | 'TitleLineSpacingSub'
  | 'TitleSize'
  | 'TitleSizeRelative'
  | 'TitleTopSpacing'
  | 'TitleBottomSpacing'
  | 'TitleColor'
  | 'TitleColorNight'
  | 'TitleFont'
  | 'TitleSegType'
  | 'TitleSegDistance'
  | 'TitleSegFlag'
  // 页眉页脚
  | 'HeaderMode'
  | 'FooterMode'
  | 'TipHeaderLeft'
  | 'TipHeaderMiddle'
  | 'TipHeaderRight'
  | 'TipFooterLeft'
  | 'TipFooterMiddle'
  | 'TipFooterRight'
  | 'CustomTipHeaderLeft'
  | 'CustomTipHeaderMiddle'
  | 'CustomTipHeaderRight'
  | 'CustomTipFooterLeft'
  | 'CustomTipFooterMiddle'
  | 'CustomTipFooterRight'
  | 'HeaderFont'
  | 'HeaderFontSize'
  | 'FooterFont'
  | 'FooterFontSize'
  | 'ApplyHeaderStyle'
  | 'TipHeaderColor'
  | 'TipHeaderColorNight'
  | 'TipFooterColor'
  | 'TipFooterColorNight'
  | 'TipDividerColor'
  // 布局 / 样式
  | 'StyleSelect'
  | 'ShareLayout'
  | 'PageAnim'
  | 'PageAnimSpeed'
  // 菜单配色
  | 'MenuBgColor'
  | 'MenuAccentColor'
  | 'MenuContainerColor'
  | 'MenuBgColorNight'
  | 'MenuAccentColorNight'
  | 'MenuContainerColorNight'
  | 'MenuTextColor'
  | 'MenuTextColorNight'
  | 'MenuColorMode'
  | 'ReadBarStyle'
  // 菜单栏边框
  | 'BorderWidth'
  | 'BorderColor'
  | 'BorderColorNight'
  // 阴影
  | 'TextShadow'
  | 'ShadowRadius'
  | 'ShadowDx'
  | 'ShadowDy'
  | 'ShadowColor'
  // 下划线
  | 'Underline'
  | 'DottedLine'
  | 'UnderlineExtend'
  | 'UnderlineHeight'
  | 'UnderlinePadding'
  | 'DottedBase'
  | 'DottedRatio'
  | 'UnderlineColor'
  // 正文内边距
  | 'PaddingTop'
  | 'PaddingBottom'
  | 'PaddingLeft'
  | 'PaddingRight'
  // 页眉内边距
  | 'HeaderPaddingTop'
  | 'HeaderPaddingBottom'
  | 'HeaderPaddingLeft'
  | 'HeaderPaddingRight'
  | 'ShowHeaderLine'
  // 页脚内边距
  | 'FooterPaddingTop'
  | 'FooterPaddingBottom'
  | 'FooterPaddingLeft'
  | 'FooterPaddingRight'
  | 'ShowFooterLine'
  // 背景 / 显示
  | 'BgStr'
  | 'BgStrNight'
  | 'BgStrEInk'
  | 'BgType'
  | 'BgTypeNight'
  | 'BgTypeEInk'
  | 'BgAlpha'
  | 'StatusIconDark'
  | 'StyleName'
  | 'MenuIconShowText'
  | 'MenuIconStyle'
  | 'TitleBarIconStyle'
  | 'MenuIconItemsPerRow'
  | 'MenuIconRowCount'
  | 'MenuBottomCornerRadius'
  | 'FloatingBottomBar'
  | 'MenuTopBarBlurMode'
  | 'MenuBottomBarBlurMode'
  | 'MenuTopBarLiquidGlassButtons'
  | 'MenuTopBarMergeButtons'
  | 'MenuTopBarTitleCapsule'
  | 'MenuBottomBarLiquidGlassButtons'
  | 'MenuFloatingIconLiquidGlass'
  | 'MenuTopBarBlurSelection'
  | 'MenuBottomBarBlurStyle'
  | 'MenuBlurRadius'
  | 'MenuBlurAlpha'
  | 'MenuBlurColor'
  | 'MenuBlurColorNight'
  | 'MenuPaletteStyle'
  | 'MenuLensRadius'
  | 'MenuCustomIcon'
  | 'TitleBarCustomIcon'
  | 'TitleBarIconPosition'
  | 'ShowTitleBarIcons'
  | 'TitleBarCompact'
  // 系统 UI
  | 'HideStatusBar'
  | 'HideNavigationBar'
  // 显示开关
  | 'PaddingDisplayCutouts'
  | 'TitleBarMode'
  | 'ShowMenuIcon'
  | 'ReadBodyToLh'
  | 'DefaultSourceChangeAll'
  | 'TextFullJustify'
  | 'TextBottomJustify'
  | 'AdaptSpecialStyle'
  | 'UseZhLayout'
  | 'ShowBrightnessView'
  | 'BrightnessVwPos'
  | 'BrightnessAuto'
  | 'UseUnderlineGlobal'
  | 'ReadSliderMode'
  | 'DoubleHorizontalPage'
  | 'ProgressBarBehavior'
  | 'MouseWheelPage'
  | 'VolumeKeyPage'
  | 'VolumeKeyPageOnPlay'
  | 'KeyPageOnLongPress'
  | 'SwipeToAddBookmark'
  | 'BookmarkBadgeSize'
  | 'SliderVibrator'
  | 'UseNewTocSheet'
  | 'MaxLengthWithNoToc'
  | 'SelectVibrator'
  | 'AutoChangeSource'
  | 'AutoSuggestDayNight'
  | 'ReadingAnchorEnabled'
  | 'ReadAloudDetachReminderEnabled'
  | 'SelectText'
  | 'NoAnimScrollPage'
  | 'OptimizeRender'
  | 'ClickImgWay'
  | 'DisableReturnKey'
  | 'ExpandTextMenu'
  | 'ShowSelectMenuIcon'
  | 'ShowReadTitleAddition'
  // 自动阅读
  | 'AutoReadSpeed'
  // 简繁转换
  | 'ChineseConverterType';

/**
 * 上游 `ConfigUpdate`：一次带类型的配置变更。
 *
 * 上游每个分支是 `data class Xxx(val value/color/path/...)` 并自带 `actions`；
 * 本地用统一接口 + `numberValue` / `boolValue` / `textValue` / `secondText` 承载载荷，
 * `actions` 由 `readBookConfigUpdateActions(kind)` 给出——与上游逐分支常量完全一致。
 */
export interface ConfigUpdate {
  kind: ConfigUpdateKind;
  numberValue: number;
  secondNumber: number;
  boolValue: boolean;
  textValue: string;
  secondText: string;
  actions: Set<ConfigUpdateAction>;
}

/** 构造 `ConfigUpdate`；`actions` 由 `kind` 推导，避免调用方各写一遍。 */
export function readBookConfigUpdate(kind: ConfigUpdateKind): ConfigUpdate {
  return {
    kind: kind,
    numberValue: 0,
    secondNumber: 0,
    boolValue: false,
    textValue: '',
    secondText: '',
    actions: readBookConfigUpdateActions(kind)
  };
}

/** 数值载荷的 `ConfigUpdate`（`TextSize` / `PaddingTop` / `BgAlpha` 等）。 */
export function readBookConfigUpdateNumber(kind: ConfigUpdateKind, value: number): ConfigUpdate {
  const update = readBookConfigUpdate(kind);
  update.numberValue = value;
  return update;
}

/** 布尔载荷的 `ConfigUpdate`（`TextItalic` / `TextShadow` / `UseZhLayout` 等）。 */
export function readBookConfigUpdateBool(kind: ConfigUpdateKind, value: boolean): ConfigUpdate {
  const update = readBookConfigUpdate(kind);
  update.boolValue = value;
  return update;
}

/** 字符串载荷的 `ConfigUpdate`（`ParagraphIndent` / `BgStr` / `TitleSegFlag` 等）。 */
export function readBookConfigUpdateText(kind: ConfigUpdateKind, value: string): ConfigUpdate {
  const update = readBookConfigUpdate(kind);
  update.textValue = value;
  return update;
}

/** 双串载荷的 `ConfigUpdate`（`MenuCustomIcon` / `TitleBarCustomIcon`）。 */
export function readBookConfigUpdateTwoText(
  kind: ConfigUpdateKind,
  first: string,
  second: string
): ConfigUpdate {
  const update = readBookConfigUpdate(kind);
  update.textValue = first;
  update.secondText = second;
  return update;
}

/** 双数载荷的 `ConfigUpdate`（`MenuTopBarBlurSelection(mode, style)`）。 */
export function readBookConfigUpdateTwoNumber(
  kind: ConfigUpdateKind,
  first: number,
  second: number
): ConfigUpdate {
  const update = readBookConfigUpdate(kind);
  update.numberValue = first;
  update.secondNumber = second;
  return update;
}

/**
 * 每个 `ConfigUpdate` 分支对应的渲染动作集合。
 *
 * 逐项照抄上游 `ConfigUpdate` 各 data class 的 `override val actions`，
 * 不要凭感觉填：上游注释说明这些动作复刻旧 View 的 `EventBus.UP_CONFIG` 事件码翻译表
 * （0=UpdateSystemUi、1=UpdateBackground、2=UpdateStyle、3=UpdateBackgroundAlpha、
 * 4=UpdatePageSlopSquare、5=ReloadContent、6=UpdateContent、8=UpdateChapterStyle、
 * 9=InvalidateTextPage、10=UpdateLayout、11=SubmitRenderTask）。
 */
export function readBookConfigUpdateActions(kind: ConfigUpdateKind): Set<ConfigUpdateAction> {
  const actions = new Set<ConfigUpdateAction>();
  // 字形变化：重建章节样式快照并重载正文
  if (kind === 'TextSize' || kind === 'LetterSpacing' || kind === 'LineSpacing'
    || kind === 'ParagraphSpacing' || kind === 'ParagraphIndent' || kind === 'TextItalic'
    || kind === 'TitleSegScaling' || kind === 'TitleLineSpacingExtra'
    || kind === 'TitleLineSpacingSub' || kind === 'TitleSize' || kind === 'TitleSizeRelative'
    || kind === 'TitleTopSpacing' || kind === 'TitleBottomSpacing' || kind === 'TitleFont') {
    actions.add('UpdateChapterStyle');
    actions.add('ReloadContent');
    return actions;
  }
  // 粗体：只重绘已排好的页面，不重载正文
  if (kind === 'TextBold' || kind === 'TitleBold') {
    actions.add('UpdateChapterStyle');
    actions.add('InvalidateTextPage');
    actions.add('UpdateContent');
    return actions;
  }
  // 正文色 / 强调色 / 阴影色 / 下划线色：旧 View [2, 6, 9, 11]，不带 ReloadContent
  if (kind === 'TextColor' || kind === 'TextAccentColor' || kind === 'ShadowColor'
    || kind === 'UnderlineColor') {
    actions.add('UpdateStyle');
    actions.add('UpdateContent');
    actions.add('InvalidateTextPage');
    actions.add('SubmitRenderTask');
    return actions;
  }
  // 标题色：旧 View [8, 5]，会重新加载正文并重排
  if (kind === 'TitleColor' || kind === 'TitleColorNight') {
    actions.add('UpdateChapterStyle');
    actions.add('ReloadContent');
    return actions;
  }
  // 标题分段 / 标题模式：旧 View 只发 [5]，Compose 另需重建整书页码
  if (kind === 'TitleMode' || kind === 'TitleSegType' || kind === 'TitleSegDistance'
    || kind === 'TitleSegFlag') {
    actions.add('RebuildWholeBookPageIndex');
    actions.add('ReloadContent');
    return actions;
  }
  // 页眉页脚样式：只重建样式快照
  if (kind === 'HeaderMode' || kind === 'FooterMode' || kind === 'HeaderFont'
    || kind === 'HeaderFontSize' || kind === 'FooterFont' || kind === 'FooterFontSize'
    || kind === 'ApplyHeaderStyle' || kind === 'TipHeaderColor'
    || kind === 'TipHeaderColorNight' || kind === 'TipFooterColor'
    || kind === 'TipFooterColorNight' || kind === 'TipDividerColor'
    || kind === 'HeaderPaddingTop' || kind === 'HeaderPaddingBottom'
    || kind === 'HeaderPaddingLeft' || kind === 'HeaderPaddingRight'
    || kind === 'ShowHeaderLine' || kind === 'FooterPaddingTop'
    || kind === 'FooterPaddingBottom' || kind === 'FooterPaddingLeft'
    || kind === 'FooterPaddingRight' || kind === 'ShowFooterLine'
    || kind === 'PaddingDisplayCutouts') {
    actions.add('UpdateStyle');
    return actions;
  }
  // 状态栏 / 导航栏显隐：同时刷系统 UI
  if (kind === 'HideStatusBar' || kind === 'HideNavigationBar') {
    actions.add('UpdateSystemUi');
    actions.add('UpdateStyle');
    return actions;
  }
  // 页眉页脚占位符：需要重算整书页码需求
  if (kind === 'TipHeaderLeft' || kind === 'TipHeaderMiddle' || kind === 'TipHeaderRight'
    || kind === 'TipFooterLeft' || kind === 'TipFooterMiddle' || kind === 'TipFooterRight'
    || kind === 'CustomTipHeaderLeft' || kind === 'CustomTipHeaderMiddle'
    || kind === 'CustomTipHeaderRight' || kind === 'CustomTipFooterLeft'
    || kind === 'CustomTipFooterMiddle' || kind === 'CustomTipFooterRight') {
    actions.add('UpdateStyle');
    actions.add('UpdateContent');
    actions.add('UpdateWholeBookPageDemand');
    return actions;
  }
  // 样式方案切换
  if (kind === 'StyleSelect') {
    actions.add('UpdateBackground');
    actions.add('UpdateStyle');
    actions.add('RefreshInlineImages');
    actions.add('RebuildWholeBookPageIndex');
    actions.add('ReloadContent');
    actions.add('UpdateSystemUi');
    return actions;
  }
  if (kind === 'ShareLayout') {
    actions.add('UpdateBackground');
    actions.add('UpdateStyle');
    actions.add('RebuildWholeBookPageIndex');
    actions.add('ReloadContent');
    return actions;
  }
  // 翻页动画
  if (kind === 'PageAnim') {
    actions.add('UpdatePageAnim');
    actions.add('RebuildWholeBookPageIndex');
    actions.add('ReloadContent');
    return actions;
  }
  // 菜单背景色影响状态栏图标反色
  if (kind === 'MenuBgColor' || kind === 'MenuBgColorNight' || kind === 'MenuColorMode'
    || kind === 'ReadBarStyle' || kind === 'StatusIconDark') {
    actions.add('UpdateSystemUi');
    return actions;
  }
  // 阴影几何 / 优化渲染：重建样式快照并重载正文
  if (kind === 'TextShadow' || kind === 'ShadowRadius' || kind === 'ShadowDx'
    || kind === 'ShadowDy' || kind === 'OptimizeRender') {
    actions.add('UpdateChapterStyle');
    actions.add('ReloadContent');
    return actions;
  }
  // 下划线开关 / 虚线段比例：只重绘
  if (kind === 'Underline' || kind === 'DottedLine' || kind === 'UnderlineExtend'
    || kind === 'DottedRatio') {
    actions.add('UpdateContent');
    actions.add('InvalidateTextPage');
    actions.add('SubmitRenderTask');
    return actions;
  }
  if (kind === 'UnderlineHeight' || kind === 'UnderlinePadding') {
    actions.add('UpdateChapterStyle');
    actions.add('InvalidateTextPage');
    actions.add('UpdateContent');
    return actions;
  }
  if (kind === 'DottedBase') {
    actions.add('UpdateContent');
    actions.add('UpdateChapterStyle');
    actions.add('UpdateLayout');
    return actions;
  }
  // 正文内边距：改排版
  if (kind === 'PaddingTop' || kind === 'PaddingBottom' || kind === 'PaddingLeft'
    || kind === 'PaddingRight') {
    actions.add('UpdateLayout');
    actions.add('ReloadContent');
    return actions;
  }
  // 背景色 / 背景图：旧 View 只发 [1]
  if (kind === 'BgStr' || kind === 'BgStrNight' || kind === 'BgStrEInk'
    || kind === 'BgType' || kind === 'BgTypeNight' || kind === 'BgTypeEInk') {
    actions.add('UpdateBackground');
    return actions;
  }
  if (kind === 'BgAlpha') {
    actions.add('UpdateBackgroundAlpha');
    return actions;
  }
  // 行距 / 两端对齐 / 繁简 / 双栏：重建整书页码并重载
  if (kind === 'ReadBodyToLh' || kind === 'TextFullJustify' || kind === 'TextBottomJustify'
    || kind === 'AdaptSpecialStyle' || kind === 'UseZhLayout'
    || kind === 'ChineseConverterType') {
    actions.add('RebuildWholeBookPageIndex');
    actions.add('ReloadContent');
    return actions;
  }
  if (kind === 'UseUnderlineGlobal') {
    actions.add('ReloadContent');
    return actions;
  }
  if (kind === 'DoubleHorizontalPage') {
    actions.add('UpdateLayout');
    actions.add('ReloadContent');
    return actions;
  }
  // 其余分支上游均为空集：只写状态，由菜单 / 正文各自反应式重组。
  return actions;
}
