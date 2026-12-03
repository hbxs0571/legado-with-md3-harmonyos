/**
 * `ImportBookSettingsGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/ImportBookSettingsRepository.kt:15-35 的 `ImportBookSettingsRepository``。
 *
 * 上游三件套：
 * - `currentSettings` = `AppConfigStore.preferences.toImportBookSettings()`（同步读当前值）
 * - `settings` = `AppConfigStore.preferencesFlow.map { it.toImportBookSettings() }.distinctUntilChanged()`
 * - `update(transform)` = `AppConfigStore.atomicUpdate(read, toPrefMap, transform)`
 *
 * 本地对应关系（`data/ImportBookSettingsRepository.ets`）：`current()` / `load(context)` /
 * `update(context, transform)` 三个方法一一对应；`update` 内部同样是
 * 「读快照 → transform → 差量写回」。
 */
import { ImportBookSettings } from '../../domain/model/settings/ImportBookSettings';
import { ImportBookSettingsGateway } from '../../domain/gateway/ImportBookSettingsGateway';
import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';

export class ImportBookSettingsGatewayImpl implements ImportBookSettingsGateway {
  get currentSettings(): ImportBookSettings {
    return appContainer().importBookSettings.current();
  }

  get settings(): Promise<ImportBookSettings> {
    return appContainer().importBookSettings.load(appContext());
  }

  async update(transform: (value: ImportBookSettings) => ImportBookSettings): Promise<void> {
    await appContainer().importBookSettings.update(appContext(), transform);
  }
}
