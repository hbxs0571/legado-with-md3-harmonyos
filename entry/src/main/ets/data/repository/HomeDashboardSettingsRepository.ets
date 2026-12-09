import { preferences } from '@kit.ArkData';
import { LocalPreferencesKeys, LocalPreferencesRepository } from '../local/LocalPreferencesRepository';

/**
 * 首页分区（本文件内用驼峰联合类型表达，落盘口径与上游逐字一致）。
 *
 * 上游 `domain/model/HomeDashboard.kt:21-27` 的 `HomeDashboardSection` 是带
 * `storageValue` 的枚举：`RecentBook("recent_book")` / `TotalReadBooks("total_read_books")` /
 * `TotalReadTime("total_read_time")` / `RecentBooks("recent_books")` /
 * `DailyGoal("daily_goal")` / `WebDavBackup("webdav_backup")`。
 * 本地不引入枚举（UI 侧已按联合类型写死判断），改用下面两张表互转，
 * 保证落盘字符串与上游相同——这样 Android 备份里的 `home_dashboard_sections` 能直接读。
 */
export type HomeDashboardSection = 'recentBook' | 'totalBooks' | 'totalTime' | 'recentBooks' | 'dailyGoal' | 'backup';

export const HOME_DASHBOARD_SECTIONS: HomeDashboardSection[] = [
  'recentBook', 'totalBooks', 'totalTime', 'recentBooks', 'dailyGoal', 'backup'
];

/** 上游 `HomeDashboardSection.storageValue` 的六个取值，顺序与枚举声明一致。 */
const SECTION_STORAGE_VALUES: string[] = [
  'recent_book', 'total_read_books', 'total_read_time', 'recent_books', 'daily_goal', 'webdav_backup'
];

/** 本地分区 → 上游 `storageValue`；认不出时返回空串（调用方过滤掉）。 */
export function homeDashboardSectionStorageValue(section: HomeDashboardSection): string {
  const index: number = HOME_DASHBOARD_SECTIONS.indexOf(section);
  return index >= 0 ? SECTION_STORAGE_VALUES[index] : '';
}

/** 上游 `storageValue` → 本地分区；认不出时返回 undefined。 */
export function homeDashboardSectionFromStorage(value: string): HomeDashboardSection | undefined {
  const index: number = SECTION_STORAGE_VALUES.indexOf(value);
  return index >= 0 ? HOME_DASHBOARD_SECTIONS[index] : undefined;
}

/** 上游 `DEFAULT_HOME_DASHBOARD_SECTIONS.joinToString(",")`：六段全开。 */
const DEFAULT_SECTIONS_STORAGE: string = SECTION_STORAGE_VALUES.join(',');

// 与上游 domain/model/HomeDashboard.kt:47-48 同名同值，读取时 coerceIn(1, MAX)。
export const DEFAULT_DAILY_READING_GOAL_MINUTES: number = 30;
export const MAX_DAILY_READING_GOAL_MINUTES: number = 24 * 60;

/** 早期本地库名与键名，仅用于一次性迁移到 `local_ui_status`。 */
const LEGACY_PREFERENCES_NAME: string = 'legado_home_dashboard';
const LEGACY_READING_GOAL_KEY: string = 'dailyReadingGoalMinutes';
const LEGACY_VISIBLE_SECTIONS_KEY: string = 'visibleSections';
const LEGACY_MIGRATED_KEY: string = '__home_dashboard_migrated_to_local_ui_status';

/**
 * 首页看板的四项本地设置，对齐上游 `data/repository/HomeDashboardRepository.kt` 里
 * 走 `SettingsRepository`（即 `local_ui_status` 库）的那四个键：
 * `daily_reading_goal_minutes` / `home_source_set_url` / `home_dashboard_sections`。
 *
 * 与上游的两处口径差，都在本文件里收口：
 * 1. 上游把 `HomeDashboardSection` 存成 `storageValue`（下划线），本地 UI 用驼峰联合类型，
 *    由 `homeDashboardSectionStorageValue` / `homeDashboardSectionFromStorage` 互转；
 * 2. 早期本地把这两个键写在 `legado_home_dashboard` 库里（键名 `dailyReadingGoalMinutes`、
 *    `visibleSections` 带 `v1:` 前缀）。首次访问时搬一次并置标记，
 *    搬完不再读旧库——语义对齐 `LocalUiStatusMigration` 的「搬一次、留标记」。
 */
export class HomeDashboardSettingsRepository {
  private readonly localPreferences: LocalPreferencesRepository;
  private legacyChecked: boolean = false;

  constructor(localPreferences: LocalPreferencesRepository) {
    this.localPreferences = localPreferences;
  }

  /** 上游 `observeDailyGoal(defaultValue)` 的读取侧；未存过时返回 `defaultValue`。 */
  async loadReadingGoal(context: Context, defaultValue: number = DEFAULT_DAILY_READING_GOAL_MINUTES): Promise<number> {
    await this.migrateLegacy(context);
    await this.localPreferences.load(context);
    const minutes: number = this.localPreferences.getInt(LocalPreferencesKeys.DAILY_READING_GOAL_MINUTES, defaultValue);
    return Math.min(MAX_DAILY_READING_GOAL_MINUTES, Math.max(1, Math.floor(minutes)));
  }

