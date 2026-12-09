import { Context } from '@kit.AbilityKit';
import { LocalPreferencesKeys, LocalPreferencesRepository } from '../local/LocalPreferencesRepository';
import { ChangeSourceMigrationOptions } from '../../domain/usecase/ChangeSourceSearchUseCase';

/**
 * 换源设置，逐字段对齐上游 `domain/model/settings/ChangeSourceSettings.kt`。
 *
 * 上游把换源相关的六个字段放在 `AppConfigStore` 的 DataStore 里，由
 * `data/repository/ChangeSourceSettingsRepository.kt` 读写：
 *   `:49` `searchScope = compatDsString(LocalPreferencesKeys.CHANGE_SOURCE_SEARCH_SCOPE.name).orEmpty()`
 *   `:50` `checkAuthor = compatDsBoolean(...CHANGE_SOURCE_CHECK_AUTHOR.name) ?: false`
 *   `:51` `loadInfo = compatDsBoolean(...CHANGE_SOURCE_LOAD_INFO.name) ?: false`
 *   `:52` `loadToc = compatDsBoolean(...CHANGE_SOURCE_LOAD_TOC.name) ?: false`
 *   `:53` `loadWordCount = compatDsBoolean(...CHANGE_SOURCE_LOAD_WORD_COUNT.name) ?: false`
 *
 * 本地没有 `AppConfigStore` 这一层，但已有 `LocalPreferencesRepository`（库名
 * `local_ui_status`，键名与上游 `LocalPreferencesKeys` 逐字相同），正好承载这五个键。
 * 迁移选项那一组（`migrateChapters` 等九个）仍由 `ChangeSourceSearchUseCase` 的内存字段承载，
 * 上游 `setMigrationOptions` 也只是写进同一个 DataStore，语义是「下次打开面板时的初始值」，
 * 与本文件的五个开关不重叠。
 *
 * 五个开关的语义（上游 `ChangeSourceSearchUseCase.kt:205-235`）：
 *   · `checkAuthor`  —— 搜索结果按作者过滤（`:171` 的 `author = if (checkAuthor) bookAuthor else ""`，
 *                      配合 `:216-218` 的 filter：名字必须相等，checkAuthor 时作者还必须包含传入的作者）
 *   · `loadInfo`     —— 候选书 `tocUrl` 为空时要不要再请求详情页（`:265-267`）
 *   · `loadToc`      —— 要不要拉完整目录（`:267`）
 *   · `loadWordCount`—— 要不要拉目录后再取一章正文算字数（`:270-274` 与 `:313-362`）
 * 三者任一为真时上游会走 `loadBookInfo`（`:227`），全为假时只把搜索结果原样交给 UI。
 */
export interface ChangeSourceSettings {
  /** 换源时的搜索范围，编码格式同搜索页（`SearchScopeCodec`），空串=全部源。 */
  searchScope: string;
  /** 搜索时用作者过滤。上游默认 false。 */
  checkAuthor: boolean;
  /** 候选书缺 tocUrl 时加载详情。上游默认 false。 */
  loadInfo: boolean;
  /** 加载完整目录。上游默认 false。 */
  loadToc: boolean;
  /** 加载章节字数（影响结果排序）。上游默认 false。 */
  loadWordCount: boolean;
  /** 迁移章节。上游默认 true，且面板不展示（`ChangeSourceMigrationOptionsSheet.kt:106`）。 */
  migrateChapters: boolean;
  /** 迁移阅读进度（上游字段名 `migrateReadingProgress`）。上游默认 true。 */
  migrateReadingProgress: boolean;
  /** 迁移分组与排序。上游默认 true。 */
  migrateGroup: boolean;
  /** 迁移自定义封面。上游默认 true。 */
  migrateCover: boolean;
  /** 迁移分类与标签。上游默认 true。 */
  migrateCategory: boolean;
  /** 迁移备注与自定义简介。上游默认 true。 */
  migrateRemark: boolean;
  /** 迁移作者。上游默认 true。 */
  migrateAuthor: boolean;
  /** 迁移阅读设置。上游默认 true。 */
  migrateReadConfig: boolean;
  /** 迁移完成后删除已下载章节。上游默认 false。 */
  deleteDownloadedChapters: boolean;
}

/** 默认值与上游 `ChangeSourceSettings.kt:6-10` 的构造默认参数逐项一致。 */
export const DEFAULT_CHANGE_SOURCE_SETTINGS: ChangeSourceSettings = {
  searchScope: '',
  checkAuthor: false,
  loadInfo: false,
  loadToc: false,
  loadWordCount: false,
  migrateChapters: true,
  migrateReadingProgress: true,
  migrateGroup: true,
  migrateCover: true,
  migrateCategory: true,
  migrateRemark: true,
  migrateAuthor: true,
  migrateReadConfig: true,
  deleteDownloadedChapters: false
};

