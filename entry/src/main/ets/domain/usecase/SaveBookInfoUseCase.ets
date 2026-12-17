/**
 * 保存书籍信息（上游 `ui/book/info/edit/BookInfoEditViewModel.kt:127-164 save()`）。
 *
 * 上游那段（`save()` 的 `execute { ... }`）逐条对应：
 * 1. `book.name/author/remark` 直接覆盖；
 * 2. `val local = if (book.isLocal) BookType.local else 0` +
 *    `book.removeType(local, image, audio, text)` + `book.addType(bookType)` —— 本地由
 *    `BookRepository.bookTypeMask` 在落库时一处合成，编辑页只给三档（上游 `BookInfoEditType`
 *    同样只有三档），手算会把文件源书的 `webFile` 位算丢；
 * 3. `book.config.fixedType = currentState.fixedType`；
 * 4. `book.customCoverUrl = if (coverUrl == book.coverUrl) null else coverUrl`；
 * 5. `book.customIntro = if (intro == book.intro) null else intro`；
 * 6. `book.customTag = kindList.joinToString(",").ifBlank { null }`；
 * 7. `applyTagGroupRulesForBook(book)` —— 本地是 `TagGroupRuleSync.apply`；
 * 8. `BookHelp.updateCacheFolder(oldBook, book)` —— 改名后搬章节缓存目录；
 * 9. `if (ReadBook.isCurrentBook(bookUrl)) ReadBook.replaceCurrentBook(book)`；
 * 10. `bookRepository.update(book)`。
 *
 * 与上游的两处**必要差异**（都不是取舍，是本地数据形态决定的）：
 * - 上游靠 `books` 表 `(name, author)` 唯一约束抛 `SQLiteConstraintException` 来提示「存在相同
 *   书名作者书籍」；本地 `books` 表对该组合只有普通索引（`data/db/RdbSchema.ets:323`，非 unique），
 *   写库不会抛，所以必须在保存前主动查一次同名同作者的**另一本**，否则这条提示永不出现。
 * - 上游 `bookRepository.update(book)` 只写这一行；本地 `saveImportedBooks` 走整批
 *   insert-or-replace（一个事务），所以这里把整份书架列表替换目标书后再整批写，
 *   与 `Index` 既有做法一致，避免「单行 update 与整批 save 两套写库路径」。
 */
import { Context } from '@kit.AbilityKit';
import { Book, BookMediaType } from '../../model/Book';
import { BookRepository } from '../../data/repository/BookRepository';
import { TagGroupRuleSync } from '../../data/model/TagGroupRuleSync';
import { OnlineBookService } from '../../bookSource/OnlineBookService';
import { appContainer } from '../../di/AppContainer';

/** 保存结果。`message` 非空时按原文提示，`book`/`books` 供调用方回写界面状态。 */
export interface SaveBookInfoResult {
  ok: boolean;
  /** 失败原因（成功时为空串）。 */
  message: string;
  /** 保存后的书（成功时给出）。 */
  book?: Book;
  /** 保存后的整份书架（成功时给出，调用方直接赋值即可）。 */
  books?: Book[];
}

/** 保存书籍信息的入参，字段顺序与 `BookInfoEditPage.onSave` 一致。 */
export interface SaveBookInfoParams {
  title: string;
  author: string;
  category: string;
  /** 显示用简介：页面回传的是 `displayIntroOf(book)`，不是 `book.description`。 */
  description: string;
  remark: string;
  /** 逗号合并后的自定义标签原文，空串表示无标签。 */
  customTag: string;
  groupNames: string[];
  bookType: BookMediaType;
  fixedType: boolean;
  /** 编辑态的封面地址，空串表示无自定义封面。 */
  coverUrl: string;
}

export class SaveBookInfoUseCase {
  private readonly books: BookRepository;

  constructor(books: BookRepository) {
    this.books = books;
  }

  /**
   * 载入书架列表，口径与 `Index.books` 完全一致：可持久化 + 已上架。
   *
   * 抽出来是因为保存与「同名同作者重复检查」都要用同一份列表，
   * 两份口径不一致会让重复检查在编辑页与详情页给出不同结论。
   */
  async loadShelf(context: Context): Promise<Book[]> {
    const imported = await this.books.loadImportedBooks(context);
    return imported
      .filter((item: Book) => this.books.isPersistableBook(item))
      .filter((item: Book) => item.notShelf !== true);
  }

