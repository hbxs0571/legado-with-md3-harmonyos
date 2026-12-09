/**
 * 主题设置网关实现。
 *
 * 上游 `data/repository/FeatureSettingsRepositories.kt` 的 `ThemeSettingsRepository`（`toThemeSettings` /
 * `toGatewayPrefMap` 两张 60 键表）逐条映射到本地的 `data/ThemeSettingsRepository`。
 *
 * 三处跨仓储字段（上游都在这同一份 preferences 里，本地按域拆开了，读的时候要跨仓储取）：
 * - 护眼六项（`eyeProtection*` / `colorTemperature`）：本地在 `data/ReaderSettingsRepository`，
 *   其中 `colorTemperature` 本地叫 `eyeProtectionIntensity`；
 * - 自定义标签色两项（`enableCustomTagColors` / `customTagColorsJson`）：本地在 `data/BookshelfLayoutRepository`；
 * - `showRefactorTip`：本地在 `data/ThemeRefactorTipStore`（`LocalPreferencesKeys.SHOW_THEME_REFACTOR_TIP`）。
 *
 * 颜色口径：上游是 Android ARGB Int，0 表示未设置；本地是 `'#RRGGBB'` 字符串，空串表示未设置。
 * 互转用 `data/CoverSettingsRepository` 的两个函数，但 0 ↔ 空串必须单独特判——
 * 把 0 交给 `androidIntToCoverColor` 会得到 `'#000000'`，语义会从「未设置」变成「显式纯黑」。
 */

import { common } from '@kit.AbilityKit';
import { ThemeSettings } from '../../domain/model/settings/ThemeSettings';
import { ThemeSettingsGateway } from '../../domain/gateway/ThemeSettingsGateway';
import {
  ThemeSnapshot,
  ThemeSettingsRepository,
  parseCustomThemeSnapshot
} from '../../data/repository/ThemeSettingsRepository';
import {
  CustomThemeColorSet,
  CustomThemeSnapshot,
  defaultCustomThemeSnapshot
} from '../../data/model/CustomThemeColors';
import { androidIntToCoverColor, coverColorToAndroidInt } from '../../data/repository/CoverSettingsRepository';
import { ReaderSettingsRepository } from '../../data/repository/ReaderSettingsRepository';
import { BookshelfLayoutRepository } from '../../data/repository/BookshelfLayoutRepository';
import { ThemeRefactorTipStore } from '../../data/repository/ThemeRefactorTipStore';
import { THEME_PALETTE_MAX, THEME_PALETTE_MIN } from '../../data/model/ThemePalette';
import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';

/**
 * 调色板序号与上游 `appTheme`（`"0".."13"` 字符串）互转。非法值回落到 0。
 *
 * 导出给 `ThemePackageSettingsGatewayImpl` 复用：主题包导出/导入的 `appTheme` 字段
 * 与主题设置网关是同一份口径，两处各写一份必然漂移。
 */
export function paletteIndexToAppTheme(index: number): string {
  if (!Number.isFinite(index)) {
    return '0';
  }
  const clamped = Math.max(THEME_PALETTE_MIN, Math.min(THEME_PALETTE_MAX, Math.round(index)));
  return `${clamped}`;
}

export function appThemeToPaletteIndex(value: string | undefined): number {
  if (value === undefined) {
    return 0;
  }
  const parsed = Number.parseInt(value, 10);
  if (isNaN(parsed)) {
    return 0;
  }
  return Math.max(THEME_PALETTE_MIN, Math.min(THEME_PALETTE_MAX, parsed));
}

/** 本地 `'#RRGGBB'` / `''` → 上游 ARGB Int（`''` 是「未设置」，对应 0）。 */
function colorToAndroid(value: string): number {
  if (value.length === 0) {
    return 0;
  }
  return coverColorToAndroidInt(value);
}

/** 上游 ARGB Int → 本地 `'#RRGGBB'`（0 是「未设置」，对应空串）。 */
function colorToLocal(value: number | undefined): string {
  if (value === undefined || value === 0) {
    return '';
  }
  return androidIntToCoverColor(value);
}

