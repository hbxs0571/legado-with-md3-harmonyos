/**
 * 书架管理页状态容器（批5 状态容器方向，r459）。
 *
 * 上游：`ui/book/manage/BookshelfManageScreenViewModel.kt`（1136 行）——完整契约：
 * `BookshelfManageScreenExportConfig` 10 字段、`BookshelfManageScreenUiState` 19 字段、
 * 38 类 Intent、3 类 Effect，以及下载/换源/删除/移组/缓存/排序全部业务方法。
 *
 * 本地 `entry/src/main/ets/pages/BookshelfManagePage.ets`（2664 行）此前已有 291 行契约层
 * （`data/model/BookshelfManageState.ets`）+ uiState + 38 类 dispatch，但所有业务方法内联在
 * 页面 struct，直连 appContainer() 的仓储与 ChapterDownloadQueue，属容器化缺口。本容器按
 * r453–r458 已验证范式收口：权威状态整份回推（snapshot）、写操作走 dispatch、一次性外部
 * 效果走 host 回调。
 *
 * 边界（严格）：
 * - 进 VM：上游 ViewModel 的权威状态（UiState 19 字段 + 选中/搜索/分组/下载态/导出态）与
 *   全部纯业务方法（过滤、选中、排序、下载态判定、导出设置落盘、删除、移组、导出编排、
 *   换源状态、Effect 消费）。
 * - 留页面：所有 @Builder / openCustomDialog / picker / GroupEditorViewModel 容器 / 生命周期 /
 *   主题 @StorageProp / 菜单显隐（上游 Screen 的 remember）。这些通过 host 回调与 VM 协作。
 * - E-060：页面只读镜像 @State 字段，不写 struct 内读取 @State 的自定义 getter。
 */
import { Context } from '@kit.AbilityKit';
import { Book } from '../model/Book';
import { BookGroup } from '../model/BookGroup';
import { BookSource } from '../model/BookSource';
import { LocalBookRestorePlanner } from '../data/model/LocalBookRestorePlanner';
import { BookExporter, ExportTarget } from '../data/repository/BookExporter';
import { ExportBookService } from '../background/ExportBookService';
import {
  BookExportSettings, BookExportSettingsStore, defaultBookExportSettings, realAuthorOf as stripRealAuthor
} from '../data/repository/BookExportSettings';
import { ChapterDownloadQueue, DownloadState } from '../bookSource/ChapterDownloadQueue';
import { appContainer } from '../di/AppContainer';
import { Strings } from '../lib/Strings';
import {
  BookshelfManageUiState,
  ManageEffect,
  ManageEffectType,
  ManageIntent,
  ManageIntentType,
  emptyManageUiState,
  manageIntent
} from '../data/model/BookshelfManageState';

/** 上游 `R.string.no_group` =「未分组」（页面同值常量）。 */
const NO_GROUP_TEXT: string = '未分组';

/**
 * 容器整份回推的业务快照。页面同名镜像 @State，UI 只读字段、不写 getter（避开 E-060）。
 *
 * Set/Map 在 ArkTS 里必须整体替换才触发 @State 刷新，所以这里每次 patch 都新建，
 * 页面镜像收到后整体赋值。
 */
export interface BookshelfManageSnapshot {
  /** 上游 UiState 19 字段。 */
  uiState: BookshelfManageUiState;
  /** 选中键（对应上游 selectedBookUrls；页面镜像仍用 Set<string>）。 */
  selectedBookKeys: string[];
  /** 选择模式（上游 Screen 的 inSelectionMode）。 */
  selectionMode: boolean;
  /** 当前分组名；空串 = 全部。 */
  currentGroupName: string;
  /** 搜索关键字。 */
  searchKey: string;
  /** 搜索模式。 */
  isSearchMode: boolean;
  /** 每本书下载状态（整张 Map 换新才触发卡片刷新）。 */
  bookDownloadStates: Map<string, DownloadState>;
  /** 每本书导出提示文案。 */
  exportMsgByKey: Map<string, string>;
  /** 导出设置（上游 exportConfig 的本地落盘形态）。 */
  exportSettings: BookExportSettings;
  /** 导出目录与可写探测。 */
  exportFolderPath: string;
  exportFolderWritable: boolean;
  /** 待导出批次（选完目录后继续导出的那批书）。 */
  pendingExportBooks: Book[];
  /** 导出面板当前批次。 */
  exportBooks: Book[];
  /** 待删除键。 */
  pendingDeleteKeys: string[];
  /** 删除时是否连带删源文件。 */
  deleteOriginalFile: boolean;
  /** 选组面板预选组名。 */
  selectedGroupNames: string[];
  /** 选组面板正在编辑的书键。 */
  groupSelectBookKeys: string[];
}

/** 初始快照。各字段取页面原 @State 初值。 */
function emptyBookshelfManageSnapshot(): BookshelfManageSnapshot {
  return {
    uiState: emptyManageUiState(),
    selectedBookKeys: [],
    selectionMode: false,
    currentGroupName: '',
    searchKey: '',
    isSearchMode: false,
    bookDownloadStates: new Map<string, DownloadState>(),
    exportMsgByKey: new Map<string, string>(),
    exportSettings: defaultBookExportSettings(),
    exportFolderPath: '',
    exportFolderWritable: true,
    pendingExportBooks: [],
    exportBooks: [],
    pendingDeleteKeys: [],
    deleteOriginalFile: false,
    selectedGroupNames: [],
    groupSelectBookKeys: []
  };
}

/**
 * 宿主注入：Context 与页面/Index 提供的外部效果回调（函数类型属性语法，避开
 * arkts-no-untyped-obj-literals）。
 */
export interface BookshelfManageHost {
  getContext: () => Context | undefined;
  onLibraryChanged: () => Promise<void>;
  onReloadGroups: () => void;
  onUnavailableAction: (message: string) => void;
  onDownloadAll: (books: Book[]) => void;
  onDownloadSelected: (books: Book[]) => void;
  onClearSelectedCache: (books: Book[]) => void;
  onBatchChangeSource: (books: Book[]) => void;
  onOpenBookInfo: (book: Book) => void;
  onOpenChangeSource: (book: Book) => void;
  /** 批量换源进度框显隐（页面显隐态）。 */
  onChangeSourceStatus: (show: boolean) => void;
}

