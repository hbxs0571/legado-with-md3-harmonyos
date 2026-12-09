// 换源面板（P8）：候选源列表 + 迁移选项 + 换源执行。
// 挂 Index 根的条件覆盖组件（不用 bindSheet：BookInfoPage 已占用同组件的 sheet 槽），
// 搜索与校验在面板内完成，确认后把候选交给 Index 落库（Index 持有书架与进度写入能力）。
//
// 逐项对齐上游 `ui/widget/components/changeSource/ChangeSourceSheet.kt`（603 行）：
//   - 标题栏：左侧 `startAction` = MoreVert（四项开关 + 书源管理）+ 齿轮（迁移选项）；
//     右侧 `endAction` = 暂停/刷新 + 筛选（范围选择）。**上游没有「✕」**，关闭靠点遮罩。
//   - 标题下 `AppTextField(label = screen)` 过滤候选（`:300-336`）。
//   - 搜索中画 `AppLinearProgressIndicator` + `"${progress.first} / totalSourceCount · ${items.size}"`。
//   - 候选卡是 `SelectionItemCard`（`:355-420`），左侧图钉（置顶）、右侧下拉菜单（置顶/置底/禁用/删除）。
//
// 与上游的两处必要差异：
//   ① 上游是 `AppModalBottomSheet`（自带 dragHandle 与 dismiss），本地是覆盖层，所以额外保留
//      底部「取消 / 确认换源」一行——上游点候选卡即执行换源，本地必须先选再确认（Index 要落库）。
//   ② 上游每项菜单含「编辑」，本地没有「从换源面板跳书源编辑页」的路由出口（Index 只暴露
//      `onOpenSourceManage`），故本地该项改为「打开书源管理」并保留在头部菜单里。
import { Book } from '../model/Book';
import {
  ChangeSourceSearchUseCase, ChangeSourceCandidate, ChangeSourceMigrationOptions, defaultMigrationOptions,
  SearchToken
} from '../domain/usecase/ChangeSourceSearchUseCase';
import { BookSourceRepository } from '../data/repository/BookSourceRepository';
import { BookScoreRepository } from '../data/repository/BookScoreRepository';
import { ChangeSourceMigrationOptionsSheet } from '../components/booksource/ChangeSourceMigrationOptionsSheet';
import { SelectionItemCard, SmallPlainIconButton } from '../components/booksource/SelectionItemCard';
import { SearchBar } from '../components/booksource/SearchBar';
import { ScopeSelectSheet, ScopeSelection, ScopeSourceChoice } from '../components/booksource/ScopeSelectSheet';
import { AppGlyph } from '../components/AppGlyph';
import { UiMenuItem, UiMenuPanel } from '../components/UiMenu';
import {
  ChangeSourceSettings, ChangeSourceSettingsRepository, copyChangeSourceSettings,
  DEFAULT_CHANGE_SOURCE_SETTINGS
} from '../data/repository/ChangeSourceSettingsRepository';
import { BookSource } from '../model/BookSource';
import {
  encodeSources, ScopeSourceItem, scopeGroupNames, scopeIsAll, scopeIsSource, scopeSourceUrls
} from '../bookSource/SearchScopeCodec';
import { withAlphaHex } from '../data/model/ColorLerp';
import { SPACE_12, SPACE_4, SPACE_8 } from '../components/UiTokens';
import {
  BODY_SMALL, LABEL_LARGE, LABEL_MEDIUM, LABEL_SMALL, TITLE_LARGE, TITLE_MEDIUM
} from '../components/typography/TypographyTokens';
import { appContainer } from '../di/AppContainer';
import { Strings } from '../lib/Strings';
import { UiStateStore, UiStateValue } from '../lib/UiStateStore';

/**
 * 本页界面态的持久化命名空间（批11f）。
 *
 * 上游 `ChangeSourceSheet.kt` 有三处无 key 的 `rememberSaveable`：
 *   - `:120 searchQuery`（候选过滤词，`:300-336` 的 `AppTextField`）
 *   - `:130 showOptionsMenu`（右上 MoreVert 四项开关菜单）
 *   - `:131 showFilterSheet`（右侧范围筛选面板）
 * 三处都没有 key，即跨 Activity 重建与进程回收存活，本地按同一口径落盘。
 */
const CHANGE_SOURCE_UI_NAMESPACE: string = 'changeSource';

