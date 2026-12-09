import { LocalPreferencesKeys, LocalPreferencesRepository } from '../local/LocalPreferencesRepository';
import { ExploreKind, ExploreKindParser } from '../../bookSource/ExploreKind';
import { appContainer } from '../../di/AppContainer';

/**
 * 发现主页（`pages/DiscoverPage.ets`）的偏好与纯函数层。
 *
 * 上游：`feature/explore/ExploreMainViewModel.kt`（238 行）。
 * 上游用 ViewModel + StateFlow 承载四件事，本地 ArkTS 没有 ViewModel，页面用 `@State`，
 * 于是把「不依赖 UI 的部分」抽到这一层：
 *   ① 三个偏好键的读写（`PreferKey.exploreMainContent / exploreMainSourceUrl / exploreMainKind`）；
 *   ② 四个顶层纯函数（`resolveExploreMainSource` / `loadableExploreMainKinds` /
 *      `exploreKindKey` / 分类选择映射的编解码），逐行照抄上游同名函数；
 *   ③ 分类列表的加载与代次校验（上游 `loadKinds`）。
 *
 * 上游 `exploreMainKind` 存的不是单个分类，而是「源 URL → 分类键」的映射，
 * 编码格式 `sourceUrl\u0000kindKey` 逐项以 `\u0001` 连接（`encodeExploreKindSelections`）。
 */

/** 分类选择映射的项间分隔符（上游 `encodeExploreKindSelections` 的 `joinToString('\u0001')`）。 */
const KIND_SELECTION_ITEM_SEPARATOR: string = '\u0001';
/** 源 URL 与分类键之间的分隔符（上游 `"$sourceUrl\u0000$kindKey"`）。 */
const KIND_SELECTION_FIELD_SEPARATOR: string = '\u0000';

/** 发现主页可选书源的一项。上游 `ExploreMainViewModel.kt:24` 的 `ExploreMainSourceItem`。 */
export interface ExploreMainSourceItem {
  url: string;
  name: string;
}

/** 分类加载结果（上游 `loadKinds` 的三种落点）。 */
export interface ExploreKindLoadResult {
  /** 成功时的分类列表；失败或空源时为空数组。 */
  kinds: ExploreKind[];
  /** 失败信息；空串表示成功。上游 `error.localizedMessage ?: error.toString()`。 */
  error: string;
}

export class ExploreMainSettings {
  /**
   * 选中的书源（上游 `ExploreMainViewModel.kt:150-160` 的 `resolveExploreMainSource`）。
   * 优先级：本次会话的手动选择 > 持久化值 > 列表第一项。
   * 手动选择必须仍在当前列表里才作数——书源被删或被关闭发现后要自动回落。
   */
  static resolveExploreMainSource(sources: ExploreMainSourceItem[], savedSourceUrl: string,
    overrideSourceUrl: string = ''): string {
    if (overrideSourceUrl.length > 0) {
      const matched = sources.find((item: ExploreMainSourceItem) => item.url === overrideSourceUrl);
      if (matched !== undefined) { return matched.url; }
    }
    const saved = sources.find((item: ExploreMainSourceItem) => item.url === savedSourceUrl);
    if (saved !== undefined) { return saved.url; }
    return sources.length > 0 ? sources[0].url : '';
  }

  /**
   * 可放进 pager 的分类（上游 `ExploreMainViewModel.kt:162-168` 的 `loadableExploreMainKinds`）。
   * 只有 `type == url` 且 url 非空的分类能翻页——button/toggle/select/text 是交互控件，不是分类页。
   * 同 (title, url) 去重，保留首次出现。
   */
  static loadableExploreMainKinds(kinds: ExploreKind[]): ExploreKind[] {
    const result: ExploreKind[] = [];
    const seen: Set<string> = new Set<string>();
    for (const kind of kinds) {
      if (kind.type !== 'url') { continue; }
      if (kind.url === undefined || kind.url === null || kind.url.length === 0) { continue; }
      const key = `${kind.title}\u0000${kind.url}`;
      if (seen.has(key)) { continue; }
      seen.add(key);
      result.push(kind);
    }
    return result;
  }

