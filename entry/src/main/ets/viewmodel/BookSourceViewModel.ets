/**
 * 书源管理页状态容器（阶段B 状态容器方向，批5）。
 *
 * 上游：`ui/book/source/manage/BookSourceViewModel.kt`（754 行）。本地
 * `entry/src/main/ets/pages/ProfileSubPages.ets` 的 `BookSourceManagePage` 此前把
 * 全部业务方法内联在页面 struct、直连 appContainer() / BookSourceCheckCoordinator /
 * picker / fileIo，属容器化缺口。本容器照 r453–r460 已验证范式收口：
 * 权威状态整份回推（snapshot）、写操作走 VM、系统能力经 host 回调。
 *
 * 边界（严格）：
 * - 进 VM：全部业务状态（全量/可见行、搜索/分组/排序、多选、校验、导入），
 *   以及全部纯业务方法（仓储读写、过滤排序、clone、分组批量、导入导出数据、校验编排）。
 * - 留页面：所有 @Builder / openCustomDialog / 惰性行数据源 / Scroller / EffectScope /
 *   @StorageProp 主题色 / 菜单显隐 / 文件选择器 / 删除确认对话框。这些经 host 回调协作。
 * - E-060：页面只读镜像 @State 字段，不写 struct 内读取 @State 的自定义 getter。
 */
import { Context } from '@kit.AbilityKit';
import { fileIo, picker } from '@kit.CoreFileKit';
import { BookSource } from '../model/BookSource';
import { BookSourceRepository, BookSourceImportKeep } from '../data/repository/BookSourceRepository';
import { BookSourceImporter } from '../data/repository/BookSourceImporter';
import { appContainer } from '../di/AppContainer';
import { SourceHttp } from '../bookSource/SourceHttp';
import { Strings } from '../lib/Strings';
import {
  BookSourceCheckCoordinator,
  BookSourceCheckState,
  defaultCheckOptions
} from '../bookSource/BookSourceCheckCoordinator';
import { BookSourceCheckService } from '../background/BookSourceCheckService';
import { SourceCheckOptions } from '../components/booksource/SourceCheckSheet';

/** 书源行的派生数据（域名从 URL 解析，'#' 时按上游规则不显示）。 */
export class SourceRow {
  source: BookSource;
  domain: string;
  hasLogin: boolean;
  hasExplore: boolean;
  exploreEnabled: boolean;
  checkMessage: string;

  constructor(source: BookSource, domain: string, hasLogin: boolean,
    hasExplore: boolean, exploreEnabled: boolean, checkMessage: string) {
    this.source = source;
    this.domain = domain;
    this.hasLogin = hasLogin;
    this.hasExplore = hasExplore;
    this.exploreEnabled = exploreEnabled;
    this.checkMessage = checkMessage;
  }
}

/** 按域名分组时插在每组第一条前的标题项。 */
export interface DomainHeaderItem {
  kind: string;
  domain: string;
}

export interface SourceDataItem {
  kind: string;
  row: SourceRow;
}

export type BookSourceListItem = DomainHeaderItem | SourceDataItem;

// ArkTS 不支持 is 类型谓词（arkts-no-is），只返回 boolean，取值处用 as 强转。
export function isDomainHeader(item: BookSourceListItem): boolean {
  return (item as DomainHeaderItem).kind === 'domain';
}

/** LazyForEach key：把会影响行渲染的字段全拼进去，否则改了内容不重绘。 */
export function profileSourceKey(item: SourceDataItem): string {
  const row = item.row;
  return [
    row.source.bookSourceUrl,
    row.source.enabled ? '1' : '0',
    row.source.bookSourceName,
    row.source.bookSourceGroup ?? '',
    row.hasExplore ? '1' : '0',
    row.exploreEnabled ? '1' : '0',
    row.checkMessage
  ].join('|');
}

/** 书源列表的惰性数据源（904 条用 LazyForEach，本仓 CatalogPage:38 先例）。 */
export class SourceDataSource implements IDataSource {
  private items: BookSourceListItem[] = [];
  private listeners: DataChangeListener[] = [];
  totalCount(): number { return this.items.length; }
  getData(index: number): BookSourceListItem { return this.items[index]; }
  registerDataChangeListener(listener: DataChangeListener): void {
    if (this.listeners.indexOf(listener) < 0) { this.listeners.push(listener); }
  }
  unregisterDataChangeListener(listener: DataChangeListener): void {
    const position = this.listeners.indexOf(listener);
    if (position >= 0) { this.listeners.splice(position, 1); }
  }
  setItems(items: BookSourceListItem[]): void {
    this.items = items;
    this.listeners.forEach((listener: DataChangeListener) => listener.onDataReloaded());
  }
}

