/**
 * 正则角色管理页契约。
 *
 * 上游 `ui/book/readaloud/cast/RegexCastRuleContract.kt`（132 行）逐条对齐。
 *
 * 上游这个 UiState 实现 `CastPoolView`，与角色声音池 / 背景音乐池两页共用一套
 * 拖动、折叠、组开关、改名/移动/删组的交互（`CastPoolWidgets.kt:142`）。
 * ArkTS 是名义类型，`CastPoolView` 不能当「部分视图」传参，所以这里的 UiState
 * 直接把同样的字段列出来（字段名、语义与上游一致），类型本身来自
 * `CastPoolViewContract.ets`。
 *
 * 上游 `ExportTo(uri: Uri)` / `ImportFrom(uri: Uri)` 的 Android `Uri` 换成路径字符串
 * ——本地文件选择返回的是沙箱内路径，没有 `content://` 那种 URI 形态。
 */
import { RegexCastRule } from '../../data/repository/RegexCastRepository';
import { CastGroupRow, CastPoolRow } from '../../reader/cast/CastPoolModels';
import { PoolTreeRow } from '../../reader/cast/CastPoolTree';
import { CastOption, ExpandedPoolUi, GroupEditDialogState } from './CastPoolViewContract';

/**
 * 弹窗要编辑的那条规则（上游 `RegexCastRuleContract.kt:64 RegexCastRuleHolder`）。
 *
 * `isNew` 区分「新建」与「编辑某条」：新建那条 `RegexCastRule.id` 恒为 0，
 * 弹窗草稿按 holder 而不是按 id 记忆，两次新建的草稿才不会串在一起。
 */
export interface RegexCastRuleHolder {
  rule: RegexCastRule;
  isNew: boolean;
}

export function regexCastRuleHolder(rule: RegexCastRule, isNew: boolean): RegexCastRuleHolder {
  return { rule: rule, isNew: isNew };
}

/** 上游 `RegexCastRuleContract.kt:26-57 RegexCastRuleUiState`。 */
export interface RegexCastRuleUiState {
  pools: CastPoolRow[];
  groups: CastGroupRow[];
  rows: PoolTreeRow[];
  collapsedGroups: Set<string>;
  searchActive: boolean;
  searchQuery: string;
  dragTargetGroupId: string | undefined;
  dragSourceGroupId: string | undefined;
  expandedPools: ExpandedPoolUi[];
  /** 规则编辑弹窗（非空 = 打开中）。 */
  editTarget: RegexCastRuleHolder | undefined;
  /** 删除确认（规则）。 */
  deleteTarget: RegexCastRuleHolder | undefined;
  /** 分组新建/重命名对话框。 */
  groupDialog: GroupEditDialogState | undefined;
  /** 分组「移动到」对话框目标组 id。 */
  moveGroupTarget: string | undefined;
  /** 分组删除确认目标组 id。 */
  deleteGroupTarget: string | undefined;
  /** 弹窗里「声音池」「音色」「分组」三栏的候选。 */
  poolOptions: CastOption[];
  itemOptions: CastOption[];
  groupOptions: CastOption[];
  /**
   * 弹窗里「变声器」那一栏的候选：开头一条「不变声」（key 为空串），后面是启用的预设名。
   * 取自 `reader/cast/VoiceEffectStore` 的启用名列表，随 ShowCreate / ShowEdit / PickPool
   * 一起装载；写回落在 `regex_cast_rules.voiceEffect`。
   */
  effectOptions: CastOption[];
}

/** 上游 `RegexCastRuleUiState()` 默认值（各列表为空、各弹窗为 null）。 */
export function emptyRegexCastRuleUiState(): RegexCastRuleUiState {
  return {
    pools: [],
    groups: [],
    rows: [],
    collapsedGroups: new Set<string>(),
    searchActive: false,
    searchQuery: '',
    dragTargetGroupId: undefined,
    dragSourceGroupId: undefined,
    expandedPools: [],
    editTarget: undefined,
    deleteTarget: undefined,
    groupDialog: undefined,
    moveGroupTarget: undefined,
    deleteGroupTarget: undefined,
    poolOptions: [],
    itemOptions: [],
    groupOptions: [],
    effectOptions: []
  };
}

