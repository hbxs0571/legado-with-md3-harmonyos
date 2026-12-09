/**
 * 上游 `app/src/main/java/io/legado/app/data/repository/BookDomainRepositoryImpl.kt`
 * （67 行）的本地实现。
 *
 * 逐方法对照：
 * - `getBooks(bookUrls)`：上游 `bookUrls.mapNotNull { bookDao.getBook(it) }` ——
 *   本地逐条 `BookRepository.getBookByUrl`（内部就是 `BookDao.getBook` + 行→领域映射），
 *   取不到的跳过；
 * - `getCacheableBooks`：直接转 DAO（上游同样只是转发，SQL 在 DAO 上）；
 * - `getDeletableBooks` / `getBookGroupAssignments`：从整行 Book 里抽两三列；
 * - `updateBookGroups`：按 bookUrl 建索引 → 只保留分组真变了的 → 写回；
 * - `removeGroupFromBooks` → `BookDao.removeGroup`；
 * - `deleteBooks` → `BookDao.delete`；
 * - `deleteChaptersByBook` → `BookChapterDao.delByBook`。
 *
 * 与上游的两处**结构性差异**（本地数据模型不同，不是简化）：
 *
 * 1. **分组表示不同**。上游 `Book.group` 是 `Long` 位掩码，分组 id 就是位；本地
 *    `model/Book` 只带 `groupNames: string[]`（人读的名字），位掩码留在 `BookEntity.group`。
 *    换算由 `BookGroupRepository.maskFromNames` / `namesFromMask` 承担（本地既有约定，
 *    `data/BookRepository.ets:1237` 与 `data/BackupRepository.ets:2467` 都这么用）。
 *    因此 `getBookGroupAssignments` 返回的 `group` 是**换算后的掩码**，
 *    `updateBookGroups` 收到的也是掩码、写回时再换算成名字。
 * 2. **写回粒度不同**。上游 `bookDao.update(*books)` 是整行覆盖；本地 `BookDao.update`
 *    同样整行覆盖，但它要求 `BookEntity`，而领域 `Book` 与 `BookEntity` 不是同一形状
 *    （`Book` 少了 `variable`/`readConfig` 等列的原始形态）。这里只在
 *    `updateBookGroups` 里做「先读当前行 → 只改 group 列 → 整行写回」，
 *    不拿领域对象反向拼整行，避免把别的列写坏。
 */

import { Context } from '@kit.AbilityKit';

import { BookDao } from '../dao/BookDao';
import { BookChapterDao } from '../dao/BookChapterDao';
import { BookRepository } from './BookRepository';
import { BookGroupRepository } from './BookGroupRepository';
import { appContext } from '../../di/AppContext';

import { BookDomainRepository } from '../../domain/repository/BookDomainRepository';
import { BookGroupAssignment } from '../../domain/model/BookGroupAssignment';
import { CacheableBook } from '../entities/CacheableBook';
import { DeletableBook } from '../../domain/model/DeletableBook';
import { Book } from '../../model/Book';
import { BookEntity } from '../entities/BookEntity';

export class BookDomainRepositoryImpl implements BookDomainRepository {
  private readonly books: BookRepository;
  private readonly bookGroups: BookGroupRepository;

  constructor(books: BookRepository, bookGroups: BookGroupRepository) {
    this.books = books;
    this.bookGroups = bookGroups;
  }

  private context(): Context {
    return appContext();
  }

  /** 上游 `getBooks(bookUrls)`：`mapNotNull { bookDao.getBook(it) }`，取不到的跳过。 */
  private async getBooks(bookUrls: string[]): Promise<Book[]> {
    if (bookUrls.length === 0) {
      return [];
    }
    const found: Book[] = [];
    const seen: string[] = [];
    for (let index = 0; index < bookUrls.length; index++) {
      const bookUrl = bookUrls[index];
      if (seen.indexOf(bookUrl) >= 0) {
        continue;
      }
      seen.push(bookUrl);
      const book = await this.books.getBookByUrl(this.context(), bookUrl);
      if (book !== undefined) {
        found.push(book);
      }
    }
    return found;
  }

