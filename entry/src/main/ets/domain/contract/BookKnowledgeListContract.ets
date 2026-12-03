/**
 * 知识库列表与详情契约（状态 / Intent / Effect）。
 *
 * 逐项对齐上游 `ui/book/knowledge/BookKnowledgeListContract.kt`（68 行，全文）。
 * 列表页与详情页放在同一份文件里，与上游一致。
 */

/**
 * 上游 `:7-13 KnowledgeListUiState`（4 字段）。
 *
 * `typeFilter` 为 `undefined` 表示不过滤（上游 `String? = null`）。
 */
export interface KnowledgeListUiState {
  bookUrl: string;
  isLoading: boolean;
  typeFilter: string | undefined;
  entries: KnowledgeEntryUi[];
}

/** 上游 `KnowledgeListUiState()` 的默认值。 */
export function emptyKnowledgeListUiState(): KnowledgeListUiState {
  return { bookUrl: '', isLoading: false, typeFilter: undefined, entries: [] };
}

/**
 * 上游 `:15-22 KnowledgeEntryUi`（5 字段）：列表里一条知识条目。
 *
 * `source` 记录这条知识来自哪一章（或「手动添加」）。
 */
export interface KnowledgeEntryUi {
  id: string;
  type: string;
  title: string;
  summary: string;
  source: string;
}

/** 上游 `:24-28 KnowledgeListIntent` 3 类的判别值。 */
export type KnowledgeListIntentKind = 'SetTypeFilter' | 'OpenEntry' | 'AddEntry';

/** 上游 `KnowledgeListIntent`。 */
export interface KnowledgeListIntent {
  kind: KnowledgeListIntentKind;
  /** `SetTypeFilter.type` / `OpenEntry.entryId`。 */
  textValue: string;
  /** `SetTypeFilter.type` 是否为 null —— 上游 `String?`，用两个字段承载。 */
  hasTextValue: boolean;
}

/** 上游 `SetTypeFilter(type)`；`type` 为 null 时传 `undefined`。 */
export function knowledgeListIntentSetTypeFilter(type: string | undefined): KnowledgeListIntent {
  if (type === undefined) {
    return { kind: 'SetTypeFilter', textValue: '', hasTextValue: false };
  }
  return { kind: 'SetTypeFilter', textValue: type, hasTextValue: true };
}

/** 上游 `OpenEntry(entryId)`。 */
export function knowledgeListIntentOpenEntry(entryId: string): KnowledgeListIntent {
  return { kind: 'OpenEntry', textValue: entryId, hasTextValue: true };
}

/** 上游 `AddEntry`。 */
export function knowledgeListIntentAddEntry(): KnowledgeListIntent {
  return { kind: 'AddEntry', textValue: '', hasTextValue: false };
}

/** 上游 `:30-33 KnowledgeListEffect`：两支。 */
export interface KnowledgeListEffect {
  kind: string;
  message: string;
  bookUrl: string;
  /** `OpenKnowledgeDetail.entryId` 上游是 `String?`。 */
  entryId: string | undefined;
}

/** 上游 `OpenKnowledgeDetail(bookUrl, entryId)`。 */
export function knowledgeListEffectOpenKnowledgeDetail(bookUrl: string,
  entryId: string | undefined): KnowledgeListEffect {
  return { kind: 'OpenKnowledgeDetail', message: '', bookUrl: bookUrl, entryId: entryId };
}

/** 上游 `ShowToast(message)`。 */
export function knowledgeListEffectShowToast(message: string): KnowledgeListEffect {
  return { kind: 'ShowToast', message: message, bookUrl: '', entryId: undefined };
}

/**
 * 上游 `:35-49 KnowledgeDetailUiState`（12 字段）。
 *
 * `type` 默认 `"world_rule"` —— 知识条目分「世界设定 / 人物 / 势力」等类型，
 * 新建时默认落在世界设定。`keywords` 上游是 `ImmutableList<String>`。
 */
