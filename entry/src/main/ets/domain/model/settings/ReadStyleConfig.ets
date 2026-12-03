/**
 * 一份排版样式的完整字段，逐条对齐上游
 * `app/src/main/java/io/legado/app/help/config/ReadBookConfig.kt:535-659` 的
 * `data class Config`。
 *
 * ## 为什么本地要新建这个模型
 *
 * 上游的「排版」是**按样式各存一份**的：`readConfig.json` 是一个 `List<Config>`，
 * 每份带自己的字号、行距、背景、页眉页脚……用户切样式就是切下标。
 * 本地此前把排版压成全局单份（`ReaderSettingsSnapshot` 的 `fontSize`/`lineSpacing`/…），
 * 只把背景色抽成了 `backgroundStyles` 多份——这是两套不同形状的模型。
 *
 * `ReadStyleGateway` 的 26 个方法（新建/删除/排序/导入导出/按样式改字段）都建立在
 * 「多份完整排版」之上，所以必须先把字段集补齐。本类只描述字段，不含行为；
 * 行为在 `data/ReadBookStyleConfigRepository.ets`。
 *
 * ## 与上游的字段差异（平台适配层，逐条说明）
 *
 * 1. **去掉 `@Transient` 字段**：`menuBgColor`/`menuAcColor`/`menuBgColorNight`/
 *    `menuAcColorNight`/`menuIconShowText`/`menuIconStyle`/`menuIconItemsPerRow`/
 *    `menuIconRowCount`/`menuBottomCornerRadius`/`menuBottomHorizontalMargin`/
 *    `menuBottomBottomMargin`/`id`。上游自己就不把前 11 个写进主题包
 *    （`@Transient` 由 Gson 跳过），本地菜单配置本来就在
 *    `ReaderSettingsSnapshot.readMenu*` 系列里、不属于排版；
 *    `id` 是进程内列表身份，见下一条。
 *
 * 2. **`id` 改为必填字符串**。上游 `id` 是 `@Transient` 的 UUID，用于列表身份
 *    （删除/排序后选中项要跟着走，靠名字会认错）。本地照样需要它，但 ArkTS 没有
 *    `@Transient` 概念，落盘时由仓储显式排除（见 `ReadBookStyleConfigRepository`），
 *    所以字段本身保留、必填。
 *
 * 3. **`titleSizeRelative` 用 `boolean`，另加 `titleSizeRelativeExplicit`**。
 *    上游是 `Boolean?`：`null` 表示「按旧值自动识别」（`isTitleSizeRelative()` 用
 *    「值 < 8」推断）。ArkTS 没有可空布尔的三态语义好用，因此拆成
 *    「值 + 是否已显式设定」两位；`null` 对应 `explicit = false`。
 *    判定逻辑照抄上游 `ReadBookConfig.kt:662-676`。
 *
 * 4. **颜色一律存字符串**（`#RRGGBB` / `#AARRGGBB`），上游 `titleColor`/`tipHeaderColor`/
 *    `tipDividerColor` 是 Int。本地渲染侧（`pages/ReaderPage.ets`）读的是字符串，
 *    改成 Int 会在每一处绘制点加一次转换。转换只在主题包边界做
 *    （`ReadStyleGatewayImpl` 用 `ThemePackageRepository.colorToArgbInt`/`colorFromArgbInt`）。
 *    空串表示「未设置」——上游 Int 的 0 也是「未设置」，语义一致。
 */
export interface ReadStyleConfig {
  /** 列表身份（上游 `@Transient val id`），落盘时排除。 */
  id: string;
  /** 样式名（上游 `name`）。空串表示未命名。 */
  name: string;

  // ---- 背景 ----
  /** 白天背景，颜色或图片绝对路径（上游 `bgStr`，默认 `#EEEEEE`）。 */
  bgStr: string;
  /** 夜间背景（上游 `bgStrNight`，默认 `#000000`）。 */
  bgStrNight: string;
  /** 墨水屏背景（上游 `bgStrEInk`，默认 `#FFFFFF`）。 */
  bgStrEInk: string;
  /** 背景透明度 0-100（上游 `bgAlpha`）。 */
  bgAlpha: number;
  /** 白天背景类型：0 颜色 / 1 assets 图片 / 2 其它图片。 */
  bgType: number;
  bgTypeNight: number;
  bgTypeEInk: number;

  // ---- 状态栏图标 ----
  /** 白天是否暗色状态栏图标（上游 `darkStatusIcon`）。 */
  darkStatusIcon: boolean;
  darkStatusIconNight: boolean;
  darkStatusIconEInk: boolean;

