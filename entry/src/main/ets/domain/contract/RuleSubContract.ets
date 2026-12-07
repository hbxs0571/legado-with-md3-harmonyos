/**
 * 规则订阅管理页的界面契约。
 *
 * 逐项对齐上游 `ui/rss/subscription/RuleSubViewModel.kt`（148 行）与
 * `ui/rss/subscription/RuleSubScreen.kt`（304 行）：
 *   - 列表、搜索、多选、全选/反选/清空、批量删除、单条删除、排序（重置 `customOrder`）、
 *     新增/编辑/保存、打开（按订阅类型分发到不同导入入口）；
 *   - 编辑对话框里三个字段：名称、URL、订阅类型（四选一）。
 *
 * **四处平台适配**（与 `ReplaceRuleContract.ets` 同口径）：
 * 1. **`ImmutableList`/`ImmutableSet` → 普通数组**（`UiStateBasics.ets` 的既有约定）。
 *    上游 `selectedIds: ImmutableSet<Long>`，本地 `ListUiState.selectedIds` 是 `string[]`，
 *    主键 `number` 在 Intent 里用 `id: number` 保持语义。
 * 2. **`sealed interface` → `kind` 判别字段 + 工厂函数**。ArkTS 无密封类。
 * 3. **`RuleSubEffect.OpenRule(rule)` 保留原形**，由页面按 `type` 分发；上游在
 *    `RuleSubRouteScreen` 里 `when (ruleSub.type)` 四分支，本地同样在页面里分发。
 * 4. **`app.getString(R.string.url_already)` → 中文字面量**，原文见
 *    `values-zh-rCN/strings.xml:1169`「此 URL 已订阅」。
 */

import { RuleSub } from '../../model/RuleSub';
import {
  InteractionState, ListUiState, interactionStateDefault
} from './UiStateBasics';

/**
 * 上游 `data/entities/RuleSub.kt` 的 `RuleSubType` 四值。
 *
 * 上游是 `object RuleSubType { const val BOOK_SOURCE = 0 ... }`；本地
 * `model/RuleSub.ets` 只在注释里写了对应关系、没有导出常量，故在契约层声明一次。
 */
export const RULE_SUB_TYPE_BOOK_SOURCE: number = 0;
export const RULE_SUB_TYPE_RSS_SOURCE: number = 1;
export const RULE_SUB_TYPE_REPLACE_RULE: number = 2;
export const RULE_SUB_TYPE_AUTO: number = 3;

/**
 * 上游 `R.array.rule_type`（`values-zh-rCN/arrays.xml:125-130`）四项文案。
 * 顺序即 `type` 取值，编辑对话框按它渲染四选一。
 */
export const RULE_SUB_TYPE_LABELS: string[] = ['书源', '订阅源', '替换规则', '自动识别'];

/** 上游 `R.string.url_already`（`values-zh-rCN/strings.xml:1169`）。 */
export const RULE_SUB_MESSAGE_URL_ALREADY: string = '此 URL 已订阅';

/** 上游 `RuleSubUiState`。 */
export interface RuleSubUiState extends ListUiState<RuleSub> {
  /** 正在编辑的那条；`undefined` = 对话框关闭（上游 `RuleSub? = null`）。 */
  editingRule?: RuleSub;
}

/**
 * 上游 `RuleSubUiState()` 的默认值。
 *
 * 上游 `isSearch`/`isLoading` 是构造参数（不是派生 getter），本地把它们映射到
 * `interaction.isSearchMode` / `interaction.isUploading`，与 `ListUiState` 的既有约定一致。
 */
export function emptyRuleSubUiState(): RuleSubUiState {
  const interaction: InteractionState = interactionStateDefault();
  return {
    items: [],
    selectedIds: [],
    searchKey: '',
    interaction: interaction,
    editingRule: undefined
  };
}

/** 上游 `RuleSubUiState.isSearch`（构造参数，非派生）。 */
export function ruleSubIsSearch(state: RuleSubUiState): boolean {
  return state.interaction.isSearchMode;
}

/** 上游 `RuleSubUiState.isLoading`（构造参数，非派生；本地映射到 `isUploading` 槽位）。 */
export function ruleSubIsLoading(state: RuleSubUiState): boolean {
  return state.interaction.isUploading;
}

