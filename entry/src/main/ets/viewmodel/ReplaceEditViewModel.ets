/**
 * 替换规则编辑页容器，逐项对齐上游
 * `app/src/main/java/io/legado/app/ui/replace/edit/ReplaceEditViewModel.kt`（242 行）。
 *
 * 17 支 intent、17 个私有动作、`ActiveField` 的「插入文本到光标处」语义都照抄。
 *
 * 与上游的形态差异（不改变行为，逐条写明原因）：
 * - 上游 `init { initData(); observeGroups() }` 用 `flowGroups()` 持续观察；本地无 Flow，
 *   改成 `initialize(context)` 后拉一次：先 `initData()` 再 `refreshGroups()`。分组被删后
 *   由 `deleteGroups()` 自己再刷新一次，界面看到的最终状态与上游一致。
 * - 上游 `ReplaceEditRoute` 是导航参数类；本地没有对应物，用 `ReplaceEditRouteParams`
 *   平铺同名字段（id / pattern / isRegex / scope / isScopeTitle / isScopeContent），
 *   由页面从 Index 的 seed 状态构造。
 * - **粘贴规则的读取位置**。上游 `pasteRule()` 在容器里 `app.getClipText()`。鸿蒙读剪贴板
 *   在部分设备上需要用户授权，本地既有容器（`TxtTocRuleViewModel.ets:421-446`）的成熟做法
 *   就是容器内直接 `pasteboard.getSystemPasteboard().getData()`，本容器照抄该范式；
 *   若系统拒绝读取，会落到「剪贴板没有内容」这条提示，与空剪贴板同一出口。
 * - **两处文案走资源键**。上游 `NoStackTraceException("剪贴板为空")` / `("格式不对")` 是硬编码
 *   中文；本地用既有键 `clipboard_empty`（剪贴板没有内容）与 `invalid_format`（格式不正确），
 *   与 `TxtTocRuleViewModel.ets:431` / `:437` 同一口径。
 * - **`deleteGroups` 的实现路径**。上游 `repository.clearGroups(groups)` 走 DAO 的
 *   `UPDATE replace_rules SET group = NULL WHERE group IN (:groups)`，`IN` 对多值分组串
 *   （本地 `group` 允许 `"仙侠,都市"`）只能整串匹配，等于对多值串什么也不做。本地改用仓储
 *   已有的 `removeGroup(context, group)`（逐名从多值串里摘除，空串落成无分组），语义更完整，
 *   且不绕过仓储缓存。这是本地数据模型（多值分组串）导致的必要差异。
 * - **`save` 走仓储 `save`**。上游是 `repository.insert(rule)`（`insert or replace`），
 *   本地 `ReplaceRuleRepository.save` 内部同样走 `ReplaceRuleDao.insert`（`insert or replace`），
 *   但额外承担上游 `ReplaceRule.checkValid()` 的校验（pattern 非空、正则语法、结尾 `|`）
 *   与新规则的 `order = maxOrder + 1`，所以容器不再自己算 order。
 */
import { Context } from '@kit.AbilityKit';
import { pasteboard } from '@kit.BasicServicesKit';
import {
  ActiveField,
  ReplaceEditEffect,
  ReplaceEditIntent,
  ReplaceEditUiState,
  emptyReplaceEditUiState,
  replaceEditEffectNavigateBack,
  replaceEditEffectShowMessage
} from '../domain/contract/ReplaceEditContract';
import { ReplaceRule } from '../model/ReplaceRule';
import { ReplaceRuleDao } from '../data/dao/ReplaceRuleDao';
import { appContainer } from '../di/AppContainer';
import { AppLog } from '../lib/AppLog';
import { Strings } from '../lib/Strings';

/**
 * 上游 `ui/replace/ReplaceEditRoute.kt`（15 行）的本地形态。
 *
 * 上游多一个 `sessionId`（Koin ViewModel key 用），本地页面每次进编辑页重建容器，
 * 不需要 key，故不保留。
 */
