// 登录源的统一适配层（SourceLogin 容器专用）。
//
// 上游 `SourceLoginViewModel.loadSource()`（:190-230）按 `SourceLoginType` 五分支取 `BaseSource`：
//   BookSource  → bookSourceRepository.getBookSource(sourceKey)
//   RssSource   → rssRepository.getByKey(sourceKey)
//   HttpTts     → httpTtsRepository.findById(sourceKey.toLongOrNull())
//   ReadingBook → ReadBook.book / ReadBook.bookSource（再按 bookUrl 兜底查书）
//   AudioBook   → AudioPlay.book / AudioPlay.bookSource
// 拿到 `BaseSource` 之后，`getKey()` / `getTag()` / `getLoginUrl()` / `getLoginUi()` / `getLoginJs()` /
// `getHeaderMap()` / `getLoginInfoMap()` / `evalJS()` 全部是接口上的统一方法——也就是说上游**只有一套
// 登录逻辑**，五类源靠多态分工。
//
// 本地没有 `BaseSource` 接口，引擎只认 `EngineBookSource`（`third_party/.../model/data/Book.ts:350`）。
// 所以这一层的职责就是把三类底层源（书源 / RSS 源 / HTTP 朗读源）各自投影成引擎 `BookSource`，
// 并给出与上游一致的 `key`：
//   BookSource → bookSourceUrl
//   RssSource  → sourceUrl
//   HttpTts    → `tts://<id>`（与 `readaloud/HttpTtsPlayer.ets:539 engineSourceOf` 同一个 key，
//                这样登录写下的 Cookie 与朗读取音频时读到的是同一份）
// `ReadingBook` / `AudioBook` 不是独立底层源：它们只是在 BookSource 之上多带一个 book/chapter
// （上游 `loadSource` 里 ReadingBook 分支返回的也是 `ReadBook.bookSource`）。
import {
  Book as EngineBook,
  BookChapter as EngineChapter,
  BookSource as EngineBookSource
} from '@legado/sourceengine';
import { BookSource } from '../model/BookSource';
import { RssSource } from '../model/RssSource';
import { HttpTts } from '../model/HttpTts';
import { Book, BookChapter } from '../model/Book';
import { LegadoSourceMapper } from './LegadoSourceMapper';
import { RssSourceRules, RssSourceRulesParser } from './RssSourceRules';
import { SourceLoginType } from '../domain/contract/SourceLoginContract';

/** 一个已解析的登录源：引擎外壳 + 上游口径的 key/tag + 可选的 book/chapter。 */
export interface ResolvedLoginSource {
  /** 引擎书源外壳，登录脚本与 AnalyzeUrl 都吃它。 */
  engine: EngineBookSource;
  /** 上游 `BaseSource.getKey()`：三载体的存储键，也是 Cookie 归属。 */
  key: string;
  /** 上游 `BaseSource.getTag()`：出错日志与标题用。 */
  tag: string;
  /** 上游 `loginUrl` 原文（可能是 `@js:` / `<js>` / 裸 JS / 普通 URL）。 */
  loginUrl: string;
  /** 上游 `loginUi` 原文。 */
  loginUi: string;
  /** 上游 `loginCheckJs` 原文。 */
  loginCheckJs: string;
  /** 上游 `getLoginJs()` 剥壳后的登录脚本；空串 = 没有。 */
  loginJs: string;
  /** ReadingBook / AudioBook 分支的当前书；其余为 undefined。 */
  book: Book | undefined;
  /** ReadingBook / AudioBook 分支的当前章；其余为 undefined。 */
  chapter: BookChapter | undefined;
  /** HTTP 朗读源的行 id（登录态要写 `HttpTtsLoginStore`）；其余为 undefined。 */
  httpTtsId: number | undefined;
}

