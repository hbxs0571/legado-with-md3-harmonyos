/**
 * `ReadSettingsGateway` 的实现，逐项对齐上游
 * `app/src/main/java/io/legado/app/data/repository/ReadSettingsRepository.kt`。
 *
 * 上游形态：
 * - `currentSettings get() = AppConfigStore.preferences.toReadSettings()`（同步读内存快照）
 * - `settings: Flow<ReadSettings> = preferencesFlow.map(Preferences::toReadSettings)`
 * - `update(transform) = AppConfigStore.atomicUpdate(read, toPrefMap, transform)`（只写被 transform 改动的键）
 *
 * 本地对应：
 * - `data/ReaderSettingsRepository` 是「每个字段一个 preferences key」的存储，键名与上游 `PreferKey` 一致，
 *   `currentSettings()` 是同步读缓存、`load(context)` 全量读、`save(context, settings)` 全量写。
 * - `preDownloadNum` / `preDownloadNumPrev` 不在阅读设置快照里，而在 `DownloadCacheSettingsRepository`
 *   （同一个 preferences 库、同名键，上游 `ReadSettingsRepository.kt:688-689` 也是写进 readConfig 的键表）。
 *
 * 四处字段口径差异（必须逐项映射，不能按同名直转）：
 * 1. 12 个菜单颜色：上游是 Android ARGB Int（0 = 未设置），本地是 `'#RRGGBB'`（`''` = 未设置）。
 * 2. 9 个点击区动作：上游 `clickActionTL/TC/.../BR` 是 9 个 Int（取值见 `ReaderTapAction.kt:3-18`），
 *    本地是一个 9 元素中文标签数组 `clickRegionActions`（下标顺序 TL,TC,TR,ML,MC,MR,BL,BC,BR）。
 * 3. `readMenuIcon*` ↔ 本地 `bottom*`：同一组底部动作栏参数，本地改了更贴近控件的名字。
 * 4. `readStyleSelect` ↔ 本地 `paperIndex`；本地另有 `dayPaperIndex`/`nightPaperIndex` 两个日/夜覆盖位，
 *    领域模型没有它们，写回本地时保留现值。
 *
 * 本地多出的 104 个字段（排版、护眼、页眉页脚、背景方案等本地扩展）在 `toLocal` 里全部从
 * `fallback`（当前生效快照）原样保留，不会被领域侧的可选字段冲掉。
 */
import { ReadSettings } from '../../domain/model/settings/ReadSettings';
import { ReadSettingsGateway } from '../../domain/gateway/ReadSettingsGateway';
import {
  copyReaderBackgroundStyles,
  copyReaderPaddingSettings,
  READER_CLICK_REGION_ACTIONS,
  ReaderBottomActionConfig,
  ReaderSettingsSnapshot
} from '../../data/repository/ReaderSettingsRepository';
import { androidIntToCoverColor, coverColorToAndroidInt } from '../../data/repository/CoverSettingsRepository';
import { appContainer } from '../AppContainer';
import { appContext } from '../AppContext';

/**
 * 上游 `ReaderTapAction` 的 Int 取值（`feature/reader/core/gesture/ReaderTapAction.kt:3-18`），
 * 下标即本地 `READER_CLICK_REGION_ACTIONS` 的下标：`NONE = -1`，其后 0..13 依次对应。
 */
const CLICK_ACTION_NONE: number = -1;

/** 领域侧可选字段的三种兜底：没给值时沿用本地当前生效值。 */
function boolOr(value: boolean | undefined, fallback: boolean): boolean {
  return value !== undefined ? value : fallback;
}

function numberOr(value: number | undefined, fallback: number): number {
  return value !== undefined ? value : fallback;
}

function strOr(value: string | undefined, fallback: string): string {
  return value !== undefined ? value : fallback;
}

/** 夹取整数到闭区间，本地这几个参数有明确上下限（见 `ReaderSettingsRepository` 的读侧 clamp）。 */
function clampInt(value: number, min: number, max: number): number {
  const truncated: number = Math.trunc(value);
  return Math.min(Math.max(truncated, min), max);
}

/**
 * 领域 ARGB Int → 本地 `'#RRGGBB'`。
 *
 * 上游用 `0` 表示「没设置颜色」，本地用空串表示同一件事——不能把 0 交给
 * `androidIntToCoverColor`（它会把 0 转成 `'#000000'`，语义变成「显式纯黑」）。
 */
