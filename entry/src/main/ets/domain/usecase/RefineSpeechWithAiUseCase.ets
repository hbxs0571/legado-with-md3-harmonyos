/**
 * 用 AI 补全/重判章节发音片段，逐条对齐上游
 * `app/src/main/java/io/legado/app/domain/usecase/RefineSpeechWithAiUseCase.kt`（430 行）。
 *
 * 两种模式（上游同名枚举）：
 * - `rule_with_ai`：保住规则切出来的片段边界**不变**，只让模型对「置信不足」或「角色没定到人」
 *   的片段补判 `roleType / characterId / emotion / confidence`；
 * - `ai_understanding`：把段落先拆成 atom（从句级），让模型把 atom **分组**成片段，
 *   模型可以跨句合并、也可以把一句拆开——这是「AI 理解分片」的真正含义。
 *   但整段/整页划分下不启用（会把「一段 = 一个播放单元」的语义弄没）。
 *
 * 三条硬约束（上游 `require`，这里用抛错）：
 * 1. 模型必须对**每一块**都给出结论，缺一条就算失败（否则片段表会残缺）；
 * 2. 模型给的角色 id 必须在本机角色表里，编出来的 id 一律拒绝；
 * 3. `ai_understanding` 分组不得跨段，且必须**完整、不重复、按输入顺序**覆盖所有 atom。
 *
 * 版本号 `resolverVersion` 的前缀必须与纯规则共用 `ruleResolverVersion`，
 * 否则 AI 结果会被误判成「不是规则模式」而重复调模型。
 */
import {
  AI_REASONING_AUTO,
  AI_ROLE_SYSTEM,
  AI_ROLE_USER,
  AI_TASK_ANALYZE_SPEECH,
  AI_TASK_CHAT,
  AiGenerationParams,
  AiGenerateRequest,
  AiMessage
} from '../../model/AiGeneration';
import {
  CanonicalSpeechParagraph,
  ChapterSpeechAnalysis,
  ChapterSpeechAnalysisResult,
  ChapterSpeechSegment,
  CharacterPerformanceProfile,
  SPEECH_ANALYSIS_STATUS_PARTIAL,
  SPEECH_ANALYSIS_STATUS_SUCCESS,
  SPEECH_SOURCE_AI,
  SpeechAnalysisStatus,
  SpeechRoleType,
  speechEmotionFromStorage,
  speechRoleRequiresSpeakerResolution,
  speechRoleTypeFromStorage,
  SpeakerCharacter
} from '../../model/readaloud/ReadAloudSpeechModels';
import { speechSegmentId } from '../../model/readaloud/SpeechIdentity';
import { ChapterSpeechRepository } from '../../data/repository/ChapterSpeechRepository';
import { BookKnowledgeRepository, BookCharacterProfile, BK_STATUS_ACTIVE } from '../../data/repository/BookKnowledgeRepository';
import { md5Hex32 } from '../../data/security/BackupCrypto';
import { AiSpeechAtom, AiSpeechAtomizer } from '../../reader/speech/AiSpeechAtomizer';
import { AiProfileRepository, AiTaskPresetConfig } from '../../ai/AiProfileRepository';
import { AiTextGateway, aiTextGateway } from '../../ai/AiTextGateway';
import { AiToolAwareGenerationUseCase } from './AiToolAwareGenerationUseCase';
import { appContainer } from '../../di/AppContainer';

/** 本 usecase 的版本号（上游 `VERSION = "ai-speech-analysis-v1"`）。 */
export const AI_SPEECH_ANALYSIS_VERSION: string = 'ai-speech-analysis-v1';
/** 单次请求的正文上限（上游 `MAX_CHUNK_CHARS = 6_000`）。 */
const MAX_CHUNK_CHARS: number = 6000;
/** 低于这个置信度就算「规则没判断可靠」（上游 `HYBRID_CONFIDENCE_THRESHOLD = 0.75f`）。 */
const HYBRID_CONFIDENCE_THRESHOLD: number = 0.75;
/** 一次取多少条角色档案（与 `ResolveLocalSpeakersUseCase` 一致，上游 200）。 */
const PROFILE_LIMIT: number = 200;

