// 单源网页服务（P2）：searchBook / getBookInfo / getChapterList / getContent 四步。
// 对应上游 model/webBook/WebBook.kt（510 行）。链路范式来自 P0-ter 探针（已上机验证）。
import {
  AnalyzeRule, AnalyzeUrl, Book, BookChapter, BookSource, BookSourceScriptRunner, BookUrlResolver, HttpResponse,
  RuleBatchExecutionRequest, RuleBatchExecutionResult, RuleExecutionService, RuleFieldRequest, SourceRuntimeStage
} from '@legado/sourceengine';
import { AppLog } from '../lib/AppLog';
import { decodeEntities } from '../lib/HtmlDom';
import { formatHtml, formatKeepImg } from '../lib/HtmlFormatter';
import { bookTypeOfSource } from '../model/Book';
import { ReaderSettingsRepository } from '../data/repository/ReaderSettingsRepository';
import { SourceHttp } from './SourceHttp';
import { RemoteBookDetail, RemoteChapter, SearchBookItem, SourceStageState } from './SourceModels';
import { appContainer } from '../di/AppContainer';

/** fetch 的返回载体（ArkTS 不允许匿名对象字面量作类型）。 */
interface FetchResult {
  resp: HttpResponse;
  base: string;
  /**
   * 请求前的规则地址（上游 `AnalyzeUrl.ruleUrl`，`AnalyzeUrl.kt:114/165`）。
   *
   * 上游 `BookList.getInfoItem`（`BookList.kt:161`）用它算书地址：
   * `NetworkUtils.getAbsoluteURL(analyzeUrl.url, analyzeUrl.ruleUrl)`。
   * 本地在 `fetch` 里已经求值过模板，顺手带出来，避免再算一遍。
   */
  ruleUrl: string;
}

/** 一章正文的完整结果：正文文本 + 音频书歌词（非音频书歌词恒为空串）。 */
export interface ChapterContentResult {
  text: string;
  lyric: string;
}

/** 一页正文的解析结果：净化后的文本、该页给出的后续页地址、该页的有效 baseUrl、该页的歌词。 */
interface ContentPage {
  text: string;
  nextUrls: string[];
  base: string;
  /**
   * 音频书的歌词（上游 `BookContent.kt:141` 的 `subContent` 求值结果）。
   *
   * 非音频书恒为空串。上游把结果 `bookChapter.putVariable("lyric", subContent)` 写进章节变量，
   * 由 `AudioPlay.contentLoadFinish` 读 `chapter.getVariable("lyric")` 取用；本地 `BookChapter`
   * 是 interface，写变量只能整串 JSON 覆盖，所以这里先把歌词带出来，由调用方落盘。
   */
  lyric: string;
}

/**
 * 一批字段的求值结果：逐 item 的字段值 + 这一批结束时累积的变量快照。
 *
 * 上游 `AnalyzeRule` 一次实例贯穿整段解析，`java.put`/`@put:` 写进去的键对后续字段与后续阶段
 * 都可见（`AnalyzeRule.kt:801-827`）。本地每次 `evalFields` 都是新实例，只能靠这里把变量带出去。
 */
interface EvalBatchResult {
  rows: Record<string, string>[];
  variables: SourceStageState;
  /**
   * 逐 item 的上下文快照（JSON 串）。
   *
   * 上游搜索/目录阶段对每个条目都新建一个 `SearchBook`/`BookChapter` 并
   * `analyzeRule.setRuleData(...)`（`BookList.kt:211-216`、`BookChapterList.kt:232-271`），
   * 所以 `java.put` 只落在这一条上。引擎每个 item 都是新 `AnalyzeRule` 实例，
   * `RuleBatchExecutionResult.contextValues` 正好逐条对应，这里原样透出。
   */
  itemContexts: string[];
  /** 本批的规则求值错误（含被回退/跳过的字段），用于自检与日志。 */
  errors: string[];
}

/** 列表规则前导 `-` / `+` 的剥离结果。`minus`/`plus` 供消费点决定是否反转、是否补全 URL。 */
interface ListRulePrefix {
  rule: string;
  minus: boolean;
  plus: boolean;
}

export class WebBookService {
  /** 发起一个请求并返回响应 + 有效 baseUrl；失败时抛带可读原因的 Error。 */
  private static async fetch(
    source: BookSource, urlTemplate: string, keyword: string, page: number
  ): Promise<FetchResult> {
    const resolved = SourceHttp.evalTemplate(urlTemplate, keyword, page);
    const au = SourceHttp.newAnalyzer(source);
    // 【@js: URL 规则求值】探索分类 URL 常是「@js:...」脚本（读 page/key 拼地址），
    // 引擎 AnalyzeUrl.fetch 会在 parse 前于受控运行时求值；这里把 page/key 传进去（对齐上游 bindings）。
    au.setUrlContext(keyword, page);
    const resp = await au.fetch(resolved);
    if (!resp.success || resp.statusCode === 0 || !resp.body) {
      const reason = `HTTP ${resp.statusCode} ${resp.error || ''}`.trim();
      throw new Error(reason);
    }
    const base = BookUrlResolver.effectiveBase(resp, resolved, source.bookSourceUrl);
    const result: FetchResult = { resp: resp, base: base, ruleUrl: resolved };
    return result;
  }

  /**
   * 用引擎的规则执行网关批量求值一批字段。
   *
   * 为什么不能直接调 `AnalyzeRule.getString`：那是轻量解释器，只覆盖简单拼接与少数 `java.*`
   * 调用；遇到多行 `@js:` 脚本（如七猫官方源 `ruleSearch.bookUrl` 要构造带签名的详情地址）
   * 会落进 `AnalyzeRule.evalJsTemplate` 的兜底分支，打印「复杂 @js: 规则暂不支持」并返回空串，
   * 表现就是搜索结果拿不到 bookUrl、点不进详情页。
   *
   * `RuleExecutionService` 会先用 `BookSourceRuntimeRouter.decide` 判断该规则是否需要完整
   * JavaScript；需要时把整段脚本送进 ArkWeb 运行时执行（可用 jsLib、java.*、source.*），
   * 与上游 Rhino 的行为一致；不需要时仍走轻量解释器，不额外付出运行时开销。
   *
   * `resolveUrl` 为 true 的字段在这里就完成相对地址补全，与 `AnalyzeRule.getString(rule, true)`
   * 同语义。
   *
   * `variables` 承载上游那条 chapter → book → ruleData → source 变量链在本地的等价物：
   * 传进来的是上一阶段的产出，返回的是本阶段结束后的快照。`book`/`chapter` 直接交给引擎，
   * `java.put`/`@put:` 因此能落到与上游相同的层（`AnalyzeRule.kt:801-827`）。
   */
  private static async evalFieldsDetailed(
    source: BookSource, stage: string, base: string, items: string[], fields: RuleFieldRequest[],
    book: Book | null = null, chapter: BookChapter | null = null,
    variables: SourceStageState | null = null, chapters: BookChapter[] = []
  ): Promise<EvalBatchResult> {
    const carried: SourceStageState = variables === null ? new SourceStageState() : variables;
    if (items.length === 0 || fields.length === 0) {
      return { rows: [], variables: carried, itemContexts: [], errors: [] };
    }
    // 上游 Book/SearchBook 的变量列就是这一层的载体：把调用方带过来的快照写回实体，
    // 引擎的 AnalyzeRule.setRuleData/setChapter 才能读到上一阶段 put 进去的键。
    if (book !== null && carried.bookVariable.length > 0) {
      book.replaceVariable(carried.bookVariable);
    }
    if (chapter !== null && carried.chapterVariable.length > 0) {
      chapter.replaceVariable(carried.chapterVariable);
    }
    const request = new RuleBatchExecutionRequest();
    request.source = source;
    request.stage = stage;
    request.baseUrl = base;
    request.contents = items;
    request.fields = fields;
    request.book = book;
    request.chapter = chapter;
    // 逐条章节（目录批）：一次求值跑完整页，由引擎按 item 下标切换章节对象，
    // 对齐上游 `BookChapterList.kt:232-271` 在同一个 AnalyzeRule 上逐条 setChapter。
    request.chapters = chapters;
    request.contextValues = WebBookService.parseContextValues(carried.contextValues);
    const result: RuleBatchExecutionResult = await RuleExecutionService.get().executeBatch(request);
    if (result.errors.length > 0) {
      AppLog.put(`规则求值告警 书源:${source.bookSourceUrl} 阶段:${stage} ${result.errors.join('；')}`);
    }
    const rows: Record<string, string>[] = [];
    for (let index = 0; index < items.length; index++) {
      const row: Record<string, string> = index < result.values.length ? result.values[index] : {};
      rows.push(row);
    }
    // 变量快照：实体上的 variable 列由引擎在执行过程中写入（AnalyzeRule.put → Book.putVariable），
    // contextValues 由引擎按 item 回传，取最后一项即整批结束时的状态。
    const next: SourceStageState = new SourceStageState();
    next.bookVariable = book !== null ? book.variable : carried.bookVariable;
    next.chapterVariable = chapter !== null ? chapter.variable : carried.chapterVariable;
    next.contextValues = result.contextValues.length > 0 ?
      result.contextValues[result.contextValues.length - 1] : carried.contextValues;
    return { rows: rows, variables: next, itemContexts: result.contextValues, errors: result.errors };
  }