function numberOr(value: number | undefined, fallback: number): number {
  return value !== undefined && Number.isFinite(value) ? value : fallback;
}

function booleanOr(value: boolean | undefined, fallback: boolean): boolean {
  return value !== undefined ? value : fallback;
}

function stringOr(value: string | undefined, fallback: string): string {
  return value !== undefined ? value : fallback;
}

function copyColorSet(source: CustomThemeColorSet): CustomThemeColorSet {
  return {
    primary: source.primary,
    secondary: source.secondary,
    primaryText: source.primaryText,
    secondaryText: source.secondaryText,
    background: source.background,
    labelContainer: source.labelContainer
  };
}

function copyCustomTheme(source: CustomThemeSnapshot): CustomThemeSnapshot {
  return {
    enableDeepPersonalization: source.enableDeepPersonalization,
    paletteStyle: source.paletteStyle,
    customContrast: source.customContrast,
    materialVersion: source.materialVersion,
    seedColorDay: source.seedColorDay,
    seedColorNight: source.seedColorNight,
    day: copyColorSet(source.day),
    night: copyColorSet(source.night)
  };
}

export class ThemeSettingsGatewayImpl implements ThemeSettingsGateway {
  private readonly repository: ThemeSettingsRepository = appContainer().themeSettings;

  /**
   * `showRefactorTip` 的同步缓存。
   *
   * 本地存在 `ThemeRefactorTipStore`（独立 preferences 库），只有异步 `load`，
   * 而网关的 `currentSettings` 是同步 getter，所以每次 `load`/`update` 时把值刷进这里。
   * 初始值取上游默认 true（`FeatureSettingsRepositories.kt:427-429` 的 `?: true`）。
   */
  private refactorTipVisible: boolean = true;

  /** 护眼六项与标签色两项的缓存，理由同上：这两个域在别的仓储里，只有异步读。 */
  private eyeProtection: Map<string, number | boolean | string> = new Map<string, number | boolean | string>();
  private customTagColorsJson: string = '';
  private enableCustomTagColors: boolean = false;

  get currentSettings(): ThemeSettings {
    return this.toDomain(this.repository.currentSettings());
  }

  get settings(): Promise<ThemeSettings> {
    return this.loadSettings();
  }

  async update(transform: (value: ThemeSettings) => ThemeSettings): Promise<void> {
    const context: common.Context = appContext();
    await this.refreshCrossRepositoryState(context);
    const current: ThemeSettings = this.toDomain(this.repository.currentSettings());
    const next: ThemeSettings = transform(current);
    const local: ThemeSnapshot = this.toLocal(next, this.repository.currentSettings());
    await this.repository.save(context, local);
    await this.saveCrossRepositoryState(context, next);
  }

  private async loadSettings(): Promise<ThemeSettings> {
    const context: common.Context = appContext();
    const snapshot: ThemeSnapshot = await this.repository.load(context);
    await this.refreshCrossRepositoryState(context);
    return this.toDomain(snapshot);
  }

  /** 把三处跨仓储字段读进缓存。 */
  private async refreshCrossRepositoryState(context: common.Context): Promise<void> {
    const readerSettings: ReaderSettingsRepository = appContainer().readerSettings;
    await readerSettings.load(context);
    const reader = readerSettings.currentSettings();
    const eye: Map<string, number | boolean | string> = new Map<string, number | boolean | string>();
    eye.set('eyeProtectionEnabled', reader.eyeProtectionEnabled);
    eye.set('eyeProtectionAutoNight', reader.eyeProtectionAutoNight);
    eye.set('eyeProtectionSchedule', reader.eyeProtectionSchedule);
    eye.set('eyeProtectionStartTime', reader.eyeProtectionStartTime);
    eye.set('eyeProtectionEndTime', reader.eyeProtectionEndTime);
    eye.set('colorTemperature', reader.eyeProtectionIntensity);
    this.eyeProtection = eye;

    const layout: BookshelfLayoutRepository = appContainer().bookshelfLayout;
    await layout.load(context);
    const layoutSettings = layout.get();
    this.customTagColorsJson = layoutSettings.customTagColorsJson;
    this.enableCustomTagColors = layoutSettings.enableCustomTagColors;

    this.refactorTipVisible = await ThemeRefactorTipStore.load(context);
  }