/** 模型未配专用提示词时用的默认指令（上游 `DEFAULT_PROMPT` 原文）。 */
const DEFAULT_PROMPT: string =
  'Analyze fiction speech for text-to-speech. Distinguish narration, spoken dialogue, '
  + 'internal thought and unknown speech. Resolve speakers only from the supplied character IDs, '
  + 'infer emotion conservatively, and use null when uncertain.';

/** 一种模式下的 JSON 契约（上游 `systemPrompt` 里两段字符串）。 */
const CONTRACT_RULE_WITH_AI: string =
  '\nReturn one decision for every input segment.\n'
  + '{"segments":[{"segmentId":"string","roleType":"narrator|character|thought|unknown",'
  + '"characterId":"string|null",'
  + '"emotion":"neutral|cheerful|sad|angry|fearful|surprised|disgusted|whispering|calm",'
  + '"confidence":0.0}]}';

const CONTRACT_AI_UNDERSTANDING: string =
  '\nGroup every atom exactly once and in input order. Groups cannot cross paragraphs.\n'
  + '{"segments":[{"atomIds":["string"],"roleType":"narrator|character|thought|unknown",'
  + '"characterId":"string|null",'
  + '"emotion":"neutral|cheerful|sad|angry|fearful|surprised|disgusted|whispering|calm",'
  + '"confidence":0.0}]}';

/** 一条模型决策（`rule_with_ai` 用 segmentId，`ai_understanding` 用 atomIds）。 */
interface SpeechDecision {
  segmentId: string;
  atomIds: string[];
  roleType: SpeechRoleType;
  characterId: string | null;
  emotion: string;
  confidence: number;
}

export class RefineSpeechWithAiUseCase {
  /**
   * 上游 `resolverVersion(bookUrl, mode, policy)`：
   * `ruleResolverVersion(policy)` + 本 usecase 版本 + 模式 + 模型 id + 提示词指纹 + 角色表指纹。
   * 这样换模型、改提示词、改角色表都会让旧缓存失效。
   */
  static async resolverVersion(
    context: Context,
    bookUrl: string,
    mode: string,
    ruleResolverVersion: string
  ): Promise<string> {
    const preset: AiTaskPresetConfig | undefined = await RefineSpeechWithAiUseCase.resolvePreset(context);
    if (preset === undefined) {
      return ruleResolverVersion;
    }
    const characters: SpeakerCharacter[] =
      await RefineSpeechWithAiUseCase.activeCharacters(context, bookUrl);
    const prompt: string = RefineSpeechWithAiUseCase.systemPrompt(preset, mode);
    const parts: string[] = [];
    parts.push(ruleResolverVersion);
    parts.push(AI_SPEECH_ANALYSIS_VERSION);
    parts.push(mode);
    parts.push(preset.model.id);
    parts.push(md5Hex32(prompt));
    parts.push(md5Hex32(RefineSpeechWithAiUseCase.characterRevisionOf(characters)));
    return parts.join(':');
  }

  /**
   * 上游 `invoke(analysisResult, paragraphs, mode, reasoningLevel, policy, now)`。
   * `allowRoleSplits` 为假（整段/整页划分）时，`ai_understanding` 会退化成 `rule_with_ai`。
   */
  static async invoke(
    context: Context,
    analysisResult: ChapterSpeechAnalysisResult,
    paragraphs: CanonicalSpeechParagraph[],
    mode: string,
    reasoningLevel: string,
    allowRoleSplits: boolean,
    now: number
  ): Promise<ChapterSpeechAnalysisResult> {
    if (mode === 'rule') {
      return analysisResult;
    }
    const preset: AiTaskPresetConfig | undefined = await RefineSpeechWithAiUseCase.resolvePreset(context);
    if (preset === undefined) {
      console.warn('[RefineSpeech] 没有可用的 AI 任务预设（analyze_speech / chat 都没配），跳过 AI 分析');
      return analysisResult;
    }
    const characters: SpeakerCharacter[] = await RefineSpeechWithAiUseCase.activeCharacters(
      context, analysisResult.analysis.bookUrl
    );
    const profiles: CharacterPerformanceProfile[] = analysisResult.characterPerformances;

    let segments: ChapterSpeechSegment[];
    if (mode === 'ai_understanding' && allowRoleSplits
      && !RefineSpeechWithAiUseCase.hasLocked(analysisResult)) {
      segments = await RefineSpeechWithAiUseCase.understandAtoms(
        context, preset, analysisResult, paragraphs, characters, reasoningLevel, now
      );
    } else {
      segments = await RefineSpeechWithAiUseCase.completeRuleSegments(
        context, preset, analysisResult, characters, reasoningLevel, now
      );
    }
    let needsSpeaker: boolean = false;
    for (let i = 0; i < segments.length; i++) {
      const segment: ChapterSpeechSegment = segments[i];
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
      characterRevision: analysisResult.analysis.characterRevision,
      status: status,
      error: '',
      createdAt: analysisResult.analysis.createdAt,
      updatedAt: now
    };
    await appContainer().chapterSpeech.saveAnalysis(context, analysis, segments);
    const result: ChapterSpeechAnalysisResult = {
      analysis: analysis,
      segments: segments,
      fromCache: false,
      characterPerformances: profiles
    };
    return result;
  }

