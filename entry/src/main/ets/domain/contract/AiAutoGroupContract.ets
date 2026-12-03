/**
 * AI 书架自动分组的界面契约。
 *
 * 逐项对齐上游 ui/main/bookshelf/autoGroup/AiAutoGroupContract.kt（119 行）：
 * 八个阶段、分组结果编辑（改名/删组/移书/忽略/加组）、修订指令、应用结果与错误。
 *
 * 平台差异：上游 `ImmutableList` 用普通数组。
 */

/** 会话阶段。对齐上游 `enum AiAutoGroupPhase`，顺序即流程顺序。 */
export enum AiAutoGroupPhase {
  LoadingSource = 0,
  Preflight = 1,
  Analyzing = 2,
  Reviewing = 3,
  Revising = 4,
  Applying = 5,
  Result = 6,
  Error = 7
}

/** 提示消息种类。对齐上游 `enum AiAutoGroupMessage`。 */
export enum AiAutoGroupMessage {
  EnterRevisionInstruction = 0,
  NoApplicablePlan = 1,
  Cancelled = 2,
  GroupNameRequired = 3
}

/** 应用结果计数。 */
export interface AiAutoGroupApplyResultUi {
  createdGroupCount: number;
  reusedGroupCount: number;
  updatedBookCount: number;
  ignoredBookCount: number;
}

/** 应用结果。 */
export function aiAutoGroupApplyResultUi(createdGroupCount: number, reusedGroupCount: number,
  updatedBookCount: number, ignoredBookCount: number): AiAutoGroupApplyResultUi {
  return {
    createdGroupCount: createdGroupCount,
    reusedGroupCount: reusedGroupCount,
    updatedBookCount: updatedBookCount,
    ignoredBookCount: ignoredBookCount
  };
}

/** 失败原因（上游 `sealed interface AiAutoGroupErrorUi` 六分支，用 kind 判别）。 */
export interface AiAutoGroupErrorUi {
  kind: string;
  /** 仅 `Unexpected` 分支的详情（上游 `detail: String?`，未定义即无）。 */
  detail?: string;
}

export function aiAutoGroupErrorEmptyBookshelf(): AiAutoGroupErrorUi {
  return { kind: 'EmptyBookshelf' };
}

export function aiAutoGroupErrorMissingModel(): AiAutoGroupErrorUi {
  return { kind: 'MissingModel' };
}

export function aiAutoGroupErrorCapacityTooSmall(): AiAutoGroupErrorUi {
  return { kind: 'CapacityTooSmall' };
}

export function aiAutoGroupErrorGroupCapacityExceeded(): AiAutoGroupErrorUi {
  return { kind: 'GroupCapacityExceeded' };
}

export function aiAutoGroupErrorInvalidResponse(): AiAutoGroupErrorUi {
  return { kind: 'InvalidResponse' };
}

export function aiAutoGroupErrorUnexpected(detail: string | undefined): AiAutoGroupErrorUi {
  return { kind: 'Unexpected', detail: detail };
}

/** 分组里的一本书。 */
export interface AiAutoGroupBookUi {
  bookUrl: string;
  name: string;
  author: string;
  currentGroupNames: string[];
  reason: string;
}

/** 被忽略的书。 */
export interface AiAutoGroupIgnoredBookUi {
  bookUrl: string;
  name: string;
  author: string;
  reason: string;
}

/** 一个候选分组。`reuseExisting` = 复用已有分组（不改名不新建）。 */
export interface AiAutoGroupGroupUi {
  key: string;
  name: string;
  description: string;
  reuseExisting: boolean;
  books: AiAutoGroupBookUi[];
}

/** 分组。 */
export function aiAutoGroupGroupUi(key: string, name: string, description: string,
  reuseExisting: boolean, books: AiAutoGroupBookUi[] = []): AiAutoGroupGroupUi {
  return { key: key, name: name, description: description, reuseExisting: reuseExisting, books: books };
}

/** AI 自动分组页的界面状态。 */
export interface AiAutoGroupUiState {
  phase: AiAutoGroupPhase;
  bookCount: number;
  groupedBookCount: number;
  existingGroupCount: number;
  effectiveInputCharLimit: number;
  estimatedRequestCount: number;
  currentBatch: number;
  totalBatches: number;
  groupingInstruction: string;
  incrementalOnly: boolean;
  includeBookIntro: boolean;
  enableDeepThinking: boolean;
  groups: AiAutoGroupGroupUi[];
  ignoredBooks: AiAutoGroupIgnoredBookUi[];
  revisionInstruction: string;
  applyResult?: AiAutoGroupApplyResultUi;
  error?: AiAutoGroupErrorUi;
  showApplyConfirm: boolean;
}

/** 上游 `assignedBookCount get() = groups.sumOf { it.books.size }`。 */
export function aiAutoGroupAssignedBookCount(state: AiAutoGroupUiState): number {
  let total = 0;
  for (const group of state.groups) {
    total += group.books.length;
  }
  return total;
}

/** 上游 `newGroupCount get() = groups.count { !it.reuseExisting }`。 */
export function aiAutoGroupNewGroupCount(state: AiAutoGroupUiState): number {
  let count = 0;
  for (const group of state.groups) {
    if (!group.reuseExisting) {
      count++;
    }
  }
  return count;
}