export interface KnowledgeDetailUiState {
  bookUrl: string;
  entryId: string | undefined;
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

/** 上游 `KnowledgeDetailUiState()` 的默认值。 */
export function emptyKnowledgeDetailUiState(): KnowledgeDetailUiState {
  return {
    bookUrl: '',
    entryId: undefined,
    isLoading: false,
    isSaving: false,
    type: 'world_rule',
    title: '',
    content: '',
    keywords: [],
    keywordInput: '',
    scopeStartChapter: '',
    scopeEndChapter: '',
    priority: 0
  };
}

/** 上游 `:51-63 KnowledgeDetailIntent` 11 类的判别值。 */
export type KnowledgeDetailIntentKind =
  | 'SetType' | 'SetTitle' | 'SetContent' | 'SetKeywordInput' | 'AddKeyword'
  | 'RemoveKeyword' | 'SetScopeStart' | 'SetScopeEnd' | 'SetPriority' | 'Save' | 'Delete';

/** 上游 `KnowledgeDetailIntent`。 */
export interface KnowledgeDetailIntent {
  kind: KnowledgeDetailIntentKind;
  /** 文本类 Intent 的新值（`AddKeyword.keyword` 也走这里）。 */
  textValue: string;
  /** `RemoveKeyword.index` / `SetPriority.value`。 */
  numberValue: number;
}

/** 上游 `SetType(value)`。 */
export function knowledgeDetailIntentSetType(value: string): KnowledgeDetailIntent {
  return { kind: 'SetType', textValue: value, numberValue: 0 };
}

/** 上游 `SetTitle(value)`。 */
export function knowledgeDetailIntentSetTitle(value: string): KnowledgeDetailIntent {
  return { kind: 'SetTitle', textValue: value, numberValue: 0 };
}

/** 上游 `SetContent(value)`。 */
export function knowledgeDetailIntentSetContent(value: string): KnowledgeDetailIntent {
  return { kind: 'SetContent', textValue: value, numberValue: 0 };
}

/** 上游 `SetKeywordInput(value)`。 */
export function knowledgeDetailIntentSetKeywordInput(value: string): KnowledgeDetailIntent {
  return { kind: 'SetKeywordInput', textValue: value, numberValue: 0 };
}

/** 上游 `AddKeyword(keyword)`。 */
export function knowledgeDetailIntentAddKeyword(keyword: string): KnowledgeDetailIntent {
  return { kind: 'AddKeyword', textValue: keyword, numberValue: 0 };
}

/** 上游 `RemoveKeyword(index)`。 */
export function knowledgeDetailIntentRemoveKeyword(index: number): KnowledgeDetailIntent {
  return { kind: 'RemoveKeyword', textValue: '', numberValue: index };
}

/** 上游 `SetScopeStart(value)`。 */
export function knowledgeDetailIntentSetScopeStart(value: string): KnowledgeDetailIntent {
  return { kind: 'SetScopeStart', textValue: value, numberValue: 0 };
}

/** 上游 `SetScopeEnd(value)`。 */
export function knowledgeDetailIntentSetScopeEnd(value: string): KnowledgeDetailIntent {
  return { kind: 'SetScopeEnd', textValue: value, numberValue: 0 };
}

/** 上游 `SetPriority(value)`。 */
export function knowledgeDetailIntentSetPriority(value: number): KnowledgeDetailIntent {
  return { kind: 'SetPriority', textValue: '', numberValue: value };
}

/** 上游 `Save`。 */
export function knowledgeDetailIntentSave(): KnowledgeDetailIntent {
  return { kind: 'Save', textValue: '', numberValue: 0 };
}

/** 上游 `Delete`。 */
export function knowledgeDetailIntentDelete(): KnowledgeDetailIntent {
  return { kind: 'Delete', textValue: '', numberValue: 0 };
}

/** 上游 `:65-68 KnowledgeDetailEffect`：两支。 */
export interface KnowledgeDetailEffect {
  kind: string;
  message: string;
}

/** 上游 `ShowToast(message)`。 */
export function knowledgeDetailEffectShowToast(message: string): KnowledgeDetailEffect {
  return { kind: 'ShowToast', message: message };
}

/** 上游 `NavigateBack`。 */
export function knowledgeDetailEffectNavigateBack(): KnowledgeDetailEffect {
  return { kind: 'NavigateBack', message: '' };
}
