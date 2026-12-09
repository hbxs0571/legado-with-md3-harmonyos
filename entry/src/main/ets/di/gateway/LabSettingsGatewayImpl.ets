/**
 * `LabSettingsGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/FeatureSettingsRepositories.kt` 里的
 * `class LabSettingsRepository : LabSettingsGateway`。
 *
 * 上游三件套：
 * - `currentSettings` = `AppConfigStore.preferences.toLabSettings()`（同步读当前值）
 * - `settings` = `AppConfigStore.preferencesFlow.map { it.toLabSettings() }.distinctUntilChanged()`
 * - `update(transform)` = `AppConfigStore.atomicUpdate(read, toPrefMap, transform)`
 *   —— 读当前值 → 施加 transform → 按 `toPrefMap` 整份写回。
 *
 * 本地对应关系（`data/LabSettingsRepository.ets`）：
 * - `currentSettings` → `get()`（同步返回内存缓存，未 load 过时给默认值，
 *   与上游「首次访问前是空 Preferences」一致）
 * - `settings` → `load(context)`（本地无 Flow，一次性取全量）
 * - `update(transform)` → `get()` 取当前 → `transform` → `save(context, next)`，
 *   与上游 `atomicUpdate` 的「读—改—整份写回」顺序一致
 */
import { LabSettings } from '../../data/repository/LabSettingsRepository';
import { LabSettingsGateway } from '../../domain/gateway/LabSettingsGateway';
import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';

export class LabSettingsGatewayImpl implements LabSettingsGateway {
  get currentSettings(): LabSettings {
    return appContainer().labSettings.get();
  }

  get settings(): Promise<LabSettings> {
    return appContainer().labSettings.load(appContext());
  }

  async update(transform: (value: LabSettings) => LabSettings): Promise<void> {
    const current: LabSettings = appContainer().labSettings.get();
    const next: LabSettings = transform(current);
    await appContainer().labSettings.save(appContext(), next);
  }
}
