/**
 * 朗读语速计划构建：把切段结果装配成「每一段用哪个音色」的播放队列。
 *
 * 上游：app/src/main/java/io/legado/app/domain/usecase/BuildSpeechPlanUseCase.kt（约 180 行）
 * 这里只搬它的纯函数部分，数据库读取交给调用方（BookVoiceBindingRepository / ReadAloudVoiceRepository）。
 *
 * 与上游的字段差异（不是漏搬）：
 * 上游收 `ChapterSpeechSegment`，带 roleType / paragraphIndex / chapterPosition / emotion；
 * 本地 `SpeechUnit`（readaloud/SpeechSegmenter.ets）只有 start / end / text / voiceEffect? / characterId?。
 * 因此本模块在装配时按「characterId 有值即 character，否则 narrator」推定 roleType，
 * paragraphIndex 取数组下标，emotion 留空。调用方若已有多角色分析结果，可用
 * buildSpeechPlanFromSegments() 直接传带 roleType 的分段，跳过推定。
 */
import { BookVoiceBinding } from '../../data/repository/CastRepository';
import {
  BINDING_SUBJECT_CHARACTER,
  BINDING_SUBJECT_FEMALE_LEAD,
  BINDING_SUBJECT_FEMALE_SUPPORTING,
  BINDING_SUBJECT_MALE_LEAD,
  BINDING_SUBJECT_MALE_SUPPORTING,
  BINDING_SUBJECT_NARRATOR,
  BINDING_SUBJECT_UNKNOWN,
  BINDING_SUBJECT_UNKNOWN_FEMALE,
  BINDING_SUBJECT_UNKNOWN_MALE
} from '../../data/repository/CastRepository';
import { ReadAloudVoice } from '../../model/ReadAloudVoice';
import {
  CharacterPerformanceProfile,
  SPEECH_ROLE_CHARACTER,
  SPEECH_ROLE_NARRATOR,
  SpeechRoleType
} from '../../model/readaloud/ReadAloudSpeechModels';
import { readAloudPlaybackCue, ReadAloudPlaybackCue } from '../../model/readaloud/ReadAloudPlaybackQueue';
import { SpeechUnit } from '../../readaloud/SpeechSegmenter';

/**
 * 上游 SpeechVoiceSelection（ReadAloudSpeechModels.kt:143）：旁白的主选与回落列表。
 * 上游是 data class，两侧都可空；本地用 `| null` 表达 Kotlin 的可空类型。
 */
export interface SpeechVoiceSelection {
  primary: ReadAloudVoice | null;
  fallback: ReadAloudVoice[];
}

/**
 * 绑定键：上游 `it.subjectType to it.subjectId`（Pair）。
 * ArkTS 没有 Pair，用 \u0000 拼接，正常取值范围里不会出现这个字符。
 */
function bindingKey(subjectType: string, subjectId: string): string {
  return `${subjectType}\u0000${subjectId}`;
}

/** 把绑定列表摊成「主体 → 音色 id」的 Map，对齐上游 `associateBy { subjectType to subjectId }`。 */
export function indexBindings(bindings: BookVoiceBinding[]): Map<string, string> {
  const result: Map<string, string> = new Map<string, string>();
  for (let index = 0; index < bindings.length; index++) {
    const row = bindings[index];
    result.set(bindingKey(row.subjectType, row.subjectId), row.voiceId);
  }
  return result;
}

/** 把音色列表摊成「id → 音色」的 Map，对齐上游 `associateBy(ReadAloudVoice::id)`。 */
export function indexVoicesById(voices: ReadAloudVoice[]): Map<string, ReadAloudVoice> {
  const result: Map<string, ReadAloudVoice> = new Map<string, ReadAloudVoice>();
  for (let index = 0; index < voices.length; index++) {
    result.set(voices[index].id, voices[index]);
  }
  return result;
}

/**
 * 上游私有扩展 `Map<Pair<String,String>, BookVoiceBinding>.voice(subjectType, subjectId, voicesById)`：
 * 先按双键取绑定，再按 voiceId 取音色；任一环缺失返回 null。
 */
export function bindingVoice(
  bindingsByKey: Map<string, string>,
  subjectType: string,
  subjectId: string,
  voicesById: Map<string, ReadAloudVoice>
): ReadAloudVoice | null {
  const voiceId = bindingsByKey.get(bindingKey(subjectType, subjectId));
  if (voiceId === undefined) {
    return null;
  }
  const voice = voicesById.get(voiceId);
  return voice === undefined ? null : voice;
}

