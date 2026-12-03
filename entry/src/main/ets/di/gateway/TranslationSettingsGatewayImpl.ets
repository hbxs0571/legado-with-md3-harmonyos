/**
 * `TranslationSettingsGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/FeatureSettingsRepositories.kt:117-132 的 `TranslationSettingsRepository``。
 *
 * 上游三件套：
 * - `currentSettings` = `AppConfigStore.preferences.toTranslationSettings()`（同步读当前值）
 * - `settings` = `AppConfigStore.preferencesFlow.map { it.toTranslationSettings() }.distinctUntilChanged()`
 * - `update(transform)` = `AppConfigStore.atomicUpdate(read, toPrefMap, transform)`
 *
 * 本地对应关系（`data/TranslationSettingsRepository.ets`）：`current()` / `load(context)` /
 * `update(context, transform)` 三个方法一一对应；`update` 内部同样是
 * 「读快照 → transform → 差量写回」。
 */
import { TranslationSettings } from '../../domain/model/settings/TranslationSettings';
import { TranslationSettingsGateway } from '../../domain/gateway/TranslationSettingsGateway';
import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';

export class TranslationSettingsGatewayImpl implements TranslationSettingsGateway {
  get currentSettings(): TranslationSettings {
    return appContainer().translationSettings.current();
  }

  get settings(): Promise<TranslationSettings> {
    return appContainer().translationSettings.load(appContext());
  }

  async update(transform: (value: TranslationSettings) => TranslationSettings): Promise<void> {
    await appContainer().translationSettings.update(appContext(), transform);
  }
}
