/**
 * 分组编辑面板契约。
 *
 * 上游 `ui/book/group/GroupEditSheet.kt`（476 行）里 `GroupEditContent` 的一组
 * `remember` 局部状态，加上 `ui/book/group/GroupViewModel.kt`（140 行）的八个写方法，
 * 合起来构成「分组编辑」这一块的状态与动作。本地按批5 口径收成一个容器：
 *
 * - `GroupEditorUiState` 装的是上游 `remember(group)` 那批草稿量：分组名、排序、
 *   下拉刷新、隐私、封面路径、标签规则开关与表达式、保存中、两个二次确认态。
 * - 分组列表本身**不在**这个容器里：上游列表来自 `BookshelfViewModel.allGroupsFlow`，
 *   属于书架宿主状态；本地同样由 `pages/Index.ets` 的 `bookGroups` 持有，
 *   面板只读传入的 `groups`。
 *
 * 与上游的差异都写在字段注释里，不另立标准。
 */
import { BookGroup, BookGroupDraft } from '../../model/BookGroup';
import { TagGroupRule } from '../../model/TagGroupRule';
import { Strings } from '../../lib/Strings';

/** 新建分组时的默认排序值，对齐上游 `selectedSortIndex = group?.bookSort ?: -1`。 */
export const GROUP_EDITOR_NEW_ID: number = -1;

/** 上游 `GroupEditContent` 的 `remember` 状态集合。 */
export interface GroupEditorUiState {
  /** 编辑目标 id；`-1` 表示新建（上游 `group == null`）。 */
  editingGroupId: number;
  groupName: string;
  /** 上游 `bookSort`，`-1` = 默认排序。 */
  bookSort: number;
  /** 上游 `enableRefresh` 默认 true。 */
  enableRefresh: boolean;
  isPrivate: boolean;
  /** 封面路径草稿；空串表示没有封面（上游 `coverPath: String?`）。 */
  cover: string;
  /** 标签匹配规则是否启用（上游 `showPattern`）。 */
  ruleEnabled: boolean;
  rulePattern: string;
  /** 上游 `isSaving`：保存期间两个按钮都禁用。 */
  saving: boolean;
  /** 上游 `showDisablePrivateDialog`：关闭一个原本私密的分组要二次确认。 */
  showDisablePrivateConfirm: boolean;
  /**
   * 删除的二次确认目标 id；`-1` 表示没在确认态。
   *
   * 上游 `GroupDeleteAction` 用的是独立 `showDeleteDialog` 布尔量，本地面板把
   * 「删除分组」做成行内两段式（首点变「确认删除」），所以按 id 记，避免切换
   * 编辑目标后残留确认态。
   */
  pendingDeleteGroupId: number;
}

export function emptyGroupEditorUiState(): GroupEditorUiState {
  return {
    editingGroupId: GROUP_EDITOR_NEW_ID,
    groupName: '',
    bookSort: -1,
    enableRefresh: true,
    isPrivate: false,
    cover: '',
    ruleEnabled: false,
    rulePattern: '',
    saving: false,
    showDisablePrivateConfirm: false,
    pendingDeleteGroupId: -1
  };
}

/** 由已有分组灌草稿；`group === undefined` 等价上游 `group == null`（新建）。 */
export function groupEditorUiStateOf(group: BookGroup | undefined): GroupEditorUiState {
  const base: GroupEditorUiState = emptyGroupEditorUiState();
  if (group === undefined) {
    return base;
  }
  base.editingGroupId = group.groupId;
  base.groupName = group.groupName;
  base.bookSort = group.bookSort;
  base.enableRefresh = group.enableRefresh;
  base.isPrivate = group.isPrivate;
  base.cover = group.cover ?? '';
  return base;
}

/**
 * 面板可否删除：上游 `GroupEditSheet.kt:67` 的
 * `group != null && (group.groupId > 0 || group.groupId == Long.MIN_VALUE)`。
 *
 * 本地内置分组的 id 是 `-1`（全部）/`-2`…/`-5`（本地未分组），没有 `Long.MIN_VALUE`
 * 这一档，所以只认 `> 0`。
 */
export function groupEditorCanDelete(state: GroupEditorUiState): boolean {
  return state.editingGroupId > 0;
}

