/**
 * TXT 目录规则预览页契约（状态 / Intent / Effect）。
 *
 * 逐项对齐上游 `ui/book/toc/rule/preview/TxtTocRulePreviewContract.kt`（60 行，全文）。
 *
 * **一处平台适配**：上游 `TxtTocRulePreviewUiState.filteredRules` 是 `get()` 派生属性
 * （按 `searchQuery` 过滤 name / example / chapterRule 三个字段，`ignoreCase=true`），
 * 接口不能有 getter，本地写成函数 `txtTocRulePreviewFilteredRules(state)`，
 * 不存字段 —— 存字段会在搜索框每次输入时漏更新。
 */
import { TxtTocRule } from '../../model/TxtTocRule';

/**
 * 上游 `:9-28 TxtTocRulePreviewUiState`（9 字段，`filteredRules` 是派生属性不算字段）。
 *
 * 默认值逐项照抄：`loading=true`（进页先加载）、`isGridLayout=true`（默认网格）、
 * `showSearch=false`、`currentRule=''`、`selectedRule=''`。
 */
export interface TxtTocRulePreviewUiState {
  loading: boolean;
  rules: TocRulePreviewItem[];
  currentRule: string;
  selectedRule: string;
  activeSheet: TxtTocRulePreviewSheet | undefined;
  isGridLayout: boolean;
  editingRule: TxtTocRule | undefined;
  searchQuery: string;
  showSearch: boolean;
}

/** 上游 `TxtTocRulePreviewUiState()` 的默认值。 */
export function emptyTxtTocRulePreviewUiState(): TxtTocRulePreviewUiState {
  return {
    loading: true,
    rules: [],
    currentRule: '',
    selectedRule: '',
    activeSheet: undefined,
    isGridLayout: true,
    editingRule: undefined,
    searchQuery: '',
    showSearch: false
  };
}

/**
 * 上游 `TxtTocRulePreviewUiState.filteredRules` 派生属性。
 *
 * 三字段任一命中即保留：`rule.name` / `rule.example`（可空）/ `rule.chapterRule`，
 * 全部 `ignoreCase=true`。`searchQuery` 为空白时原样返回 `rules`（不复制）。
 */
export function txtTocRulePreviewFilteredRules(state: TxtTocRulePreviewUiState): TocRulePreviewItem[] {
  const query = state.searchQuery;
  if (query.trim().length === 0) { return state.rules; }
  const lower = query.toLowerCase();
  return state.rules.filter((item: TocRulePreviewItem): boolean => {
    if (item.rule.name.toLowerCase().includes(lower)) { return true; }
    const example = item.rule.example;
    if (example !== undefined && example.toLowerCase().includes(lower)) { return true; }
    return item.rule.chapterRule.toLowerCase().includes(lower);
  });
}

/**
 * 上游 `:30-36 TocRulePreviewItem`（4 字段）。
 *
 * `chapterCount` 是规则匹配到的章数、`totalCount` 是全文总行数；
 * `chapters` 只保留前若干条章节名（上游在 ViewModel 里截断），用于预览列表。
 */
export interface TocRulePreviewItem {
  rule: TxtTocRule;
  chapterCount: number;
  totalCount: number;
  chapters: string[];
}

/** 上游 `TocRulePreviewItem(rule)` 的默认值。 */
export function tocRulePreviewItem(rule: TxtTocRule): TocRulePreviewItem {
  return { rule: rule, chapterCount: 0, totalCount: 0, chapters: [] };
}

/** 上游 `:38-40 TxtTocRulePreviewSheet`：只有 `ChapterList`。 */
export interface TxtTocRulePreviewSheet {
  kind: string;
  item: TocRulePreviewItem | undefined;
}

/** 上游 `ChapterList(item)`。 */
export function txtTocRulePreviewSheetChapterList(item: TocRulePreviewItem): TxtTocRulePreviewSheet {
  return { kind: 'ChapterList', item: item };
}

/** 上游 `:42-54 TxtTocRulePreviewIntent` 11 类的判别值。 */
export type TxtTocRulePreviewIntentKind =
  | 'DismissSheet' | 'ShowChapterList' | 'SelectRule' | 'ToggleLayout' | 'OpenManagePage'
  | 'EditRule' | 'DismissEditDialog' | 'SaveRule' | 'ToggleSearch' | 'UpdateSearchQuery'
  | 'ApplyRule';

