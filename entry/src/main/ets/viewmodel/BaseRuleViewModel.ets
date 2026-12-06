/**
 * 规则列表页状态容器基类，对应上游 `base/BaseRuleViewModel.kt`（315 行）。
 *
 * 上游用泛型抽象了书源、订阅源、替换规则、字典规则、TXT 目录规则等**所有**「可搜索 +
 * 可多选 + 可导入导出」的列表页。ArkTS 的泛型不能约束到「有 toUiItem 扩展」这种程度，
 * 也没有 `Flow.combine`，所以本地换一种表达：
 *
 * - 泛型参数 `T` 是 UI 项（实现 `SelectableItem`），`E` 是实体（数据层对象）
 * - 子类实现 `toUiItem` / `generateJson` / `parseImportRules` / `hasChanged` /
 *   `findOldRule` / `saveImportedRules` / `ruleItemToEntity` 七个钩子
 * - 基类管搜索键、分组过滤、选中集合、搜索态、上传态、导入态六个可变字段，
 *   以及 `uiState()` 的合成
 *
 * 与上游一致的行为（逐条对齐，改之前先看上游）：
 * - `setSearchKey` / `setGroupFilter` 都会清 `localItems`（上游 `_localItems.value = null`），
 *   否则拖拽排序的临时顺序会在搜索后残留
 * - `setSearchMode(false)` 顺带清搜索键
 * - `moveItemInList` 只动 `localItems`，不落库；落库由子类在拖拽结束时调 `saveImportedRules`
 * - `importSource` 先 `Loading`，失败 `Error`，成功时逐条比对算出 `New`/`Update`/`Existing`，
 *   且 `Existing` 默认不勾选
 * - `uploadSelectedRules` 在没配 `UploadRepository` 时直接返回（上游 `uploadRepository ?: return`）
 *
 * 差异说明：上游 `filterData(data, key)` 已 `@Deprecated`，本地不保留废弃重载，只留三参版本。
 */

import { AppLog } from '../lib/AppLog';
import { BaseViewModel } from './BaseViewModel';
import {
  BaseImportUiState, ImportItemWrapper, ImportStatus, SelectableItem,
  importStateIdle, importStateLoading, importStateError, importStateSuccess,
  importItemWrapperOf
} from '../domain/contract/UiStateBasics';

/** 上游 `BaseRuleEvent`：目前只有 `ShowSnackbar` 一支。 */
export enum BaseRuleEventKind {
  SHOW_SNACKBAR = 'ShowSnackbar'
}

export interface BaseRuleEvent {
  kind: BaseRuleEventKind;
  message: string;
  /** 仅 `ShowSnackbar`：右侧动作文案（如「复制链接」）。 */
  actionLabel: string;
  /** 仅 `ShowSnackbar`：动作要复制的链接（上传成功时用）。 */
  url: string;
}

/** 上游 `BaseRuleEvent.ShowSnackbar(message, actionLabel, url)`。 */
export function baseRuleEventSnackbar(message: string, actionLabel: string = '',
  url: string = ''): BaseRuleEvent {
  return { kind: BaseRuleEventKind.SHOW_SNACKBAR, message: message, actionLabel: actionLabel, url: url };
}

/** 子类需要提供的「列表项 → 实体」与持久化钩子。 */
export interface RuleEntityAdapter<T, E> {
  toUiItem(entity: E): T;
  ruleItemToEntity(item: T): E;
  generateJson(entities: E[]): Promise<string>;
  parseImportRules(text: string): E[];
  hasChanged(newRule: E, oldRule: E): boolean;
  findOldRule(newRule: E): Promise<E | undefined>;
  saveImportedRules(): Promise<void>;
  /** 从数据层取全量实体；子类返回 Promise 以兼容数据库读取。 */
  loadRawData(): Promise<E[]>;
  /** 搜索 + 分组过滤；上游 `filterData(data, searchKey, groupFilter)`。 */
  filterData(data: E[], searchKey: string, groupFilter: string): E[];
  /** 事件出队；页面在 `aboutToAppear` 里绑定。 */
  onEvent(event: BaseRuleEvent): void;
  /** 上传实现；未配置时返回空串表示不支持（上游 `uploadRepository` 可空）。 */
  uploadRules(json: string): Promise<string>;
}

/**
 * 上游 `BaseRuleViewModel<T, Entity, ID, S>` 的本地等价物。
 *
 * 上游的 `S`（具体 UiState 类型）在 ArkTS 里用「子类自己合成」表达：
 * 基类只提供 `items()` / `selectedIds()` 等取值方法，子类把它们拼进自己的 UiState。
 */
