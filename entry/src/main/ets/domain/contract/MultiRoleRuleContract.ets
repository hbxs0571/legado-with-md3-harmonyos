/**
 * 多角色朗读规则页的界面契约。
 *
 * 逐项对齐上游 ui/book/readaloud/cast/MultiRoleRuleContract.kt（240 行）：
 * 声音池按分组树渲染、分配表按角色列出音色、外部格式（TTS Server / multitts）导入需确认。
 *
 * 平台差异（均已在实现处注明理由）：
 * - 上游 `ExportPoolsTo(uri: Uri)` 的 Android Uri 换成路径字符串（本地文件选择返回沙箱路径）。
 * - 上游 `errorRes: Int?` 的字符串资源 id 换成资源语义键（文案由界面层映射）。
 * - 上游 `ImmutableList` / `ImmutableSet` 在 ArkTS 里用普通数组 / `Set`。
 */

import {
  CastMemberUi, ExpandedPoolUi, GroupEditDialogState, PoolEditDialogState
} from './CastPoolViewContract';
import { CastGroupRow, CastPoolRow } from '../../reader/cast/CastPoolModels';
import { PoolTreeRow } from '../../reader/cast/CastPoolTree';

/** 页签：声音池 / 分配表。 */
export enum CastTab {
  Pools = 0,
  Assignments = 1
}

/** 外部声音池文件的来源：解析器、根分组名、默认引擎包名都按它分岔。 */
export enum CastImportSource {
  TtsServer = 0,
  MultiTts = 1
}

// 声音池编辑对话框的类型与工厂定义在 CastPoolViewContract（两个池页共用同一份），此处直接复用。

/** 分配表行：配音角色 → 音色。 */
export interface CastAssignmentRowUi {
  characterId: string;
  name: string;
  poolLabel: string;
  voiceName: string;
  bookName: string;
  lineCount: number;
}

/** 导入确认页上的一个引擎候选：packageName 落库用，label 给人看。 */
export interface TtsEngineChoiceUi {
  packageName: string;
  label: string;
}

/** 引擎候选。 */
export function ttsEngineChoiceUi(packageName: string, label: string): TtsEngineChoiceUi {
  return { packageName: packageName, label: label };
}

/**
 * TTS Server / multitts 导入确认页要显示的数量（解析结果的去敏视图）。
 *
 * 两种外部格式落库要做的事一样，所以共用这一份预览与同一个确认对话框，
 * 只有 source 决定标题、引擎包名提示与落点根分组。
 */
export interface TtsServerPreviewUi {
  poolNames: string[];
  voiceCount: number;
  skippedEffects: number;
  skippedDisabled: number;
  source: CastImportSource;
}

/** 导入预览。 */
export function ttsServerPreviewUi(poolNames: string[], voiceCount: number,
  skippedEffects: number, skippedDisabled: number, source: CastImportSource): TtsServerPreviewUi {
  return {
    poolNames: poolNames,
    voiceCount: voiceCount,
    skippedEffects: skippedEffects,
    skippedDisabled: skippedDisabled,
    source: source
  };
}