  /** 只要字段值的简化入口（不需要变量时用它，保持原调用点简洁）。 */
  private static async evalFields(
    source: BookSource, stage: string, base: string, items: string[], fields: RuleFieldRequest[],
    book: Book | null = null, chapter: BookChapter | null = null,
    variables: SourceStageState | null = null, chapters: BookChapter[] = []
  ): Promise<Record<string, string>[]> {
    const batch = await WebBookService.evalFieldsDetailed(source, stage, base, items, fields, book, chapter,
      variables, chapters);
    return batch.rows;
  }

  /** 从批量求值结果里取一个字段；缺失时返回空串。 */
  private static fieldOf(row: Record<string, string>, name: string): string {
    const value = row[name];
    return value === undefined || value === null ? '' : value;
  }

  /** 把上一阶段带下来的上下文 JSON 串解析成引擎要的键值表；坏数据按空表处理。 */
  private static parseContextValues(raw: string): Record<string, string> {
    if (raw.length === 0) {
      return {};
    }
    try {
      const parsed = JSON.parse(raw) as Record<string, Object>;
      const values: Record<string, string> = {};
      for (const key of Object.keys(parsed)) {
        values[key] = String(parsed[key] ?? '');
      }
      return values;
    } catch (_) {
      return {};
    }
  }

  /**
   * 简介净化，逐行对齐上游 `model/webBook/BookInfo.kt:126-138`：
   *   - 以 `<usehtml>` / `<md>` / `<useweb>` 开头的必须原样保留（书源交互标记，清掉就废了）；
   *   - 其余走 `HtmlFormatter.format(...)`，再 `take(5000)`，结果为空时不覆盖。
   */
  private static normalizeIntro(raw: string): string {
    const trimmed = raw.trimStart();
    if (trimmed.startsWith('<usehtml>') || trimmed.startsWith('<md>') || trimmed.startsWith('<useweb>')) {
      return trimmed;
    }
    return formatHtml(trimmed).substring(0, 5000);
  }

  /**
   * 从 `listResult` 字段里取字符串数组。
   *
   * `RuleFieldRequest.listResult` 让网关把结果序列化成 JSON 数组字符串（`RuleExecutionService`
   * 的 `JSON.stringify(analyzer.getStringList(...))`），这里解析回数组。上游对应的是
   * `AnalyzeRule.getStringList` 的返回值。
   */
  private static stringListOf(row: Record<string, string>, name: string): string[] {
    const raw = WebBookService.fieldOf(row, name);
    if (raw.length === 0) { return []; }
    try {
      const parsed = JSON.parse(raw) as Object;
      if (!Array.isArray(parsed)) {
        return [raw];
      }
      const values: string[] = [];
      for (const one of parsed as Object[]) {
        const text = String(one || '');
        if (text.length > 0) { values.push(text); }
      }
      return values;
    } catch (_) {
      return [raw];
    }
  }

  /** 给规则引擎挂公共上下文（key/page）。 */
  private static newRule(body: string, base: string, keyword: string, page: number): AnalyzeRule {
    const rule = new AnalyzeRule(body, base);
    rule.setJsVar('key', keyword);
    rule.setJsVar('page', String(page));
    rule.getContext().put('key', keyword);
    rule.getContext().put('page', String(page));
    return rule;
  }

  /**
   * 列表规则求值，对齐上游 `AnalyzeRule.getElements`（`AnalyzeRule.kt:419-445`）：
   * 按 `splitSourceRule(rule, allInOne = true)` 分段串联，脚本段走完整 ArkWeb 运行时。
   *
   * 本地原来直接 `AnalyzeRule.getElements`，那条路径只认「整条就是一个 `<js>` 块」，
   * `<js>…</js>$.data.books`、`.book-card@js:…` 这类真实多段规则会被当成单段而返回空。
   */
  private static async resolveListElements(
    source: BookSource, stage: string, base: string, body: string, listRule: string,
    book: Book | null = null, chapter: BookChapter | null = null,
    variables: SourceStageState | null = null, chapters: BookChapter[] = []
  ): Promise<string[]> {
    const carried: SourceStageState = variables === null ? new SourceStageState() : variables;
    const request = new RuleBatchExecutionRequest();
    request.source = source;
    request.stage = stage;
    request.baseUrl = base;
    request.contents = [body];
    request.book = book;
    request.chapter = chapter;
    request.chapters = chapters;
    request.contextValues = WebBookService.parseContextValues(carried.contextValues);
    return RuleExecutionService.get().resolveElementRule(request, listRule);
  }

  /**
   * 剥掉列表规则的前导 `-` / `+`（上游 `BookList.kt:89-96`、`BookChapterList.kt:57-65`）。
   *
   * `+` 表示「列表项 URL 不要自动补全」。`-` 的含义由消费点决定，两个消费点的语义相反：
   * 书列表 `-` → 结果反转（`BookList.kt:145-146 if (reverse) bookList.reverse()`）；
   * 目录 `-` → **不**反转（`BookChapterList.kt:126-127 if (!reverse) chapterList.reverse()`，
   * 因为网页目录通常是倒序，默认就要翻）。所以这里只负责剥离与报告，不替消费点做反转。
   */
  private static stripListPrefix(listRule: string): ListRulePrefix {
    let rule = listRule;
    let minus = false;
    if (rule.startsWith('-')) {
      minus = true;
      rule = rule.substring(1);
    }
    let plus = false;
    if (rule.startsWith('+')) {
      plus = true;
      rule = rule.substring(1);
    }
    return { rule: rule, minus: minus, plus: plus };
  }

