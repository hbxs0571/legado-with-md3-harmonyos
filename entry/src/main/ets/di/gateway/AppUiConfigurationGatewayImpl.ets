/**
 * `AppUiConfigurationGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/AppUiConfigurationRepository.kt`。
 *
 * 上游形状：`combine(appLocaleGateway.language, preferencesFlow, systemDarkTheme)` 之后
 * `Preferences.toAppUiConfiguration(language, isSystemDarkTheme)`，把四份东西拼成一个快照：
 * 语言档位 + `toAppShellSettings()` + `toThemeSettings()` + `toCoverSettings()` + 系统深色态。
 *
 * 本地对应：四份设置各有一个 gateway 实现（`AppShellSettingsGatewayImpl` /
 * `ThemeSettingsGatewayImpl` / `CoverSettingsGatewayImpl` / `AppLocaleGatewayImpl`），
 * 这里直接复用它俩已经写好的 domain↔local 映射，不再抄一遍——
 * 上游本来也是「同一份 Preferences 拆成三个 toXxx 视图」，本地拆得更细，拼装层保持一致即可。
 *
 * `isSystemDarkTheme` 是上游的 `MutableStateFlow<Boolean>`，由系统深色模式回调推入
 * （上游 `synchronizeSystemDarkTheme`）。本地没有 Flow，用模块级变量保存最近一次推入值，
 * 初值 `false`（与上游 `MutableStateFlow(initialSystemDarkTheme)` 的构造参数同义：
 * 真实值由 `EntryAbility` 在拿到 `Configuration` 后立刻推一次）。
 */

import { AppUiConfiguration } from '../../domain/model/settings/AppUiConfiguration';
import { AppUiConfigurationGateway } from '../../domain/gateway/AppUiConfigurationGateway';
import { AppShellSettings } from '../../domain/model/settings/AppShellSettings';
import { CoverSettings } from '../../domain/model/settings/CoverSettings';
import { ThemeSettings } from '../../domain/model/settings/ThemeSettings';
import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';

/** 最近一次由系统推入的深色态，等价上游 `MutableStateFlow<Boolean>` 的当前值。 */
let systemDarkTheme: boolean = false;

export class AppUiConfigurationGatewayImpl implements AppUiConfigurationGateway {
  get currentConfiguration(): AppUiConfiguration {
    const container = appContainer();
    return {
      language: container.appLocale.get(),
      appShell: container.appShellSettingsGateway.currentSettings,
      theme: container.themeSettingsGateway.currentSettings,
      cover: container.coverSettingsGateway.currentSettings,
      isSystemDarkTheme: systemDarkTheme
    };
  }

  get configuration(): Promise<AppUiConfiguration> {
    return this.loadConfiguration();
  }

  synchronizeSystemDarkTheme(isDarkTheme: boolean): void {
    systemDarkTheme = isDarkTheme;
  }

  private async loadConfiguration(): Promise<AppUiConfiguration> {
    const container = appContainer();
    const language: string = await container.appLocale.load(appContext());
    const appShell: AppShellSettings = await container.appShellSettingsGateway.settings;
    const theme: ThemeSettings = await container.themeSettingsGateway.settings;
    const cover: CoverSettings = await container.coverSettingsGateway.settings;
    return {
      language: language,
      appShell: appShell,
      theme: theme,
      cover: cover,
      isSystemDarkTheme: systemDarkTheme
    };
  }
}
