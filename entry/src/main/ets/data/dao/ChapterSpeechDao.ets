/**
 * 上游 `data/dao/ChapterSpeechDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { ChapterSpeechAnalysis } from '../../model/readaloud/ReadAloudSpeechModels';
import { ChapterSpeechSegment } from '../../model/readaloud/ReadAloudSpeechModels';
import { speechAnalysisStatusFromStorage } from '../../model/readaloud/ReadAloudSpeechModels';
import { speechRoleTypeFromStorage } from '../../model/readaloud/ReadAloudSpeechModels';
import { speechResolutionSourceFromStorage } from '../../model/readaloud/ReadAloudSpeechModels';

export class ChapterSpeechDao {
  /**
   * 上游 `@Query("select * from chapter_speech_analysis where bookUrl = :bookUrl and chapterIndex = :chapterIndex and contentHash = :contentHash and resolverVersion = :resolverVersion limit 1")`
   * `suspend fun getAnalysis( bookUrl: String, chapterIndex: Int, contentHash: String, resolverVersion: String, ): ChapterSpeechAnalysisEntity?`
   */
  static async getAnalysis(context: Context, bookUrl: string, chapterIndex: number, contentHash: string, resolverVersion: string): Promise<ChapterSpeechAnalysis | undefined> {
    const sql: string = 'select * from chapter_speech_analysis where bookUrl = ? and chapterIndex = ? and contentHash = ? and resolverVersion = ? limit 1';
    const args: RdbValue[] = [bookUrl, chapterIndex, contentHash, resolverVersion];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return ChapterSpeechDao.readChapterSpeechAnalysis(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select * from chapter_speech_segments where analysisId = :analysisId order by paragraphIndex, start, end")`
   * `suspend fun getSegments(analysisId: String): List<ChapterSpeechSegmentEntity>`
   */
  static async getSegments(context: Context, analysisId: string): Promise<ChapterSpeechSegment[]> {
    const sql: string = 'select * from chapter_speech_segments where analysisId = ? order by paragraphIndex, start, end';
    const args: RdbValue[] = [analysisId];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: ChapterSpeechSegment[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(ChapterSpeechDao.readChapterSpeechSegment(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("delete from chapter_speech_segments where analysisId = :analysisId")`
   * `suspend fun deleteSegments(analysisId: String)`
   */
  static async deleteSegments(context: Context, analysisId: string): Promise<void> {
    const sql: string = 'delete from chapter_speech_segments where analysisId = ?';
    const args: RdbValue[] = [analysisId];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("delete from chapter_speech_segments where bookUrl = :bookUrl and chapterIndex = :chapterIndex")`
   * `suspend fun deleteChapterSegments(bookUrl: String, chapterIndex: Int)`
   */
  static async deleteChapterSegments(context: Context, bookUrl: string, chapterIndex: number): Promise<void> {
    const sql: string = 'delete from chapter_speech_segments where bookUrl = ? and chapterIndex = ?';
    const args: RdbValue[] = [bookUrl, chapterIndex];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("delete from chapter_speech_analysis where bookUrl = :bookUrl and chapterIndex = :chapterIndex")`
   * `suspend fun deleteChapterAnalyses(bookUrl: String, chapterIndex: Int)`
   */
  static async deleteChapterAnalyses(context: Context, bookUrl: string, chapterIndex: number): Promise<void> {
    const sql: string = 'delete from chapter_speech_analysis where bookUrl = ? and chapterIndex = ?';
    const args: RdbValue[] = [bookUrl, chapterIndex];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun upsertAnalysis(analysis: ChapterSpeechAnalysisEntity)`
   */
  static async upsertAnalysis(context: Context, analysis: ChapterSpeechAnalysis): Promise<void> {
    const sql: string = 'insert or replace into `chapter_speech_analysis` (`id`, `bookUrl`, `chapterIndex`, `contentHash`, `resolverVersion`, `characterRevision`, `status`, `error`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      analysis.id,
      analysis.bookUrl,
      analysis.chapterIndex,
      analysis.contentHash,
      analysis.resolverVersion,
      analysis.characterRevision,
      analysis.status,
      analysis.error,
      analysis.createdAt,
      analysis.updatedAt,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun upsertSegments(segments: List<ChapterSpeechSegmentEntity>)`
   */
  static async upsertSegments(context: Context, segments: ChapterSpeechSegment[]): Promise<void> {
    const sql: string = 'insert or replace into `chapter_speech_segments` (`id`, `analysisId`, `bookUrl`, `chapterIndex`, `paragraphIndex`, `start`, `end`, `chapterPosition`, `text`, `roleType`, `characterId`, `characterName`, `emotion`, `confidence`, `source`, `userLocked`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const row of segments) {
        const args: RdbValue[] = [
          row.id,
          row.analysisId,
          row.bookUrl,
          row.chapterIndex,
          row.paragraphIndex,
          row.start,
          row.end,
          row.chapterPosition,
          row.text,
          row.roleType,
          row.characterId ?? null,
          row.characterName,
          row.emotion,
          row.confidence,
          row.source,
          row.userLocked,
          row.createdAt,
          row.updatedAt,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }


  /**
   * 上游 `ChapterSpeechDao.kt:41-48` `@Transaction suspend fun replaceSegments(analysisId, segments)`：
   * 先删该分析的旧分段，非空再整批写回。
   */
  static async replaceSegments(context: Context, analysisId: string,
    segments: ChapterSpeechSegment[]): Promise<void> {
    await RdbQuery.inTransaction(context, async () => {
      await ChapterSpeechDao.deleteSegments(context, analysisId);
      if (segments.length > 0) {
        await ChapterSpeechDao.upsertSegments(context, segments);
      }
    });
  }

  /**
   * 上游 `ChapterSpeechDao.kt:50-57` `@Transaction suspend fun saveAnalysis(analysis, segments)`：
   * 写分析行，再整体替换它的分段。
   */
  static async saveAnalysis(context: Context, analysis: ChapterSpeechAnalysis,
    segments: ChapterSpeechSegment[]): Promise<void> {
    await RdbQuery.inTransaction(context, async () => {
      await ChapterSpeechDao.upsertAnalysis(context, analysis);
      await ChapterSpeechDao.replaceSegments(context, analysis.id, segments);
    });
  }

  /**
   * 上游 `ChapterSpeechDao.kt:65-69` `@Transaction suspend fun deleteChapter(bookUrl, chapterIndex)`：
   * 该章的分段与分析行一起删。
   */
  static async deleteChapter(context: Context, bookUrl: string, chapterIndex: number): Promise<void> {
    await RdbQuery.inTransaction(context, async () => {
      await ChapterSpeechDao.deleteChapterSegments(context, bookUrl, chapterIndex);
      await ChapterSpeechDao.deleteChapterAnalyses(context, bookUrl, chapterIndex);
    });
  }

  private static readChapterSpeechAnalysis(resultSet: relationalStore.ResultSet): ChapterSpeechAnalysis {
    return {
      id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id')),
      bookUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookUrl')),
      chapterIndex: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'chapterIndex')),
      contentHash: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'contentHash')),
      resolverVersion: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'resolverVersion')),
      characterRevision: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'characterRevision')),
      status: speechAnalysisStatusFromStorage(RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'status'))),
      error: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'error')),
      createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt')),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt')),
    };
  }
  private static readChapterSpeechSegment(resultSet: relationalStore.ResultSet): ChapterSpeechSegment {
    return {
      id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id')),
      analysisId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'analysisId')),
      bookUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookUrl')),
      chapterIndex: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'chapterIndex')),
      paragraphIndex: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'paragraphIndex')),
      start: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'start')),
      end: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'end')),
      chapterPosition: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'chapterPosition')),
      text: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'text')),
      roleType: speechRoleTypeFromStorage(RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'roleType'))),
      characterId: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'characterId')) ?? null,
      characterName: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'characterName')),
      emotion: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'emotion')),
      confidence: RdbCodec.real(resultSet, RdbCodec.column(resultSet, 'confidence')),
      source: speechResolutionSourceFromStorage(RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'source'))),
      userLocked: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'userLocked')),
      createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt')),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt')),
      voiceEffect: '',
    };
  }
}
