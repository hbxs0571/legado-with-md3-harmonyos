/**
 * 背景音乐池页状态容器。
 *
 * 逐项对齐上游 `ui/book/readaloud/cast/BgmPoolViewModel.kt`（606 行）：
 *   - 上游 `init { refreshPools(); refreshTracks(); ... }`，本地 `initialize()` 后立刻拉一次全量；
 *   - 上游 `execute { ... }` 是「后台执行」，本地用 `enqueue()` 串行链表达：所有读写按调用顺序
 *     执行，异常只记日志不外抛；
 *   - `AskRenameGroup` / `AskTrackVolume` / `AskRenameTrack` / `AskDeleteTrack` / `PlayToggle`
 *     都先在**当前状态里按 id 找**，找不到就整支不生效（上游 `firstOrNull { ... } ?: return`）；
 *   - `ConfirmMoveGroup` 不判返回值、不提示（上游原样如此）；
 *   - `ConfirmGroupDialog` 无论成败末尾都 `refreshPools()`（把库里的真实名字刷回来）。
 *
 * 与上游的一处结构差异：上游 `ExportPackageTo(uri)` / `ImportPackagePicked(uri)` 的 uri 来自
 * SAF，本地是 `picker.DocumentViewPicker`，所以路径由页面选好后再发意图，容器只负责打包 /
 * 解包 / 落库（分工与上游一致：VM 不碰选择器）。
 */

import { Context } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import {
  BgmPoolEffect,
  BgmPoolIntent,
  BgmPoolTab,
  BgmPoolUiState,
  BgmTrackUi,
  bgmPoolEffectOpenFilePicker,
  bgmPoolEffectOpenPackagePicker,
  bgmPoolEffectPlay,
  bgmPoolEffectSavePackageTo,
  bgmPoolEffectShowToast,
  bgmPoolEffectStop,
  bgmTrackUi,
  emptyBgmPoolUiState
} from '../domain/contract/BgmPoolContract';
import {
  CastMemberUi,
  ExpandedPoolUi,
  GroupEditDialogState,
  PoolEditDialogState,
  castMemberUi,
  groupEditDialogState,
  poolEditDialogState,
  withExpandedPool
} from '../domain/contract/CastPoolViewContract';
import { CastGroupRow, CastPoolRow, castPoolRow } from '../reader/cast/CastPoolModels';
import {
  PoolSavePlan,
  PoolTreeRow,
  UNGROUPED_ID,
  buildPoolTreeRows,
  dropParentOf,
  poolTreeRow,
  savePlan
} from '../reader/cast/CastPoolTree';
import { BgmImportResult, BgmPoolStore } from '../reader/cast/BgmPoolStore';
import { BgmPoolTransfer, BgmTransferSummary } from '../reader/cast/BgmPoolTransfer';
import { BgmTrack } from '../data/repository/BgmPoolRepository';
import { Strings } from '../lib/Strings';

/** CreateDocument 的建议文件名（上游 `BgmPoolViewModel.EXPORT_FILE_NAME`）。 */
const EXPORT_FILE_NAME: string = 'bgm_pools.zip';

/** 可变的界面状态实现，字段与契约接口逐项对应。 */
export class BgmPoolUiStateModel implements BgmPoolUiState {
  pools: CastPoolRow[] = [];
  groups: CastGroupRow[] = [];
  rows: PoolTreeRow[] = [];
  collapsedGroups: Set<string> = new Set<string>();
  searchActive: boolean = false;
  searchQuery: string = '';
  // 契约里这几项是「类型含 undefined 的必需字段」，不是可选属性，
  // 所以这里不能用 `?`，否则 ArkTS 判实现类没满足接口。
  dragTargetGroupId: string | undefined = undefined;
  dragSourceGroupId: string | undefined = undefined;
  expandedPools: ExpandedPoolUi[] = [];
  loading: boolean = true;
  editDialog: PoolEditDialogState | undefined = undefined;
  deleteTarget: CastPoolRow | undefined = undefined;
  groupDialog: GroupEditDialogState | undefined = undefined;
  moveGroupTarget: string | undefined = undefined;
  deleteGroupTarget: string | undefined = undefined;
  pickerPoolId: string | undefined = undefined;
  pickerQuery: string = '';
  pickerCandidates: CastMemberUi[] = [];
  tracks: BgmTrackUi[] = [];
  selectedTab: BgmPoolTab = BgmPoolTab.Pools;
  trackDeleteTarget: BgmTrackUi | undefined = undefined;
  trackVolumeTarget: BgmTrackUi | undefined = undefined;
  trackRenameTarget: BgmTrackUi | undefined = undefined;
  playingId: string | undefined = undefined;
  fadeIn: boolean = true;
  fadeOut: boolean = true;

