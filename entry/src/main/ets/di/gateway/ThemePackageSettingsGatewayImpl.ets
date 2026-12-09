/**
 * 主题包设置网关实现。
 *
 * 对齐上游 `app/src/main/java/io/legado/app/data/repository/ThemePackageSettingsRepository.kt`：
 * - `exportCurrent()` 同步读全量设置，拼出 `ThemeExportData`（116 字段）；
 * - `applyAndAwait(data)` 一次性写回。
 *
 * 与上游的**结构性差异**（必须知道，否则会写错）：
 *
 * 1. 上游所有字段都在同一份 `AppConfigStore.preferences` 里，所以它一个 `putAllAndAwait` 就写完了；
 *    本地按域拆成五个仓储，必须分派写入：
 *    - `data/ThemeSettingsRepository`（主，78 字段，含 `customTheme` 单键 JSON）；
 *    - `data/AppShellSettingsRepository`（只有 `composeEngine` 一项在本表里有独立来源）；
 *    - `data/BookshelfLayoutRepository`（`enableCustomTagColors` / `customTagColorsJson` /
 *      `bookshelfCardColor` / `bookshelfCardColorDark` 四项）；
 *    - `data/CoverSettingsRepository`（封面九项 + 两个默认封面路径 + 方向）；
 *    - `data/CoverAlbumRepository`（`selectedCoverAlbumId`，走 `setSelection`，不进 preferences）。
 *
 * 2. 上游 `ThemeExportData` 里 `selectedCoverAlbumId` 与 `assets` 都**不在** `toPreferenceValues()` 里：
 *    `selectedCoverAlbumId` 由 `ThemePackageManager` 另填、另存；`assets` 由调用方（本地是
 *    `pages/Index.ets` 的 `applyThemePackageAssets`）单独处理。本实现照此口径：
 *    `exportCurrent()` 只带出 `selectedCoverAlbumId`，`assets` 恒为 `undefined`；
 *    `applyAndAwait()` 只写 `selectedCoverAlbumId`，**不碰 `assets`**。
 *
 * 3. `bookInfoBackgroundBlur` 是上游的旧单键，本地没有对应物（本地只有拆开后的
 *    `bookInfoNetworkCoverBackground` / `bookInfoDefaultCoverBackground`）。导出时：两者相等才把这个
 *    值同时作为 `bookInfoBackgroundBlur` 带出，不相等就留 `undefined`（= 未设置）；导入时它只作为
 *    两个新键缺失时的回落，与上游 `?: bookInfoBackgroundBlur` 的回落语义一致。
 *
 * 颜色口径：上游是 Android ARGB Int（0 = 未设置），本地是 `'#RRGGBB'` 串（空串 = 未设置）。
 * 互转统一用 `data/ThemePackageRepository` 的 `colorToArgbInt` / `colorFromArgbInt` 这一对——
 * 它们严格做到 0 ↔ 空串；**不能用 `data/CoverSettingsRepository` 那对**，那边 0 会变成 `'#000000'`。
 */

import { common } from '@kit.AbilityKit';
import { ThemeExportData } from '../../domain/model/settings/ThemeExportData';
import { ThemePackageSettingsGateway } from '../../domain/gateway/ThemePackageSettingsGateway';
import {
  ThemeSnapshot,
  ThemeSettingsRepository,
  BOOK_INFO_BACKGROUND_ON,
  normalizeBookInfoBackground,
  normalizeFontScale,
  normalizeOpacityPercent
} from '../../data/repository/ThemeSettingsRepository';
import {
  CustomThemeColorSet,
  CustomThemeSnapshot
} from '../../data/model/CustomThemeColors';
import { colorToArgbInt, colorFromArgbInt } from '../../data/repository/ThemePackageRepository';
import { CoverSettings, CoverSettingsRepository } from '../../data/repository/CoverSettingsRepository';
import { BookshelfLayoutSettings } from '../../model/BookshelfLayout';
import { AppShellSettings } from '../../domain/model/settings/AppShellSettings';
import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';
import { paletteIndexToAppTheme, appThemeToPaletteIndex } from './ThemeSettingsGatewayImpl';

/** 领域侧字段全可选、本地全必填，统一用这三个兜底。 */
function numberOr(value: number | undefined, fallback: number): number {
  return value === undefined ? fallback : value;
}

