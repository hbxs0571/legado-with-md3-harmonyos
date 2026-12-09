/**
 * `ChangeSourceSettingsGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/ChangeSourceSettingsRepository.kt`。
 *
 * 上游三件套 + 一个额外方法：
 * - `currentSettings` = `AppConfigStore.preferences.toChangeSourceSettings()`
 * - `settings` = `AppConfigStore.preferencesFlow.map { it.toChangeSourceSettings() }`
 * - `update(transform)` = `AppConfigStore.atomicUpdate(read, toPrefMap, transform)`
 * - `setMigrationOptions(options)` = `AppConfigStore.putAll(mapOf(...))`
 *
 * 本地对应（`data/ChangeSourceSettingsRepository.ets`）：
 * - `current()` / `load(context)` / `update(context, transform)` / `save(context, x)`
 *   —— 这是全仓唯一已经有 `update(transform)` 的仓储，直接转发。
 * - `setMigrationOptions(context, options)` 已在同一文件里实现（走 `update` +
 *   `withMigrationOptions`，因为本地偏好库没有「只写差异键」的批量入口）。
 *
 * **类型差异（必须映射）**：领域接口用的是 `domain/model/settings/ChangeSourceSettings`
 * （字段全可选，照上游 data class 转换），本地仓储用的是同名全必填接口。
 * 进 `transform` 前转领域形态，出 `transform` 后转回本地形态（未给的字段保留现值）。
 */
import {
  ChangeSourceSettings as LocalChangeSourceSettings, ChangeSourceSettingsRepository
} from '../../data/repository/ChangeSourceSettingsRepository';
import { ChangeSourceMigrationOptions } from '../../domain/usecase/ChangeSourceSearchUseCase';
import { ChangeSourceSettings } from '../../domain/model/settings/ChangeSourceSettings';
import { ChangeSourceSettingsGateway } from '../../domain/gateway/ChangeSourceSettingsGateway';
import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';

/** 本地（全必填）→ 领域（全可选）。 */
function toDomainSettings(local: LocalChangeSourceSettings): ChangeSourceSettings {
  return {
    searchScope: local.searchScope,
    checkAuthor: local.checkAuthor,
    loadInfo: local.loadInfo,
    loadToc: local.loadToc,
    loadWordCount: local.loadWordCount,
    migrateChapters: local.migrateChapters,
    migrateReadingProgress: local.migrateReadingProgress,
    migrateGroup: local.migrateGroup,
    migrateCover: local.migrateCover,
    migrateCategory: local.migrateCategory,
    migrateRemark: local.migrateRemark,
    migrateAuthor: local.migrateAuthor,
    migrateReadConfig: local.migrateReadConfig,
    deleteDownloadedChapters: local.deleteDownloadedChapters
  };
}

/** 领域（全可选）→ 本地（全必填）：未给的字段保留本地现值。 */
function toLocalSettings(domain: ChangeSourceSettings,
  fallback: LocalChangeSourceSettings): LocalChangeSourceSettings {
  return {
    searchScope: domain.searchScope ?? fallback.searchScope,
    checkAuthor: domain.checkAuthor ?? fallback.checkAuthor,
    loadInfo: domain.loadInfo ?? fallback.loadInfo,
    loadToc: domain.loadToc ?? fallback.loadToc,
    loadWordCount: domain.loadWordCount ?? fallback.loadWordCount,
    migrateChapters: domain.migrateChapters ?? fallback.migrateChapters,
    migrateReadingProgress: domain.migrateReadingProgress ?? fallback.migrateReadingProgress,
    migrateGroup: domain.migrateGroup ?? fallback.migrateGroup,
    migrateCover: domain.migrateCover ?? fallback.migrateCover,
    migrateCategory: domain.migrateCategory ?? fallback.migrateCategory,
    migrateRemark: domain.migrateRemark ?? fallback.migrateRemark,
    migrateAuthor: domain.migrateAuthor ?? fallback.migrateAuthor,
    migrateReadConfig: domain.migrateReadConfig ?? fallback.migrateReadConfig,
    deleteDownloadedChapters: domain.deleteDownloadedChapters ?? fallback.deleteDownloadedChapters
  };
}

export class ChangeSourceSettingsGatewayImpl implements ChangeSourceSettingsGateway {
  get currentSettings(): ChangeSourceSettings {
    return toDomainSettings(appContainer().changeSourceSettings.current());
  }

  get settings(): Promise<ChangeSourceSettings> {
    return this.loadSettings();
  }

  async update(transform: (value: ChangeSourceSettings) => ChangeSourceSettings): Promise<void> {
    const repo: ChangeSourceSettingsRepository = appContainer().changeSourceSettings;
    await repo.load(appContext());
    const local: LocalChangeSourceSettings = repo.current();
    const nextDomain: ChangeSourceSettings = transform(toDomainSettings(local));
    await repo.save(appContext(), toLocalSettings(nextDomain, local));
  }

  async setMigrationOptions(options: ChangeSourceMigrationOptions): Promise<void> {
    await appContainer().changeSourceSettings.setMigrationOptions(appContext(), options);
  }

  private async loadSettings(): Promise<ChangeSourceSettings> {
    const repo: ChangeSourceSettingsRepository = appContainer().changeSourceSettings;
    await repo.load(appContext());
    return toDomainSettings(repo.current());
  }
}
