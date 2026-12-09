import curves from '@ohos.curves';
import { UiMenuItem, UiMenuPanel } from '../components/UiMenu';
import { AppTopBar, TopBarBackButton, TopBarButton } from '../components/TopBar';
import { Book, BookChapter, displayIntroOf } from '../model/Book';
import { ReaderBookmark } from '../model/ReaderBookmark';
import { ReaderMarking } from '../model/ReaderMarking';
import { BookCover } from '../components/BookCover';
import { AppGlyph, AppGlyphName } from '../components/AppGlyph';
import { BookRepository } from '../data/repository/BookRepository';
import { ChapterDownloadQueue, DownloadState } from '../bookSource/ChapterDownloadQueue';
import { ReplaceRuleRepository } from '../data/repository/ReplaceRuleRepository';
import { formatReadableText } from '../lib/HtmlFormatter';
import { TocRefreshOutcome, RefreshTocUseCase } from '../domain/usecase/RefreshTocUseCase';
import { AppLog } from '../lib/AppLog';
import { BODY_SMALL, BODY_SMALL_LINE_HEIGHT, LABEL_LARGE, LABEL_MEDIUM, LABEL_MEDIUM_LINE_HEIGHT, LABEL_SMALL, TITLE_SMALL, TITLE_SMALL_LINE_HEIGHT } from '../components/typography/TypographyTokens';
import { appContainer } from '../di/AppContainer';
import { Strings } from '../lib/Strings';
import { UiStateStore, UiStateValue } from '../lib/UiStateStore';

/** 卡片式菜单的统一宽度，与书架页、详情页同口径。 */
const CATALOG_MENU_WIDTH: number = 260;

/**
 * 界面态命名空间（批11e，批11f 补两处）。
 *
 * 全屏形态（上游 `TocScreen.kt`）三处 `rememberSaveable`：`:214 fabMenuExpanded`、
 * `:362 hasAutoScrolled`、`:379 isFabVisible`。
 * 弹层形态（上游 `ReaderBookSheet.kt`）两处 `menuExpanded`：`:664` 目录页顶栏「更多」菜单、
 * `:1124` 书签页「更多」导出菜单——本地对应 `catalogMoreVisible` / `bookmarkExportVisible`。
 *
 * 不存的：`ReaderBookSheet.kt:665 fabExpanded`（多选动作菜单）上游有
 * `LaunchedEffect(selected) { fabExpanded = false }`（`:712-714`），首次组合就把它清成 false，
 * 存了等于没存，本地 `chapterSelectionVisible` 不存即等价；
 * 本地 `hasAutoScrolledBookmarks`（书签页只自动定位一次）也不存——上游
 * `:1014` 的 `LaunchedEffect(bookmarks, book?.durChapterIndex)` 没有这个守卫，它是本地新增。
 */
const CATALOG_UI_NAMESPACE: string = 'catalog';

interface CatalogChapter {
  title: string;
  index: number;
  isVolume: boolean;
  isInVolume: boolean;
  /** 目录层级：卷标题 0、卷内章节 1，与上游 `tocLevel` 同口径，用于多级缩进。 */
  tocLevel: number;
  /**
   * 本章字数，直接取自 chapters 表的 `wordCount` 预存字段（切章时已算好），
   * 对齐上游 `BookChapter.wordCount`——目录页永不读正文。空串表示该章没有预存字数。
   */
  wordCount: string;
}

/**
 * 目录列表的惰性数据源。
 *
 * 对齐上游 `TocScreen.kt:763` 的 `FastScrollLazyColumn` + 逐项 `item(key =)`：
 * 屏幕外的行不组合，滚动时只组合进入视口的那些行。原来用 `ForEach` 一次性组合
 * 全部章节，1378 章的书一打开就要给每一章建节点，滑动自然卡。
 *
 * 数据只在 `rebuildChapterView()` 里整批换一次（`onDataReloaded()`），
 * 不做逐帧重算——对齐上游 `TocViewModel.filterData` 是 `uiState` 派生值、
 * 不是每次读取都重算。
 */
class CatalogChapterDataSource implements IDataSource {
  private items: CatalogChapter[] = [];
  private listeners: DataChangeListener[] = [];

  totalCount(): number {
    return this.items.length;
  }

  getData(index: number): CatalogChapter {
    return this.items[index];
  }

  registerDataChangeListener(listener: DataChangeListener): void {
    if (this.listeners.indexOf(listener) < 0) { this.listeners.push(listener); }
  }

  unregisterDataChangeListener(listener: DataChangeListener): void {
    const position = this.listeners.indexOf(listener);
    if (position >= 0) { this.listeners.splice(position, 1); }
  }

  /** 整批换数据：通知所有监听者重新读取，而不是逐项 diff。 */
  setItems(items: CatalogChapter[]): void {
    this.items = items;
    this.listeners.forEach((listener: DataChangeListener) => listener.onDataReloaded());
  }
}