function booleanOr(value: boolean | undefined, fallback: boolean): boolean {
  return value === undefined ? fallback : value;
}

function stringOr(value: string | undefined, fallback: string): string {
  return value === undefined ? fallback : value;
}

/** 空串在主题包里等价于上游的 `null`（未设置）。 */
function stringOrUndefined(value: string): string | undefined {
  return value.length > 0 ? value : undefined;
}

export class ThemePackageSettingsGatewayImpl implements ThemePackageSettingsGateway {
  /** 同步导出当前全量设置，逐字段对齐上游 `exportCurrent()`。 */
  exportCurrent(): ThemeExportData {
    const theme: ThemeSnapshot = appContainer().themeSettings.currentSettings();
    const custom: CustomThemeSnapshot = theme.customTheme;
    const day: CustomThemeColorSet = custom.day;
    const night: CustomThemeColorSet = custom.night;
    const shell: AppShellSettings = appContainer().appShellSettings.current();
    const layout: BookshelfLayoutSettings = appContainer().bookshelfLayout.get();
    const cover: CoverSettings = appContainer().coverSettings.get();

    // 旧单键只在两个新键一致时才有意义，见文件头第 3 条。
    const bookInfoBlur: string | undefined =
      theme.bookInfoNetworkCoverBackground === theme.bookInfoDefaultCoverBackground
        ? theme.bookInfoNetworkCoverBackground : undefined;

    return {
      appTheme: paletteIndexToAppTheme(theme.paletteIndex),
      themeMode: theme.themeMode,
      isPureBlack: theme.pureBlack,
      composeEngine: stringOr(shell.composeEngine, 'material'),
      paletteStyle: custom.paletteStyle,
      materialVersion: custom.materialVersion,
      customMode: theme.customMode,
      customContrast: custom.customContrast,
      // 本地存的是 ThemeSnapshot.launcherIconId（`pages/Index.ets` 的 saveThemeSettings 写这里）；
      // 上游同一个 PreferKey.launcherIcon 默认 "ic_launcher"。
      launcherIcon: theme.launcherIconId.length > 0 ? theme.launcherIconId : 'ic_launcher',
      isPredictiveBackEnabled: theme.predictiveBack,
      fontScale: theme.fontScale,
      enableDeepPersonalization: custom.enableDeepPersonalization,
      cPrimary: colorToArgbInt(custom.seedColorDay),
      cNPrimary: colorToArgbInt(custom.seedColorNight),
      themeColor: colorToArgbInt(day.primary),
      secondaryThemeColor: colorToArgbInt(day.secondary),
      primaryTextColor: colorToArgbInt(day.primaryText),
      secondaryTextColor: colorToArgbInt(day.secondaryText),
      themeBackgroundColor: colorToArgbInt(day.background),
      labelContainerColor: colorToArgbInt(day.labelContainer),
      themeColorNight: colorToArgbInt(night.primary),
      secondaryThemeColorNight: colorToArgbInt(night.secondary),
      primaryTextColorNight: colorToArgbInt(night.primaryText),
      secondaryTextColorNight: colorToArgbInt(night.secondaryText),
      themeBackgroundColorNight: colorToArgbInt(night.background),
      labelContainerColorNight: colorToArgbInt(night.labelContainer),
      bookInfoInputColor: theme.bookInfoInputColor,
      bookInfoFollowCoverColor: theme.bookInfoFollowCoverColor,
      bookInfoBackgroundBlur: bookInfoBlur,
      bookInfoNetworkCoverBackground: stringOrUndefined(theme.bookInfoNetworkCoverBackground),
      bookInfoDefaultCoverBackground: stringOrUndefined(theme.bookInfoDefaultCoverBackground),
      bookInfoAuthorSearchFallback: theme.bookInfoAuthorSearchFallback,
      containerOpacity: theme.containerOpacity,
      overrideBaseCardCornerRadius: theme.overrideBaseCardCornerRadius,
      baseCardCornerRadius: theme.baseCardCornerRadius,
      overrideBaseCardBorder: theme.overrideBaseCardBorder,
      baseCardBorderWidth: theme.baseCardBorderWidth,
      baseCardBorderColor: colorToArgbInt(theme.baseCardBorderColorDay),
      baseCardBorderColorNight: colorToArgbInt(theme.baseCardBorderColorNight),
      disableSplicedColumnGroupCornerRadius: theme.disableSplicedColumnGroupCornerRadius,
      enableItemDivider: theme.enableItemDivider,
      itemDividerWidth: theme.itemDividerWidth,
      itemDividerLength: theme.itemDividerLength,
      itemDividerColor: colorToArgbInt(theme.itemDividerColor),
      enableBlur: theme.enableBlur,
      enableProgressiveBlur: theme.enableProgressiveBlur,
      topBarBlurRadius: theme.topBarBlurRadius,
      bottomBarBlurRadius: theme.bottomBarBlurRadius,
      topBarBlurAlpha: theme.topBarBlurAlpha,
      bottomBarBlurAlpha: theme.bottomBarBlurAlpha,
      bottomBarLensRadius: theme.bottomBarLensRadius,
      topBarOpacity: theme.topBarOpacity,
      bottomBarOpacity: theme.bottomBarOpacity,
      enableCustomTagColors: layout.enableCustomTagColors,
      customTagColorsJson: stringOrUndefined(layout.customTagColorsJson),
      bookshelfCardColor: layout.bookshelfCardColor,
      bookshelfCardColorDark: layout.bookshelfCardColorDark,
      showHome: theme.showHome,
      showDiscovery: theme.showDiscovery,
      showRss: theme.showRss,
      showStatusBar: theme.showStatusBar,
      swipeAnimation: theme.swipeAnimation,
      showBottomView: theme.showBottomView,
      useFloatingBottomBar: theme.useFloatingBottomBar,
      useFloatingBottomBarLiquidGlass: theme.useFloatingBottomBarLiquidGlass,
      tabletInterface: theme.tabletInterface,
      labelVisibilityMode: theme.labelVisibilityMode,
      defaultHomePage: theme.defaultHomePage,
      mainNavigationOrder: theme.mainNavigationOrder,
      navIconHome: theme.navIconHome,
      navIconBookshelf: theme.navIconBookshelf,
      navIconExplore: theme.navIconExplore,
      navIconRss: theme.navIconRss,
      navIconMy: theme.navIconMy,
      navIconHomeSelected: theme.navIconHomeSelected,
      navIconBookshelfSelected: theme.navIconBookshelfSelected,
      navIconExploreSelected: theme.navIconExploreSelected,
      navIconRssSelected: theme.navIconRssSelected,
      navIconMySelected: theme.navIconMySelected,
      useMiuixMonet: theme.useMiuixMonet,
      useFlexibleTopAppBar: theme.useFlexibleTopAppBar,
      topBarButtonStyle: theme.topBarButtonStyle,
      mergeTopBarActions: theme.mergeTopBarActions,
      // 本地键名与上游错位：上游 bgImage / bgImageN / bgImageBlurring / bgImageNBlurring。
      bgImageLight: stringOrUndefined(theme.backgroundImage),
      bgImageDark: stringOrUndefined(theme.backgroundImageNight),
      bgImageBlurring: theme.backgroundImageBlurring,
      bgImageNBlurring: theme.backgroundImageNightBlurring,
      largeContainerBackgroundImageLight: stringOrUndefined(theme.largeContainerBackgroundImageLight),
      largeContainerBackgroundImageDark: stringOrUndefined(theme.largeContainerBackgroundImageDark),
      itemBackgroundImageLight: stringOrUndefined(theme.itemBackgroundImageLight),
      itemBackgroundImageDark: stringOrUndefined(theme.itemBackgroundImageDark),
      enableContainerBackgroundImage: theme.enableContainerBackgroundImage,
      appColumnBackgroundOpacity: theme.appColumnBackgroundOpacity,
      glassCardBackgroundOpacity: theme.glassCardBackgroundOpacity,
      appFontPath: stringOrUndefined(theme.appFontPath),
      selectedCoverAlbumId: stringOrUndefined(appContainer().coverAlbum.getSelection()),
      coverLoadOnlyWifi: cover.loadOnlyOnWifi,
      coverUseDefault: cover.useDefaultCover,
      coverShowShadow: cover.showShadow,
      coverShowStroke: cover.showStroke,
      coverDefaultColor: cover.useDefaultColor,
      coverDefaultImage: cover.defaultCover,
      coverTextColor: colorToArgbInt(cover.textColor),
      coverShadowColor: colorToArgbInt(cover.shadowColor),
      coverShowName: cover.showName,
      coverShowAuthor: cover.showAuthor,
      coverDefaultImageDark: cover.defaultCoverDark,
      coverTextColorN: colorToArgbInt(cover.textColorDark),
      coverShadowColorN: colorToArgbInt(cover.shadowColorDark),
      coverShowNameN: cover.showNameDark,
      coverShowAuthorN: cover.showAuthorDark,
      coverInfoOrientation: cover.infoOrientation,
      assets: undefined
    };
  }