function colorToLocal(value: number | undefined, fallback: string): string {
  if (value === undefined) {
    return fallback;
  }
  if (value === 0) {
    return '';
  }
  return androidIntToCoverColor(value);
}

/** 本地 `'#RRGGBB'` → 领域 ARGB Int；空串（未设置）落 `0`，与上游同口径。 */
function colorToAndroid(value: string): number {
  if (value.length === 0) {
    return 0;
  }
  return coverColorToAndroidInt(value);
}

/** 上游 9 个点击动作 Int → 本地 9 元素中文标签数组；没给的位沿用 fallback 对应位。 */
function clickActionsToLocal(d: ReadSettings, fallback: string[]): string[] {
  const source: (number | undefined)[] = [
    d.clickActionTL, d.clickActionTC, d.clickActionTR,
    d.clickActionML, d.clickActionMC, d.clickActionMR,
    d.clickActionBL, d.clickActionBC, d.clickActionBR
  ];
  const result: string[] = [];
  for (let i = 0; i < source.length; i++) {
    const code: number | undefined = source[i];
    if (code === undefined) {
      result.push(i < fallback.length ? fallback[i] : READER_CLICK_REGION_ACTIONS[0]);
      continue;
    }
    const index: number = code - CLICK_ACTION_NONE - 1;
    result.push(index >= 0 && index < READER_CLICK_REGION_ACTIONS.length
      ? READER_CLICK_REGION_ACTIONS[index]
      : READER_CLICK_REGION_ACTIONS[0]);
  }
  return result;
}

/** 本地数组第 index 位的中文标签 → 上游 Int；越界或未知标签一律 `NONE = -1`。 */
function clickActionAt(actions: string[], index: number): number {
  if (index >= actions.length) {
    return CLICK_ACTION_NONE;
  }
  const found: number = READER_CLICK_REGION_ACTIONS.indexOf(actions[index]);
  return found >= 0 ? found : CLICK_ACTION_NONE;
}

/** 深拷贝底部/顶部/悬浮动作配置数组，避免写回时与当前快照共享引用。 */
function copyBottomActionConfigs(configs: ReaderBottomActionConfig[]): ReaderBottomActionConfig[] {
  return configs.map((config: ReaderBottomActionConfig): ReaderBottomActionConfig => {
    return { id: config.id, enabled: config.enabled };
  });
}

export class ReadSettingsGatewayImpl implements ReadSettingsGateway {
  /** 上游 `currentSettings`：同步读当前生效快照（本地仓储维护进程内缓存）。 */
  get currentSettings(): ReadSettings {
    return this.toDomain(appContainer().readerSettings.currentSettings());
  }

  /** 上游 `settings: Flow<ReadSettings>`：本地无 Flow，一次性取全量。 */
  get settings(): Promise<ReadSettings> {
    return this.loadSettings();
  }

  /** 上游 `atomicUpdate(read, toPrefMap, transform)`：读快照 → transform → 整份写回。 */
  async update(transform: (value: ReadSettings) => ReadSettings): Promise<void> {
    const context = appContext();
    const current: ReaderSettingsSnapshot = await appContainer().readerSettings.load(context);
    const next: ReadSettings = transform(this.toDomain(current));
    const local: ReaderSettingsSnapshot = this.toLocal(next, current);
    await appContainer().readerSettings.save(context, local);
    // preDownloadNum 两项在下载缓存仓储里，领域侧改了才写回，避免无谓写盘。
    const currentDownload = appContainer().downloadCacheSettings.current();
    const nextPre: number = numberOr(next.preDownloadNum, currentDownload.preDownloadNum !== undefined
      ? currentDownload.preDownloadNum : 10);
    const nextPrePrev: number = numberOr(next.preDownloadNumPrev, currentDownload.preDownloadNumPrev !== undefined
      ? currentDownload.preDownloadNumPrev : 0);
    if (nextPre !== currentDownload.preDownloadNum || nextPrePrev !== currentDownload.preDownloadNumPrev) {
      await appContainer().downloadCacheSettings.update(context, (value) => {
        return {
          bitmapCacheSize: value.bitmapCacheSize,
          imageRetainNum: value.imageRetainNum,
          preDownloadNum: nextPre,
          preDownloadNumPrev: nextPrePrev,
          threadCount: value.threadCount,
          cacheBookThreadCount: value.cacheBookThreadCount,
          userAgent: value.userAgent,
          cronetEnabled: value.cronetEnabled
        };
      });
    }
  }