  constructor(state?: BgmPoolUiState) {
    if (state === undefined) {
      return;
    }
    this.pools = BgmPoolUiStateModel.copyPools(state.pools);
    this.groups = BgmPoolUiStateModel.copyGroups(state.groups);
    this.rows = BgmPoolUiStateModel.copyRows(state.rows);
    this.collapsedGroups = new Set<string>(state.collapsedGroups);
    this.searchActive = state.searchActive;
    this.searchQuery = state.searchQuery;
    const dragTarget: string | undefined = state.dragTargetGroupId;
    this.dragTargetGroupId = dragTarget;
    const dragSource: string | undefined = state.dragSourceGroupId;
    this.dragSourceGroupId = dragSource;
    this.expandedPools = BgmPoolUiStateModel.copyExpanded(state.expandedPools);
    this.loading = state.loading;
    this.editDialog = BgmPoolUiStateModel.copyPoolDialog(state.editDialog);
    this.deleteTarget = BgmPoolUiStateModel.copyPool(state.deleteTarget);
    this.groupDialog = BgmPoolUiStateModel.copyGroupDialog(state.groupDialog);
    const moveTarget: string | undefined = state.moveGroupTarget;
    this.moveGroupTarget = moveTarget;
    const deleteGroup: string | undefined = state.deleteGroupTarget;
    this.deleteGroupTarget = deleteGroup;
    const picker: string | undefined = state.pickerPoolId;
    this.pickerPoolId = picker;
    this.pickerQuery = state.pickerQuery;
    this.pickerCandidates = BgmPoolUiStateModel.copyMembers(state.pickerCandidates);
    this.tracks = BgmPoolUiStateModel.copyTracks(state.tracks);
    this.selectedTab = state.selectedTab;
    this.trackDeleteTarget = BgmPoolUiStateModel.copyTrack(state.trackDeleteTarget);
    this.trackVolumeTarget = BgmPoolUiStateModel.copyTrack(state.trackVolumeTarget);
    this.trackRenameTarget = BgmPoolUiStateModel.copyTrack(state.trackRenameTarget);
    const playing: string | undefined = state.playingId;
    this.playingId = playing;
    this.fadeIn = state.fadeIn;
    this.fadeOut = state.fadeOut;
  }

  /** 深拷贝：状态快照不能与调用方共享引用。 */
  clone(): BgmPoolUiStateModel {
    return new BgmPoolUiStateModel(this);
  }

  static copyPools(pools: CastPoolRow[]): CastPoolRow[] {
    return pools.map((pool: CastPoolRow): CastPoolRow => {
      return castPoolRow(pool.id, pool.name, pool.groupId, pool.groupName, pool.order,
        pool.enabled, pool.groupEnabled, pool.isDefault, pool.total, pool.enabledCount,
        pool.subtitle);
    });
  }

  static copyPool(pool: CastPoolRow | undefined): CastPoolRow | undefined {
    if (pool === undefined) {
      return undefined;
    }
    return castPoolRow(pool.id, pool.name, pool.groupId, pool.groupName, pool.order,
      pool.enabled, pool.groupEnabled, pool.isDefault, pool.total, pool.enabledCount,
      pool.subtitle);
  }

  static copyGroups(groups: CastGroupRow[]): CastGroupRow[] {
    return groups.map((group: CastGroupRow): CastGroupRow => {
      return {
        id: group.id,
        name: group.name,
        parentId: group.parentId,
        path: group.path,
        depth: group.depth,
        order: group.order,
        enabled: group.enabled,
        usable: group.usable
      };
    });
  }

  /**
   * 逐行复制。
   *
   * `group` / `pool` 是只读行模型，每次 `refreshPools()` 都整批重建、不会被就地改写，
   * 所以快照共享这两个引用是安全的；行对象本身必须重建，否则页面改 `state.rows`
   * 会连带改到容器手里的那一份。
   */
  static copyRows(rows: PoolTreeRow[]): PoolTreeRow[] {
    return rows.map((row: PoolTreeRow): PoolTreeRow => {
      return poolTreeRow(row.key, row.groupId, row.isGroup, row.isUngroupedHeader, row.depth,
        row.title, row.group, row.pool);
    });
  }

  static copyExpanded(pools: ExpandedPoolUi[]): ExpandedPoolUi[] {
    return pools.map((item: ExpandedPoolUi): ExpandedPoolUi => {
      return {
        poolId: item.poolId,
        members: BgmPoolUiStateModel.copyMembers(item.members),
        memberQuery: item.memberQuery
      };
    });
  }

  static copyMembers(members: CastMemberUi[]): CastMemberUi[] {
    return members.map((member: CastMemberUi): CastMemberUi => {
      return castMemberUi(member.voiceId, member.displayName, member.engineName, member.checked);
    });
  }

  static copyTracks(tracks: BgmTrackUi[]): BgmTrackUi[] {
    return tracks.map((track: BgmTrackUi): BgmTrackUi => {
      return bgmTrackUi(track.id, track.name, track.subtitle, track.enabled, track.missing,
        track.path, track.volume);
    });
  }

  static copyTrack(track: BgmTrackUi | undefined): BgmTrackUi | undefined {
    if (track === undefined) {
      return undefined;
    }
    return bgmTrackUi(track.id, track.name, track.subtitle, track.enabled, track.missing,
      track.path, track.volume);
  }

  static copyPoolDialog(dialog: PoolEditDialogState | undefined): PoolEditDialogState | undefined {
    if (dialog === undefined) {
      return undefined;
    }
    const editing: string | undefined = dialog.editingId;
    const result: PoolEditDialogState = poolEditDialogState(editing, dialog.name, dialog.groupId);
    const errorKey: string | undefined = dialog.errorResKey;
    result.errorResKey = errorKey;
    return result;
  }

  static copyGroupDialog(dialog: GroupEditDialogState | undefined): GroupEditDialogState | undefined {
    if (dialog === undefined) {
      return undefined;
    }
    const editing: string | undefined = dialog.editingId;
    const result: GroupEditDialogState = groupEditDialogState(editing, dialog.parentId, dialog.name);
    const errorKey: string | undefined = dialog.errorResKey;
    result.errorResKey = errorKey;
    return result;
  }
}

