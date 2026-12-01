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
  BookSource as EngineBookSource, BookSourceScriptRunner, BookUrlResolver,
  RuleBatchExecutionRequest, RuleBatchExecutionResult, RuleExecutionService, RuleFieldRequest,
  SourceRuntimeStage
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

/** 单个字段的求值结果：值 + 该批求值后的变量快照（`contextValues` 里的一条）。 */
interface RssFieldResult {
  value: string;
  context: string;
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
    return await RssService.parseArticles(sortName, sortUrl, baseUrl, body, rules, engineSource, searchKey);
  }

  /**
   * 解析列表 HTML/XML。对齐上游 `RssParserByRule.parseXML` 的分支与顺序。
   *
   * 列表规则走引擎的 `resolveElementRule`：上游 `getElements` 按 `splitSourceRule(rule, allInOne=true)`
   * 切段串联，脚本段（`<js>` / `@js:`）需要完整 ArkWeb 运行时，同步的 `AnalyzeRule.getElements`
   * 到不了那条路径。
   */
  private static async parseArticles(
    sortName: string,
    sortUrl: string,
    redirectUrl: string,
    body: string,
    rules: RssSourceRules,
    engineSource: EngineBookSource,
    searchKey: string
  ): Promise<RssArticlesResult> {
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
    const request = RssService.batchRequest(engineSource, body, sortUrl, redirectUrl, searchKey);
    const elements = await RuleExecutionService.get().resolveElementRule(request, effectiveRule);
    // 下一页：`PAGE`（忽略大小写）表示「就是当前分类地址」，否则按规则取并绝对化。
    // 上游 `ruleNextPage` 用同一个 AnalyzeRule 求值（`RssParserByRule.kt:52-57`），
    // baseUrl 是 sortUrl、redirectUrl 是响应地址。
    let nextPageUrl = '';
    const ruleNextPage = rules.ruleNextPage ?? '';
    if (ruleNextPage.length > 0) {
      if (ruleNextPage.toLowerCase() === 'page') {
        nextPageUrl = sortUrl;
      } else {
        const nextFields: RuleFieldRequest[] = [new RuleFieldRequest('nextPage', ruleNextPage)];
        const nextRequest = RssService.batchRequest(engineSource, body, sortUrl, redirectUrl, searchKey);
        nextRequest.fields = nextFields;
        const nextBatch: RuleBatchExecutionResult = await RuleExecutionService.get().executeBatch(nextRequest);
        const rawNext = nextBatch.values.length > 0 ? RssService.fieldOf(nextBatch.values[0], 'nextPage') : '';
        nextPageUrl = rawNext.length > 0 ? RssService.absoluteUrl(sortUrl, rawNext) : '';
      }
    }
    const articles: RssArticle[] = [];
    for (let index = 0; index < elements.length; index++) {
      const item = elements[index];
      const article = await RssService.itemOf(item, sortName, rules, engineSource, sortUrl, redirectUrl, searchKey);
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
   * 造一个批量求值请求。RSS 没有 `Book` 实体，所以 `book` 恒为 null：
   * 上游把 `RssArticle` 交给 `setRuleData`（`RssParserByRule.kt:105`），本地改由
   * `contextValues` 承载 RSS 变量——引擎的 `get` 链在 chapter/ruleData 都为空时落到 `ctx.get`，
   * 位置等价上游第四级 `source.get`；`put` 也落在同一处（ArkWeb 侧是 `javaData`）。
   */
  private static batchRequest(engineSource: EngineBookSource, body: string, baseUrl: string,
    redirectUrl: string, searchKey: string): RuleBatchExecutionRequest {
    const request = new RuleBatchExecutionRequest();
    request.source = engineSource;
    // 引擎没有 RSS 阶段；URL 阶段的预算与「一次页面 + 若干脚本请求」最接近。
    request.stage = SourceRuntimeStage.URL;
    request.baseUrl = baseUrl;
    // 上游 `setRedirectUrl(redirectUrl)`（`RssParserByRule.kt:48`）：isUrl 字段按响应地址绝对化。
    request.redirectUrl = redirectUrl;
    request.contents = [body];
    request.book = null;
    request.chapter = null;
    const contextValues: Record<string, string> = {};
    if (searchKey.length > 0) {
      // 上游 `Rss.kt:44-47` 把搜索词同时放进 searchKey 与 key。
      contextValues['searchKey'] = searchKey;
      contextValues['key'] = searchKey;
    }
    request.contextValues = contextValues;
    return request;
  }

  /** 从批量求值结果里取一个字段；缺失时返回空串。 */
  private static fieldOf(row: Record<string, string>, name: string): string {
    const value = row[name];
    return value === undefined || value === null ? '' : value;
  }

  /**
   * 解析一条列表项。对齐上游 `RssParserByRule.getItem`（`:101-131`）。
   * 返回 undefined 表示该条被丢弃（上游 `title` 为空时返回 null）。
   */
  private static async itemOf(
    item: string,
    sortName: string,
    rules: RssSourceRules,
    engineSource: EngineBookSource,
    sortUrl: string,
    redirectUrl: string,
    searchKey: string
  ): Promise<RssArticle | undefined> {
    const ruleTitle = rules.ruleTitle ?? '';
    const ruleDescription = rules.ruleDescription ?? '';
    // 上游 `getItem`（`RssParserByRule.kt:101-131`）是**逐字段串行**的：每算出一个字段就写进
    // `rssArticle`，后面的字段规则在脚本里能读到前面已算出的值（`rssArticle.title` 等）；
    // 同一个 `analyzeRule` 实例上 `java.put` 写进去的变量也要跨字段保留。
    // 所以这里逐个字段求值，把已得的值与上下文一起往下传，不能一次性批量求值。
    const article: RssArticle = {
      origin: rules.sourceUrl,
      link: '',
      sort: sortName,
      title: '',
      // order 由调用方（列表页）按上游 `order = now(); order--` 的节奏赋值；
      // 这里给 0，让「未落库」的临时对象有一个确定的初值。
      order: 0,
      groupName: '默认分组',
      read: false,
      type: 0,
      durPos: 0
    };
    // 上游 `RssArticle(variable = variable)` 构造时就带着这批默认值，脚本读 `rssArticle.sort`
    // 之类的字段能拿到（`RssParserByRule.kt:103`、`RssArticle.kt`）。
    const rssState: Record<string, string> = {
      'origin': rules.sourceUrl,
      'sort': sortName,
      'title': '',
      'link': '',
      'order': '0',
      'groupName': '默认分组',
      'read': 'false',
      'type': '0',
      'durPos': '0'
    };
    const carried: Record<string, string> = {};
    const titleField = await RssService.fieldValue(item, 'title', ruleTitle, false, engineSource,
      sortUrl, redirectUrl, searchKey, rssState, carried);
    article.title = titleField.value;
    rssState['title'] = titleField.value;
    RssService.mergeContext(carried, titleField.context);
    const pubDateField = await RssService.fieldValue(item, 'pubDate', rules.rulePubDate ?? '', false,
      engineSource, sortUrl, redirectUrl, searchKey, rssState, carried);
    // 上游 `pubDate` / `image` 恒赋值（可能为空串），不 trim。
    article.pubDate = pubDateField.value;
    rssState['pubDate'] = pubDateField.value;
    RssService.mergeContext(carried, pubDateField.context);
    // 上游：description 规则为空时留 null，由阅读页再解析正文；非空则取规则值。
    if (ruleDescription.length > 0) {
      const descriptionField = await RssService.fieldValue(item, 'description', ruleDescription,
        false, engineSource, sortUrl, redirectUrl, searchKey, rssState, carried);
      article.description = descriptionField.value;
      rssState['description'] = descriptionField.value;
      RssService.mergeContext(carried, descriptionField.context);
    }
    // `image` 是唯一的 URL 字段（上游 `getString(ruleImage, isUrl = true)`）。
    const imageField = await RssService.fieldValue(item, 'image', rules.ruleImage ?? '', true,
      engineSource, sortUrl, redirectUrl, searchKey, rssState, carried);
    article.image = imageField.value;
    rssState['image'] = imageField.value;
    RssService.mergeContext(carried, imageField.context);
    const linkField = await RssService.fieldValue(item, 'link', rules.ruleLink ?? '', false,
      engineSource, sortUrl, redirectUrl, searchKey, rssState, carried);
    RssService.mergeContext(carried, linkField.context);
    // 上游 `NetworkUtils.getAbsoluteURL(sourceUrl, getString(ruleLink))`：基准是 **源地址**，
    // 不是响应地址（`RssParserByRule.kt:126`）。
    article.link = RssService.absoluteUrl(rules.sourceUrl, linkField.value);
    // 上游把 `ruleData.getVariable()` 写进 `RssArticle.variable`，正文阶段再读回来
    // （`RssParserByRule.kt:99/:103`）。引擎的等价物是这批求值累积的上下文快照。
    const variable: Record<string, string> = {};
    const carriedKeys = Object.keys(carried);
    for (let index = 0; index < carriedKeys.length; index++) {
      variable[carriedKeys[index]] = carried[carriedKeys[index]];
    }
    if (carriedKeys.length > 0) {
      article.variable = JSON.stringify(variable);
    }
    // 上游：title 不 trim，只判 isBlank（`RssParserByRule.kt:127`）；判空放在全部字段算完之后，
    // 与上游「先赋值再判断」的顺序一致。
    if (article.title.trim().length === 0) {
      return undefined;
    }
    return article;
  }

  /** 把一批求值后的上下文快照并回累积表；空串表示该批没产生新快照。 */
  private static mergeContext(carried: Record<string, string>, snapshot: string): void {
    if (snapshot.length <= 2) {
      return;
    }
    const parsed = RssService.parseVariable(snapshot);
    const keys = Object.keys(parsed);
    for (let index = 0; index < keys.length; index++) {
      carried[keys[index]] = parsed[keys[index]];
    }
  }

  /**
   * 求一条字段规则。上游 `getItem` 逐字段调用 `getString(rule, …)`，同一条 `AnalyzeRule` 上
   * `setRuleData(rssArticle)` 之后字段脚本能读 `rssArticle.<已算出的字段>`——所以每个字段都要
   * 把当前已累积的状态作为 `rssArticle`、把已写入的变量作为上下文传进脚本。
   */
  private static async fieldValue(item: string, name: string, rule: string, resolveUrl: boolean,
    engineSource: EngineBookSource, sortUrl: string, redirectUrl: string, searchKey: string,
    rssState: Record<string, string>, carried: Record<string, string>): Promise<RssFieldResult> {
    const request = RssService.batchRequest(engineSource, item, sortUrl, redirectUrl, searchKey);
    request.rssArticle = JSON.stringify(rssState);
    const carriedKeys = Object.keys(carried);
    for (let index = 0; index < carriedKeys.length; index++) {
      request.contextValues[carriedKeys[index]] = carried[carriedKeys[index]];
    }
    const fields: RuleFieldRequest[] = [new RuleFieldRequest(name, rule, resolveUrl)];
    request.fields = fields;
    const batch: RuleBatchExecutionResult = await RuleExecutionService.get().executeBatch(request);
    const result: RssFieldResult = {
      value: batch.values.length > 0 ? RssService.fieldOf(batch.values[0], name) : '',
      context: batch.contextValues.length > 0 ? batch.contextValues[0] : ''
    };
    return result;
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
    // 上游 `.setBaseUrl(NetworkUtils.getAbsoluteURL(origin, link))` 与 `.setRedirectUrl(res.url)`
    // 是两条独立设置（`Rss.kt:139-141`）：baseUrl 用于拼接，redirectUrl 用于 isUrl 字段绝对化。
    const baseUrl = RssService.absoluteUrl(article.origin, article.link);
    const request = RssService.batchRequest(engineSource, body, baseUrl,
      resp.url.length > 0 ? resp.url : baseUrl, '');
    // 正文规则同样要分段（`<js>` / `@js:` / `##`），走批量求值的单字段路径。
    const fields: RuleFieldRequest[] = [new RuleFieldRequest('content', ruleContent)];
    request.fields = fields;
    // 上游 `AnalyzeRule(rssArticle, rssSource)`（`Rss.kt:139`）把整篇文章当 ruleData：
    // 正文脚本既能读 `rssArticle.title/sort/...`，也能读它的 variableMap。
    request.rssArticle = JSON.stringify(RssService.articleState(article));
    const carried = RssService.parseVariable(article.variable ?? '');
    const keys = Object.keys(carried);
    for (let index = 0; index < keys.length; index++) {
      request.contextValues[keys[index]] = carried[keys[index]];
    }
    const batch: RuleBatchExecutionResult = await RuleExecutionService.get().executeBatch(request);
    const raw = batch.values.length > 0 ? RssService.fieldOf(batch.values[0], 'content') : '';
    // 上游 `getString` 返回空串时 `ReadRssViewModel` 直接显示空正文，不抛错（`Rss.kt:142`）；
    // 本地沿用原行为：空结果视作规则没取到，抛给阅读页显示「加载正文失败」。
    const content = raw.trim();
    if (content.length === 0) {
      throw new Error('正文规则未取到内容');
    }
    return content;
  }

  /** 把文章序列化成脚本里的 `rssArticle` 对象（上游 `RssArticle` 的公开字段）。 */
  private static articleState(article: RssArticle): Record<string, string> {
    const state: Record<string, string> = {
      'origin': article.origin,
      'sort': article.sort,
      'title': article.title,
      'link': article.link,
      'order': String(article.order),
      'pubDate': article.pubDate ?? '',
      'description': article.description ?? '',
      'content': article.content ?? '',
      'image': article.image ?? '',
      'groupName': article.groupName,
      'read': String(article.read),
      'type': String(article.type),
      'durPos': String(article.durPos)
    };
    return state;
  }

  /** 把 `RssArticle.variable`（JSON 串）还原成键值对；非法 JSON 当空表。 */
  private static parseVariable(raw: string): Record<string, string> {
    const values: Record<string, string> = {};
    if (raw.length === 0) {
      return values;
    }
    try {
      const parsed = JSON.parse(raw) as Record<string, Object>;
      const keys = Object.keys(parsed);
      for (let index = 0; index < keys.length; index++) {
        const key = keys[index];
        values[key] = String(parsed[key] ?? '');
      }
    } catch (_) {
      // 上游 `RssArticle.variableMap` 解析失败也是空表（`GSON.fromJsonObject(...).getOrNull() ?: hashMapOf()`）。
    }
    return values;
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
