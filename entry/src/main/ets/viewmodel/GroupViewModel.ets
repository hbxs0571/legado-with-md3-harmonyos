/**
 * 分组容器。逐方法对齐上游 `ui/book/group/GroupViewModel.kt`（140 行，全文已读）。
 *
 * 上游九个对外成员：
 * - `upGroup(vararg bookGroup, finally)` → `bookGroupRepository.update(*bookGroup)`
 * - `addGroup(groupName, bookSort, enableRefresh, isPrivate, cover, pattern, onError, onSuccess)`
 *   → `bookGroupMutationGateway.addGroup(NewBookGroup(...))`
 * - `saveGroup(bookGroup, ruleToSave, ruleToDelete, onSuccess, onError)`
 *   → `bookGroupMutationGateway.saveGroup(bookGroup.toUpdate(), ruleToSave?.toUpdate(), ruleToDelete?.id)`
 * - `delGroup(bookGroup, finally)` → `bookGroupMutationGateway.deleteGroup(bookGroup.groupId)`
 * - `clearCover(bookGroup, finally)` → `bookGroupRepository.clearCover(bookGroup.groupId)`
 * - `suspend getTagGroupRule(groupName)` → `tagGroupRuleRepository.getByGroupName(groupName)`
 * - `saveTagGroupRule(rule, finally)` → `bookGroupMutationGateway.saveTagGroupRule(rule.toUpdate())`
 * - `deleteTagGroupRule(rule, finally)` → `bookGroupMutationGateway.deleteTagGroupRule(rule.id)`
 * - 私有 `BookGroup.toUpdate()` / `TagGroupRule.toUpdate()` 两个映射
 *
 * 本地差异（都有依据，不是省略）：
 * ① 上游 `finally` / `onSuccess` / `onError` 是回调；本地按批5 范式换成 Effect
 *    （`Saved` / `Removed` / `CoverCleared` / `Message`），调用方在 `bindEffectSink` 里接。
 * ② 上游 `execute { }` 是 `BaseViewModel` 的协程执行器；本地用串行 `taskChain` + `disposed`
 *    标志（与 `LabConfigViewModel` / `TranslationConfigViewModel` 同一范式）。
 * ③ 上游 `upGroup` 调 `BookGroupRepository.update(vararg)`；本地同名方法补在
 *    `data/BookGroupRepository.ets`（此前只有整表重写的 `persist` 路径，语义不同：
 *    `persist` 补内置行并重编 order，用于增删；`update` 只改传入行，用于拖拽排序与显隐）。
 * ④ 上游 `getTagGroupRule` 走 `TagGroupRuleRepository.getByGroupName`；本地同名方法补在
 *    `data/TagGroupRuleRepository.ets`（此前 `GroupEditorViewModel` 用 `load()` 后筛，
 *    结果等价但依赖缓存已装载）。
 * ⑤ 上游分组列表来自 `bookshelfViewModel.allGroupsFlow`（`GroupManageSheet.kt:85`），不在本容器；
 *    本地同样由宿主 `pages/Index.ets` 持有 `bookGroups`，容器写成功后发 Effect 让宿主重取。
 */
import { Context } from '@kit.AbilityKit';
import { BookGroup } from '../model/BookGroup';
import { TagGroupRule } from '../model/TagGroupRule';
import { BookGroupMutationGateway } from '../domain/gateway/BookGroupMutationGateway';
import { BookGroupRepository } from '../data/repository/BookGroupRepository';
import { TagGroupRuleRepository } from '../data/repository/TagGroupRuleRepository';
import {
  GroupEffect,
  GroupIntent,
  GroupUiState,
  emptyGroupUiState,
  groupEffectCoverCleared,
  groupEffectMessage,
  groupEffectRemoved,
  groupEffectSaved,
  groupEffectTagRule,
  tagGroupRuleUpdateOf
} from '../domain/contract/GroupContract';
import { AppLog } from '../lib/AppLog';

function errorText(error: Object): string {
  if (error instanceof Error) {
    return error.message;
  }
  return String(error);
}

/** 与 `GroupUiState` 同形的可变副本（ArkTS 的 interface 不能 new，容器要持有可改状态）。 */
export class GroupUiStateModel implements GroupUiState {
  saving: boolean = false;
  tagRule: TagGroupRule | undefined = undefined;

  clone(): GroupUiStateModel {
    const next = new GroupUiStateModel();
    next.saving = this.saving;
    next.tagRule = this.tagRule !== undefined ? copyRule(this.tagRule) : undefined;
    return next;
  }
}