export class BgmPoolViewModel {
  private state: BgmPoolUiStateModel = new BgmPoolUiStateModel(emptyBgmPoolUiState());
  private stateSink: ((state: BgmPoolUiState) => void) | undefined = undefined;
  private effectSink: ((effect: BgmPoolEffect) => void) | undefined = undefined;
  private contextValue: Context | undefined = undefined;
  private disposed: boolean = false;
  private initialized: boolean = false;
  /** 串行任务链：所有读写按调用顺序执行，避免并发写同一张表。 */
  private taskChain: Promise<void> = Promise.resolve();

  /** 上游 `draggedKey`：松手时用它算整表槽位。 */
  private draggedKey: string | undefined = undefined;

  bindStateSink(sink: (state: BgmPoolUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: BgmPoolEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): BgmPoolUiState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.effectSink = undefined;
  }

  /** 幂等初始化：首次拉一次全量（对齐上游 `init` 的两段 refresh）。 */
  initialize(context: Context): void {
    this.contextValue = context;
    const first: boolean = !this.initialized;
    this.initialized = true;
    if (first) {
      this.enqueue(async (): Promise<void> => {
        await this.refreshPools();
        await this.refreshTracks();
      });
    }
  }

  onIntent(intent: BgmPoolIntent): void {
    switch (intent.kind) {
      case 'SelectTab': {
        const tab: BgmPoolTab = intent.numberValue === 1 ? BgmPoolTab.Library : BgmPoolTab.Pools;
        this.mutate((): void => {
          this.state.selectedTab = tab;
        });
        break;
      }
      case 'Refresh':
        this.enqueue(async (): Promise<void> => {
          await this.refreshPools();
          await this.refreshTracks();
          const expanded: ExpandedPoolUi[] = this.state.expandedPools;
          for (let index = 0; index < expanded.length; index++) {
            const item = expanded[index];
            if (item !== undefined) {
              await this.refreshMembers(item.poolId);
            }
          }
        });
        break;
      case 'ToggleGroup': {
        const groupId: string = intent.textValue;
        const collapsed: Set<string> = new Set<string>(this.state.collapsedGroups);
        if (collapsed.has(groupId)) {
          collapsed.delete(groupId);
        } else {
          collapsed.add(groupId);
        }
        this.mutate((): void => {
          this.state.collapsedGroups = collapsed;
          this.state.rows = this.buildRows(this.state.searchQuery);
        });
        break;
      }
      case 'SetSearch': {
        // 上游：关掉搜索时清空关键词，打开时沿用上次的词。
        const query: string = intent.boolValue ? this.state.searchQuery : '';
        this.mutate((): void => {
          this.state.searchActive = intent.boolValue;
          this.state.searchQuery = query;
          this.state.rows = this.buildRows(query);
        });
        break;
      }
      case 'UpdateSearch': {
        const query: string = intent.textValue;
        this.mutate((): void => {
          this.state.searchQuery = query;
          // 上游 buildRows 传的是 trim 过的词，而状态里存原样（输入框要保留空格）。
          this.state.rows = this.buildRows(query.trim());
        });
        break;
      }
      case 'MoveItem':
        this.moveItem(intent.numberValue, intent.secondNumber);
        break;
      case 'SaveSortOrder':
        this.enqueue(async (): Promise<void> => {
          await this.saveSortOrder();
          await this.refreshPools();
        });
        break;
      case 'ShowCreateDialog':
        this.mutate((): void => {
          this.state.editDialog = poolEditDialogState(undefined, '', UNGROUPED_ID);
        });
        break;
      case 'ShowEditDialog':
        this.mutate((): void => {
          this.state.editDialog = poolEditDialogState(intent.textValue, intent.secondText,
            intent.thirdText);
        });
        break;
      case 'DismissDialog':
        this.mutate((): void => {
          this.state.editDialog = undefined;
        });
        break;
      case 'SavePool': {
        const editingId: string = intent.textValue;
        const name: string = intent.secondText;
        const groupId: string = intent.thirdText;
        this.enqueue(async (): Promise<void> => {
          const ok: boolean = editingId.length === 0
            ? await BgmPoolStore.createPool(this.context(), name, groupId)
            : await BgmPoolStore.updatePool(this.context(), editingId, name, groupId);
          if (ok) {
            this.mutate((): void => {
              this.state.editDialog = undefined;
            });
            await this.refreshPools();
          } else {
            this.mutate((): void => {
              const dialog: PoolEditDialogState | undefined = this.state.editDialog;
              if (dialog !== undefined) {
                dialog.errorResKey = 'cast_pool_name_invalid';
              }
            });
          }
        });
        break;
      }
      case 'SetPoolEnabled': {
        const poolId: string = intent.textValue;
        const enabled: boolean = intent.boolValue;
        this.enqueue(async (): Promise<void> => {
          await BgmPoolStore.setPoolEnabled(this.context(), poolId, enabled);
          await this.refreshPools();
        });
        break;
      }
      case 'SetGroupEnabled': {
        const groupId: string = intent.textValue;
        const enabled: boolean = intent.boolValue;
        this.enqueue(async (): Promise<void> => {
          await BgmPoolStore.setGroupEnabled(this.context(), groupId, enabled);
          await this.refreshPools();
        });
        break;
      }
      case 'AskDeletePool':
        this.mutate((): void => {
          this.state.deleteTarget = this.poolOf(intent.textValue, intent.secondText,
            intent.thirdText);
        });
        break;
      case 'DismissDelete':
        this.mutate((): void => {
          this.state.deleteTarget = undefined;
        });
        break;
      case 'ConfirmDeletePool': {
        const poolId: string = intent.textValue;
        this.enqueue(async (): Promise<void> => {
          await BgmPoolStore.deletePool(this.context(), poolId);
          this.mutate((): void => {
            this.state.deleteTarget = undefined;
            const kept: ExpandedPoolUi[] = [];
            const expanded: ExpandedPoolUi[] = this.state.expandedPools;
            for (let index = 0; index < expanded.length; index++) {
              const item = expanded[index];
              if (item !== undefined && item.poolId !== poolId) {
                kept.push(item);
              }
            }
            this.state.expandedPools = kept;
          });
          await this.refreshPools();
        });
        break;
      }
      case 'ShowCreateGroup':
        this.mutate((): void => {
          const parentId: string = intent.textValue;
          this.state.groupDialog = groupEditDialogState(undefined, parentId, '');
        });
        break;
      case 'AskRenameGroup': {
        const groupId: string = intent.textValue;
        this.mutate((): void => {
          const groups: CastGroupRow[] = this.state.groups;
          for (let index = 0; index < groups.length; index++) {
            const group = groups[index];
            if (group !== undefined && group.id === groupId) {
              this.state.groupDialog =
                groupEditDialogState(group.id, group.parentId, group.name);
              return;
            }
          }
          // 找不到就保留原对话框（上游 `?: state.groupDialog`）。
        });
        break;
      }
      case 'DismissGroupDialog':
        this.mutate((): void => {
          this.state.groupDialog = undefined;
        });
        break;
      case 'ConfirmGroupDialog': {
        const editingId: string = intent.textValue;
        const name: string = intent.secondText;
        const parentId: string = intent.thirdText;
        this.enqueue(async (): Promise<void> => {
          const ok: boolean = editingId.length === 0
            ? await BgmPoolStore.createGroup(this.context(), name, parentId)
            : await BgmPoolStore.renameGroup(this.context(), editingId, name);
          if (ok) {
            this.mutate((): void => {
              this.state.groupDialog = undefined;
            });
          } else {
            this.mutate((): void => {
              const dialog: GroupEditDialogState | undefined = this.state.groupDialog;
              if (dialog !== undefined) {
                dialog.errorResKey = 'cast_group_name_invalid';
              }
            });
          }
          // 上游无论成败末尾都刷一次：失败时也要把库里的真实名字拉回来。
          await this.refreshPools();
        });
        break;
      }
      case 'AskMoveGroup':
        this.mutate((): void => {
          this.state.moveGroupTarget = intent.textValue;
        });
        break;
      case 'DismissMoveGroup':
        this.mutate((): void => {
          this.state.moveGroupTarget = undefined;
        });
        break;
      case 'ConfirmMoveGroup': {
        const groupId: string = intent.textValue;
        const parentId: string = intent.secondText;
        this.enqueue(async (): Promise<void> => {
          // 上游不判返回值、不提示，直接清弹层再刷。
          await BgmPoolStore.moveGroupToParent(this.context(), groupId, parentId);
          this.mutate((): void => {
            this.state.moveGroupTarget = undefined;
          });
          await this.refreshPools();
        });
        break;
      }
      case 'AskDeleteGroup':
        this.mutate((): void => {
          this.state.deleteGroupTarget = intent.textValue;
        });
        break;
      case 'DismissDeleteGroup':
        this.mutate((): void => {
          this.state.deleteGroupTarget = undefined;
        });
        break;
      case 'ConfirmDeleteGroup': {
        const groupId: string = intent.textValue;
        this.enqueue(async (): Promise<void> => {
          await BgmPoolStore.dissolveGroup(this.context(), groupId);
          this.mutate((): void => {
            this.state.deleteGroupTarget = undefined;
          });
          await this.refreshPools();
        });
        break;
      }
      case 'TogglePoolExpand': {
        const poolId: string = intent.textValue;
        let opening: boolean = true;
        const expanded: ExpandedPoolUi[] = this.state.expandedPools;
        for (let index = 0; index < expanded.length; index++) {
          const item = expanded[index];
          if (item !== undefined && item.poolId === poolId) {
            opening = false;
            break;
          }
        }
        if (opening) {
          this.mutate((): void => {
            const next: ExpandedPoolUi[] = this.state.expandedPools.slice();
            next.push({ poolId: poolId, members: [], memberQuery: '' });
            this.state.expandedPools = next;
          });
          this.enqueue(async (): Promise<void> => {
            await this.refreshMembers(poolId);
          });
        } else {
          this.mutate((): void => {
            const kept: ExpandedPoolUi[] = [];
            const current: ExpandedPoolUi[] = this.state.expandedPools;
            for (let index = 0; index < current.length; index++) {
              const item = current[index];
              if (item !== undefined && item.poolId !== poolId) {
                kept.push(item);
              }
            }
            this.state.expandedPools = kept;
          });
        }
        break;
      }
      case 'UpdateMemberQuery': {
        const poolId: string = intent.textValue;
        const query: string = intent.secondText;
        this.mutate((): void => {
          this.state.expandedPools = withExpandedPool(this.state.expandedPools, poolId,
            (pool: ExpandedPoolUi): ExpandedPoolUi => {
              return { poolId: pool.poolId, members: pool.members, memberQuery: query };
            });
        });
        break;
      }
      case 'ToggleMemberEnabled': {
        const poolId: string = intent.textValue;
        const trackId: string = intent.secondText;
        const enabled: boolean = intent.boolValue;
        // 先就地改勾选态，界面立刻有反馈；库写在后面排队。
        this.mutate((): void => {
          this.state.expandedPools = withExpandedPool(this.state.expandedPools, poolId,
            (pool: ExpandedPoolUi): ExpandedPoolUi => {
              const members: CastMemberUi[] = pool.members.map((member: CastMemberUi): CastMemberUi => {
                if (member.voiceId === trackId) {
                  return castMemberUi(member.voiceId, member.displayName, member.engineName, enabled);
                }
                return member;
              });
              return { poolId: pool.poolId, members: members, memberQuery: pool.memberQuery };
            });
        });
        this.enqueue(async (): Promise<void> => {
          await BgmPoolStore.setMemberEnabled(this.context(), poolId, trackId, enabled);
          await this.refreshPools();
        });
        break;
      }
      case 'RemoveMember': {
        const poolId: string = intent.textValue;
        const trackId: string = intent.secondText;
        this.enqueue(async (): Promise<void> => {
          const context: Context = this.context();
          const current: Set<string> = await BgmPoolStore.memberTrackIds(context, poolId);
          const keep: Set<string> = new Set<string>();
          current.forEach((id: string): void => {
            if (id !== trackId) {
              keep.add(id);
            }
          });
          await BgmPoolStore.setMembers(context, poolId, keep);
          await this.refreshMembers(poolId);
          await this.refreshPools();
        });
        break;
      }
      case 'ShowMemberPicker': {
        const poolId: string = intent.textValue;
        this.enqueue(async (): Promise<void> => {
          const context: Context = this.context();
          const allTracks: string[][] = await BgmPoolStore.allTrackPairs(context);
          const inPool: Set<string> = await BgmPoolStore.memberTrackIds(context, poolId);
          const candidates: CastMemberUi[] = [];
          for (let index = 0; index < allTracks.length; index++) {
            const pair = allTracks[index];
            if (pair === undefined) {
              continue;
            }
            const id: string = pair[0] ?? '';
            const name: string = pair[1] ?? '';
            if (id.length === 0 || inPool.has(id)) {
              continue;
            }
            candidates.push(castMemberUi(id, name, '', false));
          }
          this.mutate((): void => {
            this.state.pickerPoolId = poolId;
            this.state.pickerQuery = '';
            this.state.pickerCandidates = candidates;
          });
        });
        break;
      }
      case 'DismissMemberPicker':
        this.mutate((): void => {
          this.state.pickerPoolId = undefined;
          this.state.pickerCandidates = [];
        });
        break;
      case 'UpdatePickerQuery': {
        const query: string = intent.textValue;
        this.mutate((): void => {
          this.state.pickerQuery = query;
          // 上游就是在已筛过的候选上再筛一遍（原样照搬，不改成从全量重筛）。
          this.state.pickerCandidates = BgmPoolViewModel.filterRows(this.state.pickerCandidates, query);
        });
        break;
      }
      case 'TogglePickerSelection': {
        const trackId: string = intent.textValue;
        const checked: boolean = intent.boolValue;
        this.mutate((): void => {
          this.state.pickerCandidates =
            this.state.pickerCandidates.map((member: CastMemberUi): CastMemberUi => {
              if (member.voiceId === trackId) {
                return castMemberUi(member.voiceId, member.displayName, member.engineName, checked);
              }
              return member;
            });
        });
        break;
      }
      case 'SaveMemberPicker': {
        const poolId: string | undefined = this.state.pickerPoolId;
        if (poolId === undefined) {
          break;
        }
        const picked: string[] = [];
        const candidates: CastMemberUi[] = this.state.pickerCandidates;
        for (let index = 0; index < candidates.length; index++) {
          const member = candidates[index];
          if (member !== undefined && member.checked) {
            picked.push(member.voiceId);
          }
        }
        this.enqueue(async (): Promise<void> => {
          const context: Context = this.context();
          const merged: Set<string> = await BgmPoolStore.memberTrackIds(context, poolId);
          for (let index = 0; index < picked.length; index++) {
            const id = picked[index];
            if (id !== undefined) {
              merged.add(id);
            }
          }
          await BgmPoolStore.setMembers(context, poolId, merged);
          this.mutate((): void => {
            this.state.pickerPoolId = undefined;
            this.state.pickerCandidates = [];
          });
          await this.refreshMembers(poolId);
          await this.refreshPools();
        });
        break;
      }
      case 'AskImport':
        this.emit(bgmPoolEffectOpenFilePicker());
        break;
      case 'FilesPicked': {
        const paths: string[] = intent.paths;
        if (paths.length === 0) {
          break;
        }
        this.enqueue(async (): Promise<void> => {
          const result: BgmImportResult = await BgmPoolStore.importFiles(this.context(), paths);
          this.emit(bgmPoolEffectShowToast(`导入 ${result.added} 个，跳过 ${result.skipped} 个`));
          await this.refreshTracks();
        });
        break;
      }
      case 'SetTrackEnabled': {
        const id: string = intent.textValue;
        const enabled: boolean = intent.boolValue;
        this.enqueue(async (): Promise<void> => {
          await BgmPoolStore.setEnabled(this.context(), id, enabled);
          await this.refreshTracks();
          // 池内成员的勾选态跟着变，展开着的池都要刷。
          const expanded: ExpandedPoolUi[] = this.state.expandedPools;
          for (let index = 0; index < expanded.length; index++) {
            const item = expanded[index];
            if (item !== undefined) {
              await this.refreshMembers(item.poolId);
            }
          }
        });
        break;
      }
      case 'AskTrackVolume': {
        const id: string = intent.textValue;
        this.mutate((): void => {
          this.state.trackVolumeTarget = this.trackOf(id);
        });
        break;
      }
      case 'DismissTrackVolume':
        this.mutate((): void => {
          this.state.trackVolumeTarget = undefined;
        });
        break;
      case 'SetTrackVolume': {
        const id: string = intent.textValue;
        const volume: number = intent.volumeValue;
        this.enqueue(async (): Promise<void> => {
          await BgmPoolStore.setTrackVolume(this.context(), id, volume);
          await this.refreshTracks();
        });
        break;
      }
      case 'AskRenameTrack': {
        const id: string = intent.textValue;
        this.mutate((): void => {
          this.state.trackRenameTarget = this.trackOf(id);
        });
        break;
      }
      case 'DismissTrackRename':
        this.mutate((): void => {
          this.state.trackRenameTarget = undefined;
        });
        break;
      case 'ConfirmRenameTrack': {
        const id: string = intent.textValue;
        const name: string = intent.secondText;
        this.enqueue(async (): Promise<void> => {
          const ok: boolean = await BgmPoolStore.renameTrack(this.context(), id, name);
          if (ok) {
            await this.refreshTracks();
          } else {
            this.emit(bgmPoolEffectShowToast('名字为空或已被别的配乐占用'));
          }
          // 上游无论成败都清弹层。
          this.mutate((): void => {
            this.state.trackRenameTarget = undefined;
          });
        });
        break;
      }
      case 'AskDeleteTrack': {
        const id: string = intent.textValue;
        this.mutate((): void => {
          this.state.trackDeleteTarget = this.trackOf(id);
        });
        break;
      }
      case 'DismissTrackDelete':
        this.mutate((): void => {
          this.state.trackDeleteTarget = undefined;
        });
        break;
      case 'ConfirmDeleteTrack': {
        const id: string = intent.textValue;
        this.enqueue(async (): Promise<void> => {
          const context: Context = this.context();
          const tracks: BgmTrack[] = await BgmPoolStore.list(context);
          let target: BgmTrack | undefined = undefined;
          for (let index = 0; index < tracks.length; index++) {
            const track = tracks[index];
            if (track !== undefined && track.id === id) {
              target = track;
              break;
            }
          }
          // 正在试听的就是要删的这条：先停播放。
          const playing: string | undefined = this.state.playingId;
          if (playing !== undefined && playing === id) {
            this.emit(bgmPoolEffectStop());
          }
          if (target !== undefined) {
            await BgmPoolStore.delete(context, target);
          }
          this.mutate((): void => {
            this.state.trackDeleteTarget = undefined;
            this.state.playingId = undefined;
          });
          await this.refreshTracks();
          await this.refreshPools();
          const expanded: ExpandedPoolUi[] = this.state.expandedPools;
          for (let index = 0; index < expanded.length; index++) {
            const item = expanded[index];
            if (item !== undefined) {
              await this.refreshMembers(item.poolId);
            }
          }
        });
        break;
      }
      case 'PlayToggle': {
        const id: string = intent.textValue;
        const playing: string | undefined = this.state.playingId;
        if (playing !== undefined && playing === id) {
          this.emit(bgmPoolEffectStop());
          this.mutate((): void => {
            this.state.playingId = undefined;
          });
          break;
        }
        const track: BgmTrackUi | undefined = this.trackOf(id);
        if (track === undefined) {
          break;
        }
        if (track.missing) {
          this.emit(bgmPoolEffectShowToast(Strings.get('cast_bgm_missing_file')));
          break;
        }
        this.emit(bgmPoolEffectPlay(track.id, track.path, track.volume));
        this.mutate((): void => {
          this.state.playingId = track.id;
        });
        break;
      }
      case 'PlayFinished':
        this.mutate((): void => {
          this.state.playingId = undefined;
        });
        break;
      case 'SetFadeIn': {
        const enabled: boolean = intent.boolValue;
        this.enqueue(async (): Promise<void> => {
          // 上游 `setFade(enabled, fadeIn = true)`：另一个开关的值原样带过去。
          await BgmPoolStore.setFade(this.context(), enabled, true);
          this.mutate((): void => {
            this.state.fadeIn = enabled;
          });
        });
        break;
      }
      case 'SetFadeOut': {
        const enabled: boolean = intent.boolValue;
        this.enqueue(async (): Promise<void> => {
          await BgmPoolStore.setFade(this.context(), enabled, false);
          this.mutate((): void => {
            this.state.fadeOut = enabled;
          });
        });
        break;
      }
      case 'AskImportPackage':
        this.emit(bgmPoolEffectOpenPackagePicker());
        break;
      case 'AskExportPackage':
        this.emit(bgmPoolEffectSavePackageTo(EXPORT_FILE_NAME));
        break;
      case 'ImportPackagePicked': {
        const path: string = intent.textValue;
        if (path.length === 0) {
          break;
        }
        this.enqueue(async (): Promise<void> => {
          const context: Context = this.context();
          let summary: BgmTransferSummary | undefined = undefined;
          try {
            summary = await BgmPoolTransfer.importFromPath(context, path);
          } catch (error) {
            console.error(`导入音乐包失败：${(error as Error).message}`);
            this.emit(bgmPoolEffectShowToast(Strings.get('cast_bgm_import_package_invalid')));
            return;
          }
          if (summary === undefined) {
            return;
          }
          this.emit(bgmPoolEffectShowToast(
            `导入音乐池 ${summary.pools} 个、配乐 ${summary.tracks} 段，跳过 ${summary.skippedMissing} 段（包里没有音频）`));
          await this.refreshTracks();
          await this.refreshPools();
          const expanded: ExpandedPoolUi[] = this.state.expandedPools;
          for (let index = 0; index < expanded.length; index++) {
            const item = expanded[index];
            if (item !== undefined) {
              await this.refreshMembers(item.poolId);
            }
          }
        });
        break;
      }
      case 'ExportPackageTo': {
        const path: string = intent.textValue;
        if (path.length === 0) {
          break;
        }
        this.enqueue(async (): Promise<void> => {
          try {
            await BgmPoolTransfer.exportToPath(this.context(), path);
            this.emit(bgmPoolEffectShowToast(Strings.get('cast_bgm_export_done')));
          } catch (error) {
            console.error(`导出音乐包失败：${(error as Error).message}`);
            this.emit(bgmPoolEffectShowToast('导出失败'));
          }
        });
        break;
      }
      default:
        break;
    }
  }

