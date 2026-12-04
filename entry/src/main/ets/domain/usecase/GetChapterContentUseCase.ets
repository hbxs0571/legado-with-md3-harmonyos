/**
 * 由上游 `app/src/main/java/io/legado/app/domain/usecase/GetChapterContentUseCase.kt`
 * 逐条转换。
 *
 * 上游全文（50 行）：
 * ```
 * class GetChapterContentUseCase(
 *     private val bookSourceDao: BookSourceDao,
 *     private val bookChapterDao: BookChapterDao,
 * ) {
 *     suspend fun getToc(book: Book): Pair<List<BookChapter>, BookSource> {
 *         val source = bookSourceDao.getBookSource(book.origin) ?: throw NoStackTraceException("书源不存在")
 *         if (book.tocUrl.isEmpty()) { WebBook.getBookInfoAwait(source, book) }
 *         val toc = WebBook.getChapterListAwait(source, book).getOrThrow()
 *         return Pair(toc, source)
 *     }
 *     suspend fun getContent(book: Book, chapter: BookChapter, nextChapterUrl: String?): String {
 *         val bookSource = bookSourceDao.getBookSource(book.origin) ?: throw NoStackTraceException("书源不存在")
 *         return WebBook.getContentAwait(bookSource, book, chapter, nextChapterUrl, false)
 *     }
 *     fun getDurChapterIndex(chapterIndex: Int, chapterTitle: String, toc: List<BookChapter>,
 *                            totalChapterNum: Int = 0): Int =
 *         io.legado.app.help.book.BookHelp.getDurChapter(chapterIndex, chapterTitle, toc, totalChapterNum)
 * }
 * ```
 * 本类是上游为了「换源 / 内容质量检查」把三个动作收成一处而抽的薄封装。
 * 三个动作本地都已存在（`BookSourceRuntime.toc` / `.content`、`getDurChapter`），
 * 所以这里只做**委托**，不另写一份实现 —— 两份实现必然漂移。
 *
 * 两处形状差异（本地事实，非简化）：
 * ① 上游 `Pair<List<BookChapter>, BookSource>` 的 `BookChapter` 是数据库实体；
 *    本地 `BookSourceRuntime.toc` 返回 `RemoteChapter[]`（还没落库的在线章），
 *    落库由 `OnlineBookService` / `AddBookUseCase.chapterRowsOf` 负责，这里如实返回 `RemoteChapter[]`。
 * ② 上游 `BookSource` 是 model 层实体；本地 `BookSourceRuntime.resolve` 返回引擎层 `BookSource`，
 *    上游调 `WebBook.xxxAwait(source, ...)` 传的也是引擎层对象，所以这里返回引擎层类型才对得上。
 */

import { BookSource } from '@legado/sourceengine';
import { BookSourceRuntime } from '../../bookSource/BookSourceRuntime';
import { WebBookService } from '../../bookSource/WebBookService';
import { ChapterLike, getDurChapter } from '../../bookSource/ChangeSourceProgress';
import { RemoteChapter, SourceStageState } from '../../bookSource/SourceModels';
import { Book, BookChapter } from '../../model/Book';
import { isAudioBook } from '../../model/AudioPlay';

/** 上游 `Pair<List<BookChapter>, BookSource>` 的本地形状。 */
export interface TocAndSource {
  readonly chapters: RemoteChapter[];
  readonly source: BookSource;
}

