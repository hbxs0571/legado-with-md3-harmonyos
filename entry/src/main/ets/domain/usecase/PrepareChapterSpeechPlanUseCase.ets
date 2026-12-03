/**
 * 章节发声计划编排，逐条对齐上游
 * `app/src/main/java/io/legado/app/domain/usecase/PrepareChapterSpeechPlanUseCase.kt`（92 行）。
 *
 * 五步（上游同名方法依次调用，本地合并成一个 `invoke`）：
 * 1. `requestedMode` = 用户选的章节分片方式；
 * 2. `resolverVersion`：规则模式用 `ruleResolverVersion(policy)`；AI 模式先问
 *    `RefineSpeechWithAiUseCase.resolverVersion`，**拿不到就退回规则版本号**；
 * 3. `effectiveMode`：若最终版本号等于规则版本号，说明 AI 那条路走不通（没配模型 /
 *    预设缺失），此时按规则模式继续，不去调模型；
 * 4. `AnalyzeChapterSpeechUseCase`（规则分片 + 落库，命中缓存直接返回）→
 *    `ResolveLocalSpeakersUseCase`（本地人名解析）；
 * 5. 规则模式到此为止；AI 模式再跑 `RefineSpeechWithAiUseCase`，**失败退回第 4 步结果**
 *    （上游 `runCatching { ... }.getOrDefault(locallyResolved)`）。
 *
 * 最后把片段转成 `SpeechPlanItem[]` 喂给 `buildSpeechPlan`。
 *
 * 版本号为什么必须前缀共用：`isRuleResolverVersion(resolverVersion, policy)` 是「是否要走 AI」
 * 的唯一判据，AI 的版本号以规则版本号开头，切换分片方式才能让两边的缓存一起失效。
 */
import {
  CanonicalSpeechParagraph,
  ChapterSpeechAnalysis,
  ChapterSpeechAnalysisResult,
  ChapterSpeechSegment,
  CharacterPerformanceProfile,
  SpeechPlanItem,
  SPEECH_ANALYSIS_AI_UNDERSTANDING,
  SPEECH_ANALYSIS_RULE,
  SPEECH_ANALYSIS_STATUS_FAILED,
  SpeechAnalysisMode
} from '../../model/readaloud/ReadAloudSpeechModels';
import { ReadAloudVoice } from '../../model/ReadAloudVoice';
import { AnalyzeChapterSpeechUseCase } from './AnalyzeChapterSpeechUseCase';
import { ResolveLocalSpeakersUseCase } from './ResolveLocalSpeakersUseCase';
import { RefineSpeechWithAiUseCase } from './RefineSpeechWithAiUseCase';
import { RULE_SEGMENTER_VERSION } from '../../reader/speech/RuleBasedSpeechSegmenter';

/**
 * 规则模式的版本号，逐条对齐上游 `ruleResolverVersion(policy)`：
 * `"${RuleBasedSpeechSegmenter.VERSION}:${policy.identifier}"`。
 *
 * 本地 `ContentSplitPolicy` 只在切分行为上有区别（`allowRoleSplits` + 标点集合），
 * 所以 identifier 用「模式:允许拆角色:标点集合」三段的等价形式拼，
 * 与上游 `ContentSplitPolicy.identifier` 同构即可（只当缓存键用）。
 */
export function ruleResolverVersion(contentSplitMode: string, contentSplitSymbols: string): string {
  const allowRoleSplits: boolean = contentSplitMode === 'symbols';
  const normalizedSymbols: string = contentSplitSymbols.trim().length === 0
    ? '' : contentSplitSymbols;
  const identifier: string =
    `${contentSplitMode}:${allowRoleSplits ? '1' : '0'}:${normalizedSymbols}`;
  return `${RULE_SEGMENTER_VERSION}:${identifier}`;
}

/** 是否为纯规则的版本号（上游 `isRuleResolverVersion`）。 */
export function isRuleResolverVersion(resolverVersion: string, contentSplitMode: string,
  contentSplitSymbols: string): boolean {
  return resolverVersion === ruleResolverVersion(contentSplitMode, contentSplitSymbols);
}

/** 编排入参（上游 `invoke` 的六个具名参数 + 本地多带的正文与开关）。 */
export interface PrepareSpeechPlanRequest {
  bookUrl: string;
  chapterIndex: number;
  paragraphs: CanonicalSpeechParagraph[];
  /** 用户选的章节分片方式（`rule` / `rule_with_ai` / `ai_understanding`）。 */
  analysisMode: string;
  /** 「分析推理级别」（七档，`off` 表示不推理）。 */
  analysisReasoningLevel: string;
  /** 多角色朗读开关：**唯一**的发声开关（上游 `ReadConfig.useMultiSpeaker`）。 */
  useMultiSpeaker: boolean;
  /** 切段模式（决定 `allowRoleSplits`）。 */
  contentSplitMode: string;
  contentSplitSymbols: string;
  /** 「朗读引擎与音色」页选中的默认音色 id，可为空串。 */
  preferredDefaultVoiceId: string;
  now: number;
}

/** 编排结果：分析结果 + 供 `buildSpeechPlan` 使用的片段。 */
export interface PrepareSpeechPlanResult {
  analysis: ChapterSpeechAnalysisResult;
  /** 实际生效的模式（AI 不可用时会退回 `rule`）。 */
  effectiveMode: SpeechAnalysisMode;
  /** 生效的版本号。 */
  resolverVersion: string;
}