  /** 第一步：搜索。取 searchUrl → getElements(bookList) → 逐字段求值。 */
  static async searchBook(
    source: BookSource, keyword: string, page: number
  ): Promise<SearchBookItem[]> {
    const sr = source.searchRule;
    if (!source.searchUrl || !sr.bookList) {
      throw new Error('源缺少 searchUrl 或 ruleSearch.bookList');
    }
    const fetched = await WebBookService.fetch(source, source.searchUrl, keyword, page);
    const resp = fetched.resp;
    const base = fetched.base;
    // 上游 BookList.kt:62-81：搜索地址本身就命中 bookUrlPattern 时，这页是详情页而不是列表页，
    // 直接按详情页规则解析出单条，连列表规则都不跑。
    const urlPattern = source.bookUrlPattern;
    if (urlPattern.length > 0 && WebBookService.matchesWhole(urlPattern, base)) {
      const single = await WebBookService.getInfoItem(
        source, base, resp.body, fetched.ruleUrl);
      return single === null ? [] : [single];
    }
    // 列表规则走分段求值（上游 AnalyzeRule.getElements）：脚本段进完整 ArkWeb 运行时。
    const prefix: ListRulePrefix = WebBookService.stripListPrefix(sr.bookList);
    const elements = await WebBookService.resolveListElements(
      source, SourceRuntimeStage.SEARCH, base, resp.body, prefix.rule);
    // 上游 BookList.kt:99-113：列表规则什么都没解析出来、且源没有 bookUrlPattern 时，
    // 说明这页其实就是详情页（单书源常见写法），退回按详情页规则解析单条。
    if (elements.length === 0) {
      if (urlPattern.length > 0) return [];
      const single = await WebBookService.getInfoItem(
        source, base, resp.body, fetched.ruleUrl);
      return single === null ? [] : [single];
    }
    // 防止整页被当成一条（规则写错时常见）：单条且几乎等于整页视为规则失败。
    if (elements.length === 1 && resp.body.length > 1000 && elements[0].length >= resp.body.length * 0.9) {
      throw new Error('getElements 把整页当结果');
    }
    const fields: RuleFieldRequest[] = [
      new RuleFieldRequest('bookUrl', sr.bookUrl, true),
      new RuleFieldRequest('name', sr.name),
      new RuleFieldRequest('author', sr.author),
      // 上游 getStringList(ruleKind)?.joinToString(",")（BookList.kt:229）。
      new RuleFieldRequest('kind', sr.kind, false, true),
      new RuleFieldRequest('coverUrl', sr.coverUrl, true),
      new RuleFieldRequest('intro', sr.intro),
      new RuleFieldRequest('lastChapter', sr.lastChapter),
      new RuleFieldRequest('wordCount', sr.wordCount),
      new RuleFieldRequest('updateTime', sr.updateTime)
    ];
    const batch = await WebBookService.evalFieldsDetailed(
      source, SourceRuntimeStage.SEARCH, base, elements, fields);
    return WebBookService.listItemsOf(source, base, resp.body, batch);
  }

  /**
   * 把一批列表字段求值结果组装成搜索结果（对齐上游 `BookList.getSearchItem`，`BookList.kt:193-291`）。
   *
   * 逐字段口径：
   *   - `name`/`author` 过 `formatBookName`/`formatBookAuthor`；
   *   - `kind` 是 `getStringList(...).joinToString(",").take(1000)`；
   *   - `wordCount` 过 `wordCountFormat`；
   *   - `intro` 过 `HtmlFormatter.format(...).take(5000)`（注意：这里**不**走详情页的
   *     `<usehtml>` 判断，上游列表路径没有那个分支）；
   *   - `latestChapterTitle` 与 `SearchBook.init` 的 `take(200)`；
   *   - `bookUrl` 为空时退回 `baseUrl`；
   *   - `bookUrl` 恰好等于 `baseUrl` 时把这一页 HTML 存进 `infoHtml`（上游 `BookList.kt:135`
   *     的 `if (baseUrl == searchBook.bookUrl) searchBook.infoHtml = body`）；
   *   - `coverUrl` 非空才补绝对地址。
   */
  private static listItemsOf(
    source: BookSource, base: string, body: string, batch: EvalBatchResult
  ): SearchBookItem[] {
    const items: SearchBookItem[] = [];
    for (let index = 0; index < batch.rows.length; index++) {
      const row: Record<string, string> = batch.rows[index];
      const name = WebBookService.formatBookName(WebBookService.fieldOf(row, 'name'));
      // 上游 `if (searchBook.name.isNotEmpty())` 才继续取值并返回。
      if (name.length === 0) { continue; }
      const kind = WebBookService.stringListOf(row, 'kind').join(',').substring(0, 1000);
      const bookUrl = WebBookService.fieldOf(row, 'bookUrl');
      const coverUrl = WebBookService.fieldOf(row, 'coverUrl');
      const item: SearchBookItem = {
        bookUrl: bookUrl.length > 0 ? bookUrl : base,
        origin: source.bookSourceUrl,
        originName: source.bookSourceName,
        name: name,
        author: WebBookService.formatBookAuthor(WebBookService.fieldOf(row, 'author')),
        kind: kind,
        coverUrl: coverUrl.length > 0 ? BookUrlResolver.resolve(coverUrl, base) : '',
        intro: formatHtml(WebBookService.fieldOf(row, 'intro')).substring(0, 5000),
        lastChapter: WebBookService.fieldOf(row, 'lastChapter').substring(0, 200),
        wordCount: WebBookService.wordCountText(WebBookService.fieldOf(row, 'wordCount')),
        updateTime: WebBookService.fieldOf(row, 'updateTime'),
        tocUrl: '',
        // 上游 BookList.kt:212 `searchBook.type = bookSource.getBookType()`。
        type: bookTypeOfSource(source.bookSourceType),
        // 每条结果独立的变量快照（上游 BookList.kt:211-216 的 SearchBook.variable）。
        variable: index < batch.itemContexts.length ? batch.itemContexts[index] : ''
      };
      // 上游 `BookList.kt:135`：书地址就是当前页地址时，这一页本身就是详情页。
      if (item.bookUrl === base) {
        item.infoHtml = body;
      }
      items.push(item);
    }
    return items;
  }

  /**
   * 发现：取分类 URL → 解析书列表（对齐上游 `WebBook.exploreBookAwait`，`WebBook.kt:107-145`）。
   *
   * `key`/`isSearch` 是上游同一条链路的两个分支开关（`BookList.analyzeBookList`，`BookList.kt:60-140`）：
   *   - `isSearch = key != null`（上游 `exploreBooks(bookSource, url, page, key)` 就是这么算的）。开启时规则取
   *     `searchRule`、先试 `bookUrlPattern` 命中当详情页，且不跑 `checkExploreJson`；
   *   - 关闭时若 `exploreRule.bookList` 为空，同样回退到 `searchRule`（`BookList.kt:82-86`）。
   *
   * 本地原实现固定取 `exploreRule`、没有 `key`，与上游不等价；这里补齐。两个参数都有默认值，
   * 现有四个调用点（发现页、书源校验、调试、相关书）行为不变。
   */
  static async exploreBook(
    source: BookSource, urlTemplate: string, page: number,
    key: string = '', isSearch: boolean = false
  ): Promise<SearchBookItem[]> {
    // 上游 `BookList.kt:82-86`：规则选择在取页之前定下来。
    const er = source.exploreRule;
    const sr = source.searchRule;
    const useSearchRule: boolean = isSearch || !er.bookList;
    const bookListRule: string = useSearchRule ? sr.bookList : er.bookList;
    if (!bookListRule) {
      throw new Error(useSearchRule ? '源缺少 ruleSearch.bookList' : '源缺少 ruleExplore.bookList');
    }
    const fetched = await WebBookService.fetch(source, urlTemplate, key, page);
    const resp = fetched.resp;
    const base = fetched.base;
    // 上游 `BookList.kt:62-81`：仅在搜索语义下才用 bookUrlPattern 把这页当详情页。
    if (isSearch && source.bookUrlPattern.length > 0
      && WebBookService.matchesWhole(source.bookUrlPattern, base)) {
      const single = await WebBookService.getInfoItem(
        source, base, resp.body, fetched.ruleUrl);
      return single === null ? [] : [single];
    }
    const stage: string = useSearchRule ? SourceRuntimeStage.SEARCH : SourceRuntimeStage.EXPLORE;
    const prefix: ListRulePrefix = WebBookService.stripListPrefix(bookListRule);
    const elements = await WebBookService.resolveListElements(
      source, stage, base, resp.body, prefix.rule);
    if (elements.length === 0) {
      // 上游 BookList.kt:99-113 的空列表回退同样适用于发现页（条件只看 bookUrlPattern，不看 isSearch）。
      if (source.bookUrlPattern.length > 0) return [];
      const single = await WebBookService.getInfoItem(
        source, base, resp.body, fetched.ruleUrl);
      return single === null ? [] : [single];
    }
    if (elements.length === 1 && resp.body.length > 1000 && elements[0].length >= resp.body.length * 0.9) {
      throw new Error('getElements 把整页当结果');
    }
    // 上游 `BookList.kt:114-122`：字段全部取自选中的那份规则，不会搜索取一半、发现取一半。
    const rules = useSearchRule ? sr : er;
    const fields: RuleFieldRequest[] = [
      new RuleFieldRequest('bookUrl', rules.bookUrl, true),
      new RuleFieldRequest('name', rules.name),
      new RuleFieldRequest('author', rules.author),
      // 上游 getStringList(ruleKind)?.joinToString(",")（BookList.kt:229）。
      new RuleFieldRequest('kind', rules.kind, false, true),
      new RuleFieldRequest('coverUrl', rules.coverUrl, true),
      new RuleFieldRequest('intro', rules.intro),
      new RuleFieldRequest('lastChapter', rules.lastChapter),
      new RuleFieldRequest('wordCount', rules.wordCount),
      new RuleFieldRequest('updateTime', rules.updateTime)
    ];
    const batch = await WebBookService.evalFieldsDetailed(
      source, stage, base, elements, fields);
    return WebBookService.listItemsOf(source, base, resp.body, batch);
  }

