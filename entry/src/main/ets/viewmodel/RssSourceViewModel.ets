/**
 * RSS 订阅源管理页状态容器。
 *
 * 逐项对齐上游 `ui/rss/source/manage/RssSourceViewModel.kt`（422 行）+ 基类
 * `base/BaseRuleViewModel.kt`（315 行）：
 *   - 基类负责搜索键、选中集合、搜索态、上传态、导入态与 `localItems`（拖拽临时顺序）；
 *     本类只补上游子类的 27 支 intent 与各自的私有动作；
 *   - 与 `TxtTocRuleViewModel` 的区别：订阅源主键 `sourceUrl` 本身就是字符串，不需要
 *     包装行，直接把 `RssSourceItemUi` 交给基类；
 *   - 上游 `uiState` 用 `combine(super.uiState, _groupFilterName, groupsFlow)` 合成，
 *     本地没有 Flow，改成「每次状态变化都重新取一次分组列表」；
 *   - `EnableSelection` / `DisableSelection` / `AddSelectionToGroup` /
 *     `RemoveSelectionFromGroup` **不清空选中**（上游这四个方法只调仓储，不动
 *     `_selectedIds`），只有 `DeleteSelection` 会 `_selectedIds.update { it - ids }`；
 *   - `saveImportedRules` 只落选中的那些，落完把 `importState` 置 Idle；
 *   - `checkSelectedInterval` 取选中项下标的最小与最大，把 `subList(min, max+1)` 全选。
 *
 * 本地适配（都在代码处注明）：
 *   1. `Export(uri, ...)` 的 `uri` 是路径字符串——`fileIo` 用路径 + fd，不引入 `Uri`；
 *      上游直接写 `uri` 的流，本地同样由容器写盘（`fileIo` 只要路径，不需要额外能力）。
 *   2. `ImportDefault`：上游从 `assets/defaultData/rssSources.json` 读内置订阅源，本地
 *      那份文件实测就是 `[]`（4 字节），所以本方法只做「删掉带 default 标记的行」，
 *      与上游 `importDefaultRssSources()` 的第一步等价；空数组落库等价于什么都不加。
 *   3. 上传通道：上游 `RssSourceViewModel.kt:108-114` 构造注入非空
 *      `DirectLinkUploadRepository`（Koin `appModule.kt:481`），上传真实生效；本地走同一套
 *      `DirectLinkUpload`，未配置上传地址时返回空串、基类静默返回（等价上游未配置时）。
 */

import { Context } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import {
  RssSourceEffect,
  RssSourceIntent,
  RssSourceIntentKind,
  RssSourceItemUi,
  RssSourceUiState,
  emptyRssSourceUiState,
  rssSourceEffectShowSnackbar,
  rssSourceItemUi
} from '../domain/contract/RssSourceContract';
import {
  BaseImportUiState,
  IMPORT_STATE_SUCCESS,
  ImportItemWrapper,
  InteractionState,
  copyInteractionState
} from '../domain/contract/UiStateBasics';
import { RssSource } from '../model/RssSource';
import { RssSourceRepository } from '../data/repository/RssSourceRepository';
import { RssSourceImporter } from '../data/repository/RssSourceImporter';
import { RssSourceDao } from '../data/dao/RssSourceDao';
import { appContainer } from '../di/AppContainer';
import { AppLog } from '../lib/AppLog';
import { DirectLinkRule, DirectLinkUpload, DirectLinkUploadStore } from '../lib/DirectLinkUpload';
import { BaseRuleEvent, BaseRuleViewModel, RuleEntityAdapter } from './BaseRuleViewModel';
import { Strings } from '../lib/Strings';

/** 上游 `filterData` 里「未分组」的判定串（`R.string.no_group` 的原文）。 */
const NO_GROUP_LABEL: string = '未分组';

/** 上游 `AppPattern.splitGroupRegex = /[,;，；]/`。 */
const SPLIT_GROUP_REGEX: RegExp = /[,;，；]/;

/**
 * 上游 `RssSource.equal(source)` 里的 `equal(a: String?, b: String?)`：
 * 两个都空（`null`/`undefined`/空串）视为相等。
 */