  /** 任一片段被用户锁过就不重切（上游 `segments.any(userLocked)`）。 */
  private static hasLocked(analysisResult: ChapterSpeechAnalysisResult): boolean {
    for (let i = 0; i < analysisResult.segments.length; i++) {
      if (analysisResult.segments[i].userLocked) {
        return true;
      }
    }
    return false;
  }

  /**
   * 上游 `completeRuleSegments`：只对「没把握」的片段问模型，其余原样保留。
   * 没把握 = 置信 < 0.75，或「角色型但没定到人」。
   */
  private static async completeRuleSegments(
    context: Context,
    preset: AiTaskPresetConfig,
    analysisResult: ChapterSpeechAnalysisResult,
    characters: SpeakerCharacter[],
    reasoningLevel: string,
    now: number
  ): Promise<ChapterSpeechSegment[]> {
    const candidates: ChapterSpeechSegment[] = [];
    for (let i = 0; i < analysisResult.segments.length; i++) {
      const segment: ChapterSpeechSegment = analysisResult.segments[i];
      if (segment.userLocked || segment.source === SPEECH_SOURCE_AI) {
        continue;
      }
      const unresolved: boolean =
        segment.characterId === null && speechRoleRequiresSpeakerResolution(segment.roleType);
      if (segment.confidence < HYBRID_CONFIDENCE_THRESHOLD || unresolved) {
        candidates.push(segment);
      }
    }
    if (candidates.length === 0) {
      return analysisResult.segments;
    }
    const updates: Map<string, SpeechDecision> = new Map<string, SpeechDecision>();
    const chunks: ChapterSpeechSegment[][] = RefineSpeechWithAiUseCase.chunkSegments(candidates);
    for (let c = 0; c < chunks.length; c++) {
      const chunk: ChapterSpeechSegment[] = chunks[c];
      const payload: string = RefineSpeechWithAiUseCase.segmentsPayload(characters, chunk);
      const text: string = await RefineSpeechWithAiUseCase.generate(
        context, preset, 'rule_with_ai', payload, reasoningLevel
      );
      const decisions: SpeechDecision[] = RefineSpeechWithAiUseCase.parseDecisions(text);
      const allowed: Set<string> = new Set<string>();
      for (let k = 0; k < chunk.length; k++) {
        allowed.add(chunk[k].id);
      }
      for (let k = 0; k < decisions.length; k++) {
        const decision: SpeechDecision = decisions[k];
        if (!allowed.has(decision.segmentId)) {
          throw new Error(`AI 返回了不在本批的片段：${decision.segmentId}`);
        }
        if (updates.has(decision.segmentId)) {
          throw new Error(`AI 重复返回同一条片段：${decision.segmentId}`);
        }
        if (decision.characterId !== null
          && !RefineSpeechWithAiUseCase.hasCharacter(characters, decision.characterId)) {
          throw new Error(`AI 编造了不存在的角色：${decision.characterId}`);
        }
        updates.set(decision.segmentId, decision);
      }
      // 上游 `require(updates.keys.containsAll(chunk.map(id)))`：一块里每一条都必须判到。
      for (let k = 0; k < chunk.length; k++) {
        if (!updates.has(chunk[k].id)) {
          throw new Error(`AI 漏判了片段：${chunk[k].id}`);
        }
      }
    }
    const result: ChapterSpeechSegment[] = [];
    for (let i = 0; i < analysisResult.segments.length; i++) {
      const segment: ChapterSpeechSegment = analysisResult.segments[i];
      const decision: SpeechDecision | undefined = updates.get(segment.id);
      if (decision === undefined) {
        result.push(segment);
        continue;
      }
      result.push(RefineSpeechWithAiUseCase.applyDecision(segment, decision, characters, now));
    }
    return result;
  }