  /**
   * 取网页文件的下载直链（对应上游 `BookInfo.kt:171` 的
   * `analyzeRule.getStringList(infoRule.downloadUrls, isUrl = true)`）。
   *
   * 引擎的 `BookInfoRule` 没有 downloadUrls 字段（`Book.ts:429-441`），
   * 所以这里直接从书源原始 JSON 里读规则串，再交给同一个规则执行网关求值——
   * 规则语法（含 `@js:`）与其它字段完全一致，复杂脚本同样走完整运行时。
   */
  private static async downloadUrlsOf(
    source: BookSource, base: string, content: string
  ): Promise<string[]> {
    const pattern = WebBookService.bookInfoDownloadUrlRule(source);
    if (pattern.length === 0) { return []; }
    try {
      const rows = await WebBookService.evalFields(
        source, SourceRuntimeStage.BOOK_INFO, base, [content],
        [new RuleFieldRequest('downloadUrls', pattern, true, true)]);
      const raw = rows.length > 0 ? WebBookService.fieldOf(rows[0], 'downloadUrls') : '';
      if (raw.length === 0) { return []; }
      const parsed = JSON.parse(raw) as Object;
      if (!Array.isArray(parsed)) { return []; }
      const urls: string[] = [];
      for (const one of parsed as Object[]) {
        const text = String(one || '');
        if (text.length === 0) { continue; }
        urls.push(BookUrlResolver.resolve(text, base));
      }
      return urls;
    } catch (e) {
      AppLog.put(`下载直链规则失败 书源:${source.bookSourceUrl} ${e instanceof Error ? e.message : String(e)}`);
      return [];
    }
  }

  /** 从书源原始 JSON 里取 `ruleBookInfo.downloadUrls` 规则串。 */
  private static bookInfoDownloadUrlRule(source: BookSource): string {
    const raw = source.rawSourceJson;
    if (raw === undefined || raw.length === 0) { return ''; }
    try {
      const parsed = JSON.parse(raw) as Record<string, Object>;
      const ruleBookInfo = parsed['ruleBookInfo'];
      if (ruleBookInfo === null || ruleBookInfo === undefined || typeof ruleBookInfo !== 'object') {
        return '';
      }
      const value = (ruleBookInfo as Record<string, Object>)['downloadUrls'];
      return typeof value === 'string' ? value : '';
    } catch (_) {
      return '';
    }
  }

  /**
   * 第二步：详情。取详情页 → 跑 init → 逐字段求值。
   *
   * 对齐上游 `BookInfo.kt:56-63`：`infoRule.init` 求值后，**它的返回值会成为后续字段解析的内容**
   * （`analyzeRule.setContent(analyzeRule.getElement(it))`）。七猫官方源正是靠这一步：init 脚本
   * 请求详情 API 并把 JSON 赋给 `result`，后面的 `book.title` / `book.author` 等路径规则全都作用
   * 在这段新内容上。旧实现只跑 init 却丢弃返回值、继续拿原始响应体解析，导致详情字段全空。
   *
   * 变量链：上游 `BookInfo.kt:41` 用 `AnalyzeRule(book, bookSource)`，同一个实例跑 init 与全部字段，
   * 所以 `ruleBookInfo.name` 的 `@put:{"bid":…}` 写进 `book.variable` 后，目录/正文阶段还能读到。
   * 本地 init 与字段是两批求值、四个阶段是四次调用，因此这里：①用调用方带下来的变量造一个引擎
   * `Book` 并交给两批求值；②把该 `Book` 结束时的 `variable` 回填到 `RemoteBookDetail.variable`。
   */
  static async getBookInfo(
    source: BookSource, bookUrl: string, variables: SourceStageState | null = null,
    infoHtml: string = ''
  ): Promise<RemoteBookDetail> {
    const carried: SourceStageState = variables === null ? new SourceStageState() : variables;
    const engineBook: Book = WebBookService.engineBook(source, bookUrl, carried.bookVariable);
    // 上游 `WebBook.getBookInfoAwait`（`WebBook.kt:251-258`）：搜索结果已经带着详情页 HTML
    // （`SearchBook.infoHtml`）时，**不再发请求**，直接拿这段 HTML 跑详情解析，
    // 且此时 `baseUrl` 与 `redirectUrl` 都是 `book.bookUrl`。
    if (infoHtml.length > 0) {
      const reused = await WebBookService.analyzeBookInfo(
        source, bookUrl, bookUrl, infoHtml, carried, engineBook);
      reused.tocUrl = reused.tocUrl
        ? BookUrlResolver.resolve(reused.tocUrl, bookUrl)
        : bookUrl;
      return reused;
    }
    const fetched = await WebBookService.fetch(source, bookUrl, '', 1);
    const detail = await WebBookService.analyzeBookInfo(
      source, bookUrl, fetched.base, fetched.resp.body, carried, engineBook);
    // 上游口径：tocUrl 为空时用 bookUrl 本身当目录地址（`BookInfo.kt:170-171`）。
    detail.tocUrl = detail.tocUrl
      ? BookUrlResolver.resolve(detail.tocUrl, fetched.base)
      : bookUrl;
    return detail;
  }