export class BookshelfManageViewModel {
  private snapshot: BookshelfManageSnapshot = emptyBookshelfManageSnapshot();
  /** Index 传入的全量书架与分组，经 attach 注入。 */
  private books: Book[] = [];
  private groups: BookGroup[] = [];
  private pendingEffects: ManageEffect[] = [];

  private stateSink: ((state: BookshelfManageSnapshot) => void) | undefined = undefined;
  private host: BookshelfManageHost | undefined = undefined;
  private disposed: boolean = false;

  constructor() {
  }

  bindStateSink(sink: (state: BookshelfManageSnapshot) => void): void {
    this.stateSink = sink;
    this.publish();
  }

  bindHost(host: BookshelfManageHost): void {
    this.host = host;
  }

  currentState(): BookshelfManageSnapshot {
    return this.snapshot;
  }

  /**
   * 页面注入全量书架与分组（onDidBuild 的 initialize / @Watch 变化时调用）。
   * 对齐上游 `Initialize(groupId)` 装载分组、书单、书源。
   */
  attach(books: Book[], groups: BookGroup[], groupName: string, deleteOriginal: boolean): void {
    this.books = books;
    this.groups = groups;
    const sources: BookSource[] = appContainer().bookSource.getAll();
    const groupSort = this.currentGroupSort();
    const groupId = this.currentGroupId();
    const next = this.nextState({
      groupId: groupId,
      groupName: groupName.length > 0 ? groupName : null,
      groupList: groups,
      books: books,
      bookSort: groupSort,
      bookSortOrder: 0,
      deleteBookOriginal: deleteOriginal,
      exportConfig: this.snapshot.exportSettings,
      bookSources: sources,
      selectedBookUrls: this.selectedUrlsFromKeys(),
      selectedBooks: this.selectedBooks()
    });
    this.patch({ uiState: next, currentGroupName: groupName, deleteOriginalFile: deleteOriginal });
    this.refreshDownloadStates();
  }