function sameText(left: string | null | undefined, right: string | null | undefined): boolean {
  const a = left === undefined || left === null ? '' : left;
  const b = right === undefined || right === null ? '' : right;
  return a === b;
}

/**
 * 上游 `RssSource.equal(source)` 的逐字段比较，40 个字段一个不少。
 *
 * 上游没比的字段（`ruleImage` / `contentWhitelist` / `contentBlacklist` /
 * `shouldOverrideUrlLoading` / `redirectPolicy` / `lastUpdateTime` / `customOrder` /
 * `jsLib`）这里也不比，保持同一口径。
 */
function rssSourceEqual(left: RssSource, right: RssSource): boolean {
  return sameText(left.sourceUrl, right.sourceUrl)
    && sameText(left.sourceName, right.sourceName)
    && sameText(left.sourceIcon, right.sourceIcon)
    && left.enabled === right.enabled
    && sameText(left.sourceGroup, right.sourceGroup)
    && (left.enabledCookieJar === true) === (right.enabledCookieJar === true)
    && sameText(left.sourceComment, right.sourceComment)
    && sameText(left.concurrentRate, right.concurrentRate)
    && sameText(left.header, right.header)
    && sameText(left.loginUrl, right.loginUrl)
    && sameText(left.loginUi, right.loginUi)
    && sameText(left.loginCheckJs, right.loginCheckJs)
    && sameText(left.coverDecodeJs, right.coverDecodeJs)
    && sameText(left.sortUrl, right.sortUrl)
    && left.singleUrl === right.singleUrl
    && left.articleStyle === right.articleStyle
    && sameText(left.ruleArticles, right.ruleArticles)
    && sameText(left.ruleNextPage, right.ruleNextPage)
    && sameText(left.ruleTitle, right.ruleTitle)
    && sameText(left.rulePubDate, right.rulePubDate)
    && sameText(left.ruleDescription, right.ruleDescription)
    && sameText(left.ruleLink, right.ruleLink)
    && sameText(left.ruleContent, right.ruleContent)
    && left.enableJs === right.enableJs
    && left.loadWithBaseUrl === right.loadWithBaseUrl
    && sameText(left.variableComment, right.variableComment)
    && sameText(left.style, right.style)
    && sameText(left.injectJs, right.injectJs)
    && sameText(left.preloadJs, right.preloadJs)
    && sameText(left.startHtml, right.startHtml)
    && sameText(left.startStyle, right.startStyle)
    && sameText(left.startJs, right.startJs)
    && left.showWebLog === right.showWebLog
    && left.type === right.type
    && left.preload === right.preload
    && left.cacheFirst === right.cacheFirst
    && sameText(left.searchUrl, right.searchUrl);
}

export class RssSourceViewModel extends BaseRuleViewModel<RssSourceItemUi, RssSource> {

  private state: RssSourceUiState = emptyRssSourceUiState();
  private stateSink: ((state: RssSourceUiState) => void) | undefined = undefined;
  private effectSink: ((effect: RssSourceEffect) => void) | undefined = undefined;
  private contextValue: Context | undefined = undefined;
  private initialized: boolean = false;
  /** 上游 `_groupFilterName`：分组过滤的显示名（与基类存的过滤码不是一回事）。 */
  private groupFilterNameValue: string | undefined = undefined;
  /** 上游 `groupsFlow`：全部分组名。 */
  private groupsValue: string[] = [];
  /** 串行任务链：上游每次 `viewModelScope.launch(IO)` 之间靠 Room 事务串起来，本地显式排队。 */
  private taskChain: Promise<void> = Promise.resolve();

  constructor() {
    super(new RssSourceAdapter());
    // `super()` 的参数里不能用 `this`，所以适配器的三个回调在这里注入。
    const adapter = this.adapter as RssSourceAdapter;
    adapter.eventOut = (event: BaseRuleEvent): void => {
      this.emit(rssSourceEffectShowSnackbar(event.message, event.actionLabel, event.url));
    };
    adapter.contextProvider = (): Context | undefined => this.contextValue;
    adapter.repositoryProvider = (): RssSourceRepository => appContainer().rssSource;
    adapter.importStateProvider = (): BaseImportUiState<RssSource> => this.importState();
  }

