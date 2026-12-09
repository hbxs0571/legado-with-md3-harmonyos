/**
 * 高亮标签规则管理页状态容器。
 *
 * 逐项对齐上游 `ui/highlightTagRule/HighlightTagRuleViewModel.kt`（222 行）+ 基类
 * `base/BaseRuleViewModel.kt`（315 行）：
 *   - 基类负责搜索键、选中集合、搜索态、上传态、导入态与 `localItems`（拖拽临时顺序）；
 *     本类只补上游子类的 24 支 intent 与九个私有动作；
 *   - `EnableSelection` / `DisableSelection` / `DeleteSelection` 都是「按选中集合操作完
 *     立刻清空选中」（上游三支后面紧跟 `setSelection(emptySet())`）；
 *   - `SaveSortOrder` 只在 `localItems` 非空时落库，落完清掉临时顺序（上游
 *     `_localItems.value ?: return` + `_localItems.value = null`）；
 *   - `findOldRule` 走 `repository.findById`，与 `TxtTocRuleViewModel` 恒返回 null 不同：
 *     高亮规则按主键判重，库里已有的条目在导入预览里显示为「已存在」且默认不勾；
 *   - `pasteRule()` 返回 `HighlightTagRule | undefined`，剪贴板为空提示「剪贴板没有内容」、
 *     解析失败提示「格式不对」，与上游两处 `ShowMessage` 一致。
 *
 * 两处本地适配，都在代码处注明：
 *   1. **主键类型**。上游 `BaseRuleViewModel<T, E, ID, S>` 的 ID 是 `Long`，本页契约
 *      `HighlightTagRuleItemUi.id` 也是 `number`；本地基类把主键统一成 `string`（因为书源、
 *      订阅源的主键都是字符串）。所以这里用一个包装行 `HighlightTagRuleRow`（`id: string` +
 *      原 `item`）交给基类，出状态时再拆回 `HighlightTagRuleItemUi[]`。
 *   2. **导出的文件格式**。上游 `exportToUri` 直接写 `GSON.toJson(rules)`（紧凑、不重排）；
 *      本地沿用仓储既有的 `exportRules()`（缩进 2 空格），与 TXT 目录规则页同口径，
 *      让导出的 JSON 可读、跨设备导入后 `order` 顺序稳定。
 */

import { Context } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import { pasteboard } from '@kit.BasicServicesKit';
import {
  HighlightTagRuleEffect,
  HighlightTagRuleIntent,
  HighlightTagRuleItemUi,
  HighlightTagRuleUiState,
  emptyHighlightTagRuleUiState,
  highlightTagRuleEffectShowMessage
} from '../domain/contract/HighlightTagRuleContract';
import {
  BaseImportUiState,
  IMPORT_STATE_SUCCESS,
  ImportItemWrapper,
  InteractionState,
  SelectableItem,
  copyInteractionState,
  importStateIdle
} from '../domain/contract/UiStateBasics';
import { HighlightTagRule } from '../model/HighlightTagRule';
import { HighlightTagRuleRepository } from '../data/repository/HighlightTagRuleRepository';
import { HighlightTagRuleImporter } from '../data/repository/HighlightTagRuleImporter';
import { appContainer } from '../di/AppContainer';
import { AppLog } from '../lib/AppLog';
import { DirectLinkRule, DirectLinkUpload, DirectLinkUploadStore } from '../lib/DirectLinkUpload';
import { BaseRuleEvent, BaseRuleViewModel, RuleEntityAdapter } from './BaseRuleViewModel';
import { Strings } from '../lib/Strings';

/**
 * 基类要的 UI 行：`id` 必须是字符串（基类统一用 string 主键），
 * `item` 保留契约里的数字主键视图。
 */
export class HighlightTagRuleRow implements SelectableItem<string> {
  id: string;
  item: HighlightTagRuleItemUi;

  constructor(item: HighlightTagRuleItemUi) {
    this.id = `${item.id}`;
    this.item = item;
  }
}

/** 可变的界面状态实现，字段与契约接口逐项对应。 */
export class HighlightTagRuleUiStateModel implements HighlightTagRuleUiState {
  items: HighlightTagRuleItemUi[] = [];
  selectedIds: Set<number> = new Set<number>();
  searchKey: string = '';
  interaction: InteractionState = { isSearchMode: false, isUploading: false, isLoading: false };

