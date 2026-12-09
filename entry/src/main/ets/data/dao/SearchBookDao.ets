/**
 * 上游 `data/dao/SearchBookDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { SearchBook } from '../entities/SearchBook';

export class SearchBookDao {
  /**
   * 上游 `@Query("select * from searchBooks where bookUrl = :bookUrl")`
   * `fun getSearchBook(bookUrl: String): SearchBook?`
   */
  static async getSearchBook(context: Context, bookUrl: string): Promise<SearchBook | undefined> {
    const sql: string = 'select * from searchBooks where bookUrl = ?';
    const args: RdbValue[] = [bookUrl];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return SearchBookDao.readSearchBook(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select * from searchBooks where name = :name and author = :author and origin in (select bookSourceUrl from book_sources) order by originOrder limit 1")`
   * `fun getFirstByNameAuthor(name: String, author: String): SearchBook?`
   */
  static async getFirstByNameAuthor(context: Context, name: string, author: string): Promise<SearchBook | undefined> {
    const sql: string = 'select * from searchBooks where name = ? and author = ? and origin in (select bookSourceUrl from book_sources) order by originOrder limit 1';
    const args: RdbValue[] = [name, author];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return SearchBookDao.readSearchBook(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select t1.name, t1.author, t1.origin, t1.originName, t1.coverUrl, t1.bookUrl,          t1.type, t1.time, t1.intro, t1.kind, t1.latestChapterTitle, t1.tocUrl, t1.variable,          t1.wordCount, t2.customOrder as originOrder, t1.chapterWordCountText, t1.respondTime, t1.chapterWordCount         from searchBooks as t1 inner join book_sources as t2          on t1.origin = t2.bookSourceUrl          where t1.name = :name and t1.author like '%'||:author||'%'          and t2.enabled = 1         and (:sourceGroup = "" or t2.bookSourceGroup like '%'||:sourceGroup||'%')         order by t2.customOrder")`
   * `fun changeSourceByGroup(name: String, author: String, sourceGroup: String): List<SearchBook>`
   */
  static async changeSourceByGroup(context: Context, name: string, author: string, sourceGroup: string): Promise<SearchBook[]> {
    const sql: string = 'select t1.name, t1.author, t1.origin, t1.originName, t1.coverUrl, t1.bookUrl, \n        t1.type, t1.time, t1.intro, t1.kind, t1.latestChapterTitle, t1.tocUrl, t1.variable, \n        t1.wordCount, t2.customOrder as originOrder, t1.chapterWordCountText, t1.respondTime, t1.chapterWordCount\n        from searchBooks as t1 inner join book_sources as t2 \n        on t1.origin = t2.bookSourceUrl \n        where t1.name = ? and t1.author like \'%\'||?||\'%\' \n        and t2.enabled = 1\n        and (? = "" or t2.bookSourceGroup like \'%\'||?||\'%\')\n        order by t2.customOrder';
    const args: RdbValue[] = [name, author, sourceGroup, sourceGroup];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: SearchBook[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(SearchBookDao.readSearchBook(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select t1.name, t1.author, t1.origin, t1.originName, t1.coverUrl, t1.bookUrl,          t1.type, t1.time, t1.intro, t1.kind, t1.latestChapterTitle, t1.tocUrl, t1.variable,          t1.wordCount, t2.customOrder as originOrder, t1.chapterWordCountText, t1.respondTime, t1.chapterWordCount         from searchBooks as t1 inner join book_sources as t2          on t1.origin = t2.bookSourceUrl          where t1.name = :name and t1.author like '%'||:author||'%'         and (:sourceGroup = "" or t2.bookSourceGroup like '%'||:sourceGroup||'%')         and (originName like '%'||:key||'%' or t1.latestChapterTitle like '%'||:key||'%')         and t2.enabled = 1          order by t2.customOrder")`
   * `fun changeSourceSearch( name: String, author: String, key: String, sourceGroup: String ): List<SearchBook>`
   */
  static async changeSourceSearch(context: Context, name: string, author: string, key: string, sourceGroup: string): Promise<SearchBook[]> {
    const sql: string = 'select t1.name, t1.author, t1.origin, t1.originName, t1.coverUrl, t1.bookUrl, \n        t1.type, t1.time, t1.intro, t1.kind, t1.latestChapterTitle, t1.tocUrl, t1.variable, \n        t1.wordCount, t2.customOrder as originOrder, t1.chapterWordCountText, t1.respondTime, t1.chapterWordCount\n        from searchBooks as t1 inner join book_sources as t2 \n        on t1.origin = t2.bookSourceUrl \n        where t1.name = ? and t1.author like \'%\'||?||\'%\'\n        and (? = "" or t2.bookSourceGroup like \'%\'||?||\'%\')\n        and (originName like \'%\'||?||\'%\' or t1.latestChapterTitle like \'%\'||?||\'%\')\n        and t2.enabled = 1 \n        order by t2.customOrder';
    const args: RdbValue[] = [name, author, sourceGroup, sourceGroup, key, key];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: SearchBook[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(SearchBookDao.readSearchBook(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select t1.name, t1.author, t1.origin, t1.originName, t1.coverUrl, t1.bookUrl,          t1.type, t1.time, t1.intro, t1.kind, t1.latestChapterTitle, t1.tocUrl, t1.variable,          t1.wordCount, t2.customOrder as originOrder, t1.chapterWordCountText, t1.respondTime, t1.chapterWordCount         from searchBooks as t1 inner join book_sources as t2          on t1.origin = t2.bookSourceUrl          where t1.name = :name and t1.author = :author and t1.coverUrl is not null and t1.coverUrl <> '' and t2.enabled = 1         order by t2.customOrder")`
   * `fun getEnableHasCover(name: String, author: String): List<SearchBook>`
   */
  static async getEnableHasCover(context: Context, name: string, author: string): Promise<SearchBook[]> {
    const sql: string = 'select t1.name, t1.author, t1.origin, t1.originName, t1.coverUrl, t1.bookUrl, \n        t1.type, t1.time, t1.intro, t1.kind, t1.latestChapterTitle, t1.tocUrl, t1.variable, \n        t1.wordCount, t2.customOrder as originOrder, t1.chapterWordCountText, t1.respondTime, t1.chapterWordCount\n        from searchBooks as t1 inner join book_sources as t2 \n        on t1.origin = t2.bookSourceUrl \n        where t1.name = ? and t1.author = ? and t1.coverUrl is not null and t1.coverUrl <> \'\' and t2.enabled = 1\n        order by t2.customOrder';
    const args: RdbValue[] = [name, author];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: SearchBook[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(SearchBookDao.readSearchBook(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("delete from searchBooks where name = :name and author = :author")`
   * `fun clear(name: String, author: String)`
   */
  static async clear(context: Context, name: string, author: string): Promise<void> {
    const sql: string = 'delete from searchBooks where name = ? and author = ?';
    const args: RdbValue[] = [name, author];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("delete from searchBooks where time < :time")`
   * `fun clearExpired(time: Long)`
   */
  static async clearExpired(context: Context, time: number): Promise<void> {
    const sql: string = 'delete from searchBooks where time < ?';
    const args: RdbValue[] = [time];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insert(vararg searchBook: SearchBook)`
   */
  static async insert(context: Context, searchBook: SearchBook[]): Promise<void> {
    const sql: string = 'insert or replace into `searchBooks` (`bookUrl`, `origin`, `originName`, `type`, `name`, `author`, `kind`, `coverUrl`, `intro`, `wordCount`, `latestChapterTitle`, `tocUrl`, `time`, `variable`, `originOrder`, `chapterWordCountText`, `chapterWordCount`, `respondTime`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of searchBook) {
        const args: RdbValue[] = [
          item.bookUrl,
          item.origin,
          item.originName,
          item.type,
          item.name,
          item.author,
          item.kind ?? null,
          item.coverUrl ?? null,
          item.intro ?? null,
          item.wordCount ?? null,
          item.latestChapterTitle ?? null,
          item.tocUrl,
          item.time,
          item.variable ?? null,
          item.originOrder,
          item.chapterWordCountText ?? null,
          item.chapterWordCount,
          item.respondTime,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insert(searchBooks: List<SearchBook>)`
   */
  static async insertAll(context: Context, searchBooks: SearchBook[]): Promise<void> {
    const sql: string = 'insert or replace into `searchBooks` (`bookUrl`, `origin`, `originName`, `type`, `name`, `author`, `kind`, `coverUrl`, `intro`, `wordCount`, `latestChapterTitle`, `tocUrl`, `time`, `variable`, `originOrder`, `chapterWordCountText`, `chapterWordCount`, `respondTime`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of searchBooks) {
        const args: RdbValue[] = [
          item.bookUrl,
          item.origin,
          item.originName,
          item.type,
          item.name,
          item.author,
          item.kind ?? null,
          item.coverUrl ?? null,
          item.intro ?? null,
          item.wordCount ?? null,
          item.latestChapterTitle ?? null,
          item.tocUrl,
          item.time,
          item.variable ?? null,
          item.originOrder,
          item.chapterWordCountText ?? null,
          item.chapterWordCount,
          item.respondTime,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Update fun update(vararg searchBook: SearchBook)`
   */
  static async update(context: Context, searchBook: SearchBook[]): Promise<void> {
    const sql: string = 'update `searchBooks` set `origin` = ?, `originName` = ?, `type` = ?, `name` = ?, `author` = ?, `kind` = ?, `coverUrl` = ?, `intro` = ?, `wordCount` = ?, `latestChapterTitle` = ?, `tocUrl` = ?, `time` = ?, `variable` = ?, `originOrder` = ?, `chapterWordCountText` = ?, `chapterWordCount` = ?, `respondTime` = ? where `bookUrl` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of searchBook) {
        const args: RdbValue[] = [
          item.origin,
          item.originName,
          item.type,
          item.name,
          item.author,
          item.kind ?? null,
          item.coverUrl ?? null,
          item.intro ?? null,
          item.wordCount ?? null,
          item.latestChapterTitle ?? null,
          item.tocUrl,
          item.time,
          item.variable ?? null,
          item.originOrder,
          item.chapterWordCountText ?? null,
          item.chapterWordCount,
          item.respondTime,
          item.bookUrl,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Delete fun delete(vararg searchBook: SearchBook)`
   */
  static async delete(context: Context, searchBook: SearchBook[]): Promise<void> {
    const sql: string = 'delete from `searchBooks` where `bookUrl` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of searchBook) {
        const args: RdbValue[] = [item.bookUrl];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 本地扩展（上游 `SearchBookDao` 没有）：清空整表。
   *
   * 上游的「整表替换」是在 ViewModel 里调 `deleteAll` 之类的派生方法，
   * 本地仓储的 save / restore / import 路径统一走「先清空再逐条写」，
   * 需要一条明确的清空语句（而不是在仓储里裸写 SQL）。
   */
  static async deleteAll(context: Context): Promise<void> {
    const sql: string = 'delete from `searchBooks`';
    await RdbQuery.execute(context, sql);
  }

  private static readSearchBook(resultSet: relationalStore.ResultSet): SearchBook {
    return {
      bookUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookUrl')),
      origin: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'origin')),
      originName: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'originName')),
      type: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'type')),
      name: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name')),
      author: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'author')),
      kind: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'kind')) ?? null,
      coverUrl: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'coverUrl')) ?? null,
      intro: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'intro')) ?? null,
      wordCount: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'wordCount')) ?? null,
      latestChapterTitle: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'latestChapterTitle')) ?? null,
      tocUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'tocUrl')),
      time: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'time')),
      variable: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'variable')) ?? null,
      originOrder: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'originOrder')),
      chapterWordCountText: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'chapterWordCountText')) ?? null,
      chapterWordCount: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'chapterWordCount')),
      respondTime: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'respondTime')),
    };
  }
}
