/**
 * `MangaSettingsGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/MangaSettingsRepository.kt:15-33 的 `MangaSettingsRepository``。
 *
 * 上游三件套：
 * - `currentSettings` = `AppConfigStore.preferences.toMangaSettings()`（同步读当前值）
 * - `settings` = `AppConfigStore.preferencesFlow.map { it.toMangaSettings() }.distinctUntilChanged()`
 * - `update(transform)` = `AppConfigStore.atomicUpdate(read, toPrefMap, transform)`
 *
 * 本地对应关系（`data/MangaSettingsRepository.ets`）：`current()` / `load(context)` /
 * `update(context, transform)` 三个方法一一对应；`update` 内部同样是
 * 「读快照 → transform → 差量写回」。
 */
import { MangaSettings } from '../../domain/model/settings/MangaSettings';
import { MangaSettingsGateway } from '../../domain/gateway/MangaSettingsGateway';
import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';

export class MangaSettingsGatewayImpl implements MangaSettingsGateway {
  get currentSettings(): MangaSettings {
    return appContainer().mangaSettings.current();
  }

  get settings(): Promise<MangaSettings> {
    return appContainer().mangaSettings.load(appContext());
  }

  async update(transform: (value: MangaSettings) => MangaSettings): Promise<void> {
    await appContainer().mangaSettings.update(appContext(), transform);
  }
}