@Component
export struct ChangeSourceSheet {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorPrimaryContainer') themeColorPrimaryContainer: string = '#CDEDA3';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  /** 上游 `sheetContainerColor = colorScheme.surfaceContainer`（`AppModalBottomSheet.kt:62-63`）。 */
  @StorageProp('themeColorSurfaceContainer') themeColorSurfaceContainer: string = '#EEEFE3';
  /**
   * 主按钮文字色。上游「确认」走 M3 filled `Button`，内容色是 `onPrimary`；
   * 本地原来写死 `#FFFFFF`，在浅绿 primary 底上对比度不足（深色档 primary 是 `#B1D18A`）。
   */
  @StorageProp('themeColorOnPrimary') themeColorOnPrimary: string = '#FFFFFF';
  /** 上游候选卡未选中底色 `containerColor = colorScheme.onSheetContent`（= surface）。 */
  @StorageProp('themeColorSurface') themeColorSurface: string = '#F9FAEF';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;

  book: Book | null = null;
  onClose: () => void = () => {};
  /** 确认换源：Index 负责迁移进度、替换书与目录、清缓存。 */
  onConfirm: (candidate: ChangeSourceCandidate, options: ChangeSourceMigrationOptions) => Promise<void> =
    async (_c: ChangeSourceCandidate, _o: ChangeSourceMigrationOptions): Promise<void> => {};
  /** 打开书源管理页（上游菜单最后一项「书源管理」→ `MainActivity.createBookSourceManageIntent`）。 */
  onOpenSourceManage: () => void = () => {};

  @State candidates: ChangeSourceCandidate[] = [];
  @State selectedUrl: string = '';
  @State searching: boolean = true;
  @State options: ChangeSourceMigrationOptions = defaultMigrationOptions();
  @State resultMessage: string = '';
  /** 迁移选项面板显隐（上游 `showMigrationOptions`，`:128`）。 */
  @State showMigrationOptions: boolean = false;
  /** 范围筛选面板显隐（上游 `showFilterSheet`，`endAction` 的 FilterList 按钮）。 */
  @State showFilterSheet: boolean = false;
  /** 候选过滤关键词（上游 `searchQuery`，`:300-336` 的 `AppTextField`）。 */
  @State searchKey: string = '';
  /** 搜索进度：已完成源数 / 总源数（上游 `changeSourceProgress`，`ChangeBookSourceComposeViewModel.kt:93-94`）。 */
  @State progressCompleted: number = 0;
  @State progressTotal: number = 0;
  /**
   * 换源设置的当前快照，对齐上游 `ChangeSourceSheet.kt:259-300` 右上 MoreVert 菜单里的
   * 四个开关。初值取仓储缓存（默认全 false），`aboutToAppear` 里再按偏好库刷新一次。
   */
  @State settings: ChangeSourceSettings = copyChangeSourceSettings(DEFAULT_CHANGE_SOURCE_SETTINGS);
  /** MoreVert 菜单显隐（上游 `showOptionsMenu`）。 */
  @State showOptionsMenu: boolean = false;
  /** 当前展开下拉菜单的候选源 URL（空串=没有菜单在开）。上游每项各自一个 `RoundDropdownMenu`。 */
  @State openItemMenuUrl: string = '';
  /** 可用的书源分组名（筛选面板用，上游 `enabledGroups`）。 */
  @State enabledGroups: string[] = [];
  /** 可用的书源（筛选面板用，上游 `enabledSources` 只取 name/url）。 */
  @State enabledSources: ScopeSourceChoice[] = [];

  /**
   * 当前这次搜索的取消令牌。
   *
   * 上游 `startOrStopSearch()`（`ChangeBookSourceComposeViewModel.kt:328-334`）在搜索中再点
   * 就把协程 cancel 掉；本地是 8 路并发 Promise，无法 abort 网络请求，用令牌让 worker
   * 在下一个检查点返回，效果上是「不再往界面里塞结果」。
   */
  private searchToken: SearchToken = new SearchToken();

  aboutToAppear(): void {
    // 批11f：恢复上游三条 `rememberSaveable`（`ChangeSourceSheet.kt:120/130/131`）。
    // 注意面板每次打开都是新实例，恢复的是「上次关面板时留下的过滤词与两个菜单开合」——
    // 上游靠 `rememberSaveable` 在 Activity 重建后原样还回来，本地靠落盘等价。
    UiStateStore.open(this.getUIContext().getHostContext() as Context);
    this.searchKey = UiStateStore.getString(CHANGE_SOURCE_UI_NAMESPACE, 'searchKey', '');
    this.showOptionsMenu = UiStateStore.getBoolean(CHANGE_SOURCE_UI_NAMESPACE, 'showOptionsMenu', false);
    this.showFilterSheet = UiStateStore.getBoolean(CHANGE_SOURCE_UI_NAMESPACE, 'showFilterSheet', false);
    this.loadSettings();
    this.runSearch();
  }