/** 上游 `RuleSubIntent` 的用户动作。 */
export interface RuleSubIntent {
  kind: string;
  /** 布尔槽：`ToggleSearch` 的开/关。 */
  boolValue: boolean;
  /** 字符串槽：`Search` 的查询词。 */
  textValue: string;
  /** 规则实体：`ToggleSelection`/`Delete`/`Edit`/`Save`/`Open` 的目标。 */
  rule?: RuleSub;
}

function intent(kind: string): RuleSubIntent {
  return { kind: kind, boolValue: false, textValue: '', rule: undefined };
}

/** 上游 `RuleSubIntent.ToggleSearch(enabled)`。 */
export function ruleSubIntentToggleSearch(enabled: boolean): RuleSubIntent {
  const it = intent('ToggleSearch');
  it.boolValue = enabled;
  return it;
}

/** 上游 `RuleSubIntent.Search(query)`。 */
export function ruleSubIntentSearch(query: string): RuleSubIntent {
  const it = intent('Search');
  it.textValue = query;
  return it;
}

/** 上游 `RuleSubIntent.ToggleSelection(rule)`。 */
export function ruleSubIntentToggleSelection(rule: RuleSub): RuleSubIntent {
  const it = intent('ToggleSelection');
  it.rule = rule;
  return it;
}

/** 上游 `RuleSubIntent.SelectAll`。 */
export function ruleSubIntentSelectAll(): RuleSubIntent {
  return intent('SelectAll');
}

/** 上游 `RuleSubIntent.InvertSelection`。 */
export function ruleSubIntentInvertSelection(): RuleSubIntent {
  return intent('InvertSelection');
}

/** 上游 `RuleSubIntent.ClearSelection`。 */
export function ruleSubIntentClearSelection(): RuleSubIntent {
  return intent('ClearSelection');
}

/** 上游 `RuleSubIntent.DeleteSelected`。 */
export function ruleSubIntentDeleteSelected(): RuleSubIntent {
  return intent('DeleteSelected');
}

/** 上游 `RuleSubIntent.Delete(rule)`。 */
export function ruleSubIntentDelete(rule: RuleSub): RuleSubIntent {
  const it = intent('Delete');
  it.rule = rule;
  return it;
}

/** 上游 `RuleSubIntent.ResetOrder`。 */
export function ruleSubIntentResetOrder(): RuleSubIntent {
  return intent('ResetOrder');
}

/** 上游 `RuleSubIntent.Add`。 */
export function ruleSubIntentAdd(): RuleSubIntent {
  return intent('Add');
}

/** 上游 `RuleSubIntent.Edit(rule)`。 */
export function ruleSubIntentEdit(rule: RuleSub): RuleSubIntent {
  const it = intent('Edit');
  it.rule = rule;
  return it;
}

/** 上游 `RuleSubIntent.DismissEditor`。 */
export function ruleSubIntentDismissEditor(): RuleSubIntent {
  return intent('DismissEditor');
}

/** 上游 `RuleSubIntent.Save(rule)`。 */
export function ruleSubIntentSave(rule: RuleSub): RuleSubIntent {
  const it = intent('Save');
  it.rule = rule;
  return it;
}

/** 上游 `RuleSubIntent.Open(rule)`。 */
export function ruleSubIntentOpen(rule: RuleSub): RuleSubIntent {
  const it = intent('Open');
  it.rule = rule;
  return it;
}

/** 上游 `RuleSubEffect` 的两支。 */
export interface RuleSubEffect {
  kind: string;
  /** 仅 `OpenRule`：要打开的订阅。 */
  rule?: RuleSub;
  /** 仅 `ShowMessage`：提示文案。 */
  message: string;
}

/** 上游 `RuleSubEffect.OpenRule(rule)`。 */
export function ruleSubEffectOpenRule(rule: RuleSub): RuleSubEffect {
  return { kind: 'OpenRule', rule: rule, message: '' };
}

/** 上游 `RuleSubEffect.ShowMessage(message)`。 */
export function ruleSubEffectShowMessage(message: string): RuleSubEffect {
  return { kind: 'ShowMessage', rule: undefined, message: message };
}
