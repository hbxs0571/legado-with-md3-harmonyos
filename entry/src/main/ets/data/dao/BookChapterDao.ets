/**
 * 上游 `data/dao/BookChapterDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { BookChapterCacheInfo } from '../entities/BookChapterCacheInfo';
import { BookChapter } from '../../model/Book';

export class BookChapterDao {
  /**
   * 上游 `@Query("SELECT * FROM chapters where bookUrl = :bookUrl and title like '%'||:key||'%' order by `index`")`
   * `fun search(bookUrl: String, key: String): List<BookChapter>`
   */
  static async search(context: Context, bookUrl: string, key: string): Promise<BookChapter[]> {
    const sql: string = 'SELECT * FROM chapters where bookUrl = ? and title like \'%\'||?||\'%\' order by `index`';
    const args: RdbValue[] = [bookUrl, key];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookChapter[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookChapterDao.readBookChapter(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM chapters where bookUrl = :bookUrl and `index` >= :start and `index` <= :end and title like '%'||:key||'%' order by `index`")`
   * `fun search(bookUrl: String, key: String, start: Int, end: Int): List<BookChapter>`
   */
  static async searchInRange(context: Context, bookUrl: string, key: string, start: number, end: number): Promise<BookChapter[]> {
    const sql: string = 'SELECT * FROM chapters where bookUrl = ? and `index` >= ? and `index` <= ? and title like \'%\'||?||\'%\' order by `index`';
    const args: RdbValue[] = [bookUrl, start, end, key];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookChapter[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookChapterDao.readBookChapter(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from chapters where bookUrl = :bookUrl order by `index`")`
   * `fun getChapterList(bookUrl: String): List<BookChapter>`
   */
  static async getChapterList(context: Context, bookUrl: string): Promise<BookChapter[]> {
    const sql: string = 'select * from chapters where bookUrl = ? order by `index`';
    const args: RdbValue[] = [bookUrl];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookChapter[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookChapterDao.readBookChapter(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select url, title, isVolume, `index` from chapters where bookUrl = :bookUrl order by `index`")`
   * `fun getChapterCacheInfoList(bookUrl: String): List<BookChapterCacheInfo>`
   */
  static async getChapterCacheInfoList(context: Context, bookUrl: string): Promise<BookChapterCacheInfo[]> {
    const sql: string = 'select url, title, isVolume, `index` from chapters where bookUrl = ? order by `index`';
    const args: RdbValue[] = [bookUrl];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookChapterCacheInfo[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookChapterDao.readBookChapterCacheInfo(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from chapters where bookUrl = :bookUrl order by `index`")`
   * `fun getChapterListFlow(bookUrl: String): Flow<List<BookChapter>>`
   */
  static async getChapterListFlow(context: Context, bookUrl: string): Promise<BookChapter[]> {
    const sql: string = 'select * from chapters where bookUrl = ? order by `index`';
    const args: RdbValue[] = [bookUrl];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookChapter[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookChapterDao.readBookChapter(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from chapters where bookUrl = :bookUrl and `index` >= :start and `index` <= :end order by `index`")`
   * `fun getChapterList(bookUrl: String, start: Int, end: Int): List<BookChapter>`
   */
  static async getChapterListInRange(context: Context, bookUrl: string, start: number, end: number): Promise<BookChapter[]> {
    const sql: string = 'select * from chapters where bookUrl = ? and `index` >= ? and `index` <= ? order by `index`';
    const args: RdbValue[] = [bookUrl, start, end];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookChapter[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookChapterDao.readBookChapter(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from chapters where bookUrl = :bookUrl and `index` = :index")`
   * `fun getChapter(bookUrl: String, index: Int): BookChapter?`
   */
  static async getChapterByIndex(context: Context, bookUrl: string, index: number): Promise<BookChapter | undefined> {
    const sql: string = 'select * from chapters where bookUrl = ? and `index` = ?';
    const args: RdbValue[] = [bookUrl, index];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return BookChapterDao.readBookChapter(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select * from chapters where bookUrl = :bookUrl and `title` = :title")`
   * `fun getChapter(bookUrl: String, title: String): BookChapter?`
   */
  static async getChapterByIndex_36(context: Context, bookUrl: string, title: string): Promise<BookChapter | undefined> {
    const sql: string = 'select * from chapters where bookUrl = ? and `title` = ?';
    const args: RdbValue[] = [bookUrl, title];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return BookChapterDao.readBookChapter(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select count(url) from chapters where bookUrl = :bookUrl")`
   * `fun getChapterCount(bookUrl: String): Int`
   */
  static async getChapterCount(context: Context, bookUrl: string): Promise<number> {
    const sql: string = 'select count(url) from chapters where bookUrl = ?';
    const args: RdbValue[] = [bookUrl];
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
   * 上游 `@Query("select count(url) from chapters where bookUrl = :bookUrl and isVolume = 1")`
   * `fun getVolumeCount(bookUrl: String): Int`
   */
  static async getVolumeCount(context: Context, bookUrl: string): Promise<number> {
    const sql: string = 'select count(url) from chapters where bookUrl = ? and isVolume = 1';
    const args: RdbValue[] = [bookUrl];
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
   * 上游 `@Query("delete from chapters where bookUrl = :bookUrl")`
   * `fun delByBook(bookUrl: String)`
   */
  static async delByBook(context: Context, bookUrl: string): Promise<void> {
    const sql: string = 'delete from chapters where bookUrl = ?';
    const args: RdbValue[] = [bookUrl];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("update chapters set wordCount = :wordCount where bookUrl = :bookUrl and url = :url")`
   * `fun upWordCount(bookUrl: String, url: String, wordCount: String)`
   */
  static async upWordCount(context: Context, bookUrl: string, url: string, wordCount: string): Promise<void> {
    const sql: string = 'update chapters set wordCount = ? where bookUrl = ? and url = ?';
    const args: RdbValue[] = [wordCount, bookUrl, url];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("update chapters set start = start + :diff, end = end + :diff where bookUrl = :bookUrl and `index` > :index")`
   * `fun updateOffsets(bookUrl: String, index: Int, diff: Long)`
   */
  static async updateOffsets(context: Context, bookUrl: string, index: number, diff: number): Promise<void> {
    const sql: string = 'update chapters set start = start + ?, end = end + ? where bookUrl = ? and `index` > ?';
    const args: RdbValue[] = [diff, diff, bookUrl, index];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("SELECT title FROM chapters          WHERE bookUrl = :bookUrl          AND `index` = :chapterIndex")`
   * `suspend fun getChapterTitleByUrlAndIndex(bookUrl: String, chapterIndex: Int): String?`
   */
  static async getChapterTitleByUrlAndIndex(context: Context, bookUrl: string, chapterIndex: number): Promise<string | undefined> {
    const sql: string = 'SELECT title FROM chapters \n        WHERE bookUrl = ? \n        AND `index` = ?';
    const args: RdbValue[] = [bookUrl, chapterIndex];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return RdbCodec.optionalText(resultSet, 0);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insert(vararg bookChapter: BookChapter)`
   */
  static async insert(context: Context, bookChapter: BookChapter[]): Promise<void> {
    const sql: string = 'insert or replace into `chapters` (`url`, `title`, `isVolume`, `tocLevel`, `baseUrl`, `bookUrl`, `index`, `isVip`, `isPay`, `resourceUrl`, `tag`, `wordCount`, `start`, `end`, `startFragmentId`, `endFragmentId`, `variable`, `reviewImg`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of bookChapter) {
        const args: RdbValue[] = [
          item.url,
          item.title,
          item.isVolume,
          item.tocLevel,
          item.baseUrl === undefined ? '' : item.baseUrl,
          item.bookUrl,
          item.index,
          item.isVip === undefined ? false : item.isVip,
          item.isPay === undefined ? false : item.isPay,
          item.resourceUrl ?? null,
          item.tag ?? null,
          item.wordCount ?? null,
          item.start ?? null,
          item.end ?? null,
          item.startFragmentId ?? null,
          item.endFragmentId ?? null,
          item.variable ?? null,
          item.reviewImg ?? null,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Update fun update(vararg bookChapter: BookChapter)`
   */
  static async update(context: Context, bookChapter: BookChapter[]): Promise<void> {
    const sql: string = 'update `chapters` set `title` = ?, `isVolume` = ?, `tocLevel` = ?, `baseUrl` = ?, `index` = ?, `isVip` = ?, `isPay` = ?, `resourceUrl` = ?, `tag` = ?, `wordCount` = ?, `start` = ?, `end` = ?, `startFragmentId` = ?, `endFragmentId` = ?, `variable` = ?, `reviewImg` = ? where `url` = ? and `bookUrl` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of bookChapter) {
        const args: RdbValue[] = [
          item.title,
          item.isVolume,
          item.tocLevel,
          item.baseUrl === undefined ? '' : item.baseUrl,
          item.index,
          item.isVip === undefined ? false : item.isVip,
          item.isPay === undefined ? false : item.isPay,
          item.resourceUrl ?? null,
          item.tag ?? null,
          item.wordCount ?? null,
          item.start ?? null,
          item.end ?? null,
          item.startFragmentId ?? null,
          item.endFragmentId ?? null,
          item.variable ?? null,
          item.reviewImg ?? null,
          item.url,
          item.bookUrl,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 本地扩展：分批多行 INSERT，列清单与 `insert` 完全一致。
   *
   * 上游 `@Insert(vararg)` 由 Room 内部批量执行；本地 `insert` 是事务内逐条 execute，
   * 整本目录 1362 章要 1362 次调用（导入卡顿 E-028 的成因之一）。这里按批拼多行
   * VALUES，把往返次数降到 1/50，绑定值总数 50 × 18 = 900，低于 SQLite 999 上限。
   *
   * 不用 relationalStore 的 batchInsert：它按 ValuesBucket 的键拼 SQL 且不加反引号，
   * 而 chapters 有个列叫 index（SQLite 关键字），拼出来直接报语法错且不抛异常。
   */
  static async insertBatched(context: Context, bookChapter: BookChapter[], batchSize: number): Promise<void> {
    const columns: string = '`url`, `title`, `isVolume`, `tocLevel`, `baseUrl`, `bookUrl`, ' +
      '`index`, `isVip`, `isPay`, `resourceUrl`, `tag`, `wordCount`, `start`, `end`, ' +
      '`startFragmentId`, `endFragmentId`, `variable`, `reviewImg`';
    const size: number = batchSize > 0 ? batchSize : 50;
    await RdbQuery.inTransaction(context, async () => {
      for (let offset = 0; offset < bookChapter.length; offset += size) {
        const end: number = Math.min(offset + size, bookChapter.length);
        const placeholders: string[] = [];
        const args: RdbValue[] = [];
        for (let index = offset; index < end; index++) {
          placeholders.push('(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)');
          const item: BookChapter = bookChapter[index];
          args.push(item.url);
          args.push(item.title);
          args.push(item.isVolume);
          args.push(item.tocLevel);
          args.push(item.baseUrl === undefined ? '' : item.baseUrl);
          args.push(item.bookUrl);
          args.push(item.index);
          args.push(item.isVip === undefined ? false : item.isVip);
          args.push(item.isPay === undefined ? false : item.isPay);
          args.push(item.resourceUrl ?? null);
          args.push(item.tag ?? null);
          args.push(item.wordCount ?? null);
          args.push(item.start ?? null);
          args.push(item.end ?? null);
          args.push(item.startFragmentId ?? null);
          args.push(item.endFragmentId ?? null);
          args.push(item.variable ?? null);
          args.push(item.reviewImg ?? null);
        }
        const sql: string = 'insert or replace into `chapters` (' + columns + ') values ' +
          placeholders.join(', ');
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  private static readBookChapter(resultSet: relationalStore.ResultSet): BookChapter {
    return {
      url: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'url')),
      title: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'title')),
      isVolume: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'isVolume')),
      tocLevel: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'tocLevel')),
      baseUrl: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'baseUrl')),
      bookUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookUrl')),
      index: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'index')),
      isVip: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'isVip')) === undefined ? undefined : RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'isVip')) !== 0,
      isPay: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'isPay')) === undefined ? undefined : RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'isPay')) !== 0,
      resourceUrl: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'resourceUrl')),
      tag: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'tag')),
      wordCount: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'wordCount')),
      start: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'start')),
      end: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'end')),
      startFragmentId: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'startFragmentId')),
      endFragmentId: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'endFragmentId')),
      variable: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'variable')),
      reviewImg: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'reviewImg')),
      nextUrl: '',
    };
  }
  private static readBookChapterCacheInfo(resultSet: relationalStore.ResultSet): BookChapterCacheInfo {
    return {
      url: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'url')),
      title: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'title')),
      isVolume: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'isVolume')),
      index: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'index')),
    };
  }
}
