/**
 * 字典规则管理页状态容器。
 *
 * 逐项对齐上游 `ui/dict/rule/DictRuleViewModel.kt`（219 行）+ 基类
 * `base/BaseRuleViewModel.kt`（315 行）：
 *   - 基类负责搜索键、选中集合、搜索态、上传态、导入态与 `localItems`（拖拽临时顺序）；
 *     本类只补上游子类的 24 支 intent 与九个私有动作；
 *   - `EnableSelection` / `DisableSelection` / `DeleteSelection` 都是「按选中集合操作完
 *     立刻清空选中」，与上游一致（上游 `setSelection(emptySet())` 紧跟其后）；
 *   - `SaveSortOrder` 只在 `localItems` 非空时落库，落完清掉临时顺序（上游
 *     `_localItems.value ?: return` + `_localItems.value = null`）；
 *   - `SaveRule` 三分支：新建走插入、改名走换主键、其余走覆盖（上游 `insert` /
 *     `replacePrimaryKey` / `update`）；
 *   - `pasteRule()` 返回 `DictRule | undefined`，剪贴板为空提示「剪贴板没有内容」、
 *     解析失败提示「格式不对」（上游 `DictRuleViewModel.kt:212-218` 用的就是「格式不对」，
 *     与 TXT 目录规则页的「格式不正确」不同，这是上游两处原文的差异，不是笔误）。
 *
 * 两处本地适配，都在代码处注明：
 *   1. **主键类型**。上游 `BaseRuleViewModel<T, E, ID, S>` 的 ID 是 `String`（字典规则主键
 *      就是 `name`），本地基类统一用 `string` 主键，所以 `DictRuleItemUi.id` 直接可用，
 *      不需要像 TXT 目录规则那样再包一层 Row。
 *   2. **导出的文件格式**。上游 `generateJson = GSON.toJson(entities)`（紧凑、不重排）；
 *      本地沿用仓储既有的 `exportRules()`（缩进 2 空格），因为备份链路读的就是这个格式。
 *      这一处与上游的字节差异是有意的，不是漏做。
 */

import { Context } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import { pasteboard } from '@kit.BasicServicesKit';
import {
  DictRuleEffect,
  DictRuleIntent,
  DictRuleItemUi,
  DictRuleUiState,
  dictRuleEffectShowMessage,
  emptyDictRuleUiState
} from '../domain/contract/DictRuleContract';
import {
  BaseImportUiState,
  IMPORT_STATE_SUCCESS,
  ImportItemWrapper,
  InteractionState,
  copyInteractionState,
  importStateIdle
} from '../domain/contract/UiStateBasics';
import { DictRule } from '../model/DictRule';
import { DictRuleRepository } from '../data/repository/DictRuleRepository';
import { DictRuleImporter } from '../data/repository/DictRuleImporter';
import { appContainer } from '../di/AppContainer';
import { AppLog } from '../lib/AppLog';
import { DirectLinkRule, DirectLinkUpload, DirectLinkUploadStore } from '../lib/DirectLinkUpload';
import { BaseRuleEvent, BaseRuleViewModel, RuleEntityAdapter } from './BaseRuleViewModel';
import { Strings } from '../lib/Strings';

/** 可变的界面状态实现，字段与契约接口逐项对应。 */
export class DictRuleUiStateModel implements DictRuleUiState {
  items: DictRuleItemUi[] = [];
  selectedIds: string[] = [];
  searchKey: string = '';
  interaction: InteractionState = { isSearchMode: false, isUploading: false, isLoading: false };

  constructor(state?: DictRuleUiState) {
    if (state !== undefined) {
      this.items = DictRuleUiStateModel.copyItems(state.items);
      this.selectedIds = state.selectedIds.slice();
      this.searchKey = state.searchKey;
      this.interaction = copyInteractionState(state.interaction);
    }
  }

  /** 深拷贝：状态快照不能与调用方共享引用。 */
  clone(): DictRuleUiStateModel {
    return new DictRuleUiStateModel(this);
  }

