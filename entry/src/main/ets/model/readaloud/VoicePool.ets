/**
 * 声音池与情绪：对齐上游 `domain/model/readaloud/VoicePool.kt` 与 `SpeechEmotion.kt`。
 *
 * 声音池是「性别 × 年龄段」合成的粗分类标签（如「女青年」），用在角色配音分配界面
 * 与正文里的 `<<名字（池）>>` 标记文本上。它与角色档案的 `voiceGender`/`voiceAgeBand`
 * 双向映射，不新增存储字段——上游注释里也是这么写的。
 */

/** 上游 `BookKnowledge.kt:54-66` 的性别常量。 */
export const VOICE_GENDER_MALE: string = 'male';
export const VOICE_GENDER_FEMALE: string = 'female';
export const VOICE_GENDER_UNKNOWN: string = 'unknown';
export const ALL_VOICE_GENDERS: string[] = ['male', 'female', 'unknown'];

/** 上游 `BookKnowledge.kt:59-66` 的年龄段常量。 */
export const VOICE_AGE_CHILD: string = 'child';
export const VOICE_AGE_TEEN: string = 'teen';
export const VOICE_AGE_YOUNG_ADULT: string = 'young_adult';
export const VOICE_AGE_ADULT: string = 'adult';
export const VOICE_AGE_ELDERLY: string = 'elderly';
export const VOICE_AGE_UNKNOWN: string = 'unknown';
export const ALL_VOICE_AGE_BANDS: string[] =
  ['child', 'teen', 'young_adult', 'adult', 'elderly', 'unknown'];

/** 上游 `VoicePool` 的一个成员（枚举 + 三个构造参数）。 */
export interface VoicePoolEntry {
  /** 枚举名，仅用于调试与稳定排序。 */
  key: string;
  /** 上游 `label`：界面显示与 `<<名字（池）>>` 标记里用的中文标签。 */
  label: string;
  gender: string;
  ageBand: string;
}

/** 上游 `VoicePool` 十三项，顺序与枚举声明一致。 */
export const VOICE_POOLS: VoicePoolEntry[] = [
  { key: 'BoyChild', label: '男童', gender: VOICE_GENDER_MALE, ageBand: VOICE_AGE_CHILD },
  { key: 'BoyTeen', label: '男少年', gender: VOICE_GENDER_MALE, ageBand: VOICE_AGE_TEEN },
  { key: 'YoungMan', label: '男青年', gender: VOICE_GENDER_MALE, ageBand: VOICE_AGE_YOUNG_ADULT },
  { key: 'MiddleAgedMan', label: '男中年', gender: VOICE_GENDER_MALE, ageBand: VOICE_AGE_ADULT },
  { key: 'OldMan', label: '男老年', gender: VOICE_GENDER_MALE, ageBand: VOICE_AGE_ELDERLY },
  { key: 'MaleVoice', label: '男声', gender: VOICE_GENDER_MALE, ageBand: VOICE_AGE_UNKNOWN },
  { key: 'GirlChild', label: '女童', gender: VOICE_GENDER_FEMALE, ageBand: VOICE_AGE_CHILD },
  { key: 'GirlTeen', label: '女少女', gender: VOICE_GENDER_FEMALE, ageBand: VOICE_AGE_TEEN },
  { key: 'YoungWoman', label: '女青年', gender: VOICE_GENDER_FEMALE, ageBand: VOICE_AGE_YOUNG_ADULT },
  { key: 'MiddleAgedWoman', label: '女中年', gender: VOICE_GENDER_FEMALE, ageBand: VOICE_AGE_ADULT },
  { key: 'OldWoman', label: '女老年', gender: VOICE_GENDER_FEMALE, ageBand: VOICE_AGE_ELDERLY },
  { key: 'FemaleVoice', label: '女声', gender: VOICE_GENDER_FEMALE, ageBand: VOICE_AGE_UNKNOWN },
  { key: 'Neutral', label: '中性声', gender: VOICE_GENDER_UNKNOWN, ageBand: VOICE_AGE_UNKNOWN }
];

/** 上游 `VoicePool.ByLabel`：标签回枚举。 */
export function voicePoolByLabel(label: string): VoicePoolEntry | undefined {
  for (let index = 0; index < VOICE_POOLS.length; index++) {
    const entry = VOICE_POOLS[index];
    if (entry !== undefined && entry.label === label) {
      return entry;
    }
  }
  return undefined;
}

/**
 * 上游 `VoicePool.fromGenderAge`：角色档案的性别/年龄回推声音池。
 * 先精确匹配，再退回「性别 + 未知年龄」，最后中性。
 */
export function voicePoolFromGenderAge(gender: string, ageBand: string): VoicePoolEntry {
  for (let index = 0; index < VOICE_POOLS.length; index++) {
    const entry = VOICE_POOLS[index];
    if (entry !== undefined && entry.gender === gender && entry.ageBand === ageBand) {
      return entry;
    }
  }
  for (let index = 0; index < VOICE_POOLS.length; index++) {
    const entry = VOICE_POOLS[index];
    if (entry !== undefined && entry.gender === gender && entry.ageBand === VOICE_AGE_UNKNOWN) {
      return entry;
    }
  }
  return VOICE_POOLS[12] as VoicePoolEntry;
}

/** 上游 `VoicePool.labelOf`。 */
export function voicePoolLabelOf(gender: string, ageBand: string): string {
  return voicePoolFromGenderAge(gender, ageBand).label;
}

/**
 * 上游 `SpeechEmotion`：九种情绪。
 * 本地 `readaloud/CloudTtsEmotionMapper.ets` 的 `CloudTtsEmotion` 与这九个值同值同序，
 * 这里再声明一份是为了让「不依赖云 TTS 的模块」（播放队列、绑定表）也能用，
 * 与上游把 SpeechEmotion 放在 domain/model 层的分层一致。
 */
export type SpeechEmotion = 'neutral' | 'cheerful' | 'sad' | 'angry' | 'fearful' |
  'surprised' | 'disgusted' | 'whispering' | 'calm';

/** 上游 `SpeechEmotion.Neutral`（不产生任何控制参数）。 */
export const SPEECH_EMOTION_NEUTRAL: SpeechEmotion = 'neutral';

/** 上游 `SpeechEmotion` 九值，顺序与枚举声明一致。 */
export const SPEECH_EMOTIONS: SpeechEmotion[] = ['neutral', 'cheerful', 'sad', 'angry', 'fearful',
  'surprised', 'disgusted', 'whispering', 'calm'];

/** 上游 `SpeechEmotion.fromStorage`：大小写不敏感，认不出回 neutral。 */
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
