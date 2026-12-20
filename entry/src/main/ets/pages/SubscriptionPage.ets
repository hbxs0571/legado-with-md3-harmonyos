/**
 * RSS 订阅页（主壳第三个 tab），逐项对齐上游 `ui/main/rss/RssScreen.kt`（406 行）：
 * - 状态与动作全部经 `RssViewModel` / `RssContract`（对应上游 `koinViewModel()` +
 *   `RssIntent` / `RssEffect`），本页只做渲染与 effect 分发，不再直连仓储；
 * - 顶栏 `ListScaffold`：标题 rss、副标题 group（空为 all）、搜索、溢出菜单（源管理 /
 *   全部 / 各分组），对应上游 `RssScreen.kt:163-198`；
 * - 网格 `GridCells.Adaptive(minSize = 72.dp)` + spacedBy 12dp，首项跨整行放
 *   规则订阅 / 收藏两卡（GlassCard 不传 cornerRadius），对应 `:199-271`；
 * - 格子 `RssSourceGridItem`：SourceIcon 48dp + 名称（labelMedium / 2 行省略），
 *   单击 OpenSource，长按出 RoundDropdownMenu（置顶 / 编辑 / 登录 / 禁用 / 删除），
 *   删除走 AppAlertDialog 确认，对应 `:273-299`、`:304-406`。
 *
 * 本地与上游的形态差异（均为能力差异，非近似实现）：
 * - 上游 `LazyVerticalGrid` 的 `GridCells.Adaptive` 由宽度自动算列数，本地 `Grid`
 *   需显式 `columnsTemplate`，用 onAreaChange 按 84vp/列反推，行为等价；
 * - 上游 `RoundDropdownMenu` 的每项带 `MenuItemIcon`（矢量图标），本地上下文菜单
 *   用 `AppGlyph` 自绘图标行（MenuItem 的 startIcon 只吃资源 id，吃不了自绘 glyph）；
 * - 上游 SourceIcon 的 sourceOrigin 拦截链（带书源 headers 加载图标）本地无对应 SDK
 *   能力，见 components/SourceIcon.ets 文件头说明。
 */
import { UiMenuItem, UiMenuPanel } from '../components/UiMenu';
import curves from '@ohos.curves';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { AppGlyph, AppGlyphName } from '../components/AppGlyph';
import { SourceIcon } from '../components/SourceIcon';
import { AppTopBar, TopBarButton } from '../components/TopBar';
import { cardRadiusOf } from '../data/model/ThemeCardStyle';
import { BODY_SMALL, LABEL_LARGE, LABEL_MEDIUM, LABEL_MEDIUM_EMPHASIZED, TITLE_MEDIUM, TITLE_SMALL } from '../components/typography/TypographyTokens';
import { RssSource } from '../model/RssSource';
import { appContainer } from '../di/AppContainer';
import { Strings } from '../lib/Strings';
import {
  RssEffect,
  RssIntent,
  RssUiState,
  emptyRssUiState,
  rssIntentDeleteSource,
  rssIntentDisableSource,
  rssIntentEditSource,
  rssIntentLogin,
  rssIntentOpenFavorites,
  rssIntentOpenRuleSub,
  rssIntentOpenSource,
  rssIntentOpenSourceManage,
  rssIntentSearch,
  rssIntentSetGroup,
  rssIntentToggleSearch,
  rssIntentTopSource
} from '../domain/contract/RssContract';
import { RssUiStateModel, RssViewModel } from '../viewmodel/RssViewModel';

/** 卡片式菜单的统一宽度，与书架页、详情页同口径。 */
const SUBSCRIPTION_MENU_WIDTH: number = 260;
/** 列表底部留白，对齐上游 `adaptiveContentPadding(bottom = 120.dp)`。 */
const SUBSCRIPTION_LIST_BOTTOM: number = 120;

