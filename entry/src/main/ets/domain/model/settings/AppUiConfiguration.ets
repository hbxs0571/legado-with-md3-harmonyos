/**
 * 由上游 `AppUiConfiguration.kt` 逐条转换（见 tmp/_d_modelgen.py 的转换规则）。
 *
 * 上游 `data class AppUiConfiguration(language, appShell, theme, cover, isSystemDarkTheme)`
 * 由 `AppUiConfigurationRepository` 把语言、三份设置与系统深色态拼起来。
 */

import { AppShellSettings } from './AppShellSettings';
import { CoverSettings } from './CoverSettings';
import { ThemeSettings } from './ThemeSettings';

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
