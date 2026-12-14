/**
 * 标签分组规则管理状态容器。
 *
 * 逐项对齐上游 `ui/tagGroupRule/TagGroupRuleViewModel.kt`（238 行）+ 基类
 * `base/BaseRuleViewModel.kt`（315 行）：
 *   - 基类负责搜索键、选中集合、搜索态、上传态、导入态与 `localItems`（拖拽临时顺序）；
 *     本类只补上游子类的 22 支 intent 与私有动作；
 *   - `filterData` 的键是 `groupFilter.ifEmpty { searchKey }`，命中条件是
 *     `groupName.contains || pattern.contains`（都 ignoreCase），最后**只按 `order` 升序**，
 *     没有排序模式（与替换规则、字典规则不同）；
 *   - 上游每次改规则都跟一句 `autoApplyRules()`（重算全部书的分组掩码）。本地等价物是
 *     `TagGroupRuleApplier.applyInCurrentTransaction` + 事务后 `bookGroup.reload`，
 *     与 `BookGroupMutationGatewayImpl` 用的是同一条链路；
 *   - `saveSortOrder` 只改 `order` 不重算分组（上游 `saveSortOrder` 里没有 `autoApplyRules`）。
 *
 * 两处本地适配，都在代码处注明：
 *   1. **主键类型**。上游 ID 是 `Long`，契约 `TagGroupRuleItemUi.id` 是 `number`，本地基类
 *      统一用 `string` 主键，所以用包装行 `TagGroupRuleRow`（`id: string` + 原 `item`）交给
 *      基类，出状态时再拆回 `TagGroupRuleItemUi[]`。
 *   2. **导出的文件格式**。上游 `generateJson` 是 `GSON.toJson`（紧凑），本地沿用仓储既有的
 *      `exportRules()`（缩进 2 空格），与其余规则页同口径。
 */

import { Context } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import { pasteboard } from '@kit.BasicServicesKit';
import {
  TagGroupRuleEffect,
  TagGroupRuleIntent,
  TagGroupRuleItemUi,
  TagGroupRuleUiState,
  emptyTagGroupRuleUiState,
  tagGroupRuleEffectShowMessage
} from '../domain/contract/TagGroupRuleContract';
import {
  BaseImportUiState,
  IMPORT_STATE_SUCCESS,
  ImportItemWrapper,
  InteractionState,
  SelectableItem,
  copyInteractionState,
  importStateIdle
} from '../domain/contract/UiStateBasics';
import { TagGroupRule } from '../model/TagGroupRule';
import { TagGroupRuleDao } from '../data/dao/TagGroupRuleDao';
import { TagGroupRuleImporter } from '../data/repository/TagGroupRuleImporter';
import { TagGroupRuleApplier } from '../data/repository/TagGroupRuleApplier';
import { RdbQuery } from '../data/repository/RdbQuery';
import { TagGroupRuleRepository } from '../data/repository/TagGroupRuleRepository';
import { appContainer } from '../di/AppContainer';
import { AppLog } from '../lib/AppLog';
import { DirectLinkRule, DirectLinkUpload, DirectLinkUploadStore } from '../lib/DirectLinkUpload';
import { BaseRuleEvent, BaseRuleViewModel, RuleEntityAdapter } from './BaseRuleViewModel';
import { Strings } from '../lib/Strings';

/**
 * 基类要的 UI 行：`id` 必须是字符串（基类统一用 string 主键），
 * `item` 保留契约里的数字主键视图。
 */
export class TagGroupRuleRow implements SelectableItem<string> {
  id: string;
  item: TagGroupRuleItemUi;

  constructor(item: TagGroupRuleItemUi) {
    this.id = `${item.id}`;
    this.item = item;
  }
}

/** 可变的界面状态实现，字段与契约接口逐项对应。 */
export class TagGroupRuleUiStateModel implements TagGroupRuleUiState {
  items: TagGroupRuleItemUi[] = [];
  selectedIds: Set<number> = new Set<number>();
  searchKey: string = '';
  interaction: InteractionState = { isSearchMode: false, isUploading: false, isLoading: false };

  constructor(state?: TagGroupRuleUiState) {
    if (state !== undefined) {
      this.items = TagGroupRuleUiStateModel.copyItems(state.items);
      this.selectedIds = new Set<number>(state.selectedIds);
      this.searchKey = state.searchKey;
      this.interaction = copyInteractionState(state.interaction);
    }
  }