  /** 把跨仓储字段写回各自的仓储（只有值变了才写，避免无谓落盘）。 */
  private async saveCrossRepositoryState(context: common.Context, next: ThemeSettings): Promise<void> {
    const readerSettings: ReaderSettingsRepository = appContainer().readerSettings;
    const reader = readerSettings.currentSettings();
    const nextEnabled: boolean = booleanOr(next.eyeProtectionEnabled, reader.eyeProtectionEnabled);
    const nextAutoNight: boolean = booleanOr(next.eyeProtectionAutoNight, reader.eyeProtectionAutoNight);
    const nextSchedule: boolean = booleanOr(next.eyeProtectionSchedule, reader.eyeProtectionSchedule);
    const nextStart: string = stringOr(next.eyeProtectionStartTime, reader.eyeProtectionStartTime);
    const nextEnd: string = stringOr(next.eyeProtectionEndTime, reader.eyeProtectionEndTime);
    const nextTemperature: number = numberOr(next.colorTemperature, reader.eyeProtectionIntensity);
    const readerChanged: boolean = nextEnabled !== reader.eyeProtectionEnabled
      || nextAutoNight !== reader.eyeProtectionAutoNight
      || nextSchedule !== reader.eyeProtectionSchedule
      || nextStart !== reader.eyeProtectionStartTime
      || nextEnd !== reader.eyeProtectionEndTime
      || nextTemperature !== reader.eyeProtectionIntensity;
    if (readerChanged) {
      // 用 load() 返回的完整快照就地改六个护眼字段再整份保存。
      //
      // 早先这里是手抄 190 个字段的对象字面量，`ReaderSettingsSnapshot` 以后加字段就会漏拷，
      // 而漏拷的字段会被 save() 按默认值写回磁盘——等于静默丢设置。load() 的返回值天然覆盖
      // 全部字段，改完再保存就不会漏。
      const fresh = await readerSettings.load(context);
      fresh.eyeProtectionEnabled = nextEnabled;
      fresh.eyeProtectionAutoNight = nextAutoNight;
      fresh.eyeProtectionSchedule = nextSchedule;
      fresh.eyeProtectionIntensity = nextTemperature;
      fresh.eyeProtectionStartTime = nextStart;
      fresh.eyeProtectionEndTime = nextEnd;
      await readerSettings.save(context, fresh);
    }

    const layout: BookshelfLayoutRepository = appContainer().bookshelfLayout;
    const layoutSettings = layout.get();
    const nextTagJson: string = stringOr(next.customTagColorsJson, layoutSettings.customTagColorsJson);
    const nextTagEnabled: boolean = booleanOr(next.enableCustomTagColors, layoutSettings.enableCustomTagColors);
    if (nextTagJson !== layoutSettings.customTagColorsJson || nextTagEnabled !== layoutSettings.enableCustomTagColors) {
      const merged = layoutSettings;
      merged.customTagColorsJson = nextTagJson;
      merged.enableCustomTagColors = nextTagEnabled;
      await layout.save(context, merged);
    }

    const nextTip: boolean = booleanOr(next.showRefactorTip, this.refactorTipVisible);
    if (nextTip !== this.refactorTipVisible) {
      if (!nextTip) {
        await ThemeRefactorTipStore.saveHidden(context);
      }
      this.refactorTipVisible = nextTip;
    }
  }

