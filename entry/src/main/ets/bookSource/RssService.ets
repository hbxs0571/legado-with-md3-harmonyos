// RSS 文章列表 / 正文抓取服务。
//
// 上游：`app/src/main/java/io/legado/app/model/rss/Rss.kt`（160 行）
//     + `app/src/main/java/io/legado/app/model/rss/RssParserByRule.kt`（132 行）。
//
// 与书源链路的差别（决定了这里不能复用 WebBookService）：
// 1. 请求上下文不同 —— RSS 用 `AnalyzeUrl(sortUrl, page, key, baseUrl = sourceUrl, source = rssSource)`，
//    而引擎的 `BookSource` 里没有任何 RSS 字段，所以规则字段只能由 `RssSourceRules` 承担，
//    引擎源对象仅用来提供 header / cookie 会话 / jsLib / loginCheckJs。
// 2. 解析出口多一个 —— `ruleArticles` 为空时走默认 RSS/Atom 解析（`RssParserDefault`），
//    书源链路没有这条分支。
// 3. 正文规则（`ruleContent`）取自 RSS 源自身，不是书源的 `ruleContent`。
import {
  AnalyzeRule, BookSource as EngineBookSource, BookSourceScriptRunner, BookUrlResolver
} from '@legado/sourceengine';
import { RssArticle } from '../model/RssArticle';
import { RssParserDefault, RssParseResult } from './RssParser';
import { RssSourceRules, RssSourceRulesParser } from './RssSourceRules';
import { SourceHttp } from './SourceHttp';

/** 列表抓取结果：文章 + 下一页地址（对齐上游 `Pair<MutableList<RssArticle>, String?>`）。 */
export interface RssArticlesResult {
  articles: RssArticle[];
  nextPageUrl: string;
}

/** 上游 `RssParserByRule.parseXML` 在 body 为空时抛的错误文案（`error_get_web_content`）。 */
const ERROR_GET_WEB_CONTENT: string = '获取正文失败';

export class RssService {
  /**
   * 抓一页文章列表。对齐上游 `Rss.getArticlesAwait` + `RssParserByRule.parseXML`。
   *
   * @param sortName 分类名（写进 article.sort）
   * @param sortUrl  分类地址（可能是 `@js:` 脚本，引擎会先求值）
   * @param rules    RSS 源规则
   * @param page     页码，从 1 开始
   * @param searchKey 搜索词；非空时同时注入 `searchKey` 与 `key` 两个变量（对齐上游 putVariable）
   */
  static async getArticles(
    sortName: string,
    sortUrl: string,
    rules: RssSourceRules,
    page: number,
    searchKey: string
  ): Promise<RssArticlesResult> {
    const engineSource = RssSourceRulesParser.toEngineSource(rules, '');
    const au = SourceHttp.newAnalyzer(engineSource);
    // 上游把 searchKey 同时放进 searchKey 与 key；page 由 AnalyzeUrl 的 page 参数承担。
    // 引擎的 setUrlContext(key, page) 只覆盖 key/page，searchKey 需另经规则上下文注入。
    au.setUrlContext(searchKey, page);
    const resp = await au.fetch(sortUrl);
    if (!resp.success || resp.statusCode === 0) {
      const reason = `HTTP ${resp.statusCode} ${resp.error || ''}`.trim();
      throw new Error(reason);
    }
    // 登录检查脚本：上游 `evalJS(checkJs, response)`，result=body、baseUrl=url、code=statusCode。
    // 返回 true 表示被判定为未登录，此时上游改用 getErrStrResponse 再跑一遍再决定是否抛错。
    const checkJs = rules.loginCheckJs ?? '';
    if (checkJs.length > 0) {
      const bindings: Record<string, string> = {
        'result': resp.body,
        'baseUrl': resp.url,
        'code': String(resp.statusCode)
      };
      const verdict = BookSourceScriptRunner.runRawScript(engineSource, checkJs, bindings).trim();
      if (verdict.toLowerCase() === 'true') {
        throw new Error('登录失效');
      }
    }
    const body = resp.body ?? '';
    if (body.trim().length === 0) {
      throw new Error(ERROR_GET_WEB_CONTENT);
    }
    const baseUrl = resp.url.length > 0 ? resp.url : sortUrl;
    return RssService.parseArticles(sortName, sortUrl, baseUrl, body, rules, engineSource);
  }

