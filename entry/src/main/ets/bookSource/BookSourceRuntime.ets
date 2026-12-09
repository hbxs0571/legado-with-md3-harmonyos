// 单源执行链门面（P2）：对 UI 暴露 searchOne / detail / toc / content 四个静态方法。
// 从仓储按书源 URL 读一条 → LegadoSourceMapper 投影成引擎 BookSource → 交 WebBookService。
import { BookSource, BookSourceScriptRunner } from '@legado/sourceengine';
import { BookSourceRepository } from '../data/repository/BookSourceRepository';
import { AppLog } from '../lib/AppLog';
import { Book, BookChapter } from '../model/Book';
import { LegadoSourceMapper } from './LegadoSourceMapper';
import { ChapterContentResult, WebBookService } from './WebBookService';
import { RemoteBookDetail, RemoteChapter, SearchBookItem, SourceStageState } from './SourceModels';
import { appContainer } from '../di/AppContainer';

/** 单源搜索结果：带来源与耗时，供 P3 多源合并与结果四态使用。 */
export interface SourceSearchResult {
  sourceUrl: string;
  sourceName: string;
  books: SearchBookItem[];
  error: string;        // 空串表示成功
  elapsedMs: number;
}

export class BookSourceRuntime {
  /** 按 URL 从仓储取源并映射；找不到返回 null。 */
  private static resolveSource(sourceUrl: string): BookSource | null {
    const all = appContainer().bookSource.getAll();
    for (const local of all) {
      if (local.bookSourceUrl === sourceUrl) {
        return LegadoSourceMapper.fromLocal(local);
      }
    }
    return null;
  }

  /** 单源搜索：成功返回条目，失败返回 error 非空的结果（不抛异常，便于并发编排）。 */
  static async searchOne(sourceUrl: string, keyword: string, page: number): Promise<SourceSearchResult> {
    const t0 = Date.now();
    const src = BookSourceRuntime.resolveSource(sourceUrl);
    if (src === null) {
      return {
        sourceUrl: sourceUrl, sourceName: '', books: [],
        error: '书源不存在：' + sourceUrl, elapsedMs: Date.now() - t0
      };
    }
    try {
      const books = await WebBookService.searchBook(src, keyword, page);
      return {
        sourceUrl: sourceUrl, sourceName: src.bookSourceName, books: books,
        error: '', elapsedMs: Date.now() - t0
      };
    } catch (e) {
      return {
        sourceUrl: sourceUrl, sourceName: src.bookSourceName, books: [],
        error: e instanceof Error ? e.message : String(e), elapsedMs: Date.now() - t0
      };
    }
  }

  /**
   * 批3（r359）：公开取源码。刷新目录用例要用它判「书源已删除」并跑 preUpdateJs，
   * 所以把私有的 resolveSource 包一层，内部实现仍是同一份查表逻辑。
   */
  static resolve(sourceUrl: string): BookSource | null {
    return BookSourceRuntime.resolveSource(sourceUrl);
  }

  /**
   * 批3（r359）：跑一次源里的 preUpdateJs（上游 WebBook.kt:303-330 runPreUpdateJs）。
   * 刷新目录用例在取目录前调用它；失败只记日志，不抛——与上游只 AppLog.put 一致。
   */
  static runPreUpdateJs(sourceUrl: string): void {
    const src = BookSourceRuntime.resolveSource(sourceUrl);
    if (src === null) { return; }
    const code = src.tocRule.preUpdateJs ?? '';
    if (code.length === 0) { return; }
    try {
      BookSourceScriptRunner.runRawScript(src, code);
    } catch (e) {
      AppLog.put(`执行preUpdateJs规则失败 书源:${src.bookSourceName} ${e instanceof Error ? e.message : String(e)}`);
    }
  }

  /**
   * 详情。`variables` 带上一阶段（搜索）的变量快照，返回的 detail 里含本阶段结束后的变量。
   * `infoHtml` 非空时不再发请求，直接拿这段 HTML 跑详情解析（上游 `WebBook.kt:251-258`）。
   */
  static async detail(sourceUrl: string, bookUrl: string,
    variables: SourceStageState | null = null, infoHtml: string = ''): Promise<RemoteBookDetail> {
    const src = BookSourceRuntime.resolveSource(sourceUrl);
    if (src === null) throw new Error('书源不存在：' + sourceUrl);
    return WebBookService.getBookInfo(src, bookUrl, variables, infoHtml);
  }

