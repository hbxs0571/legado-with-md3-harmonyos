/**
 * `CoverSettingsGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/FeatureSettingsRepositories.kt`
 * 里的 `class CoverSettingsRepository : CoverSettingsGateway`。
 *
 * 上游三件套：
 * - `currentSettings` = `AppConfigStore.preferences.toCoverSettings()`
 * - `settings` = `AppConfigStore.preferencesFlow.map { it.toCoverSettings() }`
 * - `update(transform)` = `AppConfigStore.atomicUpdate(read, toPrefMap, transform)`
 *
 * 本地对应（`data/CoverSettingsRepository.ets`）：`get()` / `load(context)` / `save(context, x)`。
 *
 * **类型差异（必须映射，不能直接转发）**：本地 `data/CoverSettingsRepository.ets` 的
 * `CoverSettings` 与上游 `domain/model/settings/CoverSettings.kt` 不是同一个形状：
 * - 四个颜色字段本地是 `'#RRGGBB'` 字符串、上游是 ARGB `Int`
 *   （本地读写 preferences 时已经用 `coverColorToAndroidInt` / `androidIntToCoverColor` 互转）
 * - 本地多一个 `restrictCoverRatio`（对应上游 `PreferKey.coverRestrictRatio`，
 *   `domain/model/settings/CoverSettings.kt` 里没有这个字段，属于本地扩展）
 *
 * 所以这里在 `update` 里做双向映射：进 `transform` 前把本地形态转成上游形态，
 * 出 `transform` 后转回本地形态。
 */
import { CoverSettings as DomainCoverSettings } from '../../domain/model/settings/CoverSettings';
import {
  androidIntToCoverColor, coverColorToAndroidInt, CoverSettings, CoverSettingsRepository
} from '../../data/CoverSettingsRepository';
import { CoverSettingsGateway } from '../../domain/gateway/CoverSettingsGateway';
import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';

/** 本地 `CoverSettings` → 上游 `domain/model/settings/CoverSettings`。 */
function toDomainSettings(local: CoverSettings): DomainCoverSettings {
  return {
    loadOnlyOnWifi: local.loadOnlyOnWifi,
    useDefaultCover: local.useDefaultCover,
    showShadow: local.showShadow,
    showStroke: local.showStroke,
    useDefaultColor: local.useDefaultColor,
    textColor: coverColorToAndroidInt(local.textColor),
    shadowColor: coverColorToAndroidInt(local.shadowColor),
    showName: local.showName,
    showAuthor: local.showAuthor,
    textColorDark: coverColorToAndroidInt(local.textColorDark),
    shadowColorDark: coverColorToAndroidInt(local.shadowColorDark),
    showNameDark: local.showNameDark,
    showAuthorDark: local.showAuthorDark,
    infoOrientation: local.infoOrientation,
    exploreFilterState: local.exploreFilterState,
    defaultCover: local.defaultCover,
    defaultCoverDark: local.defaultCoverDark
  };
}

/** 上游 `domain/model/settings/CoverSettings` → 本地 `CoverSettings`（缺项保留原值）。 */
function toLocalSettings(domain: DomainCoverSettings, fallback: CoverSettings): CoverSettings {
  const color = (value: number | undefined, old: string): string => {
    return value === undefined ? old : androidIntToCoverColor(value);
  };
  return {
    showName: domain.showName ?? fallback.showName,
    showAuthor: domain.showAuthor ?? fallback.showAuthor,
    showNameDark: domain.showNameDark ?? fallback.showNameDark,
    showAuthorDark: domain.showAuthorDark ?? fallback.showAuthorDark,
    useDefaultColor: domain.useDefaultColor ?? fallback.useDefaultColor,
    textColor: color(domain.textColor, fallback.textColor),
    textColorDark: color(domain.textColorDark, fallback.textColorDark),
    showStroke: domain.showStroke ?? fallback.showStroke,
    showShadow: domain.showShadow ?? fallback.showShadow,
    shadowColor: color(domain.shadowColor, fallback.shadowColor),
    shadowColorDark: color(domain.shadowColorDark, fallback.shadowColorDark),
    infoOrientation: domain.infoOrientation ?? fallback.infoOrientation,
    loadOnlyOnWifi: domain.loadOnlyOnWifi ?? fallback.loadOnlyOnWifi,
    useDefaultCover: domain.useDefaultCover ?? fallback.useDefaultCover,
    // 上游没有这个字段，保留本地现值。
    restrictCoverRatio: fallback.restrictCoverRatio,
    exploreFilterState: domain.exploreFilterState ?? fallback.exploreFilterState,
    defaultCover: domain.defaultCover ?? fallback.defaultCover,
    defaultCoverDark: domain.defaultCoverDark ?? fallback.defaultCoverDark
  };
}

export class CoverSettingsGatewayImpl implements CoverSettingsGateway {
  get currentSettings(): DomainCoverSettings {
    return toDomainSettings(appContainer().coverSettings.get());
  }

  get settings(): Promise<DomainCoverSettings> {
    return this.loadSettings();
  }

  async update(transform: (value: DomainCoverSettings) => DomainCoverSettings): Promise<void> {
    const repo: CoverSettingsRepository = appContainer().coverSettings;
    const local: CoverSettings = repo.get();
    const nextDomain: DomainCoverSettings = transform(toDomainSettings(local));
    await repo.save(appContext(), toLocalSettings(nextDomain, local));
  }

  private async loadSettings(): Promise<DomainCoverSettings> {
    const repo: CoverSettingsRepository = appContainer().coverSettings;
    const local: CoverSettings = await repo.load(appContext());
    return toDomainSettings(local);
  }
}
