/**
 * 替换规则管理页状态容器。
 *
 * 逐项对齐上游 `ui/replace/ReplaceRuleViewModel.kt`（497 行）+ 基类
 * `base/BaseRuleViewModel.kt`（315 行）：
 *   - 基类负责搜索键、选中集合、搜索态、上传态、导入态与 `localItems`（拖拽临时顺序）；
 *     本类只补上游子类的 43 支 intent 与私有动作；
 *   - 上游 `_sortMode` / `_group` 是两条独立 StateFlow，本地收进容器字段，
 *     由 `compose()` 拼进 `ReplaceRuleUiState`；
 *   - 上游 `_bookState`（某本书的替换生效状态）同样是独立 StateFlow，
 *     本地按字段收进同一个状态模型；
 *   - `SaveSortOrder` 只在 `localItems` 非空时落库，落完清掉临时顺序；
 *   - `saveImportedRules()` 的三项覆盖（保留原名 / 指定分组 / 新增分组）逐条照上游。
 *
 * 四处本地适配，都在代码处注明：
 *   1. **主键类型**。上游 `BaseRuleViewModel<T, E, ID, S>` 的 ID 是 `Long`，
 *      本页契约 `ReplaceRuleItemUi.id` 也是 `number`；本地基类把主键统一成 `string`
 *      （书源、订阅源的主键都是字符串）。所以用包装行 `ReplaceRuleRow`
 *      （`id: string` + 原 `item`）交给基类，出状态时再拆回 `ReplaceRuleItemUi[]`。
 *   2. **无 Flow**。上游 `rawDataFlow` 是 `combine(_group, _sortMode).flatMapLatest{...}`
 *      的响应式链，本地用「`getAll()` + 内存过滤/排序」代替，每次动作后 `refresh()`；
 *      分组列表用 `getGroups()` 现算（上游 `flowGroups()` 同样是现取）。
 *   3. **`ReadBook` 全局不存在**。上游 `initBookData` / `toggleReplaceEnable` /
 *      `loadContentProcesses` 读 `ReadBook.book`、`ReadBook.durChapterIndex`、
 *      `ReadBook.saveRead()`，本地没有这些全局，改由页面用 `setBookContext()`
 *      注入当前书与章节下标；`effectiveReplaceRules` 从 `ReadBookContract` 的同名
 *      状态字段取，页面通过 `setEffectiveReplaceRules()` 注入。
 *   4. **`BookContentProcess.toContentProcessItemUi`** 上游用 GSON，本地用
 *      `JSON.parse`；解析失败返回 `undefined`（与上游 `?: return null` 等价）。
 */

import { Context } from '@kit.AbilityKit';
import { pasteboard } from '@kit.BasicServicesKit';
import { fileIo } from '@kit.CoreFileKit';
import {
  ContentProcessConfigUiState,
  ContentProcessItemUi,
  ReplaceRuleEffect,
  ReplaceRuleIntent,
  ReplaceRuleItemUi,
  ReplaceRuleUiState,
  emptyReplaceRuleUiState,
  replaceRuleEffectOpenReplaceEditor,
  replaceRuleEffectShowMessage,
  replaceRuleItemUiToEntity
} from '../domain/contract/ReplaceRuleContract';
import {
  BaseImportUiState,
  IMPORT_STATE_SUCCESS,
  ImportItemWrapper,
  InteractionState,
  SelectableItem,
  copyInteractionState,
  importStateIdle
} from '../domain/contract/UiStateBasics';
import { Book } from '../model/Book';
import {
  BookContentProcess,
  CONTENT_PROCESS_STATUS_ACTIVE
} from '../model/BookContentProcess';
import { TextProcessAction, TextProcessAnchor } from '../domain/model/BookContentProcessModels';
import { ReplaceRule } from '../model/ReplaceRule';
import { ReplaceRuleImporter } from '../data/repository/ReplaceRuleImporter';
import { ReplaceRuleRepository } from '../data/repository/ReplaceRuleRepository';
import { appContainer } from '../di/AppContainer';
import { AppLog } from '../lib/AppLog';
import { Strings } from '../lib/Strings';
import { DirectLinkRule, DirectLinkUpload, DirectLinkUploadStore } from '../lib/DirectLinkUpload';
import { BaseRuleEvent, BaseRuleViewModel, RuleEntityAdapter } from './BaseRuleViewModel';

/**
 * 基类要的 UI 行：`id` 必须是字符串（基类统一用 string 主键），
 * `item` 保留契约里的数字主键视图。
 */
export class ReplaceRuleRow implements SelectableItem<string> {
  id: string;
  item: ReplaceRuleItemUi;

  constructor(item: ReplaceRuleItemUi) {
    this.id = `${item.id}`;
    this.item = item;
  }
}

/** 可变的界面状态实现，字段与契约接口逐项对应。 */
export class ReplaceRuleUiStateModel implements ReplaceRuleUiState {
  items: ReplaceRuleItemUi[] = [];
  /** 契约 `ListUiState.selectedIds` 是 `string[]`（基类把主键统一成字符串），不能写 `number[]`。 */
  selectedIds: string[] = [];
  searchKey: string = '';
  sortMode: string = 'desc';
  selectedGroup: string | undefined = undefined;
  interaction: InteractionState = { isSearchMode: false, isUploading: false, isLoading: false };
  bookUrl: string | undefined = undefined;
  replaceEnabled: boolean = false;
  effectiveRules: ReplaceRule[] = [];
  chineseConvertActive: boolean = false;
  reSegmentActive: boolean = false;
  contentProcessState: ContentProcessUiStateModel = new ContentProcessUiStateModel();
  showEffectiveReplaces: boolean = false;
  showContentProcesses: boolean = false;

  constructor(state?: ReplaceRuleUiState) {
    if (state !== undefined) {
      this.items = ReplaceRuleUiStateModel.copyItems(state.items);
      this.selectedIds = state.selectedIds.slice();
      this.searchKey = state.searchKey;
      this.sortMode = state.sortMode;
      this.selectedGroup = state.selectedGroup;
      this.interaction = copyInteractionState(state.interaction);
      this.bookUrl = state.bookUrl;
      this.replaceEnabled = state.replaceEnabled;
      this.effectiveRules = ReplaceRuleUiStateModel.copyRules(state.effectiveRules);
      this.chineseConvertActive = state.chineseConvertActive;
      this.reSegmentActive = state.reSegmentActive;
      this.contentProcessState = new ContentProcessUiStateModel(state.contentProcessState);
      this.showEffectiveReplaces = state.showEffectiveReplaces;
      this.showContentProcesses = state.showContentProcesses;
    }
  }

  /** 深拷贝：状态快照不能与调用方共享引用。 */
  clone(): ReplaceRuleUiStateModel {
    return new ReplaceRuleUiStateModel(this);
  }

