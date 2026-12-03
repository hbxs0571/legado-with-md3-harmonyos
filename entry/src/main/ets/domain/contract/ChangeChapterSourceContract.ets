/**
 * 更换章节源（换源搜章节）契约。
 *
 * 上游 `ui/book/changeSource/ChangeChapterSourceContract.kt`（87 行）逐条对齐。
 * 本地差异只有两处：
 *  - `searchProgress: Pair<Int, String>` 在 ArkTS 里没有 Pair，拆成
 *    `searchProgressDone` / `searchProgressMessage` 两个字段；
 *  - `ImmutableList` 一律用普通数组（本地统一口径）。
 */
import { SearchBook } from '../../data/entities/SearchBook';
import { BookChapter } from '../../model/Book';
import { BookSourcePart } from '../../data/entities/BookSourcePart';

/** 上游 `ChangeChapterSourceContract.kt:41-47 ScopeUiState`。 */
export interface ScopeUiState {
  isAll: boolean;
  isSource: boolean;
  displayNames: string[];
  sourceUrls: string[];
}

/** 上游默认值 `ScopeUiState(isAll = true, isSource = false, displayNames = emptyList(), sourceUrls = emptyList())`。 */
export function scopeUiStateDefault(): ScopeUiState {
  return { isAll: true, isSource: false, displayNames: [], sourceUrls: [] };
}

/** 上游 `ChangeChapterSourceContract.kt:10-39 ChangeChapterSourceUiState`。 */
export interface ChangeChapterSourceUiState {
  searchQuery: string;
  isSearching: boolean;
  /** 上游 `searchProgress: Pair<Int, String> = 0 to ""` 的前项：已完成的源数。 */
  searchProgressDone: number;
  /** 同上的后项：当前正在搜的源名。 */
  searchProgressMessage: string;
  totalSourceCount: number;
  searchResults: SearchBook[];
  // 搜索选项
  checkAuthor: boolean;
  loadInfo: boolean;
  loadToc: boolean;
  loadWordCount: boolean;
  // 目录视图
  showToc: boolean;
  selectedSourceName: string;
  tocItems: BookChapter[];
  isLoadingToc: boolean;
  currentTocIndex: number;
  // 范围过滤
  scopeState: ScopeUiState;
  enabledGroups: string[];
  enabledSources: BookSourcePart[];
  // 源书映射（评分流程用）
  bookMap: Map<string, SearchBook>;
}

export function emptyChangeChapterSourceUiState(): ChangeChapterSourceUiState {
  return {
    searchQuery: '',
    isSearching: false,
    searchProgressDone: 0,
    searchProgressMessage: '',
    totalSourceCount: 0,
    searchResults: [],
    checkAuthor: true,
    loadInfo: true,
    loadToc: true,
    loadWordCount: true,
    showToc: false,
    selectedSourceName: '',
    tocItems: [],
    isLoadingToc: false,
    currentTocIndex: -1,
    scopeState: scopeUiStateDefault(),
    enabledGroups: [],
    enabledSources: [],
    bookMap: new Map<string, SearchBook>()
  };
}

/** 上游 `ChangeChapterSourceIntent`（21 支）。`searchBook`/`chapter`/`source` 各自装进对应槽位。 */
export type ChangeChapterSourceIntentKind =
  'UpdateQuery' | 'StartStopSearch' | 'Refresh' |
  'SelectSource' | 'BackFromToc' | 'SelectChapter' |
  'SetCheckAuthor' | 'SetLoadInfo' | 'SetLoadToc' | 'SetLoadWordCount' |
  'TopSource' | 'BottomSource' | 'DisableSource' | 'DeleteSource' |
  'ShowFilterSheet' | 'DismissFilterSheet' | 'SelectAllScope' |
  'ToggleScopeGroup' | 'ToggleScopeSource' | 'ApplyScope';

export interface ChangeChapterSourceIntent {
  kind: ChangeChapterSourceIntentKind;
  textValue: string;
  boolValue: boolean;
  searchBook: SearchBook | undefined;
  chapter: BookChapter | undefined;
  source: BookSourcePart | undefined;
}

function ccIntent(kind: ChangeChapterSourceIntentKind): ChangeChapterSourceIntent {
  return {
    kind: kind,
    textValue: '',
    boolValue: false,
    searchBook: undefined,
    chapter: undefined,
    source: undefined
  };
}

