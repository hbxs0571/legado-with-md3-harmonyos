// RSS 分类（sort）列表解析。
//
// 上游：`app/src/main/java/io/legado/app/ui/rss/article/RssSortViewModel.kt:loadSorts / parseSortUrl`（145 行）。
// 三种来源，优先级与上游一致：
//   1. 搜索模式（searchKey 非空）→ 只用 `searchUrl`，标签名为「搜索」；searchUrl 空则列表为空。
//   2. 显式指定了 sortUrl → 解析它（可能是 JSON 对象 `{"名称":"地址"}`，也可能就是单条地址）。
//   3. 都没有 → 用源自己的 `sortUrl` 字段（同样的 JSON 或单条语义）。
//
// 为什么 sortUrl 要当 JSON 解析：Legado 的 RSS 源大量写成
// `{"起点":"https://.../sort/1","晋江":"https://.../sort/2"}`，一个字段承载多个分类。
import { RssSourceRules } from './RssSourceRules';

/** 一个分类：显示名 + 地址（地址可能是 `@js:` 脚本，交给引擎求值）。 */
export interface RssSortItem {
  title: string;
  url: string;
}

/** 搜索模式下的固定标签名（对齐上游 `listOf("搜索" to searchUrl)`）。 */
export const RSS_SEARCH_SORT_TITLE: string = '搜索';

export class RssSortParser {
  /**
   * 计算当前应显示的分类列表。对齐上游 `RssSortViewModel.loadSorts`。
   *
   * @param rules     RSS 源规则
   * @param sortUrl   调用方显式传入的分类地址（来自路由参数），空串表示没指定
   * @param searchKey 搜索词，非空表示搜索模式
   */
  static loadSorts(rules: RssSourceRules, sortUrl: string, searchKey: string): RssSortItem[] {
    if (searchKey.length > 0) {
      const searchUrl = rules.searchUrl ?? '';
      if (searchUrl.length === 0) {
        return [];
      }
      const single: RssSortItem = { title: RSS_SEARCH_SORT_TITLE, url: searchUrl };
      return [single];
    }
    if (sortUrl.length > 0) {
      return RssSortParser.parseSortUrl(sortUrl);
    }
    return RssSortParser.parseSortUrl(rules.sortUrl ?? '');
  }

  /**
   * 解析 sortUrl。对齐上游 `parseSortUrl`：
   * JSON 对象 → 逐项转成「名称 to 地址」；解析失败或不是对象 → 当成单条地址（名称为空串）。
   */
  static parseSortUrl(sortUrl: string): RssSortItem[] {
    const raw = sortUrl.trim();
    if (raw.length === 0) {
      return [];
    }
    if (raw.startsWith('{') && raw.endsWith('}')) {
      try {
        const parsed: Object = JSON.parse(raw);
        if (parsed !== null && typeof parsed === 'object' && !Array.isArray(parsed)) {
          const record = parsed as Record<string, Object>;
          const items: RssSortItem[] = [];
          const keys = Object.keys(record);
          for (let index = 0; index < keys.length; index++) {
            const key = keys[index];
            const value = record[key];
            if (typeof value === 'string') {
              const item: RssSortItem = { title: key, url: value };
              items.push(item);
            }
          }
          // 上游：JSON 解析成功但一项都不合法时，退回单条地址语义。
          if (items.length > 0) {
            return items;
          }
        }
      } catch (_) {
        // 落到下面的单条语义
      }
    }
    const single: RssSortItem = { title: '', url: raw };
    return [single];
  }

  /**
   * 分类的显示名：上游 `tabTitles = sortList.map { it.first }`，名称为空时
   * 用「分类」占位（上游 AppTabRow 收到空串会渲染成空 tab，本地补一个可读标签，
   * 这是唯一与上游字面不同之处，且只在源没给名称时生效）。
   */
  static titleOf(item: RssSortItem): string {
    return item.title.length > 0 ? item.title : '分类';
  }
}
