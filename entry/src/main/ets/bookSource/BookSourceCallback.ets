// 书源事件回调（对应上游 SourceCallBack.callBackBook）。
//
// 上游在删除书架书籍时对非本地书调 `SourceCallBack.callBackBook(DEL_BOOK_SHELF, source, book)`，
// 书源若开了 `eventListener` 且填了 `ruleContent.callBackJs`，就用
// `source.evalJS(jsStr) { put("event", event); put("result", result); put("book", book); put("chapter", chapter) }`
// 跑一段脚本，让书源自己感知「书被移出书架」。
//
// 本地引擎的 `ContentRule`（`third_party/harmony-book-source-engine/.../model/data/Book.ts:460-473`）
// 没有 callBackJs 字段，`LegadoSourceMapper.ets` 也如实注释「callBackJs 引擎无，静默跳过」。
// 但引擎的 `BookSourceScriptRunner.runRawScript` 能跑任意裸 JS，且可以把调用方要注入的变量塞进执行环境，
// 所以这里从书源原始 JSON 里读出 callBackJs 再交给它执行，不改引擎源码。
//
// 一个平台限制：`runRawScript` 的 bindings 只收 `Record<string, string>`（`env.ctx.put(name, value)`
// 只接受字符串），而上游注入的 `book` / `chapter` 是对象，脚本里会写 `book.name`、`chapter.title`。
// 因此这里把 book 拍成 JSON 作为脚本前缀 `var book = {...};` 注入，而不是走 bindings——
// 这样 `book.name` 这类成员访问照常可用，语义与上游一致。

import {
  Book as EngineBook, BookChapter as EngineChapter,
  BookSource, BookSourceScriptRunner, BookSourceStageWebRuntime, SourceRuntimeStage, StageWebRuntimeRequest
} from '@legado/sourceengine';
import { AppLog } from '../lib/AppLog';
import { Book, BookChapter } from '../model/Book';
import { BookSourceRuntime } from './BookSourceRuntime';
import { postBookSourceRefreshEvents } from './BookSourceRefreshEvents';

/** 上游 `SourceCallBack` 的事件常量里本地会用到的那几个。 */
export const CALLBACK_EVENT_DEL_BOOK_SHELF: string = 'delBookShelf';
export const CALLBACK_EVENT_ADD_BOOK_SHELF: string = 'addBookShelf';
/** 书源自定义按钮的点击 / 长按事件（上游 `SourceCallBack.CLICK_CUSTOM_BUTTON` 等）。 */
export const CALLBACK_EVENT_CLICK_CUSTOM_BUTTON: string = 'clickCustomButton';
export const CALLBACK_EVENT_LONG_CLICK_CUSTOM_BUTTON: string = 'longClickCustomButton';
/**
 * 详情页各点击入口的事件名（逐字对齐上游 `model/SourceCallBack.kt:21-30`）。
 *
 * 上游 `BookInfoViewModel` 每个菜单动作都发一次 `RunSourceCallback`，书源脚本据此
 * 决定要不要自己接管（返回真值即跳过默认动作）。本地同口径，事件名必须逐字一致，
 * 否则书源脚本里 `if (event == 'clickCopyBookUrl')` 这类判断会失效。
 */
export const CALLBACK_EVENT_CLICK_AUTHOR: string = 'clickAuthor';
export const CALLBACK_EVENT_LONG_CLICK_AUTHOR: string = 'longClickAuthor';
export const CALLBACK_EVENT_CLICK_BOOK_NAME: string = 'clickBookName';
export const CALLBACK_EVENT_LONG_CLICK_BOOK_NAME: string = 'longClickBookName';
export const CALLBACK_EVENT_CLICK_SHARE_BOOK: string = 'clickShareBook';
export const CALLBACK_EVENT_CLICK_CLEAR_CACHE: string = 'clickClearCache';
export const CALLBACK_EVENT_CLICK_COPY_BOOK_URL: string = 'clickCopyBookUrl';
export const CALLBACK_EVENT_CLICK_COPY_TOC_URL: string = 'clickCopyTocUrl';
export const CALLBACK_EVENT_CLICK_COPY_PLAY_URL: string = 'clickCopyPlayUrl';
/**
 * 阅读 / 书架刷新四个事件（逐字对齐上游 `model/SourceCallBack.kt:35-39`）。
 *
 * `SAVE_READ` 是朗读侧唯一的进度回调节点：上游 `ReadAloudBookSession.updateProgress`
 * 在章号变化后调 `SourceCallBack.callBackBook(SAVE_READ, source, book, chapter)`，
 * 书源据此把自己的阅读进度同步到远端。本地朗读侧此前完全没有这个回调，
 * 迁移 `ReadAloudBookSession` 时一并补上。
 */
