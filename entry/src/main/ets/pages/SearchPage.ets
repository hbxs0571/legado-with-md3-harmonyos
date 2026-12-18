/**
 * 搜索页（阶段B 容器化）。
 *
 * 逐项对齐上游 `ui/book/search/`：
 *   - `SearchContract.kt`（173 行）：`SearchUiState` 41 字段 / `SearchIntent` 45 类 / `SearchEffect` 3 类
 *   - `SearchScreen.kt`（1209 行）：顶栏三动作、`SearchBar`、FAB、建议面板、两布局、计数卡、六个 Sheet
 *   - `SearchViewModel.kt`（1105 行）：`onIntent` 45 分支、提交/加载更多/内容质量/展开源/范围编解码
 *   - `SearchBooksUseCase.kt`（399 行）：筛源 / 限流并发 / 合并 / `hasMore`
 *
 * 容器化后：41 字段状态与全部业务方法归 `SearchViewModel`，页面只保留 ArkUI 组件树、
 * 15 个 @StorageProp 主题字段、Scroller 实例、预览面板与顶栏折叠等纯 UI 态。
 * UI 一律直接读 `this.uiState.xxx`（E-060：struct 内禁止写读 @State 的自定义 getter，
 * 编译器会静默丢弃 → 运行时 undefined 进页即崩），所有写操作走 `dispatch(intent)`。
 */
import { Context } from '@kit.AbilityKit';
import { Book } from '../model/Book';
import { BookGroup } from '../model/BookGroup';
import { BookSource } from '../model/BookSource';
import { CoverSettings, DEFAULT_COVER_SETTINGS } from '../data/repository/CoverSettingsRepository';
import { SearchKeyword } from '../model/SearchKeyword';
import { bookCoverSharedElementKey } from '../data/model/BookCoverSharedElement';
import { ChangeSourceMigrationOptions } from '../domain/usecase/ChangeSourceSearchUseCase';
import { SearchBookItem } from '../bookSource/SourceModels';
import {
  SearchEffect, SearchIntent, SearchIntentKind,
  SearchResultItemUi, SearchShelfHint, SearchUiState, emptySearchUiState,
  searchIntent
} from '../bookSource/SearchContract';
import { AppGlyph } from '../components/AppGlyph';
import { AppTopBar, TopBarButton, TopBarBackButton, TOP_BAR_COLLAPSED_HEIGHT, TOP_BAR_EXPANDED_HEIGHT, TOP_BAR_EXPANDED_HEIGHT_SUBTITLE } from '../components/TopBar';
import { AppFab } from '../components/booksource/AppFab';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { SearchBar } from '../components/booksource/SearchBar';
import { SelectionItemCard, SmallPlainIconButton } from '../components/booksource/SelectionItemCard';
import { ScopeSelectSheet, ScopeSelection } from '../components/booksource/ScopeSelectSheet';
import { ContentQualitySheet } from '../components/booksource/ContentQualitySheet';
import { ExpandedSourceContent } from '../components/booksource/ExpandedSourceContent';
import { SearchSettingsSheet } from '../components/booksource/SearchSettingsSheet';
import {
  BookShelfState, SearchBookGridItem, SearchBookListItem
} from '../components/booksource/SearchBookItems';
import { SearchBookPreviewSheet } from '../components/booksource/SearchBookPreviewSheet';
import {
  BookshelfConflict, BookshelfConflictSheet, ConflictBookSummary
} from '../components/booksource/BookshelfConflictSheet';
import {
  BODY_SMALL, LABEL_MEDIUM, LABEL_SMALL, TITLE_SMALL
} from '../components/typography/TypographyTokens';
import {
  SPACE_12, SPACE_16, SPACE_24, SPACE_4, SPACE_8
} from '../components/UiTokens';
import {
  SearchViewModel, SearchResultDataSource, SourceGroup, SearchHost
} from '../viewmodel/SearchViewModel';
import { Strings } from '../lib/Strings';

/** 上游 `SearchScreen.kt:187` 的 `debounce(200)`。 */
/** 上游 `SearchScreen.kt:531` 的列表 `contentPadding(top = 48.dp, bottom = 8.dp)`。 */
const RESULT_LIST_TOP_PADDING: number = 48;
const RESULT_LIST_BOTTOM_PADDING: number = 8;
/** 上游平铺列表 `spacedBy(8.dp)`，分组列表 `spacedBy(4.dp)`。 */
const FLAT_ITEM_GAP: number = 8;
const GROUPED_ITEM_GAP: number = 4;
/** 上游 `SearchSourceSection.kt:108` 的横向卡片宽 100dp。 */
const SOURCE_SECTION_ITEM_WIDTH: number = 100;
/** 上游 `SearchSourceSection.kt:86` 的 `spacedBy(12.dp)` 与 `gradientWidth = 16.dp`。 */
const SOURCE_SECTION_GAP: number = 12;
/** 上游 `SearchScreen.kt:592` 的计数卡 `padding(top = 6.dp)`。 */
const FLOATING_SUMMARY_TOP: number = 6;
/** 空书源占位（`SearchBookItem` 无默认值构造，ArkTS 需要显式给一个）。 */
const EMPTY_SEARCH_BOOK: SearchBookItem = {
  bookUrl: '', origin: '', originName: '', name: '', author: '', kind: '',
  coverUrl: '', intro: '', lastChapter: '', wordCount: '', updateTime: '', tocUrl: ''
};

