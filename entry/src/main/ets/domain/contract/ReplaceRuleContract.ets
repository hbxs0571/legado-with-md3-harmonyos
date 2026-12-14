/**
 * 替换规则管理页的界面契约。
 *
 * 逐项对齐上游 ui/replace/ReplaceRuleContract.kt（125 行）：规则列表、勾选、排序与置顶置底、
 * 分组、导入导出、上传、以及「某本书的替换生效状态」这一块附加状态。
 *
 * 四处平台适配：
 * 1. **`selectedIds: ImmutableSet<Long>` → `string[]`**（`UiStateBasics.ListUiState` 的既有约定），
 *    规则主键 `id` 是 `number`，Intent 里保持 `number` 语义用 `ids: number[]`。
 * 2. **`ExportSelection(uri: Uri)` → 路径字符串**。本地文件选择返回沙箱路径。
 * 3. **`ReplaceRuleItemUi.toEntity()` 改成 `replaceRuleItemUiToEntity(item)` 函数**。ArkTS 接口不能带方法。
 * 4. **`ContentProcessConfigUiState` / `ContentProcessItemUi` 就地定义**。上游它们在
 *    `ui/book/read/ReadBookContract.kt:437-454`，而本页与 `ReadBookContract` 都要用；ArkTS 名义类型
 *    只能有一份定义，放这里并让 `ReadBookContract.ets` 反向 import（与 `EyeProtectionUiState` 放
 *    `ReadConfigContract.ets` 同一处置方式）。
 */

import { ReplaceRule } from '../../model/ReplaceRule';
import {
  InteractionState, ListUiState, interactionStateDefault
} from './UiStateBasics';

/** 上游 `ui/book/read/ReadBookContract.kt:445-454 ContentProcessItemUi`：一条正文处理记录。 */
export interface ContentProcessItemUi {
  id: string;
  /** 处理种类（净化/改写/…）。 */
  kind: string;
  /** 动作类型（应用/撤销/…）。 */
  actionType: string;
  enabled: boolean;
  chapterIndex: number;
  selectedText: string;
  replacementText: string;
  createdAt: number;
}

/** 上游 `ui/book/read/ReadBookContract.kt:437-442 ContentProcessConfigUiState`。 */
export interface ContentProcessConfigUiState {
  isLoading: boolean;
  items: ContentProcessItemUi[];
  /** 待确认删除的那条；`null` = 无（上游 `ContentProcessItemUi?`）。 */
  deleteItem?: ContentProcessItemUi;
  /** 出错时的提示；`null` = 无错（上游 `String?`）。 */
  errorMessage?: string;
}

/** 上游 `ContentProcessConfigUiState()` 的默认值。 */
export function contentProcessConfigUiStateDefault(): ContentProcessConfigUiState {
  return { isLoading: false, items: [], deleteItem: undefined, errorMessage: undefined };
}

/** 上游 `ReplaceRuleItemUi`：列表里的一条替换规则。 */
export interface ReplaceRuleItemUi {
  /** 上游 `SelectableItem<Long>` 的主键。 */
  id: number;
  name: string;
  isEnabled: boolean;
  /** 分组名；`null` = 未分组（上游 `String?`）。 */
  group?: string;
  pattern: string;
  replacement: string;
  /** 生效范围（书名/书源/…）；`null` = 不限（上游 `String?`）。 */
  scope?: string;
  scopeTitle: boolean;
  scopeContent: boolean;
  /** 排除范围；`null` = 不排除（上游 `String?`）。 */
  excludeScope?: string;
  isRegex: boolean;
  timeoutMillisecond: number;
  order: number;
}

/**
 * 上游 `ReplaceRuleItemUi.toEntity()`。
 *
 * 本地 `model/ReplaceRule.ets` 的 `group`/`scope`/`excludeScope` 是必填字符串（上游是 `String?`），
 * 故把 `undefined` 归一成空串 —— 空串在本地语义里就是「未分组/不限范围」，与上游 `null` 等价。
 */
export function replaceRuleItemUiToEntity(item: ReplaceRuleItemUi): ReplaceRule {
  return {
    id: item.id,
    name: item.name,
    group: item.group === undefined ? '' : item.group,
    pattern: item.pattern,
    replacement: item.replacement,
    scope: item.scope === undefined ? '' : item.scope,
    scopeTitle: item.scopeTitle,
    scopeContent: item.scopeContent,
    excludeScope: item.excludeScope === undefined ? '' : item.excludeScope,
    isEnabled: item.isEnabled,
    isRegex: item.isRegex,
    timeoutMillisecond: item.timeoutMillisecond,
    order: item.order
  };
}