  /** 逐条复制（ArkTS 不能对象展开，也不能让快照与内部数组同引用）。 */
  static copyItems(items: ReplaceRuleItemUi[]): ReplaceRuleItemUi[] {
    return items.map((item: ReplaceRuleItemUi): ReplaceRuleItemUi => {
      const copy: ReplaceRuleItemUi = {
        id: item.id,
        name: item.name,
        isEnabled: item.isEnabled,
        pattern: item.pattern,
        replacement: item.replacement,
        scopeTitle: item.scopeTitle,
        scopeContent: item.scopeContent,
        isRegex: item.isRegex,
        timeoutMillisecond: item.timeoutMillisecond,
        order: item.order
      };
      // 三个可空字段：只有原值存在时才带上，保持 `undefined` 语义。
      if (item.group !== undefined) {
        copy.group = item.group;
      }
      if (item.scope !== undefined) {
        copy.scope = item.scope;
      }
      if (item.excludeScope !== undefined) {
        copy.excludeScope = item.excludeScope;
      }
      return copy;
    });
  }

  /** 上游 `ReplaceRule` 是 data class，本地手写逐字段拷贝。 */
  static copyRule(rule: ReplaceRule): ReplaceRule {
    return {
      id: rule.id,
      name: rule.name,
      group: rule.group,
      pattern: rule.pattern,
      replacement: rule.replacement,
      scope: rule.scope,
      scopeTitle: rule.scopeTitle,
      scopeContent: rule.scopeContent,
      excludeScope: rule.excludeScope,
      isEnabled: rule.isEnabled,
      isRegex: rule.isRegex,
      timeoutMillisecond: rule.timeoutMillisecond,
      order: rule.order
    };
  }

  static copyRules(rules: ReplaceRule[]): ReplaceRule[] {
    return rules.map((rule: ReplaceRule): ReplaceRule => ReplaceRuleUiStateModel.copyRule(rule));
  }
}

/** 契约 `ContentProcessConfigUiState` 的可变实现。 */
export class ContentProcessUiStateModel {
  isLoading: boolean = false;
  items: ContentProcessItemUi[] = [];
  deleteItem: ContentProcessItemUi | undefined = undefined;
  errorMessage: string | undefined = undefined;

  constructor(state?: ContentProcessUiStateModel | ContentProcessConfigUiState | ContentProcessItemUi[]) {
    // 构造入参有两种：来自契约的配置态，或直接给一批条目（`loadContentProcesses` 用）。
    if (state !== undefined && !Array.isArray(state)) {
      this.isLoading = state.isLoading;
      this.items = ContentProcessUiStateModel.copyItems(state.items);
      this.deleteItem = state.deleteItem === undefined ? undefined
        : ContentProcessUiStateModel.copyItem(state.deleteItem);
      this.errorMessage = state.errorMessage;
    } else if (Array.isArray(state)) {
      this.items = ContentProcessUiStateModel.copyItems(state);
    }
  }

  clone(): ContentProcessUiStateModel {
    return new ContentProcessUiStateModel(this);
  }

  static copyItem(item: ContentProcessItemUi): ContentProcessItemUi {
    return {
      id: item.id,
      kind: item.kind,
      actionType: item.actionType,
      enabled: item.enabled,
      chapterIndex: item.chapterIndex,
      selectedText: item.selectedText,
      replacementText: item.replacementText,
      createdAt: item.createdAt
    };
  }

  static copyItems(items: ContentProcessItemUi[]): ContentProcessItemUi[] {
    return items.map((item: ContentProcessItemUi): ContentProcessItemUi =>
      ContentProcessUiStateModel.copyItem(item));
  }
}

/** 上游 `PreferKey.replaceSortMode` 的本地等价键（与仓储的 `getSortMode` 同一份存储）。 */
const SORT_MODE_DESC: string = 'desc';
const SORT_MODE_ASC: string = 'asc';
const SORT_MODE_NAME_ASC: string = 'name_asc';
const SORT_MODE_NAME_DESC: string = 'name_desc';
/** 上游 `setGroup("全部")` 的哨兵文案。 */
const GROUP_ALL: string = '全部';
/** 上游 `setGroup("未分组")` 的哨兵文案。 */
const GROUP_NONE: string = '未分组';

export class ReplaceRuleViewModel extends BaseRuleViewModel<ReplaceRuleRow, ReplaceRule> {

  private state: ReplaceRuleUiStateModel = new ReplaceRuleUiStateModel(emptyReplaceRuleUiState());
  private stateSink: ((state: ReplaceRuleUiState) => void) | undefined = undefined;
  private effectSink: ((effect: ReplaceRuleEffect) => void) | undefined = undefined;
  /**
   * 导入态单独一条通道。
   * 上游把 `importState` 当独立 StateFlow 喂给 `BatchImportDialog`，不在 `ListUiState` 里；
   * 本地契约的 `ReplaceRuleUiState` 也没有这个字段，所以不能塞进 uiState。
   */
  private importSink: ((state: BaseImportUiState<ReplaceRule>) => void) | undefined = undefined;
  private contextValue: Context | undefined = undefined;
  private initialized: boolean = false;
  /** 上游 `initialValue = ReplaceRuleUiState(interaction = InteractionState(isLoading = true))`。 */
  private loadedOnce: boolean = false;
  /** 串行任务链：所有写库按调用顺序执行，避免连点两次开关时并发写同一张表。 */
  private taskChain: Promise<void> = Promise.resolve();
  /** 上游 `_sortMode`。 */
  private sortModeValue: string = SORT_MODE_DESC;
  /** 上游 `_group`：`undefined` = 全部（上游 `MutableStateFlow<String?>(null)`）。 */
  private groupValue: string | undefined = undefined;
  /** 上游 `_bookState`：只在使用「某本书的替换规则」时生效。 */
  private bookUrlValue: string | undefined = undefined;
  private replaceEnabledValue: boolean = false;
  private effectiveRulesValue: ReplaceRule[] = [];
  private chineseConvertActiveValue: boolean = false;
  private reSegmentActiveValue: boolean = false;
  private contentProcessStateValue: ContentProcessUiStateModel = new ContentProcessUiStateModel();
  private showEffectiveReplacesValue: boolean = false;
  private showContentProcessesValue: boolean = false;
  /**
   * 当前书与章节下标：上游读 `ReadBook.book` / `ReadBook.durChapterIndex`，
   * 本地没有这个全局，由页面 `setBookContext()` 注入。
   */
  private bookValue: Book | undefined = undefined;
  private chapterIndexValue: number = 0;

  constructor() {
    super(new ReplaceRuleAdapter((effect: ReplaceRuleEffect) => this.emit(effect),
      () => this.context()));
    // 上游初始状态是 `InteractionState(isLoading = true)`，首次 refresh 完才落 false。
    this.state.interaction = { isSearchMode: false, isUploading: false, isLoading: true };
  }

  bindStateSink(sink: (state: ReplaceRuleUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: ReplaceRuleEffect) => void): void {
    this.effectSink = sink;
  }

  /** 绑定导入态通道；绑定即回推当前值，页面首帧就能判断要不要弹预览面板。 */
  bindImportSink(sink: (state: BaseImportUiState<ReplaceRule>) => void): void {
    this.importSink = sink;
    sink(this.importState());
  }

  currentState(): ReplaceRuleUiState {
    return this.snapshot();
  }