  private async loadSettings(): Promise<ReadSettings> {
    const snapshot: ReaderSettingsSnapshot = await appContainer().readerSettings.load(appContext());
    return this.toDomain(snapshot);
  }

  /**
   * 领域模型 → 本地快照。`fallback` 是当前生效快照，用来补本地独有字段
   * （本地 104 个扩展字段领域侧没有，必须原样带回去）。
   */
  private toLocal(d: ReadSettings, fallback: ReaderSettingsSnapshot): ReaderSettingsSnapshot {
    // preDownloadNum/preDownloadNumPrev 不在本地阅读设置快照里（它们在下载缓存仓储），
    // 由 update() 单独写回，这里不出现。
    return {
    screenOrientation: strOr(d.screenOrientation, fallback.screenOrientation),
    keepLight: strOr(d.keepLight, fallback.keepLight),
    hideStatusBar: boolOr(d.hideStatusBar, fallback.hideStatusBar),
    hideNavigationBar: boolOr(d.hideNavigationBar, fallback.hideNavigationBar),
    paddingDisplayCutouts: boolOr(d.paddingDisplayCutouts, fallback.paddingDisplayCutouts),
    titleBarMode: strOr(d.titleBarMode, fallback.titleBarMode),
    menuAlpha: numberOr(d.menuAlpha, fallback.menuAlpha),
    readBodyToLh: boolOr(d.readBodyToLh, fallback.readBodyToLh),
    defaultSourceChangeAll: boolOr(d.defaultSourceChangeAll, fallback.defaultSourceChangeAll),
    textFullJustify: boolOr(d.textFullJustify, fallback.textFullJustify),
    textBottomJustify: boolOr(d.textBottomJustify, fallback.textBottomJustify),
    adaptSpecialStyle: boolOr(d.adaptSpecialStyle, fallback.adaptSpecialStyle),
    useZhLayout: boolOr(d.useZhLayout, fallback.useZhLayout),
    showBrightnessView: strOr(d.showBrightnessView, fallback.showBrightnessView),
    brightnessVwPos: strOr(d.brightnessVwPos, fallback.brightnessVwPos),
    readBrightness: numberOr(d.readBrightness, fallback.readBrightness),
    brightnessAuto: boolOr(d.brightnessAuto, fallback.brightnessAuto),
    useUnderline: boolOr(d.useUnderline, fallback.useUnderline),
    readSliderMode: strOr(d.readSliderMode, fallback.readSliderMode),
    doubleHorizontalPage: strOr(d.doubleHorizontalPage, fallback.doubleHorizontalPage),
    mouseWheelPage: boolOr(d.mouseWheelPage, fallback.mouseWheelPage),
    volumeKeyPage: boolOr(d.volumeKeyPage, fallback.volumeKeyPage),
    volumeKeyPageOnPlay: boolOr(d.volumeKeyPageOnPlay, fallback.volumeKeyPageOnPlay),
    keyPageOnLongPress: boolOr(d.keyPageOnLongPress, fallback.keyPageOnLongPress),
    swipeToAddBookmark: boolOr(d.swipeToAddBookmark, fallback.swipeToAddBookmark),
    bookmarkBadgeImage: strOr(d.bookmarkBadgeImage, fallback.bookmarkBadgeImage),
    bookmarkBadgeSize: numberOr(d.bookmarkBadgeSize, fallback.bookmarkBadgeSize),
    pageTouchSlop: numberOr(d.pageTouchSlop, fallback.pageTouchSlop),
    sliderVibrator: boolOr(d.sliderVibrator, fallback.sliderVibrator),
    useNewTocSheet: boolOr(d.useNewTocSheet, fallback.useNewTocSheet),
    maxLengthWithNoToc: numberOr(d.maxLengthWithNoToc, fallback.maxLengthWithNoToc),
    themeGridColumns: numberOr(d.themeGridColumns, fallback.themeGridColumns),
    selectVibrator: boolOr(d.selectVibrator, fallback.selectVibrator),
    autoChangeSource: boolOr(d.autoChangeSource, fallback.autoChangeSource),
    autoSuggestDayNight: boolOr(d.autoSuggestDayNight, fallback.autoSuggestDayNight),
    readingAnchorEnabled: boolOr(d.readingAnchorEnabled, fallback.readingAnchorEnabled),
    readAloudDetachReminderEnabled: boolOr(d.readAloudDetachReminderEnabled, fallback.readAloudDetachReminderEnabled),
    selectText: boolOr(d.selectText, fallback.selectText),
    noAnimScrollPage: boolOr(d.noAnimScrollPage, fallback.noAnimScrollPage),
    optimizeRender: boolOr(d.optimizeRender, fallback.optimizeRender),
    disableReturnKey: boolOr(d.disableReturnKey, fallback.disableReturnKey),
    expandTextMenu: boolOr(d.expandTextMenu, fallback.expandTextMenu),
    showSelectMenuIcon: boolOr(d.showSelectMenuIcon, fallback.showSelectMenuIcon),
    textSelectMenuConfig: strOr(d.textSelectMenuConfig, fallback.textSelectMenuConfig),
    lastMarkingStyle: strOr(d.lastMarkingStyle, fallback.lastMarkingStyle),
    showReadTitleAddition: boolOr(d.showReadTitleAddition, fallback.showReadTitleAddition),
    autoReadSpeed: numberOr(d.autoReadSpeed, fallback.autoReadSpeed),
    systemTypefaces: numberOr(d.systemTypefaces, fallback.systemTypefaces),
    prevKeys: strOr(d.prevKeys, fallback.prevKeys),
    nextKeys: strOr(d.nextKeys, fallback.nextKeys),
    readUrlInBrowser: boolOr(d.readUrlInBrowser, fallback.readUrlInBrowser),
    shareLayout: boolOr(d.shareLayout, fallback.shareLayout),
    readBarStyleFollowPage: boolOr(d.readBarStyleFollowPage, fallback.readBarStyleFollowPage),
    readBarStyle: numberOr(d.readBarStyle, fallback.readBarStyle),
    fontFolder: strOr(d.fontFolder, fallback.fontFolder),
    readMenuColorMode: numberOr(d.readMenuColorMode, fallback.readMenuColorMode),
    titleBarIconStyle: numberOr(d.titleBarIconStyle, fallback.titleBarIconStyle),
    readMenuBottomCornerRadius: numberOr(d.readMenuBottomCornerRadius, fallback.readMenuBottomCornerRadius),
    readMenuFloatingBottomBar: boolOr(d.readMenuFloatingBottomBar, fallback.readMenuFloatingBottomBar),
    readMenuTopBarBlurMode: numberOr(d.readMenuTopBarBlurMode, fallback.readMenuTopBarBlurMode),
    readMenuBottomBarBlurMode: numberOr(d.readMenuBottomBarBlurMode, fallback.readMenuBottomBarBlurMode),
    readMenuTopBarLiquidGlassButtons: boolOr(d.readMenuTopBarLiquidGlassButtons, fallback.readMenuTopBarLiquidGlassButtons),
    readMenuTopBarMergeButtons: boolOr(d.readMenuTopBarMergeButtons, fallback.readMenuTopBarMergeButtons),
    readMenuTopBarTitleCapsule: boolOr(d.readMenuTopBarTitleCapsule, fallback.readMenuTopBarTitleCapsule),
    readMenuBottomBarLiquidGlassButtons: boolOr(d.readMenuBottomBarLiquidGlassButtons, fallback.readMenuBottomBarLiquidGlassButtons),
    readMenuFloatingIconLiquidGlass: boolOr(d.readMenuFloatingIconLiquidGlass, fallback.readMenuFloatingIconLiquidGlass),
    readMenuTopBarBlurStyle: numberOr(d.readMenuTopBarBlurStyle, fallback.readMenuTopBarBlurStyle),
    readMenuBottomBarBlurStyle: numberOr(d.readMenuBottomBarBlurStyle, fallback.readMenuBottomBarBlurStyle),
    readMenuBlurRadius: numberOr(d.readMenuBlurRadius, fallback.readMenuBlurRadius),
    readMenuBlurAlpha: numberOr(d.readMenuBlurAlpha, fallback.readMenuBlurAlpha),
    readMenuPaletteStyle: strOr(d.readMenuPaletteStyle, fallback.readMenuPaletteStyle),
    readMenuLensRadius: numberOr(d.readMenuLensRadius, fallback.readMenuLensRadius),
    readMenuBorderWidth: numberOr(d.readMenuBorderWidth, fallback.readMenuBorderWidth),
    readMenuCustomIcons: strOr(d.readMenuCustomIcons, fallback.readMenuCustomIcons),
    titleBarCustomIcons: strOr(d.titleBarCustomIcons, fallback.titleBarCustomIcons),
    titleBarIconPosition: numberOr(d.titleBarIconPosition, fallback.titleBarIconPosition),
    showTitleBarIcons: boolOr(d.showTitleBarIcons, fallback.showTitleBarIcons),
    chineseConverterType: numberOr(d.chineseConverterType, fallback.chineseConverterType),
    showMenuIcon: boolOr(d.showMenuIcon, fallback.showMenuIcon),
    titleBarCompact: boolOr(d.titleBarCompact, fallback.titleBarCompact),
    moreActionsConfig: strOr(d.moreActionsConfig, fallback.moreActionsConfig),
    readMenuBgColor: colorToLocal(d.readMenuBgColor, fallback.readMenuBgColor),
    readMenuBgColorNight: colorToLocal(d.readMenuBgColorNight, fallback.readMenuBgColorNight),
    readMenuContainerColor: colorToLocal(d.readMenuContainerColor, fallback.readMenuContainerColor),
    readMenuContainerColorNight: colorToLocal(d.readMenuContainerColorNight, fallback.readMenuContainerColorNight),
    readMenuAccentColor: colorToLocal(d.readMenuAccentColor, fallback.readMenuAccentColor),
    readMenuAccentColorNight: colorToLocal(d.readMenuAccentColorNight, fallback.readMenuAccentColorNight),
    readMenuTextColor: colorToLocal(d.readMenuTextColor, fallback.readMenuTextColor),
    readMenuTextColorNight: colorToLocal(d.readMenuTextColorNight, fallback.readMenuTextColorNight),
    readMenuBlurColor: colorToLocal(d.readMenuBlurColor, fallback.readMenuBlurColor),
    readMenuBlurColorNight: colorToLocal(d.readMenuBlurColorNight, fallback.readMenuBlurColorNight),
    readMenuBorderColor: colorToLocal(d.readMenuBorderColor, fallback.readMenuBorderColor),
    readMenuBorderColorNight: colorToLocal(d.readMenuBorderColorNight, fallback.readMenuBorderColorNight),
    // 9 个点击区动作：上游是 9 个独立 Int，本地是一个 9 元素中文标签数组。
    clickRegionActions: clickActionsToLocal(d, fallback.clickRegionActions),
    clickImageBehavior: strOr(d.clickImgWay, fallback.clickImageBehavior),
    progressBehavior: strOr(d.progressBarBehavior, fallback.progressBehavior),
    tocShowWordCount: boolOr(d.tocCountWords, fallback.tocShowWordCount),
    tocUseReplace: boolOr(d.tocUiUseReplace, fallback.tocUseReplace),
    // 上游 readMenuIcon* ↔ 本地 bottom*：同一组底部动作栏参数，本地改了更贴近控件的名字。
    bottomItemsPerRow: clampInt(numberOr(d.readMenuIconItemsPerRow, fallback.bottomItemsPerRow), 2, 8),
    bottomRowCount: clampInt(numberOr(d.readMenuIconRowCount, fallback.bottomRowCount), 1, 2),
    showBottomActionText: boolOr(d.readMenuIconShowText, fallback.showBottomActionText),
    bottomIconStyle: clampInt(numberOr(d.readMenuIconStyle, fallback.bottomIconStyle), 0, 2),
    // 上游 readStyleSelect 就是背景方案下标；本地另有 dayPaperIndex/nightPaperIndex 两个日/夜覆盖位，
    // 这里只写共用的 paperIndex，日夜覆盖位保留 fallback 现值（领域模型没有它们）。
    paperIndex: numberOr(d.readStyleSelect, fallback.paperIndex),
    animationSpeed: fallback.animationSpeed,
    applyHeaderStyle: fallback.applyHeaderStyle,
    backgroundStyles: copyReaderBackgroundStyles(fallback.backgroundStyles),
    bgAlpha: fallback.bgAlpha,
    bgStr: fallback.bgStr,
    bgStrNight: fallback.bgStrNight,
    bgType: fallback.bgType,
    bgTypeNight: fallback.bgTypeNight,
    bottomActions: copyBottomActionConfigs(fallback.bottomActions),
    customTipFooterLeft: fallback.customTipFooterLeft,
    customTipFooterMiddle: fallback.customTipFooterMiddle,
    customTipFooterRight: fallback.customTipFooterRight,
    customTipHeaderLeft: fallback.customTipHeaderLeft,
    customTipHeaderMiddle: fallback.customTipHeaderMiddle,
    customTipHeaderRight: fallback.customTipHeaderRight,
    darkStatusIcon: fallback.darkStatusIcon,
    darkStatusIconNight: fallback.darkStatusIconNight,
    dayPaperIndex: fallback.dayPaperIndex,
    dottedBase: fallback.dottedBase,
    dottedLine: fallback.dottedLine,
    dottedRatio: fallback.dottedRatio,
    eyeProtectionAutoNight: fallback.eyeProtectionAutoNight,
    eyeProtectionEnabled: fallback.eyeProtectionEnabled,
    eyeProtectionEndTime: fallback.eyeProtectionEndTime,
    eyeProtectionIntensity: fallback.eyeProtectionIntensity,
    eyeProtectionSchedule: fallback.eyeProtectionSchedule,
    eyeProtectionStartTime: fallback.eyeProtectionStartTime,
    floatingIcons: copyBottomActionConfigs(fallback.floatingIcons),
    fontSize: fallback.fontSize,
    footerFont: fallback.footerFont,
    footerFontSize: fallback.footerFontSize,
    footerMode: fallback.footerMode,
    headerFont: fallback.headerFont,
    headerFontSize: fallback.headerFontSize,
    headerMode: fallback.headerMode,
    letterSpacing: fallback.letterSpacing,
    lineSpacing: fallback.lineSpacing,
    nightPaperIndex: fallback.nightPaperIndex,
    paddingSettings: copyReaderPaddingSettings(fallback.paddingSettings),
    pageAnimation: fallback.pageAnimation,
    pageAnimationEInk: fallback.pageAnimationEInk,
    paragraphIndent: fallback.paragraphIndent,
    paragraphSpacing: fallback.paragraphSpacing,
    readerNightMode: fallback.readerNightMode,
    shadowDx: fallback.shadowDx,
    shadowDy: fallback.shadowDy,
    shadowRadius: fallback.shadowRadius,
    showFooterLine: fallback.showFooterLine,
    showHeaderLine: fallback.showHeaderLine,
    showQuickActions: fallback.showQuickActions,
    textAccentColor: fallback.textAccentColor,
    textAccentColorNight: fallback.textAccentColorNight,
    textBold: fallback.textBold,
    textColor: fallback.textColor,
    textColorNight: fallback.textColorNight,
    textFont: fallback.textFont,
    textItalic: fallback.textItalic,
    textShadow: fallback.textShadow,
    textShadowColor: fallback.textShadowColor,
    textShadowColorN: fallback.textShadowColorN,
    tipDividerColor: fallback.tipDividerColor,
    tipFooterColor: fallback.tipFooterColor,
    tipFooterColorNight: fallback.tipFooterColorNight,
    tipFooterLeft: fallback.tipFooterLeft,
    tipFooterMiddle: fallback.tipFooterMiddle,
    tipFooterRight: fallback.tipFooterRight,
    tipHeaderColor: fallback.tipHeaderColor,
    tipHeaderColorNight: fallback.tipHeaderColorNight,
    tipHeaderLeft: fallback.tipHeaderLeft,
    tipHeaderMiddle: fallback.tipHeaderMiddle,
    tipHeaderRight: fallback.tipHeaderRight,
    titleBold: fallback.titleBold,
    titleBottomSpacing: fallback.titleBottomSpacing,
    titleColor: fallback.titleColor,
    titleColorNight: fallback.titleColorNight,
    titleFont: fallback.titleFont,
    titleLineSpacingExtra: fallback.titleLineSpacingExtra,
    titleLineSpacingSub: fallback.titleLineSpacingSub,
    titleMode: fallback.titleMode,
    titleSegDistance: fallback.titleSegDistance,
    titleSegFlag: fallback.titleSegFlag,
    titleSegScaling: fallback.titleSegScaling,
    titleSegType: fallback.titleSegType,
    titleSize: fallback.titleSize,
    titleSizeRelative: fallback.titleSizeRelative,
    titleTopSpacing: fallback.titleTopSpacing,
    topActions: copyBottomActionConfigs(fallback.topActions),
    underline: fallback.underline,
    underlineColor: fallback.underlineColor,
    underlineColorNight: fallback.underlineColorNight,
    underlineExtend: fallback.underlineExtend,
    underlineHeight: fallback.underlineHeight,
    underlinePadding: fallback.underlinePadding,
    };
  }