export interface ReplaceEditRouteParams {
  id: number;
  pattern: string | undefined;
  isRegex: boolean;
  scope: string | undefined;
  isScopeTitle: boolean;
  isScopeContent: boolean;
}

/** 新建规则的默认路由参数（上游 `ReplaceEditRoute()` 的默认值：`id = -1`）。 */
export function defaultReplaceEditRouteParams(): ReplaceEditRouteParams {
  return {
    id: -1,
    pattern: undefined,
    isRegex: false,
    scope: undefined,
    isScopeTitle: false,
    isScopeContent: false
  };
}

/**
 * 默认分组名。上游硬编码 `"默认"`（`ReplaceEditViewModel.kt:89` / `:99` / `:117` / `:214`），
 * 不是资源键，本地照抄硬编码。
 */
const DEFAULT_GROUP: string = '默认';
/** 上游 `timeoutMillisecond = state.timeout.toLongOrNull() ?: 3000L` 的兜底值。 */
const DEFAULT_TIMEOUT_MS: number = 3000;
/** 上游 `ReplaceRule.order` 的默认值 `Int.MIN_VALUE`，拷贝规则时原样带出。 */
const DEFAULT_RULE_ORDER: number = -2147483648;
/** 剪贴板里没有可读文本时的兜底提示（上游 `"剪贴板为空"`）。 */
const MESSAGE_CLIPBOARD_EMPTY_KEY: string = 'clipboard_empty';
/** 剪贴板文本解析失败时的兜底提示（上游 `"格式不对"`）。 */
const MESSAGE_INVALID_FORMAT_KEY: string = 'invalid_format';
/** 规则已复制到剪贴板的提示（上游 `"规则已复制到剪贴板"`，本地有同名资源键）。 */
const MESSAGE_COPIED_KEY: string = 'rule_copied_to_clipboard';

/**
 * 上游 `state.timeout.toLongOrNull() ?: 3000L` 的严格等价物。
 *
 * 不能用 `parseInt`：Kotlin 的 `toLongOrNull` 对 `"3000abc"` 返回 null，
 * 而 `parseInt` 会返回 3000。这里用整数正则做严格判定。
 */
function parseTimeoutMillisecond(text: string): number {
  const trimmed: string = text.trim();
  if (!/^-?\d+$/.test(trimmed)) {
    return DEFAULT_TIMEOUT_MS;
  }
  const value: number = Number(trimmed);
  if (!Number.isFinite(value)) {
    return DEFAULT_TIMEOUT_MS;
  }
  return value;
}

/** 可变的界面状态实现，字段与契约接口逐项对应。 */
export class ReplaceEditUiStateModel implements ReplaceEditUiState {
  id: number = 0;
  name: string = '';
  group: string = DEFAULT_GROUP;
  pattern: string = '';
  replacement: string = '';
  isRegex: boolean = false;
  scope: string = '';
  scopeTitle: boolean = false;
  scopeContent: boolean = false;
  excludeScope: string = '';
  timeout: string = '3000';
  allGroups: string[] = [];
  showGroupDialog: boolean = false;
  activeField: ActiveField = ActiveField.None;

  constructor(state?: ReplaceEditUiState) {
    if (state === undefined) {
      return;
    }
    this.id = state.id;
    this.name = state.name;
    this.group = state.group;
    this.pattern = state.pattern;
    this.replacement = state.replacement;
    this.isRegex = state.isRegex;
    this.scope = state.scope;
    this.scopeTitle = state.scopeTitle;
    this.scopeContent = state.scopeContent;
    this.excludeScope = state.excludeScope;
    this.timeout = state.timeout;
    this.allGroups = state.allGroups.slice();
    this.showGroupDialog = state.showGroupDialog;
    this.activeField = state.activeField;
  }

  clone(): ReplaceEditUiStateModel {
    return new ReplaceEditUiStateModel(this);
  }