  /** 逐条复制（ArkTS 不能对象展开，也不能让快照与内部数组同引用）。 */
  static copyItems(items: DictRuleItemUi[]): DictRuleItemUi[] {
    return items.map((item: DictRuleItemUi): DictRuleItemUi => {
      return {
        id: item.id,
        urlRule: item.urlRule,
        showRule: item.showRule,
        isEnabled: item.isEnabled,
        rule: DictRuleUiStateModel.copyRule(item.rule)
      };
    });
  }

  /** 上游 `DictRule` 是 data class，本地手写逐字段拷贝。 */
  static copyRule(rule: DictRule): DictRule {
    return {
      name: rule.name,
      urlRule: rule.urlRule,
      showRule: rule.showRule,
      enabled: rule.enabled,
      sortNumber: rule.sortNumber
    };
  }
}

export class DictRuleViewModel extends BaseRuleViewModel<DictRuleItemUi, DictRule> {

  private state: DictRuleUiStateModel = new DictRuleUiStateModel(emptyDictRuleUiState());
  private stateSink: ((state: DictRuleUiState) => void) | undefined = undefined;
  private effectSink: ((effect: DictRuleEffect) => void) | undefined = undefined;
  /**
   * 导入态单独一条通道。
   * 上游把 `importState` 当独立 StateFlow 喂给 `BatchImportDialog`，不在 `ListUiState` 里；
   * 本地契约的 `DictRuleUiState` 也没有这个字段，所以不能塞进 uiState —— 塞进去就得改契约。
   */
  private importSink: ((state: BaseImportUiState<DictRule>) => void) | undefined = undefined;
  private contextValue: Context | undefined = undefined;
  private initialized: boolean = false;
  /**
   * 首次 `refresh()` 是否已完成。
   *
   * 上游 `initialValue = DictRuleUiState(interaction = InteractionState(isLoading = true))`
   * （`DictRuleViewModel.kt:36-39`），`composeUiState` 里写死 `isLoading = false`（`:127`）。
   * 所以「首帧 loading」是上游真实存在的状态，不是可省的中间态。
   */
  private loadedOnce: boolean = false;
  /** 串行任务链：所有写库按调用顺序执行，避免连点两次开关时并发写同一张表。 */
  private taskChain: Promise<void> = Promise.resolve();

  constructor() {
    super(new DictRuleAdapter((effect: DictRuleEffect) => this.emit(effect),
      () => this.context()));
    // 上游初始状态是 `InteractionState(isLoading = true)`，首次 refresh 完才落 false。
    this.state.interaction = { isSearchMode: false, isUploading: false, isLoading: true };
  }

  bindStateSink(sink: (state: DictRuleUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: DictRuleEffect) => void): void {
    this.effectSink = sink;
  }

  /** 绑定导入态通道；绑定即回推当前值，页面首帧就能判断要不要弹预览面板。 */
  bindImportSink(sink: (state: BaseImportUiState<DictRule>) => void): void {
    this.importSink = sink;
    sink(this.importState());
  }

  currentState(): DictRuleUiState {
    return this.snapshot();
  }

