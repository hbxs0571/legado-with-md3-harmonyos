import { AiChatPage as AiChatPageImpl } from './AiChatPage';
import { DURATION_FADE, HEADER_COLLAPSE_THRESHOLD, HEADER_EXPAND_THRESHOLD, SPACE_8 } from '../components/UiTokens';
/** “我的”菜单下与 Android 页面结构对应的二级页面。 */
import curves from '@ohos.curves';
import { bundleManager } from '@kit.AbilityKit';
import { pasteboard } from '@kit.BasicServicesKit';
import { fileIo, picker } from '@kit.CoreFileKit';
import { SourceHttp } from '../bookSource/SourceHttp';
import { AppLog } from '../lib/AppLog';
import { ImportTextSource } from '../data/model/ImportTextSource';
import { BookSourceImporter } from '../data/repository/BookSourceImporter';
import { BookSourceImportKeep } from '../data/repository/BookSourceRepository';
import { DictRule } from '../model/DictRule';
import { AppGlyph, AppGlyphName } from '../components/AppGlyph';
import { ReadRecordHeatmap } from '../components/ReadRecordHeatmap';
import { BookCover } from '../components/BookCover';
import { CollapsingSettingsHeader } from '../components/CollapsingSettingsHeader';
import { AppTopBar, TopBarBackButton, TopBarButton } from '../components/TopBar';
import { ThemeItemDivider } from '../components/ThemeItemDivider';
import {
  PROFILE_PAGE_SUBTITLE_SIZE,
  PROFILE_PAGE_TITLE_SIZE,
  PROFILE_ROW_DETAIL_SIZE,
  PROFILE_ROW_TITLE_SIZE,
  PROFILE_ROW_VERTICAL_PADDING
} from '../components/ProfileUiMetrics';
import { Book, BookChapter } from '../model/Book';
import { ProfileRoute } from '../model/ProfileRoute';
import { BookGroup } from '../model/BookGroup';
import { BookSource } from '../model/BookSource';
import { BookSourceRepository } from '../data/repository/BookSourceRepository';
import { BookGroupRepository } from '../data/repository/BookGroupRepository';
import { PrivateAccessRepository, isPrivateBook } from '../data/repository/PrivateAccessRepository';
import { BookCacheStat, CacheStatsRepository, cacheHasActiveDownload, cacheHasDownloadTask, cacheIsDownloading } from '../data/repository/CacheStatsRepository';
import { chapterStatusText, resolveChapterCacheStatusKey } from '../data/model/ChapterCacheStatus';
// 第十一表 A-1/A-2/A-5/A-7/A-8/A-9：把上游 ViewModel 的三层结构（单 UiState / 单 Intent 入口 / 单 Effect 出口）
// 与两个常量原样搬过来。`BookCacheChapterItem` 与上面 `ChapterCacheStatus` 里的同名接口字段不同
// （契约版 `downloadProgress: number = -1` 表示上游 `Float?` 的 null），用别名避免冲突。
import {
  BookCacheBookItem,
  BookCacheChapterItem as CacheContractChapterItem,
  BookCacheManageUiState,
  CacheManageIntent,
  cacheBookIntent,
  cacheChapterIntent,
  cacheDeleteChapterIntent,
  cacheManageIntent,
  buildCacheDownloadSummary,
  CACHE_DOWNLOAD_BATCH_SIZE,
  CACHE_STATUS_REFRESH_INTERVAL_MS
} from '../data/model/CacheManageContract';
import { BookRepository } from '../data/repository/BookRepository';
import { ChapterDownloadQueue } from '../bookSource/ChapterDownloadQueue';
import { LocalBookRestorePlanner } from '../data/model/LocalBookRestorePlanner';
import { ReplaceRule, replaceRuleRowKey } from '../model/ReplaceRule';
import { ReplaceRuleRepository } from '../data/repository/ReplaceRuleRepository';
import { CrashLogFile, CrashLogRepository } from '../data/repository/CrashLogRepository';
import { OtherSettingsRepository } from '../data/repository/OtherSettingsRepository';
import { ReadRecordDetail, ReadRecordSession, ReadRecordSummary, ReadTimeRecord } from '../model/ReadRecord';
import { ReadRecordRepository } from '../data/repository/ReadRecordRepository';
// 阅读记录页状态容器：页面只发 Intent、渲染 state、消费 Effect，取数/写库都在 VM。
import {
  ReadRecordDisplayMode,
  ReadRecordEffect,
  ReadRecordIntent,
  ReadRecordUiState,
  readRecordIntentClearRecords,
  readRecordIntentDeleteDetail,
  readRecordIntentDeleteRecord,
  readRecordIntentDeleteSession,
  readRecordIntentMergeRecords,
  readRecordIntentRepairDatabase,
  readRecordIntentRestoreDeleteConfirmation,
  readRecordIntentScanRepair,
  readRecordIntentSearch,
  readRecordIntentSelectDate,
  readRecordIntentSetDisplayMode,
  readRecordIntentSetEnabled,
  readRecordIntentSetSkipDeleteConfirm
} from '../domain/contract/ReadRecordContract';
import { ReadRecordViewModel } from '../viewmodel/ReadRecordViewModel';
import { TxtTocRule } from '../model/TxtTocRule';
import { TxtTocRuleRepository } from '../data/repository/TxtTocRuleRepository';
import { util } from '@kit.ArkTS';
import {
  BaseImportUiState,
  IMPORT_STATE_ERROR,
  IMPORT_STATE_LOADING,
  IMPORT_STATE_SUCCESS,
  ImportItemWrapper,
  ImportStatus,
  importStateIdle
} from '../domain/contract/UiStateBasics';
import {
  TxtTocRuleEffect,
  TxtTocRuleIntent,
  TxtTocRuleItemUi,
  TxtTocRuleUiState,
  emptyTxtTocRuleUiState,
  txtTocRuleIntentCancelImport,
  txtTocRuleIntentClearSelection,
  txtTocRuleIntentDeleteRule,
  txtTocRuleIntentDeleteSelection,
  txtTocRuleIntentDisableSelection,
  txtTocRuleIntentEnableSelection,
  txtTocRuleIntentExportSelection,
  txtTocRuleIntentImportBuiltInRules,
  txtTocRuleIntentImportSource,
  txtTocRuleIntentInvertSelection,
  txtTocRuleIntentMoveItem,
  txtTocRuleIntentSaveImportedRules,
  txtTocRuleIntentSaveRule,
  txtTocRuleIntentSaveSortOrder,
  txtTocRuleIntentSelectAll,
  txtTocRuleIntentSetRuleEnabled,
  txtTocRuleIntentSetSearchMode,
  txtTocRuleIntentSetSelection,
  txtTocRuleIntentToggleImportAll,
  txtTocRuleIntentToggleImportSelection,
  txtTocRuleIntentToggleSelection,
  txtTocRuleIntentUpdateSearchQuery,
  txtTocRuleIntentUploadSelection
} from '../domain/contract/TxtTocRuleContract';
import { TxtTocRuleViewModel } from '../viewmodel/TxtTocRuleViewModel';
import { HighlightTagRule } from '../model/HighlightTagRule';
import {
  HighlightTagRuleEffect,
  HighlightTagRuleIntent,
  HighlightTagRuleItemUi,
  HighlightTagRuleUiState,
  emptyHighlightTagRuleUiState,
  highlightTagRuleIntentCancelImport,
  highlightTagRuleIntentClearSelection,
  highlightTagRuleIntentCopyRule,
  highlightTagRuleIntentDeleteRule,
  highlightTagRuleIntentDeleteSelection,
  highlightTagRuleIntentDisableSelection,
  highlightTagRuleIntentEnableSelection,
  highlightTagRuleIntentExportSelection,
  highlightTagRuleIntentImportSource,
  highlightTagRuleIntentInvertSelection,
  highlightTagRuleIntentMoveItem,
  highlightTagRuleIntentSaveImportedRules,
  highlightTagRuleIntentSaveRule,
  highlightTagRuleIntentSaveSortOrder,
  highlightTagRuleIntentSelectAll,
  highlightTagRuleIntentSetRuleEnabled,
  highlightTagRuleIntentSetSearchMode,
  highlightTagRuleIntentSetSelection,
  highlightTagRuleIntentToggleImportAll,
  highlightTagRuleIntentToggleImportSelection,
  highlightTagRuleIntentToggleSelection,
  highlightTagRuleIntentUpdateImportItem,
  highlightTagRuleIntentUpdateSearchQuery,
  highlightTagRuleIntentUploadSelection
} from '../domain/contract/HighlightTagRuleContract';
import { HighlightTagRuleViewModel } from '../viewmodel/HighlightTagRuleViewModel';
import {
  DictRuleEffect,
  DictRuleIntent,
  DictRuleItemUi,
  DictRuleUiState,
  dictRuleIntentCancelImport,
  dictRuleIntentClearSelection,
  dictRuleIntentCopyRule,
  dictRuleIntentDeleteRule,
  dictRuleIntentDeleteSelection,
  dictRuleIntentDisableSelection,
  dictRuleIntentEnableSelection,
  dictRuleIntentExportSelection,
  dictRuleIntentImportSource,
  dictRuleIntentInvertSelection,
  dictRuleIntentMoveItem,
  dictRuleIntentSaveImportedRules,
  dictRuleIntentSaveRule,
  dictRuleIntentSaveSortOrder,
  dictRuleIntentSelectAll,
  dictRuleIntentSetRuleEnabled,
  dictRuleIntentSetSearchMode,
  dictRuleIntentSetSelection,
  dictRuleIntentToggleImportAll,
  dictRuleIntentToggleImportSelection,
  dictRuleIntentToggleSelection,
  dictRuleIntentUpdateImportItem,
  dictRuleIntentUpdateSearchQuery,
  dictRuleIntentUploadSelection,
  emptyDictRuleUiState
} from '../domain/contract/DictRuleContract';
import { DictRuleViewModel } from '../viewmodel/DictRuleViewModel';
import {
  ReplaceRuleEffect,
  ReplaceRuleIntent,
  ReplaceRuleItemUi,
  ReplaceRuleUiState,
  emptyReplaceRuleUiState,
  replaceRuleIsLoading,
  replaceRuleItemUiToEntity,
  replaceRuleIntentBottomSelectByIds,
  replaceRuleIntentCancelImport,
  replaceRuleIntentClearSelection,
  replaceRuleIntentDeleteGroup,
  replaceRuleIntentDeleteGroups,
  replaceRuleIntentDeleteRule,
  replaceRuleIntentDeleteSelection,
  replaceRuleIntentDisableSelection,
  replaceRuleIntentEnableSelection,
  replaceRuleIntentExportSelection,
  replaceRuleIntentImportSource,
  replaceRuleIntentInvertSelection,
  replaceRuleIntentMoveItem,
  replaceRuleIntentSaveImportedRules,
  replaceRuleIntentSaveSortOrder,
  replaceRuleIntentSelectAll,
  replaceRuleIntentSetGroup,
  replaceRuleIntentSetRuleEnabled,
  replaceRuleIntentSetSearchMode,
  replaceRuleIntentSetSortMode,
  replaceRuleIntentSetSelection,
  replaceRuleIntentToBottom,
  replaceRuleIntentToTop,
  replaceRuleIntentToggleImportAll,
  replaceRuleIntentToggleImportSelection,
  replaceRuleIntentToggleSelection,
  replaceRuleIntentTopSelectByIds,
  replaceRuleIntentUpdateImportItem,
  replaceRuleIntentUpGroup,
  replaceRuleIntentUpdateSearchQuery,
  replaceRuleIntentUploadSelection
} from '../domain/contract/ReplaceRuleContract';
import { ReplaceRuleViewModel } from '../viewmodel/ReplaceRuleViewModel';
import { UiMenuItem, UiMenuPanel } from '../components/UiMenu';
import { SourceCheckSheet, SourceCheckOptions } from '../components/booksource/SourceCheckSheet';
import { SourceCheckRunSheet } from '../components/booksource/SourceCheckRunSheet';
// 列表页 FAB 对齐上游 AppFloatingActionButton（56vp 圆角方形纯图标 + tooltip），与编辑页/调试页共用。
import { AppFab } from '../components/booksource/AppFab';
import {
  BookSourceCheckCoordinator, BookSourceCheckState, defaultCheckOptions
} from '../bookSource/BookSourceCheckCoordinator';
import { BookSourceCheckService } from '../background/BookSourceCheckService';
import { UiSwitchControl } from '../components/UiSwitchControl';
import { UiAction } from '../components/settings/UiAction';
import { BODY_LARGE, BODY_LARGE_LINE_HEIGHT, BODY_MEDIUM, BODY_SMALL, HEADLINE_LARGE, HEADLINE_MEDIUM, HEADLINE_SMALL, LABEL_LARGE, LABEL_LARGE_EMPHASIZED, LABEL_MEDIUM, LABEL_MEDIUM_EMPHASIZED, LABEL_SMALL, LABEL_SMALL_EMPHASIZED, TITLE_LARGE, TITLE_MEDIUM, TITLE_SMALL, TITLE_SMALL_EMPHASIZED } from '../components/typography/TypographyTokens';
import { SmallTonalIconButton } from '../components/booksource/SmallTonalIconButton';
// 替换净化列表行对齐上游 `card/SelectionItemCard.kt`：卡片 + 行尾编辑键都在这个文件里。
import { SelectionItemCard, SmallPlainIconButton } from '../components/booksource/SelectionItemCard';
import { FilledTooltipIconButton } from '../components/FilledTooltipIconButton';
// 分组 tab 对齐上游 `AppTabRow`（`ListScaffold.bottomContent` 里的那一行）。
import { AppTabRow } from '../components/AppTabRow';
// 第十一表 H-1/H-3/H-5：缓存页的两个删除确认框。上游 `BookCacheManageScreen.kt:651-685`
// 用的是 `AppAlertDialog`（Material3 `AlertDialog`：标题 `stringResource(R.string.delete)`、
// 取消在左描边、确认在右填充），本地 `showAlertDialog` 只能给系统样式，
// 按钮主次与标题都对不上，故改用与上游同形态的 `AppAlertDialog` 承载。
import { AppAlertDialog } from '../components/AppAlertDialog';
import { appContainer } from '../di/AppContainer';
import { MarkdownIntro } from '../components/MarkdownIntro';
import {
  AboutIntent, AboutSheetUpdateInfo, AboutUiState, UpdateMode, aboutIntentCheckUpdate,
  aboutIntentClearCrashLogs, aboutIntentCreateHeapDump, aboutIntentDismissDialog,
  aboutIntentDismissSheet, aboutIntentOpenUrl, aboutIntentReadCrashFile, aboutIntentSaveLog,
  aboutIntentShowCrashLogs, aboutIntentShowMdFile, aboutIntentStartDownload, emptyAboutUiState
} from '../domain/contract/AboutContract';
import { platformSupportedAbis } from '../platform/DeviceInfo';
import { Strings } from '../lib/Strings';
import { EffectScope } from '../lib/Effect';

/** 卡片式菜单的统一宽度，与书架页、详情页同口径。 */
const PROFILE_MENU_WIDTH: number = 260;
/** 上游 `AboutScreen.kt:151/157/178` 的仓库地址；本仓是鸿蒙移植，跟随更新检查的仓库。 */
const ABOUT_GITHUB_URL: string = 'https://github.com/hbxs0571/legado-with-md3-harmonyos';
/** 上游 `about_open_project_homepage`：项目主页与 GitHub 同址（上游两处也同址）。 */
const ABOUT_PROJECT_URL: string = ABOUT_GITHUB_URL;

/**
 * P4 书源行的派生数据：源本体 + 列表展示所需的三个派生字段。
 * 域名从 bookSourceUrl 解析，'#' 时按上游规则不显示。
 */
class SourceRow {
  source: BookSource;
  domain: string;
  hasLogin: boolean;
  hasExplore: boolean;
  exploreEnabled: boolean;
  /**
   * 校验结果文案。上游 BookSourceScreen.kt:653-684 的 supportingContent 里 group 与
   * checkMessage 是两行并列显示，且 checkMessage 是 UI 派生量（BookSourceViewModel.kt:215-232
   * 由 check.results[id].displayMessage() 现算，不是实体字段）——本地同口径，运行时派生。
   */
  checkMessage: string;

  constructor(source: BookSource, domain: string, hasLogin: boolean,
    hasExplore: boolean, exploreEnabled: boolean, checkMessage: string) {
    this.source = source;
    this.domain = domain;
    this.hasLogin = hasLogin;
    this.hasExplore = hasExplore;
    this.exploreEnabled = exploreEnabled;
    this.checkMessage = checkMessage;
  }
}

/**
 * 列表项联合：按域名分组时，在每组第一条数据行前插一个标题项。
 * 上游 BookSourceScreen.kt:594-605 用 contentType="domain-header" 区分两种 item；
 * LazyForEach 的 keyGenerator 必须逐项唯一，标题项用 "domain:" 前缀避免与书源 URL 冲突。
 */
interface DomainHeaderItem {
  kind: string;
  domain: string;
}

interface SourceDataItem {
  kind: string;
  row: SourceRow;
}

type BookSourceListItem = DomainHeaderItem | SourceDataItem;

// ArkTS 不支持 is 类型谓词（arkts-no-is），只返回 boolean，取值处用 as 强转。
function isDomainHeader(item: BookSourceListItem): boolean {
  return (item as DomainHeaderItem).kind === 'domain';
}

/** 书源列表的惰性数据源（904 条用 LazyForEach，本仓 CatalogPage:38 先例）。 */
class SourceDataSource implements IDataSource {
  private items: BookSourceListItem[] = [];
  private listeners: DataChangeListener[] = [];
  totalCount(): number { return this.items.length; }
  getData(index: number): BookSourceListItem { return this.items[index]; }
  registerDataChangeListener(listener: DataChangeListener): void {
    if (this.listeners.indexOf(listener) < 0) { this.listeners.push(listener); }
  }
  unregisterDataChangeListener(listener: DataChangeListener): void {
    const position = this.listeners.indexOf(listener);
    if (position >= 0) { this.listeners.splice(position, 1); }
  }
  setItems(items: BookSourceListItem[]): void {
    this.items = items;
    this.listeners.forEach((listener: DataChangeListener) => listener.onDataReloaded());
  }
}

/**
 * LazyForEach 的 key 生成器：把「会影响这一行渲染的字段」全部拼进去。
 * 只拼 bookSourceUrl 时，同一 URL 的行内容变了（启用发现、分组、校验文案、启用开关）
 * key 不变，LazyForEach 复用旧组件不重建，界面上表现为「点了没反应」。
 */
function ProfileSubPagesSourceKey(item: SourceDataItem): string {
  const row = item.row;
  return [
    row.source.bookSourceUrl,
    row.source.enabled ? '1' : '0',
    row.source.bookSourceName,
    row.source.bookSourceGroup ?? '',
    row.hasExplore ? '1' : '0',
    row.exploreEnabled ? '1' : '0',
    row.checkMessage
  ].join('|');
}

@Component
export struct BookSourceManagePage {
  @State moreMenuVisible: boolean = false;
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  /** M3 AlertDialog 的描边色（OutlinedButton / OutlinedTextField 用 outlineVariant）。 */
  @StorageProp('themeColorOutlineVariant') themeColorOutlineVariant: string = '#C4C6D0';
  /** filled Button 的文字色（onPrimary）。 */
  @StorageProp('themeColorOnPrimary') themeColorOnPrimary: string = '#FFFFFF';
  /** 选择底栏主按钮（FilledIconButton）的容器/内容色，上游取 secondaryContainer/onSecondaryContainer。 */
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#404A33';
  @StorageProp('themeColorOnSecondaryContainer') themeColorOnSecondaryContainer: string = '#DCE7C8';
  // 分组筛选项选中态用（上游 GroupFilterItem :1015-1029 的 primaryContainer / onPrimaryContainer）。
  @StorageProp('themeColorPrimaryContainer') themeColorPrimaryContainer: string = '#2B4B8C';
  @StorageProp('themeColorOnPrimaryContainer') themeColorOnPrimaryContainer: string = '#DCE3FF';
  /** 系统状态栏高度（vp），由 pages/Index.ets 的 publishAppTopInset() 广播；顶栏据此下移。 */
  @StorageProp('appTopInset') appTopInset: number = 0;
  /** 系统底部导航区高度（vp），由 pages/Index.ets 的 publishAppBottomInset() 广播；浮动工具栏据此上移。 */
  @StorageProp('appBottomInset') appBottomInset: number = 0;
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  /** 上游 SearchBar.kt:55 默认 backgroundColor = surfaceContainerLow，对应本地 themeColorSurfaceSecondary。 */
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#EDEEF2';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  onBack: () => void = () => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};
  @Prop groups: string[] = [];
  @State @Watch('onListInputChanged') selectedGroup: string = '';
  @State showSearch: boolean = false;
  @State @Watch('onListInputChanged') searchQuery: string = '';
  @State showGroupFilter: boolean = false;
  @State groupFilterQuery: string = '';
  /** 分组管理弹层（上游 GroupManageBottomSheet）。 */
  @State private groupManageVisible: boolean = false;
  /** 分组管理选择态：标题变「已选 N 个」、行首换选择框、底部出全选/删除两钮。 */
  @State private groupManageSelectionMode: boolean = false;
  @State private groupManageSelected: Set<string> = new Set<string>();
  /** 非空表示该分组行处于行内重命名展开态（上游 GroupItem 的 expanded）。 */
  @State private groupManageEditing: string = '';
  @State private groupManageEditText: string = '';
  @State @Watch('onListInputChanged') groupByDomain: boolean = false;
  @State @Watch('onListInputChanged') sortMode: string = '手动排序';
  @State @Watch('onListInputChanged') sortDescending: boolean = false;

  private onListInputChanged(): void {
    this.rebuildVisibleSources();
  }
  // P4：书源列表。allSources 是从仓储读出的全量，visibleSources 经搜索/筛选/排序后驱动列表。
  @State private allSources: BookSource[] = [];
  @State private visibleSourceRows: SourceRow[] = [];
  private sourceDataSource: SourceDataSource = new SourceDataSource();
  /** 多选模式与选中集合（按 bookSourceUrl）。 */
  @State private selectionMode: boolean = false;
  @State private selectedUrls: Set<string> = new Set<string>();
  @State private batchPanelVisible: boolean = false;
  /** 校验配置弹层：上游 CheckSourceBottomSheet（运行中改写草稿，确认后回到运行弹层）。 */
  @State private checkSheetVisible: boolean = false;
  /** 校验「运行」弹层：上游 CheckBookSourceSheet（关键字 + 设置/确认两个 action）。 */
  @State private checkRunSheetVisible: boolean = false;
  /** 校验草稿选项：上游 checkOptionsDraft。 */
  @State private checkOptions: SourceCheckOptions = defaultCheckOptions();
  /** 本次要校验的书源 URL：上游 checkSourceIds。 */
  @State private checkTargetUrls: string[] = [];
  /** 逐源校验结果文案：url → displayMessage，驱动行内 checkMessage。 */
  @State private checkMessages: Map<string, string> = new Map<string, string>();
  private sourceScroller: Scroller = new Scroller();
  /** 当前打开条目菜单的行。 */
  @State private menuRowUrl: string = '';
  /** 自定义源分组对话框：文本 + 「添加分组」开关（对齐上游 BookSourceImportGroupDialog）。 */
  @State private promptText: string = '';
  @State private promptAddGroup: boolean = true;
  private promptAction: (value: string, add: boolean) => void = (_value: string, _add: boolean) => {};
  private promptDialogBuilder: CustomBuilder | undefined = undefined;
  private promptDialogId: number = -1;
  /** 搜索跳转回调（P4 条目菜单「搜索」）。 */
  onOpenSourceSearch: (keyword: string, sourceUrl: string) => void = (_keyword: string, _sourceUrl: string) => {};
  /** 打开书源编辑页（P5）。sourceUrl 为空表示新建。 */
  onOpenSourceEdit: (sourceUrl: string) => void = (_sourceUrl: string) => {};
  /** 打开书源登录页（P9）。 */
  onOpenSourceLogin: (sourceUrl: string) => void = (_sourceUrl: string) => {};
  /** 打开书源调试页（P10）。 */
  onOpenSourceDebug: (sourceUrl: string) => void = (_sourceUrl: string) => {};
  /**
   * 带 URL 进来直接导入（上游 `BookSourceScreen.kt:92 initialImportUrl` +
   * `:102-103 LaunchedEffect(initialImportUrl) { initialImportUrl?.let {
   * viewModel.onIntent(BookSourceIntent.Import(it)) } }`）。
   *
   * 上游是 `LaunchedEffect(initialImportUrl)`——**key 一变就重跑**。本地原先只在
   * `aboutToAppear` 里读一次，于是「已经在本页时再次带 URL 进来」会被静默丢弃
   * （页面没重新出现，`aboutToAppear` 不会跑）。现由 `onDidBuild` 的 `EffectScope` 按 key 驱动。
   */
  @Prop initialImportUrl: string = '';
  onImportUrlConsumed: () => void = () => {};
  // P6 导入：保留项选择面板（网络导入另走 OnlineImportDialogContent 的居中对话框）。
  @State private importVisible: boolean = false;
  @State private importOnlineUrl: string = '';
  /** 网络导入对话框的 dialogId（系统 openCustomDialog 自管，-1 表示未打开）。 */
  private onlineImportDialogId: number = -1;
  private onlineImportBuilder: CustomBuilder | undefined = undefined;
  @State private keepName: boolean = false;
  @State private keepGroup: boolean = false;
  @State private keepEnabled: boolean = false;
  /** 待落库的解析结果；选完保留项后调 importRules。 */
  private pendingImportRules: BookSource[] = [];
  private pendingImportSkipped: number = 0;
  /** 本页的声明式副作用作用域（批11d）。 */
  private effects: EffectScope = new EffectScope();

  aboutToAppear(): void {
    this.reloadSources();
    BookSourceCheckCoordinator.subscribe(this.onCheckStateChanged);
  }

  /**
   * 对齐上游 `LaunchedEffect(initialImportUrl)`：key 是本页收到的 URL。
   *
   * 消费完调 `onImportUrlConsumed` 让宿主把 URL 清空，清空后 key 变回空串，
   * 副作用重跑一次但因 URL 为空直接返回——与上游 `initialImportUrl?.let {}` 的
   * 「消费一次」语义一致，且不会重复导入。
   */
  onDidBuild(): void {
    this.effects.declare('initialImportUrl', [this.initialImportUrl], () => {
      const url: string = this.initialImportUrl.trim();
      if (url.length === 0) {
        return undefined;
      }
      this.onImportUrlConsumed();
      this.importOnlineUrl = url;
      void this.importFromOnlineUrl();
      return undefined;
    });
    this.effects.sync();
  }

  aboutToDisappear(): void {
    this.effects.dispose();
    BookSourceCheckCoordinator.unsubscribe(this.onCheckStateChanged);
  }

  /**
   * 校验状态变化：把逐源 displayMessage 搬到 checkMessages，行上的 checkMessage 随之刷新。
   * 上游 BookSourceViewModel.kt:215-232 也是从 check.results 现算再拼进 uiState。
   */
  private onCheckStateChanged: (state: BookSourceCheckState) => void = (state: BookSourceCheckState): void => {
    this.checkMessages = BookSourceCheckCoordinator.messages();
    this.rebuildVisibleSources();
    // 全部跑完给一条汇总（上游 book_source_check_completed「校验完成，成功 %1$d，失败 %2$d」）。
    if (!state.isRunning && state.total > 0 && state.completed >= state.total) {
      let succeeded: number = 0;
      let failed: number = 0;
      state.results.forEach((result) => {
        if (result.status === 'Succeeded') succeeded += 1;
        else if (result.status === 'Failed') failed += 1;
      });
      this.onUnavailableAction('校验完成，成功 ' + succeeded + '，失败 ' + failed);
    }
  };

  /**
   * 开始校验：上游 BookSourceViewModel.kt:295-308 StartCheck。
   * 运行中再点只提示「正在校验书源,请稍后」（source_already_checking），不重复投递。
   */
  private async runCheck(keyword: string): Promise<void> {
    if (BookSourceCheckCoordinator.currentState().isRunning) {
      this.onUnavailableAction('正在校验书源,请稍后');
      return;
    }
    const targets: BookSource[] = [];
    for (const source of this.allSources) {
      if (this.checkTargetUrls.indexOf(source.bookSourceUrl) >= 0) targets.push(source);
    }
    if (targets.length === 0) return;
    this.onUnavailableAction('开始校验 ' + targets.length + ' 个书源');
    // 校验结束后要把失效分组 / 错误注释 / respondTime 写回库，Repository 需要 Context。
    const context = this.getUIContext().getHostContext();
    if (context !== undefined) {
      // 上游 `BookSourceViewModel.kt:295-308` 投的是 `BookSourceCheckService.start(context, ids, keyword)`，
      // 由前台 Service 持 PARTIAL_WAKE_LOCK 跑校验；本地对应 `background/BookSourceCheckService.ets`
      // （长时任务 + 通知），直接调协调器会跳过长时任务申请，锁屏后被挂起。
      await BookSourceCheckService.start(context, this.checkTargetUrls, keyword, this.checkOptions);
    } else {
      await BookSourceCheckCoordinator.check(this.checkTargetUrls, keyword, this.checkOptions, context);
    }
    // 写回发生在 check() 内部收尾，这里再读一次库，让分组筛选与行上副标题立刻反映新标记。
    await this.reloadSources();
  }

  /** 从仓储读全量书源，重建可见列表。 */
  private async reloadSources(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    await appContainer().bookSource.load(context);
    this.allSources = appContainer().bookSource.getAll();
    this.rebuildVisibleSources();
  }

  /** 把仓储改动（启停/排序/批量）整表写回并刷新可见列表。 */
  private async commitSources(next: BookSource[]): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    try {
      this.allSources = await appContainer().bookSource.save(context, next);
      this.rebuildVisibleSources();
    } catch (error) {
      this.onUnavailableAction('书源保存失败：' + (error instanceof Error ? error.message : String(error)));
    }
  }

  /** 域名：从 bookSourceUrl 取 host，'#' 与无协议头的不显示。 */
  private static domainOf(source: BookSource): string {
    const url = source.bookSourceUrl;
    if (url.length === 0 || url === '#') { return ''; }
    // ArkTS 无全局 URL 类，按字符串取协议后的 host（到第一个 / 或 ? 为止）。
    const scheme = url.indexOf('://');
    if (scheme < 0) { return ''; }
    const rest = url.substring(scheme + 3);
    const end = rest.search(/[/?#]/);
    return end < 0 ? rest : rest.substring(0, end);
  }

  /** 由全量 + 搜索词 + 分组筛选 + 排序，算出可见行。 */
  private rebuildVisibleSources(): void {
    const query = this.searchQuery.trim().toLowerCase();
    let list = this.allSources.filter((source: BookSource) => {
      if (query.length > 0 &&
        !source.bookSourceName.toLowerCase().includes(query) &&
        !source.bookSourceUrl.toLowerCase().includes(query)) { return false; }
      const group = source.bookSourceGroup ?? '';
      const selected = this.selectedGroup;
      if (selected.length === 0 || selected === '全部') { return true; }
      if (selected === '启用') { return source.enabled; }
      if (selected === '禁用') { return !source.enabled; }
      if (selected === '未分组') { return group.length === 0; }
      if (selected === '需要登录') {
        return (source.loginUrl ?? '').length > 0;
      }
      if (selected === '发现已启用') {
        return source.enabledExplore;
      }
      if (selected === '发现未启用') {
        return (source.exploreUrl ?? '').length > 0 && !source.enabledExplore;
      }
      return group === selected;
    });
    // 排序逐档照上游 BookSourceViewModel.kt:736-743 的 sortFor：
    // Name→bookSourceName、Url→bookSourceUrl、Weight→weight、Update→lastUpdateTime **降序**、
    // Respond→respondTime、Enable→enabled 降序再按名称、Default→customOrder；
    // 最后统一按 ascending 正/反序（本地 sortDescending 即 !ascending）。
    const desc = this.sortDescending ? -1 : 1;
    list = [...list].sort((a: BookSource, b: BookSource) => {
      let cmp = 0;
      if (this.sortMode === '名称排序') { cmp = a.bookSourceName.localeCompare(b.bookSourceName); }
      else if (this.sortMode === 'URL 排序') { cmp = a.bookSourceUrl.localeCompare(b.bookSourceUrl); }
      else if (this.sortMode === '按启用状态排序') {
        // 上游 compareByDescending { enabled }.thenBy { bookSourceName }
        cmp = Number(b.enabled) - Number(a.enabled);
        if (cmp === 0) { cmp = a.bookSourceName.localeCompare(b.bookSourceName); }
      } else if (this.sortMode === '按更新时间排序') {
        // 上游 compareByDescending { lastUpdateTime }
        cmp = b.lastUpdateTime - a.lastUpdateTime;
      } else if (this.sortMode === '按响应时间排序') {
        cmp = a.respondTime - b.respondTime;
      } else if (this.sortMode === '权重排序') {
        // 上游 BookSourceSort.Weight -> compareBy { it.weight }，不是 customOrder。
        cmp = a.weight - b.weight;
      } else { cmp = a.customOrder - b.customOrder; } // 手动排序 Default -> customOrder
      return cmp === 0 ? 0 : cmp * desc;
    });
    // 按域名分组：以 host 为主键再排一次（每行仍显示自己的域名列）。
    if (this.groupByDomain) {
      list = [...list].sort((a: BookSource, b: BookSource) =>
        BookSourceManagePage.domainOf(a).localeCompare(BookSourceManagePage.domainOf(b)));
    }
    const rows: SourceRow[] = [];
    const items: BookSourceListItem[] = [];
    let lastDomain: string | undefined = undefined;
    for (const source of list) {
      const domain = BookSourceManagePage.domainOf(source);
      const loginUrl = source.loginUrl ?? '';
      const exploreUrl = source.exploreUrl ?? '';
      // 上游 BookSource.kt:54 `var enabledExplore: Boolean = true`，实体列默认就是 true。
      const enabledExplore = source.enabledExplore;
      const checkMessage = this.checkMessages.get(source.bookSourceUrl) ?? '';
      const row = new SourceRow(source, domain, loginUrl.length > 0, exploreUrl.length > 0, enabledExplore, checkMessage);
      rows.push(row);
      // 上游 BookSourceScreen.kt:594：分组开启且本行域名与上一行不同，先插一个域名标题项。
      if (this.groupByDomain && domain !== lastDomain) {
        items.push({ kind: 'domain', domain: domain } as DomainHeaderItem);
        lastDomain = domain;
      }
      items.push({ kind: 'source', row: row } as SourceDataItem);
    }
    this.visibleSourceRows = rows;
    this.sourceDataSource.setItems(items);
  }

  // ---------- P4 条目与批量操作 ----------

  /** 只有手动排序、非按域名分组、非多选时才允许拖拽。 */
  private canReorder(): boolean {
    return this.sortMode === '手动排序' && !this.groupByDomain && !this.selectionMode;
  }

  /** 侧滑删/编辑按钮。 */
  @Builder
  private SourceSwipeEnd(row: SourceRow) {
    Row() {
      Text('删除').fontSize(LABEL_MEDIUM).fontColor('#FFFFFF').padding({ left: 16, right: 16 })
        .backgroundColor('#C62828').height('100%')
        .onClick(() => this.deleteSource(row.source))
    }
  }

  /**
   * 复制一条书源（ArkTS 禁对象展开，显式逐字段拷贝）。
   * 批1 结构对齐后 book_sources 是上游 33 列，逐字段复制必须写全，
   * 漏一个字段会在保存时被写成列默认值，等于静默丢数据。
   */
  private static cloneSource(item: BookSource): BookSource {
    return {
      bookSourceUrl: item.bookSourceUrl,
      bookSourceName: item.bookSourceName,
      bookSourceGroup: item.bookSourceGroup,
      bookSourceType: item.bookSourceType,
      bookUrlPattern: item.bookUrlPattern,
      customOrder: item.customOrder,
      enabled: item.enabled,
      enabledExplore: item.enabledExplore,
      jsLib: item.jsLib,
      enabledCookieJar: item.enabledCookieJar,
      concurrentRate: item.concurrentRate,
      header: item.header,
      loginUrl: item.loginUrl,
      loginUi: item.loginUi,
      loginCheckJs: item.loginCheckJs,
      coverDecodeJs: item.coverDecodeJs,
      bookSourceComment: item.bookSourceComment,
      variableComment: item.variableComment,
      lastUpdateTime: item.lastUpdateTime,
      respondTime: item.respondTime,
      weight: item.weight,
      exploreUrl: item.exploreUrl,
      exploreScreen: item.exploreScreen,
      ruleExplore: item.ruleExplore,
      searchUrl: item.searchUrl,
      ruleSearch: item.ruleSearch,
      ruleBookInfo: item.ruleBookInfo,
      ruleToc: item.ruleToc,
      ruleContent: item.ruleContent,
      ruleReview: item.ruleReview,
      eventListener: item.eventListener,
      customButton: item.customButton,
      homepageModules: item.homepageModules
    };
  }

  /** 切换单条启停，整表写回。 */
  private async toggleSource(source: BookSource, enabled: boolean): Promise<void> {
    const next = this.allSources.map((item: BookSource) => {
      if (item.bookSourceUrl !== source.bookSourceUrl) { return item; }
      const copy = BookSourceManagePage.cloneSource(item);
      copy.enabled = enabled;
      return copy;
    });
    await this.commitSources(next);
  }

  /** 置顶/置底：把 urls 里的行移到列表首尾，并按新顺序重排 customOrder。 */
  private async moveToEdge(urls: string[], toTop: boolean): Promise<void> {
    const moving = this.allSources.filter((item: BookSource) => urls.includes(item.bookSourceUrl));
    const rest = this.allSources.filter((item: BookSource) => !urls.includes(item.bookSourceUrl));
    const reordered: BookSource[] = [];
    if (toTop) {
      moving.forEach((item: BookSource) => reordered.push(item));
      rest.forEach((item: BookSource) => reordered.push(item));
    } else {
      rest.forEach((item: BookSource) => reordered.push(item));
      moving.forEach((item: BookSource) => reordered.push(item));
    }
    const next = reordered.map((item: BookSource, index: number) => {
      const copy = BookSourceManagePage.cloneSource(item);
      copy.customOrder = index + 1;
      return copy;
    });
    await this.commitSources(next);
  }

  /** 拖拽重排：from/to 是 visibleSourceRows 的下标，把该行对应源移到目标位置。 */
  private async onSourceMove(from: number, to: number): Promise<void> {
    const fromRow = this.visibleSourceRows[from];
    const toRow = this.visibleSourceRows[to];
    if (fromRow === undefined || toRow === undefined || from === to) { return; }
    const reordered = this.allSources.slice();
    const fromIndex = reordered.findIndex((item: BookSource) => item.bookSourceUrl === fromRow.source.bookSourceUrl);
    const toIndex = reordered.findIndex((item: BookSource) => item.bookSourceUrl === toRow.source.bookSourceUrl);
    if (fromIndex < 0 || toIndex < 0) { return; }
    const moved = reordered.splice(fromIndex, 1)[0];
    if (moved === undefined) { return; }
    reordered.splice(toIndex, 0, moved);
    const base = reordered.reduce((min: number, item: BookSource) => Math.min(min, item.customOrder), 0);
    const next = reordered.map((item: BookSource, index: number) => {
      const copy = BookSourceManagePage.cloneSource(item);
      copy.customOrder = base + index;
      return copy;
    });
    await this.commitSources(next);
  }

  /** 置顶/置底/开关/发现/分组的批量实现。 */
  private async setEnabledForSelection(enabled: boolean): Promise<void> {
    const next = this.allSources.map((item: BookSource) => {
      if (!this.selectedUrls.has(item.bookSourceUrl)) { return item; }
      const copy = BookSourceManagePage.cloneSource(item);
      copy.enabled = enabled;
      return copy;
    });
    await this.commitSources(next);
  }

  private async setExploreForSelection(enabled: boolean): Promise<void> {
    const next = this.allSources.map((item: BookSource) => {
      if (!this.selectedUrls.has(item.bookSourceUrl)) { return item; }
      const copy = BookSourceManagePage.cloneSource(item);
      copy.enabledExplore = enabled;
      return copy;
    });
    await this.commitSources(next);
  }

  private async setGroupForSelection(group: string, add: boolean): Promise<void> {
    const next = this.allSources.map((item: BookSource) => {
      if (!this.selectedUrls.has(item.bookSourceUrl)) { return item; }
      const groups = (item.bookSourceGroup ?? '').split(',').map((g: string) => g.trim()).filter((g: string) => g.length > 0);
      let result: string[];
      if (add) {
        result = groups.includes(group) ? groups.slice() : groups.concat([group]);
      } else {
        result = groups.filter((g: string) => g !== group);
      }
      const copy = BookSourceManagePage.cloneSource(item);
      copy.bookSourceGroup = result.join(',');
      return copy;
    });
    await this.commitSources(next);
  }

  /**
   * 重命名分组：对齐上游 BookSourceViewModel.kt:388-396 updateGroup ——
   * 逐条把 bookSourceGroup 拆成集合，删掉旧名、非空则加新名，再用 "," 拼回。
   */
  private async renameGroup(oldName: string, newName: string): Promise<void> {
    const target = newName.trim();
    if (target.length === 0) {
      this.onUnavailableAction('分组名称不能为空');
      return;
    }
    if (target === oldName) { return; }
    const next = this.allSources.map((item: BookSource) => {
      const groups = (item.bookSourceGroup ?? '')
        .split(/[,;，；]/).map((part: string) => part.trim()).filter((part: string) => part.length > 0);
      if (!groups.includes(oldName)) { return item; }
      const result = groups.filter((group: string) => group !== oldName);
      if (!result.includes(target)) { result.push(target); }
      const copy = BookSourceManagePage.cloneSource(item);
      copy.bookSourceGroup = result.join(',');
      return copy;
    });
    await this.commitSources(next);
    this.pruneGroupManageSelection();
  }

  /**
   * 分组集合变化后收缩选择集：上游 GroupManageBottomSheet.kt:74-81 在 groups 变化时做
   * `selectedGroups.intersect(groups.toSet())`，收缩后为空就退出选择态。改完分组名或删掉
   * 分组后，原先选中的名字可能已经不存在，不收缩会让「删除所选 (N)」计数与实际不符。
   */
  private pruneGroupManageSelection(): void {
    if (this.groupManageSelected.size === 0) { return; }
    const alive = new Set<string>(this.allGroupNames());
    const next = new Set<string>();
    this.groupManageSelected.forEach((name: string) => {
      if (alive.has(name)) { next.add(name); }
    });
    this.groupManageSelected = next;
    if (next.size === 0) { this.groupManageSelectionMode = false; }
  }

  /**
   * 删除若干分组：对齐上游 BookSourceViewModel.kt:398-413 deleteGroups ——
   * 一次把多个分组名从每条书源的分组集合里全部移除后写回。
   */
  private async deleteGroups(names: string[]): Promise<void> {
    if (names.length === 0) { return; }
    const toRemove = new Set<string>(names);
    const next = this.allSources.map((item: BookSource) => {
      const groups = (item.bookSourceGroup ?? '')
        .split(/[,;，；]/).map((part: string) => part.trim()).filter((part: string) => part.length > 0);
      if (groups.every((group: string) => !toRemove.has(group))) { return item; }
      const copy = BookSourceManagePage.cloneSource(item);
      copy.bookSourceGroup = groups.filter((group: string) => !toRemove.has(group)).join(',');
      return copy;
    });
    await this.commitSources(next);
    this.pruneGroupManageSelection();
  }

  /** 改某条的发现开关。 */
  private async toggleExplore(source: BookSource): Promise<void> {
    const next = this.allSources.map((item: BookSource) => {
      if (item.bookSourceUrl !== source.bookSourceUrl) { return item; }
      const copy = BookSourceManagePage.cloneSource(item);
      copy.enabledExplore = !source.enabledExplore;
      return copy;
    });
    await this.commitSources(next);
  }

  /** 删除一条（确认后）。 */
  private async deleteSource(source: BookSource): Promise<void> {
    const next = this.allSources.filter((item: BookSource) => item.bookSourceUrl !== source.bookSourceUrl);
    await this.commitSources(next);
  }

  /** 选中首尾之间的区间。 */
  private selectInterval(): void {
    const urls = this.visibleSourceRows.map((row: SourceRow) => row.source.bookSourceUrl);
    const selectedIndices: number[] = [];
    urls.forEach((url: string, index: number) => {
      if (this.selectedUrls.has(url)) { selectedIndices.push(index); }
    });
    if (selectedIndices.length === 0) { return; }
    const first = Math.min(...selectedIndices);
    const last = Math.max(...selectedIndices);
    const next = new Set<string>(this.selectedUrls);
    for (let i = first; i <= last; i++) { next.add(urls[i]); }
    this.selectedUrls = next;
  }

  /**
   * 全选：上游 SelectionBottomBar.kt:175-180 的 leadingContent 第一个按钮（SelectAll）。
   * 范围与「全选当前筛选结果」一致——只选用户眼前列表里的书源，不含被筛选掉的行。
   */
  private selectAllSources(): void {
    const next = new Set<string>(this.selectedUrls);
    this.visibleSourceRows.forEach((row: SourceRow) => next.add(row.source.bookSourceUrl));
    this.selectedUrls = next;
    // 选择态由选中集合是否为空决定（上游 inSelectionMode = selectedIds.isNotEmpty()）。
    this.selectionMode = next.size > 0;
  }

  /**
   * 反选：上游 SelectionBottomBar.kt:181-186 的 leadingContent 第二个按钮（Refresh）。
   * 在当前筛选结果内取差集，与列表范围保持一致。
   */
  private invertSelectionSources(): void {
    const next = new Set<string>();
    this.visibleSourceRows.forEach((row: SourceRow) => {
      const url = row.source.bookSourceUrl;
      if (!this.selectedUrls.has(url)) { next.add(url); }
    });
    this.selectedUrls = next;
    this.selectionMode = next.size > 0;
  }

  /**
   * 批量删除确认：上游 RuleListScaffold.kt:40-52 的 AppAlertDialog
   * （title=delete「删除」、text=sure_del「是否确认删除?」、confirm=ok、dismiss=cancel），
   * 确认后才真正删除所选书源。
   */
  private confirmDeleteSelection(): void {
    const count = this.selectedUrls.size;
    if (count === 0) { return; }
    this.getUIContext().showAlertDialog({
      title: '删除',
      message: Strings.get('sure_del'),
      autoCancel: true,
      primaryButton: {
        value: '确认',
        action: () => { this.deleteSelection(); }
      },
      secondaryButton: {
        value: '取消',
        fontColor: this.themeColorTextTertiary,
        action: () => {}
      }
    });
  }

  /** 删除所有选中书源，完成后退出多选。 */
  private async deleteSelection(): Promise<void> {
    const next = this.allSources.filter((item: BookSource) => !this.selectedUrls.has(item.bookSourceUrl));
    await this.commitSources(next);
    this.exitSelectionMode();
  }

  /** 批量导出为 JSON 文件。 */
  private async exportSelection(): Promise<void> {
    const selected = this.allSources.filter((item: BookSource) => this.selectedUrls.has(item.bookSourceUrl));
    if (selected.length === 0) { this.onUnavailableAction('请先选择要导出的书源'); return; }
    const text = appContainer().bookSource.exportRules(selected);
    try {
      const context = this.getUIContext().getHostContext();
      if (context === undefined) { return; }
      const file = fileIo.openSync(`${context.filesDir}/book_sources_export.json`,
        fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
      try { fileIo.writeSync(file.fd, text); } finally { fileIo.closeSync(file); }
      this.onUnavailableAction(`已导出 ${selected.length} 条书源到应用文件目录`);
    } catch (error) {
      this.onUnavailableAction('导出失败：' + (error instanceof Error ? error.message : String(error)));
    }
  }

  /** P6 本地导入：DocumentViewPicker 选 json/txt → 解析 → 导入选项对话框。 */
  private async importFromLocalFile(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    try {
      const options = new picker.DocumentSelectOptions();
      options.maxSelectNumber = 10;
      options.fileSuffixFilters = ['书源 JSON|.json', '文本文件|.txt'];
      const uris = await new picker.DocumentViewPicker(context).select(options);
      if (uris.length === 0) { return; }
      const texts: string[] = [];
      for (let i = 0; i < uris.length; i++) {
        // picker 返回 file uri，readTextSync 只认沙箱路径，先 copyFileSync 到 filesDir 再读。
        const tempPath = `${context.filesDir}/booksource-import-${Date.now()}-${i}.json`;
        try {
          const f = fileIo.openSync(uris[i], fileIo.OpenMode.READ_ONLY);
          try { fileIo.copyFileSync(f.fd, tempPath); } finally { fileIo.closeSync(f); }
          texts.push(fileIo.readTextSync(tempPath));
        } catch (_) { /* 单个文件读失败跳过，其余继续 */ }
        finally { if (fileIo.accessSync(tempPath)) { fileIo.unlinkSync(tempPath); } }
      }
      if (texts.length === 0) {
        this.onUnavailableAction('读取文件失败，未导入数据');
        return;
      }
      this.acceptImportText(texts.join('\n'));
    } catch (error) {
      this.onUnavailableAction('本地导入失败：' + (error instanceof Error ? error.message : String(error)));
    }
  }

  /** P6 网络导入：用 P2 的 HttpClient 拉文本 → 解析 → 导入选项对话框。 */
  private async importFromOnlineUrl(): Promise<void> {
    const url = this.importOnlineUrl.trim();
    if (url.length === 0) {
      this.onUnavailableAction('请输入书源订阅地址');
      return;
    }
    this.closeOnlineImportDialog();
    this.onUnavailableAction('正在从网络拉取书源…');
    try {
      const resp = await SourceHttp.getClient().execute({
        url: url, method: 'GET', headers: {}, useCookieJar: false
      });
      if (!resp.success || resp.statusCode < 200 || resp.statusCode >= 300) {
        this.onUnavailableAction(`网络导入失败：HTTP ${resp.statusCode} ${resp.error ?? ''}`);
        return;
      }
      this.acceptImportText(resp.body);
    } catch (error) {
      this.onUnavailableAction('网络导入失败：' + (error instanceof Error ? error.message : String(error)));
    }
  }

  /** P6 二维码导入：本机 SDK 无 ScanKit 声明（探针证据见任务计划），明确告知不可适配。 */
  private importFromQrcode(): void {
    this.onUnavailableAction('二维码导入：当前设备 SDK 未提供 @kit.ScanKit/startScanForResult 能力，暂无法适配，请用本地导入或在线导入');
  }

  /** 解析导入文本；有条目则打开保留项对话框，否则如实反馈。 */
  private acceptImportText(text: string): void {
    const parsed = BookSourceImporter.parse(text);
    if (parsed.rules.length === 0) {
      this.onUnavailableAction(`未解析到有效书源（跳过 ${parsed.skipped} 条），请检查文件格式`);
      return;
    }
    this.pendingImportRules = parsed.rules;
    this.pendingImportSkipped = parsed.skipped;
    this.keepName = false;
    this.keepGroup = false;
    this.keepEnabled = false;
    this.importVisible = true;
  }

  /** 用户确认保留项后真正落库。 */
  private async commitImport(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { this.importVisible = false; return; }
    const keep: BookSourceImportKeep = {
      keepName: this.keepName, keepGroup: this.keepGroup, keepEnabled: this.keepEnabled
    };
    try {
      const outcome = await appContainer().bookSource.importRules(context, this.pendingImportRules, keep);
      this.onUnavailableAction(`导入完成：新增 ${outcome.added}、更新 ${outcome.updated}、跳过 ${outcome.skipped + this.pendingImportSkipped}`);
      await this.reloadSources();
    } catch (error) {
      this.onUnavailableAction('导入失败：' + (error instanceof Error ? error.message : String(error)));
    }
    this.importVisible = false;
  }

  /** 导出全部书源到用户选择的文件（区别于选中导出的 exportSelection）。 */
  private async exportAllSources(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const all = appContainer().bookSource.getAll();
    if (all.length === 0) { this.onUnavailableAction('没有可导出的书源'); return; }
    const text = appContainer().bookSource.exportRules(all);
    try {
      const options = new picker.DocumentSaveOptions();
      options.newFileNames = ['bookSource.json'];
      const uris = await new picker.DocumentViewPicker(context).save(options);
      if (uris.length === 0) { return; }
      // 照 TxtTocRuleRepository:528-546：直接 writeSync 传字符串，勿先 encodeInto（模拟器会写出 0 字节）。
      const f = fileIo.openSync(uris[0], fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
      try { fileIo.writeSync(f.fd, text); } finally { fileIo.closeSync(f); }
      this.onUnavailableAction(`已导出 ${all.length} 条书源`);
    } catch (error) {
      this.onUnavailableAction('导出失败：' + (error instanceof Error ? error.message : String(error)));
    }
  }

  /** 条目菜单动作分发。 */
  private onSourceRowAction(key: string, row: SourceRow): void {
    const source = row.source;
    if (key === 'top' || key === 'bottom') {
      this.moveToEdge([source.bookSourceUrl], key === 'top');
    } else if (key === 'login') {
      this.onOpenSourceLogin(source.bookSourceUrl);
    } else if (key === 'search') {
      this.onOpenSourceSearch(source.bookSourceName, source.bookSourceUrl);
    } else if (key === 'edit') {
      this.onOpenSourceEdit(source.bookSourceUrl);
    } else if (key === 'debug') {
      this.onOpenSourceDebug(source.bookSourceUrl);
    } else if (key === 'delete') {
      this.deleteSource(source);
    } else if (key === 'explore') {
      this.toggleExplore(source);
    }
    this.menuRowUrl = '';
  }

  /** 批量动作完成后收起面板并退出多选，避免面板残留在已关闭多选的列表上。 */
  private exitSelectionMode(): void {
    this.batchPanelVisible = false;
    this.selectionMode = false;
    this.selectedUrls = new Set<string>();
  }

  /** 多选面板动作分发。面板与多选状态由这里统一收口，onClick 只做分发。 */
  private onBatchAction(key: string): void {
    if (key === 'enable') { this.setEnabledForSelection(true); this.exitSelectionMode(); }
    else if (key === 'disable') { this.setEnabledForSelection(false); this.exitSelectionMode(); }
    else if (key === 'explore_on') { this.setExploreForSelection(true); this.exitSelectionMode(); }
    else if (key === 'explore_off') { this.setExploreForSelection(false); this.exitSelectionMode(); }
    else if (key === 'group_add' || key === 'group_remove') {
      // 上游是一个「自定义源分组」对话框，带「添加分组」开关（initialAdd）。
      // 两个入口分别预置开关初值：添加=true、移除=false，用户仍可在对话框里切换。
      this.promptText = '';
      this.promptAddGroup = key === 'group_add';
      this.promptAction = (value: string, add: boolean) => { this.setGroupForSelection(value, add); };
      this.batchPanelVisible = false;
      this.openPromptDialog();
    } else if (key === 'top') { this.moveToEdge(Array.from(this.selectedUrls), true); this.exitSelectionMode(); }
    else if (key === 'bottom') { this.moveToEdge(Array.from(this.selectedUrls), false); this.exitSelectionMode(); }
    else if (key === 'interval') { this.selectInterval(); this.batchPanelVisible = false; }
    else if (key === 'check') {
      // 上游 BookSourceScreen.kt:513-518：先记下选中书源，再打开「运行」弹层
      // （CheckSheet.Run），并清空多选。配置弹层只从运行弹层的设置按钮进。
      this.batchPanelVisible = false;
      this.checkTargetUrls = Array.from(this.selectedUrls);
      this.exitSelectionMode();
      this.checkRunSheetVisible = true;
    }
    else if (key === 'export') { this.exportSelection(); this.exitSelectionMode(); }
  }

  @Builder
  private MoreMenu() {
    UiMenuPanel({
      items: this.srcMoreItems(),
      panelWidth: PROFILE_MENU_WIDTH,
      onSelect: (key: string) => { this.moreMenuVisible = false; this.onSrcMoreSelect(key); }
    })
  }

  /**
   * 更多菜单：逐项照抄上游 BookSourceScreen.kt:528-581 的 dropDownMenuContent 顺序与文案。
   * 上游共 5 项功能 + PillDivider + 8 项排序，无「导出全部」（上游导出只在批量选择里，:519-522）。
   * 文案取自 values-zh-rCN/strings.xml：网络导入/按域名分组显示/智能排序/地址排序/
   * 更新时间排序/响应时间排序/是否启用/反序。
   */
  private srcMoreItems(): UiMenuItem[] {
    return [
      { key: 'groups', title: '分组管理' },
      { key: 'import_local', title: Strings.get('import_local') },
      { key: 'import_qrcode', title: Strings.get('import_by_qr_code') },
      { key: 'import_online', title: '网络导入' },
      // 上游是「固定文案 + isSelected」，不是切换文案。
      { key: 'group_by_domain', title: Strings.get('group_sources_by_domain'), selected: this.groupByDomain },
      // 对齐上游 PillDivider()（:555）：插在功能项与排序项之间。
      { key: 'divider', title: '', divider: true },
      { key: 'sort_manual', title: '手动排序', selected: this.sortMode === '手动排序' },
      { key: 'sort_weight', title: '智能排序', selected: this.sortMode === '权重排序' },
      { key: 'sort_name', title: '名称排序', selected: this.sortMode === '名称排序' },
      { key: 'sort_url', title: '地址排序', selected: this.sortMode === 'URL 排序' },
      { key: 'sort_update', title: '更新时间排序', selected: this.sortMode === '按更新时间排序' },
      { key: 'sort_response', title: '响应时间排序', selected: this.sortMode === '按响应时间排序' },
      { key: 'sort_enabled', title: '是否启用', selected: this.sortMode === '按启用状态排序' },
      // 上游 isSelected = !state.sortAscending，本地 sortDescending 即降序。
      { key: 'descending', title: Strings.get('sort_desc'), selected: this.sortDescending }
    ];
  }

  private onSrcMoreSelect(key: string): void {
    // 分隔线项不可点（UiMenuPanel 里也只画线），这里兜底忽略。
    if (key === 'divider') {
      return;
    } else if (key === 'groups') {
      // 上游 BookSourceScreen.kt:529-531：分组管理打开 GroupManageBottomSheet。
      this.groupManageSelected = new Set<string>();
      this.groupManageSelectionMode = false;
      this.groupManageEditing = '';
      this.groupManageVisible = true;
    } else if (key === 'import_local') {
      this.importFromLocalFile();
    } else if (key === 'import_qrcode') {
      this.importFromQrcode();
    } else if (key === 'import_online') {
      this.importOnlineUrl = '';
      this.openOnlineImportDialog();
    } else if (key === 'group_by_domain') {
      this.groupByDomain = !this.groupByDomain;
    } else if (key === 'sort_manual') {
      this.sortMode = '手动排序';
    } else if (key === 'sort_weight') {
      this.sortMode = '权重排序';
    } else if (key === 'sort_name') {
      this.sortMode = Strings.get('sort_by_name');
    } else if (key === 'sort_url') {
      this.sortMode = 'URL 排序';
    } else if (key === 'sort_update') {
      this.sortMode = '按更新时间排序';
    } else if (key === 'sort_response') {
      this.sortMode = '按响应时间排序';
    } else if (key === 'sort_enabled') {
      this.sortMode = '按启用状态排序';
    } else if (key === 'descending') {
      this.sortDescending = !this.sortDescending;
    }
  }

  // ---------- P4 UI Builders ----------

  /** 两个面板（分组筛选、导入）合并到一个 bindSheet 的内容。 */
  @Builder
  private SourceSheetContent() {
    if (this.importVisible) {
      this.ImportDialog()
    } else if (this.showGroupFilter) {
      this.GroupFilterSheet()
    } else if (this.groupManageVisible) {
      this.GroupManageSheet()
    }
    // 批量菜单改挂 SelectionBottomBar 的 MoreVert bindPopup（见 build 里的浮动工具栏），不再占这个 bindSheet。
    // 自定义源分组对话框改用系统 openCustomDialog（见 PromptDialogContent），也不占这个 bindSheet。
  }

  /**
   * 分组管理弹层：照上游 GroupManageBottomSheet.kt:52-251。
   * 标题在「分组管理」与「已选 N 个」之间切换；选择态左侧换 Close、右侧换全选；
   * 非选择态右侧是 Checklist 图标（进入选择态）。每行是 GlassCard 形态的可展开项：
   * 尾部编辑/删除两个图标，点编辑展开行内输入框 + 确认按钮。
   */
  @Builder
  private GroupManageSheet() {
    Column() {
      // 头部：左 action（选择态才有 Close）+ 居中标题 + 右 action（Checklist / SelectAll）。
      Row() {
        if (this.groupManageSelectionMode) {
          Stack({ alignContent: Alignment.Center }) {
            AppGlyph({ name: 'profileClose', glyphSize: 20, tint: this.themeColorTextSecondary })
          }.width(56).height(40)
            .accessibilityText(Strings.get('cancel'))
            .onClick(() => {
              this.groupManageSelectionMode = false;
              this.groupManageSelected = new Set<string>();
            })
        } else {
          Blank().width(56)
        }
        Text(this.groupManageSelectionMode ? `已选 ${this.groupManageSelected.size} 个` : '分组管理')
          .fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary)
          .textAlign(TextAlign.Center).layoutWeight(1).maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        if (this.groupManageSelectionMode) {
          Stack({ alignContent: Alignment.Center }) {
            AppGlyph({ name: 'selectAll', glyphSize: 20, tint: this.themeColorAccent })
          }.width(56).height(40)
            .accessibilityText(this.groupManageSelected.size === this.allGroupNames().length && this.allGroupNames().length > 0 ? Strings.get('deselect_all') : Strings.get('select_all'))
            .onClick(() => {
              const all = this.allGroupNames();
              this.groupManageSelected = this.groupManageSelected.size === all.length
                ? new Set<string>() : new Set<string>(all);
            })
        } else if (this.allGroupNames().length > 0) {
          Stack({ alignContent: Alignment.Center }) {
            AppGlyph({ name: 'list', glyphSize: 20, tint: this.themeColorAccent })
          }.width(56).height(40)
            .accessibilityText(Strings.get('selection_mode'))
            .onClick(() => { this.groupManageSelectionMode = true; })
        } else {
          Blank().width(56)
        }
      }.width('100%').padding({ top: 20, bottom: 16 })
      Scroll() {
        Column() {
          ForEach(this.allGroupNames(), (group: string) => {
            Column() {
              Row() {
                if (this.groupManageSelectionMode) {
                  // 选择态行首是 M3 Checkbox（上游 AppCheckbox），行尾不再出编辑/删除。
                  Row().width(20).height(20).borderRadius(2)
                    .border({ width: this.groupManageSelected.has(group) ? 0 : 2, color: this.themeColorTextSecondary })
                    .backgroundColor(this.groupManageSelected.has(group) ? this.themeColorAccent : Color.Transparent)
                    .margin({ right: 12 })
                  if (this.groupManageSelected.has(group)) {
                    AppGlyph({ name: 'profileCheck', glyphSize: 14, tint: this.themeColorOnPrimary })
                      .margin({ right: -26, left: 3 })
                  }
                }
                Text(group).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
                  .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).layoutWeight(1)
                if (!this.groupManageSelectionMode) {
                  AppGlyph({ name: 'edit', glyphSize: 18, tint: this.themeColorTextSecondary })
                    .margin({ left: 8 })
                    .accessibilityText(Strings.get('edit'))
                    .onClick(() => {
                      if (this.groupManageEditing === group) {
                        this.groupManageEditing = '';
                        this.groupManageEditText = '';
                      } else {
                        this.groupManageEditing = group;
                        this.groupManageEditText = group;
                      }
                    })
                  AppGlyph({ name: 'delete', glyphSize: 18, tint: this.themeColorTextSecondary })
                    .margin({ left: 12 })
                    .accessibilityText(Strings.get('delete'))
                    .onClick(() => this.confirmDeleteGroup(group))
                }
              }.width('100%').alignItems(VerticalAlign.Center)
              if (!this.groupManageSelectionMode && this.groupManageEditing === group) {
                TextInput({ text: this.groupManageEditText, placeholder: Strings.get('edit') })
                  .fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
                  .placeholderColor(this.themeColorTextTertiary)
                  .height(48).width('100%').margin({ top: 8 })
                  .backgroundColor(this.themeColorSurfacePrimary).borderRadius(4)
                  .padding({ left: 12, right: 12 })
                  .onChange((value: string) => { this.groupManageEditText = value; })
                Row() {
                  Blank().layoutWeight(1)
                  Row() {
                    AppGlyph({ name: 'profileCheck', glyphSize: 16, tint: this.themeColorAccent })
                    Text('确认').fontSize(LABEL_LARGE).fontColor(this.themeColorAccent).margin({ left: 4 })
                  }.padding({ left: 8, right: 8, top: 6, bottom: 6 })
                    .onClick(async () => {
                      await this.renameGroup(group, this.groupManageEditText);
                      this.groupManageEditing = '';
                      this.groupManageEditText = '';
                    })
                }.width('100%').margin({ top: 4 })
              }
            }.width('100%').alignItems(HorizontalAlign.Start)
              .padding({ left: 16, right: 16, top: 13, bottom: 13 })
              .backgroundColor(this.groupManageSelectionMode && this.groupManageSelected.has(group)
                ? this.themeColorSecondaryContainer : this.themeColorSurfacePrimary)
              .borderRadius(12).margin({ bottom: 8 })
              .accessibilityText(this.groupManageSelectionMode
                ? group + (this.groupManageSelected.has(group) ? '，已选择' : '，未选择') : group)
              .onClick(() => {
                if (!this.groupManageSelectionMode) { return; }
                const next = new Set<string>(this.groupManageSelected);
                if (next.has(group)) { next.delete(group); } else { next.add(group); }
                this.groupManageSelected = next;
              })
              .gesture(LongPressGesture().onAction(() => {
                if (!this.groupManageSelectionMode) {
                  this.groupManageSelectionMode = true;
                  this.groupManageSelected = new Set<string>([group]);
                }
              }))
          }, (group: string) => group)
          // 选择态底部：全选/全不选 + 删除所选（上游 GroupManageBottomSheet.kt:209-249）。
          if (this.groupManageSelectionMode) {
            Row({ space: 8 }) {
              Row() {
                AppGlyph({ name: 'selectAll', glyphSize: 18, tint: this.themeColorAccent })
                Text(this.groupManageSelected.size === this.allGroupNames().length && this.allGroupNames().length > 0 ? '全不选' : '全选')
                  .fontSize(LABEL_LARGE).fontColor(this.themeColorAccent).margin({ left: 4 })
              }.layoutWeight(1).height(40).justifyContent(FlexAlign.Center)
                .border({ width: 1, color: this.themeColorOutlineVariant }).borderRadius(20)
                .onClick(() => {
                  const all = this.allGroupNames();
                  this.groupManageSelected = this.groupManageSelected.size === all.length
                    ? new Set<string>() : new Set<string>(all);
                })
              Row() {
                AppGlyph({ name: 'delete', glyphSize: 18, tint: this.groupManageSelected.size > 0 ? this.themeColorOnSecondaryContainer : this.themeColorTextTertiary })
                Text(this.groupManageSelected.size > 0 ? `删除所选 (${this.groupManageSelected.size})` : Strings.get('del_select'))
                  .fontSize(LABEL_LARGE)
                  .fontColor(this.groupManageSelected.size > 0 ? this.themeColorOnSecondaryContainer : this.themeColorTextTertiary)
                  .margin({ left: 4 })
              }.layoutWeight(1).height(40).justifyContent(FlexAlign.Center)
                .backgroundColor(this.groupManageSelected.size > 0 ? this.themeColorSecondaryContainer : Color.Transparent)
                .borderRadius(20)
                .onClick(() => {
                  if (this.groupManageSelected.size === 0) { return; }
                  this.confirmDeleteGroups();
                })
            }.width('100%').margin({ top: 8 })
          }
        }.width('100%').padding({ bottom: 8 })
      }.constraintSize({ maxHeight: 640 }).scrollBar(BarState.Auto)
    }.width('100%').padding({ left: 16, right: 16 })
  }

  /** 单个分组删除确认（上游 GroupManageBottomSheet.kt:88-100）。 */
  private confirmDeleteGroup(group: string): void {
    this.getUIContext().showAlertDialog({
      title: '删除',
      message: Strings.get('sure_del'),
      autoCancel: true,
      primaryButton: {
        value: '确认',
        action: async () => {
          await this.deleteGroups([group]);
          this.groupManageEditing = '';
        }
      },
      secondaryButton: {
        value: '取消',
        fontColor: this.themeColorTextTertiary,
        action: () => {}
      }
    });
  }

  /** 批量删除确认（上游 GroupManageBottomSheet.kt:102-121）。 */
  private confirmDeleteGroups(): void {
    const names: string[] = [];
    this.groupManageSelected.forEach((name: string) => names.push(name));
    this.getUIContext().showAlertDialog({
      title: '删除',
      message: Strings.get('sure_del'),
      autoCancel: true,
      primaryButton: {
        value: '确认',
        action: async () => {
          await this.deleteGroups(names);
          this.groupManageSelected = new Set<string>();
          this.groupManageSelectionMode = false;
        }
      },
      secondaryButton: {
        value: '取消',
        fontColor: this.themeColorTextTertiary,
        action: () => {}
      }
    });
  }

  /**
   * 域名分组标题：照抄上游 BookSourceScreen.kt:595-604 的
   * titleSmall + colorScheme.primary + padding(horizontal=16.dp, vertical=8.dp) + semantics{heading()}。
   * ArkUI SDK 无 accessibilityHeading 属性（声明文件零命中），故以文本本身作为无障碍标题朗读。
   */
  @Builder
  private DomainHeaderView(domain: string) {
    Text(domain)
      .fontSize(TITLE_SMALL)
      .fontColor(this.themeColorAccent)
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 8 })
      // 上游 BookSourceScreen.kt:600-603 是 `.semantics { heading() }`（读屏可跳转的标题节点）。
      // ArkUI 的 AccessibilityRoleType（common.d.ts:1961 起）没有 HEADING 项，accessibilityRole
      // 无法表达 heading 语义；这里只能用「整块作为一个可读节点 + 强制可见」尽量接近，
      // 读屏不会把它当标题跳转。属平台能力差距，已记入报告。
      .accessibilityGroup(true)
      .accessibilityLevel('yes')
      .accessibilityText(domain)
  }

  /**
   * 行无障碍摘要：逐项照抄上游 BookSourceScreen.kt:625-633 的 listOfNotNull 顺序——
   * name / domain(!="#" 才取) / group / enabledState / discoveryState / checkMessage / reorderHint，
   * 去空后用 ", " 连接（Kotlin joinToString() 默认分隔符）。
   * 本地 SourceRow 无 checkMessage 字段，该项跳过（不改数据层，见报告「没做」）。
   */
  private rowAccessibilitySummary(row: SourceRow): string {
    const name = row.source.bookSourceName;
    const domain = row.domain === '#' ? '' : row.domain;
    const group = row.source.bookSourceGroup ?? '';
    const enabledState = row.source.enabled ? '已启用' : Strings.get('disabled');
    const discoveryState = row.hasExplore ? (row.exploreEnabled ? '已启用发现' : Strings.get('disabled_explore')) : '';
    const reorderHint = this.canReorder() ? '长按并拖动可排序' : '';
    // 上游 :625-633 的 listOfNotNull 顺序里 checkMessage 在 discoveryState 之后、reorderHint 之前。
    return [name, domain, group, enabledState, discoveryState, row.checkMessage, reorderHint]
      .filter((part: string) => part.length > 0)
      .join(', ');
  }

  /** 条目行：书名、域名、分组、发现态圆点、启停开关；长按进多选。 */
  @Builder
  private SourceRowView(row: SourceRow, index: number) {
    Row() {
      if (this.selectionMode) {
        // 上游 SelectionItemCard.kt:160-183 的选择框是 AppCheckbox，其 M3 分支（AppCheckbox.kt:39-44）
        // 直接用 androidx.compose.material3.Checkbox：20dp 方形容器、圆角 2dp、未选 2dp onSurfaceVariant 边框、
        // 选中填 primary 且勾为 onPrimary。本地此前自绘成圆形（圆角 10、1.5dp 边框、勾用 textPrimary），形状与色位都不对。
        Stack({ alignContent: Alignment.Center }) {
          Row().width(20).height(20).borderRadius(2)
            .border({
              width: this.selectedUrls.has(row.source.bookSourceUrl) ? 0 : 2,
              color: this.themeColorTextSecondary
            })
            .backgroundColor(this.selectedUrls.has(row.source.bookSourceUrl) ? this.themeColorAccent : Color.Transparent)
          if (this.selectedUrls.has(row.source.bookSourceUrl)) {
            AppGlyph({ name: 'profileCheck', glyphSize: 14, tint: this.themeColorOnPrimary })
          }
        }.width(24).margin({ right: 10 })
          .accessibilityChecked(this.selectedUrls.has(row.source.bookSourceUrl))
          .accessibilityText('选择 ' + (row.source.bookSourceName.length > 0 ? row.source.bookSourceName : row.source.bookSourceUrl))
          .onClick(() => {
            const next = new Set<string>(this.selectedUrls);
            if (next.has(row.source.bookSourceUrl)) { next.delete(row.source.bookSourceUrl); }
            else { next.add(row.source.bookSourceUrl); }
            this.selectedUrls = next;
            // 上游 inSelectionMode = selectedIds.isNotEmpty()：取消最后一个选中项即退出选择态。
            this.selectionMode = next.size > 0;
          })
      }
      Column() {
        Row() {
          // 上游 SelectionItemCard.kt:191/226 行标题用 LegadoTheme.typography.titleSmall；
          // Typography.kt:30 里 titleSmall = miuixStyles.subtitle「14.sp, Bold」，即字号 14 且加粗。
          // 本地此前用 TITLE_MEDIUM(16) 且无字重，两处都不对。
          Text(row.source.bookSourceName.length > 0 ? row.source.bookSourceName : row.source.bookSourceUrl)
            .fontSize(TITLE_SMALL).fontWeight(FontWeight.Bold).fontColor(this.themeColorTextPrimary).maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis }).layoutWeight(1)
        }.width('100%')
        // 上游 BookSourceScreen.kt:653-684 supportingContent：Row(spacedBy6) 首位是 DiscoveryIndicator，
        // 其后 Column 竖排 group 与 checkMessage；渲染条件是 group/checkMessage/hasExploreUrl 任一非空。
        // 上游行内**不显示域名**（域名只用于 groupByDomain 的分组头），故本地也不画。
        // 圆点颜色直接取上游 colors_material_design.xml 的 md_green_500(#4CAF50) / md_red_400(#EF5350)
        // （:826-838 绿=已启用发现 / 红=已禁用发现），本地同名资源见 resources/*/element/color.json。
        if ((row.source.bookSourceGroup ?? '').length > 0 || row.hasExplore || row.checkMessage.length > 0) {
          Row({ space: 6 }) {
            if (row.hasExplore) {
              Row().width(8).height(8).borderRadius(4)
                .backgroundColor(row.exploreEnabled ? $r('app.color.md_green_500') : $r('app.color.md_red_400'))
                .accessibilityText(row.exploreEnabled ? Strings.get('enabled_explore') : Strings.get('disabled_explore'))
            }
            Column() {
              if ((row.source.bookSourceGroup ?? '').length > 0) {
                Text(row.source.bookSourceGroup as string).fontSize(BODY_SMALL)
                  .fontColor(this.themeColorTextTertiary).maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
              }
              // 上游 :673-678 checkMessage 与 group 并列、同为 bodySmall：校验结果文案常驻行上。
              if (row.checkMessage.length > 0) {
                Text(row.checkMessage).fontSize(BODY_SMALL).fontColor(this.themeColorTextTertiary)
                  .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
                  .width('100%')
              }
            }.alignItems(HorizontalAlign.Start).layoutWeight(1)
          }.width('100%').alignItems(VerticalAlign.Center).margin({ top: 5 })
        }
      }.alignItems(HorizontalAlign.Start).layoutWeight(1)
      // 上游 SelectionItemCardContent 的右侧 Row 是 `spacedBy(8) + padding(end = 8.dp)`
      // （SelectionItemCard.kt:240-247），本地此前是左侧逐个 margin left 4，累计间距不等。
      Row({ space: 8 }) {
        UiSwitchControl({ checked: row.source.enabled, interactive: false, scaleValue: 0.8 })
          .onClick(() => this.toggleSource(row.source, !row.source.enabled))
        // 上游 BookSourceScreen.kt:700-704 行尾编辑快捷按钮，点击复用已有 edit 分发。
        Stack({ alignContent: Alignment.Center }) {
          AppGlyph({ name: 'edit', glyphSize: 18, tint: this.themeColorTextTertiary })
        }.width(40).height(40)
          .accessibilityText(Strings.get('edit'))
          .onClick(() => this.onSourceRowAction('edit', row))
        AppGlyph({ name: 'more', glyphSize: 18, tint: this.themeColorTextTertiary })
          .onClick(() => { this.menuRowUrl = row.source.bookSourceUrl; })
          .accessibilityText(Strings.get('menu'))
          .bindPopup(this.menuRowUrl === row.source.bookSourceUrl, {
            builder: () => { this.SourceRowMenu(row); },
            placement: Placement.BottomRight,
            popupColor: this.themePureBlack ? '#17181E' : this.themeColorSurfaceElevated,
            enableArrow: false,
            autoCancel: true,
            width: PROFILE_MENU_WIDTH,
            onStateChange: (event: PopupStateChangeParam) => {
              if (!event.isVisible) { this.menuRowUrl = ''; }
            }
          })
      }.padding({ right: 8 })
      // 上游 M3 ListItemDefaults.contentPadding = 水平 16 / 垂直 12（SelectionItemCard.kt:208-232 的
      // ListItem 用它，GlassCard 本身无内边距），本地此前是 16/12/11/11，垂直少 1。
    }.width('100%').padding({ left: 16, right: 16, top: 12, bottom: 12 })
      // 上游 SelectionItemCard.kt:82-91：未选=surfaceContainerLow(M3)/surfaceContainer(Miuix)，
      // 选中=secondaryContainer；本地此前选中态与普通态同色，看不出选中。
      .backgroundColor(this.selectedUrls.has(row.source.bookSourceUrl)
        ? this.themeColorSecondaryContainer
        : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated))
      .borderRadius(12)
      .accessibilityText(this.rowAccessibilitySummary(row))
      // 上游 SelectionItemCard.kt:93-94 `GlassCard(onClick = onToggleSelection)`：
      // **点一下卡片就切换选中**，选择态由 `inSelectionMode = selectedIds.isNotEmpty()` 决定
      // （BookSourceScreen.kt:688 / BaseRuleViewModel.kt:156-158 toggleSelection 是 Set 增删）。
      // 长按在上游只用于拖拽排序（SelectionItemCard.kt:356-367 longPressDraggableHandle），
      // 本地此前把长按当作「进入多选」的入口，与上游交互不符。
      .onClick(() => {
        const next = new Set<string>(this.selectedUrls);
        if (next.has(row.source.bookSourceUrl)) { next.delete(row.source.bookSourceUrl); }
        else { next.add(row.source.bookSourceUrl); }
        this.selectedUrls = next;
        this.selectionMode = next.size > 0;
      })
  }

  /**
   * 条目菜单：照上游 BookSourceScreen.kt:844-899 的 BookSourceItemMenu 六项顺序。
   * 「编辑」上游不在菜单里（行尾 SmallPlainButton，批 1 已做），此处移除；
   * 删除排第 6（原先被「编辑」挤到第 7）。删除项上游未传 error 色，保持普通项。
   * 壳从自绘 Column 换成 UiMenuPanel（对齐 M3 RoundDropdownMenu 的圆角浮层）。
   */
  @Builder
  private SourceRowMenu(row: SourceRow) {
    UiMenuPanel({
      items: this.sourceRowMenuItems(row),
      panelWidth: PROFILE_MENU_WIDTH,
      onSelect: (key: string) => {
        this.menuRowUrl = '';
        this.onSourceRowAction(key, row);
      }
    })
  }

  /** 行菜单项，顺序与条件严格对齐上游 BookSourceScreen.kt:865-896。 */
  private sourceRowMenuItems(row: SourceRow): UiMenuItem[] {
    const items: UiMenuItem[] = [];
    // 上游 :865-872：仅 canMoveToEdge（本地等价 canReorder，多选/分组/非手动时隐藏）。
    if (this.canReorder()) {
      items.push({ key: 'top', title: Strings.get('to_top') });
      items.push({ key: 'bottom', title: Strings.get('to_bottom') });
    }
    // 上游 :873-877：仅 hasLoginUrl。
    if (row.hasLogin) {
      items.push({ key: 'login', title: Strings.get('login') });
    }
    // 上游 :878-886：搜索、调试、删除常显。
    items.push({ key: 'search', title: '搜索' });
    items.push({ key: 'debug', title: Strings.get('debug') });
    items.push({ key: 'delete', title: '删除' });
    // 上游 :887-896：仅 hasExploreUrl，文案随 enabledExplore 切换。
    if (row.hasExplore) {
      items.push({ key: 'explore', title: row.exploreEnabled ? '禁用发现' : Strings.get('enable_explore') });
    }
    return items;
  }

  /**
   * 多选批量面板：11 项一项不删（上游 selectionSecondaryActions，BookSourceScreen.kt:455-523）。
   * 上游是从 SelectionBottomBar 的 MoreVert 弹出 RoundDropdownMenu，菜单里**只有这 11 项**，
   * 没有「已选 N 项」标题（计数显示在顶栏 list_selected_count），故本地也去掉该标题。
   */
  @Builder
  private BatchPanel() {
    UiMenuPanel({
      items: this.batchMenuItems(),
      panelWidth: PROFILE_MENU_WIDTH,
      onSelect: (key: string) => {
        this.batchPanelVisible = false;
        this.onBatchAction(key);
      }
    }).width('100%')
  }

  /** 批量动作 11 项，顺序照上游 BookSourceScreen.kt:455-523 的 selectionSecondaryActions。 */
  private batchMenuItems(): UiMenuItem[] {
    return [
      { key: 'enable', title: Strings.get('enable_selection') },
      { key: 'disable', title: Strings.get('disable_selection') },
      { key: 'explore_on', title: Strings.get('enable_explore') },
      { key: 'explore_off', title: Strings.get('disable_explore') },
      { key: 'group_add', title: Strings.get('add_group') },
      { key: 'group_remove', title: Strings.get('remove_group') },
      { key: 'top', title: Strings.get('selection_to_top') },
      { key: 'bottom', title: Strings.get('selection_to_bottom') },
      { key: 'interval', title: Strings.get('check_selected_interval') },
      { key: 'check', title: Strings.get('check_book_source') },
      { key: 'export', title: '导出' }
    ];
  }

  /**
   * 自定义源分组对话框：对齐上游 BookSourceImportGroupDialog（BookSourceScreen.kt:743-778）。
   * showAlertDialog 带不了输入框（见 ThemeManagePage.ets:105 的既有结论），
   * 故用 SDK 的 openCustomDialog + builder（@ohos.promptAction.d.ts:1274-1290，可内嵌输入框）。
   * 标题/输入框标签/开关/按钮文案照抄上游 strings.xml：
   * diy_source_group=自定义源分组、group_name=分组名称、add_group=添加分组、ok=确认、cancel=取消。
   */
  @Builder
  private PromptDialogContent() {
    // 对齐上游 BookSourceImportGroupDialog（BookSourceScreen.kt:743-778）：
    // AppAlertDialog(title=diy_source_group「自定义源分组」, content=AppTextField(group_name「分组名称」)
    //   + SwitchSettingItem(add_group「添加分组」), confirmText=ok「确定」, dismissText=cancel「取消」)。
    // AppAlertDialog 的 M3 分支（AppAlertDialog.kt:100-151）= Material3 AlertDialog：
    //   containerColor=surfaceContainer、titleContentColor=onSurface、textContentColor=onSurfaceVariant、
    //   确认按钮 PrimaryButton(filled)、取消按钮 SecondaryButton(outlined)，文字 labelLarge。
    // ArkUI 的 showAlertDialog 带不了输入框（ThemeManagePage.ets:105 既有结论），
    // 所以仍用 openCustomDialog 承载，但把容器/标题/按钮重排成 M3 Dialog 形态。
    Column() {
      Text(Strings.get('diy_source_group'))
        .fontSize(HEADLINE_SMALL).fontColor(this.themeColorTextPrimary)
        .width('100%')
      // M3 AlertDialog 的 content 区：verticalScroll + 与标题的间距。
      Column({ space: SPACE_8 }) {
        // AppTextField(label=group_name, singleLine)：M3 OutlinedTextField 形态（描边 + 圆角 4）。
        Column() {
          TextInput({ placeholder: '分组名称', text: this.promptText })
            .fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
            .backgroundColor(Color.Transparent)
            .padding({ left: 16, right: 16, top: 12, bottom: 12 })
            .onChange((value: string) => this.promptText = value)
        }
        .width('100%')
        .border({ width: 1, color: this.themeColorOutlineVariant })
        .borderRadius(4)
        // SwitchSettingItem(add_group)：标题左、开关右。
        Row() {
          Text(Strings.get('add_group')).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary).layoutWeight(1)
          UiSwitchControl({
            checked: this.promptAddGroup,
            scaleValue: 0.8,
            onChange: (checked: boolean) => { this.promptAddGroup = checked; }
          })
        }.width('100%').height(48)
      }
      .width('100%')
      .margin({ top: 16 })
      // 底部按钮行：M3 AlertDialog 是 dismissButton(左) + confirmButton(右)，各占一半、间距 12。
      Row({ space: 12 }) {
        // SecondaryButton = OutlinedButton（描边 + primary 文字）。
        Button('取消')
          .type(ButtonType.Normal)
          .layoutWeight(1)
          .height(40)
          .fontSize(LABEL_LARGE)
          .fontColor(this.themeColorAccent)
          .backgroundColor(Color.Transparent)
          .border({ width: 1, color: this.themeColorOutlineVariant })
          .borderRadius(20)
          .onClick(() => { this.closePromptDialog(); })
        // PrimaryButton = filled Button（primary 底 + onPrimary 文字）。
        Button(Strings.get('dialog_confirm'))
          .type(ButtonType.Normal)
          .layoutWeight(1)
          .height(40)
          .fontSize(LABEL_LARGE)
          .fontColor(this.themeColorOnPrimary)
          .backgroundColor(this.themeColorAccent)
          .borderRadius(20)
          .onClick(() => {
            const value = this.promptText.trim();
            if (value.length > 0) {
              this.promptAction(value, this.promptAddGroup);
            }
            this.closePromptDialog();
            this.selectionMode = false;
          })
      }.width('100%').margin({ top: 24 })
    }
    // M3 AlertDialog：minWidth 280vp、padding 24、圆角 28、底色 surfaceContainer。
    .width(312)
    .padding(24)
    .backgroundColor(this.themeColorSurfaceTertiary)
    .borderRadius(28)
  }

  /** 打开自定义源分组对话框（系统自定义对话框，能承载输入框）。 */
  private openPromptDialog(): void {
    this.promptDialogBuilder = (): void => { this.PromptDialogContent(); };
    this.getUIContext().getPromptAction().openCustomDialog({
      builder: this.promptDialogBuilder,
      autoCancel: false,
      alignment: DialogAlignment.Center,
      onWillDismiss: () => { this.promptDialogId = -1; }
    }).then((dialogId: number) => {
      this.promptDialogId = dialogId;
    }).catch((error: Error) => {
      console.warn('打开自定义源分组对话框失败:', error);
    });
  }

  /** 关闭自定义源分组对话框；重复关闭是安全调用。 */
  private closePromptDialog(): void {
    if (this.promptDialogId >= 0) {
      this.getUIContext().getPromptAction().closeCustomDialog(this.promptDialogId);
      this.promptDialogId = -1;
    }
  }

  /**
   * 导入选项面板（保留原名 / 保留分组 / 保留启用状态）。
   *
   * 网络导入已按上游改为居中 AlertDialog（见 [OnlineImportDialogContent]），
   * 这里只剩解析完成后的保留项选择，对应上游 `BatchImportDialog` 的简化形态。
   */
  @Builder
  private ImportDialog() {
    Column() {
      Text('导入选项').fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
      Text(`解析到 ${this.pendingImportRules.length} 条书源，选择保留项后导入。`)
        .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary).margin({ top: 10 })
      Column() {
        this.ImportToggleRow(Strings.get('keep_original_name'), this.keepName, (v: boolean) => { this.keepName = v; })
        this.ImportToggleRow(Strings.get('keep_group'), this.keepGroup, (v: boolean) => { this.keepGroup = v; })
        this.ImportToggleRow(Strings.get('keep_enable'), this.keepEnabled, (v: boolean) => { this.keepEnabled = v; })
      }.width('100%').margin({ top: 12 })
      Row() {
        Text('取消').fontSize(LABEL_LARGE).fontColor(this.themeColorTextTertiary).layoutWeight(1)
          .onClick(() => this.importVisible = false)
        Text('导入').fontSize(LABEL_LARGE).fontColor(this.themeColorAccent).layoutWeight(1)
          .onClick(() => this.commitImport())
      }.width('100%').margin({ top: 18 })
    }.padding(20).backgroundColor(this.themePureBlack ? '#17181E' : this.themeColorSurfaceElevated)
      .borderRadius(16)
  }

  /**
   * 网络导入对话框，照上游 `ImportComponents.kt:57-110 SourceInputDialog`。
   *
   * 上游是 `AppAlertDialog`（Material3 `AlertDialog`）而不是底部弹层：
   * - 容器 `containerColor = surfaceContainer`、标题 `onSurface`、正文 `onSurfaceVariant`；
   * - 正文区第一项是 `AppTextField(label = "请输入 URL 或 JSON", maxLines = 5)`，
   *   `backgroundColor = onSheetContent`（= surface）；
   * - `historyValues` 非空时再画「历史记录:」+ `AssistChip` 行 —— 但上游书源页调用
   *   （`BookSourceScreen.kt:249-254`）**没传 historyValues**，所以本地也不画这一行；
   * - 底部 `SecondaryButton`（outlined，取消）+ `PrimaryButton`（filled，确定）等宽，
   *   确定按钮在 `text.isNotBlank()` 才执行回调。
   * 标题文案取上游 `import_on_line`（zh-rCN「网络导入」），按钮取 `ok`/`cancel`（「确定」/「取消」）。
   *
   * 用 `openCustomDialog` 承载：ArkUI 的 `showAlertDialog` 带不了输入框
   * （`ThemeManagePage.ets:105` 的既有结论，`PromptDialogContent` 同理）。
   */
  @Builder
  private OnlineImportDialogContent() {
    Column() {
      Text('网络导入')
        .fontSize(HEADLINE_SMALL).fontColor(this.themeColorTextPrimary)
        .width('100%').textAlign(TextAlign.Start)
      // M3 AlertDialog 的 content 区：与标题间距 16（AppAlertDialog.kt 的 text 上边距）。
      Column() {
        // AppTextField(label = "请输入 URL 或 JSON", maxLines = 5, backgroundColor = onSheetContent)
        // M3 OutlinedTextField 形态：描边 + 圆角 4 + 标签浮动在框内左上。
        Column() {
          TextArea({ placeholder: Strings.get('input_url_or_json_hint'), text: this.importOnlineUrl })
            .fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
            .backgroundColor(Color.Transparent)
            .padding({ left: 16, right: 16, top: 12, bottom: 12 })
            .height(120)
            .maxLength(4000)
            .onChange((value: string) => { this.importOnlineUrl = value; })
        }
        .width('100%')
        .border({ width: 1, color: this.themeColorOutlineVariant })
        .borderRadius(4)
      }
      .width('100%')
      .margin({ top: 16 })
      // 底部按钮行：M3 AlertDialog 是 dismissButton(左) + confirmButton(右)，各占一半、间距 12。
      Row({ space: 12 }) {
        // SecondaryButton = OutlinedButton（描边 + primary 文字）。
        Button('取消')
          .type(ButtonType.Normal)
          .layoutWeight(1)
          .height(40)
          .fontSize(LABEL_LARGE)
          .fontColor(this.themeColorAccent)
          .backgroundColor(Color.Transparent)
          .border({ width: 1, color: this.themeColorOutlineVariant })
          .borderRadius(20)
          .onClick(() => { this.closeOnlineImportDialog(); })
        // PrimaryButton = filled Button（primary 底 + onPrimary 文字）。
        Button(Strings.get('dialog_confirm'))
          .type(ButtonType.Normal)
          .layoutWeight(1)
          .height(40)
          .fontSize(LABEL_LARGE)
          .fontColor(this.themeColorOnPrimary)
          .backgroundColor(this.themeColorAccent)
          .borderRadius(20)
          .onClick(() => {
            // 上游 `SourceInputDialog` 的确认按钮始终 enabled（`PrimaryButton` 没传 enabled），
            // 空输入由 `onConfirm` 内的 `if (text.isNotBlank())` 拦下 —— 本地照此，不用 .enabled 置灰。
            if (this.importOnlineUrl.trim().length > 0) {
              this.importFromOnlineUrl();
            }
          })
      }.width('100%').margin({ top: 24 })
    }
    // M3 AlertDialog：宽 312vp、padding 24、圆角 28、底色 surfaceContainer。
    .width(312)
    .padding(24)
    .backgroundColor(this.themeColorSurfaceTertiary)
    .borderRadius(28)
    .alignItems(HorizontalAlign.Start)
  }

  /** 打开网络导入对话框（系统自定义对话框，能承载多行输入框）。 */
  private openOnlineImportDialog(): void {
    this.onlineImportBuilder = (): void => { this.OnlineImportDialogContent(); };
    this.getUIContext().getPromptAction().openCustomDialog({
      builder: this.onlineImportBuilder,
      autoCancel: true,
      alignment: DialogAlignment.Center,
      onWillDismiss: () => { this.onlineImportDialogId = -1; }
    }).then((dialogId: number) => {
      this.onlineImportDialogId = dialogId;
    }).catch((error: Error) => {
      console.warn('打开网络导入对话框失败:', error);
    });
  }

  /** 关闭网络导入对话框；重复关闭是安全调用。 */
  private closeOnlineImportDialog(): void {
    if (this.onlineImportDialogId >= 0) {
      try {
        this.getUIContext().getPromptAction().closeCustomDialog(this.onlineImportDialogId);
      } catch (error) {
        console.warn('关闭网络导入对话框失败:', error);
      }
      this.onlineImportDialogId = -1;
    }
  }

  @Builder
  private ImportToggleRow(label: string, checked: boolean, onChange: (value: boolean) => void) {
    Row() {
      Text(label).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary).layoutWeight(1)
      UiSwitchControl({ checked: checked, interactive: false, scaleValue: 0.8 })
        .onClick(() => onChange(!checked))
    }.width('100%').padding({ top: 10, bottom: 10 })
  }

  /**
   * 分组筛选：照上游 BookSourceScreen.kt:916-985 的 BookSourceGroupFilterSheet。
   * 上游形态 = AppModalBottomSheet(title=menu_action_group「分组」) 内
   * SearchBar(placeholder=search_placeholder「搜索…」) + LazyVerticalGrid(2 列, 水平间距 8, 垂直间距 6)，
   * 两个分区标题「默认分组」(:966 book_source_default_groups) 与「其他分组」(:976 book_source_other_groups)，
   * 每项 GroupFilterItem(:1001-1035) = 高 min 48 / 圆角 12 / 选中 primaryContainer + onPrimaryContainer /
   * 未选 onSheetContent(=surface) + onSurface / 文字 labelMediumEmphasized 居中。
   * 本地原先是一列自绘列表（选中底色 '#41485D'、右侧打勾、带「清除」按钮），与上游不同，此处重做。
   * 上游没有「清除」按钮（点「全部」即清除筛选），故移除。
   */
  @Builder
  private GroupFilterSheet() {
    // 上游 BookSourceGroupFilterSheet(:916-985) 走 AppModalBottomSheet，其 M3 分支
    // （AppModalBottomSheet.kt:155-205）给内容统一加 padding start/end/bottom 16，
    // 标题是 header 里的 titleMediumEmphasized(16sp/Medium)、居中、左右各留 56 给 action。
    // 本地原先标题用 HEADLINE_SMALL 左对齐且无左右内边距，故「默认分组」会贴到屏幕边。
    Column() {
      Text('分组').fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium)
        .fontColor(this.themeColorTextPrimary).width('100%').textAlign(TextAlign.Center)
        .padding({ left: 56, right: 56, top: 20, bottom: 16 })
      // 上游 SearchBar.kt:132-155：圆角 32 的 Surface + 前置搜索图标 + placeholder「搜索…」。
      Row() {
        AppGlyph({ name: 'search', glyphSize: 18, tint: this.themeColorTextTertiary }).margin({ right: 9 })
        TextInput({ placeholder: Strings.get('search_placeholder'), text: this.groupFilterQuery })
          .fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary).placeholderColor(this.themeColorTextTertiary)
          .backgroundColor(Color.Transparent).layoutWeight(1)
          .onChange((value: string) => this.groupFilterQuery = value)
      }.margin({ bottom: 8 }).padding({ left: 14, right: 14, top: 8, bottom: 8 })
        .backgroundColor(this.themeColorSurfaceElevated).borderRadius(22)
      Scroll() {
        Column() {
          if (this.defaultFilterOptions().length > 0) {
            // 上游 GroupFilterSectionTitle(:988-998)：labelMedium / onSurfaceVariant / padding 水平4 垂直6。
            Text(Strings.get('book_source_default_groups')).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextSecondary)
              .width('100%').padding({ left: 4, right: 4, top: 6, bottom: 6 })
              .accessibilityText(Strings.get('book_source_default_groups'))
            Grid() {
              ForEach(this.defaultFilterOptions(), (option: string) => {
                GridItem() { this.GroupFilterItemView(option) }
              }, (option: string) => option)
            }
            .columnsTemplate('1fr 1fr').columnsGap(8).rowsGap(6).width('100%')
          }
          if (this.otherFilterOptions().length > 0) {
            Text(Strings.get('book_source_other_groups')).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextSecondary)
              .width('100%').padding({ left: 4, right: 4, top: 6, bottom: 6 })
              .accessibilityText(Strings.get('book_source_other_groups'))
            Grid() {
              ForEach(this.otherFilterOptions(), (option: string) => {
                GridItem() { this.GroupFilterItemView(option) }
              }, (option: string) => option)
            }
            .columnsTemplate('1fr 1fr').columnsGap(8).rowsGap(6).width('100%')
          }
        }.width('100%').padding({ top: 4, bottom: 22 })
      }.edgeEffect(EdgeEffect.None).scrollBar(BarState.Off)
      // 上游 heightIn(max = 容器高 * 0.8)：分组很多时列表自己滚，最多占容器 80%。
      .constraintSize({ maxHeight: 640 })
    }.width('100%').padding({ left: 16, right: 16 })
      .backgroundColor('#17181E')
  }

  /** 单个筛选项：上游 GroupFilterItem(:1001-1035) 的等价物。 */
  @Builder
  private GroupFilterItemView(option: string) {
    Text(option)
      .fontSize(LABEL_MEDIUM).fontWeight(FontWeight.Medium)
      .fontColor(this.selectedGroup === option ? this.themeColorOnPrimaryContainer : this.themeColorTextPrimary)
      .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).textAlign(TextAlign.Center)
      .width('100%').constraintSize({ minHeight: 48 })
      .padding({ left: 12, right: 12, top: 8, bottom: 8 })
      .backgroundColor(this.selectedGroup === option ? this.themeColorPrimaryContainer : this.themeColorSurfacePrimary)
      .borderRadius(12)
      // 上游 `BookSourceScreen.kt:1017-1020`：`selectable(selected = selected, role = Role.RadioButton)`，
      // 文字由 `AppText(text = label)` 承担、没有额外 contentDescription。
      // 本地原先把「，已选择」拼进描述，读屏会连念两遍；改用平台单选语义。
      .accessibilityRole(AccessibilityRoleType.RADIO)
      .accessibilitySelected(this.selectedGroup === option)
      .accessibilityText(option)
      .onClick(() => {
        this.selectedGroup = option === '全部' ? '' : option;
        this.showGroupFilter = false;
      })
  }

  /**
   * 从全量书源聚合出分组清单，对齐上游 BookSourceDao.kt:386-406 的 dealGroups：
   * 每条的 bookSourceGroup 按 AppPattern.splitGroupRegex（`[,;，；]`）拆开、去空、去重，
   * 最后按中文排序。上游是 DAO 的 flow 里聚合，本地数据层没有分组表，故在页面里算。
   */
  private allGroupNames(): string[] {
    const set = new Set<string>();
    this.allSources.forEach((source: BookSource) => {
      (source.bookSourceGroup ?? '')
        .split(/[,;，；]/)
        .map((part: string) => part.trim())
        .filter((part: string) => part.length > 0)
        .forEach((part: string) => set.add(part));
    });
    const list: string[] = [];
    set.forEach((name: string) => list.push(name));
    return list.sort((a: string, b: string) => a.localeCompare(b, 'zh-Hans-CN'));
  }

  /** 上游 :923-931 defaultOptions 的七项固定筛选。 */
  private defaultFilterOptions(): string[] {
    const all: string[] = ['全部', '启用', '禁用', Strings.get('need_login'), '未分组', '发现已启用', '发现未启用'];
    const query = this.groupFilterQuery.trim().toLowerCase();
    if (query.length === 0) { return all; }
    return all.filter((option: string) => option.toLowerCase().includes(query));
  }

  /** 上游 :932-934 otherOptions = 书源自带的各分组。 */
  private otherFilterOptions(): string[] {
    const groups = this.allGroupNames();
    const query = this.groupFilterQuery.trim().toLowerCase();
    if (query.length === 0) { return groups; }
    return groups.filter((group: string) => group.toLowerCase().includes(query));
  }

  build() {
    Column() {
      Row() {
        // 上游 DynamicTopAppBar.kt:84-93：选择态导航图标换成 Close（contentDescription=cancel_select
        // 「取消选择」），点击清空选择；非选择态是返回。
        Stack({ alignContent: Alignment.Center }) {
          Row().width(36).height(36).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary)).borderRadius(18)
          if (this.selectionMode) {
            AppGlyph({ name: 'profileClose', glyphSize: 20, tint: this.themeColorTextSecondary })
          } else {
            Image($r('app.media.reader_back')).width(20).height(20).fillColor(this.themeColorTextSecondary)
          }
        }.width(40).height(40)
          .accessibilityText(this.selectionMode ? Strings.get('cancel_select') : Strings.get('back'))
          .onClick(() => { if (this.selectionMode) { this.exitSelectionMode(); } else { this.onBack(); } })
        Column() {
          // 上游 :73-82 选择态标题换成 list_selected_count「已选择 %1$d/%2$d」。
          Text(this.selectionMode
            ? `已选择 ${this.selectedUrls.size}/${this.allSources.length}`
            : Strings.get('book_source'))
            .fontSize(PROFILE_PAGE_TITLE_SIZE).fontWeight(FontWeight.Bold).fontColor(this.themeColorTextPrimary)
          if (!this.selectionMode) {
            Text(this.selectedGroup.length === 0 ? '全部' : this.selectedGroup)
              .fontSize(PROFILE_PAGE_SUBTITLE_SIZE).fontColor(this.themeColorTextTertiary).margin({ top: 3 })
          }
        }.alignItems(HorizontalAlign.Start).layoutWeight(1)
        // 上游 DynamicTopAppBar.kt:97 选择态默认收起整个 actions 区（keepActionsInSelection=false）。
        if (!this.selectionMode) {
          // 顶栏按钮顺序照上游 DynamicTopAppBar.kt:95-123：搜索 → 分组(Filter) → 更多。
          Stack({ alignContent: Alignment.Center }) {
            Row().width(36).height(36).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary)).borderRadius(18)
            AppGlyph({ name: 'search', glyphSize: 19, tint: this.themeColorTextSecondary })
          }.width(40).height(40)
            .accessibilityText(Strings.get('search'))
            .onClick(() => { this.showSearch = !this.showSearch; if (!this.showSearch) { this.searchQuery = ''; } })
          Stack({ alignContent: Alignment.Center }) {
            Row().width(36).height(36).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary)).borderRadius(18)
            AppGlyph({ name: 'profileFilterAlt', glyphSize: 19, tint: this.themeColorTextSecondary })
          }.width(40).height(40)
            .accessibilityText(Strings.get('menu_action_group'))
            .onClick(() => { this.groupFilterQuery = ''; this.showGroupFilter = true; })
          Stack({ alignContent: Alignment.Center }) {
            Row().width(36).height(36).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary)).borderRadius(18)
            AppGlyph({ name: 'more', glyphSize: 18, tint: this.themeColorTextSecondary })
          }.width(40).height(40)
            .accessibilityText(Strings.get('more_menu'))
            .onClick(() => { this.moreMenuVisible = !this.moreMenuVisible; })
.bindPopup(this.moreMenuVisible, {
  builder: this.MoreMenu,
  placement: Placement.BottomRight,
  popupColor: '#00000000',
  enableArrow: false,
  autoCancel: true,
  width: PROFILE_MENU_WIDTH,
  onStateChange: (event: PopupStateChangeParam) => { this.moreMenuVisible = event.isVisible; }
})
        }
      }.width('100%').padding({ left: 12, right: 12, top: 11 + this.appTopInset, bottom: 9 })

      // 搜索行照上游 SearchBar.kt:132-155 的 M3 分支：
      // Surface(fillMaxWidth, padding bottom 4, RoundedCornerShape(32.dp), color = surfaceContainerLow)
      // 内 AppDenseTextField(backgroundColor=Transparent, leadingIcon 左右各 12, contentPadding 上4下4左右12, heightIn min 48)。
      // 上游 placeholder 取 R.string.search_book_source「搜索书源」。
      // 进出动画对齐 DynamicTopAppBar.kt:127-134 的 expandVertically()+fadeIn() / shrinkVertically()+fadeOut()。
      if (this.showSearch) {
        Row() {
          AppGlyph({ name: 'search', glyphSize: 20, tint: this.themeColorTextSecondary }).padding({ left: 12, right: 12 })
          TextInput({ placeholder: Strings.get('search_book_source'), text: this.searchQuery })
            .fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary).placeholderColor(this.themeColorTextTertiary)
            .backgroundColor(Color.Transparent).layoutWeight(1).padding({ right: 12 })
            .id('my_book_source_search')
            // 上游 SearchBar.kt:74-84 默认 autoFocus=true：展开即请求焦点并弹键盘。
            .onAppear(() => focusControl.requestFocus('my_book_source_search'))
            .onChange((value: string) => this.searchQuery = value)
        }.width('100%').constraintSize({ minHeight: 48 })
          .margin({ left: 16, right: 16, bottom: 4 })
          .backgroundColor(this.themePureBlack ? '#1A1B1F' : this.themeColorSurfaceSecondary).borderRadius(32)
          .transition(TransitionEffect.OPACITY
            .combine(TransitionEffect.scale({ x: 1, y: 0.6 }))
            .animation({ duration: DURATION_FADE, curve: Curve.EaseInOut }))
      }

      // 上游 ListScaffold.kt 无空态分支（列表为空就是空白）；本地原有的 ModuleEmpty 空态属自加，已移除。
      // 上游 ListScaffold.kt:128-145：选择底栏 align(BottomCenter) 居中，FAB 是 Alignment.BottomEnd。
      // Stack 只有一个 alignContent，取底部居中（ArkUI 的 Alignment.Bottom 即水平居中+贴底）；
      // FAB 用一层撑满宽的 Row + FlexAlign.End 靠右。
      Stack({ alignContent: Alignment.Bottom }) {
        List({ space: 8, scroller: this.sourceScroller }) {
          LazyForEach(this.sourceDataSource, (item: BookSourceListItem, index: number) => {
            if (isDomainHeader(item)) {
              ListItem() {
                this.DomainHeaderView((item as DomainHeaderItem).domain)
              }
            } else {
              ListItem() {
                this.SourceRowView((item as SourceDataItem).row, index)
              }
              .swipeAction({ end: this.SourceSwipeEnd((item as SourceDataItem).row) })
            }
          }, (item: BookSourceListItem) => isDomainHeader(item)
            ? ('domain:' + (item as DomainHeaderItem).domain)
            // key 里必须带上会影响行渲染的字段：LazyForEach 只在 key 变化时重建条目，
            // 只用 URL 时「启用/禁用发现」「分组」「校验文案」改了都不会重绘（实测点了没反应）。
            : ProfileSubPagesSourceKey(item as SourceDataItem))
          // onMove 挂在 ForEach/LazyForEach 上，仅手动排序非分组时可拖。
          .onMove(this.canReorder() ? (from: number, to: number) => this.onSourceMove(from, to) : undefined)
        }.layoutWeight(1).width('100%')
          // 上游 adaptiveContentPadding（AdaptivePadding.kt:61-73）M3 分支 start/end = 16.dp，
          // 卡片左右各留 16 才不贴屏幕边；本地此前 List 无水平内边距，卡片撑满整屏。
          .padding({ left: 16, right: 16 })
          // 上游 BookSourceScreen.kt:582-620 contentPadding bottom = 底部内边距 + 120.dp，
          // 给 FAB / 浮动工具栏留出空间，最后一行不会被盖住。
          .contentEndOffset(120)
          .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false }).scrollBar(BarState.Off)

        // 上游 ListScaffold.kt:70-81：FAB 是 AppFloatingActionButton(icon = Icons.Default.Add,
        // tooltipText = R.string.add「添加」)，M3 FloatingActionButton = 56dp 圆角方形纯图标按钮
        // （本地此前是「＋ 添加书源」文字胶囊，形态不对）；animateFloatingActionButton 让它
        // 在选择态隐藏（本地由 if (!selectionMode) 承担）。
        // Stack 是底部居中，FAB 需要 BottomEnd，用一层撑满宽的 Row 靠右。
        if (!this.selectionMode) {
          Row() {
            AppFab({
              icon: 'add',
              fabAccessibilityText: Strings.get('add'),
              onFabClick: () => this.onOpenSourceEdit('')
            })
          }.width('100%').justifyContent(FlexAlign.End).padding({ right: 16 })
            .margin({ bottom: 16 + this.appBottomInset })
        }

        // 上游 SelectionBottomBar.kt:170-247 M3 分支 = HorizontalFloatingToolbar：
        // leadingContent 全选(SelectAll) + 反选(Refresh)，trailingContent MoreVert 弹 secondaryActions，
        // content 是 64vp 宽的 FilledIconButton（containerColor=secondaryContainer）承载 primaryAction。
        // 这里按同一形态自绘浮动工具栏；定位对齐 ListScaffold.kt 的 align(BottomCenter) + padding(bottom 16)。
        if (this.selectionMode) {
          Row({ space: 4 }) {
            Stack({ alignContent: Alignment.Center }) {
              AppGlyph({ name: 'selectAll', glyphSize: 20, tint: this.themeColorTextPrimary })
            }.width(48).height(48).borderRadius(24)
              .accessibilityText(Strings.get('select_all'))
              .onClick(() => this.selectAllSources())
            Stack({ alignContent: Alignment.Center }) {
              AppGlyph({ name: 'profileRefresh', glyphSize: 20, tint: this.themeColorTextPrimary })
            }.width(48).height(48).borderRadius(24)
              .accessibilityText(Strings.get('revert_selection'))
              .onClick(() => this.invertSelectionSources())
            // primaryAction：上游 RuleListScaffold.kt:44-52 传 ActionItem(delete「删除」, Icons.Default.Delete)。
            // 上游文字只在 PlainTooltip 气泡里，按钮本体是纯图标（SelectionBottomBar.kt:223-245）；
            // 本地用 FilledTooltipIconButton（bindPopup + 长按）复刻 M3 触摸设备的气泡行为。
            FilledTooltipIconButton({
              icon: 'delete',
              label: Strings.get('delete'),
              buttonRadius: 24,
              onAction: () => { this.confirmDeleteSelection(); }
            })
            // secondaryActions：MoreVert 打开 11 项批量菜单（上游 batchMenuItems 已对齐）。
            Stack({ alignContent: Alignment.Center }) {
              AppGlyph({ name: 'more', glyphSize: 20, tint: this.themeColorTextPrimary })
            }.width(48).height(48).borderRadius(24)
              .accessibilityText(Strings.get('more_menu'))
              .onClick(() => { this.batchPanelVisible = true; })
              .bindPopup(this.batchPanelVisible, {
                builder: this.BatchPanel,
                placement: Placement.Top,
                popupColor: '#00000000',
                enableArrow: false,
                autoCancel: true,
                width: PROFILE_MENU_WIDTH,
                onStateChange: (event: PopupStateChangeParam) => { this.batchPanelVisible = event.isVisible; }
              })
          }.padding({ left: 8, right: 8, top: 8, bottom: 8 })
            .backgroundColor(this.themeColorSurfaceElevated).borderRadius(28)
            // 上游这一处是 `SelectionBottomBar.kt:171 HorizontalFloatingToolbar(expanded = true)`，
            // 走 `FloatingToolbarDefaults.ContainerExpandedElevation`，AOSP 里该值是
            // `ElevationTokens.Level0`（0dp），即不投影。所以这里不挂阴影。
            // 上游 SelectionBottomBar 的 safeModifier 含 windowInsetsPadding(navigationBars)，
            // 底栏要抬到系统导航区之上；上游 ListScaffold 的 padding(bottom = 16.dp + ScreenOffset) 也一并照做。
            .margin({ bottom: 16 + this.appBottomInset })
        }
      }.layoutWeight(1)
      // 校验配置弹层：自带 bindSheet；确认后把草稿写回 checkOptions，并回到「运行」弹层
      // （上游 :379-382 onConfirm → UpdateCheckOptions + checkSheet = CheckSheet.Run）。
      SourceCheckSheet({
        visible: $checkSheetVisible,
        options: this.checkOptions,
        onConfirm: (options: SourceCheckOptions) => {
          this.checkOptions = options;
          this.checkRunSheetVisible = true;
        }
      })
      // 校验「运行」弹层：上游 CheckBookSourceSheet（关键字 + 设置/确认）。
      SourceCheckRunSheet({
        visible: $checkRunSheetVisible,
        sourceCount: this.checkTargetUrls.length,
        onOpenSettings: () => {
          this.checkRunSheetVisible = false;
          this.checkSheetVisible = true;
        },
        onConfirm: (keyword: string) => {
          this.checkRunSheetVisible = false;
          this.runCheck(keyword);
        }
      })
    }.width('100%').height('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
      // 一个组件只能挂一个 bindSheet（本项目已踩坑），分组筛选与导入合并按状态切换内容。
      // 批量菜单走 SelectionBottomBar 的 MoreVert bindPopup（对齐上游 RoundDropdownMenu），不占这个 bindSheet；
      // 自定义源分组对话框走系统 openCustomDialog，也不占这个 bindSheet。
      .bindSheet(this.showGroupFilter || this.importVisible || this.groupManageVisible,
        this.SourceSheetContent(), {
          // 上游 AppModalBottomSheet.kt:155-168 是 heightIn(max = 容器高 * 0.8) + animateContentSize：
          // 内容少时 sheet 只占内容高度，最多 80%。本地原先分组筛选固定 SheetSize.LARGE（全屏），
          // 七项筛选下面会留一大片空白，与上游不符；改为 FIT_CONTENT，由内容自己撑，Scroll 再封顶 80%。
          height: SheetSize.FIT_CONTENT,
          dragBar: true,
          // 上游 BookSourceGroupFilterSheet 与导入弹层都走 AppModalBottomSheet，
          // 其 M3 分支（AppModalBottomSheet.kt:145-153）只有 DragHandle，没有右上关闭按钮。
          showClose: false,
          backgroundColor: this.themeColorSurfaceTertiary,
          // 上游 GroupManageBottomSheet.kt:83-86 用 BackHandler：分组管理处于选择态时按返回键
          // 只退出选择态、不关弹层。bindSheet 的系统返回键默认直接关 sheet，这里用 onWillDismiss
          // 拦下 PRESS_BACK（common.d.ts:12287 明确「Touching the Back button」）自行处理。
          onWillDismiss: (action: DismissSheetAction) => {
            if (this.groupManageVisible && this.groupManageSelectionMode) {
              this.groupManageSelectionMode = false;
              this.groupManageSelected = new Set<string>();
              return;
            }
            action.dismiss();
          },
          onDisappear: () => {
            this.showGroupFilter = false;
            this.batchPanelVisible = false;
            this.importVisible = false;
            this.groupManageVisible = false;
          }
        })
  }
}

/** 分组 tab 的第一项「全部」：与 `ReplaceRuleViewModel` 内的 `GROUP_ALL` 同一口径。 */
const REPLACE_GROUP_ALL: string = '全部';

/**
 * 替换净化规则列表页。
 *
 * 逐项对齐上游 `ui/replace/ReplaceRuleScreen.kt`（504 行）+ 它依赖的
 * `RuleListScaffold.kt`（130 行）/ `ListScaffold.kt` / `SelectionBottomBar.kt` /
 * `card/SelectionItemCard.kt`：
 *   - 顶栏：返回 / 搜索开关 / 更多菜单（6 项 + 1 条分隔线）；选择态换 Close + 「已选 n 项」。
 *   - 标题下方是搜索框，再下方是分组 tab（`tabItems.size > 1` 才画，即 `bottomContent`）。
 *   - 列表行用 `SelectionItemCard`：整行点击 = 切换选中，行尾依次是开关 / 编辑 / 更多。
 *   - 选择态在列表底部浮出工具栏：全选 / 反选 + 「删除」主操作 + 更多（5 项次操作）。
 *   - FAB 是 `AppFab`（56vp 圆角方形 + tooltip），选择态隐藏。
 *
 * 数据全部来自 `ReplaceRuleViewModel`，页面只负责渲染与系统能力（文件选择器、剪贴板、对话框）。
 */
@Component
export struct ReplaceRulesPage {
  // 容器化：规则、选中集合、搜索键、排序模式、分组筛选全部来自 ViewModel
  // （对齐上游 `ReplaceRuleScreen` 的 `uiState`）。导入态是独立通道，
  // 上游 `importState` 也是独立 StateFlow，不在 `ListUiState` 里。
  @State uiState: ReplaceRuleUiState = emptyReplaceRuleUiState();
  @State importState: BaseImportUiState<ReplaceRule> = importStateIdle<ReplaceRule>();
  /** 分组 tab 数据源：上游 `val groups by viewModel.allGroups.collectAsState()`。 */
  @State groups: string[] = [];
  @State topMenuVisible: boolean = false;
  /**
   * 行内「更多」菜单必须按行记 key。用单个布尔值会让所有行共用一个开关，
   * 点一行就把每一行的菜单都弹出来（上机实测 tree 里 8 行同时出现置顶/置底/删除）。
   */
  @State rowMenuKey: string = '';
  /** 选择态工具栏的「更多」菜单（上游 `SelectionBottomBar` 的 MoreVert）。 */
  @State selectionMoreVisible: boolean = false;
  /**
   * 半模态分支：'' 关闭 / 'import' 导入来源 / 'export' 导出目标 / 'urlInput' 网络导入。
   *
   * 上游是三个独立开关（`ReplaceRuleScreen.kt:166-203` 的 `showImportSheet` /
   * `showExportSheet` / `showUrlInput`），本地合成一个字段，因为 ArkUI 一个组件只能绑一个
   * `bindSheet`（`SourceLoginSheet.ets` 的 build() 注释里有上机实测记录）。
   */
  @State sheetMode: string = '';
  /** 网络导入输入框的草稿（上游 `SourceInputDialog` 的 `text` 局部状态）。 */
  @State draftImportUrl: string = '';
  /**
   * 删除确认分支：'' 关闭 / 'rule' 行内菜单的单条删除 / 'selected' 选择态批量删除。
   *
   * 上游是两处独立对话框（`RuleListScaffold.kt:100-115` 的批量、`ReplaceRuleScreen.kt:279-291`
   * 的单条），但文案与按钮完全一致（title=delete / text=sure_del / ok / cancel），
   * 本地合成一个对话框、用这个字段区分确认后发哪个 intent。
   */
  @State deleteDialogMode: string = '';
  @State pendingDeleteRule: ReplaceRule | undefined = undefined;

  // ---- 导入预览的逐字段编辑草稿（上游 `BatchImportDialog` 的 onUpdateItem 分支） ----
  /** 正在逐字段编辑的导入项下标，-1 表示列表态。 */
  @State importEditingIndex: number = -1;
  @State draftName: string = '';
  @State draftGroup: string = '';
  @State draftPattern: string = '';
  @State draftReplacement: string = '';
  @State draftScope: string = '';
  @State draftExcludeScope: string = '';
  @State draftScopeTitle: boolean = false;
  @State draftScopeContent: boolean = true;
  @State draftIsEnabled: boolean = true;
  @State draftIsRegex: boolean = true;
  @State draftTimeout: string = '';
  /**
   * 上一次看到的导入源。上游编辑态用 `remember(currentState.source)` 做 key
   * （`ImportComponents.kt:167`），换了导入源才退出逐字段编辑。
   *
   * 不能用 `version`：`updateImportItem` 每改一个字段就 `version + 1`，拿它当 key
   * 会让第一次输入就把编辑态关掉。
   */
  private lastImportSource: string = '';

  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#4A4C55';
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#E3E5F5';
  // 上游 `SelectionBottomBar` 的删除主操作是 `FilledIconButton(containerColor = secondaryContainer, contentColor = onSecondaryContainer)`。
  @StorageProp('themeColorOnSecondaryContainer') themeColorOnSecondaryContainer: string = '#101C4E';
  // 导入预览右侧状态字四色：上游 `ImportItemRow` 用 primary / secondary / error / outline
  // （`ImportComponents.kt:368-373`）。
  @StorageProp('themeColorPrimary') themeColorPrimary: string = '#3F5BD9';
  @StorageProp('themeColorSecondary') themeColorSecondary: string = '#586249';
  @StorageProp('themeColorError') themeColorError: string = '#B3261E';
  @StorageProp('themeColorOutline') themeColorOutline: string = '#858792';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @StorageProp('appTopInset') appTopInset: number = 0;
  @StorageProp('appBottomInset') appBottomInset: number = 0;

  onBack: () => void = () => {};
  /** 上游 `onNavigateToEdit(ReplaceEditRoute(id = -1))`：新建一条，不预填字段。 */
  onOpenEditor: () => void = () => {};
  /** 上游 `onNavigateToEdit(ReplaceEditRoute(id = ui.id, pattern = ui.pattern))`。 */
  onEditRule: (id: number) => void = (_id: number) => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};

  private model: ReplaceRuleViewModel | undefined = undefined;
  private listScroller: Scroller = new Scroller();
  private dragRowKey: string = '';
  /** 删除确认对话框（上游 `AppAlertDialog`）的宿主 id。 */
  private deleteDialogId: number = -1;
  private deleteDialogBuilder: CustomBuilder | undefined = undefined;
  /**
   * 导入 Loading / Error 对话框的宿主 id。
   *
   * 上游 `BatchImportDialog`（`ImportComponents.kt:111-165`）用两个 `AppAlertDialog` 承载
   * `Loading` 与 `Error`，`Success` 才切半模态列表。本地列表走 `bindSheet`，这两支没有
   * 半模态形态，改用 `openCustomDialog` 承载 `AppAlertDialog`。
   */
  private importDialogId: number = -1;
  private importDialogBuilder: CustomBuilder | undefined = undefined;

  aboutToAppear(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const model: ReplaceRuleViewModel = new ReplaceRuleViewModel();
    this.model = model;
    model.bindStateSink((state: ReplaceRuleUiState): void => {
      this.uiState = state;
      this.syncGroups(state);
    });
    model.bindEffectSink((effect: ReplaceRuleEffect): void => {
      this.handleEffect(effect);
    });
    // 导入态走独立通道（上游 `importState` 也是独立 StateFlow，不在 `ListUiState` 里）。
    model.bindImportSink((state: BaseImportUiState<ReplaceRule>): void => {
      // 换了导入源就退出逐字段编辑态，免得下标指到另一批数据（上游 `remember(currentState.source)`）。
      if (state.source !== this.lastImportSource) {
        this.lastImportSource = state.source;
        this.importEditingIndex = -1;
      }
      this.importState = state;
      // 上游 `BatchImportDialog` 的三支：Loading / Error 走对话框，Success 走半模态列表。
      this.syncImportDialog();
    });
    model.initialize(context);
  }

  aboutToDisappear(): void {
    this.closeDeleteDialog();
    this.closeImportDialog();
    if (this.model !== undefined) {
      this.model.dispose();
      this.model = undefined;
    }
  }

  private dispatch(intent: ReplaceRuleIntent): void {
    if (this.model !== undefined) {
      this.model.onIntent(intent);
    }
  }

  /**
   * 上游 `val groups by viewModel.allGroups.collectAsState()` 与
   * `LaunchedEffect(groups, state.selectedGroup){ if (selectedGroup !in groups) SetGroup("全部") }`
   * （`ReplaceRuleScreen.kt:232-242`）。
   *
   * 本地没有 Flow，仓储的 `getGroups()` 读的是内存缓存，每次状态变更后现取一次即可。
   */
  private syncGroups(state: ReplaceRuleUiState): void {
    const groups: string[] = this.model === undefined ? [] : this.model.allGroups();
    this.groups = groups;
    const selected: string | undefined = state.selectedGroup;
    if (selected !== undefined && selected.length > 0 && !groups.includes(selected)) {
      this.dispatch(replaceRuleIntentSetGroup(REPLACE_GROUP_ALL));
    }
  }

  /**
   * 上游 `ReplaceRuleScreen.kt:114-136`：`ShowSnackbar` 带 `actionLabel`+`url` 时右侧多一个
   * 动作（上传成功 = 「复制链接」，点了把 url 写进剪贴板）；`:138-144` 的 `ShowMessage`
   * 走同一处提示。本地没有 snackbar，用带副按钮的对话框等价呈现。
   */
  private handleEffect(effect: ReplaceRuleEffect): void {
    if (effect.kind !== 'ShowMessage') {
      return;
    }
    if (effect.actionLabel.length > 0 && effect.url.length > 0) {
      const actionLabel: string = effect.actionLabel;
      const url: string = effect.url;
      this.getUIContext().showAlertDialog({
        title: effect.message,
        message: url,
        autoCancel: true,
        primaryButton: {
          value: '关闭',
          action: (): void => {
          }
        },
        secondaryButton: {
          value: actionLabel,
          action: (): void => {
            void this.copyToClipboard(url);
          }
        }
      });
      return;
    }
    this.onUnavailableAction(effect.message);
  }

  /** 上传成功后的「复制链接」：与标签规则页同一套写法（`DictionaryRulesPage.copyToClipboard`）。 */
  private async copyToClipboard(text: string): Promise<void> {
    try {
      const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
      await pasteboard.getSystemPasteboard().setData(data);
      this.onUnavailableAction('链接已复制');
    } catch (error) {
      AppLog.put(`复制链接失败：${(error as Error).message}`);
      this.onUnavailableAction('复制失败');
    }
  }

  // ---- 状态派生 ----

  /** 上游 `ReplaceRuleUiState.isSearch get() = interaction.isSearchMode`。 */
  private searchActive(): boolean {
    return this.uiState.interaction.isSearchMode;
  }

  /** 上游 `inSelectionMode = state.selectedIds.isNotEmpty()`。 */
  private selectionMode(): boolean {
    return this.uiState.selectedIds.length > 0;
  }

  /**
   * 上游 `DynamicTopAppBar.kt:72-78` 的标题三态：
   * 加载中 → `list_loading_title`；选择态 → `list_selected_count`（选中数 / 当前列表总数）；否则页面标题。
   * 上游 `selectionTitle` 在 `ReplaceRuleScreen` 未传，故走默认值。
   */
  private titleText(): string {
    if (replaceRuleIsLoading(this.uiState)) {
      return Strings.get('list_loading_title');
    }
    if (this.selectionMode()) {
      return Strings.format('list_selected_count', [this.uiState.selectedIds.length, this.uiState.items.length]);
    }
    return Strings.get('replace_purify');
  }

  /** 上游 `canReorder = state.sortMode == "asc" || state.sortMode == "desc"`（`:143-145`）。 */
  private canReorder(): boolean {
    return this.uiState.sortMode === 'asc' || this.uiState.sortMode === 'desc';
  }

  /** 上游 `tabItems = listOf("全部") + groups`。 */
  private tabTitles(): string[] {
    return [REPLACE_GROUP_ALL].concat(this.groups);
  }

  /** 上游 `selectedTabIndex = state.selectedGroup?.let(tabItems::indexOf)?.takeIf{ it >= 0 } ?: 0`。 */
  private selectedTabIndex(): number {
    const selected: string | undefined = this.uiState.selectedGroup;
    if (selected === undefined || selected.length === 0) {
      return 0;
    }
    const index: number = this.tabTitles().indexOf(selected);
    return index >= 0 ? index : 0;
  }

  private indexOfRow(id: string): number {
    for (let i = 0; i < this.uiState.items.length; i++) {
      if (`${this.uiState.items[i].id}` === id) {
        return i;
      }
    }
    return -1;
  }

  // ---- 顶栏「更多」菜单：上游 `dropDownMenuContent`（`ReplaceRuleScreen.kt:293-395`） ----

  @Builder
  private TopMenu() {
    UiMenuPanel({
      items: this.topMenuItems(),
      panelWidth: PROFILE_MENU_WIDTH,
      onSelect: (key: string) => { this.topMenuVisible = false; this.onTopMenuSelect(key); }
    })
  }

  /**
   * 上游 `dropDownMenuContent` 六项 + 一条 `PillDivider()`：
   * `import_str` / `group_management` / 分隔线 / `sort_old_first`("asc") /
   * `sort_new_first`("desc") / `sort_name_asc`("name_asc") / `sort_name_desc`("name_desc")。
   *
   * 后两项在名称排序下会额外弹一句 `drag_disabled_in_sort_mode`（此时 `canReorder` 为假）。
   */
  private topMenuItems(): UiMenuItem[] {
    return [
      { key: 'import', title: Strings.get('import_str') },
      { key: 'groups', title: Strings.get('group_management') },
      { key: 'divider_1', title: '', divider: true },
      { key: 'sort_asc', title: Strings.get('sort_old_first') },
      { key: 'sort_desc', title: Strings.get('sort_new_first') },
      { key: 'sort_name_asc', title: Strings.get('sort_name_asc') },
      { key: 'sort_name_desc', title: Strings.get('sort_name_desc') }
    ];
  }

  private onTopMenuSelect(key: string): void {
    if (key === 'import') {
      // 上游 `showImportSheet = true`：先弹来源选择（文件 / 网络），不是直接开文件选择器。
      this.sheetMode = 'import';
    } else if (key === 'groups') {
      this.sheetMode = 'groups';
    } else if (key === 'sort_asc') {
      this.dispatch(replaceRuleIntentSetSortMode('asc'));
    } else if (key === 'sort_desc') {
      this.dispatch(replaceRuleIntentSetSortMode('desc'));
    } else if (key === 'sort_name_asc') {
      this.dispatch(replaceRuleIntentSetSortMode('name_asc'));
      this.onUnavailableAction(Strings.get('drag_disabled_in_sort_mode'));
    } else if (key === 'sort_name_desc') {
      this.dispatch(replaceRuleIntentSetSortMode('name_desc'));
      this.onUnavailableAction(Strings.get('drag_disabled_in_sort_mode'));
    }
  }

  // ---- 行内「更多」菜单：上游 `dropdownContent`（`ReplaceRuleScreen.kt:455-475`） ----

  @Builder
  private RowMenu(item: ReplaceRuleItemUi) {
    UiMenuPanel({
      items: this.rowMenuItems(),
      panelWidth: PROFILE_MENU_WIDTH,
      onSelect: (key: string) => { this.rowMenuKey = ''; this.onRowMenuSelect(item, key); }
    })
  }

  /** 上游行内菜单只有置顶 / 置底 / 删除三项；编辑靠行尾 edit 图标，不在这里。 */
  private rowMenuItems(): UiMenuItem[] {
    return [
      { key: 'top', title: Strings.get('move_to_top') },
      { key: 'bottom', title: Strings.get('move_to_bottom') },
      { key: 'delete', title: Strings.get('delete') }
    ];
  }

  private onRowMenuSelect(item: ReplaceRuleItemUi, key: string): void {
    const rule: ReplaceRule = replaceRuleItemUiToEntity(item);
    if (key === 'top') {
      this.dispatch(replaceRuleIntentToTop(rule));
    } else if (key === 'bottom') {
      this.dispatch(replaceRuleIntentToBottom(rule));
    } else if (key === 'delete') {
      this.openDeleteRule(rule);
    }
  }

  // ---- 选择态工具栏的「更多」：上游 `secondaryActions` 五项的菜单形态 ----

  @Builder
  private SelectionMoreMenu() {
    UiMenuPanel({
      items: this.selectionMoreItems(),
      panelWidth: PROFILE_MENU_WIDTH,
      onSelect: (key: string) => { this.selectionMoreVisible = false; this.onSelectionMoreSelect(key); }
    })
  }

  /** 上游 `selectionSecondaryActions` 顺序固定：enable → disable_selection → to_top → to_bottom → export。 */
  private selectionMoreItems(): UiMenuItem[] {
    return [
      { key: 'enable', title: Strings.get('enable') },
      { key: 'disable', title: Strings.get('disable_selection') },
      { key: 'top', title: Strings.get('to_top') },
      { key: 'bottom', title: Strings.get('to_bottom') },
      { key: 'export', title: Strings.get('export') }
    ];
  }

  private onSelectionMoreSelect(key: string): void {
    // 契约里选中集合是 string 主键（`ListUiState.selectedIds: string[]`），批量 intent 收 number[]，
    // 这里转一次，与 `BaseRuleViewModel` 的统一 string 主键口径一致。
    const ids: number[] = this.uiState.selectedIds.map((value: string) => Number.parseInt(value, 10));
    if (key === 'enable') {
      this.dispatch(replaceRuleIntentEnableSelection());
    } else if (key === 'disable') {
      this.dispatch(replaceRuleIntentDisableSelection());
    } else if (key === 'top') {
      this.dispatch(replaceRuleIntentTopSelectByIds(ids));
    } else if (key === 'bottom') {
      this.dispatch(replaceRuleIntentBottomSelectByIds(ids));
    } else if (key === 'export') {
      // 上游 `export` 动作只是 `showExportSheet = true`，具体走「系统文件夹选择器」还是
      // 「上传 URL」在面板里再选。
      this.sheetMode = 'export';
    }
  }

  // ---- 删除确认：上游 `AppAlertDialog(title = delete, text = sure_del)` ----

  private openDeleteRule(rule: ReplaceRule): void {
    this.pendingDeleteRule = rule;
    this.deleteDialogMode = 'rule';
    this.syncDeleteDialog();
  }

  /** 上游 `RuleListScaffold.kt:100-115`：主操作只把开关打开，确认后才删。 */
  private requestDeleteSelected(): void {
    this.deleteDialogMode = 'selected';
    this.syncDeleteDialog();
  }

  private syncDeleteDialog(): void {
    if (this.deleteDialogMode.length === 0) {
      this.closeDeleteDialog();
      return;
    }
    if (this.deleteDialogId >= 0) {
      return;
    }
    this.deleteDialogBuilder = (): void => {
      this.DeleteConfirmDialog();
    };
    this.getUIContext().getPromptAction().openCustomDialog({
      builder: this.deleteDialogBuilder,
      autoCancel: false,
      alignment: DialogAlignment.Center
    }).then((dialogId: number) => {
      this.deleteDialogId = dialogId;
    }).catch((error: Error) => {
      console.warn('打开删除确认对话框失败:', error);
    });
  }

  private closeDeleteDialog(): void {
    if (this.deleteDialogId >= 0) {
      try {
        this.getUIContext().getPromptAction().closeCustomDialog(this.deleteDialogId);
      } catch (error) {
        console.warn('关闭删除确认对话框失败:', error);
      }
    }
    this.deleteDialogId = -1;
    this.deleteDialogMode = '';
    this.pendingDeleteRule = undefined;
  }

  private confirmDelete(): void {
    const mode: string = this.deleteDialogMode;
    const rule: ReplaceRule | undefined = this.pendingDeleteRule;
    this.closeDeleteDialog();
    if (mode === 'rule' && rule !== undefined) {
      this.dispatch(replaceRuleIntentDeleteRule(rule));
    } else if (mode === 'selected') {
      this.dispatch(replaceRuleIntentDeleteSelection());
    }
  }

  @Builder
  private DeleteConfirmDialog() {
    AppAlertDialog({
      title: Strings.get('delete'),
      text: Strings.get('sure_del'),
      confirmText: Strings.get('ok'),
      dismissText: Strings.get('cancel'),
      onConfirm: (): void => { this.confirmDelete(); },
      onDismiss: (): void => { this.closeDeleteDialog(); }
    })
  }

  /**
   * 上游 `BatchImportDialog`（`ImportComponents.kt:111-165`）的 Loading / Error 两支。
   *
   * `Success` 由 `bindSheet(importState.kind === IMPORT_STATE_SUCCESS)` 承载列表态；
   * 前两支没有对应的半模态形态，用 `openCustomDialog` 承载 `AppAlertDialog`。
   */
  private syncImportDialog(): void {
    const kind: string = this.importState.kind;
    const needDialog: boolean = kind === IMPORT_STATE_LOADING || kind === IMPORT_STATE_ERROR;
    if (!needDialog) {
      this.closeImportDialog();
      return;
    }
    if (this.importDialogId >= 0) {
      // 已经在显示：内容跟着 importState 走，不用重开。
      return;
    }
    this.importDialogBuilder = (): void => { this.ImportStateDialog(); };
    this.getUIContext().getPromptAction().openCustomDialog({
      builder: this.importDialogBuilder,
      autoCancel: false,
      alignment: DialogAlignment.Center
    }).then((dialogId: number) => {
      this.importDialogId = dialogId;
    }).catch((error: Error) => {
      console.warn('打开导入状态对话框失败:', error);
    });
  }

  private closeImportDialog(): void {
    if (this.importDialogId >= 0) {
      // 对话框已被系统回收时会抛 100001，吞掉即可。
      try {
        this.getUIContext().getPromptAction().closeCustomDialog(this.importDialogId);
      } catch (error) {
        console.warn('关闭导入状态对话框失败:', error);
      }
      this.importDialogId = -1;
    }
  }

  @Builder
  private ImportStateDialog() {
    AppAlertDialog({
      title: this.importState.kind === IMPORT_STATE_ERROR ? '错误' : '加载中…',
      text: this.importState.kind === IMPORT_STATE_ERROR ? this.importState.msg : '',
      confirmText: '确认',
      showDismiss: false,
      onConfirm: (): void => {
        this.closeImportDialog();
        this.dispatch(replaceRuleIntentCancelImport());
      }
    })
  }

  // ---- 导入导出：页面只负责选文件，内容解析与落盘在容器 ----

  /** 上游 `FilePickerSheet(onSelectSysFile)`：选一个 json/txt 交给 `ImportSource`。 */
  private async pickImportFile(): Promise<void> {
    try {
      const context = this.getUIContext().getHostContext();
      if (context === undefined) {
        return;
      }
      // 后缀过滤与 8 MB 上限由仓储统一管（`ReplaceRuleRepository.pickImportFile`）。
      const text: string = await appContainer().replaceRule.pickImportFile(context);
      if (text.length === 0) {
        return;
      }
      await this.importFromText(text);
    } catch (error) {
      this.onUnavailableAction(`读取规则文件失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /** 上游 `exportDoc = rememberLauncherForActivityResult(CreateDocument("application/json"))`，默认名 `exportReplaceRule.json`。 */
  private async pickExportFile(): Promise<void> {
    try {
      const options: picker.DocumentSaveOptions = new picker.DocumentSaveOptions();
      options.newFileNames = ['exportReplaceRule.json'];
      options.fileSuffixChoices = ['JSON 规则|.json'];
      const context = this.getUIContext().getHostContext();
      if (context === undefined) {
        return;
      }
      const uris: string[] = await new picker.DocumentViewPicker(context).save(options);
      if (uris.length === 0) {
        return;
      }
      this.dispatch(replaceRuleIntentExportSelection(uris[0]));
    } catch (error) {
      this.onUnavailableAction('选择保存位置失败');
    }
  }

  /**
   * 网络导入 / 文件导入共用的入口：把地址或直接粘贴的 JSON 解析成文本再交给容器。
   *
   * 上游这段在 `BaseRuleViewModel.resolveSource` 里，本地容器只接收已解析文本，
   * 所以页面先解析——与标签规则页 `importFromText` 同一套。
   */
  private async importFromText(raw: string): Promise<void> {
    try {
      const resolved: string = await ImportTextSource.resolveText(raw);
      this.dispatch(replaceRuleIntentImportSource(resolved));
    } catch (error) {
      this.onUnavailableAction(error instanceof Error ? error.message : String(error));
    }
  }

  // ---- 来源选择半模态：对齐上游 `FilePickerSheet` / `OptionSheet` ----

  /**
   * 上游 `ReplaceRuleScreen.kt:166-189` 的导入 `FilePickerSheet(title = import_replace_rule)`：
   * `onSelectSysFile`（系统文件选择器）+ `onManualInput`（输入 URL）两项。
   */
  @Builder
  private importSourceSheet() {
    Column() {
      Row() {
        Text(Strings.get('import_replace_rule')).fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary)
      }.width('100%').padding({ left: 18, right: 18, top: 14, bottom: 12 })
      Row({ space: 12 }) {
        this.sourceOption('uploadFile', Strings.get('sys_file_picker'), (): void => {
          this.sheetMode = '';
          void this.pickImportFile();
        })
        this.sourceOption('profileNoteAdd', Strings.get('manual_input'), (): void => {
          this.sheetMode = 'urlInput';
          this.draftImportUrl = '';
        })
      }.width('100%').padding({ left: 18, right: 18 }).alignItems(VerticalAlign.Top)
      Column().height(24)
    }.width('100%')
  }

  /**
   * 上游 `ReplaceRuleScreen.kt:191-203` 的导出 `FilePickerSheet`：
   * `onSelectSysDir`（系统文件夹选择器）+ `onUpload`（上传 URL）两项。
   */
  @Builder
  private exportSheet() {
    Column() {
      Row() {
        Text(Strings.get('export')).fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary)
      }.width('100%').padding({ left: 18, right: 18, top: 14, bottom: 12 })
      Row({ space: 12 }) {
        this.sourceOption('folderOpen', Strings.get('sys_folder_picker'), (): void => {
          this.sheetMode = '';
          void this.pickExportFile();
        })
        this.sourceOption('cloudUpload', Strings.get('upload_url'), (): void => {
          this.sheetMode = '';
          this.dispatch(replaceRuleIntentUploadSelection());
        })
      }.width('100%').padding({ left: 18, right: 18 }).alignItems(VerticalAlign.Top)
      Column().height(24)
    }.width('100%')
  }

  /** 上游 `OptionCard`（`OptionSheet.kt:54-87`）：图标 32 + 文案，100 高、圆角 12。 */
  @Builder
  private sourceOption(icon: AppGlyphName, label: string, action: () => void) {
    Column({ space: 8 }) {
      AppGlyph({ name: icon, glyphSize: 32, tint: this.themeColorAccent })
      Text(label).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary)
        .maxLines(1).textAlign(TextAlign.Center)
    }.layoutWeight(1).height(100).justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
      .backgroundColor(this.themeColorSurfacePrimary).borderRadius(12)
      .onClick(action)
  }

  /** 上游 `SourceInputDialog(title = import_on_line)`：一个输入框 + 取消/确认。 */
  @Builder
  private urlInputSheet() {
    Column() {
      Text(Strings.get('import_on_line')).fontSize(HEADLINE_SMALL).fontWeight(FontWeight.Medium)
        .fontColor(this.themeColorTextPrimary)
        .width('100%').padding({ left: 18, right: 18, top: 16, bottom: 10 })
      TextArea({ placeholder: Strings.get('input_url_or_json_hint'), text: this.draftImportUrl })
        .fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary)
        .placeholderColor(this.themeColorTextTertiary)
        .backgroundColor('#24252C').borderRadius(12).height(120).padding(12)
        .width('calc(100% - 36vp)').margin({ left: 18, right: 18 })
        .onChange((value: string) => { this.draftImportUrl = value; })
      Row() {
        Text(Strings.get('cancel')).fontSize(LABEL_LARGE).fontColor(this.themeColorTextTertiary)
          .layoutWeight(1).textAlign(TextAlign.Center).padding({ top: 14, bottom: 14 })
          .onClick(() => { this.sheetMode = ''; })
        Text(Strings.get('ok')).fontSize(LABEL_LARGE).fontColor(this.themeColorAccent)
          .layoutWeight(1).textAlign(TextAlign.Center).padding({ top: 14, bottom: 14 })
          .onClick(() => {
            const text: string = this.draftImportUrl.trim();
            if (text.length === 0) {
              return;
            }
            this.sheetMode = '';
            void this.importFromText(text);
          })
      }.width('100%').padding({ left: 8, right: 8, top: 12, bottom: 12 })
    }.width('100%').alignItems(HorizontalAlign.Start).backgroundColor('#17181E')
  }

  /**
   * 分组管理面板：上游 `GroupManageBottomSheet`（`ReplaceRuleScreen.kt:269-276`）。
   * 面板内部自己从仓储重读分组，所以两个回调都要等落盘完成再返回（`awaitIdle`）。
   */
  @Builder
  private groupSheet() {
    ReplaceRuleGroupSheet({
      groups: this.groups,
      onRenameGroup: (oldName: string, newName: string): Promise<void> => {
        this.dispatch(replaceRuleIntentUpGroup(oldName, newName));
        return this.model === undefined ? Promise.resolve() : this.model.awaitIdle();
      },
      onRemoveGroup: (name: string): Promise<void> => {
        this.dispatch(replaceRuleIntentDeleteGroup(name));
        return this.model === undefined ? Promise.resolve() : this.model.awaitIdle();
      },
      onDeleteGroups: (names: string[]): Promise<void> => {
        this.dispatch(replaceRuleIntentDeleteGroups(names));
        return this.model === undefined ? Promise.resolve() : this.model.awaitIdle();
      },
      onClose: (): void => { this.sheetMode = ''; },
      onUnavailableAction: (message: string): void => { this.onUnavailableAction(message); }
    })
  }

  /** 四个来源面板共用同一个 bindSheet，按 `sheetMode` 分发（ArkUI 一个节点只能绑一个半模态）。 */
  @Builder
  private sheetContent() {
    if (this.sheetMode === 'import') {
      this.importSourceSheet()
    } else if (this.sheetMode === 'export') {
      this.exportSheet()
    } else if (this.sheetMode === 'urlInput') {
      this.urlInputSheet()
    } else if (this.sheetMode === 'groups') {
      this.groupSheet()
    }
  }

  // ---- 导入预览面板：上游 `BatchImportDialog`（`ImportComponents.kt:111-260`） ----

  private importSelectedCount(): number {
    let count: number = 0;
    for (let i = 0; i < this.importState.items.length; i++) {
      if (this.importState.items[i].isSelected) {
        count += 1;
      }
    }
    return count;
  }

  private importAllSelected(): boolean {
    return this.importState.items.length > 0 && this.importSelectedCount() === this.importState.items.length;
  }

  /** 上游 `sheetTitle` 三态：编辑态取条目名 / 有选中取「已选 n / m」/ 否则总标题。 */
  private importSheetTitle(): string {
    if (this.importEditingIndex >= 0 && this.importEditingIndex < this.importState.items.length) {
      return this.importState.items[this.importEditingIndex].data.name;
    }
    const selected: number = this.importSelectedCount();
    if (selected > 0) {
      return Strings.format('select_count', [selected, this.importState.items.length]);
    }
    return Strings.get('import_replace_rule');
  }

  /** 上游 `ImportStatus` 四态文案（`ImportComponents.kt:361-367`）。 */
  private importStatusLabel(status: ImportStatus): string {
    if (status === ImportStatus.New) {
      return Strings.get('import_status_new');
    }
    if (status === ImportStatus.Update) {
      return '更新';
    }
    if (status === ImportStatus.Existing) {
      return Strings.get('import_status_existing');
    }
    return '错误';
  }

  /** 上游四态四色：新增 primary / 更新 secondary / 错误 error / 其余 outline（`:368-373`）。 */
  private importStatusColor(status: ImportStatus): string {
    if (status === ImportStatus.New) {
      return this.themeColorPrimary;
    }
    if (status === ImportStatus.Update) {
      return this.themeColorSecondary;
    }
    if (status === ImportStatus.Error) {
      return this.themeColorError;
    }
    return this.themeColorOutline;
  }

  private openImportEditor(index: number): void {
    if (index < 0 || index >= this.importState.items.length) {
      return;
    }
    const rule: ReplaceRule = this.importState.items[index].data;
    this.importEditingIndex = index;
    this.draftName = rule.name;
    this.draftGroup = rule.group;
    this.draftPattern = rule.pattern;
    this.draftReplacement = rule.replacement;
    this.draftScope = rule.scope;
    this.draftExcludeScope = rule.excludeScope;
    this.draftScopeTitle = rule.scopeTitle;
    this.draftScopeContent = rule.scopeContent;
    this.draftIsEnabled = rule.isEnabled;
    this.draftIsRegex = rule.isRegex;
    this.draftTimeout = `${rule.timeoutMillisecond}`;
  }

  private submitImportEdit(): void {
    if (this.importEditingIndex < 0 || this.importEditingIndex >= this.importState.items.length) {
      return;
    }
    const original: ReplaceRule = this.importState.items[this.importEditingIndex].data;
    const parsedTimeout: number = Number.parseInt(this.draftTimeout, 10);
    const updated: ReplaceRule = {
      id: original.id,
      name: this.draftName,
      group: this.draftGroup,
      pattern: this.draftPattern,
      replacement: this.draftReplacement,
      scope: this.draftScope,
      scopeTitle: this.draftScopeTitle,
      scopeContent: this.draftScopeContent,
      excludeScope: this.draftExcludeScope,
      isEnabled: this.draftIsEnabled,
      isRegex: this.draftIsRegex,
      timeoutMillisecond: Number.isNaN(parsedTimeout) ? original.timeoutMillisecond : parsedTimeout,
      order: original.order
    };
    this.dispatch(replaceRuleIntentUpdateImportItem(this.importEditingIndex, updated));
  }

  @Builder
  private ImportFieldInput(label: string, value: string, onChange: (value: string) => void) {
    Row() {
      Text(label).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
        .width(96).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      TextInput({ text: value })
        .fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary).placeholderColor(this.themeColorTextTertiary)
        .backgroundColor('#24252C').borderRadius(8).height(48).padding({ left: 14, right: 14 })
        .layoutWeight(1).onChange(onChange)
    }.width('100%').padding({ left: 14, right: 14, top: 6, bottom: 6 })
  }

  @Builder
  private ImportFieldSwitch(label: string, checked: boolean, onChange: (value: boolean) => void) {
    Row() {
      Text(label).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary).layoutWeight(1)
      UiSwitchControl({ checked: checked, interactive: false, scaleValue: 0.8 })
        .onClick(() => onChange(!checked))
    }.width('100%').padding({ left: 14, right: 14, top: 10, bottom: 10 })
      .backgroundColor('#24252C').borderRadius(8).margin({ top: 6 })
  }

  @Builder
  private ImportEditForm() {
    Column() {
      this.ImportFieldInput('名称', this.draftName, (value: string) => { this.draftName = value; })
      this.ImportFieldInput('分组', this.draftGroup, (value: string) => { this.draftGroup = value; })
      this.ImportFieldInput('正则', this.draftPattern, (value: string) => { this.draftPattern = value; })
      this.ImportFieldInput('替换为', this.draftReplacement, (value: string) => { this.draftReplacement = value; })
      this.ImportFieldInput('生效范围', this.draftScope, (value: string) => { this.draftScope = value; })
      this.ImportFieldInput('排除范围', this.draftExcludeScope, (value: string) => { this.draftExcludeScope = value; })
      this.ImportFieldInput('超时(ms)', this.draftTimeout, (value: string) => { this.draftTimeout = value; })
      this.ImportFieldSwitch('作用于标题', this.draftScopeTitle, (value: boolean) => { this.draftScopeTitle = value; })
      this.ImportFieldSwitch('作用于正文', this.draftScopeContent, (value: boolean) => { this.draftScopeContent = value; })
      this.ImportFieldSwitch('启用', this.draftIsEnabled, (value: boolean) => { this.draftIsEnabled = value; })
      this.ImportFieldSwitch('正则表达式', this.draftIsRegex, (value: boolean) => { this.draftIsRegex = value; })
      Row() {
        Text(Strings.get('cancel')).fontSize(LABEL_LARGE).fontColor(this.themeColorTextTertiary)
          .layoutWeight(1).textAlign(TextAlign.Center).padding({ top: 14, bottom: 14 })
          .onClick(() => { this.importEditingIndex = -1; })
        Text(Strings.get('ok')).fontSize(LABEL_LARGE).fontColor(this.themeColorAccent)
          .layoutWeight(1).textAlign(TextAlign.Center).padding({ top: 14, bottom: 14 })
          .onClick(() => { this.submitImportEdit(); })
      }.width('100%').margin({ top: 8 })
    }.width('100%').alignItems(HorizontalAlign.Start)
  }

  @Builder
  private ImportItemRow(wrapper: ImportItemWrapper<ReplaceRule>, index: number) {
    Row() {
      // 上游 `AppCheckbox`：勾选 glyph 20。
      AppGlyph({
        name: wrapper.isSelected ? 'profileCheck' : 'profileClose',
        glyphSize: 20,
        tint: wrapper.isSelected ? this.themeColorAccent : this.themeColorTextTertiary
      }).margin({ right: 12 })
      Column() {
        // 上游 `itemTitle = { rule -> rule.name }`。
        Text(wrapper.data.name).fontSize(BODY_MEDIUM)
          .fontColor(this.themeColorTextPrimary).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%').textAlign(TextAlign.Start)
        // 上游 `itemSubtitle = { rule -> rule.group?.takeIf { it.isNotBlank() } }`。
        if (wrapper.data.group.length > 0) {
          Text(wrapper.data.group).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%').textAlign(TextAlign.Start).margin({ top: 2 })
        }
      }.layoutWeight(1).constraintSize({ minWidth: 0 }).alignItems(HorizontalAlign.Start)
      Text(this.importStatusLabel(wrapper.status)).fontSize(LABEL_MEDIUM)
        .fontColor(this.importStatusColor(wrapper.status)).margin({ left: 8 })
      // 上游每行右侧的「详情」键：进入逐字段编辑。
      Stack({ alignContent: Alignment.Center }) {
        AppGlyph({ name: 'info', glyphSize: 18, tint: this.themeColorTextTertiary })
      }.width(32).height(32).margin({ left: 4 })
        .accessibilityText(Strings.get('details'))
        .onClick(() => { this.openImportEditor(index); })
    }.width('100%').padding(14)
      .backgroundColor(this.themeColorSurfaceTertiary).borderRadius(14)
      .onClick(() => { this.dispatch(replaceRuleIntentToggleImportSelection(index)); })
  }

  @Builder
  private BatchImportSheet() {
    Column() {
      Row() {
        if (this.importEditingIndex >= 0) {
          Stack({ alignContent: Alignment.Center }) {
            Image($r('app.media.reader_back')).width(20).height(20).fillColor(this.themeColorTextSecondary)
          }.width(40).height(40).margin({ right: 4 })
            .accessibilityText(Strings.get('back'))
            .onClick(() => { this.importEditingIndex = -1; })
        }
        Text(this.importSheetTitle()).fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary).layoutWeight(1)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        if (this.importEditingIndex < 0 && this.importSelectedCount() > 0) {
          // 上游非编辑态、有选中时右侧是确认键（`onConfirm = SaveImportedRules`）。
          Stack({ alignContent: Alignment.Center }) {
            AppGlyph({ name: 'profileCheck', glyphSize: 20, tint: this.themeColorAccent })
          }.width(40).height(40)
            .accessibilityText(Strings.get('ok'))
            .onClick(() => { this.dispatch(replaceRuleIntentSaveImportedRules()); })
        }
      }.width('100%').padding({ left: 18, right: 12, top: 14, bottom: 10 })

      if (this.importEditingIndex >= 0) {
        Scroll() {
          this.ImportEditForm()
        }.width('100%').layoutWeight(1).scrollBar(BarState.Off)
      } else {
        // 上游非编辑态顶部的「全选 / 取消」一行。
        Row() {
          Text(this.importAllSelected() ? '全不选' : Strings.get('select_all'))
            .fontSize(TITLE_SMALL).fontColor(this.themeColorAccent).layoutWeight(1)
            .onClick(() => { this.dispatch(replaceRuleIntentToggleImportAll(!this.importAllSelected())); })
          Text(Strings.get('cancel')).fontSize(TITLE_SMALL).fontColor(this.themeColorTextTertiary)
            .onClick(() => { this.dispatch(replaceRuleIntentCancelImport()); })
        }.width('100%').padding({ left: 18, right: 18, top: 4, bottom: 8 })

        List({ space: 8 }) {
          ForEach(this.importState.items, (wrapper: ImportItemWrapper<ReplaceRule>, index: number) => {
            ListItem() {
              this.ImportItemRow(wrapper, index)
            }
          }, (wrapper: ImportItemWrapper<ReplaceRule>, index: number) =>
            `replace_import_${index}_${wrapper.isSelected ? 1 : 0}_${wrapper.status}_${this.importState.version}`)
        }
        .width('100%').layoutWeight(1).padding({ left: 16, right: 16, bottom: 16 })
        .scrollBar(BarState.Off).edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
      }
    }.width('100%').height('100%')
  }

  // ---- 列表行：对齐上游 `ReorderableSelectionItem` ----

  /**
   * 上游 `itemDescription = listOfNotNull(name, pattern.takeIf{isNotBlank}, enabledState, reorderHint)
   * .joinToString()`（`ReplaceRuleScreen.kt:413-475`）。
   */
  private itemDescription(item: ReplaceRuleItemUi): string {
    const parts: string[] = [item.name];
    if (item.pattern.length > 0) {
      parts.push(item.pattern);
    }
    parts.push(item.isEnabled ? Strings.get('enabled') : Strings.get('disabled'));
    if (this.canReorder() && !this.selectionMode()) {
      parts.push(Strings.get('a11y_long_press_reorder'));
    }
    return parts.join(', ');
  }

  /**
   * 行尾右侧三项，顺序与上游 `SelectionItemCardContent` 一致（`SelectionItemCard.kt:236-286`）：
   * `onEnabledChange` 的开关 → `onClickEdit` 的编辑键 → `dropdownContent` 的更多键。
   */
  @Builder
  private RowActions(item: ReplaceRuleItemUi) {
    UiSwitchControl({
      checked: item.isEnabled,
      scaleValue: 0.8,
      onChange: (enabled: boolean) => {
        this.dispatch(replaceRuleIntentSetRuleEnabled(item.id, enabled));
      }
    })
    SmallPlainIconButton({
      icon: 'edit',
      iconSize: 20,
      label: Strings.format('a11y_edit_named', [item.name]),
      onSelect: () => { this.onEditRule(item.id); }
    })
    Stack({ alignContent: Alignment.Center }) {
      AppGlyph({ name: 'more', glyphSize: 20, tint: this.themeColorOnSurfaceVariant })
    }.width(32).height(32)
      .accessibilityText(Strings.format('a11y_more_actions_for', [item.name]))
      .onClick(() => { this.rowMenuKey = this.rowMenuKey === `${item.id}` ? '' : `${item.id}`; })
      .bindPopup(this.rowMenuKey === `${item.id}`, {
        builder: (): void => { this.RowMenu(item); },
        placement: Placement.BottomRight,
        popupColor: '#00000000',
        enableArrow: false,
        autoCancel: true,
        width: PROFILE_MENU_WIDTH,
        onStateChange: (event: PopupStateChangeParam) => {
          if (!event.isVisible && this.rowMenuKey === `${item.id}`) {
            this.rowMenuKey = '';
          }
        }
      })
  }

  @Builder
  private ruleRow(item: ReplaceRuleItemUi) {
    SelectionItemCard({
      title: item.name,
      isSelected: this.uiState.selectedIds.includes(`${item.id}`),
      inSelectionMode: this.selectionMode(),
      contentDescription: this.itemDescription(item),
      hasTrailingAction: true,
      // 上游 `onToggleSelection = ToggleSelection(ui.id)`：整行点击只切换选中，编辑靠行尾 edit 键。
      onToggleSelection: (): void => { this.dispatch(replaceRuleIntentToggleSelection(item.id)); },
      trailingAction: (): void => { this.RowActions(item); }
    })
  }

  @Builder
  private dragFollowPreview(item: ReplaceRuleItemUi) {
    Text(item.name).fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary)
      .padding({ left: 14, right: 14, top: 10, bottom: 10 })
      .backgroundColor(this.themeColorSurfaceTertiary).borderRadius(14)
  }

  private beginRowDrag(key: string): void {
    this.dragRowKey = key;
  }

  private endRowDrag(): void {
    this.dragRowKey = '';
  }

  /**
   * 拖拽落点：把源行搬到 insertIndex 处，再一次性落库。
   * 对齐上游 `LaunchedEffect(isAnyItemDragging){ if (!it) SaveSortOrder }`（`:232-236`）。
   */
  private commitRowDrop(insertIndex: number): void {
    const from: number = this.indexOfRow(this.dragRowKey);
    this.endRowDrag();
    if (from < 0) {
      return;
    }
    let to: number = insertIndex;
    if (to > from) {
      to -= 1;
    }
    if (to < 0) {
      to = 0;
    }
    if (to >= this.uiState.items.length) {
      to = this.uiState.items.length - 1;
    }
    if (to === from) {
      return;
    }
    this.dispatch(replaceRuleIntentMoveItem(from, to));
    this.dispatch(replaceRuleIntentSaveSortOrder());
  }

  @Builder
  private ruleList() {
    List({ space: 8, scroller: this.listScroller }) {
      ForEach(this.uiState.items, (item: ReplaceRuleItemUi) => {
        ListItem() {
          this.ruleRow(item)
        }
      }, (item: ReplaceRuleItemUi) =>
        `${item.id}_${item.isEnabled ? 1 : 0}_${this.uiState.selectedIds.includes(`${item.id}`) ? 1 : 0}`)
    }
    .width('100%')
    .height('100%')
    .padding({ left: 16, right: 16, top: 8, bottom: 120 })
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
    .editMode(true)
    .onItemDragStart((_event: ItemDragInfo, itemIndex: number) => {
      if (itemIndex < 0 || itemIndex >= this.uiState.items.length) {
        return undefined;
      }
      // 上游 `canReorder && !inSelectionMode` 才挂拖拽手柄；搜索态下顺序不代表真实顺序，也不拖。
      if (this.searchActive() || this.selectionMode() || !this.canReorder()) {
        return undefined;
      }
      this.beginRowDrag(`${this.uiState.items[itemIndex].id}`);
      return this.dragFollowPreview(this.uiState.items[itemIndex]);
    })
    .onItemDrop((_event: ItemDragInfo, _itemIndex: number, insertIndex: number, isSuccess: boolean) => {
      if (isSuccess) {
        this.commitDropSafe(insertIndex);
      } else {
        this.endRowDrag();
      }
    })
  }

  /** `onItemDrop` 的回调里不能直接调带返回值的普通方法，包一层。 */
  private commitDropSafe(insertIndex: number): void {
    this.commitRowDrop(insertIndex);
  }

  /**
   * 选择态浮动工具栏，对齐上游 `SelectionBottomBar.kt` 的 M3 分支（`:150-260`）：
   * `HorizontalFloatingToolbar(expanded = true)` —— 左端全选 + 反选，右端「更多」弹次操作菜单，
   * 中间是宽 64dp 的填充按钮（主操作 = 删除，`secondaryContainer` 底）。
   *
   * 上游它是 `align(BottomCenter) + padding(bottom = 16.dp + ScreenOffset) + zIndex(1f)`
   * 叠在列表上方，不是把列表挤上去（`ListScaffold.kt:133-150`），所以这里用 Stack 覆盖。
   */
  @Builder
  private SelectionToolbar() {
    Row() {
      SmallPlainIconButton({
        icon: 'selectAll',
        iconSize: 20,
        label: Strings.get('select_all'),
        onSelect: () => { this.dispatch(replaceRuleIntentSelectAll()); }
      })
      SmallPlainIconButton({
        icon: 'profileRefresh',
        iconSize: 20,
        label: Strings.get('invert_selection'),
        onSelect: () => { this.dispatch(replaceRuleIntentInvertSelection()); }
      })
      Blank().layoutWeight(1)
      Stack({ alignContent: Alignment.Center }) {
        AppGlyph({ name: 'more', glyphSize: 20, tint: this.themeColorOnSurfaceVariant })
      }.width(40).height(40)
        .accessibilityText(Strings.get('more_menu'))
        .onClick(() => { this.selectionMoreVisible = !this.selectionMoreVisible; })
        .bindPopup(this.selectionMoreVisible, {
          builder: (): void => { this.SelectionMoreMenu(); },
          placement: Placement.Bottom,
          popupColor: '#00000000',
          enableArrow: false,
          autoCancel: true,
          width: PROFILE_MENU_WIDTH,
          onStateChange: (event: PopupStateChangeParam) => {
            this.selectionMoreVisible = event.isVisible;
          }
        })
      // 上游 primaryAction 是 64dp 的 FilledIconButton + PlainTooltip（SelectionBottomBar.kt:223-245）：
      // 文字只在长按气泡里，按钮本体为纯图标；此前常驻「删除」文字是缺 tooltip 的近似实现。
      FilledTooltipIconButton({
        icon: 'delete',
        label: Strings.get('delete'),
        buttonRadius: 16,
        onAction: () => { this.requestDeleteSelected(); }
      })
    }
    .width('calc(100% - 32vp)').padding({ left: 8, right: 8, top: 8, bottom: 8 })
    .backgroundColor(this.themeColorSurfaceElevated)
    .borderRadius(16)
    .shadow({ radius: 6, color: '#33000000', offsetY: 3 })
    .margin({ bottom: 16 + this.appBottomInset })
  }

  build() {
    Column() {
      Row() {
        Stack({ alignContent: Alignment.Center }) {
          Row().width(32).height(32).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary)).borderRadius(16)
          if (this.selectionMode()) {
            // 上游 `DynamicTopAppBar` 选择态：返回键换 Close（收起选择），不是退出页面。
            AppGlyph({ name: 'profileClose', glyphSize: 20, tint: this.themeColorTextSecondary })
          } else {
            Image($r('app.media.reader_back')).width(20).height(20).fillColor(this.themeColorTextSecondary)
          }
        }.width(40).height(40)
          .onClick(() => {
            if (this.selectionMode()) {
              this.dispatch(replaceRuleIntentClearSelection());
            } else {
              this.onBack();
            }
          })
          // 上游取 DynamicTopAppBar.kt:89 back / 选择态 close
          .accessibilityText(this.selectionMode() ? Strings.get('close') : Strings.get('back'))
        Blank().layoutWeight(1)
        // 上游选择态收起 topBarActions（`keepActionsInSelection = false` 的默认行为）。
        if (!this.selectionMode()) {
          Stack({ alignContent: Alignment.Center }) {
            Row().width(32).height(32).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary)).borderRadius(16)
            AppGlyph({ name: 'search', glyphSize: 20, tint: this.themeColorTextSecondary })
          }.width(40).height(40)
            .onClick(() => {
              // 上游 `onSearchToggle = SetSearchMode`：搜索开关由容器持有，页面不另存一份状态。
              this.dispatch(replaceRuleIntentSetSearchMode(!this.searchActive()));
            })
            // 上游取 DynamicTopAppBar.kt:102 search
            .accessibilityText(Strings.get('search'))
          Stack({ alignContent: Alignment.Center }) {
            Row().width(32).height(32).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary)).borderRadius(16)
            AppGlyph({ name: 'more', glyphSize: 20, tint: this.themeColorTextSecondary })
          }.width(40).height(40)
            .onClick(() => { this.topMenuVisible = !this.topMenuVisible; })
            // 上游取 DynamicTopAppBar.kt:113 more_menu
            .accessibilityText(Strings.get('more_menu'))
            .bindPopup(this.topMenuVisible, {
              builder: (): void => { this.TopMenu(); },
              placement: Placement.BottomRight,
              popupColor: '#00000000',
              enableArrow: false,
              autoCancel: true,
              width: PROFILE_MENU_WIDTH,
              onStateChange: (event: PopupStateChangeParam) => { this.topMenuVisible = event.isVisible; }
            })
        }
      }.width('100%').height(40).padding({ left: 11, right: 12 }).margin({ top: this.appTopInset - 8 })

      // 上游 `DynamicTopAppBar.kt:72-78`：`isLoading` → `list_loading_title`；选择态 → `selectionTitle`
      // 缺省为 `list_selected_count`「已选择 %1$d/%2$d」（选中数 / 当前列表总数）；否则页面标题。
      Text(this.titleText())
        .fontSize(PROFILE_PAGE_TITLE_SIZE).fontWeight(FontWeight.Regular).fontColor(this.themeColorTextPrimary)
        .width('100%').padding({ left: 12, right: 18, top: 12 })

      if (this.searchActive()) {
        Row() {
          AppGlyph({ name: 'search', glyphSize: 16, tint: '#C5C7D0' }).margin({ right: 8 })
          TextInput({ placeholder: Strings.get('replace_purify_search'), text: this.uiState.searchKey })
            .fontSize(TITLE_SMALL).fontColor(this.themeColorTextSecondary).placeholderColor(this.themeColorTextTertiary)
            .backgroundColor(Color.Transparent).layoutWeight(1)
            .id('my_replace_rule_search')
            .onAppear(() => focusControl.requestFocus('my_replace_rule_search'))
            .onChange((value: string) => this.dispatch(replaceRuleIntentUpdateSearchQuery(value)))
        }.width('calc(100% - 32vp)').height(48).padding({ left: 14, right: 14 })
          .margin({ left: 16, right: 16, top: 8, bottom: 4 }).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary)).borderRadius(24)
      }

      // 上游 `bottomContent`：`if (tabItems.size > 1) AppTabRow(...)`，位置在搜索框下方。
      if (this.tabTitles().length > 1) {
        AppTabRow({
          titles: this.tabTitles(),
          selectedIndex: this.selectedTabIndex(),
          onSelect: (index: number) => {
            const titles: string[] = this.tabTitles();
            if (index < 0 || index >= titles.length) {
              return;
            }
            this.dispatch(replaceRuleIntentSetGroup(titles[index]));
          }
        })
      }

      // 上游 `ListScaffold` 的 FAB 与选择浮动条都是叠在内容上方（`zIndex(1f)`）：
      // FAB 用 `animateFloatingActionButton(visible = selectedIds.isEmpty(), alignment = BottomEnd)`，
      // 浮动条 `align(BottomCenter)`。本地用同一个 Stack 承载，两者互斥显示。
      Stack({ alignContent: Alignment.Bottom }) {
        if (this.uiState.items.length === 0) {
          Column() {
            Text('(；′⌒`)').fontSize(HEADLINE_LARGE).fontColor(this.themeColorTextPrimary)
            Text(this.uiState.searchKey.length > 0 ? '没有匹配的规则' : '暂无替换规则')
              .fontSize(TITLE_SMALL).fontColor(this.themeColorTextSecondary).margin({ top: 8 })
          }.width('100%').height('100%').justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
        } else {
          this.ruleList()
        }
        if (this.selectionMode()) {
          this.SelectionToolbar()
        } else {
          Row() {
            AppFab({
              icon: 'add',
              fabAccessibilityText: Strings.get('add'),
              onFabClick: (): void => { this.onOpenEditor(); }
            })
          }.width('100%').justifyContent(FlexAlign.End).padding({ right: 16 }).margin({ bottom: 16 + this.appBottomInset })
        }
      }.width('100%').layoutWeight(1)

      // ArkUI 一个组件只能绑定一个半模态：同一组件上后挂的 bindSheet 会覆盖前一个、两个都弹不出来
      // （`SourceLoginSheet.ets` 的 build() 注释里有上机实测记录）。所以三个弹层各挂一个 1×1 兄弟节点。
      Stack() {
      }
      .width(1).height(1)
      .bindSheet(this.importState.kind === IMPORT_STATE_SUCCESS, this.BatchImportSheet(), {
        // 上游 `heightIn(max = screenHeightDp * 0.8f)`。
        height: SheetSize.LARGE,
        dragBar: true,
        showClose: false,
        backgroundColor: this.themeColorSurfaceTertiary,
        onDisappear: () => {
          this.importEditingIndex = -1;
          this.dispatch(replaceRuleIntentCancelImport());
        }
      })
      // 上游 `showImportSheet` / `showExportSheet` / `showUrlInput` / 分组面板合成一个 `sheetMode`，
      // 因此只需要这一个半模态节点。
      Stack() {
      }
      .width(1).height(1)
      .bindSheet(this.sheetMode.length > 0, this.sheetContent(), {
        height: this.sheetMode === 'groups' ? SheetSize.MEDIUM : SheetSize.FIT_CONTENT,
        dragBar: true,
        showClose: false,
        backgroundColor: this.themeColorSurfaceTertiary,
        onDisappear: () => { this.sheetMode = ''; }
      })
    }.width('100%').height('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
  }
}

/**
 * 替换规则的分组管理面板。
 * 供规则列表页使用；规则编辑页走 `ReplaceEditPage` 自带的 `AppAlertDialog` 多选对话框
 * （上游 `ReplaceEditScreen.kt:417-461` 的 `ManageGroupDialog`），不再共用这一份。
 */
@Component
export struct ReplaceRuleGroupSheet {
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#E3E5F5';
  @StorageProp('themeColorOnSecondaryContainer') themeColorOnSecondaryContainer: string = '#101C4E';
  @StorageProp('themeColorOnPrimary') themeColorOnPrimary: string = '#FFFFFF';
  @StorageProp('themeColorOutlineVariant') themeColorOutlineVariant: string = '#C4C6D0';
  /**
   * 初始分组清单。面板是 bindSheet 的 builder 内容，打开期间不会随父级重新构建，
   * 因此不能只靠这个入参刷新，增删改之后由 reloadGroups() 从仓储重新取。
   */
  @Prop groups: string[] = [];
  /** 回调返回 Promise，面板等它落盘后再刷新列表，避免用固定延时猜时机。
   *  上游分组面板只有改、删两个入口（GroupManageBottomSheet 无 onAddGroup 参数），
   *  新增分组只能由规则编辑器里输入新分组名产生，故这里不提供新增回调。 */
  onRenameGroup: (oldName: string, newName: string) => Promise<void> = async (_o: string, _n: string) => {};
  onRemoveGroup: (name: string) => Promise<void> = async (_name: string) => {};
  /** 批量删分组：上游 GroupManageBottomSheet 的 onDeleteGroups（ReplaceRuleScreen.kt:275）。 */
  onDeleteGroups: (names: string[]) => Promise<void> = async (_names: string[]) => {};
  onClose: () => void = () => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};
  /** 面板内实际渲染的分组，操作后自行刷新，不等父级重建。 */
  @State localGroups: string[] = [];
  @State groupInput: string = '';
  /** 非空表示正在重命名该分组；上游是点开某一条后行内展开输入框。 */
  @State groupEditing: string = '';
  /** 选择模式状态：上游 GroupManageBottomSheet.kt:61-63 的四个 remember 状态。 */
  @State private inSelectionMode: boolean = false;
  @State private selectedGroups: Set<string> = new Set<string>();

  aboutToAppear(): void {
    this.reloadGroups();
  }

  /** 从仓储读最新分组；仓储已是内存缓存，直接读不会产生额外 IO。 */
  private reloadGroups(): void {
    this.localGroups = appContainer().replaceRule.getGroups();
  }

  /** 除「默认」之外的分组；默认分组不允许重命名或删除。 */
  private customGroups(): string[] {
    return this.localGroups.filter((group: string) => group.length > 0 && group !== '默认');
  }

  /** 收起行内编辑态，清掉草稿。 */
  private cancelEditing(): void {
    this.groupEditing = '';
    this.groupInput = '';
  }

  /** 提交重命名：落盘后刷新列表，与上游 GroupItem 的确认按钮语义一致。 */
  private async submitRename(): Promise<void> {
    const name = this.groupInput.trim();
    if (name.length === 0) {
      this.onUnavailableAction('分组名称不能为空');
      return;
    }
    if (name === this.groupEditing) {
      this.cancelEditing();
      return;
    }
    await this.onRenameGroup(this.groupEditing, name);
    this.cancelEditing();
    this.reloadGroups();
  }

  /** 删除分组：等落盘完成再刷新，保证列表与实际存储一致。 */
  private async removeGroup(name: string): Promise<void> {
    await this.onRemoveGroup(name);
    this.cancelEditing();
    this.reloadGroups();
  }

  /** 退选择模式：上游 GroupManageBottomSheet.kt:65-86 关闭/清空时复位全部选择态。 */
  private exitSelection(): void {
    this.inSelectionMode = false;
    this.selectedGroups = new Set<string>();
  }

  /** 切换单个分组勾选：上游 GroupManageBottomSheet.kt:190-196。 */
  private toggleSelect(group: string): void {
    const next = new Set<string>(this.selectedGroups);
    if (next.has(group)) {
      next.delete(group);
    } else {
      next.add(group);
    }
    this.selectedGroups = next;
  }

  /** 全选/全不选：上游 GroupManageBottomSheet.kt:145-159、221-236。 */
  private toggleSelectAll(): void {
    const all = this.customGroups();
    this.selectedGroups = this.selectedGroups.size === all.length
      ? new Set<string>() : new Set<string>(all);
  }

  /** 单选删除确认：上游 GroupManageBottomSheet.kt:88-100 的 AppAlertDialog(delete/sure_del/ok/cancel)。 */
  private confirmDeleteGroup(group: string): void {
    this.getUIContext().showAlertDialog({
      title: Strings.get('delete'),
      message: Strings.get('sure_del'),
      autoCancel: true,
      primaryButton: {
        value: Strings.get('ok'),
        action: async () => { await this.removeGroup(group); }
      },
      secondaryButton: {
        value: Strings.get('cancel'),
        fontColor: this.themeColorTextTertiary,
        action: () => {}
      }
    });
  }

  /** 批量删除确认：上游 GroupManageBottomSheet.kt:102-121，确认后退选择态并刷新。 */
  private confirmDeleteGroups(): void {
    const names: string[] = [];
    this.selectedGroups.forEach((name: string) => names.push(name));
    this.getUIContext().showAlertDialog({
      title: Strings.get('delete'),
      message: Strings.get('sure_del'),
      autoCancel: true,
      primaryButton: {
        value: Strings.get('ok'),
        action: async () => {
          await this.onDeleteGroups(names);
          this.exitSelection();
          this.reloadGroups();
        }
      },
      secondaryButton: {
        value: Strings.get('cancel'),
        fontColor: this.themeColorTextTertiary,
        action: () => {}
      }
    });
  }

  build() {
    Column() {
      // 头部：左 action（选择态才有 Close）+ 标题 + 右 action（Checklist / SelectAll）。
      // 上游 GroupManageBottomSheet.kt:123-168。
      Row() {
        if (this.inSelectionMode) {
          Stack({ alignContent: Alignment.Center }) {
            AppGlyph({ name: 'profileClose', glyphSize: 20, tint: this.themeColorTextSecondary })
          }.width(56).height(40)
            .onClick(() => this.exitSelection())
            .accessibilityText(Strings.get('cancel'))
        } else {
          Blank().width(56)
        }
        Text(this.inSelectionMode ? Strings.format('selected_count', [this.selectedGroups.size]) : Strings.get('group_manage'))
          .fontSize(HEADLINE_SMALL).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
          .textAlign(TextAlign.Center).layoutWeight(1).maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        if (this.inSelectionMode) {
          Stack({ alignContent: Alignment.Center }) {
            AppGlyph({ name: 'selectAll', glyphSize: 20, tint: this.themeColorAccent })
          }.width(56).height(40)
            .onClick(() => this.toggleSelectAll())
            .accessibilityText(this.selectedGroups.size === this.customGroups().length && this.customGroups().length > 0
              ? Strings.get('deselect_all') : Strings.get('select_all'))
        } else if (this.customGroups().length > 0) {
          Stack({ alignContent: Alignment.Center }) {
            AppGlyph({ name: 'list', glyphSize: 20, tint: this.themeColorAccent })
          }.width(56).height(40)
            .onClick(() => { this.inSelectionMode = true; })
            .accessibilityText(Strings.get('selection_mode'))
        } else {
          Blank().width(56)
        }
      }.width('100%').padding({ left: 18, right: 12, top: 14, bottom: 12 })
      Scroll() {
        Column() {
          ForEach(this.customGroups(), (group: string) => {
            Column() {
              Row() {
                if (this.inSelectionMode) {
                  // 选择态行首是 M3 Checkbox（上游 AppCheckbox），行尾不再出编辑/删除。
                  Row().width(20).height(20).borderRadius(2)
                    .border({ width: this.selectedGroups.has(group) ? 0 : 2, color: this.themeColorTextSecondary })
                    .backgroundColor(this.selectedGroups.has(group) ? this.themeColorAccent : Color.Transparent)
                    .margin({ right: 12 })
                  if (this.selectedGroups.has(group)) {
                    AppGlyph({ name: 'profileCheck', glyphSize: 14, tint: this.themeColorOnPrimary })
                      .margin({ right: -26, left: 3 })
                  }
                }
                Text(group).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
                  .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).layoutWeight(1)
                if (!this.inSelectionMode) {
                  AppGlyph({ name: 'edit', glyphSize: 18, tint: this.themeColorAccent }).margin({ right: 18 })
                    .onClick(() => {
                      if (this.groupEditing === group) {
                        this.cancelEditing();
                      } else {
                        this.groupEditing = group;
                        this.groupInput = group;
                      }
                    })
                    .accessibilityText(Strings.get('edit'))
                  AppGlyph({ name: 'delete', glyphSize: 18, tint: '#D99AA5' })
                    .onClick(() => this.confirmDeleteGroup(group))
                    .accessibilityText(Strings.get('delete'))
                }
              }.width('100%')
              if (!this.inSelectionMode && this.groupEditing === group) {
                Row() {
                  TextInput({ placeholder: '输入新的分组名称', text: this.groupInput })
                    .fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary).placeholderColor(this.themeColorTextTertiary)
                    .backgroundColor(Color.Transparent).layoutWeight(1).height(44)
                    .onChange((value: string) => this.groupInput = value)
                  Text('取消').fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary).padding({ left: 8, right: 8 })
                    .onClick(() => this.cancelEditing())
                  Text('保存')
                    .fontSize(LABEL_MEDIUM).fontColor(this.groupInput.trim().length > 0 ? this.themeColorAccent : '#5C5E68')
                    .padding({ left: 8 })
                    .onClick(() => this.submitRename())
                }.width('100%')
              }
            }.width('100%').alignItems(HorizontalAlign.Start).padding({ left: 16, right: 16, top: 13, bottom: 13 })
              .backgroundColor(this.inSelectionMode && this.selectedGroups.has(group)
                ? this.themeColorSecondaryContainer : '#22232A')
              .borderRadius(12).margin({ bottom: 7 })
              .onClick(() => {
                if (!this.inSelectionMode) { return; }
                this.toggleSelect(group);
              })
              .gesture(LongPressGesture().onAction(() => {
                if (!this.inSelectionMode) {
                  this.inSelectionMode = true;
                  this.selectedGroups = new Set<string>([group]);
                }
              }))
          }, (group: string) => group)
          // 选择态底部：全选/全不选 + 删除所选（上游 GroupManageBottomSheet.kt:209-249）。
          if (this.inSelectionMode) {
            Row({ space: 8 }) {
              Row() {
                AppGlyph({ name: 'selectAll', glyphSize: 18, tint: this.themeColorAccent })
                Text(this.selectedGroups.size === this.customGroups().length && this.customGroups().length > 0 ? '全不选' : '全选')
                  .fontSize(LABEL_LARGE).fontColor(this.themeColorAccent).margin({ left: 4 })
              }.layoutWeight(1).height(40).justifyContent(FlexAlign.Center)
                .border({ width: 1, color: this.themeColorOutlineVariant }).borderRadius(20)
                .onClick(() => this.toggleSelectAll())
              Row() {
                AppGlyph({ name: 'delete', glyphSize: 18, tint: this.selectedGroups.size > 0 ? this.themeColorOnSecondaryContainer : this.themeColorTextTertiary })
                Text(this.selectedGroups.size > 0 ? `删除所选 (${this.selectedGroups.size})` : Strings.get('del_select'))
                  .fontSize(LABEL_LARGE)
                  .fontColor(this.selectedGroups.size > 0 ? this.themeColorOnSecondaryContainer : this.themeColorTextTertiary)
                  .margin({ left: 4 })
              }.layoutWeight(1).height(40).justifyContent(FlexAlign.Center)
                .backgroundColor(this.selectedGroups.size > 0 ? this.themeColorSecondaryContainer : Color.Transparent)
                .borderRadius(20)
                .onClick(() => {
                  if (this.selectedGroups.size === 0) { return; }
                  this.confirmDeleteGroups();
                })
            }.width('100%').margin({ top: 8 })
          }
        }.width('100%').padding({ left: 16, right: 16, bottom: 10 })
      }.edgeEffect(EdgeEffect.None).layoutWeight(1).scrollBar(BarState.Off)
    }.width('100%').height('100%').backgroundColor('#17181E')
  }
}

export interface RuleListEntry {
  id: string;
  title: string;
  detail: string;
  enabled: boolean;
}

@Component
export struct TxtTocRulesPage {
  @State uiState: TxtTocRuleUiState = emptyTxtTocRuleUiState();
  @State importState: BaseImportUiState<TxtTocRule> = importStateIdle<TxtTocRule>();
  @State editMoreMenuVisible: boolean = false;
  @State importMenuVisible: boolean = false;
  /** 导出 `FilePickerSheet`（系统文件夹 / 上传 URL）当前分支：'' 关闭 / 'export' 导出。 */
  @State sheetMode: string = '';
  @State sortMode: boolean = false;
  // 行内「更多」菜单必须按行记录。用单个布尔值会让所有行共用一个开关，
  // 点一行就把每一行的菜单都弹出来（上机实测 tree 里 8 行同时出现置顶/置底/删除）。
  @State rowMenuKey: string = '';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#E3E5F5';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  onBack: () => void = () => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};

  // ---- 编辑面板草稿：只在弹层里活着，点保存才交给容器（对齐上游 RuleEditSheet 的 remember 草稿） ----
  @State editorOpen: boolean = false;
  @State editingRuleId: number = -1;
  /**
   * 是否处于编辑态。
   * 不能用 editingRuleId >= 0 判断：内置规则的 id 是负数（-1、-2…），
   * 用数值范围判断会把内置规则误认成新建。
   */
  @State editingExisting: boolean = false;
  @State ruleName: string = '';
  @State chapterRegex: string = '';
  @State exampleText: string = '';
  @State volumeRegex: string = '';
  @State testError: string = '';
  @State testResults: TxtRuleTestLine[] = [];
  @State testHasRun: boolean = false;
  /** 是否显示粘贴按钮；剪贴板读取需要 PasteButton 授权，不能直接调用。 */
  @State showPasteAuthorization: boolean = false;
  /** 待确认删除的规则 id；确认前不动数据。 */
  @State pendingDeleteIds: number[] = [];

  private model: TxtTocRuleViewModel | undefined = undefined;
  private listScroller: Scroller = new Scroller();
  private dragRowKey: string = '';
  /** 导入态居中对话框（上游 `BatchImportDialog` 的 Loading / Error 两个分支）。 */
  private importDialogId: number = -1;
  private importDialogBuilder: CustomBuilder | undefined = undefined;

  aboutToAppear(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const model: TxtTocRuleViewModel = new TxtTocRuleViewModel();
    this.model = model;
    model.bindStateSink((state: TxtTocRuleUiState): void => {
      this.uiState = state;
    });
    model.bindEffectSink((effect: TxtTocRuleEffect): void => {
      this.handleEffect(effect);
    });
    // 导入态走独立通道（上游 `importState` 也是独立 StateFlow，不在 `ListUiState` 里）。
    model.bindImportSink((state: BaseImportUiState<TxtTocRule>): void => {
      this.importState = state;
      this.syncImportDialog();
    });
    model.initialize(context);
  }

  aboutToDisappear(): void {
    this.closeImportDialog();
    if (this.model !== undefined) {
      this.model.dispose();
      this.model = undefined;
    }
  }

  private dispatch(intent: TxtTocRuleIntent): void {
    if (this.model !== undefined) {
      this.model.onIntent(intent);
    }
  }

  private handleEffect(effect: TxtTocRuleEffect): void {
    if (effect.kind !== 'ShowMessage') {
      return;
    }
    // 上游 Snackbar 上传成功带「复制链接」动作，本地用带副按钮的对话框承载。
    if (effect.actionLabel.length > 0 && effect.url.length > 0) {
      const actionLabel: string = effect.actionLabel;
      const url: string = effect.url;
      this.getUIContext().showAlertDialog({
        title: effect.message,
        message: url,
        autoCancel: true,
        primaryButton: {
          value: '关闭',
          action: (): void => {
          }
        },
        secondaryButton: {
          value: actionLabel,
          action: (): void => {
            void this.copyToClipboard(url);
          }
        }
      });
      return;
    }
    this.onUnavailableAction(effect.message);
  }

  /** 上传成功后的「复制链接」：与字典规则页同一套写法。 */
  private async copyToClipboard(text: string): Promise<void> {
    try {
      const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
      await pasteboard.getSystemPasteboard().setData(data);
      this.onUnavailableAction('链接已复制');
    } catch (error) {
      AppLog.put(`复制链接失败：${(error as Error).message}`);
      this.onUnavailableAction('复制失败');
    }
  }

  // ---- 状态派生 ----

  private searchActive(): boolean {
    return this.uiState.interaction.isSearchMode;
  }

  private selectionMode(): boolean {
    return this.uiState.selectedIds.length > 0;
  }

  private selectedIdStrings(): string[] {
    return this.uiState.selectedIds.map((id: number): string => `${id}`);
  }

  /** 列表行：与上游 `TxtTocRuleItemUi` 一一对应，标题取名称、副标题取章节正则。 */
  private listEntries(): RuleListEntry[] {
    return this.uiState.items.map((item: TxtTocRuleItemUi): RuleListEntry => {
      return { id: `${item.id}`, title: item.name, detail: item.rule.chapterRule, enabled: item.isEnabled };
    });
  }

  private ruleOfId(id: string): TxtTocRule | undefined {
    const numericId: number = Number(id);
    if (!Number.isInteger(numericId)) {
      return undefined;
    }
    for (let i = 0; i < this.uiState.items.length; i++) {
      if (this.uiState.items[i].id === numericId) {
        return this.uiState.items[i].rule;
      }
    }
    return undefined;
  }

  private indexOfId(id: string): number {
    for (let i = 0; i < this.uiState.items.length; i++) {
      if (`${this.uiState.items[i].id}` === id) {
        return i;
      }
    }
    return -1;
  }

  // ---- 菜单 ----

  @Builder
  private ImportMenu() {
    UiMenuPanel({
      items: this.tocImportItems(),
      panelWidth: PROFILE_MENU_WIDTH,
      onSelect: (key: string) => { this.importMenuVisible = false; this.onTocImportSelect(key); }
    })
  }

  private tocImportItems(): UiMenuItem[] {
    return [
      { key: 'sort', title: Strings.get('sort') },
      { key: 'selection', title: Strings.get('selection_mode') },
      { key: 'import', title: '导入' },
      { key: 'export', title: '导出' },
      { key: 'import_builtin', title: Strings.get('import_built_in_rules') }
    ];
  }

  private onTocImportSelect(key: string): void {
    if (key === 'sort') {
      this.sortMode = !this.sortMode;
    } else if (key === 'selection') {
      // 上游「选择模式」是选中集合非空的派生状态，这里用「全选」进入、清空退出。
      if (this.selectionMode()) {
        this.dispatch(txtTocRuleIntentClearSelection());
      } else {
        this.dispatch(txtTocRuleIntentSelectAll());
      }
    } else if (key === 'import') {
      this.pickImportFile();
    } else if (key === 'export') {
      this.sheetMode = 'export';
    } else if (key === 'import_builtin') {
      this.dispatch(txtTocRuleIntentImportBuiltInRules());
    }
  }

  /**
   * 上游 `TxtRuleScreen.kt:185-197` 的导出 `FilePickerSheet`：
   * `onSelectSysDir`（系统文件夹选择器）+ `onUpload`（上传 URL）两项。
   */
  @Builder
  private exportSheet() {
    Column() {
      Row() {
        Text('导出').fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary)
      }.width('100%').padding({ left: 18, right: 18, top: 14, bottom: 12 })
      Row({ space: 12 }) {
        this.sourceOption('folderOpen', Strings.get('sys_folder_picker'), (): void => {
          this.sheetMode = '';
          void this.pickExportFile();
        })
        this.sourceOption('cloudUpload', Strings.get('upload_url'), (): void => {
          this.sheetMode = '';
          this.dispatch(txtTocRuleIntentUploadSelection());
        })
      }.width('100%').padding({ left: 18, right: 18 }).alignItems(VerticalAlign.Top)
      Column().height(24)
    }.width('100%')
  }

  /** 上游 `OptionCard`（`OptionSheet.kt:54-87`）：图标 32 + 文案，100 高、圆角 12。 */
  @Builder
  private sourceOption(icon: AppGlyphName, label: string, action: () => void) {
    Column({ space: 8 }) {
      AppGlyph({ name: icon, glyphSize: 32, tint: this.themeColorAccent })
      Text(label).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary)
        .maxLines(1).textAlign(TextAlign.Center)
    }.layoutWeight(1).height(100).justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
      .backgroundColor(this.themeColorSurfacePrimary).borderRadius(12)
      .onClick(action)
  }

  /** 导出 `FilePickerSheet` 用一个 bindSheet 承载（ArkUI 一个节点只能绑一个半模态）。 */
  @Builder
  private sheetContent() {
    if (this.sheetMode === 'export') {
      this.exportSheet()
    }
  }

  @Builder
  private EditMoreMenu() {
    UiMenuPanel({
      items: this.tocEditMoreItems(),
      panelWidth: PROFILE_MENU_WIDTH,
      onSelect: (key: string) => { this.editMoreMenuVisible = false; this.onTocEditMoreSelect(key); }
    })
  }

  private tocEditMoreItems(): UiMenuItem[] {
    return [
      { key: 'copy', title: '复制规则' },
      { key: 'paste', title: Strings.get('paste_rule') }
    ];
  }

  private onTocEditMoreSelect(key: string): void {
    if (key === 'copy') {
      this.copyDraftRule();
    } else if (key === 'paste') {
      this.showPasteAuthorization = true;
    }
  }

  // ---- 导入导出：页面只负责选文件，内容与落盘在容器 ----

  private async pickImportFile(): Promise<void> {
    try {
      const options: picker.DocumentSelectOptions = new picker.DocumentSelectOptions();
      options.fileSuffixFilters = ['TXT 目录规则|.json', '文本规则|.txt'];
      options.maxSelectNumber = 1;
      const context = this.getUIContext().getHostContext();
      if (context === undefined) {
        return;
      }
      const uris: string[] = await new picker.DocumentViewPicker(context).select(options);
      if (uris.length === 0) {
        return;
      }
      const file = fileIo.openSync(uris[0], fileIo.OpenMode.READ_ONLY);
      try {
        const stat = fileIo.statSync(file.fd);
        const buffer = new ArrayBuffer(stat.size);
        fileIo.readSync(file.fd, buffer);
        const text = new util.TextDecoder('utf-8').decodeToString(new Uint8Array(buffer));
        this.dispatch(txtTocRuleIntentImportSource(text));
      } finally {
        fileIo.closeSync(file);
      }
    } catch (error) {
      this.onUnavailableAction('读取规则文件失败');
    }
  }

  private async pickExportFile(): Promise<void> {
    try {
      const options: picker.DocumentSaveOptions = new picker.DocumentSaveOptions();
      options.newFileNames = [`txtTocRule-${Date.now()}.json`];
      options.fileSuffixChoices = ['JSON 规则|.json'];
      const context = this.getUIContext().getHostContext();
      if (context === undefined) {
        return;
      }
      const uris: string[] = await new picker.DocumentViewPicker(context).save(options);
      if (uris.length === 0) {
        return;
      }
      this.dispatch(txtTocRuleIntentExportSelection(uris[0]));
    } catch (error) {
      this.onUnavailableAction('选择保存位置失败');
    }
  }

  // ---- 剪贴板 ----

  /** 上游 `copyRule(rule) = GSON.toJson(rule)`：整条规则原样序列化，不做字段改写。 */
  private async copyDraftRule(): Promise<void> {
    const rule: TxtTocRule = this.buildDraftRule();
    try {
      const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, JSON.stringify(rule));
      await pasteboard.getSystemPasteboard().setData(data);
      this.onUnavailableAction(Strings.get('rule_copied_to_clipboard'));
    } catch (_error) {
      this.onUnavailableAction('复制规则失败');
    }
  }

  private async pasteRuleFromClipboard(result: PasteButtonOnClickResult): Promise<void> {
    this.showPasteAuthorization = false;
    if (result !== PasteButtonOnClickResult.SUCCESS) {
      this.onUnavailableAction('未获得读取剪贴板授权');
      return;
    }
    try {
      const data = await pasteboard.getSystemPasteboard().getData();
      if (data.getRecordCount() === 0) {
        this.onUnavailableAction('剪贴板为空');
        return;
      }
      const text = data.getRecord(0).toPlainText();
      const parsed: TxtRuleClipboardData = JSON.parse(text);
      const chapterRule = parsed.chapterRule ?? parsed.rule;
      if (typeof parsed.name !== 'string' || typeof chapterRule !== 'string' ||
        (typeof parsed.example !== 'string' && parsed.example !== null && parsed.example !== undefined) ||
        (typeof parsed.volumeRule !== 'string' && parsed.volumeRule !== undefined)) {
        this.onUnavailableAction('剪贴板规则格式无效');
        return;
      }
      this.ruleName = parsed.name;
      this.chapterRegex = chapterRule;
      this.exampleText = typeof parsed.example === 'string' ? parsed.example : '';
      this.volumeRegex = parsed.volumeRule ?? '';
      this.clearRuleTest();
      this.onUnavailableAction('规则已从剪贴板填入');
    } catch (_error) {
      this.onUnavailableAction('剪贴板规则格式无效');
    }
  }

  // ---- 编辑面板 ----

  private clearRuleTest(): void {
    this.testError = '';
    this.testResults = [];
    this.testHasRun = false;
  }

  /** 上游 `RuleEditSheet.onTest`：逐行判断是否被章节正则命中。 */
  private runRuleTest(): void {
    const pattern = this.chapterRegex.trim();
    const normalized = this.exampleText.replace(/\r\n/g, '\n').replace(/\r/g, '\n');
    if (pattern.length === 0) {
      this.testError = '章节正则不能为空';
      this.testResults = [];
      this.testHasRun = true;
      return;
    }
    if (normalized.trim().length === 0) {
      this.testError = '示例不能为空';
      this.testResults = [];
      this.testHasRun = true;
      return;
    }
    try {
      const regex = appContainer().txtTocRule.compileRegex(pattern, 'gm');
      const text = `\n${normalized}`;
      const ranges: TxtRuleMatchRange[] = [];
      let match = regex.exec(text);
      while (match !== null) {
        ranges.push({ start: match.index, end: match.index + match[0].length });
        if (match[0].length === 0) {
          regex.lastIndex += 1;
        }
        match = regex.exec(text);
      }
      const lines = normalized.split('\n');
      let offset = 1;
      this.testResults = lines.map((line: string): TxtRuleTestLine => {
        const lineStart = offset;
        const lineEnd = offset + line.length;
        const matched = ranges.some((range: TxtRuleMatchRange): boolean => {
          return range.start === range.end
            ? range.start >= lineStart && range.start <= lineEnd
            : range.start < lineEnd && range.end > lineStart;
        });
        offset = lineEnd + 1;
        return { line, matched };
      });
      this.testError = '';
      this.testHasRun = true;
    } catch (_error) {
      this.testError = '正则格式无效';
      this.testResults = [];
      this.testHasRun = true;
    }
  }

  private buildDraftRule(): TxtTocRule {
    let serialNumber: number = -1;
    let enable: boolean = true;
    if (this.editingExisting) {
      for (let i = 0; i < this.uiState.items.length; i++) {
        if (this.uiState.items[i].id === this.editingRuleId) {
          serialNumber = this.uiState.items[i].rule.serialNumber;
          enable = this.uiState.items[i].rule.enable;
          break;
        }
      }
    }
    return {
      id: this.editingExisting ? this.editingRuleId : Date.now(),
      name: this.ruleName.trim(),
      chapterRule: this.chapterRegex.trim(),
      volumeRule: this.volumeRegex.trim(),
      example: this.exampleText.length > 0 ? this.exampleText : undefined,
      // 编辑已有规则时沿用原序号，新建的排在末尾由仓储重排。
      serialNumber: serialNumber,
      enable: enable
    };
  }

  private submitDraft(): void {
    const emptyDefaultRule = this.ruleName.trim() === '默认分章规则' && this.chapterRegex.trim().length === 0;
    if (this.ruleName.trim().length === 0 || (this.chapterRegex.trim().length === 0 && !emptyDefaultRule)) {
      this.onUnavailableAction('名称和章节正则不能为空');
      return;
    }
    if (!appContainer().txtTocRule.isValidRegex(this.chapterRegex, 'm')) {
      this.onUnavailableAction('正则格式无效，规则未保存');
      return;
    }
    if (this.volumeRegex.trim().length > 0 && !appContainer().txtTocRule.isValidRegex(this.volumeRegex, 'm')) {
      this.onUnavailableAction('分卷正则格式无效，规则未保存');
      return;
    }
    this.dispatch(txtTocRuleIntentSaveRule(this.buildDraftRule(), !this.editingExisting));
    this.editorOpen = false;
  }

  /** 上游 `onClickEdit`：点铅笔打开编辑面板并回填已有规则。 */
  private openEditor(id: string): void {
    const rule: TxtTocRule | undefined = this.ruleOfId(id);
    if (rule === undefined) {
      this.onUnavailableAction('该规则已不存在');
      return;
    }
    this.editingRuleId = rule.id;
    this.editingExisting = true;
    this.ruleName = rule.name;
    this.chapterRegex = rule.chapterRule;
    this.exampleText = rule.example ?? '';
    this.volumeRegex = rule.volumeRule;
    this.clearRuleTest();
    this.editorOpen = true;
  }

  private openCreator(): void {
    this.editingRuleId = -1;
    this.editingExisting = false;
    this.ruleName = '';
    this.chapterRegex = '';
    this.exampleText = '';
    this.volumeRegex = '';
    this.clearRuleTest();
    this.editorOpen = true;
  }

  @Builder
  private ruleEditorSheet() {
    Column() {
      Row() {
        AppGlyph({ name: 'profileClose', glyphSize: 20, tint: this.themeColorTextSecondary }).padding({ right: 12 })
          .onClick(() => this.editorOpen = false)
          .accessibilityText(Strings.get('close'))
        Text(this.editingExisting ? '编辑目录规则' : 'TXT 目录规则').fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary).layoutWeight(1)
        AppGlyph({ name: 'more', glyphSize: 20, tint: this.themeColorTextSecondary })
          .onClick(() => { this.editMoreMenuVisible = !this.editMoreMenuVisible; })
          .accessibilityText(Strings.get('more_menu'))
.bindPopup(this.editMoreMenuVisible, {
  builder: this.EditMoreMenu,
  placement: Placement.BottomRight,
  popupColor: '#00000000',
  enableArrow: false,
  autoCancel: true,
  width: PROFILE_MENU_WIDTH,
  onStateChange: (event: PopupStateChangeParam) => { this.editMoreMenuVisible = event.isVisible; }
})
      }.width('100%').padding({ left: 18, right: 16, top: 8, bottom: 12 })
      Scroll() {
        Column() {
          Text('名称').fontSize(LABEL_LARGE_EMPHASIZED).fontColor('#AEB0BA').width('100%').textAlign(TextAlign.Start)
          TextInput({ placeholder: '名称', text: this.ruleName })
            .fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary).placeholderColor(this.themeColorTextTertiary)
            .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary)).borderRadius(12).padding(12).width('100%')
            .onChange((value: string) => { this.ruleName = value; this.clearRuleTest(); })
          Text(Strings.get('chapter_rule')).fontSize(LABEL_LARGE_EMPHASIZED).fontColor('#AEB0BA').width('100%').textAlign(TextAlign.Start).margin({ top: 12 })
          TextInput({ placeholder: Strings.get('chapter_rule'), text: this.chapterRegex })
            .fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary).placeholderColor(this.themeColorTextTertiary)
            .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary)).borderRadius(12).padding(12).width('100%')
            .onChange((value: string) => { this.chapterRegex = value; this.clearRuleTest(); })
          Text(Strings.get('example')).fontSize(LABEL_LARGE_EMPHASIZED).fontColor('#AEB0BA').width('100%').textAlign(TextAlign.Start).margin({ top: 12 })
          TextArea({ placeholder: Strings.get('example'), text: this.exampleText })
            .fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary).placeholderColor(this.themeColorTextTertiary)
            .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary)).borderRadius(12).height(96).padding(12).width('100%')
            .onChange((value: string) => { this.exampleText = value; this.clearRuleTest(); })
          Text(Strings.get('volume_rule')).fontSize(LABEL_LARGE_EMPHASIZED).fontColor('#AEB0BA').width('100%').textAlign(TextAlign.Start).margin({ top: 12 })
          TextInput({ placeholder: Strings.get('volume_rule'), text: this.volumeRegex })
            .fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary).placeholderColor(this.themeColorTextTertiary)
            .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary)).borderRadius(12).padding(12).width('100%')
            .onChange((value: string) => { this.volumeRegex = value; this.clearRuleTest(); })
          if (this.testHasRun) {
            if (this.testError.length > 0) {
              Text(this.testError).fontSize(TITLE_SMALL).fontColor('#FF8A80').width('100%').textAlign(TextAlign.Start).margin({ top: 14 })
            } else {
              Text(`${this.testResults.filter((item: TxtRuleTestLine) => item.matched).length} / ${this.testResults.length}`)
                .fontSize(TITLE_SMALL).fontColor(this.themeColorTextSecondary).width('100%').textAlign(TextAlign.Start).margin({ top: 14, bottom: 6 })
              ForEach(this.testResults, (item: TxtRuleTestLine, index: number) => {
                Row() {
                  AppGlyph({ name: item.matched ? 'profileCheck' : 'profileClose', glyphSize: 18,
                    tint: item.matched ? this.themeColorAccent : '#FF8A80' }).margin({ right: 8 })
                  Text(item.line.length > 0 ? item.line : '（空行）').fontSize(LABEL_MEDIUM)
                    .fontColor(item.matched ? this.themeColorTextSecondary : this.themeColorTextTertiary).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                }.width('100%')
              }, (item: TxtRuleTestLine, index: number) => `txt_rule_test_${index}`)
            }
          }
        }.width('100%').alignItems(HorizontalAlign.Start).padding({ left: 16, right: 16, bottom: 18 })
      }.edgeEffect(EdgeEffect.None).layoutWeight(1).scrollBar(BarState.Off)
      Row() {
        Row() {
          AppGlyph({ name: 'profileRunningWithErrors', glyphSize: 20, tint: this.themeColorTextPrimary })
          Text('测试').fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary).margin({ left: 7 })
        }.padding({ left: 14, right: 14, top: 10, bottom: 10 }).backgroundColor('#34353D').borderRadius(22)
          .onClick(() => this.runRuleTest())
        if (this.showPasteAuthorization) {
          PasteButton({ text: PasteDescription.PASTE, buttonType: ButtonType.Capsule })
            .onClick(async (_event: ClickEvent, result: PasteButtonOnClickResult) => {
              await this.pasteRuleFromClipboard(result);
            })
        }
        Blank()
        Row() {
          AppGlyph({ name: 'profileSave', glyphSize: 18, tint: this.themeColorTextPrimary })
        }.width(44).height(44).justifyContent(FlexAlign.Center).backgroundColor(this.themeColorAccent).borderRadius(22)
          .onClick(() => this.submitDraft())
          // 上游取 RuleEditSheet.kt:159 保存键
          .accessibilityText(Strings.get('save'))
      }.width('100%').justifyContent(FlexAlign.End).padding({ left: 16, right: 16, top: 10, bottom: 18 })
    }.width('100%').height('100%')
  }

  // ---- 删除确认 ----

  private requestDelete(ids: number[]): void {
    if (ids.length === 0) {
      return;
    }
    this.pendingDeleteIds = ids;
  }

  private confirmDelete(): void {
    const ids: number[] = this.pendingDeleteIds;
    this.pendingDeleteIds = [];
    if (ids.length === 1) {
      const rule: TxtTocRule | undefined = this.ruleOfId(`${ids[0]}`);
      if (rule !== undefined) {
        this.dispatch(txtTocRuleIntentDeleteRule(rule));
      }
      return;
    }
    this.dispatch(txtTocRuleIntentSetSelection(ids));
    this.dispatch(txtTocRuleIntentDeleteSelection());
  }

  private cancelDelete(): void {
    this.pendingDeleteIds = [];
  }

  @Builder
  private DeleteConfirmSheet() {
    Column() {
      Text('删除规则').fontSize(HEADLINE_SMALL).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
        .width('100%').padding({ left: 18, right: 18, top: 16, bottom: 10 })
      Text(this.pendingDeleteIds.length > 1
        ? `确定删除选中的 ${this.pendingDeleteIds.length} 条目录规则？删除后可通过导入恢复。`
        : '确定删除这条目录规则？删除后可通过导入恢复。')
        .fontSize(TITLE_SMALL).fontColor(this.themeColorTextTertiary)
        .width('100%').padding({ left: 18, right: 18, bottom: 20 })
      Row() {
        Text('取消').fontSize(LABEL_LARGE).fontColor(this.themeColorTextTertiary).layoutWeight(1).textAlign(TextAlign.Center)
          .padding({ top: 14, bottom: 14 })
          .onClick(() => this.cancelDelete())
        Text('删除').fontSize(LABEL_LARGE).fontColor('#D99AA5').layoutWeight(1).textAlign(TextAlign.Center)
          .padding({ top: 14, bottom: 14 })
          .onClick(() => this.confirmDelete())
      }.width('100%').padding({ left: 8, right: 8, bottom: 12 })
    }.width('100%').alignItems(HorizontalAlign.Start).backgroundColor('#17181E')
  }

  // ---- 导入预览：对齐上游 BatchImportDialog 的 Loading / Error / Success 三态 ----

  private importSelectedCount(): number {
    let count: number = 0;
    for (let i = 0; i < this.importState.items.length; i++) {
      if (this.importState.items[i].isSelected) {
        count += 1;
      }
    }
    return count;
  }

  private importAllSelected(): boolean {
    return this.importState.items.length > 0 && this.importSelectedCount() === this.importState.items.length;
  }

  /**
   * 导入态的居中对话框。
   *
   * 上游 `BatchImportDialog`（`ImportComponents.kt:111`）有三个分支：`Loading` 走
   * `AppAlertDialog(title = loading)` + 进度圈，`Error` 走 `AppAlertDialog(title = error)`
   * + `AppText(error.msg)`，`Success` 才切到半模态列表。本地列表那支用 bindSheet 承载，
   * 前两支没有对应的半模态形态，改用 `openCustomDialog` 承载 `AppAlertDialog`。
   */
  private syncImportDialog(): void {
    const kind: string = this.importState.kind;
    const needDialog: boolean = kind === IMPORT_STATE_LOADING || kind === IMPORT_STATE_ERROR;
    if (!needDialog) {
      this.closeImportDialog();
      return;
    }
    if (this.importDialogId >= 0) {
      // 已经在显示：内容跟着 importState 走，不用重开。
      return;
    }
    this.importDialogBuilder = (): void => { this.ImportStateDialog(); };
    this.getUIContext().getPromptAction().openCustomDialog({
      builder: this.importDialogBuilder,
      autoCancel: false,
      alignment: DialogAlignment.Center
    }).then((dialogId: number) => {
      this.importDialogId = dialogId;
    }).catch((error: Error) => {
      console.warn('打开导入状态对话框失败:', error);
    });
  }

  private closeImportDialog(): void {
    if (this.importDialogId >= 0) {
      // 同 ProfileSubPages 里其它 closeCustomDialog 调用点：对话框已被系统回收时会抛
      // 100001，关一个不存在的对话框对用户没有可感知后果，吞掉即可。
      try {
        this.getUIContext().getPromptAction().closeCustomDialog(this.importDialogId);
      } catch (error) {
        console.warn('关闭导入状态对话框失败:', error);
      }
      this.importDialogId = -1;
    }
  }

  @Builder
  private ImportStateDialog() {
    AppAlertDialog({
      title: this.importState.kind === IMPORT_STATE_ERROR ? '错误' : '加载中…',
      text: this.importState.kind === IMPORT_STATE_ERROR ? this.importState.msg : '',
      confirmText: '确认',
      showDismiss: false,
      onConfirm: () => {
        this.closeImportDialog();
        this.dispatch(txtTocRuleIntentCancelImport());
      }
    })
  }

  @Builder
  private BatchImportSheet() {
    Column() {
      Row() {
        Text(this.importSelectedCount() > 0
          ? `已选 ${this.importSelectedCount()} / ${this.importState.items.length}` : Strings.get('import_txt_toc_rule'))
          .fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary).layoutWeight(1)
        AppGlyph({ name: 'profileCheck', glyphSize: 20, tint: this.importSelectedCount() > 0 ? this.themeColorAccent : this.themeColorTextTertiary })
          .onClick(() => {
            if (this.importSelectedCount() > 0) {
              this.dispatch(txtTocRuleIntentSaveImportedRules());
            }
          })
          .accessibilityText(Strings.get('import_str'))
      }.width('100%').padding({ left: 18, right: 16, top: 8, bottom: 12 })
      Row() {
        Text(this.importAllSelected() ? '全不选' : Strings.get('select_all'))
          .fontSize(TITLE_SMALL).fontColor(this.themeColorAccent).layoutWeight(1)
          .onClick(() => this.dispatch(txtTocRuleIntentToggleImportAll(!this.importAllSelected())))
        Text('取消').fontSize(TITLE_SMALL).fontColor(this.themeColorTextTertiary)
          .onClick(() => this.dispatch(txtTocRuleIntentCancelImport()))
      }.width('100%').padding({ left: 18, right: 18, bottom: 8 })
      List({ space: 8 }) {
        ForEach(this.importState.items, (wrapper: ImportItemWrapper<TxtTocRule>, index: number) => {
          ListItem() {
            Row() {
              AppGlyph({ name: wrapper.isSelected ? 'profileCheck' : 'profileClose', glyphSize: 20,
                tint: wrapper.isSelected ? this.themeColorAccent : this.themeColorTextTertiary }).margin({ right: 12 })
              Column() {
                Text(wrapper.data.name).fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary).maxLines(1)
                if (wrapper.data.chapterRule.length > 0) {
                  Text(wrapper.data.chapterRule).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
                    .margin({ top: 4 }).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                }
              }.alignItems(HorizontalAlign.Start).layoutWeight(1)
            }.width('100%').padding(14).backgroundColor(this.themeColorSurfaceTertiary).borderRadius(14)
              .onClick(() => this.dispatch(txtTocRuleIntentToggleImportSelection(index)))
          }
        }, (wrapper: ImportItemWrapper<TxtTocRule>, index: number) => `toc_import_${index}_${wrapper.isSelected ? 1 : 0}`)
      }.width('100%').layoutWeight(1).scrollBar(BarState.Off)
      .padding({ left: 16, right: 16, bottom: 16 })
    }.width('100%').height('100%')
  }

  // ---- 列表行：对齐上游 `SelectionItemCard` + 可拖拽排序 ----

  @Builder
  private ruleRow(entry: RuleListEntry) {
    Row() {
      if (this.selectionMode()) {
        AppGlyph({ name: this.selectedIdStrings().includes(entry.id) ? 'profileCheck' : 'profileClose',
          glyphSize: 20, tint: this.selectedIdStrings().includes(entry.id) ? this.themeColorAccent : this.themeColorTextTertiary })
          .margin({ right: 12 })
      }
      Column() {
        Text(entry.title).fontSize(BODY_MEDIUM)
          .fontColor(entry.enabled ? this.themeColorTextPrimary : this.themeColorTextTertiary).maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(entry.detail).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary).margin({ top: 4 }).maxLines(2)
      }.alignItems(HorizontalAlign.Start).layoutWeight(1).constraintSize({ minWidth: 0 })
      if (this.sortMode) {
        Image($r('app.media.reader_reorder_up')).width(18).height(18).fillColor(this.themeColorAccent)
          .margin({ right: 12 }).onClick(() => this.moveByOffset(entry.id, -1))
          // 上游取 strings.xml:2760 a11y_move_up
          .accessibilityText(Strings.get('a11y_move_up'))
        Image($r('app.media.reader_reorder_down')).width(18).height(18).fillColor(this.themeColorAccent)
          .onClick(() => this.moveByOffset(entry.id, 1))
          // 上游取 strings.xml:2761 a11y_move_down
          .accessibilityText(Strings.get('a11y_move_down'))
      } else if (!this.selectionMode()) {
        // 开关、编辑与更多图标并排；key 里带上 enabled，避免 ArkUI 复用节点导致开关不刷新。
        UiSwitchControl({
          checked: entry.enabled,
          onChange: (enabled: boolean) => {
            const rule: TxtTocRule | undefined = this.ruleOfId(entry.id);
            if (rule !== undefined) {
              this.dispatch(txtTocRuleIntentSetRuleEnabled(rule, enabled));
            }
          }
        })
        AppGlyph({ name: 'edit', glyphSize: 18, tint: this.themeColorAccent }).margin({ left: 8 })
          .onClick(() => this.openEditor(entry.id))
          // 上游 `TxtRuleScreen.kt:442` / `HighlightTagRuleScreen.kt:345`：`a11y_edit_named`（编辑 %1$s）。
          .accessibilityText(Strings.format('a11y_edit_named', [entry.title]))
        Stack({ alignContent: Alignment.Center }) {
          AppGlyph({ name: 'more', glyphSize: 18, tint: this.themeColorTextTertiary })
        }.width(32).height(32).margin({ left: 4 })
          // 行内「更多」是本地新增形态（上游 `TxtRuleScreen.kt:443-452` 的 trailingAction 只有删除键），
          // 描述按本地语义取顶栏同款的 `R.string.more_menu`。
          .accessibilityText(Strings.get('more_menu'))
          .onClick(() => { this.rowMenuKey = this.rowMenuKey === entry.id ? '' : entry.id; })
.bindPopup(this.rowMenuKey === entry.id, {
  builder: () => { this.RowMenu(entry) },
  placement: Placement.BottomRight,
  popupColor: '#00000000',
  enableArrow: false,
  autoCancel: true,
  width: PROFILE_MENU_WIDTH,
  onStateChange: (event: PopupStateChangeParam) => {
    if (!event.isVisible && this.rowMenuKey === entry.id) {
      this.rowMenuKey = '';
    }
  }
})
      }
    }.width('100%').padding(16)
      .backgroundColor(this.selectedIdStrings().includes(entry.id) ? this.themeColorSecondaryContainer : this.themeColorSurfaceElevated)
      .borderRadius(12)
      .onClick(() => this.dispatch(txtTocRuleIntentToggleSelection(Number(entry.id))))
  }

  @Builder
  private RowMenu(entry: RuleListEntry) {
    UiMenuPanel({
      items: this.ruleListMenuItems(),
      panelWidth: PROFILE_MENU_WIDTH,
      onSelect: (key: string) => { this.rowMenuKey = ''; this.onRuleListMenuSelect(entry, key); }
    })
  }

  private ruleListMenuItems(): UiMenuItem[] {
    return [
      { key: 'top', title: Strings.get('to_top') },
      { key: 'bottom', title: Strings.get('to_bottom') },
      { key: 'delete', title: '删除' }
    ];
  }

  private onRuleListMenuSelect(entry: RuleListEntry, key: string): void {
    if (key === 'top') {
      this.moveToEdge(entry.id, true);
    } else if (key === 'bottom') {
      this.moveToEdge(entry.id, false);
    } else if (key === 'delete') {
      this.requestDelete([Number(entry.id)]);
    }
  }

  private moveByOffset(id: string, offset: number): void {
    const from: number = this.indexOfId(id);
    if (from < 0) {
      return;
    }
    const to: number = from + offset;
    if (to < 0 || to >= this.uiState.items.length) {
      this.onUnavailableAction(offset < 0 ? '已经在最前面了' : '已经在最后面了');
      return;
    }
    this.dispatch(txtTocRuleIntentMoveItem(from, to));
    this.dispatch(txtTocRuleIntentSaveSortOrder());
  }

  private moveToEdge(id: string, toTop: boolean): void {
    const from: number = this.indexOfId(id);
    if (from < 0) {
      this.onUnavailableAction('该规则已不存在');
      return;
    }
    const to: number = toTop ? 0 : this.uiState.items.length - 1;
    if (from === to) {
      return;
    }
    this.dispatch(txtTocRuleIntentMoveItem(from, to));
    this.dispatch(txtTocRuleIntentSaveSortOrder());
  }

  @Builder
  private dragFollowPreview(entry: RuleListEntry) {
    Text(entry.title).fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary)
      .padding({ left: 14, right: 14, top: 10, bottom: 10 })
      .backgroundColor(this.themeColorSurfaceTertiary).borderRadius(14)
  }

  private beginRowDrag(id: string): void {
    this.dragRowKey = id;
  }

  private endRowDrag(): void {
    this.dragRowKey = '';
  }

  /** 拖拽落点：把源行搬到 insertIndex 处，再一次性落库（对齐上游 `MoveItem` + `SaveSortOrder`）。 */
  private commitRowDrop(insertIndex: number): void {
    const from: number = this.indexOfId(this.dragRowKey);
    this.endRowDrag();
    if (from < 0) {
      return;
    }
    let to: number = insertIndex;
    if (to > from) {
      to -= 1;
    }
    if (to < 0) {
      to = 0;
    }
    if (to >= this.uiState.items.length) {
      to = this.uiState.items.length - 1;
    }
    if (to === from) {
      return;
    }
    this.dispatch(txtTocRuleIntentMoveItem(from, to));
    this.dispatch(txtTocRuleIntentSaveSortOrder());
  }

  @Builder
  private ruleList() {
    List({ space: 8, scroller: this.listScroller }) {
      ForEach(this.listEntries(), (entry: RuleListEntry) => {
        ListItem() {
          this.ruleRow(entry)
        }
        .onDragStart(() => {
          if (this.searchActive() || this.sortMode || this.selectionMode()) {
            return;
          }
          this.beginRowDrag(entry.id);
        })
      }, (entry: RuleListEntry) => `${entry.id}_${entry.enabled ? 1 : 0}_${this.selectedIdStrings().includes(entry.id) ? 1 : 0}`)
    }
    .width('100%')
    .layoutWeight(1)
    .padding({ left: 16, right: 16, top: 8, bottom: 120 })
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
    .editMode(true)
    .onItemDragStart((_event: ItemDragInfo, itemIndex: number) => {
      const entries: RuleListEntry[] = this.listEntries();
      if (itemIndex < 0 || itemIndex >= entries.length) {
        return undefined;
      }
      if (this.searchActive() || this.sortMode || this.selectionMode()) {
        return undefined;
      }
      this.beginRowDrag(entries[itemIndex].id);
      return this.dragFollowPreview(entries[itemIndex]);
    })
    .onItemDrop((_event: ItemDragInfo, _itemIndex: number, insertIndex: number, isSuccess: boolean) => {
      if (isSuccess) {
        this.commitRowDrop(insertIndex);
      } else {
        this.endRowDrag();
      }
    })
  }

  build() {
    Column() {
      Blank().height(32)
      Row() {
        Image($r('app.media.reader_back')).width(20).height(20).fillColor(this.themeColorTextSecondary)
          .width(36).onClick(() => this.onBack())
        Blank().layoutWeight(1)
        AppGlyph({ name: 'search', glyphSize: 19, tint: this.themeColorTextSecondary }).padding({ left: 8, right: 8 })
          .onClick(() => this.dispatch(txtTocRuleIntentSetSearchMode(!this.searchActive())))
          .accessibilityText(Strings.get('search'))
        AppGlyph({ name: 'more', glyphSize: 18, tint: this.themeColorTextSecondary }).padding({ left: 6, right: 8 })
          .onClick(() => { this.importMenuVisible = !this.importMenuVisible; })
          .accessibilityText(Strings.get('more_menu'))
.bindPopup(this.importMenuVisible, {
  builder: this.ImportMenu,
  placement: Placement.BottomRight,
  popupColor: '#00000000',
  enableArrow: false,
  autoCancel: true,
  width: PROFILE_MENU_WIDTH,
  onStateChange: (event: PopupStateChangeParam) => { this.importMenuVisible = event.isVisible; }
})
      }.width('100%').height(40).padding({ left: 18, right: 18 })
      Row() {
        Text(this.selectionMode() ? `已选择 ${this.uiState.selectedIds.length} 项` : 'TXT 目录规则')
          .fontSize(PROFILE_PAGE_TITLE_SIZE).fontWeight(FontWeight.Bold).fontColor(this.themeColorTextPrimary)
      }.width('100%').padding({ left: 18, right: 18, top: 12 })

      if (this.searchActive()) {
        Row() {
          AppGlyph({ name: 'search', glyphSize: 16, tint: '#C5C7D0' }).margin({ right: 8 })
          TextInput({ placeholder: Strings.get('search_txt_toc_rule'), text: this.uiState.searchKey })
            .fontSize(TITLE_SMALL).fontColor(this.themeColorTextSecondary).placeholderColor(this.themeColorTextTertiary)
            .backgroundColor(Color.Transparent).layoutWeight(1)
            .id('my_txt_toc_search')
            .onAppear(() => focusControl.requestFocus('my_txt_toc_search'))
            .onChange((value: string) => this.dispatch(txtTocRuleIntentUpdateSearchQuery(value)))
        }.width('calc(100% - 32vp)').height(48).padding({ left: 14, right: 14 })
          .margin({ left: 16, right: 16, top: 8, bottom: 4 }).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary)).borderRadius(24)
      }

      if (this.selectionMode()) {
        Row() {
          Text(this.uiState.selectedIds.length === 0 ? '取消' : `已选择 ${this.uiState.selectedIds.length} 项`)
            .fontSize(TITLE_SMALL).fontColor(this.themeColorTextSecondary).layoutWeight(1)
            .onClick(() => this.dispatch(txtTocRuleIntentClearSelection()))
          Text(Strings.get('select_all')).fontSize(TITLE_SMALL).fontColor(this.themeColorAccent).padding({ left: 10, right: 10 })
            .onClick(() => this.dispatch(txtTocRuleIntentSelectAll()))
          Text('反选').fontSize(TITLE_SMALL).fontColor(this.themeColorAccent).padding({ left: 0, right: 10 })
            .onClick(() => this.dispatch(txtTocRuleIntentInvertSelection()))
        }.width('100%').padding({ left: 18, right: 18, top: 8, bottom: 4 })
        Row() {
          Text('启用').fontSize(TITLE_SMALL)
            .fontColor(this.uiState.selectedIds.length > 0 ? this.themeColorAccent : '#5C5E68')
            .onClick(() => this.dispatch(txtTocRuleIntentEnableSelection()))
          Text('停用').fontSize(TITLE_SMALL).margin({ left: 18 })
            .fontColor(this.uiState.selectedIds.length > 0 ? this.themeColorAccent : '#5C5E68')
            .onClick(() => this.dispatch(txtTocRuleIntentDisableSelection()))
          Text('导出').fontSize(TITLE_SMALL).margin({ left: 18 })
            .fontColor(this.uiState.selectedIds.length > 0 ? this.themeColorAccent : '#5C5E68')
            .onClick(() => { this.sheetMode = 'export'; })
          Blank().layoutWeight(1)
          Text('删除').fontSize(TITLE_SMALL)
            .fontColor(this.uiState.selectedIds.length > 0 ? '#D99AA5' : '#5C5E68')
            .onClick(() => this.requestDelete(this.uiState.selectedIds))
        }.width('100%').padding({ left: 18, right: 18, top: 2, bottom: 10 })
      }

      if (this.listEntries().length === 0) {
        Column() {
          Text('(；′⌒`)').fontSize(HEADLINE_LARGE).fontColor(this.themeColorTextPrimary)
          Text(this.uiState.searchKey.length > 0 ? '没有匹配的规则' : '暂无 TXT 目录规则')
            .fontSize(TITLE_SMALL).fontColor(this.themeColorTextSecondary).margin({ top: 8 })
        }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
      } else {
        this.ruleList()
      }

      Row() {
        Stack({ alignContent: Alignment.Center }) {
          AppGlyph({ name: 'add', glyphSize: 24, tint: this.themeColorTextPrimary })
        }.width(56).height(56).backgroundColor(this.themeColorAccent).borderRadius(28)
          .onClick(() => this.openCreator())
          // 上游取 RuleListScaffold.kt 默认 FAB add
          .accessibilityText(Strings.get('add'))
      }.width('100%').justifyContent(FlexAlign.End).padding({ right: 16, top: 8, bottom: 16 })

      // ArkUI 一个组件只能绑定一个半模态：同一组件上后挂的 bindSheet 会覆盖前一个、两个都弹不出来
      // （`SourceLoginSheet.ets` 的 build() 注释里有上机实测记录）。所以三个弹层各挂一个 1×1 兄弟节点。
      Stack() {
      }
      .width(1).height(1)
      .bindSheet(this.editorOpen, this.ruleEditorSheet(), {
        height: 620,
        dragBar: true,
        showClose: false,
        backgroundColor: this.themeColorSurfaceTertiary,
        onDisappear: () => this.editorOpen = false
      })
      Stack() {
      }
      .width(1).height(1)
      .bindSheet(this.pendingDeleteIds.length > 0, this.DeleteConfirmSheet(), {
        // 删除确认只有几行文字，用内容自适应高度，避免半屏空白。
        height: SheetSize.FIT_CONTENT,
        dragBar: true,
        showClose: false,
        backgroundColor: this.themeColorSurfaceTertiary,
        onDisappear: () => this.cancelDelete()
      })
      Stack() {
      }
      .width(1).height(1)
      .bindSheet(this.importState.kind === IMPORT_STATE_SUCCESS, this.BatchImportSheet(), {
        height: 620,
        dragBar: true,
        showClose: false,
        backgroundColor: this.themeColorSurfaceTertiary,
        onDisappear: () => this.dispatch(txtTocRuleIntentCancelImport())
      })
      // 上游 `showExportSheet`（`TxtRuleScreen.kt:185`）的 `FilePickerSheet`：
      // 系统文件夹选择器 / 上传 URL 两项，走独立 bindSheet 节点。
      Stack() {
      }
      .width(1).height(1)
      .bindSheet(this.sheetMode.length > 0, this.sheetContent(), {
        height: SheetSize.FIT_CONTENT,
        dragBar: true,
        showClose: false,
        backgroundColor: this.themeColorSurfaceTertiary,
        onDisappear: () => { this.sheetMode = ''; }
      })
    }.width('100%').height('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
  }
}

interface TxtRuleMatchRange {
  start: number;
  end: number;
}

interface TxtRuleTestLine {
  line: string;
  matched: boolean;
}

interface TxtRuleClipboardData {
  name?: string;
  chapterRule?: string;
  rule?: string;
  volumeRule?: string;
  example?: string | null;
}

@Component
export struct DictionaryRulesPage {
  // 容器化：页面不再自己持有规则数组，规则、选中集合、搜索键全部来自 ViewModel
  // （对齐上游 `DictRuleViewModel` 的 `uiState`）。导入态是独立通道，
  // 上游 `importState` 也是独立 StateFlow，不在 `ListUiState` 里。
  @State uiState: DictRuleUiState = emptyDictRuleUiState();
  @State importState: BaseImportUiState<DictRule> = importStateIdle<DictRule>();
  @State importMenuVisible: boolean = false;
  @State ruleEditorMenuVisible: boolean = false;
  /**
   * 半模态来源选择面板的当前分支：'' 关闭 / 'import' 导入 / 'export' 导出 / 'urlInput' 网络导入。
   *
   * 上游是三个独立开关（`DictRuleScreen.kt:100-103` 的 `showUrlInput` / `showImportSheet` /
   * `showExportSheet`），本地合成一个字段是因为 ArkUI 一个组件只能绑一个 `bindSheet`，
   * 多个开关挂在同一节点上会互相覆盖。
   */
  @State sheetMode: string = '';
  /** 网络导入输入框的草稿（上游 `SourceInputDialog` 的 `text` 局部状态）。 */
  @State draftImportUrl: string = '';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('appTopInset') appTopInset: number = 0;
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#E3E5F5';
  // 导入预览右侧状态字四色：上游 `ImportItemRow` 用 primary / secondary / error / outline
  // （`ImportComponents.kt:368-373`）。
  @StorageProp('themeColorPrimary') themeColorPrimary: string = '#3F5BD9';
  @StorageProp('themeColorSecondary') themeColorSecondary: string = '#586249';
  @StorageProp('themeColorError') themeColorError: string = '#B3261E';
  @StorageProp('themeColorOutline') themeColorOutline: string = '#858792';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  onBack: () => void = () => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};

  // ---- 编辑面板草稿：只在弹层里活着，点保存才交给容器（对齐上游 `RuleEditSheet` 的 remember 草稿） ----
  @State showRuleEditor: boolean = false;
  /** 是否处于编辑态（上游 `isNew = editingRule == null`）。 */
  @State editingExisting: boolean = false;
  /** 被编辑规则的原主键；主键是 name，改名等于换主键，保存时要带上去。 */
  private editingOriginalName: string = '';
  /** 编辑时原样带走的两个字段：上游 `fromFields = { old.copy(name, urlRule, showRule) }`。 */
  private editingEnabled: boolean = true;
  private editingSortNumber: number = 0;
  @State draftName: string = '';
  @State draftUrlRule: string = '';
  @State draftShowRule: string = '';
  @State showPasteAuthorization: boolean = false;
  /** 待确认删除的规则名；确认前不动数据。 */
  @State pendingDeleteNames: string[] = [];

  // ---- 导入预览的逐字段编辑草稿（上游 `BatchImportJsonField` 按 JSON 字段逐个渲染） ----
  /** 正在逐字段编辑的导入项下标，-1 表示列表态。 */
  @State importEditingIndex: number = -1;
  @State draftImportName: string = '';
  @State draftImportUrlRule: string = '';
  @State draftImportShowRule: string = '';
  @State draftImportEnabled: boolean = true;
  @State draftImportSortNumber: string = '';
  /**
   * 上一次看到的导入源。上游编辑态用 `remember(currentState.source)` 做 key
   * （`ImportComponents.kt:167`），换了导入源才退出逐字段编辑。
   *
   * 这里不能用 `version`：`updateImportItem` 每改一个字段就 `version + 1`
   * （`BaseRuleViewModel.ets:352`），拿它当 key 会让第一次输入就把编辑态关掉。
   */
  private lastImportSource: string = '';

  private model: DictRuleViewModel | undefined = undefined;
  private listScroller: Scroller = new Scroller();
  private dragRowKey: string = '';
  /** 导入态居中对话框（上游 `BatchImportDialog` 的 Loading / Error 两个分支）。 */
  private importDialogId: number = -1;
  private importDialogBuilder: CustomBuilder | undefined = undefined;

  aboutToAppear(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const model: DictRuleViewModel = new DictRuleViewModel();
    this.model = model;
    model.bindStateSink((state: DictRuleUiState): void => {
      this.uiState = state;
    });
    model.bindEffectSink((effect: DictRuleEffect): void => {
      this.handleEffect(effect);
    });
    // 导入态走独立通道（上游 `importState` 也是独立 StateFlow，不在 `ListUiState` 里）。
    model.bindImportSink((state: BaseImportUiState<DictRule>): void => {
      // 换了导入源就退出逐字段编辑态，免得下标指到另一批数据（上游 `remember(currentState.source)`）。
      if (state.source !== this.lastImportSource) {
        this.lastImportSource = state.source;
        this.importEditingIndex = -1;
      }
      this.importState = state;
      this.syncImportDialog();
    });
    model.initialize(context);
  }

  aboutToDisappear(): void {
    this.closeImportDialog();
    if (this.model !== undefined) {
      this.model.dispose();
      this.model = undefined;
    }
  }

  private dispatch(intent: DictRuleIntent): void {
    if (this.model !== undefined) {
      this.model.onIntent(intent);
    }
  }

  /**
   * 上游 `DictRuleScreen.kt:114-136`：`ShowSnackbar` 走 snackbar，带 `actionLabel`+`url`
   * 时右侧多一个动作（上传成功 = 「复制链接」，点了把 url 写进剪贴板）；
   * `:138-144` 的 `ShowMessage` 走同一处提示。本地没有 snackbar，用带副按钮的对话框等价呈现。
   */
  private handleEffect(effect: DictRuleEffect): void {
    if (effect.kind !== 'ShowMessage') {
      return;
    }
    if (effect.actionLabel.length > 0 && effect.url.length > 0) {
      const actionLabel: string = effect.actionLabel;
      const url: string = effect.url;
      this.getUIContext().showAlertDialog({
        title: effect.message,
        message: url,
        autoCancel: true,
        primaryButton: {
          value: '关闭',
          action: (): void => {
          }
        },
        secondaryButton: {
          value: actionLabel,
          action: (): void => {
            void this.copyToClipboard(url);
          }
        }
      });
      return;
    }
    this.onUnavailableAction(effect.message);
  }

  /** 上传成功后的「复制链接」：与标签规则页同一套写法（`HighlightTagRulesPage.copyToClipboard`）。 */
  private async copyToClipboard(text: string): Promise<void> {
    try {
      const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
      await pasteboard.getSystemPasteboard().setData(data);
      this.onUnavailableAction('链接已复制');
    } catch (error) {
      AppLog.put(`复制链接失败：${(error as Error).message}`);
      this.onUnavailableAction('复制失败');
    }
  }

  // ---- 状态派生 ----

  private searchActive(): boolean {
    return this.uiState.interaction.isSearchMode;
  }

  /** 上游 `inSelectionMode = selectedIds.isNotEmpty()`。 */
  private selectionMode(): boolean {
    return this.uiState.selectedIds.length > 0;
  }

  private selectedNames(): string[] {
    return this.uiState.selectedIds.slice();
  }

  private indexOfName(name: string): number {
    for (let i = 0; i < this.uiState.items.length; i++) {
      if (this.uiState.items[i].id === name) {
        return i;
      }
    }
    return -1;
  }

  private ruleOfName(name: string): DictRule | undefined {
    for (let i = 0; i < this.uiState.items.length; i++) {
      if (this.uiState.items[i].id === name) {
        return this.uiState.items[i].rule;
      }
    }
    return undefined;
  }

  @Builder
  private ImportMenu() {
    UiMenuPanel({
      items: this.dictImportItems(),
      panelWidth: PROFILE_MENU_WIDTH,
      onSelect: (key: string) => { this.importMenuVisible = false; this.onDictImportSelect(key); }
    })
  }

  /**
   * 顶栏「更多」菜单。
   *
   * 上游 `DictRuleScreen.kt:283-323` 只给 `dropDownMenuContent` 传了一项 `import_str`（导入），
   * 没有排序/选择模式/导出等条目——排序走长按拖拽、导出在选择操作条里。
   */
  private dictImportItems(): UiMenuItem[] {
    return [
      { key: 'import', title: '导入' }
    ];
  }

  private onDictImportSelect(key: string): void {
    if (key === 'import') {
      // 上游 `showImportSheet = true`：先弹来源选择（文件 / 网络），不是直接开文件选择器。
      this.sheetMode = 'import';
    }
  }

  // ---- 导入导出：页面只负责选文件，内容解析与落盘在容器 ----

  /** 上游 `FilePickerSheet(onSelectSysFile)`：选一个 json/txt 交给 `ImportSource`。 */
  private async pickImportFile(): Promise<void> {
    try {
      const context = this.getUIContext().getHostContext();
      if (context === undefined) {
        return;
      }
      // 后缀过滤与 8 MB 上限由仓储统一管（`DictRuleRepository.pickImportFile`）。
      const text: string = await appContainer().dictRule.pickImportFile(context);
      if (text.length === 0) {
        return;
      }
      await this.importFromText(text);
    } catch (error) {
      this.onUnavailableAction(`读取规则文件失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /** 上游 `exportDoc = rememberLauncherForActivityResult(CreateDocument("application/json"))`。 */
  private async pickExportFile(): Promise<void> {
    try {
      const options: picker.DocumentSaveOptions = new picker.DocumentSaveOptions();
      options.newFileNames = [`exportDictRule-${Date.now()}.json`];
      options.fileSuffixChoices = ['JSON 规则|.json'];
      const context = this.getUIContext().getHostContext();
      if (context === undefined) {
        return;
      }
      const uris: string[] = await new picker.DocumentViewPicker(context).save(options);
      if (uris.length === 0) {
        return;
      }
      this.dispatch(dictRuleIntentExportSelection(uris[0]));
    } catch (error) {
      this.onUnavailableAction('选择保存位置失败');
    }
  }

  /**
   * 网络导入 / 文件导入共用的入口：把地址或直接粘贴的 JSON 解析成文本再交给容器。
   *
   * 上游这段在 `BaseRuleViewModel.resolveSource` 里，本地容器只接收已解析文本，
   * 所以页面先解析——与标签规则页 `importFromText` 同一套。
   */
  private async importFromText(raw: string): Promise<void> {
    try {
      const resolved: string = await ImportTextSource.resolveText(raw);
      this.dispatch(dictRuleIntentImportSource(resolved));
    } catch (error) {
      this.onUnavailableAction(error instanceof Error ? error.message : String(error));
    }
  }

  // ---- 来源选择半模态：对齐上游 `FilePickerSheet` / `OptionSheet` ----

  /**
   * 上游 `DictRuleScreen.kt:191-204` 的导入 `FilePickerSheet`：
   * `onSelectSysFile`（系统文件选择器）+ `onManualInput`（输入URL）两项。
   */
  @Builder
  private importSourceSheet() {
    Column() {
      Row() {
        Text(Strings.get('import_dict_rule')).fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary)
      }.width('100%').padding({ left: 18, right: 18, top: 14, bottom: 12 })
      Row({ space: 12 }) {
        this.sourceOption('uploadFile', Strings.get('sys_file_picker'), (): void => {
          this.sheetMode = '';
          void this.pickImportFile();
        })
        this.sourceOption('profileNoteAdd', Strings.get('manual_input'), (): void => {
          this.sheetMode = 'urlInput';
          this.draftImportUrl = '';
        })
      }.width('100%').padding({ left: 18, right: 18 }).alignItems(VerticalAlign.Top)
      Column().height(24)
    }.width('100%')
  }

  /**
   * 上游 `DictRuleScreen.kt:175-188` 的导出 `FilePickerSheet`：
   * `onSelectSysDir`（系统文件夹选择器）+ `onUpload`（上传 URL）两项。
   */
  @Builder
  private exportSheet() {
    Column() {
      Row() {
        Text('导出').fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary)
      }.width('100%').padding({ left: 18, right: 18, top: 14, bottom: 12 })
      Row({ space: 12 }) {
        this.sourceOption('folderOpen', Strings.get('sys_folder_picker'), (): void => {
          this.sheetMode = '';
          void this.pickExportFile();
        })
        this.sourceOption('cloudUpload', Strings.get('upload_url'), (): void => {
          this.sheetMode = '';
          this.dispatch(dictRuleIntentUploadSelection());
        })
      }.width('100%').padding({ left: 18, right: 18 }).alignItems(VerticalAlign.Top)
      Column().height(24)
    }.width('100%')
  }

  /** 上游 `OptionCard`（`OptionSheet.kt:54-87`）：图标 32 + 文案，100 高、圆角 12。 */
  @Builder
  private sourceOption(icon: AppGlyphName, label: string, action: () => void) {
    Column({ space: 8 }) {
      AppGlyph({ name: icon, glyphSize: 32, tint: this.themeColorAccent })
      Text(label).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary)
        .maxLines(1).textAlign(TextAlign.Center)
    }.layoutWeight(1).height(100).justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
      .backgroundColor(this.themeColorSurfacePrimary).borderRadius(12)
      .onClick(action)
  }

  /** 上游 `SourceInputDialog(title = import_on_line)`：一个输入框 + 取消/确认。 */
  @Builder
  private urlInputSheet() {
    Column() {
      Text('网络导入').fontSize(HEADLINE_SMALL).fontWeight(FontWeight.Medium)
        .fontColor(this.themeColorTextPrimary)
        .width('100%').padding({ left: 18, right: 18, top: 16, bottom: 10 })
      TextArea({ placeholder: Strings.get('input_url_or_json_hint'), text: this.draftImportUrl })
        .fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary)
        .placeholderColor(this.themeColorTextTertiary)
        .backgroundColor('#24252C').borderRadius(12).height(120).padding(12)
        .width('calc(100% - 36vp)').margin({ left: 18, right: 18 })
        .onChange((value: string) => { this.draftImportUrl = value; })
      Row() {
        Text('取消').fontSize(LABEL_LARGE).fontColor(this.themeColorTextTertiary)
          .layoutWeight(1).textAlign(TextAlign.Center).padding({ top: 14, bottom: 14 })
          .onClick(() => { this.sheetMode = ''; })
        Text('确认').fontSize(LABEL_LARGE).fontColor(this.themeColorAccent)
          .layoutWeight(1).textAlign(TextAlign.Center).padding({ top: 14, bottom: 14 })
          .onClick(() => {
            const text: string = this.draftImportUrl.trim();
            if (text.length === 0) {
              return;
            }
            this.sheetMode = '';
            void this.importFromText(text);
          })
      }.width('100%').padding({ left: 8, right: 8, top: 12, bottom: 12 })
    }.width('100%').alignItems(HorizontalAlign.Start).backgroundColor('#17181E')
  }

  /** 三个来源面板共用同一个 bindSheet，按 `sheetMode` 分发（ArkUI 一个节点只能绑一个半模态）。 */
  @Builder
  private sheetContent() {
    if (this.sheetMode === 'import') {
      this.importSourceSheet()
    } else if (this.sheetMode === 'export') {
      this.exportSheet()
    } else if (this.sheetMode === 'urlInput') {
      this.urlInputSheet()
    }
  }

  // ---- 编辑面板：上游 `RuleEditSheet(title = dict_rule, label1 = url_rule, label2 = show_rule)` ----

  @Builder
  private RuleEditorMenu() {
    UiMenuPanel({
      items: this.dictEditorMenuItems(),
      panelWidth: PROFILE_MENU_WIDTH,
      onSelect: (key: string) => { this.ruleEditorMenuVisible = false; this.onDictEditorMenuSelect(key); }
    })
  }

  /** 上游 `RuleEditSheet.kt:161-186` 的右上角菜单两项：`copy_rule` / `paste_rule`。 */
  private dictEditorMenuItems(): UiMenuItem[] {
    return [
      { key: 'copy', title: Strings.get('copy_rule') },
      { key: 'paste', title: Strings.get('paste_rule') }
    ];
  }

  private onDictEditorMenuSelect(key: string): void {
    if (key === 'copy') {
      this.copyDraftRule();
    } else if (key === 'paste') {
      // 鸿蒙读剪贴板要走 PasteButton 授权，不能直接 getData()，所以这里只把授权按钮亮出来。
      this.showPasteAuthorization = true;
    }
  }

  /**
   * 上游 `getCurrentEntity() = fromFields(fields, initial)`：
   * 新建时 `DictRule(name, urlRule, showRule)`（enabled 默认 true、sortNumber 默认 0）；
   * 编辑时 `initial.copy(name, urlRule, showRule)`，enabled / sortNumber 原样带走。
   */
  private buildDraftRule(): DictRule {
    return {
      name: this.draftName,
      urlRule: this.draftUrlRule,
      showRule: this.draftShowRule,
      enabled: this.editingExisting ? this.editingEnabled : true,
      sortNumber: this.editingExisting ? this.editingSortNumber : 0
    };
  }

  private copyDraftRule(): void {
    // 上游 `onCopy(getCurrentEntity())` → `CopyRule` → `GSON.toJson(rule)`，整条规则原样序列化。
    this.dispatch(dictRuleIntentCopyRule(this.buildDraftRule()));
    this.onUnavailableAction(Strings.get('rule_copied_to_clipboard'));
  }

  /**
   * 上游 `onPaste = viewModel::pasteRule`：容器读剪贴板并解析，成功返回规则对象，
   * 这里只负责填进草稿；失败（空剪贴板 / 格式不对）由容器发 ShowMessage。
   */
  private async pasteRuleFromClipboard(result: PasteButtonOnClickResult): Promise<void> {
    this.showPasteAuthorization = false;
    if (result !== PasteButtonOnClickResult.SUCCESS) {
      this.onUnavailableAction('未获得读取剪贴板授权');
      return;
    }
    if (this.model === undefined) {
      return;
    }
    const pasted: DictRule | undefined = await this.model.pasteRule();
    if (pasted === undefined) {
      return;
    }
    this.draftName = pasted.name;
    this.draftUrlRule = pasted.urlRule;
    this.draftShowRule = pasted.showRule;
    this.editingEnabled = pasted.enabled;
    this.editingSortNumber = pasted.sortNumber;
    this.onUnavailableAction('规则已从剪贴板填入');
  }

  /** 上游 `onAddClick = { editingRule = null; showEditSheet = true }`。 */
  private openCreator(): void {
    this.editingExisting = false;
    this.editingOriginalName = '';
    this.editingEnabled = true;
    this.editingSortNumber = 0;
    this.draftName = '';
    this.draftUrlRule = '';
    this.draftShowRule = '';
    this.showPasteAuthorization = false;
    this.showRuleEditor = true;
  }

  /** 上游 `onClickEdit = { editingRule = item.rule; showEditSheet = true }`：草稿取原值。 */
  private openEditor(name: string): void {
    const rule: DictRule | undefined = this.ruleOfName(name);
    if (rule === undefined) {
      return;
    }
    this.editingExisting = true;
    this.editingOriginalName = rule.name;
    this.editingEnabled = rule.enabled;
    this.editingSortNumber = rule.sortNumber;
    this.draftName = rule.name;
    this.draftUrlRule = rule.urlRule;
    this.draftShowRule = rule.showRule;
    this.showPasteAuthorization = false;
    this.showRuleEditor = true;
  }

  /**
   * 上游 `onSave = { SaveRule(updatedRule, isNew = editingRule == null, originalName = editingRule?.name) }`。
   *
   * 主键为空时上游 `DictRule(name = "")` 也能落库（Room 主键是空串），但本地列表会立刻多出一条
   * 无名字规则、且再点「添加」还会撞同一个空主键。这里按上游编辑面板的必填语义拦一下。
   */
  private saveDraftRule(): void {
    if (this.draftName.trim().length === 0) {
      this.onUnavailableAction('名称不能为空');
      return;
    }
    this.dispatch(dictRuleIntentSaveRule(this.buildDraftRule(), !this.editingExisting,
      this.editingExisting ? this.editingOriginalName : undefined));
    this.showRuleEditor = false;
  }

  @Builder
  private ruleEditorSheet() {
    Column() {
      Row() {
        // 上游 `RuleEditSheet(title = dict_rule)`：标题固定「字典规则」，不随新建/编辑变化。
        Text(Strings.get('dict_rule')).fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary).layoutWeight(1)
        // 上游 `startAction = MediumTonalButton(Close)`。
        Stack({ alignContent: Alignment.Center }) {
          AppGlyph({ name: 'profileClose', glyphSize: 20, tint: this.themeColorTextSecondary })
        }.width(40).height(40).onClick(() => { this.showRuleEditor = false; })
          .accessibilityText(Strings.get('close'))
        // 上游 `endAction = MediumTonalButton(MoreVert)` + `RoundDropdownMenu`（copy_rule / paste_rule）。
        Stack({ alignContent: Alignment.Center }) {
          AppGlyph({ name: 'more', glyphSize: 19, tint: this.themeColorTextSecondary })
        }.width(40).height(40)
          .onClick(() => { this.ruleEditorMenuVisible = !this.ruleEditorMenuVisible; })
          .accessibilityText(Strings.get('more_menu'))
          .bindPopup(this.ruleEditorMenuVisible, {
            builder: this.RuleEditorMenu,
            placement: Placement.BottomRight,
            popupColor: '#00000000',
            enableArrow: false,
            autoCancel: true,
            width: PROFILE_MENU_WIDTH,
            onStateChange: (event: PopupStateChangeParam) => { this.ruleEditorMenuVisible = event.isVisible; }
          })
      }.width('100%').padding({ left: 18, right: 12, top: 12, bottom: 10 })
      Scroll() {
        Column() {
          Text('名称').fontSize(LABEL_LARGE_EMPHASIZED).fontColor('#C3C5CD').margin({ left: 14, bottom: 3 })
          TextInput({ placeholder: '', text: this.draftName }).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
            .height(54).backgroundColor('#24252C').borderRadius(8)
            .padding({ left: 14, right: 14 }).width('100%')
            .onChange((value: string) => this.draftName = value)
          Text(Strings.get('url_rule')).fontSize(LABEL_LARGE_EMPHASIZED).fontColor('#C3C5CD').margin({ left: 14, bottom: 3, top: 8 })
          TextArea({ placeholder: '', text: this.draftUrlRule }).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
            .height(120).backgroundColor('#24252C').borderRadius(8)
            .padding({ left: 14, right: 14, top: 14 }).width('100%')
            .onChange((value: string) => this.draftUrlRule = value)
          Text(Strings.get('show_rule')).fontSize(LABEL_LARGE_EMPHASIZED).fontColor('#C3C5CD').margin({ left: 14, bottom: 3, top: 8 })
          TextArea({ placeholder: '', text: this.draftShowRule }).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
            .height(120).backgroundColor('#24252C').borderRadius(8)
            .padding({ left: 14, right: 14, top: 14 }).width('100%')
            .onChange((value: string) => this.draftShowRule = value)
        }.width('100%').alignItems(HorizontalAlign.Start).padding({ left: 16, right: 16, bottom: 120 })
      }.edgeEffect(EdgeEffect.None).layoutWeight(1).scrollBar(BarState.Off)
      Row() {
        // 上游 `RuleEditSheet` 没有 PasteButton，粘贴走右上角菜单；鸿蒙读剪贴板必须由
        // PasteButton 触发（无授权时 `getData()` 直接抛错），所以菜单点「粘贴规则」后把按钮亮出来。
        if (this.showPasteAuthorization) {
          PasteButton({ text: PasteDescription.PASTE, buttonType: ButtonType.Capsule })
            .onClick(async (_event: ClickEvent, result: PasteButtonOnClickResult) =>
              await this.pasteRuleFromClipboard(result))
        }
        Blank()
        Stack({ alignContent: Alignment.Center }) {
          AppGlyph({ name: 'profileSave', glyphSize: 20, tint: this.themeColorAccent })
        }.width(50).height(50).backgroundColor('#454F70').borderRadius(14)
          .onClick(() => this.saveDraftRule())
          .accessibilityText(Strings.get('save'))
      }.width('100%').padding({ left: 16, right: 16, top: 8, bottom: 14 })
    }.width('100%').height('100%').backgroundColor('#17181E')
  }

  // ---- 删除确认：上游 `RuleListScaffold` 的 AppAlertDialog(delete / sure_del / ok / cancel) ----

  private requestDelete(names: string[]): void {
    if (names.length === 0) {
      return;
    }
    this.pendingDeleteNames = names;
  }

  private confirmDelete(): void {
    const names: string[] = this.pendingDeleteNames;
    this.pendingDeleteNames = [];
    if (names.length === 1) {
      const rule: DictRule | undefined = this.ruleOfName(names[0]);
      if (rule !== undefined) {
        this.dispatch(dictRuleIntentDeleteRule(rule));
      }
      return;
    }
    this.dispatch(dictRuleIntentSetSelection(names));
    this.dispatch(dictRuleIntentDeleteSelection());
  }

  private cancelDelete(): void {
    this.pendingDeleteNames = [];
  }

  @Builder
  private DeleteConfirmSheet() {
    Column() {
      Text('删除').fontSize(HEADLINE_SMALL).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
        .width('100%').padding({ left: 18, right: 18, top: 16, bottom: 10 })
      // 上游 `AppAlertDialog(title = delete, text = sure_del, confirmText = ok, dismissText = cancel)`。
      Text(Strings.get('sure_del'))
        .fontSize(TITLE_SMALL).fontColor(this.themeColorTextTertiary)
        .width('100%').padding({ left: 18, right: 18, bottom: 20 })
      Row() {
        Text('取消').fontSize(LABEL_LARGE).fontColor(this.themeColorTextTertiary).layoutWeight(1).textAlign(TextAlign.Center)
          .padding({ top: 14, bottom: 14 })
          .onClick(() => this.cancelDelete())
        Text('确认').fontSize(LABEL_LARGE).fontColor(this.themeColorAccent).layoutWeight(1).textAlign(TextAlign.Center)
          .padding({ top: 14, bottom: 14 })
          .onClick(() => this.confirmDelete())
      }.width('100%').padding({ left: 8, right: 8, bottom: 12 })
    }.width('100%').alignItems(HorizontalAlign.Start).backgroundColor('#17181E')
  }

  // ---- 导入预览：对齐上游 BatchImportDialog 的 Loading / Error / Success 三态 ----

  private importSelectedCount(): number {
    let count: number = 0;
    for (let i = 0; i < this.importState.items.length; i++) {
      if (this.importState.items[i].isSelected) {
        count += 1;
      }
    }
    return count;
  }

  private importAllSelected(): boolean {
    return this.importState.items.length > 0 && this.importSelectedCount() === this.importState.items.length;
  }

  /**
   * 导入态的居中对话框。
   *
   * 上游 `BatchImportDialog`（`ImportComponents.kt:111`）有三个分支：`Loading` 走
   * `AppAlertDialog(title = loading)` + 进度圈，`Error` 走 `AppAlertDialog(title = error)`
   * + `AppText(error.msg)`，`Success` 才切到半模态列表。本地列表那支用 bindSheet 承载，
   * 前两支没有对应的半模态形态，改用 `openCustomDialog` 承载 `AppAlertDialog`。
   */
  private syncImportDialog(): void {
    const kind: string = this.importState.kind;
    const needDialog: boolean = kind === IMPORT_STATE_LOADING || kind === IMPORT_STATE_ERROR;
    if (!needDialog) {
      this.closeImportDialog();
      return;
    }
    if (this.importDialogId >= 0) {
      // 已经在显示：内容跟着 importState 走，不用重开。
      return;
    }
    this.importDialogBuilder = (): void => { this.ImportStateDialog(); };
    this.getUIContext().getPromptAction().openCustomDialog({
      builder: this.importDialogBuilder,
      autoCancel: false,
      alignment: DialogAlignment.Center
    }).then((dialogId: number) => {
      this.importDialogId = dialogId;
    }).catch((error: Error) => {
      console.warn('打开导入状态对话框失败:', error);
    });
  }

  private closeImportDialog(): void {
    if (this.importDialogId >= 0) {
      // 同 ProfileSubPages 里其它 closeCustomDialog 调用点：对话框已被系统回收时会抛
      // 100001，关一个不存在的对话框对用户没有可感知后果，吞掉即可。
      try {
        this.getUIContext().getPromptAction().closeCustomDialog(this.importDialogId);
      } catch (error) {
        console.warn('关闭导入状态对话框失败:', error);
      }
      this.importDialogId = -1;
    }
  }

  @Builder
  private ImportStateDialog() {
    AppAlertDialog({
      title: this.importState.kind === IMPORT_STATE_ERROR ? '错误' : '加载中…',
      text: this.importState.kind === IMPORT_STATE_ERROR ? this.importState.msg : '',
      confirmText: '确认',
      showDismiss: false,
      onConfirm: () => {
        this.closeImportDialog();
        this.dispatch(dictRuleIntentCancelImport());
      }
    })
  }

  @Builder
  private BatchImportSheet() {
    Column() {
      Row() {
        // 上游 `sheetTitle`：编辑态显示被编辑项的标题，否则显示「已选 n / m」，再否则回落到总标题。
        Text(this.importEditingIndex >= 0
          ? this.importItemTitle(this.importEditingIndex)
          : (this.importSelectedCount() > 0
            ? `已选 ${this.importSelectedCount()} / ${this.importState.items.length}` : Strings.get('import_dict_rule')))
          .fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary).layoutWeight(1)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        if (this.importEditingIndex >= 0) {
          // 上游 startAction 在编辑态换成返回箭头（`ImportComponents.kt:184-191`）。
          Stack() {
            Image($r('app.media.reader_back')).width(20).height(20)
          }
          .width(40).height(40)
          .onClick(() => { this.importEditingIndex = -1; })
          .accessibilityText(Strings.get('back'))
        } else if (this.importSelectedCount() > 0) {
          // 上游 endAction 仅在非编辑态且选中数 > 0 时出现（`:206-219`）。
          AppGlyph({ name: 'profileCheck', glyphSize: 20, tint: this.themeColorAccent })
            .onClick(() => { this.dispatch(dictRuleIntentSaveImportedRules()); })
            .accessibilityText(Strings.get('import_str'))
        }
      }.width('100%').padding({ left: 18, right: 16, top: 8, bottom: 12 })
      if (this.importEditingIndex < 0) {
        Row() {
          Text(this.importAllSelected() ? '全不选' : Strings.get('select_all'))
            .fontSize(TITLE_SMALL).fontColor(this.themeColorAccent).layoutWeight(1)
            .onClick(() => this.dispatch(dictRuleIntentToggleImportAll(!this.importAllSelected())))
          Text('取消').fontSize(TITLE_SMALL).fontColor(this.themeColorTextTertiary)
            .onClick(() => this.dispatch(dictRuleIntentCancelImport()))
        }.width('100%').padding({ left: 18, right: 18, bottom: 8 })
        List({ space: 8 }) {
          ForEach(this.importState.items, (wrapper: ImportItemWrapper<DictRule>, index: number) => {
            ListItem() {
              Row() {
                AppGlyph({ name: wrapper.isSelected ? 'profileCheck' : 'profileClose', glyphSize: 20,
                  tint: wrapper.isSelected ? this.themeColorAccent : this.themeColorTextTertiary }).margin({ right: 12 })
                Column() {
                  // 上游 `itemTitle = { it.name }`。
                  Text(wrapper.data.name)
                    .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary).maxLines(1)
                  // 上游 `itemSubtitle = { it.urlRule.takeIf { it.isNotBlank() } }`。
                  if (wrapper.data.urlRule.length > 0) {
                    Text(wrapper.data.urlRule).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
                      .margin({ top: 4 }).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                  }
                }.alignItems(HorizontalAlign.Start).layoutWeight(1).constraintSize({ minWidth: 0 })
                // 上游 `ImportItemRow` 的右侧状态字，四态四色（`ImportComponents.kt:359-375`）。
                Text(this.importStatusLabel(wrapper.status))
                  .fontSize(LABEL_MEDIUM).fontColor(this.importStatusColor(wrapper.status))
                  .margin({ right: 4 })
                // 上游右侧「详情」键（`SmallPlainButton(Icons.Default.Info, R.string.details)`）。
                Stack() {
                  AppGlyph({ name: 'info', glyphSize: 18, tint: this.themeColorTextTertiary })
                }
                .width(32).height(32)
                .onClick(() => { this.openImportEditor(index); })
                .accessibilityText(Strings.get('details'))
              }.width('100%').padding(14).backgroundColor(this.themeColorSurfaceTertiary).borderRadius(14)
                .onClick(() => this.dispatch(dictRuleIntentToggleImportSelection(index)))
            }
          }, (wrapper: ImportItemWrapper<DictRule>, index: number) =>
            `dict_import_${index}_${wrapper.isSelected ? 1 : 0}_${wrapper.status}_${this.importState.version}`)
        }.width('100%').layoutWeight(1).scrollBar(BarState.Off)
        .padding({ left: 16, right: 16, bottom: 16 })
      } else {
        // 上游 `BatchImportJsonEditContent`：`GSON.toJsonTree(data)` 的每个字段一项，
        // `BatchImportJsonField(name = entry.key)` 直接把 **JSON 字段原名**当标签（`ImportComponents.kt:275-286`），
        // 布尔字段渲染成开关卡片（`:318-330`），其余渲染输入框；字符串字段是单行
        // （`:330-340` 的 `singleLine = !isJsonText`，只有对象/数组才放开成 8 行）。
        // 字段顺序即 `DictRule.kt:15-23` 的声明顺序：name / urlRule / showRule / enabled / sortNumber。
        Scroll() {
          Column({ space: 8 }) {
            Text('name').fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary).margin({ left: 4 })
            TextInput({ text: this.draftImportName })
              .height(48).backgroundColor('#24252C').borderRadius(8).padding({ left: 14, right: 14 })
              .onChange((value: string) => { this.draftImportName = value; this.applyImportEdit(); })
            Text('urlRule').fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary).margin({ left: 4 })
            TextInput({ text: this.draftImportUrlRule })
              .height(48).backgroundColor('#24252C').borderRadius(8).padding({ left: 14, right: 14 })
              .onChange((value: string) => { this.draftImportUrlRule = value; this.applyImportEdit(); })
            Text('showRule').fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary).margin({ left: 4 })
            TextInput({ text: this.draftImportShowRule })
              .height(48).backgroundColor('#24252C').borderRadius(8).padding({ left: 14, right: 14 })
              .onChange((value: string) => { this.draftImportShowRule = value; this.applyImportEdit(); })
            // 上游布尔字段走 `SwitchSettingItem`，外面还包一层 `GlassCard`（`ImportComponents.kt:320-329`）。
            Row() {
              Text('enabled').fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary).layoutWeight(1)
              UiSwitchControl({
                checked: this.draftImportEnabled,
                onChange: (enabled: boolean) => { this.draftImportEnabled = enabled; this.applyImportEdit(); }
              })
            }.width('100%').padding({ left: 14, right: 14, top: 10, bottom: 10 })
              .backgroundColor('#24252C').borderRadius(8)
            Text('sortNumber').fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary).margin({ left: 4 })
            TextInput({ text: this.draftImportSortNumber })
              .height(48).backgroundColor('#24252C').borderRadius(8).padding({ left: 14, right: 14 })
              .type(InputType.Number)
              .onChange((value: string) => { this.draftImportSortNumber = value; this.applyImportEdit(); })
          }.padding({ left: 16, right: 16, bottom: 16 })
        }.layoutWeight(1).edgeEffect(EdgeEffect.None).scrollBar(BarState.Off)
      }
    }.width('100%').height('100%')
  }

  /** 导入预览标题：上游 `itemTitle = { it.name }`。 */
  private importItemTitle(index: number): string {
    if (index < 0 || index >= this.importState.items.length) {
      return Strings.get('import_dict_rule');
    }
    return this.importState.items[index].data.name;
  }

  /** 进入某一项的逐字段编辑，把当前值装进草稿。 */
  private openImportEditor(index: number): void {
    if (index < 0 || index >= this.importState.items.length) {
      return;
    }
    const rule: DictRule = this.importState.items[index].data;
    this.draftImportName = rule.name;
    this.draftImportUrlRule = rule.urlRule;
    this.draftImportShowRule = rule.showRule;
    this.draftImportEnabled = rule.enabled;
    this.draftImportSortNumber = `${rule.sortNumber}`;
    this.importEditingIndex = index;
  }

  /**
   * 把草稿回写成一条新规则并发 `UpdateImportItem`。
   *
   * 上游 `BatchImportJsonField` 每改一个字段就 `onValueChange` → `toImportDataLike` → `onUpdateItem`，
   * 数字字段解析失败时保留原值（`ImportComponents.kt:419-427` 的 `toLongOrNull`）。
   */
  private applyImportEdit(): void {
    if (this.importEditingIndex < 0 || this.importEditingIndex >= this.importState.items.length) {
      return;
    }
    const original: DictRule = this.importState.items[this.importEditingIndex].data;
    const parsedSort: number = Number.parseInt(this.draftImportSortNumber, 10);
    const updated: DictRule = {
      name: this.draftImportName,
      urlRule: this.draftImportUrlRule,
      showRule: this.draftImportShowRule,
      enabled: this.draftImportEnabled,
      sortNumber: Number.isNaN(parsedSort) ? original.sortNumber : parsedSort
    };
    this.dispatch(dictRuleIntentUpdateImportItem(this.importEditingIndex, updated));
  }

  /** 上游 `ImportStatus` 四态文案（`ImportComponents.kt:361-367`）。 */
  private importStatusLabel(status: ImportStatus): string {
    if (status === ImportStatus.New) {
      return Strings.get('import_status_new');
    }
    if (status === ImportStatus.Update) {
      return '更新';
    }
    if (status === ImportStatus.Existing) {
      return Strings.get('import_status_existing');
    }
    return '错误';
  }

  /** 上游四态四色：新增 primary / 更新 secondary / 错误 error / 其余 outline（`:368-373`）。 */
  private importStatusColor(status: ImportStatus): string {
    if (status === ImportStatus.New) {
      return this.themeColorPrimary;
    }
    if (status === ImportStatus.Update) {
      return this.themeColorSecondary;
    }
    if (status === ImportStatus.Error) {
      return this.themeColorError;
    }
    return this.themeColorOutline;
  }

  // ---- 列表行：对齐上游 `ReorderableSelectionItem` + 可拖拽排序 ----

  @Builder
  private ruleRow(item: DictRuleItemUi) {
    Row() {
      if (this.selectionMode()) {
        AppGlyph({ name: this.uiState.selectedIds.includes(item.id) ? 'profileCheck' : 'profileClose',
          glyphSize: 20, tint: this.uiState.selectedIds.includes(item.id) ? this.themeColorAccent : this.themeColorTextTertiary })
          .margin({ right: 12 })
      }
      // 上游 `ReorderableSelectionItem(title = item.id)`，没有 subtitle（`DictRuleScreen.kt:329-381`）。
      Text(item.id).fontSize(BODY_MEDIUM)
        .fontColor(item.isEnabled ? this.themeColorTextPrimary : this.themeColorTextTertiary).maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1).constraintSize({ minWidth: 0 })
      if (!this.selectionMode()) {
        // 开关、编辑、删除并排；key 里带上 enabled，避免 ArkUI 复用节点导致开关不刷新。
        UiSwitchControl({
          checked: item.isEnabled,
          onChange: (enabled: boolean) => {
            this.dispatch(dictRuleIntentSetRuleEnabled(item.rule, enabled));
          }
        })
        AppGlyph({ name: 'edit', glyphSize: 18, tint: this.themeColorAccent }).margin({ left: 8 })
          .onClick(() => this.openEditor(item.id))
          // 上游 `DictRuleScreen.kt:367`：`a11y_edit_named`（编辑 %1$s）。
          .accessibilityText(Strings.format('a11y_edit_named', [item.id]))
        // 上游 `trailingAction = SmallPlainButton(Delete)`：行内直接删除键。
        AppGlyph({ name: 'delete', glyphSize: 18, tint: this.themeColorTextTertiary }).margin({ left: 8 })
          .onClick(() => this.requestDelete([item.id]))
          // 上游 `DictRuleScreen.kt:374`：`a11y_delete_named`（删除 %1$s）。
          .accessibilityText(Strings.format('a11y_delete_named', [item.id]))
      }
    }.width('100%').padding(16)
      .backgroundColor(this.uiState.selectedIds.includes(item.id) ? this.themeColorSecondaryContainer : this.themeColorSurfaceElevated)
      .borderRadius(12)
      .onClick(() => this.dispatch(dictRuleIntentToggleSelection(item.id)))
  }

  @Builder
  private dragFollowPreview(item: DictRuleItemUi) {
    Text(item.id).fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary)
      .padding({ left: 14, right: 14, top: 10, bottom: 10 })
      .backgroundColor(this.themeColorSurfaceTertiary).borderRadius(14)
  }

  private beginRowDrag(name: string): void {
    this.dragRowKey = name;
  }

  private endRowDrag(): void {
    this.dragRowKey = '';
  }

  /** 拖拽落点：把源行搬到 insertIndex 处，再一次性落库（对齐上游 `MoveItem` + `SaveSortOrder`）。 */
  private commitRowDrop(insertIndex: number): void {
    const from: number = this.indexOfName(this.dragRowKey);
    this.endRowDrag();
    if (from < 0) {
      return;
    }
    let to: number = insertIndex;
    if (to > from) {
      to -= 1;
    }
    if (to < 0) {
      to = 0;
    }
    if (to >= this.uiState.items.length) {
      to = this.uiState.items.length - 1;
    }
    if (to === from) {
      return;
    }
    this.dispatch(dictRuleIntentMoveItem(from, to));
    this.dispatch(dictRuleIntentSaveSortOrder());
  }

  @Builder
  private ruleList() {
    List({ space: 8, scroller: this.listScroller }) {
      ForEach(this.uiState.items, (item: DictRuleItemUi) => {
        ListItem() {
          this.ruleRow(item)
        }
        .onDragStart(() => {
          if (this.searchActive() || this.selectionMode()) {
            return;
          }
          this.beginRowDrag(item.id);
        })
      }, (item: DictRuleItemUi) => `${item.id}_${item.isEnabled ? 1 : 0}_${this.uiState.selectedIds.includes(item.id) ? 1 : 0}`)
    }
    .width('100%')
    .layoutWeight(1)
    .padding({ left: 16, right: 16, top: 8, bottom: 120 })
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
    .editMode(true)
    .onItemDragStart((_event: ItemDragInfo, itemIndex: number) => {
      if (itemIndex < 0 || itemIndex >= this.uiState.items.length) {
        return undefined;
      }
      if (this.searchActive() || this.selectionMode()) {
        return undefined;
      }
      this.beginRowDrag(this.uiState.items[itemIndex].id);
      return this.dragFollowPreview(this.uiState.items[itemIndex]);
    })
    .onItemDrop((_event: ItemDragInfo, _itemIndex: number, insertIndex: number, isSuccess: boolean) => {
      if (isSuccess) {
        this.commitRowDrop(insertIndex);
      } else {
        this.endRowDrag();
      }
    })
  }

  build() {
    Column() {
      Row() {
        Stack({ alignContent: Alignment.Center }) {
          Row().width(32).height(32).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary)).borderRadius(16)
          Image($r('app.media.reader_back')).width(20).height(20).fillColor(this.themeColorTextSecondary)
        }.width(40).height(40).onClick(() => this.onBack())
        // 上游取 DynamicTopAppBar.kt:89 back
        .accessibilityText(Strings.get('back'))
        Blank().layoutWeight(1)
        Stack({ alignContent: Alignment.Center }) {
          Row().width(32).height(32).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary)).borderRadius(16)
          AppGlyph({ name: 'search', glyphSize: 20, tint: this.themeColorTextSecondary })
        }.width(40).height(40)
          .onClick(() => {
            // 上游 `onSearchToggle = SetSearchMode`：搜索开关由容器持有，页面不另存一份状态。
            this.dispatch(dictRuleIntentSetSearchMode(!this.searchActive()));
          })
          // 上游取 DynamicTopAppBar.kt:102 search
          .accessibilityText(Strings.get('search'))
        Stack({ alignContent: Alignment.Center }) {
          Row().width(32).height(32).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary)).borderRadius(16)
          AppGlyph({ name: 'more', glyphSize: 20, tint: this.themeColorTextSecondary })
        }.width(40).height(40)
          .onClick(() => { this.importMenuVisible = !this.importMenuVisible; })
          // 上游取 DynamicTopAppBar.kt:113 more_menu
          .accessibilityText(Strings.get('more_menu'))
          .bindPopup(this.importMenuVisible, {
            builder: this.ImportMenu,
            placement: Placement.BottomRight,
            popupColor: '#00000000',
            enableArrow: false,
            autoCancel: true,
            width: PROFILE_MENU_WIDTH,
            onStateChange: (event: PopupStateChangeParam) => { this.importMenuVisible = event.isVisible; }
          })
      }.width('100%').height(40).padding({ left: 11, right: 12 }).margin({ top: this.appTopInset - 8 })

      Text(this.selectionMode() ? `已选择 ${this.uiState.selectedIds.length} 项` : Strings.get('dict_rule'))
        .fontSize(PROFILE_PAGE_TITLE_SIZE).fontWeight(FontWeight.Regular).fontColor(this.themeColorTextPrimary)
        .width('100%').padding({ left: 12, right: 18, top: 12 })

      if (this.searchActive()) {
        Row() {
          AppGlyph({ name: 'search', glyphSize: 16, tint: '#C5C7D0' }).margin({ right: 8 })
          TextInput({ placeholder: Strings.get('search_dict_rule'), text: this.uiState.searchKey })
            .fontSize(TITLE_SMALL).fontColor(this.themeColorTextSecondary).placeholderColor(this.themeColorTextTertiary)
            .backgroundColor(Color.Transparent).layoutWeight(1)
            .id('my_dictionary_rule_search')
            .onAppear(() => focusControl.requestFocus('my_dictionary_rule_search'))
            .onChange((value: string) => this.dispatch(dictRuleIntentUpdateSearchQuery(value)))
        }.width('calc(100% - 32vp)').height(48).padding({ left: 14, right: 14 })
          .margin({ left: 16, right: 16, top: 8, bottom: 4 }).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary)).borderRadius(24)
      }

      if (this.selectionMode()) {
        Row() {
          Text(`已选择 ${this.uiState.selectedIds.length} 项`)
            .fontSize(TITLE_SMALL).fontColor(this.themeColorTextSecondary).layoutWeight(1)
            .onClick(() => this.dispatch(dictRuleIntentClearSelection()))
          Text(Strings.get('select_all')).fontSize(TITLE_SMALL).fontColor(this.themeColorAccent).padding({ left: 10, right: 10 })
            .onClick(() => this.dispatch(dictRuleIntentSelectAll()))
          Text('反选').fontSize(TITLE_SMALL).fontColor(this.themeColorAccent).padding({ left: 0, right: 10 })
            .onClick(() => this.dispatch(dictRuleIntentInvertSelection()))
        }.width('100%').padding({ left: 18, right: 18, top: 8, bottom: 4 })
        Row() {
          // 上游 `ActionItem(enable)` / `ActionItem(disable_selection)`（`DictRuleScreen.kt:296-300`）。
          Text('启用').fontSize(TITLE_SMALL)
            .fontColor(this.uiState.selectedIds.length > 0 ? this.themeColorAccent : '#5C5E68')
            .onClick(() => this.dispatch(dictRuleIntentEnableSelection()))
          Text(Strings.get('disable_selection')).fontSize(TITLE_SMALL).margin({ left: 18 })
            .fontColor(this.uiState.selectedIds.length > 0 ? this.themeColorAccent : '#5C5E68')
            .onClick(() => this.dispatch(dictRuleIntentDisableSelection()))
          Text('导出').fontSize(TITLE_SMALL).margin({ left: 18 })
            .fontColor(this.uiState.selectedIds.length > 0 ? this.themeColorAccent : '#5C5E68')
            // 上游 `export` 动作只是 `showExportSheet = true`，具体走「系统文件夹选择器」还是
            // 「上传 URL」在面板里再选。
            .onClick(() => { this.sheetMode = 'export'; })
          Blank().layoutWeight(1)
          Text('删除').fontSize(TITLE_SMALL)
            .fontColor(this.uiState.selectedIds.length > 0 ? '#D99AA5' : '#5C5E68')
            .onClick(() => this.requestDelete(this.selectedNames()))
        }.width('100%').padding({ left: 18, right: 18, top: 2, bottom: 10 })
      }

      if (this.uiState.items.length === 0) {
        Column() {
          Text('(；′⌒`)').fontSize(HEADLINE_LARGE).fontColor(this.themeColorTextPrimary)
          Text(this.uiState.searchKey.length > 0 ? '没有匹配的规则' : '暂无字典规则')
            .fontSize(TITLE_SMALL).fontColor(this.themeColorTextSecondary).margin({ top: 8 })
        }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
      } else {
        this.ruleList()
      }

      // 上游 `RuleListScaffold` 默认 FAB：`visible = state.selectedIds.isEmpty()`，选择态隐藏。
      if (!this.selectionMode()) {
        Row() {
          Stack({ alignContent: Alignment.Center }) {
            AppGlyph({ name: 'add', glyphSize: 22, tint: this.themeColorAccent })
          }.width(50).height(50).backgroundColor('#454F70').borderRadius(14)
            .onClick(() => this.openCreator())
            // 上游取 RuleListScaffold.kt 默认 FAB add
            .accessibilityText(Strings.get('add'))
        }.width('100%').justifyContent(FlexAlign.End).padding({ right: 16, top: 8, bottom: 16 })
      }

      // ArkUI 一个组件只能绑定一个半模态：同一组件上后挂的 bindSheet 会覆盖前一个、两个都弹不出来
      // （`SourceLoginSheet.ets` 的 build() 注释里有上机实测记录）。所以四个弹层各挂一个 1×1 兄弟节点。
      Stack() {
      }
      .width(1).height(1)
      .bindSheet(this.showRuleEditor, this.ruleEditorSheet(), {
        height: SheetSize.LARGE,
        dragBar: true,
        showClose: false,
        backgroundColor: this.themeColorSurfaceTertiary,
        onDisappear: () => { this.showRuleEditor = false; this.showPasteAuthorization = false; }
      })
      Stack() {
      }
      .width(1).height(1)
      .bindSheet(this.pendingDeleteNames.length > 0, this.DeleteConfirmSheet(), {
        // 删除确认只有几行文字，用内容自适应高度，避免半屏空白。
        height: SheetSize.FIT_CONTENT,
        dragBar: true,
        showClose: false,
        backgroundColor: this.themeColorSurfaceTertiary,
        onDisappear: () => this.cancelDelete()
      })
      Stack() {
      }
      .width(1).height(1)
      .bindSheet(this.importState.kind === IMPORT_STATE_SUCCESS, this.BatchImportSheet(), {
        height: 620,
        dragBar: true,
        showClose: false,
        backgroundColor: this.themeColorSurfaceTertiary,
        onDisappear: () => {
          this.importEditingIndex = -1;
          this.dispatch(dictRuleIntentCancelImport());
        }
      })
      // 上游的 `showImportSheet` / `showExportSheet` / `showUrlInput` 三个开关（`DictRuleScreen.kt:100-103`）
      // 本地合成一个 `sheetMode`，因此只需要这一个半模态节点。
      Stack() {
      }
      .width(1).height(1)
      .bindSheet(this.sheetMode.length > 0, this.sheetContent(), {
        height: SheetSize.FIT_CONTENT,
        dragBar: true,
        showClose: false,
        backgroundColor: this.themeColorSurfaceTertiary,
        onDisappear: () => { this.sheetMode = ''; }
      })
    }.width('100%').height('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
  }
}

@Component
export struct HighlightTagRulesPage {
  // 容器化：页面不再自己持有规则数组，规则、选中集合、搜索键全部来自 ViewModel
  // （对齐上游 `HighlightTagRuleViewModel` 的 `uiState`）。导入态是独立通道，
  // 上游 `importState` 也是独立 StateFlow，不在 `ListUiState` 里。
  @State uiState: HighlightTagRuleUiState = emptyHighlightTagRuleUiState();
  @State importState: BaseImportUiState<HighlightTagRule> = importStateIdle<HighlightTagRule>();
  @State tagEditorMenuVisible: boolean = false;
  @State importMenuVisible: boolean = false;
  /**
   * 半模态来源选择面板的当前分支：'' 关闭 / 'import' 导入 / 'export' 导出 / 'urlInput' 网络导入。
   *
   * 上游是三个独立开关（`HighlightTagRuleScreen.kt:73-77` 的 `showImportSheet` /
   * `showExportSheet` / `showUrlInput`），本地合成一个字段是因为 ArkUI 一个组件只能绑一个
   * `bindSheet`，多个开关挂在同一节点上会互相覆盖。
   */
  @State sheetMode: string = '';
  /** 网络导入输入框的草稿（上游 `SourceInputDialog` 的 `text` 局部状态）。 */
  @State draftImportUrl: string = '';
  /**
   * 导入预览里正在编辑的那一项下标，-1 表示不在编辑态。
   *
   * 上游 `BatchImportDialog`（`ImportComponents.kt:160`）的 `editingIndex`：点某一行的「详情」
   * 进入逐字段编辑，标题变成该行标题、startAction 变成返回箭头、导入键隐藏。
   */
  @State importEditingIndex: number = -1;
  /** 编辑态草稿：上游 `BatchImportJsonField` 每个字段各自的局部状态，改一次回写一次。 */
  @State draftImportId: string = '';
  @State draftImportTitle: string = '';
  @State draftImportPattern: string = '';
  @State draftImportEnabled: boolean = true;
  @State draftImportOrder: string = '';
  /** 上一批导入项的 version：变了说明换了一批，逐字段编辑态要退出。 */
  private lastImportVersion: number = -1;
  // 上游 `HighlightTagRuleScreen.kt:288-293` 的顶栏下拉只有「导入」一项，排序走长按拖拽，
  // 没有独立的排序开关，所以本地不设 sortMode。
  // 行内「更多」菜单必须按行记录。用单个布尔值会让所有行共用一个开关，
  // 点一行就把每一行的菜单都弹出来（同 TxtTocRulesPage 的上机实测结论）。
  @State rowMenuKey: string = '';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('appTopInset') appTopInset: number = 0;
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#E3E5F5';
  // 导入预览右侧状态字四色：上游 `ImportItemRow` 用 primary / secondary / error / outline
  // （`ImportComponents.kt:368-373`）。
  @StorageProp('themeColorPrimary') themeColorPrimary: string = '#3F5BD9';
  @StorageProp('themeColorSecondary') themeColorSecondary: string = '#586249';
  @StorageProp('themeColorError') themeColorError: string = '#B3261E';
  @StorageProp('themeColorOutline') themeColorOutline: string = '#858792';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  onBack: () => void = () => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};

  // ---- 编辑面板草稿：只在弹层里活着，点保存才交给容器（对齐上游 `HighlightTagRuleEditSheet` 的 remember 草稿） ----
  @State showRuleEditor: boolean = false;
  /** 是否处于编辑态（上游 `isNew = rule == null || rule.id == 0L`）。 */
  @State editingExisting: boolean = false;
  @State editingRuleId: number = 0;
  @State draftTitle: string = '';
  @State draftPattern: string = '';
  @State draftEnabled: boolean = true;
  @State showPasteAuthorization: boolean = false;
  /** 待确认删除的规则；确认前不动数据。 */
  @State pendingDeleteIds: number[] = [];

  private model: HighlightTagRuleViewModel | undefined = undefined;
  private listScroller: Scroller = new Scroller();
  private dragRowKey: string = '';
  /** 编辑面板打开时那条规则的 order：上游 `initial.copy(title/pattern/enabled)` 只换三个字段，order 原样带走。 */
  private editingOrder: number = 0;
  /** 导入态居中对话框（上游 `BatchImportDialog` 的 Loading / Error 两个分支）。 */
  private importDialogId: number = -1;
  private importDialogBuilder: CustomBuilder | undefined = undefined;

  aboutToAppear(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const model: HighlightTagRuleViewModel = new HighlightTagRuleViewModel();
    this.model = model;
    model.bindStateSink((state: HighlightTagRuleUiState): void => {
      this.uiState = state;
    });
    model.bindEffectSink((effect: HighlightTagRuleEffect): void => {
      this.handleEffect(effect);
    });
    // 导入态走独立通道（上游 `importState` 也是独立 StateFlow，不在 `ListUiState` 里）。
    model.bindImportSink((state: BaseImportUiState<HighlightTagRule>): void => {
      // 换了一批导入项（version 变了）就退出逐字段编辑态，避免下标指向上一批数据。
      if (state.version !== this.lastImportVersion) {
        this.lastImportVersion = state.version;
        this.importEditingIndex = -1;
      }
      this.importState = state;
      this.syncImportDialog();
    });
    model.initialize(context);
  }

  aboutToDisappear(): void {
    this.closeImportDialog();
    if (this.model !== undefined) {
      this.model.dispose();
      this.model = undefined;
    }
  }

  private dispatch(intent: HighlightTagRuleIntent): void {
    if (this.model !== undefined) {
      this.model.onIntent(intent);
    }
  }

  /**
   * 上游 `HighlightTagRuleScreen.kt:104-118`：`ShowMessage` 走 snackbar；带 `actionLabel`+`url`
   * 时 snackbar 右侧多一个动作（上传成功 = 「复制链接」，点了把 url 写进剪贴板）。
   * 本地没有 snackbar，用带副按钮的对话框等价呈现。
   */
  private handleEffect(effect: HighlightTagRuleEffect): void {
    if (effect.kind !== 'ShowMessage') {
      return;
    }
    if (effect.actionLabel.length > 0 && effect.url.length > 0) {
      const actionLabel: string = effect.actionLabel;
      const url: string = effect.url;
      this.getUIContext().showAlertDialog({
        title: effect.message,
        message: url,
        autoCancel: true,
        primaryButton: {
          value: '关闭',
          action: (): void => {
          }
        },
        secondaryButton: {
          value: actionLabel,
          action: (): void => {
            void this.copyToClipboard(url);
          }
        }
      });
      return;
    }
    this.onUnavailableAction(effect.message);
  }

  /** 上传成功后的「复制链接」：与书单导出同一套写法（`BookshelfPage.copyUploadUrl`）。 */
  private async copyToClipboard(text: string): Promise<void> {
    try {
      const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
      await pasteboard.getSystemPasteboard().setData(data);
      this.onUnavailableAction('链接已复制');
    } catch (error) {
      AppLog.put(`复制链接失败：${(error as Error).message}`);
      this.onUnavailableAction('复制失败');
    }
  }

  // ---- 状态派生 ----

  private searchActive(): boolean {
    return this.uiState.interaction.isSearchMode;
  }

  private selectionMode(): boolean {
    return this.uiState.selectedIds.size > 0;
  }

  private selectedIdStrings(): string[] {
    const result: string[] = [];
    this.uiState.selectedIds.forEach((id: number) => {
      result.push(`${id}`);
    });
    return result;
  }

  private selectedIdNumbers(): number[] {
    const result: number[] = [];
    this.uiState.selectedIds.forEach((id: number) => {
      result.push(id);
    });
    return result;
  }

  /** 列表行：与上游 `HighlightTagRuleItemUi` 一一对应，标题取 displayName、副标题取匹配规则。 */
  private listEntries(): RuleListEntry[] {
    return this.uiState.items.map((item: HighlightTagRuleItemUi): RuleListEntry => {
      return { id: `${item.id}`, title: item.displayName, detail: item.pattern, enabled: item.isEnabled };
    });
  }

  private ruleOfId(id: string): HighlightTagRule | undefined {
    const numericId: number = Number(id);
    if (!Number.isInteger(numericId)) {
      return undefined;
    }
    for (let i = 0; i < this.uiState.items.length; i++) {
      if (this.uiState.items[i].id === numericId) {
        return this.uiState.items[i].rule;
      }
    }
    return undefined;
  }

  private indexOfId(id: string): number {
    for (let i = 0; i < this.uiState.items.length; i++) {
      if (`${this.uiState.items[i].id}` === id) {
        return i;
      }
    }
    return -1;
  }

  @Builder
  private ImportMenu() {
    UiMenuPanel({
      items: this.tagImportItems(),
      panelWidth: PROFILE_MENU_WIDTH,
      onSelect: (key: string) => { this.importMenuVisible = false; this.onTagImportSelect(key); }
    })
  }

  /**
   * 顶栏「更多」菜单。
   *
   * 上游 `HighlightTagRuleScreen.kt:288-293` 只给 `dropDownMenuContent` 传了一项
   * `import_str`（导入），没有排序/选择模式/导出等条目——排序走长按拖拽、
   * 导出在选择操作条里。所以这里只留「导入」一项。
   */
  private tagImportItems(): UiMenuItem[] {
    return [
      { key: 'import', title: '导入' }
    ];
  }

  private onTagImportSelect(key: string): void {
    if (key === 'import') {
      // 上游 `showImportSheet = true`：先弹来源选择（文件 / 网络），不是直接开文件选择器。
      this.sheetMode = 'import';
    }
  }

  // ---- 导入导出：页面只负责选文件，内容解析与落盘在容器 ----

  /** 上游 `FilePickerSheet` 的 `onSelectSysFile`：选一个 json/txt 交给 `ImportSource`。 */
  private async pickImportFile(): Promise<void> {
    try {
      const options: picker.DocumentSelectOptions = new picker.DocumentSelectOptions();
      options.fileSuffixFilters = ['标签规则|.json', '文本规则|.txt'];
      options.maxSelectNumber = 1;
      const context = this.getUIContext().getHostContext();
      if (context === undefined) {
        return;
      }
      const uris: string[] = await new picker.DocumentViewPicker(context).select(options);
      if (uris.length === 0) {
        return;
      }
      const file = fileIo.openSync(uris[0], fileIo.OpenMode.READ_ONLY);
      try {
        const stat = fileIo.statSync(file.fd);
        const buffer = new ArrayBuffer(stat.size);
        fileIo.readSync(file.fd, buffer);
        const text = new util.TextDecoder('utf-8').decodeToString(new Uint8Array(buffer));
        // 上游 `importSource` 对文件内容同样走 `resolveSource`（内容还是 URL 就再拉一次），
        // 所以这里与网络导入共用同一个入口。
        await this.importFromText(text);
      } finally {
        fileIo.closeSync(file);
      }
    } catch (error) {
      this.onUnavailableAction('读取规则文件失败');
    }
  }

  private async pickExportFile(): Promise<void> {
    try {
      const options: picker.DocumentSaveOptions = new picker.DocumentSaveOptions();
      options.newFileNames = [`highlightTagRule-${Date.now()}.json`];
      options.fileSuffixChoices = ['JSON 规则|.json'];
      const context = this.getUIContext().getHostContext();
      if (context === undefined) {
        return;
      }
      const uris: string[] = await new picker.DocumentViewPicker(context).save(options);
      if (uris.length === 0) {
        return;
      }
      this.dispatch(highlightTagRuleIntentExportSelection(uris[0]));
    } catch (error) {
      this.onUnavailableAction('选择保存位置失败');
    }
  }

  /**
   * 网络导入：把地址或直接粘贴的 JSON 解析成文本再交给容器。
   *
   * 上游这段在 `BaseRuleViewModel.resolveSource`（`BaseRuleViewModel.kt:268-283`）里，
   * 本地容器只接收已解析文本，所以页面先解析——与订阅源页 `importFromText` 同一套
   * （`ImportTextSource.resolveText`：JSON 原样 / URL 下载 / URI 读文件）。
   */
  private async importFromText(raw: string): Promise<void> {
    try {
      const resolved: string = await ImportTextSource.resolveText(raw);
      this.dispatch(highlightTagRuleIntentImportSource(resolved));
    } catch (error) {
      this.onUnavailableAction(error instanceof Error ? error.message : String(error));
    }
  }

  // ---- 来源选择半模态：对齐上游 `FilePickerSheet` / `OptionSheet` ----

  /**
   * 上游 `HighlightTagRuleScreen.kt:167-176` 的导入 `FilePickerSheet`：
   * `onSelectSysFile`（系统文件选择器）+ `onManualInput`（输入URL）两项。
   */
  @Builder
  private importSourceSheet() {
    Column() {
      Row() {
        Text(Strings.get('import_highlight_tag_rule')).fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary)
      }.width('100%').padding({ left: 18, right: 18, top: 14, bottom: 12 })
      Row({ space: 12 }) {
        this.sourceOption('uploadFile', Strings.get('sys_file_picker'), (): void => {
          this.sheetMode = '';
          void this.pickImportFile();
        })
        this.sourceOption('profileNoteAdd', Strings.get('manual_input'), (): void => {
          this.sheetMode = 'urlInput';
          this.draftImportUrl = '';
        })
      }.width('100%').padding({ left: 18, right: 18 }).alignItems(VerticalAlign.Top)
      Column().height(24)
    }.width('100%')
  }

  /**
   * 上游 `HighlightTagRuleScreen.kt:151-160` 的导出 `FilePickerSheet`：
   * `onSelectSysDir`（系统文件夹选择器）+ `onUpload`（上传 URL）两项。
   */
  @Builder
  private exportSheet() {
    Column() {
      Row() {
        Text('导出').fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary)
      }.width('100%').padding({ left: 18, right: 18, top: 14, bottom: 12 })
      Row({ space: 12 }) {
        this.sourceOption('folderOpen', Strings.get('sys_folder_picker'), (): void => {
          this.sheetMode = '';
          void this.pickExportFile();
        })
        this.sourceOption('cloudUpload', Strings.get('upload_url'), (): void => {
          this.sheetMode = '';
          this.dispatch(highlightTagRuleIntentUploadSelection());
        })
      }.width('100%').padding({ left: 18, right: 18 }).alignItems(VerticalAlign.Top)
      Column().height(24)
    }.width('100%')
  }

  /** 上游 `OptionCard`（`OptionSheet.kt:54-87`）：图标 32 + 文案，100 高、圆角 12。 */
  @Builder
  private sourceOption(icon: AppGlyphName, label: string, action: () => void) {
    Column({ space: 8 }) {
      AppGlyph({ name: icon, glyphSize: 32, tint: this.themeColorAccent })
      Text(label).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary)
        .maxLines(1).textAlign(TextAlign.Center)
    }.layoutWeight(1).height(100).justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
      .backgroundColor(this.themeColorSurfacePrimary).borderRadius(12)
      .onClick(action)
  }

  /** 上游 `SourceInputDialog(title = import_on_line)`：一个输入框 + 取消/确认。 */
  @Builder
  private urlInputSheet() {
    Column() {
      Text('网络导入').fontSize(HEADLINE_SMALL).fontWeight(FontWeight.Medium)
        .fontColor(this.themeColorTextPrimary)
        .width('100%').padding({ left: 18, right: 18, top: 16, bottom: 10 })
      TextArea({ placeholder: Strings.get('input_url_or_json_hint'), text: this.draftImportUrl })
        .fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary)
        .placeholderColor(this.themeColorTextTertiary)
        .backgroundColor('#24252C').borderRadius(12).height(120).padding(12)
        .width('calc(100% - 36vp)').margin({ left: 18, right: 18 })
        .onChange((value: string) => { this.draftImportUrl = value; })
      Row() {
        Text('取消').fontSize(LABEL_LARGE).fontColor(this.themeColorTextTertiary)
          .layoutWeight(1).textAlign(TextAlign.Center).padding({ top: 14, bottom: 14 })
          .onClick(() => { this.sheetMode = ''; })
        Text('确认').fontSize(LABEL_LARGE).fontColor(this.themeColorAccent)
          .layoutWeight(1).textAlign(TextAlign.Center).padding({ top: 14, bottom: 14 })
          .onClick(() => {
            const text: string = this.draftImportUrl.trim();
            if (text.length === 0) {
              return;
            }
            this.sheetMode = '';
            void this.importFromText(text);
          })
      }.width('100%').padding({ left: 8, right: 8, top: 12, bottom: 12 })
    }.width('100%').alignItems(HorizontalAlign.Start).backgroundColor('#17181E')
  }

  /** 三个来源面板共用同一个 bindSheet，按 `sheetMode` 分发（ArkUI 一个节点只能绑一个半模态）。 */
  @Builder
  private sheetContent() {
    if (this.sheetMode === 'import') {
      this.importSourceSheet()
    } else if (this.sheetMode === 'export') {
      this.exportSheet()
    } else if (this.sheetMode === 'urlInput') {
      this.urlInputSheet()
    }
  }

  @Builder
  private TagEditorMenu() {
    UiMenuPanel({
      items: this.tagEditorMenuItems(),
      panelWidth: PROFILE_MENU_WIDTH,
      onSelect: (key: string) => { this.tagEditorMenuVisible = false; this.onTagEditorMenuSelect(key); }
    })
  }

  private tagEditorMenuItems(): UiMenuItem[] {
    return [
      { key: 'copy', title: '复制规则' },
      { key: 'paste', title: Strings.get('paste_rule') }
    ];
  }

  private onTagEditorMenuSelect(key: string): void {
    if (key === 'copy') {
      this.copyTagRule();
    } else if (key === 'paste') {
      this.showPasteAuthorization = true;
    }
  }

  /** 上游 `getCurrentRule() = initial.copy(title, pattern, enabled)`：id 与 order 从被编辑那条带走。 */
  private buildDraftRule(): HighlightTagRule {
    return {
      id: this.editingExisting ? this.editingRuleId : Date.now(),
      title: this.draftTitle,
      pattern: this.draftPattern,
      enabled: this.draftEnabled,
      order: this.editingOrder
    };
  }

  private copyTagRule(): void {
    // 上游 `onCopy(getCurrentRule())` → `CopyRule` → `GSON.toJson(rule)`，整条规则原样序列化。
    this.dispatch(highlightTagRuleIntentCopyRule(this.buildDraftRule()));
    this.onUnavailableAction(Strings.get('rule_copied_to_clipboard'));
  }

  /**
   * 上游 `onPaste = viewModel::pasteRule`：容器读剪贴板并解析，成功返回规则对象，
   * 这里只负责填进草稿；失败（空剪贴板 / 格式不对）由容器发 ShowMessage。
   */
  private async pasteTagRule(result: PasteButtonOnClickResult): Promise<void> {
    this.showPasteAuthorization = false;
    if (result !== PasteButtonOnClickResult.SUCCESS) {
      this.onUnavailableAction('未获得读取剪贴板授权');
      return;
    }
    if (this.model === undefined) {
      return;
    }
    const pasted: HighlightTagRule | undefined = await this.model.pasteRule();
    if (pasted === undefined) {
      return;
    }
    this.draftTitle = pasted.title;
    this.draftPattern = pasted.pattern;
    this.draftEnabled = pasted.enabled;
    this.onUnavailableAction('规则已从剪贴板填入');
  }

  private openTagRuleEditor(): void {
    this.editingExisting = false;
    this.editingRuleId = 0;
    this.editingOrder = 0;
    this.draftTitle = '';
    this.draftPattern = '';
    this.draftEnabled = true;
    this.showPasteAuthorization = false;
    this.showRuleEditor = true;
  }

  /** 上游 `onClickEdit = { editingRule = item.rule; showEditSheet = true }`：草稿取原值。 */
  private openEditor(id: string): void {
    const rule: HighlightTagRule | undefined = this.ruleOfId(id);
    if (rule === undefined) {
      return;
    }
    this.editingExisting = true;
    this.editingRuleId = rule.id;
    this.editingOrder = rule.order;
    this.draftTitle = rule.title;
    this.draftPattern = rule.pattern;
    this.draftEnabled = rule.enabled;
    this.showPasteAuthorization = false;
    this.showRuleEditor = true;
  }

  /** 上游 `onSave = { onIntent(SaveRule(updatedRule, isNew = editingRule == null)); showEditSheet = false }`。 */
  private saveDraftRule(): void {
    this.dispatch(highlightTagRuleIntentSaveRule(this.buildDraftRule(), !this.editingExisting));
    this.showRuleEditor = false;
  }

  // ---- 删除确认：上游 `RuleListScaffold` 的 AppAlertDialog(delete / sure_del / ok / cancel) ----

  private requestDelete(ids: number[]): void {
    if (ids.length === 0) {
      return;
    }
    this.pendingDeleteIds = ids;
  }

  private confirmDelete(): void {
    const ids: number[] = this.pendingDeleteIds;
    this.pendingDeleteIds = [];
    if (ids.length === 1) {
      const rule: HighlightTagRule | undefined = this.ruleOfId(`${ids[0]}`);
      if (rule !== undefined) {
        this.dispatch(highlightTagRuleIntentDeleteRule(rule));
      }
      return;
    }
    this.dispatch(highlightTagRuleIntentSetSelection(ids));
    this.dispatch(highlightTagRuleIntentDeleteSelection());
  }

  private cancelDelete(): void {
    this.pendingDeleteIds = [];
  }

  @Builder
  private DeleteConfirmSheet() {
    Column() {
      Text('删除').fontSize(HEADLINE_SMALL).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
        .width('100%').padding({ left: 18, right: 18, top: 16, bottom: 10 })
      Text(this.pendingDeleteIds.length > 1
        ? `确定删除选中的 ${this.pendingDeleteIds.length} 条标签规则？`
        : Strings.get('sure_del'))
        .fontSize(TITLE_SMALL).fontColor(this.themeColorTextTertiary)
        .width('100%').padding({ left: 18, right: 18, bottom: 20 })
      Row() {
        Text('取消').fontSize(LABEL_LARGE).fontColor(this.themeColorTextTertiary).layoutWeight(1).textAlign(TextAlign.Center)
          .padding({ top: 14, bottom: 14 })
          .onClick(() => this.cancelDelete())
        Text('确认').fontSize(LABEL_LARGE).fontColor(this.themeColorAccent).layoutWeight(1).textAlign(TextAlign.Center)
          .padding({ top: 14, bottom: 14 })
          .onClick(() => this.confirmDelete())
      }.width('100%').padding({ left: 8, right: 8, bottom: 12 })
    }.width('100%').alignItems(HorizontalAlign.Start).backgroundColor('#17181E')
  }

  // ---- 导入预览：对齐上游 BatchImportDialog 的 Loading / Error / Success 三态 ----

  private importSelectedCount(): number {
    let count: number = 0;
    for (let i = 0; i < this.importState.items.length; i++) {
      if (this.importState.items[i].isSelected) {
        count += 1;
      }
    }
    return count;
  }

  private importAllSelected(): boolean {
    return this.importState.items.length > 0 && this.importSelectedCount() === this.importState.items.length;
  }

  /**
   * 导入态的居中对话框。
   *
   * 上游 `BatchImportDialog`（`ImportComponents.kt:111`）有三个分支：`Loading` 走
   * `AppAlertDialog(title = loading)` + 进度圈，`Error` 走 `AppAlertDialog(title = error)`
   * + `AppText(error.msg)`，`Success` 才切到半模态列表。本地列表那支用 bindSheet 承载，
   * 前两支没有对应的半模态形态，改用 `openCustomDialog` 承载 `AppAlertDialog`。
   */
  private syncImportDialog(): void {
    const kind: string = this.importState.kind;
    const needDialog: boolean = kind === IMPORT_STATE_LOADING || kind === IMPORT_STATE_ERROR;
    if (!needDialog) {
      this.closeImportDialog();
      return;
    }
    if (this.importDialogId >= 0) {
      // 已经在显示：内容跟着 importState 走，不用重开。
      return;
    }
    this.importDialogBuilder = (): void => { this.ImportStateDialog(); };
    this.getUIContext().getPromptAction().openCustomDialog({
      builder: this.importDialogBuilder,
      autoCancel: false,
      alignment: DialogAlignment.Center
    }).then((dialogId: number) => {
      this.importDialogId = dialogId;
    }).catch((error: Error) => {
      console.warn('打开导入状态对话框失败:', error);
    });
  }

  private closeImportDialog(): void {
    if (this.importDialogId >= 0) {
      // 同 ProfileSubPages 里其它 closeCustomDialog 调用点：对话框已被系统回收时会抛
      // 100001，关一个不存在的对话框对用户没有可感知后果，吞掉即可。
      try {
        this.getUIContext().getPromptAction().closeCustomDialog(this.importDialogId);
      } catch (error) {
        console.warn('关闭导入状态对话框失败:', error);
      }
      this.importDialogId = -1;
    }
  }

  @Builder
  private ImportStateDialog() {
    AppAlertDialog({
      title: this.importState.kind === IMPORT_STATE_ERROR ? '错误' : '加载中…',
      text: this.importState.kind === IMPORT_STATE_ERROR ? this.importState.msg : '',
      confirmText: '确认',
      showDismiss: false,
      onConfirm: () => {
        this.closeImportDialog();
        this.dispatch(highlightTagRuleIntentCancelImport());
      }
    })
  }

  @Builder
  private BatchImportSheet() {
    Column() {
      Row() {
        // 上游 `sheetTitle`：编辑态显示被编辑项的标题，否则「已选 n / m」，再否则导入标题。
        Text(this.importEditingIndex >= 0
          ? this.importItemTitle(this.importEditingIndex)
          : (this.importSelectedCount() > 0
            ? `已选 ${this.importSelectedCount()} / ${this.importState.items.length}` : Strings.get('import_highlight_tag_rule')))
          .fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary).layoutWeight(1)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        if (this.importEditingIndex >= 0) {
          // 上游 startAction 在编辑态换成返回箭头（`ImportComponents.kt:184-191`）。
          Stack() {
            Image($r('app.media.reader_back')).width(20).height(20)
          }
          .width(40).height(40)
          .onClick(() => { this.importEditingIndex = -1; })
          .accessibilityText(Strings.get('back'))
        } else if (this.importSelectedCount() > 0) {
          // 上游 endAction 仅在非编辑态且选中数 > 0 时出现（`:206-219`）。
          AppGlyph({ name: 'profileCheck', glyphSize: 20, tint: this.themeColorAccent })
            .onClick(() => { this.dispatch(highlightTagRuleIntentSaveImportedRules()); })
            .accessibilityText(Strings.get('import_str'))
        }
      }.width('100%').padding({ left: 18, right: 16, top: 8, bottom: 12 })
      if (this.importEditingIndex < 0) {
        Row() {
          Text(this.importAllSelected() ? '全不选' : Strings.get('select_all'))
            .fontSize(TITLE_SMALL).fontColor(this.themeColorAccent).layoutWeight(1)
            .onClick(() => this.dispatch(highlightTagRuleIntentToggleImportAll(!this.importAllSelected())))
          Text('取消').fontSize(TITLE_SMALL).fontColor(this.themeColorTextTertiary)
            .onClick(() => this.dispatch(highlightTagRuleIntentCancelImport()))
        }.width('100%').padding({ left: 18, right: 18, bottom: 8 })
        List({ space: 8 }) {
          ForEach(this.importState.items, (wrapper: ImportItemWrapper<HighlightTagRule>, index: number) => {
            ListItem() {
              Row() {
                AppGlyph({ name: wrapper.isSelected ? 'profileCheck' : 'profileClose', glyphSize: 20,
                  tint: wrapper.isSelected ? this.themeColorAccent : this.themeColorTextTertiary }).margin({ right: 12 })
                Column() {
                  // 上游 `itemTitle = { rule.title.ifBlank { rule.pattern } }`。
                  Text(wrapper.data.title.trim().length > 0 ? wrapper.data.title : wrapper.data.pattern)
                    .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary).maxLines(1)
                  if (wrapper.data.pattern.length > 0) {
                    Text(wrapper.data.pattern).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
                      .margin({ top: 4 }).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                  }
                }.alignItems(HorizontalAlign.Start).layoutWeight(1).constraintSize({ minWidth: 0 })
                // 上游 `ImportItemRow` 的右侧状态字，四态四色（`ImportComponents.kt:359-375`）。
                Text(this.importStatusLabel(wrapper.status))
                  .fontSize(LABEL_MEDIUM).fontColor(this.importStatusColor(wrapper.status))
                  .margin({ right: 4 })
                // 上游右侧「详情」按钮（`SmallPlainButton(Icons.Default.Info, R.string.details)`）。
                Stack() {
                  AppGlyph({ name: 'info', glyphSize: 18, tint: this.themeColorTextTertiary })
                }
                .width(32).height(32)
                .onClick(() => { this.openImportEditor(index); })
                .accessibilityText(Strings.get('details'))
              }.width('100%').padding(14).backgroundColor(this.themeColorSurfaceTertiary).borderRadius(14)
                .onClick(() => this.dispatch(highlightTagRuleIntentToggleImportSelection(index)))
            }
          }, (wrapper: ImportItemWrapper<HighlightTagRule>, index: number) =>
            `hl_import_${index}_${wrapper.isSelected ? 1 : 0}_${wrapper.status}_${this.importState.version}`)
        }.width('100%').layoutWeight(1).scrollBar(BarState.Off)
        .padding({ left: 16, right: 16, bottom: 16 })
      } else {
        // 上游 `BatchImportJsonEditContent`：逐 JSON 字段渲染，布尔走开关、其余走输入框，
        // 每次改动立刻回写（`onUpdateItem`）。
        Scroll() {
          Column({ space: 8 }) {
            Text('ID').fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary).margin({ left: 4 })
            TextInput({ text: this.draftImportId })
              .height(48).backgroundColor('#24252C').borderRadius(8).padding({ left: 14, right: 14 })
              .type(InputType.Number)
              .onChange((value: string) => { this.draftImportId = value; this.applyImportEdit(); })
            Text('标题').fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary).margin({ left: 4 })
            TextInput({ text: this.draftImportTitle })
              .height(48).backgroundColor('#24252C').borderRadius(8).padding({ left: 14, right: 14 })
              .onChange((value: string) => { this.draftImportTitle = value; this.applyImportEdit(); })
            Text('匹配规则').fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary).margin({ left: 4 })
            TextArea({ text: this.draftImportPattern })
              .height(120).backgroundColor('#24252C').borderRadius(8).padding({ left: 14, right: 14, top: 12 })
              .onChange((value: string) => { this.draftImportPattern = value; this.applyImportEdit(); })
            Text('顺序').fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary).margin({ left: 4 })
            TextInput({ text: this.draftImportOrder })
              .height(48).backgroundColor('#24252C').borderRadius(8).padding({ left: 14, right: 14 })
              .type(InputType.Number)
              .onChange((value: string) => { this.draftImportOrder = value; this.applyImportEdit(); })
            Row() {
              Text('已启用').fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary).layoutWeight(1)
              UiSwitchControl({
                checked: this.draftImportEnabled,
                onChange: (enabled: boolean) => { this.draftImportEnabled = enabled; this.applyImportEdit(); }
              })
            }.width('100%').padding({ top: 4, bottom: 4 })
          }.padding({ left: 16, right: 16, bottom: 16 })
        }.layoutWeight(1).edgeEffect(EdgeEffect.None).scrollBar(BarState.Off)
      }
    }.width('100%').height('100%')
  }

  /** 导入项标题：上游 `itemTitle = { it.title.ifBlank { it.pattern } }`。 */
  private importItemTitle(index: number): string {
    if (index < 0 || index >= this.importState.items.length) {
      return Strings.get('import_highlight_tag_rule');
    }
    const rule: HighlightTagRule = this.importState.items[index].data;
    return rule.title.trim().length > 0 ? rule.title : rule.pattern;
  }

  /** 上游 `ImportStatus` 四态文案（`ImportComponents.kt:361-367`）。 */
  private importStatusLabel(status: ImportStatus): string {
    if (status === ImportStatus.New) {
      return Strings.get('import_status_new');
    }
    if (status === ImportStatus.Update) {
      return '更新';
    }
    if (status === ImportStatus.Existing) {
      return Strings.get('import_status_existing');
    }
    return '错误';
  }

  /** 上游四态四色：新增 primary / 更新 secondary / 错误 error / 其余 outline（`:368-373`）。 */
  private importStatusColor(status: ImportStatus): string {
    if (status === ImportStatus.New) {
      return this.themeColorPrimary;
    }
    if (status === ImportStatus.Update) {
      return this.themeColorSecondary;
    }
    if (status === ImportStatus.Error) {
      return this.themeColorError;
    }
    return this.themeColorOutline;
  }

  /** 进入某一项的逐字段编辑，把当前值装进草稿。 */
  private openImportEditor(index: number): void {
    if (index < 0 || index >= this.importState.items.length) {
      return;
    }
    const rule: HighlightTagRule = this.importState.items[index].data;
    this.draftImportId = `${rule.id}`;
    this.draftImportTitle = rule.title;
    this.draftImportPattern = rule.pattern;
    this.draftImportEnabled = rule.enabled;
    this.draftImportOrder = `${rule.order}`;
    this.importEditingIndex = index;
  }

  /**
   * 把草稿回写成一条新规则并发 `UpdateImportItem`。
   *
   * 上游 `BatchImportJsonField` 每改一个字段就 `onValueChange` → `toImportDataLike` → `onUpdateItem`，
   * 数字字段解析失败时保留原值（`ImportComponents.kt:419-427` 的 `toLongOrNull`）。
   */
  private applyImportEdit(): void {
    if (this.importEditingIndex < 0 || this.importEditingIndex >= this.importState.items.length) {
      return;
    }
    const original: HighlightTagRule = this.importState.items[this.importEditingIndex].data;
    const parsedId: number = Number.parseInt(this.draftImportId, 10);
    const parsedOrder: number = Number.parseInt(this.draftImportOrder, 10);
    const updated: HighlightTagRule = {
      id: Number.isNaN(parsedId) ? original.id : parsedId,
      title: this.draftImportTitle,
      pattern: this.draftImportPattern,
      enabled: this.draftImportEnabled,
      order: Number.isNaN(parsedOrder) ? original.order : parsedOrder
    };
    this.dispatch(highlightTagRuleIntentUpdateImportItem(this.importEditingIndex, updated));
  }

  // ---- 列表行：对齐上游 `ReorderableSelectionItem` + 可拖拽排序 ----

  @Builder
  private ruleRow(entry: RuleListEntry) {
    Row() {
      if (this.selectionMode()) {
        AppGlyph({ name: this.selectedIdStrings().includes(entry.id) ? 'profileCheck' : 'profileClose',
          glyphSize: 20, tint: this.selectedIdStrings().includes(entry.id) ? this.themeColorAccent : this.themeColorTextTertiary })
          .margin({ right: 12 })
      }
      Column() {
        Text(entry.title).fontSize(BODY_MEDIUM)
          .fontColor(entry.enabled ? this.themeColorTextPrimary : this.themeColorTextTertiary).maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(entry.detail).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary).margin({ top: 4 }).maxLines(2)
      }.alignItems(HorizontalAlign.Start).layoutWeight(1).constraintSize({ minWidth: 0 })
      if (!this.selectionMode()) {
        // 开关、编辑、删除与更多图标并排；key 里带上 enabled，避免 ArkUI 复用节点导致开关不刷新。
        UiSwitchControl({
          checked: entry.enabled,
          onChange: (enabled: boolean) => {
            const rule: HighlightTagRule | undefined = this.ruleOfId(entry.id);
            if (rule !== undefined) {
              this.dispatch(highlightTagRuleIntentSetRuleEnabled(rule, enabled));
            }
          }
        })
        AppGlyph({ name: 'edit', glyphSize: 18, tint: this.themeColorAccent }).margin({ left: 8 })
          .onClick(() => this.openEditor(entry.id))
          // 上游 `TxtRuleScreen.kt:442` / `HighlightTagRuleScreen.kt:345`：`a11y_edit_named`（编辑 %1$s）。
          .accessibilityText(Strings.format('a11y_edit_named', [entry.title]))
        // 上游 `trailingAction = SmallPlainButton(Delete)`：行内直接删除键。
        AppGlyph({ name: 'delete', glyphSize: 18, tint: this.themeColorTextTertiary }).margin({ left: 8 })
          .onClick(() => this.requestDelete([Number(entry.id)]))
          // 上游 `HighlightTagRuleScreen.kt:354`：`a11y_delete_named`（删除 %1$s）。
          .accessibilityText(Strings.format('a11y_delete_named', [entry.title]))
        Stack({ alignContent: Alignment.Center }) {
          AppGlyph({ name: 'more', glyphSize: 18, tint: this.themeColorTextTertiary })
        }.width(32).height(32).margin({ left: 4 })
          // 行内「更多」是本地新增形态（上游 `TxtRuleScreen.kt:443-452` 的 trailingAction 只有删除键），
          // 描述按本地语义取顶栏同款的 `R.string.more_menu`。
          .accessibilityText(Strings.get('more_menu'))
          .onClick(() => { this.rowMenuKey = this.rowMenuKey === entry.id ? '' : entry.id; })
.bindPopup(this.rowMenuKey === entry.id, {
  builder: () => { this.RowMenu(entry) },
  placement: Placement.BottomRight,
  popupColor: '#00000000',
  enableArrow: false,
  autoCancel: true,
  width: PROFILE_MENU_WIDTH,
  onStateChange: (event: PopupStateChangeParam) => {
    if (!event.isVisible && this.rowMenuKey === entry.id) {
      this.rowMenuKey = '';
    }
  }
})
      }
    }.width('100%').padding(16)
      .backgroundColor(this.selectedIdStrings().includes(entry.id) ? this.themeColorSecondaryContainer : this.themeColorSurfaceElevated)
      .borderRadius(12)
      .onClick(() => this.dispatch(highlightTagRuleIntentToggleSelection(Number(entry.id))))
  }

  @Builder
  private RowMenu(entry: RuleListEntry) {
    UiMenuPanel({
      items: this.ruleListMenuItems(),
      panelWidth: PROFILE_MENU_WIDTH,
      onSelect: (key: string) => { this.rowMenuKey = ''; this.onRuleListMenuSelect(entry, key); }
    })
  }

  private ruleListMenuItems(): UiMenuItem[] {
    return [
      { key: 'top', title: Strings.get('to_top') },
      { key: 'bottom', title: Strings.get('to_bottom') },
      { key: 'delete', title: '删除' }
    ];
  }

  private onRuleListMenuSelect(entry: RuleListEntry, key: string): void {
    if (key === 'top') {
      this.moveToEdge(entry.id, true);
    } else if (key === 'bottom') {
      this.moveToEdge(entry.id, false);
    } else if (key === 'delete') {
      this.requestDelete([Number(entry.id)]);
    }
  }

  private moveToEdge(id: string, toTop: boolean): void {
    const from: number = this.indexOfId(id);
    if (from < 0) {
      this.onUnavailableAction('该规则已不存在');
      return;
    }
    const to: number = toTop ? 0 : this.uiState.items.length - 1;
    if (from === to) {
      return;
    }
    this.dispatch(highlightTagRuleIntentMoveItem(from, to));
    this.dispatch(highlightTagRuleIntentSaveSortOrder());
  }

  @Builder
  private dragFollowPreview(entry: RuleListEntry) {
    Text(entry.title).fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary)
      .padding({ left: 14, right: 14, top: 10, bottom: 10 })
      .backgroundColor(this.themeColorSurfaceTertiary).borderRadius(14)
  }

  private beginRowDrag(id: string): void {
    this.dragRowKey = id;
  }

  private endRowDrag(): void {
    this.dragRowKey = '';
  }

  /** 拖拽落点：把源行搬到 insertIndex 处，再一次性落库（对齐上游 `MoveItem` + `SaveSortOrder`）。 */
  private commitRowDrop(insertIndex: number): void {
    const from: number = this.indexOfId(this.dragRowKey);
    this.endRowDrag();
    if (from < 0) {
      return;
    }
    let to: number = insertIndex;
    if (to > from) {
      to -= 1;
    }
    if (to < 0) {
      to = 0;
    }
    if (to >= this.uiState.items.length) {
      to = this.uiState.items.length - 1;
    }
    if (to === from) {
      return;
    }
    this.dispatch(highlightTagRuleIntentMoveItem(from, to));
    this.dispatch(highlightTagRuleIntentSaveSortOrder());
  }

  @Builder
  private ruleList() {
    List({ space: 8, scroller: this.listScroller }) {
      ForEach(this.listEntries(), (entry: RuleListEntry) => {
        ListItem() {
          this.ruleRow(entry)
        }
        .onDragStart(() => {
          if (this.searchActive() || this.selectionMode()) {
            return;
          }
          this.beginRowDrag(entry.id);
        })
      }, (entry: RuleListEntry) => `${entry.id}_${entry.enabled ? 1 : 0}_${this.selectedIdStrings().includes(entry.id) ? 1 : 0}`)
    }
    .width('100%')
    .layoutWeight(1)
    .padding({ left: 16, right: 16, top: 8, bottom: 120 })
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
    .editMode(true)
    .onItemDragStart((_event: ItemDragInfo, itemIndex: number) => {
      const entries: RuleListEntry[] = this.listEntries();
      if (itemIndex < 0 || itemIndex >= entries.length) {
        return undefined;
      }
      if (this.searchActive() || this.selectionMode()) {
        return undefined;
      }
      this.beginRowDrag(entries[itemIndex].id);
      return this.dragFollowPreview(entries[itemIndex]);
    })
    .onItemDrop((_event: ItemDragInfo, _itemIndex: number, insertIndex: number, isSuccess: boolean) => {
      if (isSuccess) {
        this.commitRowDrop(insertIndex);
      } else {
        this.endRowDrag();
      }
    })
  }

  @Builder
  private TagRuleEditorSheet() {
    Column() {
      Row() {
        // 上游取 HighlightTagRuleEditSheet.kt:76-80：isNew ? highlight_tag_add_rule : highlight_tag_edit_rule
        Text(this.editingExisting ? '编辑规则' : Strings.get('highlight_tag_add_rule')).fontSize(HEADLINE_SMALL).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary).layoutWeight(1)
        Stack({ alignContent: Alignment.Center }) {
          AppGlyph({ name: 'profileClose', glyphSize: 20, tint: this.themeColorTextSecondary })
        }.width(40).height(40).onClick(() => this.showRuleEditor = false)
        // 上游取 HighlightTagRuleEditSheet.kt:85 close
        .accessibilityText(Strings.get('close'))
        Stack({ alignContent: Alignment.Center }) {
          AppGlyph({ name: 'more', glyphSize: 19, tint: this.themeColorTextSecondary })
                }.width(40).height(40)
          .onClick(() => { this.tagEditorMenuVisible = !this.tagEditorMenuVisible; })
          // 上游取 HighlightTagRuleEditSheet.kt:93 more_menu
          .accessibilityText(Strings.get('more_menu'))
.bindPopup(this.tagEditorMenuVisible, {
  builder: this.TagEditorMenu,
  placement: Placement.BottomRight,
  popupColor: '#00000000',
  enableArrow: false,
  autoCancel: true,
  width: PROFILE_MENU_WIDTH,
  onStateChange: (event: PopupStateChangeParam) => { this.tagEditorMenuVisible = event.isVisible; }
})
      }.width('100%').padding({ left: 18, right: 12, top: 12, bottom: 10 })
      Scroll() {
        Column() {
          Text(Strings.get('highlight_tag_title_hint')).fontSize(LABEL_LARGE_EMPHASIZED).fontColor('#C3C5CD').margin({ left: 14, bottom: 3 })
          TextInput({ placeholder: '', text: this.draftTitle }).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
            .height(54).backgroundColor('#24252C').borderRadius(8)
            .padding({ left: 14, right: 14 }).width('100%')
            .onChange((value: string) => this.draftTitle = value)
          Text('匹配规则').fontSize(LABEL_LARGE_EMPHASIZED).fontColor('#C3C5CD').margin({ left: 14, bottom: 3, top: 8 })
          TextArea({ placeholder: '', text: this.draftPattern }).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
            .height(120).backgroundColor('#24252C').borderRadius(8)
            .padding({ left: 14, right: 14, top: 14 }).width('100%')
            .onChange((value: string) => this.draftPattern = value)
          Row() {
            Text('已启用').fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary).layoutWeight(1)
            UiSwitchControl({
              checked: this.draftEnabled,
              interactive: false,
              onChange: (value: boolean) => this.draftEnabled = value
            })
          }.width('100%').padding({ top: 12, bottom: 12 })
            .onClick(() => this.draftEnabled = !this.draftEnabled)
        }.width('100%').alignItems(HorizontalAlign.Start).padding({ left: 16, right: 16, bottom: 120 })
      }.edgeEffect(EdgeEffect.None).layoutWeight(1).scrollBar(BarState.Off)
      Row() {
        if (this.showPasteAuthorization) {
          PasteButton({ text: PasteDescription.PASTE, buttonType: ButtonType.Capsule })
            .onClick(async (_event: ClickEvent, result: PasteButtonOnClickResult) =>
              await this.pasteTagRule(result))
        }
        Blank()
        Stack({ alignContent: Alignment.Center }) {
          AppGlyph({ name: 'profileSave', glyphSize: 20, tint: this.themeColorAccent })
        }.width(50).height(50).backgroundColor('#454F70').borderRadius(14)
          .onClick(() => this.saveDraftRule())
          // 上游取 HighlightTagRuleEditSheet.kt:167-173 save
          .accessibilityText(Strings.get('save'))
      }.width('100%').padding({ left: 16, right: 16, top: 8, bottom: 14 })
    }.width('100%').height('100%').backgroundColor('#17181E')
  }

  build() {
    Column() {
      Row() {
        Stack({ alignContent: Alignment.Center }) {
          Row().width(32).height(32).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary)).borderRadius(16)
          Image($r('app.media.reader_back')).width(20).height(20).fillColor(this.themeColorTextSecondary)
        }.width(40).height(40).onClick(() => this.onBack())
        // 上游取 DynamicTopAppBar.kt:89 back
        .accessibilityText(Strings.get('back'))
        Blank().layoutWeight(1)
        Stack({ alignContent: Alignment.Center }) {
          Row().width(32).height(32).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary)).borderRadius(16)
          AppGlyph({ name: 'search', glyphSize: 20, tint: this.themeColorTextSecondary })
        }.width(40).height(40)
          .onClick(() => {
            // 上游 `onSearchToggle = SetSearchMode`：搜索开关由容器持有，页面不另存一份状态。
            this.dispatch(highlightTagRuleIntentSetSearchMode(!this.searchActive()));
          })
          // 上游取 DynamicTopAppBar.kt:102 search
          .accessibilityText(Strings.get('search'))
        Stack({ alignContent: Alignment.Center }) {
          Row().width(32).height(32).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary)).borderRadius(16)
          AppGlyph({ name: 'more', glyphSize: 20, tint: this.themeColorTextSecondary })
                }.width(40).height(40)
          .onClick(() => { this.importMenuVisible = !this.importMenuVisible; })
          // 上游取 DynamicTopAppBar.kt:113 more_menu
          .accessibilityText(Strings.get('more_menu'))
.bindPopup(this.importMenuVisible, {
  builder: this.ImportMenu,
  placement: Placement.BottomRight,
  popupColor: '#00000000',
  enableArrow: false,
  autoCancel: true,
  width: PROFILE_MENU_WIDTH,
  onStateChange: (event: PopupStateChangeParam) => { this.importMenuVisible = event.isVisible; }
})
      }.width('100%').height(40).padding({ left: 11, right: 12 }).margin({ top: this.appTopInset - 8 })

      Text(this.selectionMode() ? `已选择 ${this.uiState.selectedIds.size} 项` : Strings.get('highlight_tag_config'))
        .fontSize(PROFILE_PAGE_TITLE_SIZE).fontWeight(FontWeight.Regular).fontColor(this.themeColorTextPrimary)
        .width('100%').padding({ left: 12, right: 18, top: 12 })

      if (this.searchActive()) {
        Row() {
          AppGlyph({ name: 'search', glyphSize: 16, tint: '#C5C7D0' }).margin({ right: 8 })
          TextInput({ placeholder: Strings.get('search_highlight_tag_rule'), text: this.uiState.searchKey })
            .fontSize(TITLE_SMALL).fontColor(this.themeColorTextSecondary).placeholderColor(this.themeColorTextTertiary)
            .backgroundColor(Color.Transparent).layoutWeight(1)
            .id('my_highlight_tag_search')
            .onAppear(() => focusControl.requestFocus('my_highlight_tag_search'))
            .onChange((value: string) => this.dispatch(highlightTagRuleIntentUpdateSearchQuery(value)))
        }.width('calc(100% - 32vp)').height(48).padding({ left: 14, right: 14 })
          .margin({ left: 16, right: 16, top: 8, bottom: 4 }).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary)).borderRadius(24)
      }

      if (this.selectionMode()) {
        Row() {
          Text(`已选择 ${this.uiState.selectedIds.size} 项`)
            .fontSize(TITLE_SMALL).fontColor(this.themeColorTextSecondary).layoutWeight(1)
            .onClick(() => this.dispatch(highlightTagRuleIntentClearSelection()))
          Text(Strings.get('select_all')).fontSize(TITLE_SMALL).fontColor(this.themeColorAccent).padding({ left: 10, right: 10 })
            .onClick(() => this.dispatch(highlightTagRuleIntentSelectAll()))
          Text('反选').fontSize(TITLE_SMALL).fontColor(this.themeColorAccent).padding({ left: 0, right: 10 })
            .onClick(() => this.dispatch(highlightTagRuleIntentInvertSelection()))
        }.width('100%').padding({ left: 18, right: 18, top: 8, bottom: 4 })
        Row() {
          Text('启用').fontSize(TITLE_SMALL)
            .fontColor(this.uiState.selectedIds.size > 0 ? this.themeColorAccent : '#5C5E68')
            .onClick(() => this.dispatch(highlightTagRuleIntentEnableSelection()))
          Text(Strings.get('disable_selection')).fontSize(TITLE_SMALL).margin({ left: 18 })
            .fontColor(this.uiState.selectedIds.size > 0 ? this.themeColorAccent : '#5C5E68')
            .onClick(() => this.dispatch(highlightTagRuleIntentDisableSelection()))
          Text('导出').fontSize(TITLE_SMALL).margin({ left: 18 })
            .fontColor(this.uiState.selectedIds.size > 0 ? this.themeColorAccent : '#5C5E68')
            // 上游 `HighlightTagRuleScreen.kt:157` 的 `export` 动作只是 `showExportSheet = true`，
            // 具体走「系统文件夹选择器」还是「上传 URL」在面板里再选。
            .onClick(() => { this.sheetMode = 'export'; })
          Blank().layoutWeight(1)
          Text('删除').fontSize(TITLE_SMALL)
            .fontColor(this.uiState.selectedIds.size > 0 ? '#D99AA5' : '#5C5E68')
            .onClick(() => this.requestDelete(this.selectedIdNumbers()))
        }.width('100%').padding({ left: 18, right: 18, top: 2, bottom: 10 })
      }

      if (this.listEntries().length === 0) {
        Column() {
          Text('(；′⌒`)').fontSize(HEADLINE_LARGE).fontColor(this.themeColorTextPrimary)
          Text(this.uiState.searchKey.length > 0 ? '没有匹配的规则' : '暂无标签规则')
            .fontSize(TITLE_SMALL).fontColor(this.themeColorTextSecondary).margin({ top: 8 })
        }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
      } else {
        this.ruleList()
      }

      Row() {
        Stack({ alignContent: Alignment.Center }) {
          AppGlyph({ name: 'add', glyphSize: 22, tint: this.themeColorAccent })
        }.width(50).height(50).backgroundColor('#454F70').borderRadius(14)
          .onClick(() => this.openTagRuleEditor())
          // 上游取 RuleListScaffold.kt 默认 FAB add
          .accessibilityText(Strings.get('add'))
      }.width('100%').justifyContent(FlexAlign.End).padding({ right: 16, top: 8, bottom: 16 })

      // ArkUI 一个组件只能绑定一个半模态：同一组件上后挂的 bindSheet 会覆盖前一个、两个都弹不出来
      // （`SourceLoginSheet.ets` 的 build() 注释里有上机实测记录）。所以三个弹层各挂一个 1×1 兄弟节点。
      Stack() {
      }
      .width(1).height(1)
      .bindSheet(this.showRuleEditor, this.TagRuleEditorSheet(), {
        height: SheetSize.LARGE,
        dragBar: true,
        showClose: false,
        backgroundColor: this.themeColorSurfaceTertiary,
        onDisappear: () => { this.showRuleEditor = false; this.showPasteAuthorization = false; }
      })
      Stack() {
      }
      .width(1).height(1)
      .bindSheet(this.pendingDeleteIds.length > 0, this.DeleteConfirmSheet(), {
        // 删除确认只有几行文字，用内容自适应高度，避免半屏空白。
        height: SheetSize.FIT_CONTENT,
        dragBar: true,
        showClose: false,
        backgroundColor: this.themeColorSurfaceTertiary,
        onDisappear: () => this.cancelDelete()
      })
      Stack() {
      }
      .width(1).height(1)
      .bindSheet(this.importState.kind === IMPORT_STATE_SUCCESS, this.BatchImportSheet(), {
        height: 620,
        dragBar: true,
        showClose: false,
        backgroundColor: this.themeColorSurfaceTertiary,
        onDisappear: () => this.dispatch(highlightTagRuleIntentCancelImport())
      })
      // 上游的 `showImportSheet` / `showExportSheet` / `showUrlInput` 三个开关（`HighlightTagRuleScreen.kt:73-77`）
      // 本地合成一个 `sheetMode`，因此只需要这一个半模态节点。
      Stack() {
      }
      .width(1).height(1)
      .bindSheet(this.sheetMode.length > 0, this.sheetContent(), {
        height: SheetSize.FIT_CONTENT,
        dragBar: true,
        showClose: false,
        backgroundColor: this.themeColorSurfaceTertiary,
        onDisappear: () => { this.sheetMode = ''; }
      })
    }.width('100%').height('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
  }
}

export interface BookmarkBookSummary {
  key: string;
  title: string;
  author: string;
  bookmarkCount: number;
  noteCount: number;
  /** 本地书籍的书源地址；与条目自带的 sourceUrl 不一致即视为其他书源。 */
  sourceUrl: string;
  /** 书籍封面的显示地址（自定义封面优先）；为空时按 coverColor + coverMark 渲染占位封面。 */
  coverUri: string;
  coverColor: string;
  coverMark: string;
}

export interface BookmarkEntrySummary {
  id: string;
  bookKey: string;
  chapterName: string;
  excerpt: string;
  note: string;
  kind: 'bookmark' | 'note';
  /** 章节序号与章内偏移，用于按正文位置排序（对齐上游 detailItems 的章节序排列）。 */
  chapterIndex: number;
  chapterPosition: number;
  /** 记录里带的书源地址；与当前书籍不一致时显示「其他书源」，对齐上游 marks_other_source。 */
  sourceUrl: string;
}

const BOOKMARK_EMPTY_FACES: string[] = [
  '(；′⌒`)', '(つ﹏⊂)', '(•̀ᴗ•́)و', '(๑•́ ₃ •̀๑)', '(눈‸눈)', '(ಥ﹏ಥ)', '(｡•́︿•̀｡)'
];

@Component
export struct AllBookmarksPage {
  @State exportMenuVisible: boolean = false;
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('appTopInset') appTopInset: number = 0;
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  onBack: () => void = () => {};
  onOpenBookmark: (bookmarkId: string) => void = (_bookmarkId: string) => {};
  /** 打开书签编辑面板；上游 AllBookmarkScreen 点击书签条目即进入编辑。 */
  onEditBookmark: (bookmarkId: string) => void = (_bookmarkId: string) => {};
  /** 打开一条笔记（kind === 'note' 的条目），跳到划线所在位置。 */
  onOpenMarking: (markingId: string) => void = (_markingId: string) => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};
  @Prop books: BookmarkBookSummary[] = [];
  @Prop entries: BookmarkEntrySummary[] = [];
  /** 当前书籍的书源地址，用于判断条目是否来自其他书源。 */
  @Prop currentSourceUrl: string = '';
  /** 导出当前选中书的书签；isMarkdown 为 true 时导出 Markdown。 */
  onExportBookmarks: (bookKey: string, isMarkdown: boolean) => void =
    (_bookKey: string, _isMarkdown: boolean) => {};
  /**
   * 批5（:153）排列方向。
   * 上游书签列表恒升序，没有方向开关；这里按盘面 :153 的形态参考（目录 reverse_toc）补一个
   * 会落盘的开关，值由 Index 持有（偏好读写都在那边），本页只负责按方向排序与切换。
   */
  @Prop sortDescending: boolean = false;
  onToggleSortDescending: () => void = () => {};
  /**
   * 批5（:152）批量删除。书签和笔记在两个仓储里，分开传，各自落盘。
   */
  onDeleteEntries: (bookmarkIds: string[], markingIds: string[]) => void =
    (_bookmarkIds: string[], _markingIds: string[]) => {};
  /** 批5（:152）批量导出：只导出选中的条目，isMarkdown 决定格式。 */
  onExportSelectedEntries: (ids: string[], isMarkdown: boolean) => void =
    (_ids: string[], _isMarkdown: boolean) => {};
  @State selectionMode: boolean = false;
  @State selectedEntryIds: string[] = [];
  @State batchExportMenuVisible: boolean = false;
  @State selectedBookKey: string = '';
  @State selectedBookTitle: string = '';
  @State selectedTab: number = 0;
  @State showSearch: boolean = false;
  @State searchQuery: string = '';
  @State emptyFaceIndex: number = Math.floor(Math.random() * BOOKMARK_EMPTY_FACES.length);
  /** 进入某本书后要滚到的笔记 id，对齐上游 targetMarkingId（定位完成即清空）。 */
  @State targetMarkingId: string = '';
  private bookmarkScroller: Scroller = new Scroller();
  private noteScroller: Scroller = new Scroller();

  /**
   * 搜索命中的那条笔记 id，对齐上游 BookmarkBookUi.matchedMarkingId。
   * 上游只在「未选中书 && 有搜索词」时计算，命中则卡片显示「包含匹配笔记，点击查看」；
   * 匹配口径与上游 BookMarking.matchesNoteQuery 一致：备注 / 划线文本 / 章名。
   */
  private getMatchedMarkingId(bookKey: string): string {
    const query = this.searchQuery.trim().toLocaleLowerCase();
    if (query.length === 0) { return ''; }
    const hit = this.entries.find((entry: BookmarkEntrySummary) => entry.bookKey === bookKey &&
      entry.kind === 'note' && (entry.note.toLocaleLowerCase().includes(query) ||
        entry.excerpt.toLocaleLowerCase().includes(query) || entry.chapterName.toLocaleLowerCase().includes(query)));
    return hit === undefined ? '' : hit.id;
  }

  private getVisibleBooks(): BookmarkBookSummary[] {
    const query = this.searchQuery.trim().toLocaleLowerCase();
    // 上游 AllBookmarkViewModel：`filter { selectedBook != null || query.isBlank() || matchedMarkingId != null }`
    // 搜索态下只保留「有匹配笔记」的书（书名/作者命中不算），点进去直接跳到那条笔记。
    if (query.length === 0) { return this.books; }
    return this.books.filter((book: BookmarkBookSummary) => this.getMatchedMarkingId(book.key).length > 0);
  }

  private getVisibleEntries(bookKey: string, tabIndex: number): BookmarkEntrySummary[] {
    const query = this.searchQuery.trim().toLocaleLowerCase();
    const matched = this.entries.filter((entry: BookmarkEntrySummary) => {
      if (entry.bookKey !== bookKey || (tabIndex === 0 && entry.kind !== 'bookmark') ||
        (tabIndex === 1 && entry.kind !== 'note')) { return false; }
      return query.length === 0 || entry.chapterName.toLocaleLowerCase().includes(query) ||
        entry.excerpt.toLocaleLowerCase().includes(query) || entry.note.toLocaleLowerCase().includes(query);
    });
    // 上游 AllBookmarkViewModel 把书签与笔记混成 detailItems 后按 (章节序号, 章内偏移) 排序，
    // 本地原来沿用存储顺序（新书签前插），列表和正文顺序对不上。
    // 批5（:153）：升序/降序只翻这两个比较键的方向，不动过滤与搜索口径。
    const direction = this.sortDescending ? -1 : 1;
    return matched.sort((left: BookmarkEntrySummary, right: BookmarkEntrySummary) => {
      if (left.chapterIndex !== right.chapterIndex) {
        return (left.chapterIndex - right.chapterIndex) * direction;
      }
      return (left.chapterPosition - right.chapterPosition) * direction;
    });
  }

  /**
   * 当前书在某一 tab 下的条目数。
   * 不能沿用进入书籍时的 `book.bookmarkCount` 快照：删除/编辑书签后 entries 已更新，
   * 快照不会重算，tab 标签会停在旧数字（上游 AllBookmarkViewModel 是从实时列表算的）。
   */
  private countEntriesForBook(bookKey: string, kind: 'bookmark' | 'note'): number {
    let total = 0;
    for (let index = 0; index < this.entries.length; index++) {
      const entry = this.entries[index];
      if (entry === undefined) { continue; }
      if (entry.bookKey === bookKey && entry.kind === kind) { total++; }
    }
    return total;
  }

  /**
   * 把 targetMarkingId 指向的笔记滚到可见处，对齐上游
   * `LaunchedEffect(targetMarkingId, detailItems) { noteListState.scrollToItem(index) }`。
   */
  private scrollToTargetMarking(): void {
    if (this.targetMarkingId.length === 0) { return; }
    const notes = this.getVisibleEntries(this.selectedBookKey, 1);
    const index = notes.findIndex((entry: BookmarkEntrySummary) => entry.id === this.targetMarkingId);
    if (index >= 0) {
      this.noteScroller.scrollToIndex(index, true);
    }
    this.targetMarkingId = '';
  }

  private handleBack(): void {
    // 批5（:152）选择模式下先退选择，再退书，别一步退回上一页把选择态丢了
    if (this.selectionMode) {
      this.exitSelectionMode();
      return;
    }
    if (this.selectedBookKey.length > 0) {
      this.selectedBookKey = '';
      this.selectedBookTitle = '';
      this.currentSourceUrl = '';
      this.searchQuery = '';
      this.selectedTab = 0;
      this.targetMarkingId = '';
    } else {
      this.onBack();
    }
  }

  private randomizeEmptyFace(): void {
    this.emptyFaceIndex = Math.floor(Math.random() * BOOKMARK_EMPTY_FACES.length);
  }

  /** 书签导出菜单，对应上游 AllBookmarkScreen 的两项导出。 */
  @Builder
  private BookmarkExportMenu() {
    UiMenuPanel({
      items: this.bookmarkExportItems(),
      panelWidth: PROFILE_MENU_WIDTH,
      onSelect: (key: string) => { this.exportMenuVisible = false; this.onBookmarkExportSelect(key); }
    })
  }

  private bookmarkExportItems(): UiMenuItem[] {
    return [
      { key: 'json', title: '导出为 JSON' },
      { key: 'markdown', title: '导出为 Markdown' }
    ];
  }

  private onBookmarkExportSelect(key: string): void {
    if (key === 'json') {
      this.onExportBookmarks(this.selectedBookKey, false);
    } else if (key === 'markdown') {
      this.onExportBookmarks(this.selectedBookKey, true);
    }
  }

  /** 批5（:152）选择模式：条目是否已选。 */
  private isEntrySelected(id: string): boolean {
    return this.selectedEntryIds.includes(id);
  }

  private toggleEntrySelection(id: string): void {
    const next = this.selectedEntryIds.filter((value: string) => value !== id);
    // 长度没变说明原来不在选中集里，补进去
    if (next.length === this.selectedEntryIds.length) {
      next.push(id);
    }
    this.selectedEntryIds = next;
  }

  private exitSelectionMode(): void {
    this.selectionMode = false;
    this.selectedEntryIds = [];
    this.batchExportMenuVisible = false;
  }

  /**
   * 批5（:152）批量删除二次确认。
   * 上游 selectionSecondaryActions 的批量操作都会先确认，这里照同一口径，文案把条数写进去，
   * 删除后无法恢复要说清楚。
   */
  private confirmBatchDeleteEntries(): void {
    const count = this.selectedEntryIds.length;
    if (count === 0) {
      return;
    }
    this.getUIContext().showAlertDialog({
      title: '删除书签',
      message: `删除选中的 ${count} 条书签？删除后无法恢复。`,
      autoCancel: true,
      primaryButton: {
        value: '取消',
        action: () => {}
      },
      secondaryButton: {
        value: '删除',
        action: () => {
          const bookmarkIds: string[] = [];
          const markingIds: string[] = [];
          for (let index = 0; index < this.selectedEntryIds.length; index++) {
            const id = this.selectedEntryIds[index];
            const entry = this.entries.find((item: BookmarkEntrySummary) => item.id === id);
            if (entry === undefined) {
              continue;
            }
            if (entry.kind === 'bookmark') {
              bookmarkIds.push(id);
            } else {
              markingIds.push(id);
            }
          }
          this.onDeleteEntries(bookmarkIds, markingIds);
          this.exitSelectionMode();
        }
      }
    });
  }

  private requestBatchExport(isMarkdown: boolean): void {
    if (this.selectedEntryIds.length === 0) {
      return;
    }
    this.batchExportMenuVisible = false;
    this.onExportSelectedEntries(this.selectedEntryIds, isMarkdown);
  }

  @Builder
  private BookmarkBatchExportMenu() {
    UiMenuPanel({
      items: [
        { key: 'json', title: '导出选中为 JSON' },
        { key: 'markdown', title: '导出选中为 Markdown' }
      ],
      panelWidth: PROFILE_MENU_WIDTH,
      onSelect: (key: string) => this.requestBatchExport(key === 'markdown')
    })
  }

  /**
   * 批5（:152）批量操作栏。
   * 只放任务书要求的两项：删除与导出；未选中时按钮置灰，避免点了没反应。
   */
  @Builder
  private BookmarkSelectionBar() {
    Row() {
      Text(`已选 ${this.selectedEntryIds.length} 项`)
        .fontSize(LABEL_LARGE).fontColor(this.themeColorTextSecondary).layoutWeight(1)
      Row() {
        AppGlyph({ name: 'download', glyphSize: 18,
          tint: this.selectedEntryIds.length > 0 ? this.themeColorTextSecondary : this.themeColorTextTertiary })
        Text('导出').fontSize(LABEL_LARGE).margin({ left: 4 })
          .fontColor(this.selectedEntryIds.length > 0 ? this.themeColorTextPrimary : this.themeColorTextTertiary)
      }.padding({ left: 10, right: 10, top: 6, bottom: 6 })
        .onClick(() => {
          if (this.selectedEntryIds.length === 0) { return; }
          this.batchExportMenuVisible = !this.batchExportMenuVisible;
        })
        .bindPopup(this.batchExportMenuVisible, {
          builder: this.BookmarkBatchExportMenu,
          placement: Placement.TopRight,
          popupColor: '#00000000',
          enableArrow: false,
          autoCancel: true,
          width: PROFILE_MENU_WIDTH,
          onStateChange: (event: PopupStateChangeParam) => { this.batchExportMenuVisible = event.isVisible; }
        })
      Row() {
        AppGlyph({ name: 'delete', glyphSize: 18,
          tint: this.selectedEntryIds.length > 0 ? '#E57373' : this.themeColorTextTertiary })
        Text('删除').fontSize(LABEL_LARGE).margin({ left: 4 })
          .fontColor(this.selectedEntryIds.length > 0 ? '#E57373' : this.themeColorTextTertiary)
      }.padding({ left: 10, right: 10, top: 6, bottom: 6 })
        .onClick(() => this.confirmBatchDeleteEntries())
    }.width('100%').height(56).padding({ left: 16, right: 12 })
      .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent :
        (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary))
  }

  @Builder
  private BookmarkEmptyMessage(message: string) {
    Column() {
      Text(BOOKMARK_EMPTY_FACES[this.emptyFaceIndex]).fontSize(HEADLINE_LARGE).fontColor(this.themeColorTextPrimary)
        .textAlign(TextAlign.Center).onClick(() => this.randomizeEmptyFace())
      Text(message).fontSize(LABEL_LARGE).fontColor(this.themeColorTextSecondary).textAlign(TextAlign.Center).maxLines(2)
        .margin({ top: 2 })
    }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
      .padding({ left: 16, right: 16 })
  }

  build() {
    Column() {
      Row() {
        Stack({ alignContent: Alignment.Center }) {
          Row().width(32).height(32).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary)).borderRadius(16)
          Image($r('app.media.reader_back')).width(20).height(20).fillColor(this.themeColorTextSecondary)
        }.width(40).height(40).onClick(() => this.handleBack())
        // 上游取 AllBookmarkScreen.kt:190 back
        .accessibilityText(Strings.get('back'))
        Blank().layoutWeight(1)
        Stack({ alignContent: Alignment.Center }) {
          Row().width(32).height(32).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary)).borderRadius(16)
          AppGlyph({ name: 'search', glyphSize: 20, tint: this.themeColorTextSecondary })
        }.width(40).height(40).onClick(() => {
          this.showSearch = !this.showSearch;
          if (!this.showSearch) { this.searchQuery = ''; }
        })
        // 上游取 AllBookmarkScreen.kt:197-203 search
        .accessibilityText(Strings.get('search'))
        if (this.selectedBookKey.length > 0) {
          // 批5（:153）方向切换：图标用 swap，读屏念当前方向，点一下翻面后由 Index 落盘
          Stack({ alignContent: Alignment.Center }) {
            Row().width(32).height(32).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary)).borderRadius(16)
            AppGlyph({ name: 'swap', glyphSize: 20, tint: this.themeColorTextSecondary })
          }.width(40).height(40)
            .accessibilityText(this.sortDescending ? Strings.get('descending_order') : Strings.get('ascending_order'))
            .accessibilityDescription('切换书签与笔记的排列方向')
            .onClick(() => this.onToggleSortDescending())
          // 批5（:152）选择模式开关：进入后点击/长按都只切选中态，不再跳正文
          Stack({ alignContent: Alignment.Center }) {
            Row().width(32).height(32).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary)).borderRadius(16)
            AppGlyph({ name: this.selectionMode ? 'profileClose' : 'list', glyphSize: 20, tint: this.themeColorTextSecondary })
          }.width(40).height(40)
            .accessibilityText(this.selectionMode ? '退出选择' : Strings.get('cloud_tts_select'))
            .onClick(() => {
              if (this.selectionMode) {
                this.exitSelectionMode();
              } else {
                this.selectionMode = true;
                this.selectedEntryIds = [];
              }
            })
          Stack({ alignContent: Alignment.Center }) {
            Row().width(32).height(32).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary)).borderRadius(16)
            AppGlyph({ name: 'more', glyphSize: 20, tint: this.themeColorTextSecondary })
          }.width(40).height(40)
            .onClick(() => { this.exportMenuVisible = !this.exportMenuVisible; })
            // 上游取 AllBookmarkScreen.kt:206-209 more_menu
            .accessibilityText(Strings.get('more_menu'))
.bindPopup(this.exportMenuVisible, {
  builder: this.BookmarkExportMenu,
  placement: Placement.BottomRight,
  popupColor: '#00000000',
  enableArrow: false,
  autoCancel: true,
  width: PROFILE_MENU_WIDTH,
  onStateChange: (event: PopupStateChangeParam) => { this.exportMenuVisible = event.isVisible; }
})
        }
      }.width('100%').height(40).padding({ left: 11, right: 12 }).margin({ top: this.appTopInset - 8 })

      Text(this.selectedBookKey.length === 0 ? '所有书签' : this.selectedBookTitle)
        .fontSize(PROFILE_PAGE_TITLE_SIZE).fontWeight(FontWeight.Regular).fontColor(this.themeColorTextPrimary)
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%').padding({ left: 12, right: 18, top: 12 })

      if (this.showSearch) {
        Row() {
          AppGlyph({ name: 'search', glyphSize: 16, tint: '#C5C7D0' }).margin({ right: 8 })
          TextInput({ placeholder: this.selectedBookKey.length === 0
            ? Strings.get('feature_bookmarks_search_notes')
            : `搜索当前${this.selectedTab === 0 ? '书签' : '笔记'}`, text: this.searchQuery })
            .fontSize(TITLE_SMALL).fontColor(this.themeColorTextSecondary).placeholderColor(this.themeColorTextTertiary)
            .backgroundColor(Color.Transparent).layoutWeight(1)
            .id('my_bookmark_search')
            .onAppear(() => focusControl.requestFocus('my_bookmark_search'))
            .onChange((value: string) => this.searchQuery = value)
        }.width('calc(100% - 32vp)').height(48).padding({ left: 14, right: 14 })
          .margin({ left: 16, right: 16, top: 8, bottom: 4 }).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary)).borderRadius(24)
      }

      if (this.selectedBookKey.length > 0) {
        Row() {
          ModuleTab({ label: `书签 ${this.countEntriesForBook(this.selectedBookKey, 'bookmark')}`, selected: this.selectedTab === 0, onSelect: () => { this.selectedTab = 0; this.searchQuery = ''; } })
          ModuleTab({ label: `笔记 ${this.countEntriesForBook(this.selectedBookKey, 'note')}`, selected: this.selectedTab === 1, onSelect: () => { this.selectedTab = 1; this.searchQuery = ''; } })
        }.margin({ left: 16, right: 16, top: 8, bottom: 12 })
        Swiper() {
          ForEach([0, 1], (tabIndex: number) => {
            Column() {
              if (this.getVisibleEntries(this.selectedBookKey, tabIndex).length === 0) {
                this.BookmarkEmptyMessage(this.searchQuery.length > 0 ? '没有找到相关笔记' :
                  (tabIndex === 0 ? '暂无书签' : '暂无笔记'))
              } else {
                List({ scroller: tabIndex === 1 ? this.noteScroller : this.bookmarkScroller }) {
                  ForEach(this.getVisibleEntries(this.selectedBookKey, tabIndex), (entry: BookmarkEntrySummary) => {
                    ListItem() {
                      BookmarkEntryCard({
                        entry: entry,
                        currentSourceUrl: this.currentSourceUrl,
                        // 批5（:152）选择模式：点击与长按都只切选中态，避免长按跳走丢选中
                        selectionMode: this.selectionMode,
                        selected: this.isEntrySelected(entry.id),
                        // 上游 DetailList：书签条目点击与长按都打开编辑面板；
                        // 笔记（Marking）条目点击无任何行为。
                        onSelect: () => {
                          if (this.selectionMode) { this.toggleEntrySelection(entry.id); return; }
                          if (entry.kind === 'bookmark') { this.onEditBookmark(entry.id); }
                        },
                        onJump: () => {
                          if (this.selectionMode) { this.toggleEntrySelection(entry.id); return; }
                          if (entry.kind === 'bookmark') { this.onEditBookmark(entry.id); }
                        }
                      })
                    }
                  }, (entry: BookmarkEntrySummary) => entry.id)
                }.padding({ left: 16, right: 16, top: 4, bottom: 20 })
                  .listDirection(Axis.Vertical).scrollBar(BarState.Off).layoutWeight(1)
              }
            }.width('100%').height('100%')
          }, (tabIndex: number) => tabIndex.toString())
        }.layoutWeight(1).width('100%').index(this.selectedTab).loop(false).indicator(false)
          .onChange((index: number) => { this.selectedTab = index; this.searchQuery = ''; })
        // 批5（:152）批量操作栏只在选择模式下出现，退出选择时一起收走
        if (this.selectionMode) {
          this.BookmarkSelectionBar()
        }
      } else if (this.getVisibleBooks().length === 0) {
        this.BookmarkEmptyMessage(this.searchQuery.length > 0 ? '没有找到相关笔记' : Strings.get('no_bookmark'))
      } else {
        Scroll() {
          Column() {
            ForEach(this.getVisibleBooks(), (book: BookmarkBookSummary) => {
              BookmarkOverviewCard({
                book: book,
                matchedMarkingId: this.getMatchedMarkingId(book.key),
                onSelect: () => {
                  this.selectedBookKey = book.key;
                  this.selectedBookTitle = book.title;
                  this.currentSourceUrl = book.sourceUrl;
                  // 上游：带定位目标时直接落在笔记 tab，并把该条笔记滚到可见处
                  const target = this.getMatchedMarkingId(book.key);
                  this.targetMarkingId = target;
                  this.selectedTab = target.length > 0 ? 1 : 0;
                  this.searchQuery = '';
                  if (target.length > 0) {
                    setTimeout((): void => this.scrollToTargetMarking(), 120);
                  }
                }
              })
            }, (book: BookmarkBookSummary) => book.key)
          }.padding({ left: 16, right: 16, top: 8, bottom: 20 })
        }.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false }).layoutWeight(1).scrollBar(BarState.Off)
      }
    }.width('100%').height('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
  }
}

@Component
struct BookmarkOverviewCard {
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @Prop book: BookmarkBookSummary = {
    key: '', title: '', author: '', bookmarkCount: 0, noteCount: 0, sourceUrl: '',
    coverUri: '', coverColor: '', coverMark: ''
  };
  /** 搜索命中的笔记 id；非空时卡片显示「包含匹配笔记，点击查看」。 */
  @Prop matchedMarkingId: string = '';
  onSelect: () => void = () => {};
  @StorageProp('themeCardRadius') themeCardRadius: number = 16;
  @StorageProp('themeCardBorderWidth') themeCardBorderWidth: number = 0;
  @StorageProp('themeCardBorderColor') themeCardBorderColor: string = '#6A6D77';
  @StorageProp('themeCardBackground') themeCardBackground: string = '';
  @StorageProp('themeContainerBackground') themeContainerBackground: string = '';
  build() {
    Row() {
      Column() {
        Text(this.book.title).fontSize(BODY_LARGE).fontColor(this.themeColorTextSecondary).maxLines(2)
        if (this.book.author.length > 0) { Text(this.book.author).fontSize(LABEL_LARGE).fontColor(this.themeColorTextTertiary).margin({ top: 3 }) }
        // 上游 feature_bookmarks_counts：「%1$d 个书签 · %2$d 个笔记」
        Text(`${this.book.bookmarkCount} 个书签 · ${this.book.noteCount} 个笔记`).fontSize(BODY_SMALL).fontColor(this.themeColorTextTertiary).margin({ top: 4 })
        // 上游 feature_bookmarks_match_hint：搜索命中笔记时用主色提示「包含匹配笔记，点击查看」
        if (this.matchedMarkingId.length > 0) {
          Text(Strings.get('feature_bookmarks_match_hint')).fontSize(BODY_SMALL).fontColor(this.themeColorAccent).margin({ top: 2 })
        }
      }.alignItems(HorizontalAlign.Start).layoutWeight(1)
      // 上游 CoilBookCover width(52.dp)：封面占位与宽度与书架一致
      BookCover({
        book: {
          id: this.book.key, title: this.book.title, author: this.book.author, category: '',
          lastChapter: '', progress: 0,
          coverUri: this.book.coverUri.length > 0 ? this.book.coverUri : undefined, isLocal: true
        },
        displayWidth: 52, displayHeight: 73, cornerRadius: 8
      }).margin({ left: 12 })
    }.width('100%').padding(12).backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat).margin({ bottom: 8 })
      .onClick(() => this.onSelect())
  }
}

@Component
struct BookmarkEntryCard {
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @Prop entry: BookmarkEntrySummary = {
    id: '', bookKey: '', chapterName: '', excerpt: '', note: '', kind: 'bookmark',
    chapterIndex: 0, chapterPosition: 0, sourceUrl: ''
  };
  /** 当前书籍的书源地址；与条目记录里的 sourceUrl 不一致时显示「其他书源」。 */
  @Prop currentSourceUrl: string = '';
  /** 批5（:152）选择模式：为 true 时卡片左侧显示勾选框，点击/长按只切选中态。 */
  @Prop selectionMode: boolean = false;
  @Prop selected: boolean = false;
  onSelect: () => void = () => {};
  /** 长按跳转到正文位置，保留原有的跳转能力。 */
  onJump: () => void = () => {};
  /**
   * 批5（:100）：章名回退只写一份。
   * 上游 feature_bookmarks_chapter_fallback 用 chapterIndex + 1，正文显示与读屏播报共用同一段文字，
   * 否则两处各拼一次，改一处就漂一处。
   */
  private chapterTitle(): string {
    return this.entry.chapterName.length > 0 ? this.entry.chapterName : `第 ${this.entry.chapterIndex + 1} 章`;
  }
  /**
   * 批5（:100）：读屏播报用的整句。
   * 上游 ReaderAccessibilityPolicy.kt:19 的 isBookmarked 负责阅读页「已加书签」播报，这里补的是
   * 书签/笔记列表卡片的播报 —— 卡片本身只有零散 Text，读屏会逐段念，拼成一句才听得懂。
   */
  private accessibilitySummary(): string {
    const chapter = this.chapterTitle();
    const body = this.entry.kind === 'bookmark' ? this.entry.excerpt : this.entry.note;
    const prefix = this.entry.kind === 'bookmark' ? '书签' : '笔记';
    return body.length > 0 ? `${prefix}：${chapter}。${body}` : `${prefix}：${chapter}。`;
  }
  build() {
    Column() {
      Row() {
        // 批5（:152）勾选框：选择模式下才出现，未选中是空心描边，选中填强调色 + 勾
        if (this.selectionMode) {
          Stack({ alignContent: Alignment.Center }) {
            Row().width(18).height(18).borderRadius(4).borderWidth(1)
              .borderColor(this.selected ? this.themeColorAccent : this.themeColorTextTertiary)
              .backgroundColor(this.selected ? this.themeColorAccent : Color.Transparent)
            if (this.selected) {
              AppGlyph({ name: 'profileCheck', glyphSize: 12, tint: '#FFFFFF' })
            }
          }.width(18).height(18).margin({ right: 8 })
        }
        // 上游：章名为空时回退「第 N 章」（feature_bookmarks_chapter_fallback，用 chapterIndex + 1）
        Text(this.chapterTitle())
          .fontSize(LABEL_LARGE).fontColor(this.themeColorAccent).maxLines(1).layoutWeight(1)
        // 上游 marks_other_source：`bookUrl.isNotBlank() && bookUrl != book?.bookUrl`
        // 记录属于别的书源时标红提示，避免误以为当前书里找不到。
        if (this.entry.sourceUrl.length > 0 && this.entry.sourceUrl !== this.currentSourceUrl) {
          Text(Strings.get('marks_other_source')).fontSize(BODY_SMALL).fontColor('#E57373').margin({ left: 6 })
        }
      }.width('100%')
      if (this.entry.excerpt.length > 0) { Text(this.entry.excerpt).fontSize(LABEL_LARGE).fontColor(this.themeColorTextSecondary).maxLines(3).margin({ top: 6 }) }
      if (this.entry.note.length > 0) { Text(this.entry.note).fontSize(LABEL_LARGE).fontColor(this.themeColorTextTertiary).maxLines(3).margin({ top: 4 }) }
    }.width('100%').padding(16)
      .backgroundColor(this.selected ? this.themeColorSurfaceTertiary : this.themeColorSurfaceSecondary)
      .borderRadius(14).margin({ bottom: 8 })
      .accessibilityText(this.accessibilitySummary())
      .accessibilityDescription('点击编辑，长按跳转到正文')
      .onClick(() => this.onSelect())
      .gesture(LongPressGesture().onAction(() => this.onJump()))
  }
}

@Component
export struct ReadRecordsPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  onBack: () => void = () => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};
  /** 扫描/修复/清空改变了数据后通知 Index 重读会话，避免页面仍显示旧列表。 */
  onRecordsChanged: () => void = () => {};
  /** 顶栏更多菜单里的「阅读总览」入口，由 Index 切到总览页。 */
  onOpenOverview: () => void = () => {};
  /** 点条目打开书：由 Index 按书名+作者反查书架并 openBook。 */
  onOpenBook: (bookName: string, bookAuthor: string) => void = (_bookName: string, _bookAuthor: string) => {};
  // 阅读记录状态容器：VM 是取数与写库的唯一入口，页面只发 Intent、渲染 state、消费 Effect。
  // records/details/summaries/displayMode/recordEnabled/skipDeleteConfirm 由 VM 的 state sink 回写，
  // 页面其余视图计算照旧读这些字段——已验证 1:1 的渲染代码一行不动。
  @State records: ReadTimeRecord[] = [];
  @State details: ReadRecordDetail[] = [];
  @State summaries: ReadRecordSummary[] = [];
  private rrModel: ReadRecordViewModel | undefined = undefined;
  /**
   * 书架全量书籍：封面（coverUri）与私密判定（isPrivate / groupNames）都要靠它反查。
   * 阅读记录表里只存书名+作者，没有 bookUrl 也没有封面路径。
   */
  @Prop books: Book[] = [];
  /**
   * 私密体系状态。@StorageProp 直接订阅 AppStorage：PrivateAccessRepository 每次 publish
   * 后这些值都会重建，不需要自己传回调。
   */
  @StorageProp('privateEnabled') privateEnabled: boolean = false;
  @StorageProp('privateUnlocked') privateUnlocked: boolean = false;
  /** 关掉「打开书籍时验证」= 不按条目脱敏（上游 rememberPrivateLockedRecords 第一分支）。 */
  @StorageProp('privateVerifyOnOpenBook') privateVerifyOnOpenBook: boolean = true;
  /**
   * 「每次都验证」档的分组授权集合，订阅后 grant() 才能触发重绘。
   *
   * 没有订阅 `privateGrantedBookKeys`：阅读记录表里没有 bookUrl，单本授权项无从匹配。
   * 上游 `isTargetGranted(null, groupMask)` 传的也是 null，同一处限制。
   */
  @StorageProp('privateGrantedGroupIds') privateGrantedGroupIds: number[] = [];
  /** 热力图两档切换的选中态配色。上游 `MediumToggleButton.kt:43-44` 用反色面 + 反色面文字。 */
  @StorageProp('themeColorInverseSurface') themeColorInverseSurface: string = '#2F312A';
  @StorageProp('themeColorInverseOnSurface') themeColorInverseOnSurface: string = '#F1F2E6';
  /** 列表首个可见项与滚动偏移：悬浮日期条只在滚过一定距离后出现（对齐上游 floatingDate）。 */
  @State listFirstVisibleIndex: number = 0;
  @State listFirstVisibleScrollOffset: number = 0;
  // 列表真实滚动控制器：用 currentOffset().yOffset 取代逐帧累加，Spring 回弹后能精确归零。
  private recordListScroller: Scroller = new Scroller();
  @State recordEnabled: boolean = true;
  @State displayMode: number = 0;
  @State showSearch: boolean = false;
  @State searchQuery: string = '';
  @State emptyFaceIndex: number = Math.floor(Math.random() * BOOKMARK_EMPTY_FACES.length);
  @State showActionsSheet: boolean = false;
  @State showCalendarSheet: boolean = false;
  /** 热力图档位：0=次数（上游默认 COUNT）/ 1=时长；面板内状态，不持久化（上游 remember）。 */
  @State heatmapMode: number = 0;
  @State showClearConfirm: boolean = false;
  /**
   * 阅读记录修复报告（i 表 I-37）。上游 `ReadRecordScreen.kt:500-514` 用带标题的
   * `AppAlertDialog` 承载，标题「阅读记录修复结果」、正文三段计数、只有「确认」一个按钮。
   * 本地原先走 toast，文案虽逐字相同，但形态与上游不同。
   */
  @State repairReportText: string = '';
  private repairReportDialogId: number = -1;
  private repairReportDialogBuilder: () => void = () => {};
  @State selectedCalendarDay: number = 0;
  /** 热力图选中的日期，非空时三视图只看这一天；对应上游 SelectDate。 */
  @State selectedDateKey: string = '';
  /** 选择模式：三种条目的稳定 key 集合，非空即处于选择模式。 */
  @State selectedKeys: Set<string> = new Set<string>();
  /** 删除确认面板，单条与批量共用，文案按待删条数切换。 */
  @State showDeleteConfirm: boolean = false;
  /** 删除确认「本页不再提醒」临时档，对应上游 skipDeleteConfirmTemp。 */
  @State skipDeleteConfirmForPage: boolean = false;
  /** 删除确认「不再提醒」长期档，键名与上游 READ_RECORD_SKIP_DELETE_CONFIRM 一致。 */
  @State skipDeleteConfirm: boolean = false;
  /** 确认框里的两档勾选项，点「删除」时才生效。 */
  @State skipDeleteConfirmPageDraft: boolean = false;
  @State skipDeleteConfirmLongTermDraft: boolean = false;
  /** 删除确认档位：1 单条 / 0 删时段 / -1 清空 / >1 多条。按动作来源赋值、决定四档文案。 */
  @State deleteConfirmKind: number = 1;
  /** 合并对话框：目标汇总行、候选、多选集合与搜索词。 */
  @State showMergeSheet: boolean = false;
  @State mergeTarget: ReadRecordSummary | undefined = undefined;
  @State mergeCandidates: ReadRecordSummary[] = [];
  @State mergeSelectedKeys: Set<string> = new Set<string>();
  @State mergeSearchQuery: string = '';

  aboutToAppear(): void {
    // 阅读记录改由状态容器驱动：VM 负责读四张表 + 偏好，页面只渲染它推来的 state。
    this.rrModel = new ReadRecordViewModel();
    this.rrModel.bindStateSink((state: ReadRecordUiState): void => {
      this.records = state.records;
      this.details = state.details;
      this.summaries = state.summaries;
      this.recordEnabled = state.readRecordEnabled;
      this.displayMode = state.displayMode as number;
      this.skipDeleteConfirm = state.skipDeleteConfirm;
      this.searchQuery = state.searchKey;
      this.selectedDateKey = state.selectedDate;
      // 修复报告：VM 把报告放进 UiState（对齐上游 :503-512 的 LaunchedEffect），
      // 内容变化时才弹一次对话框，避免每次 refresh 重复弹。
      if (state.repairReport.length > 0 && state.repairReport !== this.lastRepairReport) {
        this.lastRepairReport = state.repairReport;
        this.openRepairReportDialog(state.repairReport);
      } else if (state.repairReport.length === 0) {
        this.lastRepairReport = '';
      }
    });
    this.rrModel.bindEffectSink((effect: ReadRecordEffect): void => {
      if (effect.kind === 'ShowMessage') { this.onUnavailableAction(effect.message); }
    });
    const context = this.getUIContext().getHostContext();
    if (context !== undefined) { this.rrModel.initialize(context); }
  }

  aboutToDisappear(): void {
    // 切走前等 VM 排队写库落地，再解绑，避免 state/effect 回写到已销毁的页面。
    this.rrModel?.awaitIdle();
    this.rrModel?.dispose();
    this.rrModel = undefined;
  }

  /** 上次已弹窗的修复报告，避免同一份报告随每次 refresh 重复弹。 */
  private lastRepairReport: string = '';

  /** 页面所有动作统一经 VM 分发（对齐上游 `onIntent = viewModel::onIntent`）。 */
  private sendIntent(intent: ReadRecordIntent): void {
    this.rrModel?.onIntent(intent);
  }

  private getModeLabel(): string {
    if (this.displayMode === 1) { return '时间线视图'; }
    if (this.displayMode === 2) { return '最后阅读视图'; }
    return Strings.get('read_record_view_aggregate');
  }

  /**
   * 把书名+作者拼成一个最小 Book 供 BookCover 用。
   *
   * 照 ReadRecordOverviewPage.ets:189-192 的 coverUriOf 口径：反查不到时返回空壳 Book，
   * BookCover 会画占位色块——这正是上游 CoilBookCover 在 path == null 时的行为，不额外隐藏。
   */
  private bookForRecord(bookName: string, bookAuthor: string): Book {
    const hit = this.books.find((item: Book) => item.title === bookName && item.author === bookAuthor);
    if (hit !== undefined) { return hit; }
    return {
      id: `${bookName}-${bookAuthor}`, title: bookName, author: bookAuthor,
      category: '', lastChapter: '', progress: 0, isLocal: true
    };
  }

  /**
   * 当前所有私密分组的 id。分组上的 isPrivate 标记早就有，这里只是取出来用。
   *
   * 用 getAll() 而不是 getVisibleUserGroups()：后者会滤掉 show=false 的分组，
   * 但 `maskFromNames` 与书架的 `getUserGroups()` 都不滤，混用会让隐藏的私密分组漏判。
   */
  private privateGroupIds(): number[] {
    return appContainer().bookGroup.getAll()
      .filter((group: BookGroup) => group.groupId > 0 && group.isPrivate === true)
      .map((group: BookGroup) => group.groupId);
  }

  /**
   * 这条记录现在要不要脱敏。判定照上游 `rememberPrivateLockedRecords`
   * （ui/widget/components/privacy/PrivateListMasking.kt:74-95）。
   *
   * 这里必须真的读 privateEnabled / privateUnlocked / privateGrantedGroupIds：
   * 它们只是 AppStorage 静态快照时，ArkUI 不会把它们当重绘依赖，输对密码或解锁分组后
   * 锁定行不会变回正常行（同 BookshelfPage.ets:900 那条注释）。
   */
  private isRecordLocked(bookName: string, bookAuthor: string): boolean {
    if (this.privateEnabled !== true) { return false; }
    // 关掉「打开书籍时验证」= 不按条目脱敏（上游 rememberPrivateLockedRecords 第一分支）
    if (!this.privateVerifyOnOpenBook) { return false; }
    const book = this.books.find((item: Book) => item.title === bookName && item.author === bookAuthor);
    // 反查不到按「与私密无关」处理（上游 factsOfByName 返回 null 同）
    if (book === undefined) { return false; }
    const groupIds = this.privateGroupIds();
    if (!isPrivateBook(book, groupIds)) { return false; }
    // 阅读记录表里没有 bookUrl，单本授权项无从匹配，只能按分组粒度判
    // （上游 isTargetGranted(null, groupMask) 传的也是 null）
    if (this.privateUnlocked === true) { return false; }
    const mask = appContainer().bookGroup.maskFromNames(book.groupNames ?? []);
    // mask 为 0 表示这本书只靠单本标记进私密（没挂私密分组）。此时没有任何分组授权能覆盖它，
    // 上游 isTargetGranted(null, 0L) 的 `group != 0L` 分支为 false 同样放行不了，所以照旧锁定。
    const granted = mask > 0 && this.privateGrantedGroupIds.some((groupId: number) =>
      groupIds.includes(groupId) && groupId > 0 && Math.floor(mask / groupId) % 2 === 1);
    return !granted;
  }

  /** 日期分组头：汇总视图右侧带当天总时长，时间线只有日期。
   * 用 @Builder 生成的 CustomBuilder 传给 ListItemGroup.header。 */
  @Builder
  private dateHeaderBuilder(dateKey: string, duration: string) {
    Row() {
      Text(appContainer().readRecord.formatFriendlyDate(dateKey)).fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextSecondary)
      Blank()
      if (duration.length > 0) {
        Text(duration).fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
      }
    }.width('100%').padding({ left: 16, right: 16, top: 14, bottom: 14 })
  }

  /** 悬浮日期条文案：汇总视图带当天总时长，时间线只有日期，最后阅读不显示。 */
  private floatingDateLabel(): string {
    if (this.displayMode === 2) { return ''; }
    // 严格对齐上游 ReadRecordScreen.kt:240-241：两个独立条件 OR。
    // firstVisibleItemIndex > 1 || firstVisibleItemScrollOffset > 24。
    // 去掉原先的 first===1 前置：first=0（成就卡仍可见但已滚过阈值）时也可能达到第二个条件。
    // 这里不再单看累加偏移：Spring 回弹后绝对位移无法可靠归零，会导致滚到顶悬浮条残留。
    const first = this.listFirstVisibleIndex;
    const shouldStick = first > 1 || this.listFirstVisibleScrollOffset > 24;
    if (!shouldStick) { return ''; }
    const date = this.currentVisibleDate();
    if (date.length === 0) { return ''; }
    if (this.displayMode === 0) {
      return `${appContainer().readRecord.formatFriendlyDate(date)} · ${this.formatRecordDuration(this.getSummaryDurationForDate(date))}`;
    }
    return appContainer().readRecord.formatFriendlyDate(date);
  }

  /** 首个可见项所属的日期：index 0 是「阅读总成就」卡，其后每个日期组占 1 个 header + N 个条目。 */
  private currentVisibleDate(): string {
    const keys = this.displayMode === 0 ? this.getSummaryDateKeys() : this.getDateKeys();
    const first = this.listFirstVisibleIndex;
    // first=0 是「阅读总成就」卡、first=1 是第一个日期头：两者都应取第一个日期。
    // 不加这个前置的话，循环条件 first>=1 对 first=0 全不成立，会落到末尾错取最后一个日期。
    if (first <= 1) { return keys.length > 0 ? keys[0] : ''; }
    let idx = 1;
    for (const key of keys) {
      const count = this.displayMode === 0
        ? this.getDistinctSummaryBooksForDate(key).length
        : this.getRecordsForDate(key).length;
      if (first >= idx && first <= idx + count) { return key; }
      idx += 1 + count;
    }
    return keys.length > 0 ? keys[keys.length - 1] : '';
  }

  private cycleDisplayMode(): void {
    // 上游 `ReadRecordScreen.kt:322` 发 SetDisplayMode；档位回写由 VM state sink 完成。
    const nextDisplay: ReadRecordDisplayMode =
      ((this.displayMode + 1) % 3) as ReadRecordDisplayMode;
    this.sendIntent(readRecordIntentSetDisplayMode(nextDisplay));
    // 切视图清选择（上游切 DisplayMode 时 selectedItemKeys=emptySet）
    this.clearSelection();
    // 列表数据整体替换，旧滚动偏移会残留；回顶并清掉，避免悬浮条误显。
    this.recordListScroller.scrollToIndex(0, false);
    this.listFirstVisibleIndex = 0;
    this.listFirstVisibleScrollOffset = 0;
    // 档位偏好仍要落盘（VM 的 SetDisplayMode 只重算状态，持久化是本地既有行为）。
    // 用 nextDisplay 而非 this.displayMode，不依赖 state sink 的同步回写时序。
    const context = this.hostContext();
    if (context !== undefined) {
      const mode = nextDisplay === 1 ? 'TIMELINE' : (nextDisplay === 2 ? 'LATEST' : 'AGGREGATE');
      appContainer().readRecord.setDisplayMode(context, mode);
    }
  }

  private getVisibleRecords(): ReadTimeRecord[] {
    const query = this.searchQuery.trim().toLocaleLowerCase();
    if (query.length === 0) { return this.records; }
    return this.records.filter((record: ReadTimeRecord) =>
      record.bookName.toLocaleLowerCase().includes(query) || record.bookAuthor.toLocaleLowerCase().includes(query));
  }

  private getDateKey(timestamp: number): string {
    return this.formatRecordDate(timestamp).substring(0, 10);
  }

  /** 汇总视图按跨午夜拆分后的自然日明细分组；搜索同时作用于明细表（对齐上游 searchDetails）。 */
  private getSummaryDateKeys(): string[] {
    const query = this.searchQuery.trim().toLocaleLowerCase();
    const keys: string[] = [];
    for (const detail of this.details) {
      if (query.length > 0 && !detail.bookName.toLocaleLowerCase().includes(query) &&
        !detail.bookAuthor.toLocaleLowerCase().includes(query)) { continue; }
      if (!keys.includes(detail.date)) { keys.push(detail.date); }
    }
    const ordered = keys.sort((left: string, right: string) => right.localeCompare(left));
    if (this.selectedDateKey.length > 0) {
      return ordered.filter((key: string) => key === this.selectedDateKey);
    }
    return ordered;
  }

  private getSummaryDetailsForDate(dateKey: string): ReadRecordDetail[] {
    const query = this.searchQuery.trim().toLocaleLowerCase();
    return this.details.filter((detail: ReadRecordDetail) => {
      if (detail.date !== dateKey) { return false; }
      if (query.length === 0) { return true; }
      return detail.bookName.toLocaleLowerCase().includes(query) ||
        detail.bookAuthor.toLocaleLowerCase().includes(query);
    });
  }

  private getDistinctSummaryBooksForDate(dateKey: string): ReadRecordDetail[] {
    const result: ReadRecordDetail[] = [];
    for (const detail of this.getSummaryDetailsForDate(dateKey)) {
      if (!result.some((item: ReadRecordDetail) =>
        item.bookName === detail.bookName && item.bookAuthor === detail.bookAuthor)) {
        result.push(detail);
      }
    }
    return result;
  }

  private getSummaryDurationForDate(dateKey: string): number {
    return this.getSummaryDetailsForDate(dateKey)
      .reduce((total: number, detail: ReadRecordDetail) => total + detail.readTime, 0);
  }

  private getSummaryBookDurationForDate(dateKey: string, bookName: string, bookAuthor: string): number {
    return this.getSummaryDetailsForDate(dateKey)
      .filter((detail: ReadRecordDetail) => detail.bookName === bookName && detail.bookAuthor === bookAuthor)
      .reduce((total: number, detail: ReadRecordDetail) => total + detail.readTime, 0);
  }

  /** 时间线仍按会话开始时间分日，单条跨午夜会话保持完整时长。 */
  private getDateKeys(): string[] {
    const keys: string[] = [];
    for (const record of this.getVisibleRecords()) {
      const key = this.getDateKey(record.startTime);
      if (!keys.includes(key)) { keys.push(key); }
    }
    const ordered = keys.sort((left: string, right: string) => right.localeCompare(left));
    if (this.selectedDateKey.length > 0) {
      return ordered.filter((key: string) => key === this.selectedDateKey);
    }
    return ordered;
  }

  /**
   * 时间线当天条目：先把 20 分钟内的连续会话合并（F9），再按开始时间倒序。
   * 合并条目的身份沿用该连续段首条原始记录，保证选择/删除能定位回原会话；
   * 显示时长用合并后的整段时长。日期分组仍按 startTime，先过滤当天再合并，天然不跨天。
   */
  private getRecordsForDate(dateKey: string): ReadTimeRecord[] {
    const originals = this.getVisibleRecords().filter((record: ReadTimeRecord) =>
      this.getDateKey(record.startTime) === dateKey);
    const sessions: ReadRecordSession[] = [];
    for (const record of originals) {
      const session: ReadRecordSession = {
        deviceId: '', bookName: record.bookName, bookAuthor: record.bookAuthor,
        bookUrl: record.bookId, startTime: record.startTime, endTime: record.endTime,
        chapterIndex: record.chapterIndex ?? 0
      };
      sessions.push(session);
    }
    // mergeContinuousSessions 要求输入按 startTime 升序；this.records 原是 endTime 倒序。
    sessions.sort((left: ReadRecordSession, right: ReadRecordSession) => left.startTime - right.startTime);
    const merged = appContainer().readRecord.mergeContinuousSessions(sessions);
    const result: ReadTimeRecord[] = [];
    for (const session of merged) {
      const first = originals.find((item: ReadTimeRecord) =>
        item.startTime === session.startTime && item.bookId === session.bookUrl);
      if (first === undefined) { continue; }
      const row: ReadTimeRecord = {
        id: first.id, bookId: first.bookId, bookName: first.bookName, bookAuthor: first.bookAuthor,
        startTime: first.startTime, endTime: first.endTime,
        durationMs: session.endTime - session.startTime,
        chapterIndex: first.chapterIndex
      };
      result.push(row);
    }
    return result.sort((left: ReadTimeRecord, right: ReadTimeRecord) => right.startTime - left.startTime);
  }

  /**
   * 章号文案。与上游 ReadRecordScreen 的 chapter_index_format 同口径，但本地固定用「第 N 章」，
   * 不去 chapters 表查真实标题：换过目录的书 chapterIndex 对不上当时的标题，查出来的标题反而是错的，
   * 而且每条记录查一次表，记录一多就是 N 次查询。
   *
   * chapterIndex 为 0 时按「未知」返回空串而不是「第 1 章」：0 是「第一章」与「未知」共用的值，
   * 本地没有别的信息能区分，宁可不说。
   */
  private chapterLabelOf(record: ReadTimeRecord): string {
    const index = record.chapterIndex ?? 0;
    return index > 0 ? `第 ${index + 1} 章` : '';
  }

  /** 「最后阅读 <日期> <时间>」一行；有章名时拼在后面，没有章名不留多余的分隔符。 */
  private latestReadLineOf(record: ReadTimeRecord): string {
    const timeText = `${appContainer().readRecord.formatFriendlyDate(this.getDateKey(record.endTime))} `
      + this.formatRecordDate(record.endTime).substring(11);
    const label = this.chapterLabelOf(record);
    return label.length > 0 ? `最后阅读 ${timeText} · ${label}` : `最后阅读 ${timeText}`;
  }

  private getDistinctBooks(records: ReadTimeRecord[]): ReadTimeRecord[] {
    const result: ReadTimeRecord[] = [];
    for (const record of records) {
      if (!result.some((item: ReadTimeRecord) => item.bookId === record.bookId)) { result.push(record); }
    }
    return result;
  }

  private getLatestRecords(): ReadTimeRecord[] {
    const ordered = [...this.getVisibleRecords()].sort((left: ReadTimeRecord, right: ReadTimeRecord) =>
      right.endTime - left.endTime);
    const filtered = this.selectedDateKey.length > 0
      ? ordered.filter((record: ReadTimeRecord) => this.getDateKey(record.startTime) === this.selectedDateKey)
      : ordered;
    return this.getDistinctBooks(filtered);
  }

  private getTotalDuration(records: ReadTimeRecord[]): number {
    return records.reduce((total: number, record: ReadTimeRecord) => total + record.durationMs, 0);
  }

  private getBookDuration(bookId: string, records: ReadTimeRecord[]): number {
    return this.getTotalDuration(records.filter((record: ReadTimeRecord) => record.bookId === bookId));
  }

  private getCalendarCells(): number[] {
    const today = new Date();
    const firstWeekday = new Date(today.getFullYear(), today.getMonth(), 1).getDay();
    const dayCount = new Date(today.getFullYear(), today.getMonth() + 1, 0).getDate();
    const days: number[] = [];
    for (let index = 0; index < 42; index++) {
      const day = index - firstWeekday + 1;
      days.push(day > 0 && day <= dayCount ? day : 0);
    }
    return days;
  }

  private getCalendarDayDuration(day: number): number {
    if (day <= 0) { return 0; }
    const today = new Date();
    const year = today.getFullYear();
    const month = (today.getMonth() + 1).toString().padStart(2, '0');
    const date = day.toString().padStart(2, '0');
    const dateKey = `${year}-${month}-${date}`;
    return this.details
      .filter((detail: ReadRecordDetail) => detail.date === dateKey)
      .reduce((total: number, detail: ReadRecordDetail) => total + detail.readTime, 0);
  }

  private getSummaryBookCount(): number {
    return this.summaries.length;
  }

  private getSummaryDuration(): number {
    return this.summaries.reduce((total: number, summary: ReadRecordSummary) => total + summary.readTime, 0);
  }

  /** 热力图按日次数：details 按 date 分组的个数，对应上游 dailyReadCounts。 */
  private buildDailyReadCounts(): Map<string, number> {
    const result = new Map<string, number>();
    for (const detail of this.details) {
      result.set(detail.date, (result.get(detail.date) ?? 0) + 1);
    }
    return result;
  }

  /** 热力图按日时长：details 按 date 累加 readTime，对应上游 dailyReadTimes。 */
  private buildDailyReadTimes(): Map<string, number> {
    const result = new Map<string, number>();
    for (const detail of this.details) {
      result.set(detail.date, (result.get(detail.date) ?? 0) + detail.readTime);
    }
    return result;
  }

  /** 汇总条目 key：类型 + 书名 + 作者 + 日期（分隔符用上游 selectionKey 的空字符）。 */
  private aggregateKey(detail: ReadRecordDetail, dateKey: string): string {
    return `D\u0000${detail.bookName}\u0000${detail.bookAuthor}\u0000${dateKey}`;
  }

  /** 时间线条目 key：类型 + 书名 + 作者 + 起止时间。 */
  private timelineKey(record: ReadTimeRecord): string {
    return `T\u0000${record.bookName}\u0000${record.bookAuthor}\u0000${record.startTime}\u0000${record.endTime}`;
  }

  /** 最后阅读条目 key：类型 + 书名 + 作者。 */
  private latestKey(record: ReadTimeRecord): string {
    return `L\u0000${record.bookName}\u0000${record.bookAuthor}`;
  }

  private isInSelectionMode(): boolean {
    return this.selectedKeys.size > 0;
  }

  private clearSelection(): void {
    this.selectedKeys = new Set<string>();
  }

  /** 长按单条：进入选择模式并选中该条，对应上游 onEnterSelection。 */
  private enterSelectionWith(key: string): void {
    const next = new Set<string>(this.selectedKeys);
    next.add(key);
    this.selectedKeys = next;
  }

  /** 选择模式下单击条目切换选中。 */
  private toggleSelectionKey(key: string): void {
    const next = new Set<string>(this.selectedKeys);
    if (next.has(key)) { next.delete(key); } else { next.add(key); }
    this.selectedKeys = next;
  }

  /** 顶栏返回：优先退选择模式，对应上游 BackHandler(enabled = inSelectionMode)。 */
  private handleReadRecordBack(): void {
    if (this.isInSelectionMode()) { this.clearSelection(); return; }
    this.onBack();
  }

  /**
   * 侧滑露出的删除块。上游 SwipeRevealVerticalInset = 3vp（上下内缩）、
   * SwipeRevealEdgeInset = 8vp、SwipeRevealCornerRadius = 16vp。
   * 注意 actionAreaDistance 保持 SDK 默认 56vp，对应上游 60% 触发阈值。
   */
  @Builder
  private swipeDeleteAction(onTrigger: () => void) {
    Row() {
      AppGlyph({ name: 'delete', glyphSize: 24, tint: '#FFFFFF' })
    }
    .width(72).height('100%')
    .justifyContent(FlexAlign.Center)
    .margin({ top: 3, bottom: 3, left: 8, right: 8 })
    .backgroundColor('#D95656')
    .borderRadius(16)
    .onClick(() => onTrigger())
    .accessibilityText(Strings.get('del_read_record'))
  }

  /** 最后阅读视图右滑（end 侧）露出的合并块：上游 primary 底 + Merge 图标。 */
  @Builder
  private swipeMergeAction(onTrigger: () => void) {
    Row() {
      AppGlyph({ name: 'profileCheck', glyphSize: 24, tint: '#FFFFFF' })
    }
    .width(72).height('100%')
    .justifyContent(FlexAlign.Center)
    .margin({ top: 3, bottom: 3, left: 8, right: 8 })
    .backgroundColor(this.themeColorAccent)
    .borderRadius(16)
    .onClick(() => onTrigger())
    .accessibilityText(Strings.get('a11y_merge_same_name_read_records'))
  }

  /**
   * 侧滑单条删除：把这一条塞进选择集，再走同一套确认与执行链路。
   * 不新写删除逻辑——performDeleteSelected 已经按 key 前缀分派到三条删除 SQL。
   */
  private requestDeleteOne(key: string): void {
    this.selectedKeys = new Set<string>([key]);
    this.requestDeleteSelected();
  }

  /** 侧滑时间线会话：文案是「删时段」而不是「删一条记录」。 */
  private requestDeletePeriod(key: string): void {
    this.selectedKeys = new Set<string>([key]);
    this.deleteConfirmKind = 0;
    if (this.skipDeleteConfirmForPage || this.skipDeleteConfirm) {
      this.performDeleteSelected();
      return;
    }
    this.skipDeleteConfirmPageDraft = false;
    this.skipDeleteConfirmLongTermDraft = false;
    this.showDeleteConfirm = true;
  }

  /** 点顶栏删除按钮：按选中条数分档，已勾不再提醒就直接删，否则弹两档确认。 */
  private requestDeleteSelected(): void {
    if (!this.isInSelectionMode()) { return; }
    // 多选批量按条数分档；单条侧滑时 selectedKeys 也只有 1 条，走 else 分支文案。
    this.deleteConfirmKind = this.selectedKeys.size;
    if (this.skipDeleteConfirmForPage || this.skipDeleteConfirm) {
      this.performDeleteSelected();
      return;
    }
    this.skipDeleteConfirmPageDraft = false;
    this.skipDeleteConfirmLongTermDraft = false;
    this.showDeleteConfirm = true;
  }

  /** 确认框点删除：应用两档，长期档写 preferences，然后逐条删。 */
  private confirmDeleteSelected(): void {
    this.showDeleteConfirm = false;
    this.skipDeleteConfirmForPage = this.skipDeleteConfirmPageDraft || this.skipDeleteConfirmLongTermDraft;
    if (this.skipDeleteConfirmLongTermDraft) {
      // 长期档写 preferences 走 VM（对齐上游 SetSkipDeleteConfirm），回写由 state sink 完成。
      this.sendIntent(readRecordIntentSetSkipDeleteConfirm(true));
    }
    this.performDeleteSelected();
  }

  /**
   * 逐条按 key 前缀分派三条删除 Intent（对齐上游 `deleteSelection` :774-785）。
   * 写库、重读四表、发「已删除」effect 都在 VM 里；这里只负责把展示态的 key 翻译成 intent 目标。
   */
  private performDeleteSelected(): void {
    const keys: string[] = [];
    this.selectedKeys.forEach((key: string) => keys.push(key));
    for (const key of keys) {
      const parts = key.split('\u0000');
      if (parts[0] === 'D') {
        const hit = this.details.find((item: ReadRecordDetail) =>
          item.bookName === parts[1] && item.bookAuthor === parts[2] && item.date === parts[3]);
        if (hit !== undefined) { this.sendIntent(readRecordIntentDeleteDetail(hit)); }
      } else if (parts[0] === 'T') {
        const startTime = Number(parts[3]);
        const endTime = Number(parts[4]);
        const hit = this.records.find((item: ReadTimeRecord) =>
          item.bookName === parts[1] && item.bookAuthor === parts[2] &&
          item.startTime === startTime && item.endTime === endTime);
        if (hit !== undefined) {
          const session: ReadRecordSession = {
            deviceId: '', bookName: parts[1], bookAuthor: parts[2], bookUrl: hit.bookId,
            startTime: startTime, endTime: endTime, chapterIndex: 0
          };
          this.sendIntent(readRecordIntentDeleteSession(session));
        }
      } else if (parts[0] === 'L') {
        const hit = this.summaries.find((item: ReadRecordSummary) =>
          item.bookName === parts[1] && item.bookAuthor === parts[2]);
        if (hit !== undefined) { this.sendIntent(readRecordIntentDeleteRecord(hit)); }
      }
    }
    this.clearSelection();
    // Index 侧三表也给总览页供数，VM 只刷自己这页，这里仍通知宿主重读一次。
    this.onRecordsChanged();
  }

  /** 动作单「恢复删除确认」：把长期档与临时档都清掉（上游 RestoreDeleteConfirmation）。 */
  private restoreDeleteConfirm(): void {
    this.sendIntent(readRecordIntentRestoreDeleteConfirmation());
    this.skipDeleteConfirm = false;
    this.skipDeleteConfirmForPage = false;
    this.showActionsSheet = false;
    // 「已恢复删除确认」提示由 VM 的 Effect 发出，页面不再重复弹。
  }

  /** 打开合并对话框：以最后阅读视图点中的那条为目标取候选。 */
  private async openMergeSheetForRecord(record: ReadTimeRecord): Promise<void> {
    let target: ReadRecordSummary | undefined = this.summaries.find((item: ReadRecordSummary) =>
      item.bookName === record.bookName && item.bookAuthor === record.bookAuthor);
    if (target === undefined) {
      target = {
        deviceId: '', bookName: record.bookName, bookAuthor: record.bookAuthor,
        readTime: 0, lastRead: 0
      };
    }
    // 候选查询走 VM 的 getMergeCandidates（对齐上游 loadBookCover/loadMergeCandidates 注入）。
    const candidates = await this.rrModel?.getMergeCandidates(target) ?? [];
    this.mergeTarget = target;
    this.mergeCandidates = candidates;
    // 默认预选所有同名候选（上游 mergeDialogData 初始 selectedMergeKeys）：
    // 这些正是最该合并的同名不同作者条目。
    this.mergeSelectedKeys = new Set<string>(
      candidates
        .filter((item: ReadRecordSummary) => item.bookName === record.bookName)
        .map((item: ReadRecordSummary) => this.mergeCandidateKey(item))
    );
    this.mergeSearchQuery = '';
    this.showActionsSheet = false;
    this.showMergeSheet = true;
  }

  private mergeCandidateKey(item: ReadRecordSummary): string {
    return `${item.bookName}\u0000${item.bookAuthor}`;
  }

  private getFilteredMergeCandidates(): ReadRecordSummary[] {
    const query = this.mergeSearchQuery.trim();
    if (query.length === 0) { return this.mergeCandidates; }
    return this.mergeCandidates.filter((item: ReadRecordSummary) =>
      item.bookName.includes(query) || item.bookAuthor.includes(query));
  }

  private toggleMergeCandidate(key: string): void {
    const next = new Set<string>(this.mergeSelectedKeys);
    if (next.has(key)) { next.delete(key); } else { next.add(key); }
    this.mergeSelectedKeys = next;
  }

  /** 确认合并：发 MergeRecords Intent（写库/重读/提示都在 VM），再通知 Index 重读三表。 */
  private confirmMerge(): void {
    const target = this.mergeTarget;
    if (target === undefined) { return; }
    const sources = this.mergeCandidates.filter((item: ReadRecordSummary) =>
      this.mergeSelectedKeys.has(this.mergeCandidateKey(item)));
    if (sources.length === 0) { return; }
    this.sendIntent(readRecordIntentMergeRecords(target, sources));
    this.showMergeSheet = false;
    this.mergeTarget = undefined;
    this.onRecordsChanged();
  }

  /** 清除归属决定：清掉 openBook 时「合并还是保留」记住的选择。 */
  private clearAliasDecisions(): void {
    const context = this.hostContext();
    if (context !== undefined) { appContainer().readRecord.clearAliasDecisions(context); }
    this.showActionsSheet = false;
    this.onUnavailableAction('已清除归属决定');
  }

  private formatRecordDuration(durationMs: number): string {
    return appContainer().readRecord.formatDuration(durationMs);
  }

  private formatRecordDate(timestamp: number): string {
    const date = new Date(timestamp);
    const month = (date.getMonth() + 1).toString().padStart(2, '0');
    const day = date.getDate().toString().padStart(2, '0');
    const hour = date.getHours().toString().padStart(2, '0');
    const minute = date.getMinutes().toString().padStart(2, '0');
    return `${date.getFullYear()}-${month}-${day} ${hour}:${minute}`;
  }

  /** 取宿主 Ability 上下文，拿不到就提示并返回 undefined。 */
  private hostContext(): Context | undefined {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.onUnavailableAction('无法获取应用上下文，操作未执行');
    }
    return context;
  }

  /** 启用/停用阅读记录总开关（上游 SetEnabled）；写库走 VM，开关态由 state sink 回写。 */
  private toggleRecordEnabled(): void {
    const enabled = !this.recordEnabled;
    this.sendIntent(readRecordIntentSetEnabled(enabled));
    this.onUnavailableAction(enabled ? '已启用阅读记录，之后会继续记账' : '已停用阅读记录，期间不再记账');
  }

  /** 修复报告对话框，形态照上游 `ReadRecordScreen.kt:500-514` 的 AppAlertDialog。 */
  @Builder
  RepairReportDialog() {
    AppAlertDialog({
      title: Strings.get('read_record_repair_title'),
      text: this.repairReportText,
      confirmText: '确认',
      // 上游没传 dismissText，`onDismiss = null`，不画取消按钮。
      showDismiss: false,
      onConfirm: () => { this.closeRepairReportDialog(); },
      onDismiss: () => { this.closeRepairReportDialog(); }
    })
  }

  private openRepairReportDialog(text: string): void {
    this.repairReportText = text;
    if (this.repairReportDialogId >= 0) { return; }
    this.repairReportDialogBuilder = (): void => { this.RepairReportDialog(); };
    this.getUIContext().getPromptAction().openCustomDialog({
      builder: this.repairReportDialogBuilder,
      autoCancel: true,
      alignment: DialogAlignment.Center,
      onWillDismiss: () => {
        this.repairReportDialogId = -1;
        this.repairReportText = '';
      }
    }).then((dialogId: number) => {
      this.repairReportDialogId = dialogId;
    }).catch((error: Error) => {
      console.warn('打开修复报告对话框失败:', error);
      this.repairReportText = '';
    });
  }

  private closeRepairReportDialog(): void {
    if (this.repairReportDialogId >= 0) {
      // closeCustomDialog 声明会抛异常（对话框已被系统回收时抛 100001），显式处理：
      // 关一个已经不存在的对话框对用户没有可感知后果。
      try {
        this.getUIContext().getPromptAction().closeCustomDialog(this.repairReportDialogId);
      } catch (error) {
        console.warn('关闭修复报告对话框失败:', error);
      }
      this.repairReportDialogId = -1;
    }
    this.repairReportText = '';
  }

  /**
   * 扫描重复/异常记录（上游 ScanRepair）。
   * 报告文本由 VM 格式化后放进 UiState.repairReport，弹窗统一在 state sink 里触发。
   */
  private runScanIssues(): void {
    this.sendIntent(readRecordIntentScanRepair());
  }

  /**
   * 修复重复记录与身份写法（上游 RepairDatabase），并按会话重算明细与汇总。
   * 报告弹窗走 state sink；Index 侧三表也要重读，供返回后的总览页使用。
   */
  private runRepair(): void {
    this.sendIntent(readRecordIntentRepairDatabase());
    this.onRecordsChanged();
  }

  /** 清空全部本地阅读记录（含当前未落库的会话），有确认面板。 */
  private requestClearAll(): void {
    if (this.records.length === 0 && !this.recordEnabled) {
      this.onUnavailableAction('当前没有可清空的阅读记录');
      return;
    }
    if (this.records.length === 0) {
      this.onUnavailableAction('当前没有可清空的阅读记录');
      return;
    }
    this.showClearConfirm = true;
  }

  /** 清空走 ClearRecords Intent（写库/重读/提示都在 VM）。 */
  private confirmClearAll(): void {
    this.showClearConfirm = false;
    this.sendIntent(readRecordIntentClearRecords());
    this.onRecordsChanged();
  }

  @Builder
  private ReadRecordEmptyMessage(message: string) {
    Column() {
      Text(BOOKMARK_EMPTY_FACES[this.emptyFaceIndex]).fontSize(HEADLINE_LARGE).fontColor(this.themeColorTextPrimary)
        .textAlign(TextAlign.Center).onClick(() => {
          this.emptyFaceIndex = Math.floor(Math.random() * BOOKMARK_EMPTY_FACES.length);
        })
      Text(message).fontSize(LABEL_LARGE).fontColor(this.themeColorTextSecondary).textAlign(TextAlign.Center).maxLines(2).margin({ top: 2 })
    }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
      .padding({ left: 16, right: 16 })
  }

  /** 顶栏左侧：多选态清空选择、否则返回，逻辑已在 handleReadRecordBack 里，直接复用。 */
  @Builder
  private topNavSlot() {
    // @BuilderParam 必须箭头包一层：直接传方法引用会把 builder 的 this 重绑到 AppTopBar，
    // 导致 this.handleReadRecordBack 为 undefined，点返回即崩。
    TopBarBackButton({ onSelect: () => this.handleReadRecordBack() })
  }

  /** 顶栏动作区：多选态只有删除，否则显示模式切换 + 搜索 + 更多。 */
  @Builder
  private topActions() {
    if (this.isInSelectionMode()) {
      // 上游 `ReadRecordScreen.kt:289-302`：多选态顶栏只有删除，文案取 `R.string.delete_selected`。
      TopBarButton({
        icon: 'delete',
        showDivider: false,
        accessibilityLabel: Strings.get('delete_selected'),
        onSelect: () => this.requestDeleteSelected()
      })
    } else {
      // 图标按当前视图取：汇总→时间线、时间线→时钟、最后阅读→列表。
      // 文案随图标走，上游 `ReadRecordScreen.kt:305-330` 按 displayMode 三态各给一条：
      // AGGREGATE 用 `a11y_switch_to_timeline_view`、TIMELINE 用 `a11y_switch_to_latest_view`、
      // LATEST 用 `a11y_switch_to_aggregate_view`。
      TopBarButton({
        icon: this.displayMode === 0 ? 'profileTimeline' : (this.displayMode === 1 ? 'clock' : 'list'),
        showDivider: false,
        accessibilityLabel: this.displayMode === 0 ? '切换到时间线视图'
          : (this.displayMode === 1 ? '切换到最后阅读视图' : '切换到汇总视图'),
        onSelect: () => this.cycleDisplayMode()
      })
      // 上游 `ReadRecordScreen.kt:328-331` 搜索取 `R.string.search`。
      TopBarButton({
        icon: 'search',
        accessibilityLabel: '搜索',
        onSelect: () => {
          this.showSearch = !this.showSearch;
          if (!this.showSearch) { this.sendIntent(readRecordIntentSearch('')); }
        }
      })
      // 上游 `ReadRecordScreen.kt:333-336` 溢出取 `R.string.more_actions`（不是 `more_menu`）。
      TopBarButton({
        icon: 'more',
        accessibilityLabel: Strings.get('more_actions'),
        onSelect: () => this.showActionsSheet = true
      })
    }
  }

  build() {
    Column() {
      // 顶栏：统一用 AppTopBar，与书架页/设置页同款。
      // 不要再在外面包 margin 让出 appTopInset——AppTopBar 自己读 @StorageProp('appTopInset')
      // 并把它加进高度（components/TopBar.ets:189-190），外面再让一次会双倍留白。
      AppTopBar({
        title: this.isInSelectionMode() ? `已选 ${this.selectedKeys.size} 项` : Strings.get('read_record'),
        subtitle: this.isInSelectionMode() ? '点按项目选择，返回退出' : this.getModeLabel(),
        collapsed: false,
        hasNavigation: true,
        navigationIcon: () => { this.topNavSlot() },
        actions: () => { this.topActions() }
      })

      if (this.showSearch) {
        Row() {
          AppGlyph({ name: 'search', glyphSize: 16, tint: '#C5C7D0' }).margin({ right: 8 })
          TextInput({ placeholder: '搜索', text: this.searchQuery })
            .fontSize(TITLE_SMALL).fontColor(this.themeColorTextSecondary).placeholderColor(this.themeColorTextTertiary)
            .backgroundColor(Color.Transparent).layoutWeight(1)
            .id('my_read_record_search')
            .onAppear(() => focusControl.requestFocus('my_read_record_search'))
            .onChange((value: string) => this.sendIntent(readRecordIntentSearch(value)))
        }.width('calc(100% - 32vp)').height(48).padding({ left: 14, right: 14 })
          .margin({ left: 16, right: 16, top: 8, bottom: 4 }).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary)).borderRadius(24)
          .transition(TransitionEffect.OPACITY.animation({ duration: DURATION_FADE, curve: Curve.EaseInOut }))
      }

      if (this.selectedDateKey.length > 0) {
        Row() {
          Text(`只看 ${appContainer().readRecord.formatFriendlyDate(this.selectedDateKey)} 的记录`)
            .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextSecondary).layoutWeight(1)
          Text(Strings.get('view_all')).fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
            .onClick(() => { this.sendIntent(readRecordIntentSelectDate('')); })
        }.width('calc(100% - 32vp)').padding({ left: 14, right: 14, top: 10, bottom: 10 })
          .margin({ left: 16, right: 16, top: 8 })
          .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary))
          .borderRadius(12)
      }

      if (this.getVisibleRecords().length === 0) {
        this.ReadRecordEmptyMessage(this.records.length === 0 ? '没有阅读记录' : '没有匹配的阅读记录')
      } else {
        // 用 List + ListItemGroup 实现日期头吸顶（StickyStyle.Header），替换原来的
        // Scroll + Column + 三层 ForEach：后者一次渲染全部条目，既没有 sticky，条目多了也掉帧。
        // Stack 让悬浮日期条盖在列表左上角；它自己占满剩余高度，List 再填满 Stack。
        Stack({ alignContent: Alignment.TopStart }) {
          List({ scroller: this.recordListScroller }) {
            // 「阅读总成就」不是日期分组，用普通 ListItem 平铺在最前面。
            ListItem() {
              Column() {
                Text('阅读总成就').fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
                Row() {
                  Text(`${this.getSummaryBookCount()} 本书`).fontSize(HEADLINE_SMALL).fontColor(this.themeColorAccent)
                  Blank()
                  Text(this.formatRecordDuration(this.getSummaryDuration()))
                    .fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextSecondary)
                }.width('100%').margin({ top: 12 })
              }.width('calc(100% - 32vp)').padding(16).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary)).borderRadius(16)
                .margin({ left: 16, right: 16, bottom: 10 }).onClick(() => this.showCalendarSheet = true)
            }
            if (this.displayMode === 0) {
              // 汇总视图：每个自然日一个 ListItemGroup，日期行作为 header 参与吸顶。
              ForEach(this.getSummaryDateKeys(), (dateKey: string) => {
                ListItemGroup({ header: this.dateHeaderBuilder(dateKey, this.formatRecordDuration(this.getSummaryDurationForDate(dateKey))) }) {
                  ForEach(this.getDistinctSummaryBooksForDate(dateKey), (detail: ReadRecordDetail) => {
                    if (this.isInSelectionMode()) {
                      ListItem() {
                        Row() {
                          // 行首封面：上游 ReadRecordItem（ReadRecordScreen.kt:1408）是 44dp 宽、5:7 的 CoilBookCover。
                          BookCover({
                            book: this.bookForRecord(detail.bookName, detail.bookAuthor),
                            displayWidth: 44,
                            displayHeight: 62,
                            cornerRadius: 4,
                            locked: this.isRecordLocked(detail.bookName, detail.bookAuthor)
                          }).margin({ right: this.isInSelectionMode() ? 8 : 16 })
                          Column() {
                            // 锁定行书名/作者/时长一律空串（上游只留模糊封面，不留占位条与「已隐藏」字样）。
                            Text(this.isRecordLocked(detail.bookName, detail.bookAuthor) ? '' : detail.bookName)
                              .fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
                            Text(this.isRecordLocked(detail.bookName, detail.bookAuthor) ? '' : detail.bookAuthor)
                              .fontSize(BODY_SMALL).fontColor(this.themeColorTextTertiary).margin({ top: 3 })
                          }.alignItems(HorizontalAlign.Start).layoutWeight(1)
                          Text(this.isRecordLocked(detail.bookName, detail.bookAuthor) ? ''
                            : this.formatRecordDuration(this.getSummaryBookDurationForDate(dateKey, detail.bookName, detail.bookAuthor)))
                            .fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
                        }.width('100%').padding({ left: 16, right: 16, top: 12, bottom: 12 })
                          .border({ width: { top: 1 }, color: this.themeColorSurfacePrimary })
                          .backgroundColor(this.selectedKeys.has(this.aggregateKey(detail, dateKey)) ? '#48577D' : Color.Transparent)
                          .onClick(() => {
                            if (this.isRecordLocked(detail.bookName, detail.bookAuthor)) {
                              this.onOpenBook(detail.bookName, detail.bookAuthor);
                              return;
                            }
                            if (this.isInSelectionMode()) {
                              this.toggleSelectionKey(this.aggregateKey(detail, dateKey));
                            } else {
                              this.onOpenBook(detail.bookName, detail.bookAuthor);
                            }
                          })
                          .gesture(LongPressGesture({ duration: 500 }).onAction(() => {
                            // 锁定行不进多选（上游 ReadRecordItem：锁定态 onLongClick = onClick）
                            if (this.isRecordLocked(detail.bookName, detail.bookAuthor)) { return; }
                            this.enterSelectionWith(this.aggregateKey(detail, dateKey));
                          }))
                      }
                    } else {
                      ListItem() {
                        Row() {
                          // 行首封面：上游 ReadRecordItem（ReadRecordScreen.kt:1408）是 44dp 宽、5:7 的 CoilBookCover。
                          BookCover({
                            book: this.bookForRecord(detail.bookName, detail.bookAuthor),
                            displayWidth: 44,
                            displayHeight: 62,
                            cornerRadius: 4,
                            locked: this.isRecordLocked(detail.bookName, detail.bookAuthor)
                          }).margin({ right: this.isInSelectionMode() ? 8 : 16 })
                          Column() {
                            // 锁定行书名/作者/时长一律空串（上游只留模糊封面，不留占位条与「已隐藏」字样）。
                            Text(this.isRecordLocked(detail.bookName, detail.bookAuthor) ? '' : detail.bookName)
                              .fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
                            Text(this.isRecordLocked(detail.bookName, detail.bookAuthor) ? '' : detail.bookAuthor)
                              .fontSize(BODY_SMALL).fontColor(this.themeColorTextTertiary).margin({ top: 3 })
                          }.alignItems(HorizontalAlign.Start).layoutWeight(1)
                          Text(this.isRecordLocked(detail.bookName, detail.bookAuthor) ? ''
                            : this.formatRecordDuration(this.getSummaryBookDurationForDate(dateKey, detail.bookName, detail.bookAuthor)))
                            .fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
                        }.width('100%').padding({ left: 16, right: 16, top: 12, bottom: 12 })
                          .border({ width: { top: 1 }, color: this.themeColorSurfacePrimary })
                          .backgroundColor(this.selectedKeys.has(this.aggregateKey(detail, dateKey)) ? '#48577D' : Color.Transparent)
                          .onClick(() => {
                            if (this.isRecordLocked(detail.bookName, detail.bookAuthor)) {
                              this.onOpenBook(detail.bookName, detail.bookAuthor);
                              return;
                            }
                            if (this.isInSelectionMode()) {
                              this.toggleSelectionKey(this.aggregateKey(detail, dateKey));
                            } else {
                              this.onOpenBook(detail.bookName, detail.bookAuthor);
                            }
                          })
                          .gesture(LongPressGesture({ duration: 500 }).onAction(() => {
                            // 锁定行不进多选（上游 ReadRecordItem：锁定态 onLongClick = onClick）
                            if (this.isRecordLocked(detail.bookName, detail.bookAuthor)) { return; }
                            this.enterSelectionWith(this.aggregateKey(detail, dateKey));
                          }))
                      }
                      .swipeAction({
                        start: { builder: () => { this.swipeDeleteAction(() => this.requestDeleteOne(this.aggregateKey(detail, dateKey))) } }
                      })
                    }
                  }, (detail: ReadRecordDetail) =>
                    `${dateKey}-${detail.bookName}-${detail.bookAuthor}-${this.selectedKeys.has(this.aggregateKey(detail, dateKey))}-${this.isRecordLocked(detail.bookName, detail.bookAuthor)}`)
                }.width('calc(100% - 32vp)').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary)).borderRadius(12)
                  .margin({ left: 16, right: 16, bottom: 8 })
              }, (dateKey: string) => dateKey)
            } else if (this.displayMode === 1) {
              // 时间线视图：同样按日期分组吸顶，header 只有日期、不带时长（对齐上游 timeline_header）。
              ForEach(this.getDateKeys(), (dateKey: string) => {
                ListItemGroup({ header: this.dateHeaderBuilder(dateKey, '') }) {
                  ForEach(this.getRecordsForDate(dateKey), (record: ReadTimeRecord) => {
                    if (this.isInSelectionMode()) {
                      ListItem() {
                        Row() {
                          Text(this.formatRecordDate(record.startTime).substring(11)).fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
                            .width(56)
                          // 行首封面：上游 TimelineSessionItem（ReadRecordScreen.kt:1254）同为 44dp 宽 5:7。
                          BookCover({
                            book: this.bookForRecord(record.bookName, record.bookAuthor),
                            displayWidth: 44,
                            displayHeight: 62,
                            cornerRadius: 4,
                            locked: this.isRecordLocked(record.bookName, record.bookAuthor)
                          }).margin({ right: this.isInSelectionMode() ? 8 : 16 })
                          Column() {
                            // 锁定行书名/作者/章号一律空串，只留封面上的「已加密」蒙层。
                            Text(this.isRecordLocked(record.bookName, record.bookAuthor) ? '' : record.bookName)
                              .fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
                            Text(this.isRecordLocked(record.bookName, record.bookAuthor) ? '' : record.bookAuthor)
                              .fontSize(BODY_SMALL).fontColor(this.themeColorTextTertiary).margin({ top: 3 })
                            if (!this.isRecordLocked(record.bookName, record.bookAuthor) && this.chapterLabelOf(record).length > 0) {
                              Text(this.chapterLabelOf(record)).fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary).margin({ top: 2 })
                            }
                          }.alignItems(HorizontalAlign.Start).layoutWeight(1)
                          Text(this.isRecordLocked(record.bookName, record.bookAuthor) ? ''
                            : this.formatRecordDuration(record.durationMs)).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextSecondary)
                        }.width('100%').padding({ left: 16, right: 16, top: 12, bottom: 12 })
                          .border({ width: { top: 1 }, color: this.themeColorSurfacePrimary })
                          .backgroundColor(this.selectedKeys.has(this.timelineKey(record)) ? '#48577D' : Color.Transparent)
                          .onClick(() => {
                            if (this.isRecordLocked(record.bookName, record.bookAuthor)) {
                              this.onOpenBook(record.bookName, record.bookAuthor);
                              return;
                            }
                            if (this.isInSelectionMode()) {
                              this.toggleSelectionKey(this.timelineKey(record));
                            } else {
                              this.onOpenBook(record.bookName, record.bookAuthor);
                            }
                          })
                          .gesture(LongPressGesture({ duration: 500 }).onAction(() => {
                            this.enterSelectionWith(this.timelineKey(record));
                          }))
                      }
                    } else {
                      ListItem() {
                        Row() {
                          Text(this.formatRecordDate(record.startTime).substring(11)).fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
                            .width(56)
                          // 行首封面：上游 TimelineSessionItem（ReadRecordScreen.kt:1254）同为 44dp 宽 5:7。
                          BookCover({
                            book: this.bookForRecord(record.bookName, record.bookAuthor),
                            displayWidth: 44,
                            displayHeight: 62,
                            cornerRadius: 4,
                            locked: this.isRecordLocked(record.bookName, record.bookAuthor)
                          }).margin({ right: this.isInSelectionMode() ? 8 : 16 })
                          Column() {
                            // 锁定行书名/作者/章号一律空串，只留封面上的「已加密」蒙层。
                            Text(this.isRecordLocked(record.bookName, record.bookAuthor) ? '' : record.bookName)
                              .fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
                            Text(this.isRecordLocked(record.bookName, record.bookAuthor) ? '' : record.bookAuthor)
                              .fontSize(BODY_SMALL).fontColor(this.themeColorTextTertiary).margin({ top: 3 })
                            if (!this.isRecordLocked(record.bookName, record.bookAuthor) && this.chapterLabelOf(record).length > 0) {
                              Text(this.chapterLabelOf(record)).fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary).margin({ top: 2 })
                            }
                          }.alignItems(HorizontalAlign.Start).layoutWeight(1)
                          Text(this.isRecordLocked(record.bookName, record.bookAuthor) ? ''
                            : this.formatRecordDuration(record.durationMs)).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextSecondary)
                        }.width('100%').padding({ left: 16, right: 16, top: 12, bottom: 12 })
                          .border({ width: { top: 1 }, color: this.themeColorSurfacePrimary })
                          .backgroundColor(this.selectedKeys.has(this.timelineKey(record)) ? '#48577D' : Color.Transparent)
                          .onClick(() => {
                            if (this.isRecordLocked(record.bookName, record.bookAuthor)) {
                              this.onOpenBook(record.bookName, record.bookAuthor);
                              return;
                            }
                            if (this.isInSelectionMode()) {
                              this.toggleSelectionKey(this.timelineKey(record));
                            } else {
                              this.onOpenBook(record.bookName, record.bookAuthor);
                            }
                          })
                          .gesture(LongPressGesture({ duration: 500 }).onAction(() => {
                            this.enterSelectionWith(this.timelineKey(record));
                          }))
                      }
                      .swipeAction({
                        start: { builder: () => { this.swipeDeleteAction(() => this.requestDeletePeriod(this.timelineKey(record))) } }
                      })
                    }
                  }, (record: ReadTimeRecord) => `${record.id}-${this.selectedKeys.has(this.timelineKey(record))}`)
                }.width('calc(100% - 32vp)').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary)).borderRadius(12)
                  .margin({ left: 16, right: 16, bottom: 8 })
              }, (dateKey: string) => dateKey)
            } else {
              // 最后阅读视图：上游是普通 items(...) 平铺，没有日期分组，
              // 所以这里不用 ListItemGroup、不参与吸顶（StickyStyle.Header 只对 group 的 header 生效）。
              ForEach(this.getLatestRecords(), (record: ReadTimeRecord) => {
                if (this.isInSelectionMode()) {
                  ListItem() {
                    Column() {
                      Row() {
                        // 行首封面：上游 LatestReadItem（ReadRecordScreen.kt:1143）同为 44dp 宽 5:7。
                        BookCover({
                          book: this.bookForRecord(record.bookName, record.bookAuthor),
                          displayWidth: 44,
                          displayHeight: 62,
                          cornerRadius: 4,
                          locked: this.isRecordLocked(record.bookName, record.bookAuthor)
                        }).margin({ right: this.isInSelectionMode() ? 8 : 16 })
                        Column() {
                          // 锁定行只留封面上的「已加密」蒙层，行内文字区一律空白。
                          Text(this.isRecordLocked(record.bookName, record.bookAuthor) ? '' : record.bookName)
                            .fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
                          Text(this.isRecordLocked(record.bookName, record.bookAuthor) ? '' : record.bookAuthor)
                            .fontSize(BODY_SMALL).fontColor(this.themeColorTextTertiary).margin({ top: 4 })
                        }.alignItems(HorizontalAlign.Start).layoutWeight(1)
                        Text(this.isRecordLocked(record.bookName, record.bookAuthor) ? ''
                          : this.formatRecordDuration(this.getBookDuration(record.bookId, this.records)))
                          .fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
                        // 「合并」是行内文字，锁定态一并隐去。
                        if (!this.isRecordLocked(record.bookName, record.bookAuthor)) {
                          Text('合并').fontSize(BODY_SMALL).fontColor(this.themeColorAccent)
                            .padding({ left: 10, right: 2 })
                            .onClick(() => { this.openMergeSheetForRecord(record); })
                        }
                      }.width('100%')
                      Text(this.isRecordLocked(record.bookName, record.bookAuthor) ? '' : this.latestReadLineOf(record))
                        .fontSize(BODY_SMALL).fontColor(this.themeColorTextTertiary).width('100%').margin({ top: 10 })
                    }.width('calc(100% - 32vp)').padding(16).backgroundColor(this.selectedKeys.has(this.latestKey(record)) ? '#48577D' : (this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary))).borderRadius(14)
                      .margin({ left: 16, right: 16, bottom: 8 })
                      .onClick(() => {
                        if (this.isRecordLocked(record.bookName, record.bookAuthor)) {
                          this.onOpenBook(record.bookName, record.bookAuthor);
                          return;
                        }
                        if (this.isInSelectionMode()) {
                          this.toggleSelectionKey(this.latestKey(record));
                        } else {
                          this.onOpenBook(record.bookName, record.bookAuthor);
                        }
                      })
                      .gesture(LongPressGesture({ duration: 500 }).onAction(() => {
                        // 锁定行不进多选（上游 ReadRecordItem：锁定态 onLongClick = onClick）
                        if (this.isRecordLocked(record.bookName, record.bookAuthor)) { return; }
                        this.enterSelectionWith(this.latestKey(record));
                      }))
                  }
                } else {
                  ListItem() {
                    Column() {
                      Row() {
                        // 行首封面：上游 LatestReadItem（ReadRecordScreen.kt:1143）同为 44dp 宽 5:7。
                        BookCover({
                          book: this.bookForRecord(record.bookName, record.bookAuthor),
                          displayWidth: 44,
                          displayHeight: 62,
                          cornerRadius: 4,
                          locked: this.isRecordLocked(record.bookName, record.bookAuthor)
                        }).margin({ right: this.isInSelectionMode() ? 8 : 16 })
                        Column() {
                          // 锁定行只留封面上的「已加密」蒙层，行内文字区一律空白。
                          Text(this.isRecordLocked(record.bookName, record.bookAuthor) ? '' : record.bookName)
                            .fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
                          Text(this.isRecordLocked(record.bookName, record.bookAuthor) ? '' : record.bookAuthor)
                            .fontSize(BODY_SMALL).fontColor(this.themeColorTextTertiary).margin({ top: 4 })
                        }.alignItems(HorizontalAlign.Start).layoutWeight(1)
                        Text(this.isRecordLocked(record.bookName, record.bookAuthor) ? ''
                          : this.formatRecordDuration(this.getBookDuration(record.bookId, this.records)))
                          .fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
                        // 「合并」是行内文字，锁定态一并隐去。
                        if (!this.isRecordLocked(record.bookName, record.bookAuthor)) {
                          Text('合并').fontSize(BODY_SMALL).fontColor(this.themeColorAccent)
                            .padding({ left: 10, right: 2 })
                            .onClick(() => { this.openMergeSheetForRecord(record); })
                        }
                      }.width('100%')
                      Text(this.isRecordLocked(record.bookName, record.bookAuthor) ? '' : this.latestReadLineOf(record))
                        .fontSize(BODY_SMALL).fontColor(this.themeColorTextTertiary).width('100%').margin({ top: 10 })
                    }.width('calc(100% - 32vp)').padding(16).backgroundColor(this.selectedKeys.has(this.latestKey(record)) ? '#48577D' : (this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary))).borderRadius(14)
                      .margin({ left: 16, right: 16, bottom: 8 })
                      .onClick(() => {
                        if (this.isRecordLocked(record.bookName, record.bookAuthor)) {
                          this.onOpenBook(record.bookName, record.bookAuthor);
                          return;
                        }
                        if (this.isInSelectionMode()) {
                          this.toggleSelectionKey(this.latestKey(record));
                        } else {
                          this.onOpenBook(record.bookName, record.bookAuthor);
                        }
                      })
                      .gesture(LongPressGesture({ duration: 500 }).onAction(() => {
                        // 锁定行不进多选（上游 ReadRecordItem：锁定态 onLongClick = onClick）
                        if (this.isRecordLocked(record.bookName, record.bookAuthor)) { return; }
                        this.enterSelectionWith(this.latestKey(record));
                      }))
                  }
                  .swipeAction({
                    start: { builder: () => { this.swipeDeleteAction(() => this.requestDeleteOne(this.latestKey(record))) } },
                    end: { builder: () => { this.swipeMergeAction(() => this.openMergeSheetForRecord(record)) } }
                  })
                }
              }, (record: ReadTimeRecord) =>
                `${record.bookId}-${this.selectedKeys.has(this.latestKey(record))}-${this.isRecordLocked(record.bookName, record.bookAuthor)}`)
            }
          }
          .width('100%').height('100%').padding({ top: 8, bottom: 16 })
          .scrollBar(BarState.Off)
          // 汇总/时间线两个视图的每个 ListItemGroup 都带 header，最后阅读视图不用 group，
          // 所以 Header 吸顶不会出现「有 group 没 header」的空档。
          .sticky(StickyStyle.Header)
          .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
          .transition(TransitionEffect.OPACITY.animation({ duration: DURATION_FADE, curve: Curve.EaseInOut }))
          .onScrollIndex((first: number, _last: number, _center: number) => {
            // 只更新首项索引；偏移改由 onDidScroll 读 scroller 绝对量，避免逐帧累加不归零。
            this.listFirstVisibleIndex = first;
          })
          .onDidScroll((_offset: number, _state: ScrollState) => {
            // offset 是逐帧增量，累加在 Spring 回弹后无法可靠归零（实测回顶后悬浮条残留）。
            // 改读 scroller 的真实绝对偏移：回顶精确为 0，悬浮条随之消失（验收第 5 条）。
            // 用 yOffset 对应上游 firstVisibleItemScrollOffset（列表滚过成就卡的距离）。
            this.listFirstVisibleScrollOffset = Math.max(0, this.recordListScroller.currentOffset().yOffset);
          })

          // 悬浮日期条：对齐上游 TopFloatingStickyItem（TextCard，圆角 8、padding 8）。
          // hitTestBehavior(None) 必须加，否则会挡住下面日期头/条目的点击。
          if (this.floatingDateLabel().length > 0) {
            Text(this.floatingDateLabel())
              .fontSize(LABEL_SMALL).fontColor(this.themeColorTextPrimary)
              .padding({ left: 8, right: 8, top: 8, bottom: 8 })
              .backgroundColor(this.themeColorSurfaceSecondary)
              .borderRadius(8)
              .margin({ left: 8, top: 4 })
              .hitTestBehavior(HitTestMode.None)
          }
        }.width('100%').layoutWeight(1)
      }
    }.width('100%').height('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
      // 三个半模态共用一个 bindSheet：同一节点链式挂多个 bindSheet 时，
      // 任一状态变化都会让刚打开的 sheet 立即 onDisappear（实测 0.6s 内被顶掉），
      // 所以用互斥条件 + 单一入口。
      .bindSheet(this.showActionsSheet || this.showCalendarSheet || this.showClearConfirm || this.showDeleteConfirm || this.showMergeSheet, this.ReadRecordSheetContent(), {
        height: (this.showClearConfirm || this.showDeleteConfirm) ? SheetSize.FIT_CONTENT : (this.showCalendarSheet ? 570 : 500),
        dragBar: !(this.showClearConfirm || this.showDeleteConfirm),
        showClose: false,
        backgroundColor: this.themeColorSurfaceTertiary,
        onDisappear: () => {
          this.showActionsSheet = false; this.showCalendarSheet = false;
          this.showClearConfirm = false; this.showDeleteConfirm = false; this.showMergeSheet = false;
          // 对齐上游 remember 语义：面板关闭后档位复位为次数，下次打开默认按次数
          this.heatmapMode = 0;
        }
      })
  }

  /** 清空确认面板，与替换净化的删除确认同款交互。 */
  @Builder
  private ReadRecordClearConfirmSheet() {
    Column() {
      Text(Strings.get('clear_read_records')).fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
        .width('100%').textAlign(TextAlign.Center).padding({ top: 22 })
      Text(Strings.get('clear_read_records_message'))
        .fontSize(TITLE_SMALL).fontColor(this.themeColorTextSecondary).width('100%').textAlign(TextAlign.Center)
        .padding({ left: 28, right: 28, top: 12, bottom: 20 })
      Row() {
        Text('取消').fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextSecondary).textAlign(TextAlign.Center)
          .layoutWeight(1).height(48).backgroundColor('#23242C').borderRadius(24)
          .onClick(() => this.showClearConfirm = false)
        Text('清空').fontSize(TITLE_MEDIUM).fontColor('#FFFFFF').textAlign(TextAlign.Center)
          .layoutWeight(1).height(48).backgroundColor('#D95656').borderRadius(24).margin({ left: 12 })
          .onClick(() => { this.confirmClearAll(); })
      }.width('100%').padding({ left: 28, right: 28, bottom: 24 })
    }.backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated))
  }

  @Builder
  private ReadRecordSheetContent() {
    if (this.showMergeSheet) { this.ReadRecordMergeSheet() }
    else if (this.showDeleteConfirm) { this.ReadRecordDeleteConfirmSheet() }
    else if (this.showClearConfirm) { this.ReadRecordClearConfirmSheet() }
    else if (this.showCalendarSheet) { this.ReadRecordCalendarSheet() }
    else { this.ReadRecordOptionsSheet() }
  }

  /** 合并阅读记录：顶部搜索、候选多选、无候选提示。 */
  @Builder
  private ReadRecordMergeSheet() {
    Column() {
      Text(Strings.get('merge_read_records')).fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
        .width('100%').textAlign(TextAlign.Center).padding({ top: 20 })
      Text('把勾选的记录并入目标书籍，按阅读会话重算，不直接相加时长。')
        .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextSecondary).width('100%').textAlign(TextAlign.Center)
        .padding({ left: 24, right: 24, top: 8, bottom: 14 })
      TextInput({ text: this.mergeSearchQuery, placeholder: '按书名或作者搜索候选' })
        .width('calc(100% - 48vp)').height(44).margin({ bottom: 8 })
        .onChange((value: string) => { this.mergeSearchQuery = value; })
      if (this.getFilteredMergeCandidates().length === 0) {
        Text('没有可合并的候选').fontSize(TITLE_SMALL).fontColor(this.themeColorTextTertiary)
          .width('100%').textAlign(TextAlign.Center).padding({ top: 28, bottom: 28 })
      } else {
        Scroll() {
          Column() {
            ForEach(this.getFilteredMergeCandidates(), (item: ReadRecordSummary) => {
              Row() {
                Column() {
                  Text(item.bookName).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
                  Text(item.bookAuthor.length > 0 ? item.bookAuthor : '（作者为空）')
                    .fontSize(BODY_SMALL).fontColor(this.themeColorTextTertiary).margin({ top: 3 })
                }.alignItems(HorizontalAlign.Start).layoutWeight(1)
                Text(this.mergeSelectedKeys.has(this.mergeCandidateKey(item)) ? '已选' : '选择')
                  .fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
              }.width('100%').padding({ left: 16, right: 16, top: 8, bottom: 8 })
                .backgroundColor(this.mergeSelectedKeys.has(this.mergeCandidateKey(item)) ? '#48577D' : Color.Transparent)
                .onClick(() => this.toggleMergeCandidate(this.mergeCandidateKey(item)))
            }, (item: ReadRecordSummary) => `${this.mergeCandidateKey(item)}-${this.mergeSelectedKeys.has(this.mergeCandidateKey(item))}`)
          }.width('100%')
        }.edgeEffect(EdgeEffect.None).height(240).scrollBar(BarState.Off)
      }
      Row() {
        Text('取消').fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextSecondary).textAlign(TextAlign.Center)
          .layoutWeight(1).height(48).backgroundColor('#23242C').borderRadius(24)
          .onClick(() => this.showMergeSheet = false)
        Text('合并').fontSize(TITLE_MEDIUM).fontColor('#FFFFFF').textAlign(TextAlign.Center)
          .layoutWeight(1).height(48).backgroundColor(this.themeColorAccent).borderRadius(24).margin({ left: 12 })
          .onClick(() => { this.confirmMerge(); })
      }.width('100%').padding({ left: 28, right: 28, top: 12, bottom: 24 })
    }.backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated))
  }

  /** 删除确认面板：1 条是单条删除，多条是批量删除；两档「不再提醒」与上游一致。 */
  @Builder
  private ReadRecordDeleteConfirmSheet() {
    Column() {
      Text(this.deleteConfirmKind === 0 ? '删除阅读时段' : (this.deleteConfirmKind > 1 ? `删除 ${this.deleteConfirmKind} 条记录` : '删除阅读记录'))
        .fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
        .width('100%').textAlign(TextAlign.Center).padding({ top: 22 })
      Text(this.deleteConfirmKind === 0
        ? Strings.get('delete_reading_period_message')
        : (this.deleteConfirmKind > 1
          ? `确定要删除选中的 ${this.deleteConfirmKind} 条阅读记录吗？`
          : Strings.get('delete_read_record_message')))
        .fontSize(TITLE_SMALL).fontColor(this.themeColorTextSecondary).width('100%').textAlign(TextAlign.Center)
        .padding({ left: 28, right: 28, top: 12, bottom: 16 })
      Row() {
        Text(Strings.get('do_not_remind_again_this_page')).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextSecondary).layoutWeight(1)
        UiSwitchControl({
          checked: this.skipDeleteConfirmPageDraft,
          interactive: false,
          onChange: (value: boolean) => { this.skipDeleteConfirmPageDraft = value; }
        })
      }.width('100%').padding({ left: 28, right: 28, bottom: 8 })
        .onClick(() => {
          this.skipDeleteConfirmPageDraft = !this.skipDeleteConfirmPageDraft;
          // 上游两档互斥：勾「本次打开」就清掉「今后都不再提醒」
          if (this.skipDeleteConfirmPageDraft) { this.skipDeleteConfirmLongTermDraft = false; }
        })
      Row() {
        Text(Strings.get('do_not_remind_again_long_term')).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextSecondary).layoutWeight(1)
        UiSwitchControl({
          checked: this.skipDeleteConfirmLongTermDraft,
          interactive: false,
          onChange: (value: boolean) => { this.skipDeleteConfirmLongTermDraft = value; }
        })
      }.width('100%').padding({ left: 28, right: 28, bottom: 16 })
        .onClick(() => {
          this.skipDeleteConfirmLongTermDraft = !this.skipDeleteConfirmLongTermDraft;
          // 反向互斥：勾「今后都不再提醒」就清掉「本次打开不再提示」
          if (this.skipDeleteConfirmLongTermDraft) { this.skipDeleteConfirmPageDraft = false; }
        })
      Row() {
        Text('取消').fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextSecondary).textAlign(TextAlign.Center)
          .layoutWeight(1).height(48).backgroundColor('#23242C').borderRadius(24)
          .onClick(() => { this.showDeleteConfirm = false; this.clearSelection(); })
        Text('删除').fontSize(TITLE_MEDIUM).fontColor('#FFFFFF').textAlign(TextAlign.Center)
          .layoutWeight(1).height(48).backgroundColor('#D95656').borderRadius(24).margin({ left: 12 })
          .onClick(() => { this.confirmDeleteSelected(); })
      }.width('100%').padding({ left: 28, right: 28, bottom: 24 })
    }.backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated))
  }

  /** 主页阅读热力图：年度按周网格，取代原 42 格月历；月历移到批 4 总览页。 */
  @Builder
  private ReadRecordCalendarSheet() {
    Column() {
      Row() {
        Text(Strings.get('reading_heatmap')).fontSize(HEADLINE_SMALL).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary).layoutWeight(1)
        // 两档切换：次数 / 时长。上游 MediumToggleButton 换图标，本地换图标+文案语义等价。
        // 选中态配色对齐上游 `MediumToggleButton.kt:43-44`：
        // `selectedContainerColor = inverseSurface`、`selectedContentColor = inverseOnSurface`。
        Row() {
          AppGlyph({
            name: this.heatmapMode === 1 ? 'accessTime' : 'list',
            glyphSize: 18,
            tint: this.themeColorInverseOnSurface
          })
          Text(this.heatmapMode === 1 ? '按时长' : '按次数').fontSize(LABEL_MEDIUM).fontColor(this.themeColorInverseOnSurface).margin({ left: 4 })
        }
        .padding({ left: 10, right: 10, top: 6, bottom: 6 })
        .backgroundColor(this.themeColorInverseSurface)
        .borderRadius(16)
        .onClick(() => { this.heatmapMode = this.heatmapMode === 1 ? 0 : 1; })
        Text('关闭').fontSize(TITLE_SMALL).fontColor(this.themeColorAccent).margin({ left: 12 })
          .onClick(() => this.showCalendarSheet = false)
      }.width('100%').padding({ left: 18, right: 18, top: 12, bottom: 14 })
      if (this.selectedDateKey.length > 0) {
        Row() {
          Text(`只看 ${appContainer().readRecord.formatFriendlyDate(this.selectedDateKey)}`)
            .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextSecondary).layoutWeight(1)
          Text(Strings.get('view_all')).fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
            .onClick(() => { this.sendIntent(readRecordIntentSelectDate('')); })
        }.width('100%').padding({ left: 18, right: 18, bottom: 8 })
      }
      ReadRecordHeatmap({
        dailyReadCounts: this.buildDailyReadCounts(),
        dailyReadTimes: this.buildDailyReadTimes(),
        selectedDate: this.selectedDateKey,
        mode: this.heatmapMode,
        onDateSelected: (date: string) => {
          this.sendIntent(readRecordIntentSelectDate(date));
          this.showCalendarSheet = false;
        }
      })
      Text('点格子只看当天，再点「查看全部」恢复')
        .fontSize(BODY_SMALL).fontColor(this.themeColorTextTertiary).width('100%')
        .textAlign(TextAlign.Center).margin({ top: 12 })
    }.width('100%').padding({ bottom: 20 })
  }

  @Builder
  private ReadRecordOptionsSheet() {
    Column() {
      Text(Strings.get('read_record_options')).fontSize(HEADLINE_SMALL).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
        .width('100%').padding({ left: 18, right: 16, top: 12, bottom: 14 })
      ReadRecordOptionRow({ icon: 'chart', title: '显示阅读热力图', detail: '按周网格查看近一年阅读', onSelect: () => {
        this.showActionsSheet = false;
        this.showCalendarSheet = true;
      } })
      ReadRecordOptionRow({
        icon: 'clock',
        title: this.recordEnabled ? '停用阅读记录' : '启用阅读记录',
        detail: this.recordEnabled ? '当前已启用' : '当前已停用，开启后继续记账',
        onSelect: (): void => { this.toggleRecordEnabled(); }
      })
      ReadRecordOptionRow({ icon: 'search', title: Strings.get('read_record_scan_issues'), detail: '检查重复或异常记录',
        onSelect: (): void => { this.runScanIssues(); } })
      ReadRecordOptionRow({ icon: 'swap', title: Strings.get('read_record_repair'), detail: '修复重复记录和阅读时段',
        onSelect: (): void => { this.runRepair(); } })
      ReadRecordOptionRow({ icon: 'delete', title: Strings.get('clear_read_records'), detail: '删除本地阅读历史',
        onSelect: (): void => { this.showActionsSheet = false; this.requestClearAll(); } })
      if (this.skipDeleteConfirm) {
        ReadRecordOptionRow({ icon: 'profileRefresh', title: Strings.get('restore_delete_confirmation'), detail: '删除前重新弹出确认框',
          onSelect: (): void => { this.restoreDeleteConfirm(); } })
      }
      ReadRecordOptionRow({ icon: 'profileRefresh', title: '清除归属决定', detail: '重新询问作者为空的旧记录归属',
        onSelect: (): void => { this.clearAliasDecisions(); } })
      ReadRecordOptionRow({ icon: 'profileTimeline', title: Strings.get('read_record_overview'), detail: '跨书统计、排行与读书日历',
        onSelect: (): void => { this.showActionsSheet = false; this.onOpenOverview(); } })
    }.width('100%').padding({ bottom: 16 })
  }
}

// ===== 第十一表：缓存管理页（对齐上游 ui/book/cache/）=====
//
// 上游口径：`BookCacheManageScreen.kt`（685 行）+ `BookCacheManageViewModel.kt`（892 行）
// + `BookCacheListSort.kt`（19 行）+ `ChapterCacheStatus.kt`（34 行）。
// 本页逐项对齐这四份文件；表内 78 条差距的实现落点见 `tmp/bookshelf-uicheck/property-diff-cache.md`。
//
// 本地与上游的结构差异（不是近似，是平台事实）：
// - 上游有 ViewModel + StateFlow，本地 ArkTS 无此机制，状态全部留在页面 struct 内（A-1/A-2/A-5 的落地方式）；
// - 上游 `CacheBook` 是带持久化状态的对象，本地把「下载队列状态」放在 `ChapterDownloadQueue`，
//   把「缓存统计」放在 `CacheStatsRepository`，页面只做组合（A-3/A-9 的落地方式）。

/** 分组筛选项：-1 = 全部分组、-2 = 网络未分组（对齐上游 `BookGroup.IdAll` / `BookGroup.IdNetNone`）。 */
const CACHE_GROUP_ID_ALL: number = -1;
const CACHE_GROUP_ID_NET_NONE: number = -2;
/** 上游 `BookCacheManageViewModel.kt:21` `DOWNLOAD_BATCH_SIZE = 512`。 */
const DOWNLOAD_BATCH_SIZE: number = 512;
/** 书卡与章节行的卡片内边距（上游 `padding(12.dp)`）。 */
const CACHE_CARD_PADDING: number = 12;
/** 上游书卡 `Column(spacedBy 8.dp)`。 */
const CACHE_CARD_SPACED: number = 8;
/** 上游列表 `verticalArrangement = spacedBy(8.dp)`。 */
const CACHE_LIST_SPACED: number = 8;
/** 上游分区标题 `padding(horizontal = 12.dp, vertical = 4.dp)`。 */
const CACHE_SECTION_TITLE_PADDING_H: number = 12;
const CACHE_SECTION_TITLE_PADDING_V: number = 4;
/** 上游章节行 `padding(horizontal = 12.dp, vertical = 4.dp)` + `spacedBy(8.dp)`。 */
const CACHE_CHAPTER_PADDING_H: number = 12;
const CACHE_CHAPTER_PADDING_V: number = 4;
const CACHE_CHAPTER_SPACED: number = 8;
/** 上游 `TextCard` 默认 `cornerRadius = 8.dp`、`horizontalPadding = 8.dp`、`verticalPadding = 4.dp`。 */
const CACHE_COUNT_BADGE_RADIUS: number = 8;
const CACHE_COUNT_BADGE_PADDING_H: number = 8;
const CACHE_COUNT_BADGE_PADDING_V: number = 4;
/** 上游书卡箭头 `AppIcon(KeyboardArrowRight, size = 20.dp)`。 */
const CACHE_ARROW_SIZE: number = 20;
/** 书卡箭头旋转动画时长（上游 `animateFloatAsState` 默认 spring，本地用短补间近似同一观感）。 */
const CACHE_ARROW_DURATION: number = 180;
/**
 * 书卡圆角（E-1）。
 *
 * 上游 `BookCacheManageScreen.kt:429-438` 用 `NormalCard(containerColor = surfaceContainer)`，
 * 圆角取自 `GlassCard.kt:54 cornerRadius = MiuixCardDefaults.CornerRadius`，
 * 而 miuix 0.9.4 的 `CardDefaults.CornerRadius = 16.dp`
 * （见 `miuix-ui/src/commonMain/kotlin/top/yukonga/miuix/kmp/basic/Card.kt`；
 * 上游自己的 `ThemeSettings.kt:29 baseCardCornerRadius: Float = 16f` 是同一数值的独立印证）。
 * 本地早前按 12 写，比上游小 4vp。
 */
const CACHE_CARD_RADIUS: number = 16;
/**
 * 列表项位置变化动画时长（D-8）。
 *
 * 上游 `BookCacheManageScreen.kt:341-372` 给书卡与章节行挂了 `Modifier.animateItem()`，
 * 排序变化时（FIFO 下载顺序、已缓存数、下载任务有无）卡片会平滑挪位。
 * ArkUI 没有 `animateItem()` 同名能力（SDK 全量 grep `animateItem`/`itemMoveAnimation`/
 * `moveTransition` 均 0 命中），但 `ForEach` 按稳定 key 复用节点，把「换一份有序数组」
 * 放进 `animateTo` 作用域里就能得到同样的位移动画——这是 ArkUI 官方给列表重排的写法。
 * 时长取 Material 标准缓动的 250ms，与 `animateItem()` 默认 tween 同量级。
 */
const CACHE_ITEM_MOVE_DURATION: number = 250;

/**
 * 缓存页列表的行类型（B-11）。
 *
 * 上游 `BookCacheManageScreen.kt:318-380 cacheSection` 是 `LazyListScope` 扩展函数：
 * 分区标题、空态、书卡、章节行都是**同一层**的独立 item（章节行不是书卡的子节点，
 * 书卡展开时由外层列表追加若干章节 item）。本地早前把章节塞在书卡 `Column` 里，
 * 只能配 `Scroll` + 一次性 `ForEach`；改成展平行之后才能用 `List` + `LazyForEach`
 * 做按需构建，与上游的 `FastScrollLazyColumn` 同构。
 */
const CACHE_ROW_HEADER: number = 0;
const CACHE_ROW_EMPTY: number = 1;
const CACHE_ROW_BOOK: number = 2;
const CACHE_ROW_CHAPTER: number = 3;

class CacheListRow {
  kind: number = CACHE_ROW_HEADER;
  /** `LazyForEach` 的稳定 key，拼法对齐上游 `"$title-header"` / `"$title-book-$bookUrl"` / `"$title-chapter-$bookUrl-$chapterUrl"`。 */
  key: string = '';
  sectionTitle: string = '';
  emptyText: string = '';
  bookUrl: string = '';
  chapterUrl: string = '';
}

/**
 * B-11：缓存页列表的惰性数据源。
 *
 * 照 `SourceDataSource`（本文件 :114-130）与 `CatalogPage:40` 的范式写：
 * 行数组换一份就通知一次，`List` 按 key 复用已建节点，滚动到才建新节点。
 */
class CacheRowDataSource implements IDataSource {
  private rows: CacheListRow[] = [];
  private listeners: DataChangeListener[] = [];

  totalCount(): number {
    return this.rows.length;
  }

  getData(index: number): CacheListRow {
    return this.rows[index];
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

  /**
   * D-8 + B-11：换行数组。
   *
   * 前后两份的 key 序列完全相同时只做 `onDataChange`（内容刷新，不重建节点）；
   * 否则 `onDataReloaded`（结构变化）。调用方负责把整次替换包进 `animateTo`，
   * 这样结构变化时 `List` 仍按 key 复用节点并补间位置，得到上游 `Modifier.animateItem()` 的观感。
   */
  setRows(next: CacheListRow[]): void {
    const sameShape = next.length === this.rows.length
      && next.every((row: CacheListRow, index: number) => row.key === this.rows[index].key);
    this.rows = next;
    if (sameShape) {
      for (let index = 0; index < next.length; index++) {
        this.listeners.forEach((listener: DataChangeListener) => listener.onDataChange(index));
      }
      return;
    }
    this.listeners.forEach((listener: DataChangeListener) => listener.onDataReloaded());
  }
}

/**
 * 缓存管理页，对齐上游 `BookCacheManageScreen.kt` + `BookCacheManageViewModel.kt`。
 *
 * A-1/A-2/A-5/A-7 的落地方式：上游是 ViewModel 持有单份 `BookCacheManageUiState`、
 * 单一 `onIntent(BookCacheManageIntent)` 入口、单一 `effects` 出口。ArkTS 没有
 * ViewModel / StateFlow / sealed interface，但可以照搬这三层结构：
 * - `uiState: BookCacheManageUiState`（`../data/CacheManageContract`，9 字段，与上游同序）
 * - `dispatch(intent: CacheManageIntent)`（11 类动作的唯一入口）
 * - `emit(message)`（当前只有 `ShowMessage` 一类 effect，接到 `onUnavailableAction`）
 * 上游 Screen 自己的本地态（搜索框、分组筛选、折叠、待删对象）留在页面 `@State`，
 * 与上游 `BookCacheManageScreen.kt:104-134` 的位置一致，不进 UiState。
 */
@Component
export struct CacheManagementPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('appTopInset') appTopInset: number = 0;
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorSurfaceContainer') themeColorSurfaceContainer: string = '#F1F2F6';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  onBack: () => void = () => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};
  /**
   * 分组列表。上游 `state.groups: List<BookGroup>`（`BookCacheManageViewModel.kt:38`），
   * 本地必须收 `BookGroup[]` 而不是 `string[]`：J-1/J-2 的私密脱敏要读 `isPrivate`，
   * 分组筛选（C-3）要用 `groupId` 做位掩码判定。
   */
  @Prop @Watch('onGroupsChanged') groups: BookGroup[] = [];
  @Prop @Watch('onBooksChanged') books: Book[] = [];

  /**
   * A-2：唯一的状态容器，字段与上游 `BookCacheManageUiState` 逐项同名。
   *
   * ArkTS 的 `@State` 只跟踪一层，所以每次改都是「造一份新实例再整体赋值」
   * （`updateUiState`），不能就地改字段——就地改不会触发重绘。
   */
  @State uiState: BookCacheManageUiState = new BookCacheManageUiState();
  /**
   * 书卡要显示 `imported` / `sizeBytes` 两项，上游 `BookCacheBookItem` 里没有，
   * 它们只影响卡片内的说明文案，不进 UiState。
   */
  @State cacheStats: Map<string, BookCacheStat> = new Map<string, BookCacheStat>();

  /** 上游 Screen 本地态：顶栏折叠（B-8）。 */
  @State collapsedHeader: boolean = false;
  @State headerFraction: number = 0;
  /** 上游 Screen 本地态：分组菜单显隐（C-1）。 */
  @State cacheGroupMenuVisible: boolean = false;
  /** 上游 Screen 本地态：搜索模式与关键字（`isSearchMode` / `searchKey`）。 */
  @State showSearch: boolean = false;
  @State searchQuery: string = '';
  /** 上游 Screen 本地态：`selectedGroupId`。 */
  @State selectedGroupId: number = CACHE_GROUP_ID_ALL;

  /** B-11：展平行的惰性数据源（靠 `DataChangeListener` 驱动刷新，不需要 @State）。 */
  private rowSource: CacheRowDataSource = new CacheRowDataSource();
  /** `bookUrl` → `Book`：契约里的 `BookCacheBookItem` 不带 `Book`，取原对象靠这张表。 */
  private bookByUrl: Map<string, Book> = new Map<string, Book>();
  /** 已展开书籍的原始章节行（非响应式，只作缓存；响应式的是 `uiState.chaptersByBookUrl`）。 */
  private chapterRowsByBook: Map<string, BookChapter[]> = new Map<string, BookChapter[]>();
  /** A-9：队列变化订阅（上游 `downloadStateFlow` / `queueChangedFlow` 两条的合并落点）。 */
  private downloadUnsubscribe: (() => void) | undefined = undefined;
  private cacheScroller: Scroller = new Scroller();
  /**
   * A-8/A-9：上游 `while (isActive) { delay(DOWNLOAD_STATUS_REFRESH_INTERVAL_MILLIS); flush() }`
   * 的定时 flush。本地队列是按章推送快照（不是每帧轮询），但连续下载时推送很密，
   * 每推一次就整表重算会卡；用同一个 2 秒节拍把积压的待刷新书单一次性 flush。
   */
  private statusRefreshTimer: number = -1;
  private pendingRefreshBookUrls: Set<string> = new Set<string>();
  /**
   * H-1/H-3：两个删除确认框的上游态（上游 `BookCacheManageScreen.kt:651`/`:672`
   * 是 `AppAlertDialog(show = item != null, ...)`，用「有没有待删对象」决定显示）。
   * 本地 `openCustomDialog` 需要自己管 dialogId，两个对话框各存一份。
   *
   * 待删对象本身存 `Book`/`BookChapter`，但 `@Builder` 里不能对可能为 `undefined` 的值做强转
   * （强转只在编译期消警告，运行时拿到 `undefined` 会直接崩），所以对话框要显示的文案
   * 在打开时就算好存成字符串，`@Builder` 只读字符串。
   */
  @State pendingDeleteBook: Book | undefined = undefined;
  @State pendingDeleteChapterBook: Book | undefined = undefined;
  @State pendingDeleteChapter: BookChapter | undefined = undefined;
  @State deleteBookMessage: string = '';
  @State deleteChapterMessage: string = '';
  private deleteBookDialogBuilder: CustomBuilder | undefined = undefined;
  private deleteBookDialogId: number = -1;
  private deleteChapterDialogBuilder: CustomBuilder | undefined = undefined;
  private deleteChapterDialogId: number = -1;
  /** A-1：`reloadAll` 的在途标志（上游 `initialize()` 只跑一次，本地防连点并发扫盘）。 */
  private refreshInFlight: boolean = false;

  aboutToAppear(): void {
    this.rebuildBookIndex();
    // A-1：上游 `LaunchedEffect(Unit) { viewModel.onIntent(Initialize) }`。
    this.dispatch(cacheManageIntent('Initialize'));
    this.downloadUnsubscribe = ChapterDownloadQueue.subscribe(() => {
      // A-9 `downloadStateFlow` / `queueChangedFlow`：只登记待刷新，由 2 秒节拍统一 flush。
      this.scheduleRuntimeStatusRefresh();
    });
    this.startStatusRefreshTimer();
  }

  aboutToDisappear(): void {
    if (this.downloadUnsubscribe !== undefined) {
      this.downloadUnsubscribe();
      this.downloadUnsubscribe = undefined;
    }
    this.stopStatusRefreshTimer();
  }

  /** A-8/A-9：起 2 秒节拍（上游 `initialize()` 里那条 `while (isActive)`）。 */
  private startStatusRefreshTimer(): void {
    if (this.statusRefreshTimer >= 0) {
      return;
    }
    this.statusRefreshTimer = setInterval(() => {
      this.flushRuntimeStatusRefresh();
    }, CACHE_STATUS_REFRESH_INTERVAL_MS);
  }

  private stopStatusRefreshTimer(): void {
    if (this.statusRefreshTimer >= 0) {
      clearInterval(this.statusRefreshTimer);
      this.statusRefreshTimer = -1;
    }
  }

  /** A-9 `scheduleRuntimeStatusRefresh`：只登记，不立即重算。 */
  private scheduleRuntimeStatusRefresh(bookUrl: string = ''): void {
    if (bookUrl.length > 0) {
      this.pendingRefreshBookUrls.add(bookUrl);
      return;
    }
    // 队列快照不带具体书时按「全部在册书籍」处理，与上游 `refreshAllRuntimeDownloadStatuses` 同义。
    for (const book of this.books) {
      this.pendingRefreshBookUrls.add(this.bookKey(book));
    }
  }

  /**
   * A-9 `flushDownloadStatusRefresh`：把积压的书单一次性重算。
   *
   * 上游在这里分两条路：有具体书单时 `updateRuntimeDownloadStatuses(bookUrls)`（`resort = false`，
   * 不动排序，避免下载中列表项频繁挪动），否则只刷汇总。本地照办。
   */
  private flushRuntimeStatusRefresh(): void {
    const bookUrls: string[] = [];
    this.pendingRefreshBookUrls.forEach((url: string) => bookUrls.push(url));
    this.pendingRefreshBookUrls.clear();
    if (bookUrls.length > 0) {
      this.updateRuntimeStatuses(bookUrls, false);
      return;
    }
    // 没有具体书单也要刷一次汇总（上游 `pendingDownloadSummaryRefresh` 的作用）。
    this.updateUiState((state: BookCacheManageUiState) => {
      state.downloadSummary = buildCacheDownloadSummary(state.shelfBooks.concat(state.notShelfBooks));
      state.hasPausedDownloads = ChapterDownloadQueue.hasPausedDownloads();
      state.version = state.version + 1;
    });
  }

  /** A-5：11 类动作的唯一入口，分支顺序与上游 `onIntent`（`BookCacheManageViewModel.kt:133-158`）一致。 */
  private dispatch(intent: CacheManageIntent): void {
    switch (intent.kind) {
      case 'Initialize':
        this.reloadAll(false);
        break;
      case 'Refresh':
        this.reloadAll(true);
        break;
      case 'StartAllDownloads':
        this.startAllDownloads();
        break;
      case 'StopAllDownloads':
        this.stopAllDownloads();
        break;
      case 'StartBookDownload':
        this.startBookDownload(intent.bookUrl);
        break;
      case 'StopBookDownload':
        this.stopBookDownload(intent.bookUrl);
        break;
      case 'ToggleBookExpanded':
        this.toggleBookExpanded(intent.bookUrl);
        break;
      case 'DeleteBookCache':
        this.deleteBookCache(intent.bookUrl);
        break;
      case 'DownloadChapter':
        this.downloadChapter(intent.bookUrl, intent.chapterIndex);
        break;
      case 'StopChapterDownload':
        this.stopChapterDownload(intent.bookUrl, intent.chapterIndex);
        break;
      case 'DeleteChapterCache':
        this.deleteChapterCache(intent.bookUrl, intent.chapterUrl, intent.chapterTitle, intent.chapterIndex);
        break;
      default:
        break;
    }
  }

  /** 上游 `effects` 的唯一一类：`ShowMessage` → 本地 `onUnavailableAction`（页面级提示条）。 */
  private emit(message: string): void {
    this.onUnavailableAction(message);
  }

  /**
   * 整体替换 `uiState`（ArkTS 的 `@State` 只跟踪一层，就地改字段不触发重绘）。
   *
   * 每次替换把 `version` 自增，视图侧据此判断「这是新的一份状态」。
   */
  private updateUiState(mutator: (state: BookCacheManageUiState) => void): void {
    const next = new BookCacheManageUiState();
    next.isLoading = this.uiState.isLoading;
    next.shelfBooks = this.uiState.shelfBooks;
    next.notShelfBooks = this.uiState.notShelfBooks;
    next.groups = this.uiState.groups;
    next.expandedBookUrls = this.uiState.expandedBookUrls;
    next.chaptersByBookUrl = this.uiState.chaptersByBookUrl;
    next.downloadSummary = this.uiState.downloadSummary;
    next.hasPausedDownloads = this.uiState.hasPausedDownloads;
    next.version = this.uiState.version;
    mutator(next);
    this.uiState = next;
  }

  /** B-8：滚动折叠，口径与 `ProfileSubPages.ets` 的 AppSettingsHomePage 一致。 */
  private updateHeader(): void {
    const offset = this.cacheScroller.currentOffset().yOffset;
    const shouldCollapse = offset > HEADER_COLLAPSE_THRESHOLD ? true : offset < HEADER_EXPAND_THRESHOLD ? false : this.collapsedHeader;
    if (shouldCollapse !== this.collapsedHeader) {
      this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
        this.collapsedHeader = shouldCollapse;
      });
    }
    const fraction = Math.max(0, Math.min(1, offset / HEADER_COLLAPSE_THRESHOLD));
    if (fraction !== this.headerFraction) {
      this.headerFraction = fraction;
    }
  }

  /** A-9：`books` 是宿主传入的 `@Prop`，变了就重建索引并整表重载（上游 `flowBooks()`）。 */
  private onBooksChanged(): void {
    this.rebuildBookIndex();
    this.reloadAll(false);
  }

  /** A-9：`flowSelectableGroups()` 只留 `groupId > 0`（上游 `:171`）。 */
  private onGroupsChanged(): void {
    const names: string[] = [];
    for (const group of this.groups) {
      if (group.groupId > 0) {
        names.push(group.groupName);
      }
    }
    this.updateUiState((state: BookCacheManageUiState) => {
      state.groups = names;
    });
  }

  private rebuildBookIndex(): void {
    const index = new Map<string, Book>();
    for (const book of this.books) {
      index.set(this.bookKey(book), book);
    }
    this.bookByUrl = index;
  }

  private bookKey(book: Book): string {
    return LocalBookRestorePlanner.bookUrlOf(book);
  }

  private statOf(bookUrl: string): BookCacheStat | undefined {
    return this.cacheStats.get(bookUrl);
  }

  /**
   * A-10 `reloadAll`：整表重载（上游 `BookCacheManageViewModel.kt:227-274`）。
   *
   * 步骤与上游一一对应：扫统计 → 逐本建 `BookCacheBookItem` → 过滤 → 排序 →
   * 只保留仍在列表里的展开书 → 为它们重建章节项 → 落 UiState。
   */
  private async reloadAll(force: boolean): Promise<void> {
    if (this.refreshInFlight) {
      return;
    }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.updateUiState((state: BookCacheManageUiState) => {
        state.isLoading = false;
      });
      return;
    }
    this.refreshInFlight = true;
    try {
      const stats = await appContainer().cacheStats.load(context, this.books);
      this.cacheStats = stats;
      const items = this.sortedItems(this.buildItems());
      const present: Set<string> = new Set<string>();
      for (const item of items) {
        present.add(item.bookUrl);
      }
      const retainedExpanded: string[] = [];
      for (const url of this.uiState.expandedBookUrls) {
        if (present.has(url)) {
          retainedExpanded.push(url);
        }
      }
      const chaptersByBookUrl = new Map<string, CacheContractChapterItem[]>();
      for (const url of retainedExpanded) {
        const rows = this.chapterRowsByBook.get(url);
        if (rows !== undefined) {
          chaptersByBookUrl.set(url, rows.map((chapter: BookChapter) => this.chapterItemOf(url, chapter)));
        }
      }
      const shelf: BookCacheBookItem[] = [];
      const notShelf: BookCacheBookItem[] = [];
      for (const item of items) {
        if (item.isNotShelf) {
          notShelf.push(item);
        } else {
          shelf.push(item);
        }
      }
      const summary = buildCacheDownloadSummary(items);
      const paused = ChapterDownloadQueue.hasPausedDownloads();
      this.updateUiState((state: BookCacheManageUiState) => {
        state.isLoading = false;
        state.shelfBooks = shelf;
        state.notShelfBooks = notShelf;
        state.expandedBookUrls = retainedExpanded;
        state.chaptersByBookUrl = chaptersByBookUrl;
        state.downloadSummary = summary;
        state.hasPausedDownloads = paused;
        state.version = state.version + 1;
      });
      this.syncRows();
      // 展开过但还没取到章节的书，补一次目录（等价上游 `buildChapterItems`）。
      for (const url of retainedExpanded) {
        if (this.chapterRowsByBook.get(url) === undefined) {
          this.loadChapterRows(url);
        }
      }
    } catch (_error) {
      this.emit('缓存统计读取失败');
    }
    this.refreshInFlight = false;
  }

  /** A-10 `reloadBook`：只重算一本书（删除缓存后用，避免整表扫盘）。 */
  private async reloadBook(bookUrl: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    const book = this.bookByUrl.get(bookUrl);
    if (context === undefined || book === undefined) {
      return;
    }
    try {
      const next = new Map<string, BookCacheStat>(this.cacheStats);
      next.set(bookUrl, appContainer().cacheStats.statOf(context, book));
      this.cacheStats = next;
      this.rebuildSections(true);
    } catch (_error) {
      this.emit('缓存统计读取失败');
    }
  }

  /** 逐本建 `BookCacheBookItem`，`shouldShowItem` 不通过的跳过（上游 `:457-478`）。 */
  private buildItems(): BookCacheBookItem[] {
    const items: BookCacheBookItem[] = [];
    for (const book of this.books) {
      const item = this.buildBookItem(book);
      if (item !== undefined) {
        items.push(item);
      }
    }
    return items;
  }

  /**
   * 单本建项，判据逐条对齐上游 `BookCacheManageViewModel.kt:457-478`。
   *
   * `shouldShowItem` 只有三项：`cachedFileCount > 0 || hasDownloadTask || errorCount > 0`。
   * 本地早前多了「已导入」「在未上架区」两个放宽分支，会把从没下过缓存的书也列出来，
   * 与上游「缓存页只显示与缓存有关的书」的口径不符，这里按上游收严。
   */
  private buildBookItem(book: Book): BookCacheBookItem | undefined {
    const key = this.bookKey(book);
    const stat = this.cacheStats.get(key);
    if (stat === undefined) {
      return undefined;
    }
    if (stat.cachedFileCount <= 0 && !cacheHasDownloadTask(stat) && stat.errorCount <= 0) {
      return undefined;
    }
    const item = new BookCacheBookItem();
    item.bookUrl = key;
    item.name = stat.name;
    item.author = stat.author;
    item.totalCount = stat.totalCount;
    item.cachedCount = stat.cachedCount;
    item.cachedFileCount = stat.cachedFileCount;
    item.waitingCount = stat.waitingCount;
    item.downloadingCount = stat.downloadingCount;
    item.pausedCount = stat.pausedCount;
    item.errorCount = stat.errorCount;
    item.isNotShelf = stat.isNotShelf;
    // 上游 `group: Long` 是位掩码；本地统计里存的是分组名数组，转成掩码。
    item.group = appContainer().bookGroup.maskFromNames(stat.group);
    return item;
  }

  /** I-1..I-5：上游 `sortBookCacheItems` 四级排序（FIFO → 有任务优先 → 已缓存多优先 → 书名升序）。 */
  private sortedItems(items: BookCacheBookItem[]): BookCacheBookItem[] {
    const order = ChapterDownloadQueue.explicitDownloadOrder();
    const orderIndex: Map<string, number> = new Map<string, number>();
    for (let index = 0; index < order.length; index++) {
      if (!orderIndex.has(order[index])) {
        orderIndex.set(order[index], index);
      }
    }
    return items.slice(0).sort((left: BookCacheBookItem, right: BookCacheBookItem) => {
      const leftOrder = orderIndex.has(left.bookUrl) ? orderIndex.get(left.bookUrl) as number : Number.MAX_SAFE_INTEGER;
      const rightOrder = orderIndex.has(right.bookUrl) ? orderIndex.get(right.bookUrl) as number : Number.MAX_SAFE_INTEGER;
      if (leftOrder !== rightOrder) {
        return leftOrder - rightOrder;
      }
      const leftTask = (left.waitingCount > 0 || left.downloadingCount > 0 || left.pausedCount > 0) ? 1 : 0;
      const rightTask = (right.waitingCount > 0 || right.downloadingCount > 0 || right.pausedCount > 0) ? 1 : 0;
      if (leftTask !== rightTask) {
        return rightTask - leftTask;
      }
      if (left.cachedCount !== right.cachedCount) {
        return right.cachedCount - left.cachedCount;
      }
      return left.name.localeCompare(right.name);
    });
  }

  /**
   * A-7 `BookCacheManageListState` 的落点：把两个分区按分组 + 关键字过滤成一个可见集合。
   *
   * 上游 Screen 里 `filteredBooks` 的判据（`BookCacheManageScreen.kt:104-134`）：
   * 分组三分支（全部 / 网络未分组 / 具体分组位掩码）+ 书名或作者不区分大小写包含。
   */
  private visibleItems(): BookCacheBookItem[] {
    const query = this.searchQuery.trim().toLowerCase();
    const selected = this.selectedGroupId;
    const all = this.uiState.shelfBooks.concat(this.uiState.notShelfBooks);
    return all.filter((item: BookCacheBookItem) => {
      if (selected === CACHE_GROUP_ID_ALL) {
        // 全部分组：不加分组条件。
      } else if (selected === CACHE_GROUP_ID_NET_NONE) {
        // 网络未分组：未在书架且没有任何分组（上游 `!book.isNotShelf && group == 0L` 的取反拆成两支）。
        if (item.isNotShelf || item.group !== 0) {
          return false;
        }
      } else {
        // 具体分组：未在书架的书不参与分组筛选（上游 `!book.isNotShelf && (book.group and selectedGroupId) > 0L`）。
        if (item.isNotShelf) {
          return false;
        }
        if (Math.floor(item.group / selected) % 2 !== 1) {
          return false;
        }
      }
      if (query.length > 0) {
        const name = item.name.toLowerCase();
        const author = item.author.toLowerCase();
        if (name.indexOf(query) < 0 && author.indexOf(query) < 0) {
          return false;
        }
      }
      return true;
    });
  }

  /** 重算两个分区（`resort = false` 时保留原顺序，对齐上游 `scheduleProgressUpdate`）。 */
  private rebuildSections(resort: boolean): void {
    const items = resort ? this.sortedItems(this.buildItems()) : this.buildItems();
    const shelf: BookCacheBookItem[] = [];
    const notShelf: BookCacheBookItem[] = [];
    for (const item of items) {
      if (item.isNotShelf) {
        notShelf.push(item);
      } else {
        shelf.push(item);
      }
    }
    const summary = buildCacheDownloadSummary(items);
    const paused = ChapterDownloadQueue.hasPausedDownloads();
    this.updateUiState((state: BookCacheManageUiState) => {
      state.shelfBooks = shelf;
      state.notShelfBooks = notShelf;
      state.downloadSummary = summary;
      state.hasPausedDownloads = paused;
      state.version = state.version + 1;
    });
    this.syncRows();
  }

  /**
   * A-9 `updateRuntimeDownloadStatuses`：重算指定书的统计与章节项。
   *
   * 上游 `resort = false` 用于下载进度刷新（不重排，避免列表项在下载中频繁挪动），
   * `resort = true` 用于增删缓存等会改变排序键的动作。
   */
  private updateRuntimeStatuses(bookUrls: string[], resort: boolean): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const next = new Map<string, BookCacheStat>(this.cacheStats);
    for (const url of bookUrls) {
      const book = this.bookByUrl.get(url);
      if (book !== undefined) {
        next.set(url, appContainer().cacheStats.statOf(context, book));
      }
    }
    this.cacheStats = next;
    // 已展开书的章节项也要跟着重算（上游 `markChapterCachedInUi` 的等价物）。
    const chaptersByBookUrl = new Map<string, CacheContractChapterItem[]>(this.uiState.chaptersByBookUrl);
    for (const url of bookUrls) {
      const rows = this.chapterRowsByBook.get(url);
      if (rows !== undefined) {
        chaptersByBookUrl.set(url, rows.map((chapter: BookChapter) => this.chapterItemOf(url, chapter)));
      }
    }
    const summary = buildCacheDownloadSummary(this.uiState.shelfBooks.concat(this.uiState.notShelfBooks));
    const paused = ChapterDownloadQueue.hasPausedDownloads();
    this.updateUiState((state: BookCacheManageUiState) => {
      state.chaptersByBookUrl = chaptersByBookUrl;
      state.downloadSummary = summary;
      state.hasPausedDownloads = paused;
      state.version = state.version + 1;
    });
    this.rebuildSections(resort);
  }

  /** B-2：顶栏副标题（上游 `buildDownloadSummary`，竖线分隔五段，只统计可见集合）。 */
  private downloadSummary(): string {
    const visible = this.visibleItems();
    if (visible.length === 0) {
      return '';
    }
    return buildCacheDownloadSummary(visible);
  }

  /** G-4/G-5：FAB 的两个条件（上游 `hasRunningDownload` / `hasDownloadTarget`）。 */
  private hasRunningDownload(): boolean {
    return this.visibleItems().some((item: BookCacheBookItem) => item.waitingCount > 0 || item.downloadingCount > 0);
  }

  private hasDownloadTarget(): boolean {
    return this.visibleItems().some((item: BookCacheBookItem) => item.cachedCount < item.totalCount);
  }

  /** J-1/J-2：私密脱敏。上游 `PrivateListMasking.kt` 只脱敏「私密且未授权」的书，条目保留。 */
  private privateGroupIds(): number[] {
    const ids: number[] = [];
    for (const group of this.groups) {
      if (group.isPrivate) {
        ids.push(group.groupId);
      }
    }
    return ids;
  }

  private isLocked(book: Book): boolean {
    const settings = appContainer().privateAccess.get();
    if (!settings.verifyOnOpenBook) {
      return false;
    }
    const ids = this.privateGroupIds();
    if (ids.length === 0) {
      return false;
    }
    if (!isPrivateBook(book, ids)) {
      return false;
    }
    const key = this.bookKey(book);
    const mask = appContainer().bookGroup.maskFromNames(book.groupNames ?? []);
    for (const groupId of ids) {
      if (Math.floor(mask / groupId) % 2 === 1 && appContainer().privateAccess.isGranted(key, groupId)) {
        return false;
      }
    }
    return true;
  }

  /** 行内展示用的书名（私密未授权时置空，上游 `redactLocked`）。 */
  private displayNameOf(bookUrl: string): string {
    const book = this.bookByUrl.get(bookUrl);
    if (book !== undefined && this.isLocked(book)) {
      return '';
    }
    const item = this.findItem(bookUrl);
    if (item !== undefined) {
      return item.name;
    }
    return book !== undefined ? book.title : '';
  }

  private displayAuthorOf(bookUrl: string): string {
    const book = this.bookByUrl.get(bookUrl);
    if (book !== undefined && this.isLocked(book)) {
      return '';
    }
    const item = this.findItem(bookUrl);
    if (item !== undefined) {
      return item.author;
    }
    return book !== undefined ? book.author : '';
  }

  private findItem(bookUrl: string): BookCacheBookItem | undefined {
    const all = this.uiState.shelfBooks.concat(this.uiState.notShelfBooks);
    for (const item of all) {
      if (item.bookUrl === bookUrl) {
        return item;
      }
    }
    return undefined;
  }

  private isExpanded(bookUrl: string): boolean {
    return this.uiState.expandedBookUrls.indexOf(bookUrl) >= 0;
  }

  /** 上游 `toggleBookExpanded`：展开才去取章节（折叠立即生效）。 */
  private toggleBookExpanded(bookUrl: string): void {
    let wasExpanded = false;
    const nextExpanded: string[] = [];
    for (const url of this.uiState.expandedBookUrls) {
      if (url === bookUrl) {
        wasExpanded = true;
      } else {
        nextExpanded.push(url);
      }
    }
    if (!wasExpanded) {
      nextExpanded.push(bookUrl);
    }
    const chaptersByBookUrl = new Map<string, CacheContractChapterItem[]>(this.uiState.chaptersByBookUrl);
    if (!wasExpanded) {
      const rows = this.chapterRowsByBook.get(bookUrl);
      if (rows !== undefined) {
        chaptersByBookUrl.set(bookUrl, rows.map((chapter: BookChapter) => this.chapterItemOf(bookUrl, chapter)));
      }
    }
    this.updateUiState((state: BookCacheManageUiState) => {
      state.expandedBookUrls = nextExpanded;
      state.chaptersByBookUrl = chaptersByBookUrl;
      state.version = state.version + 1;
    });
    this.syncRows();
    if (!wasExpanded && this.chapterRowsByBook.get(bookUrl) === undefined) {
      this.loadChapterRows(bookUrl);
    }
  }

  /**
   * 取一本书的目录并算成章节项。
   *
   * 在线书的目录不在 chapters 表里（那是本地导入书的表），必须走 `loadChapters`：
   * 它按 `isOnlineBook` 分支从书源网络抓目录，等价于上游 `CacheBook` 的 `BookHelp.getChapterList`。
   * 早前误用 `getChapterList(context, bookUrl)` 只查本地表，在线书恒得到 0 章，展开后是空白。
   */
  private async loadChapterRows(bookUrl: string): Promise<void> {
    const book = this.bookByUrl.get(bookUrl);
    if (book === undefined || appContainer().book.isOnlineBook(book) !== true) {
      return;
    }
    if (this.chapterRowsByBook.get(bookUrl) !== undefined) {
      return;
    }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      const chapters = await appContainer().book.loadChapters(context, book);
      this.chapterRowsByBook.set(bookUrl, chapters);
      const chaptersByBookUrl = new Map<string, CacheContractChapterItem[]>(this.uiState.chaptersByBookUrl);
      chaptersByBookUrl.set(bookUrl, chapters.map((chapter: BookChapter) => this.chapterItemOf(bookUrl, chapter)));
      this.updateUiState((state: BookCacheManageUiState) => {
        state.chaptersByBookUrl = chaptersByBookUrl;
        state.version = state.version + 1;
      });
      this.syncRows();
    } catch (_error) {
      this.emit('章节列表读取失败');
    }
  }

  private chapterRowsOf(bookUrl: string): BookChapter[] {
    const rows = this.chapterRowsByBook.get(bookUrl);
    return rows !== undefined ? rows : [];
  }

  /**
   * I-6/I-7 + F-3/F-5/F-6：章节项组装，判据全部走 `resolveChapterCacheStatusKey`（与上游同源）。
   *
   * 四档进度文案按上游 `chapterProgressUi`（`BookCacheManageViewModel.kt:522-543`）还原：
   * CONTENT 未完成 → 无比例 +「下载正文」；CONTENT 完成 → 比例 +「正文已下载」；
   * IMAGES 且 total<=0 → 无比例 +「下载图片」；IMAGES 且 total>0 → 比例 +「图片 N/M」。
   */
  private chapterItemOf(bookUrl: string, chapter: BookChapter): CacheContractChapterItem {
    const book = this.bookByUrl.get(bookUrl);
    const state = ChapterDownloadQueue.chapterState(bookUrl, chapter.index);
    // F-11：卷标题恒视为已缓存（上游 `BookCacheManageViewModel.kt:497-501`）。
    const isVolume = chapter.isVolume === true;
    const isDownloading = state === 'running';
    // 上游 `:497-501`：下载中的章不算已缓存（正在覆盖写）。
    const cached = isVolume ? true
      : (isDownloading ? false : (book !== undefined && appContainer().book.isChapterCached(book, chapter)));
    const progress = ChapterDownloadQueue.chapterProgressOf(bookUrl, chapter.index);
    let downloadProgress: number = -1;
    let progressLabel: string = '';
    if (isDownloading && progress !== undefined) {
      if (progress.phase === 'content') {
        if (progress.completed >= progress.total && progress.total > 0) {
          downloadProgress = progress.completed / progress.total;
          progressLabel = '正文已下载';
        } else {
          progressLabel = '下载正文';
        }
      } else {
        if (progress.total <= 0) {
          progressLabel = '下载图片';
        } else {
          downloadProgress = progress.completed / progress.total;
          progressLabel = `图片 ${progress.completed}/${progress.total}`;
        }
      }
    }
    const item = new CacheContractChapterItem();
    item.chapterUrl = chapter.url;
    item.title = chapter.title;
    item.index = chapter.index;
    item.isCached = cached;
    item.isWaiting = state === 'queued';
    item.isDownloading = isDownloading;
    item.isPaused = state === 'paused';
    item.isError = state === 'failed';
    item.downloadProgress = downloadProgress;
    item.progressLabel = progressLabel;
    return item;
  }

  /** G-14：可下载章 = 非卷标题、未缓存、且不在暂停/等待/下载中三种状态。 */
  private downloadableChapters(bookUrl: string): BookChapter[] {
    const book = this.bookByUrl.get(bookUrl);
    if (book === undefined) {
      return [];
    }
    const rows = this.chapterRowsOf(bookUrl);
    if (rows.length === 0) {
      return [];
    }
    return rows.filter((chapter: BookChapter) => {
      if (chapter.isVolume === true) {
        return false;
      }
      if (appContainer().book.isChapterCached(book, chapter)) {
        return false;
      }
      const state = ChapterDownloadQueue.chapterState(bookUrl, chapter.index);
      return state !== 'paused' && state !== 'queued' && state !== 'running';
    });
  }

  /** G-1..G-7 + G-12：全局开始。先解冻已暂停的，再按 512 一批入队（上游 `startAllDownloads`）。 */
  private startAllDownloads(): void {
    if (ChapterDownloadQueue.resume()) {
      this.scheduleRuntimeStatusRefresh();
      this.flushRuntimeStatusRefresh();
      return;
    }
    let count = 0;
    for (const item of this.visibleItems()) {
      const book = this.bookByUrl.get(item.bookUrl);
      if (book === undefined || appContainer().book.isOnlineBook(book) !== true) {
        continue;
      }
      const pending = this.downloadableChapters(item.bookUrl);
      for (let start = 0; start < pending.length; start += CACHE_DOWNLOAD_BATCH_SIZE) {
        const batch = pending.slice(start, start + CACHE_DOWNLOAD_BATCH_SIZE);
        ChapterDownloadQueue.enqueue(book, batch);
        count += batch.length;
      }
    }
    this.scheduleRuntimeStatusRefresh();
    this.flushRuntimeStatusRefresh();
    if (count > 0) {
      this.emit(`已加入缓存队列: ${count} 章`);
    } else {
      this.emit('没有可缓存的章节');
    }
  }

  /** G-1..G-7：全局停止。上游 `stopAllDownloads` = `CacheBook.pause(context)`，可恢复。 */
  private stopAllDownloads(): void {
    ChapterDownloadQueue.pauseAll();
    this.scheduleRuntimeStatusRefresh();
    this.flushRuntimeStatusRefresh();
  }

  /** G-8：单本开始。先 `resumeBook` 解冻，再入队（上游 `startBookDownload`）。 */
  private startBookDownload(bookUrl: string): void {
    const book = this.bookByUrl.get(bookUrl);
    if (book === undefined) {
      return;
    }
    if (ChapterDownloadQueue.resumeBook(bookUrl)) {
      this.scheduleRuntimeStatusRefresh(bookUrl);
      this.flushRuntimeStatusRefresh();
      return;
    }
    const pending = this.downloadableChapters(bookUrl);
    if (pending.length === 0) {
      this.emit(this.chapterRowsOf(bookUrl).length === 0 ? '章节还没加载出来，展开后再试' : '没有可缓存的章节');
      return;
    }
    for (let start = 0; start < pending.length; start += CACHE_DOWNLOAD_BATCH_SIZE) {
      ChapterDownloadQueue.enqueue(book, pending.slice(start, start + CACHE_DOWNLOAD_BATCH_SIZE));
    }
    this.scheduleRuntimeStatusRefresh(bookUrl);
    this.flushRuntimeStatusRefresh();
    this.emit(`已加入缓存队列: ${pending.length} 章`);
  }

  private stopBookDownload(bookUrl: string): void {
    ChapterDownloadQueue.pause(bookUrl);
    this.scheduleRuntimeStatusRefresh(bookUrl);
    this.flushRuntimeStatusRefresh();
  }

  /** G-10：单章下载。先 `resumeChapter`，再入队（上游 `downloadChapter`）。 */
  private downloadChapter(bookUrl: string, chapterIndex: number): void {
    const book = this.bookByUrl.get(bookUrl);
    if (book === undefined) {
      return;
    }
    if (ChapterDownloadQueue.resumeChapter(bookUrl, chapterIndex)) {
      this.scheduleRuntimeStatusRefresh(bookUrl);
      this.flushRuntimeStatusRefresh();
      return;
    }
    const chapter = this.chapterRowsOf(bookUrl).find((row: BookChapter) => row.index === chapterIndex);
    if (chapter === undefined) {
      return;
    }
    ChapterDownloadQueue.enqueue(book, [chapter]);
    this.scheduleRuntimeStatusRefresh(bookUrl);
    this.flushRuntimeStatusRefresh();
    this.emit('章节已加入缓存队列');
  }

  private stopChapterDownload(bookUrl: string, chapterIndex: number): void {
    if (ChapterDownloadQueue.pauseChapter(bookUrl, chapterIndex)) {
      this.scheduleRuntimeStatusRefresh(bookUrl);
      this.flushRuntimeStatusRefresh();
    }
  }

  /**
   * H-1/H-2：删整本缓存的确认框。
   *
   * 上游 `BookCacheManageScreen.kt:651-670` 是
   * `AppAlertDialog(show = item != null, title = stringResource(R.string.delete),
   *  text = stringResource(R.string.delete_book_cache_message, name),
   *  confirmText = android.R.string.ok, dismissText = android.R.string.cancel)`，
   * 即标题就两个字「删除」、正文带书名、取消在左（描边）、确认在右（填充）。
   */
  private requestDeleteBookCache(bookUrl: string): void {
    const book = this.bookByUrl.get(bookUrl);
    if (book === undefined) {
      return;
    }
    this.pendingDeleteBook = book;
    this.deleteBookMessage = `删除《${this.displayNameOf(bookUrl)}》的全部缓存，并从下载队列移除？`;
    this.openDeleteBookDialog();
  }

  @Builder
  DeleteBookCacheDialog() {
    AppAlertDialog({
      title: '删除',
      text: this.deleteBookMessage,
      confirmText: '确认',
      dismissText: '取消',
      onConfirm: () => {
        const target = this.pendingDeleteBook;
        this.closeDeleteBookDialog();
        if (target !== undefined) {
          this.dispatch(cacheBookIntent('DeleteBookCache', this.bookKey(target)));
        }
      },
      onDismiss: () => {
        this.closeDeleteBookDialog();
      }
    })
  }

  private openDeleteBookDialog(): void {
    this.deleteBookDialogBuilder = (): void => { this.DeleteBookCacheDialog(); };
    this.getUIContext().getPromptAction().openCustomDialog({
      builder: this.deleteBookDialogBuilder,
      autoCancel: true,
      alignment: DialogAlignment.Center,
      onWillDismiss: () => {
        this.deleteBookDialogId = -1;
        this.pendingDeleteBook = undefined;
      }
    }).then((dialogId: number) => {
      this.deleteBookDialogId = dialogId;
    }).catch((error: Error) => {
      console.warn('打开删除缓存对话框失败:', error);
      this.pendingDeleteBook = undefined;
    });
  }

  private closeDeleteBookDialog(): void {
    if (this.deleteBookDialogId >= 0) {
      // closeCustomDialog 声明会抛异常（对话框已被系统回收时抛 100001），必须显式处理：
      // 关一个已经不存在的对话框对用户没有可感知后果，吞掉即可。
      try {
        this.getUIContext().getPromptAction().closeCustomDialog(this.deleteBookDialogId);
      } catch (error) {
        console.warn('关闭删除缓存对话框失败:', error);
      }
      this.deleteBookDialogId = -1;
    }
    this.pendingDeleteBook = undefined;
  }

  private async deleteBookCache(bookUrl: string): Promise<void> {
    const book = this.bookByUrl.get(bookUrl);
    if (book === undefined) {
      return;
    }
    // 上游 `BookCacheManageViewModel.kt:795-806`：先 `CacheBook.removeAwait` 摘队列，再清磁盘缓存；
    // 成功提示「缓存已删除」，失败提示「删除缓存失败\n<原因>」（`:800`/`:802`）。
    try {
      ChapterDownloadQueue.stop(bookUrl);
      if (appContainer().book.isOnlineBook(book) === true) {
        appContainer().book.clearOnlineBookCache(book);
      } else {
        appContainer().book.discardImportedCopy(book);
      }
      this.chapterRowsByBook.delete(bookUrl);
      await this.reloadBook(bookUrl);
      this.emit('缓存已删除');
    } catch (error) {
      const reason = error instanceof Error ? error.message : '';
      this.emit(reason.length > 0 ? `删除缓存失败\n${reason}` : '删除缓存失败');
    }
  }

  /**
   * H-3：删单章缓存的确认框（上游 `BookCacheManageScreen.kt:672-685`，同款 `AppAlertDialog`）。
   */
  private requestDeleteChapterCache(bookUrl: string, chapterIndex: number): void {
    const book = this.bookByUrl.get(bookUrl);
    const chapter = this.chapterRowsOf(bookUrl).find((row: BookChapter) => row.index === chapterIndex);
    if (book === undefined || chapter === undefined) {
      return;
    }
    this.pendingDeleteChapterBook = book;
    this.pendingDeleteChapter = chapter;
    this.deleteChapterMessage = `删除章节缓存：${chapter.title}？`;
    this.openDeleteChapterDialog();
  }

  @Builder
  DeleteChapterCacheDialog() {
    AppAlertDialog({
      title: '删除',
      text: this.deleteChapterMessage,
      confirmText: '确认',
      dismissText: '取消',
      onConfirm: () => {
        const targetBook = this.pendingDeleteChapterBook;
        const targetChapter = this.pendingDeleteChapter;
        this.closeDeleteChapterDialog();
        if (targetBook !== undefined && targetChapter !== undefined) {
          this.dispatch(cacheDeleteChapterIntent(this.bookKey(targetBook), targetChapter.url, targetChapter.title, targetChapter.index));
        }
      },
      onDismiss: () => {
        this.closeDeleteChapterDialog();
      }
    })
  }

  private openDeleteChapterDialog(): void {
    this.deleteChapterDialogBuilder = (): void => { this.DeleteChapterCacheDialog(); };
    this.getUIContext().getPromptAction().openCustomDialog({
      builder: this.deleteChapterDialogBuilder,
      autoCancel: true,
      alignment: DialogAlignment.Center,
      onWillDismiss: () => {
        this.deleteChapterDialogId = -1;
        this.pendingDeleteChapterBook = undefined;
        this.pendingDeleteChapter = undefined;
      }
    }).then((dialogId: number) => {
      this.deleteChapterDialogId = dialogId;
    }).catch((error: Error) => {
      console.warn('打开删除章节缓存对话框失败:', error);
      this.pendingDeleteChapterBook = undefined;
      this.pendingDeleteChapter = undefined;
    });
  }

  private closeDeleteChapterDialog(): void {
    if (this.deleteChapterDialogId >= 0) {
      // 同 closeDeleteBookDialog：closeCustomDialog 会抛，吞掉。
      try {
        this.getUIContext().getPromptAction().closeCustomDialog(this.deleteChapterDialogId);
      } catch (error) {
        console.warn('关闭删除章节缓存对话框失败:', error);
      }
      this.deleteChapterDialogId = -1;
    }
    this.pendingDeleteChapterBook = undefined;
    this.pendingDeleteChapter = undefined;
  }

  private async deleteChapterCache(bookUrl: string, chapterUrl: string, chapterTitle: string, chapterIndex: number): Promise<void> {
    const book = this.bookByUrl.get(bookUrl);
    const chapter = this.chapterRowsOf(bookUrl).find((row: BookChapter) => row.index === chapterIndex);
    if (book === undefined || chapter === undefined) {
      return;
    }
    // 上游 `BookCacheManageViewModel.kt:833-857`：`BookHelp.delContent` 成功提示「章节缓存已删除」，
    // 失败提示「删除章节缓存失败\n<原因>」。本地 `deleteOnlineChapterCache` 返回是否真的删到了文件。
    try {
      const deleted = appContainer().book.deleteOnlineChapterCache(book, chapter);
      await this.reloadBook(bookUrl);
      this.emit(deleted ? '章节缓存已删除' : '这一章本来就没有缓存');
    } catch (error) {
      const reason = error instanceof Error ? error.message : '';
      this.emit(reason.length > 0 ? `删除章节缓存失败\n${reason}` : '删除章节缓存失败');
    }
  }

  /** C-1..C-8：分组菜单项（「全部」+「网络未分组」+ 各分组）。 */
  private cacheGroupItems(): UiMenuItem[] {
    const items: UiMenuItem[] = [];
    items.push({ key: `${CACHE_GROUP_ID_ALL}`, title: '全部', selected: this.selectedGroupId === CACHE_GROUP_ID_ALL });
    items.push({
      key: `${CACHE_GROUP_ID_NET_NONE}`,
      title: Strings.get('net_no_group'),
      selected: this.selectedGroupId === CACHE_GROUP_ID_NET_NONE
    });
    for (const group of this.groups) {
      items.push({
        key: `${group.groupId}`,
        title: group.groupName,
        selected: this.selectedGroupId === group.groupId
      });
    }
    return items;
  }

  private selectGroup(key: string): void {
    const parsed = Number(key);
    this.selectedGroupId = Number.isNaN(parsed) ? CACHE_GROUP_ID_ALL : parsed;
    this.cacheGroupMenuVisible = false;
    // D-8：换分组会换掉整份可见集合，重算行数组。
    this.syncRows();
  }

  @Builder
  CacheGroupMenu() {
    UiMenuPanel({
      items: this.cacheGroupItems(),
      panelWidth: PROFILE_MENU_WIDTH,
      onSelect: (key: string) => this.selectGroup(key)
    })
  }

  @Builder
  topNavSlot() {
    TopBarBackButton({ onSelect: () => this.onBack() })
  }

  @Builder
  topActions() {
    Row() {
      TopBarButton({
        icon: 'search',
        accessibilityLabel: '搜索',
        onSelect: () => {
          this.showSearch = !this.showSearch;
          if (!this.showSearch) {
            this.searchQuery = '';
            this.syncRows();
          }
        }
      })
      // 筛选按钮：把 popup 挂在 Stack 上做锚点（TopBarButton 自身不能 bindPopup）。
      Stack() {
        TopBarButton({
          icon: 'profileFilterAlt',
          accessibilityLabel: Strings.get('a11y_group_filter'),
          onSelect: () => {
            this.cacheGroupMenuVisible = !this.cacheGroupMenuVisible;
          }
        })
      }
      .bindPopup(this.cacheGroupMenuVisible, {
        builder: this.CacheGroupMenu,
        placement: Placement.Bottom,
        popupColor: '#00000000',
        enableArrow: false,
        autoCancel: true,
        width: PROFILE_MENU_WIDTH,
        onStateChange: (event: PopupStateChangeParam) => {
          this.cacheGroupMenuVisible = event.isVisible;
        }
      })
      TopBarButton({
        icon: 'profileRefresh',
        accessibilityLabel: Strings.get('refresh'),
        onSelect: () => {
          this.updateUiState((state: BookCacheManageUiState) => {
            state.isLoading = true;
          });
          this.dispatch(cacheManageIntent('Refresh'));
        }
      })
    }
  }

  /**
   * B-11 + D-8：把两个分区展平成列表行。
   *
   * 行序对齐上游 `cacheSection`：分区标题 → 空态或书卡（展开时紧跟其章节行）→ 下一个分区。
   * 整次替换包在 `animateTo` 里，`LazyForEach` 按 key 复用节点得到位移动画
   * （上游这里是 `Modifier.animateItem()`）。
   */
  private syncRows(): void {
    const next = this.buildRows();
    if (this.rowSource.totalCount() === 0) {
      this.rowSource.setRows(next);
      return;
    }
    this.getUIContext().animateTo({ duration: CACHE_ITEM_MOVE_DURATION, curve: Curve.EaseInOut }, () => {
      this.rowSource.setRows(next);
    });
  }

  private buildRows(): CacheListRow[] {
    const rows: CacheListRow[] = [];
    const visible = this.visibleItems();
    const shelf: BookCacheBookItem[] = [];
    const notShelf: BookCacheBookItem[] = [];
    for (const item of visible) {
      if (item.isNotShelf) {
        notShelf.push(item);
      } else {
        shelf.push(item);
      }
    }
    this.appendSectionRows(rows, Strings.get('cache_section_bookshelf'), Strings.get('cache_empty_bookshelf'), shelf);
    // D-1：只在「全部分组」下显示「未在书架」分区（上游 `if (selectedGroupId == BookGroup.IdAll)`）。
    if (this.selectedGroupId === CACHE_GROUP_ID_ALL) {
      this.appendSectionRows(rows, Strings.get('cache_section_not_in_bookshelf'), Strings.get('cache_empty_not_in_bookshelf'), notShelf);
    }
    return rows;
  }

  private appendSectionRows(rows: CacheListRow[], title: string, emptyText: string, items: BookCacheBookItem[]): void {
    const header = new CacheListRow();
    header.kind = CACHE_ROW_HEADER;
    header.key = `${title}-header`;
    header.sectionTitle = title;
    rows.push(header);
    if (items.length === 0) {
      const empty = new CacheListRow();
      empty.kind = CACHE_ROW_EMPTY;
      empty.key = `${title}-empty`;
      empty.emptyText = emptyText;
      rows.push(empty);
      return;
    }
    for (const item of items) {
      const row = new CacheListRow();
      row.kind = CACHE_ROW_BOOK;
      row.key = `${title}-book-${item.bookUrl}`;
      row.bookUrl = item.bookUrl;
      rows.push(row);
      if (!this.isExpanded(item.bookUrl)) {
        continue;
      }
      const chapters = this.uiState.chaptersByBookUrl.get(item.bookUrl);
      if (chapters === undefined) {
        continue;
      }
      for (const chapter of chapters) {
        const chapterRow = new CacheListRow();
        chapterRow.kind = CACHE_ROW_CHAPTER;
        chapterRow.key = `${title}-chapter-${item.bookUrl}-${chapter.chapterUrl}`;
        chapterRow.bookUrl = item.bookUrl;
        chapterRow.chapterUrl = chapter.chapterUrl;
        rows.push(chapterRow);
      }
    }
  }

  /** B-11：单行渲染（`LazyForEach` 的 itemGenerator 只调这一处）。 */
  @Builder
  cacheRow(row: CacheListRow) {
    if (row.kind === CACHE_ROW_HEADER) {
      this.sectionTitle(row.sectionTitle)
    } else if (row.kind === CACHE_ROW_EMPTY) {
      this.sectionEmpty(row.emptyText)
    } else if (row.kind === CACHE_ROW_BOOK) {
      this.bookRow(row.bookUrl)
    } else {
      this.chapterRowOf(row.bookUrl, row.chapterUrl)
    }
  }

  @Builder
  bookRow(bookUrl: string) {
    CacheBookCard({
      bookUrl: bookUrl,
      bookName: this.displayNameOf(bookUrl),
      bookAuthor: this.displayAuthorOf(bookUrl),
      item: this.findItem(bookUrl),
      stat: this.statOf(bookUrl),
      expanded: this.isExpanded(bookUrl),
      online: this.onlineOf(bookUrl),
      onToggleExpand: () => this.dispatch(cacheBookIntent('ToggleBookExpanded', bookUrl)),
      onStartBookDownload: () => this.dispatch(cacheBookIntent('StartBookDownload', bookUrl)),
      onStopBookDownload: () => this.dispatch(cacheBookIntent('StopBookDownload', bookUrl)),
      onDeleteBook: () => this.requestDeleteBookCache(bookUrl)
    })
  }

  @Builder
  chapterRowOf(bookUrl: string, chapterUrl: string) {
    CacheChapterRow({
      item: this.chapterItemOfUrl(bookUrl, chapterUrl),
      onDownload: () => this.onChapterDownloadRequested(bookUrl, chapterUrl),
      onStop: () => this.onChapterStopRequested(bookUrl, chapterUrl),
      onDelete: () => this.onChapterDeleteRequested(bookUrl, chapterUrl)
    })
  }

  private onlineOf(bookUrl: string): boolean {
    const book = this.bookByUrl.get(bookUrl);
    return book !== undefined && appContainer().book.isOnlineBook(book) === true;
  }

  /** 从已算好的章节项里取一行（行渲染不该重算，`isChapterCached` 要读文件）。 */
  private chapterItemOfUrl(bookUrl: string, chapterUrl: string): CacheContractChapterItem {
    const chapters = this.uiState.chaptersByBookUrl.get(bookUrl);
    if (chapters !== undefined) {
      const found = chapters.find((item: CacheContractChapterItem) => item.chapterUrl === chapterUrl);
      if (found !== undefined) {
        return found;
      }
    }
    const empty = new CacheContractChapterItem();
    empty.chapterUrl = chapterUrl;
    return empty;
  }

  private chapterIndexOf(bookUrl: string, chapterUrl: string): number {
    const found = this.chapterRowsOf(bookUrl).find((row: BookChapter) => row.url === chapterUrl);
    return found !== undefined ? found.index : -1;
  }

  private onChapterDownloadRequested(bookUrl: string, chapterUrl: string): void {
    const index = this.chapterIndexOf(bookUrl, chapterUrl);
    if (index >= 0) {
      this.dispatch(cacheChapterIntent('DownloadChapter', bookUrl, index));
    }
  }

  private onChapterStopRequested(bookUrl: string, chapterUrl: string): void {
    const index = this.chapterIndexOf(bookUrl, chapterUrl);
    if (index >= 0) {
      this.dispatch(cacheChapterIntent('StopChapterDownload', bookUrl, index));
    }
  }

  private onChapterDeleteRequested(bookUrl: string, chapterUrl: string): void {
    const index = this.chapterIndexOf(bookUrl, chapterUrl);
    if (index >= 0) {
      this.requestDeleteChapterCache(bookUrl, index);
    }
  }

  /** D-2：分区标题（上游 `padding(horizontal = 12.dp, vertical = 4.dp)` + `titleSmallEmphasized` + primary）。 */
  @Builder
  sectionTitle(title: string) {
    Text(title)
      .fontSize(TITLE_SMALL_EMPHASIZED)
      .fontColor(this.themeColorAccent)
      .width('100%')
      .padding({ left: CACHE_SECTION_TITLE_PADDING_H, right: CACHE_SECTION_TITLE_PADDING_H, top: CACHE_SECTION_TITLE_PADDING_V, bottom: CACHE_SECTION_TITLE_PADDING_V })
  }

  /** D-4：空态（上游 `TextCard`，`verticalPadding/horizontalPadding = 12.dp`、圆角 8dp）。 */
  @Builder
  sectionEmpty(text: string) {
    Text(text)
      .fontSize(TITLE_SMALL)
      .fontColor(this.themeColorTextSecondary)
      .width('100%')
      .padding({ left: 12, right: 12, top: 12, bottom: 12 })
      .backgroundColor(this.themeColorSurfaceContainer)
      .borderRadius(8)
  }

  build() {
    Column() {
      // 顶栏统一走 AppTopBar（B-2 副标题、B-8 折叠）。
      // 不要再在外面包 margin 让出 appTopInset——AppTopBar 自己按 @StorageProp('appTopInset') 算。
      AppTopBar({
        title: Strings.get('cache_management'),
        subtitle: this.downloadSummary(),
        collapsed: this.collapsedHeader,
        collapseFraction: this.headerFraction,
        hasNavigation: true,
        navigationIcon: () => {
          this.topNavSlot();
        },
        actions: () => {
          this.topActions();
        }
      })

      if (this.showSearch) {
        Row() {
          AppGlyph({ name: 'search', glyphSize: 16, tint: '#C5C7D0' }).margin({ right: 8 })
          TextInput({ placeholder: '筛选书名/作者', text: this.searchQuery })
            .fontSize(TITLE_SMALL).fontColor(this.themeColorTextSecondary).placeholderColor(this.themeColorTextTertiary)
            .backgroundColor(Color.Transparent).layoutWeight(1)
            .id('my_cache_manage_search')
            .onAppear(() => focusControl.requestFocus('my_cache_manage_search'))
            .onChange((value: string) => {
              this.searchQuery = value;
              // D-8：搜索条件变了可见集合就变了，重算行数组才能触发位移动画。
              this.syncRows();
            })
        }.width('calc(100% - 32vp)').height(48).padding({ left: 14, right: 14 })
          .margin({ left: 16, right: 16, top: 8, bottom: 4 })
          .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary))
          .borderRadius(24)
          .transition(TransitionEffect.OPACITY.animation({ duration: DURATION_FADE, curve: Curve.EaseInOut }))
      }

      if (this.uiState.isLoading) {
        // B-9：上游 `if (state.isLoading) { Column(fillMaxSize, Center) { AppCircularProgressIndicator() } }`。
        Column() {
          LoadingProgress().width(40).height(40).color(this.themeColorAccent)
        }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
      } else {
        // B-11：`List` + `LazyForEach` 按需构建，行距 8vp 对齐上游 `spacedBy(8.dp)`。
        List({ space: CACHE_LIST_SPACED, scroller: this.cacheScroller }) {
          LazyForEach(this.rowSource, (row: CacheListRow) => {
            ListItem() {
              this.cacheRow(row)
            }
          }, (row: CacheListRow) => row.key)
        }
        .width('100%')
        .layoutWeight(1)
        .contentStartOffset(4)
        .contentEndOffset(24)
        .padding({ left: 12, right: 12 })
        .edgeEffect(EdgeEffect.None)
        .scrollBar(BarState.Off)
        .cachedCount(3)
        .onDidScroll(() => this.updateHeader())
      }

      // G-1..G-7：FAB（上游 `if (hasRunningDownload || hasDownloadTarget)`）。
      if (this.hasRunningDownload() || this.hasDownloadTarget()) {
        Stack({ alignContent: Alignment.BottomEnd }) {
          AppFab({
            icon: this.hasRunningDownload() ? 'stop' : 'download',
            fabAccessibilityText: this.hasRunningDownload() ? '停止下载' : '开始下载',
            onFabClick: () => {
              if (this.hasRunningDownload()) {
                this.dispatch(cacheManageIntent('StopAllDownloads'));
              } else {
                this.dispatch(cacheManageIntent('StartAllDownloads'));
              }
            }
          })
        }
        .width('100%')
        .padding({ right: 16, bottom: 16 })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
  }
}

/**
 * 缓存页的书籍卡，对齐上游 `BookCacheManageScreen.kt:392-529 BookCacheBookCard`。
 *
 * 与上游的对应关系：
 * - `NormalCard(containerColor = surfaceContainer)` → 本地 `themeColorSurfaceContainer`（E-1）；
 * - 箭头 `animateFloatAsState` → `@Watch` + `animateTo` 改 `arrowAngle`（E-3）；
 * - `TextCard("${cachedCount}/${totalCount}")` → 本地自绘徽标（E-6）；
 * - `AppLinearProgressIndicator(progress)` → 连续进度条（E-7）；
 * - `cache_download_status_summary` 四段汇总 → `statusSummary()`（E-8）；
 * - 两个 `SmallTonalButton` → `SmallTonalIconButton`（E-9/E-10）。
 *
 * B-11 之后章节行不再挂在卡片内部：上游 `cacheSection` 把章节做成列表的同层 item，
 * 本地把展开态交给外层 `List` 追加行，卡片只渲染头部 / 进度 / 按钮三段。
 */
@Component
struct CacheBookCard {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfaceContainer') themeColorSurfaceContainer: string = '#F1F2F6';
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F7F8FA';
  @StorageProp('themeColorOutlineVariant') themeColorOutlineVariant: string = '#C5C7D0';
  @StorageProp('themeColorError') themeColorError: string = '#B3261E';
  /** 上游 `BookCacheBookItem.bookUrl`。 */
  @Prop bookUrl: string = '';
  /** 展示名（私密未授权时为空串，上游 `redactLocked`）。 */
  @Prop bookName: string = '';
  @Prop bookAuthor: string = '';
  /**
   * A-2：契约里的书项（12 字段）。
   *
   * 卡片内部一律按字段算，不调契约类的方法：`@Prop` 会深拷贝传入值，
   * 依赖原型上的方法不稳妥，字段是纯数据一定带得过来。
   */
  @Prop item: BookCacheBookItem | undefined = undefined;
  /** 卡片说明文案要读 `imported`，契约里没有这一项。 */
  @Prop stat: BookCacheStat | undefined = undefined;
  @Prop @Watch('onExpandedChanged') expanded: boolean = false;
  @Prop online: boolean = false;
  onToggleExpand: () => void = () => {};
  onStartBookDownload: () => void = () => {};
  onStopBookDownload: () => void = () => {};
  onDeleteBook: () => void = () => {};
  @State arrowAngle: number = 0;

  aboutToAppear(): void {
    this.arrowAngle = this.expanded ? 90 : 0;
  }

  onExpandedChanged(): void {
    this.getUIContext().animateTo({ duration: CACHE_ARROW_DURATION, curve: Curve.EaseInOut }, () => {
      this.arrowAngle = this.expanded ? 90 : 0;
    });
  }

  private cachedCount(): number {
    return this.item !== undefined ? this.item.cachedCount : 0;
  }

  private totalCount(): number {
    return this.item !== undefined ? this.item.totalCount : 0;
  }

  /** E-7：进度 = cachedCount / totalCount（上游 `progress`）。 */
  private progressPercent(): number {
    const total = this.totalCount();
    if (total <= 0) {
      return 0;
    }
    return Math.max(0, Math.min(100, Math.round((this.cachedCount() * 100) / total)));
  }

  /** E-8：上游 `cache_download_status_summary` 四段（中点分隔，与顶栏副标题的竖线分隔是两个文案）。 */
  private statusSummary(): string {
    if (this.item === undefined) {
      return '';
    }
    return `下载中 ${this.item.downloadingCount} · 等待 ${this.item.waitingCount} · 暂停 ${this.item.pausedCount} · 失败 ${this.item.errorCount}`;
  }

  /** E-9：有任务或还没缓存完才显示开始/停止按钮（上游同款条件）。 */
  private showDownloadButton(): boolean {
    if (this.item === undefined) {
      return false;
    }
    const hasTask = this.item.waitingCount > 0 || this.item.downloadingCount > 0 || this.item.pausedCount > 0;
    return hasTask || this.item.cachedCount < this.item.totalCount;
  }

  private isDownloadingNow(): boolean {
    return this.item !== undefined && (this.item.waitingCount > 0 || this.item.downloadingCount > 0);
  }

  /** E-12：无障碍合成语义（上游 `semantics { contentDescription; stateDescription; role }`）。 */
  private bookDescription(): string {
    const percent = this.progressPercent();
    // E-5：上游 `BookCacheManageScreen.kt:422-428` 是
    // `stringResource(R.string.a11y_cache_book_item, item.name, item.author, progressDescription, statusSummary)`，
    // 作者原样拼进去；作者为空时上游就是空串，本地不再补「作者未知」。
    return `${this.bookName}，${this.bookAuthor}，已缓存 ${this.cachedCount()}/${this.totalCount()} 章，进度 ${percent}%，${this.statusSummary()}`;
  }

  @Builder
  countBadge() {
    Text(`${this.cachedCount()}/${this.totalCount()}`)
      .fontSize(LABEL_SMALL_EMPHASIZED)
      .fontColor(this.themeColorTextPrimary)
      .padding({ left: CACHE_COUNT_BADGE_PADDING_H, right: CACHE_COUNT_BADGE_PADDING_H, top: CACHE_COUNT_BADGE_PADDING_V, bottom: CACHE_COUNT_BADGE_PADDING_V })
      .backgroundColor(this.themeColorSurfaceContainerLow)
      .borderRadius(CACHE_COUNT_BADGE_RADIUS)
  }

  build() {
    Column({ space: CACHE_CARD_SPACED }) {
      Row({ space: CACHE_CHAPTER_SPACED }) {
        AppGlyph({ name: 'keyboardArrowRight', glyphSize: CACHE_ARROW_SIZE, tint: this.themeColorAccent })
          .rotate({ angle: this.arrowAngle })
        Column() {
          Text(this.bookName)
            .fontSize(TITLE_SMALL_EMPHASIZED).fontColor(this.themeColorTextPrimary)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
          // E-5：上游 `:470` 直接 `item.author`，作者为空就渲染空串，不补「作者未知」。
          Text(this.bookAuthor)
            .fontSize(LABEL_SMALL_EMPHASIZED).fontColor(this.themeColorTextSecondary)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        this.countBadge()
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
      // E-12：上游 `semantics { contentDescription = bookDescription; stateDescription = expandedState; role = Button }`。
      // ArkTS 没有 `semantics {}` 合并块，按能力可用面拆开：
      // - `accessibilityGroup(true)`（since 12）把子节点合并成一个无障碍节点；
      // - `accessibilityRole(AccessibilityRoleType.BUTTON)`（since 18）对应 `role = Role.Button`；
      // - `stateDescription` 的原生对应物 `accessibilityStateDescription` since 23，
      //   本仓基线已抬到 26.0.0，可用；此处仍把「展开态」并进 description，保持与上游 semantics 单节点语义一致；
      // - `contentDescription` 对应 `accessibilityDescription`（since 10）。
      //   注意不能只靠 `accessibilityText`：`accessibilityGroup(true)` 时 dump 出来的 text
      //   仍是子节点拼接（实测「长生：别人修仙我练武, 吃鱼的老驴, 2/624」），
      //   而 `description` 才是我们设的那一份，所以完整描述必须落到 description。
      .accessibilityGroup(true)
      .accessibilityRole(AccessibilityRoleType.BUTTON)
      // 上游 `BookCacheManageScreen.kt:420`：`if (expanded) R.string.a11y_expanded else R.string.a11y_collapsed`。
      .accessibilityDescription(`${this.bookDescription()}，${this.expanded ? Strings.get('a11y_expanded') : Strings.get('a11y_collapsed')}`)
      .accessibilityLevel('yes')
      .onClick(() => this.onToggleExpand())

      // E-7：连续进度条（上游 `AppLinearProgressIndicator(progress = item.progress)`）。
      Progress({ value: this.progressPercent(), total: 100, type: ProgressType.Linear })
        .width('100%')
        .height(4)
        .color(this.themeColorAccent)
        .backgroundColor(this.themeColorOutlineVariant)

      Row({ space: CACHE_CHAPTER_SPACED }) {
        Text(this.statusSummary())
          .fontSize(LABEL_MEDIUM_EMPHASIZED).fontColor(this.themeColorTextSecondary)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
        if (this.showDownloadButton()) {
          SmallTonalIconButton({
            icon: this.isDownloadingNow() ? 'stop' : 'playArrow',
            label: this.isDownloadingNow() ? `暂停《${this.bookName}》的下载` : `开始下载《${this.bookName}》`,
            onSelect: () => {
              if (this.isDownloadingNow()) {
                this.onStopBookDownload();
              } else {
                this.onStartBookDownload();
              }
            }
          })
        }
        SmallTonalIconButton({
          icon: 'delete',
          label: `删除《${this.bookName}》的缓存`,
          onSelect: () => this.onDeleteBook()
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      // 非在线书没有章节行（上游同样只对在线书展开章节），展开时给一句状态说明。
      if (this.expanded && this.online !== true) {
        Text(this.stat !== undefined && this.stat.imported
          ? '正文已在应用内导入，缓存即整本文件。'
          : '应用内正文副本已删除，可用「恢复本地书」找回。')
          .fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary).width('100%')
      }
    }
    .width('100%')
    .padding(CACHE_CARD_PADDING)
    .backgroundColor(this.themeColorSurfaceContainer)
    .borderRadius(CACHE_CARD_RADIUS)
  }
}

/**
 * 缓存页的章节行，对齐上游 `BookCacheManageScreen.kt:531-625 BookCacheChapterRow`。
 *
 * 与上游的对应关系：
 * - 内边距 `padding(horizontal = 12.dp, vertical = 4.dp)` + `spacedBy(8.dp)`（F-1）；
 * - 标题 `titleSmallEmphasized`（F-2）；
 * - 状态 8 档（F-3）与三态色 `isError→error / isCached→primary / else→onSurfaceVariant`（F-4）；
 * - 下载中显示进度条（F-5）、`progressLabel` 优先（F-6）；
 * - 停止/下载按钮二选一（F-7/F-8）、删除按钮恒显示（F-9）。
 */
@Component
struct CacheChapterRow {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorError') themeColorError: string = '#B3261E';
  @StorageProp('themeColorOutlineVariant') themeColorOutlineVariant: string = '#C5C7D0';
  /** A-2：契约里的章节项（10 字段，`downloadProgress = -1` 表示上游的 null）。 */
  @Prop item: CacheContractChapterItem = new CacheContractChapterItem();
  onDownload: () => void = () => {};
  onStop: () => void = () => {};
  onDelete: () => void = () => {};

  /** F-3：状态文案（`resolveChapterCacheStatusKey` 与上游同源，直接传字段避开同名类型冲突）。 */
  private statusText(): string {
    const key = resolveChapterCacheStatusKey(
      this.item.isDownloading,
      this.item.isWaiting,
      this.item.isPaused,
      this.item.isError,
      this.item.isCached,
      this.item.progressLabel.length > 0
    );
    return chapterStatusText(key, this.item.progressLabel);
  }

  /** F-4：三态色（错误 > 已缓存 > 其余）。 */
  private statusColor(): ResourceColor {
    if (this.item.isError) {
      return this.themeColorError;
    }
    if (this.item.isCached) {
      return this.themeColorAccent;
    }
    return this.themeColorTextTertiary;
  }

  /** F-5：只有下载中才画进度条。 */
  private progressPercent(): number {
    if (this.item.downloadProgress < 0) {
      return 0;
    }
    return Math.max(0, Math.min(100, Math.round(this.item.downloadProgress * 100)));
  }

  /** F-6：有实时标签就用标签，否则用百分比文案。 */
  private progressDescription(): string {
    const label = this.item.progressLabel;
    if (label.length > 0) {
      return label;
    }
    return `章节下载进度 ${this.progressPercent()}%`;
  }

  build() {
    Row({ space: CACHE_CHAPTER_SPACED }) {
      Column() {
        Text(this.item.title)
          .fontSize(TITLE_SMALL_EMPHASIZED).fontColor(this.themeColorTextPrimary)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
        Text(this.statusText())
          .fontSize(LABEL_SMALL).fontColor(this.statusColor())
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
        if (this.item.isDownloading) {
          Progress({ value: this.progressPercent(), total: 100, type: ProgressType.Linear })
            .width('100%')
            .height(3)
            .margin({ top: 4 })
            .color(this.themeColorAccent)
            .backgroundColor(this.themeColorOutlineVariant)
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      // F-10：上游用 `semantics(mergeDescendants = true) { contentDescription = chapterDescription }`
      // 把标题与状态合成一个无障碍节点。ArkTS 的等价能力是 `accessibilityGroup(true)`；
      // 内容仍要放 `accessibilityDescription`——`accessibilityGroup(true)` 下 `accessibilityText`
      // 会被子节点拼接文本覆盖（书卡实测），description 才是我们设的那一份。
      .accessibilityGroup(true)
      .accessibilityDescription(`${this.item.title}，${this.statusText()}`)
      .accessibilityLevel('yes')

      // F-7/F-8：等待中或下载中 → 停止；已暂停或未缓存 → 下载（暂停时文案是「继续」）。
      if (this.item.isWaiting || this.item.isDownloading) {
        SmallTonalIconButton({
          icon: 'stop',
          label: `暂停章节下载：${this.item.title}`,
          onSelect: () => this.onStop()
        })
      } else if (this.item.isPaused || !this.item.isCached) {
        SmallTonalIconButton({
          icon: 'download',
          label: this.item.isPaused ? `继续章节下载：${this.item.title}` : `下载章节：${this.item.title}`,
          onSelect: () => this.onDownload()
        })
      }
      // F-9：删除按钮恒显示。
      SmallTonalIconButton({
        icon: 'delete',
        label: `删除章节缓存：${this.item.title}`,
        onSelect: () => this.onDelete()
      })
    }
    .width('100%')
    .padding({ left: CACHE_CHAPTER_PADDING_H, right: CACHE_CHAPTER_PADDING_H, top: CACHE_CHAPTER_PADDING_V, bottom: CACHE_CHAPTER_PADDING_V })
    .alignItems(VerticalAlign.Center)
  }
}



@Component
struct ReadRecordOptionRow {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @Prop icon: AppGlyphName = 'info';
  @Prop title: string = '';
  @Prop detail: string = '';
  onSelect: () => void = () => {};

  build() {
    Row() {
      AppGlyph({ name: this.icon, glyphSize: 19, tint: this.themeColorAccent }).width(32)
      Column() {
        Text(this.title).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
        Text(this.detail).fontSize(BODY_SMALL).fontColor(this.themeColorTextTertiary).margin({ top: 3 })
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
    }.width('100%').padding({ left: 16, right: 16, top: 10, bottom: 10 })
      .onClick(() => this.onSelect())
  }
}

@Component
export struct AboutAppPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#E7E8EC';
  /** 返回：页面形态参数，不进业务状态（上游 `AboutScreen(onBack)` 同口径）。 */
  onBack: () => void = () => {};
  /** 业务状态：对齐上游 `AboutScreen(state = state, onIntent = onIntent)`。 */
  @Prop @Watch('onStateChanged') state: AboutUiState = emptyAboutUiState();
  onIntent: (intent: AboutIntent) => void = (_intent: AboutIntent) => {};
  /**
   * 版本号。上游是 `AboutScreen(versionName: String = appInfo.versionName)`，
   * 默认值取自应用自身；本地同样在 `aboutToAppear` 里读 `bundleManager`，
   * 宿主不需要传。
   */
  @Prop versionName: string = '';
  @State collapsedHeader: boolean = false;
  /**
   * 三个弹层的显隐。
   *
   * 上游 `AboutOverlays` 用一个 `renderedSheet` 状态 + `delay(300)` 延迟清空，
   * 因为 Compose 的 ModalBottomSheet 需要旧内容播关闭动画。ArkUI 的 `bindSheet`
   * 由平台负责收场动画，所以这里按 `state.sheet.kind` 拆成三个独立布尔量，
   * 各挂一个 bindSheet —— 一个节点只能挂一个 bindSheet，拆分是平台约束。
   */
  @State showMarkdownSheet: boolean = false;
  @State showCrashLogsSheet: boolean = false;
  @State showUpdateSheet: boolean = false;
  /** Markdown 弹层内容（`AboutSheet.Markdown`）。 */
  @State markdownTitle: string = '';
  @State markdownContent: string = '';
  /** 「检查更新中」对话框 id（-1 表示未打开），对齐上游 `AboutDialog.CheckingUpdate`。 */
  private checkingDialogId: number = -1;
  private checkingDialogBuilder: (() => void) | undefined = undefined;
  private aboutScroller: Scroller = new Scroller();

  aboutToAppear(): void {
    this.loadVersionName();
    this.onStateChanged();
  }

  aboutToDisappear(): void {
    this.closeCheckingDialog();
  }

  private async loadVersionName(): Promise<void> {
    if (this.versionName.length > 0) {
      return;
    }
    try {
      const bundleInfo = await bundleManager.getBundleInfoForSelf(
        bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_APPLICATION
      );
      this.versionName = bundleInfo.versionName;
    } catch (_) {
      this.versionName = '版本信息不可用';
    }
  }

  /**
   * 把 `state.sheet` / `state.dialog` 的判别值同步到本地的显隐开关。
   *
   * 上游 `AboutOverlays` 用 `LaunchedEffect(currentSheet)` 做同一件事；本地
   * `@Watch` 收到的是整个 state（容器每次 mutate 都推新对象），所以直接按
   * `kind` 重算三个布尔量，不做增量比较。
   */
  private onStateChanged(): void {
    const kind: string = this.state.sheet.kind;
    this.showMarkdownSheet = kind === 'Markdown';
    this.showCrashLogsSheet = kind === 'CrashLogs';
    this.showUpdateSheet = kind === 'Update';
    if (kind === 'Markdown') {
      this.markdownTitle = this.state.sheet.title;
      this.markdownContent = this.state.sheet.content;
    } else {
      // 离开 Markdown 档就把正文清掉：崩溃日志面板的「第二档」靠 `markdownTitle` 非空判断，
      // 不清会残留上一次读到的内容（实测点「免责声明」再点「崩溃日志」，弹层标题仍是「免责声明」）。
      this.markdownTitle = '';
      this.markdownContent = '';
    }
    const wantChecking: boolean = this.state.dialog !== undefined && this.state.dialog.kind === 'CheckingUpdate';
    if (wantChecking && this.checkingDialogId < 0) {
      this.openCheckingDialog();
    } else if (!wantChecking && this.checkingDialogId >= 0) {
      this.closeCheckingDialog();
    }
  }

  /** 上游 `AboutOverlays` 末尾的 `AppAlertDialog(show = state.dialog is CheckingUpdate)`。 */
  private openCheckingDialog(): void {
    this.checkingDialogBuilder = (): void => { this.CheckingContent(); };
    this.getUIContext().getPromptAction().openCustomDialog({
      builder: this.checkingDialogBuilder,
      autoCancel: false,
      alignment: DialogAlignment.Center,
      onWillDismiss: () => {
        this.checkingDialogId = -1;
        this.onIntent(aboutIntentDismissDialog());
      }
    }).then((id: number) => {
      this.checkingDialogId = id;
    }).catch((error: Error) => {
      console.warn('打开检查更新对话框失败:', error);
    });
  }

  private closeCheckingDialog(): void {
    if (this.checkingDialogId >= 0) {
      this.getUIContext().getPromptAction().closeCustomDialog(this.checkingDialogId);
      this.checkingDialogId = -1;
    }
  }

  private updateHeader(): void {
    const offset = this.aboutScroller.currentOffset().yOffset;
    const shouldCollapse = offset > HEADER_COLLAPSE_THRESHOLD ? true : offset < HEADER_EXPAND_THRESHOLD ? false : this.collapsedHeader;
    if (shouldCollapse !== this.collapsedHeader) {
      // 顶部折叠是位移，用弹簧收尾更自然；弹簧不吃 duration，删掉（写了也不生效）。
      this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
        this.collapsedHeader = shouldCollapse;
      });
    }
  }

  /** 当前更新弹层里的信息（`AboutSheet.Update` 才有）。 */
  private updateInfo(): AboutSheetUpdateInfo | undefined {
    return this.state.sheet.kind === 'Update' ? this.state.sheet.updateInfo : undefined;
  }

  private updateMode(): UpdateMode {
    return this.state.sheet.mode;
  }

  /** 上游 `UpdateSheet` 的标题：`UPDATE -> check_update`、`VIEW_LOG -> about_installed_version_title`。 */
  private updateSheetTitle(): string {
    return this.updateMode() === UpdateMode.VIEW_LOG ? '当前版本' : '检查更新';
  }

  /** 上游 `Build.SUPPORTED_ABIS.firstOrNull() ?: "unknown"`。 */
  private primaryAbi(): string {
    const abis = platformSupportedAbis();
    return abis.length > 0 ? abis[0] : 'unknown';
  }

  @Builder
  private CheckingContent() {
    Row() {
      LoadingProgress().width(28).height(28).color(this.themeColorTextSecondary)
    }
    .width(96).height(96).justifyContent(FlexAlign.Center)
    .backgroundColor(this.themeColorSurfaceSecondary).borderRadius(16)
  }

  @Builder
  private InfoRow(label: string, value: string, accent: boolean) {
    Row() {
      Text(label).fontSize(BODY_MEDIUM).fontColor(this.themeColorTextSecondary)
      Blank().width(8)
      Text(value).fontSize(BODY_MEDIUM)
        .fontColor(accent ? '#7FA6FF' : this.themeColorTextTertiary)
    }
    .width('100%').padding({ bottom: 4 })
  }

  /**
   * 更新弹层，对齐上游 `ui/about/AboutSheets.kt:64 UpdateSheet`。
   *
   * `UPDATE` 模式：当前版本 / 新版本 / ABI / 渠道 四行 + 更新日志 + 底部「更新」按钮；
   * `VIEW_LOG` 模式：只有大号版本号 + 更新日志，没有按钮。
   */
  @Builder
  private UpdateSheetContent() {
    Column() {
      if (this.updateMode() === UpdateMode.UPDATE) {
        this.InfoRow('当前版本', this.versionName, false)
        this.InfoRow('新版本', this.updateInfo() === undefined ? '' : (this.updateInfo() as AboutSheetUpdateInfo).versionName, true)
        this.InfoRow('ABI', this.primaryAbi(), false)
        this.InfoRow(Strings.get('about_update_channel'), this.state.updateToVariant, false)
        Blank().height(4)
      } else {
        Text(this.versionName).fontSize(HEADLINE_MEDIUM).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary).width('100%').padding({ bottom: 16 })
      }
      Scroll() {
        Column() {
          MarkdownIntro({
            source: this.updateInfo() === undefined ? '' : (this.updateInfo() as AboutSheetUpdateInfo).changelog,
            textColor: this.themeColorTextSecondary,
            bodySize: BODY_LARGE,
            bodyLineHeight: BODY_LARGE_LINE_HEIGHT
          })
          Blank().height(8)
        }.width('100%')
      }
      .width('100%').scrollBar(BarState.Auto).constraintSize({ maxHeight: 480 })
      if (this.updateMode() === UpdateMode.UPDATE) {
        Blank().height(16)
        Text('更新').fontSize(LABEL_LARGE_EMPHASIZED).fontColor(this.themeColorSurfaceSecondary)
          .textAlign(TextAlign.Center).width('100%').height(44)
          .backgroundColor(this.themeColorTextPrimary).borderRadius(22)
          .onClick(() => this.onIntent(aboutIntentStartDownload()))
      }
    }.width('100%').padding({ left: 16, right: 16, bottom: 16 })
  }

  build() {
    Column() {
      CollapsingSettingsHeader({ title: Strings.get('about'), collapsed: this.collapsedHeader, onBack: () => this.onBack() })
      Scroll(this.aboutScroller) {
        Column() {
          Column() {
            Image($r('app.media.about_cat')).width(72).height(72)
            Blank().height(18)
            Blank().height(5)
            Text('阅读·D').fontSize(TITLE_LARGE).fontWeight(FontWeight.Bold).fontColor(this.themeColorTextPrimary)
            if (this.versionName.length > 0) {
              Text(this.versionName).fontSize(BODY_SMALL).fontColor(this.themeColorTextSecondary).padding({ left: 9, right: 9, top: 4, bottom: 4 })
                .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated)).borderRadius(8).margin({ top: 3 })
            }
            Text(Strings.get('about_description')).fontSize(BODY_SMALL).fontColor(this.themeColorTextTertiary).margin({ top: 4 })
          }.width('100%').padding({ top: 4, bottom: 8 }).alignItems(HorizontalAlign.Center)

          Row() {
            AboutQuickAction({
              icon: 'about_web', description: '项目主页',
              onSelect: () => this.onIntent(aboutIntentOpenUrl(ABOUT_PROJECT_URL))
            })
            AboutQuickAction({
              icon: 'about_github', description: 'GitHub',
              onSelect: () => this.onIntent(aboutIntentOpenUrl(ABOUT_GITHUB_URL))
            })
            AboutQuickAction({
              icon: 'about_update', description: Strings.get('check_update'),
              onSelect: () => this.onIntent(aboutIntentCheckUpdate())
            })
          }.width('100%').padding({ left: 12, right: 12, bottom: 8 })

          Column() {
            AboutActionRow({
              title: Strings.get('contributors'),
              onSelect: () => this.onIntent(aboutIntentOpenUrl(ABOUT_GITHUB_URL))
            })
            AboutActionRow({
              title: Strings.get('privacy_policy'),
              onSelect: () => this.onIntent(aboutIntentShowMdFile(Strings.get('about_privacy_policy_title'), 'privacyPolicy.md'))
            })
            AboutActionRow({
              title: Strings.get('license'),
              onSelect: () => this.onIntent(aboutIntentShowMdFile(Strings.get('about_license_title'), 'LICENSE.md'))
            })
            AboutActionRow({
              title: '免责声明',
              onSelect: () => this.onIntent(aboutIntentShowMdFile('免责声明', 'disclaimer.md'))
            })
            AboutActionRow({ title: Strings.get('crash_log'), onSelect: () => this.onIntent(aboutIntentShowCrashLogs()) })
            AboutActionRow({ title: Strings.get('save_log'), onSelect: () => this.onIntent(aboutIntentSaveLog()) })
            AboutActionRow({ title: Strings.get('create_heap_dump'), last: true, onSelect: () => this.onIntent(aboutIntentCreateHeapDump()) })
          }.width('100%').padding({ top: 2, bottom: 2 }).backgroundColor(this.themeColorSurfaceSecondary).borderRadius(14)
        }.padding({ left: 16, right: 16, top: 4, bottom: 18 })
      }.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false }).layoutWeight(1).scrollBar(BarState.Off).onScroll(() => this.updateHeader())

      // Markdown 弹层（隐私政策 / 许可证 / 免责声明 / 崩溃日志正文），
      // 对齐上游 `AboutSheets.kt:33 MarkdownSheet`：标题 + 可滚动 Markdown 正文。
      Row().width(0).height(0)
        .bindSheet(this.showMarkdownSheet, this.MarkdownSheetContent(), {
          height: SheetSize.FIT_CONTENT,
          dragBar: true,
          showClose: false,
          backgroundColor: this.themeColorSurfaceTertiary,
          onDisappear: () => {
            this.showMarkdownSheet = false;
            this.onIntent(aboutIntentDismissSheet());
          }
        })
      // 崩溃日志弹层，对齐上游 `ui/widget/components/log/CrashLogSheet.kt`。
      Row().width(0).height(0)
        .bindSheet(this.showCrashLogsSheet, this.CrashLogSheet(), {
          height: SheetSize.FIT_CONTENT,
          dragBar: true,
          showClose: false,
          backgroundColor: this.themeColorSurfaceTertiary,
          onDisappear: () => {
            this.showCrashLogsSheet = false;
            this.onIntent(aboutIntentDismissSheet());
          }
        })
      // 更新弹层，对齐上游 `AboutSheets.kt:64 UpdateSheet`。
      Row().width(0).height(0)
        .bindSheet(this.showUpdateSheet, this.UpdateSheetContent(), {
          height: SheetSize.FIT_CONTENT,
          dragBar: true,
          showClose: false,
          backgroundColor: this.themeColorSurfaceTertiary,
          onDisappear: () => {
            this.showUpdateSheet = false;
            this.onIntent(aboutIntentDismissSheet());
          }
        })
    }.width('100%').height('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
  }

  /**
   * Markdown 弹层，对齐上游 `AboutSheets.kt:33 MarkdownSheet`。
   *
   * 上游结构：`AppModalBottomSheet(title, endAction = null)` 内容为
   * `SelectionContainer { Column(verticalScroll) { MarkdownBlock(content); Spacer(heightIn(min=16.dp)) } }`。
   * 本地用 `MarkdownIntro` 渲染同一份 Markdown（它只认标题/粗斜/图片/链接/代码块五类，
   * 表格原样等宽输出 —— 见该组件头注释）。
   */
  @Builder
  private MarkdownSheetContent() {
    Column() {
      Text(this.markdownTitle)
        .fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%').textAlign(TextAlign.Center).padding({ bottom: 16 })
      Scroll() {
        Column() {
          MarkdownIntro({
            source: this.markdownContent,
            textColor: this.themeColorTextSecondary,
            bodySize: BODY_LARGE,
            bodyLineHeight: BODY_LARGE_LINE_HEIGHT
          })
          Blank().height(16)
        }.width('100%')
      }
      .width('100%').scrollBar(BarState.Auto).constraintSize({ maxHeight: 520 })
    }.width('100%').padding({ left: 16, right: 16, bottom: 16 })
  }

  /**
   * 崩溃日志面板，对齐上游 `ui/widget/components/log/CrashLogSheet.kt`（67 行）。
   *
   * 上游结构：`AppModalBottomSheet(title = crash_log, endAction = MediumTonalButton(DeleteSweep, clear))`，
   * 内容为空时 `EmptyMessage(no_crash_logs)`，否则 `LazyColumn` 逐条 `AppText(fileDoc.name)`，
   * 点击 `onReadFile(fileDoc)`。读到的正文由上游切到 `MarkdownSheet` 展示；这里因为
   * 一个节点只能挂一个 bindSheet，用 `crashLogTitle` 非空作为「第二档」标记，
   * 在同一面板里换成「标题 + 正文滚动区 + 返回」。
   */
  @Builder
  private CrashLogSheet() {
    Column() {
      Stack({ alignContent: Alignment.Center }) {
        Text(this.markdownTitle.length > 0 ? this.markdownTitle : Strings.get('crash_log'))
          .fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          .padding({ left: 56, right: 56 })
        Row() {
          Blank()
          if (this.markdownTitle.length > 0) {
            // 第二档：返回列表。上游 MarkdownSheet 的返回是关面板，这里退回到列表更顺手。
            Text('返回').fontSize(LABEL_LARGE).fontColor(this.themeColorTextSecondary)
              .padding({ left: 12, right: 12, top: 4, bottom: 4 })
              .onClick(() => {
                this.markdownTitle = '';
                this.markdownContent = '';
                this.onIntent(aboutIntentShowCrashLogs());
              })
          } else {
            Text('清空').fontSize(LABEL_LARGE).fontColor(this.themeColorTextSecondary)
              .padding({ left: 12, right: 12, top: 4, bottom: 4 })
              .onClick(() => this.onIntent(aboutIntentClearCrashLogs()))
          }
        }.width('100%')
      }.width('100%').padding({ bottom: 16 })

      if (this.markdownTitle.length > 0) {
        Scroll() {
          Text(this.markdownContent)
            .fontSize(BODY_SMALL).fontColor(this.themeColorTextSecondary)
            .width('100%').textAlign(TextAlign.Start)
        }
        .width('100%').scrollBar(BarState.Auto).constraintSize({ maxHeight: 420 })
      } else if (this.state.crashLogFiles.length === 0) {
        Text(Strings.get('no_crash_logs')).fontSize(BODY_MEDIUM).fontColor(this.themeColorTextTertiary)
          .width('100%').textAlign(TextAlign.Center).padding({ top: 32, bottom: 32 })
      } else {
        Scroll() {
          Column() {
            ForEach(this.state.crashLogFiles, (item: CrashLogFile) => {
              Text(item.name).fontSize(BODY_MEDIUM).fontColor(this.themeColorTextSecondary)
                .width('100%').maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
                .padding({ left: 4, right: 4, top: 16, bottom: 16 })
                .onClick(() => this.onIntent(aboutIntentReadCrashFile(item)))
            }, (item: CrashLogFile) => item.name)
          }.width('100%')
        }
        .width('100%').scrollBar(BarState.Auto).constraintSize({ maxHeight: 420 })
      }
    }.width('100%').padding({ left: 16, right: 16, bottom: 16 })
  }
}

@Component
struct AboutQuickAction {
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @Prop icon: string = 'about_web';
  @Prop description: string = '';
  onSelect: () => void = () => {};
  build() {
    Column() {
      Stack({ alignContent: Alignment.Center }) {
        Image(this.icon === 'about_github' ? $r('app.media.about_github') :
          (this.icon === 'about_update' ? $r('app.media.about_update') : $r('app.media.about_web')))
          .width(20).height(20).fillColor(this.themeColorTextSecondary).accessibilityText(this.description)
      }.width(36).height(36).backgroundColor(this.themeColorSurfaceElevated).borderRadius(18).onClick(() => this.onSelect())
    }.layoutWeight(1).alignItems(HorizontalAlign.Center)
  }
}

@Component
struct AboutActionRow {
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @Prop title: string = '';
  @Prop last: boolean = false;
  onSelect: () => void = () => {};
  build() {
    Column() {
      Row() {
        Text(this.title).fontSize(PROFILE_ROW_TITLE_SIZE).fontColor(this.themeColorTextSecondary).layoutWeight(1)
      }.width('100%').padding({ left: 16, right: 16, top: 16, bottom: 16 }).onClick(() => this.onSelect())
      if (!this.last) { Row().height(1).width('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary)).margin({ left: 16, right: 16 }) }
    }.width('100%')
  }
}

@Component
export struct AppSettingsHomePage {
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  onBack: () => void = () => {};
  onOpenCategory: (destination: ProfileRoute) => void = (_destination: ProfileRoute) => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};
  @State collapsedHeader: boolean = false;
  private settingsScroller: Scroller = new Scroller();

  private updateHeader(): void {
    const offset = this.settingsScroller.currentOffset().yOffset;
    const shouldCollapse = offset > HEADER_COLLAPSE_THRESHOLD ? true : offset < HEADER_EXPAND_THRESHOLD ? false : this.collapsedHeader;
    if (shouldCollapse !== this.collapsedHeader) {
      // 顶部折叠是位移，用弹簧收尾更自然；弹簧不吃 duration，删掉（写了也不生效）。
      this.getUIContext().animateTo({ curve: curves.springMotion(0.35, 0.86) }, () => {
        this.collapsedHeader = shouldCollapse;
      });
    }
  }
  @StorageProp('themeCardRadius') themeCardRadius: number = 16;
  @StorageProp('themeCardBorderWidth') themeCardBorderWidth: number = 0;
  @StorageProp('themeCardBorderColor') themeCardBorderColor: string = '#6A6D77';
  @StorageProp('themeCardBackground') themeCardBackground: string = '';
  @StorageProp('themeContainerBackground') themeContainerBackground: string = '';
  build() {
    Column() {
      SettingsPageHeader({ title: Strings.get('setting'), collapsed: this.collapsedHeader, onBack: () => this.onBack() })
      Scroll(this.settingsScroller) {
        Column() {
          Column() {
          // 上游 ConfigNavScreen.kt:57-104 是「一个 SplicedColumnGroup + 11 个
          // ClickableSettingItem」，行组件统一走 UiAction（含自带分隔线），
          // 不再手写 SettingsCategoryRow + ThemeItemDivider。
          UiAction({ title: Strings.get('theme_setting'), onSelect: () => this.onOpenCategory(ProfileRoute.APP_THEME_SETTINGS) })
          UiAction({ title: '高级', onSelect: () => this.onOpenCategory(ProfileRoute.APP_OTHER_SETTINGS) })
          UiAction({ title: Strings.get('read_config'), onSelect: () => this.onOpenCategory(ProfileRoute.APP_READ_SETTINGS) })
          UiAction({ title: Strings.get('aloud_config'), detail: Strings.get('multi_role_rule_summary'), onSelect: () => this.onOpenCategory(ProfileRoute.APP_ALOUD_SETTINGS) })
          UiAction({ title: Strings.get('cover_config'), onSelect: () => this.onOpenCategory(ProfileRoute.APP_COVER_SETTINGS) })
          UiAction({ title: Strings.get('download_cache_config'), onSelect: () => this.onOpenCategory(ProfileRoute.APP_DOWNLOAD_CACHE_SETTINGS) })
          UiAction({ title: '备份与恢复', onSelect: () => this.onOpenCategory(ProfileRoute.APP_BACKUP_SETTINGS) })
          UiAction({ title: Strings.get('ai_config'), onSelect: () => this.onOpenCategory(ProfileRoute.APP_AI_SETTINGS) })
          UiAction({ title: Strings.get('translation_config'), onSelect: () => this.onOpenCategory(ProfileRoute.APP_TRANSLATION_SETTINGS) })
          UiAction({ title: Strings.get('privacy'), onSelect: () => this.onOpenCategory(ProfileRoute.APP_PRIVACY_SETTINGS) })
          UiAction({ title: Strings.get('lab_setting'), showDivider: false, onSelect: () => this.onOpenCategory(ProfileRoute.APP_LAB_SETTINGS) })
          }.width('100%').backgroundColor(this.themeCardBackground.length > 0 ? this.themeCardBackground : this.themeColorSurfaceSecondary).borderRadius(this.themeCardRadius).border({ width: this.themeCardBorderWidth, color: this.themeCardBorderColor }).backgroundImage(this.themeContainerBackground.length > 0 ? `file://${this.themeContainerBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
        }.padding({ left: 16, right: 16, top: 8, bottom: 16 })
      }.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false }).layoutWeight(1).scrollBar(BarState.Off).onScroll(() => this.updateHeader())
    }.width('100%').height('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
  }
}

@Component
struct SettingsPageHeader {
  @Prop title: string = '';
  @Prop collapsed: boolean = false;
  onBack: () => void = () => {};

  @Builder navSlot() {
    TopBarBackButton({ onSelect: () => this.onBack() })
  }

  build() {
    AppTopBar({
      title: this.title,
      collapsed: this.collapsed,
      hasNavigation: true,
      // @BuilderParam 一律箭头包装：直接传方法引用会把 builder 的 this 重绑到 AppTopBar，
      // 导致 navSlot 内 this.onBack 为 undefined，点返回即崩溃（批3 实测）。
      navigationIcon: () => { this.navSlot() }
    })
  }
}

// AiChatPage 已迁到独立文件 pages/AiChatPage.ets（对齐上游 ui/ai/chat/ 六个文件），
// 这里只做转发，保持 Index.ets 的 import 路径不变（import 在文件顶部）。
export { AiChatPageImpl as AiChatPage };

@Component
struct ModuleHeader {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @Prop title: string = '';
  @Prop subtitle: string = '';
  onBack: () => void = () => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};
  build() {
    Column() {
      Row() {
        Image($r('app.media.reader_back')).width(20).height(20).fillColor(this.themeColorTextSecondary).width(36).onClick(() => this.onBack())
        // 上游取 DynamicTopAppBar.kt:89 back
        .accessibilityText(Strings.get('back'))
        Column() {
          Text(this.title).fontSize(PROFILE_PAGE_TITLE_SIZE).fontWeight(FontWeight.Bold).fontColor(this.themeColorTextPrimary)
          Text(this.subtitle).fontSize(PROFILE_PAGE_SUBTITLE_SIZE).fontColor(this.themeColorTextTertiary).margin({ top: 3 })
        }.alignItems(HorizontalAlign.Start).layoutWeight(1)
        AppGlyph({ name: 'search', glyphSize: 18, tint: this.themeColorTextSecondary }).padding({ left: 8, right: 8 })
          .onClick(() => this.onUnavailableAction('设置搜索尚未迁移'))
          // 上游取 DynamicTopAppBar.kt:102 search
          .accessibilityText(Strings.get('search'))
        AppGlyph({ name: 'more', glyphSize: 17, tint: this.themeColorTextSecondary }).padding({ left: 6, right: 6 })
          .onClick(() => this.onUnavailableAction('设置更多操作尚未迁移'))
          // 上游取 DynamicTopAppBar.kt:113 more_menu
          .accessibilityText(Strings.get('more_menu'))
      }.width('100%').padding({ left: 12, right: 10, top: 11, bottom: 9 })
    }
  }
}

@Component
struct ModuleSearch {
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @Prop hint: string = '';
  @State query: string = '';
  build() {
    Row() {
      AppGlyph({ name: 'search', glyphSize: 16, tint: '#C5C7D0' }).margin({ right: 8 })
      TextInput({ placeholder: this.hint, text: this.query })
        .fontSize(TITLE_MEDIUM)
        .fontColor(this.themeColorTextSecondary)
        .placeholderColor(this.themeColorTextTertiary)
        .backgroundColor(Color.Transparent)
        .onChange((value: string) => this.query = value)
        .layoutWeight(1)
    }.width('100%').padding({ left: 12, right: 14, top: 7, bottom: 7 }).margin({ left: 16, right: 16 }).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#0A0A0A' : this.themeColorSurfaceTertiary)).borderRadius(22)
  }
}

@Component
struct ModuleTab {
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @Prop label: string = '';
  @Prop selected: boolean = false;
  onSelect: () => void = () => {};
  build() {
    Text(this.label).fontSize(TITLE_MEDIUM).fontColor(this.selected ? '#E1E5F3' : '#A4A6B0')
      .textAlign(TextAlign.Center).layoutWeight(1).padding({ top: 9, bottom: 9 })
      .backgroundColor(this.selected ? '#41485D' : this.themeColorSurfaceSecondary).borderRadius(20).margin({ right: 7 })
      .onClick(() => this.onSelect())
  }
}

/** P4 菜单里的一行（条目菜单与批量面板共用），点一下回传 onClick。 */
@Component
struct UiMenuItemView {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @Prop title: string = '';
  onSelect: () => void = () => {};
  build() {
    Row() {
      Text(this.title).fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary).layoutWeight(1)
    }.width('100%').padding({ left: 14, right: 14, top: 12, bottom: 12 })
      .borderRadius(8).backgroundColor(this.themeColorSurfaceTertiary)
      .margin({ bottom: 6 })
      .onClick(() => this.onSelect())
  }
}

@Component
struct ModuleEmpty {
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @Prop icon: AppGlyphName = 'book';
  @Prop title: string = '';
  @Prop detail: string = '';
  build() {
    Column() {
      AppGlyph({ name: this.icon, glyphSize: 34, tint: this.themeColorAccent }).margin({ bottom: 14 })
      Text(this.title).fontSize(TITLE_LARGE).fontColor(this.themeColorTextSecondary)
      Text(this.detail).fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextTertiary).textAlign(TextAlign.Center).margin({ left: 34, right: 34, top: 8 })
    }.width('100%').height('100%').justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
  }
}

@Component
struct MetricCard {
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @Prop label: string = '';
  @Prop value: string = '';
  build() {
    Column() {
      Text(this.label).fontSize(TITLE_SMALL).fontColor(this.themeColorTextTertiary)
      Text(this.value).fontSize(BODY_LARGE).fontColor(this.themeColorTextSecondary).margin({ top: 5 })
    }.layoutWeight(1).alignItems(HorizontalAlign.Start).padding(15).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated))
      .borderRadius(14).margin({ right: 6 })
  }
}

@Component
struct FileCategoryRow {
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @Prop icon: AppGlyphName = 'folder';
  @Prop title: string = '';
  @Prop detail: string = '';
  onSelect: () => void = () => {};
  build() {
    Row() {
      AppGlyph({ name: this.icon, glyphSize: 20, tint: this.themeColorAccent }).width(36)
      Column() {
        Text(this.title).fontSize(PROFILE_ROW_TITLE_SIZE).fontColor(this.themeColorTextSecondary)
        Text(this.detail).fontSize(PROFILE_ROW_DETAIL_SIZE).fontColor(this.themeColorTextTertiary).margin({ top: 4 })
      }.alignItems(HorizontalAlign.Start).layoutWeight(1)
      Image($r('app.media.reader_next')).width(18).height(18).fillColor(this.themeColorTextTertiary)
    }.padding({ left: 15, right: 15, top: PROFILE_ROW_VERTICAL_PADDING, bottom: PROFILE_ROW_VERTICAL_PADDING }).margin({ left: 16, right: 16, bottom: 1 })
      .backgroundColor(this.themeColorSurfaceSecondary).onClick(() => this.onSelect())
  }
}