  /**
   * 上游 `understandAtoms`：先 atom 化，让模型分组，再按分组重建片段。
   * 分组不得跨段、必须完整覆盖、顺序一致。
   */
  private static async understandAtoms(
    context: Context,
    preset: AiTaskPresetConfig,
    analysisResult: ChapterSpeechAnalysisResult,
    paragraphs: CanonicalSpeechParagraph[],
    characters: SpeakerCharacter[],
    reasoningLevel: string,
    now: number
  ): Promise<ChapterSpeechSegment[]> {
    const atoms: AiSpeechAtom[] = [];
    for (let i = 0; i < paragraphs.length; i++) {
      const perParagraph: AiSpeechAtom[] = AiSpeechAtomizer.atomize(paragraphs[i]);
      for (let k = 0; k < perParagraph.length; k++) {
        atoms.push(perParagraph[k]);
      }
    }
    if (atoms.length === 0) {
      return analysisResult.segments;
    }
    const atomById: Map<string, AiSpeechAtom> = new Map<string, AiSpeechAtom>();
    for (let i = 0; i < atoms.length; i++) {
      atomById.set(atoms[i].id, atoms[i]);
    }
    const paragraphByIndex: Map<number, CanonicalSpeechParagraph> =
      new Map<number, CanonicalSpeechParagraph>();
    for (let i = 0; i < paragraphs.length; i++) {
      paragraphByIndex.set(paragraphs[i].index, paragraphs[i]);
    }
    const decisions: SpeechDecision[] = [];
    const chunks: AiSpeechAtom[][] = RefineSpeechWithAiUseCase.chunkAtoms(atoms);
    for (let c = 0; c < chunks.length; c++) {
      const chunk: AiSpeechAtom[] = chunks[c];
      const payload: string = RefineSpeechWithAiUseCase.atomsPayload(characters, chunk);
      const text: string = await RefineSpeechWithAiUseCase.generate(
        context, preset, 'ai_understanding', payload, reasoningLevel
      );
      const chunkDecisions: SpeechDecision[] = RefineSpeechWithAiUseCase.parseDecisions(text);
      RefineSpeechWithAiUseCase.validateCoverage(chunk, chunkDecisions);
      for (let k = 0; k < chunkDecisions.length; k++) {
        const decision: SpeechDecision = chunkDecisions[k];
        if (decision.characterId !== null
          && !RefineSpeechWithAiUseCase.hasCharacter(characters, decision.characterId)) {
          throw new Error(`AI 编造了不存在的角色：${decision.characterId}`);
        }
        decisions.push(decision);
      }
    }
    const segments: ChapterSpeechSegment[] = [];
    for (let d = 0; d < decisions.length; d++) {
      const decision: SpeechDecision = decisions[d];
      const grouped: AiSpeechAtom[] = [];
      for (let k = 0; k < decision.atomIds.length; k++) {
        const atom: AiSpeechAtom | undefined = atomById.get(decision.atomIds[k]);
        if (atom === undefined) {
          throw new Error(`AI 返回了不存在的 atom：${decision.atomIds[k]}`);
        }
        grouped.push(atom);
      }
      if (grouped.length === 0) {
        throw new Error('AI 返回了空的 atom 分组');
      }
      const first: AiSpeechAtom = grouped[0];
      const last: AiSpeechAtom = grouped[grouped.length - 1];
      // 上游 `require(paragraphIndex.distinct().size == 1)`：一组不能跨段。
      const paragraphIndexes: Set<number> = new Set<number>();
      for (let k = 0; k < grouped.length; k++) {
        paragraphIndexes.add(grouped[k].paragraphIndex);
      }
      if (paragraphIndexes.size !== 1) {
        throw new Error(`AI 跨段合并了 atom：${decision.atomIds.join(',')}`);
      }
      const paragraph: CanonicalSpeechParagraph | undefined = paragraphByIndex.get(first.paragraphIndex);
      if (paragraph === undefined) {
        throw new Error(`找不到段 ${first.paragraphIndex}`);
      }
      const characterName: string = decision.characterId === null
        ? ''
        : RefineSpeechWithAiUseCase.characterNameOf(characters, decision.characterId);
      const segment: ChapterSpeechSegment = {
        id: speechSegmentId(analysisResult.analysis.id, first.paragraphIndex, first.start, last.end),
        analysisId: analysisResult.analysis.id,
        bookUrl: analysisResult.analysis.bookUrl,
        chapterIndex: analysisResult.analysis.chapterIndex,
        paragraphIndex: first.paragraphIndex,
        start: first.start,
        end: last.end,
        chapterPosition: paragraph.chapterPosition + first.start,
        text: paragraph.text.substring(first.start, last.end),
        roleType: decision.roleType,
        characterId: decision.characterId,
        characterName: characterName,
        emotion: decision.emotion,
        voiceEffect: '',
        confidence: decision.confidence,
        source: SPEECH_SOURCE_AI,
        userLocked: false,
        createdAt: now,
        updatedAt: now
      };
      segments.push(segment);
    }
    // 上游 `sortedWith(compareBy(paragraphIndex, start))`。
    segments.sort((left: ChapterSpeechSegment, right: ChapterSpeechSegment): number => {
      if (left.paragraphIndex !== right.paragraphIndex) {
        return left.paragraphIndex - right.paragraphIndex;
      }
      return left.start - right.start;
    });
    return segments;
  }