/** 多角色朗读规则页的界面状态。 */
export interface MultiRoleRuleUiState {
  tab: CastTab;
  /** 全部声音池。 */
  pools: CastPoolRow[];
  /** 分组树（DFS 拉平、带 depth），池按 groupId + order 挂在下面。 */
  groups: CastGroupRow[];
  /** 页面实际渲染的行顺序，拖动改的就是它，松手时回写数据库。 */
  rows: PoolTreeRow[];
  /**
   * 拖动中：被拖行现在落在哪个「范围」里，松手就归入这个组（空串 = 未分组/根层）。
   * 未定义 = 没在拖，或落点非法（拖进自己/自己的子树）。界面用它高亮目标分组头。
   */
  dragTargetGroupId?: string;
  /**
   * 拖动中：被拖行出发前的父组（空串 = 未分组/根层）。和 dragTargetGroupId 一比
   * 就知道这一把是「放进某组」「拖出去」还是「只调顺序」，界面据此写落点提示。
   */
  dragSourceGroupId?: string;
  /** 收起的分组 id（空串 = 「未分组」段）。 */
  collapsedGroups: Set<string>;
  searchActive: boolean;
  searchQuery: string;
  editDialog?: PoolEditDialogState;
  deleteTarget?: CastPoolRow;
  /** 分组新建/重命名对话框（非空 = 打开中）。 */
  groupDialog?: GroupEditDialogState;
  /** 分组「移动到」对话框的目标组 id（非空 = 打开中）。 */
  moveGroupTarget?: string;
  /** 分组删除确认对话框的目标组 id（非空 = 打开中）。 */
  deleteGroupTarget?: string;
  /** 展开中的池（行内显示成员列表），支持同时展开多个，点开一个不把另一个顶掉。 */
  expandedPools: ExpandedPoolUi[];
  /** 「添加音色到池」对话框（非空 = 打开中，值 = 加进哪个池）。 */
  pickerPoolId?: string;
  pickerQuery: string;
  pickerCandidates: CastMemberUi[];
  assignments: CastAssignmentRowUi[];
  /**
   * 待确认的外部格式导入（非空 = 确认对话框打开中）。
   * 解析时就已剔掉音效，这里只带角色，所以对话框上的数字即用户最终会得到多少。
   */
  ttsServerPreview?: TtsServerPreviewUi;
  /** 导入的音色挂到哪个系统 TTS 引擎包名下（两种导出文件里都不带来源包名，只能让用户确认）。 */
  ttsServerEngine: string;
  /**
   * 手机上装着的系统 TTS 引擎，给导入确认页当候选：
   * 同一个作者有好几个分支（I·TTS Server / U·TTS Server），导出文件里都不带包名，
   * 猜错就会把音色挂到没装的那个引擎上，整池都不发声。
   */
  ttsServerEngineChoices: TtsEngineChoiceUi[];
}

/** 多角色朗读规则页的默认状态。 */
export function emptyMultiRoleRuleUiState(): MultiRoleRuleUiState {
  return {
    tab: CastTab.Pools,
    pools: [],
    groups: [],
    rows: [],
    collapsedGroups: new Set<string>(),
    searchActive: false,
    searchQuery: '',
    expandedPools: [],
    pickerQuery: '',
    pickerCandidates: [],
    assignments: [],
    ttsServerEngine: '',
    ttsServerEngineChoices: []
  };
}

/** 多角色朗读规则页的用户动作。 */
export interface MultiRoleRuleIntent {
  kind: string;
  /** 第一个字符串槽：池 id / 分组 id / 角色 id / 音色 id / 引擎包名 / 文本内容。 */
  textValue: string;
  /** 第二个字符串槽：SavePool 的 name、ConfirmGroupDialog 的 name、UpdateMemberQuery 的 query 等。 */
  secondText: string;
  /** 第三个字符串槽：SavePool 的 groupId、ConfirmGroupDialog 的 parentId。 */
  thirdText: string;
  /** 数值槽：MoveItem 的 from / to，以及 SwitchTab 的页签序号。 */
  numberValue: number;
  /** 第二数值槽：MoveItem 的 to。 */
  secondNumber: number;
  /** 布尔槽：SetGroupEnabled / SetPoolEnabled / ToggleMemberEnabled / SetSearch / TogglePickerSelection。 */
  boolValue: boolean;
}

function intent(kind: string, textValue: string = '', secondText: string = '', thirdText: string = '',
  numberValue: number = 0, secondNumber: number = 0, boolValue: boolean = false): MultiRoleRuleIntent {
  return {
    kind: kind,
    textValue: textValue,
    secondText: secondText,
    thirdText: thirdText,
    numberValue: numberValue,
    secondNumber: secondNumber,
    boolValue: boolValue
  };
}

export function multiRoleRuleIntentRefresh(): MultiRoleRuleIntent {
  return intent('Refresh');
}

export function multiRoleRuleIntentSwitchTab(tab: CastTab): MultiRoleRuleIntent {
  return intent('SwitchTab', '', '', '', tab);
}

export function multiRoleRuleIntentToggleGroup(group: string): MultiRoleRuleIntent {
  return intent('ToggleGroup', group);
}

export function multiRoleRuleIntentSetGroupEnabled(groupId: string, enabled: boolean): MultiRoleRuleIntent {
  return intent('SetGroupEnabled', groupId, '', '', 0, 0, enabled);
}

export function multiRoleRuleIntentSetSearch(active: boolean): MultiRoleRuleIntent {
  return intent('SetSearch', '', '', '', 0, 0, active);
}

export function multiRoleRuleIntentUpdateSearch(query: string): MultiRoleRuleIntent {
  return intent('UpdateSearch', query);
}

