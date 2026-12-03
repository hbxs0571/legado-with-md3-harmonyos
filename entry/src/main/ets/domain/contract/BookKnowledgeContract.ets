/**
 * 书籍知识图谱契约（人物详情 / 人物关系网）。
 *
 * 逐项对齐上游 `ui/book/knowledge/BookKnowledgeContract.kt`（128 行，全文）。
 * 一份文件承载人物详情页与人物关系网两套状态 —— 上游同样放在一起。
 */

/**
 * 上游 `:7-27 CharacterDetailUiState`（18 字段）。
 *
 * 两处容易看错的字段：
 * - `voicePool` 上游注释写明「声音池名，存放在人物档案的 voiceAgeBand 列里；空 = 未分配」，
 *   是刻意复用列名，不是笔误；
 * - `poolNames` 是可选声音池列表，与 `voicePool` 配合做下拉。
 */
export interface CharacterDetailUiState {
  bookUrl: string;
  characterId: string | undefined;
  isLoading: boolean;
  isSaving: boolean;
  name: string;
  aliasesText: string;
  avatarUri: string;
  tags: string[];
  tagInput: string;
  role: string;
  voiceGender: string;
  voicePool: string;
  poolNames: string[];
  personality: string;
  summary: string;
  events: CharacterEventUi[];
  relations: CharacterRelationUi[];
}

/** 上游 `CharacterDetailUiState()` 的默认值。 */
export function emptyCharacterDetailUiState(): CharacterDetailUiState {
  return {
    bookUrl: '',
    characterId: undefined,
    isLoading: false,
    isSaving: false,
    name: '',
    aliasesText: '',
    avatarUri: '',
    tags: [],
    tagInput: '',
    role: '',
    voiceGender: 'unknown',
    voicePool: '',
    poolNames: [],
    personality: '',
    summary: '',
    events: [],
    relations: []
  };
}

/** 上游 `:29-34 CharacterEventUi`（3 字段）。 */
export interface CharacterEventUi {
  id: string;
  title: string;
  content: string;
}

/** 上游 `:36-44 CharacterRelationUi`（6 字段）。 */
export interface CharacterRelationUi {
  id: string;
  fromName: string;
  toName: string;
  relationType: string;
  summary: string;
  attitude: string;
}

/** 上游 `:46-63 CharacterDetailIntent` 13 类的判别值。 */
export type CharacterDetailIntentKind =
  | 'SetName' | 'SetAliasesText' | 'SetAvatarUri' | 'SetTagInput' | 'AddTag'
  | 'RemoveTag' | 'SetRole' | 'SetVoiceGender' | 'SetVoicePool' | 'SetPersonality'
  | 'SetSummary' | 'Save' | 'Delete';

/** 上游 `CharacterDetailIntent`。 */
export interface CharacterDetailIntent {
  kind: CharacterDetailIntentKind;
  /** 文本类 Intent 的新值（`AddTag.tag` 也走这里）。 */
  textValue: string;
  /** `RemoveTag.index`。 */
  numberValue: number;
  /** `Delete.deleteRelations`。 */
  boolValue: boolean;
  /** `Delete.deleteEvents`。 */
  secondBoolValue: boolean;
}

/** 上游 `SetName(value)`。 */
export function characterDetailIntentSetName(value: string): CharacterDetailIntent {
  return {
    kind: 'SetName', textValue: value, numberValue: 0, boolValue: false, secondBoolValue: false
  };
}

/** 上游 `SetAliasesText(value)`。 */
export function characterDetailIntentSetAliasesText(value: string): CharacterDetailIntent {
  return {
    kind: 'SetAliasesText', textValue: value, numberValue: 0, boolValue: false,
    secondBoolValue: false
  };
}

/** 上游 `SetAvatarUri(value)`。 */
export function characterDetailIntentSetAvatarUri(value: string): CharacterDetailIntent {
  return {
    kind: 'SetAvatarUri', textValue: value, numberValue: 0, boolValue: false,
    secondBoolValue: false
  };
}

/** 上游 `SetTagInput(value)`。 */
export function characterDetailIntentSetTagInput(value: string): CharacterDetailIntent {
  return {
    kind: 'SetTagInput', textValue: value, numberValue: 0, boolValue: false,
    secondBoolValue: false
  };
}

/** 上游 `AddTag(tag)`。 */
export function characterDetailIntentAddTag(tag: string): CharacterDetailIntent {
  return {
    kind: 'AddTag', textValue: tag, numberValue: 0, boolValue: false, secondBoolValue: false
  };
}