  /** 深拷贝：状态快照不能与调用方共享引用。 */
  clone(): TagGroupRuleUiStateModel {
    return new TagGroupRuleUiStateModel(this);
  }

  /** 逐条复制（ArkTS 不能对象展开，也不能让快照与内部数组同引用）。 */
  static copyItems(items: TagGroupRuleItemUi[]): TagGroupRuleItemUi[] {
    return items.map((item: TagGroupRuleItemUi): TagGroupRuleItemUi => {
      return {
        id: item.id,
        displayName: item.displayName,
        pattern: item.pattern,
        groupName: item.groupName,
        rule: TagGroupRuleUiStateModel.copyRule(item.rule)
      };
    });
  }

  /** 上游 `TagGroupRule` 是 data class，本地手写逐字段拷贝。 */
  static copyRule(rule: TagGroupRule): TagGroupRule {
    return {
      id: rule.id,
      pattern: rule.pattern,
      groupName: rule.groupName,
      order: rule.order
    };
  }
}

export class TagGroupRuleViewModel extends BaseRuleViewModel<TagGroupRuleRow, TagGroupRule> {

  private state: TagGroupRuleUiStateModel = new TagGroupRuleUiStateModel(emptyTagGroupRuleUiState());
  private stateSink: ((state: TagGroupRuleUiState) => void) | undefined = undefined;
  private effectSink: ((effect: TagGroupRuleEffect) => void) | undefined = undefined;
  /**
   * 导入态单独一条通道。
   * 上游把 `importState` 当独立 StateFlow 喂给 `BatchImportDialog`，不在 `ListUiState` 里；
   * 本地契约的 `TagGroupRuleUiState` 也没有这个字段，所以不能塞进 uiState。
   */
  private importSink: ((state: BaseImportUiState<TagGroupRule>) => void) | undefined = undefined;
  private contextValue: Context | undefined = undefined;
  private initialized: boolean = false;
  /**
   * 首次 `refresh()` 是否已完成。
   *
   * 上游 `initialValue = TagGroupRuleUiState(interaction = InteractionState(isLoading = true))`
   * （`TagGroupRuleViewModel.kt:41`），`combine` 第一次发射后 `composeUiState` 才写
   * `isLoading = false`。所以「首帧 loading」是上游真实存在的状态，不是可省的中间态。
   */
  private loadedOnce: boolean = false;
  /** 串行任务链：所有写库按调用顺序执行，避免连点两次时并发写同一张表。 */
  private taskChain: Promise<void> = Promise.resolve();

  constructor() {
    super(new TagGroupRuleAdapter((effect: TagGroupRuleEffect) => this.emit(effect),
      () => this.context()));
    // 上游初始状态是 `InteractionState(isLoading = true)`，首次 refresh 完才落 false。
    this.state.interaction = { isSearchMode: false, isUploading: false, isLoading: true };
  }

  bindStateSink(sink: (state: TagGroupRuleUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: TagGroupRuleEffect) => void): void {
    this.effectSink = sink;
  }

  /** 绑定导入态通道；绑定即回推当前值，页面首帧就能判断要不要弹预览面板。 */
  bindImportSink(sink: (state: BaseImportUiState<TagGroupRule>) => void): void {
    this.importSink = sink;
    sink(this.importState());
  }

  currentState(): TagGroupRuleUiState {
    return this.snapshot();
  }

