/**
 * 缓存管理页状态容器（阶段B 状态容器方向，r460）。
 *
 * 上游：`ui/book/cache/manage/BookCacheManageViewModel.kt`（892 行）——完整契约：
 * `BookCacheManageUiState` 9 字段、`BookCacheBookItem` 12 字段、`BookCacheChapterItem`
 * 10 字段、11 类 Intent、1 类 Effect（ShowMessage），以及扫盘统计、排序、下载编排、
 * 删缓存、私密脱敏、2 秒节拍刷新等全部业务方法。
 *
 * 本地 `entry/src/main/ets/pages/ProfileSubPages.ets` 的 `CacheManagementPage`
 * 此前已有契约层 `data/model/CacheManageContract.ets` + uiState + dispatch，但所有
 * 业务方法内联在页面 struct、直连 appContainer() 与 ChapterDownloadQueue，属容器化缺口。
 * 本容器照 r453–r459 已验证范式收口：权威状态整份回推（snapshot）、写操作走 dispatch、
 * 一次性外部效果走 host 回调。
 *
 * 边界（严格）：
 * - 进 VM：上游 ViewModel 的权威状态（UiState 9 字段 + cacheStats + 搜索/分组/章节缓存）
 *   与全部纯业务方法（扫盘、过滤、排序、下载编排、删缓存、私密脱敏、Effect、定时刷新）。
 * - 留页面：所有 @Builder / openCustomDialog / 折叠动画 / 惰性行数据源 / 主题 @StorageProp /
 *   菜单显隐（上游 Screen 的 remember）。这些通过 host 回调与 VM 协作。
 * - E-060：页面只读镜像 @State 字段，不写 struct 内读取 @State 的自定义 getter。
 */
import { Context } from '@kit.AbilityKit';
import { Book, BookChapter } from '../model/Book';
import { BookGroup } from '../model/BookGroup';
import { BookCacheStat, cacheHasDownloadTask } from '../data/repository/CacheStatsRepository';
import { ChapterDownloadQueue } from '../bookSource/ChapterDownloadQueue';
import { LocalBookRestorePlanner } from '../data/model/LocalBookRestorePlanner';
import { isPrivateBook } from '../data/repository/PrivateAccessRepository';
import { appContainer } from '../di/AppContainer';
import {
  BookCacheBookItem,
  BookCacheChapterItem,
  BookCacheManageUiState,
  CacheManageIntent,
  cacheManageIntent,
  buildCacheDownloadSummary,
  CACHE_DOWNLOAD_BATCH_SIZE,
  CACHE_STATUS_REFRESH_INTERVAL_MS
} from '../data/model/CacheManageContract';

/** 分组筛选项：-1 = 全部分组、-2 = 网络未分组（对齐上游 BookGroup.IdAll / IdNetNone）。 */
const CACHE_GROUP_ID_ALL: number = -1;
const CACHE_GROUP_ID_NET_NONE: number = -2;

/**
 * 容器整份回推的业务快照。页面同名镜像 @State，UI 只读字段、不写 getter（避开 E-060）。
 *
 * Map 在 ArkTS 里必须整体替换才触发 @State 刷新，所以每次 patch 都新建，页面镜像整体赋值。
 */
export interface CacheManageSnapshot {
  /** 上游 UiState 9 字段。 */
  uiState: BookCacheManageUiState;
  /** 书卡的 imported / sizeBytes 两项（上游 BookCacheBookItem 里没有，只影响卡片文案）。 */
  cacheStats: Map<string, BookCacheStat>;
  /** 上游 Screen 本地态：搜索模式与关键字。 */
  showSearch: boolean;
  searchQuery: string;
  /** 上游 Screen 本地态：selectedGroupId。 */
  selectedGroupId: number;
}

/** 初始快照。各字段取页面原 @State 初值。 */
function emptyCacheManageSnapshot(): CacheManageSnapshot {
  return {
    uiState: new BookCacheManageUiState(),
    cacheStats: new Map<string, BookCacheStat>(),
    showSearch: false,
    searchQuery: '',
    selectedGroupId: CACHE_GROUP_ID_ALL
  };
}

/**
 * 宿主注入：Context 与页面提供的外部效果回调（函数类型属性语法，避开
 * arkts-no-untyped-obj-literals）。
 */
export interface CacheManageHost {
  getContext: () => Context | undefined;
  /** Effect ShowMessage → 页面级提示条。 */
  onUnavailableAction: (message: string) => void;
  /** VM 权威状态变化后通知页面重算惰性行数组（页面侧 animateTo + setRows）。 */
  onRowsChanged: () => void;
}

