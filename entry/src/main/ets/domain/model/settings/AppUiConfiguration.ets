/**
 * 由上游 `AppUiConfiguration.kt` 逐条转换（见 tmp/_d_modelgen.py 的转换规则）。
 */

export interface AppUiConfiguration {
  language?: string;
  appShell?: AppShellSettings;
  theme?: ThemeSettings;
  cover?: CoverSettings;
  isSystemDarkTheme?: boolean;
}

export interface AppUiConfigurationDiff {
  localeChanged?: boolean;
  themeChanged?: boolean;
  fontScaleChanged?: boolean;
  windowChanged?: boolean;
}