function copyRule(rule: TagGroupRule): TagGroupRule {
  return { id: rule.id, pattern: rule.pattern, groupName: rule.groupName, order: rule.order };
}

export class GroupViewModel {
  private state: GroupUiStateModel = new GroupUiStateModel();
  private notifyState: ((state: GroupUiStateModel) => void) | undefined = undefined;
  private notifyEffect: ((effect: GroupEffect) => void) | undefined = undefined;
  private readonly gateway: BookGroupMutationGateway;
  private readonly groups: BookGroupRepository;
  private readonly rules: TagGroupRuleRepository;
  private taskChain: Promise<void> = Promise.resolve();
  private disposed: boolean = false;

  constructor(gateway: BookGroupMutationGateway, groups: BookGroupRepository, rules: TagGroupRuleRepository) {
    this.gateway = gateway;
    this.groups = groups;
    this.rules = rules;
  }

  bindStateSink(sink: (state: GroupUiStateModel) => void): void {
    this.notifyState = sink;
    sink(this.state.clone());
  }

  bindEffectSink(sink: (effect: GroupEffect) => void): void {
    this.notifyEffect = sink;
  }

  currentState(): GroupUiStateModel {
    return this.state.clone();
  }

  dispose(): void {
    this.disposed = true;
    this.notifyState = undefined;
    this.notifyEffect = undefined;
  }

  /** 单一入口，逐支对应上游方法（见文件头对照）。 */
  onIntent(context: Context, intent: GroupIntent): void {
    if (this.disposed) {
      return;
    }
    switch (intent.kind) {
      case 'UpGroup':
        this.enqueue((): Promise<void> => this.upGroup(context, intent.groups));
        return;
      case 'AddGroup':
        this.enqueue((): Promise<void> => this.addGroup(intent));
        return;
      case 'SaveGroup':
        this.enqueue((): Promise<void> => this.saveGroup(intent));
        return;
      case 'DeleteGroup':
        this.enqueue((): Promise<void> => this.deleteGroup(intent.groupId));
        return;
      case 'ClearCover':
        this.enqueue((): Promise<void> => this.clearCover(context, intent.groupId));
        return;
      case 'SaveTagGroupRule':
        this.enqueue((): Promise<void> => this.saveTagGroupRule(intent));
        return;
      case 'DeleteTagGroupRule':
        this.enqueue((): Promise<void> => this.deleteTagGroupRule(intent));
        return;
      case 'QueryTagRule':
        this.enqueue((): Promise<void> => this.queryTagRule(context, intent.groupName));
        return;
      default:
        return;
    }
  }

  /** 上游 `upGroup(vararg bookGroup, finally)`：整批改写传入的行（拖拽排序 / 切显隐）。 */
  private async upGroup(context: Context, rows: BookGroup[]): Promise<void> {
    if (rows.length === 0) {
      return;
    }
    this.mutate((state: GroupUiStateModel): void => {
      state.saving = true;
    });
    try {
      await this.groups.update(context, rows);
      this.mutate((state: GroupUiStateModel): void => {
        state.saving = false;
      });
      this.emit(groupEffectSaved());
    } catch (error) {
      this.mutate((state: GroupUiStateModel): void => {
        state.saving = false;
      });
      this.emit(groupEffectMessage(errorText(error)));
    }
  }

  /** 上游 `addGroup(...)`：新建走网关（一次事务写「分组 + 规则 + 按规则重算掩码」）。 */
  private async addGroup(intent: GroupIntent): Promise<void> {
    const newGroup = intent.newGroup;
    if (newGroup === undefined) {
      this.emit(groupEffectMessage('缺少新建分组的参数'));
      return;
    }
    this.mutate((state: GroupUiStateModel): void => {
      state.saving = true;
    });
    try {
      await this.gateway.addGroup(newGroup);
      this.mutate((state: GroupUiStateModel): void => {
        state.saving = false;
      });
      this.emit(groupEffectSaved());
    } catch (error) {
      this.mutate((state: GroupUiStateModel): void => {
        state.saving = false;
      });
      this.emit(groupEffectMessage(errorText(error)));
    }
  }