  constructor(state?: HighlightTagRuleUiState) {
    if (state !== undefined) {
      this.items = HighlightTagRuleUiStateModel.copyItems(state.items);
      this.selectedIds = new Set<number>(state.selectedIds);
      this.searchKey = state.searchKey;
      this.interaction = copyInteractionState(state.interaction);
    }
  }

  /** 深拷贝：状态快照不能与调用方共享引用。 */
  clone(): HighlightTagRuleUiStateModel {
    return new HighlightTagRuleUiStateModel(this);
  }

  /** 逐条复制（ArkTS 不能对象展开，也不能让快照与内部数组同引用）。 */
  static copyItems(items: HighlightTagRuleItemUi[]): HighlightTagRuleItemUi[] {
    return items.map((item: HighlightTagRuleItemUi): HighlightTagRuleItemUi => {
      return {
        id: item.id,
        displayName: item.displayName,
        pattern: item.pattern,
        isEnabled: item.isEnabled,
        rule: HighlightTagRuleUiStateModel.copyRule(item.rule)
      };
    });
  }

  /** 上游 `HighlightTagRule` 是 data class，本地手写逐字段拷贝。 */
  static copyRule(rule: HighlightTagRule): HighlightTagRule {
    return {
      id: rule.id,
      title: rule.title,
      pattern: rule.pattern,
      enabled: rule.enabled,
      order: rule.order
    };
  }
}

export class HighlightTagRuleViewModel extends BaseRuleViewModel<HighlightTagRuleRow, HighlightTagRule> {

  private state: HighlightTagRuleUiStateModel = new HighlightTagRuleUiStateModel(emptyHighlightTagRuleUiState());
  private stateSink: ((state: HighlightTagRuleUiState) => void) | undefined = undefined;
  private effectSink: ((effect: HighlightTagRuleEffect) => void) | undefined = undefined;
  /**
   * 导入态单独一条通道。
   * 上游把 `importState` 当独立 StateFlow 喂给 `BatchImportDialog`，不在 `ListUiState` 里；
   * 本地契约的 `HighlightTagRuleUiState` 也没有这个字段，所以不能塞进 uiState。
   */
  private importSink: ((state: BaseImportUiState<HighlightTagRule>) => void) | undefined = undefined;
  private contextValue: Context | undefined = undefined;
  private initialized: boolean = false;
  /**
   * 首次 `refresh()` 是否已完成。
   *
   * 上游 `initialValue = HighlightTagRuleUiState(interaction = InteractionState(isLoading = true))`
   * （`HighlightTagRuleViewModel.kt:31`），`combine` 第一次发射后 `composeUiState` 才写
   * `isLoading = false`。所以「首帧 loading」是上游真实存在的状态，不是可省的中间态。
   */
  private loadedOnce: boolean = false;
  /** 串行任务链：所有写库按调用顺序执行，避免连点两次开关时并发写同一张表。 */
  private taskChain: Promise<void> = Promise.resolve();

  constructor() {
    super(new HighlightTagRuleAdapter((effect: HighlightTagRuleEffect) => this.emit(effect),
      () => this.context()));
    // 上游初始状态是 `InteractionState(isLoading = true)`，首次 refresh 完才落 false。
    this.state.interaction = { isSearchMode: false, isUploading: false, isLoading: true };
  }

  bindStateSink(sink: (state: HighlightTagRuleUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: HighlightTagRuleEffect) => void): void {
    this.effectSink = sink;
  }

  /** 绑定导入态通道；绑定即回推当前值，页面首帧就能判断要不要弹预览面板。 */
  bindImportSink(sink: (state: BaseImportUiState<HighlightTagRule>) => void): void {
    this.importSink = sink;
    sink(this.importState());
  }

  currentState(): HighlightTagRuleUiState {
    return this.snapshot();
  }

