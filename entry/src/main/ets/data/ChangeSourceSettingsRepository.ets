import { Context } from '@kit.AbilityKit';
import { LocalPreferencesKeys, LocalPreferencesRepository } from './LocalPreferencesRepository';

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
 * 迁移选项那一组（`migrateChapters` 等九个）仍由 `ChangeSourceCoordinator` 的内存字段承载，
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
}

/** 默认值与上游 `ChangeSourceSettings.kt:6-10` 的构造默认参数逐项一致。 */
export const DEFAULT_CHANGE_SOURCE_SETTINGS: ChangeSourceSettings = {
  searchScope: '',
  checkAuthor: false,
  loadInfo: false,
  loadToc: false,
  loadWordCount: false
};

/** 值拷贝，避免 @State 与静态缓存共享同一对象引用。 */
export function copyChangeSourceSettings(settings: ChangeSourceSettings): ChangeSourceSettings {
  return {
    searchScope: settings.searchScope,
    checkAuthor: settings.checkAuthor,
    loadInfo: settings.loadInfo,
    loadToc: settings.loadToc,
    loadWordCount: settings.loadWordCount
  };
}

export class ChangeSourceSettingsRepository {
  private static cached: ChangeSourceSettings = DEFAULT_CHANGE_SOURCE_SETTINGS;

  /**
   * 读当前设置。未 load 过时返回默认值，与上游 `AppConfigStore.preferences` 在
   * 首次访问前给出空 Preferences 的行为一致。
   */
  static current(): ChangeSourceSettings {
    return ChangeSourceSettingsRepository.cached;
  }

  /** 打开偏好库并把五个键读进内存缓存。多次调用幂等。 */
  static async load(context: Context): Promise<void> {
    await LocalPreferencesRepository.load(context);
    ChangeSourceSettingsRepository.cached = {
      searchScope: LocalPreferencesRepository.getString(
        LocalPreferencesKeys.CHANGE_SOURCE_SEARCH_SCOPE, ''),
      checkAuthor: LocalPreferencesRepository.getBoolean(
        LocalPreferencesKeys.CHANGE_SOURCE_CHECK_AUTHOR, false),
      loadInfo: LocalPreferencesRepository.getBoolean(
        LocalPreferencesKeys.CHANGE_SOURCE_LOAD_INFO, false),
      loadToc: LocalPreferencesRepository.getBoolean(
        LocalPreferencesKeys.CHANGE_SOURCE_LOAD_TOC, false),
      loadWordCount: LocalPreferencesRepository.getBoolean(
        LocalPreferencesKeys.CHANGE_SOURCE_LOAD_WORD_COUNT, false)
    };
  }

  /**
   * 改一个字段并落盘，对齐上游 `ChangeSourceSettingsRepository.update(transform)`：
   * 先算新值、写入偏好、再更新内存缓存，这样调用方拿到的 `current()` 立刻是新值。
   */
  static async update(
    context: Context, transform: (settings: ChangeSourceSettings) => ChangeSourceSettings
  ): Promise<ChangeSourceSettings> {
    const next = transform(copyChangeSourceSettings(ChangeSourceSettingsRepository.cached));
    await ChangeSourceSettingsRepository.write(context, next);
    ChangeSourceSettingsRepository.cached = next;
    return next;
  }

  /** 直接写一整份设置（备份还原用）。 */
  static async save(context: Context, settings: ChangeSourceSettings): Promise<void> {
    await ChangeSourceSettingsRepository.write(context, settings);
    ChangeSourceSettingsRepository.cached = copyChangeSourceSettings(settings);
  }

  private static async write(context: Context, settings: ChangeSourceSettings): Promise<void> {
    await LocalPreferencesRepository.putString(
      context, LocalPreferencesKeys.CHANGE_SOURCE_SEARCH_SCOPE, settings.searchScope);
    await LocalPreferencesRepository.putBoolean(
      context, LocalPreferencesKeys.CHANGE_SOURCE_CHECK_AUTHOR, settings.checkAuthor);
    await LocalPreferencesRepository.putBoolean(
      context, LocalPreferencesKeys.CHANGE_SOURCE_LOAD_INFO, settings.loadInfo);
    await LocalPreferencesRepository.putBoolean(
      context, LocalPreferencesKeys.CHANGE_SOURCE_LOAD_TOC, settings.loadToc);
    await LocalPreferencesRepository.putBoolean(
      context, LocalPreferencesKeys.CHANGE_SOURCE_LOAD_WORD_COUNT, settings.loadWordCount);
  }
}