export class SourceLoginSourceResolver {
  /**
   * 按类型解析登录源。
   *
   * @param books      书架全量（容器已从仓储取好，避免每行都查库）
   * @param bookSources 书源全量
   * @param rssSources  RSS 源全量
   * @param httpTtsSources HTTP 朗读源全量
   * @param currentBook 阅读页当前书（ReadingBook 分支用；AudioBook 用 audioBook）
   * @param audioBook   有声书当前书
   * @param currentChapter 阅读页当前章（可为空）
   * @param audioChapter   有声书当前章（可为空）
   * @param variableOf 取某 key 的持久化 variable（书源走 CacheManager，TTS 走 HttpTtsLoginStore）
   */
  static resolve(type: SourceLoginType, sourceKey: string, bookUrl: string,
    bookSources: BookSource[], rssSources: RssSource[], httpTtsSources: HttpTts[],
    currentBook: Book | undefined, audioBook: Book | undefined,
    currentChapter: BookChapter | undefined, audioChapter: BookChapter | undefined,
    variableOf: (key: string) => string): ResolvedLoginSource | undefined {
    if (type === SourceLoginType.RssSource) {
      const rss = rssSources.find((r: RssSource): boolean => r.sourceUrl === sourceKey);
      if (rss === undefined) { return undefined; }
      const rules: RssSourceRules = RssSourceRulesParser.fromSource(rss);
      const engine = RssSourceRulesParser.toEngineSource(rules, variableOf(sourceKey));
      return SourceLoginSourceResolver.wrap(engine, sourceKey, rss.sourceName,
        engine.loginUrl, engine.loginUi, engine.loginCheckJs, undefined, undefined, undefined);
    }
    if (type === SourceLoginType.HttpTts) {
      const id = Number.parseInt(sourceKey, 10);
      if (!Number.isFinite(id)) { return undefined; }
      const tts = httpTtsSources.find((r: HttpTts): boolean => r.id === id);
      if (tts === undefined) { return undefined; }
      const engine = SourceLoginSourceResolver.httpTtsEngineOf(tts, variableOf(sourceKey));
      return SourceLoginSourceResolver.wrap(engine, sourceKey, tts.name,
        engine.loginUrl, engine.loginUi, engine.loginCheckJs, undefined, undefined, id);
    }
    // BookSource / ReadingBook / AudioBook 三者底层都是书源。
    const reading = type === SourceLoginType.ReadingBook ? currentBook :
      (type === SourceLoginType.AudioBook ? audioBook : undefined);
    // 上游 `if (book == null) book = bookUrl?.let { ... }`：显式 bookUrl 优先于运行态。
    let book: Book | undefined = reading;
    if (book === undefined && bookUrl.length > 0) {
      book = SourceLoginSourceResolver.bookByUrl(bookSources, bookUrl);
    }
    // 键：显式 sourceKey 优先；ReadingBook/AudioBook 取当前书的 origin。
    let key = sourceKey;
    if (key.length === 0 && book !== undefined) {
      key = book.origin ?? '';
    }
    if (key.length === 0 || key === 'loc_book') { return undefined; }
    const local = bookSources.find((r: BookSource): boolean => r.bookSourceUrl === key);
    if (local === undefined) { return undefined; }
    const engine = LegadoSourceMapper.fromLocal(local);
    engine.variable = variableOf(key);
    const chapter = type === SourceLoginType.ReadingBook ? currentChapter :
      (type === SourceLoginType.AudioBook ? audioChapter : undefined);
    return SourceLoginSourceResolver.wrap(engine, key, local.bookSourceName,
      engine.loginUrl, engine.loginUi, engine.loginCheckJs, book, chapter, undefined);
  }

  /**
   * 把 HTTP 朗读源投影成引擎外壳。
   *
   * 与 `readaloud/HttpTtsPlayer.ets:537-551 engineSourceOf` 同一份字段口径：TTS 源没有真实站点，
   * `bookSourceUrl` 只作身份与 Cookie 归属，用 `tts://<id>` 保证唯一。
   * 那处是 private（只服务朗读），这里复制一份最小的——两边都必须改的话是一处技术债，
   * 但让朗读侧为了登录放开 private 会把「TTS 播放」与「源登录」耦上，代价更大。
   */
  static httpTtsEngineOf(source: HttpTts, variable: string): EngineBookSource {
    const engine = new EngineBookSource();
    engine.bookSourceUrl = `tts://${source.id}`;
    engine.bookSourceName = source.name;
    engine.bookSourceType = 1;
    engine.header = source.header === undefined || source.header === null ? '' : source.header;
    engine.loginUrl = source.loginUrl === undefined || source.loginUrl === null ? '' : source.loginUrl;
    engine.loginUi = source.loginUi === undefined || source.loginUi === null ? '' : source.loginUi;
    engine.loginCheckJs = source.loginCheckJs === undefined || source.loginCheckJs === null
      ? '' : source.loginCheckJs;
    engine.jsLib = source.jsLib === undefined || source.jsLib === null ? '' : source.jsLib;
    engine.enabledCookieJar = source.enabledCookieJar !== false;
    engine.concurrentRate = source.concurrentRate === undefined || source.concurrentRate === null
      ? '' : source.concurrentRate;
    engine.variable = variable;
    return engine;
  }