@Component
export struct CatalogPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  /** 全屏形态的页面底色，对齐上游 `AppScaffold` 的 `background`。 */
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  /** FAB 底色，对齐上游 `AppFloatingActionButton.kt:65` 的 `primaryContainer`。 */
  @StorageProp('themeColorPrimaryContainer') themeColorPrimaryContainer: string = '#354E16';
  /** FAB 图标色，对齐上游 `AppFloatingActionButton.kt:66` 的 `primary`。 */
  @StorageProp('themeColorPrimary') themeColorPrimary: string = '#3F5BD9';
  /** 当前章底色基色，对齐上游 `TocScreen.kt:839` 的 `secondaryContainer`。 */
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#DCE7C8';
  // 上游 CompactToolIconBox 选中态内容色取 onSecondaryContainer（ReaderBookSheet.kt:620-651）。
  @StorageProp('themeColorOnSecondaryContainer') themeColorOnSecondaryContainer: string = '#1B1B21';
  /** 正文色，对齐上游 `TocScreen.kt:846` 的 `onSurface`。 */
  @StorageProp('themeColorOnSurface') themeColorOnSurface: string = '#1A1C20';
  @Prop book: Book = {
    id: '', title: '', author: '', category: '', lastChapter: '', progress: 0, isLocal: true
  };
  @Prop selectedChapter: string = '';
  @Prop bookmarks: ReaderBookmark[] = [];
  @Prop markings: ReaderMarking[] = [];
  @Prop @Watch('onChapterViewInputChanged') useTitleReplacement: boolean = false;
  @Prop showWordCount: boolean = true;
  /**
   * 全屏形态，对齐上游 `useNewTocSheet` 关闭时走的 `TocScreen`
   * （ReadBookViewModel.kt:190-207 的 openBookNavigation 二分支）：
   * 顶栏 + 三页签（目录/书签/笔记，没有「信息」页），不再是压在纸面上的底部弹层。
   * 关闭时是阅读页内弹层，对应 `ReaderBookSheet`（四页签含「信息」）。
   */
  @Prop fullscreen: boolean = false;
  /** 全屏形态顶栏搜索模式，对齐上游 `DynamicTopAppBar` 的 `state.isSearch`。 */
  @State fullscreenSearchMode: boolean = false;
  /** 全屏形态顶栏「更多」下拉，对齐上游 `DynamicTopAppBar` 的 `showMenu`。 */
  @State fullscreenMoreVisible: boolean = false;
  /** 全屏形态卷管理下拉，对齐上游 `TocScreen.kt:530-628` 的 `showVolumeMenu`。 */
  @State volumeMenuVisible: boolean = false;
  /** 全屏形态 FAB 菜单展开态，对齐上游 `fabMenuExpanded`。 */
  @State fabMenuExpanded: boolean = false;
  /**
   * 全屏形态 FAB 可见性：上游按滚动方向驱动（下滑隐藏、上滑显示，
   * `TocScreen.kt:375-400` 的 `snapshotFlow` + `scrollingUp/scrollingDown`）。
   */
  @State fabVisible: boolean = true;
  /**
   * 全屏形态的页签下标 0..2，对应上游 `TocScreen.kt:184-195` 的
   * `rememberPagerState(initialPage = initialPage.coerceIn(0, 2)) { 3 }`：
   * 0 目录 / 1 书签 / 2 笔记，**没有「信息」页**（信息只在阅读页内弹层里有）。
   */
  @State fullscreenTab: number = 0;
  /** 顶栏折叠态，由列表滚动驱动（对齐 `GlassMediumFlexibleTopAppBar` 的 scrollBehavior）。 */
  @State fullscreenCollapsed: boolean = false;
  /**
   * 批2（TXT:343）：每章的下载状态，键是章节下标。
   * 与书架卡、缓存页同源（ChapterDownloadQueue.subscribe），三处一起变才是「同一份状态」。
   */
  @State chapterDownloadStates: Map<number, DownloadState> = new Map<number, DownloadState>();
  /**
   * 目录是否倒序，对齐上游 `Book.config.reverseToc`（书级持久化，默认正序）。
   * 由宿主用 `book.reverseToc` 灌入，翻转时回调 `onReverseTocChange` 落库；
   * 本地不再自持这个值，否则换设备/重进目录页就丢了。
   */
  @Prop @Watch('onChapterViewInputChanged') ascending: boolean = true;
  /**
   * 弹层形态打开时落在哪一页签，对齐上游 `ReadBookSheet.BookNavigation(tab)` 的 tab：
   * 0 信息 / 1 目录 / 2 书签 / 3 笔记（`ReaderBookSheetTab`）。
   * 上游由 `ReadBookViewModel.openBookNavigation(tab)` 带进来，阅读页「点书名」给 Information、
   * 「点目录」给 Toc；本地由宿主 `openReaderBookNavigation` 传，默认仍是目录页。
   */
  @Prop initialTab: number = 1;
  @State selectedTab: number = 1;
  @State @Watch('onChapterViewInputChanged') query: string = '';
  /** 书签/笔记页共用的搜索词，对应上游 `TocActionState.searchKey`。 */
  @State markQuery: string = '';
  /** 目录行的派生结果：按搜索词、折叠态、排序算一次，绘制时直接读。 */
  @State chapterView: CatalogChapter[] = [];
  /** 目录行的惰性数据源，与 chapterView 同步整批替换。 */
  private chapterDataSource: CatalogChapterDataSource = new CatalogChapterDataSource();
  /** 已折叠的卷头章节下标。 */
  @State @Watch('onChapterViewInputChanged') collapsedVolumes: Set<number> = new Set<number>();
  /** 吸顶显示的卷名；空串表示不显示。对齐上游 `stickyVolume`。 */
  @State stickyVolumeTitle: string = '';
  /** 列表首个可见项下标，吸顶判定要用。 */
  private stickyFirstVisibleIndex: number = 0;
  /** 首个可见项已滚出的距离，用于判断卷头是否已滚出 24vp。 */
  private stickyVolumeScrollOffset: number = 0;
  private chapterScroller: Scroller = new Scroller();
  /** 书签列表滚动器，用于打开时定位到当前章节。 */
  private bookmarkScroller: Scroller = new Scroller();
  private hasAutoScrolledCurrentChapter: boolean = false;
  /** 书签列表只自动定位一次，之后由用户自己滚动。 */
  private hasAutoScrolledBookmarks: boolean = false;
  onBack: () => void = () => {};
  onSelectChapter: (chapterIndex: number) => void = () => {};
  /** 上游书封/书名点击进书籍详情（`ReaderBookSheet.kt` 的 combinedClickable）。 */
  onOpenBookInfo: () => void = () => {};
  onOpenBookmark: (bookmarkId: string) => void = (_bookmarkId: string) => {};
  onEditBookmark: (bookmarkId: string) => void = (_bookmarkId: string) => {};
  onOpenMarking: (markingId: string) => void = (_markingId: string) => {};
  onEditMarking: (markingId: string) => void = (_markingId: string) => {};
  onTitleReplacementChange: (enabled: boolean) => void = (_enabled: boolean) => {};
  onShowWordCountChange: (enabled: boolean) => void = (_enabled: boolean) => {};
  /** 导出本书书签；isMarkdown 为 true 时导出 Markdown，否则导出 JSON。 */
  onExportBookmarks: (isMarkdown: boolean) => void = (_isMarkdown: boolean) => {};
  /** 重新识别当前书的目录，对应上游目录页「更新目录」。 */
  onRefreshToc: () => void = () => {};
  /**
   * 翻转目录正/倒序，对应上游 `TocIntent.ReverseToc` → `TocViewModel.reverseToc()`：
   * 写回 `Book.config.reverseToc` 后由宿主把新的 book 传回来。
   */
  onReverseTocChange: (reverse: boolean) => void = (_reverse: boolean) => {};
  /** 打开替换净化规则管理，对应上游目录页「替换规则」。 */
  onOpenReplaceRules: () => void = () => {};
  /** 打开本地 TXT 目录规则，对应上游目录页「本地书籍选项 · 目录规则」。 */
  onOpenTxtTocRules: () => void = () => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};
  /** 批量为选中的章节各加一条书签，对应上游多选浮层的「加书签」。 */
  onAddBookmarksForChapters: (chapterIndexes: number[]) => void = (_indexes: number[]) => {};
  /** 下载选中的章节，对应上游 `TocIntent.DownloadSelected`（`TocViewModel.downloadSelected`）。 */
  onDownloadSelectedChapters: (chapterIndexes: number[]) => void = (_indexes: number[]) => {};
  /** 删除选中章节的角色分配，对应上游 `TocIntent.DeleteAssignmentsForSelected`。 */
  onDeleteAssignmentsForChapters: (chapterIndexes: number[]) => void = (_indexes: number[]) => {};
  /** 删除选中章节的听书音频（上游 `TocIntent.DeleteAudioDownloadsForSelected`）。 */
  onDeleteAudioDownloadsForChapters: (chapterIndexes: number[]) => void = (_indexes: number[]) => {};
  /** 打开替换规则管理，对应上游目录页下拉的「替换规则标题」（`onOpenReplaceRule(null)`）。 */
  onOpenReplaceRuleList: () => void = () => {};
  /**
   * 新建一条标题作用域的替换规则，对应上游目录页下拉的「添加替换规则」：
   * `ReplaceEditRoute(id = -1, pattern = "", scope = 书名;书源, isScopeTitle = true, isScopeContent = false)`
   * （TocScreen.kt:445-518）。本地编辑器只接 pattern 预填，作用域由 `scopeName` 传书名。
   */
  onAddReplaceRule: (scopeName: string) => void = (_scopeName: string) => {};
  /** 超长章节自动拆分开关，对应上游目录页下拉的「拆分超长章节」（`ToggleSplitLongChapter`）。 */
  onToggleSplitLongChapter: () => void = () => {};
  /** 全屏目录页的「全部下载」，对应上游 FAB 的 `TocIntent.DownloadAll`。 */
  onDownloadAllChapters: () => void = () => {};
  /**
   * 当前「拆分超长章节」是否开启，对应上游 `uiState.isSplitLongChapter`
   * （`Book.config.splitLongChapter`，Book.kt:485 默认 true）。
   */
  @Prop isSplitLongChapter: boolean = true;

  /** 多选模式：长按章节行进入，选中项显示勾选圈。 */
  @State selectionMode: boolean = false;
  // 三个卡片式菜单的显隐状态。
  @State catalogMoreVisible: boolean = false;
  @State chapterSelectionVisible: boolean = false;
  @State bookmarkExportVisible: boolean = false;
  /** 已选中的章节下标（对应 `chapterRows` 下标）。 */
  @State selectedChapterIndexes: Set<number> = new Set<number>();
  /** 多选浮层是否展开（对齐上游 `fabExpanded`）。 */
  @State selectionMenuExpanded: boolean = false;

  /** 目录行，打开页面时从 chapters 表读一次；章节已不在 Book 上。 */
  @State chapterRows: BookChapter[] = [];

  /**
   * 当前阅读章下标的缓存（-1 = 还没算）。
   *
   * 原来 book.chapterIndex 为空时，每个渲染的章节行都要调一次 getAllChapters()：
   * 那个函数把整本标题重建成新数组再 indexOf 线性找——992 章的目录滚动时每帧要拷
   * 上千个字符串，GC 抖动就是「目录滑动卡」。上游 Book.durChapterIndex 是内存字段，
   * 不存在按行重算，这里按同样口径只缓存一次。
   */
  private resolvedChapterIndex: number = -1;

  private downloadUnsubscribe: (() => void) | undefined = undefined;

  aboutToAppear(): void {
    // 批11e：上游 `TocScreen.kt:214/362/379` 的三条 `rememberSaveable`，进程回收后返回时
    // 要活下来（否则 FAB 菜单收起、目录又自动跳回当前章）。`hasAutoScrolledBookmarks`
    // 不存——上游书签页没有这个守卫，它是本地新增。
    // 批11f：弹层形态补两处——上游 `ReaderBookSheet.kt:664`（目录页「更多」）与
    // `:1124`（书签页「更多」导出）都是无 key 的 `rememberSaveable`。
    UiStateStore.open(this.getUIContext().getHostContext() as Context);
    this.fabMenuExpanded = UiStateStore.getBoolean(CATALOG_UI_NAMESPACE, 'fabMenuExpanded', false);
    this.fabVisible = UiStateStore.getBoolean(CATALOG_UI_NAMESPACE, 'fabVisible', true);
    this.hasAutoScrolledCurrentChapter =
      UiStateStore.getBoolean(CATALOG_UI_NAMESPACE, 'hasAutoScrolledCurrentChapter', false);
    this.catalogMoreVisible = UiStateStore.getBoolean(CATALOG_UI_NAMESPACE, 'catalogMoreVisible', false);
    this.bookmarkExportVisible = UiStateStore.getBoolean(CATALOG_UI_NAMESPACE, 'bookmarkExportVisible', false);
    // 弹层形态按宿主指定的页签落地（上游 `ReadBookSheet.BookNavigation(tab)`）；
    // 全屏形态没有「信息」页，页签由 `fullscreenTab` 自己管，这里不动。
    if (!this.fullscreen) {
      this.selectedTab = Math.max(0, Math.min(3, this.initialTab));
    }
    // 只读章节行：字数在切章时已经写进 chapters 表的 wordCount 字段，
    // 目录页不再逐章读正文重算（上游 BookChapter.wordCount 同口径）。
    this.loadChapterRows();
    this.downloadUnsubscribe = ChapterDownloadQueue.subscribe(() => this.refreshChapterDownloadStates());
    this.refreshChapterDownloadStates();
  }

  aboutToDisappear(): void {
    // 批11e / 批11f：与 `aboutToAppear` 的读取成对。
    const values = new Map<string, UiStateValue>();
    values.set('fabMenuExpanded', this.fabMenuExpanded);
    values.set('fabVisible', this.fabVisible);
    values.set('hasAutoScrolledCurrentChapter', this.hasAutoScrolledCurrentChapter);
    values.set('catalogMoreVisible', this.catalogMoreVisible);
    values.set('bookmarkExportVisible', this.bookmarkExportVisible);
    void UiStateStore.commit(this.getUIContext().getHostContext() as Context, CATALOG_UI_NAMESPACE, values);
    if (this.downloadUnsubscribe !== undefined) {
      this.downloadUnsubscribe();
      this.downloadUnsubscribe = undefined;
    }
  }

  /**
   * 多选态下按返回键先退出多选，不退页。
   * 上游 `TocScreen.kt:410` 的 `BackHandler(enabled = isSelectionMode) { onIntent(TocIntent.ClearSelection) }`。
   */
  onBackPress(): boolean {
    if (this.selectionMode) {
      this.clearChapterSelection();
      return true;
    }
    return false;
  }

  /** 批2（TXT:343）：把队列里每章的档位摊成 Map，整表换新才触发列表刷新。 */
  private refreshChapterDownloadStates(): void {
    if (!appContainer().book.isOnlineBook(this.book)) {
      if (this.chapterDownloadStates.size > 0) {
        this.chapterDownloadStates = new Map<number, DownloadState>();
      }
      return;
    }
    const bookUrl = this.book.contentPath ?? this.book.androidOriginalPath ?? '';
    const next = new Map<number, DownloadState>();
    this.chapterRows.forEach((row: BookChapter) => {
      const state = ChapterDownloadQueue.chapterState(bookUrl, row.index);
      if (state !== 'idle') {
        next.set(row.index, state);
      }
    });
    this.chapterDownloadStates = next;
  }

  private chapterDownloadStateOf(chapterIndex: number): DownloadState {
    return this.chapterDownloadStates.get(chapterIndex) ?? 'idle';
  }

  /** 图标的读屏文案，与缓存页、书架卡同一套六档措辞。 */
  private chapterDownloadLabel(chapterIndex: number): string {
    const state = this.chapterDownloadStateOf(chapterIndex);
    if (state === 'queued') {
      return '排队中';
    }
    if (state === 'running') {
      return '下载中';
    }
    if (state === 'paused') {
      return Strings.get('download_paused');
    }
    if (state === 'done') {
      return Strings.get('a11y_downloaded');
    }
    if (state === 'failed') {
      return '下载失败';
    }
    return Strings.get('a11y_not_downloaded');
  }

  /**
   * 状态图标可点判定，对齐上游 `TocScreen.kt:890-891`：
   * `canDownload = downloadState == DownloadState.NONE || downloadState == DownloadState.ERROR`。
   * 本地对应 'idle'（NONE）与 'failed'（ERROR）两态。
   */
  private chapterCanDownload(chapterIndex: number): boolean {
    const state = this.chapterDownloadStateOf(chapterIndex);
    return state === 'idle' || state === 'failed';
  }

  /**
   * 图标点击动作的读屏文案，对齐上游 `TocScreen.kt:887-890`：
   * ERROR 用 `a11y_retry_chapter`（重试下载章节：%1$s），其余用 `download_chapter`（下载章节：%1$s）。
   */
  private chapterDownloadActionLabel(chapterIndex: number, title: string): string {
    return (this.chapterDownloadStateOf(chapterIndex) === 'failed' ? '重试下载章节：' : '下载章节：') + title;
  }

  /** 点图标：空闲/失败/完成 → 只把这章入队；排队中/下载中 → 停整本（队列按书停，没有单章取消）。 */
  private toggleChapterDownload(chapterIndex: number): void {
    const bookUrl = this.book.contentPath ?? this.book.androidOriginalPath ?? '';
    const state = this.chapterDownloadStateOf(chapterIndex);
    if (state === 'queued' || state === 'running') {
      ChapterDownloadQueue.stop(bookUrl);
      this.refreshChapterDownloadStates();
      return;
    }
    const row = this.chapterRows.find((item: BookChapter) => item.index === chapterIndex);
    if (row === undefined) {
      return;
    }
    ChapterDownloadQueue.enqueue(this.book, [row]);
    this.refreshChapterDownloadStates();
  }

  private async loadChapterRows(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    try {
      this.chapterRows = await appContainer().book.loadChapters(context, this.book);
    } catch (error) {
      this.chapterRows = [];
      this.onUnavailableAction(`目录加载失败：${error instanceof Error ? error.message : `${error}`}`);
      return;
    }
    // 在线目录失败时 loadChapters 静默返回空数组，靠 lastTocError 区分「加载失败」
    // 与「真的没有目录」，避免把网络错误误报成「这本书没有目录」（:314）。
    if (appContainer().book.lastTocError.length > 0) {
      this.onUnavailableAction(`目录加载失败：${appContainer().book.lastTocError}`);
    }
    // 章节行整批换新，按标题反查出来的当前章下标作废。
    this.resolvedChapterIndex = -1;
    this.rebuildChapterView();
    // 章节行到位后才有下标可比，补算一次下载状态（TXT:343）。
    this.refreshChapterDownloadStates();
    this.refreshTocInBackground();
  }

  /**
   * 目录先用库里的即时显示，网络刷新放到后台补齐。
   *
   * 对齐上游 ReadBook.upToc()（ReadBook.kt:1814-1833）：目录页打开时读的是 chapters 表，
   * 只有「距上次检查超过 10 分钟」（RefreshTocUseCase.needsCheck）时才后台再抓一次，
   * 章数与本地不同才整批换掉列表。这样慢的网络请求不再挡在打开目录前面，
   * 也不会把用户正在看的位置冲掉。
   */
  private refreshTocInBackground(): void {
    if (!RefreshTocUseCase.needsCheck(this.book)) {
      return;
    }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const bookUrl = this.book.contentPath ?? this.book.androidOriginalPath ?? '';
    if (bookUrl.length === 0) {
      return;
    }
    RefreshTocUseCase.execute(context, bookUrl).then((outcome: TocRefreshOutcome): void => {
      const rows = outcome.chapters;
      if (rows.length === 0 || rows.length === this.chapterRows.length) {
        return;
      }
      this.chapterRows = rows;
      this.resolvedChapterIndex = -1;
      this.rebuildChapterView();
      this.refreshChapterDownloadStates();
    }).catch((error: Error): void => {
      // 后台刷新失败不影响已经显示的目录，只记日志。
      AppLog.put('[Catalog] 后台刷新目录失败 ' + bookUrl + ' ' + error.message);
    });
  }

  private getAllChapters(): string[] {
    const titles: string[] = [];
    this.chapterRows.forEach((row: BookChapter) => {
      titles.push(row.title);
    });
    return titles;
  }

  /**
   * 当前阅读章下标：算一次就缓存。
   *
   * 对应上游 book.durChapterIndex（内存字段，随时可取）。书行里没有该值时才需要
   * 按标题反查一次，查过就记住，不要每个渲染行都重查。
   */
  private getResolvedChapterIndex(): number {
    const fixed = this.book.chapterIndex;
    if (fixed !== undefined) {
      return fixed;
    }
    if (this.resolvedChapterIndex < 0) {
      this.resolvedChapterIndex = this.getAllChapters().indexOf(this.selectedChapter);
    }
    return this.resolvedChapterIndex;
  }

  /**
   * 重算目录行：只在「章节行变了 / 搜索词变了 / 折叠态变了 / 排序变了」时调一次。
   *
   * 原来是 `getChapters()` 在 `build()` 里被调用两次、且在吸顶判定与滚动定位里各调一次，
   * 每一次都要对全书跑一遍标题替换正则 + 过滤 + 逆序，等于每帧重算一遍整张表——
   * 这就是「目录滑动卡」的主因。对齐上游 `TocViewModel.filterData`：
   * 它是 `uiState` 的派生值，输入不变就不重算。
   */
  private rebuildChapterView(): void {
    const keyword = this.query.trim();
    const rows = this.chapterRows;
    const chapters: CatalogChapter[] = [];
    const searching = keyword.length > 0;
    let insideCollapsedVolume = false;
    for (let index = 0; index < rows.length; index++) {
      const row = rows[index];
      if (row === undefined) { continue; }
      const isVolume = row.isVolume;
      if (!searching) {
        if (isVolume) { insideCollapsedVolume = this.collapsedVolumes.has(index); }
        else if (insideCollapsedVolume) { continue; }
      }
      const displayTitle = this.useTitleReplacement ? appContainer().replaceRule.applyTitle(this.book, row.title) : row.title;
      // 搜索时卷名永远保留（上游 TocViewModel.filterData：`it.displayTitle.contains(key, true) || it.chapter.isVolume`），
      // 否则搜卷内某一章时，结果里看不出这章属于哪一卷。
      // 忽略大小写同样对齐上游的 `contains(key, true)`，英文书名/章节名才搜得到。
      const matched = displayTitle.toLowerCase().includes(keyword.toLowerCase());
      if (matched || (searching && isVolume)) {
        chapters.push({ title: displayTitle, index: index, isVolume: isVolume,
          isInVolume: !isVolume && this.isInsideAnyVolume(index, rows),
          tocLevel: row.tocLevel,
          // 预存字段直接用，不在这里读正文：上游 BookChapter.wordCount 同口径。
          wordCount: row.wordCount ?? '' });
      }
    }
    if (this.ascending) {
      this.setChapterView(chapters);
      return;
    }
    this.setChapterView(this.reverseTocHierarchy(chapters, rows));
  }

  /**
   * 逆序：保「父在子前」。
   *
   * 上游 `TocHierarchy.kt:56-86` 的 `reverseTocHierarchy()` 是先把章节按卷分组、
   * 整组倒排、组内章节再倒排，所以倒序后卷标题仍排在它的子章之前。
   * 原来只把整个数组 `for (i = len-1; i >= 0; i--)` 翻一遍，卷标题会掉到子章后面。
   */
  private reverseTocHierarchy(chapters: CatalogChapter[], rows: BookChapter[]): CatalogChapter[] {
    const reversed: CatalogChapter[] = [];
    let volumeHead: CatalogChapter | undefined = undefined;
    let buffer: CatalogChapter[] = [];
    const flush = (): void => {
      if (volumeHead !== undefined) { reversed.push(volumeHead); }
      for (let index = buffer.length - 1; index >= 0; index--) {
        const item = buffer[index];
        if (item !== undefined) { reversed.push(item); }
      }
      volumeHead = undefined;
      buffer = [];
    };
    for (let index = 0; index < chapters.length; index++) {
      const chapter = chapters[index];
      if (chapter === undefined) { continue; }
      if (chapter.isVolume) {
        flush();
        volumeHead = chapter;
        buffer = [];
        continue;
      }
      const row = rows[chapter.index];
      if (row !== undefined && row.isVolume) { flush(); }
      buffer.push(chapter);
    }
    flush();
    return reversed;
  }

  /** 写回派生结果并通知惰性列表整批刷新。 */
  private setChapterView(chapters: CatalogChapter[]): void {
    this.chapterView = chapters;
    this.chapterDataSource.setItems(chapters);
  }

  /**
   * 派生输入变了就重算一次目录行（搜索词 / 排序 / 折叠态 / 标题替换开关）。
   * 这样 `build()` 里可以直接读 `chapterView`，不再每帧调 `getChapters()`。
   */
  private onChapterViewInputChanged(): void {
    this.rebuildChapterView();
  }

  /** 卷内判断：往上找最近的一个卷标题，与上游 tocLevel 的语义一致。 */
  private isInsideAnyVolume(chapterIndex: number, rows: BookChapter[]): boolean {
    for (let index = chapterIndex - 1; index >= 0; index--) {
      if (rows[index]?.isVolume === true) { return true; }
    }
    return false;
  }

  private toggleVolume(chapterIndex: number): void {
    if (this.collapsedVolumes.has(chapterIndex)) { this.collapsedVolumes.delete(chapterIndex); }
    else { this.collapsedVolumes.add(chapterIndex); }
    this.collapsedVolumes = new Set<number>(this.collapsedVolumes);
  }

  /**
   * 当前阅读章节。上游 `ReaderBookSheet.kt:899-903` 把行背景分三档：
   * 多选选中 → `primaryContainer`、当前章 → `secondaryContainer`、其余 → `surfaceContainerLow`。
   * 本地没有 primaryContainer / secondaryContainer，降级用 `themeColorSurfaceElevated`
   * 与 `themeColorSurfaceTertiary` 两级（见 `data/ThemePalette.ets` 只有 10 个色字段）。
   */
  private isCurrentChapter(chapterIndex: number): boolean {
    const selectedIndex = this.getResolvedChapterIndex();
    return chapterIndex === selectedIndex;
  }

  /** 多选是否选中该章（与「当前阅读章」是两件事，别混用）。 */
  private isMarked(chapterIndex: number): boolean {
    return this.selectedChapterIndexes.has(chapterIndex);
  }

  /** 章节行三档背景色。 */
  private chapterRowBackground(chapterIndex: number): string {
    if (this.fullscreen) {
      // 上游 `TocScreen.kt:838-843`：选中 primaryContainer α0.5、当前章 secondaryContainer α0.3、
      // 其余透明。半透明用 8 位 ARGB 前缀表达（0x80 = 128/255、0x4D = 77/255）。
      if (this.isMarked(chapterIndex)) { return '#80' + this.rgbSuffix(this.themeColorPrimaryContainer); }
      if (this.isCurrentChapter(chapterIndex)) { return '#4D' + this.rgbSuffix(this.themeColorSecondaryContainer); }
      return '#00000000';
    }
    if (this.isMarked(chapterIndex)) { return this.themeColorSurfaceElevated; }
    if (this.isCurrentChapter(chapterIndex)) { return this.themeColorSurfaceTertiary; }
    return this.themeColorSurfaceSecondary;
  }

  /** 把 `#RRGGBB` 或 `#AARRGGBB` 取成 `RRGGBB`，供拼半透明前缀。 */
  private rgbSuffix(color: string): string {
    const hex = color.startsWith('#') ? color.substring(1) : color;
    return hex.length === 8 ? hex.substring(2) : hex;
  }

  /** 章节行三档文字色。 */
  private chapterRowForeground(chapterIndex: number): string {
    if (this.fullscreen) {
      // 上游 `TocScreen.kt:845-852`：选中 onSurface、当前章 primary、其余 onSurface。
      if (this.isCurrentChapter(chapterIndex) && !this.isMarked(chapterIndex)) {
        return this.themeColorPrimary;
      }
      return this.themeColorOnSurface;
    }
    if (this.isMarked(chapterIndex) || this.isCurrentChapter(chapterIndex)) {
      return this.themeColorTextPrimary;
    }
    return this.themeColorTextSecondary;
  }

  private getTabLabel(index: number): string {
    if (index === 0) { return '信息'; }
    if (index === 1) { return '目录'; }
    if (index === 2) { return '书签'; }
    return '笔记';
  }

  /**
   * 笔记条目的 key 必须覆盖会变的展示字段，否则改完样式/备注后
   * ArkUI 复用旧节点，列表还显示「下划线」这类过期文案。
   */
  private markingItemKey(marking: ReaderMarking): string {
    return `${marking.id}_${marking.effect}_${marking.color}_${marking.note}_${marking.enabled ? 1 : 0}`;
  }

  /** 当前章节序号，口径与上游 `book.durChapterIndex` 一致。 */
  private getCurrentChapterIndex(): number {
    return this.getResolvedChapterIndex();
  }

  /** 上游 `item.isDur`：条目所属章节即当前阅读章节。 */
  private isCurrentChapterItem(chapterIndex: number): boolean {
    return chapterIndex === this.getCurrentChapterIndex();
  }

  /** 上游 `chapter_index_format` 的兜底章名：章名为空时显示「第 N 章」。 */
  private getChapterFallbackName(chapterIndex: number): string {
    return '第 ' + (chapterIndex + 1).toString() + ' 章';
  }

  /** 上游笔记条目第一行的创建时间 `yyyy-MM-dd HH:mm`。 */
  private formatCreatedTime(timestamp: number): string {
    const date = new Date(timestamp);
    if (!(date instanceof Date) || Number.isNaN(date.getTime())) { return ''; }
    const pad = (value: number): string => value < 10 ? '0' + value.toString() : value.toString();
    return date.getFullYear().toString() + '-' + pad(date.getMonth() + 1) + '-' + pad(date.getDate())
      + ' ' + pad(date.getHours()) + ':' + pad(date.getMinutes());
  }

  /**
   * 上游书签/笔记页共用的搜索词：只过滤当前页，不影响目录页的章节搜索。
   */
  private matchesBookmarkQuery(bookmark: ReaderBookmark): boolean {
    const keyword = this.markQuery.trim().toLowerCase();
    if (keyword.length === 0) { return true; }
    return bookmark.content.toLowerCase().includes(keyword);
  }

  private matchesMarkingQuery(marking: ReaderMarking): boolean {
    const keyword = this.markQuery.trim().toLowerCase();
    if (keyword.length === 0) { return true; }
    return marking.selectedText.toLowerCase().includes(keyword)
      || marking.note.toLowerCase().includes(keyword);
  }

  /**
   * 上游 `BookmarkDao.flowByBook` 按 `chapterIndex` 排序；同章内再按章内偏移，
   * 与「所有书签」页同一口径。本地存储顺序是新条目前插，与正文顺序无关，
   * 不排序会让首屏定位与「最后一个 chapterIndex <= 当前章节」的判断一起落错。
   */
  private getVisibleBookmarks(): ReaderBookmark[] {
    const matched = this.bookmarks.filter((bookmark: ReaderBookmark) => this.matchesBookmarkQuery(bookmark));
    return matched.sort((left: ReaderBookmark, right: ReaderBookmark) => {
      if (left.chapterIndex !== right.chapterIndex) { return left.chapterIndex - right.chapterIndex; }
      return left.chapterPosition - right.chapterPosition;
    });
  }

  /** 上游 `BookMarkingDao.flowByBook`：`order by chapterIndex, createdAt`。 */
  private getVisibleMarkings(): ReaderMarking[] {
    const matched = this.markings.filter((marking: ReaderMarking) => this.matchesMarkingQuery(marking));
    return matched.sort((left: ReaderMarking, right: ReaderMarking) => {
      if (left.chapterIndex !== right.chapterIndex) { return left.chapterIndex - right.chapterIndex; }
      return left.createdAt - right.createdAt;
    });
  }

  /**
   * 上游 `ReaderSheetBookmarkList` 的首次定位：滚到最后一个
   * `chapterIndex <= 当前章节` 的条目。
   */
  private scrollBookmarksToCurrentChapter(): void {
    if (this.hasAutoScrolledBookmarks) { return; }
    const visible = this.getVisibleBookmarks();
    if (visible.length === 0) { return; }
    const currentChapterIndex = this.getCurrentChapterIndex();
    if (currentChapterIndex < 0) { return; }
    let position = 0;
    for (let index = 0; index < visible.length; index++) {
      const bookmark = visible[index];
      if (bookmark !== undefined && bookmark.chapterIndex <= currentChapterIndex) { position = index; }
    }
    this.hasAutoScrolledBookmarks = true;
    setTimeout((): void => {
      this.bookmarkScroller.scrollToIndex(position, false);
    }, 100);
  }

  /**
   * 笔记条目属于其他书源时标红提示，对齐上游 `marks_other_source`：
   * `bookUrl.isNotBlank() && bookUrl != book?.bookUrl`。
   */
  private isMarkingFromOtherSource(marking: ReaderMarking): boolean {
    const currentSourceUrl = this.book.androidOriginalPath ?? this.book.contentPath ?? this.book.id;
    return marking.bookUrl.length > 0 && currentSourceUrl.length > 0 && marking.bookUrl !== currentSourceUrl;
  }

  /**
   * 信息页「书源」行的取值，逐字对齐上游 `ReaderBookSheet.kt:526-529`：
   * `book?.originName?.ifBlank { book.origin }.orEmpty()` —— 先取书源名称，
   * 名称为空才回退书源地址；两者都空时显示空串（上游 `.orEmpty()`）。
   *
   * 本地原来对非本地书固定返回「--」、对本地书返回「本地 EPUB」这类格式标签，
   * 都不是上游口径。
   */
  private getSourceLabel(): string {
    const name: string = (this.book.originName ?? '').trim();
    if (name.length > 0) { return name; }
    return (this.book.origin ?? '').trim();
  }

  /**
   * 信息页展示用的简介，对齐上游 `ReaderBookSheet.kt:515-521`：
   * `HtmlFormatter.formatReadableText(book?.getDisplayIntro().orEmpty())`。
   *
   * 本地 `lib/HtmlFormatter.ets:199 formatReadableText` 是同一函数的逐行实现
   * （剥 `<usehtml>/<useweb>/<md>` 前缀 → 删 `@onclick:` 片段 → DOM 清洗剥标签 →
   * 解实体，且不补段首缩进），所以这里直接调它，不再自己写一套不等价的剥标签。
   *
   * 取值仍是「显示简介」（自定义简介优先），对齐上游 `getDisplayIntro()`。
   */
  private displayIntro(): string {
    return formatReadableText(displayIntroOf(this.book));
  }

  private getCurrentChapterNumber(): number {
    const index = this.getResolvedChapterIndex();
    return index >= 0 ? index + 1 : 0;
  }

  private scrollToCurrentChapter(): void {
    if (this.selectedTab !== 1 || this.hasAutoScrolledCurrentChapter) { return; }
    const currentChapterIndex = this.getResolvedChapterIndex();
    const visibleIndex = this.chapterView.findIndex((chapter: CatalogChapter) =>
      chapter.index === currentChapterIndex);
    if (visibleIndex < 0) { return; }
    this.hasAutoScrolledCurrentChapter = true;
    setTimeout((): void => {
      this.chapterScroller.scrollToIndex(visibleIndex, false);
    }, 100);
  }

  private formatWordCount(wordCount: number): string {
    if (wordCount <= 0) { return ''; }
    if (wordCount > 10000) {
      return Number((wordCount / 10000).toFixed(1)).toString() + '万字';
    }
    return wordCount.toString() + '字';
  }

  /**
   * 切换字数显示。
   *
   * 上游这里只是改一个开关：字数本来就存在 `BookChapter.wordCount` 里，
   * 打开目录时不用为它做任何事。原来本地打开开关会触发 `loadChapterWordCounts()`
   * 把全书每章正文读一遍再 `content.length`——1378 章的书要 6 秒以上，
   * 这就是「打开目录慢」的根因。现在切换只改显示。
   */
  private toggleShowWordCount(): void {
    this.onShowWordCountChange(!this.showWordCount);
  }

  /**
   * 粘性卷头：对齐上游 `TocScreen.kt:270-295` 的 `stickyVolume`。
   *
   * 上游判定是「首个可见项不是卷标题」或「就是卷标题但已滚出 24」，
   * 且该卷未折叠时，才把卷名吸在列表顶部。ArkUI 的 List 没有内建 sticky header，
   * 这里用一层覆盖在列表上的浮层实现同样的观感。
   */
  private updateStickyVolume(firstVisibleIndex: number): void {
    if (this.selectedTab !== 1) { this.stickyVolumeTitle = ''; return; }
    const chapters = this.chapterView;
    if (firstVisibleIndex < 0 || firstVisibleIndex >= chapters.length) {
      this.stickyVolumeTitle = '';
      return;
    }
    const firstItem = chapters[firstVisibleIndex];
    if (firstItem === undefined) { this.stickyVolumeTitle = ''; return; }
    let volumeIndex = -1;
    if (firstItem.isVolume) {
      // 卷标题自己贴顶时，只有已经滚出 24vp 才显示浮层，否则会和列表里的那一行重叠成两层。
      if (this.stickyVolumeScrollOffset > 24) { volumeIndex = firstVisibleIndex; }
    } else {
      for (let index = firstVisibleIndex - 1; index >= 0; index--) {
        const candidate = chapters[index];
        if (candidate !== undefined && candidate.isVolume) { volumeIndex = index; break; }
      }
    }
    if (volumeIndex < 0) { this.stickyVolumeTitle = ''; return; }
    const volumeItem = chapters[volumeIndex];
    if (volumeItem === undefined || this.collapsedVolumes.has(volumeItem.index)) {
      this.stickyVolumeTitle = '';
      return;
    }
    this.stickyVolumeTitle = volumeItem.title;
  }

  /** 点击吸顶卷名滚回该卷开头。 */
  private scrollToStickyVolume(): void {
    const chapters = this.chapterView;
    const index = chapters.findIndex((chapter: CatalogChapter) => chapter.title === this.stickyVolumeTitle &&
      chapter.isVolume);
    if (index >= 0) { this.chapterScroller.scrollToIndex(index, true); }
  }

  // ==== 全屏形态（上游 TocScreen）====
  // 对齐 `useNewTocSheet` 关闭时的老路子：AppScaffold + DynamicTopAppBar + 三页签 Pager
  // + FAB 菜单 + 卷管理（ReadBookViewModel.kt:190-207 的二分支）。

  /** 全屏三页签标题，对齐上游 `AppTabRow(listOf(chapter_list, bookmark, marks))`。 */
  private fullscreenTabLabel(index: number): string {
    if (index === 0) { return '目录'; }
    if (index === 1) { return '书签'; }
    return '笔记';
  }

  /**
   * 全屏顶栏标题，对齐上游 `TocScreen.kt:246-264` 的三分支：
   * 目录页取当前章名（空则书名）、书签页取「书签管理」、笔记页取书名。
   */
  private fullscreenTitle(): string {
    if (this.fullscreenTab === 0) {
      const title = (this.book.lastChapter ?? '').trim();
      return title.length > 0 ? title : this.book.title;
    }
    if (this.fullscreenTab === 1) { return '书签管理'; }
    return this.book.title;
  }

  /** 全屏顶栏副标题，对齐上游 `TocScreen.kt:266-288`：只在目录页显示「当前章 / 总章数」。 */
  private fullscreenSubtitle(): string {
    if (this.fullscreenTab !== 0) { return ''; }
    const current = this.getCurrentChapterNumber();
    const total = this.chapterRows.length;
    return current > 0 && total > 0 ? `${current} / ${total}` : '';
  }

  /** 全屏顶栏动作区：搜索 + 更多下拉，对齐上游 `DynamicTopAppBar` 的两个 TopBarActionButton。 */
  @Builder
  private fullscreenTopActions() {
    TopBarButton({
      icon: 'search',
      showDivider: false,
      accessibilityLabel: '搜索',
      onSelect: () => { this.fullscreenSearchMode = !this.fullscreenSearchMode; }
    })
    Stack({ alignContent: Alignment.Center }) {
      TopBarButton({
        icon: 'more',
        accessibilityLabel: Strings.get('more_menu'),
        menuMode: true,
        onSelect: () => {}
      })
    }
    .onClick(() => { this.fullscreenMoreVisible = !this.fullscreenMoreVisible; })
    .bindPopup(this.fullscreenMoreVisible, {
      builder: this.FullscreenMoreMenu,
      placement: Placement.BottomRight,
      popupColor: '#00000000',
      enableArrow: false,
      autoCancel: true,
      width: CATALOG_MENU_WIDTH,
      onStateChange: (event: PopupStateChangeParam) => { this.fullscreenMoreVisible = event.isVisible; }
    })
  }

  /**
   * 全屏目录页下拉九项，对齐上游 `TocScreen.kt:445-518`：
   * 替换规则 / 显示字数 / 反转目录 / 更新目录 / 分隔线 / 替换规则标题 / 添加替换规则，
   * 本地书再加「本地书籍选项」分隔 + 目录规则 + 拆分超长章节。
   */
  /**
   * 「添加替换规则」预填的作用域，对应上游 `TocScreen.kt:463-470`：
   * 依次收集书名与书源，用分号连接（本地书 origin 也是 'loc_book'，与上游同值）。
   */
  private replaceRuleScope(): string {
    const scopes: string[] = [];
    if (this.book.title.length > 0) {
      scopes.push(this.book.title);
    }
    const origin = this.book.origin;
    if (origin !== undefined && origin.length > 0) {
      scopes.push(origin);
    }
    return scopes.join(';');
  }

  private fullscreenMoreItems(): UiMenuItem[] {
    const items: UiMenuItem[] = [];
    if (this.fullscreenTab === 0) {
      items.push({ key: 'use_replace_rule', title: Strings.get('use_replace_rule'), selected: this.useTitleReplacement });
      items.push({ key: 'show_word_count', title: Strings.get('show_word_count'), selected: this.showWordCount });
      items.push({ key: 'reverse_toc', title: Strings.get('reverse_toc'), selected: !this.ascending });
      // 上游 TocScreen.kt:452 的「更新目录」对所有书可见，不限本地 TXT。
      items.push({ key: 'update_toc', title: Strings.get('update_toc') });
      items.push({ key: 'divider_1', title: '', divider: true });
      items.push({ key: 'replace_rule_title', title: '替换规则' });
      items.push({ key: 'add_replace_rule', title: '添加替换规则' });
      if (this.book.isLocal) {
        items.push({ key: 'divider_2', title: Strings.get('local_book_options'), divider: true });
        // 文案对齐上游 `TocScreen.kt:489` 的 `R.string.local_book_toc_rule`（values-zh-rCN:1857）。
        items.push({ key: 'local_book_toc_rule', title: Strings.get('local_book_toc_rule') });
        items.push({ key: 'split_long_chapters', title: '拆分超长章节', selected: this.isSplitLongChapter });
      }
    } else {
      items.push({ key: 'export_bookmarks_json', title: Strings.get('export_bookmarks_json') });
      items.push({ key: 'export_bookmarks_markdown', title: Strings.get('export_bookmarks_markdown') });
    }
    return items;
  }

  @Builder
  private FullscreenMoreMenu() {
    UiMenuPanel({
      items: this.fullscreenMoreItems(),
      panelWidth: CATALOG_MENU_WIDTH,
      onSelect: (key: string) => {
        this.fullscreenMoreVisible = false;
        if (key === 'use_replace_rule') {
          this.onTitleReplacementChange(!this.useTitleReplacement);
        } else if (key === 'show_word_count') {
          this.toggleShowWordCount();
        } else if (key === 'reverse_toc') {
          // 回调收的是「目标值」（宿主直接赋给 book.reverseToc），而 ascending === !reverseToc，
          // 所以翻转后的目标值就是当前 ascending；传 !ascending 会等于现值、被宿主判等提前返回。
          this.onReverseTocChange(this.ascending);
        } else if (key === 'update_toc') {
          this.onRefreshToc();
        } else if (key === 'replace_rule_title') {
          this.onOpenReplaceRuleList();
        } else if (key === 'add_replace_rule') {
          this.onAddReplaceRule(this.replaceRuleScope());
        } else if (key === 'local_book_toc_rule') {
          this.onOpenTxtTocRules();
        } else if (key === 'split_long_chapters') {
          this.onToggleSplitLongChapter();
        } else if (key === 'export_bookmarks_json') {
          this.onExportBookmarks(false);
        } else if (key === 'export_bookmarks_markdown') {
          this.onExportBookmarks(true);
        }
      }
    })
  }

  /** 卷管理下拉项：展开全部 / 收起全部 / 快捷跳转到各卷（对齐 `TocScreen.kt:530-628`）。 */
  private volumeMenuItems(): UiMenuItem[] {
    const items: UiMenuItem[] = [
      { key: 'expand_volume', title: '展开全部卷' },
      { key: 'coll_volume', title: '收起全部卷' }
    ];
    // 上游只列 `tocLevel == 0` 的卷做快捷跳转。
    this.chapterView.forEach((chapter: CatalogChapter) => {
      if (chapter.isVolume && chapter.tocLevel === 0) {
        items.push({ key: `jump_${chapter.index}`, title: chapter.title });
      }
    });
    return items;
  }

  @Builder
  private VolumeMenu() {
    UiMenuPanel({
      items: this.volumeMenuItems(),
      panelWidth: CATALOG_MENU_WIDTH,
      onSelect: (key: string) => {
        this.volumeMenuVisible = false;
        if (key === 'expand_volume') {
          this.collapsedVolumes = new Set<number>();
          return;
        }
        if (key === 'coll_volume') {
          const next = new Set<number>();
          this.chapterView.forEach((chapter: CatalogChapter) => {
            if (chapter.isVolume) { next.add(chapter.index); }
          });
          this.collapsedVolumes = next;
          return;
        }
        if (key.startsWith('jump_')) {
          const target = Number(key.substring(5));
          const position = this.chapterView.findIndex((chapter: CatalogChapter) => chapter.index === target);
          if (position >= 0) { this.chapterScroller.scrollToIndex(position, true); }
        }
      }
    })
  }

  /** 目录视图里是否存在卷，决定全屏底栏是否画卷管理按钮（上游 `hasVolumes`）。 */
  private hasVolumes(): boolean {
    return this.chapterView.some((chapter: CatalogChapter) => chapter.isVolume);
  }

  /** FAB 菜单项，对齐上游 `TocScreen.kt:301-322` 的四项。 */
  private fabMenuItems(): UiMenuItem[] {
    return [
      { key: 'locate_current', title: '定位当前阅读', icon: 'locate' },
      { key: 'move_to_top', title: '移到顶部', icon: 'verticalAlignTop' },
      { key: 'move_to_bottom', title: '移到底部', icon: 'verticalAlignBottom' },
      { key: 'download_all', title: '全部下载', icon: 'download' }
    ];
  }

  @Builder
  private FabMenu() {
    UiMenuPanel({
      items: this.fabMenuItems(),
      panelWidth: CATALOG_MENU_WIDTH,
      onSelect: (key: string) => {
        this.fabMenuExpanded = false;
        if (key === 'locate_current') {
          this.scrollToCurrentChapterFullscreen();
        } else if (key === 'move_to_top') {
          this.chapterScroller.scrollToIndex(0, true);
        } else if (key === 'move_to_bottom') {
          this.chapterScroller.scrollToIndex(Math.max(0, this.chapterView.length - 1), true);
        } else if (key === 'download_all') {
          this.onDownloadAllChapters();
        }
      }
    })
  }

  /**
   * FAB「定位当前阅读」：滚到当前章并让出四分之一视口
   * （上游 `scrollOffset = -offset`，`offset = viewportEndOffset / 4`）。
   * 全屏形态不受 `hasAutoScrolledCurrentChapter` 限制，每次点击都要生效。
   */
  private scrollToCurrentChapterFullscreen(): void {
    const currentChapterIndex = this.getResolvedChapterIndex();
    const visibleIndex = this.chapterView.findIndex((chapter: CatalogChapter) =>
      chapter.index === currentChapterIndex);
    if (visibleIndex < 0) { return; }
    this.chapterScroller.scrollToIndex(visibleIndex, true);
  }

  /** 全屏形态页签切换，对齐上游 `pagerState.animateScrollToPage`。 */
  private switchFullscreenTab(index: number): void {
    this.fullscreenTab = index;
    this.fullscreenSearchMode = false;
    if (index === 0) {
      this.scrollToCurrentChapterFullscreen();
    } else if (index === 1) {
      this.scrollBookmarksToCurrentChapter();
    }
  }

  /** 书签页「更多」菜单，对应上游 TocScreen 的书签导出两项。 */
  private bookmarkExportItems(): UiMenuItem[] {
    return [
      { key: 'json', title: '导出为 JSON' },
      { key: 'markdown', title: '导出为 Markdown' }
    ];
  }

  @Builder
  private BookmarkExportMenu() {
    UiMenuPanel({
      items: this.bookmarkExportItems(),
      panelWidth: CATALOG_MENU_WIDTH,
      onSelect: (key: string) => {
        this.bookmarkExportVisible = false;
        // JSON 与 Markdown 的布尔口径来自原 onClick 参数。
        this.onExportBookmarks(key === 'markdown');
      }
    })
  }

  /**
   * 弹层目录页的「更多」菜单，逐项对齐上游 `ReaderBookSheet.kt:1079-1110`：
   * 全部下载 → （有卷时）展开全部卷 / 收起全部卷 → 更新目录（无条件）→
   * （本地书）本地目录规则 → 拆分超长章节。
   */
  private catalogMoreItems(): UiMenuItem[] {
    // 条件项按上游 if 分支顺序拼装，缺数据时不留空位。
    const items: UiMenuItem[] = [];
    items.push({ key: 'download_all', title: '全部下载' });
    if (this.hasVolumes()) {
      items.push({ key: 'expand_volume', title: '展开全部卷' });
      items.push({ key: 'coll_volume', title: '收起全部卷' });
    }
    items.push({ key: 'refresh_toc', title: Strings.get('update_toc') });
    if (this.book.isLocal) {
      if (this.isLocalTxt()) {
        // 文案对齐上游 `ReaderBookSheet.kt:1099` 的 `R.string.txt_toc_rule`（values-zh-rCN:513）。
        items.push({ key: 'txt_toc_rules', title: 'TXT 目录规则' });
      }
      items.push({ key: 'split_long_chapters', title: '拆分超长章节', selected: this.isSplitLongChapter });
    }
    return items;
  }

  @Builder
  private CatalogMoreMenu() {
    UiMenuPanel({
      items: this.catalogMoreItems(),
      panelWidth: CATALOG_MENU_WIDTH,
      onSelect: (key: string) => {
        this.catalogMoreVisible = false;
        if (key === 'download_all') {
          this.onDownloadAllChapters();
        } else if (key === 'expand_volume') {
          this.collapsedVolumes = new Set<number>();
        } else if (key === 'coll_volume') {
          const next = new Set<number>();
          this.chapterView.forEach((chapter: CatalogChapter) => {
            if (chapter.isVolume) { next.add(chapter.index); }
          });
          this.collapsedVolumes = next;
        } else if (key === 'refresh_toc') {
          this.onRefreshToc();
        } else if (key === 'txt_toc_rules') {
          this.onOpenTxtTocRules();
        } else if (key === 'split_long_chapters') {
          this.onToggleSplitLongChapter();
        }
      }
    })
  }

  /** 当前书是否为可重新识别目录的本地 TXT。 */  private isLocalTxt(): boolean {
    return this.book.isLocal && this.book.format === 'txt' && this.book.contentPath !== undefined;
  }

  /** 长按章节行进入多选，并把该行选中（对齐上游 `ReaderBookSheet.kt:678-740` 的多选入口）。 */
  private enterSelectionMode(chapterIndex: number): void {
    this.selectionMode = true;
    const next = new Set<number>(this.selectedChapterIndexes);
    next.add(chapterIndex);
    this.selectedChapterIndexes = next;
  }

  private toggleChapterSelection(chapterIndex: number): void {
    const next = new Set<number>(this.selectedChapterIndexes);
    if (next.has(chapterIndex)) { next.delete(chapterIndex); } else { next.add(chapterIndex); }
    this.selectedChapterIndexes = next;
    if (next.size === 0) { this.selectionMode = false; }
  }

  private clearChapterSelection(): void {
    this.selectionMode = false;
    this.selectionMenuExpanded = false;
    this.selectedChapterIndexes = new Set<number>();
  }

  private selectAllChapters(): void {
    const next = new Set<number>();
    this.chapterView.forEach((chapter: CatalogChapter) => {
      if (!chapter.isVolume) { next.add(chapter.index); }
    });
    this.selectedChapterIndexes = next;
    this.selectionMode = next.size > 0;
  }

  private invertChapterSelection(): void {
    const next = new Set<number>();
    this.chapterView.forEach((chapter: CatalogChapter) => {
      if (!chapter.isVolume && !this.selectedChapterIndexes.has(chapter.index)) { next.add(chapter.index); }
    });
    this.selectedChapterIndexes = next;
    this.selectionMode = next.size > 0;
  }

  /**
   * 选择后续：把「已选里位置最靠后的那一章」之后的所有章加入选择。
   * 上游 TocViewModel.kt:794-800 selectFromLast 的三步：
   *   ① 取已选里 id 最大的（本地用 index，等价）
   *   ② 在当前显示顺序里找它的位置
   *   ③ 把它之后的全部加入（不取消前面已选的）
   * 顺序源必须是 chapterView（已过滤/可能逆序），不是 chapterRows。
   * 与上游一致：卷标题不进选择。
   */
  private selectFollowingChapters(): void {
    if (this.selectedChapterIndexes.size === 0) { return; }
    let maxSelectedIndex: number = -1;
    this.selectedChapterIndexes.forEach((index: number) => {
      if (index > maxSelectedIndex) { maxSelectedIndex = index; }
    });
    // 在显示顺序里定位：该章可能已被折叠/搜索过滤掉，找不到就不做。
    let position: number = -1;
    for (let i = 0; i < this.chapterView.length; i++) {
      const chapter = this.chapterView[i];
      if (chapter !== undefined && chapter.index === maxSelectedIndex) { position = i; break; }
    }
    if (position < 0) { return; }
    const next = new Set<number>();
    this.selectedChapterIndexes.forEach((index: number) => next.add(index));
    for (let i = position + 1; i < this.chapterView.length; i++) {
      const chapter = this.chapterView[i];
      if (chapter === undefined || chapter.isVolume) { continue; }
      next.add(chapter.index);
    }
    this.selectedChapterIndexes = next;
    this.selectionMode = next.size > 0;
  }

  /** 选中的章节各加一条书签，对齐上游 `TocIntent.AddBookmarksForSelected`。 */
  private addBookmarksForSelection(): void {
    const indexes: number[] = [];
    this.selectedChapterIndexes.forEach((index: number) => indexes.push(index));
    if (indexes.length === 0) { return; }
    indexes.sort((a: number, b: number) => a - b);
    this.onAddBookmarksForChapters(indexes);
    this.clearChapterSelection();
  }

  /**
   * 选中的章节列表，已按上游 `deleteSelectedChapters` 的口径去掉分卷行
   * （`filterNot { it.isVolume }`，`TocViewModel.kt:906-960`）。
   */
  private selectedChapterIndexList(): number[] {
    const indexes: number[] = [];
    this.selectedChapterIndexes.forEach((index: number) => {
      const row = this.chapterView.find((chapter: CatalogChapter) => chapter.index === index);
      if (row === undefined || !row.isVolume) { indexes.push(index); }
    });
    indexes.sort((a: number, b: number) => a - b);
    return indexes;
  }

  /** 下载选中章节，对齐上游 `TocIntent.DownloadSelected`。 */
  private downloadSelectedChapters(): void {
    const indexes = this.selectedChapterIndexList();
    if (indexes.length === 0) { return; }
    this.onDownloadSelectedChapters(indexes);
    this.clearChapterSelection();
  }

  /** 删除选中章节的角色分配，对齐上游 `TocIntent.DeleteAssignmentsForSelected`。 */
  private deleteAssignmentsForSelection(): void {
    const indexes = this.selectedChapterIndexList();
    if (indexes.length === 0) { return; }
    this.onDeleteAssignmentsForChapters(indexes);
    this.clearChapterSelection();
  }

  /** 删除选中章节的听书音频，对齐上游 `TocIntent.DeleteAudioDownloadsForSelected`。 */
  private deleteAudioDownloadsForSelection(): void {
    const indexes = this.selectedChapterIndexList();
    if (indexes.length === 0) { return; }
    this.onDeleteAudioDownloadsForChapters(indexes);
    this.clearChapterSelection();
  }

  /**
   * 多选浮层，逐项对齐上游 `ReaderBookSheet.kt:678-718` 的 `fabItems`：
   * 全选 / 反选 / 加书签 / 下载选中 / 删除角色分配 / 删除听书 / 取消选择。
   *
   * 「删除听书」走 `ReadAloudAudioStore.delete(bookUrl, index)`，本地对应
   * `ReadAloudAudioRepository.deleteChapters`（D-27 落码后下载区已存在）。
   *
   * 另补上游 `TocViewModel.selectFromLast` 的「选择后续」，本地原有此项，保留。
   */
  private chapterSelectionItems(): UiMenuItem[] {
    return [
      { key: 'select_all', title: Strings.get('select_all') },
      { key: 'invert', title: '反选' },
      { key: 'select_following', title: Strings.get('select_following') },
      { key: 'add_bookmark', title: `加书签（${this.selectedChapterIndexes.size}）` },
      { key: 'download_selected', title: '下载选中' },
      { key: 'delete_assignment', title: '删除角色分配' },
      { key: 'delete_audio', title: Strings.get('read_aloud_audio_download_delete') },
      { key: 'clear', title: Strings.get('cancel_select') }
    ];
  }

  @Builder
  private ChapterSelectionMenu() {
    UiMenuPanel({
      items: this.chapterSelectionItems(),
      panelWidth: CATALOG_MENU_WIDTH,
      onSelect: (key: string) => {
        this.chapterSelectionVisible = false;
        if (key === 'select_all') {
          this.selectAllChapters();
        } else if (key === 'invert') {
          this.invertChapterSelection();
        } else if (key === 'select_following') {
          this.selectFollowingChapters();
        } else if (key === 'add_bookmark') {
          this.addBookmarksForSelection();
        } else if (key === 'download_selected') {
          this.downloadSelectedChapters();
        } else if (key === 'delete_assignment') {
          this.deleteAssignmentsForSelection();
        } else if (key === 'delete_audio') {
          this.deleteAudioDownloadsForSelection();
        } else if (key === 'clear') {
          this.clearChapterSelection();
        }
      }
    })
  }

  /**
   * 目录页工具图标盒，逐字段对齐上游 `ReaderBookSheet.kt:620-651 CompactToolIconBox`：
   * 32dp 方盒、radius 10；选中态底色 `secondaryContainer` + 内容色 `onSecondaryContainer`，
   * 未选中底色 `surfaceContainerLow` + 内容色 `onSurfaceVariant`；图标 16dp 居中。
   */
  @Builder
  private catalogToolBox(icon: AppGlyphName, active: boolean, action: () => void) {
    Stack({ alignContent: Alignment.Center }) {
      AppGlyph({ name: icon, glyphSize: 16,
        tint: active ? this.themeColorOnSecondaryContainer : this.themeColorTextSecondary })
    }
    .width(32).height(32).borderRadius(10)
    .backgroundColor(active ? this.themeColorSecondaryContainer : this.themeColorSurfaceSecondary)
    .onClick(() => action())
    .accessibilityText(icon === 'profileFindReplace' ? Strings.get('use_replace_rule') : (icon === 'profileTimeline' ? Strings.get('show_word_count') : Strings.get('reverse_toc')))
  }

  @Builder
  private CatalogTabPage(tab: number) {
    if (tab === 0) {
      // 上游 `ReaderBookSheet.kt:504-540 ReaderBookInformation`：四行（作者 / 书源 / 备注 / 简介），
      // `contentPadding(vertical = 8.dp)` + `Arrangement.spacedBy(8.dp)`，备注与简介为空时不占位。
      Scroll() {
        Column({ space: 8 }) {
          CatalogInformationRow({ label: Strings.get('author'), value: this.book.author })
          CatalogInformationRow({ label: Strings.get('book_source'), value: this.getSourceLabel() })
          if ((this.book.remark ?? '').trim().length > 0) {
            CatalogInformationRow({ label: '备注', value: this.book.remark ?? '' })
          }
          if (this.displayIntro().length > 0) {
            CatalogInformationRow({ label: Strings.get('character_summary'), value: this.displayIntro() })
          }
        }
        .width('100%')
        .padding({ top: 8, bottom: 8 })
      }.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
    } else if (tab === 1) {
      Column() {
        Row({ space: 6 }) {
          // 上游 `CompactSearchField`：带放大镜、`radius 10`、`height 32`。
          Row() {
            AppGlyph({ name: 'search', glyphSize: 14, tint: this.themeColorTextTertiary })
              .margin({ left: 10, right: 6 })
            TextInput({ placeholder: Strings.get('search_chapters'), text: this.query })
              .fontSize(BODY_SMALL).fontColor(this.themeColorTextPrimary)
              .placeholderColor(this.themeColorTextTertiary)
              .backgroundColor(Color.Transparent)
              .layoutWeight(1).height(32)
              .padding({ left: 0, right: 0 })
              .onChange((value: string) => this.query = value)
          }
          .layoutWeight(1).height(32)
          .backgroundColor(this.themeColorSurfaceSecondary)
          .borderRadius(10)
          if (this.query.length > 0) {
            AppGlyph({ name: 'profileClose', glyphSize: 16, tint: this.themeColorTextSecondary })
              .width(24)
              // 搜索框清空按钮：上游 `SearchScreen.kt:384` / `SearchContentScreen.kt:240` 同一形态的
              // 清空按钮取 `contentDescription = stringResource(R.string.clear)`。
              .accessibilityText(Strings.get('clear'))
              .onClick(() => this.query = '')
          }
          // 上游四个工具是 `CompactToolIconBox`（32dp 方盒、radius 10、选中 secondaryContainer）。
          this.catalogToolBox('profileFindReplace', this.useTitleReplacement,
            () => this.onTitleReplacementChange(!this.useTitleReplacement))
          this.catalogToolBox('profileTimeline', this.showWordCount,
            () => this.toggleShowWordCount())
          // 同上：目标值 = 翻转后的 reverseToc = 当前 ascending。
          this.catalogToolBox('swap', !this.ascending, () => this.onReverseTocChange(this.ascending))
          Stack({ alignContent: Alignment.Center }) {
            AppGlyph({ name: 'more', glyphSize: 18, tint: this.themeColorTextSecondary })
          }
          .width(32).height(32).borderRadius(10)
          .backgroundColor(this.catalogMoreVisible ? this.themeColorSurfaceElevated : Color.Transparent)
          .onClick(() => { this.catalogMoreVisible = !this.catalogMoreVisible; })
          .accessibilityText(Strings.get('more_menu'))
          .bindPopup(this.catalogMoreVisible, {
            builder: this.CatalogMoreMenu,
            placement: Placement.BottomRight,
            popupColor: '#00000000',
            enableArrow: false,
            autoCancel: true,
            width: CATALOG_MENU_WIDTH,
            onStateChange: (event: PopupStateChangeParam) => { this.catalogMoreVisible = event.isVisible; }
          })
        }
        .padding({ left: 12, right: 12, bottom: 8 })
        // 全屏形态（上游 TocScreen）没有这一行：搜索与工具都在顶栏。
        .visibility(this.fullscreen ? Visibility.None : Visibility.Visible)

        Row() {
          Text(this.ascending ? '正序' : '倒序')
            .fontSize(LABEL_SMALL).fontColor('#AEB0B9')
          Blank()
          Text('共 ' + this.chapterRows.length.toString() + ' 章')
            .fontSize(LABEL_SMALL).fontColor('#AEB0B9')
        }.padding({ left: 16, right: 16, bottom: 7 })
        // 全屏形态的「当前 / 总」由顶栏 subtitle 承载，列表上方不再重复一行。
        .visibility(this.fullscreen ? Visibility.None : Visibility.Visible)

        // 多选工具条：长按章节行后出现，对齐上游 `ReaderBookSheet.kt:678-740` 的多选浮层
        if (this.selectionMode) {
          Row() {
            Text(`已选 ${this.selectedChapterIndexes.size} 章`)
              .fontSize(LABEL_SMALL).fontColor('#DCDDE4').layoutWeight(1)
            Text(Strings.get('ai_model_actions'))
              .fontSize(LABEL_SMALL).fontColor('#C4D1FF')
              .padding({ left: 10, right: 10, top: 5, bottom: 5 })
              .borderRadius(8)
              .backgroundColor(this.themeColorSurfaceSecondary)
              .onClick(() => { this.chapterSelectionVisible = !this.chapterSelectionVisible; })
              .bindPopup(this.chapterSelectionVisible, {
                builder: this.ChapterSelectionMenu,
                placement: Placement.BottomRight,
                popupColor: '#00000000',
                enableArrow: false,
                autoCancel: true,
                width: CATALOG_MENU_WIDTH,
                onStateChange: (event: PopupStateChangeParam) => { this.chapterSelectionVisible = event.isVisible; }
              })
            Text('完成')
              .fontSize(LABEL_SMALL).fontColor('#C4D1FF')
              .padding({ left: 10, right: 10, top: 5, bottom: 5 })
              .onClick(() => this.clearChapterSelection())
          }
          .width('100%')
          .padding({ left: 16, right: 16, bottom: 7 })
        }

        if (this.chapterView.length === 0) {
          Column() {
            Text(this.query.trim().length > 0 ? '没有找到相关章节' : '暂无目录')
              .fontSize(LABEL_MEDIUM).fontColor('#AEB0B9')
          }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
        } else {
          Stack({ alignContent: Alignment.TopStart }) {
          List({ scroller: this.chapterScroller }) {
            // 惰性列表：屏幕外的章节不组合。对齐上游 TocScreen.kt:763 的 FastScrollLazyColumn
            // + 逐项 item(key =)，key 用章节下标与标题，保证折叠/排序变化时能正确复用节点。
            LazyForEach(this.chapterDataSource, (chapter: CatalogChapter) => {
              ListItem() {
                Row() {
                  // 多选态：卷行不参与批量操作，只有章节行显示勾选圈
                  if (this.selectionMode && !chapter.isVolume) {
                    Stack({ alignContent: Alignment.Center }) {
                      Column()
                        .width(18).height(18).borderRadius(9)
                        .backgroundColor(this.selectedChapterIndexes.has(chapter.index) ? this.themeColorAccent : '#00000000')
                        .border({ width: 1.5, color: this.selectedChapterIndexes.has(chapter.index) ? this.themeColorAccent : '#7A7D88' })
                      if (this.selectedChapterIndexes.has(chapter.index)) {
                        // 对勾是 onPrimary 语义，但勾圈底已随主题（themeColorAccent），
                        // 原来的 #1A1B21 只适合深色的浅 accent；浅色主题 accent 是深蓝，
                        // 深勾会糊在底上，改取 surfaceContainerLow（深色≈#1A1B21、浅色=白）。
                        AppGlyph({ name: 'profileCheck', glyphSize: 12, tint: this.themeColorSurfaceSecondary })
                      }
                    }.width(26).margin({ right: 2 })
                  }
                  if (chapter.isVolume) {
                    // 上游 `ReaderBookSheet.kt` 卷行是 `ExpandMore` 18dp、`tint = primary`。
                    Image($r('app.media.profile_expand_more')).width(18).height(18)
                      .fillColor(this.themeColorAccent)
                      .rotate({ angle: this.collapsedVolumes.has(chapter.index) ? -90 : 0 })
                      .margin({ right: 4 })
                  }
                  Text(chapter.title).fontSize(chapter.isVolume ? 13 : 12)
                    .fontWeight(chapter.isVolume ? FontWeight.Medium : FontWeight.Normal)
                    .fontColor(chapter.isVolume
                      ? this.themeColorTextPrimary
                      : this.chapterRowForeground(chapter.index))
                    // 上游 `ReaderBookSheet.kt` 章节标题 maxLines = 2，本地原来 1 行把长章名截掉了。
                    .layoutWeight(1).maxLines(2)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                  // 字数直接读预存字段：上游 TocScreen 的章节行也是读 chapter.wordCount，不读正文。
                  // 上游是 `NormalCard(radius 8)` 里一个 8sp 的字数，这里套同形态的小卡片。
                  if (this.showWordCount && chapter.wordCount.length > 0) {
                    Text(chapter.wordCount)
                      .fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary)
                      .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                      .backgroundColor(this.themeColorSurfaceTertiary)
                      .borderRadius(8)
                      .margin({ right: 8 })
                  }
                  if (this.isCurrentChapter(chapter.index)) {
                    Image($r('app.media.app_locate')).width(16).height(16).fillColor(this.themeColorAccent)
                  }
                  // 章节右侧状态槽位，对齐上游 `TocScreen.kt:1166-1258` 的 StatusIcon：
                  // LOADING 是 20dp 的加载指示器，其余状态（SUCCESS_ICON / ERROR / EMPTY / NONE）
                  // 一律 24dp；本地书对应上游 EMPTY，是 24dp 的空占位而不是整块不渲染，
                  // 这样在线书与本地书的行高一致。
                  // 点击：上游 `TocScreen.kt:969-985` 在图标外套一个 Box，`canDownload`（NONE/ERROR）
                  // 时挂 `combinedClickable(onClick = onDownloadClick)` 并把 contentDescription 设成
                  // 「下载章节：/重试下载章节：」，其余状态 `clearAndSetSemantics { }` 不可点。
                  // 本地在图标上直接挂 onClick + `hitTestBehavior(HitTestMode.None)` 的兄弟层不成立，
                  // 改用「可点态挂 onClick、不可点态不挂」的等价写法。
                  if (!appContainer().book.isOnlineBook(this.book)) {
                    // 本地书对应上游 StatusIcon 的 "EMPTY" 分支：
                    // `TocScreen.kt:1195` 的 `"EMPTY" -> Box(Modifier.size(24.dp))` —— 是 24dp 空占位，
                    // 不是整块不渲染；上游每行都留这个槽位，本地书恒为空占位。
                    Row().width(24).height(24).margin({ left: 4 })
                  } else {
                    Row() {
                      if (this.chapterDownloadStateOf(chapter.index) === 'running') {
                        // 上游 "LOADING" -> AppContainedLoadingIndicator(size 20.dp)
                        LoadingProgress().width(20).height(20).color(this.themeColorAccent)
                      } else if (this.chapterDownloadStateOf(chapter.index) === 'done') {
                        // 上游 "SUCCESS_ICON" -> AppIcon(CheckCircle, size 24.dp, tint = secondary)
                        AppGlyph({ name: 'profileCheck', glyphSize: 24, tint: '#7BD88F' })
                      } else if (this.chapterDownloadStateOf(chapter.index) === 'failed') {
                        // 上游 "ERROR" -> AppIcon(Refresh, size 24.dp, tint = error)
                        AppGlyph({ name: 'profileRunningWithErrors', glyphSize: 24, tint: '#E5484D' })
                      } else {
                        // 上游 "NONE" -> AppIcon(DownloadForOffline, size 24.dp, tint = outline 0.5)
                        AppGlyph({ name: 'download', glyphSize: 24, tint: this.themeColorTextTertiary })
                      }
                    }
                    .width(24).height(24).margin({ left: 4 })
                    .transition(TransitionEffect.OPACITY.animation({ duration: 200 })
                      .combine(TransitionEffect.scale({ x: 0.8, y: 0.8 })))
                    .accessibilityText(this.chapterCanDownload(chapter.index)
                      ? this.chapterDownloadActionLabel(chapter.index, chapter.title)
                      : this.chapterDownloadLabel(chapter.index))
                    // 上游只在 canDownload（NONE/ERROR）时挂点击，其余状态清掉语义不可点。
                    .onClick(() => {
                      if (this.chapterCanDownload(chapter.index)) {
                        this.toggleChapterDownload(chapter.index);
                      }
                    })
                  }
                }
                .width('100%')
                // 多级缩进：弹层形态对齐上游 `ReaderBookSheet.kt:915-917` 的
                // `tocLevel.coerceIn(0,6) * 10`；全屏形态对齐 `TocScreen.kt:820-822`
                // 的 `Modifier.tocIndent` = `(tocLevel.coerceIn(0,6) * 16).dp`。
                // 两者都没有基础偏移；右内边距上游是 4dp。
                .padding({
                  left: Math.min(6, Math.max(0, chapter.tocLevel)) * (this.fullscreen ? 16 : 10),
                  right: 4,
                  top: 11,
                  bottom: 11
                })
                .backgroundColor(this.chapterRowBackground(chapter.index))
                .borderRadius(12)
                .onClick(() => {
                  if (this.selectionMode && !chapter.isVolume) {
                    this.toggleChapterSelection(chapter.index);
                    return;
                  }
                  if (chapter.isVolume) { this.toggleVolume(chapter.index); }
                  else { this.onSelectChapter(chapter.index); }
                })
                // 长按章节行进入多选（上游 ReaderBookSheet 多选入口）；卷行长按无动作
                .gesture(LongPressGesture({ duration: 500 }).onAction(() => {
                  if (!chapter.isVolume) { this.enterSelectionMode(chapter.index); }
                }))
              }.margin({ left: 12, right: 12, bottom: 6 })
            }, (chapter: CatalogChapter) => `${chapter.index}`)
          }
          .layoutWeight(1)
          .scrollBar(BarState.Off)
          .onScrollIndex((first: number, _last: number, _center: number) => {
            // 首个可见项变了，偏移从零重新累计。
            this.stickyFirstVisibleIndex = first;
            this.stickyVolumeScrollOffset = 0;
            this.updateStickyVolume(first);
          })
          .onDidScroll((scrollOffset: number, _state: ScrollState) => {
            // 卷标题自己贴顶时，靠累计偏移判断是否已滚出 24vp（上游 `firstVisibleItemScrollOffset > 24`）。
            const before = this.stickyVolumeScrollOffset;
            this.stickyVolumeScrollOffset += Math.abs(scrollOffset);
            if (before <= 24 && this.stickyVolumeScrollOffset > 24) {
              this.updateStickyVolume(this.stickyFirstVisibleIndex);
            }
            // 全屏形态 FAB 显隐：上游 `TocScreen.kt:375-400` 用 snapshotFlow 比较相邻两次
            // (index, offset) 判断方向，下滑隐藏、上滑显示。这里按本次增量正负判方向：
            // scrollOffset > 0 表示内容上移（往下翻），隐藏 FAB。
            if (this.fullscreen && scrollOffset !== 0) {
              this.fabVisible = scrollOffset < 0;
            }
          })
          .onAreaChange(() => this.scrollToCurrentChapter())

          // 吸顶卷头：盖在列表顶部，样式对齐上游 TextCard（圆角 8、内边距 8/6）。
          if (this.stickyVolumeTitle.length > 0) {
            Text(this.stickyVolumeTitle)
              .fontSize(LABEL_SMALL).fontColor('#DCDDE4').maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .padding({ left: 8, right: 8, top: 6, bottom: 6 })
              .backgroundColor(this.themeColorSurfaceSecondary)
              .borderRadius(8)
              .margin({ left: 16, top: 4 })
              .onClick(() => this.scrollToStickyVolume())
          }
          }
        }
      }
      .width('100%')
      .height('100%')
    } else if (tab === 2) {
      // 对齐上游 ReaderBookBookmarksPage：顶部搜索框 + 导出菜单，条目点按编辑、长按跳转。
      Column() {
        Row() {
          TextInput({ placeholder: '搜索', text: this.markQuery })
            .fontSize(BODY_SMALL).fontColor('#E1E2E8').placeholderColor('#A0A2AB')
            .backgroundColor(this.themeColorSurfaceSecondary).layoutWeight(1).borderRadius(12)
            .onChange((value: string) => this.markQuery = value)
          if (this.markQuery.length > 0) {
            AppGlyph({ name: 'profileClose', glyphSize: 16, tint: '#C5C7D0' })
              .width(32)
              // 同上：书签页搜索框的清空按钮，取上游 `R.string.clear`。
              .accessibilityText(Strings.get('clear'))
              .onClick(() => this.markQuery = '')
          }
          Stack({ alignContent: Alignment.Center }) {
            AppGlyph({ name: 'more', glyphSize: 18, tint: this.themeColorTextSecondary })
          }
          .width(32)
          .height(32)
          .onClick(() => { this.bookmarkExportVisible = !this.bookmarkExportVisible; })
          .accessibilityText(Strings.get('more_menu'))
          .bindPopup(this.bookmarkExportVisible, {
            builder: this.BookmarkExportMenu,
            placement: Placement.BottomRight,
            popupColor: '#00000000',
            enableArrow: false,
            autoCancel: true,
            width: CATALOG_MENU_WIDTH,
            onStateChange: (event: PopupStateChangeParam) => { this.bookmarkExportVisible = event.isVisible; }
          })
        }
        .width('100%')
        .padding({ left: 12, right: 12, top: 4, bottom: 8 })
        // 全屏形态（上游 TocScreen）没有这一行：搜索与导出都在顶栏。
        .visibility(this.fullscreen ? Visibility.None : Visibility.Visible)

        if (this.getVisibleBookmarks().length === 0) {
          Column() {
            AppGlyph({ name: 'bookmark', glyphSize: 30, tint: this.themeColorAccent })
            Text(this.markQuery.length > 0 ? '没有找到相关书签' : Strings.get('no_bookmark'))
              .fontSize(TITLE_SMALL).fontColor('#AEB0B9').margin({ top: 8 })
          }
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else {
          List({ scroller: this.bookmarkScroller }) {
            ForEach(this.getVisibleBookmarks(), (bookmark: ReaderBookmark) => {
              ListItem() {
                Column() {
                  Row() {
                    Text(bookmark.chapterName.length > 0 ? bookmark.chapterName
                      : this.getChapterFallbackName(bookmark.chapterIndex))
                      .fontSize(LABEL_MEDIUM)
                      .fontColor(this.isCurrentChapterItem(bookmark.chapterIndex) ? '#F0F1F5' : '#DCDDE4')
                      .layoutWeight(1).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                    if (this.isCurrentChapterItem(bookmark.chapterIndex)) {
                      AppGlyph({ name: 'locate', glyphSize: 16,
                        tint: this.isCurrentChapterItem(bookmark.chapterIndex) ? '#F0F1F5' : '#DCDDE4' })
                    }
                  }.width('100%')
                  if (bookmark.bookText.length > 0) {
                    Text(bookmark.bookText).fontSize(BODY_SMALL).fontColor('#BFC1CA')
                      .maxLines(2).margin({ top: 4 }).textOverflow({ overflow: TextOverflow.Ellipsis })
                  }
                  if (bookmark.content.length > 0) {
                    Text(bookmark.content).fontSize(LABEL_SMALL).fontColor(this.themeColorAccent)
                      .maxLines(2).margin({ top: 4 }).textOverflow({ overflow: TextOverflow.Ellipsis })
                  }
                }
                .width('100%')
                .padding({ left: 12, right: 12, top: 10, bottom: 10 })
                .backgroundColor(this.isCurrentChapterItem(bookmark.chapterIndex) ? this.themeColorSurfaceTertiary : this.themeColorSurfaceSecondary)
                .borderRadius(12)
                .onClick(() => this.onEditBookmark(bookmark.id))
                .gesture(LongPressGesture({ duration: 500 })
                  .onAction((_event: GestureEvent): void => { this.onOpenBookmark(bookmark.id); }))
              }.margin({ left: 12, right: 12, bottom: 6 })
            }, (bookmark: ReaderBookmark) => bookmark.id)
          }
          .width('100%')
          .layoutWeight(1)
          .scrollBar(BarState.Off)
          .onAreaChange(() => this.scrollBookmarksToCurrentChapter())
        }
      }
      .width('100%')
      .height('100%')
    } else {
      // 对齐上游 ReaderBookMarkingsPage：第一行创建时间 + 章名 + 其他书源 + 定位图标。
      if (this.getVisibleMarkings().length === 0) {
        Column() {
          AppGlyph({ name: 'profileNoteAdd', glyphSize: 28, tint: this.themeColorAccent })
          Text(this.markQuery.length > 0 ? '没有找到相关笔记' : Strings.get('feature_bookmarks_no_notes'))
            .fontSize(LABEL_LARGE).fontColor('#AEB0B9').margin({ top: 8 })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Column() {
            ForEach(this.getVisibleMarkings(), (marking: ReaderMarking) => {
              Column() {
                Row() {
                  Text(this.formatCreatedTime(marking.createdAt)).fontSize(LABEL_SMALL).fontColor('#C5C7D0')
                    .layoutWeight(1).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                  Text(marking.chapterName.length > 0 ? marking.chapterName
                    : this.getChapterFallbackName(marking.chapterIndex))
                    .fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary).maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis }).margin({ right: 4 })
                  if (this.isMarkingFromOtherSource(marking)) {
                    Text(Strings.get('marks_other_source')).fontSize(LABEL_SMALL).fontColor('#E57373').margin({ right: 4 })
                  }
                  if (this.isCurrentChapterItem(marking.chapterIndex)) {
                    AppGlyph({ name: 'locate', glyphSize: 12, tint: '#C5C7D0' })
                  }
                }.width('100%')
                if (marking.selectedText.length > 0) {
                  Text(marking.selectedText).fontSize(LABEL_MEDIUM).fontColor('#E0E1E6').lineHeight(LABEL_MEDIUM_LINE_HEIGHT)
                    .maxLines(2).width('100%').margin({ top: 4 })
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                }
                if (marking.note.trim().length > 0) {
                  Text(marking.note).fontSize(BODY_SMALL).fontColor(this.themeColorAccent).lineHeight(BODY_SMALL_LINE_HEIGHT)
                    .maxLines(2).width('100%').margin({ top: 4 })
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                }
              }
              .width('100%').padding({ left: 12, right: 12, top: 10, bottom: 10 })
              .backgroundColor(this.isCurrentChapterItem(marking.chapterIndex) ? this.themeColorSurfaceTertiary : this.themeColorSurfaceSecondary)
              .borderRadius(12).margin({ bottom: 6 })
              .onClick(() => this.onEditMarking(marking.id))
              .gesture(LongPressGesture({ duration: 500 })
                .onAction((_event: GestureEvent): void => { this.onOpenMarking(marking.id); }))
            }, (marking: ReaderMarking) => this.markingItemKey(marking))
          }.padding({ left: 12, right: 12, top: 4, bottom: 24 })
        }.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false }).width('100%').height('100%').scrollBar(BarState.Off)
      }
    }
  }

  build() {
    if (this.fullscreen) {
      this.fullscreenBuild()
    } else {
      this.sheetBuild()
    }
  }

  /**
   * 全屏目录页，对齐上游 `TocScreen`（`useNewTocSheet` 关闭时的老路子）：
   * AppScaffold + DynamicTopAppBar（标题/副标题/搜索/更多下拉 + 底部页签行）
   * + 三页签内容 + FAB 菜单（定位当前阅读/移到顶部/移到底部/全部下载）。
   * 与阅读页内弹层的差别：没有「信息」页、没有书封行、有顶栏与 FAB。
   */
  @Builder
  private fullscreenBuild() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        AppTopBar({
          title: this.fullscreenTitle(),
          subtitle: this.fullscreenSubtitle(),
          collapsed: this.fullscreenCollapsed,
          hasNavigation: true,
          navigationIcon: () => {
            // 上游 `DynamicTopAppBar` 的选择态把返回换成关闭：这里多选时同样退出多选。
            if (this.selectionMode) {
              TopBarBackButton({ onSelect: () => this.clearChapterSelection() })
            } else {
              TopBarBackButton({ onSelect: () => this.onBack() })
            }
          },
          actions: () => { this.fullscreenTopActions() }
        })

        // 上游 `DynamicTopAppBar` 的 bottomContent：搜索条（`state.isSearch` 时展开）+ 页签行。
        if (this.fullscreenSearchMode) {
          Row() {
            AppGlyph({ name: 'search', glyphSize: 17, tint: this.themeColorTextTertiary })
              .margin({ right: 9 })
            TextInput({ placeholder: '搜索章节', text: this.fullscreenTab === 0 ? this.query : this.markQuery })
              .fontSize(BODY_SMALL).fontColor(this.themeColorTextPrimary)
              .placeholderColor(this.themeColorTextTertiary)
              .backgroundColor(Color.Transparent).layoutWeight(1)
              .enterKeyType(EnterKeyType.Search)
              .onChange((value: string) => {
                if (this.fullscreenTab === 0) {
                  this.query = value;
                } else {
                  this.markQuery = value;
                }
              })
            if ((this.fullscreenTab === 0 ? this.query : this.markQuery).length > 0) {
              AppGlyph({ name: 'profileClose', glyphSize: 14, tint: this.themeColorTextSecondary })
                .margin({ left: 6 })
                .onClick(() => {
                  if (this.fullscreenTab === 0) {
                    this.query = '';
                  } else {
                    this.markQuery = '';
                  }
                })
                .accessibilityText(Strings.get('clear'))
            }
          }
          .width('100%').padding({ left: 14, right: 14, top: 9, bottom: 9 })
          .margin({ left: 16, right: 16, bottom: 8 })
          .backgroundColor(this.themeColorSurfaceSecondary)
          .borderRadius(22)
          .transition(TransitionEffect.OPACITY.combine(TransitionEffect.scale({ x: 1, y: 0.6 }))
            .animation({ curve: curves.springMotion(0.3, 0.85) }))
        }

        // 页签行：上游 `AppTabRow(tabTitles = listOf(chapter_list, bookmark, marks))` +
        // 目录页右侧的卷管理按钮（`SmallToggleButton` + 快捷跳转下拉）。
        Row() {
          ForEach([0, 1, 2], (index: number) => {
            Column() {
              Text(this.fullscreenTabLabel(index))
                .fontSize(BODY_SMALL)
                .fontWeight(this.fullscreenTab === index ? FontWeight.Medium : FontWeight.Normal)
                .fontColor(this.fullscreenTab === index ? this.themeColorAccent : this.themeColorTextSecondary)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              // 下划线指示器：上游 PrimaryTabRow 的 secondaryIndicator。
              Row()
                .height(2)
                .width(24)
                .borderRadius(1)
                .backgroundColor(this.fullscreenTab === index ? this.themeColorAccent : Color.Transparent)
                .margin({ top: 6 })
            }
            .layoutWeight(1)
            .padding({ top: 8, bottom: 6 })
            .onClick(() => this.switchFullscreenTab(index))
          }, (index: number) => `fullscreen_tab_${index}`)
          if (this.fullscreenTab === 0 && this.hasVolumes()) {
            Stack({ alignContent: Alignment.Center }) {
              AppGlyph({ name: 'list', glyphSize: 18, tint: this.themeColorTextSecondary })
            }
            .width(40).height(40).borderRadius(20)
            .onClick(() => { this.volumeMenuVisible = !this.volumeMenuVisible; })
            .accessibilityText(Strings.get('volume_management'))
            .bindPopup(this.volumeMenuVisible, {
              builder: this.VolumeMenu,
              placement: Placement.BottomRight,
              popupColor: '#00000000',
              enableArrow: false,
              autoCancel: true,
              width: CATALOG_MENU_WIDTH,
              onStateChange: (event: PopupStateChangeParam) => { this.volumeMenuVisible = event.isVisible; }
            })
          }
        }
        .width('100%')
        .padding({ left: 16, right: 8 })

        // 三页内容：目录 / 书签 / 笔记（上游 `HorizontalPager` 三页）。
        Swiper() {
          ForEach([0, 1, 2], (index: number) => {
            // 复用弹层那套内容：目录页 1、书签页 2、笔记页 3（弹层的 0 是信息页）。
            this.CatalogTabPage(index + 1)
          }, (index: number) => `fullscreen_page_${index}`)
        }
        .index(this.fullscreenTab)
        .loop(false)
        .indicator(false)
        .onChange((index: number) => {
          this.fullscreenTab = index;
          if (index === 0) {
            this.scrollToCurrentChapterFullscreen();
          } else if (index === 1) {
            this.scrollBookmarksToCurrentChapter();
          }
        })
        .layoutWeight(1)
        .width('100%')
      }
      .width('100%')
      .height('100%')

      // FAB：上游 `AppFloatingActionButtonMenu`（56dp 圆角方形，展开后弹出四项菜单）。
      // 显隐由列表滚动方向驱动（`shouldShowFab = isOnTocPage && !isSelectionMode && isFabVisible`）。
      if (this.fullscreenTab === 0 && !this.selectionMode && this.fabVisible) {
        Stack({ alignContent: Alignment.Center }) {
          AppGlyph({
            name: this.fabMenuExpanded ? 'profileClose' : 'menuOpen',
            glyphSize: 24,
            tint: this.themeColorPrimary
          })
        }
        .width(56).height(56).borderRadius(16)
        .backgroundColor(this.themeColorPrimaryContainer)
        .margin({ right: 16, bottom: 24 })
        .onClick(() => { this.fabMenuExpanded = !this.fabMenuExpanded; })
        .accessibilityText(Strings.get('menu'))
        .bindPopup(this.fabMenuExpanded, {
          builder: this.FabMenu,
          placement: Placement.TopRight,
          popupColor: '#00000000',
          enableArrow: false,
          autoCancel: true,
          width: CATALOG_MENU_WIDTH,
          onStateChange: (event: PopupStateChangeParam) => { this.fabMenuExpanded = event.isVisible; }
        })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.themeColorSurfacePrimary)
  }

  /**
   * 阅读页内弹层形态（上游 `ReaderBookSheet`）：四页签 + 书封行，压在纸面上。
   * 由外层 `build()` 按 `fullscreen` 分流。
   */
  @Builder
  private sheetBuild() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('#99000000')
        .accessibilityLevel('no')
        .onClick(() => this.onBack())

      Column() {
        Row()
          .width(32)
          .height(4)
          .backgroundColor(this.themeColorTextSecondary)
          .borderRadius(4)
          .margin({ top: 9, bottom: 16 })
          // 抓手是纯装饰件（上游 `ReaderBookSheet.kt` 的拖拽指示条没有 contentDescription）。
          .accessibilityLevel('no')
          .onClick(() => this.onBack())

        Row() {
          // 上游 `ReaderBookSheet.kt` 的书封是 `width(40.dp) + aspectRatio(5/7)` = 40×56，
          // 点击书封同样进书籍详情。
          // 本地 `mini: true` 是 48×68，偏大一圈。
          BookCover({ book: this.book, displayWidth: 40, displayHeight: 56, applyAspectRatio: true })
            .onClick(() => this.onOpenBookInfo())
          Column() {
            // 上游书名 `labelLargeEmphasized`（14sp Medium）、maxLines 2、可点进详情。
            Text(this.book.title).fontSize(LABEL_LARGE).fontWeight(FontWeight.Medium)
              .fontColor(this.themeColorTextPrimary).maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .onClick(() => this.onOpenBookInfo())
            // 上游副标题 `labelSmallEmphasized` + `basicMarquee()`：长章名滚动而不是截断。
            Text(this.book.lastChapter).fontSize(LABEL_SMALL).fontColor(this.themeColorTextSecondary)
              .margin({ top: 4 }).maxLines(1)
              .textOverflow({ overflow: TextOverflow.MARQUEE })
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
          .margin({ left: 12 })
          Text(this.getCurrentChapterNumber().toString() + ' / ' + this.chapterRows.length.toString())
            .fontSize(LABEL_SMALL)
            .fontColor(this.themeColorTextPrimary)
            .padding({ left: 9, right: 9, top: 6, bottom: 6 })
            .backgroundColor(this.themeColorSurfaceTertiary)
            .borderRadius(14)
        }
        .width('100%')
        .padding({ left: 14, right: 14, bottom: 12 })

        Row() {
          ForEach([0, 1, 2, 3], (index: number) => {
            // 上游 `CardTabRow.kt:118`：`labelMediumEmphasized`（12sp Medium），水平内边距 8dp。
            Text(this.getTabLabel(index))
              .fontSize(BODY_SMALL)
              .fontWeight(this.selectedTab === index ? FontWeight.Medium : FontWeight.Normal)
              .fontColor(this.selectedTab === index ? this.themeColorTextPrimary : this.themeColorTextSecondary)
              .textAlign(TextAlign.Center)
              .layoutWeight(1)
              .padding({ left: 8, right: 8, top: 8, bottom: 8 })
              .backgroundColor(this.selectedTab === index ? this.themeColorSurfaceElevated : Color.Transparent)
              .borderRadius(12)
              .margin({ left: index === 0 ? 12 : 4, right: index === 3 ? 12 : 4 })
              .animation({ duration: 200, curve: Curve.EaseInOut })
              .onClick(() => {
                this.selectedTab = index;
                if (index === 1) { this.scrollToCurrentChapter(); }
              })
              // 上游前三页长按 = 关 sheet + 开全屏页，本地没有全屏目录路由，未实现。
          }, (index: number) => index.toString())
        }
        .width('100%')
        .margin({ bottom: 10 })

        Swiper() {
          ForEach([0, 1, 2, 3], (index: number) => {
            this.CatalogTabPage(index)
          }, (index: number) => index.toString())
        }
        .index(this.selectedTab)
        .loop(false)
        .indicator(false)
        .onChange((index: number) => {
          this.selectedTab = index;
          if (index === 1) { this.scrollToCurrentChapter(); }
        })
        .layoutWeight(1)
        .width('100%')
      }
      .width('100%')
      .height('72%')
      // 上游 `AppModalBottomSheet.kt:62-64` 底色是 `surfaceContainer`，圆角走 M3 `large` = 16dp。
      .backgroundColor(this.themeColorSurfaceElevated)
      .borderRadius({ topLeft: 16, topRight: 16 })
    }
    .width('100%')
    .height('100%')
  }
}

@Component
struct CatalogInformationRow {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @Prop label: string = '';
  @Prop value: string = '';

  build() {
    Column() {
      Text(this.label)
        .fontSize(LABEL_SMALL)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.themeColorAccent)
      Text(this.value.trim().length > 0 ? this.value : '--')
        .fontSize(TITLE_SMALL)
        .fontColor(this.themeColorTextSecondary)
        .lineHeight(TITLE_SMALL_LINE_HEIGHT)
        .margin({ top: 3 })
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 10, bottom: 10 })
    .backgroundColor(this.themeColorSurfaceSecondary)
    .borderRadius(14)
  }
}