  /**
   * 详情页字段解析本体（上游 `BookInfo.analyzeBookInfo`，`BookInfo.kt:52-184`）。
   *
   * 抽出来的理由：上游 `BookList.getInfoItem`（`BookList.kt:154-191`）在「列表为空」与
   * 「URL 命中 bookUrlPattern」两条路径上，**复用已经拿到的 body** 跑同一套详情解析，
   * 不再发第二次请求。本地若让 `getInfoItem` 去调 `getBookInfo`，就要多抓一次页面。
   *
   * @param bookUrl 上游 `book.bookUrl`（`getInfoItem` 里已按 `analyzeUrl.url` 算好）
   * @param base 有效 baseUrl，同时充当上游的 `baseUrl` 与 `redirectUrl`
   */
  private static async analyzeBookInfo(
    source: BookSource, bookUrl: string, base: string, body: string,
    carried: SourceStageState, engineBook: Book
  ): Promise<RemoteBookDetail> {
    const ir = source.bookInfoRule;
    let content: string = body;
    let stageState: SourceStageState = carried;
    if (ir.init && ir.init.length > 0) {
      try {
        const initBatch = await WebBookService.evalFieldsDetailed(
          source, SourceRuntimeStage.BOOK_INFO, base, [content],
          [new RuleFieldRequest('init', ir.init)], engineBook, null, carried);
        const initValue = initBatch.rows.length > 0 ? WebBookService.fieldOf(initBatch.rows[0], 'init') : '';
        if (initValue.length > 0) { content = initValue; }
        stageState = initBatch.variables;
      } catch (e) {
        // init 失败不阻断其余字段，与上游一致（上游只是让它把内容换掉，失败就还用原内容）。
        AppLog.put(`详情页初始化规则失败 书源:${source.bookSourceUrl} ${e instanceof Error ? e.message : String(e)}`);
      }
    }
    const fields: RuleFieldRequest[] = [
      new RuleFieldRequest('name', ir.name),
      new RuleFieldRequest('author', ir.author),
      // 上游 BookInfo.kt:94-96：kind 走 getStringList(...).joinToString(",").take(1000)。
      new RuleFieldRequest('kind', ir.kind, false, true),
      new RuleFieldRequest('coverUrl', ir.coverUrl, true),
      new RuleFieldRequest('intro', ir.intro),
      new RuleFieldRequest('lastChapter', ir.lastChapter),
      new RuleFieldRequest('wordCount', ir.wordCount),
      new RuleFieldRequest('updateTime', ir.updateTime),
      new RuleFieldRequest('tocUrl', ir.tocUrl, true)
    ];
    const batch = await WebBookService.evalFieldsDetailed(
      source, SourceRuntimeStage.BOOK_INFO, base, [content], fields, engineBook, null, stageState);
    const row: Record<string, string> = batch.rows.length > 0 ? batch.rows[0] : {};
    const detail: RemoteBookDetail = {
      bookUrl: bookUrl,
      origin: source.bookSourceUrl,
      originName: source.bookSourceName,
      // 上游 BookInfo.kt:79-88：name/author 都过 formatBookName/formatBookAuthor。
      name: WebBookService.formatBookName(WebBookService.fieldOf(row, 'name')),
      author: WebBookService.formatBookAuthor(WebBookService.fieldOf(row, 'author')),
      kind: WebBookService.stringListOf(row, 'kind').join(',').substring(0, 1000),
      coverUrl: WebBookService.fieldOf(row, 'coverUrl'),
      intro: WebBookService.normalizeIntro(WebBookService.fieldOf(row, 'intro')),
      lastChapter: WebBookService.fieldOf(row, 'lastChapter'),
      // 上游 BookInfo.kt:105-109：字数过 wordCountFormat。
      wordCount: WebBookService.wordCountText(WebBookService.fieldOf(row, 'wordCount')),
      updateTime: WebBookService.fieldOf(row, 'updateTime'),
      tocUrl: WebBookService.fieldOf(row, 'tocUrl'),
      // 上游 WebBook.kt:246-250：详情阶段在 !fixedType 时把 type 重置为书源类型位。
      type: bookTypeOfSource(source.bookSourceType),
      // 上游 Book.variable：本阶段 @put:/java.put 的落点，下一阶段据此恢复。
      variable: engineBook.variable,
      contextValues: batch.variables.contextValues,
      downloadUrls: await WebBookService.downloadUrlsOf(source, base, content)
    };
    if (detail.coverUrl) detail.coverUrl = BookUrlResolver.resolve(detail.coverUrl, base);
    // 上游 `BookInfo.kt:163-169`：tocUrl 求值后为空就用 baseUrl 兜底；**若 tocUrl 与当前页
    // 是同一地址，这一页同时是目录页**，把 body 存进 `book.tocHtml`，供目录/正文阶段复用
    // （`WebBook.kt:330-338` 与 `WebBook.kt:410-418` 都先看它非空就不再发请求）。
    // 上游比较的是 `getString(tocUrl, isUrl = true)` 得到的绝对地址与 baseUrl，所以这里先补全。
    const absoluteToc = detail.tocUrl.length > 0
      ? BookUrlResolver.resolve(detail.tocUrl, base)
      : base;
    if (absoluteToc === base) {
      detail.tocHtml = body;
    }
    return detail;
  }

  /**
   * 把一页详情页 HTML 解析成一条搜索结果（对齐上游 `BookList.getInfoItem`，`BookList.kt:154-191`）。
   *
   * 复用调用方已取到的 `body`：上游在这条路径上不再发第二次请求，所以这里不能去调 `getBookInfo`。
   *
   * @param ruleUrl 上游 `analyzeUrl.ruleUrl`（请求模板串），与 `base` 一起算出 `book.bookUrl`
   */
  private static async getInfoItem(
    source: BookSource, base: string, body: string, ruleUrl: string
  ): Promise<SearchBookItem | null> {
    // 上游 `NetworkUtils.getAbsoluteURL(analyzeUrl.url, analyzeUrl.ruleUrl)`。
    const bookUrl = ruleUrl.length > 0 ? BookUrlResolver.resolve(ruleUrl, base) : base;
    const engineBook = WebBookService.engineBook(source, bookUrl, '');
    const detail = await WebBookService.analyzeBookInfo(
      source, bookUrl, base, body, new SourceStageState(), engineBook);
    // 上游 `if (book.name.isNotBlank())` 才产出搜索结果；此时 name 已被 `BookInfo` 里的
    // `formatBookName` 处理过（`BookList.kt:186` 直接用 `book.name`，不再格式化第二次）。
    const name = detail.name;
    if (name.length === 0) return null;
    const tocUrl = detail.tocUrl.length > 0
      ? BookUrlResolver.resolve(detail.tocUrl, base)
      : bookUrl;
    const item: SearchBookItem = {
      bookUrl: bookUrl,
      origin: source.bookSourceUrl,
      originName: source.bookSourceName,
      name: name,
      author: detail.author,
      kind: detail.kind,
      coverUrl: detail.coverUrl,
      intro: detail.intro,
      lastChapter: detail.lastChapter,
      wordCount: detail.wordCount,
      updateTime: detail.updateTime,
      tocUrl: tocUrl,
      // 上游 `BookList.kt:186` 返回的是 `book.toSearchBook()`，type 由 `getInfoItem`
      // 里 `book.type = bookSource.getBookType()`（`BookList.kt:173`）写好后原样带过来。
      type: detail.type,
      variable: detail.variable,
      // 上游 `BookList.kt:71/:104`：`getInfoItem(...)?.let { it.infoHtml = body }`。
      // 这一页本身就是详情页，加书时不必再抓一次（`WebBook.kt:251-258`）。
      infoHtml: body,
      tocHtml: detail.tocHtml
    };
    return item;
  }

  /**
   * 上游 `bookUrlPattern` 用 `baseUrl.matches(pattern)` 判命中——Kotlin `matches` 是整串匹配，
   * 不是 `Regex.containsMatchIn`，所以这里显式加 `^(?:…)$`。
   */
  private static matchesWhole(pattern: string, url: string): boolean {
    try {
      return new RegExp('^(?:' + pattern + ')$').test(url);
    } catch (e) {
      return false;
    }
  }

  /** 上游 `BookHelp.formatBookName`（`BookHelp.kt:983-987`）。 */
  private static formatBookName(name: string): string {
    return WebBookService.trimAscii(name.replace(/\s+作\s*者.*|\s+\S+\s+著/g, ''));
  }

  /** 上游 `BookHelp.formatBookAuthor`（`BookHelp.kt:992-996`）。 */
  private static formatBookAuthor(author: string): string {
    return WebBookService.trimAscii(author.replace(/^\s*作\s*者[:：\s]+|\s+著/g, ''));
  }

  /** 上游 `trim { it <= ' ' }`：只削 ASCII 控制字符与空格，不去全角空格。 */
  private static trimAscii(text: string): string {
    let start = 0;
    let end = text.length;
    while (start < end && text.charCodeAt(start) <= 32) start++;
    while (end > start && text.charCodeAt(end - 1) <= 32) end--;
    return text.substring(start, end);
  }

  /**
   * 上游 `StringUtils.wordCountFormat(String?)`（`StringUtils.kt:276-293`）：
   * 非数字原样返回；数字 > 0 且 > 10000 出「万字」（保留一位小数），否则出「字」。
   */
  private static wordCountText(raw: string): string {
    const trimmed = WebBookService.trimAscii(raw);
    if (!/^-?[0-9]+$/.test(trimmed)) return raw;
    const words = parseInt(trimmed, 10);
    if (words <= 0) return '';
    if (words > 10000) {
      // DecimalFormat("#.#")：四舍五入到一位小数，整数不带小数点。
      return `${Math.round(words / 1000) / 10}万字`;
    }
    return `${words}字`;
  }

  /**
   * 造一个引擎侧 `Book` 作为规则求值的 ruleData（对齐上游 `AnalyzeRule(book, source)`）。
   *
   * 只需要带上规则脚本会读的字段与变量列：`book.name`/`book.bookUrl`/`book.author` 等
   * 在 `AnalyzeRule.get` 里走 `bookName`/`title` 与 `Book.getVariable`，其余走 ArkWeb 注入的
   * `book` 对象（`BookSourceStageWebRuntime.buildScript` 的 `bookState`）。
   */
  private static engineBook(source: BookSource, bookUrl: string, variable: string): Book {
    const book = new Book();
    book.bookUrl = bookUrl;
    book.tocUrl = bookUrl;
    book.origin = source.bookSourceUrl;
    book.originName = source.bookSourceName;
    if (variable.length > 0) { book.replaceVariable(variable); }
    return book;
  }

