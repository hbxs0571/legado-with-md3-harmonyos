/**
 * 加入书架时遇到「疑似同一作品」的两个方向（上游 `domain/usecase/ResolveBookshelfConflictUseCase.kt`，139 行）。
 *
 * 与换源共用同一套迁移选项与同一份迁移实现（`BookMigration.kt`），保证「同一组勾选项
 * 在换源、批量换源、加入书架冲突三个入口下含义一致」。
 *
 * 阅读时长的处理是这个用例最容易被写错的地方：
 * - **共存**：两个副本都留在书架，阅读会话按各自的 bookUrl 记账、互不相干，
 *   所以只搬运用户在选项里勾选的书籍字段，**不搬运任何阅读记录**；
 * - **迁移**：等价于换源，旧书被删除，它的阅读会话整体**平移**到新副本
 *   （`ReadRecordDao.reassignSessionOwnership` 是 UPDATE 不是 INSERT），
 *   是平移而不是累加，不会产生双倍时长。
 *
 * 目录拉取失败时的处理两条路不同，这是刻意设计的：
 * - 共存：拉不到就**降级继续**，不写目录 —— 共存本来就很轻，不该因为一次网络抖动挡住用户；
 * - 迁移：拉不到就**抛 `BookTocUnavailableException` 中止** —— 迁移是破坏性操作
 *   （删旧书 + 重建目录 + 可能重置进度），没有目录就重建不出正确下标，宁可让用户重试。
 */
import { common } from '@kit.AbilityKit';
import { Book } from '../../model/Book';
import { BookChapter } from '../../model/Book';
import { BOOK_TYPE_NOT_SHELF } from '../../model/Book';
import { BookRepository } from '../../data/repository/BookRepository';
import { BookSourceRuntime } from '../../bookSource/BookSourceRuntime';
import { ChangeSourceMigrationOptions } from './ChangeSourceSearchUseCase';
import { ChangeBookSourceUseCase } from './ChangeBookSourceUseCase';
import { copyMigratableFieldsTo } from './BookMigration';
import { AppLog } from '../../lib/AppLog';
import { RefreshTocUseCase } from './RefreshTocUseCase';
import { RemoteChapter, SourceStageState } from '../../bookSource/SourceModels';

/** 迁移所需的目录拿不到。上游 `class BookTocUnavailableException(bookName, cause)`。 */
export class BookTocUnavailableException extends Error {
  readonly bookName: string;

  constructor(bookName: string, cause?: Error) {
    super(cause === undefined ? `获取目录失败：${bookName}`
      : `获取目录失败：${bookName}（${cause.message}）`);
    this.bookName = bookName;
    this.name = 'BookTocUnavailableException';
  }
}

export class ResolveBookshelfConflictUseCase {
  private readonly books: BookRepository;
  private readonly changeBookSource: ChangeBookSourceUseCase;

  constructor(books: BookRepository, changeBookSource: ChangeBookSourceUseCase) {
    this.books = books;
    this.changeBookSource = changeBookSource;
  }

  /**
   * 共存：新书入架，按 `options` 从已有作品复制勾选的数据。上游 `coexist(...)`。
   *
   * @param existingBookUrl 书架已有作品的 bookUrl
   * @param newBook 待加入的书（尚未入库）
   * @param chapters 调用方已加载的目录；为空时由本用例按书源拉取，拉不到就降级继续
   */
  async coexist(context: common.Context, existingBookUrl: string, newBook: Book,
    options: ChangeSourceMigrationOptions, chapters: BookChapter[] = []): Promise<Book> {
    const existing: Book | undefined = await this.books.getBookByUrl(context, existingBookUrl);
    // 共存既不删旧书、也不重置进度，目录只是「新书暂时没有章节」；拉不到就降级继续。
    let resolvedChapters: BookChapter[] = chapters;
    if (resolvedChapters.length === 0) {
      try {
        resolvedChapters = await this.loadChapters(newBook);
      } catch (error) {
        AppLog.put('共存时获取目录失败，暂不写入目录', error instanceof Error ? error : undefined);
        resolvedChapters = [];
      }
    }
    this.prepareNewBook(newBook);
    if (existing !== undefined) {
      copyMigratableFieldsTo(existing, newBook, options);
    }
    await this.insertBook(context, newBook, resolvedChapters);
    return newBook;
  }

