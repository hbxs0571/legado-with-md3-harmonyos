/**
 * 用本机角色档案给「角色/心理活动」型片段定人，逐条对齐上游
 * `app/src/main/java/io/legado/app/domain/usecase/ResolveLocalSpeakersUseCase.kt`（106 行）。
 *
 * 关键语义（与上游逐条一致）：
 * - 角色档案取 `book_character_profiles` 里 `status == ACTIVE` 的前 200 条；
 * - 角色版本号 = `"local-character-resolver-v1:" + characterRevision(characters)`，
 *   与已存的一致就**直接返回带演出档案的结果**（不重算、不重写库）；
 * - 否则先把「上一轮靠本地规则定的人」全部退回未定（`source == local && !userLocked`），
 *   置信回落到 0.72 上限，再跑一遍人名解析——这样角色改名/删别名后旧结论不会残留；
 * - 仍有未定人的角色片段 → `Partial`，否则 `Success`。
 */
import {
  CanonicalSpeechParagraph,
  ChapterSpeechAnalysis,
  ChapterSpeechAnalysisResult,
  ChapterSpeechSegment,
  CharacterPerformanceProfile,
  defaultCharacterPerformanceProfile,
  SPEECH_ANALYSIS_STATUS_PARTIAL,
  SPEECH_ANALYSIS_STATUS_SUCCESS,
  SPEECH_SOURCE_LOCAL,
  SPEECH_SOURCE_RULE,
  SpeechAnalysisStatus,
  SpeechRoleType,
  speechRoleRequiresSpeakerResolution,
  SpeakerCharacter
} from '../../model/readaloud/ReadAloudSpeechModels';
import { characterRevision } from '../../model/readaloud/SpeechIdentity';
import { ChapterSpeechRepository } from '../../data/repository/ChapterSpeechRepository';
import { BookKnowledgeRepository, BookCharacterProfile, BK_STATUS_ACTIVE } from '../../data/repository/BookKnowledgeRepository';
import { LOCAL_CHARACTER_RESOLVER_VERSION, LocalCharacterSpeakerResolver } from '../../reader/speech/LocalCharacterSpeakerResolver';
import { appContainer } from '../../di/AppContainer';

/** 角色档案里「本地规则定下的」置信上限（上游 `0.72f`）。 */
const RULE_CONFIDENCE_CEILING: number = 0.72;
/** 一次取多少条角色档案（上游 200）。 */
const PROFILE_LIMIT: number = 200;