export function changeChapterSourceIntentUpdateQuery(query: string): ChangeChapterSourceIntent {
  const it = ccIntent('UpdateQuery');
  it.textValue = query;
  return it;
}

export function changeChapterSourceIntentStartStopSearch(): ChangeChapterSourceIntent {
  return ccIntent('StartStopSearch');
}

export function changeChapterSourceIntentRefresh(): ChangeChapterSourceIntent {
  return ccIntent('Refresh');
}

export function changeChapterSourceIntentSelectSource(book: SearchBook): ChangeChapterSourceIntent {
  const it = ccIntent('SelectSource');
  it.searchBook = book;
  return it;
}

export function changeChapterSourceIntentBackFromToc(): ChangeChapterSourceIntent {
  return ccIntent('BackFromToc');
}

export function changeChapterSourceIntentSelectChapter(chapter: BookChapter): ChangeChapterSourceIntent {
  const it = ccIntent('SelectChapter');
  it.chapter = chapter;
  return it;
}

export function changeChapterSourceIntentSetCheckAuthor(enabled: boolean): ChangeChapterSourceIntent {
  const it = ccIntent('SetCheckAuthor');
  it.boolValue = enabled;
  return it;
}

export function changeChapterSourceIntentSetLoadInfo(enabled: boolean): ChangeChapterSourceIntent {
  const it = ccIntent('SetLoadInfo');
  it.boolValue = enabled;
  return it;
}

export function changeChapterSourceIntentSetLoadToc(enabled: boolean): ChangeChapterSourceIntent {
  const it = ccIntent('SetLoadToc');
  it.boolValue = enabled;
  return it;
}

export function changeChapterSourceIntentSetLoadWordCount(enabled: boolean): ChangeChapterSourceIntent {
  const it = ccIntent('SetLoadWordCount');
  it.boolValue = enabled;
  return it;
}

export function changeChapterSourceIntentTopSource(book: SearchBook): ChangeChapterSourceIntent {
  const it = ccIntent('TopSource');
  it.searchBook = book;
  return it;
}

export function changeChapterSourceIntentBottomSource(book: SearchBook): ChangeChapterSourceIntent {
  const it = ccIntent('BottomSource');
  it.searchBook = book;
  return it;
}

export function changeChapterSourceIntentDisableSource(book: SearchBook): ChangeChapterSourceIntent {
  const it = ccIntent('DisableSource');
  it.searchBook = book;
  return it;
}

export function changeChapterSourceIntentDeleteSource(book: SearchBook): ChangeChapterSourceIntent {
  const it = ccIntent('DeleteSource');
  it.searchBook = book;
  return it;
}

export function changeChapterSourceIntentShowFilterSheet(): ChangeChapterSourceIntent {
  return ccIntent('ShowFilterSheet');
}

export function changeChapterSourceIntentDismissFilterSheet(): ChangeChapterSourceIntent {
  return ccIntent('DismissFilterSheet');
}

export function changeChapterSourceIntentSelectAllScope(): ChangeChapterSourceIntent {
  return ccIntent('SelectAllScope');
}

export function changeChapterSourceIntentToggleScopeGroup(groupName: string): ChangeChapterSourceIntent {
  const it = ccIntent('ToggleScopeGroup');
  it.textValue = groupName;
  return it;
}

export function changeChapterSourceIntentToggleScopeSource(source: BookSourcePart): ChangeChapterSourceIntent {
  const it = ccIntent('ToggleScopeSource');
  it.source = source;
  return it;
}

export function changeChapterSourceIntentApplyScope(): ChangeChapterSourceIntent {
  return ccIntent('ApplyScope');
}

/** 上游 `ChangeChapterSourceEffect`（3 支）。 */
export type ChangeChapterSourceEffectKind = 'ReplaceContent' | 'ShowToast' | 'Dismiss';

export interface ChangeChapterSourceEffect {
  kind: ChangeChapterSourceEffectKind;
  message: string;
}

export function changeChapterSourceEffectReplaceContent(content: string): ChangeChapterSourceEffect {
  return { kind: 'ReplaceContent', message: content };
}

export function changeChapterSourceEffectShowToast(message: string): ChangeChapterSourceEffect {
  return { kind: 'ShowToast', message: message };
}

export function changeChapterSourceEffectDismiss(): ChangeChapterSourceEffect {
  return { kind: 'Dismiss', message: '' };
}