  /**
   * 全量刷新池与分组（上游 `refreshPools()`）。
   *
   * `loading` 只在第一次落地时翻成 false：之后的重刷不闪骨架屏。
   */
  private async refreshPools(): Promise<void> {
    const context: Context = this.context();
    const pools: CastPoolRow[] = await BgmPoolStore.listPools(context);
    const groups: CastGroupRow[] = await BgmPoolStore.listGroups(context);
    this.mutate((): void => {
      this.state.loading = false;
      this.state.pools = pools;
      this.state.groups = groups;
      this.state.rows = buildPoolTreeRows(groups, pools, this.state.collapsedGroups,
        this.state.searchQuery);
      this.state.dragTargetGroupId = undefined;
      this.state.dragSourceGroupId = undefined;
    });
  }

  /** 松手落库（上游 `saveSortOrder()`）：搜索态不回写，否则会把筛出来的顺序写进库。 */
  private async saveSortOrder(): Promise<void> {
    const key: string | undefined = this.draggedKey;
    this.draggedKey = undefined;
    if (key === undefined) {
      return;
    }
    if (this.state.searchQuery.trim().length > 0) {
      return;
    }
    const plan: PoolSavePlan | undefined =
      savePlan(this.state.rows, this.state.pools, this.state.groups, key);
    if (plan === undefined) {
      return;
    }
    await BgmPoolStore.saveSlots(this.context(), plan.poolSlots, plan.groupSlots);
  }