  /**
   * 目录。`variables` 带详情阶段的变量（七猫的 bid 就在这里），否则目录规则读不到。
   * `tocHtml` 非空且书地址等于目录地址时直接复用详情页 HTML（上游 `WebBook.kt:330-338`）。
   */
  static async toc(sourceUrl: string, bookUrl: string, tocUrl: string,
    variables: SourceStageState | null = null, tocHtml: string = ''): Promise<RemoteChapter[]> {
    const src = BookSourceRuntime.resolveSource(sourceUrl);
    if (src === null) throw new Error('书源不存在：' + sourceUrl);
    return WebBookService.getChapterList(src, tocUrl || bookUrl, 20, false, bookUrl, variables, tocHtml);
  }

  /**
   * 正文。`variables` 带详情/目录阶段的变量（七猫正文规则 `java.get('bid')` 依赖它）。
   * `tocHtml` 非空且章节地址等于书地址时直接复用详情页 HTML（上游 `WebBook.kt:410-418`）。
   */
  static async content(sourceUrl: string, chapterUrl: string,
    variables: SourceStageState | null = null, bookUrl: string = '',
    chapterTitle: string = '', chapterIndex: number = 0,
    tocHtml: string = '', isAudio: boolean = false): Promise<string> {
    const src = BookSourceRuntime.resolveSource(sourceUrl);
    if (src === null) throw new Error('书源不存在：' + sourceUrl);
    return WebBookService.getContent(src, chapterUrl, undefined, bookUrl, chapterTitle,
      chapterIndex, variables, tocHtml, isAudio);
  }

  /**
   * 正文 + 歌词。音频书要拿 `subContent` 求出的歌词写进 `chapter.variable["lyric"]`，
   * 所以单开一个带结果的入口；其余场景与 `content()` 完全等价。
   */
  static async contentWithLyric(sourceUrl: string, chapterUrl: string,
    variables: SourceStageState | null = null, bookUrl: string = '',
    chapterTitle: string = '', chapterIndex: number = 0,
    tocHtml: string = '', isAudio: boolean = false): Promise<ChapterContentResult> {
    const src = BookSourceRuntime.resolveSource(sourceUrl);
    if (src === null) throw new Error('书源不存在：' + sourceUrl);
    return WebBookService.getChapterContent(src, chapterUrl, undefined, bookUrl, chapterTitle,
      chapterIndex, variables, tocHtml, isAudio);
  }

  /**
   * 跑书源的 `ruleContent.payAction`（章节购买）。
   *
   * 上游 `ReadBookViewModel.kt:2609-2648 confirmPayAction()`：
   * `AnalyzeRule(book, source)` → `setBaseUrl(chapter.url)` → `setChapter(chapter)` →
   * `evalJS(payAction).toString()`。这里用同一个脚本执行器，把 `chapter.*` / `book.*`
   * 前缀绑定灌进执行环境（`ScriptEngine.seedContextObjects` 按前缀拆成 `chapter` / `book` 对象），
   * baseUrl 传本章 URL，与上游 `setBaseUrl(chapter.url)` 一致。
   *
   * 返回空串表示书源没配 payAction；抛异常由调用方兜。
   */
  static async runPayAction(book: Book, chapter: BookChapter): Promise<string> {
    const sourceUrl: string = book.origin ?? '';
    if (sourceUrl.length === 0) {
      return '';
    }
    const src = BookSourceRuntime.resolveSource(sourceUrl);
    if (src === null) throw new Error('书源不存在：' + sourceUrl);
    const payAction: string = src.contentRule.payAction ?? '';
    if (payAction.trim().length === 0) {
      return '';
    }
    const bindings: Record<string, string> = {
      'chapter.url': chapter.url ?? '',
      'chapter.title': chapter.title ?? '',
      'chapter.index': String(chapter.index ?? 0),
      'book.name': book.title ?? '',
      'book.author': book.author ?? '',
      'book.bookUrl': book.contentPath ?? book.androidOriginalPath ?? ''
    };
    return BookSourceScriptRunner.runRawScript(src, payAction, bindings, chapter.url ?? '');
  }
}