  /** 幂等初始化：首次拉一次全量（对齐上游 `rawDataFlow` 的首帧）。 */
  initialize(context: Context): void {
    this.contextValue = context;
    const adapter: DictRuleAdapter = this.adapter as DictRuleAdapter;
    adapter.bindImportState((): BaseImportUiState<DictRule> => this.importState());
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

  onIntent(intent: DictRuleIntent): void {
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
        this.setSelection(new Set<string>(intent.ids));
        break;
      case 'ToggleSelection':
        this.toggleSelection(intent.textValue);
        break;
      case 'EnableSelection':
        this.enqueueSelection((ids: string[]) => this.repository().setEnabledByIds(this.context(), ids, true));
        break;
      case 'DisableSelection':
        this.enqueueSelection((ids: string[]) => this.repository().setEnabledByIds(this.context(), ids, false));
        break;
      case 'DeleteSelection':
        this.enqueueSelection((ids: string[]) => this.repository().deleteByIds(this.context(), ids));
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
        this.moveItemInList(intent.numberValue, intent.secondNumber);
        break;
      case 'SaveSortOrder':
        this.saveSortOrder();
        break;
      case 'SaveRule':
        this.saveRule(intent.rule, intent.boolValue, intent.textValue);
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
    // 就永远到不了界面 —— 上机表现为「点选择模式毫无反应」。这里统一补一次推送。
    this.publish();
  }

  // ---- 上游子类私有动作 ----

  /** 上游 `selectAll()`：全量 items 的 id 进选中集合。 */
  private selectAll(): void {
    const next: Set<string> = new Set<string>();
    const rows: DictRuleItemUi[] = this.items();
    for (let i = 0; i < rows.length; i++) {
      next.add(rows[i].id);
    }
    this.setSelection(next);
  }

  /** 上游 `invertSelection()`：`items - selectedIds`。 */
  private invertSelection(): void {
    const current: Set<string> = this.selectedIds();
    const next: Set<string> = new Set<string>();
    const rows: DictRuleItemUi[] = this.items();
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
  private enqueueSelection(operation: (ids: string[]) => Promise<DictRule[]>): void {
    const ids: string[] = this.idList();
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
    const local: DictRuleItemUi[] | undefined = this.localItems();
    if (local === undefined) {
      return;
    }
    const rules: DictRule[] = local.map((item: DictRuleItemUi): DictRule =>
      DictRuleUiStateModel.copyRule(item.rule));
    this.clearLocalItems();
    this.enqueue(async (): Promise<void> => {
      await this.repository().moveOrder(this.context(), rules);
      await this.refresh();
    });
  }

  /**
   * 上游 `SaveRule` 三分支：新建 → `insert`；改名 → `replacePrimaryKey`；其余 → `update`。
   *
   * 主键是 `name`，改名等于换主键，必须先按旧名删再插新名（上游 `@Transaction` 做的是同一件事）。
   */
  private saveRule(rule: DictRule | undefined, isNew: boolean, originalName: string): void {
    if (rule === undefined) {
      return;
    }
    this.enqueue(async (): Promise<void> => {
      try {
        if (isNew) {
          await this.repository().upsert(this.context(), rule);
        } else if (originalName.length > 0 && originalName !== rule.name) {
          await this.repository().replacePrimaryKey(this.context(), originalName, rule);
        } else {
          await this.repository().upsert(this.context(), rule);
        }
      } catch (error) {
        this.emit(dictRuleEffectShowMessage(
          error instanceof Error ? error.message : String(error)));
        return;
      }
      await this.refresh();
    });
  }

  /** 上游 `delete(vararg dictRule)`。 */
  private deleteRule(rule: DictRule | undefined): void {
    if (rule === undefined) {
      return;
    }
    this.enqueue(async (): Promise<void> => {
      await this.repository().deleteByIds(this.context(), [rule.name]);
      await this.refresh();
    });
  }

  /** 上游 `update(intent.rule.copy(enabled = enabled))`。 */
  private setRuleEnabled(rule: DictRule | undefined, enabled: boolean): void {
    if (rule === undefined) {
      return;
    }
    this.enqueue(async (): Promise<void> => {
      try {
        await this.repository().setEnabledByIds(this.context(), [rule.name], enabled);
      } catch (error) {
        this.emit(dictRuleEffectShowMessage(
          error instanceof Error ? error.message : String(error)));
        return;
      }
      await this.refresh();
    });
  }

  /** 上游 `copyRule(rule) = context.sendToClip(GSON.toJson(rule))`：原样 JSON，不包装。 */
  private copyRule(rule: DictRule | undefined): void {
    if (rule === undefined) {
      return;
    }
    const text: string = JSON.stringify(rule);
    pasteboard.getSystemPasteboard()
      .setData(pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text))
      .catch((error: Error): void => {
        AppLog.put(`复制字典规则失败：${error.message}`, error);
      });
  }

  /**
   * 上游 `pasteRule()`：读剪贴板 → 解析 → 返回规则（不落库，由调用方填进编辑面板）。
   *
   * 空剪贴板提示「剪贴板没有内容」、解析失败提示「格式不对」，两处文案照上游
   * `DictRuleViewModel.kt:212-218` 原文。
   */
  async pasteRule(): Promise<DictRule | undefined> {
    let text: string = '';
    try {
      const data: pasteboard.PasteData = await pasteboard.getSystemPasteboard().getData();
      text = data.getPrimaryText();
    } catch (error) {
      AppLog.put(`读取剪贴板失败：${error instanceof Error ? error.message : String(error)}`);
      text = '';
    }
    if (text === undefined || text === null || text.trim().length === 0) {
      this.emit(dictRuleEffectShowMessage(Strings.get('clipboard_empty')));
      return undefined;
    }
    try {
      const parsed: DictRule = JSON.parse(text) as DictRule;
      if (parsed === null || parsed === undefined || typeof parsed !== 'object') {
        this.emit(dictRuleEffectShowMessage(Strings.get('wrong_format')));
        return undefined;
      }
      // 与 GSON 反序列化同语义：缺字段用实体默认值补齐。
      return {
        name: typeof parsed.name === 'string' ? parsed.name : '',
        urlRule: typeof parsed.urlRule === 'string' ? parsed.urlRule : '',
        showRule: typeof parsed.showRule === 'string' ? parsed.showRule : '',
        enabled: typeof parsed.enabled === 'boolean' ? parsed.enabled : true,
        sortNumber: typeof parsed.sortNumber === 'number' ? parsed.sortNumber : 0
      };
    } catch (error) {
      AppLog.put(`剪贴板规则解析失败：${error instanceof Error ? error.message : String(error)}`);
      this.emit(dictRuleEffectShowMessage(Strings.get('wrong_format')));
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
      this.emit(dictRuleEffectShowMessage(Strings.get('export_success')));
    });
  }