  async getCacheableBooks(bookUrls: string[]): Promise<CacheableBook[]> {
    if (bookUrls.length === 0) {
      return [];
    }
    return await BookDao.getCacheableBooks(this.context(), bookUrls);
  }

  async getDeletableBooks(bookUrls: string[]): Promise<DeletableBook[]> {
    const books = await this.getBooks(bookUrls);
    const out: DeletableBook[] = [];
    for (let index = 0; index < books.length; index++) {
      const book = books[index];
      out.push({
        bookUrl: this.bookUrlOf(book),
        origin: book.origin !== undefined ? book.origin : '',
        isLocal: book.isLocal === true
      });
    }
    return out;
  }

  async getBookGroupAssignments(bookUrls: string[]): Promise<BookGroupAssignment[]> {
    const books = await this.getBooks(bookUrls);
    const out: BookGroupAssignment[] = [];
    for (let index = 0; index < books.length; index++) {
      const book = books[index];
      const names = book.groupNames !== undefined ? book.groupNames : [];
      out.push({
        bookUrl: this.bookUrlOf(book),
        group: this.bookGroups.maskFromNames(names)
      });
    }
    return out;
  }

  /**
   * 上游：按 bookUrl 建索引 → `book.group == assignment.group` 的丢掉 → 其余整行写回。
   *
   * 本地不整行写回，而是**读当前行、只改 group 列、写回整行**：
   * 领域 `Book` 与 `BookEntity` 形状不同，用领域对象反拼整行会把 `readConfig` 等列写坏。
   */
  async updateBookGroups(assignments: BookGroupAssignment[]): Promise<void> {
    if (assignments.length === 0) {
      return;
    }
    const targets: string[] = [];
    for (let index = 0; index < assignments.length; index++) {
      targets.push(assignments[index].bookUrl);
    }
    const books = await this.getBooks(targets);
    const rows: BookEntity[] = [];
    for (let index = 0; index < books.length; index++) {
      const book = books[index];
      const bookUrl = this.bookUrlOf(book);
      let nextGroup = -1;
      for (let cursor = 0; cursor < assignments.length; cursor++) {
        if (assignments[cursor].bookUrl === bookUrl) {
          nextGroup = assignments[cursor].group;
          break;
        }
      }
      if (nextGroup < 0) {
        continue;
      }
      const entity = await BookDao.getBook(this.context(), bookUrl);
      if (entity === undefined || entity.group === nextGroup) {
        continue;
      }
      entity.group = nextGroup;
      rows.push(entity);
    }
    if (rows.length > 0) {
      await BookDao.update(this.context(), rows);
    }
  }

  async removeGroupFromBooks(groupId: number): Promise<void> {
    await BookDao.removeGroup(this.context(), groupId);
  }

  async deleteBooks(bookUrls: string[]): Promise<void> {
    const books = await this.getBooks(bookUrls);
    if (books.length === 0) {
      return;
    }
    const rows: BookEntity[] = [];
    for (let index = 0; index < books.length; index++) {
      const entity = await BookDao.getBook(this.context(), this.bookUrlOf(books[index]));
      if (entity !== undefined) {
        rows.push(entity);
      }
    }
    if (rows.length > 0) {
      await BookDao.delete(this.context(), rows);
    }
  }

  async deleteChaptersByBook(bookUrl: string): Promise<void> {
    await BookChapterDao.delByBook(this.context(), bookUrl);
  }

  /** 上游 `Book.bookUrl`。本地 `Book` 的等价物是 `contentPath`（在线书）或 `id`。 */
  private bookUrlOf(book: Book): string {
    if (book.contentPath !== undefined && book.contentPath.length > 0) {
      return book.contentPath;
    }
    return book.id;
  }
}
