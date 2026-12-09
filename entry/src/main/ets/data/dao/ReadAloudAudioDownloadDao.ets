/**
 * 上游 `data/dao/ReadAloudAudioDownloadDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { ReadAloudAudioDownload } from '../repository/ReadAloudAudioRepository';

export class ReadAloudAudioDownloadDao {
  /**
   * 上游 `@Query("SELECT * FROM read_aloud_audio_downloads         WHERE bookUrl = :bookUrl         ORDER BY chapterIndex")`
   * `suspend fun getForBook(bookUrl: String): List<ReadAloudAudioDownload>`
   */
  static async getForBook(context: Context, bookUrl: string): Promise<ReadAloudAudioDownload[]> {
    const sql: string = 'SELECT * FROM read_aloud_audio_downloads\n        WHERE bookUrl = ?\n        ORDER BY chapterIndex';
    const args: RdbValue[] = [bookUrl];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ReadAloudAudioDownload[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ReadAloudAudioDownloadDao.readReadAloudAudioDownload(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT chapterIndex FROM read_aloud_audio_downloads         WHERE bookUrl = :bookUrl")`
   * `suspend fun getDownloadedChapters(bookUrl: String): List<Int>`
   */
  static async getDownloadedChapters(context: Context, bookUrl: string): Promise<number[]> {
    const sql: string = 'SELECT chapterIndex FROM read_aloud_audio_downloads\n        WHERE bookUrl = ?';
    const args: RdbValue[] = [bookUrl];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      const list: number[] = [];
      while (resultSet.goToNextRow()) {
        list.push(RdbCodec.integer(resultSet, 0));
      }
      return list;
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT chapterIndex FROM read_aloud_audio_downloads         WHERE bookUrl = :bookUrl")`
   * `fun flowDownloadedChapters(bookUrl: String): Flow<List<Int>>`
   */
  static async flowDownloadedChapters(context: Context, bookUrl: string): Promise<number[]> {
    const sql: string = 'SELECT chapterIndex FROM read_aloud_audio_downloads\n        WHERE bookUrl = ?';
    const args: RdbValue[] = [bookUrl];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      const list: number[] = [];
      while (resultSet.goToNextRow()) {
        list.push(RdbCodec.integer(resultSet, 0));
      }
      return list;
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT * FROM read_aloud_audio_downloads         WHERE bookUrl = :bookUrl AND chapterIndex = :chapterIndex")`
   * `suspend fun getOne(bookUrl: String, chapterIndex: Int): ReadAloudAudioDownload?`
   */
  static async getOne(context: Context, bookUrl: string, chapterIndex: number): Promise<ReadAloudAudioDownload | undefined> {
    const sql: string = 'SELECT * FROM read_aloud_audio_downloads\n        WHERE bookUrl = ? AND chapterIndex = ?';
    const args: RdbValue[] = [bookUrl, chapterIndex];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return ReadAloudAudioDownloadDao.readReadAloudAudioDownload(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("DELETE FROM read_aloud_audio_downloads WHERE bookUrl = :bookUrl AND chapterIndex = :chapterIndex")`
   * `suspend fun delete(bookUrl: String, chapterIndex: Int)`
   */
  static async delete(context: Context, bookUrl: string, chapterIndex: number): Promise<void> {
    const sql: string = 'DELETE FROM read_aloud_audio_downloads WHERE bookUrl = ? AND chapterIndex = ?';
    const args: RdbValue[] = [bookUrl, chapterIndex];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("DELETE FROM read_aloud_audio_downloads WHERE bookUrl = :bookUrl")`
   * `suspend fun deleteForBook(bookUrl: String)`
   */
  static async deleteForBook(context: Context, bookUrl: string): Promise<void> {
    const sql: string = 'DELETE FROM read_aloud_audio_downloads WHERE bookUrl = ?';
    const args: RdbValue[] = [bookUrl];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Upsert fun upsert(vararg item: ReadAloudAudioDownload)`
   */
  static async upsert(context: Context, item: ReadAloudAudioDownload[]): Promise<void> {
    const sql: string = 'insert into `read_aloud_audio_downloads` (`bookUrl`, `chapterIndex`, `title`, `files`, `createTime`) values (?, ?, ?, ?, ?) on conflict(`bookUrl`, `chapterIndex`) do update set `title` = excluded.`title`, `files` = excluded.`files`, `createTime` = excluded.`createTime`';
    await RdbQuery.inTransaction(context, async () => {
      for (const row of item) {
        const args: RdbValue[] = [
          row.bookUrl,
          row.chapterIndex,
          row.title,
          row.files,
          row.createTime,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  private static readReadAloudAudioDownload(resultSet: relationalStore.ResultSet): ReadAloudAudioDownload {
    return {
      bookUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookUrl')),
      chapterIndex: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'chapterIndex')),
      title: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'title')),
      files: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'files')),
      createTime: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createTime')),
    };
  }
}