  private repository(): RssSourceRepository {
    return appContainer().rssSource;
  }

  // ---- 页面绑定 ----

  bindStateSink(sink: (state: RssSourceUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: RssSourceEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): RssSourceUiState {
    return this.snapshot();
  }

  async initialize(context: Context): Promise<void> {
    this.contextValue = context;
    if (this.initialized) {
      return;
    }
    this.initialized = true;
    await this.reload();
  }

  /** 重读全表 + 分组列表，然后重建状态。 */
  async reload(): Promise<void> {
    await this.execute<void>(async (): Promise<void> => {
      const context = this.contextValue;
      if (context === undefined) {
        return;
      }
      await super.refresh();
      this.groupsValue = await this.repository().groups(context);
      this.rebuild();
    });
  }

  override dispose(): void {
    this.stateSink = undefined;
    this.effectSink = undefined;
    this.contextValue = undefined;
    super.dispose();
  }

  // ---- 上游 `onIntent` 27 支 ----

  onIntent(intent: RssSourceIntent): void {
    switch (intent.kind) {
      case RssSourceIntentKind.SET_SEARCH_MODE:
        this.setSearchMode(intent.boolValue);
        this.rebuild();
        break;
      case RssSourceIntentKind.SET_SEARCH_QUERY:
        this.setSearchKey(intent.textValue);
        this.rebuild();
        break;
      case RssSourceIntentKind.SET_SELECTION:
        this.setSelection(intent.ids);
        this.rebuild();
        break;
      case RssSourceIntentKind.TOGGLE_SELECTION:
        this.toggleSelection(intent.textValue);
        this.rebuild();
        break;
      case RssSourceIntentKind.SET_GROUP_FILTER:
        this.applyGroupFilter(intent.textValue);
        break;
      case RssSourceIntentKind.MOVE_ITEM:
        this.moveItemInList(intent.from, intent.to);
        this.rebuild();
        break;
      case RssSourceIntentKind.IMPORT:
        this.enqueue(async (): Promise<void> => {
          await this.importSource(intent.textValue);
          this.rebuild();
        });
        break;
      case RssSourceIntentKind.EXPORT:
        this.enqueue(async (): Promise<void> => {
          await this.exportTo(intent.textValue, intent.items, intent.ids);
        });
        break;
      case RssSourceIntentKind.UPLOAD:
        this.enqueue(async (): Promise<void> => {
          await this.uploadSelected(intent.ids, intent.items);
        });
        break;
      case RssSourceIntentKind.TOGGLE_IMPORT_ITEM:
        this.toggleImportSelection(intent.index);
        this.rebuild();
        break;
      case RssSourceIntentKind.TOGGLE_IMPORT_ALL:
        this.toggleImportAll(intent.boolValue);
        this.rebuild();
        break;
      case RssSourceIntentKind.UPDATE_IMPORT_ITEM:
        if (intent.source !== undefined) {
          this.updateImportItem(intent.index, intent.source);
          this.rebuild();
        }
        break;
      case RssSourceIntentKind.DELETE:
        if (intent.source !== undefined) {
          const target: RssSource = intent.source;
          this.enqueue(async (): Promise<void> => {
            await this.deleteSources([target]);
          });
        }
        break;
      case RssSourceIntentKind.DELETE_SELECTION:
        this.enqueue(async (): Promise<void> => {
          await this.deleteByIds(intent.ids);
        });
        break;
      case RssSourceIntentKind.UPDATE:
        if (intent.source !== undefined) {
          const target: RssSource = intent.source;
          this.enqueue(async (): Promise<void> => {
            await this.updateSources([target]);
          });
        }
        break;
      case RssSourceIntentKind.ENABLE_SELECTION:
        this.enqueue(async (): Promise<void> => {
          await this.setEnabled(intent.ids, true);
        });
        break;
      case RssSourceIntentKind.DISABLE_SELECTION:
        this.enqueue(async (): Promise<void> => {
          await this.setEnabled(intent.ids, false);
        });
        break;
      case RssSourceIntentKind.ADD_SELECTION_TO_GROUP:
        this.enqueue(async (): Promise<void> => {
          await this.addGroup(intent.ids, intent.textValue);
        });
        break;
      case RssSourceIntentKind.REMOVE_SELECTION_FROM_GROUP:
        this.enqueue(async (): Promise<void> => {
          await this.removeGroup(intent.ids, intent.textValue);
        });
        break;
      case RssSourceIntentKind.UPDATE_GROUP:
        this.enqueue(async (): Promise<void> => {
          await this.renameGroup(intent.textValue, intent.textValue2);
        });
        break;
      case RssSourceIntentKind.DELETE_GROUP:
        this.enqueue(async (): Promise<void> => {
          await this.deleteGroup(intent.textValue);
        });
        break;
      case RssSourceIntentKind.DELETE_GROUPS:
        this.enqueue(async (): Promise<void> => {
          await this.deleteGroups(intent.groups);
        });
        break;
      case RssSourceIntentKind.CHECK_SELECTED_INTERVAL:
        this.applySelectedInterval(intent.ids, intent.items);
        break;
      case RssSourceIntentKind.CANCEL_IMPORT:
        this.cancelImport();
        this.rebuild();
        break;
      case RssSourceIntentKind.SAVE_IMPORTED_RULES:
        this.enqueue(async (): Promise<void> => {
          await this.confirmImport();
          await this.reload();
        });
        break;
      case RssSourceIntentKind.SAVE_SORT_ORDER:
        this.enqueue(async (): Promise<void> => {
          await this.saveSortOrder();
        });
        break;
      case RssSourceIntentKind.IMPORT_DEFAULT:
        this.enqueue(async (): Promise<void> => {
          await this.importDefault();
        });
        break;
      default:
        break;
    }
  }

  // ---- 上游私有动作 ----

  /**
   * 上游 `setGroupFilter(filter)` 的覆写：基类只存过滤码，这里再翻译成显示名。
   *
   * `@enabled` → 「已启用」、`@disabled` → 「已禁用」、`@login` → 「需登录」、
   * `@noGroup` → 「未分组」、`group:xxx` → `xxx`、其余原样。
   */
  private applyGroupFilter(filter: string): void {
    super.setGroupFilter(filter);
    if (filter.length === 0) {
      this.groupFilterNameValue = undefined;
    } else if (filter === '@enabled') {
      this.groupFilterNameValue = '已启用';
    } else if (filter === '@disabled') {
      this.groupFilterNameValue = Strings.get('disabled');
    } else if (filter === '@login') {
      this.groupFilterNameValue = '需登录';
    } else if (filter === '@noGroup') {
      this.groupFilterNameValue = '未分组';
    } else if (filter.startsWith('group:')) {
      this.groupFilterNameValue = filter.substring('group:'.length);
    } else {
      this.groupFilterNameValue = filter;
    }
    this.rebuild();
  }

  /**
   * 上游 `del(vararg rssSource)` → `repository.deleteSources(...)`：
   * 仓储内部逐条删源 + 删该源的文章 + 删该源的缓存变量（对齐上游
   * `SourceHelp.deleteRssSources`），所以这里只管刷新。
   */
  private async deleteSources(sources: RssSource[]): Promise<void> {
    const context = this.contextValue;
    if (context === undefined) {
      return;
    }
    try {
      await this.repository().deleteSources(context, sources);
      await this.reload();
    } catch (error) {
      this.emitError('删除订阅源失败', error);
    }
  }

  /** 上游 `delSelectionByIds(ids)`：删完把选中的这批从选中集合里减掉。 */
  private async deleteByIds(ids: Set<string>): Promise<void> {
    const context = this.contextValue;
    if (context === undefined || ids.size === 0) {
      return;
    }
    try {
      await this.repository().deleteByIds(context, ids);
      const next: Set<string> = new Set<string>();
      this.selectedIds().forEach((id: string) => {
        if (!ids.has(id)) {
          next.add(id);
        }
      });
      this.setSelection(next);
      await this.reload();
    } catch (error) {
      this.emitError('删除订阅源失败', error);
    }
  }

  private async updateSources(sources: RssSource[]): Promise<void> {
    const context = this.contextValue;
    if (context === undefined) {
      return;
    }
    try {
      await this.repository().updateSources(context, sources);
      await this.reload();
    } catch (error) {
      this.emitError('更新订阅源失败', error);
    }
  }

  private async setEnabled(ids: Set<string>, enabled: boolean): Promise<void> {
    const context = this.contextValue;
    if (context === undefined) {
      return;
    }
    try {
      await this.repository().setEnabled(context, ids, enabled);
      await this.reload();
    } catch (error) {
      this.emitError('更新订阅源状态失败', error);
    }
  }

  private async addGroup(ids: Set<string>, group: string): Promise<void> {
    const context = this.contextValue;
    if (context === undefined) {
      return;
    }
    try {
      await this.repository().addGroup(context, ids, group);
      await this.reload();
    } catch (error) {
      this.emitError('添加分组失败', error);
    }
  }

  private async removeGroup(ids: Set<string>, group: string): Promise<void> {
    const context = this.contextValue;
    if (context === undefined) {
      return;
    }
    try {
      await this.repository().removeGroup(context, ids, group);
      await this.reload();
    } catch (error) {
      this.emitError('移出分组失败', error);
    }
  }

  private async renameGroup(oldGroup: string, newGroup: string): Promise<void> {
    const context = this.contextValue;
    if (context === undefined) {
      return;
    }
    try {
      await this.repository().renameGroup(context, oldGroup, newGroup);
      await this.reload();
    } catch (error) {
      this.emitError('重命名分组失败', error);
    }
  }

  private async deleteGroup(group: string): Promise<void> {
    const context = this.contextValue;
    if (context === undefined) {
      return;
    }
    try {
      await this.repository().deleteGroup(context, group);
      await this.reload();
    } catch (error) {
      this.emitError('删除分组失败', error);
    }
  }

  private async deleteGroups(groups: string[]): Promise<void> {
    const context = this.contextValue;
    if (context === undefined || groups.length === 0) {
      return;
    }
    try {
      await this.repository().deleteGroups(context, groups);
      await this.reload();
    } catch (error) {
      this.emitError('删除分组失败', error);
    }
  }

  /**
   * 上游 `saveSortOrder()`：只在有拖拽临时顺序时落库，落完清掉临时顺序。
   * 上游 `_localItems.value ?: return`。
   */
  private async saveSortOrder(): Promise<void> {
    const context = this.contextValue;
    const currentLocal = this.localItems();
    if (context === undefined || currentLocal === undefined) {
      return;
    }
    try {
      const sources: RssSource[] = currentLocal.map((item: RssSourceItemUi) => item.source);
      await this.repository().saveOrder(context, sources);
      this.clearLocalItems();
      await this.reload();
    } catch (error) {
      this.emitError('保存排序失败', error);
    }
  }

  /**
   * 上游 `exportToUri(uri, rules, selectedIds)`：只导出选中项。
   *
   * 上游把 JSON 直接写进 `uri` 的流；本地 `fileIo` 用路径 + fd，同样由容器写盘。
   * 没选中项时基类已经发过「没有选中的规则可导出」，这里拿到空串直接返回。
   */
  private async exportTo(path: string, items: RssSourceItemUi[], ids: Set<string>): Promise<void> {
    // 上游的选中集合在 VM 里；这里用 intent 带进来的一份，避免页面与容器
    // 的选中态在异步窗口里漂移，用完恢复原值。
    const previous: Set<string> = new Set<string>();
    this.selectedIds().forEach((id: string) => previous.add(id));
    this.setSelection(ids);
    const json: string = await this.exportJson(items);
    this.setSelection(previous);
    if (json.length === 0) {
      return;
    }
    try {
      const file = fileIo.openSync(path, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY
        | fileIo.OpenMode.TRUNC);
      fileIo.writeSync(file.fd, json);
      fileIo.closeSync(file);
      this.emit(rssSourceEffectShowSnackbar(Strings.get('export_success')));
    } catch (error) {
      this.emitError('导出失败', error);
    }
  }

  /**
   * 上游 `uploadSelectedRules(selectedIds, items)`：选中态切到这些 id、上传后恢复。
   * 上传通道见 `uploadRules`（本地已按 DirectLinkUpload 接好，与上游注入非空
   * `UploadRepository` 等价）；未配置上传地址时基类静默返回。
   */
  private async uploadSelected(ids: Set<string>, items: RssSourceItemUi[]): Promise<void> {
    const previous: Set<string> = new Set<string>();
    this.selectedIds().forEach((id: string) => previous.add(id));
    this.setSelection(ids);
    await this.uploadSelectedRules(items);
    this.setSelection(previous);
  }

  /**
   * 上游 `checkSelectedInterval(selectedIds, allItems)`：
   * 取选中项下标的最小与最大，把 `subList(min, max+1)` 全部选中。
   */
  private applySelectedInterval(ids: Set<string>, items: RssSourceItemUi[]): void {
    if (ids.size === 0) {
      return;
    }
    let min = -1;
    let max = -1;
    for (let index = 0; index < items.length; index++) {
      if (ids.has(items[index].id)) {
        if (min < 0) {
          min = index;
        }
        max = index;
      }
    }
    if (min < 0 || max < 0) {
      return;
    }
    const next: Set<string> = new Set<string>();
    for (let index = min; index <= max; index++) {
      next.add(items[index].id);
    }
    this.setSelection(next);
    this.rebuild();
  }

  /**
   * 上游 `importDefault()` → `DefaultData.importDefaultRssSources()`：
   * `rssSourceDao.deleteDefault()` + `insert(*rssSources)`。
   *
   * 本地没有 `rawfile/rssSources.json`（上游那份实测就是 `[]`，4 字节），
   * 所以只做 `deleteDefault`，插入空集合等价于什么都不加。
   */
  private async importDefault(): Promise<void> {
    const context = this.contextValue;
    if (context === undefined) {
      return;
    }
    try {
      await RssSourceDao.deleteDefault(context);
      await this.reload();
    } catch (error) {
      this.emitError('导入默认订阅源失败', error);
    }
  }

  // ---- 串行任务链 ----

  /** 上游 `viewModelScope.launch(Dispatchers.IO)`；本地排队，保证写库顺序可预期。 */
  private enqueue(task: () => Promise<void>): void {
    const next: Promise<void> = this.taskChain.then(async (): Promise<void> => {
      try {
        await task();
      } catch (error) {
        this.emitError('操作失败', error);
      }
    });
    this.taskChain = next;
  }

  // ---- 状态合成 ----

  /**
   * 重建 items 后推一帧。
   *
   * 上游 `composeUiState` 把 `importState is Loading` 也并进 `isUploading`
   * （导入面板转圈时标题栏也显示加载中），这里照做。
   */
  private rebuild(): void {
    const items: RssSourceItemUi[] = this.items();
    const importState: BaseImportUiState<RssSource> = this.importState();
    const interaction: InteractionState = copyInteractionState(
      this.state.interaction,
      this.isSearchMode(),
      this.isUploading() || importState.kind === 'Loading',
      false
    );
    this.state = {
      items: items,
      selectedIds: this.selectedIdList(),
      searchKey: this.searchKey(),
      interaction: interaction,
      groupFilterName: this.groupFilterNameValue,
      groups: this.groupsValue.slice(),
      importState: importState
    };
    this.publish();
  }

  /** 基类的选中集合是 `Set`，契约里是 `string[]`（`ListUiState`）。 */
  private selectedIdList(): string[] {
    const result: string[] = [];
    this.selectedIds().forEach((id: string) => { result.push(id); });
    return result;
  }

  private snapshot(): RssSourceUiState {
    const interaction: InteractionState = copyInteractionState(this.state.interaction,
      this.state.interaction.isSearchMode, this.state.interaction.isUploading,
      this.state.interaction.isLoading);
    return {
      items: this.state.items.slice(),
      selectedIds: this.state.selectedIds.slice(),
      searchKey: this.state.searchKey,
      interaction: interaction,
      groupFilterName: this.state.groupFilterName,
      groups: this.state.groups.slice(),
      importState: this.state.importState
    };
  }

  private publish(): void {
    if (this.isDisposed()) {
      return;
    }
    if (this.stateSink !== undefined) {
      this.stateSink(this.snapshot());
    }
  }

  private emit(effect: RssSourceEffect): void {
    if (this.isDisposed()) {
      return;
    }
    if (this.effectSink !== undefined) {
      this.effectSink(effect);
    }
  }

  private emitError(prefix: string, error: Object): void {
    const message = error instanceof Error ? error.message : String(error);
    AppLog.put(`${prefix}: ${message}`, error instanceof Error ? error : undefined);
    this.emit(rssSourceEffectShowSnackbar(`${prefix}: ${message}`));
  }
}

/**
 * 基类钩子实现。上游这九个 override 直接写在 ViewModel 里；本地因为要回调容器
 * 发 effect、还要拿 `Context` 读库，抽成独立类，行为逐条照上游。
 *
 * 三个回调由容器在 `super()` 之后注入（`super()` 的参数里不能用 `this`）。
 */
class RssSourceAdapter implements RuleEntityAdapter<RssSourceItemUi, RssSource> {