/**
 * 迁移开关九个键，逐条照抄上游 `ChangeSourceSettingsRepository.kt:100-108`
 * （仓库内私有常量，不在 `LocalPreferencesKeys` 里）。
 */
export class ChangeSourceMigrationKeys {
  static readonly migrateChapters: string = 'migrateChapters';
  static readonly migrateReadingProgress: string = 'migrateReadingProgress';
  static readonly migrateGroup: string = 'migrateGroup';
  static readonly migrateCover: string = 'migrateCover';
  static readonly migrateCategory: string = 'migrateCategory';
  static readonly migrateRemark: string = 'migrateRemark';
  static readonly migrateAuthor: string = 'migrateAuthor';
  static readonly migrateReadConfig: string = 'migrateReadConfig';
  static readonly deleteDownloadedChapters: string = 'deleteDownloadedChapters';
}

/** 值拷贝，避免 @State 与静态缓存共享同一对象引用。 */
export function copyChangeSourceSettings(settings: ChangeSourceSettings): ChangeSourceSettings {
  return {
    searchScope: settings.searchScope,
    checkAuthor: settings.checkAuthor,
    loadInfo: settings.loadInfo,
    loadToc: settings.loadToc,
    loadWordCount: settings.loadWordCount,
    migrateChapters: settings.migrateChapters,
    migrateReadingProgress: settings.migrateReadingProgress,
    migrateGroup: settings.migrateGroup,
    migrateCover: settings.migrateCover,
    migrateCategory: settings.migrateCategory,
    migrateRemark: settings.migrateRemark,
    migrateAuthor: settings.migrateAuthor,
    migrateReadConfig: settings.migrateReadConfig,
    deleteDownloadedChapters: settings.deleteDownloadedChapters
  };
}

/** 把设置里的九个迁移开关抽成 `ChangeSourceMigrationOptions`（执行端只认这个形状）。 */
export function migrationOptionsOf(settings: ChangeSourceSettings): ChangeSourceMigrationOptions {
  return {
    migrateChapters: settings.migrateChapters,
    migrateProgress: settings.migrateReadingProgress,
    migrateGroup: settings.migrateGroup,
    migrateCover: settings.migrateCover,
    migrateCategory: settings.migrateCategory,
    migrateRemark: settings.migrateRemark,
    migrateAuthor: settings.migrateAuthor,
    migrateReadConfig: settings.migrateReadConfig,
    deleteDownloadedChapters: settings.deleteDownloadedChapters
  };
}

/** 反向：把一份迁移选项并回设置（`setMigrationOptions` 用）。 */
export function withMigrationOptions(settings: ChangeSourceSettings,
  options: ChangeSourceMigrationOptions): ChangeSourceSettings {
  const next = copyChangeSourceSettings(settings);
  next.migrateChapters = options.migrateChapters;
  next.migrateReadingProgress = options.migrateProgress;
  next.migrateGroup = options.migrateGroup;
  next.migrateCover = options.migrateCover;
  next.migrateCategory = options.migrateCategory;
  next.migrateRemark = options.migrateRemark;
  next.migrateAuthor = options.migrateAuthor;
  next.migrateReadConfig = options.migrateReadConfig;
  next.deleteDownloadedChapters = options.deleteDownloadedChapters;
  return next;
}

export class ChangeSourceSettingsRepository {
  private readonly localPreferences: LocalPreferencesRepository;

  /** 构造注入：依赖由 `di/AppContainer` 装配（对齐上游 Koin `single { XxxRepository(get()) }`）。 */
  constructor(localPreferences: LocalPreferencesRepository) {
    this.localPreferences = localPreferences;
  }

  private cached: ChangeSourceSettings = DEFAULT_CHANGE_SOURCE_SETTINGS;

  /**
   * 读当前设置。未 load 过时返回默认值，与上游 `AppConfigStore.preferences` 在
   * 首次访问前给出空 Preferences 的行为一致。
   */
  current(): ChangeSourceSettings {
    return this.cached;
  }

