/**
 * 分组容器契约（状态 / Intent / Effect）。
 *
 * 上游 `ui/book/group/GroupViewModel.kt`（140 行）**没有** Contract 文件 —— 它不是 MVI 容器，
 * 只有八个写方法与一个 `suspend getTagGroupRule`，状态由 `GroupManageSheet` / `GroupEditSheet`
 * 各自 `remember`。本地批5 判据⑤要求「每个容器有单一 `onIntent` 入口」，所以这里补一层契约，
 * 但 **UiState 只装上游真实存在的东西**，不发明上游没有的字段：
 *
 * - `saving`：上游 `execute { ... }.onFinally { finally?.invoke() }` 的进行态 —— 上游用回调表达，
 *   本地落成布尔量，语义相同（提交期间禁用按钮）。
 * - `tagRule`：上游 `suspend fun getTagGroupRule(groupName)` 的返回值，`GroupManageSheet.kt:101-105`
 *   的 `LaunchedEffect(editingGroup) { editingGroupTagRule = viewModel.getTagGroupRule(group.groupName) }`
 *   就是把它灌进编辑框。
 *
 * **分组列表不在这个容器里**：上游列表来自 `bookshelfViewModel.allGroupsFlow`（`GroupManageSheet.kt:85`），
 * 属书架宿主状态；本地同样由 `pages/Index.ets` 的 `bookGroups` 持有，容器写成功后发 Effect，
 * 宿主自行重取 —— 与上游「Flow 自动回流」等价，且不产生第二份列表状态。
 */
import { BookGroup } from '../../model/BookGroup';
import { TagGroupRule } from '../../model/TagGroupRule';
import { BookGroupUpdate, NewBookGroup, TagGroupRuleUpdate } from '../model/BookGroupMutation';
import { Strings } from '../../lib/Strings';

/** 上游 `GroupViewModel` 的对外状态（本地适配层，字段来源见文件头）。 */
export interface GroupUiState {
  saving: boolean;
  tagRule: TagGroupRule | undefined;
}

export function emptyGroupUiState(): GroupUiState {
  return { saving: false, tagRule: undefined };
}

/**
 * 上游 `GroupViewModel` 的八个写方法 + 一次读取，共九支。
 *
 * 上游没有 Intent 层（`GroupManageSheet` 直接 `viewModel.upGroup(...)`），这里按本地范式
 * 把它们逐支收进 `onIntent`；每一支与上游方法的对应关系写在工厂函数注释里。
 */
export type GroupIntentKind =
  'UpGroup' | 'AddGroup' | 'SaveGroup' | 'DeleteGroup' | 'ClearCover' |
  'SaveTagGroupRule' | 'DeleteTagGroupRule' | 'QueryTagRule';

export interface GroupIntent {
  kind: GroupIntentKind;
  /** `UpGroup` 用：要整批改写的分组行（上游 `vararg bookGroup`）。 */
  groups: BookGroup[];
  /** `AddGroup` 用：上游 `addGroup(groupName, bookSort, enableRefresh, isPrivate, cover, pattern)` 的打包。 */
  newGroup: NewBookGroup | undefined;
  /** `SaveGroup` 用：上游 `bookGroup.toUpdate()`。 */
  update: BookGroupUpdate | undefined;
  /** `SaveTagGroupRule` / `DeleteTagGroupRule` 用。 */
  rule: TagGroupRule | undefined;
  /** `SaveGroup` 用：上游 `ruleToSave?.toUpdate()`。 */
  ruleToSave: TagGroupRuleUpdate | undefined;
  /** `SaveGroup` 用：上游 `ruleToDelete?.id`。 */
  ruleIdToDelete: number | undefined;
  /** `DeleteGroup` / `ClearCover` 用。 */
  groupId: number;
  /** `QueryTagRule` 用。 */
  groupName: string;
}

function groupIntent(kind: GroupIntentKind): GroupIntent {
  return {
    kind: kind,
    groups: [],
    newGroup: undefined,
    update: undefined,
    rule: undefined,
    ruleToSave: undefined,
    ruleIdToDelete: undefined,
    groupId: 0,
    groupName: ''
  };
}

/** 上游 `upGroup(vararg bookGroup)`：拖拽后整批改写 order，或切单个分组的 show。 */
export function groupIntentUpGroup(groups: BookGroup[]): GroupIntent {
  const intent = groupIntent('UpGroup');
  intent.groups = groups;
  return intent;
}