export class CacheManageViewModel {
  private snapshot: CacheManageSnapshot = emptyCacheManageSnapshot();
  /** Index 传入的全量书架与分组，经 attach 注入。 */
  private books: Book[] = [];
  private groups: BookGroup[] = [];
  /** bookUrl → Book：契约里的书项不带 Book 原对象，取原对象靠这张表。 */
  private bookByUrl: Map<string, Book> = new Map<string, Book>();
  /** 已展开书籍的原始章节行（页面渲染只认 uiState.chaptersByBookUrl）。 */
  private chapterRowsByBook: Map<string, BookChapter[]> = new Map<string, BookChapter[]>();
  /** 队列变化订阅（上游 downloadStateFlow / queueChangedFlow 两条的合并落点）。 */
  private downloadUnsubscribe: (() => void) | undefined = undefined;
  /** 2 秒节拍定时器与积压的待刷新书单。 */
  private statusRefreshTimer: number = -1;
  private pendingRefreshBookUrls: Set<string> = new Set<string>();
  /** 上游 initialize() 只跑一次，本地防连点并发扫盘。 */
  private refreshInFlight: boolean = false;

  private stateSink: ((state: CacheManageSnapshot) => void) | undefined = undefined;
  private host: CacheManageHost | undefined = undefined;
  private disposed: boolean = false;

  constructor() {
  }

  bindStateSink(sink: (state: CacheManageSnapshot) => void): void {
    this.stateSink = sink;
    this.publish();
  }

  bindHost(host: CacheManageHost): void {
    this.host = host;
  }

  currentState(): CacheManageSnapshot {
    return this.snapshot;
  }

  /**
   * 页面注入全量书架与分组并启动（aboutToAppear 调一次）。对齐上游
   * `LaunchedEffect(Unit) { onIntent(Initialize) }` + `downloadStateFlow` 订阅 +
   * `while (isActive) { delay(...); flush() }` 节拍。
   */
  attach(books: Book[], groups: BookGroup[]): void {
    this.books = books;
    this.groups = groups;
    this.rebuildBookIndex();
    this.onGroupsChanged();
    this.dispatch(cacheManageIntent('Initialize'));
    this.startStatusRefreshTimer();
    this.subscribeDownloads();
  }

  /** @Prop books 变化：替换书单、重建索引、整表重载（对齐原页面 onBooksChanged）。 */
  updateBooks(books: Book[]): void {
    this.books = books;
    this.rebuildBookIndex();
    this.reloadAll(false);
  }

  /** @Prop groups 变化：只更新可选分组名（对齐原页面 onGroupsChanged）。 */
  updateGroups(groups: BookGroup[]): void {
    this.groups = groups;
    this.onGroupsChanged();
  }

  /** 供页面删除确认框取原文的 bookUrl。 */
  bookKeyOf(book: Book): string {
    return this.bookKey(book);
  }

  /** 供页面删除确认框按 bookUrl 取原书对象。 */
  bookOf(bookUrl: string): Book | undefined {
    return this.bookByUrl.get(bookUrl);
  }

  /** 供页面书卡判断是否为在线书。 */
  isOnlineBook(bookUrl: string): boolean {
    const book = this.bookByUrl.get(bookUrl);
    return book !== undefined && appContainer().book.isOnlineBook(book) === true;
  }

  /**
   * 供章节行渲染取已算好的章节项（行渲染不该重算，isChapterCached 要读文件）。
   * 未命中时返回一条只带 chapterUrl 的空项。
   */
  chapterItemOfUrl(bookUrl: string, chapterUrl: string): BookCacheChapterItem {
    const chapters = this.snapshot.uiState.chaptersByBookUrl.get(bookUrl);
    if (chapters !== undefined) {
      const found = chapters.find((item: BookCacheChapterItem) => item.chapterUrl === chapterUrl);
      if (found !== undefined) {
        return found;
      }
    }
    const empty = new BookCacheChapterItem();
    empty.chapterUrl = chapterUrl;
    return empty;
  }

  /** 供页面把章节行 URL 换成 index（章节下载 Intent 用 index）。 */
  chapterIndexOf(bookUrl: string, chapterUrl: string): number {
    const found = this.chapterRowsOf(bookUrl).find((row: BookChapter) => row.url === chapterUrl);
    return found !== undefined ? found.index : -1;
  }

  /** 页面 aboutToDisappear：断开 sink/host、退订、停表。 */
  dispose(): void {
    this.disposed = true;
    this.unsubscribeDownloads();
    this.stopStatusRefreshTimer();
    this.stateSink = undefined;
    this.host = undefined;
  }

  /** 上游 flowBooks()：书架 @Prop 变了就重建索引并整表重载。 */
  onBooksChanged(): void {
    this.rebuildBookIndex();
    this.reloadAll(false);
  }

  /** 上游 flowSelectableGroups()：只留 groupId > 0。 */
  onGroupsChanged(): void {
    const names: string[] = [];
    for (const group of this.groups) {
      if (group.groupId > 0) {
        names.push(group.groupName);
      }
    }
    this.updateUiState((state: BookCacheManageUiState) => {
      state.groups = names;
    });
  }

  /** 上游 Screen 本地态写入口（搜索/分组选择会影响 visibleItems，写完通知页面重算行）。 */
  setSearchMode(on: boolean): void {
    this.patch({ showSearch: on });
    if (!on) {
      this.setSearchQuery('');
    }
  }

  setSearchQuery(query: string): void {
    this.patch({ searchQuery: query });
    this.notifyRowsChanged();
  }

  setSelectedGroupId(groupId: number): void {
    this.patch({ selectedGroupId: groupId });
    this.notifyRowsChanged();
  }