export class GetChapterContentUseCase {
  /**
   * 上游 `getToc(book)`：取目录。`tocUrl` 为空时先取详情补上。
   *
   * @throws 书源不存在时抛 `'书源不存在'`（上游 `NoStackTraceException("书源不存在")`）。
   */
  async getToc(book: Book): Promise<TocAndSource> {
    const origin = book.origin !== undefined ? book.origin : '';
    const source = BookSourceRuntime.resolve(origin);
    if (source === null) {
      throw new Error('书源不存在');
    }
    const bookUrl = this.bookUrlOf(book);
    let tocUrl = book.tocUrl !== undefined ? book.tocUrl : '';
    let variable = book.variable !== undefined ? book.variable : '';
    let tocHtml = book.tocHtml !== undefined ? book.tocHtml : '';
    // 上游 `if (book.tocUrl.isEmpty()) { WebBook.getBookInfoAwait(source, book) }`
    if (tocUrl.length === 0) {
      const state = new SourceStageState();
      state.bookVariable = variable;
      const detail = await BookSourceRuntime.detail(origin, bookUrl, state,
        book.infoHtml !== undefined ? book.infoHtml : '');
      if (detail.tocUrl !== undefined && detail.tocUrl.length > 0) {
        tocUrl = detail.tocUrl;
      }
      if (detail.variable !== undefined && detail.variable.length > 0) {
        variable = detail.variable;
      }
      if (detail.tocHtml !== undefined && detail.tocHtml.length > 0) {
        tocHtml = detail.tocHtml;
      }
    }
    const tocState = new SourceStageState();
    tocState.bookVariable = variable;
    const chapters = await BookSourceRuntime.toc(origin, bookUrl,
      tocUrl.length > 0 ? tocUrl : bookUrl, tocState, tocHtml);
    return { chapters: chapters, source: source };
  }

  /**
   * 上游 `getContent(book, chapter, nextChapterUrl)`：取一章正文。
   *
   * 上游传 `useCache = false`（第 5 个参数），即**绕过正文缓存直连书源**；
   * 本地 `BookSourceRuntime.content` 本身就是直连（缓存在 `OnlineBookService` 那层），语义一致。
   * `nextChapterUrl` 透传给 `WebBookService.getContent` 的第二个参数（下一章预读标记用）。
   */
  async getContent(book: Book, chapter: BookChapter,
    nextChapterUrl: string | undefined): Promise<string> {
    const origin = book.origin !== undefined ? book.origin : '';
    if (BookSourceRuntime.resolve(origin) === null) {
      throw new Error('书源不存在');
    }
    const contentState = new SourceStageState();
    contentState.bookVariable = book.variable !== undefined ? book.variable : '';
    // BookSourceRuntime.content 没有 nextChapterUrl 入参，直连 WebBookService 传下去。
    const src = BookSourceRuntime.resolve(origin);
    if (src === null) {
      throw new Error('书源不存在');
    }
    const bookUrl = this.bookUrlOf(book);
    // 上游 `BookContent.kt:141/235`：音频书的正文是资源地址、歌词在 `subContent`，
    // 既不能净化也不能当正文追加。本地 `getContent` 返回字符串，歌词落盘由
    // `OnlineBookService` 负责；这条直连路径只按书类型决定是否净化与追加副文。
    return await WebBookService.getContent(src, chapter.url, nextChapterUrl, bookUrl,
      chapter.title, chapter.index, contentState, book.tocHtml !== undefined ? book.tocHtml : '',
      isAudioBook(book));
  }

  /**
   * 上游 `getDurChapterIndex(chapterIndex, chapterTitle, toc, totalChapterNum)`：
   * 在新目录里找当前阅读章。
   *
   * 直接委托 `getDurChapter`（`bookSource/ChangeSourceProgress.ets`），它逐行对齐
   * 上游 `BookHelp.getDurChapter`：先按章节号精确匹配，再用 Jaccard 相似度按标题找，
   * 最后按比例折算兜底。
   */
  getDurChapterIndex(chapterIndex: number, chapterTitle: string, toc: BookChapter[],
    totalChapterNum: number = 0): number {
    const likes: ChapterLike[] = [];
    for (let index = 0; index < toc.length; index++) {
      likes.push({ title: toc[index].title });
    }
    return getDurChapter(chapterIndex, chapterTitle, likes, totalChapterNum);
  }

  /** 上游 `Book.bookUrl`。本地领域 `Book` 的等价物是 `contentPath`（在线书）或 `id`。 */
  private bookUrlOf(book: Book): string {
    if (book.contentPath !== undefined && book.contentPath.length > 0) {
      return book.contentPath;
    }
    return book.id;
  }
}
