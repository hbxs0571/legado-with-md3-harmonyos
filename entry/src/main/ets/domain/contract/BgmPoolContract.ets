/**
 * 背景音乐池页的界面契约。
 *
 * 逐项对齐上游 ui/book/readaloud/cast/BgmPoolContract.kt（181 行）：
 * 两页（音乐池 / 配乐库）、池与分组树复用角色声音池那一套、配乐库的导入/改名/音量/试听、
 * 淡入淡出开关，以及整个音乐池（含音频文件）的 zip 导入导出。
 *
 * 平台差异（均在此注明理由）：
 * - 上游 `FilesPicked(uris: List<Uri>)` / `ImportPackagePicked(uri: Uri)` /
 *   `ExportPackageTo(uri: Uri)` 的 Android Uri 换成沙箱路径字符串（本地文件选择返回路径）。
 * - 上游 `ImmutableList` / `ImmutableSet` 用普通数组 / `Set`。
 * - 池/分组/成员那部分字段与动作直接继承 CastPoolView，界面复用同一套部件。
 */

import {
  CastMemberUi, CastPoolView, ExpandedPoolUi, GroupEditDialogState, PoolEditDialogState
} from './CastPoolViewContract';
import { CastGroupRow, CastPoolRow } from '../../reader/cast/CastPoolModels';
import { PoolTreeRow } from '../../reader/cast/CastPoolTree';

/** 背景音乐池页的两页：音乐池（分组树 + 池）与配乐库（导入进来的音频）。 */
export enum BgmPoolTab {
  Pools = 0,
  Library = 1
}

/**
 * 一行配乐（配乐库里的一个文件副本）。
 *
 * missing = 库里还有记录但副本文件已经不在了（用户清了数据目录）；这种行不能播，
 * 只能删掉。池里的成员（CastMemberUi）按 id 回到这里取路径与丢失标记。
 */
export interface BgmTrackUi {
  id: string;
  name: string;
  subtitle: string;
  enabled: boolean;
  missing: boolean;
  /** 副本绝对路径，播放按钮直接喂给播放器，省一次查库。 */
  path: string;
  /** 这条配乐自身的音量（0–1）；场景还能再压一档。 */
  volume: number;
}

/** 配乐行。 */
export function bgmTrackUi(id: string, name: string, subtitle: string, enabled: boolean,
  missing: boolean, path: string, volume: number = 1): BgmTrackUi {
  return {
    id: id, name: name, subtitle: subtitle, enabled: enabled,
    missing: missing, path: path, volume: volume
  };
}

/**
 * 背景音乐池页状态。
 *
 * 树/池/拖动那部分字段与角色声音池完全同构，所以直接继承 CastPoolView，
 * 界面复用同一套部件；下面多出来的只有配乐库、试听和淡入淡出开关。
 */
export interface BgmPoolUiState extends CastPoolView {
  loading: boolean;
  editDialog?: PoolEditDialogState;
  deleteTarget?: CastPoolRow;
  groupDialog?: GroupEditDialogState;
  moveGroupTarget?: string;
  deleteGroupTarget?: string;
  /** 「添加配乐到池」对话框（非空 = 打开中，值 = 加进哪个池）。 */
  pickerPoolId?: string;
  pickerQuery: string;
  pickerCandidates: CastMemberUi[];
  /** 配乐库（导入进来的音频副本）。 */
  tracks: BgmTrackUi[];
  /** 当前显示哪一页：音乐池 / 配乐库。 */
  selectedTab: BgmPoolTab;
  trackDeleteTarget?: BgmTrackUi;
  /** 正在改音量的配乐（弹窗），未定义 = 没开。 */
  trackVolumeTarget?: BgmTrackUi;
  /** 正在改名的配乐（弹窗），未定义 = 没开。 */
  trackRenameTarget?: BgmTrackUi;
  /** 正在试听的配乐 id，未定义 = 没在放。界面据此切播放/停止图标。 */
  playingId?: string;
  /** 淡入淡出开关（切场景时用）。 */
  fadeIn: boolean;
  fadeOut: boolean;
}

/** 背景音乐池页的默认状态。 */
export function emptyBgmPoolUiState(): BgmPoolUiState {
  return {
    loading: true,
    pools: [],
    groups: [],
    rows: [],
    collapsedGroups: new Set<string>(),
    searchActive: false,
    searchQuery: '',
    dragTargetGroupId: undefined,
    dragSourceGroupId: undefined,
    expandedPools: [],
    pickerQuery: '',
    pickerCandidates: [],
    tracks: [],
    selectedTab: BgmPoolTab.Pools,
    fadeIn: true,
    fadeOut: true
  };
}

