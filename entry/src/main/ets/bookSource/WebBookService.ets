// 单源网页服务（P2）：searchBook / getBookInfo / getChapterList / getContent 四步。
// 对应上游 model/webBook/WebBook.kt（510 行）。链路范式来自 P0-ter 探针（已上机验证）。
import {
  AnalyzeRule, AnalyzeUrl, BookSource, BookSourceScriptRunner, BookUrlResolver, HttpResponse,
  RuleBatchExecutionRequest, RuleExecutionService, RuleFieldRequest, SourceRuntimeStage
} from '@legado/sourceengine';
import { AppLog } from '../lib/AppLog';
import { decodeEntities } from '../lib/HtmlDom';
import { formatHtml, formatKeepImg } from '../lib/HtmlFormatter';
import { ReaderSettingsRepository } from '../data/ReaderSettingsRepository';
import { SourceHttp } from './SourceHttp';
import { RemoteBookDetail, RemoteChapter, SearchBookItem } from './SourceModels';

/** fetch 的返回载体（ArkTS 不允许匿名对象字面量作类型）。 */
interface FetchResult {
  resp: HttpResponse;
  base: string;
}

/** 一页正文的解析结果：净化后的文本、该页给出的后续页地址、该页的有效 baseUrl。 */
interface ContentPage {
  text: string;
  nextUrls: string[];
  base: string;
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
    const result: FetchResult = { resp: resp, base: base };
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
   */
  private static async evalFields(
    source: BookSource, stage: string, base: string, items: string[], fields: RuleFieldRequest[]
  ): Promise<Record<string, string>[]> {
    if (items.length === 0 || fields.length === 0) {
      return [];
    }
    const request = new RuleBatchExecutionRequest();
    request.source = source;
    request.stage = stage;
    request.baseUrl = base;
    request.contents = items;
    request.fields = fields;
    const result = await RuleExecutionService.get().executeBatch(request);
    if (result.errors.length > 0) {
      AppLog.put(`规则求值告警 书源:${source.bookSourceUrl} 阶段:${stage} ${result.errors.join('；')}`);
    }
    const rows: Record<string, string>[] = [];
    for (let index = 0; index < items.length; index++) {
      const row: Record<string, string> = index < result.values.length ? result.values[index] : {};
      rows.push(row);
    }
    return rows;
  }

  /** 从批量求值结果里取一个字段；缺失时返回空串。 */
  private static fieldOf(row: Record<string, string>, name: string): string {
    const value = row[name];
    return value === undefined || value === null ? '' : value;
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
    const rule = WebBookService.newRule(resp.body, base, keyword, page);
    const elements = rule.getElements(sr.bookList);
    if (elements.length === 0) return [];
    // 防止整页被当成一条（规则写错时常见）：单条且几乎等于整页视为规则失败。
    if (elements.length === 1 && resp.body.length > 1000 && elements[0].length >= resp.body.length * 0.9) {
      throw new Error('getElements 把整页当结果');
    }
    const fields: RuleFieldRequest[] = [
      new RuleFieldRequest('bookUrl', sr.bookUrl, true),
      new RuleFieldRequest('name', sr.name),
      new RuleFieldRequest('author', sr.author),
      new RuleFieldRequest('kind', sr.kind),
      new RuleFieldRequest('coverUrl', sr.coverUrl, true),
      new RuleFieldRequest('intro', sr.intro),
      new RuleFieldRequest('lastChapter', sr.lastChapter),
      new RuleFieldRequest('wordCount', sr.wordCount),
      new RuleFieldRequest('updateTime', sr.updateTime)
    ];
    const rows = await WebBookService.evalFields(source, SourceRuntimeStage.SEARCH, base, elements, fields);
    const items: SearchBookItem[] = [];
    for (const row of rows) {
      const item: SearchBookItem = {
        bookUrl: WebBookService.fieldOf(row, 'bookUrl'),
        origin: source.bookSourceUrl,
        originName: source.bookSourceName,
        name: WebBookService.fieldOf(row, 'name'),
        author: WebBookService.fieldOf(row, 'author'),
        kind: WebBookService.fieldOf(row, 'kind'),
        coverUrl: WebBookService.fieldOf(row, 'coverUrl'),
        intro: WebBookService.fieldOf(row, 'intro'),
        lastChapter: WebBookService.fieldOf(row, 'lastChapter'),
        wordCount: WebBookService.fieldOf(row, 'wordCount'),
        updateTime: WebBookService.fieldOf(row, 'updateTime'),
        tocUrl: ''
      };
      if (item.coverUrl) item.coverUrl = BookUrlResolver.resolve(item.coverUrl, base);
      items.push(item);
    }
    return items;
  }

