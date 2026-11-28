import { relationalStore } from '@kit.ArkData';
import { RdbStore } from './RdbStore';
import { RdbSchema } from './RdbSchema';
import { RdbCodec } from './RdbCodec';
import {
  ChapterSpeechAnalysis,
  ChapterSpeechSegment,
  SPEECH_ANALYSIS_STATUS_PENDING,
  SPEECH_SOURCE_RULE,
  SpeechAnalysisStatus,
  speechAnalysisStatusFromStorage,
  speechResolutionSourceFromStorage,
  speechRoleTypeFromStorage
} from '../model/readaloud/ReadAloudSpeechModels';

/**
 * 章节朗读分析结果的仓储，逐条对应上游
 * `app/src/main/java/io/legado/app/domain/gateway/ChapterSpeechGateway.kt`（22 行）
 * 与 `app/src/main/java/io/legado/app/data/repository/ChapterSpeechRepository.kt`（130 行）：
 *   getAnalysis / upsertAnalysis / saveAnalysis / getSegments / replaceSegments / deleteChapter
 *
 * 两张表由 `RdbSchema.ets` 的 v22 批建出，逐列对齐上游
 * `app/src/main/java/io/legado/app/data/entities/ReadAloudSpeech.kt:70-130` 的两个 Room 实体。
 *
 * 为什么需要这一层：「AI 理解分片」和「AI 补全」都要花钱调模型，
 * 同一章同样分片方式下重算毫无意义；缓存键是
 * 「书 + 章 + 正文指纹(contentHash) + 分片器版本(resolverVersion)」这四元组，
 * 换分片方式、换角色表、正文变动都会让旧记录自然失效，不需要手动清理。
 */

/** 写入片段时的断言失败信息（上游 `require` 的等价物）。 */
const SEGMENT_ANALYSIS_MISMATCH: string = '所有片段必须属于同一个分析记录';