  /** 刷一个池的成员（上游 `refreshMembers(poolId)`）。 */
  private async refreshMembers(poolId: string): Promise<void> {
    const context: Context = this.context();
    const detail = await BgmPoolStore.poolDetail(context, poolId);
    const rows: CastMemberUi[] = [];
    if (detail !== undefined) {
      for (let index = 0; index < detail.members.length; index++) {
        const member = detail.members[index];
        if (member !== undefined) {
          rows.push(castMemberUi(member.id, member.displayName, '', member.enabled));
        }
      }
    }
    this.mutate((): void => {
      this.state.expandedPools = withExpandedPool(this.state.expandedPools, poolId,
        (pool: ExpandedPoolUi): ExpandedPoolUi => {
          return { poolId: pool.poolId, members: rows, memberQuery: pool.memberQuery };
        });
    });
  }

  /** 刷配乐库（上游 `refreshTracks()`）。 */
  private async refreshTracks(): Promise<void> {
    const context: Context = this.context();
    const tracks: BgmTrack[] = await BgmPoolStore.list(context);
    const ui: BgmTrackUi[] = [];
    for (let index = 0; index < tracks.length; index++) {
      const track = tracks[index];
      if (track === undefined) {
        continue;
      }
      let subtitle: string = BgmPoolViewModel.formatSize(track.sizeBytes);
      if (track.durationMs > 0) {
        subtitle = `${subtitle} · ${BgmPoolViewModel.formatDuration(track.durationMs)}`;
      }
      ui.push(bgmTrackUi(track.id, track.name, subtitle, track.enabled,
        BgmPoolViewModel.missingOf(track.path), track.path, track.volume));
    }
    this.mutate((): void => {
      this.state.tracks = ui;
      // 列表刷新后正在播的那条可能已被删掉（上游 `takeIf { ... }`）。
      const playing: string | undefined = this.state.playingId;
      if (playing === undefined) {
        return;
      }
      let alive: boolean = false;
      for (let index = 0; index < ui.length; index++) {
        const track = ui[index];
        if (track !== undefined && track.id === playing) {
          alive = true;
          break;
        }
      }
      this.state.playingId = alive ? playing : undefined;
    });
  }

