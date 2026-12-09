/**
 * 章节发音分析（规则分片 → 落库），逐条对齐上游
 * `app/src/main/java/io/legado/app/domain/usecase/AnalyzeChapterSpeechUseCase.kt`（97 行）。
 *
 * 职责：
 * 1. 用「书 + 章 + 正文指纹 + 分片器版本」查缓存，命中 Success/Partial 就直接返回；
 * 2. 未命中时用规则分片器切一遍，拿到 draft 后转成落库实体并整批保存；
 * 3. 只要还有「角色/心理活动」型片段没定到人，状态就是 Partial（等人名解析补上）。
 *
 * 缓存键的四元组是上游刻意设计：换分片方式 → resolverVersion 变；
 * 正文改动 → contentHash 变；两者任一变化都自然 miss，不需要手动清缓存。
 */
import {
  CanonicalSpeechParagraph,
  ChapterSpeechAnalysis,
  ChapterSpeechAnalysisResult,
  ChapterSpeechSegment,
  SPEECH_ANALYSIS_STATUS_PARTIAL,
  SPEECH_ANALYSIS_STATUS_SUCCESS,
  SpeechAnalysisStatus,
  speechRoleRequiresSpeakerResolution
} from '../../model/readaloud/ReadAloudSpeechModels';
import { chapterContentHash, speechAnalysisId, speechSegmentId } from '../../model/readaloud/SpeechIdentity';
import { ChapterSpeechRepository } from '../../data/repository/ChapterSpeechRepository';
import { RuleBasedSpeechSegmenter } from '../../reader/speech/RuleBasedSpeechSegmenter';
import { SpeechSegmentDraft } from '../../model/readaloud/ReadAloudSpeechModels';
import { appContainer } from '../../di/AppContainer';

export class AnalyzeChapterSpeechUseCase {
  /**
   * 取或算一份章节分析。
   * `allowRoleSplits` 由分片方式决定（只有 `symbols` 档为真），与上游 policy 同义。
   */
  static async invoke(
    context: Context,
    bookUrl: string,
    chapterIndex: number,
    paragraphs: CanonicalSpeechParagraph[],
    resolverVersion: string,
    allowRoleSplits: boolean,
    now: number
  ): Promise<ChapterSpeechAnalysisResult> {
    const contentHash: string = chapterContentHash(paragraphs);
    const cached: ChapterSpeechAnalysis | null = await appContainer().chapterSpeech.getAnalysis(
      context, bookUrl, chapterIndex, contentHash, resolverVersion
    );
    if (cached !== null
      && (cached.status === SPEECH_ANALYSIS_STATUS_SUCCESS || cached.status === SPEECH_ANALYSIS_STATUS_PARTIAL)) {
      const segments: ChapterSpeechSegment[] = await appContainer().chapterSpeech.getSegments(context, cached.id);
      const fromCache: ChapterSpeechAnalysisResult = {
        analysis: cached,
        segments: segments,
        fromCache: true,
        characterPerformances: []
      };
      return fromCache;
    }

    const analysisId: string = speechAnalysisId(bookUrl, chapterIndex, contentHash, resolverVersion);
    const drafts: SpeechSegmentDraft[] = RuleBasedSpeechSegmenter.segmentSpeechChapter(paragraphs, allowRoleSplits);
    const segments: ChapterSpeechSegment[] = [];
    let needsSpeaker: boolean = false;
    for (let i = 0; i < drafts.length; i++) {
      const draft: SpeechSegmentDraft = drafts[i];
      if (speechRoleRequiresSpeakerResolution(draft.roleType)) {
        needsSpeaker = true;
      }
      const segment: ChapterSpeechSegment = {
        id: speechSegmentId(analysisId, draft.paragraphIndex, draft.start, draft.end),
        analysisId: analysisId,
        bookUrl: bookUrl,
        chapterIndex: chapterIndex,
        paragraphIndex: draft.paragraphIndex,
        start: draft.start,
        end: draft.end,
        chapterPosition: draft.chapterPosition,
        text: draft.text,
        roleType: draft.roleType,
        characterId: draft.characterId,
        characterName: '',
        emotion: draft.emotion,
        voiceEffect: draft.voiceEffect,
        confidence: draft.confidence,
        source: draft.source,
        userLocked: false,
        createdAt: now,
        updatedAt: now
      };
      segments.push(segment);
    }
    const status: SpeechAnalysisStatus =
      needsSpeaker ? SPEECH_ANALYSIS_STATUS_PARTIAL : SPEECH_ANALYSIS_STATUS_SUCCESS;
    const analysis: ChapterSpeechAnalysis = {
      id: analysisId,
      bookUrl: bookUrl,
      chapterIndex: chapterIndex,
      contentHash: contentHash,
      resolverVersion: resolverVersion,
      // 这一步还没解析人名，角色版本留空，交给 ResolveLocalSpeakers 填。
      characterRevision: '',
      status: status,
      error: '',
      // 上游 `createdAt = cached?.createdAt ?: now`：重算同一份分析时保留首次创建时间。
      createdAt: cached === null ? now : cached.createdAt,
      updatedAt: now
    };
    await appContainer().chapterSpeech.saveAnalysis(context, analysis, segments);
    const fresh: ChapterSpeechAnalysisResult = {
      analysis: analysis,
      segments: segments,
      fromCache: false,
      characterPerformances: []
    };
    return fresh;
  }
}
