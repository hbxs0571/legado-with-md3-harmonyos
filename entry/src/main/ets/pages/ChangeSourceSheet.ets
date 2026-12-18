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
//
// r458：15 个业务 @State 与全部搜索/校验/设置/范围逻辑已收口到 ChangeSourceViewModel，
// 本页只保留同名镜像 @State（VM 整份回推）+ 纯 UI 派生与 @Builder，写操作一律走 dispatch。
import { Context } from '@kit.AbilityKit';
import { Book } from '../model/Book';
import {
  ChangeSourceCandidate, ChangeSourceMigrationOptions, defaultMigrationOptions
} from '../domain/usecase/ChangeSourceSearchUseCase';
import { ChangeSourceMigrationOptionsSheet } from '../components/booksource/ChangeSourceMigrationOptionsSheet';
import { SelectionItemCard, SmallPlainIconButton } from '../components/booksource/SelectionItemCard';
import { SearchBar } from '../components/booksource/SearchBar';
import { ScopeSelectSheet, ScopeSelection, ScopeSourceChoice } from '../components/booksource/ScopeSelectSheet';
import { AppGlyph } from '../components/AppGlyph';
import { UiMenuItem, UiMenuPanel } from '../components/UiMenu';
import {
  ChangeSourceSettings, DEFAULT_CHANGE_SOURCE_SETTINGS, copyChangeSourceSettings
} from '../data/repository/ChangeSourceSettingsRepository';
import {
  scopeGroupNames, scopeIsAll, scopeIsSource, scopeSourceUrls
} from '../bookSource/SearchScopeCodec';
import { withAlphaHex } from '../data/model/ColorLerp';
import { SPACE_12, SPACE_4, SPACE_8 } from '../components/UiTokens';
import {
  BODY_SMALL, LABEL_LARGE, LABEL_MEDIUM, LABEL_SMALL, TITLE_LARGE, TITLE_MEDIUM
} from '../components/typography/TypographyTokens';
import { Strings } from '../lib/Strings';
import {
  ChangeSourceViewModel, ChangeSourceSnapshot, ChangeSourceHost, ChangeSourceIntentKind,
  makeChangeSourceIntent
} from '../viewmodel/ChangeSourceViewModel';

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

  // ── VM 权威状态的镜像 @State（整份回推，UI 只读、不写 getter，避开 E-060）──
  @State candidates: ChangeSourceCandidate[] = [];
  @State visibleCandidates: ChangeSourceCandidate[] = [];
  @State selectedUrl: string = '';
  @State searching: boolean = true;
  @State options: ChangeSourceMigrationOptions = defaultMigrationOptions();
  @State resultMessage: string = '';
  @State showMigrationOptions: boolean = false;
  @State showFilterSheet: boolean = false;
  @State searchKey: string = '';
  @State progressCompleted: number = 0;
  @State progressTotal: number = 0;
  @State settings: ChangeSourceSettings = copyChangeSourceSettings(DEFAULT_CHANGE_SOURCE_SETTINGS);
  @State showOptionsMenu: boolean = false;
  @State openItemMenuUrl: string = '';
  @State enabledGroups: string[] = [];
  @State enabledSources: ScopeSourceChoice[] = [];
  /** 筛选按钮上显示的当前范围文案（VM 派生字段，页面直接渲染）。 */
  @State scopeLabel: string = Strings.get('all_source');

  private vm: ChangeSourceViewModel = new ChangeSourceViewModel();

  aboutToAppear(): void {
    const host: ChangeSourceHost = {
      getContext: (): Context | undefined => this.getUIContext().getHostContext(),
      onConfirm: (candidate: ChangeSourceCandidate, options: ChangeSourceMigrationOptions): Promise<void> =>
        this.onConfirm(candidate, options),
      onClose: (): void => { this.onClose(); },
      onOpenSourceManage: (): void => { this.onOpenSourceManage(); }
    };
    this.vm.bindHost(host);
    this.vm.bindStateSink((state: ChangeSourceSnapshot): void => {
      this.applySnapshot(state);
    });
    if (this.book !== null) { this.vm.attach(this.book); }
  }

  aboutToDisappear(): void {
    this.vm.dispose();
  }

  /** VM 整份回推 → 本页镜像 @State（对齐 r457 applySnapshot）。 */
  private applySnapshot(state: ChangeSourceSnapshot): void {
    this.candidates = state.candidates;
    this.visibleCandidates = state.visibleCandidates;
    this.selectedUrl = state.selectedUrl;
    this.searching = state.searching;
    this.options = state.options;
    this.resultMessage = state.resultMessage;
    this.showMigrationOptions = state.showMigrationOptions;
    this.showFilterSheet = state.showFilterSheet;
    this.searchKey = state.searchKey;
    this.progressCompleted = state.progressCompleted;
    this.progressTotal = state.progressTotal;
    this.settings = state.settings;
    this.showOptionsMenu = state.showOptionsMenu;
    this.openItemMenuUrl = state.openItemMenuUrl;
    this.enabledGroups = state.enabledGroups;
    this.enabledSources = state.enabledSources;
    this.scopeLabel = state.scopeLabel;
  }

  private dispatch(kind: ChangeSourceIntentKind, value: string = '', enabled: boolean = false,
    item?: ChangeSourceCandidate, selection?: ScopeSelection,
    options?: ChangeSourceMigrationOptions): void {
    this.vm.dispatch(makeChangeSourceIntent(kind, value, enabled, item, selection, options));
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

  /** MoreVert 菜单面板，挂右上按钮的 bindPopup。 */
  @Builder
  OptionsMenuPopup() {
    UiMenuPanel({
      items: this.optionsMenuItems(),
      panelWidth: 200,
      onSelect: (key: string) => this.dispatch(ChangeSourceIntentKind.OptionSelect, key)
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
      onSelect: () => { this.dispatch(ChangeSourceIntentKind.ToggleBookScore, '', false, item); }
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
          this.dispatch(ChangeSourceIntentKind.ToggleItemMenu, item.sourceUrl);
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
          this.dispatch(ChangeSourceIntentKind.CloseItemMenu);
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
        if (item.verified) { this.dispatch(ChangeSourceIntentKind.SetSelectedUrl, item.sourceUrl); }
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
      onSelect: (key: string) => { this.dispatch(ChangeSourceIntentKind.ItemMenuSelect, key, false, item); }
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
      onDismissRequest: () => { this.dispatch(ChangeSourceIntentKind.SetMigrationSheet, '', false); },
      onConfirm: (options: ChangeSourceMigrationOptions) => {
        this.dispatch(ChangeSourceIntentKind.ConfirmMigrationOptions, '', false, undefined, undefined, options);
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
        this.dispatch(ChangeSourceIntentKind.CloseFilterSheet);
        this.onOpenSourceManage();
      },
      onApplyScope: (selection: ScopeSelection) => {
        this.dispatch(ChangeSourceIntentKind.ApplyScope, '', false, undefined, selection);
      },
      onDismissRequest: () => { this.dispatch(ChangeSourceIntentKind.CloseFilterSheet); }
    })
  }

  /**
   * 两个面板共用一个 bindSheet 的分发体。
   * ArkUI 同一组件挂多个 bindSheet 只有最后一个生效（见 docs/CURRENT.md 的既有坑），
   * 迁移选项与范围筛选必须合并到单个 bindSheet，按当前状态分发内容。
   */
  @Builder
  SheetContent() {
    if (this.showMigrationOptions) {
      this.MigrationOptionsPanel()
    } else if (this.showFilterSheet) {
      this.ScopeFilterPanel()
    }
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
            .onClick(() => { this.dispatch(ChangeSourceIntentKind.ToggleOptionsMenu); })
            .bindPopup(this.showOptionsMenu, {
              builder: this.OptionsMenuPopup,
              placement: Placement.BottomLeft,
              popupColor: '#00000000',
              enableArrow: false,
              autoCancel: true,
              width: 200,
              onStateChange: (event: PopupStateChangeParam) => {
                this.dispatch(ChangeSourceIntentKind.SetOptionsMenu, '', event.isVisible);
              }
            })
            // 齿轮：迁移选项（上游 `startAction` 第二个按钮）。
            Row() {
              AppGlyph({ name: 'settings', glyphSize: 20, tint: this.themeColorTextSecondary })
            }
            .width(40).height(40).justifyContent(FlexAlign.Center).borderRadius(20)
            .accessibilityText('换源选项')
            .onClick(() => { this.dispatch(ChangeSourceIntentKind.SetMigrationSheet, '', true); })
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
            .onClick(() => this.dispatch(ChangeSourceIntentKind.ToggleSearch))
            // 筛选：范围选择（上游 `endAction` 第二个按钮）。
            Row() {
              AppGlyph({ name: 'profileFilterAlt', glyphSize: 20, tint: this.themeColorTextSecondary })
            }
            .width(40).height(40).justifyContent(FlexAlign.Center).borderRadius(20)
            .accessibilityText('筛选书源范围')
            .onClick(() => this.dispatch(ChangeSourceIntentKind.OpenFilterSheet))
          }
        }.width('100%').padding({ bottom: SPACE_12 })

        // 候选过滤框（上游 `AppTextField(label = screen)`，`ChangeSourceSheet.kt:300-336`）。
        SearchBar({
          query: this.searchKey,
          placeholder: '搜索源名称或最新章节',
          showClear: this.searchKey.length > 0,
          barColor: this.themeColorSurface,
          onQueryChange: (value: string) => { this.dispatch(ChangeSourceIntentKind.UpdateSearchKey, value); },
          onSearch: (value: string) => { this.dispatch(ChangeSourceIntentKind.UpdateSearchKey, value); },
          onClear: () => { this.dispatch(ChangeSourceIntentKind.UpdateSearchKey, ''); }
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
          Text(`范围：${this.scopeLabel}`)
            .fontSize(LABEL_SMALL)
            .fontColor(this.themeColorTextTertiary)
            .width('100%')
            .margin({ top: SPACE_8 })
        }

        // 候选列表 / 空态（上游 `if (items.isEmpty()) EmptyMessage(search_empty) else LazyColumn`）。
        if (this.visibleCandidates.length > 0) {
          Scroll() {
            Column() {
              ForEach(this.visibleCandidates, (item: ChangeSourceCandidate) => {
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

        if (this.resultMessage.length > 0 && !this.searching && this.visibleCandidates.length > 0) {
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
            .onClick(() => this.dispatch(ChangeSourceIntentKind.Confirm))
        }.width('100%').justifyContent(FlexAlign.SpaceEvenly).margin({ top: SPACE_8 })
      }
      .width('100%')
      .height('72%')
      // 上游 `sheetContainerColor = colorScheme.surfaceContainer`（`AppModalBottomSheet.kt:62-63`）。
      .backgroundColor(this.themeColorSurfaceContainer)
      .borderRadius({ topLeft: 20, topRight: 20 })
      .padding({ left: 20, right: 20, top: 20, bottom: 24 })
      .onClick((_e: ClickEvent) => { /* 阻止冒泡到遮罩 */ })
      .bindSheet(this.showMigrationOptions || this.showFilterSheet, this.SheetContent(), {
        backgroundColor: this.themeColorSurfaceElevated,
        height: this.showFilterSheet ? SheetSize.LARGE : SheetSize.FIT_CONTENT,
        dragBar: true,
        showClose: false,
        onDisappear: () => { this.dispatch(ChangeSourceIntentKind.CloseAllSheet); }
      })
    }.width('100%').height('100%')
  }

  /** 进度条底槽色：上游 `LinearProgressIndicator` 的 `trackColor` 是 `surfaceContainerHighest`。 */
  private themeSurfaceVariantForProgress(): string {
    return this.themePureBlack ? '#33362E' : '#E2E3D8';
  }
}