/**
 * 上游私有扩展 `CharacterPerformanceProfile.roleSubject()`：
 * 只有已知的角色标识才对应绑定主体，避免任意角色文本参与查询。
 */
export function roleSubject(profile: CharacterPerformanceProfile | null): string | null {
  if (profile === null) {
    return null;
  }
  const role = profile.role;
  if (role === BINDING_SUBJECT_MALE_LEAD || role === BINDING_SUBJECT_FEMALE_LEAD ||
    role === BINDING_SUBJECT_MALE_SUPPORTING || role === BINDING_SUBJECT_FEMALE_SUPPORTING) {
    return role;
  }
  return null;
}

/**
 * 上游私有扩展 `CharacterPerformanceProfile.resolvedGender()`：
 * voiceGender 明写 male/female 就用它；否则按角色标识反推；都不中返回 null。
 */
export function resolvedGender(profile: CharacterPerformanceProfile | null): string | null {
  if (profile === null) {
    return null;
  }
  if (profile.voiceGender === 'male' || profile.voiceGender === 'female') {
    return profile.voiceGender;
  }
  const role = profile.role;
  if (role === BINDING_SUBJECT_MALE_LEAD || role === BINDING_SUBJECT_MALE_SUPPORTING) {
    return 'male';
  }
  if (role === BINDING_SUBJECT_FEMALE_LEAD || role === BINDING_SUBJECT_FEMALE_SUPPORTING) {
    return 'female';
  }
  return null;
}

/**
 * 上游私有 `narrationVoice(narrator, defaultVoice, useMultiSpeaker)`：
 * 多角色开着时旁白优先取绑定、其次默认；关掉时只认默认（配音页旁白绑定不能顶替「朗读引擎与音色」的选择）。
 */
export function narrationVoice(
  narrator: ReadAloudVoice | null,
  defaultVoice: ReadAloudVoice | null,
  useMultiSpeaker: boolean
): SpeechVoiceSelection {
  const primary: ReadAloudVoice | null = useMultiSpeaker
    ? (narrator !== null ? narrator : defaultVoice)
    : defaultVoice;
  const fallback: ReadAloudVoice[] = [];
  if (useMultiSpeaker) {
    const candidates: ReadAloudVoice[] = [];
    if (narrator !== null) {
      candidates.push(narrator);
    }
    if (defaultVoice !== null) {
      candidates.push(defaultVoice);
    }
    const seen: Set<string> = new Set<string>();
    for (let index = 0; index < candidates.length; index++) {
      const voice = candidates[index];
      if (seen.has(voice.id)) {
        continue;
      }
      seen.add(voice.id);
      if (primary !== null && voice.id === primary.id) {
        continue;
      }
      fallback.push(voice);
    }
  }
  return { primary: primary, fallback: fallback };
}

/** 上游私有 `narrationVoice` 的公开入口：只算旁白选谁，不碰正文。 */
export function narratorSelection(
  bindingsByKey: Map<string, string>,
  voicesById: Map<string, ReadAloudVoice>,
  preferredDefaultVoiceId: string,
  useMultiSpeaker: boolean
): SpeechVoiceSelection {
  const narrator = bindingVoice(bindingsByKey, BINDING_SUBJECT_NARRATOR, BINDING_SUBJECT_NARRATOR, voicesById);
  const defaultVoice = preferredDefaultVoiceId.length > 0
    ? (voicesById.get(preferredDefaultVoiceId) ?? null)
    : null;
  return narrationVoice(narrator, defaultVoice, useMultiSpeaker);
}

/** 分段中间形态：补齐上游 ChapterSpeechSegment 的四项语义（roleType / paragraphIndex / emotion / 偏移）。 */
export interface SpeechPlanSegment {
  text: string;
  /** 相对章首的起始偏移，写进 cue.chapterStart。 */
  chapterStart: number;
  /** 相对章首的结束偏移，写进 cue.chapterEnd。 */
  chapterEnd: number;
  paragraphIndex: number;
  roleType: SpeechRoleType;
  characterId: string | null;
  emotion: string;
  voiceEffect: string;
  /** 正则角色规则指定的音色 id；缺省 = 没有规则命中这一段。上游 `RegexCastSplitter.Part.voiceId`。 */
  regexVoiceId: string | undefined;
  /** 这一段起播时要并行播放的音频串。上游 `SpeechPlanItem.soundEffect`。 */
  soundEffect: string;
}

