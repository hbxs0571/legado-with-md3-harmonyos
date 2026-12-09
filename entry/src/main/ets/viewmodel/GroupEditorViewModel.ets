/**
 * 分组编辑容器。
 *
 * 逐条对齐上游两处：
 * - `ui/book/group/GroupEditSheet.kt` 的 `GroupEditContent` 状态机（草稿、二次确认、提交）。
 * - `ui/book/group/GroupViewModel.kt`（140 行）的八个写方法。
 *
 * 本地差异（都有依据，不是省略）：
 * 1. 上游 `GroupViewModel.addGroup` / `saveGroup` / `deleteGroup` / `saveTagGroupRule` /
 *    `deleteTagGroupRule` 都走 `BookGroupMutationGateway`，本地
 *    `di/gateway/BookGroupMutationGatewayImpl.ets` 是同一套语义（一次事务写「分组 + 规则 +
 *    按规则重算书的分组掩码」），所以这里直接用它，不再另开一条写路径。
 * 2. 上游 `clearCover` 走 `BookGroupRepository.clearCover(groupId)`，本地同名方法在
 *    `data/BookGroupRepository.ets:278`，直接对应。
 * 3. 上游 `upGroup(vararg)` 用于拖拽后整体重排；本地 `BookGroupRepository.move(fromId, toId)`
 *    已按同一语义实现（只重排自定义分组），重排属书架宿主的拖拽手势，不在本容器。
 * 4. 上游 `getTagGroupRule` 走 `TagGroupRuleRepository.getByGroupName`；本地该仓储没有
 *    `getByGroupName`，用 `load()` 后按分组名筛，结果等价。
 */
import { Context } from '@kit.AbilityKit';
import { BookGroup } from '../model/BookGroup';
import { TagGroupRule } from '../model/TagGroupRule';
import { BookGroupMutationGateway } from '../domain/gateway/BookGroupMutationGateway';
import { BookGroupUpdate, NewBookGroup, TagGroupRuleUpdate } from '../domain/model/BookGroupMutation';
import { BookGroupRepository } from '../data/repository/BookGroupRepository';
import { TagGroupRuleRepository } from '../data/repository/TagGroupRuleRepository';
import {
  GROUP_EDITOR_NEW_ID,
  GroupEditorEffect,
  GroupEditorIntent,
  GroupEditorUiState,
  groupEditorEffectApplyTagGroupRules,
  groupEditorEffectCoverCleared,
  groupEditorEffectDismiss,
  groupEditorEffectMessage,
  groupEditorEffectRemoved,
  groupEditorEffectRequestCover,
  groupEditorEffectSaved,
  groupEditorUiStateOf,
  tagGroupRulePlanOf
} from '../domain/contract/GroupEditorContract';
import { AppLog } from '../lib/AppLog';

/**
 * 与 `GroupEditorUiState` 同形的可变副本。
 *
 * ArkTS 里 `interface` 不能 `new`，而容器要持有可改的状态，所以单独一个 class；
 * 字段与 `GroupEditorUiState` 一一对应，`clone()` 负责交给 sink 时做快照。
 */
export class GroupEditorUiStateModel implements GroupEditorUiState {
  editingGroupId: number = GROUP_EDITOR_NEW_ID;
  groupName: string = '';
  bookSort: number = -1;
  enableRefresh: boolean = true;
  isPrivate: boolean = false;
  cover: string = '';
  ruleEnabled: boolean = false;
  rulePattern: string = '';
  saving: boolean = false;
  showDisablePrivateConfirm: boolean = false;
  pendingDeleteGroupId: number = -1;

  clone(): GroupEditorUiStateModel {
    const next = new GroupEditorUiStateModel();
    next.editingGroupId = this.editingGroupId;
    next.groupName = this.groupName;
    next.bookSort = this.bookSort;
    next.enableRefresh = this.enableRefresh;
    next.isPrivate = this.isPrivate;
    next.cover = this.cover;
    next.ruleEnabled = this.ruleEnabled;
    next.rulePattern = this.rulePattern;
    next.saving = this.saving;
    next.showDisablePrivateConfirm = this.showDisablePrivateConfirm;
    next.pendingDeleteGroupId = this.pendingDeleteGroupId;
    return next;
  }
}