/** 上游 `ReplaceRuleUiState`。 */
export interface ReplaceRuleUiState extends ListUiState<ReplaceRuleItemUi> {
  /** `'desc'` / `'asc'` / `'manual'`（上游 `String = "desc"`）。 */
  sortMode: string;
  /** 当前分组筛选；`null` = 全部（上游 `String? = null`）。 */
  selectedGroup?: string;
  /** 仅当打开的是「某本书的替换规则」时有值（上游 `String? = null`）。 */
  bookUrl?: string;
  replaceEnabled: boolean;
  /** 当前对该书真正生效的规则（可能来自多个来源）。 */
  effectiveRules: ReplaceRule[];
  chineseConvertActive: boolean;
  reSegmentActive: boolean;
  contentProcessState: ContentProcessConfigUiState;
  showEffectiveReplaces: boolean;
  showContentProcesses: boolean;
}

/** 上游 `ReplaceRuleUiState()` 的默认值（`interaction` 三个都关，`sortMode` 是 `"desc"`）。 */
export function emptyReplaceRuleUiState(): ReplaceRuleUiState {
  const interaction: InteractionState = interactionStateDefault();
  return {
    items: [],
    selectedIds: [],
    searchKey: '',
    sortMode: 'desc',
    selectedGroup: undefined,
    interaction: interaction,
    bookUrl: undefined,
    replaceEnabled: false,
    effectiveRules: [],
    chineseConvertActive: false,
    reSegmentActive: false,
    contentProcessState: contentProcessConfigUiStateDefault(),
    showEffectiveReplaces: false,
    showContentProcesses: false
  };
}

/** 上游 `ReplaceRuleUiState.isSearch get() = interaction.isSearchMode`。 */
export function replaceRuleIsSearch(state: ReplaceRuleUiState): boolean {
  return state.interaction.isSearchMode;
}

/** 上游 `ReplaceRuleUiState.isLoading get() = interaction.isUploading`（注意取的是上传态）。 */
export function replaceRuleIsLoading(state: ReplaceRuleUiState): boolean {
  return state.interaction.isUploading;
}

/** 上游 `ReplaceRuleIntent` 的用户动作。 */
export interface ReplaceRuleIntent {
  kind: string;
  /** 第一个字符串槽：搜索词 / 分组名 / 导入文本 / 旧分组名。 */
  textValue: string;
  /** 第二个字符串槽：`UpGroup` 的新分组名 / `ToggleContentProcess` 的 id / 导出路径。 */
  secondText: string;
  /** 数值槽：`MoveItem` 的 from / `ToggleImportItem` 的下标。 */
  numberValue: number;
  /** 第二个数值槽：`MoveItem` 的 to。 */
  secondNumber: number;
  /** 布尔槽：`SetSearchMode`/`SetRuleEnabled`/`ToggleImportAll` 的开头。 */
  boolValue: boolean;
  /** 规则主键集合：批量操作目标。 */
  ids: number[];
  /** 单个规则主键。 */
  id: number;
  /** 规则实体：`DeleteRule`/`CopyRule`/`ToTop`/`ToBottom`/`DisableEffectiveRule`/`UpdateImportItem`。 */
  rule?: ReplaceRule;
  /** 分组名列表：`DeleteGroups`。 */
  groups: string[];
  /** `UpGroup` 的新分组名；`null` = 移到未分组（上游 `String?`）。 */
  newGroup?: string;
  /** `SetGroup` 的分组名；`null` = 不筛（上游 `String?`）。 */
  groupName?: string;
  /** `RequestDeleteContentProcess` 的目标。 */
  contentProcessItem?: ContentProcessItemUi;
}

function intent(kind: string): ReplaceRuleIntent {
  return {
    kind: kind, textValue: '', secondText: '', numberValue: 0, secondNumber: 0,
    boolValue: false, ids: [], id: 0, rule: undefined, groups: [], newGroup: undefined,
    groupName: undefined, contentProcessItem: undefined
  };
}

export function replaceRuleIntentSetSearchMode(active: boolean): ReplaceRuleIntent {
  const it = intent('SetSearchMode');
  it.boolValue = active;
  return it;
}

export function replaceRuleIntentUpdateSearchQuery(query: string): ReplaceRuleIntent {
  const it = intent('UpdateSearchQuery');
  it.textValue = query;
  return it;
}

