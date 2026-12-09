/**
 * 正则角色管理页状态容器。
 *
 * 逐项对齐上游 `ui/book/readaloud/cast/RegexCastRuleViewModel.kt`（403 行）：
 *   - 上游 `init { refresh() }`，本地 `initialize()` 后立刻拉一次全量；
 *   - 上游 `launchIo { runCatching { ... } }` 是「后台执行 + 吞异常」，
 *     本地用 `enqueue()` 串行链表达：所有读写按调用顺序执行，异常只记日志不外抛；
 *   - `ShowEdit` / `ShowDelete` / `Delete` 都先在**私有 `rules` 缓存**里按 id 找，
 *     找不到就整支不生效（上游 `firstOrNull { ... }` 后直接 `return@launchIo`）；
 *   - `groupOptions` 就是 `groups.map { CastOption(it.id, it.path) }`，**没有「未分组」首项**
 *     （上游 `refresh()` 原样如此：分组栏只能选已有分组）。
 *
 * 与上游的一处结构差异：上游 `ExportTo(uri)` / `ImportFrom(uri)` 的 uri 来自 SAF，
 * 本地是 `picker.DocumentViewPicker`，所以 uri 由页面选好后再发意图，
 * 容器只负责读盘 / 序列化 / 写盘（分工与上游一致：VM 不碰选择器）。
 */

import { Context } from '@kit.AbilityKit';
import {
  RegexCastRuleEffect,
  RegexCastRuleHolder,
  RegexCastRuleIntent,
  RegexCastRuleUiState,
  emptyRegexCastRuleUiState,
  regexCastRuleEffectShowToast,
  regexCastRuleHolder
} from '../domain/contract/RegexCastRuleContract';
import {
  CastOption,
  ExpandedPoolUi,
  GroupEditDialogState,
  castOption,
  groupEditDialogState
} from '../domain/contract/CastPoolViewContract';
import {
  REGEX_CAST_POOL_BGM,
  REGEX_CAST_POOL_ROLE,
  RegexCastRule,
  copyRegexCastRule,
  regexCastRule
} from '../data/repository/RegexCastRepository';
import { CastGroupRow, CastPoolRow } from '../reader/cast/CastPoolModels';
import {
  PoolSavePlan,
  PoolTreeRow,
  UNGROUPED_ID,
  buildPoolTreeRows,
  dropParentOf,
  poolTreeRow,
  savePlan
} from '../reader/cast/CastPoolTree';
import { RegexCastNames, RegexCastStore } from '../reader/cast/RegexCastStore';
import { VoicePoolStore } from '../reader/cast/VoicePoolStore';
import { BgmPoolStore } from '../reader/cast/BgmPoolStore';
import { VoiceEffectStore } from '../reader/cast/VoiceEffectStore';
import {
  exportRegexCastJson,
  importRegexCastJson,
  readTextFromUri,
  writeTextToUri
} from '../reader/cast/RegexCastTransfer';
import { RegexCastTransferSummary } from '../reader/cast/RegexCastTransfer';
import { Strings } from '../lib/Strings';

/** 停用的池照样列出来，只加这个后缀（上游 `regex_cast_pool_disabled`）。 */
const POOL_DISABLED_SUFFIX: string = '（已停用）';

/** 可变的界面状态实现，字段与契约接口逐项对应。 */
export class RegexCastRuleUiStateModel implements RegexCastRuleUiState {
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
  editTarget: RegexCastRuleHolder | undefined = undefined;
  deleteTarget: RegexCastRuleHolder | undefined = undefined;
  groupDialog: GroupEditDialogState | undefined = undefined;
  moveGroupTarget: string | undefined = undefined;
  deleteGroupTarget: string | undefined = undefined;
  poolOptions: CastOption[] = [];
  itemOptions: CastOption[] = [];
  groupOptions: CastOption[] = [];
  effectOptions: CastOption[] = [];