/**
 * 池/分组/成员那部分意图与角色声音池一一对应（界面共用一套部件，动作也必须同名同义），
 * 后面才是背景音乐特有的：配乐库、试听、淡入淡出。
 */
export interface BgmPoolIntent {
  kind: string;
  /** 第一个字符串槽：池 id / 分组 id / 配乐 id / 查询词 / 新名字。 */
  textValue: string;
  /** 第二个字符串槽：SavePool 的 name、ConfirmGroupDialog 的 name、UpdateMemberQuery 的 query。 */
  secondText: string;
  /** 第三个字符串槽：SavePool 的 groupId、ConfirmGroupDialog 的 parentId、ConfirmMoveGroup 的新父级。 */
  thirdText: string;
  /** 数值槽：MoveItem 的 from、SelectTab 的页签序号。 */
  numberValue: number;
  /** 第二数值槽：MoveItem 的 to。 */
  secondNumber: number;
  /** 布尔槽：SetGroupEnabled / SetPoolEnabled / ToggleMemberEnabled / SetSearch / SetTrackEnabled / SetFadeIn / SetFadeOut。 */
  boolValue: boolean;
  /** 数值槽（小数）：SetTrackVolume 的音量 0–1。 */
  volumeValue: number;
  /** 选中的文件路径列表：FilesPicked。 */
  paths: string[];
}

function intent(kind: string, textValue: string = '', secondText: string = '', thirdText: string = '',
  numberValue: number = 0, secondNumber: number = 0, boolValue: boolean = false): BgmPoolIntent {
  return {
    kind: kind,
    textValue: textValue,
    secondText: secondText,
    thirdText: thirdText,
    numberValue: numberValue,
    secondNumber: secondNumber,
    boolValue: boolValue,
    volumeValue: 1,
    paths: []
  };
}

/** 顶部两页切换：音乐池 / 配乐库。 */
export function bgmPoolIntentSelectTab(tab: BgmPoolTab): BgmPoolIntent {
  return intent('SelectTab', '', '', '', tab);
}

export function bgmPoolIntentRefresh(): BgmPoolIntent {
  return intent('Refresh');
}

export function bgmPoolIntentToggleGroup(group: string): BgmPoolIntent {
  return intent('ToggleGroup', group);
}

export function bgmPoolIntentSetGroupEnabled(groupId: string, enabled: boolean): BgmPoolIntent {
  return intent('SetGroupEnabled', groupId, '', '', 0, 0, enabled);
}

export function bgmPoolIntentSetSearch(active: boolean): BgmPoolIntent {
  return intent('SetSearch', '', '', '', 0, 0, active);
}

export function bgmPoolIntentUpdateSearch(query: string): BgmPoolIntent {
  return intent('UpdateSearch', query);
}

/** 长按拖动：先挪位置，松手才落库（与角色声音池一致）。 */
export function bgmPoolIntentMoveItem(from: number, to: number): BgmPoolIntent {
  return intent('MoveItem', '', '', '', from, to);
}

export function bgmPoolIntentSaveSortOrder(): BgmPoolIntent {
  return intent('SaveSortOrder');
}

export function bgmPoolIntentShowCreateDialog(): BgmPoolIntent {
  return intent('ShowCreateDialog');
}

export function bgmPoolIntentShowEditDialog(pool: CastPoolRow): BgmPoolIntent {
  return intent('ShowEditDialog', pool.id, pool.name, pool.groupId);
}

export function bgmPoolIntentDismissDialog(): BgmPoolIntent {
  return intent('DismissDialog');
}

export function bgmPoolIntentSavePool(editingId: string | undefined, name: string,
  groupId: string): BgmPoolIntent {
  return intent('SavePool', editingId === undefined ? '' : editingId, name, groupId);
}

export function bgmPoolIntentSetPoolEnabled(poolId: string, enabled: boolean): BgmPoolIntent {
  return intent('SetPoolEnabled', poolId, '', '', 0, 0, enabled);
}

export function bgmPoolIntentAskDeletePool(pool: CastPoolRow): BgmPoolIntent {
  return intent('AskDeletePool', pool.id, pool.name, pool.groupId);
}

export function bgmPoolIntentDismissDelete(): BgmPoolIntent {
  return intent('DismissDelete');
}

export function bgmPoolIntentConfirmDeletePool(poolId: string): BgmPoolIntent {
  return intent('ConfirmDeletePool', poolId);
}