  /** 幂等初始化：首次拉一次全量（对齐上游 `rawDataFlow` 的首帧）。 */
  initialize(context: Context): void {
    this.contextValue = context;
    const adapter: HighlightTagRuleAdapter = this.adapter as HighlightTagRuleAdapter;
    adapter.bindImportState((): BaseImportUiState<HighlightTagRule> => this.importState());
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

  // ---- 上游 `onIntent` 24 支 ----

  onIntent(intent: HighlightTagRuleIntent): void {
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
      case 'EnableSelection':
        this.enqueueSelection((ids: number[]) => this.repository().enableByIds(this.context(), ids));
        break;
      case 'DisableSelection':
        this.enqueueSelection((ids: number[]) => this.repository().disableByIds(this.context(), ids));
        break;
      case 'DeleteSelection':
        this.enqueueSelection((ids: number[]) => this.repository().deleteByIds(this.context(), ids));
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
      case 'SetRuleEnabled':
        this.setRuleEnabled(intent.rule, intent.boolValue);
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
    const rows: HighlightTagRuleRow[] = this.items();
    for (let i = 0; i < rows.length; i++) {
      next.add(rows[i].id);
    }
    this.setSelection(next);
  }

  /** 上游 `invertSelection()`：`items - selectedIds`。 */
  private invertSelection(): void {
    const current: Set<string> = this.selectedIds();
    const next: Set<string> = new Set<string>();
    const rows: HighlightTagRuleRow[] = this.items();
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
  private enqueueSelection(operation: (ids: number[]) => Promise<void>): void {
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

  /** 上游 `saveSortOrder()`：只在有临时顺序时落库，落完清掉。 */
  private saveSortOrder(): void {
    const local: HighlightTagRuleRow[] | undefined = this.localItems();
    if (local === undefined) {
      return;
    }
    const rules: HighlightTagRule[] = local.map((row: HighlightTagRuleRow): HighlightTagRule => row.item.rule);
    this.clearLocalItems();
    this.enqueue(async (): Promise<void> => {
      await this.repository().moveOrder(this.context(), rules);
      await this.refresh();
    });
  }

  /** 上游 `SaveRule(rule, isNew)`：`isNew` 走 insert、否则 update（仓储两支都已存在）。 */
  private saveRule(rule: HighlightTagRule | undefined, isNew: boolean): void {
    if (rule === undefined) {
      return;
    }
    this.enqueue(async (): Promise<void> => {
      try {
        if (isNew) {
          await this.repository().insert(this.context(), [rule]);
        } else {
          await this.repository().update(this.context(), [rule]);
        }
      } catch (error) {
        this.emit(highlightTagRuleEffectShowMessage(
          error instanceof Error ? error.message : String(error)));
        return;
      }
      await this.refresh();
    });
  }

  /** 上游 `delete(rule)`。 */
  private deleteRule(rule: HighlightTagRule | undefined): void {
    if (rule === undefined) {
      return;
    }
    this.enqueue(async (): Promise<void> => {
      await this.repository().delete(this.context(), [rule]);
      await this.refresh();
    });
  }

  /** 上游 `update(rule.copy(enabled = enabled))`。 */
  private setRuleEnabled(rule: HighlightTagRule | undefined, enabled: boolean): void {
    if (rule === undefined) {
      return;
    }
    const next: HighlightTagRule = {
      id: rule.id,
      title: rule.title,
      pattern: rule.pattern,
      enabled: enabled,
      order: rule.order
    };
    this.enqueue(async (): Promise<void> => {
      try {
        await this.repository().update(this.context(), [next]);
      } catch (error) {
        this.emit(highlightTagRuleEffectShowMessage(
          error instanceof Error ? error.message : String(error)));
        return;
      }
      await this.refresh();
    });
  }

  /** 上游 `copyRule(rule) = context.sendToClip(GSON.toJson(rule))`：原样 JSON，不包装。 */
  private copyRule(rule: HighlightTagRule | undefined): void {
    if (rule === undefined) {
      return;
    }
    const text: string = JSON.stringify(rule);
    pasteboard.getSystemPasteboard()
      .setData(pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text))
      .catch((error: Error): void => {
        AppLog.put(`复制高亮标签规则失败：${error.message}`, error);
      });
  }

  /**
   * 上游 `pasteRule()`：读剪贴板 → 解析 → 返回规则（不落库，由调用方填进编辑面板）。
   *
   * 空剪贴板提示「剪贴板没有内容」、解析失败提示「格式不对」，两处文案照上游
   * `R.string.clipboard_empty` / `R.string.invalid_format`。
   */
  async pasteRule(): Promise<HighlightTagRule | undefined> {
    let text: string = '';
    try {
      const data: pasteboard.PasteData = await pasteboard.getSystemPasteboard().getData();
      text = data.getPrimaryText();
    } catch (error) {
      AppLog.put(`读取剪贴板失败：${error instanceof Error ? error.message : String(error)}`);
      text = '';
    }
    if (text === undefined || text === null || text.trim().length === 0) {
      this.emit(highlightTagRuleEffectShowMessage(Strings.get('clipboard_empty')));
      return undefined;
    }
    try {
      const parsed: HighlightTagRule = JSON.parse(text) as HighlightTagRule;
      if (parsed === null || parsed === undefined || typeof parsed.pattern !== 'string') {
        this.emit(highlightTagRuleEffectShowMessage(Strings.get('wrong_format')));
        return undefined;
      }
      return HighlightTagRuleUiStateModel.copyRule(parsed);
    } catch (error) {
      AppLog.put(`剪贴板规则解析失败：${error instanceof Error ? error.message : String(error)}`);
      this.emit(highlightTagRuleEffectShowMessage(Strings.get('wrong_format')));
      return undefined;
    }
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
      this.emit(highlightTagRuleEffectShowMessage(Strings.get('export_success')));
    });
  }

