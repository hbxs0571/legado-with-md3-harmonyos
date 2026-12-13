/**
 * 更换本章源面板。对齐上游
 * `ui/book/read/sheet/ChangeChapterSourceSheet.kt`（339 行）。
 *
 * 上游结构（逐项）：
 *   1. `AppModalBottomSheet(title = if (state.showToc) state.selectedSourceName
 *      else stringResource(R.string.chapter_change_source))` —— 标题随视图切换。
 *   2. `startAction`（仅 `!showToc`）：MoreVert 按钮 + `RoundDropdownMenu` 四项**硬编码中文**
 *      开关（校验作者 / 加载详情 / 加载目录 / 显示更多信息），点完 `dismiss()`。
 *   3. `endAction`（仅 `!showToc`）：暂停/刷新（图标随 `isSearching` 切换）+ 筛选（`FilterList`）。
 *   4. 主体：`showToc ? TocContent : SearchContent` + `Spacer(16.dp)`。
 *   5. 末尾 `ScopeSelectSheet(...)`：范围筛选，确认后把选中项交给宿主落库并重搜。
 *
 * `TocContent`：`isLoadingToc` 时居中 `AppCircularProgressIndicator`（上下 40dp）；否则
 *   `LazyColumn(spacedBy 4.dp)`，`LaunchedEffect(currentTocIndex, tocItems)` 把当前章滚到顶部，
 *   每项 `SelectionItemCard(title = chapter.title, containerColor = surfaceContainerLow,
 *   selectedContainerColor = primaryContainer.copy(alpha = 0.32f), isSelected = index == currentTocIndex)`。
 *
 * `SearchContent`：`AppTextField(label = screen)` → `Spacer(12)` → 搜索中
 *   `AppLinearProgressIndicator` + `"${done} / ${total} · ${size}"` → 空态 `EmptyMessage(search_empty)`
 *   → 否则 `LazyColumn(spacedBy 8.dp)`，每项 `SelectionItemCard`：左侧图钉（置顶）、
 *   副标题三行（作者 / 最新章节 / 字数），右侧下拉菜单（置顶 / 置底 / 编辑 / 禁用 / 删除）。
 *
 * 本地差异（都是平台/架构差异，不减少上游能力）：
 *   ① 上游 `bookScoreFlow(item): StateFlow<Int>` → 本地评分是同步读，改由宿主传
 *      `bookScoreOf(book)` 回调（与容器 `bookScoreOf` 同名同义）。
 *   ② 上游每项自带 `dropdownContent` → 本地 `SelectionItemCard` 只有 `trailingAction`，
 *      因此用「右上按钮 + `bindPopup`」实现同一份菜单（与 `pages/ChangeSourceSheet.ets` 同法）。
 *   ③ 上游 `RoundDropdownMenuItem(R.string.edit)` → `onEditSource(item.origin)`；本地宿主
 *      有 `openBookSourceEdit(sourceUrl)`，原样接上，不降级成「打开书源管理」。
 *   ④ 上游 `ScopeSelectSheet` 的 `isAll` / `selectedGroups` / `onToggleGroup` 是「每点一次
 *      发一支 Intent」的受控写法；本地该组件是 draft 内部状态 + `onApplyScope` 一次性回传，
 *      所以确认时经 `onApplyScopeConfirm` 把选中项交给宿主（容器 `applyScope` 编码落库并重搜）。
 *      `SelectAllScope` / `ToggleScopeGroup` / `ToggleScopeSource` 三支 Intent 在本地仍保留在
 *      容器里（行为与上游一致），只是本面板不再逐个发。
 */