  /** 页面 aboutToDisappear：断开 sink/host。 */
  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.host = undefined;
  }

  /** 唯一直接赋值点。 */
  private publish(): void {
    if (this.stateSink !== undefined) {
      this.stateSink(this.snapshot);
    }
  }

  /** 局部更新 + 整份回推。 */
  private patch(p: Partial<BookshelfManageSnapshot>): void {
    const next: BookshelfManageSnapshot = {
      uiState: p.uiState !== undefined ? p.uiState : this.snapshot.uiState,
      selectedBookKeys: p.selectedBookKeys !== undefined ? p.selectedBookKeys : this.snapshot.selectedBookKeys,
      selectionMode: p.selectionMode !== undefined ? p.selectionMode : this.snapshot.selectionMode,
      currentGroupName: p.currentGroupName !== undefined ? p.currentGroupName : this.snapshot.currentGroupName,
      searchKey: p.searchKey !== undefined ? p.searchKey : this.snapshot.searchKey,
      isSearchMode: p.isSearchMode !== undefined ? p.isSearchMode : this.snapshot.isSearchMode,
      bookDownloadStates: p.bookDownloadStates !== undefined ? p.bookDownloadStates : this.snapshot.bookDownloadStates,
      exportMsgByKey: p.exportMsgByKey !== undefined ? p.exportMsgByKey : this.snapshot.exportMsgByKey,
      exportSettings: p.exportSettings !== undefined ? p.exportSettings : this.snapshot.exportSettings,
      exportFolderPath: p.exportFolderPath !== undefined ? p.exportFolderPath : this.snapshot.exportFolderPath,
      exportFolderWritable: p.exportFolderWritable !== undefined ? p.exportFolderWritable : this.snapshot.exportFolderWritable,
      pendingExportBooks: p.pendingExportBooks !== undefined ? p.pendingExportBooks : this.snapshot.pendingExportBooks,
      exportBooks: p.exportBooks !== undefined ? p.exportBooks : this.snapshot.exportBooks,
      pendingDeleteKeys: p.pendingDeleteKeys !== undefined ? p.pendingDeleteKeys : this.snapshot.pendingDeleteKeys,
      deleteOriginalFile: p.deleteOriginalFile !== undefined ? p.deleteOriginalFile : this.snapshot.deleteOriginalFile,
      selectedGroupNames: p.selectedGroupNames !== undefined ? p.selectedGroupNames : this.snapshot.selectedGroupNames,
      groupSelectBookKeys: p.groupSelectBookKeys !== undefined ? p.groupSelectBookKeys : this.snapshot.groupSelectBookKeys
    };
    this.snapshot = next;
    this.publish();
  }

  /** 整体换新 uiState 对象（ArkUI 才会认为 @State 变了）。 */
  private nextState(p: Partial<BookshelfManageUiState>): BookshelfManageUiState {
    const cur = this.snapshot.uiState;
    return {
      groupId: p.groupId !== undefined ? p.groupId : cur.groupId,
      groupName: p.groupName !== undefined ? p.groupName : cur.groupName,
      groupList: p.groupList !== undefined ? p.groupList : cur.groupList,
      books: p.books !== undefined ? p.books : cur.books,
      selectedBookUrls: p.selectedBookUrls !== undefined ? p.selectedBookUrls : cur.selectedBookUrls,
      selectedBooks: p.selectedBooks !== undefined ? p.selectedBooks : cur.selectedBooks,
      bookSort: p.bookSort !== undefined ? p.bookSort : cur.bookSort,
      bookSortOrder: p.bookSortOrder !== undefined ? p.bookSortOrder : cur.bookSortOrder,
      isDownloadRunning: p.isDownloadRunning !== undefined ? p.isDownloadRunning : cur.isDownloadRunning,
      isChangingSource: p.isChangingSource !== undefined ? p.isChangingSource : cur.isChangingSource,
      changeSourceProgress: p.changeSourceProgress !== undefined ? p.changeSourceProgress : cur.changeSourceProgress,
      changeSourceMessage: p.changeSourceMessage !== undefined ? p.changeSourceMessage : cur.changeSourceMessage,
      changeSourceError: p.changeSourceError !== undefined ? p.changeSourceError : cur.changeSourceError,
      batchChangePreviewItems: p.batchChangePreviewItems !== undefined ? p.batchChangePreviewItems : cur.batchChangePreviewItems,
      batchChangeOptions: p.batchChangeOptions !== undefined ? p.batchChangeOptions : cur.batchChangeOptions,
      cacheVersion: p.cacheVersion !== undefined ? p.cacheVersion : cur.cacheVersion,
      deleteBookOriginal: p.deleteBookOriginal !== undefined ? p.deleteBookOriginal : cur.deleteBookOriginal,
      exportConfig: p.exportConfig !== undefined ? p.exportConfig : cur.exportConfig,
      bookSources: p.bookSources !== undefined ? p.bookSources : cur.bookSources
    };
  }

  private getContext(): Context | undefined {
    return this.host !== undefined ? this.host.getContext() : undefined;
  }

  // ---------------------------------------------------------------- Intent 分派

  dispatch(intent: ManageIntent): void {
    if (this.disposed) { return; }
    switch (intent.type) {
      case ManageIntentType.Initialize:
        // 实际装载由页面 attach 完成；这里只补导出配置同步。
        this.patch({ uiState: this.nextState({ exportConfig: this.snapshot.exportSettings }) });
        break;
      case ManageIntentType.ChangeGroup:
        this.handleChangeGroup(intent.groupId ?? -1);
        break;
      case ManageIntentType.ToggleBookSelection: {
        const url = intent.bookUrl ?? '';
        if (url.length > 0) { this.toggleSelectionByUrl(url); }
        break;
      }
      case ManageIntentType.SelectVisibleBooks:
        this.handleSelectVisible(intent.visibleBookUrls ?? []);
        break;
      case ManageIntentType.InvertVisibleBooks:
        this.handleInvertVisible(intent.visibleBookUrls ?? []);
        break;
      case ManageIntentType.ClearBookSelection:
        this.clearSelection();
        break;
      case ManageIntentType.MoveBookOrder: {
        const from = intent.fromIndex ?? -1;
        const to = intent.toIndex ?? -1;
        if (from >= 0 && to >= 0) { void this.handleMoveBookOrder(from, to); }
        break;
      }
      case ManageIntentType.SetExportUseReplace:
        void this.patchExportSettings((draft: BookExportSettings) => { draft.exportUseReplace = intent.enabled === true; });
        break;
      case ManageIntentType.SetEnableCustomExport:
        void this.patchExportSettings((draft: BookExportSettings) => { draft.enableCustomExport = intent.enabled === true; });
        break;
      case ManageIntentType.SetExportNoChapterName:
        void this.patchExportSettings((draft: BookExportSettings) => { draft.exportNoChapterName = intent.enabled === true; });
        break;
      case ManageIntentType.SetExportToWebDav:
        void this.patchExportSettings((draft: BookExportSettings) => { draft.exportToWebDav = intent.enabled === true; });
        break;
      case ManageIntentType.SetExportPictureFile:
        void this.patchExportSettings((draft: BookExportSettings) => { draft.exportPictureFile = intent.enabled === true; });
        break;
      case ManageIntentType.SetParallelExportBook:
        void this.patchExportSettings((draft: BookExportSettings) => { draft.parallelExportBook = intent.enabled === true; });
        break;
      case ManageIntentType.SetExportType:
        void this.patchExportSettings((draft: BookExportSettings) => { draft.exportType = intent.exportTypeIndex ?? 0; });
        break;
      case ManageIntentType.SetExportCharset: {
        const charset = intent.charset ?? '';
        void this.patchExportSettings((draft: BookExportSettings) => { draft.exportCharset = charset.length > 0 ? charset : 'UTF-8'; });
        break;
      }
      case ManageIntentType.SetBookExportFileName: {
        const fileName = intent.fileName ?? '';
        void this.patchExportSettings((draft: BookExportSettings) => { draft.bookExportFileName = fileName; });
        break;
      }
      case ManageIntentType.SetEpisodeExportFileName: {
        const fileName = intent.fileName ?? '';
        void this.patchExportSettings((draft: BookExportSettings) => { draft.episodeExportFileName = fileName; });
        break;
      }
      case ManageIntentType.ClearCachesForBooks: {
        const urls = intent.bookUrls ?? [];
        if (urls.length > 0) {
          const targets = this.books.filter((book: Book) => urls.includes(this.bookKey(book)));
          if (this.host !== undefined) { this.host.onClearSelectedCache(targets); }
          this.bumpCacheVersion();
        }
        break;
      }
      case ManageIntentType.DeleteBooks: {
        const urls = intent.bookUrls ?? [];
        if (urls.length > 0) { void this.deleteBooksByUrl(urls, intent.deleteOriginal === true); }
        break;
      }
      case ManageIntentType.MoveBooksToGroup: {
        const urls = intent.bookUrls ?? [];
        const gid = intent.groupId ?? 0;
        if (urls.length > 0) { void this.moveBooksToGroupByUrl(urls, gid); }
        break;
      }
      case ManageIntentType.DownloadBooks: {
        const urls = intent.bookUrls ?? [];
        const targets = this.books.filter((book: Book) => urls.includes(this.bookKey(book)));
        if (targets.length > 0 && this.host !== undefined) { this.host.onDownloadSelected(targets); }
        break;
      }
      case ManageIntentType.StartDownloadForVisibleBooks:
        if (this.host !== undefined) { this.host.onDownloadAll(this.visibleBooks()); }
        break;
      case ManageIntentType.StopDownload:
        ChapterDownloadQueue.stop();
        this.refreshDownloadStates();
        break;
      case ManageIntentType.ToggleBookDownload: {
        const book = intent.book;
        if (book !== undefined) { this.toggleBookDownload(book); }
        break;
      }
      case ManageIntentType.OpenBookInfoPreview: {
        const book = intent.book;
        if (book !== undefined && this.host !== undefined) { this.host.onOpenBookInfo(book); }
        break;
      }
      case ManageIntentType.BatchChangeBookSource: {
        const urls = intent.bookUrls ?? [];
        const targets = this.books.filter((book: Book) => urls.includes(this.bookKey(book)));
        if (targets.length > 0) {
          this.patch({ uiState: this.nextState({ isChangingSource: true, changeSourceError: '', changeSourceProgress: '' }) });
          if (this.host !== undefined) {
            this.host.onChangeSourceStatus(true);
            this.host.onBatchChangeSource(targets);
          }
        }
        break;
      }
      case ManageIntentType.DismissChangeSourceStatus:
        this.patch({ uiState: this.nextState({ isChangingSource: false, changeSourceError: '', changeSourceProgress: '' }) });
        break;
      case ManageIntentType.DismissBatchChangePreview:
        this.patch({ uiState: this.nextState({ batchChangePreviewItems: [] }) });
        break;
      default:
        break;
    }
    this.consumeEffects();
  }

  /** 上游 3 类 Effect 的消费端（一次性，消费后清空）。 */
  private consumeEffects(): void {
    const effects = this.pendingEffects;
    this.pendingEffects = [];
    effects.forEach((effect: ManageEffect) => {
      if (effect.type === ManageEffectType.ShowMessage) {
        if (this.host !== undefined) { this.host.onUnavailableAction(effect.message); }
      } else if (effect.type === ManageEffectType.OpenBookInfo) {
        const book = this.books.find((item: Book) => this.bookKey(item) === effect.bookUrl);
        if (book !== undefined && this.host !== undefined) { this.host.onOpenBookInfo(book); }
      }
    });
  }

  private emitEffect(effect: ManageEffect): void {
    this.pendingEffects.push(effect);
  }

  private showMessage(message: string): void {
    this.emitEffect({ type: ManageEffectType.ShowMessage, bookUrl: '', message: message, name: '', author: '' });
  }

  /** 上游 cacheVersion：缓存变化 +1，驱动列表重算「已缓存 N/M 章」。 */
  private bumpCacheVersion(): void {
    this.patch({ uiState: this.nextState({ cacheVersion: this.snapshot.uiState.cacheVersion + 1 }) });
  }

  // ---------------------------------------------------------------- 分组 / 过滤

  private handleChangeGroup(groupId: number): void {
    let name = '';
    if (groupId > 0) {
      const group = this.groups.find((item: BookGroup) => item.groupId === groupId);
      name = group !== undefined ? group.groupName : '';
    } else if (groupId === appContainer().bookGroup.LOCAL_NONE_GROUP_ID) {
      name = appContainer().bookGroup.LOCAL_NONE_GROUP_NAME;
    }
    this.patch({
      currentGroupName: name,
      uiState: this.nextState({
        groupId: groupId,
        groupName: name.length > 0 ? name : null,
        bookSort: this.currentGroupSort()
      })
    });
  }

  private currentGroupSort(): number {
    const name = this.snapshot.currentGroupName;
    if (name.length === 0) { return -1; }
    const group = this.groups.find((item: BookGroup) => item.groupName === name);
    return group !== undefined ? group.bookSort : -1;
  }

  private currentGroupId(): number {
    const name = this.snapshot.currentGroupName;
    if (name.length === 0) { return -1; }
    const group = this.groups.find((item: BookGroup) => item.groupName === name);
    return group !== undefined ? group.groupId : -1;
  }

  /** 当前分组名（供页面 groupNameForId 复用同一口径）。 */
  groupNameForId(groupId: number): string {
    if (groupId === -1) { return ''; }
    if (groupId === appContainer().bookGroup.LOCAL_NONE_GROUP_ID) {
      return appContainer().bookGroup.LOCAL_NONE_GROUP_NAME;
    }
    const group = this.groups.find((item: BookGroup) => item.groupId === groupId);
    return group !== undefined ? group.groupName : '';
  }

  /** 设置当前分组名（页面 initialize effect 调用）。 */
  setCurrentGroupName(name: string): void {
    this.patch({ currentGroupName: name });
  }

  /** 设置搜索态（页面顶栏搜索图标调用）。 */
  setSearchMode(on: boolean): void {
    this.patch({ isSearchMode: on });
  }

  /** 设置搜索关键字（页面搜索框调用）。 */
  setSearchKey(key: string): void {
    this.patch({ searchKey: key });
  }

  private effectiveGroup(): string {
    const name = this.snapshot.currentGroupName;
    return name.length > 0 ? name : '全部';
  }

  /** 当前分组 + 搜索关键字过滤（4 字段忽略大小写，对齐上游 filteredBooks）。 */
  filteredBooks(): Book[] {
    const keyword = this.snapshot.searchKey.trim().toLowerCase();
    return this.books.filter((book: Book) => {
      let matchesGroup = this.effectiveGroup() === '全部';
      if (!matchesGroup) {
        matchesGroup = (book.groupNames ?? []).includes(this.snapshot.currentGroupName);
      }
      const matchesSearch = keyword.length === 0 ||
        book.title.toLowerCase().includes(keyword) ||
        this.stripAuthor(book).toLowerCase().includes(keyword) ||
        (book.originName ?? '').toLowerCase().includes(keyword) ||
        this.groupNameResolver(book).toLowerCase().includes(keyword);
      return matchesGroup && matchesSearch;
    });
  }

  visibleBooks(): Book[] {
    return this.filteredBooks();
  }

  pageTitle(): string {
    const name = this.snapshot.currentGroupName;
    return name.length > 0 && name !== '全部' ? name : '离线缓存';
  }

  groupOptions(): string[] {
    const names: string[] = ['全部'];
    this.groups.forEach((group: BookGroup) => {
      if (group.groupId > 0 && group.groupName.length > 0 && !names.includes(group.groupName)) {
        names.push(group.groupName);
      }
    });
    return names;
  }

  moveGroupOptions(): string[] {
    const names: string[] = ['无分组'];
    this.groups.forEach((group: BookGroup) => {
      if (group.groupId > 0 && group.groupName.length > 0 && !names.includes(group.groupName)) {
        names.push(group.groupName);
      }
    });
    return names;
  }

  groupNamesForSelection(): string[] {
    const names: string[] = [];
    this.groups.forEach((group: BookGroup) => {
      if (group.groupId > 0 && group.groupName.length > 0 && !names.includes(group.groupName)) {
        names.push(group.groupName);
      }
    });
    return names;
  }

  groupNameResolver(book: Book): string {
    const names = book.groupNames ?? [];
    if (names.length === 0) { return NO_GROUP_TEXT; }
    const alive = names.filter((name: string) =>
      this.groups.some((group: BookGroup) => group.groupName === name));
    return alive.length > 0 ? alive.join('、') : NO_GROUP_TEXT;
  }

  stripAuthor(book: Book): string {
    return stripRealAuthor(book.author);
  }

  groupLabelOf(book: Book): string {
    const names = book.groupNames ?? [];
    return names.length > 0 ? names.join('、') : '无分组';
  }

  sourceFileLabelOf(book: Book): string {
    const path = book.androidOriginalPath ?? '';
    if (path.length === 0) { return '本地文件'; }
    const parts = path.split('/');
    return parts[parts.length - 1];
  }

  // ---------------------------------------------------------------- 选中态

  /** 书目主键路径。 */
  bookKey(book: Book): string {
    return LocalBookRestorePlanner.bookUrlOf(book);
  }

  /** 复合键（url + id + 分组 + 私密标记），避免 ForEach 复用旧卡片。 */
  rowKey(book: Book): string {
    return this.bookKey(book) + '_' + book.id + '_' + (book.groupNames ?? []).join('、')
      + '_' + (book.isPrivate === true ? '1' : '0');
  }

  private selectedUrlsFromKeys(): string[] {
    const keys = new Set<string>(this.snapshot.selectedBookKeys);
    return this.books
      .filter((book: Book) => keys.has(this.rowKey(book)))
      .map((book: Book) => this.bookKey(book));
  }

  private toggleSelectionByUrl(bookUrl: string): void {
    const book = this.books.find((item: Book) => this.bookKey(item) === bookUrl);
    if (book !== undefined) { this.toggleBookSelection(book); }
  }

  isSelected(book: Book): boolean {
    return this.snapshot.selectedBookKeys.includes(this.rowKey(book));
  }

  toggleBookSelection(book: Book): void {
    const key = this.rowKey(book);
    const next = new Set<string>(this.snapshot.selectedBookKeys);
    if (next.has(key)) { next.delete(key); } else { next.add(key); }
    this.patch({ selectedBookKeys: Array.from(next), selectionMode: next.size > 0 });
    void this.resolveSelectedBooks();
  }

  private handleSelectVisible(urls: string[]): void {
    const next = new Set<string>(this.snapshot.selectedBookKeys);
    this.books.forEach((book: Book) => {
      if (urls.includes(this.bookKey(book))) { next.add(this.rowKey(book)); }
    });
    this.patch({ selectedBookKeys: Array.from(next), selectionMode: next.size > 0 });
    void this.resolveSelectedBooks();
  }

  private handleInvertVisible(urls: string[]): void {
    const next = new Set<string>(this.snapshot.selectedBookKeys);
    this.books.forEach((book: Book) => {
      if (!urls.includes(this.bookKey(book))) { return; }
      const key = this.rowKey(book);
      if (next.has(key)) { next.delete(key); } else { next.add(key); }
    });
    this.patch({ selectedBookKeys: Array.from(next), selectionMode: next.size > 0 });
    void this.resolveSelectedBooks();
  }

  selectAllVisible(): void {
    const next = new Set<string>(this.snapshot.selectedBookKeys);
    this.filteredBooks().forEach((book: Book) => next.add(this.rowKey(book)));
    this.patch({ selectedBookKeys: Array.from(next), selectionMode: next.size > 0 });
    void this.resolveSelectedBooks();
    this.consumeEffects();
  }

  invertVisibleSelection(): void {
    const next = new Set<string>(this.snapshot.selectedBookKeys);
    this.filteredBooks().forEach((book: Book) => {
      const key = this.rowKey(book);
      if (next.has(key)) { next.delete(key); } else { next.add(key); }
    });
    this.patch({ selectedBookKeys: Array.from(next), selectionMode: next.size > 0 });
    void this.resolveSelectedBooks();
    this.consumeEffects();
  }

  clearSelection(): void {
    this.patch({ selectedBookKeys: [], selectionMode: false });
  }

  /** 批量换源确认信号：清空选择。 */
  onBatchSourceConfirmSignal(): void {
    if (this.snapshot.selectedBookKeys.length > 0) { this.clearSelection(); }
  }

  selectedBooks(): Book[] {
    const urls = this.selectedUrlsFromKeys();
    if (urls.length === 0) { return []; }
    const preferred = this.snapshot.uiState.selectedBooks;
    if (preferred.length > 0) { return preferred; }
    const urlSet = new Set<string>(urls);
    return this.books.filter((book: Book) => urlSet.has(this.bookKey(book)));
  }

  /** 按 url 查库回填 selectedBooks，并剔除已不存在的书（对齐上游 resolveSelectedBooks）。 */
  private async resolveSelectedBooks(): Promise<void> {
    const urls = this.selectedUrlsFromKeys();
    if (urls.length === 0) {
      this.patch({ uiState: this.nextState({ selectedBooks: [], selectedBookUrls: [] }) });
      return;
    }
    const context = this.getContext();
    if (context === undefined) { return; }
    try {
      const found = await appContainer().book.getBooksByUrls(context, urls);
      const existing = new Set<string>(found.map((book: Book) => this.bookKey(book)));
      const keys = new Set<string>(this.snapshot.selectedBookKeys);
      const nextKeys = new Set<string>();
      keys.forEach((key: string) => {
        const hit = found.find((book: Book) => this.rowKey(book) === key);
        if (hit !== undefined) { nextKeys.add(key); }
      });
      this.patch({
        selectedBookKeys: Array.from(nextKeys),
        selectionMode: nextKeys.size > 0,
        uiState: this.nextState({ selectedBookUrls: Array.from(existing), selectedBooks: found })
      });
    } catch (error) {
      console.error(`回查选中书籍失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  selectionTitle(): string {
    const total = this.snapshot.selectedBookKeys.length;
    const inView = this.filteredBooks().filter((book: Book) => this.isSelected(book)).length;
    const outOfView = total - inView;
    if (outOfView > 0) {
      return `已选 ${total} 本（${outOfView} 本不在当前列表）`;
    }
    return `已选 ${total}/${this.filteredBooks().length}`;
  }

  /** 排序：手动排序 + 非搜索 + 非选择态才允许拖动（上游 canReorderBooks）。 */
  canReorderBooks(): boolean {
    return this.currentGroupSort() === 3 && !this.snapshot.isSearchMode
      && this.snapshot.selectedBookKeys.length === 0;
  }

  /** ArkUI insertIndex → 上游 toIndex 换算。 */
  dropReorder(fromIndex: number, insertIndex: number): void {
    const total = this.filteredBooks().length;
    if (fromIndex < 0 || fromIndex >= total || insertIndex < 0 || insertIndex > total) { return; }
    if (insertIndex === fromIndex || insertIndex === fromIndex + 1) { return; }
    const toIndex = insertIndex > fromIndex ? insertIndex - 1 : insertIndex;
    if (toIndex === fromIndex) { return; }
    void this.handleMoveBookOrder(fromIndex, toIndex);
  }

  private async handleMoveBookOrder(fromIndex: number, toIndex: number): Promise<void> {
    const context = this.getContext();
    if (context === undefined) { return; }
    const visible = this.visibleBooks();
    if (fromIndex >= visible.length || toIndex >= visible.length) { return; }
    const ordered = visible.slice();
    const moved = ordered.splice(fromIndex, 1)[0];
    if (moved === undefined) { return; }
    ordered.splice(toIndex, 0, moved);
    try {
      await appContainer().book.saveBookOrder(context, ordered, this.snapshot.uiState.bookSortOrder > 0);
      if (this.host !== undefined) { await this.host.onLibraryChanged(); }
    } catch (error) {
      this.showMessage('调整排序失败');
      this.consumeEffects();
    }
  }

  // ---------------------------------------------------------------- 下载态

  totalChapterNumOf(book: Book): number {
    const total = Number(book.chapterCount ?? '0');
    return Number.isFinite(total) && total > 0 ? Math.floor(total) : 0;
  }

  /** 已缓存章节数（读一次 cacheVersion 让 @State 依赖成立）。 */
  cacheCountOf(book: Book): number {
    if (this.snapshot.uiState.cacheVersion < 0) { return 0; }
    return appContainer().book.cachedChapterTitles(book).length;
  }

  downloadFailureTextOf(book: Book): string {
    const snapshot = ChapterDownloadQueue.snapshot(this.bookKey(book));
    if (snapshot.failed <= 0) { return ''; }
    return `缓存失败：${snapshot.failed} 章未下载成功`;
  }

  /** 把队列快照摊成每本书一个档位（整张 Map 换新）。 */
  refreshDownloadStates(): void {
    const next = new Map<string, DownloadState>();
    this.books.forEach((book: Book) => {
      const key = this.bookKey(book);
      const snapshot = ChapterDownloadQueue.snapshot(key);
      let state: DownloadState = 'idle';
      if (snapshot.total > 0) {
        if (snapshot.paused) {
          state = 'paused';
        } else if (snapshot.running > 0) {
          state = 'running';
        } else if (snapshot.done + snapshot.failed >= snapshot.total) {
          state = snapshot.failed > 0 ? 'failed' : 'done';
        } else {
          state = 'queued';
        }
      }
      next.set(key, state);
    });
    this.patch({ bookDownloadStates: next });
  }

  private downloadStateOf(book: Book): DownloadState {
    return this.snapshot.bookDownloadStates.get(this.bookKey(book)) ?? 'idle';
  }

  downloadStateLabelOf(book: Book): string {
    const state = this.downloadStateOf(book);
    if (state === 'queued') { return '排队中'; }
    if (state === 'running') { return '下载中'; }
    if (state === 'paused') { return Strings.get('download_paused'); }
    if (state === 'done') { return Strings.get('a11y_downloaded'); }
    if (state === 'failed') { return '失败'; }
    return Strings.get('a11y_not_downloaded');
  }

  isDownloadBusy(book: Book): boolean {
    const state = this.downloadStateOf(book);
    return state === 'queued' || state === 'running';
  }

  toggleBookDownload(book: Book): void {
    if (this.isDownloadBusy(book)) {
      ChapterDownloadQueue.stop(this.bookKey(book));
      this.refreshDownloadStates();
      return;
    }
    if (this.host !== undefined) { this.host.onDownloadSelected([book]); }
  }

  // ---------------------------------------------------------------- 删除 / 移组

  /** 删除框初值（页面请求时把全局 deleteBookOriginal 传进来）。 */
  prepareDelete(keys: string[], deleteOriginal: boolean): void {
    if (keys.length === 0) { return; }
    this.patch({
      pendingDeleteKeys: keys.slice(0),
      deleteOriginalFile: deleteOriginal,
      uiState: this.nextState({ deleteBookOriginal: deleteOriginal })
    });
  }

  setDeleteOriginal(on: boolean): void {
    this.patch({ deleteOriginalFile: on });
  }

  hasLocalBookIn(keys: string[]): boolean {
    return this.books.some((book: Book) => keys.includes(this.rowKey(book)) && book.isLocal);
  }

  async confirmDelete(): Promise<void> {
    const context = this.getContext();
    if (context === undefined) {
      this.showMessage('无法访问本地书架');
      this.consumeEffects();
      return;
    }
    const keys = this.snapshot.pendingDeleteKeys;
    const targets = this.books.filter((book: Book) => keys.includes(this.rowKey(book)));
    this.patch({ pendingDeleteKeys: [] });
    if (targets.length === 0) {
      this.clearSelection();
      return;
    }
    const removeSource = this.snapshot.deleteOriginalFile;
    try {
      await appContainer().book.deleteBooks(context, targets, removeSource);
      const settings = appContainer().otherSettings.get();
      settings.deleteBookOriginal = removeSource;
      await appContainer().otherSettings.save(context, settings);
      if (this.host !== undefined) { await this.host.onLibraryChanged(); }
      this.clearSelection();
      this.showMessage(`已删除 ${targets.length} 本书`);
    } catch (error) {
      this.showMessage('删除失败，请重试');
    }
    this.consumeEffects();
  }

  private async deleteBooksByUrl(urls: string[], deleteOriginal: boolean): Promise<void> {
    const context = this.getContext();
    if (context === undefined) { return; }
    const targets = this.books.filter((book: Book) => urls.includes(this.bookKey(book)));
    if (targets.length === 0) { return; }
    try {
      await appContainer().book.deleteBooks(context, targets, deleteOriginal);
      if (this.host !== undefined) { await this.host.onLibraryChanged(); }
      this.clearSelection();
      this.showMessage(`已删除 ${targets.length} 本书`);
    } catch (error) {
      this.showMessage('删除失败，请重试');
    }
    this.consumeEffects();
  }

  private async moveBooksToGroupByUrl(urls: string[], groupId: number): Promise<void> {
    const context = this.getContext();
    if (context === undefined) { return; }
    const group = this.groups.find((item: BookGroup) => item.groupId === groupId);
    const groupName = group !== undefined ? group.groupName : '';
    const targets = this.books.filter((book: Book) => urls.includes(this.bookKey(book)));
    if (targets.length === 0) { return; }
    try {
      await appContainer().book.setBooksGroup(context, targets.map((book: Book) => this.bookKey(book)), groupName);
      if (this.host !== undefined) { await this.host.onLibraryChanged(); }
      this.clearSelection();
      this.showMessage(groupName.length > 0 ? `已移入「${groupName}」` : '已移出分组');
    } catch (error) {
      this.showMessage('修改分组失败');
    }
    this.consumeEffects();
  }

  // ---------------------------------------------------------------- 选组面板

  /** 打开选组面板并算预选（上游 resolveSelectionGroupMask）。 */
  openGroupSelect(keys: string[]): void {
    if (keys.length === 0) { return; }
    const selected = this.books.filter((book: Book) => keys.includes(this.rowKey(book)));
    let preset: string[] = [];
    if (selected.length > 0) {
      const first = [...(selected[0].groupNames ?? [])].sort();
      const same = selected.every((book: Book) => {
        const names = [...(book.groupNames ?? [])].sort();
        return names.length === first.length && names.every((name: string, index: number) => name === first[index]);
      });
      preset = same ? first : [];
    }
    this.patch({ groupSelectBookKeys: keys.slice(0), selectedGroupNames: preset });
  }

  toggleGroupName(groupName: string): void {
    const current = this.snapshot.selectedGroupNames.slice(0);
    const index = current.indexOf(groupName);
    if (index >= 0) { current.splice(index, 1); } else { current.push(groupName); }
    this.patch({ selectedGroupNames: current });
  }

  isGroupNameSelected(groupName: string): boolean {
    return this.snapshot.selectedGroupNames.includes(groupName);
  }

  async applyGroupSelection(): Promise<void> {
    const context = this.getContext();
    if (context === undefined) {
      this.showMessage('无法访问本地书架');
      this.consumeEffects();
      return;
    }
    const keys = this.snapshot.groupSelectBookKeys;
    const names = this.snapshot.selectedGroupNames.slice(0);
    const targets = this.books.filter((book: Book) => keys.includes(this.rowKey(book)));
    if (targets.length === 0) { return; }
    try {
      await appContainer().book.setBooksGroups(context, targets.map((book: Book) => this.bookKey(book)), names);
      if (this.host !== undefined) { await this.host.onLibraryChanged(); }
      this.clearSelection();
      this.showMessage(names.length === 0
        ? `已移动 ${targets.length} 本到未分组`
        : `已移动 ${targets.length} 本到${names.join('、')}`);
    } catch (error) {
      this.showMessage('修改分组失败');
    }
    this.consumeEffects();
  }

  /** 分组改名/删除后同步「当前分组筛选」与「已选组名」（页面 GroupEditor 容器回调）。 */
  renameGroup(oldName: string, newName: string): void {
    let currentName = this.snapshot.currentGroupName;
    if (currentName === oldName) { currentName = newName; }
    const names = this.snapshot.selectedGroupNames.slice(0);
    const index = names.indexOf(oldName);
    if (index >= 0) { names[index] = newName; }
    this.patch({ currentGroupName: currentName, selectedGroupNames: names });
  }

  removeGroup(name: string): void {
    const currentName = this.snapshot.currentGroupName === name ? '' : this.snapshot.currentGroupName;
    const names = this.snapshot.selectedGroupNames.slice(0);
    const index = names.indexOf(name);
    if (index >= 0) { names.splice(index, 1); }
    this.patch({ currentGroupName: currentName, selectedGroupNames: names });
  }

  // ---------------------------------------------------------------- 导出设置 / 执行

  /** 读取导出设置与目录（页面 aboutToAppear 调用）。 */
  async loadExportSettings(): Promise<void> {
    const context = this.getContext();
    if (context === undefined) { return; }
    try {
      const settings = await BookExportSettingsStore.load(context);
      const folder = await BookExporter.loadFolder(context);
      const writable = folder.length === 0 ? true : BookExporter.canWriteInto(folder);
      this.patch({
        exportSettings: settings,
        exportFolderPath: folder,
        exportFolderWritable: writable,
        uiState: this.nextState({ exportConfig: settings })
      });
    } catch (error) {
      console.error(`[BookshelfManage] 导出设置读取失败: ${error}`);
    }
  }

  /** 目录选择器结果回填（页面 picker 回调调用）。 */
  async applyExportFolder(uri: string): Promise<boolean> {
    const context = this.getContext();
    if (context === undefined) { return false; }
    const writable = BookExporter.canWriteInto(uri);
    const path = writable ? uri : '';
    await BookExporter.saveFolder(context, path);
    this.patch({ exportFolderPath: path, exportFolderWritable: writable });
    if (!writable) {
      this.showMessage('这个目录应用写不进去，已忽略');
      this.consumeEffects();
    }
    return writable;
  }

  exportFolderSelected(): boolean {
    return this.snapshot.exportFolderPath.length > 0 && this.snapshot.exportFolderWritable;
  }

  isCustomEpubExportEnabled(): boolean {
    return this.snapshot.exportSettings.enableCustomExport && this.snapshot.exportSettings.exportType === 1;
  }

  async patchExportSettings(patch: (draft: BookExportSettings) => void): Promise<void> {
    const draft = BookExportSettingsStore.clone(this.snapshot.exportSettings);
    patch(draft);
    this.patch({ exportSettings: draft, uiState: this.nextState({ exportConfig: draft }) });
    const context = this.getContext();
    if (context === undefined) { return; }
    try {
      await BookExportSettingsStore.save(context, draft);
    } catch (error) {
      console.error(`[BookshelfManage] 导出设置保存失败: ${error}`);
    }
  }

  /** 导出入口三段判定（上游 startExportForBooks）。返回 true=需要弹目录选择层。 */
  async startExportForBooks(books: Book[]): Promise<boolean> {
    if (books.length === 0) { return false; }
    if (!this.exportFolderSelected()) {
      this.patch({ pendingExportBooks: books.slice(0) });
      return true;
    }
    if (books.length === 1 && this.isCustomEpubExportEnabled()) {
      // 单本自定义导出对话框由页面弹（携带 this 目标书）。
      return false;
    }
    const context = this.getContext();
    if (context === undefined) {
      this.showMessage('无法访问本地文件');
      this.consumeEffects();
      return false;
    }
    await this.exportBooksInOrder(context, books, false);
    return false;
  }

  /** 目录选择取消：把待办批次按兜底路径直接导出。 */
  async exportPendingAfterCancel(): Promise<void> {
    const waiting = this.snapshot.pendingExportBooks;
    this.patch({ pendingExportBooks: [] });
    if (waiting.length === 0) { return; }
    const context = this.getContext();
    if (context === undefined) { return; }
    await this.exportBooksInOrder(context, waiting, false);
  }

  /** 目录选完后继续导出：单本+自定义 → 页面弹框；否则逐本导出。返回是否需弹自定义框。 */
  async continueExportAfterFolder(writable: boolean): Promise<Book | undefined> {
    const pending = this.snapshot.pendingExportBooks;
    this.patch({ pendingExportBooks: [] });
    if (pending.length === 0) { return undefined; }
    if (writable && pending.length === 1 && this.isCustomEpubExportEnabled()) {
      return pending[0];
    }
    const context = this.getContext();
    if (context === undefined) { return undefined; }
    await this.exportBooksInOrder(context, pending, false);
    return undefined;
  }

  private exportTarget(): ExportTarget {
    return {
      settings: this.snapshot.exportSettings,
      folderPath: this.snapshot.exportFolderPath,
      folderWritable: this.snapshot.exportFolderWritable
    };
  }

  private putExportMsg(key: string, text: string): void {
    const next = new Map<string, string>(this.snapshot.exportMsgByKey);
    next.set(key, text);
    this.patch({ exportMsgByKey: next });
  }

  exportMsgOf(book: Book): string {
    return this.snapshot.exportMsgByKey.get(this.rowKey(book)) ?? '';
  }

  chapterCountHint(book: Book): number {
    const total = Number(book.chapterCount ?? '0');
    return Number.isFinite(total) && total > 0 ? Math.floor(total) : 1;
  }

  openExportSheet(books: Book[]): void {
    if (books.length === 0) {
      this.showMessage('当前没有可导出的书籍');
      this.consumeEffects();
      return;
    }
    this.patch({ exportBooks: books.slice(0), exportMsgByKey: new Map<string, string>() });
  }

  private async exportBooksInOrder(context: Context, books: Book[], segmented: boolean,
    scopeSpec: string = '', chaptersPerVolume: number = 1): Promise<void> {
    const target = this.exportTarget();
    const total = books.length;
    await ExportBookService.start(context);
    try {
      for (let i = 0; i < total; i++) {
        const book = books[i];
        if (book === undefined) { continue; }
        const key = this.rowKey(book);
        this.putExportMsg(key, `第 ${i + 1} / 共 ${total} 本，正在导出…`);
        await ExportBookService.updateProgress(book.title, i + 1, total);
        let message = '已导出';
        try {
          if (segmented) {
            const written = await BookExporter.exportSegmented(context, book, scopeSpec, chaptersPerVolume, target);
            message = written === 0 ? '已取消' : `已导出 ${written} 卷`;
          } else {
            message = await BookExporter.exportOne(context, book, target);
          }
        } catch (error) {
          message = error instanceof Error ? `导出失败：${error.message}` : '导出失败';
        }
        this.putExportMsg(key, message);
        ExportBookService.notifyBookExported(this.bookKey(book));
      }
    } finally {
      await ExportBookService.stop();
    }
  }

  /** 自定义导出正则校验（上游 verificationField）。 */
  isValidScopeSpec(text: string): boolean {
    return new RegExp('^\\d+(-\\d+)?(,\\d+(-\\d+)?)*$').test(text);
  }

  /** 确认自定义导出：全本普通 EPUB / 按范围分段。scopeError 非空时返回错误文案。 */
  async confirmCustomExport(book: Book | undefined, allChapter: boolean, scopeInput: string,
    volumeSizeInput: string, fileNameInput: string): Promise<string> {
    if (book === undefined) { return ''; }
    const context = this.getContext();
    if (context === undefined) { return '无法访问本地文件'; }
    if (allChapter) {
      await this.exportBooksInOrder(context, [book], false);
      return '';
    }
    const scopeSpec = scopeInput.trim();
    if (!this.isValidScopeSpec(scopeSpec)) { return Strings.get('error_scope_input'); }
    const fileName = fileNameInput.trim();
    if (fileName.length > 0) {
      await this.patchExportSettings((draft: BookExportSettings) => { draft.episodeExportFileName = fileName; });
    }
    const size = Math.floor(Number(volumeSizeInput));
    await this.exportBooksInOrder(context, [book], true, scopeSpec,
      Number.isFinite(size) && size >= 1 ? size : 1);
    return '';
  }

  // ---------------------------------------------------------------- 菜单动作分派

  /** 选择态菜单动作（上游 handleSelectionAction）。返回是否要由页面弹二次确认框。 */
  handleSelectionAction(key: string): boolean {
    if (key === 'select_all') {
      this.dispatch(manageIntent(ManageIntentType.SelectVisibleBooks,
        { visibleBookUrls: this.visibleBooks().map((book: Book) => this.bookKey(book)) }));
    } else if (key === 'invert') {
      this.dispatch(manageIntent(ManageIntentType.InvertVisibleBooks,
        { visibleBookUrls: this.visibleBooks().map((book: Book) => this.bookKey(book)) }));
    } else if (key === 'move_group') {
      this.openGroupSelect(this.selectedBooks().map((book: Book) => this.rowKey(book)));
    } else if (key === 'batch_change_source') {
      const targets = this.selectedBooks();
      if (targets.length > 0 && this.host !== undefined) { this.host.onBatchChangeSource(targets); }
    } else if (key === 'download_selected') {
      return true;
    } else if (key === 'export_selected') {
      this.openExportSheet(this.selectedBooks());
    } else if (key === 'clear_cache') {
      const targets = this.selectedBooks();
      if (targets.length > 0 && this.host !== undefined) { this.host.onClearSelectedCache(targets); }
      this.bumpCacheVersion();
      this.consumeEffects();
    } else if (key === 'delete') {
      this.prepareDelete(this.selectedBooks().map((book: Book) => this.rowKey(book)),
        appContainer().otherSettings.get().deleteBookOriginal);
    }
    return false;
  }
}
