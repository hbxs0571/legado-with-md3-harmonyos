/**
 * 知识库七页的 UI 契约，逐项对齐上游：
 * - `ui/book/knowledge/BookCharacterListContract.kt`（64 行）
 * - `ui/book/knowledge/BookKnowledgeContract.kt`（128 行，人物详情 / 关系网两组）
 * - `ui/book/knowledge/BookEventListContract.kt`（58 行，事件列表 / 事件详情两组）
 * - `ui/book/knowledge/BookKnowledgeListContract.kt`（68 行，知识列表 / 知识详情两组）
 *
 * ArkTS 没有 ViewModel / StateFlow / sealed interface，所以这里只搬「数据结构」：
 * 每个页面持有一份 UiState + 一个 `onIntent(intent)` 分发，副作用（Toast / 返回 / 跳详情）
 * 由页面直接调回调，不再模拟 Effect 流。
 */

import {
  BookCharacterEvent, BookCharacterProfile, BookCharacterRelation, BookKnowledgeEntry
} from '../repository/BookKnowledgeRepository';

// ===== 人物列表（BookCharacterListContract.kt:9-46） =====

/** 上游 `CharacterListItemUi`（:38-45，6 字段）。 */
export interface CharacterListItemUi {
  id: string;
  name: string;
  /** 头像地址，可为空（上游 `avatarUri: String?`）。 */
  avatarUri: string;
  role: string;
  summary: string;
  /** 上游 `tags` 是 `ImmutableList<String>`，页面里 join(", ") 显示。 */
  tags: string;
}

/** 上游 `CharacterListUiState`（:10-17，6 字段）。 */
export interface CharacterListUiState {
  bookUrl: string;
  isLoading: boolean;
  /** 空串表示「全部」（上游 `roleFilter: String = ""`）。 */
  roleFilter: string;
  characters: CharacterListItemUi[];
}

export function emptyCharacterListUiState(bookUrl: string): CharacterListUiState {
  return { bookUrl: bookUrl, isLoading: true, roleFilter: '', characters: [] };
}

/** 上游 `CharacterListIntent`（:50-59，9 类）。 */
export type CharacterListIntentKind =
  | 'SetRoleFilter'
  | 'OpenCharacter'
  | 'AddCharacter'
  | 'OpenAiIdentify'
  | 'RunAiIdentify'
  | 'SetAiIdentifyReasoningLevel'
  | 'ToggleAiCandidate'
  | 'SaveAiCandidates'
  | 'DismissAiIdentify';

export interface CharacterListIntent {
  kind: CharacterListIntentKind;
  role: string;
  characterId: string;
}

export function characterListIntent(kind: CharacterListIntentKind): CharacterListIntent {
  return { kind: kind, role: '', characterId: '' };
}

/**
 * 上游 `ROLE_ORDER`（`BookCharacterListViewModel.kt:130-134` 的排序依据）：
 * 男主 0 / 女主 1 / 男配 2 / 女配 3，其余 99。
 */
export function characterRoleOrder(role: string): number {
  if (role === 'male_lead') { return 0; }
  if (role === 'female_lead') { return 1; }
  if (role === 'male_supporting') { return 2; }
  if (role === 'female_supporting') { return 3; }
  return 99;
}

// ===== 人物详情（BookKnowledgeContract.kt:7-46） =====

/** 上游 `CharacterEventUi`（:22-26）。 */
export interface CharacterEventUi {
  id: string;
  title: string;
  content: string;
}

/** 上游 `CharacterRelationUi`（:28-35）。 */
export interface CharacterRelationUi {
  id: string;
  fromName: string;
  toName: string;
  relationType: string;
  summary: string;
  attitude: string;
}

/** 上游 `CharacterDetailUiState`（:8-27，17 字段）。 */
export interface CharacterDetailUiState {
  bookUrl: string;
  /** 空串表示新建（上游 `characterId: String? = null`）。 */
  characterId: string;
  isLoading: boolean;
  isSaving: boolean;
  name: string;
  /** 上游 `aliasesText`：`joinToString(", ")` 的结果，保存时再拆回 JSON 数组。 */
  aliasesText: string;
  avatarUri: string;
  tags: string[];
  tagInput: string;
  role: string;
  voiceGender: string;
  /** 上游注释：声音池名，存放在人物档案的 voiceAgeBand 列里；空 = 未分配。 */
  voicePool: string;
  poolNames: string[];
  personality: string;
  summary: string;
  events: CharacterEventUi[];
  relations: CharacterRelationUi[];
}

