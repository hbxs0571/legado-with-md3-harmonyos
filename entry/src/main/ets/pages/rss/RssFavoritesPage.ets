import { AppAlertDialog } from '../../components/AppAlertDialog';
import { AppGlyph } from '../../components/AppGlyph';
import { AppTopBar, TopBarBackButton, TopBarButton } from '../../components/TopBar';
import { SelectionItemCard, SmallPlainIconButton } from '../../components/booksource/SelectionItemCard';
import { DialogTextInput } from '../../components/DialogInputs';
import { UiMenuItem, UiMenuPanel } from '../../components/UiMenu';
import { DURATION_FADE } from '../../components/UiTokens';
import { BODY_SMALL, LABEL_LARGE, LABEL_MEDIUM, TITLE_SMALL } from '../../components/typography/TypographyTokens';
import { RssStar } from '../../model/RssStar';
import { appContainer } from '../../di/AppContainer';
import {
  RssFavoritesEffect,
  RssFavoritesIntent,
  RssFavoritesUiState,
  emptyRssFavoritesUiState,
  rssFavoriteItemId,
  rssFavoritesIntentAddSelectedToGroup,
  rssFavoritesIntentChangeGroup,
  rssFavoritesIntentClearSelection,
  rssFavoritesIntentDeleteAll,
  rssFavoritesIntentDeleteGroup,
  rssFavoritesIntentDeleteSelected,
  rssFavoritesIntentDeleteStar,
  rssFavoritesIntentInvertSelection,
  rssFavoritesIntentRemoveSelectedFromGroup,
  rssFavoritesIntentSearch,
  rssFavoritesIntentSelectAll,
  rssFavoritesIntentToggleSearch,
  rssFavoritesIntentToggleSelection,
  rssFavoritesIntentUpdateGroup
} from '../../domain/contract/RssFavoritesContract';
import { RssFavoritesUiStateModel, RssFavoritesViewModel } from '../../viewmodel/RssFavoritesViewModel';
import { Strings } from '../../lib/Strings';

/** 溢出菜单面板宽度，与订阅二级页同口径。 */
const FAVORITES_MENU_WIDTH: number = 260;
/** 列表底部留白，对齐上游 `adaptiveContentPadding(bottom = ... + 120.dp)`。 */
const FAVORITES_LIST_BOTTOM: number = 120;

/**
 * 收藏列表惰性数据源。
 *
 * 上游 RssFavoritesScreen.kt:208-216 用 LazyColumn + items(state.items)，屏幕外的收藏
 * 不组合。本地原来用 ForEach 全量构建，收藏一多进页就要给每条建节点。这里照
 * CatalogPage 的 CatalogChapterDataSource 范式实现 IDataSource：整批 setItems 时通知
 * onDataReloaded，让 LazyForEach 只重建进入视口的项。
 */
class RssStarDataSource implements IDataSource {
  private items: RssStar[] = [];
  private listeners: DataChangeListener[] = [];

  totalCount(): number {
    return this.items.length;
  }

  getData(index: number): RssStar {
    return this.items[index];
  }

  registerDataChangeListener(listener: DataChangeListener): void {
    if (this.listeners.indexOf(listener) < 0) {
      this.listeners.push(listener);
    }
  }

  unregisterDataChangeListener(listener: DataChangeListener): void {
    const position = this.listeners.indexOf(listener);
    if (position >= 0) {
      this.listeners.splice(position, 1);
    }
  }

  /** 整批换数据：状态回推时一次性替换，不逐项 diff。 */
  setItems(items: RssStar[]): void {
    this.items = items;
    this.listeners.forEach((listener: DataChangeListener) => listener.onDataReloaded());
  }
}

