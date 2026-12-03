/**
 * `DownloadCacheSettingsGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/FeatureSettingsRepositories.kt:66-81 的 `DownloadCacheSettingsRepository``。
 *
 * 上游三件套：
 * - `currentSettings` = `AppConfigStore.preferences.toDownloadCacheSettings()`（同步读当前值）
 * - `settings` = `AppConfigStore.preferencesFlow.map { it.toDownloadCacheSettings() }.distinctUntilChanged()`
 * - `update(transform)` = `AppConfigStore.atomicUpdate(read, toPrefMap, transform)`
 *
 * 本地对应关系（`data/DownloadCacheSettingsRepository.ets`）：`current()` / `load(context)` /
 * `update(context, transform)` 三个方法一一对应；`update` 内部同样是
 * 「读快照 → transform → 差量写回」。
 */
import { DownloadCacheSettings } from '../../domain/model/settings/DownloadCacheSettings';
import { DownloadCacheSettingsGateway } from '../../domain/gateway/DownloadCacheSettingsGateway';
import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';

export class DownloadCacheSettingsGatewayImpl implements DownloadCacheSettingsGateway {
  get currentSettings(): DownloadCacheSettings {
    return appContainer().downloadCacheSettings.current();
  }

  get settings(): Promise<DownloadCacheSettings> {
    return appContainer().downloadCacheSettings.load(appContext());
  }

  async update(transform: (value: DownloadCacheSettings) => DownloadCacheSettings): Promise<void> {
    await appContainer().downloadCacheSettings.update(appContext(), transform);
  }
}