  /**
   * 上游 `getReplaceRuleFromState()`（`ReplaceEditViewModel.kt:112-128`）。
   *
   * `group` 为空或等于「默认」时落成空串（上游是 `null`，本地模型用空串表示无分组，
   * `ReplaceRuleDao` 写库时再转 `null`）。`order` 保持上游默认值，由 `save` 决定。
   */
  toRule(): ReplaceRule {
    return {
      id: this.id,
      name: this.name,
      group: (this.group === DEFAULT_GROUP || this.group.trim().length === 0) ? '' : this.group,
      pattern: this.pattern,
      replacement: this.replacement,
      scope: this.scope,
      scopeTitle: this.scopeTitle,
      scopeContent: this.scopeContent,
      excludeScope: this.excludeScope,
      isEnabled: true,
      isRegex: this.isRegex,
      timeoutMillisecond: parseTimeoutMillisecond(this.timeout),
      order: DEFAULT_RULE_ORDER
    };
  }
}

export class ReplaceEditViewModel {
  private state: ReplaceEditUiStateModel = new ReplaceEditUiStateModel(emptyReplaceEditUiState());
  private stateSink: ((state: ReplaceEditUiState) => void) | undefined = undefined;
  private effectSink: ((effect: ReplaceEditEffect) => void) | undefined = undefined;
  /** 上游构造参数 `route`：进入页面时带的编辑目标与预填字段。 */
  private route: ReplaceEditRouteParams = defaultReplaceEditRouteParams();
  private context: Context | undefined = undefined;
  private disposed: boolean = false;
  /** 异步动作串行链：保存 / 粘贴 / 删分组都不允许并发改写状态。 */
  private chain: Promise<void> = Promise.resolve();

  constructor(route: ReplaceEditRouteParams) {
    this.route = route;
    const initial: ReplaceEditUiStateModel = new ReplaceEditUiStateModel(emptyReplaceEditUiState());
    initial.id = route.id;
    this.state = initial;
  }

  bindStateSink(sink: (state: ReplaceEditUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: ReplaceEditEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): ReplaceEditUiState {
    return this.snapshot();
  }

  /** 页面 `aboutToDisappear` 调；上游对应 `onCleared()`，本容器没有需要取消的协程。 */
  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.effectSink = undefined;
    this.context = undefined;
  }

  /**
   * 注入宿主上下文并触发首屏加载（上游 `init { initData(); observeGroups() }`）。
   *
   * 两步顺序不能反：`initData()` 先把 id/pattern/scope 等预填进状态，`refreshGroups()`
   * 再补 `allGroups`（上游也是先 `initData()` 后 `observeGroups()`）。
   */
  initialize(context: Context | undefined): void {
    this.context = context;
    this.enqueue((): Promise<void> => this.initData());
  }