  /** 上游 `validateCoverage`：模型返回的 atom 必须与输入**完全一致**（不重、不漏、不乱序）。 */
  private static validateCoverage(chunk: AiSpeechAtom[], decisions: SpeechDecision[]): void {
    const returned: string[] = [];
    for (let i = 0; i < decisions.length; i++) {
      const decision: SpeechDecision = decisions[i];
      for (let k = 0; k < decision.atomIds.length; k++) {
        returned.push(decision.atomIds[k]);
      }
    }
    if (returned.length !== chunk.length) {
      throw new Error(`AI 分组数不匹配：期望 ${chunk.length} 个 atom，实际 ${returned.length} 个`);
    }
    for (let i = 0; i < chunk.length; i++) {
      if (returned[i] !== chunk[i].id) {
        throw new Error(`AI 分组顺序不匹配：第 ${i} 个期望 ${chunk[i].id}，实际 ${returned[i]}`);
      }
    }
  }

  /** 上游 `resolvePreset()`：先找 `analyze_speech` 预设，退回 `chat`。 */
  private static async resolvePreset(context: Context): Promise<AiTaskPresetConfig | undefined> {
    const speech: AiTaskPresetConfig | undefined =
      await appContainer().aiProfile.getTaskPreset(context, AI_TASK_ANALYZE_SPEECH);
    if (speech !== undefined) {
      return speech;
    }
    return await appContainer().aiProfile.getTaskPreset(context, AI_TASK_CHAT);
  }

  /** 取本书的活跃角色（供提示词与校验用）。 */
  private static async activeCharacters(context: Context,
    bookUrl: string): Promise<SpeakerCharacter[]> {
    if (bookUrl.length === 0) {
      return [];
    }
    const profiles: BookCharacterProfile[] =
      await appContainer().bookKnowledge.getCharacterProfiles(context, bookUrl, PROFILE_LIMIT);
    const characters: SpeakerCharacter[] = [];
    for (let i = 0; i < profiles.length; i++) {
      const profile: BookCharacterProfile = profiles[i];
      if (profile.status !== BK_STATUS_ACTIVE) {
        continue;
      }
      const character: SpeakerCharacter = {
        id: profile.id,
        name: profile.name,
        aliases: RefineSpeechWithAiUseCase.parseAliases(profile.aliasesJson),
        role: profile.role,
        voiceGender: profile.voiceGender,
        voiceAgeBand: profile.voiceAgeBand,
        updatedAt: profile.updatedAt
      };
      characters.push(character);
    }
    return characters;
  }