/** 域名：从 bookSourceUrl 取 host，'#' 与无协议头的不显示。 */
function domainOf(source: BookSource): string {
  const url = source.bookSourceUrl;
  if (url.length === 0 || url === '#') { return ''; }
  const scheme = url.indexOf('://');
  if (scheme < 0) { return ''; }
  const rest = url.substring(scheme + 3);
  const end = rest.search(/[/?#]/);
  return end < 0 ? rest : rest.substring(0, end);
}

/**
 * 复制一条书源（ArkTS 禁对象展开，显式逐字段拷贝）。
 * book_sources 是上游 33 列，漏一个字段会在保存时被写成列默认值，等于静默丢数据。
 */
function cloneSource(item: BookSource): BookSource {
  return {
    bookSourceUrl: item.bookSourceUrl,
    bookSourceName: item.bookSourceName,
    bookSourceGroup: item.bookSourceGroup,
    bookSourceType: item.bookSourceType,
    bookUrlPattern: item.bookUrlPattern,
    customOrder: item.customOrder,
    enabled: item.enabled,
    enabledExplore: item.enabledExplore,
    jsLib: item.jsLib,
    enabledCookieJar: item.enabledCookieJar,
    concurrentRate: item.concurrentRate,
    header: item.header,
    loginUrl: item.loginUrl,
    loginUi: item.loginUi,
    loginCheckJs: item.loginCheckJs,
    coverDecodeJs: item.coverDecodeJs,
    bookSourceComment: item.bookSourceComment,
    variableComment: item.variableComment,
    lastUpdateTime: item.lastUpdateTime,
    respondTime: item.respondTime,
    weight: item.weight,
    exploreUrl: item.exploreUrl,
    exploreScreen: item.exploreScreen,
    ruleExplore: item.ruleExplore,
    searchUrl: item.searchUrl,
    ruleSearch: item.ruleSearch,
    ruleBookInfo: item.ruleBookInfo,
    ruleToc: item.ruleToc,
    ruleContent: item.ruleContent,
    ruleReview: item.ruleReview,
    eventListener: item.eventListener,
    customButton: item.customButton,
    homepageModules: item.homepageModules
  };
}

/**
 * 容器整份回推的业务快照。页面同名镜像 @State，UI 只读字段、不写 getter（避开 E-060）。
 * Set / Map / 数组在 ArkTS 里必须整体替换才触发 @State 刷新，每次 patch 都新建。
 */
export interface BookSourceManageSnapshot {
  allSources: BookSource[];
  visibleSourceRows: SourceRow[];
  /** LazyForEach 的惰性数据源内容（页面 applySnapshot 里 setItems）。 */
  listItems: BookSourceListItem[];
  searchQuery: string;
  selectedGroup: string;
  showSearch: boolean;
  showGroupFilter: boolean;
  groupFilterQuery: string;
  groupManageVisible: boolean;
  groupManageSelectionMode: boolean;
  groupManageSelected: Set<string>;
  groupManageEditing: string;
  groupManageEditText: string;
  groupByDomain: boolean;
  sortMode: string;
  sortDescending: boolean;
  selectionMode: boolean;
  selectedUrls: Set<string>;
  batchPanelVisible: boolean;
  checkSheetVisible: boolean;
  checkRunSheetVisible: boolean;
  checkOptions: SourceCheckOptions;
  checkTargetUrls: string[];
  checkMessages: Map<string, string>;
  menuRowUrl: string;
  promptText: string;
  promptAddGroup: boolean;
  importVisible: boolean;
  importOnlineUrl: string;
  keepName: boolean;
  keepGroup: boolean;
  keepEnabled: boolean;
  pendingImportRules: BookSource[];
  pendingImportSkipped: number;
}

function emptySnapshot(): BookSourceManageSnapshot {
  return {
    allSources: [],
    visibleSourceRows: [],
    listItems: [],
    searchQuery: '',
    selectedGroup: '',
    showSearch: false,
    showGroupFilter: false,
    groupFilterQuery: '',
    groupManageVisible: false,
    groupManageSelectionMode: false,
    groupManageSelected: new Set<string>(),
    groupManageEditing: '',
    groupManageEditText: '',
    groupByDomain: false,
    sortMode: '手动排序',
    sortDescending: false,
    selectionMode: false,
    selectedUrls: new Set<string>(),
    batchPanelVisible: false,
    checkSheetVisible: false,
    checkRunSheetVisible: false,
    checkOptions: defaultCheckOptions(),
    checkTargetUrls: [],
    checkMessages: new Map<string, string>(),
    menuRowUrl: '',
    promptText: '',
    promptAddGroup: true,
    importVisible: false,
    importOnlineUrl: '',
    keepName: false,
    keepGroup: false,
    keepEnabled: false,
    pendingImportRules: [],
    pendingImportSkipped: 0
  };
}

/**
 * 宿主注入：Context 与页面提供的系统能力 / 导航回调（函数类型属性语法，
 * 避开 arkts-no-untyped-obj-literals）。
 */
export interface BookSourceManageHost {
  getContext: () => Context | undefined;
  onUnavailableAction: (message: string) => void;
  onOpenSourceEdit: (url: string) => void;
  onOpenSourceSearch: (name: string, url: string) => void;
  onOpenSourceLogin: (url: string) => void;
  onOpenSourceDebug: (url: string) => void;
  /** 打开自定义分组对话框（页面持有 openCustomDialog 的 builder / id）。 */
  onOpenGroupPrompt: (add: boolean) => void;
  /** 打开在线导入对话框。 */
  onOpenOnlineImportDialog: () => void;
  /** 关闭在线导入对话框。 */
  onCloseOnlineImportDialog: () => void;
}

export class BookSourceManageViewModel {
  private s: BookSourceManageSnapshot = emptySnapshot();
  private stateSink: ((state: BookSourceManageSnapshot) => void) | undefined = undefined;
  private host: BookSourceManageHost | undefined = undefined;
  private disposed: boolean = false;
  private checkListener: ((state: BookSourceCheckState) => void) | undefined = undefined;

  bindStateSink(sink: (state: BookSourceManageSnapshot) => void): void {
    this.stateSink = sink;
    this.publish();
  }

  bindHost(host: BookSourceManageHost): void {
    this.host = host;
  }

  currentState(): BookSourceManageSnapshot {
    return this.s;
  }

  /** 页面 aboutToAppear：订阅校验状态并读全量书源。 */
  attach(): void {
    this.subscribeCheck();
    void this.reloadSources();
  }

  /** 页面 aboutToDisappear：断 sink/host、退订校验。 */
  dispose(): void {
    this.disposed = true;
    this.unsubscribeCheck();
    this.stateSink = undefined;
    this.host = undefined;
  }

  private publish(): void {
    if (this.disposed) { return; }
    if (this.stateSink !== undefined) { this.stateSink(this.s); }
  }

  private emit(message: string): void {
    if (this.host !== undefined) { this.host.onUnavailableAction(message); }
  }

  /** 页面 UI 写入口：整份合并 + 可选重建可见行 + 回推。 */
  update(p: Partial<BookSourceManageSnapshot>, rebuild: boolean = false): void {
    this.patch(p);
    if (rebuild) { this.rebuildVisibleSources(); }
    this.publish();
  }

  private patch(p: Partial<BookSourceManageSnapshot>): void {
    const s = this.s;
    s.allSources = p.allSources !== undefined ? p.allSources : s.allSources;
    s.visibleSourceRows = p.visibleSourceRows !== undefined ? p.visibleSourceRows : s.visibleSourceRows;
    s.listItems = p.listItems !== undefined ? p.listItems : s.listItems;
    s.searchQuery = p.searchQuery !== undefined ? p.searchQuery : s.searchQuery;
    s.selectedGroup = p.selectedGroup !== undefined ? p.selectedGroup : s.selectedGroup;
    s.showSearch = p.showSearch !== undefined ? p.showSearch : s.showSearch;
    s.showGroupFilter = p.showGroupFilter !== undefined ? p.showGroupFilter : s.showGroupFilter;
    s.groupFilterQuery = p.groupFilterQuery !== undefined ? p.groupFilterQuery : s.groupFilterQuery;
    s.groupManageVisible = p.groupManageVisible !== undefined ? p.groupManageVisible : s.groupManageVisible;
    s.groupManageSelectionMode = p.groupManageSelectionMode !== undefined ? p.groupManageSelectionMode : s.groupManageSelectionMode;
    s.groupManageSelected = p.groupManageSelected !== undefined ? p.groupManageSelected : s.groupManageSelected;
    s.groupManageEditing = p.groupManageEditing !== undefined ? p.groupManageEditing : s.groupManageEditing;
    s.groupManageEditText = p.groupManageEditText !== undefined ? p.groupManageEditText : s.groupManageEditText;
    s.groupByDomain = p.groupByDomain !== undefined ? p.groupByDomain : s.groupByDomain;
    s.sortMode = p.sortMode !== undefined ? p.sortMode : s.sortMode;
    s.sortDescending = p.sortDescending !== undefined ? p.sortDescending : s.sortDescending;
    s.selectionMode = p.selectionMode !== undefined ? p.selectionMode : s.selectionMode;
    s.selectedUrls = p.selectedUrls !== undefined ? p.selectedUrls : s.selectedUrls;
    s.batchPanelVisible = p.batchPanelVisible !== undefined ? p.batchPanelVisible : s.batchPanelVisible;
    s.checkSheetVisible = p.checkSheetVisible !== undefined ? p.checkSheetVisible : s.checkSheetVisible;
    s.checkRunSheetVisible = p.checkRunSheetVisible !== undefined ? p.checkRunSheetVisible : s.checkRunSheetVisible;
    s.checkOptions = p.checkOptions !== undefined ? p.checkOptions : s.checkOptions;
    s.checkTargetUrls = p.checkTargetUrls !== undefined ? p.checkTargetUrls : s.checkTargetUrls;
    s.checkMessages = p.checkMessages !== undefined ? p.checkMessages : s.checkMessages;
    s.menuRowUrl = p.menuRowUrl !== undefined ? p.menuRowUrl : s.menuRowUrl;
    s.promptText = p.promptText !== undefined ? p.promptText : s.promptText;
    s.promptAddGroup = p.promptAddGroup !== undefined ? p.promptAddGroup : s.promptAddGroup;
    s.importVisible = p.importVisible !== undefined ? p.importVisible : s.importVisible;
    s.importOnlineUrl = p.importOnlineUrl !== undefined ? p.importOnlineUrl : s.importOnlineUrl;
    s.keepName = p.keepName !== undefined ? p.keepName : s.keepName;
    s.keepGroup = p.keepGroup !== undefined ? p.keepGroup : s.keepGroup;
    s.keepEnabled = p.keepEnabled !== undefined ? p.keepEnabled : s.keepEnabled;
    s.pendingImportRules = p.pendingImportRules !== undefined ? p.pendingImportRules : s.pendingImportRules;
    s.pendingImportSkipped = p.pendingImportSkipped !== undefined ? p.pendingImportSkipped : s.pendingImportSkipped;
  }

  // ---------- 校验状态订阅 ----------

  private subscribeCheck(): void {
    if (this.checkListener !== undefined) { return; }
    this.checkListener = (state: BookSourceCheckState): void => {
      this.onCheckStateChanged(state);
    };
    BookSourceCheckCoordinator.subscribe(this.checkListener);
  }

  private unsubscribeCheck(): void {
    if (this.checkListener !== undefined) {
      BookSourceCheckCoordinator.unsubscribe(this.checkListener);
      this.checkListener = undefined;
    }
  }

  /** 校验状态变化：把逐源 displayMessage 搬到 checkMessages，行上的 checkMessage 随之刷新。 */
  private onCheckStateChanged(state: BookSourceCheckState): void {
    this.s.checkMessages = BookSourceCheckCoordinator.messages();
    this.rebuildVisibleSources();
    if (!state.isRunning && state.total > 0 && state.completed >= state.total) {
      let succeeded: number = 0;
      let failed: number = 0;
      state.results.forEach((result) => {
        if (result.status === 'Succeeded') succeeded += 1;
        else if (result.status === 'Failed') failed += 1;
      });
      this.emit('校验完成，成功 ' + succeeded + '，失败 ' + failed);
    }
    this.publish();
  }

  /** 开始校验（上游 StartCheck）。运行中再点只提示，不重复投递。 */
  async runCheck(keyword: string): Promise<void> {
    if (BookSourceCheckCoordinator.currentState().isRunning) {
      this.emit('正在校验书源,请稍后');
      return;
    }
    const targets: BookSource[] = [];
    for (const source of this.s.allSources) {
      if (this.s.checkTargetUrls.indexOf(source.bookSourceUrl) >= 0) { targets.push(source); }
    }
    if (targets.length === 0) { return; }
    this.emit('开始校验 ' + targets.length + ' 个书源');
    const context = this.host?.getContext();
    if (context !== undefined) {
      await BookSourceCheckService.start(context, this.s.checkTargetUrls, keyword, this.s.checkOptions);
    } else {
      await BookSourceCheckCoordinator.check(this.s.checkTargetUrls, keyword, this.s.checkOptions, context);
    }
    await this.reloadSources();
  }

  // ---------- 仓储读写 / 列表重建 ----------

  /** 从仓储读全量书源，重建可见列表。 */
  async reloadSources(): Promise<void> {
    const context = this.host?.getContext();
    if (context === undefined) { return; }
    await appContainer().bookSource.load(context);
    this.s.allSources = appContainer().bookSource.getAll();
    this.rebuildVisibleSources();
    this.publish();
  }

  /** 把仓储改动（启停/排序/批量）整表写回并刷新可见列表。 */
  private async commitSources(next: BookSource[]): Promise<void> {
    const context = this.host?.getContext();
    if (context === undefined) { return; }
    try {
      this.s.allSources = await appContainer().bookSource.save(context, next);
      this.rebuildVisibleSources();
      this.publish();
    } catch (error) {
      this.emit('书源保存失败：' + (error instanceof Error ? error.message : String(error)));
    }
  }

  /** 由全量 + 搜索词 + 分组筛选 + 排序，算出可见行。 */
  private rebuildVisibleSources(): void {
    const query = this.s.searchQuery.trim().toLowerCase();
    let list = this.s.allSources.filter((source: BookSource) => {
      if (query.length > 0 &&
        !source.bookSourceName.toLowerCase().includes(query) &&
        !source.bookSourceUrl.toLowerCase().includes(query)) { return false; }
      const group = source.bookSourceGroup ?? '';
      const selected = this.s.selectedGroup;
      if (selected.length === 0 || selected === '全部') { return true; }
      if (selected === '启用') { return source.enabled; }
      if (selected === '禁用') { return !source.enabled; }
      if (selected === '未分组') { return group.length === 0; }
      if (selected === '需要登录') { return (source.loginUrl ?? '').length > 0; }
      if (selected === '发现已启用') { return source.enabledExplore; }
      if (selected === '发现未启用') {
        return (source.exploreUrl ?? '').length > 0 && !source.enabledExplore;
      }
      return group === selected;
    });
    const desc = this.s.sortDescending ? -1 : 1;
    list = [...list].sort((a: BookSource, b: BookSource) => {
      let cmp = 0;
      if (this.s.sortMode === '名称排序') { cmp = a.bookSourceName.localeCompare(b.bookSourceName); }
      else if (this.s.sortMode === 'URL 排序') { cmp = a.bookSourceUrl.localeCompare(b.bookSourceUrl); }
      else if (this.s.sortMode === '按启用状态排序') {
        cmp = Number(b.enabled) - Number(a.enabled);
        if (cmp === 0) { cmp = a.bookSourceName.localeCompare(b.bookSourceName); }
      } else if (this.s.sortMode === '按更新时间排序') {
        cmp = b.lastUpdateTime - a.lastUpdateTime;
      } else if (this.s.sortMode === '按响应时间排序') {
        cmp = a.respondTime - b.respondTime;
      } else if (this.s.sortMode === '权重排序') {
        cmp = a.weight - b.weight;
      } else { cmp = a.customOrder - b.customOrder; }
      return cmp === 0 ? 0 : cmp * desc;
    });
    if (this.s.groupByDomain) {
      list = [...list].sort((a: BookSource, b: BookSource) =>
        domainOf(a).localeCompare(domainOf(b)));
    }
    const rows: SourceRow[] = [];
    const items: BookSourceListItem[] = [];
    let lastDomain: string | undefined = undefined;
    for (const source of list) {
      const domain = domainOf(source);
      const loginUrl = source.loginUrl ?? '';
      const exploreUrl = source.exploreUrl ?? '';
      const checkMessage = this.s.checkMessages.get(source.bookSourceUrl) ?? '';
      const row = new SourceRow(source, domain, loginUrl.length > 0, exploreUrl.length > 0,
        source.enabledExplore, checkMessage);
      rows.push(row);
      if (this.s.groupByDomain && domain !== lastDomain) {
        items.push({ kind: 'domain', domain: domain } as DomainHeaderItem);
        lastDomain = domain;
      }
      items.push({ kind: 'source', row: row } as SourceDataItem);
    }
    this.s.visibleSourceRows = rows;
    this.s.listItems = items;
  }

  /** 只有手动排序、非按域名分组、非多选时才允许拖拽。 */
  canReorder(): boolean {
    return this.s.sortMode === '手动排序' && !this.s.groupByDomain && !this.s.selectionMode;
  }

  // ---------- 条目与批量操作 ----------

  /** 切换单条启停，整表写回。 */
  async toggleSource(source: BookSource, enabled: boolean): Promise<void> {
    const next = this.s.allSources.map((item: BookSource) => {
      if (item.bookSourceUrl !== source.bookSourceUrl) { return item; }
      const copy = cloneSource(item);
      copy.enabled = enabled;
      return copy;
    });
    await this.commitSources(next);
  }

  /** 置顶/置底：把 urls 里的行移到列表首尾，并按新顺序重排 customOrder。 */
  async moveToEdge(urls: string[], toTop: boolean): Promise<void> {
    const moving = this.s.allSources.filter((item: BookSource) => urls.includes(item.bookSourceUrl));
    const rest = this.s.allSources.filter((item: BookSource) => !urls.includes(item.bookSourceUrl));
    const reordered: BookSource[] = [];
    if (toTop) {
      moving.forEach((item: BookSource) => reordered.push(item));
      rest.forEach((item: BookSource) => reordered.push(item));
    } else {
      rest.forEach((item: BookSource) => reordered.push(item));
      moving.forEach((item: BookSource) => reordered.push(item));
    }
    const next = reordered.map((item: BookSource, index: number) => {
      const copy = cloneSource(item);
      copy.customOrder = index + 1;
      return copy;
    });
    await this.commitSources(next);
  }

  /** 拖拽重排：from/to 是 visibleSourceRows 的下标。 */
  async onSourceMove(from: number, to: number): Promise<void> {
    const fromRow = this.s.visibleSourceRows[from];
    const toRow = this.s.visibleSourceRows[to];
    if (fromRow === undefined || toRow === undefined || from === to) { return; }
    const reordered = this.s.allSources.slice();
    const fromIndex = reordered.findIndex((item: BookSource) => item.bookSourceUrl === fromRow.source.bookSourceUrl);
    const toIndex = reordered.findIndex((item: BookSource) => item.bookSourceUrl === toRow.source.bookSourceUrl);
    if (fromIndex < 0 || toIndex < 0) { return; }
    const moved = reordered.splice(fromIndex, 1)[0];
    if (moved === undefined) { return; }
    reordered.splice(toIndex, 0, moved);
    const base = reordered.reduce((min: number, item: BookSource) => Math.min(min, item.customOrder), 0);
    const next = reordered.map((item: BookSource, index: number) => {
      const copy = cloneSource(item);
      copy.customOrder = base + index;
      return copy;
    });
    await this.commitSources(next);
  }

  async setEnabledForSelection(enabled: boolean): Promise<void> {
    const next = this.s.allSources.map((item: BookSource) => {
      if (!this.s.selectedUrls.has(item.bookSourceUrl)) { return item; }
      const copy = cloneSource(item);
      copy.enabled = enabled;
      return copy;
    });
    await this.commitSources(next);
  }

  async setExploreForSelection(enabled: boolean): Promise<void> {
    const next = this.s.allSources.map((item: BookSource) => {
      if (!this.s.selectedUrls.has(item.bookSourceUrl)) { return item; }
      const copy = cloneSource(item);
      copy.enabledExplore = enabled;
      return copy;
    });
    await this.commitSources(next);
  }

  async setGroupForSelection(group: string, add: boolean): Promise<void> {
    const next = this.s.allSources.map((item: BookSource) => {
      if (!this.s.selectedUrls.has(item.bookSourceUrl)) { return item; }
      const groups = (item.bookSourceGroup ?? '').split(',').map((g: string) => g.trim()).filter((g: string) => g.length > 0);
      let result: string[];
      if (add) {
        result = groups.includes(group) ? groups.slice() : groups.concat([group]);
      } else {
        result = groups.filter((g: string) => g !== group);
      }
      const copy = cloneSource(item);
      copy.bookSourceGroup = result.join(',');
      return copy;
    });
    await this.commitSources(next);
  }

  /** 重命名分组（上游 updateGroup）。 */
  async renameGroup(oldName: string, newName: string): Promise<void> {
    const target = newName.trim();
    if (target.length === 0) {
      this.emit('分组名称不能为空');
      return;
    }
    if (target === oldName) { return; }
    const next = this.s.allSources.map((item: BookSource) => {
      const groups = (item.bookSourceGroup ?? '')
        .split(/[,;，；]/).map((part: string) => part.trim()).filter((part: string) => part.length > 0);
      if (!groups.includes(oldName)) { return item; }
      const result = groups.filter((group: string) => group !== oldName);
      if (!result.includes(target)) { result.push(target); }
      const copy = cloneSource(item);
      copy.bookSourceGroup = result.join(',');
      return copy;
    });
    await this.commitSources(next);
    this.pruneGroupManageSelection();
    this.publish();
  }

  /** 分组集合变化后收缩选择集，退出空选择态。 */
  pruneGroupManageSelection(): void {
    if (this.s.groupManageSelected.size === 0) { return; }
    const alive = new Set<string>(this.allGroupNames());
    const next = new Set<string>();
    this.s.groupManageSelected.forEach((name: string) => {
      if (alive.has(name)) { next.add(name); }
    });
    this.s.groupManageSelected = next;
    if (next.size === 0) { this.s.groupManageSelectionMode = false; }
  }

  /** 删除若干分组（上游 deleteGroups）。 */
  async deleteGroups(names: string[]): Promise<void> {
    if (names.length === 0) { return; }
    const toRemove = new Set<string>(names);
    const next = this.s.allSources.map((item: BookSource) => {
      const groups = (item.bookSourceGroup ?? '')
        .split(/[,;，；]/).map((part: string) => part.trim()).filter((part: string) => part.length > 0);
      if (groups.every((group: string) => !toRemove.has(group))) { return item; }
      const copy = cloneSource(item);
      copy.bookSourceGroup = groups.filter((group: string) => !toRemove.has(group)).join(',');
      return copy;
    });
    await this.commitSources(next);
    this.pruneGroupManageSelection();
    this.publish();
  }

  /** 改某条的发现开关。 */
  async toggleExplore(source: BookSource): Promise<void> {
    const next = this.s.allSources.map((item: BookSource) => {
      if (item.bookSourceUrl !== source.bookSourceUrl) { return item; }
      const copy = cloneSource(item);
      copy.enabledExplore = !source.enabledExplore;
      return copy;
    });
    await this.commitSources(next);
  }

  /** 删除一条。 */
  async deleteSource(source: BookSource): Promise<void> {
    const next = this.s.allSources.filter((item: BookSource) => item.bookSourceUrl !== source.bookSourceUrl);
    await this.commitSources(next);
  }

  /** 选中首尾之间的区间。 */
  selectInterval(): void {
    const urls = this.s.visibleSourceRows.map((row: SourceRow) => row.source.bookSourceUrl);
    const selectedIndices: number[] = [];
    urls.forEach((url: string, index: number) => {
      if (this.s.selectedUrls.has(url)) { selectedIndices.push(index); }
    });
    if (selectedIndices.length === 0) { return; }
    const first = Math.min(...selectedIndices);
    const last = Math.max(...selectedIndices);
    const next = new Set<string>(this.s.selectedUrls);
    for (let i = first; i <= last; i++) { next.add(urls[i]); }
    this.s.selectedUrls = next;
    this.s.selectionMode = next.size > 0;
    this.publish();
  }

  /** 全选当前筛选结果。 */
  selectAllSources(): void {
    const next = new Set<string>(this.s.selectedUrls);
    this.s.visibleSourceRows.forEach((row: SourceRow) => next.add(row.source.bookSourceUrl));
    this.s.selectedUrls = next;
    this.s.selectionMode = next.size > 0;
    this.publish();
  }

  /** 在当前筛选结果内反选。 */
  invertSelectionSources(): void {
    const next = new Set<string>();
    this.s.visibleSourceRows.forEach((row: SourceRow) => {
      const url = row.source.bookSourceUrl;
      if (!this.s.selectedUrls.has(url)) { next.add(url); }
    });
    this.s.selectedUrls = next;
    this.s.selectionMode = next.size > 0;
    this.publish();
  }

  /** 删除所有选中书源。 */
  async deleteSelection(): Promise<void> {
    const next = this.s.allSources.filter((item: BookSource) => !this.s.selectedUrls.has(item.bookSourceUrl));
    await this.commitSources(next);
    this.exitSelectionMode();
    this.publish();
  }

  public exitSelectionMode(): void {
    this.update({ batchPanelVisible: false, selectionMode: false, selectedUrls: new Set<string>() });
  }

  // ---------- 导入 / 导出（数据部分；系统选择器留页面） ----------

  /** 本地导入：DocumentViewPicker 选 json/txt → 解析 → 打开保留项对话框。 */
  async importFromLocalFile(): Promise<void> {
    const context = this.host?.getContext();
    if (context === undefined) { return; }
    try {
      const options = new picker.DocumentSelectOptions();
      options.maxSelectNumber = 10;
      options.fileSuffixFilters = ['书源 JSON|.json', '文本文件|.txt'];
      const uris = await new picker.DocumentViewPicker(context).select(options);
      if (uris.length === 0) { return; }
      const texts: string[] = [];
      for (let i = 0; i < uris.length; i++) {
        // picker 返回 file uri，readTextSync 只认沙箱路径，先 copyFileSync 到 filesDir 再读。
        const tempPath = `${context.filesDir}/booksource-import-${Date.now()}-${i}.json`;
        try {
          const f = fileIo.openSync(uris[i], fileIo.OpenMode.READ_ONLY);
          try { fileIo.copyFileSync(f.fd, tempPath); } finally { fileIo.closeSync(f); }
          texts.push(fileIo.readTextSync(tempPath));
        } catch (_) { /* 单个文件读失败跳过，其余继续 */ }
        finally { if (fileIo.accessSync(tempPath)) { fileIo.unlinkSync(tempPath); } }
      }
      if (texts.length === 0) {
        this.emit('读取文件失败，未导入数据');
        return;
      }
      this.acceptImportText(texts.join('\n'));
    } catch (error) {
      this.emit('本地导入失败：' + (error instanceof Error ? error.message : String(error)));
    }
  }

  /** 网络导入：用 SourceHttp 拉文本 → 解析 → 打开保留项对话框。 */
  async importFromOnlineUrl(): Promise<void> {
    const url = this.s.importOnlineUrl.trim();
    if (url.length === 0) {
      this.emit('请输入书源订阅地址');
      return;
    }
    if (this.host !== undefined) { this.host.onCloseOnlineImportDialog(); }
    this.emit('正在从网络拉取书源…');
    try {
      const resp = await SourceHttp.getClient().execute({
        url: url, method: 'GET', headers: {}, useCookieJar: false
      });
      if (!resp.success || resp.statusCode < 200 || resp.statusCode >= 300) {
        this.emit(`网络导入失败：HTTP ${resp.statusCode} ${resp.error ?? ''}`);
        return;
      }
      this.acceptImportText(resp.body);
    } catch (error) {
      this.emit('网络导入失败：' + (error instanceof Error ? error.message : String(error)));
    }
  }

  /** 二维码导入：本机 SDK 无 ScanKit 声明，明确告知不可适配。 */
  importFromQrcode(): void {
    this.emit('二维码导入：当前设备 SDK 未提供 @kit.ScanKit/startScanForResult 能力，暂无法适配，请用本地导入或在线导入');
  }

  /** 解析导入文本；有条目则打开保留项对话框，否则如实反馈。 */
  acceptImportText(text: string): void {
    const parsed = BookSourceImporter.parse(text);
    if (parsed.rules.length === 0) {
      this.emit(`未解析到有效书源（跳过 ${parsed.skipped} 条），请检查文件格式`);
      return;
    }
    this.s.pendingImportRules = parsed.rules;
    this.s.pendingImportSkipped = parsed.skipped;
    this.s.keepName = false;
    this.s.keepGroup = false;
    this.s.keepEnabled = false;
    this.s.importVisible = true;
    this.publish();
  }

  /** 用户确认保留项后真正落库。 */
  async commitImport(): Promise<void> {
    const context = this.host?.getContext();
    if (context === undefined) {
      this.update({ importVisible: false });
      return;
    }
    const keep: BookSourceImportKeep = {
      keepName: this.s.keepName, keepGroup: this.s.keepGroup, keepEnabled: this.s.keepEnabled
    };
    try {
      const outcome = await appContainer().bookSource.importRules(context, this.s.pendingImportRules, keep);
      this.emit(`导入完成：新增 ${outcome.added}、更新 ${outcome.updated}、跳过 ${outcome.skipped + this.s.pendingImportSkipped}`);
      await this.reloadSources();
    } catch (error) {
      this.emit('导入失败：' + (error instanceof Error ? error.message : String(error)));
    }
    this.update({ importVisible: false });
  }

  /** 全量导出到用户选择的文件（区别于选中导出的 exportSelection）。 */
  async exportAllSources(): Promise<void> {
    const context = this.host?.getContext();
    if (context === undefined) { return; }
    const all = appContainer().bookSource.getAll();
    if (all.length === 0) { this.emit('没有可导出的书源'); return; }
    const text = appContainer().bookSource.exportRules(all);
    try {
      const options = new picker.DocumentSaveOptions();
      options.newFileNames = ['bookSource.json'];
      const uris = await new picker.DocumentViewPicker(context).save(options);
      if (uris.length === 0) { return; }
      // 照 TxtTocRuleRepository:528-546：直接 writeSync 传字符串，勿先 encodeInto（模拟器会写出 0 字节）。
      const f = fileIo.openSync(uris[0], fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
      try { fileIo.writeSync(f.fd, text); } finally { fileIo.closeSync(f); }
      this.emit(`已导出 ${all.length} 条书源`);
    } catch (error) {
      this.emit('导出失败：' + (error instanceof Error ? error.message : String(error)));
    }
  }

  /** 选中导出为 JSON 文件。 */
  async exportSelection(): Promise<void> {
    const selected = this.s.allSources.filter((item: BookSource) => this.s.selectedUrls.has(item.bookSourceUrl));
    if (selected.length === 0) { this.emit('请先选择要导出的书源'); return; }
    const text = appContainer().bookSource.exportRules(selected);
    try {
      const context = this.host?.getContext();
      if (context === undefined) { return; }
      const file = fileIo.openSync(`${context.filesDir}/book_sources_export.json`,
        fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
      try { fileIo.writeSync(file.fd, text); } finally { fileIo.closeSync(file); }
      this.emit(`已导出 ${selected.length} 条书源到应用文件目录`);
    } catch (error) {
      this.emit('导出失败：' + (error instanceof Error ? error.message : String(error)));
    }
  }

  selectedCount(): number {
    return this.s.selectedUrls.size;
  }

  // ---------- 编排（系统能力 / 导航经 host） ----------

  /** 条目菜单动作分发。 */
  onSourceRowAction(key: string, row: SourceRow): void {
    const source = row.source;
    if (key === 'top' || key === 'bottom') {
      void this.moveToEdge([source.bookSourceUrl], key === 'top');
    } else if (key === 'login') {
      this.host?.onOpenSourceLogin(source.bookSourceUrl);
    } else if (key === 'search') {
      this.host?.onOpenSourceSearch(source.bookSourceName, source.bookSourceUrl);
    } else if (key === 'edit') {
      this.host?.onOpenSourceEdit(source.bookSourceUrl);
    } else if (key === 'debug') {
      this.host?.onOpenSourceDebug(source.bookSourceUrl);
    } else if (key === 'delete') {
      void this.deleteSource(source);
    } else if (key === 'explore') {
      void this.toggleExplore(source);
    }
    this.update({ menuRowUrl: '' });
  }

  /** 多选面板动作分发。面板与多选状态由这里统一收口。 */
  onBatchAction(key: string): void {
    if (key === 'enable') { void this.setEnabledForSelection(true); this.exitSelectionMode(); }
    else if (key === 'disable') { void this.setEnabledForSelection(false); this.exitSelectionMode(); }
    else if (key === 'explore_on') { void this.setExploreForSelection(true); this.exitSelectionMode(); }
    else if (key === 'explore_off') { void this.setExploreForSelection(false); this.exitSelectionMode(); }
    else if (key === 'group_add' || key === 'group_remove') {
      this.update({ promptText: '', promptAddGroup: key === 'group_add', batchPanelVisible: false });
      if (this.host !== undefined) { this.host.onOpenGroupPrompt(key === 'group_add'); }
    } else if (key === 'top') { void this.moveToEdge(Array.from(this.s.selectedUrls), true); this.exitSelectionMode(); }
    else if (key === 'bottom') { void this.moveToEdge(Array.from(this.s.selectedUrls), false); this.exitSelectionMode(); }
    else if (key === 'interval') { this.selectInterval(); this.update({ batchPanelVisible: false }); }
    else if (key === 'check') {
      this.update({ batchPanelVisible: false, checkTargetUrls: Array.from(this.s.selectedUrls), checkRunSheetVisible: true });
      this.exitSelectionMode();
    } else if (key === 'export') {
      void this.exportSelection();
      this.exitSelectionMode();
    }
    this.publish();
  }

  /** 更多菜单动作分发（导航 / 对话框经 host）。 */
  onSrcMoreSelect(key: string): void {
    if (key === 'divider') {
      return;
    } else if (key === 'groups') {
      this.update({
        groupManageSelected: new Set<string>(), groupManageSelectionMode: false,
        groupManageEditing: '', groupManageVisible: true
      });
    } else if (key === 'import_local') {
      void this.importFromLocalFile();
    } else if (key === 'import_qrcode') {
      this.importFromQrcode();
    } else if (key === 'import_online') {
      this.update({ importOnlineUrl: '' });
      if (this.host !== undefined) { this.host.onOpenOnlineImportDialog(); }
    } else if (key === 'group_by_domain') {
      this.update({ groupByDomain: !this.s.groupByDomain }, true);
    } else if (key === 'sort_manual') {
      this.update({ sortMode: '手动排序' }, true);
    } else if (key === 'sort_weight') {
      this.update({ sortMode: '权重排序' }, true);
    } else if (key === 'sort_name') {
      this.update({ sortMode: Strings.get('sort_by_name') }, true);
    } else if (key === 'sort_url') {
      this.update({ sortMode: 'URL 排序' }, true);
    } else if (key === 'sort_update') {
      this.update({ sortMode: '按更新时间排序' }, true);
    } else if (key === 'sort_response') {
      this.update({ sortMode: '按响应时间排序' }, true);
    } else if (key === 'sort_enabled') {
      this.update({ sortMode: '按启用状态排序' }, true);
    } else if (key === 'descending') {
      this.update({ sortDescending: !this.s.sortDescending }, true);
    }
  }

  // ---------- 分组名集合（页面渲染分组管理列表） ----------

  allGroupNames(): string[] {
    const set = new Set<string>();
    this.s.allSources.forEach((source: BookSource) => {
      (source.bookSourceGroup ?? '')
        .split(/[,;，；]/)
        .map((part: string) => part.trim())
        .filter((part: string) => part.length > 0)
        .forEach((part: string) => set.add(part));
    });
    const list: string[] = [];
    set.forEach((name: string) => list.push(name));
    return list.sort((a: string, b: string) => a.localeCompare(b, 'zh-Hans-CN'));
  }

  defaultFilterOptions(): string[] {
    const all: string[] = ['全部', '启用', '禁用', Strings.get('need_login'), '未分组', '发现已启用', '发现未启用'];
    const query = this.s.groupFilterQuery.trim().toLowerCase();
    if (query.length === 0) { return all; }
    return all.filter((option: string) => option.toLowerCase().includes(query));
  }

  otherFilterOptions(): string[] {
    const groups = this.allGroupNames();
    const query = this.s.groupFilterQuery.trim().toLowerCase();
    if (query.length === 0) { return groups; }
    return groups.filter((group: string) => group.toLowerCase().includes(query));
  }
}