  /**
   * 迁移：新书顶替旧书，旧书从书架消失。上游 `migrate(...)`。
   *
   * @param chapters 调用方已加载的目录；为空时由本用例按书源拉取
   * @throws BookTocUnavailableException 目录拿不到时中止（不降级）
   */
  async migrate(context: common.Context, existingBookUrl: string, newBook: Book,
    options: ChangeSourceMigrationOptions, chapters: BookChapter[] = []): Promise<Book> {
    const existing: Book | undefined = await this.books.getBookByUrl(context, existingBookUrl);
    let resolvedChapters: BookChapter[] = chapters;
    if (resolvedChapters.length === 0) {
      resolvedChapters = await this.loadChapters(newBook);
    }
    // 没有目录还去替换：`changeTo` 会删掉旧书、却不写任何章节，进度会被重置到第一章。
    // 与其静默毁掉用户的进度，不如让调用方提示后重试。
    if (resolvedChapters.length === 0) {
      throw new BookTocUnavailableException(newBook.title);
    }
    this.prepareNewBook(newBook);
    if (existing === undefined) {
      await this.insertBook(context, newBook, resolvedChapters);
      return newBook;
    }
    await this.changeBookSource.changeTo(context, existing, newBook, resolvedChapters, options);
    return newBook;
  }

  /** 新书入架前先剥掉「已下架」位：搜索暂存行本来就带这个位，不剥会让书架把新书当已下架。 */
  private prepareNewBook(newBook: Book): void {
    if (newBook.type !== undefined && (newBook.type & BOOK_TYPE_NOT_SHELF) !== 0) {
      newBook.type = newBook.type & ~BOOK_TYPE_NOT_SHELF;
    }
  }

  /**
   * 按书源拉新书的目录。上游 `loadChapters(newBook)`。
   *
   * `tocUrl` 为空时先取详情补上（上游 `runCatching { WebBook.getBookInfoAwait(...) }`，
   * **失败只记日志不中止** —— 目录仍可能拿得到）。取目录失败则抛 `BookTocUnavailableException`。
   */
  private async loadChapters(newBook: Book): Promise<BookChapter[]> {
    const sourceUrl: string = newBook.origin ?? '';
    const bookUrl: string = this.books.bookUrlOf(newBook);
    if (newBook.tocUrl === undefined || newBook.tocUrl.length === 0) {
      try {
        const detailState = new SourceStageState();
        detailState.bookVariable = newBook.variable ?? '';
        const detail = await BookSourceRuntime.detail(
          sourceUrl, bookUrl, detailState, newBook.infoHtml ?? '');
        if (detail.tocUrl !== undefined && detail.tocUrl.length > 0) {
          newBook.tocUrl = detail.tocUrl;
        }
        // 详情阶段的 @put: 变量要落回书行，目录/正文阶段才读得到（上游 Book.variable）。
        if (detail.variable !== undefined && detail.variable.length > 0) {
          newBook.variable = detail.variable;
        }
      } catch (error) {
        AppLog.put('获取书籍详情出错', error instanceof Error ? error : undefined);
      }
    }
    try {
      // 目录阶段单独一份状态：七猫这类书源的 bid 由详情阶段的 @put: 写入，
      // 不传进去目录规则就读不到（`BookSourceRuntime.toc` 的注释同义）。
      const tocState = new SourceStageState();
      tocState.bookVariable = newBook.variable ?? '';
      const remote: RemoteChapter[] = await BookSourceRuntime.toc(
        sourceUrl, bookUrl, newBook.tocUrl ?? bookUrl, tocState, newBook.tocHtml ?? '');
      // 上游 `book.totalChapterNum = chapters.size`（在 `loadCandidateChapters` 里）。
      newBook.chapterCount = String(remote.length);
      // 章节行必须走与「刷新目录」同一份映射：tocLevel/variable/bookUrl 的口径一旦不同，
      // 正文阶段读 chapter.variable 就会读空（七猫这类书源的 bid 存在章级变量里）。
      return RefreshTocUseCase.toChapterRows(newBook, remote);
    } catch (error) {
      const wrapped = error instanceof Error ? error : new Error(String(error));
      AppLog.put('获取目录出错', wrapped);
      throw new BookTocUnavailableException(newBook.title, wrapped);
    }
  }

  /** 新书入架。上游 `insertBook`：`order == 0` 时排到最前（`minOrder - 1`），有目录就一并写。 */
  private async insertBook(context: common.Context, newBook: Book, chapters: BookChapter[]): Promise<void> {
    if (newBook.order === undefined || newBook.order === 0) {
      newBook.order = (await this.books.getMinOrder(context)) - 1;
    }
    await this.books.saveImportedBooks(context, [newBook]);
    if (chapters.length > 0) {
      await this.books.saveChapters(context, this.books.bookUrlOf(newBook), chapters);
    }
  }
}