export const CALLBACK_EVENT_SAVE_READ: string = 'saveRead';
export const CALLBACK_EVENT_START_READ: string = 'startRead';
export const CALLBACK_EVENT_END_READ: string = 'endRead';
export const CALLBACK_EVENT_START_SHELF_REFRESH: string = 'startShelfRefresh';
export const CALLBACK_EVENT_END_SHELF_REFRESH: string = 'endShelfRefresh';

/**
 * `callBackBtn` 跑完后宿主还要做的事。
 *
 * 上游这些动作由 JS 直接调 `java.*`（`SourceLoginJsExtensions` 里有真 Activity 引用），
 * 本地脚本跑在 WebView 里碰不到宿主，只能把意图回传给调用方，由调用方落到界面上。
 */
export interface BookSourceButtonOutcome {
  /** 脚本是否跑通（false 表示书源没开 eventListener / 没配 callBackJs / 执行出错）。 */
  ok: boolean;
  /**
   * 脚本是否返回了真值（上游 `SourceCallBack.kt:71 if (!result.isTrue()) noCall()`）。
   *
   * 这是「要不要执行默认动作」的判据：书源脚本自己处理完就 `return true`，
   * 上游此时跳过 `noCall`（搜索/复制/清缓存/分享都不做）；返回假值或没返回才走默认动作。
   */
  handled: boolean;
  /** `java.showBrowser(url, html)` 的 url；空串表示没有打开网页的动作。 */
  requestedUrl: string;
  /** `java.showBrowser` 传入的内联 HTML；空串表示按 URL 加载。 */
  requestedHtml: string;
  /** `java.toast` 的文本。 */
  toastMessage: string;
  /** `java.copyText` 的文本；空串表示没有复制动作。 */
  clipboard: string;
  /** `java.open(name, url, title, origin)` 的四个参数，name 是动作名不是 URL。 */
  openName: string;
  openUrl: string;
  openTitle: string;
  openOrigin: string;
  /** 脚本报错文本；空串表示没出错。 */
  error: string;
}