  onIntent(intent: ReplaceEditIntent): void {
    if (this.disposed) {
      return;
    }
    const kind: string = intent.kind;
    if (kind === 'OnNameChange') {
      // 上游 `onNameChange` 改值后紧跟着 `setActiveField(Name)`，两件事在同一次 update 里。
      this.mutate((state: ReplaceEditUiStateModel): void => {
        state.name = intent.textValue;
        state.activeField = ActiveField.Name;
      });
      return;
    }
    if (kind === 'OnPatternChange') {
      this.mutate((state: ReplaceEditUiStateModel): void => {
        state.pattern = intent.textValue;
        state.activeField = ActiveField.Pattern;
      });
      return;
    }
    if (kind === 'OnReplacementChange') {
      this.mutate((state: ReplaceEditUiStateModel): void => {
        state.replacement = intent.textValue;
        state.activeField = ActiveField.Replacement;
      });
      return;
    }
    if (kind === 'OnScopeChange') {
      this.mutate((state: ReplaceEditUiStateModel): void => {
        state.scope = intent.textValue;
        state.activeField = ActiveField.Scope;
      });
      return;
    }
    if (kind === 'OnExcludeScopeChange') {
      this.mutate((state: ReplaceEditUiStateModel): void => {
        state.excludeScope = intent.textValue;
        state.activeField = ActiveField.Exclude;
      });
      return;
    }
    if (kind === 'OnGroupChange') {
      this.mutate((state: ReplaceEditUiStateModel): void => {
        state.group = intent.textValue;
      });
      return;
    }
    if (kind === 'OnRegexChange') {
      this.mutate((state: ReplaceEditUiStateModel): void => {
        state.isRegex = intent.boolValue;
      });
      return;
    }
    if (kind === 'OnScopeTitleChange') {
      this.mutate((state: ReplaceEditUiStateModel): void => {
        state.scopeTitle = intent.boolValue;
      });
      return;
    }
    if (kind === 'OnScopeContentChange') {
      this.mutate((state: ReplaceEditUiStateModel): void => {
        state.scopeContent = intent.boolValue;
      });
      return;
    }
    if (kind === 'OnTimeoutChange') {
      this.mutate((state: ReplaceEditUiStateModel): void => {
        state.timeout = intent.textValue;
      });
      return;
    }
    if (kind === 'SetActiveField') {
      this.mutate((state: ReplaceEditUiStateModel): void => {
        state.activeField = intent.field;
      });
      return;
    }
    if (kind === 'InsertTextAtCursor') {
      this.insertTextAtCursor(intent.textValue);
      return;
    }
    if (kind === 'ToggleGroupDialog') {
      this.mutate((state: ReplaceEditUiStateModel): void => {
        state.showGroupDialog = intent.boolValue;
      });
      return;
    }
    if (kind === 'DeleteGroups') {
      this.enqueue((): Promise<void> => this.deleteGroups(intent.groups));
      return;
    }
    if (kind === 'CopyRule') {
      this.enqueue((): Promise<void> => this.copyRule());
      return;
    }
    if (kind === 'PasteRule') {
      this.enqueue((): Promise<void> => this.pasteRule());
      return;
    }
    if (kind === 'Save') {
      this.enqueue((): Promise<void> => this.save());
      return;
    }
  }

  /**
   * 上游 `initData()`（`:62-84`）：`route.id > 0` 读库回填，否则按路由预填。
   *
   * 新建分支**不动** `group`（保持「默认」）与 `timeout`（保持 `'3000'`）——上游也没动。
   */
  private async initData(): Promise<void> {
    const context: Context | undefined = this.context;
    if (this.route.id > 0 && context !== undefined) {
      const rule: ReplaceRule | undefined = await ReplaceRuleDao.findById(context, this.route.id);
      if (rule !== undefined) {
        this.updateStateFromRule(rule);
      }
    } else {
      this.mutate((state: ReplaceEditUiStateModel): void => {
        state.id = this.route.id;
        state.name = this.route.pattern !== undefined ? this.route.pattern : '';
        state.pattern = this.route.pattern !== undefined ? this.route.pattern : '';
        state.isRegex = this.route.isRegex;
        state.scope = this.route.scope !== undefined ? this.route.scope : '';
        state.scopeTitle = this.route.isScopeTitle;
        state.scopeContent = this.route.isScopeContent;
        state.excludeScope = '';
      });
    }
    this.refreshGroups();
  }

  /** 上游 `observeGroups()`（`:86-92`）：`allGroups = listOf("默认") + groups`。 */
  private refreshGroups(): void {
    const groups: string[] = appContainer().replaceRule.getGroups();
    const all: string[] = [DEFAULT_GROUP];
    groups.forEach((group: string) => {
      if (group.length > 0 && !all.includes(group)) {
        all.push(group);
      }
    });
    this.mutate((state: ReplaceEditUiStateModel): void => {
      state.allGroups = all;
    });
  }

  /** 上游 `updateStateFromRule(rule)`（`:94-110`）：回填除 `allGroups` 外的全部字段。 */
  private updateStateFromRule(rule: ReplaceRule): void {
    this.mutate((state: ReplaceEditUiStateModel): void => {
      state.id = rule.id;
      state.name = rule.name;
      state.group = rule.group.length > 0 ? rule.group : DEFAULT_GROUP;
      state.pattern = rule.pattern;
      state.replacement = rule.replacement;
      state.isRegex = rule.isRegex;
      state.scopeTitle = rule.scopeTitle;
      state.scopeContent = rule.scopeContent;
      state.scope = rule.scope;
      state.excludeScope = rule.excludeScope;
      state.timeout = `${rule.timeoutMillisecond}`;
    });
  }