export function bgmPoolIntentShowCreateGroup(parentId: string = ''): BgmPoolIntent {
  return intent('ShowCreateGroup', parentId);
}

export function bgmPoolIntentAskRenameGroup(groupId: string): BgmPoolIntent {
  return intent('AskRenameGroup', groupId);
}

export function bgmPoolIntentDismissGroupDialog(): BgmPoolIntent {
  return intent('DismissGroupDialog');
}

export function bgmPoolIntentConfirmGroupDialog(editingId: string | undefined, parentId: string,
  name: string): BgmPoolIntent {
  return intent('ConfirmGroupDialog', editingId === undefined ? '' : editingId, name, parentId);
}

export function bgmPoolIntentAskMoveGroup(groupId: string): BgmPoolIntent {
  return intent('AskMoveGroup', groupId);
}

export function bgmPoolIntentDismissMoveGroup(): BgmPoolIntent {
  return intent('DismissMoveGroup');
}

export function bgmPoolIntentConfirmMoveGroup(groupId: string, newParentId: string): BgmPoolIntent {
  return intent('ConfirmMoveGroup', groupId, newParentId);
}

export function bgmPoolIntentAskDeleteGroup(groupId: string): BgmPoolIntent {
  return intent('AskDeleteGroup', groupId);
}

export function bgmPoolIntentDismissDeleteGroup(): BgmPoolIntent {
  return intent('DismissDeleteGroup');
}

export function bgmPoolIntentConfirmDeleteGroup(groupId: string): BgmPoolIntent {
  return intent('ConfirmDeleteGroup', groupId);
}

export function bgmPoolIntentTogglePoolExpand(poolId: string): BgmPoolIntent {
  return intent('TogglePoolExpand', poolId);
}

export function bgmPoolIntentUpdateMemberQuery(poolId: string, query: string): BgmPoolIntent {
  return intent('UpdateMemberQuery', poolId, query);
}

export function bgmPoolIntentToggleMemberEnabled(poolId: string, trackId: string,
  enabled: boolean): BgmPoolIntent {
  return intent('ToggleMemberEnabled', poolId, trackId, '', 0, 0, enabled);
}

export function bgmPoolIntentRemoveMember(poolId: string, trackId: string): BgmPoolIntent {
  return intent('RemoveMember', poolId, trackId);
}

/** 可同时展开多个池，加成员的对话框要指明进哪个池。 */
export function bgmPoolIntentShowMemberPicker(poolId: string): BgmPoolIntent {
  return intent('ShowMemberPicker', poolId);
}

export function bgmPoolIntentDismissMemberPicker(): BgmPoolIntent {
  return intent('DismissMemberPicker');
}

export function bgmPoolIntentUpdatePickerQuery(query: string): BgmPoolIntent {
  return intent('UpdatePickerQuery', query);
}

export function bgmPoolIntentTogglePickerSelection(trackId: string, checked: boolean): BgmPoolIntent {
  return intent('TogglePickerSelection', trackId, '', '', 0, 0, checked);
}

export function bgmPoolIntentSaveMemberPicker(): BgmPoolIntent {
  return intent('SaveMemberPicker');
}

/** 配乐库：导入、开关、删除。 */
export function bgmPoolIntentAskImport(): BgmPoolIntent {
  return intent('AskImport');
}

/** 上游 `uris: List<Uri>` → 本地沙箱路径列表。 */
export function bgmPoolIntentFilesPicked(paths: string[]): BgmPoolIntent {
  const it = intent('FilesPicked');
  it.paths = paths;
  return it;
}

export function bgmPoolIntentSetTrackEnabled(id: string, enabled: boolean): BgmPoolIntent {
  return intent('SetTrackEnabled', id, '', '', 0, 0, enabled);
}

/** 这条导入配乐自身的音量（0–1），场景音量再乘在它上面。 */
export function bgmPoolIntentSetTrackVolume(id: string, volume: number): BgmPoolIntent {
  const it = intent('SetTrackVolume', id);
  it.volumeValue = volume;
  return it;
}

export function bgmPoolIntentAskTrackVolume(id: string): BgmPoolIntent {
  return intent('AskTrackVolume', id);
}

export function bgmPoolIntentDismissTrackVolume(): BgmPoolIntent {
  return intent('DismissTrackVolume');
}

export function bgmPoolIntentAskDeleteTrack(id: string): BgmPoolIntent {
  return intent('AskDeleteTrack', id);
}