export function replaceRuleIntentClearSelection(): ReplaceRuleIntent {
  return intent('ClearSelection');
}

export function replaceRuleIntentSelectAll(): ReplaceRuleIntent {
  return intent('SelectAll');
}

export function replaceRuleIntentInvertSelection(): ReplaceRuleIntent {
  return intent('InvertSelection');
}

export function replaceRuleIntentSetSelection(ids: number[]): ReplaceRuleIntent {
  const it = intent('SetSelection');
  it.ids = ids;
  return it;
}

export function replaceRuleIntentToggleSelection(id: number): ReplaceRuleIntent {
  const it = intent('ToggleSelection');
  it.id = id;
  return it;
}

export function replaceRuleIntentEnableSelection(): ReplaceRuleIntent {
  return intent('EnableSelection');
}

export function replaceRuleIntentDisableSelection(): ReplaceRuleIntent {
  return intent('DisableSelection');
}

export function replaceRuleIntentDeleteSelection(): ReplaceRuleIntent {
  return intent('DeleteSelection');
}

export function replaceRuleIntentUploadSelection(): ReplaceRuleIntent {
  return intent('UploadSelection');
}

export function replaceRuleIntentExportSelection(path: string): ReplaceRuleIntent {
  const it = intent('ExportSelection');
  it.secondText = path;
  return it;
}

export function replaceRuleIntentMoveItem(from: number, to: number): ReplaceRuleIntent {
  const it = intent('MoveItem');
  it.numberValue = from;
  it.secondNumber = to;
  return it;
}

export function replaceRuleIntentSaveSortOrder(): ReplaceRuleIntent {
  return intent('SaveSortOrder');
}

export function replaceRuleIntentDeleteRule(rule: ReplaceRule): ReplaceRuleIntent {
  const it = intent('DeleteRule');
  it.rule = rule;
  return it;
}

export function replaceRuleIntentSetRuleEnabled(id: number, enabled: boolean): ReplaceRuleIntent {
  const it = intent('SetRuleEnabled');
  it.id = id;
  it.boolValue = enabled;
  return it;
}

export function replaceRuleIntentCopyRule(rule: ReplaceRule): ReplaceRuleIntent {
  const it = intent('CopyRule');
  it.rule = rule;
  return it;
}

export function replaceRuleIntentImportSource(text: string): ReplaceRuleIntent {
  const it = intent('ImportSource');
  it.textValue = text;
  return it;
}

export function replaceRuleIntentCancelImport(): ReplaceRuleIntent {
  return intent('CancelImport');
}

export function replaceRuleIntentToggleImportSelection(index: number): ReplaceRuleIntent {
  const it = intent('ToggleImportSelection');
  it.numberValue = index;
  return it;
}

export function replaceRuleIntentToggleImportAll(isSelected: boolean): ReplaceRuleIntent {
  const it = intent('ToggleImportAll');
  it.boolValue = isSelected;
  return it;
}

export function replaceRuleIntentUpdateImportItem(index: number, rule: ReplaceRule): ReplaceRuleIntent {
  const it = intent('UpdateImportItem');
  it.numberValue = index;
  it.rule = rule;
  return it;
}

export function replaceRuleIntentSaveImportedRules(): ReplaceRuleIntent {
  return intent('SaveImportedRules');
}

export function replaceRuleIntentSetGroup(groupName: string | undefined): ReplaceRuleIntent {
  const it = intent('SetGroup');
  it.groupName = groupName;
  return it;
}

export function replaceRuleIntentSetSortMode(mode: string): ReplaceRuleIntent {
  const it = intent('SetSortMode');
  it.textValue = mode;
  return it;
}

export function replaceRuleIntentToTop(rule: ReplaceRule): ReplaceRuleIntent {
  const it = intent('ToTop');
  it.rule = rule;
  return it;
}

export function replaceRuleIntentToBottom(rule: ReplaceRule): ReplaceRuleIntent {
  const it = intent('ToBottom');
  it.rule = rule;
  return it;
}

export function replaceRuleIntentTopSelectByIds(ids: number[]): ReplaceRuleIntent {
  const it = intent('TopSelectByIds');
  it.ids = ids;
  return it;
}

export function replaceRuleIntentBottomSelectByIds(ids: number[]): ReplaceRuleIntent {
  const it = intent('BottomSelectByIds');
  it.ids = ids;
  return it;
}

export function replaceRuleIntentAddGroup(group: string): ReplaceRuleIntent {
  const it = intent('AddGroup');
  it.textValue = group;
  return it;
}