  /**
   * 上游 `copyRule()`（`:130-137`）：把当前表单序列化成 JSON 放进剪贴板。
   *
   * 上游 `GSON.toJson(ReplaceRule)` 序列化整个实体（含 `order`），本地 `JSON.stringify`
   * 同样带全部字段，粘回去时字段一一对应。
   */
  private async copyRule(): Promise<void> {
    const text: string = JSON.stringify(this.state.toRule());
    try {
      await pasteboard.getSystemPasteboard()
        .setData(pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text));
      this.emit(replaceEditEffectShowMessage(Strings.get(MESSAGE_COPIED_KEY)));
    } catch (error) {
      AppLog.put(`复制替换规则失败：${error instanceof Error ? error.message : String(error)}`, error);
      this.emit(replaceEditEffectShowMessage(Strings.get(MESSAGE_INVALID_FORMAT_KEY)));
    }
  }

  /**
   * 上游 `pasteRule()`（`:139-157`）：读剪贴板 → 解析成规则 → 回填表单。
   *
   * 上游三处出口：空剪贴板「剪贴板为空」、解析失败「格式不对」、成功不弹提示。
   * 本地空剪贴板与解析失败各用一条既有资源键（见文件头）。
   */
  private async pasteRule(): Promise<void> {
    let text: string = '';
    try {
      const data: pasteboard.PasteData = await pasteboard.getSystemPasteboard().getData();
      const count: number = data.getRecordCount();
      if (count > 0) {
        text = data.getRecord(0).toPlainText();
      }
    } catch (error) {
      AppLog.put(`读取剪贴板失败：${error instanceof Error ? error.message : String(error)}`, error);
      text = '';
    }
    this.applyPastedRuleText(text);
  }

  /**
   * 解析剪贴板文本并回填表单（上游 `pasteRule()` 的解析段，`:149-157`）。
   *
   * 公开的原因：鸿蒙读剪贴板必须经 `PasteButton` 拿一次用户授权（`RssSourceEditPage.ets`
   * 的既有结论），所以页面在授权回调里已经拿到文本，直接调这里，不必再走一遍
   * `pasteboard.getData()` —— 那条路径在部分设备上读不到内容，会误报「剪贴板为空」。
   * 两条出口与上游一致：解析失败提示，成功不提示。
   */
  applyPastedRuleText(text: string): void {
    if (this.disposed) {
      return;
    }
    if (text === undefined || text === null || text.trim().length === 0) {
      this.emit(replaceEditEffectShowMessage(Strings.get(MESSAGE_CLIPBOARD_EMPTY_KEY)));
      return;
    }
    let parsed: ReplaceRule | undefined = undefined;
    try {
      const raw: ReplaceRule = JSON.parse(text) as ReplaceRule;
      // 上游 `fromJsonObject<ReplaceRule>(text).getOrNull()` 对非对象或字段类型不符返回 null。
      if (raw === null || raw === undefined || typeof raw.pattern !== 'string') {
        parsed = undefined;
      } else {
        parsed = raw;
      }
    } catch (error) {
      AppLog.put(`剪贴板规则解析失败：${error instanceof Error ? error.message : String(error)}`, error);
      parsed = undefined;
    }
    if (parsed === undefined) {
      this.emit(replaceEditEffectShowMessage(Strings.get(MESSAGE_INVALID_FORMAT_KEY)));
      return;
    }
    this.updateStateFromRule(parsed);
  }

  /**
   * 上游 `insertTextAtCursor(text)`（`:195-204`）：按 `activeField` 追加到对应输入框。
   *
   * `ActiveField.None` 时什么都不做；`timeout` 不在追加范围内（上游也没有）。
   */
  private insertTextAtCursor(text: string): void {
    this.mutate((state: ReplaceEditUiStateModel): void => {
      if (state.activeField === ActiveField.Name) {
        state.name = state.name + text;
      } else if (state.activeField === ActiveField.Pattern) {
        state.pattern = state.pattern + text;
      } else if (state.activeField === ActiveField.Replacement) {
        state.replacement = state.replacement + text;
      } else if (state.activeField === ActiveField.Scope) {
        state.scope = state.scope + text;
      } else if (state.activeField === ActiveField.Exclude) {
        state.excludeScope = state.excludeScope + text;
      }
    });
  }

  /**
   * 上游 `save()`（`:206-233`）：组装实体 → 落库 → `NavigateBack`。
   *
   * 编辑已有规则时保留原 `id` / `isEnabled` / `order`；新建时 `id` 取 `Date.now()`
   * （上游 `System.currentTimeMillis()`），`order` 交给仓储按 `maxOrder + 1` 分配。
   */
  private async save(): Promise<void> {
    const context: Context | undefined = this.context;
    if (context === undefined) {
      this.emit(replaceEditEffectShowMessage(Strings.get(MESSAGE_INVALID_FORMAT_KEY)));
      return;
    }
    const state: ReplaceEditUiState = this.snapshot();
    let existingRule: ReplaceRule | undefined = undefined;
    if (state.id > 0) {
      existingRule = await ReplaceRuleDao.findById(context, state.id);
    }
    const base: ReplaceRule = this.state.toRule();
    const rule: ReplaceRule = {
      id: existingRule !== undefined ? existingRule.id : (state.id <= 0 ? Date.now() : state.id),
      name: base.name,
      group: base.group,
      pattern: base.pattern,
      replacement: base.replacement,
      scope: base.scope,
      scopeTitle: base.scopeTitle,
      scopeContent: base.scopeContent,
      excludeScope: base.excludeScope,
      isEnabled: existingRule !== undefined ? existingRule.isEnabled : true,
      isRegex: base.isRegex,
      timeoutMillisecond: base.timeoutMillisecond,
      order: existingRule !== undefined ? existingRule.order : DEFAULT_RULE_ORDER
    };
    try {
      await appContainer().replaceRule.save(context, rule);
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      this.emit(replaceEditEffectShowMessage(message.length > 0 ? message : Strings.get(MESSAGE_INVALID_FORMAT_KEY)));
      return;
    }
    this.emit(replaceEditEffectNavigateBack());
  }

  /**
   * 上游 `deleteGroups(groups)`（`:236-241`）：清空这些分组 → 关对话框。
   *
   * 上游走 DAO 的 `clearGroups`（`group IN (...)`），对多值分组串无效；本地改走仓储
   * `removeGroup` 逐名摘除（见文件头说明），删完重新拉一次分组列表。
   */
  private async deleteGroups(groups: string[]): Promise<void> {
    const context: Context | undefined = this.context;
    if (context !== undefined) {
      for (let index = 0; index < groups.length; index++) {
        const group: string = groups[index];
        if (group.length === 0 || group === DEFAULT_GROUP) {
          continue;
        }
        try {
          await appContainer().replaceRule.removeGroup(context, group);
        } catch (error) {
          AppLog.put(`删除替换分组失败：${error instanceof Error ? error.message : String(error)}`, error);
        }
      }
    }
    this.mutate((state: ReplaceEditUiStateModel): void => {
      state.showGroupDialog = false;
    });
    this.refreshGroups();
  }

  private enqueue(task: () => Promise<void>): void {
    this.chain = this.chain.then(task).catch((error: Error): void => {
      const message: string = error instanceof Error ? error.message : String(error);
      this.emit(replaceEditEffectShowMessage(message.length > 0 ? message : Strings.get(MESSAGE_INVALID_FORMAT_KEY)));
    });
  }

  private mutate(change: (state: ReplaceEditUiStateModel) => void): void {
    if (this.disposed) {
      return;
    }
    const next: ReplaceEditUiStateModel = this.state.clone();
    change(next);
    this.state = next;
    const sink = this.stateSink;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
  }

  private snapshot(): ReplaceEditUiState {
    return this.state.clone();
  }

  private emit(effect: ReplaceEditEffect): void {
    const sink = this.effectSink;
    if (sink !== undefined) {
      sink(effect);
    }
  }
}
