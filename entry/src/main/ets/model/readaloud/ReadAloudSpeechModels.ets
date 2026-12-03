import { ReadAloudVoice } from '../ReadAloudVoice';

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
  /** 这一段是谁给的判定。上游 `SpeechSegmentDraft.source = SpeechResolutionSource.Rule`。 */
  source: SpeechResolutionSource;
}

/**
 * 上游 `ChapterSpeechSegment`：落库后的段（`chapter_speech_segments` 表一行）。
 * 与草稿的区别是多了主键与所属分析 id。
 */
export interface ChapterSpeechSegment {
  id: string;
  analysisId: string;
  /** 所属书的 bookUrl；上游 `ChapterSpeechSegment.bookUrl`。落库与整章替换时按它过滤。 */
  bookUrl: string;
  /** 所属章节下标；上游 `ChapterSpeechSegment.chapterIndex`。 */
  chapterIndex: number;
  paragraphIndex: number;
  start: number;
  end: number;
  chapterPosition: number;
  text: string;
  roleType: SpeechRoleType;
  confidence: number;
  emotion: string;
  characterId: string | null;
  /** 角色的显示名；旁白段为空串。上游 `ChapterSpeechSegment.characterName = ""`。 */
  characterName: string;
  voiceEffect: string;
  /** 这一段是谁给的判定。上游 `ChapterSpeechSegment.source`。 */
  source: SpeechResolutionSource;
  /** 用户手工锁定过的段不再被规则或 AI 覆盖。上游 `userLocked = false`。 */
  userLocked: boolean;
  createdAt: number;
  updatedAt: number;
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

/**
 * 上游 `ReadAloudSpeechModels.kt:44 VoiceCatalogEntry`：待写进 `read_aloud_voices` 的一行目录。
 *
 * `engineType` / `engineId` 由调用方补——源 JSON 里只有 speaker 本身，
 * 属于哪个引擎是导入上下文决定的（见 `SyncHttpTtsCatalogUseCase`）。
 */
export interface VoiceCatalogEntry {
  engineType: string;
  engineId: string;
  /** 上游默认 `""`。 */
  speakerId: string;
  displayName: string;
  /** 上游默认 `"[]"`。 */
  traitsJson: string;
  /** 上游默认 `"[]"`；情绪在源里是引擎级的，整份挂到每个音色上。 */
  emotionCatalogJson: string;
  /** 上游默认 `0L`。 */
  sourceRevision: number;
  /** 上游默认 `ReadAloudVoice.MANAGED_BY_CONFIGURED_TTS`，即 `'configured_tts'`。 */
  managedBy: string;
}

/** 上游 `ReadAloudVoice.MANAGED_BY_CONFIGURED_TTS`（本地模型文件未导出，按字面量对齐）。 */
export const READ_ALOUD_VOICE_MANAGED_BY_CONFIGURED_TTS: string = 'configured_tts';

/** 构造一条目录行；`VoiceCatalogEntry` 的默认值在 ArkTS 接口里不生效，故给工厂。 */
export function voiceCatalogEntry(engineType: string, engineId: string, speakerId: string,
  displayName: string, traitsJson: string = '[]', emotionCatalogJson: string = '[]',
  sourceRevision: number = 0,
  managedBy: string = READ_ALOUD_VOICE_MANAGED_BY_CONFIGURED_TTS): VoiceCatalogEntry {
  return {
    engineType: engineType,
    engineId: engineId,
    speakerId: speakerId,
    displayName: displayName,
    traitsJson: traitsJson,
    emotionCatalogJson: emotionCatalogJson,
    sourceRevision: sourceRevision,
    managedBy: managedBy
  };
}


/** 上游 `SpeechEmotion`：这一句该用什么情绪念。九值顺序与上游枚举声明一致。 */
export type SpeechEmotion =
  'neutral' | 'cheerful' | 'sad' | 'angry' | 'fearful' | 'surprised' | 'disgusted' | 'whispering' | 'calm';

/** 上游 `SpeechEmotion.Neutral`（也是 fromStorage 的兜底值）。 */
export const SPEECH_EMOTION_NEUTRAL: SpeechEmotion = 'neutral';
/** 上游 `SpeechEmotion.Cheerful`。 */
export const SPEECH_EMOTION_CHEERFUL: SpeechEmotion = 'cheerful';
/** 上游 `SpeechEmotion.Sad`。 */
export const SPEECH_EMOTION_SAD: SpeechEmotion = 'sad';
/** 上游 `SpeechEmotion.Angry`。 */
export const SPEECH_EMOTION_ANGRY: SpeechEmotion = 'angry';
/** 上游 `SpeechEmotion.Fearful`。 */
export const SPEECH_EMOTION_FEARFUL: SpeechEmotion = 'fearful';
/** 上游 `SpeechEmotion.Surprised`。 */
export const SPEECH_EMOTION_SURPRISED: SpeechEmotion = 'surprised';
/** 上游 `SpeechEmotion.Disgusted`。 */
export const SPEECH_EMOTION_DISGUSTED: SpeechEmotion = 'disgusted';
/** 上游 `SpeechEmotion.Whispering`。 */
export const SPEECH_EMOTION_WHISPERING: SpeechEmotion = 'whispering';
/** 上游 `SpeechEmotion.Calm`。 */
export const SPEECH_EMOTION_CALM: SpeechEmotion = 'calm';

/** 上游 `SpeechEmotion` 的九值（顺序与枚举声明一致，情绪检测的优先级也按这个顺序）。 */
export const SPEECH_EMOTIONS: SpeechEmotion[] = [
  'neutral', 'cheerful', 'sad', 'angry', 'fearful', 'surprised', 'disgusted', 'whispering', 'calm'
];

/**
 * 上游 `SpeechEmotion.fromStorage`：**忽略大小写**，认不出回 Neutral。
 * 与 `speechRoleTypeFromStorage` 的差别就在这里——上游情绪用 `value.lowercase()` 比，
 * 角色枚举也是 lowercase，但分片方式（`SpeechAnalysisMode`）是不转的直接比。
 */
export function speechEmotionFromStorage(value: string): SpeechEmotion {
  const lower = value.toLowerCase();
  for (let index = 0; index < SPEECH_EMOTIONS.length; index++) {
    const emotion = SPEECH_EMOTIONS[index];
    if (emotion !== undefined && emotion === lower) {
      return emotion;
    }
  }
  return SPEECH_EMOTION_NEUTRAL;
}

/** 上游 `SpeechResolutionSource`：某一段的判定是谁给的。 */
export type SpeechResolutionSource = 'rule' | 'local' | 'ai' | 'user' | 'fallback';

/** 上游 `SpeechResolutionSource.Rule`：规则分片器直出。 */
export const SPEECH_SOURCE_RULE: SpeechResolutionSource = 'rule';
/** 上游 `SpeechResolutionSource.Local`：本地角色解析（正文上下文里找到了说话人）。 */
export const SPEECH_SOURCE_LOCAL: SpeechResolutionSource = 'local';
/** 上游 `SpeechResolutionSource.Ai`：AI 补全或理解给出。 */
export const SPEECH_SOURCE_AI: SpeechResolutionSource = 'ai';
/** 上游 `SpeechResolutionSource.User`：用户手工指定。 */
export const SPEECH_SOURCE_USER: SpeechResolutionSource = 'user';
/** 上游 `SpeechResolutionSource.Fallback`：兜底（fromStorage 认不出时也回它）。 */
export const SPEECH_SOURCE_FALLBACK: SpeechResolutionSource = 'fallback';

/** 上游 `SpeechResolutionSource` 的五值。 */
export const SPEECH_RESOLUTION_SOURCES: SpeechResolutionSource[] = ['rule', 'local', 'ai', 'user', 'fallback'];

/** 上游 `SpeechResolutionSource.fromStorage`：认不出回 Fallback（上游就是 `?: Fallback`）。 */
export function speechResolutionSourceFromStorage(value: string): SpeechResolutionSource {
  const lower = value.toLowerCase();
  for (let index = 0; index < SPEECH_RESOLUTION_SOURCES.length; index++) {
    const source = SPEECH_RESOLUTION_SOURCES[index];
    if (source !== undefined && source === lower) {
      return source;
    }
  }
  return SPEECH_SOURCE_FALLBACK;
}

/** 上游 `SpeechAnalysisStatus`：一份章节发音分析的生命周期状态。 */
export type SpeechAnalysisStatus = 'pending' | 'running' | 'success' | 'partial' | 'failed';

/** 上游 `SpeechAnalysisStatus.Pending`。 */
export const SPEECH_ANALYSIS_STATUS_PENDING: SpeechAnalysisStatus = 'pending';
/** 上游 `SpeechAnalysisStatus.Running`。 */
export const SPEECH_ANALYSIS_STATUS_RUNNING: SpeechAnalysisStatus = 'running';
/** 上游 `SpeechAnalysisStatus.Success`：全部角色都解析出来了。 */
export const SPEECH_ANALYSIS_STATUS_SUCCESS: SpeechAnalysisStatus = 'success';
/** 上游 `SpeechAnalysisStatus.Partial`：还有 Character/Thought 段没定到角色。 */
export const SPEECH_ANALYSIS_STATUS_PARTIAL: SpeechAnalysisStatus = 'partial';
/** 上游 `SpeechAnalysisStatus.Failed`。 */
export const SPEECH_ANALYSIS_STATUS_FAILED: SpeechAnalysisStatus = 'failed';

/** 上游 `SpeechAnalysisStatus` 的五值。 */
export const SPEECH_ANALYSIS_STATUSES: SpeechAnalysisStatus[] =
  ['pending', 'running', 'success', 'partial', 'failed'];

/** 上游 `SpeechAnalysisStatus.fromStorage`：认不出回 Failed。 */
export function speechAnalysisStatusFromStorage(value: string): SpeechAnalysisStatus {
  const lower = value.toLowerCase();
  for (let index = 0; index < SPEECH_ANALYSIS_STATUSES.length; index++) {
    const status = SPEECH_ANALYSIS_STATUSES[index];
    if (status !== undefined && status === lower) {
      return status;
    }
  }
  return SPEECH_ANALYSIS_STATUS_FAILED;
}

/**
 * 上游 `SpeechRoleType.requiresSpeakerResolution`：这一段还需不需要定角色。
 * Character 与 Thought 要，Narrator 与 Unknown 不要（Unknown 由兜底链处理）。
 */
export function speechRoleRequiresSpeakerResolution(roleType: SpeechRoleType): boolean {
  return roleType === SPEECH_ROLE_CHARACTER || roleType === SPEECH_ROLE_THOUGHT;
}

/**
 * 上游 `ChapterSpeechAnalysis`：一份章节发音分析（`chapter_speech_analysis` 表一行）。
 * `contentHash` 是本章正文的指纹、`resolverVersion` 是分片器版本串，两者一起才判定缓存可复用。
 */
export interface ChapterSpeechAnalysis {
  id: string;
  bookUrl: string;
  chapterIndex: number;
  /** 本章规范化段落算出的小说内容指纹（上游 `SpeechIdentity.chapterContentHash`）。 */
  contentHash: string;
  /** 分片器 + AI 配置一起算出的版本串（上游 `ruleResolverVersion` / `resolverVersion`）。 */
  resolverVersion: string;
  /** 角色表指纹；纯规则路径恒为空串（上游 `AnalyzeChapterSpeechUseCase` 就写 `""`）。 */
  characterRevision: string;
  status: SpeechAnalysisStatus;
  /** 失败原因；成功时为空串。上游 `error = ""`。 */
  error: string;
  createdAt: number;
  updatedAt: number;
}

/** 上游 `ChapterSpeechAnalysisResult`：分析 + 段 + 是否来自缓存 + 角色演出档案。 */
export interface ChapterSpeechAnalysisResult {
  analysis: ChapterSpeechAnalysis;
  segments: ChapterSpeechSegment[];
  fromCache: boolean;
  characterPerformances: CharacterPerformanceProfile[];
}

/**
 * 上游 `SpeechPlanItem`：带音色的播放计划项。
 * 与 `ReadAloudPlaybackCue` 的分工是——这一层只解决「谁念、念不出来时退谁」，
 * 队列层再补 `isChapterTitle`/`chapterStart` 等播放期字段。
 */
export interface SpeechPlanItem {
  segment: ChapterSpeechSegment;
  voice: ReadAloudVoice | null;
  fallbackVoices: ReadAloudVoice[];
  characterPerformance: CharacterPerformanceProfile | null;
  /** 这一段起播时要并行播放的音频串（上游 `SpeechPlanItem.soundEffect = ""`）。 */
  soundEffect: string;
}
