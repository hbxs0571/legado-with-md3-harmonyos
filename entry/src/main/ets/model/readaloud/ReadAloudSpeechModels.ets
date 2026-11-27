/**
 * 朗读语音领域模型，逐条对齐上游 `domain/model/readaloud/ReadAloudSpeechModels.kt`。
 *
 * 上游该文件承载「发音分析的输入/输出」与「角色档案快照」两层结构：
 * - 输入：`CanonicalSpeechParagraph`（规范化段落）+ `SpeakerCharacter`（角色快照）；
 * - 输出：`SpeechSegmentDraft`（切段草稿）→ `ChapterSpeechSegment`（落库段）→ `SpeechPlanItem`（带音色的播放计划项）。
 *
 * 本地已经把「按段落/标点切段」做在 `readaloud/SpeechSegmenter.ets`（对应上游
 * `ReadAloudContentSplit.kt`），这里只补结构定义与三处枚举，供播放队列、声音路由、
 * 绑定表共用。ArkTS 没有 Kotlin 的 `enum class` 构造参数，故枚举用字符串常量联合
 * + 同名常量对象，与本地既有 `ReadAloudVoice.ets` 的写法保持一致。
 */

/** 上游 `CanonicalSpeechParagraph`：送进发音分析的规范化段落。 */
export interface CanonicalSpeechParagraph {
  /** 段落在本章内的序号（从 0 开始）。 */
  index: number;
  /** 段落正文。 */
  text: string;
  /** 段首在整章 body 中的字符位置。 */
  chapterPosition: number;
}

/** 上游 `SpeechRoleType`：这一段是谁在说。 */
export type SpeechRoleType = 'narrator' | 'character' | 'thought' | 'unknown';

/** 上游 `SpeechRoleType.Narrator`。 */
export const SPEECH_ROLE_NARRATOR: SpeechRoleType = 'narrator';
/** 上游 `SpeechRoleType.Character`。 */
export const SPEECH_ROLE_CHARACTER: SpeechRoleType = 'character';
/** 上游 `SpeechRoleType.Thought`。 */
export const SPEECH_ROLE_THOUGHT: SpeechRoleType = 'thought';
/** 上游 `SpeechRoleType.Unknown`。 */
export const SPEECH_ROLE_UNKNOWN: SpeechRoleType = 'unknown';

/** 上游 `SpeechRoleType` 的四值（顺序与枚举声明一致）。 */
export const SPEECH_ROLE_TYPES: SpeechRoleType[] = ['narrator', 'character', 'thought', 'unknown'];

/** 上游 `SpeechRoleType.fromStorage`：认不出回 narrator。 */
export function speechRoleTypeFromStorage(value: string): SpeechRoleType {
  for (let index = 0; index < SPEECH_ROLE_TYPES.length; index++) {
    const role = SPEECH_ROLE_TYPES[index];
    if (role !== undefined && role === value.toLowerCase()) {
      return role;
    }
  }
  return SPEECH_ROLE_NARRATOR;
}

/** 上游 `SpeechAnalysisMode`：章节分片方式。 */
export type SpeechAnalysisMode = 'rule' | 'rule_with_ai' | 'ai_understanding';

/** 上游 `SpeechAnalysisMode.Rule`。 */
export const SPEECH_ANALYSIS_RULE: SpeechAnalysisMode = 'rule';
/** 上游 `SpeechAnalysisMode.RuleWithAi`。 */
export const SPEECH_ANALYSIS_RULE_WITH_AI: SpeechAnalysisMode = 'rule_with_ai';
/** 上游 `SpeechAnalysisMode.AiUnderstanding`。 */
export const SPEECH_ANALYSIS_AI_UNDERSTANDING: SpeechAnalysisMode = 'ai_understanding';

/** 上游 `SpeechAnalysisMode` 的三值。 */
export const SPEECH_ANALYSIS_MODES: SpeechAnalysisMode[] =
  ['rule', 'rule_with_ai', 'ai_understanding'];

/** 上游 `SpeechAnalysisMode.fromStorage`：认不出回 rule。 */
export function speechAnalysisModeFromStorage(value: string): SpeechAnalysisMode {
  for (let index = 0; index < SPEECH_ANALYSIS_MODES.length; index++) {
    const mode = SPEECH_ANALYSIS_MODES[index];
    if (mode !== undefined && mode === value) {
      return mode;
    }
  }
  return SPEECH_ANALYSIS_RULE;
}

/**
 * 上游 `SpeechSegmentDraft`：发音分析给出的单段草稿。
 * `start`/`end` 是段在**段落内**的字符区间，`chapterPosition` 是段首在整章 body 中的位置。
 */
export interface SpeechSegmentDraft {
  paragraphIndex: number;
  start: number;
  end: number;
  chapterPosition: number;
  text: string;
  roleType: SpeechRoleType;
  confidence: number;
  /** 情绪标识（上游 `SpeechEmotion.storageValue`），空串表示未判定。 */
  emotion: string;
  /** 角色 id；旁白段为 null（上游 `characterId: String?`）。 */
  characterId: string | null;
  /** 这一段的变声器预设名，空串表示跟随角色全局。 */
  voiceEffect: string;
}

/**
 * 上游 `ChapterSpeechSegment`：落库后的段（`chapter_speech_segments` 表一行）。
 * 与草稿的区别是多了主键与所属分析 id。
 */
export interface ChapterSpeechSegment {
  id: string;
  analysisId: string;
  paragraphIndex: number;
  start: number;
  end: number;
  chapterPosition: number;
  text: string;
  roleType: SpeechRoleType;
  confidence: number;
  emotion: string;
  characterId: string | null;
  voiceEffect: string;
}

/** 上游 `CharacterPerformanceProfile`：角色演出档案（发音分析拿来定音色与情绪基调）。 */
export interface CharacterPerformanceProfile {
  characterId: string;
  role: string;
  voiceGender: string;
  voiceAgeBand: string;
  personality: string;
  updatedAt: number;
}

/** 上游 `CharacterPerformanceProfile` 的默认值（ArkTS 接口无默认值，故给工厂）。 */
export function defaultCharacterPerformanceProfile(characterId: string): CharacterPerformanceProfile {
  return {
    characterId: characterId,
    role: '',
    voiceGender: 'unknown',
    voiceAgeBand: 'unknown',
    personality: '',
    updatedAt: 0
  };
}

/** 上游 `SpeakerCharacter`：送进发音分析的角色快照。 */
export interface SpeakerCharacter {
  id: string;
  name: string;
  aliases: string[];
  role: string;
  voiceGender: string;
  voiceAgeBand: string;
  updatedAt: number;
}