  /** 只重算拉平列表（上游 `buildRows`）。 */
  private buildRows(query: string): PoolTreeRow[] {
    return buildPoolTreeRows(this.state.groups, this.state.pools, this.state.collapsedGroups, query);
  }

  /**
   * 拖动过程中的一次挪动（上游 `moveItem`）。
   *
   * 严格照搬上游的绝对下标语义：`to` 越界就整支丢弃，**不夹紧**——
   * 夹紧等于吞掉一次移动，模型与库会错位，下一帧又被要求移回去，来回抽搐。
   */
  private moveItem(from: number, to: number): void {
    const rows: PoolTreeRow[] = this.state.rows;
    if (from < 0 || from >= rows.length || to < 0 || to >= rows.length) {
      return;
    }
    const dragged: PoolTreeRow | undefined = rows[from];
    if (dragged === undefined || dragged.isUngroupedHeader || from === to) {
      return;
    }
    this.draggedKey = dragged.key;
    const moved: PoolTreeRow[] = [];
    for (let index = 0; index < rows.length; index++) {
      const row = rows[index];
      if (row !== undefined) {
        moved.push(row);
      }
    }
    const picked: PoolTreeRow[] = moved.splice(from, 1);
    if (picked.length === 0) {
      return;
    }
    const target: PoolTreeRow | undefined = picked[0];
    if (target === undefined) {
      return;
    }
    moved.splice(to, 0, target);
    const groupParent: Map<string, string> = new Map<string, string>();
    const groups: CastGroupRow[] = this.state.groups;
    for (let index = 0; index < groups.length; index++) {
      const group = groups[index];
      if (group !== undefined) {
        groupParent.set(group.id, group.parentId);
      }
    }
    const dropTarget: string | undefined = dropParentOf(moved, to, groupParent);
    const pool: CastPoolRow | undefined = dragged.pool;
    const group: CastGroupRow | undefined = dragged.group;
    let source: string = UNGROUPED_ID;
    if (pool !== undefined) {
      source = pool.groupId;
    } else if (group !== undefined) {
      source = group.parentId;
    }
    this.mutate((): void => {
      this.state.rows = moved;
      this.state.dragTargetGroupId = dropTarget;
      this.state.dragSourceGroupId = source;
    });
  }