function errorText(error: Object): string {
  if (error instanceof Error) {
    return error.message;
  }
  return String(error);
}

export class GroupEditorViewModel {
  private state: GroupEditorUiStateModel = new GroupEditorUiStateModel();
  private notifyState: ((state: GroupEditorUiStateModel) => void) | undefined = undefined;
  private notifyEffect: ((effect: GroupEditorEffect) => void) | undefined = undefined;
  private readonly gateway: BookGroupMutationGateway;
  private readonly groups: BookGroupRepository;
  private readonly rules: TagGroupRuleRepository;
  private taskChain: Promise<void> = Promise.resolve();
  /** 当前编辑目标名下的已有标签规则；切换目标时重取。 */
  private existingRule: TagGroupRule | undefined = undefined;
  private disposed: boolean = false;

  constructor(gateway: BookGroupMutationGateway, groups: BookGroupRepository, rules: TagGroupRuleRepository) {
    this.gateway = gateway;
    this.groups = groups;
    this.rules = rules;
  }

  bindStateSink(sink: (state: GroupEditorUiStateModel) => void): void {
    this.notifyState = sink;
    sink(this.state.clone());
  }

  bindEffectSink(sink: (effect: GroupEditorEffect) => void): void {
    this.notifyEffect = sink;
  }

  currentState(): GroupEditorUiStateModel {
    return this.state.clone();
  }

  dispose(): void {
    this.disposed = true;
    this.notifyState = undefined;
    this.notifyEffect = undefined;
    this.existingRule = undefined;
  }

  /**
   * 灌草稿。上游是 `remember(group)`：编辑目标一变就**同步**重灌。
   *
   * 上游 `GroupEditSheet.kt` 里草稿字段（名称/排序/刷新/隐私/封面）来自 `remember(group)`，
   * 是同步生效的；只有标签规则是另一个异步动作（`GroupManageSheet.kt:113-117` 的
   * `LaunchedEffect(editingGroup) { viewModel.getTagGroupRule(...) }`）。
   * 这里同样拆成两段：本方法同步灌草稿并把规则先置空，规则由 `loadTagRule` 异步回填。
   * 早前把两件事塞进一个 async 方法，会让「编辑态」在 await 之后才生效——用户点开面板
   * 瞬间的字段是上一次的残留。
   */
  loadDraft(context: Context, group: BookGroup | undefined): void {
    this.existingRule = undefined;
    const seeded: GroupEditorUiState = groupEditorUiStateOf(group);
    this.mutate((state: GroupEditorUiStateModel): void => {
      state.editingGroupId = seeded.editingGroupId;
      state.groupName = seeded.groupName;
      state.bookSort = seeded.bookSort;
      state.enableRefresh = seeded.enableRefresh;
      state.isPrivate = seeded.isPrivate;
      state.cover = seeded.cover;
      state.ruleEnabled = false;
      state.rulePattern = '';
      state.saving = false;
      state.showDisablePrivateConfirm = false;
      state.pendingDeleteGroupId = -1;
    });
    this.loadTagRule(context, group);
  }

  /** 读该分组名下的标签规则并回填（上游 `GroupManageSheet.kt:113-117`）。 */
  private loadTagRule(context: Context, group: BookGroup | undefined): void {
    if (group === undefined) {
      return;
    }
    const groupName: string = group.groupName;
    void this.rules.load(context).then((all: TagGroupRule[]): void => {
      // 期间又换了编辑目标就不再回填，避免把旧分组的规则灌进新草稿。
      if (this.state.groupName !== groupName) {
        return;
      }
      const rule: TagGroupRule | undefined = all.find((item: TagGroupRule) => item.groupName === groupName);
      this.existingRule = rule;
      this.mutate((state: GroupEditorUiStateModel): void => {
        state.ruleEnabled = rule !== undefined;
        state.rulePattern = rule !== undefined ? rule.pattern : '';
      });
    }).catch((error: Error): void => {
      // 规则读不出来只影响回填，不影响编辑其它字段。
      AppLog.put(`[GroupEditor] 读取标签规则失败：${errorText(error)}`);
    });
  }