@Component
export struct RssFavoritesPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#DDE1F5';
  @StorageProp('themeColorOnSecondaryContainer') themeColorOnSecondaryContainer: string = '#1B1C22';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @StorageProp('themeItemBackground') themeItemBackground: string = '';
  @StorageProp('appTopInset') appTopInset: number = 0;
  @StorageProp('appBottomInset') appBottomInset: number = 0;

  /** 打开阅读页，对齐上游 `onOpenRead(title, origin, link, openUrl)`。 */
  onBack: () => void = () => {};
  onOpenRead: (title: string, origin: string, link: string, openUrl: string) => void =
    (_title: string, _origin: string, _link: string, _openUrl: string) => {};
  onToast: (message: string) => void = (_message: string) => {};

  @State private uiState: RssFavoritesUiStateModel = new RssFavoritesUiStateModel(emptyRssFavoritesUiState());
  @State private collapsedHeader: boolean = false;
  @State private showSearch: boolean = false;
  @State private searchQuery: string = '';
  @State private moreMenuVisible: boolean = false;
  @State private showBatchMenu: boolean = false;
  /**
   * 分组输入面板当前形态，对齐上游三个 `showXxxDialog` 状态：
   * `''` 关，`'add'` 添加分组，`'remove'` 移除分组，`'set'` 设置分组。
   *
   * 用一个状态而不是三个布尔 + 三个 `bindSheet`：同一节点上叠多个 `bindSheet`
   * 只有最后一个会生效（实测：添加/移除两个面板点了不出，只有设置分组能弹）。
   */
  @State private groupSheet: string = '';
  @State private editingStar: RssStar | undefined = undefined;
  @State private groupDraft: string = '';
  @State private showDeleteConfirm: boolean = false;

  private model: RssFavoritesViewModel | undefined = undefined;
  private listScroller: Scroller = new Scroller();
  private starDataSource: RssStarDataSource = new RssStarDataSource();

  aboutToAppear(): void {
    this.bindModel();
  }

  aboutToDisappear(): void {
    if (this.model !== undefined) {
      this.model.dispose();
      this.model = undefined;
    }
  }

  /** 对应上游 `koinViewModel()`：容器在页面创建时建立，状态与效果各自接到界面。 */
  private bindModel(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const model = new RssFavoritesViewModel();
    this.model = model;
    model.bindStateSink((state: RssFavoritesUiState): void => {
      this.uiState = new RssFavoritesUiStateModel(state);
      this.starDataSource.setItems(state.items);
    });
    model.bindEffectSink((effect: RssFavoritesEffect): void => {
      this.onFavoritesEffect(effect);
    });
    model.initialize(context, appContainer().rssStar);
  }

  /** 上游 `RssFavoritesEffect` 是空接口，这里只保留通道。 */
  private onFavoritesEffect(effect: RssFavoritesEffect): void {
    if (effect.kind.length === 0) {
      return;
    }
  }

  private dispatch(intent: RssFavoritesIntent): void {
    if (this.model !== undefined) {
      this.model.onIntent(intent);
    }
  }

  /** 选中态：上游 `inSelectionMode = selectedIds.isNotEmpty()`。 */
  private inSelectionMode(): boolean {
    return this.uiState.selectedIds.length > 0;
  }

  private isSelected(star: RssStar): boolean {
    return this.uiState.selectedIds.includes(rssFavoriteItemId(star));
  }

  /**
   * 副标题：上游 `if (group.isNotBlank()) "${group} · ${pubDate ?: ""}" else pubDate`。
   */
  private subtitleOf(star: RssStar): string {
    const pubDate: string = star.pubDate ?? '';
    if (star.group.length > 0) {
      return `${star.group} · ${pubDate}`;
    }
    return pubDate;
  }

  private currentGroupTitle(): string {
    return this.uiState.currentGroup.length === 0 ? '全部' : this.uiState.currentGroup;
  }

  private moreMenuItems(): UiMenuItem[] {
    const items: UiMenuItem[] = [{ key: '__all__', title: '全部' }];
    this.uiState.groups.forEach((group: string) => {
      items.push({ key: `group:${group}`, title: group });
    });
    items.push({ key: '__delete_group__', title: Strings.get('delete_select_group') });
    items.push({ key: '__delete_all__', title: '删除全部' });
    return items;
  }

  @Builder
  private MoreMenu() {
    UiMenuPanel({
      items: this.moreMenuItems(),
      panelWidth: FAVORITES_MENU_WIDTH,
      onSelect: (key: string): void => {
        this.moreMenuVisible = false;
        if (key === '__all__') {
          this.dispatch(rssFavoritesIntentChangeGroup(''));
        } else if (key === '__delete_group__') {
          this.dispatch(rssFavoritesIntentDeleteGroup(this.uiState.currentGroup));
        } else if (key === '__delete_all__') {
          this.dispatch(rssFavoritesIntentDeleteAll());
        } else if (key.startsWith('group:')) {
          this.dispatch(rssFavoritesIntentChangeGroup(key.substring('group:'.length)));
        }
      }
    })
  }

  @Builder
  private BatchMenu() {
    UiMenuPanel({
      items: [
        { key: 'add_group', title: Strings.get('add_group') },
        { key: 'remove_group', title: Strings.get('remove_group') }
      ],
      panelWidth: FAVORITES_MENU_WIDTH,
      onSelect: (key: string): void => {
        this.showBatchMenu = false;
        if (key === 'add_group') {
          this.groupDraft = '';
          this.groupSheet = 'add';
        } else if (key === 'remove_group') {
          this.groupDraft = '';
          this.groupSheet = 'remove';
        }
      }
    })
  }

  /** 顶栏导航：选择态换成关闭（上游 `DynamicTopAppBar.kt:84-93`）。 */
  @Builder
  private navSlot() {
    if (this.inSelectionMode()) {
      TopBarButton({
        icon: 'profileClose',
        showDivider: false,
        accessibilityLabel: Strings.get('cancel_select'),
        onSelect: () => this.dispatch(rssFavoritesIntentClearSelection())
      })
    } else {
      TopBarBackButton({ onSelect: () => this.onBack() })
    }
  }

  @Builder
  private topActions() {
    if (!this.inSelectionMode()) {
      TopBarButton({
        icon: 'search',
        showDivider: false,
        accessibilityLabel: '搜索',
        onSelect: () => {
          this.showSearch = !this.showSearch;
          this.dispatch(rssFavoritesIntentToggleSearch(this.showSearch));
          if (!this.showSearch) {
            this.searchQuery = '';
            this.dispatch(rssFavoritesIntentSearch(''));
          }
        }
      })
      TopBarButton({
        icon: 'more',
        showDivider: false,
        accessibilityLabel: Strings.get('more_menu'),
        onSelect: () => { this.moreMenuVisible = !this.moreMenuVisible; }
      })
    }
  }

  /** 行尾「打开」按钮，上游 `SmallPlainButton(Icons.AutoMirrored.Filled.OpenInNew)`。 */
  @Builder
  private openAction(star: RssStar) {
    SmallPlainIconButton({
      icon: 'arrowForward',
      iconSize: 20,
      label: Strings.get('open'),
      onSelect: () => {
        this.onOpenRead(star.title, star.origin, star.link, '');
      }
    })
  }

  /**
   * 行尾菜单项，上游 `dropdownContent`：设置分组 / 删除。
   *
   * 用 `bindMenu(MenuElement[])` 而不是自绘浮层：`SelectionItemCard` 的整行
   * `.onClick` 会抢掉内层点击手势，自绘菜单点不出来（同 `TopBar.ets:374` 的实测结论）。
   */
  private rowMenuElements(star: RssStar): MenuElement[] {
    return [
      {
        value: Strings.get('change_group'),
        action: (): void => {
          this.editingStar = star;
          this.groupDraft = star.group;
          this.groupSheet = 'set';
        }
      },
      {
        value: '删除',
        action: (): void => { this.dispatch(rssFavoritesIntentDeleteStar(star)); }
      }
    ];
  }

  /** 行尾「更多」按钮，上游 `SmallPlainButton(AppIcons.MoreVert)` + `RoundDropdownMenu`。 */
  @Builder
  private rowMoreAction(star: RssStar) {
    Stack() {
      AppGlyph({ name: 'more', glyphSize: 20, tint: this.themeColorTextTertiary })
    }
    .width(32).height(32).borderRadius(16)
    .accessibilityText(Strings.get('more'))
    .bindMenu(this.rowMenuElements(star))
  }

  @Builder
  private selectionBar() {
    Row({ space: 4 }) {
      Stack({ alignContent: Alignment.Center }) {
        AppGlyph({ name: 'selectAll', glyphSize: 20, tint: this.themeColorTextPrimary })
      }.width(48).height(48).borderRadius(24)
        .accessibilityText(Strings.get('select_all'))
        .onClick(() => this.dispatch(rssFavoritesIntentSelectAll()))
      Stack({ alignContent: Alignment.Center }) {
        AppGlyph({ name: 'profileRefresh', glyphSize: 20, tint: this.themeColorTextPrimary })
      }.width(48).height(48).borderRadius(24)
        .accessibilityText(Strings.get('revert_selection'))
        .onClick(() => this.dispatch(rssFavoritesIntentInvertSelection()))
      Row() {
        AppGlyph({ name: 'delete', glyphSize: 20, tint: this.themeColorOnSecondaryContainer })
      }.width(64).height(48).justifyContent(FlexAlign.Center)
        .backgroundColor(this.themeColorSecondaryContainer).borderRadius(24)
        .accessibilityText(Strings.get('delete'))
        .onClick(() => { this.showDeleteConfirm = true; })
      Stack({ alignContent: Alignment.Center }) {
        AppGlyph({ name: 'more', glyphSize: 20, tint: this.themeColorTextPrimary })
      }.width(48).height(48).borderRadius(24)
        .accessibilityText(Strings.get('more_menu'))
        .onClick(() => { this.showBatchMenu = true; })
    }.padding({ left: 8, right: 8, top: 8, bottom: 8 })
      .backgroundColor(this.themeColorSurfaceElevated).borderRadius(28)
      .margin({ bottom: 16 + this.appBottomInset })
  }

  /** 空态文案，对齐上游 `EmptyMessage(R.string.no_favorites_rss)`。 */
  @Builder
  private emptyState() {
    Column() {
      AppGlyph({ name: 'star', glyphSize: 40, tint: this.themeColorTextTertiary }).margin({ bottom: 12 })
      Text(Strings.get('no_favorites_rss')).fontSize(TITLE_SMALL).fontColor(this.themeColorTextTertiary)
    }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
  }

  /** 行尾两个按钮（上游 `trailingAction` + `dropdownContent` 在同一 `Row` 里）。 */
  @Builder
  private rowTrailing(star: RssStar) {
    Row({ space: 8 }) {
      this.openAction(star)
      this.rowMoreAction(star)
    }
  }

  @Builder
  private favoriteRow(star: RssStar) {
    SelectionItemCard({
      title: star.title,
      subtitle: this.subtitleOf(star),
      isSelected: this.isSelected(star),
      inSelectionMode: this.inSelectionMode(),
      hasTrailingAction: true,
      contentDescription: star.title,
      onToggleSelection: () => {
        // 上游 `SelectionItemCard(onClick = onToggleSelection)`：点整行一律切换选中，
        // 不区分是否已在选择态；「打开」只走行尾按钮（`SmallPlainButton(OpenInNew)`）。
        this.dispatch(rssFavoritesIntentToggleSelection(star));
      },
      trailingAction: () => { this.rowTrailing(star) }
    })
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Column() {
        AppTopBar({
          title: this.inSelectionMode()
            ? `已选择 ${this.uiState.selectedIds.length}/${this.uiState.items.length}`
            : Strings.get('favorite'),
          subtitle: this.inSelectionMode() ? '' : this.currentGroupTitle(),
          collapsed: this.collapsedHeader,
          hasNavigation: true,
          navigationIcon: () => { this.navSlot() },
          actions: () => { this.topActions() }
        })

        if (this.showSearch) {
          Row() {
            AppGlyph({ name: 'search', glyphSize: 16, tint: '#C5C7D0' }).margin({ right: 8 })
            TextInput({ placeholder: '搜索', text: this.searchQuery })
              .fontSize(TITLE_SMALL).fontColor(this.themeColorTextSecondary)
              .placeholderColor(this.themeColorTextTertiary)
              .backgroundColor(Color.Transparent).layoutWeight(1)
              .onChange((value: string) => {
                this.searchQuery = value;
                this.dispatch(rssFavoritesIntentSearch(value));
              })
          }.width('100%').padding({ left: 14, right: 14, top: 9, bottom: 9 })
            .margin({ left: 16, right: 16, bottom: 8 })
            .backgroundColor(this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)
            .borderRadius(22)
            .transition(TransitionEffect.OPACITY.animation({ duration: DURATION_FADE, curve: Curve.EaseInOut }))
        }

        Stack({ alignContent: Alignment.Bottom }) {
          if (this.uiState.items.length === 0) {
            this.emptyState()
          } else {
            List({ space: 8, scroller: this.listScroller }) {
              LazyForEach(this.starDataSource, (star: RssStar) => {
                ListItem() {
                  this.favoriteRow(star)
                }
              }, (star: RssStar) => `rss-fav-${star.origin}|${star.link}|${star.group}`)
            }
            .width('100%').height('100%')
            .padding({ left: 16, right: 16, bottom: FAVORITES_LIST_BOTTOM + this.appBottomInset })
            .scrollBar(BarState.Off)
          }

          if (this.inSelectionMode()) {
            this.selectionBar()
          }
        }.layoutWeight(1)
      }
      .width('100%').height('100%')
      .backgroundColor(this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary)

      if (this.moreMenuVisible) {
        Column() {
          Blank().layoutWeight(1).width('100%').accessibilityLevel('no').onClick(() => { this.moreMenuVisible = false; })
          Row() {
            Blank().layoutWeight(1)
            this.MoreMenu()
          }.width('100%').padding({ right: 12 })
        }.width('100%').height('100%')
      }

      if (this.showBatchMenu) {
        Column() {
          Blank().layoutWeight(1).width('100%').accessibilityLevel('no').onClick(() => { this.showBatchMenu = false; })
          Row() {
            this.BatchMenu()
            Blank().layoutWeight(1)
          }.width('100%').padding({ left: 12, bottom: 90 + this.appBottomInset })
        }.width('100%').height('100%')
      }
      if (this.showDeleteConfirm) {
        Column() {
          AppAlertDialog({
            title: '删除',
            text: Strings.get('sure_del'),
            confirmText: '确认',
            dismissText: '取消',
            onConfirm: () => {
              this.showDeleteConfirm = false;
              this.dispatch(rssFavoritesIntentDeleteSelected());
            },
            onDismiss: () => { this.showDeleteConfirm = false; }
          })
        }.width('100%').height('100%')
          .justifyContent(FlexAlign.Center)
      }
    }
    .width('100%').height('100%')
    .bindSheet(this.groupSheet.length > 0, this.groupInputSheet(), {
      height: SheetSize.FIT_CONTENT,
      dragBar: true,
      showClose: false,
      backgroundColor: this.themeColorSurfaceTertiary,
      onDisappear: () => { this.groupSheet = ''; this.editingStar = undefined; }
    })
  }

  /**
   * 分组输入面板。
   *
   * 上游用 `TextListInputDialog(title, hint, suggestions, onConfirm)`；本仓没有这个组件，
   * 用同一形态的 sheet + `DialogTextInput` + 已有分组名做快捷选项。
   */
  @Builder
  private groupInputSheet() {
    Column() {
      Row() {
        Text(this.groupSheetTitle())
          .fontSize(LABEL_LARGE).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
          .layoutWeight(1)
        Text('取消')
          .fontSize(LABEL_LARGE).fontColor(this.themeColorTextTertiary)
          .onClick(() => {
            this.groupSheet = '';
            this.editingStar = undefined;
          })
      }.width('100%').padding({ left: 18, right: 18, top: 12, bottom: 16 })

      Column() {
        DialogTextInput({
          initialText: this.groupDraft,
          placeholder: '分组名称',
          maxLines: 1,
          onValueChange: (value: string) => { this.groupDraft = value; }
        })
      }.padding({ left: 18, right: 18 })

      if (this.groupSheet !== 'remove' && this.uiState.groups.length > 0) {
        Row() {
          ForEach(this.uiState.groups, (group: string) => {
            Text(group)
              .fontSize(BODY_SMALL).fontColor(this.themeColorTextSecondary)
              .padding({ left: 12, right: 12, top: 6, bottom: 6 })
              .backgroundColor(this.themeColorSurfaceElevated).borderRadius(14)
              .margin({ right: 8, top: 10 })
              .onClick(() => { this.groupDraft = group; })
          }, (group: string) => `suggest-${group}`)
        }.width('100%').padding({ left: 18, right: 18 })
      }

      Button('确认')
        .fontSize(LABEL_LARGE).fontColor(this.themeColorSurfacePrimary)
        .backgroundColor(this.themeColorTextPrimary).borderRadius(22)
        .margin({ top: 18 })
        .onClick(() => {
          const value: string = this.groupDraft.trim();
          if (value.length === 0) {
            this.onToast('分组名称不能为空');
            return;
          }
          if (this.groupSheet === 'add') {
            this.dispatch(rssFavoritesIntentAddSelectedToGroup(value));
          } else if (this.groupSheet === 'remove') {
            this.dispatch(rssFavoritesIntentRemoveSelectedFromGroup(value));
          } else if (this.groupSheet === 'set' && this.editingStar !== undefined) {
            this.dispatch(rssFavoritesIntentUpdateGroup(this.editingStar, value));
          }
          this.groupSheet = '';
          this.editingStar = undefined;
        })
    }.width('100%').padding({ bottom: 24 })
  }

  /** 面板标题，对齐上游三个对话框的标题。 */
  private groupSheetTitle(): string {
    if (this.groupSheet === 'add') {
      return Strings.get('add_group');
    }
    if (this.groupSheet === 'remove') {
      return Strings.get('remove_group');
    }
    return Strings.get('change_group');
  }
}