export function bgmPoolIntentDismissTrackDelete(): BgmPoolIntent {
  return intent('DismissTrackDelete');
}

export function bgmPoolIntentConfirmDeleteTrack(id: string): BgmPoolIntent {
  return intent('ConfirmDeleteTrack', id);
}

/**
 * 改这条导入配乐的显示名。空名与重名会被 BgmPoolStore.renameTrack 判非法
 * （场景标记按名字引用曲目，重名会指错），界面提示而不写库。
 */
export function bgmPoolIntentAskRenameTrack(id: string): BgmPoolIntent {
  return intent('AskRenameTrack', id);
}

export function bgmPoolIntentDismissTrackRename(): BgmPoolIntent {
  return intent('DismissTrackRename');
}

export function bgmPoolIntentConfirmRenameTrack(id: string, name: string): BgmPoolIntent {
  return intent('ConfirmRenameTrack', id, name);
}

/** 行尾播放按钮：正在放这条就停，否则换它。 */
export function bgmPoolIntentPlayToggle(id: string): BgmPoolIntent {
  return intent('PlayToggle', id);
}

/** 播放器自己放完了，界面回来把图标复位。 */
export function bgmPoolIntentPlayFinished(): BgmPoolIntent {
  return intent('PlayFinished');
}

export function bgmPoolIntentSetFadeIn(enabled: boolean): BgmPoolIntent {
  return intent('SetFadeIn', '', '', '', 0, 0, enabled);
}

export function bgmPoolIntentSetFadeOut(enabled: boolean): BgmPoolIntent {
  return intent('SetFadeOut', '', '', '', 0, 0, enabled);
}

/**
 * 右上角「导入/导出」：整个背景音乐池（分组树 + 池 + 配乐 + 归属）连音频文件一起打包带走。
 *
 * zip 的格式只由 BgmPoolTransfer 一处实现：AskExportPackage 让 VM 发一个带建议文件名的
 * 保存效果，界面用系统保存选择器拿到路径交回 ExportPackageTo；AskImportPackage 同理，
 * 选回来的路径交给 ImportPackagePicked 解包。界面全程不认识包内部结构。
 */
export function bgmPoolIntentAskImportPackage(): BgmPoolIntent {
  return intent('AskImportPackage');
}

export function bgmPoolIntentAskExportPackage(): BgmPoolIntent {
  return intent('AskExportPackage');
}

/** 上游 `uri: Uri` → 本地沙箱路径字符串。 */
export function bgmPoolIntentImportPackagePicked(path: string): BgmPoolIntent {
  return intent('ImportPackagePicked', path);
}

/** 上游 `uri: Uri` → 本地沙箱路径字符串。 */
export function bgmPoolIntentExportPackageTo(path: string): BgmPoolIntent {
  return intent('ExportPackageTo', path);
}

/** 背景音乐池页的一次性副作用。 */
export interface BgmPoolEffect {
  kind: string;
  message: string;
  /** SavePackageTo 的建议文件名。 */
  fileName: string;
  /** Play 的配乐 id 与副本路径。 */
  trackId: string;
  path: string;
  /** Play 的音量 0–1。 */
  volume: number;
}

export function bgmPoolEffectShowToast(message: string): BgmPoolEffect {
  return { kind: 'ShowToast', message: message, fileName: '', trackId: '', path: '', volume: 1 };
}

export function bgmPoolEffectOpenFilePicker(): BgmPoolEffect {
  return { kind: 'OpenFilePicker', message: '', fileName: '', trackId: '', path: '', volume: 1 };
}

/** 选一个音乐包（zip）导进来；与「导入音频」的多个文件选择是两个契约。 */
export function bgmPoolEffectOpenPackagePicker(): BgmPoolEffect {
  return { kind: 'OpenPackagePicker', message: '', fileName: '', trackId: '', path: '', volume: 1 };
}

/** 让用户挑保存位置（系统保存选择器），fileName 是建议文件名。 */
export function bgmPoolEffectSavePackageTo(fileName: string): BgmPoolEffect {
  return { kind: 'SavePackageTo', message: '', fileName: fileName, trackId: '', path: '', volume: 1 };
}

export function bgmPoolEffectPlay(id: string, path: string, volume: number): BgmPoolEffect {
  return { kind: 'Play', message: '', fileName: '', trackId: id, path: path, volume: volume };
}

export function bgmPoolEffectStop(): BgmPoolEffect {
  return { kind: 'Stop', message: '', fileName: '', trackId: '', path: '', volume: 1 };
}