  /** 订阅队列变化：只登记待刷新，由 2 秒节拍统一 flush。 */
  private subscribeDownloads(): void {
    if (this.downloadUnsubscribe !== undefined) {
      return;
    }
    this.downloadUnsubscribe = ChapterDownloadQueue.subscribe(() => {
      this.scheduleRuntimeStatusRefresh();
    });
  }

  private unsubscribeDownloads(): void {
    if (this.downloadUnsubscribe !== undefined) {
      this.downloadUnsubscribe();
      this.downloadUnsubscribe = undefined;
    }
  }

  /** 起 2 秒节拍（上游 initialize() 里那条 while (isActive)）。 */
  private startStatusRefreshTimer(): void {
    if (this.statusRefreshTimer >= 0) {
      return;
    }
    this.statusRefreshTimer = setInterval(() => {
      this.flushRuntimeStatusRefresh();
    }, CACHE_STATUS_REFRESH_INTERVAL_MS);
  }

  private stopStatusRefreshTimer(): void {
    if (this.statusRefreshTimer >= 0) {
      clearInterval(this.statusRefreshTimer);
      this.statusRefreshTimer = -1;
    }
  }

  /** 只登记，不立即重算。 */
  private scheduleRuntimeStatusRefresh(bookUrl: string = ''): void {
    if (bookUrl.length > 0) {
      this.pendingRefreshBookUrls.add(bookUrl);
      return;
    }
    // 队列快照不带具体书时按「全部在册书籍」处理，与上游 refreshAllRuntimeDownloadStatuses 同义。
    for (const book of this.books) {
      this.pendingRefreshBookUrls.add(this.bookKey(book));
    }
  }

  /** 把积压的书单一次性重算；有具体书单时不重排（避免下载中列表项频繁挪动）。 */
  private flushRuntimeStatusRefresh(): void {
    const bookUrls: string[] = [];
    this.pendingRefreshBookUrls.forEach((url: string) => bookUrls.push(url));
    this.pendingRefreshBookUrls.clear();
    if (bookUrls.length > 0) {
      this.updateRuntimeStatuses(bookUrls, false);
      return;
    }
    // 没有具体书单也要刷一次汇总（上游 pendingDownloadSummaryRefresh 的作用）。
    this.updateUiState((state: BookCacheManageUiState) => {
      state.downloadSummary = buildCacheDownloadSummary(state.shelfBooks.concat(state.notShelfBooks));
      state.hasPausedDownloads = ChapterDownloadQueue.hasPausedDownloads();
      state.version = state.version + 1;
    });
  }

  /** 11 类动作的唯一入口，分支顺序与上游 onIntent（BookCacheManageViewModel.kt:133-158）一致。 */
  dispatch(intent: CacheManageIntent): void {
    switch (intent.kind) {
      case 'Initialize':
        this.reloadAll(false);
        break;
      case 'Refresh':
        this.updateUiState((state: BookCacheManageUiState) => { state.isLoading = true; });
        this.reloadAll(true);
        break;
      case 'StartAllDownloads':
        this.startAllDownloads();
        break;
      case 'StopAllDownloads':
        this.stopAllDownloads();
        break;
      case 'StartBookDownload':
        this.startBookDownload(intent.bookUrl);
        break;
      case 'StopBookDownload':
        this.stopBookDownload(intent.bookUrl);
        break;
      case 'ToggleBookExpanded':
        this.toggleBookExpanded(intent.bookUrl);
        break;
      case 'DeleteBookCache':
        this.deleteBookCache(intent.bookUrl);
        break;
      case 'DownloadChapter':
        this.downloadChapter(intent.bookUrl, intent.chapterIndex);
        break;
      case 'StopChapterDownload':
        this.stopChapterDownload(intent.bookUrl, intent.chapterIndex);
        break;
      case 'DeleteChapterCache':
        this.deleteChapterCache(intent.bookUrl, intent.chapterUrl, intent.chapterTitle, intent.chapterIndex);
        break;
      default:
        break;
    }
  }

  /** 上游 effects 的唯一一类 ShowMessage。 */
  private emit(message: string): void {
    if (this.host !== undefined) {
      this.host.onUnavailableAction(message);
    }
  }

  /** 通知页面重算惰性行数组（页面侧 animateTo + setRows）。 */
  private notifyRowsChanged(): void {
    if (this.host !== undefined) {
      this.host.onRowsChanged();
    }
  }

  private publish(): void {
    if (this.stateSink !== undefined) {
      this.stateSink(this.snapshot);
    }
  }

  /** 局部更新 + 整份回推。 */
  private patch(p: Partial<CacheManageSnapshot>): void {
    const next: CacheManageSnapshot = {
      uiState: p.uiState !== undefined ? p.uiState : this.snapshot.uiState,
      cacheStats: p.cacheStats !== undefined ? p.cacheStats : this.snapshot.cacheStats,
      showSearch: p.showSearch !== undefined ? p.showSearch : this.snapshot.showSearch,
      searchQuery: p.searchQuery !== undefined ? p.searchQuery : this.snapshot.searchQuery,
      selectedGroupId: p.selectedGroupId !== undefined ? p.selectedGroupId : this.snapshot.selectedGroupId
    };
    this.snapshot = next;
    this.publish();
  }

