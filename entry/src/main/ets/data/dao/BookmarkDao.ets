/**
 * 上游 `data/dao/BookmarkDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { Bookmark } from '../entities/Bookmark';

export class BookmarkDao {
  /**
   * 上游 `@Query("select * from bookmarks order by bookName collate localized, bookAuthor collate localized, chapterIndex, chapterPos")`
   * `val all: List<Bookmark>`
   */
  static async all(context: Context): Promise<Bookmark[]> {
    const sql: string = 'select * from bookmarks order by bookName COLLATE LOCALES, bookAuthor COLLATE LOCALES, chapterIndex, chapterPos';
    const resultSet = await RdbQuery.query(context, sql);
    const list: Bookmark[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookmarkDao.readBookmark(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from bookmarks order by bookName collate localized, bookAuthor collate localized, chapterIndex, chapterPos")`
   * `fun flowAll(): Flow<List<Bookmark>>`
   */
  static async flowAll(context: Context): Promise<Bookmark[]> {
    const sql: string = 'select * from bookmarks order by bookName COLLATE LOCALES, bookAuthor COLLATE LOCALES, chapterIndex, chapterPos';
    const resultSet = await RdbQuery.query(context, sql);
    const list: Bookmark[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookmarkDao.readBookmark(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from bookmarks          where bookName = :bookName and bookAuthor = :bookAuthor          order by chapterIndex")`
   * `fun flowByBook(bookName: String, bookAuthor: String): Flow<List<Bookmark>>`
   */
  static async flowByBook(context: Context, bookName: string, bookAuthor: string): Promise<Bookmark[]> {
    const sql: string = 'select * from bookmarks \n        where bookName = ? and bookAuthor = ? \n        order by chapterIndex';
    const args: RdbValue[] = [bookName, bookAuthor];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: Bookmark[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookmarkDao.readBookmark(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM bookmarks          where bookName = :bookName and bookAuthor = :bookAuthor          and chapterName like '%'||:key||'%' or content like '%'||:key||'%'         order by chapterIndex")`
   * `fun flowSearch(bookName: String, bookAuthor: String, key: String): Flow<List<Bookmark>>`
   */
  static async flowSearch(context: Context, bookName: string, bookAuthor: string, key: string): Promise<Bookmark[]> {
    const sql: string = 'SELECT * FROM bookmarks \n        where bookName = ? and bookAuthor = ? \n        and chapterName like \'%\'||?||\'%\' or content like \'%\'||?||\'%\'\n        order by chapterIndex';
    const args: RdbValue[] = [bookName, bookAuthor, key, key];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: Bookmark[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookmarkDao.readBookmark(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from bookmarks          where bookName = :bookName and bookAuthor = :bookAuthor          order by chapterIndex")`
   * `fun getByBook(bookName: String, bookAuthor: String): List<Bookmark>`
   */
  static async getByBook(context: Context, bookName: string, bookAuthor: string): Promise<Bookmark[]> {
    const sql: string = 'select * from bookmarks \n        where bookName = ? and bookAuthor = ? \n        order by chapterIndex';
    const args: RdbValue[] = [bookName, bookAuthor];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: Bookmark[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookmarkDao.readBookmark(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM bookmarks          where bookName = :bookName and bookAuthor = :bookAuthor          and chapterName like '%'||:key||'%' or content like '%'||:key||'%'         order by chapterIndex")`
   * `fun search(bookName: String, bookAuthor: String, key: String): List<Bookmark>`
   */
  static async search(context: Context, bookName: string, bookAuthor: string, key: string): Promise<Bookmark[]> {
    const sql: string = 'SELECT * FROM bookmarks \n        where bookName = ? and bookAuthor = ? \n        and chapterName like \'%\'||?||\'%\' or content like \'%\'||?||\'%\'\n        order by chapterIndex';
    const args: RdbValue[] = [bookName, bookAuthor, key, key];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: Bookmark[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookmarkDao.readBookmark(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM bookmarks          WHERE (bookName LIKE '%'||:query||'%'             OR bookText LIKE '%'||:query||'%'             OR chapterName LIKE '%'||:query||'%'             OR content LIKE '%'||:query||'%')         ORDER BY bookName COLLATE LOCALIZED, bookAuthor COLLATE LOCALIZED, chapterIndex, chapterPos")`
   * `fun flowSearchAll(query: String): Flow<List<Bookmark>>`
   */
  static async flowSearchAll(context: Context, query: string): Promise<Bookmark[]> {
    const sql: string = 'SELECT * FROM bookmarks \n        WHERE (bookName LIKE \'%\'||?||\'%\' \n           OR bookText LIKE \'%\'||?||\'%\' \n           OR chapterName LIKE \'%\'||?||\'%\' \n           OR content LIKE \'%\'||?||\'%\')\n        ORDER BY bookName COLLATE LOCALES, bookAuthor COLLATE LOCALES, chapterIndex, chapterPos';
    const args: RdbValue[] = [query, query, query, query];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: Bookmark[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookmarkDao.readBookmark(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from bookmarks         where bookName = :bookName and bookAuthor = :bookAuthor         and chapterIndex = :chapterIndex         and chapterPos >= :startPos and chapterPos < :endPos")`
   * `fun getByChapterRange( bookName: String, bookAuthor: String, chapterIndex: Int, startPos: Int, endPos: Int, ): List<Bookmark>`
   */
  static async getByChapterRange(context: Context, bookName: string, bookAuthor: string, chapterIndex: number, startPos: number, endPos: number): Promise<Bookmark[]> {
    const sql: string = 'select * from bookmarks\n        where bookName = ? and bookAuthor = ?\n        and chapterIndex = ?\n        and chapterPos >= ? and chapterPos < ?';
    const args: RdbValue[] = [bookName, bookAuthor, chapterIndex, startPos, endPos];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: Bookmark[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookmarkDao.readBookmark(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insert(vararg bookmark: Bookmark)`
   */
  static async insert(context: Context, bookmark: Bookmark[]): Promise<void> {
    const sql: string = 'insert or replace into `bookmarks` (`time`, `bookName`, `bookAuthor`, `bookUrl`, `chapterIndex`, `chapterPos`, `chapterName`, `bookText`, `content`) values (?, ?, ?, ?, ?, ?, ?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of bookmark) {
        const args: RdbValue[] = [
          item.time,
          item.bookName,
          item.bookAuthor,
          item.bookUrl,
          item.chapterIndex,
          item.chapterPos,
          item.chapterName,
          item.bookText,
          item.content,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Update fun update(bookmark: Bookmark)`
   */
  static async update(context: Context, bookmark: Bookmark): Promise<void> {
    const sql: string = 'update `bookmarks` set `bookName` = ?, `bookAuthor` = ?, `bookUrl` = ?, `chapterIndex` = ?, `chapterPos` = ?, `chapterName` = ?, `bookText` = ?, `content` = ? where `time` = ?';
    const args: RdbValue[] = [
      bookmark.bookName,
      bookmark.bookAuthor,
      bookmark.bookUrl,
      bookmark.chapterIndex,
      bookmark.chapterPos,
      bookmark.chapterName,
      bookmark.bookText,
      bookmark.content,
      bookmark.time,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Delete fun delete(vararg bookmark: Bookmark)`
   */
  static async delete(context: Context, bookmark: Bookmark[]): Promise<void> {
    const sql: string = 'delete from `bookmarks` where `time` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of bookmark) {
        const args: RdbValue[] = [item.time];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 本地扩展（上游 `BookmarkDao` 没有）：清空整表。
   *
   * 上游的「整表替换」是在 ViewModel 里调 `deleteAll` 之类的派生方法，
   * 本地仓储的 save / restore / import 路径统一走「先清空再逐条写」，
   * 需要一条明确的清空语句（而不是在仓储里裸写 SQL）。
   */
  static async deleteAll(context: Context): Promise<void> {
    const sql: string = 'delete from `bookmarks`';
    await RdbQuery.execute(context, sql);
  }

  private static readBookmark(resultSet: relationalStore.ResultSet): Bookmark {
    return {
      time: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'time')),
      bookName: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookName')),
      bookAuthor: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookAuthor')),
      bookUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookUrl')),
      chapterIndex: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'chapterIndex')),
      chapterPos: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'chapterPos')),
      chapterName: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'chapterName')),
      bookText: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookText')),
      content: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'content')),
    };
  }
}
