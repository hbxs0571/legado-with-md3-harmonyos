/**
 * `HomepageSettingsGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/HomepageSettingsRepository.kt`。
 *
 * 上游形状（与其它设置类不同：只有一个字段，且写入走 `putAll` 而非 `atomicUpdate`）：
 * - `currentSettings` = `AppConfigStore.preferences.toHomepageSettings()`
 * - `settings` = `AppConfigStore.preferencesFlow.map { it.toHomepageSettings() }`
 * - `setHiddenSourceUrlsJson(value)` = `AppConfigStore.putAll(mapOf(HOMEPAGE_SOURCE_HIDDEN to value))`
 *
 * 本地对应（`data/HomepageSettingsRepository.ets`）：`current()` / `load(context)` /
 * `setHiddenSourceUrlsJson(context, value)`。类型就是同一个 `domain/model/settings/HomepageSettings`，
 * 直接转发。
 */
import { HomepageSettings } from '../../domain/model/settings/HomepageSettings';
import { HomepageSettingsGateway } from '../../domain/gateway/HomepageSettingsGateway';
import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';

export class HomepageSettingsGatewayImpl implements HomepageSettingsGateway {
  get currentSettings(): HomepageSettings {
    return appContainer().homepageSettings.current();
  }

  get settings(): Promise<HomepageSettings> {
    return appContainer().homepageSettings.load(appContext());
  }

  async setHiddenSourceUrlsJson(value: string): Promise<void> {
    await appContainer().homepageSettings.setHiddenSourceUrlsJson(appContext(), value);
  }
}