  constructor(state?: RegexCastRuleUiState) {
    if (state === undefined) {
      return;
    }
    this.pools = RegexCastRuleUiStateModel.copyPools(state.pools);
    this.groups = RegexCastRuleUiStateModel.copyGroups(state.groups);
    this.rows = RegexCastRuleUiStateModel.copyRows(state.rows);
    this.collapsedGroups = new Set<string>(state.collapsedGroups);
    this.searchActive = state.searchActive;
    this.searchQuery = state.searchQuery;
    const dragTarget: string | undefined = state.dragTargetGroupId;
    this.dragTargetGroupId = dragTarget;
    const dragSource: string | undefined = state.dragSourceGroupId;
    this.dragSourceGroupId = dragSource;
    this.expandedPools = RegexCastRuleUiStateModel.copyExpanded(state.expandedPools);
    this.editTarget = RegexCastRuleUiStateModel.copyHolder(state.editTarget);
    this.deleteTarget = RegexCastRuleUiStateModel.copyHolder(state.deleteTarget);
    this.groupDialog = RegexCastRuleUiStateModel.copyGroupDialog(state.groupDialog);
    const moveTarget: string | undefined = state.moveGroupTarget;
    this.moveGroupTarget = moveTarget;
    const deleteTarget: string | undefined = state.deleteGroupTarget;
    this.deleteGroupTarget = deleteTarget;
    this.poolOptions = RegexCastRuleUiStateModel.copyOptions(state.poolOptions);
    this.itemOptions = RegexCastRuleUiStateModel.copyOptions(state.itemOptions);
    this.groupOptions = RegexCastRuleUiStateModel.copyOptions(state.groupOptions);
    this.effectOptions = RegexCastRuleUiStateModel.copyOptions(state.effectOptions);
  }

  /** 深拷贝：状态快照不能与调用方共享引用。 */
  clone(): RegexCastRuleUiStateModel {
    return new RegexCastRuleUiStateModel(this);
  }

