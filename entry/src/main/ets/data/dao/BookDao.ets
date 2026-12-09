/**
 * 上游 `data/dao/BookDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { BookEntity } from '../entities/BookEntity';
import { BookShelfItem } from '../entities/BookShelfItem';
import { CacheableBook } from '../entities/CacheableBook';
import { GroupBookCount } from '../entities/GroupBookCount';
import { PrivateBookFacts } from '../entities/PrivateBookFacts';
import { ShelfBookSummary } from '../entities/ShelfBookSummary';
import { BookSource } from '../../model/BookSource';

export class BookDao {
  /**
   * 上游 `@Query("UPDATE books SET disableReadRecord = :disabled WHERE bookUrl = :bookUrl")`
   * `fun setReadRecordDisabled(bookUrl: String, disabled: Boolean)`
   */
  static async setReadRecordDisabled(context: Context, bookUrl: string, disabled: boolean): Promise<void> {
    const sql: string = 'UPDATE books SET disableReadRecord = ? WHERE bookUrl = ?';
    const args: RdbValue[] = [disabled, bookUrl];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("select * from books where type & ${BookType.text} > 0         and type & ${BookType.local} = 0         and ($PUBLIC_GROUP_MASK & `group`) = 0         and $PUBLIC_BOOK_FILTER         and (select show from book_groups where groupId = ${BookGroup.IdNetNone}) != 1")`
   * `fun flowRoot(): Flow<List<Book>>`
   */
  static async flowRoot(context: Context): Promise<BookEntity[]> {
    const sql: string = 'select * from books where type & 8 > 0\n        and type & 256 = 0\n        and ((SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 0) & `group`) = 0\n        and (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)\n        and (select show from book_groups where groupId = -4) != 1';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookEntity[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookEntity(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT              bookUrl,             name,             author,             origin,             originName,             coverUrl,             customCoverUrl,             durChapterTitle,             durChapterTime,             durChapterPos,             latestChapterTitle,             latestChapterTime,             lastCheckCount,             totalChapterNum,             durChapterIndex,             type,             `group`,             `order`,             canUpdate,             ifnull(customIntro, ifnull(listIntro, intro)) as intro,             kind,             customTag,             wordCount         FROM books          where type & ${BookType.text} > 0         and type & ${BookType.local} = 0         and ($PUBLIC_GROUP_MASK & `group`) = 0         and $PUBLIC_BOOK_FILTER         and (select show from book_groups where groupId = ${BookGroup.IdNetNone}) != 1")`
   * `fun flowBookShelfRoot(): Flow<List<BookShelfItem>>`
   */
  static async flowBookShelfRoot(context: Context): Promise<BookShelfItem[]> {
    const sql: string = 'SELECT \n            bookUrl,\n            name,\n            author,\n            origin,\n            originName,\n            coverUrl,\n            customCoverUrl,\n            durChapterTitle,\n            durChapterTime,\n            durChapterPos,\n            latestChapterTitle,\n            latestChapterTime,\n            lastCheckCount,\n            totalChapterNum,\n            durChapterIndex,\n            type,\n            `group`,\n            `order`,\n            canUpdate,\n            ifnull(customIntro, ifnull(listIntro, intro)) as intro,\n            kind,\n            customTag,\n            wordCount\n        FROM books \n        where type & 8 > 0\n        and type & 256 = 0\n        and ((SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 0) & `group`) = 0\n        and (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)\n        and (select show from book_groups where groupId = -4) != 1';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookShelfItem[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookShelfItem(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM books order by durChapterTime desc")`
   * `fun flowAll(): Flow<List<Book>>`
   */
  static async flowAll(context: Context): Promise<BookEntity[]> {
    const sql: string = 'SELECT * FROM books order by durChapterTime desc';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookEntity[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookEntity(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM books")`
   * `suspend fun getAll(): List<Book>`
   */
  static async getAll(context: Context): Promise<BookEntity[]> {
    const sql: string = 'SELECT * FROM books';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookEntity[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookEntity(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT          bookUrl,         name,         author,         origin,         originName,         coverUrl,         customCoverUrl,         durChapterTitle,         durChapterTime,         durChapterPos,         latestChapterTitle,         latestChapterTime,         lastCheckCount,         totalChapterNum,         durChapterIndex,         type,         `group`,         `order`,         canUpdate,         ifnull(customIntro, ifnull(listIntro, intro)) as intro,         kind,         customTag,         wordCount     FROM books     WHERE $PUBLIC_BOOK_FILTER     ORDER BY durChapterTime DESC")`
   * `fun flowBookShelf(): Flow<List<BookShelfItem>>`
   */
  static async flowBookShelf(context: Context): Promise<BookShelfItem[]> {
    const sql: string = 'SELECT \n        bookUrl,\n        name,\n        author,\n        origin,\n        originName,\n        coverUrl,\n        customCoverUrl,\n        durChapterTitle,\n        durChapterTime,\n        durChapterPos,\n        latestChapterTitle,\n        latestChapterTime,\n        lastCheckCount,\n        totalChapterNum,\n        durChapterIndex,\n        type,\n        `group`,\n        `order`,\n        canUpdate,\n        ifnull(customIntro, ifnull(listIntro, intro)) as intro,\n        kind,\n        customTag,\n        wordCount\n    FROM books\n    WHERE (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)\n    ORDER BY durChapterTime DESC';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookShelfItem[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookShelfItem(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM books WHERE type & ${BookType.audio} > 0")`
   * `fun flowAudio(): Flow<List<Book>>`
   */
  static async flowAudio(context: Context): Promise<BookEntity[]> {
    const sql: string = 'SELECT * FROM books WHERE type & 32 > 0';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookEntity[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookEntity(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT              bookUrl,             name,             author,             origin,             originName,             coverUrl,             customCoverUrl,             durChapterTitle,             durChapterTime,             durChapterPos,             latestChapterTitle,             latestChapterTime,             lastCheckCount,             totalChapterNum,             durChapterIndex,             type,             `group`,             `order`,             canUpdate,             ifnull(customIntro, ifnull(listIntro, intro)) as intro,             kind,             customTag,             wordCount         FROM books         WHERE type & ${BookType.audio} > 0         AND $PUBLIC_BOOK_FILTER")`
   * `fun flowBookShelfAudio(): Flow<List<BookShelfItem>>`
   */
  static async flowBookShelfAudio(context: Context): Promise<BookShelfItem[]> {
    const sql: string = 'SELECT \n            bookUrl,\n            name,\n            author,\n            origin,\n            originName,\n            coverUrl,\n            customCoverUrl,\n            durChapterTitle,\n            durChapterTime,\n            durChapterPos,\n            latestChapterTitle,\n            latestChapterTime,\n            lastCheckCount,\n            totalChapterNum,\n            durChapterIndex,\n            type,\n            `group`,\n            `order`,\n            canUpdate,\n            ifnull(customIntro, ifnull(listIntro, intro)) as intro,\n            kind,\n            customTag,\n            wordCount\n        FROM books\n        WHERE type & 32 > 0\n        AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookShelfItem[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookShelfItem(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM books WHERE type & ${BookType.local} > 0")`
   * `fun flowLocal(): Flow<List<Book>>`
   */
  static async flowLocal(context: Context): Promise<BookEntity[]> {
    const sql: string = 'SELECT * FROM books WHERE type & 256 > 0';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookEntity[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookEntity(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT              bookUrl,             name,             author,             origin,             originName,             coverUrl,             customCoverUrl,             durChapterTitle,             durChapterTime,             durChapterPos,             latestChapterTitle,             latestChapterTime,             lastCheckCount,             totalChapterNum,             durChapterIndex,             type,             `group`,             `order`,             canUpdate,             ifnull(customIntro, ifnull(listIntro, intro)) as intro,             kind,             customTag,             wordCount         FROM books          WHERE type & ${BookType.local} > 0         AND $PUBLIC_BOOK_FILTER")`
   * `fun flowBookShelfLocal(): Flow<List<BookShelfItem>>`
   */
  static async flowBookShelfLocal(context: Context): Promise<BookShelfItem[]> {
    const sql: string = 'SELECT \n            bookUrl,\n            name,\n            author,\n            origin,\n            originName,\n            coverUrl,\n            customCoverUrl,\n            durChapterTitle,\n            durChapterTime,\n            durChapterPos,\n            latestChapterTitle,\n            latestChapterTime,\n            lastCheckCount,\n            totalChapterNum,\n            durChapterIndex,\n            type,\n            `group`,\n            `order`,\n            canUpdate,\n            ifnull(customIntro, ifnull(listIntro, intro)) as intro,\n            kind,\n            customTag,\n            wordCount\n        FROM books \n        WHERE type & 256 > 0\n        AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookShelfItem[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookShelfItem(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from books where type & ${BookType.audio} = 0 and type & ${BookType.local} = 0         and ((SELECT sum(groupId) FROM book_groups where groupId > 0) & `group`) = 0")`
   * `fun flowNetNoGroup(): Flow<List<Book>>`
   */
  static async flowNetNoGroup(context: Context): Promise<BookEntity[]> {
    const sql: string = 'select * from books where type & 32 = 0 and type & 256 = 0\n        and ((SELECT sum(groupId) FROM book_groups where groupId > 0) & `group`) = 0';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookEntity[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookEntity(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT              bookUrl,             name,             author,             origin,             originName,             coverUrl,             customCoverUrl,             durChapterTitle,             durChapterTime,             durChapterPos,             latestChapterTitle,             latestChapterTime,             lastCheckCount,             totalChapterNum,             durChapterIndex,             type,             `group`,             `order`,             canUpdate,             ifnull(customIntro, ifnull(listIntro, intro)) as intro,             kind,             customTag,             wordCount         FROM books          where type & ${BookType.audio} = 0 and type & ${BookType.local} = 0         and ($PUBLIC_GROUP_MASK & `group`) = 0         and $PUBLIC_BOOK_FILTER")`
   * `fun flowBookShelfNetNoGroup(): Flow<List<BookShelfItem>>`
   */
  static async flowBookShelfNetNoGroup(context: Context): Promise<BookShelfItem[]> {
    const sql: string = 'SELECT \n            bookUrl,\n            name,\n            author,\n            origin,\n            originName,\n            coverUrl,\n            customCoverUrl,\n            durChapterTitle,\n            durChapterTime,\n            durChapterPos,\n            latestChapterTitle,\n            latestChapterTime,\n            lastCheckCount,\n            totalChapterNum,\n            durChapterIndex,\n            type,\n            `group`,\n            `order`,\n            canUpdate,\n            ifnull(customIntro, ifnull(listIntro, intro)) as intro,\n            kind,\n            customTag,\n            wordCount\n        FROM books \n        where type & 32 = 0 and type & 256 = 0\n        and ((SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 0) & `group`) = 0\n        and (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookShelfItem[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookShelfItem(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from books where type & ${BookType.local} > 0         and ((SELECT sum(groupId) FROM book_groups where groupId > 0) & `group`) = 0")`
   * `fun flowLocalNoGroup(): Flow<List<Book>>`
   */
  static async flowLocalNoGroup(context: Context): Promise<BookEntity[]> {
    const sql: string = 'select * from books where type & 256 > 0\n        and ((SELECT sum(groupId) FROM book_groups where groupId > 0) & `group`) = 0';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookEntity[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookEntity(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT              bookUrl,             name,             author,             origin,             originName,             coverUrl,             customCoverUrl,             durChapterTitle,             durChapterTime,             durChapterPos,             latestChapterTitle,             latestChapterTime,             lastCheckCount,             totalChapterNum,             durChapterIndex,             type,             `group`,             `order`,             canUpdate,             ifnull(customIntro, ifnull(listIntro, intro)) as intro,             kind,             customTag,             wordCount         FROM books          where type & ${BookType.local} > 0         and ($PUBLIC_GROUP_MASK & `group`) = 0         and $PUBLIC_BOOK_FILTER")`
   * `fun flowBookShelfLocalNoGroup(): Flow<List<BookShelfItem>>`
   */
  static async flowBookShelfLocalNoGroup(context: Context): Promise<BookShelfItem[]> {
    const sql: string = 'SELECT \n            bookUrl,\n            name,\n            author,\n            origin,\n            originName,\n            coverUrl,\n            customCoverUrl,\n            durChapterTitle,\n            durChapterTime,\n            durChapterPos,\n            latestChapterTitle,\n            latestChapterTime,\n            lastCheckCount,\n            totalChapterNum,\n            durChapterIndex,\n            type,\n            `group`,\n            `order`,\n            canUpdate,\n            ifnull(customIntro, ifnull(listIntro, intro)) as intro,\n            kind,\n            customTag,\n            wordCount\n        FROM books \n        where type & 256 > 0\n        and ((SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 0) & `group`) = 0\n        and (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookShelfItem[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookShelfItem(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM books WHERE (`group` & :group) > 0")`
   * `fun flowByUserGroup(group: Long): Flow<List<Book>>`
   */
  static async flowByUserGroup(context: Context, group: number): Promise<BookEntity[]> {
    const sql: string = 'SELECT * FROM books WHERE (`group` & ?) > 0';
    const args: RdbValue[] = [group];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookEntity[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookEntity(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT              bookUrl,             name,             author,             origin,             originName,             coverUrl,             customCoverUrl,             durChapterTitle,             durChapterTime,             durChapterPos,             latestChapterTitle,             latestChapterTime,             lastCheckCount,             totalChapterNum,             durChapterIndex,             type,             `group`,             `order`,             canUpdate,             ifnull(customIntro, ifnull(listIntro, intro)) as intro,             kind,             customTag,             wordCount         FROM books          WHERE (`group` & :group) > 0         AND ((SELECT isPrivate FROM book_groups WHERE groupId = :group) = 1 OR $PUBLIC_BOOK_FILTER)")`
   * `fun flowBookShelfByUserGroup(group: Long): Flow<List<BookShelfItem>>`
   */
  static async flowBookShelfByUserGroup(context: Context, group: number): Promise<BookShelfItem[]> {
    const sql: string = 'SELECT \n            bookUrl,\n            name,\n            author,\n            origin,\n            originName,\n            coverUrl,\n            customCoverUrl,\n            durChapterTitle,\n            durChapterTime,\n            durChapterPos,\n            latestChapterTitle,\n            latestChapterTime,\n            lastCheckCount,\n            totalChapterNum,\n            durChapterIndex,\n            type,\n            `group`,\n            `order`,\n            canUpdate,\n            ifnull(customIntro, ifnull(listIntro, intro)) as intro,\n            kind,\n            customTag,\n            wordCount\n        FROM books \n        WHERE (`group` & ?) > 0\n        AND ((SELECT isPrivate FROM book_groups WHERE groupId = ?) = 1 OR (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0))';
    const args: RdbValue[] = [group, group];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookShelfItem[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookShelfItem(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM books WHERE name like '%'||:key||'%' or author like '%'||:key||'%' or originName like '%'||:key||'%'")`
   * `fun flowSearch(key: String): Flow<List<Book>>`
   */
  static async flowSearch(context: Context, key: string): Promise<BookEntity[]> {
    const sql: string = 'SELECT * FROM books WHERE name like \'%\'||?||\'%\' or author like \'%\'||?||\'%\' or originName like \'%\'||?||\'%\'';
    const args: RdbValue[] = [key, key, key];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookEntity[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookEntity(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT              bookUrl,             name,             author,             origin,             originName,             coverUrl,             customCoverUrl,             durChapterTitle,             durChapterTime,             durChapterPos,             latestChapterTitle,             latestChapterTime,             lastCheckCount,             totalChapterNum,             durChapterIndex,             type,             `group`,             `order`,             canUpdate,             ifnull(customIntro, ifnull(listIntro, intro)) as intro,             kind,             customTag,             wordCount         FROM books          WHERE (name like '%'||:key||'%' or author like '%'||:key||'%' or originName like '%'||:key||'%'             or kind like '%'||:key||'%' or customTag like '%'||:key||'%')         AND $PUBLIC_BOOK_FILTER")`
   * `fun flowBookShelfSearch(key: String): Flow<List<BookShelfItem>>`
   */
  static async flowBookShelfSearch(context: Context, key: string): Promise<BookShelfItem[]> {
    const sql: string = 'SELECT \n            bookUrl,\n            name,\n            author,\n            origin,\n            originName,\n            coverUrl,\n            customCoverUrl,\n            durChapterTitle,\n            durChapterTime,\n            durChapterPos,\n            latestChapterTitle,\n            latestChapterTime,\n            lastCheckCount,\n            totalChapterNum,\n            durChapterIndex,\n            type,\n            `group`,\n            `order`,\n            canUpdate,\n            ifnull(customIntro, ifnull(listIntro, intro)) as intro,\n            kind,\n            customTag,\n            wordCount\n        FROM books \n        WHERE (name like \'%\'||?||\'%\' or author like \'%\'||?||\'%\' or originName like \'%\'||?||\'%\'\n            or kind like \'%\'||?||\'%\' or customTag like \'%\'||?||\'%\')\n        AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)';
    const args: RdbValue[] = [key, key, key, key, key];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookShelfItem[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookShelfItem(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM books where type & ${BookType.updateError} > 0 order by durChapterTime desc")`
   * `fun flowUpdateError(): Flow<List<Book>>`
   */
  static async flowUpdateError(context: Context): Promise<BookEntity[]> {
    const sql: string = 'SELECT * FROM books where type & 16 > 0 order by durChapterTime desc';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookEntity[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookEntity(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT              bookUrl,             name,             author,             origin,             originName,             coverUrl,             customCoverUrl,             durChapterTitle,             durChapterTime,             durChapterPos,             latestChapterTitle,             latestChapterTime,             lastCheckCount,             totalChapterNum,             durChapterIndex,             type,             `group`,             `order`,             canUpdate,             ifnull(customIntro, ifnull(listIntro, intro)) as intro,             kind,             customTag,             wordCount         FROM books          where type & ${BookType.updateError} > 0          and $PUBLIC_BOOK_FILTER         order by durChapterTime desc")`
   * `fun flowBookShelfUpdateError(): Flow<List<BookShelfItem>>`
   */
  static async flowBookShelfUpdateError(context: Context): Promise<BookShelfItem[]> {
    const sql: string = 'SELECT \n            bookUrl,\n            name,\n            author,\n            origin,\n            originName,\n            coverUrl,\n            customCoverUrl,\n            durChapterTitle,\n            durChapterTime,\n            durChapterPos,\n            latestChapterTitle,\n            latestChapterTime,\n            lastCheckCount,\n            totalChapterNum,\n            durChapterIndex,\n            type,\n            `group`,\n            `order`,\n            canUpdate,\n            ifnull(customIntro, ifnull(listIntro, intro)) as intro,\n            kind,\n            customTag,\n            wordCount\n        FROM books \n        where type & 16 > 0 \n        and (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)\n        order by durChapterTime desc';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookShelfItem[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookShelfItem(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM books WHERE durChapterIndex = 0 AND durChapterPos = 0")`
   * `fun flowUnread(): Flow<List<Book>>`
   */
  static async flowUnread(context: Context): Promise<BookEntity[]> {
    const sql: string = 'SELECT * FROM books WHERE durChapterIndex = 0 AND durChapterPos = 0';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookEntity[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookEntity(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT              bookUrl,             name,             author,             origin,             originName,             coverUrl,             customCoverUrl,             durChapterTitle,             durChapterTime,             durChapterPos,             latestChapterTitle,             latestChapterTime,             lastCheckCount,             totalChapterNum,             durChapterIndex,             type,             `group`,             `order`,             canUpdate,             ifnull(customIntro, ifnull(listIntro, intro)) as intro,             kind,             customTag,             wordCount         FROM books          WHERE durChapterIndex = 0 AND durChapterPos = 0         AND $PUBLIC_BOOK_FILTER")`
   * `fun flowBookShelfUnread(): Flow<List<BookShelfItem>>`
   */
  static async flowBookShelfUnread(context: Context): Promise<BookShelfItem[]> {
    const sql: string = 'SELECT \n            bookUrl,\n            name,\n            author,\n            origin,\n            originName,\n            coverUrl,\n            customCoverUrl,\n            durChapterTitle,\n            durChapterTime,\n            durChapterPos,\n            latestChapterTitle,\n            latestChapterTime,\n            lastCheckCount,\n            totalChapterNum,\n            durChapterIndex,\n            type,\n            `group`,\n            `order`,\n            canUpdate,\n            ifnull(customIntro, ifnull(listIntro, intro)) as intro,\n            kind,\n            customTag,\n            wordCount\n        FROM books \n        WHERE durChapterIndex = 0 AND durChapterPos = 0\n        AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookShelfItem[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookShelfItem(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM books WHERE totalChapterNum > 0 AND durChapterIndex >= totalChapterNum - 1")`
   * `fun flowReadFinished(): Flow<List<Book>>`
   */
  static async flowReadFinished(context: Context): Promise<BookEntity[]> {
    const sql: string = 'SELECT * FROM books WHERE totalChapterNum > 0 AND durChapterIndex >= totalChapterNum - 1';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookEntity[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookEntity(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT              bookUrl,             name,             author,             origin,             originName,             coverUrl,             customCoverUrl,             durChapterTitle,             durChapterTime,             durChapterPos,             latestChapterTitle,             latestChapterTime,             lastCheckCount,             totalChapterNum,             durChapterIndex,             type,             `group`,             `order`,             canUpdate,             ifnull(customIntro, ifnull(listIntro, intro)) as intro,             kind,             customTag,             wordCount         FROM books          WHERE totalChapterNum > 0 AND durChapterIndex >= totalChapterNum - 1         AND $PUBLIC_BOOK_FILTER")`
   * `fun flowBookShelfReadFinished(): Flow<List<BookShelfItem>>`
   */
  static async flowBookShelfReadFinished(context: Context): Promise<BookShelfItem[]> {
    const sql: string = 'SELECT \n            bookUrl,\n            name,\n            author,\n            origin,\n            originName,\n            coverUrl,\n            customCoverUrl,\n            durChapterTitle,\n            durChapterTime,\n            durChapterPos,\n            latestChapterTitle,\n            latestChapterTime,\n            lastCheckCount,\n            totalChapterNum,\n            durChapterIndex,\n            type,\n            `group`,\n            `order`,\n            canUpdate,\n            ifnull(customIntro, ifnull(listIntro, intro)) as intro,\n            kind,\n            customTag,\n            wordCount\n        FROM books \n        WHERE totalChapterNum > 0 AND durChapterIndex >= totalChapterNum - 1\n        AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookShelfItem[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookShelfItem(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM books WHERE totalChapterNum > 0 AND durChapterIndex >= totalChapterNum - 1 AND canUpdate = 1")`
   * `fun flowReadFinishedUpdate(): Flow<List<Book>>`
   */
  static async flowReadFinishedUpdate(context: Context): Promise<BookEntity[]> {
    const sql: string = 'SELECT * FROM books WHERE totalChapterNum > 0 AND durChapterIndex >= totalChapterNum - 1 AND canUpdate = 1';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookEntity[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookEntity(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT              bookUrl,             name,             author,             origin,             originName,             coverUrl,             customCoverUrl,             durChapterTitle,             durChapterTime,             durChapterPos,             latestChapterTitle,             latestChapterTime,             lastCheckCount,             totalChapterNum,             durChapterIndex,             type,             `group`,             `order`,             canUpdate,             ifnull(customIntro, ifnull(listIntro, intro)) as intro,             kind,             customTag,             wordCount         FROM books          WHERE totalChapterNum > 0 AND durChapterIndex >= totalChapterNum - 1 AND canUpdate = 1         AND $PUBLIC_BOOK_FILTER")`
   * `fun flowBookShelfReadFinishedUpdate(): Flow<List<BookShelfItem>>`
   */
  static async flowBookShelfReadFinishedUpdate(context: Context): Promise<BookShelfItem[]> {
    const sql: string = 'SELECT \n            bookUrl,\n            name,\n            author,\n            origin,\n            originName,\n            coverUrl,\n            customCoverUrl,\n            durChapterTitle,\n            durChapterTime,\n            durChapterPos,\n            latestChapterTitle,\n            latestChapterTime,\n            lastCheckCount,\n            totalChapterNum,\n            durChapterIndex,\n            type,\n            `group`,\n            `order`,\n            canUpdate,\n            ifnull(customIntro, ifnull(listIntro, intro)) as intro,\n            kind,\n            customTag,\n            wordCount\n        FROM books \n        WHERE totalChapterNum > 0 AND durChapterIndex >= totalChapterNum - 1 AND canUpdate = 1\n        AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookShelfItem[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookShelfItem(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM books WHERE totalChapterNum > 0 AND durChapterIndex >= totalChapterNum - 1 AND canUpdate = 0")`
   * `fun flowReadFinishedComplete(): Flow<List<Book>>`
   */
  static async flowReadFinishedComplete(context: Context): Promise<BookEntity[]> {
    const sql: string = 'SELECT * FROM books WHERE totalChapterNum > 0 AND durChapterIndex >= totalChapterNum - 1 AND canUpdate = 0';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookEntity[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookEntity(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT              bookUrl,             name,             author,             origin,             originName,             coverUrl,             customCoverUrl,             durChapterTitle,             durChapterTime,             durChapterPos,             latestChapterTitle,             latestChapterTime,             lastCheckCount,             totalChapterNum,             durChapterIndex,             type,             `group`,             `order`,             canUpdate,             ifnull(customIntro, ifnull(listIntro, intro)) as intro,             kind,             customTag,             wordCount         FROM books          WHERE totalChapterNum > 0 AND durChapterIndex >= totalChapterNum - 1 AND canUpdate = 0         AND $PUBLIC_BOOK_FILTER")`
   * `fun flowBookShelfReadFinishedComplete(): Flow<List<BookShelfItem>>`
   */
  static async flowBookShelfReadFinishedComplete(context: Context): Promise<BookShelfItem[]> {
    const sql: string = 'SELECT \n            bookUrl,\n            name,\n            author,\n            origin,\n            originName,\n            coverUrl,\n            customCoverUrl,\n            durChapterTitle,\n            durChapterTime,\n            durChapterPos,\n            latestChapterTitle,\n            latestChapterTime,\n            lastCheckCount,\n            totalChapterNum,\n            durChapterIndex,\n            type,\n            `group`,\n            `order`,\n            canUpdate,\n            ifnull(customIntro, ifnull(listIntro, intro)) as intro,\n            kind,\n            customTag,\n            wordCount\n        FROM books \n        WHERE totalChapterNum > 0 AND durChapterIndex >= totalChapterNum - 1 AND canUpdate = 0\n        AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookShelfItem[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookShelfItem(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM books WHERE totalChapterNum > 0 AND durChapterIndex > 0 AND durChapterIndex < totalChapterNum - 1")`
   * `fun flowReading(): Flow<List<Book>>`
   */
  static async flowReading(context: Context): Promise<BookEntity[]> {
    const sql: string = 'SELECT * FROM books WHERE totalChapterNum > 0 AND durChapterIndex > 0 AND durChapterIndex < totalChapterNum - 1';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookEntity[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookEntity(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT              bookUrl,             name,             author,             origin,             originName,             coverUrl,             customCoverUrl,             durChapterTitle,             durChapterTime,             durChapterPos,             latestChapterTitle,             latestChapterTime,             lastCheckCount,             totalChapterNum,             durChapterIndex,             type,             `group`,             `order`,             canUpdate,             ifnull(customIntro, ifnull(listIntro, intro)) as intro,             kind,             customTag,             wordCount         FROM books          WHERE totalChapterNum > 0 AND durChapterIndex > 0 AND durChapterIndex < totalChapterNum - 1         AND $PUBLIC_BOOK_FILTER")`
   * `fun flowBookShelfReading(): Flow<List<BookShelfItem>>`
   */
  static async flowBookShelfReading(context: Context): Promise<BookShelfItem[]> {
    const sql: string = 'SELECT \n            bookUrl,\n            name,\n            author,\n            origin,\n            originName,\n            coverUrl,\n            customCoverUrl,\n            durChapterTitle,\n            durChapterTime,\n            durChapterPos,\n            latestChapterTitle,\n            latestChapterTime,\n            lastCheckCount,\n            totalChapterNum,\n            durChapterIndex,\n            type,\n            `group`,\n            `order`,\n            canUpdate,\n            ifnull(customIntro, ifnull(listIntro, intro)) as intro,\n            kind,\n            customTag,\n            wordCount\n        FROM books \n        WHERE totalChapterNum > 0 AND durChapterIndex > 0 AND durChapterIndex < totalChapterNum - 1\n        AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookShelfItem[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookShelfItem(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM books WHERE type & ${BookType.image} > 0")`
   * `fun flowManga(): Flow<List<Book>>`
   */
  static async flowManga(context: Context): Promise<BookEntity[]> {
    const sql: string = 'SELECT * FROM books WHERE type & 64 > 0';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookEntity[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookEntity(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT              bookUrl,             name,             author,             origin,             originName,             coverUrl,             customCoverUrl,             durChapterTitle,             durChapterTime,             durChapterPos,             latestChapterTitle,             latestChapterTime,             lastCheckCount,             totalChapterNum,             durChapterIndex,             type,             `group`,             `order`,             canUpdate,             ifnull(customIntro, ifnull(listIntro, intro)) as intro,             kind,             customTag,             wordCount         FROM books          WHERE type & ${BookType.image} > 0         AND $PUBLIC_BOOK_FILTER")`
   * `fun flowBookShelfManga(): Flow<List<BookShelfItem>>`
   */
  static async flowBookShelfManga(context: Context): Promise<BookShelfItem[]> {
    const sql: string = 'SELECT \n            bookUrl,\n            name,\n            author,\n            origin,\n            originName,\n            coverUrl,\n            customCoverUrl,\n            durChapterTitle,\n            durChapterTime,\n            durChapterPos,\n            latestChapterTitle,\n            latestChapterTime,\n            lastCheckCount,\n            totalChapterNum,\n            durChapterIndex,\n            type,\n            `group`,\n            `order`,\n            canUpdate,\n            ifnull(customIntro, ifnull(listIntro, intro)) as intro,\n            kind,\n            customTag,\n            wordCount\n        FROM books \n        WHERE type & 64 > 0\n        AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookShelfItem[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookShelfItem(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM books WHERE type & ${BookType.text} > 0")`
   * `fun flowText(): Flow<List<Book>>`
   */
  static async flowText(context: Context): Promise<BookEntity[]> {
    const sql: string = 'SELECT * FROM books WHERE type & 8 > 0';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookEntity[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookEntity(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT              bookUrl,             name,             author,             origin,             originName,             coverUrl,             customCoverUrl,             durChapterTitle,             durChapterTime,             durChapterPos,             latestChapterTitle,             latestChapterTime,             lastCheckCount,             totalChapterNum,             durChapterIndex,             type,             `group`,             `order`,             canUpdate,             ifnull(customIntro, ifnull(listIntro, intro)) as intro,             kind,             customTag,             wordCount         FROM books          WHERE type & ${BookType.text} > 0         AND $PUBLIC_BOOK_FILTER")`
   * `fun flowBookShelfText(): Flow<List<BookShelfItem>>`
   */
  static async flowBookShelfText(context: Context): Promise<BookShelfItem[]> {
    const sql: string = 'SELECT \n            bookUrl,\n            name,\n            author,\n            origin,\n            originName,\n            coverUrl,\n            customCoverUrl,\n            durChapterTitle,\n            durChapterTime,\n            durChapterPos,\n            latestChapterTitle,\n            latestChapterTime,\n            lastCheckCount,\n            totalChapterNum,\n            durChapterIndex,\n            type,\n            `group`,\n            `order`,\n            canUpdate,\n            ifnull(customIntro, ifnull(listIntro, intro)) as intro,\n            kind,\n            customTag,\n            wordCount\n        FROM books \n        WHERE type & 8 > 0\n        AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookShelfItem[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookShelfItem(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM books WHERE (`group` & :group) > 0")`
   * `fun getBooksByGroup(group: Long): List<Book>`
   */
  static async getBooksByGroup(context: Context, group: number): Promise<BookEntity[]> {
    const sql: string = 'SELECT * FROM books WHERE (`group` & ?) > 0';
    const args: RdbValue[] = [group];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookEntity[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookEntity(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM books WHERE `name` in (:names)")`
   * `fun findByName(vararg names: String): List<Book>`
   */
  static async findByName(context: Context, ...names: string[]): Promise<BookEntity[]> {
    const namesPlaceholders: string = names.map(() => '?').join(', ');
    const sql: string = 'SELECT * FROM books WHERE `name` in ' + '(' + namesPlaceholders + ')';
    const args: RdbValue[] = [...names];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookEntity[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookEntity(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from books where originName = :fileName")`
   * `fun getBookByFileName(fileName: String): Book?`
   */
  static async getBookByFileName(context: Context, fileName: string): Promise<BookEntity | undefined> {
    const sql: string = 'select * from books where originName = ?';
    const args: RdbValue[] = [fileName];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return BookDao.readBookEntity(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT * FROM books WHERE bookUrl = :bookUrl")`
   * `fun getBook(bookUrl: String): Book?`
   */
  static async getBook(context: Context, bookUrl: string): Promise<BookEntity | undefined> {
    const sql: string = 'SELECT * FROM books WHERE bookUrl = ?';
    const args: RdbValue[] = [bookUrl];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return BookDao.readBookEntity(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT * FROM books WHERE bookUrl IN (:bookUrls)")`
   * `suspend fun getBooksByUrls(bookUrls: Set<String>): List<Book>`
   */
  static async getBooksByUrls(context: Context, bookUrls: string[]): Promise<BookEntity[]> {
    const bookUrlsPlaceholders: string = bookUrls.map(() => '?').join(', ');
    const sql: string = 'SELECT * FROM books WHERE bookUrl IN ' + '(' + bookUrlsPlaceholders + ')';
    const args: RdbValue[] = [...bookUrls];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookEntity[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookEntity(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT             bookUrl,             type & ${BookType.local} > 0 AS isLocal,             type & ${BookType.audio} > 0 AS isAudio,             durChapterIndex,             totalChapterNum - 1 AS lastChapterIndex         FROM books         WHERE bookUrl IN (:bookUrls)")`
   * `fun getCacheableBooks(bookUrls: Set<String>): List<CacheableBook>`
   */
  static async getCacheableBooks(context: Context, bookUrls: string[]): Promise<CacheableBook[]> {
    const bookUrlsPlaceholders: string = bookUrls.map(() => '?').join(', ');
    const sql: string = 'SELECT\n            bookUrl,\n            type & 256 > 0 AS isLocal,\n            type & 32 > 0 AS isAudio,\n            durChapterIndex,\n            totalChapterNum - 1 AS lastChapterIndex\n        FROM books\n        WHERE bookUrl IN ' + '(' + bookUrlsPlaceholders + ')';
    const args: RdbValue[] = [...bookUrls];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: CacheableBook[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readCacheableBook(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT bookUrl, name, author, coverUrl, customCoverUrl, origin, originName,                totalChapterNum, latestChapterTitle, durChapterTime         FROM books         WHERE type & ${BookType.notShelf} = 0")`
   * `fun getShelfBookSummaries(): List<ShelfBookSummary>`
   */
  static async getShelfBookSummaries(context: Context): Promise<ShelfBookSummary[]> {
    const sql: string = 'SELECT bookUrl, name, author, coverUrl, customCoverUrl, origin, originName,\n               totalChapterNum, latestChapterTitle, durChapterTime\n        FROM books\n        WHERE type & 1024 = 0';
    const resultSet = await RdbQuery.query(context, sql);
    const list: ShelfBookSummary[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readShelfBookSummary(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT COUNT(*) FROM books")`
   * `fun flowBookCount(): Flow<Int>`
   */
  static async flowBookCount(context: Context): Promise<number> {
    const sql: string = 'SELECT COUNT(*) FROM books';
    const resultSet = await RdbQuery.query(context, sql);
    try {
      if (!resultSet.goToFirstRow()) {
        return 0;
      }
      return RdbCodec.integer(resultSet, 0);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT * FROM books WHERE bookUrl = :bookUrl")`
   * `fun flowGetBook(bookUrl: String): Flow<Book?>`
   */
  static async flowGetBook(context: Context, bookUrl: string): Promise<BookEntity | undefined> {
    const sql: string = 'SELECT * FROM books WHERE bookUrl = ?';
    const args: RdbValue[] = [bookUrl];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return BookDao.readBookEntity(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT * FROM books WHERE name = :name and author = :author")`
   * `fun getBook(name: String, author: String): Book?`
   */
  static async getBookByName(context: Context, name: string, author: string): Promise<BookEntity | undefined> {
    const sql: string = 'SELECT * FROM books WHERE name = ? and author = ?';
    const args: RdbValue[] = [name, author];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return BookDao.readBookEntity(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select distinct bs.* from books, book_sources bs         where origin == bookSourceUrl and origin not like '${BookType.localTag}%'          and origin not like '${BookType.webDavTag}%'")`
   * `fun getAllUseBookSource(): List<BookSource>`
   */
  static async getAllUseBookSource(context: Context): Promise<BookSource[]> {
    const sql: string = 'select distinct bs.* from books, book_sources bs\n        where origin == bookSourceUrl and origin not like \'\'loc_book\'%\' \n        and origin not like \'\'webDav::\'%\'';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookSource[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookSource(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM books WHERE name = :name and origin = :origin")`
   * `fun getBookByOrigin(name: String, origin: String): Book?`
   */
  static async getBookByOrigin(context: Context, name: string, origin: string): Promise<BookEntity | undefined> {
    const sql: string = 'SELECT * FROM books WHERE name = ? and origin = ?';
    const args: RdbValue[] = [name, origin];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return BookDao.readBookEntity(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select count(bookUrl) from books where (SELECT sum(groupId) FROM book_groups)")`
   * `val noGroupSize: Int`
   */
  static async noGroupSize(context: Context): Promise<number> {
    const sql: string = 'select count(bookUrl) from books where (SELECT sum(groupId) FROM book_groups)';
    const resultSet = await RdbQuery.query(context, sql);
    try {
      if (!resultSet.goToFirstRow()) {
        return 0;
      }
      return RdbCodec.integer(resultSet, 0);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT * FROM books where type & ${BookType.local} = 0")`
   * `val webBooks: List<Book>`
   */
  static async webBooks(context: Context): Promise<BookEntity[]> {
    const sql: string = 'SELECT * FROM books where type & 256 = 0';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookEntity[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookEntity(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM books where type & ${BookType.local} = 0 and canUpdate = 1")`
   * `val hasUpdateBooks: List<Book>`
   */
  static async hasUpdateBooks(context: Context): Promise<BookEntity[]> {
    const sql: string = 'SELECT * FROM books where type & 256 = 0 and canUpdate = 1';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookEntity[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookEntity(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM books")`
   * `val all: List<Book>`
   */
  static async all(context: Context): Promise<BookEntity[]> {
    const sql: string = 'SELECT * FROM books';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookEntity[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookEntity(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM books where type & :type > 0 and type & ${BookType.local} = 0")`
   * `fun getByTypeOnLine(type: Int): List<Book>`
   */
  static async getByTypeOnLine(context: Context, type: number): Promise<BookEntity[]> {
    const sql: string = 'SELECT * FROM books where type & ? > 0 and type & 256 = 0';
    const args: RdbValue[] = [type];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookEntity[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookEntity(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM books where type & ${BookType.text} > 0 ORDER BY durChapterTime DESC limit 1")`
   * `val lastReadBook: Book?`
   */
  static async lastReadBook(context: Context): Promise<BookEntity | undefined> {
    const sql: string = 'SELECT * FROM books where type & 8 > 0 ORDER BY durChapterTime DESC limit 1';
    const resultSet = await RdbQuery.query(context, sql);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return BookDao.readBookEntity(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT bookUrl FROM books")`
   * `val allBookUrls: List<String>`
   */
  static async allBookUrls(context: Context): Promise<(string | undefined)[]> {
    const sql: string = 'SELECT bookUrl FROM books';
    const resultSet = await RdbQuery.query(context, sql);
    try {
      const list: (string | undefined)[] = [];
      while (resultSet.goToNextRow()) {
        list.push(RdbCodec.optionalText(resultSet, 0));
      }
      return list;
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT COUNT(*) FROM books")`
   * `val allBookCount: Int`
   */
  static async allBookCount(context: Context): Promise<number> {
    const sql: string = 'SELECT COUNT(*) FROM books';
    const resultSet = await RdbQuery.query(context, sql);
    try {
      if (!resultSet.goToFirstRow()) {
        return 0;
      }
      return RdbCodec.integer(resultSet, 0);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select min(`order`) from books")`
   * `val minOrder: Int`
   */
  static async minOrder(context: Context): Promise<number> {
    const sql: string = 'select min(`order`) from books';
    const resultSet = await RdbQuery.query(context, sql);
    try {
      if (!resultSet.goToFirstRow()) {
        return 0;
      }
      return RdbCodec.integer(resultSet, 0);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select max(`order`) from books")`
   * `val maxOrder: Int`
   */
  static async maxOrder(context: Context): Promise<number> {
    const sql: string = 'select max(`order`) from books';
    const resultSet = await RdbQuery.query(context, sql);
    try {
      if (!resultSet.goToFirstRow()) {
        return 0;
      }
      return RdbCodec.integer(resultSet, 0);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select exists(select 1 from books where bookUrl = :bookUrl)")`
   * `fun has(bookUrl: String): Boolean`
   */
  static async has(context: Context, bookUrl: string): Promise<boolean> {
    const sql: string = 'select exists(select 1 from books where bookUrl = ?)';
    const args: RdbValue[] = [bookUrl];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return false;
      }
      return RdbCodec.boolean(resultSet, 0);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select exists(select 1 from books where name = :name and author = :author)")`
   * `fun has(name: String, author: String): Boolean`
   */
  static async hasByName(context: Context, name: string, author: string): Promise<boolean> {
    const sql: string = 'select exists(select 1 from books where name = ? and author = ?)';
    const args: RdbValue[] = [name, author];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return false;
      }
      return RdbCodec.boolean(resultSet, 0);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select exists(select 1 from books where type & ${BookType.local} > 0          and (originName = :fileName or (origin != '${BookType.localTag}' and origin like '%' || :fileName)))")`
   * `fun hasFile(fileName: String): Boolean`
   */
  static async hasFile(context: Context, fileName: string): Promise<boolean> {
    const sql: string = 'select exists(select 1 from books where type & 256 > 0 \n        and (originName = ? or (origin != \'\'loc_book\'\' and origin like \'%\' || ?)))';
    const args: RdbValue[] = [fileName, fileName];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return false;
      }
      return RdbCodec.boolean(resultSet, 0);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("DELETE FROM books")`
   * `fun deleteAll()`
   */
  static async deleteAll(context: Context): Promise<void> {
    const sql: string = 'DELETE FROM books';
    await RdbQuery.execute(context, sql);
  }

  /**
   * 上游 `@Query("update books set durChapterPos = :pos where bookUrl = :bookUrl")`
   * `fun upProgress(bookUrl: String, pos: Int)`
   */
  static async upProgress(context: Context, bookUrl: string, pos: number): Promise<void> {
    const sql: string = 'update books set durChapterPos = ? where bookUrl = ?';
    const args: RdbValue[] = [pos, bookUrl];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("update books set lastCheckCount = 0, durChapterIndex = :durChapterIndex, durChapterPos = :durChapterPos, durChapterTime = :durChapterTime where bookUrl = :bookUrl")`
   * `fun upReadProgress(bookUrl: String, durChapterIndex: Int, durChapterPos: Int, durChapterTime: Long)`
   */
  static async upReadProgress(context: Context, bookUrl: string, durChapterIndex: number, durChapterPos: number, durChapterTime: number): Promise<void> {
    const sql: string = 'update books set lastCheckCount = 0, durChapterIndex = ?, durChapterPos = ?, durChapterTime = ? where bookUrl = ?';
    const args: RdbValue[] = [durChapterIndex, durChapterPos, durChapterTime, bookUrl];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("UPDATE books SET lastCheckCount = 0, durChapterIndex = :chapterIndex,         durChapterPos = :chapterPosition, durChapterTitle = :chapterTitle, durChapterTime = :updatedAt         WHERE bookUrl = :bookUrl")`
   * `fun upReadAloudProgress(bookUrl: String, chapterIndex: Int, chapterPosition: Int, chapterTitle: String?, updatedAt: Long)`
   */
  static async upReadAloudProgress(context: Context, bookUrl: string, chapterIndex: number, chapterPosition: number, chapterTitle: string | undefined, updatedAt: number): Promise<void> {
    const sql: string = 'UPDATE books SET lastCheckCount = 0, durChapterIndex = ?,\n        durChapterPos = ?, durChapterTitle = ?, durChapterTime = ?\n        WHERE bookUrl = ?';
    const args: RdbValue[] = [chapterIndex, chapterPosition, chapterTitle ?? null, updatedAt, bookUrl];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("UPDATE books SET syncTime = :syncTime WHERE bookUrl = :bookUrl AND syncTime < :syncTime")`
   * `fun upSyncTime(bookUrl: String, syncTime: Long)`
   */
  static async upSyncTime(context: Context, bookUrl: string, syncTime: number): Promise<void> {
    const sql: string = 'UPDATE books SET syncTime = ? WHERE bookUrl = ? AND syncTime < ?';
    const args: RdbValue[] = [syncTime, bookUrl, syncTime];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("update books set `group` = :newGroupId where `group` = :oldGroupId")`
   * `fun upGroup(oldGroupId: Long, newGroupId: Long)`
   */
  static async upGroup(context: Context, oldGroupId: number, newGroupId: number): Promise<void> {
    const sql: string = 'update books set `group` = ? where `group` = ?';
    const args: RdbValue[] = [newGroupId, oldGroupId];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("update books set `group` = `group` - :group where `group` & :group > 0")`
   * `fun removeGroup(group: Long)`
   */
  static async removeGroup(context: Context, group: number): Promise<void> {
    const sql: string = 'update books set `group` = `group` - ? where `group` & ? > 0';
    const args: RdbValue[] = [group, group];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("delete from books where type & ${BookType.notShelf} > 0")`
   * `fun deleteNotShelfBook()`
   */
  static async deleteNotShelfBook(context: Context): Promise<void> {
    const sql: string = 'delete from books where type & 1024 > 0';
    await RdbQuery.execute(context, sql);
  }

  /**
   * 上游 `@Query("SELECT COUNT(*) FROM books WHERE $PUBLIC_BOOK_FILTER")`
   * `fun flowAllBookShelfCount(): Flow<Int>`
   */
  static async flowAllBookShelfCount(context: Context): Promise<number> {
    const sql: string = 'SELECT COUNT(*) FROM books WHERE (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)';
    const resultSet = await RdbQuery.query(context, sql);
    try {
      if (!resultSet.goToFirstRow()) {
        return 0;
      }
      return RdbCodec.integer(resultSet, 0);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT ${BookGroup.IdAll} AS groupId, COUNT(*) AS count FROM books WHERE $PUBLIC_BOOK_FILTER         UNION ALL SELECT ${BookGroup.IdRoot}, COUNT(*) FROM books             WHERE type & ${BookType.text} > 0 AND type & ${BookType.local} = 0             AND ($PUBLIC_GROUP_MASK & `group`) = 0             AND $PUBLIC_BOOK_FILTER             AND (SELECT show FROM book_groups WHERE groupId = ${BookGroup.IdNetNone}) != 1         UNION ALL SELECT ${BookGroup.IdLocal}, COUNT(*) FROM books WHERE type & ${BookType.local} > 0 AND $PUBLIC_BOOK_FILTER         UNION ALL SELECT ${BookGroup.IdAudio}, COUNT(*) FROM books WHERE type & ${BookType.audio} > 0 AND $PUBLIC_BOOK_FILTER         UNION ALL SELECT ${BookGroup.IdNetNone}, COUNT(*) FROM books             WHERE type & ${BookType.audio} = 0 AND type & ${BookType.local} = 0             AND ($PUBLIC_GROUP_MASK & `group`) = 0             AND $PUBLIC_BOOK_FILTER         UNION ALL SELECT ${BookGroup.IdLocalNone}, COUNT(*) FROM books             WHERE type & ${BookType.local} > 0             AND ($PUBLIC_GROUP_MASK & `group`) = 0             AND $PUBLIC_BOOK_FILTER         UNION ALL SELECT ${BookGroup.IdManga}, COUNT(*) FROM books WHERE type & ${BookType.image} > 0 AND $PUBLIC_BOOK_FILTER         UNION ALL SELECT ${BookGroup.IdText}, COUNT(*) FROM books WHERE type & ${BookType.text} > 0 AND $PUBLIC_BOOK_FILTER         UNION ALL SELECT ${BookGroup.IdError}, COUNT(*) FROM books WHERE type & ${BookType.updateError} > 0 AND $PUBLIC_BOOK_FILTER         UNION ALL SELECT ${BookGroup.IdUnread}, COUNT(*) FROM books WHERE durChapterIndex = 0 AND durChapterPos = 0 AND $PUBLIC_BOOK_FILTER         UNION ALL SELECT ${BookGroup.IdReading}, COUNT(*) FROM books WHERE totalChapterNum > 0 AND durChapterIndex > 0 AND durChapterIndex < totalChapterNum - 1 AND $PUBLIC_BOOK_FILTER         UNION ALL SELECT ${BookGroup.IdReadFinished}, COUNT(*) FROM books WHERE totalChapterNum > 0 AND durChapterIndex >= totalChapterNum - 1 AND $PUBLIC_BOOK_FILTER         UNION ALL SELECT ${BookGroup.IdReadFinishedUpdate}, COUNT(*) FROM books WHERE totalChapterNum > 0 AND durChapterIndex >= totalChapterNum - 1 AND canUpdate = 1 AND $PUBLIC_BOOK_FILTER         UNION ALL SELECT ${BookGroup.IdReadFinishedComplete}, COUNT(*) FROM books WHERE totalChapterNum > 0 AND durChapterIndex >= totalChapterNum - 1 AND canUpdate = 0 AND $PUBLIC_BOOK_FILTER")`
   * `fun flowSystemGroupCounts(): Flow<List<GroupBookCount>>`
   */
  static async flowSystemGroupCounts(context: Context): Promise<GroupBookCount[]> {
    const sql: string = 'SELECT -1 AS groupId, COUNT(*) AS count FROM books WHERE (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)\n        UNION ALL SELECT -100, COUNT(*) FROM books\n            WHERE type & 8 > 0 AND type & 256 = 0\n            AND ((SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 0) & `group`) = 0\n            AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)\n            AND (SELECT show FROM book_groups WHERE groupId = -4) != 1\n        UNION ALL SELECT -2, COUNT(*) FROM books WHERE type & 256 > 0 AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)\n        UNION ALL SELECT -3, COUNT(*) FROM books WHERE type & 32 > 0 AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)\n        UNION ALL SELECT -4, COUNT(*) FROM books\n            WHERE type & 32 = 0 AND type & 256 = 0\n            AND ((SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 0) & `group`) = 0\n            AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)\n        UNION ALL SELECT -5, COUNT(*) FROM books\n            WHERE type & 256 > 0\n            AND ((SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 0) & `group`) = 0\n            AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)\n        UNION ALL SELECT -7, COUNT(*) FROM books WHERE type & 64 > 0 AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)\n        UNION ALL SELECT -8, COUNT(*) FROM books WHERE type & 8 > 0 AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)\n        UNION ALL SELECT -11, COUNT(*) FROM books WHERE type & 16 > 0 AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)\n        UNION ALL SELECT -21, COUNT(*) FROM books WHERE durChapterIndex = 0 AND durChapterPos = 0 AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)\n        UNION ALL SELECT -20, COUNT(*) FROM books WHERE totalChapterNum > 0 AND durChapterIndex > 0 AND durChapterIndex < totalChapterNum - 1 AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)\n        UNION ALL SELECT -22, COUNT(*) FROM books WHERE totalChapterNum > 0 AND durChapterIndex >= totalChapterNum - 1 AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)\n        UNION ALL SELECT -23, COUNT(*) FROM books WHERE totalChapterNum > 0 AND durChapterIndex >= totalChapterNum - 1 AND canUpdate = 1 AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)\n        UNION ALL SELECT -24, COUNT(*) FROM books WHERE totalChapterNum > 0 AND durChapterIndex >= totalChapterNum - 1 AND canUpdate = 0 AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)';
    const resultSet = await RdbQuery.query(context, sql);
    const list: GroupBookCount[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readGroupBookCount(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT COUNT(*) FROM books         WHERE (`group` & :groupId) > 0         AND ((SELECT isPrivate FROM book_groups WHERE groupId = :groupId) = 1 OR $PUBLIC_BOOK_FILTER)")`
   * `fun flowUserGroupBookCount(groupId: Long): Flow<Int>`
   */
  static async flowUserGroupBookCount(context: Context, groupId: number): Promise<number> {
    const sql: string = 'SELECT COUNT(*) FROM books\n        WHERE (`group` & ?) > 0\n        AND ((SELECT isPrivate FROM book_groups WHERE groupId = ?) = 1 OR (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0))';
    const args: RdbValue[] = [groupId, groupId];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return 0;
      }
      return RdbCodec.integer(resultSet, 0);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT bookUrl, name, author, origin, originName,             coverUrl, customCoverUrl, durChapterTitle, durChapterTime,             durChapterPos, latestChapterTitle, latestChapterTime,             lastCheckCount, totalChapterNum, durChapterIndex,             type, `group`, `order`, canUpdate,             ifnull(customIntro, ifnull(listIntro, intro)) as intro, kind, customTag, wordCount         FROM books         WHERE $PUBLIC_BOOK_FILTER         ORDER BY durChapterTime DESC         LIMIT 10")`
   * `fun flowBookShelfPreview(): Flow<List<BookShelfItem>>`
   */
  static async flowBookShelfPreview(context: Context): Promise<BookShelfItem[]> {
    const sql: string = 'SELECT bookUrl, name, author, origin, originName,\n            coverUrl, customCoverUrl, durChapterTitle, durChapterTime,\n            durChapterPos, latestChapterTitle, latestChapterTime,\n            lastCheckCount, totalChapterNum, durChapterIndex,\n            type, `group`, `order`, canUpdate,\n            ifnull(customIntro, ifnull(listIntro, intro)) as intro, kind, customTag, wordCount\n        FROM books\n        WHERE (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)\n        ORDER BY durChapterTime DESC\n        LIMIT 10';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookShelfItem[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookShelfItem(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT bookUrl, name, author, origin, originName,             coverUrl, customCoverUrl, durChapterTitle, durChapterTime,             durChapterPos, latestChapterTitle, latestChapterTime,             lastCheckCount, totalChapterNum, durChapterIndex,             type, `group`, `order`, canUpdate,             ifnull(customIntro, ifnull(listIntro, intro)) as intro, kind, customTag, wordCount         FROM books         WHERE type & ${BookType.text} > 0 AND type & ${BookType.local} = 0             AND ($PUBLIC_GROUP_MASK & `group`) = 0             AND $PUBLIC_BOOK_FILTER             AND (SELECT show FROM book_groups WHERE groupId = ${BookGroup.IdNetNone}) != 1         ORDER BY durChapterTime DESC         LIMIT 10")`
   * `fun flowBookShelfRootPreview(): Flow<List<BookShelfItem>>`
   */
  static async flowBookShelfRootPreview(context: Context): Promise<BookShelfItem[]> {
    const sql: string = 'SELECT bookUrl, name, author, origin, originName,\n            coverUrl, customCoverUrl, durChapterTitle, durChapterTime,\n            durChapterPos, latestChapterTitle, latestChapterTime,\n            lastCheckCount, totalChapterNum, durChapterIndex,\n            type, `group`, `order`, canUpdate,\n            ifnull(customIntro, ifnull(listIntro, intro)) as intro, kind, customTag, wordCount\n        FROM books\n        WHERE type & 8 > 0 AND type & 256 = 0\n            AND ((SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 0) & `group`) = 0\n            AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)\n            AND (SELECT show FROM book_groups WHERE groupId = -4) != 1\n        ORDER BY durChapterTime DESC\n        LIMIT 10';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookShelfItem[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookShelfItem(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT bookUrl, name, author, origin, originName,             coverUrl, customCoverUrl, durChapterTitle, durChapterTime,             durChapterPos, latestChapterTitle, latestChapterTime,             lastCheckCount, totalChapterNum, durChapterIndex,             type, `group`, `order`, canUpdate,             ifnull(customIntro, ifnull(listIntro, intro)) as intro, kind, customTag, wordCount         FROM books         WHERE type & ${BookType.local} > 0             AND $PUBLIC_BOOK_FILTER         ORDER BY durChapterTime DESC         LIMIT 10")`
   * `fun flowBookShelfLocalPreview(): Flow<List<BookShelfItem>>`
   */
  static async flowBookShelfLocalPreview(context: Context): Promise<BookShelfItem[]> {
    const sql: string = 'SELECT bookUrl, name, author, origin, originName,\n            coverUrl, customCoverUrl, durChapterTitle, durChapterTime,\n            durChapterPos, latestChapterTitle, latestChapterTime,\n            lastCheckCount, totalChapterNum, durChapterIndex,\n            type, `group`, `order`, canUpdate,\n            ifnull(customIntro, ifnull(listIntro, intro)) as intro, kind, customTag, wordCount\n        FROM books\n        WHERE type & 256 > 0\n            AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)\n        ORDER BY durChapterTime DESC\n        LIMIT 10';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookShelfItem[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookShelfItem(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT bookUrl, name, author, origin, originName,             coverUrl, customCoverUrl, durChapterTitle, durChapterTime,             durChapterPos, latestChapterTitle, latestChapterTime,             lastCheckCount, totalChapterNum, durChapterIndex,             type, `group`, `order`, canUpdate,             ifnull(customIntro, ifnull(listIntro, intro)) as intro, kind, customTag, wordCount         FROM books         WHERE type & ${BookType.audio} > 0             AND $PUBLIC_BOOK_FILTER         ORDER BY durChapterTime DESC         LIMIT 10")`
   * `fun flowBookShelfAudioPreview(): Flow<List<BookShelfItem>>`
   */
  static async flowBookShelfAudioPreview(context: Context): Promise<BookShelfItem[]> {
    const sql: string = 'SELECT bookUrl, name, author, origin, originName,\n            coverUrl, customCoverUrl, durChapterTitle, durChapterTime,\n            durChapterPos, latestChapterTitle, latestChapterTime,\n            lastCheckCount, totalChapterNum, durChapterIndex,\n            type, `group`, `order`, canUpdate,\n            ifnull(customIntro, ifnull(listIntro, intro)) as intro, kind, customTag, wordCount\n        FROM books\n        WHERE type & 32 > 0\n            AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)\n        ORDER BY durChapterTime DESC\n        LIMIT 10';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookShelfItem[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookShelfItem(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT bookUrl, name, author, origin, originName,             coverUrl, customCoverUrl, durChapterTitle, durChapterTime,             durChapterPos, latestChapterTitle, latestChapterTime,             lastCheckCount, totalChapterNum, durChapterIndex,             type, `group`, `order`, canUpdate,             ifnull(customIntro, ifnull(listIntro, intro)) as intro, kind, customTag, wordCount         FROM books         WHERE type & ${BookType.audio} = 0 AND type & ${BookType.local} = 0             AND ($PUBLIC_GROUP_MASK & `group`) = 0             AND $PUBLIC_BOOK_FILTER         ORDER BY durChapterTime DESC         LIMIT 10")`
   * `fun flowBookShelfNetNoGroupPreview(): Flow<List<BookShelfItem>>`
   */
  static async flowBookShelfNetNoGroupPreview(context: Context): Promise<BookShelfItem[]> {
    const sql: string = 'SELECT bookUrl, name, author, origin, originName,\n            coverUrl, customCoverUrl, durChapterTitle, durChapterTime,\n            durChapterPos, latestChapterTitle, latestChapterTime,\n            lastCheckCount, totalChapterNum, durChapterIndex,\n            type, `group`, `order`, canUpdate,\n            ifnull(customIntro, ifnull(listIntro, intro)) as intro, kind, customTag, wordCount\n        FROM books\n        WHERE type & 32 = 0 AND type & 256 = 0\n            AND ((SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 0) & `group`) = 0\n            AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)\n        ORDER BY durChapterTime DESC\n        LIMIT 10';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookShelfItem[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookShelfItem(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT bookUrl, name, author, origin, originName,             coverUrl, customCoverUrl, durChapterTitle, durChapterTime,             durChapterPos, latestChapterTitle, latestChapterTime,             lastCheckCount, totalChapterNum, durChapterIndex,             type, `group`, `order`, canUpdate,             ifnull(customIntro, ifnull(listIntro, intro)) as intro, kind, customTag, wordCount         FROM books         WHERE type & ${BookType.local} > 0             AND ($PUBLIC_GROUP_MASK & `group`) = 0             AND $PUBLIC_BOOK_FILTER         ORDER BY durChapterTime DESC         LIMIT 10")`
   * `fun flowBookShelfLocalNoGroupPreview(): Flow<List<BookShelfItem>>`
   */
  static async flowBookShelfLocalNoGroupPreview(context: Context): Promise<BookShelfItem[]> {
    const sql: string = 'SELECT bookUrl, name, author, origin, originName,\n            coverUrl, customCoverUrl, durChapterTitle, durChapterTime,\n            durChapterPos, latestChapterTitle, latestChapterTime,\n            lastCheckCount, totalChapterNum, durChapterIndex,\n            type, `group`, `order`, canUpdate,\n            ifnull(customIntro, ifnull(listIntro, intro)) as intro, kind, customTag, wordCount\n        FROM books\n        WHERE type & 256 > 0\n            AND ((SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 0) & `group`) = 0\n            AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)\n        ORDER BY durChapterTime DESC\n        LIMIT 10';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookShelfItem[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookShelfItem(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT bookUrl, name, author, origin, originName,             coverUrl, customCoverUrl, durChapterTitle, durChapterTime,             durChapterPos, latestChapterTitle, latestChapterTime,             lastCheckCount, totalChapterNum, durChapterIndex,             type, `group`, `order`, canUpdate,             ifnull(customIntro, ifnull(listIntro, intro)) as intro, kind, customTag, wordCount         FROM books         WHERE type & ${BookType.image} > 0             AND $PUBLIC_BOOK_FILTER         ORDER BY durChapterTime DESC         LIMIT 10")`
   * `fun flowBookShelfMangaPreview(): Flow<List<BookShelfItem>>`
   */
  static async flowBookShelfMangaPreview(context: Context): Promise<BookShelfItem[]> {
    const sql: string = 'SELECT bookUrl, name, author, origin, originName,\n            coverUrl, customCoverUrl, durChapterTitle, durChapterTime,\n            durChapterPos, latestChapterTitle, latestChapterTime,\n            lastCheckCount, totalChapterNum, durChapterIndex,\n            type, `group`, `order`, canUpdate,\n            ifnull(customIntro, ifnull(listIntro, intro)) as intro, kind, customTag, wordCount\n        FROM books\n        WHERE type & 64 > 0\n            AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)\n        ORDER BY durChapterTime DESC\n        LIMIT 10';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookShelfItem[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookShelfItem(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT bookUrl, name, author, origin, originName,             coverUrl, customCoverUrl, durChapterTitle, durChapterTime,             durChapterPos, latestChapterTitle, latestChapterTime,             lastCheckCount, totalChapterNum, durChapterIndex,             type, `group`, `order`, canUpdate,             ifnull(customIntro, ifnull(listIntro, intro)) as intro, kind, customTag, wordCount         FROM books         WHERE type & ${BookType.text} > 0             AND $PUBLIC_BOOK_FILTER         ORDER BY durChapterTime DESC         LIMIT 10")`
   * `fun flowBookShelfTextPreview(): Flow<List<BookShelfItem>>`
   */
  static async flowBookShelfTextPreview(context: Context): Promise<BookShelfItem[]> {
    const sql: string = 'SELECT bookUrl, name, author, origin, originName,\n            coverUrl, customCoverUrl, durChapterTitle, durChapterTime,\n            durChapterPos, latestChapterTitle, latestChapterTime,\n            lastCheckCount, totalChapterNum, durChapterIndex,\n            type, `group`, `order`, canUpdate,\n            ifnull(customIntro, ifnull(listIntro, intro)) as intro, kind, customTag, wordCount\n        FROM books\n        WHERE type & 8 > 0\n            AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)\n        ORDER BY durChapterTime DESC\n        LIMIT 10';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookShelfItem[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookShelfItem(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT bookUrl, name, author, origin, originName,             coverUrl, customCoverUrl, durChapterTitle, durChapterTime,             durChapterPos, latestChapterTitle, latestChapterTime,             lastCheckCount, totalChapterNum, durChapterIndex,             type, `group`, `order`, canUpdate,             ifnull(customIntro, ifnull(listIntro, intro)) as intro, kind, customTag, wordCount         FROM books         WHERE type & ${BookType.updateError} > 0             AND $PUBLIC_BOOK_FILTER         ORDER BY durChapterTime DESC         LIMIT 10")`
   * `fun flowBookShelfUpdateErrorPreview(): Flow<List<BookShelfItem>>`
   */
  static async flowBookShelfUpdateErrorPreview(context: Context): Promise<BookShelfItem[]> {
    const sql: string = 'SELECT bookUrl, name, author, origin, originName,\n            coverUrl, customCoverUrl, durChapterTitle, durChapterTime,\n            durChapterPos, latestChapterTitle, latestChapterTime,\n            lastCheckCount, totalChapterNum, durChapterIndex,\n            type, `group`, `order`, canUpdate,\n            ifnull(customIntro, ifnull(listIntro, intro)) as intro, kind, customTag, wordCount\n        FROM books\n        WHERE type & 16 > 0\n            AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)\n        ORDER BY durChapterTime DESC\n        LIMIT 10';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookShelfItem[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookShelfItem(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT bookUrl, name, author, origin, originName,             coverUrl, customCoverUrl, durChapterTitle, durChapterTime,             durChapterPos, latestChapterTitle, latestChapterTime,             lastCheckCount, totalChapterNum, durChapterIndex,             type, `group`, `order`, canUpdate,             ifnull(customIntro, ifnull(listIntro, intro)) as intro, kind, customTag, wordCount         FROM books         WHERE durChapterIndex = 0 AND durChapterPos = 0             AND $PUBLIC_BOOK_FILTER         ORDER BY durChapterTime DESC         LIMIT 10")`
   * `fun flowBookShelfUnreadPreview(): Flow<List<BookShelfItem>>`
   */
  static async flowBookShelfUnreadPreview(context: Context): Promise<BookShelfItem[]> {
    const sql: string = 'SELECT bookUrl, name, author, origin, originName,\n            coverUrl, customCoverUrl, durChapterTitle, durChapterTime,\n            durChapterPos, latestChapterTitle, latestChapterTime,\n            lastCheckCount, totalChapterNum, durChapterIndex,\n            type, `group`, `order`, canUpdate,\n            ifnull(customIntro, ifnull(listIntro, intro)) as intro, kind, customTag, wordCount\n        FROM books\n        WHERE durChapterIndex = 0 AND durChapterPos = 0\n            AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)\n        ORDER BY durChapterTime DESC\n        LIMIT 10';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookShelfItem[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookShelfItem(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT bookUrl, name, author, origin, originName,             coverUrl, customCoverUrl, durChapterTitle, durChapterTime,             durChapterPos, latestChapterTitle, latestChapterTime,             lastCheckCount, totalChapterNum, durChapterIndex,             type, `group`, `order`, canUpdate,             ifnull(customIntro, ifnull(listIntro, intro)) as intro, kind, customTag, wordCount         FROM books         WHERE totalChapterNum > 0 AND durChapterIndex > 0 AND durChapterIndex < totalChapterNum - 1             AND $PUBLIC_BOOK_FILTER         ORDER BY durChapterTime DESC         LIMIT 10")`
   * `fun flowBookShelfReadingPreview(): Flow<List<BookShelfItem>>`
   */
  static async flowBookShelfReadingPreview(context: Context): Promise<BookShelfItem[]> {
    const sql: string = 'SELECT bookUrl, name, author, origin, originName,\n            coverUrl, customCoverUrl, durChapterTitle, durChapterTime,\n            durChapterPos, latestChapterTitle, latestChapterTime,\n            lastCheckCount, totalChapterNum, durChapterIndex,\n            type, `group`, `order`, canUpdate,\n            ifnull(customIntro, ifnull(listIntro, intro)) as intro, kind, customTag, wordCount\n        FROM books\n        WHERE totalChapterNum > 0 AND durChapterIndex > 0 AND durChapterIndex < totalChapterNum - 1\n            AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)\n        ORDER BY durChapterTime DESC\n        LIMIT 10';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookShelfItem[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookShelfItem(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT bookUrl, name, author, origin, originName,             coverUrl, customCoverUrl, durChapterTitle, durChapterTime,             durChapterPos, latestChapterTitle, latestChapterTime,             lastCheckCount, totalChapterNum, durChapterIndex,             type, `group`, `order`, canUpdate,             ifnull(customIntro, ifnull(listIntro, intro)) as intro, kind, customTag, wordCount         FROM books         WHERE totalChapterNum > 0 AND durChapterIndex >= totalChapterNum - 1             AND $PUBLIC_BOOK_FILTER         ORDER BY durChapterTime DESC         LIMIT 10")`
   * `fun flowBookShelfReadFinishedPreview(): Flow<List<BookShelfItem>>`
   */
  static async flowBookShelfReadFinishedPreview(context: Context): Promise<BookShelfItem[]> {
    const sql: string = 'SELECT bookUrl, name, author, origin, originName,\n            coverUrl, customCoverUrl, durChapterTitle, durChapterTime,\n            durChapterPos, latestChapterTitle, latestChapterTime,\n            lastCheckCount, totalChapterNum, durChapterIndex,\n            type, `group`, `order`, canUpdate,\n            ifnull(customIntro, ifnull(listIntro, intro)) as intro, kind, customTag, wordCount\n        FROM books\n        WHERE totalChapterNum > 0 AND durChapterIndex >= totalChapterNum - 1\n            AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)\n        ORDER BY durChapterTime DESC\n        LIMIT 10';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookShelfItem[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookShelfItem(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT bookUrl, name, author, origin, originName,             coverUrl, customCoverUrl, durChapterTitle, durChapterTime,             durChapterPos, latestChapterTitle, latestChapterTime,             lastCheckCount, totalChapterNum, durChapterIndex,             type, `group`, `order`, canUpdate,             ifnull(customIntro, ifnull(listIntro, intro)) as intro, kind, customTag, wordCount         FROM books         WHERE totalChapterNum > 0 AND durChapterIndex >= totalChapterNum - 1 AND canUpdate = 1             AND $PUBLIC_BOOK_FILTER         ORDER BY durChapterTime DESC         LIMIT 10")`
   * `fun flowBookShelfReadFinishedUpdatePreview(): Flow<List<BookShelfItem>>`
   */
  static async flowBookShelfReadFinishedUpdatePreview(context: Context): Promise<BookShelfItem[]> {
    const sql: string = 'SELECT bookUrl, name, author, origin, originName,\n            coverUrl, customCoverUrl, durChapterTitle, durChapterTime,\n            durChapterPos, latestChapterTitle, latestChapterTime,\n            lastCheckCount, totalChapterNum, durChapterIndex,\n            type, `group`, `order`, canUpdate,\n            ifnull(customIntro, ifnull(listIntro, intro)) as intro, kind, customTag, wordCount\n        FROM books\n        WHERE totalChapterNum > 0 AND durChapterIndex >= totalChapterNum - 1 AND canUpdate = 1\n            AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)\n        ORDER BY durChapterTime DESC\n        LIMIT 10';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookShelfItem[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookShelfItem(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT bookUrl, name, author, origin, originName,             coverUrl, customCoverUrl, durChapterTitle, durChapterTime,             durChapterPos, latestChapterTitle, latestChapterTime,             lastCheckCount, totalChapterNum, durChapterIndex,             type, `group`, `order`, canUpdate,             ifnull(customIntro, ifnull(listIntro, intro)) as intro, kind, customTag, wordCount         FROM books         WHERE totalChapterNum > 0 AND durChapterIndex >= totalChapterNum - 1 AND canUpdate = 0             AND $PUBLIC_BOOK_FILTER         ORDER BY durChapterTime DESC         LIMIT 10")`
   * `fun flowBookShelfReadFinishedCompletePreview(): Flow<List<BookShelfItem>>`
   */
  static async flowBookShelfReadFinishedCompletePreview(context: Context): Promise<BookShelfItem[]> {
    const sql: string = 'SELECT bookUrl, name, author, origin, originName,\n            coverUrl, customCoverUrl, durChapterTitle, durChapterTime,\n            durChapterPos, latestChapterTitle, latestChapterTime,\n            lastCheckCount, totalChapterNum, durChapterIndex,\n            type, `group`, `order`, canUpdate,\n            ifnull(customIntro, ifnull(listIntro, intro)) as intro, kind, customTag, wordCount\n        FROM books\n        WHERE totalChapterNum > 0 AND durChapterIndex >= totalChapterNum - 1 AND canUpdate = 0\n            AND (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0)\n        ORDER BY durChapterTime DESC\n        LIMIT 10';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BookShelfItem[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookShelfItem(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT bookUrl, name, author, origin, originName,             coverUrl, customCoverUrl, durChapterTitle, durChapterTime,             durChapterPos, latestChapterTitle, latestChapterTime,             lastCheckCount, totalChapterNum, durChapterIndex,             type, `group`, `order`, canUpdate,             ifnull(customIntro, ifnull(listIntro, intro)) as intro, kind, customTag, wordCount         FROM books         WHERE (`group` & :groupId) > 0             AND ((SELECT isPrivate FROM book_groups WHERE groupId = :groupId) = 1 OR $PUBLIC_BOOK_FILTER)         ORDER BY durChapterTime DESC         LIMIT 10")`
   * `fun flowBookShelfPreviewByUserGroup(groupId: Long): Flow<List<BookShelfItem>>`
   */
  static async flowBookShelfPreviewByUserGroup(context: Context, groupId: number): Promise<BookShelfItem[]> {
    const sql: string = 'SELECT bookUrl, name, author, origin, originName,\n            coverUrl, customCoverUrl, durChapterTitle, durChapterTime,\n            durChapterPos, latestChapterTitle, latestChapterTime,\n            lastCheckCount, totalChapterNum, durChapterIndex,\n            type, `group`, `order`, canUpdate,\n            ifnull(customIntro, ifnull(listIntro, intro)) as intro, kind, customTag, wordCount\n        FROM books\n        WHERE (`group` & ?) > 0\n            AND ((SELECT isPrivate FROM book_groups WHERE groupId = ?) = 1 OR (`group` = 0 OR (`group` & (SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)) = 0))\n        ORDER BY durChapterTime DESC\n        LIMIT 10';
    const args: RdbValue[] = [groupId, groupId];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookShelfItem[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookDao.readBookShelfItem(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT bookUrl FROM books WHERE isPrivate = 1")`
   * `fun flowPrivateBookUrls(): Flow<List<String>>`
   */
  static async flowPrivateBookUrls(context: Context): Promise<(string | undefined)[]> {
    const sql: string = 'SELECT bookUrl FROM books WHERE isPrivate = 1';
    const resultSet = await RdbQuery.query(context, sql);
    try {
      const list: (string | undefined)[] = [];
      while (resultSet.goToNextRow()) {
        list.push(RdbCodec.optionalText(resultSet, 0));
      }
      return list;
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT             CASE WHEN                 COALESCE((SELECT isPrivate FROM books WHERE bookUrl = :bookUrl), 0) = 1                 OR ($PRIVATE_GROUP_MASK                     & COALESCE((SELECT `group` FROM books WHERE bookUrl = :bookUrl), 0)) <> 0             THEN 1 ELSE 0 END AS isPrivate,             COALESCE((SELECT `group` FROM books WHERE bookUrl = :bookUrl), 0) AS groupMask")`
   * `fun privateFacts(bookUrl: String): PrivateBookFacts`
   */
  static async privateFacts(context: Context, bookUrl: string): Promise<PrivateBookFacts> {
    const sql: string = 'SELECT\n            CASE WHEN\n                COALESCE((SELECT isPrivate FROM books WHERE bookUrl = ?), 0) = 1\n                OR ((SELECT COALESCE(SUM(groupId), 0) FROM book_groups WHERE groupId > 0 AND isPrivate = 1)\n                    & COALESCE((SELECT `group` FROM books WHERE bookUrl = ?), 0)) <> 0\n            THEN 1 ELSE 0 END AS isPrivate,\n            COALESCE((SELECT `group` FROM books WHERE bookUrl = ?), 0) AS groupMask';
    const args: RdbValue[] = [bookUrl, bookUrl, bookUrl];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        throw new Error('BookDao.privateFacts: 查询结果为空');
      }
      return BookDao.readPrivateBookFacts(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("UPDATE books SET isPrivate = :isPrivate WHERE bookUrl IN (:bookUrls)")`
   * `suspend fun setBooksPrivate(bookUrls: Set<String>, isPrivate: Boolean)`
   */
  static async setBooksPrivate(context: Context, bookUrls: string[], isPrivate: boolean): Promise<void> {
    const bookUrlsPlaceholders: string = bookUrls.map(() => '?').join(', ');
    const sql: string = 'UPDATE books SET isPrivate = ? WHERE bookUrl IN ' + '(' + bookUrlsPlaceholders + ')';
    const args: RdbValue[] = [isPrivate, ...bookUrls];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insert(vararg book: Book)`
   */
  static async insert(context: Context, book: BookEntity[]): Promise<void> {
    const sql: string = 'insert or replace into `books` (`bookUrl`, `tocUrl`, `origin`, `originName`, `name`, `author`, `kind`, `customTag`, `coverUrl`, `customCoverUrl`, `intro`, `customIntro`, `remark`, `charset`, `type`, `group`, `isPrivate`, `latestChapterTitle`, `latestChapterTime`, `lastCheckTime`, `lastCheckCount`, `totalChapterNum`, `durChapterTitle`, `durChapterIndex`, `durChapterPos`, `durChapterTime`, `wordCount`, `canUpdate`, `disableReadRecord`, `order`, `originOrder`, `variable`, `readConfig`, `syncTime`, `listIntro`, `format`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const row of book) {
        const args: RdbValue[] = [
          row.bookUrl,
          row.tocUrl,
          row.origin,
          row.originName,
          row.name,
          row.author,
          row.kind ?? null,
          row.customTag ?? null,
          row.coverUrl ?? null,
          row.customCoverUrl ?? null,
          row.intro ?? null,
          row.customIntro ?? null,
          row.remark ?? null,
          row.charset ?? null,
          row.type,
          row.group,
          row.isPrivate,
          row.latestChapterTitle ?? null,
          row.latestChapterTime,
          row.lastCheckTime,
          row.lastCheckCount,
          row.totalChapterNum,
          row.durChapterTitle ?? null,
          row.durChapterIndex,
          row.durChapterPos,
          row.durChapterTime,
          row.wordCount ?? null,
          row.canUpdate,
          row.disableReadRecord,
          row.order,
          row.originOrder,
          row.variable ?? null,
          row.readConfig ?? null,
          row.syncTime,
          row.listIntro ?? null,
          row.format,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Update fun update(vararg book: Book)`
   */
  static async update(context: Context, book: BookEntity[]): Promise<void> {
    const sql: string = 'update `books` set `tocUrl` = ?, `origin` = ?, `originName` = ?, `name` = ?, `author` = ?, `kind` = ?, `customTag` = ?, `coverUrl` = ?, `customCoverUrl` = ?, `intro` = ?, `customIntro` = ?, `remark` = ?, `charset` = ?, `type` = ?, `group` = ?, `isPrivate` = ?, `latestChapterTitle` = ?, `latestChapterTime` = ?, `lastCheckTime` = ?, `lastCheckCount` = ?, `totalChapterNum` = ?, `durChapterTitle` = ?, `durChapterIndex` = ?, `durChapterPos` = ?, `durChapterTime` = ?, `wordCount` = ?, `canUpdate` = ?, `disableReadRecord` = ?, `order` = ?, `originOrder` = ?, `variable` = ?, `readConfig` = ?, `syncTime` = ?, `listIntro` = ?, `format` = ? where `bookUrl` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const row of book) {
        const args: RdbValue[] = [
          row.tocUrl,
          row.origin,
          row.originName,
          row.name,
          row.author,
          row.kind ?? null,
          row.customTag ?? null,
          row.coverUrl ?? null,
          row.customCoverUrl ?? null,
          row.intro ?? null,
          row.customIntro ?? null,
          row.remark ?? null,
          row.charset ?? null,
          row.type,
          row.group,
          row.isPrivate,
          row.latestChapterTitle ?? null,
          row.latestChapterTime,
          row.lastCheckTime,
          row.lastCheckCount,
          row.totalChapterNum,
          row.durChapterTitle ?? null,
          row.durChapterIndex,
          row.durChapterPos,
          row.durChapterTime,
          row.wordCount ?? null,
          row.canUpdate,
          row.disableReadRecord,
          row.order,
          row.originOrder,
          row.variable ?? null,
          row.readConfig ?? null,
          row.syncTime,
          row.listIntro ?? null,
          row.format,
          row.bookUrl,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Delete fun delete(vararg book: Book)`
   */
  static async delete(context: Context, book: BookEntity[]): Promise<void> {
    const sql: string = 'delete from `books` where `bookUrl` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const row of book) {
        const args: RdbValue[] = [row.bookUrl];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 本地扩展：只切换「允许更新」一列。
   *
   * 上游 `BookInfoViewModel.toggleCanUpdate` 是改内存 book 再 `saveBook(book)` 整行写回；
   * 本地整行写回会顺带冲掉阅读器正在写的进度，所以走窄 UPDATE。
   */
  static async setCanUpdate(context: Context, bookUrl: string, canUpdate: boolean): Promise<void> {
    const sql: string = 'UPDATE `books` SET `canUpdate` = ? WHERE `bookUrl` = ?';
    const args: RdbValue[] = [canUpdate ? 1 : 0, bookUrl];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 本地扩展：置顶一本书（上游 `BookInfoViewModel.topBook` 的落库部分）。
   *
   * 上游改 order 与 durChapterTime 后整行 `update(book)`；本地窄 UPDATE 两列，
   * 结果等价且不会冲掉并发写入的其它字段。
   */
  static async topBook(context: Context, bookUrl: string, order: number, durChapterTime: number): Promise<void> {
    const sql: string = 'UPDATE `books` SET `order` = ?, `durChapterTime` = ? WHERE `bookUrl` = ?';
    const args: RdbValue[] = [order, durChapterTime, bookUrl];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 本地扩展：拖拽重排后写一本书的 order。
   *
   * 上游 `BookshelfViewModel.saveBookOrder` 逐本改 order 后 `update(book)` 整行写回；
   * 本地窄 UPDATE，避免把并发写入的阅读进度冲掉。
   */
  static async setBookOrder(context: Context, bookUrl: string, order: number): Promise<void> {
    const sql: string = 'UPDATE `books` SET `order` = ? WHERE `bookUrl` = ?';
    const args: RdbValue[] = [order, bookUrl];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 本地扩展：只写一本书的 group 位掩码。
   *
   * 上游 `BookInfoSheets` 的分组多选是改内存 book.group 后整行 `update`；
   * 本地窄 UPDATE，避免冲掉并发写入的阅读进度。
   */
  static async setBookGroup(context: Context, bookUrl: string, group: number): Promise<void> {
    const sql: string = 'UPDATE `books` SET `group` = ? WHERE `bookUrl` = ?';
    const args: RdbValue[] = [group, bookUrl];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 本地扩展：在线目录落库后回写三个计数。
   *
   * 对应上游 `BookChapterList.kt:171-174` 把 lastCheckTime / totalChapterNum /
   * latestChapterTitle 一起写回。上游同样只改这三列（改内存 book 后整行 update），
   * 本地窄 UPDATE 三列以免冲掉阅读进度。
   */
  static async touchTocMeta(context: Context, bookUrl: string, totalChapterNum: number,
    lastCheckTime: number, latestChapterTitle: string): Promise<void> {
    const sql: string = 'UPDATE `books` SET `totalChapterNum` = ?, `lastCheckTime` = ?, ' +
      '`latestChapterTitle` = ? WHERE `bookUrl` = ?';
    const args: RdbValue[] = [totalChapterNum, lastCheckTime, latestChapterTitle, bookUrl];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 本地扩展：无条件写 syncTime。
   *
   * 上游 `BookDao.upSyncTime` 带 `AND syncTime < :syncTime` 条件（只往前推，不往回退）；
   * 本地 `BookRepository.updateBookSyncTime` 的语义是「按传入值直接覆盖」，
   * 备份恢复与 WebDAV 对齐都要能把时间戳改小，所以不能直接换用 DAO 那条。
   */
  static async setSyncTime(context: Context, bookUrl: string, syncTime: number): Promise<void> {
    const sql: string = 'UPDATE `books` SET `syncTime` = ? WHERE `bookUrl` = ?';
    const args: RdbValue[] = [syncTime, bookUrl];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 本地扩展：按主键删一行。
   *
   * 上游 `@Delete fun delete(vararg book: Book)` 要整条实体；本地删书路径手上只有
   * bookUrl，构造一条只剩主键的实体去调它既别扭又容易漏填必填列，故单列一条。
   */
  static async deleteByUrl(context: Context, bookUrl: string): Promise<void> {
    const sql: string = 'DELETE FROM `books` WHERE `bookUrl` = ?';
    const args: RdbValue[] = [bookUrl];
    await RdbQuery.execute(context, sql, args);
  }

  /** 内置分组 id，对齐上游 `BookGroup.kt` 的 `IdRoot` 等常量。 */
  private static readonly GROUP_ID_ROOT: number = -100;
  private static readonly GROUP_ID_ALL: number = -1;
  private static readonly GROUP_ID_LOCAL: number = -2;
  private static readonly GROUP_ID_AUDIO: number = -3;
  private static readonly GROUP_ID_NET_NONE: number = -4;
  private static readonly GROUP_ID_LOCAL_NONE: number = -5;
  private static readonly GROUP_ID_MANGA: number = -7;
  private static readonly GROUP_ID_TEXT: number = -8;
  private static readonly GROUP_ID_ERROR: number = -11;
  private static readonly GROUP_ID_READING: number = -20;
  private static readonly GROUP_ID_UNREAD: number = -21;
  private static readonly GROUP_ID_READ_FINISHED: number = -22;
  private static readonly GROUP_ID_READ_FINISHED_UPDATE: number = -23;
  private static readonly GROUP_ID_READ_FINISHED_COMPLETE: number = -24;
  /** `BookType.notShelf`：不在书架的书，书架视图一律剔除。 */
  private static readonly BOOK_TYPE_NOT_SHELF: number = 1024;


  /**
   * 上游 `BookDao.kt:42-62` `fun flowByGroup(groupId: Long)`：
   * 按内置分组 id 分派到 14 个具体查询，再剔除不在书架的书（`filterNot { it.isNotShelf }`）。
   */
  static async flowByGroup(context: Context, groupId: number): Promise<BookEntity[]> {
    let list: BookEntity[] = [];
    if (groupId === BookDao.GROUP_ID_ROOT) {
      list = await BookDao.flowRoot(context);
    } else if (groupId === BookDao.GROUP_ID_ALL) {
      list = await BookDao.flowAll(context);
    } else if (groupId === BookDao.GROUP_ID_LOCAL) {
      list = await BookDao.flowLocal(context);
    } else if (groupId === BookDao.GROUP_ID_AUDIO) {
      list = await BookDao.flowAudio(context);
    } else if (groupId === BookDao.GROUP_ID_NET_NONE) {
      list = await BookDao.flowNetNoGroup(context);
    } else if (groupId === BookDao.GROUP_ID_LOCAL_NONE) {
      list = await BookDao.flowLocalNoGroup(context);
    } else if (groupId === BookDao.GROUP_ID_MANGA) {
      list = await BookDao.flowManga(context);
    } else if (groupId === BookDao.GROUP_ID_TEXT) {
      list = await BookDao.flowText(context);
    } else if (groupId === BookDao.GROUP_ID_ERROR) {
      list = await BookDao.flowUpdateError(context);
    } else if (groupId === BookDao.GROUP_ID_UNREAD) {
      list = await BookDao.flowUnread(context);
    } else if (groupId === BookDao.GROUP_ID_READING) {
      list = await BookDao.flowReading(context);
    } else if (groupId === BookDao.GROUP_ID_READ_FINISHED) {
      list = await BookDao.flowReadFinished(context);
    } else if (groupId === BookDao.GROUP_ID_READ_FINISHED_UPDATE) {
      list = await BookDao.flowReadFinishedUpdate(context);
    } else if (groupId === BookDao.GROUP_ID_READ_FINISHED_COMPLETE) {
      list = await BookDao.flowReadFinishedComplete(context);
    } else {
      list = await BookDao.flowByUserGroup(context, groupId);
    }
    return list.filter((item: BookEntity) => (item.type & BookDao.BOOK_TYPE_NOT_SHELF) === 0);
  }

  /**
   * 上游 `BookDao.kt:64-84` `fun flowBookShelfByGroup(groupId: Long)`：
   * 按内置分组 id 分派到 14 个书架查询，再剔除不在书架的书。
   */
  static async flowBookShelfByGroup(context: Context, groupId: number): Promise<BookShelfItem[]> {
    let list: BookShelfItem[] = [];
    if (groupId === BookDao.GROUP_ID_ROOT) {
      list = await BookDao.flowBookShelfRoot(context);
    } else if (groupId === BookDao.GROUP_ID_ALL) {
      list = await BookDao.flowBookShelf(context);
    } else if (groupId === BookDao.GROUP_ID_LOCAL) {
      list = await BookDao.flowBookShelfLocal(context);
    } else if (groupId === BookDao.GROUP_ID_AUDIO) {
      list = await BookDao.flowBookShelfAudio(context);
    } else if (groupId === BookDao.GROUP_ID_NET_NONE) {
      list = await BookDao.flowBookShelfNetNoGroup(context);
    } else if (groupId === BookDao.GROUP_ID_LOCAL_NONE) {
      list = await BookDao.flowBookShelfLocalNoGroup(context);
    } else if (groupId === BookDao.GROUP_ID_MANGA) {
      list = await BookDao.flowBookShelfManga(context);
    } else if (groupId === BookDao.GROUP_ID_TEXT) {
      list = await BookDao.flowBookShelfText(context);
    } else if (groupId === BookDao.GROUP_ID_ERROR) {
      list = await BookDao.flowBookShelfUpdateError(context);
    } else if (groupId === BookDao.GROUP_ID_UNREAD) {
      list = await BookDao.flowBookShelfUnread(context);
    } else if (groupId === BookDao.GROUP_ID_READING) {
      list = await BookDao.flowBookShelfReading(context);
    } else if (groupId === BookDao.GROUP_ID_READ_FINISHED) {
      list = await BookDao.flowBookShelfReadFinished(context);
    } else if (groupId === BookDao.GROUP_ID_READ_FINISHED_UPDATE) {
      list = await BookDao.flowBookShelfReadFinishedUpdate(context);
    } else if (groupId === BookDao.GROUP_ID_READ_FINISHED_COMPLETE) {
      list = await BookDao.flowBookShelfReadFinishedComplete(context);
    } else {
      list = await BookDao.flowBookShelfByUserGroup(context, groupId);
    }
    return list.filter((item: BookShelfItem) => (item.type & BookDao.BOOK_TYPE_NOT_SHELF) === 0);
  }

  /**
   * 上游 `BookDao.kt:907-927` `fun flowGroupPreview(groupId: Long)`：
   * 按内置分组 id 分派到 14 个预览查询，再剔除不在书架的书。
   */
  static async flowGroupPreview(context: Context, groupId: number): Promise<BookShelfItem[]> {
    let list: BookShelfItem[] = [];
    if (groupId === BookDao.GROUP_ID_ROOT) {
      list = await BookDao.flowBookShelfRootPreview(context);
    } else if (groupId === BookDao.GROUP_ID_ALL) {
      list = await BookDao.flowBookShelfPreview(context);
    } else if (groupId === BookDao.GROUP_ID_LOCAL) {
      list = await BookDao.flowBookShelfLocalPreview(context);
    } else if (groupId === BookDao.GROUP_ID_AUDIO) {
      list = await BookDao.flowBookShelfAudioPreview(context);
    } else if (groupId === BookDao.GROUP_ID_NET_NONE) {
      list = await BookDao.flowBookShelfNetNoGroupPreview(context);
    } else if (groupId === BookDao.GROUP_ID_LOCAL_NONE) {
      list = await BookDao.flowBookShelfLocalNoGroupPreview(context);
    } else if (groupId === BookDao.GROUP_ID_MANGA) {
      list = await BookDao.flowBookShelfMangaPreview(context);
    } else if (groupId === BookDao.GROUP_ID_TEXT) {
      list = await BookDao.flowBookShelfTextPreview(context);
    } else if (groupId === BookDao.GROUP_ID_ERROR) {
      list = await BookDao.flowBookShelfUpdateErrorPreview(context);
    } else if (groupId === BookDao.GROUP_ID_UNREAD) {
      list = await BookDao.flowBookShelfUnreadPreview(context);
    } else if (groupId === BookDao.GROUP_ID_READING) {
      list = await BookDao.flowBookShelfReadingPreview(context);
    } else if (groupId === BookDao.GROUP_ID_READ_FINISHED) {
      list = await BookDao.flowBookShelfReadFinishedPreview(context);
    } else if (groupId === BookDao.GROUP_ID_READ_FINISHED_UPDATE) {
      list = await BookDao.flowBookShelfReadFinishedUpdatePreview(context);
    } else if (groupId === BookDao.GROUP_ID_READ_FINISHED_COMPLETE) {
      list = await BookDao.flowBookShelfReadFinishedCompletePreview(context);
    } else {
      list = await BookDao.flowBookShelfPreviewByUserGroup(context, groupId);
    }
    return list.filter((item: BookShelfItem) => (item.type & BookDao.BOOK_TYPE_NOT_SHELF) === 0);
  }

  /**
   * 上游 `BookDao.kt:824-827` `fun replace(oldBook: Book, newBook: Book)`：
   * 先删旧行再插新行，包一个事务。
   */
  static async replace(context: Context, oldBook: BookEntity, newBook: BookEntity): Promise<void> {
    await RdbQuery.inTransaction(context, async () => {
      await BookDao.delete(context, [oldBook]);
      await BookDao.insert(context, [newBook]);
    });
  }

  /**
   * 上游 `BookDao.kt:829-835` `@Transaction fun replaceAll(books: List<Book>)`：
   * 清表后整批写回，空列表时只清表。
   */
  static async replaceAll(context: Context, books: BookEntity[]): Promise<void> {
    await RdbQuery.inTransaction(context, async () => {
      await BookDao.deleteAll(context);
      if (books.length > 0) {
        await BookDao.insert(context, books);
      }
    });
  }

  private static readBookEntity(resultSet: relationalStore.ResultSet): BookEntity {
    return {
      bookUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookUrl')),
      tocUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'tocUrl')),
      origin: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'origin')),
      originName: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'originName')),
      name: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name')),
      author: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'author')),
      kind: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'kind')) ?? null,
      customTag: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'customTag')) ?? null,
      coverUrl: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'coverUrl')) ?? null,
      customCoverUrl: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'customCoverUrl')) ?? null,
      intro: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'intro')) ?? null,
      customIntro: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'customIntro')) ?? null,
      remark: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'remark')) ?? null,
      charset: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'charset')) ?? null,
      type: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'type')),
      group: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'group')),
      isPrivate: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'isPrivate')),
      latestChapterTitle: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'latestChapterTitle')) ?? null,
      latestChapterTime: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'latestChapterTime')),
      lastCheckTime: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'lastCheckTime')),
      lastCheckCount: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'lastCheckCount')),
      totalChapterNum: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'totalChapterNum')),
      durChapterTitle: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'durChapterTitle')) ?? null,
      durChapterIndex: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'durChapterIndex')),
      durChapterPos: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'durChapterPos')),
      durChapterTime: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'durChapterTime')),
      wordCount: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'wordCount')) ?? null,
      canUpdate: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'canUpdate')),
      disableReadRecord: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'disableReadRecord')),
      order: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'order')),
      originOrder: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'originOrder')),
      variable: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'variable')) ?? null,
      readConfig: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'readConfig')) ?? null,
      syncTime: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'syncTime')),
      listIntro: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'listIntro')) ?? null,
      format: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'format')),
    };
  }
  private static readBookShelfItem(resultSet: relationalStore.ResultSet): BookShelfItem {
    return {
      bookUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookUrl')),
      name: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name')),
      author: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'author')),
      origin: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'origin')),
      originName: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'originName')),
      coverUrl: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'coverUrl')) ?? null,
      customCoverUrl: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'customCoverUrl')) ?? null,
      durChapterTitle: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'durChapterTitle')) ?? null,
      durChapterTime: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'durChapterTime')),
      durChapterPos: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'durChapterPos')),
      latestChapterTitle: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'latestChapterTitle')) ?? null,
      latestChapterTime: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'latestChapterTime')),
      lastCheckCount: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'lastCheckCount')),
      totalChapterNum: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'totalChapterNum')),
      durChapterIndex: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'durChapterIndex')),
      type: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'type')),
      group: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'group')),
      order: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'order')),
      canUpdate: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'canUpdate')),
      intro: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'intro')) ?? null,
      kind: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'kind')) ?? null,
      customTag: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'customTag')) ?? null,
      wordCount: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'wordCount')) ?? null,
    };
  }
  private static readBookSource(resultSet: relationalStore.ResultSet): BookSource {
    return {
      bookSourceUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookSourceUrl')),
      bookSourceName: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookSourceName')),
      bookSourceGroup: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'bookSourceGroup')),
      bookSourceType: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'bookSourceType')),
      bookUrlPattern: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'bookUrlPattern')),
      customOrder: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'customOrder')),
      enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled')),
      enabledExplore: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabledExplore')),
      jsLib: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'jsLib')),
      enabledCookieJar: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'enabledCookieJar')) === undefined ? null : RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'enabledCookieJar')) !== 0,
      concurrentRate: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'concurrentRate')),
      header: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'header')),
      loginUrl: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'loginUrl')),
      loginUi: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'loginUi')),
      loginCheckJs: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'loginCheckJs')),
      coverDecodeJs: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'coverDecodeJs')),
      bookSourceComment: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'bookSourceComment')),
      variableComment: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'variableComment')),
      lastUpdateTime: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'lastUpdateTime')),
      respondTime: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'respondTime')),
      weight: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'weight')),
      exploreUrl: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'exploreUrl')),
      exploreScreen: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'exploreScreen')),
      ruleExplore: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'ruleExplore')),
      searchUrl: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'searchUrl')),
      ruleSearch: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'ruleSearch')),
      ruleBookInfo: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'ruleBookInfo')),
      ruleToc: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'ruleToc')),
      ruleContent: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'ruleContent')),
      ruleReview: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'ruleReview')),
      eventListener: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'eventListener')),
      customButton: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'customButton')),
      homepageModules: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'homepageModules')),
    };
  }
  private static readCacheableBook(resultSet: relationalStore.ResultSet): CacheableBook {
    return {
      bookUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookUrl')),
      isLocal: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'isLocal')),
      isAudio: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'isAudio')),
      durChapterIndex: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'durChapterIndex')),
      lastChapterIndex: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'lastChapterIndex')),
    };
  }
  private static readGroupBookCount(resultSet: relationalStore.ResultSet): GroupBookCount {
    return {
      groupId: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'groupId')),
      count: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'count')),
    };
  }
  private static readPrivateBookFacts(resultSet: relationalStore.ResultSet): PrivateBookFacts {
    return {
      isPrivate: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'isPrivate')),
      groupMask: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'groupMask')),
    };
  }
  private static readShelfBookSummary(resultSet: relationalStore.ResultSet): ShelfBookSummary {
    return {
      bookUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookUrl')),
      name: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name')),
      author: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'author')),
      coverUrl: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'coverUrl')) ?? null,
      customCoverUrl: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'customCoverUrl')) ?? null,
      origin: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'origin')),
      originName: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'originName')),
      totalChapterNum: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'totalChapterNum')),
      latestChapterTitle: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'latestChapterTitle')) ?? null,
      durChapterTime: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'durChapterTime')),
    };
  }
}