  // ---- 出状态 ----

  private repository(): DictRuleRepository {
    return appContainer().dictRule;
  }

  private context(): Context {
    if (this.contextValue === undefined) {
      throw new Error('DictRuleViewModel 尚未 initialize');
    }
    return this.contextValue;
  }

  /** 选中集合转数组（契约的 `selectedIds` 是 `string[]`）。 */
  private idList(): string[] {
    const ids: string[] = [];
    this.selectedIds().forEach((value: string): void => {
      ids.push(value);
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
        AppLog.put(`字典规则操作失败：${error.message}`, error);
      });
  }

  private snapshot(): DictRuleUiState {
    this.compose();
    return this.state.clone();
  }

  /** 把基类的取值方法与导入态拼成契约要求的 UiState（上游 `composeUiState`）。 */
  private compose(): void {
    this.state.items = DictRuleUiStateModel.copyItems(this.items());
    this.state.selectedIds = this.idList();
    this.state.searchKey = this.searchKey();
    const importing: boolean = this.importState().kind === 'Loading';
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

  private emit(effect: DictRuleEffect): void {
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
    const current: BaseImportUiState<DictRule> = this.importState();
    const snapshot: BaseImportUiState<DictRule> = {
      kind: current.kind,
      msg: current.msg,
      source: current.source,
      items: current.items.map((item: ImportItemWrapper<DictRule>): ImportItemWrapper<DictRule> => {
        const copy: ImportItemWrapper<DictRule> = {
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
 * 基类钩子实现。上游这九个 override 直接写在 ViewModel 里；本地因为钩子需要回调容器
 * 发 effect，抽成独立类，行为逐条照上游。
 */
class DictRuleAdapter implements RuleEntityAdapter<DictRuleItemUi, DictRule> {

  private effectOut: (effect: DictRuleEffect) => void;
  private contextProvider: () => Context;

  constructor(effectOut: (effect: DictRuleEffect) => void, contextProvider: () => Context) {
    this.effectOut = effectOut;
    this.contextProvider = contextProvider;
  }

  /** 上游 `DictRule.toUiItem() = DictRuleItemUi(name, urlRule, showRule, enabled, this)`。 */
  toUiItem(entity: DictRule): DictRuleItemUi {
    return {
      id: entity.name,
      urlRule: entity.urlRule,
      showRule: entity.showRule,
      isEnabled: entity.enabled,
      rule: DictRuleUiStateModel.copyRule(entity)
    };
  }

  /** 上游 `ruleItemToEntity(item) = item.rule`。 */
  ruleItemToEntity(item: DictRuleItemUi): DictRule {
    return DictRuleUiStateModel.copyRule(item.rule);
  }

  /** 上游 `generateJson = GSON.toJson(entities)`；本地走仓储的 `exportRules`（见文件头第 2 条）。 */
  async generateJson(entities: DictRule[]): Promise<string> {
    return appContainer().dictRule.exportRules(entities);
  }

  /** 上游 `parseImportRules`：JSON 数组或单个对象，其余抛「格式不正确」。 */
  parseImportRules(text: string): DictRule[] {
    const parsed = DictRuleImporter.parse(text);
    if (parsed.rules.length === 0) {
      throw new Error('格式不正确');
    }
    return parsed.rules;
  }

  /** 上游 `hasChanged` 只比四个字段（sortNumber 不算改动）。 */
  hasChanged(newRule: DictRule, oldRule: DictRule): boolean {
    return newRule.name !== oldRule.name ||
      newRule.urlRule !== oldRule.urlRule ||
      newRule.showRule !== oldRule.showRule ||
      newRule.enabled !== oldRule.enabled;
  }

  /** 上游 `findOldRule(newRule) = repository.findById(newRule.name)`。 */
  async findOldRule(newRule: DictRule): Promise<DictRule | undefined> {
    return appContainer().dictRule.findById(this.contextProvider(), newRule.name);
  }

  /** 上游 `saveImportedRules()`：只存勾选的，走合并导入（同主键覆盖）。 */
  async saveImportedRules(): Promise<void> {
    const state: BaseImportUiState<DictRule> = this.importStateRef === undefined
      ? importStateIdle<DictRule>() : this.importStateRef();
    if (state.kind !== IMPORT_STATE_SUCCESS) {
      return;
    }
    const rules: DictRule[] = [];
    for (let i = 0; i < state.items.length; i++) {
      if (state.items[i].isSelected) {
        rules.push(state.items[i].data);
      }
    }
    if (rules.length === 0) {
      return;
    }
    await appContainer().dictRule.importRules(this.contextProvider(), rules);
  }

  async loadRawData(): Promise<DictRule[]> {
    // 仓储的 `getAll()` 只读内存缓存，必须先 load 一次才有内容。这里自包含地加载，
    // 不依赖启动期预热（对齐上游 `rawDataFlow = repository.flowAll()` 首次订阅即读库）。
    await appContainer().dictRule.load(this.contextProvider());
    return appContainer().dictRule.getAll();
  }

  /**
   * 上游 `filterData`：`key = groupFilter.ifEmpty { searchKey }`，
   * 按名字不区分大小写过滤，再按 `sortNumber` 升序。
   */
  filterData(data: DictRule[], searchKey: string, groupFilter: string): DictRule[] {
    const raw: string = groupFilter.length > 0 ? groupFilter : searchKey;
    const key: string = raw.trim().toLowerCase();
    const filtered: DictRule[] = key.length === 0
      ? data.slice()
      : data.filter((rule: DictRule): boolean => rule.name.toLowerCase().indexOf(key) >= 0);
    return filtered.sort((left: DictRule, right: DictRule): number =>
      left.sortNumber - right.sortNumber);
  }

  /**
   * 上游 Snackbar 出队：本地统一转成 `ShowMessage` effect，页面用 toast 呈现。
   *
   * `actionLabel` / `url` 原样带下去 —— 上传成功那一条要右侧多一个「复制链接」动作
   * （`BaseRuleViewModel.kt:208-220`）。
   */
  onEvent(event: BaseRuleEvent): void {
    this.effectOut(dictRuleEffectShowMessage(event.message, event.actionLabel, event.url));
  }

  /**
   * 上游 `uploadRepository.upload(fileName, file, contentType)`（`BaseRuleViewModel.kt:194-225`）。
   * 本地上传通道是 `DirectLinkUpload`（与批9-E 的标签规则页同一套），未配置上传地址时返回空串，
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
  private importStateRef: (() => BaseImportUiState<DictRule>) | undefined = undefined;

  bindImportState(reader: () => BaseImportUiState<DictRule>): void {
    this.importStateRef = reader;
  }
}
