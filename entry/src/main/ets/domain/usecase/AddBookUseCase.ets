// H-6 网址导入：对齐上游 domain/usecase/AddBookUseCase.kt 的完整语义。
//
// 上游把「按网址建书」拆成三步：按 baseUrl 找 enabled 书源 → 按 bookUrlPattern 兜底匹配 →
// 取详情写库（同书同作者时走迁移、否则 order = minOrder - 1 插入）。本地书源以 sourceJson
// 为唯一真值，所以匹配要在 LegadoSourceMapper 映射出的引擎对象上做。

import { Book, BookChapter, BOOK_TYPE_AUDIO, BOOK_TYPE_IMAGE, BOOK_TYPE_LOCAL,
  BOOK_TYPE_TEXT, BOOK_TYPE_WEB_FILE } from '../../model/Book';
import { BookSource } from '../../model/BookSource';
import { BookRepository } from '../../data/repository/BookRepository';
import { BookSourceRepository } from '../../data/repository/BookSourceRepository';
import { LegadoSourceMapper } from '../../bookSource/LegadoSourceMapper';
import { WebBookService } from '../../bookSource/WebBookService';
import { RemoteBookDetail, RemoteChapter } from '../../bookSource/SourceModels';
import { AppLog } from '../../lib/AppLog';
import { Context } from '@kit.AbilityKit';
import { appContainer } from '../../di/AppContainer';
import { ChapterLike, getDurChapter } from '../../bookSource/ChangeSourceProgress';

/** 一次网址导入的汇总结果。 */
export interface AddBookByUrlResult {
  successCount: number;
  /** 逐条失败原因，供调用方汇总成一句提示。 */
  failures: string[];
  /** 本次新增或更新的书目（已落库），供调用方刷新内存书架。 */
  addedBooks: Book[];
}

