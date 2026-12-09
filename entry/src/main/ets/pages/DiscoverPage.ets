// 发现主页，逐行对齐上游 `feature/explore/ExploreMainRoute.kt`（336 行）。
//
// 上游是「双模式」页面，两种模式共用一套 `ExploreMainViewModel`：
//
//   ① 书源列表模式（`showContent == false`）：顶栏 `DynamicTopAppBar`
//      —— 标题「发现」、副标题=当前分组（空则「全部」）、动作只有「直接浏览发现内容」（SwapHoriz），
//      分组下拉由顶栏最右 MoreVert 打开；搜索框是顶栏 `bottomContent`，点搜索图标才展开。
//      内容 = `ExploreScreen` 的书源列表：每源一张可展开的卡片，长按弹六项菜单
//      （置顶/编辑/搜索/登录/刷新/删除），展开后在卡片下方铺开该源的分类控件行。
//
//   ② 内容模式（`showContent == true`）：顶栏三个动作
//      —— 搜索（带当前源范围的搜索页）、切回书源列表（SwapHoriz）、选择发现书源（MoreVert）；
//      `bottomContent` = 分类页签行（可横向滚动）+ 分类选择按钮。
//      内容 = `HorizontalPager`，每页是一个分类的探索结果页（`ExploreShowRouteScreen`，嵌入态）。
//
// 三个偏好键逐字照上游 `constant/PreferKey.kt:74-76`：
// `exploreMainContent`（模式）、`exploreMainSourceUrl`（选中源）、`exploreMainKind`（源→分类键映射）。
//
// 与上游的两处结构差异（都是 ArkTS 没有对应物，不是简化）：
//   - 上游用 `ViewModel + StateFlow` 承载状态，本地用 `@State` + `ExploreMainSettings`（纯函数层）；
//   - 上游 `HorizontalPager` → 本地 `Swiper`（`ArkUI` 的分页容器，`onChange` 对应 `settledPage`）。
import { AppGlyph } from '../components/AppGlyph';
import { AppTabRow } from '../components/AppTabRow';
import { AppTopBar, TopBarButton } from '../components/TopBar';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { UiMenuItem, UiMenuPanel } from '../components/UiMenu';
import { SelectionItemCard } from '../components/booksource/SelectionItemCard';
import { TinyClickableSettingItem, ValueStepper } from '../components/TinySettingItems';
import { withAlphaHex } from '../data/model/ColorLerp';
import { SearchBar } from '../components/booksource/SearchBar';
import { ExploreKindItem, ExploreKindSelectSheet } from '../components/booksource/ExploreKindItem';
import { ExploreShowRouteScreen } from './ExploreShowPage';
import { display } from '@kit.ArkUI';
import { popReaderSheetDismiss, pushReaderSheetDismiss } from '../components/ReaderSheetBackStack';
// 发现主页列表要对仓储行做置顶 / 删除 / 分组，所以统一用本地仓储行类型；
// 需要引擎对象（exploreUrl / loginUrl）时经 `LegadoSourceMapper.fromLocal` 转换。
import { BookSource } from '../model/BookSource';
import { LegadoSourceMapper } from '../bookSource/LegadoSourceMapper';
import { BookSourceRepository } from '../data/repository/BookSourceRepository';
import { BookSourceLoginCoordinator } from '../bookSource/BookSourceLoginCoordinator';
import { ExploreCoordinator } from '../bookSource/ExploreCoordinator';
import { ExploreKindUiUseCase } from '../domain/usecase/ExploreKindUiUseCase';
import { SearchBookItem } from '../bookSource/SourceModels';
import { ConflictBookSummary } from '../components/booksource/BookshelfConflictSheet';
import { ChangeSourceMigrationOptions } from '../domain/usecase/ChangeSourceSearchUseCase';
import {
  calculateExploreKindRows,
  ExploreKind,
  ExploreKindParser,
  ExploreKindSpan
} from '../bookSource/ExploreKind';
import {
  ExploreMainSettings,
  ExploreKindLoadResult,
  ExploreMainPreferences,
  ExploreMainSourceItem
} from '../data/model/ExploreMainSettings';
import {
  EXPLORE_GRID_COUNT_MAX,
  EXPLORE_GRID_COUNT_MIN,
  ExploreLayoutSettings,
  ExploreLayoutSettingsRepository
} from '../data/repository/ExploreLayoutSettings';
import { LocalPreferencesRepository } from '../data/local/LocalPreferencesRepository';
import {
  BODY_SMALL,
  LABEL_MEDIUM,
  LABEL_MEDIUM_EMPHASIZED,
  TITLE_MEDIUM
} from '../components/typography/TypographyTokens';
import { SPACE_12, SPACE_16, SPACE_4, SPACE_8 } from '../components/UiTokens';
import { Book } from '../model/Book';
import { CoverSettings, DEFAULT_COVER_SETTINGS } from '../data/repository/CoverSettingsRepository';
import { appContainer } from '../di/AppContainer';
import { Strings } from '../lib/Strings';
import { UiStateStore, UiStateValue } from '../lib/UiStateStore';

/** 分类条目占的列数上限，对齐上游 `calculateExploreKindRows(kinds, 6)`。 */
const KIND_MAX_SPAN: number = 6;
/** 书源面板里「选中」卡片的底色 alpha，对齐上游 `selectedContainerColor = primaryContainer.copy(alpha = 0.32f)`。 */
const SELECTED_CARD_ALPHA: number = 0.32;
/** 书源面板列表的最大高度，对齐上游 `AppModalBottomSheet` 内容的 `heightIn(max = 80%)`。 */
const SHEET_LIST_MAX_HEIGHT: string = '80%';
/** 列数步进器外层 `NormalCard(cornerRadius = 32.dp)` 的圆角。 */
const GRID_STEPPER_RADIUS: number = 32;
/** 列数步进器外层 `NormalCard` 内 `ValueStepper(padding(10.dp))` 的内距。 */
const GRID_STEPPER_PADDING: number = 10;
/** 书源卡片圆角，对齐上游 `GlassCard(cornerRadius = 12.dp)`。 */
const SOURCE_CARD_RADIUS: number = 12;
/** 卡片之间的竖直间距，对齐上游 `padding(vertical = 4.dp)` ×2。 */
const SOURCE_CARD_GAP: number = 8;
/** 列表底部留白，对齐上游 `adaptiveContentPadding(bottom = 120.dp)`（`ExploreScreen.kt:246`）。 */
const LIST_BOTTOM_PADDING: number = 120;
/** 粘性书源标签的内距 / 圆角 / 偏移，对齐上游 `TextCard(cornerRadius = 12.dp,
 *  horizontalPadding = 12.dp, verticalPadding = 8.dp)` + `padding(top = +4.dp, start = 8.dp)`。 */
const STICKY_PADDING_H: number = 12;
const STICKY_PADDING_V: number = 8;
const STICKY_RADIUS: number = 12;
const STICKY_OFFSET_START: number = 8;
const STICKY_OFFSET_TOP: number = 4;
const STICKY_MAX_WIDTH: number = 240;
const STICKY_SLIDE: number = 16;
const STICKY_ANIMATION_MS: number = 200;
/** 分类页签行高度（`AppTabRow` 的 TAB_HEIGHT）。 */
const KIND_TAB_HEIGHT: number = 48;
/** 顶栏搜索框展开时 `bottomContent` 的高度（SearchBar 48 + 上下各 4）。 */
const SEARCH_ROW_HEIGHT: number = 56;
/** 展开加载指示器尺寸，对齐上游 `AppContainedLoadingIndicator(Modifier.size(18.dp))`。 */
const HEADER_LOADING_SIZE: number = 18;
/** 展开箭头尺寸，对齐上游 `Icon(Modifier.rotate(rotation).size(20.dp))`。 */
const HEADER_ARROW_SIZE: number = 20;
/** 展开箭头旋转角度，对齐上游 `animateFloatAsState(if (isExpanded) 90f else 0f)`。 */
const HEADER_ARROW_ROTATION: number = 90;
/** 卡片底色/字色动画时长，对齐上游 `tween(200, FastOutSlowInEasing)`。 */
const HEADER_COLOR_ANIMATION_MS: number = 200;
/** 书源卡片左侧文字的内边距，对齐上游 `ListItem` 默认 padding（16）。 */
const CARD_PADDING_H: number = 16;
/** 上游表头走 `ListItem`，内容上下内距 8dp（`ListItemDefaults`），不是 12。 */
const CARD_PADDING_V: number = 8;
/** 上游 `ListItem` 的单行最小高度 56dp。 */
const CARD_MIN_HEIGHT: number = 56;
/** 书源长按菜单里标题分隔项的 key（上游 `PillHeaderDivider` 不是可点项）。 */
const MENU_KEY_HEADER: string = 'menu_header';
/** 空态笑脸池，逐字照上游 `EmptyMessage.kt` 的默认 `faces`。 */
const EMPTY_FACES: string[] = ['(；′⌒`)', '(つ﹏⊂)', '(•̀ᴗ•́)و', '(๑•́ ₃ •̀๑)', '(눈‸눈)', '(ಥ﹏ಥ)', '(｡•́︿•̀｡)'];
/** 空态笑脸字号，对齐上游 `faceTextSize = 32.sp`。 */
const EMPTY_FACE_SIZE: number = 32;