  /**
   * 一次性写回全量设置。
   *
   * 顺序：主题快照 → 壳层引擎 → 书架布局四项 → 封面设置 → 封面相册选中项。
   * 每一步都用「`load()` 取全量快照 → 就地改本次涉及的字段 → 整份保存」的写法，
   * 而不是手抄字面量：手抄会在仓储加字段时漏拷，漏拷的字段被 save() 按默认值写回，等于静默丢设置。
   */
  async applyAndAwait(data: ThemeExportData): Promise<void> {
    const context: common.Context = appContext();
    await this.applyThemeSnapshot(context, data);
    await this.applyShellSettings(context, data);
    await this.applyBookshelfLayout(context, data);
    await this.applyCoverSettings(context, data);
    const albumId: string | undefined = data.selectedCoverAlbumId;
    if (albumId !== undefined) {
      await appContainer().coverAlbum.setSelection(context, albumId);
    }
  }

  private async applyThemeSnapshot(context: common.Context, data: ThemeExportData): Promise<void> {
    const repository: ThemeSettingsRepository = appContainer().themeSettings;
    const next: ThemeSnapshot = await repository.load(context);

    next.themeMode = stringOr(data.themeMode, next.themeMode);
    next.paletteIndex = data.appTheme === undefined
      ? next.paletteIndex : appThemeToPaletteIndex(data.appTheme);
    next.pureBlack = booleanOr(data.isPureBlack, next.pureBlack);
    next.customMode = stringOr(data.customMode, next.customMode);
    next.launcherIconId = stringOr(data.launcherIcon, next.launcherIconId);
    next.predictiveBack = booleanOr(data.isPredictiveBackEnabled, next.predictiveBack);
    next.fontScale = data.fontScale === undefined
      ? next.fontScale : normalizeFontScale(data.fontScale);

    // customTheme 是本地把上游 16 个平铺键压成的单个 JSON 单键，逐项拆开写。
    const custom: CustomThemeSnapshot = next.customTheme;
    custom.paletteStyle = stringOr(data.paletteStyle, custom.paletteStyle);
    custom.materialVersion = stringOr(data.materialVersion, custom.materialVersion);
    custom.customContrast = stringOr(data.customContrast, custom.customContrast);
    custom.enableDeepPersonalization =
      booleanOr(data.enableDeepPersonalization, custom.enableDeepPersonalization);
    if (data.cPrimary !== undefined) {
      custom.seedColorDay = colorFromArgbInt(data.cPrimary);
    }
    if (data.cNPrimary !== undefined) {
      custom.seedColorNight = colorFromArgbInt(data.cNPrimary);
    }
    this.applyColorSet(custom.day, data.themeColor, data.secondaryThemeColor,
      data.primaryTextColor, data.secondaryTextColor,
      data.themeBackgroundColor, data.labelContainerColor);
    this.applyColorSet(custom.night, data.themeColorNight, data.secondaryThemeColorNight,
      data.primaryTextColorNight, data.secondaryTextColorNight,
      data.themeBackgroundColorNight, data.labelContainerColorNight);

    next.bookInfoInputColor = numberOr(data.bookInfoInputColor, next.bookInfoInputColor);
    next.bookInfoFollowCoverColor =
      booleanOr(data.bookInfoFollowCoverColor, next.bookInfoFollowCoverColor);
    // 旧单键只作回落：两个新键都没给时才用它，与上游 `?: bookInfoBackgroundBlur` 同语义。
    const blurFallback: string = normalizeBookInfoBackground(
      stringOr(data.bookInfoBackgroundBlur, BOOK_INFO_BACKGROUND_ON));
    next.bookInfoNetworkCoverBackground = data.bookInfoNetworkCoverBackground === undefined
      ? (data.bookInfoBackgroundBlur === undefined
        ? next.bookInfoNetworkCoverBackground : blurFallback)
      : normalizeBookInfoBackground(data.bookInfoNetworkCoverBackground);
    next.bookInfoDefaultCoverBackground = data.bookInfoDefaultCoverBackground === undefined
      ? (data.bookInfoBackgroundBlur === undefined
        ? next.bookInfoDefaultCoverBackground : blurFallback)
      : normalizeBookInfoBackground(data.bookInfoDefaultCoverBackground);
    next.bookInfoAuthorSearchFallback =
      booleanOr(data.bookInfoAuthorSearchFallback, next.bookInfoAuthorSearchFallback);

    next.containerOpacity = data.containerOpacity === undefined
      ? next.containerOpacity : normalizeOpacityPercent(data.containerOpacity);
    next.overrideBaseCardCornerRadius =
      booleanOr(data.overrideBaseCardCornerRadius, next.overrideBaseCardCornerRadius);
    next.baseCardCornerRadius = numberOr(data.baseCardCornerRadius, next.baseCardCornerRadius);
    next.overrideBaseCardBorder = booleanOr(data.overrideBaseCardBorder, next.overrideBaseCardBorder);
    next.baseCardBorderWidth = numberOr(data.baseCardBorderWidth, next.baseCardBorderWidth);
    if (data.baseCardBorderColor !== undefined) {
      next.baseCardBorderColorDay = colorFromArgbInt(data.baseCardBorderColor);
    }
    if (data.baseCardBorderColorNight !== undefined) {
      next.baseCardBorderColorNight = colorFromArgbInt(data.baseCardBorderColorNight);
    }
    next.disableSplicedColumnGroupCornerRadius = booleanOr(
      data.disableSplicedColumnGroupCornerRadius, next.disableSplicedColumnGroupCornerRadius);

    next.enableItemDivider = booleanOr(data.enableItemDivider, next.enableItemDivider);
    next.itemDividerWidth = numberOr(data.itemDividerWidth, next.itemDividerWidth);
    next.itemDividerLength = numberOr(data.itemDividerLength, next.itemDividerLength);
    if (data.itemDividerColor !== undefined) {
      next.itemDividerColor = colorFromArgbInt(data.itemDividerColor);
    }

    next.enableBlur = booleanOr(data.enableBlur, next.enableBlur);
    next.enableProgressiveBlur = booleanOr(data.enableProgressiveBlur, next.enableProgressiveBlur);
    next.topBarBlurRadius = numberOr(data.topBarBlurRadius, next.topBarBlurRadius);
    next.bottomBarBlurRadius = numberOr(data.bottomBarBlurRadius, next.bottomBarBlurRadius);
    next.topBarBlurAlpha = numberOr(data.topBarBlurAlpha, next.topBarBlurAlpha);
    next.bottomBarBlurAlpha = numberOr(data.bottomBarBlurAlpha, next.bottomBarBlurAlpha);
    next.bottomBarLensRadius = numberOr(data.bottomBarLensRadius, next.bottomBarLensRadius);
    next.topBarOpacity = data.topBarOpacity === undefined
      ? next.topBarOpacity : normalizeOpacityPercent(data.topBarOpacity);
    next.bottomBarOpacity = data.bottomBarOpacity === undefined
      ? next.bottomBarOpacity : normalizeOpacityPercent(data.bottomBarOpacity);

    next.showHome = booleanOr(data.showHome, next.showHome);
    next.showDiscovery = booleanOr(data.showDiscovery, next.showDiscovery);
    next.showRss = booleanOr(data.showRss, next.showRss);
    next.showStatusBar = booleanOr(data.showStatusBar, next.showStatusBar);
    next.swipeAnimation = booleanOr(data.swipeAnimation, next.swipeAnimation);
    next.showBottomView = booleanOr(data.showBottomView, next.showBottomView);
    next.useFloatingBottomBar =
      booleanOr(data.useFloatingBottomBar, next.useFloatingBottomBar);
    next.useFloatingBottomBarLiquidGlass = booleanOr(
      data.useFloatingBottomBarLiquidGlass, next.useFloatingBottomBarLiquidGlass);
    next.tabletInterface = stringOr(data.tabletInterface, next.tabletInterface);
    next.labelVisibilityMode = stringOr(data.labelVisibilityMode, next.labelVisibilityMode);
    next.defaultHomePage = stringOr(data.defaultHomePage, next.defaultHomePage);
    next.mainNavigationOrder = stringOr(data.mainNavigationOrder, next.mainNavigationOrder);
    next.navIconHome = stringOr(data.navIconHome, next.navIconHome);
    next.navIconBookshelf = stringOr(data.navIconBookshelf, next.navIconBookshelf);
    next.navIconExplore = stringOr(data.navIconExplore, next.navIconExplore);
    next.navIconRss = stringOr(data.navIconRss, next.navIconRss);
    next.navIconMy = stringOr(data.navIconMy, next.navIconMy);
    next.navIconHomeSelected = stringOr(data.navIconHomeSelected, next.navIconHomeSelected);
    next.navIconBookshelfSelected =
      stringOr(data.navIconBookshelfSelected, next.navIconBookshelfSelected);
    next.navIconExploreSelected =
      stringOr(data.navIconExploreSelected, next.navIconExploreSelected);
    next.navIconRssSelected = stringOr(data.navIconRssSelected, next.navIconRssSelected);
    next.navIconMySelected = stringOr(data.navIconMySelected, next.navIconMySelected);

    next.useMiuixMonet = booleanOr(data.useMiuixMonet, next.useMiuixMonet);
    next.useFlexibleTopAppBar = booleanOr(data.useFlexibleTopAppBar, next.useFlexibleTopAppBar);
    next.topBarButtonStyle = stringOr(data.topBarButtonStyle, next.topBarButtonStyle);
    next.mergeTopBarActions = booleanOr(data.mergeTopBarActions, next.mergeTopBarActions);

    // 上游 bgImage / bgImageN 是「null 表示没设」，本地是空串，直接照字面写。
    next.backgroundImage = stringOr(data.bgImageLight, next.backgroundImage);
    next.backgroundImageNight = stringOr(data.bgImageDark, next.backgroundImageNight);
    next.backgroundImageBlurring = numberOr(data.bgImageBlurring, next.backgroundImageBlurring);
    next.backgroundImageNightBlurring =
      numberOr(data.bgImageNBlurring, next.backgroundImageNightBlurring);
    next.largeContainerBackgroundImageLight = stringOr(
      data.largeContainerBackgroundImageLight, next.largeContainerBackgroundImageLight);
    next.largeContainerBackgroundImageDark = stringOr(
      data.largeContainerBackgroundImageDark, next.largeContainerBackgroundImageDark);
    next.itemBackgroundImageLight = stringOr(
      data.itemBackgroundImageLight, next.itemBackgroundImageLight);
    next.itemBackgroundImageDark = stringOr(
      data.itemBackgroundImageDark, next.itemBackgroundImageDark);
    next.enableContainerBackgroundImage =
      booleanOr(data.enableContainerBackgroundImage, next.enableContainerBackgroundImage);
    next.appColumnBackgroundOpacity = data.appColumnBackgroundOpacity === undefined
      ? next.appColumnBackgroundOpacity : normalizeOpacityPercent(data.appColumnBackgroundOpacity);
    next.glassCardBackgroundOpacity = data.glassCardBackgroundOpacity === undefined
      ? next.glassCardBackgroundOpacity : normalizeOpacityPercent(data.glassCardBackgroundOpacity);
    next.appFontPath = stringOr(data.appFontPath, next.appFontPath);

    await repository.save(context, next);
  }