  // ---- 文字颜色 ----
  textColor: string;
  textColorNight: string;
  textColorEInk: string;
  textAccentColor: string;
  textAccentColorNight: string;
  textAccentColorEInk: string;

  // ---- 翻页 ----
  pageAnim: number;
  pageAnimEInk: number;
  /** 翻页动画速度挡位 0-3（上游 `pageAnimSpeed`）。 */
  pageAnimSpeed: number;

  // ---- 字体 ----
  textFont: string;
  titleFont: string;
  headerFont: string;
  footerFont: string;
  headerFontSize: number;
  footerFontSize: number;
  /** 页眉页脚是否应用页眉字体样式（上游 `applyHeaderStyle`）。 */
  applyHeaderStyle: boolean;

  // ---- 正文 ----
  /** 0 正常 / 1 粗体 / 2 细体（上游 `textBold`，默认 500，见下）。 */
  textBold: number;
  /** 正文字号（上游 `textSize`，默认 20）。 */
  textSize: number;
  textItalic: boolean;
  textShadow: boolean;
  shadowRadius: number;
  shadowDx: number;
  shadowDy: number;
  /** 上游 `shadowColor`（本地渲染侧叫 textShadowColor）。 */
  shadowColor: string;
  /** 上游 `shadowColorN`。 */
  shadowColorN: string;
  letterSpacing: number;
  /** 行间距（上游 `lineSpacingExtra`，默认 12）。 */
  lineSpacingExtra: number;
  paragraphSpacing: number;

  // ---- 标题 ----
  /** 0 居左 / 1 居中 / 2 隐藏。 */
  titleMode: number;
  /** 标题字号：相对模式是相对正文的偏移，绝对模式是绝对 sp。 */
  titleSize: number;
  /** 是否相对正文（显式值）；`titleSizeRelativeExplicit=false` 时按旧规则推断。 */
  titleSizeRelative: boolean;
  /** 是否已显式设定 `titleSizeRelative`（上游 `Boolean?` 的非空态）。 */
  titleSizeRelativeExplicit: boolean;
  titleTopSpacing: number;
  titleBottomSpacing: number;
  titleColor: string;
  titleColorNight: string;
  titleBold: number;
  titleLineSpacingExtra: number;
  titleLineSpacingSub: number;
  /** 分段模式（上游 `titleSegType`）。 */
  titleSegType: number;
  /** 分段缩放（上游 `titleSegScaling`）。 */
  titleSegScaling: number;
  /** 第几个字符开始分段（上游 `titleSegDistance`）。 */
  titleSegDistance: number;
  /** 碰到指定值时分段（上游 `titleSegFlag`）。 */
  titleSegFlag: string;

  // ---- 段落与下划线 ----
  paragraphIndent: string;
  underline: boolean;
  underlinePadding: number;
  underlineHeight: number;
  underlineExtend: boolean;
  underlineColor: string;
  underlineColorNight: string;
  dottedLine: boolean;
  dottedBase: number;
  dottedRatio: number;

  // ---- 页边距 ----
  paddingBottom: number;
  paddingLeft: number;
  paddingRight: number;
  paddingTop: number;
  headerPaddingBottom: number;
  headerPaddingLeft: number;
  headerPaddingRight: number;
  headerPaddingTop: number;
  footerPaddingBottom: number;
  footerPaddingLeft: number;
  footerPaddingRight: number;
  footerPaddingTop: number;
  showHeaderLine: boolean;
  showFooterLine: boolean;

  // ---- 页眉页脚提示位（上游 ReadTipType 序号） ----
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
  tipHeaderColor: string;
  tipHeaderColorNight: string;
  tipFooterColor: string;
  tipFooterColorNight: string;
  tipDividerColor: string;
  headerMode: number;
  footerMode: number;
}

/**
 * 上游 `ReadTipType` 的序号（`help/config/ReadTipType.kt`）。
 *
 * 这里只声明 `ReadStyleConfig` 默认值用得到的那几个；完整枚举由
 * `domain/model/settings/ReadTipType.ets`（若存在）承担，不在此重复定义。
 */
export const READ_TIP_NONE: number = 0;
export const READ_TIP_TIME: number = 1;
export const READ_TIP_BATTERY: number = 3;
export const READ_TIP_CHAPTER_TITLE: number = 4;
export const READ_TIP_PAGE_AND_TOTAL: number = 5;

