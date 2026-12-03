/**
 * `BackupSettingsGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/FeatureSettingsRepositories.kt:134-149 的 `BackupSettingsRepository``。
 *
 * 上游三件套：
 * - `currentSettings` = `AppConfigStore.preferences.toBackupSettings()`（同步读当前值）
 * - `settings` = `AppConfigStore.preferencesFlow.map { it.toBackupSettings() }.distinctUntilChanged()`
 * - `update(transform)` = `AppConfigStore.atomicUpdate(read, toPrefMap, transform)`
 *
 * 本地对应关系（`data/BackupSettingsRepository.ets`）：`current()` / `load(context)` /
 * `update(context, transform)` 三个方法一一对应；`update` 内部同样是
 * 「读快照 → transform → 差量写回」。
 */
import { BackupSettings } from '../../domain/model/settings/BackupSettings';
import { BackupSettingsGateway } from '../../domain/gateway/BackupSettingsGateway';
import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';

export class BackupSettingsGatewayImpl implements BackupSettingsGateway {
  get currentSettings(): BackupSettings {
    return appContainer().backupSettings.current();
  }

  get settings(): Promise<BackupSettings> {
    return appContainer().backupSettings.load(appContext());
  }

  async update(transform: (value: BackupSettings) => BackupSettings): Promise<void> {
    await appContainer().backupSettings.update(appContext(), transform);
  }
}
