/**
 * TXT 目录规则管理页状态容器。
 *
 * 逐项对齐上游 `ui/book/toc/rule/TxtTocRuleViewModel.kt`（193 行）+ 基类
 * `base/BaseRuleViewModel.kt`（315 行）：
 *   - 基类负责搜索键、选中集合、搜索态、上传态、导入态与 `localItems`（拖拽临时顺序）；
 *     本类只补上游子类的 25 支 intent 与九个私有动作；
 *   - `EnableSelection` / `DisableSelection` / `DeleteSelection` 都是「按选中集合操作完
 *     立刻清空选中」，与上游一致（上游 `setSelection(emptySet())` 紧跟其后）；
 *   - `SaveSortOrder` 只在 `localItems` 非空时落库，落完清掉临时顺序（上游
 *     `_localItems.value ?: return` + `_localItems.value = null`）；
 *   - `findOldRule` 恒返回 `undefined`：上游就是 `return null`，所以导入预览里每条都是
 *     「新增」且默认勾选，这是上游行为不是遗漏；
 *   - `pasteRule()` 返回 `TxtTocRule | undefined`，剪贴板为空提示「剪贴板没有内容」、
 *     解析失败提示「格式不正确」，与上游两处 `ShowMessage` 一致。
 *
 * 两处本地适配，都在代码处注明：
 *   1. **主键类型**。上游 `BaseRuleViewModel<T, E, ID, S>` 的 ID 是 `Long`，本页契约
 *      `TxtTocRuleItemUi.id` 也是 `number`；本地基类把主键统一成 `string`（因为书源、订阅源
 *      的主键都是字符串）。所以这里用一个包装行 `TxtTocRuleRow`（`id: string` + 原 `item`）
 *      交给基类，出状态时再拆回 `TxtTocRuleItemUi[]` —— 转换只发生在这一处。
 *   2. **导出的文件格式**。上游 `exportToUri` 直接写 `GSON.toJson(rules)`（紧凑、不重排）；
 *      本地沿用仓储既有的 `exportRules()`（缩进 2 空格 + 按 serialNumber 重排），
 *      因为文件里 `serialNumber` 决定导入后的匹配顺序，重排后跨设备恢复顺序才稳定。
 *      这一处与上游的字节差异是有意的，不是漏做。
 */

import { Context } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import { pasteboard } from '@kit.BasicServicesKit';
import {
  TxtTocRuleEffect,
  TxtTocRuleIntent,
  TxtTocRuleItemUi,
  TxtTocRuleUiState,
  emptyTxtTocRuleUiState,
  txtTocRuleEffectShowMessage
} from '../domain/contract/TxtTocRuleContract';
import {
  BaseImportUiState,
  IMPORT_STATE_SUCCESS,
  ImportItemWrapper,
  InteractionState,
  SelectableItem,
  copyInteractionState,
  importStateIdle
} from '../domain/contract/UiStateBasics';
import { TxtTocRule } from '../model/TxtTocRule';
import { TxtTocRuleRepository } from '../data/repository/TxtTocRuleRepository';
import { TxtTocRuleImporter } from '../data/repository/TxtTocRuleImporter';
import { appContainer } from '../di/AppContainer';
import { AppLog } from '../lib/AppLog';
import { DirectLinkRule, DirectLinkUpload, DirectLinkUploadStore } from '../lib/DirectLinkUpload';
import { BaseRuleEvent, BaseRuleViewModel, RuleEntityAdapter } from './BaseRuleViewModel';
import { Strings } from '../lib/Strings';

/**
 * 基类要的 UI 行：`id` 必须是字符串（基类统一用 string 主键），
 * `item` 保留契约里的数字主键视图。
 */
export class TxtTocRuleRow implements SelectableItem<string> {
  id: string;
  item: TxtTocRuleItemUi;

  constructor(item: TxtTocRuleItemUi) {
    this.id = `${item.id}`;
    this.item = item;
  }
}

/** 可变的界面状态实现，字段与契约接口逐项对应。 */
export class TxtTocRuleUiStateModel implements TxtTocRuleUiState {
  items: TxtTocRuleItemUi[] = [];
  selectedIds: number[] = [];
  searchKey: string = '';
  interaction: InteractionState = { isSearchMode: false, isUploading: false, isLoading: false };