export class BookSourceCallback {
  /**
   * 跑书源的事件回调。与上游 `SourceCallBack.callBackBook` 同口径：
   * 书源为空 / 书为空 / 没开 eventListener / 没填 callBackJs 时静默返回；
   * 脚本出错只记日志，不向调用方抛（删书主流程不能因为回调失败而失败）。
   */
  static callBackBook(event: string, sourceUrl: string, book: Book | undefined,
    chapter: BookChapter | undefined = undefined): void {
    if (sourceUrl.length === 0 || book === undefined) { return; }
    const source: BookSource | null = BookSourceRuntime.resolve(sourceUrl);
    if (source === null || source.eventListener !== true) { return; }
    const code = BookSourceCallback.callBackJsOf(source);
    if (code.length === 0) { return; }
    // 上游把事件名 / 结果 / 书 / 章节都放进执行环境（`SourceCallBack.kt:99-104`
    // 的 `put("event"/"result"/"book"/"chapter")`）。章节在删书、加书架这类事件里是
    // null，只有 `saveRead` 这类阅读进度事件才带——所以默认 undefined，由调用方按需传。
    const bindings: Record<string, string> = {};
    bindings['event'] = event;
    bindings['result'] = '';
    const chapterLiteral: string = chapter === undefined
      ? 'null'
      : BookSourceCallback.chapterJson(chapter);
    const prefix = `var book = ${BookSourceCallback.bookJson(book)};\nvar chapter = ${chapterLiteral};\n`;
    try {
      BookSourceScriptRunner.runRawScript(source, `${prefix}${code}`, bindings);
    } catch (error) {
      AppLog.put(`${source.bookSourceName}\n书源执行回调事件${event}出错\n${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /**
   * 跑书源自定义按钮的事件回调（对应上游 `SourceCallBack.callBackBtn`）。
   *
   * 与 `callBackBook` 的守卫同口径：书源为空 / 没开 `eventListener` / 没填 `callBackJs` 时直接返回
   * （上游此时调 `noCall`，自定义按钮没有默认动作，等价于什么都不做）。
   *
   * 但执行必须走异步的 `BookSourceStageWebRuntime`：自定义按钮脚本会调 `java.showBrowser` /
   * `java.open("login")` / `java.copyText`，这些是宿主动作，同步的 `runRawScript` 里的 `java` 对象
   * 只做纯计算（base64/md5/ajax），拿不到这些能力。异步通道把动作意图收集到
   * `StageWebRuntimeResult` 的 `requestedUrl` / `requestedHtml` / `openName` / `pendingClipboard` 上，
   * 由调用方落到界面。
   *
   * 与上游一致：脚本本身抛错只记日志并返回 `ok=false`，不向调用方抛（点按钮不能崩阅读页）。
   */
  static async callBackBtn(event: string, sourceUrl: string, book: Book | undefined,
    chapter: BookChapter | undefined, resultText: string = ''): Promise<BookSourceButtonOutcome> {
    const empty: BookSourceButtonOutcome = {
      ok: false, handled: false, requestedUrl: '', requestedHtml: '', toastMessage: '', clipboard: '',
      openName: '', openUrl: '', openTitle: '', openOrigin: '', error: ''
    };
    if (sourceUrl.length === 0 || book === undefined) { return empty; }
    const source: BookSource | null = BookSourceRuntime.resolve(sourceUrl);
    if (source === null || source.eventListener !== true) { return empty; }
    const code = BookSourceCallback.callBackJsOf(source);
    if (code.length === 0) { return empty; }

    const req = new StageWebRuntimeRequest();
    req.source = source;
    req.code = code;
    req.stage = SourceRuntimeStage.READER_ACTION;
    req.readerActionMode = true;
    req.baseUrl = chapter !== undefined && chapter.url.length > 0
      ? chapter.url : BookSourceScriptRunner.selectedBaseUrl(source);
    req.ownerId = 'callback:' + event + ':' + sourceUrl;
    // 上游 `source.evalJS(jsStr) { put("event", event); put("result", result); put("book", book); put("chapter", chapter) }`。
    // 引擎把 `variables` 的每个键挂成脚本全局变量，所以 event/result 走 variables；
    // book/chapter 是对象，走 req.book / req.chapter 由引擎投影成 bookState / chapterState。
    // `resultText` 对齐上游 `BookInfoCallbackAction.resultText`（搜索传关键字、分享/复制传文本，其余空串）。
    req.variables = { 'event': event, 'result': resultText };
    req.book = BookSourceCallback.engineBookOf(book);
    req.chapter = chapter === undefined ? null : BookSourceCallback.engineChapterOf(chapter);

    try {
      const result = await BookSourceStageWebRuntime.get().execute(req);
      // 脚本里可能调了 java.refreshBookInfo / refreshBookToc / refreshContent
      // （上游 `SourceCallBack.kt:60` 注入的就是 SourceLoginJsExtensions，三个方法都在）。
      postBookSourceRefreshEvents(result);
      return {
        ok: result.errorMessage.length === 0,
        // 上游 `SourceCallBack.kt:71` 用 `result.isTrue()` 判「脚本自己处理了」。
        // 引擎把脚本最后一个表达式的值放在 `value` 里，`isTrue` 的口径同上游 `String.isTrue()`：
        // 只有字面 "true"（忽略大小写与空白）才算真值。
        handled: BookSourceCallback.isTrueValue(result.value),
        requestedUrl: result.requestedUrl,
        requestedHtml: result.requestedHtml,
        toastMessage: result.toastMessage,
        clipboard: result.pendingClipboard,
        openName: result.openName,
        openUrl: result.openUrl,
        openTitle: result.openTitle,
        openOrigin: result.openOrigin,
        error: result.errorMessage
      };
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      AppLog.put(`${source.bookSourceName}\n书源执行回调事件${event}出错\n${message}`);
      const failed: BookSourceButtonOutcome = {
        ok: false, handled: false, requestedUrl: '', requestedHtml: '', toastMessage: '', clipboard: '',
        openName: '', openUrl: '', openTitle: '', openOrigin: '', error: message
      };
      return failed;
    }
  }

  /**
   * 等价上游 `String?.isTrue()`（`utils/StringExtensions.kt`）：`equals("true", ignoreCase = true)`。
   *
   * 引擎回传的 `value` 是脚本最后一个表达式的字符串形式，`return true` 在这里就是 `"true"`。
   * 空串、`"false"`、`"null"` 都不算真值，与上游一致。
   */
  private static isTrueValue(value: string): boolean {
    return (value ?? '').trim().toLowerCase() === 'true';
  }

  /**
   * 跑简介里绑定的脚本（对应上游 `BookInfoViewModel.kt:572-577 runIntroJs` +
   * `BookInfoRouteScreen.kt:318-336 runIntroJs`）。
   *
   * 上游注入三个变量：`result`（固定 null）、`java`（`SourceLoginJsExtensions`）、
   * `book`（`Book.uiCopy()`）。本地同样走异步运行时，理由同 `callBackBtn`：
   * 简介脚本会调 `java.showBrowser` / `java.copyText` / `java.open`，同步的 `runRawScript`
   * 拿不到这些宿主动作。
   *
   * 上游脚本抛错时 toast 一条 `${name} click error\n${message}`；本地把错误回传给调用方，
   * 由页面决定怎么提示（页面有 `onUnavailableAction` 通道）。
   */
  static async runIntroJs(name: string, click: string, sourceUrl: string,
    book: Book | undefined): Promise<BookSourceButtonOutcome> {
    const empty: BookSourceButtonOutcome = {
      ok: false, handled: false, requestedUrl: '', requestedHtml: '', toastMessage: '', clipboard: '',
      openName: '', openUrl: '', openTitle: '', openOrigin: '', error: ''
    };
    if (sourceUrl.length === 0 || book === undefined) { return empty; }
    const code = click.trim();
    if (code.length === 0) { return empty; }
    const source: BookSource | null = BookSourceRuntime.resolve(sourceUrl);
    if (source === null) { return empty; }

    const req = new StageWebRuntimeRequest();
    req.source = source;
    req.code = code;
    req.stage = SourceRuntimeStage.READER_ACTION;
    req.readerActionMode = true;
    req.baseUrl = BookSourceScriptRunner.selectedBaseUrl(source);
    req.ownerId = `intro-js:${name}:${sourceUrl}`;
    // 上游 `put("result", null)`：简介脚本里的 `result` 恒为 null，不是空串。
    // 引擎 variables 只收字符串，空串在脚本里 `result == null` 为假，所以用 'null' 让
    // 注入脚本把它还原成 JS 的 null（引擎对字面量 'null' 按 JSON 解析）。
    req.variables = { 'result': 'null' };
    req.book = BookSourceCallback.engineBookOf(book);
    req.chapter = null;

    try {
      const result = await BookSourceStageWebRuntime.get().execute(req);
      // 简介脚本同样能调三个 refresh（上游 `BookInfoRouteScreen.kt:322` 注入的也是
      // SourceLoginJsExtensions）。
      postBookSourceRefreshEvents(result);
      return {
        ok: result.errorMessage.length === 0,
        handled: BookSourceCallback.isTrueValue(result.value),
        requestedUrl: result.requestedUrl,
        requestedHtml: result.requestedHtml,
        toastMessage: result.toastMessage,
        clipboard: result.pendingClipboard,
        openName: result.openName,
        openUrl: result.openUrl,
        openTitle: result.openTitle,
        openOrigin: result.openOrigin,
        error: result.errorMessage
      };
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      AppLog.put(`${source.bookSourceName}\n简介脚本${name}出错\n${message}`);
      const failed: BookSourceButtonOutcome = {
        ok: false, handled: false, requestedUrl: '', requestedHtml: '', toastMessage: '', clipboard: '',
        openName: '', openUrl: '', openTitle: '', openOrigin: '', error: message
      };
      return failed;
    }
  }

  /** 本地 Book → 引擎 Book 实体（书源脚本按上游字段名读 `book.*`）。 */
  private static engineBookOf(book: Book): EngineBook {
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

  /** 本地 BookChapter → 引擎 BookChapter 实体。 */
  private static engineChapterOf(chapter: BookChapter): EngineChapter {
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

  /** 从书源原始 JSON 里读 `ruleContent.callBackJs`；引擎类型没这个字段，只能走原文。 */
  private static callBackJsOf(source: BookSource): string {
    const raw = source.rawSourceJson ?? '';
    if (raw.length === 0) { return ''; }
    try {
      const parsed = JSON.parse(raw) as Record<string, Object>;
      const contentRule = parsed['ruleContent'];
      if (contentRule === undefined || contentRule === null) { return ''; }
      const value = (contentRule as Record<string, Object>)['callBackJs'];
      if (typeof value !== 'string') { return ''; }
      return value.trim();
    } catch (_error) {
      return '';
    }
  }

  /**
   * 分享正文（对齐上游 `BookInfoViewModel.kt:1578-1582`）：
   * `text = "${book.bookUrl}#$bookJson"` —— 地址 + `#` + 整本 book 的 JSON。
   *
   * 上游 `GSON.toJson(book)` 序列化的是 `data/entities/Book` 实体；本地模型字段名不同，
   * 所以复用 `bookJson`（同一份字段映射，也是 `callBackBook` 注入 `book` 用的那份），
   * 保证接收方解析到的键名与上游一致。
   */
  static shareTextOf(book: Book): string {
    const bookUrl = book.contentPath ?? book.androidOriginalPath ?? '';
    return `${bookUrl}#${BookSourceCallback.bookJson(book)}`;
  }

  /**
   * 把本地 Book 拍成上游 Book 实体的字段名。
   *
   * 书源的 callBackJs 是按上游 `io.legado.app.data.entities.Book` 写的（`book.bookUrl` / `book.name` /
   * `book.author` / `book.origin` …），本地模型字段名不同（`contentPath` / `title`），
   * 所以这里显式映射，不能直接 `JSON.stringify(book)`。
   */
  private static bookJson(book: Book): string {
    const payload: Record<string, string | number> = {};
    payload['bookUrl'] = book.contentPath ?? book.androidOriginalPath ?? '';
    payload['name'] = book.title;
    payload['author'] = book.author;
    payload['origin'] = book.origin ?? '';
    payload['originName'] = book.originName ?? '';
    payload['tocUrl'] = book.tocUrl ?? '';
    payload['latestChapterTitle'] = book.latestChapterTitle ?? '';
    payload['durChapterTitle'] = book.lastChapter;
    payload['durChapterIndex'] = book.chapterIndex ?? 0;
    payload['durChapterPos'] = book.chapterProgress ?? 0;
    payload['totalChapterNum'] = Number.parseInt(book.chapterCount ?? '0', 10) || 0;
    payload['group'] = 0;
    return JSON.stringify(payload);
  }

  /**
   * 把本地 `BookChapter` 拍成上游 `data.entities.BookChapter` 的字段名。
   *
   * 与 `bookJson` 同理由：书源的 `callBackJs` 按上游实体写（`chapter.url` /
   * `chapter.title` / `chapter.index` / `chapter.isVip` …），本地 `BookChapter`
   * 字段名基本同形，但 `index` 之外还有 `isVolume` / `tocLevel` / `resourceUrl`
   * 这些上游没有的，所以只挑上游有的一一映射，不直接 `JSON.stringify`。
   *
   * 上游 `BookChapter.kt` 的字段清单（:12-61）：`url` / `title` / `isVolume` /
   * `baseUrl` / `bookUrl` / `index` / `resourceUrl` / `startFragmentId` /
   * `endFragmentId` / `start` / `end` / `variable` / `tag` / `wordCount` /
   * `isVip` / `isPay` / `reviewImg`。
   */
  private static chapterJson(chapter: BookChapter): string {
    const payload: Record<string, string | number | boolean> = {};
    payload['url'] = chapter.url;
    payload['title'] = chapter.title;
    payload['isVolume'] = chapter.isVolume;
    payload['baseUrl'] = chapter.baseUrl ?? '';
    payload['bookUrl'] = chapter.bookUrl;
    payload['index'] = chapter.index;
    payload['resourceUrl'] = chapter.resourceUrl ?? '';
    payload['startFragmentId'] = chapter.startFragmentId ?? '';
    payload['endFragmentId'] = chapter.endFragmentId ?? '';
    payload['start'] = chapter.start ?? -1;
    payload['end'] = chapter.end ?? -1;
    payload['variable'] = chapter.variable ?? '';
    payload['tag'] = chapter.tag ?? '';
    payload['wordCount'] = chapter.wordCount ?? '';
    payload['isVip'] = chapter.isVip === true;
    payload['isPay'] = chapter.isPay === true;
    payload['reviewImg'] = chapter.reviewImg ?? '';
    return JSON.stringify(payload);
  }
}