  /** 上游 `saveGroup(bookGroup, ruleToSave, ruleToDelete, onSuccess, onError)`。 */
  private async saveGroup(intent: GroupIntent): Promise<void> {
    const update = intent.update;
    if (update === undefined) {
      this.emit(groupEffectMessage('缺少保存分组的参数'));
      return;
    }
    this.mutate((state: GroupUiStateModel): void => {
      state.saving = true;
    });
    try {
      await this.gateway.saveGroup(update, intent.ruleToSave, intent.ruleIdToDelete);
      this.mutate((state: GroupUiStateModel): void => {
        state.saving = false;
      });
      this.emit(groupEffectSaved());
    } catch (error) {
      this.mutate((state: GroupUiStateModel): void => {
        state.saving = false;
      });
      this.emit(groupEffectMessage(errorText(error)));
    }
  }

  /** 上游 `delGroup(bookGroup, finally)`。 */
  private async deleteGroup(groupId: number): Promise<void> {
    if (groupId <= 0) {
      this.emit(groupEffectMessage('只能删除自定义分组'));
      return;
    }
    this.mutate((state: GroupUiStateModel): void => {
      state.saving = true;
    });
    try {
      await this.gateway.deleteGroup(groupId);
      this.mutate((state: GroupUiStateModel): void => {
        state.saving = false;
      });
      this.emit(groupEffectRemoved());
    } catch (error) {
      this.mutate((state: GroupUiStateModel): void => {
        state.saving = false;
      });
      this.emit(groupEffectMessage(errorText(error)));
    }
  }

  /** 上游 `clearCover(bookGroup, finally)`。 */
  private async clearCover(context: Context, groupId: number): Promise<void> {
    if (groupId <= 0) {
      this.emit(groupEffectMessage('只能重置自定义分组的封面'));
      return;
    }
    try {
      await this.groups.clearCover(context, groupId);
      this.emit(groupEffectCoverCleared());
    } catch (error) {
      this.emit(groupEffectMessage(errorText(error)));
    }
  }

  /** 上游 `saveTagGroupRule(rule, finally)`。 */
  private async saveTagGroupRule(intent: GroupIntent): Promise<void> {
    const rule = intent.rule;
    if (rule === undefined) {
      this.emit(groupEffectMessage('缺少标签规则参数'));
      return;
    }
    try {
      await this.gateway.saveTagGroupRule(tagGroupRuleUpdateOf(rule));
      this.mutate((state: GroupUiStateModel): void => {
        state.tagRule = copyRule(rule);
      });
      this.emit(groupEffectSaved());
    } catch (error) {
      this.emit(groupEffectMessage(errorText(error)));
    }
  }

  /** 上游 `deleteTagGroupRule(rule, finally)`。 */
  private async deleteTagGroupRule(intent: GroupIntent): Promise<void> {
    const rule = intent.rule;
    if (rule === undefined) {
      this.emit(groupEffectMessage('缺少标签规则参数'));
      return;
    }
    try {
      await this.gateway.deleteTagGroupRule(rule.id);
      this.mutate((state: GroupUiStateModel): void => {
        state.tagRule = undefined;
      });
      this.emit(groupEffectRemoved());
    } catch (error) {
      this.emit(groupEffectMessage(errorText(error)));
    }
  }

  /** 上游 `suspend fun getTagGroupRule(groupName): TagGroupRule?`。 */
  private async queryTagRule(context: Context, groupName: string): Promise<void> {
    try {
      const rule: TagGroupRule | undefined = await this.rules.getByGroupName(context, groupName);
      this.mutate((state: GroupUiStateModel): void => {
        state.tagRule = rule !== undefined ? copyRule(rule) : undefined;
      });
      this.emit(groupEffectTagRule(rule));
    } catch (error) {
      AppLog.put(`[Group] 读取标签规则失败：${errorText(error)}`);
      this.emit(groupEffectMessage(errorText(error)));
    }
  }

  /** 串行化写操作：连点两次不会并发开两个事务。 */
  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain.then(task).catch((error: Error): void => {
      AppLog.put(`[Group] 分组动作失败：${error.message}`, error);
    });
  }

  private mutate(change: (state: GroupUiStateModel) => void): void {
    if (this.disposed) {
      return;
    }
    const next = this.state.clone();
    change(next);
    this.state = next;
    const sink = this.notifyState;
    if (sink !== undefined) {
      sink(next.clone());
    }
  }

  private emit(effect: GroupEffect): void {
    if (this.disposed) {
      return;
    }
    const sink = this.notifyEffect;
    if (sink !== undefined) {
      sink(effect);
    }
  }
}