  /** 按 id 在池列表里找（找不到就用意图里带来的三个字段拼一条，够删除确认用）。 */
  private poolOf(poolId: string, name: string, groupId: string): CastPoolRow {
    const pools: CastPoolRow[] = this.state.pools;
    for (let index = 0; index < pools.length; index++) {
      const pool = pools[index];
      if (pool !== undefined && pool.id === poolId) {
        return pool;
      }
    }
    return castPoolRow(poolId, name, groupId, '', 0, true, true, false, 0, 0, '');
  }

  /** 按 id 在配乐库里找（上游 `tracks.firstOrNull { it.id == id }`）。 */
  private trackOf(id: string): BgmTrackUi | undefined {
    const tracks: BgmTrackUi[] = this.state.tracks;
    for (let index = 0; index < tracks.length; index++) {
      const track = tracks[index];
      if (track !== undefined && track.id === id) {
        return track;
      }
    }
    return undefined;
  }

  /** 池内成员与添加候选共用一套按显示名筛选的规则（上游 `filterRows`）。 */
  private static filterRows(rows: CastMemberUi[], query: string): CastMemberUi[] {
    const q: string = query.trim();
    if (q.length === 0) {
      return rows;
    }
    const needle: string = q.toLowerCase();
    return rows.filter((member: CastMemberUi): boolean => {
      return member.displayName.toLowerCase().includes(needle);
    });
  }