/** 上游 `addGroup(groupName, bookSort, enableRefresh, isPrivate, cover, pattern, onError, onSuccess)`。 */
export function groupIntentAddGroup(group: NewBookGroup): GroupIntent {
  const intent = groupIntent('AddGroup');
  intent.newGroup = group;
  return intent;
}

/** 上游 `saveGroup(bookGroup, ruleToSave, ruleToDelete, onSuccess, onError)`。 */
export function groupIntentSaveGroup(bookGroup: BookGroupUpdate, ruleToSave: TagGroupRuleUpdate | undefined,
  ruleIdToDelete: number | undefined): GroupIntent {
  const intent = groupIntent('SaveGroup');
  intent.update = bookGroup;
  intent.ruleToSave = ruleToSave;
  intent.ruleIdToDelete = ruleIdToDelete;
  return intent;
}

/** 上游 `delGroup(bookGroup, finally)`。 */
export function groupIntentDeleteGroup(groupId: number): GroupIntent {
  const intent = groupIntent('DeleteGroup');
  intent.groupId = groupId;
  return intent;
}

/** 上游 `clearCover(bookGroup, finally)`。 */
export function groupIntentClearCover(groupId: number): GroupIntent {
  const intent = groupIntent('ClearCover');
  intent.groupId = groupId;
  return intent;
}

/** 上游 `saveTagGroupRule(rule, finally)`。 */
export function groupIntentSaveTagGroupRule(rule: TagGroupRule): GroupIntent {
  const intent = groupIntent('SaveTagGroupRule');
  intent.rule = rule;
  return intent;
}

/** 上游 `deleteTagGroupRule(rule, finally)`。 */
export function groupIntentDeleteTagGroupRule(rule: TagGroupRule): GroupIntent {
  const intent = groupIntent('DeleteTagGroupRule');
  intent.rule = rule;
  return intent;
}

/** 上游 `suspend fun getTagGroupRule(groupName)`。 */
export function groupIntentQueryTagRule(groupName: string): GroupIntent {
  const intent = groupIntent('QueryTagRule');
  intent.groupName = groupName;
  return intent;
}

/**
 * 容器对外结果。
 *
 * 上游这些方法靠 `onSuccess` / `onError` / `finally` 三个回调把结果交回界面；本地按批5 范式
 * 收成 Effect：成功发 `Saved`/`Removed`/`CoverCleared`，失败发 `Message`（带上游
 * `it.localizedMessage` 同位置的错误文本）。
 */
export type GroupEffectKind = 'Saved' | 'Removed' | 'CoverCleared' | 'Message' | 'TagRule';

export interface GroupEffect {
  kind: GroupEffectKind;
  message: string;
  /** `TagRule` 用：查到的规则；`undefined` 表示该分组名下没有规则。 */
  tagRule: TagGroupRule | undefined;
}

function groupEffect(kind: GroupEffectKind, message: string, tagRule: TagGroupRule | undefined): GroupEffect {
  return { kind: kind, message: message, tagRule: tagRule };
}

export function groupEffectSaved(): GroupEffect {
  return groupEffect('Saved', '', undefined);
}

export function groupEffectRemoved(): GroupEffect {
  return groupEffect('Removed', '', undefined);
}

export function groupEffectCoverCleared(): GroupEffect {
  return groupEffect('CoverCleared', Strings.get('cover_reset'), undefined);
}

export function groupEffectMessage(message: string): GroupEffect {
  return groupEffect('Message', message, undefined);
}

export function groupEffectTagRule(rule: TagGroupRule | undefined): GroupEffect {
  return groupEffect('TagRule', '', rule);
}

/** 上游 `BookGroup.toUpdate()` 的八字段；本地从 `BookGroup` 行直接转。 */
export function bookGroupUpdateOf(group: BookGroup): BookGroupUpdate {
  return {
    groupId: group.groupId,
    groupName: group.groupName,
    cover: group.cover,
    order: group.order,
    enableRefresh: group.enableRefresh,
    show: group.show,
    bookSort: group.bookSort,
    isPrivate: group.isPrivate
  };
}

/** 上游 `TagGroupRule.toUpdate()` 的四字段。 */
export function tagGroupRuleUpdateOf(rule: TagGroupRule): TagGroupRuleUpdate {
  return { id: rule.id, pattern: rule.pattern, groupName: rule.groupName, order: rule.order };
}