  /** 打开偏好库并把五个键读进内存缓存。多次调用幂等。 */
  async load(context: Context): Promise<void> {
    await this.localPreferences.load(context);
    this.cached = {
      searchScope: this.localPreferences.getString(
        LocalPreferencesKeys.CHANGE_SOURCE_SEARCH_SCOPE, ''),
      checkAuthor: this.localPreferences.getBoolean(
        LocalPreferencesKeys.CHANGE_SOURCE_CHECK_AUTHOR, false),
      loadInfo: this.localPreferences.getBoolean(
        LocalPreferencesKeys.CHANGE_SOURCE_LOAD_INFO, false),
      loadToc: this.localPreferences.getBoolean(
        LocalPreferencesKeys.CHANGE_SOURCE_LOAD_TOC, false),
      loadWordCount: this.localPreferences.getBoolean(
        LocalPreferencesKeys.CHANGE_SOURCE_LOAD_WORD_COUNT, false),
      migrateChapters: this.localPreferences.getBoolean(
        ChangeSourceMigrationKeys.migrateChapters, true),
      migrateReadingProgress: this.localPreferences.getBoolean(
        ChangeSourceMigrationKeys.migrateReadingProgress, true),
      migrateGroup: this.localPreferences.getBoolean(
        ChangeSourceMigrationKeys.migrateGroup, true),
      migrateCover: this.localPreferences.getBoolean(
        ChangeSourceMigrationKeys.migrateCover, true),
      migrateCategory: this.localPreferences.getBoolean(
        ChangeSourceMigrationKeys.migrateCategory, true),
      migrateRemark: this.localPreferences.getBoolean(
        ChangeSourceMigrationKeys.migrateRemark, true),
      migrateAuthor: this.localPreferences.getBoolean(
        ChangeSourceMigrationKeys.migrateAuthor, true),
      migrateReadConfig: this.localPreferences.getBoolean(
        ChangeSourceMigrationKeys.migrateReadConfig, true),
      deleteDownloadedChapters: this.localPreferences.getBoolean(
        ChangeSourceMigrationKeys.deleteDownloadedChapters, false)
    };
  }

  /**
   * 改一个字段并落盘，对齐上游 `ChangeSourceSettingsRepository.update(transform)`：
   * 先算新值、写入偏好、再更新内存缓存，这样调用方拿到的 `current()` 立刻是新值。
   */
  async update(
    context: Context, transform: (settings: ChangeSourceSettings) => ChangeSourceSettings
  ): Promise<ChangeSourceSettings> {
    const next = transform(copyChangeSourceSettings(this.cached));
    await this.write(context, next);
    this.cached = next;
    return next;
  }

  /**
   * 只写九个迁移开关，对齐上游 `ChangeSourceSettingsRepository.kt:33-47 setMigrationOptions`。
   *
   * 上游用 `AppConfigStore.putAll`（异步、不等待），语义是「下次打开面板时的初始值」；
   * 本地偏好库没有「只写差异键」的批量入口，这里走一次 `update`，
   * 效果相同且能拿到失败。
   */
  async setMigrationOptions(context: Context,
    options: ChangeSourceMigrationOptions): Promise<void> {
    await this.update(context, (current: ChangeSourceSettings) =>
      withMigrationOptions(current, options));
  }

  /** 直接写一整份设置（备份还原用）。 */
  async save(context: Context, settings: ChangeSourceSettings): Promise<void> {
    await this.write(context, settings);
    this.cached = copyChangeSourceSettings(settings);
  }

  private async write(context: Context, settings: ChangeSourceSettings): Promise<void> {
    await this.localPreferences.putString(
      context, LocalPreferencesKeys.CHANGE_SOURCE_SEARCH_SCOPE, settings.searchScope);
    await this.localPreferences.putBoolean(
      context, LocalPreferencesKeys.CHANGE_SOURCE_CHECK_AUTHOR, settings.checkAuthor);
    await this.localPreferences.putBoolean(
      context, LocalPreferencesKeys.CHANGE_SOURCE_LOAD_INFO, settings.loadInfo);
    await this.localPreferences.putBoolean(
      context, LocalPreferencesKeys.CHANGE_SOURCE_LOAD_TOC, settings.loadToc);
    await this.localPreferences.putBoolean(
      context, LocalPreferencesKeys.CHANGE_SOURCE_LOAD_WORD_COUNT, settings.loadWordCount);
    await this.localPreferences.putBoolean(
      context, ChangeSourceMigrationKeys.migrateChapters, settings.migrateChapters);
    await this.localPreferences.putBoolean(
      context, ChangeSourceMigrationKeys.migrateReadingProgress, settings.migrateReadingProgress);
    await this.localPreferences.putBoolean(
      context, ChangeSourceMigrationKeys.migrateGroup, settings.migrateGroup);
    await this.localPreferences.putBoolean(
      context, ChangeSourceMigrationKeys.migrateCover, settings.migrateCover);
    await this.localPreferences.putBoolean(
      context, ChangeSourceMigrationKeys.migrateCategory, settings.migrateCategory);
    await this.localPreferences.putBoolean(
      context, ChangeSourceMigrationKeys.migrateRemark, settings.migrateRemark);
    await this.localPreferences.putBoolean(
      context, ChangeSourceMigrationKeys.migrateAuthor, settings.migrateAuthor);
    await this.localPreferences.putBoolean(
      context, ChangeSourceMigrationKeys.migrateReadConfig, settings.migrateReadConfig);
    await this.localPreferences.putBoolean(
      context, ChangeSourceMigrationKeys.deleteDownloadedChapters,
      settings.deleteDownloadedChapters);
  }
}
