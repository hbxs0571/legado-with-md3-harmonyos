/**
 * 上游 `data/dao/ReadRecordDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { HomeRecentBookRow } from '../entities/HomeRecentBookRow';
import { ReadRecordDetail } from '../../model/ReadRecord';
import { ReadRecordSession } from '../../model/ReadRecord';
import { ReadRecordSummary } from '../../model/ReadRecord';
import { BookDisableReadRecordRow } from '../entities/BookDisableReadRecordRow';

export class ReadRecordDao {
  /**
   * 上游 `@Query("select * from readRecord")`
   * `val all: List<ReadRecord>`
   */
  static async all(context: Context): Promise<ReadRecordSummary[]> {
    const sql: string = 'select * from readRecord';
    const resultSet = await RdbQuery.query(context, sql);
    const list: ReadRecordSummary[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReadRecordDao.readReadRecordSummary(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from readRecordDetail")`
   * `val allDetail: List<ReadRecordDetail>`
   */
  static async allDetail(context: Context): Promise<ReadRecordDetail[]> {
    const sql: string = 'select * from readRecordDetail';
    const resultSet = await RdbQuery.query(context, sql);
    const list: ReadRecordDetail[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReadRecordDao.readReadRecordDetail(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from readRecordSession")`
   * `val allSession: List<ReadRecordSession>`
   */
  static async allSession(context: Context): Promise<ReadRecordSession[]> {
    const sql: string = 'select * from readRecordSession';
    const resultSet = await RdbQuery.query(context, sql);
    const list: ReadRecordSession[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReadRecordDao.readReadRecordSession(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT sum(readTime) FROM readRecord")`
   * `fun getTotalReadTime(): Flow<Long?>`
   */
  static async getTotalReadTime(context: Context): Promise<number | undefined> {
    const sql: string = 'SELECT sum(readTime) FROM readRecord';
    const resultSet = await RdbQuery.query(context, sql);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return RdbCodec.optionalInteger(resultSet, 0);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT COUNT(*) FROM (             SELECT 1             FROM readRecord             GROUP BY bookName, bookAuthor         )")`
   * `fun observeTotalReadBookCount(): Flow<Int>`
   */
  static async observeTotalReadBookCount(context: Context): Promise<number> {
    const sql: string = 'SELECT COUNT(*) FROM (\n            SELECT 1\n            FROM readRecord\n            GROUP BY bookName, bookAuthor\n        )';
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
   * 上游 `@Query("SELECT SUM(readTime) FROM readRecordDetail WHERE date = :date")`
   * `fun observeReadTimeByDate(date: String): Flow<Long?>`
   */
  static async observeReadTimeByDate(context: Context, date: string): Promise<number | undefined> {
    const sql: string = 'SELECT SUM(readTime) FROM readRecordDetail WHERE date = ?';
    const args: RdbValue[] = [date];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return RdbCodec.optionalInteger(resultSet, 0);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("WITH recent AS (             SELECT                 bookName,                 bookAuthor,                 MAX(lastRead) AS lastRead             FROM readRecord             GROUP BY bookName, bookAuthor             ORDER BY lastRead DESC             LIMIT :limit         )         SELECT             recent.bookName AS recordName,             recent.bookAuthor AS recordAuthor,             book.bookUrl AS bookUrl,             book.origin AS origin,             book.coverUrl AS coverUrl,             book.customCoverUrl AS customCoverUrl,             book.durChapterTitle AS chapterTitle,             book.totalChapterNum AS totalChapterNum,             book.durChapterIndex AS chapterIndex         FROM recent         LEFT JOIN books AS book ON book.bookUrl = (             SELECT candidate.bookUrl             FROM books AS candidate             WHERE candidate.name = recent.bookName                 AND candidate.author = recent.bookAuthor             ORDER BY candidate.durChapterTime DESC, candidate.bookUrl ASC             LIMIT 1         )         ORDER BY recent.lastRead DESC")`
   * `fun observeRecentHomeBooks(limit: Int): Flow<List<HomeRecentBookRow>>`
   */
  static async observeRecentHomeBooks(context: Context, limit: number): Promise<HomeRecentBookRow[]> {
    const sql: string = 'WITH recent AS (\n            SELECT\n                bookName,\n                bookAuthor,\n                MAX(lastRead) AS lastRead\n            FROM readRecord\n            GROUP BY bookName, bookAuthor\n            ORDER BY lastRead DESC\n            LIMIT ?\n        )\n        SELECT\n            recent.bookName AS recordName,\n            recent.bookAuthor AS recordAuthor,\n            book.bookUrl AS bookUrl,\n            book.origin AS origin,\n            book.coverUrl AS coverUrl,\n            book.customCoverUrl AS customCoverUrl,\n            book.durChapterTitle AS chapterTitle,\n            book.totalChapterNum AS totalChapterNum,\n            book.durChapterIndex AS chapterIndex\n        FROM recent\n        LEFT JOIN books AS book ON book.bookUrl = (\n            SELECT candidate.bookUrl\n            FROM books AS candidate\n            WHERE candidate.name = recent.bookName\n                AND candidate.author = recent.bookAuthor\n            ORDER BY candidate.durChapterTime DESC, candidate.bookUrl ASC\n            LIMIT 1\n        )\n        ORDER BY recent.lastRead DESC';
    const args: RdbValue[] = [limit];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: HomeRecentBookRow[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReadRecordDao.readHomeRecentBookRow(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select sum(readTime) from readRecord where bookName = :bookName")`
   * `fun getReadTime(bookName: String): Long?`
   */
  static async getReadTime(context: Context, bookName: string): Promise<number | undefined> {
    const sql: string = 'select sum(readTime) from readRecord where bookName = ?';
    const args: RdbValue[] = [bookName];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return RdbCodec.optionalInteger(resultSet, 0);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select readTime from readRecord where deviceId = :deviceId and bookName = :bookName and bookAuthor = :bookAuthor")`
   * `fun getReadTime(deviceId: String, bookName: String, bookAuthor: String): Long?`
   */
  static async getReadTimeByDevice(context: Context, deviceId: string, bookName: string, bookAuthor: string): Promise<number | undefined> {
    const sql: string = 'select readTime from readRecord where deviceId = ? and bookName = ? and bookAuthor = ?';
    const args: RdbValue[] = [deviceId, bookName, bookAuthor];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return RdbCodec.optionalInteger(resultSet, 0);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT * FROM readRecord WHERE deviceId = :deviceId AND bookName = :bookName AND bookAuthor = :bookAuthor")`
   * `suspend fun getReadRecord(deviceId: String, bookName: String, bookAuthor: String): ReadRecord?`
   */
  static async getReadRecord(context: Context, deviceId: string, bookName: string, bookAuthor: string): Promise<ReadRecordSummary | undefined> {
    const sql: string = 'SELECT * FROM readRecord WHERE deviceId = ? AND bookName = ? AND bookAuthor = ?';
    const args: RdbValue[] = [deviceId, bookName, bookAuthor];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return ReadRecordDao.readReadRecordSummary(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("delete from readRecord")`
   * `fun clear()`
   */
  static async clear(context: Context): Promise<void> {
    const sql: string = 'delete from readRecord';
    await RdbQuery.execute(context, sql);
  }

  /**
   * 上游 `@Query("delete from readRecord where bookName = :bookName and bookAuthor = :bookAuthor")`
   * `fun deleteByName(bookName: String, bookAuthor: String)`
   */
  static async deleteByName(context: Context, bookName: string, bookAuthor: string): Promise<void> {
    const sql: string = 'delete from readRecord where bookName = ? and bookAuthor = ?';
    const args: RdbValue[] = [bookName, bookAuthor];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("SELECT * FROM readRecordDetail WHERE deviceId = :deviceId AND bookName = :bookName AND bookAuthor = :bookAuthor AND date = :date")`
   * `suspend fun getDetail(deviceId: String, bookName: String, bookAuthor: String, date: String): ReadRecordDetail?`
   */
  static async getDetail(context: Context, deviceId: string, bookName: string, bookAuthor: string, date: string): Promise<ReadRecordDetail | undefined> {
    const sql: string = 'SELECT * FROM readRecordDetail WHERE deviceId = ? AND bookName = ? AND bookAuthor = ? AND date = ?';
    const args: RdbValue[] = [deviceId, bookName, bookAuthor, date];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return ReadRecordDao.readReadRecordDetail(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT DISTINCT date FROM readRecordDetail WHERE deviceId = :deviceId ORDER BY date DESC")`
   * `fun getAllReadDates(deviceId: String): List<String>`
   */
  static async getAllReadDates(context: Context, deviceId: string): Promise<(string | undefined)[]> {
    const sql: string = 'SELECT DISTINCT date FROM readRecordDetail WHERE deviceId = ? ORDER BY date DESC';
    const args: RdbValue[] = [deviceId];
    const resultSet = await RdbQuery.query(context, sql, args);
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
   * 上游 `@Query("SELECT * FROM readRecordDetail WHERE deviceId = :deviceId AND date = :date")`
   * `suspend fun getDetailsByDate(deviceId: String, date: String): List<ReadRecordDetail>`
   */
  static async getDetailsByDate(context: Context, deviceId: string, date: string): Promise<ReadRecordDetail[]> {
    const sql: string = 'SELECT * FROM readRecordDetail WHERE deviceId = ? AND date = ?';
    const args: RdbValue[] = [deviceId, date];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ReadRecordDetail[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReadRecordDao.readReadRecordDetail(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("DELETE FROM readRecordDetail WHERE bookName = :bookName AND bookAuthor = :bookAuthor")`
   * `fun deleteDetailByName(bookName: String, bookAuthor: String)`
   */
  static async deleteDetailByName(context: Context, bookName: string, bookAuthor: string): Promise<void> {
    const sql: string = 'DELETE FROM readRecordDetail WHERE bookName = ? AND bookAuthor = ?';
    const args: RdbValue[] = [bookName, bookAuthor];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("DELETE FROM readRecordDetail WHERE bookName = :bookName AND bookAuthor = :bookAuthor AND date = :date")`
   * `suspend fun deleteDetailByNameAndDate(bookName: String, bookAuthor: String, date: String)`
   */
  static async deleteDetailByNameAndDate(context: Context, bookName: string, bookAuthor: string, date: string): Promise<void> {
    const sql: string = 'DELETE FROM readRecordDetail WHERE bookName = ? AND bookAuthor = ? AND date = ?';
    const args: RdbValue[] = [bookName, bookAuthor, date];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("SELECT * FROM readRecordSession WHERE bookName = :bookName AND bookAuthor = :bookAuthor ORDER BY endTime DESC LIMIT 1")`
   * `suspend fun getLatestSessionByBook(bookName: String, bookAuthor: String): ReadRecordSession?`
   */
  static async getLatestSessionByBook(context: Context, bookName: string, bookAuthor: string): Promise<ReadRecordSession | undefined> {
    const sql: string = 'SELECT * FROM readRecordSession WHERE bookName = ? AND bookAuthor = ? ORDER BY endTime DESC LIMIT 1';
    const args: RdbValue[] = [bookName, bookAuthor];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return ReadRecordDao.readReadRecordSession(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT * FROM readRecord ORDER BY lastRead DESC")`
   * `fun getAllReadRecordsSortedByLastRead(): Flow<List<ReadRecord>>`
   */
  static async getAllReadRecordsSortedByLastRead(context: Context): Promise<ReadRecordSummary[]> {
    const sql: string = 'SELECT * FROM readRecord ORDER BY lastRead DESC';
    const resultSet = await RdbQuery.query(context, sql);
    const list: ReadRecordSummary[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReadRecordDao.readReadRecordSummary(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM readRecord WHERE bookName LIKE '%' || :query || '%' OR bookAuthor LIKE '%' || :query || '%' ORDER BY lastRead DESC")`
   * `fun searchReadRecordsByLastRead(query: String): Flow<List<ReadRecord>>`
   */
  static async searchReadRecordsByLastRead(context: Context, query: string): Promise<ReadRecordSummary[]> {
    const sql: string = 'SELECT * FROM readRecord WHERE bookName LIKE \'%\' || ? || \'%\' OR bookAuthor LIKE \'%\' || ? || \'%\' ORDER BY lastRead DESC';
    const args: RdbValue[] = [query, query];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ReadRecordSummary[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReadRecordDao.readReadRecordSummary(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM readRecord WHERE deviceId = :deviceId AND bookName = :bookName AND bookAuthor != :excludeAuthor ORDER BY lastRead DESC")`
   * `suspend fun getReadRecordsByNameExcludingAuthor( deviceId: String, bookName: String, excludeAuthor: String ): List<ReadRecord>`
   */
  static async getReadRecordsByNameExcludingAuthor(context: Context, deviceId: string, bookName: string, excludeAuthor: string): Promise<ReadRecordSummary[]> {
    const sql: string = 'SELECT * FROM readRecord WHERE deviceId = ? AND bookName = ? AND bookAuthor != ? ORDER BY lastRead DESC';
    const args: RdbValue[] = [deviceId, bookName, excludeAuthor];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ReadRecordSummary[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReadRecordDao.readReadRecordSummary(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM readRecord         WHERE deviceId = :deviceId         AND NOT (bookName = :bookName AND bookAuthor = :bookAuthor)         ORDER BY             CASE WHEN bookName = :bookName THEN 0 ELSE 1 END,             lastRead DESC")`
   * `suspend fun getMergeCandidates( deviceId: String, bookName: String, bookAuthor: String ): List<ReadRecord>`
   */
  static async getMergeCandidates(context: Context, deviceId: string, bookName: string, bookAuthor: string): Promise<ReadRecordSummary[]> {
    const sql: string = 'SELECT * FROM readRecord\n        WHERE deviceId = ?\n        AND NOT (bookName = ? AND bookAuthor = ?)\n        ORDER BY\n            CASE WHEN bookName = ? THEN 0 ELSE 1 END,\n            lastRead DESC';
    const args: RdbValue[] = [deviceId, bookName, bookAuthor, bookName];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ReadRecordSummary[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReadRecordDao.readReadRecordSummary(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM readRecord         WHERE NOT (bookName = :bookName AND bookAuthor = :bookAuthor)         ORDER BY CASE WHEN bookName = :bookName THEN 0 ELSE 1 END, lastRead DESC")`
   * `suspend fun getMergeCandidatesAcrossDevices( bookName: String, bookAuthor: String, ): List<ReadRecord>`
   */
  static async getMergeCandidatesAcrossDevices(context: Context, bookName: string, bookAuthor: string): Promise<ReadRecordSummary[]> {
    const sql: string = 'SELECT * FROM readRecord\n        WHERE NOT (bookName = ? AND bookAuthor = ?)\n        ORDER BY CASE WHEN bookName = ? THEN 0 ELSE 1 END, lastRead DESC';
    const args: RdbValue[] = [bookName, bookAuthor, bookName];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ReadRecordSummary[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReadRecordDao.readReadRecordSummary(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM readRecordSession          WHERE deviceId = :deviceId          AND bookName = :bookName          AND bookAuthor = :bookAuthor          AND STRFTIME('%Y-%m-%d', datetime(startTime/1000, 'unixepoch', 'localtime')) = :date          ORDER BY startTime ASC")`
   * `suspend fun getSessionsByBookAndDate( deviceId: String, bookName: String, bookAuthor: String, date: String ): List<ReadRecordSession>`
   */
  static async getSessionsByBookAndDate(context: Context, deviceId: string, bookName: string, bookAuthor: string, date: string): Promise<ReadRecordSession[]> {
    const sql: string = 'SELECT * FROM readRecordSession \n        WHERE deviceId = ? \n        AND bookName = ? \n        AND bookAuthor = ? \n        AND STRFTIME(\'%Y-%m-%d\', datetime(startTime/1000, \'unixepoch\', \'localtime\')) = ? \n        ORDER BY startTime ASC';
    const args: RdbValue[] = [deviceId, bookName, bookAuthor, date];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ReadRecordSession[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReadRecordDao.readReadRecordSession(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM readRecordSession      WHERE deviceId = :deviceId      AND STRFTIME('%Y-%m-%d', datetime(startTime/1000, 'unixepoch', 'localtime')) = :date      ORDER BY startTime ASC")`
   * `suspend fun getSessionsByDate(deviceId: String, date: String): List<ReadRecordSession>`
   */
  static async getSessionsByDate(context: Context, deviceId: string, date: string): Promise<ReadRecordSession[]> {
    const sql: string = 'SELECT * FROM readRecordSession \n    WHERE deviceId = ? \n    AND STRFTIME(\'%Y-%m-%d\', datetime(startTime/1000, \'unixepoch\', \'localtime\')) = ? \n    ORDER BY startTime ASC';
    const args: RdbValue[] = [deviceId, date];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ReadRecordSession[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReadRecordDao.readReadRecordSession(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM readRecordDetail WHERE deviceId = :deviceId AND date = :date AND (bookName LIKE '%' || :query || '%' OR bookAuthor LIKE '%' || :query || '%')")`
   * `suspend fun searchDetailsByDate(deviceId: String, date: String, query: String): List<ReadRecordDetail>`
   */
  static async searchDetailsByDate(context: Context, deviceId: string, date: string, query: string): Promise<ReadRecordDetail[]> {
    const sql: string = 'SELECT * FROM readRecordDetail WHERE deviceId = ? AND date = ? AND (bookName LIKE \'%\' || ? || \'%\' OR bookAuthor LIKE \'%\' || ? || \'%\')';
    const args: RdbValue[] = [deviceId, date, query, query];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ReadRecordDetail[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReadRecordDao.readReadRecordDetail(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("DELETE FROM readRecordSession WHERE bookName = :bookName AND bookAuthor = :bookAuthor")`
   * `fun deleteSessionByName(bookName: String, bookAuthor: String)`
   */
  static async deleteSessionByName(context: Context, bookName: string, bookAuthor: string): Promise<void> {
    const sql: string = 'DELETE FROM readRecordSession WHERE bookName = ? AND bookAuthor = ?';
    const args: RdbValue[] = [bookName, bookAuthor];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("DELETE FROM readRecordSession WHERE bookName = :bookName AND bookAuthor = :bookAuthor AND startTime = :startTime AND endTime = :endTime AND words = :words")`
   * `suspend fun deleteSessionByIdentity( bookName: String, bookAuthor: String, startTime: Long, endTime: Long, words: Long, )`
   */
  static async deleteSessionByIdentity(context: Context, bookName: string, bookAuthor: string, startTime: number, endTime: number, words: number): Promise<void> {
    const sql: string = 'DELETE FROM readRecordSession WHERE bookName = ? AND bookAuthor = ? AND startTime = ? AND endTime = ? AND words = ?';
    const args: RdbValue[] = [bookName, bookAuthor, startTime, endTime, words];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("SELECT * FROM readRecord WHERE bookName = :bookName AND bookAuthor = :bookAuthor")`
   * `suspend fun getReadRecordsByName(bookName: String, bookAuthor: String): List<ReadRecord>`
   */
  static async getReadRecordsByName(context: Context, bookName: string, bookAuthor: string): Promise<ReadRecordSummary[]> {
    const sql: string = 'SELECT * FROM readRecord WHERE bookName = ? AND bookAuthor = ?';
    const args: RdbValue[] = [bookName, bookAuthor];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ReadRecordSummary[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReadRecordDao.readReadRecordSummary(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM readRecord WHERE bookName = :bookName AND bookAuthor = ''")`
   * `suspend fun getUnknownAuthorRecords(bookName: String): List<ReadRecord>`
   */
  static async getUnknownAuthorRecords(context: Context, bookName: string): Promise<ReadRecordSummary[]> {
    const sql: string = 'SELECT * FROM readRecord WHERE bookName = ? AND bookAuthor = \'\'';
    const args: RdbValue[] = [bookName];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ReadRecordSummary[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReadRecordDao.readReadRecordSummary(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM readRecordDetail ORDER BY date DESC, lastReadTime DESC")`
   * `fun getAllDetails(): Flow<List<ReadRecordDetail>>`
   */
  static async getAllDetails(context: Context): Promise<ReadRecordDetail[]> {
    const sql: string = 'SELECT * FROM readRecordDetail ORDER BY date DESC, lastReadTime DESC';
    const resultSet = await RdbQuery.query(context, sql);
    const list: ReadRecordDetail[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReadRecordDao.readReadRecordDetail(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM readRecordDetail WHERE bookName LIKE '%' || :query || '%' OR bookAuthor LIKE '%' || :query || '%' ORDER BY date DESC, lastReadTime DESC")`
   * `fun searchDetails(query: String): Flow<List<ReadRecordDetail>>`
   */
  static async searchDetails(context: Context, query: string): Promise<ReadRecordDetail[]> {
    const sql: string = 'SELECT * FROM readRecordDetail WHERE bookName LIKE \'%\' || ? || \'%\' OR bookAuthor LIKE \'%\' || ? || \'%\' ORDER BY date DESC, lastReadTime DESC';
    const args: RdbValue[] = [query, query];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ReadRecordDetail[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReadRecordDao.readReadRecordDetail(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM readRecordSession WHERE deviceId = :deviceId ORDER BY startTime ASC")`
   * `fun getAllSessions(deviceId: String): Flow<List<ReadRecordSession>>`
   */
  static async getAllSessionsByDevice(context: Context, deviceId: string): Promise<ReadRecordSession[]> {
    const sql: string = 'SELECT * FROM readRecordSession WHERE deviceId = ? ORDER BY startTime ASC';
    const args: RdbValue[] = [deviceId];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ReadRecordSession[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReadRecordDao.readReadRecordSession(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM readRecordSession ORDER BY startTime ASC")`
   * `fun getAllSessions(): Flow<List<ReadRecordSession>>`
   */
  static async getAllSessions(context: Context): Promise<ReadRecordSession[]> {
    const sql: string = 'SELECT * FROM readRecordSession ORDER BY startTime ASC';
    const resultSet = await RdbQuery.query(context, sql);
    const list: ReadRecordSession[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReadRecordDao.readReadRecordSession(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM readRecordSession WHERE deviceId = :deviceId AND bookName = :bookName AND bookAuthor = :bookAuthor")`
   * `suspend fun getSessionsByBook(deviceId: String, bookName: String, bookAuthor: String): List<ReadRecordSession>`
   */
  static async getSessionsByBook(context: Context, deviceId: string, bookName: string, bookAuthor: string): Promise<ReadRecordSession[]> {
    const sql: string = 'SELECT * FROM readRecordSession WHERE deviceId = ? AND bookName = ? AND bookAuthor = ?';
    const args: RdbValue[] = [deviceId, bookName, bookAuthor];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ReadRecordSession[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReadRecordDao.readReadRecordSession(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("DELETE FROM readRecordSession         WHERE id NOT IN (             SELECT MIN(id) FROM readRecordSession             GROUP BY bookName, bookAuthor, bookUrl, startTime, endTime, words         )")`
   * `suspend fun deleteDuplicateSessions()`
   */
  static async deleteDuplicateSessions(context: Context): Promise<void> {
    const sql: string = 'DELETE FROM readRecordSession\n        WHERE id NOT IN (\n            SELECT MIN(id) FROM readRecordSession\n            GROUP BY bookName, bookAuthor, bookUrl, startTime, endTime, words\n        )';
    await RdbQuery.execute(context, sql);
  }

  /**
   * 上游 `@Query("DELETE FROM readRecordSession         WHERE id NOT IN (             SELECT MIN(id) FROM readRecordSession             WHERE deviceId = :deviceId AND bookName = :bookName AND bookAuthor = :bookAuthor             GROUP BY bookName, bookAuthor, bookUrl, startTime, endTime, words         )         AND deviceId = :deviceId AND bookName = :bookName AND bookAuthor = :bookAuthor")`
   * `suspend fun deleteDuplicateSessionsByBook(deviceId: String, bookName: String, bookAuthor: String)`
   */
  static async deleteDuplicateSessionsByBook(context: Context, deviceId: string, bookName: string, bookAuthor: string): Promise<void> {
    const sql: string = 'DELETE FROM readRecordSession\n        WHERE id NOT IN (\n            SELECT MIN(id) FROM readRecordSession\n            WHERE deviceId = ? AND bookName = ? AND bookAuthor = ?\n            GROUP BY bookName, bookAuthor, bookUrl, startTime, endTime, words\n        )\n        AND deviceId = ? AND bookName = ? AND bookAuthor = ?';
    const args: RdbValue[] = [deviceId, bookName, bookAuthor, deviceId, bookName, bookAuthor];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("SELECT * FROM readRecordSession         WHERE deviceId = :deviceId         AND bookName = :bookName         AND bookAuthor = :bookAuthor         AND bookUrl = :bookUrl         AND startTime = :startTime         AND endTime = :endTime         AND words = :words         LIMIT 1")`
   * `suspend fun getSession( deviceId: String, bookName: String, bookAuthor: String, bookUrl: String, startTime: Long, endTime: Long, words: Long ): ReadRecordSession?`
   */
  static async getSession(context: Context, deviceId: string, bookName: string, bookAuthor: string, bookUrl: string, startTime: number, endTime: number, words: number): Promise<ReadRecordSession | undefined> {
    const sql: string = 'SELECT * FROM readRecordSession\n        WHERE deviceId = ?\n        AND bookName = ?\n        AND bookAuthor = ?\n        AND bookUrl = ?\n        AND startTime = ?\n        AND endTime = ?\n        AND words = ?\n        LIMIT 1';
    const args: RdbValue[] = [deviceId, bookName, bookAuthor, bookUrl, startTime, endTime, words];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return ReadRecordDao.readReadRecordSession(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT * FROM readRecordSession WHERE bookUrl = :bookUrl ORDER BY startTime ASC")`
   * `suspend fun getSessionsByBookUrl(bookUrl: String): List<ReadRecordSession>`
   */
  static async getSessionsByBookUrl(context: Context, bookUrl: string): Promise<ReadRecordSession[]> {
    const sql: string = 'SELECT * FROM readRecordSession WHERE bookUrl = ? ORDER BY startTime ASC';
    const args: RdbValue[] = [bookUrl];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ReadRecordSession[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReadRecordDao.readReadRecordSession(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("UPDATE readRecordSession         SET bookUrl = :newBookUrl, bookName = :newBookName, bookAuthor = :newBookAuthor         WHERE bookUrl = :oldBookUrl")`
   * `suspend fun reassignSessionOwnership( oldBookUrl: String, newBookUrl: String, newBookName: String, newBookAuthor: String, )`
   */
  static async reassignSessionOwnership(context: Context, oldBookUrl: string, newBookUrl: string, newBookName: string, newBookAuthor: string): Promise<void> {
    const sql: string = 'UPDATE readRecordSession\n        SET bookUrl = ?, bookName = ?, bookAuthor = ?\n        WHERE bookUrl = ?';
    const args: RdbValue[] = [newBookUrl, newBookName, newBookAuthor, oldBookUrl];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("SELECT * FROM readRecordSession WHERE deviceId = :deviceId AND bookName = :bookName AND bookAuthor = :bookAuthor ORDER BY startTime DESC")`
   * `fun getSessionsByBookFlow(deviceId: String, bookName: String, bookAuthor: String): Flow<List<ReadRecordSession>>`
   */
  static async getSessionsByBookFlow(context: Context, deviceId: string, bookName: string, bookAuthor: string): Promise<ReadRecordSession[]> {
    const sql: string = 'SELECT * FROM readRecordSession WHERE deviceId = ? AND bookName = ? AND bookAuthor = ? ORDER BY startTime DESC';
    const args: RdbValue[] = [deviceId, bookName, bookAuthor];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ReadRecordSession[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReadRecordDao.readReadRecordSession(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT SUM(readTime) FROM readRecord WHERE bookName = :bookName AND bookAuthor = :bookAuthor")`
   * `fun getReadTimeFlow(bookName: String, bookAuthor: String): Flow<Long?>`
   */
  static async getReadTimeFlow(context: Context, bookName: string, bookAuthor: string): Promise<number | undefined> {
    const sql: string = 'SELECT SUM(readTime) FROM readRecord WHERE bookName = ? AND bookAuthor = ?';
    const args: RdbValue[] = [bookName, bookAuthor];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return RdbCodec.optionalInteger(resultSet, 0);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("DELETE FROM readRecordSession          WHERE deviceId = :deviceId          AND bookName = :bookName          AND bookAuthor = :bookAuthor          AND STRFTIME('%Y-%m-%d', datetime(startTime/1000, 'unixepoch', 'localtime')) = :date")`
   * `suspend fun deleteSessionsByBookAndDate( deviceId: String, bookName: String, bookAuthor: String, date: String )`
   */
  static async deleteSessionsByBookAndDate(context: Context, deviceId: string, bookName: string, bookAuthor: string, date: string): Promise<void> {
    const sql: string = 'DELETE FROM readRecordSession \n        WHERE deviceId = ? \n        AND bookName = ? \n        AND bookAuthor = ? \n        AND STRFTIME(\'%Y-%m-%d\', datetime(startTime/1000, \'unixepoch\', \'localtime\')) = ?';
    const args: RdbValue[] = [deviceId, bookName, bookAuthor, date];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("DELETE FROM readRecord")`
   * `suspend fun clearReadRecords()`
   */
  static async clearReadRecords(context: Context): Promise<void> {
    const sql: string = 'DELETE FROM readRecord';
    await RdbQuery.execute(context, sql);
  }

  /**
   * 上游 `@Query("DELETE FROM readRecordDetail")`
   * `suspend fun clearReadRecordDetails()`
   */
  static async clearReadRecordDetails(context: Context): Promise<void> {
    const sql: string = 'DELETE FROM readRecordDetail';
    await RdbQuery.execute(context, sql);
  }

  /**
   * 上游 `@Query("DELETE FROM readRecordSession")`
   * `suspend fun clearReadRecordSessions()`
   */
  static async clearReadRecordSessions(context: Context): Promise<void> {
    const sql: string = 'DELETE FROM readRecordSession';
    await RdbQuery.execute(context, sql);
  }

  /**
   * 上游 `@Query("DELETE FROM readRecordDetail WHERE deviceId = :deviceId AND bookName = :bookName AND bookAuthor = :bookAuthor")`
   * `suspend fun deleteDetailsByBook(deviceId: String, bookName: String, bookAuthor: String)`
   */
  static async deleteDetailsByBook(context: Context, deviceId: string, bookName: string, bookAuthor: string): Promise<void> {
    const sql: string = 'DELETE FROM readRecordDetail WHERE deviceId = ? AND bookName = ? AND bookAuthor = ?';
    const args: RdbValue[] = [deviceId, bookName, bookAuthor];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("DELETE FROM readRecordSession WHERE deviceId = :deviceId AND bookName = :bookName AND bookAuthor = :bookAuthor")`
   * `suspend fun deleteSessionsByBook(deviceId: String, bookName: String, bookAuthor: String)`
   */
  static async deleteSessionsByBook(context: Context, deviceId: string, bookName: string, bookAuthor: string): Promise<void> {
    const sql: string = 'DELETE FROM readRecordSession WHERE deviceId = ? AND bookName = ? AND bookAuthor = ?';
    const args: RdbValue[] = [deviceId, bookName, bookAuthor];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("SELECT * FROM readRecordDetail WHERE deviceId = :deviceId AND bookName = :bookName AND bookAuthor = :bookAuthor")`
   * `suspend fun getDetailsByBook(deviceId: String, bookName: String, bookAuthor: String): List<ReadRecordDetail>`
   */
  static async getDetailsByBook(context: Context, deviceId: string, bookName: string, bookAuthor: string): Promise<ReadRecordDetail[]> {
    const sql: string = 'SELECT * FROM readRecordDetail WHERE deviceId = ? AND bookName = ? AND bookAuthor = ?';
    const args: RdbValue[] = [deviceId, bookName, bookAuthor];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ReadRecordDetail[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReadRecordDao.readReadRecordDetail(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insert(vararg readRecord: ReadRecord)`
   */
  static async insert(context: Context, readRecord: ReadRecordSummary[]): Promise<void> {
    const sql: string = 'insert or replace into `readRecord` (`deviceId`, `bookName`, `bookAuthor`, `readTime`, `lastRead`) values (?, ?, ?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of readRecord) {
        const args: RdbValue[] = [
          item.deviceId,
          item.bookName,
          item.bookAuthor,
          item.readTime,
          item.lastRead,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Update fun update(vararg record: ReadRecord)`
   */
  static async update(context: Context, record: ReadRecordSummary[]): Promise<void> {
    const sql: string = 'update `readRecord` set `readTime` = ?, `lastRead` = ? where `deviceId` = ? and `bookName` = ? and `bookAuthor` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of record) {
        const args: RdbValue[] = [
          item.readTime,
          item.lastRead,
          item.deviceId,
          item.bookName,
          item.bookAuthor,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Delete fun delete(vararg record: ReadRecord)`
   */
  static async delete(context: Context, record: ReadRecordSummary[]): Promise<void> {
    const sql: string = 'delete from `readRecord` where `deviceId` = ? and `bookName` = ? and `bookAuthor` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of record) {
        const args: RdbValue[] = [item.deviceId, item.bookName, item.bookAuthor];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insertDetail(detail: ReadRecordDetail)`
   */
  static async insertDetail(context: Context, detail: ReadRecordDetail): Promise<void> {
    const sql: string = 'insert or replace into `readRecordDetail` (`deviceId`, `bookName`, `bookAuthor`, `date`, `readTime`, `readWords`, `firstReadTime`, `lastReadTime`) values (?, ?, ?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      detail.deviceId,
      detail.bookName,
      detail.bookAuthor,
      detail.date,
      detail.readTime,
      detail.readWords,
      detail.firstReadTime,
      detail.lastReadTime,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Update fun updateSession(session: ReadRecordSession)`
   */
  static async updateSession(context: Context, session: ReadRecordSession): Promise<void> {
    const sql: string = 'update `readRecordSession` set `deviceId` = ?, `bookName` = ?, `bookAuthor` = ?, `bookUrl` = ?, `startTime` = ?, `endTime` = ?, `words` = ? where `id` = ?';
    const args: RdbValue[] = [
      session.deviceId,
      session.bookName,
      session.bookAuthor,
      session.bookUrl,
      session.startTime,
      session.endTime,
      session.chapterIndex,
      session.id === undefined ? 0 : session.id,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insertSession(session: ReadRecordSession)`
   */
  static async insertSession(context: Context, session: ReadRecordSession): Promise<void> {
    const sql: string = 'insert or replace into `readRecordSession` (`id`, `deviceId`, `bookName`, `bookAuthor`, `bookUrl`, `startTime`, `endTime`, `words`) values (?, ?, ?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      session.id === undefined || session.id === 0 ? null : session.id,
      session.deviceId,
      session.bookName,
      session.bookAuthor,
      session.bookUrl,
      session.startTime,
      session.endTime,
      session.chapterIndex,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Delete fun deleteDetail(detail: ReadRecordDetail)`
   */
  static async deleteDetail(context: Context, detail: ReadRecordDetail): Promise<void> {
    const sql: string = 'delete from `readRecordDetail` where `deviceId` = ? and `bookName` = ? and `bookAuthor` = ? and `date` = ?';
    const args: RdbValue[] = [detail.deviceId, detail.bookName, detail.bookAuthor, detail.date];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Delete fun deleteSession(session: ReadRecordSession)`
   */
  static async deleteSession(context: Context, session: ReadRecordSession): Promise<void> {
    const sql: string = 'delete from `readRecordSession` where `id` = ?';
    const args: RdbValue[] = [session.id === undefined ? 0 : session.id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Delete fun deleteReadRecord(record: ReadRecord)`
   */
  static async deleteReadRecord(context: Context, record: ReadRecordSummary): Promise<void> {
    const sql: string = 'delete from `readRecord` where `deviceId` = ? and `bookName` = ? and `bookAuthor` = ?';
    const args: RdbValue[] = [record.deviceId, record.bookName, record.bookAuthor];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 本地扩展：取 books 表里「精确命中该书 URL」与「全部单独禁用阅读记录」的行。
   *
   * 上游 ReadRecordRepository.kt:363-367 只按 bookDao.getBook(bookUrl)?.disableReadRecord
   * 判单本；本地会话的 bookUrl 列存的是 Book.id（文件名去扩展名），而 books.bookUrl
   * 存完整路径，所以要同时取出精确命中行与全部禁用行，由仓储按派生规则逐行比对。
   */
  static async selectDisableReadRecordRows(context: Context, bookUrl: string): Promise<BookDisableReadRecordRow[]> {
    const sql: string = 'SELECT `bookUrl`, `disableReadRecord` FROM `books` WHERE `bookUrl` = ? OR `disableReadRecord` = 1';
    const args: RdbValue[] = [bookUrl];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookDisableReadRecordRow[] = [];
    try {
      const urlIndex = RdbCodec.column(resultSet, 'bookUrl');
      const disabledIndex = RdbCodec.column(resultSet, 'disableReadRecord');
      while (resultSet.goToNextRow()) {
        list.push({
          bookUrl: RdbCodec.text(resultSet, urlIndex),
          disableReadRecord: RdbCodec.boolean(resultSet, disabledIndex, false)
        });
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 本地扩展：按会话的完整复合键删一条会话（阅读记录页选择模式的时间线条目）。
   *
   * 上游 deleteSession 走「id 或五字段」定位后再按连续区间成组删除，本地这条路径
   * 只删单条：调用方传进来的会话是从展示行现场构造的，没有 id，chapterIndex 恒为 0，
   * 用含 words 的五字段会漏删库里 words 非 0 的行，所以保留 bookUrl 而不用 words。
   */
  static async deleteSessionsByExactKey(
    context: Context, bookName: string, bookAuthor: string, bookUrl: string,
    startTime: number, endTime: number
  ): Promise<void> {
    const sql: string = 'DELETE FROM `readRecordSession` WHERE `bookName` = ? AND `bookAuthor` = ? ' +
      'AND `bookUrl` = ? AND `startTime` = ? AND `endTime` = ?';
    const args: RdbValue[] = [bookName, bookAuthor, bookUrl, startTime, endTime];
    await RdbQuery.execute(context, sql, args);
  }

  private static readHomeRecentBookRow(resultSet: relationalStore.ResultSet): HomeRecentBookRow {
    return {
      recordName: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'recordName')),
      recordAuthor: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'recordAuthor')),
      bookUrl: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'bookUrl')) ?? null,
      origin: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'origin')) ?? null,
      coverUrl: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'coverUrl')) ?? null,
      customCoverUrl: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'customCoverUrl')) ?? null,
      chapterTitle: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'chapterTitle')) ?? null,
      totalChapterNum: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'totalChapterNum')) ?? null,
      chapterIndex: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'chapterIndex')) ?? null,
    };
  }
  private static readReadRecordDetail(resultSet: relationalStore.ResultSet): ReadRecordDetail {
    return {
      deviceId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'deviceId')),
      bookName: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookName')),
      bookAuthor: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookAuthor')),
      date: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'date')),
      readTime: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'readTime')),
      readWords: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'readWords')),
      firstReadTime: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'firstReadTime')),
      lastReadTime: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'lastReadTime')),
    };
  }
  private static readReadRecordSession(resultSet: relationalStore.ResultSet): ReadRecordSession {
    return {
      id: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'id')),
      deviceId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'deviceId')),
      bookName: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookName')),
      bookAuthor: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookAuthor')),
      bookUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookUrl')),
      startTime: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'startTime')),
      endTime: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'endTime')),
      chapterIndex: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'words')),
    };
  }
  private static readReadRecordSummary(resultSet: relationalStore.ResultSet): ReadRecordSummary {
    return {
      deviceId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'deviceId')),
      bookName: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookName')),
      bookAuthor: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookAuthor')),
      readTime: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'readTime')),
      lastRead: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'lastRead')),
    };
  }
}