  /**
   * 等串行任务链清空。
   *
   * 上游分组管理面板靠 `repository.flowGroups()` 的 StateFlow 自动重推，回调返回 Unit 即可；
   * 本地没有 Flow，`ReplaceRuleGroupSheet` 的回调要等落盘完成再刷新自己那份分组清单，
   * 所以把任务链尾暴露出去，让调用方 await。
   */
  awaitIdle(): Promise<void> {
    return this.taskChain;
  }

  /**
   * 上游 `val allGroups: StateFlow<List<String>> = repository.flowGroups()`。
   *
   * 本地仓储没有 Flow，直接现取（`getGroups()` 读的是内存缓存，不产生额外 IO）。
   * 页面每次状态变更后调它重算分组 tab，与上游 `tabItems = listOf("全部") + groups` 对应。
   */
  allGroups(): string[] {
    return appContainer().replaceRule.getGroups();
  }

  /**
   * 注入当前书与章节下标（上游读 `ReadBook.book` / `ReadBook.durChapterIndex`）。
   *
   * 只有打开「某本书的替换规则」时才需要；普通规则管理页传 `undefined`。
   */
  setBookContext(book: Book | undefined, chapterIndex: number): void {
    this.bookValue = book;
    this.chapterIndexValue = chapterIndex;
  }

  /**
   * 注入当前章真正生效的规则（上游 `chapterInput?.content?.effectiveReplaceRules`）。
   *
   * 上游从阅读页的章节输入窗口取，本地由阅读页把 `ReadBookContract` 里的同名字段传进来。
   */
  setEffectiveReplaceRules(rules: ReplaceRule[]): void {
    this.effectiveRulesValue = ReplaceRuleUiStateModel.copyRules(rules);
    this.publish();
  }

  /** 幂等初始化：首次拉一次全量（对齐上游 `rawDataFlow` 的首帧）。 */
  initialize(context: Context): void {
    this.contextValue = context;
    const adapter: ReplaceRuleAdapter = this.adapter as ReplaceRuleAdapter;
    adapter.bindImportState((): BaseImportUiState<ReplaceRule> => this.importState());
    adapter.bindSortMode((): string => this.sortModeValue);
    const first: boolean = !this.initialized;
    this.initialized = true;
    if (first) {
      // 上游 `_sortMode` 初值取自偏好设置（`getPrefString(PreferKey.replaceSortMode, "desc")`）。
      this.sortModeValue = appContainer().replaceRule.getSortMode();
      this.enqueue(async (): Promise<void> => {
        await this.refresh();
        this.loadedOnce = true;
        this.publish();
      });
    }
  }

  dispose(): void {
    this.stateSink = undefined;
    this.effectSink = undefined;
    this.importSink = undefined;
    super.dispose();
  }

  // ---- 上游 `onIntent` 43 支 ----

  onIntent(intent: ReplaceRuleIntent): void {
    switch (intent.kind) {
      case 'SetSearchMode':
        this.setSearchMode(intent.boolValue);
        break;
      case 'UpdateSearchQuery':
        this.setSearchKey(intent.textValue);
        break;
      case 'ClearSelection':
        this.setSelection(new Set<string>());
        break;
      case 'SelectAll':
        this.selectAll();
        break;
      case 'InvertSelection':
        this.invertSelection();
        break;
      case 'SetSelection':
        this.setSelection(this.stringIds(intent.ids));
        break;
      case 'ToggleSelection':
        this.toggleSelection(`${intent.id}`);
        break;
      case 'EnableSelection':
        this.enqueueSelection((ids: number[]): Promise<number> =>
          this.repository().setEnabledBatch(this.context(), ids, true));
        break;
      case 'DisableSelection':
        this.enqueueSelection((ids: number[]): Promise<number> =>
          this.repository().setEnabledBatch(this.context(), ids, false));
        break;
      case 'DeleteSelection':
        this.enqueueSelection((ids: number[]): Promise<number> =>
          this.repository().removeBatch(this.context(), ids));
        break;
      case 'UploadSelection':
        this.enqueue(async (): Promise<void> => {
          await this.uploadSelectedRules(this.items());
        });
        break;
      case 'ExportSelection':
        this.exportSelection(intent.secondText);
        break;
      case 'MoveItem':
        this.moveItemInList(intent.numberValue, intent.secondNumber);
        break;
      case 'SaveSortOrder':
        this.saveSortOrder();
        break;
      case 'DeleteRule':
        this.deleteRule(intent.rule);
        break;
      case 'SetRuleEnabled':
        this.setRuleEnabled(intent.id, intent.boolValue);
        break;
      case 'CopyRule':
        this.copyRule(intent.rule);
        break;
      case 'ImportSource':
        this.enqueue(async (): Promise<void> => {
          await this.importSource(intent.textValue);
          // 解析结果要立刻进预览面板：Loading → Success/Error 三态都在这一步推进。
          this.publishImport();
        });
        break;
      case 'CancelImport':
        this.cancelImport();
        this.publishImport();
        break;
      case 'ToggleImportSelection':
        this.toggleImportSelection(intent.numberValue);
        this.publishImport();
        break;
      case 'ToggleImportAll':
        this.toggleImportAll(intent.boolValue);
        this.publishImport();
        break;
      case 'UpdateImportItem':
        if (intent.rule !== undefined) {
          this.updateImportItem(intent.numberValue, intent.rule);
          this.publishImport();
        }
        break;
      case 'SaveImportedRules':
        this.enqueue(async (): Promise<void> => {
          await this.confirmImport();
          await this.refresh();
          this.publishImport();
        });
        break;
      case 'SetGroup':
        this.setGroup(intent.groupName);
        break;
      case 'SetSortMode':
        this.setSortMode(intent.textValue);
        break;
      case 'ToTop':
        this.toTop(intent.rule);
        break;
      case 'ToBottom':
        this.toBottom(intent.rule);
        break;
      case 'TopSelectByIds':
        this.topSelectByIds(intent.ids);
        break;
      case 'BottomSelectByIds':
        this.bottomSelectByIds(intent.ids);
        break;
      case 'AddGroup':
        this.addGroup(intent.textValue);
        break;
      case 'DeleteGroup':
        this.deleteGroup(intent.textValue);
        break;
      case 'DeleteGroups':
        this.deleteGroups(intent.groups);
        break;
      case 'UpGroup':
        this.upGroup(intent.textValue, intent.newGroup);
        break;
      case 'InitBookData':
        this.initBookData(intent.textValue);
        break;
      case 'ToggleReplaceEnable':
        this.toggleReplaceEnable();
        break;
      case 'ShowEffectiveReplaces':
        this.showEffectiveReplacesValue = true;
        break;
      case 'ShowContentProcesses':
        this.showContentProcessesValue = true;
        this.loadContentProcesses();
        break;
      case 'DismissEffectiveReplaces':
        this.showEffectiveReplacesValue = false;
        break;
      case 'DismissContentProcesses':
        this.showContentProcessesValue = false;
        break;
      case 'DisableEffectiveRule':
        this.disableEffectiveRule(intent.rule);
        break;
      case 'DisableChineseConverter':
        this.disableChineseConverter();
        break;
      case 'DisableReSegment':
        this.disableReSegment();
        break;
      case 'ToggleContentProcess':
        this.toggleContentProcess(intent.secondText, intent.boolValue);
        break;
      case 'RequestDeleteContentProcess':
        if (intent.contentProcessItem !== undefined) {
          this.contentProcessStateValue.deleteItem =
            ContentProcessUiStateModel.copyItem(intent.contentProcessItem);
        }
        break;
      case 'ConfirmDeleteContentProcess':
        this.confirmDeleteContentProcess();
        break;
      case 'DismissDeleteContentProcess':
        this.contentProcessStateValue.deleteItem = undefined;
        break;
      default:
        break;
    }
    // 上游的 `_sortMode` / `_group` / `_selectedIds` / `_searchKey` / `_searchMode` /
    // `_localItems` 都是 `MutableStateFlow`，改完自动重发；本地是普通字段，只靠
    // `enqueue` 完成后那次 `publish()` 推送，纯内存的同步动作（全选、反选、单选、
    // 进出搜索、移动行、切分组、切排序）就永远到不了界面。这里统一补一次推送，
    // 异步分支多推一帧无害（`publish` 幂等，且判过 `isDisposed`）。
    this.publish();
  }