/** 上游 `RemoveTag(index)`。 */
export function characterDetailIntentRemoveTag(index: number): CharacterDetailIntent {
  return {
    kind: 'RemoveTag', textValue: '', numberValue: index, boolValue: false, secondBoolValue: false
  };
}

/** 上游 `SetRole(value)`。 */
export function characterDetailIntentSetRole(value: string): CharacterDetailIntent {
  return {
    kind: 'SetRole', textValue: value, numberValue: 0, boolValue: false, secondBoolValue: false
  };
}

/** 上游 `SetVoiceGender(value)`。 */
export function characterDetailIntentSetVoiceGender(value: string): CharacterDetailIntent {
  return {
    kind: 'SetVoiceGender', textValue: value, numberValue: 0, boolValue: false,
    secondBoolValue: false
  };
}

/** 上游 `SetVoicePool(value)`。 */
export function characterDetailIntentSetVoicePool(value: string): CharacterDetailIntent {
  return {
    kind: 'SetVoicePool', textValue: value, numberValue: 0, boolValue: false, secondBoolValue: false
  };
}

/** 上游 `SetPersonality(value)`。 */
export function characterDetailIntentSetPersonality(value: string): CharacterDetailIntent {
  return {
    kind: 'SetPersonality', textValue: value, numberValue: 0, boolValue: false,
    secondBoolValue: false
  };
}

/** 上游 `SetSummary(value)`。 */
export function characterDetailIntentSetSummary(value: string): CharacterDetailIntent {
  return {
    kind: 'SetSummary', textValue: value, numberValue: 0, boolValue: false, secondBoolValue: false
  };
}

/** 上游 `Save`。 */
export function characterDetailIntentSave(): CharacterDetailIntent {
  return {
    kind: 'Save', textValue: '', numberValue: 0, boolValue: false, secondBoolValue: false
  };
}

/** 上游 `Delete(deleteRelations, deleteEvents)`。 */
export function characterDetailIntentDelete(deleteRelations: boolean,
  deleteEvents: boolean): CharacterDetailIntent {
  return {
    kind: 'Delete', textValue: '', numberValue: 0, boolValue: deleteRelations,
    secondBoolValue: deleteEvents
  };
}

/** 上游 `:65-68 CharacterDetailEffect`：两支。 */
export interface CharacterDetailEffect {
  kind: string;
  message: string;
}

/** 上游 `ShowToast(message)`。 */
export function characterDetailEffectShowToast(message: string): CharacterDetailEffect {
  return { kind: 'ShowToast', message: message };
}

/** 上游 `NavigateBack`。 */
export function characterDetailEffectNavigateBack(): CharacterDetailEffect {
  return { kind: 'NavigateBack', message: '' };
}

/**
 * 上游 `:70-82 CharacterNetworkUiState`（10 字段）。
 *
 * `newFromName`…`newAttitude` 是底部「新增关系」表单的草稿字段，
 * 与列表里的编辑态（`CharacterRelationEditorUi`）分开存放。
 */
export interface CharacterNetworkUiState {
  bookUrl: string;
  isLoading: boolean;
  isSaving: boolean;
  characters: CharacterNodeUi[];
  relations: CharacterRelationEditorUi[];
  newFromName: string;
  newToName: string;
  newRelationType: string;
  newSummary: string;
  newAttitude: string;
}

/** 上游 `CharacterNetworkUiState()` 的默认值。 */
export function emptyCharacterNetworkUiState(): CharacterNetworkUiState {
  return {
    bookUrl: '',
    isLoading: false,
    isSaving: false,
    characters: [],
    relations: [],
    newFromName: '',
    newToName: '',
    newRelationType: '',
    newSummary: '',
    newAttitude: ''
  };
}

/** 上游 `:84-90 CharacterNodeUi`（4 字段）；`avatarUri` 上游是 `String?`。 */
export interface CharacterNodeUi {
  id: string;
  name: string;
  avatarUri: string | undefined;
  summary: string;
}

/** 上游 `:92-102 CharacterRelationEditorUi`（8 字段）。 */
export interface CharacterRelationEditorUi {
  id: string;
  fromCharacterId: string;
  toCharacterId: string;
  fromName: string;
  toName: string;
  relationType: string;
  summary: string;
  attitude: string;
}

