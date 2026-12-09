// RSS 分类地址解析（对齐上游 `help/source/RssSourceExtensions.kt:16-50` 的 `RssSource.sortUrls()`）。
//
// 上游这一个扩展做了三件本地原先分散/缺失的事：
//   1. `sortUrl` 是 `@js:` / `<js>` 脚本时先求值，求值结果按 `md5(sourceUrl + sortUrl)` 缓存在 aCache；
//   2. 求值后（或本来就是普通字符串）按 `(&&|\n)+` 切成多条；
//   3. 每条按 `::` 拆成「分类名 → 地址」，地址为空的行丢弃；一条都不剩时退回 `("", sourceUrl)`。
//
// 本地 `RssSortParser.parseSortUrl` 只处理了 JSON 对象与单条地址两种形态，既没有 `&&` 分隔，
// 也没有 `@js:` 求值与缓存——RSS 调试页要枚举分类示例，缺这一段就列不出分类。
// 这里单独成文件而不是塞进 RssSortParser：`parseSortUrl` 服务的是「打开文章列表时算 tab」，
// 它的 JSON 语义与上游 `RssSortViewModel.parseSortUrl` 一致，两者不能混。
import { BookSourceScriptRunner } from '@legado/sourceengine';
import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { md5Hex32 } from '../data/security/BackupCrypto';
import { AppLog } from '../lib/AppLog';
import { RssSourceRules, RssSourceRulesParser } from './RssSourceRules';

/** 一条分类：上游 `Pair<String, String>`，本地用具名接口（ArkTS 禁裸元组）。 */
export interface RssSortPair {
  name: string;
  url: string;
}

/** 分类脚本求值结果的缓存库名（上游用 aCache，本地落到 preferences，语义等价：按 key 存字符串）。 */
const SORT_URL_CACHE_STORE: string = 'rss_sort_urls';

export class RssSourceSortUrls {
  /**
   * 计算一个 RSS 源的全部分类。对齐上游 `RssSource.sortUrls()`。
   *
   * 与上游一致：脚本求值失败、切分后为空，都会退回 `[("", sourceUrl)]`，
   * 这样调用方永远至少拿到一条（用源地址当分类地址），不需要额外判空分支。
   */
  static async resolve(context: common.Context, rules: RssSourceRules): Promise<RssSortPair[]> {
    const raw = rules.sortUrl ?? '';
    let str = raw;
    const lower = raw.toLowerCase();
    if (lower.startsWith('<js>') || lower.startsWith('@js:')) {
      const cacheKey = md5Hex32(rules.sourceUrl + raw);
      let cached = await RssSourceSortUrls.readCache(context, cacheKey);
      if (cached.length === 0) {
        // 上游：`@js:` 去掉前 4 个字符；`<js>` 取第 4 个字符到最后一个 `<` 之前。
        const script = raw.startsWith('@') ? raw.substring(4) : raw.substring(4, raw.lastIndexOf('<'));
        cached = RssSourceSortUrls.evalScript(rules, script);
        if (cached.length > 0) {
          await RssSourceSortUrls.writeCache(context, cacheKey, cached);
        }
      }
      str = cached;
    }
    const pairs = RssSourceSortUrls.split(str);
    if (pairs.length === 0) {
      const fallback: RssSortPair = { name: '', url: rules.sourceUrl };
      return [fallback];
    }
    return pairs;
  }

  /**
   * 按 `(&&|\n)+` 切分并逐条拆 `::`。对齐上游 `:38-45`。
   *
   * 上游对每条都做 `substringBefore("::")` / `substringAfter("::", "")`：
   * 没有 `::` 时前者是整段、后者是空串，于是「地址为空」被丢弃——单条地址必须带 `::` 才会保留。
   */
  static split(str: string): RssSortPair[] {
    const pairs: RssSortPair[] = [];
    if (str.length === 0) {
      return pairs;
    }
    const segments = str.split(/(?:&&|\n)+/u);
    for (const segment of segments) {
      const sep = segment.indexOf('::');
      const name = sep >= 0 ? segment.substring(0, sep) : segment;
      const url = sep >= 0 ? segment.substring(sep + 2) : '';
      if (url.length > 0) {
        const pair: RssSortPair = { name: name, url: url };
        pairs.push(pair);
      }
    }
    return pairs;
  }

  /**
   * 删掉这个源的分类缓存键。对齐上游 `RssSource.removeSortCache()`（`RssSourceExtensions.kt:52-56`）：
   * 上游 `aCache.remove(getSortUrlsKey())`，键同样是 `md5(sourceUrl + sortUrl)`。
   *
   * 只有 `sortUrl` 是脚本时才有缓存键；普通字符串不写缓存，这里也就无事可做
   * （上游同样是删一个不存在的键，无害）。
   */
  static async removeCache(context: common.Context, rules: RssSourceRules): Promise<void> {
    const raw = rules.sortUrl ?? '';
    const lower = raw.toLowerCase();
    if (!lower.startsWith('<js>') && !lower.startsWith('@js:')) {
      return;
    }
    const cacheKey = md5Hex32(rules.sourceUrl + raw);
    try {
      const store = await preferences.getPreferences(context, SORT_URL_CACHE_STORE);
      store.deleteSync(cacheKey);
      await store.flush();
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      AppLog.put(`RSS 分类缓存删除失败\n${message}`);
    }
  }

  /** 跑分类脚本。上游 `evalJS(jsStr).toString()`；本地走引擎的裸脚本入口（同步）。 */
  private static evalScript(rules: RssSourceRules, script: string): string {
    if (script.trim().length === 0) {
      return '';
    }
    try {
      const engineSource = RssSourceRulesParser.toEngineSource(rules, '');
      return BookSourceScriptRunner.runRawScript(engineSource, script);
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      AppLog.put(`RSS 分类脚本求值失败：${rules.sourceName}\n${message}`);
      return '';
    }
  }

  private static async readCache(context: common.Context, key: string): Promise<string> {
    try {
      const store = await preferences.getPreferences(context, SORT_URL_CACHE_STORE);
      const value = store.getSync(key, '') as string;
      return value;
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      AppLog.put(`RSS 分类缓存读取失败\n${message}`);
      return '';
    }
  }

  private static async writeCache(context: common.Context, key: string, value: string): Promise<void> {
    try {
      const store = await preferences.getPreferences(context, SORT_URL_CACHE_STORE);
      store.putSync(key, value);
      await store.flush();
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      AppLog.put(`RSS 分类缓存写入失败\n${message}`);
    }
  }
}