  // ---- 上游子类私有动作 ----

  /** 上游 `selectAll()`：全量 items 的 id 进选中集合。 */
  private selectAll(): void {
    const next: Set<string> = new Set<string>();
    const rows: ReplaceRuleRow[] = this.items();
    for (let i = 0; i < rows.length; i++) {
      next.add(rows[i].id);
    }
    this.setSelection(next);
  }

  /** 上游 `invertSelection()`：`items - selectedIds`。 */
  private invertSelection(): void {
    const current: Set<string> = this.selectedIds();
    const next: Set<string> = new Set<string>();
    const rows: ReplaceRuleRow[] = this.items();
    for (let i = 0; i < rows.length; i++) {
      if (!current.has(rows[i].id)) {
        next.add(rows[i].id);
      }
    }
    this.setSelection(next);
  }

  /**
   * 上游 `EnableSelection` / `DisableSelection` / `DeleteSelection` 的公共形状：
   * 取当前选中集合 → 批量操作 → 清空选中。上游是三个独立方法，形状完全一致。
   */
  private enqueueSelection(operation: (ids: number[]) => Promise<number>): void {
    const ids: number[] = this.numberIds();
    this.setSelection(new Set<string>());
    if (ids.length === 0) {
      return;
    }
    this.enqueue(async (): Promise<void> => {
      await operation(ids);
      await this.refresh();
    });
  }

  /** 上游 `setGroup(groupName)`：`"全部"` 或空 → `null`。 */
  private setGroup(groupName: string | undefined): void {
    if (groupName === undefined || groupName.trim().length === 0 || groupName === GROUP_ALL) {
      this.groupValue = undefined;
    } else {
      this.groupValue = groupName;
    }
    // 上游换分组走 `flatMapLatest` 重取；本地把分组名写进基类的 groupFilter，
    // 由适配器的 `filterData` 在搜索词为空时拿它当搜索键（与上游同一处逻辑）。
    this.setGroupFilter(this.groupValue);
    this.enqueue(async (): Promise<void> => {
      await this.refresh();
    });
  }

  /** 上游 `setSortMode(mode)`：写内存 + 落偏好。 */
  private setSortMode(mode: string): void {
    this.sortModeValue = mode;
    this.enqueue(async (): Promise<void> => {
      await this.repository().setSortMode(this.context(), mode);
      await this.refresh();
    });
  }

  /** 上游 `saveSortOrder()`：只在有临时顺序时落库，落完清掉。 */
  private saveSortOrder(): void {
    const local: ReplaceRuleRow[] | undefined = this.localItems();
    if (local === undefined) {
      return;
    }
    const orderedIds: number[] = local.map((row: ReplaceRuleRow): number => row.item.id);
    this.clearLocalItems();
    this.enqueue(async (): Promise<void> => {
      await this.repository().reorder(this.context(), orderedIds);
      await this.refresh();
    });
  }

  /** 上游 `delete(rule)`。 */
  private deleteRule(rule: ReplaceRule | undefined): void {
    if (rule === undefined) {
      return;
    }
    this.enqueue(async (): Promise<void> => {
      await this.repository().remove(this.context(), rule.id);
      await this.refresh();
    });
  }

  /** 上游 `setEnabled(id, enabled)`。 */
  private setRuleEnabled(id: number, enabled: boolean): void {
    this.enqueue(async (): Promise<void> => {
      try {
        await this.repository().setEnabled(this.context(), id, enabled);
      } catch (error) {
        this.emit(replaceRuleEffectShowMessage(
          error instanceof Error ? error.message : String(error)));
        return;
      }
      await this.refresh();
    });
  }