  /** 幂等初始化：首次拉一次全量（对齐上游 `rawDataFlow` 的首帧）。 */
  initialize(context: Context): void {
    this.contextValue = context;
    const adapter: TagGroupRuleAdapter = this.adapter as TagGroupRuleAdapter;
    adapter.bindImportState((): BaseImportUiState<TagGroupRule> => this.importState());
    const first: boolean = !this.initialized;
    this.initialized = true;
    if (first) {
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

  // ---- 上游 `onIntent` 22 支 ----

  onIntent(intent: TagGroupRuleIntent): void {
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
        this.toggleSelection(`${intent.numberValue}`);
        break;
      case 'DeleteSelection':
        // 上游 `DeleteSelection -> { delSelectionByIds(selectedIds); setSelection(emptySet()) }`。
        this.deleteSelection();
        break;
      case 'UploadSelection':
        this.enqueue(async (): Promise<void> => {
          await this.uploadSelectedRules(this.items());
        });
        break;
      case 'ExportSelection':
        this.exportSelection(intent.textValue);
        break;
      case 'MoveItem':
        this.moveItemInList(intent.numberValue, intent.secondNumberValue);
        break;
      case 'SaveSortOrder':
        this.saveSortOrder();
        break;
      case 'SaveRule':
        this.saveRule(intent.rule, intent.boolValue);
        break;
      case 'DeleteRule':
        this.deleteRule(intent.rule);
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
      case 'SyncGroups':
        this.syncGroups();
        break;
      default:
        break;
    }
    // 上游的 `_selectedIds` / `_searchKey` / `_searchMode` / `_localItems` 都是
    // `MutableStateFlow`，改完自动重发；本地是普通字段，只靠 `enqueue` 完成后那次
    // `publish()` 推送，纯内存的同步动作（全选、反选、单选、进出搜索、移动行）
    // 就永远到不了界面。这里统一补一次推送，异步分支多推一帧无害（`publish` 幂等，
    // 且判过 `isDisposed`）。
    this.publish();
  }

  // ---- 上游子类私有动作 ----

  /** 上游 `selectAll()`：全量 items 的 id 进选中集合。 */
  private selectAll(): void {
    const next: Set<string> = new Set<string>();
    const rows: TagGroupRuleRow[] = this.items();
    for (let i = 0; i < rows.length; i++) {
      next.add(rows[i].id);
    }
    this.setSelection(next);
  }

  /** 上游 `invertSelection()`：`items - selectedIds`。 */
  private invertSelection(): void {
    const current: Set<string> = this.selectedIds();
    const next: Set<string> = new Set<string>();
    const rows: TagGroupRuleRow[] = this.items();
    for (let i = 0; i < rows.length; i++) {
      if (!current.has(rows[i].id)) {
        next.add(rows[i].id);
      }
    }
    this.setSelection(next);
  }

  /** 上游 `DeleteSelection`：按选中集合删库 + 重算分组，然后清空选中。 */
  private deleteSelection(): void {
    const ids: number[] = this.numberIds();
    this.setSelection(new Set<string>());
    if (ids.length === 0) {
      return;
    }
    this.enqueue(async (): Promise<void> => {
      const context: Context = this.context();
      await this.mutateAndApply(async (): Promise<void> => {
        const rules: TagGroupRule[] = await TagGroupRuleDao.getByIds(context, ids);
        if (rules.length > 0) {
          await TagGroupRuleDao.delete(context, rules);
        }
      });
      await this.refresh();
    });
  }

  /** 上游 `saveSortOrder()`：只在有临时顺序时落库，落完清掉；**不重算分组**。 */
  private saveSortOrder(): void {
    const local: TagGroupRuleRow[] | undefined = this.localItems();
    if (local === undefined) {
      return;
    }
    const rules: TagGroupRule[] = local.map((row: TagGroupRuleRow): TagGroupRule => row.item.rule);
    this.clearLocalItems();
    this.enqueue(async (): Promise<void> => {
      await this.repository().moveOrder(this.context(), rules);
      await this.refresh();
    });
  }

  /** 上游 `SaveRule(rule, isNew)`：`isNew` 走 insert、否则 update，之后重算分组。 */
  private saveRule(rule: TagGroupRule | undefined, isNew: boolean): void {
    if (rule === undefined) {
      return;
    }
    this.enqueue(async (): Promise<void> => {
      const context: Context = this.context();
      try {
        await this.mutateAndApply(async (): Promise<void> => {
          if (isNew) {
            await TagGroupRuleDao.insert(context, [rule]);
          } else {
            await TagGroupRuleDao.update(context, [rule]);
          }
        });
      } catch (error) {
        // 上游正则合法性由编辑面板预检；这里兜住 DAO 层的异常，直接提示给界面。
        this.emit(tagGroupRuleEffectShowMessage(
          error instanceof Error ? error.message : String(error)));
        return;
      }
      await this.refresh();
    });
  }

  /** 上游 `delete(rule)`：删库 + 重算分组。 */
  private deleteRule(rule: TagGroupRule | undefined): void {
    if (rule === undefined) {
      return;
    }
    this.enqueue(async (): Promise<void> => {
      const context: Context = this.context();
      await this.mutateAndApply(async (): Promise<void> => {
        await TagGroupRuleDao.delete(context, [rule]);
      });
      await this.refresh();
    });
  }

  /** 上游 `copyRule(rule) = context.sendToClip(GSON.toJson(rule))`：原样 JSON，不包装。 */
  private copyRule(rule: TagGroupRule | undefined): void {
    if (rule === undefined) {
      return;
    }
    const text: string = JSON.stringify(rule);
    pasteboard.getSystemPasteboard()
      .setData(pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text))
      .catch((error: Error): void => {
        AppLog.put(`复制标签分组规则失败：${error.message}`, error);
      });
  }