/** 上游 `canSetPrivate = group == null || group.groupId > 0`。 */
export function groupEditorCanSetPrivate(state: GroupEditorUiState): boolean {
  return state.editingGroupId <= 0 ? state.editingGroupId === GROUP_EDITOR_NEW_ID : true;
}

/** 面板标题：上游 `if (!isEditing) group_manage else group_edit`。 */
export function groupEditorTitle(state: GroupEditorUiState): string {
  return state.editingGroupId > 0 ? '编辑分组' : '新建分组';
}

/** 当前草稿，提交时交给网关。 */
export function groupEditorDraftOf(state: GroupEditorUiState): BookGroupDraft {
  return {
    groupName: state.groupName.trim(),
    enableRefresh: state.enableRefresh,
    bookSort: state.bookSort,
    isPrivate: state.isPrivate,
    cover: state.cover.length > 0 ? state.cover : undefined
  };
}

/**
 * 面板动作。
 *
 * `RequestCover` / `ApplyTagGroupRules` 两支是「需要系统能力」的动作：
 * 选封面要调系统文件选择器、同步标签规则要重算全书分组掩码，两者都不在容器里做，
 * 容器收到后发同名 Effect 交给宿主。上游对应 `rememberLauncherForActivityResult`
 * 与 `viewModel.applyTagGroupRules`，同样不在 `GroupEditContent` 里完成。
 */
export type GroupEditorIntentKind =
  'LoadDraft' | 'SetName' | 'SetSort' | 'SetRefresh' | 'SetPrivate' |
  'SetCover' | 'SetRuleEnabled' | 'SetRulePattern' | 'Submit' |
  'ClearCover' | 'RequestDelete' | 'ConfirmDelete' | 'CancelDelete' |
  'ConfirmDisablePrivate' | 'CancelDisablePrivate' |
  'RequestCover' | 'ApplyTagGroupRules' | 'Dismiss';

export interface GroupEditorIntent {
  kind: GroupEditorIntentKind;
  textValue: string;
  boolValue: boolean;
  numberValue: number;
  /** `LoadDraft` 用：编辑目标；`undefined` 表示新建。 */
  group: BookGroup | undefined;
}

function groupEditorIntent(kind: GroupEditorIntentKind): GroupEditorIntent {
  return { kind: kind, textValue: '', boolValue: false, numberValue: 0, group: undefined };
}

export function groupEditorIntentLoadDraft(group: BookGroup | undefined): GroupEditorIntent {
  const intent = groupEditorIntent('LoadDraft');
  intent.group = group;
  return intent;
}

export function groupEditorIntentSetName(text: string): GroupEditorIntent {
  const intent = groupEditorIntent('SetName');
  intent.textValue = text;
  return intent;
}

export function groupEditorIntentSetSort(bookSort: number): GroupEditorIntent {
  const intent = groupEditorIntent('SetSort');
  intent.numberValue = bookSort;
  return intent;
}

export function groupEditorIntentSetRefresh(enabled: boolean): GroupEditorIntent {
  const intent = groupEditorIntent('SetRefresh');
  intent.boolValue = enabled;
  return intent;
}

export function groupEditorIntentSetPrivate(enabled: boolean): GroupEditorIntent {
  const intent = groupEditorIntent('SetPrivate');
  intent.boolValue = enabled;
  return intent;
}

export function groupEditorIntentSetCover(cover: string): GroupEditorIntent {
  const intent = groupEditorIntent('SetCover');
  intent.textValue = cover;
  return intent;
}

export function groupEditorIntentSetRuleEnabled(enabled: boolean): GroupEditorIntent {
  const intent = groupEditorIntent('SetRuleEnabled');
  intent.boolValue = enabled;
  return intent;
}

export function groupEditorIntentSetRulePattern(pattern: string): GroupEditorIntent {
  const intent = groupEditorIntent('SetRulePattern');
  intent.textValue = pattern;
  return intent;
}

export function groupEditorIntentSubmit(): GroupEditorIntent {
  return groupEditorIntent('Submit');
}

export function groupEditorIntentClearCover(): GroupEditorIntent {
  return groupEditorIntent('ClearCover');
}

