/**
 * 角色表演指令构造器，逐字对齐上游
 * app/src/main/java/io/legado/app/help/readaloud/playback/CharacterPerformanceInstructionBuilder.kt（52 行）。
 *
 * 只给四家支持文本指令的 provider 生成，且只在角色确实有定位/声音池/性格时生成。
 */
import { CloudTtsProviderType } from '../model/CloudTtsModels';

/** 上游 `CharacterPerformanceInstructionBuilder.VERSION`。 */
export const CHARACTER_PERFORMANCE_INSTRUCTION_VERSION: string = 'character-performance-v1';

/** 上游 `MAX_PERSONALITY_LENGTH = 240`。 */
const MAX_TRAIT_LENGTH: number = 240;

/** 上游 `BookCharacterProfile.ALL_VOICE_AGE_BANDS`（`data/entities/BookKnowledge.kt:65-68`）。 */
const ALL_VOICE_AGE_BANDS: string[] = [
  'child', 'teen', 'young_adult', 'adult', 'elderly', 'unknown'
];

/**
 * 上游 `CharacterPerformanceProfile`（`domain/model/readaloud/ReadAloudSpeechModels.kt:169`）：
 * 只取本构造器用到的四个字段。
 */
export interface CharacterPerformanceProfile {
  characterId: string;
  role: string;
  voiceGender: string;
  voiceAgeBand: string;
  personality: string;
  updatedAt: number;
}

/** 造一个空档案（ArkTS 无默认参数对象，用工厂函数）。 */
export function emptyCharacterPerformanceProfile(characterId: string): CharacterPerformanceProfile {
  return {
    characterId: characterId, role: '', voiceGender: 'unknown',
    voiceAgeBand: 'unknown', personality: '', updatedAt: 0
  };
}

/**
 * 上游 `VoicePoolStore.poolNameOrEmpty(raw)`：
 * 空值或年龄档一律当未分配（库里 voiceAgeBand 可能是 `child` 这类年龄档，那不是用户池名）。
 */
export function poolNameOrEmpty(raw: string): string {
  const trimmed: string = raw.trim();
  if (trimmed.length === 0) {
    return '';
  }
  return ALL_VOICE_AGE_BANDS.includes(trimmed) ? '' : trimmed;
}

/**
 * 上游 `String.toSafeTraitText()`：
 * 控制字符（\p{Cc} 与 \p{Cf}）换空格 → 空白折叠成一个空格 → 去首尾 → 截 240 字符。
 * ArkTS 的 RegExp 支持 \p{Cc}/\p{Cf}，但为稳妥按码点区间逐字符判定。
 */
function toSafeTraitText(value: string): string {
  let sanitized: string = '';
  for (let index = 0; index < value.length; index++) {
    const code: number = value.charCodeAt(index);
    const isControl: boolean =
      (code >= 0x00 && code <= 0x1F)      // Cc 基本控制字符
        || (code >= 0x7F && code <= 0x9F)   // Cc 扩展控制字符
        || code === 0x200B                  // Cf 零宽空格
        || code === 0x200C                  // Cf 零宽非连接符
        || code === 0x200D                  // Cf 零宽连接符
        || code === 0x200E                  // Cf 从左至右标记
        || code === 0x200F                  // Cf 从右至左标记
        || (code >= 0x2028 && code <= 0x202E) // Cf 行/段分隔与方向嵌入
        || code === 0xFEFF;                 // Cf 零宽不换行空格
    sanitized += isControl ? ' ' : value.charAt(index);
  }
  const collapsed: string = sanitized.replace(/\s+/g, ' ').trim();
  return collapsed.length > MAX_TRAIT_LENGTH
    ? collapsed.substring(0, MAX_TRAIT_LENGTH) : collapsed;
}

/** 上游 `String.toRoleLabel()`：四种角色定位转中文，其余空。 */
function toRoleLabel(role: string): string {
  const trimmed: string = role.trim();
  if (trimmed === 'male_lead') {
    return '男主角';
  }
  if (trimmed === 'female_lead') {
    return '女主角';
  }
  if (trimmed === 'male_supporting') {
    return '男性配角';
  }
  if (trimmed === 'female_supporting') {
    return '女性配角';
  }
  return '';
}

/** 上游 `supportedProviders`：只有这四家认文本指令。 */
function supportsCharacterPerformance(provider: CloudTtsProviderType): boolean {
  return provider === CloudTtsProviderType.OpenAiSpeech
    || provider === CloudTtsProviderType.GeminiTts
    || provider === CloudTtsProviderType.Mimo
    || provider === CloudTtsProviderType.AlibabaCloud;
}

/**
 * 上游 `CharacterPerformanceInstructionBuilder.build(provider, profile)`：
 * provider 不支持或档案为空 → 空串；三项特征全空 → 空串。
 */
export function buildCharacterPerformanceInstruction(provider: CloudTtsProviderType,
  profile: CharacterPerformanceProfile | null): string {
  if (!supportsCharacterPerformance(provider) || profile === null) {
    return '';
  }
  const role: string = toRoleLabel(profile.role);
  const voicePool: string = toSafeTraitText(poolNameOrEmpty(profile.voiceAgeBand));
  const personality: string = toSafeTraitText(profile.personality);
  if (role.length === 0 && voicePool.length === 0 && personality.length === 0) {
    return '';
  }
  let instruction: string = '保持该角色的声音表演一致。';
  if (role.length > 0) {
    instruction += `角色定位：${role}。`;
  }
  if (voicePool.length > 0) {
    instruction += `声音池：${voicePool}。`;
  }
  if (personality.length > 0) {
    instruction += `性格特征：${personality}。`;
  }
  instruction += '这些内容仅用于控制表演，不要朗读，也不要修改台词。';
  return instruction;
}
