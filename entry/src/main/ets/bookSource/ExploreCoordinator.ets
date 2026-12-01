// 发现协调器（P7）：exploreUrl 四写法解析 + 分类发现结果抓取。
// 对齐上游 WebBook.exploreBookAwait（WebBook.kt:107-145）与 BookSourceExtensions.exploreKinds。
import { BookSource } from '@legado/sourceengine';
import { BookSource as LocalBookSource } from '../model/BookSource';
import { BookSourceRepository } from '../data/BookSourceRepository';
import { LegadoSourceMapper } from './LegadoSourceMapper';
import { WebBookService } from './WebBookService';
import { ExploreMenuParser, ExploreMenu } from './ExploreMenuParser';
import { SearchBookItem } from './SourceModels';

export interface ExploreOutcome {
  sourceUrl: string;
  books: SearchBookItem[];
  error: string;        // 空串表示成功
}

export class ExploreCoordinator {
  /** 有发现能力的源：启用发现 + exploreUrl 非空（上游 enabledExplore && exploreUrl）。 */
  static getExploreSources(): BookSource[] {
    const result: BookSource[] = [];
    const all = BookSourceRepository.getAll();
    for (const local of all) {
      if (!ExploreCoordinator.isExploreEnabled(local.sourceJson)) { continue; }
      const src = LegadoSourceMapper.fromLocal(local);
      if (src.exploreUrl.length === 0) { continue; }
      result.push(src);
    }
    return result;
  }

  /**
   * 同 `getExploreSources()` 的过滤口径，但返回**本地仓储行**。
   *
   * 发现主页的书源列表要对这些行做置顶 / 删除（写回 `BookSourceRepository`），
   * 拿引擎对象回写会丢字段；上游 `getExploreSources` 返回的是 `BookSourcePart`
   * （只有 url / name / hasLoginUrl），本地用整行更省事且不丢信息。
   */
  static getLocalExploreSources(): LocalBookSource[] {
    const result: LocalBookSource[] = [];
    const all = BookSourceRepository.getAll();
    for (const local of all) {
      if (!ExploreCoordinator.isExploreEnabled(local.sourceJson)) { continue; }
      const src = LegadoSourceMapper.fromLocal(local);
      if (src.exploreUrl.length === 0) { continue; }
      result.push(local);
    }
    return result;
  }

  /**
   * 读 sourceJson 里的 enabledExplore。上游默认 true（@ColumnInfo(defaultValue="1")），
   * 只有显式 false 才视为关闭；书源 JSON 里常缺省。
   */
  private static isExploreEnabled(sourceJson: string): boolean {
    try {
      const obj = JSON.parse(sourceJson) as Record<string, Object>;
      const value = obj['enabledExplore'];
      if (value === undefined || value === null) { return true; }
      return value !== false && value !== 'false';
    } catch (_) {
      return true;
    }
  }

  /**
   * 解析某源的发现分类（四种 exploreUrl 写法统一成菜单）。
   * 【整体 @js: 求值】整体 @js:/<js> 的 exploreUrl 走受控运行时（支持 java.ajax /
   * source.getVariable），必须异步；纯文本规则不需要脚本运行时。对齐上游 exploreKinds()。
   */
  static async parseMenus(source: BookSource): Promise<ExploreMenu[]> {
    const config = await ExploreMenuParser.parseWithSource(source);
    return config.menus;
  }

  /** 抓某分类第 page 页的书列表；失败返回 error 非空的结果（不抛异常）。 */
  static async explore(
    source: BookSource, categoryUrl: string, page: number
  ): Promise<ExploreOutcome> {
    try {
      const books = await WebBookService.exploreBook(source, categoryUrl, page);
      return { sourceUrl: source.bookSourceUrl, books: books, error: '' };
    } catch (e) {
      return {
        sourceUrl: source.bookSourceUrl, books: [],
        error: e instanceof Error ? e.message : String(e)
      };
    }
  }
}