  /**
   * 解析列表 HTML/XML。对齐上游 `RssParserByRule.parseXML` 的分支与顺序。
   */
  private static parseArticles(
    sortName: string,
    sortUrl: string,
    redirectUrl: string,
    body: string,
    rules: RssSourceRules,
    engineSource: EngineBookSource
  ): RssArticlesResult {
    const ruleArticles = rules.ruleArticles ?? '';
    if (ruleArticles.length === 0) {
      // 上游：规则为空时走默认 RSS/Atom 解析，且 nextPageUrl 恒为 null。
      const parsed: RssParseResult = RssParserDefault.parseXml(sortName, body, rules.sourceUrl);
      const fallback: RssArticlesResult = {
        articles: parsed.articles,
        nextPageUrl: parsed.nextPageUrl ?? ''
      };
      return fallback;
    }
    // 上游：规则以 `-` 开头表示倒序，解析后整体反转。
    let effectiveRule = ruleArticles;
    let reverse = false;
    if (effectiveRule.startsWith('-')) {
      reverse = true;
      effectiveRule = effectiveRule.substring(1);
    }
    const listRule = RssService.newRule(body, sortUrl, engineSource);
    const elements = listRule.getElements(effectiveRule);
    // 下一页：`PAGE`（忽略大小写）表示「就是当前分类地址」，否则按规则取并绝对化。
    let nextPageUrl = '';
    const ruleNextPage = rules.ruleNextPage ?? '';
    if (ruleNextPage.length > 0) {
      if (ruleNextPage.toLowerCase() === 'page') {
        nextPageUrl = sortUrl;
      } else {
        const rawNext = listRule.getString(ruleNextPage);
        nextPageUrl = rawNext.trim().length > 0 ? RssService.absoluteUrl(sortUrl, rawNext) : '';
      }
    }
    const articles: RssArticle[] = [];
    for (let index = 0; index < elements.length; index++) {
      const item = elements[index];
      const article = RssService.itemOf(item, sortName, rules, engineSource, redirectUrl);
      if (article !== undefined) {
        articles.push(article);
      }
    }
    if (reverse) {
      articles.reverse();
    }
    const result: RssArticlesResult = {
      articles: articles,
      nextPageUrl: nextPageUrl
    };
    return result;
  }

  /**
   * 解析一条列表项。对齐上游 `RssParserByRule.getItem`。
   * 返回 undefined 表示该条被丢弃（上游 `title` 为空时返回 null）。
   */
  private static itemOf(
    item: string,
    sortName: string,
    rules: RssSourceRules,
    engineSource: EngineBookSource,
    redirectUrl: string
  ): RssArticle | undefined {
    const rule = RssService.newRule(item, redirectUrl, engineSource);
    const title = rule.getString(rules.ruleTitle ?? '').trim();
    if (title.length === 0) {
      return undefined;
    }
    const ruleDescription = rules.ruleDescription ?? '';
    const description = ruleDescription.length > 0 ? rule.getString(ruleDescription).trim() : '';
    const linkRaw = rule.getString(rules.ruleLink ?? '');
    const article: RssArticle = {
      origin: rules.sourceUrl,
      link: linkRaw.trim().length > 0 ? RssService.absoluteUrl(redirectUrl, linkRaw) : '',
      sort: sortName,
      title: title,
      // order 由调用方（列表页）按上游 `order = now(); order--` 的节奏赋值；
      // 这里给 0，让「未落库」的临时对象有一个确定的初值。
      order: 0,
      groupName: '默认分组',
      read: false,
      type: 0,
      durPos: 0
    };
    const pubDate = rule.getString(rules.rulePubDate ?? '').trim();
    if (pubDate.length > 0) {
      article.pubDate = pubDate;
    }
    // 上游：description 规则为空时留 null，由阅读页再解析正文；非空则取规则值（含空串）。
    if (ruleDescription.length > 0) {
      article.description = description;
    }
    const image = rule.getString(rules.ruleImage ?? '', true).trim();
    if (image.length > 0) {
      article.image = image;
    }
    return article;
  }