/** 上游 `RegexCastRuleContract.kt:69-127 RegexCastRuleIntent`（24 支）。 */
export type RegexCastRuleIntentKind =
  'Refresh' | 'ShowCreate' | 'ShowEdit' | 'DismissEdit' | 'Save' | 'PickPool' |
  'ShowDelete' | 'DismissDelete' | 'Delete' | 'RuleEnabled' | 'Query' |
  'ToggleSearch' | 'MoveItem' | 'SaveSortOrder' | 'ToggleGroup' | 'GroupEnabled' |
  'RenameGroup' | 'CreateGroup' | 'MoveGroup' | 'DeleteGroup' | 'DismissGroupDialog' |
  'ConfirmGroup' | 'ConfirmMoveGroup' | 'DismissMoveGroup' | 'DismissDeleteGroup' |
  'ConfirmDeleteGroup' | 'ExportTo' | 'ImportFrom';

export interface RegexCastRuleIntent {
  kind: RegexCastRuleIntentKind;
  /** 规则 id / 分组 id / 搜索词 / 导入导出路径 / `PickPool` 的 kind。 */
  textValue: string;
  /** `Save` 的规则对象。 */
  rule: RegexCastRule | undefined;
  /** `ShowEdit` / `ShowDelete` / `Delete` 的规则 id（上游 `Long`）。 */
  ruleId: number;
  /** `RuleEnabled` 的启用值。 */
  boolValue: boolean;
  /** `MoveItem` 的源下标。 */
  fromIndex: number;
  /** `MoveItem` 的目标下标。 */
  toIndex: number;
  /** `PickPool` 的 poolId。 */
  poolId: string;
  /** `PickPool` 要保留的 itemId。 */
  keepItemId: string;
  /** `GroupEnabled` 的启用值 / `ConfirmGroup` 的编辑 id 等分组场景的第二字符串槽。 */
  secondText: string;
}

function regexCastRuleIntent(kind: RegexCastRuleIntentKind): RegexCastRuleIntent {
  return {
    kind: kind,
    textValue: '',
    rule: undefined,
    ruleId: 0,
    boolValue: false,
    fromIndex: 0,
    toIndex: 0,
    poolId: '',
    keepItemId: '',
    secondText: ''
  };
}

export function regexCastRuleIntentRefresh(): RegexCastRuleIntent {
  return regexCastRuleIntent('Refresh');
}

export function regexCastRuleIntentShowCreate(): RegexCastRuleIntent {
  return regexCastRuleIntent('ShowCreate');
}

export function regexCastRuleIntentShowEdit(ruleId: number): RegexCastRuleIntent {
  const it = regexCastRuleIntent('ShowEdit');
  it.ruleId = ruleId;
  return it;
}

export function regexCastRuleIntentDismissEdit(): RegexCastRuleIntent {
  return regexCastRuleIntent('DismissEdit');
}

export function regexCastRuleIntentSave(rule: RegexCastRule): RegexCastRuleIntent {
  const it = regexCastRuleIntent('Save');
  it.rule = rule;
  return it;
}

/** 弹窗里换了「声音池选择」或「声音池」：下面那栏的候选跟着换。 */
export function regexCastRuleIntentPickPool(kind: string, poolId: string,
  keepItemId: string): RegexCastRuleIntent {
  const it = regexCastRuleIntent('PickPool');
  it.textValue = kind;
  it.poolId = poolId;
  it.keepItemId = keepItemId;
  return it;
}

export function regexCastRuleIntentShowDelete(ruleId: number): RegexCastRuleIntent {
  const it = regexCastRuleIntent('ShowDelete');
  it.ruleId = ruleId;
  return it;
}

export function regexCastRuleIntentDismissDelete(): RegexCastRuleIntent {
  return regexCastRuleIntent('DismissDelete');
}

export function regexCastRuleIntentDelete(ruleId: number): RegexCastRuleIntent {
  const it = regexCastRuleIntent('Delete');
  it.ruleId = ruleId;
  return it;
}

/** 列表卡片上的开关：池 id 就是规则 id 的字符串。 */
export function regexCastRuleIntentRuleEnabled(ruleId: string, enabled: boolean): RegexCastRuleIntent {
  const it = regexCastRuleIntent('RuleEnabled');
  it.textValue = ruleId;
  it.boolValue = enabled;
  return it;
}

export function regexCastRuleIntentQuery(text: string): RegexCastRuleIntent {
  const it = regexCastRuleIntent('Query');
  it.textValue = text;
  return it;
}