  /**
   * 发现：取分类 URL → 用 exploreRule 解析书列表（对齐上游 WebBook.exploreBookAwait）。
   * 与 searchBook 规则同形，只是规则取自 exploreRule、无关键词；分页由 {{page}} 承担。
   */
  static async exploreBook(
    source: BookSource, urlTemplate: string, page: number
  ): Promise<SearchBookItem[]> {
    const er = source.exploreRule;
    if (!er.bookList) {
      throw new Error('源缺少 ruleExplore.bookList');
    }
    const fetched = await WebBookService.fetch(source, urlTemplate, '', page);
    const resp = fetched.resp;
    const base = fetched.base;
    const rule = WebBookService.newRule(resp.body, base, '', page);
    const elements = rule.getElements(er.bookList);
    if (elements.length === 0) return [];
    if (elements.length === 1 && resp.body.length > 1000 && elements[0].length >= resp.body.length * 0.9) {
      throw new Error('getElements 把整页当结果');
    }
    const items: SearchBookItem[] = [];
    const fields: RuleFieldRequest[] = [
      new RuleFieldRequest('bookUrl', er.bookUrl, true),
      new RuleFieldRequest('name', er.name),
      new RuleFieldRequest('author', er.author),
      new RuleFieldRequest('kind', er.kind),
      new RuleFieldRequest('coverUrl', er.coverUrl, true),
      new RuleFieldRequest('intro', er.intro),
      new RuleFieldRequest('lastChapter', er.lastChapter),
      new RuleFieldRequest('wordCount', er.wordCount),
      new RuleFieldRequest('updateTime', er.updateTime)
    ];
    const rows = await WebBookService.evalFields(source, SourceRuntimeStage.EXPLORE, base, elements, fields);
    for (const row of rows) {
      const item: SearchBookItem = {
        bookUrl: WebBookService.fieldOf(row, 'bookUrl'),
        origin: source.bookSourceUrl,
        originName: source.bookSourceName,
        name: WebBookService.fieldOf(row, 'name'),
        author: WebBookService.fieldOf(row, 'author'),
        kind: WebBookService.fieldOf(row, 'kind'),
        coverUrl: WebBookService.fieldOf(row, 'coverUrl'),
        intro: WebBookService.fieldOf(row, 'intro'),
        lastChapter: WebBookService.fieldOf(row, 'lastChapter'),
        wordCount: WebBookService.fieldOf(row, 'wordCount'),
        updateTime: WebBookService.fieldOf(row, 'updateTime'),
        tocUrl: ''
      };
      if (item.coverUrl) item.coverUrl = BookUrlResolver.resolve(item.coverUrl, base);
      items.push(item);
    }
    return items;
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
   */
  static async getBookInfo(source: BookSource, bookUrl: string): Promise<RemoteBookDetail> {
    const ir = source.bookInfoRule;
    const fetched = await WebBookService.fetch(source, bookUrl, '', 1);
    const resp = fetched.resp;
    const base = fetched.base;
    let content: string = resp.body;
    if (ir.init && ir.init.length > 0) {
      try {
        const initRows = await WebBookService.evalFields(
          source, SourceRuntimeStage.BOOK_INFO, base, [content],
          [new RuleFieldRequest('init', ir.init)]);
        const initValue = initRows.length > 0 ? WebBookService.fieldOf(initRows[0], 'init') : '';
        if (initValue.length > 0) { content = initValue; }
      } catch (e) {
        // init 失败不阻断其余字段，与上游一致（上游只是让它把内容换掉，失败就还用原内容）。
        AppLog.put(`详情页初始化规则失败 书源:${source.bookSourceUrl} ${e instanceof Error ? e.message : String(e)}`);
      }
    }
    const fields: RuleFieldRequest[] = [
      new RuleFieldRequest('name', ir.name),
      new RuleFieldRequest('author', ir.author),
      new RuleFieldRequest('kind', ir.kind),
      new RuleFieldRequest('coverUrl', ir.coverUrl, true),
      new RuleFieldRequest('intro', ir.intro),
      new RuleFieldRequest('lastChapter', ir.lastChapter),
      new RuleFieldRequest('wordCount', ir.wordCount),
      new RuleFieldRequest('updateTime', ir.updateTime),
      new RuleFieldRequest('tocUrl', ir.tocUrl, true)
    ];
    const rows = await WebBookService.evalFields(
      source, SourceRuntimeStage.BOOK_INFO, base, [content], fields);
    const row: Record<string, string> = rows.length > 0 ? rows[0] : {};
    const detail: RemoteBookDetail = {
      bookUrl: bookUrl,
      origin: source.bookSourceUrl,
      originName: source.bookSourceName,
      name: WebBookService.fieldOf(row, 'name'),
      author: WebBookService.fieldOf(row, 'author'),
      kind: WebBookService.fieldOf(row, 'kind'),
      coverUrl: WebBookService.fieldOf(row, 'coverUrl'),
      intro: WebBookService.normalizeIntro(WebBookService.fieldOf(row, 'intro')),
      lastChapter: WebBookService.fieldOf(row, 'lastChapter'),
      wordCount: WebBookService.fieldOf(row, 'wordCount'),
      updateTime: WebBookService.fieldOf(row, 'updateTime'),
      tocUrl: WebBookService.fieldOf(row, 'tocUrl'),
      downloadUrls: await WebBookService.downloadUrlsOf(source, base, content)
    };
    if (detail.coverUrl) detail.coverUrl = BookUrlResolver.resolve(detail.coverUrl, base);
    // 上游口径：tocUrl 为空时用 bookUrl 本身当目录地址。
    detail.tocUrl = detail.tocUrl
      ? BookUrlResolver.resolve(detail.tocUrl, base)
      : bookUrl;
    return detail;
  }

  /** 第三步：目录。取目录页 → getElements(chapterList) → 逐条取名/链接，处理 nextTocUrl 翻页。 */
  static async getChapterList(
    source: BookSource, tocUrl: string, maxPages: number = 20, runPerJs: boolean = false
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
    const chapters: RemoteChapter[] = [];
    let currentUrl = tocUrl;
    let page = 0;
    while (currentUrl && page < maxPages) {
      const fetched = await WebBookService.fetch(source, currentUrl, '', 1);
      const resp = fetched.resp;
      const base = fetched.base;
      const elements = WebBookService.newRule(resp.body, base, '', 1).getElements(tr.chapterList);
      // 上游 BookChapterList.kt 的目录字段同样是 AnalyzeRule 逐条求值；含复杂 JS 的规则必须走
      // 完整运行时，否则会被轻量解释器判成「暂不支持」而返回空串。
      const fields: RuleFieldRequest[] = [
        new RuleFieldRequest('title', tr.chapterName),
        new RuleFieldRequest('url', tr.chapterUrl, true),
        new RuleFieldRequest('isVip', tr.isVip),
        new RuleFieldRequest('isPay', tr.isPay),
        new RuleFieldRequest('isVolume', tr.isVolume)
      ];
      const rows = elements.length > 0
        ? await WebBookService.evalFields(source, SourceRuntimeStage.TOC, base, elements, fields)
        : [];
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
          isVolume: isVolume
        });
      }
      page += 1;
      if (!tr.nextTocUrl) break;
      let next = '';
      try {
        const nextRows = await WebBookService.evalFields(
          source, SourceRuntimeStage.TOC, base, [resp.body],
          [new RuleFieldRequest('nextTocUrl', tr.nextTocUrl, true)]);
        next = nextRows.length > 0 ? WebBookService.fieldOf(nextRows[0], 'nextTocUrl') : '';
      } catch (_) {
        break;
      }
      if (!next) break;
      currentUrl = next;
      if (chapters.length > 5000) break; // 防御：坏规则导致无限翻页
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
   * 任务书 6.4 坑 3：ruleContent.webJs / subContent 引擎没有，有这些字段的源返回部分结果。
   */
  static async getContent(source: BookSource, chapterUrl: string,
    nextChapterUrl?: string): Promise<string> {
    const cr = source.contentRule;
    if (!cr.content) throw new Error('源缺少 ruleContent.content');
    const visited: string[] = [];
    const segments: string[] = [];
    const first = await WebBookService.fetchContentPage(source, chapterUrl);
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
        const page = await WebBookService.fetchContentPage(source, currentUrl);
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
        const page = await WebBookService.fetchContentPage(source, target);
        segments.push(page.text);
      }
    }
    let content: string = segments.join('\n');
    // 上游 `:190-195` 全文替换三步。
    if (cr.replaceRegex.length > 0 && content.length > 0) {
      content = await WebBookService.applyReplaceRegex(source, content, cr.replaceRegex, chapterUrl);
    }
    return content.trim();
  }

  /** 抓一页正文并净化，同时按该页解析 nextContentUrl（上游 `analyzeContent` 的返回值）。 */
  private static async fetchContentPage(source: BookSource, url: string): Promise<ContentPage> {
    const cr = source.contentRule;
    const fetched = await WebBookService.fetch(source, url, '', 1);
    const resp = fetched.resp;
    const base = fetched.base;
    const fields: RuleFieldRequest[] = [
      new RuleFieldRequest('content', cr.content, false, true),
      // 上游 `:257` 用 getStringList 而不是 getString：一页可以给出多个后续页地址。
      new RuleFieldRequest('nextContentUrl', cr.nextContentUrl, false, true)
    ];
    const rows = await WebBookService.evalFields(
      source, SourceRuntimeStage.CONTENT, base, [resp.body], fields);
    const row: Record<string, string> = rows.length > 0 ? rows[0] : {};
    const parts = WebBookService.stringListOf(row, 'content');
    const text = WebBookService.purifyContent(parts.join('\n').trim(), base);
    const nextUrls: string[] = [];
    const nextParts = WebBookService.stringListOf(row, 'nextContentUrl');
    for (let index = 0; index < nextParts.length; index++) {
      const resolved = BookUrlResolver.resolve(nextParts[index], base);
      if (resolved.length > 0 && nextUrls.indexOf(resolved) < 0) {
        nextUrls.push(resolved);
      }
    }
    const page: ContentPage = { text: text, nextUrls: nextUrls, base: base };
    return page;
  }

  /**
   * 上游 `:192-194`：逐行 trim → 全文替换 → 每行补全角双空格缩进。
   *
   * 替换规则本身也可能含 `@js:`，所以同样走规则执行网关。
   */
  private static async applyReplaceRegex(
    source: BookSource, content: string, replaceRegex: string, url: string
  ): Promise<string> {
    let text: string = content.split('\n').map((line: string) => line.trim()).join('\n');
    try {
      const rows = await WebBookService.evalFields(
        source, SourceRuntimeStage.CONTENT, url, [text],
        [new RuleFieldRequest('replaceRegex', replaceRegex)]);
      const replaced = rows.length > 0 ? WebBookService.fieldOf(rows[0], 'replaceRegex') : '';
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
    if (ReaderSettingsRepository.adaptSpecialStyleEnabled()) {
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