  /**
   * 分类的稳定键（上游 `exploreKindKey`）：`"<标题长度>:<标题>:<url>"`。
   * 带上长度是为了让「标题里含冒号」也不会与 url 混淆。
   */
  static exploreKindKey(kind: ExploreKind): string {
    return `${kind.title.length}:${kind.title}:${kind.url}`;
  }

  /** 编码分类选择映射（上游 `encodeExploreKindSelections`）。 */
  static encodeExploreKindSelections(selections: Map<string, string>): string {
    const parts: string[] = [];
    selections.forEach((kindKey: string, sourceUrl: string) => {
      parts.push(`${sourceUrl}${KIND_SELECTION_FIELD_SEPARATOR}${kindKey}`);
    });
    return parts.join(KIND_SELECTION_ITEM_SEPARATOR);
  }

  /**
   * 解析分类选择映射（上游 `parseExploreKindSelections`）。
   * 分隔符位置非法（源 URL 或分类键为空）的项整项丢弃，不抛异常。
   */
  static parseExploreKindSelections(raw: string): Map<string, string> {
    const result: Map<string, string> = new Map<string, string>();
    if (raw.length === 0) { return result; }
    const entries = raw.split(KIND_SELECTION_ITEM_SEPARATOR);
    for (const entry of entries) {
      const index = entry.indexOf(KIND_SELECTION_FIELD_SEPARATOR);
      if (index <= 0 || index === entry.length - 1) { continue; }
      result.set(entry.substring(0, index), entry.substring(index + 1));
    }
    return result;
  }

  /** 读三个偏好键（调用前须已 `LocalPreferencesRepository.load`）。 */
  static load(): ExploreMainPreferences {
    return {
      showContent: appContainer().localPreferences.getBoolean(LocalPreferencesKeys.EXPLORE_MAIN_CONTENT, false),
      savedSourceUrl: appContainer().localPreferences.getString(LocalPreferencesKeys.EXPLORE_MAIN_SOURCE_URL, ''),
      kindSelections: ExploreMainSettings.parseExploreKindSelections(
        appContainer().localPreferences.getString(LocalPreferencesKeys.EXPLORE_MAIN_KIND, ''))
    };
  }

  /** 写「是否停在内容模式」（上游 `ShowContent` 分支的 `putBoolean`）。 */
  static async saveShowContent(context: Context, enabled: boolean): Promise<void> {
    try {
      await appContainer().localPreferences.putBoolean(context, LocalPreferencesKeys.EXPLORE_MAIN_CONTENT, enabled);
    } catch (error) {
      console.error(`发现主页模式保存失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /** 写选中书源（上游 `SelectSource` 分支的 `putString`）。 */
  static async saveSourceUrl(context: Context, sourceUrl: string): Promise<void> {
    try {
      await appContainer().localPreferences.putString(context, LocalPreferencesKeys.EXPLORE_MAIN_SOURCE_URL, sourceUrl);
    } catch (error) {
      console.error(`发现主页书源保存失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /** 写分类选择映射（上游 `SelectKind` 分支的 `putString`）。 */
  static async saveKindSelections(context: Context, selections: Map<string, string>): Promise<void> {
    try {
      await appContainer().localPreferences.putString(context, LocalPreferencesKeys.EXPLORE_MAIN_KIND,
        ExploreMainSettings.encodeExploreKindSelections(selections));
    } catch (error) {
      console.error(`发现主页分类保存失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /**
   * 解析某源的分类（上游 `loadKinds` 里 `repository.getSourceExploreKinds(sourceUrl)`）。
   * 上游把异常写成 `kindsError`，本地同样不抛：失败时返回带 error 的结果。
   * 走 `parseForSourceAsync`，整体 `@js:` 的 exploreUrl 用受控运行时求值（与上游 `evalJS` 同路）。
   */
  static async loadKinds(sourceUrl: string): Promise<ExploreKindLoadResult> {
    if (sourceUrl.length === 0) { return { kinds: [], error: '' }; }
    try {
      const kinds: ExploreKind[] = await ExploreKindParser.parseForSourceAsync(sourceUrl);
      return { kinds: kinds, error: '' };
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      return { kinds: [], error: message };
    }
  }
}

/** 三个偏好键的读取结果。 */
export interface ExploreMainPreferences {
  showContent: boolean;
  savedSourceUrl: string;
  kindSelections: Map<string, string>;
}