  /** 角色表指纹（给 resolverVersion 用）：id + updatedAt 按 id 排序后拼。 */
  private static characterRevisionOf(characters: SpeakerCharacter[]): string {
    const sorted: SpeakerCharacter[] = [];
    for (let i = 0; i < characters.length; i++) {
      sorted.push(characters[i]);
    }
    sorted.sort((left: SpeakerCharacter, right: SpeakerCharacter): number => {
      if (left.id < right.id) {
        return -1;
      }
      return left.id > right.id ? 1 : 0;
    });
    const parts: string[] = [];
    for (let i = 0; i < sorted.length; i++) {
      parts.push(`${sorted[i].id}:${sorted[i].updatedAt}`);
    }
    return parts.join('|');
  }

  /** 上游 `systemPrompt(preset, mode)`：自定义提示词优先，再补 JSON 契约。 */
  private static systemPrompt(preset: AiTaskPresetConfig, mode: string): string {
    const custom: string =
      preset.taskType === AI_TASK_ANALYZE_SPEECH ? preset.promptTemplate.trim() : '';
    const head: string = custom.length > 0 ? custom : DEFAULT_PROMPT;
    const base: string =
      `${head}\nReturn only one JSON object. Never rewrite text and never invent IDs.`;
    return mode === 'rule_with_ai' ? base + CONTRACT_RULE_WITH_AI : base + CONTRACT_AI_UNDERSTANDING;
  }

  /** 上游 `speechAnalysisParams`：温度恒 0；推理级别 AUTO 时不覆盖，交回预设。 */
  private static buildParams(preset: AiTaskPresetConfig, reasoningLevel: string): AiGenerateRequest {
    const level: string = reasoningLevel === AI_REASONING_AUTO || reasoningLevel.length === 0
      ? preset.params.reasoningLevel : reasoningLevel;
    // 上游 `speechAnalysisParams`：temperature 固定 0；reasoningLevel 为 AUTO 时交回 preset
    // （preset 自带的 MEDIUM 会把推理打开，默认思考的模型就把答案写进 reasoning_content，
    // 严格 JSON 契约直接失败——这是上游注释里点名的坑）。
    const params: AiGenerationParams = {
      temperature: 0,
      maxOutputTokens: preset.params.maxOutputTokens,
      topP: preset.params.topP,
      reasoningLevel: level
    };
    const request: AiGenerateRequest = {
      model: preset.model,
      messages: [],
      params: params,
      tools: []
    };
    return request;
  }

  /** 调模型拿文本；失败直接抛（上游 `getOrThrow()`）。 */
  private static async generate(
    context: Context,
    preset: AiTaskPresetConfig,
    mode: string,
    payload: string,
    reasoningLevel: string
  ): Promise<string> {
    const messages: AiMessage[] = [
      { role: AI_ROLE_SYSTEM, content: RefineSpeechWithAiUseCase.systemPrompt(preset, mode), toolCalls: [] },
      { role: AI_ROLE_USER, content: payload, toolCalls: [] }
    ];
    const skeleton: AiGenerateRequest =
      RefineSpeechWithAiUseCase.buildParams(preset, reasoningLevel);
    const request: AiGenerateRequest = {
      model: skeleton.model,
      messages: messages,
      params: skeleton.params,
      tools: []
    };
    const gateway: AiTextGateway = aiTextGateway();
    return await AiToolAwareGenerationUseCase.generate(context, gateway, request);
  }

  /** `rule_with_ai` 的请求载荷：角色表 + 本批片段。 */
  private static segmentsPayload(characters: SpeakerCharacter[],
    chunk: ChapterSpeechSegment[]): string {
    const characterEntries: string[] = RefineSpeechWithAiUseCase.characterEntries(characters);
    const segmentEntries: string[] = [];
    for (let i = 0; i < chunk.length; i++) {
      const s: ChapterSpeechSegment = chunk[i];
      const characterId: string =
        s.characterId === null ? 'null' : JSON.stringify(s.characterId);
      segmentEntries.push(
        `{"segmentId":${JSON.stringify(s.id)},"text":${JSON.stringify(s.text)},`
        + `"roleType":${JSON.stringify(s.roleType)},"characterId":${characterId},`
        + `"emotion":${JSON.stringify(s.emotion)},"confidence":${s.confidence}}`
      );
    }
    return `{"characters":[${characterEntries.join(',')}],"segments":[${segmentEntries.join(',')}]}`;
  }