export function regexCastRuleIntentToggleSearch(): RegexCastRuleIntent {
  return regexCastRuleIntent('ToggleSearch');
}

/** 拖动过程中的一次挪动（绝对下标）；松手由 `SaveSortOrder` 落库。 */
export function regexCastRuleIntentMoveItem(from: number, to: number): RegexCastRuleIntent {
  const it = regexCastRuleIntent('MoveItem');
  it.fromIndex = from;
  it.toIndex = to;
  return it;
}

export function regexCastRuleIntentSaveSortOrder(): RegexCastRuleIntent {
  return regexCastRuleIntent('SaveSortOrder');
}

export function regexCastRuleIntentToggleGroup(groupId: string): RegexCastRuleIntent {
  const it = regexCastRuleIntent('ToggleGroup');
  it.textValue = groupId;
  return it;
}

export function regexCastRuleIntentGroupEnabled(groupId: string, enabled: boolean): RegexCastRuleIntent {
  const it = regexCastRuleIntent('GroupEnabled');
  it.textValue = groupId;
  it.boolValue = enabled;
  return it;
}

export function regexCastRuleIntentRenameGroup(groupId: string): RegexCastRuleIntent {
  const it = regexCastRuleIntent('RenameGroup');
  it.textValue = groupId;
  return it;
}

export function regexCastRuleIntentCreateGroup(parentId: string): RegexCastRuleIntent {
  const it = regexCastRuleIntent('CreateGroup');
  it.textValue = parentId;
  return it;
}

export function regexCastRuleIntentMoveGroup(groupId: string): RegexCastRuleIntent {
  const it = regexCastRuleIntent('MoveGroup');
  it.textValue = groupId;
  return it;
}

export function regexCastRuleIntentDeleteGroup(groupId: string): RegexCastRuleIntent {
  const it = regexCastRuleIntent('DeleteGroup');
  it.textValue = groupId;
  return it;
}

export function regexCastRuleIntentDismissGroupDialog(): RegexCastRuleIntent {
  return regexCastRuleIntent('DismissGroupDialog');
}

/** 上游 `ConfirmGroup(editingId: String?, parentId: String, name: String)`。 */
export function regexCastRuleIntentConfirmGroup(editingId: string | undefined, parentId: string,
  name: string): RegexCastRuleIntent {
  const it = regexCastRuleIntent('ConfirmGroup');
  it.textValue = name;
  it.secondText = parentId;
  if (editingId !== undefined) {
    it.poolId = editingId;
  }
  return it;
}

export function regexCastRuleIntentConfirmMoveGroup(id: string, parentId: string): RegexCastRuleIntent {
  const it = regexCastRuleIntent('ConfirmMoveGroup');
  it.textValue = id;
  it.secondText = parentId;
  return it;
}

export function regexCastRuleIntentDismissMoveGroup(): RegexCastRuleIntent {
  return regexCastRuleIntent('DismissMoveGroup');
}

export function regexCastRuleIntentDismissDeleteGroup(): RegexCastRuleIntent {
  return regexCastRuleIntent('DismissDeleteGroup');
}

export function regexCastRuleIntentConfirmDeleteGroup(id: string): RegexCastRuleIntent {
  const it = regexCastRuleIntent('ConfirmDeleteGroup');
  it.textValue = id;
  return it;
}

/** 把当前全部规则与分组写进用户选中的 .json（上游参数是 `Uri`，本地是路径）。 */
export function regexCastRuleIntentExportTo(path: string): RegexCastRuleIntent {
  const it = regexCastRuleIntent('ExportTo');
  it.textValue = path;
  return it;
}

/** 从用户选中的 .json 导入；只增不删，计数用 `ShowToast` 回报。 */
export function regexCastRuleIntentImportFrom(path: string): RegexCastRuleIntent {
  const it = regexCastRuleIntent('ImportFrom');
  it.textValue = path;
  return it;
}

/**
 * 上游 `RegexCastRuleContract.kt:130 RegexCastRuleEffect`（1 支）。
 * 一次性动作：文件选择结果与导入计数都不属于页面状态。
 */
export type RegexCastRuleEffectKind = 'ShowToast';

export interface RegexCastRuleEffect {
  kind: RegexCastRuleEffectKind;
  message: string;
}

export function regexCastRuleEffectShowToast(message: string): RegexCastRuleEffect {
  return { kind: 'ShowToast', message: message };
}