/** 长按拖动：先把行挪个位置，松手才落库（与书源/字典/标签规则页一致）。 */
export function multiRoleRuleIntentMoveItem(from: number, to: number): MultiRoleRuleIntent {
  return intent('MoveItem', '', '', '', from, to);
}

export function multiRoleRuleIntentSaveSortOrder(): MultiRoleRuleIntent {
  return intent('SaveSortOrder');
}

export function multiRoleRuleIntentShowCreateDialog(): MultiRoleRuleIntent {
  return intent('ShowCreateDialog');
}

export function multiRoleRuleIntentShowEditDialog(pool: CastPoolRow): MultiRoleRuleIntent {
  return intent('ShowEditDialog', pool.id, pool.name, pool.groupId);
}

export function multiRoleRuleIntentDismissDialog(): MultiRoleRuleIntent {
  return intent('DismissDialog');
}

export function multiRoleRuleIntentSavePool(editingId: string | undefined, name: string,
  groupId: string): MultiRoleRuleIntent {
  return intent('SavePool', editingId === undefined ? '' : editingId, name, groupId);
}

export function multiRoleRuleIntentSetPoolEnabled(poolId: string, enabled: boolean): MultiRoleRuleIntent {
  return intent('SetPoolEnabled', poolId, '', '', 0, 0, enabled);
}

export function multiRoleRuleIntentAskDeletePool(pool: CastPoolRow): MultiRoleRuleIntent {
  return intent('AskDeletePool', pool.id, pool.name, pool.groupId);
}

export function multiRoleRuleIntentDismissDelete(): MultiRoleRuleIntent {
  return intent('DismissDelete');
}

export function multiRoleRuleIntentConfirmDeletePool(poolId: string): MultiRoleRuleIntent {
  return intent('ConfirmDeletePool', poolId);
}

/** 分组：新建（parentId 空串 = 根层）/ 重命名 / 换父级 / 解散。 */
export function multiRoleRuleIntentShowCreateGroup(parentId: string = ''): MultiRoleRuleIntent {
  return intent('ShowCreateGroup', parentId);
}

export function multiRoleRuleIntentAskRenameGroup(groupId: string): MultiRoleRuleIntent {
  return intent('AskRenameGroup', groupId);
}

export function multiRoleRuleIntentDismissGroupDialog(): MultiRoleRuleIntent {
  return intent('DismissGroupDialog');
}

export function multiRoleRuleIntentConfirmGroupDialog(editingId: string | undefined, parentId: string,
  name: string): MultiRoleRuleIntent {
  return intent('ConfirmGroupDialog', editingId === undefined ? '' : editingId, name, parentId);
}

export function multiRoleRuleIntentAskMoveGroup(groupId: string): MultiRoleRuleIntent {
  return intent('AskMoveGroup', groupId);
}

export function multiRoleRuleIntentDismissMoveGroup(): MultiRoleRuleIntent {
  return intent('DismissMoveGroup');
}

export function multiRoleRuleIntentConfirmMoveGroup(groupId: string, newParentId: string): MultiRoleRuleIntent {
  return intent('ConfirmMoveGroup', groupId, newParentId);
}

export function multiRoleRuleIntentAskDeleteGroup(groupId: string): MultiRoleRuleIntent {
  return intent('AskDeleteGroup', groupId);
}

export function multiRoleRuleIntentDismissDeleteGroup(): MultiRoleRuleIntent {
  return intent('DismissDeleteGroup');
}

export function multiRoleRuleIntentConfirmDeleteGroup(groupId: string): MultiRoleRuleIntent {
  return intent('ConfirmDeleteGroup', groupId);
}

/** 池行展开/收起（行内成员列表），可同时展开多个。 */
export function multiRoleRuleIntentTogglePoolExpand(poolId: string): MultiRoleRuleIntent {
  return intent('TogglePoolExpand', poolId);
}

export function multiRoleRuleIntentUpdateMemberQuery(poolId: string, query: string): MultiRoleRuleIntent {
  return intent('UpdateMemberQuery', poolId, query);
}

/** 成员复选框 = 池内启用开关（勾上才会出现在分配角色音色菜单）。 */
export function multiRoleRuleIntentToggleMemberEnabled(poolId: string, voiceId: string,
  enabled: boolean): MultiRoleRuleIntent {
  return intent('ToggleMemberEnabled', poolId, voiceId, '', 0, 0, enabled);
}