export function emptyCharacterDetailUiState(bookUrl: string, characterId: string): CharacterDetailUiState {
  return {
    bookUrl: bookUrl, characterId: characterId, isLoading: true, isSaving: false,
    name: '', aliasesText: '', avatarUri: '', tags: [], tagInput: '',
    role: '', voiceGender: 'unknown', voicePool: '', poolNames: [],
    personality: '', summary: '', events: [], relations: []
  };
}

/** 上游 `CharacterDetailIntent`（:37-51，13 类）。 */
export type CharacterDetailIntentKind =
  | 'SetName'
  | 'SetAliasesText'
  | 'SetAvatarUri'
  | 'SetTagInput'
  | 'AddTag'
  | 'RemoveTag'
  | 'SetRole'
  | 'SetVoiceGender'
  | 'SetVoicePool'
  | 'SetPersonality'
  | 'SetSummary'
  | 'Save'
  | 'Delete';

export interface CharacterDetailIntent {
  kind: CharacterDetailIntentKind;
  value: string;
  tag: string;
  index: number;
  /** 上游 `Delete(deleteRelations, deleteEvents)` 的两个开关。 */
  deleteRelations: boolean;
  deleteEvents: boolean;
}

export function characterDetailIntent(kind: CharacterDetailIntentKind): CharacterDetailIntent {
  return { kind: kind, value: '', tag: '', index: -1, deleteRelations: false, deleteEvents: false };
}

// ===== 关系网（BookKnowledgeContract.kt:53-91） =====

/** 上游 `CharacterNodeUi`（:60-65）。 */
export interface CharacterNodeUi {
  id: string;
  name: string;
  avatarUri: string;
  summary: string;
}

/** 上游 `CharacterRelationEditorUi`（:67-77）。 */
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

/** 上游 `CharacterNetworkUiState`（:55-66，10 字段）。 */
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

export function emptyCharacterNetworkUiState(bookUrl: string): CharacterNetworkUiState {
  return {
    bookUrl: bookUrl, isLoading: true, isSaving: false, characters: [], relations: [],
    newFromName: '', newToName: '', newRelationType: '', newSummary: '', newAttitude: ''
  };
}

/** 上游 `CharacterNetworkIntent`（:79-92，12 类）。 */
export type CharacterNetworkIntentKind =
  | 'OpenCharacter'
  | 'SetNewFromName'
  | 'SetNewToName'
  | 'SetNewRelationType'
  | 'SetNewSummary'
  | 'SetNewAttitude'
  | 'SetRelationType'
  | 'SetRelationSummary'
  | 'SetRelationAttitude'
  | 'SaveRelation'
  | 'DeleteRelation'
  | 'AddRelation';

export interface CharacterNetworkIntent {
  kind: CharacterNetworkIntentKind;
  value: string;
  characterId: string;
  relationId: string;
}

export function characterNetworkIntent(kind: CharacterNetworkIntentKind): CharacterNetworkIntent {
  return { kind: kind, value: '', characterId: '', relationId: '' };
}

// ===== 事件列表（BookEventListContract.kt:7-32） =====

/** 上游 `EventListItemUi`（:16-23，6 字段）。 */
export interface EventListItemUi {
  id: string;
  chapterTitle: string;
  eventTimeText: string;
  content: string;
  importance: number;
  characterName: string;
}

/** 上游 `EventListUiState`（:9-13，3 字段）。 */
export interface EventListUiState {
  bookUrl: string;
  isLoading: boolean;
  entries: EventListItemUi[];
}

export function emptyEventListUiState(bookUrl: string): EventListUiState {
  return { bookUrl: bookUrl, isLoading: true, entries: [] };
}

/** 上游 `EventListIntent`（:26-29，2 类）。 */
export type EventListIntentKind = 'OpenEvent' | 'AddEvent';

export interface EventListIntent {
  kind: EventListIntentKind;
  eventId: string;
}

export function eventListIntent(kind: EventListIntentKind): EventListIntent {
  return { kind: kind, eventId: '' };
}

/** 上游 `EventDetailUiState`（:36-46，9 字段）。 */
export interface EventDetailUiState {
  bookUrl: string;
  /** 空串表示新建（上游 `eventId: String? = null`）。 */
  eventId: string;
  isLoading: boolean;
  isSaving: boolean;
  characterName: string;
  chapterTitle: string;
  eventTimeText: string;
  content: string;
  importance: number;
}

export function emptyEventDetailUiState(bookUrl: string, eventId: string): EventDetailUiState {
  return {
    bookUrl: bookUrl, eventId: eventId, isLoading: true, isSaving: false,
    characterName: '', chapterTitle: '', eventTimeText: '', content: '', importance: 0
  };
}