/**
 * 界面态命名空间（批11e）。上游本页只有一处 `rememberSaveable`：
 * `ExploreScreen.kt:155` 的 `sourceToDeleteUrl`（待确认删除的书源）。
 * 保存它是为了让「删除确认框已打开」这件事在进程回收后还在。
 */
const DISCOVER_UI_NAMESPACE: string = 'discover';

/**
 * 列表里的一行，对齐上游 `ExploreListItem`（`ExploreViewModel.kt` 的 `Header` / `KindRow`）。
 *
 * 上游 `buildExploreListItems` 把「书源表头」与「展开后的分类行」展平成同一个
 * `LazyColumn` 的一维序列，所以展开一个源等于**往列表里插入若干新 item**。
 * 本地必须同样展平：如果按「表头 + 条件子节点」写在同一个 `ForEach` 项里，
 * 展开态变化时该项的 key（书源 URL）不变，ArkUI 会复用旧节点而不重跑 itemBuilder，
 * 展开后的分类行永远不会出现。
 */
interface ExploreListEntry {
  key: string;
  isHeader: boolean;
  source: BookSource;
  rowIndex: number;
  row: ExploreKindSpan[];
}

/** 发现页当前打开的面板（上游两个 `AppModalBottomSheet` 在本页共用一个 `bindSheet`）。 */
enum DiscoverSheet {
  NONE = 0,
  SOURCE = 1,
  KIND = 2
}

/**
 * 空态，逐行对齐上游 `ui/widget/components/EmptyMessage.kt`。
 *
 * 上游结构：`Column(padding 16, CenterHorizontally, spacedBy 8)`
 *   = 笑脸（`AnimatedTextLine(fontSize = 32.sp)`，点一下换一张脸）
 *   + 文案（`labelMediumEmphasized`，居中，最多 2 行，最宽 240dp）
 *   + 可选按钮（`SmallTonalButton`）。
 *
 * 加载态：上游用 `AnimatedContent(isLoading)` 把笑脸换成 `AppContainedLoadingIndicator()`；
 * 本地用 `if` 直接切（没有 `AnimatedContent` 对应物，切的是同一个位置上的两种内容）。
 */
@Component
struct EmptyMessage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F0F1F5';

  @Prop message: string = '';
  @Prop isLoading: boolean = false;
  /** 按钮文案；空串表示不画按钮（上游 `buttonText: String? = null`）。 */
  @Prop buttonText: string = '';

  onButtonClick: () => void = () => {};

  @State private faceIndex: number = Math.floor(Math.random() * EMPTY_FACES.length);

  private currentFace(): string {
    const index = Math.floor(this.faceIndex) % EMPTY_FACES.length;
    return EMPTY_FACES[index < 0 ? 0 : index];
  }

  build() {
    Column({ space: SPACE_8 }) {
      if (this.isLoading) {
        LoadingProgress()
          .width(24)
          .height(24)
          .color(this.themeColorAccent);
      } else {
        Text(this.currentFace())
          .fontSize(EMPTY_FACE_SIZE)
          .fontColor(this.themeColorTextPrimary)
          .textAlign(TextAlign.Center)
          .onClick(() => {
            // 上游 `currentFace = faces.random()`：点一下换一张脸。
            this.faceIndex = (this.faceIndex + 1) % EMPTY_FACES.length;
          });
      }
      Text(this.message)
        .fontSize(LABEL_MEDIUM_EMPHASIZED)
        .fontColor(this.themeColorTextSecondary)
        .textAlign(TextAlign.Center)
        .maxLines(2)
        .constraintSize({ maxWidth: 240 });
      if (this.buttonText.length > 0) {
        Row() {
          Text(this.buttonText)
            .fontSize(LABEL_MEDIUM)
            .fontColor(this.themeColorAccent);
        }
        .height(32)
        .padding({ left: SPACE_12, right: SPACE_12 })
        .borderRadius(16)
        .backgroundColor(this.themeColorSurfaceContainerLow)
        .margin({ top: SPACE_8 })
        .onClick(() => { this.onButtonClick(); });
      }
    }
    .width('100%')
    .padding(SPACE_16)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center);
  }
}

/**
 * 书源列表里的一张卡片，对齐上游 `ExploreScreen.kt:346-483` 的 `ExploreSourceHeader`。
 *
 * 交互：点一下展开/收起该源的分类控件行；长按弹六项菜单
 * （置顶 / 编辑 / 搜索 / 登录（仅配了登录地址的源）/ 刷新 / 删除）。
 * 展开时箭头从 0° 转到 90°，卡片底色从 `surfaceContainerLow` 过渡到 `secondaryContainer`。
 */
@Component
struct ExploreSourceHeader {
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#F7F8FA';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#DCE1FF';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#46464F';
  @StorageProp('themeColorOnSurface') themeColorOnSurface: string = '#1B1C22';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorError') themeColorError: string = '#BA1A1A';
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F0F1F5';

  @Prop sourceUrl: string = '';
  @Prop sourceName: string = '';
  @Prop hasLoginUrl: boolean = false;
  @Prop isExpanded: boolean = false;
  @Prop loadingKinds: boolean = false;

  onToggleExpand: () => void = () => {};
  onTop: () => void = () => {};
  onEdit: () => void = () => {};
  onSearch: () => void = () => {};
  onLogin: () => void = () => {};
  onRefresh: () => void = () => {};
  onDelete: () => void = () => {};

  @State private menuVisible: boolean = false;

  /** 展开态用 `secondaryContainer`，否则 `surfaceContainerLow`（上游同款两档）。 */
  private containerColor(): string {
    return this.isExpanded ? this.themeColorSecondaryContainer : this.themeColorSurfaceContainerLow;
  }

  /** 展开态字色用 `primary`（本地 `themeColorAccent`），否则 `onSurface`。 */
  private contentColor(): string {
    return this.isExpanded ? this.themeColorAccent : this.themeColorOnSurface;
  }

  /**
   * 长按菜单，逐项照上游 `ExploreScreen.kt:433-473`：
   * 顶部 `PillHeaderDivider(title = 书源名)`，然后
   * 置顶 / 编辑 / 搜索 / 登录（仅配了登录地址的源）/ 刷新 / 删除（error 色）。
   */
  private menuItems(): UiMenuItem[] {
    const items: UiMenuItem[] = [
      { key: MENU_KEY_HEADER, title: this.sourceName, header: true },
      { key: 'top', title: Strings.get('to_top'), icon: 'verticalAlignTop' },
      { key: 'edit', title: Strings.get('edit'), icon: 'edit' },
      { key: 'search', title: '搜索', icon: 'search' }
    ];
    if (this.hasLoginUrl) {
      // 上游 `Icons.AutoMirrored.Filled.Login`（门框在右、箭头指向门内）。
      items.push({ key: 'login', title: Strings.get('login'), icon: 'login' });
    }
    items.push({ key: 'refresh', title: Strings.get('refresh'), icon: 'profileRefresh' });
    // 上游 `RoundDropdownMenuItem(color = LegadoTheme.colorScheme.error)` 且图标同样染 error。
    items.push({ key: 'delete', title: '删除', icon: 'delete', color: this.themeColorError,
      iconTint: this.themeColorError });
    return items;
  }

  private onMenuSelect(key: string): void {
    this.menuVisible = false;
    if (key === 'top') { this.onTop(); return; }
    if (key === 'edit') { this.onEdit(); return; }
    if (key === 'search') { this.onSearch(); return; }
    if (key === 'login') { this.onLogin(); return; }
    if (key === 'refresh') { this.onRefresh(); return; }
    if (key === 'delete') { this.onDelete(); }
  }

  @Builder
  SourceMenu() {
    UiMenuPanel({
      items: this.menuItems(),
      onSelect: (key: string) => { this.onMenuSelect(key); }
    })
  }

  build() {
    Row() {
      Text(this.sourceName)
        .fontSize(TITLE_MEDIUM)
        .fontColor(this.contentColor())
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1);
      if (this.loadingKinds) {
        // 上游 `AnimatedContent(loadingKinds)`：加载中画指示器，否则画展开箭头。
        LoadingProgress()
          .width(HEADER_LOADING_SIZE)
          .height(HEADER_LOADING_SIZE)
          .color(this.themeColorOnSurfaceVariant);
      } else {
        AppGlyph({
          name: 'keyboardArrowRight',
          glyphSize: HEADER_ARROW_SIZE,
          tint: this.themeColorOnSurfaceVariant
        })
          .rotate({ angle: this.isExpanded ? HEADER_ARROW_ROTATION : 0 })
          .animation({ duration: HEADER_COLOR_ANIMATION_MS, curve: Curve.FastOutSlowIn });
      }
    }
    .width('100%')
    .padding({ left: CARD_PADDING_H, right: CARD_PADDING_H, top: CARD_PADDING_V, bottom: CARD_PADDING_V })
    .constraintSize({ minHeight: CARD_MIN_HEIGHT })
    .backgroundColor(this.containerColor())
    .borderRadius(SOURCE_CARD_RADIUS)
    .animation({ duration: HEADER_COLOR_ANIMATION_MS, curve: Curve.FastOutSlowIn })
    .accessibilityText(this.sourceName)
    .bindPopup(this.menuVisible, {
      builder: () => { this.SourceMenu(); },
      placement: Placement.BottomRight,
      popupColor: '#00000000',
      enableArrow: false,
      autoCancel: true,
      onStateChange: (event: PopupStateChangeParam) => {
        if (!event.isVisible) { this.menuVisible = false; }
      }
    })
    .onClick(() => { this.onToggleExpand(); })
    .gesture(LongPressGesture({ repeat: false, duration: 500 }).onAction(() => {
      this.menuVisible = true;
    }));
  }
}

