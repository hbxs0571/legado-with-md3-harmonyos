/**
 * 上游 `data/dao/BookMarkingDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { BookMarking } from '../entities/BookMarking';

export class BookMarkingDao {
  /**
   * 上游 `@Query("select * from book_marks         order by bookName collate localized, bookAuthor collate localized, chapterIndex, createdAt")`
   * `val all: List<BookMarking>`
   */
  static async all(context: Context): Promise<BookMarking[]> {
    const sql: string = 'select * from book_marks\n        order by bookName COLLATE LOCALES, bookAuthor COLLATE LOCALES, chapterIndex, createdAt';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookMarking[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookMarkingDao.readBookMarking(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_marks         order by bookName collate localized, bookAuthor collate localized, chapterIndex, createdAt")`
   * `fun flowAll(): Flow<List<BookMarking>>`
   */
  static async flowAll(context: Context): Promise<BookMarking[]> {
    const sql: string = 'select * from book_marks\n        order by bookName COLLATE LOCALES, bookAuthor COLLATE LOCALES, chapterIndex, createdAt';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookMarking[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookMarkingDao.readBookMarking(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_marks         where bookUrl = :bookUrl           and (:chapterIndex is null or chapterIndex is null or chapterIndex = :chapterIndex)         order by createdAt")`
   * `fun getForChapterSync(bookUrl: String, chapterIndex: Int?): List<BookMarking>`
   */
  static async getForChapterSync(context: Context, bookUrl: string, chapterIndex: number | undefined): Promise<BookMarking[]> {
    const sql: string = 'select * from book_marks\n        where bookUrl = ?\n          and (? is null or chapterIndex is null or chapterIndex = ?)\n        order by createdAt';
    const args: RdbValue[] = [bookUrl, chapterIndex ?? null, chapterIndex ?? null];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookMarking[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookMarkingDao.readBookMarking(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_marks         where bookName = :bookName and bookAuthor = :bookAuthor           and (:chapterIndex is null or chapterIndex is null or chapterIndex = :chapterIndex)         order by createdAt")`
   * `suspend fun getByBook( bookName: String, bookAuthor: String, chapterIndex: Int? ): List<BookMarking>`
   */
  static async getByBook(context: Context, bookName: string, bookAuthor: string, chapterIndex: number | undefined): Promise<BookMarking[]> {
    const sql: string = 'select * from book_marks\n        where bookName = ? and bookAuthor = ?\n          and (? is null or chapterIndex is null or chapterIndex = ?)\n        order by createdAt';
    const args: RdbValue[] = [bookName, bookAuthor, chapterIndex ?? null, chapterIndex ?? null];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookMarking[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookMarkingDao.readBookMarking(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_marks         where bookName = :bookName and bookAuthor = :bookAuthor         order by chapterIndex, createdAt")`
   * `fun flowByBook(bookName: String, bookAuthor: String): Flow<List<BookMarking>>`
   */
  static async flowByBook(context: Context, bookName: string, bookAuthor: string): Promise<BookMarking[]> {
    const sql: string = 'select * from book_marks\n        where bookName = ? and bookAuthor = ?\n        order by chapterIndex, createdAt';
    const args: RdbValue[] = [bookName, bookAuthor];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookMarking[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookMarkingDao.readBookMarking(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_marks where id = :id")`
   * `suspend fun getById(id: String): BookMarking?`
   */
  static async getById(context: Context, id: string): Promise<BookMarking | undefined> {
    const sql: string = 'select * from book_marks where id = ?';
    const args: RdbValue[] = [id];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return BookMarkingDao.readBookMarking(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("update book_marks set enabled = :enabled, updatedAt = :updatedAt where id = :id")`
   * `suspend fun setEnabled( id: String, enabled: Boolean, updatedAt: Long = System.currentTimeMillis() )`
   */
  static async setEnabled(context: Context, id: string, enabled: boolean, updatedAt: number): Promise<void> {
    const sql: string = 'update book_marks set enabled = ?, updatedAt = ? where id = ?';
    const args: RdbValue[] = [enabled, updatedAt, id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("delete from book_marks where id = :id")`
   * `suspend fun delete(id: String)`
   */
  static async delete(context: Context, id: string): Promise<void> {
    const sql: string = 'delete from book_marks where id = ?';
    const args: RdbValue[] = [id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insert(vararg bookMarkings: BookMarking)`
   */
  static async insert(context: Context, bookMarkings: BookMarking[]): Promise<void> {
    const sql: string = 'insert or replace into `book_marks` (`id`, `bookUrl`, `bookName`, `bookAuthor`, `chapterIndex`, `anchorJson`, `styleJson`, `note`, `chapterName`, `enabled`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of bookMarkings) {
        const args: RdbValue[] = [
          item.id,
          item.bookUrl,
          item.bookName,
          item.bookAuthor,
          item.chapterIndex ?? null,
          item.anchorJson,
          item.styleJson ?? null,
          item.note,
          item.chapterName,
          item.enabled,
          item.createdAt,
          item.updatedAt,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun upsert(bookMarking: BookMarking)`
   */
  static async upsert(context: Context, bookMarking: BookMarking): Promise<void> {
    const sql: string = 'insert or replace into `book_marks` (`id`, `bookUrl`, `bookName`, `bookAuthor`, `chapterIndex`, `anchorJson`, `styleJson`, `note`, `chapterName`, `enabled`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      bookMarking.id,
      bookMarking.bookUrl,
      bookMarking.bookName,
      bookMarking.bookAuthor,
      bookMarking.chapterIndex ?? null,
      bookMarking.anchorJson,
      bookMarking.styleJson ?? null,
      bookMarking.note,
      bookMarking.chapterName,
      bookMarking.enabled,
      bookMarking.createdAt,
      bookMarking.updatedAt,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 本地扩展（上游 `BookMarkingDao` 没有）：清空整表。
   *
   * 上游的「整表替换」是在 ViewModel 里调 `deleteAll` 之类的派生方法，
   * 本地仓储的 save / restore / import 路径统一走「先清空再逐条写」，
   * 需要一条明确的清空语句（而不是在仓储里裸写 SQL）。
   */
  static async deleteAll(context: Context): Promise<void> {
    const sql: string = 'delete from `book_marks`';
    await RdbQuery.execute(context, sql);
  }

  private static readBookMarking(resultSet: relationalStore.ResultSet): BookMarking {
    return {
      id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id')),
      bookUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookUrl')),
      bookName: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookName')),
      bookAuthor: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookAuthor')),
      chapterIndex: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'chapterIndex')) ?? null,
      anchorJson: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'anchorJson')),
      styleJson: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'styleJson')) ?? null,
      note: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'note')),
      chapterName: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'chapterName')),
      enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled')),
      createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt')),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt')),
    };
  }
}
