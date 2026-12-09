/**
 * `BookExportSettingsGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/BookExportSettingsRepository.kt`。
 *
 * 上游三件套：
 * - `currentSettings` = `AppConfigStore.preferences.toBookExportSettings()`
 * - `settings` = `AppConfigStore.preferencesFlow.map { it.toBookExportSettings() }`
 * - `update(transform)` = `AppConfigStore.atomicUpdate(read, toPrefMap, transform)`
 *
 * 本地对应（`data/BookExportSettings.ets` 的 `BookExportSettingsStore`）：
 * - 它只有 `load(context)` / `save(context, settings)`，没有同步 `current()`。
 *   上游的 `currentSettings` 是同步读 DataStore 的内存快照；本地 preferences 没有
 *   同步读全量的通道，所以这里缓存一份：`load()` 成功后写入，`save()` 后同步更新。
 *   首次访问且尚未 load 时返回上游默认值（等价上游「首次访问前是空 Preferences」）。
 * - `settings` → `load(context)`（本地无 Flow，一次性取全量）
 * - `update(transform)` → 读缓存 → `transform` → `save`，顺序与 `atomicUpdate` 一致
 */
import { BookExportSettings, BookExportSettingsStore, defaultBookExportSettings }
  from '../../data/repository/BookExportSettings';
import { BookExportSettingsGateway } from '../../domain/gateway/BookExportSettingsGateway';
import { appContext } from '../AppContext';

export class BookExportSettingsGatewayImpl implements BookExportSettingsGateway {
  /** 本地缓存：`BookExportSettingsStore` 无同步读入口，这里补一层。 */
  private cached: BookExportSettings = defaultBookExportSettings();
  /** 是否已从磁盘读过一次（未读过时 `currentSettings` 给默认值）。 */
  private loaded: boolean = false;

  get currentSettings(): BookExportSettings {
    return BookExportSettingsStore.clone(this.cached);
  }

  get settings(): Promise<BookExportSettings> {
    return this.loadSettings();
  }

  async update(transform: (value: BookExportSettings) => BookExportSettings): Promise<void> {
    if (!this.loaded) {
      await this.loadSettings();
    }
    const next: BookExportSettings = transform(BookExportSettingsStore.clone(this.cached));
    await BookExportSettingsStore.save(appContext(), next);
    this.cached = BookExportSettingsStore.clone(next);
    this.loaded = true;
  }

  private async loadSettings(): Promise<BookExportSettings> {
    const loaded: BookExportSettings = await BookExportSettingsStore.load(appContext());
    this.cached = BookExportSettingsStore.clone(loaded);
    this.loaded = true;
    return BookExportSettingsStore.clone(loaded);
  }
}