  constructor(state?: TxtTocRuleUiState) {
    if (state !== undefined) {
      this.items = TxtTocRuleUiStateModel.copyItems(state.items);
      this.selectedIds = state.selectedIds.slice();
      this.searchKey = state.searchKey;
      this.interaction = copyInteractionState(state.interaction);
    }
  }

  /** 深拷贝：状态快照不能与调用方共享引用。 */
  clone(): TxtTocRuleUiStateModel {
    return new TxtTocRuleUiStateModel(this);
  }

  /** 逐条复制（ArkTS 不能对象展开，也不能让快照与内部数组同引用）。 */
  static copyItems(items: TxtTocRuleItemUi[]): TxtTocRuleItemUi[] {
    return items.map((item: TxtTocRuleItemUi): TxtTocRuleItemUi => {
      return {
        id: item.id,
        name: item.name,
        isEnabled: item.isEnabled,
        rule: TxtTocRuleUiStateModel.copyRule(item.rule),
        example: item.example
      };
    });
  }

  /** 上游 `TxtTocRule` 是 data class，本地手写逐字段拷贝。 */
  static copyRule(rule: TxtTocRule): TxtTocRule {
    return {
      id: rule.id,
      name: rule.name,
      chapterRule: rule.chapterRule,
      volumeRule: rule.volumeRule,
      example: rule.example,
      serialNumber: rule.serialNumber,
      enable: rule.enable
    };
  }
}

export class TxtTocRuleViewModel extends BaseRuleViewModel<TxtTocRuleRow, TxtTocRule> {

  private state: TxtTocRuleUiStateModel = new TxtTocRuleUiStateModel(emptyTxtTocRuleUiState());
  private stateSink: ((state: TxtTocRuleUiState) => void) | undefined = undefined;
  private effectSink: ((effect: TxtTocRuleEffect) => void) | undefined = undefined;
  /**
   * 导入态单独一条通道。
   * 上游把 `importState` 当独立 StateFlow 喂给 `BatchImportDialog`，不在 `ListUiState` 里；
   * 本地契约的 `TxtTocRuleUiState` 也没有这个字段，所以不能塞进 uiState —— 塞进去就得改契约。
   */
  private importSink: ((state: BaseImportUiState<TxtTocRule>) => void) | undefined = undefined;
  private contextValue: Context | undefined = undefined;
  private initialized: boolean = false;
  /**
   * 首次 `refresh()` 是否已完成。
   *
   * 上游 `initialValue = TxtTocRuleUiState(interaction = InteractionState(isLoading = true))`
   * （`TxtTocRuleViewModel.kt:31`），`combine` 第一次发射后 `composeUiState` 才写
   * `isLoading = false`（`:109`）。所以「首帧 loading」是上游真实存在的状态，不是可省的中间态：
   * 页面靠它画首屏进度圈。本地 `compose()` 原先无条件写 `false`，把这个状态吞掉了。
   */
  private loadedOnce: boolean = false;
  /** 串行任务链：所有写库按调用顺序执行，避免连点两次开关时并发写同一张表。 */
  private taskChain: Promise<void> = Promise.resolve();

  constructor() {
    super(new TxtTocRuleAdapter((effect: TxtTocRuleEffect) => this.emit(effect),
      () => this.context()));
    // 上游初始状态是 `InteractionState(isLoading = true)`，首次 refresh 完才落 false。
    this.state.interaction = { isSearchMode: false, isUploading: false, isLoading: true };
  }

  bindStateSink(sink: (state: TxtTocRuleUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: TxtTocRuleEffect) => void): void {
    this.effectSink = sink;
  }

  /** 绑定导入态通道；绑定即回推当前值，页面首帧就能判断要不要弹预览面板。 */
  bindImportSink(sink: (state: BaseImportUiState<TxtTocRule>) => void): void {
    this.importSink = sink;
    sink(this.importState());
  }

  currentState(): TxtTocRuleUiState {
    return this.snapshot();
  }

