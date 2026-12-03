import { preferences } from '@kit.ArkData';

/**
 * 通用本地 UI 状态偏好门面，对齐上游
 * `data/local/preferences/LocalPreferences.kt`（库定义 + 键表）与
 * `data/repository/SettingsRepository.kt`（读写门面）。
 *
 * 上游的容器是 `preferencesDataStore(name = "local_ui_status")`（`LocalPreferences.kt:13`），
 * 键由 `object LocalPreferencesKeys` 集中声明（`:15-79`）；读写经 `SettingsRepository`
 * 的 `getPreference(key, default)` / `updatePreference(key, value)` 统一走一遍。
 * 本地此前没有这层通用门面，每个页面各建一个按域命名的 preferences 库
 * （如探索页的 `legado_explore_layout`），键名虽然照抄上游，容器却是另一份。
 *
 * 本文件按上游形状补齐两件事：
 *   ① 库名统一为 `local_ui_status`，键名与上游逐字相同；
 *   ② 提供 `getInt/putInt/getString/putString/getBoolean/putBoolean` 通用读写，
 *      新增键只需在 `LocalPreferencesKeys` 里加一行，不必再建库。
 *
 * 迁移：早期版本把探索页三个键写在 `legado_explore_layout` 库里。`load()` 首次调用时
 * 若 `__local_ui_status_migrated_to_settings` 不为 true，就把旧库的值搬进新库并置位，
 * 对齐上游 `LocalUiStatusMigration`（`SettingsRepository.kt:44-59`）的「搬一次、留标记」语义。
 */

/** 上游 `LocalPreferences.kt:13` 的库名。 */
export const LOCAL_PREFERENCES_NAME: string = 'local_ui_status';

/** 早期本地库名，仅用于一次性迁移。 */
const LEGACY_EXPLORE_PREFERENCES_NAME: string = 'legado_explore_layout';

/**
 * 键表，对齐上游 `LocalPreferencesKeys`（`LocalPreferences.kt:15-79`）。
 * 只收录本地已落地的键；新增时照上游命名加在这里。
 */