  onIntent(context: Context, intent: GroupEditorIntent): void {
    switch (intent.kind) {
      case 'LoadDraft':
        this.loadDraft(context, intent.group);
        return;
      case 'SetName':
        this.mutate((state: GroupEditorUiStateModel): void => {
          state.groupName = intent.textValue;
        });
        return;
      case 'SetSort':
        this.mutate((state: GroupEditorUiStateModel): void => {
          state.bookSort = intent.numberValue;
        });
        return;
      case 'SetRefresh':
        this.mutate((state: GroupEditorUiStateModel): void => {
          state.enableRefresh = intent.boolValue;
        });
        return;
      case 'SetPrivate':
        // 上游 `GroupEditSheet.kt:207-213`：关闭一个「原本就是隐私」的分组要先二次确认。
        if (!intent.boolValue && this.state.isPrivate && this.state.editingGroupId > 0) {
          this.mutate((state: GroupEditorUiStateModel): void => {
            state.showDisablePrivateConfirm = true;
          });
          return;
        }
        this.mutate((state: GroupEditorUiStateModel): void => {
          state.isPrivate = intent.boolValue;
        });
        return;
      case 'SetCover':
        this.mutate((state: GroupEditorUiStateModel): void => {
          state.cover = intent.textValue;
        });
        return;
      case 'SetRuleEnabled':
        this.mutate((state: GroupEditorUiStateModel): void => {
          state.ruleEnabled = intent.boolValue;
        });
        return;
      case 'SetRulePattern':
        this.mutate((state: GroupEditorUiStateModel): void => {
          state.rulePattern = intent.textValue;
        });
        return;
      case 'Submit':
        void this.submit(context);
        return;
      case 'ClearCover':
        void this.clearCover(context);
        return;
      case 'RequestDelete':
        this.mutate((state: GroupEditorUiStateModel): void => {
          state.pendingDeleteGroupId = state.editingGroupId;
        });
        return;
      case 'ConfirmDelete':
        void this.confirmDelete(context);
        return;
      case 'CancelDelete':
        this.mutate((state: GroupEditorUiStateModel): void => {
          state.pendingDeleteGroupId = -1;
        });
        return;
      case 'ConfirmDisablePrivate':
        this.mutate((state: GroupEditorUiStateModel): void => {
          state.isPrivate = false;
          state.showDisablePrivateConfirm = false;
        });
        return;
      case 'CancelDisablePrivate':
        this.mutate((state: GroupEditorUiStateModel): void => {
          state.showDisablePrivateConfirm = false;
        });
        return;
      case 'RequestCover':
        // 系统文件选择器由宿主开；容器只把「要选封面」这件事交出去。
        this.emit(groupEditorEffectRequestCover());
        return;
      case 'ApplyTagGroupRules':
        this.emit(groupEditorEffectApplyTagGroupRules());
        return;
      case 'Dismiss':
        // 上游 `onDismissRequest`：关面板本身不在容器里做，交宿主。
        this.emit(groupEditorEffectDismiss());
        return;
      default:
        return;
    }
  }

  /** 上游 `GroupEditContent` 的确认分支（:248-295）。 */
  async submit(context: Context): Promise<void> {
    const name: string = this.state.groupName.trim();
    if (name.length === 0) {
      this.emit(groupEditorEffectMessage('分组名称不能为空'));
      return;
    }
    const pattern: string = this.state.rulePattern.trim();
    if (this.state.ruleEnabled && pattern.length > 0) {
      // 正则写错在保存时就报出来，不留到自动分组时才炸（上游 :236 同款预检）。
      try {
        new RegExp(pattern);
      } catch (error) {
        this.emit(groupEditorEffectMessage('正则表达式不合法'));
        return;
      }
    }
    this.mutate((state: GroupEditorUiStateModel): void => {
      state.saving = true;
    });
    await this.enqueue(async (): Promise<void> => {
      try {
        if (this.state.editingGroupId > 0) {
          const plan = tagGroupRulePlanOf(this.state, this.existingRule);
          await this.gateway.saveGroup(this.updateOf(this.state), plan.ruleToSave !== undefined
            ? this.ruleUpdateOf(plan.ruleToSave) : undefined, plan.ruleIdToDelete);
          this.existingRule = plan.ruleToSave;
        } else {
          await this.gateway.addGroup(this.newGroupOf(this.state,
            this.state.ruleEnabled && pattern.length > 0 ? pattern : undefined));
        }
        this.mutate((state: GroupEditorUiStateModel): void => {
          state.saving = false;
        });
        this.emit(groupEditorEffectSaved());
      } catch (error) {
        this.mutate((state: GroupEditorUiStateModel): void => {
          state.saving = false;
        });
        this.emit(groupEditorEffectMessage(errorText(error)));
      }
    });
  }