  /** `ai_understanding` 的请求载荷：角色表 + 本批 atom。 */
  private static atomsPayload(characters: SpeakerCharacter[], chunk: AiSpeechAtom[]): string {
    const characterEntries: string[] = RefineSpeechWithAiUseCase.characterEntries(characters);
    const atomEntries: string[] = [];
    for (let i = 0; i < chunk.length; i++) {
      const a: AiSpeechAtom = chunk[i];
      atomEntries.push(`{"atomId":${JSON.stringify(a.id)},"text":${JSON.stringify(a.text)}}`);
    }
    return `{"characters":[${characterEntries.join(',')}],"atoms":[${atomEntries.join(',')}]}`;
  }

  /** 角色表的提示词形态（上游 `toPromptMap()` 七字段，本地没有 aliasesJson 的原文）。 */
  private static characterEntries(characters: SpeakerCharacter[]): string[] {
    const entries: string[] = [];
    for (let i = 0; i < characters.length; i++) {
      const c: SpeakerCharacter = characters[i];
      entries.push(
        `{"characterId":${JSON.stringify(c.id)},"name":${JSON.stringify(c.name)},`
        + `"role":${JSON.stringify(c.role)},"voiceGender":${JSON.stringify(c.voiceGender)},`
        + `"voiceAgeBand":${JSON.stringify(c.voiceAgeBand)}}`
      );
    }
    return entries;
  }

  /** 把模型返回的 JSON 解析成决策数组。 */
  private static parseDecisions(text: string): SpeechDecision[] {
    const start: number = text.indexOf('{');
    const end: number = text.lastIndexOf('}');
    if (start < 0 || end <= start) {
      throw new Error('AI 返回的不是合法 JSON');
    }
    const decoded: Object = JSON.parse(text.substring(start, end + 1)) as Object;
    const root: Record<string, Object> = decoded as Record<string, Object>;
    const segmentsValue: Object | undefined = root.segments;
    if (segmentsValue === undefined || segmentsValue === null) {
      throw new Error('AI 返回的 JSON 缺少 segments 字段');
    }
    const list: Object[] = segmentsValue as Object[];
    const decisions: SpeechDecision[] = [];
    for (let i = 0; i < list.length; i++) {
      const item: Record<string, Object> = list[i] as Record<string, Object>;
      const decision: SpeechDecision = {
        segmentId: RefineSpeechWithAiUseCase.optionalString(item, 'segmentId'),
        atomIds: RefineSpeechWithAiUseCase.stringArray(item, 'atomIds'),
        roleType: speechRoleTypeFromStorage(RefineSpeechWithAiUseCase.optionalString(item, 'roleType')),
        characterId: RefineSpeechWithAiUseCase.optionalNullableString(item, 'characterId'),
        emotion: speechEmotionFromStorage(RefineSpeechWithAiUseCase.optionalString(item, 'emotion')),
        confidence: RefineSpeechWithAiUseCase.optionalConfidence(item)
      };
      decisions.push(decision);
    }
    return decisions;
  }

  /** 上游 `optionalString(name)`：字段缺失或 null 都给空串。 */
  private static optionalString(item: Record<string, Object>, name: string): string {
    const value: Object | undefined = item[name];
    if (value === undefined || value === null) {
      return '';
    }
    return `${value}`;
  }

  /** 角色 id 可为 null（上游 `characterId: String?`）。 */
  private static optionalNullableString(item: Record<string, Object>, name: string): string | null {
    const value: Object | undefined = item[name];
    if (value === undefined || value === null) {
      return null;
    }
    const text: string = `${value}`;
    return text.length === 0 ? null : text;
  }

  /** 上游 `confidence()`：缺省 0，越界夹到 0..1。 */
  private static optionalConfidence(item: Record<string, Object>): number {
    const value: Object | undefined = item.confidence;
    if (value === undefined || value === null) {
      return 0;
    }
    const parsed: number = Number(value);
    if (Number.isNaN(parsed)) {
      return 0;
    }
    if (parsed < 0) {
      return 0;
    }
    return parsed > 1 ? 1 : parsed;
  }

