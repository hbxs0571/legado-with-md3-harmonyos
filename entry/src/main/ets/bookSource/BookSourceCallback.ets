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

/** 上游 `SourceCallBack` 的事件常量里本地会用到的那几个。 */
export const CALLBACK_EVENT_DEL_BOOK_SHELF: string = 'delBookShelf';
export const CALLBACK_EVENT_ADD_BOOK_SHELF: string = 'addBookShelf';
/** 书源自定义按钮的点击 / 长按事件（上游 `SourceCallBack.CLICK_CUSTOM_BUTTON` 等）。 */
export const CALLBACK_EVENT_CLICK_CUSTOM_BUTTON: string = 'clickCustomButton';
export const CALLBACK_EVENT_LONG_CLICK_CUSTOM_BUTTON: string = 'longClickCustomButton';

/**
 * `callBackBtn` 跑完后宿主还要做的事。
 *
 * 上游这些动作由 JS 直接调 `java.*`（`SourceLoginJsExtensions` 里有真 Activity 引用），
 * 本地脚本跑在 WebView 里碰不到宿主，只能把意图回传给调用方，由调用方落到界面上。
 */
export interface BookSourceButtonOutcome {
  /** 脚本是否跑通（false 表示书源没开 eventListener / 没配 callBackJs / 执行出错）。 */
  ok: boolean;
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
  static callBackBook(event: string, sourceUrl: string, book: Book | undefined): void {
    if (sourceUrl.length === 0 || book === undefined) { return; }
    const source: BookSource | null = BookSourceRuntime.resolve(sourceUrl);
    if (source === null || source.eventListener !== true) { return; }
    const code = BookSourceCallback.callBackJsOf(source);
    if (code.length === 0) { return; }
    // 上游把事件名 / 结果 / 书 / 章节都放进执行环境；本地没有章节上下文，chapter 固定 null。
    const bindings: Record<string, string> = {};
    bindings['event'] = event;
    bindings['result'] = '';
    const prefix = `var book = ${BookSourceCallback.bookJson(book)};\nvar chapter = null;\n`;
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
    chapter: BookChapter | undefined): Promise<BookSourceButtonOutcome> {
    const empty: BookSourceButtonOutcome = {
      ok: false, requestedUrl: '', requestedHtml: '', toastMessage: '', clipboard: '',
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
    req.ownerId = 'custom-button:' + sourceUrl;
    // 上游 `source.evalJS(jsStr) { put("event", event); put("result", result); put("book", book); put("chapter", chapter) }`。
    // 引擎把 `variables` 的每个键挂成脚本全局变量，所以 event/result 走 variables；
    // book/chapter 是对象，走 req.book / req.chapter 由引擎投影成 bookState / chapterState。
    req.variables = { 'event': event, 'result': '' };
    req.book = BookSourceCallback.engineBookOf(book);
    req.chapter = chapter === undefined ? null : BookSourceCallback.engineChapterOf(chapter);

    try {
      const result = await BookSourceStageWebRuntime.get().execute(req);
      return {
        ok: result.errorMessage.length === 0,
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
        ok: false, requestedUrl: '', requestedHtml: '', toastMessage: '', clipboard: '',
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
}