  aboutToDisappear(): void {
    // 批11f：与 `aboutToAppear` 的读取成对。菜单开合也一并存——上游那两条是 `rememberSaveable`，
    // 重建后菜单仍是开着的（`showOptionsMenu` / `showFilterSheet` 都没有 key 做重置）。
    const values = new Map<string, UiStateValue>();
    values.set('searchKey', this.searchKey);
    values.set('showOptionsMenu', this.showOptionsMenu);
    values.set('showFilterSheet', this.showFilterSheet);
    void UiStateStore.commit(this.getUIContext().getHostContext() as Context, CHANGE_SOURCE_UI_NAMESPACE, values);
    // 面板关掉时作废在途搜索，避免回调继续写已销毁的组件状态。
    this.searchToken.cancel();
  }

  /** 先把换源设置读进面板，再据此跑候选搜索（顺序影响 checkAuthor 是否生效）。 */
  private async loadSettings(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    await appContainer().changeSourceSettings.load(context);
    this.settings = copyChangeSourceSettings(appContainer().changeSourceSettings.current());
  }

  /**
   * 改一个开关后重新搜索，对齐上游 `ChangeBookSourceComposeViewModel.kt:411-435`：
   * 四个 setter 各自 `if (settings.value.xxx == enabled) return` 早退，改完再 `refresh()`。
   * 这里用「值没变就早退」保持同样语义。
   */
  private async toggleSetting(key: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    // 菜单项是「点一下取反」（上游 `onClick = { viewModel.onCheckAuthorChange(!checkAuthor) }`），
    // 与 setter 内部「传入值与当前相同就早退」是两回事，这里取反后必变，不需要早退判断。
    const next = copyChangeSourceSettings(this.settings);
    if (key === 'checkAuthor') {
      next.checkAuthor = !next.checkAuthor;
    } else if (key === 'loadInfo') {
      next.loadInfo = !next.loadInfo;
    } else if (key === 'loadToc') {
      next.loadToc = !next.loadToc;
    } else if (key === 'loadWordCount') {
      next.loadWordCount = !next.loadWordCount;
    } else {
      return;
    }
    this.settings = await appContainer().changeSourceSettings.update(
      context, (_current: ChangeSourceSettings) => next
    );
    // 上游 `:411-435` 四个 setter 改完都重新搜一遍，本地同样重跑候选搜索。
    this.runSearch();
  }

  /** 菜单项：四项开关（已开为 selected）+ 分隔线 + 「书源管理」。 */
  private optionsMenuItems(): UiMenuItem[] {
    return [
      { key: 'checkAuthor', title: Strings.get('checkAuthor'), selected: this.settings.checkAuthor },
      { key: 'loadInfo', title: '加载详情', selected: this.settings.loadInfo },
      { key: 'loadToc', title: Strings.get('load_toc'), selected: this.settings.loadToc },
      { key: 'loadWordCount', title: Strings.get('show_more_info'), selected: this.settings.loadWordCount },
      { key: 'divider', title: '', divider: true },
      { key: 'manage', title: Strings.get('book_source_manage') }
    ];
  }

  /** 菜单回调：开关项切换并重搜，分隔线忽略，管理项打开书源管理页。 */
  private onOptionsSelect(key: string): void {
    this.showOptionsMenu = false;
    if (key === 'divider') { return; }
    if (key === 'manage') { this.onOpenSourceManage(); return; }
    this.toggleSetting(key);
  }

  /** MoreVert 菜单面板，挂右上按钮的 bindPopup。 */
  @Builder
  OptionsMenuPopup() {
    UiMenuPanel({
      items: this.optionsMenuItems(),
      panelWidth: 200,
      onSelect: (key: string) => this.onOptionsSelect(key)
    })
  }

  /** 单个候选的下拉菜单项（上游 `RoundDropdownMenuItem`：置顶 / 置底 / 禁用 / 删除）。 */
  private itemMenuItems(item: ChangeSourceCandidate): UiMenuItem[] {
    return [
      { key: 'top', title: Strings.get('to_top'), selected: item.bookScore > 0 },
      { key: 'bottom', title: Strings.get('to_bottom') },
      { key: 'disable', title: '禁用' },
      { key: 'delete', title: '删除' }
    ];
  }