export class AddBookUseCase {
  /**
   * 上游 `NetworkUtils.getBaseUrl`：取 scheme://host[:port]，无 scheme 时返回空。
   * 上游用 okhttp HttpUrl，这里按同一口径手写。
   */
  static baseUrlOf(bookUrl: string): string {
    const trimmed = bookUrl.trim();
    const match = /^(https?):\/\/([^/?#]+)/i.exec(trimmed);
    if (match === null) { return ''; }
    return `${match[1].toLowerCase()}://${match[2].toLowerCase()}`;
  }

  /**
   * 上游 `getBookSourceAddBook(baseUrl)`：enabled 且 bookSourceUrl 正好等于 baseUrl。
   * 注意上游 SQL 只判 `enabled = 1`，不判 bookSourceType，这里同样不判。
   */
  static sourceByBaseUrl(baseUrl: string): BookSource | undefined {
    if (baseUrl.length === 0) { return undefined; }
    return appContainer().bookSource.getAll().find((source: BookSource) =>
      source.enabled === true && source.bookSourceUrl === baseUrl);
  }

  /**
   * 上游 `hasBookUrlPattern` 兜底：enabled、bookUrlPattern 去空白后非空且非 'NONE'，
   * 按 customOrder 升序遍历，第一条 `bookUrl.matches(pattern)` 命中的胜出。
   */
  static sourceByUrlPattern(bookUrl: string): BookSource | undefined {
    const candidates = appContainer().bookSource.getAll()
      .filter((source: BookSource): boolean => source.enabled === true)
      .sort((a: BookSource, b: BookSource): number => a.customOrder - b.customOrder);
    for (let index = 0; index < candidates.length; index++) {
      const source = candidates[index];
      const engine = LegadoSourceMapper.fromLocal(source);
      const pattern = (engine.bookUrlPattern ?? '').trim();
      if (pattern.length === 0 || pattern === 'NONE') { continue; }
      try {
        if (new RegExp(pattern).test(bookUrl)) { return source; }
      } catch (_error) {
        // 上游 runCatching 吞掉非法正则，继续试下一条。
      }
    }
    return undefined;
  }

  /** 上游 `bookSourceRepository.getBook(bookInfo.name, bookInfo.author)` 的同名同作者查重。 */
  static async findByTitleAuthor(context: Context, title: string, author: string): Promise<Book | undefined> {
    const all = await appContainer().book.loadImportedBooks(context);
    return all.find((book: Book): boolean => book.title === title && book.author === author);
  }

  /** 把上游 RemoteBookDetail 映射成本地 Book（字段一一对应，order 由调用方给）。 */
  static bookOf(detail: RemoteBookDetail, order: number): Book {
    return {
      id: detail.bookUrl,
      title: detail.name,
      author: detail.author,
      category: detail.kind,
      lastChapter: detail.lastChapter,
      progress: 0,
      coverUri: detail.coverUrl,
      chapterCount: detail.wordCount,
      description: detail.intro,
      origin: detail.origin,
      originName: detail.originName,
      tocUrl: detail.tocUrl,
      // 上游 `WebBook.kt:246-250` 在详情阶段按书源类型写好 type（图片源 64 / 音频源 32），
      // 这里必须搬过去，否则图片书入库后变成文本，一图一页与「漫画」标签全失效。
      type: detail.type,
      // 上游 `Book.kt:401-402 toBook()` 复制 @Ignore 的 tocHtml，加书后首次取章
      // 可复用详情页 HTML（`WebBook.kt:330-338`）。infoHtml 只属于搜索结果，
      // 详情阶段结束后它已经用掉了，不再往新书里带。
      tocHtml: detail.tocHtml,
      isLocal: false,
      order: order
    };
  }

  /**
   * 上游 `Book.migrateTo(newBook, toc, defaultReplaceEnabled, chineseConverterType)`
   * （`data/entities/Book.kt:408-437`）：同书同作者时用新详情覆盖可变字段，保留阅读进度与分组。
   *
   * **上游还会用新目录重新定位当前阅读章**（`newBook.durChapterIndex = BookHelp.getDurChapter(
   * durChapterIndex, durChapterTitle, toc, totalChapterNum)`），并把该章标题按替换规则重写。
   * 漏掉这一步会让「加书/换源后」的阅读进度停在旧索引上 —— 新目录顺序不同就读错章。
   * 所以这里接收 `toc`，在字段覆盖之后做重定位。
   */
  static mergeInto(existing: Book, detail: RemoteBookDetail, toc: RemoteChapter[] = []): Book {
    // ArkTS 禁对象展开（arkts-no-spread），用仓储深拷贝后逐字段覆盖。
    const next: Book = appContainer().book.copyBook(existing);
    next.title = detail.name;
    next.author = detail.author;
    next.category = detail.kind;
    next.lastChapter = detail.lastChapter;
    next.coverUri = detail.coverUrl;
    next.chapterCount = detail.wordCount;
    next.description = detail.intro;
    next.origin = detail.origin;
    next.originName = detail.originName;
    next.tocUrl = detail.tocUrl;
    // 上游 `WebBook.kt:246-250`：用户没固定类型时，媒体位以书源类型为准。
    if (next.fixedType !== true && detail.type !== undefined) {
      const localBit: number = next.isLocal ? BOOK_TYPE_LOCAL : 0;
      const nonMedia: number = (next.type ?? 0) &
        ~(BOOK_TYPE_TEXT | BOOK_TYPE_IMAGE | BOOK_TYPE_AUDIO | BOOK_TYPE_WEB_FILE);
      next.type = nonMedia | detail.type | localBit;
    }
    // 上游 `newBook.durChapterIndex = BookHelp.getDurChapter(durChapterIndex, durChapterTitle,
    // toc, totalChapterNum)` —— 按新目录重定位当前阅读章。
    if (toc.length > 0) {
      const chapterLikes: ChapterLike[] = [];
      for (let index = 0; index < toc.length; index++) {
        chapterLikes.push({ title: toc[index].title });
      }
      const oldCount = existing.chapterCount !== undefined
        ? Number.parseInt(existing.chapterCount, 10) : 0;
      const relocated = getDurChapter(existing.chapterIndex ?? 0, existing.lastChapter,
        chapterLikes, Number.isNaN(oldCount) ? 0 : oldCount);
      next.chapterIndex = relocated >= 0 && relocated < toc.length ? relocated : 0;
      // 上游 `newBook.durChapterTitle = toc[newIndex].getDisplayTitle(...)`：
      // 标题按替换规则重写；本地等价物是 `ReplaceRuleRepository.applyTitle(book, title)`。
      next.lastChapter = appContainer().replaceRule.applyTitle(next, toc[next.chapterIndex].title);
    }
    return next;
  }

  /**
   * 在线目录 → 本地 BookChapter 行，口径与 OnlineBookService.getChapterList 一致：
   * 在线章节靠 url + index 标识，卷标题 tocLevel 0、卷内 1，start/end 不设。
   */
  static chapterRowsOf(bookUrl: string, remote: RemoteChapter[]): BookChapter[] {
    const rows: BookChapter[] = [];
    for (let index = 0; index < remote.length; index++) {
      const chapter = remote[index];
      const volume = chapter.isVolume === true;
      const row: BookChapter = {
        url: chapter.url,
        title: chapter.title,
        isVolume: volume,
        tocLevel: volume ? 0 : 1,
        bookUrl: bookUrl,
        index: index
      };
      rows.push(row);
    }
    return rows;
  }

  /**
   * 主流程，对齐上游 `AddBookUseCase.execute(bookUrls, onProgress)`。
   * bookUrls 允许换行分隔多条，逐条处理，单条失败不影响其余。
   */
  static async execute(context: Context, bookUrls: string,
    onProgress: (successCount: number) => void = (_count: number): void => {}): Promise<AddBookByUrlResult> {
    let successCount = 0;
    const failures: string[] = [];
    const addedBooks: Book[] = [];
    const urls = bookUrls.split('\n');

    for (let index = 0; index < urls.length; index++) {
      const bookUrl = urls[index].trim();
      if (bookUrl.length === 0) { continue; }

      const existingByUrl = await appContainer().book.getBookByUrl(context, bookUrl);
      if (existingByUrl !== undefined && existingByUrl !== null) {
        successCount++;
        onProgress(successCount);
        continue;
      }

      const baseUrl = AddBookUseCase.baseUrlOf(bookUrl);
      if (baseUrl.length === 0) {
        failures.push(`${bookUrl}：网址格式不对`);
        continue;
      }

      const source = AddBookUseCase.sourceByBaseUrl(baseUrl)
        ?? AddBookUseCase.sourceByUrlPattern(bookUrl);
      if (source === undefined) {
        failures.push(`${bookUrl}：没有匹配的书源`);
        continue;
      }

      try {
        const engine = LegadoSourceMapper.fromLocal(source);
        const detail = await WebBookService.getBookInfo(engine, bookUrl);
        const same = await AddBookUseCase.findByTitleAuthor(context, detail.name, detail.author);
        if (same !== undefined) {
          const chapters: RemoteChapter[] = await WebBookService.getChapterList(
            engine, detail.tocUrl.length > 0 ? detail.tocUrl : bookUrl);
          const merged = AddBookUseCase.mergeInto(same, detail, chapters);
          await appContainer().book.saveImportedBooks(context, [merged]);
          await appContainer().book.saveChapters(context, merged.id,
            AddBookUseCase.chapterRowsOf(merged.id, chapters));
          addedBooks.push(merged);
        } else {
          const minOrder = await appContainer().book.getMinOrder(context);
          const created = AddBookUseCase.bookOf(detail, minOrder - 1);
          await appContainer().book.saveImportedBooks(context, [created]);
          addedBooks.push(created);
        }
        successCount++;
        onProgress(successCount);
      } catch (error) {
        const message = error instanceof Error ? error.message : String(error);
        failures.push(`${bookUrl}：${message}`);
        AppLog.put(`添加网址出错 ${bookUrl}: ${message}`);
      }
    }

    return { successCount, failures, addedBooks };
  }
}