export class LocalPreferencesKeys {
  /** 上游 `MIGRATED_TO_SETTINGS`：迁移完成标记。 */
  static readonly MIGRATED_TO_SETTINGS: string = '__local_ui_status_migrated_to_settings';
  /** 上游 `SHOW_THEME_REFACTOR_TIP`。 */
  static readonly SHOW_THEME_REFACTOR_TIP: string = 'show_theme_refactor_tip';
  /** 上游 `SEARCH_LAYOUT_MODE`：搜索结果页布局模式。 */
  static readonly SEARCH_LAYOUT_MODE: string = 'search_layout_mode';
  /** 上游 `SEARCH_SCOPE`：搜索范围。 */
  static readonly SEARCH_SCOPE: string = 'search_scope';
  /** 上游 `MATCH_MODE`：搜索匹配模式。 */
  static readonly MATCH_MODE: string = 'match_mode';
  /** 上游 `EXPLORE_LAYOUT_MODE`：探索结果页布局模式（0 列表 / 1 网格）。 */
  static readonly EXPLORE_LAYOUT_MODE: string = 'explore_layout_mode';
  /** 上游 `EXPLORE_LAYOUT_GRID_PORTRAIT`：竖屏网格列数。 */
  static readonly EXPLORE_LAYOUT_GRID_PORTRAIT: string = 'explore_layout_grid_portrait';
  /** 上游 `EXPLORE_LAYOUT_GRID_LANDSCAPE`：横屏网格列数。 */
  static readonly EXPLORE_LAYOUT_GRID_LANDSCAPE: string = 'explore_layout_grid_landscape';
  /**
   * 发现主页是否停在「内容」模式。上游 `PreferKey.kt:74` 的 `exploreMainContent`，
   * 容器是 DataStore `settingsRepository`；本地统一走这一层，键名逐字相同。
   */
  static readonly EXPLORE_MAIN_CONTENT: string = 'exploreMainContent';
  /** 发现主页上次选中的书源 URL。上游 `PreferKey.kt:75`。 */
  static readonly EXPLORE_MAIN_SOURCE_URL: string = 'exploreMainSourceUrl';
  /** 发现主页各源上次选中的分类（编码后的多源映射）。上游 `PreferKey.kt:76`。 */
  static readonly EXPLORE_MAIN_KIND: string = 'exploreMainKind';
  /** 上游 `READ_URL_IN_BROWSER`。 */
  static readonly READ_URL_IN_BROWSER: string = 'read_url_in_browser';
  /**
   * 阅读记录总开关。上游 `LocalPreferences.kt:54` 的 `ENABLE_READ_RECORD`，
   * 值就是字符串 `enableReadRecord`；本地原先另建 `legado_read_records` 库存成 `enabled`，
   * 键名与容器都与上游不同，备份带不过去，故统一到这一层。
   */
  static readonly ENABLE_READ_RECORD: string = 'enableReadRecord';
  /** 上游 `READ_RECORD_DISPLAY_MODE`：阅读记录页的展示模式（AGGREGATE/TIMELINE/LATEST）。 */
  static readonly READ_RECORD_DISPLAY_MODE: string = 'readRecordDisplayMode';
  /** 上游 `READ_RECORD_SKIP_DELETE_CONFIRM`：删除记录时「不再提醒」。 */
  static readonly READ_RECORD_SKIP_DELETE_CONFIRM: string = 'readRecordSkipDeleteConfirm';
  /** 上游 `READ_RECORD_ALIAS_DECISIONS`：作者为空的旧记录归属决定。 */
  static readonly READ_RECORD_ALIAS_DECISIONS: string = 'readRecordAliasDecisions';
  /**
   * 换源时是否用作者过滤搜索结果。上游 `LocalPreferences.kt:66` 的
   * `CHANGE_SOURCE_CHECK_AUTHOR = booleanPreferencesKey("changeSourceCheckAuthor")`。
   */
  static readonly CHANGE_SOURCE_CHECK_AUTHOR: string = 'changeSourceCheckAuthor';
  /** 换源时是否加载书籍详情。上游 `LocalPreferences.kt:67`。 */
  static readonly CHANGE_SOURCE_LOAD_INFO: string = 'changeSourceLoadInfo';
  /** 换源时是否加载目录。上游 `LocalPreferences.kt:68`。 */
  static readonly CHANGE_SOURCE_LOAD_TOC: string = 'changeSourceLoadToc';
  /** 换源时是否加载字数（影响结果排序）。上游 `LocalPreferences.kt:69`。 */
  static readonly CHANGE_SOURCE_LOAD_WORD_COUNT: string = 'changeSourceLoadWordCount';
  /** 换源时的搜索范围（与搜索页的 `SEARCH_SCOPE` 分开存）。上游 `LocalPreferences.kt:70`。 */
  static readonly CHANGE_SOURCE_SEARCH_SCOPE: string = 'changeSourceSearchScope';
  /** 首页每日阅读目标（分钟）。上游 `LocalPreferences.kt:49` 的 `DAILY_READING_GOAL_MINUTES`。 */
  static readonly DAILY_READING_GOAL_MINUTES: string = 'daily_reading_goal_minutes';
  /** 首页当前选中的书源集合。上游 `LocalPreferences.kt:55` 的 `HOME_SOURCE_SET_URL`。 */
  static readonly HOME_SOURCE_SET_URL: string = 'home_source_set_url';
  /** 首页可见分区（逗号连接的 storageValue）。上游 `LocalPreferences.kt:56` 的 `HOME_DASHBOARD_SECTIONS`。 */
  static readonly HOME_DASHBOARD_SECTIONS: string = 'home_dashboard_sections';
}

export class LocalPreferencesRepository {
  private store: preferences.Preferences | undefined = undefined;
  private migrating: Promise<void> | undefined = undefined;

  /** 取库句柄；未 load 过时返回 undefined（读侧退化为默认值，与上游 requireCore 前的行为一致）。 */
  private current(): preferences.Preferences | undefined {
    return this.store;
  }

  /**
   * 打开库并完成一次性迁移。多次调用只真正执行一次；
   * 与 `load` 并发时复用同一个 Promise，避免重复迁移。
   */
  async load(context: Context): Promise<void> {
    if (this.store !== undefined) { return; }
    const running = this.migrating;
    if (running !== undefined) {
      await running;
      return;
    }
    const task: Promise<void> = this.openAndMigrate(context);
    this.migrating = task;
    try {
      await task;
    } finally {
      this.migrating = undefined;
    }
  }