/** 把本地 SpeechUnit[] 补成 SpeechPlanSegment[]，推定规则见文件头注释。 */
export function segmentsFromUnits(units: SpeechUnit[]): SpeechPlanSegment[] {
  const result: SpeechPlanSegment[] = [];
  for (let index = 0; index < units.length; index++) {
    const unit = units[index];
    const characterId = unit.characterId;
    const hasCharacter = characterId !== undefined && characterId.length > 0;
    result.push({
      text: unit.text,
      chapterStart: unit.start,
      chapterEnd: unit.end,
      paragraphIndex: index,
      roleType: hasCharacter ? SPEECH_ROLE_CHARACTER : SPEECH_ROLE_NARRATOR,
      characterId: hasCharacter ? characterId : null,
      emotion: '',
      voiceEffect: unit.voiceEffect ?? '',
      regexVoiceId: unit.regexVoiceId,
      soundEffect: unit.soundEffect ?? ''
    });
  }
  return result;
}

/**
 * 核心：逐段算主选音色与回落列表，产出 ReadAloudPlaybackCue[]。
 * 逐条对齐上游 BuildSpeechPlanUseCase.kt:55-160。
 */
export function buildSpeechPlan(
  segments: SpeechPlanSegment[],
  bindings: BookVoiceBinding[],
  voices: ReadAloudVoice[],
  preferredDefaultVoiceId: string,
  characterPerformances: Map<string, CharacterPerformanceProfile>,
  useMultiSpeaker: boolean
): ReadAloudPlaybackCue[] {
  const voicesById = indexVoicesById(voices);
  const bindingsByKey = indexBindings(bindings);
  const narrator = bindingVoice(bindingsByKey, BINDING_SUBJECT_NARRATOR, BINDING_SUBJECT_NARRATOR, voicesById);
  const unknown = bindingVoice(bindingsByKey, BINDING_SUBJECT_UNKNOWN, BINDING_SUBJECT_UNKNOWN, voicesById);
  // 默认音色只认「朗读引擎与音色」里选的那一个：配音页的旁白绑定属于多角色那一层，
  // 绝不能在这种时候顶替它，否则关掉多角色朗读旁白还是配音页那个人。
  const defaultVoice = preferredDefaultVoiceId.length > 0
    ? (voicesById.get(preferredDefaultVoiceId) ?? null)
    : null;
  const narration = narrationVoice(narrator, defaultVoice, useMultiSpeaker);

  const cues: ReadAloudPlaybackCue[] = [];
  for (let index = 0; index < segments.length; index++) {
    const segment = segments[index];
    const performance = segment.characterId !== null
      ? (characterPerformances.get(segment.characterId) ?? null)
      : null;
    // 角色（男主/女主/男配/女配）绑定的音色，优先级低于角色专属绑定、高于性别兜底
    const subject = roleSubject(performance);
    const roleVoice = subject !== null ? bindingVoice(bindingsByKey, subject, subject, voicesById) : null;
    const gender = resolvedGender(performance);

    let primary: ReadAloudVoice | null = null;
    if (!useMultiSpeaker) {
      // 多角色朗读关闭：整章不接管音色，defaultVoice 为空时由 SpeechVoiceRouter 落到引擎默认
      primary = defaultVoice;
    } else {
      const characterVoice = segment.characterId !== null
        ? bindingVoice(bindingsByKey, BINDING_SUBJECT_CHARACTER, segment.characterId, voicesById)
        : null;
      let genderFallback: ReadAloudVoice | null = null;
      if (gender === 'male') {
        genderFallback = bindingVoice(bindingsByKey, BINDING_SUBJECT_UNKNOWN_MALE, BINDING_SUBJECT_UNKNOWN_MALE, voicesById);
      } else if (gender === 'female') {
        genderFallback = bindingVoice(bindingsByKey, BINDING_SUBJECT_UNKNOWN_FEMALE, BINDING_SUBJECT_UNKNOWN_FEMALE, voicesById);
      }
      if (segment.roleType === SPEECH_ROLE_NARRATOR) {
        primary = narration.primary;
      } else if (segment.roleType === 'unknown') {
        primary = firstNotNull([unknown, narrator, defaultVoice]);
      } else {
        primary = firstNotNull([characterVoice, roleVoice, genderFallback, unknown, narrator, defaultVoice]);
      }
    }

    // 正则角色优先级最高（上游 `CastSpeechOverlay.speechFor` 三处分支都是
    // `voice = regexVoice ?: ...`）：命中就直接顶掉上面算出来的主选。
    // 规则指定的音色已经不在启用音色表里时，上游的口径是「多角色朗读开着才退回旁白，
    // 关着的时候连旁白都不该顶上来，这段就该按引擎默认读」——这里逐字照做。
    if (segment.regexVoiceId !== undefined && segment.regexVoiceId.length > 0) {
      const regexVoice = voicesById.get(segment.regexVoiceId);
      if (regexVoice !== undefined) {
        primary = regexVoice;
      } else {
        primary = useMultiSpeaker ? narration.primary : null;
        console.info(`[RegexCast] 正则音色 ${segment.regexVoiceId} 不在启用音色表里，这段按${useMultiSpeaker ? '旁白' : '引擎默认'}读`);
      }
    }

    let fallbackVoices: ReadAloudVoice[] = [];
    if (segment.roleType === SPEECH_ROLE_NARRATOR) {
      fallbackVoices = narration.fallback;
    } else if (!useMultiSpeaker) {
      fallbackVoices = [];
    } else {
      const candidates: Array<ReadAloudVoice | null> = [];
      if (segment.roleType !== SPEECH_ROLE_NARRATOR) {
        candidates.push(roleVoice);
        if (gender === 'male') {
          candidates.push(bindingVoice(bindingsByKey, BINDING_SUBJECT_UNKNOWN_MALE, BINDING_SUBJECT_UNKNOWN_MALE, voicesById));
        } else if (gender === 'female') {
          candidates.push(bindingVoice(bindingsByKey, BINDING_SUBJECT_UNKNOWN_FEMALE, BINDING_SUBJECT_UNKNOWN_FEMALE, voicesById));
        } else {
          candidates.push(null);
        }
        candidates.push(unknown);
      }
      candidates.push(narrator);
      candidates.push(defaultVoice);
      fallbackVoices = pruneFallback(candidates, primary);
    }

    const cue = readAloudPlaybackCue(segment.text, segment.chapterStart, segment.chapterEnd, segment.paragraphIndex, segment.roleType);
    cue.voice = primary;
    cue.fallbackVoices = fallbackVoices;
    cue.characterId = segment.characterId;
    cue.emotion = segment.emotion;
    cue.voiceEffect = segment.voiceEffect;
    cue.characterPerformance = performance;
    cue.soundEffect = segment.soundEffect;
    cues.push(cue);
  }
  return cues;
}