  /** 保存书籍信息。`target` 是要改的那本书（页面上的 `selectedBook`）。 */
  async execute(context: Context, target: Book, params: SaveBookInfoParams): Promise<SaveBookInfoResult> {
    const shelf = await this.loadShelf(context);
    const targetUrl: string = this.books.bookUrlOf(target);
    // 匹配键不能用 id：在线书的 id 由 URL 末段派生，末段为空的 URL 会得到空串，
    // 空串相等会把别的在线书误认成目标书。用 bookUrlOf 与删书、排序、接回同口径。
    const currentBook = shelf.find((book: Book) => this.books.bookUrlOf(book) === targetUrl);
    if (currentBook === undefined) {
      return { ok: false, message: '当前书籍不在本地书架，未保存书籍信息' };
    }
    const updatedBook: Book = this.books.copyBook(currentBook);
    updatedBook.title = params.title;
    updatedBook.author = params.author;
    updatedBook.category = params.category;
    // 界面值与书源自带的原值相同就清掉自定义封面（回落到 coverUri），不同才写 customCoverUri ——
    // 这样「恢复封面」永远有原值可回退。
    const originalCover: string = currentBook.coverUri ?? '';
    if (params.coverUrl !== originalCover) {
      updatedBook.customCoverUri = params.coverUrl.length > 0 ? params.coverUrl : undefined;
    } else {
      updatedBook.customCoverUri = undefined;
    }
    updatedBook.groupName = params.groupNames.length > 0 ? params.groupNames.join('、') : '本地未分组';
    updatedBook.groupNames = params.groupNames;
    updatedBook.bookType = params.bookType;
    updatedBook.fixedType = params.fixedType;
    // 简介不覆盖 description（那是书源给的 intro），改动写进 customIntro，展示走 displayIntroOf()，
    // 这样书源更新时用户的改写不会被冲掉。
    const originalIntro: string = currentBook.description ?? '';
    if (params.description !== originalIntro) {
      updatedBook.customIntro = params.description.length > 0 ? params.description : undefined;
    } else {
      updatedBook.customIntro = undefined;
    }
    updatedBook.remark = params.remark;
    // 空标签存 undefined 而不是空串（对齐上游 `.ifBlank { null }`）。
    updatedBook.customTag = params.customTag.length > 0 ? params.customTag : undefined;

    // 保存后按标签规则补分组。规则同步失败不影响保存本身：分组没补上可以下次同步再补。
    let finalBook: Book = updatedBook;
    try {
      const rules = await appContainer().tagGroupRule.load(context);
      if (rules.length > 0) {
        const changed = await TagGroupRuleSync.apply([updatedBook], rules);
        // apply 会丢掉「找不到分组」的规则，返回数组可能比入参短。
        if (changed.length > 0) {
          finalBook = changed[0];
        }
      }
    } catch (_) {
      // 忽略：见上。
    }

    const finalBookUrl: string = this.books.bookUrlOf(finalBook);
    const duplicated = shelf.find((book: Book) =>
      this.books.bookUrlOf(book) !== finalBookUrl
        && book.title === finalBook.title && book.author === finalBook.author);
    if (duplicated !== undefined) {
      return { ok: false, message: '书籍信息保存失败，存在相同书名作者书籍' };
    }

    // 书名变了，在线书的章节缓存目录名也跟着变，把旧目录搬到新名字下。
    OnlineBookService.moveCacheFolder(context, currentBook, finalBook);

    const updatedBooks = shelf.map((book: Book) =>
      this.books.bookUrlOf(book) === finalBookUrl ? finalBook : book);
    try {
      await this.books.saveImportedBooks(context,
        updatedBooks.filter((book: Book) => this.books.isPersistableBook(book)));
      return { ok: true, message: '', book: finalBook, books: updatedBooks };
    } catch (error) {
      const message = error instanceof Error ? error.message : '';
      if (/UNIQUE|constraint/i.test(message)) {
        return { ok: false, message: '书籍信息保存失败，存在相同书名作者书籍' };
      }
      return { ok: false, message: '书籍信息保存失败，未更改原有信息' };
    }
  }
}