/**
 * 上游 `ReadBookConfig.Config()` 的构造默认值，逐项照抄
 * `ReadBookConfig.kt:536-659`。
 *
 * 这个默认值有两处用途：①新建样式（上游 `asNewStyle()` 就是「回到构造默认值」，
 * 所以新样式不继承任何背景）；②导入包缺字段时的兜底。
 */
export function defaultReadStyleConfig(id: string): ReadStyleConfig {
  return {
    id: id,
    name: '',
    bgStr: '#EEEEEE',
    bgStrNight: '#000000',
    bgStrEInk: '#FFFFFF',
    bgAlpha: 100,
    bgType: 0,
    bgTypeNight: 0,
    bgTypeEInk: 0,
    darkStatusIcon: true,
    darkStatusIconNight: false,
    darkStatusIconEInk: true,
    textColor: '#3E3D3B',
    textColorNight: '#ADADAD',
    textColorEInk: '#000000',
    textAccentColor: '#834E00',
    textAccentColorNight: '#FE4D55',
    textAccentColorEInk: '#000000',
    pageAnim: 0,
    pageAnimEInk: 4,
    pageAnimSpeed: 2,
    textFont: '',
    titleFont: '',
    headerFont: '',
    footerFont: '',
    headerFontSize: 12,
    footerFontSize: 12,
    applyHeaderStyle: true,
    textBold: 500,
    textSize: 20,
    textItalic: false,
    textShadow: false,
    shadowRadius: 16,
    shadowDx: 1,
    shadowDy: 1,
    shadowColor: '#3E3D3B',
    shadowColorN: '#3E3D3B',
    letterSpacing: 0.1,
    lineSpacingExtra: 12,
    paragraphSpacing: 2,
    titleMode: 0,
    titleSize: 4,
    titleSizeRelative: false,
    titleSizeRelativeExplicit: false,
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
    paragraphIndent: '　　',
    underline: false,
    underlinePadding: 10,
    underlineHeight: 1,
    underlineExtend: false,
    underlineColor: '#3E3D3B',
    underlineColorNight: '#ADADAD',
    dottedLine: false,
    dottedBase: 6,
    dottedRatio: 6,
    paddingBottom: 6,
    paddingLeft: 16,
    paddingRight: 16,
    paddingTop: 6,
    headerPaddingBottom: 0,
    headerPaddingLeft: 16,
    headerPaddingRight: 16,
    headerPaddingTop: 0,
    footerPaddingBottom: 6,
    footerPaddingLeft: 16,
    footerPaddingRight: 16,
    footerPaddingTop: 6,
    showHeaderLine: false,
    showFooterLine: true,
    tipHeaderLeft: READ_TIP_TIME,
    tipHeaderMiddle: READ_TIP_NONE,
    tipHeaderRight: READ_TIP_BATTERY,
    tipFooterLeft: READ_TIP_CHAPTER_TITLE,
    tipFooterMiddle: READ_TIP_NONE,
    tipFooterRight: READ_TIP_PAGE_AND_TOTAL,
    customTipHeaderLeft: '',
    customTipHeaderMiddle: '',
    customTipHeaderRight: '',
    customTipFooterLeft: '',
    customTipFooterMiddle: '',
    customTipFooterRight: '',
    tipHeaderColor: '',
    tipHeaderColorNight: '',
    tipFooterColor: '',
    tipFooterColorNight: '',
    tipDividerColor: '',
    headerMode: 0,
    footerMode: 0
  };
}

/**
 * 复制一份（ArkTS 没有展开运算符，逐字段显式复制）。
 *
 * 复制而非共享实例的理由与上游 `Config.copy()` 相同：`Config` 的值字段不可变，
 * 但本地列表持有的是可变对象，一旦有调用方就地改字段就会串味。
 */