/** 便捷入口：直接吃本地 SpeechUnit[]，内部推定 roleType 后调 buildSpeechPlan。 */
export function buildSpeechPlanFromUnits(
  units: SpeechUnit[],
  bindings: BookVoiceBinding[],
  voices: ReadAloudVoice[],
  preferredDefaultVoiceId: string,
  characterPerformances: Map<string, CharacterPerformanceProfile>,
  useMultiSpeaker: boolean
): ReadAloudPlaybackCue[] {
  return buildSpeechPlan(segmentsFromUnits(units), bindings, voices, preferredDefaultVoiceId, characterPerformances, useMultiSpeaker);
}

/** Kotlin 的 `?:` 串联：按顺序取第一个非空。 */
function firstNotNull(candidates: Array<ReadAloudVoice | null>): ReadAloudVoice | null {
  for (let index = 0; index < candidates.length; index++) {
    const voice = candidates[index];
    if (voice !== null) {
      return voice;
    }
  }
  return null;
}

/** 上游 `.filterNotNull().distinctBy(id).filterNot { it.id == primary?.id }`。 */
function pruneFallback(candidates: Array<ReadAloudVoice | null>, primary: ReadAloudVoice | null): ReadAloudVoice[] {
  const result: ReadAloudVoice[] = [];
  const seen: Set<string> = new Set<string>();
  for (let index = 0; index < candidates.length; index++) {
    const voice = candidates[index];
    if (voice === null) {
      continue;
    }
    if (seen.has(voice.id)) {
      continue;
    }
    seen.add(voice.id);
    if (primary !== null && voice.id === primary.id) {
      continue;
    }
    result.push(voice);
  }
  return result;
}