  eventOut: ((event: BaseRuleEvent) => void) | undefined = undefined;
  contextProvider: (() => Context | undefined) | undefined = undefined;
  repositoryProvider: (() => RssSourceRepository) | undefined = undefined;
  importStateProvider: (() => BaseImportUiState<RssSource>) | undefined = undefined;

  /** 上游 `RssSource.toUiItem() = RssSourceItemUi(sourceUrl, sourceName, sourceGroup, enabled, this)`。 */
  toUiItem(entity: RssSource): RssSourceItemUi {
    return rssSourceItemUi(entity);
  }

  ruleItemToEntity(item: RssSourceItemUi): RssSource {
    return item.source;
  }

  /** 上游 `generateJson(entities) = GSON.toJson(entities)`；本地走仓储的导出器（缩进 2 空格）。 */
  async generateJson(entities: RssSource[]): Promise<string> {
    const repository = this.repositoryProvider;
    if (repository === undefined) {
      return '[]';
    }
    return repository().exportRules(entities);
  }

  /**
   * 上游 `parseImportRules(text)`：JSON 数组或单个对象，其余抛「格式不正确」。
   *
   * URL / URI 的解析由页面在调 `importSource` 之前完成（本地要 `Context` 读文件），
   * 这里只处理已经取到的文本。
   */
  parseImportRules(text: string): RssSource[] {
    const parsed = RssSourceImporter.parse(text);
    if (parsed.rules.length === 0) {
      throw new Error('格式不正确');
    }
    return parsed.rules;
  }