  /** 造一个引擎侧 `BookChapter`（对齐上游 `BookChapterList.kt:232-271` 的 setChapter）。 */
  private static engineChapter(url: string, title: string, index: number,
    bookUrl: string, variable: string): BookChapter {
    const chapter = new BookChapter();
    chapter.url = url;
    chapter.title = title;
    chapter.index = index;
    chapter.bookUrl = bookUrl;
    if (variable.length > 0) { chapter.replaceVariable(variable); }
    return chapter;
  }

  /**
   * 第三步：目录。取目录页 → getElements(chapterList) → 逐条取名/链接，处理 nextTocUrl 翻页。
   *
   * 变量链对齐上游 `BookChapterList.kt`：`:196` 构造 `AnalyzeRule(book, bookSource)`（book 作
   * ruleData，所以详情阶段 `@put:{"bid":…}` 写进 book.variable 的键在这里读得到）；`:232-271`
   * 逐 element `setContent(item)` 后 **`analyzeRule.setChapter(bookChapter)`**，章节级 `java.put`
   * 落在该章上；`:206-222` 的 nextTocUrl 也用同一个实例求值。本地逐条新建实例，因此逐条把
   * `engineChapter` 交给求值器，并把每条结束时的 chapter.variable 记到 `RemoteChapter.variable`。
   */
  static async getChapterList(
    source: BookSource, tocUrl: string, maxPages: number = 20, runPerJs: boolean = false,
    bookUrl: string = '', variables: SourceStageState | null = null, tocHtml: string = ''
  ): Promise<RemoteChapter[]> {
    const tr = source.tocRule;
    if (!tr.chapterList) throw new Error('源缺少 ruleToc.chapterList');
    // 批3（r359）：对齐上游 WebBook.kt:303-330 —— 取目录前可先跑一次源书写的 JS
    // （常见用途是刷新登录态/签名变量）。失败只记日志，不中断取目录。
    // 注意上游 getChapterListAwait(bookSource, book, runPerJs = false) 默认**不跑**，
    // 只有调用方主动传 true 才跑（BookInfoViewModel.kt:1359 那一路），
    // 刷新目录用例自己先跑 preUpdateJs 再调本方法，所以这里必须门控，否则会双跑。
    if (runPerJs && tr.preUpdateJs && tr.preUpdateJs.length > 0) {
      try {
        BookSourceScriptRunner.runRawScript(source, tr.preUpdateJs);
      } catch (e) {
        AppLog.put(`执行preUpdateJs规则失败 书源:${source.bookSourceUrl} ${e instanceof Error ? e.message : String(e)}`);
      }
    }
    const carried: SourceStageState = variables === null ? new SourceStageState() : variables;
    const engineBook: Book = WebBookService.engineBook(source, bookUrl.length > 0 ? bookUrl : tocUrl,
      carried.bookVariable);
    const chapters: RemoteChapter[] = [];
    // 目录列表规则的前导 `-`/`+`（上游 BookChapterList.kt:57-65）：`-` 剥掉后**不**反转，
    // 其余情况最后统一反转（网页目录通常倒序，`:126-127 if (!reverse) chapterList.reverse()`）。
    const prefix: ListRulePrefix = WebBookService.stripListPrefix(tr.chapterList);
    let currentUrl = tocUrl;
    let page = 0;
    while (currentUrl && page < maxPages) {
      let base: string = '';
      let body: string = '';
      // 上游 `WebBook.getChapterListAwait`（`WebBook.kt:330-338`）：书地址与目录地址相同、
      // 且详情阶段已把这一页存进 `tocHtml` 时，直接拿它当目录页，不再发请求；
      // 此时 `baseUrl` 与 `redirectUrl` 都是 `book.tocUrl`。
      if (page === 0 && tocHtml.length > 0 &&
        (bookUrl.length > 0 ? bookUrl : tocUrl) === currentUrl) {
        base = currentUrl;
        body = tocHtml;
      } else {
        const fetched = await WebBookService.fetch(source, currentUrl, '', 1);
        base = fetched.base;
        body = fetched.resp.body;
      }
      const elements = await WebBookService.resolveListElements(
        source, SourceRuntimeStage.TOC, base, body, prefix.rule,
        engineBook, null, carried, []);
      // 上游 BookChapterList.kt 的目录字段同样是 AnalyzeRule 逐条求值；含复杂 JS 的规则必须走
      // 完整运行时，否则会被轻量解释器判成「暂不支持」而返回空串。
      const fields: RuleFieldRequest[] = [
        new RuleFieldRequest('title', tr.chapterName),
        new RuleFieldRequest('url', tr.chapterUrl, true),
        new RuleFieldRequest('isVip', tr.isVip),
        new RuleFieldRequest('isPay', tr.isPay),
        new RuleFieldRequest('isVolume', tr.isVolume)
      ];
      // 整页一次求值：上游 `:232-271` 是同一个 AnalyzeRule 实例逐条 setChapter，本地对应做法
      // 是把这一页所有章节对象一起交给引擎，由它按 item 下标逐条切章节（request.chapters）。
      // 原来逐条 await 一次求值，771 章要 771 次 ArkWeb 往返（每次 ~80ms），目录要跑一分钟以上。
      const pageChapters: BookChapter[] = [];
      for (let index = 0; index < elements.length; index++) {
        pageChapters.push(WebBookService.engineChapter('', '', index, engineBook.bookUrl,
          carried.chapterVariable));
      }
      const batch = await WebBookService.evalFieldsDetailed(source, SourceRuntimeStage.TOC, base,
        elements, fields, engineBook, null, carried, pageChapters);
      const rows: Record<string, string>[] = batch.rows;
      const chapterVariables: string[] = [];
      for (let index = 0; index < pageChapters.length; index++) {
        chapterVariables.push(pageChapters[index].variable);
      }
      for (let index = 0; index < elements.length; index++) {
        const row: Record<string, string> = index < rows.length ? rows[index] : {};
        const rawTitle = WebBookService.fieldOf(row, 'title');
        const url = WebBookService.fieldOf(row, 'url');
        // 批3（r359）：卷标题判定（上游 BookChapterList.kt:231-243）。
        // 规则为空时 false；求值结果按上游 String.isTrue() 口径判真假（空串/「null」/false/no/0 为假）。
        const isVolume = WebBookService.ruleIsTrue(WebBookService.fieldOf(row, 'isVolume'));
        // 批3（r359）：逐章格式化标题（上游 BookChapterList.kt:150-160 formatJs）。
        // 环境注入 index（从 1 起）、chapter（本章 url）、title（原标题），失败保留原标题。
        let title = rawTitle;
        if (tr.formatJs && tr.formatJs.length > 0) {
          try {
            const bindings: Record<string, string> = {
              'index': String(chapters.length + 1),
              'chapter': url,
              'title': rawTitle
            };
            const formatted = BookSourceScriptRunner.runRawScript(source, tr.formatJs, bindings);
            if (formatted.length > 0) { title = formatted; }
          } catch (e) {
            AppLog.put(`格式化标题出错 书源:${source.bookSourceUrl} ${e instanceof Error ? e.message : String(e)}`);
          }
        }
        chapters.push({
          url: url,
          title: title,
          isVip: WebBookService.ruleIsTrue(WebBookService.fieldOf(row, 'isVip')),
          isPay: WebBookService.ruleIsTrue(WebBookService.fieldOf(row, 'isPay')),
          isVolume: isVolume,
          variable: index < chapterVariables.length ? chapterVariables[index] : ''
        });
      }
      page += 1;
      if (!tr.nextTocUrl) break;
      let next = '';
      try {
        // 上游 `:206-222` 的 nextTocUrl 与目录字段共用同一个 AnalyzeRule 实例，同样带 book/chapter。
        const nextBatch = await WebBookService.evalFieldsDetailed(source, SourceRuntimeStage.TOC, base,
          [body], [new RuleFieldRequest('nextTocUrl', tr.nextTocUrl, true)],
          engineBook, null, carried);
        next = nextBatch.rows.length > 0 ? WebBookService.fieldOf(nextBatch.rows[0], 'nextTocUrl') : '';
      } catch (_) {
        break;
      }
      if (!next) break;
      currentUrl = next;
      if (chapters.length > 5000) break; // 防御：坏规则导致无限翻页
    }
    // 上游 BookChapterList.kt:126-127：没写 `-` 时反转（网页目录通常倒序）。
    if (!prefix.minus) {
      chapters.reverse();
    }
    return chapters;
  }