  /** 幂等初始化：首次拉一次全量（对齐上游 `rawDataFlow` 的首帧）。 */
  initialize(context: Context): void {
    this.contextValue = context;
    const adapter: TxtTocRuleAdapter = this.adapter as TxtTocRuleAdapter;
    adapter.bindImportState((): BaseImportUiState<TxtTocRule> => this.importState());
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

  // ---- 上游 `onIntent` 25 支 ----

  onIntent(intent: TxtTocRuleIntent): void {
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
        this.enqueueSelection((ids: number[]) => this.repository().setEnabledBatch(this.context(), ids, true));
        break;
      case 'DisableSelection':
        this.enqueueSelection((ids: number[]) => this.repository().setEnabledBatch(this.context(), ids, false));
        break;
      case 'DeleteSelection':
        this.enqueueSelection((ids: number[]) => this.repository().removeBatch(this.context(), ids));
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
        this.moveItemInList(intent.fromIndex, intent.toIndex);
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
        this.toggleImportSelection(intent.index);
        this.publishImport();
        break;
      case 'ToggleImportAll':
        this.toggleImportAll(intent.boolValue);
        this.publishImport();
        break;
      case 'UpdateImportItem':
        if (intent.rule !== undefined) {
          this.updateImportItem(intent.index, intent.rule);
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
      case 'ImportBuiltInRules':
        this.importBuiltInRules();
        break;
      default:
        break;
    }
    // 上游的 `_selectedIds` / `_searchKey` / `_searchMode` / `_localItems` 都是
    // `MutableStateFlow`，改完自动重发；本地是普通字段，只靠 `enqueue` 完成后那次
    // `publish()` 推送，纯内存的同步动作（全选、反选、单选、进出搜索、移动行）
    // 就永远到不了界面 —— 上机表现为「点选择模式毫无反应」。这里统一补一次推送，
    // 异步分支多推一帧无害（`publish` 幂等，且判过 `isDisposed`）。
    this.publish();
  }

  // ---- 上游子类私有动作 ----

  /** 上游 `selectAll()`：全量 items 的 id 进选中集合。 */
  private selectAll(): void {
    const next: Set<string> = new Set<string>();
    const rows: TxtTocRuleRow[] = this.items();
    for (let i = 0; i < rows.length; i++) {
      next.add(rows[i].id);
    }
    this.setSelection(next);
  }

  /** 上游 `invertSelection()`：`items - selectedIds`。 */
  private invertSelection(): void {
    const current: Set<string> = this.selectedIds();
    const next: Set<string> = new Set<string>();
    const rows: TxtTocRuleRow[] = this.items();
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

  /** 上游 `saveSortOrder()`：只在有临时顺序时落库，落完清掉。 */
  private saveSortOrder(): void {
    const local: TxtTocRuleRow[] | undefined = this.localItems();
    if (local === undefined) {
      return;
    }
    const rules: TxtTocRule[] = local.map((row: TxtTocRuleRow): TxtTocRule => row.item.rule);
    this.clearLocalItems();
    this.enqueue(async (): Promise<void> => {
      await this.repository().saveOrder(this.context(), rules);
      await this.refresh();
    });
  }

  /** 上游 `save(rule, isNew)`：本地仓储 `save` 已按 id 分流新增/覆盖。 */
  private saveRule(rule: TxtTocRule | undefined, isNew: boolean): void {
    if (rule === undefined) {
      return;
    }
    this.enqueue(async (): Promise<void> => {
      try {
        await this.repository().save(this.context(), rule);
      } catch (error) {
        this.emit(txtTocRuleEffectShowMessage(
          error instanceof Error ? error.message : String(error)));
        return;
      }
      await this.refresh();
    });
    // `isNew` 在本地仓储里由「同 id 是否存在」决定，参数只为与上游签名对齐。
    if (isNew) {
      AppLog.put(`TXT 目录规则新建：${rule.name}`);
    }
  }

  /** 上游 `delete(rule)`。 */
  private deleteRule(rule: TxtTocRule | undefined): void {
    if (rule === undefined) {
      return;
    }
    this.enqueue(async (): Promise<void> => {
      await this.repository().remove(this.context(), rule.id);
      await this.refresh();
    });
  }

  /** 上游 `update(rule.copy(enable = enabled))`。 */
  private setRuleEnabled(rule: TxtTocRule | undefined, enabled: boolean): void {
    if (rule === undefined) {
      return;
    }
    this.enqueue(async (): Promise<void> => {
      try {
        await this.repository().setEnabled(this.context(), rule.id, enabled);
      } catch (error) {
        this.emit(txtTocRuleEffectShowMessage(
          error instanceof Error ? error.message : String(error)));
        return;
      }
      await this.refresh();
    });
  }

  /** 上游 `copyRule(rule) = context.sendToClip(GSON.toJson(rule))`：原样 JSON，不包装。 */
  private copyRule(rule: TxtTocRule | undefined): void {
    if (rule === undefined) {
      return;
    }
    const text: string = JSON.stringify(rule);
    pasteboard.getSystemPasteboard()
      .setData(pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text))
      .catch((error: Error): void => {
        AppLog.put(`复制目录规则失败：${error.message}`, error);
      });
  }

  /**
   * 上游 `pasteRule()`：读剪贴板 → 解析 → 返回规则（不落库，由调用方填进编辑面板）。
   *
   * 空剪贴板提示「剪贴板没有内容」、解析失败提示「格式不正确」，两处文案照上游
   * `R.string.clipboard_empty` / `R.string.invalid_format`。
   */
  async pasteRule(): Promise<TxtTocRule | undefined> {
    let text: string = '';
    try {
      const data: pasteboard.PasteData = await pasteboard.getSystemPasteboard().getData();
      text = data.getPrimaryText();
    } catch (error) {
      AppLog.put(`读取剪贴板失败：${error instanceof Error ? error.message : String(error)}`);
      text = '';
    }
    if (text === undefined || text === null || text.trim().length === 0) {
      this.emit(txtTocRuleEffectShowMessage(Strings.get('clipboard_empty')));
      return undefined;
    }
    try {
      const parsed: TxtTocRule = JSON.parse(text) as TxtTocRule;
      if (parsed === null || parsed === undefined || typeof parsed.chapterRule !== 'string') {
        this.emit(txtTocRuleEffectShowMessage(Strings.get('invalid_format')));
        return undefined;
      }
      return TxtTocRuleUiStateModel.copyRule(parsed);
    } catch (error) {
      AppLog.put(`剪贴板规则解析失败：${error instanceof Error ? error.message : String(error)}`);
      this.emit(txtTocRuleEffectShowMessage(Strings.get('invalid_format')));
      return undefined;
    }
  }

  /**
   * 上游 `importBuiltInRules()`：读内置规则库 → 批量导入 → 提示 `import_built_in_rules`
   * （「导入内置规则」，上游就是这么一句，不报条数）。
   */
  private importBuiltInRules(): void {
    this.enqueue(async (): Promise<void> => {
      const builtin: TxtTocRule[] = this.repository().loadBuiltinRules(this.context());
      if (builtin.length > 0) {
        await this.repository().importRules(this.context(), builtin);
      }
      await this.refresh();
      this.emit(txtTocRuleEffectShowMessage(Strings.get('import_built_in_rules')));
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
      this.emit(txtTocRuleEffectShowMessage(Strings.get('export_success')));
    });
  }

  // ---- 出状态 ----

  private repository(): TxtTocRuleRepository {
    return appContainer().txtTocRule;
  }

  private context(): Context {
    if (this.contextValue === undefined) {
      throw new Error('TxtTocRuleViewModel 尚未 initialize');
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
        AppLog.put(`TXT 目录规则操作失败：${error.message}`, error);
      });
  }

