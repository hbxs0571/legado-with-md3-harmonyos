import { UiMenuItem, UiMenuPanel } from '../components/UiMenu';
import curves from '@ohos.curves';
import { AppGlyph } from '../components/AppGlyph';
import { AppTopBar, TopBarButton } from '../components/TopBar';
import { cardRadiusOf } from '../data/model/ThemeCardStyle';
import { BODY_SMALL, LABEL_LARGE, TITLE_MEDIUM, TITLE_SMALL } from '../components/typography/TypographyTokens';
import { RssSource } from '../model/RssSource';
import { RssSourceRepository } from '../data/repository/RssSourceRepository';
import { RssSourceRulesParser } from '../bookSource/RssSourceRules';
import { appContainer } from '../di/AppContainer';
import { Strings } from '../lib/Strings';

/** 卡片式菜单的统一宽度，与书架页、详情页同口径。 */
const SUBSCRIPTION_MENU_WIDTH: number = 260;

@Component
export struct SubscriptionPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @StorageProp('themeItemBackground') themeItemBackground: string = '';
  /** 形状两键：规则/收藏两个入口卡跟随「覆盖卡片圆角」（上游 RssScreen.kt:216/243 的 GlassCard 不传 cornerRadius）。 */
  @StorageProp('themeCardOverride') themeCardOverride: boolean = false;
  @StorageProp('themeCardRadius') themeCardRadius: number = 16;
  onUnavailableAction: (message: string) => void = (_message: string) => {};
  onOpenRules: () => void = () => {};
  onOpenFavorites: () => void = () => {};
  onOpenSourceManage: () => void = () => {};
  /** 打开某个订阅源的文章列表，对齐上游 `RssScreen.kt:255` 的 `onClick = OpenSource(source)`。 */
  onOpenArticles: (sourceUrl: string) => void = (_sourceUrl: string) => {};
  /**
   * 订阅源列表。上游 `RssScreen.kt:257` 直接用 `state.items: List<RssSource>`，
   * 本地原先留的是恒空的 `string[]` 占位，点格子只弹「订阅源数据尚未接入」。
   */
  @State rssSources: RssSource[] = [];
  private subscriptionScroller: Scroller = new Scroller();
  @State touchStartY: number = 0;
  @State collapsedHeader: boolean = false;
  @State moreMenuVisible: boolean = false;
  @State showSearch: boolean = false;
  @State searchQuery: string = '';
  @State gridColumnCount: number = 5;

  aboutToAppear(): void {
    this.loadRssSources();
  }

  onPageShow(): void {
    // 从订阅源管理页回来时可能新增/删除了源，重新读一次。
    this.loadRssSources();
  }

  private moreMenuItems(): UiMenuItem[] {
    return [
      { key: 'source_manage', title: Strings.get('rss_feed_management') },
      { key: 'all', title: '全部' }
    ];
  }

  @Builder
  private MoreMenu() {
    UiMenuPanel({
      items: this.moreMenuItems(),
      panelWidth: SUBSCRIPTION_MENU_WIDTH,
      onSelect: (key: string) => {
        this.moreMenuVisible = false;
        if (key === 'source_manage') {
          this.onOpenSourceManage();
        } else if (key === 'all') {
          this.onUnavailableAction('当前已显示全部订阅源');
        }
      }
    })
  }

  /** 订阅源的显示名：优先 sourceJson 里的 sourceName，缺失时退回源地址。 */
  private displayNameOf(source: RssSource): string {
    const rules = RssSourceRulesParser.fromSource(source);
    const name = rules.sourceName.trim();
    return name.length > 0 ? name : source.sourceUrl;
  }

  private getVisibleItems(): RssSource[] {
    const query = this.searchQuery.trim().toLocaleLowerCase();
    if (query.length === 0) { return this.rssSources; }
    return this.rssSources.filter((item: RssSource) => {
      const name = this.displayNameOf(item).toLocaleLowerCase();
      return name.includes(query) || item.sourceUrl.toLocaleLowerCase().includes(query);
    });
  }

  /** 加载订阅源，对齐上游 `RssViewModel` 初始化时读全表。 */
  private async loadRssSources(): Promise<void> {
    try {
      await appContainer().rssSource.load(this.getUIContext().getHostContext() as Context);
      this.rssSources = appContainer().rssSource.getAll();
    } catch (error) {
      this.onUnavailableAction(error instanceof Error ? error.message : String(error));
    }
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
  @Builder subscriptionTopActions() {
    // 上游 RSS 页（`ui/main/rss/RssScreen.kt:166`）走 `ListScaffold` → `DynamicTopAppBar`，
    // 顶栏动作文案在 `ui/widget/components/topbar/DynamicTopAppBar.kt`：搜索取
    // `R.string.search`（`:99-102`）、溢出菜单取 `R.string.more_menu`（`:110-113`）。
    TopBarButton({
      icon: 'search',
      showDivider: false,
      accessibilityLabel: '搜索',
      onSelect: () => {
        this.showSearch = !this.showSearch;
        if (!this.showSearch) { this.searchQuery = ''; }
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

  build() {
    Column() {
      AppTopBar({
        title: Strings.get('rss'),
        subtitle: '全部',
        collapsed: this.collapsedHeader,
        actions: () => { this.subscriptionTopActions() }
      })

      if (this.showSearch) {
        Row() {
          AppGlyph({ name: 'search', glyphSize: 17 }).margin({ right: 9 })
          TextInput({ placeholder: '搜索订阅源…', text: this.searchQuery })
            .fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextSecondary).placeholderColor(this.themeColorTextTertiary)
            .backgroundColor(Color.Transparent).layoutWeight(1)
            .onChange((value: string) => this.searchQuery = value)
        }.width('100%').padding({ left: 14, right: 14, top: 10, bottom: 10 })
          .margin({ left: 16, right: 16, bottom: 10 }).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)).borderRadius(22).backgroundImage(this.themeItemBackground.length > 0 ? `file://${this.themeItemBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
      }

      Scroll(this.subscriptionScroller) {
        Column() {
          Row() {
            Row() {
              AppGlyph({ name: 'ruleSubscription', glyphSize: 18, tint: '#C5C7D0' })
              Text('规则').fontSize(LABEL_LARGE).fontColor(this.themeColorTextSecondary).margin({ left: 10 })
            }.layoutWeight(1).justifyContent(FlexAlign.Center).padding(12)
              .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)).borderRadius(cardRadiusOf(this.themeCardOverride, this.themeCardRadius, 13)).backgroundImage(this.themeItemBackground.length > 0 ? `file://${this.themeItemBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
              .onClick(() => this.onOpenRules())
            Row() {
              AppGlyph({ name: 'favoriteStar', glyphSize: 18, tint: '#C5C7D0' })
              Text(Strings.get('favorite')).fontSize(LABEL_LARGE).fontColor(this.themeColorTextSecondary).margin({ left: 10 })
            }.layoutWeight(1).justifyContent(FlexAlign.Center).padding(12)
              .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)).borderRadius(cardRadiusOf(this.themeCardOverride, this.themeCardRadius, 13)).margin({ left: 10 }).backgroundImage(this.themeItemBackground.length > 0 ? `file://${this.themeItemBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
              .onClick(() => this.onOpenFavorites())
          }.width('100%').padding({ left: 16, right: 16, top: this.collapsedHeader ? 16 : 1, bottom: 14 })

          if (this.getVisibleItems().length > 0) {
            Grid() {
              ForEach(this.getVisibleItems(), (item: RssSource, index: number) => {
                GridItem() {
                  Column() {
                    Stack({ alignContent: Alignment.Center }) {
                      AppGlyph({ name: 'subscription', tint: this.themeColorAccent, glyphSize: 28 })
                    }.width(48).height(48).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)).borderRadius(14).backgroundImage(this.themeItemBackground.length > 0 ? `file://${this.themeItemBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
                    Text(this.displayNameOf(item)).fontSize(BODY_SMALL).fontColor('#C5C7D0').textAlign(TextAlign.Center)
                      .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).height(36).margin({ top: 8 })
                  }.width('100%').padding({ top: 8, bottom: 8 })
                    .onClick(() => this.onOpenArticles(item.sourceUrl))
                }
              }, (item: RssSource, index: number) => `subscription-cell-${index}-${item.sourceUrl}`)
            }.edgeEffect(EdgeEffect.None).columnsTemplate(this.getGridColumnsTemplate()).columnsGap(12).rowsGap(12)
              .width('100%').height(Math.ceil(this.getVisibleItems().length / this.gridColumnCount) * 112)
              .scrollBar(BarState.Off)
          } else if (this.showSearch && this.searchQuery.trim().length > 0) {
            Column() {
              AppGlyph({ name: 'search', glyphSize: 32, tint: this.themeColorAccent }).margin({ bottom: 14 })
              Text('没有匹配的订阅源').fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextSecondary)
              Text('调整搜索内容后重试').fontSize(TITLE_SMALL).fontColor('#858792').margin({ top: 8 })
            }.width('100%').height(240).justifyContent(FlexAlign.Center)
          }
        }.width('100%').padding({ bottom: 120 }).constraintSize({ minHeight: '100%' })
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
        } else if (event.type === TouchType.Up && event.changedTouches.length > 0 && this.rssSources.length === 0) {
          const touchEndY = event.changedTouches[0].screenY;
          if (touchEndY < this.touchStartY - 40 && !this.collapsedHeader) { this.setCollapsedHeader(true); }
          if (touchEndY > this.touchStartY + 40 && this.collapsedHeader) { this.setCollapsedHeader(false); }
        }
      })
  }
}