  /** 字符串数组字段。 */
  private static stringArray(item: Record<string, Object>, name: string): string[] {
    const value: Object | undefined = item[name];
    const result: string[] = [];
    if (value === undefined || value === null) {
      return result;
    }
    const list: Object[] = value as Object[];
    for (let i = 0; i < list.length; i++) {
      result.push(`${list[i]}`);
    }
    return result;
  }

  /** 把一条决策落到片段上。 */
  private static applyDecision(
    segment: ChapterSpeechSegment,
    decision: SpeechDecision,
    characters: SpeakerCharacter[],
    now: number
  ): ChapterSpeechSegment {
    const isNarrator: boolean = decision.roleType === 'narrator';
    const characterId: string | null = isNarrator ? null : decision.characterId;
    const characterName: string = characterId === null
      ? '' : RefineSpeechWithAiUseCase.characterNameOf(characters, characterId);
    const updated: ChapterSpeechSegment = {
      id: segment.id,
      analysisId: segment.analysisId,
      bookUrl: segment.bookUrl,
      chapterIndex: segment.chapterIndex,
      paragraphIndex: segment.paragraphIndex,
      start: segment.start,
      end: segment.end,
      chapterPosition: segment.chapterPosition,
      text: segment.text,
      roleType: decision.roleType,
      characterId: characterId,
      characterName: characterName,
      emotion: decision.emotion,
      voiceEffect: segment.voiceEffect,
      confidence: decision.confidence,
      source: SPEECH_SOURCE_AI,
      userLocked: segment.userLocked,
      createdAt: segment.createdAt,
      updatedAt: now
    };
    return updated;
  }

  /** 按正文字数贪心切块（上游 `chunkByTextLength`）。 */
  private static chunkSegments(segments: ChapterSpeechSegment[]): ChapterSpeechSegment[][] {
    const chunks: ChapterSpeechSegment[][] = [];
    let current: ChapterSpeechSegment[] = [];
    let length: number = 0;
    for (let i = 0; i < segments.length; i++) {
      const segment: ChapterSpeechSegment = segments[i];
      if (current.length > 0 && length + segment.text.length > MAX_CHUNK_CHARS) {
        chunks.push(current);
        current = [];
        length = 0;
      }
      current.push(segment);
      length += segment.text.length;
    }
    if (current.length > 0) {
      chunks.push(current);
    }
    return chunks;
  }

  /** atom 版切块。 */
  private static chunkAtoms(atoms: AiSpeechAtom[]): AiSpeechAtom[][] {
    const chunks: AiSpeechAtom[][] = [];
    let current: AiSpeechAtom[] = [];
    let length: number = 0;
    for (let i = 0; i < atoms.length; i++) {
      const atom: AiSpeechAtom = atoms[i];
      if (current.length > 0 && length + atom.text.length > MAX_CHUNK_CHARS) {
        chunks.push(current);
        current = [];
        length = 0;
      }
      current.push(atom);
      length += atom.text.length;
    }
    if (current.length > 0) {
      chunks.push(current);
    }
    return chunks;
  }

  private static hasCharacter(characters: SpeakerCharacter[], id: string): boolean {
    for (let i = 0; i < characters.length; i++) {
      if (characters[i].id === id) {
        return true;
      }
    }
    return false;
  }

  private static characterNameOf(characters: SpeakerCharacter[], id: string): string {
    for (let i = 0; i < characters.length; i++) {
      if (characters[i].id === id) {
        return characters[i].name;
      }
    }
    return '';
  }

  /** `aliasesJson` 是字符串数组的 JSON；解析失败按空数组处理。 */
  private static parseAliases(aliasesJson: string): string[] {
    if (aliasesJson.trim().length === 0) {
      return [];
    }
    try {
      const parsed: string[] = JSON.parse(aliasesJson) as string[];
      return parsed === null || parsed === undefined ? [] : parsed;
    } catch (error) {
      console.warn(`[RefineSpeech] 别名 JSON 解析失败：${(error as Error).message}`);
      return [];
    }
  }
}