  /**
   * 批3（r359）：按上游 `String.isTrue()`（utils/StringExtensions.kt:75-81）判定规则求值结果的真假。
   * 空串与「null」为假；其余只要不是 false/no/not/0/0.0（不区分大小写）就是真。
   */
  private static ruleIsTrue(value: string): boolean {
    const text = value.trim();
    if (text.length === 0 || text === 'null') { return false; }
    return !/^(?:false|no|not|0|0\.0)$/i.test(text);
  }

  /**
   * 第四步：正文。取章节页 → getStringList(content) → 拼接 → 内置净化。
   *
   * 续页与全文替换对齐上游 `BookContent.analyzeContent`（`model/webBook/BookContent.kt`）：
   * - 续页：上游 `:90-118` 拿到 nextContentUrl 列表后，size == 1 时链式往下翻（每页再取一次
   *   nextContentUrl），size > 1 时逐个翻完；两个终止条件只有「地址已访问」与「撞到下一章」，
   *   **没有页数上限**。本地不加自造上限。
   * - 全文替换：上游 `:190-195` 三步——逐行 trim → getString(replaceRegex) → 每行补全角双空格缩进。
   *   第三步不能省，它是上游对「替换后正文」的统一缩进，与净化里的段落缩进不是一回事。
   *
   * `nextChapterUrl` 传下一章地址时，续页遇到它就停（上游 `:93-96` 用绝对地址比较）。
   * 当前链路（`BookRepository.readOnlineChapter` → `OnlineBookProvider.getContent` →
   * `OnlineBookService.getContent`）尚未把下一章地址传下来，所以默认不启用该保护；
   * 接线不在本提交范围内。
   *
   * 任务书 6.4 坑 3：ruleContent.webJs 引擎没有，有该字段的源返回部分结果。
   * （批4 已把 `subContent` 补进引擎 `ContentRule`，音频书歌词不再丢。）
   */
  static async getContent(source: BookSource, chapterUrl: string,
    nextChapterUrl?: string, bookUrl: string = '', chapterTitle: string = '',
    chapterIndex: number = 0, variables: SourceStageState | null = null,
    tocHtml: string = '', isAudio: boolean = false): Promise<string> {
    const result = await WebBookService.getChapterContent(source, chapterUrl, nextChapterUrl, bookUrl,
      chapterTitle, chapterIndex, variables, tocHtml, isAudio);
    return result.text;
  }

  /**
   * 取一章正文，并把音频书歌词一并带出（上游 `BookContent.kt:141` 的 `subContent` 求值）。
   *
   * `getContent` 只返回字符串，而音频书的歌词要落到 `chapter.variable["lyric"]`；
   * 调用方（`OnlineBookService.getContent`）需要歌词才能写章节变量，所以单开这个入口。
   */
  static async getChapterContent(source: BookSource, chapterUrl: string,
    nextChapterUrl?: string, bookUrl: string = '', chapterTitle: string = '',
    chapterIndex: number = 0, variables: SourceStageState | null = null,
    tocHtml: string = '', isAudio: boolean = false): Promise<ChapterContentResult> {
    const cr = source.contentRule;
    if (!cr.content) throw new Error('源缺少 ruleContent.content');
    // 上游 BookContent.analyzeContent 用 `AnalyzeRule(book, bookSource)` 并持有 chapter
    // （`WebBook.kt:420-427`），所以正文规则里的 `java.get('bid')` 读的是 book.variable，
    // 章级 `java.put` 落在 chapter 上。本地四个阶段是四次调用，靠这里重新造出等价实体。
    const carried: SourceStageState = variables === null ? new SourceStageState() : variables;
    const engineBook: Book = WebBookService.engineBook(source,
      bookUrl.length > 0 ? bookUrl : chapterUrl, carried.bookVariable);
    const engineChapter: BookChapter = WebBookService.engineChapter(chapterUrl, chapterTitle,
      chapterIndex, engineBook.bookUrl, carried.chapterVariable);
    const visited: string[] = [];
    const segments: string[] = [];
    // 上游 `WebBook.kt:410-418`：章节地址等于书地址、且详情阶段存了 `tocHtml` 时，
    // 这一页 HTML 直接当正文页解析，不再发请求；此时 `baseUrl` 与 `redirectUrl`
    // 都是 `bookChapter.getAbsoluteURL()`。
    const reuseFirst = tocHtml.length > 0 && chapterUrl === engineBook.bookUrl;
    const first = await WebBookService.fetchContentPage(source, chapterUrl, engineBook, engineChapter,
      carried, reuseFirst ? tocHtml : '', isAudio);
    visited.push(chapterUrl);
    segments.push(first.text);
    // 上游 `:253-262` 只在「要取下一页」时解析 nextContentUrl；取到的可能是多个地址。
    const nextUrls: string[] = first.nextUrls;
    if (nextUrls.length === 1) {
      // 上游 `:90-118` 串行链式：每翻一页都从那一页再取 nextContentUrl，直到取空或撞到下一章。
      let currentUrl: string = nextUrls[0];
      while (currentUrl.length > 0 && visited.indexOf(currentUrl) < 0) {
        if (nextChapterUrl !== undefined && nextChapterUrl.length > 0 &&
          BookUrlResolver.resolve(currentUrl, first.base) ===
          BookUrlResolver.resolve(nextChapterUrl, first.base)) {
          break;
        }
        visited.push(currentUrl);
        const page = await WebBookService.fetchContentPage(source, currentUrl, engineBook, engineChapter, carried,
          '', isAudio);
        segments.push(page.text);
        currentUrl = page.nextUrls.length > 0 ? page.nextUrls[0] : '';
      }
    } else if (nextUrls.length > 1) {
      // 上游 `:119-143` 并发解析：一次拿到全部后续页地址。本地按顺序串行取，页序与上游一致。
      for (let index = 0; index < nextUrls.length; index++) {
        const target: string = nextUrls[index];
        if (target.length === 0 || visited.indexOf(target) >= 0) {
          continue;
        }
        visited.push(target);
        const page = await WebBookService.fetchContentPage(source, target, engineBook, engineChapter, carried,
          '', isAudio);
        segments.push(page.text);
      }
    }
    let content: string = segments.join('\n');
    // 上游 `:190-195` 全文替换三步。
    if (cr.replaceRegex.length > 0 && content.length > 0) {
      content = await WebBookService.applyReplaceRegex(source, content, cr.replaceRegex, chapterUrl,
        engineBook, engineChapter, carried);
    }
    const trimmed: string = content.trim();
    // 歌词只取第一页求出的那份：上游 `subContent` 在 `analyzeContent` 里只求值一次，
    // 用的是正文首页的规则上下文，翻页不再重算。
    //
    // 上游 `BookContent.kt:141` 三分支：`book.isOnLineTxt` → 追加到正文；
    // `book.isAudio` → 落 `chapter.variable["lyric"]`。本函数只负责把求值结果交出去，
    // 「追加」与「落变量」由调用方按书的类型分派（在线文本走 `appendSubContent`，
    // 音频走 `OnlineBookService.withLyricVariable`）。
    const result: ChapterContentResult = {
      text: isAudio || first.lyric.length === 0
        ? trimmed
        : WebBookService.appendSubContent(trimmed, first.lyric),
      lyric: first.lyric
    };
    return result;
  }