  /**
   * 候选项菜单回调，逐项对齐上游 `ChangeBookSourceComposeViewModel.kt:489-511`：
   * `topSource` / `bottomSource` / `disableSource` / `del`。
   *
   * 本地差异：`topSource` / `bottomSource` 只写书评分并重排（上游同时把书源 `customOrder`
   * 改到最前/最后，那一步在 `ChangeSourceSearchUseCase.kt:360-366` 里是 `setBookScore`，
   * 书源顺序本身不动），所以这里也只动评分。
   */
  private async onItemMenuSelect(key: string, item: ChangeSourceCandidate): Promise<void> {
    this.openItemMenuUrl = '';
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const title = this.book !== null ? this.book.title : '';
    const author = this.book !== null ? this.book.author : '';
    if (key === 'top') {
      await appContainer().bookScore.top(context, item.sourceUrl, title, author);
    } else if (key === 'bottom') {
      await appContainer().bookScore.bottom(context, item.sourceUrl, title, author);
    } else if (key === 'disable') {
      await appContainer().bookSource.disableOne(context, item.sourceUrl);
    } else if (key === 'delete') {
      await appContainer().bookSource.deleteOne(context, item.sourceUrl);
    } else {
      return;
    }
    // 上游四个动作之后都 `refresh()`（`:489-511` 各分支末尾），本地同样重跑一次候选搜索。
    await this.runSearch();
  }

