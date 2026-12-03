/**
 * 书籍角色列表契约（状态 / Intent / Effect）。
 *
 * 逐项对齐上游 `ui/book/knowledge/BookCharacterListContract.kt`（64 行，全文）。
 */
import { AI_REASONING_AUTO } from '../../model/AiGeneration';

/**
 * 上游 `:29-35 CharacterIdentifyCandidateUi`：AI 识别出的一个候选角色。
 *
 * `selected` 默认 true —— 识别结果默认全选，用户取消勾选才不导入。
 */
export interface CharacterIdentifyCandidateUi {
  id: string;
  name: string;
  summary: string;
  selected: boolean;
}

/**
 * 上游 `:18-27 CharacterIdentifySheet`：AI 识别弹层。
 *
 * `reasoning` 是模型推理过程，`toolNames` 是本次调用用到的工具名（可解释性）。
 * `startedAt` 用于界面上的计时器。
 */
export interface CharacterIdentifySheet {
  reasoningLevel: string;
  loading: boolean;
  /** `undefined` 表示无错误；上游是 `String?`。 */
  error: string | undefined;
  candidates: CharacterIdentifyCandidateUi[];
  reasoning: string;
  toolNames: string[];
  startedAt: number;
}

/** 上游 `CharacterIdentifySheet()` 的默认值。 */
export function emptyCharacterIdentifySheet(): CharacterIdentifySheet {
  return {
    reasoningLevel: AI_REASONING_AUTO,
    loading: false,
    error: undefined,
    candidates: [],
    reasoning: '',
    toolNames: [],
    startedAt: 0
  };
}

/**
 * 上游 `:37-45 CharacterListItemUi`：列表里一行角色。
 *
 * `avatarUri` 上游是 `String?` —— 没设头像时为 null。
 */
export interface CharacterListItemUi {
  id: string;
  name: string;
  avatarUri: string | undefined;
  role: string;
  summary: string;
  tags: string;
}

/**
 * 上游 `:8-16 CharacterListUiState`（6 字段）。
 *
 * `aiSheet` 为 `undefined` 表示没打开 AI 识别弹层；`isAiSheetVisible` 单独一个布尔
 * 是因为上游用 `AnimatedVisibility` 控制显隐动画，`aiSheet` 先被赋值、动画结束后才可见。
 */
export interface CharacterListUiState {
  bookUrl: string;
  isLoading: boolean;
  roleFilter: string;
  characters: CharacterListItemUi[];
  aiSheet: CharacterIdentifySheet | undefined;
  isAiSheetVisible: boolean;
}

/** 上游 `CharacterListUiState()` 的默认值。 */
export function emptyCharacterListUiState(): CharacterListUiState {
  return {
    bookUrl: '',
    isLoading: false,
    roleFilter: '',
    characters: [],
    aiSheet: undefined,
    isAiSheetVisible: false
  };
}

/** 上游 `:47-57 CharacterListIntent` 9 类的判别值。 */
export type CharacterListIntentKind =
  | 'SetRoleFilter' | 'OpenCharacter' | 'AddCharacter' | 'OpenAiIdentify'
  | 'RunAiIdentify' | 'SetAiIdentifyReasoningLevel' | 'ToggleAiCandidate'
  | 'SaveAiCandidates' | 'DismissAiIdentify';

/** 上游 `CharacterListIntent`。 */
export interface CharacterListIntent {
  kind: CharacterListIntentKind;
  /** `SetRoleFilter.role` / `OpenCharacter.characterId` / `ToggleAiCandidate.id`。 */
  textValue: string;
  /** `SetAiIdentifyReasoningLevel.level`。 */
  level: string;
}

/** 上游 `SetRoleFilter(role)`。 */
export function characterListIntentSetRoleFilter(role: string): CharacterListIntent {
  return { kind: 'SetRoleFilter', textValue: role, level: AI_REASONING_AUTO };
}

/** 上游 `OpenCharacter(characterId)`。 */
export function characterListIntentOpenCharacter(characterId: string): CharacterListIntent {
  return { kind: 'OpenCharacter', textValue: characterId, level: AI_REASONING_AUTO };
}

/** 上游 `AddCharacter`。 */
export function characterListIntentAddCharacter(): CharacterListIntent {
  return { kind: 'AddCharacter', textValue: '', level: AI_REASONING_AUTO };
}

/** 上游 `OpenAiIdentify`。 */
export function characterListIntentOpenAiIdentify(): CharacterListIntent {
  return { kind: 'OpenAiIdentify', textValue: '', level: AI_REASONING_AUTO };
}

/** 上游 `RunAiIdentify`。 */
export function characterListIntentRunAiIdentify(): CharacterListIntent {
  return { kind: 'RunAiIdentify', textValue: '', level: AI_REASONING_AUTO };
}

/** 上游 `SetAiIdentifyReasoningLevel(level)`。 */
export function characterListIntentSetAiIdentifyReasoningLevel(
  level: string): CharacterListIntent {
  return { kind: 'SetAiIdentifyReasoningLevel', textValue: '', level: level };
}

/** 上游 `ToggleAiCandidate(id)`。 */
export function characterListIntentToggleAiCandidate(id: string): CharacterListIntent {
  return { kind: 'ToggleAiCandidate', textValue: id, level: AI_REASONING_AUTO };
}

/** 上游 `SaveAiCandidates`。 */
export function characterListIntentSaveAiCandidates(): CharacterListIntent {
  return { kind: 'SaveAiCandidates', textValue: '', level: AI_REASONING_AUTO };
}

/** 上游 `DismissAiIdentify`。 */
export function characterListIntentDismissAiIdentify(): CharacterListIntent {
  return { kind: 'DismissAiIdentify', textValue: '', level: AI_REASONING_AUTO };
}

/** 上游 `:59-64 CharacterListEffect`：两支。 */
export interface CharacterListEffect {
  kind: string;
  message: string;
  bookUrl: string;
  /** `OpenCharacterDetail.characterId` 上游是 `String?`。 */
  characterId: string | undefined;
}

/** 上游 `OpenCharacterDetail(bookUrl, characterId)`。 */
export function characterListEffectOpenCharacterDetail(bookUrl: string,
  characterId: string | undefined): CharacterListEffect {
  return { kind: 'OpenCharacterDetail', message: '', bookUrl: bookUrl, characterId: characterId };
}

/** 上游 `ShowToast(message)`。 */
export function characterListEffectShowToast(message: string): CharacterListEffect {
  return { kind: 'ShowToast', message: message, bookUrl: '', characterId: undefined };
}