  /** 上游 `copyRule(rule) = context.sendToClip(GSON.toJson(rule))`：原样 JSON，不包装。 */
  private copyRule(rule: ReplaceRule | undefined): void {
    if (rule === undefined) {
      return;
    }
    // 复制走剪贴板；写失败只记日志（上游 `sendToClip` 也不阻塞）。
    const text: string = JSON.stringify(rule);
    pasteboard.getSystemPasteboard()
      .setData(pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text))
      .catch((error: Error): void => {
        AppLog.put(`复制替换规则失败：${error.message}`, error);
      });
  }

  /** 上游 `toTop(rule) = repository.toTop(rule, sortMode == "desc")`。 */
  private toTop(rule: ReplaceRule | undefined): void {
    if (rule === undefined) {
      return;
    }
    this.enqueue(async (): Promise<void> => {
      await this.repository().moveToTop(this.context(), rule.id);
      await this.refresh();
    });
  }

  /** 上游 `toBottom(rule)`。 */
  private toBottom(rule: ReplaceRule | undefined): void {
    if (rule === undefined) {
      return;
    }
    this.enqueue(async (): Promise<void> => {
      await this.repository().moveToBottom(this.context(), rule.id);
      await this.refresh();
    });
  }

  /** 上游 `topSelectByIds(ids) = repository.topByIds(ids, sortMode == "desc")`。 */
  private topSelectByIds(ids: number[]): void {
    if (ids.length === 0) {
      return;
    }
    this.enqueue(async (): Promise<void> => {
      await this.repository().moveBatchToTop(this.context(), ids);
      await this.refresh();
    });
  }

  /** 上游 `bottomSelectByIds(ids)`。 */
  private bottomSelectByIds(ids: number[]): void {
    if (ids.length === 0) {
      return;
    }
    this.enqueue(async (): Promise<void> => {
      await this.repository().moveBatchToBottom(this.context(), ids);
      await this.refresh();
    });
  }

  /** 上游 `addGroup(group) = repository.addGroup`。 */
  private addGroup(group: string): void {
    if (group.trim().length === 0) {
      return;
    }
    this.enqueue(async (): Promise<void> => {
      await this.repository().addGroup(this.context(), group);
      await this.refresh();
    });
  }

  /** 上游 `delGroup(group) = repository.delGroup`。 */
  private deleteGroup(group: string): void {
    if (group.trim().length === 0) {
      return;
    }
    this.enqueue(async (): Promise<void> => {
      await this.repository().removeGroup(this.context(), group);
      await this.refresh();
    });
  }

  /**
   * 上游 `delGroups(groups) = repository.clearGroups`。
   *
   * 本地没有 `clearGroups`：`ReplaceEditViewModel` 头部注释已说明原因 —— 本地 `group`
   * 是多值串（逗号分隔），DAO 的 `IN` 只能整串匹配，所以只能逐个 `removeGroup`。
   */
  private deleteGroups(groups: string[]): void {
    if (groups.length === 0) {
      return;
    }
    this.enqueue(async (): Promise<void> => {
      for (let i = 0; i < groups.length; i++) {
        await this.repository().removeGroup(this.context(), groups[i]);
      }
      await this.refresh();
    });
  }

  /** 上游 `upGroup(oldGroup, newGroup) = repository.upGroup`；本地等价物是 `renameGroup`。 */
  private upGroup(oldGroup: string, newGroup: string | undefined): void {
    if (oldGroup.trim().length === 0) {
      return;
    }
    // 上游 `newGroup` 可空表示移到未分组；本地 `renameGroup` 要一个字符串，空串即未分组。
    const target: string = newGroup === undefined ? '' : newGroup;
    this.enqueue(async (): Promise<void> => {
      await this.repository().renameGroup(this.context(), oldGroup, target);
      await this.refresh();
    });
  }

  /** 上游 `emitOpenReplaceEditor(id, pattern?)`。 */
  emitOpenReplaceEditor(id: number, pattern: string | undefined = undefined): void {
    this.emit(replaceRuleEffectOpenReplaceEditor(id, pattern));
  }

  // ---- 上游 book-specific 段 ----

  /**
   * 上游 `initBookData(bookUrl)`：只在书匹配时一次性灌入五个字段。
   *
   * 上游读 `ReadBook.book` / `ReadBook.readerChapterInputWindow.current` /
   * `ReadBook.durChapterIndex`，本地改由 `setBookContext()` / `setEffectiveReplaceRules()`
   * 注入（见文件头第 3 条）。
   */
  private initBookData(bookUrl: string): void {
    const book: Book | undefined = this.bookValue;
    if (book === undefined || this.bookUrlOf(book) !== bookUrl) {
      return;
    }
    this.bookUrlValue = bookUrl;
    this.effectiveRulesValue = ReplaceRuleUiStateModel.copyRules(this.effectiveRulesValue);
    this.replaceEnabledValue = this.isBookReplaceEnabled(book);
    this.reSegmentActiveValue = book.reSegment === true;
    // 上游 `readSettingsRepository.currentSettings.chineseConverterType > 0`：
    // 本地档位落在 `ReaderSettingsRepository` 里，要异步读一次。
    this.enqueue(async (): Promise<void> => {
      try {
        const settings = await appContainer().readerSettings.load(this.context());
        this.chineseConvertActiveValue = settings.chineseConverterType > 0;
      } catch (error) {
        AppLog.put(`读取简繁转换档位失败：${error instanceof Error ? error.message : String(error)}`);
      }
    });
  }

  /**
   * 上游 `book.getUseReplaceRule(otherSettingsGateway.currentSettings.replaceEnableDefault)`。
   *
   * 本地等价物在仓储里：`isBookEnabled(book)` 已经处理了「按书覆盖」与「跟随全局默认」两层。
   */
  private isBookReplaceEnabled(book: Book): boolean {
    return this.repository().isBookEnabled(book);
  }

  /**
   * 上游 `toggleReplaceEnable()`：取反 → 写书 → `ReadBook.saveRead()`。
   *
   * 本地书对象由页面持有，改完要落库：调 `BookRepository.saveImportedBooks` 太重，
   * 这里只改内存并通知页面（页面自己负责持久化），与 `setBookEnabled` 的注释口径一致。
   */
  private toggleReplaceEnable(): void {
    const book: Book | undefined = this.bookValue;
    if (book === undefined) {
      return;
    }
    const next: boolean = !this.isBookReplaceEnabled(book);
    this.repository().setBookEnabled(book, next);
    this.replaceEnabledValue = next;
    // 书对象是页面持有的引用，改完由页面落库；这里只推一帧让开关状态跟上。
    this.publish();
  }

  /**
   * 上游 `loadContentProcesses()`：按书 + 章节取正文处理记录。
   *
   * 上游走 `bookContentProcessGateway.getForChapter`（挂起函数）；本地仓储的
   * `getForChapter` 是同步读缓存，但缓存要先 `load()`，所以这里仍走异步包装。
   */
  private loadContentProcesses(): void {
    const book: Book | undefined = this.bookValue;
    if (book === undefined) {
      return;
    }
    const chapterIndex: number = this.chapterIndexValue;
    this.contentProcessStateValue.isLoading = true;
    this.contentProcessStateValue.errorMessage = undefined;
    this.enqueue(async (): Promise<void> => {
      try {
        const repository = appContainer().bookContentProcess;
        await repository.waitUntilLoaded();
        const records: BookContentProcess[] = repository.getForChapter(this.bookUrlOf(book), chapterIndex);
        const items: ContentProcessItemUi[] = [];
        for (let i = 0; i < records.length; i++) {
          const ui: ContentProcessItemUi | undefined = toContentProcessItemUi(records[i]);
          if (ui !== undefined) {
            items.push(ui);
          }
        }
        this.contentProcessStateValue.isLoading = false;
        this.contentProcessStateValue.items = items;
      } catch (error) {
        this.contentProcessStateValue.isLoading = false;
        this.contentProcessStateValue.errorMessage =
          error instanceof Error ? error.message : String(error);
        AppLog.put(`读取正文处理记录失败：${this.contentProcessStateValue.errorMessage}`);
      }
    });
  }

  /** 上游 `DisableEffectiveRule(rule)`：把某条生效规则直接停用。 */
  private disableEffectiveRule(rule: ReplaceRule | undefined): void {
    if (rule === undefined) {
      return;
    }
    this.setRuleEnabled(rule.id, false);
  }

  /**
   * 上游 `DisableChineseConverter()`：`readSettingsRepository.setChineseConverterType(0)`。
   *
   * 本地档位在 `ReaderSettingsRepository` 的快照里，要读出快照 → 改 → 存回去。
   */
  private disableChineseConverter(): void {
    this.enqueue(async (): Promise<void> => {
      try {
        const context: Context = this.context();
        const settings = await appContainer().readerSettings.load(context);
        settings.chineseConverterType = 0;
        await appContainer().readerSettings.save(context, settings);
        // 两条正文管线都持有注入的档位，改完要同步（与 Index 装载设置时的做法一致）。
        appContainer().book.setChineseConverterType(0);
        this.repository().setChineseConverterType(0);
        this.chineseConvertActiveValue = false;
      } catch (error) {
        AppLog.put(`关闭简繁转换失败：${error instanceof Error ? error.message : String(error)}`);
        this.emit(replaceRuleEffectShowMessage(
          error instanceof Error ? error.message : String(error)));
      }
    });
  }

  /** 上游 `DisableReSegment()`：按书关掉重分段。 */
  private disableReSegment(): void {
    const book: Book | undefined = this.bookValue;
    if (book === undefined) {
      return;
    }
    book.reSegment = false;
    this.reSegmentActiveValue = false;
    this.publish();
  }

  /** 上游 `ToggleContentProcess(id, enabled)`。 */
  private toggleContentProcess(id: string, enabled: boolean): void {
    if (id.length === 0) {
      return;
    }
    this.enqueue(async (): Promise<void> => {
      try {
        await appContainer().bookContentProcess.setEnabled(this.context(), id, enabled);
      } catch (error) {
        this.contentProcessStateValue.errorMessage =
          error instanceof Error ? error.message : String(error);
        return;
      }
      // 就地更新那一行，避免整表重取（上游也是 `update { copy(items = ...) }`）。
      this.contentProcessStateValue.items = this.contentProcessStateValue.items
        .map((item: ContentProcessItemUi): ContentProcessItemUi => {
          if (item.id !== id) {
            return item;
          }
          const copy: ContentProcessItemUi = ContentProcessUiStateModel.copyItem(item);
          copy.enabled = enabled;
          return copy;
        });
    });
  }

  /**
   * 上游 `ConfirmDeleteContentProcess()`：删掉待确认那条。
   *
   * 本地仓储只有 `markDeleted`（软删，status 置 3），与上游 `markDeleted` 语义一致。
   */
  private confirmDeleteContentProcess(): void {
    const target: ContentProcessItemUi | undefined = this.contentProcessStateValue.deleteItem;
    if (target === undefined) {
      return;
    }
    const id: string = target.id;
    this.contentProcessStateValue.deleteItem = undefined;
    this.enqueue(async (): Promise<void> => {
      try {
        await appContainer().bookContentProcess.markDeleted(this.context(), id);
      } catch (error) {
        this.contentProcessStateValue.errorMessage =
          error instanceof Error ? error.message : String(error);
        return;
      }
      this.contentProcessStateValue.items = this.contentProcessStateValue.items
        .filter((item: ContentProcessItemUi): boolean => item.id !== id);
    });
  }

  /** 上游 `exportToUri(uri, items, selectedIds)`：只导出选中项，写进页面选好的路径。 */
  private exportSelection(path: string): void {
    if (path.trim().length === 0) {
      return;
    }
    this.enqueue(async (): Promise<void> => {
      const json: string = await this.exportJson(this.items());
      if (json.length === 0) {
        // `exportJson` 已在没选中项时发过「没有选中的规则可导出」。
        return;
      }
      try {
        const file: fileIo.File = fileIo.openSync(path,
          fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
        try {
          fileIo.writeSync(file.fd, json);
        } finally {
          fileIo.closeSync(file);
        }
        this.emit(replaceRuleEffectShowMessage(Strings.get('export_success')));
      } catch (error) {
        const message: string = error instanceof Error ? error.message : String(error);
        AppLog.put(`导出替换规则失败：${message}`, error instanceof Error ? error : undefined);
        this.emit(replaceRuleEffectShowMessage(message));
      }
    });
  }

  // ---- 出状态 ----

  private repository(): ReplaceRuleRepository {
    return appContainer().replaceRule;
  }

  private context(): Context {
    if (this.contextValue === undefined) {
      throw new Error('ReplaceRuleViewModel 尚未 initialize');
    }
    return this.contextValue;
  }

  private stringIds(ids: number[]): Set<string> {
    const next: Set<string> = new Set<string>();
    for (let i = 0; i < ids.length; i++) {
      next.add(`${ids[i]}`);
    }
    return next;
  }

  /**
   * 基类选中集合（`Set<string>`）转成契约要的数组。
   *
   * `ListUiState.selectedIds` 是 `string[]`，基类主键也是 string，直接搬即可；
   * 数字主键只在调仓储批量接口时才需要，走 `numberIds()`。
   */
  private stringIdList(): string[] {
    const ids: string[] = [];
    this.selectedIds().forEach((value: string): void => {
      ids.push(value);
    });
    return ids;
  }

  /**
   * 书目的 bookUrl（上游 `Book.bookUrl` 是实体主键列）。
   *
   * 本地 `Book` 没有 `bookUrl` 字段：主键是 `id`（文件名去扩展名），正文副本路径在
   * `contentPath`。仓储 `bookUrlOf()` 与 `bookKey()`、正文处理记录写入点
   * （`BatchChangeSourceSheet.ets:212`、`ReaderPaginationController.ets:1968`）同口径，
   * 都取 `contentPath ?? androidOriginalPath`。
   */
  private bookUrlOf(book: Book): string {
    return appContainer().book.bookUrlOf(book);
  }

  private numberIds(): number[] {
    const ids: number[] = [];
    this.selectedIds().forEach((value: string): void => {
      const parsed: number = Number.parseInt(value, 10);
      if (!Number.isNaN(parsed)) {
        ids.push(parsed);
      }
    });
    return ids;
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain
      .then(task)
      .then((): void => {
        this.publish();
      })
      .catch((error: Error): void => {
        AppLog.put(`替换规则操作失败：${error.message}`, error);
      });
  }

  private snapshot(): ReplaceRuleUiState {
    this.compose();
    return this.state.clone();
  }

  /**
   * 把基类的取值方法与本地字段拼成契约要求的 UiState（上游 `composeUiState`）。
   *
   * 分组筛选交给基类的 `groupFilter`：上游 `filterData` 在搜索词为空时用分组名当搜索键，
   * 所以 `setGroup` 同时把分组名写进 `groupFilter`，过滤逻辑就落在适配器的 `filterData` 里。
   */
  private compose(): void {
    const rows: ReplaceRuleRow[] = this.items();
    const items: ReplaceRuleItemUi[] = rows.map((row: ReplaceRuleRow): ReplaceRuleItemUi =>
      ReplaceRuleUiStateModel.copyItems([row.item])[0]);
    const importing: boolean = this.importState().kind === 'Loading';
    this.state.items = items;
    this.state.selectedIds = this.stringIdList();
    this.state.searchKey = this.searchKey();
    this.state.sortMode = this.sortModeValue;
    this.state.selectedGroup = this.groupValue;
    this.state.interaction = {
      isSearchMode: this.isSearchMode(),
      isUploading: this.isUploading() || importing,
      isLoading: !this.loadedOnce
    };
    this.state.bookUrl = this.bookUrlValue;
    this.state.replaceEnabled = this.replaceEnabledValue;
    this.state.effectiveRules = ReplaceRuleUiStateModel.copyRules(this.effectiveRulesValue);
    this.state.chineseConvertActive = this.chineseConvertActiveValue;
    this.state.reSegmentActive = this.reSegmentActiveValue;
    this.state.contentProcessState = this.contentProcessStateValue.clone();
    this.state.showEffectiveReplaces = this.showEffectiveReplacesValue;
    this.state.showContentProcesses = this.showContentProcessesValue;
  }

  private publish(): void {
    if (this.isDisposed()) {
      return;
    }
    this.compose();
    if (this.stateSink !== undefined) {
      this.stateSink(this.snapshot());
    }
  }

  private emit(effect: ReplaceRuleEffect): void {
    if (this.isDisposed()) {
      return;
    }
    if (this.effectSink !== undefined) {
      this.effectSink(effect);
    }
  }

  /**
   * 推导入态。`importState()` 返回的是基类持有的同一个对象，改动是就地生效的，
   * 所以这里必须把 `items` 浅拷一份再交出去 —— 否则页面拿到的引用会在下一次
   * `toggleImportSelection` 里被就地改掉，ArkUI 的 `@State` 判断不出变化。
   */
  private publishImport(): void {
    if (this.isDisposed()) {
      return;
    }
    const current: BaseImportUiState<ReplaceRule> = this.importState();
    const snapshot: BaseImportUiState<ReplaceRule> = {
      kind: current.kind,
      msg: current.msg,
      source: current.source,
      items: current.items.map((item: ImportItemWrapper<ReplaceRule>): ImportItemWrapper<ReplaceRule> => {
        const copy: ImportItemWrapper<ReplaceRule> = {
          data: item.data,
          isSelected: item.isSelected,
          status: item.status
        };
        if (item.oldData !== undefined) {
          copy.oldData = item.oldData;
        }
        return copy;
      }),
      version: current.version,
      keepOriginalName: current.keepOriginalName,
      keepOriginalGroup: current.keepOriginalGroup,
      keepOriginalEnable: current.keepOriginalEnable,
      customGroup: current.customGroup,
      isAddGroup: current.isAddGroup
    };
    if (this.importSink !== undefined) {
      this.importSink(snapshot);
    }
  }
}