  /**
   * 整体替换 uiState（ArkTS 的 @State 只跟踪一层，就地改字段不触发重绘）。
   * 每次替换把 version 自增，视图侧据此判断「这是新的一份状态」。
   */
  private updateUiState(mutator: (state: BookCacheManageUiState) => void): void {
    const next = new BookCacheManageUiState();
    next.isLoading = this.snapshot.uiState.isLoading;
    next.shelfBooks = this.snapshot.uiState.shelfBooks;
    next.notShelfBooks = this.snapshot.uiState.notShelfBooks;
    next.groups = this.snapshot.uiState.groups;
    next.expandedBookUrls = this.snapshot.uiState.expandedBookUrls;
    next.chaptersByBookUrl = this.snapshot.uiState.chaptersByBookUrl;
    next.downloadSummary = this.snapshot.uiState.downloadSummary;
    next.hasPausedDownloads = this.snapshot.uiState.hasPausedDownloads;
    next.version = this.snapshot.uiState.version;
    mutator(next);
    this.patch({ uiState: next });
  }

  private getContext(): Context | undefined {
    return this.host !== undefined ? this.host.getContext() : undefined;
  }

  private rebuildBookIndex(): void {
    const index = new Map<string, Book>();
    for (const book of this.books) {
      index.set(this.bookKey(book), book);
    }
    this.bookByUrl = index;
  }

  private bookKey(book: Book): string {
    return LocalBookRestorePlanner.bookUrlOf(book);
  }

  statOf(bookUrl: string): BookCacheStat | undefined {
    return this.snapshot.cacheStats.get(bookUrl);
  }

  /**
   * 上游 reloadAll（BookCacheManageViewModel.kt:227-274）：扫统计 → 逐本建项 → 过滤 →
   * 排序 → 只保留仍在列表里的展开书 → 为它们重建章节项 → 落 UiState。
   */
  private async reloadAll(force: boolean): Promise<void> {
    if (this.refreshInFlight) {
      return;
    }
    const context = this.getContext();
    if (context === undefined) {
      this.updateUiState((state: BookCacheManageUiState) => { state.isLoading = false; });
      return;
    }
    this.refreshInFlight = true;
    try {
      const stats = await appContainer().cacheStats.load(context, this.books);
      this.patch({ cacheStats: stats });
      const items = this.sortedItems(this.buildItems());
      const present: Set<string> = new Set<string>();
      for (const item of items) {
        present.add(item.bookUrl);
      }
      const retainedExpanded: string[] = [];
      for (const url of this.snapshot.uiState.expandedBookUrls) {
        if (present.has(url)) {
          retainedExpanded.push(url);
        }
      }
      const chaptersByBookUrl = new Map<string, BookCacheChapterItem[]>();
      for (const url of retainedExpanded) {
        const rows = this.chapterRowsByBook.get(url);
        if (rows !== undefined) {
          chaptersByBookUrl.set(url, rows.map((chapter: BookChapter) => this.chapterItemOf(url, chapter)));
        }
      }
      const shelf: BookCacheBookItem[] = [];
      const notShelf: BookCacheBookItem[] = [];
      for (const item of items) {
        if (item.isNotShelf) {
          notShelf.push(item);
        } else {
          shelf.push(item);
        }
      }
      const summary = buildCacheDownloadSummary(items);
      const paused = ChapterDownloadQueue.hasPausedDownloads();
      this.updateUiState((state: BookCacheManageUiState) => {
        state.isLoading = false;
        state.shelfBooks = shelf;
        state.notShelfBooks = notShelf;
        state.expandedBookUrls = retainedExpanded;
        state.chaptersByBookUrl = chaptersByBookUrl;
        state.downloadSummary = summary;
        state.hasPausedDownloads = paused;
        state.version = state.version + 1;
      });
      this.notifyRowsChanged();
      // 展开过但还没取到章节的书，补一次目录（等价上游 buildChapterItems）。
      for (const url of retainedExpanded) {
        if (this.chapterRowsByBook.get(url) === undefined) {
          this.loadChapterRows(url);
        }
      }
    } catch (_error) {
      this.emit('缓存统计读取失败');
    }
    this.refreshInFlight = false;
  }

  /** 只重算一本书（删除缓存后用，避免整表扫盘）。 */
  private async reloadBook(bookUrl: string): Promise<void> {
    const context = this.getContext();
    const book = this.bookByUrl.get(bookUrl);
    if (context === undefined || book === undefined) {
      return;
    }
    try {
      const next = new Map<string, BookCacheStat>(this.snapshot.cacheStats);
      next.set(bookUrl, appContainer().cacheStats.statOf(context, book));
      this.patch({ cacheStats: next });
      this.rebuildSections(true);
    } catch (_error) {
      this.emit('缓存统计读取失败');
    }
  }

  /** 逐本建项，shouldShowItem 不通过的跳过（上游 :457-478）。 */
  private buildItems(): BookCacheBookItem[] {
    const items: BookCacheBookItem[] = [];
    for (const book of this.books) {
      const item = this.buildBookItem(book);
      if (item !== undefined) {
        items.push(item);
      }
    }
    return items;
  }