export class PrepareChapterSpeechPlanUseCase {
  /**
   * 编排入口。返回的 `analysis.segments` 已是最终片段（含 AI 结论），
   * 调用方用 `toSpeechPlanItems` 转成 `SpeechPlanItem[]` 后交给 `buildSpeechPlan`。
   */
  static async invoke(context: Context, request: PrepareSpeechPlanRequest): Promise<PrepareSpeechPlanResult> {
    if (request.paragraphs.length === 0) {
      const emptyAnalysisBody: ChapterSpeechAnalysis = {
        id: '',
        bookUrl: request.bookUrl,
        chapterIndex: request.chapterIndex,
        contentHash: '',
        resolverVersion: '',
        characterRevision: '',
        status: SPEECH_ANALYSIS_STATUS_FAILED,
        error: '本章没有可朗读的正文',
        createdAt: request.now,
        updatedAt: request.now
      };
      const emptyAnalysis: ChapterSpeechAnalysisResult = {
        analysis: emptyAnalysisBody,
        segments: [],
        fromCache: false,
        characterPerformances: []
      };
      const emptyResult: PrepareSpeechPlanResult = {
        analysis: emptyAnalysis,
        effectiveMode: SPEECH_ANALYSIS_RULE,
        resolverVersion: ''
      };
      return emptyResult;
    }
    const requestedMode: string = request.analysisMode;
    const ruleVersion: string = ruleResolverVersion(
      request.contentSplitMode, request.contentSplitSymbols);
    // 第二步：规则模式直接用规则版本号；AI 模式先问 AI 侧（失败退回规则版本号）。
    let resolverVersion: string = ruleVersion;
    if (requestedMode !== SPEECH_ANALYSIS_RULE) {
      try {
        const aiVersion: string = await RefineSpeechWithAiUseCase.resolverVersion(
          context, request.bookUrl, requestedMode, ruleVersion
        );
        resolverVersion = aiVersion;
      } catch (error) {
        console.warn(`[SpeechPlan] 取 AI 版本号失败，按规则模式继续：${(error as Error).message}`);
        resolverVersion = ruleVersion;
      }
    }
    // 第三步：版本号仍等于规则版本号 → AI 那条路不可用，按规则跑。
    const effectiveMode: SpeechAnalysisMode = isRuleResolverVersion(
      resolverVersion, request.contentSplitMode, request.contentSplitSymbols)
      ? SPEECH_ANALYSIS_RULE : (requestedMode as SpeechAnalysisMode);
    const allowRoleSplits: boolean = request.contentSplitMode === 'symbols';

    // 第四步：规则分片（命中缓存直接返回）+ 本地人名解析。
    let analysisResult: ChapterSpeechAnalysisResult = await AnalyzeChapterSpeechUseCase.invoke(
      context, request.bookUrl, request.chapterIndex, request.paragraphs,
      resolverVersion, allowRoleSplits, request.now
    );
    analysisResult = await ResolveLocalSpeakersUseCase.invoke(
      context, analysisResult, request.paragraphs, request.now
    );

    // 第五步：AI 模式再精修一次；失败退回本地结果（上游 `getOrDefault`）。
    if (effectiveMode !== SPEECH_ANALYSIS_RULE) {
      try {
        analysisResult = await RefineSpeechWithAiUseCase.invoke(
          context, analysisResult, request.paragraphs, effectiveMode,
          request.analysisReasoningLevel, allowRoleSplits, request.now
        );
      } catch (error) {
        console.warn(`[SpeechPlan] AI 精修失败，沿用本地结果：${(error as Error).message}`);
      }
    }
    const result: PrepareSpeechPlanResult = {
      analysis: analysisResult,
      effectiveMode: effectiveMode,
      resolverVersion: resolverVersion
    };
    return result;
  }

  /**
   * 片段 → `SpeechPlanItem[]`（上游 `BuildSpeechPlanUseCase` 的入参形态）。
   *
   * 音色由调用方按 cue 路由决定，这里只把片段与该带的角色演出档案、音效串装进去；
   * `voice` 留空由 `buildSpeechPlan` 按角色绑定补。
   */
  static toSpeechPlanItems(result: PrepareSpeechPlanResult): SpeechPlanItem[] {
    const performanceById: Map<string, CharacterPerformanceProfile> =
      new Map<string, CharacterPerformanceProfile>();
    for (let i = 0; i < result.analysis.characterPerformances.length; i++) {
      const profile: CharacterPerformanceProfile = result.analysis.characterPerformances[i];
      performanceById.set(profile.characterId, profile);
    }
    const items: SpeechPlanItem[] = [];
    for (let i = 0; i < result.analysis.segments.length; i++) {
      const segment: ChapterSpeechSegment = result.analysis.segments[i];
      const performance: CharacterPerformanceProfile | null =
        segment.characterId === null
          ? null
          : (performanceById.get(segment.characterId) ?? null);
      const item: SpeechPlanItem = {
        segment: segment,
        voice: null as ReadAloudVoice | null,
        fallbackVoices: [],
        characterPerformance: performance,
        soundEffect: ''
      };
      items.push(item);
    }
    return items;
  }
}