  /** 上游 `hasChanged(newRule, oldRule) = !newRule.equal(oldRule)`。 */
  hasChanged(newRule: RssSource, oldRule: RssSource): boolean {
    return !rssSourceEqual(newRule, oldRule);
  }

  /** 上游 `findOldRule(newRule) = repository.getByKey(newRule.sourceUrl)`。 */
  async findOldRule(newRule: RssSource): Promise<RssSource | undefined> {
    const provider = this.contextProvider;
    if (provider === undefined) {
      return undefined;
    }
    const context = provider();
    if (context === undefined) {
      return undefined;
    }
    return await RssSourceDao.getByKey(context, newRule.sourceUrl);
  }

  /**
   * 上游 `saveImportedRules()`：只落选中的那些。
   * 基类 `confirmImport()` 负责把状态置 Idle，这里只负责落库。
   */
  async saveImportedRules(): Promise<void> {
    const contextProvider = this.contextProvider;
    const repositoryProvider = this.repositoryProvider;
    const importStateProvider = this.importStateProvider;
    if (contextProvider === undefined || repositoryProvider === undefined
      || importStateProvider === undefined) {
      return;
    }
    const context = contextProvider();
    if (context === undefined) {
      return;
    }
    const state: BaseImportUiState<RssSource> = importStateProvider();
    if (state.kind !== IMPORT_STATE_SUCCESS) {
      return;
    }
    const chosen: RssSource[] = [];
    state.items.forEach((item: ImportItemWrapper<RssSource>) => {
      if (item.isSelected) {
        chosen.push(item.data);
      }
    });
    if (chosen.length === 0) {
      return;
    }
    await repositoryProvider().insertSources(context, chosen);
  }