export class ChapterSpeechRepository {
  /**
   * 上游 `getAnalysis`：
   * `select * from chapter_speech_analysis where bookUrl = ? and chapterIndex = ?
   *  and contentHash = ? and resolverVersion = ? limit 1`
   */
  static async getAnalysis(
    context: Context,
    bookUrl: string,
    chapterIndex: number,
    contentHash: string,
    resolverVersion: string
  ): Promise<ChapterSpeechAnalysis | null> {
    const store = await ChapterSpeechRepository.store(context);
    const sql: string = 'SELECT * FROM chapter_speech_analysis WHERE bookUrl = ? AND chapterIndex = ? ' +
      'AND contentHash = ? AND resolverVersion = ? LIMIT 1';
    const args: relationalStore.ValueType[] = [bookUrl, chapterIndex, contentHash, resolverVersion];
    const resultSet = await store.querySql(sql, args);
    try {
      if (!resultSet.goToNextRow()) {
        return null;
      }
      return ChapterSpeechRepository.readAnalysis(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /** 上游 `upsertAnalysis`：只写分析头，不动片段。 */
  static async upsertAnalysis(context: Context, analysis: ChapterSpeechAnalysis): Promise<void> {
    const store = await ChapterSpeechRepository.store(context);
    await store.executeSql(ChapterSpeechRepository.insertAnalysisSql(), ChapterSpeechRepository.analysisArgs(analysis));
  }

  /**
   * 上游 `saveAnalysis`：写分析头 + 整批替换片段，**同一事务**。
   * 上游用 `@Transaction` 包住 `upsertAnalysis` + `replaceSegments`，
   * 避免「头写了片段没写」留下一条永远 Partial 的记录。
   */
  static async saveAnalysis(
    context: Context,
    analysis: ChapterSpeechAnalysis,
    segments: ChapterSpeechSegment[]
  ): Promise<void> {
    for (let i = 0; i < segments.length; i++) {
      if (segments[i].analysisId !== analysis.id) {
        throw new Error(`${SEGMENT_ANALYSIS_MISMATCH}：期望 ${analysis.id}，实际 ${segments[i].analysisId}`);
      }
    }
    const store = await ChapterSpeechRepository.store(context);
    store.beginTransaction();
    try {
      await store.executeSql(ChapterSpeechRepository.insertAnalysisSql(), ChapterSpeechRepository.analysisArgs(analysis));
      await store.executeSql('DELETE FROM chapter_speech_segments WHERE analysisId = ?', [analysis.id]);
      if (segments.length > 0) {
        const sql: string = ChapterSpeechRepository.insertSegmentSql();
        for (let i = 0; i < segments.length; i++) {
          await store.executeSql(sql, ChapterSpeechRepository.segmentArgs(segments[i]));
        }
      }
      store.commit();
    } catch (error) {
      store.rollBack();
      throw error as Error;
    }
  }

  /** 上游 `getSegments`：`order by paragraphIndex, start, end`。 */
  static async getSegments(context: Context, analysisId: string): Promise<ChapterSpeechSegment[]> {
    const store = await ChapterSpeechRepository.store(context);
    const sql: string = 'SELECT * FROM chapter_speech_segments WHERE analysisId = ? ' +
      'ORDER BY paragraphIndex, start, "end"';
    const resultSet = await store.querySql(sql, [analysisId]);
    const segments: ChapterSpeechSegment[] = [];
    try {
      while (resultSet.goToNextRow()) {
        segments.push(ChapterSpeechRepository.readSegment(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return segments;
  }

  /** 上游 `replaceSegments`：删了再整批写，同一事务。 */
  static async replaceSegments(
    context: Context,
    analysisId: string,
    segments: ChapterSpeechSegment[]
  ): Promise<void> {
    for (let i = 0; i < segments.length; i++) {
      if (segments[i].analysisId !== analysisId) {
        throw new Error(`${SEGMENT_ANALYSIS_MISMATCH}：期望 ${analysisId}，实际 ${segments[i].analysisId}`);
      }
    }
    const store = await ChapterSpeechRepository.store(context);
    store.beginTransaction();
    try {
      await store.executeSql('DELETE FROM chapter_speech_segments WHERE analysisId = ?', [analysisId]);
      if (segments.length > 0) {
        const sql: string = ChapterSpeechRepository.insertSegmentSql();
        for (let i = 0; i < segments.length; i++) {
          await store.executeSql(sql, ChapterSpeechRepository.segmentArgs(segments[i]));
        }
      }
      store.commit();
    } catch (error) {
      store.rollBack();
      throw error as Error;
    }
  }

  /** 上游 `deleteChapter`：先删片段再删分析头（顺序与上游一致）。 */
  static async deleteChapter(context: Context, bookUrl: string, chapterIndex: number): Promise<void> {
    const store = await ChapterSpeechRepository.store(context);
    store.beginTransaction();
    try {
      await store.executeSql(
        'DELETE FROM chapter_speech_segments WHERE bookUrl = ? AND chapterIndex = ?',
        [bookUrl, chapterIndex]
      );
      await store.executeSql(
        'DELETE FROM chapter_speech_analysis WHERE bookUrl = ? AND chapterIndex = ?',
        [bookUrl, chapterIndex]
      );
      store.commit();
    } catch (error) {
      store.rollBack();
      throw error as Error;
    }
  }

  // ===== 行映射 =====

  private static readAnalysis(resultSet: relationalStore.ResultSet): ChapterSpeechAnalysis {
    const statusRaw: string = RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'status'), SPEECH_ANALYSIS_STATUS_PENDING);
    const status: SpeechAnalysisStatus = speechAnalysisStatusFromStorage(statusRaw);
    const analysis: ChapterSpeechAnalysis = {
      id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id'), ''),
      bookUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookUrl'), ''),
      chapterIndex: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'chapterIndex'), 0),
      contentHash: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'contentHash'), ''),
      resolverVersion: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'resolverVersion'), ''),
      characterRevision: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'characterRevision'), ''),
      status: status,
      error: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'error'), ''),
      createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt'), 0),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt'), 0)
    };
    return analysis;
  }

  private static readSegment(resultSet: relationalStore.ResultSet): ChapterSpeechSegment {
    const roleRaw: string = RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'roleType'), 'narrator');
    const sourceRaw: string = RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'source'), SPEECH_SOURCE_RULE);
    const characterColumn: number = RdbCodec.column(resultSet, 'characterId');
    const characterId: string | null = resultSet.isColumnNull(characterColumn)
      ? null
      : RdbCodec.text(resultSet, characterColumn, '');
    const segment: ChapterSpeechSegment = {
      id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id'), ''),
      analysisId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'analysisId'), ''),
      bookUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookUrl'), ''),
      chapterIndex: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'chapterIndex'), 0),
      paragraphIndex: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'paragraphIndex'), 0),
      start: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'start'), 0),
      end: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'end'), 0),
      chapterPosition: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'chapterPosition'), 0),
      text: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'text'), ''),
      roleType: speechRoleTypeFromStorage(roleRaw),
      characterId: characterId,
      characterName: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'characterName'), ''),
      emotion: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'emotion'), ''),
      voiceEffect: '',
      confidence: RdbCodec.real(resultSet, RdbCodec.column(resultSet, 'confidence'), 0),
      source: speechResolutionSourceFromStorage(sourceRaw),
      userLocked: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'userLocked'), false),
      createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt'), 0),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt'), 0)
    };
    return segment;
  }

  // ===== SQL 与参数 =====

  private static insertAnalysisSql(): string {
    return 'INSERT OR REPLACE INTO chapter_speech_analysis ' +
      '(id, bookUrl, chapterIndex, contentHash, resolverVersion, characterRevision, status, error, ' +
      'createdAt, updatedAt) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
  }

  private static analysisArgs(analysis: ChapterSpeechAnalysis): relationalStore.ValueType[] {
    const args: relationalStore.ValueType[] = [
      analysis.id, analysis.bookUrl, analysis.chapterIndex, analysis.contentHash,
      analysis.resolverVersion, analysis.characterRevision, analysis.status, analysis.error,
      analysis.createdAt, analysis.updatedAt
    ];
    return args;
  }

  private static insertSegmentSql(): string {
    return 'INSERT OR REPLACE INTO chapter_speech_segments ' +
      '(id, analysisId, bookUrl, chapterIndex, paragraphIndex, start, "end", chapterPosition, text, ' +
      'roleType, characterId, characterName, emotion, confidence, source, userLocked, createdAt, updatedAt) ' +
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
  }

  private static segmentArgs(segment: ChapterSpeechSegment): relationalStore.ValueType[] {
    const args: relationalStore.ValueType[] = [
      segment.id, segment.analysisId, segment.bookUrl, segment.chapterIndex, segment.paragraphIndex,
      segment.start, segment.end, segment.chapterPosition, segment.text, segment.roleType,
      segment.characterId === null ? null : segment.characterId, segment.characterName,
      segment.emotion, segment.confidence, segment.source, segment.userLocked ? 1 : 0,
      segment.createdAt, segment.updatedAt
    ];
    return args;
  }

  private static async store(context: Context): Promise<relationalStore.RdbStore> {
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    return store;
  }
}