  /** 上游 `GroupResetCoverAction`：已保存的分组清库，未保存的只清草稿。 */
  async clearCover(context: Context): Promise<void> {
    if (this.state.editingGroupId <= 0) {
      this.mutate((state: GroupEditorUiStateModel): void => {
        state.cover = '';
      });
      return;
    }
    const groupId: number = this.state.editingGroupId;
    await this.enqueue(async (): Promise<void> => {
      try {
        await this.groups.clearCover(context, groupId);
        this.mutate((state: GroupEditorUiStateModel): void => {
          state.cover = '';
        });
        this.emit(groupEditorEffectCoverCleared());
      } catch (error) {
        this.emit(groupEditorEffectMessage(errorText(error)));
      }
    });
  }

  /** 上游 `GroupDeleteAction` 的确认分支。 */
  async confirmDelete(context: Context): Promise<void> {
    if (this.state.editingGroupId <= 0) {
      return;
    }
    const groupId: number = this.state.editingGroupId;
    await this.enqueue(async (): Promise<void> => {
      try {
        await this.gateway.deleteGroup(groupId);
        this.mutate((state: GroupEditorUiStateModel): void => {
          state.pendingDeleteGroupId = -1;
        });
        this.emit(groupEditorEffectRemoved());
      } catch (error) {
        this.emit(groupEditorEffectMessage(errorText(error)));
      }
    });
  }

  /** 上游 `BookGroupUpdate(groupId, groupName, cover, order, enableRefresh, show, bookSort, isPrivate)`。 */
  private updateOf(state: GroupEditorUiState): BookGroupUpdate {
    const current: BookGroup | undefined = this.groups.getAll()
      .find((group: BookGroup) => group.groupId === state.editingGroupId);
    return {
      groupId: state.editingGroupId,
      groupName: state.groupName.trim(),
      cover: state.cover.length > 0 ? state.cover : undefined,
      // 上游 `group.copy(...)` 保留原 order 与 show，这里同样从当前行取。
      order: current !== undefined ? current.order : 0,
      enableRefresh: state.enableRefresh,
      show: current !== undefined ? current.show : true,
      bookSort: state.bookSort,
      isPrivate: state.isPrivate
    };
  }

  /** 上游 `NewBookGroup(groupName, bookSort, enableRefresh, isPrivate, cover, pattern)`。 */
  private newGroupOf(state: GroupEditorUiState, pattern: string | undefined): NewBookGroup {
    return {
      groupName: state.groupName.trim(),
      bookSort: state.bookSort,
      enableRefresh: state.enableRefresh,
      isPrivate: state.isPrivate,
      cover: state.cover.length > 0 ? state.cover : undefined,
      pattern: pattern
    };
  }

  /** 上游 `TagGroupRule.toUpdate()`。 */
  private ruleUpdateOf(rule: TagGroupRule): TagGroupRuleUpdate {
    return { id: rule.id, pattern: rule.pattern, groupName: rule.groupName, order: rule.order };
  }

  /** 串行化写操作：两次连点「保存」不会并发开两个事务。 */
  private enqueue(task: () => Promise<void>): Promise<void> {
    const next: Promise<void> = this.taskChain.then(task, task);
    this.taskChain = next.then((): void => {}, (): void => {});
    return next;
  }

  private mutate(change: (state: GroupEditorUiStateModel) => void): void {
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

  private emit(effect: GroupEditorEffect): void {
    if (this.disposed) {
      return;
    }
    const sink = this.notifyEffect;
    if (sink !== undefined) {
      sink(effect);
    }
  }
}
