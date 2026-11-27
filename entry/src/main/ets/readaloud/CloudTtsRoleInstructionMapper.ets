/**
 * 角色指令映射器，逐字对齐上游
 * app/src/main/java/io/legado/app/help/readaloud/playback/CloudTtsRoleInstructionMapper.kt（20 行）。
 *
 * 只有「心声」一种角色类型会带指令，且只有四家支持文本指令的 provider 认它。
 */
import { CloudTtsProviderType } from '../model/CloudTtsModels';

/** 上游 `CloudTtsRoleInstructionMapper.VERSION`。 */
export const CLOUD_TTS_ROLE_INSTRUCTION_VERSION: string = 'speech-role-v1';

/** 上游 `SpeechRoleType` 四值（`domain/model/readaloud/ReadAloudSpeechModels.kt:196-206`）。 */
export enum SpeechRoleType {
  Narrator = 'narrator',
  Character = 'character',
  Thought = 'thought',
  Unknown = 'unknown'
}

/** 上游 `SpeechRoleType.fromStorage`：认不出退回 Unknown。 */
export function speechRoleTypeFromStorage(value: string): SpeechRoleType {
  if (value === SpeechRoleType.Narrator) {
    return SpeechRoleType.Narrator;
  }
  if (value === SpeechRoleType.Character) {
    return SpeechRoleType.Character;
  }
  if (value === SpeechRoleType.Thought) {
    return SpeechRoleType.Thought;
  }
  return SpeechRoleType.Unknown;
}

/** 心声指令原文（上游 OpenAiSpeech / GeminiTts / Mimo / AlibabaCloud 四家共用）。 */
const THOUGHT_INSTRUCTION: string =
  'Use an intimate internal-monologue delivery, restrained and slightly quieter than spoken dialogue.';

/** 上游 `CloudTtsRoleInstructionMapper.map(provider, roleType)`。 */
export function mapCloudTtsRoleInstruction(provider: CloudTtsProviderType,
  roleType: SpeechRoleType): string {
  if (roleType !== SpeechRoleType.Thought) {
    return '';
  }
  if (provider === CloudTtsProviderType.OpenAiSpeech
    || provider === CloudTtsProviderType.GeminiTts
    || provider === CloudTtsProviderType.Mimo
    || provider === CloudTtsProviderType.AlibabaCloud) {
    return THOUGHT_INSTRUCTION;
  }
  return '';
}