/** 上游 `:104-121 CharacterNetworkIntent` 12 类的判别值。 */
export type CharacterNetworkIntentKind =
  | 'OpenCharacter' | 'SetNewFromName' | 'SetNewToName' | 'SetNewRelationType'
  | 'SetNewSummary' | 'SetNewAttitude' | 'SetRelationType' | 'SetRelationSummary'
  | 'SetRelationAttitude' | 'SaveRelation' | 'DeleteRelation' | 'AddRelation';

/**
 * 上游 `CharacterNetworkIntent`。
 *
 * 带 `relationId` 的四支（`SetRelationType`/`SetRelationSummary`/`SetRelationAttitude`/
 * `SaveRelation`/`DeleteRelation`）用 `relationId` + `textValue` 两个字段承载，
 * 其余用 `textValue`。
 */
export interface CharacterNetworkIntent {
  kind: CharacterNetworkIntentKind;
  /** `OpenCharacter.characterId` / 各 `SetNewXxx.value` / 各 `SetRelationXxx.value`。 */
  textValue: string;
  /** 关系类 Intent 的 `relationId`；非关系类为空串。 */
  relationId: string;
}

/** 上游 `OpenCharacter(characterId)`。 */
export function characterNetworkIntentOpenCharacter(characterId: string): CharacterNetworkIntent {
  return { kind: 'OpenCharacter', textValue: characterId, relationId: '' };
}

/** 上游 `SetNewFromName(value)`。 */
export function characterNetworkIntentSetNewFromName(value: string): CharacterNetworkIntent {
  return { kind: 'SetNewFromName', textValue: value, relationId: '' };
}

/** 上游 `SetNewToName(value)`。 */
export function characterNetworkIntentSetNewToName(value: string): CharacterNetworkIntent {
  return { kind: 'SetNewToName', textValue: value, relationId: '' };
}

/** 上游 `SetNewRelationType(value)`。 */
export function characterNetworkIntentSetNewRelationType(value: string): CharacterNetworkIntent {
  return { kind: 'SetNewRelationType', textValue: value, relationId: '' };
}

/** 上游 `SetNewSummary(value)`。 */
export function characterNetworkIntentSetNewSummary(value: string): CharacterNetworkIntent {
  return { kind: 'SetNewSummary', textValue: value, relationId: '' };
}

/** 上游 `SetNewAttitude(value)`。 */
export function characterNetworkIntentSetNewAttitude(value: string): CharacterNetworkIntent {
  return { kind: 'SetNewAttitude', textValue: value, relationId: '' };
}

/** 上游 `SetRelationType(relationId, value)`。 */
export function characterNetworkIntentSetRelationType(relationId: string,
  value: string): CharacterNetworkIntent {
  return { kind: 'SetRelationType', textValue: value, relationId: relationId };
}

/** 上游 `SetRelationSummary(relationId, value)`。 */
export function characterNetworkIntentSetRelationSummary(relationId: string,
  value: string): CharacterNetworkIntent {
  return { kind: 'SetRelationSummary', textValue: value, relationId: relationId };
}

/** 上游 `SetRelationAttitude(relationId, value)`。 */
export function characterNetworkIntentSetRelationAttitude(relationId: string,
  value: string): CharacterNetworkIntent {
  return { kind: 'SetRelationAttitude', textValue: value, relationId: relationId };
}

/** 上游 `SaveRelation(relationId)`。 */
export function characterNetworkIntentSaveRelation(relationId: string): CharacterNetworkIntent {
  return { kind: 'SaveRelation', textValue: '', relationId: relationId };
}

/** 上游 `DeleteRelation(relationId)`。 */
export function characterNetworkIntentDeleteRelation(relationId: string): CharacterNetworkIntent {
  return { kind: 'DeleteRelation', textValue: '', relationId: relationId };
}

/** 上游 `AddRelation`。 */
export function characterNetworkIntentAddRelation(): CharacterNetworkIntent {
  return { kind: 'AddRelation', textValue: '', relationId: '' };
}

/** 上游 `:123-128 CharacterNetworkEffect`：两支。 */
export interface CharacterNetworkEffect {
  kind: string;
  message: string;
  bookUrl: string;
  characterId: string;
}

/** 上游 `OpenCharacterDetail(bookUrl, characterId)`。 */
export function characterNetworkEffectOpenCharacterDetail(bookUrl: string,
  characterId: string): CharacterNetworkEffect {
  return { kind: 'OpenCharacterDetail', message: '', bookUrl: bookUrl, characterId: characterId };
}

/** 上游 `ShowToast(message)`。 */
export function characterNetworkEffectShowToast(message: string): CharacterNetworkEffect {
  return { kind: 'ShowToast', message: message, bookUrl: '', characterId: '' };
}