  private snapshot(): TxtTocRuleUiState {
    this.compose();
    return this.state.clone();
  }

  /** 把基类的取值方法与导入态拼成契约要求的 UiState（上游 `composeUiState`）。 */
  private compose(): void {
    const rows: TxtTocRuleRow[] = this.items();
    const items: TxtTocRuleItemUi[] = rows.map((row: TxtTocRuleRow): TxtTocRuleItemUi => {
      return {
        id: row.item.id,
        name: row.item.name,
        isEnabled: row.item.isEnabled,
        rule: TxtTocRuleUiStateModel.copyRule(row.item.rule),
        example: row.item.example
      };
    });
    const importing: boolean = this.importState().kind === 'Loading';
    this.state.items = items;
    this.state.selectedIds = this.numberIds();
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

  private emit(effect: TxtTocRuleEffect): void {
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
    const current: BaseImportUiState<TxtTocRule> = this.importState();
    const snapshot: BaseImportUiState<TxtTocRule> = {
      kind: current.kind,
      msg: current.msg,
      source: current.source,
      items: current.items.map((item: ImportItemWrapper<TxtTocRule>): ImportItemWrapper<TxtTocRule> => {
        const copy: ImportItemWrapper<TxtTocRule> = {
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
 * 基类钩子实现。上游这九个 override 直接写在 ViewModel 里；本地因为主键要转换、
 * 且钩子需要回调容器发 effect，抽成独立类，行为逐条照上游。
 */
class TxtTocRuleAdapter implements RuleEntityAdapter<TxtTocRuleRow, TxtTocRule> {

  private effectOut: (effect: TxtTocRuleEffect) => void;
  private contextProvider: () => Context;

  constructor(effectOut: (effect: TxtTocRuleEffect) => void, contextProvider: () => Context) {
    this.effectOut = effectOut;
    this.contextProvider = contextProvider;
  }

  toUiItem(entity: TxtTocRule): TxtTocRuleRow {
    return new TxtTocRuleRow({
      id: entity.id,
      name: entity.name,
      isEnabled: entity.enable,
      rule: TxtTocRuleUiStateModel.copyRule(entity),
      example: entity.example === undefined ? '' : entity.example
    });
  }

  ruleItemToEntity(item: TxtTocRuleRow): TxtTocRule {
    return TxtTocRuleUiStateModel.copyRule(item.item.rule);
  }

  /** 上游 `generateJson = GSON.toJson(entities)`；本地走仓储的 `exportRules`（见文件头第 2 条）。 */
  async generateJson(entities: TxtTocRule[]): Promise<string> {
    return appContainer().txtTocRule.exportRules(entities);
  }

  /** 上游 `parseImportRules`：JSON 数组或单个对象，其余抛「格式不正确」。 */
  parseImportRules(text: string): TxtTocRule[] {
    const parsed = TxtTocRuleImporter.parse(text);
    if (parsed.rules.length === 0) {
      throw new Error('格式不正确');
    }
    return parsed.rules;
  }

  /** 上游 `hasChanged` 只比四个字段（id / serialNumber / example 不算改动）。 */
  hasChanged(newRule: TxtTocRule, oldRule: TxtTocRule): boolean {
    return newRule.name !== oldRule.name ||
      newRule.chapterRule !== oldRule.chapterRule ||
      newRule.volumeRule !== oldRule.volumeRule ||
      newRule.enable !== oldRule.enable;
  }

  /** 上游 `findOldRule` 就是 `return null`：导入预览一律按「新增」处理。 */
  async findOldRule(newRule: TxtTocRule): Promise<TxtTocRule | undefined> {
    return undefined;
  }

  /** 上游 `saveImportedRules()`：只存勾选的，走批量导入（同章节正则合并）。 */
  async saveImportedRules(): Promise<void> {
    const state: BaseImportUiState<TxtTocRule> = this.importStateRef === undefined
      ? importStateIdle<TxtTocRule>() : this.importStateRef();
    if (state.kind !== IMPORT_STATE_SUCCESS) {
      return;
    }
    const rules: TxtTocRule[] = [];
    for (let i = 0; i < state.items.length; i++) {
      if (state.items[i].isSelected) {
        rules.push(state.items[i].data);
      }
    }
    if (rules.length === 0) {
      return;
    }
    await appContainer().txtTocRule.importRules(this.contextProvider(), rules);
  }

  async loadRawData(): Promise<TxtTocRule[]> {
    return appContainer().txtTocRule.getAll();
  }

  /** 上游 `filterData`：按名字不区分大小写过滤，再按 serialNumber 升序。 */
  filterData(data: TxtTocRule[], searchKey: string, groupFilter: string): TxtTocRule[] {
    const key: string = searchKey.trim().toLowerCase();
    const filtered: TxtTocRule[] = key.length === 0
      ? data.slice()
      : data.filter((rule: TxtTocRule): boolean => rule.name.toLowerCase().indexOf(key) >= 0);
    return filtered.sort((left: TxtTocRule, right: TxtTocRule): number =>
      left.serialNumber - right.serialNumber);
  }

  /** 上游 Snackbar 出队：本地统一转成 `ShowMessage` effect，页面用 toast 呈现。 */
  onEvent(event: BaseRuleEvent): void {
    this.effectOut(txtTocRuleEffectShowMessage(event.message, event.actionLabel, event.url));
  }

  /**
   * 上游 `uploadRepository.upload(fileName, file, contentType)`（`BaseRuleViewModel.kt:194-225`）：
   * 本页构造时注入非空 `DirectLinkUploadRepository`（Koin `appModule.kt:481`），所以上传真实生效。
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
  private importStateRef: (() => BaseImportUiState<TxtTocRule>) | undefined = undefined;

  bindImportState(reader: () => BaseImportUiState<TxtTocRule>): void {
    this.importStateRef = reader;
  }
}
