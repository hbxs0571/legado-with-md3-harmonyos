/**
 * 「所有书签」页 —— 容器驱动版。
 *
 * 对齐上游 `legado-with-MD3/app/src/main/java/io/legado/app/ui/book/bookmark/AllBookmarkScreen.kt`
 * （513 行）。页面只做三件事：把状态画出来、把用户动作翻译成 intent、消费容器发来的 effect。
 * 所有取数/过滤/排序/写盘都在 `AllBookmarkViewModel.ets`，页面不碰仓储。
 *
 * 本地与上游的两处结构差异：
 * 1. 上游 `AnimatedContent` 四态 → 本地 `if/else` 分支（ArkUI 无对应物）。
 * 2. 上游 `HorizontalPager` → 本地 `Swiper`（两个 tab 页），索引即 `selectedTab`。
 *
 * 批5（任务书 :152 / :153）批准的偏离，上游没有但保留：
 * - 排列方向开关（顶栏选择模式里的「方向」按钮）；
 * - 选择模式 + 批量删除 / 批量导出。
 */
import { picker } from '@kit.CoreFileKit';
import { AppTopBar, TopBarBackButton, TopBarButton } from '../components/TopBar';
import { AppTabRow } from '../components/AppTabRow';
import { SearchBar } from '../components/booksource/SearchBar';
import { BookCover } from '../components/BookCover';
import { UiMenuItem, UiMenuPanel } from '../components/UiMenu';
import { ReaderSheetShell } from '../components/ReaderSheetShell';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { Strings } from '../lib/Strings';
import { appContainer } from '../di/AppContainer';
import {
  BODY_MEDIUM, LABEL_LARGE, LABEL_MEDIUM, LABEL_SMALL, TITLE_MEDIUM
} from '../components/typography/TypographyTokens';
import { SPACE_4, SPACE_8, SPACE_12, SPACE_16, SPACE_24 } from '../components/UiTokens';
import {
  AllBookmarkBookUi, AllBookmarkDetailItemUi, AllBookmarkEffect, AllBookmarkIntent,
  AllBookmarkUiState,
  allBookmarkIntentCloseBook, allBookmarkIntentDeleteBookmark, allBookmarkIntentDeleteEntries,
  allBookmarkIntentExport, allBookmarkIntentExportSelected, allBookmarkIntentOpenBook,
  allBookmarkIntentSetSearchQuery, allBookmarkIntentTargetConsumed,
  allBookmarkIntentToggleSortDescending, allBookmarkIntentUpdateBookmark,
  emptyAllBookmarkUiState
} from '../domain/contract/AllBookmarkContract';
import { AllBookmarkViewModel } from '../viewmodel/AllBookmarkViewModel';
import { ReaderBookmark } from '../model/ReaderBookmark';
import { ReaderBookmarkExporter } from '../data/repository/ReaderBookmarkExporter';
import { Book } from '../model/Book';

/** 上游 DETAIL_TEXT_MAX_LINES = 3（AllBookmarkScreen.kt:55）。 */
const DETAIL_TEXT_MAX_LINES: number = 3;
/** 上游 BookOverview 封面宽 52.dp、宽高比 5f/7f（AllBookmarkScreen.kt:386-390）。 */
const COVER_WIDTH: number = 52;
const COVER_HEIGHT: number = 73;
/** 上游 GlassCard 圆角：总览 16.dp（:352）、明细 14.dp（:418）。 */
const OVERVIEW_CARD_RADIUS: number = 16;
const DETAIL_CARD_RADIUS: number = 14;
/** 上游卡片内边距：总览 12.dp（:360）、明细 16.dp（:423）。 */
const OVERVIEW_CARD_PADDING: number = 12;
const DETAIL_CARD_PADDING: number = 16;
/** 上游 `Arrangement.spacedBy(8.dp)`。 */
const LIST_SPACING: number = 8;
/** 与 DiscoverPage 的搜索行同高。 */
const SEARCH_ROW_HEIGHT: number = 56;
/** 与 ProfileSubPages 的 PROFILE_MENU_WIDTH 同宽（:243）。 */
const MENU_WIDTH: number = 260;
/** 上游空态颜文字字号 32.sp（EmptyMessage.kt:56）。 */
const EMPTY_FACE_SIZE: number = 32;
/** 上游空态颜文字（EmptyMessage.kt 默认 7 个，本地与原页一致）。 */
const EMPTY_FACES: string[] = [
  '(；′⌒`)', '(つ﹏⊂)', '(•̀ᴗ•́)و', '(๑•́ ₃ •̀๑)', '(눈‸눈)', '(ಥ﹏ಥ)', '(｡•́︿•̀｡)'
];
/** 三页 Swiper 只用于明细页；索引与上游 BOOKMARK_TAB=0 / NOTE_TAB=1 一致。 */
const BOOKMARK_TAB: number = 0;
const NOTE_TAB: number = 1;