  /** 六个色位一次写；`undefined` 表示这一项不在包里，保持本地现值。 */
  private applyColorSet(
    target: CustomThemeColorSet,
    primary: number | undefined,
    secondary: number | undefined,
    primaryText: number | undefined,
    secondaryText: number | undefined,
    background: number | undefined,
    labelContainer: number | undefined
  ): void {
    if (primary !== undefined) { target.primary = colorFromArgbInt(primary); }
    if (secondary !== undefined) { target.secondary = colorFromArgbInt(secondary); }
    if (primaryText !== undefined) { target.primaryText = colorFromArgbInt(primaryText); }
    if (secondaryText !== undefined) { target.secondaryText = colorFromArgbInt(secondaryText); }
    if (background !== undefined) { target.background = colorFromArgbInt(background); }
    if (labelContainer !== undefined) { target.labelContainer = colorFromArgbInt(labelContainer); }
  }

  /** `composeEngine` 是 `ThemeExportData` 里唯一落在 `AppShellSettings` 的字段。 */
  private async applyShellSettings(context: common.Context, data: ThemeExportData): Promise<void> {
    const composeEngine: string | undefined = data.composeEngine;
    if (composeEngine === undefined) {
      return;
    }
    await appContainer().appShellSettings.update(context, (value: AppShellSettings) => {
      const next: AppShellSettings = value;
      next.composeEngine = composeEngine;
      return next;
    });
  }