  /** 上游 `filterData(data, searchKey, groupFilter)`。 */
  filterData(data: RssSource[], searchKey: string, groupFilter: string): RssSource[] {
    let filtered: RssSource[] = data;
    if (groupFilter.length > 0) {
      if (groupFilter === '@enabled') {
        filtered = filtered.filter((source: RssSource) => source.enabled);
      } else if (groupFilter === '@disabled') {
        filtered = filtered.filter((source: RssSource) => !source.enabled);
      } else if (groupFilter === '@login') {
        filtered = filtered.filter((source: RssSource) =>
          source.loginUrl !== undefined && source.loginUrl !== null && source.loginUrl.length > 0);
      } else if (groupFilter === '@noGroup') {
        filtered = filtered.filter((source: RssSource) => {
          const group = source.sourceGroup;
          if (group === undefined || group === null || group.length === 0) {
            return true;
          }
          return group.includes(NO_GROUP_LABEL);
        });
      } else if (groupFilter.startsWith('group:')) {
        const groupName = groupFilter.substring('group:'.length);
        filtered = filtered.filter((source: RssSource) => {
          const group = source.sourceGroup;
          if (group === undefined || group === null) {
            return false;
          }
          return group.split(',').includes(groupName);
        });
      }
    }
    if (searchKey.length > 0) {
      const key = searchKey.toLowerCase();
      filtered = filtered.filter((source: RssSource) => {
        const name = source.sourceName.toLowerCase();
        const url = source.sourceUrl.toLowerCase();
        const group = source.sourceGroup === undefined || source.sourceGroup === null
          ? '' : source.sourceGroup.toLowerCase();
        const comment = source.sourceComment === undefined || source.sourceComment === null
          ? '' : source.sourceComment.toLowerCase();
        return name.includes(key) || url.includes(key) || group.includes(key) || comment.includes(key);
      });
    }
    const sorted = filtered.slice();
    sorted.sort((left: RssSource, right: RssSource) => left.customOrder - right.customOrder);
    return sorted;
  }