/**
 * 上游 `BookContentProcess.toContentProcessItemUi()`。
 *
 * 上游用 GSON 反序列化 `anchorJson` / `actionJson`，任一失败返回 `null`；
 * 本地用 `JSON.parse`，失败返回 `undefined`。
 */
function toContentProcessItemUi(process: BookContentProcess): ContentProcessItemUi | undefined {
  let anchor: TextProcessAnchor | undefined = undefined;
  let action: TextProcessAction | undefined = undefined;
  try {
    anchor = JSON.parse(process.anchorJson) as TextProcessAnchor;
  } catch (error) {
    return undefined;
  }
  try {
    action = JSON.parse(process.actionJson) as TextProcessAction;
  } catch (error) {
    return undefined;
  }
  if (anchor === undefined || anchor === null || action === undefined || action === null) {
    return undefined;
  }
  const replacementText: string = action.replacement !== undefined && action.replacement !== null
    ? action.replacement
    : (action.text !== undefined && action.text !== null ? action.text : '');
  const chapterIndex: number = process.chapterIndex !== null && process.chapterIndex !== undefined
    ? process.chapterIndex : anchor.chapterIndex;
  return {
    id: process.id,
    kind: process.kind,
    actionType: action.type,
    // 上游 `enabled = enabled && status == STATUS_ACTIVE`：草稿/停用/已删都不算生效。
    enabled: process.enabled && process.status === CONTENT_PROCESS_STATUS_ACTIVE,
    chapterIndex: chapterIndex,
    selectedText: anchor.selectedText,
    replacementText: replacementText,
    createdAt: process.createdAt
  };
}

