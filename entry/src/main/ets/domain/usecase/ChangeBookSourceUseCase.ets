/**
 * 换源（上游 `domain/usecase/ChangeBookSourceUseCase.kt`，249 行）。
 *
 * 本文件落地其中「单本换源」那一段（`applyMigration` + `changeTo`）。批量换源
 * （`batchChangeTo` / `prepareBatchChange`）在本地已有等价实现，见
 * `bookSource/ChangeSourceSearchUseCase.ets` 的 `searchCandidates`/`screenCandidates`，
 * 以及 `pages/Index.ets` 的批量换源面板，故不在这里重复造。
 *
 * 单本换源的四步，顺序不能调换：
 * 1. **先迁移**（`BookMigration.migrateInto`）：在内存里把勾选的字段从旧书搬到新书，
 *    这一步失败就整体失败，旧书原封不动。
 * 2. **再处理缓存目录**：`deleteDownloadedChapters` 时清旧书缓存；否则只在主键变了
 *    （`bookUrl` 变）时把旧目录搬到新目录。主键没变还去搬，等于把目录挪到自己身上。
 * 3. **单事务落库**：删旧章节、删旧书行、插新书行、（按 `migrateChapters`）写新目录、
 *    把旧书的阅读会话改挂到新书。任何一条 SQL 失败整体回滚。
 * 4. **最后通知阅读器**：`migrateChapters` 为真时告诉阅读器「这本的目录换了」，
 *    否则阅读器还拿着旧目录的下标。
 */
import { common } from '@kit.AbilityKit';
import { Book } from '../../model/Book';
import { BookChapter } from '../../model/Book';
import { BookRepository } from '../../data/repository/BookRepository';
import { OnlineBookService } from '../../bookSource/OnlineBookService';
import { ChangeSourceMigrationOptions } from './ChangeSourceSearchUseCase';
import { migrateInto } from './BookMigration';
import { EventBus } from '../../help/event/EventBusChannel';
import { SOURCE_CHANGED } from '../../constant/EventBus';

/** 上游 `data class ChangeBookSourceResult(val oldBookUrl: String, val book: Book)`。 */
export interface ChangeBookSourceResult {
  /** 换源前的书 URL（books 表旧主键）。 */
  oldBookUrl: string;
  /** 换源后的书对象。 */
  book: Book;
}

export class ChangeBookSourceUseCase {
  private readonly books: BookRepository;

  constructor(books: BookRepository) {
    this.books = books;
  }

  /**
   * 只做迁移，不落库。上游 `applyMigration(oldBook, newBook, chapters, options)`。
   *
   * 抽成公开方法是为了让「预览」类调用方能在写库前先算一遍结果（例如在界面上显示
   * 「将停在第 N 章」），与上游把 `applyMigration` 单独暴露出来的原因一致。
   */
  applyMigration(oldBook: Book, newBook: Book, chapters: BookChapter[],
    options: ChangeSourceMigrationOptions): Book {
    return migrateInto(oldBook, newBook, chapters, options);
  }

  /**
   * 换源并落库。上游 `changeTo(oldBook, newBook, chapters, options)`。
   *
   * @param newBook 已带好新来源字段（`origin`/`originName`/`contentPath`/`tocUrl`）的新书对象，
   *   通常由调用方从候选源构造；本方法只负责迁移、缓存与落库，不解析来源。
   * @param chapters 新源已校验通过的目录。
   */
  async changeTo(context: common.Context, oldBook: Book, newBook: Book,
    chapters: BookChapter[], options: ChangeSourceMigrationOptions): Promise<ChangeBookSourceResult> {
    const oldBookUrl: string = this.books.bookUrlOf(oldBook);
    this.applyMigration(oldBook, newBook, chapters, options);
    const newBookUrl: string = this.books.bookUrlOf(newBook);

    // ② 缓存目录：勾了「删除已下载章节」就清旧缓存，否则只在主键变了时把旧目录搬到新目录。
    if (options.deleteDownloadedChapters) {
      this.books.clearOnlineBookCache(oldBook);
    } else if (oldBookUrl.length > 0 && oldBookUrl !== newBookUrl) {
      OnlineBookService.moveCacheFolder(context, oldBook, newBook);
    }

    // ③ 单事务落库。`migrateChapters` 为假时不写章节行（等价上游 `if (options.migrateChapters)`）。
    const chapterRows: BookChapter[] = options.migrateChapters ? chapters : [];
    await this.books.changeSourceBook(context, oldBookUrl, newBook, chapterRows, true);

    // ④ 换源会改写书名/作者/目录，书架卡与详情页要重读。上游 `BookInfoViewModel.kt:1230`
    // 在换源收尾 `postEvent(EventBus.SOURCE_CHANGED, book.bookUrl)`；本地同一处广播。
    EventBus.post(SOURCE_CHANGED, newBookUrl);

    return { oldBookUrl: oldBookUrl, book: newBook };
  }
}