  /** 上游 `!File(entity.path).exists()`。 */
  private static missingOf(path: string): boolean {
    if (path.length === 0) {
      return true;
    }
    try {
      return !fileIo.accessSync(path);
    } catch (error) {
      return true;
    }
  }

  /** 上游 `formatDuration`：`m:ss`。 */
  private static formatDuration(millis: number): string {
    const totalSeconds: number = Math.floor(millis / 1000);
    const minutes: number = Math.floor(totalSeconds / 60);
    const seconds: number = totalSeconds % 60;
    return `${minutes}:${seconds < 10 ? '0' : ''}${seconds}`;
  }

  /** 上游 `formatSize`：三档（MB / KB / B）。 */
  private static formatSize(bytes: number): string {
    if (bytes >= 1048576) {
      return `${(bytes / 1048576).toFixed(1)} MB`;
    }
    if (bytes >= 1024) {
      return `${Math.floor(bytes / 1024)} KB`;
    }
    return `${bytes} B`;
  }

  private context(): Context {
    if (this.contextValue === undefined) {
      throw new Error('BgmPoolViewModel 尚未 initialize');
    }
    return this.contextValue;
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain
      .then(task)
      .catch((error: Error): void => {
        console.error(`背景音乐池操作失败：${error.message}`);
      });
  }

  private snapshot(): BgmPoolUiState {
    return this.state.clone();
  }

  private mutate(change: () => void): void {
    change();
    this.publish();
  }

  private publish(): void {
    if (this.disposed) {
      return;
    }
    if (this.stateSink !== undefined) {
      this.stateSink(this.snapshot());
    }
  }

  private emit(effect: BgmPoolEffect): void {
    if (this.disposed) {
      return;
    }
    if (this.effectSink !== undefined) {
      this.effectSink(effect);
    }
  }
}