/**
 * 上游 `TxtTocRulePreviewIntent`。
 *
 * 参数承载：
 * - `ShowChapterList(item)` → `item`；
 * - `SelectRule(rule)` / `UpdateSearchQuery(query)` → `textValue`（`SelectRule` 传的是
 *   `chapterRule` 字符串，上游字段名就叫 `rule`）；
 * - `EditRule(rule)` / `SaveRule(rule)` → `rule`。
 */
export interface TxtTocRulePreviewIntent {
  kind: TxtTocRulePreviewIntentKind;
  textValue: string;
  item: TocRulePreviewItem | undefined;
  rule: TxtTocRule | undefined;
}

/** 构造只带 `kind` 的意图（无参分支）。 */
function tocPreviewIntent(kind: TxtTocRulePreviewIntentKind): TxtTocRulePreviewIntent {
  return { kind: kind, textValue: '', item: undefined, rule: undefined };
}

/** 上游 `DismissSheet`。 */
export function txtTocRulePreviewIntentDismissSheet(): TxtTocRulePreviewIntent {
  return tocPreviewIntent('DismissSheet');
}

/** 上游 `ShowChapterList(item)`。 */
export function txtTocRulePreviewIntentShowChapterList(item: TocRulePreviewItem): TxtTocRulePreviewIntent {
  const intent = tocPreviewIntent('ShowChapterList');
  intent.item = item;
  return intent;
}

/** 上游 `SelectRule(rule)`：选中一条规则（`rule` 是章节规则字符串）。 */
export function txtTocRulePreviewIntentSelectRule(rule: string): TxtTocRulePreviewIntent {
  const intent = tocPreviewIntent('SelectRule');
  intent.textValue = rule;
  return intent;
}

/** 上游 `ToggleLayout`。 */
export function txtTocRulePreviewIntentToggleLayout(): TxtTocRulePreviewIntent {
  return tocPreviewIntent('ToggleLayout');
}

/** 上游 `OpenManagePage`。 */
export function txtTocRulePreviewIntentOpenManagePage(): TxtTocRulePreviewIntent {
  return tocPreviewIntent('OpenManagePage');
}

/** 上游 `EditRule(rule)`。 */
export function txtTocRulePreviewIntentEditRule(rule: TxtTocRule): TxtTocRulePreviewIntent {
  const intent = tocPreviewIntent('EditRule');
  intent.rule = rule;
  return intent;
}

/** 上游 `DismissEditDialog`。 */
export function txtTocRulePreviewIntentDismissEditDialog(): TxtTocRulePreviewIntent {
  return tocPreviewIntent('DismissEditDialog');
}

/** 上游 `SaveRule(rule)`。 */
export function txtTocRulePreviewIntentSaveRule(rule: TxtTocRule): TxtTocRulePreviewIntent {
  const intent = tocPreviewIntent('SaveRule');
  intent.rule = rule;
  return intent;
}

/** 上游 `ToggleSearch`。 */
export function txtTocRulePreviewIntentToggleSearch(): TxtTocRulePreviewIntent {
  return tocPreviewIntent('ToggleSearch');
}

/** 上游 `UpdateSearchQuery(query)`。 */
export function txtTocRulePreviewIntentUpdateSearchQuery(query: string): TxtTocRulePreviewIntent {
  const intent = tocPreviewIntent('UpdateSearchQuery');
  intent.textValue = query;
  return intent;
}

/** 上游 `ApplyRule`。 */
export function txtTocRulePreviewIntentApplyRule(): TxtTocRulePreviewIntent {
  return tocPreviewIntent('ApplyRule');
}

/** 上游 `:56-60 TxtTocRulePreviewEffect` 3 支的判别值。 */
export type TxtTocRulePreviewEffectKind = 'ShowToast' | 'OpenManagePage' | 'ApplyRule';

/** 上游 `TxtTocRulePreviewEffect`。参数一律走 `textValue`。 */
export interface TxtTocRulePreviewEffect {
  kind: TxtTocRulePreviewEffectKind;
  textValue: string;
}

/** 上游 `ShowToast(message)`。 */
export function txtTocRulePreviewEffectShowToast(message: string): TxtTocRulePreviewEffect {
  return { kind: 'ShowToast', textValue: message };
}

/** 上游 `OpenManagePage`。 */
export function txtTocRulePreviewEffectOpenManagePage(): TxtTocRulePreviewEffect {
  return { kind: 'OpenManagePage', textValue: '' };
}

/** 上游 `ApplyRule(rule)`。 */
export function txtTocRulePreviewEffectApplyRule(rule: string): TxtTocRulePreviewEffect {
  return { kind: 'ApplyRule', textValue: rule };
}