/** 从池中移除该音色（行尾删除）。 */
export function multiRoleRuleIntentRemoveMember(poolId: string, voiceId: string): MultiRoleRuleIntent {
  return intent('RemoveMember', poolId, voiceId);
}

/** 添加音色到池（对话框勾选，保存才加入）；可同时展开多个池，所以要带上目标池。 */
export function multiRoleRuleIntentShowMemberPicker(poolId: string): MultiRoleRuleIntent {
  return intent('ShowMemberPicker', poolId);
}

export function multiRoleRuleIntentDismissMemberPicker(): MultiRoleRuleIntent {
  return intent('DismissMemberPicker');
}

export function multiRoleRuleIntentUpdatePickerQuery(query: string): MultiRoleRuleIntent {
  return intent('UpdatePickerQuery', query);
}

export function multiRoleRuleIntentTogglePickerSelection(voiceId: string, checked: boolean): MultiRoleRuleIntent {
  return intent('TogglePickerSelection', voiceId, '', '', 0, 0, checked);
}

export function multiRoleRuleIntentSaveMemberPicker(): MultiRoleRuleIntent {
  return intent('SaveMemberPicker');
}

/** 分配表：删除全局配音角色（连同其分配行，仅用于清理）。 */
export function multiRoleRuleIntentDeleteCharacter(characterId: string): MultiRoleRuleIntent {
  return intent('DeleteCharacter', characterId);
}

/**
 * 导入/导出弹窗的四个入口。选文件、写文件都在界面做（系统选择器结果回调），
 * 这里只发 Effect 让界面去弹系统选择器。
 */
export function multiRoleRuleIntentAskImportTtsServer(): MultiRoleRuleIntent {
  return intent('AskImportTtsServer');
}

export function multiRoleRuleIntentAskImportMultiTts(): MultiRoleRuleIntent {
  return intent('AskImportMultiTts');
}

export function multiRoleRuleIntentAskImportPools(): MultiRoleRuleIntent {
  return intent('AskImportPools');
}

export function multiRoleRuleIntentAskExportPools(): MultiRoleRuleIntent {
  return intent('AskExportPools');
}

/** TTS Server / multitts 列表文件内容（已读成文本，解析在 ViewModel）。 */
export function multiRoleRuleIntentTtsServerFileRead(text: string): MultiRoleRuleIntent {
  return intent('TtsServerFileRead', text);
}

export function multiRoleRuleIntentMultiTtsFileRead(text: string): MultiRoleRuleIntent {
  return intent('MultiTtsFileRead', text);
}

export function multiRoleRuleIntentUpdateTtsServerEngine(engine: string): MultiRoleRuleIntent {
  return intent('UpdateTtsServerEngine', engine);
}

export function multiRoleRuleIntentConfirmTtsServerImport(): MultiRoleRuleIntent {
  return intent('ConfirmTtsServerImport');
}

export function multiRoleRuleIntentDismissTtsServerImport(): MultiRoleRuleIntent {
  return intent('DismissTtsServerImport');
}

/** 自有格式声音池文件内容 / 导出目标路径。 */
export function multiRoleRuleIntentImportPoolsText(text: string): MultiRoleRuleIntent {
  return intent('ImportPoolsText', text);
}

export function multiRoleRuleIntentExportPoolsTo(uri: string): MultiRoleRuleIntent {
  return intent('ExportPoolsTo', uri);
}

/** 多角色朗读规则页的一次性副作用。 */
export interface MultiRoleRuleEffect {
  kind: string;
  message: string;
  fileName: string;
}

export function multiRoleRuleEffectShowToast(message: string): MultiRoleRuleEffect {
  return { kind: 'ShowToast', message: message, fileName: '' };
}

export function multiRoleRuleEffectOpenTtsServerPicker(): MultiRoleRuleEffect {
  return { kind: 'OpenTtsServerPicker', message: '', fileName: '' };
}

export function multiRoleRuleEffectOpenMultiTtsPicker(): MultiRoleRuleEffect {
  return { kind: 'OpenMultiTtsPicker', message: '', fileName: '' };
}

export function multiRoleRuleEffectOpenPoolsPicker(): MultiRoleRuleEffect {
  return { kind: 'OpenPoolsPicker', message: '', fileName: '' };
}

export function multiRoleRuleEffectSavePoolsTo(fileName: string): MultiRoleRuleEffect {
  return { kind: 'SavePoolsTo', message: '', fileName: fileName };
}