  /** 本地快照 → 领域模型。 */
  private toDomain(l: ReaderSettingsSnapshot): ReadSettings {
    const download = appContainer().downloadCacheSettings.current();
    const preDownloadNum: number = download.preDownloadNum !== undefined ? download.preDownloadNum : 10;
    const preDownloadNumPrev: number = download.preDownloadNumPrev !== undefined ? download.preDownloadNumPrev : 0;
    return {
    screenOrientation: l.screenOrientation,
    keepLight: l.keepLight,
    hideStatusBar: l.hideStatusBar,
    hideNavigationBar: l.hideNavigationBar,
    paddingDisplayCutouts: l.paddingDisplayCutouts,
    titleBarMode: l.titleBarMode,
    menuAlpha: l.menuAlpha,
    readBodyToLh: l.readBodyToLh,
    defaultSourceChangeAll: l.defaultSourceChangeAll,
    textFullJustify: l.textFullJustify,
    textBottomJustify: l.textBottomJustify,
    adaptSpecialStyle: l.adaptSpecialStyle,
    useZhLayout: l.useZhLayout,
    showBrightnessView: l.showBrightnessView,
    brightnessVwPos: l.brightnessVwPos,
    readBrightness: l.readBrightness,
    brightnessAuto: l.brightnessAuto,
    useUnderline: l.useUnderline,
    readSliderMode: l.readSliderMode,
    doubleHorizontalPage: l.doubleHorizontalPage,
    mouseWheelPage: l.mouseWheelPage,
    volumeKeyPage: l.volumeKeyPage,
    volumeKeyPageOnPlay: l.volumeKeyPageOnPlay,
    keyPageOnLongPress: l.keyPageOnLongPress,
    swipeToAddBookmark: l.swipeToAddBookmark,
    bookmarkBadgeImage: l.bookmarkBadgeImage,
    bookmarkBadgeSize: l.bookmarkBadgeSize,
    pageTouchSlop: l.pageTouchSlop,
    sliderVibrator: l.sliderVibrator,
    useNewTocSheet: l.useNewTocSheet,
    maxLengthWithNoToc: l.maxLengthWithNoToc,
    themeGridColumns: l.themeGridColumns,
    selectVibrator: l.selectVibrator,
    autoChangeSource: l.autoChangeSource,
    autoSuggestDayNight: l.autoSuggestDayNight,
    readingAnchorEnabled: l.readingAnchorEnabled,
    readAloudDetachReminderEnabled: l.readAloudDetachReminderEnabled,
    selectText: l.selectText,
    noAnimScrollPage: l.noAnimScrollPage,
    optimizeRender: l.optimizeRender,
    disableReturnKey: l.disableReturnKey,
    expandTextMenu: l.expandTextMenu,
    showSelectMenuIcon: l.showSelectMenuIcon,
    textSelectMenuConfig: l.textSelectMenuConfig,
    lastMarkingStyle: l.lastMarkingStyle,
    showReadTitleAddition: l.showReadTitleAddition,
    autoReadSpeed: l.autoReadSpeed,
    systemTypefaces: l.systemTypefaces,
    prevKeys: l.prevKeys,
    nextKeys: l.nextKeys,
    readUrlInBrowser: l.readUrlInBrowser,
    shareLayout: l.shareLayout,
    readBarStyleFollowPage: l.readBarStyleFollowPage,
    readBarStyle: l.readBarStyle,
    fontFolder: l.fontFolder,
    readMenuColorMode: l.readMenuColorMode,
    titleBarIconStyle: l.titleBarIconStyle,
    readMenuBottomCornerRadius: l.readMenuBottomCornerRadius,
    readMenuFloatingBottomBar: l.readMenuFloatingBottomBar,
    readMenuTopBarBlurMode: l.readMenuTopBarBlurMode,
    readMenuBottomBarBlurMode: l.readMenuBottomBarBlurMode,
    readMenuTopBarLiquidGlassButtons: l.readMenuTopBarLiquidGlassButtons,
    readMenuTopBarMergeButtons: l.readMenuTopBarMergeButtons,
    readMenuTopBarTitleCapsule: l.readMenuTopBarTitleCapsule,
    readMenuBottomBarLiquidGlassButtons: l.readMenuBottomBarLiquidGlassButtons,
    readMenuFloatingIconLiquidGlass: l.readMenuFloatingIconLiquidGlass,
    readMenuTopBarBlurStyle: l.readMenuTopBarBlurStyle,
    readMenuBottomBarBlurStyle: l.readMenuBottomBarBlurStyle,
    readMenuBlurRadius: l.readMenuBlurRadius,
    readMenuBlurAlpha: l.readMenuBlurAlpha,
    readMenuPaletteStyle: l.readMenuPaletteStyle,
    readMenuLensRadius: l.readMenuLensRadius,
    readMenuBorderWidth: l.readMenuBorderWidth,
    readMenuCustomIcons: l.readMenuCustomIcons,
    titleBarCustomIcons: l.titleBarCustomIcons,
    titleBarIconPosition: l.titleBarIconPosition,
    showTitleBarIcons: l.showTitleBarIcons,
    chineseConverterType: l.chineseConverterType,
    showMenuIcon: l.showMenuIcon,
    titleBarCompact: l.titleBarCompact,
    moreActionsConfig: l.moreActionsConfig,
    readMenuBgColor: colorToAndroid(l.readMenuBgColor),
    readMenuBgColorNight: colorToAndroid(l.readMenuBgColorNight),
    readMenuContainerColor: colorToAndroid(l.readMenuContainerColor),
    readMenuContainerColorNight: colorToAndroid(l.readMenuContainerColorNight),
    readMenuAccentColor: colorToAndroid(l.readMenuAccentColor),
    readMenuAccentColorNight: colorToAndroid(l.readMenuAccentColorNight),
    readMenuTextColor: colorToAndroid(l.readMenuTextColor),
    readMenuTextColorNight: colorToAndroid(l.readMenuTextColorNight),
    readMenuBlurColor: colorToAndroid(l.readMenuBlurColor),
    readMenuBlurColorNight: colorToAndroid(l.readMenuBlurColorNight),
    readMenuBorderColor: colorToAndroid(l.readMenuBorderColor),
    readMenuBorderColorNight: colorToAndroid(l.readMenuBorderColorNight),
    // 9 个点击区动作：本地数组下标 → 上游 Int（越界一律 NONE = -1）。
    clickActionTL: clickActionAt(l.clickRegionActions, 0),
    clickActionTC: clickActionAt(l.clickRegionActions, 1),
    clickActionTR: clickActionAt(l.clickRegionActions, 2),
    clickActionML: clickActionAt(l.clickRegionActions, 3),
    clickActionMC: clickActionAt(l.clickRegionActions, 4),
    clickActionMR: clickActionAt(l.clickRegionActions, 5),
    clickActionBL: clickActionAt(l.clickRegionActions, 6),
    clickActionBC: clickActionAt(l.clickRegionActions, 7),
    clickActionBR: clickActionAt(l.clickRegionActions, 8),
    clickImgWay: l.clickImageBehavior,
    progressBarBehavior: l.progressBehavior,
    tocCountWords: l.tocShowWordCount,
    tocUiUseReplace: l.tocUseReplace,
    readMenuIconItemsPerRow: l.bottomItemsPerRow,
    readMenuIconRowCount: l.bottomRowCount,
    readMenuIconShowText: l.showBottomActionText,
    readMenuIconStyle: l.bottomIconStyle,
    readStyleSelect: l.paperIndex,
    // 上游 comicStyleSelect 默认回落 readStyleSelect（ReadSettingsRepository.kt:433），
    // 本地没有独立的漫画样式字段，写回时按同一口径取 paperIndex。
    comicStyleSelect: l.paperIndex,
    // 预下载条数不在 ReaderSettingsSnapshot 里，而在 DownloadCacheSettings 仓储（同一个 preferences 库、同名键）。
    preDownloadNum: preDownloadNum,
    preDownloadNumPrev: preDownloadNumPrev,
    };
  }
}