/** 上游 `EventDetailIntent`（:50-57，6 类）。 */
export type EventDetailIntentKind =
  | 'SetCharacterName'
  | 'SetChapterTitle'
  | 'SetEventTimeText'
  | 'SetContent'
  | 'SetImportance'
  | 'Save';

export interface EventDetailIntent {
  kind: EventDetailIntentKind;
  value: string;
  importance: number;
}

export function eventDetailIntent(kind: EventDetailIntentKind): EventDetailIntent {
  return { kind: kind, value: '', importance: 0 };
}

// ===== 世界知识列表（BookKnowledgeListContract.kt:7-33） =====

/** 上游 `KnowledgeEntryUi`（:16-22，5 字段）。 */
export interface KnowledgeEntryUi {
  id: string;
  type: string;
  title: string;
  /** 上游 `summary = entry.content.take(100)`。 */
  summary: string;
  source: string;
}

/** 上游 `KnowledgeListUiState`（:8-13，4 字段）。 */
export interface KnowledgeListUiState {
  bookUrl: string;
  isLoading: boolean;
  /** 上游 `typeFilter: String? = null`；本地用空串表示不过滤。 */
  typeFilter: string;
  entries: KnowledgeEntryUi[];
}

export function emptyKnowledgeListUiState(bookUrl: string): KnowledgeListUiState {
  return { bookUrl: bookUrl, isLoading: true, typeFilter: '', entries: [] };
}

/** 上游 `KnowledgeListIntent`（:24-28，3 类）。 */
export type KnowledgeListIntentKind = 'SetTypeFilter' | 'OpenEntry' | 'AddEntry';

export interface KnowledgeListIntent {
  kind: KnowledgeListIntentKind;
  type: string;
  entryId: string;
}

export function knowledgeListIntent(kind: KnowledgeListIntentKind): KnowledgeListIntent {
  return { kind: kind, type: '', entryId: '' };
}

/** 上游 `KnowledgeDetailUiState`（:36-49，12 字段）。 */
export interface KnowledgeDetailUiState {
  bookUrl: string;
  /** 空串表示新建（上游 `entryId: String? = null`）。 */
  entryId: string;
  isLoading: boolean;
  isSaving: boolean;
  type: string;
  title: string;
  content: string;
  keywords: string[];
  keywordInput: string;
  scopeStartChapter: string;
  scopeEndChapter: string;
  priority: number;
}

export function emptyKnowledgeDetailUiState(bookUrl: string, entryId: string): KnowledgeDetailUiState {
  return {
    bookUrl: bookUrl, entryId: entryId, isLoading: true, isSaving: false,
    type: 'world_rule', title: '', content: '', keywords: [], keywordInput: '',
    scopeStartChapter: '', scopeEndChapter: '', priority: 0
  };
}

/** 上游 `KnowledgeDetailIntent`（:51-63，11 类）。 */
export type KnowledgeDetailIntentKind =
  | 'SetType'
  | 'SetTitle'
  | 'SetContent'
  | 'SetKeywordInput'
  | 'AddKeyword'
  | 'RemoveKeyword'
  | 'SetScopeStart'
  | 'SetScopeEnd'
  | 'SetPriority'
  | 'Save'
  | 'Delete';

export interface KnowledgeDetailIntent {
  kind: KnowledgeDetailIntentKind;
  value: string;
  keyword: string;
  index: number;
  priority: number;
}

export function knowledgeDetailIntent(kind: KnowledgeDetailIntentKind): KnowledgeDetailIntent {
  return { kind: kind, value: '', keyword: '', index: -1, priority: 0 };
}

// ===== 转换工具（对齐上游各 ViewModel 里的私有扩展函数） =====