  /** shouldShowItem 只有三项：cachedFileCount > 0 || hasDownloadTask || errorCount > 0。 */
  private buildBookItem(book: Book): BookCacheBookItem | undefined {
    const key = this.bookKey(book);
    const stat = this.snapshot.cacheStats.get(key);
    if (stat === undefined) {
      return undefined;
    }
    if (stat.cachedFileCount <= 0 && !cacheHasDownloadTask(stat) && stat.errorCount <= 0) {
      return undefined;
    }
    const item = new BookCacheBookItem();
    item.bookUrl = key;
    item.name = stat.name;
    item.author = stat.author;
    item.totalCount = stat.totalCount;
    item.cachedCount = stat.cachedCount;
    item.cachedFileCount = stat.cachedFileCount;
    item.waitingCount = stat.waitingCount;
    item.downloadingCount = stat.downloadingCount;
    item.pausedCount = stat.pausedCount;
    item.errorCount = stat.errorCount;
    item.isNotShelf = stat.isNotShelf;
    // 上游 group: Long 是位掩码；本地统计里存的是分组名数组，转成掩码。
    item.group = appContainer().bookGroup.maskFromNames(stat.group);
    return item;
  }

  /** 上游 sortBookCacheItems 四级排序（FIFO → 有任务优先 → 已缓存多优先 → 书名升序）。 */
  private sortedItems(items: BookCacheBookItem[]): BookCacheBookItem[] {
    const order = ChapterDownloadQueue.explicitDownloadOrder();
    const orderIndex: Map<string, number> = new Map<string, number>();
    for (let index = 0; index < order.length; index++) {
      if (!orderIndex.has(order[index])) {
        orderIndex.set(order[index], index);
      }
    }
    return items.slice(0).sort((left: BookCacheBookItem, right: BookCacheBookItem) => {
      const leftOrder = orderIndex.has(left.bookUrl) ? orderIndex.get(left.bookUrl) as number : Number.MAX_SAFE_INTEGER;
      const rightOrder = orderIndex.has(right.bookUrl) ? orderIndex.get(right.bookUrl) as number : Number.MAX_SAFE_INTEGER;
      if (leftOrder !== rightOrder) {
        return leftOrder - rightOrder;
      }
      const leftTask = (left.waitingCount > 0 || left.downloadingCount > 0 || left.pausedCount > 0) ? 1 : 0;
      const rightTask = (right.waitingCount > 0 || right.downloadingCount > 0 || right.pausedCount > 0) ? 1 : 0;
      if (leftTask !== rightTask) {
        return rightTask - leftTask;
      }
      if (left.cachedCount !== right.cachedCount) {
        return right.cachedCount - left.cachedCount;
      }
      return left.name.localeCompare(right.name);
    });
  }

  /** 上游 filteredBooks（BookCacheManageScreen.kt:104-134）：分组三分支 + 书名/作者包含。 */
  visibleItems(): BookCacheBookItem[] {
    const query = this.snapshot.searchQuery.trim().toLowerCase();
    const selected = this.snapshot.selectedGroupId;
    const all = this.snapshot.uiState.shelfBooks.concat(this.snapshot.uiState.notShelfBooks);
    return all.filter((item: BookCacheBookItem) => {
      if (selected === CACHE_GROUP_ID_ALL) {
        // 全部分组：不加分组条件。
      } else if (selected === CACHE_GROUP_ID_NET_NONE) {
        // 网络未分组：未在书架且没有任何分组。
        if (item.isNotShelf || item.group !== 0) {
          return false;
        }
      } else {
        // 具体分组：未在书架的书不参与分组筛选。
        if (item.isNotShelf) {
          return false;
        }
        if (Math.floor(item.group / selected) % 2 !== 1) {
          return false;
        }
      }
      if (query.length > 0) {
        const name = item.name.toLowerCase();
        const author = item.author.toLowerCase();
        if (name.indexOf(query) < 0 && author.indexOf(query) < 0) {
          return false;
        }
      }
      return true;
    });
  }

  /** 重算两个分区（resort = false 时保留原顺序，对齐上游 scheduleProgressUpdate）。 */
  private rebuildSections(resort: boolean): void {
    const items = resort ? this.sortedItems(this.buildItems()) : this.buildItems();
    const shelf: BookCacheBookItem[] = [];
    const notShelf: BookCacheBookItem[] = [];
    for (const item of items) {
      if (item.isNotShelf) {
        notShelf.push(item);
      } else {
        shelf.push(item);
      }
    }
    const summary = buildCacheDownloadSummary(items);
    const paused = ChapterDownloadQueue.hasPausedDownloads();
    this.updateUiState((state: BookCacheManageUiState) => {
      state.shelfBooks = shelf;
      state.notShelfBooks = notShelf;
      state.downloadSummary = summary;
      state.hasPausedDownloads = paused;
      state.version = state.version + 1;
    });
    this.notifyRowsChanged();
  }

