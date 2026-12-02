import { RdbQuery } from './RdbQuery';
import { ChapterSpeechDao } from './dao/ChapterSpeechDao';
import {
  ChapterSpeechAnalysis,
  ChapterSpeechSegment
} from '../model/readaloud/ReadAloudSpeechModels';

/**
 * 章节朗读分析结果的仓储，逐条对应上游
 * `app/src/main/java/io/legado/app/domain/gateway/ChapterSpeechGateway.kt`（22 行）
 * 与 `app/src/main/java/io/legado/app/data/repository/ChapterSpeechRepository.kt`（130 行）：
 *   getAnalysis / upsertAnalysis / saveAnalysis / getSegments / replaceSegments / deleteChapter
 *
 * 两张表逐列对齐上游 `app/src/main/java/io/legado/app/data/entities/ReadAloudSpeech.kt:70-130`
 * 的两个 Room 实体；语句本身在 `ChapterSpeechDao`，本层只负责组合事务与返回值形状。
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
   *
   * 上游返回 `ChapterSpeechAnalysisEntity?`，本地调用方按 `null` 判空，这里把
   * DAO 的 `undefined` 统一换成 `null`（与既有调用点保持一致，不改调用方）。
   */
  static async getAnalysis(
    context: Context,
    bookUrl: string,
    chapterIndex: number,
    contentHash: string,
    resolverVersion: string
  ): Promise<ChapterSpeechAnalysis | null> {
    const analysis: ChapterSpeechAnalysis | undefined =
      await ChapterSpeechDao.getAnalysis(context, bookUrl, chapterIndex, contentHash, resolverVersion);
    return analysis === undefined ? null : analysis;
  }

  /** 上游 `upsertAnalysis`：只写分析头，不动片段。 */
  static async upsertAnalysis(context: Context, analysis: ChapterSpeechAnalysis): Promise<void> {
    await ChapterSpeechDao.upsertAnalysis(context, analysis);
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
    await RdbQuery.inTransaction(context, async () => {
      await ChapterSpeechDao.upsertAnalysis(context, analysis);
      await ChapterSpeechDao.deleteSegments(context, analysis.id);
      if (segments.length > 0) {
        await ChapterSpeechDao.upsertSegments(context, segments);
      }
    });
  }

  /** 上游 `getSegments`：`order by paragraphIndex, start, end`。 */
  static async getSegments(context: Context, analysisId: string): Promise<ChapterSpeechSegment[]> {
    return await ChapterSpeechDao.getSegments(context, analysisId);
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
    await RdbQuery.inTransaction(context, async () => {
      await ChapterSpeechDao.deleteSegments(context, analysisId);
      if (segments.length > 0) {
        await ChapterSpeechDao.upsertSegments(context, segments);
      }
    });
  }

  /** 上游 `deleteChapter`：先删片段再删分析头（顺序与上游一致）。 */
  static async deleteChapter(context: Context, bookUrl: string, chapterIndex: number): Promise<void> {
    await RdbQuery.inTransaction(context, async () => {
      await ChapterSpeechDao.deleteChapterSegments(context, bookUrl, chapterIndex);
      await ChapterSpeechDao.deleteChapterAnalyses(context, bookUrl, chapterIndex);
    });
  }
}