/**
 * 基类钩子实现。上游这些 override 直接写在 ViewModel 里；本地因为主键要转换、
 * 且钩子需要回调容器发 effect，抽成独立类，行为逐条照上游。
 */
class ReplaceRuleAdapter implements RuleEntityAdapter<ReplaceRuleRow, ReplaceRule> {

  private effectOut: (effect: ReplaceRuleEffect) => void;
  private contextProvider: () => Context;

  constructor(effectOut: (effect: ReplaceRuleEffect) => void, contextProvider: () => Context) {
    this.effectOut = effectOut;
    this.contextProvider = contextProvider;
  }

  toUiItem(entity: ReplaceRule): ReplaceRuleRow {
    const item: ReplaceRuleItemUi = {
      id: entity.id,
      name: entity.name,
      isEnabled: entity.isEnabled,
      pattern: entity.pattern,
      replacement: entity.replacement,
      scopeTitle: entity.scopeTitle,
      scopeContent: entity.scopeContent,
      isRegex: entity.isRegex,
      timeoutMillisecond: entity.timeoutMillisecond,
      order: entity.order
    };
    // 本地实体用空串表示「未分组/不限范围」，契约用 `undefined` 表示同一语义。
    if (entity.group.length > 0) {
      item.group = entity.group;
    }
    if (entity.scope.length > 0) {
      item.scope = entity.scope;
    }
    if (entity.excludeScope.length > 0) {
      item.excludeScope = entity.excludeScope;
    }
    return new ReplaceRuleRow(item);
  }

  ruleItemToEntity(item: ReplaceRuleRow): ReplaceRule {
    return replaceRuleItemUiToEntity(item.item);
  }

  /** 上游 `generateJson = GSON.toJson(entities)`；本地走仓储的 `exportRules`（缩进 2 空格）。 */
  async generateJson(entities: ReplaceRule[]): Promise<string> {
    const repository = appContainer().replaceRule;
    return repository.exportRules(entities);
  }

  /**
   * 上游 `parseImportRules`：JSON 数组 / 单个对象，其余抛「格式不正确」。
   *
   * 本地 `ReplaceRuleImporter.parse` 兼容本项目导出格式与 legado 旧版订阅格式，
   * 逐条跳过非法项（与上游 `ReplaceAnalyzer` 的语义一致）。
   */
  parseImportRules(text: string): ReplaceRule[] {
    const parsed = ReplaceRuleImporter.parse(text);
    if (parsed.rules.length === 0) {
      throw new Error('格式不正确');
    }
    return parsed.rules;
  }

  /** 上游 `hasChanged` 只比四个字段（pattern / replacement / isRegex / scope）。 */
  hasChanged(newRule: ReplaceRule, oldRule: ReplaceRule): boolean {
    return newRule.pattern !== oldRule.pattern ||
      newRule.replacement !== oldRule.replacement ||
      newRule.isRegex !== oldRule.isRegex ||
      newRule.scope !== oldRule.scope;
  }

  /** 上游 `findOldRule = repository.findById(newRule.id)`；本地仓储无此方法，从缓存里找。 */
  async findOldRule(newRule: ReplaceRule): Promise<ReplaceRule | undefined> {
    const all: ReplaceRule[] = appContainer().replaceRule.getAll();
    return all.find((rule: ReplaceRule): boolean => rule.id === newRule.id);
  }