  /**
   * 上游 `BookContent.kt:141` 的 `appendContent(subContent)` 分支（在线文本书）。
   *
   * 上游 `appendContent` 把副文当作正文的后续段落追加，并沿用同一套行 trim + 缩进；
   * 这里在已净化的正文后另起一段，段间空一行——与上游 `StringBuilder.append("\n")`
   * 后接整段文本的形状一致。
   */
  private static appendSubContent(text: string, subContent: string): string {
    const extra: string = subContent.trim();
    if (extra.length === 0) {
      return text;
    }
    if (text.length === 0) {
      return extra;
    }
    return text + '\n\n' + extra;
  }

  /** 抓一页正文并净化，同时按该页解析 nextContentUrl（上游 `analyzeContent` 的返回值）。 */
  private static async fetchContentPage(source: BookSource, url: string, book: Book,
    chapter: BookChapter, variables: SourceStageState, reuseBody: string = '',
    isAudio: boolean = false): Promise<ContentPage> {
    const cr = source.contentRule;
    // 上游 `WebBook.kt:410-418` 的 tocHtml 复用分支：不再发请求，base 就是本章地址本身。
    let base: string = url;
    let body: string = reuseBody;
    if (reuseBody.length === 0) {
      const fetched = await WebBookService.fetch(source, url, '', 1);
      base = fetched.base;
      body = fetched.resp.body;
    }
    const fields: RuleFieldRequest[] = [
      new RuleFieldRequest('content', cr.content, false, true),
      // 上游 `:257` 用 getStringList 而不是 getString：一页可以给出多个后续页地址。
      new RuleFieldRequest('nextContentUrl', cr.nextContentUrl, false, true)
    ];
    // 上游 `BookContent.kt:141`：`subContent` 只在正文阶段求值，且与 content 同一批。
    // 音频书的结果是歌词（落 `chapter.variable["lyric"]`），在线文本书的结果追加到正文。
    if (cr.subContent.length > 0) {
      fields.push(new RuleFieldRequest('subContent', cr.subContent, false, true));
    }
    const batch = await WebBookService.evalFieldsDetailed(
      source, SourceRuntimeStage.CONTENT, base, [body], fields, book, chapter, variables);
    const row: Record<string, string> = batch.rows.length > 0 ? batch.rows[0] : {};
    if (batch.errors.length > 0) {
      AppLog.put(`规则求值告警 ${source.bookSourceName} content：${batch.errors.join(' | ')}`);
    }
    const parts = WebBookService.stringListOf(row, 'content');
    // 上游 `BookContent.kt:235`：`if (!book.isAudio && !book.isVideo)` 才做 HTML 净化。
    // 音频书的「正文」是资源地址（mp3/m4a 链接），套 formatKeepImg/decodeEntities 会把
    // 地址里的 `&` 转义成 `&amp;`、把 `?` 后的参数当文本处理，播不出来。这里按上游跳过净化。
    const joined: string = parts.join('\n').trim();
    const text = isAudio ? joined : WebBookService.purifyContent(joined, base);
    const nextUrls: string[] = [];
    const nextParts = WebBookService.stringListOf(row, 'nextContentUrl');
    for (let index = 0; index < nextParts.length; index++) {
      const resolved = BookUrlResolver.resolve(nextParts[index], base);
      if (resolved.length > 0 && nextUrls.indexOf(resolved) < 0) {
        nextUrls.push(resolved);
      }
    }
    // 上游 `BookContent.kt:141`：`subContent` 求值后若是 http(s) 地址，还要再抓一次拿到真正内容
    // （歌词源常见「先给一个 txt 地址」的写法）。
    let lyric: string = '';
    if (cr.subContent.length > 0) {
      const rawSub: string = WebBookService.fieldOf(row, 'subContent').trim();
      if (rawSub.length > 0) {
        if (rawSub.toLowerCase().startsWith('http')) {
          try {
            const fetchedSub = await WebBookService.fetch(source, rawSub, '', 1);
            lyric = fetchedSub.resp.body.trim();
          } catch (error) {
            AppLog.put(`歌词地址抓取失败 ${source.bookSourceName}：` +
              `${error instanceof Error ? error.message : String(error)}`);
          }
        } else {
          lyric = rawSub;
        }
      }
    }
    const page: ContentPage = { text: text, nextUrls: nextUrls, base: base, lyric: lyric };
    return page;
  }

  /**
   * 上游 `:192-194`：逐行 trim → 全文替换 → 每行补全角双空格缩进。
   *
   * 替换规则本身也可能含 `@js:`，所以同样走规则执行网关。
   */
  private static async applyReplaceRegex(
    source: BookSource, content: string, replaceRegex: string, url: string,
    book: Book, chapter: BookChapter, variables: SourceStageState
  ): Promise<string> {
    let text: string = content.split('\n').map((line: string) => line.trim()).join('\n');
    try {
      const batch = await WebBookService.evalFieldsDetailed(
        source, SourceRuntimeStage.CONTENT, url, [text],
        [new RuleFieldRequest('replaceRegex', replaceRegex)], book, chapter, variables);
      const replaced = batch.rows.length > 0 ? WebBookService.fieldOf(batch.rows[0], 'replaceRegex') : '';
      if (replaced.length > 0) {
        text = replaced;
      }
    } catch (e) {
      AppLog.put(`正文 replaceRegex 失败：${e instanceof Error ? e.message : String(e)}`);
      return text;
    }
    return text.split('\n').map((line: string) => `　　${line}`).join('\n');
  }

  /**
   * 内置净化格式化，对齐上游 `BookContent.analyzeContent`（`model/webBook/BookContent.kt:230-250`）
   * 的 `if (!book.isAudio && !book.isVideo)` 四步：
   *
   * ① 若开启「适配书籍自带特殊样式」，先把 `<usehtml>…</usehtml>` 换成占位符——
   *    否则第 ② 步会把这些富文本块里的标签一并删掉，正文里的字体/颜色样式就没了。
   * ② `HtmlFormatter.formatKeepImg` 清掉除 `<img>` 以外的所有标签，并把图片地址绝对化。
   *    这一步正是「正文里 `<div id="content">` 被当文字渲染」的修法。
   * ③ 反转义 HTML 实体（`&nbsp;` → 空格、`&lt;` → `<` 等）。
   * ④ 还原 ① 的占位符。
   *
   * `redirectUrl` 传章节页的最终地址（`BookUrlResolver.effectiveBase` 已跟随重定向），
   * 对应上游 `AnalyzeRule.setRedirectUrl`；相对图片地址按它解析。
   *
   * 公开是为了让 ohosTest 直接验四步净化的结果——上游这一步是 `BookContent.analyzeContent`
   * 的内联代码，本地抽成静态方法后才能脱离网络单测。
   */
  static purifyContent(content: string, redirectUrl: string): string {
    if (content.length === 0) { return content; }
    let text: string = content;
    // ① 富文本占位。占位符与存值都照上游 `BookContent.kt:239-243` 原文：
    //    占位符是 `{usehtml_<序号>}`，存值是匹配到的整块原文（原样，不额外加换行）。
    const useHtmlMap: Map<string, string> = new Map<string, string>();
    if (appContainer().readerSettings.adaptSpecialStyleEnabled()) {
      text = text.replace(/<usehtml>[\s\S]*?<\/usehtml>/g, (matched: string) => {
        const placeholder: string = `{usehtml_${useHtmlMap.size}}`;
        useHtmlMap.set(placeholder, matched);
        return placeholder;
      });
    }
    // ② 内置净化：只留 <img>，其余标签删掉。
    text = formatKeepImg(text, redirectUrl);
    // ③ 实体反转义。上游先判 `indexOf('&') > -1` 再解，避免对无实体的正文白跑一遍正则。
    if (text.indexOf('&') > -1) {
      text = decodeEntities(text);
    }
    // ④ 还原富文本块。占位符若被第 ② 步的段首缩进加了全角空格，仍是子串、照样能匹配。
    useHtmlMap.forEach((original: string, placeholder: string) => {
      text = text.split(placeholder).join(original);
    });
    return text.trim();
  }
}
