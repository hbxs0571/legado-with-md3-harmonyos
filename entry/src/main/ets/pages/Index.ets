import { DURATION_FADE } from '../components/UiTokens';
import { APP_BOTTOM_INSET, APP_LEFT_INSET, APP_RIGHT_INSET, APP_TOP_INSET, TOC_AUTO_REFRESHED_THIS_LAUNCH } from '../lib/AppStateKeys';
import { Book, BookChapter, bookCoverColor, bookCoverMark, BookMediaType,
  bookRemoteUrl, BOOK_TYPE_AUDIO, BOOK_TYPE_IMAGE, BOOK_TYPE_LOCAL, BOOK_TYPE_LOCAL_TAG,
  BOOK_TYPE_TEXT, BOOK_TYPE_WEB_FILE } from '../model/Book';
import { AppRoute } from '../model/AppRoute';
import { ProfileRoute } from '../model/ProfileRoute';
import { ChapterDownloadQueue } from '../bookSource/ChapterDownloadQueue';
import { ChapterPreDownload } from '../bookSource/ChapterPreDownload';
import { AppLog } from '../lib/AppLog';
import { BookGroup, BookGroupDraft } from '../model/BookGroup';
import { HomePage } from './HomePage';
import { BookshelfPage } from './BookshelfPage';
import { DiscoverPage } from './DiscoverPage';
import { ExploreShowRouteScreen } from './ExploreShowPage';
import { ConflictBookSummary } from '../components/booksource/BookshelfConflictSheet';
import { SubscriptionPage } from './SubscriptionPage';
import { SubscriptionFavoritesPage, SubscriptionRulesPage, SubscriptionSourceManagePage } from './SubscriptionSubPages';
import { ProfilePage } from './ProfilePage';
import { ReaderPage } from './ReaderPage';
import { ReaderCanvasRenderer, ReaderVisibleTextPosition } from '../reader/ReaderCanvasSurface';
import { CatalogPage } from './CatalogPage';
import { TxtTocRulePreviewPage } from './TxtTocRulePreviewPage';
import { ReaderSettingsPage } from './ReaderSettingsPage';
import { SearchPage } from './SearchPage';
import { BookSourceEditPage } from './BookSourceEditPage';
import { BookSource } from '../model/BookSource';
import { BookSourceRepository } from '../data/BookSourceRepository';
import { MergedBook } from '../bookSource/SearchResultMerger';
import {
  BookSourceManagePage, ReplaceRulesPage, ReplaceRuleEditPage, TxtTocRulesPage, DictionaryRulesPage,
  DictionaryRuleEditPage, HighlightTagRulesPage, HighlightTagRuleEditPage,
  AllBookmarksPage, ReadRecordsPage, CacheManagementPage,
  AboutAppPage, AiChatPage, AppSettingsHomePage, BookmarkBookSummary, BookmarkEntrySummary, RuleListEntry
} from './ProfileSubPages';
import { ReadRecordOverviewPage } from './ReadRecordOverviewPage';
import { ReaderSearchPage } from './ReaderSearchPage';
import { ReaderAloudSettingsPage } from './ReaderAloudSettingsPage';
import { ReadAloudConfigPanel } from './ReadAloudConfigPanel';
import { BookInfoPage } from './BookInfoPage';
import { BookInfoEditPage } from './BookInfoEditPage';
import { CharacterListPage } from './knowledge/CharacterListPage';
import { CharacterDetailPage } from './knowledge/CharacterDetailPage';
import { CharacterNetworkPage } from './knowledge/CharacterNetworkPage';
import { KnowledgeListPage } from './knowledge/KnowledgeListPage';
import { KnowledgeDetailPage } from './knowledge/KnowledgeDetailPage';
import { EventListPage } from './knowledge/EventListPage';
import { EventDetailPage } from './knowledge/EventDetailPage';
import { RssArticleListPage } from './rss/RssArticleListPage';
import { RssReadPage } from './rss/RssReadPage';
import { ChangeSourceSheet } from './ChangeSourceSheet';
import {
  BatchChangeSourceSheet, BatchChangeSourcePreviewItem, BatchChangeSourceResult, BATCH_PREVIEW_MATCHED
} from './BatchChangeSourceSheet';
import { ChangeSourceSearchUseCase, ChangeSourceCandidate, ChangeSourceMigrationOptions, defaultMigrationOptions } from '../domain/usecase/ChangeSourceSearchUseCase';
import { migrateInto } from '../domain/usecase/BookMigration';
import { BookSourceRuntime } from '../bookSource/BookSourceRuntime';
import { AutoChangeSource } from '../bookSource/AutoChangeSource';
import { SearchBookItem, RemoteChapter, RemoteBookDetail, SourceStageState } from '../bookSource/SourceModels';
import { SourceLoginSheet } from '../components/booksource/SourceLoginSheet';
import { SourceWebPage } from './SourceWebPage';
import { BookSourceDebugPage } from './BookSourceDebugPage';
import { BookSourceLoginCoordinator } from '../bookSource/BookSourceLoginCoordinator';
import { encodeSource as encodeScopeSource } from '../bookSource/SearchScopeCodec';
import { BookSourceStageRuntimeHost } from '../components/BookSourceStageRuntimeHost';
import { ThemeSettingsPage } from './ThemeSettingsPage';
import { CustomThemePage } from './CustomThemePage';
import { ThemeManagePage } from './ThemeManagePage';
import { APP_FONT_FAMILY, appFontDisplayName, normalizeAppFontPath } from '../data/AppFontSettings';
import { NavIconLibrary } from '../data/NavIconLibrary';
import { disableLauncherIcon, selectLauncherIcon } from '../data/LauncherIconLibrary';
import { OtherSettingsPage } from './OtherSettingsPage';
import { AppReadAloudSettingsPage } from './AppReadAloudSettingsPage';
import { AppCoverSettingsPage } from './AppCoverSettingsPage';
import { AppDownloadCacheSettingsPage } from './AppDownloadCacheSettingsPage';
import { ImportCandidate, LocalBookImportPage } from './LocalBookImportPage';
import { RemoteBookPage } from './RemoteBookPage';
import { planLocalBookImportReuse } from '../data/LocalBookImportPlanner';
import { OldBookShelfImporter } from '../data/OldBookShelfImporter';
import { OldDataImporter, OldDataImportOutcome } from '../data/OldDataImporter';
import { BookProgress, createBookProgress } from '../model/BookProgress';
import { BookshelfManagePage } from './BookshelfManagePage';
import { CacheSettingsRepository } from '../data/CacheSettingsRepository';
import { AppAiSettingsPage } from './AppAiSettingsPage';
import { AiProviderEditPage } from './AiProviderEditPage';
import { AppTranslationSettingsPage } from './AppTranslationSettingsPage';
import { AppPrivacySettingsPage } from './AppPrivacySettingsPage';
import { AppLabSettingsPage } from './AppLabSettingsPage';
import { AppBackupSettingsPage } from './AppBackupSettingsPage';
import { WebDavSettings, WEBDAV_DEFAULT_URL, buildWebDavRootUrl, defaultWebDavSettings, WebDavConfigStore, cloneWebDavSettings, isWebDavConfigured } from '../lib/WebDavConfig';
import { WebDavSync } from '../lib/WebDavSync';
import { LocalPasswordStore } from '../lib/LocalPasswordStore';
import { AppLocaleRepository } from '../lib/AppLocaleRepository';
import { BackupRestoreLock } from '../lib/BackupRestoreLock';
import { WantLauncher } from '../lib/WantLauncher';
// `legado://import/bookSource` 分支要拉文本 + 解析，与书源管理页的在线导入同一套。
import { SourceHttp } from '../bookSource/SourceHttp';
import { BookSourceImporter } from '../data/BookSourceImporter';
// `legado://import/addToBookshelf` 分支复用已按上游 `AddBookUseCase` 写好的用例。
import { AddBookUseCase } from '../domain/usecase/AddBookUseCase';
import { common } from '@kit.AbilityKit';
import { NetworkProbe } from '../lib/NetworkProbe';
import { PrivacyNoticePage } from './PrivacyNoticePage';
import { OpenSourceLicensePage } from './OpenSourceLicensePage';
import { FileManagerPage } from './FileManagerPage';
import { dismissTopReaderSheet } from '../components/ReaderSheetBackStack';
import { ReadAloudMorphHost } from '../components/ReadAloudMorphHost';
import { AppGlyph, AppGlyphName } from '../components/AppGlyph';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { DialogTextInput } from '../components/DialogInputs';
import { BookRepository } from '../data/BookRepository';
import { SearchBookRepository } from '../data/SearchBookRepository';
import {
  BookSourceCallback, BookSourceButtonOutcome,
  CALLBACK_EVENT_DEL_BOOK_SHELF, CALLBACK_EVENT_LONG_CLICK_CUSTOM_BUTTON, CALLBACK_EVENT_CLICK_CUSTOM_BUTTON
} from '../bookSource/BookSourceCallback';
// 书源脚本的两种用户交互（上游 `JsExtensions.openUrl` / `getVerificationCode`）：
// 引擎在无界面上下文里跑，请求经 `SourceInteractionHost` 抛到本页，由这里的两个对话框承接。
import {
  SourceInteractionHost, SourceOpenUrlRequest, SourceVerificationRequest
} from '../bookSource/SourceInteractionHost';
import {
  SourceOpenUrlConfirmDialog, SourceVerificationCodeDialog
} from '../components/booksource/SourceInteractionDialogs';
import { CreatedLocalBook, TocRefreshResult } from '../data/BookRepository';
import { TxtChapterScanner } from '../data/TxtChapterScanner';
// 批3（r359）：自动刷新目录的队列与单本用例（照上游 BookshelfViewModel.upAllBookToc 一系）。
import { TocRefreshQueue } from '../data/TocRefreshQueue';
import { RefreshTocUseCase, TocRefreshOutcome } from '../domain/usecase/RefreshTocUseCase';
import { ArchiveImporter } from '../data/ArchiveImporter';
import { RemoteBookRepository } from '../data/RemoteBookRepository';
import { BookExporter } from '../data/BookExporter';
import { BookGroupRepository } from '../data/BookGroupRepository';
import { BookshelfLayoutRepository } from '../data/BookshelfLayoutRepository';
import { TagGroupRuleRepository } from '../data/TagGroupRuleRepository';
import {
  isPrivateBook,
  PrivateAccessRepository,
  PrivateBiometricStatus,
  PRIVATE_STORE_GRANTED_BOOK_KEYS,
  PRIVATE_STORE_GRANTED_GROUP_IDS,
  PRIVATE_STORE_UNLOCKED,
  PRIVATE_STORE_VERIFY_ON_OPEN_BOOK,
  PRIVATE_UNLOCK_EVERY_TIME,
  requiresPrivateUnlock
} from '../data/PrivateAccessRepository';
import { BookInfoSettingsRepository } from '../data/BookInfoSettings';
import { HighlightTagRuleRepository } from '../data/HighlightTagRuleRepository';
import { HighlightTagRule } from '../model/HighlightTagRule';
import { TagGroupRule } from '../model/TagGroupRule';
import { TagGroupRuleSync } from '../data/TagGroupRuleSync';
// 第九表 J-10：保存书籍信息后要搬在线书章节缓存目录（对齐上游 BookHelp.updateCacheFolder）。
import { OnlineBookService } from '../bookSource/OnlineBookService';
import { mergeOnlineBookDetail } from '../bookSource/OnlineBookDetailMerger';
import { CoverSettings, DEFAULT_COVER_SETTINGS, copyCoverSettings, CoverSettingsRepository } from '../data/CoverSettingsRepository';
import { CoverRuleRepository } from '../data/CoverRuleRepository';
import { CoverAlbumRepository } from '../data/CoverAlbumRepository';
import {
  BookshelfLayoutSettings, DEFAULT_BOOKSHELF_LAYOUT, copyBookshelfLayout
} from '../model/BookshelfLayout';
import {
  HomeDashboardSection, HOME_DASHBOARD_SECTIONS, HomeDashboardSettingsRepository
} from '../data/HomeDashboardSettingsRepository';
import { OnboardingRepository } from '../data/OnboardingRepository';
import { ThemeSettingsRepository, THEME_MODE_DARK, THEME_MODE_LIGHT, normalizeFontScale, normalizeBookInfoBackground, normalizeThemeColor, FONT_SCALE_DEFAULT, normalizeBackgroundBlur, normalizeOpacityPercent } from '../data/ThemeSettingsRepository';
import { bakeBackgroundAlpha, bakedBackgroundPath, removeBakedBackgrounds } from '../data/ThemeBackgroundPixel';
import { applyThemeColors, normalizePaletteIndex, resolvePaletteColors } from '../data/ThemePalette';
import {
  CustomThemeSnapshot, defaultCustomThemeSnapshot, normalizeCustomThemeSnapshot, resolveCustomPaletteColors
} from '../data/CustomThemeColors';
import {
  ASSET_BACKGROUND_DARK, ASSET_BACKGROUND_LIGHT, ASSET_CONTAINER_ITEM_DARK, ASSET_CONTAINER_ITEM_LIGHT,
  ASSET_CONTAINER_LARGE_DARK, ASSET_CONTAINER_LARGE_LIGHT, ASSET_FONT_APP,
  ThemeConfigPatch, ThemePackageSource
} from '../data/ThemePackageRepository';
import {
  BOTTOM_BAR_BLUR_ALPHA_DEFAULT, BOTTOM_BAR_BLUR_RADIUS_DEFAULT, BOTTOM_BAR_LENS_RADIUS_DEFAULT,
  BOTTOM_BAR_OPACITY_DEFAULT, TOP_BAR_BLUR_ALPHA_DEFAULT, TOP_BAR_BLUR_RADIUS_DEFAULT,
  TOP_BAR_BUTTON_STYLE_DEFAULT, TOP_BAR_OPACITY_DEFAULT, TopBottomBarSnapshot, normalizeBarBlurAlpha,
  normalizeBottomBarBlurRadius, normalizeBottomBarLensRadius, normalizeBottomBarOpacity,
  normalizeTopBarBlurRadius, normalizeTopBarButtonStyle, normalizeTopBarOpacity,
  resolveBottomBarBackground, resolveBottomBarCornerRadius, resolveTopBarBackground
} from '../data/TopBottomBarSettings';
import {
  DEFAULT_HOME_PAGE_DEFAULT,
  LABEL_VISIBILITY_DEFAULT,
  MAIN_NAVIGATION_ORDER_DEFAULT,
  joinMainNavigation,
  mainNavigationLabel,
  moveNavigationDown,
  moveNavigationTo,
  moveNavigationUp,
  normalizeDefaultHomePage,
  normalizeTabletInterface,
  orderedMainNavigation,
  shouldUseNavigationRail,
  TABLET_INTERFACE_DEFAULT,
  visibleMainNavigation
} from '../data/MainNavigationSettings';
import {
  MAIN_PANE_GAP,
  MULTI_PANE_DEFAULT,
  MULTI_PANE_VALUES,
  multiPaneModeLabel,
  normalizeMultiPaneMode,
  listPaneWidthOf,
  MainPaneLayout,
  paneLayout,
  shouldUseListDetail
} from '../data/MainPaneLayout';
import {
  CARD_BORDER_WIDTH_DEFAULT,
  CARD_RADIUS_DEFAULT,
  CONTAINER_OPACITY_DEFAULT,
  DIVIDER_LENGTH_DEFAULT,
  DIVIDER_WIDTH_DEFAULT,
  ThemeCardStyleSnapshot,
  normalizeCardBorderWidth,
  normalizeCardCornerRadius,
  normalizeContainerOpacity,
  normalizeDividerLength,
  normalizeDividerWidth,
  resolveCardBackgroundColor,
  resolveCardBorderColor,
  resolveCardBorderWidth,
  resolveCardCornerRadius,
  resolveDividerColor,
  resolveDividerLength,
  resolveDividerWidth,
  resolveGroupCornerRadius
} from '../data/ThemeCardStyle';
import { ThemeModeResolver } from '../data/ThemeModeResolver';
import { EyeProtection } from '../data/EyeProtection';
import {
  ReaderBottomActionConfig, ReaderSettingsRepository, ReaderSettingsSnapshot, READER_BACKGROUND_STYLES,
  ReaderBackgroundStyle, READER_STYLE_PRESET_COUNT, copyReaderBackgroundStyles,
  READER_STYLE_NEW_DAY_COLOR, READER_STYLE_NEW_NIGHT_COLOR,
  READER_STYLE_NEW_TEXT_COLOR, READER_STYLE_NEW_TEXT_COLOR_NIGHT,
  READER_CLICK_REGION_DEFAULTS,
  READER_LOCAL_BOTTOM_ACTION_DEFAULTS, READER_LOCAL_TOP_ACTION_DEFAULTS,
  ReaderInfoSettings, DEFAULT_READER_INFO_SETTINGS, copyReaderInfoSettings, updateReaderInfoSettings,
  ReaderPaddingSettings, DEFAULT_READER_PADDING_SETTINGS, copyReaderPaddingSettings
} from '../data/ReaderSettingsRepository';
import { ReaderMoreActionConfig, ReaderMoreActionsRepository, READER_MORE_ACTION_DEFAULTS } from '../data/ReaderMoreActionsRepository';
import {
  ReadAloudSettingsRepository, ReadAloudSettingsSnapshot,
  DEFAULT_READ_ALOUD_SETTINGS, copyReadAloudSettings
} from '../data/ReadAloudSettingsRepository';
import { SpeechUnit } from '../readaloud/SpeechSegmenter';
import { ReadAloudUnits } from '../readaloud/ReadAloudUnits';
import { SystemTtsPlayer, ReadAloudState, ReadAloudSpan, EMPTY_READ_ALOUD_SPAN } from '../readaloud/SystemTtsPlayer';
import { ReadAloudPlatformHooks } from '../readaloud/ReadAloudPlatformHooks';
import { ReadAloudBackgroundTask, ReadAloudControlHandlers } from '../readaloud/ReadAloudBackgroundTask';
import {
  ReadAloudBookSession,
  ReadAloudSessionSnapshot,
  defaultReadAloudSessionSnapshot
} from '../background/ReadAloudBookSession';
import { CacheBookService } from '../background/CacheBookService';
import { HttpTtsPlayer } from '../readaloud/HttpTtsPlayer';
import { ReadAloudBgmPlayer } from '../readaloud/ReadAloudBgmPlayer';
import { BgmSceneStore } from '../reader/cast/BgmSceneStore';
import { BgmPoolStore } from '../reader/cast/BgmPoolStore';
import { PlayerChapterRow, ReadAloudPlayerPage } from './ReadAloudPlayerPage';
import { AudioPlayPage } from './AudioPlayPage';
// 音频书判定（上游 `BookExtensions.kt:57` 的 `Book.isAudio`），打开书时决定走播放页还是阅读页；
// `AudioPlay.book()` 用于换源面板取当前播放的书（上游 `OpenChangeSource` 拿 `AudioPlay.book`）。
import { AudioPlay, isAudioBook } from '../model/AudioPlay';
import { coerceReadAloudSpeed } from '../readaloud/PlaybackTimer';
import { ReadAloudEnginePage } from './ReadAloudEnginePage';
import { TtsCachePage } from './TtsCachePage';
import { MultiRoleRecognitionPage } from './MultiRoleRecognitionPage';
import { CastCapsuleStylePage } from './CastCapsuleStylePage';
import { VoicePoolPage } from './VoicePoolPage';
import { BgmPoolPage } from './BgmPoolPage';
import { VoiceEffectPage } from './VoiceEffectPage';
import { RegexCastRulePage } from './RegexCastRulePage';
import { BookVoiceCastingPage } from './BookVoiceCastingPage';
import { HttpTts } from '../model/HttpTts';
import { ReadAloudVoice, READ_ALOUD_VOICE_MANAGED_BY_HTTP_SOURCE_CATALOG, copyReadAloudVoice } from '../model/ReadAloudVoice';
import { HttpTtsRepository } from '../data/HttpTtsRepository';
import { ReadAloudVoiceRepository } from '../data/ReadAloudVoiceRepository';
import { HttpTtsSelection, HttpTtsSelectionRepository, EMPTY_HTTP_TTS_SELECTION } from '../data/HttpTtsSelectionRepository';
import { CloudTtsEngine, CloudTtsVoiceDescriptor, CloudTtsVoiceConfig,
  defaultCloudTtsVoiceConfig } from '../model/CloudTtsModels';
import { CloudTtsEngineRepository } from '../data/CloudTtsEngineRepository';
import { CueEngineCatalog, buildCueQueue, defaultRouteOf, hasFileSynthesisCue,
  indexCloudEngines, indexHttpSources, CUE_SUPPORTED_ALL_ENGINES } from '../readaloud/ReadAloudCueRouter';
import { ReadAloudPreSynthesizer } from '../readaloud/ReadAloudPreSynthesizer';
import { ReadAloudEngineSelection, EMPTY_READ_ALOUD_ENGINE_SELECTION,
  ReadAloudEngineSelectionRepository } from '../data/ReadAloudEngineSelectionRepository';
import { CloudTtsAudioSynthesizer } from '../readaloud/CloudTtsAudioSynthesizer';
import { SystemTtsFileSynthesizer } from '../readaloud/SystemTtsFileSynthesizer';
import { CloudTtsPreviewPlayer } from '../readaloud/CloudTtsPreviewPlayer';
import { READ_ALOUD_VOICE_ENGINE_CLOUD, READ_ALOUD_VOICE_ENGINE_HTTP,
  READ_ALOUD_VOICE_ENGINE_SYSTEM } from '../model/ReadAloudVoice';
import {
  ReadAloudVoiceGroupUi, groupReadAloudVoices
} from '../readaloud/ReadAloudVoiceCatalog';
import {
  BackupCategoryOption, BackupIgnoreLists, BackupIgnoreScope, BackupRepository, BackupSelection
} from '../data/BackupRepository';
import { OnboardingPage } from './OnboardingPage';
import { ReaderBookmark } from '../model/ReaderBookmark';
import { ReaderSearchNavItem } from '../model/ReaderSearchNav';
import { ReaderBookmarkRepository } from '../data/ReaderBookmarkRepository';
import { ReaderBookmarkExporter } from '../data/ReaderBookmarkExporter';
import { sensor } from '@kit.SensorServiceKit';
import { window } from '@kit.ArkUI';
import { Environment, fileIo, fileShare, picker } from '@kit.CoreFileKit';
import { ReaderBackgroundImageRepository } from '../data/ReaderBackgroundImageRepository';
import { ReaderBookmarkBadgeRepository } from '../data/ReaderBookmarkBadgeRepository';
import { ReaderMarking, ReaderMarkingEffect } from '../model/ReaderMarking';
import { ReaderMarkingRepository } from '../data/ReaderMarkingRepository';
// 批5（:153）书签/笔记列表方向偏好的读写都在这里，页面只拿值与回调
import { BookmarkListSettingsRepository } from '../data/BookmarkListSettings';
import {
  BookmarkTargetVerdict,
  MarkingRelocateAnchor,
  MarkingRelocateCandidate,
  MarkingRelocateTarget,
  PendingBookmarkTarget,
  ReaderBookmarkTarget
} from '../data/ReaderBookmarkTarget';
import { ReplaceRuleRepository } from '../data/ReplaceRuleRepository';
import { ReplaceRuleImporter } from '../data/ReplaceRuleImporter';
import { HttpTtsImporter } from '../data/HttpTtsImporter';
import { DirectLinkRule, DirectLinkUpload, DirectLinkUploadStore } from '../lib/DirectLinkUpload';
import { pasteboard } from '@kit.BasicServicesKit';
import { TxtTocRuleRepository } from '../data/TxtTocRuleRepository';
import { DictRule } from '../model/DictRule';
import { DictRuleRepository } from '../data/DictRuleRepository';
import { TxtTocRuleImporter } from '../data/TxtTocRuleImporter';
import { KeyboardAssistRepository } from '../data/KeyboardAssistRepository';
import { TxtTocRule } from '../model/TxtTocRule';
import { BookContentProcessRepository } from '../data/BookContentProcessRepository';
import { ReplaceRule } from '../model/ReplaceRule';
import { LocalTextSemantics } from '../data/LocalTextSemantics';
import { VoicePoolStore } from '../reader/cast/VoicePoolStore';
import { ChapterRoleAssignmentRepository } from '../data/CastRepository';
// D-27：目录页「删除听书」要按章删下载区音频。
import { ReadAloudAudioRepository } from '../data/ReadAloudAudioRepository';
import { CastSyntaxStore } from '../data/CastSyntaxStore';
import { ReaderBookmarkEditor } from './ReaderBookmarkEditor';
import { ReaderMarkingEditor } from './ReaderMarkingEditor';
import { BookReadRecordDay, BookReadRecordPanel, BookReadRecordSession, ReadRecordDetail, ReadRecordSummary, ReadTimeRecord } from '../model/ReadRecord';
import { ReadRecordRepository } from '../data/ReadRecordRepository';
import { applyStartWindowBackgroundColor } from '../data/StartWindowBackground';
import { BODY_SMALL, LABEL_LARGE, LABEL_MEDIUM, TITLE_LARGE, TITLE_SMALL } from '../components/typography/TypographyTokens';
import { appContainer } from '../di/AppContainer';
import { EventBus, EventUnsubscribe } from '../help/event/EventBusChannel';
import {
  APP_AUTO_BACKUP,
  APP_EXIT_REQUEST,
  APP_PAUSE_READ_SESSION,
  APP_RESUME_READ_SESSION
} from '../constant/AppLifecycleEvents';
import { REFRESH_BOOK_CONTENT, REFRESH_BOOK_INFO, REFRESH_BOOK_TOC, READ_ALOUD_DS,
  TTS_PROGRESS, UP_ALL_BOOK_TOC, UPDATE_READ_ACTION_BAR, UP_SEEK_BAR, NOTIFY_MAIN } from '../constant/EventBus';
import { ReadAloudSessionStore } from '../readaloud/ReadAloudSessionStore';

const EMPTY_BOOK: Book = {
  id: '',
  title: '',
  author: '',
  category: '',
  lastChapter: '',
  progress: 0,
  isLocal: false
};

/**
 * 阅读页「最后一次翻页之后静置多久」触发一次进度上传 + 自动备份尝试。
 * 上游 `ReadBookViewModel.kt:1711` 写的是 `delay(5 * 60 * 1000) // 5 minutes`。
 */
const READER_BACKUP_INTERVAL_MS: number = 5 * 60 * 1000;

/** `routeContent` 的路由参数。用对象字面量传入，ArkUI 按引用传递，路由变化会重建内容。 */
interface RouteParam {
  route: AppRoute;
}

@Entry
@Component
struct Index {
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  /**
   * 页面底色。上游 `AppScaffold.kt:75-79` 的 `containerColor` 在没有背景图时取 `colorScheme.background`
   * （`ui/theme/ThemeComponents.kt:294` 的 `customBgColor` 同源），不是 `surface`。
   */
  @StorageProp('themeColorBackground') themeColorBackground: string = '#F9FAEF';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  /** 底部系统栏高度（vp），由 `publishAppBottomInset()` 读出；底栏内容据此让开手势条/三键栏。 */
  @State appBottomInset: number = 0;
  /** verifyOnAppStart 启动门：load 后判定是否全屏盖住内容；密码校验通过才放行。 */
  @State showAppStartGate: boolean = false;
  /** 私密设置读完前不渲染正文，避免启动验证门判定完成前一帧内容暴露。 */
  @State privateReady: boolean = false;
  /**
   * 阅读器路由的私密闸门（i 表 I-27），对应上游 `PrivateReadGate.kt` + `PrivateReadGateViewModel.kt`。
   *
   * 私密判定原先只存在于书架卡片与书籍详情页两个 UI 点，任何绕过这两个点直开阅读器的路径
   * （阅读记录、通知栏继续阅读、深链、导入完成…）都能在未授权状态下读到正文。这里把它收敛到
   * 「进阅读器」这一处唯一闸门，而不是给每个入口各打一个补丁。
   *
   * 下面六个 @StorageProp 必须真的在 build 里读一次：`requiresPrivateUnlock` 读的是 AppStorage
   * 静态快照，那次读取不会被 ArkUI 当成重绘依赖；少了订阅，输对密码后闸门不会换成正文。
   */
  @StorageProp('privateEnabled') privateEnabled: boolean = false;
  @StorageProp('privateHasPassword') privateHasPassword: boolean = false;
  @StorageProp('privateUnlocked') privateUnlocked: boolean = false;
  @StorageProp('privateVerifyOnOpenBook') privateVerifyOnOpenBook: boolean = true;
  @StorageProp('privateGrantedBookKeys') privateGrantedBookKeys: string[] = [];
  @StorageProp('privateGrantedGroupIds') privateGrantedGroupIds: number[] = [];
  /** 锁定态只自动弹一次验证（上游 `autoUnlockLaunched`）；离开阅读器时复位。 */
  @State readerAutoUnlockLaunched: boolean = false;
  @State readerPasswordInput: string = '';
  @State readerPasswordError: string = '';
  private readerPasswordDialogId: number = -1;
  private readerPasswordDialogBuilder: () => void = () => {};
  /** 章节购买确认框是否打开（上游 `ReadBookDialog.ConfirmChapterPay`）。 */
  @State chapterPayConfirmVisible: boolean = false;
  private chapterPayDialogId: number = -1;
  private chapterPayDialogBuilder: () => void = () => {};
  @State appStartPassword: string = '';
  @State appStartPasswordError: string = '';
  /** 纯黑是否实际生效（深色 + 用户开启），由 `publishThemeCardStyle` 广播；Index 自身持有开关源状态，故用别名读回。 */
  @StorageProp('themePureBlack') themePureBlackActive: boolean = false;
  @State @Watch('onReaderRouteChanged') route: AppRoute = AppRoute.HOME;
  @State readerReturnRoute: AppRoute = AppRoute.BOOKSHELF;
  @State bookInfoReturnRoute: AppRoute = AppRoute.BOOKSHELF;
  @State catalogReturnRoute: AppRoute = AppRoute.READER;
  /**
   * 目录页打开时落在哪一页签，对齐上游 `ReadBookSheet.BookNavigation(tab)` 的 tab：
   * 0 信息 / 1 目录 / 2 书签 / 3 笔记。点书名给 Information，点目录给 Toc。
   */
  @State readerCatalogInitialTab: number = 1;
  @State readerControlsOpenOnReturn: boolean = false;
  @State settingsReturnRoute: AppRoute = AppRoute.READER;
  /**
   * 底栏内嵌子路由是否展开（C-32）。
   * 上游 ReadBookMenuBar.kt:374 的 `expanded` 是底栏内部状态（contentTarget 换成
   * ReadBookMenuContent.Route），ReadBookActivity 不换页面；所以这里也不换 route，
   * 只翻这个布尔 —— 换 route 会让返回时退回到进入前的路由，而不是收起展开态。
   */
  @State readerMenuRouteOpen: boolean = false;
  @State readerSettingsOpenBottomActionConfig: boolean = false;
  @State searchReturnRoute: AppRoute = AppRoute.BOOKSHELF;
  @State searchPageQuery: string = '';
  /**
   * 本次进搜索页的临时范围（上游 `MainRouteSearch.scopeRaw`）。
   * 非空时覆盖持久化范围且不落盘，退出后下次进入回到持久化值。
   */
  @State searchPageScope: string = '';
  /** A23：「按给定 exploreUrl 看结果」那一页的三个入参，对齐上游 MainRouteExploreShow(title, sourceUrl, exploreUrl)。 */
  @State exploreShowTitle: string = '';
  @State exploreShowSourceUrl: string = '';
  @State exploreShowUrl: string = '';
  @State exploreShowReturnRoute: AppRoute = AppRoute.BOOK_INFO;
  /** 探索结果页点书时带过来的共享封面键（上游 `onBookClick(book, sharedCoverKey)`）。 */
  @State pendingSharedCoverKey: string = '';
  /** 知识库七页共用的书籍标识与返回目标（上游每个 NavRoute 都带 bookUrl）。 */
  @State knowledgeBookUrl: string = '';
  @State knowledgeReturnRoute: AppRoute = AppRoute.BOOK_INFO;
  @State knowledgeCharacterId: string = '';
  @State knowledgeEntryId: string = '';
  @State knowledgeEventId: string = '';
  /** RSS 两页共用的入参（上游 MainRouteRssSort / MainRouteRssRead）。 */
  @State rssSourceUrl: string = '';
  @State rssSortUrl: string = '';
  @State rssSearchKey: string = '';
  @State rssReadTitle: string = '';
  @State rssReadLink: string = '';
  @State rssReadOpenUrl: string = '';
  /** RSS 阅读页是否起始页（源的 startHtml）。 */
  @State rssReadStartPage: boolean = false;
  /** :224 阅读器全文搜索初值（与书架搜索 searchPageQuery 分开，避免串页）。 */
  @State readerSearchQuery: string = '';
  @State searchPageGroup: string = '全部书籍';
  @State searchPageSourceScope: boolean = false;
  @State searchPageExactMatch: boolean = false;
  @State profileDetailReturnRoute: AppRoute = AppRoute.PROFILE;
  /** AI 对话的阅读上下文（上游 `AiChatRouteScreen(readingContext)`），从阅读页进入时填。 */
  @State aiChatBookUrl: string = '';
  @State aiChatBookName: string = '';
  @State aiChatBookAuthor: string = '';
  @State aiChatChapterIndex: number = -1;
  @State aiChatChapterTitle: string = '';
  @State profileSubpage: ProfileRoute = ProfileRoute.BOOK_SOURCE_MANAGE;
  @State profileSettingsReturn: ProfileRoute = ProfileRoute.APP_SETTINGS;
  /** AI 服务商编辑页要编辑的供应商 id，空串表示新建（上游 `AiProviderEditRouteScreen(providerId)`）。 */
  @State aiProviderEditId: string = '';
  /**
   * 书架管理整页时带上的分组 **groupId**（上游 `MainRouteCache(groupId)`）。
   * 第十表 H-8：上游入口参数是 groupId（`BookshelfScreen.kt:747-750`
   * `uiState.groups.getOrNull(selectedGroupIndex)?.groupId ?: -1L`），
   * `-1` 即 `BookGroup.IdAll`「全部」。
   */
  @State bookshelfManageGroupId: number = -1;
  /** 本地书多选后的候选列表；非空表示停在导入确认页（批 10 的 :555）。 */
  @State localBookImportCandidates: ImportCandidate[] = [];
  /** 批7（:1162）：正在挑选条目的压缩包。非空时确认页列的是包内条目。 */
  @State localBookArchiveUri: string = '';
  @State localBookArchiveTitle: string = '';
  @State selectedTab: number = 0;
  @State selectedBook: Book = EMPTY_BOOK;
  /** 换源面板（P8）：非空表示正在为这本书换源。 */
  @State changeSourceBook: Book | null = null;
  /** 批量换源面板（批10 :564）：非空即显示，值是选择模式里勾中的书。 */
  @State batchChangeSourceBooks: Book[] | null = null;
  /**
   * 第十表 G-12：批量换源「确认」信号。
   *
   * 上游 `BookshelfManageScreen.kt:806-816` 确认后既派发 `BatchChangeBookSource` 又立刻
   * `clearSelection()`。本地批量换源面板挂在 Index 上，选择态在管理页里，
   * 所以确认时把这个值加一，管理页 `@Watch` 到就清空选择。
   */
  @State batchSourceConfirmSignal: number = 0;
  /** P9 正在登录的书源 URL；非空即显示登录弹层。 */
  @State loginSourceUrl: string = '';
  /** P9 登录弹层显隐（bindSheet 双向绑定；对齐上游 modalOverlay 的进出）。 */
  // 初值必须 false：SourceLoginSheet 按 loginSourceUrl 条件挂载，bindSheet 只在绑定值
  // 由 false 翻 true 时弹出；首次 build 即为 true 则不弹（曾表现为点「登录」只切回列表页、
  // 弹层不出现）。打开流程见 openSourceLogin：先置 false，下一帧再置 true。
  @State loginSheetVisible: boolean = false;
  /** P10 书源调试页：非空的书源 URL 即显示调试覆盖层。 */
  @State debugSourceUrl: string = '';
  /** P9 通用 WebView 页 URL；非空即显示。 */
  @State sourceWebUrl: string = '';
  /**
   * 与 `sourceWebUrl` 配套的内联 HTML。上游 `java.showBrowser(url, html, preloadJs, config)`
   * 允许只给 HTML（`BottomWebViewDialog` 走 `loadDataWithBaseURL(url, html, ...)`），
   * 本地 `SourceWebPage` 用 `html` 非空时改走 `loadData`。
   */
  @State sourceWebHtml: string = '';
  /**
   * 书源脚本要求跳转确认时的待处理请求（上游 `JsExtensions.openUrl` → `OpenUrlConfirmActivity`）。
   * 非空即显示确认对话框；用户操作后由 `resolveSourceOpenUrl` 回填结果并清空。
   */
  @State pendingSourceOpenUrl: SourceOpenUrlRequest | null = null;
  /** 书源脚本要求图片验证码时的待处理请求（上游 `getVerificationCode` → `VerificationCodeActivity`）。 */
  @State pendingSourceVerification: SourceVerificationRequest | null = null;
  @State readerStartAtChapterBeginning: boolean = false;
  @State selectedChapter: string = '';
  @State books: Book[] = [];
  /**
   * 批8（:1153 :369）：未上架书目。从搜索结果进详情页看过的书以 notShelf 位（type & 1024）落库，
   * 由 restoreImportedBooks 按位从书架全量分流到这里；书架、分组计数、本地搜索结果都只读 books。
   * 点「放入书架」后清位并移回 books（对齐上游 BookType.notShelf）。
   */
  @State notShelfBooks: Book[] = [];
  /** 正在刷新目录的书主键集合，传给 BookshelfPage 显示更新中状态（:120）。 */
  @State refreshingBookIds: string[] = [];
  @State bookGroups: BookGroup[] = [];
  /** 书架布局设置，与 BookshelfLayoutRepository 的持久化值保持同步。 */
  @State bookshelfLayout: BookshelfLayoutSettings = copyBookshelfLayout(DEFAULT_BOOKSHELF_LAYOUT);
  /** 封面文字设置，与 CoverSettingsRepository 的持久化值保持同步。 */
  @State coverSettings: CoverSettings = copyCoverSettings(DEFAULT_COVER_SETTINGS);
  @State readTimeRecords: ReadTimeRecord[] = [];
  @State readRecordDetails: ReadRecordDetail[] = [];
  @State readRecordSummaries: ReadRecordSummary[] = [];
  @State readerBookmarks: ReaderBookmark[] = [];
  @State readerMarkings: ReaderMarking[] = [];
  /** 批5（:153）书签/笔记列表是否降序；从偏好读、切换时写回。 */
  @State bookmarkSortDescending: boolean = false;
  @State replaceRules: ReplaceRule[] = [];
  /** TXT 目录规则列表，与仓储缓存同步。 */
  @State txtTocRules: TxtTocRule[] = [];
  /** 字典规则列表，字典规则页与划词「字典」查词共用同一份快照。 */
  @State dictRules: DictRule[] = [];
  /** 高亮标签规则，启动时 load 一次；详情页按 @Prop 拿快照自己算匹配（:299）。 */
  @State highlightTagRules: HighlightTagRule[] = [];
  /** 移出书架是否二次确认（:291），跟 BookInfoSettingsRepository 同步。 */
  @State bookInfoDeleteAlert: boolean = true;
  /** 当前正在编辑的替换规则；为空表示新建。 */
  @State editingReplaceRule: ReplaceRule | undefined = undefined;
  /** :220 划词「替换」带进新建规则页的 pattern 草稿（预填，不立即替换）。 */
  @State replaceRuleSeed: string = '';
  /** 全屏目录页「添加替换规则」带进来的作用域（上游 ReplaceEditRoute.scope = 书名;书源）。 */
  @State replaceRuleSeedScope: string = '';
  /** 该入口的作用域固定只作用于标题（上游 ReplaceEditRoute.isScopeTitle = true）。 */
  @State replaceRuleSeedScopeTitle: boolean = false;
  /** P5 当前正在编辑的书源；为空表示新建。 */
  @State editingBookSource: BookSource | undefined = undefined;
  /** 替换规则列表的排序模式，与 Repository 中的持久化值保持同步。 */
  @State replaceRuleSortMode: string = 'asc';
  @State replaceEnableDefault: boolean = true;
  @State readerReplaceEnabled: boolean = true;
  @State readerReplaceUsesDefault: boolean = true;
  @State bookmarkEditor: ReaderBookmark | undefined = undefined;
  @State bookmarkEditorIsNew: boolean = true;
  @State markingEditor: ReaderMarking | undefined = undefined;
  @State markingEditorIsNew: boolean = true;
  @State readerBookmarkTargetPosition: number = -1;
  @State readerBookmarkTargetRevision: number = 0;
  /**
   * 从搜索页跳进正文时带过来的结果集与当前下标。
   * 阅读页用它画两侧箭头与底部结果条（上游 `ReadBookState.searchResultIndex` 同用途）。
   */
  @State readerSearchNavItems: ReaderSearchNavItem[] = [];
  @State readerSearchNavIndex: number = -1;
  /** 跳转校验未通过时挂在这里，弹「仍要跳转吗」确认框。 */
  @State pendingBookmarkTarget: PendingBookmarkTarget | undefined = undefined;
  @State readerContent: string = '';
  /**
   * 邻章预读结果（页层批次 4）：阅读页在章末前先要一章，宿主读完经这一项送回。
   *
   * 编码成 `章号 \u0000 正文` 一次赋值。用两个 `@State` 分开发会让阅读页的
   * `@Watch` 各触发一次，中间帧章号与正文对不上，会按错的章号排错页。
   */
  @State readerAdjacentChapterPayload: string = '';
  /**
   * 正在读盘的邻章章号集合；同一章重复请求直接忽略。
   *
   * 阅读页两侧同时预读（上游 `ReaderChapterInputWindow` 三槽常驻），所以这里按章
   * 记账而不是只记一个章号——记一个的话两侧请求会互相覆盖，先发的那次回来时
   * 被当成「已下发过」丢掉。
   */
  private readerAdjacentChapterPending: Set<number> = new Set<number>();
  /** 已经下发过的邻章章号；防止同一章反复读盘。 */
  /** 上一次邻章请求所属的书；换书时在途/已下发的记账全部作废（见 requestAdjacentChapter）。 */
  private readerAdjacentChapterBookId: string = '';
  /**
   * 上游 `setComposeVisibleBodyTextPositionProvider`（ReadBookController.kt:2639-2645）：
   * 阅读页在 aboutToAppear 里注册「屏幕第一行正文在哪」的查询闭包，
   * 点朗读 / 暂停后继续时宿主用它取起点。
   */
  private visibleBodyTextProvider: (() => ReaderVisibleTextPosition | undefined) | undefined = undefined;
  /**
   * 上游 `ReadBookController.kt:153 pageChanged`：朗读暂停期间翻过页，
   * 继续时要改从可见首行重起（`:2667-2668 restartFromVisibleStart`）。
   */
  private readerPageChangedSinceAloudPause: boolean = false;
  // 正文排版初值对齐上游「无数据」层 readConfig.json[0]（设置装载完成前的一帧也用这套值）。
  @State readerFontSize: number = 24;
  @State readerParagraphSpacing: number = 6;
  @State readerLineSpacing: number = 10;
  @State readerLetterSpacing: number = 0;
  @State readerParagraphIndent: string = '　　';
  @State readerTextFont: string = '';
  @State readerTitleFont: string = '';
  @State readerSystemTypefaces: number = 0;
  /** 用户自选的字体文件夹路径，对应上游 `ReadSettings.kt:79 fontFolder`。空串表示未配置。 */
  @State readerFontFolder: string = '';
  @State readerTextItalic: boolean = false;
  @State readerTextBold: number = 0;
  @State readerTextShadow: boolean = false;
  @State readerShadowRadius: number = 16;
  @State readerShadowDx: number = 1;
  @State readerShadowDy: number = 1;
  @State readerTextShadowColor: string = '#3E3D3B';
  @State readerTextShadowColorN: string = '#3E3D3B';
  @State readerUnderline: boolean = false;
  @State readerDottedLine: boolean = false;
  @State readerUnderlineColor: string = '#3E3D3B';
  @State readerUnderlineColorNight: string = '#ADADAD';
  @State readerUnderlineHeight: number = 1;
  @State readerUnderlinePadding: number = 10;
  @State readerUnderlineExtend: boolean = false;
  @State readerUseUnderline: boolean = false;
  /** 上游 readUrlInBrowser（ReadSettings.kt:64，默认 false）：章名点击走浏览器还是内置 WebView。 */
  @State readerReadUrlInBrowser: boolean = false;
  /** 上游 useNewTocSheet（ReadSettings.kt:37，默认 true）：目录/书籍信息开阅读页内 Sheet 还是全屏页。 */
  @State readerUseNewTocSheet: boolean = true;
  /** 上游 optimizeRender（PreferKey.kt:211，默认 false）：绘制优化开关。 */
  @State readerOptimizeRender: boolean = false;
  /** 主题列表网格列数；上游 PreferKey.kt:448 的 themeGridColumns，默认 4，界面按 2..6 夹取。 */
  @State readerThemeGridColumns: number = 4;
  @State readerDottedBase: number = 6;
  @State readerDottedRatio: number = 6;
  @State readerTextFullJustify: boolean = true;
  @State readerTextBottomJustify: boolean = true;
  @State paperIndex: number = 0;
  @State dayPaperIndex: number = 0;
  @State nightPaperIndex: number = 0;
  /**
   * 背景样式表，对应上游 `ReadStyleState.items`。前 `READER_STYLE_PRESET_COUNT` 份是内置预设，
   * 其后是用户自建、可增删排序；上面三个 paperIndex 都是这张表的下标。
   */
  @State backgroundStyles: ReaderBackgroundStyle[] = copyReaderBackgroundStyles(READER_BACKGROUND_STYLES);
  /**
   * 阅读页当前是否夜间。
   *
   * 这里不再让它做独立来源：它的唯一来源是全局 `themeMode`（见 `applyThemeMode`），
   * 只作为投影向下传给 `ReaderPage` / `ReaderSettingsPage`。
   * 上游 `ReadStyleDelegate.kt:455-470` 的日夜按钮同样是写全局 `themeMode`，不是写阅读页私有值。
   */
  @State readerNightMode: boolean = true;
  @State shareReaderStyleLayout: boolean = false;
  @State showReaderBottomActionText: boolean = true;
  @State readerBottomIconStyle: number = 1;
  @State readerBottomItemsPerRow: number = 5;
  @State readerBottomRowCount: number = 1;
  @State readerBottomActions: ReaderBottomActionConfig[] = READER_LOCAL_BOTTOM_ACTION_DEFAULTS.map(
    (item: ReaderBottomActionConfig): ReaderBottomActionConfig => ({ id: item.id, enabled: item.enabled })
  );
  @State readerTopActions: ReaderBottomActionConfig[] = READER_LOCAL_TOP_ACTION_DEFAULTS.map(
    (item: ReaderBottomActionConfig): ReaderBottomActionConfig => ({ id: item.id, enabled: item.enabled })
  );
  @State readerMoreActions: ReaderMoreActionConfig[] = READER_MORE_ACTION_DEFAULTS.map(
    (item: ReaderMoreActionConfig): ReaderMoreActionConfig => ({ id: item.id, enabled: item.enabled })
  );
  /**
   * 菜单镜头半径（上游 `readMenuLensRadius`，ReadSettings.kt:110，默认 24，夹 0–48）。
   * 上游全仓没有该字段的设置入口，只在 API 33+ 液态玻璃材质下生效，ArkUI 无对应材质，
   * 因此本地只落库、不上屏（与 KI-A3 `disableReturnKey` 同一判据）。
   */
  @State readerReadMenuLensRadius: number = 24;
  /**
   * 阅读栏样式是否跟随页面（上游 `readBarStyleFollowPage`，ReadSettings.kt:68，默认 false）。
   * 上游同样没有设置入口；本地 `ReaderPage.readerMenuBaseColor()` 由纸色等 @Prop 响应式重算，
   * 天然等价，故只落库、不加开关。
   */
  @State readerReadBarStyleFollowPage: boolean = false;
  /**
   * 「更多」下拉菜单是否显示每项前置图标，上游 `showMenuIcon`（ReadSettings.kt:119，默认 false）。
   * 上游消费点 `ReadBookMenuBarFloating.kt:174` 的 `OverflowDropdownMenu`。
   */
  @State readerShowMenuIcon: boolean = false;
  /**
   * 顶部工具栏附加区域是否显示，上游 `showReadTitleAddition`（ReadSettings.kt:55，默认 true）。
   * 上游只有字段与设置界面、没有渲染消费点，本地只落库。
   */
  @State readerShowReadTitleAddition: boolean = true;
  /** 菜单不透明度 0-100，上游 `menuAlpha`（ReadSettings.kt:13，默认 100）；上游无渲染消费点，本地只落库。 */
  @State readerMenuAlpha: number = 100;
  @State readerProgressBehavior: string = 'page';
  @State readerReadSliderMode: string = '0';
  @State readerPageTouchSlop: number = 0;
  /** 上一次用过的标记样式（上游 TextProcessStyle 的 JSON），空串表示没有历史。 */
  @State readerLastMarkingStyle: string = '';
  @State readerPaddingSettings: ReaderPaddingSettings = copyReaderPaddingSettings(DEFAULT_READER_PADDING_SETTINGS);
  @State readerScreenOrientation: string = '0';
  @State readerKeepLight: string = '0';
  @State readerVolumeKeyPage: boolean = true;
  /** 朗读期间是否允许音量键翻页，对齐上游 volumeKeyPageOnPlay（ReadSettings.kt:30）。 */
  @State readerVolumeKeyPageOnPlay: boolean = true;
  @State readerKeyPageOnLongPress: boolean = false;
  @State readerNoAnimScrollPage: boolean = false;
  /** 自定义翻页按键：英文逗号分隔的键值串，对齐上游 prevKeys（存储键 prevKeyCodes）。 */
  @State readerPrevKeys: string = '';
  /** 自定义翻页按键：对齐上游 nextKeys（存储键 nextKeyCodes）。 */
  @State readerNextKeys: string = '';
  /** 鼠标滚轮翻页开关，对齐上游 mouseWheelPage。 */
  @State readerMouseWheelPage: boolean = true;
  /** 划词菜单是否展开成多行，对齐上游 expandTextMenu。 */
  @State readerExpandTextMenu: boolean = false;
  /** 划词菜单是否显示图标，对齐上游 showSelectMenuIcon。 */
  @State readerShowSelectMenuIcon: boolean = true;
  /** 划词菜单条目配置 JSON 串，对齐上游 textSelectMenuConfig；空串表示沿用内置顺序。 */
  @State readerTextSelectMenuConfig: string = '';
  /** 横屏双页档位，对齐上游 doubleHorizontalPage（ReadSettings.kt:26），'0' 全局单页。 */
  @State readerDoubleHorizontalPage: string = '0';
  /** 环境光驱动日夜提醒开关；上游 `autoSuggestDayNight`（`ReadSettings.kt:43`）。 */
  @State @Watch('onReaderAutoSuggestDayNightChanged') readerAutoSuggestDayNight: boolean = false;
  /** 禁用返回键；上游 `disableReturnKey`（`ReadSettings.kt:50`）。上游 UI 侧无消费点，本地只做可配+落库。 */
  @State readerDisableReturnKey: boolean = false;
  /** 当前书源失效时自动换源；上游 `autoChangeSource`（`ReadSettings.kt:42`，默认 true）。 */
  @State readerAutoChangeSource: boolean = true;
  /** 换源按钮默认整书换源（false 时默认单章换源）；上游 `defaultSourceChangeAll`（`ReadSettings.kt:15`，默认 true）。 */
  @State readerDefaultSourceChangeAll: boolean = true;
  /** 阅读亮度 1..100；上游 `readBrightness`（`ReadSettings.kt:22`，默认 100），按 readBrightness/100 设窗口亮度。 */
  @State readerReadBrightness: number = 100;
  /** 阅读菜单里亮度条的形态；上游 `showBrightnessView`（`ReadSettings.kt:20`），"0" 关闭 / "1" 横排 / "2" 竖排。 */
  @State readerShowBrightnessView: string = '0';
  /** 竖排亮度条贴哪一侧；上游 `brightnessVwPos`（`ReadSettings.kt:21`），"0" 左 / "1" 右。 */
  @State readerBrightnessVwPos: string = '1';
  /** 亮度是否跟随系统；上游 `brightnessAuto`（`ReadSettings.kt:23`，默认 true）。 */
  @State readerBrightnessAuto: boolean = true;
  /** 正文行高适配；上游 `readBodyToLh`（`ReadSettings.kt:14`，默认 true），存储键同名。 */
  @State readerReadBodyToLh: boolean = true;
  /** 自定义中文分行；上游 `useZhLayout`（`ReadSettings.kt:19`，默认 false），只参与分页输入签名。 */
  @State readerUseZhLayout: boolean = false;
  /** 正文避让显示缺口；上游 `paddingDisplayCutouts`（`ReadSettings.kt:11`，默认 false）。 */
  @State readerPaddingDisplayCutouts: boolean = false;
  /** 适配书籍自带特殊样式；上游 `adaptSpecialStyle`（`ReadSettings.kt:18`，默认 true）。 */
  @State readerAdaptSpecialStyle: boolean = true;
  /** 底栏圆角（vp）；上游 readMenuBottomCornerRadius 默认 32，存 0-32。 */
  @State readerReadMenuBottomCornerRadius: number = 32;
  /** 底栏是否悬浮；上游 readMenuFloatingBottomBar 默认开。 */
  @State readerReadMenuFloatingBottomBar: boolean = true;
  /** 底栏模糊模式；0 关闭 / 1 液态玻璃 / 2 雾化，上游 readMenuBottomBarBlurMode。 */
  @State readerReadMenuBottomBarBlurMode: number = 0;
  /** 底栏模糊样式；0 填充 / 1 渐变，上游 readMenuBottomBarBlurStyle。 */
  @State readerReadMenuBottomBarBlurStyle: number = 0;
  /** 底栏按钮液态玻璃；上游 readMenuBottomBarLiquidGlassButtons。 */
  @State readerReadMenuBottomBarLiquidGlassButtons: boolean = false;
  /** 菜单不透明度（0-100）；底栏与顶栏共用上游 readMenuBlurAlpha，默认 85。 */
  @State readerReadMenuBlurAlpha: number = 85;
  /** 标题栏胶囊；上游 readMenuTopBarTitleCapsule（ReadSettings.kt:100，默认 false）。 */
  @State readerReadMenuTopBarTitleCapsule: boolean = false;
  /** 标题栏显示方式，四值字符串 "0"-"3"；上游 titleBarMode（ReadSettings.kt:12，默认 "1"）。 */
  @State readerTitleBarMode: string = '1';
  /** 标题栏精简；上游 titleBarCompact（ReadSettings.kt:120，默认 false）。 */
  @State readerTitleBarCompact: boolean = false;
  /** 标题栏图标样式 0/1/2；上游 titleBarIconStyle（ReadSettings.kt:91，默认 0）。 */
  @State readerTitleBarIconStyle: number = 0;
  /** 顶栏模糊模式 0/1/2；上游 readMenuTopBarBlurMode（ReadSettings.kt:96，默认 0）。 */
  @State readerReadMenuTopBarBlurMode: number = 0;
  /** 顶栏模糊样式 0 填充 / 1 渐变；上游 readMenuTopBarBlurStyle（ReadSettings.kt:103，默认 0）。 */
  @State readerReadMenuTopBarBlurStyle: number = 0;
  /** 顶栏按钮液态玻璃；上游 readMenuTopBarLiquidGlassButtons（ReadSettings.kt:98，默认 false）。 */
  @State readerReadMenuTopBarLiquidGlassButtons: boolean = false;
  /** 顶栏按钮合并；上游 readMenuTopBarMergeButtons（ReadSettings.kt:99，默认 false）。 */
  @State readerReadMenuTopBarMergeButtons: boolean = false;
  /** 菜单工具栏样式 0 跟随系统 / 1 跟随阅读背景 / 2 自定义；上游 readBarStyle（ReadSettings.kt:69，默认 1）。 */
  @State readerReadBarStyle: number = 1;
  /** 菜单调色板样式，空串表示跟随系统；上游 readMenuPaletteStyle（ReadSettings.kt:109，默认空串）。 */
  @State readerMenuPaletteStyle: string = '';
  /** 菜单色板来源 0 种子色 / 1 自定义颜色；上游 readMenuColorMode（ReadSettings.kt:88，默认 1）。 */
  @State readerMenuColorMode: number = 1;
  /** 菜单背景色，空串表示未设置；上游 readMenuBgColor（ReadSettings.kt:80，默认 0）。 */
  @State readerMenuBgColor: string = '';
  /** 菜单背景色（夜间）；上游 readMenuBgColorNight（ReadSettings.kt:83，默认 0）。 */
  @State readerMenuBgColorNight: string = '';
  /** 菜单容器色，空串时回落菜单背景色；上游 readMenuContainerColor（ReadSettings.kt:82，默认 0）。 */
  @State readerMenuContainerColor: string = '';
  /** 菜单容器色（夜间）；上游 readMenuContainerColorNight（ReadSettings.kt:85，默认 0）。 */
  @State readerMenuContainerColorNight: string = '';
  /** 菜单强调色，「种子色」项与它共用同一字段；上游 readMenuAccentColor（ReadSettings.kt:81，默认 0）。 */
  @State readerMenuAccentColor: string = '';
  /** 菜单强调色（夜间）；上游 readMenuAccentColorNight（ReadSettings.kt:84，默认 0）。 */
  @State readerMenuAccentColorNight: string = '';
  /** 菜单栏边框宽度（0 表示不显示边框）；上游 readMenuBorderWidth（ReadSettings.kt:111，默认 1）夹 0–4。 */
  @State readerMenuBorderWidth: number = 1;
  /** 菜单栏边框颜色（日间）；上游 readMenuBorderColor（ReadSettings.kt:112，默认 0 未设置）。 */
  @State readerMenuBorderColor: string = '';
  /** 菜单栏边框颜色（夜间）；上游 readMenuBorderColorNight（ReadSettings.kt:113）。 */
  @State readerMenuBorderColorNight: string = '';
  /** 菜单模糊半径；上游 readMenuBlurRadius（ReadSettings.kt:105，默认 24）夹 0–32。 */
  @State readerMenuBlurRadius: number = 24;
  /** 菜单文字与图标颜色（日间）；上游 readMenuTextColor（ReadSettings.kt:86，默认 0 未设置）。 */
  @State readerMenuTextColor: string = '';
  /** 菜单文字与图标颜色（夜间）；上游 readMenuTextColorNight（ReadSettings.kt:87）。 */
  @State readerMenuTextColorNight: string = '';
  /** 菜单模糊层着色（日间）；上游 readMenuBlurColor（ReadSettings.kt:107，默认 0 未设置）。 */
  @State readerMenuBlurColor: string = '';
  /** 菜单模糊层着色（夜间）；上游 readMenuBlurColorNight（ReadSettings.kt:108）。 */
  @State readerMenuBlurColorNight: string = '';
  // 浮动图标四项（KI-E3），对齐上游 ReadSettings.kt:102/114-117。
  @State readerShowTitleBarIcons: boolean = false;
  @State readerTitleBarIconPosition: number = 3;
  @State readerReadMenuFloatingIconLiquidGlass: boolean = false;
  /**
   * 浮动图标行按钮池，与顶栏操作按钮分开保存（上游 `ReadBookMenuBarFloating.kt:411`）。
   * 默认启用项对齐上游 `ReadButtonConfigDelegate.DEFAULT_ENABLED_BUTTON_IDS`
   * （search / auto_page / catalog / read_aloud / setting），与底栏默认一致，故取 BOTTOM 默认池。
   */
  @State readerFloatingIcons: ReaderBottomActionConfig[] = READER_LOCAL_BOTTOM_ACTION_DEFAULTS.map(
    (item: ReaderBottomActionConfig): ReaderBottomActionConfig => ({ id: item.id, enabled: item.enabled })
  );
  @State readerTitleBarCustomIcons: string = '';
  @State readerReadMenuCustomIcons: string = '';
  /** 环境光提醒：本会话已拒绝过「切到深色」的提醒，对齐上游 `hasDismissedDarkReminder`。 */
  @State readerDayNightReminderDismissedDark: boolean = false;
  /** 环境光提醒：本会话已拒绝过「切到浅色」的提醒，对齐上游 `hasDismissedLightReminder`。 */
  @State readerDayNightReminderDismissedLight: boolean = false;
  /** 环境光提醒的可见文案；空串表示没有提醒在显示。上游是 5 秒自动消失的底部胶囊。 */
  @State readerDayNightReminderText: string = '';
  /** 提醒要切到的目标模式；只在 `readerDayNightReminderText` 非空时有意义。 */
  @State readerDayNightReminderTargetNight: boolean = false;
  /** 提醒的请求序号：连续触发时只认最后一次，避免定时器把新提醒提前关掉。 */
  private readerDayNightReminderRequestId: number = 0;
  /** 上次弹出提醒的时间戳，用于上游那 10 分钟冷却（`REMINDER_COOLDOWN_MS`）。 */
  private readerDayNightReminderLastAt: number = 0;
  /** 环境光订阅是否在跑，避免重复 `sensor.on`。 */
  private readerAmbientLightSubscribed: boolean = false;
  @State readerReadingAnchorEnabled: boolean = true;
  /** 朗读脱离提示；上游 PreferKey.kt:122 的 readAloudDetachReminderEnabled，默认 false。 */
  @State readerReadAloudDetachReminderEnabled: boolean = false;
  @State readerSwipeToAddBookmark: boolean = false;
  /** 阅读页书签角标宽度（dp），0 表示不显示；与上游 bookmarkBadgeSize 对齐。 */
  @State readerBookmarkBadgeSize: number = 10;
  /** 自定义书签角标图片路径，空串表示用默认丝带；与上游 bookmarkBadgeImage 对齐。 */
  @State readerBookmarkBadgeImage: string = '';
  @State readerSelectText: boolean = true;
  /** 滑动进度条时震动；上游 ReadSettings.kt:36 sliderVibrator。上游 UI 无消费点，本地同样只落库。 */
  @State readerSliderVibrator: boolean = false;
  /** 选择正文时震动；上游 ReadSettings.kt:41 selectVibrator，消费点在选区手势。 */
  @State readerSelectVibrator: boolean = false;
  /**
   * 中文简繁体转换档位：0 = 不转换、1 = 繁转简、2 = 简转繁。
   * 上游 ReadSettings.kt:118 chineseConverterType，设置项在排版面板。
   */
  @State readerChineseConverterType: number = 0;
  /** 正文日间/夜间颜色；上游 ReadBookConfig.kt:55-56 textColor / textColorNight，默认取 readConfig.json[0]。 */
  @State readerTextColor: string = '#ff0b0b0b';
  @State readerTextColorNight: string = '#ADADAD';
  /** 正文强调色；上游 ReadBookConfig.kt:62 textAccentColor，用于链接/搜索结果/朗读段落。 */
  @State readerTextAccentColor: string = '#834E00';
  @State readerTextAccentColorNight: string = '#FE4D55';
  /**
   * 自定义背景；上游 ReadBookConfig.kt:537-551。
   * 默认取上游「无数据」层 readConfig.json[0]：bgStr 本身就是颜色值（#ffc0edc6 / #000000），
   * 非空且 bgType=0 时优先于 paperIndex 指向的内置方案。
   */
  @State readerBgStr: string = '#ffc0edc6';
  @State readerBgStrNight: string = '#000000';
  @State readerBgType: number = 0;
  @State readerBgTypeNight: number = 0;
  @State readerBgAlpha: number = 100;
  @State readerDarkStatusIcon: boolean = true;
  @State readerDarkStatusIconNight: boolean = false;
  // 标题排版十四个字段，对齐上游 help/config/ReadBookConfig.kt:596-608。
  @State readerTitleMode: number = 0;
  @State readerTitleSize: number = 4;
  @State readerTitleSizeRelative: boolean = true;
  @State readerTitleTopSpacing: number = 0;
  @State readerTitleBottomSpacing: number = 0;
  @State readerTitleColor: string = '';
  @State readerTitleColorNight: string = '';
  @State readerTitleBold: number = 500;
  @State readerTitleLineSpacingExtra: number = 12;
  @State readerTitleLineSpacingSub: number = 12;
  @State readerTitleSegType: number = 0;
  @State readerTitleSegScaling: number = 1;
  @State readerTitleSegDistance: number = 4;
  @State readerTitleSegFlag: string = '';
  /** 「移除重复标题」按章节开关：对齐上游 MenuSameTitleRemoved，非持久化。 */
  @State readerRemoveRepeatedTitle: boolean = true;
  @State readerMaxLengthWithNoToc: number = 3000;
  @State eyeProtectionEnabled: boolean = false;
  @State eyeProtectionAutoNight: boolean = false;
  @State eyeProtectionSchedule: boolean = false;
  @State eyeProtectionIntensity: number = 50;
  @State eyeProtectionStartTime: string = '22:00';
  @State eyeProtectionEndTime: string = '07:00';
  @State eyeProtectionMinute: number = Math.floor(Date.now() / 60000);
  @State readerAnchorOriginBook: Book | undefined = undefined;
  @State readerAnchorOriginChapter: string = '';
  @State readerAnchorJumpCount: number = 0;
  @State readerTocUseReplace: boolean = false;
  @State readerTocShowWordCount: boolean = true;
  @State readerClickImageBehavior: string = '2';
  @State readerClickRegionActions: string[] = [...READER_CLICK_REGION_DEFAULTS];
  @State readerHideStatusBar: boolean = false;
  @State readerHideNavigationBar: boolean = false;
  @State readerImagePreviewOpen: boolean = false;
  /** 划词菜单是否展开：由 ReaderPage 上报，供系统返回键先关浮层（等价上游 Popup 的 dismissOnBackPress）。 */
  @State readerSelectionMenuOpen: boolean = false;
  /** +1 即请求 ReaderPage 关闭划词菜单（同一 revision 范式，见 readerImagePreviewCloseRevision）。 */
  @State readerSelectionMenuCloseRevision: number = 0;
  /** 快速标记面板是否展开：由 ReaderPage 上报，供系统返回键先关浮层（等价上游 Popup 的 dismissOnBackPress）。 */
  @State readerQuickMarkOpen: boolean = false;
  /** +1 即请求 ReaderPage 关闭快速标记面板。 */
  @State readerQuickMarkCloseRevision: number = 0;
  @State readerImagePreviewCloseRevision: number = 0;
  @State autoReadSpeed: number = 10;
  @State readerPageAnimation: number = 0;
  @State readerPageAnimationEInk: number = 4;
  @State readerAnimationSpeed: number = 2;
  @State readerInfoSettings: ReaderInfoSettings = DEFAULT_READER_INFO_SETTINGS;
  @State backupBusy: boolean = false;
  @State backupStatusMessage: string = '';
  // 四份忽略键，与上游 BackupConfig.kt:41-67 的四个文件一一对应：
  // backupIgnore / backupDbIgnore 作用于备份，restoreIgnore / dbIgnore 作用于恢复。
  @State backupIgnoreKeys: string[] = [];
  @State backupDbIgnoreKeys: string[] = [];
  @State restoreIgnoreKeys: string[] = [];
  @State restoreDbIgnoreKeys: string[] = [];
  @State backupCategoryOptions: BackupCategoryOption[] = appContainer().backup.categoryOptionsList();
  @State webDavSettings: WebDavSettings = defaultWebDavSettings();
  @State webDavTesting: boolean = false;
  @State webDavBackupNames: string[] = [];
  /**
   * 向导第 2 页（备份与恢复）的输入态，对齐上游 `OnboardingViewModel.kt:40-49` 的 UiState：
   * 三项 WebDAV 取当前配置、`onboardingAppPassword` 取本地明文密码（上游 `LocalConfig.password ?: ""`）。
   * 输入值只在本页与这里之间流动，点「保存」或「恢复」才写盘（上游 `saveWebDavConfig()`）。
   */
  @State onboardingWebDavUrl: string = '';
  @State onboardingWebDavAccount: string = '';
  @State onboardingWebDavPassword: string = '';
  @State onboardingAppPassword: string = '';
  /** 忙碌提示（空串不显示），对齐上游 `BusyDialog(state.busyText)`。 */
  @State onboardingBusyText: string = '';
  /** 远端备份名列表（空数组不显示选择框），对齐上游 `BackupSelectorDialog(state.backupNames)`。 */
  @State onboardingBackupNames: string[] = [];
  /** 恢复失败文案（空串不显示），对齐上游 `RestoreErrorDialog(state.restoreErrorMessage)`。 */
  @State onboardingRestoreError: string = '';
  @State onboardingLoaded: boolean = false;
  /**
   * 主题真值是否已广播进 AppStorage。
   *
   * 首帧与「真值到达」之间有一个空窗：`@StorageProp('themeColorSurfacePrimary')` 等的默认值是浅色，
   * 真值由 `applyThemeMode` → `applyThemeColors` 广播。空窗期根背景改用
   * `$r('app.color.start_window_background')`（base/dark 限定目录，天然跟随系统深浅色）顶上，
   * 避免深色主题下露一帧浅底。
   */
  @State themeColorsReady: boolean = false;
  @State onboardingComplete: boolean = false;
  /**
   * 全局深色模式开关，上游 `AppShellSettings.themeMode`（`"0"` 跟随系统 / `"1"` 亮色 / `"2"` 暗色）。
   *
   * 这是本地日夜的唯一来源：主题设置页下拉、阅读页日夜按钮、首次启动向导都写它，
   * 界面颜色由 `resources/dark` 资源目录按 `setColorMode` 的结果自动切换。
   */
  @State themeMode: string = '0';
  /** 调色板序号，与 `themeMode` 一同落盘，对齐上游 `theme.paletteStyle`。 */
  @State themePaletteIndex: number = 0;
  /**
   * 全局字体缩放 8..16（10 = 1.0x），对齐上游 `AppShellSettings.kt:5 fontScale`。
   *
   * 上游在 `base/AppContextWrapper.kt:18-25 applyFont()` 里把它写进 `Configuration.fontScale`；
   * ArkUI 的等价机制是 `ApplicationContext.setFontSizeScale`，见 `applyThemeFontScale`。
   */
  @State themeFontScale: number = 10;
  /** 是否显示状态栏，对齐上游 `AppShellSettings.kt:10 showStatusBar`。 */
  @State themeShowStatusBar: boolean = true;
  /**
   * 是否启用滑动时动画，对齐上游 `AppShellSettings.kt:11 swipeAnimation`。
   *
   * 上游这个键**没有任何渲染消费者**（`ThemeConfigScreen.kt:362` 上方还留着
   * 「这个可以不要了」的 TODO），所以本地也只落盘、不造一个上游没有的动画效果。
   */
  @State themeSwipeAnimation: boolean = true;
  /** 书籍详情页界面颜色是否跟随封面取色，对齐上游 `ThemeSettings.bookInfoFollowCoverColor`。 */
  @State bookInfoFollowCoverColor: boolean = true;
  /** 网络封面背景模式 `off`/`on`/`off_for_default`，对齐上游 `bookInfoNetworkCoverBackground`。 */
  @State bookInfoNetworkCoverBackground: string = 'on';
  /** 默认封面背景模式，对齐上游 `bookInfoDefaultCoverBackground`。 */
  @State bookInfoDefaultCoverBackground: string = 'on';
  /** 无关联规则时按作者搜索，对齐上游 `bookInfoAuthorSearchFallback`（默认 false）。 */
  @State bookInfoAuthorSearchFallback: boolean = false;
  /** 容器底色不透明度 0..100，对齐上游 `ThemeSettings.kt:24 containerOpacity`（默认 100）。 */
  @State themeContainerOpacity: number = CONTAINER_OPACITY_DEFAULT;
  /** 关闭设置分组圆角，对齐上游 `disableSplicedColumnGroupCornerRadius`（默认 false）。 */
  @State themeDisableGroupCorner: boolean = false;
  /** 覆盖卡片圆角总开关，对齐上游 `overrideBaseCardCornerRadius`（默认 false）。 */
  @State themeOverrideCardCorner: boolean = false;
  /** 卡片圆角数值 0..40，对齐上游 `baseCardCornerRadius`（默认 16）。 */
  @State themeCardCornerRadius: number = CARD_RADIUS_DEFAULT;
  /** 覆盖卡片边框总开关，对齐上游 `overrideBaseCardBorder`（默认 false）。 */
  @State themeOverrideCardBorder: boolean = false;
  /** 边框宽度 0..5，对齐上游 `baseCardBorderWidth`（默认 1）。 */
  @State themeCardBorderWidth: number = CARD_BORDER_WIDTH_DEFAULT;
  /** 日间边框色，空串表示未设置（上游 Int 0）。 */
  @State themeCardBorderColorDay: string = '';
  /** 夜间边框色，空串表示未设置。 */
  @State themeCardBorderColorNight: string = '';
  /** 显示分隔线，对齐上游 `enableItemDivider`（默认 false）。 */
  @State themeEnableItemDivider: boolean = false;
  /** 分隔线宽度 0..5，对齐上游 `itemDividerWidth`（默认 1）。 */
  @State themeItemDividerWidth: number = DIVIDER_WIDTH_DEFAULT;
  /** 分隔线长度 30..100（百分比），对齐上游 `itemDividerLength`（默认 80）。 */
  @State themeItemDividerLength: number = DIVIDER_LENGTH_DEFAULT;
  /** 分隔线颜色，空串表示未设置（上游 Int 0）。 */
  @State themeItemDividerColor: string = '';
  /** 容器背景图总开关，对齐上游 `enableContainerBackgroundImage`（默认 false）。 */
  @State themeEnableContainerBackgroundImage: boolean = false;
  /** 大容器日间背景图本地路径，空串表示未选择。 */
  @State themeLargeContainerBackgroundLight: string = '';
  /** 大容器夜间背景图本地路径。 */
  @State themeLargeContainerBackgroundDark: string = '';
  /** 项目日间背景图本地路径。 */
  @State themeItemBackgroundLight: string = '';
  /** 项目夜间背景图本地路径。 */
  @State themeItemBackgroundDark: string = '';
  /**
   * 大容器背景图透明度 0..100，对齐上游 `PreferKey.kt:271 appColumnBackgroundOpacity`
   * 与 `ThemeSettings.kt:61`（默认 100）。语义是背景图绘制的 alpha
   * （`AppContainerBackground.kt:61-64`），与 `themeContainerOpacity`（容器底色）不同。
   */
  @State themeAppColumnBackgroundOpacity: number = 100;
  /** 项目背景图透明度 0..100，对齐上游 `PreferKey.kt:272 glassCardBackgroundOpacity`。 */
  @State themeGlassCardBackgroundOpacity: number = 100;
  /** 纯黑深色模式（AMOLED），对齐上游 `ThemeSettings.kt:6 isPureBlack`。 */
  @State themePureBlack: boolean = false;
  /** 全 App 日间背景图，对齐上游 `PreferKey.kt:281 backgroundImage`。 */
  @State themeBackgroundImage: string = '';
  /** 全 App 夜间背景图，对齐上游 `PreferKey.kt:287 backgroundImageNight`。 */
  @State themeBackgroundImageNight: string = '';
  /** 日间背景图虚化半径，对齐上游 `backgroundImageBlurring`（默认 0）。 */
  @State themeBackgroundBlur: number = 0;
  /** 夜间背景图虚化半径，对齐上游 `backgroundImageNightBlurring`（默认 0）。 */
  @State themeBackgroundNightBlur: number = 0;
  /** 首页是否出现在主导航；上游 `AppShellSettings.kt:6 showHome`。 */
  @State themeShowHome: boolean = true;
  /** 发现是否出现在主导航；上游 `AppShellSettings.kt:7 showDiscovery`。 */
  @State themeShowDiscovery: boolean = true;
  /** 订阅是否出现在主导航；上游 `AppShellSettings.kt:8 showRss`。 */
  @State themeShowRss: boolean = true;
  /** 默认主页面；上游 `AppShellSettings.kt:17 defaultHomePage`。 */
  @State themeDefaultHomePage: string = DEFAULT_HOME_PAGE_DEFAULT;
  /** 主导航顺序；上游 `AppShellSettings.kt:18 mainNavigationOrder`。 */
  @State themeMainNavigationOrder: string = MAIN_NAVIGATION_ORDER_DEFAULT;
  /**
   * :368（批6，r360）：书架首屏数据是否还在加载。
   * 冷启动首帧书架是空的，标题这时显示「加载中…」并切逐字动画——上游
   * `BookshelfScreen.kt:1356-1361` 用 `useCharMode = uiState.isLoading`，
   * 逐字只是新字滑入/旧字滑出的进出场方式，**字符本身始终可见**。
   * 这里只负责驱动那个「加载中/已到位」的边界，逐字动画本身在 AppTopBar.titleLine 里。
   * 初始值为 true：进程从冷启动进来时书架必然是空的。
   */
  @State bookshelfLoading: boolean = true;
  /**
   * 书架「回到顶部」请求计数（上游 MainScreen.kt:246-249 bookshelfScrollToTopRequest）。
   * 底栏重复点「书架」时自增，BookshelfPage 用 @Watch 接住并滚到顶部。
   * 用计数而不是布尔量：连点两次也要各触发一次滚动。
   */
  @State bookshelfScrollToTopRequest: number = 0;
  /** 导航标签模式；上游 `AppShellSettings.kt:19 labelVisibilityMode`。 */
  @State themeLabelVisibilityMode: string = LABEL_VISIBILITY_DEFAULT;
  /**
   * 平板界面导航方式（auto/always/landscape/off），上游 `PreferKey.kt:363 tabletInterface`。
   * 判据在 `data/MainNavigationSettings.ets` 的 `shouldUseNavigationRail()`。
   */
  @State themeTabletInterface: string = TABLET_INTERFACE_DEFAULT;
  /**
   * 应用内多栏档位（auto/landscape/always/off），上游 `PreferKey.kt:364 multiPaneMode`。
   * 判据在 `data/MainPaneLayout.ets` 的 `paneLayout()` / `shouldUseListDetail()`。
   */
  @State themeMultiPaneMode: string = MULTI_PANE_DEFAULT;
  /** 导航区可用宽高（vp），由外层容器 onAreaChange 灌入，供侧栏判据使用。 */
  @State navigatorWidthVp: number = 0;
  @State navigatorHeightVp: number = 0;
  /**
   * 内容层（侧栏右侧那一块）的宽高（vp）。
   *
   * `navigatorWidthVp` 量的是整个窗口，含侧栏那 88vp；双栏是在内容层里并排，
   * 用它算窗格宽度会让右栏越过屏幕右缘（实测右栏贴边被裁）。上游
   * `MainAdaptiveLayout.kt:139` 的 `bounds` 也是内容区矩形，不是窗口矩形。
   */
  @State paneAreaWidthVp: number = 0;
  @State paneAreaHeightVp: number = 0;
  /**
   * 双栏的返回栈，只含参与双栏的路由。
   *
   * 上游用 Navigation 3 的 back stack 承载（`ui/main/MainPaneNavigation.kt`），栈顶是详情、
   * 其下是列表，最后两项成对时并排渲染。本地没有场景策略，用这个数组模拟同一件事：
   * 栈尾两项分别渲染到右栏与左栏，栈里只有一项时单栏。
   */
  @State paneStack: AppRoute[] = [AppRoute.HOME];
  /**
   * 双栏展开进度 0..1，对齐上游 `ListDetailSceneStrategy.kt:93` 的 `PaneExpansionAnimations`。
   * 0 = 左栏占满窗口（单栏形态），1 = 左右两栏各占自己的宽度。
   */
  @State paneExpansion: number = 0;

  /** 预见性返回手势；上游 `AppShellSettings.kt:9 predictiveBackEnabled`。ArkUI 无等价能力，只落盘。 */
  @State themePredictiveBack: boolean = true;
  /** 阅读界面共享元素动画；上游 `AppShellSettings.kt:10 readerSharedElementEnabled`。 */
  @State themeReaderSharedElement: boolean = true;
  /**
   * 当前这次开书用的共享元素键（来自书架卡片，见 `data/BookCoverSharedElement.ets`）。
   *
   * 对齐上游 `MainNavGraph.kt:976` 把 `route.sharedCoverKey` 传给 `ReadBookRouteScreen`：
   * 键随这一次导航一起走，不参与持久化；空串表示这次开书不参与共享元素转场。
   */
  @State readerSharedCoverKey: string = '';
  /** 顶栏与底栏的 15 个键，对齐上游 `TopBottomBarSettingsSheet.kt` + `ThemeSettings.kt:35-46`。 */
  @State themeEnableBlur: boolean = false;
  @State themeEnableProgressiveBlur: boolean = false;
  @State themeUseFlexibleTopAppBar: boolean = true;
  @State themeTopBarButtonStyle: string = TOP_BAR_BUTTON_STYLE_DEFAULT;
  @State themeMergeTopBarActions: boolean = false;
  @State themeShowBottomView: boolean = true;
  @State themeUseFloatingBottomBar: boolean = false;
  @State themeUseFloatingBottomBarLiquidGlass: boolean = false;
  @State themeBottomBarLensRadius: number = BOTTOM_BAR_LENS_RADIUS_DEFAULT;
  @State themeTopBarBlurRadius: number = TOP_BAR_BLUR_RADIUS_DEFAULT;
  @State themeBottomBarBlurRadius: number = BOTTOM_BAR_BLUR_RADIUS_DEFAULT;
  @State themeTopBarBlurAlpha: number = TOP_BAR_BLUR_ALPHA_DEFAULT;
  @State themeBottomBarBlurAlpha: number = BOTTOM_BAR_BLUR_ALPHA_DEFAULT;
  @State themeTopBarOpacity: number = TOP_BAR_OPACITY_DEFAULT;
  @State themeBottomBarOpacity: number = BOTTOM_BAR_OPACITY_DEFAULT;
  /** 应用字体在沙箱内的绝对路径；空串表示系统默认字体。对齐上游 `ThemeSettings.appFontPath`。 */
  @State themeAppFontPath: string = '';
  /**
   * 主导航十个自定义图标槽位，对齐上游 `AppShellSettings.kt:20-29`。
   *
   * 每个值都是 `filesDir/nav_icons/<内容摘要>.png` 的绝对路径，空串表示用内置矢量图标。
   * 渲染端在 `navigationTabIconPath()` 里按 route + 选中态取。
   */
  @State themeNavIconHome: string = '';
  @State themeNavIconBookshelf: string = '';
  @State themeNavIconExplore: string = '';
  @State themeNavIconRss: string = '';
  @State themeNavIconMy: string = '';
  @State themeNavIconHomeSelected: string = '';
  @State themeNavIconBookshelfSelected: string = '';
  @State themeNavIconExploreSelected: string = '';
  @State themeNavIconRssSelected: string = '';
  @State themeNavIconMySelected: string = '';
  /**
   * 当前使用的桌面图标 id，空串表示默认图标。
   *
   * 上游 `PreferKey.launcherIcon` 存 launcher-alias 类名，由 `LauncherIconHelp.changeIcon` 启用对应组件；
   * 鸿蒙没有 alias，等价物是 AppGallery Kit 动态图标 id（`data/LauncherIconLibrary.ets`），
   * 语义相同：记住用户选的那个，冷启动后 `applyLauncherIcon` 重新应用一次。
   */
  @State themeLauncherIconId: string = '';
  /**
   * 自定义主题配色（上游 `appTheme == "12"` 那套）。
   *
   * 只在调色板序号为 12 且深度个性化开着、且至少设了一个颜色时才真正参与换肤，
   * 判断顺序对齐上游 `ui/theme/AppTheme.kt:105-125`。
   */
  @State themeCustomColors: CustomThemeSnapshot = defaultCustomThemeSnapshot();
  @State homeDashboardSections: HomeDashboardSection[] = [...HOME_DASHBOARD_SECTIONS];
  @State homeGoalMinutes: number = 30;
  @State homeTodayReadMinutes: number = 0;
  /**
   * 首页 WebDAV 卡的四态，照上游 `HomeViewModel.kt:363-368` 的 `HomeBackupState`：
   * `homeLatestBackupName` / `homeLatestBackupTime` 对应 `latest`（时间为毫秒，0 表示没有），
   * `homeBackupLoading` 是 `isLoading`、`homeBackupLoadError` 是 `isLoadError`、
   * `homeBackupActionRunning` 是 `isActionRunning`。
   */
  @State homeLatestBackupName: string = '';
  @State homeLatestBackupTime: number = 0;
  @State homeBackupLoading: boolean = false;
  @State homeBackupLoadError: boolean = false;
  @State homeBackupActionRunning: boolean = false;
  /** 首页备份动作互斥，对应上游 `HomeViewModel.kt:46` 的 `backupActionMutex`。 */
  private homeBackupActionBusy: boolean = false;
  /** 首页最新备份刷新的自增代号，对应上游 `refreshLatestBackup()` 的「取消在途刷新」。 */
  private homeBackupRefreshToken: number = 0;
  /** 首页备份/恢复选项弹层：'' 关闭 / 'backup' 备份三选一 / 'restore' 恢复二选一。 */
  @State homeBackupSheet: string = '';
  private pendingBackup: BackupSelection | undefined = undefined;
  private readerBookmarkToggleQueue: Promise<void> = Promise.resolve();
  /** 系统 TTS 朗读播放器（批 3）。单例，引擎复用，退阅读页不 shutdown。 */
  private readonly readAloudPlayer: SystemTtsPlayer = SystemTtsPlayer.getInstance();
  /**
   * 朗读时的背景音乐轨（上游 `BaseReadAloudService.readAloudBgm`）。
   *
   * 与朗读播放器同生同灭：起手时建、停朗读/换章/页面销毁时 release。它是一条独立的
   * 播放器，不抢音频焦点，所以朗读停了它不会跟着停，必须自己收。
   * 首帧为 null——没起过朗读就不该占着一条音频轨。
   */
  private readAloudBgm: ReadAloudBgmPlayer | null = null;
  // 批6：改 @State，播放/停止要驱动 ReaderPage 朗读胶囊的显隐。
  @State readAloudActive: boolean = false;
  /** 批4：当前朗读段区间，传给 ReaderPage 做高亮与翻页跟随；stop 时播放器上报 start<0 清空。 */
  @State readAloudSpan: ReadAloudSpan = EMPTY_READ_ALOUD_SPAN;
  /** 批5：朗读偏好快照，供面板显示与编辑；打开面板/启动朗读时从仓库载入。 */
  @State readAloudSettings: ReadAloudSettingsSnapshot = DEFAULT_READ_ALOUD_SETTINGS;
  /**
   * 背景音乐总音量（0..1），只给经典面板的滑杆做初值。
   *
   * 上游把它放在 `ReadBookContract.kt:337 bgmVolume`（UI 状态），权威存储是
   * `BgmPoolStore`（`BgmPoolEntities` 的配乐 prefs）。所以这里是一份快照，打开面板时重取。
   */
  @State aloudBgmVolume: number = 1;
  // 批8：HTTP 朗读源选中态与引擎页数据源。
  @State httpTtsSources: HttpTts[] = [];
  @State httpTtsVoices: ReadAloudVoice[] = [];
  @State httpTtsSelection: HttpTtsSelection = EMPTY_HTTP_TTS_SELECTION;
  /** 云 TTS 引擎行（cloud_tts_engines 表）。 */
  @State cloudTtsEngines: CloudTtsEngine[] = [];
  /** 当前默认朗读引擎选择（对齐上游 ReadAloudSettings.ttsEngine 的全局那一半）。 */
  @State readAloudEngineSelection: ReadAloudEngineSelection = EMPTY_READ_ALOUD_ENGINE_SELECTION;
  /**
   * cue 路由用的引擎目录（HTTP 源 + 云引擎两张表 + 支持类型 + 默认路由）。
   * 由 `configureCueRouting` 装配后留存，供跨章预合成复用——预合成必须与实际播放
   * 用同一份目录，否则「预合成的音色」与「播放时路由出的音色」不是同一条，缓存对不上。
   */
  private readAloudCueCatalog: CueEngineCatalog | null = null;
  private readonly cloudTtsSynthesizer: CloudTtsAudioSynthesizer = new CloudTtsAudioSynthesizer();
  /** 系统引擎「合成到文件」（上游 `CloudTtsViewModel.systemSynthesizer`），试听走它。 */
  private readonly systemFileSynthesizer: SystemTtsFileSynthesizer = new SystemTtsFileSynthesizer();
  /** 批5：三开关小面板是否叠在朗读面板之上。 */
  @State showAloudConfig: boolean = false;
  /** 批5：面板展示的播放状态/句序，来自 SystemTtsPlayer 回调。 */
  @State aloudStateNum: number = 0;
  @State aloudUnitIndex: number = 0;
  @State aloudUnitTotal: number = 0;
  /** 听书页：当前句/下一句/全文段列表，来自 SystemTtsPlayer 的 onTextChange（与高亮同源）。 */
  @State aloudCurrentText: string = '';
  @State aloudNextText: string = '';
  @State aloudTexts: string[] = [];
  /**
   * 有声书播放页全屏浮层显隐。
   *
   * 上游同样不是导航栈里的一页：`MainNavGraph.kt:1176` 的 `entry<MainRouteAudioPlay>` 只是
   * 「兼容已保存的导航栈」的壳，注释原文「新入口在 MainActivity 直接打开同窗口播放浮层」，
   * 壳里 `ReadAloudPlayerOverlayBus.request(...)` 后立刻 `onNavigateBack()`。所以本地照听书页
   * 的写法挂根级浮层，不占 `routeContent` 的分支。
   */
  @State showAudioPlayPage: boolean = false;
  /** 播放页要播的书（主键路径）；空串表示沿用引擎里当前这本（上游 `bookUrl.ifBlank { AudioPlay.book?.bookUrl }`）。 */
  @State audioPlayBookUrl: string = '';
  /** 是否从书架进入（上游 `createAudioPlayIntent(context, bookUrl, inBookshelf = true)`）。 */
  @State audioPlayInBookshelf: boolean = true;

  /** 听书页全屏浮层显隐（上游 Activity 级 morph 浮层的本地近似）。 */
  @State showReadAloudPlayer: boolean = false;
  /**
   * 形变宿主的展开目标。
   *
   * 与 `showReadAloudPlayer` 分开：后者是「是否挂载」，本项是「是否展开」。关闭时先把本项置
   * false 让宿主跑完收起动画（缩回胶囊），动画结束由 `onCollapsed` 再撤挂载；
   * 跳转到别的页面这类场景直接置 `showReadAloudPlayer = false` 瞬切，不等动画。
   */
  @State readAloudPlayerOpen: boolean = false;
  /**
   * 播放页是否有弹层（音色/语速/定时）正在展开。
   *
   * 上游 `ReadAloudPlayerMorphHost.kt:205-206` 的 `backEnabled =
   * !configVisible && activeNumberConfig == null && playerState.activeSheet == null`：
   * 有面板打开时宿主不接管返回键，交给面板自己关。本地播放页把这三个弹层状态
   * 上报到这里，返回键据此决定先关弹层还是收起播放页。
   */
  @State readAloudPlayerSheetOpen: boolean = false;
  /** 听书页背景档（上游 readAloudPlayerBgMode，0..3，随设置持久化）。 */
  @State playerBgMode: number = 1;
  @State aloudVoiceName: string = '聆小珊';
  private currentVoicePerson: number = 13;
  /** 批5：定时到点定时器；章节档的已读章节计数。 */
  private readAloudTimerId: number = -1;
  /**
   * 朗读定时的**逐分钟**倒计时句柄（上游 `BaseReadAloudService.kt:1236-1275 doDs()`）。
   *
   * 上游不是「一次性 setTimeout 到点」：它每 60 秒醒一次，**暂停时不递减**，
   * 每次变化都 `postEvent(EventBus.READ_ALOUD_DS, timeMinute)` 让界面上的剩余分钟跟着走。
   * 本地照同一形态，`readAloudTimerId` 保留给「章节档」等其它一次性计时。
   */
  private aloudDsTimerId: number = -1;
  /** 当前剩余分钟（对齐上游 `BaseReadAloudService.timeMinute`，读给 `READ_ALOUD_DS` 用）。 */
  private aloudDsMinutes: number = 0;
  private aloudChaptersRead: number = 0;
  /** 每句在整章正文里的起始字符位置（听书页底栏进度条按字符位置呈现，对齐上游 chapterPosition）。 */
  @State aloudUnitStarts: number[] = [];
  /** 整章正文字符总数（对齐上游 state.chapterLength）。 */
  @State aloudChapterLength: number = 0;
  /** 定时到点后已装臂「读完本章再停」（对齐上游 finishChapterAtIndex）。 */
  private aloudFinishChapterArmed: boolean = false;
  private readerSettingsLoaded: boolean = false;
  private readerSettingsRevision: number = 0;
  private readerSessionLastSaveTime: number = 0;
  private readerLifecycleEventsRegistered: boolean = false;
  private readerSessionPaused: boolean = false;
  private eyeProtectionTimerId: number = -1;
  /** 阅读静置定时备份的定时器句柄，-1 表示没在计时（对齐上游 `ReadBookViewModel.backupJob`）。 */
  private readerBackupTimerId: number = -1;
  /** 网络可用性回调只注册一次。 */
  private networkListenerRegistered: boolean = false;
  /**
   * `REFRESH_BOOK_INFO` / `REFRESH_BOOK_TOC` 的退订函数。
   *
   * 上游订阅方是书详情页的 ViewModel（`BookInfoViewModel.kt:193-205 collectEventBus()`），
   * 页面销毁时随 `viewModelScope` 取消。本地书详情是 `Index` 里的一层路由渲染，没有独立
   * ViewModel 生命周期，只能在宿主这里常驻订阅、按「当前是否停在书详情」决定要不要处理。
   */
  private refreshBookInfoUnsubscribe: EventUnsubscribe | undefined = undefined;
  private refreshBookTocUnsubscribe: EventUnsubscribe | undefined = undefined;
  private refreshBookContentUnsubscribe: EventUnsubscribe | undefined = undefined;
  /** 上游 `BookshelfViewModel.kt:756-760` 的 `UP_ALL_BOOK_TOC` 订阅。 */
  private upAllBookTocUnsubscribe: EventUnsubscribe | undefined = undefined;
  /** 上游 `ReadBookViewModel.kt:1867-1870` 的 `UP_SEEK_BAR` 订阅。 */
  private upSeekBarUnsubscribe: EventUnsubscribe | undefined = undefined;
  /** 上游 `ReadAloudPlayerCoordinator.kt:481-486` 的 `UPDATE_READ_ACTION_BAR` 订阅。 */
  private updateReadActionBarUnsubscribe: EventUnsubscribe | undefined = undefined;
  /** 上游 `BaseComposeActivity.kt:197-201` 的 `NOTIFY_MAIN` 订阅（收到就重设系统栏）。 */
  private notifyMainUnsubscribe: EventUnsubscribe | undefined = undefined;

  aboutToAppear(): void {
    // 书源脚本的两种交互请求（跳转确认 / 图片验证码）在这里接上：引擎侧
    // `SourceEngineHost.userInteraction()` 没有界面上下文，只能由本页这个有 UI 的宿主承接。
    // 上游对应 `JsExtensions.openUrl` / `getVerificationCode` 在 IO 线程拉起 DialogFragment。
    SourceInteractionHost.install();
    SourceInteractionHost.setListener((request: SourceOpenUrlRequest | SourceVerificationRequest): void => {
      if (request instanceof SourceOpenUrlRequest) {
        this.pendingSourceOpenUrl = request;
      } else if (request instanceof SourceVerificationRequest) {
        this.pendingSourceVerification = request;
      }
    });
    // `EntryAbility.onCreate` 的 `preloadInitialThemeColors` 已经把真值灌进 AppStorage，
    // 这里只要确认它到了就直接置位，不必再等 `applyThemeMode` 那条异步链。
    // 不这么做的话，「系统浅色 + 应用深色」下根背景会退回
    // `$r('app.color.start_window_background')` 的 base 浅色值，等于把白闪放回来。
    if (AppStorage.get<string>('themeColorSurfacePrimary') !== undefined) {
      this.themeColorsReady = true;
    }
    const context = this.getUIContext().getHostContext();
    // :86「仅 WiFi 加载封面」的探测起点：一次注册网络状态监听，之后 BookCover 同步读缓存值。
    // 放在这里而不是每个封面组件里，是因为 createNetConnection + register 只能注册一次。
    NetworkProbe.ensureStarted();
    // 网络从「不可用」变「可用」时补一次进度同步，对应上游 `ReadBookViewModel.kt:1692-1702
    // onNetworkChanged()`：`syncBookProgressPlus` 为真且当前在读一本书时才拉远端比对。
    if (!this.networkListenerRegistered) {
      this.networkListenerRegistered = true;
      NetworkProbe.onAvailable(() => {
        this.syncProgressOnNetworkAvailable();
      });
    }
    if (context !== undefined) {
      if (!this.readerLifecycleEventsRegistered) {
        EventBus.observe(APP_PAUSE_READ_SESSION, () => this.stopReaderSession());
        // 上游在 MainActivity.onDestroy 与阅读页 onPause 都调 Backup.autoBack，
        // 本地统一挂在「退到后台」这一个点上，等价覆盖这两处。
        EventBus.observe(APP_AUTO_BACKUP, () => {
          this.autoBackupIfDue();
        });
        EventBus.observe(APP_RESUME_READ_SESSION, () => {
          if (this.route === AppRoute.READER || this.route === AppRoute.CATALOG ||
            this.route === AppRoute.CATALOG_FULLSCREEN || this.route === AppRoute.READ_ALOUD_SETTINGS ||
            (this.route === AppRoute.READER_SETTINGS && this.settingsReturnRoute === AppRoute.READER)) {
            this.startReaderSession();
          }
        });
        this.readerLifecycleEventsRegistered = true;
      }
      if (this.refreshBookInfoUnsubscribe === undefined) {
        // 上游 `BookInfoViewModel.kt:193-205 collectEventBus()`：登录脚本调
        // `java.refreshBookInfo()` 时重载书信息、调 `java.refreshBookToc()` 时重载目录。
        // 本地书详情不是独立 ViewModel，订阅挂在宿主；处理时按「当前停在书详情」过滤，
        // 与上游 `currentBook?.let { ... }` 的语义一致——不在详情页就没有 currentBook。
        this.refreshBookInfoUnsubscribe = EventBus.observe(REFRESH_BOOK_INFO, () => {
          this.onRefreshBookInfoRequested();
        });
        this.refreshBookTocUnsubscribe = EventBus.observe(REFRESH_BOOK_TOC, () => {
          this.onRefreshBookTocRequested();
        });
        // 上游 `ReadBookViewModel.kt:1871-1875`：`java.refreshContent()` 时
        // `_effects.tryEmit(ReadBookEffect.RefreshBookContent)`，消费在
        // `ReadBookController.kt:2489` 的 `ReadBook.clearTextChapter(); viewModel.refreshContentDur(book)`。
        // 本地正文状态在宿主 Index 里（`readerContent`），所以订阅也挂这里。
        this.refreshBookContentUnsubscribe = EventBus.observe(REFRESH_BOOK_CONTENT, () => {
          this.onRefreshBookContentRequested();
        });
        // 上游 `BookshelfViewModel.kt:756-760`：`FlowEventBus.with<Unit>(UP_ALL_BOOK_TOC)` → `upAllBookToc()`。
        // 发送侧是 `MainActivity.kt:411-417`（启动时按偏好发一次），本地在 `maybeAutoRefreshOnlineToc`。
        this.upAllBookTocUnsubscribe = EventBus.observe(UP_ALL_BOOK_TOC, () => {
          this.onUpAllBookTocRequested();
        });
        // 上游 `ReadBookViewModel.kt:1867-1870`：`UP_SEEK_BAR` → `refreshFromReadBook()` +
        // `ReadBookEffect.UpSeekBar`，来源是 `ApplyReadSettingUseCase.kt:34` 的
        // `ReadConfigIntent.ProgressBarBehaviorChanged`。本地进度条档位在阅读设置页改，
        // 宿主把它落到 `readerProgressBehavior` 后发事件，`ReaderPage` 收下重算滑块刻度。
        this.upSeekBarUnsubscribe = EventBus.observe(UP_SEEK_BAR, () => {
          this.onUpSeekBarRequested();
        });
        // 上游 `ReadAloudPlayerCoordinator.kt:481-486` 的 `EVENT_KEYS` 里有 `UPDATE_READ_ACTION_BAR`，
        // 来源是 14 处阅读菜单项变更（`ReadConfigUpdateDelegate` / `ReadStyleDelegate` /
        // `ApplyReadSettingUseCase.kt:25` / `ReadBook.kt:725`），值恒为 `true`。
        // 上游听书播放页靠它重建快照；本地听书页的属性由宿主直接下发，这里补一个
        // 转发给 `ReaderPage` 的通道，保证「改完菜单项立刻生效」与上游同路径。
        this.updateReadActionBarUnsubscribe = EventBus.observe(UPDATE_READ_ACTION_BAR, () => {
          this.onUpdateReadActionBarRequested();
        });
        // 上游 `BaseComposeActivity.kt:197-201 observeLiveBus()`：`observeEvent<Boolean>(NOTIFY_MAIN)`
        // → `setupSystemBar()`。发送方是 `ThemeConfigRouteScreen.kt:93`（主题页的
        // `ThemeConfigEffect.NotifyMain`，来自 `SetShowStatusBar` 与 `resetDefaults`）。
        // 本地系统栏重设逻辑就是 `applyThemeStatusBar`，收到事件后按当前状态再应用一次。
        this.notifyMainUnsubscribe = EventBus.observe(NOTIFY_MAIN, () => {
          const hostContext = this.getUIContext().getHostContext();
          if (hostContext !== undefined) {
            this.applyThemeStatusBar(hostContext);
          }
        });
      }
      this.restoreStartupState(context);
    }
    this.publishAppTopInset();
    this.publishAppBottomInset();
    this.publishAppSideInsets();
    this.syncSystemBarContentColor();
    this.eyeProtectionTimerId = setInterval(() => {
      this.eyeProtectionMinute = Math.floor(Date.now() / 60000);
    }, 60000);
  }


  /**
   * 按当前页面选系统栏图标深浅。
   *
   * 绝大多数页面顶上就是页面底色，跟随主题即可；详情页顶部永远是封面的暗色渐变，
   * 浅色主题下按主题出黑字会糊在深底上（实测 (66,58,55) 的底上压黑字），所以那里恒用白字。
   * 阅读页自己管状态栏，这里完全不碰，避免和 ReaderPage 抢。
   */
  private syncSystemBarContentColor(): void {
    if (this.route === AppRoute.READER) {
      return;
    }
    this.applySystemBarContentColor(this.route === AppRoute.BOOK_INFO ? true : this.readerNightMode);
  }

  /**
   * 按深浅色重设系统栏前景色。
   *
   * 全屏布局（`setWindowLayoutFullScreen(true)`）下两条栏的底色恒透明、透出页面内容，
   * 这里只负责图标与文字的深浅：深色主题白字，浅色主题黑字。
   * 与 `EntryAbility.applySystemBar` 同一口径，区别是那一个只在启动/系统换肤时跑，
   * 应用内切换主题必须在这里补一次，否则系统会留着切换前的颜色。
   */
  private applySystemBarContentColor(isDark: boolean): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    window.getLastWindow(context).then((win: window.Window) => {
      win.setWindowSystemBarProperties({
        statusBarColor: '#00000000',
        statusBarContentColor: isDark ? '#E5FFFFFF' : '#E5000000',
        navigationBarColor: '#00000000',
        navigationBarContentColor: isDark ? '#E5FFFFFF' : '#E5000000'
      }).catch(() => {});
    }).catch(() => {});
  }

  /**
   * 读状态栏高度并广播成 vp。
   *
   * 打开 `setWindowLayoutFullScreen(true)` 之后页面会画到状态栏底下，顶栏必须自己让出这一段。
   * 结构与 `pages/ReaderPage.ets` 的 applyReaderDisplayCutout 一致：
   * getLastWindow → getWindowAvoidArea → px2vp，并且先判 `visible`，不可见时置 0。
   * 读不到就保持 0 —— 顶栏贴顶比顶栏被状态栏压字安全。
   */
  private publishAppTopInset(): void {
    window.getLastWindow(this.getUIContext().getHostContext()).then((w: window.Window) => {
      const area: window.AvoidArea = w.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM);
      const topPx: number = area.visible ? area.topRect.height : 0;
      AppStorage.setOrCreate(APP_TOP_INSET, this.getUIContext().px2vp(topPx));
    }).catch(() => {
      AppStorage.setOrCreate(APP_TOP_INSET, 0);
    });
  }

  /**
   * 读左右两侧的系统栏 / 显示缺口宽度并广播成 vp。
   *
   * 上游标题栏整块套 `windowInsetsPadding(WindowInsets.safeDrawing.only(Top + Horizontal))`
   * （`ReadBookMenuBarTitle.kt:167-171`），横屏时左右两侧的系统栏与刘海都要让开；
   * 本地原先只把状态栏高度叠进标题行的 top，横向两侧完全没有参与，横屏下标题会被侧边栏压住。
   *
   * 两个来源取大值：`TYPE_SYSTEM` 的 leftRect/rightRect 是侧边系统栏，
   * `TYPE_CUTOUT` 的是刘海/挖孔。竖屏时两者都为 0，不影响既有布局。
   */
  private publishAppSideInsets(): void {
    window.getLastWindow(this.getUIContext().getHostContext()).then((w: window.Window) => {
      const systemArea: window.AvoidArea = w.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM);
      let cutoutArea: window.AvoidArea | undefined = undefined;
      try {
        cutoutArea = w.getWindowAvoidArea(window.AvoidAreaType.TYPE_CUTOUT);
      } catch (_) {
        cutoutArea = undefined;
      }
      const cutoutVisible: boolean = cutoutArea !== undefined && cutoutArea.visible === true;
      const leftPx: number = Math.max(
        systemArea.visible ? systemArea.leftRect.width : 0,
        cutoutVisible ? cutoutArea!.leftRect.width : 0
      );
      const rightPx: number = Math.max(
        systemArea.visible ? systemArea.rightRect.width : 0,
        cutoutVisible ? cutoutArea!.rightRect.width : 0
      );
      AppStorage.setOrCreate(APP_LEFT_INSET, this.getUIContext().px2vp(leftPx));
      AppStorage.setOrCreate(APP_RIGHT_INSET, this.getUIContext().px2vp(rightPx));
    }).catch(() => {
      AppStorage.setOrCreate(APP_LEFT_INSET, 0);
      AppStorage.setOrCreate(APP_RIGHT_INSET, 0);
    });
  }

  /**
   * 读底部系统栏高度并写进 @State，供底栏内容让位。
   *
   * `TYPE_SYSTEM` 的 `bottomRect.height` 在手势导航下是手势条高度、在虚拟三键下是三键栏高度，
   * 两种都要能吃。上游口径分两层（`MainScreen.kt:519` 非悬浮档由 `contentWindowInsets` 让开、
   * `FloatingNavigationContainer.kt:27` 悬浮档自己再 `windowInsetsPadding`），本地只有
   * `expandSafeArea([SYSTEM],[BOTTOM])` 那一层——它只允许底色铺进安全区，不给内容加内缩，
   * 所以这里读出来的值必须显式加到内容的内边距上。
   */
  private publishAppBottomInset(): void {
    window.getLastWindow(this.getUIContext().getHostContext()).then((w: window.Window) => {
      // 两个来源取大值：`TYPE_SYSTEM` 覆盖状态栏 + 导航栏（手势模式下是手势条、三键模式下是三键栏），
      // `TYPE_NAVIGATION_INDICATOR` 只报手势条。实测本机模拟器上 `TYPE_SYSTEM` 的 bottomRect 为 0，
      // 只读它会让底栏内容完全不让位，所以两个都读。
      const systemBottom: number = w.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM).bottomRect.height;
      let indicatorBottom: number = 0;
      try {
        const indicator = w.getWindowAvoidArea(window.AvoidAreaType.TYPE_NAVIGATION_INDICATOR);
        indicatorBottom = indicator.visible ? indicator.bottomRect.height : 0;
      } catch (_) {
        indicatorBottom = 0;
      }
      const bottomPx: number = Math.max(systemBottom, indicatorBottom);
      this.appBottomInset = this.getUIContext().px2vp(bottomPx);
      AppStorage.setOrCreate(APP_BOTTOM_INSET, this.appBottomInset);
    }).catch(() => {
      this.appBottomInset = 0;
      AppStorage.setOrCreate(APP_BOTTOM_INSET, 0);
    });
  }

  /**
   * 启动时的一批本地状态恢复。
   *
   * 只有 `restoreReaderSettings` 需要等待：它写的是阅读排版（字号、行距、页边距等），
   * 不等它落盘就开书，会先按默认排版排一次再跳变成用户设置。
   * 其余 restore 各自独立、写的是互不重叠的 @State 字段，不串行等待，
   * 保持原本的并发启动速度（逐个 await 会明显拖慢首帧）。
   */
  private async restoreStartupState(context: Context): Promise<void> {
    this.restoreOnboarding(context);
    // 语言：上游 AppLocaleRepository 在依赖注入时就把已持久化的语言对齐给平台
    // （AppLocaleRepository.kt:36-44），本地在这一步重放，让系统按偏好语言加载资源。
    appContainer().appLocale.applyPersisted(context);
    this.restoreReadTimeRecords(context);
    this.restoreHomeDashboardSettings(context);
    // :368（批6，r360）：书架标题要等首屏数据到位后才逐字淡入，所以这里据实驱动加载态。
    // 仍然不 await——上游也是并发启动，await 会明显拖慢首帧。
    this.bookshelfLoading = true;
    this.restoreImportedBooks(context).finally(() => {
      this.bookshelfLoading = false;
    });
    this.restoreBookshelfLayout(context);
    this.restoreReaderBookmarks(context);
    this.restoreReaderMarkings(context);
    this.restoreBookmarkListSettings(context);
    await this.restoreReaderSettings(context);
    // 多角色标记符号（上游 CastSyntaxStore.current 的首次装载点）：阅读器测量期
    // CastMarkers 读 CastSyntaxHolder.current，不预先装载就会一直用默认 << >> （ ）。
    // 不 await——它只影响标记解析，晚一帧到也不影响首屏。
    CastSyntaxStore.current(context);
    this.restoreReaderMoreActions(context);
    this.restoreReplaceRules(context);
    this.restoreTxtTocRules(context);
    this.restoreDictRules(context);
    // 批8 C 组（:922）：首次打开且 keyboardAssists 表为空时灌 32 条默认快捷符号。
    // 不 await——它内部自己开事务，与首帧书架渲染无关；对齐上游 AppDatabase 建库回调灌库。
    appContainer().keyboardAssist.ensureDefaults(context);
    this.restoreBookContentProcesses(context);
    this.restoreBackupIgnoreLists(context);
    this.restoreWebDavSettings(context);
    this.restorePrivateAccess(context);
    this.restoreBookInfoSettings(context);
    this.restoreHighlightTagRules(context);
    this.restoreCacheSettings(context);
    // 不 await：远端探测要走网络，不能拖住首帧（上游 MainActivity.kt:1092-1116 也是启动时查一次）。
    this.checkNewWebDavBackup(context);
    // 启动时把远端进度批量对齐到本地，对应上游 App.kt:247-251 的 AppWebDav.downloadAllBookProgress()。
    // 同样不 await：网络操作不能挡住首帧。
    this.alignAllBookProgress(context);
    // 启动清理无用背景图与中断留下的临时产物，对应上游 App.kt:232-234 的
    // Backup.clearCache() / clearUnusedBackgrounds() / ThemeConfigStore.clearBg()。
    // 放在最后：它要读 this.readerBgStr / themeBackgroundImage 等已恢复的引用集合，
    // 早了会拿空集合当引用集合，把仍在用的图删掉。
    this.cleanupStartupArtifacts(context);
  }

  /**
   * 启动时把 WebDAV 上的阅读进度批量对齐到本地，对应上游 `App.kt:247-251`：
   * `if (backupGateway.currentSettings.syncBookProgress) { AppWebDav.upConfig(); AppWebDav.downloadAllBookProgress() }`。
   *
   * 与上游「逐本直接改库」的差别只在落库方式：本地书目是内存态，改完统一 saveImportedBooks 落库并刷 @State。
   * 全程失败只记日志 —— 进度对齐失败不该影响启动。
   */
  private async alignAllBookProgress(context: Context): Promise<void> {
    if (!this.webDavSettings.syncBookProgress || !isWebDavConfigured(this.webDavSettings)) { return; }
    const books = this.books.filter((book: Book) => appContainer().book.isPersistableBook(book));
    if (books.length === 0) { return; }
    let updated: Book[] = [];
    try {
      updated = await WebDavSync.downloadAllBookProgress(context, books);
    } catch (error) {
      console.error(`[Index] 对齐远端阅读进度失败: ${error}`);
      return;
    }
    if (updated.length === 0) { return; }
    const changed: Map<string, Book> = new Map<string, Book>();
    updated.forEach((book: Book) => { changed.set(book.id, book); });
    const nextBooks: Book[] = this.books.map((book: Book) => changed.get(book.id) ?? book);
    try {
      await appContainer().book.saveImportedBooks(context, nextBooks);
    } catch (error) {
      console.error(`[Index] 保存对齐后的阅读进度失败: ${error}`);
      return;
    }
    this.books = nextBooks;
    const selected = this.selectedBook;
    if (selected !== undefined) {
      const aligned = changed.get(selected.id);
      if (aligned !== undefined) { this.selectedBook = aligned; }
    }
  }

  aboutToDisappear(): void {
    // 页面销毁时摘掉交互监听，避免引擎回调打到已失效的 this。
    SourceInteractionHost.setListener(null);
    // 书源脚本的三个刷新事件订阅也要摘（上游随 `viewModelScope` 一起取消）。
    if (this.refreshBookInfoUnsubscribe !== undefined) {
      this.refreshBookInfoUnsubscribe();
      this.refreshBookInfoUnsubscribe = undefined;
    }
    if (this.refreshBookTocUnsubscribe !== undefined) {
      this.refreshBookTocUnsubscribe();
      this.refreshBookTocUnsubscribe = undefined;
    }
    if (this.refreshBookContentUnsubscribe !== undefined) {
      this.refreshBookContentUnsubscribe();
      this.refreshBookContentUnsubscribe = undefined;
    }
    if (this.upAllBookTocUnsubscribe !== undefined) {
      this.upAllBookTocUnsubscribe();
      this.upAllBookTocUnsubscribe = undefined;
    }
    if (this.upSeekBarUnsubscribe !== undefined) {
      this.upSeekBarUnsubscribe();
      this.upSeekBarUnsubscribe = undefined;
    }
    if (this.updateReadActionBarUnsubscribe !== undefined) {
      this.updateReadActionBarUnsubscribe();
      this.updateReadActionBarUnsubscribe = undefined;
    }
    if (this.notifyMainUnsubscribe !== undefined) {
      this.notifyMainUnsubscribe();
      this.notifyMainUnsubscribe = undefined;
    }
    // 批4 子步五：页面销毁时取消在跑的 TXT 切章扫描。
    // 上游没有这一步，因为切章跑在 `BaseViewModel.execute {}`（`Dispatchers.IO`）里，
    // 随 `viewModelScope` 自动取消；本地 taskpool 任务不挂在任何 scope 上，
    // 不显式取消就会在用户「进目录更新→立刻返回」之后继续占满线程池。
    TxtChapterScanner.cancelActive();
    if (this.eyeProtectionTimerId >= 0) {
      clearInterval(this.eyeProtectionTimerId);
      this.eyeProtectionTimerId = -1;
    }
    // 静置定时器也要清，页面销毁后它到点会去访问已失效的 this。
    this.clearReaderBackupTimer();
    // 批9c①：应用退出兜底清理（上游 onDestroy 等价点），覆盖未走 IDLE 就退出的情况。
    this.applyHttpCacheRetention(false);
    // 配乐轨是独立播放器，不受朗读 stop 影响：页面销毁必须自己收掉，否则留下停不下来的音乐
    // （上游 `BaseReadAloudService.kt:368 onDestroy() → readAloudBgm.release()`）。
    this.releaseReadAloudBgm();
  }

  private async restoreBookshelfLayout(context: Context): Promise<void> {
    this.bookshelfLayout = await appContainer().bookshelfLayout.load(context);
    // 封面文字设置与书架布局一起恢复：书架首帧就要按它决定画书名还是首字
    this.coverSettings = await appContainer().coverSettings.load(context);
    // 封面规则单独一份 preferences，进设置页前先灌进缓存（aboutToAppear 从 get() 读）
    await appContainer().coverRule.load(context);
    // 相册索引与选择态也先灌缓存：设置页 A4 摘要与选择 sheet 首帧读 getAlbums()/getSelection()
    await appContainer().coverAlbum.load(context);
    await appContainer().coverAlbum.loadSelection(context);
  }

  private async restoreReadTimeRecords(context: Context): Promise<void> {
    // 老格式记录（legado_read_time_records）的搬迁已挪到 RdbMigration 第三批，
    // 必须在 RdbCleanup 删老键之前完成，所以这里只读权威会话层。
    await appContainer().readRecord.loadEnabled(context);
    await this.reloadReadRecordData(context);
  }

  private async reloadReadRecordData(context: Context): Promise<void> {
    const sessions = await appContainer().readRecord.loadSessions(context);
    this.readTimeRecords = appContainer().readRecord.toTimelineRecords(sessions);
    this.readRecordDetails = await appContainer().readRecord.loadDetails(context);
    this.readRecordSummaries = await appContainer().readRecord.loadSummaries(context);
    // 首页今日目标分钟数与阅读记录同口径（明细表按本地日期聚合），任何 reload 都同步刷新。
    this.homeTodayReadMinutes = Math.floor(await appContainer().readRecord.todayReadMillis(context) / 60000);
  }

  /** 详情页面板数据：调批 0 两个方法取汇总与按天会话，在 Index 侧格式化好再下发。 */
  private async loadBookReadRecordPanel(book: Book): Promise<BookReadRecordPanel> {
    const empty: BookReadRecordPanel = { totalLabel: '0秒', days: [] };
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return empty; }
    const summary = await appContainer().readRecord.loadBookSummaries(context, book.title, book.author);
    const groups = await appContainer().readRecord.loadBookTimelineDays(context, book.id, book.title, book.author);
    const days: BookReadRecordDay[] = [];
    for (const group of groups) {
      const rows: BookReadRecordSession[] = [];
      for (const session of group) {
        const end = new Date(session.endTime);
        const clock = `${end.getHours().toString().padStart(2, '0')}:${end.getMinutes().toString().padStart(2, '0')}`;
        const row: BookReadRecordSession = {
          timeLabel: clock,
          durationLabel: appContainer().readRecord.formatDuration(session.endTime - session.startTime),
          // 与阅读记录页同一口径：chapterIndex 是 0 基，显示要 +1；0 按「未知」留空。
          chapterLabel: session.chapterIndex > 0 ? `第 ${session.chapterIndex + 1} 章` : ''
        };
        rows.push(row);
      }
      const dateLabel = group.length > 0
        ? appContainer().readRecord.formatFriendlyDate(appContainer().readRecord.toDateKey(group[0].startTime)) : '';
      const day: BookReadRecordDay = { dateLabel: dateLabel, sessions: rows };
      days.push(day);
    }
    const panel: BookReadRecordPanel = {
      totalLabel: appContainer().readRecord.formatDuration(summary.readTime), days: days
    };
    return panel;
  }

  /** 切某本书的禁用标记：写库后同步刷新 books 与 selectedBook，让 @Prop book 更新动作卡文案。 */
  private async toggleBookDisableReadRecord(book: Book, disabled: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地书架，阅读记录开关未保存');
      return;
    }
    const bookUrl = book.contentPath ?? book.androidOriginalPath ?? '';
    try {
      await appContainer().book.setDisableReadRecord(context, bookUrl, disabled);
      const updatedBook: Book = appContainer().book.copyBook(book);
      updatedBook.disableReadRecord = disabled;
      this.selectedBook = updatedBook;
      this.books = this.books.map((item: Book) => item.id === updatedBook.id ? updatedBook : item);
    } catch (_) {
      this.showUnavailableAction('阅读记录开关保存失败');
    }
  }

  /**
   * 书籍变量落库后同步内存：`selectedBook.variable` 换成新 JSON，并刷新 `books` 里同一本。
   *
   * 对齐上游 `BookInfoViewModel.kt:751-760 setVariable`：`putCustomVariable` 之后
   * `saveBook(it)` 会把 `currentBook` 换成新对象，详情页 `@Prop book` 因此立刻带上新值。
   * 少了这一步，同一次会话里重开变量面板读到的仍是旧值（冷启动才恢复）。
   */
  private syncSelectedBookVariable(variable: string): void {
    const updatedBook: Book = appContainer().book.copyBook(this.selectedBook);
    updatedBook.variable = variable;
    this.selectedBook = updatedBook;
    this.books = this.books.map((item: Book) => item.id === updatedBook.id ? updatedBook : item);
  }

  private getTotalReadTimeMs(): number {
    return this.readTimeRecords.reduce((total: number, record: ReadTimeRecord) => total + record.durationMs, 0);
  }

  private async startReaderSession(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined || this.selectedBook.id.length === 0) { return; }
    await appContainer().readRecord.start(context, this.selectedBook, this.selectedBook.chapterIndex ?? 0);
    this.readerSessionPaused = false;
    this.readerSessionLastSaveTime = Date.now();
    this.scheduleReaderBackup();
  }

  /**
   * 重排「阅读静置 5 分钟后上传进度并尝试自动备份」的定时器。
   *
   * 对应上游 `ReadBookViewModel.kt:1707-1717 startBackupJob()`：
   * 每次翻页/翻章都 `backupJob?.cancel()` 再重新 `delay(5 * 60 * 1000)`，
   * 到点 `uploadBookProgress(book)` 再 `emit(ReadBookEffect.BackupNow)`（收到后走 `Backup.autoBack`）。
   * 所以它的语义是「最后一次翻页之后静置满 5 分钟」，不是「累计阅读满 5 分钟」，
   * 这里同样用「清掉旧定时器再起新的」来对齐。
   */
  private scheduleReaderBackup(): void {
    this.clearReaderBackupTimer();
    this.readerBackupTimerId = setTimeout(() => {
      this.readerBackupTimerId = -1;
      this.runReaderBackupTick().catch((error: Error) => {
        console.error(`[Index] 阅读定时备份失败: ${error.message}`);
      });
    }, READER_BACKUP_INTERVAL_MS);
  }

  private clearReaderBackupTimer(): void {
    if (this.readerBackupTimerId >= 0) {
      clearTimeout(this.readerBackupTimerId);
      this.readerBackupTimerId = -1;
    }
  }

  /** 定时器到点的动作：先强制上传进度，再走一次带锁的每日备份判断。 */
  private async runReaderBackupTick(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    // 上游这里用的是 `uploadBookProgress(book)`（直接上传），不走 `syncProgress` 的比对分支。
    await this.pushBookProgress(this.selectedBook, context, true);
    this.autoBackupIfDue();
  }

  /**
   * 网络恢复可用时补一次进度同步，对应上游 `ReadBookViewModel.kt:1692-1702 onNetworkChanged()`：
   * 只有 `syncBookProgressPlus` 为真、当前确实在读一本书时才做，且走的是带比对的
   * `syncProgress(newProgressAction = { sureNewProgress(it) })` 那一支。
   */
  private syncProgressOnNetworkAvailable(): void {
    if (!this.webDavSettings.syncBookProgressPlus) { return; }
    if (this.route !== AppRoute.READER && this.route !== AppRoute.CATALOG &&
      this.route !== AppRoute.CATALOG_FULLSCREEN) { return; }
    if (this.readerSessionPaused || this.selectedBook.id.length === 0) { return; }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    this.pushBookProgress(this.selectedBook, context).then((remote: BookProgress | undefined) => {
      if (remote !== undefined) {
        this.promptNewerRemoteProgress(this.selectedBook, remote);
      }
    }).catch((error: Error) => {
      console.error(`[Index] 网络恢复后同步进度失败: ${error.message}`);
    });
  }

  private async pulseReaderSession(): Promise<void> {
    if (this.readerSessionPaused) { return; }
    // 每次翻页/翻章都把静置定时器重排一遍（上游 `startBackupJob()` 是 cancel 后重起，
    // 五个调用点全在翻页与 `commitManualReaderPage` 路径上，本地统一收在这个心跳里）。
    this.scheduleReaderBackup();
    const chapterIndex = this.selectedBook.chapterIndex ?? 0;
    appContainer().readRecord.touch(chapterIndex);
    const context = this.getUIContext().getHostContext();
    if (context === undefined ||
      Date.now() - this.readerSessionLastSaveTime < appContainer().readRecord.autoSaveIntervalMs) { return; }
    // 自动保存后立即开始下一段会话，避免计时空窗。
    await appContainer().readRecord.commit(context);
    await appContainer().readRecord.start(context, this.selectedBook, chapterIndex);
    this.readerSessionLastSaveTime = Date.now();
    await this.reloadReadRecordData(context);
  }

  private async stopReaderSession(): Promise<void> {
    this.readerSessionPaused = true;
    // 离开阅读页就停掉静置定时器，否则它会在书架/设置页上到点触发一次上传。
    this.clearReaderBackupTimer();
    appContainer().readRecord.touch(this.selectedBook.chapterIndex ?? 0);
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    await appContainer().readRecord.commit(context);
    await this.reloadReadRecordData(context);
    const remote = await this.pushBookProgress(this.selectedBook, context);
    // 远端更靠后时提示是否跳转（上游 `syncProgress` 的 `newProgressAction`）。
    if (remote !== undefined) {
      this.promptNewerRemoteProgress(this.selectedBook, remote);
    }
    // 上游 `ReadBookController.kt:1855 onPause()` 在离开阅读页时调 `Backup.autoBack(activity)`。
    // 这里走同一条带锁入口，是否真要备份由它按「距上次超过 1 天」自行判断。
    this.autoBackupIfDue();
  }

  /**
   * 提示「远端进度更靠后」，对应上游 `syncProgress(newProgressAction = { sureNewProgress(it) })`
   * 与 `ReadBookLoadDelegate.syncBookProgress` 里 `alertSync` 那一路：
   * 用户确认才把本地进度改成远端的，取消就保留本地。
   */
  private promptNewerRemoteProgress(book: Book, remote: BookProgress): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const chapterNumber = remote.durChapterIndex + 1;
    this.getUIContext().showAlertDialog({
      title: '发现更新的阅读进度',
      message: `WebDAV 上这本书读到第 ${chapterNumber} 章，比本地更靠后。要跳过去吗？`,
      autoCancel: true,
      primaryButton: {
        value: '取消',
        action: () => {}
      },
      secondaryButton: {
        value: '跳转',
        action: () => {
          this.applyRemoteProgress(context, book, remote).catch((error: Error) => {
            console.error(`[Index] 采用远端进度失败: ${error.message}`);
          });
        }
      }
    });
  }

  /** 把远端进度写回本地书目并落库，对应上游 `ReadBook.setProgress(progress)` 那一支。 */
  private async applyRemoteProgress(context: Context, book: Book, remote: BookProgress): Promise<void> {
    const next: Book = appContainer().book.copyBook(book);
    next.chapterIndex = remote.durChapterIndex;
    next.chapterProgress = remote.durChapterPos;
    next.lastChapter = remote.durChapterTitle.length > 0 ? remote.durChapterTitle : next.lastChapter;
    next.syncTime = Date.now();
    const bookUrl = appContainer().book.bookUrlOf(next);
    if (bookUrl.length === 0) { return; }
    try {
      await appContainer().book.saveImportedBooks(context, [next]);
    } catch (error) {
      console.error(`[Index] 保存远端进度失败: ${error}`);
      return;
    }
    this.selectedBook = next;
    this.books = this.books.map((item: Book) => item.id === next.id ? next : item);
    this.reloadSelectedChapter().catch((error: Error) => {
      console.error(`[Index] 按远端进度重载章节失败: ${error.message}`);
    });
  }

  /**
   * 把一本书的阅读进度写到 WebDAV 的 bookProgress 目录。
   * 照上游 backupSync 的思路：只上传进度、不参与 ZIP；失败只记日志，不打断阅读。
   *
   * 对应上游 `ReadBook.kt:817-877` 两条路径的合并：
   * - `uploadProgress()` 直接上传，成功后 `onProgressUploaded()` 回写 `syncTime`；
   * - `syncProgress()` 先 `getBookProgress()` 比对：远端更靠后才走 `newProgressAction`，
   *   本地更靠后或远端没有才上传，两边一样就什么都不做。
   * 本地按 `syncBookProgressPlus` 二选一：开着走比对（返回远端进度供调用方决定是否跳转），
   * 关着只上传。返回远端进度（仅在「远端更靠后」时有值），调用方据此提示用户。
   */
  private async pushBookProgress(book: Book, context: Context, forceUpload: boolean = false): Promise<BookProgress | undefined> {
    if (!this.webDavSettings.syncBookProgress || !isWebDavConfigured(this.webDavSettings)) {
      return undefined;
    }
    if (book.title.length === 0) { return undefined; }
    const localProgress: BookProgress = createBookProgress(book.title, book.author,
      book.chapterIndex ?? 0, book.chapterProgress ?? 0, Date.now(), book.lastChapter);
    if (forceUpload || !this.webDavSettings.syncBookProgressPlus) {
      // 只上传：对齐上游 `uploadProgress()`，以及 `startBackupJob()` 到点后那次直接上传。
      try {
        await WebDavSync.uploadBookProgress(context, localProgress);
        await this.markProgressUploaded(book, context);
      } catch (error) {
        console.error(`[Index] 上传阅读进度失败: ${error}`);
      }
      return undefined;
    }
    // 先比远端：对齐上游 `syncProgress()` 的三分支。
    let remote: BookProgress | undefined = undefined;
    try {
      remote = await WebDavSync.downloadBookProgress(context, book.title, book.author);
    } catch (error) {
      console.error(`[Index] 拉取远端阅读进度失败: ${error}`);
    }
    const localIndex = book.chapterIndex ?? 0;
    const localPos = book.chapterProgress ?? 0;
    const remoteAhead = remote !== undefined &&
      (remote.durChapterIndex > localIndex ||
        (remote.durChapterIndex === localIndex && remote.durChapterPos > localPos));
    if (remoteAhead) {
      return remote;
    }
    const localAhead = remote === undefined ||
      remote.durChapterIndex < localIndex ||
      (remote.durChapterIndex === localIndex && remote.durChapterPos < localPos);
    if (!localAhead) {
      // 两边一样，什么都不做（上游 `syncSuccessAction` 分支）。
      return undefined;
    }
    try {
      await WebDavSync.uploadBookProgress(context, localProgress);
      await this.markProgressUploaded(book, context);
    } catch (error) {
      console.error(`[Index] 上传阅读进度失败: ${error}`);
    }
    return undefined;
  }

  /**
   * 进度上传成功后回写同步时刻，对应上游 `ReadBook.onProgressUploaded()`：
   * `appDb.bookDao.upSyncTime(bookUrl, syncTime)` 写库，同时更新内存里的书对象，
   * 这样紧接着的 `downloadAllBookProgress` 不会把刚上传的这份又判成「远端更新」。
   */
  private async markProgressUploaded(book: Book, context: Context): Promise<void> {
    const syncTime = Date.now();
    book.syncTime = syncTime;
    const bookUrl = appContainer().book.bookUrlOf(book);
    if (bookUrl.length === 0) { return; }
    try {
      await appContainer().book.updateBookSyncTime(context, bookUrl, syncTime);
    } catch (error) {
      console.error(`[Index] 回写进度同步时刻失败: ${error}`);
    }
  }

  private async restoreReplaceRules(context: Context): Promise<void> {
    this.replaceRules = await appContainer().replaceRule.load(context);
    this.replaceRuleSortMode = appContainer().replaceRule.getSortMode();
    this.replaceEnableDefault = appContainer().replaceRule.getDefaultEnabled();
    this.readerReplaceEnabled = appContainer().replaceRule.isBookEnabled(this.selectedBook);
    this.readerReplaceUsesDefault = appContainer().replaceRule.isBookUsingDefault(this.selectedBook);
  }


  private async restoreTxtTocRules(context: Context): Promise<void> {
    this.txtTocRules = await appContainer().txtTocRule.load(context);
  }

  /** 载入字典规则；划词「字典」查词读的也是这份仓储，配好规则后即可查出内容。 */
  private async restoreDictRules(context: Context): Promise<void> {
    this.dictRules = await appContainer().dictRule.load(context);
  }

  /**
   * 保存一条字典规则。对齐上游 `DictRuleViewModel.SaveRule` 三分支：
   * 新建 → insert；改名 → 先删旧名再写新名（主键是 name）；否则覆盖。
   */
  private async saveDictRule(rule: DictRule, isNew: boolean, originalName: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      if (isNew) {
        this.dictRules = await appContainer().dictRule.upsert(context, rule);
      } else if (originalName.length > 0 && originalName !== rule.name) {
        this.dictRules = await appContainer().dictRule.replacePrimaryKey(context, originalName, rule);
      } else {
        this.dictRules = await appContainer().dictRule.upsert(context, rule);
      }
      this.showUnavailableAction('规则已保存');
    } catch (_) {
      this.showUnavailableAction('保存字典规则失败');
    }
  }

  /** 批量删除字典规则（列表页的确认面板已在 UI 侧收敛过范围）。 */
  private async removeDictRuleBatch(names: string[]): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      this.dictRules = await appContainer().dictRule.deleteByIds(context, names);
      this.showUnavailableAction('已删除');
    } catch (_) {
      this.showUnavailableAction('删除字典规则失败');
    }
  }

  /** 启用/停用一条字典规则；`getEnabled()` 只取 enabled 的规则参与查词。 */
  private async setDictRuleEnabled(name: string, enabled: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      this.dictRules = await appContainer().dictRule.setEnabledByIds(context, [name], enabled);
    } catch (_) {
      this.showUnavailableAction('切换字典规则状态失败');
    }
  }

  /** 批量启用/停用。 */
  private async setDictRuleEnabledBatch(names: string[], enabled: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      this.dictRules = await appContainer().dictRule.setEnabledByIds(context, names, enabled);
    } catch (_) {
      this.showUnavailableAction('批量切换字典规则状态失败');
    }
  }

  /**
   * 上移/下移一条字典规则。仓储按传入顺序重排 sortNumber（上游 `moveOrder`），
   * 所以这里只交换数组里的位置再交给 moveOrder。
   */
  private async moveDictRule(name: string, direction: number): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const list = this.dictRules.slice();
    const index = list.findIndex((rule: DictRule) => rule.name === name);
    const next = index + direction;
    if (index < 0 || next < 0 || next >= list.length) {
      return;
    }
    const item = list[index];
    list[index] = list[next];
    list[next] = item;
    try {
      this.dictRules = await appContainer().dictRule.moveOrder(context, list);
    } catch (_) {
      this.showUnavailableAction('调整字典规则顺序失败');
    }
  }

  /** 移到顶部/底部。 */
  private async moveDictRuleToEdge(name: string, toTop: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const list = this.dictRules.slice();
    const index = list.findIndex((rule: DictRule) => rule.name === name);
    if (index < 0) {
      return;
    }
    const item = list[index];
    list.splice(index, 1);
    if (toTop) {
      list.unshift(item);
    } else {
      list.push(item);
    }
    try {
      this.dictRules = await appContainer().dictRule.moveOrder(context, list);
    } catch (_) {
      this.showUnavailableAction('调整字典规则顺序失败');
    }
  }

  /** 批量导入：同名覆盖、新名追加，导入后按导入顺序排在末尾。 */
  private async importDictRules(rules: DictRule[]): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined || rules.length === 0) {
      return;
    }
    try {
      let next = this.dictRules.slice();
      for (const rule of rules) {
        const index = next.findIndex((item: DictRule) => item.name === rule.name);
        if (index >= 0) {
          next[index] = rule;
        } else {
          next.push(rule);
        }
      }
      this.dictRules = await appContainer().dictRule.save(context, next);
      this.showUnavailableAction(`已导入 ${rules.length} 条字典规则`);
    } catch (_) {
      this.showUnavailableAction('导入字典规则失败');
    }
  }

  /** 导出选中的字典规则到用户选择的位置。 */
  private async exportDictRules(rules: DictRule[]): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    if (rules.length === 0) {
      this.showUnavailableAction('没有可导出的字典规则');
      return;
    }
    try {
      const saved = await appContainer().dictRule.saveExportFile(context, JSON.stringify(rules, null, 2));
      this.showUnavailableAction(saved ? '导出成功' : '已取消导出');
    } catch (_) {
      this.showUnavailableAction('导出字典规则失败');
    }
  }


  private async restoreBookContentProcesses(context: Context): Promise<void> {
    await appContainer().bookContentProcess.load(context);
  }

  private async setReaderContentProcessEnabled(id: string, enabled: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined || this.selectedBook.id.length === 0) { return; }
    try {
      await appContainer().bookContentProcess.setEnabled(context, id, enabled);
      await this.reloadSelectedChapter();
    } catch (_) {
      this.showUnavailableAction('正文处理记录启用状态保存失败');
    }
  }

  private async deleteReaderContentProcess(id: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined || this.selectedBook.id.length === 0) { return; }
    try {
      await appContainer().bookContentProcess.markDeleted(context, id);
      await this.reloadSelectedChapter();
    } catch (_) {
      this.showUnavailableAction('正文处理记录删除失败');
    }
  }
  private async setReplaceDefaultEnabled(enabled: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    try {
      await appContainer().replaceRule.setDefaultEnabled(context, enabled);
      this.replaceEnableDefault = enabled;
      this.readerReplaceEnabled = appContainer().replaceRule.isBookEnabled(this.selectedBook);
      this.readerReplaceUsesDefault = appContainer().replaceRule.isBookUsingDefault(this.selectedBook);
      if (this.route === AppRoute.READER) {
        await this.reloadSelectedChapter();
      }
    } catch (_) {
      this.showUnavailableAction('默认替换净化设置保存失败');
    }
  }

  private async setReaderReplaceEnabled(enabled: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined || this.selectedBook.id.length === 0) { return; }
    try {
      // 先改内存里的书对象，再整体 upsert 落库：
      // 按书开关存在 books.readConfig.useReplaceRule 里（与上游 Book.config 一致），
      // 而 BookRepository 只有整行 upsert，没有单列更新。
      appContainer().replaceRule.setBookEnabled(this.selectedBook, enabled);
      await appContainer().book.saveImportedBooks(context, this.books);
      this.readerReplaceEnabled = enabled;
      this.readerReplaceUsesDefault = false;
      await this.reloadSelectedChapter();
    } catch (_) {
      this.showUnavailableAction('本书替换净化设置保存失败');
    }
  }

  private async resetReaderReplaceToDefault(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined || this.selectedBook.id.length === 0) { return; }
    try {
      appContainer().replaceRule.clearBookEnabledOverride(this.selectedBook);
      await appContainer().book.saveImportedBooks(context, this.books);
      this.readerReplaceUsesDefault = true;
      // 图片类与 epub 本地书即使跟随默认也是关闭净化，取值要走同一个判定
      this.readerReplaceEnabled = appContainer().replaceRule.isBookEnabled(this.selectedBook);
      await this.reloadSelectedChapter();
    } catch (_) {
      this.showUnavailableAction('恢复默认替换净化设置失败');
    }
  }

  /**
   * 简繁转换档位改动后重读当前章节。
   * 与 reloadSelectedChapter 的差别只在路由判断：那个函数要求已经停在阅读页，
   * 而档位是在设置页里改的（route 为 READER_SETTINGS），回到阅读页时正文需要是转换后的。
   */
  private async reloadSelectedChapterForTransform(): Promise<void> {
    if (this.selectedBook.contentPath === undefined) { return; }
    try {
      this.readerContent = await appContainer().book.readChapter(this.selectedBook, this.selectedChapter);
      this.replaceRules = appContainer().replaceRule.getAll();
    } catch (_) {
      this.showUnavailableAction('重新读取本章失败');
    }
  }

  private async reloadSelectedChapter(): Promise<void> {
    if (this.selectedBook.contentPath === undefined || this.route !== AppRoute.READER) { return; }
    try {
      this.readerContent = await appContainer().book.readChapter(this.selectedBook, this.selectedChapter);
      this.replaceRules = appContainer().replaceRule.getAll();
    } catch (_) {
      this.showUnavailableAction('重新读取本章失败');
    }
  }

  private replaceRuleGroups(): string[] {
    return appContainer().replaceRule.getGroups();
  }

  /** 打开已有规则的编辑页。 */
  private openReplaceRuleEditor(id: number): void {
    const rule = this.replaceRules.find((item: ReplaceRule) => item.id === id);
    if (rule === undefined) {
      this.showUnavailableAction('规则不存在，可能已被删除');
      return;
    }
    this.editingReplaceRule = rule;
    this.replaceRuleSeed = '';
    this.profileSubpage = ProfileRoute.REPLACE_RULE_EDIT;
  }

  /** :220 划词「替换」：新建规则并预填 pattern（上游是预填草稿让用户手跑，不是立刻替换全文）。 */
  private openReplaceRuleEditorWithPattern(pattern: string): void {
    this.editingReplaceRule = undefined;
    this.replaceRuleSeed = pattern;
    // 替换编辑页只在 route=PROFILE_SUBPAGE 分支里渲染，光改 profileSubpage 页面上看不见，
    // 所以这里必须一并切路由，并把返回目标记成当前路由（阅读页），返回后回到正文而不是书架。
    this.profileDetailReturnRoute = this.route;
    this.profileSubpage = ProfileRoute.REPLACE_RULE_EDIT;
    this.route = AppRoute.PROFILE_SUBPAGE;
  }

  /**
   * 全屏目录页「添加替换规则」，对应上游 `TocScreen.kt:445-518` 构造的
   * `ReplaceEditRoute(id = -1, pattern = "", scope = 书名;书源, isScopeTitle = true)`：
   * 不预填 pattern，只预填作用域，且作用域固定只作用于标题。
   */
  private openReplaceRuleEditorForTitle(scopeName: string): void {
    this.editingReplaceRule = undefined;
    this.replaceRuleSeed = '';
    this.replaceRuleSeedScope = scopeName;
    this.replaceRuleSeedScopeTitle = true;
    this.profileDetailReturnRoute = this.route;
    this.profileSubpage = ProfileRoute.REPLACE_RULE_EDIT;
    this.route = AppRoute.PROFILE_SUBPAGE;
  }

  /**
   * 全屏目录页 FAB「全部下载」，对应上游 `TocScreen.kt:301-322` 的 `TocIntent.DownloadAll`。
   * 只入队尚未缓存的章节（`ChapterDownloadQueue.enqueue` 内部已按缓存与在队状态去重）。
   */
  private downloadAllChapters(): void {
    if (!appContainer().book.isOnlineBook(this.selectedBook)) {
      this.showUnavailableAction('本地书籍无需下载');
      return;
    }
    const chapters: BookChapter[] = appContainer().book.cachedChapters(this.selectedBook);
    if (chapters.length === 0) {
      this.showUnavailableAction('目录尚未加载，无法下载');
      return;
    }
    ChapterDownloadQueue.enqueue(this.selectedBook, chapters);
    this.showUnavailableAction(`已加入下载队列：${chapters.length} 章`);
  }

  /**
   * 下载选中的章节，对应上游 `TocViewModel.kt:948 downloadSelected()`：
   * 按章号取章节对象入队，成功提示 `start_downloading_chapters`，然后清空多选。
   */
  private downloadSelectedChapters(chapterIndexes: number[]): void {
    if (!appContainer().book.isOnlineBook(this.selectedBook)) {
      this.showUnavailableAction('本地书籍无需下载');
      return;
    }
    if (chapterIndexes.length === 0) {
      this.showUnavailableAction('请选择章节');
      return;
    }
    const all: BookChapter[] = appContainer().book.cachedChapters(this.selectedBook);
    const picked: BookChapter[] = [];
    chapterIndexes.forEach((chapterIndex: number) => {
      const row = all.find((chapter: BookChapter) => chapter.index === chapterIndex);
      if (row !== undefined) { picked.push(row); }
    });
    if (picked.length === 0) {
      this.showUnavailableAction('请选择章节');
      return;
    }
    ChapterDownloadQueue.enqueue(this.selectedBook, picked);
    this.showUnavailableAction(`已加入下载队列：${picked.length} 章`);
  }

  /**
   * 删除选中章节的角色分配，对应上游 `TocViewModel.kt:909 deleteAssignmentsForSelected()`：
   * 逐章 `CastAssignmentStore.deleteChapter`，完成后提示条数并刷新朗读角色队列。
   */
  private async deleteAssignmentsForChapters(chapterIndexes: number[]): Promise<void> {
    if (chapterIndexes.length === 0) {
      this.showUnavailableAction('请选择章节');
      return;
    }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问角色分配存储');
      return;
    }
    const bookUrl = this.selectedBook.androidOriginalPath ?? this.selectedBook.contentPath ?? this.selectedBook.id;
    try {
      for (let i = 0; i < chapterIndexes.length; i++) {
        const chapterIndex = chapterIndexes[i];
        if (chapterIndex === undefined) { continue; }
        await appContainer().chapterRoleAssignment.deleteChapter(context, bookUrl, chapterIndex);
      }
      this.showUnavailableAction(`已删除角色分配：${chapterIndexes.length} 章`);
    } catch (error) {
      this.showUnavailableAction(`删除角色分配失败：${(error as Error).message}`);
    }
  }

  /**
   * 删除所选章节的听书音频，对齐上游 `TocViewModel.deleteAudioDownloadsForSelected`：
   * 逐章 `ReadAloudAudioStore.delete(bookUrl, index)`，完成后提示共删了几章。
   */
  private async deleteAudioDownloadsForChapters(chapterIndexes: number[]): Promise<void> {
    if (chapterIndexes.length === 0) {
      this.showUnavailableAction('请选择章节');
      return;
    }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问听书音频存储');
      return;
    }
    const bookUrl = this.selectedBook.contentPath ?? '';
    if (bookUrl.length === 0) {
      this.showUnavailableAction('这本书没有听书音频');
      return;
    }
    try {
      let deleted = 0;
      for (let i = 0; i < chapterIndexes.length; i++) {
        const chapterIndex = chapterIndexes[i];
        if (chapterIndex === undefined) { continue; }
        deleted += await appContainer().readAloudAudio.delete(context, bookUrl, chapterIndex);
      }
      this.showUnavailableAction(`已删除 ${chapterIndexes.length} 章的听书音频`);
    } catch (error) {
      this.showUnavailableAction(`删除听书音频失败：${(error as Error).message}`);
    }
  }

  private async moveReplaceRule(id: number, toTop: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地规则存储');
      return;
    }
    try {
      if (toTop) {
        await appContainer().replaceRule.moveToTop(context, id);
      } else {
        await appContainer().replaceRule.moveToBottom(context, id);
      }
      this.replaceRules = appContainer().replaceRule.getAll();
      if (this.route === AppRoute.READER) {
        await this.reloadSelectedChapter();
      }
    } catch (_) {
      this.showUnavailableAction('调整规则顺序失败');
    }
  }

  private async renameReplaceRuleGroup(oldName: string, newName: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地规则存储');
      return;
    }
    try {
      await appContainer().replaceRule.renameGroup(context, oldName, newName);
      this.replaceRules = appContainer().replaceRule.getAll();
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '重命名分组失败');
    }
  }

  private async removeReplaceRuleGroup(name: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地规则存储');
      return;
    }
    try {
      await appContainer().replaceRule.removeGroup(context, name);
      this.replaceRules = appContainer().replaceRule.getAll();
    } catch (_) {
      this.showUnavailableAction('删除分组失败');
    }
  }

  private async setReplaceRuleSortMode(mode: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      await appContainer().replaceRule.setSortMode(context, mode);
      this.replaceRuleSortMode = appContainer().replaceRule.getSortMode();
    } catch (_) {
      this.showUnavailableAction('排序方式保存失败');
    }
  }

  private cacheManagementGroups(): string[] {
    const groups: string[] = [];
    this.books.forEach((book: Book) => {
      (book.groupNames ?? []).forEach((name: string) => {
        const group = name.trim();
        if (group.length > 0 && !groups.includes(group)) { groups.push(group); }
      });
    });
    return groups;
  }

  private async saveReplaceRule(rule: ReplaceRule): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地规则存储');
      return;
    }
    try {
      await appContainer().replaceRule.save(context, rule);
      this.replaceRules = appContainer().replaceRule.getAll();
      this.profileSubpage = ProfileRoute.REPLACE_RULES;
      this.showUnavailableAction('替换规则已保存');
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '替换规则保存失败');
    }
  }

  /**
   * 拖拽排序落库（上游 MoveReplaceRule 语义）：被拖项插到 anchor 的前/后一位。
   */
  private async moveReplaceRuleByAnchor(draggedId: number, anchorId: number,
    afterAnchor: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      const applied: boolean = await appContainer().replaceRule.moveByAnchor(context, draggedId, anchorId, afterAnchor);
      this.replaceRules = appContainer().replaceRule.getAll();
      if (applied && this.route === AppRoute.READER) {
        await this.reloadSelectedChapter();
      }
    } catch (_) {
      this.showUnavailableAction('替换规则排序保存失败');
    }
  }

  /**
   * 按给定的 id 顺序重排替换规则并落库。
   * 与上游 MoveReplaceRule 一致：只有序号真的变了才写库，写完刷新内存副本。
   */
  private async reorderReplaceRules(orderedIds: number[]): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      const applied: boolean = await appContainer().replaceRule.reorder(context, orderedIds);
      this.replaceRules = appContainer().replaceRule.getAll();
      if (applied && this.route === AppRoute.READER) {
        await this.reloadSelectedChapter();
      }
    } catch (_) {
      this.showUnavailableAction('替换规则排序保存失败');
    }
  }

  private async setReplaceRuleEnabled(id: number, enabled: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      await appContainer().replaceRule.setEnabled(context, id, enabled);
      this.replaceRules = appContainer().replaceRule.getAll();
      if (this.route === AppRoute.READER) {
        await this.reloadSelectedChapter();
      }
    } catch (_) {
      this.showUnavailableAction('替换规则状态保存失败');
    }
  }

  private async removeReplaceRule(id: number): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      await appContainer().replaceRule.remove(context, id);
      this.replaceRules = appContainer().replaceRule.getAll();
    } catch (_) {
      this.showUnavailableAction('替换规则删除失败');
    }
  }

  /** 批量启用/停用；只反馈真正改变的条数，避免把未变化的算作成功。 */
  private async setReplaceRuleEnabledBatch(ids: number[], enabled: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      const changed = await appContainer().replaceRule.setEnabledBatch(context, ids, enabled);
      this.replaceRules = appContainer().replaceRule.getAll();
      this.showUnavailableAction(changed === 0
        ? `所选规则已经是${enabled ? '启用' : '停用'}状态`
        : `已${enabled ? '启用' : '停用'} ${changed} 条规则`);
      if (this.route === AppRoute.READER) {
        await this.reloadSelectedChapter();
      }
    } catch (_) {
      this.showUnavailableAction('批量修改替换规则状态失败');
    }
  }

  /** 批量删除。 */
  private async removeReplaceRuleBatch(ids: number[]): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      const removed = await appContainer().replaceRule.removeBatch(context, ids);
      this.replaceRules = appContainer().replaceRule.getAll();
      this.showUnavailableAction(removed === 0 ? '所选规则已不存在' : `已删除 ${removed} 条规则`);
    } catch (_) {
      this.showUnavailableAction('批量删除替换规则失败');
    }
  }

  /** 批量置顶/置底。 */
  private async moveReplaceRuleBatch(ids: number[], toTop: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      const moved = await appContainer().replaceRule.moveBatchToEdge(context, ids, toTop);
      this.replaceRules = appContainer().replaceRule.getAll();
      this.showUnavailableAction(moved === 0 ? '所选规则已不存在' : `已${toTop ? '置顶' : '置底'} ${moved} 条规则`);
    } catch (_) {
      this.showUnavailableAction('批量调整替换规则顺序失败');
    }
  }

  /**
   * 拖拽排序：把一条规则挪到另一条的位置。
   * 失败时只提示不刷新，避免界面与存储不一致。
   */
  private async reorderReplaceRule(fromId: number, toId: number): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      const moved = await appContainer().replaceRule.moveRule(context, fromId, toId);
      if (!moved) {
        this.showUnavailableAction('规则顺序未变化');
        return;
      }
      this.replaceRules = appContainer().replaceRule.getAll();
    } catch (_) {
      this.showUnavailableAction('调整替换规则顺序失败');
    }
  }

  /**
   * 保存一条 TXT 目录规则（新建或编辑）。
   * 保存后刷新列表；已导入书籍的目录不受影响，因为切章用的正则已固定在 Book.tocRule 上。
   */
  private async saveTxtTocRule(rule: TxtTocRule): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      await appContainer().txtTocRule.save(context, rule);
      this.txtTocRules = appContainer().txtTocRule.getAll();
      this.showUnavailableAction('规则已保存');
    } catch (_) {
      this.showUnavailableAction('保存目录规则失败');
    }
  }

  /** 启用/停用一条 TXT 目录规则。 */
  private async setTxtTocRuleEnabled(id: number, enabled: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      await appContainer().txtTocRule.setEnabled(context, id, enabled);
      this.txtTocRules = appContainer().txtTocRule.getAll();
    } catch (_) {
      this.showUnavailableAction('切换目录规则状态失败');
    }
  }

  /** 删除一条 TXT 目录规则。 */
  private async removeTxtTocRule(id: number): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const exists = this.txtTocRules.some((rule: TxtTocRule) => rule.id === id);
    if (!exists) {
      this.showUnavailableAction('该规则已不存在');
      return;
    }
    try {
      await appContainer().txtTocRule.remove(context, id);
      this.txtTocRules = appContainer().txtTocRule.getAll();
      this.showUnavailableAction('规则已删除');
    } catch (_) {
      this.showUnavailableAction('删除目录规则失败');
    }
  }

  /** 批量删除 TXT 目录规则。 */
  private async removeTxtTocRuleBatch(ids: number[]): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      const removed = await appContainer().txtTocRule.removeBatch(context, ids);
      this.txtTocRules = appContainer().txtTocRule.getAll();
      this.showUnavailableAction(removed === 0 ? '所选规则已不存在' : `已删除 ${removed} 条规则`);
    } catch (_) {
      this.showUnavailableAction('批量删除目录规则失败');
    }
  }

  /** 调整一条 TXT 目录规则的顺序；direction 为 -1 上移、1 下移。 */
  private async moveTxtTocRule(id: number, direction: number): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const fromIndex = this.txtTocRules.findIndex((rule: TxtTocRule) => rule.id === id);
    if (fromIndex < 0) {
      this.showUnavailableAction('该规则已不存在');
      return;
    }
    const toIndex = fromIndex + direction;
    if (toIndex < 0 || toIndex >= this.txtTocRules.length) {
      this.showUnavailableAction('已经在最' + (direction < 0 ? '前' : '后') + '面了');
      return;
    }
    try {
      await appContainer().txtTocRule.moveRule(context, id, toIndex);
      this.txtTocRules = appContainer().txtTocRule.getAll();
    } catch (_) {
      this.showUnavailableAction('调整目录规则顺序失败');
    }
  }

  /**
   * 批量启用/停用 TXT 目录规则。
   * 与单条一致走仓储，提示里报出真正改变的条数，避免「本来就是这状态」被算成本次结果。
   */
  private async setTxtTocRuleEnabledBatch(ids: number[], enabled: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    if (ids.length === 0) {
      this.showUnavailableAction('请先选择规则');
      return;
    }
    try {
      const changed = await appContainer().txtTocRule.setEnabledBatch(context, ids, enabled);
      this.txtTocRules = appContainer().txtTocRule.getAll();
      if (changed === 0) {
        this.showUnavailableAction(`所选规则已经是${enabled ? '启用' : '停用'}状态`);
      } else {
        this.showUnavailableAction(`已${enabled ? '启用' : '停用'} ${changed} 条规则`);
      }
    } catch (_) {
      this.showUnavailableAction('批量切换目录规则状态失败');
    }
  }

  /** 把一条 TXT 目录规则移到最前或最后，对应条目菜单的置顶/置底。 */
  private async moveTxtTocRuleToEdge(id: number, toTop: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      const moved = await appContainer().txtTocRule.moveToEdge(context, id, toTop);
      if (!moved) {
        this.showUnavailableAction('该规则已不存在');
        return;
      }
      this.txtTocRules = appContainer().txtTocRule.getAll();
    } catch (_) {
      this.showUnavailableAction('调整目录规则顺序失败');
    }
  }

  /** 导入内置目录规则库，跳过已存在的同名规则。 */
  private async importBuiltinTxtTocRules(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      const builtin = appContainer().txtTocRule.loadBuiltinRules(context);
      if (builtin.length === 0) {
        this.showUnavailableAction('内置规则库为空');
        return;
      }
      const outcome = await appContainer().txtTocRule.importRules(context, builtin);
      this.txtTocRules = appContainer().txtTocRule.getAll();
      this.showUnavailableAction(outcome.added === 0 && outcome.updated === 0
        ? '内置规则已全部存在' : `已导入 ${outcome.added} 条、更新 ${outcome.updated} 条内置规则`);
    } catch (_) {
      this.showUnavailableAction('导入内置目录规则失败');
    }
  }

  /**
   * 从用户选择的文件导入 TXT 目录规则。
   * 用户取消选择时不提示，与替换规则的导入口径一致。
   */
  private async importTxtTocRules(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    let content: string;
    try {
      content = await appContainer().txtTocRule.pickImportFile(context);
    } catch (_) {
      this.showUnavailableAction('读取规则文件失败');
      return;
    }
    if (content.length === 0) {
      return;
    }
    const parsed = TxtTocRuleImporter.parse(content);
    if (parsed.rules.length === 0) {
      this.showUnavailableAction(parsed.skipped > 0 ? '规则格式不正确，未导入任何数据' : '没有可导入的规则');
      return;
    }
    try {
      const outcome = await appContainer().txtTocRule.importRules(context, parsed.rules);
      this.txtTocRules = appContainer().txtTocRule.getAll();
      const skipped = parsed.skipped > 0 ? `，跳过 ${parsed.skipped} 条无效规则` : '';
      this.showUnavailableAction(`新增 ${outcome.added} 条，更新 ${outcome.updated} 条${skipped}`);
    } catch (_) {
      this.showUnavailableAction('TXT 目录规则导入失败');
    }
  }

  /** 导出 TXT 目录规则到用户选择的文件。 */
  private async exportTxtTocRules(rules: TxtTocRule[]): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    if (rules.length === 0) {
      this.showUnavailableAction('没有可导出的目录规则');
      return;
    }
    try {
      const saved = await appContainer().txtTocRule.saveExportFile(context, appContainer().txtTocRule.exportRules(rules));
      this.showUnavailableAction(saved ? `已导出 ${rules.length} 条目录规则` : '未选择保存位置');
    } catch (_) {
      this.showUnavailableAction('导出目录规则失败');
    }
  }

  /**
   * 导入替换规则。
   * source 为 'file' 时弹出文件选择器读取文本；其余情况直接解析传入的 text。
   * 解析失败与部分跳过都如实反馈，不把未导入的条目算作成功。
   */
  private async importReplaceRules(text: string, source: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    let content = text;
    if (source === 'file') {
      try {
        content = await appContainer().replaceRule.pickImportFile(context);
      } catch (_) {
        this.showUnavailableAction('读取规则文件失败');
        return;
      }
      if (content.length === 0) {
        return;
      }
    }
    const parsed = ReplaceRuleImporter.parse(content);
    if (parsed.rules.length === 0) {
      this.showUnavailableAction(parsed.skipped > 0 ? '规则格式不正确，未导入任何数据' : '没有可导入的规则');
      return;
    }
    try {
      const outcome = await appContainer().replaceRule.importRules(context, parsed.rules);
      this.replaceRules = appContainer().replaceRule.getAll();
      const skipped = parsed.skipped > 0 ? `，跳过 ${parsed.skipped} 条` : '';
      this.showUnavailableAction(`新增 ${outcome.added} 条，更新 ${outcome.updated} 条${skipped}`);
    } catch (_) {
      this.showUnavailableAction('替换规则导入失败');
    }
  }

  /** 导出替换规则到用户选择的文件。 */
  private async exportReplaceRules(rules: ReplaceRule[]): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    if (rules.length === 0) {
      this.showUnavailableAction('没有可导出的替换规则');
      return;
    }
    try {
      const saved = await appContainer().replaceRule.saveExportFile(context, appContainer().replaceRule.exportRules(rules));
      this.showUnavailableAction(saved ? `已导出 ${rules.length} 条规则` : '未选择保存位置');
    } catch (_) {
      this.showUnavailableAction('替换规则导出失败');
    }
  }

  /**
   * 导出当前书的书签。
   * 与上游 exportCurrentBookBookmarks 同口径：无书签时明确提示不导出，
   * 用户取消保存对话框时也不谎报成功。
   */
  private async exportReaderBookmarks(isMarkdown: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const bookmarks = this.readerBookmarks.filter((bookmark: ReaderBookmark) =>
      bookmark.bookId === this.selectedBook.id);
    if (bookmarks.length === 0) {
      this.showUnavailableAction('没有可导出的书签');
      return;
    }
    const fileName = ReaderBookmarkExporter.buildFileName(this.selectedBook.title, isMarkdown);
    const content = isMarkdown
      ? ReaderBookmarkExporter.toMarkdown(this.selectedBook.title, this.selectedBook.author, bookmarks)
      : ReaderBookmarkExporter.toJson(bookmarks);
    try {
      const saved = await ReaderBookmarkExporter.saveToFile(context, content, fileName, isMarkdown);
      this.showUnavailableAction(saved ? `已导出 ${bookmarks.length} 条书签` : '未选择保存位置');
    } catch (_) {
      this.showUnavailableAction('书签导出失败');
    }
  }

  /**
   * 从「所有书签」页按 bookKey 导出某一本书的书签与笔记。
   * 上游 AllBookmarkViewModel.exportBook 与阅读页目录导出是两套格式：
   * 这里走 { bookmarks, notes } 双数组与两小节 Markdown，文件名带 -notes- 前缀。
   */
  private async exportBookmarksByKey(bookKey: string, isMarkdown: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const bookmarks = this.readerBookmarks.filter((bookmark: ReaderBookmark) => bookmark.bookId === bookKey);
    const markings = this.readerMarkings.filter((marking: ReaderMarking) => marking.bookId === bookKey);
    if (bookmarks.length === 0 && markings.length === 0) {
      this.showUnavailableAction('没有可导出的书签');
      return;
    }
    const first = bookmarks[0];
    const firstMarking = markings[0];
    const bookName = first !== undefined ? first.bookName : (firstMarking !== undefined ? firstMarking.bookName : '');
    const author = first !== undefined ? first.bookAuthor
      : (firstMarking !== undefined ? firstMarking.bookAuthor : '');
    const fileName = ReaderBookmarkExporter.buildAllBookmarksFileName(bookName, isMarkdown);
    const content = isMarkdown
      ? ReaderBookmarkExporter.toAllBookmarksMarkdown(bookName, author, bookmarks, markings)
      : ReaderBookmarkExporter.toAllBookmarksJson(bookmarks, markings);
    try {
      const saved = await ReaderBookmarkExporter.saveToFile(context, content, fileName, isMarkdown);
      this.showUnavailableAction(saved
        ? `已导出 ${bookmarks.length} 条书签、${markings.length} 条笔记`
        : '未选择保存位置');
    } catch (_) {
      this.showUnavailableAction('书签导出失败');
    }
  }

  /** 批5（:153）方向偏好只在启动时读一次，之后由 toggleBookmarkSortDescending 维护。 */
  private async restoreBookmarkListSettings(context: Context): Promise<void> {
    this.bookmarkSortDescending = await appContainer().bookmarkListSettings.loadSortDescending(context);
  }

  /** 批5（:153）切换排列方向：先翻状态，再落盘；写盘失败只提示，不回滚（下次进页面还按当前方向）。 */
  private toggleBookmarkSortDescending(): void {
    this.bookmarkSortDescending = !this.bookmarkSortDescending;
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    appContainer().bookmarkListSettings.saveSortDescending(context, this.bookmarkSortDescending).catch(() => {
      this.showUnavailableAction('排序方向保存失败，请重试');
    });
  }

  /**
   * 批5（:152）批量删除书签/笔记。
   * 两个仓储分开落盘，与单条删除 deleteReaderBookmark 同一条路：先过滤出新列表，保存成功后再改状态；
   * 保存失败时状态保持原样，避免界面显示已删除、库里还在。
   */
  private async deleteBookmarkEntries(bookmarkIds: string[], markingIds: string[]): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法删除书签');
      return;
    }
    const nextBookmarks = this.readerBookmarks.filter((bookmark: ReaderBookmark) => !bookmarkIds.includes(bookmark.id));
    const nextMarkings = this.readerMarkings.filter((marking: ReaderMarking) => !markingIds.includes(marking.id));
    // 删除条数要在赋值前算，赋值后长度已经变了
    const removed = (this.readerBookmarks.length - nextBookmarks.length) +
      (this.readerMarkings.length - nextMarkings.length);
    try {
      if (nextBookmarks.length !== this.readerBookmarks.length) {
        await appContainer().readerBookmark.save(context, nextBookmarks);
        this.readerBookmarks = nextBookmarks;
      }
      if (nextMarkings.length !== this.readerMarkings.length) {
        await appContainer().readerMarking.save(context, nextMarkings);
        this.readerMarkings = nextMarkings;
      }
      if (removed > 0) {
        this.showUnavailableAction(`已删除 ${removed} 条`);
      }
    } catch (_) {
      this.showUnavailableAction('书签删除失败，请重试');
    }
  }

  /**
   * 批5（:152）批量导出选中条目。
   * 复用整本导出的两个构造器（toAllBookmarksMarkdown / toAllBookmarksJson），只是把输入换成按 id 过滤后的子集，
   * 文件名仍按书取，避免多出一套格式。书签名/作者取自第一条命中记录，与 exportBookmarksByKey 同口径。
   */
  private async exportSelectedBookmarkEntries(ids: string[], isMarkdown: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const bookmarks = this.readerBookmarks.filter((bookmark: ReaderBookmark) => ids.includes(bookmark.id));
    const markings = this.readerMarkings.filter((marking: ReaderMarking) => ids.includes(marking.id));
    if (bookmarks.length === 0 && markings.length === 0) {
      this.showUnavailableAction('没有选中可导出的条目');
      return;
    }
    const first = bookmarks[0];
    const firstMarking = markings[0];
    const bookName = first !== undefined ? first.bookName : (firstMarking !== undefined ? firstMarking.bookName : '');
    const author = first !== undefined ? first.bookAuthor
      : (firstMarking !== undefined ? firstMarking.bookAuthor : '');
    const fileName = ReaderBookmarkExporter.buildAllBookmarksFileName(bookName, isMarkdown);
    const content = isMarkdown
      ? ReaderBookmarkExporter.toAllBookmarksMarkdown(bookName, author, bookmarks, markings)
      : ReaderBookmarkExporter.toAllBookmarksJson(bookmarks, markings);
    try {
      const saved = await ReaderBookmarkExporter.saveToFile(context, content, fileName, isMarkdown);
      this.showUnavailableAction(saved
        ? `已导出 ${bookmarks.length} 条书签、${markings.length} 条笔记`
        : '未选择保存位置');
    } catch (_) {
      this.showUnavailableAction('书签导出失败');
    }
  }

  private async restoreHomeDashboardSettings(context: Context): Promise<void> {
    this.homeDashboardSections = await appContainer().homeDashboardSettings.load(context);
    this.homeGoalMinutes = await appContainer().homeDashboardSettings.loadReadingGoal(context);
    this.refreshLatestBackup(context);
  }

  /**
   * 刷新首页最新备份信息。对应上游 `HomeViewModel.kt:328-333` 的 `refreshLatestBackup()`：
   * 取消在途刷新后重新拉一次。本地没有协程 Job，用自增代号做「后发优先」。
   */
  private refreshLatestBackup(context: Context): void {
    this.homeBackupRefreshToken = this.homeBackupRefreshToken + 1;
    this.loadLatestBackup(context, this.homeBackupRefreshToken);
  }

  /**
   * 拉最新备份。对应上游 `HomeViewModel.kt:335-361` 的 `loadLatestBackup()`：
   * 先置加载中、清失败标记；成功写 latest 与两个标记；异常只写失败标记。
   * 上游对 `CancellationException` 是重抛（不写状态），本地用代号比对实现同样效果。
   */
  private async loadLatestBackup(context: Context, token: number): Promise<void> {
    this.homeBackupLoading = true;
    this.homeBackupLoadError = false;
    try {
      const latest = await WebDavSync.latestBackup(context);
      if (token !== this.homeBackupRefreshToken) { return; }
      if (latest === undefined) {
        this.homeLatestBackupName = '';
        this.homeLatestBackupTime = 0;
      } else {
        this.homeLatestBackupName = latest.name;
        this.homeLatestBackupTime = latest.lastModified;
      }
      this.homeBackupLoading = false;
      this.homeBackupLoadError = false;
    } catch (error) {
      if (token !== this.homeBackupRefreshToken) { return; }
      console.error(`[Index] 首页获取 WebDAV 备份信息失败: ${error}`);
      this.homeLatestBackupName = '';
      this.homeLatestBackupTime = 0;
      this.homeBackupLoading = false;
      this.homeBackupLoadError = true;
    }
  }

  /**
   * 首页「恢复」：对应上游 `HomeViewModel.kt:198-213` 的 `requestRestore()`。
   * 没有最新备份时直接提示失败或「没有备份」，不弹确认框；有则弹上游
   * `HomeScreen.kt:1346-1358` 的确认框（标题「恢复确认」，正文带备份名）。
   */
  private async requestHomeRestore(context: Context): Promise<void> {
    if (this.homeLatestBackupName.length === 0) {
      this.showUnavailableAction(this.homeBackupLoadError ? '无法获取备份信息' : '暂无 WebDAV 备份');
      return;
    }
    const backupName = this.homeLatestBackupName;
    await new Promise<void>((resolve: () => void) => {
      this.getUIContext().showAlertDialog({
        title: '恢复确认',
        message: `恢复 WebDAV 备份 ${backupName}？当前数据可能被覆盖。`,
        autoCancel: true,
        primaryButton: { value: '取消', action: () => { resolve(); } },
        secondaryButton: { value: '确定', action: () => { this.performHomeRestore(context); resolve(); } }
      });
    });
  }

  /**
   * 恢复动作本体，对应上游 `HomeViewModel.kt` 的 `restore()`：
   * `tryLock` 不成功直接返回、置 `isActionRunning`、成功提示 `restore_success`、
   * 失败提示 `restore_error` + 异常文本、finally 清标记并解锁。
   */
  private async performHomeRestore(context: Context): Promise<void> {
    if (this.homeBackupActionBusy) { return; }
    this.homeBackupActionBusy = true;
    this.homeBackupActionRunning = true;
    try {
      await this.restoreNetwork(this.homeLatestBackupName);
      this.showUnavailableAction(this.backupStatusMessage.length > 0 ? this.backupStatusMessage : '恢复成功');
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      this.showUnavailableAction(`恢复失败：${message}`);
    } finally {
      this.homeBackupActionBusy = false;
      this.homeBackupActionRunning = false;
    }
  }

  /**
   * 首页「备份」：对应上游 `HomeViewModel.kt:215-236` 的 `requestBackup(destination)` 与
   * `HomeScreen.kt:1375-1386` 的 `BackupOptionSheet`——先弹三选一（本地 / 网络 / 两者），
   * 选中后再走各自的备份链，不再像以前那样固定走 WebDAV。
   */
  private openHomeBackupOptions(): void {
    if (this.homeBackupActionBusy) { return; }
    this.homeBackupSheet = 'backup';
  }

  private openHomeRestoreOptions(): void {
    if (this.homeBackupActionBusy) { return; }
    this.homeBackupSheet = 'restore';
  }

  private closeHomeBackupSheet(): void {
    this.homeBackupSheet = '';
  }

  /**
   * 备份动作，对应上游 `HomeViewModel.kt:238-274` 的 `backup(destination, path, savePath)`：
   * `tryLock` 不成功直接返回、置 `isActionRunning`、成功后非本地目标刷新最新备份信息、
   * 失败提示异常文本、finally 清标记并解锁。
   */
  private async runHomeBackup(destination: 'local' | 'webdav' | 'both'): Promise<void> {
    this.homeBackupSheet = '';
    if (this.homeBackupActionBusy) { return; }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    this.homeBackupActionBusy = true;
    this.homeBackupActionRunning = true;
    try {
      if (destination === 'local') {
        await this.createLocalBackup();
      } else if (destination === 'webdav') {
        await this.backupToWebDav();
      } else {
        await this.createLocalBackupBoth();
      }
      this.showUnavailableAction(this.backupStatusMessage.length > 0 ? this.backupStatusMessage : '备份成功');
      if (destination !== 'local') {
        this.refreshLatestBackup(context);
      }
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      this.showUnavailableAction(`备份失败：${message}`);
    } finally {
      this.homeBackupActionBusy = false;
      this.homeBackupActionRunning = false;
    }
  }

  /**
   * 首页「恢复」选项，对应上游 `HomeScreen.kt:1387-1399` 的 `RestoreOptionSheet`：
   * 本地恢复走系统文件选择器，网络恢复走上面的确认框。
   */
  private async runHomeRestore(destination: 'local' | 'webdav'): Promise<void> {
    this.homeBackupSheet = '';
    if (this.homeBackupActionBusy) { return; }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    if (destination === 'local') {
      this.homeBackupActionBusy = true;
      this.homeBackupActionRunning = true;
      try {
        await this.selectLocalBackup();
        this.showUnavailableAction(this.backupStatusMessage.length > 0 ? this.backupStatusMessage : '恢复成功');
      } catch (error) {
        const message: string = error instanceof Error ? error.message : String(error);
        this.showUnavailableAction(`恢复失败：${message}`);
      } finally {
        this.homeBackupActionBusy = false;
        this.homeBackupActionRunning = false;
      }
    } else {
      await this.requestHomeRestore(context);
    }
  }

  /** 首页铅笔确认后的回写：钳制在 HomePage.confirmGoal 已做，这里落盘并更新 @Prop 源。 */
  private async setHomeGoalMinutes(minutes: number): Promise<void> {
    this.homeGoalMinutes = minutes;
    const context = this.getUIContext().getHostContext();
    if (context !== undefined) {
      try {
        await appContainer().homeDashboardSettings.saveReadingGoal(context, minutes);
      } catch (error) {
        console.error(`[Index] 保存阅读目标失败: ${error}`);
      }
    }
  }

  private async setHomeDashboardSection(section: HomeDashboardSection, visible: boolean): Promise<void> {
    if (visible && !this.homeDashboardSections.includes(section)) {
      this.homeDashboardSections = [...this.homeDashboardSections, section];
    } else if (!visible) {
      this.homeDashboardSections = this.homeDashboardSections.filter((item: HomeDashboardSection) => item !== section);
    }
    const context = this.getUIContext().getHostContext();
    if (context !== undefined) {
      try {
        await appContainer().homeDashboardSettings.save(context, this.homeDashboardSections);
      } catch (_) {
        this.showUnavailableAction('首页组件设置保存失败');
      }
    }
  }

  private async restoreReaderBookmarks(context: Context): Promise<void> {
    this.readerBookmarks = await appContainer().readerBookmark.load(context);
  }

  private async restoreReaderMarkings(context: Context): Promise<void> {
    this.readerMarkings = await appContainer().readerMarking.load(context);
  }

  private requestCreateReaderMarking(chapterPosition: number, endPosition: number, selectedText: string): void {
    if (!this.selectedBook.isLocal || this.selectedBook.contentPath === undefined ||
      appContainer().book.isBodyMissing(this.selectedBook)) {
      this.showUnavailableAction('划线与笔记仅支持已有本地正文的书籍');
      return;
    }
    const chapterIndex = Math.max(0, this.selectedBook.chapterIndex ??
      appContainer().book.cachedChapterTitles(this.selectedBook).indexOf(this.selectedChapter));
    const semanticContent = LocalTextSemantics.fromRawBody(this.readerContent);
    const start = Math.max(0, Math.min(semanticContent.length, Math.trunc(chapterPosition)));
    const end = Math.max(start, Math.min(semanticContent.length, Math.trunc(endPosition)));
    const text = selectedText.trim();
    if (end <= start || text.length === 0) {
      this.showUnavailableAction('选区为空，无法创建标记');
      return;
    }
    const duplicate = this.readerMarkings.find((marking: ReaderMarking) =>
      marking.bookId === this.selectedBook.id && marking.chapterIndex === chapterIndex &&
      marking.chapterPosition === start && marking.selectedText === text);
    if (duplicate !== undefined) {
      this.markingEditor = duplicate;
      this.markingEditorIsNew = false;
      return;
    }
    const now = Date.now();
    const contextRadius = 36;
    this.markingEditor = {
      id: `${this.selectedBook.id}-mark-${now.toString()}`,
      bookId: this.selectedBook.id,
      bookName: this.selectedBook.title,
      bookAuthor: this.selectedBook.author,
      bookUrl: this.selectedBook.androidOriginalPath ?? this.selectedBook.contentPath ?? this.selectedBook.id,
      chapterIndex: chapterIndex,
      chapterName: this.selectedChapter,
      chapterPosition: start,
      endPosition: end,
      selectedText: text,
      contextBefore: semanticContent.substring(Math.max(0, start - contextRadius), start),
      contextAfter: semanticContent.substring(end, Math.min(semanticContent.length, end + contextRadius)),
      effect: 'solid',
      color: '#63C37D',
      note: '',
      enabled: true,
      createdAt: now,
      updatedAt: now
    };
    this.markingEditorIsNew = true;
  }

  private editReaderMarking(markingId: string): void {
    const record = this.readerMarkings.find((marking: ReaderMarking) => marking.id === markingId);
    if (record === undefined) { return; }
    this.markingEditor = record;
    this.markingEditorIsNew = false;
  }

  private async saveReaderMarking(effect: ReaderMarkingEffect, color: string, note: string): Promise<void> {
    const draft = this.markingEditor;
    if (draft === undefined) { return; }
    const saved: ReaderMarking = {
      id: draft.id,
      bookId: draft.bookId,
      bookName: draft.bookName,
      bookAuthor: draft.bookAuthor,
      bookUrl: draft.bookUrl,
      chapterIndex: draft.chapterIndex,
      chapterName: draft.chapterName,
      chapterPosition: draft.chapterPosition,
      endPosition: draft.endPosition,
      selectedText: draft.selectedText,
      contextBefore: draft.contextBefore,
      contextAfter: draft.contextAfter,
      effect: effect,
      color: color,
      note: note,
      enabled: true,
      createdAt: draft.createdAt > 0 ? draft.createdAt : Date.now(),
      updatedAt: Date.now()
    };
    const next = this.readerMarkings.filter((marking: ReaderMarking) => marking.id !== saved.id);
    next.unshift(saved);
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地标记存储');
      return;
    }
    try {
      await appContainer().readerMarking.save(context, next);
      this.readerMarkings = next;
      // 对齐上游 ReadBookViewModel.kt:1519：每次应用样式都把它记成「上次用的样式」，
      // 供下一次新建标记预选。存 TextProcessStyle 的 JSON，与上游同形态。
      this.setReaderLastMarkingStyle(appContainer().readerMarking.encodeStyle(effect, color));
      this.markingEditor = undefined;
      this.showUnavailableAction('标记已保存');
    } catch (_) {
      this.showUnavailableAction('标记保存失败，请重试');
    }
  }

  private async deleteReaderMarking(): Promise<void> {
    const draft = this.markingEditor;
    if (draft === undefined) { return; }
    const next = this.readerMarkings.filter((marking: ReaderMarking) => marking.id !== draft.id);
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地标记存储');
      return;
    }
    try {
      await appContainer().readerMarking.save(context, next);
      this.readerMarkings = next;
      this.markingEditor = undefined;
      this.showUnavailableAction('标记已删除');
    } catch (_) {
      this.showUnavailableAction('标记删除失败，请重试');
    }
  }

  // 批5（:127）行内快速标记面板「应用」：existingId 非空改那一条，否则新建。
  // 与 requestCreateReaderMarking 的区别是不弹标记编辑 Sheet，直接落库（上游 ApplyQuickMarking）。
  private async applyReaderMarkingFromSelection(chapterPosition: number, endPosition: number,
    selectedText: string, effect: ReaderMarkingEffect, color: string, note: string,
    existingId: string): Promise<void> {
    if (!this.selectedBook.isLocal || this.selectedBook.contentPath === undefined ||
      appContainer().book.isBodyMissing(this.selectedBook)) {
      this.showUnavailableAction('划线与笔记仅支持已有本地正文的书籍');
      return;
    }
    const chapterIndex = Math.max(0, this.selectedBook.chapterIndex ??
      appContainer().book.cachedChapterTitles(this.selectedBook).indexOf(this.selectedChapter));
    const semanticContent = LocalTextSemantics.fromRawBody(this.readerContent);
    const start = Math.max(0, Math.min(semanticContent.length, Math.trunc(chapterPosition)));
    const end = Math.max(start, Math.min(semanticContent.length, Math.trunc(endPosition)));
    const text = selectedText.trim();
    if (end <= start || text.length === 0) {
      this.showUnavailableAction('选区为空，无法创建标记');
      return;
    }
    const existing = this.readerMarkings.find((marking: ReaderMarking) => marking.id === existingId);
    const now = Date.now();
    const contextRadius = 36;
    const saved: ReaderMarking = {
      id: existing === undefined ? `${this.selectedBook.id}-mark-${now.toString()}` : existing.id,
      bookId: this.selectedBook.id,
      bookName: this.selectedBook.title,
      bookAuthor: this.selectedBook.author,
      bookUrl: this.selectedBook.androidOriginalPath ?? this.selectedBook.contentPath ?? this.selectedBook.id,
      chapterIndex: chapterIndex,
      chapterName: this.selectedChapter,
      chapterPosition: start,
      endPosition: end,
      selectedText: text,
      contextBefore: semanticContent.substring(Math.max(0, start - contextRadius), start),
      contextAfter: semanticContent.substring(end, Math.min(semanticContent.length, end + contextRadius)),
      effect: effect,
      // 上游 MarkingEffect.toStyle(color) 用选中色落库；颜色串非法时回退默认绿（0xFF63C37D）。
      color: color.length > 0 ? color : (existing === undefined ? '#63C37D' : existing.color),
      note: note,
      enabled: true,
      createdAt: existing === undefined ? now : existing.createdAt,
      updatedAt: now
    };
    const next = this.readerMarkings.filter((marking: ReaderMarking) => marking.id !== saved.id);
    next.unshift(saved);
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地标记存储');
      return;
    }
    try {
      await appContainer().readerMarking.save(context, next);
      this.readerMarkings = next;
      this.setReaderLastMarkingStyle(appContainer().readerMarking.encodeStyle(effect, saved.color));
      this.showUnavailableAction(existing === undefined ? '标记已添加' : '标记已更新');
    } catch (_) {
      this.showUnavailableAction('标记保存失败，请重试');
    }
  }

  /** 批5（:127）行内快速标记面板「删除」（上游 DismissQuickMarking 的落地动作）。 */
  private async deleteQuickMarkingById(markingId: string): Promise<void> {
    if (markingId.length === 0) { return; }
    const next = this.readerMarkings.filter((marking: ReaderMarking) => marking.id !== markingId);
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地标记存储');
      return;
    }
    try {
      await appContainer().readerMarking.save(context, next);
      this.readerMarkings = next;
      this.showUnavailableAction('标记已删除');
    } catch (_) {
      this.showUnavailableAction('标记删除失败，请重试');
    }
  }

  private requestAddReaderBookmark(chapterPosition: number, pageText: string): void {
    const chapterTitles: string[] = appContainer().book.cachedChapterTitles(this.selectedBook);
    const chapterIndex = Math.max(0, this.selectedBook.chapterIndex ?? chapterTitles.indexOf(this.selectedChapter));
    const record: ReaderBookmark = {
      id: this.selectedBook.id + '-' + Date.now().toString(),
      bookId: this.selectedBook.id,
      bookName: this.selectedBook.title,
      bookAuthor: this.selectedBook.author,
      bookUrl: this.selectedBook.androidOriginalPath ?? this.selectedBook.contentPath ?? this.selectedBook.id,
      chapterIndex: chapterIndex,
      chapterName: this.selectedChapter,
      chapterPosition: Math.max(0, Math.trunc(chapterPosition)),
      bookText: pageText,
      content: '',
      createdAt: Date.now()
    };
    this.bookmarkEditor = record;
    this.bookmarkEditorIsNew = true;
  }

  /**
   * 目录页多选「加书签」：给每个选中章各加一条章首书签。
   *
   * 对齐上游 `TocIntent.AddBookmarksForSelected`（`ReaderBookSheet.kt:678-740`）。
   */
  private async addReaderBookmarksForChapters(chapterIndexes: number[]): Promise<void> {
    if (chapterIndexes.length === 0) { return; }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问书签存储');
      return;
    }
    const titles: string[] = appContainer().book.cachedChapterTitles(this.selectedBook);
    const bookUrl = this.selectedBook.androidOriginalPath ?? this.selectedBook.contentPath ?? this.selectedBook.id;
    const now = Date.now();
    const added: ReaderBookmark[] = [];
    for (let i = 0; i < chapterIndexes.length; i++) {
      const chapterIndex = chapterIndexes[i];
      if (chapterIndex === undefined) { continue; }
      added.push({
        id: `${this.selectedBook.id}-${now + i}`,
        bookId: this.selectedBook.id,
        bookName: this.selectedBook.title,
        bookAuthor: this.selectedBook.author,
        bookUrl: bookUrl,
        chapterIndex: chapterIndex,
        chapterName: titles[chapterIndex] ?? '',
        chapterPosition: 0,
        bookText: '',
        content: '',
        createdAt: now + i
      });
    }
    const nextBookmarks = added.concat(this.readerBookmarks);
    try {
      await appContainer().readerBookmark.save(context, nextBookmarks);
      this.readerBookmarks = nextBookmarks;
      this.showUnavailableAction(`已为 ${added.length} 章添加书签`);
    } catch (_) {
      this.showUnavailableAction('书签保存失败，请重试');
    }
  }

  private toggleReaderBookmarkForPage(startPosition: number, endPosition: number, pageText: string): Promise<void> {    const operation = this.readerBookmarkToggleQueue.then(async (): Promise<void> => {
      // 上游 `ReadBookmarkDelegate.kt:98-138 toggleForCurrentPage` 不判书源类型：
      // 本地书和在线书都用同一套「按章内位置区间查重 → 有则删、无则加」。
      // 本地原先在这里加了 `!isLocal` 早退，在线书永远加不上书签，属自造限制。
      const chapterTitles: string[] = appContainer().book.cachedChapterTitles(this.selectedBook);
      const chapterIndex = Math.max(0, this.selectedBook.chapterIndex ??
        chapterTitles.indexOf(this.selectedChapter));
      const rangeEnd = Math.max(startPosition + 1, endPosition);
      const existing: ReaderBookmark[] = this.readerBookmarks.filter((bookmark: ReaderBookmark) =>
        bookmark.bookId === this.selectedBook.id && bookmark.chapterIndex === chapterIndex &&
        bookmark.chapterPosition >= startPosition && bookmark.chapterPosition < rangeEnd);
      let nearest: ReaderBookmark | undefined = undefined;
      for (let index = 0; index < existing.length; index++) {
        const candidate = existing[index];
        if (candidate !== undefined && (nearest === undefined ||
          Math.abs(candidate.chapterPosition - startPosition) <
            Math.abs(nearest.chapterPosition - startPosition))) {
          nearest = candidate;
        }
      }
      let nextBookmarks: ReaderBookmark[];
      let statusMessage: string;
      if (nearest !== undefined) {
        nextBookmarks = this.readerBookmarks.filter((bookmark: ReaderBookmark) => bookmark.id !== nearest?.id);
        // 上游 `values-zh-rCN/strings.xml:363 bookmark_removed` 原文就是「已取消书签」。
        statusMessage = '已取消书签';
      } else {
        const now = Date.now();
        const record: ReaderBookmark = {
          id: this.selectedBook.id + '-' + now.toString(),
          bookId: this.selectedBook.id,
          bookName: this.selectedBook.title,
          bookAuthor: this.selectedBook.author,
          bookUrl: this.selectedBook.androidOriginalPath ?? this.selectedBook.contentPath ?? this.selectedBook.id,
          chapterIndex: chapterIndex,
          chapterName: this.selectedChapter,
          chapterPosition: Math.max(0, Math.trunc(startPosition)),
          // 上游 `ReadBookmarkDelegate.kt:119` 存之前先滤掉行内图占位字：
          // `BOOK_TEXT_MARKS = Regex("[袮꧁]")`（`袮` 是文字嵌入占位、`꧁` 是段评图标占位）。
          // 这两个字符在本地同样会出现在正文里（`ReaderPage.ets` 用 `袮` 量行内图宽），
          // 不过滤会把占位符带进书签正文。
          bookText: pageText.replace(/[袮꧁]/g, '').trim(),
          content: '',
          createdAt: now
        };
        nextBookmarks = [record, ...this.readerBookmarks];
        statusMessage = '已添加书签';
      }
      const context = this.getUIContext().getHostContext();
      if (context === undefined) {
        this.showUnavailableAction('无法访问书签存储');
        return;
      }
      try {
        await appContainer().readerBookmark.save(context, nextBookmarks);
        this.readerBookmarks = nextBookmarks;
        this.showUnavailableAction(statusMessage);
      } catch (_) {
        this.showUnavailableAction('书签保存失败，请重试');
      }
    });
    this.readerBookmarkToggleQueue = operation.catch(() => {});
    return operation;
  }
  private editReaderBookmark(bookmarkId: string): void {
    const record = this.readerBookmarks.find((bookmark: ReaderBookmark) => bookmark.id === bookmarkId);
    if (record === undefined) { return; }
    this.bookmarkEditor = record;
    this.bookmarkEditorIsNew = false;
  }

  private async saveReaderBookmarkNote(note: string, bookText: string): Promise<void> {
    const draft = this.bookmarkEditor;
    if (draft === undefined) { return; }
    const saved: ReaderBookmark = {
      id: draft.id,
      bookId: draft.bookId,
      bookName: draft.bookName,
      bookAuthor: draft.bookAuthor,
      bookUrl: draft.bookUrl,
      chapterIndex: draft.chapterIndex,
      chapterName: draft.chapterName,
      chapterPosition: draft.chapterPosition,
      bookText: bookText,
      content: note,
      createdAt: draft.createdAt
    };
    const next = this.readerBookmarks.filter((bookmark: ReaderBookmark) => bookmark.id !== saved.id);
    next.unshift(saved);
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法保存书签');
      return;
    }
    try {
      await appContainer().readerBookmark.save(context, next);
      this.readerBookmarks = next;
      this.bookmarkEditor = undefined;
    } catch (_) {
      this.showUnavailableAction('书签保存失败，请重试');
    }
  }

  /**
   * 删除书签前先弹二次确认，对齐上游 `BookmarkEditSheet.kt:77-85`：
   * 标题「删除书签？」、正文「确定要删除这条书签吗？」，按钮「取消」/「删除」。
   * 划线/笔记的删除上游没有确认框（`MarkingSheet.kt:129` 直接删除），故不在此列。
   */
  private confirmDeleteReaderBookmark(): void {
    if (this.bookmarkEditor === undefined) { return; }
    this.getUIContext().showAlertDialog({
      title: '删除书签？',
      message: '确定要删除这条书签吗？',
      autoCancel: true,
      primaryButton: {
        value: '取消',
        action: () => {}
      },
      secondaryButton: {
        value: '删除',
        action: () => { this.deleteReaderBookmark(); }
      }
    });
  }

  private async deleteReaderBookmark(): Promise<void> {
    const draft = this.bookmarkEditor;
    if (draft === undefined) { return; }
    const next = this.readerBookmarks.filter((bookmark: ReaderBookmark) => bookmark.id !== draft.id);
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法删除书签');
      return;
    }
    try {
      await appContainer().readerBookmark.save(context, next);
      this.readerBookmarks = next;
      this.bookmarkEditor = undefined;
    } catch (_) {
      this.showUnavailableAction('书签删除失败，请重试');
    }
  }

  /**
   * 书签/笔记跳转的公共主体：读章节、算位置、落盘阅读进度、切到阅读页。
   * 中途失败已自行提示，返回 false；成功返回 true，由调用方清理各自的编辑态。
   */
  private async jumpToReaderTarget(
    targetBook: Book,
    chapterIndex: number,
    chapterTitle: string,
    chapterPosition: number,
    errorPrefix: string
  ): Promise<boolean> {
    const chapterTitles: string[] = appContainer().book.cachedChapterTitles(targetBook);
    let content: string;
    try {
      content = await appContainer().book.readChapter(targetBook, chapterTitle, chapterIndex);
      this.replaceRules = appContainer().replaceRule.getAll();
    } catch (_) {
      this.showUnavailableAction(`无法读取${errorPrefix}对应章节`);
      return false;
    }
    const semanticLength = LocalTextSemantics.fromRawBody(content).length;
    const position = Math.max(0, Math.min(semanticLength, Math.trunc(chapterPosition)));
    const chapterProgress = semanticLength > 0 ? position / semanticLength * 100 : 0;
    const chapterCount = Math.max(1, chapterTitles.length);
    const updatedBook: Book = appContainer().book.copyBook(targetBook);
    updatedBook.chapterIndex = chapterIndex;
    updatedBook.chapterProgress = chapterProgress;
    updatedBook.lastChapter = chapterTitle;
    updatedBook.progress = (chapterIndex + chapterProgress / 100) / chapterCount * 100;
    updatedBook.androidCharacterPosition = position;
    const updatedBooks = this.books.map((book: Book) => book.id === updatedBook.id ? updatedBook : book);
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction(`无法访问本地书架，${errorPrefix}位置未保存`);
      return false;
    }
    try {
      await appContainer().book.saveImportedBooks(context,
        updatedBooks.filter((book: Book) => appContainer().book.isPersistableBook(book)));
    } catch (_) {
      this.showUnavailableAction(`${errorPrefix}位置保存失败，已保留原阅读位置`);
      return false;
    }
    this.selectedBook = updatedBook;
    this.books = updatedBooks;
    this.selectedChapter = chapterTitle;
    this.readerContent = content;
    this.readerBookmarkTargetPosition = position;
    this.readerBookmarkTargetRevision++;
    this.readerStartAtChapterBeginning = false;
    return true;
  }

  /**
   * 当前书的源指纹，与新建书签/标记时写入 `bookUrl` 的口径保持一致。
   */
  private bookmarkTargetFingerprint(book: Book): string {
    return book.androidOriginalPath ?? book.contentPath ?? book.id;
  }

  /**
   * 弹「位置可能已偏移」确认框，返回用户是否仍要跳转。
   * 文案与按钮对齐上游 `bookmark_target_*` 字符串，取消时原地不动。
   */
  private askJumpAnyway(verdict: BookmarkTargetVerdict): Promise<boolean> {
    const message = verdict === 'sourceChanged'
      ? '这条书签/笔记是在其他书源下创建的，位置可能已经偏移。仍要跳转吗？'
      : '目标章节标题已变化，位置可能已经偏移。仍要跳转吗？';
    return new Promise<boolean>((resolve: (value: boolean) => void) => {
      this.getUIContext().showAlertDialog({
        title: '位置可能已偏移',
        message: message,
        autoCancel: false,
        primaryButton: {
          value: '取消',
          action: () => resolve(false)
        },
        secondaryButton: {
          value: '仍跳转',
          action: () => resolve(true)
        }
      });
    });
  }

  /** 跳转成功后收尾：关掉对应编辑面板并切到阅读页。 */
  private finishTargetJump(isMarking: boolean): void {
    if (isMarking) {
      this.markingEditor = undefined;
    } else {
      this.bookmarkEditor = undefined;
    }
    this.route = AppRoute.READER;
  }

  /**
   * 校验没过时按原存储坐标弹框确认，确认后才跳。
   * 与上游 `confirmJump` 一致：用的是创建时的 chapterIndex/chapterPosition，不做猜测。
   */
  private async offerStoredTargetJump(targetBook: Book, target: PendingBookmarkTarget): Promise<void> {
    const kind = target.isMarking ? '笔记' : '书签';
    const chapterTitle = appContainer().book.cachedChapterTitles(targetBook)[target.chapterIndex];
    if (chapterTitle === undefined) {
      this.showUnavailableAction(`${kind}章节不在当前目录中`);
      return;
    }
    const confirmed = await this.askJumpAnyway(target.verdict);
    if (!confirmed) { return; }
    const jumped = await this.jumpToReaderTarget(
      targetBook, target.chapterIndex, chapterTitle, target.chapterPosition, kind);
    if (!jumped) { return; }
    this.finishTargetJump(target.isMarking);
  }

  private async openReaderBookmark(bookmarkId: string): Promise<void> {
    const bookmark = this.readerBookmarks.find((record: ReaderBookmark) => record.id === bookmarkId);
    if (bookmark === undefined) { return; }
    const targetBook = this.books.find((book: Book) => book.id === bookmark.bookId);
    if (targetBook === undefined || targetBook.contentPath === undefined) {
      this.showUnavailableAction('这条书签对应的本地正文不可用');
      return;
    }
    // 严格对齐上游 navigateToBookmark：先校验，通过直接跳；不通过一律交给用户确认（书签不做重定位）。
    const verdict = ReaderBookmarkTarget.verify(
      this.bookmarkTargetFingerprint(targetBook),
      appContainer().book.cachedChapterTitles(targetBook)[bookmark.chapterIndex],
      bookmark.bookUrl,
      bookmark.chapterName
    );
    const target: PendingBookmarkTarget = {
      bookId: bookmark.bookId,
      chapterIndex: bookmark.chapterIndex,
      chapterPosition: bookmark.chapterPosition,
      verdict: verdict,
      isMarking: false
    };
    if (verdict !== 'match') {
      await this.offerStoredTargetJump(targetBook, target);
      return;
    }
    const chapterTitle = appContainer().book.cachedChapterTitles(targetBook)[bookmark.chapterIndex];
    if (chapterTitle === undefined) {
      this.showUnavailableAction('书签章节不在当前目录中');
      return;
    }
    const jumped = await this.jumpToReaderTarget(
      targetBook, bookmark.chapterIndex, chapterTitle, bookmark.chapterPosition, '书签');
    if (!jumped) { return; }
    this.finishTargetJump(false);
  }

  /**
   * 换源/目录重排后在当前目录里按锚点重新找位置，对齐上游 `relocateMarking`。
   * 候选章节是「原索引这一章」和「标题同名的章」，只读本地正文，不联网。
   * 返回 undefined 表示没有唯一最优匹配，交给用户确认。
   */
  private async relocateMarkingTarget(
    targetBook: Book,
    storedChapterName: string,
    anchorChapterIndex: number,
    anchor: MarkingRelocateAnchor
  ): Promise<MarkingRelocateTarget | undefined> {
    const chapterTitles: string[] = appContainer().book.cachedChapterTitles(targetBook);
    const candidates: MarkingRelocateCandidate[] = [];
    for (let index = 0; index < chapterTitles.length; index++) {
      const title = chapterTitles[index];
      if (title === undefined) { continue; }
      if (index !== anchorChapterIndex && (storedChapterName.trim().length === 0 || title !== storedChapterName)) {
        continue;
      }
      try {
        const raw = await appContainer().book.readChapter(targetBook, title, index);
        candidates.push({ chapterIndex: index, content: LocalTextSemantics.fromRawBody(raw) });
      } catch (_) {
        // 单章读不出来就跳过，不因为候选缺失就放弃整次重定位。
        continue;
      }
    }
    return ReaderBookmarkTarget.locate(anchor, candidates);
  }

  private async openReaderMarking(markingId: string): Promise<void> {
    const marking = this.readerMarkings.find((record: ReaderMarking) => record.id === markingId);
    if (marking === undefined) { return; }
    const targetBook = this.books.find((book: Book) => book.id === marking.bookId);
    if (targetBook === undefined || targetBook.contentPath === undefined ||
      appContainer().book.isBodyMissing(targetBook)) {
      this.showUnavailableAction('这条笔记对应的本地正文不可用');
      return;
    }
    const anchor: MarkingRelocateAnchor = {
      selectedText: marking.selectedText,
      contextBefore: marking.contextBefore,
      contextAfter: marking.contextAfter
    };
    // 严格对齐上游 navigateToMarking：校验通过直接跳，不通过先试重定位，再退到确认框。
    const verdict = ReaderBookmarkTarget.verify(
      this.bookmarkTargetFingerprint(targetBook),
      appContainer().book.cachedChapterTitles(targetBook)[marking.chapterIndex],
      marking.bookUrl,
      marking.chapterName
    );
    let chapterIndex = marking.chapterIndex;
    let chapterPosition = marking.chapterPosition;
    if (verdict !== 'match') {
      const relocated = await this.relocateMarkingTarget(
        targetBook, marking.chapterName, marking.chapterIndex, anchor);
      if (relocated !== undefined) {
        chapterIndex = relocated.chapterIndex;
        chapterPosition = relocated.chapterPosition;
      } else {
        await this.offerStoredTargetJump(targetBook, {
          bookId: marking.bookId,
          chapterIndex: marking.chapterIndex,
          chapterPosition: marking.chapterPosition,
          verdict: verdict,
          isMarking: true
        });
        return;
      }
    }
    const chapterTitle = appContainer().book.cachedChapterTitles(targetBook)[chapterIndex];
    if (chapterTitle === undefined) {
      this.showUnavailableAction('笔记章节不在当前目录中');
      return;
    }
    const jumped = await this.jumpToReaderTarget(
      targetBook, chapterIndex, chapterTitle, chapterPosition, '笔记');
    if (!jumped) { return; }
    this.finishTargetJump(true);
  }

  private async openReaderSearchResult(chapterIndex: number, chapterPosition: number,
    items: ReaderSearchNavItem[], index: number): Promise<void> {
    const targetBook = this.selectedBook;
    // 结果集随跳转一起带进阅读页：搜索页随后会被卸载，正文里的
    // 「上一个/下一个」与底部结果条只能靠这份快照（上游 ReadBookState 常驻）。
    this.readerSearchNavItems = items;
    this.readerSearchNavIndex = index;
    if (targetBook.contentPath === undefined) {
      this.showUnavailableAction('这本书没有可搜索的本地正文');
      return;
    }
    const chapterTitles: string[] = appContainer().book.cachedChapterTitles(targetBook);
    const chapterTitle = chapterTitles[chapterIndex];
    if (chapterTitle === undefined) {
      this.showUnavailableAction('搜索结果章节已不在当前目录中');
      return;
    }
    let content: string;
    try {
      content = await appContainer().book.readChapter(targetBook, chapterTitle, chapterIndex);
      this.replaceRules = appContainer().replaceRule.getAll();
    } catch (_) {
      this.showUnavailableAction('无法读取搜索结果对应章节');
      return;
    }
    const semanticDocument = LocalTextSemantics.parse(content, this.readerParagraphIndent);
    const position = Math.max(0, Math.min(semanticDocument.content.length, chapterPosition));
    const androidPosition = LocalTextSemantics.toSourcePosition(semanticDocument, position);
    const chapterProgress = semanticDocument.sourceLength > 0
      ? androidPosition / semanticDocument.sourceLength * 100 : 0;
    const chapterCount = Math.max(1, chapterTitles.length);
    const updatedBook: Book = appContainer().book.copyBook(targetBook);
    updatedBook.chapterIndex = chapterIndex;
    updatedBook.chapterProgress = chapterProgress;
    updatedBook.lastChapter = chapterTitle;
    updatedBook.progress = (chapterIndex + chapterProgress / 100) / chapterCount * 100;
    updatedBook.androidCharacterPosition = androidPosition;
    const updatedBooks = this.books.map((book: Book) => book.id === updatedBook.id ? updatedBook : book);
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地书架，搜索结果位置未保存');
      return;
    }
    try {
      await appContainer().book.saveImportedBooks(context,
        updatedBooks.filter((book: Book) => appContainer().book.isPersistableBook(book)));
    } catch (_) {
      this.showUnavailableAction('搜索结果位置保存失败，已保留原阅读位置');
      return;
    }
    this.selectedBook = updatedBook;
    this.books = updatedBooks;
    this.selectedChapter = chapterTitle;
    this.readerContent = content;
    this.readerBookmarkTargetPosition = position;
    this.readerBookmarkTargetRevision++;
    this.readerStartAtChapterBeginning = false;
    this.route = AppRoute.READER;
  }

  /**
   * 「所有书签」页的书籍汇总。
   * 上游 AllBookmarkViewModel 的 books 由书签与笔记共同聚合，两侧都计入；
   * 本地按 bookId 归并，因此同一本书的书签数与笔记数分别累计。
   */
  /**
   * 跳到结果集里的另一个结果。上游 `NavigateSearchResultByOffset`：
   * 只换定位点，不换章节时也走同一条定位通路。
   */
  private async openReaderSearchNavItem(index: number): Promise<void> {
    const item = this.readerSearchNavItems[index];
    if (item === undefined) { return; }
    this.readerSearchNavIndex = index;
    const jumped = await this.jumpToReaderTarget(
      this.selectedBook, item.chapterIndex, item.chapterTitle, item.position, '搜索结果');
    if (jumped) {
      this.route = AppRoute.READER;
    }
  }

  /** 收起搜索结果条（上游 `HideSearchMenu`）；结果集留着，下次搜索会整体替换。 */
  private closeReaderSearchNav(): void {
    this.readerSearchNavItems = [];
    this.readerSearchNavIndex = -1;
  }

  private getBookmarkBookSummaries(): BookmarkBookSummary[] {
    const summaries: BookmarkBookSummary[] = [];
    for (let index = 0; index < this.readerBookmarks.length; index++) {
      const bookmark = this.readerBookmarks[index];
      if (bookmark === undefined) { continue; }
      const existingIndex = summaries.findIndex((summary: BookmarkBookSummary) => summary.key === bookmark.bookId);
      if (existingIndex < 0) {
        summaries.push({
          key: bookmark.bookId, title: bookmark.bookName, author: bookmark.bookAuthor,
          bookmarkCount: 1, noteCount: 0, sourceUrl: bookmark.bookUrl,
          coverUri: '', coverColor: '', coverMark: ''
        });
      } else {
        const current = summaries[existingIndex];
        if (current !== undefined) {
          summaries[existingIndex] = {
            key: current.key, title: current.title, author: current.author,
            bookmarkCount: current.bookmarkCount + 1, noteCount: current.noteCount, sourceUrl: current.sourceUrl,
            coverUri: current.coverUri, coverColor: current.coverColor, coverMark: current.coverMark
          };
        }
      }
    }
    for (let index = 0; index < this.readerMarkings.length; index++) {
      const marking = this.readerMarkings[index];
      if (marking === undefined) { continue; }
      const existingIndex = summaries.findIndex((summary: BookmarkBookSummary) => summary.key === marking.bookId);
      if (existingIndex < 0) {
        summaries.push({
          key: marking.bookId, title: marking.bookName, author: marking.bookAuthor,
          bookmarkCount: 0, noteCount: 1, sourceUrl: marking.bookUrl,
          coverUri: '', coverColor: '', coverMark: ''
        });
      } else {
        const current = summaries[existingIndex];
        if (current !== undefined) {
          summaries[existingIndex] = {
            key: current.key, title: current.title, author: current.author,
            bookmarkCount: current.bookmarkCount, noteCount: current.noteCount + 1, sourceUrl: current.sourceUrl,
            coverUri: current.coverUri, coverColor: current.coverColor, coverMark: current.coverMark
          };
        }
      }
    }
    // 上游 BookmarkBookUi.coverPath 取 bookRepository.getBook(key.name, key.author).getDisplayCover()，
    // 本地按 bookId 找回书籍，取自定义封面优先的 coverUri，供卡片渲染 52dp 封面。
    const withCover: BookmarkBookSummary[] = summaries.map((summary: BookmarkBookSummary): BookmarkBookSummary => {
      const book = this.books.find((item: Book) => item.id === summary.key);
      if (book === undefined) { return summary; }
      const cover = book.customCoverUri !== undefined && book.customCoverUri.length > 0
        ? book.customCoverUri : (book.coverUri ?? '');
      return {
        key: summary.key, title: summary.title, author: summary.author,
        bookmarkCount: summary.bookmarkCount, noteCount: summary.noteCount, sourceUrl: summary.sourceUrl,
        coverUri: cover, coverColor: bookCoverColor(book), coverMark: bookCoverMark(book)
      };
    });
    // 上游 AllBookmarkViewModel 对书籍列表按书名排序（sortedBy { it.key.name }），
    // 本地原来按存储里第一次出现的顺序，书名多了会乱。
    return withCover.sort((left: BookmarkBookSummary, right: BookmarkBookSummary) =>
      left.title.localeCompare(right.title));
  }

  /**
   * 「所有书签」页的条目列表。
   * 上游把 SavedBookmark 与 Marking 混在一个 detailItems 里按章节序排列，
   * 本地用 kind 区分；笔记的 excerpt 取 selectedText、note 取用户备注。
   */
  private getBookmarkEntrySummaries(): BookmarkEntrySummary[] {
    const entries: BookmarkEntrySummary[] = this.readerBookmarks.map((bookmark: ReaderBookmark): BookmarkEntrySummary => ({
      id: bookmark.id,
      bookKey: bookmark.bookId,
      chapterName: bookmark.chapterName,
      excerpt: bookmark.bookText,
      note: bookmark.content,
      kind: 'bookmark',
      chapterIndex: bookmark.chapterIndex,
      chapterPosition: bookmark.chapterPosition,
      sourceUrl: bookmark.bookUrl
    }));
    this.readerMarkings.forEach((marking: ReaderMarking) => {
      entries.push({
        id: marking.id,
        bookKey: marking.bookId,
        chapterName: marking.chapterName,
        excerpt: marking.selectedText,
        note: marking.note,
        kind: 'note',
        chapterIndex: marking.chapterIndex,
        chapterPosition: marking.chapterPosition,
        sourceUrl: marking.bookUrl
      });
    });
    return entries;
  }

  /**
   * 主题设置页「深色模式」下拉的回调。
   *
   * 上游 `ThemeConfigScreen.kt:186-198` 的 `DropdownListSettingItem(theme_mode)` 走
   * `SetThemeMode` intent，最终写 `appShellSettingsGateway`；本地等价物就是这一个入口。
   */
  private selectThemeMode(themeMode: string): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法切换主题模式，请重试');
      return;
    }
    this.applyThemeMode(context, themeMode, this.themePaletteIndex, true).then(() => {
      this.paperIndex = this.readerNightMode ? this.nightPaperIndex : this.dayPaperIndex;
    });
  }

  /** 主题设置页调色板回调。上游 `ThemeConfigScreen.kt:231-250` 的 `SelectTheme`。 */
  private selectThemePalette(paletteIndex: number): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法保存调色板，请重试');
      return;
    }
    this.applyThemeMode(context, this.themeMode, paletteIndex, true);
  }

  /**
   * 自定义主题配色页的回调：改一项就写一次，对齐上游 `CustomThemeViewModel`
   * 每次 intent 都直接写 `ThemeSettingsGateway` 的行为。
   *
   * 写完立刻重跑 `applyThemeMode`，否则要等下次换日夜才看得到新颜色。
   */
  private saveCustomTheme(next: CustomThemeSnapshot): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法保存自定义配色，请重试');
      return;
    }
    this.themeCustomColors = normalizeCustomThemeSnapshot(next);
    this.applyThemeMode(context, this.themeMode, this.themePaletteIndex, true);
  }

  /**
   * 应用一份主题包配置（「应用已存主题」与「导入主题包」共用）。
   *
   * 上游 `ThemePackageManager.applyThemeSettings` 把整份 `ThemeExportData` 交给
   * `themePackageSettingsGateway.applyAndAwait(data)`，一次性覆盖所有主题键；
   * 本地按同一口径逐字段覆盖 `@State`，资产路径由 `assets` 回填，最后统一走
   * `applyThemeMode` 重算日夜与配色，再补一次落盘。
   */
  private applyThemePackage(patch: ThemeConfigPatch, assets: Record<string, string>): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法应用主题，请重试');
      return;
    }
    this.themePureBlack = patch.pureBlack;
    this.themeFontScale = normalizeFontScale(patch.fontScale);
    this.themePredictiveBack = patch.predictiveBack;
    this.themeContainerOpacity = patch.containerOpacity;
    this.themeOverrideCardCorner = patch.overrideBaseCardCornerRadius;
    this.themeCardCornerRadius = patch.baseCardCornerRadius;
    this.themeOverrideCardBorder = patch.overrideBaseCardBorder;
    this.themeCardBorderWidth = patch.baseCardBorderWidth;
    this.themeCardBorderColorDay = patch.baseCardBorderColorDay;
    this.themeCardBorderColorNight = patch.baseCardBorderColorNight;
    this.themeDisableGroupCorner = patch.disableSplicedColumnGroupCornerRadius;
    this.themeEnableItemDivider = patch.enableItemDivider;
    this.themeItemDividerWidth = patch.itemDividerWidth;
    this.themeItemDividerLength = patch.itemDividerLength;
    this.themeItemDividerColor = patch.itemDividerColor;
    this.themeEnableBlur = patch.enableBlur;
    this.themeEnableProgressiveBlur = patch.enableProgressiveBlur;
    this.themeTopBarBlurRadius = patch.topBarBlurRadius;
    this.themeBottomBarBlurRadius = patch.bottomBarBlurRadius;
    this.themeTopBarBlurAlpha = patch.topBarBlurAlpha;
    this.themeBottomBarBlurAlpha = patch.bottomBarBlurAlpha;
    this.themeBottomBarLensRadius = patch.bottomBarLensRadius;
    this.themeTopBarOpacity = patch.topBarOpacity;
    this.themeBottomBarOpacity = patch.bottomBarOpacity;
    this.themeShowHome = patch.showHome;
    this.themeShowDiscovery = patch.showDiscovery;
    this.themeShowRss = patch.showRss;
    this.themeShowStatusBar = patch.showStatusBar;
    this.themeSwipeAnimation = patch.swipeAnimation;
    this.themeShowBottomView = patch.showBottomView;
    this.themeUseFloatingBottomBar = patch.useFloatingBottomBar;
    this.themeUseFloatingBottomBarLiquidGlass = patch.useFloatingBottomBarLiquidGlass;
    this.themeLabelVisibilityMode = patch.labelVisibilityMode;
    this.themeTabletInterface = patch.tabletInterface;
    this.themeMultiPaneMode = patch.multiPaneMode;
    this.themeDefaultHomePage = patch.defaultHomePage;
    this.themeMainNavigationOrder = patch.mainNavigationOrder;
    this.themeUseFlexibleTopAppBar = patch.useFlexibleTopAppBar;
    this.themeTopBarButtonStyle = patch.topBarButtonStyle;
    this.themeMergeTopBarActions = patch.mergeTopBarActions;
    this.themeEnableContainerBackgroundImage = patch.enableContainerBackgroundImage;
    this.themeAppColumnBackgroundOpacity = patch.appColumnBackgroundOpacity;
    this.themeGlassCardBackgroundOpacity = patch.glassCardBackgroundOpacity;
    this.themeBackgroundBlur = patch.backgroundImageBlurring;
    this.themeBackgroundNightBlur = patch.backgroundImageNightBlurring;
    this.bookInfoFollowCoverColor = patch.bookInfoFollowCoverColor;
    this.bookInfoNetworkCoverBackground = patch.bookInfoNetworkCoverBackground;
    this.bookInfoDefaultCoverBackground = patch.bookInfoDefaultCoverBackground;
    this.themeCustomColors = normalizeCustomThemeSnapshot(patch.customTheme);
    // 资产路径只在包里有对应条目时覆盖，避免「导入一个不含背景图的主题」把现有背景图清掉。
    this.applyThemePackageAssets(assets);
    this.applyDefaultHomePage();
    this.applyThemeFontScale(context);
    this.applyThemeStatusBar(context);
    this.publishThemeCardStyle();
    this.publishTopBottomBarStyle();
    this.publishTopBarSwitches();
    this.applyThemeMode(context, patch.themeMode, patch.paletteIndex, true).catch(() => {
      this.showUnavailableAction('主题已应用，但保存失败，请重试');
    });
  }

  /** 把主题包里的资产路径回填到对应状态；空值不覆盖。 */
  private applyThemePackageAssets(assets: Record<string, string>): void {
    const take = (key: string): string => {
      const value = assets[key];
      return typeof value === 'string' ? value : '';
    };
    if (take(ASSET_BACKGROUND_LIGHT).length > 0) { this.themeBackgroundImage = take(ASSET_BACKGROUND_LIGHT); }
    if (take(ASSET_BACKGROUND_DARK).length > 0) { this.themeBackgroundImageNight = take(ASSET_BACKGROUND_DARK); }
    if (take(ASSET_CONTAINER_LARGE_LIGHT).length > 0) {
      this.themeLargeContainerBackgroundLight = take(ASSET_CONTAINER_LARGE_LIGHT);
    }
    if (take(ASSET_CONTAINER_LARGE_DARK).length > 0) {
      this.themeLargeContainerBackgroundDark = take(ASSET_CONTAINER_LARGE_DARK);
    }
    if (take(ASSET_CONTAINER_ITEM_LIGHT).length > 0) {
      this.themeItemBackgroundLight = take(ASSET_CONTAINER_ITEM_LIGHT);
    }
    if (take(ASSET_CONTAINER_ITEM_DARK).length > 0) {
      this.themeItemBackgroundDark = take(ASSET_CONTAINER_ITEM_DARK);
    }
    if (take(ASSET_FONT_APP).length > 0) { this.themeAppFontPath = take(ASSET_FONT_APP); }
  }

  /** 主题包管理页的「当前设置」来源，供保存 / 导出当前主题使用。 */
  private themePackageSource(): ThemePackageSource {
    const themeBase = appContainer().themeSettings.currentSettings();
    return {
      snapshot: {
        themeMode: this.themeMode,
        useMiuixMonet: themeBase.useMiuixMonet,
        customMode: themeBase.customMode,
        bookInfoInputColor: themeBase.bookInfoInputColor,
        paletteIndex: this.themePaletteIndex,
        fontScale: this.themeFontScale,
        showStatusBar: this.themeShowStatusBar,
        swipeAnimation: this.themeSwipeAnimation,
        bookInfoFollowCoverColor: this.bookInfoFollowCoverColor,
        bookInfoNetworkCoverBackground: this.bookInfoNetworkCoverBackground,
        bookInfoDefaultCoverBackground: this.bookInfoDefaultCoverBackground,
        bookInfoAuthorSearchFallback: this.bookInfoAuthorSearchFallback,
        containerOpacity: this.themeContainerOpacity,
        disableSplicedColumnGroupCornerRadius: this.themeDisableGroupCorner,
        overrideBaseCardCornerRadius: this.themeOverrideCardCorner,
        baseCardCornerRadius: this.themeCardCornerRadius,
        overrideBaseCardBorder: this.themeOverrideCardBorder,
        baseCardBorderWidth: this.themeCardBorderWidth,
        baseCardBorderColorDay: this.themeCardBorderColorDay,
        baseCardBorderColorNight: this.themeCardBorderColorNight,
        enableItemDivider: this.themeEnableItemDivider,
        itemDividerWidth: this.themeItemDividerWidth,
        itemDividerLength: this.themeItemDividerLength,
        itemDividerColor: this.themeItemDividerColor,
        enableContainerBackgroundImage: this.themeEnableContainerBackgroundImage,
        appColumnBackgroundOpacity: this.themeAppColumnBackgroundOpacity,
        glassCardBackgroundOpacity: this.themeGlassCardBackgroundOpacity,
        largeContainerBackgroundImageLight: this.themeLargeContainerBackgroundLight,
        largeContainerBackgroundImageDark: this.themeLargeContainerBackgroundDark,
        itemBackgroundImageLight: this.themeItemBackgroundLight,
        itemBackgroundImageDark: this.themeItemBackgroundDark,
        pureBlack: this.themePureBlack,
        backgroundImage: this.themeBackgroundImage,
        backgroundImageNight: this.themeBackgroundImageNight,
        backgroundImageBlurring: this.themeBackgroundBlur,
        backgroundImageNightBlurring: this.themeBackgroundNightBlur,
        showHome: this.themeShowHome,
        showDiscovery: this.themeShowDiscovery,
        showRss: this.themeShowRss,
        defaultHomePage: this.themeDefaultHomePage,
        mainNavigationOrder: this.themeMainNavigationOrder,
        labelVisibilityMode: this.themeLabelVisibilityMode,
        tabletInterface: this.themeTabletInterface,
        multiPaneMode: this.themeMultiPaneMode,
        predictiveBack: this.themePredictiveBack,
        readerSharedElement: this.themeReaderSharedElement,
        enableBlur: this.themeEnableBlur,
        enableProgressiveBlur: this.themeEnableProgressiveBlur,
        useFlexibleTopAppBar: this.themeUseFlexibleTopAppBar,
        topBarButtonStyle: this.themeTopBarButtonStyle,
        mergeTopBarActions: this.themeMergeTopBarActions,
        showBottomView: this.themeShowBottomView,
        useFloatingBottomBar: this.themeUseFloatingBottomBar,
        useFloatingBottomBarLiquidGlass: this.themeUseFloatingBottomBarLiquidGlass,
        bottomBarLensRadius: this.themeBottomBarLensRadius,
        topBarBlurRadius: this.themeTopBarBlurRadius,
        bottomBarBlurRadius: this.themeBottomBarBlurRadius,
        topBarBlurAlpha: this.themeTopBarBlurAlpha,
        bottomBarBlurAlpha: this.themeBottomBarBlurAlpha,
        topBarOpacity: this.themeTopBarOpacity,
        bottomBarOpacity: this.themeBottomBarOpacity,
        appFontPath: this.themeAppFontPath,
        navIconHome: this.themeNavIconHome,
        navIconBookshelf: this.themeNavIconBookshelf,
        navIconExplore: this.themeNavIconExplore,
        navIconRss: this.themeNavIconRss,
        navIconMy: this.themeNavIconMy,
        navIconHomeSelected: this.themeNavIconHomeSelected,
        navIconBookshelfSelected: this.themeNavIconBookshelfSelected,
        navIconExploreSelected: this.themeNavIconExploreSelected,
        navIconRssSelected: this.themeNavIconRssSelected,
        navIconMySelected: this.themeNavIconMySelected,
        launcherIconId: this.themeLauncherIconId,
        customTheme: this.themeCustomColors
      },
      themeMode: this.themeMode
    };
  }

  /**
   * 首次启动向导第 4 页深色模式回调。上游 `OnboardingViewModel.kt:120-123`
   * 的 `SetThemeMode`：点一下就写 `themeMode` 网关 + `ApplyDayNight`，
   * 所以这里立刻走与主题设置页同一条 `applyThemeMode` 写入路径，不等「完成」。
   */
  private selectOnboardingThemeMode(themeMode: number): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    this.applyThemeMode(context, appContainer().themeSettings.fromModeNumber(themeMode), this.themePaletteIndex, true);
  }

  private async restoreOnboarding(context: Context): Promise<void> {
    const state = await appContainer().onboarding.load(context);
    this.onboardingComplete = state.completed;
    this.onboardingLoaded = true;
    // 向导里选的深色模式要接进全局状态，否则「首次启动选了深色」等于没选。
    // 已显式存过全局值时以全局为准：向导只在首启用一次，之后用户在主题设置页的改动不能被它冲掉。
    const theme = await appContainer().themeSettings.load(context);
    const hasStored = await appContainer().themeSettings.hasStoredThemeMode(context);
    // 字号与两个布尔开关先落到全局状态，再应用（与 themeMode 同一次启动读取，避免两次读盘）。
    this.themeFontScale = theme.fontScale;
    this.themeShowStatusBar = theme.showStatusBar;
    this.themeSwipeAnimation = theme.swipeAnimation;
    this.bookInfoFollowCoverColor = theme.bookInfoFollowCoverColor;
    this.bookInfoNetworkCoverBackground = theme.bookInfoNetworkCoverBackground;
    this.bookInfoDefaultCoverBackground = theme.bookInfoDefaultCoverBackground;
    this.bookInfoAuthorSearchFallback = theme.bookInfoAuthorSearchFallback;
    this.themeContainerOpacity = theme.containerOpacity;
    this.themeDisableGroupCorner = theme.disableSplicedColumnGroupCornerRadius;
    this.themeOverrideCardCorner = theme.overrideBaseCardCornerRadius;
    this.themeCardCornerRadius = theme.baseCardCornerRadius;
    this.themeOverrideCardBorder = theme.overrideBaseCardBorder;
    this.themeCardBorderWidth = theme.baseCardBorderWidth;
    this.themeCardBorderColorDay = theme.baseCardBorderColorDay;
    this.themeCardBorderColorNight = theme.baseCardBorderColorNight;
    this.themeEnableItemDivider = theme.enableItemDivider;
    this.themeItemDividerWidth = theme.itemDividerWidth;
    this.themeItemDividerLength = theme.itemDividerLength;
    this.themeItemDividerColor = theme.itemDividerColor;
    this.themeEnableContainerBackgroundImage = theme.enableContainerBackgroundImage;
    this.themeAppColumnBackgroundOpacity = theme.appColumnBackgroundOpacity;
    this.themeGlassCardBackgroundOpacity = theme.glassCardBackgroundOpacity;
    this.themeLargeContainerBackgroundLight = theme.largeContainerBackgroundImageLight;
    this.themeLargeContainerBackgroundDark = theme.largeContainerBackgroundImageDark;
    this.themeItemBackgroundLight = theme.itemBackgroundImageLight;
    this.themeItemBackgroundDark = theme.itemBackgroundImageDark;
    this.themePureBlack = theme.pureBlack;
    this.themeBackgroundImage = theme.backgroundImage;
    this.themeBackgroundImageNight = theme.backgroundImageNight;
    this.themeBackgroundBlur = theme.backgroundImageBlurring;
    this.themeBackgroundNightBlur = theme.backgroundImageNightBlurring;
    this.themeShowHome = theme.showHome;
    this.themeShowDiscovery = theme.showDiscovery;
    this.themeShowRss = theme.showRss;
    this.themeDefaultHomePage = theme.defaultHomePage;
    this.themeMainNavigationOrder = theme.mainNavigationOrder;
    this.themeLabelVisibilityMode = theme.labelVisibilityMode;
    this.themeTabletInterface = theme.tabletInterface;
    this.themeMultiPaneMode = theme.multiPaneMode;
    this.themePredictiveBack = theme.predictiveBack;
    this.themeReaderSharedElement = theme.readerSharedElement;
    this.themeEnableBlur = theme.enableBlur;
    this.themeEnableProgressiveBlur = theme.enableProgressiveBlur;
    this.themeUseFlexibleTopAppBar = theme.useFlexibleTopAppBar;
    this.themeTopBarButtonStyle = theme.topBarButtonStyle;
    this.themeMergeTopBarActions = theme.mergeTopBarActions;
    this.themeShowBottomView = theme.showBottomView;
    this.themeUseFloatingBottomBar = theme.useFloatingBottomBar;
    this.themeUseFloatingBottomBarLiquidGlass = theme.useFloatingBottomBarLiquidGlass;
    this.themeBottomBarLensRadius = theme.bottomBarLensRadius;
    this.themeTopBarBlurRadius = theme.topBarBlurRadius;
    this.themeBottomBarBlurRadius = theme.bottomBarBlurRadius;
    this.themeTopBarBlurAlpha = theme.topBarBlurAlpha;
    this.themeBottomBarBlurAlpha = theme.bottomBarBlurAlpha;
    this.themeTopBarOpacity = theme.topBarOpacity;
    this.themeBottomBarOpacity = theme.bottomBarOpacity;
    this.themeAppFontPath = theme.appFontPath;
    this.themeNavIconHome = theme.navIconHome;
    this.themeNavIconBookshelf = theme.navIconBookshelf;
    this.themeNavIconExplore = theme.navIconExplore;
    this.themeNavIconRss = theme.navIconRss;
    this.themeNavIconMy = theme.navIconMy;
    this.themeNavIconHomeSelected = theme.navIconHomeSelected;
    this.themeNavIconBookshelfSelected = theme.navIconBookshelfSelected;
    this.themeNavIconExploreSelected = theme.navIconExploreSelected;
    this.themeNavIconRssSelected = theme.navIconRssSelected;
    this.themeNavIconMySelected = theme.navIconMySelected;
    this.themeLauncherIconId = theme.launcherIconId;
    this.themeCustomColors = theme.customTheme;
    this.applyDefaultHomePage();
    this.applyThemeFontScale(context);
    this.applyThemeStatusBar(context);
    this.publishThemeCardStyle();
    this.publishTopBottomBarStyle();
    this.publishTopBarSwitches();
    // 上游 Restore.kt:394 在恢复流程里按 PreferKey.launcherIcon 重放一次 changeIcon；
    // 本地等价于冷启动读回 launcherIconId 后立刻向系统重放，系统清数据/换机后才不会退回默认图标。
    this.applyThemeLauncherIcon();
    if (!hasStored && state.completed) {
      const mode = appContainer().themeSettings.fromModeNumber(state.themeMode);
      await this.applyThemeMode(context, mode, state.paletteIndex, true);
    } else {
      await this.applyThemeMode(context, theme.themeMode, theme.paletteIndex, false);
    }
  }

  /** 主题设置页字体大小回调。上游 `ThemeConfigScreen.kt:309-320` 的 `SetFontScale`。 */
  private selectThemeFontScale(context: Context, fontScale: number): void {
    this.themeFontScale = normalizeFontScale(fontScale);
    this.applyThemeFontScale(context);
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('字体大小保存失败，请重试');
    });
  }

  /** 主题设置页「显示状态栏」回调。上游 `ThemeConfigScreen.kt:352-360` 的 `SetShowStatusBar`。 */
  private selectThemeShowStatusBar(context: Context, visible: boolean): void {
    this.themeShowStatusBar = visible;
    this.applyThemeStatusBar(context);
    // 上游 `ThemeConfigViewModel.kt:115-119`：`SetShowStatusBar` 的 `updateAppShell` 带
    // `effect = ThemeConfigEffect.NotifyMain`，由 `ThemeConfigRouteScreen.kt:93`
    // `postEvent(EventBus.NOTIFY_MAIN, true)`；接收方 `BaseComposeActivity.kt:197-201`
    // 收到后 `setupSystemBar()` 重设系统栏。
    // 本地系统栏的设置在 `applyThemeStatusBar` 里已经做了，发这个事件是为了让「重置主题」
    // 那条路径（上游 `ThemeConfigViewModel.kt:236` 也发它）保持同一条通道，不各写各的。
    EventBus.post(NOTIFY_MAIN, true);
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('状态栏设置保存失败，请重试');
    });
  }

  /**
   * 主题设置页「启用滑动时动画」回调。上游 `ThemeConfigScreen.kt:362-370` 的 `SetSwipeAnimation`。
   *
   * 上游这个键没有渲染消费者（同处留着「这个可以不要了」的 TODO），本地只落盘、不造假效果。
   */
  private selectThemeSwipeAnimation(context: Context, enabled: boolean): void {
    this.themeSwipeAnimation = enabled;
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('滑动动画设置保存失败，请重试');
    });
  }

  /** 容器背景不透明度回调。上游 `ThemeConfigScreen.kt:585` 的 `container_opacity`。 */
  private selectThemeContainerOpacity(context: Context, value: number): void {
    this.themeContainerOpacity = normalizeContainerOpacity(value);
    this.publishThemeCardStyle();
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('容器不透明度保存失败，请重试');
    });
  }

  /**
   * 大容器背景图透明度回调。上游 `ThemeConfigScreen.kt:864-868` 的
   * `BackgroundImageExtraOption.Opacity(appColumnBackgroundOpacity)`。
   */
  private selectThemeAppColumnBackgroundOpacity(context: Context, value: number): void {
    this.themeAppColumnBackgroundOpacity = normalizeOpacityPercent(value);
    this.publishThemeCardStyle();
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('大容器背景图透明度保存失败，请重试');
    });
  }

  /** 项目背景图透明度回调。上游 `ThemeConfigScreen.kt:870-874`。 */
  private selectThemeGlassCardBackgroundOpacity(context: Context, value: number): void {
    this.themeGlassCardBackgroundOpacity = normalizeOpacityPercent(value);
    this.publishThemeCardStyle();
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('项目背景图透明度保存失败，请重试');
    });
  }

  /** 关闭设置分组圆角回调。上游 `ThemeConfigScreen.kt:598`。 */
  private selectThemeDisableGroupCorner(context: Context, value: boolean): void {
    this.themeDisableGroupCorner = value;
    this.publishThemeCardStyle();
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('设置分组圆角保存失败，请重试');
    });
  }

  /** 覆盖卡片圆角总开关回调。上游 `ThemeConfigScreen.kt:608`。 */
  private selectThemeOverrideCardCorner(context: Context, value: boolean): void {
    this.themeOverrideCardCorner = value;
    this.publishThemeCardStyle();
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('卡片圆角设置保存失败，请重试');
    });
  }

  /** 卡片圆角数值回调。上游 `ThemeConfigScreen.kt:617` 的 `base_card_corner_radius`（0..40）。 */
  private selectThemeCardCornerRadius(context: Context, value: number): void {
    this.themeCardCornerRadius = normalizeCardCornerRadius(value);
    this.publishThemeCardStyle();
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('卡片圆角保存失败，请重试');
    });
  }

  /** 覆盖卡片边框总开关回调。上游 `ThemeConfigScreen.kt:630`。 */
  private selectThemeOverrideCardBorder(context: Context, value: boolean): void {
    this.themeOverrideCardBorder = value;
    this.publishThemeCardStyle();
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('卡片边框设置保存失败，请重试');
    });
  }

  /** 边框宽度回调。上游 `ThemeConfigScreen.kt:640` 的 `border_width`（0..5）。 */
  private selectThemeCardBorderWidth(context: Context, value: number): void {
    this.themeCardBorderWidth = normalizeCardBorderWidth(value);
    this.publishThemeCardStyle();
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('边框宽度保存失败，请重试');
    });
  }

  /**
   * 边框颜色回调。上游 `ThemeConfigScreen.kt:652`/`:663` 的
   * `BaseCardBorderColorSettingItem`（日间/夜间各一）。
   */
  private selectThemeCardBorderColor(context: Context, isNight: boolean, value: string): void {
    const color = normalizeThemeColor(value);
    if (isNight) {
      this.themeCardBorderColorNight = color;
    } else {
      this.themeCardBorderColorDay = color;
    }
    this.publishThemeCardStyle();
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('边框颜色保存失败，请重试');
    });
  }

  /**
   * 显示分隔线开关。上游 `ThemeConfigScreen.kt:676` `SwitchSettingItem(show_divider_line)`，
   * 键 `enableItemDivider`。
   */
  private selectThemeEnableItemDivider(context: Context, enabled: boolean): void {
    this.themeEnableItemDivider = enabled;
    this.publishThemeCardStyle();
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('分隔线设置保存失败，请重试');
    });
  }

  /** 分隔线宽度回调。上游 `ThemeConfigScreen.kt:684` 的 `theme_config_divider_width`（0..5）。 */
  private selectThemeItemDividerWidth(context: Context, value: number): void {
    this.themeItemDividerWidth = normalizeDividerWidth(value);
    this.publishThemeCardStyle();
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('分隔线宽度保存失败，请重试');
    });
  }

  /** 分隔线长度回调。上游 `ThemeConfigScreen.kt:696` 的 `theme_config_divider_length`（30..100%）。 */
  private selectThemeItemDividerLength(context: Context, value: number): void {
    this.themeItemDividerLength = normalizeDividerLength(value);
    this.publishThemeCardStyle();
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('分隔线长度保存失败，请重试');
    });
  }

  /** 分隔线颜色回调。上游 `ThemeConfigScreen.kt:707` 的 `tip_divider_color`。 */
  private selectThemeItemDividerColor(context: Context, value: string): void {
    this.themeItemDividerColor = normalizeThemeColor(value);
    this.publishThemeCardStyle();
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('分隔线颜色保存失败，请重试');
    });
  }

  /**
   * 纯黑深色模式开关，对齐上游 `ThemeEngine.kt:132-146 applyAmoledIfNeeded`。
   *
   * 上游只在 `darkTheme && isAmoled` 时把 surface/background 压成纯黑、
   * surfaceContainerLow 压 `#0A0A0A`、surfaceContainer 压 `#121212`；
   * 本地按同样的条件广播到 `AppStorage`，各页面用 `@StorageProp('themePureBlack')` 取用。
   */
  private selectThemePureBlack(context: Context, enabled: boolean): void {
    this.themePureBlack = enabled;
    this.publishThemeCardStyle();
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('纯黑模式设置保存失败，请重试');
    });
  }

  /**
   * 主导航的可见项（按配置顺序），对齐上游 `MainDestination.ordered` + 三个 show* 开关。
   * 底栏只渲染这一组，顺序与显隐都由它决定。
   */
  private visibleNavigationRoutes(): string[] {
    return visibleMainNavigation(this.themeMainNavigationOrder,
      this.themeShowHome, this.themeShowDiscovery, this.themeShowRss);
  }

  /** route 对应的 Swiper 绝对页序号（0..4），与 `selectTab` 的口径一致。 */
  private navigationRouteTabIndex(route: string): number {
    if (route === 'home') { return 0; }
    if (route === 'bookshelf') { return 1; }
    if (route === 'explore') { return 2; }
    if (route === 'rss') { return 3; }
    return 4;
  }

  /** 底栏图标名；选中态换实心图标，与改动前一致。 */
  private navigationTabIcon(route: string): AppGlyphName {
    const selected = this.selectedTab === this.navigationRouteTabIndex(route);
    if (route === 'home') { return selected ? 'navHomeFilled' : 'navHomeOutlined'; }
    if (route === 'bookshelf') { return selected ? 'navBookshelfFilled' : 'navBookshelfOutlined'; }
    if (route === 'explore') { return selected ? 'navExploreFilled' : 'navExploreOutlined'; }
    if (route === 'rss') { return 'navRss'; }
    return selected ? 'navProfileFilled' : 'navProfileOutlined';
  }

  /**
   * 该项的自定义图标路径；空串表示用内置矢量图标。
   *
   * 上游 `AppShellSettings.kt:20-29` 十个槽位按「页面 + 是否选中」取
   * （`ThemeConfigViewModel.kt:334-415` 的 `navIconPath(destination)`）。
   * 路径指向的文件被外部删掉时 `NavIconLibrary.exists()` 为 false，渲染端回落内置图标，
   * 不让底栏出现空白格。
   */
  private navigationTabIconPath(route: string): string {
    const selected = this.selectedTab === this.navigationRouteTabIndex(route);
    let path = '';
    if (route === 'home') { path = selected ? this.themeNavIconHomeSelected : this.themeNavIconHome; }
    else if (route === 'bookshelf') { path = selected ? this.themeNavIconBookshelfSelected : this.themeNavIconBookshelf; }
    else if (route === 'explore') { path = selected ? this.themeNavIconExploreSelected : this.themeNavIconExplore; }
    else if (route === 'rss') { path = selected ? this.themeNavIconRssSelected : this.themeNavIconRss; }
    else { path = selected ? this.themeNavIconMySelected : this.themeNavIconMy; }
    return NavIconLibrary.exists(path) ? path : '';
  }

  /**
   * 该项是否显示文字标签。上游 `labelVisibilityMode` 四档：
   * auto / selected（仅选中项）/ labeled（全部）/ unlabeled（全部隐藏）。
   */
  private navigationLabelVisible(route: string): boolean {
    const selected = this.selectedTab === this.navigationRouteTabIndex(route);
    if (this.themeLabelVisibilityMode === 'labeled') { return true; }
    if (this.themeLabelVisibilityMode === 'unlabeled') { return false; }
    return selected;
  }

  /**
   * 平板界面的侧栏（批6 :385）。
   *
   * 上游在 rail 档位用 `AppAdaptiveNavigation` 判据把底栏整个换成左侧导航栏
   * （`AppAdaptiveNavigation.kt:33-53`），窄屏/竖屏再换回底栏。本地复用底栏同一套图标与
   * 标签判据（`navigationTabIcon` / `navigationLabelVisible`），两种呈现不会分叉。
   *
   * 宽度取 88vp：Material 3 的 rail 口径是 80vp 只放图标，本地标签放在图标右侧要放下中文
   * 「书架／发现／订阅」，多给 8vp。选中态整行圆角底色，与底栏的 64×32 指示器同一颜色来源。
   */
  @Builder
  private NavigationRail() {
    Column() {
      ForEach(this.visibleNavigationRoutes(), (navRoute: string) => {
        Row() {
          if (this.navigationTabIconPath(navRoute).length > 0) {
            Image(`file://${this.navigationTabIconPath(navRoute)}`)
              .width(24)
              .height(24)
              .objectFit(ImageFit.Contain)
              .opacity(this.selectedTab === this.navigationRouteTabIndex(navRoute) ? 1 : 0.74)
          } else {
            AppGlyph({
              name: this.navigationTabIcon(navRoute),
              tint: this.selectedTab === this.navigationRouteTabIndex(navRoute)
                ? this.themeColorTextPrimary : this.themeColorTextSecondary,
              glyphSize: 24
            })
          }
          if (this.navigationLabelVisible(navRoute)) {
            Text(mainNavigationLabel(navRoute))
              .fontSize(BODY_SMALL)
              .fontWeight(this.selectedTab === this.navigationRouteTabIndex(navRoute)
                ? FontWeight.Medium : FontWeight.Normal)
              .fontColor(this.selectedTab === this.navigationRouteTabIndex(navRoute)
                ? this.themeColorTextPrimary : this.themeColorTextSecondary)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .margin({ left: 10 })
              .layoutWeight(1)
          }
        }
        .width('100%')
        .height(56)
        .padding({ left: 14, right: 10 })
        .alignItems(VerticalAlign.Center)
        .borderRadius(28)
        .backgroundColor(this.selectedTab === this.navigationRouteTabIndex(navRoute)
          ? this.themeColorSurfaceElevated : Color.Transparent)
        .margin({ bottom: 4 })
        .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.96 })
        .onClick(() => this.selectTab(this.navigationRouteTabIndex(navRoute)))
      }, (navRoute: string) => navRoute)
    }
    .width(88)
    .height('100%')
    // 顶部让出状态栏：侧栏贴着窗口左边，标题栏的内边距不会传给这里。
    .padding({ top: 12 + (AppStorage.get<number>(APP_TOP_INSET) ?? 0), left: 4, right: 4 })
    .backgroundColor(this.themeColorSurfacePrimary)
  }

  /**
   * 是否走平板侧栏。判据与阈值全部在 `data/MainNavigationSettings.ets`，
   * 这里只负责把当前窗口尺寸与设置值喂进去（上游同一处判定，见 `AppAdaptiveNavigation.kt:33-53`）。
   */
  private shouldUseRail(): boolean {
    return shouldUseNavigationRail(this.themeTabletInterface, this.navigatorWidthVp, this.navigatorHeightVp);
  }

  /**
   * 冷启动落到「默认主页面」。上游 `AppShellSettings.kt:17 defaultHomePage`。
   *
   * 不可见的页面按上游 `MainNavigationSettingsSheet.kt:81-84` 回落书架。
   */
  private applyDefaultHomePage(): void {
    const target = normalizeDefaultHomePage(this.themeDefaultHomePage, this.visibleNavigationRoutes());
    this.themeDefaultHomePage = target;
    this.selectTab(this.navigationRouteTabIndex(target));
  }

  /** 逐项显隐回调。上游 `MainNavigationSettingsSheet.kt:63-76` 的 `setVisibilityForRoute`。 */
  private selectThemeNavigationVisibility(context: Context, route: string, visible: boolean): void {
    if (route === 'home') { this.themeShowHome = visible; }
    else if (route === 'explore') { this.themeShowDiscovery = visible; }
    else if (route === 'rss') { this.themeShowRss = visible; }
    else { return; }
    // 关掉当前停留的页面时，按上游口径退回默认主页面。
    if (!visible && this.navigationRouteTabIndex(route) === this.selectedTab) {
      this.applyDefaultHomePage();
    }
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('导航显隐保存失败，请重试');
    });
  }

  /** 拖动排序：把 route 上移一位。上游 `onMoveItem` 的 `move(from, to)`。 */
  private moveThemeNavigationUp(context: Context, route: string): void {
    const next = moveNavigationUp(orderedMainNavigation(this.themeMainNavigationOrder), route);
    this.themeMainNavigationOrder = joinMainNavigation(next);
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('导航顺序保存失败，请重试');
    });
  }

  /** 拖动排序：把 route 下移一位。 */
  private moveThemeNavigationDown(context: Context, route: string): void {
    const next = moveNavigationDown(orderedMainNavigation(this.themeMainNavigationOrder), route);
    this.themeMainNavigationOrder = joinMainNavigation(next);
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('导航顺序保存失败，请重试');
    });
  }

  /**
   * 拖动排序：把第 `from` 项移到第 `to` 位（取出再插入）。
   * 对齐上游 `MainNavigationSettingsSheet.kt:38-46`：拖拽松手时一次性回写整串顺序。
   */
  private reorderThemeNavigation(context: Context, from: number, to: number): void {
    const next = moveNavigationTo(orderedMainNavigation(this.themeMainNavigationOrder), from, to);
    this.themeMainNavigationOrder = joinMainNavigation(next);
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('导航顺序保存失败，请重试');
    });
  }

  /** 默认主页面回调。上游 `onSetDefault`。 */
  private selectThemeDefaultHomePage(context: Context, route: string): void {
    this.themeDefaultHomePage = normalizeDefaultHomePage(route, this.visibleNavigationRoutes());
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('默认主页面保存失败，请重试');
    });
  }

  /** 导航标签模式回调。上游 `onSetLabelVisibilityMode`。 */
  private selectThemeLabelVisibilityMode(context: Context, value: string): void {
    this.themeLabelVisibilityMode = value;
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('导航标签模式保存失败，请重试');
    });
  }

  /**
   * 平板界面导航方式回调（:385，批6 r360）。
   * 上游 `PreferKey.kt:363 tabletInterface` 四档；本地只落盘 + 立即重算 shouldUseRail()，
   * 判据本体在 `data/MainNavigationSettings.ets` 的 `shouldUseNavigationRail()`。
   */
  private selectThemeTabletInterface(context: Context, value: string): void {
    this.themeTabletInterface = normalizeTabletInterface(value);
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('平板界面设置保存失败，请重试');
    });
  }

  /**
   * 多栏布局档位回调（A19）。上游 `ThemeConfigScreen.kt:389-395` → `SetMultiPaneMode`，
   * 落盘 `PreferKey.kt:364 multiPaneMode`；本地落盘后 `this.themeMultiPaneMode` 变化会重算
   * `paneLayout()`，双栏壳随之出现或消失。
   */
  private selectThemeMultiPaneMode(context: Context, value: string): void {
    this.themeMultiPaneMode = normalizeMultiPaneMode(value);
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('多栏布局设置保存失败，请重试');
    });
  }

  /**
   * 预见性返回手势开关。
   *
   * 上游 `AppShellSettings.kt:9 predictiveBackEnabled` 驱动 `BaseActivity.kt:111` 的
   * `registerOnBackInvokedCallback`；ArkUI 的 SDK 里没有对应能力（`predictiveBack` 零命中），
   * 所以本地只落盘，不造假效果。
   */
  private selectThemePredictiveBack(context: Context, enabled: boolean): void {
    this.themePredictiveBack = enabled;
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('预见性返回设置保存失败，请重试');
    });
  }

  /** 顶栏底色；空串表示保持组件自己的资源色。对齐上游 `GlassDefaults.glassColor()`。 */
  private topBarBackgroundColor(): string {
    const context = this.getUIContext().getHostContext();
    const isDark = context === undefined ? false
      : ThemeModeResolver.isDarkTheme(this.themeMode, ThemeModeResolver.isSystemDark(context));
    return resolveTopBarBackground(this.topBottomBarSnapshot(), isDark);
  }

  /** 底栏底色；空串表示保持 `theme_surface_elevated`。 */
  private bottomBarBackgroundColor(): string {
    const context = this.getUIContext().getHostContext();
    const isDark = context === undefined ? false
      : ThemeModeResolver.isDarkTheme(this.themeMode, ThemeModeResolver.isSystemDark(context));
    return resolveBottomBarBackground(this.topBottomBarSnapshot(), isDark);
  }

  /** 底栏圆角：悬浮胶囊模式用 `bottomBarLensRadius`，否则 0。 */
  private bottomBarCornerRadius(): number {
    return resolveBottomBarCornerRadius(this.topBottomBarSnapshot());
  }

  /** 顶栏与底栏设置快照，字段顺序对齐上游 `TopBottomBarSettingsSheet.kt`。 */
  private topBottomBarSnapshot(): TopBottomBarSnapshot {
    return {
      enableBlur: this.themeEnableBlur,
      enableProgressiveBlur: this.themeEnableProgressiveBlur,
      useFlexibleTopAppBar: this.themeUseFlexibleTopAppBar,
      topBarButtonStyle: this.themeTopBarButtonStyle,
      mergeTopBarActions: this.themeMergeTopBarActions,
      showBottomView: this.themeShowBottomView,
      useFloatingBottomBar: this.themeUseFloatingBottomBar,
      useFloatingBottomBarLiquidGlass: this.themeUseFloatingBottomBarLiquidGlass,
      bottomBarLensRadius: this.themeBottomBarLensRadius,
      topBarBlurRadius: this.themeTopBarBlurRadius,
      bottomBarBlurRadius: this.themeBottomBarBlurRadius,
      topBarBlurAlpha: this.themeTopBarBlurAlpha,
      bottomBarBlurAlpha: this.themeBottomBarBlurAlpha,
      topBarOpacity: this.themeTopBarOpacity,
      bottomBarOpacity: this.themeBottomBarOpacity
    };
  }

  /** 把顶栏/底栏的解析结果广播出去，供 `CollapsingSettingsHeader` 等独立组件读取。 */
  private publishTopBottomBarStyle(): void {
    const snapshot = this.topBottomBarSnapshot();
    const context = this.getUIContext().getHostContext();
    const isDark = context === undefined ? false
      : ThemeModeResolver.isDarkTheme(this.themeMode, ThemeModeResolver.isSystemDark(context));
    AppStorage.setOrCreate('themeTopBarBackground', resolveTopBarBackground(snapshot, isDark));
    AppStorage.setOrCreate('themeBottomBarBackground', resolveBottomBarBackground(snapshot, isDark));
    AppStorage.setOrCreate('themeTopBarBlurRadius', this.themeEnableBlur ? this.themeTopBarBlurRadius : 0);
    AppStorage.setOrCreate('themeBottomBarBlurRadius', this.themeEnableBlur ? this.themeBottomBarBlurRadius : 0);
    AppStorage.setOrCreate('themeBottomBarRadius', resolveBottomBarCornerRadius(snapshot));
    // 底部内缩档：上游 `BookshelfViewModel.kt:718/737` 的 `useRaisedBottomInset` 与
    // `HomepageModuleFeed.kt:126` 都按 `useFloatingBottomBar || enableBlur` 把列表底部
    // 从 8dp 抬到 120dp（`BookshelfScreen.kt:999/1769`）。书架与首页不在本页组件树里，
    // 只能靠 AppStorage 把这两个开关广播过去。
    AppStorage.setOrCreate('themeUseFloatingBottomBar', this.themeUseFloatingBottomBar);
    AppStorage.setOrCreate('themeEnableBlur', this.themeEnableBlur);
    // 渐变模糊开关：上游 `HazeStyle.kt:51-58` 按它决定 haze 是否挂
    // `HazeProgressive.verticalGradient(1f, 0f)`，即模糊强度自上而下衰减到 0。
    // 顶栏/底栏在 `components/TopBar.ets` 与 Index 底栏里渲染，同样只能走 AppStorage。
    AppStorage.setOrCreate('themeEnableProgressiveBlur', this.themeEnableProgressiveBlur);
  }

  /**
   * 把三个顶栏开关广播给 `components/TopBar.ets`。
   * 上游这三个值是 `ThemeSettings` 的一部分，靠 CompositionLocal 随处可取；
   * ArkUI 没有等价物，沿用 `publishThemeCardStyle()` / `publishTopBottomBarStyle()` 的做法走 AppStorage。
   */
  private publishTopBarSwitches(): void {
    AppStorage.setOrCreate('themeUseFlexibleTopAppBar', this.themeUseFlexibleTopAppBar);
    AppStorage.setOrCreate('themeTopBarButtonStyle', this.themeTopBarButtonStyle);
    AppStorage.setOrCreate('themeMergeTopBarActions', this.themeMergeTopBarActions);
  }

  private selectThemeEnableBlur(context: Context, enabled: boolean): void {
    this.themeEnableBlur = enabled;
    this.publishTopBottomBarStyle();
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('模糊效果设置保存失败，请重试');
    });
  }

  private selectThemeEnableProgressiveBlur(context: Context, enabled: boolean): void {
    this.themeEnableProgressiveBlur = enabled;
    this.publishTopBottomBarStyle();
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('渐变模糊设置保存失败，请重试');
    });
  }

  private selectThemeUseFlexibleTopAppBar(context: Context, enabled: boolean): void {
    this.themeUseFlexibleTopAppBar = enabled;
    this.publishTopBarSwitches();
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('折叠应用栏设置保存失败，请重试');
    });
  }

  private selectThemeTopBarButtonStyle(context: Context, value: string): void {
    this.themeTopBarButtonStyle = normalizeTopBarButtonStyle(value);
    this.publishTopBarSwitches();
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('顶栏按钮样式保存失败，请重试');
    });
  }

  private selectThemeMergeTopBarActions(context: Context, enabled: boolean): void {
    this.themeMergeTopBarActions = enabled;
    this.publishTopBarSwitches();
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('合并顶栏按钮设置保存失败，请重试');
    });
  }

  private selectThemeShowBottomView(context: Context, enabled: boolean): void {
    this.themeShowBottomView = enabled;
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('显示导航栏设置保存失败，请重试');
    });
  }

  private selectThemeUseFloatingBottomBar(context: Context, enabled: boolean): void {
    this.themeUseFloatingBottomBar = enabled;
    this.publishTopBottomBarStyle();
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('悬浮底栏设置保存失败，请重试');
    });
  }

  private selectThemeUseFloatingBottomBarLiquidGlass(context: Context, enabled: boolean): void {
    this.themeUseFloatingBottomBarLiquidGlass = enabled;
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('液态玻璃设置保存失败，请重试');
    });
  }

  private selectThemeBottomBarLensRadius(context: Context, value: number): void {
    this.themeBottomBarLensRadius = normalizeBottomBarLensRadius(value);
    this.publishTopBottomBarStyle();
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('底栏模糊强度保存失败，请重试');
    });
  }

  private selectThemeTopBarBlurRadius(context: Context, value: number): void {
    this.themeTopBarBlurRadius = normalizeTopBarBlurRadius(value);
    this.publishTopBottomBarStyle();
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('顶栏模糊半径保存失败，请重试');
    });
  }

  private selectThemeBottomBarBlurRadius(context: Context, value: number): void {
    this.themeBottomBarBlurRadius = normalizeBottomBarBlurRadius(value);
    this.publishTopBottomBarStyle();
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('底栏模糊半径保存失败，请重试');
    });
  }

  private selectThemeTopBarBlurAlpha(context: Context, value: number): void {
    this.themeTopBarBlurAlpha = normalizeBarBlurAlpha(value, TOP_BAR_BLUR_ALPHA_DEFAULT);
    this.publishTopBottomBarStyle();
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('顶栏模糊透明度保存失败，请重试');
    });
  }

  private selectThemeBottomBarBlurAlpha(context: Context, value: number): void {
    this.themeBottomBarBlurAlpha = normalizeBarBlurAlpha(value, BOTTOM_BAR_BLUR_ALPHA_DEFAULT);
    this.publishTopBottomBarStyle();
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('底栏模糊透明度保存失败，请重试');
    });
  }

  private selectThemeTopBarOpacity(context: Context, value: number): void {
    this.themeTopBarOpacity = normalizeTopBarOpacity(value);
    this.publishTopBottomBarStyle();
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('顶栏不透明度保存失败，请重试');
    });
  }

  private selectThemeBottomBarOpacity(context: Context, value: number): void {
    this.themeBottomBarOpacity = normalizeBottomBarOpacity(value);
    this.publishTopBottomBarStyle();
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('底栏不透明度保存失败，请重试');
    });
  }

  /**
   * 进阅读页的转场。
   *
   * 共享元素打开时，整块阅读面板由 `geometryTransition`（书架封面与 `ReaderPage` 根节点
   * 各挂一端，键来自 `data/BookCoverSharedElement.ets`）搬运，页面自身只做交叉淡入淡出，
   * 时长取上游 `ui/main/ReaderSharedBounds.kt:52-58` 的 `enter = fadeIn(tween(140))` 与
   * `exit = fadeOut(tween(600))`。
   *
   * 关闭时退回普通的 `DURATION_FADE` 淡入淡出，与上游 `readerSharedElementEnabled` 为 false
   * 时一致。缩放不再参与：上游那块面是「只裁剪、不缩放」的板子（`ReaderSharedBounds.kt:60-64`
   * 的 `ResizeMode.scaleToBounds(ContentScale.None, Alignment.TopStart)`）。
   */
  private readerRouteTransition(): TransitionEffect {
    const fade = TransitionEffect.OPACITY.animation({ duration: DURATION_FADE });
    if (!this.themeReaderSharedElement) { return fade; }
    return TransitionEffect.asymmetric(
      TransitionEffect.OPACITY.animation({ duration: 140 }),
      TransitionEffect.OPACITY.animation({ duration: 600 })
    );
  }

  /**
   * 非阅读页的路由转场。
   *
   * 对齐上游 `MainActivity.kt:805-877` 的 NavDisplay transitionSpec / popTransitionSpec：
   * 进入 = 新页从右侧滑入 + 淡入，旧页左移并淡出；
   * 返回 = 旧页滑回 + 淡入，当前页缩小并淡出。
   * 时长常量出处 `ModalOverlaySceneStrategy.kt:37-38`（480 / 360）。
   *
   * 与上游的三处刻意偏差：
   * 1. 位移用固定 vp（进 40 / 退 -60）而不是上游的整屏宽。上游 `initialOffset = { fullWidth -> fullWidth }`，
   *    本地要拿整屏宽得先算 display 的 vp，且横竖屏、折叠屏各不同；固定 vp 在这个单页容器里观感足够。
   * 2. 时长 280 / 220 而不是 480 / 360。ArkUI 的 `Curve.FastOutSlowIn` 与 Compose 同名 easing 接近，
   *    但帧率与合成路径不同，480ms 在这个容器里明显拖沓。
   * 3. 上游靠 NavDisplay 知道方向（进入/返回两套 spec）；本地是同一个 Stack 里 if/else 换子树，
   *    组件无法知道自己是被推入还是被弹出，所以用 `asymmetric` 让「出现」演滑入、「消失」演左移淡出。
   *    返回时出现的一方是「被返回的那一页」，它也演滑入，看起来会略像又前进了一次——
   *    这是本地路由模型带来的固有偏差，不追求与上游逐帧一致。
   *
   * 主 tab 的 Swiper 不挂这个：Swiper 自己就有左右滑动动画，再叠 translate 会变成「滑动两次」。
   */
  private routeTransition(): TransitionEffect {
    return TransitionEffect.asymmetric(
      // 出现：从右滑入一点 + 淡入
      TransitionEffect.translate({ x: 40, y: 0 })
        .combine(TransitionEffect.OPACITY)
        .animation({ duration: 280, curve: Curve.FastOutSlowIn }),
      // 消失：左移一点 + 淡出
      TransitionEffect.translate({ x: -60, y: 0 })
        .combine(TransitionEffect.OPACITY)
        .animation({ duration: DURATION_FADE, curve: Curve.FastOutSlowIn })
    );
  }

  /** 阅读界面共享元素动画开关。上游 `AppShellSettings.kt:10 readerSharedElementEnabled`。 */
  private selectThemeReaderSharedElement(context: Context, enabled: boolean): void {
    this.themeReaderSharedElement = enabled;
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('共享元素动画设置保存失败，请重试');
    });
  }

  /**
   * 容器背景图总开关。上游 `ThemeConfigScreen.kt:533` 的 `enableContainerBackgroundImage`。
   *
   * 打开后 `AnimatedVisibility` 放出「大容器背景图片」「项目背景图片」两行（A33/A34）。
   */
  private selectThemeEnableContainerBackgroundImage(context: Context, enabled: boolean): void {
    this.themeEnableContainerBackgroundImage = enabled;
    this.publishThemeCardStyle();
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('容器背景图设置保存失败，请重试');
    });
  }

  /**
   * 当前所有「自定义图片」型背景图的路径，对齐上游 `Backup.kt:346-356` 调用的
   * `readStyleGateway.allBackgroundImagePaths()`（`ReadStyleRepository.kt:72-86`
   * 取每套样式里 `bgType == 2` 的 `bgStr`）。本地背景图分三类：
   * 阅读页正文背景（`bgType == 2` 时 `bgStr`/`bgStrNight` 存沙箱路径）、
   * 全 App 背景图（`themeBackgroundImage`/`themeBackgroundImageNight`）、
   * 主题容器背景图（`themeLargeContainerBackgroundLight/Dark`、`themeItemBackgroundLight/Dark`）。
   * 三类的文件都落在 `filesDir/theme-backgrounds/` 与 `filesDir/reader-background/` 两个目录里。
   *
   * 两类用途：备份成功后拿这批路径比对远端 background/ 目录只补传远端没有的；
   * 启动清理时当「仍被引用的路径集合」，目录里不在这批里的文件才删。
   * 所以新增任何存背景图路径的字段都必须加进来，否则启动清理会把仍在用的图删掉。
   */
  private allBackgroundImagePaths(): string[] {
    const paths: string[] = [];
    const push = (path: string): void => {
      if (path.length > 0 && !paths.includes(path)) {
        paths.push(path);
      }
    };
    if (this.readerBgType === 2) { push(this.readerBgStr); }
    if (this.readerBgTypeNight === 2) { push(this.readerBgStrNight); }
    push(this.themeBackgroundImage);
    push(this.themeBackgroundImageNight);
    push(this.themeLargeContainerBackgroundLight);
    push(this.themeLargeContainerBackgroundDark);
    push(this.themeItemBackgroundLight);
    push(this.themeItemBackgroundDark);
    // 半透明副本是派生产物，也在这个目录里（`<stem>.bgop<千分比>.png`）。
    // 不把它们纳入引用集合，启动清理会删掉、下一帧再重建一次，白白多一轮解码+编码。
    push(bakedBackgroundPath(this.themeLargeContainerBackgroundLight, this.themeAppColumnBackgroundOpacity));
    push(bakedBackgroundPath(this.themeLargeContainerBackgroundDark, this.themeAppColumnBackgroundOpacity));
    push(bakedBackgroundPath(this.themeItemBackgroundLight, this.themeGlassCardBackgroundOpacity));
    push(bakedBackgroundPath(this.themeItemBackgroundDark, this.themeGlassCardBackgroundOpacity));
    return paths;
  }

  /**
   * 启动时清理不再被引用的背景图副本，以及上一次中断留下的备份/恢复临时产物。
   *
   * 上游 `App.kt:232-234` 在启动链里连做三件事：
   * `Backup.clearCache()`（`help/storage/Backup.kt:402-405`，删 `backupPath` 与 `zipFilePath`）、
   * `readStyleGateway.clearUnusedBackgrounds()`（`data/repository/ReadStyleRepository.kt:88-104`，
   * 遍历背景图目录删掉不在当前引用集合里的文件，并删阅读配置缓存）、
   * `ThemeConfigStore.clearBg()`（`help/config/ThemeConfigStore.kt:176-193`，
   * 遍历 `bgImage`/`bgImageN` 两个目录删掉路径不等于当前值的文件）。
   *
   * 本地对应两件事：
   * ① 两个背景图目录（`theme-backgrounds/`、`reader-background/`）里没有任何字段引用的文件；
   * ② `cacheDir` 下备份/恢复/进度同步中断后留下的临时目录与压缩包。
   * 上游的阅读配置缓存（`readConfig`/`readConfig.zip`）在本地是 preferences，没有对应文件。
   *
   * 判据是「引用集合里没有就删」，不做按时间淘汰：日间与夜间两张图都在引用集合里，
   * 换主题来回切不会丢图。全程失败只记日志 —— 清理失败不该影响启动。
   */
  private cleanupStartupArtifacts(context: Context): void {
    const keep: string[] = this.allBackgroundImagePaths();
    this.purgeUnreferencedFiles(`${context.filesDir}/theme-backgrounds`, keep);
    this.purgeUnreferencedFiles(`${context.filesDir}/reader-background`, keep);
    const cachePrefixes: string[] = [
      'legado-android-backup-',
      'legado-android-restore-',
      'legado-webdav-restore-',
      'legado-progress-pull-',
      'legado-progress-align-'
    ];
    let names: string[] = [];
    try {
      names = fileIo.listFileSync(context.cacheDir);
    } catch (error) {
      console.error(`[Index] 读取缓存目录失败: ${error}`);
      return;
    }
    names.forEach((name: string) => {
      if (!cachePrefixes.some((prefix: string) => name.startsWith(prefix))) { return; }
      this.removePathQuietly(`${context.cacheDir}/${name}`);
    });
  }

  /** 删掉目录里不在 `keep` 中的文件；`keep` 是绝对路径，与存进设置里的路径同形。 */
  private purgeUnreferencedFiles(directory: string, keep: string[]): void {
    if (!fileIo.accessSync(directory)) { return; }
    let names: string[] = [];
    try {
      names = fileIo.listFileSync(directory);
    } catch (error) {
      console.error(`[Index] 读取背景图目录失败: ${error}`);
      return;
    }
    names.forEach((name: string) => {
      const path = `${directory}/${name}`;
      if (keep.includes(path)) { return; }
      this.removePathQuietly(path);
    });
  }

  /** 递归删除文件或目录，失败静默：删不掉的留到下次启动再试。 */
  private removePathQuietly(path: string): void {
    try {
      if (fileIo.statSync(path).isDirectory()) {
        fileIo.listFileSync(path).forEach((name: string) => this.removePathQuietly(`${path}/${name}`));
        fileIo.rmdirSync(path);
        return;
      }
      fileIo.unlinkSync(path);
    } catch (_) {
      // 删不掉不影响启动。
    }
  }

  /** 当前生效的全 App 背景图路径（按日夜选），对齐上游 `ThemeSettings.hasBackgroundImage`。 */
  private appBackgroundSource(): string {
    const context = this.getUIContext().getHostContext();
    const isDark = context === undefined ? false
      : ThemeModeResolver.isDarkTheme(this.themeMode, ThemeModeResolver.isSystemDark(context));
    return isDark ? this.themeBackgroundImageNight : this.themeBackgroundImage;
  }

  /** 当前生效的背景图虚化半径，对齐上游 `backgroundImageBlurring`/`backgroundImageNightBlurring`。 */
  private appBackgroundBlur(): number {
    const context = this.getUIContext().getHostContext();
    const isDark = context === undefined ? false
      : ThemeModeResolver.isDarkTheme(this.themeMode, ThemeModeResolver.isSystemDark(context));
    return isDark ? this.themeBackgroundNightBlur : this.themeBackgroundBlur;
  }

  /**
   * 选一张全 App 背景图并复制进应用沙箱。
   *
   * 上游 `ui/theme/AppBackground.kt:17-48` 按 `backgroundImageDark`/`backgroundImageLight`
   * 选路径、按 `backgroundImageDarkBlurring`/`Blurring` 选模糊度，铺在内容层之下、
   * `ContentScale.Crop` 填满。本地沿用容器背景图那套「选图 → 复制进 `files/theme-backgrounds/` → 存路径」流程。
   */
  private async pickThemeBackgroundImage(isNight: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地文件，未选择背景图');
      return;
    }
    try {
      const options = new picker.DocumentSelectOptions();
      options.fileSuffixFilters = ['图片|.png', '图片|.jpg', '图片|.jpeg', '图片|.webp'];
      options.maxSelectNumber = 1;
      const uris = await new picker.DocumentViewPicker(context).select(options);
      const uri = uris[0];
      if (uri === undefined) { return; }
      const directory = `${context.filesDir}/theme-backgrounds`;
      if (!fileIo.accessSync(directory)) { fileIo.mkdirSync(directory, true); }
      const suffix = uri.substring(uri.lastIndexOf('.') === -1 ? uri.length : uri.lastIndexOf('.')).toLowerCase();
      const extension = suffix.length > 1 && suffix.length <= 6 ? suffix : '.png';
      const target = `${directory}/app-${isNight ? 'night' : 'day'}-${Date.now()}${extension}`;
      const source = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
      try {
        fileIo.copyFileSync(source.fd, target);
        if (fileIo.statSync(target).size <= 0) { throw new Error('所选背景图文件为空'); }
      } finally {
        fileIo.closeSync(source);
      }
      if (isNight) { this.themeBackgroundImageNight = target; } else { this.themeBackgroundImage = target; }
      this.publishThemeCardStyle();
      await this.saveThemeSettings(context);
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '选择背景图失败');
    }
  }

  /** 背景图虚化半径滑块回调，对齐上游 `backgroundImageBlurring`/`backgroundImageNightBlurring`。 */
  private selectThemeBackgroundBlur(context: Context, isNight: boolean, blur: number): void {
    const value = normalizeBackgroundBlur(blur);
    if (isNight) { this.themeBackgroundNightBlur = value; } else { this.themeBackgroundBlur = value; }
    this.publishThemeCardStyle();
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('背景图虚化设置保存失败，请重试');
    });
  }

  /**
   * 清空容器背景图（大容器/项目 × 日间/夜间）。
   *
   * 上游 `ThemeConfigViewModel.kt:501-525 removeContainerBackground`：只把对应字段置 `null`
   * 并删掉旧文件，不动另一个维度、也不动总开关。
   */
  private clearThemeContainerBackground(isLarge: boolean, isNight: boolean): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地文件，未清空背景图');
      return;
    }
    let oldPath = '';
    if (isLarge) {
      if (isNight) { oldPath = this.themeLargeContainerBackgroundDark; this.themeLargeContainerBackgroundDark = ''; }
      else { oldPath = this.themeLargeContainerBackgroundLight; this.themeLargeContainerBackgroundLight = ''; }
    } else {
      if (isNight) { oldPath = this.themeItemBackgroundDark; this.themeItemBackgroundDark = ''; }
      else { oldPath = this.themeItemBackgroundLight; this.themeItemBackgroundLight = ''; }
    }
    if (oldPath.length > 0) {
      removeBakedBackgrounds(oldPath);
      try {
        if (fileIo.accessSync(oldPath)) { fileIo.unlinkSync(oldPath); }
      } catch (_error) {
        // 文件已不在就算了，字段清掉才是行为本体。
      }
    }
    this.publishThemeCardStyle();
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('清空背景图失败，请重试');
    });
  }

  /** 清空背景图（对应上游 `BackgroundImageManageSheet` 的「移除」）。 */
  private clearThemeBackgroundImage(context: Context, isNight: boolean): void {
    if (isNight) { this.themeBackgroundImageNight = ''; } else { this.themeBackgroundImage = ''; }
    this.publishThemeCardStyle();
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('清空背景图失败，请重试');
    });
  }

  /**
   * 选一张背景图并复制进应用沙箱。
   *
   * 上游用 `BackgroundImageManageSheet`（`ThemeConfigScreen.kt:828-880`）分别给大容器/项目
   * 选日间与夜间两张图，路径存在 `largeContainerBackgroundImage*` / `itemBackgroundImage*`。
   * 本地用 `DocumentViewPicker` 选图，复制到 `filesDir/theme-backgrounds/` 后存路径，
   * 与上游「先存文件再存路径」的顺序一致——这样备份/清理时能按目录统一处理。
   */
  private async pickThemeContainerBackground(isLarge: boolean, isNight: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地文件，未选择背景图');
      return;
    }
    try {
      const options = new picker.DocumentSelectOptions();
      options.fileSuffixFilters = ['图片|.png', '图片|.jpg', '图片|.jpeg', '图片|.webp'];
      options.maxSelectNumber = 1;
      const uris = await new picker.DocumentViewPicker(context).select(options);
      const uri = uris[0];
      if (uri === undefined) { return; }
      const directory = `${context.filesDir}/theme-backgrounds`;
      if (!fileIo.accessSync(directory)) { fileIo.mkdirSync(directory, true); }
      // 保留原扩展名：`Image()` 按扩展名判解码器，存成 `.img` 会解不出来。
      const suffix = uri.substring(uri.lastIndexOf('.') === -1 ? uri.length : uri.lastIndexOf('.')).toLowerCase();
      const extension = suffix.length > 1 && suffix.length <= 6 ? suffix : '.png';
      const target = `${directory}/${isLarge ? 'large' : 'item'}-${isNight ? 'night' : 'day'}-${Date.now()}${extension}`;
      const source = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
      try {
        fileIo.copyFileSync(source.fd, target);
        if (fileIo.statSync(target).size <= 0) { throw new Error('所选背景图文件为空'); }
      } finally {
        fileIo.closeSync(source);
      }
      if (isLarge) {
        const previous = isNight ? this.themeLargeContainerBackgroundDark : this.themeLargeContainerBackgroundLight;
        removeBakedBackgrounds(previous);
        if (isNight) { this.themeLargeContainerBackgroundDark = target; } else { this.themeLargeContainerBackgroundLight = target; }
      } else {
        const previous = isNight ? this.themeItemBackgroundDark : this.themeItemBackgroundLight;
        removeBakedBackgrounds(previous);
        if (isNight) { this.themeItemBackgroundDark = target; } else { this.themeItemBackgroundLight = target; }
      }
      this.publishThemeCardStyle();
      await this.saveThemeSettings(context);
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '选择背景图失败');
    }
  }

  /**
   * 恢复默认主题配置。上游 `ThemeConfigViewModel.kt:205-240 resetDefaults()`。
   *
   * 上游重置的是整份 `AppShellSettings` + `CoverSettings` + `ThemeSettings`，
   * 并删掉背景图/导航图标/应用字体文件；本地这三类里已落地的只有主题设置这几项，
   * 所以只重置它们——不碰书架、阅读设置与护眼（上游的 `ThemeSettings()` 也把
   * `eyeProtection*` 归零，但那属于阅读配置，本地按 READER-CONFIG 的既有口径保留）。
   */
  private resetThemeDefaults(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('恢复默认配置失败，请重试');
      return;
    }
    this.themeContainerOpacity = CONTAINER_OPACITY_DEFAULT;
    this.themeDisableGroupCorner = false;
    this.themeOverrideCardCorner = false;
    this.themeCardCornerRadius = CARD_RADIUS_DEFAULT;
    this.themeOverrideCardBorder = false;
    this.themeCardBorderWidth = CARD_BORDER_WIDTH_DEFAULT;
    this.themeCardBorderColorDay = '';
    this.themeCardBorderColorNight = '';
    this.themeEnableItemDivider = false;
    this.themeItemDividerWidth = DIVIDER_WIDTH_DEFAULT;
    this.themeItemDividerLength = DIVIDER_LENGTH_DEFAULT;
    this.themeItemDividerColor = '';
    this.themeEnableContainerBackgroundImage = false;
    this.themeAppColumnBackgroundOpacity = 100;
    this.themeGlassCardBackgroundOpacity = 100;
    this.themeLargeContainerBackgroundLight = '';
    this.themeLargeContainerBackgroundDark = '';
    this.themeItemBackgroundLight = '';
    this.themeItemBackgroundDark = '';
    this.themeFontScale = FONT_SCALE_DEFAULT;
    this.themeShowStatusBar = true;
    this.themeSwipeAnimation = true;
    this.bookInfoFollowCoverColor = true;
    this.bookInfoNetworkCoverBackground = 'on';
    this.bookInfoDefaultCoverBackground = 'on';
    this.bookInfoAuthorSearchFallback = false;
    this.themePureBlack = false;
    this.themeBackgroundImage = '';
    this.themeBackgroundImageNight = '';
    this.themeBackgroundBlur = 0;
    this.themeBackgroundNightBlur = 0;
    this.themeShowHome = true;
    this.themeShowDiscovery = true;
    this.themeShowRss = true;
    this.themeDefaultHomePage = DEFAULT_HOME_PAGE_DEFAULT;
    this.themeMainNavigationOrder = MAIN_NAVIGATION_ORDER_DEFAULT;
    this.themeLabelVisibilityMode = LABEL_VISIBILITY_DEFAULT;
    this.themeTabletInterface = TABLET_INTERFACE_DEFAULT;
    this.themeMultiPaneMode = MULTI_PANE_DEFAULT;
    this.themePredictiveBack = true;
    this.themeReaderSharedElement = true;
    this.themeEnableBlur = false;
    this.themeEnableProgressiveBlur = false;
    this.themeUseFlexibleTopAppBar = true;
    this.themeTopBarButtonStyle = TOP_BAR_BUTTON_STYLE_DEFAULT;
    this.themeMergeTopBarActions = false;
    this.themeShowBottomView = true;
    this.themeUseFloatingBottomBar = false;
    this.themeUseFloatingBottomBarLiquidGlass = false;
    this.themeBottomBarLensRadius = BOTTOM_BAR_LENS_RADIUS_DEFAULT;
    this.themeTopBarBlurRadius = TOP_BAR_BLUR_RADIUS_DEFAULT;
    this.themeBottomBarBlurRadius = BOTTOM_BAR_BLUR_RADIUS_DEFAULT;
    this.themeTopBarBlurAlpha = TOP_BAR_BLUR_ALPHA_DEFAULT;
    this.themeBottomBarBlurAlpha = BOTTOM_BAR_BLUR_ALPHA_DEFAULT;
    this.themeTopBarOpacity = TOP_BAR_OPACITY_DEFAULT;
    this.themeBottomBarOpacity = BOTTOM_BAR_OPACITY_DEFAULT;
    this.themeAppFontPath = '';
    // 上游 resetDefaults() 会连导航图标文件一起删（ThemeConfigViewModel.kt:205-240），
    // 这里先把十个槽位清空，再按「已无引用」清目录，顺序不能反：先删文件会让槽位指向不存在的路径。
    this.themeNavIconHome = '';
    this.themeNavIconBookshelf = '';
    this.themeNavIconExplore = '';
    this.themeNavIconRss = '';
    this.themeNavIconMy = '';
    this.themeNavIconHomeSelected = '';
    this.themeNavIconBookshelfSelected = '';
    this.themeNavIconExploreSelected = '';
    this.themeNavIconRssSelected = '';
    this.themeNavIconMySelected = '';
    NavIconLibrary.pruneAll(context, []);
    // 上游 resetDefaults() 会把 launcherIcon 重置成 "ic_launcher" 并立刻
    // ChangeLauncherIcon（ThemeConfigViewModel.kt:237），这里等价成「恢复系统默认图标」。
    // 只有原本用过自定义图标时才调系统接口：否则系统会返回「无动态图标数据」这类噪音提示。
    const previousLauncherIconId = this.themeLauncherIconId;
    this.themeLauncherIconId = '';
    if (previousLauncherIconId.length > 0) {
      disableLauncherIcon().then((failure: string) => {
        if (failure.length > 0) { this.showUnavailableAction(failure); }
      }).catch(() => {});
    }
    this.themeCustomColors = defaultCustomThemeSnapshot();
    this.applyThemeFontScale(context);
    this.applyThemeStatusBar(context);
    // 上游 `ThemeConfigViewModel.kt:236`：`resetDefaults()` 里除了 `ApplyDayNight`
    // 还会 `_effects.tryEmit(ThemeConfigEffect.NotifyMain)`，由
    // `ThemeConfigRouteScreen.kt:93` 发 `NOTIFY_MAIN` → `BaseComposeActivity.setupSystemBar()`。
    // 本地与 `selectThemeShowStatusBar` 同一条通道，避免「重置」与「单项改」走两条路。
    EventBus.post(NOTIFY_MAIN, true);
    this.publishThemeCardStyle();
    this.saveThemeSettings(context).then(() => {
      this.showUnavailableAction('已恢复默认主题配置');
    }).catch(() => {
      this.showUnavailableAction('恢复默认配置失败，请重试');
    });
  }

  /**
   * 应用主题模式：写全局状态 + 落盘 + 通知系统换资源目录。
   *
   * 对齐上游 `App.kt:194-203` 的注释——`themeMode` 是日夜的唯一来源，
   * 主题设置页、阅读页快捷按钮、首次启动向导三处都走这一个入口。
   */
  private async applyThemeMode(context: Context, themeMode: string, paletteIndex: number, persist: boolean): Promise<void> {
    this.themeMode = themeMode;
    this.themePaletteIndex = paletteIndex;
    this.readerNightMode = ThemeModeResolver.isDarkTheme(themeMode, ThemeModeResolver.isSystemDark(context));
    ThemeModeResolver.apply(context, themeMode);
    // 配色跟着日夜走：同一套调色板的日间/夜间色值不同，所以放在 `ThemeModeResolver.apply` 之后广播。
    // 对齐上游 `ThemeEngine.getColorScheme(context, mode, darkTheme, ...)` 每次换肤都现算一套。
    // 调色板序号为 12（自定义）时改用用户手选的 6 个颜色，判断顺序见 `resolveCustomPaletteColors`。
    const normalizedIndex = normalizePaletteIndex(paletteIndex);
    const isDarkNow = this.readerNightMode;
    // 全屏布局下状态栏底色恒透明（见 EntryAbility.applySystemBar），但图标深浅不会跟着换：
    // 浅色主题仍留白字会糊在浅底上看不见，所以每次换肤都重设一次。
    this.syncSystemBarContentColor();
    // 启动窗口底色也跟主题走（上游 `?attr/colorSurface` 是 DayNight 资源），
    // 换肤后同步一次，下次冷启动才不会闪回另一套底色。
    applyStartWindowBackgroundColor(isDarkNow);
    const customColors = normalizedIndex === 12
      ? resolveCustomPaletteColors(this.themeCustomColors, isDarkNow,
        resolvePaletteColors(normalizedIndex, isDarkNow))
      : undefined;
    applyThemeColors(context, normalizedIndex, themeMode, customColors);
    // 真值已广播进 AppStorage：根背景从系统资源色切回主题色（见 build 里的三层取值）。
    this.themeColorsReady = true;
    // 日夜一变，卡片边框色就要按 baseCardBorderColor(Night) 重选，所以顺带刷新一次。
    this.publishThemeCardStyle();
    this.publishTopBottomBarStyle();
    if (!persist) {
      return;
    }
    try {
      await this.saveThemeSettings(context);
    } catch (_) {
      this.showUnavailableAction('主题设置保存失败，请重试');
    }
  }

  /**
   * 把当前主题状态整份落盘。
   *
   * 上游 `AppShellSettings` 是一个整体对象、一次写全（`FeatureSettingsRepositories.kt:321-327`
   * 的 `toPrefMap()`），所以这里也整份写，避免「只写 themeMode、字号与两个开关丢」。
   */
  private async saveThemeSettings(context: Context): Promise<void> {
    const themeBase = appContainer().themeSettings.currentSettings();
    await appContainer().themeSettings.save(context, {
      themeMode: this.themeMode,
      useMiuixMonet: themeBase.useMiuixMonet,
      customMode: themeBase.customMode,
      bookInfoInputColor: themeBase.bookInfoInputColor,
      paletteIndex: this.themePaletteIndex,
      fontScale: this.themeFontScale,
      showStatusBar: this.themeShowStatusBar,
      swipeAnimation: this.themeSwipeAnimation,
      bookInfoFollowCoverColor: this.bookInfoFollowCoverColor,
      bookInfoNetworkCoverBackground: this.bookInfoNetworkCoverBackground,
      bookInfoDefaultCoverBackground: this.bookInfoDefaultCoverBackground,
      bookInfoAuthorSearchFallback: this.bookInfoAuthorSearchFallback,
      containerOpacity: this.themeContainerOpacity,
      disableSplicedColumnGroupCornerRadius: this.themeDisableGroupCorner,
      overrideBaseCardCornerRadius: this.themeOverrideCardCorner,
      baseCardCornerRadius: this.themeCardCornerRadius,
      overrideBaseCardBorder: this.themeOverrideCardBorder,
      baseCardBorderWidth: this.themeCardBorderWidth,
      baseCardBorderColorDay: this.themeCardBorderColorDay,
      baseCardBorderColorNight: this.themeCardBorderColorNight,
      enableItemDivider: this.themeEnableItemDivider,
      itemDividerWidth: this.themeItemDividerWidth,
      itemDividerLength: this.themeItemDividerLength,
      itemDividerColor: this.themeItemDividerColor,
      enableContainerBackgroundImage: this.themeEnableContainerBackgroundImage,
      appColumnBackgroundOpacity: this.themeAppColumnBackgroundOpacity,
      glassCardBackgroundOpacity: this.themeGlassCardBackgroundOpacity,
      largeContainerBackgroundImageLight: this.themeLargeContainerBackgroundLight,
      largeContainerBackgroundImageDark: this.themeLargeContainerBackgroundDark,
      itemBackgroundImageLight: this.themeItemBackgroundLight,
      itemBackgroundImageDark: this.themeItemBackgroundDark,
      pureBlack: this.themePureBlack,
      backgroundImage: this.themeBackgroundImage,
      backgroundImageNight: this.themeBackgroundImageNight,
      backgroundImageBlurring: this.themeBackgroundBlur,
      backgroundImageNightBlurring: this.themeBackgroundNightBlur,
      showHome: this.themeShowHome,
      showDiscovery: this.themeShowDiscovery,
      showRss: this.themeShowRss,
      defaultHomePage: this.themeDefaultHomePage,
      mainNavigationOrder: this.themeMainNavigationOrder,
      labelVisibilityMode: this.themeLabelVisibilityMode,
      tabletInterface: this.themeTabletInterface,
      multiPaneMode: this.themeMultiPaneMode,
      predictiveBack: this.themePredictiveBack,
      readerSharedElement: this.themeReaderSharedElement,
      enableBlur: this.themeEnableBlur,
      enableProgressiveBlur: this.themeEnableProgressiveBlur,
      useFlexibleTopAppBar: this.themeUseFlexibleTopAppBar,
      topBarButtonStyle: this.themeTopBarButtonStyle,
      mergeTopBarActions: this.themeMergeTopBarActions,
      showBottomView: this.themeShowBottomView,
      useFloatingBottomBar: this.themeUseFloatingBottomBar,
      useFloatingBottomBarLiquidGlass: this.themeUseFloatingBottomBarLiquidGlass,
      bottomBarLensRadius: this.themeBottomBarLensRadius,
      topBarBlurRadius: this.themeTopBarBlurRadius,
      bottomBarBlurRadius: this.themeBottomBarBlurRadius,
      topBarBlurAlpha: this.themeTopBarBlurAlpha,
      bottomBarBlurAlpha: this.themeBottomBarBlurAlpha,
      topBarOpacity: this.themeTopBarOpacity,
      bottomBarOpacity: this.themeBottomBarOpacity,
      appFontPath: this.themeAppFontPath,
      navIconHome: this.themeNavIconHome,
      navIconBookshelf: this.themeNavIconBookshelf,
      navIconExplore: this.themeNavIconExplore,
      navIconRss: this.themeNavIconRss,
      navIconMy: this.themeNavIconMy,
      navIconHomeSelected: this.themeNavIconHomeSelected,
      navIconBookshelfSelected: this.themeNavIconBookshelfSelected,
      navIconExploreSelected: this.themeNavIconExploreSelected,
      navIconRssSelected: this.themeNavIconRssSelected,
      navIconMySelected: this.themeNavIconMySelected,
      launcherIconId: this.themeLauncherIconId,
      customTheme: this.themeCustomColors
    });
  }

  /** 当前卡片外观快照，供 `ThemeCardStyle` 的解析函数使用。 */
  private themeCardStyleSnapshot(): ThemeCardStyleSnapshot {
    return {
      containerOpacity: this.themeContainerOpacity,
      disableSplicedColumnGroupCornerRadius: this.themeDisableGroupCorner,
      overrideBaseCardCornerRadius: this.themeOverrideCardCorner,
      baseCardCornerRadius: this.themeCardCornerRadius,
      overrideBaseCardBorder: this.themeOverrideCardBorder,
      baseCardBorderWidth: this.themeCardBorderWidth,
      baseCardBorderColorDay: this.themeCardBorderColorDay,
      baseCardBorderColorNight: this.themeCardBorderColorNight,
      enableItemDivider: this.themeEnableItemDivider,
      itemDividerWidth: this.themeItemDividerWidth,
      itemDividerLength: this.themeItemDividerLength,
      itemDividerColor: this.themeItemDividerColor
    };
  }

  /** 容器背景图的原图路径（未套透明度），按日夜选。 */
  private themeContainerBackgroundRawSource(): string {
    if (!this.themeEnableContainerBackgroundImage) { return ''; }
    const isDark = this.themeMode === THEME_MODE_DARK;
    return isDark ? this.themeLargeContainerBackgroundDark : this.themeLargeContainerBackgroundLight;
  }

  /** 项目背景图的原图路径（未套透明度），按日夜选。 */
  private themeItemBackgroundRawSource(): string {
    if (!this.themeEnableContainerBackgroundImage) { return ''; }
    const isDark = this.themeMode === THEME_MODE_DARK;
    return isDark ? this.themeItemBackgroundDark : this.themeItemBackgroundLight;
  }

  /**
   * 把两个透明度烘焙进背景图副本，再广播路径。
   *
   * ArkUI 的 `backgroundImage()` 没有 alpha 参数（`common.d.ts:16976-17012` 的
   * `BackgroundImageOptions` 只有 `syncLoad`/`repeat`），上游的 `paint(alpha=)`
   * （`AppContainerBackground.kt:61-70`）没有等价入口，所以改成「生成一份半透明副本，
   * 消费点仍拿路径」。30 个消费点因此一个字都不用改。
   *
   * 透明度是 100 时 `bakeBackgroundAlpha` 直接返回原图，不产生任何副本文件。
   */
  private refreshThemeBackgroundPaths(): void {
    const containerRaw = this.themeContainerBackgroundRawSource();
    const itemRaw = this.themeItemBackgroundRawSource();
    bakeBackgroundAlpha(containerRaw, this.themeAppColumnBackgroundOpacity)
      .then((baked: string) => {
        if (this.themeContainerBackgroundRawSource() === containerRaw) {
          AppStorage.setOrCreate('themeContainerBackground', baked);
        }
      })
      .catch((error: Error) => {
        console.warn(`[Index] 容器背景图透明度烘焙失败: ${error.message}`);
      });
    bakeBackgroundAlpha(itemRaw, this.themeGlassCardBackgroundOpacity)
      .then((baked: string) => {
        if (this.themeItemBackgroundRawSource() === itemRaw) {
          AppStorage.setOrCreate('themeItemBackground', baked);
        }
      })
      .catch((error: Error) => {
        console.warn(`[Index] 项目背景图透明度烘焙失败: ${error.message}`);
      });
  }

  /**
   * 把解析后的卡片外观写进 `AppStorage`，供二十多个设置卡片组件用 `@StorageProp` 读取。
   *
   * 上游是 CompositionLocal（`LocalAppUiConfiguration.current.theme`）随处可取；
   * ArkUI 没有等价物，`AppStorage` 是最接近的全局可观察通道，且改动会触发所有
   * `@StorageProp` 组件重渲染——这正是「调滑块，全 App 卡片立刻变」需要的行为。
   */
  private publishThemeCardStyle(): void {
    const snapshot = this.themeCardStyleSnapshot();
    // 完整快照供阅读域等非 Index 组件通过 @StorageProp('themeCardStyleSnapshot') 读回，
    // 以响应「覆盖卡片圆角」开关；每次广播新对象，引用变化会触发订阅组件重渲染。
    AppStorage.setOrCreate('themeCardStyleSnapshot', snapshot);
    const context = this.getUIContext().getHostContext();
    const isDark = context === undefined ? false
      : ThemeModeResolver.isDarkTheme(this.themeMode, ThemeModeResolver.isSystemDark(context));
    // 分组卡片圆角（设置页 UiSection，上游 SplicedColumnGroup）单独广播：只有它看
    // disableSplicedColumnGroupCornerRadius；普通卡片圆角不看该开关（上游 BaseCard 语义）。
    // 分离两键后，「关闭设置分组圆角」只压分组卡片，不再误伤全 App 普通卡片。
    AppStorage.setOrCreate('themeGroupRadius', resolveGroupCornerRadius(snapshot));
    AppStorage.setOrCreate('themeCardRadius', resolveCardCornerRadius(snapshot, CARD_RADIUS_DEFAULT));
    AppStorage.setOrCreate('themeCardBorderWidth', resolveCardBorderWidth(snapshot, 0));
    AppStorage.setOrCreate('themeCardBorderColor', resolveCardBorderColor(snapshot, isDark));
    // 两个「覆盖开关」单独广播：`themeCardRadius` / `themeCardBorderWidth` 已经是解析后的值，
    // 页面拿不到「覆盖有没有打开」，就无法还原上游 `NormalCard(cornerRadius = 8.dp)` 的语义
    // ——未覆盖时用调用点自己写的 8，覆盖时才用全局值（GlassCard.kt:78-92）。
    AppStorage.setOrCreate('themeCardOverride', snapshot.overrideBaseCardCornerRadius);
    AppStorage.setOrCreate('themeCardBorderOverride', snapshot.overrideBaseCardBorder);
    AppStorage.setOrCreate('themeCardBackground', resolveCardBackgroundColor(snapshot, isDark));
    AppStorage.setOrCreate('themeDividerWidth', resolveDividerWidth(snapshot));
    AppStorage.setOrCreate('themeDividerLength', resolveDividerLength(snapshot));
    AppStorage.setOrCreate('themeDividerColor', resolveDividerColor(snapshot));
    // 先同步广播原图路径（保证换图立刻生效、不闪空），再异步换成烘焙好的副本。
    AppStorage.setOrCreate('themeContainerBackground', this.themeContainerBackgroundRawSource());
    AppStorage.setOrCreate('themeItemBackground', this.themeItemBackgroundRawSource());
    this.refreshThemeBackgroundPaths();
    // 上游 `AppContainerBackground.kt:61-64` 把两个字段当背景图绘制的 alpha 用（0..100 → 0..1）。
    AppStorage.setOrCreate('themeContainerBackgroundOpacity', this.themeAppColumnBackgroundOpacity);
    AppStorage.setOrCreate('themeItemBackgroundOpacity', this.themeGlassCardBackgroundOpacity);
    // 纯黑只在深色下生效，对齐上游 `ThemeEngine.kt:132-146 applyAmoledIfNeeded` 的 `darkTheme && isAmoled`。
    AppStorage.setOrCreate('themePureBlack', isDark && this.themePureBlack);
    // 全 App 背景图：页面底色要让位给根 Stack 里的背景图，否则各页自己的不透明底色会把图盖住。
    AppStorage.setOrCreate('themeAppBackground', this.appBackgroundSource());
  }

  /** 主题设置页「界面颜色跟随封面取色」回调。上游 `ThemeConfigScreen.kt:399` 的 `BookInfoFollowCoverColor`。 */
  /**
   * 外观页「无关联规则时按作者搜索」开关回调。值真落盘并随备份走；
   * 消费方（书源搜索作者）待书源排期，见 docs/PROJECT.md。
   */
  private selectBookInfoAuthorSearchFallback(context: Context, enabled: boolean): void {
    this.bookInfoAuthorSearchFallback = enabled;
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('作者搜索回退设置保存失败，请重试');
    });
  }

  private selectBookInfoFollowCoverColor(context: Context, enabled: boolean): void {
    this.bookInfoFollowCoverColor = enabled;
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('封面取色设置保存失败，请重试');
    });
  }

  /**
   * 主题设置页「网络封面背景设置 / 默认封面背景设置」回调。
   *
   * 上游 `ThemeConfigScreen.kt:407` 与 `:416` 是同一组下拉（`off`/`on`/`off_for_default`），
   * `isDefaultCover` 区分写哪个键。
   */
  private selectBookInfoCoverBackground(context: Context, isDefaultCover: boolean, value: string): void {
    const normalized = normalizeBookInfoBackground(value);
    if (isDefaultCover) {
      this.bookInfoDefaultCoverBackground = normalized;
    } else {
      this.bookInfoNetworkCoverBackground = normalized;
    }
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('封面背景设置保存失败，请重试');
    });
  }

  /**
   * 应用全局字体缩放。
   *
   * 上游口径 `ui/theme/AppDensity.kt:13-14 resolveAppFontScale`：把 8..16 的整数设置除以 10
   * 得到 0.8..1.6 的比例，越界时回落到系统字体缩放。这里只做前半段——本地滑块本身就夹在
   * 8..16，所以直接除以 10；`setFontSizeScale` 由系统负责与用户系统字号上限取小。
   */
  /**
   * 选择应用字体文件。
   *
   * 上游 `ThemeConfigViewModel.kt:555-582` 选完文件后复制到 `filesDir/fonts/app_font*`，
   * 再把路径写进 `ThemeSettings.appFontPath`；本地同样复制进 `filesDir/fonts/`，
   * 避免文档选择器的 URI 授权过期后字体失效。
   */
  private async pickThemeAppFont(context: Context): Promise<void> {
    try {
      const options = new picker.DocumentSelectOptions();
      options.fileSuffixFilters = ['字体|.ttf', '字体|.otf', '字体|.ttc'];
      options.maxSelectNumber = 1;
      const uris = await new picker.DocumentViewPicker(context).select(options);
      const uri = uris[0];
      if (uri === undefined) { return; }
      const directory = `${context.filesDir}/fonts`;
      if (!fileIo.accessSync(directory)) { fileIo.mkdirSync(directory, true); }
      const suffix = uri.substring(uri.lastIndexOf('.') === -1 ? uri.length : uri.lastIndexOf('.')).toLowerCase();
      const extension = suffix.length > 1 && suffix.length <= 5 ? suffix : '.ttf';
      const target = `${directory}/app_font_${Date.now()}${extension}`;
      const source = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
      try {
        fileIo.copyFileSync(source.fd, target);
        if (fileIo.statSync(target).size <= 0) { throw new Error('所选字体文件为空'); }
      } finally {
        fileIo.closeSync(source);
      }
      this.themeAppFontPath = normalizeAppFontPath(target);
      this.pruneThemeAppFonts(directory, target);
      this.applyThemeAppFont();
      await this.saveThemeSettings(context);
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '选择字体失败');
    }
  }

  /**
   * 选中「已导入」的字体文件。
   *
   * 上游 `ThemeConfigViewModel.kt:555-582` 的 `setAppFont(fileDoc)` 会把选中的字体复制成
   * `app_font_<内容摘要>.<ext>` 再写路径；本地字体网格里的条目已经是 `filesDir/fonts/` 下的
   * 副本（`data/AppFontLibrary.ets` 导入时按内容摘要命名），所以这里直接落路径、清掉其余副本。
   */
  private selectThemeAppFont(context: Context, path: string): void {
    try {
      const normalized = normalizeAppFontPath(path);
      if (normalized.length === 0) { return; }
      this.themeAppFontPath = normalized;
      this.pruneThemeAppFonts(`${context.filesDir}/fonts`, normalized);
      this.applyThemeAppFont();
      this.saveThemeSettings(context).catch(() => {});
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '设置字体失败');
    }
  }

  /**
   * 写回字体文件夹偏好（上游 `ReadSettings.fontFolder`）。
   *
   * 上游存的是 SAF tree URI，本地存文档选择器给的 URI，两者都只在授权有效期内可用；
   * 读取失败由 `data/AppFontLibrary.ets` 的 `readFolder` 报 `Unreadable`，面板会提示重选。
   */
  private changeReaderFontFolder(context: Context, path: string): void {
    this.readerFontFolder = path;
    const snapshot = this.getCurrentReaderSettingsSnapshot();
    appContainer().readerSettings.save(context, snapshot).catch(() => {});
  }

  /** 槽位名 → 当前路径，写回用。 */
  private themeNavIconPathOf(slot: string): string {
    if (slot === 'home') { return this.themeNavIconHome; }
    if (slot === 'bookshelf') { return this.themeNavIconBookshelf; }
    if (slot === 'explore') { return this.themeNavIconExplore; }
    if (slot === 'rss') { return this.themeNavIconRss; }
    if (slot === 'my') { return this.themeNavIconMy; }
    if (slot === 'homeSelected') { return this.themeNavIconHomeSelected; }
    if (slot === 'bookshelfSelected') { return this.themeNavIconBookshelfSelected; }
    if (slot === 'exploreSelected') { return this.themeNavIconExploreSelected; }
    if (slot === 'rssSelected') { return this.themeNavIconRssSelected; }
    if (slot === 'mySelected') { return this.themeNavIconMySelected; }
    return '';
  }

  /** 十个槽位当前路径，清理旧文件时判断是否还被别人引用。 */
  private themeNavIconAllPaths(): string[] {
    const paths: string[] = [];
    paths.push(this.themeNavIconHome);
    paths.push(this.themeNavIconBookshelf);
    paths.push(this.themeNavIconExplore);
    paths.push(this.themeNavIconRss);
    paths.push(this.themeNavIconMy);
    paths.push(this.themeNavIconHomeSelected);
    paths.push(this.themeNavIconBookshelfSelected);
    paths.push(this.themeNavIconExploreSelected);
    paths.push(this.themeNavIconRssSelected);
    paths.push(this.themeNavIconMySelected);
    return paths;
  }

  /** 把某个槽位设成新路径；未识别的槽位名直接忽略。 */
  private assignThemeNavIcon(slot: string, path: string): void {
    if (slot === 'home') { this.themeNavIconHome = path; }
    else if (slot === 'bookshelf') { this.themeNavIconBookshelf = path; }
    else if (slot === 'explore') { this.themeNavIconExplore = path; }
    else if (slot === 'rss') { this.themeNavIconRss = path; }
    else if (slot === 'my') { this.themeNavIconMy = path; }
    else if (slot === 'homeSelected') { this.themeNavIconHomeSelected = path; }
    else if (slot === 'bookshelfSelected') { this.themeNavIconBookshelfSelected = path; }
    else if (slot === 'exploreSelected') { this.themeNavIconExploreSelected = path; }
    else if (slot === 'rssSelected') { this.themeNavIconRssSelected = path; }
    else if (slot === 'mySelected') { this.themeNavIconMySelected = path; }
  }

  /**
   * 换某个槽位的图标。
   *
   * 对齐上游 `ThemeConfigViewModel.kt:334-415 selectNavigationIcon()`：写入新路径后，
   * 旧文件只有在不再被任何槽位引用时才删（图标按内容摘要命名，多槽位可能共享同一张图）。
   */
  private selectThemeNavIcon(context: Context, slot: string, path: string): void {
    try {
      if (path.length === 0) { return; }
      const oldPath = this.themeNavIconPathOf(slot);
      this.assignThemeNavIcon(slot, path);
      NavIconLibrary.pruneReplaced(context, this.themeNavIconAllPaths(), oldPath, path);
      this.saveThemeSettings(context).catch(() => {});
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '设置导航图标失败');
    }
  }

  /** 清空某个槽位，并清掉不再被引用的图标文件。 */
  private clearThemeNavIcon(context: Context, slot: string): void {
    try {
      const oldPath = this.themeNavIconPathOf(slot);
      this.assignThemeNavIcon(slot, '');
      NavIconLibrary.pruneReplaced(context, this.themeNavIconAllPaths(), oldPath, '');
      this.saveThemeSettings(context).catch(() => {});
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '清除导航图标失败');
    }
  }

  /**
   * 切换桌面图标。
   *
   * 上游 `ThemeConfigViewModel.kt:331` 写 `appShellSettingsGateway.update { it.copy(launcherIcon = value) }`
   * 后由 `ChangeLauncherIcon` 副作用调 `LauncherIconHelp.changeIcon()` 真正切组件；
   * 本地同样先落盘再调用，落盘失败时把内存值回滚，避免下次冷启动重放一个没生效的 id。
   */
  private selectThemeLauncherIcon(context: Context, iconId: string): void {
    const previous = this.themeLauncherIconId;
    this.themeLauncherIconId = iconId;
    this.saveThemeSettings(context).catch(() => {
      this.themeLauncherIconId = previous;
      this.showUnavailableAction('桌面图标设置保存失败，请重试');
    });
  }

  /**
   * 冷启动/恢复备份后按已存的 id 重新应用一次桌面图标。
   *
   * 上游 `Restore.kt:394` 在恢复流程里调 `LauncherIconHelp.changeIcon(getPrefString(PreferKey.launcherIcon))`；
   * 鸿蒙的动态图标由系统记住，但用户换机、清除应用数据或系统回收后会回到默认，
   * 所以每次启动都重放一次，与上游同一语义。
   */
  private applyThemeLauncherIcon(): void {
    const iconId = this.themeLauncherIconId;
    if (iconId.length === 0) { return; }
    selectLauncherIcon(iconId).then((failure: string) => {
      if (failure.length > 0) { this.showUnavailableAction(failure); }
    }).catch(() => {});
  }

  /** 清空自定义字体，回落到系统默认字体。 */
  private clearThemeAppFont(context: Context): void {
    this.themeAppFontPath = '';
    // 对齐上游 `ThemeConfigViewModel.kt:589 clearAppFont()`：清空路径后一并清掉私有目录里的字体副本。
    this.pruneThemeAppFonts(`${context.filesDir}/fonts`, '');
    this.applyThemeAppFont();
    this.saveThemeSettings(context).catch(() => {
      this.showUnavailableAction('清除字体失败，请重试');
    });
  }

  /** 只保留当前字体副本，对齐上游 `pruneCopiedFonts()`（只删 `app_font` 前缀）。 */
  private pruneThemeAppFonts(directory: string, keep: string): void {
    try {
      const names = fileIo.listFileSync(directory);
      for (let index = 0; index < names.length; index++) {
        const name = names[index];
        if (!name.startsWith('app_font')) { continue; }
        const full = `${directory}/${name}`;
        if (full === keep) { continue; }
        try { fileIo.unlinkSync(full); } catch (_) { }
      }
    } catch (_) {
    }
  }

  private applyThemeFontScale(context: Context): void {
    try {
      const scale = this.themeFontScale / 10;
      context.getApplicationContext().setFontSizeScale(scale);
    } catch (_) {
    }
    this.applyThemeAppFont();
  }

  /**
   * 应用自定义字体族。
   *
   * 上游把 `appFontPath` 交给 `base/AppContextWrapper.kt` 的 `applyFont()` 改写 `Configuration`；
   * ArkUI 的等价链路是 `UIContext.getFont().registerFont({ familyName, familySrc })` 注册，
   * 再 `ApplicationContext.setFont(familyName)` 让全局默认字体换成它。
   * 清空字体时把族名设回空串，系统回落到默认字体。
   */
  private applyThemeAppFont(): void {
    const path = this.themeAppFontPath;
    if (path.length === 0) {
      try {
        const context = this.getUIContext().getHostContext();
        if (context !== undefined) {
          context.getApplicationContext().setFont('');
        }
      } catch (_) {
      }
      return;
    }
    try {
      this.getUIContext().getFont().registerFont({
        familyName: APP_FONT_FAMILY,
        familySrc: `file://${path}`
      });
      const context = this.getUIContext().getHostContext();
      if (context !== undefined) {
        context.getApplicationContext().setFont(APP_FONT_FAMILY);
      }
    } catch (_) {
    }
  }

  /**
   * 应用状态栏显隐。
   *
   * 上游 `base/BaseComposeActivity.kt:151` 调 `utils/ActivityExtensions.kt:153 toggleSystemBar(show)`，
   * 内部是 `WindowInsetsControllerCompat.show/hide(systemBars())`。ArkUI 的等价物是
   * `window.Window.setWindowSystemBarEnable(['status'])` / `setWindowSystemBarEnable([])`。
   */
  private applyThemeStatusBar(context: Context): void {
    try {
      window.getLastWindow(context).then((win) => {
        win.setSpecificSystemBarEnabled('status', this.themeShowStatusBar, false).catch(() => {});
      }).catch(() => {});
    } catch (_) {
    }
  }

  private async finishOnboarding(themeMode: number, paletteIndex: number): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法保存首次启动设置，请重试');
      return;
    }
    try {
      await appContainer().onboarding.complete(context, themeMode, paletteIndex);
      this.onboardingComplete = true;
      // 向导里选的深色模式要立刻生效并接进全局状态（上游 OnboardingViewModel.kt:120-123
      // 的 SetThemeMode 也是当场写 appShellSettingsGateway，不是只记下来）。
      await this.applyThemeMode(context, appContainer().themeSettings.fromModeNumber(themeMode), paletteIndex, true);
    } catch (_) {
      this.showUnavailableAction('设置保存失败，请重试完成向导');
    }
  }

  /**
   * 向导第 2 页把三个 WebDAV 输入写进配置，对齐上游 `OnboardingViewModel.saveWebDavConfig()`：
   * `backupSettingsGateway.update { copy(webDavUrl, webDavAccount, webDavPassword) }`。
   * 上游这里不 trim、不校验，保存与测试是两个独立动作。
   */
  private async persistOnboardingWebDav(context: Context): Promise<void> {
    const next: WebDavSettings = cloneWebDavSettings(this.webDavSettings);
    next.url = this.onboardingWebDavUrl;
    next.account = this.onboardingWebDavAccount;
    next.password = this.onboardingWebDavPassword;
    this.webDavSettings = next;
    await WebDavConfigStore.save(context, next);
  }

  /**
   * 「保存」按钮，对齐上游 `OnboardingViewModel.SaveAndTestWebDav`：
   * 先 `saveWebDavConfig()`，再 `runCatching { test() }` —— 测试失败只提示，不回滚已保存的配置。
   */
  private async saveAndTestOnboardingWebDav(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    try {
      await this.persistOnboardingWebDav(context);
    } catch (error) {
      this.showUnavailableAction(`WebDAV 设置保存失败：${error instanceof Error ? error.message : String(error)}`);
      return;
    }
    try {
      const result = await WebDavSync.test(context);
      this.showUnavailableAction(result.ok ? 'WebDav 配置正确' : 'WebDav 配置错误');
    } catch (error) {
      // 上游 `onboarding_webdav_test_error`（strings.xml:1886）：「WebDavError\n%1$s」。
      this.showUnavailableAction(`WebDavError\n${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /**
   * 「恢复」按钮，对齐上游 `OnboardingViewModel.FetchBackups`：
   * 存配置 → `refreshConfig()`（本地每次 `WebDavSync` 调用都重新读配置，无需显式刷新）→
   * `getBackupNames()` → 坚果云超过 700 个时提示上限 → 空列表抛错 → 否则弹选择框。
   * 失败时把文案写进 `onboardingRestoreError`（上游 `onboarding_restore_error_dialog`：
   * 「WebDavError\n%1$s\nWill restore from local backup.」）。
   */
  private async fetchOnboardingBackups(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    this.onboardingBusyText = '加载中…';
    this.onboardingRestoreError = '';
    try {
      await this.persistOnboardingWebDav(context);
      const names = await WebDavSync.listBackups(context);
      // 上游 `AppWebDav.isJianGuoYun`（`help/AppWebDav.kt:109`）：
      // `rootWebDavUrl.startsWith(defaultWebDavUrl, true)`。
      const isJianGuoYun = buildWebDavRootUrl(this.webDavSettings).toLowerCase()
        .startsWith(WEBDAV_DEFAULT_URL.toLowerCase());
      if (isJianGuoYun && names.length > 700) {
        this.showUnavailableAction('坚果云 WebDAV 一次最多列出 700 个文件，已超出上限。');
      }
      if (names.length === 0) {
        throw new Error('WebDAV 上没有找到备份文件');
      }
      this.onboardingBackupNames = names;
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      this.onboardingRestoreError = `WebDavError\n${message}\n将从本地备份恢复。`;
    } finally {
      this.onboardingBusyText = '';
    }
  }

  /**
   * 选中某个远端备份恢复，对齐上游 `OnboardingViewModel.restoreWebDav(name)`：
   * busyText 换成「正在恢复…」，走与设置页同一个带锁恢复入口。
   */
  private async restoreOnboardingBackup(name: string): Promise<void> {
    this.onboardingBackupNames = [];
    this.onboardingBusyText = '正在恢复…';
    try {
      await this.restoreNetwork(name);
    } finally {
      this.onboardingBusyText = '';
    }
  }

  /** 关掉选择框，对齐上游 `DismissBackupSelector`。 */
  private dismissOnboardingBackupSelector(): void {
    this.onboardingBackupNames = [];
  }

  /**
   * 错误框的「确定」：改从本地文件恢复，对齐上游 `RestoreErrorDialog.onConfirm = StartLocalRestore`。
   */
  private async restoreOnboardingLocal(): Promise<void> {
    this.onboardingRestoreError = '';
    this.onboardingBusyText = '正在恢复…';
    try {
      await this.selectLocalBackup();
    } finally {
      this.onboardingBusyText = '';
    }
  }

  /** 关掉错误框，对齐上游 `DismissRestoreError`。 */
  private dismissOnboardingRestoreError(): void {
    this.onboardingRestoreError = '';
  }

  /**
   * 本地密码输入，对齐上游 `OnboardingViewModel.UpdateAppAccessPassword`：
   * `LocalConfig.password = intent.value` —— **每次输入即落盘**，不是等点保存。
   * 同时写本地校验值那一侧，保证「我的 - 隐私」里的访问密码与备份密码一致。
   */
  private async updateOnboardingAppPassword(value: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    this.onboardingAppPassword = value;
    if (context === undefined) { return; }
    try {
      await LocalPasswordStore.save(context, value);
    } catch (error) {
      console.error(`[Index] 保存本地密码失败: ${error}`);
    }
  }

  private async restoreReaderSettings(context: Context): Promise<void> {
    const initialRevision = this.readerSettingsRevision;
    const settings = await appContainer().readerSettings.load(context);
    const infoSettings = this.getReaderInfoSettingsFromSnapshot(settings);
    if (initialRevision === this.readerSettingsRevision) {
      this.readerFontSize = settings.fontSize;
      this.readerParagraphSpacing = settings.paragraphSpacing;
      this.readerLineSpacing = settings.lineSpacing;
      this.readerLetterSpacing = settings.letterSpacing;
      this.readerParagraphIndent = settings.paragraphIndent;
      this.readerTextFont = settings.textFont;
      this.readerTitleFont = settings.titleFont;
      this.readerSystemTypefaces = settings.systemTypefaces;
      this.readerFontFolder = settings.fontFolder;
      this.readerTextItalic = settings.textItalic;
      this.readerTextBold = settings.textBold;
      this.readerTextShadow = settings.textShadow;
      this.readerShadowRadius = settings.shadowRadius;
      this.readerShadowDx = settings.shadowDx;
      this.readerShadowDy = settings.shadowDy;
      this.readerTextShadowColor = settings.textShadowColor;
      this.readerTextShadowColorN = settings.textShadowColorN;
      this.readerUnderline = settings.underline;
      this.readerDottedLine = settings.dottedLine;
      this.readerUnderlineColor = settings.underlineColor;
      this.readerUnderlineColorNight = settings.underlineColorNight;
      this.readerUnderlineHeight = settings.underlineHeight;
      this.readerUnderlinePadding = settings.underlinePadding;
      this.readerUnderlineExtend = settings.underlineExtend;
      this.readerUseUnderline = settings.useUnderline;
      this.readerReadUrlInBrowser = settings.readUrlInBrowser;
      this.readerUseNewTocSheet = settings.useNewTocSheet;
      this.readerOptimizeRender = settings.optimizeRender;
      this.readerThemeGridColumns = settings.themeGridColumns;
      this.readerDottedBase = settings.dottedBase;
      this.readerDottedRatio = settings.dottedRatio;
      this.readerTextFullJustify = settings.textFullJustify;
      this.readerTextBottomJustify = settings.textBottomJustify;
      this.paperIndex = settings.paperIndex;
      this.dayPaperIndex = settings.dayPaperIndex;
      this.nightPaperIndex = settings.nightPaperIndex;
      this.backgroundStyles = copyReaderBackgroundStyles(settings.backgroundStyles);
      // readerNightMode 不再从阅读设置里读：它的唯一来源是全局 themeMode（见 applyThemeMode），
      // 这里只按全局值补一次投影，并据此选定当前纸色。
      this.readerNightMode = ThemeModeResolver.isDarkTheme(this.themeMode,
        ThemeModeResolver.isSystemDark(context));
      this.paperIndex = this.readerNightMode ? this.nightPaperIndex : this.dayPaperIndex;
      this.shareReaderStyleLayout = settings.shareLayout;
      this.showReaderBottomActionText = settings.showBottomActionText;
      this.readerBottomIconStyle = settings.bottomIconStyle;
      this.readerBottomItemsPerRow = settings.bottomItemsPerRow;
      this.readerBottomRowCount = settings.bottomRowCount;
      this.readerBottomActions = settings.bottomActions;
      this.readerTopActions = settings.topActions;
      this.readerProgressBehavior = settings.progressBehavior;
      this.readerReadSliderMode = settings.readSliderMode;
      this.readerPageTouchSlop = settings.pageTouchSlop;
      this.readerLastMarkingStyle = settings.lastMarkingStyle;
      this.readerPaddingSettings = copyReaderPaddingSettings(settings.paddingSettings);
      this.readerScreenOrientation = settings.screenOrientation;
      this.readerKeepLight = settings.keepLight;
      this.readerVolumeKeyPage = settings.volumeKeyPage;
      this.readerVolumeKeyPageOnPlay = settings.volumeKeyPageOnPlay;
      this.readerKeyPageOnLongPress = settings.keyPageOnLongPress;
      this.readerNoAnimScrollPage = settings.noAnimScrollPage;
      this.readerPrevKeys = settings.prevKeys;
      this.readerNextKeys = settings.nextKeys;
      this.readerMouseWheelPage = settings.mouseWheelPage;
      this.readerExpandTextMenu = settings.expandTextMenu;
      this.readerShowSelectMenuIcon = settings.showSelectMenuIcon;
      this.readerTextSelectMenuConfig = settings.textSelectMenuConfig;
    this.readerDoubleHorizontalPage = settings.doubleHorizontalPage;
    this.readerAutoSuggestDayNight = settings.autoSuggestDayNight;
    this.readerDisableReturnKey = settings.disableReturnKey;
    this.readerAutoChangeSource = settings.autoChangeSource;
    this.readerDefaultSourceChangeAll = settings.defaultSourceChangeAll;
    this.readerReadBrightness = settings.readBrightness;
    this.readerShowBrightnessView = settings.showBrightnessView;
    this.readerBrightnessVwPos = settings.brightnessVwPos;
    this.readerBrightnessAuto = settings.brightnessAuto;
    this.readerReadBodyToLh = settings.readBodyToLh;
    this.readerUseZhLayout = settings.useZhLayout;
    this.readerPaddingDisplayCutouts = settings.paddingDisplayCutouts;
    this.readerAdaptSpecialStyle = settings.adaptSpecialStyle;
    this.readerReadMenuBottomCornerRadius = settings.readMenuBottomCornerRadius;
    this.readerReadMenuFloatingBottomBar = settings.readMenuFloatingBottomBar;
    this.readerReadMenuBottomBarBlurMode = settings.readMenuBottomBarBlurMode;
    this.readerReadMenuBottomBarBlurStyle = settings.readMenuBottomBarBlurStyle;
    this.readerReadMenuBottomBarLiquidGlassButtons = settings.readMenuBottomBarLiquidGlassButtons;
    this.readerReadMenuBlurAlpha = settings.readMenuBlurAlpha;
    this.readerReadMenuTopBarTitleCapsule = settings.readMenuTopBarTitleCapsule;
    this.readerTitleBarMode = settings.titleBarMode;
    this.readerTitleBarCompact = settings.titleBarCompact;
    this.readerTitleBarIconStyle = settings.titleBarIconStyle;
    this.readerReadMenuTopBarBlurMode = settings.readMenuTopBarBlurMode;
    this.readerReadMenuTopBarBlurStyle = settings.readMenuTopBarBlurStyle;
    this.readerReadMenuTopBarLiquidGlassButtons = settings.readMenuTopBarLiquidGlassButtons;
    this.readerReadMenuTopBarMergeButtons = settings.readMenuTopBarMergeButtons;
    this.readerReadBarStyle = settings.readBarStyle;
    this.readerMenuPaletteStyle = settings.readMenuPaletteStyle;
    this.readerMenuColorMode = settings.readMenuColorMode;
    this.readerMenuBgColor = settings.readMenuBgColor;
    this.readerMenuBgColorNight = settings.readMenuBgColorNight;
    this.readerMenuContainerColor = settings.readMenuContainerColor;
    this.readerMenuContainerColorNight = settings.readMenuContainerColorNight;
    this.readerMenuAccentColor = settings.readMenuAccentColor;
    this.readerMenuAccentColorNight = settings.readMenuAccentColorNight;
    this.readerMenuBorderWidth = settings.readMenuBorderWidth;
    this.readerMenuBorderColor = settings.readMenuBorderColor;
    this.readerMenuBorderColorNight = settings.readMenuBorderColorNight;
    this.readerMenuBlurRadius = settings.readMenuBlurRadius;
    this.readerMenuTextColor = settings.readMenuTextColor;
    this.readerMenuTextColorNight = settings.readMenuTextColorNight;
    this.readerMenuBlurColor = settings.readMenuBlurColor;
    this.readerMenuBlurColorNight = settings.readMenuBlurColorNight;
    this.readerShowTitleBarIcons = settings.showTitleBarIcons;
    this.readerTitleBarIconPosition = settings.titleBarIconPosition;
    this.readerReadMenuFloatingIconLiquidGlass = settings.readMenuFloatingIconLiquidGlass;
    this.readerFloatingIcons = settings.floatingIcons.map(
      (item: ReaderBottomActionConfig): ReaderBottomActionConfig => ({ id: item.id, enabled: item.enabled })
    );
    this.readerTitleBarCustomIcons = settings.titleBarCustomIcons;
    this.readerReadMenuCustomIcons = settings.readMenuCustomIcons;
    this.readerReadMenuLensRadius = settings.readMenuLensRadius;
    this.readerReadBarStyleFollowPage = settings.readBarStyleFollowPage;
    this.readerShowMenuIcon = settings.showMenuIcon;
    this.readerShowReadTitleAddition = settings.showReadTitleAddition;
    this.readerMenuAlpha = settings.menuAlpha;
      this.readerReadingAnchorEnabled = settings.readingAnchorEnabled;
      this.readerReadAloudDetachReminderEnabled = settings.readAloudDetachReminderEnabled;
      this.readerSwipeToAddBookmark = settings.swipeToAddBookmark;
      this.readerBookmarkBadgeSize = settings.bookmarkBadgeSize;
      this.readerBookmarkBadgeImage = settings.bookmarkBadgeImage;
      this.readerSelectText = settings.selectText;
      this.readerSliderVibrator = settings.sliderVibrator;
      this.readerSelectVibrator = settings.selectVibrator;
      this.readerChineseConverterType = settings.chineseConverterType;
      this.readerTextColor = settings.textColor;
      this.readerTextColorNight = settings.textColorNight;
      this.readerTextAccentColor = settings.textAccentColor;
      this.readerTextAccentColorNight = settings.textAccentColorNight;
      this.readerBgStr = settings.bgStr;
      this.readerBgStrNight = settings.bgStrNight;
      this.readerBgType = settings.bgType;
      this.readerBgTypeNight = settings.bgTypeNight;
      this.readerBgAlpha = settings.bgAlpha;
      this.readerDarkStatusIcon = settings.darkStatusIcon;
      this.readerDarkStatusIconNight = settings.darkStatusIconNight;
      this.readerTitleMode = settings.titleMode;
      this.readerTitleSize = settings.titleSize;
      this.readerTitleSizeRelative = settings.titleSizeRelative;
      this.readerTitleTopSpacing = settings.titleTopSpacing;
      this.readerTitleBottomSpacing = settings.titleBottomSpacing;
      this.readerTitleColor = settings.titleColor;
      this.readerTitleColorNight = settings.titleColorNight;
      this.readerTitleBold = settings.titleBold;
      this.readerTitleLineSpacingExtra = settings.titleLineSpacingExtra;
      this.readerTitleLineSpacingSub = settings.titleLineSpacingSub;
      this.readerTitleSegType = settings.titleSegType;
      this.readerTitleSegScaling = settings.titleSegScaling;
      this.readerTitleSegDistance = settings.titleSegDistance;
      this.readerTitleSegFlag = settings.titleSegFlag;
      appContainer().book.setChineseConverterType(settings.chineseConverterType);
      appContainer().replaceRule.setChineseConverterType(settings.chineseConverterType);
      this.readerMaxLengthWithNoToc = settings.maxLengthWithNoToc;
      this.eyeProtectionEnabled = settings.eyeProtectionEnabled;
      this.eyeProtectionAutoNight = settings.eyeProtectionAutoNight;
      this.eyeProtectionSchedule = settings.eyeProtectionSchedule;
      this.eyeProtectionIntensity = settings.eyeProtectionIntensity;
      this.eyeProtectionStartTime = settings.eyeProtectionStartTime;
      this.eyeProtectionEndTime = settings.eyeProtectionEndTime;
      this.readerTocUseReplace = settings.tocUseReplace;
      this.readerTocShowWordCount = settings.tocShowWordCount;
      this.readerClickImageBehavior = settings.clickImageBehavior;
      this.readerClickRegionActions = settings.clickRegionActions;
      this.readerHideStatusBar = settings.hideStatusBar;
      this.readerHideNavigationBar = settings.hideNavigationBar;
      this.autoReadSpeed = settings.autoReadSpeed;
      this.readerPageAnimation = settings.pageAnimation;
      this.readerPageAnimationEInk = settings.pageAnimationEInk;
      this.readerAnimationSpeed = settings.animationSpeed;
      this.readerInfoSettings = infoSettings;
    }
    this.readerSettingsLoaded = true;
    if (initialRevision !== this.readerSettingsRevision) {
      this.persistReaderSettings();
    }
  }

  private async restoreReaderMoreActions(context: Context): Promise<void> {
    this.readerMoreActions = await appContainer().readerMoreActions.load(context);
  }

  private async setReaderMoreActions(actions: ReaderMoreActionConfig[]): Promise<void> {
    this.readerMoreActions = actions.map((item: ReaderMoreActionConfig): ReaderMoreActionConfig => ({
      id: item.id,
      enabled: item.enabled
    }));
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    try {
      await appContainer().readerMoreActions.save(context, this.readerMoreActions);
      // 「更多」面板条目在快照里以 moreActionsConfig 的形式参与备份（上游 ReadSettings.kt:121），
      // 仓储写完要立刻回写一次阅读设置，否则 config.xml 导出拿到的还是上一次的旧串。
      await this.persistReaderSettings();
    } catch (_) {
      this.showUnavailableAction('更多操作配置保存失败');
    }
  }

  private async restoreBackupIgnoreLists(context: Context): Promise<void> {
    const options = await appContainer().backup.loadIgnoreLists(context);
    this.backupIgnoreKeys = options.backupIgnore;
    this.backupDbIgnoreKeys = options.backupDbIgnore;
    this.restoreIgnoreKeys = options.restoreIgnore;
    this.restoreDbIgnoreKeys = options.dbIgnore;
  }

  /** WebDAV 设置随启动恢复，与备份忽略列表一样是独立 fire-and-forget 的 preferences 读取。 */
  private async restoreWebDavSettings(context: Context): Promise<void> {
    this.webDavSettings = await WebDavConfigStore.load(context);
    this.syncOnboardingInputs(context);
  }

  /**
   * 把已恢复的 WebDAV 三项与本地明文密码灌进向导第 2 页的输入态。
   *
   * 对齐上游 `OnboardingViewModel.kt:40-49`：初始 UiState 的 `webDavUrl`/`webDavAccount`/
   * `webDavPassword` 取 `backupSettingsGateway.currentSettings`、`appAccessPassword` 取
   * `LocalConfig.password ?: ""`。上游这些值在构造 ViewModel 时一次性取，之后由 intent 改写；
   * 本地在设置读盘完成后灌一次即可 —— 向导只在首启用一次，此后用户改的是设置页。
   */
  private async syncOnboardingInputs(context: Context): Promise<void> {
    const settings = this.webDavSettings;
    this.onboardingWebDavUrl = settings.url;
    this.onboardingWebDavAccount = settings.account;
    this.onboardingWebDavPassword = settings.password;
    this.onboardingAppPassword = await LocalPasswordStore.load(context);
  }

  private async persistReaderSettings(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    try {
      await appContainer().readerSettings.save(context, this.getCurrentReaderSettingsSnapshot());
    } catch (_) {
      this.showUnavailableAction('阅读设置保存失败');
    }
  }

  private getCurrentReaderSettingsSnapshot(): ReaderSettingsSnapshot {
    // 横屏双页档位也进快照，否则 save() 会因为缺字段编译不过、运行时也会丢档位。
    return {
        doubleHorizontalPage: this.readerDoubleHorizontalPage,
        autoSuggestDayNight: this.readerAutoSuggestDayNight,
        disableReturnKey: this.readerDisableReturnKey,
        autoChangeSource: this.readerAutoChangeSource,
        defaultSourceChangeAll: this.readerDefaultSourceChangeAll,
        readBrightness: this.readerReadBrightness,
        showBrightnessView: this.readerShowBrightnessView,
        brightnessVwPos: this.readerBrightnessVwPos,
        brightnessAuto: this.readerBrightnessAuto,
        readBodyToLh: this.readerReadBodyToLh,
        useZhLayout: this.readerUseZhLayout,
        paddingDisplayCutouts: this.readerPaddingDisplayCutouts,
        readMenuBottomCornerRadius: this.readerReadMenuBottomCornerRadius,
        readMenuFloatingBottomBar: this.readerReadMenuFloatingBottomBar,
        readMenuBottomBarBlurMode: this.readerReadMenuBottomBarBlurMode,
        readMenuBottomBarBlurStyle: this.readerReadMenuBottomBarBlurStyle,
        readMenuBottomBarLiquidGlassButtons: this.readerReadMenuBottomBarLiquidGlassButtons,
        readMenuBlurAlpha: this.readerReadMenuBlurAlpha,
        readMenuTopBarTitleCapsule: this.readerReadMenuTopBarTitleCapsule,
        titleBarMode: this.readerTitleBarMode,
        titleBarCompact: this.readerTitleBarCompact,
        titleBarIconStyle: this.readerTitleBarIconStyle,
        readMenuTopBarBlurMode: this.readerReadMenuTopBarBlurMode,
        readMenuTopBarBlurStyle: this.readerReadMenuTopBarBlurStyle,
        readMenuTopBarLiquidGlassButtons: this.readerReadMenuTopBarLiquidGlassButtons,
        readMenuTopBarMergeButtons: this.readerReadMenuTopBarMergeButtons,
        readBarStyle: this.readerReadBarStyle,
        readMenuPaletteStyle: this.readerMenuPaletteStyle,
        readMenuColorMode: this.readerMenuColorMode,
        readMenuBgColor: this.readerMenuBgColor,
        readMenuBgColorNight: this.readerMenuBgColorNight,
        readMenuContainerColor: this.readerMenuContainerColor,
        readMenuContainerColorNight: this.readerMenuContainerColorNight,
        readMenuAccentColor: this.readerMenuAccentColor,
        readMenuAccentColorNight: this.readerMenuAccentColorNight,
        readMenuBorderWidth: this.readerMenuBorderWidth,
        readMenuBorderColor: this.readerMenuBorderColor,
        readMenuBorderColorNight: this.readerMenuBorderColorNight,
        readMenuBlurRadius: this.readerMenuBlurRadius,
        readMenuTextColor: this.readerMenuTextColor,
        readMenuTextColorNight: this.readerMenuTextColorNight,
        readMenuBlurColor: this.readerMenuBlurColor,
        readMenuBlurColorNight: this.readerMenuBlurColorNight,
        showTitleBarIcons: this.readerShowTitleBarIcons,
        titleBarIconPosition: this.readerTitleBarIconPosition,
        readMenuFloatingIconLiquidGlass: this.readerReadMenuFloatingIconLiquidGlass,
        floatingIcons: this.readerFloatingIcons,
        titleBarCustomIcons: this.readerTitleBarCustomIcons,
        readMenuCustomIcons: this.readerReadMenuCustomIcons,
        readMenuLensRadius: this.readerReadMenuLensRadius,
        readBarStyleFollowPage: this.readerReadBarStyleFollowPage,
        showMenuIcon: this.readerShowMenuIcon,
        showReadTitleAddition: this.readerShowReadTitleAddition,
        menuAlpha: this.readerMenuAlpha,
        // 「更多」面板条目的备份投影：运行时真源是 ReaderMoreActionsRepository，
        // 这里按上游 moreActionsConfig 的 `id,enabled;` 格式编码进快照，供 config.xml 导出。
        moreActionsConfig: appContainer().readerSettings.encodeMoreActions(this.readerMoreActions),
        adaptSpecialStyle: this.readerAdaptSpecialStyle,
        fontSize: this.readerFontSize,
        paragraphSpacing: this.readerParagraphSpacing,
        lineSpacing: this.readerLineSpacing,
        letterSpacing: this.readerLetterSpacing,
        paragraphIndent: this.readerParagraphIndent,
        textFont: this.readerTextFont,
        titleFont: this.readerTitleFont,
        systemTypefaces: this.readerSystemTypefaces,
        // 字体文件夹属于「外观页字体设置」的偏好，随快照原样带回去，避免保存时被清空。
        fontFolder: this.readerFontFolder,
        textItalic: this.readerTextItalic,
        textBold: this.readerTextBold,
        textShadow: this.readerTextShadow,
        shadowRadius: this.readerShadowRadius,
        shadowDx: this.readerShadowDx,
        shadowDy: this.readerShadowDy,
        textShadowColor: this.readerTextShadowColor,
        textShadowColorN: this.readerTextShadowColorN,
        underline: this.readerUnderline,
        dottedLine: this.readerDottedLine,
        underlineColor: this.readerUnderlineColor,
        underlineColorNight: this.readerUnderlineColorNight,
        underlineHeight: this.readerUnderlineHeight,
        underlinePadding: this.readerUnderlinePadding,
        underlineExtend: this.readerUnderlineExtend,
        useUnderline: this.readerUseUnderline,
        readUrlInBrowser: this.readerReadUrlInBrowser,
        useNewTocSheet: this.readerUseNewTocSheet,
        optimizeRender: this.readerOptimizeRender,
        themeGridColumns: this.readerThemeGridColumns,
        dottedBase: this.readerDottedBase,
        dottedRatio: this.readerDottedRatio,
        textFullJustify: this.readerTextFullJustify,
        textBottomJustify: this.readerTextBottomJustify,
        paperIndex: this.paperIndex,
        dayPaperIndex: this.dayPaperIndex,
        nightPaperIndex: this.nightPaperIndex,
        backgroundStyles: copyReaderBackgroundStyles(this.backgroundStyles),
        readerNightMode: this.readerNightMode,
        shareLayout: this.shareReaderStyleLayout,
        showBottomActionText: this.showReaderBottomActionText,
        bottomIconStyle: this.readerBottomIconStyle,
        bottomItemsPerRow: this.readerBottomItemsPerRow,
        bottomRowCount: this.readerBottomRowCount,
        bottomActions: this.readerBottomActions,
        topActions: this.readerTopActions,
        progressBehavior: this.readerProgressBehavior,
        readSliderMode: this.readerReadSliderMode,
        pageTouchSlop: this.readerPageTouchSlop,
        lastMarkingStyle: this.readerLastMarkingStyle,
        paddingSettings: this.readerPaddingSettings,
        screenOrientation: this.readerScreenOrientation,
        keepLight: this.readerKeepLight,
        volumeKeyPage: this.readerVolumeKeyPage,
        volumeKeyPageOnPlay: this.readerVolumeKeyPageOnPlay,
        keyPageOnLongPress: this.readerKeyPageOnLongPress,
        noAnimScrollPage: this.readerNoAnimScrollPage,
        prevKeys: this.readerPrevKeys,
        nextKeys: this.readerNextKeys,
        mouseWheelPage: this.readerMouseWheelPage,
        expandTextMenu: this.readerExpandTextMenu,
        showSelectMenuIcon: this.readerShowSelectMenuIcon,
        textSelectMenuConfig: this.readerTextSelectMenuConfig,
        readingAnchorEnabled: this.readerReadingAnchorEnabled,
        readAloudDetachReminderEnabled: this.readerReadAloudDetachReminderEnabled,
        swipeToAddBookmark: this.readerSwipeToAddBookmark,
        bookmarkBadgeSize: this.readerBookmarkBadgeSize,
        bookmarkBadgeImage: this.readerBookmarkBadgeImage,
        selectText: this.readerSelectText,
        sliderVibrator: this.readerSliderVibrator,
        selectVibrator: this.readerSelectVibrator,
        chineseConverterType: this.readerChineseConverterType,
        textColor: this.readerTextColor,
        textColorNight: this.readerTextColorNight,
        textAccentColor: this.readerTextAccentColor,
        textAccentColorNight: this.readerTextAccentColorNight,
        bgStr: this.readerBgStr,
        bgStrNight: this.readerBgStrNight,
        bgType: this.readerBgType,
        bgTypeNight: this.readerBgTypeNight,
        bgAlpha: this.readerBgAlpha,
        darkStatusIcon: this.readerDarkStatusIcon,
        darkStatusIconNight: this.readerDarkStatusIconNight,
        titleMode: this.readerTitleMode,
        titleSize: this.readerTitleSize,
        titleSizeRelative: this.readerTitleSizeRelative,
        titleTopSpacing: this.readerTitleTopSpacing,
        titleBottomSpacing: this.readerTitleBottomSpacing,
        titleColor: this.readerTitleColor,
        titleColorNight: this.readerTitleColorNight,
        titleBold: this.readerTitleBold,
        titleLineSpacingExtra: this.readerTitleLineSpacingExtra,
        titleLineSpacingSub: this.readerTitleLineSpacingSub,
        titleSegType: this.readerTitleSegType,
        titleSegScaling: this.readerTitleSegScaling,
        titleSegDistance: this.readerTitleSegDistance,
        titleSegFlag: this.readerTitleSegFlag,
        maxLengthWithNoToc: this.readerMaxLengthWithNoToc,
        eyeProtectionEnabled: this.eyeProtectionEnabled,
        eyeProtectionAutoNight: this.eyeProtectionAutoNight,
        eyeProtectionSchedule: this.eyeProtectionSchedule,
        eyeProtectionIntensity: this.eyeProtectionIntensity,
        eyeProtectionStartTime: this.eyeProtectionStartTime,
        eyeProtectionEndTime: this.eyeProtectionEndTime,
        tocUseReplace: this.readerTocUseReplace,
        tocShowWordCount: this.readerTocShowWordCount,
        clickImageBehavior: this.readerClickImageBehavior,
        clickRegionActions: this.readerClickRegionActions,
        hideStatusBar: this.readerHideStatusBar,
        hideNavigationBar: this.readerHideNavigationBar,
        // 快捷图标行（本地独有形态）已按上游删除，快照恒写 false 以保持存储结构不变。
        showQuickActions: false,
        autoReadSpeed: this.autoReadSpeed,
        pageAnimation: this.readerPageAnimation,
        pageAnimationEInk: this.readerPageAnimationEInk,
        animationSpeed: this.readerAnimationSpeed,
        headerMode: this.readerInfoSettings.headerMode,
        footerMode: this.readerInfoSettings.footerMode,
        showHeaderLine: this.readerInfoSettings.showHeaderLine,
        showFooterLine: this.readerInfoSettings.showFooterLine,
        tipHeaderLeft: this.readerInfoSettings.tipHeaderLeft,
        tipHeaderMiddle: this.readerInfoSettings.tipHeaderMiddle,
        tipHeaderRight: this.readerInfoSettings.tipHeaderRight,
        tipFooterLeft: this.readerInfoSettings.tipFooterLeft,
        tipFooterMiddle: this.readerInfoSettings.tipFooterMiddle,
        tipFooterRight: this.readerInfoSettings.tipFooterRight,
        customTipHeaderLeft: this.readerInfoSettings.customTipHeaderLeft,
        customTipHeaderMiddle: this.readerInfoSettings.customTipHeaderMiddle,
        customTipHeaderRight: this.readerInfoSettings.customTipHeaderRight,
        customTipFooterLeft: this.readerInfoSettings.customTipFooterLeft,
        customTipFooterMiddle: this.readerInfoSettings.customTipFooterMiddle,
        customTipFooterRight: this.readerInfoSettings.customTipFooterRight,
        headerFont: this.readerInfoSettings.headerFont,
        footerFont: this.readerInfoSettings.footerFont,
        headerFontSize: this.readerInfoSettings.headerFontSize,
        footerFontSize: this.readerInfoSettings.footerFontSize,
        applyHeaderStyle: this.readerInfoSettings.applyHeaderStyle,
        tipHeaderColor: this.readerInfoSettings.tipHeaderColor,
        tipHeaderColorNight: this.readerInfoSettings.tipHeaderColorNight,
        tipFooterColor: this.readerInfoSettings.tipFooterColor,
        tipFooterColorNight: this.readerInfoSettings.tipFooterColorNight,
        tipDividerColor: this.readerInfoSettings.tipDividerColor
    };
  }

  private setReaderFontSize(fontSize: number): void {
    this.readerFontSize = Math.max(5, Math.min(50, Math.round(fontSize)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderParagraphSpacing(value: number): void {
    this.readerParagraphSpacing = Math.max(0, Math.min(20, Math.round(value)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderLineSpacing(value: number): void {
    this.readerLineSpacing = Math.max(0, Math.min(20, Math.round(value)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderLetterSpacing(value: number): void {
    this.readerLetterSpacing = Math.round(Math.max(-0.5, Math.min(0.5, value)) * 100) / 100;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderParagraphIndentCount(count: number): void {
    const indentCount = Math.max(0, Math.min(4, Math.round(count)));
    this.readerParagraphIndent = '　'.repeat(indentCount);
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderTextFont(path: string): void {
    this.readerTextFont = path;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderTitleFont(path: string): void {
    this.readerTitleFont = path;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderSystemTypefaces(index: number): void {
    this.readerSystemTypefaces = Math.max(0, Math.min(2, Math.round(index)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderTextFullJustify(enabled: boolean): void {
    this.readerTextFullJustify = enabled;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderTextBottomJustify(enabled: boolean): void {
    this.readerTextBottomJustify = enabled;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private saveReaderBodyEffect(): void {
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderTextItalic(enabled: boolean): void {
    this.readerTextItalic = enabled;
    this.saveReaderBodyEffect();
  }

  private setReaderTextBold(weight: number): void {
    this.readerTextBold = Math.max(300, Math.min(900, Math.round(weight / 100) * 100));
    this.saveReaderBodyEffect();
  }

  private setReaderTextShadow(enabled: boolean): void {
    this.readerTextShadow = enabled;
    this.saveReaderBodyEffect();
  }

  private setReaderShadowRadius(value: number): void {
    this.readerShadowRadius = Math.max(0, Math.min(100, Math.round(value)));
    this.saveReaderBodyEffect();
  }

  private setReaderShadowDx(value: number): void {
    this.readerShadowDx = Math.max(-50, Math.min(50, Math.round(value)));
    this.saveReaderBodyEffect();
  }

  private setReaderShadowDy(value: number): void {
    this.readerShadowDy = Math.max(-50, Math.min(50, Math.round(value)));
    this.saveReaderBodyEffect();
  }

  private setReaderTextShadowColor(value: string, night: boolean): void {
    if (night) { this.readerTextShadowColorN = value; }
    else { this.readerTextShadowColor = value; }
    this.saveReaderBodyEffect();
  }

  private setReaderUnderline(enabled: boolean): void {
    this.readerUnderline = enabled;
    if (!enabled) { this.readerDottedLine = false; }
    this.saveReaderBodyEffect();
  }

  private setReaderDottedLine(enabled: boolean): void {
    this.readerDottedLine = enabled && this.readerUnderline;
    this.saveReaderBodyEffect();
  }

  private setReaderUnderlineColor(value: string, night: boolean): void {
    if (night) { this.readerUnderlineColorNight = value; }
    else { this.readerUnderlineColor = value; }
    this.saveReaderBodyEffect();
  }

  private setReaderUnderlineHeight(value: number): void {
    this.readerUnderlineHeight = Math.max(0, Math.min(10, Math.round(value)));
    this.saveReaderBodyEffect();
  }

  private setReaderUnderlinePadding(value: number): void {
    this.readerUnderlinePadding = Math.max(0, Math.min(20, Math.round(value)));
    this.saveReaderBodyEffect();
  }

  private setReaderUnderlineExtend(enabled: boolean): void {
    this.readerUnderlineExtend = enabled;
    this.saveReaderBodyEffect();
  }

  private setReaderUseUnderline(enabled: boolean): void {
    this.readerUseUnderline = enabled;
    this.saveReaderBodyEffect();
  }

  /**
   * 上游 ReadBookViewModel.kt:2579-2593 的 toggleReadUrlInBrowser：
   * 章名长按取反后写回 settings。本地阅读器与设置页共用这一个写入口。
   */
  private setReaderReadUrlInBrowser(enabled: boolean): void {
    this.readerReadUrlInBrowser = enabled;
    this.saveReaderBodyEffect();
  }

  /**
   * 阅读页「点书名 / 点目录」的统一入口，对齐上游 `ReadBookViewModel.kt:197-207 openBookNavigation`：
   * `useNewTocSheet` 开 → 开 `ReadBookSheet.BookNavigation(tab)` 底部弹层；关 → 走该入口自己的
   * `fallbackEffect`（信息页回落到详情页、目录页回落到全屏目录页），与上游两个调用点的 fallback 一致。
   * `tab` 取 `ReaderBookSheetTab`：0 信息 / 1 目录。
   * 长按走的是另一条路（上游 `openBookInfoDirect`，恒进详情页，不受开关影响）。
   */
  private openReaderBookNavigation(tab: number, direct: boolean): void {
    if (direct) {
      this.openBookInfo(this.selectedBook);
      return;
    }
    if (this.readerUseNewTocSheet) {
      this.catalogReturnRoute = AppRoute.READER;
      this.readerCatalogInitialTab = Math.max(0, Math.min(3, tab));
      this.route = AppRoute.CATALOG;
      return;
    }
    // 开关关闭：上游 `openBookNavigation(Information)` 回落 `OpenBookInfo`、
    // `openBookNavigation(Toc)` 回落 `OpenChapterList`，不是同一个落点。
    if (tab === 0) {
      this.openBookInfo(this.selectedBook);
      return;
    }
    this.catalogReturnRoute = AppRoute.READER;
    this.readerCatalogInitialTab = 1;
    this.route = AppRoute.CATALOG_FULLSCREEN;
  }

  private setReaderUseNewTocSheet(enabled: boolean): void {
    this.readerUseNewTocSheet = enabled;
    this.saveReaderBodyEffect();
  }

  /** 上游 ReadConfigViewModel.kt:144 的 OptimizeRenderChanged：只改值并落库，不触发重绘。 */
  private setReaderOptimizeRender(enabled: boolean): void {
    this.readerOptimizeRender = enabled;
    this.saveReaderBodyEffect();
  }

  /**
   * 主题列表网格列数。上游 ReadStyleDelegate.kt:107-112 的 setThemeGridColumns：
   * 直接写进 settings 并让主题面板按新列数重排；界面只给 2..6 五档。
   */
  private setReaderThemeGridColumns(columns: number): void {
    this.readerThemeGridColumns = Math.max(2, Math.min(6, Math.round(columns)));
    this.saveReaderBodyEffect();
  }

  private setReaderDottedBase(value: number): void {
    this.readerDottedBase = Math.max(0, Math.min(20, Math.round(value)));
    this.saveReaderBodyEffect();
  }

  private setReaderDottedRatio(value: number): void {
    this.readerDottedRatio = Math.max(0, Math.min(20, Math.round(value)));
    this.saveReaderBodyEffect();
  }

  private setAutoReadSpeed(seconds: number): void {
    this.autoReadSpeed = Math.max(1, Math.min(120, Math.round(seconds)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderPageAnimation(animation: number): void {
    this.readerPageAnimation = Math.max(0, Math.min(5, Math.round(animation)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderPageAnimationEInk(animation: number): void {
    this.readerPageAnimationEInk = Math.max(0, Math.min(5, Math.round(animation)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderAnimationSpeed(speed: number): void {
    this.readerAnimationSpeed = Math.max(0, Math.min(3, Math.round(speed)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private getReaderInfoSettingsFromSnapshot(settings: ReaderSettingsSnapshot): ReaderInfoSettings {
    return copyReaderInfoSettings(settings);
  }

  private setReaderInfoSettings(settings: ReaderInfoSettings): void {
    this.readerInfoSettings = copyReaderInfoSettings(settings);
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderPaperIndex(paperIndex: number): void {
    this.paperIndex = Math.max(0, Math.min(this.backgroundStyles.length - 1, paperIndex));
    if (this.readerNightMode) {
      this.nightPaperIndex = this.paperIndex;
      if (this.shareReaderStyleLayout) { this.dayPaperIndex = this.paperIndex; }
    } else {
      this.dayPaperIndex = this.paperIndex;
      if (this.shareReaderStyleLayout) { this.nightPaperIndex = this.paperIndex; }
    }
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  /**
   * 新增一个背景样式，返回它在表里的下标。
   *
   * 对齐上游 `ReadBookConfig.asNewStyle()`（`ReadBookConfig.kt:967-987`）：新样式的**背景整组
   * 清回默认**（`Config()` 的 `bgStr = "#EEEEEE"`、`bgStrNight = "#000000"`），名字也清空
   * 留给用户起（空名字在卡片上显示成「背景样式」，见上游 `StyleCard` 的 `ifBlank`）。
   * 本地样式条目只有名字与日/夜背景色两项，其余排版仍是全局单份，所以这里只重置这两色。
   */
  private addReaderBackgroundStyle(): number {
    const styles: ReaderBackgroundStyle[] = copyReaderBackgroundStyles(this.backgroundStyles);
    const nextIndex = styles.length;
    styles.push({
      // 用时间戳做 id：本机不需要跨设备同步，只要在本进程与重启后都稳定唯一即可。
      id: `style-${Date.now()}-${nextIndex}`,
      name: '',
      dayColor: READER_STYLE_NEW_DAY_COLOR,
      nightColor: READER_STYLE_NEW_NIGHT_COLOR,
      textColor: READER_STYLE_NEW_TEXT_COLOR,
      textColorNight: READER_STYLE_NEW_TEXT_COLOR_NIGHT
    });
    this.backgroundStyles = styles;
    this.setReaderPaperIndex(nextIndex);
    return nextIndex;
  }

  /** 改一个样式的名字与日/夜背景色。预设那几份允许改，与上游一致（上游只锁增删排序）。 */
  private updateReaderBackgroundStyle(index: number, name: string,
    dayColor: string, nightColor: string): void {
    if (index < 0 || index >= this.backgroundStyles.length) { return; }
    const styles: ReaderBackgroundStyle[] = copyReaderBackgroundStyles(this.backgroundStyles);
    const current = styles[index];
    styles[index] = {
      id: current.id,
      name: name.length > 0 ? name : current.name,
      dayColor: dayColor.length > 0 ? dayColor : current.dayColor,
      nightColor: nightColor.length > 0 ? nightColor : current.nightColor,
      textColor: current.textColor,
      textColorNight: current.textColorNight
    };
    this.backgroundStyles = styles;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  /**
   * 删掉一个自建样式。预设那 `READER_STYLE_PRESET_COUNT` 份不能删（上游 `deleteConfigAt`
   * 同样要求 `size > READ_STYLE_PRESET_COUNT`），否则 `paperIndex` 的预设下标语义就断了。
   */
  private removeReaderBackgroundStyle(index: number): void {
    if (index < READER_STYLE_PRESET_COUNT || index >= this.backgroundStyles.length) { return; }
    const styles: ReaderBackgroundStyle[] = copyReaderBackgroundStyles(this.backgroundStyles);
    styles.splice(index, 1);
    this.backgroundStyles = styles;
    // 删掉的那份之前的下标不变；之后的下标整体左移一位。
    const shift = (value: number): number => {
      if (value === index) { return Math.max(0, index - 1); }
      return value > index ? value - 1 : value;
    };
    this.paperIndex = Math.max(0, Math.min(styles.length - 1, shift(this.paperIndex)));
    this.dayPaperIndex = Math.max(0, Math.min(styles.length - 1, shift(this.dayPaperIndex)));
    this.nightPaperIndex = Math.max(0, Math.min(styles.length - 1, shift(this.nightPaperIndex)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  /**
   * 把自建样式从 from 拖到 to。只在自建区（下标 >= `READER_STYLE_PRESET_COUNT`）内生效，
   * 与上游 `ReadStyleConfigStore.moveStyle()` 的 `isCustomIndex` 判定一致。
   */
  private moveReaderBackgroundStyle(from: number, to: number): void {
    const count = this.backgroundStyles.length;
    if (from < READER_STYLE_PRESET_COUNT || to < READER_STYLE_PRESET_COUNT) { return; }
    if (from >= count || to >= count || from === to) { return; }
    const styles: ReaderBackgroundStyle[] = copyReaderBackgroundStyles(this.backgroundStyles);
    const moved = styles.splice(from, 1)[0];
    styles.splice(to, 0, moved);
    this.backgroundStyles = styles;
    // 与上游 shiftIndexAfterMove 同语义：index==from→to；from<index<=to→index-1；to<=index<from→index+1。
    const shift = (value: number): number => {
      if (value === from) { return to; }
      if (from < value && value <= to) { return value - 1; }
      if (to <= value && value < from) { return value + 1; }
      return value;
    };
    this.paperIndex = shift(this.paperIndex);
    this.dayPaperIndex = shift(this.dayPaperIndex);
    this.nightPaperIndex = shift(this.nightPaperIndex);
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderShareLayout(shareLayout: boolean): void {
    this.shareReaderStyleLayout = shareLayout;
    if (shareLayout) {
      if (this.readerNightMode) { this.dayPaperIndex = this.nightPaperIndex; }
      else { this.nightPaperIndex = this.dayPaperIndex; }
    }
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  /**
   * 阅读页日夜快捷按钮。
   *
   * 上游 `ReadStyleDelegate.kt:455-470`：
   * `val nextIsNight = !(ReadSessionState.isDarkThemeOverride ?: host.isNightTheme)`
   * `val nextMode = if (nextIsNight) "2" else "1"` → 写 appShellSettingsGateway，
   * 即**直接改全局 themeMode**，退出阅读页后书架等页面也是新色。
   * 本地照此实现：不再只翻阅读页私有布尔。
   */
  private toggleReaderNightMode(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法切换日夜模式，请重试');
      return;
    }
    // 上游 toggleDayNight()（ReadStyleDelegate.kt:451-482）切日夜时顺手做三件事：
    // 刷新冷却起点、复位「已忽略提醒」标记、清掉待弹的 DayNight 提醒。
    // 不清的话，用户刚手动切完日夜还会被问「要不要切日夜」。
    this.readerDayNightReminderLastAt = Date.now();
    this.readerDayNightReminderDismissedDark = false;
    this.readerDayNightReminderDismissedLight = false;
    this.readerDayNightReminderRequestId += 1;
    this.readerDayNightReminderText = '';
    const nextMode = this.readerNightMode ? THEME_MODE_LIGHT : THEME_MODE_DARK;
    this.applyThemeMode(context, nextMode, this.themePaletteIndex, true).then(() => {
      this.paperIndex = this.readerNightMode ? this.nightPaperIndex : this.dayPaperIndex;
      this.readerSettingsRevision += 1;
      if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
    });
  }

  /** 上游 `DARK_LUX_THRESHOLD`（`ReadStyleDelegate.kt:633`）：非夜间模式下 lux 低于它才提示切深色。 */
  private static readonly READER_DARK_LUX_THRESHOLD: number = 8;
  /** 上游 `BRIGHT_LUX_THRESHOLD`（`ReadStyleDelegate.kt:634`）：夜间模式下 lux 高于它才提示切浅色。 */
  private static readonly READER_BRIGHT_LUX_THRESHOLD: number = 100;
  /** 上游 `LIGHT_LUMINANCE_THRESHOLD`（`ReadStyleDelegate.kt:635`）：判断当前背景算不算浅色。 */
  private static readonly READER_LIGHT_LUMINANCE_THRESHOLD: number = 0.35;
  /** 上游 `REMINDER_COOLDOWN_MS`（`ReadStyleDelegate.kt:636`）：两次提醒之间至少隔 10 分钟。 */
  private static readonly READER_REMINDER_COOLDOWN_MS: number = 10 * 60 * 1000;
  /** 提醒胶囊的存活时间，对齐上游 `ThemeReminderCapsule` 的 `delay(5.seconds)`。 */
  private static readonly READER_REMINDER_VISIBLE_MS: number = 5000;

  /**
   * 把 `#RRGGBB`/`#AARRGGBB` 换算成 0..1 的相对亮度，口径对齐 Android 的
   * `ColorUtils.calculateLuminance`（先线性化再按 0.2126/0.7152/0.0722 加权）。
   * 无法解析时返回 -1，调用方按「无法判断」处理。
   */
  private computeReaderColorLuminance(color: string): number {
    const hex = color.startsWith('#') ? color.slice(1) : color;
    if (hex.length !== 6 && hex.length !== 8) { return -1; }
    const rgbText = hex.length === 8 ? hex.slice(2) : hex;
    const value = Number.parseInt(rgbText, 16);
    if (Number.isNaN(value)) { return -1; }
    const channel = (shift: number): number => {
      const srgb = ((value >> shift) & 0xFF) / 255;
      return srgb <= 0.03928 ? srgb / 12.92 : Math.pow((srgb + 0.055) / 1.055, 2.4);
    };
    return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0);
  }

  /** 当前背景算不算浅色；颜色解析不出来时按上游口径回落「算浅色」。 */
  private isReaderBackgroundLight(): boolean {
    const luminance = this.computeReaderColorLuminance(this.getPaperColor());
    if (luminance < 0) { return true; }
    return luminance >= Index.READER_LIGHT_LUMINANCE_THRESHOLD;
  }

  private isReaderDayNightReminderCoolingDown(): boolean {
    return Date.now() - this.readerDayNightReminderLastAt < Index.READER_REMINDER_COOLDOWN_MS;
  }

  /**
   * 环境光变化时判断要不要提示切换日夜，逐条照上游 `ReadStyleDelegate.checkSwitchDayNight()`：
   * 只在「当前背景确实与目标模式相反」时提示——深色模式配浅色背景时不该劝用户切回去。
   */
  private checkReaderDayNightReminder(lux: number): void {
    if (!this.readerAutoSuggestDayNight || this.isReaderDayNightReminderCoolingDown()) { return; }
    const isNight = this.readerNightMode;
    if (!isNight && lux <= Index.READER_DARK_LUX_THRESHOLD) {
      if (this.readerDayNightReminderDismissedDark) { return; }
      if (!this.isReaderBackgroundLight()) { return; }
      this.showReaderDayNightReminder(true);
    } else if (isNight && lux >= Index.READER_BRIGHT_LUX_THRESHOLD) {
      if (this.readerDayNightReminderDismissedLight) { return; }
      if (this.isReaderBackgroundLight()) { return; }
      this.showReaderDayNightReminder(false);
    }
  }

  private showReaderDayNightReminder(targetNight: boolean): void {
    this.readerDayNightReminderLastAt = Date.now();
    // 上游 ThemeReminderCapsule 的文案就是这两句（switch_to_dark_mode_action / switch_to_light_mode_action）。
    this.readerDayNightReminderText = targetNight ? '切换到深色模式' : '切换到浅色模式';
    this.readerDayNightReminderTargetNight = targetNight;
    this.readerDayNightReminderRequestId += 1;
    const requestId = this.readerDayNightReminderRequestId;
    // 对齐上游 ThemeReminderCapsule 的 5 秒自动消失。
    setTimeout(() => {
      if (this.readerDayNightReminderRequestId !== requestId) { return; }
      this.readerDayNightReminderText = '';
    }, Index.READER_REMINDER_VISIBLE_MS);
  }

  /** 点「切换到深色/浅色模式」：先关提醒，再切换；切换本身会重置冷却与两个拒绝标记。 */
  private acceptReaderDayNightReminder(): void {
    const targetNight = this.readerDayNightReminderTargetNight;
    this.readerDayNightReminderText = '';
    if (this.readerNightMode !== targetNight) {
      this.toggleReaderNightMode();
    }
  }

  /** 点「关闭」：记住这一类提醒本次会话不再出现，对齐上游 `dismissReminder()` 的两个标记。 */
  private dismissReaderDayNightReminder(): void {
    if (this.readerDayNightReminderTargetNight) {
      this.readerDayNightReminderDismissedDark = true;
    } else {
      this.readerDayNightReminderDismissedLight = true;
    }
    this.readerDayNightReminderText = '';
  }

  /** 进出阅读页时开关环境光订阅；上游是 repeatOnLifecycle(RESUMED) 里起、离开即停。 */
  private onReaderRouteChanged(): void {
    this.syncPaneStack();
    this.syncPaneExpansion();
    if (this.route === AppRoute.READER) {
      this.startReaderAmbientLightWatch();
      // 每进一次阅读器允许自动弹一次验证（上游 `rememberSaveable autoUnlockLaunched` 随组合重建复位）。
      this.readerAutoUnlockLaunched = false;
      this.maybeAutoUnlockReader();
    } else {
      if (!this.isReaderFamilyRoute(this.route)) {
        this.revokeReaderGrant();
        // 离开阅读器取消预下载（对齐上游 `ReadBookViewModel.handleOnDispose()` → `cancelPreDownloadTask()`，
        // `ReadBookViewModel.kt:1689`）。目录/书签等阅读器子页仍算在阅读器内，不取消。
        ChapterPreDownload.cancel();
      }
      this.stopReaderAmbientLightWatch();
      this.readerDayNightReminderText = '';
      // 阅读页自己管状态栏图标，退出时会把图标恢复成固定的白色（ReaderPage.restoreReaderStatusBarIcon）。
      // 它恢复的时机落在 ReaderPage.aboutToDisappear 里，晚于本回调，所以这里先设一次占位、
      // 再延后 1.2 秒按主题盖回去。实测只设一次或只延 400ms，浅色主题下会留在浅底白字。
      this.syncSystemBarContentColor();
      setTimeout(() => { this.syncSystemBarContentColor(); }, 1200);
    }
  }

  private onReaderAutoSuggestDayNightChanged(): void {
    if (this.readerAutoSuggestDayNight && this.route === AppRoute.READER) {
      this.startReaderAmbientLightWatch();
    } else {
      this.stopReaderAmbientLightWatch();
      this.readerDayNightReminderText = '';
    }
  }

  private startReaderAmbientLightWatch(): void {
    if (this.readerAmbientLightSubscribed || !this.readerAutoSuggestDayNight) { return; }
    try {
      sensor.on(sensor.SensorId.AMBIENT_LIGHT, (data: sensor.LightResponse) => {
        this.checkReaderDayNightReminder(data.intensity);
      }, { interval: 1000000000 });
      this.readerAmbientLightSubscribed = true;
    } catch (_) {
      // 设备没有环境光传感器或订阅被拒时静默跳过，不影响阅读。
      this.readerAmbientLightSubscribed = false;
    }
  }

  private stopReaderAmbientLightWatch(): void {
    if (!this.readerAmbientLightSubscribed) { return; }
    try {
      sensor.off(sensor.SensorId.AMBIENT_LIGHT);
    } catch (_) {
    }
    this.readerAmbientLightSubscribed = false;
  }

  private isEyeProtectionActive(): boolean {
    return EyeProtection.isActiveAt(
      this.eyeProtectionEnabled,
      this.eyeProtectionAutoNight,
      this.readerNightMode,
      this.eyeProtectionSchedule,
      this.eyeProtectionStartTime,
      this.eyeProtectionEndTime,
      this.eyeProtectionMinuteOfDay()
    );
  }

  /** 当天已过的本地分钟数；`eyeProtectionMinute` 是 epoch 分钟，这里按本地时区折算。 */
  private eyeProtectionMinuteOfDay(): number {
    const now = new Date(this.eyeProtectionMinute * 60000);
    return now.getHours() * 60 + now.getMinutes();
  }

  /** 护眼覆盖层颜色；空串表示当前不需要覆盖，对齐上游强度 <= 0 时不加滤镜。 */
  private eyeProtectionOverlayColor(): string {
    if (!this.isEyeProtectionActive()) { return ''; }
    return EyeProtection.overlayColorForIntensity(this.eyeProtectionIntensity);
  }

  private parseEyeProtectionMinutes(value: string): number {
    return EyeProtection.parseTime(value);
  }

  private commitEyeProtectionChange(): void {
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setEyeProtectionEnabled(enabled: boolean): void {
    this.eyeProtectionEnabled = enabled;
    this.commitEyeProtectionChange();
  }

  private setEyeProtectionAutoNight(enabled: boolean): void {
    this.eyeProtectionAutoNight = enabled;
    this.commitEyeProtectionChange();
  }

  private setEyeProtectionSchedule(enabled: boolean): void {
    this.eyeProtectionSchedule = enabled;
    this.commitEyeProtectionChange();
  }

  private setEyeProtectionIntensity(intensity: number): void {
    this.eyeProtectionIntensity = Math.max(0, Math.min(100, Math.round(intensity)));
    this.commitEyeProtectionChange();
  }

  private setEyeProtectionStartTime(time: string): void {
    this.eyeProtectionStartTime = time;
    this.commitEyeProtectionChange();
  }

  private setEyeProtectionEndTime(time: string): void {
    this.eyeProtectionEndTime = time;
    this.commitEyeProtectionChange();
  }

  private toggleEyeProtection(): void {
    if (this.eyeProtectionEnabled || this.eyeProtectionAutoNight) {
      this.setEyeProtectionEnabled(false);
      this.setEyeProtectionAutoNight(false);
    } else {
      this.setEyeProtectionEnabled(true);
    }
  }

  /**
   * 阅读菜单「多人配音」：翻转朗读设置里的 `multiRoleCast` 并落盘。
   *
   * 上游 `ReadMenuActionDefs.kt:474-476` 的 `multi_role_cast` 就是
   * `onIntent(ReadBookIntent.SetMultiRoleCast(!state.multiRoleCast))`，不另开面板；
   * 本地该字段住在 `ReadAloudSettingsSnapshot`（与朗读设置页同一个开关），
   * 翻转后 `ReaderPage.readAloudCapsuleSettings` 变、触发 `onCapsuleSettingsChanged`
   * 重取角色标签并重排，胶囊随即出现或消失。
   */
  private async toggleReaderMultiRoleCast(): Promise<void> {
    const updated = copyReadAloudSettings(this.readAloudSettings);
    updated.multiRoleCast = !updated.multiRoleCast;
    this.readAloudSettings = updated;
    const context = this.getUIContext().getHostContext();
    if (context !== undefined) { await appContainer().readAloudSettings.save(context, updated); }
    this.showUnavailableAction(updated.multiRoleCast ? '已开启多角色分配' : '已关闭多角色分配');
  }

  private setReaderBottomActionText(enabled: boolean): void {
    this.showReaderBottomActionText = enabled;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderBottomIconStyle(style: number): void {
    this.readerBottomIconStyle = Math.max(0, Math.min(2, Math.round(style)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderBottomItemsPerRow(count: number): void {
    this.readerBottomItemsPerRow = Math.max(2, Math.min(8, Math.round(count)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderBottomRowCount(count: number): void {
    this.readerBottomRowCount = Math.max(1, Math.min(2, Math.round(count)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderBottomActions(actions: ReaderBottomActionConfig[]): void {
    this.readerBottomActions = actions.map((item: ReaderBottomActionConfig): ReaderBottomActionConfig => ({
      id: item.id,
      enabled: item.enabled
    }));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderTopActions(actions: ReaderBottomActionConfig[]): void {
    this.readerTopActions = actions.map((item: ReaderBottomActionConfig): ReaderBottomActionConfig => ({
      id: item.id,
      enabled: item.enabled
    }));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderProgressBehavior(value: string): void {
    this.readerProgressBehavior = value === 'chapter' ? 'chapter' : 'page';
    this.readerSettingsRevision += 1;
    // 上游 `ApplyReadSettingUseCase.kt:32-35`：`ReadConfigIntent.ProgressBarBehaviorChanged`
    // → `postEvent(EventBus.UP_SEEK_BAR, true)`（接收方 `ReadBookViewModel.kt:1867-1870`）。
    EventBus.post(UP_SEEK_BAR, true);
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderReadSliderMode(value: string): void {
    this.readerReadSliderMode = value === '1' ? '1' : '0';
    this.readerSettingsRevision += 1;
    // 同 `setReaderReadMenuBlurAlpha`：上游 `ReadSliderModeChanged` 也发 `UPDATE_READ_ACTION_BAR`。
    EventBus.post(UPDATE_READ_ACTION_BAR, true);
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderPageTouchSlop(value: number): void {
    this.readerPageTouchSlop = Math.max(0, Math.min(1000, Math.round(value)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderLastMarkingStyle(value: string): void {
    this.readerLastMarkingStyle = value;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderPaddingSettings(settings: ReaderPaddingSettings): void {
    this.readerPaddingSettings = copyReaderPaddingSettings(settings);
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderScreenOrientation(orientation: string): void {
    this.readerScreenOrientation = ['0', '1', '2', '3', '4', '5'].includes(orientation) ? orientation : '0';
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderKeepLight(value: string): void {
    this.readerKeepLight = ['0', '60', '300', '600', '-1'].includes(value) ? value : '0';
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderVolumeKeyPage(enabled: boolean): void {
    this.readerVolumeKeyPage = enabled;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderVolumeKeyPageOnPlay(enabled: boolean): void {
    this.readerVolumeKeyPageOnPlay = enabled;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderKeyPageOnLongPress(enabled: boolean): void {
    this.readerKeyPageOnLongPress = enabled;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderNoAnimScrollPage(enabled: boolean): void {
    this.readerNoAnimScrollPage = enabled;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderPrevKeys(value: string): void {
    this.readerPrevKeys = value;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderNextKeys(value: string): void {
    this.readerNextKeys = value;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderMouseWheelPage(enabled: boolean): void {
    this.readerMouseWheelPage = enabled;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderExpandTextMenu(enabled: boolean): void {
    this.readerExpandTextMenu = enabled;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderShowSelectMenuIcon(enabled: boolean): void {
    this.readerShowSelectMenuIcon = enabled;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderTextSelectMenuConfig(value: string): void {
    this.readerTextSelectMenuConfig = value;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  /** 横屏双页档位：只认上游那四档，其余一律回到全局单页。 */
  private setReaderDoubleHorizontalPage(value: string): void {
    this.readerDoubleHorizontalPage = value === '1' || value === '2' || value === '3' ? value : '0';
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  /** 打开环境光提醒时复位「本会话已关闭提醒」的两个标记，对齐上游 `resetDayNightReminderDismissal()`。 */
  private setReaderAutoSuggestDayNight(enabled: boolean): void {
    this.readerAutoSuggestDayNight = enabled === true;
    if (enabled) {
      this.readerDayNightReminderDismissedDark = false;
      this.readerDayNightReminderDismissedLight = false;
    }
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  /** 禁用返回键；上游 UI 侧无消费点，本地只做可配 + 落库 + 随备份（见 KNOWN-ISSUES KI-A3）。 */
  private setReaderDisableReturnKey(enabled: boolean): void {
    this.readerDisableReturnKey = enabled === true;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  /** 自动换源开关；上游 `autoChangeSource`（`ReadSettings.kt:42`），消费点在打开在线书目录失败时。 */
  private setReaderAutoChangeSource(enabled: boolean): void {
    this.readerAutoChangeSource = enabled === true;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  /** 换源按钮默认整书换源；上游 `defaultSourceChangeAll`（`ReadSettings.kt:15`）。 */
  private setReaderDefaultSourceChangeAll(enabled: boolean): void {
    this.readerDefaultSourceChangeAll = enabled === true;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  /**
   * 阅读亮度：夹 0..100。
   * 上游 `ReadSettings.kt:22 readBrightness: Int = 100` + `ReadSettingsRepository.kt:91-92
   * setReadBrightness(value) = putInt(PreferKey.brightness, value)` 是直接写入不夹取，
   * `ReadBookController.kt:3179-3187` 按 `readBrightness / 100f` 设窗口亮度，0 即全黑。
   * 本地原先夹 1..100，比上游少一档，拖到最左仍是 1% 而不是 0%。
   */
  private setReaderReadBrightness(value: number): void {
    this.readerReadBrightness = Math.max(0, Math.min(100, Math.round(value)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderShowBrightnessView(value: string): void {
    this.readerShowBrightnessView = value === '1' || value === '2' ? value : '0';
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderBrightnessVwPos(value: string): void {
    this.readerBrightnessVwPos = value === '0' ? '0' : '1';
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  /** 亮度跟随系统开关；上游 `ReadBookIntent.ToggleBrightnessAuto`（`ReadBookViewModel.kt:1007`）。 */
  private setReaderBrightnessAuto(enabled: boolean): void {
    this.readerBrightnessAuto = enabled !== false;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  /** 正文行高适配开关；上游 `ConfigUpdate.ReadBodyToLh`（`ReadBookContract.kt:1958`）。 */
  private setReaderReadBodyToLh(enabled: boolean): void {
    this.readerReadBodyToLh = enabled !== false;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  /** 自定义中文分行开关；上游 `ConfigUpdate.UseZhLayout`（`ReadBookContract.kt:1973`）。只改分页输入，不重读章节。 */
  private setReaderUseZhLayout(enabled: boolean): void {
    this.readerUseZhLayout = enabled === true;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  /** 正文避让显示缺口；上游 `ReadConfigIntent.PaddingDisplayCutoutsChanged`（`ReadConfigViewModel.kt:111`）。 */
  private setReaderPaddingDisplayCutouts(enabled: boolean): void {
    this.readerPaddingDisplayCutouts = enabled === true;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  /** 适配特殊样式；上游 `ConfigUpdate.AdaptSpecialStyle`，改动会改变 `[newpage]`/`<usehtml>` 的解释方式，需重读章节。 */
  private setReaderAdaptSpecialStyle(enabled: boolean): void {
    this.readerAdaptSpecialStyle = enabled !== false;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
    this.reloadSelectedChapterForTransform();
  }

  private setReaderReadMenuBottomCornerRadius(value: number): void {
    this.readerReadMenuBottomCornerRadius = Math.max(0, Math.min(32, Math.round(value)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderReadMenuFloatingBottomBar(enabled: boolean): void {
    this.readerReadMenuFloatingBottomBar = enabled;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderReadMenuBottomBarBlurMode(value: number): void {
    this.readerReadMenuBottomBarBlurMode = Math.max(0, Math.min(2, Math.round(value)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderReadMenuBottomBarBlurStyle(value: number): void {
    this.readerReadMenuBottomBarBlurStyle = value === 1 ? 1 : 0;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderReadMenuBottomBarLiquidGlassButtons(enabled: boolean): void {
    this.readerReadMenuBottomBarLiquidGlassButtons = enabled;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderReadMenuBlurAlpha(value: number): void {
    this.readerReadMenuBlurAlpha = Math.max(0, Math.min(100, Math.round(value)));
    this.readerSettingsRevision += 1;
    // 上游 `ApplyReadSettingUseCase.kt:20-26`：`ReadConfigIntent.ReadMenuBlurAlphaChanged`
    // 与 `ReadSliderModeChanged` / `ShowReadTitleAdditionChanged` / `ShowMenuIconChanged`
    // 四个意图都发 `postEvent(EventBus.UPDATE_READ_ACTION_BAR, true)`。
    EventBus.post(UPDATE_READ_ACTION_BAR, true);
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderReadMenuTopBarTitleCapsule(enabled: boolean): void {
    this.readerReadMenuTopBarTitleCapsule = enabled;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  /** 标题栏显示方式只接受上游四值 "0"-"3"，其余回默认 "1"。 */
  private setReaderTitleBarMode(value: string): void {
    this.readerTitleBarMode = ['0', '1', '2', '3'].includes(value) ? value : '1';
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderTitleBarCompact(enabled: boolean): void {
    this.readerTitleBarCompact = enabled;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderTitleBarIconStyle(value: number): void {
    this.readerTitleBarIconStyle = Math.max(0, Math.min(2, Math.round(value)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderReadMenuTopBarBlurMode(value: number): void {
    this.readerReadMenuTopBarBlurMode = Math.max(0, Math.min(2, Math.round(value)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderReadMenuTopBarBlurStyle(value: number): void {
    this.readerReadMenuTopBarBlurStyle = value === 1 ? 1 : 0;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderReadMenuTopBarLiquidGlassButtons(enabled: boolean): void {
    this.readerReadMenuTopBarLiquidGlassButtons = enabled;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderReadMenuTopBarMergeButtons(enabled: boolean): void {
    this.readerReadMenuTopBarMergeButtons = enabled;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderReadBarStyle(value: number): void {
    this.readerReadBarStyle = Math.max(0, Math.min(2, Math.round(value)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderShowMenuIcon(enabled: boolean): void {
    this.readerShowMenuIcon = enabled === true;
    this.readerSettingsRevision += 1;
    // 同 `setReaderReadMenuBlurAlpha`：上游这四个意图都发 `UPDATE_READ_ACTION_BAR`。
    EventBus.post(UPDATE_READ_ACTION_BAR, true);
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderShowReadTitleAddition(enabled: boolean): void {
    this.readerShowReadTitleAddition = enabled === true;
    this.readerSettingsRevision += 1;
    EventBus.post(UPDATE_READ_ACTION_BAR, true);
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  /** 菜单不透明度夹 0-100，对齐上游 `ReadSettings.kt:13` 的默认值 100。 */
  private setReaderMenuAlpha(value: number): void {
    this.readerMenuAlpha = Math.max(0, Math.min(100, Math.round(value)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderReadMenuPaletteStyle(value: string): void {
    // 空串（跟随系统）是合法值，其余交给数据层白名单过滤。
    this.readerMenuPaletteStyle = value;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderReadMenuColorMode(value: number): void {
    this.readerMenuColorMode = Math.max(0, Math.min(1, Math.round(value)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderReadMenuBgColor(value: string): void {
    // 空串表示未设置，颜色交给数据层 normalizeOptionalHexColor 过滤。
    this.readerMenuBgColor = value;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderReadMenuBgColorNight(value: string): void {
    // 空串表示未设置，颜色交给数据层 normalizeOptionalHexColor 过滤。
    this.readerMenuBgColorNight = value;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderReadMenuContainerColor(value: string): void {
    // 空串表示未设置，颜色交给数据层 normalizeOptionalHexColor 过滤。
    this.readerMenuContainerColor = value;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderReadMenuContainerColorNight(value: string): void {
    // 空串表示未设置，颜色交给数据层 normalizeOptionalHexColor 过滤。
    this.readerMenuContainerColorNight = value;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderReadMenuAccentColor(value: string): void {
    // 空串表示未设置，颜色交给数据层 normalizeOptionalHexColor 过滤。
    this.readerMenuAccentColor = value;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderReadMenuAccentColorNight(value: string): void {
    // 空串表示未设置，颜色交给数据层 normalizeOptionalHexColor 过滤。
    this.readerMenuAccentColorNight = value;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderShowTitleBarIcons(value: boolean): void {
    this.readerShowTitleBarIcons = value === true;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  /** 浮动图标位置夹在 0-3（上游 `ReadBookConfig.kt:116` 的 coerceIn(0, 3)）。 */
  private setReaderTitleBarIconPosition(value: number): void {
    this.readerTitleBarIconPosition = Number.isFinite(value)
      ? Math.max(0, Math.min(3, Math.round(value))) : 3;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderReadMenuFloatingIconLiquidGlass(value: boolean): void {
    this.readerReadMenuFloatingIconLiquidGlass = value === true;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  /** 浮动图标行按钮池整体替换（与顶栏操作按钮同构）。 */
  private setReaderFloatingIcons(value: ReaderBottomActionConfig[]): void {
    this.readerFloatingIcons = value.map(
      (item: ReaderBottomActionConfig): ReaderBottomActionConfig => ({ id: item.id, enabled: item.enabled })
    );
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderTitleBarCustomIcons(value: string): void {
    this.readerTitleBarCustomIcons = value;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderReadMenuCustomIcons(value: string): void {
    this.readerReadMenuCustomIcons = value;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderReadMenuBorderWidth(value: number): void {
    if (!Number.isFinite(value)) {
      return;
    }
    this.readerMenuBorderWidth = Math.max(0, Math.min(4, Math.round(value)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderReadMenuBorderColor(value: string): void {
    this.readerMenuBorderColor = typeof value === 'string' ? value : '';
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderReadMenuBorderColorNight(value: string): void {
    this.readerMenuBorderColorNight = typeof value === 'string' ? value : '';
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderReadMenuBlurRadius(value: number): void {
    if (!Number.isFinite(value)) {
      return;
    }
    this.readerMenuBlurRadius = Math.max(0, Math.min(32, Math.round(value)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderReadMenuTextColor(value: string): void {
    this.readerMenuTextColor = typeof value === 'string' ? value : '';
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderReadMenuTextColorNight(value: string): void {
    this.readerMenuTextColorNight = typeof value === 'string' ? value : '';
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderReadMenuBlurColor(value: string): void {
    this.readerMenuBlurColor = typeof value === 'string' ? value : '';
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderReadMenuBlurColorNight(value: string): void {
    this.readerMenuBlurColorNight = typeof value === 'string' ? value : '';
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) {
      this.persistReaderSettings();
    }
  }

  private setReaderReadingAnchorEnabled(enabled: boolean): void {
    this.readerReadingAnchorEnabled = enabled;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderReadAloudDetachReminderEnabled(enabled: boolean): void {
    this.readerReadAloudDetachReminderEnabled = enabled;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderSwipeToAddBookmark(enabled: boolean): void {
    this.readerSwipeToAddBookmark = enabled;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }
  /** 调整阅读页书签角标宽度；0 表示不显示角标（与上游一致）。 */
  private setReaderBookmarkBadgeSize(value: number): void {
    this.readerBookmarkBadgeSize = Math.max(0, Math.min(50, Math.round(value)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }
  /**
   * 选一张本地图片作为阅读页书签角标。
   * 图片先复制进应用私有目录（系统选择器的授权是临时的），再把路径写进设置；
   * 旧图片在切换成功后删除，避免私有目录累积。
   */
  private async pickReaderBookmarkBadgeImage(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    let picked: string | undefined = undefined;
    try {
      picked = await appContainer().readerBookmarkBadge.chooseImage(context);
    } catch (error) {
      const message = error instanceof Error ? error.message : '选择书签角标图片失败';
      this.showUnavailableAction(message);
      return;
    }
    if (picked === undefined) { return; }
    const previous = this.readerBookmarkBadgeImage;
    this.readerBookmarkBadgeImage = picked;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
    if (previous.length > 0 && previous !== picked) {
      appContainer().readerBookmarkBadge.removeImage(previous);
    }
  }
  /** 选择日间/夜间背景图片；换图时删掉上一张副本。 */
  private async pickReaderBackgroundImage(night: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    let picked: string | undefined = undefined;
    try {
      picked = await appContainer().readerBackgroundImage.chooseImage(context);
    } catch (error) {
      const message = error instanceof Error ? error.message : '选择背景图片失败';
      this.showUnavailableAction(message);
      return;
    }
    if (picked === undefined) { return; }
    const previous = night ? this.readerBgStrNight : this.readerBgStr;
    const previousType = night ? this.readerBgTypeNight : this.readerBgType;
    this.setReaderBackgroundImage(picked, night);
    // 只有上一张也是本仓储的图片副本时才删；如果上一张是纯色就没什么可删。
    if (previousType !== 0 && previous.length > 0 && previous !== picked) {
      appContainer().readerBackgroundImage.removeImage(previous);
    }
  }
  /** 恢复默认书签角标：清空设置并删掉私有目录里的图片副本。 */
  private resetReaderBookmarkBadgeImage(): void {
    const previous = this.readerBookmarkBadgeImage;
    this.readerBookmarkBadgeImage = '';
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
    if (previous.length > 0) { appContainer().readerBookmarkBadge.removeImage(previous); }
  }
  private setReaderSelectText(enabled: boolean): void {
    this.readerSelectText = enabled;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }
  private setReaderSliderVibrator(enabled: boolean): void {
    this.readerSliderVibrator = enabled;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }
  private setReaderSelectVibrator(enabled: boolean): void {
    this.readerSelectVibrator = enabled;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }
  private setReaderChineseConverterType(value: number): void {
    this.readerChineseConverterType = value === 1 ? 1 : (value === 2 ? 2 : 0);
    // 正文管线是静态方法，注入后需要重读当前章节才会体现，由调用方负责刷新。
    appContainer().book.setChineseConverterType(this.readerChineseConverterType);
    appContainer().replaceRule.setChineseConverterType(this.readerChineseConverterType);
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
    // 正文是按已转换结果缓存的，档位变了必须重读，否则要等下次翻页才生效。
    this.reloadSelectedChapterForTransform();
  }
  /** 移除重复标题：写 BookRepository 的按章节缓存并重读当前章，正文首行即时变化。 */
  private setRemoveRepeatedTitle(enabled: boolean): void {
    const chapterIndex = Math.max(0, this.selectedBook.chapterIndex ?? 0);
    appContainer().book.setRemoveRepeatedTitle(this.selectedBook.id, chapterIndex, enabled);
    this.readerRemoveRepeatedTitle = enabled;
    // 开关是正文管线的输入，必须重读当前章才体现（同简繁转换）。
    this.reloadSelectedChapterForTransform();
  }
  /** 颜色类设置统一走这里：只改显示，不重读正文，因此不必触发章节重载。 */
  private setReaderTextColor(value: string, night: boolean): void {
    if (night) { this.readerTextColorNight = value; } else { this.readerTextColor = value; }
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }
  private setReaderTextAccentColor(value: string, night: boolean): void {
    if (night) { this.readerTextAccentColorNight = value; } else { this.readerTextAccentColor = value; }
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }
  /**
   * 自定义背景色。传空串表示清除自定义、回落到 paperIndex 的六个内置方案，
   * 因此不能像其他颜色那样在空串时回落默认色。
   */
  private setReaderBackgroundColor(value: string, night: boolean): void {
    if (night) { this.readerBgStrNight = value; } else { this.readerBgStr = value; }
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }
  /** 自定义背景图片：设置时同时把 bgType 置 2，清除时回到 0 并清空路径。 */
  private setReaderBackgroundImage(path: string, night: boolean): void {
    if (night) {
      this.readerBgStrNight = path;
      this.readerBgTypeNight = path.length > 0 ? 2 : 0;
    } else {
      this.readerBgStr = path;
      this.readerBgType = path.length > 0 ? 2 : 0;
    }
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }
  private setReaderBgAlpha(value: number): void {
    this.readerBgAlpha = Math.max(0, Math.min(100, Math.round(value)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }
  private setReaderDarkStatusIcon(enabled: boolean, night: boolean): void {
    if (night) { this.readerDarkStatusIconNight = enabled; } else { this.readerDarkStatusIcon = enabled; }
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }
  // 标题排版：改样式只影响排版与绘制，不需要重读章节内容。
  private setReaderTitleMode(value: number): void {
    this.readerTitleMode = Math.max(0, Math.min(2, Math.round(value)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }
  private setReaderTitleSize(value: number): void {
    this.readerTitleSize = Math.max(0, Math.min(100, Math.round(value)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }
  private setReaderTitleSizeRelative(relative: boolean): void {
    this.readerTitleSizeRelative = relative;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }
  private setReaderTitleSpacing(top: number, bottom: number): void {
    this.readerTitleTopSpacing = Math.max(0, Math.min(100, Math.round(top)));
    this.readerTitleBottomSpacing = Math.max(0, Math.min(100, Math.round(bottom)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }
  private setReaderTitleColor(value: string, night: boolean): void {
    if (night) { this.readerTitleColorNight = value; } else { this.readerTitleColor = value; }
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }
  private setReaderTitleBold(value: number): void {
    this.readerTitleBold = Math.max(0, Math.min(900, Math.round(value)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }
  private setReaderTitleLineSpacing(extra: number, sub: number): void {
    this.readerTitleLineSpacingExtra = Math.max(0, Math.min(20, Math.round(extra)));
    this.readerTitleLineSpacingSub = Math.max(0, Math.min(20, Math.round(sub)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }
  private setReaderTitleSegScaling(value: number): void {
    // 上游 titleSegScaling 负值非法回落 1、上限 2（ReadBookConfig.kt:283-286）。
    this.readerTitleSegScaling = value < 0 ? 1 : Math.max(1, Math.min(2, value));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }
  private setReaderTitleSegType(value: number): void {
    this.readerTitleSegType = Math.max(0, Math.min(3, Math.round(value)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }
  private setReaderTitleSegDistance(value: number): void {
    this.readerTitleSegDistance = Math.max(0, Math.min(100, Math.round(value)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }
  private setReaderTitleSegFlag(value: string): void {
    this.readerTitleSegFlag = value;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }
  private setReaderMaxLengthWithNoToc(value: number): void {
    this.readerMaxLengthWithNoToc = Math.max(3000, Math.min(100000, Math.round(value)));
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }
  private setReaderTocUseReplace(enabled: boolean): void {
    this.readerTocUseReplace = enabled;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderTocShowWordCount(enabled: boolean): void {
    this.readerTocShowWordCount = enabled;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderClickImageBehavior(value: string): void {
    this.readerClickImageBehavior = ['0', '1', '2', '3', '4'].includes(value) ? value : '2';
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderClickRegionActions(actions: string[]): void {
    this.readerClickRegionActions = actions.slice(0, 9);
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderHideStatusBar(enabled: boolean): void {
    this.readerHideStatusBar = enabled;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private setReaderHideNavigationBar(enabled: boolean): void {
    this.readerHideNavigationBar = enabled;
    this.readerSettingsRevision += 1;
    if (this.readerSettingsLoaded) { this.persistReaderSettings(); }
  }

  private closeReaderImagePreview(): void {
    this.readerImagePreviewOpen = false;
  }

  private async restoreImportedBooks(context: Context): Promise<void> {
    this.bookGroups = await appContainer().bookGroup.load(context);
    const importedBooks = await appContainer().book.loadImportedBooks(context);
    let needsMigration = false;
    const groupNames = this.bookGroups.filter((group: BookGroup) => group.groupId > 0)
      .map((group: BookGroup) => group.groupName);
    const migratedBooks = importedBooks.map((book: Book): Book => {
      if (book.groupNames !== undefined) { return book; }
      needsMigration = true;
      const legacyName = book.groupName?.trim() ?? '';
      const matched = groupNames.includes(legacyName) ? [legacyName] : [];
      // v12 曾把 Android customTag 放在 groupName；未知名称迁回独立自定义标签。
      const customTag = matched.length > 0 || legacyName.length === 0 || legacyName === '本地未分组'
        ? book.customTag : (book.customTag?.trim().length ? book.customTag : legacyName);
      return appContainer().book.withShelfMetadata(book, matched,
        matched.length > 0 ? matched.join('、') : '本地未分组', customTag);
    });
    // 批8（r362）：按 notShelf 位（type & 1024）把未上架的书分流出来，
    // 书架 / 分组计数 / 本地搜索结果都只认 this.books（对齐上游 BookDao.kt:741）。
    this.notShelfBooks = migratedBooks.filter((book: Book) => book.notShelf === true);
    this.books = migratedBooks.filter((book: Book) => book.notShelf !== true);
    if (needsMigration) {
      try {
        await appContainer().book.saveImportedBooks(context, migratedBooks.filter((book: Book) => appContainer().book.isPersistableBook(book)));
      } catch (_) {
        this.showUnavailableAction('书架分组兼容字段迁移失败；现有书目仍已加载');
      }
    }
    // 批3（r359）：上游 BookshelfViewModel.kt:783-789 —— 书架首次加载完成后，
    // 若偏好里开了「自动刷新目录」就触发一次全量目录更新（同一次启动只刷一次）。
    this.maybeAutoRefreshOnlineToc(context);
  }

  /**
   * 批3（r359）：自动刷新目录的**发送侧**。
   *
   * 上游把这件事拆成两半：
   * - 发送侧 `ui/main/MainActivity.kt:411-417`：`if (otherSettingsGateway.currentSettings.autoRefresh
   *   && !isAutoRefreshedBook) viewModel.upAllBookToc()`，其中 `isAutoRefreshedBook` 取自
   *   `savedInstanceState?.getBoolean("isAutoRefreshedBook")`（`MainActivity.kt:1116-1119` 回存），
   *   寿命等同「本次启动」；
   * - 接收侧 `ui/main/bookshelf/BookshelfViewModel.kt:756-760`：`FlowEventBus.with<Unit>(UP_ALL_BOOK_TOC)`
   *   → `upAllBookToc()`（`:1158`）→ `addToWaitUp(bookRepository.getHasUpdateBooks())`。
   *
   * 本地没有「Activity 重建」这层，`AppStorage` 布尔键的寿命与 `savedInstanceState` 等价，
   * 所以门放在这里；候选集的筛选与入队留在接收侧 `onUpAllBookTocRequested()`。
   *
   * 注意门用的是 `bookshelfLayout.autoRefreshBook` 而不是 `otherSettings.autoRefresh`：
   * 上游 `autoRefresh` 是「书架自动刷新目录」开关（`BookshelfSettings.autoRefreshBook` 的同源键），
   * 本地把它落在 `BookshelfLayout` 里，见 `model/BookshelfLayout.ets:59`。
   */
  private maybeAutoRefreshOnlineToc(context: Context): void {
    if (!this.bookshelfLayout.autoRefreshBook) { return; }
    if (AppStorage.get<boolean>(TOC_AUTO_REFRESHED_THIS_LAUNCH) === true) { return; }
    AppStorage.setOrCreate(TOC_AUTO_REFRESHED_THIS_LAUNCH, true);
    // 上游这里是 `viewModel.upAllBookToc()`，即**只发事件**，由书架侧决定候选集。
    EventBus.post(UP_ALL_BOOK_TOC, true);
  }

  /**
   * 批4（r372）：`UP_ALL_BOOK_TOC` 的**接收侧**，对齐上游 `BookshelfViewModel.upAllBookToc()`。
   *
   * 候选集 = 上游 `BookDao.getHasUpdateBooks()`：非本地书 + 允许更新 + 距上次检查超过 10 分钟
   * （本地 `RefreshTocUseCase.needsCheck` 是同口径）。
   */
  private onUpAllBookTocRequested(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const candidates: string[] = [];
    for (const book of this.books) {
      if (!RefreshTocUseCase.needsCheck(book)) { continue; }
      const key = book.contentPath ?? '';
      if (key.length > 0) { candidates.push(key); }
    }
    if (candidates.length === 0) { return; }
    TocRefreshQueue.add(candidates, (bookUrl: string) => this.refreshOnlineToc(context, bookUrl));
  }

  /**
   * 批3（r359）：单本书的刷新动作，交给 TocRefreshQueue 并发跑。
   * 界面照上游 markBookUpdateStarted/Finished 的口径：成功后原位替换 this.books 里那一本（不整体重排），
   * 失败只记日志——单本失败不能打断整批，也不能把书架上的其它书换成旧对象。
   */
  private async refreshOnlineToc(context: Context, bookUrl: string): Promise<void> {
    try {
      const outcome: TocRefreshOutcome = await RefreshTocUseCase.execute(context, bookUrl);
      const updated = outcome.book;
      if (updated === undefined) { return; }
      const key = updated.contentPath ?? bookUrl;
      const nextBooks: Book[] = this.books.map((book: Book) =>
        (book.contentPath ?? '') === key ? updated : book);
      this.books = nextBooks;
      if ((this.selectedBook.contentPath ?? '') === key) {
        this.selectedBook = updated;
      }
    } catch (e) {
      // AppLog 已由用例写过一行；这里补上「哪本书」，便于在日志里对号。
      console.error(`[Index] 刷新目录失败 ${bookUrl}: ${e instanceof Error ? e.message : String(e)}`);
    }
  }

  /**
   * 本地备份入口：整段过程放进备份/恢复锁，对齐上游 `Backup.kt:138` 的 `backupLocked`。
   * 上游 `backupLocked` 就是「withLock { backup(...) }」的薄包装，这里保持同一形状，
   * 真正的流程留在 `runLocalBackup`，避免把锁的语义和备份逻辑混在一起。
   */
  private async createLocalBackup(): Promise<void> {
    await BackupRestoreLock.withLock(async (): Promise<void> => {
      await this.runLocalBackup();
    });
  }

  private async runLocalBackup(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined || this.backupBusy) { return; }
    this.backupBusy = true;
    this.backupStatusMessage = '';
    // 对齐上游 `Backup.kt:146-149`：`backup()` 一进来就写 lastBackup，再删旧工作目录。
    // 时机在动手之前，所以中途失败（用户取消保存框、写盘出错、上传失败）也算「本次备份已尝试」，
    // 自动备份不会因为一次失败而在同一天里反复重试；成功路径末尾还会再写一次，值更准。
    await this.markBackupDone(context);
    let zipPath = '';
    let savedLocally = false;
    // 提到 try 外：finally 里的上传与清理要用同一个名字，避免跨零点算出两个文件名。
    const fileName = appContainer().backup.backupFileName(this.webDavSettings.onlyLatestBackup,
      this.webDavSettings.deviceName);
    try {
      const localBooks = this.books.filter((book: Book) => appContainer().book.isPersistableBook(book));
      const settings = await appContainer().readerSettings.load(context);
      const bookshelfLayout = await appContainer().bookshelfLayout.load(context);
      zipPath = await appContainer().backup.buildBackupArchive(context, localBooks, settings,
        bookshelfLayout, this.backupIgnoreScope(), this.themeMode, this.themePaletteIndex, this.themeCustomColors);
      // 已记住备份目录时直接写进去，不再弹系统保存框（对齐上游固定备份路径）。
      const backupDir = this.webDavSettings.backupPath.trim();
      let uri: string | undefined = undefined;
      if (backupDir.length > 0) {
        const directPath = backupDir.endsWith('/') ? `${backupDir}${fileName}` : `${backupDir}/${fileName}`;
        try {
          const input = fileIo.openSync(zipPath, fileIo.OpenMode.READ_ONLY);
          try {
            // 带 TRUNC：固定目录下同名文件要整体覆盖，否则新包比旧包短会留下旧尾部。
            const output = fileIo.openSync(directPath,
              fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
            try {
              fileIo.copyFileSync(input.fd, output.fd);
            } finally {
              fileIo.closeSync(output);
            }
          } finally {
            fileIo.closeSync(input);
          }
          savedLocally = true;
          this.backupStatusMessage = `Android 兼容 ZIP 已保存到 ${fileName}。`;
        } catch (error) {
          // 目录授权失效（换机、清数据、用户删目录）时回落到系统保存框，不让备份直接失败。
          console.error(`[Index] 写入备份目录失败，回落到保存框: ${error}`);
        }
      }
      if (!savedLocally) {
        const options = new picker.DocumentSaveOptions();
        options.newFileNames = [fileName];
        options.fileSuffixChoices = ['Legado Android 兼容备份|.zip'];
        const uris = await new picker.DocumentViewPicker(context).save(options);
        uri = uris[0];
      }
      if (uri !== undefined) {
        const input = fileIo.openSync(zipPath, fileIo.OpenMode.READ_ONLY);
        try {
          const output = fileIo.openSync(uri, fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
          try {
            fileIo.copyFileSync(input.fd, output.fd);
          } finally {
            fileIo.closeSync(output);
          }
        } finally {
          fileIo.closeSync(input);
        }
        savedLocally = true;
        this.backupStatusMessage = 'Android 兼容 ZIP 已保存到你选择的位置。';
      }
      if (savedLocally) {
        await this.markBackupDone(context);
      }
    } catch (error) {
      this.backupStatusMessage = error instanceof Error ? `创建备份失败：${error.message}` : '创建备份失败';
    } finally {
      if (zipPath.length > 0) {
        // 先本地后 WebDAV：本地 picker 可能被取消，反过来先传远端会留下「远端有、本地没有」的备份。
        // 同步模式 both 且已配置凭据时，本地成功后顺手上传同一份 zip；未配置则静默跳过，
        // 避免每次本地备份都弹一条「账号或密码为空」的失败提示。
        // 判据从「等于 both」放宽到「不是 local」：新增的『仅 WebDAV』档也要在本地保存后上传。
        if (savedLocally && this.webDavSettings.backupSyncMode !== 'local' &&
          isWebDavConfigured(this.webDavSettings)) {
          try {
            await WebDavSync.uploadBackup(context, zipPath, fileName);
            await this.markBackupDone(context);
            await this.cleanupOldBackups(fileName);
            await this.uploadBackgroundsAfterBackup(context);
          } catch (error) {
            // 上游 Backup.kt:322 的 both 分支同样只记日志、不外抛：本地成功不该被 WebDAV 失败判为失败。
            console.error(`[Index] WebDAV 上传失败: ${error}`);
            this.backupStatusMessage = `${this.backupStatusMessage} WebDAV 上传失败：${error instanceof Error ? error.message : String(error)}`;
          }
        }
        try { fileIo.unlinkSync(zipPath); } catch (error) { console.error(`[Index] 清理临时 zip 失败: ${error}`); }
      }
      this.backupBusy = false;
    }
  }

  /**
   * 备份收尾：把本地背景图补传远端 background/，对齐上游 `Backup.kt:346-356`。
   * 上游在 `backup()` 末尾无条件调 `AppWebDav.upBgs(...)`，而 `upBgs` 自身在未授权时直接返回；
   * 这里同样只在已配置凭据时才走网络，失败只记日志 —— 背景图传不上不该让备份判失败。
   */
  private async uploadBackgroundsAfterBackup(context: Context): Promise<void> {
    if (!isWebDavConfigured(this.webDavSettings)) { return; }
    try {
      const uploaded = await WebDavSync.uploadBackgrounds(context, this.allBackgroundImagePaths());
      if (uploaded > 0) {
        console.info(`[Index] 已补传 ${uploaded} 张背景图到 WebDAV。`);
      }
    } catch (error) {
      console.error(`[Index] 上传背景图失败: ${error}`);
    }
  }

  /**
   * 每日自动备份，对齐上游 `Backup.kt:113-135` 的 `shouldBackup()` + `autoBack()`。
   * 上游判据是「距上次备份超过 1 天」，且同一文件名在远端已存在时只刷新本地记录、
   * 不重复上传（`hasBackUp(backupZipFileName)` 分支）。
   * 触发点：上游在 `MainActivity.onDestroy` 与阅读页 `onPause` 各调一次，
   * 本地统一挂在应用退到后台（`EntryAbility.onBackground` 发出的 autoBackup 事件）上。
   * 全程静默：失败只记日志，不打断用户。
   */
  private async autoBackupIfDue(): Promise<void> {
    if (this.backupBusy) { return; }
    const lastBackup = this.webDavSettings.lastBackupTime;
    if (lastBackup + 24 * 60 * 60 * 1000 >= Date.now()) { return; }
    // 对齐上游 `Backup.kt:119-135`：锁外先粗判一次，进锁后再判一次，
    // 避免排队期间别的操作刚备份完又被这一轮重复上传。
    await BackupRestoreLock.withLock(async (): Promise<void> => {
      await this.runAutoBackupIfDue();
    });
  }

  private async runAutoBackupIfDue(): Promise<void> {
    const lastBackup = this.webDavSettings.lastBackupTime;
    if (lastBackup + 24 * 60 * 60 * 1000 >= Date.now()) { return; }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    this.backupBusy = true;
    // 对齐上游 `Backup.kt:146-149`：进 `backup()` 就写 lastBackup，失败也算「本次已尝试」。
    // 这里必须写在建包之前 —— 写在成功分支里的话，远端探测失败或上传抛错会让
    // 24 小时窗口一直不推进，退到后台就反复重试同一份备份。
    await this.markBackupDone(context);
    let zipPath = '';
    try {
      const localBooks = this.books.filter((book: Book) => appContainer().book.isPersistableBook(book));
      const settings = await appContainer().readerSettings.load(context);
      const bookshelfLayout = await appContainer().bookshelfLayout.load(context);
      zipPath = await appContainer().backup.buildBackupArchive(context, localBooks, settings,
        bookshelfLayout, this.backupIgnoreScope(), this.themeMode, this.themePaletteIndex, this.themeCustomColors);
      const fileName = appContainer().backup.backupFileName(this.webDavSettings.onlyLatestBackup,
        this.webDavSettings.deviceName);
      // 已配置 WebDAV 且远端已有同名包时只刷新本地记录，不重复上传（上游同款分支）。
      if (isWebDavConfigured(this.webDavSettings)) {
        let exists = false;
        try {
          exists = await WebDavSync.hasBackup(context, fileName);
        } catch (error) {
          console.error(`[Index] 自动备份探测远端失败: ${error}`);
        }
        if (!exists) {
          await WebDavSync.uploadBackup(context, zipPath, fileName);
          await this.cleanupOldBackups(fileName);
          await this.uploadBackgroundsAfterBackup(context);
        }
        await this.markBackupDone(context);
      } else {
        // 未配置 WebDAV 时退化为本地备份：有固定备份目录才写，没有就跳过（不能静默弹系统保存框）。
        const backupDir = this.webDavSettings.backupPath.trim();
        if (backupDir.length > 0) {
          const directPath = backupDir.endsWith('/') ? `${backupDir}${fileName}` : `${backupDir}/${fileName}`;
          const input = fileIo.openSync(zipPath, fileIo.OpenMode.READ_ONLY);
          try {
            const output = fileIo.openSync(directPath,
              fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
            try {
              fileIo.copyFileSync(input.fd, output.fd);
            } finally {
              fileIo.closeSync(output);
            }
          } finally {
            fileIo.closeSync(input);
          }
          await this.markBackupDone(context);
        }
      }
    } catch (error) {
      console.error(`[Index] 自动备份失败: ${error}`);
    } finally {
      if (zipPath.length > 0) {
        try { fileIo.unlinkSync(zipPath); } catch (error) { console.error(`[Index] 清理自动备份临时 zip 失败: ${error}`); }
      }
      this.backupBusy = false;
    }
  }

  /** 记录最近一次成功备份的时间戳，供启动时的「自动检查新备份」比对。 */
  private async markBackupDone(context: Context): Promise<void> {
    const next: WebDavSettings = cloneWebDavSettings(this.webDavSettings);
    next.lastBackupTime = Date.now();
    this.webDavSettings = next;
    try {
      await WebDavConfigStore.save(context, next);
    } catch (error) {
      console.error(`[Index] 记录备份时间失败: ${error}`);
    }
  }

  /**
   * 只保留最新备份：开着开关时清掉除 keep 之外的 backup 文件。
   * 远端一定清；本地只在用户显式选过备份目录时清（那是我们自己的目录），
   * picker 保存的位置不属于我们，绝不删用户文件。
   */
  private async cleanupOldBackups(keep: string): Promise<void> {
    if (!this.webDavSettings.onlyLatestBackup) { return; }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    try {
      if (isWebDavConfigured(this.webDavSettings)) {
        await WebDavSync.deleteOtherBackups(context, keep);
      }
    } catch (error) {
      console.error(`[Index] 清理远端旧备份失败: ${error}`);
    }
    const backupDir = this.webDavSettings.backupPath.trim();
    if (backupDir.length === 0) { return; }
    try {
      const names = fileIo.listFileSync(backupDir);
      for (const name of names) {
        // 只认我们自己生成的 backup*.zip，目录里别的文件一律不碰。
        if (name === keep || !name.startsWith('backup') || !name.endsWith('.zip')) { continue; }
        try { fileIo.unlinkSync(`${backupDir}/${name}`); } catch (error) {
          console.error(`[Index] 删除旧备份 ${name} 失败: ${error}`);
        }
      }
    } catch (error) {
      console.error(`[Index] 列出备份目录失败: ${error}`);
    }
  }

  /** 同时备份：本地保存成功后无条件上传，不看 backupSyncMode（上游的「两者都备」是显式动作）。 */
  private async createLocalBackupBoth(): Promise<void> {
    await BackupRestoreLock.withLock(async (): Promise<void> => {
      await this.runLocalBackupBoth();
    });
  }

  private async runLocalBackupBoth(): Promise<void> {
    const before = this.webDavSettings.backupSyncMode;
    // temporarily 设为 both 复用同一条流水线；结束后恢复用户设置。
    const next: WebDavSettings = cloneWebDavSettings(this.webDavSettings);
    next.backupSyncMode = 'both';
    this.webDavSettings = next;
    try {
      // 已在锁内，直接走不带锁的实现，否则会自己等自己。
      await this.runLocalBackup();
    } finally {
      const restore: WebDavSettings = cloneWebDavSettings(this.webDavSettings);
      restore.backupSyncMode = before;
      this.webDavSettings = restore;
    }
  }

  /**
   * 选一个目录作为固定备份位置。
   * 鸿蒙的目录授权是一次性的，必须 persistPermission 才能重启后继续写；
   * 权限声明在 module.json5（ohos.permission.FILE_ACCESS_PERSIST 是 system_grant，不弹框）。
   */
  /**
 * 目录实际能不能被应用写入：在目录下开一个探针文件再删掉。
 *
 * 不能用「picker 返回了 uri」当依据：系统目录选择器给的是 docs uri，
 * fileIo 只有部分 uri 能直接打开，实测在 Download 上写入报 13900002。
 */
private canWriteInto(dir: string): boolean {
    if (dir.length === 0) { return false; }
    const probePath = dir.endsWith('/') ? `${dir}legado-probe-${Date.now()}.txt` : `${dir}/legado-probe-${Date.now()}.txt`;
    try {
      const probe = fileIo.openSync(probePath,
        fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
      try {
        fileIo.writeSync(probe.fd, 'probe');
      } finally {
        fileIo.closeSync(probe);
      }
      fileIo.unlinkSync(probePath);
      return true;
    } catch (error) {
      console.error(`[Index] 目录不可写 ${dir}: ${error}`);
      return false;
    }
  }

  /**
   * 选固定备份目录。
   *
   * 两条路：用户选的目录若能直接写就用它；写不了（系统目录选择器给的 docs uri 应用侧
   * 常常只能读不能建文件）就退到「用户下载目录」——Environment.getUserDownloadDir()
   * 给出的是应用可写的沙箱路径，需要 READ_WRITE_DOWNLOAD_DIRECTORY 授权。
   * 两条都写不了时不编造成功，如实提示「仍会弹系统保存框」，备份流程自然回落。
   */
  private async chooseBackupPath(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    try {
      const options = new picker.DocumentSelectOptions();
      options.selectMode = picker.DocumentSelectMode.FOLDER;
      options.maxSelectNumber = 1;
      const uris = await new picker.DocumentViewPicker(context).select(options);
      const uri = uris[0];
      if (uri === undefined) { return; }
      try {
        await fileShare.persistPermission([{ uri: uri, operationMode: fileShare.OperationMode.READ_MODE |
          fileShare.OperationMode.WRITE_MODE }]);
      } catch (error) {
        // 授权失败仍可本次使用，只是重启后失效；不阻断用户。
        console.error(`[Index] 记住目录授权失败: ${error}`);
      }
      const writable = this.canWriteInto(uri);
      const next: WebDavSettings = cloneWebDavSettings(this.webDavSettings);
      next.backupPath = writable ? uri : '';
      await this.saveWebDavSettings(next);
      this.backupStatusMessage = writable ? '已记住备份目录，之后备份直接写入这里。'
        : '这个目录应用写不进去，已忽略；可改用「使用应用备份目录」。';
    } catch (error) {
      this.backupStatusMessage = error instanceof Error ? `选择备份目录失败：${error.message}` : '选择备份目录失败';
    }
  }

  /**
   * 把应用内的固定备份目录设为备份位置。
   *
   * 为什么不是系统「下载」目录：`Environment.getUserDownloadDir()` 要求
   * READ_WRITE_DOWNLOAD_DIRECTORY，而该权限在 HarmonyOS NEXT 的模拟器/部分设备上
   * 被系统直接判「not support」（实测 hilog：
   * `[SPC][PermissionDialog][Model] ohos.permission.READ_WRITE_DOWNLOAD_DIRECTORY not support`），
   * 拿不到授权。应用内 `filesDir/backups` 不需要任何权限，能稳定落盘，
   * 备份不再弹系统保存框——代价是文件在应用沙箱里，需要时用系统「文件」的
   * 应用目录入口或 WebDAV 取回。
   */
  private async useDownloadDirAsBackupPath(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    try {
      const dir = `${context.filesDir}/backups`;
      if (fileIo.accessSync(dir) === false) {
        fileIo.mkdirSync(dir);
      }
      if (!this.canWriteInto(dir)) {
        this.backupStatusMessage = '应用备份目录不可写，备份仍会弹系统保存框。';
        return;
      }
      const next: WebDavSettings = cloneWebDavSettings(this.webDavSettings);
      next.backupPath = dir;
      await this.saveWebDavSettings(next);
      this.backupStatusMessage = '已把备份目录设为应用内的 backups 目录，之后备份直接写入这里。';
    } catch (error) {
      this.backupStatusMessage = error instanceof Error ? `设置备份目录失败：${error.message}` : '设置备份目录失败';
    }
  }

  private async clearBackupPath(): Promise<void> {
    const next: WebDavSettings = cloneWebDavSettings(this.webDavSettings);
    next.backupPath = '';
    await this.saveWebDavSettings(next);
    this.backupStatusMessage = '已清除备份目录，之后每次备份都会弹系统保存框。';
  }

  /**
   * 导入旧版数据（十年前的备份格式），对齐上游 `ImportOldData.kt:28-98 importUri`。
   *
   * 上游两种形态：选中的是目录就遍历三份文件；选中的是文件就以它所在目录为根，
   * 按 `myBookShelf.json` / `myBookSource.json` / `myBookReplaceRule.json` 三个固定名去找。
   * 本地系统选择器一次只能给一种（`DocumentSelectMode.FILE` 或 `FOLDER`），所以这里先按
   * 文件选（上游 `BackupConfigScreen.kt:98-100` 的 `importOldLauncher` 就是 `OpenDocument` +
   * 通配符后缀不过滤），选中后把它所在目录当作根，三份文件都试着读。
   *
   * 三类各自的失败互相隔离（上游每类外面各包一层 `runCatching` + toast），
   * 一份坏了不影响另外两份，最后统一汇总报给用户。
   */
  private async importOldBookShelf(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined || this.backupBusy) { return; }
    this.backupBusy = true;
    try {
      const options = new picker.DocumentSelectOptions();
      // 对齐上游 `importOldLauncher.launch(arrayOf("*/*"))`，不过滤后缀。
      options.maxSelectNumber = 1;
      const uris = await new picker.DocumentViewPicker(context).select(options);
      const uri = uris[0];
      if (uri === undefined) { return; }
      const pickedName = uri.substring(uri.lastIndexOf('/') + 1);
      const rootDirectory = this.directoryOf(uri);
      // 三份文件都在 filesDir 下的临时子目录里读，避免直接对 docs uri 做多次读。
      const workDirectory = `${context.filesDir}/old-data-${Date.now()}`;
      let outcome: OldDataImportOutcome = {
        books: 0, bookSkipped: 0, sources: 0, sourceSkipped: 0, rules: 0, ruleSkipped: 0, nothingFound: true
      };
      try {
        fileIo.mkdirSync(workDirectory, true);
        const staged: Map<string, string> = new Map<string, string>();
        // 先收被选中的那一份（它可能就叫 myBookShelf.json，也可能只是用户随手选的一份）。
        const pickedTarget = `${workDirectory}/${pickedName}`;
        if (this.copyUriTo(uri, pickedTarget)) { staged.set(pickedName, pickedTarget); }
        // 再按三个固定名补齐同目录下的其它两份。
        const names: string[] = ['myBookShelf.json', 'myBookSource.json', 'myBookReplaceRule.json'];
        for (let index = 0; index < names.length; index++) {
          const name = names[index];
          if (name === undefined || staged.has(name)) { continue; }
          const sibling = `${rootDirectory}/${name}`;
          const target = `${workDirectory}/${name}`;
          if (!fileIo.accessSync(sibling)) { continue; }
          if (this.copyPathTo(sibling, target)) { staged.set(name, target); }
        }
        outcome = await this.importOldDataFiles(context, staged);
      } finally {
        try {
          if (fileIo.accessSync(workDirectory)) { fileIo.rmdirSync(workDirectory); }
        } catch (error) {
          console.error(`[Index] 清理旧数据临时目录失败: ${error}`);
        }
      }
      this.backupStatusMessage = this.describeOldDataOutcome(outcome);
      if (outcome.books > 0) { await this.reloadBooksAfterImport(); }
      if (outcome.sources > 0) { await appContainer().bookSource.load(context); }
      if (outcome.rules > 0) { await appContainer().replaceRule.load(context); }
    } catch (error) {
      this.backupStatusMessage = error instanceof Error ? `导入旧版数据失败：${error.message}` : '导入旧版数据失败';
    } finally {
      this.backupBusy = false;
    }
  }

  /** 取 uri 的所在目录部分；没有 `/` 时返回空串。 */
  private directoryOf(uri: string): string {
    const index = uri.lastIndexOf('/');
    return index > 0 ? uri.substring(0, index) : '';
  }

  /** 把 docs uri 复制到沙箱路径；失败返回 false，由调用方当作「这份没有」。 */
  private copyUriTo(uri: string, targetPath: string): boolean {
    try {
      const source = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
      try {
        fileIo.copyFileSync(source.fd, targetPath);
      } finally {
        fileIo.closeSync(source);
      }
      return true;
    } catch (error) {
      console.error(`[Index] 读取旧数据文件失败 ${uri}: ${error}`);
      return false;
    }
  }

  /** 复制一个已可访问的路径（同目录兄弟文件走这里，它们是普通路径不是 docs uri）。 */
  private copyPathTo(sourcePath: string, targetPath: string): boolean {
    try {
      fileIo.copyFileSync(sourcePath, targetPath);
      return true;
    } catch (error) {
      console.error(`[Index] 复制旧数据文件失败 ${sourcePath}: ${error}`);
      return false;
    }
  }

  /**
   * 三份文件逐个导入，失败互相隔离。
   * 书源走 `BookSourceRepository.importRules`（合并语义，不覆盖本地独有条目），
   * 替换规则走 `ReplaceRuleRepository.importRules`，书架走 `BookRepository.saveImportedBooks`。
   */
  private async importOldDataFiles(context: Context, staged: Map<string, string>): Promise<OldDataImportOutcome> {
    const outcome: OldDataImportOutcome = {
      books: 0, bookSkipped: 0, sources: 0, sourceSkipped: 0, rules: 0, ruleSkipped: 0, nothingFound: true
    };
    const shelfPath = staged.get('myBookShelf.json');
    if (shelfPath !== undefined) {
      outcome.nothingFound = false;
      try {
        const text = fileIo.readTextSync(shelfPath);
        const existing = new Set<string>();
        const current = await appContainer().book.loadImportedBooks(context);
        for (const book of current) { existing.add(appContainer().book.bookUrlOf(book)); }
        const parsed = OldBookShelfImporter.parse(text, existing);
        outcome.bookSkipped = parsed.skipped;
        if (parsed.books.length > 0) {
          await appContainer().book.saveImportedBooks(context, current.concat(parsed.books));
          outcome.books = parsed.books.length;
        }
      } catch (error) {
        console.error(`[Index] 导入旧版书架失败: ${error}`);
      }
    }
    const sourcePath = staged.get('myBookSource.json');
    if (sourcePath !== undefined) {
      outcome.nothingFound = false;
      try {
        const text = fileIo.readTextSync(sourcePath);
        const parsed = OldDataImporter.parseOldSources(text);
        await appContainer().bookSource.load(context);
        const imported = await appContainer().bookSource.importRules(context, parsed.sources);
        outcome.sources = imported.added + imported.updated;
        outcome.sourceSkipped = parsed.skipped + imported.skipped;
      } catch (error) {
        console.error(`[Index] 导入旧版书源失败: ${error}`);
      }
    }
    const rulePath = staged.get('myBookReplaceRule.json');
    if (rulePath !== undefined) {
      outcome.nothingFound = false;
      try {
        const text = fileIo.readTextSync(rulePath);
        const parsed = OldDataImporter.parseOldReplaceRules(text);
        await appContainer().replaceRule.load(context);
        const imported = await appContainer().replaceRule.importRules(context, parsed.rules);
        outcome.rules = imported.added + imported.updated;
        outcome.ruleSkipped = parsed.skipped;
      } catch (error) {
        console.error(`[Index] 导入旧版替换规则失败: ${error}`);
      }
    }
    return outcome;
  }

  /** 汇总成一句给用户看的结果；没找到任何一份时如实说明。 */
  private describeOldDataOutcome(outcome: OldDataImportOutcome): string {
    if (outcome.nothingFound) {
      return '这个目录里没有找到 myBookShelf.json / myBookSource.json / myBookReplaceRule.json，没有导入任何数据。';
    }
    const parts: string[] = [];
    if (outcome.books > 0 || outcome.bookSkipped > 0) {
      const skipped = outcome.bookSkipped > 0 ? `（跳过 ${outcome.bookSkipped} 条）` : '';
      parts.push(`书架 ${outcome.books} 本${skipped}`);
    }
    if (outcome.sources > 0 || outcome.sourceSkipped > 0) {
      const skipped = outcome.sourceSkipped > 0 ? `（跳过 ${outcome.sourceSkipped} 条）` : '';
      parts.push(`书源 ${outcome.sources} 条${skipped}`);
    }
    if (outcome.rules > 0 || outcome.ruleSkipped > 0) {
      const skipped = outcome.ruleSkipped > 0 ? `（跳过 ${outcome.ruleSkipped} 条）` : '';
      parts.push(`替换规则 ${outcome.rules} 条${skipped}`);
    }
    if (parts.length === 0) { return '没有可导入的旧版数据。'; }
    const tail = outcome.books > 0 ? '；旧版书目只有书目与进度，需重新选择原文件才能阅读。' : '';
    return `已导入旧版数据：${parts.join('，')}${tail}`;
  }

  /**
   * 启动时查一次远端是否有比本地记录更新的备份（对齐上游 `MainActivity.kt:1092-1114` 的 backupSync）。
   * 上游的判据是「远端 lastModify 比本地记录新超过 1 分钟」，命中后弹确认框问要不要用远端备份恢复，
   * 并把远端时间写回本地记录（避免每次启动都问）。这里照同一套：差值门槛、写回、确认框、确认后恢复。
   */
  private async checkNewWebDavBackup(context: Context): Promise<void> {
    if (!this.webDavSettings.autoCheckNewBackup || !isWebDavConfigured(this.webDavSettings)) { return; }
    try {
      const latest = await WebDavSync.latestBackup(context);
      if (latest === undefined) { return; }
      if (latest.lastModified - this.webDavSettings.lastBackupTime <= 60000) { return; }
      // 先把远端时间写回本地：上游在同一处 `LocalConfig.lastBackup = lastBackupFile.lastModify`，
      // 这样即使用户选「取消」，下次启动也不会为同一份备份再问一遍。
      const next: WebDavSettings = cloneWebDavSettings(this.webDavSettings);
      next.lastBackupTime = latest.lastModified;
      this.webDavSettings = next;
      try {
        await WebDavConfigStore.save(context, next);
      } catch (error) {
        console.error(`[Index] 记录远端备份时间失败: ${error}`);
      }
      this.getUIContext().showAlertDialog({
        title: '恢复',
        message: 'WebDAV 上有比本地更新的备份，是否用它恢复？',
        autoCancel: true,
        primaryButton: { value: '取消', action: () => {} },
        secondaryButton: {
          value: '恢复',
          action: () => {
            this.openProfileDetail(ProfileRoute.APP_BACKUP_SETTINGS);
            this.restoreFromWebDav();
          }
        }
      });
    } catch (error) {
      console.error(`[Index] 检查远端备份失败: ${error}`);
    }
  }

  /**
   * 增强进度同步：打开书时比对远端进度，远端更靠后就问一句要不要跳过去。
   * 上游 ReadBook.syncProgress 是双向合并；本地只做「远端更新则提示跳转」这半边，
   * 本地进度回传那半由 syncBookProgress 在退出阅读时完成（见 stopReaderSession）。
   * 返回 undefined 表示不改进度，返回更新后的书表示用户选了跳转。
   */
  private async warnNewerRemoteProgress(book: Book): Promise<Book | undefined> {
    if (!this.webDavSettings.syncBookProgress || !this.webDavSettings.syncBookProgressPlus ||
      !isWebDavConfigured(this.webDavSettings) || book.title.length === 0) { return undefined; }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return undefined; }
    let fetched: BookProgress | undefined = undefined;
    try {
      fetched = await WebDavSync.downloadBookProgress(context, book.title, book.author);
    } catch (error) {
      console.error(`[Index] 读取远端进度失败: ${error}`);
      return undefined;
    }
    if (fetched === undefined) { return undefined; }
    const remote: BookProgress = fetched;
    if (remote.durChapterIndex <= (book.chapterIndex ?? 0)) { return undefined; }
    const jump = await new Promise<boolean>((resolve: (value: boolean) => void) => {
      this.getUIContext().showAlertDialog({
        title: '发现更新的阅读进度',
        message: `WebDAV 上这本书读到第 ${remote.durChapterIndex + 1} 章，比本地更靠后。`,
        autoCancel: true,
        primaryButton: {
          value: '取消',
          action: () => { resolve(false); }
        },
        secondaryButton: {
          value: '跳转',
          action: () => { resolve(true); }
        }
      });
    });
    if (!jump) { return undefined; }
    const next: Book = appContainer().book.copyBook(book);
    next.chapterIndex = remote.durChapterIndex;
    next.chapterProgress = remote.durChapterPos;
    if (remote.durChapterTitle.length > 0) { next.lastChapter = remote.durChapterTitle; }
    try {
      const books = this.books.map((item: Book) => item.id === next.id ? next : item);
      await appContainer().book.saveImportedBooks(context, books);
      this.books = books;
    } catch (error) {
      // 写回失败不阻断阅读：跳转至少这次生效，下次会再问一次
      console.error(`[Index] 写回远端进度失败: ${error}`);
    }
    return next;
  }

  private async saveWebDavSettings(next: WebDavSettings): Promise<void> {
    this.webDavSettings = next;
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    try {
      await WebDavConfigStore.save(context, next);
    } catch (error) {
      this.showUnavailableAction(`WebDAV 设置保存失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /** 账号密码对话框保存：写入配置后串一次连接测试，对齐上游 saveWebDavAuth。 */
  private async saveWebDavAuth(account: string, password: string): Promise<void> {
    const next: WebDavSettings = cloneWebDavSettings(this.webDavSettings);
    // 对齐上游 saveWebDavAuth 的 account.trim()（BackupConfigViewModel.kt:144-147）。
    next.account = account.trim();
    next.password = password;
    await this.saveWebDavSettings(next);
    await this.testWebDav();
  }

  /** 从 RestoreFiles 弹层选中指定远端备份恢复。latestBackup 仍保留给其它场景。 */
  private async restoreNetwork(name: string): Promise<void> {
    await BackupRestoreLock.withLock(async (): Promise<void> => {
      await this.runRestoreNetwork(name);
    });
  }

  private async runRestoreNetwork(name: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined || this.backupBusy) { return; }
    this.backupBusy = true;
    this.backupStatusMessage = '';
    this.pendingBackup = undefined;
    let zipPath = '';
    let selection: BackupSelection | undefined = undefined;
    try {
      zipPath = `${context.cacheDir}/legado-webdav-restore-${Date.now()}.zip`;
      await WebDavSync.downloadBackup(context, name, zipPath);
      selection = await appContainer().backup.selectBackupFromPath(context, zipPath);
      this.pendingBackup = selection;
      this.backupStatusMessage = `已下载 ${name}，正在导入。`;
    } catch (error) {
      this.backupStatusMessage = error instanceof Error ? `从 WebDAV 恢复失败：${error.message}` : '从 WebDAV 恢复失败';
    } finally {
      if (zipPath.length > 0) {
        try { fileIo.unlinkSync(zipPath); } catch (error) { console.error(`[Index] 清理临时 zip 失败: ${error}`); }
      }
      this.backupBusy = false;
    }
    if (selection !== undefined) {
      await this.restoreWithSelection(selection);
    }
  }

  private async testWebDav(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined || this.webDavTesting) { return; }
    this.webDavTesting = true;
    try {
      const result = await WebDavSync.test(context);
      // 对齐上游 testSync 的 ShowMessage（strings.xml:1584/1585），不直接显示底层返回文本。
      this.showUnavailableAction(result.ok ? 'WebDav 配置正确' : 'WebDav 配置错误');
      if (result.ok) {
        this.webDavBackupNames = await WebDavSync.listBackups(context);
      }
    } catch (error) {
      this.showUnavailableAction(`WebDAV 测试失败：${error instanceof Error ? error.message : String(error)}`);
    } finally {
      this.webDavTesting = false;
    }
  }

  private async backupToWebDav(): Promise<void> {
    await BackupRestoreLock.withLock(async (): Promise<void> => {
      await this.runBackupToWebDav();
    });
  }

  private async runBackupToWebDav(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined || this.backupBusy) { return; }
    this.backupBusy = true;
    this.backupStatusMessage = '';
    // 对齐上游 `Backup.kt:146-149`：进备份流程就写 lastBackup，失败也算「本次已尝试」。
    await this.markBackupDone(context);
    let zipPath = '';
    try {
      const localBooks = this.books.filter((book: Book) => appContainer().book.isPersistableBook(book));
      const settings = await appContainer().readerSettings.load(context);
      const bookshelfLayout = await appContainer().bookshelfLayout.load(context);
      zipPath = await appContainer().backup.buildBackupArchive(context, localBooks, settings,
        bookshelfLayout, this.backupIgnoreScope(), this.themeMode, this.themePaletteIndex, this.themeCustomColors);
      const fileName = appContainer().backup.backupFileName(this.webDavSettings.onlyLatestBackup,
        this.webDavSettings.deviceName);
      await WebDavSync.uploadBackup(context, zipPath, fileName);
      await this.markBackupDone(context);
      await this.cleanupOldBackups(fileName);
      await this.uploadBackgroundsAfterBackup(context);
      this.backupStatusMessage = `已上传 ${fileName} 到 WebDAV。`;
    } catch (error) {
      this.backupStatusMessage = error instanceof Error ? `上传 WebDAV 失败：${error.message}` : '上传 WebDAV 失败';
    } finally {
      if (zipPath.length > 0) {
        try { fileIo.unlinkSync(zipPath); } catch (error) { console.error(`[Index] 清理临时 zip 失败: ${error}`); }
      }
      this.backupBusy = false;
    }
  }

  private async restoreFromWebDav(): Promise<void> {
    await BackupRestoreLock.withLock(async (): Promise<void> => {
      await this.runRestoreFromWebDav();
    });
  }

  private async runRestoreFromWebDav(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined || this.backupBusy) { return; }
    this.backupBusy = true;
    this.backupStatusMessage = '';
    this.pendingBackup = undefined;
    let zipPath = '';
    let selection: BackupSelection | undefined = undefined;
    try {
      const latest = await WebDavSync.latestBackup(context);
      if (latest === undefined) {
        this.backupStatusMessage = 'WebDAV 上没有找到备份文件。';
        return;
      }
      zipPath = `${context.cacheDir}/legado-webdav-restore-${Date.now()}.zip`;
      await WebDavSync.downloadBackup(context, latest.name, zipPath);
      selection = await appContainer().backup.selectBackupFromPath(context, zipPath);
      this.pendingBackup = selection;
      this.backupStatusMessage = `已下载 ${latest.name}，正在导入。`;
    } catch (error) {
      this.backupStatusMessage = error instanceof Error ? `从 WebDAV 恢复失败：${error.message}` : '从 WebDAV 恢复失败';
    } finally {
      if (zipPath.length > 0) {
        try { fileIo.unlinkSync(zipPath); } catch (error) { console.error(`[Index] 清理临时 zip 失败: ${error}`); }
      }
      this.backupBusy = false;
    }
    // 选完直接恢复，对齐上游：上游选 ZIP 后 Loading → 恢复 → 一条 toast，无预览态。
    if (selection !== undefined) {
      await this.restoreWithSelection(selection);
    }
  }

  private async selectLocalBackup(): Promise<void> {
    await BackupRestoreLock.withLock(async (): Promise<void> => {
      await this.runSelectLocalBackup();
    });
  }

  private async runSelectLocalBackup(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined || this.backupBusy) { return; }
    this.backupBusy = true;
    this.backupStatusMessage = '';
    this.pendingBackup = undefined;
    let selection: BackupSelection | undefined = undefined;
    try {
      selection = await appContainer().backup.selectBackup(context);
      if (selection !== undefined) { this.pendingBackup = selection; }
    } catch (error) {
      // 解析失败时清掉可能的临时 staging，避免残留（原 cancel 路径已随预览块删除）。
      if (this.pendingBackup !== undefined) {
        const stale = this.pendingBackup;
        this.pendingBackup = undefined;
        appContainer().backup.discardSelection(stale).catch(() => {});
      }
      this.backupStatusMessage = error instanceof Error ? `读取备份失败：${error.message}` : '读取备份失败';
    } finally {
      this.backupBusy = false;
    }
    // 选完直接恢复，对齐上游：无预览卡与「取消/导入」按钮。
    if (selection !== undefined) {
      await this.restoreWithSelection(selection);
    }
  }

  /**
   * 真正执行恢复。只在三个已持锁的入口（`runRestoreNetwork` / `runRestoreFromWebDav` /
   * `runSelectLocalBackup`）内部调用，所以这里不再套 `BackupRestoreLock`——
   * 队列不可重入，再包一层会自己等自己。上游 `Restore.kt:92` 的锁也是包在更外层的
   * `restore(context, uri)` 上，`restoreUnzipped` 本身不再加锁。
   */
  private async restoreWithSelection(selection: BackupSelection): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined || this.backupBusy) { return; }
    this.backupBusy = true;
    this.backupStatusMessage = '';
    try {
      const localBooks = this.books.filter((book: Book) => appContainer().book.isPersistableBook(book));
      const currentSettings = this.getCurrentReaderSettingsSnapshot();
      const currentBookshelfLayout = await appContainer().bookshelfLayout.load(context);
      const result = await appContainer().backup.restore(
        context, selection, localBooks, currentSettings, currentBookshelfLayout, this.restoreIgnoreScope()
      );
      this.books = result.books;
      this.bookGroups = appContainer().bookGroup.getAll();
      this.bookshelfLayout = copyBookshelfLayout(result.bookshelfLayout);
      // 封面设置随 config.xml 的 coverConfig 键组恢复，刷回 @State 后下发各页。
      this.coverSettings = copyCoverSettings(result.coverSettings);
      // 订阅入口开关先刷回 @State：紧随的 applyThemeMode 会整份写主题设置，
      // 若这里不更新内存值，saveThemeSettings 会用旧 showRss 把刚恢复的值盖回。
      let showRssChanged = false;
      if (result.showRss !== undefined && result.showRss !== this.themeShowRss) {
        this.themeShowRss = result.showRss;
        showRssChanged = true;
      }
      // 全局深色模式：归档里没有该键（或该类被忽略）时保留当前值，不硬覆盖。
      if (result.themeMode !== undefined && result.themeMode !== this.themeMode) {
        await this.applyThemeMode(context, result.themeMode, this.themePaletteIndex, true);
      } else if (showRssChanged) {
        // themeMode 没变时 applyThemeMode 不会被调用，单独整份落盘一次把 showRss 写回。
        await this.saveThemeSettings(context);
      }
      this.readerFontSize = result.settings.fontSize;
      this.readerParagraphSpacing = result.settings.paragraphSpacing;
      this.readerLineSpacing = result.settings.lineSpacing;
      this.readerLetterSpacing = result.settings.letterSpacing;
      this.readerParagraphIndent = result.settings.paragraphIndent;
      this.readerTextItalic = result.settings.textItalic;
      this.readerTextBold = result.settings.textBold;
      this.readerTextShadow = result.settings.textShadow;
      this.readerShadowRadius = result.settings.shadowRadius;
      this.readerShadowDx = result.settings.shadowDx;
      this.readerShadowDy = result.settings.shadowDy;
      this.readerTextShadowColor = result.settings.textShadowColor;
      this.readerTextShadowColorN = result.settings.textShadowColorN;
      this.readerUnderline = result.settings.underline;
      this.readerDottedLine = result.settings.dottedLine;
      this.readerUnderlineColor = result.settings.underlineColor;
      this.readerUnderlineColorNight = result.settings.underlineColorNight;
      this.readerUnderlineHeight = result.settings.underlineHeight;
      this.readerUnderlinePadding = result.settings.underlinePadding;
      this.readerUnderlineExtend = result.settings.underlineExtend;
      this.readerUseUnderline = result.settings.useUnderline;
      this.readerReadUrlInBrowser = result.settings.readUrlInBrowser;
      this.readerUseNewTocSheet = result.settings.useNewTocSheet;
      this.readerOptimizeRender = result.settings.optimizeRender;
      this.readerReadAloudDetachReminderEnabled = result.settings.readAloudDetachReminderEnabled;
      this.readerThemeGridColumns = result.settings.themeGridColumns;
      this.readerDottedBase = result.settings.dottedBase;
      this.readerDottedRatio = result.settings.dottedRatio;
      this.paperIndex = result.settings.paperIndex;
      this.dayPaperIndex = result.settings.dayPaperIndex;
      this.nightPaperIndex = result.settings.nightPaperIndex;
      this.backgroundStyles = copyReaderBackgroundStyles(result.settings.backgroundStyles);
      // 与 `loadReaderSettings`（:1999-2003）同一口径：readerNightMode 不再是独立来源，
      // 恢复时也按全局 themeMode 重新投影，否则备份里的旧布尔会把刚恢复的模式冲掉。
      this.readerNightMode = ThemeModeResolver.isDarkTheme(this.themeMode,
        ThemeModeResolver.isSystemDark(context));
      this.eyeProtectionEnabled = result.settings.eyeProtectionEnabled;
      this.eyeProtectionAutoNight = result.settings.eyeProtectionAutoNight;
      this.eyeProtectionSchedule = result.settings.eyeProtectionSchedule;
      this.eyeProtectionIntensity = result.settings.eyeProtectionIntensity;
      this.eyeProtectionStartTime = result.settings.eyeProtectionStartTime;
      this.eyeProtectionEndTime = result.settings.eyeProtectionEndTime;
      this.shareReaderStyleLayout = result.settings.shareLayout;
      this.showReaderBottomActionText = result.settings.showBottomActionText;
      this.readerBottomIconStyle = result.settings.bottomIconStyle;
      this.readerBottomItemsPerRow = result.settings.bottomItemsPerRow;
      this.readerBottomRowCount = result.settings.bottomRowCount;
      this.readerBottomActions = result.settings.bottomActions;
      this.readerTopActions = result.settings.topActions;
      this.readerProgressBehavior = result.settings.progressBehavior;
      this.readerReadSliderMode = result.settings.readSliderMode;
      this.readerSliderVibrator = result.settings.sliderVibrator;
      this.readerSelectVibrator = result.settings.selectVibrator;
      this.readerChineseConverterType = result.settings.chineseConverterType;
      this.readerTextColor = result.settings.textColor;
      this.readerTextColorNight = result.settings.textColorNight;
      this.readerTextAccentColor = result.settings.textAccentColor;
      this.readerTextAccentColorNight = result.settings.textAccentColorNight;
      this.readerBgStr = result.settings.bgStr;
      this.readerBgStrNight = result.settings.bgStrNight;
      this.readerBgType = result.settings.bgType;
      this.readerBgTypeNight = result.settings.bgTypeNight;
      this.readerBgAlpha = result.settings.bgAlpha;
      this.readerDarkStatusIcon = result.settings.darkStatusIcon;
      this.readerDarkStatusIconNight = result.settings.darkStatusIconNight;
      this.readerTitleMode = result.settings.titleMode;
      this.readerTitleSize = result.settings.titleSize;
      this.readerTitleSizeRelative = result.settings.titleSizeRelative;
      this.readerTitleTopSpacing = result.settings.titleTopSpacing;
      this.readerTitleBottomSpacing = result.settings.titleBottomSpacing;
      this.readerTitleColor = result.settings.titleColor;
      this.readerTitleColorNight = result.settings.titleColorNight;
      this.readerTitleBold = result.settings.titleBold;
      this.readerTitleLineSpacingExtra = result.settings.titleLineSpacingExtra;
      this.readerTitleLineSpacingSub = result.settings.titleLineSpacingSub;
      this.readerTitleSegType = result.settings.titleSegType;
      this.readerTitleSegScaling = result.settings.titleSegScaling;
      this.readerTitleSegDistance = result.settings.titleSegDistance;
      this.readerTitleSegFlag = result.settings.titleSegFlag;
      appContainer().book.setChineseConverterType(result.settings.chineseConverterType);
      appContainer().replaceRule.setChineseConverterType(result.settings.chineseConverterType);
      this.readerPageTouchSlop = result.settings.pageTouchSlop;
      this.readerLastMarkingStyle = result.settings.lastMarkingStyle;
      this.readerPrevKeys = result.settings.prevKeys;
      this.readerNextKeys = result.settings.nextKeys;
      this.readerMouseWheelPage = result.settings.mouseWheelPage;
      this.readerExpandTextMenu = result.settings.expandTextMenu;
      this.readerShowSelectMenuIcon = result.settings.showSelectMenuIcon;
      this.readerTextSelectMenuConfig = result.settings.textSelectMenuConfig;
    this.readerDoubleHorizontalPage = result.settings.doubleHorizontalPage;
    this.readerAutoSuggestDayNight = result.settings.autoSuggestDayNight;
    this.readerDisableReturnKey = result.settings.disableReturnKey;
    this.readerReadBrightness = result.settings.readBrightness;
    this.readerShowBrightnessView = result.settings.showBrightnessView;
    this.readerBrightnessVwPos = result.settings.brightnessVwPos;
    this.readerBrightnessAuto = result.settings.brightnessAuto;
    this.readerReadBodyToLh = result.settings.readBodyToLh;
    this.readerUseZhLayout = result.settings.useZhLayout;
    this.readerPaddingDisplayCutouts = result.settings.paddingDisplayCutouts;
    this.readerAdaptSpecialStyle = result.settings.adaptSpecialStyle;
    this.readerReadMenuBottomCornerRadius = result.settings.readMenuBottomCornerRadius;
    this.readerReadMenuFloatingBottomBar = result.settings.readMenuFloatingBottomBar;
    this.readerReadMenuBottomBarBlurMode = result.settings.readMenuBottomBarBlurMode;
    this.readerReadMenuBottomBarBlurStyle = result.settings.readMenuBottomBarBlurStyle;
    this.readerReadMenuBottomBarLiquidGlassButtons = result.settings.readMenuBottomBarLiquidGlassButtons;
    this.readerReadMenuBlurAlpha = result.settings.readMenuBlurAlpha;
    this.readerReadMenuTopBarTitleCapsule = result.settings.readMenuTopBarTitleCapsule;
    this.readerTitleBarMode = result.settings.titleBarMode;
    this.readerTitleBarCompact = result.settings.titleBarCompact;
    this.readerTitleBarIconStyle = result.settings.titleBarIconStyle;
    this.readerReadMenuTopBarBlurMode = result.settings.readMenuTopBarBlurMode;
    this.readerReadMenuTopBarBlurStyle = result.settings.readMenuTopBarBlurStyle;
    this.readerReadMenuTopBarLiquidGlassButtons = result.settings.readMenuTopBarLiquidGlassButtons;
    this.readerReadMenuTopBarMergeButtons = result.settings.readMenuTopBarMergeButtons;
    this.readerReadBarStyle = result.settings.readBarStyle;
    this.readerMenuPaletteStyle = result.settings.readMenuPaletteStyle;
    this.readerMenuColorMode = result.settings.readMenuColorMode;
    this.readerMenuBgColor = result.settings.readMenuBgColor;
    this.readerMenuBgColorNight = result.settings.readMenuBgColorNight;
    this.readerMenuContainerColor = result.settings.readMenuContainerColor;
    this.readerMenuContainerColorNight = result.settings.readMenuContainerColorNight;
    this.readerMenuAccentColor = result.settings.readMenuAccentColor;
    this.readerMenuAccentColorNight = result.settings.readMenuAccentColorNight;
    this.readerMenuBorderWidth = result.settings.readMenuBorderWidth;
    this.readerMenuBorderColor = result.settings.readMenuBorderColor;
    this.readerMenuBorderColorNight = result.settings.readMenuBorderColorNight;
    this.readerMenuBlurRadius = result.settings.readMenuBlurRadius;
    this.readerMenuTextColor = result.settings.readMenuTextColor;
    this.readerMenuTextColorNight = result.settings.readMenuTextColorNight;
    this.readerMenuBlurColor = result.settings.readMenuBlurColor;
    this.readerMenuBlurColorNight = result.settings.readMenuBlurColorNight;
    this.readerShowTitleBarIcons = result.settings.showTitleBarIcons;
    this.readerTitleBarIconPosition = result.settings.titleBarIconPosition;
    this.readerReadMenuFloatingIconLiquidGlass = result.settings.readMenuFloatingIconLiquidGlass;
    this.readerFloatingIcons = result.settings.floatingIcons.map(
      (item: ReaderBottomActionConfig): ReaderBottomActionConfig => ({ id: item.id, enabled: item.enabled })
    );
    this.readerTitleBarCustomIcons = result.settings.titleBarCustomIcons;
    this.readerReadMenuCustomIcons = result.settings.readMenuCustomIcons;
    this.readerReadMenuLensRadius = result.settings.readMenuLensRadius;
    this.readerReadBarStyleFollowPage = result.settings.readBarStyleFollowPage;
    this.readerShowMenuIcon = result.settings.showMenuIcon;
    this.readerShowReadTitleAddition = result.settings.showReadTitleAddition;
    this.readerMenuAlpha = result.settings.menuAlpha;
      this.autoReadSpeed = result.settings.autoReadSpeed;
      this.readerPageAnimation = result.settings.pageAnimation;
      this.readerAnimationSpeed = result.settings.animationSpeed;
      this.readerInfoSettings = this.getReaderInfoSettingsFromSnapshot(result.settings);
      // 「更多」面板条目的运行时真源是 ReaderMoreActionsRepository（独立 prefs），
      // 快照里的 moreActionsConfig 只是它的备份投影；恢复时把串解码回仓储并落盘，
      // 否则备份里改过的「更多」条目在重启后会被旧仓储值覆盖回去。
      this.readerMoreActions = appContainer().readerSettings.decodeMoreActions(result.settings.moreActionsConfig);
      await appContainer().readerMoreActions.save(context, this.readerMoreActions);
      this.readerSettingsLoaded = true;
      this.readerSettingsRevision += 1;
      // 恢复可能写入了替换净化规则，重新读一次让规则页和阅读页都看到最新结果。
      this.replaceRules = appContainer().replaceRule.getAll();
      this.txtTocRules = appContainer().txtTocRule.getAll();
      // 恢复可能写入了书签与笔记，重新读一次让「所有书签」页与阅读页看到最新结果。
      this.readerBookmarks = await appContainer().readerBookmark.load(context);
      this.readerMarkings = await appContainer().readerMarking.load(context);
      const restoreSummary = `导入完成：保留 ${result.preservedEntryCount} 个 Android 条目；更新 ${result.updatedLocalBookCount} 本已有正文书籍的进度，并创建 ${result.createdMissingBodyBookCount} 本缺正文书目；清理 ${result.deletedDuplicateLocalBookCount} 本重复书目`;
      const details: string[] = [];
      const replaceRuleSummary = this.describeReplaceRuleRestore(
        result.replaceRuleAdded, result.replaceRuleUpdated, result.replaceRuleSkipped
      );
      if (replaceRuleSummary.length > 0) { details.push(replaceRuleSummary); }
      const tocRuleSummary = this.describeTxtTocRuleRestore(
        result.txtTocRuleAdded, result.txtTocRuleUpdated, result.txtTocRuleSkipped
      );
      if (tocRuleSummary.length > 0) { details.push(tocRuleSummary); }
      const highlightRuleSummary = this.describeHighlightRuleRestore(
        result.highlightRuleAdded, result.highlightRuleUpdated, result.highlightRuleSkipped
      );
      if (highlightRuleSummary.length > 0) { details.push(highlightRuleSummary); }
      const bookmarkSummary = this.describeBookmarkRestore(
        result.bookmarkAdded, result.bookmarkUpdated, result.bookmarkSkipped
      );
      if (bookmarkSummary.length > 0) { details.push(bookmarkSummary); }
      const g2DictRule = this.describeG2RuleRestore('字典规则', result.dictRuleAdded, result.dictRuleUpdated, result.dictRuleSkipped);
      if (g2DictRule.length > 0) { details.push(g2DictRule); }
      const g2HomepageModule = this.describeG2RuleRestore('首页模块', result.homepageModulesAdded, result.homepageModulesUpdated, result.homepageModulesSkipped);
      if (g2HomepageModule.length > 0) { details.push(g2HomepageModule); }
      const g2HomepageCustomSet = this.describeG2RuleRestore('首页自定义集', result.homepageCustomSetsAdded, result.homepageCustomSetsUpdated, result.homepageCustomSetsSkipped);
      if (g2HomepageCustomSet.length > 0) { details.push(g2HomepageCustomSet); }
      const g2HighlightTagRule = this.describeG2RuleRestore('标签高亮规则', result.highlightTagRuleAdded, result.highlightTagRuleUpdated, result.highlightTagRuleSkipped);
      if (g2HighlightTagRule.length > 0) { details.push(g2HighlightTagRule); }
      const g2TagGroupRule = this.describeG2RuleRestore('标签分组规则', result.tagGroupRuleAdded, result.tagGroupRuleUpdated, result.tagGroupRuleSkipped);
      if (g2TagGroupRule.length > 0) { details.push(g2TagGroupRule); }
      const aGroupBookSource = this.describeG2RuleRestore('书源', result.bookSourceAdded, result.bookSourceUpdated, result.bookSourceSkipped);
      if (aGroupBookSource.length > 0) { details.push(aGroupBookSource); }
      const aGroupRssSource = this.describeG2RuleRestore('RSS 订阅源', result.rssSourceAdded, result.rssSourceUpdated, result.rssSourceSkipped);
      if (aGroupRssSource.length > 0) { details.push(aGroupRssSource); }
      const aGroupRssStar = this.describeG2RuleRestore('RSS 收藏', result.rssStarAdded, result.rssStarUpdated, result.rssStarSkipped);
      if (aGroupRssStar.length > 0) { details.push(aGroupRssStar); }
      const aGroupSourceSub = this.describeG2RuleRestore('规则订阅', result.sourceSubAdded, result.sourceSubUpdated, result.sourceSubSkipped);
      if (aGroupSourceSub.length > 0) { details.push(aGroupSourceSub); }
      const serverSummary = this.describeG2RuleRestore(
        '服务器配置', result.serverAdded, result.serverUpdated, result.serverSkipped);
      if (serverSummary.length > 0) {
        details.push(serverSummary);
      }
      const detailedSummary = details.length > 0
        ? `${restoreSummary}；${details.join('')}` : `${restoreSummary}。`;
      // 安全提示从原恢复结果清单搬到此处：恢复后的书源含 JS，下次搜索/阅读会执行并发起网络请求。
      this.backupStatusMessage = `${detailedSummary}恢复后的书源会在下次搜索或阅读时执行其中的 JavaScript 并发起网络请求。`;
      // 恢复收尾对齐上游 Restore.kt:389-397：提示成功之后要按恢复进来的设置重新应用一次运行态。
      // 上游那三步在本地对应关系：setLanguage → 恢复流程里已由
      // BackupRepository.restoreLanguage 从 config.xml 读回并交给平台（见 lib/AppLocaleRepository.ets）；
      // LauncherIconHelp.changeIcon → applyThemeLauncherIcon()（动态图标由系统记住，重放一次）；
      // ThemeConfigStore.applyDayNight → 上面 themeMode 变化时已走 applyThemeMode，
      // 未变化时 readerNightMode 也已按 ThemeModeResolver 重算，昼夜投影不缺。
      this.applyThemeLauncherIcon();
      await appContainer().backup.discardSelection(selection);
      this.pendingBackup = undefined;
    } catch (error) {
      this.backupStatusMessage = error instanceof Error ? `恢复失败：${error.message}` : '恢复失败';
    } finally {
      this.backupBusy = false;
    }
  }

  /**
   * 生成替换净化规则的恢复结果说明。
   * 三项都为 0 时返回空串，表示这份备份里没有 replaceRule.json，
   * 不在提示里加一句没有信息量的话；返回值不带句号，由调用方决定句尾。
   */
  private describeReplaceRuleRestore(added: number, updated: number, skipped: number): string {
    if (added === 0 && updated === 0 && skipped === 0) { return ''; }
    const parts: string[] = [];
    if (added > 0) { parts.push(`新增 ${added} 条`); }
    if (updated > 0) { parts.push(`覆盖 ${updated} 条`); }
    if (skipped > 0) { parts.push(`跳过 ${skipped} 条无效规则`); }
    return `替换净化规则${parts.join('、')}。`;
  }

  /** 三类数量都为 0 表示备份中没有 TXT 目录规则文件。 */
  private describeTxtTocRuleRestore(added: number, updated: number, skipped: number): string {
    if (added === 0 && updated === 0 && skipped === 0) { return ''; }
    const parts: string[] = [];
    if (added > 0) { parts.push(`新增 ${added} 条`); }
    if (updated > 0) { parts.push(`覆盖 ${updated} 条`); }
    if (skipped > 0) { parts.push(`跳过 ${skipped} 条无效规则`); }
    return `TXT 目录规则${parts.join('、')}。`;
  }

  /**
   * 生成阅读正文高亮规则的恢复结果说明。
   * 恢复采用合并语义：本地独有的规则保留，同 id 或同 pattern 的才覆盖。
   */
  private describeHighlightRuleRestore(added: number, updated: number, skipped: number): string {
    if (added === 0 && updated === 0 && skipped === 0) { return ''; }
    const parts: string[] = [];
    if (added > 0) { parts.push(`新增 ${added} 条`); }
    if (updated > 0) { parts.push(`覆盖 ${updated} 条`); }
    if (skipped > 0) { parts.push(`跳过 ${skipped} 条无效规则`); }
    return `高亮规则${parts.join('、')}。`;
  }

  /**
   * 生成书签、划线与笔记的恢复结果说明。
   * 两份文件（bookmark.json / bookMarking.json）的计数合并成一个总数，
   * 用户关心的是「书签笔记恢复了多少」，不需要知道内部拆成了两个文件。
   */
  private describeBookmarkRestore(added: number, updated: number, skipped: number): string {
    if (added === 0 && updated === 0 && skipped === 0) { return ''; }
    const parts: string[] = [];
    if (added > 0) { parts.push(`新增 ${added} 条`); }
    if (updated > 0) { parts.push(`覆盖 ${updated} 条`); }
    if (skipped > 0) { parts.push(`跳过 ${skipped} 条无对应书籍或无效`); }
    return `书签与笔记${parts.join('、')}。`;
  }

  /**
   * G2 五类规则（字典／首页模块／首页自定义集／标签高亮／标签分组）共用一份计数说明。
   * 恢复走合并语义，三项都为 0 时返回空串，不在提示里加没有信息量的一句话。
   */
  private describeG2RuleRestore(label: string, added: number, updated: number, skipped: number): string {
    if (added === 0 && updated === 0 && skipped === 0) { return ''; }
    const parts: string[] = [];
    if (added > 0) { parts.push(`新增 ${added} 条`); }
    if (updated > 0) { parts.push(`覆盖 ${updated} 条`); }
    if (skipped > 0) { parts.push(`跳过 ${skipped} 条无效规则`); }
    return `${label}${parts.join('、')}。`;
  }

  private async toggleBackupIgnore(key: string, ignored: boolean): Promise<void> {
    this.backupIgnoreKeys = this.updateIgnoredKeys(this.backupIgnoreKeys, key, ignored);
    await this.saveBackupIgnoreLists();
  }

  private async toggleRestoreIgnore(key: string, ignored: boolean): Promise<void> {
    this.restoreIgnoreKeys = this.updateIgnoredKeys(this.restoreIgnoreKeys, key, ignored);
    await this.saveBackupIgnoreLists();
  }

  private updateIgnoredKeys(current: string[], key: string, ignored: boolean): string[] {
    if (ignored) {
      return current.includes(key) ? current : [...current, key];
    }
    return current.filter((item: string) => item !== key);
  }

  /** 备份侧生效的忽略名单：偏好层取 backupIgnore，数据库层取 backupDbIgnore。 */
  private backupIgnoreScope(): BackupIgnoreScope {
    return { preferences: this.backupIgnoreKeys, databases: this.backupDbIgnoreKeys };
  }

  /** 恢复侧生效的忽略名单：偏好层取 restoreIgnore，数据库层取 dbIgnore。 */
  private restoreIgnoreScope(): BackupIgnoreScope {
    return { preferences: this.restoreIgnoreKeys, databases: this.restoreDbIgnoreKeys };
  }

  private async saveBackupIgnoreLists(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    try {
      const lists: BackupIgnoreLists = {
        backupIgnore: this.backupIgnoreKeys,
        backupDbIgnore: this.backupDbIgnoreKeys,
        restoreIgnore: this.restoreIgnoreKeys,
        dbIgnore: this.restoreDbIgnoreKeys
      };
      await appContainer().backup.saveIgnoreLists(context, lists);
    } catch (_) {
      this.backupStatusMessage = '排除项保存失败';
    }
  }

  /**
   * 忽略面板关闭时一次性提交内存态；面板开着时四个 JSON 不落盘。
   *
   * scope 是上游四个 intent 的名字（ignore / backupIgnore / dbIgnore / backupDbIgnore）：
   * 前两个同时含配置维度与数据库维度，后两个只含数据库维度。空数组表示该维度不变。
   */
  private async saveIgnoreItemsFromSheet(scope: string, configKeys: string[], dbKeys: string[]): Promise<void> {
    if (scope === 'backupIgnore') {
      this.backupIgnoreKeys = configKeys;
      this.backupDbIgnoreKeys = dbKeys;
    } else if (scope === 'ignore') {
      this.restoreIgnoreKeys = configKeys;
      this.restoreDbIgnoreKeys = dbKeys;
    } else if (scope === 'backupDbIgnore') {
      this.backupDbIgnoreKeys = dbKeys;
    } else if (scope === 'dbIgnore') {
      this.restoreDbIgnoreKeys = dbKeys;
    }
    await this.saveBackupIgnoreLists();
  }

  /**
   * 添加本地书：先弹系统选择器选文件，再进确认页（批 10 的 :554 / :555）。
   *
   * 上游的导入页是「浏览文件夹的列表、逐项标已上架」；鸿蒙的 DocumentViewPicker
   * 只回 uri 列表、没有目录枚举能力，所以本地做成「多选之后的确认页」：
   * 列出这次选中的文件、标出已在书架的、可取消勾选、点导入。
   * 回归值是「导入完成的书」——确认页里可能一本都没选，那时返回 undefined。
   */
  private async importLocalBook(): Promise<Book | undefined> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return undefined;
    }
    this.localBookArchiveUri = '';
    this.localBookArchiveTitle = '';
    let uris: string[] = [];
    try {
      uris = await appContainer().book.pickLocalBookUris(context);
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? `选择文件失败：${error.message}` : '选择文件失败');
      return undefined;
    }
    if (uris.length === 0) {
      return undefined;
    }
    const candidates: ImportCandidate[] = [];
    for (let index = 0; index < uris.length; index += 1) {
      const uri = uris[index];
      if (uri === undefined) {
        continue;
      }
      const fileName = appContainer().book.getFileName(uri);
      const candidate: ImportCandidate = {
        uri: uri,
        fileName: fileName,
        sizeLabel: '',
        onShelf: appContainer().book.isFileOnShelf(this.books, fileName),
        selected: true
      };
      candidates.push(candidate);
    }
    this.localBookImportCandidates = candidates;
    this.route = AppRoute.LOCAL_BOOK_IMPORT;
    return undefined;
  }

  /** 确认页点「导入」：逐本导入并走「更新 / 接回 / 新建」三分支。 */
  private async importSelectedLocalBooks(uris: string[]): Promise<void> {
    this.localBookImportCandidates = [];
    let importedCount = 0;
    let archiveFailedCount = 0;
    for (let index = 0; index < uris.length; index += 1) {
      const uri = uris[index];
      if (uri === undefined) {
        continue;
      }
      if (ArchiveImporter.isArchiveUri(uri)) {
        // 压缩包先展开成若干本，再逐本走与单文件同一套「更新 / 接回 / 新建」落库逻辑。
        const context = this.getUIContext().getHostContext();
        if (context === undefined) {
          continue;
        }
        try {
          // 批7（:1162，上游 `BookInfoViewModel.kt:1501-1541` handleWebFileSelection）：
          // 包内只有一个书文件就直接导（与旧行为一致）；多个书文件才先列条目、转确认页勾选
          // （等价上游 `BookInfoSheet.ArchiveEntries`）；包里有图时 listBookEntries 返回空，走整包漫画。
          const entries = await ArchiveImporter.listBookEntries(context, uri);
          if (entries.length <= 1) {
            const archiveResult = await ArchiveImporter.importFromUri(context, uri);
            archiveFailedCount += archiveResult.failedCount;
            const createdBooks = archiveResult.books;
            for (let inner = 0; inner < createdBooks.length; inner += 1) {
              const oneCreated = createdBooks[inner];
              if (oneCreated === undefined) {
                continue;
              }
              const persisted = await this.persistCreatedBook(oneCreated, uri);
              if (persisted !== undefined) {
                importedCount += 1;
              }
            }
          } else {
            const archiveCandidates: ImportCandidate[] = [];
            for (let entryIndex = 0; entryIndex < entries.length; entryIndex += 1) {
              const entryName = entries[entryIndex];
              if (entryName === undefined) {
                continue;
              }
              const candidate: ImportCandidate = {
                uri: entryName,
                fileName: entryName,
                sizeLabel: '',
                onShelf: appContainer().book.isFileOnShelf(this.books, appContainer().book.getFileName(entryName)),
                selected: true
              };
              archiveCandidates.push(candidate);
            }
            this.localBookImportCandidates = archiveCandidates;
            this.localBookArchiveUri = uri;
            this.localBookArchiveTitle = appContainer().book.getFileName(uri);
            this.route = AppRoute.LOCAL_BOOK_IMPORT;
            // 交给确认页：勾完再走 importArchiveEntries，本轮不再继续下面的落库循环。
            return;
          }
        } catch (error) {
          this.showUnavailableAction(error instanceof Error ? `导入失败：${error.message}` : '导入失败：压缩包无法读取');
        }
      } else {
        const imported = await this.importOneLocalBook(uri);
        if (imported !== undefined) {
          importedCount += 1;
        }
      }
    }
    if (importedCount === 0) {
      this.showUnavailableAction('没有导入任何书籍');
      return;
    }
    // 导入完成后回书架，并重读书目以反映新增 / 接回的书
    await this.reloadBooksAfterImport();
    this.localBookImportCandidates = [];
    this.route = AppRoute.BOOKSHELF;
    let message = `已导入 ${importedCount} 本书`;
    if (archiveFailedCount > 0) {
      message = `已导入 ${importedCount} 本，${archiveFailedCount} 本失败`;
    }
    this.showUnavailableAction(message);
  }

  /** 批7（:1162）：压缩包确认页提交 —— 只导入勾中的条目，落库逻辑与整包导入同一条链。 */
  private async importArchiveEntries(entryNames: string[]): Promise<void> {
    const archiveUri = this.localBookArchiveUri;
    this.localBookImportCandidates = [];
    this.localBookArchiveUri = '';
    this.localBookArchiveTitle = '';
    if (archiveUri.length === 0 || entryNames.length === 0) {
      return;
    }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    let importedCount = 0;
    let failedCount = 0;
    try {
      const archiveResult = await ArchiveImporter.importFromUriEntries(context, archiveUri, entryNames);
      failedCount = archiveResult.failedCount;
      const createdBooks = archiveResult.books;
      for (let inner = 0; inner < createdBooks.length; inner += 1) {
        const oneCreated = createdBooks[inner];
        if (oneCreated === undefined) {
          continue;
        }
        const persisted = await this.persistCreatedBook(oneCreated, archiveUri);
        if (persisted !== undefined) {
          importedCount += 1;
        }
      }
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? `导入失败：${error.message}` : '导入失败：压缩包无法读取');
      return;
    }
    if (importedCount === 0) {
      this.showUnavailableAction('没有导入任何书籍');
      return;
    }
    await this.reloadBooksAfterImport();
    this.route = AppRoute.BOOKSHELF;
    let message = `已导入 ${importedCount} 本书`;
    if (failedCount > 0) {
      message = `已导入 ${importedCount} 本，${failedCount} 本失败`;
    }
    this.showUnavailableAction(message);
  }

  /** 重读书目：导入（含接回）会新增或改写记录，书架需要重新取一次。 */
  private async reloadBooksAfterImport(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      const reloaded = await appContainer().book.loadImportedBooks(context);
      this.books = reloaded
        .filter((book: Book) => appContainer().book.isPersistableBook(book))
        // 批8（:1153）：未上架（notShelf 位）的书不进书架，重载后同样按位过滤。
        .filter((book: Book) => book.notShelf !== true);
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '重读书目失败');
    }
  }


  /**
   * 远程书籍页（BOOKSHELF.md L89）导入一本已下载到 cacheDir 的远端文件。
   *
   * 上游 `RemoteBookViewModel.kt:390-415 addToBookshelf`：逐个
   * `repository.downloadBook` → `LocalBook.importFiles` → 每本
   * `book.origin = webDavTag + CustomUrl(remoteBook.path).putAttribute("serverID", ...)` → `book.save()`。
   * 本地下载那一步在 `RemoteBookRepository.downloadBook`（落 cacheDir），
   * 导入复用既有 `importSingleUri` / `ArchiveImporter`，落库后补写 `origin`，
   * 最后重读书架让新书立刻出现。
   */
  private async importRemoteFile(localPath: string, origin: string, fileName: string): Promise<boolean> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地存储');
      return false;
    }
    let imported: Book[] = [];
    try {
      if (ArchiveImporter.isArchiveUri(localPath)) {
        // 上游 `onArchiveFileClick` 会先让用户挑条目；远程页保持「整包导入」这一条，
        // 条目选择交给已有的本地导入确认页（`importSelectedLocalBooks`）。
        const archiveResult = await ArchiveImporter.importFromUri(context, localPath);
        for (const created of archiveResult.books) {
          const persisted = await this.persistCreatedBook(created, localPath);
          if (persisted !== undefined) {
            imported.push(persisted);
          }
        }
      } else {
        const created = await appContainer().book.importSingleUri(context, localPath, this.readerMaxLengthWithNoToc);
        const persisted = await this.persistCreatedBook(created, localPath);
        if (persisted !== undefined) {
          imported.push(persisted);
        }
      }
    } catch (error) {
      AppLog.put(`[Index] 远程导入失败：${fileName} → ${error instanceof Error ? error.message : String(error)}`);
      this.showUnavailableAction(error instanceof Error ? `导入失败：${error.message}` : '导入失败');
      return false;
    } finally {
      // 中转文件用完即删；导入器已把正文复制进 files/books/。
      appContainer().remoteBook.removeTempFile(localPath);
    }
    if (imported.length === 0) {
      return false;
    }
    try {
      const withOrigin: Book[] = imported.map((book: Book) => {
        const updated: Book = appContainer().book.copyBook(book);
        updated.origin = origin;
        return updated;
      });
      await appContainer().book.saveImportedBooks(context, withOrigin);
    } catch (error) {
      AppLog.put(`[Index] 远程导入写 origin 失败：${fileName} → ${error instanceof Error ? error.message : String(error)}`);
    }
    await this.reloadBooksAfterImport();
    return true;
  }

  /**
   * H2-7：网页书下载完的文件导入书架。
   *
   * 上游 `BookInfoViewModel.kt:1501-1510 handleWebFileSelection` 的 `isSupported` 分支：
   * 先 `importOrDownloadWebFile<Book>`（本地已下载到 cacheDir，这里直接走单文件导入），
   * 再按 `openAfterImport` 决定是否 `openReader(book)`。
   */
  private async importWebFile(uri: string, openAfterImport: boolean): Promise<void> {
    const imported = await this.importOneLocalBook(uri);
    if (imported === undefined) {
      return;
    }
    if (openAfterImport) {
      this.openBook(imported);
      return;
    }
    await this.reloadBooksAfterImport();
    this.route = AppRoute.BOOKSHELF;
    this.showUnavailableAction('已导入 1 本书');
  }

  /**
   * H2-8：压缩包按条目导入。
   *
   * 上游 `handleWebFileSelection` 的 `isSupportDecompress` 分支：
   * 单条目走 `importArchiveBook(uri, fileName)`，多条目在面板里逐条选；
   * 本地两条都汇到这里——`entryNames` 为空表示整包导入（包内是图片时走漫画链路）。
   */
  private async importWebArchiveEntries(archiveUri: string, entryNames: string[],
    openAfterImport: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地存储');
      return;
    }
    let imported: Book | undefined = undefined;
    try {
      const result = entryNames.length === 0
        ? await ArchiveImporter.importFromUri(context, archiveUri)
        : await ArchiveImporter.importFromUriEntries(context, archiveUri, entryNames);
      if (result.failedCount > 0 && result.books.length === 0) {
        this.showUnavailableAction('导入失败：压缩包内没有可导入的书');
        return;
      }
      for (const oneCreated of result.books) {
        if (oneCreated === undefined) { continue; }
        const persisted = await this.persistCreatedBook(oneCreated, archiveUri);
        if (persisted !== undefined && imported === undefined) {
          imported = persisted;
        }
      }
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? `导入失败：${error.message}` : '导入失败：压缩包无法读取');
      return;
    }
    if (imported === undefined) {
      this.showUnavailableAction('没有导入任何书籍');
      return;
    }
    if (openAfterImport) {
      this.openBook(imported);
      return;
    }
    await this.reloadBooksAfterImport();
    this.route = AppRoute.BOOKSHELF;
    this.showUnavailableAction('已导入 1 本书');
  }

  /** 导入单个已选定的 uri：解析成 CreatedLocalBook 后交给 persistCreatedBook 落库。 */
  private async importOneLocalBook(uri: string): Promise<Book | undefined> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return undefined;
    }
    let created: CreatedLocalBook | undefined;
    try {
      created = await appContainer().book.importSingleUri(context, uri, this.readerMaxLengthWithNoToc);
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? `导入失败：${error.message}` : '导入失败：文件格式不受支持');
      return undefined;
    }
    if (created === undefined) {
      return undefined;
    }
    return await this.persistCreatedBook(created, uri);
  }

  /** 落库：更新 / 接回 / 新建三分支；单文件与压缩包解出的每一本都走这里。 */
  private async persistCreatedBook(created: CreatedLocalBook, uri: string): Promise<Book | undefined> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return undefined;
    }
    const importedBook = created.book;
    const importedChapters = created.chapters;
    const importedBooks = await appContainer().book.loadImportedBooks(context);
    const importedBookUrl = importedBook.contentPath ?? '';
    // 判重键是 bookUrl（本地书就是正文文件路径），对应上游 LocalBook.kt:259
    // `appDb.bookDao.getBook(bookUrl)`。上游同一 bookUrl 再导入走的是「更新」分支
    // （LocalBook.kt:280-288）：删旧目录、重置 latestChapterTime、更新这条记录，
    // **不新增第二条**。原来这里按 `format + title + author` 判重并直接拒绝导入，
    // 结果是「同名同作者的另一本书加不进书架」——正是 KI-REL4。
    const existing = importedBookUrl.length > 0
      ? [...this.books, ...importedBooks].find((item: Book) =>
        appContainer().book.isPersistableBook(item) && (item.contentPath ?? '') === importedBookUrl)
      : undefined;
    if (existing !== undefined) {
      // 书目行沿用原记录（id、分组、阅读进度、书签归属都不动），只把目录换成这次解析的结果。
      const updatedBook: Book = appContainer().book.copyBook(existing);
      updatedBook.chapterCount = importedBook.chapterCount;
      updatedBook.lastChapter = importedBook.lastChapter;
      // 「最新 ·」取自 latestChapterTitle，之前更新分支没刷新它，旧值会一直留在书架上。
      updatedBook.latestChapterTitle = importedBook.latestChapterTitle;
      // 老记录把本地书的 kind 写死成「本地」，重导时一并刷成导入器给的空串，
      // 否则详情页标签行会一直多出一个上游没有的「本地」。
      updatedBook.category = importedBook.category;
      updatedBook.tocRule = importedBook.tocRule;
      // 源文件名与源文件大小跟着这次导入刷新（老记录没有这两个字段，重导一次就补上）。
      updatedBook.originFileName = importedBook.originFileName ?? created.fileName;
      updatedBook.sourceSize = importedBook.sourceSize;
      // 与上游一致：latestChapterTime 归零触发「本地文件已更新」，正文重新分页。
      updatedBook.latestChapterTime = 0;
      const booksToSave = this.books
        .map((item: Book) => (item.contentPath ?? '') === importedBookUrl ? updatedBook : item)
        .filter((item: Book) => appContainer().book.isPersistableBook(item));
      try {
        await appContainer().book.saveImportedBooks(context, booksToSave);
        // 同一 bookUrl 的旧章节行整本重建（上游 `delByBook` + 重新解析）。
        await appContainer().book.saveChapters(context, importedBookUrl, importedChapters);
      } catch (error) {
        this.showUnavailableAction(error instanceof Error ? error.message : '更新书目失败');
        return undefined;
      }
      this.books = this.books.map((item: Book) =>
        (item.contentPath ?? '') === importedBookUrl ? updatedBook : item);
      // 批9（:1009）：重导入会把 epub-assets/<bookId> 整目录删掉再从 0 重写图片，
      // 路径不变、内容全换。图片缓存 key 里的 source 就是这条路径，不换代就会继续
      // 命中旧图。渲染器是 ReaderPage 的实例成员，这里只能换代（静态计数器）。
      ReaderCanvasRenderer.invalidateImageCache();
      this.showUnavailableAction(`这本书之前导入过，已更新《${updatedBook.title}》的目录`);
      return updatedBook;
    }
    // 接回（批 10 的 :551）：源文件被外部删掉后重新导入同名文件时，书架里那条记录
    // 只是文件位置失效；直接新增会再裂出一条同名书——旧记录读不了、新记录没有进度。
    // 判据见 data/LocalBookImportPlanner.planLocalBookImportReuse。
    const importedFileName = created.fileName ?? appContainer().book.getFileName(uri);
    const reusable = this.books.find((item: Book) => {
      if (!appContainer().book.isPersistableBook(item)) {
        return false;
      }
      const readable = !appContainer().book.isBodyMissing(item);
      return planLocalBookImportReuse(item, readable, importedFileName, importedBookUrl) !== undefined;
    });
    if (reusable !== undefined) {
      // 旧主键下的章节行随记录一起废弃，避免留下查不到的脏行。
      const oldBookUrl = appContainer().book.bookUrlOf(reusable);
      try {
        if (oldBookUrl.length > 0) {
          await appContainer().book.deleteChapters(context, oldBookUrl);
        }
        const rebound: Book = appContainer().book.copyBook(reusable);
        rebound.contentPath = importedBook.contentPath;
        rebound.format = importedBook.format;
        rebound.title = importedBook.title;
        rebound.author = importedBook.author;
        rebound.chapterCount = importedBook.chapterCount;
        rebound.lastChapter = importedBook.lastChapter;
        rebound.latestChapterTitle = importedBook.latestChapterTitle;
        rebound.wordCount = importedBook.wordCount;
        rebound.tocRule = importedBook.tocRule;
        rebound.category = importedBook.category;
        rebound.originFileName = importedBook.originFileName ?? created.fileName;
        rebound.sourceSize = importedBook.sourceSize;
        // 新目录的正文偏移对旧进度没有意义，回到第 1 章；latestChapterTime 归零触发重新解析。
        rebound.chapterIndex = 0;
        rebound.chapterProgress = 0;
        rebound.androidCharacterPosition = 0;
        rebound.latestChapterTime = 0;
        // 主键变了，派生的 id 必须跟着重算（book.id 由 bookUrl 派生）。
        rebound.id = appContainer().book.bookIdFromUrl(appContainer().book.bookUrlOf(rebound));
        const booksToSave = this.books
          .map((item: Book) => appContainer().book.bookUrlOf(item) === oldBookUrl ? rebound : item)
          .filter((item: Book) => appContainer().book.isPersistableBook(item));
        await appContainer().book.saveImportedBooks(context, booksToSave);
        await appContainer().book.saveChapters(context, appContainer().book.bookUrlOf(rebound), created.chapters);
        this.books = booksToSave;
        this.showUnavailableAction(`已把《${rebound.title}》接回新文件，原分组与进度保留`);
        return rebound;
      } catch (error) {
        this.showUnavailableAction(error instanceof Error ? error.message : '接回书籍失败');
        return undefined;
      }
    }
    const booksToSave = [...this.books, importedBook]
      .filter((item: Book) => appContainer().book.isPersistableBook(item));
    try {
      await appContainer().book.saveImportedBooks(context, booksToSave);
      // 书目落库后单独写章节行：books 与 chapters 是两张表，导入时一起写。
      await appContainer().book.saveChapters(context, importedBook.contentPath ?? '', importedChapters);
    } catch (error) {
      try {
        appContainer().book.discardImportedCopy(importedBook);
      } catch (_) {
        this.showUnavailableAction('书架数据保存失败，且无法清理本次导入副本');
        return undefined;
      }
      this.showUnavailableAction(error instanceof Error ? error.message : '书架数据保存失败，已取消导入');
      return undefined;
    }
    this.books = [...this.books, importedBook];
    return importedBook;
  }

  /**
   * 导入书单：BookshelfListTransfer 解析出的「缺正文」书目合并落库并刷新书架。
   * 与 importLocalBook 的区别是这些条目没有正文文件，只落一条书目记录。
   */
  private async importBookList(books: Book[]): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const booksToSave = [...this.books, ...books]
      .filter((item: Book) => appContainer().book.isPersistableBook(item));
    try {
      await appContainer().book.saveImportedBooks(context, booksToSave);
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '导出书单失败');
      return;
    }
    this.books = [...this.books, ...books];
  }

  /**
   * 在线书加入书架并打开阅读（P3-E）。对应上游 AddToBookshelfUseCase：
   * 搜索结果 SearchBook → Book → 判重（同 bookUrl 或规范化 name+author）→ 落库 → 进入阅读页。
   * 上游判重用 NFKC + 空白折叠规范化，这里用等价的空白折叠 + 去首尾空格。
   */
  /**
   * P8 换源落库：把当前书迁到候选源。
   * 对齐上游 ChangeBookSourceUseCase.changeTo：先在内存构造新书与进度，
   * 全部校验通过再整批写库；任何一步失败都保留原书、旧目录与进度。
   */
  private async applyChangeSource(
    candidate: ChangeSourceCandidate, options: ChangeSourceMigrationOptions, silent: boolean = false
  ): Promise<void> {
    const oldBook = this.selectedBook;
    if (candidate.book === null || !candidate.verified || candidate.chapters.length === 0) {
      if (!silent) { this.showUnavailableAction('候选源目录校验未通过，原书未改动'); }
      return;
    }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      if (!silent) { this.showUnavailableAction('无法访问本地书架，换源未执行'); }
      return;
    }
    try {
      // ① 构造新书：换源特有的来源/目录字段先落好，再交给 BookMigration.migrateInto
      //    按勾选项逐段搬运（对齐上游 `domain/usecase/BookMigration.kt` 的 `migrateInto`）。
      const newBook: Book = appContainer().book.copyBook(oldBook);
      newBook.origin = candidate.sourceUrl;
      newBook.originName = candidate.sourceName;
      newBook.contentPath = candidate.book.bookUrl;   // 在线书逻辑主键 = 详情页 URL
      newBook.tocUrl = candidate.book.tocUrl.length > 0 ? candidate.book.tocUrl : candidate.book.bookUrl;
      newBook.tocRule = undefined;                     // 在线书不用本地目录正则
      newBook.isLocal = false;
      // 进度重算、分组/封面/分类/备注/作者/阅读设置的逐项搬运、canUpdate 与
      // disableReadRecord 的无条件搬运、fixedType 锁定类型、wordCount 空则补、
      // 清 updateError 位，全部在 migrateInto 里；这里只负责换源特有的字段。
      migrateInto(oldBook, newBook, candidate.chapters, options);
      const newIndex = newBook.chapterIndex ?? 0;
      // 删除已下载章节（`ChangeBookSourceUseCase.kt:104-108`）：勾了就清旧书缓存目录，
      // 否则把旧缓存目录搬到新目录（书名没变时目录名不变，等价空操作）。
      if (options.deleteDownloadedChapters) {
        appContainer().book.clearOnlineBookCache(oldBook);
      } else {
        OnlineBookService.moveCacheFolder(context, oldBook, newBook);
      }

      // ③ 单事务落库：删旧书主键+旧章节、插新书（对齐上游 changeTo），失败整体回滚。
      //    新目录由 provider 按新 origin/tocUrl 异步重拉，不在此写章节行。
      const oldBookUrl = oldBook.contentPath ?? oldBook.androidOriginalPath ?? '';
      await appContainer().book.changeSourceBook(context, oldBookUrl, newBook);

      // ④ 成功后才更新内存状态（换源可能改变主键，必须按旧主键替换）。
      const nextBooks = this.books.map((b: Book) =>
        (b.contentPath ?? b.androidOriginalPath ?? '') === oldBookUrl ? newBook : b);
      this.books = nextBooks;
      this.selectedBook = newBook;
      // 批量换源时逐本成功不弹 toast（N 本会刷屏），由批量面板汇总结果。
      if (!silent) {
        this.showUnavailableAction(`已换源到「${candidate.sourceName}」${options.migrateProgress ? `，进度停在第 ${newIndex + 1} 章` : ''}`);
      }
    } catch (e) {
      const message = e instanceof Error ? e.message : String(e);
      if (!silent) {
        this.showUnavailableAction('换源失败，原书与进度未改动：' + message);
      } else {
        // ArkTS 的 arkts-limited-throw 只允许抛 Error，不能直接 throw catch 到的任意值。
        throw new Error(message);
      }
    }
  }

  /**
   * 批10（:564）：批量换源执行器。
   * 对齐上游 ChangeBookSourceUseCase.batchChangeTo：
   * - 本地书、已经在新源上的书计 skipped，不报错；
   * - 逐本 try/catch，一本失败不中断整批（上游是 for 循环里 catch，不是 Promise.all）；
   * - 一本成功就落库一本，中途崩溃已换的不回滚（与上游一致）。
   * 落库复用 applyChangeSource：它硬依赖 this.selectedBook，所以每本执行前临时指过去，
   * 执行完再把选中项恢复到执行前那本（批8 resolveShelfConflictMigrate 用过同样的手法）。
   */
  private async runBatchChangeSource(
    books: Book[], sourceUrls: string[], options: ChangeSourceMigrationOptions,
    preview: BatchChangeSourcePreviewItem[]
  ): Promise<BatchChangeSourceResult> {
    const previousSelected = this.selectedBook;
    let succeeded = 0;
    let failed = 0;
    let skipped = 0;
    for (let index = 0; index < books.length; index++) {
      const book = books[index];
      if (book === undefined) { continue; }
      if (book.isLocal) { skipped++; continue; }
      // 找这本书的预览结果。未命中的书按上游语义计 failed：上游 batchChangeTo 在执行阶段
      // 重新 preciselySearch，搜不到就 failedCount++，这里复用预览结果，等价于「搜索失败」。
      let matched: BatchChangeSourcePreviewItem | undefined = undefined;
      for (let p = 0; p < preview.length; p++) {
        const item = preview[p];
        if (item !== undefined && item.bookUrl === (book.contentPath ?? book.id)) { matched = item; break; }
      }
      if (matched === undefined || matched.status !== BATCH_PREVIEW_MATCHED || matched.candidate === null) {
        failed++;
        continue;
      }
      if (sourceUrls.indexOf(matched.candidate.sourceUrl) < 0) { failed++; continue; }
      if ((book.origin ?? '') === matched.candidate.sourceUrl) { skipped++; continue; }
      this.selectedBook = book;
      try {
        await this.applyChangeSource(matched.candidate, options, true);
        succeeded++;
      } catch (_) {
        failed++;
      }
    }
    this.selectedBook = previousSelected;
    // 批量换源会改主键，书架要按新主键重载一次（applyChangeSource 只做了内存原位替换）。
    await this.reloadLibraryAfterBulkChange();
    return { succeeded: succeeded, failed: failed, skipped: skipped };
  }

  /**
   * G-7：批量换源预览里的单本迁移（上游 `MigratePreviewItem`，
   * `BookshelfManageScreenViewModel.kt:897-923`）。
   *
   * 上游只迁移这一本、成功后该行从预览列表移除（由面板做），失败保持原样并提示。
   * 本地复用 `applyChangeSource`：它硬依赖 `this.selectedBook`，所以临时指过去、跑完还原。
   * 不重载整份书架——面板只移掉一行，其余行还要继续可操作。
   */
  private async migrateBatchPreviewItem(
    item: BatchChangeSourcePreviewItem, options: ChangeSourceMigrationOptions
  ): Promise<boolean> {
    if (item.candidate === null) { return false; }
    const target = this.findShelfBookByKey(item.bookUrl);
    if (target === undefined) {
      this.showUnavailableAction('这本书已不在书架，无法迁移');
      return false;
    }
    const previousSelected = this.selectedBook;
    this.selectedBook = target;
    try {
      await this.applyChangeSource(item.candidate, options, true);
      // 主键已变，内存里的书架要跟着换掉这一条，否则面板后续操作仍指向旧键。
      await this.reloadLibraryAfterBulkChange();
      return true;
    } catch (_) {
      return false;
    } finally {
      this.selectedBook = previousSelected;
    }
  }

  /**
   * G-7：把候选作为新书加入书架（上游 `AddPreviewItemToShelf`，
   * `BookshelfManageScreenViewModel.kt:990-1012`）。
   *
   * 与「迁移」的区别：**旧书保持不动，只新增一本**。本地复用
   * `addExploreBookToShelf`——它已经处理了同名同作者冲突（返回候选列表）与
   * `notShelf=false` + 排序落位，与上游 addToShelf 同口径。有冲突时这里不弹面板
   * （批量预览的语境下逐本弹冲突会把流程打断），直接判失败并说明。
   */
  private async addBatchPreviewToShelf(item: BatchChangeSourcePreviewItem): Promise<boolean> {
    if (item.candidate === null || item.candidate.book === null) { return false; }
    try {
      const conflicts = await this.addExploreBookToShelf(item.candidate.book);
      if (conflicts.length > 0) {
        this.showUnavailableAction(`《${item.title}》在书架里已有同名同作者的书，未重复添加`);
        return false;
      }
      await this.reloadLibraryAfterBulkChange();
      return true;
    } catch (error) {
      this.showUnavailableAction(
        `《${item.title}》加入书架失败：` + (error instanceof Error ? error.message : String(error)));
      return false;
    }
  }

  /**
   * G-7：预览里的「详情」（上游 `OpenBookInfoPreview(book, inBookshelf)`，
   * `BookshelfManageScreen.kt:1558`）。
   *
   * `inBookshelf` 为真表示这本已经在架（原书那一侧），直接进详情页；
   * 为假是候选（还没进架），走 `openOnlineBookInfo` 的未上架落库语义。
   */
  private openPreviewBookInfo(book: SearchBookItem, inBookshelf: boolean): void {
    if (inBookshelf) {
      const shelfBook = this.findShelfBookByKey(book.bookUrl);
      if (shelfBook !== undefined) {
        this.openBookInfo(shelfBook);
        return;
      }
    }
    this.openRelatedBookInfo(book);
  }

  /** 书名/作者规范化：对齐上游 BookMatchKey.of（空白归一、转小写）。 */
  private normalizeBookKey(value: string): string {
    return value.replace(/[\p{Z}\s]+/gu, ' ').trim().toLowerCase();
  }

  /** 按稳定键（contentPath=bookUrl）在书架里定位一本书，兼容详情页传来的 id 兜底值。 */
  private findShelfBookByKey(key: string): Book | undefined {
    return this.books.find((book: Book) =>
      (book.contentPath ?? book.androidOriginalPath ?? '') === key || book.id === key);
  }

  /** 由搜索结果构造在线书对象（详情页入口与加入书架共用同一份字段口径）。 */
  private onlineBookFromSearch(item: MergedBook, notShelf: boolean): Book {
    const source = item.book;
    const bookUrl = source.bookUrl;
    const origin = item.origins.length > 0 ? item.origins[0] : source.origin;
    return {
      id: appContainer().book.bookIdFromUrl(bookUrl),
      title: source.name,
      author: source.author,
      category: source.kind ?? '',
      kind: source.kind.length > 0 ? source.kind : undefined,
      lastChapter: source.lastChapter,
      progress: 0,
      chapterIndex: 0,
      chapterCount: '0',
      wordCount: source.wordCount.length > 0 ? source.wordCount : undefined,
      latestChapterTitle: source.lastChapter.length > 0 ? source.lastChapter : undefined,
      coverUri: source.coverUrl.length > 0 ? source.coverUrl : undefined,
      contentPath: bookUrl,
      isLocal: false,
      origin: origin,
      originName: source.originName,
      // 上游 SearchBook.tocUrl 默认空串（SearchBook.kt:46），回退只发生在详情解析时
      // （BookInfo.kt:163-165：tocUrl 空才用 baseUrl）。这里绝不能提前回退成 bookUrl，
      // 否则「tocUrl 为空则先取详情」的判据（upBook / RefreshTocUseCase）永远不成立。
      tocUrl: source.tocUrl,
      notShelf: notShelf,
      // 上游 `SearchBook.toBook()`（SearchBook.kt:126-141）把 variable 一并复制，
      // 搜索阶段 java.put 的键（七猫的签名头）因此能带到详情/目录/正文阶段。
      variable: source.variable,
      // 上游 `toBook()` 同时复制 `@Ignore` 的 infoHtml/tocHtml（Book.kt:401-402），
      // 加书时 `WebBook.getBookInfoAwait`（WebBook.kt:251-258）看到 infoHtml 非空就不再抓一次。
      infoHtml: source.infoHtml,
      tocHtml: source.tocHtml,
      // 上游 `SearchBook.toBook()`（`SearchBook.kt:126-141`）把 type 一并复制过来，
      // 它是书源类型位的唯一来源（图片源 64 / 音频源 32 / 文件源 136）。
      // 上游 `Book.type` 的初值是 `BookType.text`（`Book.kt:78`），所以这里缺省也落 8，
      // 不能留 undefined——`bookTypeMask` 靠它判断「媒体位是否已被写过」。
      type: source.type ?? BOOK_TYPE_TEXT,
      order: Math.min(0, ...this.books.map((book: Book) => book.order ?? 0)) - 1
    };
  }

  /** 书架里与新书同名且作者兼容的书（对齐上游 FindBookshelfConflictUseCase.kt:18-48）。 */
  private shelfConflictsWith(book: Book): Book[] {
    const name = this.normalizeBookKey(book.title);
    if (name.length === 0) {
      return [];
    }
    const author = this.normalizeBookKey(book.author);
    return this.books.filter((item: Book) => {
      if (appContainer().book.isSameBook(item, book)) {
        return false;
      }
      if (this.normalizeBookKey(item.title) !== name) {
        return false;
      }
      // 作者为空视为兼容，两边都有作者时必须相等。
      const other = this.normalizeBookKey(item.author);
      return author.length === 0 || other.length === 0 || author === other;
    });
  }

  /**
   * 批8（:1153）：搜索结果点「查看详情」进详情页，此时该书尚未上架。
   *
   * 上游 BookInfoViewModel.kt:353/:443 —— 详情页拿到的书若不在架就 addType(notShelf) 落库，
   * 它是「未上架」的唯一事实来源。本地同口径：以 notShelf 位落库，书架按位过滤后不显示，
   * 重启后该位从 type 列读回，仍不显示。
   */
  private openOnlineBookInfo(item: MergedBook): void {
    const bookUrl = item.book.bookUrl;
    if (bookUrl.length === 0) {
      this.showUnavailableAction('该书没有可用的详情地址，无法查看详情');
      return;
    }
    const shelfBook = this.books.find((book: Book) => (book.contentPath ?? '') === bookUrl);
    const pending = this.notShelfBooks.find((book: Book) => (book.contentPath ?? '') === bookUrl);
    if (shelfBook !== undefined) {
      this.fillOnlineBookTocUrl(shelfBook);
      this.openBookInfo(shelfBook);
      return;
    }
    if (pending !== undefined) {
      this.fillOnlineBookTocUrl(pending);
      this.openBookInfo(pending);
      return;
    }
    // 上游 `BookInfoViewModel.kt:358-372 initData`：书架上没有这本书时，**先回查搜索缓存表**
    // （`searchRepository.getSearchBook(bookUrl)?.toBook()`）拿完整的 SearchBook —— type/infoHtml/
    // tocHtml/variable 都在那张表里。本地搜索页跨页只透传 name/author/bookUrl/origin/coverPath
    // （`SearchEffect`，对齐上游 `SearchScreen.kt:116-125`），所以这里必须回查，不能直接用
    // 传过来的那 5 个字段拼 Book，否则 type 丢失、加书后书架标签与阅读器分派都会错。
    const context = this.getUIContext().getHostContext();
    const fallback: Book = this.onlineBookFromSearch(item, true);
    if (context === undefined) {
      this.notShelfBooks = [...this.notShelfBooks, fallback];
      this.fillOnlineBookTocUrl(fallback);
      this.openBookInfo(fallback);
      return;
    }
    appContainer().searchBook.get(context, bookUrl).then((cached: SearchBookItem | undefined) => {
      // 缓存命中就用缓存那份（字段齐全）；未命中退回入口参数构造的那本，
      // 此时 type 取 `onlineBookFromSearch` 的缺省 `BookType.text`，与上游 fallback 分支同口径。
      const target: Book = cached !== undefined
        ? this.onlineBookFromSearch({ book: cached, origins: [cached.origin], originCount: 1 }, true)
        : fallback;
      this.notShelfBooks = [...this.notShelfBooks, target];
      const persist = appContainer().book.saveImportedBooks(context, [target]
        .filter((book: Book) => appContainer().book.isPersistableBook(book)));
      persist.catch((error: Error) => {
        // 落库失败不挡用户看详情，只是重启后不再出现在未上架列表里。
        AppLog.put('未上架书目落库失败：' + error.message);
      });
      this.fillOnlineBookTocUrl(target);
      this.openBookInfo(target);
    }).catch((error: Error) => {
      AppLog.put('回查搜索结果失败：' + error.message);
      this.notShelfBooks = [...this.notShelfBooks, fallback];
      this.fillOnlineBookTocUrl(fallback);
      this.openBookInfo(fallback);
    });
    // 上游 upBook（BookInfoViewModel.kt:1234-1270）：**每次**进详情页都判 `book.tocUrl.isEmpty()`，
    // 为空且非本地书就先取详情，由 BookInfo.analyzeBookInfo 把 ruleBookInfo.tocUrl 解析出的真实
    // 目录地址、以及 `@put:` 写入的变量（七猫的 bid）一起写回书上。
    // 这里不能只在「新书落库」分支里调：书一旦进过 notShelfBooks，第二次点就命中 pending，
    // 那条分支进不去，tocUrl/variable 永远是空的，正文阶段 java.get('bid') 必然失败。
    // 这一步已在上面三条分支（在架 / 未上架 / 回查后新增）各自完成，此处不再重复调用。
  }

  /**
   * A23：详情页关联书籍横幅里点一本书。
   *
   * 上游 `BookInfoViewModel.kt:551` 的 `RelatedBookClick` 最终发
   * `ExploreShowEffect.OpenBookInfo`（`ExploreShowScreen.kt:107-118`），落到同一个详情页入口，
   * 与搜索/发现页点书走同一条路。本地把它包成 `MergedBook` 交给 `openOnlineBookInfo`，
   * 复用「未上架书目」的落库与 `notShelf` 位语义。
   */
  private openRelatedBookInfo(item: SearchBookItem): void {
    const merged: MergedBook = { book: item, origins: [item.origin], originCount: 1 };
    this.openOnlineBookInfo(merged);
  }

  /**
   * 探索结果页带共享元素键跳详情（上游 `onBookClick(book, sharedCoverKey)`）。
   *
   * 上游把 `sharedCoverKey` 一路传给共享元素转场；本地详情页的共享键由
   * `bookCoverSharedElementKey(bookUrl, scope)` 现算，探索页已经按同一函数算好，
   * 这里记下来供 `BookCover.geometryTransition` 用（存在页面状态里，随路由切换消费）。
   */
  private openRelatedBookInfoWithSharedKey(item: SearchBookItem, sharedCoverKey: string): void {
    this.pendingSharedCoverKey = sharedCoverKey;
    this.openRelatedBookInfo(item);
  }

  /**
   * 探索结果页「加入书架」（上游 `BookshelfConflictController.addToShelf`，:46-58）。
   *
   * 上游：`addToBookshelfUseCase.execute(searchBook)` 返回 `Added` 就 toast，
   * 返回 `Conflict` 就把冲突交给页面弹面板。本地复用详情页那条链路：
   * 先用 `shelfConflictsWith` 算候选（空白归一 + 作者兼容 + 已下架不算），
   * 无候选就直接落库并返回空数组，有候选就返回给页面弹 `BookshelfConflictSheet`。
   */
  private async addExploreBookToShelf(item: SearchBookItem): Promise<ConflictBookSummary[]> {
    const candidate: Book = this.onlineBookFromSearch(
      { book: item, origins: [item.origin], originCount: 1 }, true);
    const conflicts = this.shelfConflictsWith(candidate);
    if (conflicts.length > 0) {
      return conflicts.map((book: Book) => ConflictBookSummary.fromBook(book));
    }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      throw new Error('当前上下文不可用，无法保存书架');
    }
    const nextBook = appContainer().book.copyBook(candidate);
    nextBook.notShelf = false;
    nextBook.order = Math.min(0, ...this.books.map((book: Book) => book.order ?? 0)) - 1;
    await appContainer().book.saveImportedBooks(context, [nextBook]
      .filter((book: Book) => appContainer().book.isPersistableBook(book)));
    this.books = [...this.books, nextBook];
    this.notShelfBooks = this.notShelfBooks.filter((book: Book) => !appContainer().book.isSameBook(book, nextBook));
    return [];
  }

  /**
   * 探索结果页的冲突处置（上游 `BookshelfConflictController.resolve`，:73-121）。
   *
   * 上游 `coexist` 留两本只搬元信息、`migrate` 删旧书搬进度；本地这两条链路
   * （`resolveShelfConflictCoexist` / `resolveShelfConflictMigrate`）原本以
   * `selectedBook` 为「待加入的那本」，这里临时换上去、跑完再还原，避免复制两份逻辑。
   * 返回空串表示成功，非空是给页面 toast 的错误文案。
   */
  private async resolveExploreShelfConflict(existingBookUrl: string, incomingBookUrl: string, mode: string,
    _options: ChangeSourceMigrationOptions): Promise<string> {
    const existing = this.findShelfBookByKey(existingBookUrl);
    if (existing === undefined) {
      return mode === 'coexist' ? '原书已不在书架，无法共存' : '原书已不在书架，无法迁移';
    }
    const incoming = this.notShelfBooks.find((book: Book) => (book.contentPath ?? '') === incomingBookUrl)
      ?? this.books.find((book: Book) => (book.contentPath ?? '') === incomingBookUrl);
    if (incoming === undefined) {
      return '待加入的书已不在本地，请重新搜索';
    }
    const previousSelected = this.selectedBook;
    this.selectedBook = incoming;
    try {
      if (mode === 'coexist') {
        this.resolveShelfConflictCoexist(existingBookUrl);
      } else {
        await this.resolveShelfConflictMigrate(existingBookUrl);
      }
    } catch (error) {
      return (error as Error).message;
    } finally {
      this.selectedBook = previousSelected;
    }
    return '';
  }


  /**
   * A23：详情页关联书籍横幅的「更多」。
   *
   * 对齐上游 `BookInfoViewModel.kt:1846-1859 onRelatedBooksMore`：`resolvedUrl` 空直接返回
   * （作者兜底那条没有更多页可去），否则进「按给定 exploreUrl 直接看结果」的那一页 ——
   * 上游是 `MainRouteExploreShow(title, sourceUrl, exploreUrl)`（`MainNavGraph.kt:583-591`）。
   */
  private openRelatedBooksExplore(title: string, sourceUrl: string, exploreUrl: string): void {
    if (exploreUrl.length === 0) { return; }
    if (sourceUrl.length === 0) { return; }
    this.exploreShowTitle = title;
    this.exploreShowSourceUrl = sourceUrl;
    this.exploreShowUrl = exploreUrl;
    this.exploreShowReturnRoute = this.route;
    this.route = AppRoute.EXPLORE_SHOW;
  }

  /**
   * 批8（:369）：详情页点「放入书架」。照上游 AddToBookshelfUseCase.kt:26-40 六步：
   * 清 notShelf 位 → 冲突检测交给详情页面板 → 无冲突按 min-1 排序入架。
   * 详情页在有同名副本时不会调到这里（它先弹共存/迁移面板）。
   */
  private addCurrentBookToShelf(): void {
    const incoming = this.selectedBook;
    const bookUrl = incoming.contentPath ?? incoming.androidOriginalPath ?? '';
    if (bookUrl.length === 0) {
      this.showUnavailableAction('这本书没有可用的地址，无法加入书架');
      return;
    }
    if (this.books.some((item: Book) => appContainer().book.isSameBook(item, incoming))) {
      return;
    }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('当前上下文不可用，无法保存书架');
      return;
    }
    this.addOnlineBookToShelfWithToc(context, incoming).catch((error: Error) => {
      this.showUnavailableAction('加入书架失败：' + error.message);
    });
  }

  /**
   * 入架前补齐在线书的目录地址与章节行。
   *
   * 上游 `BookInfoViewModel.addToBookshelf`（:927-963）不是单纯 insert 书行：
   * 它 `bookRepository.insert(b)` 之后紧跟 `bookRepository.insertChapters(*currentChapterList)`，
   * 而 `currentChapterList` 来自 `loadBookInfo` → `loadChapter` —— 也就是**先取详情拿 tocUrl、
   * 再按 tocUrl 取目录**，两份数据一起入架。本地此前只写 books 行不写 chapters，
   * 于是 tocUrl 被钉在详情页地址、chapters 表 0 行，点「阅读」必报「在线目录为空」。
   */
  private async addOnlineBookToShelfWithToc(context: Context, incoming: Book): Promise<void> {
    let nextBook = appContainer().book.copyBook(incoming);
    nextBook.notShelf = false;
    if ((nextBook.order ?? 0) === 0) {
      nextBook.order = Math.min(0, ...this.books.map((book: Book) => book.order ?? 0)) - 1;
    }
    // ① 补详情（上游 upBook → loadBookInfo → WebBook.getBookInfoAwait）。
    //    失败不挡入架：书还是那本书，只是目录地址得等下次刷新目录时再补。
    if (!nextBook.isLocal) {
      const detail = await this.fetchOnlineBookDetail(nextBook);
      if (detail !== undefined) {
        nextBook = this.applyOnlineBookDetail(nextBook, detail);
      }
    }
    // ② 取目录（上游 loadChapter → WebBook.getChapterListAwait）。同样失败不挡入架。
    let rows: BookChapter[] = [];
    if (!nextBook.isLocal) {
      rows = await this.fetchOnlineBookChapters(nextBook);
      if (rows.length > 0) {
        nextBook.chapterCount = String(rows.length);
        const latest = rows[rows.length - 1].title;
        if (latest.length > 0) {
          nextBook.latestChapterTitle = latest;
        }
      }
    }
    await appContainer().book.saveImportedBooks(context, [nextBook]
      .filter((book: Book) => appContainer().book.isPersistableBook(book)));
    if (rows.length > 0) {
      await appContainer().book.saveChapters(context, nextBook.contentPath ?? '', rows);
    }
    this.books = [...this.books, nextBook];
    this.notShelfBooks = this.notShelfBooks.filter((book: Book) => !appContainer().book.isSameBook(book, nextBook));
    this.selectedBook = nextBook;
    this.showUnavailableAction('书籍已添加到书架');
  }

  /**
   * 取在线书详情（上游 `WebBook.getBookInfoAwait`）。书源不存在或取数失败返回 undefined，
   * 调用方按「补不上就先用搜索结果那份元信息」处理，不阻断主流程。
   */
  private async fetchOnlineBookDetail(book: Book): Promise<RemoteBookDetail | undefined> {
    const sourceUrl = book.origin ?? '';
    const bookUrl = book.contentPath ?? '';
    if (sourceUrl.length === 0 || bookUrl.length === 0) {
      return undefined;
    }
    try {
      // 变量链：把书已落的变量带进详情阶段（上游 Book 作 AnalyzeRule 的 ruleData）。
      const state = new SourceStageState();
      state.bookVariable = book.variable ?? '';
      // 上游 `WebBook.getBookInfoAwait`（WebBook.kt:251-258）：搜索结果已带详情页 HTML 时不再抓一次。
      return await BookSourceRuntime.detail(sourceUrl, bookUrl, state, book.infoHtml ?? '');
    } catch (error) {
      AppLog.put('取在线书详情失败：' + (error as Error).message);
      return undefined;
    }
  }

  /**
   * 把详情结果并回书对象。只搬上游 `BookInfo.analyzeBookInfo` 会改的那几项，
   * **不覆盖用户可能已经改过的书名/作者**（本地没有 ruleBookInfo.canReName，一律不改名）。
   */
  /**
   * 合并在线书详情。
   *
   * 具体规则搬到了 `bookSource/OnlineBookDetailMerger.ets`：有声书播放页的
   * `loadBookInfo` 要用同一套口径（上游两处都调 `WebBook.getBookInfoAwait`，
   * 它内部改 book 实例），两份实现会漂。
   */
  private applyOnlineBookDetail(book: Book, detail: RemoteBookDetail): Book {
    return mergeOnlineBookDetail(book, detail);
  }

  /** 按书上的 tocUrl 取目录（上游 `WebBook.getChapterListAwait`），失败返回空数组。 */
  private async fetchOnlineBookChapters(book: Book): Promise<BookChapter[]> {
    const sourceUrl = book.origin ?? '';
    const bookUrl = book.contentPath ?? '';
    const tocUrl = book.tocUrl ?? '';
    if (sourceUrl.length === 0 || bookUrl.length === 0) {
      return [];
    }
    let remote: RemoteChapter[] = [];
    try {
      const state = new SourceStageState();
      state.bookVariable = book.variable ?? '';
      // 上游 `WebBook.kt:330-338`：书地址与目录地址相同、且详情页 HTML 已存下时直接复用。
      remote = await BookSourceRuntime.toc(sourceUrl, bookUrl, tocUrl, state, book.tocHtml ?? '');
    } catch (error) {
      AppLog.put('取在线书目录失败：' + (error as Error).message);
      return [];
    }
    const bookKey = bookUrl;
    const rows: BookChapter[] = [];
    for (let index = 0; index < remote.length; index++) {
      const chapter = remote[index];
      const volume = chapter.isVolume === true;
      rows.push({
        url: chapter.url,
        title: chapter.title,
        isVolume: volume,
        tocLevel: volume ? 0 : 1,
        bookUrl: bookKey,
        index: index,
        // 章级变量（目录阶段 java.put）随行落库，正文阶段 java.get 要用。
        variable: chapter.variable ?? ''
      });
    }
    return rows;
  }

  /** 把书上已落的变量包成阶段快照（上游 Book 就是 AnalyzeRule 的 ruleData）。 */
  private sourceStateOfBook(book: Book): SourceStageState {
    const state = new SourceStageState();
    state.bookVariable = book.variable ?? '';
    return state;
  }

  /**
   * 详情页打开时补一次在线书的目录地址（上游 `upBook` → `loadBookInfo`）。
   * 只在 tocUrl 为空时跑，避免每次进详情都打一次网络；补到就静默写回，不弹提示。
   */
  private fillOnlineBookTocUrl(book: Book): void {
    if (book.isLocal) {
      return;
    }
    // 上游判据只有 `tocUrl.isEmpty()`（BookInfoViewModel.kt:1236），因为上游从详情到目录到正文
    // 共用同一个 Book 对象，`@put:` 写进去的变量天然还在。本地四个阶段是四次独立调用、靠落库
    // 往返，历史数据里存在「tocUrl 已有、variable 却是空的」这种上游不会出现的状态；
    // 对这种书再补一次详情，否则正文阶段 java.get('bid') 永远读不到。
    const hasTocUrl = (book.tocUrl ?? '').length > 0;
    const hasVariable = (book.variable ?? '').length > 0 && (book.variable ?? '') !== '{}';
    if (hasTocUrl && hasVariable) {
      return;
    }
    const sourceUrl = book.origin ?? '';
    const bookUrl = book.contentPath ?? '';
    if (sourceUrl.length === 0 || bookUrl.length === 0) {
      return;
    }
    // 上游 `WebBook.getBookInfoAwait`（WebBook.kt:251-258）：book.infoHtml 非空时直接拿它解析，
    // 不再发请求。搜索结果带回来的详情页 HTML 就存在这里，传下去才不白抓一次。
    BookSourceRuntime.detail(sourceUrl, bookUrl,
      this.sourceStateOfBook(book), book.infoHtml ?? '').then((detail: RemoteBookDetail) => {
      // 上游 `loadBookInfo` 成功回调是 `dbBook.updateTo(loadedBook)`（BookInfoViewModel.kt:1180-1192），
      // 详情结果整体并回书上，不挑字段。这里同样不因 tocUrl 为空就整批丢弃——
      // `@put:` 写入的变量（七猫的 bid）与 tocUrl 是两件事，丢了任何一个正文都读不了。
      const next = this.applyOnlineBookDetail(book, detail);
      const updated = this.books.map((item: Book) =>
        appContainer().book.isSameBook(item, book) ? next : item);
      this.books = updated;
      this.notShelfBooks = this.notShelfBooks.map((item: Book) =>
        appContainer().book.isSameBook(item, book) ? next : item);
      if (appContainer().book.isSameBook(this.selectedBook, book)) {
        this.selectedBook = next;
      }
      const context = this.getUIContext().getHostContext();
      if (context === undefined) {
        return;
      }
      appContainer().book.saveImportedBooks(context, [next]
        .filter((item: Book) => appContainer().book.isPersistableBook(item))).catch((error: Error) => {
        AppLog.put('回写在线书目录地址失败：' + error.message);
      });
    }).catch((error: Error) => {
      AppLog.put('补在线书目录地址失败：' + error.message);
    });
  }

  /**
   * 批8（:369）冲突·共存：两个副本都留架，只搬用户勾选的元信息，**不搬任何阅读记录**
   * （对齐上游 ResolveBookshelfConflictUseCase.coexist 的注释）。
   */
  private resolveShelfConflictCoexist(existingId: string): void {
    const existing = this.findShelfBookByKey(existingId);
    const incoming = this.selectedBook;
    if (existing === undefined) {
      this.showUnavailableAction('原书已不在书架，无法共存');
      return;
    }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('当前上下文不可用，无法保存书架');
      return;
    }
    const nextBook = appContainer().book.copyBook(incoming);
    nextBook.notShelf = false;
    nextBook.order = Math.min(0, ...this.books.map((book: Book) => book.order ?? 0)) - 1;
    // 只复制可用元信息字段，进度/章节/阅读记录保持新书自己的（无进度）。
    if (existing.coverUri !== undefined && existing.coverUri.length > 0) {
      nextBook.coverUri = existing.coverUri;
    }
    if (existing.description !== undefined && existing.description.length > 0) {
      nextBook.description = existing.description;
    }
    if (existing.category.length > 0) {
      nextBook.category = existing.category;
    }
    const saved = appContainer().book.saveImportedBooks(context, [nextBook]
      .filter((book: Book) => appContainer().book.isPersistableBook(book)));
    saved.then(() => {
      this.books = [...this.books, nextBook];
      this.notShelfBooks = this.notShelfBooks.filter((book: Book) => !appContainer().book.isSameBook(book, nextBook));
      this.selectedBook = nextBook;
      this.showUnavailableAction('已加入书架（与原书共存）');
    }).catch((error: Error) => {
      this.showUnavailableAction('加入书架失败：' + error.message);
    });
  }

  /**
   * 批8（:369）冲突·迁移：等价换源（旧书删除、阅读会话整体平移）。
   * 上游 ResolveBookshelfConflictUseCase.migrate 的硬约束：**新书目录拉不到必须中止**，
   * 否则等于删旧书并把进度重置到第一章——这里先拉目录，空则直接返回、旧书与进度都不动。
   */
  private async resolveShelfConflictMigrate(existingId: string): Promise<void> {
    const existing = this.findShelfBookByKey(existingId);
    const incoming = this.selectedBook;
    if (existing === undefined) {
      this.showUnavailableAction('原书已不在书架，无法迁移');
      return;
    }
    if (incoming.isLocal) {
      this.showUnavailableAction('本地书没有书源，无法迁移进度');
      return;
    }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('当前上下文不可用，无法迁移');
      return;
    }
    const sourceUrl = incoming.origin ?? '';
    const tocUrl = incoming.tocUrl ?? incoming.contentPath ?? '';
    let chapters: RemoteChapter[] = [];
    try {
      // 上游 `WebBook.kt:330-338`：书地址与目录地址相同、且详情页 HTML 已存下时直接复用。
      chapters = await BookSourceRuntime.toc(sourceUrl, incoming.contentPath ?? '', tocUrl,
        this.sourceStateOfBook(incoming), incoming.tocHtml ?? '');
    } catch (error) {
      const message = (error as Error).message;
      AppLog.put('迁移取目录失败：' + message);
      this.showUnavailableAction('获取目录失败：' + message + '，迁移已中止');
      return;
    }
    if (chapters.length === 0) {
      this.showUnavailableAction('获取目录失败：目录为空，迁移已中止');
      return;
    }
    const candidate: ChangeSourceCandidate = {
      sourceUrl: sourceUrl,
      sourceName: incoming.originName ?? '',
      // 自动换源的成功候选：不参与书评分排序，源顺序与最新章节取书自身的值。
      bookScore: 0,
      originOrder: 0,
      lastChapterTitle: incoming.latestChapterTitle ?? '',
      book: incoming.contentPath === undefined ? null : {
        bookUrl: incoming.contentPath,
        origin: sourceUrl,
        originName: incoming.originName ?? '',
        name: incoming.title,
        author: incoming.author,
        kind: incoming.category,
        coverUrl: incoming.coverUri ?? '',
        intro: incoming.description ?? '',
        lastChapter: incoming.latestChapterTitle ?? '',
        wordCount: incoming.wordCount ?? '',
        updateTime: '',
        tocUrl: tocUrl
      },
      chapters: chapters,
      chapterCount: chapters.length,
      verified: true,
      message: '',
      chapterWordCount: -1,
      chapterWordCountText: '',
      respondTime: -1
    };
    const previousSelected = this.selectedBook;
    this.selectedBook = existing;
    await this.applyChangeSource(candidate, defaultMigrationOptions());
    // 迁移完成后新书已由 applyChangeSource 落库并成为 selectedBook（继承旧书的在架位与进度），
    // 这里只把当初从详情页落库的未上架副本清掉。
    this.notShelfBooks = this.notShelfBooks.filter((book: Book) => !appContainer().book.isSameBook(book, previousSelected));
  }

  private onAddOnlineBook(item: MergedBook): void {
    const source = item.book;
    const bookUrl = source.bookUrl;
    if (bookUrl.length === 0) {
      this.showUnavailableAction('该书没有可用的详情地址，无法加入书架');
      return;
    }
    const normalize = (value: string): string => value.replace(/[\p{Z}\s]+/gu, ' ').trim().toLowerCase();
    const keyName = normalize(source.name);
    const keyAuthor = normalize(source.author);
    // 判重：同 bookUrl 视为同一本；否则书名规范化相等且作者兼容（任一方空放宽）。
    const existing = this.books.find((book: Book) => {
      if ((book.contentPath ?? '') === bookUrl) { return true; }
      const nameEq = normalize(book.title) === keyName;
      if (!nameEq) { return false; }
      const author = normalize(book.author);
      return keyAuthor.length === 0 || author.length === 0 || author === keyAuthor;
    });
    if (existing !== undefined) {
      // 已在书架：直接打开那本（上游同 URL 判为已存在即进阅读）。
      this.openBook(existing);
      return;
    }
    const origin = item.origins.length > 0 ? item.origins[0] : source.origin;
    const onlineBook: Book = {
      id: appContainer().book.bookIdFromUrl(bookUrl),
      title: source.name,
      author: source.author,
      category: source.kind ?? '',
      kind: source.kind.length > 0 ? source.kind : undefined,
      lastChapter: source.lastChapter,
      progress: 0,
      chapterIndex: 0,
      chapterCount: '0',
      wordCount: source.wordCount.length > 0 ? source.wordCount : undefined,
      latestChapterTitle: source.lastChapter.length > 0 ? source.lastChapter : undefined,
      coverUri: source.coverUrl.length > 0 ? source.coverUrl : undefined,
      // 在线书 contentPath 只是逻辑主键（= 详情页 URL），绝不读本地文件。
      contentPath: bookUrl,
      isLocal: false,
      origin: origin,
      originName: source.originName,
      tocUrl: source.tocUrl.length > 0 ? source.tocUrl : bookUrl,
      order: Math.min(0, ...this.books.map((book: Book) => book.order ?? 0)) - 1
    };
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地书架，加入失败');
      return;
    }
    appContainer().book.saveImportedBooks(context, [...this.books, onlineBook]
      .filter((book: Book) => appContainer().book.isPersistableBook(book)))
      .then(() => {
        this.books = [...this.books, onlineBook];
        this.openBook(onlineBook);
      })
      .catch((error: Error) => {
        this.showUnavailableAction('加入书架失败：' + error.message);
      });
  }

  /**
   * 重新识别书架里所有本地 TXT 的目录，对应上游书架的「更新目录」。
   *
   * 导入时选中的章节正则会固定在 Book.tocRule 上，规则调整后已有书的目录不会变，
   * 这里给用户一个主动重算的入口：清掉缓存规则、重新匹配、按字符偏移迁移阅读位置。
   * 与上游一致，书签与划线/笔记按原章节号保留，不随新目录重映射。
   *
   * books 不传 = 处理 whole `this.books`（三点菜单的「更新目录」走这条）；
   * 传了就只处理这一批，其余书原样带进 updatedBooks 参与落库——
   * 书架下拉刷新（refreshBookshelfFromPull）依赖这个口径，漏带会把没刷的书写丢。
   */
  private async refreshAllToc(books?: Book[]): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地书架，未更新目录');
      return;
    }
    const source: Book[] = books ?? this.books;
    const localBooks = source.filter((book: Book) =>
      book.isLocal && book.format === 'txt' && book.contentPath !== undefined);
    if (localBooks.length === 0) {
      this.showUnavailableAction('书架里没有可更新目录的本地 TXT');
      return;
    }
    let updatedCount = 0;
    let failedCount = 0;
    const updatedBooks: Book[] = [];
    for (let index = 0; index < source.length; index++) {
      const book = source[index];
      if (book === undefined) { continue; }
      if (!book.isLocal || book.format !== 'txt' || book.contentPath === undefined) {
        updatedBooks.push(book);
        continue;
      }
      const refreshingKey = book.contentPath ?? book.androidOriginalPath ?? '';
      this.refreshingBookIds = [...this.refreshingBookIds, refreshingKey];
      try {
        const result = await appContainer().book.refreshToc(book, this.readerMaxLengthWithNoToc);
        if (result.changed) {
          // 目录重算会重建整份章节行；books 行本来就在，先把 chapters 表覆盖掉。
          await appContainer().book.saveChapters(context, result.book.contentPath ?? '', result.chapters);
          updatedBooks.push(result.book);
          updatedCount += 1;
          if (this.selectedBook.id === result.book.id) {
            this.selectedBook = result.book;
          }
        } else {
          updatedBooks.push(book);
        }
      } catch (_) {
        // 单本书读不出来不该让整批失败，其余书照常更新。
        failedCount += 1;
        updatedBooks.push(book);
      } finally {
        this.refreshingBookIds = this.refreshingBookIds.filter((key: string) => key !== refreshingKey);
      }
    }
    if (updatedCount === 0 && failedCount === 0) {
      this.showUnavailableAction(books === undefined
        ? '所有本地 TXT 的目录都没有变化' : '当前分组没有需要更新的目录');
      return;
    }
    try {
      await appContainer().book.saveImportedBooks(context,
        updatedBooks.filter((book: Book) => appContainer().book.isPersistableBook(book)));
    } catch (_) {
      this.showUnavailableAction('目录已更新，但保存失败，重新打开后可能回到旧目录');
      return;
    }
    if (books === undefined) {
      // 全量分支：updatedBooks 就是 this.books 的全量映射，直接换掉。
      this.books = updatedBooks;
    } else {
      // 限定范围分支：updatedBooks 只含这一批书，按 id 合并回 this.books，
      // 其余书（包括不在当前分组、以及非本地 TXT）保持原对象不动。
      const changedById = new Map<string, Book>();
      updatedBooks.forEach((book: Book) => changedById.set(book.id, book));
      this.books = this.books.map((book: Book) => changedById.get(book.id) ?? book);
    }
    const parts: string[] = [];
    if (updatedCount > 0) { parts.push(`已更新 ${updatedCount} 本`); }
    if (failedCount > 0) { parts.push(`${failedCount} 本读取失败已跳过`); }
    this.showUnavailableAction(`更新目录完成：${parts.join('，')}`);
  }

  /**
   * 等在线书源的目录刷新队列跑空。
   *
   * 上游 `BookshelfViewModel.kt:1274-1281` 的 `completeRefreshIfIdle` 是「三空才收
   * `isRefreshingFlow`」：waitUp 空、onUp 空、job 不在跑。本地等价物是
   * `TocRefreshQueue.isRunning() === false && TocRefreshQueue.pendingCount() === 0`。
   *
   * 队列本身没有「跑完通知」，只能短轮询；120ms 与书架刷新的感知粒度相当。
   * 上限 60 秒兜底：单本刷新卡在网络上时不能把下拉指示器永远转下去（超时按已收尾处理，
   * 与上游 `completeRefreshIfIdle` 只在队列真空时才收的口径相比，这是有意的降级，
   * 因为本地没有上游那套 Job 取消语义）。
   */
  private async waitTocQueueIdle(): Promise<void> {
    const deadline = Date.now() + 60000;
    while (TocRefreshQueue.isRunning() || TocRefreshQueue.pendingCount() > 0) {
      if (Date.now() >= deadline) {
        return;
      }
      await new Promise<void>((resolve: () => void) => {
        setTimeout(() => { resolve(); }, 120);
      });
    }
  }

  /**
   * 书架下拉刷新。
   *
   * 对齐上游 BookshelfViewModel.kt:1111-1117 的 refreshBooks：
   * 只刷新「当前分组」的书，且受 bookshelfRefreshingLimit 限制（0 = 不限制）。
   * 上游是 `books.take(limit)`，这里同样按当前顺序取前 limit 本，
   * 否则几百本书的书架下拉一次要转很久。
   *
   * 分组名口径跟 BookshelfPage.activeFilter() 一致：'全部' 表示不加分组过滤。
   *
   * B-19（2026-11-29）：两路并行，收尾等两路都完（上游 `completeRefreshIfIdle` 三空才收）。
   * 在线书源交给 `TocRefreshQueue` 并发池（上游 `enqueueTocUpdate` 的 `!it.isLocal` 口径），
   * 本地 TXT 仍走 `refreshAllToc` 串行（上游本地书目录重算在书详情页 `loadChapter`）。
   */
  private async refreshBookshelfFromPull(groupName: string): Promise<void> {
    const limit = this.bookshelfLayout.bookshelfRefreshingLimit;
    const groupBooks = groupName === '全部' ? this.books
      : this.books.filter((book: Book) => (book.groupNames ?? []).includes(groupName));
    const target = limit > 0 ? groupBooks.slice(0, limit) : groupBooks;
    // :368（批6，r360）：下拉刷新也算一次「书架数据在动」，标题同样先隐去再逐字淡入。
    this.bookshelfLoading = true;
    try {
      const context = this.getUIContext().getHostContext();
      if (context === undefined) {
        return;
      }
      // 在线书源走并发池（B-19）：上游 `BookshelfViewModel.kt:1175` 的 `enqueueTocUpdate`
      // 用 `books.filter { !it.isLocal && it.canUpdate }` 选候选，本地同口径。
      // 本地 TXT 不进池——上游本地书的目录重算在书详情页 `BookInfoViewModel.loadChapter`
      // 的 `if (book.isLocal)` 分支，不在这条批量链路上——仍由下面的 refreshAllToc 串行处理。
      const onlineUrls: string[] = [];
      for (const book of target) {
        if (book.isLocal || book.canUpdate === false) {
          continue;
        }
        const key = book.contentPath ?? '';
        if (key.length > 0) {
          onlineUrls.push(key);
        }
      }
      if (onlineUrls.length > 0) {
        TocRefreshQueue.add(onlineUrls, (bookUrl: string) => this.refreshOnlineToc(context, bookUrl));
      }
      // 本地 TXT 一条都没有时不调 refreshAllToc：它会弹「书架里没有可更新目录的本地 TXT」，
      // 而这次下拉要做的其实全在并发池里。
      const hasLocalTxt = target.some((book: Book) =>
        book.isLocal && book.format === 'txt' && book.contentPath !== undefined);
      if (hasLocalTxt) {
        await this.refreshAllToc(target);
      }
      // 三空才收指示器（上游 completeRefreshIfIdle）：本地 TXT 串行与在线书源并发两路都跑完。
      await this.waitTocQueueIdle();
    } finally {
      this.bookshelfLoading = false;
    }
  }

  /**
   * 首页下拉刷新：重读书架与阅读记录，让首页三块数字都是最新的。
   *
   * 上游对应 HomepageViewModel.kt:648-663 的 onRefresh()：取消在途加载、重新从各模块
   * 拉一遍、全部结束后把 isRefreshing 置回 false。本地首页没有「模块」，数据源是 books
   * 表与 read_record 表，所以等价于重读这两张表。
   * WebDAV 备份信息不在这里刷：上游也是分离的两条数据流（HomeViewModel.kt:328 的
   * refreshLatestBackup 由别的事件触发，不在 onRefresh 链路里）。
   */
  private async refreshHomeFromPull(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    // :368（批6，r360）：首页下拉同样驱动书架标题的加载态。
    this.bookshelfLoading = true;
    try {
      await this.restoreImportedBooks(context);   // books / bookGroups
      await this.reloadReadRecordData(context);   // readTimeRecords / details / summaries
    } finally {
      this.bookshelfLoading = false;
    }
  }

  /**
   * 当前纸色。优先取用户自定义的背景色（上游 `bgStr`/`bgStrNight`），
   * 没有自定义时回落到 `paperIndex` 指向的内置方案——`READER_BACKGROUND_STYLES`
   * 因此从「唯一来源」降级为「预设」。
   * `bgType` 为 2 时 `bgStr` 存的是图片路径，纸色仍取内置方案，图片由 ReaderPage 叠在上面。
   */
  private getPaperColor(): string {
    const custom = this.readerNightMode ? this.readerBgStrNight : this.readerBgStr;
    const customType = this.readerNightMode ? this.readerBgTypeNight : this.readerBgType;
    if (customType === 0 && custom.length > 0) { return custom; }
    const style = this.backgroundStyles[Math.max(0, Math.min(this.backgroundStyles.length - 1, this.paperIndex))];
    return style === undefined ? '#000000' : (this.readerNightMode ? style.nightColor : style.dayColor);
  }
  /**
   * 批8 D 组（:923）：当前排版名 = 背景样式名。
   * 自定义背景色（bgType=0 且 bgStr 非空）没有对应预设名，返回空串＝只让全局规则生效，
   * 与上游 configName 列表不含当前自定义排版时全局规则仍生效的语义一致。
   */
  private currentReaderConfigName(): string {
    const customType = this.readerNightMode ? this.readerBgTypeNight : this.readerBgType;
    const custom = this.readerNightMode ? this.readerBgStrNight : this.readerBgStr;
    if (customType === 0 && custom.length > 0) { return ''; }
    const style = this.backgroundStyles[Math.max(0, Math.min(this.backgroundStyles.length - 1, this.paperIndex))];
    return style === undefined ? '' : style.name;
  }

  /** 当前生效的正文颜色；上游 `textColor`/`textColorNight`。 */
  private getReadingTextColorSetting(): string {
    return this.readerNightMode ? this.readerTextColorNight : this.readerTextColor;
  }
  /** 当前生效的强调色；上游 `textAccentColor`/`textAccentColorNight`。 */
  private getTextAccentColorSetting(): string {
    return this.readerNightMode ? this.readerTextAccentColorNight : this.readerTextAccentColor;
  }
  /** 当前生效的状态栏图标深浅；上游 `darkStatusIcon`/`darkStatusIconNight`。 */
  private getDarkStatusIconSetting(): boolean {
    return this.readerNightMode ? this.readerDarkStatusIconNight : this.readerDarkStatusIcon;
  }
  /** 当前生效的背景图片路径；空串表示没有自定义图片。 */
  private getReaderBackgroundImage(): string {
    const custom = this.readerNightMode ? this.readerBgStrNight : this.readerBgStr;
    const customType = this.readerNightMode ? this.readerBgTypeNight : this.readerBgType;
    return customType !== 0 ? custom : '';
  }

  /**
   * 重新识别当前这本书的目录，对应上游目录页「更新目录」菜单项。
   *
   * 与书架级批量更新共用 BookRepository.refreshToc，差别只在范围是一本书。
   * 与上游一致，书签与划线/笔记按原章节号保留，不随新目录重映射。
   */
  private async refreshCurrentToc(): Promise<void> {
    await this.refreshBookInfo(this.selectedBook);
  }

  /**
   * 刷新书籍信息（批 7 的 `:280`）：重扫正文重切目录。
   *
   * 与「更新目录」是同一条链路，只是能指定书；返回是否真的换了目录。
   * 三条提示文案与更新目录保持一致，不另起措辞。
   */
  private async refreshBookInfo(book: Book): Promise<boolean> {
    if (!book.isLocal || book.format !== 'txt' || book.contentPath === undefined) {
      this.showUnavailableAction('仅本地 TXT 书籍支持更新目录');
      return false;
    }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地书架，未更新目录');
      return false;
    }
    let result: TocRefreshResult;
    try {
      result = await appContainer().book.refreshToc(book, this.readerMaxLengthWithNoToc);
    } catch (_) {
      this.showUnavailableAction('读取正文失败，目录未更新');
      return false;
    }
    if (!result.changed) {
      this.showUnavailableAction('目录没有变化');
      return false;
    }
    const nextBook = result.book;
    const updatedBooks = this.books.map((item: Book) => item.id === nextBook.id ? nextBook : item);
    try {
      await appContainer().book.saveImportedBooks(context,
        updatedBooks.filter((item: Book) => appContainer().book.isPersistableBook(item)));
      // 目录重算会重建整份章节行；books 行本来就在，先把 chapters 表覆盖掉。
      await appContainer().book.saveChapters(context, nextBook.contentPath ?? '', result.chapters);
    } catch (_) {
      this.showUnavailableAction('目录已更新，但保存失败，重新打开后可能回到旧目录');
      return false;
    }
    this.books = updatedBooks;
    this.selectedBook = nextBook;
    const chapterCount = result.chapters.length;
    this.showUnavailableAction(`更新目录完成：共 ${chapterCount} 章`);
    return true;
  }

  /**
   * 书源登录脚本调了 `java.refreshBookInfo()`（上游 `SourceLoginJsExtensions.kt:61`
   * → `BookInfoViewModel.kt:193-198`）。
   *
   * 上游订阅方是书详情页的 ViewModel，`currentBook?.let { refreshBook(book) }`——
   * 只有在详情页才有 currentBook，别的页面收到事件什么都不做。本地同一口径：
   * 不在书详情路由上就直接返回。
   *
   * 上游 `refreshBook(book)`（`BookInfoViewModel.kt:1119-1143`）的动作：
   * ① 本地书 → `book.tocUrl = ""` 后 `remoteBookRepository.refreshLocalBook(book)`；
   * ② 在线书 → 书源名与 `book.originName` 不一致时改回书源名；
   * ③ 失败：`ObjectNotFoundException` 把 `book.origin` 置成 `BookType.localTag`，其余只记日志；
   * ④ 无论如何 `onFinally` 都走 `loadBookInfo(book, canReName = false)`（即重取详情 + 重取目录）。
   * 本地 `refreshBookInfo(book)` 走的是本地 TXT 的目录重算（对应 ① 那支），
   * 在线书的 ②③④ 由下面的 `refreshOnlineBookAfterSourceLogin` 承接。
   */
  private onRefreshBookInfoRequested(): void {
    if (this.route !== AppRoute.BOOK_INFO) {
      return;
    }
    const book: Book | undefined = this.selectedBook;
    if (book === undefined) {
      return;
    }
    if (book.isLocal) {
      this.refreshBookInfo(book).catch((error: Error) => {
        AppLog.put('书源脚本刷新书信息失败：' + error.message);
      });
      return;
    }
    this.refreshOnlineBookAfterSourceLogin(book).catch((error: Error) => {
      AppLog.put('书源脚本刷新书信息失败：' + error.message);
    });
  }

  /**
   * 书源登录脚本调了 `java.refreshBookToc()`（上游 `SourceLoginJsExtensions.kt:65`
   * → `BookInfoViewModel.kt:199-204` 的 `loadChapter(book)`）。
   *
   * 上游 `loadChapter`（`BookInfoViewModel.kt:1326`）对在线书走
   * `WebBook.getChapterList` 重取目录并覆盖章节行。本地对应的完整链路是
   * `RefreshTocUseCase.execute`（它自己处理「tocUrl 为空先取详情」「书源不存在打 updateError 位」
   * 「写回五个计数」「清 updateError 位」「删旧章写新章」），直接复用它而不是另写一份。
   */
  private onRefreshBookTocRequested(): void {
    if (this.route !== AppRoute.BOOK_INFO) {
      return;
    }
    const book: Book | undefined = this.selectedBook;
    if (book === undefined) {
      return;
    }
    if (book.isLocal) {
      this.refreshBookInfo(book).catch((error: Error) => {
        AppLog.put('书源脚本刷新目录失败：' + error.message);
      });
      return;
    }
    this.reloadOnlineBookTocAfterSourceLogin(book).catch((error: Error) => {
      AppLog.put('书源脚本刷新目录失败：' + error.message);
    });
  }

  /**
   * 书源登录脚本调了 `java.refreshContent()`（上游 `SourceLoginJsExtensions.kt:69`
   * → `ReadBookViewModel.kt:1871-1875` 的 `_effects.tryEmit(ReadBookEffect.RefreshBookContent)`）。
   *
   * 上游消费在 `ReadBookController.kt:2489`：
   * `ReadBook.clearTextChapter(); ReadBook.book?.let { viewModel.refreshContentDur(it) }`——
   * 清掉当前章的正文缓存后按当前进度重读一次。本地同一口径：
   * 只在阅读器路由上处理（上游也只有 ReadBookViewModel 订阅），复用
   * `refreshReaderCurrentChapter()` 的「删本章缓存 → 重取正文」链路。
   */
  private onRefreshBookContentRequested(): void {
    if (this.route !== AppRoute.READER) {
      return;
    }
    this.refreshReaderCurrentChapter().catch((error: Error) => {
      AppLog.put('书源脚本刷新正文失败：' + error.message);
    });
  }

  /**
   * 批4（r372）：`UP_SEEK_BAR` 的接收侧。
   *
   * 上游 `ReadBookViewModel.kt:1867-1870`：
   * ```kotlin
   * eventFlow<Boolean>(EventBus.UP_SEEK_BAR).collect {
   *     refreshFromReadBook()
   *     _effects.tryEmit(ReadBookEffect.UpSeekBar)
   * }
   * ```
   * 发送点是 `ApplyReadSettingUseCase.kt:34`（`ReadConfigIntent.ProgressBarBehaviorChanged`）。
   *
   * 本地滑块刻度由 `ReaderPage` 按 `progressBehavior` 现算（`getProgressSliderMaximum`），
   * 宿主这一侧只需把「设置已变」这件事推给阅读页：`readerSettingsRevision` 递增会让
   * 阅读页重建一次，等价于上游的 `UpSeekBar` effect。
   */
  private onUpSeekBarRequested(): void {
    if (this.route !== AppRoute.READER) {
      return;
    }
    this.readerSettingsRevision += 1;
  }

  /**
   * 批4（r372）：`UPDATE_READ_ACTION_BAR` 的接收侧。
   *
   * 上游该 tag 有 14 处发送（`ReadConfigUpdateDelegate.kt` 十处、`ReadStyleDelegate.kt` 三处、
   * `ApplyReadSettingUseCase.kt:25`、`ReadBook.kt:725`），值恒为 `true`；订阅方是
   * `ReadAloudPlayerCoordinator.kt:481-486` 的 `EVENT_KEYS`，作用是让听书面板重建快照
   * （菜单项改动会影响正文分段/动作栏配置）。
   *
   * 本地听书页的文本/章节由宿主 `@Prop` 下发，所以这里递增 `readerSettingsRevision`
   * 让阅读页与听书浮层都重取一次设置快照，等价于上游「重合成状态」。
   */
  private onUpdateReadActionBarRequested(): void {
    this.readerSettingsRevision += 1;
  }

  /**
   * 在线书在书源脚本要求刷新后的「重取详情 + 重取目录」。
   *
   * 对齐上游 `BookInfoViewModel.refreshBook` 的 `onFinally { loadBookInfo(book, canReName = false) }`：
   * 先按详情口径重取一次（本地是 `fetchOnlineBookDetail` + `applyOnlineBookDetail`），
   * 再走 `RefreshTocUseCase` 重取目录。两步都不改书名/作者（`canReName = false` 的含义）。
   */
  private async refreshOnlineBookAfterSourceLogin(book: Book): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const sourceUrl = book.origin ?? '';
    if (sourceUrl.length === 0) {
      return;
    }
    // 上游 ②：`if (book.originName != bs.bookSourceName) book.originName = bs.bookSourceName`。
    const sourceName = appContainer().bookSource.getAll()
      .find((item: BookSource) => item.bookSourceUrl === sourceUrl)?.bookSourceName ?? '';
    let next = appContainer().book.copyBook(book);
    if (sourceName.length > 0 && (next.originName ?? '') !== sourceName) {
      next.originName = sourceName;
    }
    // 上游 ④ 的详情半段：`loadBookInfo` → `WebBook.getBookInfo`。
    const detail = await this.fetchOnlineBookDetail(next);
    if (detail !== undefined) {
      next = this.applyOnlineBookDetail(next, detail);
    } else {
      // 上游 ③ 的 `ObjectNotFoundException` 分支：书源没了就把 origin 打回本地标记，
      // 让这本书退化成「无源可更」而不是每次打开都再试一次网络。
      if (sourceName.length === 0) {
        next.origin = BOOK_TYPE_LOCAL_TAG;
      } else {
        AppLog.put(`下载远程书籍<${next.title}>失败`);
      }
    }
    await this.persistRefreshedOnlineBook(context, next);
    // 上游 ④ 的目录半段：`loadChapter(book)`。
    await this.reloadOnlineBookTocAfterSourceLogin(next);
  }

  /** 在线书重取目录并落库（`RefreshTocUseCase` 已含全部写回步骤，这里只负责同步内存）。 */
  private async reloadOnlineBookTocAfterSourceLogin(book: Book): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const bookUrl = appContainer().book.bookUrlOf(book);
    if (bookUrl.length === 0) {
      return;
    }
    try {
      const outcome: TocRefreshOutcome = await RefreshTocUseCase.execute(context, bookUrl);
      const next = outcome.book;
      if (next === undefined) {
        return;
      }
      const chapterCount = outcome.chapters.length;
      next.chapterCount = String(chapterCount);
      if (chapterCount > 0) {
        next.latestChapterTitle = outcome.chapters[chapterCount - 1].title;
      }
      await this.persistRefreshedOnlineBook(context, next);
      this.showUnavailableAction('目录已刷新：共 ' + chapterCount + ' 章');
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      this.showUnavailableAction('目录刷新失败：' + message);
    }
  }

  /** 把重取后的书行写回内存与库（书架、未上架列表、当前选中三处同步）。 */
  private async persistRefreshedOnlineBook(context: Context, next: Book): Promise<void> {
    this.books = this.books.map((item: Book) =>
      appContainer().book.isSameBook(item, next) ? next : item);
    this.notShelfBooks = this.notShelfBooks.map((item: Book) =>
      appContainer().book.isSameBook(item, next) ? next : item);
    if (appContainer().book.isSameBook(this.selectedBook, next)) {
      this.selectedBook = next;
    }
    await appContainer().book.saveImportedBooks(context, [next]
      .filter((item: Book) => appContainer().book.isPersistableBook(item)));
  }

  /** 置顶（批 7 的 `:284`）：order 落到最小值的更前一位。 */
  private async topSelectedBook(book: Book): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地书架');
      return;
    }
    try {
      await appContainer().book.topBook(context, book);
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '置顶失败');
      return;
    }
    const reloaded = await appContainer().book.loadImportedBooks(context);
    this.books = reloaded
      .filter((item: Book) => appContainer().book.isPersistableBook(item))
      // 批8（:1153）：未上架的书不进书架，重载后同样按 notShelf 位过滤。
      .filter((item: Book) => item.notShelf !== true);
    const updated = this.books.find((item: Book) => item.id === book.id);
    if (updated !== undefined) { this.selectedBook = updated; }
    this.showUnavailableAction('已置顶');
  }

  /** 翻转「删除前先确认」（批 7 的 `:291`）。 */
  private async toggleBookInfoDeleteAlert(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const next: boolean = !this.bookInfoDeleteAlert;
    try {
      await appContainer().bookInfoSettings.save(context, { deleteAlert: next });
    } catch (_) {
      this.showUnavailableAction('删除确认设置保存失败');
      return;
    }
    this.bookInfoDeleteAlert = next;
    this.showUnavailableAction(next ? '移出书架前会先确认' : '移出书架不再确认');
  }

  /** 详情页书名/作者点击：预填关键词并进搜索页（批 7 的 `:296` `:297`）。 */
  private openSearchWithKeyword(keyword: string): void {
    this.searchPageQuery = keyword;
    this.searchPageScope = '';
    this.openSearch();
  }

  /**
   * 应用「目录规则预览页」选中的规则：写回 Book.tocRule 并按这条规则重切目录。
   *
   * 对齐上游 `TocViewModel.saveTocRegex`（`ui/book/toc/TocViewModel.kt:802-814`）：
   * 上游写 `book.tocUrl = newRegex` 后调 `replaceChaptersAndUpdateBook` 重算章节。
   * 本地对应 `BookRepository.refreshToc(..., forcedRule)`，它会把新规则写进 `Book.tocRule`。
   *
   * 与「更新目录」的区别只在规则来源：这里用用户挑定的那条，不再按规则库自动选。
   */
  private async applyTocRule(chapterRule: string, ruleName: string): Promise<void> {
    const book = this.selectedBook;
    if (!book.isLocal || book.format !== 'txt' || book.contentPath === undefined) {
      this.showUnavailableAction('仅本地 TXT 书籍支持应用目录规则');
      return;
    }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地书架，规则未应用');
      return;
    }
    let result: TocRefreshResult;
    try {
      result = await appContainer().book.refreshToc(book, this.readerMaxLengthWithNoToc, [], chapterRule);
    } catch (_) {
      this.showUnavailableAction('读取正文失败，规则未应用');
      return;
    }
    const nextBook = result.book;
    const updatedBooks = this.books.map((item: Book) => item.id === nextBook.id ? nextBook : item);
    try {
      await appContainer().book.saveImportedBooks(context,
        updatedBooks.filter((item: Book) => appContainer().book.isPersistableBook(item)));
      if (result.changed) {
        await appContainer().book.saveChapters(context, nextBook.contentPath ?? '', result.chapters);
      }
    } catch (_) {
      this.showUnavailableAction('规则已应用，但保存失败，重新打开后可能回到旧目录');
      return;
    }
    this.books = updatedBooks;
    this.selectedBook = nextBook;
    if (!result.changed) {
      // 规则没变或切出来的目录完全一致：上游同样会提示 success（它只区分失败），
      // 这里给更具体的一句话，免得用户以为没生效。
      this.showUnavailableAction(`已应用「${ruleName}」，目录无变化`);
      return;
    }
    this.showUnavailableAction(`已应用「${ruleName}」：共 ${result.chapters.length} 章`);
  }
  /**
   * 打开书籍前检查「同书名 + 作者为空」的旧阅读记录归属。
   * 决定持久化在 readRecordAliasDecisions；同名多副本时不沿用旧决定，重新确认。
   * 对应上游 ReadRecordAliasDelegate.check / resolve，弹窗在独立协程里进行，不阻塞开书。
   */
  private checkReadRecordAlias(book: Book): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined || book.author.trim().length === 0) { return; }
    appContainer().readRecord.loadUnknownAuthorRecords(context, book.title).then(
      async (sources: ReadRecordSummary[]): Promise<void> => {
        if (sources.length === 0) { return; }
        const key = appContainer().readRecord.aliasKey(book.title, book.author);
        const decision = await appContainer().readRecord.loadAliasDecision(context, key);
        const shelfCopies = this.books.filter((item: Book) =>
          item.title === book.title && item.author === book.author).length;
        const ambiguous = shelfCopies > 1;
        if (!ambiguous && decision === 'KEEP') { return; }
        if (!ambiguous && decision === 'MERGE') {
          const target: ReadRecordSummary = {
            deviceId: '', bookName: book.title, bookAuthor: book.author,
            readTime: 0, lastRead: 0
          };
          await appContainer().readRecord.mergeReadRecords(context, target, sources);
          await this.reloadReadRecordData(context);
          return;
        }
        const totalMs = sources.reduce((total: number, item: ReadRecordSummary) => total + item.readTime, 0);
        const merge = await this.askReadRecordAlias(book.title, appContainer().readRecord.formatDuration(totalMs));
        await appContainer().readRecord.saveAliasDecision(context, key, merge);
        if (merge) {
          const target: ReadRecordSummary = {
            deviceId: '', bookName: book.title, bookAuthor: book.author,
            readTime: 0, lastRead: 0
          };
          await appContainer().readRecord.mergeReadRecords(context, target, sources);
          await this.reloadReadRecordData(context);
        }
      });
  }

  /** 「合并还是保留」弹窗；选完由 checkReadRecordAlias 记住决定。 */
  private askReadRecordAlias(bookTitle: string, totalLabel: string): Promise<boolean> {
    return new Promise<boolean>((resolve: (value: boolean) => void) => {
      this.getUIContext().showAlertDialog({
        title: '合并还是保留',
        message: `《${bookTitle}》存在作者为空的旧阅读记录（累计 ${totalLabel}）。是否合并到当前作者？`,
        autoCancel: false,
        primaryButton: { value: '保留', action: () => resolve(false) },
        secondaryButton: { value: '合并', action: () => resolve(true) }
      });
    });
  }

  /**
   * 批10（:527）：该不该自动换源。
   * 上游 ReadBookLoadDelegate.kt:210-213 的判据是「不是本地书 && 书源对象取不到」；
   * 本地没有书源对象这一层，等价物是「在线书的目录抓不下来」——loadChapters 失败时
   * 会在 BookRepository.lastTocError 留原因并返回空目录，这里用「有错误 或 目录为空」判。
   */
  private shouldAutoChangeSource(book: Book): boolean {
    if (!appContainer().book.isOnlineBook(book)) { return false; }
    if (!this.readerAutoChangeSource) { return false; }
    if (appContainer().book.lastTocError.length > 0) { return true; }
    return appContainer().book.cachedChapterTitles(book).length === 0;
  }

  /**
   * 批10（:527）：自动换源，对齐上游 ReadBookLoadDelegate.kt:400-442。
   * 上游全程无确认弹窗、换完照迁阅读进度，所以这里也不问、直接换（改判理由见 AutoChangeSource 头注释）。
   * 返回换源后的书（没换成功就是原书）。落库复用 applyChangeSource，它硬依赖
   * this.selectedBook，所以先临时指过去（批8 resolveShelfConflictMigrate 同样手法）。
   */
  private async runAutoChangeSource(book: Book): Promise<Book> {
    this.showUnavailableAction('正在自动换源');
    const previousSelected = this.selectedBook;
    this.selectedBook = book;
    let next: Book = book;
    try {
      const outcome = await AutoChangeSource.find(book.title, book.author ?? '');
      if (outcome.candidate !== null) {
        await this.applyChangeSource(outcome.candidate, defaultMigrationOptions(), true);
        next = this.selectedBook;
      } else {
        // 上游 onEmpty 抛「没有合适书源」，catch 里统一 toast「自动换源失败」。
        this.showUnavailableAction('自动换源失败：' + outcome.reason);
      }
    } catch (e) {
      this.showUnavailableAction('自动换源失败：' + (e instanceof Error ? e.message : String(e)));
    } finally {
      // applyChangeSource 成功时已经把 selectedBook 换成新书，保持它；失败则退回原书。
      if (this.selectedBook === book) { this.selectedBook = previousSelected; }
    }
    return next;
  }

  /**
   * 打开书籍。
   *
   * `sharedCoverKey` 由书架卡片算好传进来（上游 `BookshelfScreen.kt:1778` 同一形态），
   * 阅读页根节点拿它做共享元素入端。其它入口（首页卡片、搜索结果、文件管理、阅读记录）
   * 没有源卡片在场，传空串表示不参与转场。
   */
  private async openBook(book: Book, sharedCoverKey: string = ''): Promise<void> {
    this.checkReadRecordAlias(book);
    // 音频书走播放页，不读正文（上游 `ContextExtensions.kt:77/96`、`FragmentExtensions.kt:60`：
    // `book.isAudio -> MainActivity.createAudioPlayIntent(this, book.bookUrl)`）。
    // 判定必须放在 `warnNewerRemoteProgress` 与「此书暂时没有可用正文」之前——音频书的
    // contentPath 是资源地址，走阅读链会被当成本地文件读，先提示「没有可用正文」。
    if (isAudioBook(book)) {
      this.openAudioPlayPage(book);
      return;
    }
    const progressSynced = await this.warnNewerRemoteProgress(book);
    if (progressSynced !== undefined) { book = progressSynced; }
    // 在线书（P3-E）：contentPath 存的是详情页 URL，不是本地文件路径，按在线链加载。
    const isOnline = appContainer().book.isOnlineBook(book);
    if (!isOnline && book.contentPath === undefined) {
      this.showUnavailableAction(appContainer().book.isBodyMissing(book)
        ? '已恢复书目和阅读位置；备份不含正文，请重新选择原书文件后阅读'
        : '此书暂时没有可用正文');
      return;
    }
    let openedBook: Book = book;
    let content: string = '';
    this.replaceRules = appContainer().replaceRule.getAll();
    try {
      if (isOnline) {
        // 对应上游 ReadBookLoadDelegate.initBook：先按 origin 解析书源（提供器内部），
        // 拉目录进缓存，再读当前章正文（缓存优先 + 网络兜底）。
        const chapterContext = this.getUIContext().getHostContext();
        if (chapterContext !== undefined) {
          await appContainer().book.loadChapters(chapterContext, book);
        }
        // 批10（:527）：上游 ReadBookLoadDelegate.kt:210-213 在「书源取不到」时自动换源。
        // 换源成功后按新书重拉一次目录，后续流程（进度钳位/读正文）完全走同一条路径。
        let current: Book = book;
        if (this.shouldAutoChangeSource(current)) {
          const changed: Book = await this.runAutoChangeSource(current);
          if ((changed.contentPath ?? '') !== (current.contentPath ?? '')) {
            current = changed;
            const retryContext = this.getUIContext().getHostContext();
            if (retryContext !== undefined) {
              await appContainer().book.loadChapters(retryContext, current);
            }
          }
        }
        const titles = appContainer().book.cachedChapterTitles(current);
        const chapterIndex = Math.max(0, Math.min(current.chapterIndex ?? 0, Math.max(0, titles.length - 1)));
        const chapterTitle = titles[chapterIndex] ?? current.lastChapter;
        content = await appContainer().book.readChapter(current, chapterTitle, chapterIndex);
        if (titles.length > 0) {
          const refreshed: Book = appContainer().book.copyBook(current);
          refreshed.chapterIndex = chapterIndex;
          refreshed.lastChapter = chapterTitle;
          refreshed.chapterCount = titles.length.toString();
          openedBook = refreshed;
        }
      } else {
      const noTocRefresh = await appContainer().book.refreshNoTocBook(book, this.readerMaxLengthWithNoToc);
      openedBook = noTocRefresh.book;
      // 先把章节行读进缓存再取正文：readChapter 拿不到章节行时会退化成「整本重切一遍」，
      // 几 MB 的书要两秒以上，主线程会被 watchdog 判成 THREAD_BLOCK_6S。
      const chapterContext = this.getUIContext().getHostContext();
      if (chapterContext !== undefined) {
        await appContainer().book.loadChapters(chapterContext, openedBook);
      }
      content = await appContainer().book.readChapter(openedBook, openedBook.lastChapter,
        openedBook.chapterIndex, noTocRefresh.content.length > 0 ? noTocRefresh.content : undefined);
      if (noTocRefresh.changed) {
        const context = this.getUIContext().getHostContext();
        if (context === undefined) {
          this.showUnavailableAction('无法访问本地书架，未应用新的无目录分段设置');
          return;
        }
        const updatedBooks = this.books.map((item: Book) =>
          item.id === openedBook.id ? openedBook : item);
        try {
          await appContainer().book.saveImportedBooks(context,
            updatedBooks.filter((item: Book) => appContainer().book.isPersistableBook(item)));
          // 无目录分段会重排章节行，跟着一起覆盖。
          if (noTocRefresh.chapters.length > 0) {
            await appContainer().book.saveChapters(context, openedBook.contentPath ?? '',
              noTocRefresh.chapters);
          }
        } catch (error) {
          this.showUnavailableAction(error instanceof Error
            ? '无目录分段设置保存失败：' + error.message : '无目录分段设置保存失败');
          return;
        }
        this.books = updatedBooks;
      }
      }
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? '打开失败：' + error.message : '本地书籍文件无法读取');
      return;
    }
    // 打开书即清零 lastCheckCount，让「有更新」红点消失（上游 ReadBook.kt:1879）。
    if ((openedBook.lastCheckCount ?? 0) > 0) {
      const clearContext = this.getUIContext().getHostContext();
      if (clearContext !== undefined) {
        const cleared: Book = appContainer().book.copyBook(openedBook);
        cleared.lastCheckCount = 0;
        openedBook = cleared;
        try {
          await appContainer().book.saveImportedBooks(clearContext,
            this.books.map((item: Book) => item.id === cleared.id ? cleared : item)
              .filter((item: Book) => appContainer().book.isPersistableBook(item)));
          this.books = this.books.map((item: Book) => item.id === cleared.id ? cleared : item);
        } catch (_) {
          // 清零落库失败不妨碍阅读，红点下次刷新会重新计算。
        }
      }
    }
    this.readerReturnRoute = this.route;
    this.discardReaderAnchor();
    // 普通开书不强制回到章首：startAtChapterBeginning 的语义是「用户主动要求从本章开头重读」，
    // 只有书签跳转/选章那几处才置 false 以外的分支。这里曾经置 true，导致每次开书都停在第 1 页，
    // 完全忽略 book.androidCharacterPosition 里存的阅读位置。
    this.readerStartAtChapterBeginning = false;
    this.selectedBook = openedBook;
    this.readerReplaceEnabled = appContainer().replaceRule.isBookEnabled(openedBook);
    this.readerReplaceUsesDefault = appContainer().replaceRule.isBookUsingDefault(openedBook);
    this.selectedChapter = openedBook.lastChapter;
    this.readerContent = content;
    // 共享元素键随这次导航走（上游 MainNavGraph.kt:976 `sharedCoverKey = route.sharedCoverKey`）。
    this.readerSharedCoverKey = sharedCoverKey;
    this.route = AppRoute.READER;
  }  private openBookInfo(book: Book): void {
    this.bookInfoReturnRoute = this.route;
    this.selectedBook = book;
    this.route = AppRoute.BOOK_INFO;
  }

  /**
   * 打开有声书播放页（上游 `MainActivity.createAudioPlayIntent(this, book.bookUrl)`）。
   *
   * `inBookshelf` 决定「播完/退出时要不要回写阅读进度」：上游 `MainRouteAudioPlay.inBookshelf`
   * 默认 `true`（`MainNavKey.kt:178`），书架的 `onOpenBookshelfBook` 不传（`MainNavGraph.kt:547`）；
   * 书详情页走 `onOpenAudioPlay(bookUrl, inBookshelf)` 显式传（`MainNavGraph.kt:1453`）。
   * 本地取 `!book.notShelf`（上游 `BookType.notShelf` 位的本地对应物）作为默认，
   * 从书详情进来时按「是否已在书架」再判一次。
   */
  private openAudioPlayPage(book: Book, inBookshelf?: boolean): void {
    this.audioPlayBookUrl = appContainer().book.bookUrlOf(book);
    this.audioPlayInBookshelf = inBookshelf ?? !(book.notShelf ?? false);
    this.showAudioPlayPage = true;
  }

  /** 收起有声书播放页（上游 `AudioPlayEffect.Finish` → `finishAudioPlay()`）。 */
  private closeAudioPlayPage(): void {
    this.showAudioPlayPage = false;
    this.audioPlayBookUrl = '';
  }

  private async addBookshelfGroup(name: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { this.showUnavailableAction('无法访问书架分组存储'); return; }
    try {
      await appContainer().bookGroup.add(context, name);
      this.bookGroups = appContainer().bookGroup.getAll();
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '新增分组失败');
    }
  }

  private async renameBookshelfGroup(groupId: number, newName: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    const group = this.bookGroups.find((item: BookGroup) => item.groupId === groupId);
    if (context === undefined || group === undefined) { return; }
    const oldName = group.groupName;
    const nextName = newName.trim();
    if (nextName === oldName) { return; }
    const nextBooks = this.books.map((book: Book): Book => {
      const names = book.groupNames ?? [];
      if (!names.includes(oldName)) { return book; }
      const updatedNames = names.map((name: string) => name === oldName ? nextName : name);
      return appContainer().book.withShelfMetadata(book, updatedNames, updatedNames.join('、'), book.customTag);
    });
    try {
      await appContainer().book.saveImportedBooks(context, nextBooks.filter((book: Book) => appContainer().book.isPersistableBook(book)));
      await appContainer().bookGroup.rename(context, groupId, nextName);
      this.books = nextBooks;
      this.bookGroups = appContainer().bookGroup.getAll();
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '重命名分组失败');
    }
  }

  private async setBookshelfGroupVisible(groupId: number, visible: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    try {
      await appContainer().bookGroup.setVisible(context, groupId, visible);
      this.bookGroups = appContainer().bookGroup.getAll();
    } catch (_) {
      this.showUnavailableAction('分组显示状态保存失败');
    }
  }

  /** 启动时读私密设置（批6）。解锁态本来就不落盘，load 出来恒为锁定。 */
  private async restoreBookInfoSettings(context: Context): Promise<void> {
    this.bookInfoDeleteAlert = (await appContainer().bookInfoSettings.load(context)).deleteAlert;
  }

  private async restoreHighlightTagRules(context: Context): Promise<void> {
    this.highlightTagRules = await appContainer().highlightTagRule.load(context);
  }

  private async restorePrivateAccess(context: Context): Promise<void> {
    try {
      const settings = await appContainer().privateAccess.load(context);
      // 启动门只证明「进得来」：设了密码、开了启动验证、尚未验证过时盖住全屏。
      if (settings.enabled && settings.hasPassword && settings.verifyOnAppStart
        && !settings.unlocked && !appContainer().privateAccess.isAppStartVerified()) {
        this.showAppStartGate = true;
      }
    } finally {
      // 无论读取成功与否都放行正文渲染，绝不让首帧卡在 loading。
      this.privateReady = true;
    }
  }

  /** 启动门校验：验过密码后，按解锁有效期决定是否整会话放行，并标记启动门已过。 */
  private async submitAppStartPassword(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const ok = await appContainer().privateAccess.verifyPassword(context, this.appStartPassword);
    if (!ok) {
      this.appStartPasswordError = '密码错误';
      return;
    }
    // 每次验证档：启动门只证明进得来，具体内容仍逐项验证，不整会话解锁。
    if (appContainer().privateAccess.get().unlockScope !== PRIVATE_UNLOCK_EVERY_TIME) {
      appContainer().privateAccess.unlock();
    }
    appContainer().privateAccess.markAppStartVerified();
    this.showAppStartGate = false;
    this.appStartPassword = '';
    this.appStartPasswordError = '';
  }

  /** 启动验证全屏面板：不可取消（没有「取消」按钮），必须验过密码才进得去。 */
  @Builder
  private AppStartGatePanel() {
    Column() {
      Column() {
        Text('验证本地密码').fontSize(TITLE_LARGE).fontColor('#F1F2F6').alignSelf(ItemAlign.Start)
        Text('应用启动时验证，请输入本地密码后继续。')
          .fontSize(LABEL_MEDIUM).fontColor('#B6B8C2').alignSelf(ItemAlign.Start).margin({ top: 8 })
        TextInput({ text: this.appStartPassword, placeholder: '本地密码' })
          .type(InputType.Password).fontSize(TITLE_SMALL).height(44).margin({ top: 18 })
          .onChange((value: string) => { this.appStartPassword = value; })
        if (this.appStartPasswordError.length > 0) {
          Text(this.appStartPasswordError).fontSize(BODY_SMALL).fontColor('#FF6B6B')
            .alignSelf(ItemAlign.Start).margin({ top: 8 })
        }
        Row() {
          Blank()
          Text('解锁').fontSize(LABEL_LARGE).fontColor(this.themeColorAccent).padding(10)
            .onClick(async () => { await this.submitAppStartPassword(); })
        }.width('100%').margin({ top: 12 })
      }.width('86%').padding(20).backgroundColor('#1D1E26').borderRadius(18)
    }
    .width('100%').height('100%').justifyContent(FlexAlign.Center)
    .backgroundColor('#CC000000')
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
  }

  /** 单本私密标记（:294）：窄 UPDATE 只动 isPrivate 一列，写完重读整行。 */
  private async setBookPrivate(book: Book, isPrivate: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地书架');
      return;
    }
    const bookUrl = book.contentPath ?? book.androidOriginalPath ?? '';
    if (bookUrl.length === 0) { return; }
    // 没设过本地密码就标私密，这本书会立刻被锁住又没有解锁入口（上游的私密按钮
    // 同样只在 hasPassword 时出现）。这里挡在前面给提示，不留一个锁死的书。
    if (isPrivate && appContainer().privateAccess.get().hasPassword !== true) {
      this.showUnavailableAction('请先到「我的 → 设置 → 隐私设置」设置本地密码');
      return;
    }
    try {
      await appContainer().book.setBooksPrivate(context, [bookUrl], isPrivate);
      const updated = appContainer().book.copyBook(book);
      updated.isPrivate = isPrivate;
      this.books = this.books.map((item: Book) => item.id === book.id ? updated : item);
      if (this.selectedBook.id === book.id) { this.selectedBook = updated; }
      this.showUnavailableAction(isPrivate ? '已设为私密' : '已取消私密');
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '私密标记保存失败');
    }
  }

  /** 批量私密标记（:147）。 */
  private async setBooksPrivateByKeys(bookKeys: string[], isPrivate: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地书架');
      return;
    }
    if (bookKeys.length === 0) { return; }
    if (isPrivate && appContainer().privateAccess.get().hasPassword !== true) {
      this.showUnavailableAction('请先到「我的 → 设置 → 隐私设置」设置本地密码');
      return;
    }
    try {
      await appContainer().book.setBooksPrivate(context, bookKeys, isPrivate);
      const reloaded = await appContainer().book.loadImportedBooks(context);
      this.books = reloaded
        .filter((book: Book) => appContainer().book.isPersistableBook(book))
        // 批8（:1153）：未上架（notShelf 位）的书不进书架，重载后同样按位过滤。
        .filter((book: Book) => book.notShelf !== true);
      this.showUnavailableAction(isPrivate ? `已把 ${bookKeys.length} 本设为私密` : `已取消 ${bookKeys.length} 本的私密标记`);
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '私密标记保存失败');
    }
  }

  /** 全量应用标签匹配规则（:241）：规则表 load 一次，算出被改动的书落库并刷新书架。 */
  /**
   * G-6/G-7：详情页删除面板「查看该副本」——把详情页切到该副本。
   * 对齐上游 `BookInfoIntent.OpenShelfDuplicate`。
   */
  private openShelfDuplicate(bookKey: string): void {
    const target = this.books.find((item: Book) => {
      const key = item.contentPath ?? item.androidOriginalPath ?? item.id;
      return key === bookKey;
    });
    if (target === undefined) {
      this.showUnavailableAction('找不到该副本');
      return;
    }
    this.selectedBook = target;
  }

  /**
   * BOOKSHELF.md L279「同步到远端」—— 把远端书拉回本地并替换书架上的旧记录。
   *
   * 对齐上游 `ui/book/info/BookInfoViewModel.kt:790-811 syncFromRemote()`：
   * ```
   * val newBook = remoteBookRepository.syncBookFromRemote(book)
   * bookRepository.delete(book)
   * bookRepository.insert(newBook)
   * currentBook = newBook; inBookshelf = true; loadChapter(newBook); showMessage("同步完成")
   * ```
   * 与上游 `data/repository/RemoteBookRepository.kt:66-79 syncBookFromRemote`：
   * 取 `book.getRemoteUrl()` → WebDAV 下载 → `LocalBook.importFiles` 重新导入 →
   * 新书继承旧书的 `durChapterIndex` / `durChapterPos` / `order` / `group`。
   *
   * 上游的三条前置错误照抄文案：「不是远程书籍」「webDav没有配置」「远程文件不存在」。
   * 本地把「下载 + 导入」放在删除之前：上游也是先拿到 `newBook` 才 `delete(book)`，
   * 中途失败不会把用户的书弄丢。
   */
  private async syncBookFromRemote(book: Book): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('同步失败：无法获取应用上下文');
      return;
    }
    const remoteUrl = bookRemoteUrl(book);
    if (remoteUrl === undefined || remoteUrl.length === 0) {
      AppLog.put(`[Index] 同步到远端：不是远程书籍（origin=${book.origin ?? ''}）`);
      this.showUnavailableAction('不是远程书籍');
      return;
    }
    AppLog.put(`[Index] 同步到远端开始：${remoteUrl}`);
    const settings = await WebDavConfigStore.load(context);
    if (!isWebDavConfigured(settings)) {
      AppLog.put('[Index] 同步到远端：webDav 未配置');
      this.showUnavailableAction('webDav没有配置');
      return;
    }
    this.showUnavailableAction('正在从远端同步…');
    let localPath = '';
    try {
      localPath = await WebDavSync.downloadRemoteBook(context, remoteUrl);
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '远程文件不存在');
      return;
    }
    let created: CreatedLocalBook | undefined = undefined;
    try {
      created = await appContainer().book.importSingleUri(context, localPath, this.readerMaxLengthWithNoToc);
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? `同步失败：${error.message}` : '同步失败：文件无法解析');
      return;
    } finally {
      // 临时文件用完就删：正文已由导入器转存到 books/ 下，这份缓存副本没有留存价值。
      try {
        if (localPath.length > 0 && fileIo.accessSync(localPath)) {
          fileIo.unlinkSync(localPath);
        }
      } catch (error) {
        console.error(`[Index] 清理远端下载临时文件失败: ${error instanceof Error ? error.message : String(error)}`);
      }
    }
    if (created === undefined) {
      this.showUnavailableAction('导入失败');
      return;
    }
    // 继承旧记录的阅读进度、排序与分组（上游 RemoteBookRepository.kt:75-78 四行）。
    const newBook: Book = created.book;
    newBook.chapterIndex = book.chapterIndex;
    newBook.chapterProgress = book.chapterProgress;
    newBook.order = book.order;
    newBook.groupNames = book.groupNames;
    // 新书沿用旧书的远端地址：正文换了，远端标识不能丢，否则同步一次就再也认不回来。
    newBook.origin = book.origin;
    const oldBookUrl = appContainer().book.bookUrlOf(book);
    try {
      // 先落新书再删旧书：上游顺序相反，但本地 `deleteBook` 会连带删 chapters，
      // 而新书的正文路径与旧书不同，互不影响；反过来若删完再落库失败，用户的书就没了。
      await appContainer().book.saveImportedBooks(context, [newBook]);
      await appContainer().book.saveChapters(context, appContainer().book.bookUrlOf(newBook), created.chapters);
      if (oldBookUrl.length > 0 && oldBookUrl !== appContainer().book.bookUrlOf(newBook)) {
        await appContainer().book.deleteBook(context, book);
      }
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? `同步失败：${error.message}` : '同步失败');
      return;
    }
    this.books = await appContainer().book.loadImportedBooks(context);
    const refreshed = this.books.find((item: Book) =>
      appContainer().book.bookUrlOf(item) === appContainer().book.bookUrlOf(newBook));
    if (refreshed !== undefined) {
      this.selectedBook = appContainer().book.copyBook(refreshed);
    }
    AppLog.put(`[Index] 同步到远端完成：${appContainer().book.bookUrlOf(newBook)}`);
    this.showUnavailableAction('同步完成');
  }

  /**
   * 上传到 WebDAV 后把远端地址写回书目（对齐上游 `RemoteBookWebDav.kt:77-93`
   * 上传成功后 `book.origin = webDavTag + CustomUrl(putUrl)...; book.update()`）。
   */
  private async saveBookOrigin(remoteOrigin: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const current = this.selectedBook;
    const updated: Book = appContainer().book.copyBook(current);
    updated.origin = remoteOrigin;
    try {
      await appContainer().book.saveImportedBooks(context, [updated]);
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? `保存远端地址失败：${error.message}` : '保存远端地址失败');
      return;
    }
    this.books = this.books.map((book: Book) =>
      appContainer().book.bookUrlOf(book) === appContainer().book.bookUrlOf(updated) ? updated : book);
    this.selectedBook = appContainer().book.copyBook(updated);
  }

  private async applyTagGroupRules(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    try {
      const rules = await appContainer().tagGroupRule.load(context);
      const changed = await TagGroupRuleSync.apply(this.books, rules);
      if (changed.length > 0) {
        await appContainer().book.saveImportedBooks(context, changed);
        this.books = this.books.map((book: Book): Book => {
          const key = book.contentPath ?? book.androidOriginalPath ?? '';
          const hit = changed.find((item: Book) =>
            (item.contentPath ?? item.androidOriginalPath ?? '') === key);
          return hit !== undefined ? hit : book;
        });
      }
      this.showUnavailableAction('同步完成');
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '标签分组同步失败');
    }
  }

  /** 把若干本书挪到指定分组（批 5 的 :146）；走替换语义，空 groupName 表示移回未分组。 */
  private async setBooksGroupByKeys(bookKeys: string[], groupName: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地书架');
      return;
    }
    try {
      await appContainer().book.setBooksGroup(context, bookKeys, groupName);
      const reloaded = await appContainer().book.loadImportedBooks(context);
      this.books = reloaded
        .filter((book: Book) => appContainer().book.isPersistableBook(book))
        // 批8（:1153）：未上架（notShelf 位）的书不进书架，重载后同样按位过滤。
        .filter((book: Book) => book.notShelf !== true);
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '移动分组失败');
    }
  }

  /**
   * 把若干本书设成**多个**分组（H-5：上游 GroupSelectSheet 多选，掩码加减）。
   * 与 setBooksGroupByKeys 的差别只在分组名是数组：空数组 = 移回未分组。
   */
  private async setBooksGroupsByKeys(bookKeys: string[], groupNames: string[]): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地书架');
      return;
    }
    try {
      await appContainer().book.setBooksGroups(context, bookKeys, groupNames);
      const reloaded = await appContainer().book.loadImportedBooks(context);
      this.books = reloaded
        .filter((book: Book) => appContainer().book.isPersistableBook(book))
        .filter((book: Book) => book.notShelf !== true);
      // 详情页的分组多选面板走这条通道（BOOKSHELF.md L340）：落库后要把 `selectedBook`
      // 换成新对象，否则 `BookInfoPage.book` 仍带着旧 groupNames，重开面板勾选态会消失。
      // 对齐上游 `BookInfoViewModel.kt:437 SelectGroup` → `saveBook` 更新 `currentBook`。
      //
      // 比对必须用 bookUrl 而不是 `book.id`：传进来的 key 就是 bookUrl（完整路径），
      // 而 `id` 是去掉后缀的文件名派生值，两者永不相等。上游同样按 bookUrl 判
      // （`BookInfoViewModel.kt:358 getBook(bookUrl)`）。
      const selectedKey = appContainer().book.bookUrlOf(this.selectedBook);
      if (bookKeys.indexOf(selectedKey) >= 0) {
        const refreshed = this.books.find((book: Book) => appContainer().book.bookUrlOf(book) === selectedKey);
        if (refreshed !== undefined) {
          this.selectedBook = appContainer().book.copyBook(refreshed);
        }
      }
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '移动分组失败');
    }
  }

  /** 批量删书（批 5 的 :148 / :149）。deleteSource 只清应用内导入副本，原始文件不动。 */
  private async deleteBooksFromShelf(books: Book[], deleteSource: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地书架');
      return;
    }
    if (books.length === 0) { return; }
    try {
      await appContainer().book.deleteBooks(context, books, deleteSource);
      const removed: Set<string> = new Set<string>();
      books.forEach((book: Book) => { removed.add(book.contentPath ?? book.androidOriginalPath ?? ''); });
      this.books = this.books.filter((book: Book) =>
        !removed.has(book.contentPath ?? book.androidOriginalPath ?? ''));
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '批量删除失败');
    }
  }

  /**
   * 拖拽重排后落库（批 5 的 :138）。
   * 只有「手动」排序（bookSort === 3）会读 order 列，其它排序下拖完屏幕不会有变化，
   * 这是上游行为；order 仍然落库，切回手动排序才看得出顺序。
   */
  private async moveBooksInShelf(ordered: Book[]): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地书架');
      return;
    }
    try {
      const descending = this.bookshelfLayout.bookshelfSortOrder === 1;
      await appContainer().book.saveBookOrder(context, ordered, descending);
      const reloaded = await appContainer().book.loadImportedBooks(context);
      this.books = reloaded
        .filter((book: Book) => appContainer().book.isPersistableBook(book))
        // 批8（:1153）：未上架（notShelf 位）的书不进书架，重载后同样按位过滤。
        .filter((book: Book) => book.notShelf !== true);
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '保存排序失败');
    }
  }

  private async removeBookshelfGroup(groupId: number): Promise<void> {
    const context = this.getUIContext().getHostContext();
    const group = this.bookGroups.find((item: BookGroup) => item.groupId === groupId);
    if (context === undefined || group === undefined) { return; }
    const nextBooks = this.books.map((book: Book): Book => {
      const names = (book.groupNames ?? []).filter((name: string) => name !== group.groupName);
      return names.length === (book.groupNames ?? []).length ? book
        : appContainer().book.withShelfMetadata(book, names, names.join('、') || '本地未分组', book.customTag);
    });
    try {
      await appContainer().book.saveImportedBooks(context, nextBooks.filter((book: Book) => appContainer().book.isPersistableBook(book)));
      await appContainer().bookGroup.remove(context, groupId);
      // 删分组时把绑定该分组名的规则一并删掉（上游 BookGroupMutationRepository:85-91）。
      try {
        const rules = await appContainer().tagGroupRule.load(context);
        const kept = rules.filter((rule: TagGroupRule) => rule.groupName !== group.groupName);
        if (kept.length !== rules.length) { await appContainer().tagGroupRule.save(context, kept); }
      } catch (ruleError) {
        console.error(`[Index] 删除分组同步标签规则失败: ${ruleError}`);
      }
      this.books = nextBooks;
      this.bookGroups = appContainer().bookGroup.getAll();
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '删除分组失败');
    }
  }

  /** 保存封面文字设置。 */
  private async saveCoverSettings(settings: CoverSettings): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('封面设置保存失败');
      return;
    }
    try {
      await appContainer().coverSettings.save(context, settings);
      this.coverSettings = copyCoverSettings(settings);
    } catch (error) {
      console.error(`[Index] 保存封面设置失败: ${error}`);
      this.showUnavailableAction('封面设置保存失败，当前值未更改');
    }
  }

  /** 保存书架布局设置。 */
  private async saveBookshelfLayout(settings: BookshelfLayoutSettings): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('书架布局设置保存失败');
      return;
    }
    try {
      await appContainer().bookshelfLayout.save(context, settings);
      this.bookshelfLayout = copyBookshelfLayout(settings);
    } catch (_) {
      this.showUnavailableAction('书架布局设置保存失败，当前值未更改');
    }
  }

  /** 按完整草稿新建分组，供分组编辑面板提交。 */
  private async addBookshelfGroupDraft(draft: BookGroupDraft): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { this.showUnavailableAction('无法访问书架分组存储'); return; }
    try {
      await appContainer().bookGroup.addWithDraft(context, draft);
      this.bookGroups = appContainer().bookGroup.getAll();
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '新增分组失败');
    }
  }

  /** 保存分组编辑面板的属性；名称变更需要同步改写书籍上的分组名。 */
  private async updateBookshelfGroup(groupId: number, draft: BookGroupDraft): Promise<void> {
    const context = this.getUIContext().getHostContext();
    const group = this.bookGroups.find((item: BookGroup) => item.groupId === groupId);
    if (context === undefined || group === undefined) { return; }
    const oldName = group.groupName;
    const nextName = draft.groupName.trim();
    if (nextName !== oldName) {
      const nextBooks = this.books.map((book: Book): Book => {
        const names = book.groupNames ?? [];
        if (!names.includes(oldName)) { return book; }
        const updatedNames = names.map((name: string) => name === oldName ? nextName : name);
        return appContainer().book.withShelfMetadata(book, updatedNames, updatedNames.join('、'), book.customTag);
      });
      try {
        await appContainer().book.saveImportedBooks(context,
          nextBooks.filter((book: Book) => appContainer().book.isPersistableBook(book)));
        this.books = nextBooks;
      } catch (error) {
        this.showUnavailableAction(error instanceof Error ? error.message : '重命名分组失败');
        return;
      }
    }
    // 规则按分组名关联：分组改名时把绑定旧名的规则一并改成新名（4d 硬约束，
    // 上游 BookGroupMutationRepository.saveGroup / deleteGroup 同款联动）。
    if (nextName !== oldName) {
      try {
        const rules = await appContainer().tagGroupRule.load(context);
        let renamed = false;
        const nextRules = rules.map((rule: TagGroupRule): TagGroupRule => {
          if (rule.groupName !== oldName) { return rule; }
          renamed = true;
          return { id: rule.id, pattern: rule.pattern, groupName: nextName, order: rule.order };
        });
        if (renamed) { await appContainer().tagGroupRule.save(context, nextRules); }
      } catch (ruleError) {
        console.error(`[Index] 分组改名同步标签规则失败: ${ruleError}`);
      }
    }
    try {
      await appContainer().bookGroup.updateSettings(context, groupId, draft);
      this.bookGroups = appContainer().bookGroup.getAll();
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '保存分组设置失败');
    }
  }

  /** 选择分组封面，返回新的封面路径；用户取消或失败时返回空串。 */
  private async chooseBookshelfGroupCover(groupId: number): Promise<string> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return ''; }
    try {
      const group = await appContainer().bookGroup.chooseCover(context, groupId);
      this.bookGroups = appContainer().bookGroup.getAll();
      return group?.cover ?? '';
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '设置分组封面失败');
      return '';
    }
  }

  /** 选一张分组封面但先不落库（新建分组时的草稿态，对应上游 coverPath）。 */
  private async chooseBookshelfGroupCoverDraft(): Promise<string> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return ''; }
    try {
      return await appContainer().bookGroup.chooseCoverDraft(context);
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '选择分组封面失败');
      return '';
    }
  }

  /** 清除分组封面。 */
  private async clearBookshelfGroupCover(groupId: number): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    try {
      await appContainer().bookGroup.clearCover(context, groupId);
      this.bookGroups = appContainer().bookGroup.getAll();
    } catch (_) {
      this.showUnavailableAction('清除分组封面失败');
    }
  }

  /** 拖拽后重排分组顺序。 */
  private async moveBookshelfGroup(fromId: number, toId: number): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    try {
      await appContainer().bookGroup.move(context, fromId, toId);
      this.bookGroups = appContainer().bookGroup.getAll();
    } catch (_) {
      this.showUnavailableAction('分组排序保存失败');
    }
  }

  private async saveBookMetadata(title: string, author: string, category: string,
    description: string, remark: string, customTag: string, groupNames: string[],
    bookType: BookMediaType, fixedType: boolean, coverUrl: string = ''): Promise<boolean> {
    // 第九表 J-4：对齐上游 `BookInfoEditViewModel.kt:127-164 save()` —— 上游对在线书同样保存，
    // 里面 `val local = if (book.isLocal) BookType.local else 0` 就是专门为在线书留的分支。
    // 本地原先用 `!currentBook.isLocal` 把在线书挡在门外，导致编辑页对在线书完全无效
    // （上机实测：点保存后原地不动、无任何提示）。
    // 匹配键也不能用 `id`：在线书的 `id` 由 `BookRepository.bookIdFromUrl` 从 URL 末段派生，
    // 末段为空的 URL（例如 `http://www.yetianlian.info/yt98739/`）会得到空串，
    // 空串相等会把别的在线书误认成目标书。改用 `bookUrlOf`，与删书、排序、接回同口径。
    const currentBookUrl: string = appContainer().book.bookUrlOf(this.selectedBook);
    const currentBook = this.books.find((book: Book) =>
      appContainer().book.bookUrlOf(book) === currentBookUrl);
    if (currentBook === undefined) {
      this.showUnavailableAction('当前书籍不在本地书架，未保存书籍信息');
      return false;
    }
    const updatedBook: Book = appContainer().book.copyBook(currentBook);
    updatedBook.title = title;
    updatedBook.author = author;
    updatedBook.category = category;
    // 第九表 J-6：对齐上游 `BookInfoEditViewModel.kt:150`
    // `book.customCoverUrl = if (currentState.coverUrl == book.coverUrl) null else currentState.coverUrl`。
    // 界面值与书源自带的原值相同就清掉自定义封面（回落到 coverUri），
    // 不同才写 customCoverUri —— 这样「还原封面」永远有原值可回退。
    const originalCover: string = currentBook.coverUri ?? '';
    if (coverUrl !== originalCover) {
      updatedBook.customCoverUri = coverUrl.length > 0 ? coverUrl : undefined;
    } else {
      updatedBook.customCoverUri = undefined;
    }
    updatedBook.groupName = groupNames.length > 0 ? groupNames.join('、') : '本地未分组';
    updatedBook.groupNames = groupNames;
    updatedBook.bookType = bookType;
    updatedBook.fixedType = fixedType;
    // 上游 `BookInfoEditViewModel.kt:138-145` 的 `removeType(local, image, audio, text)`
    // + `addType(selected or local)` 由 `BookRepository.bookTypeMask` 在落库时统一合成：
    // 那里只清这四位、保留 webFile/archive 等其余位，再按 `bookType` 加选中位。
    // 这里不自己算 type —— 编辑页只给 text/audio/image 三档（上游 BookInfoEditType 同样只有三档），
    // 文件源的书（`text or webFile` = 136）在这里手算会把 webFile 位算丢或把 text 位算丢，
    // 交给掩码一处合成就没有两个口径。
    // 第九表 J-7：对齐上游 `:151`
    // `book.customIntro = if (currentState.intro == book.intro) null else currentState.intro`。
    // 简介不再直接覆盖 `description`（那是书源给的 intro），改动写进 customIntro，
    // 展示走 `displayIntroOf()`；书源更新时用户的改写不会被冲掉。
    const originalIntro: string = currentBook.description ?? '';
    if (description !== originalIntro) {
      updatedBook.customIntro = description.length > 0 ? description : undefined;
    } else {
      updatedBook.customIntro = undefined;
    }
    updatedBook.remark = remark;
    // 第九表 J-8：对齐上游 `:153` `book.customTag = currentState.kindList.joinToString(",").ifBlank { null }`，
    // 空标签存 null 而不是空串。
    updatedBook.customTag = customTag.length > 0 ? customTag : undefined;
    // 第九表 J-9：对齐上游 `:154` `applyTagGroupRulesForBook(book)` —— 保存后按标签规则补分组。
    // 本地规则同步只加不减，找不到分组的规则整条跳过（见 TagGroupRuleSync 注释）。
    let finalBook: Book = updatedBook;
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地书架，书籍信息未保存');
      return false;
    }
    try {
      const rules = await appContainer().tagGroupRule.load(context);
      if (rules.length > 0) {
        const changed = await TagGroupRuleSync.apply([updatedBook], rules);
        if (changed.length > 0) {
          finalBook = changed[0];
        }
      }
    } catch (_) {
      // 规则同步失败不影响保存本身：分组没补上可以下次同步再补。
    }
    // 第九表 J-12：对齐上游 `:157-163` —— 上游靠 `books` 表 (name, author) 唯一约束抛
    // `SQLiteConstraintException`，再单独提示「书籍信息保存失败，存在相同书名作者书籍」。
    // 本地 `books` 表对 (name, author) 只有普通索引（`RdbSchema.ets:323`，非 unique），
    // 写库不会抛约束错误，所以必须在保存前主动查一次同名同作者的另一本，
    // 否则这条提示永远不会出现。
    const finalBookUrl: string = appContainer().book.bookUrlOf(finalBook);
    const duplicated = this.books.find((book: Book) =>
      appContainer().book.bookUrlOf(book) !== finalBookUrl
        && book.title === finalBook.title && book.author === finalBook.author);
    if (duplicated !== undefined) {
      this.showUnavailableAction('书籍信息保存失败，存在相同书名作者书籍');
      return false;
    }
    // 第九表 J-10：对齐上游 `BookHelp.kt:135-157 updateCacheFolder(oldBook, newBook)` ——
    // 书名变了，在线书的章节缓存目录名也跟着变，把旧目录搬到新名字下。
    OnlineBookService.moveCacheFolder(context, currentBook, finalBook);
    const updatedBooks = this.books.map((book: Book) =>
      appContainer().book.bookUrlOf(book) === finalBookUrl ? finalBook : book);
    try {
      await appContainer().book.saveImportedBooks(context,
        updatedBooks.filter((book: Book) => appContainer().book.isPersistableBook(book)));
      this.books = updatedBooks;
      this.selectedBook = finalBook;
      return true;
    } catch (error) {
      // 第九表 J-12：对齐上游 `:161-163` 对 `SQLiteConstraintException` 单独给出
      // 「书籍信息保存失败，存在相同书名作者书籍」。本地 books 表对 (name, author) 只有普通索引，
      // 正常情况下不会抛约束错误，但仍按错误原文区分，保留上游这条分支的语义。
      const message = error instanceof Error ? error.message : '';
      if (/UNIQUE|constraint/i.test(message)) {
        this.showUnavailableAction('书籍信息保存失败，存在相同书名作者书籍');
      } else {
        this.showUnavailableAction('书籍信息保存失败，未更改原有信息');
      }
      return false;
    }
  }

  private async persistCoverUpdate(updatedBook: Book, oldCoverPath: string | undefined): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      appContainer().book.removeCustomCover(updatedBook.customCoverUri);
      this.showUnavailableAction('无法访问本地书架，封面未保存');
      return;
    }
    const updatedBooks = this.books.map((book: Book) => book.id === updatedBook.id ? updatedBook : book);
    try {
      await appContainer().book.saveImportedBooks(context,
        updatedBooks.filter((book: Book) => appContainer().book.isPersistableBook(book)));
      this.books = updatedBooks;
      this.selectedBook = updatedBook;
      if (oldCoverPath !== updatedBook.customCoverUri) {
        appContainer().book.removeCustomCover(oldCoverPath);
      }
    } catch (error) {
      if (oldCoverPath !== updatedBook.customCoverUri) {
        appContainer().book.removeCustomCover(updatedBook.customCoverUri);
      }
      this.showUnavailableAction(error instanceof Error ? error.message : '封面保存失败，原封面已保留');
    }
  }

  /**
   * H2-1：换封面面板选中的地址写回书籍并落库。
   * 上游 `BookInfoViewModel.updateCover(coverUrl)` 只写 `customCoverUrl`；本地对应字段是
   * `coverUri`（地址，可为 http 直链或 `use_default_cover` 哨兵），`customCoverUri` 是
   * 「用户本地选的图片路径」，这里一并清空。
   */
  private async applyBookCoverUrl(coverUrl: string): Promise<void> {
    const oldCoverPath = this.selectedBook.customCoverUri;
    const updatedBook = appContainer().book.applyCoverUrl(this.selectedBook, coverUrl);
    await this.persistCoverUpdate(updatedBook, oldCoverPath);
  }

  private async chooseBookCover(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地文件，未更换封面');
      return;
    }
    const oldCoverPath = this.selectedBook.customCoverUri;
    try {
      const updatedBook = await appContainer().book.chooseCustomCover(context, this.selectedBook);
      if (updatedBook !== undefined) {
        await this.persistCoverUpdate(updatedBook, oldCoverPath);
      }
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '选择封面失败');
    }
  }

  private async restoreBookCover(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地书架，未还原封面');
      return;
    }
    const oldCoverPath = this.selectedBook.customCoverUri;
    const updatedBook = appContainer().book.restoreEmbeddedCover(context, this.selectedBook);
    await this.persistCoverUpdate(updatedBook, oldCoverPath);
  }

  private async removeLocalBookFromShelf(book: Book, deleteSource: boolean = true): Promise<void> {
    if (book.contentPath === undefined && !appContainer().book.isBodyMissing(book)) {
      this.showUnavailableAction('这本书没有可清理的本地导入副本');
      return;
    }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地书架');
      return;
    }
    const remainingBooks = this.books.filter((item: Book) => item.id !== book.id);
    const booksToSave = remainingBooks.filter((item: Book) => appContainer().book.isPersistableBook(item));
    try {
      // 上游 BookInfoViewModel.kt:1490-1499 deleteBook：删书前先让书源跑一次 delBookShelf 回调。
      // 回调内部按「源地址为空 / 查不到源」短路，本地书与无源书自然跳过。
      BookSourceCallback.callBackBook(CALLBACK_EVENT_DEL_BOOK_SHELF, book.origin ?? '', book);
      // saveImportedBooks 只做 upsert，不会清掉缺席的书：照上游显式删章节行与 books 行。
      await appContainer().book.deleteBook(context, book);
      await appContainer().book.saveImportedBooks(context, booksToSave);
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '移出书架失败，原书籍仍保留');
      return;
    }
    this.books = remainingBooks;
    this.route = this.bookInfoReturnRoute;
    // deleteSource 未勾选时保留应用内副本（批 7 的 `:339`）；原始文件两种情况都不动。
    if (deleteSource && book.contentPath !== undefined) {
      try {
        appContainer().book.discardImportedCopy(book);
      } catch (_) {
        this.showUnavailableAction('已从书架移除，但应用内副本清理失败');
      }
    }
  }

  /**
   * 切换「允许更新」（:289）：写 canUpdate 一列后原位刷新 books 与 selectedBook，
   * 让详情页菜单的选中态与列表数据都跟上。只改这一个字段，不动阅读进度。
   */
  /**
   * 批7（:1156）：简介富文本的 baseUrl。在线书给书源地址，本地书给正文文件所在目录；
   * 两者都拿不到就返回空串 —— 空串只影响相对链接解析，不影响 HTML 显示。
   */
  private bookInfoIntroBaseUrl(): string {
    const book: Book | undefined = this.selectedBook;
    if (book === undefined) {
      return '';
    }
    if (appContainer().book.isOnlineBook(book)) {
      const origin: string = book.origin ?? '';
      const source = appContainer().bookSource.getAll().find((item: BookSource) => item.bookSourceUrl === origin);
      return source === undefined ? '' : origin;
    }
    const path: string = book.contentPath ?? '';
    const slash: number = path.lastIndexOf('/');
    return slash > 0 ? `file://${path.substring(0, slash)}/` : '';
  }

  /** 批7（:1164）：简介里 onclick 脚本要的书源 URL；本地书（origin=loc_book）返回空串。 */
  private bookInfoIntroSourceUrl(): string {
    const book: Book | undefined = this.selectedBook;
    if (book === undefined || !appContainer().book.isOnlineBook(book)) {
      return '';
    }
    const origin: string = book.origin ?? '';
    return origin.startsWith('http') ? origin : '';
  }

  /**
   * 批10（:553/:569/:570）：详情页与阅读页要的书源显示名。
   *
   * 先按 `origin`（= 书源 `bookSourceUrl`）回仓库取当前源名 —— 源被改名后显示也跟着变；
   * 取不到（源已删、老数据没记）再退 `Book.originName`。本地书一律空串，页面据此判「有没有源」。
   */
  private bookInfoSourceName(): string {
    const book: Book | undefined = this.selectedBook;
    if (book === undefined || !appContainer().book.isOnlineBook(book)) {
      return '';
    }
    const origin: string = book.origin ?? '';
    if (origin.length === 0) {
      return book.originName ?? '';
    }
    const source = appContainer().bookSource.getAll().find((item: BookSource) => item.bookSourceUrl === origin);
    if (source !== undefined && source.bookSourceName.length > 0) {
      return source.bookSourceName;
    }
    return book.originName ?? '';
  }

  /** 批10（:569）阅读页标题胶囊的书源名：与详情页同口径，本地书空串。 */
  private readerBookSourceName(): string {
    return this.bookInfoSourceName();
  }

  /**
   * 阅读页当前的书籍书源对象；没有源（本地书、源已删）返回 undefined。
   * 批1 结构对齐后 `BookSource` 就是上游 33 列，`BookSourceRepository.getAll()`
   * 返回的已经是完整实体，不需要再解一次 JSON。
   */
  private readerBookSource(): BookSource | undefined {
    const book: Book | undefined = this.selectedBook;
    if (book === undefined || !appContainer().book.isOnlineBook(book)) {
      return undefined;
    }
    const origin: string = book.origin ?? '';
    if (origin.length === 0) {
      return undefined;
    }
    return appContainer().bookSource.getAll().find((item: BookSource) => item.bookSourceUrl === origin);
  }

  /** 上游 `state.bookSource?.loginUrl.isNullOrBlank()` 取反：书源配了登录地址才算有。 */
  private readerBookSourceLoginUrl(): string {
    const source: BookSource | undefined = this.readerBookSource();
    return source === undefined ? '' : (source.loginUrl ?? '');
  }

  /** 上游 `state.bookSource?.customButton == true`。 */
  private readerBookSourceCustomButton(): boolean {
    const source: BookSource | undefined = this.readerBookSource();
    return source === undefined ? false : source.customButton;
  }

  /**
   * 当前章是否可购买，逐项对齐上游 `ReaderChapterInput.isPayable`
   * （`ReaderChapterInput.kt:36-44`）：非本地书 + 书源配了 `ruleContent.payAction` +
   * 本章 `isVip` + 本章未 `isPay`。
   */
  private readerChapterPayable(): boolean {
    const book: Book | undefined = this.selectedBook;
    if (book === undefined || book.isLocal) {
      return false;
    }
    const source: BookSource | undefined = this.readerBookSource();
    if (source === undefined) {
      return false;
    }
    // payAction 在 ruleContent 列里（批1 结构对齐后是上游同款 JSON 文本列），
    // 与书源编辑页的 `ruleContent.payAction`（`BookSourceEditPage.ets:109`）同一条路径。
    let payAction: string = '';
    try {
      const contentText: string = source.ruleContent ?? '';
      if (contentText.length > 0) {
        const content: Object = JSON.parse(contentText);
        if (content !== null && typeof content === 'object') {
          const value: Object | undefined = (content as Record<string, Object>)['payAction'];
          payAction = typeof value === 'string' ? value : '';
        }
      }
    } catch (_) {
      return false;
    }
    if (payAction.length === 0) {
      return false;
    }
    const chapters: BookChapter[] = appContainer().book.cachedChapters(book);
    const chapterIndex: number = this.readerChapterIndex();
    const chapter: BookChapter | undefined = chapters[chapterIndex];
    if (chapter === undefined) {
      return false;
    }
    return chapter.isVip === true && chapter.isPay !== true;
  }

  /** 阅读页当前章序号：与 `requestAddReaderBookmark` 同一套取值（先看 chapterIndex，再按标题找）。 */
  private readerChapterIndex(): number {
    const book: Book = this.selectedBook;
    const chapterTitles: string[] = appContainer().book.cachedChapterTitles(book);
    const byTitle: number = chapterTitles.indexOf(this.selectedChapter);
    if (book.chapterIndex !== undefined && book.chapterIndex !== null) {
      return Math.max(0, book.chapterIndex);
    }
    return Math.max(0, byTitle);
  }

  /**
   * 书源下拉「登录」：上游 `ReadBookEffect.ShowLogin` → 书源登录弹层。
   * 复用书架/详情页同一个 `openSourceLogin`，入口一致。
   */
  private openReaderSourceLogin(): void {
    const source: BookSource | undefined = this.readerBookSource();
    if (source === undefined) {
      this.showUnavailableAction('这本书的书源已删除，无法登录');
      return;
    }
    this.openSourceLogin(source.bookSourceUrl);
  }

  /**
   * 书源下拉「章节付费」：上游 `ReadBookIntent.PayAction` → `showPayDialog()` →
   * `ReadBookDialog.ConfirmChapterPay(chapterTitle)` 确认弹窗。
   * 本地弹确认框，确认后走 `confirmReaderChapterPay`。
   */
  private requestReaderChapterPay(): void {
    const book: Book | undefined = this.selectedBook;
    if (book === undefined || book.isLocal) {
      return;
    }
    if (!this.readerChapterPayable()) {
      this.showUnavailableAction('当前章节不需要购买');
      return;
    }
    this.openChapterPayDialog();
  }

  /**
   * 章节购买确认框，逐项对齐上游 `ReadBookScreen.kt:236-248`：
   * 标题 `R.string.chapter_pay`（购买）、正文为章节标题、确认 `R.string.ok`、取消 `R.string.cancel`。
   */
  private openChapterPayDialog(): void {
    if (this.chapterPayDialogId >= 0) { return; }
    this.chapterPayDialogBuilder = (): void => { this.ChapterPayDialog(); };
    this.getUIContext().getPromptAction().openCustomDialog({
      builder: this.chapterPayDialogBuilder,
      autoCancel: true,
      alignment: DialogAlignment.Center,
      onWillDismiss: () => {
        this.chapterPayDialogId = -1;
        this.chapterPayConfirmVisible = false;
      }
    }).then((id: number) => {
      this.chapterPayDialogId = id;
      this.chapterPayConfirmVisible = true;
    }).catch((error: Error) => {
      console.error(`[Index] 打开章节购买确认框失败: ${error}`);
    });
  }

  private closeChapterPayDialog(): void {
    if (this.chapterPayDialogId >= 0) {
      this.getUIContext().getPromptAction().closeCustomDialog(this.chapterPayDialogId);
      this.chapterPayDialogId = -1;
    }
    this.chapterPayConfirmVisible = false;
  }

  @Builder
  private ChapterPayDialog() {
    // 上游 `ReadBookScreen.kt:236-248`：title = chapter_pay（购买）、text = 章节标题、
    // confirm = ok（确认）、dismiss = cancel（取消）。正文直接走 `text`，不另塞自定义内容区。
    AppAlertDialog({
      title: '购买',
      text: this.selectedChapter,
      confirmText: '确认',
      dismissText: '取消',
      onConfirm: () => {
        this.closeChapterPayDialog();
        void this.confirmReaderChapterPay();
      },
      onDismiss: () => { this.closeChapterPayDialog(); }
    })
  }

  /**
   * 确认购买：上游 `ReadBookViewModel.kt:2609-2648 confirmPayAction()`。
   * 取 `ruleContent.payAction` 求值 —— 结果是绝对 URL 就开内置 WebView 去支付，
   * 结果为 true 表示书源侧已完成，删掉本章缓存让下次重取正文。
   * payAction 走的是书源 JS 规则，本地交给 `BookSourceRuntime` 求值。
   */
  private async confirmReaderChapterPay(): Promise<void> {
    this.chapterPayConfirmVisible = false;
    const book: Book | undefined = this.selectedBook;
    if (book === undefined || book.isLocal) {
      return;
    }
    const chapterIndex: number = this.readerChapterIndex();
    const chapters: BookChapter[] = appContainer().book.cachedChapters(book);
    const chapter: BookChapter | undefined = chapters[chapterIndex];
    if (chapter === undefined) {
      this.showUnavailableAction('没有找到当前章节');
      return;
    }
    try {
      const result: string = await BookSourceRuntime.runPayAction(book, chapter);
      if (result.length === 0) {
        this.showUnavailableAction('书源没有配置购买操作');
        return;
      }
      if (result.startsWith('http://') || result.startsWith('https://')) {
        this.openSourceWeb(result);
        return;
      }
      if (result === 'true') {
        // 上游 `BookHelp.kt:949-955 delContent(book, chapter)`：删掉本章正文缓存，
        // 下次打开重新拉一次。本地在线书正文缓存在 `online_book_cache`，
        // 对应 `BookRepository.deleteOnlineChapterCache`（`BookRepository.ets:284`）。
        appContainer().book.deleteOnlineChapterCache(book, chapter);
        await this.refreshReaderToc();
        return;
      }
      this.showUnavailableAction('购买操作没有返回可识别结果：' + result);
    } catch (error) {
      this.showUnavailableAction('购买操作失败：' + (error instanceof Error ? error.message : String(error)));
    }
  }

  /** 书源下拉「编辑源」：上游 `ReadBookIntent.OpenSourceEdit`。 */
  private openReaderSourceEdit(): void {
    const source: BookSource | undefined = this.readerBookSource();
    if (source === undefined) {
      this.showUnavailableAction('这本书的书源已删除，无法编辑');
      return;
    }
    this.openBookSourceEdit(source.bookSourceUrl);
  }

  /**
   * 书源下拉「禁用源」：上游 `ReadBookIntent.DisableSource` → `ReadBookViewModel.kt:2496-2503`
   * 把 `BookSource.enabled` 置 false 并写回。上游不弹确认、不刷新书架，这里照办。
   */
  private async disableReaderBookSource(): Promise<void> {
    const source: BookSource | undefined = this.readerBookSource();
    if (source === undefined) {
      this.showUnavailableAction('这本书的书源已删除，无需禁用');
      return;
    }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问应用上下文');
      return;
    }
    try {
      const all: BookSource[] = appContainer().bookSource.getAll();
      const next: BookSource[] = all.map((item: BookSource): BookSource => {
        if (item.bookSourceUrl !== source.bookSourceUrl) {
          return item;
        }
        // 上游 `BookSourceRepository.kt:124-129 disableSource` 只改 `enabled` 一个字段，
        // 这里同样只改这一列，其余 32 列原样带过去（批1 结构对齐后不再有 sourceJson 折叠列，
        // ArkTS 禁对象展开，必须逐字段写全，漏一个会被写成列默认值）。
        const disabled: BookSource = {
          bookSourceUrl: item.bookSourceUrl,
          bookSourceName: item.bookSourceName,
          bookSourceGroup: item.bookSourceGroup,
          bookSourceType: item.bookSourceType,
          bookUrlPattern: item.bookUrlPattern,
          customOrder: item.customOrder,
          enabled: false,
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
        return disabled;
      });
      await appContainer().bookSource.save(context, next);
      this.showUnavailableAction('已禁用书源：' + source.bookSourceName);
    } catch (error) {
      this.showUnavailableAction('禁用书源失败：' + (error instanceof Error ? error.message : String(error)));
    }
  }

  /**
   * 书源自定义按钮：上游 `ReadBookIntent.SourceCustomButton(longClick)` →
   * `ReadBookViewModel.kt:2559-2576 runSourceCustomButton` →
   * `ReadBookEffect.RunSourceCustomButton` → `ReadBookRouteScreen.kt:391-400` →
   * `SourceCallBack.callBackBtn(activity, event, source, book, chapter, BookType.text)`。
   *
   * 书源脚本在 WebView 里碰不到宿主，所以宿主动作（`java.showBrowser` / `java.open` /
   * `java.copyText` / `java.toast`）由引擎收集成意图回传，这里逐项落到界面：
   * - `clipboard` → 写系统剪贴板（上游 `SourceLoginJsExtensions.copyText`）
   * - `openName === 'login'` → 书源登录弹层（上游 `RssJsExtensions.open` 的 "login" 分支）
   * - `requestedUrl` / `requestedHtml` → 内置网页（上游 `SourceLoginJsExtensions.showBrowser`
   *   → `BottomWebViewDialog`）
   * - `toastMessage` → 提示（上游 `java.toast`）
   *
   * 上游脚本返回真值时不做默认动作，自定义按钮本身没有默认动作，所以返回值不额外消费。
   */
  private async runReaderSourceCustomButton(longClick: boolean): Promise<void> {
    const book: Book | undefined = this.selectedBook;
    if (book === undefined || book.isLocal) {
      return;
    }
    const sourceUrl: string = book.origin ?? '';
    if (sourceUrl.length === 0) {
      return;
    }
    const chapters: BookChapter[] = appContainer().book.cachedChapters(book);
    const chapter: BookChapter | undefined = chapters[this.readerChapterIndex()];
    const event: string = longClick
      ? CALLBACK_EVENT_LONG_CLICK_CUSTOM_BUTTON : CALLBACK_EVENT_CLICK_CUSTOM_BUTTON;
    try {
      const outcome: BookSourceButtonOutcome =
        await BookSourceCallback.callBackBtn(event, sourceUrl, book, chapter);
      if (outcome.clipboard.length > 0) {
        const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, outcome.clipboard);
        await pasteboard.getSystemPasteboard().setData(data);
      }
      if (outcome.openName === 'login') {
        this.openSourceLogin(outcome.openOrigin.length > 0 ? outcome.openOrigin : sourceUrl);
      }
      if (outcome.requestedUrl.length > 0 || outcome.requestedHtml.length > 0) {
        this.openSourceWebHtml(outcome.requestedUrl, outcome.requestedHtml);
      }
      if (outcome.toastMessage.length > 0) {
        this.showUnavailableAction(outcome.toastMessage);
      }
      if (!outcome.ok && outcome.error.length > 0) {
        this.showUnavailableAction('书源自定义按钮执行出错：' + outcome.error);
      }
    } catch (error) {
      this.showUnavailableAction('书源自定义按钮失败：' + (error instanceof Error ? error.message : String(error)));
    }
  }

  /**
   * 打开内置网页，支持「只有 HTML 没有 URL」的情形（上游 `BottomWebViewDialog` 用
   * `loadDataWithBaseURL` 加载 `java.showBrowser` 给的 html，baseUrl 用同一 url）。
   */
  private openSourceWebHtml(url: string, html: string): void {
    this.sourceWebUrl = url;
    this.sourceWebHtml = html;
  }

  /**
   * 跳转确认对话框的「取消」：上游 `OpenUrlConfirmDialog.btnNegative` 只 dismiss，
   * 脚本拿到 false 继续走它自己的分支。
   */
  private cancelSourceOpenUrl(): void {
    const request = this.pendingSourceOpenUrl;
    this.pendingSourceOpenUrl = null;
    if (request !== null) {
      request.resolve(false);
    }
  }

  /**
   * 跳转确认对话框的「确认」，对齐上游 `JsExtensions.openUrl`：
   * - `legado://` / `yuedu://` 走在线导入（上游 `OnLineImportActivity`）
   * - 其余 scheme 交系统「打开链接」（上游 `Intent(ACTION_VIEW)` + `resolveActivity` 检查）
   */
  private async confirmSourceOpenUrl(): Promise<void> {
    const request = this.pendingSourceOpenUrl;
    this.pendingSourceOpenUrl = null;
    if (request === null) {
      return;
    }
    const url = request.url;
    let opened = false;
    if (url.startsWith('legado://') || url.startsWith('yuedu://')) {
      opened = await this.handleOnlineImportUrl(url);
    } else {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext | undefined;
      if (context !== undefined) {
        opened = await WantLauncher.openUrl(context, url);
      }
      // 上游 `OpenUrlConfirmDialog.kt:96`：没有接收方时 toast「无法打开」。
      if (!opened) {
        this.showUnavailableAction('无法打开');
      }
    }
    request.resolve(opened);
  }

  /**
   * `legado://import/{path}?src={url}` 的分派，对齐上游 `OnLineImportActivity.kt:53-98`。
   *
   * 本地只有书源与「加入书架」两条链路是完整的；其余类型（RSS 源、替换规则、TXT 目录规则、
   * HTTP TTS、词典规则、主题、阅读配置）在本地各有独立导入页，从脚本里跨页拉起会绕过它们
   * 自己的预览/保留项流程，所以这里明确告知而不是静默丢弃。
   */
  private async handleOnlineImportUrl(rawUrl: string): Promise<boolean> {
    const queryIndex = rawUrl.indexOf('?');
    const pathPart = queryIndex >= 0 ? rawUrl.substring(0, queryIndex) : rawUrl;
    const query = queryIndex >= 0 ? rawUrl.substring(queryIndex + 1) : '';
    let src = '';
    for (const pair of query.split('&')) {
      const eq = pair.indexOf('=');
      if (eq > 0 && pair.substring(0, eq) === 'src') {
        src = decodeURIComponent(pair.substring(eq + 1));
      }
    }
    if (src.length === 0) {
      this.showUnavailableAction('导入地址为空');
      return false;
    }
    // 上游把 `legado://import/...` 的 host 与 path 都当类型名用（`:84-96`），这里合并判一次。
    const lower = pathPart.toLowerCase();
    const isBookSource = lower.endsWith('/booksource') || lower.endsWith('//booksource');
    const isAddToShelf = lower.endsWith('/addtobookshelf');
    if (isBookSource) {
      return await this.importBookSourceFromUrl(src);
    }
    if (isAddToShelf) {
      return await this.addBookFromUrl(src);
    }
    this.showUnavailableAction('该类型的在线导入尚未迁移：' + pathPart);
    return false;
  }

  /** 上游 `OnLineImportActivity.openComposeBookSourceImport`：拉文本 → 解析 → 落库。 */
  private async importBookSourceFromUrl(url: string): Promise<boolean> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问应用上下文');
      return false;
    }
    try {
      const resp = await SourceHttp.getClient().execute({
        url: url, method: 'GET', headers: {}, useCookieJar: false
      });
      if (!resp.success || resp.statusCode < 200 || resp.statusCode >= 300) {
        this.showUnavailableAction(`书源导入失败：HTTP ${resp.statusCode} ${resp.error ?? ''}`);
        return false;
      }
      const parsed = BookSourceImporter.parse(resp.body);
      if (parsed.rules.length === 0) {
        this.showUnavailableAction(`未解析到有效书源（跳过 ${parsed.skipped} 条）`);
        return false;
      }
      const outcome = await appContainer().bookSource.importRules(context, parsed.rules);
      this.showUnavailableAction(
        `导入完成：新增 ${outcome.added}、更新 ${outcome.updated}、跳过 ${outcome.skipped + parsed.skipped}`);
      return true;
    } catch (error) {
      this.showUnavailableAction('书源导入失败：' + (error instanceof Error ? error.message : String(error)));
      return false;
    }
  }

  /**
   * 上游 `AddToBookshelfDialog`：按网址建书。
   * 本地 `AddBookUseCase.execute` 已按上游 `AddBookUseCase` 三步写好（baseUrl 匹配 →
   * bookUrlPattern 兜底 → 取详情落库），这里直接复用。
   */
  private async addBookFromUrl(url: string): Promise<boolean> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问应用上下文');
      return false;
    }
    try {
      const result = await AddBookUseCase.execute(context, url);
      if (result.addedBooks.length > 0) {
        this.books = this.books.concat(result.addedBooks);
      }
      if (result.failures.length > 0) {
        this.showUnavailableAction('加入书架失败：' + result.failures.join('；'));
        return false;
      }
      this.showUnavailableAction(`已加入书架 ${result.successCount} 本`);
      return true;
    } catch (error) {
      this.showUnavailableAction('加入书架失败：' + (error instanceof Error ? error.message : String(error)));
      return false;
    }
  }

  /** 验证码对话框的「取消」：上游 `onDestroy` 回填空串，脚本按「验证结果为空」失败。 */
  private cancelSourceVerification(): void {
    const request = this.pendingSourceVerification;
    this.pendingSourceVerification = null;
    if (request !== null) {
      request.resolve('');
    }
  }

  /** 验证码对话框的「确认」：上游 `menu_ok` → `SourceVerificationHelp.setResult(...)`。 */
  private confirmSourceVerification(code: string): void {
    const request = this.pendingSourceVerification;
    this.pendingSourceVerification = null;
    if (request !== null) {
      request.resolve(code);
    }
  }

  /**
   * 对话框菜单里的「禁用源」（上游 `SourceHelp.enableSource(key, type, false)`）。
   * 与 `disableReaderBookSource` 的区别：这里按 URL 定位，不依赖当前阅读的书。
   */
  private async disableSourceByUrl(sourceUrl: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问应用上下文');
      return;
    }
    const all: BookSource[] = appContainer().bookSource.getAll();
    const target = all.find((item: BookSource): boolean => item.bookSourceUrl === sourceUrl);
    if (target === undefined) {
      this.showUnavailableAction('该书源已不存在');
      return;
    }
    try {
      const next: BookSource[] = all.map((item: BookSource): BookSource => {
        if (item.bookSourceUrl !== sourceUrl) {
          return item;
        }
        const disabled: BookSource = {
          bookSourceUrl: item.bookSourceUrl,
          bookSourceName: item.bookSourceName,
          bookSourceGroup: item.bookSourceGroup,
          bookSourceType: item.bookSourceType,
          bookUrlPattern: item.bookUrlPattern,
          customOrder: item.customOrder,
          enabled: false,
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
        return disabled;
      });
      await appContainer().bookSource.save(context, next);
      this.showUnavailableAction('已禁用书源：' + target.bookSourceName);
    } catch (error) {
      this.showUnavailableAction('禁用书源失败：' + (error instanceof Error ? error.message : String(error)));
    }
  }

  /**
   * 对话框菜单里的「删除源」（上游 `SourceHelp.deleteSource` → `deleteBookSource`）。
   * 上游会同时清该书源的变量缓存（`AppCacheManager.clearSourceVariables`），本地没有等价缓存，
   * 只删书源行。
   */
  private async deleteSourceByUrl(sourceUrl: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问应用上下文');
      return;
    }
    const all: BookSource[] = appContainer().bookSource.getAll();
    const target = all.find((item: BookSource): boolean => item.bookSourceUrl === sourceUrl);
    if (target === undefined) {
      this.showUnavailableAction('该书源已不存在');
      return;
    }
    try {
      const next: BookSource[] = all.filter((item: BookSource): boolean => item.bookSourceUrl !== sourceUrl);
      await appContainer().bookSource.save(context, next);
      this.showUnavailableAction('已删除书源：' + target.bookSourceName);
    } catch (error) {
      this.showUnavailableAction('删除书源失败：' + (error instanceof Error ? error.message : String(error)));
    }
  }

  /**
   * 刷新整本目录（上游 ReadBookViewModel.kt:1757-1760 loadChapterList → ReadBookLoadDelegate.kt:250-298）。
   *
   * 与「刷新本章」（重抓当前章正文）不同：这里走 RefreshTocUseCase —— 它已按上游十步写好
   * （取目录 → 回写计数 → 同步库行 → 删旧章 → 写新章），书架的手动刷新用的也是它。
   * 成功后只就地改内存书行的计数，不替换 selectedBook 引用（它是 ReaderPage 的 @Prop，
   * 换引用会重跑阅读器初始化）。
   */
  private async refreshReaderToc(): Promise<void> {
    const book: Book | undefined = this.selectedBook;
    if (book === undefined) {
      return;
    }
    if (!appContainer().book.isOnlineBook(book)) {
      this.showUnavailableAction('刷新目录只对在线书籍有效');
      return;
    }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      const outcome: TocRefreshOutcome = await RefreshTocUseCase.execute(
        context, appContainer().book.bookUrlOf(book));
      const chapters = outcome.chapters;
      book.chapterCount = String(chapters.length);
      book.lastCheckTime = Date.now();
      if (chapters.length > 0) {
        book.latestChapterTitle = chapters[chapters.length - 1].title;
      }
      this.showUnavailableAction('目录已刷新：共 ' + chapters.length + ' 章');
    } catch (error) {
      const message = error instanceof Error ? error.message : `${error}`;
      this.showUnavailableAction('刷新目录失败：' + message);
    }
  }

  /**
   * 「刷新后续」：清掉当前章之后的正文缓存，再刷新目录（上游 MenuRefreshAfter）。
   * 用途是「后面几十章作者改过，重下」。当前章本身不动，阅读位置也不动。
   */
  private async refreshReaderAfterChapter(): Promise<void> {
    const book: Book | undefined = this.selectedBook;
    if (book === undefined) {
      return;
    }
    if (!appContainer().book.isOnlineBook(book)) {
      this.showUnavailableAction('刷新后续只对在线书籍有效');
      return;
    }
    const chapters: BookChapter[] = appContainer().book.cachedChapters(book);
    const index: number = Math.max(0, book.chapterIndex ?? 0);
    let cleared = 0;
    for (let i = index + 1; i < chapters.length; i++) {
      appContainer().book.deleteOnlineChapterCache(book, chapters[i]);
      cleared++;
    }
    AppLog.put('[Reader] 刷新后续：清除 ' + cleared + ' 章缓存');
    await this.refreshReaderToc();
  }

  /**
   * 批10（:570）二级菜单「刷新本章」：删掉本章缓存后重抓一次正文。
   *
   * 上游 `MenuRefreshDur` 走 `BookHelp.delChapterCache` + 重新加载本章（`ReadBookViewModel`
   * 的 refresh 分支）。本地只支持在线书：先删该章 `.nb` 缓存，再走 `loadChapters` 重拉目录
   * 定位到同一章，最后 `readChapter` 取新正文。
   */
  private async refreshReaderCurrentChapter(): Promise<void> {
    const book: Book | undefined = this.selectedBook;
    if (book === undefined) {
      return;
    }
    if (!appContainer().book.isOnlineBook(book)) {
      this.showUnavailableAction('刷新本章只对在线书籍有效');
      return;
    }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const chapters: BookChapter[] = appContainer().book.cachedChapters(book);
    const index: number = Math.max(0, book.chapterIndex ?? 0);
    const chapter: BookChapter | undefined = chapters[index];
    if (chapter !== undefined) {
      appContainer().book.deleteOnlineChapterCache(book, chapter);
    }
    try {
      await appContainer().book.loadChapters(context, book);
      if (appContainer().book.lastTocError.length > 0) {
        this.showUnavailableAction(`刷新本章失败：${appContainer().book.lastTocError}`);
        return;
      }
      const titles: string[] = appContainer().book.cachedChapterTitles(book);
      const title: string | undefined = titles[index];
      if (title === undefined) {
        this.showUnavailableAction('刷新本章失败：目录里找不到当前章');
        return;
      }
      this.readerContent = await appContainer().book.readChapter(book, title, index);
      this.showUnavailableAction('已刷新本章');
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      this.showUnavailableAction(`刷新本章失败：${message}`);
    }
  }

  /**
   * 批9（:1004）：切换「拆分超长章节」并重算目录。
   *
   * 照上游 `BookInfoViewModel.kt:693-702 toggleSplitLongChapter()`：
   * ① 翻 `readConfig.splitLongChapter` 落盘；② 重跑一次目录重算（本地用现成的
   * `refreshBookInfo`，它第一行就挡住非本地 TXT，与上游 `book.type and BookType.text > 0` 同口径）；
   * ③ 关掉时按上游 `need_more_time_load_content` 提示一句「需要更长时间加载正文」。
   *
   * 顺序不能换：先落盘再重算，因为 `refreshToc` 是拿库里的 book 去切章的，
   * 先重算会把旧开关下的目录再写一遍。
   */
  private async toggleSplitLongChapter(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地书架，未切换长章拆分');
      return;
    }
    const current = this.selectedBook;
    if (!current.isLocal || current.format !== 'txt' || current.contentPath === undefined) {
      this.showUnavailableAction('仅本地 TXT 书籍支持拆分超长章节');
      return;
    }
    const enabled = current.splitLongChapter === false;
    const next: Book = appContainer().book.copyBook(current);
    next.splitLongChapter = enabled;
    try {
      await appContainer().book.saveImportedBooks(context, [next]);
    } catch (error) {
      this.showUnavailableAction('设置失败：' + (error instanceof Error ? error.message : `${error}`));
      return;
    }
    this.selectedBook = next;
    this.books = this.books.map((item: Book): Book => item.id === next.id ? next : item);
    // 重算目录用刚写回库的那本（refreshToc 从 chapters 行反推旧目录做差异比对）。
    await this.refreshBookInfo(next);
    if (!enabled) {
      this.showUnavailableAction('已关闭长章拆分：需要更长时间加载正文');
    }
  }

  /**
   * 翻转目录正/倒序并落库，对齐上游 `TocViewModel.kt:700-707 reverseToc()`：
   * 只改 `Book.config.reverseToc` 再 `bookRepository.update(newBook)`，不动章节行。
   * 目录页读的是 `book.reverseToc`，所以写回后必须同步更新书架里的这一本。
   */
  private async toggleReverseToc(reverse: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地书架，未切换目录顺序');
      return;
    }
    const current = this.selectedBook;
    if ((current.reverseToc === true) === reverse) {
      return;
    }
    const next: Book = appContainer().book.copyBook(current);
    next.reverseToc = reverse;
    try {
      await appContainer().book.saveImportedBooks(context, [next]);
    } catch (error) {
      this.showUnavailableAction('设置失败：' + (error instanceof Error ? error.message : `${error}`));
      return;
    }
    this.selectedBook = next;
    this.books = this.books.map((item: Book): Book => item.id === next.id ? next : item);
  }

  private async toggleBookCanUpdate(canUpdate: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const bookUrl = this.selectedBook.contentPath ?? this.selectedBook.androidOriginalPath ?? '';
    if (bookUrl.length === 0) { return; }
    try {
      await appContainer().book.setBookCanUpdate(context, bookUrl, canUpdate);
      const updatedSelected: Book = appContainer().book.copyBook(this.selectedBook);
      updatedSelected.canUpdate = canUpdate;
      this.selectedBook = updatedSelected;
      this.books = this.books.map((item: Book): Book => {
        if ((item.contentPath ?? item.androidOriginalPath ?? '') !== bookUrl) { return item; }
        const refreshed: Book = appContainer().book.copyBook(item);
        refreshed.canUpdate = canUpdate;
        return refreshed;
      });
      this.showUnavailableAction(canUpdate ? '已允许更新' : '已关闭更新');
    } catch (error) {
      this.showUnavailableAction('设置失败：' + (error instanceof Error ? error.message : `${error}`));
    }
  }

  private async openCatalogFromBookInfo(): Promise<void> {
    // :314 在线书目录加载失败要报「目录加载失败：…」，不能退化成「没有本地目录」。
    // 详情页入口原本只读本地缓存（cachedChapterTitles），缓存为空时在线书需要先触发一次在线加载，
    // 失败信息由 BookRepository.loadChapters 记在 lastTocError 里。
    if (appContainer().book.isOnlineBook(this.selectedBook)) {
      appContainer().book.lastTocError = '';
      const context = this.getUIContext().getHostContext();
      if (context !== undefined) {
        try {
          await appContainer().book.loadChapters(context, this.selectedBook);
        } catch (_) {
          // 错误已由 loadChapters 记入 lastTocError，这里只兜底，不重复提示。
        }
      }
      if (appContainer().book.lastTocError.length > 0) {
        this.showUnavailableAction(`目录加载失败：${appContainer().book.lastTocError}`);
        return;
      }
    }
    const chapters = appContainer().book.cachedChapterTitles(this.selectedBook);
    if (this.selectedBook.contentPath === undefined || chapters.length === 0) {
      this.showUnavailableAction(appContainer().book.isBodyMissing(this.selectedBook)
        ? 'Android 备份不含章节目录或正文，请重新导入原书文件后查看'
        : '这本书暂时没有可查看的本地目录');
      return;
    }
    const chapterIndex = Math.max(0, Math.min(chapters.length - 1, this.selectedBook.chapterIndex ?? 0));
    const chapterTitle = chapters[chapterIndex];
    if (chapterTitle === undefined) {
      this.showUnavailableAction('目录信息暂不可用');
      return;
    }
    // 上游 `BookInfoViewModel.kt:1446-1462 onTocClick()` 只判 `currentChapterList` 非空就开目录，
    // 不先读正文；正文由阅读页自己按需加载。这里原先多读一章，正文取不到时会把「查看目录」
    // 整个挡掉（在线书正文失败就进不了目录），与上游不一致，已去掉。
    this.selectedChapter = chapterTitle;
    this.readerReturnRoute = AppRoute.BOOK_INFO;
    this.catalogReturnRoute = AppRoute.BOOK_INFO;
    this.route = AppRoute.CATALOG;
  }
  /**
   * 打开底栏内嵌的阅读设置（上游 ReadMenuActionDefs → OpenReadMenuRoute(ReadStyle)）。
   * 不换 route：底栏展开是底栏自身状态，阅读页始终在原地（见 readerMenuRouteOpen 注释）。
   */
  private openReaderSettings(openBottomActionConfig: boolean = false): void {
    this.readerSettingsOpenBottomActionConfig = openBottomActionConfig;
    this.readerMenuRouteOpen = true;
  }
  /** 收起底栏内嵌路由，回到 Main（上游 ReadMenuBack）。 */
  private closeReaderMenuRoute(): void {
    this.readerSettingsOpenBottomActionConfig = false;
    this.readerMenuRouteOpen = false;
  }
  private openSearch(): void {
    this.searchReturnRoute = this.route;
    this.route = AppRoute.SEARCH;
  }

  /**
   * 普通进搜索页（不带关键词、不带范围）：上游 `MainRouteSearch(key = null, scopeRaw = null)`，
   * 范围回到持久化值。书架/首页的搜索入口走这条，避免沿用上一次发现页带进来的临时范围。
   */
  private openPlainSearch(): void {
    this.searchPageQuery = '';
    this.searchPageScope = '';
    this.openSearch();
  }

  /** P4 条目菜单「搜索」：带源名关键词进搜索页。源范围锁定由搜索页 sourceScope 承担。 */
  private openSourceSearch(keyword: string, _sourceUrl: string): void {
    this.searchPageQuery = keyword;
    this.searchPageScope = '';
    this.openSearch();
  }

  /**
   * 带临时范围进搜索页（上游 `ExploreRouteScreen` 的 `onOpenSearch(SearchScope(source).toString())`
   * → `MainRouteSearch(key = null, scopeRaw = ...)`）：不预填关键词，只把范围锁定到该源。
   */
  private openScopedSearch(scopeRaw: string): void {
    this.searchPageQuery = '';
    this.searchPageScope = scopeRaw;
    this.openSearch();
  }

  /** P9 打开书源登录页。 */
  private openSourceLogin(sourceUrl: string): void {
    // 先落 URL：SourceLoginSheet 按 loginSourceUrl 非空条件挂载。
    this.loginSourceUrl = sourceUrl;
    // bindSheet 只在绑定值 false→true 时弹出。组件与本次赋值同帧挂载时若已是 true 则不弹，
    // 所以本帧先置 false，下一帧再翻 true（跨帧才构成一次真实的状态跃迁）。
    this.loginSheetVisible = false;
    setTimeout(() => {
      if (this.loginSourceUrl.length > 0) { this.loginSheetVisible = true; }
    }, 0);
  }

  /** P10 打开书源调试页。 */
  private openSourceDebug(sourceUrl: string): void {
    this.debugSourceUrl = sourceUrl;
  }

  /** P9 打开通用 WebView 页（验证码/源站浏览）。 */
  private openSourceWeb(url: string): void {
    this.sourceWebUrl = url;
  }

  /** P9 清除书源登录态（cookie + 三载体）。 */
  private async clearSourceCookie(sourceUrl: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { this.showUnavailableAction('无法访问应用上下文'); return; }
    const message = await BookSourceLoginCoordinator.clearLogin(context, sourceUrl);
    this.showUnavailableAction(message);
  }

  /** P5 打开书源编辑器：sourceUrl 为空表示新建，否则从仓储快照找那条编辑。 */
  private openBookSourceEdit(sourceUrl: string): void {
    this.editingBookSource = undefined;
    if (sourceUrl.length > 0) {
      const found = appContainer().bookSource.getAll().find((item: BookSource) => item.bookSourceUrl === sourceUrl);
      this.editingBookSource = found;
    }
    this.profileSubpage = ProfileRoute.BOOK_SOURCE_EDIT;
  }

  /**
   * P5 保存书源：整条替换/新增，整表写回仓储。
   * exitAfter 对齐上游 BookSourceEditViewModel.kt:67-99：FAB 的 Save 保存后退出编辑页（Finish），
   * 溢出菜单里的 SaveAndLogin/Search/Debug/Variable 只保存、留在编辑页再执行动作。
   */
  private async saveBookSource(source: BookSource, exitAfter: boolean = true): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地书源存储');
      return;
    }
    const all = appContainer().bookSource.getAll();
    const idx = all.findIndex((item: BookSource) => item.bookSourceUrl === source.bookSourceUrl);
    if (idx >= 0) {
      all[idx] = source;
    } else {
      all.push(source);
    }
    try {
      await appContainer().bookSource.save(context, all);
      this.showUnavailableAction(`已保存书源「${source.bookSourceName || source.bookSourceUrl}」`);
      if (exitAfter) {
        this.editingBookSource = undefined;
        this.profileSubpage = ProfileRoute.BOOK_SOURCE_MANAGE;
      }
    } catch (error) {
      this.showUnavailableAction('书源保存失败：' + (error instanceof Error ? error.message : String(error)));
    }
  }

  private openReaderSearch(initialQuery: string = ''): void {
    this.readerSearchQuery = initialQuery;
    this.route = AppRoute.READER_SEARCH;
  }

  private returnToReaderMenu(): void {
    this.readerControlsOpenOnReturn = true;
    this.route = AppRoute.READER;
  }

  private async openReadAloudSettings(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context !== undefined) {
      this.readAloudSettings = await appContainer().readAloudSettings.load(context);
      // 背景音乐总音量存在配乐自己的 prefs 里（上游 `ReadAloudDelegate.kt:128`
      // `bgmVolume = BgmPoolStore.volume()`），不在朗读设置模型中，所以单独取一次。
      this.aloudBgmVolume = await BgmPoolStore.volume(context);
    }
    this.route = AppRoute.READ_ALOUD_SETTINGS;
  }

  /**
   * 背景音乐总音量落盘（上游 `ReadAloudDelegate.kt:623-627 setBgmVolume`）。
   *
   * 只写 prefs + 刷状态，不重排当前章（音量不在胶囊文字里）。正在播的配乐轨靠
   * `BgmPoolStore.volumeVersion` 发现改动、下一次 `syncTo` 即时跟着变——上游注释原话：
   * 「朗读中的配乐轨靠 BgmPoolStore.volumeVersion 发现改动，拖滑杆时即时跟着变」。
   * 为了让「拖完立刻生效」不依赖下一次换段，这里再主动推一次当前段位置。
   */
  private onAloudBgmVolumeChange(value: number): void {
    const volume: number = Math.min(1, Math.max(0, value));
    this.aloudBgmVolume = volume;
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    BgmPoolStore.setVolume(context, volume).catch((error: Error): void => {
      console.warn(`[ReadAloud] 写背景音乐总音量失败：${error.message}`);
    });
    // 上游靠版本号在下次进度回调里生效；本地朗读可能长时间停在同一段，
    // 主动用当前段的绝对坐标推一次，让音量改动立刻听见。
    if (this.readAloudBgm !== null) {
      this.syncReadAloudBgmAt(this.readAloudSpan.start);
    }
  }

  /**
   * 朗读中点击正中格要打开的界面。照抄上游 `ReadAloudDelegate.kt:227-236 openDefaultInterface()`：
   * `defaultReadAloudInterface == DEFAULT_INTERFACE_PLAYER("player")` 开听书播放界面，
   * 否则开朗读面板（`ReadBookMenuRoute.ReadAloud`）。
   */
  private openReadAloudDefaultInterface(): void {
    if (this.readAloudSettings.defaultInterface === 'player') {
      this.openReadAloudPlayer();
    } else {
      void this.openReadAloudSettings();
    }
  }

  /** 批9c①：缓存保留策略，接 audioCacheCleanTime（上游 audioCacheCleanTime/removeCacheFile）。
   *  <=0 即听即焚：全删；>0 按分钟数删过期缓存。
   *  onStart=true 是起手清扫（对齐 sweepBurnAfterReadLeftovers）：仅即听即焚模式动手，
   *  保留模式起手不删，否则当前章缓存会在开播前被清掉、逼出整章重复合成。
   *  本地缓存按 md5(sourceKey-speechRate-text) 命名、不按章组织，
   *  无法照上游保护当前章 md5 前缀；这个差异如实标注在报告。
   */
  private applyHttpCacheRetention(onStart: boolean = false): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const minutes = this.readAloudSettings.audioCacheCleanTime;
    if (minutes <= 0) {
      HttpTtsPlayer.getInstance().clearCache(context);
      console.info(`[ReadAloud] 缓存清理 即听即焚全删 onStart=${onStart}`);
    } else if (!onStart) {
      const removed = HttpTtsPlayer.cleanExpiredCache(context, minutes);
      console.info(`[ReadAloud] 缓存清理 保留${minutes}分钟 删除${removed}个 onStart=${onStart}`);
    }
  }

  /**
   * 按当前默认引擎配置朗读门面，三分派（对齐上游 `ReadAloud.upReadAloudClass()`
   * 按 `ttsEngine` 换实现类的做法）：
   * ① 默认选择指向云引擎 → `configureCloud`；
   * ② 默认选择指向 HTTP 源 → `configureHttp`；
   * ③ 都没有 → `configureHttp(null, ...)` 回退系统 TTS。
   */
  /**
   * 装配 cue 级引擎路由（上游 `HttpReadAloudService.kt:1700-1756`）。
   *
   * 上游在三条播放路径里都对每一段调 `voiceForCue`，候选集是 `[cue.voice] + cue.fallbackVoices`，
   * 按后端支持的 engineType 过滤后取第一个可执行的；全不中再造 `runtime-http:<id>` 兜底。
   * 本地把「队列 + 引擎目录」一次性装配好交给播放器，播放器的 `speakCurrent()` 每句重新路由。
   *
   * 两张 Map 就是「引擎存在性」判据（上游 `httpTTSDao.get(...) != null`）；缺了就当不可执行，
   * 该句回落到兜底音色而不是整章失败。
   */
  private async configureCueRouting(context: Context, settings: ReadAloudSettingsSnapshot,
    bookUrl: string, units: SpeechUnit[]): Promise<void> {
    try {
      await appContainer().httpTts.load(context);
      const httpSources: HttpTts[] = appContainer().httpTts.getAll();
      const cloudEngines: CloudTtsEngine[] = await appContainer().cloudTtsEngine.getAll(context);
      // 发声开关取 `useMultiSpeaker`（上游 `BaseReadAloudService.kt:630` 的 `multiSpeakerOn`）。
      // 「多角色分配」(`multiRoleCast`) 只管正文胶囊，不参与决定用谁的声音念——
      // 上游注释原话：「『多角色朗读』是唯一的发声开关……『多角色分配』只管正文胶囊」。
      const queue = await buildCueQueue(context, bookUrl, units,
        this.readAloudEngineSelection.engineId, settings.useMultiSpeaker);
      const catalog: CueEngineCatalog = {
        httpSources: indexHttpSources(httpSources),
        cloudEngines: indexCloudEngines(cloudEngines),
        supportedEngineTypes: CUE_SUPPORTED_ALL_ENGINES,
        defaultRoute: defaultRouteOf(this.readAloudEngineSelection.engineType,
          this.readAloudEngineSelection.engineId, this.readAloudEngineSelection.speakerId)
      };
      this.readAloudCueCatalog = catalog;
      this.readAloudPlayer.configureCueRouting(catalog, queue);
      // 上游 `hasFileSynthesisCue`：只要有一句要系统 TTS 或云引擎，整章就不能走流式。
      const streaming: boolean = settings.streamReadAloudAudio && !hasFileSynthesisCue(queue, catalog);
      HttpTtsPlayer.getInstance().setStreamReadAloud(streaming);
      if (settings.streamReadAloudAudio && !streaming) {
        console.info('[CueRouter] 本章存在系统/云引擎音色，整章退回文件合成');
      }
    } catch (error) {
      // 装配失败不该让朗读起不来：清掉路由，播放器回落到整章单引擎（即原有行为）。
      console.warn(`[CueRouter] 装配失败，回落整章单引擎：${error instanceof Error ? error.message : String(error)}`);
      this.readAloudCueCatalog = null;
      this.readAloudPlayer.clearCueRouting();
    }
  }

  private async configureHttpSource(context: Context, rate: number): Promise<void> {
    // 批9b：预合成并发数取设置值（上游 ttsPreSynthesisConcurrency，clamp 1..8）。
    this.readAloudPlayer.setPreSynthesisConcurrency(this.readAloudSettings.preSynthesisConcurrency);
    // 流式播放（上游 readAloudSettings.streamReadAloudAudio）：只管 HTTP 源这条路，
    // 系统 TTS 与云引擎各自走自己的播放器，不受影响。放在这里是因为它同时覆盖
    // 「开始朗读」与「切音色重配引擎」两条入口。
    HttpTtsPlayer.getInstance().setStreamReadAloud(this.readAloudSettings.streamReadAloudAudio);
    this.readAloudEngineSelection = await appContainer().readAloudEngineSelection.load(context);
    await appContainer().readAloudVoice.load(context);
    // ① 云引擎分支：引擎必须存在，音色按 speakerId 找回（缺音色时门面会报错停下）。
    if (this.readAloudEngineSelection.engineType === READ_ALOUD_VOICE_ENGINE_CLOUD) {
      const engines = await appContainer().cloudTtsEngine.getAll(context);
      const engine = engines.find((item: CloudTtsEngine): boolean =>
        item.id === this.readAloudEngineSelection.engineId);
      if (engine !== undefined) {
        const cloudVoice = appContainer().readAloudVoice.getAll().find((item: ReadAloudVoice): boolean =>
          item.engineType === READ_ALOUD_VOICE_ENGINE_CLOUD &&
          item.engineId === this.readAloudEngineSelection.engineId &&
          item.speakerId === this.readAloudEngineSelection.speakerId);
        this.readAloudPlayer.configureCloud(context, engine, cloudVoice ?? null);
        console.info(`[CloudTts] 使用引擎 ${engine.name} 音色 ${cloudVoice === undefined ? '缺失' : cloudVoice.displayName}`);
        return;
      }
    }
    // ② HTTP 源分支。
    this.httpTtsSelection = await appContainer().httpTtsSelection.load(context);
    await appContainer().httpTts.load(context);
    const sources = appContainer().httpTts.getAll();
    const source = sources.find((s: HttpTts): boolean => s.id === this.httpTtsSelection.sourceId);
    if (source === undefined || this.httpTtsSelection.sourceId === 0) {
      this.readAloudPlayer.configureHttp(null, null, null, rate);
      return;
    }
    const voices = await appContainer().readAloudVoice.listBySource(String(source.id));
    const voice = voices.find((v: ReadAloudVoice): boolean => v.speakerId === this.httpTtsSelection.speakerId);
    this.readAloudPlayer.configureHttp(context, source, voice ?? null, rate);
    console.info(`[HttpTts] 使用源 ${source.name} 音色 ${voice === undefined ? "默认" : voice.displayName}`);
  }

  /**
   * 批8：打开朗读引擎与音色页，先载入源/音色/选中态。
   * `returnTo` 记返回落点：设置首页进来回设置首页，配音页右上角进来回配音页
   * （上游 `BookVoiceCastingScreen` 的 `onManageCloudTts` 就是这样一跳一回）。
   */
  private async openAloudEnginePage(returnTo: ProfileRoute = ProfileRoute.APP_ALOUD_SETTINGS): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context !== undefined) {
      await appContainer().httpTts.load(context);
      await appContainer().readAloudVoice.load(context);
      this.httpTtsSources = appContainer().httpTts.getAll();
      this.httpTtsVoices = appContainer().readAloudVoice.getAll();
      this.httpTtsSelection = await appContainer().httpTtsSelection.load(context);
      this.cloudTtsEngines = await appContainer().cloudTtsEngine.getAll(context);
      this.readAloudEngineSelection = await appContainer().readAloudEngineSelection.load(context);
    }
    this.profileSettingsReturn = returnTo;
    this.profileSubpage = ProfileRoute.ALOUD_ENGINE;
    this.route = AppRoute.PROFILE_SUBPAGE;
  }

  /** 打开「多角色识别」页（上游 MultiRoleRecognitionRouteScreen，无异步前置，直接切子页）。 */
  private openMultiRoleRecognitionPage(): void {
    this.profileSettingsReturn = ProfileRoute.APP_ALOUD_SETTINGS;
    this.profileSubpage = ProfileRoute.MULTI_ROLE_RECOGNITION;
    this.route = AppRoute.PROFILE_SUBPAGE;
  }

  /** 打开「朗读胶囊设置」页（上游 CastCapsuleStyleRouteScreen，无异步前置，直接切子页）。 */
  private openCastCapsuleStylePage(): void {
    this.profileSettingsReturn = ProfileRoute.APP_ALOUD_SETTINGS;
    this.profileSubpage = ProfileRoute.CAST_CAPSULE_STYLE;
    this.route = AppRoute.PROFILE_SUBPAGE;
  }

  /** 打开「角色声音池」页（上游 VoicePoolRouteScreen，无异步前置，直接切子页）。 */
  private openVoicePoolPage(): void {
    this.profileSettingsReturn = ProfileRoute.APP_ALOUD_SETTINGS;
    this.profileSubpage = ProfileRoute.VOICE_POOL;
    this.route = AppRoute.PROFILE_SUBPAGE;
  }

  /** 打开「背景音乐池」页（上游 BgmPoolRouteScreen，无异步前置，直接切子页）。 */
  /** 打开「正则角色管理」页（上游 RegexCastRuleRouteScreen）。 */
  private openRegexCastPage(): void {
    this.profileSettingsReturn = ProfileRoute.APP_ALOUD_SETTINGS;
    this.profileSubpage = ProfileRoute.REGEX_CAST;
    this.route = AppRoute.PROFILE_SUBPAGE;
  }

  /** 打开 AI 服务商配置页（上游 `MainRouteAiProviderEdit` -> `AiProviderEditRouteScreen`）。 */
  private openAiProviderEditPage(providerId: string): void {
    this.aiProviderEditId = providerId;
    this.profileSubpage = ProfileRoute.AI_PROVIDER_EDIT;
    this.route = AppRoute.PROFILE_SUBPAGE;
  }

  /**
   * 打开「人物配音」页（上游 `MainRouteBookVoiceCasting` -> `BookVoiceCastingScreen`）。
   * 书身份用 `Book.id`（本地 `Book` 没有 bookUrl 字段，`CastCharacter.bookUrl` 里存的就是它）。
   */
  /** 从阅读页打开 AI 对话，带上当前书与章节（上游 `ReadAiDelegate.kt:163-176 openAiChat`）。 */
  private openReaderAiChat(): void {
    this.aiChatBookUrl = appContainer().book.bookUrlOf(this.selectedBook);
    this.aiChatBookName = this.selectedBook.title;
    this.aiChatBookAuthor = this.selectedBook.author;
    this.aiChatChapterIndex = Math.max(0, this.selectedBook.chapterIndex ?? 0);
    this.aiChatChapterTitle = this.selectedChapter;
    this.profileDetailReturnRoute = AppRoute.READER;
    this.profileSubpage = ProfileRoute.AI_CHAT;
    this.route = AppRoute.PROFILE_SUBPAGE;
  }

  /** 从「我的 → AI 对话」进入：不带阅读上下文（上游 `MainRouteAiChat` 无参分支）。 */
  private openProfileAiChat(): void {
    this.aiChatBookUrl = '';
    this.aiChatBookName = '';
    this.aiChatBookAuthor = '';
    this.aiChatChapterIndex = -1;
    this.aiChatChapterTitle = '';
  }

  /** 书卡点击：按 bookUrl 找书后开书详情（上游 `onOpenBookInfo(book)`）。 */
  private openBookInfoByUrl(bookUrl: string): void {
    if (bookUrl.length === 0) {
      return;
    }
    const book = this.books.find((item: Book) => appContainer().book.bookUrlOf(item) === bookUrl);
    if (book !== undefined) {
      this.openBookInfo(book);
    }
  }

  /**
   * 按 bookUrl 直接开书（上游 `startActivity(createReadBookIntent(this, bookUrl))`）。
   *
   * 与 `openBookInfoByUrl` 的区别：那个开详情页，这个直接进阅读链。内存里找不到时
   * 回库取一次（换源后主键变了，`this.books` 里已经是新书，正常命中）。
   */
  private async openBookByUrl(bookUrl: string): Promise<void> {
    if (bookUrl.length === 0) {
      return;
    }
    const cached = this.books.find((item: Book) => appContainer().book.bookUrlOf(item) === bookUrl);
    if (cached !== undefined) {
      await this.openBook(cached);
      return;
    }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const stored = await appContainer().book.getBookByUrl(context, bookUrl);
    if (stored !== undefined) {
      await this.openBook(stored);
    }
  }

  private openBookVoiceCastingPage(): void {
    this.profileSettingsReturn = ProfileRoute.APP_ALOUD_SETTINGS;
    this.profileSubpage = ProfileRoute.BOOK_VOICE_CASTING;
    this.route = AppRoute.PROFILE_SUBPAGE;
  }

  private openVoiceEffectPage(): void {
    this.profileSettingsReturn = ProfileRoute.APP_ALOUD_SETTINGS;
    this.profileSubpage = ProfileRoute.VOICE_EFFECT;
    this.route = AppRoute.PROFILE_SUBPAGE;
  }

  private openBgmPoolPage(): void {
    this.profileSettingsReturn = ProfileRoute.APP_ALOUD_SETTINGS;
    this.profileSubpage = ProfileRoute.BGM_POOL;
    this.route = AppRoute.PROFILE_SUBPAGE;
  }

  /** 批8：保存（新增/编辑）一个 HTTP 源。 */
  private async saveHttpSource(source: HttpTts): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const next = appContainer().httpTts.getAll().filter((s: HttpTts): boolean => s.id !== source.id);
    next.push(source);
    await appContainer().httpTts.save(context, next);
    this.httpTtsSources = appContainer().httpTts.getAll();
    this.showUnavailableAction("已保存朗读引擎");
  }

  /** 批8：删除源，同时清掉指向它的选中态。 */
  private async deleteHttpSource(id: number): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const next = appContainer().httpTts.getAll().filter((s: HttpTts): boolean => s.id !== id);
    await appContainer().httpTts.save(context, next);
    if (this.httpTtsSelection.sourceId === id) {
      this.httpTtsSelection = EMPTY_HTTP_TTS_SELECTION;
      await appContainer().httpTtsSelection.save(context, this.httpTtsSelection);
    }
    this.httpTtsSources = appContainer().httpTts.getAll();
    this.showUnavailableAction("已删除朗读引擎");
  }

  /** 批8：设当前源（清空音色选中），落盘。 */
  private async selectHttpSource(id: number): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    this.httpTtsSelection = { sourceId: id, speakerId: "" };
    await appContainer().httpTtsSelection.save(context, this.httpTtsSelection);
    this.showUnavailableAction(id === 0 ? "已切回系统朗读" : "已设为当前朗读引擎");
  }

  /** 批8：排除/恢复音色——不删行，只置 excluded（上游 excluded 语义）。 */
  private async toggleHttpVoiceExcluded(voice: ReadAloudVoice): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const next = appContainer().readAloudVoice.getAll().map((v: ReadAloudVoice): ReadAloudVoice => {
      if (v.id === voice.id) {
        const updated = copyReadAloudVoice(v);
        updated.excluded = !v.excluded;
        return updated;
      }
      return v;
    });
    await appContainer().readAloudVoice.save(context, next);
    this.httpTtsVoices = appContainer().readAloudVoice.getAll();
  }

  /** 批8：选中音色，落盘。 */
  private async selectHttpVoice(voice: ReadAloudVoice): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    this.httpTtsSelection = { sourceId: Number(voice.engineId), speakerId: voice.speakerId };
    await appContainer().httpTtsSelection.save(context, this.httpTtsSelection);
    this.showUnavailableAction(`已选音色：${voice.displayName}`);
  }
  // ─────────────────────── 云 TTS（对齐上游 CloudTtsViewModel） ───────────────────────

  /** 刷新云引擎与默认选择两个 @State；页面每次增删改后调用。 */
  private async refreshCloudTtsState(context: Context): Promise<void> {
    this.cloudTtsEngines = await appContainer().cloudTtsEngine.getAll(context);
    this.readAloudEngineSelection = await appContainer().readAloudEngineSelection.load(context);
  }

  /** 保存（新增/覆盖）一个云引擎，对齐上游 `saveEngine()`。 */
  private async saveCloudTtsEngine(engine: CloudTtsEngine): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    try {
      await appContainer().cloudTtsEngine.upsert(context, engine);
      await this.refreshCloudTtsState(context);
      this.showUnavailableAction('云 TTS 引擎已保存');
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '云 TTS 引擎保存失败');
    }
  }

  /** 删除云引擎，同时清掉指向它的默认选择与该引擎下的音色行。 */
  private async deleteCloudTtsEngine(id: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    try {
      await appContainer().cloudTtsEngine.delete(context, id);
      // 上游 pruneAndPublish：云引擎消失后其音色成为孤儿，整行删。
      const remaining = appContainer().readAloudVoice.getAll().filter((voice: ReadAloudVoice): boolean =>
        !(voice.engineType === READ_ALOUD_VOICE_ENGINE_CLOUD && voice.engineId === id));
      await appContainer().readAloudVoice.save(context, remaining);
      if (appContainer().readAloudEngineSelection.matches(this.readAloudEngineSelection,
        READ_ALOUD_VOICE_ENGINE_CLOUD, id)) {
        this.readAloudEngineSelection = EMPTY_READ_ALOUD_ENGINE_SELECTION;
        await appContainer().readAloudEngineSelection.save(context, this.readAloudEngineSelection);
      }
      await this.refreshCloudTtsState(context);
      this.httpTtsVoices = appContainer().readAloudVoice.getAll();
      this.showUnavailableAction('云 TTS 引擎已删除');
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '云 TTS 引擎删除失败');
    }
  }

  /**
   * 设为默认引擎，对齐上游 `setDefaultEngine(engineType, engineId)`：
   * 云引擎必须先有可用音色，否则提示 `cloud_tts_default_requires_voice`。
   * 上游还有「仅本书」分支（写 Book.config.ttsEngine），本地书籍没有 config JSON，
   * 这里只写全局选择，差异如实记在对照表。
   */
  private async selectReadAloudEngine(engineType: string, engineId: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    if (engineType === READ_ALOUD_VOICE_ENGINE_CLOUD) {
      const usable = appContainer().readAloudVoice.getAll().find((voice: ReadAloudVoice): boolean =>
        voice.engineType === READ_ALOUD_VOICE_ENGINE_CLOUD && voice.engineId === engineId &&
        voice.enabled && voice.available);
      if (usable === undefined) {
        this.showUnavailableAction('请先为该云 TTS 引擎保存至少一个音色，再设为默认引擎。');
        return;
      }
      this.readAloudEngineSelection = {
        engineType: engineType, engineId: engineId,
        speakerId: usable.speakerId, displayName: usable.displayName
      };
    } else if (engineType === READ_ALOUD_VOICE_ENGINE_SYSTEM) {
      this.readAloudEngineSelection = {
        engineType: engineType, engineId: '', speakerId: '', displayName: '系统 TTS'
      };
    } else {
      const source = appContainer().httpTts.getAll().find((item: HttpTts): boolean =>
        String(item.id) === engineId);
      this.readAloudEngineSelection = {
        engineType: engineType, engineId: engineId, speakerId: '',
        displayName: source === undefined ? engineId : source.name
      };
    }
    await appContainer().readAloudEngineSelection.save(context, this.readAloudEngineSelection);
    this.showUnavailableAction('默认朗读引擎已更新');
  }

  /** 保存一个音色预设（新增或覆盖），对齐上游 `saveVoice()`。 */
  private async saveCloudTtsVoice(voice: ReadAloudVoice): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    try {
      const next = appContainer().readAloudVoice.getAll().filter((item: ReadAloudVoice): boolean =>
        item.id !== voice.id);
      next.push(voice);
      await appContainer().readAloudVoice.save(context, next);
      this.httpTtsVoices = appContainer().readAloudVoice.getAll();
      this.showUnavailableAction('音色预设已保存');
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '音色预设保存失败');
    }
  }

  /** 删除音色（单个或批量），对齐上游 `deleteVoices(ids)`。 */
  /** 把一批音色加进声音池（上游 `VoicePoolStore.addMembers`，返回真正新增的条数）。 */
  private async addCloudTtsVoicesToPool(poolId: string, voiceIds: string[]): Promise<number> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return 0;
    }
    const set: Set<string> = new Set<string>();
    for (let index = 0; index < voiceIds.length; index++) {
      const id = voiceIds[index];
      if (id !== undefined) {
        set.add(id);
      }
    }
    return await VoicePoolStore.addMembers(context, poolId, set);
  }

  private async deleteCloudTtsVoices(ids: string[]): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    try {
      const next = appContainer().readAloudVoice.getAll().filter((voice: ReadAloudVoice): boolean =>
        ids.indexOf(voice.id) < 0);
      await appContainer().readAloudVoice.save(context, next);
      this.httpTtsVoices = appContainer().readAloudVoice.getAll();
      this.showUnavailableAction(ids.length > 1 ? `已删除 ${ids.length} 个音色` : '音色已删除');
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '音色删除失败');
    }
  }

  /** 恢复已排除音色（excluded 置 false），对齐上游 `RestoreExcludedVoices`。 */
  private async restoreExcludedVoices(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    let restored = 0;
    const next = appContainer().readAloudVoice.getAll().map((voice: ReadAloudVoice): ReadAloudVoice => {
      if (!voice.excluded) { return voice; }
      restored += 1;
      const updated = copyReadAloudVoice(voice);
      updated.excluded = false;
      updated.updatedAt = Date.now();
      return updated;
    });
    if (restored === 0) {
      this.showUnavailableAction('没有已排除的音色');
      return;
    }
    await appContainer().readAloudVoice.save(context, next);
    this.httpTtsVoices = appContainer().readAloudVoice.getAll();
    this.showUnavailableAction(`已恢复 ${restored} 个音色`);
  }

  /** 拉取某引擎的在线音色目录，对齐上游 `discoverVoices()`；系统/HTTP 引擎返回空由页面退化。 */
  private async fetchCloudTtsVoices(engineType: string, engineId: string): Promise<CloudTtsVoiceDescriptor[]> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return []; }
    if (engineType !== READ_ALOUD_VOICE_ENGINE_CLOUD) { return []; }
    try {
      const engines = await appContainer().cloudTtsEngine.getAll(context);
      const engine = engines.find((item: CloudTtsEngine): boolean => item.id === engineId);
      return await this.cloudTtsSynthesizer.fetchVoices(engine);
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '获取音色目录失败');
      return [];
    }
  }

  /** 连接测试，对齐上游 `testEngine()`：拉一次目录取首个音色做真实请求。 */
  private async testCloudTtsEngine(engine: CloudTtsEngine): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    try {
      const voices = await this.cloudTtsSynthesizer.fetchVoices(engine);
      const first = voices[0];
      if (first === undefined) {
        this.showUnavailableAction('该引擎没有可用音色，无法测试');
        return;
      }
      this.showUnavailableAction('云 TTS 连接测试成功');
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '云 TTS 连接测试失败');
    }
  }

  /**
   * 试听一个音色，对齐上游 `previewWith(editor, textOverride)`：
   * 云引擎走 `CloudTtsAudioSynthesizer.synthesizeVoice` 写临时文件再播放；
   * HTTP 引擎走既有 `HttpTtsPlayer`；系统引擎走 `SystemTtsFileSynthesizer`
   * （`playType=0` 拿 PCM 再包 WAV），三者都落到同一个预览播放器。
   */
  private async previewCloudTtsVoice(voice: ReadAloudVoice, text: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const content = text.trim().length > 0 ? text.trim() : '欢迎使用云端多角色朗读，这是当前音色的试听效果。';
    if (voice.engineType === READ_ALOUD_VOICE_ENGINE_CLOUD) {
      try {
        const engines = await appContainer().cloudTtsEngine.getAll(context);
        const engine = engines.find((item: CloudTtsEngine): boolean => item.id === voice.engineId);
        if (engine === undefined) {
          this.showUnavailableAction('云 TTS 引擎不存在');
          return;
        }
        const dir = `${context.cacheDir}/cloud_tts_preview`;
        const output = `${dir}/${Date.now()}.audio`;
        const done = await this.cloudTtsSynthesizer.synthesizeVoice(
          engine, voice, content, output, '', null);
        if (!done) {
          this.showUnavailableAction('云 TTS 没有返回有效音频');
          return;
        }
        await CloudTtsPreviewPlayer.getInstance().play(output, this.readAloudSettings.ttsSpeechRate,
          (): void => {}, (message: string) => this.showUnavailableAction(message));
      } catch (error) {
        this.showUnavailableAction(error instanceof Error ? error.message : '试听生成失败');
      }
      return;
    }
    if (voice.engineType === READ_ALOUD_VOICE_ENGINE_SYSTEM) {
      // 上游 `CloudTtsViewModel.kt:589-597` 的 ENGINE_SYSTEM 分支：按音色合成一句到
      // `cacheDir/cloud_tts_preview/<hash>.audio`，再交给同一个预览播放器播一次；
      // 失败文案是 `system_tts_preview_failed`（「系统 TTS 试听失败」）。
      try {
        const dir = `${context.cacheDir}/cloud_tts_preview`;
        const output = `${dir}/${Date.now()}.audio`;
        const person = this.systemPersonOf(voice);
        const done = await this.systemFileSynthesizer.synthesize(
          person, 1, content, output, this.readAloudSettings.ttsSpeechRate, 1);
        if (!done) {
          this.showUnavailableAction('系统 TTS 试听失败');
          return;
        }
        await CloudTtsPreviewPlayer.getInstance().play(output, this.readAloudSettings.ttsSpeechRate,
          (): void => {}, (message: string) => this.showUnavailableAction(message));
      } catch (error) {
        this.showUnavailableAction(error instanceof Error ? error.message : '系统 TTS 试听失败');
      }
      return;
    }
    if (voice.engineType === READ_ALOUD_VOICE_ENGINE_HTTP) {
      // 上游 CloudTtsViewModel.kt:596-610 的 ENGINE_HTTP 分支：按 voice 自己的源与音色合成一句
      // 到 cacheDir，再交给 PlayPreview 播一次；失败文案直接来自合成异常。
      try {
        await appContainer().httpTts.load(context);
        const source = appContainer().httpTts.getAll().find(
          (item: HttpTts): boolean => item.id.toString() === voice.engineId);
        if (source === undefined) {
          this.showUnavailableAction(`HTTP TTS 引擎不存在：${voice.engineId}`);
          return;
        }
        const output = `${context.cacheDir}/cloud_tts_preview/${Date.now()}.audio`;
        await HttpTtsPlayer.synthesizeToFile(context, source, voice, content, '', output);
        await CloudTtsPreviewPlayer.getInstance().play(output, this.readAloudSettings.ttsSpeechRate,
          (): void => {}, (message: string) => this.showUnavailableAction(message));
      } catch (error) {
        this.showUnavailableAction(error instanceof Error ? error.message : '试听生成失败');
      }
      return;
    }
    this.showUnavailableAction('该音色的引擎类型不受支持');
  }

  /**
   * 系统音色的 person：本地系统音色行把 person 存在 `speakerId` 里
   * （见 `groupReadAloudVoices` 的注释），解析不出就退回平台默认音色 13。
   */
  private systemPersonOf(voice: ReadAloudVoice): number {
    if (voice.speakerId.length === 0) {
      return 13;
    }
    const parsed = Number(voice.speakerId);
    if (!Number.isFinite(parsed) || parsed <= 0) {
      return 13;
    }
    return parsed;
  }

  /**
   * 导入 TTS：选一个 json/txt 文件，按上游 `importHttpTtsSource(text)` 解析后合并入库。
   * 上游先出勾选页再保存；本地 `HttpTtsRepository.importSources` 是「同 id 覆盖、其余新增」
   * 的合并语义，没有可勾选的中转页，故直接落库并报条数。
   */
  private async importHttpTtsSource(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    let uris: string[] = [];
    try {
      const options = new picker.DocumentSelectOptions();
      options.maxSelectNumber = 1;
      options.fileSuffixFilters = ['TTS 配置|.json,.txt'];
      uris = await new picker.DocumentViewPicker(context).select(options);
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? `选择文件失败：${error.message}` : '选择文件失败');
      return;
    }
    const uri = uris[0];
    if (uri === undefined) { return; }
    try {
      const raw = fileIo.readTextSync(uri);
      const parsed = HttpTtsImporter.parseSources(raw);
      if (parsed.sources.length === 0) {
        this.showUnavailableAction('格式错误：没有解析到任何朗读源');
        return;
      }
      const outcome = await appContainer().httpTts.importSources(context, parsed.sources);
      this.httpTtsSources = appContainer().httpTts.getAll();
      this.showUnavailableAction(
        `导入完成：新增 ${outcome.added}，更新 ${outcome.updated}，跳过 ${outcome.skipped}`);
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? `导入失败：${error.message}` : '导入失败');
    }
  }

  /** 导出 TTS：把当前全部朗读源写成 httpTTS.json 存到用户选的位置（上游 `exportHttpTtsFile`）。 */
  private async exportHttpTtsSource(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const json = appContainer().httpTts.exportSources(appContainer().httpTts.getAll());
    try {
      const options = new picker.DocumentSaveOptions();
      options.newFileNames = ['httpTTS.json'];
      options.fileSuffixChoices = ['TTS 配置|.json'];
      const uris = await new picker.DocumentViewPicker(context).save(options);
      const uri = uris[0];
      if (uri === undefined) { return; }
      const target = fileIo.openSync(uri, fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
      try {
        fileIo.writeSync(target.fd, json);
      } finally {
        fileIo.closeSync(target);
      }
      this.showUnavailableAction('导出成功');
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? `导出失败：${error.message}` : '导出失败');
    }
  }

  /**
   * 拷贝 TTS 配置直链：上游 `exportHttpTtsUrl()` 用 `DirectLinkUpload.upLoad` 把
   * httpTTS.json 传到用户配置的图床/中转，拿到下载地址后写进剪贴板。
   * 未配置直链规则时上游抛「上传url未配置」，这里照旧把原因报出来。
   */
  private async copyHttpTtsUrl(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    try {
      const rule: DirectLinkRule = await DirectLinkUploadStore.loadRule(context);
      const json = appContainer().httpTts.exportSources(appContainer().httpTts.getAll());
      const url = await DirectLinkUpload.upload(context, 'httpTTS.json', json, 'application/json', rule);
      const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, url);
      await pasteboard.getSystemPasteboard().setData(data);
      this.showUnavailableAction('已拷贝 URL');
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '拷贝 URL 失败');
    }
  }

  /** 清理全部 TTS 缓存：上游 `ClearTtsCache` 清 HTTP 与云 TTS 两处临时文件。 */
  private clearAllTtsCache(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    HttpTtsPlayer.getInstance().clearCache(context);
    const dir = `${context.cacheDir}/cloud_tts_preview`;
    try {
      if (fileIo.accessSync(dir)) {
        fileIo.rmdirSync(dir);
      }
    } catch (error) {
      console.warn(`[Index] 清理云 TTS 试听缓存失败: ${error}`);
    }
    this.showUnavailableAction('朗读缓存已清空');
  }

  /**
   * 打开 HTTP TTS 源的登录页：上游 `OpenHttpTtsLogin(engineId)` 用源里的 loginUrl
   * 开 WebView，登录态由 CookieJar 接管。本地复用既有 `sourceWebUrl` 通用 WebView 页。
   */
  private openHttpTtsLogin(engineId: string): void {
    const source = appContainer().httpTts.getAll().find((item: HttpTts): boolean =>
      String(item.id) === engineId);
    const loginUrl = source === undefined ? undefined : source.loginUrl;
    if (loginUrl === undefined || loginUrl.trim().length === 0) {
      this.showUnavailableAction('该朗读源没有配置登录地址');
      return;
    }
    this.openSourceWeb(loginUrl.trim());
  }

  /**
   * 底栏「朗读」：点一次开始，再点停止。
   * 上游 ReadMenuActionDefs.kt:407-418 / ReadBookViewModel.kt:895 的点击分支；
   * 本批只接「能播放」，面板在批 5。切段用批 2 的 SpeechSegmenter，
   * 正文取当前章语义文本（LocalTextSemantics.fromRawBody），设置取批 1 偏好。
   */
  private async toggleReadAloud(startPosition: number = -1): Promise<void> {
    if (this.readAloudActive && startPosition < 0) {
      // 停朗读：配乐轨由 `onStateChange` 汇聚处理（stop 会 emitState(IDLE) → pause），
      // 对齐上游 `BaseReadAloudService.kt:442 stopReadAloudService() → readAloudBgm.pause()`。
      // 是 pause 不是 release：用户可能马上再点播放，同一场景能接着放。
      this.readAloudPlayer.stop();
      ReadAloudBackgroundTask.end();
      ReadAloudPlatformHooks.release().catch((_error: Error): void => {});
      this.readAloudActive = false;
      this.clearAloudTimer();
      this.aloudStateNum = ReadAloudState.IDLE;
      return;
    }
    // 上游 ReadBookController.kt:2646-2656 readAloudFromComposeVisibleStart()：
    // 未在朗读时先问阅读页「屏幕第一行正文在哪」，命中且章号一致就从那里起念；
    // 拿不到才退回从头念（`:2660 if (!readAloudFromComposeVisibleStart()) ReadBook.readAloud()`）。
    if (startPosition < 0) {
      startPosition = this.resolveVisibleReadAloudStart();
    }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地书籍');
      return;
    }
    try {
      const settings = await appContainer().readAloudSettings.load(context);
      this.readAloudSettings = settings;
      // 上游 ReadBookViewModel.kt:895 ToggleReadAloud：朗读未运行时先按 defaultInterface 开界面，再启动朗读。
      if (settings.defaultInterface === 'player') {
        console.info('[ReadAloud] 默认朗读界面=player，打开听书界面');
        this.openReadAloudPlayer();
      } else {
        console.info('[ReadAloud] 默认朗读界面=classic，打开经典面板');
        this.route = AppRoute.READ_ALOUD_SETTINGS;
      }
      // 两个计数器只在「用户发起朗读」时归零；章末自动续章走 runAloudChapter，不归零。
      this.aloudChaptersRead = 0;
      this.aloudFinishChapterArmed = false;
      // 批8：若配置了 HTTP 朗读源，切到 AVPlayer 合成链；否则保持系统 TTS。
      // 批9 9.1-15：HTTP 倍速对齐上游 ttsFollowSys——true 固定 1.0x(档位5)，false 用设置值。
      const httpRate = settings.ttsFollowSys ? 5 : settings.ttsSpeechRate;
      await this.configureHttpSource(context, httpRate);
      // 上游 BaseReadAloudService.kt:1900-1910 的 ignoreAudioFocus / pauseReadAloudWhilePhoneCalls
      // 联动，以及 readAloudWakeLock 的 WakeLock 申请，都在朗读起手时同步到系统资源。
      ReadAloudPlatformHooks.apply(context, settings.readAloudWakeLock, settings.ignoreAudioFocus,
        settings.pauseReadAloudWhilePhoneCalls,
        (): void => { this.readAloudPlayer.pause(); },
        (): void => { this.readAloudPlayer.play(); })
        .catch((error: Error): void => {
          console.warn(`[ReadAloud] 系统资源挂载失败：${error.message}`);
        });
      HttpTtsPlayer.getInstance().setIgnoreAudioFocus(settings.ignoreAudioFocus);
      // 批9c①：起手清扫上次会话残留缓存（即听即焚模式全删，保留模式不动）。
      this.applyHttpCacheRetention(true);
      // 上游 `ReadAloud.play(context, fromReader = true)`：先从阅读页抓一份快照
      // （`ReadAloudBookSession.captureReader()`），再 `playRequest` → `bookSession.adopt(request)`。
      // 本地阅读页把环境与页快照写在两个静态壳里，`captureReader()` 读它们；
      // 上游 `captureReader()` 顺手带上 `ReadBook.book` / `ReadBook.bookSource`，
      // 本地壳里没有书对象，所以在这里补齐（书与书源只有页面知道）。
      const captured: ReadAloudSessionSnapshot =
        ReadAloudBookSession.captureReader() ?? defaultReadAloudSessionSnapshot();
      const request: ReadAloudSessionSnapshot = {
        book: this.selectedBook,
        bookSource: this.readerBookSource(),
        chapterIndex: this.selectedBook.chapterIndex ??
          appContainer().book.cachedChapterTitles(this.selectedBook).indexOf(this.selectedChapter),
        chapterPosition: startPosition >= 0 ? startPosition : 0,
        input: captured.input,
        pagination: captured.pagination,
        environment: captured.environment,
        generation: captured.generation,
        titleMode: captured.titleMode,
        paragraphIndent: captured.paragraphIndent,
        textFullJustify: captured.textFullJustify,
        styleName: captured.styleName,
        headerExtent: captured.headerExtent,
        footerExtent: captured.footerExtent
      };
      ReadAloudBookSession.adopt(request);
      await this.runAloudChapter(context, settings, startPosition);
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? `朗读启动失败：${error.message}` : '朗读启动失败');
    }
  }

  /**
   * 念当前章：切段 → cue 路由 → 载入 → 播放 → 起长时任务与 AVSession。
   *
   * 首章与「章末自动续章」共用同一条路径——上游 `BaseReadAloudService.kt:1818-1824
   * nextChapter()` 的 `switchChapter(index, true)` 最终也回到 `newReadAloud`，
   * 续章与首章在服务侧没有第二套实现。
   */
  private async runAloudChapter(context: Context, settings: ReadAloudSettingsSnapshot,
    startPosition: number = -1): Promise<void> {
    try {
      const aloudBookUrl: string = this.selectedBook.contentPath ?? '';
      const aloudChapterIndex: number = this.selectedBook.chapterIndex ??
        appContainer().book.cachedChapterTitles(this.selectedBook).indexOf(this.selectedChapter);
      // 上游 `BaseReadAloudService.newReadAloud()` 起手三步：
      // ①`bookSession.syncReaderInput()` —— 阅读页正显示同一章时直接复用它排好的页表；
      // ②章号不一致则 `bookSession.selectChapter(index)`（上游 `switchChapter` 同款）；
      // ③`bookSession.prepareChapter()` —— 取正文、解析语义、按同一套排版参数重排一版页，
      //   把 `input` / `pagination` 写回会话状态，后续进度与时长都挂在这份状态上。
      // 阅读页不在前台时两个静态壳为空，`prepareChapter()` 抛「朗读分页环境未就绪」，
      // 与上游 `requireNotNull(request.environment)` 同口径。
      ReadAloudBookSession.syncReaderInput();
      if (ReadAloudBookSession.chapterIndex() !== aloudChapterIndex) {
        ReadAloudBookSession.selectChapter(aloudChapterIndex);
      }
      await ReadAloudBookSession.prepareChapter();
      const built = await ReadAloudUnits.build(context, {
        rawBody: this.readerContent,
        paragraphIndent: this.readerParagraphIndent,
        adaptSpecialStyle: this.readerAdaptSpecialStyle,
        contentSplitMode: settings.contentSplitMode,
        contentSplitSymbols: settings.contentSplitSymbols,
        multiRoleCast: settings.multiRoleCast,
        useMultiSpeaker: settings.useMultiSpeaker,
        speechAnalysisMode: settings.speechAnalysisMode,
        speechAnalysisReasoningLevel: settings.speechAnalysisReasoningLevel,
        bgmAssign: settings.bgmAssign,
        bookUrl: aloudBookUrl,
        chapterIndex: aloudChapterIndex
      });
      const body = built.body;
      const units: SpeechUnit[] = built.units;
      if (units.length === 0) {
        this.showUnavailableAction('本章没有可朗读的内容');
        return;
      }
      // cue 级引擎路由（上游 `HttpReadAloudService.kt:1700-1756 voiceForCue`）：
      // 每句按自己的音色决定走 HTTP 源 / 云引擎 / 系统 TTS，而不是整章一个引擎。
      // 装配点必须在 units 就绪之后、play() 之前，因为队列是按 SpeechUnit 逐句造的。
      await this.configureCueRouting(context, settings, aloudBookUrl, units);
      // 跨章音频预合成（上游 `HttpReadAloudService.kt:1094-1100 launchPreDownload`）：
      // 当前章已进播放通道后，在后台按 `audioPreDownloadNum` 往后预合成若干章。
      // 刻意不 await——上游是 `launch(Main)`，与当前章播放并行；阻塞在这里会让
      // 首句延迟到后面几章合成完才播。cancel 在停止朗读 / 换章处调用。
      const preCatalog: CueEngineCatalog | null = this.readAloudCueCatalog;
      if (preCatalog !== null) {
        ReadAloudPreSynthesizer.start(context, this.selectedBook, aloudChapterIndex, settings,
          preCatalog, this.readAloudEngineSelection)
          .catch((error: Error): void => {
            console.warn(`[PreSynthesis] 启动失败：${error.message}`);
          });
      }
      this.readAloudPlayer.setParagraphInterval(settings.ttsParagraphInterval);
      this.readAloudPlayer.onSpanChange = (span: ReadAloudSpan): void => {
        this.readAloudSpan = span;
        // 配乐轨跟着朗读位置走（上游 `BaseReadAloudService.kt:810-816`：
        // `updateReadAloudProgressSnapshot(progress)` → `syncBgmToProgress`）。
        // 挂在这里而不是 onUnitAdvance：`emitSpan` 是「进入新段、马上要发声」的权威上报点，
        // 手动跳句/续章都经过它，位置坐标就是 `unit.start`。
        this.syncReadAloudBgmAt(span.start);
        // 上游 `BaseReadAloudService.upTtsProgress(progress)`：
        // `bookSession.upReadTime()` → `bookSession.updateProgress(newProgress, expectedChapterIndex = currentChapterIndex)`。
        // 会话内部自己按 1 秒节流、并在阅读器前台时让位给阅读器存盘，这里只负责喂位置。
        if (span.start >= 0) {
          ReadAloudBookSession.upReadTime();
          ReadAloudBookSession.updateProgress(span.start);
          // 上游 `BaseReadAloudService.kt:811`：`upTtsProgress(progress)` 末尾
          // `postEvent(EventBus.TTS_PROGRESS, progress)`，载荷是章内字符位置。
          // 接收方 `ReadBookViewModel.kt:1886-1889` 用 sticky 订阅，晚挂的界面也能拿到当前位置；
          // 本地 `EventBus.postSticky` 是同语义（见 `help/event/EventBusChannel.ets:93`）。
          EventBus.postSticky(TTS_PROGRESS, span.start);
        }
      };
      // 批5：状态/句序回调同步给面板（单例播放器，回调每次启动重设）。
      this.readAloudPlayer.onStateChange = (state: ReadAloudState): void => {
        this.aloudStateNum = state;
        ReadAloudBackgroundTask.updateState(state);
        // 配乐轨跟着朗读的三态走。这是所有 play/pause/stop 路径的汇聚点
        // （控制条、来电打断、拔耳机、定时器、续章都最终落到 SystemTtsPlayer 的
        // 三个方法上，它们各自 emitState 一次），所以在这里接一次就等价于上游
        // `BaseReadAloudService.kt:729 play() → readAloudBgm.resume()`、
        // `:751 pauseReadAloud() → pause()`、`:442 stopReadAloudService() → pause()`。
        if (state === ReadAloudState.PLAYING) {
          this.resumeReadAloudBgm();
          // 上游 `BaseReadAloudService.play()` / `resumeReadAloudInternal()` 都在起播后
          // 调一次 `bookSession.upReadTime()`，让朗读时长从这一刻开始计。
          ReadAloudBookSession.upReadTime();
        } else {
          this.pauseReadAloudBgm();
          // 上游 `BaseReadAloudService.pauseReadAloud(abandonFocus = true)` 的落盘序列：
          // `upReadTime()` → `updateProgress(forceSave = true)` → `uploadProgress()` → `finishReadTime()`。
          // 暂停是「用户离开了」的强信号，所以强制落盘并结算时长，不等 1 秒节流。
          ReadAloudBookSession.upReadTime();
          ReadAloudBookSession.updateProgress(this.readAloudSpan.start, true);
          ReadAloudBookSession.uploadProgress();
          ReadAloudBookSession.finishReadTime();
        }
        if (state === ReadAloudState.IDLE) {
          // 章末不再走 stop（见 `SystemTtsPlayer.advance`），所以这里的 IDLE 只剩两种来源：
          // ①用户/定时器主动停；②播放器异常自停。两种都该收掉长时任务与 AVSession。
          // 章末续章期间播放器不进 IDLE（`onChapterEnd` 里直接换队列），通知条不会闪断。
          ReadAloudBackgroundTask.end();
          this.readAloudActive = false;
        }
      };
      // 章末：对齐上游 `TTSReadAloudService.kt:725` / `:738`
      // `if (naturalCompletion) completeCurrentChapter() else nextChapter()`。
      this.readAloudPlayer.onChapterEnd = (): void => {
        console.info('[ReadAloud] chapter end, deciding completion');
        this.continueReadAloudAfterChapter().catch((error: Error): void => {
          console.warn(`[ReadAloud] 续章失败：${error.message}`);
          this.onAloudStop();
        });
      };
      this.readAloudPlayer.onUnitAdvance = (index: number): void => {
        console.info(`[ReadAloud] unit advance index=${index}`);
        this.aloudUnitIndex = index;
      };
      // 听书页当前句/下一句/正文列表：复用与高亮段同源的 onTextChange。
      this.readAloudPlayer.onTextChange = (current: string, next: string, index: number): void => {
        this.aloudCurrentText = current;
        this.aloudNextText = next;
        this.aloudUnitIndex = index;
      };
      // :111 划词朗读：带起点时定位到覆盖该位置的单元；否则从头念。
      let startIndex = 0;
      if (startPosition >= 0) {
        for (let i = 0; i < units.length; i++) {
          const unit = units[i];
          if (unit !== undefined && unit.end > startPosition) {
            startIndex = i;
            break;
          }
          startIndex = i;
        }
      }
      // 听书下载过的句子要在下载区按同名文件命中（上游 `speakFileForPlay` 先认下载区），
      // 文件名第一段是章名 md5、目录按书分，所以书标识与章名必须透传到合成层。
      this.readAloudPlayer.setBookContext(aloudBookUrl, this.selectedChapter);
      this.readAloudPlayer.load(units, startIndex);
      this.aloudTexts = this.readAloudPlayer.allUnitTexts();
      this.aloudUnitStarts = this.readAloudPlayer.unitStarts();
      this.aloudChapterLength = this.readAloudPlayer.chapterLength();
      this.aloudCurrentText = this.readAloudPlayer.unitText(startIndex);
      this.aloudNextText = this.readAloudPlayer.unitText(startIndex + 1);
      this.aloudUnitTotal = units.length;
      this.aloudUnitIndex = startIndex;
      // 背景配乐轨（上游 `BaseReadAloudService.kt:574-580`）：每章准备时把「段落位置→段序号」
      // 交给播放器，随后立刻按起点同步一次场景。`positionsToOrdinals` 与 `units` 用的是
      // 同一份 body 坐标（`ReadAloudUnits.build` 的 `built.body`），所以能直接对齐。
      const bgm = this.ensureReadAloudBgm(context);
      bgm.onChapter(aloudBookUrl, aloudChapterIndex, BgmSceneStore.positionsToOrdinals(body));
      this.syncReadAloudBgmAt(this.readAloudPlayer.unitStarts()[startIndex] ?? 0);
      this.readAloudPlayer.play();
      this.readAloudActive = true;
      this.aloudStateNum = ReadAloudState.PLAYING;
      this.scheduleAloudTimer();
      // 批7：控制条按键接到已有面板操作；先激活长时任务/AVSession 再写元数据。
      const handlers: ReadAloudControlHandlers = {
        // play/pause 分别接幂等的 play()/pause()，不用 toggle：
        // 控制条按"播放"时必须恢复播放，不能因为当前非 PLAYING 就误切换。
        onPlay: (): void => { this.readAloudPlayer.play(); },
        onPause: (): void => { this.readAloudPlayer.pause(); },
        onNext: (): void => { this.onAloudNext(); },
        onPrevious: (): void => { this.onAloudPrevious(); },
        onStop: (): void => { this.onAloudStop(); },
        // 拔耳机/断蓝牙即暂停，对齐上游 BaseReadAloudService.kt:292-299 的
        // ACTION_AUDIO_BECOMING_NOISY 分支。
        onAudioBecomingNoisy: (): void => { this.readAloudPlayer.pause(); }
      };
      ReadAloudBackgroundTask.setControlHandlers(handlers);
      await ReadAloudBackgroundTask.begin(context);
      ReadAloudBackgroundTask.updateMeta(this.selectedBook.title, this.selectedChapter);
      ReadAloudBackgroundTask.updateState(this.readAloudPlayer.state());
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? `朗读启动失败：${error.message}` : '朗读启动失败');
    }
  }

  /**
   * 章末判定（上游 `BaseReadAloudService.kt:2092-2140 decideChapterCompletion`）。
   *
   * 三态语义与上游逐条对应：
   * - `stop`：章节档配额已耗尽，或分钟档装了「念完本章再停」的臂标；
   * - `advance`：没有配额限制、也没装臂标，自动续下一章；
   * - `skip`：章号已被别处推进过（并发竞态），本次不做动作。
   *
   * 上游 `consumeChapter(chapters) = (chapters - 1).coerceAtLeast(0)`：每念完一章消耗一个配额。
   * 本地 `aloudChaptersRead` 同时被手动切章路径（`turnReadAloudChapter`）累加，两条路径共用
   * 一个计数，语义与上游「`chapterQuota` 只在 `completeCurrentChapter` 消耗」略有差别，
   * 但对外表现一致：配额用满就停。
   */
  private decideChapterCompletion(): string {
    if (this.aloudSettingsTimerExhausted()) {
      this.aloudFinishChapterArmed = false;
      return 'stop';
    }
    if (this.aloudFinishChapterArmed) {
      // 上游 `finishChapterAtIndex == finishedChapterIndex` → STOP，并清臂标。
      this.aloudFinishChapterArmed = false;
      return 'stop';
    }
    return 'advance';
  }

  /** 章节档配额是否已用完（上游 `PlaybackTimer.consumeChapter` 的等价判定）。 */
  private aloudSettingsTimerExhausted(): boolean {
    const settings = this.readAloudSettings;
    if (settings.timerMode !== 'chapter' || settings.timerChapters <= 0) {
      return false;
    }
    return this.aloudChaptersRead + 1 >= settings.timerChapters;
  }

  /**
   * 章末自动续章（上游 `BaseReadAloudService.kt:1818-1824 nextChapter()`）。
   *
   * 上游：`clearFinishChapterFlag()` → `resumeReadAloudInternal()` → `switchChapter(chapterIndex + 1, true)`；
   * `switchChapter` 里章节不存在则 `stopReadAloudService()`。本地等价：越界即收尾停止，
   * 否则切到下一章再走一次 `runAloudChapter`（`begin()` 已幂等，AVSession 与长时任务不会重建）。
   */
  private async continueReadAloudAfterChapter(): Promise<void> {
    const decision: string = this.decideChapterCompletion();
    if (decision === 'stop' || decision === 'skip') {
      // STOP：上游 `requestStop()` + 写章末进度 + `stopSelf()`。本地收尾沿用 onAloudStop 的路径，
      // 阅读位置已由 onUnitAdvance/updateProgress 一路写在正文里，不需要再单独回写。
      this.onAloudStop();
      return;
    }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.onAloudStop();
      return;
    }
    const chapters: string[] = appContainer().book.cachedChapterTitles(this.selectedBook);
    const currentIndex: number = this.selectedBook.chapterIndex ?? chapters.indexOf(this.selectedChapter);
    const targetIndex: number = currentIndex + 1;
    const targetTitle: string | undefined = chapters[targetIndex];
    if (currentIndex < 0 || targetTitle === undefined) {
      // 上游 `switchChapter`：`getChapter(bookUrl, index) == null` → `stopReadAloudService()`。
      this.onAloudStop();
      return;
    }
    this.aloudChaptersRead = this.aloudChaptersRead + 1;
    try {
      // 上游 `BaseReadAloudService.switchChapter(index, true)`：换章前先强制落盘本章进度，
      // 再 `bookSession.selectChapter(index)`，最后 `newReadAloud(play = true, ...)`。
      ReadAloudBookSession.updateProgress(this.readAloudSpan.start, true);
      ReadAloudBookSession.selectChapter(targetIndex);
      await this.selectChapter(targetTitle, targetIndex, 0);
      await this.runAloudChapter(context, this.readAloudSettings, -1);
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? `续读下一章失败：${error.message}` : '续读下一章失败');
      this.onAloudStop();
    }
  }

  // ---- 批5：朗读面板操作，全部作用于批3的 SystemTtsPlayer 单例 ----
  private clearAloudTimer(): void {
    if (this.readAloudTimerId >= 0) {
      clearTimeout(this.readAloudTimerId);
      this.readAloudTimerId = -1;
    }
    this.clearAloudDsTimer();
  }

  /** 清掉逐分钟倒计时（上游 `doDs()` 里 `dsJob?.cancel()`）。 */
  private clearAloudDsTimer(): void {
    if (this.aloudDsTimerId >= 0) {
      clearInterval(this.aloudDsTimerId);
      this.aloudDsTimerId = -1;
    }
  }

  /**
   * 朗读时的背景音乐轨：起手时建、退出朗读页时收。
   *
   * 上游是服务里的 `by lazy { ReadAloudBgmPlayer(applicationContext) }`——服务活多久它就活多久。
   * 本地没有常驻朗读服务，等价物是「这一轮朗读期间」。所以建在 runAloudChapter（每章重建
   * 不划算，改为已存在就复用），收在退出阅读页与停止朗读两处。
   */
  private ensureReadAloudBgm(context: Context): ReadAloudBgmPlayer {
    if (this.readAloudBgm === null) {
      this.readAloudBgm = new ReadAloudBgmPlayer(context);
    }
    return this.readAloudBgm;
  }

  /** 配乐暂停（上游 `readAloudBgm.pause()`）：停朗读、被来电打断、`bgmAssign` 关掉都走这里。 */
  private pauseReadAloudBgm(): void {
    if (this.readAloudBgm !== null) {
      this.readAloudBgm.pause();
    }
  }

  /** 配乐续播（上游 `readAloudBgm.resume()`）：与朗读的 play 一一对应。 */
  private resumeReadAloudBgm(): void {
    if (this.readAloudBgm !== null) {
      this.readAloudBgm.resume();
    }
  }

  /** 配乐彻底收掉（上游 `readAloudBgm.release()`）：只在销毁时调，之后不能再 syncTo。 */
  private releaseReadAloudBgm(): void {
    if (this.readAloudBgm !== null) {
      this.readAloudBgm.release();
      this.readAloudBgm = null;
    }
  }

  /**
   * 把配乐轨同步到当前朗读位置（上游 `BaseReadAloudService.kt:867 syncBgmToProgress`）。
   *
   * 两条上游语义必须照抄：
   *  ① `bgmAssign` 关掉时不是「不动」，而是 `pause()`——关掉开关要立刻静下来；
   *  ② 每次进度推进都调（上游 `:884` 在 `updateReadAloudProgressSnapshot` 里），
   *     重复位置由 `syncTo` 自己的 `lastPosition/lastOnTitle` 去重挡掉，回退路径不调。
   *
   * `chapterPosition` 是含标记的 body 绝对坐标，与 `BgmSceneStore.positionsToOrdinals`
   * 用的是同一套坐标（上游 `input.source.semanticContent` 同源）。
   */
  private syncReadAloudBgmAt(chapterPosition: number): void {
    if (this.readAloudBgm === null) {
      return;
    }
    // 上游 `updateReadAloudProgressSnapshot` 收的 progress 是 `coerceAtLeast(0)`，
    // 不会拿 -1 去 sync。本地 `stop()` 会先 `clearSpan()` 再 `emitState()`，于是
    // `onSpanChange` 会带着 `start = -1` 进来——这一路必须挡掉：停朗读的配乐收尾
    // 由 `onStateChange(IDLE) → pause()` 负责（上游 `:442`），不能在这里当成
    // 「场景变空」去触发一次 900ms 淡出，否则两种收尾会互相打断。
    if (chapterPosition < 0) {
      return;
    }
    if (!this.readAloudSettings.bgmAssign) {
      this.readAloudBgm.pause();
      return;
    }
    // 上游 `isChapterTitleAt(nowSpeak)`：本地朗读队列不含章节标题（`rawBody` 只有正文），
    // 恒为 false；标题段的静音由 `BgmSceneStore` 的 ordinal 映射天然覆盖。
    this.readAloudBgm.syncTo(chapterPosition, false);
  }

  /**
   * 时长档定时。上游 BaseReadAloudService.kt:1236-1275 doDs()：到点时若
   * `finishCurrentChapterAfterTimer` 为真，只把 `finishChapterAtIndex` 装成当前章，
   * 不立刻停，等这一章读完再停；否则立刻 stop。
   * 本地朗读到章末即自然结束（不自动续章），所以装臂等价于「到点不再停、让它念完本章」。
   */
  private scheduleAloudTimer(): void {
    this.clearAloudTimer();
    this.aloudFinishChapterArmed = false;
    const s = this.readAloudSettings;
    if (s.timerMode === 'minute' && s.ttsTimer > 0) {
      // 上游 `BaseReadAloudService.kt:1236-1275 doDs()` 逐项：
      // ① `sessionStore.updateTimer(timeMinute)` ② `postEvent(READ_ALOUD_DS, timeMinute)`
      // ③ `upReadAloudNotification()` ④ 取消旧 job ⑤ 每 60 秒醒一次，**只在 `!pause` 时递减**，
      // 到 0 时若 `finishCurrentChapterAfterTimer` 为真就装臂标（等本章读完再停），否则立刻停。
      this.aloudDsMinutes = s.ttsTimer;
      ReadAloudSessionStore.updateTimer(this.aloudDsMinutes);
      EventBus.post(READ_ALOUD_DS, this.aloudDsMinutes);
      this.aloudDsTimerId = setInterval((): void => {
        if (this.aloudDsMinutes <= 0) {
          this.clearAloudDsTimer();
          return;
        }
        // 上游 `if (!pause) { timeMinute--; ... }` —— 暂停期间不递减。
        if (this.readAloudPlayer.state() === ReadAloudState.PLAYING) {
          this.aloudDsMinutes -= 1;
          if (this.aloudDsMinutes === 0 && s.finishCurrentChapterAfterTimer) {
            // 上游 `finishChapterAtIndex = currentChapterIndex`：到点只装臂标，
            // 等 `completeCurrentChapter()` 念完本章时再按 `decideChapterCompletion` 收尾。
            this.aloudFinishChapterArmed = true;
          }
          ReadAloudSessionStore.updateTimer(this.aloudDsMinutes);
          EventBus.post(READ_ALOUD_DS, this.aloudDsMinutes);
          if (this.aloudDsMinutes === 0 && !s.finishCurrentChapterAfterTimer) {
            this.clearAloudDsTimer();
            this.readAloudPlayer.stop();
            ReadAloudBackgroundTask.end();
            this.readAloudActive = false;
            this.aloudStateNum = ReadAloudState.IDLE;
          }
        }
      }, 60 * 1000);
    }
  }

  private onAloudPrevious(): void {
    // 已在第一个单元：previous() 返回 false，不动作也不弹提示（任务书 5.2）。
    this.readAloudPlayer.previous();
  }

  private onAloudPauseToggle(): void {
    if (this.readAloudPlayer.state() === ReadAloudState.PLAYING) {
      this.readAloudPlayer.pause();
      return;
    }
    // 上游 ReadBookController.kt:2667-2668：
    // `val restartFromVisibleStart = pageChanged && readAloudFromComposeVisibleStart()`。
    // 暂停期间翻过页，继续时改从可见首行重起，而不是接着念旧位置。
    const restartFromVisibleStart = this.readerPageChangedSinceAloudPause;
    this.readerPageChangedSinceAloudPause = false;
    if (restartFromVisibleStart) {
      const visibleStart = this.resolveVisibleReadAloudStart();
      if (visibleStart >= 0) {
        void this.toggleReadAloud(visibleStart);
        return;
      }
    }
    this.readAloudPlayer.play();
  }

  /**
   * 「屏幕第一行正文」的原文坐标；拿不到或章号对不上返回 -1。
   * 对齐上游 `readAloudFromComposeVisibleStart()`（ReadBookController.kt:2646-2656）：
   * provider 为空、或 `position.chapterIndex != ReadBook.durChapterIndex` 时都算失败。
   */
  private resolveVisibleReadAloudStart(): number {
    const provider = this.visibleBodyTextProvider;
    if (provider === undefined) {
      return -1;
    }
    const position = provider();
    if (position === undefined) {
      return -1;
    }
    const currentChapter: number = this.selectedBook.chapterIndex ??
      appContainer().book.cachedChapterTitles(this.selectedBook).indexOf(this.selectedChapter);
    if (position.chapterIndex !== currentChapter) {
      return -1;
    }
    return position.chapterPosition;
  }

  private onAloudStop(): void {
    ReadAloudPreSynthesizer.cancel();
    this.readAloudPlayer.stop();
    ReadAloudBackgroundTask.end();
    ReadAloudPlatformHooks.release().catch((_error: Error): void => {});
    // 上游 `BaseReadAloudService.onDestroy()` 的收尾序列：
    // `upReadTime()` → `updateProgress(forceSave = true)` → `uploadProgress()` → `finishReadTime()`。
    // 停止是会话终点，必须先结算再复位，否则这一段的进度与时长都丢了。
    ReadAloudBookSession.upReadTime();
    ReadAloudBookSession.updateProgress(this.readAloudSpan.start, true);
    ReadAloudBookSession.uploadProgress();
    ReadAloudBookSession.finishReadTime();
    this.readAloudActive = false;
    this.aloudStateNum = ReadAloudState.IDLE;
    this.clearAloudTimer();
    this.returnToReaderMenu();
  }

  private onAloudNext(): void {
    if (!this.readAloudPlayer.next()) {
      this.showUnavailableAction('已是本章最后一句');
    }
  }

  /** 换章：停当前朗读 → 换章载入新正文 → 恢复朗读（章节档计时在此累计）。 */
  private async turnReadAloudChapter(delta: number): Promise<void> {
    this.clearAloudTimer();
    ReadAloudPreSynthesizer.cancel();
    this.readAloudPlayer.stop();
    ReadAloudBackgroundTask.end();
    this.readAloudActive = false;
    this.showAloudConfig = false;
    const s = this.readAloudSettings;
    if (s.timerMode === 'chapter' && s.timerChapters > 0) {
      this.aloudChaptersRead++;
      if (this.aloudChaptersRead >= s.timerChapters) { return; }
    }
    const chapters = appContainer().book.cachedChapterTitles(this.selectedBook);
    const currentIndex = this.selectedBook.chapterIndex ?? chapters.indexOf(this.selectedChapter);
    const targetIndex = currentIndex + delta;
    const targetTitle = chapters[targetIndex];
    if (targetTitle === undefined) {
      this.showUnavailableAction(delta < 0 ? '没有上一章' : '没有下一章');
      return;
    }
    await this.selectChapter(targetTitle, targetIndex, delta < 0 ? 100 : 0);
    // 上游 `BaseReadAloudService.switchChapter(index, play)`：换章前先把本章进度强制落盘
    // （`updateProgress(currentProgress, forceSave = true)`），再 `bookSession.selectChapter(index)`，
    // 然后才 `newReadAloud`。不先落盘的话，本章最后一段位置会被下一章覆盖掉。
    ReadAloudBookSession.updateProgress(this.readAloudSpan.start, true);
    ReadAloudBookSession.selectChapter(targetIndex);
    this.toggleReadAloud();
  }

  private async onAloudRateChange(rate: number): Promise<void> {
    // 上游 ReadAloudDelegate.kt:520 落库前 coerceIn(0, 80)，本地同样钳一次，防止越界值进偏好。
    const clamped = coerceReadAloudSpeed(rate);
    const updated = copyReadAloudSettings(this.readAloudSettings);
    updated.ttsSpeechRate = clamped;
    this.readAloudSettings = updated;
    const context = this.getUIContext().getHostContext();
    if (context !== undefined) { await appContainer().readAloudSettings.save(context, updated); }
    // HTTP 源下 setPlaybackRate 真生效——正在播放则即时改 AVPlayer 倍率；系统 TTS 无此 API。
    if (this.readAloudPlayer.isHttpMode() && this.readAloudActive) {
      HttpTtsPlayer.getInstance().applyRate(clamped);
    }
  }

  /** 跟随系统语速（上游 flow_sys）：写偏好 + HTTP 模式按 1.0x/设置值重新应用。 */
  private async onAloudFollowSysChange(follow: boolean): Promise<void> {
    const updated = copyReadAloudSettings(this.readAloudSettings);
    updated.ttsFollowSys = follow;
    this.readAloudSettings = updated;
    const context = this.getUIContext().getHostContext();
    if (context !== undefined) { await appContainer().readAloudSettings.save(context, updated); }
    if (this.readAloudPlayer.isHttpMode() && this.readAloudActive) {
      HttpTtsPlayer.getInstance().applyRate(follow ? 5 : this.readAloudSettings.ttsSpeechRate);
    }
  }

  /** 切后台：退出阅读页但保留朗读（上游 CloseReadBook(keepReadAloud=true)）。 */
  private async goReadAloudBackground(): Promise<void> {
    await this.stopReaderSession();
    this.route = AppRoute.BOOKSHELF;
  }

  private async onAloudTimerChange(mode: string, minutes: number, chapters: number,
    finishAfterChapter: boolean): Promise<void> {
    const updated = copyReadAloudSettings(this.readAloudSettings);
    updated.timerMode = mode;
    updated.ttsTimer = minutes;
    updated.timerChapters = chapters;
    updated.finishCurrentChapterAfterTimer = finishAfterChapter;
    this.readAloudSettings = updated;
    const context = this.getUIContext().getHostContext();
    if (context !== undefined) { await appContainer().readAloudSettings.save(context, updated); }
    this.scheduleAloudTimer();
  }

  // ---- 听书页（player）回调：全部作用于批3的 SystemTtsPlayer 单例 ----
  /** 胶囊展开态点封面 → 打开听书界面（上游 onOpenPlayer / OverlayBus.request）。 */
  private openReadAloudPlayer(): void {
    this.aloudVoiceName = this.voiceNameFor(this.currentVoicePerson);
    // 批9b：播放器背景档取设置（上游 readAloudPlayerBgMode）。
    this.playerBgMode = this.readAloudSettings.playerBgMode;
    this.showReadAloudPlayer = true;
    this.readAloudPlayerOpen = true;
  }

  private closeReadAloudPlayer(): void {
    // 先让宿主跑收起动画，动画结束（onCollapsed）再撤挂载。
    this.readAloudPlayerOpen = false;
  }

  /** 听书页切换背景档 → 写回 readAloudPlayerBgMode 偏好（上游同键）。 */
  private async onPlayerBgModeChange(mode: number): Promise<void> {
    this.playerBgMode = mode;
    const updated = copyReadAloudSettings(this.readAloudSettings);
    updated.playerBgMode = mode;
    this.readAloudSettings = updated;
    const context = this.getUIContext().getHostContext();
    if (context !== undefined) { await appContainer().readAloudSettings.save(context, updated); }
  }

  private voiceNameFor(person: number): string {
    if (person === 21) { return '凌飞哲'; }
    if (person === 8) { return '英语人声'; }
    return '聆小珊';
  }

  /**
   * 系统 TTS 的音色行。
   *
   * 上游系统音色由 `TTSReadAloudService` 从平台引擎枚举后写进 `read_aloud_voices`
   * （`engineType = system`、`engineId` 是引擎包名、`speakerId` 是音色名）。
   * 本地 SDK 的 `TextToSpeechEngine` 没有枚举人声的 API，只有 createEngine 的 person 值，
   * 因此这里固定三条与 `setVoicePerson` 取值一一对应，字段形态与上游一致
   * （speakerId 承载 person 的十进制串），让分组与选中判定走同一套纯函数。
   */
  private systemVoiceRows(): ReadAloudVoice[] {
    const people: number[] = [13, 21, 8];
    const rows: ReadAloudVoice[] = [];
    people.forEach((person: number): void => {
      rows.push({
        id: `system::${person}`,
        engineType: READ_ALOUD_VOICE_ENGINE_SYSTEM,
        engineId: '',
        speakerId: String(person),
        displayName: this.voiceNameFor(person),
        traitsJson: '[]',
        emotionCatalogJson: '[]',
        managedBy: 'user',
        enabled: true, available: true, excluded: false, revision: 0,
        createdAt: 0, updatedAt: 0
      });
    });
    return rows;
  }

  /**
   * 听书页音色面板的两级目录（引擎 → 音色）。
   *
   * 上游 `ReadAloudPlayerCoordinator.kt:442-476 mapVoiceItems` 把系统、HTTP、云端三类
   * 音色放在同一张 `read_aloud_voices` 表里统一过滤分组；本地系统音色不在表里
   * （见 `systemVoiceRows`），所以先拼接再交给同一个纯函数分组。
   */
  private playerVoiceGroups(): ReadAloudVoiceGroupUi[] {
    const merged: ReadAloudVoice[] = this.systemVoiceRows();
    appContainer().readAloudVoice.getAll().forEach((voice: ReadAloudVoice): void => {
      merged.push(voice);
    });
    return groupReadAloudVoices(merged, undefined, this.readAloudEngineSelection, this.currentVoicePerson);
  }

  /**
   * 音色切换，对齐上游 `ReadAloudPlayerCoordinator.kt:380-442 selectVoice(voiceId)`：
   * 按音色所属引擎改写当前朗读实现（本地落在 `readAloudEngineSelection`），
   * 重建后正在播就续播。
   *
   * 本地系统 TTS 没有引擎包名，person 才是 createEngine 的入参，因此系统音色走
   * `setVoicePerson`；云/HTTP 音色按 `engineType` 写选择并把 person 复位成 0。
   */
  private async onPlayerSelectVoice(person: number, voiceId: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    const voice = appContainer().readAloudVoice.getAll().find((item: ReadAloudVoice): boolean =>
      item.id === voiceId);
    if (voice === undefined) {
      // 系统音色（不在 read_aloud_voices 表里）：写系统引擎 + person。
      this.currentVoicePerson = person;
      this.aloudVoiceName = this.voiceNameFor(person);
      this.readAloudPlayer.setVoicePerson(person);
      if (context !== undefined) {
        this.readAloudEngineSelection = {
          engineType: READ_ALOUD_VOICE_ENGINE_SYSTEM, engineId: '',
          speakerId: '', displayName: '系统 TTS'
        };
        await appContainer().readAloudEngineSelection.save(context, this.readAloudEngineSelection);
      }
      if (this.readAloudActive) { this.readAloudPlayer.play(); }
      return;
    }
    // 云 / HTTP 音色：写对应引擎选择，person 归零（非系统 TTS）。
    this.currentVoicePerson = 0;
    this.aloudVoiceName = voice.displayName.length > 0 ? voice.displayName : voice.speakerId;
    this.readAloudEngineSelection = {
      engineType: voice.engineType,
      engineId: voice.engineId,
      speakerId: voice.engineType === READ_ALOUD_VOICE_ENGINE_CLOUD ? voice.speakerId : '',
      displayName: this.aloudVoiceName
    };
    if (context !== undefined) {
      await appContainer().readAloudEngineSelection.save(context, this.readAloudEngineSelection);
      await this.configureHttpSource(context, this.readAloudSettings.ttsSpeechRate);
    }
    if (this.readAloudActive) { this.readAloudPlayer.play(); }
  }

  /** 进度条/正文点选：跳到指定句，当前句则不重复 seek（避免拖动抖动重建引擎）。 */
  /** 听书页目录行：对齐上游 PlayerChapterUi(index, title, isVolume, tocLevel)。 */
  private playerChapterRows(): PlayerChapterRow[] {
    const rows: PlayerChapterRow[] = [];
    const chapters = appContainer().book.cachedChapters(this.selectedBook);
    for (const chapter of chapters) {
      rows.push({ index: chapter.index, title: chapter.title, isVolume: chapter.isVolume, tocLevel: chapter.tocLevel });
    }
    return rows;
  }

  /**
   * 听书页底栏进度条：上游按章内字符位置 seek（ReadAloudPlayerScreen.kt:230-240 的 SeekTo(chapterPosition)）。
   * 本地按「该字符位置落在第几句」换算成句序再 seek，落在同一句内即为同一朗读起点。
   */
  private onPlayerSeekPosition(position: number): void {
    const starts = this.aloudUnitStarts;
    if (starts.length === 0) { return; }
    let target = 0;
    for (let i = 0; i < starts.length; i++) {
      const start = starts[i];
      if (start !== undefined && start > position) { break; }
      target = i;
    }
    this.onPlayerSeek(target);
  }

  private onPlayerSeek(index: number): void {
    if (index === this.readAloudPlayer.currentIndex()) { return; }
    this.readAloudPlayer.seekTo(index);
  }

  /** 目录选章：按绝对章序换算成相对 delta，复用已有的换章链路。 */
  private onPlayerSelectChapter(index: number): void {
    const chapters = appContainer().book.cachedChapterTitles(this.selectedBook);
    const current = this.selectedBook.chapterIndex ?? chapters.indexOf(this.selectedChapter);
    if (index === current) { return; }
    this.turnReadAloudChapter(index - current);
  }

  /** 切经典：收起听书浮层，回到已有经典朗读面板。 */
  private onPlayerSwitchToClassic(): void {
    this.showReadAloudPlayer = false;
    this.openReadAloudSettings();
  }

  /** 听书页设置按钮：先载偏好再开三开关面板（不切路由，浮层上直接叠）。 */
  private async openPlayerConfig(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context !== undefined) {
      this.readAloudSettings = await appContainer().readAloudSettings.load(context);
    }
    this.showAloudConfig = true;
  }

  /** 批6：胶囊位置复位 —— 偏好 X/Y 归零并落盘。 */
  private async onCapsuleResetPosition(): Promise<void> {
    const updated = copyReadAloudSettings(this.readAloudSettings);
    updated.capsuleOffsetX = 0;
    updated.capsuleOffsetY = 0;
    this.readAloudSettings = updated;
    const context = this.getUIContext().getHostContext();
    if (context !== undefined) { await appContainer().readAloudSettings.save(context, updated); }
  }

  private async onAloudSettingsChange(settings: ReadAloudSettingsSnapshot): Promise<void> {
    const previousBgmAssign: boolean = this.readAloudSettings.bgmAssign;
    this.readAloudSettings = settings;
    this.readAloudPlayer.setParagraphInterval(settings.ttsParagraphInterval);
    this.readAloudPlayer.setPreSynthesisConcurrency(settings.preSynthesisConcurrency);
    // 背景音乐分配开关只影响配乐轨与胶囊，不需要重启朗读（上游
    // `ReadAloudDelegate.kt:597-610 setBgmAssign` 注释原话：「同样不需要重启朗读服务」）。
    // 但本地配乐轨的 `paused` 只有 `resume()` 能清，`syncTo` 不碰它——所以开关
    // 从关到开时若不主动恢复，配乐会永久停在暂停态（位置不再变化时 `syncTo` 也不会重算）。
    // 开启后立刻按当前朗读位置重算一次场景：关的这段时间里用户可能已经换了段。
    if (settings.bgmAssign !== previousBgmAssign && this.readAloudBgm !== null) {
      if (settings.bgmAssign) {
        if (this.aloudStateNum === ReadAloudState.PLAYING) {
          this.resumeReadAloudBgm();
          this.syncReadAloudBgmAt(this.readAloudSpan.start);
        }
      } else {
        this.pauseReadAloudBgm();
      }
    }
    const context = this.getUIContext().getHostContext();
    if (context !== undefined) { await appContainer().readAloudSettings.save(context, settings); }
  }

  private async updateReadingProgress(
    chapterProgress: number,
    chapterPosition: number,
    androidCoordinate: boolean = false
  ): Promise<void> {
    const chapterTitles = appContainer().book.cachedChapterTitles(this.selectedBook);
    const effectiveTitles = chapterTitles.length > 0 ? chapterTitles : [this.selectedChapter];
    const chapterIndex = Math.max(0, Math.min(effectiveTitles.length - 1,
      this.selectedBook.chapterIndex ?? effectiveTitles.indexOf(this.selectedChapter)));
    const chapterCount = Math.max(1, effectiveTitles.length);
    const safeChapterProgress = Math.max(0, Math.min(100, chapterProgress));
    const updatedBook: Book = appContainer().book.copyBook(this.selectedBook);
    updatedBook.chapterIndex = chapterIndex;
    updatedBook.chapterProgress = safeChapterProgress;
    updatedBook.lastChapter = this.selectedChapter;
    updatedBook.progress = (chapterIndex + safeChapterProgress / 100) / chapterCount * 100;
    // 阅读位置只有一套语义：durChapterPos 一律存字符坐标，渲染前才换算。
    // 旧的 readerPositionVersion 已随迁移删除，位置类型不再区分。
    updatedBook.androidCharacterPosition = Math.max(0, Math.trunc(chapterPosition));
    // 保存阅读进度就是「刚读过」，用来驱动书架的按最近列表 / 综合排序。
    updatedBook.durChapterTime = Date.now();
    this.selectedBook = updatedBook;
    this.books = this.books.map((book: Book) => book.id === updatedBook.id ? updatedBook : book);
    if (this.selectedBook.contentPath === undefined) {
      return;
    }
    const context = this.getUIContext().getHostContext();
    if (context !== undefined) {
      const importedBooks = this.books.filter((book: Book) => appContainer().book.isPersistableBook(book));
      try {
        await appContainer().book.saveImportedBooks(context, importedBooks);
      } catch (_) {
        this.showUnavailableAction('阅读进度保存失败，重新打开后可能回到上次位置');
      }
    }
  }
  private async setReaderImageStyle(imageStyle: string): Promise<void> {
    // 上游 `ReaderImageLayoutMode`（`ReaderChapterBlockMeasurer.kt:44`）五档，
    // 菜单侧另有 LEFT / RIGHT 只走书级配置（`LegacyReaderChapterPaginator.kt:154-159`）。
    const allowedStyles: string[] = ['DEFAULT', 'FULL', 'TEXT', 'SINGLE', 'STANDALONE', 'LEFT', 'RIGHT'];
    if (!allowedStyles.includes(imageStyle) || this.selectedBook.imageStyle === imageStyle) { return; }
    const updatedBook: Book = appContainer().book.copyBook(this.selectedBook);
    updatedBook.imageStyle = imageStyle;
    this.selectedBook = updatedBook;
    this.books = this.books.map((book: Book) => book.id === updatedBook.id ? updatedBook : book);
    const context = this.getUIContext().getHostContext();
    if (context === undefined || !appContainer().book.isPersistableBook(updatedBook)) { return; }
    try {
      await appContainer().book.saveImportedBooks(context,
        this.books.filter((book: Book) => appContainer().book.isPersistableBook(book)));
    } catch (_) {
      this.showUnavailableAction('图片样式保存失败，重新打开后可能恢复默认样式');
    }
  }

  private async setReaderPageAnim(anim: number): Promise<void> {
    // -1 = 显式「默认」档（回落全局），0..5 = 本书显式动画，与上游 Book.config.pageAnim 同值。
    const value = Math.max(-1, Math.min(5, Math.round(anim)));
    if (this.selectedBook.pageAnim === value) { return; }
    const updatedBook: Book = appContainer().book.copyBook(this.selectedBook);
    updatedBook.pageAnim = value;
    this.selectedBook = updatedBook;
    this.books = this.books.map((book: Book) => book.id === updatedBook.id ? updatedBook : book);
    const context = this.getUIContext().getHostContext();
    if (context === undefined || !appContainer().book.isPersistableBook(updatedBook)) { return; }
    try {
      await appContainer().book.saveImportedBooks(context,
        this.books.filter((book: Book) => appContainer().book.isPersistableBook(book)));
    } catch (_) {
      this.showUnavailableAction('翻页动画保存失败，重新打开后可能恢复默认动画');
    }
  }

  /**
   * 模拟追读四项一次落库。startChapter / dailyChapters 夹到 >=0 的整数（上游 Int 无上限），
   * startDate 非空必须是 yyyy-MM-dd，否则提示且不落库。
   */
  private async setReaderSimulatedReading(enabled: boolean, startDate: string,
    startChapter: number, dailyChapters: number): Promise<void> {
    const date = startDate.trim();
    if (date.length > 0 && !/^\d{4}-\d{2}-\d{2}$/.test(date)) {
      this.showUnavailableAction('开始日格式应为 yyyy-MM-dd，例如 2026-11-01');
      return;
    }
    const startCh = Math.max(0, Math.round(startChapter));
    const daily = Math.max(0, Math.round(dailyChapters));
    const updatedBook: Book = appContainer().book.copyBook(this.selectedBook);
    updatedBook.readSimulating = enabled;
    updatedBook.startDate = date.length > 0 ? date : undefined;
    updatedBook.startChapter = startCh;
    updatedBook.dailyChapters = daily;
    // 模拟追读开启后只允许读到解锁章：把当前章夹到可读范围并重载那一章正文，
    // 与上游 ReadBook.kt:1993-1994 一致（夹 durChapterIndex 后 loadContent）。
    // 只夹显示层 getChapterIndex() 会让「页表按章 N 排、正文仍是旧章」。
    const chapterTitles = appContainer().book.cachedChapterTitles(updatedBook);
    const realCount = chapterTitles.length;
    let clampedIndex = Math.max(0,
      updatedBook.chapterIndex ?? chapterTitles.indexOf(this.selectedChapter));
    let needReload = false;
    if (enabled && realCount > 0) {
      let daysPassed = 1;
      if (date.length >= 10) {
        const parts = date.split('-');
        const year = Number(parts[0]);
        const month = Number(parts[1]);
        const day = Number(parts[2]);
        if (Number.isInteger(year) && Number.isInteger(month) && Number.isInteger(day)) {
          // 拆年月日 + Date.UTC，与 ReaderPage.simulatedChapterCount 同口径，避开时区偏差。
          const startUtc = Date.UTC(year, month - 1, day);
          const now = new Date();
          const todayUtc = Date.UTC(now.getFullYear(), now.getMonth(), now.getDate());
          daysPassed = Math.max(1, Math.floor((todayUtc - startUtc) / 86400000) + 1);
        }
      }
      const unlock = Math.max(0, startCh + daysPassed * daily);
      const maxIndex = Math.max(0, Math.min(realCount, unlock) - 1);
      if (clampedIndex > maxIndex) {
        clampedIndex = maxIndex;
        needReload = true;
      }
    }
    const chapterTitle = chapterTitles[clampedIndex] ?? this.selectedChapter;
    let reloadedContent: string | undefined = undefined;
    if (needReload) {
      try {
        reloadedContent = await appContainer().book.readChapter(updatedBook, chapterTitle, clampedIndex);
      } catch (_) {
        // 重载失败不影响设置落库，下一次换章会按夹过的章号重取正文。
      }
      updatedBook.chapterIndex = clampedIndex;
      // 章号被夹走后章名必须同步：openBook 拿 lastChapter 当章名传给 readChapter
      // 并赋给 selectedChapter，漏了这里重启后会「正文已夹、标题还是旧章」。
      updatedBook.lastChapter = chapterTitle;
      updatedBook.chapterProgress = 0;
      updatedBook.androidCharacterPosition = 0;
      if (realCount > 0) { updatedBook.progress = clampedIndex / realCount * 100; }
    }
    const context = this.getUIContext().getHostContext();
    if (context === undefined || !appContainer().book.isPersistableBook(updatedBook)) { return; }
    this.selectedBook = updatedBook;
    this.books = this.books.map((book: Book) => book.id === updatedBook.id ? updatedBook : book);
    if (needReload) {
      this.selectedChapter = chapterTitle;
      if (reloadedContent !== undefined) { this.readerContent = reloadedContent; }
    }
    try {
      await appContainer().book.saveImportedBooks(context,
        this.books.filter((book: Book) => appContainer().book.isPersistableBook(book)));
    } catch (_) {
      this.showUnavailableAction('模拟追读保存失败，重新打开后可能恢复默认设置');
    }
  }

  private async setReaderReSegment(enabled: boolean): Promise<void> {
    if (this.selectedBook.reSegment === enabled || this.selectedBook.contentPath === undefined) { return; }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法保存重分段设置');
      return;
    }
    const updatedBook = appContainer().book.withReSegment(this.selectedBook, enabled);
    const chapterTitles = appContainer().book.cachedChapterTitles(updatedBook);
    const chapterIndex = Math.max(0, Math.min(Math.max(0, chapterTitles.length - 1),
      updatedBook.chapterIndex ?? chapterTitles.indexOf(this.selectedChapter)));
    const chapterTitle = chapterTitles[chapterIndex] ?? this.selectedChapter;
    let updatedContent: string;
    try {
      updatedContent = await appContainer().book.readChapter(updatedBook, chapterTitle, chapterIndex);
      this.replaceRules = appContainer().replaceRule.getAll();
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? `重新分段失败：${error.message}` : '重新分段失败');
      return;
    }
    const updatedBooks = this.books.map((book: Book) => book.id === updatedBook.id ? updatedBook : book);
    try {
      await appContainer().book.saveImportedBooks(context,
        updatedBooks.filter((book: Book) => appContainer().book.isPersistableBook(book)));
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '重分段设置保存失败');
      return;
    }
    this.selectedBook = updatedBook;
    this.books = updatedBooks;
    this.selectedChapter = chapterTitle;
    this.readerContent = updatedContent;
    this.showUnavailableAction(enabled ? '已开启重新分段' : '已关闭重新分段');
  }

  /** 按位切换 EPUB 正文净化开关；落 books.variable，重取正文让屏幕立即生效。 */
  private async setReaderDelTag(tag: number, enabled: boolean): Promise<void> {
    const current = (this.selectedBook.delTag ?? 0) & tag;
    if ((current !== 0) === enabled || this.selectedBook.contentPath === undefined) { return; }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法保存正文净化设置');
      return;
    }
    const updatedBook = appContainer().book.withDelTag(this.selectedBook, tag, enabled);
    const chapterTitles = appContainer().book.cachedChapterTitles(updatedBook);
    const chapterIndex = Math.max(0, Math.min(Math.max(0, chapterTitles.length - 1),
      updatedBook.chapterIndex ?? chapterTitles.indexOf(this.selectedChapter)));
    const chapterTitle = chapterTitles[chapterIndex] ?? this.selectedChapter;
    let updatedContent: string;
    try {
      updatedContent = await appContainer().book.readChapter(updatedBook, chapterTitle, chapterIndex);
      this.replaceRules = appContainer().replaceRule.getAll();
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? `正文净化失败：${error.message}` : '正文净化失败');
      return;
    }
    const updatedBooks = this.books.map((book: Book) => book.id === updatedBook.id ? updatedBook : book);
    try {
      await appContainer().book.saveImportedBooks(context,
        updatedBooks.filter((book: Book) => appContainer().book.isPersistableBook(book)));
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '正文净化设置保存失败');
      return;
    }
    this.selectedBook = updatedBook;
    this.books = updatedBooks;
    this.selectedChapter = chapterTitle;
    this.readerContent = updatedContent;
    this.showUnavailableAction(enabled ? '已开启正文净化' : '已关闭正文净化');
  }

  private async setReaderCharset(charset: string): Promise<void> {
    if (this.selectedBook.contentPath === undefined) {
      this.showUnavailableAction('备份只恢复了书目，缺少正文文件，无法设置字符集');
      return;
    }
    let updatedBook: Book;
    let updatedChapters: BookChapter[];
    let content: string;
    let chapterTitle: string;
    try {
      const converted = await appContainer().book.withCharset(this.selectedBook, charset, this.readerMaxLengthWithNoToc);
      updatedBook = converted.book;
      updatedChapters = converted.chapters;
      const titles = appContainer().book.cachedChapterTitles(updatedBook);
      const chapterIndex = Math.max(0, Math.min(Math.max(0, titles.length - 1), updatedBook.chapterIndex ?? 0));
      chapterTitle = titles[chapterIndex] ?? updatedBook.lastChapter;
      content = await appContainer().book.readChapter(updatedBook, chapterTitle);
      this.replaceRules = appContainer().replaceRule.getAll();
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? `字符集读取失败：${error.message}` : '无法使用该字符集读取本书');
      return;
    }
    const updatedBooks = this.books.map((book: Book) => book.id === updatedBook.id ? updatedBook : book);
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法保存字符集设置');
      return;
    }
    try {
      await appContainer().book.saveImportedBooks(context,
        updatedBooks.filter((book: Book) => appContainer().book.isPersistableBook(book)));
      // 换字符集会重算章节字节偏移，章节行必须跟着覆盖。
      if (updatedChapters.length > 0) {
        await appContainer().book.saveChapters(context, updatedBook.contentPath ?? '', updatedChapters);
      }
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? error.message : '字符集设置保存失败');
      return;
    }
    this.selectedBook = updatedBook;
    this.books = updatedBooks;
    this.selectedChapter = chapterTitle;
    this.readerContent = content;
  }

  private saveReaderAnchorBeforeChapterJump(targetChapterIndex: number): void {
    if (!this.readerReadingAnchorEnabled || !this.selectedBook.isLocal || this.selectedBook.contentPath === undefined) {
      return;
    }
    const chapterTitles = appContainer().book.cachedChapterTitles(this.selectedBook);
    const effectiveTitles = chapterTitles.length > 0 ? chapterTitles : [this.selectedChapter];
    const currentChapterIndex = this.selectedBook.chapterIndex ?? effectiveTitles.indexOf(this.selectedChapter);
    if (targetChapterIndex === currentChapterIndex) { return; }
    if (this.readerAnchorOriginBook === undefined) {
      this.readerAnchorOriginBook = this.selectedBook;
      this.readerAnchorOriginChapter = this.selectedChapter;
      this.readerAnchorJumpCount = 0;
    }
    this.readerAnchorJumpCount = Math.min(2, this.readerAnchorJumpCount + 1);
  }

  private discardReaderAnchor(): void {
    this.readerAnchorOriginBook = undefined;
    this.readerAnchorOriginChapter = '';
    this.readerAnchorJumpCount = 0;
  }

  private async restoreReaderAnchor(): Promise<void> {
    const originBook = this.readerAnchorOriginBook;
    if (originBook === undefined) { return; }
    const chapterTitles = appContainer().book.cachedChapterTitles(originBook);
    const chapterIndex = Math.max(0, originBook.chapterIndex ??
      chapterTitles.indexOf(this.readerAnchorOriginChapter));
    const chapterTitle = chapterTitles[chapterIndex] ?? this.readerAnchorOriginChapter ?? originBook.lastChapter;
    let content: string = '';
    try {
      content = await appContainer().book.readChapter(originBook, chapterTitle, chapterIndex);
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? '恢复阅读位置失败：' + error.message : '无法恢复原阅读位置');
      return;
    }
    const restoredBook: Book = originBook;
    const updatedBooks = this.books.map((book: Book) =>
      book.id === restoredBook.id ? restoredBook : book);
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地书架，未恢复原阅读位置');
      return;
    }
    try {
      await appContainer().book.saveImportedBooks(context,
        updatedBooks.filter((book: Book) => appContainer().book.isPersistableBook(book)));
    } catch (_) {
      this.showUnavailableAction('原阅读位置保存失败，请重试');
      return;
    }
    this.selectedBook = restoredBook;
    this.selectedChapter = chapterTitle;
    this.readerContent = content;
    this.books = updatedBooks;
    this.discardReaderAnchor();
    this.route = AppRoute.READER;
  }
  private async selectChapter(title: string, requestedIndex?: number, initialProgress: number = 0): Promise<void> {
    const selectStartedAt = Date.now();
    const cachedTitles = appContainer().book.cachedChapterTitles(this.selectedBook);
    const chapterTitles = cachedTitles.length > 0 ? cachedTitles : [title];
    const titleIndex = chapterTitles.indexOf(title);
    const chapterIndex = requestedIndex !== undefined && requestedIndex >= 0 && requestedIndex < chapterTitles.length
      ? requestedIndex : Math.max(0, titleIndex);
    const currentChapterIndex = this.selectedBook.chapterIndex ?? chapterTitles.indexOf(this.selectedChapter);
    if (title === this.selectedChapter && chapterIndex === currentChapterIndex) {
      this.route = AppRoute.READER;
      return;
    }
    this.readerStartAtChapterBeginning = false;
    this.saveReaderAnchorBeforeChapterJump(chapterIndex);
    // 上游 `ReadBookRouteScreen.kt:885-892` 的目录跳章分两步：先 `dismissSheet()` 关掉目录，
    // 再 `onIntent(OpenChapterResult)` 异步读正文（`ReadBookViewModel.kt:962-965` →
    // `ReadBook.openChapter` → `clearTextChapter()` + `loadContent()`）。
    //
    // 关掉目录之后到正文出现之前，上游**没有任何加载指示**：`clearTextChapter()` 只清空
    // 页窗口，画布用 `lastReadablePageWindow` 兜住上一章最后一页
    // （`ReadBookRouteScreen.kt:626-633`），旧页停留就是它的等待反馈。
    // `upMsg(R.string.loading)` 只在换源时用（`ReadBookLoadDelegate.kt:355`/`:368`），
    // 目录跳章不走那条路径。
    //
    // 本地原先在目录页盖「转圈 + 加载中… + 半透明黑底」，那是上游没有的装饰，已按上游删掉；
    // 对应地把路由提前切回阅读页，让旧章内容先留在屏上，读完再换。
    if (this.route === AppRoute.CATALOG || this.route === AppRoute.CATALOG_FULLSCREEN) {
      this.route = AppRoute.READER;
    }
    const chapterCount = Math.max(1, chapterTitles.length);
    const updatedBook: Book = appContainer().book.copyBook(this.selectedBook);
    updatedBook.chapterIndex = chapterIndex;
    updatedBook.chapterProgress = Math.max(0, Math.min(100, initialProgress));
    updatedBook.lastChapter = title;
    updatedBook.progress =
      (chapterIndex + Math.max(0, Math.min(100, initialProgress)) / 100) / chapterCount * 100;
    updatedBook.androidCharacterPosition = 0;
    let content: string = '';
    const readStartedAt = Date.now();
    try {
      content = await appContainer().book.readChapter(updatedBook, title);
      this.replaceRules = appContainer().replaceRule.getAll();
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? `读取章节失败：${error.message}` : '章节文件无法读取');
      return;
    }
    const updatedBooks = this.books.map((book: Book) => book.id === updatedBook.id ? updatedBook : book);
    if (updatedBook.contentPath !== undefined) {
      const context = this.getUIContext().getHostContext();
      if (context === undefined) {
        this.showUnavailableAction('无法访问本地书架，章节位置未保存');
        return;
      }
      try {
        await appContainer().book.saveImportedBooks(context,
          updatedBooks.filter((book: Book) => appContainer().book.isPersistableBook(book)));
      } catch (_) {
        this.showUnavailableAction('章节进度保存失败，已保留原阅读位置');
        return;
      }
    }
    this.selectedBook = updatedBook;
    this.selectedChapter = title;
    this.books = updatedBooks;
    this.readerContent = content;
    // 不再在这里设 `route = READER`：路由已在读正文之前切过（见上方注释）。
    // 读盘期间用户若自己退回目录/书架，这里再设一次会把他拽回阅读页；
    // 上游 `ReadBook.openChapter` 只换正文，导航由目录的 `dismissSheet()` 单独负责，
    // 同样不会在正文到达时再动一次路由。
    console.info(`[ReaderBench] selectChapter readMs=${Date.now() - readStartedAt} ` +
      `totalMs=${Date.now() - selectStartedAt} title=${title}`);
    // 换章收尾排一轮预下载（对齐上游 `ReadBook.kt:1285`：换章流程末尾 `upReadTime(); preDownload()`）。
    this.scheduleChapterPreDownload();
  }
  /**
   * 阅读页要邻章正文时调用（页层批次 4，邻章预排）。
   *
   * `readChapter` 不依赖 UIContext，任意上下文可调；它会走
   * `applyChapterContentAsync`（含一次 taskpool 往返替换规则），单章几十到几百毫秒。
   * 两道去重：同一章在途、已是当前章，直接返回，避免每次重排都读一遍盘。
   *
   * 刻意**不**记「已经下发过」：载荷是一次性的 `@State`，阅读页消费后把页并进
   * 窗口页表，而页表窗口只有 ±1 章（`mergeChapterPages`）——往前读两章，早先
   * 下发过的那一章页就被淘汰了，此时阅读页会重新请求，宿主若按「已下发」拒绝，
   * 那一章就永远排不出来，跨章只能靠占位页承接。去重的权威在阅读页一侧
   * （`deliveredAdjacentChapters` + `hasChapterPages`），它知道页还在不在。
   * 上游同样没有这种记账，靠 `ReaderChapterInputWindow` 三槽常驻 + `isPlaceholder` 判定。
   *
   * 阅读页两侧同时预读（上游 `ReaderChapterInputWindow` 三槽常驻），所以去重按章
   * 记账。两次读盘各自回写 `readerAdjacentChapterPayload`——每次赋值都是一次
   * `@State` 变更，阅读页的 `@Watch` 会各触发一次，两侧正文都能落地。
   *
   * 期间用户可能已经手动换章过去：读盘回来要重新核对章号，
   * 过期结果直接丢，不写 `readerAdjacentChapterPayload`。
   */
  private async requestAdjacentChapter(chapterIndex: number): Promise<void> {
    if (chapterIndex < 0 || chapterIndex === this.selectedBook.chapterIndex) { return; }
    // 换书就把记账全部作废：这两个集合按章号记，换书之后同一个章号指向的是
    // 另一本书的章，留着会让新书的同号章节被误判成「已在途/已下发」而永不请求。
    if (this.readerAdjacentChapterBookId !== this.selectedBook.id) {
      this.readerAdjacentChapterBookId = this.selectedBook.id;
      this.readerAdjacentChapterPending.clear();
    }
    if (this.readerAdjacentChapterPending.has(chapterIndex)) { return; }
    const chapters = appContainer().book.cachedChapterTitles(this.selectedBook);
    const title = chapters[chapterIndex];
    if (title === undefined) { return; }
    this.readerAdjacentChapterPending.add(chapterIndex);
    const startedAt = Date.now();
    let content = '';
    try {
      content = await appContainer().book.readChapter(this.selectedBook, title, chapterIndex);
    } catch (_) {
      // 邻章读不到不影响本章阅读，静默放弃；下次重排会再试。
      this.readerAdjacentChapterPending.delete(chapterIndex);
      return;
    }
    this.readerAdjacentChapterPending.delete(chapterIndex);
    // 读盘期间已经换过去了：这一章现在就是正文章，不能再当邻章下发。
    if (chapterIndex === this.selectedBook.chapterIndex) { return; }
    // 章号与正文编在一份载荷里一次赋值，阅读页不会看到「新章号 + 旧正文」的中间帧。
    this.readerAdjacentChapterPayload = `${chapterIndex}\u0000${content}`;
    console.info(`[ReaderBench] adjacentRead chapter=${chapterIndex} ms=${Date.now() - startedAt} ` +
      `length=${content.length}`);
  }

  private async saveReaderChapterContent(chapterIndex: number, title: string, body: string): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地书籍');
      return;
    }
    try {
      const replaced = await appContainer().book.replaceLocalChapter(this.selectedBook, chapterIndex, title, body,
        appContainer().book.cachedChapters(this.selectedBook));
      const updatedBook = replaced.book;
      const updatedBooks = this.books.map((book: Book) => book.id === updatedBook.id ? updatedBook : book);
      await appContainer().book.saveImportedBooks(context,
        updatedBooks.filter((book: Book) => appContainer().book.isPersistableBook(book)));
      // 改章节正文会重排后续章节的字节偏移，章节行跟着覆盖。
      await appContainer().book.saveChapters(context, updatedBook.contentPath ?? '', replaced.chapters);
      const chapterTitle = appContainer().book.cachedChapterTitles(updatedBook)[chapterIndex] ?? title;
      const updatedContent = await appContainer().book.readChapter(updatedBook, chapterTitle, chapterIndex);
      this.replaceRules = appContainer().replaceRule.getAll();
      this.selectedBook = updatedBook;
      this.books = updatedBooks;
      this.selectedChapter = chapterTitle;
      this.readerContent = updatedContent;
      this.showUnavailableAction('章节内容已保存');
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? `保存失败：${error.message}` : '章节内容保存失败');
    }
  }

  private getAppFilesDirectory(): string {
    const context = this.getUIContext().getHostContext();
    return context === undefined ? '' : context.filesDir;
  }
  private getAppFileManagerRootDirectory(): string {
    const filesDirectory = this.getAppFilesDirectory();
    const parentIndex = filesDirectory.lastIndexOf('/');
    return parentIndex > 0 ? filesDirectory.substring(0, parentIndex) : filesDirectory;
  }
  /** 书架管理页入口（上游 `BookshelfScreen.kt:744-752`）：带上当前分组的 groupId，`-1` 表示全部。 */
  private openBookshelfManage(groupId: number): void {
    this.bookshelfManageGroupId = groupId;
    this.profileDetailReturnRoute = this.route;
    this.profileSubpage = ProfileRoute.BOOKSHELF_MANAGE;
    this.route = AppRoute.PROFILE_SUBPAGE;
  }

  /** 书架管理页批量改动后重载书架（:463 移入分组、:465/:475 删除都走这里）。 */
  private async reloadLibraryAfterBulkChange(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { this.showUnavailableAction('无法访问本地书架'); return; }
    const reloaded = await appContainer().book.loadImportedBooks(context);
    this.books = reloaded
        .filter((book: Book) => appContainer().book.isPersistableBook(book))
        // 批8（:1153）：未上架（notShelf 位）的书不进书架，重载后同样按位过滤。
        .filter((book: Book) => book.notShelf !== true);
  }

  /**
   * 批2（:455 :459 :466 :145）：把书交给下载队列。三处入口共用一个实现。
   *
   * 两条纪律（照上游 CacheBook 的语义，不照抄它的并发）：
   * ① 只把「磁盘上还没有缓存」的章入队——提供器 getContent 内部本来就会落盘，
   *    这里再全量入队等于把已缓存的章重复抓一遍。
   * ② 本地书没有远端目录，直接跳过并说明，不静默吞掉。
   */
  private async downloadBooks(books: Book[]): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { this.showUnavailableAction('无法访问本地书架'); return; }
    const targets = books.filter((book: Book) => appContainer().book.isOnlineBook(book));
    if (targets.length === 0) {
      this.showUnavailableAction('选中的都是本地书，没有需要下载的章节');
      return;
    }
    let queuedBooks = 0;
    let queuedChapters = 0;
    for (const book of targets) {
      const bookUrl = book.contentPath ?? book.androidOriginalPath ?? '';
      if (bookUrl.length === 0) {
        continue;
      }
      try {
        // 在线书的章节表可能还没落库（只拉过目录元信息），这里先按目录刷新一次，
        // 否则「拿不到章节」会被误判成「都已经缓存好了」。
        let chapters = await appContainer().book.getChapterList(context, bookUrl);
        if (chapters.length === 0) {
          const outcome = await RefreshTocUseCase.execute(context, bookUrl);
          chapters = outcome.chapters;
        }
        const missing = chapters.filter((chapter: BookChapter) => !appContainer().book.isChapterCached(book, chapter));
        if (missing.length === 0) {
          if (chapters.length === 0) {
            this.showUnavailableAction(`《${book.title}》还没有目录，先更新目录再下载`);
          }
          continue;
        }
        // 上游 `CacheBook.start(context, request)` 起的是 `CacheBookService`（`model/CacheBook.kt:305-320`
        // → `startCacheBookService`），由 Service 持长时任务再驱动抓取。本地抓取逻辑在
        // `ChapterDownloadQueue`，`CacheBookService` 是它外面那层 Service 壳（长时任务 + 通知）。
        // 直接调队列会跳过长时任务申请，锁屏后系统可以挂起抓取——这正是批4 判据④要验的场景。
        await CacheBookService.start(context, book, missing);
        queuedBooks += 1;
        queuedChapters += missing.length;
      } catch (error) {
        AppLog.put(`下载章节失败：${book.title} ${(error as Error).message}`);
      }
    }
    if (queuedChapters === 0) {
      this.showUnavailableAction('这些书都已经缓存好了');
      return;
    }
    AppLog.put(`已入队 ${queuedBooks} 本共 ${queuedChapters} 章`);
    this.showUnavailableAction(`已加入下载队列：${queuedBooks} 本共 ${queuedChapters} 章`);
  }

  /**
   * 批2（:469）：清除选中书的缓存。必须按 isLocal 分流——
   * 本地书的 contentPath 就是正文本身，走 discardImportedCopy 会删掉正文（历史缺陷）。
   */
  /** 批2（:471）：单本分段导出——按范围挑章、每卷 N 章拆成多个 EPUB。 */
  private async exportBookSegmented(book: Book, scopeSpec: string, chaptersPerVolume: number): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showUnavailableAction('无法访问本地文件');
      return;
    }
    try {
      // 与书架管理页的「导出」共用设置与目录；有目录时逐卷写进去并可按 exportToWebDav 上传。
      const target = await BookExporter.loadTarget(context);
      const written = await BookExporter.exportSegmented(context, book, scopeSpec, chaptersPerVolume, target);
      if (written === 0) {
        this.showUnavailableAction('已取消导出');
        return;
      }
      this.showUnavailableAction(`已导出 ${written} 卷 EPUB`);
    } catch (error) {
      this.showUnavailableAction(error instanceof Error ? `分段导出失败：${error.message}` : '分段导出失败');
    }
  }

  private async clearBookCaches(books: Book[]): Promise<void> {
    let cleared = 0;
    for (const book of books) {
      if (appContainer().book.isOnlineBook(book)) {
        appContainer().book.clearOnlineBookCache(book);
      }
      appContainer().book.clearChapterCache();
      cleared += 1;
    }
    this.showUnavailableAction(`已清除 ${cleared} 本书的阅读缓存`);
  }

  /** 下载与缓存设置（:484）：启动时把偏好读进内存，供 BookRepository 的正文缓存上限取值。 */
  private async restoreCacheSettings(context: Context): Promise<void> {
    await appContainer().cacheSettings.load(context);
  }

  /**
   * 按当前阅读位置排一轮预下载（对齐上游 `ReadBook.preDownload()`，`ReadBook.kt:1929-1960`）。
   *
   * 上游两个调用点：`onComposeManualPageCommitted()`（`:1081`，手动翻页提交后）与换章收尾
   * （`:1285`）。本地对应 `onReaderPageChanged` 与 `selectChapter` 两处，都调这里。
   *
   * 章节目录用 `BookRepository.cachedChapters` 的内存副本，不再查库：上游逐章
   * `bookChapterDao.getChapter`，但它在同一轮里对每一章各查一次，本地一次取整表更省，
   * 语义等价（都是「按 index 取到那一章」）。
   */
  private scheduleChapterPreDownload(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const book = this.selectedBook;
    const chapterIndex = book.chapterIndex ?? 0;
    ChapterPreDownload.schedule(context, book, chapterIndex);
  }

  /**
   * 私密闸门（i 表 I-27）。判定式照抄上游 `PrivateReadGateUiState.isLocked`：
   * 未授权、这本书是私密内容、且「打开书籍时验证」开关开着，才拦。
   *
   * 上游 `isLocked` 是**派生**的而不是一次判定的结果：解锁成功后 access 会变化，状态自然翻到
   * 未锁定，「验证成功后自动进阅读器」因此不需要额外的回调管道。本地同样每次 build 重算。
   */
  private readerGateLocked(): boolean {
    if (this.privateEnabled !== true) { return false; }
    if (!this.privateVerifyOnOpenBook) { return false; }
    const book = this.selectedBook;
    if (!isPrivateBook(book, this.privateGroupIds())) { return false; }
    const bookKey = this.readerGateBookKey();
    if (bookKey.length === 0) { return false; }
    if (appContainer().privateAccess.get().unlockScope === PRIVATE_UNLOCK_EVERY_TIME) {
      // 读一下订阅到的授权集合，让 grant() 之后能触发重绘。
      const groupId = this.readerGateGroupId();
      const granted = this.privateGrantedBookKeys.indexOf(bookKey) >= 0
        || (groupId > 0 && this.privateGrantedGroupIds.indexOf(groupId) >= 0);
      return !granted;
    }
    if (this.privateUnlocked) { return false; }
    return requiresPrivateUnlock(bookKey, this.readerGateGroupId());
  }

  /** 闸门判定用的书籍标识，与书架同一个口径（`BookRepository.bookUrlOf`）。 */
  private readerGateBookKey(): string {
    return appContainer().book.bookUrlOf(this.selectedBook);
  }

  /** 当前私密分组的 id 列表。 */
  private privateGroupIds(): number[] {
    return this.bookGroups
      .filter((group: BookGroup) => group.isPrivate === true)
      .map((group: BookGroup) => group.groupId);
  }

  /** 这本书命中的第一个私密分组 id，没有则 0。 */
  private readerGateGroupId(): number {
    const names = this.selectedBook.groupNames ?? [];
    const hit = this.bookGroups.find((group: BookGroup) =>
      group.isPrivate === true && names.includes(group.groupName));
    return hit === undefined ? 0 : hit.groupId;
  }

  private readerCanUseBiometricShortcut(): boolean {
    return appContainer().privateAccess.isBiometricEnabled()
      && appContainer().privateAccess.detectBiometricStatus() === PrivateBiometricStatus.AVAILABLE;
  }

  /**
   * 上游 `requestUnlock()`：没设密码先去设密码；能用生物识别就走生物识别；
   * 否则弹密码对话框。
   */
  private requestReaderUnlock(): void {
    if (!this.privateHasPassword) {
      this.openProfileDetail(ProfileRoute.APP_PRIVACY_SETTINGS);
      return;
    }
    this.readerPasswordError = '';
    if (this.readerCanUseBiometricShortcut()) {
      appContainer().privateAccess.authenticateBiometric(
        () => { this.completeReaderUnlock(); },
        (_message: string) => { this.openReaderPasswordDialog(); },
      );
      return;
    }
    this.openReaderPasswordDialog();
  }

  /** 上游 `submitPassword`：校验通过即翻到未锁定，闸门自然放行。 */
  private async submitReaderPassword(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    if (this.readerPasswordInput.length === 0) { return; }
    const ok = await appContainer().privateAccess.verifyPassword(context, this.readerPasswordInput);
    if (!ok) {
      this.readerPasswordError = '密码错误';
      this.closeReaderPasswordDialog();
      this.showUnavailableAction('密码错误');
      return;
    }
    this.closeReaderPasswordDialog();
    this.completeReaderUnlock();
  }

  /** 上游 `completeUnlock`：「每次都验证」档只给这一本书/分组授权，其余档解锁整个会话。 */
  private completeReaderUnlock(): void {
    if (appContainer().privateAccess.get().unlockScope === PRIVATE_UNLOCK_EVERY_TIME) {
      appContainer().privateAccess.grant(this.readerGateBookKey(), this.readerGateGroupId());
    } else {
      appContainer().privateAccess.unlock();
    }
    this.readerPasswordInput = '';
    this.readerPasswordError = '';
  }

  /**
   * 离开阅读器即撤销本次授权，对应上游 `DisposableEffect(state.bookUrl) { onDispose { revokeGrant } }`。
   * 授权范围是「这一次阅读」而不是「这个会话」，回到书架时卡片要重新脱敏。
   */
  private revokeReaderGrant(): void {
    const bookKey = this.readerGateBookKey();
    if (bookKey.length === 0) { return; }
    appContainer().privateAccess.revoke(bookKey, this.readerGateGroupId());
  }

  private isReaderFamilyRoute(route: AppRoute): boolean {
    return route === AppRoute.READER || route === AppRoute.CATALOG
      || route === AppRoute.CATALOG_FULLSCREEN
      || route === AppRoute.READER_SETTINGS || route === AppRoute.READ_ALOUD_SETTINGS
      || route === AppRoute.READER_SEARCH;
  }

  /** 上游 `LaunchedEffect(state.isLocked)` 自动弹一次验证：这一次点击本身就该是解锁动作。 */
  private maybeAutoUnlockReader(): void {
    if (this.readerAutoUnlockLaunched) { return; }
    if (this.route !== AppRoute.READER) { return; }
    if (!this.readerGateLocked()) { return; }
    this.readerAutoUnlockLaunched = true;
    this.requestReaderUnlock();
  }

  private openReaderPasswordDialog(): void {
    if (this.readerPasswordDialogId >= 0) { return; }
    this.readerPasswordInput = '';
    this.readerPasswordDialogBuilder = (): void => { this.ReaderPasswordDialog(); };
    this.getUIContext().getPromptAction().openCustomDialog({
      builder: this.readerPasswordDialogBuilder,
      autoCancel: true,
      alignment: DialogAlignment.Center,
      onWillDismiss: () => {
        this.readerPasswordDialogId = -1;
        this.readerPasswordInput = '';
        this.readerPasswordError = '';
      }
    }).then((id: number) => {
      this.readerPasswordDialogId = id;
    }).catch((error: Error) => {
      console.error(`[Index] 打开阅读器密码对话框失败: ${error}`);
    });
  }

  private closeReaderPasswordDialog(): void {
    if (this.readerPasswordDialogId >= 0) {
      this.getUIContext().getPromptAction().closeCustomDialog(this.readerPasswordDialogId);
      this.readerPasswordDialogId = -1;
    }
    this.readerPasswordInput = '';
    this.readerPasswordError = '';
  }

  /**
   * 锁定页，对应上游 `PrivateLockedContent.kt:305-321 PrivateLockedPage`：
   * 居中、72dp 圆底锁图标、标题、说明、主按钮。判定期间上游渲染空 Box
   * （「绝不能先渲染阅读器再遮住」），本地由调用方直接不组合 ReaderPage。
   */
  @Builder
  private ReaderLockedPanel() {
    Column() {
      Column() {
        AppGlyph({ name: 'lock', glyphSize: 32, tint: this.themeColorTextSecondary })
      }
      .width(72)
      .height(72)
      .borderRadius(36)
      .backgroundColor(this.themeColorSurfaceElevated)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)

      Text('该书已隐藏')
        .fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary)
        .textAlign(TextAlign.Center).margin({ top: 12 })
      Text(this.privateHasPassword ? '验证后打开这本书。' : '请先设置本地密码，才能使用私密分组与私密书籍。')
        .fontSize(BODY_SMALL).fontColor(this.themeColorTextSecondary)
        .textAlign(TextAlign.Center).margin({ top: 8 })
      Text(this.privateHasPassword ? '验证' : '设置本地密码')
        .fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
        .backgroundColor(this.themeColorSurfaceElevated)
        .borderRadius(16)
        .padding({ left: 18, right: 18, top: 8, bottom: 8 })
        .margin({ top: 16 })
        .onClick(() => { this.requestReaderUnlock(); })
    }
    .width('100%').height('100%')
    .padding({ left: 24, right: 24, top: 32, bottom: 32 })
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .backgroundColor(this.getPaperColor())
  }

  /** 密码对话框，对应上游 `PrivateReadGate` 里的 `AppAlertDialog` + 密码输入框。 */
  @Builder
  private ReaderPasswordDialog() {
    AppAlertDialog({
      title: '输入本地密码',
      confirmText: '确认',
      dismissText: '取消',
      onConfirm: () => { void this.submitReaderPassword(); },
      onDismiss: () => { this.closeReaderPasswordDialog(); }
    }) {
      DialogTextInput({
        initialText: this.readerPasswordInput,
        placeholder: '输入本地密码',
        maxLines: 1,
        isPassword: true,
        onValueChange: (value: string) => { this.readerPasswordInput = value; }
      })
    }
  }

  private openProfileDetail(destination: ProfileRoute): void {
    this.profileDetailReturnRoute = this.route;
    this.profileSubpage = destination;
    this.route = AppRoute.PROFILE_SUBPAGE;
    // 从「我的」进 AI 对话时不带阅读上下文（上游 `MainRouteAiChat` 无参分支）；
    // 阅读页那条入口走 openReaderAiChat()，会在设 route 之前填好上下文。
    if (destination === ProfileRoute.AI_CHAT) {
      this.openProfileAiChat();
    }
  }

  /**
   * 打开知识库某一页，对齐上游 `MainNavGraph.kt:1490/1557/1574/1653/1670/1683/1700`
   * 的七个 NavRoute。`bookUrl` 一律取书籍的 `contentPath`（在线书是 URL，本地书是文件路径），
   * 与 `BookInfoEditPage.knowledgeBookUrl()` 的口径一致。
   *
   * `knowledgeReturnRoute` 只记「知识库之外」的来路：从列表页点进详情页时 route 已经是
   * 列表页，若照样覆盖，列表页的返回目标就变成它自己 —— 按返回没反应（实测事件列表卡死）。
   * 所以只有从非知识库路由进来才更新这个锚点。
   */
  private openKnowledgeRoute(route: AppRoute, characterId: string = '', entryId: string = '',
    eventId: string = ''): void {
    this.knowledgeBookUrl = this.selectedBook !== undefined ? appContainer().book.bookUrlOf(this.selectedBook) : '';
    this.knowledgeCharacterId = characterId;
    this.knowledgeEntryId = entryId;
    this.knowledgeEventId = eventId;
    if (!this.isKnowledgeRoute(this.route)) {
      this.knowledgeReturnRoute = this.route;
    }
    this.route = route;
  }

  /** 知识库七页（含详情页）的判定，返回锚点逻辑依赖它。 */
  private isKnowledgeRoute(route: AppRoute): boolean {
    return route === AppRoute.BOOK_CHARACTER_LIST || route === AppRoute.BOOK_CHARACTER_DETAIL ||
      route === AppRoute.BOOK_CHARACTER_NETWORK || route === AppRoute.BOOK_KNOWLEDGE_LIST ||
      route === AppRoute.BOOK_KNOWLEDGE_DETAIL || route === AppRoute.BOOK_EVENT_LIST ||
      route === AppRoute.BOOK_EVENT_DETAIL;
  }

  /**
   * 打开 RSS 文章列表，对齐上游 `MainRouteRssSort`（`MainNavGraph.kt:1242`）。
   * `searchKey` 非空时列表页只出「搜索」一个分类（上游 `RssSortViewModel.loadSorts`）。
   */
  private openRssArticles(sourceUrl: string, sortUrl: string = '', searchKey: string = ''): void {
    this.rssSourceUrl = sourceUrl;
    this.rssSortUrl = sortUrl;
    this.rssSearchKey = searchKey;
    this.route = AppRoute.RSS_ARTICLES;
  }

  /**
   * 打开 RSS 阅读页，对齐上游 `MainRouteRssRead`（`RssReadRouteScreen.kt`）。
   * 四个入参的语义与上游 `ReadRssArgs` 一致：
   * `link` 是有具体文章，`openUrl` 是直开地址，两者都空且 `startPage` 为假时按源地址兜底。
   */
  private openRssRead(title: string, origin: string, link: string = '', openUrl: string = '',
    startPage: boolean = false): void {
    this.rssSourceUrl = origin;
    this.rssReadTitle = title;
    this.rssReadLink = link;
    this.rssReadOpenUrl = openUrl;
    this.rssReadStartPage = startPage;
    this.route = AppRoute.RSS_READ;
  }

  private openSettingsCategory(destination: ProfileRoute): void {
    this.profileSettingsReturn = this.profileSubpage;
    this.profileSubpage = destination;
    this.route = AppRoute.PROFILE_SUBPAGE;
  }
  private exitApplication(): void {
    EventBus.post(APP_EXIT_REQUEST, true);
  }
  private showUnavailableAction(message: string): void {
    try {
      this.getUIContext().getPromptAction().showToast({ message: message });
    } catch (_) {
    }
  }
  private selectTab(index: number): void {
    // 上游 MainScreen.kt:251-263 handleMainDestinationClick：已经在书架页时再点「书架」
    // 不切换页面，而是把书架滚回顶部（requestBookshelfScrollToTop 后直接 return）。
    if (index === 1 && this.selectedTab === 1 && this.route === AppRoute.BOOKSHELF) {
      this.bookshelfScrollToTopRequest++;
      return;
    }
    this.selectedTab = index;
    if (index === 0) { this.route = AppRoute.HOME; }
    else if (index === 1) { this.route = AppRoute.BOOKSHELF; }
    else if (index === 2) { this.route = AppRoute.DISCOVER; }
    else if (index === 3) { this.route = AppRoute.SUBSCRIPTIONS; }
    else { this.route = AppRoute.PROFILE; }
  }

  private isPrimaryTabRoute(): boolean {
    return this.route === AppRoute.HOME || this.route === AppRoute.BOOKSHELF ||
      this.route === AppRoute.DISCOVER || this.route === AppRoute.SUBSCRIPTIONS ||
      this.route === AppRoute.PROFILE;
  }

  private isProfileSettingsPage(destination: ProfileRoute): boolean {
    return destination === ProfileRoute.APP_THEME_SETTINGS || destination === ProfileRoute.APP_CUSTOM_THEME ||
      destination === ProfileRoute.APP_THEME_MANAGE ||
      destination === ProfileRoute.APP_OTHER_SETTINGS ||
      destination === ProfileRoute.APP_READ_SETTINGS || destination === ProfileRoute.APP_ALOUD_SETTINGS ||
      destination === ProfileRoute.APP_COVER_SETTINGS || destination === ProfileRoute.APP_DOWNLOAD_CACHE_SETTINGS ||
      destination === ProfileRoute.APP_BACKUP_SETTINGS || destination === ProfileRoute.APP_AI_SETTINGS ||
      destination === ProfileRoute.APP_PRIVACY_SETTINGS || destination === ProfileRoute.APP_LAB_SETTINGS;
  }

  private handleSystemBack(): boolean {
    // 有声书播放页与听书页同级，都是 Activity 级浮层：打开时先关它。
    // 上游 `MainActivity.kt:561/573` 把 `MainRouteAudioPlay` 与 `MainRouteReadAloudPlayer`
    // 放在同一个判定里（两个浮层同级），所以放在听书浮层同一位置处理。
    if (this.showAudioPlayPage) {
      this.closeAudioPlayPage();
      return true;
    }
    // 播放页是 Activity 级 morph 浮层，不在导航栈上，但上游照样接管返回键：
    // `PlayerMorphHost.kt:106` 的 `backEnabled: Boolean = true` +
    // `:153` 的 `PredictiveBackHandler(enabled = hostPresent && backEnabled)`，且它
    // 「播放页打开时重建注册，保持高于后挂载的阅读页返回处理器」（`:151` 注释）。
    // 播放页的弹层开着时不接管（`ReadAloudPlayerMorphHost.kt:205-206`），交给弹层自己关。
    if (this.showReadAloudPlayer && this.readAloudPlayerOpen && !this.readAloudPlayerSheetOpen) {
      this.closeReadAloudPlayer();
      return true;
    }
    // 阅读域底部弹层优先吃掉返回键：上游每个弹层弹出即接管返回键
    // （`ModalBottomSheet.kt:162` 的 `backHandlerEnabled = properties.shouldDismissOnBackPress`，
    // `ModalBottomSheetProperties.shouldDismissOnBackPress` 默认 true）。弹层是 Dialog 级浮层，
    // 排在划词菜单/快速标记这两个 Popup 之前。
    if (dismissTopReaderSheet()) {
      return true;
    }
    if (this.readerImagePreviewOpen) {
      this.readerImagePreviewOpen = false;
      this.readerImagePreviewCloseRevision++;
      return true;
    }
    // 快速标记面板由划词菜单打开、上游 Popup 在最上层，返回键先关它
    // （`MarkingSheet.kt:237-247` 的 `dismissOnBackPress = true`）。
    if (this.readerQuickMarkOpen) {
      this.readerQuickMarkCloseRevision++;
      return true;
    }
    // 划词菜单展开时返回键先关它（上游 Popup 的 dismissOnBackPress）。
    if (this.readerSelectionMenuOpen) {
      this.readerSelectionMenuCloseRevision++;
      return true;
    }
    if (this.route === AppRoute.BOOK_INFO_EDIT) {
      // 编辑页是详情页的下级：返回详情，不是回书架。
      this.route = AppRoute.BOOK_INFO;
      return true;
    }
    if (this.route === AppRoute.BOOK_INFO) {
      this.route = this.bookInfoReturnRoute;
      return true;
    }
    // 知识库七页（上游 `MainNavGraph.kt:1490-1700` 是独立的 nav entry，返回走 back stack）：
    // 详情页回各自列表页，列表页/关系网回进入时的路由（通常是 BOOK_INFO 或 BOOK_INFO_EDIT）。
    // 这里必须显式列出 —— 漏了会 return false，系统直接把应用退出（实测从人物详情按两次返回即退到桌面）。
    if (this.route === AppRoute.BOOK_CHARACTER_DETAIL) {
      this.route = AppRoute.BOOK_CHARACTER_LIST;
      return true;
    }
    if (this.route === AppRoute.BOOK_KNOWLEDGE_DETAIL) {
      this.route = AppRoute.BOOK_KNOWLEDGE_LIST;
      return true;
    }
    if (this.route === AppRoute.BOOK_EVENT_DETAIL) {
      this.route = AppRoute.BOOK_EVENT_LIST;
      return true;
    }
    if (this.route === AppRoute.BOOK_CHARACTER_LIST || this.route === AppRoute.BOOK_CHARACTER_NETWORK ||
      this.route === AppRoute.BOOK_KNOWLEDGE_LIST || this.route === AppRoute.BOOK_EVENT_LIST) {
      this.route = this.knowledgeReturnRoute;
      return true;
    }
    // RSS 两页：阅读页回文章列表，列表页回订阅页。漏了会 return false 导致退出应用。
    if (this.route === AppRoute.RSS_READ) {
      this.route = AppRoute.RSS_ARTICLES;
      return true;
    }
    if (this.route === AppRoute.RSS_ARTICLES) {
      this.route = AppRoute.SUBSCRIPTIONS;
      return true;
    }
    if (this.route === AppRoute.LOCAL_BOOK_IMPORT) {
      this.localBookImportCandidates = [];
      this.route = AppRoute.BOOKSHELF;
      return true;
    }
    if (this.route === AppRoute.REMOTE_BOOK) {
      // 上游远程书籍页 `onBackClick` 回书架（MainNavGraph.kt 的 MainRouteImportRemote 出栈）。
      this.route = AppRoute.BOOKSHELF;
      return true;
    }
    if (this.route === AppRoute.SUBSCRIPTION_RULES || this.route === AppRoute.SUBSCRIPTION_FAVORITES ||
      this.route === AppRoute.SUBSCRIPTION_SOURCE_MANAGE) {
      this.route = AppRoute.SUBSCRIPTIONS;
      return true;
    }
    if (this.route === AppRoute.PROFILE_SUBPAGE) {
      if (this.profileSubpage === ProfileRoute.REPLACE_RULE_EDIT) {
        this.editingReplaceRule = undefined;
        this.replaceRuleSeed = '';
        // 划词「替换」是从阅读页进来的：返回直接回正文，不要把用户丢在设置里的规则列表。
        if (this.profileDetailReturnRoute === AppRoute.READER) {
          this.route = AppRoute.READER;
        } else {
          this.profileSubpage = ProfileRoute.REPLACE_RULES;
        }
      } else if (this.profileSubpage === ProfileRoute.DICTIONARY_RULE_EDIT) {
        this.profileSubpage = ProfileRoute.DICTIONARY_RULES;
      } else if (this.profileSubpage === ProfileRoute.HIGHLIGHT_TAG_RULE_EDIT) {
        this.profileSubpage = ProfileRoute.HIGHLIGHT_TAG_RULES;
      } else if (this.profileSubpage === ProfileRoute.APP_SETTINGS) {
        this.route = this.profileDetailReturnRoute;
      } else if (this.profileSubpage === ProfileRoute.ALOUD_ENGINE) {
        this.profileSubpage = this.profileSettingsReturn;
      } else if (this.profileSubpage === ProfileRoute.TTS_CACHE) {
        this.profileSubpage = ProfileRoute.APP_ALOUD_SETTINGS;
      } else if (this.profileSubpage === ProfileRoute.MULTI_ROLE_RECOGNITION) {
        this.profileSubpage = ProfileRoute.APP_ALOUD_SETTINGS;
      } else if (this.profileSubpage === ProfileRoute.CAST_CAPSULE_STYLE) {
        this.profileSubpage = ProfileRoute.APP_ALOUD_SETTINGS;
      } else if (this.profileSubpage === ProfileRoute.VOICE_POOL) {
        this.profileSubpage = ProfileRoute.APP_ALOUD_SETTINGS;
      } else if (this.profileSubpage === ProfileRoute.BGM_POOL) {
        this.profileSubpage = ProfileRoute.APP_ALOUD_SETTINGS;
      } else if (this.profileSubpage === ProfileRoute.VOICE_EFFECT) {
        this.profileSubpage = ProfileRoute.APP_ALOUD_SETTINGS;
      } else if (this.profileSubpage === ProfileRoute.REGEX_CAST) {
        this.profileSubpage = ProfileRoute.APP_ALOUD_SETTINGS;
      } else if (this.profileSubpage === ProfileRoute.BOOK_VOICE_CASTING) {
        this.profileSubpage = ProfileRoute.APP_ALOUD_SETTINGS;
      } else if (this.profileSubpage === ProfileRoute.AI_PROVIDER_EDIT) {
        this.profileSubpage = ProfileRoute.APP_AI_SETTINGS;
      } else if (this.profileSubpage === ProfileRoute.APP_TRANSLATION_SETTINGS) {
        this.profileSubpage = ProfileRoute.APP_SETTINGS;
      } else if (this.profileSubpage === ProfileRoute.PRIVACY_NOTICE) {
        this.profileSubpage = ProfileRoute.ABOUT;
      } else if (this.isProfileSettingsPage(this.profileSubpage)) {
        this.profileSubpage = this.profileSettingsReturn;
      } else {
        this.route = this.profileDetailReturnRoute;
      }
      return true;
    }
    if (this.route === AppRoute.CATALOG || this.route === AppRoute.CATALOG_FULLSCREEN) {
      this.route = this.catalogReturnRoute;
      return true;
    }
    if (this.route === AppRoute.READ_ALOUD_SETTINGS) {
      this.returnToReaderMenu();
      return true;
    }
    if (this.route === AppRoute.READER_SEARCH) {
      this.route = AppRoute.READER;
      return true;
    }
    // 底栏内嵌路由展开时，返回键先收展开态（上游 ReadMenuBack），不是退出阅读页。
    if (this.readerMenuRouteOpen) {
      this.closeReaderMenuRoute();
      return true;
    }
    if (this.route === AppRoute.SEARCH) {
      this.route = this.searchReturnRoute;
      return true;
    }
    if (this.route === AppRoute.READER) {
      this.route = this.readerReturnRoute;
      return true;
    }
    return false;
  }

  onBackPress(): boolean {
    return this.handleSystemBack();
  }

  private acceptReaderProgress(bookId: string, chapterIndex: number, chapterProgress: number,
    chapterPosition: number, androidCoordinate: boolean): void {
    const currentChapterIndex = this.selectedBook.chapterIndex ??
      appContainer().book.cachedChapterTitles(this.selectedBook).indexOf(this.selectedChapter);
    if (this.selectedBook.id !== bookId || currentChapterIndex !== chapterIndex) { return; }
    this.updateReadingProgress(chapterProgress, chapterPosition, androidCoordinate);
  }

  /**
   * 按给定路由渲染对应页面。
   *
   * 上游用 Navigation 3 的 back stack 承载（`ui/main/MainPaneNavigation.kt`），一个场景策略
   * 可以同时渲染列表页与详情页两个 entry；本地没有场景策略，所以把「渲染哪条路由」做成参数，
   * 双栏时对左栏与右栏各调一次。
   */
  @Builder
  routeContent(routeParam: RouteParam) {
        if (this.isPrimaryTabRouteOf(routeParam.route)) {
        Swiper() {
        HomePage({
          books: this.books,
          totalReadTimeMs: this.getTotalReadTimeMs(),
          goalMinutes: this.homeGoalMinutes,
          todayReadMinutes: this.homeTodayReadMinutes,
          latestBackupName: this.homeLatestBackupName,
          latestBackupTime: this.homeLatestBackupTime,
          backupLoading: this.homeBackupLoading,
          backupLoadError: this.homeBackupLoadError,
          backupActionRunning: this.homeBackupActionRunning,
          onBackupClick: () => this.openHomeBackupOptions(),
          onRestoreClick: () => this.openHomeRestoreOptions(),
          onRetryBackupInfo: () => {
            const context = this.getUIContext().getHostContext();
            if (context !== undefined) { this.refreshLatestBackup(context); }
          },
          backupSheet: this.homeBackupSheet,
          onSelectBackupDestination: (destination: string) => this.runHomeBackup(destination as 'local' | 'webdav' | 'both'),
          onSelectRestoreDestination: (destination: string) => this.runHomeRestore(destination as 'local' | 'webdav'),
          onDismissBackupSheet: () => this.closeHomeBackupSheet(),
          onGoalChange: (minutes: number) => this.setHomeGoalMinutes(minutes),
          visibleSections: this.homeDashboardSections,
          onSectionVisibilityChange: (section: HomeDashboardSection, visible: boolean) => this.setHomeDashboardSection(section, visible),
          onOpenBook: (book: Book) => this.openBook(book),
          onOpenBookInfo: (book: Book) => this.openBookInfo(book),
          onOpenBookshelf: () => this.selectTab(1),
          onOpenReadRecords: () => this.openProfileDetail(ProfileRoute.READ_RECORDS),
          onOpenBackup: () => this.openProfileDetail(ProfileRoute.APP_BACKUP_SETTINGS),
          onUnavailableAction: (message: string) => this.showUnavailableAction(message),
          onPullRefresh: () => this.refreshHomeFromPull(),
          coverSettings: this.coverSettings,
          onOpenExploreShow: (title: string, sourceUrl: string, exploreUrl: string) =>
            this.openRelatedBooksExplore(title, sourceUrl, exploreUrl),
          onOpenOnlineBookWithKey: (book: SearchBookItem, sharedCoverKey: string) =>
            this.openRelatedBookInfoWithSharedKey(book, sharedCoverKey)
        })
        BookshelfPage({
          books: this.books,
          groups: this.bookGroups,
          layout: this.bookshelfLayout,
          coverSettings: this.coverSettings,
          readerNightMode: this.readerNightMode,
          // 共享元素开关：关闭时书架卡片不登记共享元素键（上游 BookshelfScreen.kt:1778 同条件）。
          readerSharedElement: this.themeReaderSharedElement,
          refreshingBookIds: this.refreshingBookIds,
          // :368（批6，r360）：加载态驱动标题逐字淡入。
          bookshelfLoading: this.bookshelfLoading,
          // A-22：底栏重复点「书架」的回到顶部请求（上游 BookshelfScreen.kt:469-482）
          scrollToTopRequest: this.bookshelfScrollToTopRequest,
          onSaveLayout: (settings: BookshelfLayoutSettings) => this.saveBookshelfLayout(settings),
          onAddGroup: (name: string) => this.addBookshelfGroup(name),
          onRenameGroup: (id: number, name: string) => this.renameBookshelfGroup(id, name),
          onSetGroupVisible: (id: number, visible: boolean) => this.setBookshelfGroupVisible(id, visible),
          onRemoveGroup: (id: number) => this.removeBookshelfGroup(id),
          onAddGroupDraft: (draft: BookGroupDraft) => this.addBookshelfGroupDraft(draft),
          onUpdateGroup: (id: number, draft: BookGroupDraft) => this.updateBookshelfGroup(id, draft),
          onChooseGroupCover: (id: number) => this.chooseBookshelfGroupCover(id),
          onChooseGroupCoverDraft: () => this.chooseBookshelfGroupCoverDraft(),
          onClearGroupCover: (id: number) => this.clearBookshelfGroupCover(id),
          onMoveGroup: (fromId: number, toId: number) => this.moveBookshelfGroup(fromId, toId),
          // 书架卡片把共享元素键一起传出来（上游 BookshelfScreen.kt:1778 → MainNavGraph.kt:976）。
          onOpenBook: (book: Book, sharedCoverKey: string) => this.openBook(book, sharedCoverKey),
          onOpenBookInfo: (book: Book) => this.openBookInfo(book),
          onSearch: () => this.openPlainSearch(),
          onImportBook: () => this.importLocalBook(),
          onImportBookList: (books: Book[]) => this.importBookList(books),
          onRefreshToc: () => this.refreshAllToc(),
          onDownloadBooks: (books: Book[]) => { this.downloadBooks(books); },
          onPullRefresh: (groupName: string) => this.refreshBookshelfFromPull(groupName),
          onApplyTagGroupRules: () => this.applyTagGroupRules(),
          onSetBooksGroup: (bookKeys: string[], groupName: string) => this.setBooksGroupByKeys(bookKeys, groupName),
          onSetBooksGroupsByNames: (bookKeys: string[], groupNames: string[]) =>
            this.setBooksGroupsByKeys(bookKeys, groupNames),
          onDeleteBooks: (books: Book[], deleteSource: boolean) => this.deleteBooksFromShelf(books, deleteSource),
          onMoveBooks: (ordered: Book[]) => this.moveBooksInShelf(ordered),
          onSetBooksPrivate: (bookKeys: string[], isPrivate: boolean) => this.setBooksPrivateByKeys(bookKeys, isPrivate),
          onOpenBookshelfManage: (groupId: number) => this.openBookshelfManage(groupId),
          onOpenRemoteImport: () => { this.route = AppRoute.REMOTE_BOOK; },
          onUnavailableAction: (message: string) => this.showUnavailableAction(message)
        })
        DiscoverPage({
          onUnavailableAction: (message: string) => this.showUnavailableAction(message),
          // 点书 / 提示 / 加架 / 冲突处置：上游 `onBookClick` + `appCtx.toastOnUi` 同口径。
          onBookClick: (item: SearchBookItem, sharedCoverKey: string) =>
            this.openRelatedBookInfoWithSharedKey(item, sharedCoverKey),
          onMessage: (message: string) => this.showUnavailableAction(message),
          onAddToShelf: (item: SearchBookItem) => this.addExploreBookToShelf(item),
          onResolveShelfConflict: (existingBookUrl: string, incomingBookUrl: string, mode: string,
            options: ChangeSourceMigrationOptions) =>
            this.resolveExploreShelfConflict(existingBookUrl, incomingBookUrl, mode, options),
          // 列表卡片长按菜单的四项（上游 `onOpenEdit` / `onOpenSearch` / `onOpenLogin`）。
          onEditSource: (sourceUrl: string) => this.openBookSourceEdit(sourceUrl),
          onSearchSource: (sourceUrl: string, sourceName: string) =>
            this.openScopedSearch(encodeScopeSource(sourceName, sourceUrl)),
          onLoginSource: (sourceUrl: string) => this.openSourceLogin(sourceUrl),
          // 列表模式点 url 型分类：上游 `ExploreScreen.kt:236` → `MainNavGraph.kt:583`
          // 推到独立 `MainRouteExploreShow`，本地对应 `ExploreShowRouteScreen`。
          onOpenExploreShow: (title: string, sourceUrl: string, exploreUrl: string) =>
            this.openRelatedBooksExplore(title, sourceUrl, exploreUrl),
          shelfBooks: this.books,
          exploreFilterState: this.coverSettings.exploreFilterState,
          coverSettings: this.coverSettings,
          isNight: this.readerNightMode
        })
        SubscriptionPage({
          onUnavailableAction: (message: string) => this.showUnavailableAction(message),
          onOpenRules: () => this.route = AppRoute.SUBSCRIPTION_RULES,
          onOpenFavorites: () => this.route = AppRoute.SUBSCRIPTION_FAVORITES,
          onOpenSourceManage: () => this.route = AppRoute.SUBSCRIPTION_SOURCE_MANAGE,
          onOpenArticles: (sourceUrl: string) => this.openRssArticles(sourceUrl)
        })
        ProfilePage({
          onOpenDetail: (destination: ProfileRoute) => this.openProfileDetail(destination),
          onExit: () => this.exitApplication(),
          onUnavailableAction: (message: string) => this.showUnavailableAction(message)
        })
        }.width('100%').height('100%').index(this.tabIndexOf(routeParam.route)).loop(false).indicator(false)
          .onChange((index: number) => this.selectTab(index))
        } else if (routeParam.route === AppRoute.BOOK_INFO) {
        BookInfoPage({
          book: this.selectedBook,
          groups: this.bookGroups,
          books: this.books,
          highlightTagRules: this.highlightTagRules,
          bookBaseUrl: this.bookInfoIntroBaseUrl(),
          bookSourceUrl: this.bookInfoIntroSourceUrl(),
          bookSourceName: this.bookInfoSourceName(),
          shelfConflictCandidates: this.shelfConflictsWith(this.selectedBook),
          onAddToShelf: () => this.addCurrentBookToShelf(),
          // 批8（:1154）：详情页长按书架卡弹分组选择，落库复用书架页同一条通道。
          onSetBooksGroup: (bookKeys: string[], groupName: string) =>
            this.setBooksGroupByKeys(bookKeys, groupName),
          // H-5（BOOKSHELF.md L340）：多选面板回传分组名数组，走数组版通道。
          onSetBooksGroups: (bookKeys: string[], groupNames: string[]) =>
            this.setBooksGroupsByKeys(bookKeys, groupNames),
          // 分组多选面板内嵌的分组编辑表单，与书架页共用同一批落库方法。
          onAddGroupDraft: (draft: BookGroupDraft) => this.addBookshelfGroupDraft(draft),
          onUpdateGroup: (groupId: number, draft: BookGroupDraft) => this.updateBookshelfGroup(groupId, draft),
          onChooseGroupCover: (groupId: number) => this.chooseBookshelfGroupCover(groupId),
          onChooseGroupCoverDraft: () => this.chooseBookshelfGroupCoverDraft(),
          onClearGroupCover: (groupId: number) => this.clearBookshelfGroupCover(groupId),
          onRemoveGroup: (groupId: number) => this.removeBookshelfGroup(groupId),
          onApplyTagGroupRules: () => this.applyTagGroupRules(),
          // BOOKSHELF.md L279「同步到远端」：上游 `BookInfoViewModel.kt:790-811 syncFromRemote()`。
          onSyncFromRemote: (book: Book) => { this.syncBookFromRemote(book); },
          // 上传 WebDAV 成功后写回 `origin`（上游 `RemoteBookWebDav.kt:77-93`）。
          onBookUploaded: (remoteOrigin: string) => { this.saveBookOrigin(remoteOrigin); },
          onOpenShelfDuplicate: (bookKey: string) => this.openShelfDuplicate(bookKey),
          onResolveShelfConflict: (existingId: string, mode: string) => {
            if (mode === 'coexist') {
              this.resolveShelfConflictCoexist(existingId);
            } else {
              this.resolveShelfConflictMigrate(existingId);
            }
          },
          deleteAlertEnabled: this.bookInfoDeleteAlert,
          followCoverColor: this.bookInfoFollowCoverColor,
          networkCoverBackground: this.bookInfoNetworkCoverBackground,
          defaultCoverBackground: this.bookInfoDefaultCoverBackground,
          coverSettings: this.coverSettings,
          // 默认封面按 isNight 分白天/夜间两套相册取图（上游 BookCover.kt:58-63 + :80-88），
          // 详情页背景层与取色都走同一套，这里下发全局夜间状态。
          isNight: this.readerNightMode,
          onBack: () => this.route = this.bookInfoReturnRoute,
          onRead: () => this.openBook(this.selectedBook),
          onOpenCatalog: () => this.openCatalogFromBookInfo(),
          onOpenChangeSource: () => { this.changeSourceBook = this.selectedBook; },
          onOpenReadRecords: () => this.openProfileDetail(ProfileRoute.READ_RECORDS),
          onLoadBookReadRecord: (book: Book) => this.loadBookReadRecordPanel(book),
          onToggleDisableReadRecord: (book: Book, disabled: boolean) => this.toggleBookDisableReadRecord(book, disabled),
          onRemoveFromShelf: (deleteSource: boolean) => this.removeLocalBookFromShelf(this.selectedBook, deleteSource),
          onTopBook: () => this.topSelectedBook(this.selectedBook),
          onRefreshBookInfo: (book: Book) => this.refreshBookInfo(book),
          onToggleDeleteAlert: () => this.toggleBookInfoDeleteAlert(),
          onSearchKeyword: (keyword: string) => this.openSearchWithKeyword(keyword),
          onSetPrivate: (book: Book, isPrivate: boolean) => this.setBookPrivate(book, isPrivate),
          onOpenSourceLogin: (sourceUrl: string) => this.openSourceLogin(sourceUrl),
          onOpenSourceEdit: (sourceUrl: string) => this.openBookSourceEdit(sourceUrl),
          onToggleCanUpdate: (canUpdate: boolean) => { void this.toggleBookCanUpdate(canUpdate); },
          // 书籍变量落库后同步内存：上游 `BookInfoViewModel.kt:751-760` 写库后 `currentBook = it`。
          onBookVariableSaved: (variable: string) => this.syncSelectedBookVariable(variable),
          onToggleSplitLongChapter: () => { void this.toggleSplitLongChapter(); },
          onChooseCover: () => this.chooseBookCover(),
          onSelectCoverUrl: (coverUrl: string) => { void this.applyBookCoverUrl(coverUrl); },
          // H2-7/H2-8：网页书文件导入。
          onImportWebFile: (uri: string, openAfterImport: boolean) =>
            this.importWebFile(uri, openAfterImport),
          onImportWebArchiveEntries: (archiveUri: string, entryNames: string[], openAfterImport: boolean) =>
            this.importWebArchiveEntries(archiveUri, entryNames, openAfterImport),
          // A23：关联书籍。开关本体在外观页，这里只把当前值下发给详情页做兜底判定。
          relatedBooksAuthorFallback: this.bookInfoAuthorSearchFallback,
          // 点关联书籍里的一本 → 走「未上架书目」那条链路（上游 RelatedBookClick → OpenBookInfo）。
          onOpenRelatedBook: (item: SearchBookItem) => this.openRelatedBookInfo(item),
          onOpenRelatedBooksMore: (title: string, sourceUrl: string, exploreUrl: string) =>
            this.openRelatedBooksExplore(title, sourceUrl, exploreUrl),
          onRestoreCover: () => this.restoreBookCover(),
          onSaveMetadata: (title: string, author: string, category: string, description: string,
            remark: string, customTag: string, groupNames: string[], bookType: BookMediaType, fixedType: boolean) =>
            this.saveBookMetadata(title, author, category, description, remark, customTag, groupNames, bookType, fixedType),
          onOpenEditPage: () => { this.route = AppRoute.BOOK_INFO_EDIT; },
          onOpenCharacterList: () => this.openKnowledgeRoute(AppRoute.BOOK_CHARACTER_LIST),
          onOpenCharacterNetwork: () => this.openKnowledgeRoute(AppRoute.BOOK_CHARACTER_NETWORK),
          onOpenKnowledgeList: () => this.openKnowledgeRoute(AppRoute.BOOK_KNOWLEDGE_LIST),
          onOpenEventList: () => this.openKnowledgeRoute(AppRoute.BOOK_EVENT_LIST),
          onOpenCharacterDetail: (characterId: string) =>
            this.openKnowledgeRoute(AppRoute.BOOK_CHARACTER_DETAIL, characterId),
          onUnavailableAction: (message: string) => this.showUnavailableAction(message)
        })
        .transition(this.routeTransition())
        } else if (routeParam.route === AppRoute.BOOK_INFO_EDIT) {
        BookInfoEditPage({
          book: this.selectedBook,
          groups: this.bookGroups,
          coverSettings: this.coverSettings,
          followCoverColor: this.bookInfoFollowCoverColor,
          networkCoverBackground: this.bookInfoNetworkCoverBackground,
          defaultCoverBackground: this.bookInfoDefaultCoverBackground,
          onBack: () => { this.route = AppRoute.BOOK_INFO; },
          onSave: (title: string, author: string, category: string, description: string,
            remark: string, customTag: string, groupNames: string[], bookType: BookMediaType,
            fixedType: boolean, coverUrl: string) =>
            this.saveBookMetadata(title, author, category, description, remark, customTag, groupNames,
              bookType, fixedType, coverUrl),
          onChooseCover: () => this.chooseBookCover(),
          onRestoreCover: () => this.restoreBookCover(),
          onOpenCharacterList: () => this.openKnowledgeRoute(AppRoute.BOOK_CHARACTER_LIST),
          onOpenCharacterNetwork: () => this.openKnowledgeRoute(AppRoute.BOOK_CHARACTER_NETWORK),
          onOpenKnowledgeList: () => this.openKnowledgeRoute(AppRoute.BOOK_KNOWLEDGE_LIST),
          onOpenEventList: () => this.openKnowledgeRoute(AppRoute.BOOK_EVENT_LIST),
          onUnavailableAction: (message: string) => this.showUnavailableAction(message)
        })
        .transition(this.routeTransition())
        } else if (routeParam.route === AppRoute.BOOK_CHARACTER_LIST) {
        CharacterListPage({
          bookUrl: this.knowledgeBookUrl,
          onBack: () => { this.route = this.knowledgeReturnRoute; },
          onOpenDetail: (characterId: string) =>
            this.openKnowledgeRoute(AppRoute.BOOK_CHARACTER_DETAIL, characterId),
          onUnavailableAction: (message: string) => this.showUnavailableAction(message)
        })
        .transition(this.routeTransition())
        } else if (routeParam.route === AppRoute.BOOK_CHARACTER_DETAIL) {
        CharacterDetailPage({
          bookUrl: this.knowledgeBookUrl,
          characterId: this.knowledgeCharacterId,
          // 人物详情有两个来源：知识库人物列表、配音页角色卡。
          // `openKnowledgeRoute` 进入时已把 `knowledgeReturnRoute` 记成来源路由，
          // 所以从配音页进来时返回要回配音页，不能固定回人物列表。
          onBack: () => {
            this.route = this.knowledgeReturnRoute === AppRoute.PROFILE_SUBPAGE
              ? AppRoute.PROFILE_SUBPAGE : AppRoute.BOOK_CHARACTER_LIST;
          }
        })
        .transition(this.routeTransition())
        } else if (routeParam.route === AppRoute.BOOK_CHARACTER_NETWORK) {
        CharacterNetworkPage({
          bookUrl: this.knowledgeBookUrl,
          onBack: () => { this.route = this.knowledgeReturnRoute; },
          onOpenCharacterDetail: (characterId: string) =>
            this.openKnowledgeRoute(AppRoute.BOOK_CHARACTER_DETAIL, characterId)
        })
        .transition(this.routeTransition())
        } else if (routeParam.route === AppRoute.BOOK_KNOWLEDGE_LIST) {
        KnowledgeListPage({
          bookUrl: this.knowledgeBookUrl,
          onBack: () => { this.route = this.knowledgeReturnRoute; },
          onOpenEntry: (entryId: string) =>
            this.openKnowledgeRoute(AppRoute.BOOK_KNOWLEDGE_DETAIL, '', entryId)
        })
        .transition(this.routeTransition())
        } else if (routeParam.route === AppRoute.BOOK_KNOWLEDGE_DETAIL) {
        KnowledgeDetailPage({
          bookUrl: this.knowledgeBookUrl,
          entryId: this.knowledgeEntryId,
          onBack: () => { this.route = AppRoute.BOOK_KNOWLEDGE_LIST; }
        })
        .transition(this.routeTransition())
        } else if (routeParam.route === AppRoute.BOOK_EVENT_LIST) {
        EventListPage({
          bookUrl: this.knowledgeBookUrl,
          onBack: () => { this.route = this.knowledgeReturnRoute; },
          onOpenEvent: (eventId: string) =>
            this.openKnowledgeRoute(AppRoute.BOOK_EVENT_DETAIL, '', '', eventId)
        })
        .transition(this.routeTransition())
        } else if (routeParam.route === AppRoute.BOOK_EVENT_DETAIL) {
        EventDetailPage({
          bookUrl: this.knowledgeBookUrl,
          eventId: this.knowledgeEventId,
          onBack: () => { this.route = AppRoute.BOOK_EVENT_LIST; }
        })
        .transition(this.routeTransition())
        } else if (routeParam.route === AppRoute.RSS_ARTICLES) {
        RssArticleListPage({
          sourceUrl: this.rssSourceUrl,
          initialSortUrl: this.rssSortUrl,
          searchKey: this.rssSearchKey,
          onBack: () => { this.route = AppRoute.SUBSCRIPTIONS; },
          onOpenRead: (title: string, origin: string, link: string, openUrl: string) =>
            this.openRssRead(title, origin, link, openUrl)
        })
        .transition(this.routeTransition())
        } else if (routeParam.route === AppRoute.RSS_READ) {
        RssReadPage({
          title: this.rssReadTitle,
          origin: this.rssSourceUrl,
          link: this.rssReadLink,
          openUrl: this.rssReadOpenUrl,
          startPage: this.rssReadStartPage,
          onBack: () => { this.route = AppRoute.RSS_ARTICLES; },
          onOpenExploreShow: (title: string, sourceUrl: string, exploreUrl: string) =>
            this.openRelatedBooksExplore(title, sourceUrl, exploreUrl),
          onOpenSort: (sortName: string, sortUrl: string) =>
            this.openRssArticles(this.rssSourceUrl, sortUrl),
          onOpenSearch: (key: string, sourceUrl: string) =>
            this.openRssArticles(sourceUrl, '', key)
        })
        .transition(this.routeTransition())
        } else if (routeParam.route === AppRoute.LOCAL_BOOK_IMPORT) {
        LocalBookImportPage({
          candidates: this.localBookImportCandidates,
          archiveUri: this.localBookArchiveUri,
          archiveTitle: this.localBookArchiveTitle,
          onBack: () => {
            this.localBookImportCandidates = [];
            this.localBookArchiveUri = '';
            this.localBookArchiveTitle = '';
            this.route = AppRoute.BOOKSHELF;
          },
          onImportSelected: (uris: string[]) => this.importSelectedLocalBooks(uris),
          onImportArchiveEntries: (entryNames: string[]) => this.importArchiveEntries(entryNames)
        })
        .transition(this.routeTransition())
        } else if (routeParam.route === AppRoute.REMOTE_BOOK) {
        RemoteBookPage({
          books: this.books,
          onBack: () => {
            this.route = AppRoute.BOOKSHELF;
          },
          onOpenBook: (book: Book) => this.openBook(book),
          onImportRemoteFile: (localPath: string, origin: string, fileName: string) =>
            this.importRemoteFile(localPath, origin, fileName),
          onMessage: (message: string) => this.showUnavailableAction(message)
        })
        .transition(this.routeTransition())
        } else if (routeParam.route === AppRoute.SUBSCRIPTION_RULES) {
        SubscriptionRulesPage({
          onBack: () => this.route = AppRoute.SUBSCRIPTIONS,
          onUnavailableAction: (message: string) => this.showUnavailableAction(message)
        })
        .transition(this.routeTransition())
        } else if (routeParam.route === AppRoute.SUBSCRIPTION_FAVORITES) {
        SubscriptionFavoritesPage({
          onBack: () => this.route = AppRoute.SUBSCRIPTIONS,
          onUnavailableAction: (message: string) => this.showUnavailableAction(message)
        })
        .transition(this.routeTransition())
        } else if (routeParam.route === AppRoute.SUBSCRIPTION_SOURCE_MANAGE) {
        SubscriptionSourceManagePage({
          onBack: () => this.route = AppRoute.SUBSCRIPTIONS,
          onUnavailableAction: (message: string) => this.showUnavailableAction(message)
        })
        .transition(this.routeTransition())
        } else if (routeParam.route === AppRoute.READER || routeParam.route === AppRoute.CATALOG ||
        routeParam.route === AppRoute.CATALOG_FULLSCREEN ||
        (routeParam.route === AppRoute.READER_SETTINGS && this.settingsReturnRoute === AppRoute.READER) ||
        routeParam.route === AppRoute.READ_ALOUD_SETTINGS) {
        Stack() {
          // 阅读设置是异步载入的（restoreReaderSettings 不能 await，aboutToAppear 是同步生命周期），
          // 设置没到位就开门会让阅读页先用默认值排一遍版，数值到达后再整页跳一次。
          // 上游 ReadBookActivity 也是把配置装好再起 UI，这里同样先给占位。
          // 私密闸门（i 表 I-27）：上游 `MainNavGraph.kt:851-870` 在 `entry<MainRouteReadBook>`
          // 里先套 `PrivateReadGate`，未授权时阅读器根本不会被组合（也就没有加载正文的机会）。
          if (routeParam.route === AppRoute.READER && this.readerGateLocked()) {
            this.ReaderLockedPanel()
          } else if (this.readerSettingsLoaded || routeParam.route !== AppRoute.READER) {
          ReaderPage({
            startAtChapterBeginning: this.readerStartAtChapterBeginning,
            // 共享元素键：由书架卡片算好（见 data/BookCoverSharedElement.ets），
            // 对齐上游 MainNavGraph.kt:976 把 route.sharedCoverKey 传给阅读页。
            sharedCoverKey: this.readerSharedCoverKey,
            book: this.selectedBook,
            bookmarks: this.readerBookmarks,
            markings: this.readerMarkings.filter((marking: ReaderMarking) =>
              marking.bookId === this.selectedBook.id && marking.chapterIndex ===
                Math.max(0, this.selectedBook.chapterIndex ??
                  appContainer().book.cachedChapterTitles(this.selectedBook).indexOf(this.selectedChapter))),
            chapterTitle: this.selectedChapter,
            replaceRules: this.replaceRules,
            content: this.readerContent,
            // 批8 D 组（:923）：当前排版名与可选排版名（= 背景样式名），供高亮规则按 configName 过滤。
            currentConfigName: this.currentReaderConfigName(),
            availableConfigNames: this.backgroundStyles.map((style: ReaderBackgroundStyle) => style.name),
            fontSize: this.readerFontSize,
        paragraphSpacing: this.readerParagraphSpacing,
        lineSpacing: this.readerLineSpacing,
        letterSpacing: this.readerLetterSpacing,
        paragraphIndent: this.readerParagraphIndent,
            textFontPath: this.readerTextFont,
            titleFontPath: this.readerTitleFont,
            systemTypefaces: this.readerSystemTypefaces,
              textItalic: this.readerTextItalic,
              textBold: this.readerTextBold,
              textShadow: this.readerTextShadow,
              shadowRadius: this.readerShadowRadius,
              shadowDx: this.readerShadowDx,
              shadowDy: this.readerShadowDy,
              underline: this.readerUnderline,
              dottedLine: this.readerDottedLine,
              textShadowColor: this.readerTextShadowColor,
              textShadowColorN: this.readerTextShadowColorN,
              underlineColor: this.readerUnderlineColor,
              underlineColorNight: this.readerUnderlineColorNight,
              underlineHeight: this.readerUnderlineHeight,
              underlinePadding: this.readerUnderlinePadding,
              underlineExtend: this.readerUnderlineExtend,
              useUnderline: this.readerUseUnderline,
              readUrlInBrowser: this.readerReadUrlInBrowser,
              dottedBase: this.readerDottedBase,
              dottedRatio: this.readerDottedRatio,
        textFullJustify: this.readerTextFullJustify,
        textBottomJustify: this.readerTextBottomJustify,
            imageStyle: this.selectedBook.imageStyle ?? 'DEFAULT',
            paperColor: this.getPaperColor(),
            readingTextColor: this.getReadingTextColorSetting(),
            textAccentColor: this.getTextAccentColorSetting(),
            readerBackgroundImage: this.getReaderBackgroundImage(),
            backgroundAlpha: this.readerBgAlpha,
            // 标题排版十四个字段（上游 ReadBookConfig.kt:596-608）。
            titleMode: this.readerTitleMode,
            titleSize: this.readerTitleSize,
            titleSizeRelative: this.readerTitleSizeRelative,
            titleTopSpacing: this.readerTitleTopSpacing,
            titleBottomSpacing: this.readerTitleBottomSpacing,
            titleColor: this.readerTitleColor,
            titleColorNight: this.readerTitleColorNight,
            titleBold: this.readerTitleBold,
            titleLineSpacingExtra: this.readerTitleLineSpacingExtra,
            titleLineSpacingSub: this.readerTitleLineSpacingSub,
            titleSegType: this.readerTitleSegType,
            titleSegScaling: this.readerTitleSegScaling,
            titleSegDistance: this.readerTitleSegDistance,
            titleSegFlag: this.readerTitleSegFlag,
            darkStatusIcon: this.getDarkStatusIconSetting(),
            readerNightMode: this.readerNightMode,
            eyeProtectionActive: this.isEyeProtectionActive(),
            showControlsOnAppear: this.readerControlsOpenOnReturn,
            onControlsShown: (): void => { this.readerControlsOpenOnReturn = false; },
            showBottomActionText: this.showReaderBottomActionText,
            bottomIconStyle: this.readerBottomIconStyle,
            bottomItemsPerRow: this.readerBottomItemsPerRow,
            bottomRowCount: this.readerBottomRowCount,
            bottomActions: this.readerBottomActions,
            topActions: this.readerTopActions,
            moreActions: this.readerMoreActions,
            progressBehavior: this.readerProgressBehavior,
            readSliderMode: this.readerReadSliderMode,
            pageTouchSlop: this.readerPageTouchSlop,
            paddingSettings: this.readerPaddingSettings,
            screenOrientation: this.readerScreenOrientation,
            keepLight: this.readerKeepLight,
            volumeKeyPage: this.readerVolumeKeyPage,
            volumeKeyPageOnPlay: this.readerVolumeKeyPageOnPlay,
            keyPageOnLongPress: this.readerKeyPageOnLongPress,
            noAnimScrollPage: this.readerNoAnimScrollPage,
            prevKeys: this.readerPrevKeys,
            nextKeys: this.readerNextKeys,
            mouseWheelPage: this.readerMouseWheelPage,
            expandTextMenu: this.readerExpandTextMenu,
            showSelectMenuIcon: this.readerShowSelectMenuIcon,
            textSelectMenuConfig: this.readerTextSelectMenuConfig,
            doubleHorizontalPage: this.readerDoubleHorizontalPage,
            dayNightReminderText: this.readerDayNightReminderText,
            dayNightReminderTargetNight: this.readerDayNightReminderTargetNight,
            onAcceptDayNightReminder: () => this.acceptReaderDayNightReminder(),
            onDismissDayNightReminder: () => this.dismissReaderDayNightReminder(),
            readBrightness: this.readerReadBrightness,
            onReadBrightnessChange: (value: number) => this.setReaderReadBrightness(value),
            showBrightnessView: this.readerShowBrightnessView,
            brightnessVwPos: this.readerBrightnessVwPos,
            brightnessAuto: this.readerBrightnessAuto,
            readBodyToLh: this.readerReadBodyToLh,
            useZhLayout: this.readerUseZhLayout,
            paddingDisplayCutouts: this.readerPaddingDisplayCutouts,
            readMenuBottomCornerRadius: this.readerReadMenuBottomCornerRadius,
            readMenuFloatingBottomBar: this.readerReadMenuFloatingBottomBar,
            readMenuBottomBarBlurMode: this.readerReadMenuBottomBarBlurMode,
            readMenuBottomBarBlurStyle: this.readerReadMenuBottomBarBlurStyle,
            readMenuBottomBarLiquidGlassButtons: this.readerReadMenuBottomBarLiquidGlassButtons,
            readMenuBlurAlpha: this.readerReadMenuBlurAlpha,
            readMenuTopBarTitleCapsule: this.readerReadMenuTopBarTitleCapsule,
            titleBarMode: this.readerTitleBarMode,
            titleBarCompact: this.readerTitleBarCompact,
            titleBarIconStyle: this.readerTitleBarIconStyle,
            readMenuTopBarBlurMode: this.readerReadMenuTopBarBlurMode,
            readMenuTopBarBlurStyle: this.readerReadMenuTopBarBlurStyle,
            readMenuTopBarLiquidGlassButtons: this.readerReadMenuTopBarLiquidGlassButtons,
            readMenuTopBarMergeButtons: this.readerReadMenuTopBarMergeButtons,
            readBarStyle: this.readerReadBarStyle,
            // 菜单 style 空串=跟随系统，回落应用主题 paletteStyle（上游 ReadBookColorTheme.kt:254 的 defaultPaletteStyle）
            readMenuPaletteStyle: this.readerMenuPaletteStyle.length > 0
              ? this.readerMenuPaletteStyle : this.themeCustomColors.paletteStyle,
            readMenuColorMode: this.readerMenuColorMode,
            readMenuBgColor: this.readerMenuBgColor,
            readMenuBgColorNight: this.readerMenuBgColorNight,
            readMenuContainerColor: this.readerMenuContainerColor,
            readMenuContainerColorNight: this.readerMenuContainerColorNight,
            readMenuAccentColor: this.readerMenuAccentColor,
            readMenuAccentColorNight: this.readerMenuAccentColorNight,
            readMenuBorderWidth: this.readerMenuBorderWidth,
            readMenuBorderColor: this.readerMenuBorderColor,
            readMenuBorderColorNight: this.readerMenuBorderColorNight,
            readMenuBlurRadius: this.readerMenuBlurRadius,
            readMenuTextColor: this.readerMenuTextColor,
            readMenuTextColorNight: this.readerMenuTextColorNight,
            readMenuBlurColor: this.readerMenuBlurColor,
            readMenuBlurColorNight: this.readerMenuBlurColorNight,
            showTitleBarIcons: this.readerShowTitleBarIcons,
            titleBarIconPosition: this.readerTitleBarIconPosition,
            readMenuFloatingIconLiquidGlass: this.readerReadMenuFloatingIconLiquidGlass,
            floatingIcons: this.readerFloatingIcons,
            titleBarCustomIcons: this.readerTitleBarCustomIcons,
            readMenuCustomIcons: this.readerReadMenuCustomIcons,
            showMenuIcon: this.readerShowMenuIcon,
            showReadTitleAddition: this.readerShowReadTitleAddition,
            menuAlpha: this.readerMenuAlpha,
            readingAnchorAvailable: this.readerReadingAnchorEnabled && this.readerAnchorJumpCount >= 2,
            readingAnchorEnabled: this.readerReadingAnchorEnabled,
            readAloudDetachReminderEnabled: this.readerReadAloudDetachReminderEnabled,
        swipeToAddBookmark: this.readerSwipeToAddBookmark,
        bookmarkBadgeSize: this.readerBookmarkBadgeSize,
        bookmarkBadgeImage: this.readerBookmarkBadgeImage,
        selectText: this.readerSelectText,
        selectVibrator: this.readerSelectVibrator,
            clickImageBehavior: this.readerClickImageBehavior,
            clickRegionActions: this.readerClickRegionActions,
            hideStatusBar: this.readerHideStatusBar,
            hideNavigationBar: this.readerHideNavigationBar,
            imagePreviewCloseRevision: this.readerImagePreviewCloseRevision,
            selectionMenuCloseRevision: this.readerSelectionMenuCloseRevision,
            onSelectionMenuVisibilityChange: (visible: boolean): void => {
              this.readerSelectionMenuOpen = visible;
            },
            quickMarkCloseRevision: this.readerQuickMarkCloseRevision,
            onQuickMarkVisibilityChange: (visible: boolean): void => {
              this.readerQuickMarkOpen = visible;
            },
            onOpenImagePreview: (_uri: string): void => { this.readerImagePreviewOpen = true; },
            onCloseImagePreview: (): void => this.closeReaderImagePreview(),
            pageAnimation: this.readerPageAnimation,
            themePaletteIndex: this.themePaletteIndex,
            pageAnimationEInk: this.readerPageAnimationEInk,
            animationSpeed: this.readerAnimationSpeed,
            infoSettings: this.readerInfoSettings,
            autoReadSpeedSeconds: this.autoReadSpeed,
            onAutoReadSpeedChange: (seconds: number) => this.setAutoReadSpeed(seconds),
            onReadSessionStart: () => this.startReaderSession(),
            onReadSessionPulse: () => this.pulseReaderSession(),
            onReadSessionStop: () => this.stopReaderSession(),
            onStartAtChapterBeginningResolved: () => this.readerStartAtChapterBeginning = false,
            onBack: () => this.route = this.readerReturnRoute,
            onRestoreReadingAnchor: () => this.restoreReaderAnchor(),
            onKeepReadingAnchor: () => this.discardReaderAnchor(),
            onOpenCatalog: () => { this.openReaderBookNavigation(1, false); },
            onOpenBookInfo: () => this.openReaderBookNavigation(0, false),
            onOpenBookInfoDirect: () => this.openReaderBookNavigation(0, true),
            onBrightnessAutoChange: (auto: boolean) => this.setReaderBrightnessAuto(auto),
            onBrightnessVwPosChange: (position: string) => this.setReaderBrightnessVwPos(position),
            onImageStyleChange: (imageStyle: string) => this.setReaderImageStyle(imageStyle),
            onPageAnimationChange: (animation: number) => this.setReaderPageAnimation(animation),
            onPageAnimChange: (animation: number) => this.setReaderPageAnim(animation),
            onSimulatedReadingChange: (enabled: boolean, startDate: string, startChapter: number,
              dailyChapters: number) => this.setReaderSimulatedReading(enabled, startDate, startChapter, dailyChapters),
            onOpenSettings: () => this.openReaderSettings(),
            onOpenBottomActionConfig: () => this.openReaderSettings(true),
            onCharsetChange: (charset: string) => this.setReaderCharset(charset),
            onOpenSearchContent: (q?: string) => this.openReaderSearch(q ?? ''),
            searchNavItems: this.readerSearchNavItems,
            searchNavIndex: this.readerSearchNavIndex,
            onOpenSearchNavItem: (index: number) => this.openReaderSearchNavItem(index),
            onCloseSearchResult: () => this.closeReaderSearchNav(),
            onOpenReadAloud: () => this.openReadAloudSettings(),
            onToggleReadAloud: () => { this.toggleReadAloud(); },
            onReadAloudFromPosition: (position: number) => { this.toggleReadAloud(position); },
            onReadAloudPrevParagraph: () => this.onAloudPrevious(),
            onReadAloudNextParagraph: () => this.onAloudNext(),
            onReadAloudPauseToggle: () => this.onAloudPauseToggle(),
            onRegisterVisibleBodyTextPosition: (provider: () => ReaderVisibleTextPosition | undefined) => {
              this.visibleBodyTextProvider = provider;
            },
            onReaderPageChanged: () => { this.readerPageChangedSinceAloudPause = true; this.scheduleChapterPreDownload(); },
            onOpenReadAloudDefaultInterface: () => this.openReadAloudDefaultInterface(),
            readAloudSpan: this.readAloudSpan,
            // 批6：朗读胶囊 —— 只做应用内浮层，退出阅读器即消失。
            readAloudActive: this.readAloudActive,
            capsuleAloudState: this.aloudStateNum,
            readAloudCapsuleSettings: this.readAloudSettings,
            onCapsulePauseToggle: () => this.onAloudPauseToggle(),
            onCapsuleStop: () => this.onAloudStop(),
            onCapsuleOpenPlayer: () => this.openReadAloudPlayer(),
            onOpenTocRule: () => this.openProfileDetail(ProfileRoute.TXT_TOC_RULE_PREVIEW),
            // 批10（:569）标题胶囊右端的书源圆点：有源才画，点它弹书源下拉。
            bookSourceName: this.readerBookSourceName(),
            bookSourceCustomButton: this.readerBookSourceCustomButton(),
            bookSourceLoginUrl: this.readerBookSourceLoginUrl(),
            chapterPayable: this.readerChapterPayable(),
            onOpenSourceLogin: () => this.openReaderSourceLogin(),
            onOpenChapterPay: () => this.requestReaderChapterPay(),
            onOpenSourceEdit: () => this.openReaderSourceEdit(),
            onDisableSource: () => this.disableReaderBookSource(),
            onRunSourceCustomButton: (longClick: boolean) => { void this.runReaderSourceCustomButton(longClick); },
            onOpenWebPage: (url: string) => { this.openSourceWeb(url); },
            onReadUrlInBrowserChange: (enabled: boolean) => { this.setReaderReadUrlInBrowser(enabled); },
            // 批10（:570）长按换源 / 刷新格子的二级菜单四动作。
            onOpenChangeSource: () => { this.changeSourceBook = this.selectedBook; },
            onOpenChapterChangeSource: () => this.showUnavailableAction('更换本章源尚未迁移：本地没有单章换源面板'),
            onRefreshCurrentChapter: () => { void this.refreshReaderCurrentChapter(); },
            onRefreshToc: () => { void this.refreshReaderToc(); },
            onRefreshAfterChapter: () => { void this.refreshReaderAfterChapter(); },
            onToggleNightMode: () => this.toggleReaderNightMode(),
            onToggleEyeProtection: () => this.toggleEyeProtection(),
            onToggleMultiRoleCast: () => { void this.toggleReaderMultiRoleCast(); },
            onOpenVoiceCasting: () => this.openBookVoiceCastingPage(),
            onOpenAiChat: () => this.openReaderAiChat(),
            onMoreActionsChange: (actions: ReaderMoreActionConfig[]) => this.setReaderMoreActions(actions),
            onUnavailableAction: (message: string) => this.showUnavailableAction(message),
            onProgressChange: (bookId: string, chapterIndex: number, progress: number,
              position: number, androidCoordinate: boolean) =>
              this.acceptReaderProgress(bookId, chapterIndex, progress, position, androidCoordinate),
            onAddBookmark: (position: number, pageText: string) => this.requestAddReaderBookmark(position, pageText),
            onOpenMarking: (markingId: string) => { this.editReaderMarking(markingId); },
            onCreateMarking: (position: number, endPosition: number, text: string) =>
              this.requestCreateReaderMarking(position, endPosition, text),
            // 批5（:127）行内快速标记面板的两个动作：应用/删除，都不经过标记编辑 Sheet
            onApplyQuickMarking: (position: number, endPosition: number, text: string,
              effect: ReaderMarkingEffect, color: string, note: string, existingId: string) =>
              this.applyReaderMarkingFromSelection(position, endPosition, text, effect, color, note, existingId),
            onDeleteQuickMarking: (markingId: string) => this.deleteQuickMarkingById(markingId),
            lastMarkingStyle: this.readerLastMarkingStyle,
            onToggleCurrentPageBookmark: (start: number, end: number, pageText: string) =>
              this.toggleReaderBookmarkForPage(start, end, pageText),

            onSaveChapterContent: (chapterIndex: number, title: string, body: string) => {
              this.saveReaderChapterContent(chapterIndex, title, body);
            },
            onToggleReSegment: (enabled: boolean) => this.setReaderReSegment(enabled),
            onToggleDelTag: (tag: number, enabled: boolean) => this.setReaderDelTag(tag, enabled),
            onOpenReplaceRules: () => this.openProfileDetail(ProfileRoute.REPLACE_RULES),
            onOpenReplaceRulesWithPattern: (pattern: string) => this.openReplaceRuleEditorWithPattern(pattern),
            onReplaceRulesRefresh: () => this.replaceRules = appContainer().replaceRule.getAll(),
            replaceEnabled: this.readerReplaceEnabled,
            replaceUsesDefault: this.readerReplaceUsesDefault,
            onReplaceEnabledChange: (enabled: boolean) => this.setReaderReplaceEnabled(enabled),
            onReplaceResetToDefault: () => this.resetReaderReplaceToDefault(),
            onRuleEnabledChange: (id: number, enabled: boolean) => this.setReplaceRuleEnabled(id, enabled),
            onRuleMove: (draggedId: number, anchorId: number, afterAnchor: boolean) => this.moveReplaceRuleByAnchor(draggedId, anchorId, afterAnchor),
            onContentProcessToggle: (id: string, enabled: boolean) => this.setReaderContentProcessEnabled(id, enabled),
            onContentProcessDelete: (id: string) => this.deleteReaderContentProcess(id),
            bookmarkTargetPosition: this.readerBookmarkTargetPosition,
            bookmarkTargetRevision: this.readerBookmarkTargetRevision,
            onBookmarkTargetConsumed: () => this.readerBookmarkTargetPosition = -1,
            onSelectChapterIndex: (chapterIndex: number) => {
              const chapters = appContainer().book.cachedChapterTitles(this.selectedBook);
              const title = chapters[chapterIndex];
              if (title !== undefined) {
                this.selectChapter(title, chapterIndex);
              } else {
                const currentIndex = this.selectedBook.chapterIndex ?? chapters.indexOf(this.selectedChapter);
                this.showUnavailableAction(chapterIndex < currentIndex ? '没有上一页' : '没有下一页');
              }
            },
            onTurnChapterBoundary: (delta: number) => {
              const chapters = appContainer().book.cachedChapterTitles(this.selectedBook);
              const currentIndex = this.selectedBook.chapterIndex ?? chapters.indexOf(this.selectedChapter);
              const targetIndex = currentIndex + delta;
              const targetTitle = chapters[targetIndex];
              if (targetTitle !== undefined) {
                this.selectChapter(targetTitle, targetIndex, delta < 0 ? 100 : 0);
              } else {
                this.showUnavailableAction(delta < 0 ? '没有上一页' : '没有下一页');
              }
            },
            // 页层批次 4：滚动模式邻章预排。阅读页在章末之前先要一章，
            // 宿主读完经 adjacentChapterPayload（章号 \u0000 正文）一次送回。
            adjacentChapterPayload: this.readerAdjacentChapterPayload,
            onRequestAdjacentChapter: (chapterIndex: number) => {
              this.requestAdjacentChapter(chapterIndex);
            },
            // C-32：底栏内嵌子路由。上游把阅读设置放在底栏 Surface 内部展开
            // （ReadBookMenuBar.kt:374 expanded = route != Main），四组展开态参数
            // 都作用在同一个 Surface 上，所以设置面板由插槽传入而不是独立路由。
            menuRouteExpanded: this.readerMenuRouteOpen,
            settingsSlot: () => { this.readerSettingsSlot() },
            onCloseMenuRoute: () => this.closeReaderMenuRoute(),
          })
          } else {
            // 设置还没载入完：给一张与阅读页同色的空白占位，不闪别的排版。
            Column()
              .width('100%')
              .height('100%')
              .backgroundColor(this.getPaperColor())
              .justifyContent(FlexAlign.Center)
              .alignItems(HorizontalAlign.Center)
            LoadingProgress()
              .width(28)
              .height(28)
              .color(this.themeColorAccent)
          }
          if (routeParam.route === AppRoute.CATALOG || routeParam.route === AppRoute.CATALOG_FULLSCREEN) {
            CatalogPage({
              // 全屏形态 = 上游 useNewTocSheet 关闭时走的 TocScreen；弹层形态 = ReaderBookSheet。
              fullscreen: routeParam.route === AppRoute.CATALOG_FULLSCREEN,
              // 弹层形态落在宿主指定的页签（上游 `ReadBookSheet.BookNavigation(tab)`）。
              initialTab: this.readerCatalogInitialTab,
              isSplitLongChapter: this.selectedBook.splitLongChapter !== false,
              ascending: this.selectedBook.reverseToc !== true,
              book: this.selectedBook,
              selectedChapter: this.selectedChapter,
              bookmarks: this.readerBookmarks.filter((bookmark: ReaderBookmark) => bookmark.bookId === this.selectedBook.id),
              markings: this.readerMarkings.filter((marking: ReaderMarking) => marking.bookId === this.selectedBook.id),
              useTitleReplacement: this.readerTocUseReplace,
              showWordCount: this.readerTocShowWordCount,
              onBack: () => this.route = this.catalogReturnRoute,
              // 目录页书封/书名点击进详情，返回时回到目录。
              // 不动 catalogReturnRoute：否则「目录 → 详情 → 目录 → 返回」会回到详情，形成来回跳。
              onOpenBookInfo: () => {
                this.bookInfoReturnRoute = AppRoute.CATALOG;
                this.route = AppRoute.BOOK_INFO;
              },
              onOpenBookmark: (bookmarkId: string) => this.openReaderBookmark(bookmarkId),
              onEditBookmark: (bookmarkId: string) => this.editReaderBookmark(bookmarkId),
              onOpenMarking: (markingId: string) => this.openReaderMarking(markingId),
              onEditMarking: (markingId: string) => this.editReaderMarking(markingId),
              onTitleReplacementChange: (enabled: boolean) => this.setReaderTocUseReplace(enabled),
              onShowWordCountChange: (enabled: boolean) => this.setReaderTocShowWordCount(enabled),
              onExportBookmarks: (isMarkdown: boolean) => this.exportReaderBookmarks(isMarkdown),
              onRefreshToc: (): void => { this.refreshCurrentToc(); },
              onReverseTocChange: (reverse: boolean): void => { this.toggleReverseToc(reverse); },
              onOpenReplaceRules: (): void => this.openProfileDetail(ProfileRoute.REPLACE_RULES),
              onOpenTxtTocRules: (): void => this.openProfileDetail(ProfileRoute.TXT_TOC_RULE_PREVIEW),
              onUnavailableAction: (message: string) => this.showUnavailableAction(message),
              onAddBookmarksForChapters: (indexes: number[]) => this.addReaderBookmarksForChapters(indexes),
              onDownloadSelectedChapters: (indexes: number[]) => this.downloadSelectedChapters(indexes),
              onDeleteAssignmentsForChapters: (indexes: number[]) => { void this.deleteAssignmentsForChapters(indexes); },
              onDeleteAudioDownloadsForChapters: (indexes: number[]) => { void this.deleteAudioDownloadsForChapters(indexes); },
              // 全屏目录页（TocScreen）下拉与 FAB 多出来的四个动作。
              onOpenReplaceRuleList: (): void => this.openProfileDetail(ProfileRoute.REPLACE_RULES),
              onAddReplaceRule: (scopeName: string) => this.openReplaceRuleEditorForTitle(scopeName),
              onToggleSplitLongChapter: (): void => { void this.toggleSplitLongChapter(); },
              onDownloadAllChapters: (): void => { this.downloadAllChapters(); },
              onSelectChapter: (chapterIndex: number) => {
              const chapterTitle = appContainer().book.cachedChapterTitles(this.selectedBook)[chapterIndex];
              if (chapterTitle !== undefined) {
                this.selectChapter(chapterTitle, chapterIndex);
              }
            }
            })
          }
          if (this.markingEditor !== undefined) {
            ReaderMarkingEditor({
              marking: this.markingEditor,
              isNew: this.markingEditorIsNew,
              lastMarkingStyle: this.readerLastMarkingStyle,
              onSave: (effect: ReaderMarkingEffect, color: string, note: string) =>
                this.saveReaderMarking(effect, color, note),
              onDelete: () => this.deleteReaderMarking(),
              onClose: () => this.markingEditor = undefined
            })
          }
          if (routeParam.route === AppRoute.READ_ALOUD_SETTINGS) {
            Stack() {
              ReaderAloudSettingsPage({
                aloudState: this.aloudStateNum,
                unitIndex: this.aloudUnitIndex,
                unitTotal: this.aloudUnitTotal,
                initialRate: this.readAloudSettings.ttsSpeechRate,
                followSys: this.readAloudSettings.ttsFollowSys,
                initialTimerLabel: this.readAloudSettings.timerMode === 'minute'
                  ? (this.readAloudSettings.ttsTimer > 0 ? `${this.readAloudSettings.ttsTimer} 分钟后停止` : '关闭')
                  : (this.readAloudSettings.timerChapters > 0 ? `${this.readAloudSettings.timerChapters} 章后停止` : '关闭'),
                onBack: () => this.returnToReaderMenu(),
                onOpenMainMenu: () => this.returnToReaderMenu(),
                // 上游朗读面板的目录入口发的也是 `ReadBookIntent.OpenChapterList`
                // （`ReadBookMenuBar.kt:864-867`），与阅读页菜单同一个 intent，走同一条二分支。
                onOpenCatalog: () => { this.openReaderBookNavigation(1, false); },
                // 背景音乐总音量（上游 `state.bgmVolume`，0..1）：初值取 BgmPoolStore 的持久值，
                // 松手写回同一处——上游 `ReadAloudDelegate.setBgmVolume` 只写 prefs + 刷状态，
                // 正在播的配乐靠 `BgmPoolStore.volumeVersion` 发现改动、即时跟着变。
                initialMusicVolume: this.aloudBgmVolume * 100,
                onBgmVolumeCommit: (value: number) => { this.onAloudBgmVolumeChange(value); },
                onPrevious: () => this.onAloudPrevious(),
                onPauseToggle: () => this.onAloudPauseToggle(),
                onStop: () => this.onAloudStop(),
                onNext: () => this.onAloudNext(),
                onTurnChapter: (delta: number) => this.turnReadAloudChapter(delta),
                onRateChange: (rate: number) => this.onAloudRateChange(rate),
                onFollowSysChange: (follow: boolean) => this.onAloudFollowSysChange(follow),
                // 经典面板的定时项沿用同一份设置，第 4 参透传「到点读完本章」当前值。
                onTimerChange: (mode: string, minutes: number, chapters: number) =>
                  this.onAloudTimerChange(mode, minutes, chapters,
                    this.readAloudSettings.finishCurrentChapterAfterTimer),
                onOpenConfig: () => { this.showAloudConfig = true; },
                onOpenPlayer: () => this.openReadAloudPlayer(),
                onGoToBackground: () => this.goReadAloudBackground()
              })
              if (this.showAloudConfig) {
                ReadAloudConfigPanel({
                  settings: this.readAloudSettings,
                  onBack: () => { this.showAloudConfig = false; },
                  onSettingsChange: (settings: ReadAloudSettingsSnapshot) => this.onAloudSettingsChange(settings),
                  onResetCapsulePosition: () => this.onCapsuleResetPosition(),
                  onOpenEngine: () => { this.showAloudConfig = false; this.showReadAloudPlayer = false; this.openAloudEnginePage(); },
                  onOpenTtsCache: () => {
                    this.showAloudConfig = false;
                    this.showReadAloudPlayer = false;
                    this.profileSettingsReturn = ProfileRoute.APP_ALOUD_SETTINGS;
                    this.profileSubpage = ProfileRoute.TTS_CACHE;
                    this.route = AppRoute.PROFILE_SUBPAGE;
                  },
                  onOpenVoiceCasting: () => {
                    this.showAloudConfig = false;
                    this.showReadAloudPlayer = false;
                    this.openBookVoiceCastingPage();
                  },
                  onOpenVoicePool: () => {
                    this.showAloudConfig = false;
                    this.showReadAloudPlayer = false;
                    this.openVoicePoolPage();
                  },
                  onOpenBgmPool: () => {
                    this.showAloudConfig = false;
                    this.showReadAloudPlayer = false;
                    this.openBgmPoolPage();
                  }
                })
              }
            }
            .width('100%').height('100%')
          }
        }.width('100%').height('100%')
          .transition(this.readerRouteTransition())
        } else if (routeParam.route === AppRoute.READER_SEARCH) {
        ReaderSearchPage({
          book: this.selectedBook,
          bookTitle: this.selectedBook.title,
          initialQuery: this.readerSearchQuery,
          onReplaceRulesChanged: () => this.replaceRules = appContainer().replaceRule.getAll(),
          onBack: () => this.route = AppRoute.READER,
          onOpenResult: (chapterIndex: number, position: number,
            items: ReaderSearchNavItem[], index: number) =>
            this.openReaderSearchResult(chapterIndex, position, items, index),
          onUnavailableAction: (message: string) => this.showUnavailableAction(message)
        })
        .transition(this.routeTransition())
        } else if (routeParam.route === AppRoute.SEARCH) {
        SearchPage({
          books: this.books,
          groups: this.bookGroups,
          initialQuery: this.searchPageQuery,
          initialScope: this.searchPageScope,
          coverSettings: this.coverSettings,
          isNight: this.readerNightMode,
          onBack: () => this.route = this.searchReturnRoute,
          onOpenBookInfo: (item: SearchBookItem, sharedCoverKey: string) =>
            this.openRelatedBookInfoWithSharedKey(item, sharedCoverKey),
          onAddToShelf: (item: SearchBookItem) => this.addExploreBookToShelf(item),
          onResolveShelfConflict: (existingBookUrl: string, incomingBookUrl: string, mode: string,
            options: ChangeSourceMigrationOptions) =>
            this.resolveExploreShelfConflict(existingBookUrl, incomingBookUrl, mode, options),
          onOpenSourceManage: () => this.openProfileDetail(ProfileRoute.BOOK_SOURCE_MANAGE),
          onOpenBookshelfBook: (book: Book) => { void this.openBook(book); },
          onMessage: (message: string) => this.showUnavailableAction(message),
          onQueryPersist: (query: string) => this.searchPageQuery = query,
          onScopePersist: (_scopeRaw: string) => {}
        })
        .transition(this.routeTransition())
        } else if (routeParam.route === AppRoute.EXPLORE_SHOW) {
        ExploreShowRouteScreen({
          title: this.exploreShowTitle,
          sourceUrl: this.exploreShowSourceUrl,
          exploreUrl: this.exploreShowUrl,
          shelfBooks: this.books,
          coverSettings: this.coverSettings,
          isNight: this.readerNightMode,
          exploreFilterState: this.coverSettings.exploreFilterState,
          onBack: () => this.route = this.exploreShowReturnRoute,
          onBookClick: (item: SearchBookItem, sharedCoverKey: string) =>
            this.openRelatedBookInfoWithSharedKey(item, sharedCoverKey),
          onMessage: (message: string) => this.showUnavailableAction(message),
          onAddToShelf: (item: SearchBookItem) => this.addExploreBookToShelf(item),
          onResolveShelfConflict: (existingBookUrl: string, incomingBookUrl: string, mode: string,
            options: ChangeSourceMigrationOptions) =>
            this.resolveExploreShelfConflict(existingBookUrl, incomingBookUrl, mode, options)
        })
        .transition(this.routeTransition())
        } else if (routeParam.route === AppRoute.PROFILE_SUBPAGE) {
        if (this.profileSubpage === ProfileRoute.BOOK_SOURCE_MANAGE) {
          BookSourceManagePage({
            onBack: () => this.route = this.profileDetailReturnRoute,
            onUnavailableAction: (message: string) => this.showUnavailableAction(message),
            onOpenSourceSearch: (keyword: string, sourceUrl: string) => this.openSourceSearch(keyword, sourceUrl),
            onOpenSourceEdit: (sourceUrl: string) => this.openBookSourceEdit(sourceUrl),
            onOpenSourceLogin: (sourceUrl: string) => this.openSourceLogin(sourceUrl),
            onOpenSourceDebug: (sourceUrl: string) => this.openSourceDebug(sourceUrl)
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.BOOK_SOURCE_EDIT) {
          BookSourceEditPage({
            editingSource: this.editingBookSource,
            onBack: () => {
              this.editingBookSource = undefined;
              this.profileSubpage = ProfileRoute.BOOK_SOURCE_MANAGE;
            },
            onSaveSource: (source: BookSource, exitAfter: boolean) => this.saveBookSource(source, exitAfter),
            onOpenSourceSearch: (keyword: string, sourceUrl: string) => this.openSourceSearch(keyword, sourceUrl),
            onOpenSourceLogin: (sourceUrl: string) => this.openSourceLogin(sourceUrl),
            onClearSourceCookie: (sourceUrl: string) => this.clearSourceCookie(sourceUrl),
            onOpenSourceDebug: (sourceUrl: string) => this.openSourceDebug(sourceUrl),
            onUnavailableAction: (message: string) => this.showUnavailableAction(message)
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.REPLACE_RULES) {
          ReplaceRulesPage({
            onBack: () => this.route = this.profileDetailReturnRoute,
            onOpenEditor: () => {
              this.editingReplaceRule = undefined;
              this.profileSubpage = ProfileRoute.REPLACE_RULE_EDIT;
            },
            rules: this.replaceRules,
            groups: this.replaceRuleGroups(),
            sortMode: this.replaceRuleSortMode,
            onToggleRule: (id: number, enabled: boolean) => this.setReplaceRuleEnabled(id, enabled),
            onRemoveRule: (id: number) => this.removeReplaceRule(id),
            onEditRule: (id: number) => this.openReplaceRuleEditor(id),
            onMoveRule: (id: number, toTop: boolean) => this.moveReplaceRule(id, toTop),
            onRenameGroup: (oldName: string, newName: string) => this.renameReplaceRuleGroup(oldName, newName),
            onRemoveGroup: (name: string) => this.removeReplaceRuleGroup(name),
            onSortModeChange: (mode: string) => this.setReplaceRuleSortMode(mode),
            onImportRules: (text: string, source: string) => this.importReplaceRules(text, source),
            onExportRules: (rules: ReplaceRule[]) => this.exportReplaceRules(rules),
            onSetEnabledBatch: (ids: number[], enabled: boolean) => this.setReplaceRuleEnabledBatch(ids, enabled),
            onRemoveBatch: (ids: number[]) => this.removeReplaceRuleBatch(ids),
            onMoveBatch: (ids: number[], toTop: boolean) => this.moveReplaceRuleBatch(ids, toTop),
            onReorderRule: (fromId: number, toId: number) => this.reorderReplaceRule(fromId, toId),
            onUnavailableAction: (message: string) => this.showUnavailableAction(message)
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.REPLACE_RULE_EDIT) {
          ReplaceRuleEditPage({
            onBack: () => {
              this.editingReplaceRule = undefined;
              this.replaceRuleSeed = '';
              this.replaceRuleSeedScope = '';
              this.replaceRuleSeedScopeTitle = false;
              // 划词「替换」是从阅读页进来的：返回要回正文，而不是把人留在设置里的规则列表。
              if (this.profileDetailReturnRoute === AppRoute.READER) {
                this.route = AppRoute.READER;
              } else {
                this.profileSubpage = ProfileRoute.REPLACE_RULES;
              }
            },
            onSaveRule: (rule: ReplaceRule) => this.saveReplaceRule(rule),
            editingRule: this.editingReplaceRule,
            seedPattern: this.replaceRuleSeed,
            seedScope: this.replaceRuleSeedScope,
            seedScopeTitle: this.replaceRuleSeedScopeTitle,
            groups: this.replaceRuleGroups(),
            onRenameGroup: (oldName: string, newName: string) => this.renameReplaceRuleGroup(oldName, newName),
            onRemoveGroup: (name: string) => this.removeReplaceRuleGroup(name),
            onUnavailableAction: (message: string) => this.showUnavailableAction(message)
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.TXT_TOC_RULE_PREVIEW) {
          TxtTocRulePreviewPage({
            book: this.selectedBook,
            onBack: () => this.route = this.profileDetailReturnRoute,
            onApplyRule: (chapterRule: string, ruleName: string) => this.applyTocRule(chapterRule, ruleName),
            onOpenManagePage: () => this.profileSubpage = ProfileRoute.TXT_TOC_RULES,
            onUnavailableAction: (message: string) => this.showUnavailableAction(message)
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.TXT_TOC_RULES) {
          TxtTocRulesPage({
            onBack: () => this.route = this.profileDetailReturnRoute,
            onUnavailableAction: (message: string) => this.showUnavailableAction(message),
            rules: this.txtTocRules.map((rule: TxtTocRule): RuleListEntry => ({
              id: `${rule.id}`, title: rule.name, detail: rule.chapterRule, enabled: rule.enable
            })),
            sourceRules: this.txtTocRules,
            onSaveRule: (rule: TxtTocRule) => this.saveTxtTocRule(rule),
            onRemoveRule: (id: number) => this.removeTxtTocRule(id),
            onRemoveBatch: (ids: number[]) => this.removeTxtTocRuleBatch(ids),
            onToggleRule: (id: number, enabled: boolean) => this.setTxtTocRuleEnabled(id, enabled),
            onMoveRule: (id: number, direction: number) => this.moveTxtTocRule(id, direction),
            onMoveRuleToEdge: (id: number, toTop: boolean) => this.moveTxtTocRuleToEdge(id, toTop),
            onSetEnabledBatch: (ids: number[], enabled: boolean) => this.setTxtTocRuleEnabledBatch(ids, enabled),
            onImportBuiltin: () => this.importBuiltinTxtTocRules(),
            onImportRules: () => this.importTxtTocRules(),
            onExportRules: (rules: TxtTocRule[]) => this.exportTxtTocRules(rules)
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.DICTIONARY_RULES) {
          DictionaryRulesPage({
            onBack: () => this.route = this.profileDetailReturnRoute,
            onUnavailableAction: (message: string) => this.showUnavailableAction(message),
            rules: this.dictRules.map((rule: DictRule): RuleListEntry => ({
              id: rule.name, title: rule.name, detail: rule.urlRule, enabled: rule.enabled
            })),
            sourceRules: this.dictRules,
            onSaveRule: (rule: DictRule, isNew: boolean, originalName: string) =>
              this.saveDictRule(rule, isNew, originalName),
            onRemoveBatch: (names: string[]) => this.removeDictRuleBatch(names),
            onToggleRule: (name: string, enabled: boolean) => this.setDictRuleEnabled(name, enabled),
            onMoveRule: (name: string, direction: number) => this.moveDictRule(name, direction),
            onMoveRuleToEdge: (name: string, toTop: boolean) => this.moveDictRuleToEdge(name, toTop),
            onSetEnabledBatch: (names: string[], enabled: boolean) => this.setDictRuleEnabledBatch(names, enabled),
            onImportRules: (rules: DictRule[]) => this.importDictRules(rules),
            onExportRules: (rules: DictRule[]) => this.exportDictRules(rules)
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.DICTIONARY_RULE_EDIT) {
          DictionaryRuleEditPage({
            onBack: () => this.profileSubpage = ProfileRoute.DICTIONARY_RULES,
            onUnavailableAction: (message: string) => this.showUnavailableAction(message)
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.HIGHLIGHT_TAG_RULES) {
          HighlightTagRulesPage({
            onBack: () => this.route = this.profileDetailReturnRoute,
            onOpenEditor: () => this.profileSubpage = ProfileRoute.HIGHLIGHT_TAG_RULE_EDIT,
            onUnavailableAction: (message: string) => this.showUnavailableAction(message)
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.HIGHLIGHT_TAG_RULE_EDIT) {
          HighlightTagRuleEditPage({
            onBack: () => this.profileSubpage = ProfileRoute.HIGHLIGHT_TAG_RULES,
            onUnavailableAction: (message: string) => this.showUnavailableAction(message)
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.ALL_BOOKMARKS) {
          AllBookmarksPage({ books: this.getBookmarkBookSummaries(), entries: this.getBookmarkEntrySummaries(), onBack: () => this.route = this.profileDetailReturnRoute, onUnavailableAction: (message: string) => this.showUnavailableAction(message), onOpenBookmark: (bookmarkId: string) => this.openReaderBookmark(bookmarkId), onEditBookmark: (bookmarkId: string) => this.editReaderBookmark(bookmarkId), onOpenMarking: (markingId: string) => this.openReaderMarking(markingId), onExportBookmarks: (bookKey: string, isMarkdown: boolean) => this.exportBookmarksByKey(bookKey, isMarkdown), sortDescending: this.bookmarkSortDescending, onToggleSortDescending: () => this.toggleBookmarkSortDescending(), onDeleteEntries: (bookmarkIds: string[], markingIds: string[]) => { this.deleteBookmarkEntries(bookmarkIds, markingIds); }, onExportSelectedEntries: (ids: string[], isMarkdown: boolean) => { this.exportSelectedBookmarkEntries(ids, isMarkdown); } })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.READ_RECORDS) {
          ReadRecordsPage({
            records: this.readTimeRecords,
            details: this.readRecordDetails,
            summaries: this.readRecordSummaries,
            books: this.books,
            onBack: () => this.route = this.profileDetailReturnRoute,
            onUnavailableAction: (message: string) => this.showUnavailableAction(message),
            onOpenOverview: () => this.openProfileDetail(ProfileRoute.READ_RECORD_OVERVIEW),
            onRecordsChanged: async () => {
              const context = this.getUIContext().getHostContext();
              if (context !== undefined) { await this.reloadReadRecordData(context); }
            },
            onOpenBook: (name: string, author: string) => {
              const hit = this.books.find((item: Book) => item.title === name && item.author === author);
              if (hit !== undefined) { this.openBook(hit); }
              else { this.showUnavailableAction('这本书已不在书架'); }
            }
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.READ_RECORD_OVERVIEW) {
          ReadRecordOverviewPage({
            details: this.readRecordDetails,
            summaries: this.readRecordSummaries,
            books: this.books,
            onBack: () => this.route = this.profileDetailReturnRoute,
            onOpenBook: (name: string, author: string) => {
              const hit = this.books.find((item: Book) => item.title === name && item.author === author);
              if (hit !== undefined) { this.openBook(hit); }
            }
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.CACHE_MANAGEMENT) {
          CacheManagementPage({
            // 第十一表 J-1/J-2：私密脱敏要判分组级私密，必须拿到带 isPrivate 的 BookGroup，
            // 传分组名数组做不到（上游 `rememberPrivateLockedBookUrls` 也是按分组掩码判的）。
            groups: this.bookGroups,
            books: this.books,
            onBack: () => this.route = this.profileDetailReturnRoute,
            onUnavailableAction: (message: string) => this.showUnavailableAction(message)
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.BOOKSHELF_MANAGE) {
          BookshelfManagePage({
            books: this.books,
            groups: this.bookGroups,
            initialGroupId: this.bookshelfManageGroupId,
            batchSourceConfirmSignal: this.batchSourceConfirmSignal,
            onBack: () => this.route = this.profileDetailReturnRoute,
            onOpenBookInfo: (book: Book) => this.openBookInfo(book),
            onLibraryChanged: () => this.reloadLibraryAfterBulkChange(),
            onUnavailableAction: (message: string) => this.showUnavailableAction(message),
            onDownloadAll: (books: Book[]) => { this.downloadBooks(books); },
            onDownloadSelected: (books: Book[]) => { this.downloadBooks(books); },
            onClearSelectedCache: (books: Book[]) => { this.clearBookCaches(books); },
            onExportSegmented: (book: Book, scopeSpec: string, chaptersPerVolume: number) => {
              this.exportBookSegmented(book, scopeSpec, chaptersPerVolume);
            },
            onBatchChangeSource: (books: Book[]) => { this.batchChangeSourceBooks = books; },
            // G-1：行内「更多 → 换源」走单本 ChangeSourceSheet（自动搜候选），
            // 与批量向导是两条链（上游 BookshelfManageScreen.kt:770-788 / :790-817）。
            onOpenChangeSource: (book: Book) => { this.changeSourceBook = book; },
            // 第十表 H-4：管理页选组面板的「新建分组 / 编辑」复用书架页的分组落库链路。
            onAddGroupDraft: (draft: BookGroupDraft) => this.addBookshelfGroupDraft(draft),
            onUpdateGroup: (groupId: number, draft: BookGroupDraft) => this.updateBookshelfGroup(groupId, draft),
            onChooseGroupCover: (groupId: number) => this.chooseBookshelfGroupCover(groupId),
            onChooseGroupCoverDraft: () => this.chooseBookshelfGroupCoverDraft(),
            onClearGroupCover: (groupId: number) => this.clearBookshelfGroupCover(groupId),
            onRemoveGroup: (groupId: number) => this.removeBookshelfGroup(groupId),
            onApplyTagGroupRules: () => this.applyTagGroupRules()
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.FILE_MANAGER) {
          FileManagerPage({
            rootPath: this.getAppFileManagerRootDirectory(),
            books: this.books,
            onBack: () => this.route = this.profileDetailReturnRoute,
            onOpenBook: (book: Book) => this.openBook(book),
            onUnavailableAction: (message: string) => this.showUnavailableAction(message)
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.PRIVACY_NOTICE) {
          PrivacyNoticePage({ onBack: () => this.profileSubpage = ProfileRoute.ABOUT })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.OPEN_SOURCE_LICENSE) {
          OpenSourceLicensePage({ onBack: () => this.profileSubpage = ProfileRoute.ABOUT })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.ABOUT) {
          AboutAppPage({
            onBack: () => this.route = this.profileDetailReturnRoute,
            onOpenPrivacyNotice: () => this.profileSubpage = ProfileRoute.PRIVACY_NOTICE,
            onOpenLicense: () => this.profileSubpage = ProfileRoute.OPEN_SOURCE_LICENSE,
            onUnavailableAction: (message: string) => this.showUnavailableAction(message)
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.AI_CHAT) {
          AiChatPage({
            onBack: () => this.route = this.profileDetailReturnRoute,
            onUnavailableAction: (message: string) => this.showUnavailableAction(message),
            onOpenBookInfo: (bookUrl: string) => this.openBookInfoByUrl(bookUrl),
            readingBookUrl: this.aiChatBookUrl,
            readingBookName: this.aiChatBookName,
            readingBookAuthor: this.aiChatBookAuthor,
            readingChapterIndex: this.aiChatChapterIndex,
            readingChapterTitle: this.aiChatChapterTitle
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.APP_SETTINGS) {
          AppSettingsHomePage({
            onBack: () => this.route = this.profileDetailReturnRoute,
            onOpenCategory: (destination: ProfileRoute) => this.openSettingsCategory(destination),
            onUnavailableAction: (message: string) => this.showUnavailableAction(message)
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.APP_THEME_SETTINGS) {
          ThemeSettingsPage({
            onBack: () => this.profileSubpage = this.profileSettingsReturn,
            onUnavailableAction: (message: string) => this.showUnavailableAction(message),
            themeMode: this.themeMode,
            paletteIndex: this.themePaletteIndex,
            readerNightMode: this.readerNightMode,
            fontScale: this.themeFontScale,
            showStatusBarVisible: this.themeShowStatusBar,
            swipeAnimationEnabled: this.themeSwipeAnimation,
            onThemeModeChange: (themeMode: string) => this.selectThemeMode(themeMode),
            onPaletteChange: (paletteIndex: number) => this.selectThemePalette(paletteIndex),
            onFontScaleChange: (fontScale: number) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeFontScale(themeContext, fontScale); }
            },
            onShowStatusBarChange: (visible: boolean) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeShowStatusBar(themeContext, visible); }
            },
            onSwipeAnimationChange: (enabled: boolean) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeSwipeAnimation(themeContext, enabled); }
            },
            bookInfoFollowCoverColor: this.bookInfoFollowCoverColor,
            bookInfoNetworkCoverBackground: this.bookInfoNetworkCoverBackground,
            bookInfoDefaultCoverBackground: this.bookInfoDefaultCoverBackground,
            onBookInfoFollowCoverColorChange: (enabled: boolean) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectBookInfoFollowCoverColor(themeContext, enabled); }
            },
            onBookInfoCoverBackgroundChange: (isDefaultCover: boolean, value: string) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectBookInfoCoverBackground(themeContext, isDefaultCover, value); }
            },
            bookInfoAuthorSearchFallback: this.bookInfoAuthorSearchFallback,
            onBookInfoAuthorSearchFallbackChange: (enabled: boolean) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectBookInfoAuthorSearchFallback(themeContext, enabled); }
            },
            containerOpacity: this.themeContainerOpacity,
            disableGroupCorner: this.themeDisableGroupCorner,
            overrideCardCorner: this.themeOverrideCardCorner,
            cardCornerRadius: this.themeCardCornerRadius,
            overrideCardBorder: this.themeOverrideCardBorder,
            cardBorderWidth: this.themeCardBorderWidth,
            cardBorderColorDay: this.themeCardBorderColorDay,
            cardBorderColorNight: this.themeCardBorderColorNight,
            enableItemDivider: this.themeEnableItemDivider,
            dividerWidth: this.themeItemDividerWidth,
            dividerLength: this.themeItemDividerLength,
            dividerColor: this.themeItemDividerColor,
            enableContainerBackgroundImage: this.themeEnableContainerBackgroundImage,
            appColumnBackgroundOpacity: this.themeAppColumnBackgroundOpacity,
            glassCardBackgroundOpacity: this.themeGlassCardBackgroundOpacity,
            largeContainerBackgroundLight: this.themeLargeContainerBackgroundLight,
            largeContainerBackgroundDark: this.themeLargeContainerBackgroundDark,
            itemBackgroundLight: this.themeItemBackgroundLight,
            itemBackgroundDark: this.themeItemBackgroundDark,
            onContainerOpacityChange: (value: number) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeContainerOpacity(themeContext, value); }
            },
            onAppColumnBackgroundOpacityChange: (value: number) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeAppColumnBackgroundOpacity(themeContext, value); }
            },
            onGlassCardBackgroundOpacityChange: (value: number) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeGlassCardBackgroundOpacity(themeContext, value); }
            },
            onDisableGroupCornerChange: (value: boolean) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeDisableGroupCorner(themeContext, value); }
            },
            onOverrideCardCornerChange: (value: boolean) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeOverrideCardCorner(themeContext, value); }
            },
            onCardCornerRadiusChange: (value: number) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeCardCornerRadius(themeContext, value); }
            },
            onOverrideCardBorderChange: (value: boolean) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeOverrideCardBorder(themeContext, value); }
            },
            onCardBorderWidthChange: (value: number) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeCardBorderWidth(themeContext, value); }
            },
            onCardBorderColorChange: (isNight: boolean, value: string) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeCardBorderColor(themeContext, isNight, value); }
            },
            onResetDefaults: () => this.resetThemeDefaults(),
            onEnableItemDividerChange: (enabled: boolean) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeEnableItemDivider(themeContext, enabled); }
            },
            onDividerWidthChange: (value: number) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeItemDividerWidth(themeContext, value); }
            },
            onDividerLengthChange: (value: number) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeItemDividerLength(themeContext, value); }
            },
            onDividerColorChange: (value: string) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeItemDividerColor(themeContext, value); }
            },
            onEnableContainerBackgroundImageChange: (enabled: boolean) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeEnableContainerBackgroundImage(themeContext, enabled); }
            },
            onPickContainerBackground: (isLarge: boolean, isNight: boolean) => this.pickThemeContainerBackground(isLarge, isNight),
            onClearContainerBackground: (isLarge: boolean, isNight: boolean) => this.clearThemeContainerBackground(isLarge, isNight),
            appFontPath: this.themeAppFontPath,
            onPickAppFont: () => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.pickThemeAppFont(themeContext); }
            },
            onClearAppFont: () => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.clearThemeAppFont(themeContext); }
            },
            fontFolder: this.readerFontFolder,
            onSelectAppFont: (path: string) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeAppFont(themeContext, path); }
            },
            onChangeFontFolder: (path: string) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.changeReaderFontFolder(themeContext, path); }
            },
            navIconHome: this.themeNavIconHome,
            navIconBookshelf: this.themeNavIconBookshelf,
            navIconExplore: this.themeNavIconExplore,
            navIconRss: this.themeNavIconRss,
            navIconMy: this.themeNavIconMy,
            navIconHomeSelected: this.themeNavIconHomeSelected,
            navIconBookshelfSelected: this.themeNavIconBookshelfSelected,
            navIconExploreSelected: this.themeNavIconExploreSelected,
            navIconRssSelected: this.themeNavIconRssSelected,
            navIconMySelected: this.themeNavIconMySelected,
            onSelectNavIcon: (slot: string, path: string) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeNavIcon(themeContext, slot, path); }
            },
            onClearNavIcon: (slot: string) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.clearThemeNavIcon(themeContext, slot); }
            },
            launcherIconId: this.themeLauncherIconId,
            onLauncherIconChange: (iconId: string) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeLauncherIcon(themeContext, iconId); }
            },
            pureBlack: this.themePureBlack,
            onPureBlackChange: (enabled: boolean) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemePureBlack(themeContext, enabled); }
            },
            predictiveBack: this.themePredictiveBack,
            onPredictiveBackChange: (enabled: boolean) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemePredictiveBack(themeContext, enabled); }
            },
            readerSharedElement: this.themeReaderSharedElement,
            onReaderSharedElementChange: (enabled: boolean) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeReaderSharedElement(themeContext, enabled); }
            },
            enableBlur: this.themeEnableBlur,
            onEnableBlurChange: (enabled: boolean) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeEnableBlur(themeContext, enabled); }
            },
            enableProgressiveBlur: this.themeEnableProgressiveBlur,
            onEnableProgressiveBlurChange: (enabled: boolean) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeEnableProgressiveBlur(themeContext, enabled); }
            },
            useFlexibleTopAppBar: this.themeUseFlexibleTopAppBar,
            onUseFlexibleTopAppBarChange: (enabled: boolean) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeUseFlexibleTopAppBar(themeContext, enabled); }
            },
            topBarButtonStyle: this.themeTopBarButtonStyle,
            onTopBarButtonStyleChange: (value: string) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeTopBarButtonStyle(themeContext, value); }
            },
            mergeTopBarActions: this.themeMergeTopBarActions,
            onMergeTopBarActionsChange: (enabled: boolean) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeMergeTopBarActions(themeContext, enabled); }
            },
            showBottomView: this.themeShowBottomView,
            onShowBottomViewChange: (enabled: boolean) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeShowBottomView(themeContext, enabled); }
            },
            useFloatingBottomBar: this.themeUseFloatingBottomBar,
            onUseFloatingBottomBarChange: (enabled: boolean) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeUseFloatingBottomBar(themeContext, enabled); }
            },
            useFloatingBottomBarLiquidGlass: this.themeUseFloatingBottomBarLiquidGlass,
            onUseFloatingBottomBarLiquidGlassChange: (enabled: boolean) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeUseFloatingBottomBarLiquidGlass(themeContext, enabled); }
            },
            bottomBarLensRadius: this.themeBottomBarLensRadius,
            onBottomBarLensRadiusChange: (value: number) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeBottomBarLensRadius(themeContext, value); }
            },
            topBarBlurRadius: this.themeTopBarBlurRadius,
            onTopBarBlurRadiusChange: (value: number) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeTopBarBlurRadius(themeContext, value); }
            },
            bottomBarBlurRadius: this.themeBottomBarBlurRadius,
            onBottomBarBlurRadiusChange: (value: number) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeBottomBarBlurRadius(themeContext, value); }
            },
            topBarBlurAlpha: this.themeTopBarBlurAlpha,
            onTopBarBlurAlphaChange: (value: number) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeTopBarBlurAlpha(themeContext, value); }
            },
            bottomBarBlurAlpha: this.themeBottomBarBlurAlpha,
            onBottomBarBlurAlphaChange: (value: number) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeBottomBarBlurAlpha(themeContext, value); }
            },
            topBarOpacity: this.themeTopBarOpacity,
            onTopBarOpacityChange: (value: number) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeTopBarOpacity(themeContext, value); }
            },
            bottomBarOpacity: this.themeBottomBarOpacity,
            onBottomBarOpacityChange: (value: number) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeBottomBarOpacity(themeContext, value); }
            },
            showHome: this.themeShowHome,
            showDiscovery: this.themeShowDiscovery,
            showRss: this.themeShowRss,
            defaultHomePage: this.themeDefaultHomePage,
            mainNavigationOrder: this.themeMainNavigationOrder,
            labelVisibilityMode: this.themeLabelVisibilityMode,
            tabletInterface: this.themeTabletInterface,
            multiPaneMode: this.themeMultiPaneMode,
            onTabletInterfaceChange: (value: string) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeTabletInterface(themeContext, value); }
            },
            onMultiPaneModeChange: (value: string) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeMultiPaneMode(themeContext, value); }
            },
            onNavigationVisibilityChange: (route: string, visible: boolean) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeNavigationVisibility(themeContext, route, visible); }
            },
            onNavigationMove: (route: string, up: boolean) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext === undefined) { return; }
              if (up) { this.moveThemeNavigationUp(themeContext, route); }
              else { this.moveThemeNavigationDown(themeContext, route); }
            },
            onNavigationReorder: (from: number, to: number) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.reorderThemeNavigation(themeContext, from, to); }
            },
            onDefaultHomePageChange: (route: string) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeDefaultHomePage(themeContext, route); }
            },
            onLabelVisibilityModeChange: (value: string) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeLabelVisibilityMode(themeContext, value); }
            },
            appBackgroundImage: this.themeBackgroundImage,
            appBackgroundImageNight: this.themeBackgroundImageNight,
            appBackgroundBlur: this.themeBackgroundBlur,
            appBackgroundNightBlur: this.themeBackgroundNightBlur,
            onPickBackgroundImage: (isNight: boolean) => this.pickThemeBackgroundImage(isNight),
            onBackgroundBlurChange: (isNight: boolean, blur: number) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.selectThemeBackgroundBlur(themeContext, isNight, blur); }
            },
            onClearBackgroundImage: (isNight: boolean) => {
              const themeContext = this.getUIContext().getHostContext();
              if (themeContext !== undefined) { this.clearThemeBackgroundImage(themeContext, isNight); }
            },
            eyeProtectionEnabled: this.eyeProtectionEnabled,
            eyeProtectionAutoNight: this.eyeProtectionAutoNight,
            eyeProtectionSchedule: this.eyeProtectionSchedule,
            eyeProtectionIntensity: this.eyeProtectionIntensity,
            eyeProtectionStartTime: this.eyeProtectionStartTime,
            eyeProtectionEndTime: this.eyeProtectionEndTime,
            eyeProtectionActive: this.isEyeProtectionActive(),
            onEyeProtectionEnabledChange: (enabled: boolean) => this.setEyeProtectionEnabled(enabled),
            onEyeProtectionAutoNightChange: (enabled: boolean) => this.setEyeProtectionAutoNight(enabled),
            onEyeProtectionScheduleChange: (enabled: boolean) => this.setEyeProtectionSchedule(enabled),
            onEyeProtectionIntensityChange: (intensity: number) => this.setEyeProtectionIntensity(intensity),
            onEyeProtectionStartTimeChange: (time: string) => this.setEyeProtectionStartTime(time),
            onEyeProtectionEndTimeChange: (time: string) => this.setEyeProtectionEndTime(time),
            customTheme: this.themeCustomColors,
            onOpenCustomTheme: () => this.openSettingsCategory(ProfileRoute.APP_CUSTOM_THEME),
            onOpenThemeManage: () => this.openSettingsCategory(ProfileRoute.APP_THEME_MANAGE)
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.APP_CUSTOM_THEME) {
          CustomThemePage({
            onBack: () => this.profileSubpage = ProfileRoute.APP_THEME_SETTINGS,
            onUnavailableAction: (message: string) => this.showUnavailableAction(message),
            customTheme: this.themeCustomColors,
            onChange: (snapshot: CustomThemeSnapshot) => this.saveCustomTheme(snapshot)
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.APP_THEME_MANAGE) {
          ThemeManagePage({
            onBack: () => this.profileSubpage = ProfileRoute.APP_THEME_SETTINGS,
            onUnavailableAction: (message: string) => this.showUnavailableAction(message),
            provideSource: () => this.themePackageSource(),
            onApplyTheme: (patch: ThemeConfigPatch, assets: Record<string, string>) =>
              this.applyThemePackage(patch, assets)
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.APP_OTHER_SETTINGS) {
          OtherSettingsPage({
            onBack: () => this.profileSubpage = this.profileSettingsReturn,
            replaceEnableDefault: this.replaceEnableDefault,
            onReplaceEnableDefaultChange: (enabled: boolean) => this.setReplaceDefaultEnabled(enabled),
            onUnavailableAction: (message: string) => this.showUnavailableAction(message)
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.APP_READ_SETTINGS) {
          ReaderSettingsPage({
            fontSize: this.readerFontSize,
        paragraphSpacing: this.readerParagraphSpacing,
        lineSpacing: this.readerLineSpacing,
        letterSpacing: this.readerLetterSpacing,
        paragraphIndent: this.readerParagraphIndent,
              textFont: this.readerTextFont,
              titleFont: this.readerTitleFont,
              systemTypefaces: this.readerSystemTypefaces,
              textItalic: this.readerTextItalic,
              textBold: this.readerTextBold,
              textShadow: this.readerTextShadow,
              shadowRadius: this.readerShadowRadius,
              shadowDx: this.readerShadowDx,
              shadowDy: this.readerShadowDy,
              underline: this.readerUnderline,
              dottedLine: this.readerDottedLine,
              textShadowColor: this.readerTextShadowColor,
              textShadowColorN: this.readerTextShadowColorN,
              underlineColor: this.readerUnderlineColor,
              underlineColorNight: this.readerUnderlineColorNight,
              underlineHeight: this.readerUnderlineHeight,
              underlinePadding: this.readerUnderlinePadding,
              underlineExtend: this.readerUnderlineExtend,
              useUnderline: this.readerUseUnderline,
            useNewTocSheet: this.readerUseNewTocSheet,
            optimizeRender: this.readerOptimizeRender,
              readUrlInBrowser: this.readerReadUrlInBrowser,
              themeGridColumns: this.readerThemeGridColumns,
              dottedBase: this.readerDottedBase,
              dottedRatio: this.readerDottedRatio,
        textFullJustify: this.readerTextFullJustify,
        textBottomJustify: this.readerTextBottomJustify,
            paperIndex: this.paperIndex,
            backgroundStyles: this.backgroundStyles,
            shareLayout: this.shareReaderStyleLayout,
            readerNightMode: this.readerNightMode,
            eyeProtectionActive: this.isEyeProtectionActive(),
            eyeProtectionEnabled: this.eyeProtectionEnabled,
            eyeProtectionAutoNight: this.eyeProtectionAutoNight,
            eyeProtectionSchedule: this.eyeProtectionSchedule,
            eyeProtectionIntensity: this.eyeProtectionIntensity,
            eyeProtectionStartTime: this.eyeProtectionStartTime,
            eyeProtectionEndTime: this.eyeProtectionEndTime,
            showBottomActionText: this.showReaderBottomActionText,
            bottomIconStyle: this.readerBottomIconStyle,
            bottomItemsPerRow: this.readerBottomItemsPerRow,
            bottomRowCount: this.readerBottomRowCount,
            bottomActions: this.readerBottomActions,
            topActions: this.readerTopActions,
            progressBehavior: this.readerProgressBehavior,
            paddingSettings: this.readerPaddingSettings,
            onPaddingSettingsChange: (settings: ReaderPaddingSettings) => this.setReaderPaddingSettings(settings),
            screenOrientation: this.readerScreenOrientation,
            onScreenOrientationChange: (orientation: string) => this.setReaderScreenOrientation(orientation),
            keepLight: this.readerKeepLight,
            onKeepLightChange: (value: string) => this.setReaderKeepLight(value),
            volumeKeyPage: this.readerVolumeKeyPage,
            onVolumeKeyPageChange: (enabled: boolean) => this.setReaderVolumeKeyPage(enabled),
            volumeKeyPageOnPlay: this.readerVolumeKeyPageOnPlay,
            onVolumeKeyPageOnPlayChange: (enabled: boolean) => this.setReaderVolumeKeyPageOnPlay(enabled),
            keyPageOnLongPress: this.readerKeyPageOnLongPress,
            onKeyPageOnLongPressChange: (enabled: boolean) => this.setReaderKeyPageOnLongPress(enabled),
            noAnimScrollPage: this.readerNoAnimScrollPage,
            prevKeys: this.readerPrevKeys,
            nextKeys: this.readerNextKeys,
            mouseWheelPage: this.readerMouseWheelPage,
            expandTextMenu: this.readerExpandTextMenu,
            showSelectMenuIcon: this.readerShowSelectMenuIcon,
            textSelectMenuConfig: this.readerTextSelectMenuConfig,
            doubleHorizontalPage: this.readerDoubleHorizontalPage,
            autoSuggestDayNight: this.readerAutoSuggestDayNight,
            disableReturnKey: this.readerDisableReturnKey,
            autoChangeSource: this.readerAutoChangeSource,
            defaultSourceChangeAll: this.readerDefaultSourceChangeAll,
            readingAnchorEnabled: this.readerReadingAnchorEnabled,
            readAloudDetachReminderEnabled: this.readerReadAloudDetachReminderEnabled,
        swipeToAddBookmark: this.readerSwipeToAddBookmark,
        bookmarkBadgeSize: this.readerBookmarkBadgeSize,
        bookmarkBadgeImage: this.readerBookmarkBadgeImage,
        selectText: this.readerSelectText,
        sliderVibrator: this.readerSliderVibrator,
        selectVibrator: this.readerSelectVibrator,
        chineseConverterType: this.readerChineseConverterType,
        maxLengthWithNoToc: this.readerMaxLengthWithNoToc,
            onNoAnimScrollPageChange: (enabled: boolean) => this.setReaderNoAnimScrollPage(enabled),
            onPrevKeysChange: (value: string) => this.setReaderPrevKeys(value),
            onNextKeysChange: (value: string) => this.setReaderNextKeys(value),
            onMouseWheelPageChange: (enabled: boolean) => this.setReaderMouseWheelPage(enabled),
            onExpandTextMenuChange: (enabled: boolean) => this.setReaderExpandTextMenu(enabled),
            onShowSelectMenuIconChange: (enabled: boolean) => this.setReaderShowSelectMenuIcon(enabled),
            onDoubleHorizontalPageChange: (value: string) => this.setReaderDoubleHorizontalPage(value),
            onAutoSuggestDayNightChange: (enabled: boolean) => this.setReaderAutoSuggestDayNight(enabled),
            onAutoChangeSourceChange: (enabled: boolean) => this.setReaderAutoChangeSource(enabled),
            onDefaultSourceChangeAllChange: (enabled: boolean) => this.setReaderDefaultSourceChangeAll(enabled),
            onDisableReturnKeyChange: (enabled: boolean) => this.setReaderDisableReturnKey(enabled),
              onReadUrlInBrowserChange: (enabled: boolean) => this.setReaderReadUrlInBrowser(enabled),
              onUseNewTocSheetChange: (enabled: boolean) => this.setReaderUseNewTocSheet(enabled),
              onOptimizeRenderChange: (enabled: boolean) => this.setReaderOptimizeRender(enabled),
            readBrightness: this.readerReadBrightness,
            onReadBrightnessChange: (value: number) => this.setReaderReadBrightness(value),
            showBrightnessView: this.readerShowBrightnessView,
            onShowBrightnessViewChange: (value: string) => this.setReaderShowBrightnessView(value),
            brightnessVwPos: this.readerBrightnessVwPos,
            onBrightnessVwPosChange: (value: string) => this.setReaderBrightnessVwPos(value),
            brightnessAuto: this.readerBrightnessAuto,
            readBodyToLh: this.readerReadBodyToLh,
            useZhLayout: this.readerUseZhLayout,
            paddingDisplayCutouts: this.readerPaddingDisplayCutouts,
            readMenuBottomCornerRadius: this.readerReadMenuBottomCornerRadius,
            readMenuFloatingBottomBar: this.readerReadMenuFloatingBottomBar,
            readMenuBottomBarBlurMode: this.readerReadMenuBottomBarBlurMode,
            readMenuBottomBarBlurStyle: this.readerReadMenuBottomBarBlurStyle,
            readMenuBottomBarLiquidGlassButtons: this.readerReadMenuBottomBarLiquidGlassButtons,
            readMenuBlurAlpha: this.readerReadMenuBlurAlpha,
            readMenuTopBarTitleCapsule: this.readerReadMenuTopBarTitleCapsule,
            titleBarMode: this.readerTitleBarMode,
            titleBarCompact: this.readerTitleBarCompact,
            titleBarIconStyle: this.readerTitleBarIconStyle,
            readMenuTopBarBlurMode: this.readerReadMenuTopBarBlurMode,
            readMenuTopBarBlurStyle: this.readerReadMenuTopBarBlurStyle,
            readMenuTopBarLiquidGlassButtons: this.readerReadMenuTopBarLiquidGlassButtons,
            readMenuTopBarMergeButtons: this.readerReadMenuTopBarMergeButtons,
            readBarStyle: this.readerReadBarStyle,
            readMenuPaletteStyle: this.readerMenuPaletteStyle,
            readMenuColorMode: this.readerMenuColorMode,
            readMenuBgColor: this.readerMenuBgColor,
            readMenuBgColorNight: this.readerMenuBgColorNight,
            readMenuContainerColor: this.readerMenuContainerColor,
            readMenuContainerColorNight: this.readerMenuContainerColorNight,
            readMenuAccentColor: this.readerMenuAccentColor,
            readMenuAccentColorNight: this.readerMenuAccentColorNight,
            readMenuBorderWidth: this.readerMenuBorderWidth,
            readMenuBorderColor: this.readerMenuBorderColor,
            readMenuBorderColorNight: this.readerMenuBorderColorNight,
            readMenuBlurRadius: this.readerMenuBlurRadius,
            readMenuTextColor: this.readerMenuTextColor,
            readMenuTextColorNight: this.readerMenuTextColorNight,
            readMenuBlurColor: this.readerMenuBlurColor,
            readMenuBlurColorNight: this.readerMenuBlurColorNight,
            showTitleBarIcons: this.readerShowTitleBarIcons,
            titleBarIconPosition: this.readerTitleBarIconPosition,
            readMenuFloatingIconLiquidGlass: this.readerReadMenuFloatingIconLiquidGlass,
            floatingIcons: this.readerFloatingIcons,
            titleBarCustomIcons: this.readerTitleBarCustomIcons,
            readMenuCustomIcons: this.readerReadMenuCustomIcons,
            showMenuIcon: this.readerShowMenuIcon,
            showReadTitleAddition: this.readerShowReadTitleAddition,
            menuAlpha: this.readerMenuAlpha,
            adaptSpecialStyle: this.readerAdaptSpecialStyle,
            onBrightnessAutoChange: (enabled: boolean) => this.setReaderBrightnessAuto(enabled),
            onReadBodyToLhChange: (enabled: boolean) => this.setReaderReadBodyToLh(enabled),
            onUseZhLayoutChange: (enabled: boolean) => this.setReaderUseZhLayout(enabled),
            onPaddingDisplayCutoutsChange: (enabled: boolean) => this.setReaderPaddingDisplayCutouts(enabled),
            onAdaptSpecialStyleChange: (enabled: boolean) => this.setReaderAdaptSpecialStyle(enabled),
            onReadMenuBottomCornerRadiusChange: (value: number) => this.setReaderReadMenuBottomCornerRadius(value),
            onReadMenuFloatingBottomBarChange: (enabled: boolean) => this.setReaderReadMenuFloatingBottomBar(enabled),
            onReadMenuBottomBarBlurModeChange: (value: number) => this.setReaderReadMenuBottomBarBlurMode(value),
            onReadMenuBottomBarBlurStyleChange: (value: number) => this.setReaderReadMenuBottomBarBlurStyle(value),
            onReadMenuBottomBarLiquidGlassButtonsChange: (enabled: boolean) => this.setReaderReadMenuBottomBarLiquidGlassButtons(enabled),
            onReadMenuBlurAlphaChange: (value: number) => this.setReaderReadMenuBlurAlpha(value),
            onReadMenuTopBarTitleCapsuleChange: (enabled: boolean) => this.setReaderReadMenuTopBarTitleCapsule(enabled),
            onTitleBarModeChange: (value: string) => this.setReaderTitleBarMode(value),
            onTitleBarCompactChange: (enabled: boolean) => this.setReaderTitleBarCompact(enabled),
            onTitleBarIconStyleChange: (value: number) => this.setReaderTitleBarIconStyle(value),
            onReadMenuTopBarBlurModeChange: (value: number) => this.setReaderReadMenuTopBarBlurMode(value),
            onReadMenuTopBarBlurStyleChange: (value: number) => this.setReaderReadMenuTopBarBlurStyle(value),
            onReadMenuTopBarLiquidGlassButtonsChange: (enabled: boolean) => this.setReaderReadMenuTopBarLiquidGlassButtons(enabled),
            onReadMenuTopBarMergeButtonsChange: (enabled: boolean) => this.setReaderReadMenuTopBarMergeButtons(enabled),
            onReadBarStyleChange: (value: number) => this.setReaderReadBarStyle(value),
            onReadMenuPaletteStyleChange: (value: string) => this.setReaderReadMenuPaletteStyle(value),
            onReadMenuColorModeChange: (value: number) => this.setReaderReadMenuColorMode(value),
            onReadMenuBgColorChange: (value: string) => this.setReaderReadMenuBgColor(value),
            onReadMenuBgColorNightChange: (value: string) => this.setReaderReadMenuBgColorNight(value),
            onReadMenuContainerColorChange: (value: string) => this.setReaderReadMenuContainerColor(value),
            onReadMenuContainerColorNightChange: (value: string) => this.setReaderReadMenuContainerColorNight(value),
            onReadMenuAccentColorChange: (value: string) => this.setReaderReadMenuAccentColor(value),
            onReadMenuAccentColorNightChange: (value: string) => this.setReaderReadMenuAccentColorNight(value),
            onReadMenuBorderWidthChange: (value: number) => this.setReaderReadMenuBorderWidth(value),
            onReadMenuBorderColorChange: (value: string) => this.setReaderReadMenuBorderColor(value),
            onReadMenuBorderColorNightChange: (value: string) => this.setReaderReadMenuBorderColorNight(value),
            onReadMenuBlurRadiusChange: (value: number) => this.setReaderReadMenuBlurRadius(value),
            onReadMenuTextColorChange: (value: string) => this.setReaderReadMenuTextColor(value),
            onReadMenuTextColorNightChange: (value: string) => this.setReaderReadMenuTextColorNight(value),
            onReadMenuBlurColorChange: (value: string) => this.setReaderReadMenuBlurColor(value),
            onReadMenuBlurColorNightChange: (value: string) => this.setReaderReadMenuBlurColorNight(value),
            onShowTitleBarIconsChange: (value: boolean) => this.setReaderShowTitleBarIcons(value),
            onTitleBarIconPositionChange: (value: number) => this.setReaderTitleBarIconPosition(value),
            onReadMenuFloatingIconLiquidGlassChange: (value: boolean) => this.setReaderReadMenuFloatingIconLiquidGlass(value),
            onFloatingIconsChange: (value: ReaderBottomActionConfig[]) => this.setReaderFloatingIcons(value),
            onTitleBarCustomIconsChange: (value: string) => this.setReaderTitleBarCustomIcons(value),
            onReadMenuCustomIconsChange: (value: string) => this.setReaderReadMenuCustomIcons(value),
            onShowMenuIconChange: (enabled: boolean) => this.setReaderShowMenuIcon(enabled),
            onShowReadTitleAdditionChange: (enabled: boolean) => this.setReaderShowReadTitleAddition(enabled),
            onMenuAlphaChange: (value: number) => this.setReaderMenuAlpha(value),
            onTextSelectMenuConfigChange: (value: string) => this.setReaderTextSelectMenuConfig(value),
            onReadingAnchorEnabledChange: (enabled: boolean) => this.setReaderReadingAnchorEnabled(enabled),
            onReadAloudDetachReminderEnabledChange: (enabled: boolean) => this.setReaderReadAloudDetachReminderEnabled(enabled),
              onSwipeToAddBookmarkChange: (enabled: boolean) => this.setReaderSwipeToAddBookmark(enabled),
              onBookmarkBadgeSizeChange: (value: number) => this.setReaderBookmarkBadgeSize(value),
              onPickBookmarkBadgeImage: (): void => { this.pickReaderBookmarkBadgeImage(); },
              onResetBookmarkBadgeImage: (): void => this.resetReaderBookmarkBadgeImage(),
              onSelectTextChange: (enabled: boolean) => this.setReaderSelectText(enabled),
              onSliderVibratorChange: (enabled: boolean) => this.setReaderSliderVibrator(enabled),
              onSelectVibratorChange: (enabled: boolean) => this.setReaderSelectVibrator(enabled),
              onChineseConverterTypeChange: (value: number) => this.setReaderChineseConverterType(value),
              textColor: this.readerTextColor,
              textColorNight: this.readerTextColorNight,
              textAccentColor: this.readerTextAccentColor,
              textAccentColorNight: this.readerTextAccentColorNight,
              bgStr: this.readerBgStr,
              bgStrNight: this.readerBgStrNight,
              bgType: this.readerBgType,
              bgTypeNight: this.readerBgTypeNight,
              bgAlpha: this.readerBgAlpha,
              darkStatusIcon: this.readerDarkStatusIcon,
              darkStatusIconNight: this.readerDarkStatusIconNight,
              titleMode: this.readerTitleMode,
              titleSize: this.readerTitleSize,
              titleSizeRelative: this.readerTitleSizeRelative,
              titleTopSpacing: this.readerTitleTopSpacing,
              titleBottomSpacing: this.readerTitleBottomSpacing,
              titleColor: this.readerTitleColor,
              titleColorNight: this.readerTitleColorNight,
              titleBold: this.readerTitleBold,
              titleLineSpacingExtra: this.readerTitleLineSpacingExtra,
              titleLineSpacingSub: this.readerTitleLineSpacingSub,
              titleSegType: this.readerTitleSegType,
              titleSegScaling: this.readerTitleSegScaling,
              titleSegDistance: this.readerTitleSegDistance,
              titleSegFlag: this.readerTitleSegFlag,
              removeRepeatedTitle: this.readerRemoveRepeatedTitle,
              onTextColorChange: (value: string, night: boolean) => this.setReaderTextColor(value, night),
              onTextAccentColorChange: (value: string, night: boolean) => this.setReaderTextAccentColor(value, night),
              onBackgroundColorChange: (value: string, night: boolean) => this.setReaderBackgroundColor(value, night),
              onBackgroundImageChange: (path: string, night: boolean) => this.setReaderBackgroundImage(path, night),
              onBgAlphaChange: (value: number) => this.setReaderBgAlpha(value),
              onDarkStatusIconChange: (enabled: boolean, night: boolean) => this.setReaderDarkStatusIcon(enabled, night),
              onPickBackgroundImage: (night: boolean): void => { this.pickReaderBackgroundImage(night); },
              onTitleModeChange: (value: number) => this.setReaderTitleMode(value),
              onTitleSizeChange: (value: number) => this.setReaderTitleSize(value),
              onTitleSizeRelativeChange: (relative: boolean) => this.setReaderTitleSizeRelative(relative),
              onTitleSpacingChange: (top: number, bottom: number) => this.setReaderTitleSpacing(top, bottom),
              onTitleColorChange: (value: string, night: boolean) => this.setReaderTitleColor(value, night),
              onTitleBoldChange: (value: number) => this.setReaderTitleBold(value),
              onTitleLineSpacingChange: (extra: number, sub: number) => this.setReaderTitleLineSpacing(extra, sub),
              onTitleSegTypeChange: (value: number) => this.setReaderTitleSegType(value),
              onTitleSegScalingChange: (value: number) => this.setReaderTitleSegScaling(value),
              onTitleSegDistanceChange: (value: number) => this.setReaderTitleSegDistance(value),
              onTitleSegFlagChange: (value: string) => this.setReaderTitleSegFlag(value),
              onRemoveSameTitleChange: (enabled: boolean) => this.setRemoveRepeatedTitle(enabled),
              onMaxLengthWithNoTocChange: (value: number) => this.setReaderMaxLengthWithNoToc(value),
            clickRegionActions: this.readerClickRegionActions,
            onClickRegionActionsChange: (actions: string[]) => this.setReaderClickRegionActions(actions),
            clickImageBehavior: this.readerClickImageBehavior,
            onClickImageBehaviorChange: (value: string) => this.setReaderClickImageBehavior(value),
            hideStatusBar: this.readerHideStatusBar,
            hideNavigationBar: this.readerHideNavigationBar,
            onHideStatusBarChange: (enabled: boolean) => this.setReaderHideStatusBar(enabled),
            onHideNavigationBarChange: (enabled: boolean) => this.setReaderHideNavigationBar(enabled),
            infoSettings: this.readerInfoSettings,
            onInfoSettingsChange: (settings: ReaderInfoSettings) => this.setReaderInfoSettings(settings),
            pageAnimationIndex: this.readerPageAnimation,
            pageAnimationEInkIndex: this.readerPageAnimationEInk,
            animationSpeedIndex: this.readerAnimationSpeed,
            onBottomIconStyleChange: (style: number) => this.setReaderBottomIconStyle(style),
            onBottomItemsPerRowChange: (count: number) => this.setReaderBottomItemsPerRow(count),
            onBottomRowCountChange: (count: number) => this.setReaderBottomRowCount(count),
            onBottomActionsChange: (actions: ReaderBottomActionConfig[]) => this.setReaderBottomActions(actions),
            onTopActionsChange: (actions: ReaderBottomActionConfig[]) => this.setReaderTopActions(actions),
            onProgressBehaviorChange: (value: string) => this.setReaderProgressBehavior(value),
            readSliderMode: this.readerReadSliderMode,
            onReadSliderModeChange: (value: string) => this.setReaderReadSliderMode(value),
            pageTouchSlop: this.readerPageTouchSlop,
            onPageTouchSlopChange: (value: number) => this.setReaderPageTouchSlop(value),
            onPageAnimationChange: (animation: number) => this.setReaderPageAnimation(animation),
            onPageAnimationEInkChange: (animation: number) => this.setReaderPageAnimationEInk(animation),
            onAnimationSpeedChange: (speed: number) => this.setReaderAnimationSpeed(speed),
            onBottomActionTextChange: (enabled: boolean) => this.setReaderBottomActionText(enabled),
            onShareLayoutChange: (enabled: boolean) => this.setReaderShareLayout(enabled),
            onToggleNightMode: () => this.toggleReaderNightMode(),
            onEyeProtectionToggle: () => this.toggleEyeProtection(),
            onEyeProtectionEnabledChange: (enabled: boolean) => this.setEyeProtectionEnabled(enabled),
            onEyeProtectionAutoNightChange: (enabled: boolean) => this.setEyeProtectionAutoNight(enabled),
            onEyeProtectionScheduleChange: (enabled: boolean) => this.setEyeProtectionSchedule(enabled),
            onEyeProtectionIntensityChange: (value: number) => this.setEyeProtectionIntensity(value),
            onEyeProtectionStartTimeChange: (value: string) => this.setEyeProtectionStartTime(value),
            onEyeProtectionEndTimeChange: (value: string) => this.setEyeProtectionEndTime(value),
            onUnavailableAction: (message: string) => this.showUnavailableAction(message),
            asSheet: false,
            onBack: () => this.profileSubpage = this.profileSettingsReturn,
            onFontSizeChange: (fontSize: number) => this.setReaderFontSize(fontSize),
              onTextItalicChange: (enabled: boolean) => this.setReaderTextItalic(enabled),
              onTextBoldChange: (weight: number) => this.setReaderTextBold(weight),
              onTextShadowChange: (enabled: boolean) => this.setReaderTextShadow(enabled),
              onShadowRadiusChange: (value: number) => this.setReaderShadowRadius(value),
              onShadowDxChange: (value: number) => this.setReaderShadowDx(value),
              onShadowDyChange: (value: number) => this.setReaderShadowDy(value),
              onUnderlineChange: (enabled: boolean) => this.setReaderUnderline(enabled),
              onDottedLineChange: (enabled: boolean) => this.setReaderDottedLine(enabled),
              onTextShadowColorChange: (value: string, night: boolean) => this.setReaderTextShadowColor(value, night),
              onUnderlineColorChange: (value: string, night: boolean) => this.setReaderUnderlineColor(value, night),
              onUnderlineHeightChange: (value: number) => this.setReaderUnderlineHeight(value),
              onUnderlinePaddingChange: (value: number) => this.setReaderUnderlinePadding(value),
              onUnderlineExtendChange: (enabled: boolean) => this.setReaderUnderlineExtend(enabled),
              onUseUnderlineChange: (enabled: boolean) => this.setReaderUseUnderline(enabled),
              onThemeGridColumnsChange: (columns: number) => this.setReaderThemeGridColumns(columns),
              onDottedBaseChange: (value: number) => this.setReaderDottedBase(value),
              onDottedRatioChange: (value: number) => this.setReaderDottedRatio(value),
              onTextFontChange: (fontPath: string) => this.setReaderTextFont(fontPath),
              onTitleFontChange: (fontPath: string) => this.setReaderTitleFont(fontPath),
              onSystemTypefacesChange: (index: number) => this.setReaderSystemTypefaces(index),
              onTextFullJustifyChange: (enabled: boolean) => this.setReaderTextFullJustify(enabled),
              onTextBottomJustifyChange: (enabled: boolean) => this.setReaderTextBottomJustify(enabled),
            onParagraphSpacingChange: (value: number) => this.setReaderParagraphSpacing(value),
            onLineSpacingChange: (value: number) => this.setReaderLineSpacing(value),
            onLetterSpacingChange: (value: number) => this.setReaderLetterSpacing(value),
            onParagraphIndentCountChange: (count: number) => this.setReaderParagraphIndentCount(count),
            onPaperChange: (paperIndex: number) => this.setReaderPaperIndex(paperIndex),
            onAddBackgroundStyle: (): number => this.addReaderBackgroundStyle(),
            onUpdateBackgroundStyle: (index: number, name: string, dayColor: string, nightColor: string): void =>
              this.updateReaderBackgroundStyle(index, name, dayColor, nightColor),
            onRemoveBackgroundStyle: (index: number): void => this.removeReaderBackgroundStyle(index),
            onMoveBackgroundStyle: (from: number, to: number): void => this.moveReaderBackgroundStyle(from, to)
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.APP_ALOUD_SETTINGS) {
          AppReadAloudSettingsPage({
            onBack: () => this.profileSubpage = this.profileSettingsReturn,
            onUnavailableAction: (message: string) => this.showUnavailableAction(message),
            onOpenEngine: () => this.openAloudEnginePage(),
            onOpenMultiRoleRecognition: () => this.openMultiRoleRecognitionPage(),
            onOpenCastCapsuleStyle: () => this.openCastCapsuleStylePage(),
            onOpenVoicePool: () => this.openVoicePoolPage(),
            onOpenBgmPool: () => this.openBgmPoolPage(),
            onOpenVoiceEffect: () => this.openVoiceEffectPage(),
            onOpenRegexCast: () => this.openRegexCastPage()
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.ALOUD_ENGINE) {
          ReadAloudEnginePage({
            sources: this.httpTtsSources,
            voices: this.httpTtsVoices,
            cloudEngines: this.cloudTtsEngines,
            engineSelection: this.readAloudEngineSelection,
            onBack: () => { this.profileSubpage = this.profileSettingsReturn; },
            onSaveSource: (source: HttpTts): void => { this.saveHttpSource(source); },
            onDeleteSource: (id: number): void => { this.deleteHttpSource(id); },
            onSaveEngine: (engine: CloudTtsEngine): void => { this.saveCloudTtsEngine(engine); },
            onDeleteEngine: (id: string): void => { this.deleteCloudTtsEngine(id); },
            onSelectEngine: (engineType: string, engineId: string): void => {
              this.selectReadAloudEngine(engineType, engineId);
            },
            onSaveVoice: (voice: ReadAloudVoice): void => { this.saveCloudTtsVoice(voice); },
            onDeleteVoice: (id: string): void => { this.deleteCloudTtsVoices([id]); },
            onDeleteVoices: (ids: string[]): void => { this.deleteCloudTtsVoices(ids); },
            onAddVoicesToPool: (poolId: string, voiceIds: string[]): Promise<number> =>
              this.addCloudTtsVoicesToPool(poolId, voiceIds),
            onRestoreExcludedVoices: (): void => { this.restoreExcludedVoices(); },
            onFetchVoices: (engineType: string, engineId: string): Promise<CloudTtsVoiceDescriptor[]> =>
              this.fetchCloudTtsVoices(engineType, engineId),
            onTestEngine: (engine: CloudTtsEngine): void => { this.testCloudTtsEngine(engine); },
            onPreviewVoice: (voice: ReadAloudVoice, text: string): void => {
              this.previewCloudTtsVoice(voice, text);
            },
            onImportTts: (): void => { this.importHttpTtsSource(); },
            onExportTts: (): void => { this.exportHttpTtsSource(); },
            onCopyTtsUrl: (): void => { this.copyHttpTtsUrl(); },
            onClearTtsCache: (): void => this.clearAllTtsCache(),
            onOpenSourceLogin: (engineId: string): void => this.openHttpTtsLogin(engineId),
            onMessage: (message: string) => this.showUnavailableAction(message)
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.TTS_CACHE) {
          TtsCachePage({
            onBack: () => { this.profileSubpage = ProfileRoute.APP_ALOUD_SETTINGS; }
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.MULTI_ROLE_RECOGNITION) {
          MultiRoleRecognitionPage({
            onBack: () => { this.profileSubpage = ProfileRoute.APP_ALOUD_SETTINGS; }
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.CAST_CAPSULE_STYLE) {
          CastCapsuleStylePage({
            onBack: () => { this.profileSubpage = ProfileRoute.APP_ALOUD_SETTINGS; },
            onToast: (message: string) => { this.getUIContext().getPromptAction().showToast({ message: message }); }
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.VOICE_POOL) {
          VoicePoolPage({
            onBack: () => { this.profileSubpage = ProfileRoute.APP_ALOUD_SETTINGS; },
            onToast: (message: string) => { this.getUIContext().getPromptAction().showToast({ message: message }); }
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.BGM_POOL) {
          BgmPoolPage({
            onBack: () => { this.profileSubpage = ProfileRoute.APP_ALOUD_SETTINGS; },
            onToast: (message: string) => { this.getUIContext().getPromptAction().showToast({ message: message }); }
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.REGEX_CAST) {
          RegexCastRulePage({
            onBack: () => {
              this.profileSubpage = ProfileRoute.APP_ALOUD_SETTINGS;
            },
            onToast: (message: string) => {
              this.getUIContext().getPromptAction().showToast({ message: message });
            }
          }).transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.BOOK_VOICE_CASTING) {
          BookVoiceCastingPage({
            bookId: this.selectedBook.id,
            bookTitle: this.selectedBook.title,
            configNames: this.backgroundStyles.map((style: ReaderBackgroundStyle) => style.name),
            onBack: () => {
              this.profileSubpage = ProfileRoute.APP_ALOUD_SETTINGS;
            },
            onToast: (message: string) => {
              this.getUIContext().getPromptAction().showToast({ message: message });
            },
            // 上游配音页右上角「引擎与音色」直接进朗读引擎页，返回回配音页。
            onOpenEngine: () => { void this.openAloudEnginePage(ProfileRoute.BOOK_VOICE_CASTING); },
            // 上游 `onOpenCharacterDetail`：点角色卡进人物详情，返回时回配音页。
            onOpenCharacterDetail: (characterId: string) => {
              this.openKnowledgeRoute(AppRoute.BOOK_CHARACTER_DETAIL, characterId);
            }
          }).transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.VOICE_EFFECT) {
          VoiceEffectPage({
            onBack: () => { this.profileSubpage = ProfileRoute.APP_ALOUD_SETTINGS; },
            onToast: (message: string) => { this.getUIContext().getPromptAction().showToast({ message: message }); }
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.APP_COVER_SETTINGS) {
          AppCoverSettingsPage({
            onBack: () => this.profileSubpage = this.profileSettingsReturn,
            onChange: (settings: CoverSettings) => {
              // 页面改一项就通知一次：书架与封面设置页同步，返回时无需再读盘
              this.coverSettings = settings;
              this.saveCoverSettings(settings);
            },
            onUnavailableAction: (message: string) => this.showUnavailableAction(message)
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.APP_DOWNLOAD_CACHE_SETTINGS) {
          AppDownloadCacheSettingsPage({
            books: this.books,
            onBack: () => this.profileSubpage = this.profileSettingsReturn,
            onUnavailableAction: (message: string) => this.showUnavailableAction(message)
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.APP_AI_SETTINGS) {
          AppAiSettingsPage({
            onBack: () => this.profileSubpage = this.profileSettingsReturn,
            onUnavailableAction: (message: string) => this.showUnavailableAction(message),
            onOpenProviderEdit: (providerId: string) => this.openAiProviderEditPage(providerId),
            onOpenTranslation: () => {
              this.profileSettingsReturn = ProfileRoute.APP_AI_SETTINGS;
              this.profileSubpage = ProfileRoute.APP_TRANSLATION_SETTINGS;
            },
            onToast: (message: string) => {
              this.getUIContext().getPromptAction().showToast({ message: message });
            }
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.AI_PROVIDER_EDIT) {
          AiProviderEditPage({
            providerId: this.aiProviderEditId,
            onBack: () => this.profileSubpage = ProfileRoute.APP_AI_SETTINGS,
            onToast: (message: string) => {
              this.getUIContext().getPromptAction().showToast({ message: message });
            }
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.APP_TRANSLATION_SETTINGS) {
          AppTranslationSettingsPage({
            onBack: () => this.profileSubpage = ProfileRoute.APP_SETTINGS,
            onOpenAiSettings: () => this.openSettingsCategory(ProfileRoute.APP_AI_SETTINGS)
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.APP_PRIVACY_SETTINGS) {
          AppPrivacySettingsPage({
            onBack: () => this.profileSubpage = this.profileSettingsReturn,
            onUnavailableAction: (message: string) => this.showUnavailableAction(message)
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.APP_BACKUP_SETTINGS) {
          AppBackupSettingsPage({
            onBack: () => this.profileSubpage = this.profileSettingsReturn,
            localBookCount: this.books.filter((book: Book) => appContainer().book.isPersistableBook(book)).length,
            categoryOptions: this.backupCategoryOptions,
            backupIgnoreKeys: this.backupIgnoreKeys,
            backupDbIgnoreKeys: this.backupDbIgnoreKeys,
            restoreIgnoreKeys: this.restoreIgnoreKeys,
            restoreDbIgnoreKeys: this.restoreDbIgnoreKeys,
            statusMessage: this.backupStatusMessage,
            busy: this.backupBusy,
            webDavSettings: this.webDavSettings,
            webDavTesting: this.webDavTesting,
            webDavConfigured: isWebDavConfigured(this.webDavSettings),
            onCreateBackup: (): Promise<void> => this.createLocalBackup(),
            onSelectRestore: () => this.selectLocalBackup(),
            onToggleBackupIgnore: (key: string, ignored: boolean) => this.toggleBackupIgnore(key, ignored),
            onToggleRestoreIgnore: (key: string, ignored: boolean) => this.toggleRestoreIgnore(key, ignored),
            onUnavailableAction: (message: string) => this.showUnavailableAction(message),
            onWebDavSettingsChange: (settings: WebDavSettings) => this.saveWebDavSettings(settings),
            onTestWebDav: (): Promise<void> => this.testWebDav(),
            onBackupToWebDav: (): Promise<void> => this.backupToWebDav(),
            onRestoreFromWebDav: () => this.restoreFromWebDav(),
            onCreateBackupBoth: (): Promise<void> => this.createLocalBackupBoth(),
            onChooseBackupPath: () => this.chooseBackupPath(),
            onUseDownloadDir: () => this.useDownloadDirAsBackupPath(),
            onClearBackupPath: () => this.clearBackupPath(),
            onImportOldShelf: () => this.importOldBookShelf(),
            onSaveWebDavAuth: (account: string, password: string) => this.saveWebDavAuth(account, password),
            onRestoreNetwork: (name: string): Promise<void> => this.restoreNetwork(name),
            onConfirmLocalRestoreFallback: () => this.selectLocalBackup(),
            onSaveIgnoreItems: (scope: string, configKeys: string[], dbKeys: string[]) =>
              this.saveIgnoreItemsFromSheet(scope, configKeys, dbKeys)
          })
        .transition(this.routeTransition())
        } else if (this.profileSubpage === ProfileRoute.APP_LAB_SETTINGS) {
          AppLabSettingsPage({
            onBack: () => this.profileSubpage = this.profileSettingsReturn,
            onUnavailableAction: (message: string) => this.showUnavailableAction(message)
          })
        .transition(this.routeTransition())
        } else {
          ReaderSettingsPage({
            fontSize: this.readerFontSize,
        paragraphSpacing: this.readerParagraphSpacing,
        lineSpacing: this.readerLineSpacing,
        letterSpacing: this.readerLetterSpacing,
        paragraphIndent: this.readerParagraphIndent,
              textFont: this.readerTextFont,
              titleFont: this.readerTitleFont,
              systemTypefaces: this.readerSystemTypefaces,
              textItalic: this.readerTextItalic,
              textBold: this.readerTextBold,
              textShadow: this.readerTextShadow,
              shadowRadius: this.readerShadowRadius,
              shadowDx: this.readerShadowDx,
              shadowDy: this.readerShadowDy,
              underline: this.readerUnderline,
              dottedLine: this.readerDottedLine,
              textShadowColor: this.readerTextShadowColor,
              textShadowColorN: this.readerTextShadowColorN,
              underlineColor: this.readerUnderlineColor,
              underlineColorNight: this.readerUnderlineColorNight,
              underlineHeight: this.readerUnderlineHeight,
              underlinePadding: this.readerUnderlinePadding,
              underlineExtend: this.readerUnderlineExtend,
              useUnderline: this.readerUseUnderline,
            useNewTocSheet: this.readerUseNewTocSheet,
            optimizeRender: this.readerOptimizeRender,
              readUrlInBrowser: this.readerReadUrlInBrowser,
              themeGridColumns: this.readerThemeGridColumns,
              dottedBase: this.readerDottedBase,
              dottedRatio: this.readerDottedRatio,
        textFullJustify: this.readerTextFullJustify,
        textBottomJustify: this.readerTextBottomJustify,
            paperIndex: this.paperIndex,
            backgroundStyles: this.backgroundStyles,
            shareLayout: this.shareReaderStyleLayout,
            readerNightMode: this.readerNightMode,
            eyeProtectionActive: this.isEyeProtectionActive(),
            eyeProtectionEnabled: this.eyeProtectionEnabled,
            eyeProtectionAutoNight: this.eyeProtectionAutoNight,
            eyeProtectionSchedule: this.eyeProtectionSchedule,
            eyeProtectionIntensity: this.eyeProtectionIntensity,
            eyeProtectionStartTime: this.eyeProtectionStartTime,
            eyeProtectionEndTime: this.eyeProtectionEndTime,
            showBottomActionText: this.showReaderBottomActionText,
            progressBehavior: this.readerProgressBehavior,
            paddingSettings: this.readerPaddingSettings,
            onPaddingSettingsChange: (settings: ReaderPaddingSettings) => this.setReaderPaddingSettings(settings),
            screenOrientation: this.readerScreenOrientation,
            onScreenOrientationChange: (orientation: string) => this.setReaderScreenOrientation(orientation),
            keepLight: this.readerKeepLight,
            onKeepLightChange: (value: string) => this.setReaderKeepLight(value),
            volumeKeyPage: this.readerVolumeKeyPage,
            onVolumeKeyPageChange: (enabled: boolean) => this.setReaderVolumeKeyPage(enabled),
            volumeKeyPageOnPlay: this.readerVolumeKeyPageOnPlay,
            onVolumeKeyPageOnPlayChange: (enabled: boolean) => this.setReaderVolumeKeyPageOnPlay(enabled),
            keyPageOnLongPress: this.readerKeyPageOnLongPress,
            onKeyPageOnLongPressChange: (enabled: boolean) => this.setReaderKeyPageOnLongPress(enabled),
            noAnimScrollPage: this.readerNoAnimScrollPage,
            prevKeys: this.readerPrevKeys,
            nextKeys: this.readerNextKeys,
            mouseWheelPage: this.readerMouseWheelPage,
            expandTextMenu: this.readerExpandTextMenu,
            showSelectMenuIcon: this.readerShowSelectMenuIcon,
            textSelectMenuConfig: this.readerTextSelectMenuConfig,
            doubleHorizontalPage: this.readerDoubleHorizontalPage,
            autoSuggestDayNight: this.readerAutoSuggestDayNight,
            disableReturnKey: this.readerDisableReturnKey,
            autoChangeSource: this.readerAutoChangeSource,
            defaultSourceChangeAll: this.readerDefaultSourceChangeAll,
            readingAnchorEnabled: this.readerReadingAnchorEnabled,
            readAloudDetachReminderEnabled: this.readerReadAloudDetachReminderEnabled,
        swipeToAddBookmark: this.readerSwipeToAddBookmark,
        bookmarkBadgeSize: this.readerBookmarkBadgeSize,
        bookmarkBadgeImage: this.readerBookmarkBadgeImage,
        selectText: this.readerSelectText,
        sliderVibrator: this.readerSliderVibrator,
        selectVibrator: this.readerSelectVibrator,
        chineseConverterType: this.readerChineseConverterType,
        maxLengthWithNoToc: this.readerMaxLengthWithNoToc,
            onNoAnimScrollPageChange: (enabled: boolean) => this.setReaderNoAnimScrollPage(enabled),
            onPrevKeysChange: (value: string) => this.setReaderPrevKeys(value),
            onNextKeysChange: (value: string) => this.setReaderNextKeys(value),
            onMouseWheelPageChange: (enabled: boolean) => this.setReaderMouseWheelPage(enabled),
            onExpandTextMenuChange: (enabled: boolean) => this.setReaderExpandTextMenu(enabled),
            onShowSelectMenuIconChange: (enabled: boolean) => this.setReaderShowSelectMenuIcon(enabled),
            onDoubleHorizontalPageChange: (value: string) => this.setReaderDoubleHorizontalPage(value),
            onAutoSuggestDayNightChange: (enabled: boolean) => this.setReaderAutoSuggestDayNight(enabled),
            onAutoChangeSourceChange: (enabled: boolean) => this.setReaderAutoChangeSource(enabled),
            onDefaultSourceChangeAllChange: (enabled: boolean) => this.setReaderDefaultSourceChangeAll(enabled),
            onDisableReturnKeyChange: (enabled: boolean) => this.setReaderDisableReturnKey(enabled),
              onReadUrlInBrowserChange: (enabled: boolean) => this.setReaderReadUrlInBrowser(enabled),
              onUseNewTocSheetChange: (enabled: boolean) => this.setReaderUseNewTocSheet(enabled),
              onOptimizeRenderChange: (enabled: boolean) => this.setReaderOptimizeRender(enabled),
            readBrightness: this.readerReadBrightness,
            onReadBrightnessChange: (value: number) => this.setReaderReadBrightness(value),
            showBrightnessView: this.readerShowBrightnessView,
            onShowBrightnessViewChange: (value: string) => this.setReaderShowBrightnessView(value),
            brightnessVwPos: this.readerBrightnessVwPos,
            onBrightnessVwPosChange: (value: string) => this.setReaderBrightnessVwPos(value),
            brightnessAuto: this.readerBrightnessAuto,
            readBodyToLh: this.readerReadBodyToLh,
            useZhLayout: this.readerUseZhLayout,
            paddingDisplayCutouts: this.readerPaddingDisplayCutouts,
            readMenuBottomCornerRadius: this.readerReadMenuBottomCornerRadius,
            readMenuFloatingBottomBar: this.readerReadMenuFloatingBottomBar,
            readMenuBottomBarBlurMode: this.readerReadMenuBottomBarBlurMode,
            readMenuBottomBarBlurStyle: this.readerReadMenuBottomBarBlurStyle,
            readMenuBottomBarLiquidGlassButtons: this.readerReadMenuBottomBarLiquidGlassButtons,
            readMenuBlurAlpha: this.readerReadMenuBlurAlpha,
            readMenuTopBarTitleCapsule: this.readerReadMenuTopBarTitleCapsule,
            titleBarMode: this.readerTitleBarMode,
            titleBarCompact: this.readerTitleBarCompact,
            titleBarIconStyle: this.readerTitleBarIconStyle,
            readMenuTopBarBlurMode: this.readerReadMenuTopBarBlurMode,
            readMenuTopBarBlurStyle: this.readerReadMenuTopBarBlurStyle,
            readMenuTopBarLiquidGlassButtons: this.readerReadMenuTopBarLiquidGlassButtons,
            readMenuTopBarMergeButtons: this.readerReadMenuTopBarMergeButtons,
            readBarStyle: this.readerReadBarStyle,
            readMenuPaletteStyle: this.readerMenuPaletteStyle,
            readMenuColorMode: this.readerMenuColorMode,
            readMenuBgColor: this.readerMenuBgColor,
            readMenuBgColorNight: this.readerMenuBgColorNight,
            readMenuContainerColor: this.readerMenuContainerColor,
            readMenuContainerColorNight: this.readerMenuContainerColorNight,
            readMenuAccentColor: this.readerMenuAccentColor,
            readMenuAccentColorNight: this.readerMenuAccentColorNight,
            readMenuBorderWidth: this.readerMenuBorderWidth,
            readMenuBorderColor: this.readerMenuBorderColor,
            readMenuBorderColorNight: this.readerMenuBorderColorNight,
            readMenuBlurRadius: this.readerMenuBlurRadius,
            readMenuTextColor: this.readerMenuTextColor,
            readMenuTextColorNight: this.readerMenuTextColorNight,
            readMenuBlurColor: this.readerMenuBlurColor,
            readMenuBlurColorNight: this.readerMenuBlurColorNight,
            showTitleBarIcons: this.readerShowTitleBarIcons,
            titleBarIconPosition: this.readerTitleBarIconPosition,
            readMenuFloatingIconLiquidGlass: this.readerReadMenuFloatingIconLiquidGlass,
            floatingIcons: this.readerFloatingIcons,
            titleBarCustomIcons: this.readerTitleBarCustomIcons,
            readMenuCustomIcons: this.readerReadMenuCustomIcons,
            showMenuIcon: this.readerShowMenuIcon,
            showReadTitleAddition: this.readerShowReadTitleAddition,
            menuAlpha: this.readerMenuAlpha,
            adaptSpecialStyle: this.readerAdaptSpecialStyle,
            onBrightnessAutoChange: (enabled: boolean) => this.setReaderBrightnessAuto(enabled),
            onReadBodyToLhChange: (enabled: boolean) => this.setReaderReadBodyToLh(enabled),
            onUseZhLayoutChange: (enabled: boolean) => this.setReaderUseZhLayout(enabled),
            onPaddingDisplayCutoutsChange: (enabled: boolean) => this.setReaderPaddingDisplayCutouts(enabled),
            onAdaptSpecialStyleChange: (enabled: boolean) => this.setReaderAdaptSpecialStyle(enabled),
            onReadMenuBottomCornerRadiusChange: (value: number) => this.setReaderReadMenuBottomCornerRadius(value),
            onReadMenuFloatingBottomBarChange: (enabled: boolean) => this.setReaderReadMenuFloatingBottomBar(enabled),
            onReadMenuBottomBarBlurModeChange: (value: number) => this.setReaderReadMenuBottomBarBlurMode(value),
            onReadMenuBottomBarBlurStyleChange: (value: number) => this.setReaderReadMenuBottomBarBlurStyle(value),
            onReadMenuBottomBarLiquidGlassButtonsChange: (enabled: boolean) => this.setReaderReadMenuBottomBarLiquidGlassButtons(enabled),
            onReadMenuBlurAlphaChange: (value: number) => this.setReaderReadMenuBlurAlpha(value),
            onReadMenuTopBarTitleCapsuleChange: (enabled: boolean) => this.setReaderReadMenuTopBarTitleCapsule(enabled),
            onTitleBarModeChange: (value: string) => this.setReaderTitleBarMode(value),
            onTitleBarCompactChange: (enabled: boolean) => this.setReaderTitleBarCompact(enabled),
            onTitleBarIconStyleChange: (value: number) => this.setReaderTitleBarIconStyle(value),
            onReadMenuTopBarBlurModeChange: (value: number) => this.setReaderReadMenuTopBarBlurMode(value),
            onReadMenuTopBarBlurStyleChange: (value: number) => this.setReaderReadMenuTopBarBlurStyle(value),
            onReadMenuTopBarLiquidGlassButtonsChange: (enabled: boolean) => this.setReaderReadMenuTopBarLiquidGlassButtons(enabled),
            onReadMenuTopBarMergeButtonsChange: (enabled: boolean) => this.setReaderReadMenuTopBarMergeButtons(enabled),
            onReadBarStyleChange: (value: number) => this.setReaderReadBarStyle(value),
            onReadMenuPaletteStyleChange: (value: string) => this.setReaderReadMenuPaletteStyle(value),
            onReadMenuColorModeChange: (value: number) => this.setReaderReadMenuColorMode(value),
            onReadMenuBgColorChange: (value: string) => this.setReaderReadMenuBgColor(value),
            onReadMenuBgColorNightChange: (value: string) => this.setReaderReadMenuBgColorNight(value),
            onReadMenuContainerColorChange: (value: string) => this.setReaderReadMenuContainerColor(value),
            onReadMenuContainerColorNightChange: (value: string) => this.setReaderReadMenuContainerColorNight(value),
            onReadMenuAccentColorChange: (value: string) => this.setReaderReadMenuAccentColor(value),
            onReadMenuAccentColorNightChange: (value: string) => this.setReaderReadMenuAccentColorNight(value),
            onReadMenuBorderWidthChange: (value: number) => this.setReaderReadMenuBorderWidth(value),
            onReadMenuBorderColorChange: (value: string) => this.setReaderReadMenuBorderColor(value),
            onReadMenuBorderColorNightChange: (value: string) => this.setReaderReadMenuBorderColorNight(value),
            onReadMenuBlurRadiusChange: (value: number) => this.setReaderReadMenuBlurRadius(value),
            onReadMenuTextColorChange: (value: string) => this.setReaderReadMenuTextColor(value),
            onReadMenuTextColorNightChange: (value: string) => this.setReaderReadMenuTextColorNight(value),
            onReadMenuBlurColorChange: (value: string) => this.setReaderReadMenuBlurColor(value),
            onReadMenuBlurColorNightChange: (value: string) => this.setReaderReadMenuBlurColorNight(value),
            onShowTitleBarIconsChange: (value: boolean) => this.setReaderShowTitleBarIcons(value),
            onTitleBarIconPositionChange: (value: number) => this.setReaderTitleBarIconPosition(value),
            onReadMenuFloatingIconLiquidGlassChange: (value: boolean) => this.setReaderReadMenuFloatingIconLiquidGlass(value),
            onFloatingIconsChange: (value: ReaderBottomActionConfig[]) => this.setReaderFloatingIcons(value),
            onTitleBarCustomIconsChange: (value: string) => this.setReaderTitleBarCustomIcons(value),
            onReadMenuCustomIconsChange: (value: string) => this.setReaderReadMenuCustomIcons(value),
            onShowMenuIconChange: (enabled: boolean) => this.setReaderShowMenuIcon(enabled),
            onShowReadTitleAdditionChange: (enabled: boolean) => this.setReaderShowReadTitleAddition(enabled),
            onMenuAlphaChange: (value: number) => this.setReaderMenuAlpha(value),
            onTextSelectMenuConfigChange: (value: string) => this.setReaderTextSelectMenuConfig(value),
            onReadingAnchorEnabledChange: (enabled: boolean) => this.setReaderReadingAnchorEnabled(enabled),
            onReadAloudDetachReminderEnabledChange: (enabled: boolean) => this.setReaderReadAloudDetachReminderEnabled(enabled),
              onSwipeToAddBookmarkChange: (enabled: boolean) => this.setReaderSwipeToAddBookmark(enabled),
              onBookmarkBadgeSizeChange: (value: number) => this.setReaderBookmarkBadgeSize(value),
              onPickBookmarkBadgeImage: (): void => { this.pickReaderBookmarkBadgeImage(); },
              onResetBookmarkBadgeImage: (): void => this.resetReaderBookmarkBadgeImage(),
              onSelectTextChange: (enabled: boolean) => this.setReaderSelectText(enabled),
              onSliderVibratorChange: (enabled: boolean) => this.setReaderSliderVibrator(enabled),
              onSelectVibratorChange: (enabled: boolean) => this.setReaderSelectVibrator(enabled),
              onChineseConverterTypeChange: (value: number) => this.setReaderChineseConverterType(value),
              textColor: this.readerTextColor,
              textColorNight: this.readerTextColorNight,
              textAccentColor: this.readerTextAccentColor,
              textAccentColorNight: this.readerTextAccentColorNight,
              bgStr: this.readerBgStr,
              bgStrNight: this.readerBgStrNight,
              bgType: this.readerBgType,
              bgTypeNight: this.readerBgTypeNight,
              bgAlpha: this.readerBgAlpha,
              darkStatusIcon: this.readerDarkStatusIcon,
              darkStatusIconNight: this.readerDarkStatusIconNight,
              titleMode: this.readerTitleMode,
              titleSize: this.readerTitleSize,
              titleSizeRelative: this.readerTitleSizeRelative,
              titleTopSpacing: this.readerTitleTopSpacing,
              titleBottomSpacing: this.readerTitleBottomSpacing,
              titleColor: this.readerTitleColor,
              titleColorNight: this.readerTitleColorNight,
              titleBold: this.readerTitleBold,
              titleLineSpacingExtra: this.readerTitleLineSpacingExtra,
              titleLineSpacingSub: this.readerTitleLineSpacingSub,
              titleSegType: this.readerTitleSegType,
              titleSegScaling: this.readerTitleSegScaling,
              titleSegDistance: this.readerTitleSegDistance,
              titleSegFlag: this.readerTitleSegFlag,
              removeRepeatedTitle: this.readerRemoveRepeatedTitle,
              onTextColorChange: (value: string, night: boolean) => this.setReaderTextColor(value, night),
              onTextAccentColorChange: (value: string, night: boolean) => this.setReaderTextAccentColor(value, night),
              onBackgroundColorChange: (value: string, night: boolean) => this.setReaderBackgroundColor(value, night),
              onBackgroundImageChange: (path: string, night: boolean) => this.setReaderBackgroundImage(path, night),
              onBgAlphaChange: (value: number) => this.setReaderBgAlpha(value),
              onDarkStatusIconChange: (enabled: boolean, night: boolean) => this.setReaderDarkStatusIcon(enabled, night),
              onPickBackgroundImage: (night: boolean): void => { this.pickReaderBackgroundImage(night); },
              onTitleModeChange: (value: number) => this.setReaderTitleMode(value),
              onTitleSizeChange: (value: number) => this.setReaderTitleSize(value),
              onTitleSizeRelativeChange: (relative: boolean) => this.setReaderTitleSizeRelative(relative),
              onTitleSpacingChange: (top: number, bottom: number) => this.setReaderTitleSpacing(top, bottom),
              onTitleColorChange: (value: string, night: boolean) => this.setReaderTitleColor(value, night),
              onTitleBoldChange: (value: number) => this.setReaderTitleBold(value),
              onTitleLineSpacingChange: (extra: number, sub: number) => this.setReaderTitleLineSpacing(extra, sub),
              onTitleSegTypeChange: (value: number) => this.setReaderTitleSegType(value),
              onTitleSegScalingChange: (value: number) => this.setReaderTitleSegScaling(value),
              onTitleSegDistanceChange: (value: number) => this.setReaderTitleSegDistance(value),
              onTitleSegFlagChange: (value: string) => this.setReaderTitleSegFlag(value),
              onRemoveSameTitleChange: (enabled: boolean) => this.setRemoveRepeatedTitle(enabled),
              onMaxLengthWithNoTocChange: (value: number) => this.setReaderMaxLengthWithNoToc(value),
            clickRegionActions: this.readerClickRegionActions,
            onClickRegionActionsChange: (actions: string[]) => this.setReaderClickRegionActions(actions),
            clickImageBehavior: this.readerClickImageBehavior,
            onClickImageBehaviorChange: (value: string) => this.setReaderClickImageBehavior(value),
            infoSettings: this.readerInfoSettings,
            hideStatusBar: this.readerHideStatusBar,
            hideNavigationBar: this.readerHideNavigationBar,
            onHideStatusBarChange: (enabled: boolean) => this.setReaderHideStatusBar(enabled),
            onHideNavigationBarChange: (enabled: boolean) => this.setReaderHideNavigationBar(enabled),
            onInfoSettingsChange: (settings: ReaderInfoSettings) => this.setReaderInfoSettings(settings),
            pageAnimationIndex: this.readerPageAnimation,
            pageAnimationEInkIndex: this.readerPageAnimationEInk,
            animationSpeedIndex: this.readerAnimationSpeed,
            onProgressBehaviorChange: (value: string) => this.setReaderProgressBehavior(value),
            readSliderMode: this.readerReadSliderMode,
            onReadSliderModeChange: (value: string) => this.setReaderReadSliderMode(value),
            pageTouchSlop: this.readerPageTouchSlop,
            onPageTouchSlopChange: (value: number) => this.setReaderPageTouchSlop(value),
            onPageAnimationChange: (animation: number) => this.setReaderPageAnimation(animation),
            onPageAnimationEInkChange: (animation: number) => this.setReaderPageAnimationEInk(animation),
            onAnimationSpeedChange: (speed: number) => this.setReaderAnimationSpeed(speed),
            onBottomActionTextChange: (enabled: boolean) => this.setReaderBottomActionText(enabled),
            onShareLayoutChange: (enabled: boolean) => this.setReaderShareLayout(enabled),
            onToggleNightMode: () => this.toggleReaderNightMode(),
            onEyeProtectionToggle: () => this.toggleEyeProtection(),
            onEyeProtectionEnabledChange: (enabled: boolean) => this.setEyeProtectionEnabled(enabled),
            onEyeProtectionAutoNightChange: (enabled: boolean) => this.setEyeProtectionAutoNight(enabled),
            onEyeProtectionScheduleChange: (enabled: boolean) => this.setEyeProtectionSchedule(enabled),
            onEyeProtectionIntensityChange: (value: number) => this.setEyeProtectionIntensity(value),
            onEyeProtectionStartTimeChange: (value: string) => this.setEyeProtectionStartTime(value),
            onEyeProtectionEndTimeChange: (value: string) => this.setEyeProtectionEndTime(value),
            onUnavailableAction: (message: string) => this.showUnavailableAction(message),
            asSheet: false,
            onBack: () => this.route = this.profileDetailReturnRoute,
            onFontSizeChange: (fontSize: number) => this.setReaderFontSize(fontSize),
              onTextItalicChange: (enabled: boolean) => this.setReaderTextItalic(enabled),
              onTextBoldChange: (weight: number) => this.setReaderTextBold(weight),
              onTextShadowChange: (enabled: boolean) => this.setReaderTextShadow(enabled),
              onShadowRadiusChange: (value: number) => this.setReaderShadowRadius(value),
              onShadowDxChange: (value: number) => this.setReaderShadowDx(value),
              onShadowDyChange: (value: number) => this.setReaderShadowDy(value),
              onUnderlineChange: (enabled: boolean) => this.setReaderUnderline(enabled),
              onDottedLineChange: (enabled: boolean) => this.setReaderDottedLine(enabled),
              onTextShadowColorChange: (value: string, night: boolean) => this.setReaderTextShadowColor(value, night),
              onUnderlineColorChange: (value: string, night: boolean) => this.setReaderUnderlineColor(value, night),
              onUnderlineHeightChange: (value: number) => this.setReaderUnderlineHeight(value),
              onUnderlinePaddingChange: (value: number) => this.setReaderUnderlinePadding(value),
              onUnderlineExtendChange: (enabled: boolean) => this.setReaderUnderlineExtend(enabled),
              onUseUnderlineChange: (enabled: boolean) => this.setReaderUseUnderline(enabled),
              onThemeGridColumnsChange: (columns: number) => this.setReaderThemeGridColumns(columns),
              onDottedBaseChange: (value: number) => this.setReaderDottedBase(value),
              onDottedRatioChange: (value: number) => this.setReaderDottedRatio(value),
              onTextFontChange: (fontPath: string) => this.setReaderTextFont(fontPath),
              onTitleFontChange: (fontPath: string) => this.setReaderTitleFont(fontPath),
              onSystemTypefacesChange: (index: number) => this.setReaderSystemTypefaces(index),
              onTextFullJustifyChange: (enabled: boolean) => this.setReaderTextFullJustify(enabled),
              onTextBottomJustifyChange: (enabled: boolean) => this.setReaderTextBottomJustify(enabled),
            onParagraphSpacingChange: (value: number) => this.setReaderParagraphSpacing(value),
            onLineSpacingChange: (value: number) => this.setReaderLineSpacing(value),
            onLetterSpacingChange: (value: number) => this.setReaderLetterSpacing(value),
            onParagraphIndentCountChange: (count: number) => this.setReaderParagraphIndentCount(count),
            onPaperChange: (paperIndex: number) => this.setReaderPaperIndex(paperIndex),
            onAddBackgroundStyle: (): number => this.addReaderBackgroundStyle(),
            onUpdateBackgroundStyle: (index: number, name: string, dayColor: string, nightColor: string): void =>
              this.updateReaderBackgroundStyle(index, name, dayColor, nightColor),
            onRemoveBackgroundStyle: (index: number): void => this.removeReaderBackgroundStyle(index),
            onMoveBackgroundStyle: (from: number, to: number): void => this.moveReaderBackgroundStyle(from, to)
          })
        .transition(this.routeTransition())
        }
        } else {
        ReaderSettingsPage({
          fontSize: this.readerFontSize,
        paragraphSpacing: this.readerParagraphSpacing,
        lineSpacing: this.readerLineSpacing,
        letterSpacing: this.readerLetterSpacing,
        paragraphIndent: this.readerParagraphIndent,
              textFont: this.readerTextFont,
              titleFont: this.readerTitleFont,
              systemTypefaces: this.readerSystemTypefaces,
              textItalic: this.readerTextItalic,
              textBold: this.readerTextBold,
              textShadow: this.readerTextShadow,
              shadowRadius: this.readerShadowRadius,
              shadowDx: this.readerShadowDx,
              shadowDy: this.readerShadowDy,
              underline: this.readerUnderline,
              dottedLine: this.readerDottedLine,
              textShadowColor: this.readerTextShadowColor,
              textShadowColorN: this.readerTextShadowColorN,
              underlineColor: this.readerUnderlineColor,
              underlineColorNight: this.readerUnderlineColorNight,
              underlineHeight: this.readerUnderlineHeight,
              underlinePadding: this.readerUnderlinePadding,
              underlineExtend: this.readerUnderlineExtend,
              useUnderline: this.readerUseUnderline,
          useNewTocSheet: this.readerUseNewTocSheet,
          optimizeRender: this.readerOptimizeRender,
              readUrlInBrowser: this.readerReadUrlInBrowser,
              themeGridColumns: this.readerThemeGridColumns,
              dottedBase: this.readerDottedBase,
              dottedRatio: this.readerDottedRatio,
        textFullJustify: this.readerTextFullJustify,
        textBottomJustify: this.readerTextBottomJustify,
          paperIndex: this.paperIndex,
          backgroundStyles: this.backgroundStyles,
          shareLayout: this.shareReaderStyleLayout,
          readerNightMode: this.readerNightMode,
          eyeProtectionActive: this.isEyeProtectionActive(),
          eyeProtectionEnabled: this.eyeProtectionEnabled,
          eyeProtectionAutoNight: this.eyeProtectionAutoNight,
          eyeProtectionSchedule: this.eyeProtectionSchedule,
          eyeProtectionIntensity: this.eyeProtectionIntensity,
          eyeProtectionStartTime: this.eyeProtectionStartTime,
          eyeProtectionEndTime: this.eyeProtectionEndTime,
          showBottomActionText: this.showReaderBottomActionText,
          progressBehavior: this.readerProgressBehavior,
          paddingSettings: this.readerPaddingSettings,
          onPaddingSettingsChange: (settings: ReaderPaddingSettings) => this.setReaderPaddingSettings(settings),
          screenOrientation: this.readerScreenOrientation,
          onScreenOrientationChange: (orientation: string) => this.setReaderScreenOrientation(orientation),
          keepLight: this.readerKeepLight,
          onKeepLightChange: (value: string) => this.setReaderKeepLight(value),
          volumeKeyPage: this.readerVolumeKeyPage,
          onVolumeKeyPageChange: (enabled: boolean) => this.setReaderVolumeKeyPage(enabled),
          volumeKeyPageOnPlay: this.readerVolumeKeyPageOnPlay,
          onVolumeKeyPageOnPlayChange: (enabled: boolean) => this.setReaderVolumeKeyPageOnPlay(enabled),
          keyPageOnLongPress: this.readerKeyPageOnLongPress,
          onKeyPageOnLongPressChange: (enabled: boolean) => this.setReaderKeyPageOnLongPress(enabled),
          noAnimScrollPage: this.readerNoAnimScrollPage,
          prevKeys: this.readerPrevKeys,
          nextKeys: this.readerNextKeys,
          mouseWheelPage: this.readerMouseWheelPage,
          expandTextMenu: this.readerExpandTextMenu,
          showSelectMenuIcon: this.readerShowSelectMenuIcon,
          textSelectMenuConfig: this.readerTextSelectMenuConfig,
          doubleHorizontalPage: this.readerDoubleHorizontalPage,
          autoSuggestDayNight: this.readerAutoSuggestDayNight,
          disableReturnKey: this.readerDisableReturnKey,
          autoChangeSource: this.readerAutoChangeSource,
          defaultSourceChangeAll: this.readerDefaultSourceChangeAll,
          readingAnchorEnabled: this.readerReadingAnchorEnabled,
          readAloudDetachReminderEnabled: this.readerReadAloudDetachReminderEnabled,
        swipeToAddBookmark: this.readerSwipeToAddBookmark,
        bookmarkBadgeSize: this.readerBookmarkBadgeSize,
        bookmarkBadgeImage: this.readerBookmarkBadgeImage,
        selectText: this.readerSelectText,
        sliderVibrator: this.readerSliderVibrator,
        selectVibrator: this.readerSelectVibrator,
        chineseConverterType: this.readerChineseConverterType,
        maxLengthWithNoToc: this.readerMaxLengthWithNoToc,
          onNoAnimScrollPageChange: (enabled: boolean) => this.setReaderNoAnimScrollPage(enabled),
          onPrevKeysChange: (value: string) => this.setReaderPrevKeys(value),
          onNextKeysChange: (value: string) => this.setReaderNextKeys(value),
          onMouseWheelPageChange: (enabled: boolean) => this.setReaderMouseWheelPage(enabled),
          onExpandTextMenuChange: (enabled: boolean) => this.setReaderExpandTextMenu(enabled),
          onShowSelectMenuIconChange: (enabled: boolean) => this.setReaderShowSelectMenuIcon(enabled),
          onDoubleHorizontalPageChange: (value: string) => this.setReaderDoubleHorizontalPage(value),
          onAutoSuggestDayNightChange: (enabled: boolean) => this.setReaderAutoSuggestDayNight(enabled),
          onAutoChangeSourceChange: (enabled: boolean) => this.setReaderAutoChangeSource(enabled),
          onDefaultSourceChangeAllChange: (enabled: boolean) => this.setReaderDefaultSourceChangeAll(enabled),
          onDisableReturnKeyChange: (enabled: boolean) => this.setReaderDisableReturnKey(enabled),
              onReadUrlInBrowserChange: (enabled: boolean) => this.setReaderReadUrlInBrowser(enabled),
              onUseNewTocSheetChange: (enabled: boolean) => this.setReaderUseNewTocSheet(enabled),
              onOptimizeRenderChange: (enabled: boolean) => this.setReaderOptimizeRender(enabled),
          readBrightness: this.readerReadBrightness,
          onReadBrightnessChange: (value: number) => this.setReaderReadBrightness(value),
          showBrightnessView: this.readerShowBrightnessView,
          onShowBrightnessViewChange: (value: string) => this.setReaderShowBrightnessView(value),
          brightnessVwPos: this.readerBrightnessVwPos,
          onBrightnessVwPosChange: (value: string) => this.setReaderBrightnessVwPos(value),
          brightnessAuto: this.readerBrightnessAuto,
          readBodyToLh: this.readerReadBodyToLh,
          useZhLayout: this.readerUseZhLayout,
          paddingDisplayCutouts: this.readerPaddingDisplayCutouts,
          readMenuBottomCornerRadius: this.readerReadMenuBottomCornerRadius,
          readMenuFloatingBottomBar: this.readerReadMenuFloatingBottomBar,
          readMenuBottomBarBlurMode: this.readerReadMenuBottomBarBlurMode,
          readMenuBottomBarBlurStyle: this.readerReadMenuBottomBarBlurStyle,
          readMenuBottomBarLiquidGlassButtons: this.readerReadMenuBottomBarLiquidGlassButtons,
          readMenuBlurAlpha: this.readerReadMenuBlurAlpha,
          readMenuTopBarTitleCapsule: this.readerReadMenuTopBarTitleCapsule,
          titleBarMode: this.readerTitleBarMode,
          titleBarCompact: this.readerTitleBarCompact,
          titleBarIconStyle: this.readerTitleBarIconStyle,
          readMenuTopBarBlurMode: this.readerReadMenuTopBarBlurMode,
          readMenuTopBarBlurStyle: this.readerReadMenuTopBarBlurStyle,
          readMenuTopBarLiquidGlassButtons: this.readerReadMenuTopBarLiquidGlassButtons,
          readMenuTopBarMergeButtons: this.readerReadMenuTopBarMergeButtons,
          readBarStyle: this.readerReadBarStyle,
          readMenuPaletteStyle: this.readerMenuPaletteStyle,
          readMenuColorMode: this.readerMenuColorMode,
          readMenuBgColor: this.readerMenuBgColor,
          readMenuBgColorNight: this.readerMenuBgColorNight,
          readMenuContainerColor: this.readerMenuContainerColor,
          readMenuContainerColorNight: this.readerMenuContainerColorNight,
          readMenuAccentColor: this.readerMenuAccentColor,
          readMenuAccentColorNight: this.readerMenuAccentColorNight,
          readMenuBorderWidth: this.readerMenuBorderWidth,
          readMenuBorderColor: this.readerMenuBorderColor,
          readMenuBorderColorNight: this.readerMenuBorderColorNight,
          readMenuBlurRadius: this.readerMenuBlurRadius,
          readMenuTextColor: this.readerMenuTextColor,
          readMenuTextColorNight: this.readerMenuTextColorNight,
          readMenuBlurColor: this.readerMenuBlurColor,
          readMenuBlurColorNight: this.readerMenuBlurColorNight,
          showTitleBarIcons: this.readerShowTitleBarIcons,
          titleBarIconPosition: this.readerTitleBarIconPosition,
          readMenuFloatingIconLiquidGlass: this.readerReadMenuFloatingIconLiquidGlass,
          floatingIcons: this.readerFloatingIcons,
          titleBarCustomIcons: this.readerTitleBarCustomIcons,
          readMenuCustomIcons: this.readerReadMenuCustomIcons,
          showMenuIcon: this.readerShowMenuIcon,
          showReadTitleAddition: this.readerShowReadTitleAddition,
          menuAlpha: this.readerMenuAlpha,
          adaptSpecialStyle: this.readerAdaptSpecialStyle,
          onBrightnessAutoChange: (enabled: boolean) => this.setReaderBrightnessAuto(enabled),
          onReadBodyToLhChange: (enabled: boolean) => this.setReaderReadBodyToLh(enabled),
          onUseZhLayoutChange: (enabled: boolean) => this.setReaderUseZhLayout(enabled),
          onPaddingDisplayCutoutsChange: (enabled: boolean) => this.setReaderPaddingDisplayCutouts(enabled),
          onAdaptSpecialStyleChange: (enabled: boolean) => this.setReaderAdaptSpecialStyle(enabled),
          onReadMenuBottomCornerRadiusChange: (value: number) => this.setReaderReadMenuBottomCornerRadius(value),
          onReadMenuFloatingBottomBarChange: (enabled: boolean) => this.setReaderReadMenuFloatingBottomBar(enabled),
          onReadMenuBottomBarBlurModeChange: (value: number) => this.setReaderReadMenuBottomBarBlurMode(value),
          onReadMenuBottomBarBlurStyleChange: (value: number) => this.setReaderReadMenuBottomBarBlurStyle(value),
          onReadMenuBottomBarLiquidGlassButtonsChange: (enabled: boolean) => this.setReaderReadMenuBottomBarLiquidGlassButtons(enabled),
          onReadMenuBlurAlphaChange: (value: number) => this.setReaderReadMenuBlurAlpha(value),
          onReadMenuTopBarTitleCapsuleChange: (enabled: boolean) => this.setReaderReadMenuTopBarTitleCapsule(enabled),
          onTitleBarModeChange: (value: string) => this.setReaderTitleBarMode(value),
          onTitleBarCompactChange: (enabled: boolean) => this.setReaderTitleBarCompact(enabled),
          onTitleBarIconStyleChange: (value: number) => this.setReaderTitleBarIconStyle(value),
          onReadMenuTopBarBlurModeChange: (value: number) => this.setReaderReadMenuTopBarBlurMode(value),
          onReadMenuTopBarBlurStyleChange: (value: number) => this.setReaderReadMenuTopBarBlurStyle(value),
          onReadMenuTopBarLiquidGlassButtonsChange: (enabled: boolean) => this.setReaderReadMenuTopBarLiquidGlassButtons(enabled),
          onReadMenuTopBarMergeButtonsChange: (enabled: boolean) => this.setReaderReadMenuTopBarMergeButtons(enabled),
          onReadBarStyleChange: (value: number) => this.setReaderReadBarStyle(value),
          onReadMenuPaletteStyleChange: (value: string) => this.setReaderReadMenuPaletteStyle(value),
          onReadMenuColorModeChange: (value: number) => this.setReaderReadMenuColorMode(value),
          onReadMenuBgColorChange: (value: string) => this.setReaderReadMenuBgColor(value),
          onReadMenuBgColorNightChange: (value: string) => this.setReaderReadMenuBgColorNight(value),
          onReadMenuContainerColorChange: (value: string) => this.setReaderReadMenuContainerColor(value),
          onReadMenuContainerColorNightChange: (value: string) => this.setReaderReadMenuContainerColorNight(value),
          onReadMenuAccentColorChange: (value: string) => this.setReaderReadMenuAccentColor(value),
          onReadMenuAccentColorNightChange: (value: string) => this.setReaderReadMenuAccentColorNight(value),
          onReadMenuBorderWidthChange: (value: number) => this.setReaderReadMenuBorderWidth(value),
          onReadMenuBorderColorChange: (value: string) => this.setReaderReadMenuBorderColor(value),
          onReadMenuBorderColorNightChange: (value: string) => this.setReaderReadMenuBorderColorNight(value),
          onReadMenuBlurRadiusChange: (value: number) => this.setReaderReadMenuBlurRadius(value),
          onReadMenuTextColorChange: (value: string) => this.setReaderReadMenuTextColor(value),
          onReadMenuTextColorNightChange: (value: string) => this.setReaderReadMenuTextColorNight(value),
          onReadMenuBlurColorChange: (value: string) => this.setReaderReadMenuBlurColor(value),
          onReadMenuBlurColorNightChange: (value: string) => this.setReaderReadMenuBlurColorNight(value),
          onShowTitleBarIconsChange: (value: boolean) => this.setReaderShowTitleBarIcons(value),
          onTitleBarIconPositionChange: (value: number) => this.setReaderTitleBarIconPosition(value),
          onReadMenuFloatingIconLiquidGlassChange: (value: boolean) => this.setReaderReadMenuFloatingIconLiquidGlass(value),
          onFloatingIconsChange: (value: ReaderBottomActionConfig[]) => this.setReaderFloatingIcons(value),
          onTitleBarCustomIconsChange: (value: string) => this.setReaderTitleBarCustomIcons(value),
          onReadMenuCustomIconsChange: (value: string) => this.setReaderReadMenuCustomIcons(value),
          onShowMenuIconChange: (enabled: boolean) => this.setReaderShowMenuIcon(enabled),
          onShowReadTitleAdditionChange: (enabled: boolean) => this.setReaderShowReadTitleAddition(enabled),
          onMenuAlphaChange: (value: number) => this.setReaderMenuAlpha(value),
          onTextSelectMenuConfigChange: (value: string) => this.setReaderTextSelectMenuConfig(value),
          onReadingAnchorEnabledChange: (enabled: boolean) => this.setReaderReadingAnchorEnabled(enabled),
          onReadAloudDetachReminderEnabledChange: (enabled: boolean) => this.setReaderReadAloudDetachReminderEnabled(enabled),
              onSwipeToAddBookmarkChange: (enabled: boolean) => this.setReaderSwipeToAddBookmark(enabled),
              onBookmarkBadgeSizeChange: (value: number) => this.setReaderBookmarkBadgeSize(value),
              onPickBookmarkBadgeImage: (): void => { this.pickReaderBookmarkBadgeImage(); },
              onResetBookmarkBadgeImage: (): void => this.resetReaderBookmarkBadgeImage(),
              onSelectTextChange: (enabled: boolean) => this.setReaderSelectText(enabled),
              onSliderVibratorChange: (enabled: boolean) => this.setReaderSliderVibrator(enabled),
              onSelectVibratorChange: (enabled: boolean) => this.setReaderSelectVibrator(enabled),
              onChineseConverterTypeChange: (value: number) => this.setReaderChineseConverterType(value),
              textColor: this.readerTextColor,
              textColorNight: this.readerTextColorNight,
              textAccentColor: this.readerTextAccentColor,
              textAccentColorNight: this.readerTextAccentColorNight,
              bgStr: this.readerBgStr,
              bgStrNight: this.readerBgStrNight,
              bgType: this.readerBgType,
              bgTypeNight: this.readerBgTypeNight,
              bgAlpha: this.readerBgAlpha,
              darkStatusIcon: this.readerDarkStatusIcon,
              darkStatusIconNight: this.readerDarkStatusIconNight,
              titleMode: this.readerTitleMode,
              titleSize: this.readerTitleSize,
              titleSizeRelative: this.readerTitleSizeRelative,
              titleTopSpacing: this.readerTitleTopSpacing,
              titleBottomSpacing: this.readerTitleBottomSpacing,
              titleColor: this.readerTitleColor,
              titleColorNight: this.readerTitleColorNight,
              titleBold: this.readerTitleBold,
              titleLineSpacingExtra: this.readerTitleLineSpacingExtra,
              titleLineSpacingSub: this.readerTitleLineSpacingSub,
              titleSegType: this.readerTitleSegType,
              titleSegScaling: this.readerTitleSegScaling,
              titleSegDistance: this.readerTitleSegDistance,
              titleSegFlag: this.readerTitleSegFlag,
              removeRepeatedTitle: this.readerRemoveRepeatedTitle,
              onTextColorChange: (value: string, night: boolean) => this.setReaderTextColor(value, night),
              onTextAccentColorChange: (value: string, night: boolean) => this.setReaderTextAccentColor(value, night),
              onBackgroundColorChange: (value: string, night: boolean) => this.setReaderBackgroundColor(value, night),
              onBackgroundImageChange: (path: string, night: boolean) => this.setReaderBackgroundImage(path, night),
              onBgAlphaChange: (value: number) => this.setReaderBgAlpha(value),
              onDarkStatusIconChange: (enabled: boolean, night: boolean) => this.setReaderDarkStatusIcon(enabled, night),
              onPickBackgroundImage: (night: boolean): void => { this.pickReaderBackgroundImage(night); },
              onTitleModeChange: (value: number) => this.setReaderTitleMode(value),
              onTitleSizeChange: (value: number) => this.setReaderTitleSize(value),
              onTitleSizeRelativeChange: (relative: boolean) => this.setReaderTitleSizeRelative(relative),
              onTitleSpacingChange: (top: number, bottom: number) => this.setReaderTitleSpacing(top, bottom),
              onTitleColorChange: (value: string, night: boolean) => this.setReaderTitleColor(value, night),
              onTitleBoldChange: (value: number) => this.setReaderTitleBold(value),
              onTitleLineSpacingChange: (extra: number, sub: number) => this.setReaderTitleLineSpacing(extra, sub),
              onTitleSegTypeChange: (value: number) => this.setReaderTitleSegType(value),
              onTitleSegScalingChange: (value: number) => this.setReaderTitleSegScaling(value),
              onTitleSegDistanceChange: (value: number) => this.setReaderTitleSegDistance(value),
              onTitleSegFlagChange: (value: string) => this.setReaderTitleSegFlag(value),
              onRemoveSameTitleChange: (enabled: boolean) => this.setRemoveRepeatedTitle(enabled),
              onMaxLengthWithNoTocChange: (value: number) => this.setReaderMaxLengthWithNoToc(value),
          clickRegionActions: this.readerClickRegionActions,
          onClickRegionActionsChange: (actions: string[]) => this.setReaderClickRegionActions(actions),
          clickImageBehavior: this.readerClickImageBehavior,
          onClickImageBehaviorChange: (value: string) => this.setReaderClickImageBehavior(value),
          hideStatusBar: this.readerHideStatusBar,
          hideNavigationBar: this.readerHideNavigationBar,
          onHideStatusBarChange: (enabled: boolean) => this.setReaderHideStatusBar(enabled),
          onHideNavigationBarChange: (enabled: boolean) => this.setReaderHideNavigationBar(enabled),
          infoSettings: this.readerInfoSettings,
          onInfoSettingsChange: (settings: ReaderInfoSettings) => this.setReaderInfoSettings(settings),
          onProgressBehaviorChange: (value: string) => this.setReaderProgressBehavior(value),
          readSliderMode: this.readerReadSliderMode,
          onReadSliderModeChange: (value: string) => this.setReaderReadSliderMode(value),
          pageTouchSlop: this.readerPageTouchSlop,
          onPageTouchSlopChange: (value: number) => this.setReaderPageTouchSlop(value),
          onBottomActionTextChange: (enabled: boolean) => this.setReaderBottomActionText(enabled),
          onShareLayoutChange: (enabled: boolean) => this.setReaderShareLayout(enabled),
          onToggleNightMode: () => this.toggleReaderNightMode(),
          onEyeProtectionToggle: () => this.toggleEyeProtection(),
          onEyeProtectionEnabledChange: (enabled: boolean) => this.setEyeProtectionEnabled(enabled),
          onEyeProtectionAutoNightChange: (enabled: boolean) => this.setEyeProtectionAutoNight(enabled),
          onEyeProtectionScheduleChange: (enabled: boolean) => this.setEyeProtectionSchedule(enabled),
          onEyeProtectionIntensityChange: (value: number) => this.setEyeProtectionIntensity(value),
          onEyeProtectionStartTimeChange: (value: string) => this.setEyeProtectionStartTime(value),
          onEyeProtectionEndTimeChange: (value: string) => this.setEyeProtectionEndTime(value),
          onUnavailableAction: (message: string) => this.showUnavailableAction(message),
          asSheet: false,
          onBack: () => this.route = this.settingsReturnRoute,
          onFontSizeChange: (fontSize: number) => this.setReaderFontSize(fontSize),
              onTextItalicChange: (enabled: boolean) => this.setReaderTextItalic(enabled),
              onTextBoldChange: (weight: number) => this.setReaderTextBold(weight),
              onTextShadowChange: (enabled: boolean) => this.setReaderTextShadow(enabled),
              onShadowRadiusChange: (value: number) => this.setReaderShadowRadius(value),
              onShadowDxChange: (value: number) => this.setReaderShadowDx(value),
              onShadowDyChange: (value: number) => this.setReaderShadowDy(value),
              onUnderlineChange: (enabled: boolean) => this.setReaderUnderline(enabled),
              onDottedLineChange: (enabled: boolean) => this.setReaderDottedLine(enabled),
              onTextShadowColorChange: (value: string, night: boolean) => this.setReaderTextShadowColor(value, night),
              onUnderlineColorChange: (value: string, night: boolean) => this.setReaderUnderlineColor(value, night),
              onUnderlineHeightChange: (value: number) => this.setReaderUnderlineHeight(value),
              onUnderlinePaddingChange: (value: number) => this.setReaderUnderlinePadding(value),
              onUnderlineExtendChange: (enabled: boolean) => this.setReaderUnderlineExtend(enabled),
              onUseUnderlineChange: (enabled: boolean) => this.setReaderUseUnderline(enabled),
              onThemeGridColumnsChange: (columns: number) => this.setReaderThemeGridColumns(columns),
              onDottedBaseChange: (value: number) => this.setReaderDottedBase(value),
              onDottedRatioChange: (value: number) => this.setReaderDottedRatio(value),
              onTextFontChange: (fontPath: string) => this.setReaderTextFont(fontPath),
              onTitleFontChange: (fontPath: string) => this.setReaderTitleFont(fontPath),
              onSystemTypefacesChange: (index: number) => this.setReaderSystemTypefaces(index),
              onTextFullJustifyChange: (enabled: boolean) => this.setReaderTextFullJustify(enabled),
              onTextBottomJustifyChange: (enabled: boolean) => this.setReaderTextBottomJustify(enabled),
          onParagraphSpacingChange: (value: number) => this.setReaderParagraphSpacing(value),
          onLineSpacingChange: (value: number) => this.setReaderLineSpacing(value),
          onLetterSpacingChange: (value: number) => this.setReaderLetterSpacing(value),
          onParagraphIndentCountChange: (count: number) => this.setReaderParagraphIndentCount(count),
          onPaperChange: (paperIndex: number) => this.setReaderPaperIndex(paperIndex),
          onAddBackgroundStyle: (): number => this.addReaderBackgroundStyle(),
          onUpdateBackgroundStyle: (index: number, name: string, dayColor: string, nightColor: string): void =>
            this.updateReaderBackgroundStyle(index, name, dayColor, nightColor),
          onRemoveBackgroundStyle: (index: number): void => this.removeReaderBackgroundStyle(index),
          onMoveBackgroundStyle: (from: number, to: number): void => this.moveReaderBackgroundStyle(from, to)
        })
        }
  }

  /** 路由对应的主标签页序号（Swiper 的 index）。非主标签页返回 0。 */

  /**
   * 该路由是否参与双栏。
   *
   * 对齐上游 `ui/main/MainPaneNavigation.kt` 的 `standaloneMainRoutes`：阅读页、阅读内搜索、
   * 阅读设置、目录、朗读设置、本地导入这六类在本地是「全屏内容」，不并排。
   * 上游那八类里 ReadManga / SourceLogin / WebView / RssRead 本地没有独立路由（书源登录与
   * 网页在 ProfileSubPage 内部、RSS 正文在订阅页内部），所以只剩这六条。
   */
  private supportsMainPanes(route: AppRoute): boolean {
    return route !== AppRoute.READER && route !== AppRoute.READER_SEARCH &&
      route !== AppRoute.READER_SETTINGS && route !== AppRoute.CATALOG &&
      route !== AppRoute.CATALOG_FULLSCREEN &&
      route !== AppRoute.READ_ALOUD_SETTINGS && route !== AppRoute.LOCAL_BOOK_IMPORT &&
      // 远程书籍页是独立整页（上游 `MainRouteImportRemote` 走 NavDisplay 全屏），不参与双栏并列。
      route !== AppRoute.REMOTE_BOOK;
  }

  /**
   * 维护双栏返回栈。路由变化时调用。
   *
   * 规则对齐上游 `MainPaneNavigation.kt:selectMainPaneChild` 的栈语义：
   * 回到主标签页时栈只剩它自己；进入详情时压在栈顶；退回上一级时截断到那一级。
   */
  private syncPaneStack(): void {
    const route = this.route;
    if (this.isPrimaryTabRouteOf(route)) {
      if (this.paneStack.length !== 1 || this.paneStack[0] !== route) {
        this.paneStack = [route];
      }
      return;
    }
    const existing = this.paneStack.indexOf(route);
    if (existing >= 0) {
      // 退回栈里已有的一级：把它之后的都弹掉。
      if (existing !== this.paneStack.length - 1) {
        this.paneStack = this.paneStack.slice(0, existing + 1);
      }
      return;
    }
    this.paneStack = this.paneStack.concat([route]);
  }

  /**
   * 当前的双栏矩形；返回 null 表示单栏。
   *
   * 尺寸取内容层（`paneAreaWidthVp`），不取整窗宽度：侧栏那 88vp 不在并排区内。
   * `isContainer` 对齐上游 `MainActivity.kt:512` 的 `paneParentIsHome`——左栏是首页时用 420vp。
   */
  private currentPaneLayout(): MainPaneLayout | null {
    if (this.paneAreaWidthVp <= 0 || this.paneAreaHeightVp <= 0) { return null; }
    const listRoute = this.paneListRoute();
    if (listRoute === null) { return null; }
    return paneLayout(this.themeMultiPaneMode, this.paneAreaWidthVp, this.paneAreaHeightVp,
      0, listRoute === AppRoute.HOME);
  }

  /**
   * 双栏时左栏渲染的路由；单栏返回 null。
   *
   * 栈尾两项都要参与双栏才成对（上游 `MainActivity.kt:515` 的 `hasAdaptivePair`）。
   */
  private paneListRoute(): AppRoute | null {
    if (this.paneStack.length < 2) { return null; }
    const listRoute = this.paneStack[this.paneStack.length - 2];
    const detailRoute = this.paneStack[this.paneStack.length - 1];
    if (!this.supportsMainPanes(listRoute) || !this.supportsMainPanes(detailRoute)) { return null; }
    return listRoute;
  }

  /**
   * 双栏展开/收回动画，对齐上游 `ListDetailSceneStrategy.kt:275-292` 的 `LaunchedEffect`：
   * 从单栏进来时从 0 播到 1（左栏从占满收到窗格宽、右栏从右侧滑入）；
   * 换右栏内容或下钻时直接置 1（`snapTo(1f)`，不重播）；返回时从 1 播回 0。
   * 时长取 `ui/main/ModalOverlaySceneStrategy.kt:37` 的 `NAV_SLIDE_DURATION_MILLIS = 480`。
   */
  private syncPaneExpansion(): void {
    const target = this.currentPaneLayout() === null ? 0 : 1;
    if (this.paneExpansion === target) { return; }
    this.getUIContext().animateTo({ duration: 480, curve: Curve.FastOutSlowIn }, () => {
      this.paneExpansion = target;
    });
  }

  /** 左栏宽度（vp），对齐上游 `ListDetailSceneStrategy.kt:303` 的 `listPaneWidthOf`。 */
  private listPaneWidthNow(): number {
    return listPaneWidthOf(this.paneAreaWidthVp, this.paneListRoute() === AppRoute.HOME);
  }

  /** 右栏宽度（vp），对齐上游 `ListDetailSceneStrategy.kt:304` 的 `detailWidth`。 */
  private detailPaneWidthNow(): number {
    return Math.max(0, this.paneAreaWidthVp - this.listPaneWidthNow() - MAIN_PANE_GAP);
  }

  private tabIndexOf(route: AppRoute): number {
    if (route === AppRoute.BOOKSHELF) { return 1; }
    if (route === AppRoute.DISCOVER) { return 2; }
    if (route === AppRoute.SUBSCRIPTIONS) { return 3; }
    if (route === AppRoute.PROFILE) { return 4; }
    return 0;
  }

  /** 按参数判定是否为主标签页之一（对齐 `isPrimaryTabRoute()`，供双栏左栏使用）。 */
  private isPrimaryTabRouteOf(route: AppRoute): boolean {
    return route === AppRoute.HOME || route === AppRoute.BOOKSHELF ||
      route === AppRoute.DISCOVER || route === AppRoute.SUBSCRIPTIONS ||
      route === AppRoute.PROFILE;
  }

  /**
   * 阅读设置面板（C-32 内嵌形态）：上游 ReadBookMenuBar.kt:374 的 expanded 态是
   * 「底栏 Surface 内部换内容」（:634-740 的 AnimatedContent 按 ReadBookMenuRoute 切），
   * 所以设置面板必须是底栏的子节点 —— 由 ReaderPage 以 settingsSlot 插槽接收，
   * 四组展开态参数（模糊 32dp / 底色下限 0.85 / 外边距归零 / 上圆角 24dp）才能作用在
   * 同一个 Surface 上。
   *
   * 传法用箭头函数包装（见 components/CollapsingSettingsHeader.ets:9-17：直接传方法引用
   * 会让 builder 的 this 被重绑到接收组件，点返回会抛 undefined is not callable）。
   */
  @Builder
  private readerSettingsSlot() {
        ReaderSettingsPage({
          fontSize: this.readerFontSize,
    paragraphSpacing: this.readerParagraphSpacing,
    lineSpacing: this.readerLineSpacing,
    letterSpacing: this.readerLetterSpacing,
    paragraphIndent: this.readerParagraphIndent,
          textFont: this.readerTextFont,
          titleFont: this.readerTitleFont,
          systemTypefaces: this.readerSystemTypefaces,
          textItalic: this.readerTextItalic,
          textBold: this.readerTextBold,
          textShadow: this.readerTextShadow,
          shadowRadius: this.readerShadowRadius,
          shadowDx: this.readerShadowDx,
          shadowDy: this.readerShadowDy,
          underline: this.readerUnderline,
          dottedLine: this.readerDottedLine,
          textShadowColor: this.readerTextShadowColor,
          textShadowColorN: this.readerTextShadowColorN,
          underlineColor: this.readerUnderlineColor,
          underlineColorNight: this.readerUnderlineColorNight,
          underlineHeight: this.readerUnderlineHeight,
          underlinePadding: this.readerUnderlinePadding,
          underlineExtend: this.readerUnderlineExtend,
          useUnderline: this.readerUseUnderline,
          useNewTocSheet: this.readerUseNewTocSheet,
          optimizeRender: this.readerOptimizeRender,
          readUrlInBrowser: this.readerReadUrlInBrowser,
          themeGridColumns: this.readerThemeGridColumns,
          dottedBase: this.readerDottedBase,
          dottedRatio: this.readerDottedRatio,
    textFullJustify: this.readerTextFullJustify,
    textBottomJustify: this.readerTextBottomJustify,
          paperIndex: this.paperIndex,
          backgroundStyles: this.backgroundStyles,
          shareLayout: this.shareReaderStyleLayout,
          readerNightMode: this.readerNightMode,
          eyeProtectionActive: this.isEyeProtectionActive(),
          eyeProtectionEnabled: this.eyeProtectionEnabled,
          eyeProtectionAutoNight: this.eyeProtectionAutoNight,
          eyeProtectionSchedule: this.eyeProtectionSchedule,
          eyeProtectionIntensity: this.eyeProtectionIntensity,
          eyeProtectionStartTime: this.eyeProtectionStartTime,
          eyeProtectionEndTime: this.eyeProtectionEndTime,
          showBottomActionText: this.showReaderBottomActionText,
          bottomIconStyle: this.readerBottomIconStyle,
          bottomItemsPerRow: this.readerBottomItemsPerRow,
          bottomRowCount: this.readerBottomRowCount,
          bottomActions: this.readerBottomActions,
          topActions: this.readerTopActions,
          progressBehavior: this.readerProgressBehavior,
          paddingSettings: this.readerPaddingSettings,
          onPaddingSettingsChange: (settings: ReaderPaddingSettings) => this.setReaderPaddingSettings(settings),
          screenOrientation: this.readerScreenOrientation,
          onScreenOrientationChange: (orientation: string) => this.setReaderScreenOrientation(orientation),
          keepLight: this.readerKeepLight,
          onKeepLightChange: (value: string) => this.setReaderKeepLight(value),
          volumeKeyPage: this.readerVolumeKeyPage,
          onVolumeKeyPageChange: (enabled: boolean) => this.setReaderVolumeKeyPage(enabled),
          volumeKeyPageOnPlay: this.readerVolumeKeyPageOnPlay,
          onVolumeKeyPageOnPlayChange: (enabled: boolean) => this.setReaderVolumeKeyPageOnPlay(enabled),
          keyPageOnLongPress: this.readerKeyPageOnLongPress,
          onKeyPageOnLongPressChange: (enabled: boolean) => this.setReaderKeyPageOnLongPress(enabled),
          noAnimScrollPage: this.readerNoAnimScrollPage,
          prevKeys: this.readerPrevKeys,
          nextKeys: this.readerNextKeys,
          mouseWheelPage: this.readerMouseWheelPage,
          expandTextMenu: this.readerExpandTextMenu,
          showSelectMenuIcon: this.readerShowSelectMenuIcon,
          textSelectMenuConfig: this.readerTextSelectMenuConfig,
          doubleHorizontalPage: this.readerDoubleHorizontalPage,
          autoSuggestDayNight: this.readerAutoSuggestDayNight,
          disableReturnKey: this.readerDisableReturnKey,
          autoChangeSource: this.readerAutoChangeSource,
          defaultSourceChangeAll: this.readerDefaultSourceChangeAll,
          readingAnchorEnabled: this.readerReadingAnchorEnabled,
          readAloudDetachReminderEnabled: this.readerReadAloudDetachReminderEnabled,
    swipeToAddBookmark: this.readerSwipeToAddBookmark,
    bookmarkBadgeSize: this.readerBookmarkBadgeSize,
    bookmarkBadgeImage: this.readerBookmarkBadgeImage,
    selectText: this.readerSelectText,
    sliderVibrator: this.readerSliderVibrator,
    selectVibrator: this.readerSelectVibrator,
    chineseConverterType: this.readerChineseConverterType,
    maxLengthWithNoToc: this.readerMaxLengthWithNoToc,
          onNoAnimScrollPageChange: (enabled: boolean) => this.setReaderNoAnimScrollPage(enabled),
          onPrevKeysChange: (value: string) => this.setReaderPrevKeys(value),
          onNextKeysChange: (value: string) => this.setReaderNextKeys(value),
          onMouseWheelPageChange: (enabled: boolean) => this.setReaderMouseWheelPage(enabled),
          onExpandTextMenuChange: (enabled: boolean) => this.setReaderExpandTextMenu(enabled),
          onShowSelectMenuIconChange: (enabled: boolean) => this.setReaderShowSelectMenuIcon(enabled),
          onDoubleHorizontalPageChange: (value: string) => this.setReaderDoubleHorizontalPage(value),
          onAutoSuggestDayNightChange: (enabled: boolean) => this.setReaderAutoSuggestDayNight(enabled),
          onAutoChangeSourceChange: (enabled: boolean) => this.setReaderAutoChangeSource(enabled),
          onDefaultSourceChangeAllChange: (enabled: boolean) => this.setReaderDefaultSourceChangeAll(enabled),
          onDisableReturnKeyChange: (enabled: boolean) => this.setReaderDisableReturnKey(enabled),
          onReadUrlInBrowserChange: (enabled: boolean) => this.setReaderReadUrlInBrowser(enabled),
          onUseNewTocSheetChange: (enabled: boolean) => this.setReaderUseNewTocSheet(enabled),
          onOptimizeRenderChange: (enabled: boolean) => this.setReaderOptimizeRender(enabled),
          readBrightness: this.readerReadBrightness,
          onReadBrightnessChange: (value: number) => this.setReaderReadBrightness(value),
          showBrightnessView: this.readerShowBrightnessView,
          onShowBrightnessViewChange: (value: string) => this.setReaderShowBrightnessView(value),
          brightnessVwPos: this.readerBrightnessVwPos,
          onBrightnessVwPosChange: (value: string) => this.setReaderBrightnessVwPos(value),
          brightnessAuto: this.readerBrightnessAuto,
          readBodyToLh: this.readerReadBodyToLh,
          useZhLayout: this.readerUseZhLayout,
          paddingDisplayCutouts: this.readerPaddingDisplayCutouts,
          readMenuBottomCornerRadius: this.readerReadMenuBottomCornerRadius,
          readMenuFloatingBottomBar: this.readerReadMenuFloatingBottomBar,
          readMenuBottomBarBlurMode: this.readerReadMenuBottomBarBlurMode,
          readMenuBottomBarBlurStyle: this.readerReadMenuBottomBarBlurStyle,
          readMenuBottomBarLiquidGlassButtons: this.readerReadMenuBottomBarLiquidGlassButtons,
          readMenuBlurAlpha: this.readerReadMenuBlurAlpha,
          readMenuTopBarTitleCapsule: this.readerReadMenuTopBarTitleCapsule,
          titleBarMode: this.readerTitleBarMode,
          titleBarCompact: this.readerTitleBarCompact,
          titleBarIconStyle: this.readerTitleBarIconStyle,
          readMenuTopBarBlurMode: this.readerReadMenuTopBarBlurMode,
          readMenuTopBarBlurStyle: this.readerReadMenuTopBarBlurStyle,
          readMenuTopBarLiquidGlassButtons: this.readerReadMenuTopBarLiquidGlassButtons,
          readMenuTopBarMergeButtons: this.readerReadMenuTopBarMergeButtons,
          readBarStyle: this.readerReadBarStyle,
          readMenuPaletteStyle: this.readerMenuPaletteStyle,
          readMenuColorMode: this.readerMenuColorMode,
          readMenuBgColor: this.readerMenuBgColor,
          readMenuBgColorNight: this.readerMenuBgColorNight,
          readMenuContainerColor: this.readerMenuContainerColor,
          readMenuContainerColorNight: this.readerMenuContainerColorNight,
          readMenuAccentColor: this.readerMenuAccentColor,
          readMenuAccentColorNight: this.readerMenuAccentColorNight,
          readMenuBorderWidth: this.readerMenuBorderWidth,
          readMenuBorderColor: this.readerMenuBorderColor,
          readMenuBorderColorNight: this.readerMenuBorderColorNight,
          readMenuBlurRadius: this.readerMenuBlurRadius,
          readMenuTextColor: this.readerMenuTextColor,
          readMenuTextColorNight: this.readerMenuTextColorNight,
          readMenuBlurColor: this.readerMenuBlurColor,
          readMenuBlurColorNight: this.readerMenuBlurColorNight,
          showTitleBarIcons: this.readerShowTitleBarIcons,
          titleBarIconPosition: this.readerTitleBarIconPosition,
          readMenuFloatingIconLiquidGlass: this.readerReadMenuFloatingIconLiquidGlass,
          floatingIcons: this.readerFloatingIcons,
          titleBarCustomIcons: this.readerTitleBarCustomIcons,
          readMenuCustomIcons: this.readerReadMenuCustomIcons,
          showMenuIcon: this.readerShowMenuIcon,
          showReadTitleAddition: this.readerShowReadTitleAddition,
          menuAlpha: this.readerMenuAlpha,
          adaptSpecialStyle: this.readerAdaptSpecialStyle,
          onBrightnessAutoChange: (enabled: boolean) => this.setReaderBrightnessAuto(enabled),
          onReadBodyToLhChange: (enabled: boolean) => this.setReaderReadBodyToLh(enabled),
          onUseZhLayoutChange: (enabled: boolean) => this.setReaderUseZhLayout(enabled),
          onPaddingDisplayCutoutsChange: (enabled: boolean) => this.setReaderPaddingDisplayCutouts(enabled),
          onAdaptSpecialStyleChange: (enabled: boolean) => this.setReaderAdaptSpecialStyle(enabled),
          onReadMenuBottomCornerRadiusChange: (value: number) => this.setReaderReadMenuBottomCornerRadius(value),
          onReadMenuFloatingBottomBarChange: (enabled: boolean) => this.setReaderReadMenuFloatingBottomBar(enabled),
          onReadMenuBottomBarBlurModeChange: (value: number) => this.setReaderReadMenuBottomBarBlurMode(value),
          onReadMenuBottomBarBlurStyleChange: (value: number) => this.setReaderReadMenuBottomBarBlurStyle(value),
          onReadMenuBottomBarLiquidGlassButtonsChange: (enabled: boolean) => this.setReaderReadMenuBottomBarLiquidGlassButtons(enabled),
          onReadMenuBlurAlphaChange: (value: number) => this.setReaderReadMenuBlurAlpha(value),
          onReadMenuTopBarTitleCapsuleChange: (enabled: boolean) => this.setReaderReadMenuTopBarTitleCapsule(enabled),
          onTitleBarModeChange: (value: string) => this.setReaderTitleBarMode(value),
          onTitleBarCompactChange: (enabled: boolean) => this.setReaderTitleBarCompact(enabled),
          onTitleBarIconStyleChange: (value: number) => this.setReaderTitleBarIconStyle(value),
          onReadMenuTopBarBlurModeChange: (value: number) => this.setReaderReadMenuTopBarBlurMode(value),
          onReadMenuTopBarBlurStyleChange: (value: number) => this.setReaderReadMenuTopBarBlurStyle(value),
          onReadMenuTopBarLiquidGlassButtonsChange: (enabled: boolean) => this.setReaderReadMenuTopBarLiquidGlassButtons(enabled),
          onReadMenuTopBarMergeButtonsChange: (enabled: boolean) => this.setReaderReadMenuTopBarMergeButtons(enabled),
          onReadBarStyleChange: (value: number) => this.setReaderReadBarStyle(value),
          onReadMenuPaletteStyleChange: (value: string) => this.setReaderReadMenuPaletteStyle(value),
          onReadMenuColorModeChange: (value: number) => this.setReaderReadMenuColorMode(value),
          onReadMenuBgColorChange: (value: string) => this.setReaderReadMenuBgColor(value),
          onReadMenuBgColorNightChange: (value: string) => this.setReaderReadMenuBgColorNight(value),
          onReadMenuContainerColorChange: (value: string) => this.setReaderReadMenuContainerColor(value),
          onReadMenuContainerColorNightChange: (value: string) => this.setReaderReadMenuContainerColorNight(value),
          onReadMenuAccentColorChange: (value: string) => this.setReaderReadMenuAccentColor(value),
          onReadMenuAccentColorNightChange: (value: string) => this.setReaderReadMenuAccentColorNight(value),
          onReadMenuBorderWidthChange: (value: number) => this.setReaderReadMenuBorderWidth(value),
          onReadMenuBorderColorChange: (value: string) => this.setReaderReadMenuBorderColor(value),
          onReadMenuBorderColorNightChange: (value: string) => this.setReaderReadMenuBorderColorNight(value),
          onReadMenuBlurRadiusChange: (value: number) => this.setReaderReadMenuBlurRadius(value),
          onReadMenuTextColorChange: (value: string) => this.setReaderReadMenuTextColor(value),
          onReadMenuTextColorNightChange: (value: string) => this.setReaderReadMenuTextColorNight(value),
          onReadMenuBlurColorChange: (value: string) => this.setReaderReadMenuBlurColor(value),
          onReadMenuBlurColorNightChange: (value: string) => this.setReaderReadMenuBlurColorNight(value),
          onShowTitleBarIconsChange: (value: boolean) => this.setReaderShowTitleBarIcons(value),
          onTitleBarIconPositionChange: (value: number) => this.setReaderTitleBarIconPosition(value),
          onReadMenuFloatingIconLiquidGlassChange: (value: boolean) => this.setReaderReadMenuFloatingIconLiquidGlass(value),
          onFloatingIconsChange: (value: ReaderBottomActionConfig[]) => this.setReaderFloatingIcons(value),
          onTitleBarCustomIconsChange: (value: string) => this.setReaderTitleBarCustomIcons(value),
          onReadMenuCustomIconsChange: (value: string) => this.setReaderReadMenuCustomIcons(value),
          onShowMenuIconChange: (enabled: boolean) => this.setReaderShowMenuIcon(enabled),
          onShowReadTitleAdditionChange: (enabled: boolean) => this.setReaderShowReadTitleAddition(enabled),
          onMenuAlphaChange: (value: number) => this.setReaderMenuAlpha(value),
          onTextSelectMenuConfigChange: (value: string) => this.setReaderTextSelectMenuConfig(value),
          onReadingAnchorEnabledChange: (enabled: boolean) => this.setReaderReadingAnchorEnabled(enabled),
          onReadAloudDetachReminderEnabledChange: (enabled: boolean) => this.setReaderReadAloudDetachReminderEnabled(enabled),
          onSwipeToAddBookmarkChange: (enabled: boolean) => this.setReaderSwipeToAddBookmark(enabled),
          onBookmarkBadgeSizeChange: (value: number) => this.setReaderBookmarkBadgeSize(value),
          onPickBookmarkBadgeImage: (): void => { this.pickReaderBookmarkBadgeImage(); },
          onResetBookmarkBadgeImage: (): void => this.resetReaderBookmarkBadgeImage(),
          onSelectTextChange: (enabled: boolean) => this.setReaderSelectText(enabled),
          onSliderVibratorChange: (enabled: boolean) => this.setReaderSliderVibrator(enabled),
          onSelectVibratorChange: (enabled: boolean) => this.setReaderSelectVibrator(enabled),
          onChineseConverterTypeChange: (value: number) => this.setReaderChineseConverterType(value),
          textColor: this.readerTextColor,
          textColorNight: this.readerTextColorNight,
          textAccentColor: this.readerTextAccentColor,
          textAccentColorNight: this.readerTextAccentColorNight,
          bgStr: this.readerBgStr,
          bgStrNight: this.readerBgStrNight,
          bgType: this.readerBgType,
          bgTypeNight: this.readerBgTypeNight,
          bgAlpha: this.readerBgAlpha,
          darkStatusIcon: this.readerDarkStatusIcon,
          darkStatusIconNight: this.readerDarkStatusIconNight,
          titleMode: this.readerTitleMode,
          titleSize: this.readerTitleSize,
          titleSizeRelative: this.readerTitleSizeRelative,
          titleTopSpacing: this.readerTitleTopSpacing,
          titleBottomSpacing: this.readerTitleBottomSpacing,
          titleColor: this.readerTitleColor,
          titleColorNight: this.readerTitleColorNight,
          titleBold: this.readerTitleBold,
          titleLineSpacingExtra: this.readerTitleLineSpacingExtra,
          titleLineSpacingSub: this.readerTitleLineSpacingSub,
          titleSegType: this.readerTitleSegType,
          titleSegScaling: this.readerTitleSegScaling,
          titleSegDistance: this.readerTitleSegDistance,
          titleSegFlag: this.readerTitleSegFlag,
          removeRepeatedTitle: this.readerRemoveRepeatedTitle,
          onTextColorChange: (value: string, night: boolean) => this.setReaderTextColor(value, night),
          onTextAccentColorChange: (value: string, night: boolean) => this.setReaderTextAccentColor(value, night),
          onBackgroundColorChange: (value: string, night: boolean) => this.setReaderBackgroundColor(value, night),
          onBackgroundImageChange: (path: string, night: boolean) => this.setReaderBackgroundImage(path, night),
          onBgAlphaChange: (value: number) => this.setReaderBgAlpha(value),
          onDarkStatusIconChange: (enabled: boolean, night: boolean) => this.setReaderDarkStatusIcon(enabled, night),
          onPickBackgroundImage: (night: boolean): void => { this.pickReaderBackgroundImage(night); },
          onTitleModeChange: (value: number) => this.setReaderTitleMode(value),
          onTitleSizeChange: (value: number) => this.setReaderTitleSize(value),
          onTitleSizeRelativeChange: (relative: boolean) => this.setReaderTitleSizeRelative(relative),
          onTitleSpacingChange: (top: number, bottom: number) => this.setReaderTitleSpacing(top, bottom),
          onTitleColorChange: (value: string, night: boolean) => this.setReaderTitleColor(value, night),
          onTitleBoldChange: (value: number) => this.setReaderTitleBold(value),
          onTitleLineSpacingChange: (extra: number, sub: number) => this.setReaderTitleLineSpacing(extra, sub),
          onTitleSegTypeChange: (value: number) => this.setReaderTitleSegType(value),
          onTitleSegScalingChange: (value: number) => this.setReaderTitleSegScaling(value),
          onTitleSegDistanceChange: (value: number) => this.setReaderTitleSegDistance(value),
          onTitleSegFlagChange: (value: string) => this.setReaderTitleSegFlag(value),
          onRemoveSameTitleChange: (enabled: boolean) => this.setRemoveRepeatedTitle(enabled),
          onMaxLengthWithNoTocChange: (value: number) => this.setReaderMaxLengthWithNoToc(value),
          clickRegionActions: this.readerClickRegionActions,
          onClickRegionActionsChange: (actions: string[]) => this.setReaderClickRegionActions(actions),
          clickImageBehavior: this.readerClickImageBehavior,
          onClickImageBehaviorChange: (value: string) => this.setReaderClickImageBehavior(value),
          hideStatusBar: this.readerHideStatusBar,
          hideNavigationBar: this.readerHideNavigationBar,
          onHideStatusBarChange: (enabled: boolean) => this.setReaderHideStatusBar(enabled),
          onHideNavigationBarChange: (enabled: boolean) => this.setReaderHideNavigationBar(enabled),
          infoSettings: this.readerInfoSettings,
          onInfoSettingsChange: (settings: ReaderInfoSettings) => this.setReaderInfoSettings(settings),
          pageAnimationIndex: this.readerPageAnimation,
          pageAnimationEInkIndex: this.readerPageAnimationEInk,
          animationSpeedIndex: this.readerAnimationSpeed,
          onBottomIconStyleChange: (style: number) => this.setReaderBottomIconStyle(style),
          onBottomItemsPerRowChange: (count: number) => this.setReaderBottomItemsPerRow(count),
          onBottomRowCountChange: (count: number) => this.setReaderBottomRowCount(count),
          onBottomActionsChange: (actions: ReaderBottomActionConfig[]) => this.setReaderBottomActions(actions),
          onTopActionsChange: (actions: ReaderBottomActionConfig[]) => this.setReaderTopActions(actions),
          onProgressBehaviorChange: (value: string) => this.setReaderProgressBehavior(value),
          readSliderMode: this.readerReadSliderMode,
          onReadSliderModeChange: (value: string) => this.setReaderReadSliderMode(value),
          pageTouchSlop: this.readerPageTouchSlop,
          onPageTouchSlopChange: (value: number) => this.setReaderPageTouchSlop(value),
          onPageAnimationChange: (animation: number) => this.setReaderPageAnimation(animation),
          onPageAnimationEInkChange: (animation: number) => this.setReaderPageAnimationEInk(animation),
          onAnimationSpeedChange: (speed: number) => this.setReaderAnimationSpeed(speed),
          onBottomActionTextChange: (enabled: boolean) => this.setReaderBottomActionText(enabled),
          onShareLayoutChange: (enabled: boolean) => this.setReaderShareLayout(enabled),
          onToggleNightMode: () => this.toggleReaderNightMode(),
          onEyeProtectionToggle: () => this.toggleEyeProtection(),
          onEyeProtectionEnabledChange: (enabled: boolean) => this.setEyeProtectionEnabled(enabled),
          onEyeProtectionAutoNightChange: (enabled: boolean) => this.setEyeProtectionAutoNight(enabled),
          onEyeProtectionScheduleChange: (enabled: boolean) => this.setEyeProtectionSchedule(enabled),
          onEyeProtectionIntensityChange: (value: number) => this.setEyeProtectionIntensity(value),
          onEyeProtectionStartTimeChange: (value: string) => this.setEyeProtectionStartTime(value),
          onEyeProtectionEndTimeChange: (value: string) => this.setEyeProtectionEndTime(value),
          onUnavailableAction: (message: string) => this.showUnavailableAction(message),
          embedded: true,
          openBottomActionConfigOnAppear: this.readerSettingsOpenBottomActionConfig,
          // 内嵌形态没有独立路由可退：收起底栏展开态即回到 Main（上游 ReadMenuBack）。
          onBack: () => this.closeReaderMenuRoute(),
          onFontSizeChange: (fontSize: number) => this.setReaderFontSize(fontSize),
          onTextItalicChange: (enabled: boolean) => this.setReaderTextItalic(enabled),
          onTextBoldChange: (weight: number) => this.setReaderTextBold(weight),
          onTextShadowChange: (enabled: boolean) => this.setReaderTextShadow(enabled),
          onShadowRadiusChange: (value: number) => this.setReaderShadowRadius(value),
          onShadowDxChange: (value: number) => this.setReaderShadowDx(value),
          onShadowDyChange: (value: number) => this.setReaderShadowDy(value),
          onUnderlineChange: (enabled: boolean) => this.setReaderUnderline(enabled),
          onDottedLineChange: (enabled: boolean) => this.setReaderDottedLine(enabled),
          onTextShadowColorChange: (value: string, night: boolean) => this.setReaderTextShadowColor(value, night),
          onUnderlineColorChange: (value: string, night: boolean) => this.setReaderUnderlineColor(value, night),
          onUnderlineHeightChange: (value: number) => this.setReaderUnderlineHeight(value),
          onUnderlinePaddingChange: (value: number) => this.setReaderUnderlinePadding(value),
          onUnderlineExtendChange: (enabled: boolean) => this.setReaderUnderlineExtend(enabled),
          onUseUnderlineChange: (enabled: boolean) => this.setReaderUseUnderline(enabled),
          onThemeGridColumnsChange: (columns: number) => this.setReaderThemeGridColumns(columns),
          onDottedBaseChange: (value: number) => this.setReaderDottedBase(value),
          onDottedRatioChange: (value: number) => this.setReaderDottedRatio(value),
          onTextFontChange: (fontPath: string) => this.setReaderTextFont(fontPath),
          onTitleFontChange: (fontPath: string) => this.setReaderTitleFont(fontPath),
          onSystemTypefacesChange: (index: number) => this.setReaderSystemTypefaces(index),
          onTextFullJustifyChange: (enabled: boolean) => this.setReaderTextFullJustify(enabled),
          onTextBottomJustifyChange: (enabled: boolean) => this.setReaderTextBottomJustify(enabled),
          onParagraphSpacingChange: (value: number) => this.setReaderParagraphSpacing(value),
          onLineSpacingChange: (value: number) => this.setReaderLineSpacing(value),
          onLetterSpacingChange: (value: number) => this.setReaderLetterSpacing(value),
          onParagraphIndentCountChange: (count: number) => this.setReaderParagraphIndentCount(count),
          onPaperChange: (paperIndex: number) => this.setReaderPaperIndex(paperIndex),
          onAddBackgroundStyle: (): number => this.addReaderBackgroundStyle(),
          onUpdateBackgroundStyle: (index: number, name: string, dayColor: string, nightColor: string): void =>
            this.updateReaderBackgroundStyle(index, name, dayColor, nightColor),
          onRemoveBackgroundStyle: (index: number): void => this.removeReaderBackgroundStyle(index),
          onMoveBackgroundStyle: (from: number, to: number): void => this.moveReaderBackgroundStyle(from, to)
        })
  }

  build() {
    Stack() {
    // P9 书源脚本 ArkWeb 宿主：常驻隐藏 Web，为登录/脚本提供 StageWebRuntime 控制器。
    BookSourceStageRuntimeHost()
    // 全 App 背景图：上游 `ui/theme/AppBackground.kt:17-48` 把背景图铺在内容层之下、按日夜选路径与虚化度。
    // 本地放在根 Stack 的首个子节点，`ImageFit.Cover` 填满。
    // 上游 `AppScaffold.kt:248-268`：开模糊时背景图挂 `hazeSource(hazeState)`（自己不做 blur，由上层
    // haze 效果采样时模糊）；关模糊时才按 `backgroundImageBlurring` 直接 `.blur()`。
    // 本地 `backdropBlur` 采样的就是「组件自身背后」，栏上的模糊会把背景图一起糊掉，
    // 所以这里同样只在关模糊时给背景图加 blur —— 两档语义与上游一致，不是省略。
    if (this.appBackgroundSource().length > 0) {
      Image(`file://${this.appBackgroundSource()}`)
        .width('100%').height('100%')
        .objectFit(ImageFit.Cover)
        .blur(this.themeEnableBlur ? 0 : this.appBackgroundBlur())
        .hitTestBehavior(HitTestMode.None)
    }
    Column() {
      if (!this.onboardingLoaded || !this.privateReady) {
        Column() {
          LoadingProgress().width(28).height(28).color(this.themeColorAccent)
        }.width('100%').height('100%').justifyContent(FlexAlign.Center)
      } else if (!this.onboardingComplete) {
        OnboardingPage({
          localBooksPath: `${this.getAppFilesDirectory()}/books`,
          readerNightMode: this.readerNightMode,
          webDavUrl: this.onboardingWebDavUrl,
          webDavAccount: this.onboardingWebDavAccount,
          webDavPassword: this.onboardingWebDavPassword,
          appAccessPassword: this.onboardingAppPassword,
          busyText: this.onboardingBusyText,
          backupNames: this.onboardingBackupNames,
          restoreErrorMessage: this.onboardingRestoreError,
          onChangeWebDavUrl: (value: string) => { this.onboardingWebDavUrl = value; },
          onChangeWebDavAccount: (value: string) => { this.onboardingWebDavAccount = value; },
          onChangeWebDavPassword: (value: string) => { this.onboardingWebDavPassword = value; },
          onChangeAppAccessPassword: (value: string) => { this.updateOnboardingAppPassword(value); },
          onSaveAndTestWebDav: () => { this.saveAndTestOnboardingWebDav(); },
          onFetchBackups: () => { this.fetchOnboardingBackups(); },
          onRestoreBackup: (name: string) => { this.restoreOnboardingBackup(name); },
          onDismissBackupSelector: () => this.dismissOnboardingBackupSelector(),
          onRestoreLocalFile: () => { this.restoreOnboardingLocal(); },
          onDismissRestoreError: () => this.dismissOnboardingRestoreError(),
          onThemeModeChange: (themeMode: number) => this.selectOnboardingThemeMode(themeMode),
          onPaletteChange: (paletteIndex: number) => this.selectThemePalette(paletteIndex),
          onComplete: (themeMode: number, paletteIndex: number) => this.finishOnboarding(themeMode, paletteIndex)
        })
      } else {
      // 平板界面（批6 :385）：侧栏与内容并排。上游在 rail 档位把底栏整个换成左侧 NavigationRail
      // （`AppAdaptiveNavigation.kt:33-53` 判据），本地用同一个 Row 承载：左侧固定宽侧栏、
      // 右侧 layoutWeight(1) 内容。非 rail 档位 shouldUseRail() 为 false，这里等同原来的单子节点。
      Row() {
        if (this.shouldUseRail()) {
          this.NavigationRail()
        }
      Stack() {
        // 多栏布局（上游 `ui/main/MainAdaptiveLayout.kt` + `ListDetailSceneStrategy.kt`）：
        // 栈尾两项成对且空间够时并排，否则单栏。展开进度 0 时左栏宽度等于内容宽度、
        // 右栏整体右移一格，视觉上仍是单栏，所以不需要额外的 if/else 两份结构。
        if (this.currentPaneLayout() !== null) {
          Stack() {
            // 左栏：宽度随展开进度从「占满内容区」收到「窗格宽度」。
            Stack() {
              this.routeContent({ route: this.paneStack[this.paneStack.length - 2] })
            }
            .width(this.paneAreaWidthVp + (this.listPaneWidthNow() - this.paneAreaWidthVp) * this.paneExpansion)
            .height('100%')
            .clip(true)
            .align(Alignment.TopStart)
            // 右栏：从右侧滑入，展开进度 0 时整体在内容区之外。
            Stack() {
              this.routeContent({ route: this.paneStack[this.paneStack.length - 1] })
            }
            .width(this.detailPaneWidthNow())
            .height('100%')
            .clip(true)
            .position({ x: this.listPaneWidthNow() + MAIN_PANE_GAP, y: 0 })
            .translate({ x: this.detailPaneWidthNow() * (1 - this.paneExpansion) })
          }
          .width('100%')
          .height('100%')
          // Stack 默认按 Alignment.Center 摆子节点，左栏会跟着居中、右侧留出半屏空白。
          // 上游 `ListDetailSceneStrategy.kt:316` 用 `absoluteOffset(listBounds.left, listBounds.top)`
          // 把左栏钉在内容区左上角，这里用 TopStart 表达同一件事。
          .align(Alignment.TopStart)
        } else {
          this.routeContent({ route: this.route })
        }
        // 书签编辑面板挂在外层 Stack，阅读页与「所有书签」页都能唤起
        if (this.bookmarkEditor !== undefined) {
          ReaderBookmarkEditor({
            bookmark: this.bookmarkEditor,
            isNew: this.bookmarkEditorIsNew,
            onSave: (note: string, bookText: string) => this.saveReaderBookmarkNote(note, bookText),
            onDelete: () => this.confirmDeleteReaderBookmark(),
            onClose: () => this.bookmarkEditor = undefined
          })
        }
      }.width('100%').layoutWeight(1)
        // 内容层尺寸：双栏并排的可用区就是这一块（侧栏已在这一层之外）。
        // 上游 `MainAdaptiveLayout.kt:139` 的 `bounds` 同样取内容区矩形而非窗口矩形。
        // `Area.width` / `Area.height` 的单位是 vp（`units.d.ts:2074-2093`），不要再换算。
        .onAreaChange((oldValue: Area, newValue: Area) => {
          const width = Number(newValue.width);
          const height = Number(newValue.height);
          if (width > 0 && Math.abs(width - this.paneAreaWidthVp) > 0.5) {
            this.paneAreaWidthVp = width;
          }
          if (height > 0 && Math.abs(height - this.paneAreaHeightVp) > 0.5) {
            this.paneAreaHeightVp = height;
          }
          // 尺寸到位后要重算展开进度：首次进详情时尺寸可能还没测出来，
          // 那一刻 `currentPaneLayout()` 返回 null、进度被判成 0，之后尺寸灌进来也不会自己重算。
          this.syncPaneExpansion();
        })
      }.width('100%').layoutWeight(1)
      // 侧栏档位下底栏不出现：上游是同一判据二选一（有 rail 就无 bottom bar），不是两层叠着。
      if (!this.shouldUseRail() && this.themeShowBottomView &&
        (this.route === AppRoute.HOME || this.route === AppRoute.BOOKSHELF || this.route === AppRoute.DISCOVER ||
          this.route === AppRoute.SUBSCRIPTIONS || this.route === AppRoute.PROFILE)) {
        // 底栏不套 Stack：上游 `AppNavigationBar.kt:66` 挂的是 `Modifier.regularHazeEffect(hazeState)`
        // （`HazeStyle.kt:96-110`），这一档**不挂** progressive（`verticalGradient` 只在
        // `responsiveHazeEffect` 与 `responsiveHazeEffectFixedStyle` 里），所以底栏照上游只做单一半径模糊，
        // 不跟「启用渐变模糊」开关走 —— 顶栏才跟（见 `components/TopBar.ets`）。
        // 也正因为只有单一半径，模糊直接挂在 Row 上即可，不需要独立模糊层；
        // 独立层写 `height('100%')` 会相对外层 Column 取高，把底栏撑满、内容区挤成 0。
        Row() {
          // 底栏项、顺序与显隐都来自「首页与导航」设置，对齐上游 `MainDestination.ordered` +
          // `showHome`/`showDiscovery`/`showRss`；标签显隐由 labelVisibilityMode 决定。
          ForEach(this.visibleNavigationRoutes(), (navRoute: string) => {
            TabItem({
              icon: this.navigationTabIcon(navRoute),
              iconPath: this.navigationTabIconPath(navRoute),
              label: mainNavigationLabel(navRoute),
              selected: this.selectedTab === this.navigationRouteTabIndex(navRoute),
              showLabel: this.navigationLabelVisible(navRoute)
            }).layoutWeight(1)
              // 按下缩放：底栏项面积小，0.92 的位移约 3px，是「按下去」而不是「抖一下」。
              // 挂在 TabItem 的调用链上而非组件内部：内部已有选中态背景切换，再叠缩放会打架。
              .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.92 })
              .onClick(() => this.selectTab(this.navigationRouteTabIndex(navRoute)))
          }, (navRoute: string) => navRoute)
        }.width(this.themeUseFloatingBottomBar ? 'calc(100% - 32vp)' : '100%')
          // 底部让位：`.expandSafeArea([SYSTEM],[BOTTOM])` 只让底色铺进手势条区域，不给内容加内缩，
          // 所以内容必须自己加 appBottomInset（手势条或三键栏高度）。
          // 上游口径是「底色铺满、内容让开」：`ReadBookMenuBar.kt:500-506` 非悬浮时面板 inset 只留
          // Horizontal（底色一路延伸到导航栏），`:629` 再按 `navBarHeight + 16.dp` 让内容。
          // 悬浮档上游由 `FloatingNavigationContainer.kt:27` 的 `windowInsetsPadding` 让位，本地悬浮档
          // 已有 `margin.bottom: 8`，不再叠一层，避免双重让位。
          .padding({
            top: 7,
            bottom: this.themeUseFloatingBottomBar ? 6 : 6 + this.appBottomInset
          })
          .margin(this.themeUseFloatingBottomBar ? { left: 16, right: 16, bottom: 8 } : 0)
          .borderRadius(this.bottomBarCornerRadius())
          // 圆角 + 模糊同时生效时要裁在底栏范围内，否则模糊采样会溢出到内容区。
          .clip(true)
          .backgroundColor(this.bottomBarBackgroundColor().length > 0 ? this.bottomBarBackgroundColor()
            : (this.themePureBlackActive ? '#121212' : this.themeColorSurfaceElevated))
          // 模糊档口径与上游**不同**，这里保留本地数值，只把差异记下来：
          // 上游 `AppNavigationBar.kt:76-99` 的 `baseColor` = `GlassDefaults.glassColor(noBlurColor,
          // blurAlpha = TransparentAlpha)`，`TransparentAlpha = 0f`（`GlassDefaults.kt:38`），
          // 也就是「开模糊 = 面板 alpha 归零、完全透明」，靠背后的 haze 效果显形；
          // 本地没有 haze 系统，全透明会让底栏彻底看不见，所以 `TopBottomBarSettings.ets:134`
          // 乘的是 `bottomBarBlurAlpha`（默认 40）而不是 0，开模糊时是约 40% 半透明。
          // 这两个旋钮的语义（模糊开关 + 不透明度）与上游一致，只是数值不能照抄。
          .backdropBlur(this.themeEnableBlur ? this.themeBottomBarBlurRadius : 0)
          .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
      }
      }
    }.width('100%').height('100%').backgroundColor(this.appBackgroundSource().length > 0 ? Color.Transparent
      : (this.themePureBlackActive ? '#000000'
      : (this.themeColorsReady ? this.themeColorBackground
      : $r('app.color.start_window_background'))))
      .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
      // 平板界面判据吃窗口尺寸：上游 AppAdaptiveNavigation.kt:33-53 直接用当前窗口宽高判定，
      // 本地每次布局变化把 vp 尺寸推到状态里，旋转/折叠屏改尺寸时侧栏与底栏跟着换。
      .onAreaChange((oldValue: Area, newValue: Area) => {
        this.navigatorWidthVp = Number(newValue.width);
        this.navigatorHeightVp = Number(newValue.height);
      })
    // 护眼覆盖层：上游用 ColorFilter.colorMatrix 给全屏套对角色矩阵，这里用同尺寸纯色层
    // 配 MULTIPLY 混合，混合公式 result = 内容 × 覆盖色，与对角矩阵逐通道相乘等价。
    if (this.eyeProtectionOverlayColor().length > 0) {
      Column()
        .width('100%').height('100%')
        .backgroundColor(this.eyeProtectionOverlayColor())
        .blendMode(BlendMode.MULTIPLY)
        .hitTestBehavior(HitTestMode.None)
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
    }
    // 启动验证门：盖在最上层，验过本地密码才放行（verifyOnAppStart）。
    if (this.showAppStartGate) {
      this.AppStartGatePanel()
    }
    // 听书界面浮层：上游是 Activity 级 morph 浮层（不在导航栈），本地用根 Stack 全屏浮层近似。
    // 听书界面是 Activity 级 morph 浮层（上游 `PlayerMorphHost`）：从朗读胶囊那一点长成满屏，
    // 收起时缩回胶囊。宿主三层（视觉面 / 内容层 / 飞行封面）+ 下拉手势，
    // 几何全部由 `readaloud/PlayerMorphFrames.ets` 按同一进度插值。
    if (this.showReadAloudPlayer) {
      Stack() {
        ReadAloudMorphHost({
          visible: this.readAloudPlayerOpen,
          containerColor: this.themeColorSurfacePrimary,
          coverUri: this.selectedBook.customCoverUri ?? this.selectedBook.coverUri ?? '',
          coverPlaceholderColor: this.themeColorSurfacePrimary,
          // 视觉面的背景层由宿主自己画（与内容层分成两层，各自吃不同的透明度），
          // 所以播放页那边传 showBackground: false 避免画两遍。
          bgIndex: this.playerBgMode,
          bgCoverUri: this.selectedBook.customCoverUri ?? this.selectedBook.coverUri ?? '',
          bgSurfaceColor: this.themeColorSurfacePrimary,
          onCollapsed: () => { this.showReadAloudPlayer = false; }
        }) {
          ReadAloudPlayerPage({
          onSheetOpenChange: (open: boolean) => { this.readAloudPlayerSheetOpen = open; },
          bookName: this.selectedBook.title,
          author: this.selectedBook.author,
          chapterTitle: this.selectedChapter,
          coverUri: this.selectedBook.customCoverUri ?? this.selectedBook.coverUri ?? '',
          isPlaying: this.aloudStateNum === ReadAloudState.PLAYING,
          unitIndex: this.aloudUnitIndex,
          unitTotal: this.aloudUnitTotal,
          currentText: this.aloudCurrentText,
          nextText: this.aloudNextText,
          texts: this.aloudTexts,
          chapters: appContainer().book.cachedChapterTitles(this.selectedBook),
          chapterRows: this.playerChapterRows(),
          currentChapterIndex: this.selectedBook.chapterIndex ?? appContainer().book.cachedChapterTitles(this.selectedBook).indexOf(this.selectedChapter),
          unitStarts: this.aloudUnitStarts,
          chapterLength: this.aloudChapterLength,
          speedValue: this.readAloudSettings.ttsSpeechRate,
          timerMode: this.readAloudSettings.timerMode,
          timerMinutes: this.readAloudSettings.ttsTimer,
          timerChapters: this.readAloudSettings.timerChapters,
          finishChapterAfterTimer: this.readAloudSettings.finishCurrentChapterAfterTimer,
          voiceName: this.aloudVoiceName,
          voiceGroups: this.playerVoiceGroups(),
          bgIndex: this.playerBgMode,
          // 背景改由形变宿主的视觉面渲染（它要吃「胶囊的脸 → 播放页底色」的交接透明度），
          // 播放页自己不再画一遍，否则两层背景叠加。
          showBackground: false,
          onBgModeChange: (mode: number) => this.onPlayerBgModeChange(mode),
          onBack: () => this.closeReadAloudPlayer(),
          onPrevious: () => this.onAloudPrevious(),
          onPreviousChapter: () => this.turnReadAloudChapter(-1),
          onTogglePause: () => this.onAloudPauseToggle(),
          onNextChapter: () => this.turnReadAloudChapter(1),
          onNext: () => this.onAloudNext(),
          onSeek: (index: number) => this.onPlayerSeek(index),
          onSeekPosition: (position: number) => this.onPlayerSeekPosition(position),
          onSelectChapter: (index: number) => this.onPlayerSelectChapter(index),
          onSwitchToClassic: () => this.onPlayerSwitchToClassic(),
          onSelectVoice: (person: number, voiceId: string) => this.onPlayerSelectVoice(person, voiceId),
          onRateChange: (rate: number) => this.onAloudRateChange(rate),
          onTimerChange: (mode: string, minutes: number, chapters: number, finishAfterChapter: boolean) =>
            this.onAloudTimerChange(mode, minutes, chapters, finishAfterChapter),
          onOpenConfig: () => this.openPlayerConfig()
        })
        }
        if (this.showAloudConfig) {
          ReadAloudConfigPanel({
            settings: this.readAloudSettings,
            onBack: () => { this.showAloudConfig = false; },
            onSettingsChange: (settings: ReadAloudSettingsSnapshot) => this.onAloudSettingsChange(settings),
            onResetCapsulePosition: () => this.onCapsuleResetPosition(),
            onOpenEngine: () => { this.showAloudConfig = false; this.showReadAloudPlayer = false; this.openAloudEnginePage(); },
            onOpenTtsCache: () => {
              this.showAloudConfig = false;
              this.showReadAloudPlayer = false;
              this.profileSettingsReturn = ProfileRoute.APP_ALOUD_SETTINGS;
              this.profileSubpage = ProfileRoute.TTS_CACHE;
              this.route = AppRoute.PROFILE_SUBPAGE;
            },
            onOpenVoiceCasting: () => {
              this.showAloudConfig = false;
              this.showReadAloudPlayer = false;
              this.openBookVoiceCastingPage();
            },
            onOpenVoicePool: () => {
              this.showAloudConfig = false;
              this.showReadAloudPlayer = false;
              this.openVoicePoolPage();
            },
            onOpenBgmPool: () => {
              this.showAloudConfig = false;
              this.showReadAloudPlayer = false;
              this.openBgmPoolPage();
            }
          })
        }
      }.width('100%').height('100%')
    }
    // 有声书播放页：上游同样是「同窗口播放浮层」（`MainNavGraph.kt:1176` 的注释原文
    // 「新入口在 MainActivity 直接打开同窗口播放浮层」），所以照听书页挂根级全屏浮层，
    // 不占 routeContent 的分支。背景由页面自己画（没有形变宿主接管视觉面）。
    if (this.showAudioPlayPage) {
      AudioPlayPage({
        bookUrl: this.audioPlayBookUrl,
        inBookshelf: this.audioPlayInBookshelf,
        showBackground: true,
        onDismiss: () => this.closeAudioPlayPage(),
        onChangeSource: (_bookName: string, _author: string) => {
          // 上游 `OpenChangeSource` 只置 `showAudioChangeSource = true` 打开换源面板，
          // 面板的 onReplace 再调 `audioPlayViewModel.changeTo(...)`。本地换源面板
          // （`ChangeSourceSheet`）按 book 实例搜索候选，所以要先拿到当前播放的书。
          const current = AudioPlay.book();
          if (current !== undefined) {
            this.changeSourceBook = current;
          }
        },
        onLogin: (sourceUrl: string) => this.openSourceLogin(sourceUrl),
        onEditSource: (sourceUrl: string) => this.openBookSourceEdit(sourceUrl),
        onOpenBookReader: (bookUrl: string) => {
          // 上游 `OpenBookReader` → `startActivity(createReadBookIntent(...))` + `onDismiss()`：
          // 换源后这本书已经不是音频书，关掉播放页再按阅读链打开。
          this.closeAudioPlayPage();
          this.openBookByUrl(bookUrl);
        }
      })
    }
    // P8 换源面板：条件覆盖层，非空即显示；搜索/校验在面板内完成，落库由此处回调执行。
    // 必须挂在根级：早前误挂在听书浮层 Stack 内，只有听书界面打开时才会渲染，换源点了没反应。
    if (this.changeSourceBook !== null) {
      ChangeSourceSheet({
        book: this.changeSourceBook,
        onClose: () => { this.changeSourceBook = null; },
        onOpenSourceManage: () => { this.openProfileDetail(ProfileRoute.BOOK_SOURCE_MANAGE); },
        onConfirm: (candidate: ChangeSourceCandidate, options: ChangeSourceMigrationOptions) =>
          this.applyChangeSource(candidate, options)
      })
    }
    // 批10（:564）：批量换源向导，与单本换源各占一层覆盖层，互不干扰。
    if (this.batchChangeSourceBooks !== null) {
      BatchChangeSourceSheet({
        books: this.batchChangeSourceBooks,
        onClose: () => { this.batchChangeSourceBooks = null; },
        // 第十表 G-12：上游确认批量换源后紧接 `clearSelection()`
        // （`BookshelfManageScreen.kt:806-816`）。管理页选择态在页面自己手里，
        // 这里把确认信号加一，管理页监听到就清空选择。
        onConfirm: (sourceUrls: string[], options: ChangeSourceMigrationOptions,
          preview: BatchChangeSourcePreviewItem[]): Promise<BatchChangeSourceResult> => {
          this.batchSourceConfirmSignal = this.batchSourceConfirmSignal + 1;
          return this.runBatchChangeSource(this.batchChangeSourceBooks ?? [], sourceUrls, options, preview);
        },
        // G-7：预览卡片上的四个动作。上游 `BatchChangePreviewSheet` 把这些全部交回页面层
        // （`BookshelfManageScreen.kt:819-833`），面板只负责把选中的候选递出去。
        onOpenPreviewBook: (book: SearchBookItem, inBookshelf: boolean) =>
          this.openPreviewBookInfo(book, inBookshelf),
        // 上游 `onManualSearch = { book -> manualSearchPreviewBook = book }`：重开单本换源面板。
        onManualSearch: (book: Book) => { this.changeSourceBook = book; },
        onAddPreviewToShelf: (item: BatchChangeSourcePreviewItem): Promise<boolean> =>
          this.addBatchPreviewToShelf(item),
        onMigratePreview: (item: BatchChangeSourcePreviewItem,
          options: ChangeSourceMigrationOptions): Promise<boolean> =>
          this.migrateBatchPreviewItem(item, options)
      })
    }
    // P9 书源登录：对齐上游 MainNavGraph.kt:390-408 的模态覆盖层（modalOverlay），
    // 本体是 SourceLoginSheetHost 的三态底部弹层，不是整页。本地由 SourceLoginSheet 承载。
    // 常驻挂载（不再按 loginSourceUrl 非空条件挂载）：bindSheet 的宿主一旦随条件重建，
    // 绑定值在重建时已为 true 就不会弹出。显隐只由 loginSheetVisible 驱动，
    // 换源时 SourceLoginSheet 内部的 @Watch(sourceUrl) 会重跑 prepare。
    SourceLoginSheet({
      visible: $loginSheetVisible,
      sourceUrl: this.loginSourceUrl,
      onClose: () => { this.loginSourceUrl = ''; },
      onOpenWeb: (url: string) => this.openSourceWeb(url),
      onUnavailableAction: (message: string) => this.showUnavailableAction(message)
    })
    // P9 通用 WebView 页（验证码/源站浏览）：盖在登录页之上。
    if (this.sourceWebUrl.length > 0 || this.sourceWebHtml.length > 0) {
      SourceWebPage({
        url: this.sourceWebUrl,
        html: this.sourceWebHtml,
        onBack: () => { this.sourceWebUrl = ''; this.sourceWebHtml = ''; },
        onHtmlLoaded: (_html: string) => { /* HTML 回传预留给规则/调试入口 */ }
      })
    }
    // P10 书源调试页：条件覆盖层，非空即显示。
    if (this.debugSourceUrl.length > 0) {
      BookSourceDebugPage({
        sourceUrl: this.debugSourceUrl,
        onBack: () => { this.debugSourceUrl = ''; },
        onUnavailableAction: (message: string) => this.showUnavailableAction(message)
      })
    }
    // 书源脚本的两个交互对话框（上游 `OpenUrlConfirmActivity` / `VerificationCodeActivity`）：
    // 盖在最上层，等用户操作后把结果回填给 `SourceInteractionHost` 挂起的 Promise。
    if (this.pendingSourceOpenUrl !== null) {
      Stack() {
        Column() {
          SourceOpenUrlConfirmDialog({
            sourceName: this.pendingSourceOpenUrl.sourceName,
            url: this.pendingSourceOpenUrl.url,
            onCancel: () => { this.cancelSourceOpenUrl(); },
            onConfirm: () => { this.confirmSourceOpenUrl(); },
            onDisableSource: () => {
              const sourceUrl = this.pendingSourceOpenUrl?.sourceUrl ?? '';
              this.cancelSourceOpenUrl();
              this.disableSourceByUrl(sourceUrl);
            },
            onDeleteSource: () => {
              const sourceUrl = this.pendingSourceOpenUrl?.sourceUrl ?? '';
              this.cancelSourceOpenUrl();
              this.deleteSourceByUrl(sourceUrl);
            }
          })
        }
        .width('100%').height('100%')
        .justifyContent(FlexAlign.Center)
      }
      .width('100%').height('100%')
      .backgroundColor('#66000000')
    }
    if (this.pendingSourceVerification !== null) {
      Stack() {
        Column() {
          SourceVerificationCodeDialog({
            sourceName: this.pendingSourceVerification.sourceName,
            imageUrl: this.pendingSourceVerification.imageUrl,
            sourceUrl: this.pendingSourceVerification.sourceUrl,
            onCancel: () => { this.cancelSourceVerification(); },
            onConfirm: (code: string) => { this.confirmSourceVerification(code); },
            onDisableSource: () => {
              const sourceUrl = this.pendingSourceVerification?.sourceUrl ?? '';
              this.cancelSourceVerification();
              this.disableSourceByUrl(sourceUrl);
            },
            onDeleteSource: () => {
              const sourceUrl = this.pendingSourceVerification?.sourceUrl ?? '';
              this.cancelSourceVerification();
              this.deleteSourceByUrl(sourceUrl);
            }
          })
        }
        .width('100%').height('100%')
        .justifyContent(FlexAlign.Center)
      }
      .width('100%').height('100%')
      .backgroundColor('#66000000')
    }
    }.width('100%').height('100%')
  }
}

@Component
struct TabItem {
  @Prop icon: AppGlyphName = 'home';
  /**
   * 自定义图标路径，空串表示用内置矢量图标。
   *
   * 对齐上游 `AppShellSettings.kt:20-29` 的十个 `navIconXxx` 槽位：有自定义图时画图，
   * 没有时回落 `icon`。上游 `AppNavigationBar.kt` 同一位置也是这两种来源二选一。
   */
  @Prop iconPath: string = '';
  @Prop label: string = '';
  @Prop selected: boolean = false;
  /** 是否显示文字标签；由 labelVisibilityMode 决定，对齐上游 `labelVisibilityMode`。 */
  @Prop showLabel: boolean = true;
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  /**
   * 选中指示器底色。
   *
   * 上游 `AppNavigationBar.kt:148-156` 用 `secondaryContainer`。本地 `ThemePaletteColors`
   * 只有 `secondary`（预览卡下半圆用），没有 `secondaryContainer` 这一档，
   * 所以按任务书口径降级成 `themeColorSurfaceElevated`（= surfaceContainerHigh）——
   * 比底栏底色高一档，选中态仍然看得出来，只是不像上游那样带主色调。
   */
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  build() {
    Column() {
      Stack({ alignContent: Alignment.Center }) {
        // 图标 24vp：上游 `AppIcon.kt:82-86` 走 Material 默认 24dp。
        if (this.iconPath.length > 0) {
          Image(`file://${this.iconPath}`)
            .width(24)
            .height(24)
            .objectFit(ImageFit.Contain)
            .opacity(this.selected ? 1 : 0.74)
        } else {
          AppGlyph({
            name: this.icon,
            tint: this.selected ? this.themeColorTextPrimary : this.themeColorTextSecondary,
            glyphSize: 24
          })
        }
      }
        // 指示器 64×32、圆角 16：上游 `AppNavigationBar.kt:148-156`。
      .width(64).height(32)
      .backgroundColor(this.selected ? this.themeColorSurfaceElevated : Color.Transparent)
      .borderRadius(16)
      // 标签 12vp、选中加粗：上游 `AppNavigationBar.kt:217-225` 是 12sp + 选中 Bold。
      if (this.selected && this.showLabel) {
        Text(this.label).fontSize(BODY_SMALL).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary).margin({ top: 2 })
      }
    }.width('100%').alignItems(HorizontalAlign.Center).padding({ top: 1, bottom: 1 })
  }
}














