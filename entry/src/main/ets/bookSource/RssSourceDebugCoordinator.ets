// RSS 源调试协调器（对齐上游 `model/Debug.kt:139-250` 的 RSS 分支）。
//
// 上游 `Debug.startDebug(scope, rssSource, key)` 按 key 形态分四支，本地逐条照搬：
//   `@js:` → 直接当内容链接解析（ruleContent 为空则只报「内容规则为空，默认获取整个网页」）
//   `::`   → 拆「分类名::分类地址」走分类页解析
//   绝对 URL → 有 ruleArticles 且无 ruleDescription 时按内容页解析，否则「存在描述规则，不解析内容页」
//   其他   → 走 searchUrl 搜索（searchUrl 为空报「搜索URL为空」并终止）
//
// 分类页解析成功后：列表非空且「有 ruleArticles 且无 ruleDescription」时，继续解析第一条的内容页；
// 否则报「存在描述规则，不解析内容页」+「︽解析完成」。
//
// 日志条目推到 `DebugEventBus`（与书源调试共用同一总线，上游也是同一个 `Debug` 单例）。
import { AppLog } from '../lib/AppLog';
import { RssArticle } from '../model/RssArticle';
import { appContainer } from '../di/AppContainer';
import { DebugEventBus, DebugRunResult } from './BookSourceDebugCoordinator';
import { DebugEventKind } from './BookSourceDebugModels';
import { RssSourceRules, RssSourceRulesParser } from './RssSourceRules';
import { RssService } from './RssService';
import { RssSortPair, RssSourceSortUrls } from './RssSourceSortUrls';
import { RssSource } from '../model/RssSource';
import { RssSourceDao } from '../data/dao/RssSourceDao';
import { common } from '@kit.AbilityKit';

/** 上游 `Debug.log` 的 state 码：-1 错误、1000 完成，其余落 Message。 */
const STATE_ERROR: number = -1;
const STATE_COMPLETED: number = 1000;

export class RssSourceDebugCoordinator {
  /** 按 URL 找源；缓存快照没命中时直接查表（同容器 `load` 的理由）。找不到返回 undefined。 */
  private static async resolveSource(context: common.Context,
    sourceUrl: string): Promise<RssSource | undefined> {
    const all: RssSource[] = appContainer().rssSource.getAll();
    for (const item of all) {
      if (item.sourceUrl === sourceUrl) {
        return item;
      }
    }
    return await RssSourceDao.getByKey(context, sourceUrl);
  }

  private static log(message: string, state: number = 1): void {
    let kind: DebugEventKind = 'Message';
    if (state === STATE_ERROR) {
      kind = 'Error';
    } else if (state === STATE_COMPLETED) {
      kind = 'Completed';
    }
    DebugEventBus.emit(kind, message);
  }

  private static errorText(error: Object): string {
    if (error instanceof Error) {
      return error.message;
    }
    return String(error);
  }

  /**
   * 跑一次 RSS 调试。对齐上游 `Debug.startDebug(scope, rssSource, key)`。
   *
   * @param sourceUrl 订阅源地址
   * @param target    目标段（Search / Sort / Content），决定 key 的拼法
   * @param query     调试内容
   */
  static async run(context: common.Context, sourceUrl: string, target: string, query: string): Promise<DebugRunResult> {
    DebugEventBus.begin();
    const source = await RssSourceDebugCoordinator.resolveSource(context, sourceUrl);
    if (source === undefined) {
      const missing: DebugRunResult = { status: 'Failed', message: '未获取到订阅源' };
      RssSourceDebugCoordinator.log(missing.message, STATE_ERROR);
      return missing;
    }
    const rules: RssSourceRules = RssSourceRulesParser.fromSource(source);
    RssSourceDebugCoordinator.log('︾开始解析');
    // 上游 `key = if (target == Sort) "分类::${query}" else query`。
    const key = target === 'Sort' ? `分类::${query}` : query;
    try {
      await RssSourceDebugCoordinator.dispatch(context, rules, key);
    } catch (error) {
      if (DebugEventBus.isStopped()) {
        RssSourceDebugCoordinator.log('已停止');
        const cancelled: DebugRunResult = { status: 'Cancelled', message: '调试已停止' };
        return cancelled;
      }
      RssSourceDebugCoordinator.log(RssSourceDebugCoordinator.errorText(error), STATE_ERROR);
      const failed: DebugRunResult = { status: 'Failed', message: RssSourceDebugCoordinator.errorText(error) };
      return failed;
    }
    const ok: DebugRunResult = { status: 'Success', message: '调试完成' };
    return ok;
  }

