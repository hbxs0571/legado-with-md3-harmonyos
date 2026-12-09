import { Context } from '@kit.AbilityKit';
import {
  CastAssignmentRowUi,
  CastImportSource,
  CastTab,
  MultiRoleRuleEffect,
  MultiRoleRuleIntent,
  MultiRoleRuleUiState,
  TtsEngineChoiceUi,
  TtsServerPreviewUi,
  emptyMultiRoleRuleUiState,
  multiRoleRuleEffectOpenMultiTtsPicker,
  multiRoleRuleEffectOpenPoolsPicker,
  multiRoleRuleEffectOpenTtsServerPicker,
  multiRoleRuleEffectSavePoolsTo,
  multiRoleRuleEffectShowToast,
  ttsEngineChoiceUi,
  ttsServerPreviewUi
} from '../domain/contract/MultiRoleRuleContract';
import {
  CastMemberUi,
  ExpandedPoolUi,
  GroupEditDialogState,
  PoolEditDialogState,
  castMemberUi,
  expandedPoolUi,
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
import {
  DEFAULT_MULTITTS_PACKAGE,
  DEFAULT_TTS_SERVER_PACKAGE,
  MULTITTS_ROOT_GROUP_NAME,
  TTS_SERVER_ROOT_GROUP_NAME,
  TtsServerPreview,
  VoicePoolTransfer,
  VoicePoolTransferSummary
} from '../reader/cast/VoicePoolTransfer';
import { AssignmentRowData, VoicePoolStore } from '../reader/cast/VoicePoolStore';
import { appContainer } from '../di/AppContainer';
import { Strings } from '../lib/Strings';

/** 上游 `MultiRoleRuleViewModel.EXPORT_FILE_NAME`。 */
const EXPORT_FILE_NAME: string = 'voice_pools.json';

/** 上游 `guessEnginePackage` 的两组提示词：同一个作者常有多个分支，导出文件里都不带包名。 */
const TTS_SERVER_PACKAGE_HINTS: string[] = ['tts_server', 'jing332'];
const MULTITTS_PACKAGE_HINTS: string[] = ['multitts', 'nobody'];

/**
 * 可变的界面状态实现，字段与契约接口逐项对应。
 *
 * 上游是 `data class` + `copy()`；ArkTS 没有数据类，所以这里是「字段平铺 + 逐字段深拷贝」，
 * `snapshot()` 每次给页面一份新对象，页面改它不会改到容器手里这份。
 */
export class MultiRoleRuleUiStateModel implements MultiRoleRuleUiState {
  tab: CastTab = CastTab.Pools;
  pools: CastPoolRow[] = [];
  groups: CastGroupRow[] = [];
  rows: PoolTreeRow[] = [];
  // 契约里这两项是「类型含 undefined 的必需字段」，不是可选属性，所以不能用 `?`。
  dragTargetGroupId: string | undefined = undefined;
  dragSourceGroupId: string | undefined = undefined;
  collapsedGroups: Set<string> = new Set<string>();
  searchActive: boolean = false;
  searchQuery: string = '';
  editDialog: PoolEditDialogState | undefined = undefined;
  deleteTarget: CastPoolRow | undefined = undefined;
  groupDialog: GroupEditDialogState | undefined = undefined;
  moveGroupTarget: string | undefined = undefined;
  deleteGroupTarget: string | undefined = undefined;
  expandedPools: ExpandedPoolUi[] = [];
  pickerPoolId: string | undefined = undefined;
  pickerQuery: string = '';
  pickerCandidates: CastMemberUi[] = [];
  assignments: CastAssignmentRowUi[] = [];
  ttsServerPreview: TtsServerPreviewUi | undefined = undefined;
  ttsServerEngine: string = '';
  ttsServerEngineChoices: TtsEngineChoiceUi[] = [];

  constructor(state?: MultiRoleRuleUiState) {
    if (state === undefined) {
      return;
    }
    this.tab = state.tab;
    this.pools = MultiRoleRuleUiStateModel.copyPools(state.pools);
    this.groups = MultiRoleRuleUiStateModel.copyGroups(state.groups);
    this.rows = MultiRoleRuleUiStateModel.copyRows(state.rows);
    const dragTarget: string | undefined = state.dragTargetGroupId;
    this.dragTargetGroupId = dragTarget;
    const dragSource: string | undefined = state.dragSourceGroupId;
    this.dragSourceGroupId = dragSource;
    this.collapsedGroups = new Set<string>(state.collapsedGroups);
    this.searchActive = state.searchActive;
    this.searchQuery = state.searchQuery;
    this.editDialog = MultiRoleRuleUiStateModel.copyPoolDialog(state.editDialog);
    this.deleteTarget = MultiRoleRuleUiStateModel.copyPool(state.deleteTarget);
    this.groupDialog = MultiRoleRuleUiStateModel.copyGroupDialog(state.groupDialog);
    const moveTarget: string | undefined = state.moveGroupTarget;
    this.moveGroupTarget = moveTarget;
    const deleteGroup: string | undefined = state.deleteGroupTarget;
    this.deleteGroupTarget = deleteGroup;
    this.expandedPools = MultiRoleRuleUiStateModel.copyExpanded(state.expandedPools);
    const picker: string | undefined = state.pickerPoolId;
    this.pickerPoolId = picker;
    this.pickerQuery = state.pickerQuery;
    this.pickerCandidates = MultiRoleRuleUiStateModel.copyMembers(state.pickerCandidates);
    this.assignments = MultiRoleRuleUiStateModel.copyAssignments(state.assignments);
    this.ttsServerPreview = MultiRoleRuleUiStateModel.copyPreview(state.ttsServerPreview);
    this.ttsServerEngine = state.ttsServerEngine;
    this.ttsServerEngineChoices = MultiRoleRuleUiStateModel.copyChoices(state.ttsServerEngineChoices);
  }

  /** 深拷贝：状态快照不能与调用方共享引用。 */
  clone(): MultiRoleRuleUiStateModel {
    return new MultiRoleRuleUiStateModel(this);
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
   * `group` / `pool` 是只读行模型，每次 `refreshPools()` 整批重建、不会被就地改写，
   * 所以快照共享这两个引用是安全的；行对象本身必须重建，否则页面改 `state.rows`
   * 会连带改到容器手里那份。
   */
  static copyRows(rows: PoolTreeRow[]): PoolTreeRow[] {
    return rows.map((row: PoolTreeRow): PoolTreeRow => {
      return poolTreeRow(row.key, row.groupId, row.isGroup, row.isUngroupedHeader, row.depth,
        row.title, row.group, row.pool);
    });
  }

  static copyMembers(members: CastMemberUi[]): CastMemberUi[] {
    return members.map((member: CastMemberUi): CastMemberUi => {
      return castMemberUi(member.voiceId, member.displayName, member.engineName, member.checked);
    });
  }

  static copyExpanded(pools: ExpandedPoolUi[]): ExpandedPoolUi[] {
    return pools.map((pool: ExpandedPoolUi): ExpandedPoolUi => {
      return { poolId: pool.poolId, members: MultiRoleRuleUiStateModel.copyMembers(pool.members),
        memberQuery: pool.memberQuery };
    });
  }

  static copyPoolDialog(dialog: PoolEditDialogState | undefined): PoolEditDialogState | undefined {
    if (dialog === undefined) {
      return undefined;
    }
    const copy: PoolEditDialogState = poolEditDialogState(dialog.editingId, dialog.name,
      dialog.groupId);
    copy.errorResKey = dialog.errorResKey;
    return copy;
  }

  static copyGroupDialog(dialog: GroupEditDialogState | undefined): GroupEditDialogState | undefined {
    if (dialog === undefined) {
      return undefined;
    }
    const copy: GroupEditDialogState = groupEditDialogState(dialog.editingId, dialog.parentId,
      dialog.name);
    copy.errorResKey = dialog.errorResKey;
    return copy;
  }

  static copyAssignments(rows: CastAssignmentRowUi[]): CastAssignmentRowUi[] {
    return rows.map((row: CastAssignmentRowUi): CastAssignmentRowUi => {
      return {
        characterId: row.characterId,
        name: row.name,
        poolLabel: row.poolLabel,
        voiceName: row.voiceName,
        bookName: row.bookName,
        lineCount: row.lineCount
      };
    });
  }

  static copyPreview(preview: TtsServerPreviewUi | undefined): TtsServerPreviewUi | undefined {
    if (preview === undefined) {
      return undefined;
    }
    return ttsServerPreviewUi(preview.poolNames.slice(), preview.voiceCount,
      preview.skippedEffects, preview.skippedDisabled, preview.source);
  }

  static copyChoices(choices: TtsEngineChoiceUi[]): TtsEngineChoiceUi[] {
    return choices.map((choice: TtsEngineChoiceUi): TtsEngineChoiceUi => {
      return ttsEngineChoiceUi(choice.packageName, choice.label);
    });
  }
}

/**
 * 角色声音池页状态容器，逐项对齐上游 `ui/book/readaloud/cast/MultiRoleRuleViewModel.kt`（649 行）。
 *
 * 三条结构约定（与 `BgmPoolViewModel` 一致，两个池页共用一个骨架）：
 * ① `enqueue()` 串行链：所有读写按调用顺序执行，异常只记日志不外抛（上游 `execute { }`）；
 * ② `mutate()` = 改状态 + 立刻推一份快照给页面；
 * ③ 私有字段 `pickerUniverse` / `pickerChecked` / `pendingImport` 上游也是 VM 内部字段，
 *    不进 `UiState`（界面只拿筛好的候选与预览）。
 *
 * 平台差异（均在此注明理由，实现处不再另立规矩）：
 * - 上游 `readExternalFile` 用 `SystemTtsVoiceCatalog.getEngines()` 列已装引擎；鸿蒙
 *   `@kit.CoreSpeechKit` 只暴露 createEngine / listVoices，**没有引擎枚举能力**
 *   （见 `pages/ReadAloudEnginePage.ets` 文件头的平台边界），所以候选集恒为空，
 *   `guessEnginePackage` 直接落默认包名——用户仍能在输入框里改。
 * - 上游 `ExportPoolsTo(uri)` / 读文件的 uri 来自 SAF；本地是 `picker.DocumentViewPicker`，
 *   路径由页面选好后发意图，容器只做读写与落库（分工与上游一致：VM 不碰选择器）。
 */
export class MultiRoleRuleViewModel {
  private state: MultiRoleRuleUiStateModel = new MultiRoleRuleUiStateModel(emptyMultiRoleRuleUiState());
  private stateSink: ((state: MultiRoleRuleUiState) => void) | undefined = undefined;
  private effectSink: ((effect: MultiRoleRuleEffect) => void) | undefined = undefined;
  private contextValue: Context | undefined = undefined;
  private disposed: boolean = false;
  private initialized: boolean = false;
  /** 串行任务链：所有读写按调用顺序执行，避免并发写同一张表。 */
  private taskChain: Promise<void> = Promise.resolve();

  /** 上游 `draggedKey`：松手时用它算整表槽位。 */
  private draggedKey: string | undefined = undefined;

  /** 上游 `pickerUniverse`：候选全集（排除池内已有音色），筛选只改 `pickerCandidates`。 */
  private pickerUniverse: CastMemberUi[] = [];
  /** 上游 `pickerChecked`：对话框里勾上的音色 id（保存才落库）。 */
  private pickerChecked: Set<string> = new Set<string>();
  /** 上游 `pendingImport`：解析好但还没确认的外部导入。 */
  private pendingImport: TtsServerPreview | undefined = undefined;
  private pendingImportSource: CastImportSource = CastImportSource.TtsServer;

  bindStateSink(sink: (state: MultiRoleRuleUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: MultiRoleRuleEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): MultiRoleRuleUiState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.effectSink = undefined;
  }

  /** 幂等初始化：首次拉一次全量（对齐上游 `init { refreshPools() }`）。 */
  initialize(context: Context): void {
    this.contextValue = context;
    const first: boolean = !this.initialized;
    this.initialized = true;
    if (first) {
      this.enqueue(async (): Promise<void> => {
        await this.refreshPools();
      });
    }
  }

  onIntent(intent: MultiRoleRuleIntent): void {
    switch (intent.kind) {
      case 'Refresh':
        this.enqueue(async (): Promise<void> => {
          await this.refreshPools();
          const expanded: ExpandedPoolUi[] = this.state.expandedPools;
          for (let index = 0; index < expanded.length; index++) {
            const item = expanded[index];
            if (item !== undefined) {
              await this.refreshMembers(item.poolId);
            }
          }
          if (this.state.tab === CastTab.Assignments) {
            await this.loadAssignments();
          }
        });
        break;
      case 'SwitchTab': {
        const tab: CastTab = intent.numberValue === 1 ? CastTab.Assignments : CastTab.Pools;
        this.mutate((): void => {
          this.state.tab = tab;
        });
        if (tab === CastTab.Assignments) {
          this.enqueue(async (): Promise<void> => {
            await this.loadAssignments();
          });
        }
        break;
      }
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
          // 上游 buildRows 传的是 trim 过的词，状态里存原样（输入框要保留空格）。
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
            ? await VoicePoolStore.createPool(this.context(), name, groupId)
            : await VoicePoolStore.updatePool(this.context(), editingId, name, groupId);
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
          await VoicePoolStore.setEnabled(this.context(), poolId, enabled);
          await this.refreshPools();
        });
        break;
      }
      case 'SetGroupEnabled': {
        const groupId: string = intent.textValue;
        const enabled: boolean = intent.boolValue;
        this.enqueue(async (): Promise<void> => {
          await VoicePoolStore.setGroupEnabled(this.context(), groupId, enabled);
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
          await VoicePoolStore.deletePool(this.context(), poolId);
          this.mutate((): void => {
            this.state.deleteTarget = undefined;
            // 上游同步把展开态里的这个池摘掉，否则下次 Refresh 会去刷一个已删的池。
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
          this.state.groupDialog = groupEditDialogState(undefined, intent.textValue, '');
        });
        break;
      case 'AskRenameGroup': {
        const groupId: string = intent.textValue;
        this.mutate((): void => {
          const groups: CastGroupRow[] = this.state.groups;
          for (let index = 0; index < groups.length; index++) {
            const group = groups[index];
            if (group !== undefined && group.id === groupId) {
              this.state.groupDialog = groupEditDialogState(group.id, group.parentId, group.name);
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
            ? await VoicePoolStore.createGroup(this.context(), name, parentId)
            : await VoicePoolStore.renameGroup(this.context(), editingId, name);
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
          // 上游不判返回值、不提示，原样照搬。
          await VoicePoolStore.moveGroupToParent(this.context(), groupId, parentId);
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
          await VoicePoolStore.dissolveGroup(this.context(), groupId);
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
          const next: ExpandedPoolUi[] = expanded.slice();
          next.push(expandedPoolUi(poolId));
          this.mutate((): void => {
            this.state.expandedPools = next;
          });
          // 上游开的时候才拉成员：收起状态不占查询。
          this.enqueue(async (): Promise<void> => {
            await this.refreshMembers(poolId);
          });
        } else {
          const kept: ExpandedPoolUi[] = [];
          for (let index = 0; index < expanded.length; index++) {
            const item = expanded[index];
            if (item !== undefined && item.poolId !== poolId) {
              kept.push(item);
            }
          }
          this.mutate((): void => {
            this.state.expandedPools = kept;
          });
        }
        break;
      }
      case 'UpdateMemberQuery': {
        const poolId: string = intent.textValue;
        const query: string = intent.secondText;
        // 上游只改筛选词，成员列表原样留着（筛选在界面做）。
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
        const voiceId: string = intent.secondText;
        const enabled: boolean = intent.boolValue;
        // 先本地改，界面立刻响应；落库在后台串行链里做。
        this.mutate((): void => {
          this.state.expandedPools = withExpandedPool(this.state.expandedPools, poolId,
            (pool: ExpandedPoolUi): ExpandedPoolUi => {
              const members: CastMemberUi[] = pool.members.map((member: CastMemberUi): CastMemberUi => {
                if (member.voiceId === voiceId) {
                  return castMemberUi(member.voiceId, member.displayName, member.engineName, enabled);
                }
                return member;
              });
              return { poolId: pool.poolId, members: members, memberQuery: pool.memberQuery };
            });
        });
        this.enqueue(async (): Promise<void> => {
          await VoicePoolStore.setMemberEnabled(this.context(), poolId, voiceId, enabled);
          await this.refreshPools();
        });
        break;
      }
      case 'RemoveMember': {
        const poolId: string = intent.textValue;
        const voiceId: string = intent.secondText;
        this.enqueue(async (): Promise<void> => {
          const keep: Set<string> = await VoicePoolStore.memberVoiceIds(this.context(), poolId);
          keep.delete(voiceId);
          await VoicePoolStore.setMembers(this.context(), poolId, keep);
          await this.refreshMembers(poolId);
          await this.refreshPools();
        });
        break;
      }
      case 'ShowMemberPicker': {
        const poolId: string = intent.textValue;
        this.enqueue(async (): Promise<void> => {
          const pairs: string[][] = await VoicePoolStore.allVoicePairs(this.context());
          const engineNames: Map<string, string> =
            await VoicePoolStore.voiceEngineNames(this.context());
          const inPool: Set<string> = await VoicePoolStore.memberVoiceIds(this.context(), poolId);
          const universe: CastMemberUi[] = [];
          for (let index = 0; index < pairs.length; index++) {
            const pair = pairs[index];
            if (pair === undefined || pair.length < 2) {
              continue;
            }
            const id: string = pair[0] ?? '';
            const display: string = pair[1] ?? '';
            // 上游 `filterNot { inPool.contains(it.id) }`：已在池里的不再列出来。
            if (inPool.has(id)) {
              continue;
            }
            universe.push(castMemberUi(id, display, engineNames.get(id) ?? '', false));
          }
          this.pickerUniverse = universe;
          // 上游每次打开都清空勾选，避免上一轮的勾选带进来。
          this.pickerChecked = new Set<string>();
          this.mutate((): void => {
            this.state.pickerPoolId = poolId;
            this.state.pickerQuery = '';
            this.state.pickerCandidates = this.pickerView('');
          });
        });
        break;
      }
      case 'DismissMemberPicker':
        this.pickerUniverse = [];
        this.pickerChecked = new Set<string>();
        this.mutate((): void => {
          this.state.pickerPoolId = undefined;
          this.state.pickerQuery = '';
          this.state.pickerCandidates = [];
        });
        break;
      case 'UpdatePickerQuery': {
        const query: string = intent.textValue;
        this.mutate((): void => {
          this.state.pickerQuery = query;
          this.state.pickerCandidates = this.pickerView(query);
        });
        break;
      }
      case 'TogglePickerSelection': {
        const voiceId: string = intent.textValue;
        const checked: boolean = intent.boolValue;
        const next: Set<string> = new Set<string>(this.pickerChecked);
        if (checked) {
          next.add(voiceId);
        } else {
          next.delete(voiceId);
        }
        this.pickerChecked = next;
        this.mutate((): void => {
          this.state.pickerCandidates = this.pickerView(this.state.pickerQuery);
        });
        break;
      }
      case 'SaveMemberPicker': {
        const poolId: string | undefined = this.state.pickerPoolId;
        if (poolId === undefined) {
          return;
        }
        const picked: Set<string> = new Set<string>(this.pickerChecked);
        this.enqueue(async (): Promise<void> => {
          // 上游是「池内已有 ∪ 本次勾选」：勾选框只加不减，减要用行尾的移出按钮。
          const merged: Set<string> = await VoicePoolStore.memberVoiceIds(this.context(), poolId);
          picked.forEach((id: string): void => {
            merged.add(id);
          });
          await VoicePoolStore.setMembers(this.context(), poolId, merged);
          this.pickerUniverse = [];
          this.pickerChecked = new Set<string>();
          this.mutate((): void => {
            this.state.pickerPoolId = undefined;
            this.state.pickerQuery = '';
            this.state.pickerCandidates = [];
          });
          await this.refreshMembers(poolId);
          await this.refreshPools();
        });
        break;
      }
      case 'DeleteCharacter': {
        const characterId: string = intent.textValue;
        this.enqueue(async (): Promise<void> => {
          await VoicePoolStore.deleteCharacter(this.context(), characterId);
          await this.loadAssignments();
        });
        break;
      }
      case 'AskImportTtsServer':
        this.emit(multiRoleRuleEffectOpenTtsServerPicker());
        break;
      case 'AskImportMultiTts':
        this.emit(multiRoleRuleEffectOpenMultiTtsPicker());
        break;
      case 'AskImportPools':
        this.emit(multiRoleRuleEffectOpenPoolsPicker());
        break;
      case 'AskExportPools':
        this.emit(multiRoleRuleEffectSavePoolsTo(EXPORT_FILE_NAME));
        break;
      case 'TtsServerFileRead':
        this.enqueue(async (): Promise<void> => {
          await this.readExternalFile(intent.textValue, CastImportSource.TtsServer);
        });
        break;
      case 'MultiTtsFileRead':
        this.enqueue(async (): Promise<void> => {
          await this.readExternalFile(intent.textValue, CastImportSource.MultiTts);
        });
        break;
      case 'UpdateTtsServerEngine':
        this.mutate((): void => {
          this.state.ttsServerEngine = intent.textValue;
        });
        break;
      case 'DismissTtsServerImport':
        this.pendingImport = undefined;
        this.mutate((): void => {
          this.state.ttsServerPreview = undefined;
        });
        break;
      case 'ConfirmTtsServerImport': {
        const preview: TtsServerPreview | undefined = this.pendingImport;
        const engine: string = this.state.ttsServerEngine.trim();
        const source: CastImportSource = this.pendingImportSource;
        const rootGroup: string = source === CastImportSource.TtsServer
          ? TTS_SERVER_ROOT_GROUP_NAME
          : MULTITTS_ROOT_GROUP_NAME;
        this.pendingImport = undefined;
        if (preview === undefined) {
          this.mutate((): void => {
            this.state.ttsServerPreview = undefined;
          });
          return;
        }
        // 平台差异：上游在这里还要求 engine 非空才继续（Android 包名空了音色不发声）。
        // 鸿蒙系统 TTS 没有引擎包名，空包名是合法值，所以不拦（见 `VoicePoolTransfer` 同类注释）。
        this.enqueue(async (): Promise<void> => {
          const summary: VoicePoolTransferSummary = await VoicePoolTransfer.applyTtsServer(
            this.context(), preview, engine, rootGroup);
          this.mutate((): void => {
            this.state.ttsServerPreview = undefined;
          });
          await this.refreshPools();
          this.emit(multiRoleRuleEffectShowToast(
            `导入 ${summary.pools} 个声音池、${summary.voices} 个音色`));
        });
        break;
      }
      case 'ImportPoolsText': {
        const text: string = intent.textValue;
        this.enqueue(async (): Promise<void> => {
          let summary: VoicePoolTransferSummary | undefined = undefined;
          try {
            summary = await VoicePoolTransfer.importJson(this.context(), text);
          } catch (error) {
            summary = undefined;
          }
          await this.refreshPools();
          if (summary === undefined) {
            this.emit(multiRoleRuleEffectShowToast(Strings.get('cast_import_pools_invalid')));
            return;
          }
          if (VoicePoolTransfer.isEmptySummary(summary)) {
            this.emit(multiRoleRuleEffectShowToast(
              `文件没问题，但里面 ${summary.skippedPools} 个声音池本机都已经有了，没有新增`));
            return;
          }
          this.emit(multiRoleRuleEffectShowToast(
            `导入 ${summary.pools} 个声音池、${summary.voices} 个音色`));
        });
        break;
      }
      case 'ExportPoolsTo': {
        const uri: string = intent.textValue;
        this.enqueue(async (): Promise<void> => {
          let ok: boolean = true;
          try {
            await VoicePoolTransfer.exportToPath(this.context(), uri);
          } catch (error) {
            ok = false;
          }
          this.emit(multiRoleRuleEffectShowToast(ok ? '声音池已导出' : '导出失败'));
        });
        break;
      }
      default:
        break;
    }
  }

  // ===== 内部实现 =====

  /** 上游 `refreshPools()`：池 + 分组 + 拉平行一起重算，并清掉拖动落点。 */
  private async refreshPools(): Promise<void> {
    const context: Context = this.context();
    // 平台差异：上游 `VoicePoolStore.listPools()` 直接查库，本地 Store 读的是
    // `ReadAloudVoiceRepository` 的缓存（`getAll()` 只在 `load()` 后非空）。
    // 声音池页是本页第一个用到音色表的入口，缓存没人预热过，这里必须先载一次，
    // 否则池内 `enabled/total` 计数全是 0、成员显示名与引擎名全空。
    await appContainer().readAloudVoice.load(context);
    const pools: CastPoolRow[] = await VoicePoolStore.listPools(context);
    const groups: CastGroupRow[] = await VoicePoolStore.listGroups(context);
    this.mutate((): void => {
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
    await VoicePoolStore.saveSlots(this.context(), plan.poolSlots, plan.groupSlots);
  }

  /** 刷一个池的成员（上游 `refreshMembers(poolId)`）。 */
  private async refreshMembers(poolId: string): Promise<void> {
    const context: Context = this.context();
    const detail = await VoicePoolStore.poolDetail(context, poolId);
    const rows: CastMemberUi[] = [];
    if (detail !== undefined) {
      for (let index = 0; index < detail.members.length; index++) {
        const member = detail.members[index];
        if (member !== undefined) {
          rows.push(castMemberUi(member.id, member.displayName, member.engineName, member.enabled));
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

  /** 上游 `loadAssignments()`：角色 → 池 → 音色 → 本书行数。 */
  private async loadAssignments(): Promise<void> {
    const context: Context = this.context();
    const rows: AssignmentRowData[] = await VoicePoolStore.assignmentRows(context);
    const ui: CastAssignmentRowUi[] = rows.map((row: AssignmentRowData): CastAssignmentRowUi => {
      return {
        characterId: row.characterId,
        name: row.name,
        poolLabel: row.poolLabel,
        voiceName: row.voiceName,
        bookName: row.bookName,
        lineCount: row.lineCount
      };
    });
    this.mutate((): void => {
      this.state.assignments = ui;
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

  /** 按 id 在池列表里找（找不到就用意图带来的三字段拼一条，够删除确认用）。 */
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

  /** 上游 `pickerView(query)`：在候选全集上按显示名/引擎名筛，再把勾选态贴回去。 */
  private pickerView(query: string): CastMemberUi[] {
    const text: string = query.trim().toLowerCase();
    const checked: Set<string> = this.pickerChecked;
    const result: CastMemberUi[] = [];
    const universe: CastMemberUi[] = this.pickerUniverse;
    for (let index = 0; index < universe.length; index++) {
      const member = universe[index];
      if (member === undefined) {
        continue;
      }
      if (text.length > 0
        && member.displayName.toLowerCase().indexOf(text) < 0
        && member.engineName.toLowerCase().indexOf(text) < 0) {
        continue;
      }
      result.push(castMemberUi(member.voiceId, member.displayName, member.engineName,
        checked.has(member.voiceId)));
    }
    return result;
  }

  /**
   * 上游 `readExternalFile(text, source)`：解析外部文件 → 猜引擎包名 → 摆出确认对话框。
   *
   * 解析失败或一个池都没有时给「这个文件里没有可导入的角色音色」——
   * 音效在解析阶段就剔掉了，所以用户看到这句时确实没东西可导。
   */
  private async readExternalFile(text: string, source: CastImportSource): Promise<void> {
    let preview: TtsServerPreview | undefined = undefined;
    try {
      preview = source === CastImportSource.TtsServer
        ? VoicePoolTransfer.parseTtsServer(text)
        : VoicePoolTransfer.parseMultiTts(text);
    } catch (error) {
      preview = undefined;
    }
    if (preview === undefined || preview.pools.length === 0) {
      this.pendingImport = undefined;
      this.mutate((): void => {
        this.state.ttsServerPreview = undefined;
        this.state.ttsServerEngineChoices = [];
      });
      this.emit(multiRoleRuleEffectShowToast(Strings.get('cast_import_tts_server_empty')));
      return;
    }
    this.pendingImport = preview;
    this.pendingImportSource = source;
    // 平台差异：上游用 `SystemTtsVoiceCatalog(context).getEngines()` 列已装引擎；
    // 鸿蒙没有引擎枚举能力（见类注释），候选恒为空，直接落默认包名，用户可在输入框改。
    const installed: string[] = [];
    const engine: string = MultiRoleRuleViewModel.guessEnginePackage(source, installed);
    let voiceCount: number = 0;
    const names: string[] = [];
    for (let index = 0; index < preview.pools.length; index++) {
      const pool = preview.pools[index];
      if (pool === undefined) {
        continue;
      }
      voiceCount += pool.voices.length;
      // 上游：池带分组名时写成「分组/池」，让用户看清它落在哪一层。
      names.push(pool.groupName.length === 0 ? pool.name : `${pool.groupName}/${pool.name}`);
    }
    // 闭包里 `preview` 的类型收窄会失效（ArkTS 按回调边界重新判），先落到局部常量。
    const skippedEffects: number = preview.skippedEffects;
    const skippedDisabled: number = preview.skippedDisabled;
    this.mutate((): void => {
      this.state.ttsServerEngine = engine;
      this.state.ttsServerEngineChoices = [];
      this.state.ttsServerPreview = ttsServerPreviewUi(names, voiceCount,
        skippedEffects, skippedDisabled, source);
    });
  }

  /**
   * 上游 `guessEnginePackage(source, installed)`：从已装引擎里挑第一个名字带提示词的。
   *
   * 本地候选恒为空（平台无枚举），所以永远走默认包名——但两支默认值照上游保留，
   * 将来平台补上枚举能力时这里不用改。
   */
  private static guessEnginePackage(source: CastImportSource, installed: string[]): string {
    const hints: string[] = source === CastImportSource.TtsServer
      ? TTS_SERVER_PACKAGE_HINTS
      : MULTITTS_PACKAGE_HINTS;
    for (let index = 0; index < installed.length; index++) {
      const packageName: string = installed[index] ?? '';
      const lower: string = packageName.toLowerCase();
      for (let hint = 0; hint < hints.length; hint++) {
        const word: string = hints[hint] ?? '';
        if (word.length > 0 && lower.indexOf(word.toLowerCase()) >= 0) {
          return packageName;
        }
      }
    }
    return source === CastImportSource.TtsServer ? DEFAULT_TTS_SERVER_PACKAGE : DEFAULT_MULTITTS_PACKAGE;
  }

  private context(): Context {
    if (this.contextValue === undefined) {
      throw new Error('MultiRoleRuleViewModel 尚未 initialize');
    }
    return this.contextValue;
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain
      .then(task)
      .catch((error: Error): void => {
        console.error(`角色声音池操作失败：${error.message}`);
      });
  }

  private snapshot(): MultiRoleRuleUiState {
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

  private emit(effect: MultiRoleRuleEffect): void {
    if (this.disposed) {
      return;
    }
    if (this.effectSink !== undefined) {
      this.effectSink(effect);
    }
  }
}