  /** 上游 updateRuntimeDownloadStatuses：重算指定书的统计与章节项。 */
  private updateRuntimeStatuses(bookUrls: string[], resort: boolean): void {
    const context = this.getContext();
    if (context === undefined) {
      return;
    }
    const next = new Map<string, BookCacheStat>(this.snapshot.cacheStats);
    for (const url of bookUrls) {
      const book = this.bookByUrl.get(url);
      if (book !== undefined) {
        next.set(url, appContainer().cacheStats.statOf(context, book));
      }
    }
    this.patch({ cacheStats: next });
    // 已展开书的章节项也要跟着重算（上游 markChapterCachedInUi 的等价物）。
    const chaptersByBookUrl = new Map<string, BookCacheChapterItem[]>(this.snapshot.uiState.chaptersByBookUrl);
    for (const url of bookUrls) {
      const rows = this.chapterRowsByBook.get(url);
      if (rows !== undefined) {
        chaptersByBookUrl.set(url, rows.map((chapter: BookChapter) => this.chapterItemOf(url, chapter)));
      }
    }
    const summary = buildCacheDownloadSummary(this.snapshot.uiState.shelfBooks.concat(this.snapshot.uiState.notShelfBooks));
    const paused = ChapterDownloadQueue.hasPausedDownloads();
    this.updateUiState((state: BookCacheManageUiState) => {
      state.chaptersByBookUrl = chaptersByBookUrl;
      state.downloadSummary = summary;
      state.hasPausedDownloads = paused;
      state.version = state.version + 1;
    });
    this.rebuildSections(resort);
  }

  /** 顶栏副标题（上游 buildDownloadSummary，竖线分隔五段，只统计可见集合）。 */
  downloadSummary(): string {
    const visible = this.visibleItems();
    if (visible.length === 0) {
      return '';
    }
    return buildCacheDownloadSummary(visible);
  }

  /** FAB 的两个条件（上游 hasRunningDownload / hasDownloadTarget）。 */
  hasRunningDownload(): boolean {
    return this.visibleItems().some((item: BookCacheBookItem) => item.waitingCount > 0 || item.downloadingCount > 0);
  }

  hasDownloadTarget(): boolean {
    return this.visibleItems().some((item: BookCacheBookItem) => item.cachedCount < item.totalCount);
  }

  /** 上游 PrivateListMasking.kt：只脱敏「私密且未授权」的书，条目保留。 */
  private privateGroupIds(): number[] {
    const ids: number[] = [];
    for (const group of this.groups) {
      if (group.isPrivate) {
        ids.push(group.groupId);
      }
    }
    return ids;
  }

  private isLocked(book: Book): boolean {
    const settings = appContainer().privateAccess.get();
    if (!settings.verifyOnOpenBook) {
      return false;
    }
    const ids = this.privateGroupIds();
    if (ids.length === 0) {
      return false;
    }
    if (!isPrivateBook(book, ids)) {
      return false;
    }
    const key = this.bookKey(book);
    const mask = appContainer().bookGroup.maskFromNames(book.groupNames ?? []);
    for (const groupId of ids) {
      if (Math.floor(mask / groupId) % 2 === 1 && appContainer().privateAccess.isGranted(key, groupId)) {
        return false;
      }
    }
    return true;
  }

  /** 行内展示用的书名（私密未授权时置空，上游 redactLocked）。 */
  displayNameOf(bookUrl: string): string {
    const book = this.bookByUrl.get(bookUrl);
    if (book !== undefined && this.isLocked(book)) {
      return '';
    }
    const item = this.findItem(bookUrl);
    if (item !== undefined) {
      return item.name;
    }
    return book !== undefined ? book.title : '';
  }

  displayAuthorOf(bookUrl: string): string {
    const book = this.bookByUrl.get(bookUrl);
    if (book !== undefined && this.isLocked(book)) {
      return '';
    }
    const item = this.findItem(bookUrl);
    if (item !== undefined) {
      return item.author;
    }
    return book !== undefined ? book.author : '';
  }

  findItem(bookUrl: string): BookCacheBookItem | undefined {
    const all = this.snapshot.uiState.shelfBooks.concat(this.snapshot.uiState.notShelfBooks);
    for (const item of all) {
      if (item.bookUrl === bookUrl) {
        return item;
      }
    }
    return undefined;
  }

  isExpanded(bookUrl: string): boolean {
    return this.snapshot.uiState.expandedBookUrls.indexOf(bookUrl) >= 0;
  }

  /** 上游 toggleBookExpanded：展开才去取章节（折叠立即生效）。 */
  private toggleBookExpanded(bookUrl: string): void {
    let wasExpanded = false;
    const nextExpanded: string[] = [];
    for (const url of this.snapshot.uiState.expandedBookUrls) {
      if (url === bookUrl) {
        wasExpanded = true;
      } else {
        nextExpanded.push(url);
      }
    }
    if (!wasExpanded) {
      nextExpanded.push(bookUrl);
    }
    const chaptersByBookUrl = new Map<string, BookCacheChapterItem[]>(this.snapshot.uiState.chaptersByBookUrl);
    if (!wasExpanded) {
      const rows = this.chapterRowsByBook.get(bookUrl);
      if (rows !== undefined) {
        chaptersByBookUrl.set(bookUrl, rows.map((chapter: BookChapter) => this.chapterItemOf(bookUrl, chapter)));
      }
    }
    this.updateUiState((state: BookCacheManageUiState) => {
      state.expandedBookUrls = nextExpanded;
      state.chaptersByBookUrl = chaptersByBookUrl;
      state.version = state.version + 1;
    });
    this.notifyRowsChanged();
    if (!wasExpanded && this.chapterRowsByBook.get(bookUrl) === undefined) {
      this.loadChapterRows(bookUrl);
    }
  }