import { BookChapter } from '../model/Book';
import { SearchBook } from '../data/entities/SearchBook';
import { BookSourcePart } from '../data/entities/BookSourcePart';
import {
  ChangeChapterSourceIntent,
  ChangeChapterSourceUiState,
  emptyChangeChapterSourceUiState,
  changeChapterSourceIntentBackFromToc,
  changeChapterSourceIntentDeleteSource,
  changeChapterSourceIntentBottomSource,
  changeChapterSourceIntentRefresh,
  changeChapterSourceIntentSelectChapter,
  changeChapterSourceIntentSelectSource,
  changeChapterSourceIntentSetCheckAuthor,
  changeChapterSourceIntentSetLoadInfo,
  changeChapterSourceIntentSetLoadToc,
  changeChapterSourceIntentSetLoadWordCount,
  changeChapterSourceIntentStartStopSearch,
  changeChapterSourceIntentTopSource,
  changeChapterSourceIntentDisableSource,
  changeChapterSourceIntentUpdateQuery
} from '../domain/contract/ChangeChapterSourceContract';
import { SelectionItemCard, SmallPlainIconButton } from '../components/booksource/SelectionItemCard';
import { SearchBar } from '../components/booksource/SearchBar';
import { ScopeSelectSheet, ScopeSelection, ScopeSourceChoice } from '../components/booksource/ScopeSelectSheet';
import { ReaderSheetShell } from '../components/ReaderSheetShell';
import { AppGlyph } from '../components/AppGlyph';
import { UiMenuItem, UiMenuPanel } from '../components/UiMenu';
import { withAlphaHex } from '../data/model/ColorLerp';
import { SPACE_12, SPACE_4, SPACE_8 } from '../components/UiTokens';
import {
  BODY_MEDIUM, BODY_SMALL, LABEL_LARGE, LABEL_MEDIUM, LABEL_SMALL, TITLE_LARGE
} from '../components/typography/TypographyTokens';
import { Strings } from '../lib/Strings';

/** 标题栏按钮命中区 40×40，对齐上游 `MediumTonalButton`（`MediumSeriesIconButtonSize = 40.dp`）。 */
const ACTION_SIZE: number = 40;
/** 进度条高度，上游 `AppLinearProgressIndicator` 默认 4dp。 */
const PROGRESS_HEIGHT: number = 4;
/** 目录 / 候选列表的最大高度（vp）：`ReaderSheetShell` 给了确定高度，这里直接撑满剩余空间。 */
const LOADING_PADDING_V: number = 40;
/** 菜单宽度，与上游 `RoundDropdownMenu` 的默认内容宽度一致。 */
const OPTIONS_MENU_WIDTH: number = 200;
const ITEM_MENU_WIDTH: number = 160;

/**
 * 更换本章源面板内容。
 *
 * 只负责「画 + 发 Intent」，状态与动作都在 `viewmodel/ChangeChapterSourceViewModel.ets`。
 * 面板外壳用 `ReaderSheetShell`（对齐上游 `AppModalBottomSheet`：遮罩 32% 黑、抓手、
 * 顶部 28 圆角、下滑与返回键关闭）。
 */