@Component
export struct AllBookmarksPage {
  onBack: () => void = () => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};
  /** 跳进阅读器定位书签 / 笔记；上游 AllBookmarkScreen 没有这条路径，本地保留旧页入口。 */
  onOpenBookmark: (bookmarkId: string) => void = (_bookmarkId: string) => {};
  onOpenMarking: (markingId: string) => void = (_markingId: string) => {};

  @State private uiState: AllBookmarkUiState = emptyAllBookmarkUiState();
  private model: AllBookmarkViewModel | undefined = undefined;
  private hostContext: Context | undefined = undefined;

  /** 上游 `showSearch by remember(selectedBook?.key)`：换书时重置显隐。 */
  @State private showSearch: boolean = false;
  @State private showExportMenu: boolean = false;
  @State private selectedTab: number = BOOKMARK_TAB;
  @State private emptyFaceIndex: number = 0;

  /** 编辑弹层（上游 DetailList 的 `editingBookmark`）。 */
  @State private editingBookmark: ReaderBookmark | undefined = undefined;
  @State private editNote: string = '';
  @State private editBookText: string = '';
  @State private showDeleteConfirm: boolean = false;

  /** 批5 :152 选择模式。 */
  @State private selectionMode: boolean = false;
  @State private selectedIds: string[] = [];

  private bookmarkScroller: Scroller = new Scroller();
  private noteScroller: Scroller = new Scroller();

  // 私密开关：容器把 locked 算进状态，这里订阅 StorageProp，变化时显式重算一次
  // （上游靠 privateAccessGateway 两条流驱动，本地没有流）。
  @StorageProp('privateEnabled') @Watch('onPrivateChanged') privateEnabled: boolean = false;
  @StorageProp('privateUnlocked') @Watch('onPrivateChanged') privateUnlocked: boolean = false;
  @StorageProp('privateGrantedBookKeys') @Watch('onPrivateChanged') privateGrantedBookKeys: string[] = [];
  @StorageProp('privateGrantedBookIds') @Watch('onPrivateChanged') privateGrantedBookIds: number[] = [];

  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceContainer') themeColorSurfaceContainer: string = '#F1F2F6';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorOnSurface') themeColorOnSurface: string = '#1B1C22';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#4A4C55';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @StorageProp('themeAppBackground') themeAppBackground: string = '';

  aboutToAppear(): void {
    const context = this.getUIContext().getHostContext();
    this.hostContext = context;
    this.model = new AllBookmarkViewModel();
    this.model.bindStateSink((state: AllBookmarkUiState): void => {
      this.uiState = state;
    });
    this.model.bindEffectSink((effect: AllBookmarkEffect): void => {
      this.onEffect(effect);
    });
    if (context !== undefined) {
      this.model.initialize(context);
    }
  }

  aboutToDisappear(): void {
    this.model?.dispose();
    this.model = undefined;
  }

  private onPrivateChanged(): void {
    this.model?.refresh();
  }

  private onEffect(effect: AllBookmarkEffect): void {
    if (effect.message.length === 0) { return; }
    this.getUIContext().getPromptAction().showToast({ message: effect.message, duration: 2000 });
  }

  private dispatch(intent: AllBookmarkIntent): void {
    this.model?.onIntent(intent);
  }

  private handleBack(): void {
    if (this.selectionMode) {
      this.exitSelectionMode();
      return;
    }
    if (this.uiState.selectedBook !== undefined) {
      this.dispatch(allBookmarkIntentCloseBook());
      this.showSearch = false;
      this.selectedTab = BOOKMARK_TAB;
      return;
    }
    this.onBack();
  }

  /** 上游顶栏标题：进书后显示书名，否则 all_bookmark。 */
  private title(): string {
    const selected = this.uiState.selectedBook;
    return selected === undefined ? Strings.get('all_bookmark') : selected.key.name;
  }

  /** 搜索框 placeholder（上游 :236-244）。 */
  private searchPlaceholder(): string {
    if (this.uiState.selectedBook === undefined) {
      return Strings.get('feature_bookmarks_search_notes');
    }
    const tabLabel = this.selectedTab === BOOKMARK_TAB
      ? Strings.get('bookmark') : Strings.get('bookmark_mark_note');
    return Strings.format('feature_bookmarks_search_current', [tabLabel]);
  }

  private tabTitles(): string[] {
    const selected = this.uiState.selectedBook;
    const bookmarks = selected === undefined ? 0 : selected.bookmarkCount;
    const markings = selected === undefined ? 0 : selected.markingCount;
    return [
      `${Strings.get('bookmark')} ${bookmarks}`,
      `${Strings.get('bookmark_mark_note')} ${markings}`
    ];
  }

  private visibleItems(tab: number): AllBookmarkDetailItemUi[] {
    const kind = tab === BOOKMARK_TAB ? 'bookmark' : 'note';
    return this.uiState.detailItems.filter((item: AllBookmarkDetailItemUi): boolean => item.kind === kind);
  }

  /** 上游 OpenBook 会带 matchedMarkingId 定位笔记页；这里在列表挂载后滚过去。 */
  private openBook(book: AllBookmarkBookUi): void {
    const target = book.matchedMarkingId;
    this.dispatch(allBookmarkIntentOpenBook(book.key, target));
    this.showSearch = false;
    this.selectedTab = target.length > 0 ? NOTE_TAB : BOOKMARK_TAB;
    if (target.length > 0) {
      setTimeout(() => {
        const index = this.visibleItems(NOTE_TAB)
          .findIndex((item: AllBookmarkDetailItemUi): boolean => item.recordId === target);
        if (index >= 0) { this.noteScroller.scrollToIndex(index, true); }
        this.dispatch(allBookmarkIntentTargetConsumed());
      }, 120);
    }
  }

  private onTabSelected(index: number): void {
    this.selectedTab = index;
    // 上游：切 tab 清搜索词（:264）
    this.dispatch(allBookmarkIntentSetSearchQuery(''));
  }

  private randomizeEmptyFace(): void {
    this.emptyFaceIndex = Math.floor(Math.random() * EMPTY_FACES.length);
  }

  /** 构造给 BookCover 用的临时 Book；封面图走 overrideCoverUri。 */
  private coverBook(book: AllBookmarkBookUi): Book {
    return {
      id: book.bookId,
      title: book.key.name,
      author: book.key.author,
      category: '',
      lastChapter: '',
      progress: 0,
      isLocal: true
    };
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Column() {
        AppTopBar({
          title: this.title(),
          hasNavigation: true,
          hasBottomContent: this.showSearch,
          bottomContentHeight: SEARCH_ROW_HEIGHT,
          navigationIcon: () => { this.navSlot() },
          actions: () => { this.topActions() },
          bottomContent: () => { this.searchRow() }
        })

        this.bodyArea()
      }
      .width('100%')
      .height('100%')
      .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent
        : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
      .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP])

      if (this.editingBookmark !== undefined) {
        this.EditSheet()
      }
      if (this.showDeleteConfirm) {
        this.DialogMask()
        this.DeleteConfirmDialog()
      }
      if (this.selectionMode) {
        this.SelectionBar()
      }
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  private navSlot() {
    TopBarBackButton({ onSelect: () => this.handleBack() })
  }

  @Builder
  private topActions() {
    // 批5 :153：选择模式下的方向开关（上游无此入口，任务书批准）
    if (this.selectionMode) {
      TopBarButton({
        icon: 'swap',
        accessibilityLabel: Strings.get('sort'),
        showDivider: false,
        onSelect: () => this.dispatch(allBookmarkIntentToggleSortDescending())
      })
    }
    TopBarButton({
      icon: 'search',
      accessibilityLabel: Strings.get('search'),
      showDivider: false,
      onSelect: () => {
        this.showSearch = !this.showSearch;
        if (!this.showSearch) { this.dispatch(allBookmarkIntentSetSearchQuery('')); }
      }
    })
    if (this.uiState.selectedBook !== undefined) {
      // 上游 MoreVert：进书后才出现，导出 JSON / Markdown（:203-230）
      Column() {
        TopBarButton({
          icon: 'more',
          menuMode: true,
          accessibilityLabel: Strings.get('more_menu')
        })
      }
      .onClick(() => { this.showExportMenu = !this.showExportMenu; })
      .bindPopup(this.showExportMenu, {
        builder: () => { this.ExportMenu(); },
        placement: Placement.BottomRight,
        popupColor: '#00000000',
        enableArrow: false,
        autoCancel: true,
        onStateChange: (event: PopupStateChangeParam) => {
          if (!event.isVisible) { this.showExportMenu = false; }
        }
      })
      // 批5 :152：进书后可切选择模式
      TopBarButton({
        icon: 'selectAll',
        accessibilityLabel: Strings.get('select_all'),
        showDivider: false,
        onSelect: () => this.enterSelectionMode()
      })
    }
  }

  @Builder
  private ExportMenu() {
    UiMenuPanel({
      items: [
        { key: 'json', title: Strings.get('export_bookmarks_json') },
        { key: 'markdown', title: Strings.get('export_bookmarks_markdown') }
      ] as UiMenuItem[],
      panelWidth: MENU_WIDTH,
      onSelect: (key: string) => {
        this.showExportMenu = false;
        this.requestExport(key === 'markdown', false);
      }
    })
  }

  @Builder
  private searchRow() {
    Row() {
      SearchBar({
        query: this.uiState.searchQuery,
        placeholder: this.searchPlaceholder(),
        showClear: this.uiState.searchQuery.length > 0,
        autoFocus: true,
        onQueryChange: (value: string) => this.dispatch(allBookmarkIntentSetSearchQuery(value)),
        onClear: () => this.dispatch(allBookmarkIntentSetSearchQuery(''))
      })
    }
    .width('100%')
    .height(SEARCH_ROW_HEIGHT)
    .padding({ left: SPACE_16, right: SPACE_16, top: SPACE_4, bottom: SPACE_4 })
  }

  @Builder
  private bodyArea() {
    if (this.uiState.isLoading) {
      this.EmptyState(Strings.get('loading'), true)
    } else if (this.uiState.selectedBook === undefined && this.uiState.books.length === 0) {
      this.EmptyState(
        this.uiState.searchQuery.length > 0
          ? Strings.get('feature_bookmarks_no_matching_notes') : Strings.get('no_bookmark'), false)
    } else if (this.uiState.selectedBook === undefined) {
      this.OverviewList()
    } else {
      this.DetailArea()
    }
  }

  @Builder
  private EmptyState(message: string, loading: boolean) {
    Column({ space: SPACE_8 }) {
      if (loading) {
        LoadingProgress().width(32).height(32).color(this.themeColorAccent)
      } else {
        Text(EMPTY_FACES[this.emptyFaceIndex])
          .fontSize(EMPTY_FACE_SIZE)
          .fontColor(this.themeColorOnSurface)
          .onClick(() => this.randomizeEmptyFace())
      }
      Text(message)
        .fontSize(LABEL_MEDIUM)
        .fontColor(this.themeColorOnSurfaceVariant)
        .maxLines(2)
        .textAlign(TextAlign.Center)
        .padding({ left: SPACE_16, right: SPACE_16 })
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  private OverviewList() {
    List({ space: LIST_SPACING }) {
      ForEach(this.uiState.books, (book: AllBookmarkBookUi) => {
        ListItem() {
          this.OverviewCard(book)
        }
      }, (book: AllBookmarkBookUi) => `${book.key.name}|${book.key.author}`)
    }
    .width('100%')
    .layoutWeight(1)
    .padding({ left: SPACE_16, right: SPACE_16, top: SPACE_8, bottom: 120 })
    .scrollBar(BarState.Off)
  }

  @Builder
  private OverviewCard(book: AllBookmarkBookUi) {
    Row({ space: SPACE_16 }) {
      Column() {
        // 上游锁定态整块文字不渲染（只留模糊封面）；本章不铺占位条、不显示「已隐藏」。
        if (!book.locked) {
          Text(book.key.name)
            .fontSize(TITLE_MEDIUM)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.themeColorOnSurface)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          if (book.key.author.length > 0) {
            Text(book.key.author)
              .fontSize(LABEL_MEDIUM)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.themeColorOnSurfaceVariant)
              .maxLines(1)
          }
          Text(Strings.format('feature_bookmarks_counts', [book.bookmarkCount, book.markingCount]))
            .fontSize(LABEL_SMALL)
            .fontColor(this.themeColorOnSurfaceVariant)
            .maxLines(1)
          if (book.matchedMarkingId.length > 0) {
            Text(Strings.get('feature_bookmarks_match_hint'))
              .fontSize(LABEL_SMALL)
              .fontColor(this.themeColorAccent)
              .maxLines(1)
          }
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      BookCover({
        book: this.coverBook(book),
        displayWidth: COVER_WIDTH,
        displayHeight: COVER_HEIGHT,
        cornerRadius: 4,
        overrideCoverUri: book.coverPath,
        locked: book.locked
      })
    }
    .width('100%')
    .padding(OVERVIEW_CARD_PADDING)
    .backgroundColor(this.themeColorSurfaceContainer)
    .borderRadius(OVERVIEW_CARD_RADIUS)
    .onClick(() => this.openBook(book))
  }

  @Builder
  private DetailArea() {
    Column() {
      AppTabRow({
        titles: this.tabTitles(),
        selectedIndex: this.selectedTab,
        scrollable: false,
        onSelect: (index: number) => this.onTabSelected(index)
      })
      Swiper() {
        ForEach([BOOKMARK_TAB, NOTE_TAB], (tab: number) => {
          this.DetailPage(tab)
        }, (tab: number) => `${tab}`)
      }
      .layoutWeight(1)
      .width('100%')
      .index(this.selectedTab)
      .loop(false)
      .indicator(false)
      .onChange((index: number) => this.onTabSelected(index))
    }
    .width('100%')
    .layoutWeight(1)
  }

  @Builder
  private DetailPage(tab: number) {
    Column() {
      if (this.visibleItems(tab).length === 0) {
        this.EmptyState(
          this.uiState.searchQuery.length > 0
            ? Strings.get('feature_bookmarks_no_matching_notes')
            : (tab === BOOKMARK_TAB ? Strings.get('no_bookmark') : Strings.get('feature_bookmarks_no_notes')),
          false)
      } else {
        List({ space: LIST_SPACING,
          scroller: tab === NOTE_TAB ? this.noteScroller : this.bookmarkScroller }) {
          ForEach(this.visibleItems(tab), (item: AllBookmarkDetailItemUi) => {
            ListItem() {
              this.DetailCard(item)
            }
          }, (item: AllBookmarkDetailItemUi) => item.stableId)
        }
        .width('100%')
        .layoutWeight(1)
        .padding({ left: SPACE_16, right: SPACE_16, top: SPACE_4, bottom: 120 })
        .scrollBar(BarState.Off)
      }
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  private DetailCard(item: AllBookmarkDetailItemUi) {
    Column({ space: SPACE_8 }) {
      Text(item.chapterName.length > 0 ? item.chapterName
        : Strings.format('feature_bookmarks_chapter_fallback', [item.chapterIndex + 1]))
        .fontSize(LABEL_LARGE)
        .fontColor(this.themeColorAccent)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })

      Text(item.excerpt)
        .fontSize(LABEL_MEDIUM)
        .fontColor(this.themeColorOnSurface)
        .maxLines(DETAIL_TEXT_MAX_LINES)
        .textOverflow({ overflow: TextOverflow.Ellipsis })

      if (item.note.length > 0) {
        Text(item.note)
          .fontSize(LABEL_MEDIUM)
          .fontColor(this.themeColorOnSurfaceVariant)
          .maxLines(DETAIL_TEXT_MAX_LINES)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
    }
    .width('100%')
    // 上游 DetailList 的 Column 默认左对齐（Compose Column 的 horizontalAlignment = Start）；
    // ArkUI Column 默认 Center，必须显式设 Start，否则章名/正文/备注会居中。
    .alignItems(HorizontalAlign.Start)
    .padding(DETAIL_CARD_PADDING)
    .backgroundColor(this.themeColorSurfaceContainer)
    .borderRadius(DETAIL_CARD_RADIUS)
    .onClick(() => {
      if (this.selectionMode) {
        this.toggleSelection(item.stableId);
        return;
      }
      this.openEditor(item);
    })
    .gesture(LongPressGesture().onAction(() => {
      if (this.selectionMode) { return; }
      this.openEditor(item);
    }))
  }

  private openEditor(item: AllBookmarkDetailItemUi): void {
    // 上游 DetailList：只有 SavedBookmark 点击/长按才开编辑面板；Marking 无动作。
    if (item.kind !== 'bookmark' || item.bookmark === undefined) { return; }
    this.editingBookmark = item.bookmark;
    this.editBookText = item.bookmark.bookText;
    this.editNote = item.bookmark.content;
  }

  @Builder
  private EditSheet() {
    ReaderSheetShell({
      panelColor: this.themeColorSurfaceTertiary,
      panelHeight: '80%',
      onDismiss: () => { this.editingBookmark = undefined; }
    }) {
      Column() {
        // 上游 AppModalBottomSheet title = 章名，左 Delete 右 Check（:189-196）
        Row({ space: SPACE_8 }) {
          Text(this.editorTitle())
            .fontSize(TITLE_MEDIUM)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.themeColorOnSurface)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
          Button(Strings.get('delete'))
            .fontSize(LABEL_MEDIUM)
            .fontColor(this.themeColorAccent)
            .backgroundColor(this.themeColorSurfaceContainer)
            .borderRadius(20)
            .height(40)
            .onClick(() => { this.showDeleteConfirm = true; })
          Button(Strings.get('action_save'))
            .fontSize(LABEL_MEDIUM)
            .fontColor(this.themeColorSurfacePrimary)
            .backgroundColor(this.themeColorAccent)
            .borderRadius(20)
            .height(40)
            .onClick(() => this.saveEditor())
        }
        .width('100%')
        .padding({ top: SPACE_8, bottom: SPACE_12 })

        this.EditField(Strings.get('bookmark_original_text'), 10, this.editBookText,
          (value: string) => { this.editBookText = value; })
        this.EditField(Strings.get('bookmark_note'), 5, this.editNote,
          (value: string) => { this.editNote = value; })
      }
      .width('100%')
      .padding({ left: SPACE_16, right: SPACE_16, bottom: SPACE_24 })
    }
  }

  private editorTitle(): string {
    const bookmark = this.editingBookmark;
    if (bookmark === undefined) { return ''; }
    if (bookmark.chapterName.length > 0) { return bookmark.chapterName; }
    return Strings.format('feature_bookmarks_chapter_fallback', [bookmark.chapterIndex + 1]);
  }

  @Builder
  private EditField(label: string, maxLines: number, value: string,
    onChange: (value: string) => void) {
    // 上游 AppTextFieldSurface 的 label 是 Material3 TextField 的浮动 label（左对齐），
    // ArkUI Column 默认 Center 会让标签居中，显式设 Start 对齐上游。
    Column({ space: SPACE_4 }) {
      Text(label)
        .fontSize(LABEL_SMALL)
        .fontColor(this.themeColorTextTertiary)
      TextArea({ text: value })
        .fontSize(BODY_MEDIUM)
        .fontColor(this.themeColorOnSurface)
        .backgroundColor(this.themeColorSurfaceContainer)
        .borderRadius(4)
        .width('100%')
        .height(maxLines >= 10 ? 200 : 120)
        .onChange((next: string) => onChange(next))
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .margin({ bottom: SPACE_12 })
  }

  private saveEditor(): void {
    const bookmark = this.editingBookmark;
    if (bookmark === undefined) { return; }
    const updated: ReaderBookmark = {
      id: bookmark.id,
      bookId: bookmark.bookId,
      bookName: bookmark.bookName,
      bookAuthor: bookmark.bookAuthor,
      bookUrl: bookmark.bookUrl,
      chapterIndex: bookmark.chapterIndex,
      chapterName: bookmark.chapterName,
      chapterPosition: bookmark.chapterPosition,
      bookText: this.editBookText,
      content: this.editNote,
      createdAt: bookmark.createdAt
    };
    this.dispatch(allBookmarkIntentUpdateBookmark(updated));
    this.editingBookmark = undefined;
  }

  @Builder
  private DialogMask() {
    Column()
      .width('100%').height('100%')
      .backgroundColor('#99000000')
      .accessibilityLevel('no')
      .onClick(() => { this.showDeleteConfirm = false; })
  }

  @Builder
  private DeleteConfirmDialog() {
    Column() {
      AppAlertDialog({
        title: Strings.get('confirm_delete_bookmark'),
        text: Strings.get('delete_bookmark_message'),
        confirmText: Strings.get('delete'),
        dismissText: Strings.get('cancel'),
        onConfirm: () => {
          const bookmark = this.editingBookmark;
          if (bookmark !== undefined) { this.dispatch(allBookmarkIntentDeleteBookmark(bookmark)); }
          this.showDeleteConfirm = false;
          this.editingBookmark = undefined;
        },
        onDismiss: () => { this.showDeleteConfirm = false; }
      })
    }
    .width('90%')
    .margin({ top: 160 })
  }

  /** 页面弹系统保存选择器，拿到 URI 后交给容器写盘。 */
  private async requestExport(isMarkdown: boolean, selectedOnly: boolean): Promise<void> {
    const book = this.uiState.selectedBook;
    const context = this.hostContext;
    if (book === undefined || context === undefined) { return; }
    const fileName = ReaderBookmarkExporter.buildAllBookmarksFileName(book.key.name, isMarkdown);
    const options = new picker.DocumentSaveOptions();
    options.newFileNames = [fileName];
    options.fileSuffixChoices = [isMarkdown ? 'Markdown|.md' : 'JSON|.json'];
    try {
      const uris = await new picker.DocumentViewPicker(context).save(options);
      const uri = uris[0];
      if (uri === undefined || uri.length === 0) { return; }
      if (selectedOnly) {
        this.dispatch(allBookmarkIntentExportSelected(this.selectedIds, isMarkdown, uri,
          book.key.name, book.key.author));
      } else {
        this.dispatch(allBookmarkIntentExport(uri, isMarkdown, book.key.name, book.key.author));
      }
    } catch (_) {
      this.onUnavailableAction('书签导出失败');
    }
  }

  // ---------- 批5 :152 选择模式 ----------

  private enterSelectionMode(): void {
    this.selectionMode = true;
    this.selectedIds = [];
  }

  private exitSelectionMode(): void {
    this.selectionMode = false;
    this.selectedIds = [];
  }

  private toggleSelection(id: string): void {
    const index = this.selectedIds.indexOf(id);
    if (index >= 0) {
      this.selectedIds = this.selectedIds.filter((item: string): boolean => item !== id);
    } else {
      this.selectedIds = [...this.selectedIds, id];
    }
  }

  @Builder
  private SelectionBar() {
    Row({ space: SPACE_8 }) {
      Text(Strings.format('selected_count', [this.selectedIds.length]))
        .fontSize(LABEL_MEDIUM)
        .fontColor(this.themeColorOnSurface)
        .layoutWeight(1)
      Button(Strings.get('delete'))
        .fontSize(LABEL_MEDIUM)
        .fontColor(this.themeColorAccent)
        .backgroundColor(this.themeColorSurfaceContainer)
        .borderRadius(20).height(40)
        .onClick(() => this.deleteSelected())
      Button(Strings.get('export'))
        .fontSize(LABEL_MEDIUM)
        .fontColor(this.themeColorAccent)
        .backgroundColor(this.themeColorSurfaceContainer)
        .borderRadius(20).height(40)
        .onClick(() => { this.requestExport(false, true); })
      Button(Strings.get('cancel'))
        .fontSize(LABEL_MEDIUM)
        .fontColor(this.themeColorAccent)
        .backgroundColor(Color.Transparent)
        .borderRadius(20).height(40)
        .onClick(() => this.exitSelectionMode())
    }
    .width('calc(100% - 32vp)')
    .padding({ left: SPACE_16, right: SPACE_16, top: SPACE_8, bottom: SPACE_8 })
    .margin({ bottom: SPACE_8 })
    .backgroundColor(this.themeColorSurfaceTertiary)
    .borderRadius(16)
    .shadow({ radius: 8, color: '#33000000', offsetY: 2 })
  }

  private deleteSelected(): void {
    if (this.selectedIds.length === 0) { return; }
    const bookmarkIds: string[] = [];
    const markingIds: string[] = [];
    this.selectedIds.forEach((stableId: string): void => {
      if (stableId.startsWith('bookmark:')) {
        bookmarkIds.push(stableId.substring('bookmark:'.length));
      } else if (stableId.startsWith('marking:')) {
        markingIds.push(stableId.substring('marking:'.length));
      }
    });
    this.dispatch(allBookmarkIntentDeleteEntries(bookmarkIds, markingIds));
    this.exitSelectionMode();
  }
}
