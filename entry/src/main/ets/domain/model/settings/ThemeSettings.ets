/**
 * 由上游 `ThemeSettings.kt` 逐条转换（见 tmp/_d_modelgen.py 的转换规则）。
 */

export interface ThemeSettings {
  appTheme?: string;
  useMiuixMonet?: boolean;
  isPureBlack?: boolean;
  paletteStyle?: string;
  materialVersion?: string;
  customContrast?: string;
  customMode?: string;
  appFontPath?: string | undefined;
  customPrimary?: number;
  customNightPrimary?: number;
  enableDeepPersonalization?: boolean;
  themeColor?: number;
  secondaryThemeColor?: number;
  primaryTextColor?: number;
  secondaryTextColor?: number;
  themeBackgroundColor?: number;
  labelContainerColor?: number;
  themeColorNight?: number;
  secondaryThemeColorNight?: number;
  primaryTextColorNight?: number;
  secondaryTextColorNight?: number;
  themeBackgroundColorNight?: number;
  labelContainerColorNight?: number;
  containerOpacity?: number;
  overrideBaseCardCornerRadius?: boolean;
  baseCardCornerRadius?: number;
  overrideBaseCardBorder?: boolean;
  baseCardBorderWidth?: number;
  baseCardBorderColor?: number;
  baseCardBorderColorNight?: number;
  disableSplicedColumnGroupCornerRadius?: boolean;
  topBarOpacity?: number;
  bottomBarOpacity?: number;
  enableBlur?: boolean;
  enableProgressiveBlur?: boolean;
  topBarBlurRadius?: number;
  bottomBarBlurRadius?: number;
  topBarBlurAlpha?: number;
  bottomBarBlurAlpha?: number;
  bottomBarLensRadius?: number;
  useFlexibleTopAppBar?: boolean;
  topBarButtonStyle?: string;
  mergeTopBarActions?: boolean;
  bookInfoFollowCoverColor?: boolean;
  bookInfoNetworkCoverBackground?: string;
  bookInfoDefaultCoverBackground?: string;
  bookInfoAuthorSearchFallback?: boolean;
  bookInfoInputColor?: number;
  backgroundImageLight?: string | undefined;
  backgroundImageDark?: string | undefined;
  backgroundImageBlurring?: number;
  backgroundImageDarkBlurring?: number;
  largeContainerBackgroundImageLight?: string | undefined;
  largeContainerBackgroundImageDark?: string | undefined;
  itemBackgroundImageLight?: string | undefined;
  itemBackgroundImageDark?: string | undefined;
  enableContainerBackgroundImage?: boolean;
  appColumnBackgroundOpacity?: number;
  glassCardBackgroundOpacity?: number;
  enableItemDivider?: boolean;
  itemDividerWidth?: number;
  itemDividerLength?: number;
  itemDividerColor?: number;
  eyeProtectionEnabled?: boolean;
  colorTemperature?: number;
  eyeProtectionAutoNight?: boolean;
  eyeProtectionSchedule?: boolean;
  eyeProtectionStartTime?: string;
  eyeProtectionEndTime?: string;
  showRefactorTip?: boolean;
  enableCustomTagColors?: boolean;
  customTagColorsJson?: string | undefined;
}

export interface ThemeCustomColors {
  primary: number;
  secondary: number;
  primaryText: number;
  secondaryText: number;
  background: number;
  labelContainer: number;
}