  /**
   * 上游 `pasteRule()`：读剪贴板 → 解析 → 返回规则（不落库，由调用方填进编辑面板）。
   *
   * 空剪贴板与解析失败两处提示照上游文案（上游这两处是硬编码字符串，不是资源键）。
   */
  async pasteRule(): Promise<TagGroupRule | undefined> {
    let text: string = '';
    try {
      const data: pasteboard.PasteData = await pasteboard.getSystemPasteboard().getData();
      text = data.getPrimaryText();
    } catch (error) {
      AppLog.put(`读取剪贴板失败：${error instanceof Error ? error.message : String(error)}`);
      text = '';
    }
    if (text === undefined || text === null || text.trim().length === 0) {
      this.emit(tagGroupRuleEffectShowMessage(Strings.get('clipboard_empty')));
      return undefined;
    }
    try {
      const parsed: TagGroupRule = JSON.parse(text) as TagGroupRule;
      if (parsed === null || parsed === undefined || typeof parsed.pattern !== 'string') {
        this.emit(tagGroupRuleEffectShowMessage(Strings.get('wrong_format')));
        return undefined;
      }
      return TagGroupRuleUiStateModel.copyRule(parsed);
    } catch (error) {
      AppLog.put(`剪贴板规则解析失败：${error instanceof Error ? error.message : String(error)}`);
      this.emit(tagGroupRuleEffectShowMessage(Strings.get('wrong_format')));
      return undefined;
    }
  }

  /**
   * 上游 `syncGroups()`：按现有规则重算全部书的分组掩码，完成后提示
   * `R.string.tag_group_sync_complete`。
   */
  private syncGroups(): void {
    this.enqueue(async (): Promise<void> => {
      const context: Context = this.context();
      // 不改规则，只按现有规则整表重算（上游 `applyTagGroupRules(books, rules)`）。
      await RdbQuery.inTransaction(context, async (): Promise<void> => {
        await TagGroupRuleApplier.applyInCurrentTransaction(context);
      });
      await appContainer().bookGroup.reload(context);
      this.emit(tagGroupRuleEffectShowMessage(Strings.get('tag_group_sync_complete')));
    });
  }