  /**
   * 上游 `saveImportedRules()`：逐条落库，并处理三项覆盖。
   *
   * 上游是 `rulesToSave.forEach { repository.insert(it) }`；本地走 `importRules`（批量、
   * 按 id 或 pattern 去重），语义等价且能一次写库。成功提示带条数，照上游
   * `"成功导入 ${rulesToSave.size} 条规则"`。
   */
  async saveImportedRules(): Promise<void> {
    const state: BaseImportUiState<ReplaceRule> = this.importStateRef === undefined
      ? importStateIdle<ReplaceRule>() : this.importStateRef();
    if (state.kind !== IMPORT_STATE_SUCCESS) {
      return;
    }
    const selected: ReplaceRule[] = [];
    for (let i = 0; i < state.items.length; i++) {
      if (state.items[i].isSelected) {
        selected.push(state.items[i].data);
      }
    }
    if (selected.length === 0) {
      return;
    }
    const repository = appContainer().replaceRule;
    const all: ReplaceRule[] = repository.getAll();
    const targetGroup: string = state.customGroup === undefined ? '' : state.customGroup.trim();
    const rulesToSave: ReplaceRule[] = selected.map((rule: ReplaceRule): ReplaceRule => {
      const copy: ReplaceRule = ReplaceRuleUiStateModel.copyRule(rule);
      // 上游 `keepOriginalName`：保留库里那条的名字。
      if (state.keepOriginalName) {
        const old: ReplaceRule | undefined =
          all.find((item: ReplaceRule): boolean => item.id === copy.id);
        if (old !== undefined) {
          copy.name = old.name;
        }
      }
      // 上游 `keepOriginalEnable`：保留库里那条的启用态。
      if (state.keepOriginalEnable) {
        const old: ReplaceRule | undefined =
          all.find((item: ReplaceRule): boolean => item.id === copy.id);
        if (old !== undefined) {
          copy.isEnabled = old.isEnabled;
        }
      }
      // 上游 `customGroup`：非空时按 `isAddGroup` 分流。
      if (targetGroup.length > 0) {
        if (state.isAddGroup) {
          // 新增分组：把目标分组并进已有分组串（上游按 `splitGroupRegex` 拆开后 add 再 join）。
          const groups: string[] = repository.splitGroups(copy.group);
          if (!groups.includes(targetGroup)) {
            groups.push(targetGroup);
          }
          copy.group = groups.filter((name: string): boolean => name.length > 0).join(',');
        } else {
          copy.group = targetGroup;
        }
      } else if (state.keepOriginalGroup) {
        const old: ReplaceRule | undefined =
          all.find((item: ReplaceRule): boolean => item.id === copy.id);
        if (old !== undefined) {
          copy.group = old.group;
        }
      }
      return copy;
    });
    await repository.importRules(this.contextProvider(), rulesToSave);
    this.effectOut(replaceRuleEffectShowMessage(`成功导入 ${rulesToSave.length} 条规则`));
  }

  async loadRawData(): Promise<ReplaceRule[]> {
    return appContainer().replaceRule.getAll();
  }

  /**
   * 上游 `filterData(data, searchKey, groupFilter)`：搜索词为空时用分组名当搜索键，
   * 命中 name / pattern / replacement / scope 任一即可。
   *
   * 排序也在这里做（上游是 `rawDataFlow` 里 `.map { sortRules(it, sortMode) }`）：
   * 本地基类只有这一个钩子能同时拿到过滤与排序，所以排序由容器在 `setSortMode`
   * 之后通过 `sortModeRef` 读取，不在这里判断 —— 见 `sortRules`。
   */
  filterData(data: ReplaceRule[], searchKey: string, groupFilter: string): ReplaceRule[] {
    const key: string = searchKey.trim().length > 0 ? searchKey.trim() : groupFilter.trim();
    let filtered: ReplaceRule[] = data.slice();
    if (key.length > 0 && key !== GROUP_ALL) {
      if (key === GROUP_NONE) {
        // 「未分组」= group 为空串。
        filtered = filtered.filter((rule: ReplaceRule): boolean => rule.group.trim().length === 0);
      } else {
        filtered = filtered.filter((rule: ReplaceRule): boolean =>
          rule.name.toLowerCase().indexOf(key.toLowerCase()) >= 0 ||
          rule.pattern.toLowerCase().indexOf(key.toLowerCase()) >= 0 ||
          rule.replacement.toLowerCase().indexOf(key.toLowerCase()) >= 0 ||
          rule.scope.toLowerCase().indexOf(key.toLowerCase()) >= 0 ||
          // 分组筛选：本地 group 是多值串，用「拆分后包含」而不是整串相等。
          appContainer().replaceRule.groupContains(rule.group, key));
      }
    }
    const mode: string = this.sortModeRef === undefined ? SORT_MODE_DESC : this.sortModeRef();
    return ReplaceRuleAdapter.sortRules(filtered, mode);
  }

  /** 上游 `sortRules(rules, mode)`。 */
  static sortRules(rules: ReplaceRule[], mode: string): ReplaceRule[] {
    const next: ReplaceRule[] = rules.slice();
    if (mode === SORT_MODE_ASC) {
      next.sort((left: ReplaceRule, right: ReplaceRule): number => left.order - right.order);
    } else if (mode === SORT_MODE_DESC) {
      next.sort((left: ReplaceRule, right: ReplaceRule): number => right.order - left.order);
    } else if (mode === SORT_MODE_NAME_ASC) {
      next.sort((left: ReplaceRule, right: ReplaceRule): number =>
        left.name.toLowerCase() < right.name.toLowerCase() ? -1
          : (left.name.toLowerCase() > right.name.toLowerCase() ? 1 : 0));
    } else if (mode === SORT_MODE_NAME_DESC) {
      next.sort((left: ReplaceRule, right: ReplaceRule): number =>
        left.name.toLowerCase() > right.name.toLowerCase() ? -1
          : (left.name.toLowerCase() < right.name.toLowerCase() ? 1 : 0));
    }
    return next;
  }

  /** 上游 Snackbar 出队：本地统一转成 `ShowMessage` effect，页面用 toast 呈现。 */
  onEvent(event: BaseRuleEvent): void {
    this.effectOut(replaceRuleEffectShowMessage(event.message, event.actionLabel, event.url));
  }

  /**
   * 上游 `uploadRepository.upload(fileName, file, contentType)`（`BaseRuleViewModel.kt:194-225`）：
   * 本页构造时注入非空 `DirectLinkUploadRepository`（Koin `appModule.kt:481`），所以上传真实生效；
   * 上游 `ReplaceRuleViewModel.kt:52-62` 把 uploadRepository 传给基类。
   * 本地上传通道是 `DirectLinkUpload`（与 DictRuleViewModel 同一套），未配置上传地址时返回空串，
   * 基类据此静默结束（等价上游 `uploadRepository ?: return`）。
   */
  async uploadRules(json: string): Promise<string> {
    const context: Context = this.contextProvider();
    const rule: DirectLinkRule = await DirectLinkUploadStore.loadRule(context);
    if (rule.uploadUrl.trim().length === 0) {
      return '';
    }
    return DirectLinkUpload.upload(context, 'export_rules.json', json, 'application/json', rule);
  }

  /** 由容器注入「当前导入态」的读取器（基类持有导入态，适配器只读）。 */
  private importStateRef: (() => BaseImportUiState<ReplaceRule>) | undefined = undefined;

  /** 由容器注入「当前排序模式」的读取器（排序在 `filterData` 里做，见该方法注释）。 */
  private sortModeRef: (() => string) | undefined = undefined;

  bindImportState(reader: () => BaseImportUiState<ReplaceRule>): void {
    this.importStateRef = reader;
  }

  bindSortMode(reader: () => string): void {
    this.sortModeRef = reader;
  }
}
