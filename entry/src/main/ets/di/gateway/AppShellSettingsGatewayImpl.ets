/**
 * `AppShellSettingsGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/FeatureSettingsRepositories.kt:32-47 的 `AppShellSettingsRepository``。
 *
 * 上游三件套：
 * - `currentSettings` = `AppConfigStore.preferences.toAppShellSettings()`（同步读当前值）
 * - `settings` = `AppConfigStore.preferencesFlow.map { it.toAppShellSettings() }.distinctUntilChanged()`
 * - `update(transform)` = `AppConfigStore.atomicUpdate(read, toPrefMap, transform)`
 *
 * 本地对应关系（`data/AppShellSettingsRepository.ets`）：`current()` / `load(context)` /
 * `update(context, transform)` 三个方法一一对应；`update` 内部同样是
 * 「读快照 → transform → 差量写回」。
 */
import { AppShellSettings } from '../../domain/model/settings/AppShellSettings';
import { AppShellSettingsGateway } from '../../domain/gateway/AppShellSettingsGateway';
import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';

export class AppShellSettingsGatewayImpl implements AppShellSettingsGateway {
  get currentSettings(): AppShellSettings {
    return appContainer().appShellSettings.current();
  }

  get settings(): Promise<AppShellSettings> {
    return appContainer().appShellSettings.load(appContext());
  }

  async update(transform: (value: AppShellSettings) => AppShellSettings): Promise<void> {
    await appContainer().appShellSettings.update(appContext(), transform);
  }
}
