/**
 * 分角色朗读（配音）页契约（状态 / Intent / Effect）。
 *
 * 逐项对齐上游 `ui/book/readaloud/casting/BookVoiceCastingContract.kt`（85 行，全文）。
 */

/**
 * 上游 `:7-15 BookVoiceCastingUiState`（4 字段）。
 *
 * `configNames` 是排版配置名 —— 角色气泡弹层里「应用排版」那一节的候选，
 * 与高亮规则编辑弹层同一份来源（`ReaderHighlightRuleRepository` 的配置名列表）。
 */
export interface BookVoiceCastingUiState {
  bookUrl: string;
  isLoading: boolean;
  items: VoiceCastingItemUi[];
  voices: VoiceOptionUi[];
  configNames: string[];
}

/** 上游 `BookVoiceCastingUiState()` 的默认值；`bookUrl` 上游无默认值，这里用空串。 */
export function emptyBookVoiceCastingUiState(): BookVoiceCastingUiState {
  return { bookUrl: '', isLoading: true, items: [], voices: [], configNames: [] };
}

/**
 * 上游 `:62-68 CastingSubjectKind`：五类可配音对象。
 *
 * 上游是 Kotlin 枚举，默认序号即声明顺序；本地用数字枚举保持同序，
 * `NARRATOR=0` 起 —— 与上游 `Narrator` 在第一位的声明顺序一致。
 */
export enum CastingSubjectKind {
  NARRATOR = 0,
  UNKNOWN_MALE = 1,
  UNKNOWN_FEMALE = 2,
  UNKNOWN = 3,
  CHARACTER = 4
}

/**
 * 上游 `:17-50 VoiceCastingItemUi`（15 字段）：配音列表里一张卡。
 *
 * 四处上游注释点明的语义，逐条保留：
 * - `role` 是档案里的**角色键原值**（`male_lead` 这类英文常量），`description` 是它的中文名，
 *   两者一起给是因为页面既要说出来、也要按男女主/男女配分档；
 * - `bubbleRuleJson` 是**这个角色自己的气泡**（只填了气泡那几栏的高亮规则 JSON），空 = 没设；
 * - `poolLabel` 是角色声音池，配音侧是权威值（档案的 `voiceAgeBand` 列存的就是它）；
 * - `voiceEffect` 是**角色级**的变声器预设名（空 = 不变声）：朗读侧每句都按 `characterId`
 *   查这一份，改一次，这个角色在书里所有分配到的句子都跟着变。
 */
export interface VoiceCastingItemUi {
  subjectType: string;
  subjectId: string;
  kind: CastingSubjectKind;
  name: string;
  description: string;
  role: string;
  avatarUri: string | undefined;
  bubbleRuleJson: string;
  hasBinding: boolean;
  voiceId: string;
  voiceName: string;
  voiceAvailable: boolean;
  poolLabel: string;
  voiceEffect: string;
  chapterCount: number;
  lineCount: number;
  sortOrder: number;
}

/**
 * 上游 `:52-60 VoiceOptionUi`（5 字段）：可选音色。
 *
 * `engineName` 是引擎显示名，查不到时退回原始 `engineId`（上游注释明说）。
 */
export interface VoiceOptionUi {
  id: string;
  name: string;
  engineType: string;
  engineName: string;
  selectable: boolean;
}

/** 上游 `:70-81 BookVoiceCastingIntent` 4 类的判别值。 */
export type BookVoiceCastingIntentKind =
  | 'Refresh' | 'SetNarratorVoice' | 'SaveCharacterOrder' | 'SetAvatar';

/**
 * 上游 `BookVoiceCastingIntent`。
 *
 * 参数承载：
 * - `SetNarratorVoice(voiceId)` → `textValue`（空串 = 取消绑定，回到朗读引擎自己的默认发音人）；
 * - `SaveCharacterOrder(characterIds)` → `characterIds`（松手时整表写回）；
 * - `SetAvatar(characterId, avatarUri)` → `textValue` + `secondText`（空串 = 不用头像）。
 */
export interface BookVoiceCastingIntent {
  kind: BookVoiceCastingIntentKind;
  textValue: string;
  secondText: string;
  characterIds: string[];
}

/** 上游 `Refresh`。 */
export function bookVoiceCastingIntentRefresh(): BookVoiceCastingIntent {
  return { kind: 'Refresh', textValue: '', secondText: '', characterIds: [] };
}

/** 上游 `SetNarratorVoice(voiceId)`。 */
export function bookVoiceCastingIntentSetNarratorVoice(voiceId: string): BookVoiceCastingIntent {
  return { kind: 'SetNarratorVoice', textValue: voiceId, secondText: '', characterIds: [] };
}

/** 上游 `SaveCharacterOrder(characterIds)`。 */
export function bookVoiceCastingIntentSaveCharacterOrder(
  characterIds: string[]): BookVoiceCastingIntent {
  return { kind: 'SaveCharacterOrder', textValue: '', secondText: '', characterIds: characterIds };
}

/** 上游 `SetAvatar(characterId, avatarUri)`。 */
export function bookVoiceCastingIntentSetAvatar(characterId: string,
  avatarUri: string): BookVoiceCastingIntent {
  return {
    kind: 'SetAvatar', textValue: characterId, secondText: avatarUri, characterIds: []
  };
}

/** 上游 `:83-85 BookVoiceCastingEffect`：只有 `ShowToast`。 */
export interface BookVoiceCastingEffect {
  kind: string;
  message: string;
}

/** 上游 `ShowToast(message)`。 */
export function bookVoiceCastingEffectShowToast(message: string): BookVoiceCastingEffect {
  return { kind: 'ShowToast', message: message };
}