export function copyReadStyleConfig(config: ReadStyleConfig): ReadStyleConfig {
  return {
    id: config.id,
    name: config.name,
    bgStr: config.bgStr,
    bgStrNight: config.bgStrNight,
    bgStrEInk: config.bgStrEInk,
    bgAlpha: config.bgAlpha,
    bgType: config.bgType,
    bgTypeNight: config.bgTypeNight,
    bgTypeEInk: config.bgTypeEInk,
    darkStatusIcon: config.darkStatusIcon,
    darkStatusIconNight: config.darkStatusIconNight,
    darkStatusIconEInk: config.darkStatusIconEInk,
    textColor: config.textColor,
    textColorNight: config.textColorNight,
    textColorEInk: config.textColorEInk,
    textAccentColor: config.textAccentColor,
    textAccentColorNight: config.textAccentColorNight,
    textAccentColorEInk: config.textAccentColorEInk,
    pageAnim: config.pageAnim,
    pageAnimEInk: config.pageAnimEInk,
    pageAnimSpeed: config.pageAnimSpeed,
    textFont: config.textFont,
    titleFont: config.titleFont,
    headerFont: config.headerFont,
    footerFont: config.footerFont,
    headerFontSize: config.headerFontSize,
    footerFontSize: config.footerFontSize,
    applyHeaderStyle: config.applyHeaderStyle,
    textBold: config.textBold,
    textSize: config.textSize,
    textItalic: config.textItalic,
    textShadow: config.textShadow,
    shadowRadius: config.shadowRadius,
    shadowDx: config.shadowDx,
    shadowDy: config.shadowDy,
    shadowColor: config.shadowColor,
    shadowColorN: config.shadowColorN,
    letterSpacing: config.letterSpacing,
    lineSpacingExtra: config.lineSpacingExtra,
    paragraphSpacing: config.paragraphSpacing,
    titleMode: config.titleMode,
    titleSize: config.titleSize,
    titleSizeRelative: config.titleSizeRelative,
    titleSizeRelativeExplicit: config.titleSizeRelativeExplicit,
    titleTopSpacing: config.titleTopSpacing,
    titleBottomSpacing: config.titleBottomSpacing,
    titleColor: config.titleColor,
    titleColorNight: config.titleColorNight,
    titleBold: config.titleBold,
    titleLineSpacingExtra: config.titleLineSpacingExtra,
    titleLineSpacingSub: config.titleLineSpacingSub,
    titleSegType: config.titleSegType,
    titleSegScaling: config.titleSegScaling,
    titleSegDistance: config.titleSegDistance,
    titleSegFlag: config.titleSegFlag,
    paragraphIndent: config.paragraphIndent,
    underline: config.underline,
    underlinePadding: config.underlinePadding,
    underlineHeight: config.underlineHeight,
    underlineExtend: config.underlineExtend,
    underlineColor: config.underlineColor,
    underlineColorNight: config.underlineColorNight,
    dottedLine: config.dottedLine,
    dottedBase: config.dottedBase,
    dottedRatio: config.dottedRatio,
    paddingBottom: config.paddingBottom,
    paddingLeft: config.paddingLeft,
    paddingRight: config.paddingRight,
    paddingTop: config.paddingTop,
    headerPaddingBottom: config.headerPaddingBottom,
    headerPaddingLeft: config.headerPaddingLeft,
    headerPaddingRight: config.headerPaddingRight,
    headerPaddingTop: config.headerPaddingTop,
    footerPaddingBottom: config.footerPaddingBottom,
    footerPaddingLeft: config.footerPaddingLeft,
    footerPaddingRight: config.footerPaddingRight,
    footerPaddingTop: config.footerPaddingTop,
    showHeaderLine: config.showHeaderLine,
    showFooterLine: config.showFooterLine,
    tipHeaderLeft: config.tipHeaderLeft,
    tipHeaderMiddle: config.tipHeaderMiddle,
    tipHeaderRight: config.tipHeaderRight,
    tipFooterLeft: config.tipFooterLeft,
    tipFooterMiddle: config.tipFooterMiddle,
    tipFooterRight: config.tipFooterRight,
    customTipHeaderLeft: config.customTipHeaderLeft,
    customTipHeaderMiddle: config.customTipHeaderMiddle,
    customTipHeaderRight: config.customTipHeaderRight,
    customTipFooterLeft: config.customTipFooterLeft,
    customTipFooterMiddle: config.customTipFooterMiddle,
    customTipFooterRight: config.customTipFooterRight,
    tipHeaderColor: config.tipHeaderColor,
    tipHeaderColorNight: config.tipHeaderColorNight,
    tipFooterColor: config.tipFooterColor,
    tipFooterColorNight: config.tipFooterColorNight,
    tipDividerColor: config.tipDividerColor,
    headerMode: config.headerMode,
    footerMode: config.footerMode
  };
}

/**
 * 上游 `Config.isTitleSizeRelative()`（`ReadBookConfig.kt:662-676`）。
 *
 * 早期版本用「值是否小于 8」区分相对偏移与绝对字号，后来统一改成绝对值。
 * 显式设定过就用设定值；没设定过（历史数据）才按旧规则推断。
 */
export function isReadStyleTitleSizeRelative(config: ReadStyleConfig): boolean {
  if (config.titleSizeRelativeExplicit) {
    return config.titleSizeRelative;
  }
  return config.titleSize < 8;
}