  /** 自定义标签色与书架卡片底色四项在 `data/BookshelfLayoutRepository`。 */
  private async applyBookshelfLayout(context: common.Context, data: ThemeExportData): Promise<void> {
    const repository = appContainer().bookshelfLayout;
    const next: BookshelfLayoutSettings = repository.get();
    let changed: boolean = false;

    if (data.enableCustomTagColors !== undefined
      && data.enableCustomTagColors !== next.enableCustomTagColors) {
      next.enableCustomTagColors = data.enableCustomTagColors;
      changed = true;
    }
    if (data.customTagColorsJson !== undefined
      && data.customTagColorsJson !== next.customTagColorsJson) {
      next.customTagColorsJson = data.customTagColorsJson;
      changed = true;
    }
    if (data.bookshelfCardColor !== undefined
      && data.bookshelfCardColor !== next.bookshelfCardColor) {
      next.bookshelfCardColor = data.bookshelfCardColor;
      changed = true;
    }
    if (data.bookshelfCardColorDark !== undefined
      && data.bookshelfCardColorDark !== next.bookshelfCardColorDark) {
      next.bookshelfCardColorDark = data.bookshelfCardColorDark;
      changed = true;
    }
    if (changed) {
      await repository.save(context, next);
    }
  }

  /** 封面 15 项在 `data/CoverSettingsRepository`；颜色走 ARGB Int ↔ `#RRGGBB` 严格互转。 */
  private async applyCoverSettings(context: common.Context, data: ThemeExportData): Promise<void> {
    const repository: CoverSettingsRepository = appContainer().coverSettings;
    const next: CoverSettings = repository.get();

    next.loadOnlyOnWifi = booleanOr(data.coverLoadOnlyWifi, next.loadOnlyOnWifi);
    next.useDefaultCover = booleanOr(data.coverUseDefault, next.useDefaultCover);
    next.showShadow = booleanOr(data.coverShowShadow, next.showShadow);
    next.showStroke = booleanOr(data.coverShowStroke, next.showStroke);
    next.useDefaultColor = booleanOr(data.coverDefaultColor, next.useDefaultColor);
    next.defaultCover = stringOr(data.coverDefaultImage, next.defaultCover);
    next.defaultCoverDark = stringOr(data.coverDefaultImageDark, next.defaultCoverDark);
    next.showName = booleanOr(data.coverShowName, next.showName);
    next.showAuthor = booleanOr(data.coverShowAuthor, next.showAuthor);
    next.showNameDark = booleanOr(data.coverShowNameN, next.showNameDark);
    next.showAuthorDark = booleanOr(data.coverShowAuthorN, next.showAuthorDark);
    next.infoOrientation = stringOr(data.coverInfoOrientation, next.infoOrientation);
    if (data.coverTextColor !== undefined) {
      next.textColor = colorFromArgbInt(data.coverTextColor);
    }
    if (data.coverShadowColor !== undefined) {
      next.shadowColor = colorFromArgbInt(data.coverShadowColor);
    }
    if (data.coverTextColorN !== undefined) {
      next.textColorDark = colorFromArgbInt(data.coverTextColorN);
    }
    if (data.coverShadowColorN !== undefined) {
      next.shadowColorDark = colorFromArgbInt(data.coverShadowColorN);
    }

    await repository.save(context, next);
  }
}