/** 上游 `BookKnowledgeDetailViewModel.kt:198-204` `toKeywordList()`：JSON 数组 → 去重列表。 */
export function jsonArrayToList(json: string): string[] {
  if (json.length === 0 || json === '[]') { return []; }
  const inner = json.replace(/^\[/, '').replace(/\]$/, '');
  if (inner.length === 0) { return []; }
  const parts: string[] = inner.split(',')
    .map((item: string): string => item.replace(/^"|"$/g, '').replace(/\\"/g, '"').trim())
    .filter((item: string): boolean => item.length > 0);
  const unique: string[] = [];
  for (let i = 0; i < parts.length; i++) {
    if (unique.indexOf(parts[i]) < 0) { unique.push(parts[i]); }
  }
  return unique;
}

/** 上游 `toTagsJson()` / `toKeywordsJson()`：列表 → JSON 数组字符串。 */
export function listToJsonArray(list: string[]): string {
  const escaped: string[] = list.map((item: string): string => `"${item.replace(/"/g, '\\"')}"`);
  return `[${escaped.join(',')}]`;
}

/** 上游 `BookCharacterDetailViewModel.kt:284-289` `toAliasesText()`：`joinToString(", ")`。 */
export function aliasesToText(json: string): string {
  return jsonArrayToList(json).join(', ');
}

/** 上游 `BookCharacterDetailViewModel.kt:291-298` `toAliasesJson()`：按 `,`/`，`/`\n` 拆分去重。 */
export function textToAliasesJson(text: string): string {
  const parts: string[] = text.split(/[,，\n]/)
    .map((item: string): string => item.trim())
    .filter((item: string): boolean => item.length > 0);
  const unique: string[] = [];
  for (let i = 0; i < parts.length; i++) {
    if (unique.indexOf(parts[i]) < 0) { unique.push(parts[i]); }
  }
  return listToJsonArray(unique);
}

/** 上游 `CharacterEventUi.title` 拼装：`listOfNotNull(chapterTitle, eventTimeText).joinToString(" · ")`。 */
export function characterEventTitle(chapterTitle: string, eventTimeText: string): string {
  const parts: string[] = [];
  if (chapterTitle.trim().length > 0) { parts.push(chapterTitle.trim()); }
  if (eventTimeText.trim().length > 0) { parts.push(eventTimeText.trim()); }
  return parts.join(' · ');
}

/** 上游 `EventEntryCard` 的 header：`listOfNotNull(characterName, chapterTitle, eventTimeText).joinToString(" · ")`。 */
export function eventHeaderText(characterName: string, chapterTitle: string, eventTimeText: string): string {
  const parts: string[] = [];
  if (characterName.trim().length > 0) { parts.push(characterName.trim()); }
  if (chapterTitle.trim().length > 0) { parts.push(chapterTitle.trim()); }
  if (eventTimeText.trim().length > 0) { parts.push(eventTimeText.trim()); }
  return parts.join(' · ');
}

/** 上游 `CharacterRelationUi` 的 InfoCard body：`listOf(relationType, attitude, summary).filter{isNotBlank()}.joinToString("\n")`。 */
export function relationBodyText(relationType: string, attitude: string, summary: string): string {
  const parts: string[] = [];
  if (relationType.trim().length > 0) { parts.push(relationType.trim()); }
  if (attitude.trim().length > 0) { parts.push(attitude.trim()); }
  if (summary.trim().length > 0) { parts.push(summary.trim()); }
  return parts.join('\n');
}

/** 上游 `CharacterListItemUi.tags = tags.joinToString(", ")`。 */
export function profileTagsText(profile: BookCharacterProfile): string {
  return jsonArrayToList(profile.tagsJson).join(', ');
}

/** 上游 `KnowledgeEntryUi.summary = entry.content.take(100)`。 */
export function knowledgeSummaryOf(entry: BookKnowledgeEntry): string {
  return entry.content.length > 100 ? entry.content.substring(0, 100) : entry.content;
}

/** 上游 `BookEventListViewModel` 里事件列表与人物名的拼装（characterName 由 profile 表反查）。 */
export function eventListItemsOf(events: BookCharacterEvent[], profiles: BookCharacterProfile[]): EventListItemUi[] {
  const nameMap: Map<string, string> = new Map<string, string>();
  for (let i = 0; i < profiles.length; i++) {
    nameMap.set(profiles[i].id, profiles[i].name);
  }
  return events.map((event: BookCharacterEvent): EventListItemUi => {
    const name: string = nameMap.get(event.characterId) ?? '';
    return {
      id: event.id,
      chapterTitle: event.chapterTitle,
      eventTimeText: event.eventTimeText,
      content: event.content,
      importance: event.importance,
      characterName: name
    };
  });
}

/** 上游 `BookCharacterDetailViewModel.load()` 里 relations 的 `fromName`/`toName` 反查。 */
export function characterRelationsUiOf(relations: BookCharacterRelation[], profiles: BookCharacterProfile[]): CharacterRelationUi[] {
  const nameMap: Map<string, string> = new Map<string, string>();
  for (let i = 0; i < profiles.length; i++) {
    nameMap.set(profiles[i].id, profiles[i].name);
  }
  return relations.map((relation: BookCharacterRelation): CharacterRelationUi => {
    return {
      id: relation.id,
      fromName: nameMap.get(relation.fromCharacterId) ?? '',
      toName: nameMap.get(relation.toCharacterId) ?? '',
      relationType: relation.relationType,
      summary: relation.summary,
      attitude: relation.attitude
    };
  });
}