export function replaceRuleIntentDeleteGroup(group: string): ReplaceRuleIntent {
  const it = intent('DeleteGroup');
  it.textValue = group;
  return it;
}

export function replaceRuleIntentDeleteGroups(groups: string[]): ReplaceRuleIntent {
  const it = intent('DeleteGroups');
  it.groups = groups;
  return it;
}

export function replaceRuleIntentUpGroup(oldGroup: string, newGroup: string | undefined): ReplaceRuleIntent {
  const it = intent('UpGroup');
  it.textValue = oldGroup;
  it.newGroup = newGroup;
  return it;
}

export function replaceRuleIntentInitBookData(bookUrl: string): ReplaceRuleIntent {
  const it = intent('InitBookData');
  it.textValue = bookUrl;
  return it;
}

export function replaceRuleIntentToggleReplaceEnable(): ReplaceRuleIntent {
  return intent('ToggleReplaceEnable');
}

export function replaceRuleIntentShowEffectiveReplaces(): ReplaceRuleIntent {
  return intent('ShowEffectiveReplaces');
}

export function replaceRuleIntentShowContentProcesses(): ReplaceRuleIntent {
  return intent('ShowContentProcesses');
}

export function replaceRuleIntentDismissEffectiveReplaces(): ReplaceRuleIntent {
  return intent('DismissEffectiveReplaces');
}

export function replaceRuleIntentDismissContentProcesses(): ReplaceRuleIntent {
  return intent('DismissContentProcesses');
}

export function replaceRuleIntentDisableEffectiveRule(rule: ReplaceRule): ReplaceRuleIntent {
  const it = intent('DisableEffectiveRule');
  it.rule = rule;
  return it;
}

export function replaceRuleIntentDisableChineseConverter(): ReplaceRuleIntent {
  return intent('DisableChineseConverter');
}

export function replaceRuleIntentDisableReSegment(): ReplaceRuleIntent {
  return intent('DisableReSegment');
}

export function replaceRuleIntentToggleContentProcess(id: string, enabled: boolean): ReplaceRuleIntent {
  const it = intent('ToggleContentProcess');
  it.secondText = id;
  it.boolValue = enabled;
  return it;
}

export function replaceRuleIntentRequestDeleteContentProcess(item: ContentProcessItemUi): ReplaceRuleIntent {
  const it = intent('RequestDeleteContentProcess');
  it.contentProcessItem = item;
  return it;
}

export function replaceRuleIntentConfirmDeleteContentProcess(): ReplaceRuleIntent {
  return intent('ConfirmDeleteContentProcess');
}

export function replaceRuleIntentDismissDeleteContentProcess(): ReplaceRuleIntent {
  return intent('DismissDeleteContentProcess');
}

/**
 * 上游 `ReplaceRuleEffect` 的一次性副作用。
 *
 * 上游这一支只有 `OpenReplaceEditor`；但页面同时消费 `events` 通道
 * （`ReplaceRuleViewModel.kt` 里 `_eventChannel.send(BaseRuleEvent.ShowSnackbar(...))`，
 * 导入成功那条带条数）。本地没有 snackbar，两条通道合成一条 effect 通道，
 * 所以这里补一支 `ShowMessage` 承载 Snackbar 那部分；与 `DictRuleEffect`、
 * `HighlightTagRuleEffect` 同型。
 */
export interface ReplaceRuleEffect {
  kind: string;
  /** `OpenReplaceEditor` 的规则主键。 */
  id: number;
  /** `OpenReplaceEditor` 的预填正则；`null` = 不预填（上游 `String?`）。 */
  pattern?: string;
  /** `ShowMessage` 的提示文案。 */
  message: string;
  /** `ShowMessage` 的右侧动作文案（上传成功时为「复制链接」）。 */
  actionLabel: string;
  /** `ShowMessage` 的动作要复制的链接。 */
  url: string;
}

export function replaceRuleEffectOpenReplaceEditor(id: number,
  pattern: string | undefined = undefined): ReplaceRuleEffect {
  return {
    kind: 'OpenReplaceEditor', id: id, pattern: pattern,
    message: '', actionLabel: '', url: ''
  };
}

/** 上游 `BaseRuleEvent.ShowSnackbar(message, actionLabel, url)` 的本地等价物。 */
export function replaceRuleEffectShowMessage(message: string, actionLabel: string = '',
  url: string = ''): ReplaceRuleEffect {
  return {
    kind: 'ShowMessage', id: 0, pattern: undefined,
    message: message, actionLabel: actionLabel, url: url
  };
}