@Component
export struct SubscriptionPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorError') themeColorError: string = '#BA1A1A';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @StorageProp('themeItemBackground') themeItemBackground: string = '';
  /** 形状两键：规则/收藏两个入口卡跟随「覆盖卡片圆角」（上游 RssScreen.kt:216/243 的 GlassCard 不传 cornerRadius）。 */
  @StorageProp('themeCardOverride') themeCardOverride: boolean = false;
  @StorageProp('themeCardRadius') themeCardRadius: number = 16;

  /** 上游 `RssRouteScreen` 的 8 个回调 + ShowMessage 的兜底通道。 */
  onUnavailableAction: (message: string) => void = (_message: string) => {};
  onOpenRules: () => void = () => {};
  onOpenFavorites: () => void = () => {};
  onOpenSourceManage: () => void = () => {};
  /** 上游 `onOpenSort(sourceUrl, sortUrl, key)`，两可空参数本地用空串表示 null。 */
  onOpenSort: (sourceUrl: string, sortUrl: string, key: string) => void =
    (_sourceUrl: string, _sortUrl: string, _key: string) => {};
  /** 上游 `onOpenRead(title, origin, link, openUrl, startPage)`。 */
  onOpenRead: (title: string, origin: string, link: string, openUrl: string, startPage: boolean) => void =
    (_title: string, _origin: string, _link: string, _openUrl: string, _startPage: boolean) => {};
  /** 上游 `context.openUrl(effect.url)`。 */
  onOpenExternalUrl: (url: string) => void = (_url: string) => {};
  /** 上游 `onOpenSourceEdit(sourceUrl)`。 */
  onOpenSourceEdit: (sourceUrl: string) => void = (_sourceUrl: string) => {};
  /** 上游 `onOpenLogin(sourceUrl)`。 */
  onOpenLogin: (sourceUrl: string) => void = (_sourceUrl: string) => {};

  @State private uiState: RssUiStateModel = new RssUiStateModel(emptyRssUiState());
  @State private collapsedHeader: boolean = false;
  @State private moreMenuVisible: boolean = false;
  @State private showSearch: boolean = false;
  @State private searchQuery: string = '';
  @State private gridColumnCount: number = 5;
  /** 上游 `sourceToDeleteUrl`：删除确认弹窗当前指向的源。 */
  @State private sourceToDelete: RssSource | undefined = undefined;

  private model: RssViewModel | undefined = undefined;
  private subscriptionScroller: Scroller = new Scroller();
  @State private touchStartY: number = 0;

  aboutToAppear(): void {
    this.bindModel();
  }

  aboutToDisappear(): void {
    if (this.model !== undefined) {
      this.model.dispose();
      this.model = undefined;
    }
  }

  /** 从订阅源管理页返回时重新取数（对应上游 `WhileSubscribed` 的重新订阅）。 */
  onPageShow(): void {
    if (this.model !== undefined) {
      this.model.refresh();
    }
  }

  /** 对应上游 `koinViewModel()`：容器在页面创建时建立，状态与效果各自接到界面。 */
  private bindModel(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const model = new RssViewModel();
    this.model = model;
    model.bindStateSink((state: RssUiState): void => {
      this.uiState = new RssUiStateModel(state);
    });
    model.bindEffectSink((effect: RssEffect): void => {
      this.onRssEffect(effect);
    });
    model.initialize(context, appContainer().rssSource);
  }

  /** 上游 `RssRouteScreen.kt:101-144` 的 9 种 effect 分发。 */
  private onRssEffect(effect: RssEffect): void {
    switch (effect.kind) {
      case 'ShowMessage':
        this.onUnavailableAction(effect.message);
        break;
      case 'OpenSort':
        this.onOpenSort(effect.sourceUrl, effect.sortUrl, effect.key);
        break;
      case 'OpenRead':
        this.onOpenRead(effect.title, effect.origin, effect.link, effect.openUrl, effect.startPage);
        break;
      case 'OpenExternalUrl':
        this.onOpenExternalUrl(effect.url);
        break;
      case 'OpenSourceEdit':
        this.onOpenSourceEdit(effect.sourceUrl);
        break;
      case 'Login':
        this.onOpenLogin(effect.sourceUrl);
        break;
      case 'OpenRuleSub':
        this.onOpenRules();
        break;
      case 'OpenFavorites':
        this.onOpenFavorites();
        break;
      case 'OpenSourceManage':
        this.onOpenSourceManage();
        break;
      default:
        break;
    }
  }

  private dispatch(intent: RssIntent): void {
    if (this.model !== undefined) {
      this.model.onIntent(intent);
    }
  }

  /**
   * 副标题，对齐上游 `state.group.ifEmpty { stringResource(R.string.all) }`。
   * `Strings.get('all')` 是上游 `R.string.all`。
   */
  private subtitleOf(): string {
    return this.uiState.group.length > 0 ? this.uiState.group : Strings.get('all');
  }

  /**
   * 显示名，对齐上游 `RssSourceGridItem` 的 `source.sourceName`（`:398`）。
   * 上游实体 sourceName 默认空串，空时用地址兜底属于空状态文案。
   */
  private displayNameOf(source: RssSource): string {
    return source.sourceName.length > 0 ? source.sourceName : source.sourceUrl;
  }

  /** 溢出菜单：源管理 / 全部 / 各分组，对应上游 `RssScreen.kt:171-195`。 */
  private moreMenuItems(): UiMenuItem[] {
    const items: UiMenuItem[] = [
      { key: 'source_manage', title: Strings.get('rss_feed_management'), divider: true },
      { key: 'all', title: Strings.get('all'), selected: this.uiState.group.length === 0 }
    ];
    this.uiState.groups.forEach((group: string) => {
      items.push({ key: `group:${group}`, title: group, selected: this.uiState.group === group });
    });
    return items;
  }

  @Builder
  private MoreMenu() {
    UiMenuPanel({
      items: this.moreMenuItems(),
      panelWidth: SUBSCRIPTION_MENU_WIDTH,
      onSelect: (key: string): void => {
        this.moreMenuVisible = false;
        if (key === 'source_manage') {
          this.dispatch(rssIntentOpenSourceManage());
        } else if (key === 'all') {
          this.dispatch(rssIntentSetGroup(''));
        } else if (key.startsWith('group:')) {
          this.dispatch(rssIntentSetGroup(key.substring('group:'.length)));
        }
      }
    })
  }

  private getGridColumnsTemplate(): string {
    let columns = '';
    for (let index = 0; index < this.gridColumnCount; index++) {
      columns += index === 0 ? '1fr' : ' 1fr';
    }
    return columns;
  }

  private setCollapsedHeader(collapsed: boolean): void {
    if (this.collapsedHeader === collapsed) { return; }
    // 顶部折叠是位移，用弹簧收尾更自然；弹簧不吃 duration，删掉（写了也不生效）。
    this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
      this.collapsedHeader = collapsed;
    });
  }

  /** 顶栏动作区照现有代码逐个映射：搜索、更多菜单。 */
  @Builder
  private subscriptionTopActions() {
    // 上游 RSS 页（`ui/main/rss/RssScreen.kt:166`）走 `ListScaffold` → `DynamicTopAppBar`，
    // 顶栏动作文案在 `ui/widget/components/topbar/DynamicTopAppBar.kt`：搜索取
    // `R.string.search`（`:99-102`）、溢出菜单取 `R.string.more_menu`（`:110-113`）。
    TopBarButton({
      icon: 'search',
      showDivider: false,
      accessibilityLabel: Strings.get('search'),
      onSelect: () => {
        const next = !this.showSearch;
        this.showSearch = next;
        this.dispatch(rssIntentToggleSearch(next));
        if (!next) {
          this.searchQuery = '';
          this.dispatch(rssIntentSearch(''));
        }
      }
    })
    TopBarButton({ icon: 'more', menuMode: true, accessibilityLabel: Strings.get('more_menu') })
      .onClick(() => { this.moreMenuVisible = !this.moreMenuVisible; })
      .bindPopup(this.moreMenuVisible, {
        builder: this.MoreMenu,
        placement: Placement.BottomRight,
        popupColor: '#00000000',
        enableArrow: false,
        autoCancel: true,
        width: SUBSCRIPTION_MENU_WIDTH,
        onStateChange: (event: PopupStateChangeParam) => { this.moreMenuVisible = event.isVisible; }
      })
  }

  /** 长按菜单的一行，图标用 AppGlyph 自绘（对应上游 `MenuItemIcon`）。 */
  @Builder
  private sourceMenuRow(icon: AppGlyphName, label: string, tint: string, action: () => void) {
    Row() {
      AppGlyph({ name: icon, glyphSize: 18, tint: tint })
      Text(label).fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary).margin({ left: 14 })
    }.width('100%').height(48).padding({ left: 14, right: 14 })
      .onClick(() => { action(); })
  }

  /**
   * 格子长按菜单，对齐上游 `RssSourceGridItem` 的 `RoundDropdownMenu`（`:341-394`）：
   * 标题分隔 + 置顶 / 编辑 / 登录（仅 loginUrl 非空）/ 禁用 / 删除（error 色）。
   */
  @Builder
  private sourceMenu(source: RssSource) {
    Column() {
      Text(this.displayNameOf(source))
        .fontSize(BODY_SMALL).fontColor(this.themeColorTextTertiary)
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%').padding({ left: 14, right: 14, top: 10, bottom: 10 })
      this.sourceMenuRow('verticalAlignTop', Strings.get('to_top'), this.themeColorTextSecondary,
        () => this.dispatch(rssIntentTopSource(source)))
      this.sourceMenuRow('edit', Strings.get('edit'), this.themeColorTextSecondary,
        () => this.dispatch(rssIntentEditSource(source)))
      if (source.loginUrl !== undefined && source.loginUrl !== null && source.loginUrl.length > 0) {
        this.sourceMenuRow('login', Strings.get('login'), this.themeColorTextSecondary,
          () => this.dispatch(rssIntentLogin(source)))
      }
      this.sourceMenuRow('profileClose', Strings.get('disable_source'), this.themeColorTextSecondary,
        () => this.dispatch(rssIntentDisableSource(source)))
      this.sourceMenuRow('delete', Strings.get('delete'), this.themeColorError,
        () => { this.sourceToDelete = source; })
    }
    .width(200).padding({ bottom: 6 })
    .backgroundColor(this.themeColorSurfaceElevated).borderRadius(20)
  }

  /** 上游 `RssSourceGridItem`（`:304-406`）：单击 OpenSource，长按出菜单。 */
  @Builder
  private sourceGridItem(source: RssSource) {
    Column() {
      Stack({ alignContent: Alignment.Center }) {
        SourceIcon({ path: source.sourceIcon, sourceOrigin: source.sourceUrl, iconSize: 48 })
      }.width(48).height(48)
      Text(this.displayNameOf(source))
        .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextSecondary)
        .textAlign(TextAlign.Center).maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis }).height(36).margin({ top: 8 })
    }.width('100%').padding(8)
      .borderRadius(16)
      .accessibilityText(this.displayNameOf(source))
      // 长按菜单与单击必须挂同一个节点：只挂图标时长按名称区会漏掉菜单并误触发单击
      // （BookInfoPage.ets:2304 的同款踩坑）。
      .onClick(() => this.dispatch(rssIntentOpenSource(source)))
      .bindContextMenu(this.sourceMenu(source), ResponseType.LongPress,
        { placement: Placement.BottomLeft })
  }

  build() {
    // 根容器用 Stack：主内容与删除确认弹窗叠层，保证 build 只有一个根节点。
    Stack() {
    Column() {
      AppTopBar({
        title: Strings.get('rss'),
        subtitle: this.subtitleOf(),
        collapsed: this.collapsedHeader,
        actions: () => { this.subscriptionTopActions() }
      })

      if (this.showSearch) {
        Row() {
          AppGlyph({ name: 'search', glyphSize: 17 }).margin({ right: 9 })
          TextInput({ placeholder: Strings.get('search_rss_source'), text: this.searchQuery })
            .fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextSecondary).placeholderColor(this.themeColorTextTertiary)
            .backgroundColor(Color.Transparent).layoutWeight(1)
            .onChange((value: string) => {
              this.searchQuery = value;
              this.dispatch(rssIntentSearch(value));
            })
        }.width('100%').padding({ left: 14, right: 14, top: 10, bottom: 10 })
          .margin({ left: 16, right: 16, bottom: 10 }).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)).borderRadius(22).backgroundImage(this.themeItemBackground.length > 0 ? `file://${this.themeItemBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
      }

      Scroll(this.subscriptionScroller) {
        Column() {
          // 首项跨整行：规则订阅 / 收藏两卡，对应上游 `RssScreen.kt:209-271`。
          Row() {
            Row() {
              AppGlyph({ name: 'ruleSubscription', glyphSize: 18, tint: '#C5C7D0' })
              Text(Strings.get('rule_subscription'))
                .fontSize(LABEL_MEDIUM_EMPHASIZED).fontWeight(FontWeight.Medium)
                .fontColor(this.themeColorTextSecondary).margin({ left: 12 })
            }.layoutWeight(1).justifyContent(FlexAlign.Center).padding(12)
              .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)).borderRadius(cardRadiusOf(this.themeCardOverride, this.themeCardRadius, 13)).backgroundImage(this.themeItemBackground.length > 0 ? `file://${this.themeItemBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
              .accessibilityText(Strings.get('rule_subscription'))
              .onClick(() => this.dispatch(rssIntentOpenRuleSub()))
            Row() {
              AppGlyph({ name: 'favoriteStar', glyphSize: 18, tint: '#C5C7D0' })
              Text(Strings.get('favorite'))
                .fontSize(LABEL_MEDIUM_EMPHASIZED).fontWeight(FontWeight.Medium)
                .fontColor(this.themeColorTextSecondary).margin({ left: 12 })
            }.layoutWeight(1).justifyContent(FlexAlign.Center).padding(12)
              .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)).borderRadius(cardRadiusOf(this.themeCardOverride, this.themeCardRadius, 13)).margin({ left: 12 }).backgroundImage(this.themeItemBackground.length > 0 ? `file://${this.themeItemBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
              .accessibilityText(Strings.get('favorite'))
              .onClick(() => this.dispatch(rssIntentOpenFavorites()))
          }.width('100%').padding({ left: 16, right: 16, top: this.collapsedHeader ? 16 : 1, bottom: 14 })

          if (this.uiState.items.length > 0) {
            Grid() {
              ForEach(this.uiState.items, (item: RssSource) => {
                GridItem() {
                  this.sourceGridItem(item)
                }
              }, (item: RssSource) => `subscription-${item.sourceUrl}`)
            }.edgeEffect(EdgeEffect.None).columnsTemplate(this.getGridColumnsTemplate()).columnsGap(12).rowsGap(12)
              .width('100%').height(Math.ceil(this.uiState.items.length / this.gridColumnCount) * 112)
              .scrollBar(BarState.Off)
          } else if (this.showSearch && this.searchQuery.trim().length > 0) {
            // 上游 `EmptyMessage`：搜索无结果时的空态。
            Column() {
              AppGlyph({ name: 'search', glyphSize: 32, tint: this.themeColorAccent }).margin({ bottom: 14 })
              Text('没有匹配的订阅源').fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextSecondary)
              Text('调整搜索内容后重试').fontSize(TITLE_SMALL).fontColor('#858792').margin({ top: 8 })
            }.width('100%').height(240).justifyContent(FlexAlign.Center)
          }
        }.width('100%').padding({ bottom: SUBSCRIPTION_LIST_BOTTOM }).constraintSize({ minHeight: '100%' })
          .alignItems(HorizontalAlign.Start).justifyContent(FlexAlign.Start)
          .onAreaChange((_oldArea: Area, newArea: Area) => {
            const width = parseFloat(String(newArea.width));
            if (Number.isFinite(width)) {
              const availableWidth = width - 32;
              const nextCount = Math.max(1, Math.floor((availableWidth + 12) / 84));
              if (this.gridColumnCount !== nextCount) { this.gridColumnCount = nextCount; }
            }
          })
      }.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false }).layoutWeight(1).scrollBar(BarState.Off).onScroll(() => {
        const scrollOffset = this.subscriptionScroller.currentOffset().yOffset;
        if (scrollOffset > 20 && !this.collapsedHeader) {
          this.setCollapsedHeader(true);
        } else if (scrollOffset < -20 && this.collapsedHeader) {
          this.setCollapsedHeader(false);
        }
      })
    }.width('100%').height('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
      .onTouch((event: TouchEvent) => {
        if (event.type === TouchType.Down && event.touches.length > 0) {
          this.touchStartY = event.touches[0].screenY;
        } else if (event.type === TouchType.Up && event.changedTouches.length > 0 && this.uiState.items.length === 0) {
          const touchEndY = event.changedTouches[0].screenY;
          if (touchEndY < this.touchStartY - 40 && !this.collapsedHeader) { this.setCollapsedHeader(true); }
          if (touchEndY > this.touchStartY + 40 && this.collapsedHeader) { this.setCollapsedHeader(false); }
        }
      })

    // 上游删除确认 AppAlertDialog（`:288-299`）：title=draw / confirm=yes / dismiss=no。
    if (this.sourceToDelete !== undefined) {
      Column() {
        AppAlertDialog({
          title: Strings.get('draw'),
          text: this.displayNameOf(this.sourceToDelete as RssSource),
          confirmText: Strings.get('yes'),
          dismissText: Strings.get('no'),
          confirmEnabled: true,
          onConfirm: () => {
            const target = this.sourceToDelete as RssSource;
            this.sourceToDelete = undefined;
            this.dispatch(rssIntentDeleteSource(target));
          },
          onDismiss: () => { this.sourceToDelete = undefined; }
        })
      }.width('100%').height('100%').justifyContent(FlexAlign.Center)
    }
    }
  }
}