  static copyPools(pools: CastPoolRow[]): CastPoolRow[] {
    return pools.map((pool: CastPoolRow): CastPoolRow => {
      return {
        id: pool.id,
        name: pool.name,
        groupId: pool.groupId,
        groupName: pool.groupName,
        order: pool.order,
        enabled: pool.enabled,
        groupEnabled: pool.groupEnabled,
        isDefault: pool.isDefault,
        total: pool.total,
        enabledCount: pool.enabledCount,
        subtitle: pool.subtitle
      };
    });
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
   * `group` / `pool` 是只读行模型，每次 `refresh()` 都整批重建、不会被就地改写，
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
      return { poolId: item.poolId, members: item.members, memberQuery: item.memberQuery };
    });
  }

  static copyOptions(options: CastOption[]): CastOption[] {
    return options.map((option: CastOption): CastOption => castOption(option.key, option.label));
  }

  static copyHolder(holder: RegexCastRuleHolder | undefined): RegexCastRuleHolder | undefined {
    if (holder === undefined) {
      return undefined;
    }
    return regexCastRuleHolder(copyRegexCastRule(holder.rule), holder.isNew);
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

export class RegexCastRuleViewModel {
  private state: RegexCastRuleUiStateModel = new RegexCastRuleUiStateModel(emptyRegexCastRuleUiState());
  private stateSink: ((state: RegexCastRuleUiState) => void) | undefined = undefined;
  private effectSink: ((effect: RegexCastRuleEffect) => void) | undefined = undefined;
  private contextValue: Context | undefined = undefined;
  private disposed: boolean = false;
  private initialized: boolean = false;
  /** 串行任务链：所有读写按调用顺序执行，避免并发写同一张表。 */
  private taskChain: Promise<void> = Promise.resolve();

  /**
   * 上游私有缓存 `rules`：`ShowEdit` / `ShowDelete` / `Delete` 按 id 在这里找。
   *
   * 界面状态里只有 `pools`（行模型，id 已转成字符串），按 id 反查要能拿到
   * 完整规则对象（含 `scope` / `excludeScope` / `createdAt`），所以必须单独存一份。
   */
  private rules: RegexCastRule[] = [];
  /** 上游私有缓存 `poolNames` / `itemNames`：规则行副标题要用。 */
  private poolNames: Map<string, string> = new Map<string, string>();
  private itemNames: Map<string, string> = new Map<string, string>();
  /** 上游 `draggedKey`：松手时用它算整表槽位。 */
  private draggedKey: string | undefined = undefined;

  bindStateSink(sink: (state: RegexCastRuleUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: RegexCastRuleEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): RegexCastRuleUiState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.effectSink = undefined;
  }

  /** 幂等初始化：首次拉一次全量（对齐上游 `init { refresh() }`）。 */
  initialize(context: Context): void {
    this.contextValue = context;
    const first: boolean = !this.initialized;
    this.initialized = true;
    if (first) {
      this.enqueue(async (): Promise<void> => {
        await this.refresh();
      });
    }
  }

  onIntent(intent: RegexCastRuleIntent): void {
    switch (intent.kind) {
      case 'Refresh':
        this.enqueue(async (): Promise<void> => {
          await this.refresh();
        });
        break;
      case 'ShowCreate':
        this.mutate((): void => {
          this.state.editTarget = regexCastRuleHolder(regexCastRule(), true);
        });
        this.enqueue(async (): Promise<void> => {
          await this.loadCandidates(REGEX_CAST_POOL_ROLE, '', '');
        });
        break;
      case 'ShowEdit': {
        const rule: RegexCastRule | undefined = this.findRule(intent.ruleId);
        if (rule === undefined) {
          break;
        }
        this.mutate((): void => {
          this.state.editTarget = regexCastRuleHolder(copyRegexCastRule(rule), false);
        });
        this.enqueue(async (): Promise<void> => {
          await this.loadCandidates(rule.poolKind, rule.poolId, rule.itemId);
        });
        break;
      }
      case 'DismissEdit':
        this.mutate((): void => {
          this.state.editTarget = undefined;
        });
        break;
      case 'Save': {
        const rule: RegexCastRule | undefined = intent.rule;
        if (rule === undefined) {
          break;
        }
        const draft: RegexCastRule = copyRegexCastRule(rule);
        this.enqueue(async (): Promise<void> => {
          await RegexCastStore.save(this.context(), draft);
          await this.refresh();
          this.mutate((): void => {
            this.state.editTarget = undefined;
          });
        });
        break;
      }
      case 'PickPool': {
        const kind: string = intent.textValue;
        const poolId: string = intent.poolId;
        const keep: string = intent.keepItemId;
        this.enqueue(async (): Promise<void> => {
          await this.loadCandidates(kind, poolId, keep);
        });
        break;
      }
      case 'ShowDelete': {
        const rule: RegexCastRule | undefined = this.findRule(intent.ruleId);
        if (rule === undefined) {
          break;
        }
        this.mutate((): void => {
          this.state.deleteTarget = regexCastRuleHolder(copyRegexCastRule(rule), false);
        });
        break;
      }
      case 'DismissDelete':
        this.mutate((): void => {
          this.state.deleteTarget = undefined;
        });
        break;
      case 'Delete': {
        const ruleId: number = intent.ruleId;
        this.enqueue(async (): Promise<void> => {
          const rule: RegexCastRule | undefined = this.findRule(ruleId);
          if (rule === undefined) {
            return;
          }
          await RegexCastStore.delete(this.context(), rule.id);
          await this.refresh();
          this.mutate((): void => {
            this.state.deleteTarget = undefined;
          });
        });
        break;
      }
      case 'RuleEnabled': {
        // 列表卡片上的开关：池 id 就是规则 id 的字符串（上游 `ruleId.toLongOrNull() ?: return`）。
        const raw: string = intent.textValue;
        const enabled: boolean = intent.boolValue;
        this.enqueue(async (): Promise<void> => {
          const ruleId: number = Number.parseInt(raw, 10);
          if (!Number.isFinite(ruleId)) {
            return;
          }
          const rule: RegexCastRule | undefined = this.findRule(ruleId);
          if (rule === undefined) {
            return;
          }
          await RegexCastStore.setEnabled(this.context(), rule.id, enabled);
          await this.refresh();
        });
        break;
      }
      case 'Query': {
        const text: string = intent.textValue;
        this.mutate((): void => {
          this.state.searchQuery = text;
          this.state.rows = this.buildRows();
        });
        break;
      }
      case 'ToggleSearch': {
        this.mutate((): void => {
          const open: boolean = !this.state.searchActive;
          this.state.searchActive = open;
          this.state.searchQuery = open ? this.state.searchQuery : '';
          this.state.rows = this.buildRows();
        });
        break;
      }
      case 'MoveItem': {
        const from: number = intent.fromIndex;
        const to: number = intent.toIndex;
        this.moveItem(from, to);
        break;
      }
      case 'SaveSortOrder':
        this.saveSortOrder();
        break;
      case 'ToggleGroup': {
        const groupId: string = intent.textValue;
        this.mutate((): void => {
          const next: Set<string> = new Set<string>(this.state.collapsedGroups);
          if (!next.delete(groupId)) {
            next.add(groupId);
          }
          this.state.collapsedGroups = next;
          this.state.rows = this.buildRows();
        });
        break;
      }
      case 'GroupEnabled': {
        const groupId: string = intent.textValue;
        const enabled: boolean = intent.boolValue;
        this.enqueue(async (): Promise<void> => {
          await RegexCastStore.setGroupEnabled(this.context(), groupId, enabled);
          await this.refresh();
        });
        break;
      }
      case 'RenameGroup': {
        const groupId: string = intent.textValue;
        const group: CastGroupRow | undefined = this.findGroup(groupId);
        this.mutate((): void => {
          this.state.groupDialog = groupEditDialogState(groupId,
            group === undefined ? '' : group.parentId, group === undefined ? '' : group.name);
        });
        break;
      }
      case 'CreateGroup': {
        const parentId: string = intent.textValue;
        this.mutate((): void => {
          this.state.groupDialog = groupEditDialogState(undefined, parentId, '');
        });
        break;
      }
      case 'MoveGroup': {
        const groupId: string = intent.textValue;
        this.mutate((): void => {
          this.state.moveGroupTarget = groupId;
        });
        break;
      }
      case 'DeleteGroup': {
        const groupId: string = intent.textValue;
        this.mutate((): void => {
          this.state.deleteGroupTarget = groupId;
        });
        break;
      }
      case 'DismissGroupDialog':
        this.mutate((): void => {
          this.state.groupDialog = undefined;
        });
        break;
      case 'ConfirmGroup': {
        const name: string = intent.textValue;
        const editingId: string | undefined = intent.poolId.length > 0 ? intent.poolId : undefined;
        this.enqueue(async (): Promise<void> => {
          const context: Context = this.context();
          const dialog: GroupEditDialogState | undefined = this.state.groupDialog;
          if (editingId === undefined) {
            const created: string | undefined = await RegexCastStore.createGroup(context, name,
              dialog === undefined ? '' : dialog.parentId);
            if (created === undefined) {
              this.mutate((): void => {
                const current: GroupEditDialogState | undefined = this.state.groupDialog;
                if (current !== undefined) {
                  const next: GroupEditDialogState =
                    groupEditDialogState(current.editingId, current.parentId, current.name);
                  next.errorResKey = 'regex_cast_group_bad_name';
                  this.state.groupDialog = next;
                }
              });
            } else {
              this.mutate((): void => {
                this.state.groupDialog = undefined;
              });
            }
          } else {
            const ok: boolean = await RegexCastStore.renameGroup(context, editingId, name);
            if (ok) {
              this.mutate((): void => {
                this.state.groupDialog = undefined;
              });
            } else {
              this.mutate((): void => {
                const current: GroupEditDialogState | undefined = this.state.groupDialog;
                if (current !== undefined) {
                  const next: GroupEditDialogState =
                    groupEditDialogState(current.editingId, current.parentId, current.name);
                  next.errorResKey = 'regex_cast_group_duplicate';
                  this.state.groupDialog = next;
                }
              });
            }
          }
          await this.refresh();
        });
        break;
      }
      case 'ConfirmMoveGroup': {
        const groupId: string = intent.textValue;
        const parentId: string = intent.secondText;
        this.enqueue(async (): Promise<void> => {
          // 上游不判返回值、不 toast：`moveGroupToParent` 内部已挡掉「移到自己子树下」。
          await RegexCastStore.moveGroupToParent(this.context(), groupId, parentId);
          await this.refresh();
          this.mutate((): void => {
            this.state.moveGroupTarget = undefined;
          });
        });
        break;
      }
      case 'DismissMoveGroup':
        this.mutate((): void => {
          this.state.moveGroupTarget = undefined;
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
          await RegexCastStore.deleteGroup(this.context(), groupId);
          await this.refresh();
          this.mutate((): void => {
            this.state.deleteGroupTarget = undefined;
          });
        });
        break;
      }
      case 'ExportTo': {
        const uri: string = intent.textValue;
        this.enqueue(async (): Promise<void> => {
          let written: boolean = false;
          try {
            const text: string = await exportRegexCastJson(this.context());
            written = await writeTextToUri(uri, text);
          } catch (error) {
            written = false;
          }
          this.emit(regexCastRuleEffectShowToast(written ? '已导出正则角色' : '导出失败'));
        });
        break;
      }
      case 'ImportFrom': {
        const uri: string = intent.textValue;
        this.enqueue(async (): Promise<void> => {
          const text: string | undefined = await readTextFromUri(uri);
          if (text === undefined) {
            this.emit(regexCastRuleEffectShowToast(Strings.get('regex_cast_import_invalid')));
            return;
          }
          let summary: RegexCastTransferSummary | undefined = undefined;
          try {
            summary = await importRegexCastJson(this.context(), text);
          } catch (error) {
            summary = undefined;
          }
          if (summary === undefined) {
            this.emit(regexCastRuleEffectShowToast(Strings.get('regex_cast_import_invalid')));
            return;
          }
          this.emit(regexCastRuleEffectShowToast(RegexCastRuleViewModel.importMessage(summary)));
          await this.refresh();
        });
        break;
      }
      default:
        break;
    }
  }

  /** 导入结果的 toast 文案（上游 `regex_cast_import_result` 四个占位）。 */
  private static importMessage(summary: RegexCastTransferSummary): string {
    let message: string = `新增规则 ${summary.rules} 条、分组 ${summary.groups} 个`;
    if (summary.unresolvedTargets > 0) {
      message = `${message}；${summary.unresolvedTargets} 条的声音目标本机找不到，需要手动补`;
    }
    if (summary.existingRules > 0) {
      message = `${message}；${summary.existingRules} 条已存在而跳过`;
    }
    return message;
  }

  /**
   * 全量刷新（上游 `refresh()`）。
   *
   * 顺序照上游：先 `names()` 拿池名/条目名（副标题要用），再 `all()` 拿规则、
   * `listGroups()` 拿分组，然后拼行模型与拉平列表。
   */
  private async refresh(): Promise<void> {
    const context: Context = this.context();
    const names: RegexCastNames = await RegexCastStore.names(context);
    this.poolNames = names.poolNames;
    this.itemNames = names.itemNames;
    const rules: RegexCastRule[] = await RegexCastStore.all(context);
    this.rules = rules;
    const groups: CastGroupRow[] = await RegexCastStore.listGroups(context);
    const pools: CastPoolRow[] = RegexCastStore.poolRows(rules, groups,
      (rule: RegexCastRule): string => RegexCastStore.summaryOf(rule, names));
    const groupOptions: CastOption[] = groups.map((group: CastGroupRow): CastOption => {
      return castOption(group.id, group.path);
    });
    this.mutate((): void => {
      this.state.pools = pools;
      this.state.groups = groups;
      this.state.groupOptions = groupOptions;
      this.state.rows = this.buildRows();
      this.state.dragTargetGroupId = undefined;
      this.state.dragSourceGroupId = undefined;
    });
  }

  /** 上游 `rebuildRows()`：只重算拉平列表，不查库。 */
  private buildRows(): PoolTreeRow[] {
    return buildPoolTreeRows(this.state.groups, this.state.pools,
      this.state.collapsedGroups, this.state.searchQuery);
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

  /** 松手落库（上游 `saveSortOrder()`）：搜索态不回写，否则会把筛出来的顺序写进库。 */
  private saveSortOrder(): void {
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
    this.enqueue(async (): Promise<void> => {
      await RegexCastStore.saveSlots(this.context(), plan.poolSlots, plan.groupSlots);
      await this.refresh();
    });
  }

  /**
   * 候选三件套（上游 `loadCandidates(kind, poolId, keepItemId)`）。
   *
   * 池不按启用状态过滤（停用的加后缀）；条目优先取池内成员（外加正在编辑的那一条，
   * 否则打开编辑就看不到当前值）；池内没命中时：没选池 → 退回全量，选了池 → 空列表。
   * 变声器预设只在角色池时给。
   */
  private async loadCandidates(kind: string, poolId: string, keepItemId: string): Promise<void> {
    const context: Context = this.context();
    const role: boolean = kind !== REGEX_CAST_POOL_BGM;
    const pools: CastPoolRow[] = role
      ? await VoicePoolStore.listPools(context)
      : await BgmPoolStore.listPools(context);
    const allItems: string[][] = role
      ? await VoicePoolStore.allVoicePairs(context)
      : await BgmPoolStore.allTrackPairs(context);
    let members: Set<string> = new Set<string>();
    if (poolId.length > 0) {
      members = role
        ? await VoicePoolStore.memberVoiceIds(context, poolId)
        : await BgmPoolStore.memberTrackIds(context, poolId);
    }
    const filtered: CastOption[] = [];
    for (let index = 0; index < allItems.length; index++) {
      const pair = allItems[index];
      if (pair === undefined || pair.length < 2) {
        continue;
      }
      const id: string = pair[0];
      const name: string = pair[1];
      if (members.has(id) || id === keepItemId) {
        filtered.push(castOption(id, name));
      }
    }
    let items: CastOption[] = filtered;
    if (items.length === 0) {
      items = poolId.length > 0 ? [] : RegexCastRuleViewModel.pairsToOptions(allItems);
    }
    const poolOptions: CastOption[] = [];
    poolOptions.push(castOption('', '选择声音池'));
    for (let index = 0; index < pools.length; index++) {
      const pool = pools[index];
      if (pool !== undefined) {
        poolOptions.push(castOption(pool.id,
          pool.enabled ? pool.name : `${pool.name}${POOL_DISABLED_SUFFIX}`));
      }
    }
    const itemOptions: CastOption[] = [];
    if (poolId.length > 0) {
      itemOptions.push(castOption('', Strings.get('regex_cast_random')));
    }
    for (let index = 0; index < items.length; index++) {
      const option = items[index];
      if (option !== undefined) {
        itemOptions.push(option);
      }
    }
    const effectOptions: CastOption[] = [];
    effectOptions.push(castOption('', Strings.get('regex_cast_effect_none')));
    if (role) {
      const presets: string[] = await VoiceEffectStore.enabledNames(context);
      for (let index = 0; index < presets.length; index++) {
        const preset = presets[index];
        if (preset !== undefined) {
          effectOptions.push(castOption(preset, preset));
        }
      }
    }
    this.mutate((): void => {
      this.state.poolOptions = poolOptions;
      this.state.itemOptions = itemOptions;
      this.state.effectOptions = effectOptions;
    });
  }

  /** `allVoicePairs` / `allTrackPairs` 的 `[id, name]` 数组 → 候选项。 */
  private static pairsToOptions(pairs: string[][]): CastOption[] {
    const options: CastOption[] = [];
    for (let index = 0; index < pairs.length; index++) {
      const pair = pairs[index];
      if (pair !== undefined && pair.length >= 2) {
        options.push(castOption(pair[0], pair[1]));
      }
    }
    return options;
  }

  /** 按 id 在私有缓存里找规则（上游 `rules.firstOrNull { it.id == id }`）。 */
  private findRule(ruleId: number): RegexCastRule | undefined {
    for (let index = 0; index < this.rules.length; index++) {
      const rule = this.rules[index];
      if (rule !== undefined && rule.id === ruleId) {
        return rule;
      }
    }
    return undefined;
  }

  /** 按 id 在状态里找分组（上游 `groups.firstOrNull { it.id == id }`）。 */
  private findGroup(groupId: string): CastGroupRow | undefined {
    const groups: CastGroupRow[] = this.state.groups;
    for (let index = 0; index < groups.length; index++) {
      const group = groups[index];
      if (group !== undefined && group.id === groupId) {
        return group;
      }
    }
    return undefined;
  }

  private context(): Context {
    if (this.contextValue === undefined) {
      throw new Error('RegexCastRuleViewModel 尚未 initialize');
    }
    return this.contextValue;
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain
      .then(task)
      .catch((error: Error): void => {
        console.error(`正则角色操作失败：${error.message}`);
      });
  }

  private snapshot(): RegexCastRuleUiState {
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

  private emit(effect: RegexCastRuleEffect): void {
    if (this.disposed) {
      return;
    }
    if (this.effectSink !== undefined) {
      this.effectSink(effect);
    }
  }
}