export abstract class BaseRuleViewModel<T extends SelectableItem<string>, E>
  extends BaseViewModel {

  protected adapter: RuleEntityAdapter<T, E>;

  /** 上游 `_searchKey`。 */
  private searchKeyValue: string = '';
  /** 上游 `_groupFilter`。 */
  private groupFilterValue: string = '';
  /** 上游 `_selectedIds`（上游是 `Set<ID>`，本地主键统一为 string）。 */
  private selectedIdsValue: Set<string> = new Set<string>();
  /** 上游 `_isSearchMode`。 */
  private searchModeValue: boolean = false;
  /** 上游 `_isUploading`。 */
  private uploadingValue: boolean = false;
  /** 上游 `_localItems`：拖拽排序的临时顺序，`undefined` = 用数据源顺序。 */
  private localItemsValue: T[] | undefined = undefined;
  /** 上游 `_importState`。 */
  private importStateValue: BaseImportUiState<E> = importStateIdle<E>();
  /** 数据源缓存，`refresh()` 后重取。 */
  private rawDataValue: E[] = [];

  constructor(adapter: RuleEntityAdapter<T, E>) {
    super();
    this.adapter = adapter;
  }

  // ---- 上游 `uiState` 的合成原料，子类拼进自己的 UiState ----

  /** 上游 `itemsFlow`：有本地顺序且无过滤时用本地顺序，否则过滤后转换。 */
  items(): T[] {
    const local = this.localItemsValue;
    if (local !== undefined && this.searchKeyValue.length === 0
      && this.groupFilterValue.length === 0) {
      return local;
    }
    const filtered: E[] = this.adapter.filterData(this.rawDataValue,
      this.searchKeyValue, this.groupFilterValue);
    const items: T[] = [];
    for (let i = 0; i < filtered.length; i++) {
      items.push(this.adapter.toUiItem(filtered[i]));
    }
    return items;
  }

  selectedIds(): Set<string> {
    return this.selectedIdsValue;
  }

  isSearchMode(): boolean {
    return this.searchModeValue;
  }

  isUploading(): boolean {
    return this.uploadingValue;
  }

  importState(): BaseImportUiState<E> {
    return this.importStateValue;
  }

  searchKey(): string {
    return this.searchKeyValue;
  }

  groupFilter(): string {
    return this.groupFilterValue;
  }

  /**
   * 上游 `_localItems.value`：拖拽产生的临时顺序，`undefined` 表示没有待落库的改动。
   *
   * 子类在拖拽结束时用它落库（上游 `saveSortOrder()` 里 `_localItems.value ?: return`），
   * 落完要调 [clearLocalItems] 把临时顺序清掉，否则下次搜索/过滤前会一直用旧顺序。
   */
  localItems(): T[] | undefined {
    return this.localItemsValue;
  }

  /** 上游 `_localItems.value = null`。 */
  clearLocalItems(): void {
    this.localItemsValue = undefined;
  }

  /** 从数据层重取原始数据（页面 `aboutToAppear` 或刷新时调）。 */
  async refresh(): Promise<void> {
    const data: E[] = await this.adapter.loadRawData();
    this.rawDataValue = data;
  }

  // ---- 上游同名方法，行为逐条对齐 ----

  /** 上游 `moveItemInList(from, to)`：越界直接返回，只改本地顺序。 */
  moveItemInList(from: number, to: number): void {
    const current: T[] = this.items().slice();
    if (from < 0 || from >= current.length || to < 0 || to >= current.length) {
      return;
    }
    const item: T = current[from];
    current.splice(from, 1);
    current.splice(to, 0, item);
    this.localItemsValue = current;
  }

  /** 上游 `setSearchKey(key)`：先清本地顺序再写搜索键。 */
  setSearchKey(key: string | undefined): void {
    this.localItemsValue = undefined;
    this.searchKeyValue = key === undefined ? '' : key;
  }

  /** 上游 `setGroupFilter(filter)`。 */
  setGroupFilter(filter: string | undefined): void {
    this.localItemsValue = undefined;
    this.groupFilterValue = filter === undefined ? '' : filter;
  }

  /** 上游 `setSearchMode(active)`：关闭时顺带清搜索键。 */
  setSearchMode(active: boolean): void {
    this.searchModeValue = active;
    if (!active) {
      this.setSearchKey('');
    }
  }

  /** 上游 `toggleSelection(id)`。 */
  toggleSelection(id: string): void {
    const next: Set<string> = new Set<string>(this.selectedIdsValue);
    if (next.has(id)) {
      next.delete(id);
    } else {
      next.add(id);
    }
    this.selectedIdsValue = next;
  }

  /** 上游 `setSelection(ids)`。 */
  setSelection(ids: Set<string>): void {
    this.selectedIdsValue = new Set<string>(ids);
  }

  /**
   * 上游 `exportToUri(uri, rules, selectedIds)`：只导出选中项。
   *
   * 上游把 JSON 直接写进 `uri` 的流；本地由页面负责写文件（`fileIo` 要 Context），
   * 所以这里只产出字符串，写盘交给调用方。没选中项时提示「没有选中的规则可导出」。
   */
  async exportJson(rules: T[]): Promise<string> {
    const entities: E[] = [];
    for (let i = 0; i < rules.length; i++) {
      if (this.selectedIdsValue.has(rules[i].id)) {
        entities.push(this.adapter.ruleItemToEntity(rules[i]));
      }
    }
    if (entities.length === 0) {
      this.adapter.onEvent(baseRuleEventSnackbar('没有选中的规则可导出'));
      return '';
    }
    try {
      return await this.adapter.generateJson(entities);
    } catch (error) {
      this.adapter.onEvent(baseRuleEventSnackbar(
        `导出失败: ${error instanceof Error ? error.message : String(error)}`));
      return '';
    }
  }

  /**
   * 上游 `uploadSelectedRules(selectedIds, rules)`：未配置上传时静默返回。
   *
   * 上传成功发带 `actionLabel = '复制链接'` 的 Snackbar，失败发纯消息。
   */
  async uploadSelectedRules(rules: T[]): Promise<void> {
    if (this.selectedIdsValue.size === 0) {
      return;
    }
    this.uploadingValue = true;
    try {
      const entities: E[] = [];
      for (let i = 0; i < rules.length; i++) {
        if (this.selectedIdsValue.has(rules[i].id)) {
          entities.push(this.adapter.ruleItemToEntity(rules[i]));
        }
      }
      const json: string = await this.adapter.generateJson(entities);
      const url: string = await this.adapter.uploadRules(json);
      if (url.length === 0) {
        return;
      }
      this.adapter.onEvent(baseRuleEventSnackbar(`上传成功: ${url}`, '复制链接', url));
    } catch (error) {
      this.adapter.onEvent(baseRuleEventSnackbar(
        `上传失败: ${error instanceof Error ? error.message : String(error)}`));
    } finally {
      this.uploadingValue = false;
    }
  }

  /**
   * 上游 `importSource(text)`：文本可以是 JSON、URL 或本地 URI。
   *
   * URL / URI 的解析由子类在 `parseImportRules` 之前完成（本地要 Context 读文件），
   * 这里只负责状态流转与逐条比对。
   */
  async importSource(resolvedText: string): Promise<void> {
    this.importStateValue = importStateLoading<E>();
    try {
      const rules: E[] = this.adapter.parseImportRules(resolvedText);
      const wrappers: ImportItemWrapper<E>[] = [];
      for (let i = 0; i < rules.length; i++) {
        const newRule: E = rules[i];
        const oldRule: E | undefined = await this.adapter.findOldRule(newRule);
        let status: ImportStatus = ImportStatus.New;
        if (oldRule !== undefined) {
          status = this.adapter.hasChanged(newRule, oldRule)
            ? ImportStatus.Update : ImportStatus.Existing;
        }
        const wrapper: ImportItemWrapper<E> = importItemWrapperOf<E>(newRule);
        wrapper.oldData = oldRule;
        wrapper.status = status;
        // 上游 `isSelected = status != ImportStatus.Existing`：库里已有的默认不勾。
        wrapper.isSelected = status !== ImportStatus.Existing;
        wrappers.push(wrapper);
      }
      this.importStateValue = importStateSuccess<E>(resolvedText, wrappers);
    } catch (error) {
      AppLog.put(`导入解析失败: ${error instanceof Error ? error.message : String(error)}`,
        error instanceof Error ? error : undefined);
      this.importStateValue = importStateError<E>(
        error instanceof Error ? error.message : 'Unknown Error');
    }
  }

  /** 上游 `cancelImport()`。 */
  cancelImport(): void {
    this.importStateValue = importStateIdle<E>();
  }

  /** 上游 `toggleImportSelection(index)`：越界静默返回（上游 `?: return`）。 */
  toggleImportSelection(index: number): void {
    if (this.importStateValue.kind !== 'Success') {
      return;
    }
    const items: ImportItemWrapper<E>[] = this.importStateValue.items.slice();
    if (index < 0 || index >= items.length) {
      return;
    }
    const item: ImportItemWrapper<E> = items[index];
    item.isSelected = !item.isSelected;
    this.importStateValue.items = items;
  }

  /** 上游 `toggleImportAll(isSelected)`。 */
  toggleImportAll(isSelected: boolean): void {
    if (this.importStateValue.kind !== 'Success') {
      return;
    }
    const items: ImportItemWrapper<E>[] = this.importStateValue.items;
    for (let i = 0; i < items.length; i++) {
      items[i].isSelected = isSelected;
    }
  }

  /** 上游 `updateImportItem(index, data)`：越界静默返回，成功时 `version + 1`。 */
  updateImportItem(index: number, data: E): void {
    if (this.importStateValue.kind !== 'Success') {
      return;
    }
    const items: ImportItemWrapper<E>[] = this.importStateValue.items.slice();
    if (index < 0 || index >= items.length) {
      return;
    }
    items[index].data = data;
    this.importStateValue.items = items;
    this.importStateValue.version = this.importStateValue.version + 1;
  }

  /** 子类在导入确认时调用（上游 `saveImportedRules()` 是抽象方法，由子类实现落库）。 */
  async confirmImport(): Promise<void> {
    await this.adapter.saveImportedRules();
    this.importStateValue = importStateIdle<E>();
  }
}