  private async openAndMigrate(context: Context): Promise<void> {
    const store = await preferences.getPreferences(context, LOCAL_PREFERENCES_NAME);
    this.store = store;
    await this.migrateLegacyExploreKeys(context, store);
  }

  /**
   * 把早期 `legado_explore_layout` 库里的三个键搬进新库。
   * 语义对齐上游 `LocalUiStatusMigration`：已有值不覆盖、搬完置位标记。
   */
  private async migrateLegacyExploreKeys(context: Context,
    store: preferences.Preferences): Promise<void> {
    const migrated = store.getSync(LocalPreferencesKeys.MIGRATED_TO_SETTINGS, false) as boolean;
    if (migrated) { return; }
    try {
      const legacy = await preferences.getPreferences(context, LEGACY_EXPLORE_PREFERENCES_NAME);
      const mode = legacy.getSync(LocalPreferencesKeys.EXPLORE_LAYOUT_MODE, -1) as number;
      const portrait = legacy.getSync(LocalPreferencesKeys.EXPLORE_LAYOUT_GRID_PORTRAIT, -1) as number;
      const landscape = legacy.getSync(LocalPreferencesKeys.EXPLORE_LAYOUT_GRID_LANDSCAPE, -1) as number;
      if (mode >= 0 && store.getSync(LocalPreferencesKeys.EXPLORE_LAYOUT_MODE, -1) === -1) {
        await store.put(LocalPreferencesKeys.EXPLORE_LAYOUT_MODE, mode);
      }
      if (portrait >= 0 &&
        (store.getSync(LocalPreferencesKeys.EXPLORE_LAYOUT_GRID_PORTRAIT, -1) as number) === -1) {
        await store.put(LocalPreferencesKeys.EXPLORE_LAYOUT_GRID_PORTRAIT, portrait);
      }
      if (landscape >= 0 &&
        (store.getSync(LocalPreferencesKeys.EXPLORE_LAYOUT_GRID_LANDSCAPE, -1) as number) === -1) {
        await store.put(LocalPreferencesKeys.EXPLORE_LAYOUT_GRID_LANDSCAPE, landscape);
      }
    } catch (error) {
      // 旧库不存在是正常情况（全新安装），不阻断新库使用
      console.info(`本地 UI 状态迁移：旧库不存在或读取失败 ${error instanceof Error ? error.message : String(error)}`);
    }
    await store.put(LocalPreferencesKeys.MIGRATED_TO_SETTINGS, true);
    await store.flush();
  }

  /** 同步读 int；未 load 时返回默认值（对齐上游 `getPreference(key, default)` 的回落语义）。 */
  getInt(key: string, defaultValue: number): number {
    const store = this.current();
    if (store === undefined) { return defaultValue; }
    return store.getSync(key, defaultValue) as number;
  }

  /** 同步读 string。 */
  getString(key: string, defaultValue: string): string {
    const store = this.current();
    if (store === undefined) { return defaultValue; }
    return store.getSync(key, defaultValue) as string;
  }

  /** 同步读 boolean。 */
  getBoolean(key: string, defaultValue: boolean): boolean {
    const store = this.current();
    if (store === undefined) { return defaultValue; }
    return store.getSync(key, defaultValue) as boolean;
  }

  /** 写 int 并落盘（对齐上游 `updatePreference`：先落盘再让读侧可见）。 */
  async putInt(context: Context, key: string, value: number): Promise<void> {
    const store = await this.require(context);
    await store.put(key, value);
    await store.flush();
  }

  /** 写 string 并落盘。 */
  async putString(context: Context, key: string, value: string): Promise<void> {
    const store = await this.require(context);
    await store.put(key, value);
    await store.flush();
  }

  /** 写 boolean 并落盘。 */
  async putBoolean(context: Context, key: string, value: boolean): Promise<void> {
    const store = await this.require(context);
    await store.put(key, value);
    await store.flush();
  }

  /** 批量写多个 int 键，只 flush 一次（探索页「布局模式 + 列数」同批写入）。 */
  async putInts(context: Context, values: Map<string, number>): Promise<void> {
    const store = await this.require(context);
    values.forEach((value: number, key: string) => {
      store.putSync(key, value);
    });
    await store.flush();
  }

  private async require(context: Context): Promise<preferences.Preferences> {
    await this.load(context);
    const store = this.current();
    if (store === undefined) {
      throw new Error('LocalPreferencesRepository 未初始化');
    }
    return store;
  }
}