  /** 取一本书的目录并算成章节项（在线书走 loadChapters，从书源网络抓目录）。 */
  private async loadChapterRows(bookUrl: string): Promise<void> {
    const book = this.bookByUrl.get(bookUrl);
    if (book === undefined || appContainer().book.isOnlineBook(book) !== true) {
      return;
    }
    if (this.chapterRowsByBook.get(bookUrl) !== undefined) {
      return;
    }
    const context = this.getContext();
    if (context === undefined) {
      return;
    }
    try {
      const chapters = await appContainer().book.loadChapters(context, book);
      this.chapterRowsByBook.set(bookUrl, chapters);
      const chaptersByBookUrl = new Map<string, BookCacheChapterItem[]>(this.snapshot.uiState.chaptersByBookUrl);
      chaptersByBookUrl.set(bookUrl, chapters.map((chapter: BookChapter) => this.chapterItemOf(bookUrl, chapter)));
      this.updateUiState((state: BookCacheManageUiState) => {
        state.chaptersByBookUrl = chaptersByBookUrl;
        state.version = state.version + 1;
      });
      this.notifyRowsChanged();
    } catch (_error) {
      this.emit('章节列表读取失败');
    }
  }

  chapterRowsOf(bookUrl: string): BookChapter[] {
    const rows = this.chapterRowsByBook.get(bookUrl);
    return rows !== undefined ? rows : [];
  }

  /** 章节项组装，判据全部走 resolveChapterCacheStatusKey（与上游同源）。 */
  private chapterItemOf(bookUrl: string, chapter: BookChapter): BookCacheChapterItem {
    const book = this.bookByUrl.get(bookUrl);
    const state = ChapterDownloadQueue.chapterState(bookUrl, chapter.index);
    // 卷标题恒视为已缓存；下载中的章不算已缓存（正在覆盖写）。
    const isVolume = chapter.isVolume === true;
    const isDownloading = state === 'running';
    const cached = isVolume ? true
      : (isDownloading ? false : (book !== undefined && appContainer().book.isChapterCached(book, chapter)));
    const progress = ChapterDownloadQueue.chapterProgressOf(bookUrl, chapter.index);
    let downloadProgress: number = -1;
    let progressLabel: string = '';
    if (isDownloading && progress !== undefined) {
      if (progress.phase === 'content') {
        if (progress.completed >= progress.total && progress.total > 0) {
          downloadProgress = progress.completed / progress.total;
          progressLabel = '正文已下载';
        } else {
          progressLabel = '下载正文';
        }
      } else {
        if (progress.total <= 0) {
          progressLabel = '下载图片';
        } else {
          downloadProgress = progress.completed / progress.total;
          progressLabel = `图片 ${progress.completed}/${progress.total}`;
        }
      }
    }
    const item = new BookCacheChapterItem();
    item.chapterUrl = chapter.url;
    item.title = chapter.title;
    item.index = chapter.index;
    item.isCached = cached;
    item.isWaiting = state === 'queued';
    item.isDownloading = isDownloading;
    item.isPaused = state === 'paused';
    item.isError = state === 'failed';
    item.downloadProgress = downloadProgress;
    item.progressLabel = progressLabel;
    return item;
  }

  /** 可下载章 = 非卷标题、未缓存、且不在暂停/等待/下载中三种状态。 */
  private downloadableChapters(bookUrl: string): BookChapter[] {
    const book = this.bookByUrl.get(bookUrl);
    if (book === undefined) {
      return [];
    }
    const rows = this.chapterRowsOf(bookUrl);
    if (rows.length === 0) {
      return [];
    }
    return rows.filter((chapter: BookChapter) => {
      if (chapter.isVolume === true) {
        return false;
      }
      if (appContainer().book.isChapterCached(book, chapter)) {
        return false;
      }
      const state = ChapterDownloadQueue.chapterState(bookUrl, chapter.index);
      return state !== 'paused' && state !== 'queued' && state !== 'running';
    });
  }

  /** 全局开始：先解冻已暂停的，再按 512 一批入队（上游 startAllDownloads）。 */
  private startAllDownloads(): void {
    if (ChapterDownloadQueue.resume()) {
      this.scheduleRuntimeStatusRefresh();
      this.flushRuntimeStatusRefresh();
      return;
    }
    let count = 0;
    for (const item of this.visibleItems()) {
      const book = this.bookByUrl.get(item.bookUrl);
      if (book === undefined || appContainer().book.isOnlineBook(book) !== true) {
        continue;
      }
      const pending = this.downloadableChapters(item.bookUrl);
      for (let start = 0; start < pending.length; start += CACHE_DOWNLOAD_BATCH_SIZE) {
        const batch = pending.slice(start, start + CACHE_DOWNLOAD_BATCH_SIZE);
        ChapterDownloadQueue.enqueue(book, batch);
        count += batch.length;
      }
    }
    this.scheduleRuntimeStatusRefresh();
    this.flushRuntimeStatusRefresh();
    if (count > 0) {
      this.emit(`已加入缓存队列: ${count} 章`);
    } else {
      this.emit('没有可缓存的章节');
    }
  }