  onEvent(event: BaseRuleEvent): void {
    if (this.eventOut !== undefined) {
      this.eventOut(event);
    }
  }

  /**
   * 上游 `uploadRepository.upload(fileName, file, contentType)`（`BaseRuleViewModel.kt:194-225`）。
   * 上游 `RssSourceViewModel.kt:108-114` 构造时注入非空 `DirectLinkUploadRepository`
   * （`appModule.kt:481`），本地走同一套 `DirectLinkUpload`；未配置上传地址时返回空串，
   * 基类据此静默结束（等价上游的 `uploadRepository ?: return`）。
   */
  async uploadRules(json: string): Promise<string> {
    const provider = this.contextProvider;
    if (provider === undefined) {
      return '';
    }
    const context: Context | undefined = provider();
    if (context === undefined) {
      return '';
    }
    const rule: DirectLinkRule = await DirectLinkUploadStore.loadRule(context);
    if (rule.uploadUrl.trim().length === 0) {
      return '';
    }
    return DirectLinkUpload.upload(context, 'export_rules.json', json, 'application/json', rule);
  }

  /** 从数据层取全量；上游 `rawDataFlow = repository.flowAll()`。 */
  async loadRawData(): Promise<RssSource[]> {
    const provider = this.repositoryProvider;
    const contextProvider = this.contextProvider;
    if (provider === undefined || contextProvider === undefined) {
      return [];
    }
    const context = contextProvider();
    if (context === undefined) {
      return [];
    }
    return await provider().load(context);
  }
}

/** 分组串拆分（与仓储内部同一口径，供页面拼「添加到分组」的多选串）。 */
export function splitRssSourceGroups(source: string): string[] {
  const result: string[] = [];
  source.split(SPLIT_GROUP_REGEX).forEach((item: string) => {
    const trimmed = item.trim();
    if (trimmed.length > 0) {
      result.push(trimmed);
    }
  });
  return result;
}