/** AI 自动分组页的默认状态。 */
export function emptyAiAutoGroupUiState(): AiAutoGroupUiState {
  return {
    phase: AiAutoGroupPhase.Preflight,
    bookCount: 0,
    groupedBookCount: 0,
    existingGroupCount: 0,
    effectiveInputCharLimit: 0,
    estimatedRequestCount: 0,
    currentBatch: 0,
    totalBatches: 0,
    groupingInstruction: '',
    incrementalOnly: true,
    includeBookIntro: false,
    enableDeepThinking: false,
    groups: [],
    ignoredBooks: [],
    revisionInstruction: '',
    showApplyConfirm: false
  };
}

/** AI 自动分组页的用户动作。 */
export interface AiAutoGroupIntent {
  kind: string;
  /** 第一个字符串槽：分组 key / 书名 / 分组名 / 指令文本。 */
  textValue: string;
  /** 第二个字符串槽：RenameGroup 的 name、MoveBook 的目标组 key。 */
  secondText: string;
  /** 数值槽：StartSession 的 sessionKey。 */
  numberValue: number;
  /** 布尔槽：SetIncrementalOnly / SetIncludeBookIntro / SetDeepThinkingEnabled。 */
  boolValue: boolean;
}

function intent(kind: string): AiAutoGroupIntent {
  return { kind: kind, textValue: '', secondText: '', numberValue: 0, boolValue: false };
}

export function aiAutoGroupIntentStartSession(sessionKey: number): AiAutoGroupIntent {
  const it = intent('StartSession');
  it.numberValue = sessionKey;
  return it;
}

export function aiAutoGroupIntentCloseSession(): AiAutoGroupIntent {
  return intent('CloseSession');
}

export function aiAutoGroupIntentAnalyze(): AiAutoGroupIntent {
  return intent('Analyze');
}

export function aiAutoGroupIntentDismissApplyConfirm(): AiAutoGroupIntent {
  return intent('DismissApplyConfirm');
}

export function aiAutoGroupIntentRequestApply(): AiAutoGroupIntent {
  return intent('RequestApply');
}

export function aiAutoGroupIntentConfirmApply(): AiAutoGroupIntent {
  return intent('ConfirmApply');
}

export function aiAutoGroupIntentRestart(): AiAutoGroupIntent {
  return intent('Restart');
}

export function aiAutoGroupIntentCancelRunning(): AiAutoGroupIntent {
  return intent('CancelRunning');
}

export function aiAutoGroupIntentRenameGroup(groupKey: string, name: string): AiAutoGroupIntent {
  const it = intent('RenameGroup');
  it.textValue = groupKey;
  it.secondText = name;
  return it;
}

export function aiAutoGroupIntentRemoveGroup(groupKey: string): AiAutoGroupIntent {
  const it = intent('RemoveGroup');
  it.textValue = groupKey;
  return it;
}

export function aiAutoGroupIntentMoveBook(bookUrl: string, targetGroupKey: string): AiAutoGroupIntent {
  const it = intent('MoveBook');
  it.textValue = bookUrl;
  it.secondText = targetGroupKey;
  return it;
}

export function aiAutoGroupIntentIgnoreBook(bookUrl: string): AiAutoGroupIntent {
  const it = intent('IgnoreBook');
  it.textValue = bookUrl;
  return it;
}

export function aiAutoGroupIntentAddGroup(name: string): AiAutoGroupIntent {
  const it = intent('AddGroup');
  it.textValue = name;
  return it;
}

export function aiAutoGroupIntentUpdateGroupingInstruction(instruction: string): AiAutoGroupIntent {
  const it = intent('UpdateGroupingInstruction');
  it.textValue = instruction;
  return it;
}

export function aiAutoGroupIntentSetIncrementalOnly(enabled: boolean): AiAutoGroupIntent {
  const it = intent('SetIncrementalOnly');
  it.boolValue = enabled;
  return it;
}

export function aiAutoGroupIntentSetIncludeBookIntro(enabled: boolean): AiAutoGroupIntent {
  const it = intent('SetIncludeBookIntro');
  it.boolValue = enabled;
  return it;
}

export function aiAutoGroupIntentSetDeepThinkingEnabled(enabled: boolean): AiAutoGroupIntent {
  const it = intent('SetDeepThinkingEnabled');
  it.boolValue = enabled;
  return it;
}

export function aiAutoGroupIntentUpdateRevisionInstruction(instruction: string): AiAutoGroupIntent {
  const it = intent('UpdateRevisionInstruction');
  it.textValue = instruction;
  return it;
}

export function aiAutoGroupIntentRevise(): AiAutoGroupIntent {
  return intent('Revise');
}

/** AI 自动分组页的一次性副作用。 */
export interface AiAutoGroupEffect {
  kind: string;
  /** ShowMessage 的消息种类。 */
  message: AiAutoGroupMessage;
  /** ShowError 的错误。 */
  error?: AiAutoGroupErrorUi;
}

export function aiAutoGroupEffectShowMessage(message: AiAutoGroupMessage): AiAutoGroupEffect {
  return { kind: 'ShowMessage', message: message };
}

export function aiAutoGroupEffectShowError(error: AiAutoGroupErrorUi): AiAutoGroupEffect {
  return { kind: 'ShowError', message: AiAutoGroupMessage.Cancelled, error: error };
}

export function aiAutoGroupEffectApplied(): AiAutoGroupEffect {
  return { kind: 'Applied', message: AiAutoGroupMessage.Cancelled };
}