/**
 * 发现主页。参数与上游 `ExploreMainRoute.kt:52-70` 的 `onOpenExploreShow / onOpenLogin /
 * onOpenEdit / onOpenSearch / onBookClick` 一一对应。
 */
@Component
export struct DiscoverPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F0F1F5';
  @StorageProp('themeColorOutlineVariant') themeColorOutlineVariant: string = '#C6C7D0';
  /** 上游 `onSheetContent`（派生自 `surface`，`ThemeColorSchemeOverride.kt:76`）：书源面板内卡片底色。 */
  @StorageProp('themeColorOnSheetContent') themeColorOnSheetContent: string = '#F5F6F8';
  /** 上游 `primaryContainer`：书源面板里选中项底色的来源（`copy(alpha = 0.32f)`）。 */
  @StorageProp('themeColorPrimaryContainer') themeColorPrimaryContainer: string = '#DCE1FF';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;

  /** 未实现动作的提示出口（本地独有，用于「没有可用地址」这类兜底文案）。 */
  onUnavailableAction: (message: string) => void = (_message: string) => {};
  /** 点书：上游 `onBookClick(item, sharedCoverKey)`，进书详情页。 */
  onBookClick: (item: SearchBookItem, sharedCoverKey: string) => void =
    (_item: SearchBookItem, _sharedCoverKey: string) => {};
  /** 页内提示（上游 `appCtx.toastOnUi(effect.message)`）。 */
  onMessage: (message: string) => void = (_message: string) => {};
  /** 加入书架（透传给探索结果页）。 */
  onAddToShelf: (item: SearchBookItem) => Promise<ConflictBookSummary[]> =
    (_item: SearchBookItem) => Promise.resolve([]);
  /** 加架冲突处置（透传给探索结果页）。 */
  onResolveShelfConflict: (existingBookUrl: string, incomingBookUrl: string, mode: string,
    options: ChangeSourceMigrationOptions) => Promise<string> =
    (_existingBookUrl: string, _incomingBookUrl: string, _mode: string,
      _options: ChangeSourceMigrationOptions) => Promise.resolve('');
  /** 编辑书源（上游 `onOpenEdit(sourceUrl)`）。 */
  onEditSource: (sourceUrl: string) => void = (_sourceUrl: string) => {};
  /** 以某源为范围搜索（上游 `onOpenSearch(SearchScope(BookSourcePart(...)).toString())`）。 */
  onSearchSource: (sourceUrl: string, sourceName: string) => void =
    (_sourceUrl: string, _sourceName: string) => {};
  /** 书源登录（上游 `onOpenLogin(sourceUrl)`）。 */
  onLoginSource: (sourceUrl: string) => void = (_sourceUrl: string) => {};
  /**
   * 打开某个发现分类的内容页（上游 `onOpenExploreShow(title, sourceUrl, exploreUrl)`，
   * `ExploreMainRoute.kt:63`）。列表模式下点 url 型分类走这里，由宿主推到独立页。
   */
  onOpenExploreShow: (title: string, sourceUrl: string, exploreUrl: string) => void =
    (_title: string, _sourceUrl: string, _exploreUrl: string) => {};

  /** 书架在架书，用于探索结果页的四档过滤。 */
  @Prop shelfBooks: Book[] = [];
  /** 发现页过滤档位 0..3（封面设置 explore_filter_state）。 */
  @Prop exploreFilterState: number = 0;
  @Prop coverSettings: CoverSettings = DEFAULT_COVER_SETTINGS;
  @Prop isNight: boolean = false;

  // ── 上游 `ExploreMainUiState` ────────────────────────────────────────────
  /** 上游 `ready`：偏好读完之前不渲染，避免先画一帧默认模式再跳。 */
  @State ready: boolean = false;
  /** 上游 `showContent`：true = 内容模式，false = 书源列表模式。 */
  @State showContent: boolean = false;
  /** 所有可发现源（保持仓储 customOrder 顺序）。 */
  @State @Watch('rebuildListEntries') allSources: BookSource[] = [];
  /** 上游 `selectedSourceUrl`。 */
  @State selectedSourceUrl: string = '';
  /** 上游 `selectedKindKey`（分类稳定键）。 */
  @State selectedKindKey: string = '';
  /** 上游 `kinds`（未过滤的原始分类，`loadableExploreMainKinds` 在派生时过滤）。 */
  @State kinds: ExploreKind[] = [];
  /** 上游 `kindsLoading`。 */
  @State kindsLoading: boolean = false;
  /** 上游 `kindsError`。 */
  @State kindsError: string = '';
  /** 当前页下标（上游 `pagerState.currentPage`）。 */
  @State currentPage: number = 0;

  // ── 列表模式（上游 `ExploreViewModel` 的状态）────────────────────────────
  /** 上游 `groups`（分组去重排序后的列表）。 */
  @State groups: string[] = [];
  /** 上游 `expandedId`：当前展开的源 URL。 */
  @State @Watch('rebuildListEntries') expandedId: string = '';
  /** 上游 `exploreKinds`：展开源的分类。 */
  @State @Watch('rebuildListEntries') expandedKinds: ExploreKind[] = [];
  /**
   * 展平后的列表条目（上游 `buildExploreListItems(state)` 的结果）。
   *
   * 必须是 `@State` 而不是在 `@Builder` 里现算：ArkUI 的 `ForEach` 只对状态变量变化重建，
   * 在 builder 里调用普通方法读 `@State` 不会建立依赖，展开后列表不会刷新。
   */
  @State listRows: ExploreListEntry[] = [];
  /** 上游 `loadingKinds`。 */
  @State loadingKinds: boolean = false;
  /** 上游 `isSearch`：列表模式顶栏搜索框是否展开。 */
  @State searchVisible: boolean = false;
  /** 上游 `searchKey`。 */
  @State @Watch('rebuildListEntries') searchKey: string = '';
  /** 上游 `selectedGroup`（空串 = 全部）。 */
  @State @Watch('rebuildListEntries') selectedGroup: string = '';
  /** 列表模式分组下拉是否展开（上游 `DynamicTopAppBar` 内部 `showMenu`）。 */
  @State groupMenuVisible: boolean = false;
  /**
   * 上游 `stickyHeaderSource`：列表首个可见条目所属的书源。
   *
   * 上游是 `derivedStateOf { listItems[listState.firstVisibleItemIndex] 的 source }`
   * （`ExploreScreen.kt:154-166`），由 `TopFloatingStickyItem` 在列表顶部浮出书源名，
   * 点它滚回该源的表头。本地用 `onScrollIndex` 把首个可见下标同步到这里。
   */
  @State stickySourceUrl: string = '';
  /** 列表滚动控制器（粘性标签回跳表头用）。 */
  private listScroller: Scroller = new Scroller();

  // ── 两个 sheet（上游 `sourceSheetVisible` / `kindSheetVisible`）────────────
  /** 当前打开的面板（`NONE` = 都关）。 */
  @State @Watch('onActiveSheetChanged') activeSheet: DiscoverSheet = DiscoverSheet.NONE;
  /** 书源选择 sheet 的搜索词。 */
  @State sourceSheetQuery: string = '';
  /** 待确认删除的源 URL（上游 `sourceToDeleteUrl`，`rememberSaveable`）。 */
  @State pendingDeleteUrl: string = '';

  // ── 布局偏好（上游 `ExploreShowViewModel` 的 `layoutState` / `gridCount`）──
  @State layoutMode: number = 0;
  @State gridCount: number = 3;
  /**
   * 布局偏好变更版本号。上游书源面板的布局开关直接打到当前分类页的 `ExploreShowViewModel`
   * （`ExploreMainRoute.kt:101-118`），改完当前页立刻重排；本地两页各自持状态，
   * 用这个版本号通知已挂载的分类页重读偏好。
   */
  @State layoutRevision: number = 0;

  private pagerController: SwiperController = new SwiperController();
  /** 上游 `selectedSourceUrlOverride`：本次会话的手动选择，优先于持久化值。 */
  private sourceUrlOverride: string = '';
  /** 上游 `kindSelections`：源 URL → 分类键。 */
  private kindSelections: Map<string, string> = new Map<string, string>();
  /** 上游 `loadedSourceUrl`：已加载过分类的源，避免重复拉。 */
  private loadedKindsSourceUrl: string = '';
  /** 上游 `kindsGeneration`：切源时自增，回来对不上就丢弃。 */
  private kindsGeneration: number = 0;
  /** 上游 `kindsJob?.cancel()`：本地用一个递增代次表达取消。 */
  private landscape: boolean = false;

  /**
   * 返回键登记：上游两个面板都是 `AppModalBottomSheet`，其
   * `ModalBottomSheetProperties.shouldDismissOnBackPress` 默认 true（`ModalBottomSheet.kt:162`），
   * 弹出即接管返回键、关掉即归还。ArkUI 的 `onBackPress` 只挂在 `@Entry` 页面上，`bindSheet`
   * 自己不吃返回键（实测按 Back 直接把应用退到桌面），所以按阅读域的既有做法登记进弹层栈，
   * 由 `Index.ets` 的 `handleSystemBack` 在链路最前面问一次。
   *
   * 只在面板打开期间登记：常驻登记会让发现页吞掉所有返回键。
   */
  private sheetDismissRef: () => void = () => {};
  private sheetRegistered: boolean = false;

  /** 面板开关时同步弹层栈（`@Watch('onActiveSheetChanged')`）。 */
  private onActiveSheetChanged(): void {
    const open: boolean = this.activeSheet !== DiscoverSheet.NONE;
    if (open === this.sheetRegistered) { return; }
    this.sheetRegistered = open;
    if (open) {
      pushReaderSheetDismiss(this.sheetDismissRef);
    } else {
      popReaderSheetDismiss(this.sheetDismissRef);
    }
  }

  aboutToAppear(): void {
    // 批11e：上游 `ExploreScreen.kt:155` 的 `sourceToDeleteUrl` 是 `rememberSaveable`。
    UiStateStore.open(this.getUIContext().getHostContext() as Context);
    this.pendingDeleteUrl = UiStateStore.getString(DISCOVER_UI_NAMESPACE, 'pendingDeleteUrl', '');
    const widthVp: number = this.getUIContext().px2vp(display.getDefaultDisplaySync().width);
    const heightVp: number = this.getUIContext().px2vp(display.getDefaultDisplaySync().height);
    this.landscape = widthVp > heightVp;
    this.sheetDismissRef = (): void => {
      if (this.activeSheet !== DiscoverSheet.NONE) {
        this.activeSheet = DiscoverSheet.NONE;
      }
    };
    void this.bootstrap();
  }

  aboutToDisappear(): void {
    // 批11e：与 `aboutToAppear` 的读取成对。
    const values = new Map<string, UiStateValue>();
    values.set('pendingDeleteUrl', this.pendingDeleteUrl);
    void UiStateStore.commit(this.getUIContext().getHostContext() as Context, DISCOVER_UI_NAMESPACE, values);
    if (this.sheetRegistered) {
      this.sheetRegistered = false;
      popReaderSheetDismiss(this.sheetDismissRef);
    }
  }

  /**
   * 上游 `init` 的 combine 四源 + 首次落点：
   * `getExploreSources()` / `exploreMainContent` / `exploreMainSourceUrl` / `exploreMainKind`。
   */
  private async bootstrap(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    await appContainer().bookSource.load(context);
    // 偏好读不到就按默认值走（上游 DataStore 读失败同样回落默认）。
    let preferences: ExploreMainPreferences = {
      showContent: false, savedSourceUrl: '', kindSelections: new Map<string, string>()
    };
    try {
      await appContainer().localPreferences.load(context);
      preferences = ExploreMainSettings.load();
    } catch (error) {
      console.error(`发现主页偏好读取失败：${error instanceof Error ? error.message : String(error)}`);
    }
    this.kindSelections = preferences.kindSelections;
    this.allSources = ExploreCoordinator.getLocalExploreSources();
    this.groups = this.computeGroups();
    const resolved = ExploreMainSettings.resolveExploreMainSource(
      this.mainSourceItems(), preferences.savedSourceUrl, this.sourceUrlOverride);
    this.selectedSourceUrl = resolved;
    this.selectedKindKey = this.kindSelections.get(resolved) ?? '';
    this.showContent = preferences.showContent;
    this.ready = true;
    this.rebuildListEntries();
    // 上游 `if (inputs.showContent) loadKinds(selectedSourceUrl)`。
    if (this.showContent) {
      await this.loadKinds(this.selectedSourceUrl, false);
    }
    this.loadLayoutSettings();
  }

  /** 读布局偏好（上游 `ExploreShowViewModel.loadLayoutMode` + `loadGridCount`）。 */
  private loadLayoutSettings(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    appContainer().exploreLayoutSettings.load(context).then((settings: ExploreLayoutSettings): void => {
      this.layoutMode = settings.layoutMode;
      this.gridCount = appContainer().exploreLayoutSettings.gridCountFor(settings, this.landscape);
    }).catch((): void => {
      // 读失败就用默认值，界面不因此中断。
    });
  }

  /** 上游 `sources.map { ExploreMainSourceItem(it.url, it.name) }`。 */
  private mainSourceItems(): ExploreMainSourceItem[] {
    const items: ExploreMainSourceItem[] = [];
    for (const source of this.allSources) {
      items.push({ url: source.bookSourceUrl, name: source.bookSourceName });
    }
    return items;
  }

  /**
   * 分组列表（上游 `ExploreRepository.getExploreGroups()` → `BookSourceDao.dealGroups`）：
   * 逐条按 `[,;，；]` 拆开、`Set` 去重、中文排序。
   */
  private computeGroups(): string[] {
    const seen: Set<string> = new Set<string>();
    const groups: string[] = [];
    for (const source of this.allSources) {
      const raw = source.bookSourceGroup ?? '';
      if (raw.trim().length === 0) { continue; }
      for (const part of raw.split(/[,;，；]/u)) {
        const name = part.trim();
        if (name.length === 0) { continue; }
        if (seen.has(name)) { continue; }
        seen.add(name);
        groups.push(name);
      }
    }
    groups.sort((left: string, right: string) => left.localeCompare(right, 'zh-Hans-CN'));
    return groups;
  }

  /** 当前选中源的名字（顶栏副标题）。 */
  private selectedSourceName(): string {
    for (const source of this.allSources) {
      if (source.bookSourceUrl === this.selectedSourceUrl) { return source.bookSourceName; }
    }
    return '';
  }

  /** 可翻页的分类（上游 `loadableExploreMainKinds(state.kinds)`）。 */
  private loadableKinds(): ExploreKind[] {
    return ExploreMainSettings.loadableExploreMainKinds(this.kinds);
  }

  /** 当前分类（上游 `kinds.getOrNull(pagerState.currentPage)`）。 */
  private currentKind(): ExploreKind | undefined {
    const kinds = this.loadableKinds();
    return this.currentPage >= 0 && this.currentPage < kinds.length ? kinds[this.currentPage] : undefined;
  }

  // ── 上游 `ExploreMainIntent` 的四个分支 ───────────────────────────────────

  /**
   * 上游 `SelectSource(sourceUrl)`：源不在列表里直接忽略；
   * 否则记下会话内覆盖值、清分类缓存、重拉分类、落盘。
   */
  private async selectSource(sourceUrl: string): Promise<void> {
    const exists = this.allSources.some((source: BookSource) => source.bookSourceUrl === sourceUrl);
    if (!exists) { return; }
    this.sourceUrlOverride = sourceUrl;
    this.selectedSourceUrl = sourceUrl;
    this.selectedKindKey = this.kindSelections.get(sourceUrl) ?? '';
    this.currentPage = 0;
    this.expandedId = '';
    this.expandedKinds = [];
    await this.loadKinds(sourceUrl, true);
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    await ExploreMainSettings.saveSourceUrl(context, sourceUrl);
  }

  /** 上游 `SelectKind(kindKey)`：同键不重复落盘；否则记进映射并落盘。 */
  private async selectKind(kindKey: string): Promise<void> {
    const sourceUrl = this.selectedSourceUrl;
    if (sourceUrl.length === 0) { return; }
    if (this.kindSelections.get(sourceUrl) === kindKey) { return; }
    this.kindSelections.set(sourceUrl, kindKey);
    this.selectedKindKey = kindKey;
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    await ExploreMainSettings.saveKindSelections(context, this.kindSelections);
  }

  /** 上游 `ShowContent(enabled)`：切换模式；进内容模式时确保分类已加载；落盘。 */
  private async showContentMode(enabled: boolean): Promise<void> {
    this.showContent = enabled;
    if (enabled) {
      await this.loadKinds(this.selectedSourceUrl, false);
    } else {
      // 切回列表模式时清掉展开态，避免下次进来残留（上游 `setGroup`/`search` 同样清 `expandedId`）。
      this.expandedId = '';
      this.expandedKinds = [];
    }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    await ExploreMainSettings.saveShowContent(context, enabled);
  }

  /** 上游 `RetryKinds` → `loadKinds(selectedSourceUrl, force = true)`。 */
  private retryKinds(): void {
    void this.loadKinds(this.selectedSourceUrl, true);
  }

  /**
   * 上游 `loadKinds(sourceUrl, force)`：
   * 非强制且已加载过同一个源就直接返回；代次自增 + 清空 + 异步拉取 + 回来校验代次。
   */
  private async loadKinds(sourceUrl: string, force: boolean): Promise<void> {
    if (!force && this.loadedKindsSourceUrl === sourceUrl) { return; }
    this.loadedKindsSourceUrl = sourceUrl;
    const generation = ++this.kindsGeneration;
    this.kinds = [];
    this.kindsLoading = sourceUrl.length > 0;
    this.kindsError = '';
    if (sourceUrl.length === 0) {
      this.kindsLoading = false;
      return;
    }
    const result: ExploreKindLoadResult = await ExploreMainSettings.loadKinds(sourceUrl);
    if (generation !== this.kindsGeneration) { return; }
    this.kindsLoading = false;
    if (result.error.length > 0) {
      this.kindsError = result.error;
      this.kinds = [];
      return;
    }
    this.kinds = result.kinds;
    // 分类到手后按持久化的键恢复页位置（上游 `LaunchedEffect(kinds, selectedKindKey)`）。
    this.restoreKindPage();
  }

  /** 上游 `LaunchedEffect(kinds, state.selectedKindKey)`：找到持久化分类就跳过去。 */
  private restoreKindPage(): void {
    const kinds = this.loadableKinds();
    if (kinds.length === 0) { return; }
    let savedIndex = -1;
    for (let index = 0; index < kinds.length; index++) {
      if (ExploreMainSettings.exploreKindKey(kinds[index]) === this.selectedKindKey) {
        savedIndex = index;
        break;
      }
    }
    const target = savedIndex > 0 ? savedIndex : 0;
    this.currentPage = target;
    // Swiper 的 index 由 `this.currentPage` 单向驱动，切源后需要显式复位。
    this.pagerController.changeIndex(target);
  }

  /** 上游 `snapshotFlow { pagerState.settledPage }.drop(1)`：翻页后记录选中分类。 */
  private onPageChanged(index: number): void {
    if (index === this.currentPage) { return; }
    this.currentPage = index;
    const kinds = this.loadableKinds();
    if (index < 0 || index >= kinds.length) { return; }
    void this.selectKind(ExploreMainSettings.exploreKindKey(kinds[index]));
  }

  // ── 列表模式（上游 `ExploreIntent` 的分支）────────────────────────────────

  /**
   * 列表要显示的书源（上游 `ExploreRepository.getExploreSources(query, selectedGroup)`）：
   * - query 非空 → `flowExplore(query)`：`bookSourceGroup like '%key%' or bookSourceName like '%key%'`
   *   （**不含 URL**）；
   * - query 空、selectedGroup 非空 → `flowGroupExplore(selectedGroup)`：分组名等于 key，或以
   *   英文逗号紧邻（`key,` / `,key` / `,key,`）；
   * - 都空 → `flowExplore()` 全量。
   * 本地书源行只有 `bookSourceGroup` 一个字段承载分组串，所以按逗号拆分后比较。
   */
  private listSources(): BookSource[] {
    const group = this.selectedGroup;
    const key = this.searchKey.trim().toLowerCase();
    const result: BookSource[] = [];
    for (const source of this.allSources) {
      const rawGroup = source.bookSourceGroup ?? '';
      if (key.length > 0) {
        // 上游 `flowExplore(key)`：分组名与源名做 like 包含匹配，不匹配 URL。
        const groupHit = rawGroup.toLowerCase().indexOf(key) >= 0;
        const nameHit = source.bookSourceName.toLowerCase().indexOf(key) >= 0;
        if (!groupHit && !nameHit) { continue; }
      } else if (group.length > 0) {
        // 上游 `flowGroupExplore(key)`：SQL 里按英文逗号切分的位置匹配。
        const parts = rawGroup.split(',');
        let matched = false;
        for (let index = 0; index < parts.length; index++) {
          if (parts[index].trim() === group) { matched = true; break; }
        }
        if (!matched) { continue; }
      }
      result.push(source);
    }
    return result;
  }

  /** 上游 `ToggleExpand(source)`：同源再点收起；否则展开并拉该源分类。 */
  private async toggleExpand(source: BookSource): Promise<void> {
    const url = source.bookSourceUrl;
    const nextId = this.expandedId === url ? '' : url;
    this.expandedId = nextId;
    this.expandedKinds = [];
    this.loadingKinds = nextId.length > 0;
    if (nextId.length === 0) { return; }
    await this.loadExploreKinds(source);
  }

  /** 上游 `loadExploreKinds(source)`：只在该源仍展开时写回 state。 */
  private async loadExploreKinds(source: BookSource): Promise<void> {
    const url = source.bookSourceUrl;
    let kinds: ExploreKind[] = [];
    try {
      kinds = await ExploreKindParser.parseForSourceAsync(url);
    } catch (error) {
      console.error(`发现分类加载失败：${error instanceof Error ? error.message : String(error)}`);
      kinds = [];
    }
    if (this.expandedId !== url) { return; }
    this.expandedKinds = kinds;
    this.loadingKinds = false;
  }

  /** 上游 `RefreshKinds(source)`：清掉该源的分类缓存后重新解析。 */
  private async refreshExploreKinds(source: BookSource): Promise<void> {
    const url = source.bookSourceUrl;
    if (this.expandedId !== url) { return; }
    this.loadingKinds = true;
    this.expandedKinds = [];
    await this.loadExploreKinds(source);
  }

  /**
   * 上游 `TopSource(source)` → `ExploreRepositoryImpl.topSource`：
   * `minOrder = bookSourceDao.minOrder`，再把该源写成 `minOrder - 1`。
   * 上游 `upOrder` 只 update 目标这一行，其余源顺序不动；本地照此只改一行，
   * 不再像旧实现那样把全部源按 index 重排后整表写回。
   */
  private async topSource(sourceUrl: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const all: BookSource[] = appContainer().bookSource.getAll();
    const target = all.find((item: BookSource) => item.bookSourceUrl === sourceUrl);
    if (target === undefined) { return; }
    const minOrder = await appContainer().bookSource.minOrder(context);
    try {
      await appContainer().bookSource.updateOrder(context, sourceUrl, minOrder - 1);
      this.allSources = ExploreCoordinator.getLocalExploreSources();
      this.groups = this.computeGroups();
      this.onMessage(`已将「${target.bookSourceName}」置顶`);
    } catch (error) {
      this.onMessage(`置顶失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /**
   * 上游 `DeleteSource(source)` → `SourceHelp.deleteBookSource(key)`：
   * `bookSourceDao.delete(key)` + `cacheDao.deleteSourceVariables(key)` + `SourceConfig.removeSource(key)`，
   * 随后 `AppCacheManager.clearSourceVariables()`。本地对应「删一行 + 清该源的发现分类 infoMap」。
   */
  private async deleteSource(sourceUrl: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const all: BookSource[] = appContainer().bookSource.getAll();
    const target = all.find((item: BookSource) => item.bookSourceUrl === sourceUrl);
    if (target === undefined) {
      this.onMessage('该书源已不存在');
      return;
    }
    try {
      await appContainer().bookSource.deleteOne(context, sourceUrl);
      await ExploreKindUiUseCase.removeSource(context, sourceUrl);
      this.allSources = ExploreCoordinator.getLocalExploreSources();
      this.groups = this.computeGroups();
      if (this.expandedId === sourceUrl) {
        this.expandedId = '';
        this.expandedKinds = [];
      }
      if (this.selectedSourceUrl === sourceUrl) {
        this.sourceUrlOverride = '';
        const resolved = ExploreMainSettings.resolveExploreMainSource(
          this.mainSourceItems(), '', '');
        this.selectedSourceUrl = resolved;
        this.kinds = [];
        this.loadedKindsSourceUrl = '';
      }
      this.onMessage(`已删除书源：${target.bookSourceName}`);
    } catch (error) {
      this.onMessage(`删除书源失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /** 列表模式搜索词变化（上游 `Search(key)`）：清展开态。 */
  private onSearchKeyChange(value: string): void {
    this.searchKey = value;
    this.expandedId = '';
    this.expandedKinds = [];
  }

  /** 列表模式切换分组（上游 `SetGroup(group)`）：清展开态。 */
  private onGroupSelected(group: string): void {
    this.groupMenuVisible = false;
    if (this.selectedGroup === group) { return; }
    this.selectedGroup = group;
    this.expandedId = '';
    this.expandedKinds = [];
  }

  // ── 两个 sheet ────────────────────────────────────────────────────────────

  /** 书源选择 sheet 的过滤结果（上游 `ExploreSourceSelectSheet` 的 `filteredSources`）。 */
  private filteredSheetSources(): BookSource[] {
    const key = this.sourceSheetQuery.trim().toLowerCase();
    if (key.length === 0) { return this.allSources; }
    return this.allSources.filter((source: BookSource) => {
      return source.bookSourceName.toLowerCase().indexOf(key) >= 0
        || source.bookSourceUrl.toLowerCase().indexOf(key) >= 0;
    });
  }

  /**
   * 切换布局模式（上游 `onToggleLayout` → `ExploreShowViewModel.toggleLayout()`）：
   * 0 ↔ 1 后落盘。列数按当前朝向取。
   */
  private async toggleLayoutMode(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const next = this.layoutMode === 0 ? 1 : 0;
    this.layoutMode = next;
    // 通知已挂载的分类页立即重排（上游是同一个 ViewModel，改完就生效）。
    this.layoutRevision++;
    try {
      await appContainer().exploreLayoutSettings.saveLayoutMode(context, next);
    } catch (error) {
      console.error(`布局模式保存失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /** 改列数并落盘（上游 `onSaveGridCount` → `saveGridCount`）。 */
  private async saveGridCount(count: number): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const clamped = appContainer().exploreLayoutSettings.clampGridCount(count);
    this.gridCount = clamped;
    this.layoutRevision++;
    try {
      await appContainer().exploreLayoutSettings.saveGridCount(context, clamped, this.landscape);
    } catch (error) {
      console.error(`列数保存失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /** 分类选择面板选中后跳到对应页（上游 `onSelected` 的 `indexOfFirst` + `animateScrollToPage`）。 */
  private onKindPicked(kinds: ExploreKind[]): void {
    const picked = kinds.length > 0 ? kinds[0] : undefined;
    if (picked === undefined) { return; }
    const loadable = this.loadableKinds();
    let index = -1;
    for (let cursor = 0; cursor < loadable.length; cursor++) {
      if (loadable[cursor].url === picked.url) { index = cursor; break; }
    }
    if (index < 0) { return; }
    this.currentPage = index;
    this.pagerController.changeIndex(index);
    void this.selectKind(ExploreMainSettings.exploreKindKey(loadable[index]));
  }

  // ── 顶栏 ──────────────────────────────────────────────────────────────────

  /** 内容模式三个动作（上游 `ExploreMainRoute.kt:161-186`）。 */
  @Builder
  contentActionsSlot() {
    // ① 搜索（带当前源范围）
    TopBarButton({
      icon: 'search',
      accessibilityLabel: '搜索',
      onSelect: () => {
        const name = this.selectedSourceName();
        this.onSearchSource(this.selectedSourceUrl, name);
      }
    })
    // ② 切回书源列表
    TopBarButton({
      icon: 'swap',
      accessibilityLabel: Strings.get('explore_source_list'),
      onSelect: () => { void this.showContentMode(false); }
    })
    // ③ 选择发现书源
    TopBarButton({
      icon: 'more',
      accessibilityLabel: Strings.get('explore_select_source'),
      onSelect: () => { this.activeSheet = DiscoverSheet.SOURCE; }
    })
  }

  /** 列表模式动作（上游 `DynamicTopAppBar` 的 `topBarActions` + `dropDownMenuContent`）。 */
  @Builder
  listActionsSlot() {
    TopBarButton({
      icon: 'search',
      accessibilityLabel: '搜索',
      onSelect: () => {
        this.searchVisible = !this.searchVisible;
        if (!this.searchVisible) { this.onSearchKeyChange(''); }
      }
    })
    TopBarButton({
      icon: 'swap',
      accessibilityLabel: Strings.get('explore_main_content'),
      onSelect: () => { void this.showContentMode(true); }
    })
    // 上游 `dropDownMenuContent`：MoreVert 点开分组下拉。`menuMode: true` 时 `TopBarButton`
    // 不注册自己的 onClick，点击事件由外层容器接管 —— 所以 `bindPopup` 必须挂在包裹它的
    // `Column` 上（直接挂在 `TopBarButton` 后面的属性链在 `@Builder` 里不生效）。
    Column() {
      TopBarButton({
        icon: 'more',
        menuMode: true,
        accessibilityLabel: Strings.get('more_menu')
      })
    }
    .onClick(() => { this.groupMenuVisible = !this.groupMenuVisible; })
    .bindPopup(this.groupMenuVisible, {
      builder: () => { this.GroupMenu(); },
      placement: Placement.BottomRight,
      popupColor: '#00000000',
      enableArrow: false,
      autoCancel: true,
      onStateChange: (event: PopupStateChangeParam) => {
        if (!event.isVisible) { this.groupMenuVisible = false; }
      }
    })
  }

  /** 分组下拉（上游 `dropDownMenuContent`：先「全部」再逐个分组）。 */
  @Builder
  GroupMenu() {
    UiMenuPanel({
      items: this.groupMenuItems(),
      onSelect: (key: string) => { this.onGroupSelected(key === '__all__' ? '' : key); }
    })
  }

  private groupMenuItems(): UiMenuItem[] {
    const items: UiMenuItem[] = [
      { key: '__all__', title: '全部', selected: this.selectedGroup.length === 0, icon: 'group' }
    ];
    for (const group of this.groups) {
      // 上游 `dropDownMenuContent` 里分组项用 `Icons.AutoMirrored.Outlined.Label`
      // （`ExploreScreen.kt` 的 `RoundDropdownMenuItem(MenuItemIcon(Icons.AutoMirrored.Outlined.Label), ...)`）。
      items.push({ key: group, title: group, selected: group === this.selectedGroup, icon: 'label' });
    }
    return items;
  }

  /** 列表模式的搜索行（上游顶栏 `bottomContent` 的 `SearchBar`）。 */
  @Builder
  searchRow() {
    Column() {
      SearchBar({
        query: this.searchKey,
        placeholder: '搜索',
        showClear: this.searchKey.length > 0,
        clearLabel: Strings.get('clear'),
        onQueryChange: (value: string) => { this.onSearchKeyChange(value); },
        onSearch: (value: string) => { this.onSearchKeyChange(value); },
        onClear: () => { this.onSearchKeyChange(''); }
      })
    }
    .width('100%')
    .padding({ left: SPACE_16, right: SPACE_16, bottom: SPACE_4 })
  }

  /** 内容模式的分类页签行 + 分类选择按钮（上游顶栏 `bottomContent`）。 */
  @Builder
  kindTabsRow() {
    Row({ space: SPACE_8 }) {
      AppTabRow({
        titles: this.loadableKinds().map((kind: ExploreKind): string => kind.title),
        selectedIndex: this.currentPage,
        scrollable: true,
        onSelect: (index: number) => {
          this.currentPage = index;
          this.pagerController.changeIndex(index);
          void this.onPageChanged(index);
        }
      })
        .layoutWeight(1);
      // 上游 `SmallOutlinedButton(icon = FormatListBulleted, desc = 选择或搜索分类)`：
      // 32×32 圆角胶囊 + 1dp outlineVariant 描边 + 18dp 图标。
      Row() {
        AppGlyph({ name: 'list', glyphSize: 18, tint: this.themeColorTextSecondary });
      }
      .width(32)
      .height(32)
      .borderRadius(16)
      .border({ width: 1, color: this.themeColorOutlineVariant })
      .justifyContent(FlexAlign.Center)
      .accessibilityText(Strings.get('select_or_search_category'))
      .onClick(() => { this.activeSheet = DiscoverSheet.KIND; });
    }
    .width('100%')
    .padding({ left: SPACE_12, right: SPACE_12 })
    .alignItems(VerticalAlign.Center);
  }

  // ── 内容模式 ──────────────────────────────────────────────────────────────

  /** 上游 `Crossfade(showContent)` 的内容模式分支。 */
  @Builder
  contentArea() {
    if (this.loadableKinds().length === 0 || this.selectedSourceUrl.length === 0) {
      // 上游 `EmptyMessage(message = kindsError ?: explore_empty, isLoading = kindsLoading,
      //                     buttonText = if (kindsError != null) refresh else null)`
      EmptyMessage({
        message: this.kindsError.length > 0 ? this.kindsError : Strings.get('explore_empty'),
        isLoading: this.kindsLoading,
        buttonText: this.kindsError.length > 0 ? '刷新' : '',
        onButtonClick: () => { this.retryKinds(); }
      })
        .layoutWeight(1);
    } else {
      Swiper(this.pagerController) {
        ForEach(this.loadableKinds(), (kind: ExploreKind) => {
          ExploreShowRouteScreen({
            title: kind.title,
            sourceUrl: this.selectedSourceUrl,
            exploreUrl: kind.url,
            shelfBooks: this.shelfBooks,
            coverSettings: this.coverSettings,
            isNight: this.isNight,
            exploreFilterState: this.exploreFilterState,
            embeddedInMain: true,
            embeddedPaddingTop: 0,
            embeddedPaddingBottom: 0,
            layoutRevision: this.layoutRevision,
            onBack: () => {},
            onBookClick: (item: SearchBookItem, sharedCoverKey: string) => {
              this.onBookClick(item, sharedCoverKey);
            },
            onMessage: (message: string) => { this.onMessage(message); },
            onAddToShelf: (item: SearchBookItem) => this.onAddToShelf(item),
            onResolveShelfConflict: (existingBookUrl: string, incomingBookUrl: string, mode: string,
              options: ChangeSourceMigrationOptions) =>
              this.onResolveShelfConflict(existingBookUrl, incomingBookUrl, mode, options)
          })
            .width('100%')
            .height('100%');
        }, (kind: ExploreKind) => ExploreMainSettings.exploreKindKey(kind))
      }
      .index(this.currentPage)
      .loop(false)
      .indicator(false)
      .cachedCount(1)
      .width('100%')
      .layoutWeight(1)
      .onChange((index: number) => { this.onPageChanged(index); });
    }
  }

  // ── 列表模式 ──────────────────────────────────────────────────────────────

  /** 上游 `ExploreScreen.sourceContent`：空态或书源列表。 */
  @Builder
  listArea() {
    if (this.listSources().length === 0) {
      EmptyMessage({ message: Strings.get('explore_empty'), isLoading: false })
        .layoutWeight(1);
    } else {
      // 上游 `Box { FastScrollLazyColumn(...); TopFloatingStickyItem(...) }`：
      // 列表占满，粘性书源标签浮在列表顶部。
      Stack({ alignContent: Alignment.TopStart }) {
        List({ scroller: this.listScroller }) {
          // 上游 `LazyColumn` 逐项渲染 `buildExploreListItems(state)` 的结果：表头与分类行
          // 是同一层的不同 item（key 分别是书源 URL 与 `${sourceUrl}_${rowIndex}`），
          // 展开等于插入新 item，而不是在旧 item 里改条件。
          ForEach(this.listRows, (entry: ExploreListEntry) => {
            ListItem() {
              if (entry.isHeader) {
                Column() {
                  ExploreSourceHeader({
                    sourceUrl: entry.source.bookSourceUrl,
                    sourceName: entry.source.bookSourceName,
                    hasLoginUrl: BookSourceLoginCoordinator.hasLogin(entry.source.bookSourceUrl),
                    isExpanded: this.expandedId === entry.source.bookSourceUrl,
                    loadingKinds: this.expandedId === entry.source.bookSourceUrl ? this.loadingKinds : false,
                    onToggleExpand: () => { void this.toggleExpand(entry.source); },
                    onTop: () => { void this.topSource(entry.source.bookSourceUrl); },
                    onEdit: () => { this.onEditSource(entry.source.bookSourceUrl); },
                    onSearch: () => { this.onSearchSource(entry.source.bookSourceUrl, entry.source.bookSourceName); },
                    onLogin: () => { this.onLoginSource(entry.source.bookSourceUrl); },
                    onRefresh: () => { void this.refreshExploreKinds(entry.source); },
                    onDelete: () => { this.pendingDeleteUrl = entry.source.bookSourceUrl; }
                  })
                }
                .width('100%')
                .padding({ top: SOURCE_CARD_GAP / 2, bottom: SOURCE_CARD_GAP / 2 });
              } else {
                // 上游 `KindRow`：`Row(spacedBy 8dp)`，各项按 span 取权重，余量补 Spacer。
                Row({ space: SPACE_8 }) {
                  ForEach(entry.row, (span: ExploreKindSpan, spanIndex: number) => {
                    Column() {
                      ExploreKindItem({
                        kind: span.kind,
                        sourceUrl: entry.source.bookSourceUrl,
                        onOpenUrl: (kind: ExploreKind, url: string) => {
                          // 上游 `ExploreScreen.kt:236`：列表模式点 url 型分类交给宿主打开
                          // 独立的发现内容页，不在本页里翻页签。
                          this.openKindByUrl(kind, url);
                        },
                        onRefreshKinds: () => { void this.refreshExploreKinds(entry.source); },
                        onMessage: (text: string) => { this.onMessage(text); }
                      })
                    }
                    .layoutWeight(span.span);
                  }, (span: ExploreKindSpan, spanIndex: number): string => `${spanIndex}:${span.kind.title}`)

                  if (this.totalSpan(entry.row) < KIND_MAX_SPAN) {
                    Row().layoutWeight(KIND_MAX_SPAN - this.totalSpan(entry.row));
                  }
                }
                .width('100%')
                .padding({ top: SPACE_4, bottom: SPACE_4 })
                .alignItems(VerticalAlign.Top);
              }
            }
          }, (entry: ExploreListEntry) => entry.key)
        }
        .width('100%')
        .height('100%')
        // 上游 `adaptiveContentPadding(top = 顶栏高, bottom = 120.dp, horizontal = 16.dp)`。
        // 顶栏在本页之外，列表的 top 内距为 0；底部留 120 是给浮动元素与末行呼吸的。
        .padding({ left: SPACE_16, right: SPACE_16, bottom: LIST_BOTTOM_PADDING })
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
        .onScrollIndex((first: number) => { this.syncStickySource(first); });

        // 上游 `TopFloatingStickyItem(item = stickyHeaderSource)`：首可见条目属于哪个源，
        // 就在顶部浮出那个源的名字；点它滚回该源表头（`animateScrollToItem`）。
        if (this.stickySourceName().length > 0) {
          Row() {
            Text(this.stickySourceName())
              .fontSize(LABEL_MEDIUM_EMPHASIZED)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.themeColorTextPrimary)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis });
          }
          .constraintSize({ maxWidth: STICKY_MAX_WIDTH })
          .padding({ left: STICKY_PADDING_H, right: STICKY_PADDING_H,
            top: STICKY_PADDING_V, bottom: STICKY_PADDING_V })
          .borderRadius(STICKY_RADIUS)
          .backgroundColor(this.themeColorSurfaceTertiary)
          .margin({ left: STICKY_OFFSET_START, top: STICKY_OFFSET_TOP })
          .accessibilityText(this.stickySourceName())
          .onClick(() => { this.scrollToStickyHeader(); })
          // 上游 `enter = fadeIn() + slideInVertically { -it }`、`exit` 对称。
          .transition(TransitionEffect.OPACITY
            .combine(TransitionEffect.translate({ y: -STICKY_SLIDE }))
            .animation({ duration: STICKY_ANIMATION_MS, curve: Curve.FastOutSlowIn }));
        }
      }
      .width('100%')
      .layoutWeight(1)
      .align(Alignment.TopStart);
    }
  }

  /** 首个可见条目对应的书源名（上游 `stickyHeaderSource`）。 */
  private stickySourceName(): string {
    if (this.stickySourceUrl.length === 0) { return ''; }
    for (const entry of this.listRows) {
      if (entry.key === this.stickySourceUrl) { return entry.source.bookSourceName; }
    }
    return '';
  }

  /**
   * 列表首个可见条目变化时同步粘性标签。
   *
   * 上游 `ExploreScreen.kt:162-172` 只在首个可见项是 `KindRow`（分类行）时才返回所属书源，
   * 首个可见项是表头时返回 null —— 否则标签会浮在表头卡片上、把卡片文字压住。
   */
  private syncStickySource(firstVisibleIndex: number): void {
    if (firstVisibleIndex < 0 || firstVisibleIndex >= this.listRows.length) { return; }
    const entry = this.listRows[firstVisibleIndex];
    const next = entry.isHeader ? '' : entry.key;
    if (next !== this.stickySourceUrl) { this.stickySourceUrl = next; }
  }

  /** 点粘性标签回到该源表头（上游 `listState.animateScrollToItem(headerIndex)`）。 */
  private scrollToStickyHeader(): void {
    // 标签只在分类行上出现，所属书源要从分类行 key（`${sourceUrl}_${rowIndex}`）反查。
    const owner = this.stickySourceOwnerUrl();
    if (owner.length === 0) { return; }
    for (let index = 0; index < this.listRows.length; index++) {
      if (this.listRows[index].key === owner) {
        this.listScroller.scrollToIndex(index, true, ScrollAlign.START);
        return;
      }
    }
  }

  /** 粘性标签所属书源的 URL（分类行 key 是 `${sourceUrl}_${rowIndex}`，表头 key 是 sourceUrl）。 */
  private stickySourceOwnerUrl(): string {
    if (this.stickySourceUrl.length === 0) { return ''; }
    for (const entry of this.listRows) {
      if (entry.key === this.stickySourceUrl) { return entry.source.bookSourceUrl; }
    }
    return '';
  }

  /** 一行的 span 合计（`calculateExploreKindRows` 已把余量摊平，这里只做兜底）。 */
  private totalSpan(row: ExploreKindSpan[]): number {
    let total = 0;
    for (const span of row) { total += span.span; }
    return total;
  }

  /** 展开源的分类分行（上游 `calculateExploreKindRows(state.exploreKinds, 6)`）。 */
  private kindRows(): ExploreKindSpan[][] {
    return calculateExploreKindRows(this.expandedKinds, KIND_MAX_SPAN);
  }

  /**
   * 把「书源表头 + 展开的分类行」展平成一维列表，对齐上游 `buildExploreListItems`：
   * 每源先 push `Header(source)`；若该源正在展开且分类已加载，再 push 每行 `KindRow`。
   * key 与上游一致（表头用书源 URL，分类行用 `${sourceUrl}_${rowIndex}`）。
   */
  private listEntries(): ExploreListEntry[] {
    const entries: ExploreListEntry[] = [];
    for (const source of this.listSources()) {
      entries.push({
        key: source.bookSourceUrl,
        isHeader: true,
        source: source,
        rowIndex: 0,
        row: []
      });
      if (this.expandedId !== source.bookSourceUrl) { continue; }
      const rows = this.kindRows();
      for (let index = 0; index < rows.length; index++) {
        entries.push({
          key: `${source.bookSourceUrl}_${index}`,
          isHeader: false,
          source: source,
          rowIndex: index,
          row: rows[index]
        });
      }
    }
    return entries;
  }

  /** 重算展平列表并写回 `@State`（`@Watch` 回调，展开/收起与分类加载完成时触发）。 */
  private rebuildListEntries(): void {
    this.listRows = this.listEntries();
  }

  /**
   * 列表里点 url 型分类。
   *
   * 上游 `ExploreScreen.kt:236` 在列表模式里对 url 型分类调
   * `onOpenExploreShow(kind.title, listItem.sourceUrl, url)`，经
   * `MainNavGraph.kt:583` 推到独立的 `MainRouteExploreShow` 页；它**不是**在当前页里
   * 翻页签（翻页签是内容模式 `HorizontalPager` 自己的行为）。本地同样走回调交给宿主，
   * 由宿主打开 `ExploreShowRouteScreen`。
   */
  private openKindByUrl(kind: ExploreKind, url: string): void {
    this.onOpenExploreShow(kind.title, this.selectedSourceUrl, url);
  }

  // ── 两个 sheet 的内容 ─────────────────────────────────────────────────────

  /**
   * 书源选择面板，对齐上游 `feature/explore/ExploreSourceSelectSheet.kt`：
   * 布局模式开关（列表/网格）+ 网格列数步进器 → 搜索行 → 书源列表（选中即切换并关闭）。
   *
   * 布局那两行只在「有当前分类」时出现：上游 `showLayoutMode` 取当前分类页的
   * `ExploreShowViewModel`，没有当前分类时是 `null`，面板里 `AnimatedVisibility(layoutMode != null)`
   * 就把整行藏起来了（`ExploreMainRoute.kt:104-121`）。
   */
  @Builder
  sourceSheetContent() {
    Column() {
      if (this.currentKind() !== undefined) {
        // ① 布局模式行 + 列数步进器。
        //    上游 `ExploreSourceSelectSheet.kt:38-56`：
        //    `Row(spacedBy 8) { TinyClickableSettingItem(weight 1f, title = layout_mode,
        //      description = if(isGridMode) layout_mode_grid else layout_mode_list,
        //      imageVector = GridView, color = onSheetContent, onClick = onToggleLayout);
        //      AnimatedVisibility(isGridMode) { NormalCard(cornerRadius = 32, containerColor = onSheetContent,
        //        padding(bottom = 4)) { ValueStepper(padding 10, value = gridCount, range 1..10) } } }`
        Row({ space: SPACE_8 }) {
          TinyClickableSettingItem({
            title: Strings.get('layout_mode'),
            description: this.layoutMode === 1 ? '网格' : '列表',
            iconName: 'grid',
            cardColor: this.themeColorOnSheetContent,
            onItemClick: () => { void this.toggleLayoutMode(); }
          })
            .layoutWeight(1);

          if (this.layoutMode === 1) {
            // 上游 `NormalCard(cornerRadius = 32.dp, containerColor = onSheetContent)` 包 `ValueStepper(padding(10.dp))`。
            Row() {
              ValueStepper({
                value: this.gridCount,
                valueMin: EXPLORE_GRID_COUNT_MIN,
                valueMax: EXPLORE_GRID_COUNT_MAX,
                onValueChange: (value: number) => { void this.saveGridCount(value); }
              });
            }
            .padding(GRID_STEPPER_PADDING)
            .borderRadius(GRID_STEPPER_RADIUS)
            .backgroundColor(this.themeColorOnSheetContent)
            .margin({ bottom: SPACE_4 });
          }
        }
        .width('100%')
        .alignItems(VerticalAlign.Center);
      }

      // 上游 `Spacer(8.dp)`（在 `AnimatedVisibility` 之外，无条件存在）。
      Row().width('100%').height(SPACE_8);

      // ② 搜索行（上游 `SearchBar(placeholder = 选择发现书源, backgroundColor = onSheetContent)`）
      SearchBar({
        query: this.sourceSheetQuery,
        placeholder: Strings.get('explore_select_source'),
        showClear: this.sourceSheetQuery.length > 0,
        clearLabel: Strings.get('clear'),
        barColor: this.themeColorOnSheetContent,
        onQueryChange: (value: string) => { this.sourceSheetQuery = value; },
        onSearch: (value: string) => { this.sourceSheetQuery = value; },
        onClear: () => { this.sourceSheetQuery = ''; }
      });

      // 上游 `Spacer(12.dp)`。
      Row().width('100%').height(SPACE_12);

      // ③ 书源列表
      if (this.filteredSheetSources().length === 0) {
        // 上游 `Box(fillMaxWidth().padding(vertical = 24.dp), Center) { EmptyMessage(search_empty) }`。
        Row() {
          EmptyMessage({ message: Strings.get('search_empty'), isLoading: false })
        }
        .width('100%')
        .justifyContent(FlexAlign.Center)
        .padding({ top: 24, bottom: 24 });
      } else {
        List({ space: SPACE_8 }) {
          ForEach(this.filteredSheetSources(), (source: BookSource) => {
            ListItem() {
              // 上游 `SelectionItemCard(title = source.name, isSelected = source.url == selectedSourceUrl,
              //   containerColor = onSheetContent, selectedContainerColor = primaryContainer.copy(alpha = 0.32f))`
              // —— 注意上游不传 `inSelectionMode`，所以**不画勾选框**，选中只体现为底色。
              SelectionItemCard({
                title: source.bookSourceName,
                isSelected: source.bookSourceUrl === this.selectedSourceUrl,
                containerColor: this.themeColorOnSheetContent,
                selectedContainerColor: withAlphaHex(this.themeColorPrimaryContainer, SELECTED_CARD_ALPHA),
                onToggleSelection: () => {
                  this.activeSheet = DiscoverSheet.NONE;
                  void this.selectSource(source.bookSourceUrl);
                }
              })
            }
          }, (source: BookSource) => source.bookSourceUrl)
        }
        .width('100%')
        // 上游 `LazyColumn(Modifier.weight(1f, fill = false))` 在面板 `heightIn(max = 80%)` 之内。
        .constraintSize({ maxHeight: SHEET_LIST_MAX_HEIGHT })
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring);
      }
    }
    .width('100%')
    // 上游 `Column(fillMaxWidth().padding(start = 16, end = 16, bottom = 16))`——**没有 top 内距**。
    .padding({ left: SPACE_16, right: SPACE_16, bottom: SPACE_16 })
    .alignItems(HorizontalAlign.Start);
  }

  build() {
    Column() {
      if (!this.ready) {
        // 上游 `if (!state.ready) return`：偏好读完之前不画。
        LoadingProgress()
          .width(24)
          .height(24)
          .color(this.themeColorAccent)
          .layoutWeight(1);
      } else if (this.showContent) {
        // ── 内容模式顶栏 ──
        AppTopBar({
          title: '发现',
          subtitle: this.selectedSourceName(),
          actions: () => { this.contentActionsSlot() },
          hasBottomContent: this.loadableKinds().length > 0,
          bottomContentHeight: this.loadableKinds().length > 0 ? KIND_TAB_HEIGHT : 0,
          bottomContent: () => { this.kindTabsRow() }
        })
        this.contentArea()
      } else {
        // ── 列表模式顶栏 ──
        AppTopBar({
          title: '发现',
          subtitle: this.selectedGroup.length > 0 ? this.selectedGroup : '全部',
          actions: () => { this.listActionsSlot() },
          hasBottomContent: this.searchVisible,
          bottomContentHeight: this.searchVisible ? SEARCH_ROW_HEIGHT : 0,
          bottomContent: () => { this.searchRow() }
        })
        this.listArea()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent
      : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP])
    // 两个 sheet 必须合到一个 `bindSheet`：同一组件上挂多个 `bindSheet` 时 ArkUI 只认最后一个，
    // 书源选择面板会打不开。这里用 `activeSheet` 决定内容，与 `ExploreShowPage` 的做法一致。
    .bindSheet(this.activeSheet !== DiscoverSheet.NONE, this.sheetContent(), {
      // 分类面板的列表用 `layoutWeight(1)` 撑满剩余高度，`FIT_CONTENT` 下量不出高度、
      // 只会露出搜索行；书源面板是定高列表，仍用 `FIT_CONTENT`。上游两个面板都是
      // `AppModalBottomSheet`（默认中等高度），这里按内容性质分开取。
      height: this.activeSheet === DiscoverSheet.KIND ? SheetSize.MEDIUM : SheetSize.FIT_CONTENT,
      dragBar: true,
      showClose: false,
      backgroundColor: this.themeColorSurfaceTertiary,
      onDisappear: () => { this.activeSheet = DiscoverSheet.NONE; }
    })
    .bindContentCover(this.pendingDeleteUrl.length > 0, this.deleteConfirmContent(), {
      modalTransition: ModalTransition.NONE,
      onDisappear: () => { this.pendingDeleteUrl = ''; }
    })
  }

  /** 当前打开的面板内容（上游两个 `AppModalBottomSheet` 是并列的，本地用一个 sheet 分发）。 */
  @Builder
  sheetContent() {
    if (this.activeSheet === DiscoverSheet.SOURCE) {
      this.sourceSheetContent()
    } else if (this.activeSheet === DiscoverSheet.KIND) {
      this.kindSheetContent()
    }
  }

  /** 分类选择面板（复用 `ExploreKindSelectSheet`，单选）。 */
  @Builder
  kindSheetContent() {
    ExploreKindSelectSheet({
      sourceUrl: this.selectedSourceUrl,
      multiple: false,
      initialSelectedTitles: this.currentKind() === undefined ? [] : [this.currentKind()!.title],
      onSelected: (kinds: ExploreKind[]) => {
        this.activeSheet = DiscoverSheet.NONE;
        this.onKindPicked(kinds);
      },
      onDismissRequest: () => { this.activeSheet = DiscoverSheet.NONE; }
    })
  }

  /** 删除确认（上游 `AppAlertDialog(title = sure_del)`）。 */
  @Builder
  deleteConfirmContent() {
    Stack({ alignContent: Alignment.Center }) {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('#52000000')
        .accessibilityLevel('no').onClick(() => { this.pendingDeleteUrl = ''; });
      AppAlertDialog({
        title: Strings.get('sure_del'),
        text: '',
        confirmText: Strings.get('dialog_confirm'),
        dismissText: '取消',
        onConfirm: () => {
          const url = this.pendingDeleteUrl;
          this.pendingDeleteUrl = '';
          void this.deleteSource(url);
        },
        onDismiss: () => { this.pendingDeleteUrl = ''; }
      })
    }
    .width('100%')
    .height('100%')
  }
}