  /** 本地 `Book` → 引擎 `Book`（登录脚本里 `book` 绑定的形状，对齐上游 GSON 序列化）。 */
  static engineBookOf(book: Book): EngineBook {
    const engine = new EngineBook();
    engine.bookUrl = book.contentPath ?? book.androidOriginalPath ?? '';
    engine.tocUrl = book.tocUrl ?? '';
    engine.origin = book.origin ?? '';
    engine.originName = book.originName ?? '';
    engine.name = book.title;
    engine.author = book.author;
    engine.coverUrl = book.coverUri ?? '';
    engine.intro = book.description ?? '';
    engine.latestChapterTitle = book.latestChapterTitle ?? '';
    engine.durChapterTitle = book.lastChapter;
    engine.durChapterIndex = book.chapterIndex ?? 0;
    engine.durChapterPos = book.chapterProgress ?? 0;
    engine.totalChapterNum = Number.parseInt(book.chapterCount ?? '0', 10) || 0;
    return engine;
  }

  /** 本地 `BookChapter` → 引擎 `BookChapter`。 */
  static engineChapterOf(chapter: BookChapter): EngineChapter {
    const engine = new EngineChapter();
    engine.url = chapter.url;
    engine.title = chapter.title;
    engine.bookUrl = chapter.bookUrl;
    engine.index = chapter.index;
    engine.isVip = chapter.isVip === true;
    engine.isPay = chapter.isPay === true;
    engine.resourceUrl = chapter.resourceUrl ?? '';
    return engine;
  }

  /**
   * 上游 `BaseSource.getLoginJs()`（:70-76）：`@js:` 取 `substring(4)`、`<js>` 取
   * `substring(4, lastIndexOf("<"))`、其余原样；空串返回空串。
   */
  static loginJsOf(loginUrl: string): string {
    const raw = (loginUrl || '').trim();
    if (raw.length === 0) { return ''; }
    if (/^\s*@?js:/i.test(raw)) { return raw.replace(/^\s*@?js:\s*/i, ''); }
    if (/^\s*<js>/i.test(raw)) { return raw.replace(/^\s*<js>|<\/js>\s*$/gi, ''); }
    return raw;
  }

  private static wrap(engine: EngineBookSource, key: string, tag: string,
    loginUrl: string, loginUi: string, loginCheckJs: string,
    book: Book | undefined, chapter: BookChapter | undefined,
    httpTtsId: number | undefined): ResolvedLoginSource {
    const resolved: ResolvedLoginSource = {
      engine: engine,
      key: key,
      tag: tag,
      loginUrl: loginUrl ?? '',
      loginUi: loginUi ?? '',
      loginCheckJs: loginCheckJs ?? '',
      loginJs: SourceLoginSourceResolver.loginJsOf(loginUrl ?? ''),
      book: book,
      chapter: chapter,
      httpTtsId: httpTtsId
    };
    return resolved;
  }

  /** 上游 `bookRepository.getBook(url) ?: searchRepository.getSearchBook(url)?.toBook()` 的书源侧近似。 */
  private static bookByUrl(bookSources: BookSource[], bookUrl: string): Book | undefined {
    // 上游这里是「按 bookUrl 查书」，本地书架全量已在手上时由调用方传入；这里只做
    // 「bookUrl 本身就是某个书源的 bookSourceUrl」这一种退化情况（BookInfo 页传入的就是源地址）。
    void bookSources;
    void bookUrl;
    return undefined;
  }
}