  private toDomain(local: ThemeSnapshot): ThemeSettings {
    const custom: CustomThemeSnapshot = local.customTheme;
    return {
      appTheme: paletteIndexToAppTheme(local.paletteIndex),
      useMiuixMonet: local.useMiuixMonet,
      isPureBlack: local.pureBlack,
      paletteStyle: custom.paletteStyle,
      materialVersion: custom.materialVersion,
      customContrast: custom.customContrast,
      customMode: local.customMode,
      appFontPath: local.appFontPath.length > 0 ? local.appFontPath : undefined,
      customPrimary: colorToAndroid(custom.seedColorDay),
      customNightPrimary: colorToAndroid(custom.seedColorNight),
      enableDeepPersonalization: custom.enableDeepPersonalization,
      themeColor: colorToAndroid(custom.day.primary),
      secondaryThemeColor: colorToAndroid(custom.day.secondary),
      primaryTextColor: colorToAndroid(custom.day.primaryText),
      secondaryTextColor: colorToAndroid(custom.day.secondaryText),
      themeBackgroundColor: colorToAndroid(custom.day.background),
      labelContainerColor: colorToAndroid(custom.day.labelContainer),
      themeColorNight: colorToAndroid(custom.night.primary),
      secondaryThemeColorNight: colorToAndroid(custom.night.secondary),
      primaryTextColorNight: colorToAndroid(custom.night.primaryText),
      secondaryTextColorNight: colorToAndroid(custom.night.secondaryText),
      themeBackgroundColorNight: colorToAndroid(custom.night.background),
      labelContainerColorNight: colorToAndroid(custom.night.labelContainer),
      containerOpacity: local.containerOpacity,
      overrideBaseCardCornerRadius: local.overrideBaseCardCornerRadius,
      baseCardCornerRadius: local.baseCardCornerRadius,
      overrideBaseCardBorder: local.overrideBaseCardBorder,
      baseCardBorderWidth: local.baseCardBorderWidth,
      baseCardBorderColor: colorToAndroid(local.baseCardBorderColorDay),
      baseCardBorderColorNight: colorToAndroid(local.baseCardBorderColorNight),
      disableSplicedColumnGroupCornerRadius: local.disableSplicedColumnGroupCornerRadius,
      topBarOpacity: local.topBarOpacity,
      bottomBarOpacity: local.bottomBarOpacity,
      enableBlur: local.enableBlur,
      enableProgressiveBlur: local.enableProgressiveBlur,
      topBarBlurRadius: local.topBarBlurRadius,
      bottomBarBlurRadius: local.bottomBarBlurRadius,
      topBarBlurAlpha: local.topBarBlurAlpha,
      bottomBarBlurAlpha: local.bottomBarBlurAlpha,
      bottomBarLensRadius: local.bottomBarLensRadius,
      useFlexibleTopAppBar: local.useFlexibleTopAppBar,
      topBarButtonStyle: local.topBarButtonStyle,
      mergeTopBarActions: local.mergeTopBarActions,
      bookInfoFollowCoverColor: local.bookInfoFollowCoverColor,
      bookInfoNetworkCoverBackground: local.bookInfoNetworkCoverBackground,
      bookInfoDefaultCoverBackground: local.bookInfoDefaultCoverBackground,
      bookInfoAuthorSearchFallback: local.bookInfoAuthorSearchFallback,
      bookInfoInputColor: local.bookInfoInputColor,
      backgroundImageLight: local.backgroundImage.length > 0 ? local.backgroundImage : undefined,
      backgroundImageDark: local.backgroundImageNight.length > 0 ? local.backgroundImageNight : undefined,
      backgroundImageBlurring: local.backgroundImageBlurring,
      backgroundImageDarkBlurring: local.backgroundImageNightBlurring,
      largeContainerBackgroundImageLight: local.largeContainerBackgroundImageLight.length > 0
        ? local.largeContainerBackgroundImageLight : undefined,
      largeContainerBackgroundImageDark: local.largeContainerBackgroundImageDark.length > 0
        ? local.largeContainerBackgroundImageDark : undefined,
      itemBackgroundImageLight: local.itemBackgroundImageLight.length > 0
        ? local.itemBackgroundImageLight : undefined,
      itemBackgroundImageDark: local.itemBackgroundImageDark.length > 0
        ? local.itemBackgroundImageDark : undefined,
      enableContainerBackgroundImage: local.enableContainerBackgroundImage,
      appColumnBackgroundOpacity: local.appColumnBackgroundOpacity,
      glassCardBackgroundOpacity: local.glassCardBackgroundOpacity,
      enableItemDivider: local.enableItemDivider,
      itemDividerWidth: local.itemDividerWidth,
      itemDividerLength: local.itemDividerLength,
      itemDividerColor: colorToAndroid(local.itemDividerColor),
      eyeProtectionEnabled: booleanOr(this.eyeProtection.get('eyeProtectionEnabled') as boolean | undefined, false),
      colorTemperature: numberOr(this.eyeProtection.get('colorTemperature') as number | undefined, 50),
      eyeProtectionAutoNight: booleanOr(this.eyeProtection.get('eyeProtectionAutoNight') as boolean | undefined, false),
      eyeProtectionSchedule: booleanOr(this.eyeProtection.get('eyeProtectionSchedule') as boolean | undefined, false),
      eyeProtectionStartTime: stringOr(this.eyeProtection.get('eyeProtectionStartTime') as string | undefined, '22:00'),
      eyeProtectionEndTime: stringOr(this.eyeProtection.get('eyeProtectionEndTime') as string | undefined, '07:00'),
      showRefactorTip: this.refactorTipVisible,
      enableCustomTagColors: this.enableCustomTagColors,
      customTagColorsJson: this.customTagColorsJson.length > 0 ? this.customTagColorsJson : undefined
    };
  }

