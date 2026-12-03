/**
 * `CheckSourceSettingsGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/CheckSourceSettingsRepository.kt`。
 *
 * 上游形状（**`update` 是直接传值，不是 transform**）：
 * - `currentSettings` = `AppConfigStore.preferences.toCheckSourceSettings()`
 * - `settings` = `AppConfigStore.preferencesFlow.map { it.toCheckSourceSettings() }`
 * - `update(settings)` = 两条 `require` 校验 → `AppConfigStore.putAllAndAwait(...)`
 *   ①`require(settings.timeoutMillis > 0L)` ②`require(settings.checkSearch || settings.checkDiscovery)`
 *
 * 本地对应（`data/CheckSourceSettingsRepository.ets`）：`current()` / `load(context)` /
 * `update(context, settings)`。类型是同一份 `CheckSourceSettings`（定义在 gateway 文件里，
 * 与上游 `data class` 逐字段对齐），两条校验已照上游 `require` 落在仓储 `update` 里。
 */
import {
  CheckSourceSettings, CheckSourceSettingsGateway
} from '../../domain/gateway/CheckSourceSettingsGateway';
import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';

export class CheckSourceSettingsGatewayImpl implements CheckSourceSettingsGateway {
  get currentSettings(): CheckSourceSettings {
    return appContainer().checkSourceSettings.current();
  }

  get settings(): Promise<CheckSourceSettings> {
    return appContainer().checkSourceSettings.load(appContext());
  }

  async update(settings: CheckSourceSettings): Promise<void> {
    await appContainer().checkSourceSettings.update(appContext(), settings);
  }
}