  /** 上游 `Debug.startDebug` 里的 when 四支。 */
  private static async dispatch(context: common.Context, rules: RssSourceRules, key: string): Promise<void> {
    if (key.includes('@js:')) {
      const ruleContent = rules.ruleContent ?? '';
      if (ruleContent.length === 0) {
        RssSourceDebugCoordinator.log('⇒内容规则为空，默认获取整个网页', STATE_COMPLETED);
        return;
      }
      const article: RssArticle = RssSourceDebugCoordinator.blankArticle(rules.sourceUrl, key);
      RssSourceDebugCoordinator.log(`⇒开始解析@js:链接:${key}`);
      await RssSourceDebugCoordinator.contentDebug(article, ruleContent, rules);
      return;
    }
    if (key.includes('::')) {
      const sep = key.indexOf('::');
      const name = key.substring(0, sep);
      const url = key.substring(sep + 2);
      RssSourceDebugCoordinator.log(`⇒开始访问分类页:${url}`);
      RssSourceDebugCoordinator.log('︾开始解析分类页');
      await RssSourceDebugCoordinator.sortDebug(name, url, rules, '');
      return;
    }
    if (/^https?:\/\//i.test(key)) {
      const ruleContent = rules.ruleContent ?? '';
      const hasArticles = (rules.ruleArticles ?? '').length > 0;
      const hasDescription = (rules.ruleDescription ?? '').length > 0;
      if (hasArticles && !hasDescription) {
        if (ruleContent.length === 0) {
          RssSourceDebugCoordinator.log('⇒内容规则为空，默认获取整个网页', STATE_COMPLETED);
          return;
        }
        const article: RssArticle = RssSourceDebugCoordinator.blankArticle(rules.sourceUrl, key);
        RssSourceDebugCoordinator.log(`⇒开始访问内容页:${key}`);
        await RssSourceDebugCoordinator.contentDebug(article, ruleContent, rules);
      } else {
        RssSourceDebugCoordinator.log('⇒存在描述规则，不解析内容页');
        RssSourceDebugCoordinator.log('︽解析完成', STATE_COMPLETED);
      }
      return;
    }
    const searchUrl = rules.searchUrl ?? '';
    if (searchUrl.length === 0) {
      RssSourceDebugCoordinator.log('⇒搜索URL为空', STATE_ERROR);
      return;
    }
    RssSourceDebugCoordinator.log(`⇒开始搜索关键字:${key}`);
    RssSourceDebugCoordinator.log('︾开始解析搜索页');
    await RssSourceDebugCoordinator.sortDebug('搜索', searchUrl, rules, key);
  }

  /**
   * 上游 `Debug.rssSortDebug`：抓分类页 → 列表空则「为空」；否则按「有 ruleArticles 且无
   * ruleDescription」决定是否继续解析首条内容页。
   */
  private static async sortDebug(name: string, url: string, rules: RssSourceRules, searchKey: string): Promise<void> {
    const result = await RssService.getArticles(name, url, rules, 1, searchKey);
    const articles = result.articles;
    if (articles.length === 0) {
      RssSourceDebugCoordinator.log('⇒列表页解析成功，为空');
      RssSourceDebugCoordinator.log('︽解析完成', STATE_COMPLETED);
      return;
    }
    const ruleContent = rules.ruleContent ?? '';
    const hasArticles = (rules.ruleArticles ?? '').length > 0;
    const hasDescription = (rules.ruleDescription ?? '').length > 0;
    if (hasArticles && !hasDescription) {
      RssSourceDebugCoordinator.log('︽列表页解析完成');
      RssSourceDebugCoordinator.log('');
      if (ruleContent.length === 0) {
        RssSourceDebugCoordinator.log('⇒内容规则为空，默认获取整个网页', STATE_COMPLETED);
      } else {
        await RssSourceDebugCoordinator.contentDebug(articles[0], ruleContent, rules);
      }
    } else {
      RssSourceDebugCoordinator.log('⇒存在描述规则，不解析内容页');
      RssSourceDebugCoordinator.log('︽解析完成', STATE_COMPLETED);
    }
  }

  /** 上游 `Debug.rssContentDebug`：解析内容页并把结果整段打进日志。 */
  private static async contentDebug(article: RssArticle, ruleContent: string, rules: RssSourceRules): Promise<void> {
    RssSourceDebugCoordinator.log('︾开始解析内容页');
    const content = await RssService.getContent(article, rules);
    RssSourceDebugCoordinator.log(content);
    RssSourceDebugCoordinator.log('︽内容页解析完成', STATE_COMPLETED);
  }

  /** 造一条只带 origin / link 的空文章（上游 `RssArticle().apply { origin=...; link=... }`）。 */
  private static blankArticle(origin: string, link: string): RssArticle {
    const article: RssArticle = {
      origin: origin,
      sort: '',
      title: '',
      order: 0,
      link: link,
      group: '默认分组',
      read: false,
      type: 0,
      durPos: 0
    };
    return article;
  }

  /** 给 ViewModel 用的示例构造：`sortUrls()` 的结果直接转成分类示例。 */
  static async loadSortExamples(context: common.Context, rules: RssSourceRules): Promise<RssSortPair[]> {
    try {
      return await RssSourceSortUrls.resolve(context, rules);
    } catch (error) {
      AppLog.put(`RSS 分类示例获取失败：${rules.sourceName}\n${RssSourceDebugCoordinator.errorText(error)}`);
      return [];
    }
  }
}
