/**
 * 上游 `data/dao/BookCastMemoryDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { BookCastMemory } from '../entities/BookCastMemory';

export class BookCastMemoryDao {
  /**
   * 上游 `@Query("SELECT * FROM book_cast_memory WHERE bookUrl = :bookUrl")`
   * `suspend fun get(bookUrl: String): BookCastMemory?`
   */
  static async get(context: Context, bookUrl: string): Promise<BookCastMemory | undefined> {
    const sql: string = 'SELECT * FROM book_cast_memory WHERE bookUrl = ?';
    const args: RdbValue[] = [bookUrl];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return BookCastMemoryDao.readBookCastMemory(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("DELETE FROM book_cast_memory WHERE bookUrl = :bookUrl")`
   * `suspend fun delete(bookUrl: String)`
   */
  static async delete(context: Context, bookUrl: string): Promise<void> {
    const sql: string = 'DELETE FROM book_cast_memory WHERE bookUrl = ?';
    const args: RdbValue[] = [bookUrl];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Upsert fun upsert(memory: BookCastMemory)`
   */
  static async upsert(context: Context, memory: BookCastMemory): Promise<void> {
    const sql: string = 'insert into `book_cast_memory` (`bookUrl`, `memory`, `updatedAt`) values (?, ?, ?) on conflict(`bookUrl`) do update set `memory` = excluded.`memory`, `updatedAt` = excluded.`updatedAt`';
    const args: RdbValue[] = [
      memory.bookUrl,
      memory.memory,
      memory.updatedAt,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  private static readBookCastMemory(resultSet: relationalStore.ResultSet): BookCastMemory {
    return {
      bookUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookUrl')),
      memory: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'memory')),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt')),
    };
  }
}