export class ResolveLocalSpeakersUseCase {
  static async invoke(
    context: Context,
    analysisResult: ChapterSpeechAnalysisResult,
    paragraphs: CanonicalSpeechParagraph[],
    now: number
  ): Promise<ChapterSpeechAnalysisResult> {
    const profiles: BookCharacterProfile[] = await appContainer().bookKnowledge.getCharacterProfiles(
      context, analysisResult.analysis.bookUrl, PROFILE_LIMIT
    );
    const characters: SpeakerCharacter[] = [];
    const performances: CharacterPerformanceProfile[] = [];
    for (let i = 0; i < profiles.length; i++) {
      const profile: BookCharacterProfile = profiles[i];
      // 上游 `.filter { it.status == STATUS_ACTIVE }`：删除/待定的档案不参与解析。
      if (profile.status !== BK_STATUS_ACTIVE) {
        continue;
      }
      const character: SpeakerCharacter = {
        id: profile.id,
        name: profile.name,
        aliases: ResolveLocalSpeakersUseCase.parseAliases(profile.aliasesJson),
        role: profile.role,
        voiceGender: profile.voiceGender,
        voiceAgeBand: profile.voiceAgeBand,
        updatedAt: profile.updatedAt
      };
      characters.push(character);
      const performance: CharacterPerformanceProfile = {
        characterId: profile.id,
        role: profile.role,
        voiceGender: profile.voiceGender,
        voiceAgeBand: profile.voiceAgeBand,
        personality: profile.personality,
        updatedAt: profile.updatedAt
      };
      performances.push(performance);
    }
    const revision: string = `${LOCAL_CHARACTER_RESOLVER_VERSION}:${characterRevision(characters)}`;
    // 角色表没动过 → 上次的结论仍然有效，直接带上演出档案返回。
    if (analysisResult.analysis.characterRevision === revision) {
      const cached: ChapterSpeechAnalysisResult = {
        analysis: analysisResult.analysis,
        segments: analysisResult.segments,
        fromCache: true,
        characterPerformances: performances
      };
      return cached;
    }

    const resetSegments: ChapterSpeechSegment[] = [];
    for (let i = 0; i < analysisResult.segments.length; i++) {
      const segment: ChapterSpeechSegment = analysisResult.segments[i];
      if (segment.source === SPEECH_SOURCE_LOCAL && !segment.userLocked) {
        resetSegments.push(ResolveLocalSpeakersUseCase.resetToUndecided(segment));
      } else {
        resetSegments.push(segment);
      }
    }
    const resolved: ChapterSpeechSegment[] = LocalCharacterSpeakerResolver.resolve(
      paragraphs, resetSegments, characters
    );
    let needsSpeaker: boolean = false;
    for (let i = 0; i < resolved.length; i++) {
      const segment: ChapterSpeechSegment = resolved[i];
      if (segment.characterId === null && speechRoleRequiresSpeakerResolution(segment.roleType)) {
        needsSpeaker = true;
        break;
      }
    }
    const status: SpeechAnalysisStatus =
      needsSpeaker ? SPEECH_ANALYSIS_STATUS_PARTIAL : SPEECH_ANALYSIS_STATUS_SUCCESS;
    const analysis: ChapterSpeechAnalysis = {
      id: analysisResult.analysis.id,
      bookUrl: analysisResult.analysis.bookUrl,
      chapterIndex: analysisResult.analysis.chapterIndex,
      contentHash: analysisResult.analysis.contentHash,
      resolverVersion: analysisResult.analysis.resolverVersion,
      characterRevision: revision,
      status: status,
      error: analysisResult.analysis.error,
      createdAt: analysisResult.analysis.createdAt,
      updatedAt: now
    };
    await appContainer().chapterSpeech.saveAnalysis(context, analysis, resolved);
    const result: ChapterSpeechAnalysisResult = {
      analysis: analysis,
      segments: resolved,
      fromCache: false,
      characterPerformances: performances
    };
    return result;
  }

  /** 上游：把上一轮本地规则定下的人退回未定，置信回落到 0.72 以内、来源改回 rule。 */
  private static resetToUndecided(segment: ChapterSpeechSegment): ChapterSpeechSegment {
    const confidence: number =
      segment.confidence > RULE_CONFIDENCE_CEILING ? RULE_CONFIDENCE_CEILING : segment.confidence;
    const reset: ChapterSpeechSegment = {
      id: segment.id,
      analysisId: segment.analysisId,
      bookUrl: segment.bookUrl,
      chapterIndex: segment.chapterIndex,
      paragraphIndex: segment.paragraphIndex,
      start: segment.start,
      end: segment.end,
      chapterPosition: segment.chapterPosition,
      text: segment.text,
      roleType: segment.roleType,
      characterId: null,
      characterName: '',
      emotion: segment.emotion,
      voiceEffect: segment.voiceEffect,
      confidence: confidence,
      source: SPEECH_SOURCE_RULE,
      userLocked: segment.userLocked,
      createdAt: segment.createdAt,
      updatedAt: segment.updatedAt
    };
    return reset;
  }

  /** `aliasesJson` 是字符串数组的 JSON；解析失败按空数组处理（上游 `getOrNull().orEmpty()`）。 */
  private static parseAliases(aliasesJson: string): string[] {
    if (aliasesJson.trim().length === 0) {
      return [];
    }
    try {
      const parsed: string[] = JSON.parse(aliasesJson) as string[];
      return parsed === null || parsed === undefined ? [] : parsed;
    } catch (error) {
      console.warn(`[ResolveLocalSpeakers] 别名 JSON 解析失败：${(error as Error).message}`);
      return [];
    }
  }
}