@Component
export struct SearchPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#4A4C55';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceContainer') themeColorSurfaceContainer: string = '#F1F2F6';
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F7F7FB';
  @StorageProp('themeColorOnCardContainer') themeColorOnCardContainer: string = '#4C662B';
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#DDE1F5';
  @StorageProp('themeColorOnSecondaryContainer') themeColorOnSecondaryContainer: string = '#00174B';
  @StorageProp('themeColorOutlineVariant') themeColorOutlineVariant: string = '#C6C7D0';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;

  /** 书架全量（提示区与书架状态判定都读它）。 */
  @Prop @Watch('onBooksChanged') books: Book[] = [];
  /** 分组定义（私密分组集合用来过滤提示区）。 */
  @Prop @Watch('onGroupsChanged') groups: BookGroup[] = [];
  /** 进页时的初始关键词（上游从导航参数带入）。 */
  @Prop initialQuery: string = '';
  /**
   * 进页时的临时搜索范围（上游 `MainRouteSearch.scopeRaw` → `SearchIntent.Initialize(key, scopeRaw)`）。
   * 非空时作为本次会话的范围覆盖持久化值且不落盘；退出后下次进入回到持久化范围。
   */
  @Prop initialScope: string = '';
  @Prop coverSettings: CoverSettings = DEFAULT_COVER_SETTINGS;
  @Prop isNight: boolean = false;

  onBack: () => void = () => {};
  /** 上游 `SearchEffect.OpenBookInfo` → `onBookClick(SearchBook, sharedCoverKey)`。 */
  onOpenBookInfo: (item: SearchBookItem, sharedCoverKey: string) => void =
    (_item: SearchBookItem, _sharedCoverKey: string) => {};
  /** 上游 `SearchIntent.AddToShelf`：返回该书的全部副本，非空即需要弹冲突面板。 */
  onAddToShelf: (item: SearchBookItem) => Promise<ConflictBookSummary[]> =
    (_item: SearchBookItem) => Promise.resolve([]);
  /** 上游冲突面板的四种处置。空串表示成功。 */
  onResolveShelfConflict: (existingBookUrl: string, incomingBookUrl: string, mode: string,
    options: ChangeSourceMigrationOptions) => Promise<string> =
    (_existing: string, _incoming: string, _mode: string, _options: ChangeSourceMigrationOptions) => Promise.resolve('');
  onOpenSourceManage: () => void = () => {};
  /** 建议区点书架里的书 → 打开阅读（上游 `SearchIntent.OpenBookshelfBook`）。 */
  onOpenBookshelfBook: (book: Book) => void = (_book: Book) => {};
  /** 上游 `SearchEffect.ShowMessage`。 */
  onMessage: (message: string) => void = (_message: string) => {};
  /** 关键词/范围变化回写给 Index 做持久化（跨页返回保持）。 */
  onQueryPersist: (query: string) => void = (_query: string) => {};
  onScopePersist: (scopeRaw: string) => void = (_scopeRaw: string) => {};

  /**
   * 页面唯一的状态源。41 字段由容器的 `bindStateSink` 整份回推（ArkTS 的 @State 只跟踪一层，
   * 就地改字段不会重绘）。UI 区直接读 `this.uiState.xxx`；所有写操作走 `dispatch(intent)`。
   */
  @State uiState: SearchUiState = emptySearchUiState();
  private model: SearchViewModel | undefined = undefined;
  /** LazyForEach 数据源：绑定 VM 后取稳定引用（@Builder 内不能声明局部变量）。 */
  private resultData: SearchResultDataSource | undefined = undefined;

  @State collapsedHeader: boolean = false;
  /**
   * 连续折叠进度 0..1，对齐 M3 `TopAppBarState.collapsedFraction`。
   * 上游由 nestedScroll 直接驱动 heightOffset，这里拿 ArkUI 的 Scroll 偏移折算，不挂动画。
   */
  @State headerFraction: number = 0;

  private flatScroller: Scroller = new Scroller();
  private groupedScroller: Scroller = new Scroller();
  private expandedScroller: Scroller = new Scroller();

  // ───────────────────────── 生命周期 ─────────────────────────

  aboutToAppear(): void {
    this.bindModel();
  }

  aboutToDisappear(): void {
    if (this.model !== undefined) {
      const context = this.context();
      if (context !== undefined) {
        this.model.saveUiState(context);
      }
      this.model.saveScrollState();
      this.model.dispose();
      this.model = undefined;
    }
  }

  /** 回前台：上游 `ON_RESUME → ResumeEngine`，容器恢复派发并从断点续跑。 */
  onPageShow(): void {
    const context = this.context();
    if (this.model !== undefined && context !== undefined) {
      this.dispatch(searchIntent('ResumeEngine'));
    }
  }

  private onBooksChanged(): void {
    if (this.model !== undefined) {
      this.model.attachBooks(this.books);
      this.model.refreshHints();
    }
  }

  private onGroupsChanged(): void {
    if (this.model !== undefined) {
      this.model.attachGroups(this.groups);
      this.model.refreshHints();
    }
  }

  private context(): Context | undefined {
    return this.getUIContext().getHostContext() as Context | undefined;
  }

  /** 建容器、注入宿主回调与 Scroller、绑两个 sink，再发 Initialize。 */
  private bindModel(): void {
    if (this.model !== undefined) {
      this.model.attachBooks(this.books);
      this.model.attachGroups(this.groups);
      this.resultData = this.model.resultData;
      return;
    }
    const model = new SearchViewModel();
    model.attachBooks(this.books);
    model.attachGroups(this.groups);
    model.bindScrollers(this.flatScroller, this.groupedScroller, this.expandedScroller);
    const host: SearchHost = {
      addToShelf: (item: SearchBookItem): Promise<ConflictBookSummary[]> => this.onAddToShelf(item),
      resolveShelfConflict: (existingBookUrl: string, incomingBookUrl: string, mode: string,
        options: ChangeSourceMigrationOptions): Promise<string> =>
        this.onResolveShelfConflict(existingBookUrl, incomingBookUrl, mode, options),
      openBookshelfBook: (book: Book): void => { this.onOpenBookshelfBook(book); },
      persistQuery: (query: string): void => { this.onQueryPersist(query); },
      persistScope: (scopeRaw: string): void => { this.onScopePersist(scopeRaw); }
    };
    model.bindHost(host);
    model.bindStateSink((state: SearchUiState): void => {
      this.uiState = state;
    });
    model.bindEffectSink((effect: SearchEffect): void => {
      if (effect.kind === 'OpenBookInfo') {
        // 上游 SearchEffect.OpenBookInfo（SearchContract.kt:161-168）无 tocUrl；工厂已留空，
        // 这里按字段构造 SearchBookItem（第二处构造也保证 tocUrl 为空，避免详情页判据失效）。
        const item: SearchBookItem = {
          bookUrl: effect.bookUrl, origin: effect.origin, originName: '', name: effect.name,
          author: effect.author, kind: '', coverUrl: effect.coverPath, intro: '',
          lastChapter: '', wordCount: '', updateTime: '', tocUrl: ''
        };
        this.onOpenBookInfo(item, effect.sharedCoverKey);
      } else if (effect.kind === 'OpenSourceManage') {
        this.onOpenSourceManage();
      } else {
        this.onMessage(effect.message);
      }
    });
    this.model = model;
    this.resultData = model.resultData;

    const context = this.context();
    if (context === undefined) {
      this.onMessage('无法获取应用上下文，搜索页初始化失败');
      return;
    }
    model.restoreUiState(context, this.initialQuery);
    const init = searchIntent('Initialize');
    init.key = this.initialScope;
    this.dispatch(init);
    if (this.initialQuery.trim().length > 0) {
      this.submitSearch(this.initialQuery);
    }
  }

  /**
   * 所有意图转给容器；context 在这里注入，页面其余方法只负责组装 Intent。
   * 页面发意图前同步把本地输入框文本交给容器（UpdateQuery 的 query 字段）。
   */
  private dispatch(intent: SearchIntent): void {
    const model = this.model;
    const context = this.context();
    if (model === undefined || context === undefined) {
      return;
    }
    model.onIntent(context, intent);
  }

  private intentOf(kind: SearchIntentKind): SearchIntent {
    return searchIntent(kind);
  }

  // ───────────────────────── 页面 → 容器薄封装 ─────────────────────────

  private submitSearch(rawQuery: string): void {
    const model = this.model;
    const context = this.context();
    if (model === undefined || context === undefined) {
      return;
    }
    model.submitSearch(context, rawQuery);
  }

  // resultData 在 bindModel 里取稳定引用；@Builder 内只读 this.resultData，不声明局部变量。

  // ───────────────────────── 顶栏 ─────────────────────────

  /**
   * 顶栏折叠：按滚动偏移算连续进度，对齐 M3 `collapsedFraction`。
   * 上游由 nestedScroll 直接驱动 heightOffset，这里拿 ArkUI 的 Scroll 偏移折算。
   */
  private updateHeader(offset: number): void {
    const limit = this.collapsedHeaderLimit();
    const next = limit > 0 ? Math.min(1, Math.max(0, offset / limit)) : (offset > 0 ? 1 : 0);
    if (Math.abs(next - this.headerFraction) > 0.001) {
      this.headerFraction = next;
    }
    const shouldCollapse = offset > limit * 0.5;
    if (shouldCollapse !== this.collapsedHeader) {
      this.collapsedHeader = shouldCollapse;
    }
  }

  /** 折叠分母：展开高与收起高的差（搜索页无副标题，展开 112 / 收起 64 → 48）。 */
  private collapsedHeaderLimit(): number {
    const expanded = this.subtitleVisible()
      ? TOP_BAR_EXPANDED_HEIGHT_SUBTITLE
      : TOP_BAR_EXPANDED_HEIGHT;
    return expanded - TOP_BAR_COLLAPSED_HEIGHT;
  }

  /** 搜索页把摘要放进浮动卡而非顶栏副标题，故此处恒 false（保留方法供分母共用判据）。 */
  private subtitleVisible(): boolean {
    return false;
  }

  /** 打开面板前先收焦点与软键盘（上游 `:328-329` / `:351-352`）。 */
  private hideKeyboard(): void {
    try {
      this.getUIContext().getFocusController().clearFocus();
    } catch (error) {
      console.error(`收键盘失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  @Builder
  private navSlot() {
    TopBarBackButton({ onSelect: () => { this.onBack(); } })
  }

  /** 顶栏三动作（上游 `:312-391`）：设置 / 精准 / 筛选，选中态用 tint 表达。 */
  @Builder
  private topActions() {
    TopBarButton({
      icon: 'settings',
      showDivider: false,
      tint: (this.model?.isSourceGroupedMode() || this.uiState.selectedSourceTypes.length > 0)
        ? this.themeColorAccent : '',
      accessibilityLabel: Strings.get('setting'),
      onSelect: () => {
        this.hideKeyboard();
        const intent = this.intentOf('SetSettingsSheetVisible');
        intent.visible = true;
        this.dispatch(intent);
      }
    })
    TopBarButton({
      icon: this.uiState.exactMatch ? 'searchPrecisionOn' : 'searchPrecisionOff',
      tint: this.uiState.exactMatch ? this.themeColorAccent : '',
      accessibilityLabel: Strings.get('precision_search'),
      onSelect: () => {
        this.hideKeyboard();
        const intent = this.intentOf('SetMatchMode');
        intent.mode = this.uiState.exactMatch ? 0 : 1;
        this.dispatch(intent);
      }
    })
    TopBarButton({
      icon: 'profileFilterAlt',
      tint: !this.uiState.isAllScope ? this.themeColorAccent : '',
      accessibilityLabel: Strings.get('screen'),
      onSelect: () => {
        this.hideKeyboard();
        const intent = this.intentOf('SetScopeSheetVisible');
        intent.visible = true;
        this.dispatch(intent);
      }
    })
  }

  // ───────────────────────── 计数卡（上游 SearchFloatingSummary） ─────────────────────────

  @Builder
  private floatingSummary() {
    Row() {
      if (this.model?.showResultCountCard()) {
        Text(this.model?.resultCountText() ?? '')
          .fontSize(LABEL_SMALL)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorOnCardContainer)
      }
      if (this.model?.showSourceProgressCard()) {
        Text(this.model?.sourceProgressText() ?? '')
          .fontSize(LABEL_SMALL)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorOnCardContainer)
      }
    }
    .padding({ left: SPACE_12, right: SPACE_12, top: SPACE_8, bottom: SPACE_8 })
    .backgroundColor(this.themeColorSurfaceContainer)
    .borderRadius(16)
  }

  // ───────────────────────── 建议面板 ─────────────────────────

  @Builder
  private suggestionPanel() {
    List({ space: SPACE_4 }) {
      // 书架提示：图标 + 标题。整段只在有命中时出现（上游 `SearchScreen.kt:957-1058`）。
      if (this.uiState.bookshelfHints.length > 0) {
        ListItem() {
          Row({ space: SPACE_8 }) {
            AppGlyph({ name: 'book', glyphSize: 18, tint: this.themeColorTextSecondary })
            Text(Strings.get('bookshelf'))
              .fontSize(TITLE_SMALL)
              .fontColor(this.themeColorTextSecondary)
              .layoutWeight(1)
          }
          .width('100%')
          .padding({ left: SPACE_16, right: SPACE_16, top: SPACE_12, bottom: SPACE_8 })
        }
      }
      ForEach(this.uiState.bookshelfHints, (hint: SearchShelfHint) => {
        ListItem() {
          SelectionItemCard({
            title: hint.name,
            subtitle: hint.author,
            inSelectionMode: false,
            onToggleSelection: () => {
              const book = this.books.find((candidate: Book) =>
                (candidate.contentPath ?? candidate.id) === hint.bookUrl);
              if (book !== undefined) { this.onOpenBookshelfBook(book); }
            }
          })
        }
        .padding({ left: SPACE_16, right: SPACE_16 })
      }, (hint: SearchShelfHint) => hint.bookUrl)

      // 历史：图标 + 标题 + 「清除所有」。
      ListItem() {
        Row({ space: SPACE_8 }) {
          AppGlyph({ name: 'profileHistory', glyphSize: 18, tint: this.themeColorTextSecondary })
          Text('搜索历史')
            .fontSize(TITLE_SMALL)
            .fontColor(this.themeColorTextSecondary)
            .layoutWeight(1)
          if (this.uiState.history.length > 0) {
            Text(Strings.get('clear_all'))
              .fontSize(LABEL_MEDIUM)
              .fontColor(this.themeColorAccent)
              .padding({ left: SPACE_8, right: SPACE_8, top: SPACE_4, bottom: SPACE_4 })
              .onClick(() => {
                const intent = this.intentOf('SetClearHistoryDialogVisible');
                intent.visible = true;
                this.dispatch(intent);
              })
          }
        }
        .width('100%')
        .padding({ left: SPACE_16, right: SPACE_16, top: SPACE_16, bottom: SPACE_8 })
      }
      if (this.uiState.history.length === 0) {
        ListItem() {
          Text(Strings.get('search_empty'))
            .fontSize(BODY_SMALL)
            .fontColor(this.themeColorTextTertiary)
            .width('100%')
            .textAlign(TextAlign.Center)
            .padding({ top: SPACE_12, bottom: SPACE_12 })
        }
      }
      ForEach(this.uiState.history, (keyword: SearchKeyword) => {
        ListItem() {
          SelectionItemCard({
            title: keyword.word,
            inSelectionMode: false,
            hasTrailingAction: true,
            onToggleSelection: () => {
              const intent = this.intentOf('UseHistoryKeyword');
              intent.keyword = keyword.word;
              this.dispatch(intent);
            },
            trailingAction: () => { this.historyDeleteSlot(keyword.word) }
          })
        }
        .padding({ left: SPACE_16, right: SPACE_16 })
      }, (keyword: SearchKeyword) => keyword.word)
    }
    .width('100%')
    .layoutWeight(1)
    .padding({ bottom: SPACE_16 })
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
  }

  @Builder
  private historyDeleteSlot(word: string) {
    SmallPlainIconButton({
      icon: 'profileClose',
      iconSize: 18,
      label: '删除',
      onSelect: () => {
        const intent = this.intentOf('DeleteHistory');
        intent.keyword = word;
        this.dispatch(intent);
      }
    })
  }

  // ───────────────────────── 结果区 ─────────────────────────

  /** 平铺布局（上游 `:531-587`）。 */
  @Builder
  private flatResults() {
    List({ space: FLAT_ITEM_GAP, scroller: this.flatScroller }) {
      if (this.resultData !== undefined) {
        LazyForEach(this.resultData, (entry: SearchResultItemUi, index: number) => {
          ListItem() {
            SearchBookListItem({
              item: entry.book,
              shelfState: entry.shelfState,
              sourceCount: entry.originCount,
              qualityMasked: this.model?.isQualityMasked(entry.book) ?? false,
              adaptCoverAspectRatio: true,
              coverSettings: this.coverSettings,
              isNight: this.isNight,
              sharedKey: bookCoverSharedElementKey(entry.book.bookUrl, `search:${entry.book.origin}`),
              onSelect: () => {
                if (this.model?.isQualityMasked(entry.book)) { return; }
                const intent = this.intentOf('OpenSearchBook');
                intent.book = entry.book;
                intent.sharedCoverKey = bookCoverSharedElementKey(entry.book.bookUrl, `search:${entry.book.origin}`);
                this.dispatch(intent);
              },
              onLongPress: () => { this.openPreview(entry.book); }
            })
          }
          .padding({ left: SPACE_16, right: SPACE_16 })
          .onAppear(() => {
            if (this.model?.readyToLoad() &&
              this.model?.shouldLoadMore(index, this.uiState.results.length)) {
              this.dispatch(this.intentOf('LoadMore'));
            }
          })
        }, (entry: SearchResultItemUi) => `${entry.book.origin}:${entry.book.bookUrl}`)
      }
      ListItem() {
        this.footerSlot(true)
      }
      .width('100%')
    }
    .width('100%')
    .layoutWeight(1)
    .padding({ top: RESULT_LIST_TOP_PADDING, bottom: RESULT_LIST_BOTTOM_PADDING })
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
    .cachedCount(4)
    .onDidScroll(() => {
      const offset = this.model?.currentScrollOffset(this.flatScroller) ?? 0;
      this.updateHeader(offset);
      const model = this.model;
      if (model !== undefined) {
        model.updatePinState(model.flatFirstIndex, offset, true);
      }
    })
    .onScrollIndex((first: number, _last: number) => {
      if (this.model !== undefined) { this.model.flatFirstIndex = first; }
    })
    .onAppear(() => { this.model?.restoreScrollState(); })
  }

  /** 分组布局（上游 `:476-529`）：每个源一段横向卡片列表。 */
  @Builder
  private groupedResults() {
    List({ space: GROUPED_ITEM_GAP, scroller: this.groupedScroller }) {
      ForEach(this.model?.sourceGroups() ?? [], (group: SourceGroup, groupIndex: number) => {
        ListItem() {
          this.sourceSection(group, groupIndex)
        }
        .width('100%')
      }, (group: SourceGroup) => `header_${group.origin}`)
      ListItem() {
        this.footerSlot(true)
      }
      .width('100%')
    }
    .width('100%')
    .layoutWeight(1)
    .padding({ top: RESULT_LIST_TOP_PADDING, bottom: RESULT_LIST_BOTTOM_PADDING })
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
    .onDidScroll(() => {
      const offset = this.model?.currentScrollOffset(this.groupedScroller) ?? 0;
      this.updateHeader(offset);
      const model = this.model;
      if (model !== undefined) {
        model.updatePinState(model.groupedFirstIndex, offset, true);
      }
    })
    .onScrollIndex((first: number, _last: number) => {
      if (this.model !== undefined) { this.model.groupedFirstIndex = first; }
    })
    .onAppear(() => { this.model?.restoreScrollState(); })
  }

  /** 上游 `SearchSourceSection`：标题行（源名 + 计数卡 + 查看全部）+ 横向 100vp 网格卡。 */
  @Builder
  private sourceSection(group: SourceGroup, groupIndex: number) {
    Column() {
      Row() {
        Text(group.sourceName)
          .fontSize(TITLE_SMALL)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.themeColorTextPrimary)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(`${group.items.length}`)
          .fontSize(LABEL_SMALL)
          .fontColor(this.themeColorTextSecondary)
          .padding({ left: SPACE_4, right: SPACE_4, top: 1, bottom: 1 })
          .backgroundColor(this.themeColorSurfaceContainer)
          .borderRadius(4)
          .margin({ left: SPACE_12 })
        Blank()
        Row({ space: SPACE_4 }) {
          Text('全部显示')
            .fontSize(LABEL_SMALL)
            .fontColor(this.themeColorOnSecondaryContainer)
          AppGlyph({ name: 'arrowForward', glyphSize: 14, tint: this.themeColorOnSecondaryContainer })
        }
        .padding({ left: SPACE_12, right: SPACE_12, top: SPACE_4, bottom: SPACE_4 })
        .backgroundColor(this.themeColorSecondaryContainer)
        .borderRadius(20)
        .onClick(() => {
          const intent = this.intentOf('ExpandSource');
          intent.key = group.origin;
          this.dispatch(intent);
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
      .padding({ left: SPACE_16, right: SPACE_16, top: SPACE_8, bottom: SPACE_8 })

      List({ space: SOURCE_SECTION_GAP }) {
        ForEach(group.items, (entry: SearchResultItemUi, index: number) => {
          ListItem() {
            SearchBookGridItem({
              item: entry.book,
              shelfState: entry.shelfState,
              qualityMasked: this.model?.isQualityMasked(entry.book) ?? false,
              coverSettings: this.coverSettings,
              isNight: this.isNight,
              sharedKey: bookCoverSharedElementKey(entry.book.bookUrl,
                `search_source:${groupIndex}:${index}`),
              onSelect: () => {
                if (this.model?.isQualityMasked(entry.book)) { return; }
                const intent = this.intentOf('OpenSearchBook');
                intent.book = entry.book;
                intent.sharedCoverKey = bookCoverSharedElementKey(entry.book.bookUrl,
                  `search_source:${groupIndex}:${index}`);
                this.dispatch(intent);
              },
              onLongPress: () => { this.openPreview(entry.book); }
            })
          }
          .width(SOURCE_SECTION_ITEM_WIDTH)
        }, (entry: SearchResultItemUi) => `${entry.book.origin}:${entry.book.bookUrl}`)
      }
      .listDirection(Axis.Horizontal)
      .width('100%')
      .height(this.sectionListHeight())
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .fadingEdge(true)
      .contentStartOffset(SPACE_16)
      .contentEndOffset(SPACE_16)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  /** 横向卡片区高度：100vp 宽 5:7 封面 + 两行标题。 */
  private sectionListHeight(): number {
    return Math.round(SOURCE_SECTION_ITEM_WIDTH * 7 / 5) + 52;
  }

  /** 尾部三态（上游 `SearchResultFooter` :1062-1111）。 */
  @Builder
  private footerSlot(hasResult: boolean) {
    Column() {
      if (this.uiState.isSearching) {
        Row({ space: SPACE_8 }) {
          LoadingProgress().width(18).height(18).color(this.themeColorAccent)
          Text('加载中…')
            .fontSize(LABEL_MEDIUM)
            .fontColor(this.themeColorTextTertiary)
        }
        .justifyContent(FlexAlign.Center)
      } else if (!hasResult && this.uiState.committedQuery.length > 0) {
        Text(Strings.get('search_empty'))
          .fontSize(BODY_SMALL)
          .fontColor(this.themeColorTextTertiary)
      } else if (this.uiState.hasMore) {
        Text(Strings.get('search_has_more'))
          .fontSize(BODY_SMALL)
          .fontColor(this.themeColorTextTertiary)
      } else {
        Text(Strings.get('search_empty'))
          .fontSize(BODY_SMALL)
          .fontColor(this.themeColorTextTertiary)
      }
    }
    .width('100%')
    .padding({ top: SPACE_24, bottom: SPACE_24 })
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }

  // ───────────────────────── 预览 ─────────────────────────

  @State previewVisible: boolean = false;
  @State previewBook: SearchBookItem = EMPTY_SEARCH_BOOK;
  @State previewSharedKey: string = '';

  private openPreview(book: SearchBookItem): void {
    this.previewBook = book;
    this.previewSharedKey = bookCoverSharedElementKey(book.bookUrl, `search:${book.origin}`);
    this.previewVisible = true;
  }

  // ───────────────────────── Sheet 内容 ─────────────────────────

  @Builder
  private sheetContent() {
    if (this.uiState.contentQuality.showSheet) {
      ContentQualitySheet({
        chapterSpec: this.uiState.contentQuality.chapterSpec,
        keywords: this.uiState.contentQuality.keywords,
        skipHeadChars: this.uiState.contentQuality.skipHeadChars,
        isRunning: this.uiState.contentQuality.isRunning,
        stage: this.model?.contentQualityStageOf() ?? -1,
        processedBooks: this.uiState.contentQuality.processedBooks,
        totalBooks: this.uiState.contentQuality.totalBooks,
        currentBookName: this.uiState.contentQuality.currentBookName,
        resultCount: this.uiState.contentQuality.results.size,
        excludedCount: this.model?.excludedCountOf() ?? 0,
        onChapterSpecChange: (value: string) => {
          const intent = this.intentOf('UpdateContentQualityChapterSpec');
          intent.value = value;
          this.dispatch(intent);
        },
        onKeywordsChange: (value: string) => {
          const intent = this.intentOf('UpdateContentQualityKeywords');
          intent.value = value;
          this.dispatch(intent);
        },
        onSkipHeadCharsChange: (value: string) => {
          const intent = this.intentOf('UpdateContentQualitySkipHeadChars');
          intent.value = value;
          this.dispatch(intent);
        },
        onStart: () => { this.dispatch(this.intentOf('StartContentQuality')); },
        onDismissRequest: () => { this.dispatch(this.intentOf('CloseContentQuality')); }
      })
    } else if (this.uiState.showScopeSheet) {
      ScopeSelectSheet({
        initialIsAll: this.uiState.isAllScope,
        initialIsSourceScope: this.uiState.isSourceScope,
        initialGroupNames: this.uiState.enabledGroups,
        initialSourceUrls: this.uiState.selectedScopeSourceUrls,
        groups: this.enabledGroupNames(),
        sources: this.model?.choicesOf(this.uiState.enabledSources) ?? [],
        onOpenSourceManage: () => { this.dispatch(this.intentOf('OpenSourceManage')); },
        onApplyScope: (selection: ScopeSelection) => {
          const intent = this.intentOf('ApplyScopeSelection');
          intent.groupNames = selection.groupNames;
          intent.isSourceScope = selection.isSourceScope;
          const picked: BookSource[] = [];
          for (const choice of selection.sources) {
            for (const source of this.uiState.enabledSources) {
              if (source.bookSourceUrl === choice.url) { picked.push(source); }
            }
          }
          intent.sources = picked;
          this.dispatch(intent);
        },
        onDismissRequest: () => {
          const intent = this.intentOf('SetScopeSheetVisible');
          intent.visible = false;
          this.dispatch(intent);
        }
      })
    } else if (this.uiState.showSettingsSheet) {
      SearchSettingsSheet({
        layoutMode: this.uiState.layoutMode,
        selectedSourceTypes: this.uiState.selectedSourceTypes,
        onLayoutModeChange: (mode: number) => {
          const intent = this.intentOf('SetLayoutMode');
          intent.mode = mode;
          this.dispatch(intent);
        },
        onOpenContentQuality: () => { this.dispatch(this.intentOf('OpenContentQuality')); },
        onToggleSourceType: (type: number) => {
          const intent = this.intentOf('ToggleSourceType');
          intent.type = type;
          this.dispatch(intent);
        },
        onClearAllSourceTypes: () => { this.dispatch(this.intentOf('ClearAllSourceTypes')); }
      })
    } else if (this.uiState.showExpandedSource) {
      ExpandedSourceContent({
        sourceName: this.uiState.expandedSourceName,
        books: this.uiState.expandedSourceBooks,
        isLoading: this.uiState.expandedSourceLoading,
        isEnd: this.uiState.expandedSourceEnd,
        errorMsg: this.uiState.expandedSourceError,
        coverSettings: this.coverSettings,
        isNight: this.isNight,
        onLoadMore: () => { this.dispatch(this.intentOf('LoadMoreExpandedSource')); },
        onBookClick: (book: SearchBookItem) => {
          const intent = this.intentOf('OpenExpandedSourceBook');
          intent.book = book;
          this.dispatch(intent);
        },
        onBookLongClick: (book: SearchBookItem) => { this.openPreview(book); }
      })
    }
  }

  /** 范围选择面板要展示的分组名（只列非私密、可见的用户分组）。 */
  private enabledGroupNames(): string[] {
    const names: string[] = [];
    for (const group of this.groups) {
      if (group.groupId <= 0) { continue; }
      if (!group.show) { continue; }
      if (group.isPrivate) { continue; }
      names.push(group.groupName);
    }
    return names;
  }

  private sheetVisible(): boolean {
    return this.uiState.contentQuality.showSheet || this.uiState.showScopeSheet ||
      this.uiState.showSettingsSheet || this.uiState.showExpandedSource;
  }

  // ───────────────────────── 根布局 ─────────────────────────

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Column() {
        AppTopBar({
          title: '搜索',
          collapsed: this.collapsedHeader,
          collapseFraction: this.headerFraction,
          hasNavigation: true,
          navigationIcon: () => { this.navSlot() },
          actions: () => { this.topActions() }
        })

        Row() {
          SearchBar({
            query: this.uiState.query,
            placeholder: Strings.get('search_book_key'),
            showClear: this.uiState.query.length > 0,
            clearLabel: Strings.get('clear'),
            onQueryChange: (value: string) => {
              // 输入新关键词时顶栏回到完全展开（偏移量归零，连续进度也归零）。
              this.collapsedHeader = false;
              this.headerFraction = 0;
              const intent = this.intentOf('UpdateQuery');
              intent.query = value;
              this.dispatch(intent);
            },
            onSearch: (value: string) => { this.submitSearch(value); },
            onClear: () => {
              const intent = this.intentOf('UpdateQuery');
              intent.query = '';
              this.dispatch(intent);
            }
          })
        }
        .width('100%')
        .padding({ left: SPACE_16, right: SPACE_16 })

        Stack({ alignContent: Alignment.Top }) {
          if (this.uiState.showSuggestions) {
            this.suggestionPanel()
          } else if (this.uiState.results.length === 0 && !this.uiState.isSearching) {
            Column() {
              this.footerSlot(false)
            }
            .width('100%')
            .layoutWeight(1)
            .justifyContent(FlexAlign.Center)
          } else if (this.model?.isSourceGroupedMode()) {
            this.groupedResults()
          } else {
            this.flatResults()
          }

          // 顶部吸附计数卡（上游 `TopFloatingStickyItem`）。
          if (this.model?.showResultCountCard() || this.model?.showSourceProgressCard()) {
            Row() {
              this.floatingSummary()
            }
            .width('100%')
            .justifyContent(FlexAlign.Center)
            .padding({ top: FLOATING_SUMMARY_TOP })
            .hitTestBehavior(HitTestMode.Transparent)
          }
        }
        .width('100%')
        .layoutWeight(1)
      }
      .width('100%')
      .height('100%')
      .backgroundColor(this.themeAppBackground.length > 0
        ? Color.Transparent
        : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))

      // FAB：搜索中停止、空闲加载下一页。
      if (this.model?.showFab()) {
        Row() {
          AppFab({
            icon: this.model?.fabIconOf() ?? 'playArrow',
            fabAccessibilityText: this.model?.fabLabelOf() ?? '',
            onFabClick: () => {
              this.dispatch(this.intentOf(this.uiState.isSearching ? 'StopSearch' : 'LoadMore'));
            }
          })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.End)
        .alignItems(VerticalAlign.Bottom)
        .padding({ right: SPACE_16, bottom: 32 })
        .hitTestBehavior(HitTestMode.Transparent)
      }

      // 预览面板（上游 `SearchScreen.kt:1200-1207` 的 `SearchBookPreviewSheet`）。
      if (this.previewVisible) {
        Stack({ alignContent: Alignment.Bottom }) {
          Column()
            .width('100%')
            .height('100%')
            .backgroundColor('#99000000')
            .onClick(() => { this.previewVisible = false; })
            .accessibilityLevel('no')
          Column() {
            SearchBookPreviewSheet({
              item: this.previewBook,
              shelfState: this.model?.shelfStateOf(this.previewBook) ?? BookShelfState.NOT_IN_SHELF,
              coverSettings: this.coverSettings,
              isNight: this.isNight,
              sharedKey: this.previewSharedKey,
              onOpenDetail: () => {
                this.previewVisible = false;
                const intent = this.intentOf('OpenSearchBook');
                intent.book = this.previewBook;
                intent.sharedCoverKey = this.previewSharedKey;
                this.dispatch(intent);
              },
              onAddToShelf: () => {
                this.previewVisible = false;
                const intent = this.intentOf('AddToShelf');
                intent.book = this.previewBook;
                this.dispatch(intent);
              }
            })
          }
          .width('100%')
          .padding({ left: SPACE_16, right: SPACE_16, top: SPACE_16 })
          .backgroundColor(this.themeColorSurfaceContainerLow)
          .borderRadius({ topLeft: 28, topRight: 28 })
        }
        .width('100%')
        .height('100%')
      }

      // 冲突面板（上游 `BookshelfConflictSheet`）。
      if (this.uiState.bookshelfConflict !== undefined) {
        BookshelfConflictSheet({
          conflict: this.uiState.bookshelfConflict,
          isResolving: this.uiState.isResolvingBookshelfConflict,
          onDismissRequest: () => { this.dispatch(this.intentOf('DismissBookshelfConflict')); },
          onOpenExistingBook: (_summary: ConflictBookSummary) => {
            this.dispatch(this.intentOf('OpenBookshelfConflictBook'));
          },
          onCoexist: (existingBookUrl: string, options: ChangeSourceMigrationOptions) => {
            const intent = this.intentOf('CoexistWithBookshelfConflict');
            intent.existingBookUrl = existingBookUrl;
            intent.options = options;
            this.dispatch(intent);
          },
          onMigrate: (existingBookUrl: string, options: ChangeSourceMigrationOptions) => {
            const intent = this.intentOf('MigrateBookshelfConflict');
            intent.existingBookUrl = existingBookUrl;
            intent.options = options;
            this.dispatch(intent);
          }
        })
      }

      // 清空历史确认（上游 `AppAlertDialog(draw / sure_clear_search_history)`）。
      if (this.uiState.showClearHistoryDialog) {
        AppAlertDialog({
          title: Strings.get('draw'),
          text: Strings.get('sure_clear_search_history'),
          confirmText: '确认',
          dismissText: '取消',
          onConfirm: () => { this.dispatch(this.intentOf('ConfirmClearHistory')); },
          onDismiss: () => {
            const intent = this.intentOf('SetClearHistoryDialogVisible');
            intent.visible = false;
            this.dispatch(intent);
          }
        })
      }

      // 空范围提示（上游 `AppAlertDialog(emptyScopeAction)`）。
      if (this.uiState.emptyScopeAction !== undefined) {
        AppAlertDialog({
          title: Strings.get('draw'),
          text: this.emptyScopeText(),
          confirmText: '确认',
          dismissText: '取消',
          onConfirm: () => { this.dispatch(this.intentOf('ConfirmEmptyScopeAction')); },
          onDismiss: () => { this.dispatch(this.intentOf('DismissEmptyScopeAction')); }
        })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.themeAppBackground.length > 0
      ? Color.Transparent
      : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
    .bindSheet(this.sheetVisible(), this.sheetContent(), {
      // 展开源面板的内容是 `layoutWeight(1)` 的列表，高度必须由 Sheet 给定（对应 LARGE）。
      height: this.uiState.showExpandedSource
        ? SheetSize.LARGE
        : (this.uiState.showScopeSheet ? SheetSize.MEDIUM : SheetSize.FIT_CONTENT),
      dragBar: true,
      showClose: false,
      backgroundColor: this.themeColorSurfaceTertiary,
      onDisappear: () => {
        // 原页面在 Sheet 消失时关掉三个面板并重置整个内容质量态；容器统一成一个方法。
        this.model?.closeAllSheets();
      }
    })
  }

  /** 空范围提示文案：精准搜索下问「是否关闭精准搜索」，否则问「是否切换到全部分组」。 */
  private emptyScopeText(): string {
    const action = this.uiState.emptyScopeAction;
    if (action === undefined) { return ''; }
    if (action.wasExactMatch) {
      return `${action.scopeDisplay}分组搜索结果为空，是否关闭精准搜索？`;
    }
    return `${action.scopeDisplay}分组搜索结果为空，是否切换到全部分组？`;
  }
}