  /**
   * 抓正文。对齐上游 `Rss.getContentAwait`。
   *
   * @param article 当前文章（提供 link 作为请求地址、origin 作为 baseUrl）
   * @param rules   RSS 源规则
   */
  static async getContent(article: RssArticle, rules: RssSourceRules): Promise<string> {
    const ruleContent = rules.ruleContent ?? '';
    const engineSource = RssSourceRulesParser.toEngineSource(rules, article.variable ?? '');
    const au = SourceHttp.newAnalyzer(engineSource);
    // 正文请求不带 page/key（上游此处不传 page，key 默认 null）。
    const resp = await au.fetch(article.link);
    if (!resp.success || resp.statusCode === 0) {
      const reason = `HTTP ${resp.statusCode} ${resp.error || ''}`.trim();
      throw new Error(reason);
    }
    const checkJs = rules.loginCheckJs ?? '';
    if (checkJs.length > 0) {
      const bindings: Record<string, string> = {
        'result': resp.body,
        'baseUrl': resp.url,
        'code': String(resp.statusCode)
      };
      const verdict = BookSourceScriptRunner.runRawScript(engineSource, checkJs, bindings).trim();
      if (verdict.toLowerCase() === 'true') {
        throw new Error('登录失效');
      }
    }
    const body = resp.body ?? '';
    if (body.trim().length === 0) {
      throw new Error(ERROR_GET_WEB_CONTENT);
    }
    if (ruleContent.length === 0) {
      // 没有正文规则时，上游把整页交给 WebView 显示（`loadUrl`），这里直接返回原始 body。
      return body;
    }
    const baseUrl = RssService.absoluteUrl(article.origin, article.link);
    const rule = RssService.newRule(body, baseUrl, engineSource);
    // 上游 `.setRedirectUrl(res.url)` 的作用是让相对地址按最终跳转地址解析；
    // 引擎没有该方法，等价做法是把 baseUrl 换成实际响应地址。
    const redirectBase = resp.url.length > 0 ? resp.url : baseUrl;
    if (redirectBase !== baseUrl) {
      rule.setBaseUrl(redirectBase);
    }
    const content = rule.getString(ruleContent).trim();
    if (content.length === 0) {
      throw new Error('正文规则未取到内容');
    }
    return content;
  }

  /** 建一个挂了 jsLib 与源变量的规则对象；`content` 为待解析片段、`base` 为相对地址基准。 */
  private static newRule(content: string, base: string, engineSource: EngineBookSource): AnalyzeRule {
    const rule = new AnalyzeRule(content, base);
    const jsLib = engineSource.jsLib ?? '';
    if (jsLib.length > 0) {
      rule.setJsVar('jsLib', jsLib);
    }
    const variable = engineSource.variable ?? '';
    if (variable.length > 0) {
      rule.setJsVar('variable', variable);
    }
    return rule;
  }

  /**
   * 相对地址绝对化。判据对齐上游 `NetworkUtils.getAbsoluteURL`：
   * base 为空 → 原样 trim；`javascript` 开头 → 空串；data: URL → 原样；
   * 已是绝对地址 → 原样；否则按 URL 规则拼接，拼接失败退回原 trim 值。
   *
   * 拼接交给引擎的 `BookUrlResolver.resolve`：它已覆盖协议相对 `//host`、根相对 `/path`、
   * 点相对 `./` `../`、纯查询 `?x`、纯片段 `#x` 与 `https://host`（无路径）这几类，
   * 且与书源链路用的是同一份实现——重复写一遍只会引入不一致。
   */
  static absoluteUrl(baseUrl: string, relativePath: string): string {
    const trimmed = relativePath.trim();
    if (baseUrl.trim().length === 0) {
      return trimmed;
    }
    if (trimmed.length === 0) {
      return '';
    }
    if (trimmed.toLowerCase().startsWith('javascript')) {
      return '';
    }
    if (trimmed.startsWith('data:')) {
      return trimmed;
    }
    // 已是绝对地址（scheme:// 或 scheme:）
    if (/^[a-zA-Z][a-zA-Z0-9+.\-]*:/.test(trimmed)) {
      return trimmed;
    }
    // base 可能带逗号分隔的多段（上游 `substringBefore(",")`）
    const comma = baseUrl.indexOf(',');
    const base = (comma >= 0 ? baseUrl.substring(0, comma) : baseUrl).trim();
    if (base.length === 0) {
      return trimmed;
    }
    const resolved = BookUrlResolver.resolve(trimmed, base);
    return resolved.length > 0 ? resolved : trimmed;
  }
}