export function groupEditorIntentRequestDelete(): GroupEditorIntent {
  return groupEditorIntent('RequestDelete');
}

export function groupEditorIntentConfirmDelete(): GroupEditorIntent {
  return groupEditorIntent('ConfirmDelete');
}

export function groupEditorIntentCancelDelete(): GroupEditorIntent {
  return groupEditorIntent('CancelDelete');
}

export function groupEditorIntentConfirmDisablePrivate(): GroupEditorIntent {
  return groupEditorIntent('ConfirmDisablePrivate');
}

export function groupEditorIntentCancelDisablePrivate(): GroupEditorIntent {
  return groupEditorIntent('CancelDisablePrivate');
}

/** 请求选封面（系统文件选择器由宿主调）。 */
export function groupEditorIntentRequestCover(): GroupEditorIntent {
  return groupEditorIntent('RequestCover');
}

/** 请求按标签规则重算分组（上游 `onApplyTagGroupRules`）。 */
export function groupEditorIntentApplyTagGroupRules(): GroupEditorIntent {
  return groupEditorIntent('ApplyTagGroupRules');
}

/** 关闭面板（上游 `onDismissRequest`）。 */
export function groupEditorIntentDismiss(): GroupEditorIntent {
  return groupEditorIntent('Dismiss');
}

/**
 * 面板对外结果。
 *
 * `RequestCover` / `ApplyTagGroupRules` 是「把系统能力交回宿主」的两支：
 * 前者要开系统文件选择器并把结果用 `SetCover` 发回来，后者要重算全书分组掩码。
 */
export type GroupEditorEffectKind =
  'Saved' | 'Removed' | 'CoverCleared' | 'Message' | 'RequestCover' | 'ApplyTagGroupRules' | 'Dismiss';

export interface GroupEditorEffect {
  kind: GroupEditorEffectKind;
  message: string;
}

function groupEditorEffect(kind: GroupEditorEffectKind, message: string): GroupEditorEffect {
  return { kind: kind, message: message };
}

export function groupEditorEffectSaved(): GroupEditorEffect {
  return groupEditorEffect('Saved', '');
}

export function groupEditorEffectRemoved(): GroupEditorEffect {
  return groupEditorEffect('Removed', '');
}

export function groupEditorEffectCoverCleared(): GroupEditorEffect {
  return groupEditorEffect('CoverCleared', Strings.get('cover_reset'));
}

export function groupEditorEffectMessage(message: string): GroupEditorEffect {
  return groupEditorEffect('Message', message);
}

export function groupEditorEffectRequestCover(): GroupEditorEffect {
  return groupEditorEffect('RequestCover', '');
}

export function groupEditorEffectApplyTagGroupRules(): GroupEditorEffect {
  return groupEditorEffect('ApplyTagGroupRules', '');
}

export function groupEditorEffectDismiss(): GroupEditorEffect {
  return groupEditorEffect('Dismiss', '');
}

/**
 * 标签规则的落库计划：上游 `GroupEditContent` 提交时算出的
 * `ruleToSave` / `ruleToDelete` 两项。
 *
 * - 启用且表达式非空 → 存一条（同名覆盖，沿用原 id 与原 order）。
 * - 否则若原来有同名规则 → 删掉它。
 * - 其余情况两边都不动。
 */
export interface TagGroupRulePlan {
  ruleToSave: TagGroupRule | undefined;
  ruleIdToDelete: number | undefined;
}

export function tagGroupRulePlanOf(state: GroupEditorUiState, existing: TagGroupRule | undefined): TagGroupRulePlan {
  const pattern: string = state.rulePattern.trim();
  if (state.ruleEnabled && pattern.length > 0) {
    const rule: TagGroupRule = existing !== undefined
      ? { id: existing.id, pattern: pattern, groupName: state.groupName.trim(), order: existing.order }
      : { id: Date.now(), pattern: pattern, groupName: state.groupName.trim(), order: 0 };
    return { ruleToSave: rule, ruleIdToDelete: undefined };
  }
  if (existing !== undefined) {
    return { ruleToSave: undefined, ruleIdToDelete: existing.id };
  }
  return { ruleToSave: undefined, ruleIdToDelete: undefined };
}