  // ---- 出状态 ----

  private repository(): HighlightTagRuleRepository {
    return appContainer().highlightTagRule;
  }

  private context(): Context {
    if (this.contextValue === undefined) {
      throw new Error('HighlightTagRuleViewModel 尚未 initialize');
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
        AppLog.put(`高亮标签规则操作失败：${error.message}`, error);
      });
  }

  private snapshot(): HighlightTagRuleUiState {
    this.compose();
    return this.state.clone();
  }

  /** 把基类的取值方法与导入态拼成契约要求的 UiState（上游 `composeUiState`）。 */
  private compose(): void {
    const rows: HighlightTagRuleRow[] = this.items();
    const items: HighlightTagRuleItemUi[] = rows.map((row: HighlightTagRuleRow): HighlightTagRuleItemUi => {
      return {
        id: row.item.id,
        displayName: row.item.displayName,
        pattern: row.item.pattern,
        isEnabled: row.item.isEnabled,
        rule: HighlightTagRuleUiStateModel.copyRule(row.item.rule)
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

  private emit(effect: HighlightTagRuleEffect): void {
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
    const current: BaseImportUiState<HighlightTagRule> = this.importState();
    const snapshot: BaseImportUiState<HighlightTagRule> = {
      kind: current.kind,
      msg: current.msg,
      source: current.source,
      items: current.items.map((item: ImportItemWrapper<HighlightTagRule>): ImportItemWrapper<HighlightTagRule> => {
        const copy: ImportItemWrapper<HighlightTagRule> = {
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
 * 基类钩子实现。上游这十个 override 直接写在 ViewModel 里；本地因为主键要转换、
 * 且钩子需要回调容器发 effect，抽成独立类，行为逐条照上游。
 */
class HighlightTagRuleAdapter implements RuleEntityAdapter<HighlightTagRuleRow, HighlightTagRule> {

  private effectOut: (effect: HighlightTagRuleEffect) => void;
  private contextProvider: () => Context;

  constructor(effectOut: (effect: HighlightTagRuleEffect) => void, contextProvider: () => Context) {
    this.effectOut = effectOut;
    this.contextProvider = contextProvider;
  }

  /** 上游 `toUiItem()`：`displayName = title.ifBlank { pattern }`。 */
  toUiItem(entity: HighlightTagRule): HighlightTagRuleRow {
    return new HighlightTagRuleRow({
      id: entity.id,
      displayName: entity.title.trim().length > 0 ? entity.title : entity.pattern,
      pattern: entity.pattern,
      isEnabled: entity.enabled,
      rule: HighlightTagRuleUiStateModel.copyRule(entity)
    });
  }

  ruleItemToEntity(item: HighlightTagRuleRow): HighlightTagRule {
    return HighlightTagRuleUiStateModel.copyRule(item.item.rule);
  }

  /** 上游 `generateJson = GSON.toJson(entities)`；本地走仓储的 `exportRules`（见文件头第 2 条）。 */
  async generateJson(entities: HighlightTagRule[]): Promise<string> {
    return appContainer().highlightTagRule.exportRules(entities);
  }

  /** 上游 `parseImportRules`：JSON 数组或单个对象，其余抛「格式不正确」。 */
  parseImportRules(text: string): HighlightTagRule[] {
    const parsed = HighlightTagRuleImporter.parse(text);
    if (parsed.rules.length === 0) {
      throw new Error('格式不正确');
    }
    return parsed.rules;
  }

  /** 上游 `hasChanged` 只比三个字段（id / order 不算改动）。 */
  hasChanged(newRule: HighlightTagRule, oldRule: HighlightTagRule): boolean {
    return newRule.title !== oldRule.title ||
      newRule.pattern !== oldRule.pattern ||
      newRule.enabled !== oldRule.enabled;
  }

  /** 上游 `findOldRule(newRule) = repository.findById(newRule.id)`：按主键判重。 */
  async findOldRule(newRule: HighlightTagRule): Promise<HighlightTagRule | undefined> {
    return appContainer().highlightTagRule.findById(this.contextProvider(), newRule.id);
  }

  /** 上游 `saveImportedRules()`：只存勾选的，走仓储批量 insert（同主键覆盖）。 */
  async saveImportedRules(): Promise<void> {
    const state: BaseImportUiState<HighlightTagRule> = this.importStateRef === undefined
      ? importStateIdle<HighlightTagRule>() : this.importStateRef();
    if (state.kind !== IMPORT_STATE_SUCCESS) {
      return;
    }
    const rules: HighlightTagRule[] = [];
    for (let i = 0; i < state.items.length; i++) {
      if (state.items[i].isSelected) {
        rules.push(state.items[i].data);
      }
    }
    if (rules.length === 0) {
      return;
    }
    await appContainer().highlightTagRule.insert(this.contextProvider(), rules);
  }

  /** 上游 `rawDataFlow = repository.flowAll()`：从库里读全表（顺带刷新仓储缓存）。 */
  async loadRawData(): Promise<HighlightTagRule[]> {
    return appContainer().highlightTagRule.flowAll(this.contextProvider());
  }

  /**
   * 上游 `filterData`：`key = groupFilter.ifEmpty { searchKey }`；key 为空时用全量，
   * 否则 `title.contains(key, ignoreCase) || pattern.contains(key, ignoreCase)`；
   * 最后按 `order` 升序。
   */
  filterData(data: HighlightTagRule[], searchKey: string, groupFilter: string): HighlightTagRule[] {
    const rawKey: string = groupFilter.length > 0 ? groupFilter : searchKey;
    const key: string = rawKey.trim().toLowerCase();
    const filtered: HighlightTagRule[] = key.length === 0
      ? data.slice()
      : data.filter((rule: HighlightTagRule): boolean =>
        rule.title.toLowerCase().indexOf(key) >= 0 || rule.pattern.toLowerCase().indexOf(key) >= 0);
    return filtered.sort((left: HighlightTagRule, right: HighlightTagRule): number => left.order - right.order);
  }

  /**
   * 上游 Snackbar 出队：本地统一转成 `ShowMessage` effect。
   * `actionLabel` / `url` 原样带过去——上传成功时页面据此显示带「复制链接」的对话框
   * （上游 `BaseRuleViewModel.kt:214-220`）。
   */
  onEvent(event: BaseRuleEvent): void {
    this.effectOut(highlightTagRuleEffectShowMessage(event.message, event.actionLabel, event.url));
  }

  /**
   * 上游 `uploadRepository.upload(fileName = "export_rules.json", contentType = "application/json")`
   * （`BaseRuleViewModel.kt:208-212`）。本地等价的直链上传通道是 `DirectLinkUpload`
   * （书单导出 `BookshelfPage.uploadBookList` 用的同一套）。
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
  private importStateRef: (() => BaseImportUiState<HighlightTagRule>) | undefined = undefined;

  bindImportState(reader: () => BaseImportUiState<HighlightTagRule>): void {
    this.importStateRef = reader;
  }
}
