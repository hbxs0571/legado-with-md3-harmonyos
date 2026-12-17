/**
 * 保存书籍封面（本地实现，对应上游 `BookInfoViewModel.updateCover` / `BookInfoEditViewModel.coverChangeTo`）。
 *
 * 上游封面有三条路，本地必须逐条对上，否则「换封面」在详情页和编辑页会出现两种结果：
 * 1. `coverChangeTo(context, uri)` —— 选本地图片，复制进 covers 目录，改 `coverUrl`；
 *    上游此时**不落库**，等保存。本地 `chooseCustomCover` 已经做了复制这一步。
 * 2. `updateCover(coverUrl)` —— 换封面面板选中的网络地址，写 `customCoverUrl` 并落库。
 * 3. `resetCover()` —— 纯内存回退到 `book.coverUrl`。
 *
 * 本地 `Book` 与上游 `Book` 的封面字段分工不同，这是第 3 条必须换实现的原因：
 * - 上游：`coverUrl` 永远是书源原值，用户选择写在 `customCoverUrl`，所以「回退」只要
 *   `copy(coverUrl = book.coverUrl)` 即可，内存里就有原值。
 * - 本地：`coverUri` 是「当前生效封面」（`chooseCustomCover` / `applyCoverUrl` 都会改写它），
 *   `customCoverUri` 才是「用户本地选的图片路径」。也就是说原值在内存里已经被覆盖，
 *   回退只能靠 `restoreEmbeddedCover` 从 `filesDir/covers/<id>.img` 重新提取。
 *   这条本地既有行为（`pages/Index.ets:12888 restoreBookCover`）保留不变。
 *
 * 落库统一走「整份书架替换目标书 + 整批写」，与 `SaveBookInfoUseCase` 同一口径：
 * 单行 `updateBook` 与整批 `saveImportedBooks` 两条写库路径并存，迟早出现一边没更新列表的 bug。
 */
import { Context } from '@kit.AbilityKit';
import { Book } from '../../model/Book';
import { BookRepository } from '../../data/repository/BookRepository';

export interface SaveBookCoverResult {
  ok: boolean;
  /** 失败原因（成功时为空串）。用户取消选择也算 ok=false 但 message 为空。 */
  message: string;
  /** 新的书对象（成功时给出）。 */
  book?: Book;
  /** 保存后的整份书架（成功时给出）。 */
  books?: Book[];
}

export class SaveBookCoverUseCase {
  private readonly books: BookRepository;

  constructor(books: BookRepository) {
    this.books = books;
  }

  /** 与 `SaveBookInfoUseCase.loadShelf` 同一口径：可持久化 + 已上架。 */
  private async loadShelf(context: Context): Promise<Book[]> {
    const imported: Book[] = await this.books.loadImportedBooks(context);
    return imported
      .filter((item: Book) => this.books.isPersistableBook(item))
      .filter((item: Book) => item.notShelf !== true);
  }

  /**
   * 选本地图片做封面（上游 `coverChangeTo`）：复制进 covers 目录并落库。
   * 用户取消选择时返回 `ok:false, message:''`，调用方不提示。
   */
  async chooseCover(context: Context, target: Book): Promise<SaveBookCoverResult> {
    const oldCoverPath: string | undefined = target.customCoverUri;
    let updated: Book | undefined = undefined;
    try {
      updated = await this.books.chooseCustomCover(context, target);
    } catch (error) {
      return { ok: false, message: error instanceof Error ? error.message : '选择封面失败' };
    }
    if (updated === undefined) {
      return { ok: false, message: '' };
    }
    return await this.persist(context, updated, oldCoverPath);
  }

  /**
   * 换封面面板选中的网络地址（上游 `updateCover(coverUrl)`）：
   * 写 `coverUri`（可为 http 直链或 `use_default_cover` 哨兵），清空 `customCoverUri`。
   * 传空串表示恢复成书里自带的封面。
   */
  async applyCoverUrl(context: Context, target: Book, coverUrl: string): Promise<SaveBookCoverResult> {
    const oldCoverPath: string | undefined = target.customCoverUri;
    const updated: Book = this.books.applyCoverUrl(target, coverUrl);
    return await this.persist(context, updated, oldCoverPath);
  }

  /**
   * 恢复默认封面：从 `filesDir/covers/<id>.img` 重新提取内嵌封面。
   * 偏离上游的原因见文件头。
   */
  async restoreCover(context: Context, target: Book): Promise<SaveBookCoverResult> {
    const oldCoverPath: string | undefined = target.customCoverUri;
    const updated: Book = this.books.restoreEmbeddedCover(context, target);
    return await this.persist(context, updated, oldCoverPath);
  }

  /**
   * 落库 + 清理旧封面文件。
   *
   * 清理顺序与本地既有实现一致：**先写库成功再删旧图**，写库失败则把刚生成的新图删掉、
   * 保留原封面 —— 反过来的话一旦写库失败，用户就既没有新封面也没有旧封面了。
   */
  private async persist(context: Context, updatedBook: Book, oldCoverPath: string | undefined): Promise<SaveBookCoverResult> {
    const shelf: Book[] = await this.loadShelf(context);
    const updatedBooks: Book[] = shelf.map((book: Book): Book =>
      this.books.bookUrlOf(book) === this.books.bookUrlOf(updatedBook) ? updatedBook : book);
    try {
      const persistable: Book[] = updatedBooks.filter((book: Book): boolean =>
        this.books.isPersistableBook(book));
      await this.books.saveImportedBooks(context, persistable);
      if (oldCoverPath !== updatedBook.customCoverUri) {
        this.books.removeCustomCover(oldCoverPath);
      }
      return { ok: true, message: '', book: updatedBook, books: updatedBooks };
    } catch (error) {
      if (oldCoverPath !== updatedBook.customCoverUri) {
        this.books.removeCustomCover(updatedBook.customCoverUri);
      }
      return {
        ok: false,
        message: error instanceof Error ? error.message : '封面保存失败，原封面已保留'
      };
    }
  }
}