  private toLocal(domain: ThemeSettings, fallback: ThemeSnapshot): ThemeSnapshot {
    const base: CustomThemeSnapshot = copyCustomTheme(fallback.customTheme);
    const day: CustomThemeColorSet = base.day;
    day.primary = colorToLocal(numberOr(domain.themeColor, colorToAndroid(day.primary)));
    day.secondary = colorToLocal(numberOr(domain.secondaryThemeColor, colorToAndroid(day.secondary)));
    day.primaryText = colorToLocal(numberOr(domain.primaryTextColor, colorToAndroid(day.primaryText)));
    day.secondaryText = colorToLocal(numberOr(domain.secondaryTextColor, colorToAndroid(day.secondaryText)));
    day.background = colorToLocal(numberOr(domain.themeBackgroundColor, colorToAndroid(day.background)));
    day.labelContainer = colorToLocal(numberOr(domain.labelContainerColor, colorToAndroid(day.labelContainer)));
    const night: CustomThemeColorSet = base.night;
    night.primary = colorToLocal(numberOr(domain.themeColorNight, colorToAndroid(night.primary)));
    night.secondary = colorToLocal(numberOr(domain.secondaryThemeColorNight, colorToAndroid(night.secondary)));
    night.primaryText = colorToLocal(numberOr(domain.primaryTextColorNight, colorToAndroid(night.primaryText)));
    night.secondaryText = colorToLocal(numberOr(domain.secondaryTextColorNight, colorToAndroid(night.secondaryText)));
    night.background = colorToLocal(numberOr(domain.themeBackgroundColorNight, colorToAndroid(night.background)));
    night.labelContainer = colorToLocal(numberOr(domain.labelContainerColorNight, colorToAndroid(night.labelContainer)));
    base.seedColorDay = colorToLocal(numberOr(domain.customPrimary, colorToAndroid(base.seedColorDay)));
    base.seedColorNight = colorToLocal(numberOr(domain.customNightPrimary, colorToAndroid(base.seedColorNight)));
    base.paletteStyle = stringOr(domain.paletteStyle, base.paletteStyle);
    base.materialVersion = stringOr(domain.materialVersion, base.materialVersion);
    base.customContrast = stringOr(domain.customContrast, base.customContrast);
    base.enableDeepPersonalization = booleanOr(domain.enableDeepPersonalization, base.enableDeepPersonalization);

    return {
      themeMode: fallback.themeMode,
      paletteIndex: appThemeToPaletteIndex(domain.appTheme),
      useMiuixMonet: booleanOr(domain.useMiuixMonet, fallback.useMiuixMonet),
      customMode: stringOr(domain.customMode, fallback.customMode),
      bookInfoInputColor: numberOr(domain.bookInfoInputColor, fallback.bookInfoInputColor),
      fontScale: fallback.fontScale,
      showStatusBar: fallback.showStatusBar,
      swipeAnimation: fallback.swipeAnimation,
      bookInfoFollowCoverColor: booleanOr(domain.bookInfoFollowCoverColor, fallback.bookInfoFollowCoverColor),
      bookInfoNetworkCoverBackground: stringOr(domain.bookInfoNetworkCoverBackground,
        fallback.bookInfoNetworkCoverBackground),
      bookInfoDefaultCoverBackground: stringOr(domain.bookInfoDefaultCoverBackground,
        fallback.bookInfoDefaultCoverBackground),
      bookInfoAuthorSearchFallback: booleanOr(domain.bookInfoAuthorSearchFallback,
        fallback.bookInfoAuthorSearchFallback),
      containerOpacity: numberOr(domain.containerOpacity, fallback.containerOpacity),
      disableSplicedColumnGroupCornerRadius: booleanOr(domain.disableSplicedColumnGroupCornerRadius,
        fallback.disableSplicedColumnGroupCornerRadius),
      overrideBaseCardCornerRadius: booleanOr(domain.overrideBaseCardCornerRadius,
        fallback.overrideBaseCardCornerRadius),
      baseCardCornerRadius: numberOr(domain.baseCardCornerRadius, fallback.baseCardCornerRadius),
      overrideBaseCardBorder: booleanOr(domain.overrideBaseCardBorder, fallback.overrideBaseCardBorder),
      baseCardBorderWidth: numberOr(domain.baseCardBorderWidth, fallback.baseCardBorderWidth),
      baseCardBorderColorDay: colorToLocal(numberOr(domain.baseCardBorderColor,
        colorToAndroid(fallback.baseCardBorderColorDay))),
      baseCardBorderColorNight: colorToLocal(numberOr(domain.baseCardBorderColorNight,
        colorToAndroid(fallback.baseCardBorderColorNight))),
      enableItemDivider: booleanOr(domain.enableItemDivider, fallback.enableItemDivider),
      itemDividerWidth: numberOr(domain.itemDividerWidth, fallback.itemDividerWidth),
      itemDividerLength: numberOr(domain.itemDividerLength, fallback.itemDividerLength),
      itemDividerColor: colorToLocal(numberOr(domain.itemDividerColor, colorToAndroid(fallback.itemDividerColor))),
      enableContainerBackgroundImage: booleanOr(domain.enableContainerBackgroundImage,
        fallback.enableContainerBackgroundImage),
      largeContainerBackgroundImageLight: stringOr(domain.largeContainerBackgroundImageLight,
        fallback.largeContainerBackgroundImageLight),
      largeContainerBackgroundImageDark: stringOr(domain.largeContainerBackgroundImageDark,
        fallback.largeContainerBackgroundImageDark),
      itemBackgroundImageLight: stringOr(domain.itemBackgroundImageLight, fallback.itemBackgroundImageLight),
      itemBackgroundImageDark: stringOr(domain.itemBackgroundImageDark, fallback.itemBackgroundImageDark),
      appColumnBackgroundOpacity: numberOr(domain.appColumnBackgroundOpacity, fallback.appColumnBackgroundOpacity),
      glassCardBackgroundOpacity: numberOr(domain.glassCardBackgroundOpacity, fallback.glassCardBackgroundOpacity),
      pureBlack: booleanOr(domain.isPureBlack, fallback.pureBlack),
      backgroundImage: stringOr(domain.backgroundImageLight, fallback.backgroundImage),
      backgroundImageNight: stringOr(domain.backgroundImageDark, fallback.backgroundImageNight),
      backgroundImageBlurring: numberOr(domain.backgroundImageBlurring, fallback.backgroundImageBlurring),
      backgroundImageNightBlurring: numberOr(domain.backgroundImageDarkBlurring, fallback.backgroundImageNightBlurring),
      showHome: fallback.showHome,
      showDiscovery: fallback.showDiscovery,
      showRss: fallback.showRss,
      defaultHomePage: fallback.defaultHomePage,
      mainNavigationOrder: fallback.mainNavigationOrder,
      labelVisibilityMode: fallback.labelVisibilityMode,
      tabletInterface: fallback.tabletInterface,
      multiPaneMode: fallback.multiPaneMode,
      predictiveBack: fallback.predictiveBack,
      readerSharedElement: fallback.readerSharedElement,
      enableBlur: booleanOr(domain.enableBlur, fallback.enableBlur),
      enableProgressiveBlur: booleanOr(domain.enableProgressiveBlur, fallback.enableProgressiveBlur),
      useFlexibleTopAppBar: booleanOr(domain.useFlexibleTopAppBar, fallback.useFlexibleTopAppBar),
      topBarButtonStyle: stringOr(domain.topBarButtonStyle, fallback.topBarButtonStyle),
      mergeTopBarActions: booleanOr(domain.mergeTopBarActions, fallback.mergeTopBarActions),
      showBottomView: fallback.showBottomView,
      useFloatingBottomBar: fallback.useFloatingBottomBar,
      useFloatingBottomBarLiquidGlass: fallback.useFloatingBottomBarLiquidGlass,
      bottomBarLensRadius: numberOr(domain.bottomBarLensRadius, fallback.bottomBarLensRadius),
      topBarBlurRadius: numberOr(domain.topBarBlurRadius, fallback.topBarBlurRadius),
      bottomBarBlurRadius: numberOr(domain.bottomBarBlurRadius, fallback.bottomBarBlurRadius),
      topBarBlurAlpha: numberOr(domain.topBarBlurAlpha, fallback.topBarBlurAlpha),
      bottomBarBlurAlpha: numberOr(domain.bottomBarBlurAlpha, fallback.bottomBarBlurAlpha),
      topBarOpacity: numberOr(domain.topBarOpacity, fallback.topBarOpacity),
      bottomBarOpacity: numberOr(domain.bottomBarOpacity, fallback.bottomBarOpacity),
      appFontPath: stringOr(domain.appFontPath, fallback.appFontPath),
      navIconHome: fallback.navIconHome,
      navIconBookshelf: fallback.navIconBookshelf,
      navIconExplore: fallback.navIconExplore,
      navIconRss: fallback.navIconRss,
      navIconMy: fallback.navIconMy,
      navIconHomeSelected: fallback.navIconHomeSelected,
      navIconBookshelfSelected: fallback.navIconBookshelfSelected,
      navIconExploreSelected: fallback.navIconExploreSelected,
      navIconRssSelected: fallback.navIconRssSelected,
      navIconMySelected: fallback.navIconMySelected,
      launcherIconId: fallback.launcherIconId,
      composeEngine: fallback.composeEngine,
      navExtended: fallback.navExtended,
      customTheme: base
    };
  }
}

/** 供外部（主题包事务、备份）复用的默认领域值。 */
export function defaultThemeSettings(): ThemeSettings {
  return new ThemeSettingsGatewayImpl().currentSettings;
}

/** 把主题包事务里的 `ThemeExportData` 归一成本地快照形态时用的空快照。 */
export function emptyCustomThemeSnapshot(): CustomThemeSnapshot {
  return defaultCustomThemeSnapshot();
}

/** 解析落盘的 `customTheme` 字符串，供主题包事务直接复用同一套归一逻辑。 */
export function parseThemeCustomSnapshot(raw: string): CustomThemeSnapshot {
  return parseCustomThemeSnapshot(raw);
}
