/**
 * 词典页契约（状态 / Intent / Effect）。
 *
 * 逐项对齐上游 `ui/dict/DictContract.kt`（43 行，全文）。
 */
/**
 * 上游 `:28-32 DictEmptyReason`：空态三种成因。
 *
 * 三支的区分决定文案：`BlankWord` 是没查词、`NoRules` 是没配词典规则、
 * `NoResult` 是规则都跑过但没命中。
 */
export type DictEmptyReason = 'BlankWord' | 'NoRules' | 'NoResult';

/** 上游 `:23-26 DictRuleUi`：目前只带名字（点击按 index 回查仓储）。 */
export interface DictRuleUi {
  name: string;
}

/**
 * 上游 `:16-21 DictPageUiState`：单条规则的结果页。
 *
 * 每条规则一个 WebView 页签，各自独立 loading / 空态 —— 某条规则挂了不影响别的页签。
 */
export interface DictPageUiState {
  isLoading: boolean;
  htmlContent: string;
  emptyReason: DictEmptyReason | undefined;
}

/** 上游 `DictPageUiState()` 的默认值。 */
export function emptyDictPageUiState(): DictPageUiState {
  return { isLoading: false, htmlContent: '', emptyReason: undefined };
}

/**
 * 上游 `:7-14 DictUiState`（5 字段）。
 *
 * `pages` 与 `rules` 按下标一一对应（上游 `HorizontalPager` 的页数与规则数相等）。
 */
export interface DictUiState {
  word: string;
  rules: DictRuleUi[];
  selectedIndex: number;
  pages: DictPageUiState[];
  emptyReason: DictEmptyReason | undefined;
}

/** 上游 `DictUiState()` 的默认值。 */
export function emptyDictUiState(): DictUiState {
  return { word: '', rules: [], selectedIndex: 0, pages: [], emptyReason: undefined };
}

/** 上游 `:34-38 DictIntent` 三类的判别值。 */
export type DictIntentKind = 'Load' | 'SelectRule' | 'OpenSelectedRuleInWebView';

/** 上游 `DictIntent`。 */
export interface DictIntent {
  kind: DictIntentKind;
  word: string;
  index: number;
}

/** 上游 `Load(word)`。 */
export function dictIntentLoad(word: string): DictIntent {
  return { kind: 'Load', word: word, index: 0 };
}

/** 上游 `SelectRule(index)`。 */
export function dictIntentSelectRule(index: number): DictIntent {
  return { kind: 'SelectRule', word: '', index: index };
}

/** 上游 `OpenSelectedRuleInWebView`。 */
export function dictIntentOpenSelectedRuleInWebView(): DictIntent {
  return { kind: 'OpenSelectedRuleInWebView', word: '', index: 0 };
}

/** 上游 `:40-43 DictEffect`：两支。 */
export interface DictEffect {
  kind: string;
  message: string;
  title: string;
  url: string;
}

/** 上游 `ShowToast(message)`。 */
export function dictEffectShowToast(message: string): DictEffect {
  return { kind: 'ShowToast', message: message, title: '', url: '' };
}

/** 上游 `OpenWebPage(title, url)`。 */
export function dictEffectOpenWebPage(title: string, url: string): DictEffect {
  return { kind: 'OpenWebPage', message: '', title: title, url: url };
}