  /** 上游 `exportToUri(uri, items, selectedIds)`：只导出选中项，写进页面选好的 uri。 */
  private exportSelection(uri: string): void {
    if (uri.trim().length === 0) {
      return;
    }
    this.enqueue(async (): Promise<void> => {
      const json: string = await this.exportJson(this.items());
      if (json.length === 0) {
        // `exportJson` 已在没选中项时发过「没有选中的规则可导出」。
        return;
      }
      const file: fileIo.File = fileIo.openSync(uri,
        fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
      try {
        fileIo.writeSync(file.fd, json);
      } finally {
        fileIo.closeSync(file);
      }
      this.emit(tagGroupRuleEffectShowMessage(Strings.get('export_success')));
    });
  }

  // ---- 内部 ----

  private repository(): TagGroupRuleRepository {
    return appContainer().tagGroupRule;
  }

  private context(): Context {
    if (this.contextValue === undefined) {
      throw new Error('TagGroupRuleViewModel 尚未 initialize');
    }
    return this.contextValue;
  }

  /**
   * 上游每个写操作后面的 `autoApplyRules()`：在一个事务里「改规则 → 按规则重算全部书的
   * 分组掩码」，提交后刷新分组缓存。与 `BookGroupMutationGatewayImpl` 的实现同构，
   * 这里不经过网关是因为导入要一次写多条规则，网关只提供单条入口。
   */
  private async mutateAndApply(body: () => Promise<void>): Promise<void> {
    const context: Context = this.context();
    await RdbQuery.inTransaction(context, async (): Promise<void> => {
      await body();
      await TagGroupRuleApplier.applyInCurrentTransaction(context);
    });
    await appContainer().bookGroup.reload(context);
  }

  private stringIds(ids: number[]): Set<string> {
    const next: Set<string> = new Set<string>();
    for (let i = 0; i < ids.length; i++) {
      next.add(`${ids[i]}`);
    }
    return next;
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
        AppLog.put(`标签分组规则操作失败：${error.message}`, error);
      });
  }

  private snapshot(): TagGroupRuleUiState {
    this.compose();
    return this.state.clone();
  }

  /** 把基类的取值方法与导入态拼成契约要求的 UiState（上游 `composeUiState`）。 */
  private compose(): void {
    const rows: TagGroupRuleRow[] = this.items();
    const items: TagGroupRuleItemUi[] = rows.map((row: TagGroupRuleRow): TagGroupRuleItemUi => {
      return {
        id: row.item.id,
        displayName: row.item.displayName,
        pattern: row.item.pattern,
        groupName: row.item.groupName,
        rule: TagGroupRuleUiStateModel.copyRule(row.item.rule)
      };
    });
    const importing: boolean = this.importState().kind === 'Loading';
    this.state.items = items;
    this.state.selectedIds = new Set<number>(this.numberIds());
    this.state.searchKey = this.searchKey();
    this.state.interaction = {
      isSearchMode: this.isSearchMode(),
      isUploading: this.isUploading() || importing,
      isLoading: !this.loadedOnce
    };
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

  private emit(effect: TagGroupRuleEffect): void {
    if (this.isDisposed()) {
      return;
    }
    if (this.effectSink !== undefined) {
      this.effectSink(effect);
    }
  }

  /**
   * 推导入态。`importState()` 返回的是基类持有的同一个对象，改动是就地生效的，
   * 所以这里必须把 `items` 逐条浅拷一份再交出去 —— 否则页面拿到的引用会在下一次
   * `toggleImportSelection` 里被就地改掉，ArkUI 的 `@State` 判断不出变化。
   */
  private publishImport(): void {
    if (this.isDisposed()) {
      return;
    }
    const current: BaseImportUiState<TagGroupRule> = this.importState();
    const snapshot: BaseImportUiState<TagGroupRule> = {
      kind: current.kind,
      msg: current.msg,
      source: current.source,
      items: current.items.map((item: ImportItemWrapper<TagGroupRule>): ImportItemWrapper<TagGroupRule> => {
        const copy: ImportItemWrapper<TagGroupRule> = {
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
 * 基类钩子实现。上游这些 override 直接写在 ViewModel 里；本地因为主键要转换、
 * 且钩子需要回调容器发 effect，抽成独立类，行为逐条照上游。
 */
class TagGroupRuleAdapter implements RuleEntityAdapter<TagGroupRuleRow, TagGroupRule> {

  private effectOut: (effect: TagGroupRuleEffect) => void;
  private contextProvider: () => Context;

  constructor(effectOut: (effect: TagGroupRuleEffect) => void, contextProvider: () => Context) {
    this.effectOut = effectOut;
    this.contextProvider = contextProvider;
  }

  /** 上游 `toUiItem()`：`displayName = groupName.ifBlank { pattern }`。 */
  toUiItem(entity: TagGroupRule): TagGroupRuleRow {
    return new TagGroupRuleRow({
      id: entity.id,
      displayName: entity.groupName.trim().length > 0 ? entity.groupName : entity.pattern,
      pattern: entity.pattern,
      groupName: entity.groupName,
      rule: TagGroupRuleUiStateModel.copyRule(entity)
    });
  }

  ruleItemToEntity(item: TagGroupRuleRow): TagGroupRule {
    return TagGroupRuleUiStateModel.copyRule(item.item.rule);
  }

  /** 上游 `generateJson = GSON.toJson(entities)`；本地走仓储的 `exportRules`（见文件头第 2 条）。 */
  async generateJson(entities: TagGroupRule[]): Promise<string> {
    return appContainer().tagGroupRule.exportRules(entities);
  }

  /** 上游 `parseImportRules`：JSON 数组或单个对象，其余抛「格式不正确」。 */
  parseImportRules(text: string): TagGroupRule[] {
    const parsed = TagGroupRuleImporter.parse(text);
    if (parsed.rules.length === 0) {
      throw new Error('格式不正确');
    }
    return parsed.rules;
  }

  /** 上游 `hasChanged` 只比两个字段（id / order 不算改动）。 */
  hasChanged(newRule: TagGroupRule, oldRule: TagGroupRule): boolean {
    return newRule.groupName !== oldRule.groupName ||
      newRule.pattern !== oldRule.pattern;
  }

  /** 上游 `findOldRule(newRule) = repository.findById(newRule.id)`：按主键判重。 */
  async findOldRule(newRule: TagGroupRule): Promise<TagGroupRule | undefined> {
    return appContainer().tagGroupRule.findById(this.contextProvider(), newRule.id);
  }

  /**
   * 上游 `saveImportedRules()`：只存勾选的，`repository.insert(*rules)` 之后
   * `autoApplyRules()`，最后把导入态置 Idle。
   *
   * 这里一次事务写完整批再重算一次分组（上游的 `autoApplyRules` 也是整批之后调一次），
   * 不能逐条走网关 —— 那样每条都会重算一遍全部分组。
   */
  async saveImportedRules(): Promise<void> {
    const state: BaseImportUiState<TagGroupRule> = this.importStateRef === undefined
      ? importStateIdle<TagGroupRule>() : this.importStateRef();
    if (state.kind !== IMPORT_STATE_SUCCESS) {
      return;
    }
    const rules: TagGroupRule[] = [];
    for (let i = 0; i < state.items.length; i++) {
      if (state.items[i].isSelected) {
        rules.push(state.items[i].data);
      }
    }
    if (rules.length === 0) {
      return;
    }
    const context: Context = this.contextProvider();
    await RdbQuery.inTransaction(context, async (): Promise<void> => {
      await TagGroupRuleDao.insert(context, rules);
      await TagGroupRuleApplier.applyInCurrentTransaction(context);
    });
    await appContainer().bookGroup.reload(context);
  }

  /** 上游 `rawDataFlow = repository.flowAll()`：从库里读全表（顺带刷新仓储缓存）。 */
  async loadRawData(): Promise<TagGroupRule[]> {
    return appContainer().tagGroupRule.flowAll(this.contextProvider());
  }

  /**
   * 上游 `filterData`：`key = groupFilter.ifEmpty { searchKey }`；key 为空时用全量，
   * 否则 `groupName.contains(key, ignoreCase) || pattern.contains(key, ignoreCase)`；
   * 最后按 `order` 升序（**没有排序模式**）。
   */
  filterData(data: TagGroupRule[], searchKey: string, groupFilter: string): TagGroupRule[] {
    const rawKey: string = groupFilter.length > 0 ? groupFilter : searchKey;
    const key: string = rawKey.trim().toLowerCase();
    const filtered: TagGroupRule[] = key.length === 0
      ? data.slice()
      : data.filter((rule: TagGroupRule): boolean =>
        rule.groupName.toLowerCase().indexOf(key) >= 0 ||
          rule.pattern.toLowerCase().indexOf(key) >= 0);
    return filtered.sort((left: TagGroupRule, right: TagGroupRule): number => left.order - right.order);
  }

  /**
   * 上游 Snackbar 出队：本地统一转成 `ShowMessage` effect。
   * `actionLabel` / `url` 原样带过去——上传成功时页面据此显示带「复制链接」的对话框
   * （上游 `BaseRuleViewModel.kt:214-220`）。
   */
  onEvent(event: BaseRuleEvent): void {
    this.effectOut(tagGroupRuleEffectShowMessage(event.message, event.actionLabel, event.url));
  }

  /**
   * 上游 `uploadRepository.upload(fileName = "export_rules.json", contentType = "application/json")`
   * （`BaseRuleViewModel.kt:208-212`）。本地等价的直链上传通道是 `DirectLinkUpload`。
   * 没配置直链规则时返回空串，基类据此静默结束——与上游 `uploadRepository ?: return` 同义。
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
  private importStateRef: (() => BaseImportUiState<TagGroupRule>) | undefined = undefined;

  bindImportState(reader: () => BaseImportUiState<TagGroupRule>): void {
    this.importStateRef = reader;
  }
}