  /** 上游 `updateDailyGoal(minutes)`。 */
  async saveReadingGoal(context: Context, minutes: number): Promise<void> {
    const clamped: number = Math.min(MAX_DAILY_READING_GOAL_MINUTES, Math.max(1, Math.floor(minutes)));
    await this.localPreferences.putInt(context, LocalPreferencesKeys.DAILY_READING_GOAL_MINUTES, clamped);
  }

  /** 上游 `observeVisibleSections()`：空串/认不出时回落全集，与 `fromStorage` 的 `ifEmpty` 一致。 */
  async load(context: Context): Promise<HomeDashboardSection[]> {
    await this.migrateLegacy(context);
    await this.localPreferences.load(context);
    const stored: string = this.localPreferences.getString(
      LocalPreferencesKeys.HOME_DASHBOARD_SECTIONS, DEFAULT_SECTIONS_STORAGE);
    if (stored.trim().length === 0) { return []; }
    const picked: HomeDashboardSection[] = [];
    stored.split(',').forEach((raw: string) => {
      const section: HomeDashboardSection | undefined = homeDashboardSectionFromStorage(raw.trim());
      if (section !== undefined && !picked.includes(section)) { picked.push(section); }
    });
    // 上游 `ifEmpty { entries.toSet() }`：一个都认不出时回落全集。
    return picked.length > 0 ? picked : [...HOME_DASHBOARD_SECTIONS];
  }

  /** 上游 `updateVisibleSections(sections)`：按枚举声明顺序拼接，不是按传入顺序。 */
  async save(context: Context, visibleSections: HomeDashboardSection[]): Promise<void> {
    const values: string[] = [];
    HOME_DASHBOARD_SECTIONS.forEach((section: HomeDashboardSection) => {
      if (visibleSections.includes(section)) {
        values.push(homeDashboardSectionStorageValue(section));
      }
    });
    await this.localPreferences.putString(
      context, LocalPreferencesKeys.HOME_DASHBOARD_SECTIONS, values.join(','));
  }

  /** 上游 `observeSelectedSourceSetUrl()`：空白回落 undefined。 */
  async loadSelectedSourceSetUrl(context: Context): Promise<string | undefined> {
    await this.migrateLegacy(context);
    await this.localPreferences.load(context);
    const url: string = this.localPreferences.getString(LocalPreferencesKeys.HOME_SOURCE_SET_URL, '');
    return url.trim().length > 0 ? url : undefined;
  }

  /** 上游 `updateSelectedSourceSetUrl(sourceUrl)`。 */
  async saveSelectedSourceSetUrl(context: Context, sourceUrl: string): Promise<void> {
    await this.localPreferences.putString(context, LocalPreferencesKeys.HOME_SOURCE_SET_URL, sourceUrl);
  }

  /**
   * 把早期 `legado_home_dashboard` 库里的两个键搬进 `local_ui_status`，只搬一次。
   * 目标键已有值时不覆盖（与 `migrateLegacyExploreKeys` 同口径）。
   */
  private async migrateLegacy(context: Context): Promise<void> {
    if (this.legacyChecked) { return; }
    this.legacyChecked = true;
    await this.localPreferences.load(context);
    if (this.localPreferences.getBoolean(LEGACY_MIGRATED_KEY, false)) { return; }
    try {
      const legacy = await preferences.getPreferences(context, LEGACY_PREFERENCES_NAME);
      const goal = await legacy.get(LEGACY_READING_GOAL_KEY, -1);
      if (typeof goal === 'number' && goal >= 0 &&
        this.localPreferences.getInt(LocalPreferencesKeys.DAILY_READING_GOAL_MINUTES, -1) === -1) {
        await this.localPreferences.putInt(context, LocalPreferencesKeys.DAILY_READING_GOAL_MINUTES, goal);
      }
      const sections = await legacy.get(LEGACY_VISIBLE_SECTIONS_KEY, '');
      if (typeof sections === 'string' && sections.startsWith('v1:') &&
        this.localPreferences.getString(LocalPreferencesKeys.HOME_DASHBOARD_SECTIONS, '') === '') {
        // 旧值是驼峰，转成上游 storageValue 再写。
        const converted: string[] = [];
        sections.substring(3).split(',').forEach((raw: string) => {
          const section: HomeDashboardSection = raw as HomeDashboardSection;
          if (HOME_DASHBOARD_SECTIONS.includes(section)) {
            converted.push(homeDashboardSectionStorageValue(section));
          }
        });
        await this.localPreferences.putString(
          context, LocalPreferencesKeys.HOME_DASHBOARD_SECTIONS, converted.join(','));
      }
    } catch (error) {
      // 旧库不存在是正常情况（全新安装），不阻断新库使用。
      console.info(`首页看板设置迁移：旧库不存在或读取失败 ${error instanceof Error ? error.message : String(error)}`);
    }
    await this.localPreferences.putBoolean(context, LEGACY_MIGRATED_KEY, true);
  }
}