@Component
export struct ChangeChapterSourceSheet {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorPrimaryContainer') themeColorPrimaryContainer: string = '#CDEDA3';
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F7F7FB';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorSurface') themeColorSurface: string = '#F9FAEF';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';

  /**
   * 容器状态快照。
   *
   * `@Watch` 用来复刻上游 `LaunchedEffect(state.currentTocIndex, state.tocItems)` 的
   * 「进目录后把当前章滚到顶部」：`@Prop` 整体被替换时回调触发，这里只在章号真的变了才滚。
   */
  @Prop @Watch('onStateChanged') state: ChangeChapterSourceUiState = emptyChangeChapterSourceUiState();
  /** 面板动作。上游 `onIntent` 原样透传。 */
  onIntent: (intent: ChangeChapterSourceIntent) => void = () => {};
  /** 关闭面板（上游 `onDismissRequest` / `onAnimationFinish`）。 */
  onDismiss: () => void = () => {};
  /**
   * 某候选源的书评分。上游 `bookScoreFlow(searchBook): StateFlow<Int>`；
   * 本地评分是同步读，宿主直接给当前值（容器 `ChangeChapterSourceViewModel.bookScoreOf`）。
   */
  bookScoreOf: (book: SearchBook) => number = (_book: SearchBook): number => 0;
  /** 图钉点击（上游 `onBookScoreClick`）：切换该书评分。 */
  onBookScoreClick: (book: SearchBook) => void = (_book: SearchBook) => {};
  /** 菜单「编辑」（上游 `onEditSource(item.origin)` → `ReadBookIntent.OpenSourceEditByUrl`）。 */
  onEditSource: (sourceUrl: string) => void = (_sourceUrl: string) => {};
  /**
   * 范围筛选确认（上游 `ApplyScope` 的落地）。
   *
   * 本地 `ScopeSelectSheet` 只在点「确认」时一次性回传 draft，不像上游逐项发 Intent，
   * 所以把三个字段直接交给宿主（容器 `applyScope` 负责编码 `searchScope` 并重搜）。
   */
  onApplyScopeConfirm: (groupNames: string[], sourceNames: string[], sourceUrls: string[],
    isSourceScope: boolean) => void =
    (_groupNames: string[], _sourceNames: string[], _sourceUrls: string[], _isSourceScope: boolean): void => {};

  /** 右上 MoreVert 菜单显隐（上游 `showOptionsMenu`）。 */
  @State private showOptionsMenu: boolean = false;
  /** 范围筛选面板显隐（上游 `showFilterSheet`）。 */
  @State private showFilterSheet: boolean = false;
  /** 当前展开下拉菜单的候选键（`bookUrl + origin`，空串=没有菜单在开）。上游每项各自一个菜单。 */
  @State private openItemMenuKey: string = '';

  /** 目录列表滚动器，用于把当前章滚到顶部。 */
  private tocScroller: Scroller = new Scroller();
  /** 上次滚过的章号，避免同一章重复滚动。 */
  private lastScrolledTocIndex: number = -1;

  /** 状态整体替换时同步滚动位置（复刻上游 `LaunchedEffect`）。 */
  onStateChanged(): void {
    const index: number = this.state.currentTocIndex;
    if (!this.state.showToc || index < 0 || index === this.lastScrolledTocIndex) {
      return;
    }
    this.lastScrolledTocIndex = index;
    // 目录刚灌进来那一帧列表还没布局完，滚到一半就被截断；等一帧再滚。
    setTimeout(() => {
      try {
        this.tocScroller.scrollToIndex(index);
      } catch (error) {
        // 列表尚未挂载（例如数据与视图不同帧），忽略即可，下一帧 @Watch 会再进来。
      }
    }, 0);
  }

  private send(intent: ChangeChapterSourceIntent): void {
    this.onIntent(intent);
  }

  /** 上游四项开关菜单（文案**硬编码中文**，与上游 `RoundDropdownMenuItem(text = "…")` 一致）。 */
  private optionsMenuItems(): UiMenuItem[] {
    return [
      { key: 'checkAuthor', title: '校验作者', selected: this.state.checkAuthor },
      { key: 'loadInfo', title: '加载详情', selected: this.state.loadInfo },
      { key: 'loadToc', title: '加载目录', selected: this.state.loadToc },
      { key: 'loadWordCount', title: '显示更多信息', selected: this.state.loadWordCount }
    ];
  }

  private onOptionsSelect(key: string): void {
    this.showOptionsMenu = false;
    if (key === 'checkAuthor') {
      this.send(changeChapterSourceIntentSetCheckAuthor(!this.state.checkAuthor));
      return;
    }
    if (key === 'loadInfo') {
      this.send(changeChapterSourceIntentSetLoadInfo(!this.state.loadInfo));
      return;
    }
    if (key === 'loadToc') {
      this.send(changeChapterSourceIntentSetLoadToc(!this.state.loadToc));
      return;
    }
    if (key === 'loadWordCount') {
      this.send(changeChapterSourceIntentSetLoadWordCount(!this.state.loadWordCount));
    }
  }

  @Builder
  OptionsMenuPopup() {
    UiMenuPanel({
      items: this.optionsMenuItems(),
      panelWidth: OPTIONS_MENU_WIDTH,
      onSelect: (key: string) => { this.onOptionsSelect(key); }
    })
  }

  /** 单个候选的下拉菜单项（上游：to_top / to_bottom / edit / disable_source / delete）。 */
  private itemMenuItems(book: SearchBook): UiMenuItem[] {
    return [
      { key: 'top', title: Strings.get('to_top'), selected: this.bookScoreOf(book) > 0 },
      { key: 'bottom', title: Strings.get('to_bottom') },
      { key: 'edit', title: Strings.get('edit') },
      { key: 'disable', title: Strings.get('disable_source') },
      { key: 'delete', title: Strings.get('delete') }
    ];
  }

  private onItemMenuSelect(key: string, book: SearchBook): void {
    this.openItemMenuKey = '';
    if (key === 'top') {
      this.send(changeChapterSourceIntentTopSource(book));
      return;
    }
    if (key === 'bottom') {
      this.send(changeChapterSourceIntentBottomSource(book));
      return;
    }
    if (key === 'edit') {
      // 上游：`onEditSource(item.origin)`，且**先 dismiss() 再回调**。
      this.onEditSource(book.origin);
      return;
    }
    if (key === 'disable') {
      this.send(changeChapterSourceIntentDisableSource(book));
      return;
    }
    if (key === 'delete') {
      this.send(changeChapterSourceIntentDeleteSource(book));
    }
  }

  /** 候选主键：上游 `key = { it.bookUrl + it.origin }`。 */
  private static primaryStr(book: SearchBook): string {
    return book.bookUrl + book.origin;
  }

  /** 上游 `getDisplayLastChapterTitle()`：空则「无最新章节」。 */
  private static displayLastChapterTitle(book: SearchBook): string {
    const title: string | null = book.latestChapterTitle;
    return title !== null && title.length > 0 ? title : '无最新章节';
  }

  /** 图钉着色：上游 `tint = if (bookScore > 0) primary else outline`。 */
  private pinTint(book: SearchBook): string {
    return this.bookScoreOf(book) > 0 ? this.themeColorAccent : this.themeColorTextTertiary;
  }

  /** 筛选面板需要的书源清单（上游 `enabledSources: List<BookSourcePart>` → name/url）。 */
  private scopeChoices(): ScopeSourceChoice[] {
    const choices: ScopeSourceChoice[] = [];
    for (const part of this.state.enabledSources) {
      choices.push({ name: part.bookSourceName, url: part.bookSourceUrl });
    }
    return choices;
  }

  /**
   * 范围筛选确认。
   *
   * 上游 `ScopeSelectSheet` 是受控面板：勾选时逐次发 `SelectAllScope` / `ToggleScopeGroup` /
   * `ToggleScopeSource`，`searchScope` 早就改好，`ApplyScope` 只负责落库 + 重搜。本地
   * `components/booksource/ScopeSelectSheet.ets` 是 draft 内部状态、点「确认」才一次性回传
   * （`ScopeSelection`），那三支 Intent 永远不会发，所以选中项必须在这里交给宿主去编码落库，
   * 不能只发一个空的 `ApplyScope`（否则落库的是打开面板前的旧范围）。
   */
  private onApplyScope(selection: ScopeSelection): void {
    this.showFilterSheet = false;
    const sourceNames: string[] = [];
    const sourceUrls: string[] = [];
    for (const picked of selection.sources) {
      sourceNames.push(picked.name);
      sourceUrls.push(picked.url);
    }
    this.onApplyScopeConfirm(selection.groupNames, sourceNames, sourceUrls, selection.isSourceScope);
  }

  // ===== 标题栏 =====

  @Builder
  private TitleRow() {
    Row() {
      Row() {
        if (!this.state.showToc) {
          // 上游 `startAction`：MoreVert + 四项开关菜单。
          Row() {
            AppGlyph({ name: 'more', glyphSize: 20, tint: this.themeColorTextSecondary })
          }
          .width(ACTION_SIZE).height(ACTION_SIZE).justifyContent(FlexAlign.Center).borderRadius(20)
          .accessibilityText(Strings.get('more_menu'))
          .onClick(() => { this.showOptionsMenu = !this.showOptionsMenu; })
          .bindPopup(this.showOptionsMenu, {
            builder: this.OptionsMenuPopup,
            placement: Placement.BottomLeft,
            popupColor: '#00000000',
            enableArrow: false,
            autoCancel: true,
            width: OPTIONS_MENU_WIDTH,
            onStateChange: (event: PopupStateChangeParam) => {
              this.showOptionsMenu = event.isVisible;
            }
          })
        }
      }
      .layoutWeight(1)

      Text(this.state.showToc ? this.state.selectedSourceName : Strings.get('chapter_change_source'))
        .fontSize(TITLE_LARGE)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.themeColorTextPrimary)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .textAlign(TextAlign.Center)
        .layoutWeight(2)

      Row({ space: SPACE_4 }) {
        if (!this.state.showToc) {
          // 上游 `endAction` 第一枚：搜索中是 Pause，空闲是 Refresh。
          Row() {
            AppGlyph({
              name: this.state.isSearching ? 'pause' : 'profileRefresh',
              glyphSize: 20,
              tint: this.themeColorTextSecondary
            })
          }
          .width(ACTION_SIZE).height(ACTION_SIZE).justifyContent(FlexAlign.Center).borderRadius(20)
          .accessibilityText(this.state.isSearching ? Strings.get('pause') : Strings.get('refresh'))
          .onClick(() => { this.send(changeChapterSourceIntentStartStopSearch()); })
          // 上游 `endAction` 第二枚：筛选（范围选择）。
          Row() {
            AppGlyph({ name: 'profileFilterAlt', glyphSize: 20, tint: this.themeColorTextSecondary })
          }
          .width(ACTION_SIZE).height(ACTION_SIZE).justifyContent(FlexAlign.Center).borderRadius(20)
          .accessibilityText(Strings.get('screen'))
          .onClick(() => { this.showFilterSheet = true; })
        }
      }
      .layoutWeight(1)
      .justifyContent(FlexAlign.End)
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
    .padding({ left: SPACE_12, right: SPACE_12, bottom: SPACE_12 })
  }

  // ===== 目录视图（上游 TocContent） =====

  @Builder
  private TocContent() {
    if (this.state.isLoadingToc) {
      // 上游 `Box(fillMaxWidth().padding(vertical = 40.dp), contentAlignment = Center)`。
      Column() {
        LoadingProgress().width(40).height(40).color(this.themeColorAccent)
      }
      .width('100%')
      .padding({ top: LOADING_PADDING_V, bottom: LOADING_PADDING_V })
      .justifyContent(FlexAlign.Center)
      .layoutWeight(1)
    } else {
      List({ space: SPACE_4, scroller: this.tocScroller }) {
        ForEach(this.state.tocItems, (chapter: BookChapter, index: number) => {
          ListItem() {
            SelectionItemCard({
              title: chapter.title,
              containerColor: this.themeColorSurfaceContainerLow,
              selectedContainerColor: withAlphaHex(this.themeColorPrimaryContainer, 0.32),
              isSelected: index === this.state.currentTocIndex,
              onToggleSelection: () => {
                this.send(changeChapterSourceIntentSelectChapter(chapter));
              }
            })
          }
        }, (chapter: BookChapter, index: number) => `${index}-${chapter.url}`)
      }
      .width('100%')
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .padding({ left: SPACE_12, right: SPACE_12 })
    }
  }

  // ===== 候选视图（上游 SearchContent） =====

  @Builder
  private CandidatePin(book: SearchBook) {
    SmallPlainIconButton({
      icon: 'verticalAlignTop',
      iconSize: 20,
      buttonSize: 32,
      label: Strings.get('a11y_pin_source'),
      iconTint: this.pinTint(book),
      onSelect: () => { this.onBookScoreClick(book); }
    })
  }

  /**
   * 副标题三行（上游 `supportingContent`）：作者（labelLargeEmphasized）、
   * 最新章节（labelMediumEmphasized）、字数（labelSmallEmphasized，primary 色，仅开关打开时）。
   */
  @Builder
  private CandidateSupporting(book: SearchBook) {
    Column({ space: SPACE_4 }) {
      Text(book.author)
        .fontSize(LABEL_LARGE)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.themeColorTextPrimary)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
        .textAlign(TextAlign.Start)
      Text(ChangeChapterSourceSheet.displayLastChapterTitle(book))
        .fontSize(LABEL_MEDIUM)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.themeColorTextSecondary)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
        .textAlign(TextAlign.Start)
      if (this.state.loadWordCount && book.chapterWordCountText !== null &&
        book.chapterWordCountText.length > 0) {
        Text(book.chapterWordCountText)
          .fontSize(LABEL_SMALL)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorAccent)
          .maxLines(1)
          .width('100%')
          .textAlign(TextAlign.Start)
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  /** 右侧「更多」按钮 + 下拉菜单（上游每项的 `dropdownContent`）。 */
  @Builder
  private CandidateTrailing(book: SearchBook) {
    Row() {
      SmallPlainIconButton({
        icon: 'more',
        iconSize: 20,
        buttonSize: 32,
        label: Strings.get('more_actions'),
        onSelect: () => {
          const key: string = ChangeChapterSourceSheet.primaryStr(book);
          this.openItemMenuKey = this.openItemMenuKey === key ? '' : key;
        }
      })
    }
    .bindPopup(this.openItemMenuKey === ChangeChapterSourceSheet.primaryStr(book), {
      builder: this.ItemMenuPopup(book),
      placement: Placement.BottomRight,
      popupColor: '#00000000',
      enableArrow: false,
      autoCancel: true,
      width: ITEM_MENU_WIDTH,
      onStateChange: (event: PopupStateChangeParam) => {
        if (!event.isVisible && this.openItemMenuKey === ChangeChapterSourceSheet.primaryStr(book)) {
          this.openItemMenuKey = '';
        }
      }
    })
  }

  @Builder
  private ItemMenuPopup(book: SearchBook) {
    UiMenuPanel({
      items: this.itemMenuItems(book),
      panelWidth: ITEM_MENU_WIDTH,
      onSelect: (key: string) => { this.onItemMenuSelect(key, book); }
    })
  }

  @Builder
  private CandidateCard(book: SearchBook) {
    SelectionItemCard({
      title: book.originName,
      containerColor: this.themeColorSurfaceContainerLow,
      selectedContainerColor: withAlphaHex(this.themeColorPrimaryContainer, 0.32),
      // 上游 `SearchContent` 里 `isSelected` 取默认值 false（换源是点开看目录，不是勾选）。
      isSelected: false,
      hasLeadingContent: true,
      hasSupportingContent: true,
      hasTrailingAction: true,
      contentDescription: book.originName,
      onToggleSelection: () => {
        this.send(changeChapterSourceIntentSelectSource(book));
      },
      leadingContent: () => { this.CandidatePin(book) },
      supportingContent: () => { this.CandidateSupporting(book) },
      trailingAction: () => { this.CandidateTrailing(book) }
    })
  }

  @Builder
  private SearchContent() {
    // 上游 `AppTextField(value = searchQuery, backgroundColor = surface, label = screen)`。
    SearchBar({
      query: this.state.searchQuery,
      placeholder: Strings.get('screen'),
      showClear: this.state.searchQuery.length > 0,
      barColor: this.themeColorSurface,
      onQueryChange: (value: string) => { this.send(changeChapterSourceIntentUpdateQuery(value)); },
      onSearch: (value: string) => { this.send(changeChapterSourceIntentUpdateQuery(value)); },
      onClear: () => { this.send(changeChapterSourceIntentUpdateQuery('')); }
    })
      .margin({ left: SPACE_12, right: SPACE_12 })

    Blank().height(SPACE_12)

    if (this.state.isSearching) {
      // 上游 `AppLinearProgressIndicator` + `Spacer(8)` + 进度文案 + `Spacer(12)`。
      Column({ space: SPACE_8 }) {
        Progress({
          value: this.state.searchProgressDone,
          total: this.state.totalSourceCount > 0 ? this.state.totalSourceCount : 1,
          type: ProgressType.Linear
        })
          .width('100%')
          .height(PROGRESS_HEIGHT)
          .color(this.themeColorAccent)
        Text(`${this.state.searchProgressDone} / ${this.state.totalSourceCount} · ${this.state.searchResults.length}`)
          .fontSize(BODY_SMALL)
          .fontColor(this.themeColorTextTertiary)
          .width('100%')
          .textAlign(TextAlign.Start)
      }
      .width('100%')
      .padding({ left: SPACE_12, right: SPACE_12 })

      Blank().height(SPACE_12)
    }

    if (this.state.searchResults.length === 0) {
      // 上游 `Box(fillMaxWidth().padding(vertical = 40.dp)) { EmptyMessage(search_empty) }`。
      Column() {
        Text(Strings.get('search_empty'))
          .fontSize(BODY_MEDIUM)
          .fontColor(this.themeColorTextTertiary)
      }
      .width('100%')
      .padding({ top: LOADING_PADDING_V, bottom: LOADING_PADDING_V })
      .justifyContent(FlexAlign.Center)
      .layoutWeight(1)
    } else {
      List({ space: SPACE_8 }) {
        ForEach(this.state.searchResults, (book: SearchBook) => {
          ListItem() {
            this.CandidateCard(book)
          }
        }, (book: SearchBook) => ChangeChapterSourceSheet.primaryStr(book))
      }
      .width('100%')
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .padding({ left: SPACE_12, right: SPACE_12 })
    }
  }

  /** 范围筛选面板（上游 `ScopeSelectSheet(...)`）。 */
  @Builder
  private ScopeFilterPanel() {
    ScopeSelectSheet({
      initialIsAll: this.state.scopeState.isAll,
      initialIsSourceScope: this.state.scopeState.isSource,
      initialGroupNames: this.state.scopeState.displayNames,
      initialSourceUrls: this.state.scopeState.sourceUrls,
      groups: this.state.enabledGroups,
      sources: this.scopeChoices(),
      onOpenSourceManage: () => { this.showFilterSheet = false; },
      onApplyScope: (selection: ScopeSelection) => { this.onApplyScope(selection); },
      onDismissRequest: () => { this.showFilterSheet = false; }
    })
  }

  build() {
    ReaderSheetShell({
      scrimColor: '#52000000',
      panelColor: this.themeColorSurfaceSecondary,
      panelHeight: '70%',
      onDismiss: () => { this.onDismiss(); }
    }) {
      Column() {
        this.TitleRow()

        if (this.state.showToc) {
          this.TocContent()
        } else {
          this.SearchContent()
        }

        // 上游 `Spacer(modifier = Modifier.height(16.dp))`。
        Blank().height(16)
      }
      .width('100%')
      .height('100%')
      .alignItems(HorizontalAlign.Start)
      // 范围筛选面板：上游是在 `AppModalBottomSheet` 里再弹一层 `ScopeSelectSheet`，
      // 本地按整本换源面板的既有写法用 `bindSheet` 叠第二层（`ChangeSourceSheet.ets:739`）。
      .bindSheet(this.showFilterSheet, this.ScopeFilterPanel(), {
        backgroundColor: this.themeColorSurfaceElevated,
        height: SheetSize.LARGE,
        dragBar: true,
        showClose: false,
        onDisappear: () => { this.showFilterSheet = false; }
      })
    }
  }
}