  /** 全局停止：上游 stopAllDownloads = CacheBook.pause(context)，可恢复。 */
  private stopAllDownloads(): void {
    ChapterDownloadQueue.pauseAll();
    this.scheduleRuntimeStatusRefresh();
    this.flushRuntimeStatusRefresh();
  }

  /** 单本开始：先 resumeBook 解冻，再入队（上游 startBookDownload）。 */
  private startBookDownload(bookUrl: string): void {
    const book = this.bookByUrl.get(bookUrl);
    if (book === undefined) {
      return;
    }
    if (ChapterDownloadQueue.resumeBook(bookUrl)) {
      this.scheduleRuntimeStatusRefresh(bookUrl);
      this.flushRuntimeStatusRefresh();
      return;
    }
    const pending = this.downloadableChapters(bookUrl);
    if (pending.length === 0) {
      this.emit(this.chapterRowsOf(bookUrl).length === 0 ? '章节还没加载出来，展开后再试' : '没有可缓存的章节');
      return;
    }
    for (let start = 0; start < pending.length; start += CACHE_DOWNLOAD_BATCH_SIZE) {
      ChapterDownloadQueue.enqueue(book, pending.slice(start, start + CACHE_DOWNLOAD_BATCH_SIZE));
    }
    this.scheduleRuntimeStatusRefresh(bookUrl);
    this.flushRuntimeStatusRefresh();
    this.emit(`已加入缓存队列: ${pending.length} 章`);
  }

  private stopBookDownload(bookUrl: string): void {
    ChapterDownloadQueue.pause(bookUrl);
    this.scheduleRuntimeStatusRefresh(bookUrl);
    this.flushRuntimeStatusRefresh();
  }

  /** 单章下载：先 resumeChapter，再入队（上游 downloadChapter）。 */
  private downloadChapter(bookUrl: string, chapterIndex: number): void {
    const book = this.bookByUrl.get(bookUrl);
    if (book === undefined) {
      return;
    }
    if (ChapterDownloadQueue.resumeChapter(bookUrl, chapterIndex)) {
      this.scheduleRuntimeStatusRefresh(bookUrl);
      this.flushRuntimeStatusRefresh();
      return;
    }
    const chapter = this.chapterRowsOf(bookUrl).find((row: BookChapter) => row.index === chapterIndex);
    if (chapter === undefined) {
      return;
    }
    ChapterDownloadQueue.enqueue(book, [chapter]);
    this.scheduleRuntimeStatusRefresh(bookUrl);
    this.flushRuntimeStatusRefresh();
    this.emit('章节已加入缓存队列');
  }

  private stopChapterDownload(bookUrl: string, chapterIndex: number): void {
    if (ChapterDownloadQueue.pauseChapter(bookUrl, chapterIndex)) {
      this.scheduleRuntimeStatusRefresh(bookUrl);
      this.flushRuntimeStatusRefresh();
    }
  }

  /** 删整本缓存：先摘队列，再清磁盘缓存（上游 :795-806）。 */
  private async deleteBookCache(bookUrl: string): Promise<void> {
    const book = this.bookByUrl.get(bookUrl);
    if (book === undefined) {
      return;
    }
    try {
      ChapterDownloadQueue.stop(bookUrl);
      if (appContainer().book.isOnlineBook(book) === true) {
        appContainer().book.clearOnlineBookCache(book);
      } else {
        appContainer().book.discardImportedCopy(book);
      }
      this.chapterRowsByBook.delete(bookUrl);
      await this.reloadBook(bookUrl);
      this.emit('缓存已删除');
    } catch (error) {
      const reason = error instanceof Error ? error.message : '';
      this.emit(reason.length > 0 ? `删除缓存失败\n${reason}` : '删除缓存失败');
    }
  }

  /** 删单章缓存（上游 :833-857）。 */
  private async deleteChapterCache(bookUrl: string, chapterUrl: string, chapterTitle: string, chapterIndex: number): Promise<void> {
    const book = this.bookByUrl.get(bookUrl);
    const chapter = this.chapterRowsOf(bookUrl).find((row: BookChapter) => row.index === chapterIndex);
    if (book === undefined || chapter === undefined) {
      return;
    }
    try {
      const deleted = appContainer().book.deleteOnlineChapterCache(book, chapter);
      await this.reloadBook(bookUrl);
      this.emit(deleted ? '章节缓存已删除' : '这一章本来就没有缓存');
    } catch (error) {
      const reason = error instanceof Error ? error.message : '';
      this.emit(reason.length > 0 ? `删除章节缓存失败\n${reason}` : '删除章节缓存失败');
    }
  }
}