  /**
   * 图钉：切换书评分并置顶，对齐上游 `onBookScoreClick`（`ChangeBookSourceComposeViewModel.kt:541-545`）：
   * `topSource(searchBook)` 之后 `setBookScore(currentScore > 0 ? 0 : 1)`。
   */
  private async toggleBookScore(item: ChangeSourceCandidate): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const title = this.book !== null ? this.book.title : '';
    const author = this.book !== null ? this.book.author : '';
    await appContainer().bookScore.toggle(context, item.sourceUrl, title, author);
    await this.runSearch();
  }

  /** 加载筛选面板需要的分组与书源清单（上游 `enabledGroups` / `enabledSources`）。 */
  private refreshScopeChoices(): void {
    const all: BookSource[] = appContainer().bookSource.getAll();
    const groups: string[] = [];
    const sources: ScopeSourceChoice[] = [];
    for (const source of all) {
      if (!source.enabled || source.bookSourceType !== 0) { continue; }
      sources.push({ name: source.bookSourceName, url: source.bookSourceUrl });
      const groupText: string = source.bookSourceGroup ?? '';
      for (const groupName of groupText.split(/\s*[,，]\s*/)) {
        const trimmed = groupName.trim();
        if (trimmed.length > 0 && groups.indexOf(trimmed) < 0) { groups.push(trimmed); }
      }
    }
    this.enabledGroups = groups;
    this.enabledSources = sources;
  }

  /** 打开筛选面板（上游 `endAction` 的 FilterList 按钮 → `showFilterSheet = true`）。 */
  private openFilterSheet(): void {
    this.refreshScopeChoices();
    this.showFilterSheet = true;
  }

  /** 筛选面板确认：写回 `searchScope` 并重搜（上游 `setSearchScope` + `refresh()`）。 */
  private async onApplyScope(selection: ScopeSelection): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    this.showFilterSheet = false;
    // 上游 `SearchScope.toString()`：源范围写源，组范围写组，都没有就是空串（= 全部）。
    const scopeItems: ScopeSourceItem[] = [];
    for (const picked of selection.sources) {
      scopeItems.push({ name: picked.name, url: picked.url });
    }
    const raw: string = selection.isSourceScope
      ? encodeSources(scopeItems)
      : (selection.groupNames.length > 0 ? selection.groupNames.join(',') : '');
    this.settings = await appContainer().changeSourceSettings.update(
      context, (current: ChangeSourceSettings) => {
        const next = copyChangeSourceSettings(current);
        next.searchScope = raw;
        return next;
      }
    );
    await this.runSearch();
  }

  /** 筛选按钮上显示的当前范围文案（上游 `scopeDisplay`）。 */
  private scopeLabel(): string {
    const raw = this.settings.searchScope;
    if (scopeIsAll(raw)) { return Strings.get('all_source'); }
    if (scopeIsSource(raw)) { return `${scopeSourceUrls(raw).length} 个书源`; }
    return `${scopeGroupNames(raw).length} 个分组`;
  }

  /**
   * 跑一次候选搜索。
   *
   * 对齐上游 `ChangeSourceSearchUseCase.search(name, author, scope, oldBook, fromReadBookActivity)`：
   * 换源面板从书架进来，不是从阅读页，`fromReadBookActivity` 传 false（取字数时选最后一章）。
   */
  private async runSearch(): Promise<void> {
    if (this.book === null) { return; }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    // 作废上一次在途搜索（上游 `stopSearch()` 取消协程）。
    this.searchToken.cancel();
    const token = new SearchToken();
    this.searchToken = token;
    this.searching = true;
    this.candidates = [];
    this.resultMessage = '';
    this.progressCompleted = 0;
    this.progressTotal = 0;
    await appContainer().bookSource.load(context);
    if (token.cancelled) { return; }
    const list = await ChangeSourceSearchUseCase.searchCandidates(
      this.book.title, this.book.author, this.book.origin ?? '', this.settings, this.book, false, false,
      (completed: number, total: number, results: ChangeSourceCandidate[]) => {
        // 边搜边长：上游每搜到一个源就 `searchResults.add` 并刷新 `_searchDataFlow`。
        if (token.cancelled) { return; }
        this.progressCompleted = completed;
        this.progressTotal = total;
        this.candidates = results;
      },
      token
    );
    if (token.cancelled) { return; }
    this.candidates = list;
    // 默认选第一个校验通过的候选（本地面板需要显式确认，所以要有默认选中）。
    if (this.selectedUrl.length === 0) {
      const first = list.find((c: ChangeSourceCandidate) => c.verified);
      if (first !== undefined) { this.selectedUrl = first.sourceUrl; }
    }
    this.searching = false;
    if (list.length === 0) { this.resultMessage = '没有可用的候选源'; }
  }

  /** 搜索中再点「暂停/刷新」：对齐上游 `startOrStopSearch()`（`:328-334`）。 */
  private toggleSearch(): void {
    if (this.searching) {
      this.searchToken.cancel();
      this.searching = false;
      this.resultMessage = '已停止搜索';
      return;
    }
    this.runSearch();
  }

  private selectedCandidate(): ChangeSourceCandidate | undefined {
    return this.candidates.find((c: ChangeSourceCandidate) => c.sourceUrl === this.selectedUrl);
  }

  private async confirm(): Promise<void> {
    const picked = this.selectedCandidate();
    if (picked === undefined || !picked.verified) {
      this.resultMessage = '请选择一个校验通过的候选源';
      return;
    }
    this.resultMessage = '正在换源…';
    await this.onConfirm(picked, this.options);
    this.onClose();
  }

  /** 按搜索框过滤后的候选（上游 `filterResults()` 的过滤条件）。 */
  private visibleCandidates(): ChangeSourceCandidate[] {
    return ChangeSourceSearchUseCase.screenCandidates(this.candidates, this.searchKey);
  }

  /** 候选卡是否处于「当前选中」：上游 `isSelected = item.bookUrl == oldBook.bookUrl`。 */
  private isCandidateSelected(item: ChangeSourceCandidate): boolean {
    return item.sourceUrl === this.selectedUrl && item.verified;
  }

  /** 图钉着色：上游 `tint = if (bookScore > 0) primary else outline`。 */
  private pinTint(item: ChangeSourceCandidate): string {
    return item.bookScore > 0 ? this.themeColorAccent : this.themeColorTextTertiary;
  }

  /** 候选卡插槽：左侧图钉（置顶该源）。 */
  @Builder
  CandidatePin(item: ChangeSourceCandidate) {
    SmallPlainIconButton({
      icon: 'verticalAlignTop',
      iconSize: 20,
      buttonSize: 32,
      label: item.bookScore > 0 ? '取消置顶' : '置顶该书源',
      iconTint: this.pinTint(item),
      onSelect: () => { this.toggleBookScore(item); }
    })
  }

  /**
   * 候选卡插槽：副标题区三行，逐行对齐上游 `supportingContent`（`ChangeSourceSheet.kt:377-400`）：
   * 作者（labelLargeEmphasized）、最新章节（labelMediumEmphasized）、字数（labelSmallEmphasized，primary 色）。
   */
  @Builder
  CandidateSupporting(item: ChangeSourceCandidate) {
    Column({ space: SPACE_4 }) {
      Text(item.book !== null ? item.book.author : '')
        .fontSize(LABEL_LARGE)
        .fontColor(this.themeColorTextPrimary)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
        .textAlign(TextAlign.Start)
      Text(item.lastChapterTitle.length > 0 ? item.lastChapterTitle : '无最新章节')
        .fontSize(LABEL_MEDIUM)
        .fontColor(this.themeColorTextSecondary)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
        .textAlign(TextAlign.Start)
      if (this.settings.loadWordCount && item.chapterWordCountText.length > 0) {
        Text(item.chapterWordCountText)
          .fontSize(LABEL_SMALL)
          .fontColor(this.themeColorAccent)
          .maxLines(1)
          .width('100%')
          .textAlign(TextAlign.Start)
      }
      // 校验结论：上游没有这一行（它只展示搜到的书），本地为「哪个源搜到了/没搜到」而加，
      // 放在 supportingContent 末尾、用最轻的字号，不抢作者与章节。
      if (!item.verified) {
        Text(item.message.length > 0 ? item.message : '校验失败')
          .fontSize(LABEL_SMALL)
          .fontColor(this.themeColorTextTertiary)
          .maxLines(2)
          .width('100%')
          .textAlign(TextAlign.Start)
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  /** 候选卡插槽：右侧「更多」按钮（上游 `SmallPlainButton(AppIcons.MoreVert)` + `RoundDropdownMenu`）。 */
  @Builder
  CandidateTrailing(item: ChangeSourceCandidate) {
    Row() {
      SmallPlainIconButton({
        icon: 'more',
        iconSize: 20,
        buttonSize: 32,
        label: Strings.get('more_actions'),
        onSelect: () => {
          this.openItemMenuUrl = this.openItemMenuUrl === item.sourceUrl ? '' : item.sourceUrl;
        }
      })
    }
    .bindPopup(this.openItemMenuUrl === item.sourceUrl, {
      builder: this.ItemMenuPopup(item),
      placement: Placement.BottomRight,
      popupColor: '#00000000',
      enableArrow: false,
      autoCancel: true,
      width: 160,
      onStateChange: (event: PopupStateChangeParam) => {
        if (!event.isVisible && this.openItemMenuUrl === item.sourceUrl) {
          this.openItemMenuUrl = '';
        }
      }
    })
  }

  /** 单张候选卡（`SelectionItemCard`，与上游同构）。 */
  @Builder
  CandidateCard(item: ChangeSourceCandidate) {
    SelectionItemCard({
      title: item.sourceName,
      // 上游 `containerColor = colorScheme.onSheetContent`（= surface）。
      containerColor: this.themeColorSurface,
      // 上游 `selectedContainerColor = colorScheme.primaryContainer.copy(alpha = 0.32f)`。
      selectedContainerColor: withAlphaHex(this.themeColorPrimaryContainer, 0.32),
      isSelected: this.isCandidateSelected(item),
      hasLeadingContent: true,
      hasSupportingContent: true,
      hasTrailingAction: true,
      contentDescription: `${item.sourceName}，${item.verified ? '校验通过' : '校验失败'}`,
      onToggleSelection: () => {
        if (item.verified) { this.selectedUrl = item.sourceUrl; }
      },
      // `@BuilderParam` 插槽要传「调用」而非「调用结果」，所以包一层箭头函数
      // （同 `SearchPage.ets:1723` 的 `trailingAction: () => { this.historyDeleteSlot(...) }`）。
      leadingContent: () => { this.CandidatePin(item) },
      supportingContent: () => { this.CandidateSupporting(item) },
      trailingAction: () => { this.CandidateTrailing(item) }
    })
  }

  /** 单项下拉菜单面板。 */
  @Builder
  ItemMenuPopup(item: ChangeSourceCandidate) {
    UiMenuPanel({
      items: this.itemMenuItems(item),
      panelWidth: 160,
      onSelect: (key: string) => { this.onItemMenuSelect(key, item); }
    })
  }

  /**
   * 迁移选项面板。
   *
   * 对齐上游 `ChangeSourceSheet.kt:575-583`：
   * `ChangeSourceMigrationOptionsSheet(show = showMigrationOptions, title = "换源选项",
   *   initialOptions = settings.migrationOptions(), onDismissRequest = { showMigrationOptions = false },
   *   onConfirm = { options -> viewModel.setMigrationOptions(options); showMigrationOptions = false })`。
   */
  @Builder
  MigrationOptionsPanel() {
    ChangeSourceMigrationOptionsSheet({
      title: '换源选项',
      subtitle: '',
      showDeleteDownloaded: true,
      initialOptions: this.options,
      onDismissRequest: () => { this.showMigrationOptions = false; },
      onConfirm: (options: ChangeSourceMigrationOptions) => {
        this.options = options;
        this.showMigrationOptions = false;
      }
    })
  }

  /** 范围筛选面板（上游 `ScopeSelectSheet(show = showFilterSheet, ...)`）。 */
  @Builder
  ScopeFilterPanel() {
    ScopeSelectSheet({
      initialIsAll: scopeIsAll(this.settings.searchScope),
      initialIsSourceScope: scopeIsSource(this.settings.searchScope),
      initialGroupNames: scopeGroupNames(this.settings.searchScope),
      initialSourceUrls: scopeSourceUrls(this.settings.searchScope),
      groups: this.enabledGroups,
      sources: this.enabledSources,
      onOpenSourceManage: () => {
        this.showFilterSheet = false;
        this.onOpenSourceManage();
      },
      onApplyScope: (selection: ScopeSelection) => { this.onApplyScope(selection); },
      onDismissRequest: () => { this.showFilterSheet = false; }
    })
  }

  build() {
    // 面板贴底：对齐必须写在 Stack 的 alignContent 上。
    // 之前写在 Column 自身的 `.align(Alignment.Bottom)` 是子组件对齐属性，管的是 Column
    // 内部子元素的排列，对「Column 在 Stack 里的位置」没有任何作用 —— Stack 默认
    // alignContent 为 Center，于是面板被垂直居中，底部空出一条与顶边等高的遮罩区
    // （实测面板 [0,396][1280,2436]，屏高 2832，396 = (2832 - 2040) / 2）。
    Stack({ alignContent: Alignment.Bottom }) {
      // 上半透明遮罩，点空白处关闭。
      Column()
        .width('100%').height('100%')
        .backgroundColor(this.themePureBlack ? '#99000000' : '#66000000')
        .accessibilityLevel('no')
        .onClick(() => this.onClose())

      Column() {
        // 标题栏：上游 `AppModalBottomSheet` 的 startAction（左）+ 居中标题 + endAction（右）。
        Row() {
          Row({ space: SPACE_4 }) {
            // MoreVert：四项开关 + 书源管理（上游 `startAction` 第一个按钮）。
            Row() {
              AppGlyph({ name: 'more', glyphSize: 20, tint: this.themeColorTextSecondary })
            }
            .width(40).height(40).justifyContent(FlexAlign.Center).borderRadius(20)
            .accessibilityText(Strings.get('more'))
            .onClick(() => { this.showOptionsMenu = !this.showOptionsMenu; })
            .bindPopup(this.showOptionsMenu, {
              builder: this.OptionsMenuPopup,
              placement: Placement.BottomLeft,
              popupColor: '#00000000',
              enableArrow: false,
              autoCancel: true,
              width: 200,
              onStateChange: (event: PopupStateChangeParam) => {
                this.showOptionsMenu = event.isVisible;
              }
            })
            // 齿轮：迁移选项（上游 `startAction` 第二个按钮）。
            Row() {
              AppGlyph({ name: 'settings', glyphSize: 20, tint: this.themeColorTextSecondary })
            }
            .width(40).height(40).justifyContent(FlexAlign.Center).borderRadius(20)
            .accessibilityText('换源选项')
            .onClick(() => { this.showMigrationOptions = true; })
          }

          Text(Strings.get('change_origin'))
            .fontSize(TITLE_MEDIUM)
            .fontColor(this.themeColorTextPrimary)
            .layoutWeight(1)
            .textAlign(TextAlign.Center)
            .maxLines(1)

          Row({ space: SPACE_4 }) {
            // 暂停 / 刷新（上游 `endAction` 第一个按钮，图标随 isSearching 切换）。
            Row() {
              AppGlyph({
                name: this.searching ? 'pause' : 'profileRefresh',
                glyphSize: 20,
                tint: this.themeColorTextSecondary
              })
            }
            .width(40).height(40).justifyContent(FlexAlign.Center).borderRadius(20)
            .accessibilityText(this.searching ? '停止搜索' : '重新搜索')
            .onClick(() => this.toggleSearch())
            // 筛选：范围选择（上游 `endAction` 第二个按钮）。
            Row() {
              AppGlyph({ name: 'profileFilterAlt', glyphSize: 20, tint: this.themeColorTextSecondary })
            }
            .width(40).height(40).justifyContent(FlexAlign.Center).borderRadius(20)
            .accessibilityText('筛选书源范围')
            .onClick(() => this.openFilterSheet())
          }
        }.width('100%').padding({ bottom: SPACE_12 })

        // 候选过滤框（上游 `AppTextField(label = screen)`，`ChangeSourceSheet.kt:300-336`）。
        SearchBar({
          query: this.searchKey,
          placeholder: '搜索源名称或最新章节',
          showClear: this.searchKey.length > 0,
          barColor: this.themeColorSurface,
          onQueryChange: (value: string) => { this.searchKey = value; },
          onSearch: (value: string) => { this.searchKey = value; },
          onClear: () => { this.searchKey = ''; }
        })

        // 搜索进度（上游 `AppLinearProgressIndicator` + `"${completed} / total · ${items.size}"`）。
        if (this.searching) {
          Column({ space: SPACE_8 }) {
            Progress({
              value: this.progressCompleted,
              total: this.progressTotal > 0 ? this.progressTotal : 1,
              type: ProgressType.Linear
            })
              .width('100%')
              .height(4)
              .color(this.themeColorAccent)
              .backgroundColor(this.themeSurfaceVariantForProgress())
            Text(`${this.progressCompleted} / ${this.progressTotal} · ${this.candidates.length}`)
              .fontSize(BODY_SMALL)
              .fontColor(this.themeColorTextTertiary)
              .width('100%')
              .textAlign(TextAlign.Start)
          }
          .width('100%')
          .margin({ top: SPACE_12, bottom: SPACE_12 })
        }

        // 筛选范围提示（上游筛选后只体现在结果数量上，本地多给一行说明当前范围）。
        if (!scopeIsAll(this.settings.searchScope)) {
          Text(`范围：${this.scopeLabel()}`)
            .fontSize(LABEL_SMALL)
            .fontColor(this.themeColorTextTertiary)
            .width('100%')
            .margin({ top: SPACE_8 })
        }

        // 候选列表 / 空态（上游 `if (items.isEmpty()) EmptyMessage(search_empty) else LazyColumn`）。
        if (this.visibleCandidates().length > 0) {
          Scroll() {
            Column() {
              ForEach(this.visibleCandidates(), (item: ChangeSourceCandidate) => {
                Column() {
                  this.CandidateCard(item)
                }.width('100%').margin({ bottom: SPACE_8 })
              }, (item: ChangeSourceCandidate) => item.sourceUrl)
            }.width('100%')
          }.width('100%').layoutWeight(1).scrollBar(BarState.Off)
            .margin({ top: SPACE_8 })
        } else {
          Column() {
            Text(this.searching ? '正在搜索候选源…'
              : (this.resultMessage.length > 0 ? this.resultMessage : '没有搜索到内容'))
              .fontSize(LABEL_MEDIUM)
              .fontColor(this.themeColorTextTertiary)
          }
          .width('100%')
          .padding({ top: 40, bottom: 40 })
          .justifyContent(FlexAlign.Center)
          .layoutWeight(1)
        }

        if (this.resultMessage.length > 0 && !this.searching && this.visibleCandidates().length > 0) {
          Text(this.resultMessage).fontSize(BODY_SMALL).fontColor(this.themeColorTextTertiary)
            .margin({ bottom: 6 })
        }

        // 底部确认行：本地是覆盖层，必须显式确认（上游点候选卡即执行换源）。
        Row() {
          Text('取消').fontSize(LABEL_LARGE).fontColor(this.themeColorTextTertiary)
            .padding({ left: 24, right: 24, top: 12, bottom: 12 })
            .onClick(() => this.onClose())
          Text('确认换源').fontSize(LABEL_LARGE).fontColor(this.themeColorOnPrimary)
            .backgroundColor(this.themeColorAccent).borderRadius(10)
            .padding({ left: 24, right: 24, top: 12, bottom: 12 })
            .onClick(() => this.confirm())
        }.width('100%').justifyContent(FlexAlign.SpaceEvenly).margin({ top: SPACE_8 })
      }
      .width('100%')
      .height('72%')
      // 上游 `sheetContainerColor = colorScheme.surfaceContainer`（`AppModalBottomSheet.kt:62-63`）。
      .backgroundColor(this.themeColorSurfaceContainer)
      .borderRadius({ topLeft: 20, topRight: 20 })
      .padding({ left: 20, right: 20, top: 20, bottom: 24 })
      .onClick((_e: ClickEvent) => { /* 阻止冒泡到遮罩 */ })
      .bindSheet(this.showMigrationOptions, this.MigrationOptionsPanel(), {
        backgroundColor: this.themeColorSurfaceElevated,
        height: SheetSize.FIT_CONTENT,
        dragBar: true,
        showClose: false,
        onDisappear: () => { this.showMigrationOptions = false; }
      })
      .bindSheet(this.showFilterSheet, this.ScopeFilterPanel(), {
        backgroundColor: this.themeColorSurfaceElevated,
        height: SheetSize.LARGE,
        dragBar: true,
        showClose: false,
        onDisappear: () => { this.showFilterSheet = false; }
      })
    }.width('100%').height('100%')
  }

  /** 进度条底槽色：上游 `LinearProgressIndicator` 的 `trackColor` 是 `surfaceContainerHighest`。 */
  private themeSurfaceVariantForProgress(): string {
    return this.themePureBlack ? '#33362E' : '#E2E3D8';
  }
}
