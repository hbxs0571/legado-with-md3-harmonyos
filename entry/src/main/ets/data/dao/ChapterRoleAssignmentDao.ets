/**
 * 上游 `data/dao/ChapterRoleAssignmentDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { CastLastSeen } from '../repository/CastRepository';
import { CastRef } from '../repository/CastRepository';
import { ChapterRoleAssignment } from '../repository/CastRepository';
import { CharacterAssignmentCount } from '../repository/CastRepository';

export class ChapterRoleAssignmentDao {
  /**
   * 上游 `@Query("SELECT * FROM chapter_role_assignments         WHERE bookUrl = :bookUrl AND chapterIndex = :chapterIndex         ORDER BY quoteOrdinal")`
   * `suspend fun getForChapter(bookUrl: String, chapterIndex: Int): List<ChapterRoleAssignment>`
   */
  static async getForChapter(context: Context, bookUrl: string, chapterIndex: number): Promise<ChapterRoleAssignment[]> {
    const sql: string = 'SELECT * FROM chapter_role_assignments\n        WHERE bookUrl = ? AND chapterIndex = ?\n        ORDER BY quoteOrdinal';
    const args: RdbValue[] = [bookUrl, chapterIndex];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ChapterRoleAssignment[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ChapterRoleAssignmentDao.readChapterRoleAssignment(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM chapter_role_assignments         WHERE bookUrl = :bookUrl         ORDER BY chapterIndex, quoteOrdinal")`
   * `suspend fun getForBook(bookUrl: String): List<ChapterRoleAssignment>`
   */
  static async getForBook(context: Context, bookUrl: string): Promise<ChapterRoleAssignment[]> {
    const sql: string = 'SELECT * FROM chapter_role_assignments\n        WHERE bookUrl = ?\n        ORDER BY chapterIndex, quoteOrdinal';
    const args: RdbValue[] = [bookUrl];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ChapterRoleAssignment[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ChapterRoleAssignmentDao.readChapterRoleAssignment(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT DISTINCT chapterIndex FROM chapter_role_assignments         WHERE bookUrl = :bookUrl")`
   * `suspend fun getAssignedChapters(bookUrl: String): List<Int>`
   */
  static async getAssignedChapters(context: Context, bookUrl: string): Promise<number[]> {
    const sql: string = 'SELECT DISTINCT chapterIndex FROM chapter_role_assignments\n        WHERE bookUrl = ?';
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
   * 上游 `@Query("SELECT characterId AS characterId, characterName AS characterName,           max(chapterIndex) AS lastChapterIndex         FROM chapter_role_assignments         WHERE bookUrl = :bookUrl AND chapterIndex < :chapterIndex         GROUP BY characterId, characterName")`
   * `suspend fun getLastSeenBefore(bookUrl: String, chapterIndex: Int): List<CastLastSeen>`
   */
  static async getLastSeenBefore(context: Context, bookUrl: string, chapterIndex: number): Promise<CastLastSeen[]> {
    const sql: string = 'SELECT characterId AS characterId, characterName AS characterName,\n          max(chapterIndex) AS lastChapterIndex\n        FROM chapter_role_assignments\n        WHERE bookUrl = ? AND chapterIndex < ?\n        GROUP BY characterId, characterName';
    const args: RdbValue[] = [bookUrl, chapterIndex];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: CastLastSeen[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ChapterRoleAssignmentDao.readCastLastSeen(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT DISTINCT chapterIndex FROM chapter_role_assignments         WHERE bookUrl = :bookUrl")`
   * `fun flowAssignedChapters(bookUrl: String): Flow<List<Int>>`
   */
  static async flowAssignedChapters(context: Context, bookUrl: string): Promise<number[]> {
    const sql: string = 'SELECT DISTINCT chapterIndex FROM chapter_role_assignments\n        WHERE bookUrl = ?';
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
   * 上游 `@Query("SELECT * FROM chapter_role_assignments         WHERE bookUrl = :bookUrl AND chapterIndex = :chapterIndex AND quoteOrdinal = :ordinal")`
   * `suspend fun getOne( bookUrl: String, chapterIndex: Int, ordinal: Int, ): ChapterRoleAssignment?`
   */
  static async getOne(context: Context, bookUrl: string, chapterIndex: number, ordinal: number): Promise<ChapterRoleAssignment | undefined> {
    const sql: string = 'SELECT * FROM chapter_role_assignments\n        WHERE bookUrl = ? AND chapterIndex = ? AND quoteOrdinal = ?';
    const args: RdbValue[] = [bookUrl, chapterIndex, ordinal];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return ChapterRoleAssignmentDao.readChapterRoleAssignment(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("UPDATE chapter_role_assignments         SET characterName = :name, voicePoolLabel = :poolLabel, updatedAt = :now         WHERE bookUrl = :bookUrl AND characterId = :characterId")`
   * `suspend fun updateForCharacter( bookUrl: String, characterId: String, name: String, poolLabel: String, now: Long, )`
   */
  static async updateForCharacter(context: Context, bookUrl: string, characterId: string, name: string, poolLabel: string, now: number): Promise<void> {
    const sql: string = 'UPDATE chapter_role_assignments\n        SET characterName = ?, voicePoolLabel = ?, updatedAt = ?\n        WHERE bookUrl = ? AND characterId = ?';
    const args: RdbValue[] = [name, poolLabel, now, bookUrl, characterId];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("DELETE FROM chapter_role_assignments         WHERE bookUrl = :bookUrl AND chapterIndex = :chapterIndex")`
   * `suspend fun deleteChapter(bookUrl: String, chapterIndex: Int)`
   */
  static async deleteChapter(context: Context, bookUrl: string, chapterIndex: number): Promise<void> {
    const sql: string = 'DELETE FROM chapter_role_assignments\n        WHERE bookUrl = ? AND chapterIndex = ?';
    const args: RdbValue[] = [bookUrl, chapterIndex];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("DELETE FROM chapter_role_assignments         WHERE bookUrl = :bookUrl AND chapterIndex = :chapterIndex AND quoteOrdinal = :ordinal")`
   * `suspend fun deleteOne(bookUrl: String, chapterIndex: Int, ordinal: Int)`
   */
  static async deleteOne(context: Context, bookUrl: string, chapterIndex: number, ordinal: number): Promise<void> {
    const sql: string = 'DELETE FROM chapter_role_assignments\n        WHERE bookUrl = ? AND chapterIndex = ? AND quoteOrdinal = ?';
    const args: RdbValue[] = [bookUrl, chapterIndex, ordinal];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("DELETE FROM chapter_role_assignments WHERE bookUrl = :bookUrl AND characterId = :characterId")`
   * `suspend fun deleteForCharacter(bookUrl: String, characterId: String)`
   */
  static async deleteForCharacter(context: Context, bookUrl: string, characterId: string): Promise<void> {
    const sql: string = 'DELETE FROM chapter_role_assignments WHERE bookUrl = ? AND characterId = ?';
    const args: RdbValue[] = [bookUrl, characterId];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("SELECT characterId AS characterId, COUNT(*) AS count         FROM chapter_role_assignments         GROUP BY characterId")`
   * `suspend fun countByCharacter(): List<CharacterAssignmentCount>`
   */
  static async countByCharacter(context: Context): Promise<CharacterAssignmentCount[]> {
    const sql: string = 'SELECT characterId AS characterId, COUNT(*) AS count\n        FROM chapter_role_assignments\n        GROUP BY characterId';
    const resultSet = await RdbQuery.query(context, sql);
    const list: CharacterAssignmentCount[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ChapterRoleAssignmentDao.readCharacterAssignmentCount(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT DISTINCT characterId AS characterId, characterName AS characterName         FROM chapter_role_assignments         WHERE bookUrl = :bookUrl")`
   * `suspend fun getCastRefsForBook(bookUrl: String): List<CastRef>`
   */
  static async getCastRefsForBook(context: Context, bookUrl: string): Promise<CastRef[]> {
    const sql: string = 'SELECT DISTINCT characterId AS characterId, characterName AS characterName\n        FROM chapter_role_assignments\n        WHERE bookUrl = ?';
    const args: RdbValue[] = [bookUrl];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: CastRef[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ChapterRoleAssignmentDao.readCastRef(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Upsert fun upsert(assignment: ChapterRoleAssignment)`
   */
  static async upsert(context: Context, assignment: ChapterRoleAssignment): Promise<void> {
    const sql: string = 'insert into `chapter_role_assignments` (`bookUrl`, `chapterIndex`, `quoteOrdinal`, `characterId`, `characterName`, `voicePoolLabel`, `voiceEffect`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?, ?, ?) on conflict(`bookUrl`, `chapterIndex`, `quoteOrdinal`) do update set `characterId` = excluded.`characterId`, `characterName` = excluded.`characterName`, `voicePoolLabel` = excluded.`voicePoolLabel`, `voiceEffect` = excluded.`voiceEffect`, `createdAt` = excluded.`createdAt`, `updatedAt` = excluded.`updatedAt`';
    const args: RdbValue[] = [
      assignment.bookUrl,
      assignment.chapterIndex,
      assignment.quoteOrdinal,
      assignment.characterId,
      assignment.characterName,
      assignment.voicePoolLabel,
      assignment.voiceEffect,
      assignment.createdAt,
      assignment.updatedAt,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 本地扩展（上游 `ChapterRoleAssignmentDao` 没有）：删书时清掉本书全部分配。
   *
   * 上游走 `BookCastStore.deleteCharacter` 逐角色删；本地仓储按书清理需要一条语句。
   */
  static async deleteForBook(context: Context, bookUrl: string): Promise<void> {
    const sql: string = 'DELETE FROM chapter_role_assignments WHERE bookUrl = ?';
    const args: RdbValue[] = [bookUrl];
    await RdbQuery.execute(context, sql, args);
  }

  private static readCastLastSeen(resultSet: relationalStore.ResultSet): CastLastSeen {
    return {
      characterId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'characterId')),
      characterName: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'characterName')),
      lastChapterIndex: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'lastChapterIndex')),
    };
  }
  private static readCastRef(resultSet: relationalStore.ResultSet): CastRef {
    return {
      characterId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'characterId')),
      characterName: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'characterName')),
    };
  }
  private static readChapterRoleAssignment(resultSet: relationalStore.ResultSet): ChapterRoleAssignment {
    return {
      bookUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookUrl')),
      chapterIndex: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'chapterIndex')),
      quoteOrdinal: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'quoteOrdinal')),
      characterId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'characterId')),
      characterName: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'characterName')),
      voicePoolLabel: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'voicePoolLabel')),
      voiceEffect: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'voiceEffect')),
      createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt')),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt')),
    };
  }
  private static readCharacterAssignmentCount(resultSet: relationalStore.ResultSet): CharacterAssignmentCount {
    return {
      characterId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'characterId')),
      count: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'count')),
    };
  }
}
