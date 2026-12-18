import { DURATION_FADE } from '../components/UiTokens';
import { fileIo, fileUri } from '@kit.CoreFileKit';
import { Book, BookMediaType, bookCoverColor, displayCoverOf, displayIntroOf, bookHasType,
  BOOK_TYPE_AUDIO, BOOK_TYPE_IMAGE, BOOK_TYPE_TEXT, BOOK_TYPE_WEB_FILE } from '../model/Book';
import { BookGroup } from '../model/BookGroup';
import { BookGroupDraft } from '../model/BookGroup';
// H-5（BOOKSHELF.md L340）：分组多选面板，对齐上游 `ui/book/info/BookInfoSheets.kt:108-178 GroupSelectSheet`。
import { GroupSelectSheet } from '../components/booksource/GroupSelectSheet';
import { BookRepository } from '../data/repository/BookRepository';
import { BookSourceRepository } from '../data/repository/BookSourceRepository';
import { CacheManager } from '../data/repository/CacheManager';
import { BookSource } from '../model/BookSource';
import { AppGlyph, AppGlyphName } from '../components/AppGlyph';
import { BookCover } from '../components/BookCover';
import { BookInfoBackdropStyle, resolveBookInfoBackdropStyleFor } from '../data/model/BookInfoBackdropStyle';
import { cardRadiusOf } from '../data/model/ThemeCardStyle';
import { realAuthorOf } from '../data/repository/BookExportSettings';
import { ImageSeedColorExtractor } from '../data/model/ImageSeedColorExtractor';
import { lerpHexColor, withAlphaHex } from '../data/model/ColorLerp';
import { ProgressiveBackdrop } from '../components/ProgressiveBackdrop';
import { CoverAlbumRepository } from '../data/repository/CoverAlbumRepository';
import { CoverSettings, DEFAULT_COVER_SETTINGS } from '../data/repository/CoverSettingsRepository';
import { BookReadRecordDay, BookReadRecordPanel, BookReadRecordSession } from '../model/ReadRecord';
import { RelatedBooksBanner } from '../components/RelatedBooksBanner';
import { RelatedBooksModule, RelatedBooksService } from '../bookSource/RelatedBooksService';
import { SearchBookItem } from '../bookSource/SourceModels';
// H2-1：换封面面板走公共组件，与编辑页共用同一份实现
// （上游 `BookInfoScreen.kt:524` 与 `BookInfoEditScreen.kt:150` 调的是同一个 `ChangeCoverSheet`）。
import { ChangeCoverSheet } from '../components/booksource/ChangeCoverSheet';
// H2-1：换封面面板的状态与搜索在容器里（对齐上游 `ChangeCoverViewModel.kt` 186 行），
// 页面只负责「把容器状态传给组件」+「处理容器发来的 Selected/Dismissed/Failed」。
import { ChangeCoverViewModel } from '../viewmodel/ChangeCoverViewModel';
import {
  ChangeCoverEffect, ChangeCoverEffectKind, ChangeCoverIntent, ChangeCoverUiState,
  emptyChangeCoverUiState
} from '../domain/contract/ChangeCoverContract';
// H2-6/H2-7/H2-8：网页书的下载文件清单与后缀三判据（对齐上游 `BookInfoWebFile`）。
import { BookInfoWebFile, WebFileCoordinator } from '../bookSource/WebFileCoordinator';
// H2-8：压缩包条目列举与按条目导入。
import { ArchiveImporter } from '../data/repository/ArchiveImporter';
// H3-2：「打开方式」把下载下来的文件交给外部应用。
import { WantLauncher } from '../lib/WantLauncher';
import { BookSourceCallback, BookSourceButtonOutcome, CALLBACK_EVENT_CLICK_CUSTOM_BUTTON,
  CALLBACK_EVENT_CLICK_AUTHOR, CALLBACK_EVENT_LONG_CLICK_AUTHOR,
  CALLBACK_EVENT_CLICK_BOOK_NAME, CALLBACK_EVENT_LONG_CLICK_BOOK_NAME,
  CALLBACK_EVENT_CLICK_SHARE_BOOK, CALLBACK_EVENT_CLICK_CLEAR_CACHE,
  CALLBACK_EVENT_CLICK_COPY_BOOK_URL, CALLBACK_EVENT_CLICK_COPY_TOC_URL } from '../bookSource/BookSourceCallback';
import { sharePlainText } from '../lib/SystemShare';
import { BUILTIN_DEFAULT_COVER } from '../data/repository/CoverAlbumRepository';
import { HighlightTagRule } from '../model/HighlightTagRule';
import { HighlightedTag, matchHighlightTags } from '../data/model/HighlightTagMatcher';
import { pasteboard } from '@kit.BasicServicesKit';
// KI-REL8：详情页私密锁。复用书架那套 PrivateAccessRepository 判定与密码/生物解锁，
// 对齐上游 BookInfoViewModel/BookInfoScreen 的 privateLocked 整页脱敏。
import { AppAlertDialog } from '../components/AppAlertDialog';
import { DialogTextInput } from '../components/DialogInputs';
import { LocalBookRestorePlanner } from '../data/model/LocalBookRestorePlanner';
import {
  PRIVATE_UNLOCK_EVERY_TIME, PrivateBiometricStatus,
  isPrivateBook, requiresPrivateUnlock
} from '../data/repository/PrivateAccessRepository';
// H3-4：保存封面到相册（image 转码 + photoAccessHelper 写入）。
import image from '@ohos.multimedia.image';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
// H3-4：网络封面要先下到 cacheDir 才能交给 image.createImageSource。
import { HttpClient } from '../net/HttpClient';
import { common, Want } from '@kit.AbilityKit';
import {
  TopBarButton, TopBarBackButton, topBarButtonSize, topBarActionSpacing,
  TOP_BAR_SIDE_PADDING, TOP_BAR_ACTIONS_END
} from '../components/TopBar';
import { UiMenuItem, UiMenuPanel } from '../components/UiMenu';
import { AppLog, AppLogEntry } from '../lib/AppLog';
import {
  BookKnowledgeRepository, BookCharacterEvent, BookCharacterProfile, BookKnowledgeEntry,
  BK_ROLE_MALE_LEAD, BK_ROLE_FEMALE_LEAD, BK_ROLE_MALE_SUPPORTING, BK_ROLE_FEMALE_SUPPORTING
} from '../data/repository/BookKnowledgeRepository';
import { WebDavSync } from '../lib/WebDavSync';
import { RichIntro } from '../components/RichIntro';
import { BODY_LARGE, BODY_MEDIUM, BODY_SMALL, BODY_SMALL_LINE_HEIGHT, HEADLINE_LARGE, HEADLINE_MEDIUM, HEADLINE_SMALL, LABEL_LARGE, LABEL_LARGE_EMPHASIZED, LABEL_MEDIUM, LABEL_SMALL, TITLE_LARGE, TITLE_MEDIUM, TITLE_SMALL, TITLE_SMALL_LINE_HEIGHT } from '../components/typography/TypographyTokens';
import { appContainer } from '../di/AppContainer';
import { Strings } from '../lib/Strings';
import { EffectScope } from '../lib/Effect';
import { UiStateStore, UiStateValue } from '../lib/UiStateStore';

/** 溢出菜单面板宽度。上游宽度由内容驱动，本地给固定宽并让长文案省略。 */
const OVERFLOW_MENU_WIDTH: number = 220;
/** 底栏 FAB 高度，对齐上游 ExtendedFloatingActionButton 的 56dp。 */
const READ_FAB_HEIGHT: number = 56;
/** 内容底部留白：给浮在内容上的 FAB 让位，对齐上游 `+ 88.dp`。 */
const CONTENT_BOTTOM_INSET: number = 88;

/**
 * 界面态命名空间（批11e）。上游本页有三处 `rememberSaveable`：
 * `BookInfoScreen.kt:1293` 书名是否展开、`:1400-1402` 入架引导的三个标志位。
 * 三处都要在进程回收后返回时活下来——否则「刚放入书架、还没看到引导」这件事就丢了，
 * 回来只会看到一本已在架的书、没有任何提示。
 */
const BOOK_INFO_UI_NAMESPACE: string = 'bookInfo';

@Component
export struct BookInfoPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorPrimaryContainer') themeColorPrimaryContainer: string = '#CDEDA3';
  @StorageProp('themeColorOnPrimaryContainer') themeColorOnPrimaryContainer: string = '#354E16';
  /** 上游 `BookInfoScreen.kt:1337/1567` 的来源行与章节总数用 `colorScheme.primary`。 */
  @StorageProp('themeColorPrimary') themeColorPrimary: string = '#3F5BD9';
  /** 上游 `BookInfoScreen.kt:1558` 最新一章用 `colorScheme.onSurfaceVariant`。 */
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#2E3038';
  /** I-3 人物卡底色（上游 `surfaceContainerLow`）与头像圈底色（`surfaceContainerHighest`）。 */
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F7F8FA';
  @StorageProp('themeColorSurfaceContainerHighest') themeColorSurfaceContainerHighest: string = '#E3E5EA';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  /** 分组容器色（上游 secondaryContainer）。详情页背景取色叠层的插值基色，见 `seedOverlayBaseColor()`。 */
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#DCE7C8';
  /** 上游 MediumTonalButton 的内容色（`secondaryContainer` 底 + `onSecondaryContainer` 字）。 */
  @StorageProp('themeColorOnSecondaryContainer') themeColorOnSecondaryContainer: string = '#101C4E';
  /** 详情页摘要「|」与已读状态文字。上游 `BookInfoScreen.kt:1574/1583/1588` 用 `colorScheme.secondary`。 */
  @StorageProp('themeColorSecondary') themeColorSecondary: string = '#586249';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  /**
   * 形状两键：详情页里的卡片（同名冲突面板的候选卡、缺正文提示条、阅读记录累计卡）
   * 在上游都是不传 `cornerRadius` 的 `GlassCard`，跟随「覆盖卡片圆角」开关
   * （`GlassCard.kt:78-82`）。按钮、标签、FAB 不算卡片，仍用各自字面值。
   */
  @StorageProp('themeCardOverride') themeCardOverride: boolean = false;
  @StorageProp('themeCardRadius') themeCardRadius: number = 16;
  /**
   * 状态栏高度（vp）。打开全屏布局后本页内容画到状态栏底下，
   * 自绘顶栏与头部占位都要让出这一段，否则返回键与状态栏文字重叠。
   */
  @StorageProp('appTopInset') appTopInset: number = 0;
  /** 顶栏按钮版式（tonal / plain / outlined / glass / liquid），顶栏三颗按钮的底色由它决定。 */
  @StorageProp('themeTopBarButtonStyle') themeTopBarButtonStyle: string = 'tonal';
  /**
   * 顶栏模糊半径与模糊开关。上游详情页顶栏挂的是 `HazeStyle.kt:65-90
   * Modifier.responsiveHazeEffectFixedStyle`（`BookInfoScreen.kt:760` 与 `:785` 两处），
   * 它先判 `enableBlur`，再**无条件**挂 `HazeProgressive.verticalGradient(1f, 0f)` ——
   * 详情页这条栏不读 `enableProgressiveBlur`，强度渐变是写死的。
   */
  @StorageProp('themeTopBarBlurRadius') themeTopBarBlurRadius: number = 0;
  @StorageProp('themeEnableBlur') themeEnableBlur: boolean = false;
  // KI-REL8：私密锁。这几个 @StorageProp 与 BookshelfPage 同源，必须真正订阅——
  // requiresPrivateUnlock 读的是普通快照，不在 build 期间读这些值，输对密码后本页不重绘。
  @StorageProp('privateEnabled') privateEnabled: boolean = false;
  @StorageProp('privateHasPassword') privateHasPassword: boolean = false;
  @StorageProp('privateUnlocked') privateUnlocked: boolean = false;
  @StorageProp('privateVerifyOnOpenBook') privateVerifyOnOpenBook: boolean = true;
  @StorageProp('privateGrantedBookKeys') privateGrantedBookKeys: string[] = [];
  @StorageProp('privateGrantedGroupIds') privateGrantedGroupIds: number[] = [];
  /** 密码对话框输入与错误；pending* 记录这一次是为哪本书解锁。 */
  @State privatePasswordInput: string = '';
  @State privatePasswordError: string = '';
  private pendingUnlockGroupId: number = 0;
  private pendingUnlockBookKey: string = '';
  private privatePasswordDialogId: number = -1;
  private privatePasswordDialogBuilder: (() => void) | undefined = undefined;
  /** 上游 BookInfoViewModel.kt:385-388 用 uiState.first{privateLocked} 保证每本书进页只自动弹一次验证。 */
  private autoUnlockBookKey: string = '';
  // 批8（:369）：加入书架成功后 Index 会整体替换 selectedBook，@Watch 在这里接手
  // 上游 `BookInfoScreen.kt:1398-1414 LaunchedEffect(inBookshelf)` 的两段引导提示。
  @Prop @Watch('onBookPropChanged') book: Book = {
    id: '', title: '', author: '', category: '', lastChapter: '', progress: 0, isLocal: true
  };
  @Prop groups: BookGroup[] = [];
  /** 界面颜色是否跟随封面取色，对齐上游 `ThemeSettings.bookInfoFollowCoverColor`。 */
  @Prop followCoverColor: boolean = true;
  /** 网络封面背景模式，对齐上游 `bookInfoNetworkCoverBackground`。 */
  @Prop networkCoverBackground: string = 'on';
  /** 默认封面背景模式，对齐上游 `bookInfoDefaultCoverBackground`。 */
  @Prop defaultCoverBackground: string = 'on';
  /** 封面文字设置，从 Index 下发；详情页封面受 A8「限制封面比例」约束。 */
  @Prop coverSettings: CoverSettings = DEFAULT_COVER_SETTINGS;
  /**
   * 当前是否夜间。默认封面按 `isNight` 分白天/夜间两套相册取图
   * （上游 `BookCover.kt:58-63 isNightTheme` + `:80-88 getRandomDefaultPath`），
   * 详情页背景层与取色也要用同一套，否则夜间档会拿到白天那张图。
   */
  @Prop isNight: boolean = false;
  /** 全书架书目，删除面板用它找同名副本（批 7 的 `:338`）。 */
  @Prop books: Book[] = [];
  /** 高亮标签规则，从 Index 启动时 load 一次下发；详情页自己 await 会让首帧空。 */
  @Prop highlightTagRules: HighlightTagRule[] = [];
  /**
   * 批7（:1156）：简介富文本要的 baseUrl —— 在线书是书源地址，本地书是正文文件所在目录。
   * 为空时内联 HTML 里的相对链接按 about:blank 解析，不影响显示。
   */
  @Prop bookBaseUrl: string = '';
  /** 批7（:1164）：简介里 onclick 脚本要执行书源 JS，需要书源 URL；本地书为空。 */
  @Prop bookSourceUrl: string = '';
  /**
   * 批10（:553）：这本书所属书源的显示名，由 Index 从 Book.origin 反查 BookSourceRepository 注入。
   *
   * 页面自己不去查仓库（每次渲染都会走一次异步）。为空表示本地书、或源已删、或老数据没记源名，
   * 此时来源标签退回路径/「未知来源」，不硬造名字。
   */
  @Prop bookSourceName: string = '';
  /** 移出书架前是否二次确认（批 7 的 `:291`）。 */
  @Prop deleteAlertEnabled: boolean = true;
  /**
   * 无关联规则时按作者搜索。对齐上游 `BookInfoViewModel.kt:2016-2018` 的兜底条件：
   * `modules.isEmpty() && bookInfoAuthorSearchFallback && ruleBookInfo.relatedBooks.isNullOrBlank()`。
   * 开关本体在外观页（`ThemeSettingsPage` 的「无关联规则时按作者搜索」），这里只读。
   */
  @Prop relatedBooksAuthorFallback: boolean = false;
  /** 点关联书籍里的一本：交给 Index 的 `openOnlineBookInfo`，复用未上架书目全链路。 */
  onOpenRelatedBook: (item: SearchBookItem) => void = (_item: SearchBookItem) => {};
  /**
   * 点关联书籍的「更多」。对齐上游 `BookInfoViewModel.kt:1846-1859 onRelatedBooksMore`：
   * `resolvedUrl` 空直接返回（作者兜底那条没有更多页），否则发
   * `BookInfoEffect.NavigateToExploreShow(title, sourceUrl, exploreUrl)` 进发现结果页。
   */
  onOpenRelatedBooksMore: (title: string, sourceUrl: string, exploreUrl: string) => void =
    (_title: string, _sourceUrl: string, _exploreUrl: string) => {};
  onBack: () => void = () => {};
  /** 打开书籍信息编辑页（批 5 的独立整页，不是浮窗）。 */
  onOpenEditPage: () => void = () => {};
  onRead: () => void = () => {};
  onOpenCatalog: () => void = () => {};
  /** 打开换源面板（P8）；在线书与本地书都可换源。 */
  onOpenChangeSource: () => void = () => {};
  onOpenReadRecords: () => void = () => {};
  /** 本书阅读记录面板的数据由 Index 组装，详情页不直接 import 仓储。 */
  onLoadBookReadRecord: (book: Book) => Promise<BookReadRecordPanel> =
    async (_book: Book): Promise<BookReadRecordPanel> => {
      const empty: BookReadRecordPanel = { totalLabel: '0秒', days: [] };
      return empty;
    };
  /** 切禁用标记；Index 写库后刷新 books 与 selectedBook，@Prop book 随之更新。 */
  onToggleDisableReadRecord: (book: Book, disabled: boolean) => void = (_book: Book, _disabled: boolean) => {};
  /** deleteSource 为真时才清应用内导入副本；用户原始文件从不删。 */
  onRemoveFromShelf: (deleteSource: boolean) => void = (_deleteSource: boolean) => {};
  /** 置顶（:284）；Index 写 order 与 durChapterTime。 */
  onTopBook: () => void = () => {};
  /** 刷新书籍信息（:280）；返回是否真的换过目录，提示文案在 Index 侧给出。 */
  onRefreshBookInfo: (book: Book) => Promise<boolean> =
    async (_book: Book): Promise<boolean> => false;
  /** 翻转「删除前先确认」（:291）。 */
  onToggleDeleteAlert: () => void = () => {};
  /** 头部书名/作者点击后带关键词进搜索页（:296 `:297`）。 */
  onSearchKeyword: (keyword: string) => void = (_keyword: string) => {};
  /** 单本私密标记（:294）；Index 落库后刷新 books 与 selectedBook。 */
  onSetPrivate: (book: Book, isPrivate: boolean) => void = (_book: Book, _isPrivate: boolean) => {};
  onChooseCover: () => void = () => {};
  /** H2-1：换封面面板选中某个候选后回写封面地址（http 直链或 `use_default_cover` 哨兵）。 */
  onSelectCoverUrl: (coverUrl: string) => void = (_coverUrl: string) => {};
  /** H2-7：把下载到本地的网页书文件导入书架（`openAfterImport` 为真时顺带进阅读页）。 */
  onImportWebFile: (uri: string, openAfterImport: boolean) => Promise<void> =
    async (_uri: string, _openAfterImport: boolean) => {};
  /** H2-8：按条目从压缩包导入（上游 `importArchiveBook`）。 */
  onImportWebArchiveEntries: (archiveUri: string, entryNames: string[], openAfterImport: boolean) => Promise<void> =
    async (_archiveUri: string, _entryNames: string[], _openAfterImport: boolean) => {};
  onRestoreCover: () => void = () => {};
  onSaveMetadata: (title: string, author: string, category: string, description: string,
    remark: string, customTag: string, groupNames: string[], bookType: BookMediaType, fixedType: boolean) => Promise<boolean> = async (_title: string, _author: string,
    _category: string, _description: string, _remark: string, _customTag: string, _groupNames: string[],
    _bookType: BookMediaType, _fixedType: boolean): Promise<boolean> => false;
  onUnavailableAction: (message: string) => void = (_message: string) => {};
  /** 知识区四个入口与两个「查看全部」，对齐上游 `BookInfoScreen.kt:1469-1482`。 */
  onOpenCharacterList: () => void = () => {};
  onOpenCharacterNetwork: () => void = () => {};
  onOpenKnowledgeList: () => void = () => {};
  onOpenEventList: () => void = () => {};
  /** 打开某个人物的详情页（点人物卡）。 */
  onOpenCharacterDetail: (characterId: string) => void = (_characterId: string) => {};
  /** 批10（:565）：导出本书为 EPUB；落盘与保存对话框在 Index 侧（那边有 EpubExporter）。 */
  /** 打开书源登录页（:283）：页面不做路由，只把书源 URL 交给 Index。 */
  onOpenSourceLogin: (sourceUrl: string) => void = (_sourceUrl: string) => {};
  /** 打开书源编辑页去改源变量（:285）：变量面板在书源编辑页里，详情页跳过去。 */
  onOpenSourceEdit: (sourceUrl: string) => void = (_sourceUrl: string) => {};
  /** 切换「允许更新」（:289）：Index 写库后刷新 books，@Prop book 随之更新。 */
  onToggleCanUpdate: (canUpdate: boolean) => void = (_canUpdate: boolean) => {};
  /**
   * 书籍变量落库后把新 `variable` 交回 Index，由它同步 `books` 与 `selectedBook`。
   *
   * 上游 `BookInfoViewModel.kt:751-760 setVariable` 写完 `putCustomVariable` 后会
   * `saveBook(it)` 并 `currentBook = it`（`:771-777` 的 topBook 同理），页面因此立刻能读到新值。
   * 本地页面拿不到 `selectedBook`，只写库不刷新内存的话，同一次会话里重开面板仍是旧值——
   * 用户会以为没保存（冷启动才看得到，见 r365 上机验收）。
   */
  onBookVariableSaved: (variable: string) => void = (_variable: string) => {};
  /**
   * 批9（:1004）：切换「拆分超长章节」。翻开关本身在这里不写库，
   * 落盘与重算目录都在 Index 侧（只有那边拿得到 refreshBookInfo 那条现成路径）。
   */
  onToggleSplitLongChapter: () => void = () => {};
  /**
   * 批8（:369）：书架里与本书同名且作者兼容的书，由 Index 的 `shelfConflictsWith` 算好传入
   * （对齐上游 `FindBookshelfConflictUseCase.kt:18-48`：空白归一 + 作者兼容 + 已下架不算冲突）。
   * 为空时回退到本页 `sameNameCopies()` 的按书名比对，保证老调用点行为不变。
   */
  @Prop shelfConflictCandidates: Book[] = [];
  /** 批8（:369）：点「放入书架」。清 notShelf 位、按 min-1 排序落库都在 Index 侧。 */
  onAddToShelf: () => void = () => {};
  /** 批8（:369）：冲突面板两个方向，mode = 'coexist' | 'migrate'（对齐上游同名 use case）。 */
  onResolveShelfConflict: (existingId: string, mode: string) => void =
    (_existingId: string, _mode: string) => {};
  /**
   * 批8（:1154）：长按书架卡直接进分组选择（上游 `ShelfDeleteSheet.kt` 文件头注释：
   * 「长按书架卡片直接进入分组选择，保持在详情页常态长按」）。
   * 分组落库复用书架页那条通道 `BookshelfPage.onSetBooksGroup → Index.setBooksGroupByKeys`。
   */
  onSetBooksGroup: (bookKeys: string[], groupName: string) => void =
    (_bookKeys: string[], _groupName: string) => {};
  /**
   * H-5 / BOOKSHELF.md L340：分组多选面板的落库通道（上游 `GroupSelectSheet` 回传的是
   * `selectedGroupId` 掩码，一次写多个分组）。空数组 = 移回未分组。
   */
  onSetBooksGroups: (bookKeys: string[], groupNames: string[]) => void =
    (_bookKeys: string[], _groupNames: string[]) => {};
  /**
   * 分组增删改：上游 `GroupSelectSheet` 内嵌的 `GroupEditSheet` 自带 ViewModel。
   * 批5 起本地同样由 `GroupEditorViewModel` 直接落库，宿主只提供选封面与规则同步。
   */
  onChooseGroupCover: (groupId: number) => Promise<string> = async (_groupId: number) => '';
  onChooseGroupCoverDraft: () => Promise<string> = async () => '';
  onApplyTagGroupRules: () => Promise<void> = async () => {};
  /** 批5：分组编辑容器落库后，Index 侧的 `bookGroups` 要重读才会推下来。 */
  onReloadGroups: () => void = () => {};
  /**
   * BOOKSHELF.md L279「同步到远端」：把远端书拉回、重导入、替换书架记录。
   * 对齐上游 `BookInfoViewModel.kt:790-811 syncFromRemote()`，具体动作在宿主 `Index.syncBookFromRemote`。
   */
  onSyncFromRemote: (book: Book) => void = (_book: Book) => {};
  /** 上传成功后的回写通道：宿主把 `origin`（含 `webDav::` 前缀）落库并同步 `selectedBook`。 */
  onBookUploaded: (remoteOrigin: string) => void = (_remoteOrigin: string) => {};
  /**
   * G-6/G-7：从删除面板的副本提示卡跳到该副本的详情。
   * 对齐上游 `BookInfoScreen.kt:546` `onOpenCopy = { onIntent(BookInfoIntent.OpenShelfDuplicate(it)) }`。
   */
  onOpenShelfDuplicate: (bookKey: string) => void = (_bookKey: string) => {};
  /** 批8（:369）：刚点过「放入书架」，等书变成在架后播两段引导（上游 awaitingShelfAddition）。 */
  @State awaitingShelfAddition: boolean = false;  @State showShelfRemoveHint: boolean = false;
  @State showLongPressGroupHint: boolean = false;
  /** 批11d：入架引导的定时器句柄，key 变化或离开页面时取消（对齐上游 LaunchedEffect 的取消语义）。 */
  private shelfHintTimer: number = -1;
  /** 批11d：关联书籍加载的延时句柄（上游 `relatedBooksLoadJob`，换书时 cancel）。 */
  private relatedBooksTimer: number = -1;
  /** 批11d：本页的声明式副作用作用域。 */
  private effects: EffectScope = new EffectScope();
  /** 批8（:369）：同名冲突面板（共存 / 迁移）。 */
  @State conflictSheetVisible: boolean = false;
  /** 批8（:1154）：长按书架卡弹出的分组选择面板。 */
  @State groupSheetVisible: boolean = false;
  @State fileSizeLabel: string = '';
  @State collapsedHeader: boolean = false;
  @State backdropOpacity: number = 0;
  /** 从封面提取出的主色，空串表示尚未取到或取色失败。 */
  @State coverSeedColor: string = '';
  /** 本书阅读记录面板显隐与数据，照 F12 自绘全屏遮罩范式。 */
  @State readRecordPanelVisible: boolean = false;
  @State readRecordPanel: BookReadRecordPanel = { totalLabel: '0秒', days: [] };
  /** 书名是否展开（:296 长按菜单里的「展开/收起」）。 */
  @State titleExpanded: boolean = false;
  /** 命中高亮规则的标签块，aboutToAppear 算一次。 */
  @State highlightedTags: HighlightedTag[] = [];
  /** 溢出菜单显隐。挂 `bindPopup`，`onStateChange` 会回写这里。 */
  @State overflowVisible: boolean = false;
  /** 移出书架面板（:337）。 */
  @State deleteSheetVisible: boolean = false;
  /** 面板里「同时删除应用内副本」的勾选；每次打开都复位成未勾（:339）。 */
  @State deleteSourceChecked: boolean = false;
  /** 封面长按看大图（:301）。 */
  @State photoPreviewVisible: boolean = false;
  /** H2-1：换封面面板是否打开（上游 `BookInfoSheet.CoverPicker`）。 */
  @State coverSheetVisible: boolean = false;
  /** H2-1：换封面面板状态，由 `ChangeCoverViewModel` 推送（上游 `dataFlow` + `isSearching`）。 */
  @State changeCoverState: ChangeCoverUiState = emptyChangeCoverUiState();
  /** H2-1：换封面容器，页面 `aboutToAppear` 建、`aboutToDisappear` 释放。 */
  private changeCoverModel: ChangeCoverViewModel | undefined = undefined;
  /** H3-5：全屏忙碌指示器（上游 `state.isBusy`）。 */
  @State isBusy: boolean = false;
  /** H3-1：编辑备注对话框是否打开。 */
  @State remarkDialogVisible: boolean = false;
  /** H3-1：编辑备注对话框里的草稿文本。 */
  @State remarkDraft: string = '';
  /** 大图加载失败过，改用打包内置默认封面兜底（上游 `PhotoDialog.kt:71` 的 `.error(...)`）。 */
  @State photoPreviewFailed: boolean = false;
  /** 溢出菜单「日志」打开的日志面板（上游 `BookInfoMenuAction.ShowLog` → `AppLogSheet`）。 */
  @State logSheetVisible: boolean = false;
  /** 日志面板的行，打开时从 AppLog 内存缓冲取一次。 */
  @State logEntries: AppLogEntry[] = [];
  /** H-5：日志行点开后的全文，空串表示未展开（上游 `AppLogSheet.kt:70-72` 的 showDetail）。 */
  @State logDetailText: string = '';
  /** G-7：删除面板里副本列表是否展开（上游 `ShelfDeleteSheet.kt:137` 的 showCopiesList）。 */
  @State deleteShowCopiesList: boolean = false;
  /** H2-9 变量编辑面板：上游 `VariableEditorSheet.kt` 的 state（title/key/value/comment）。 */
  @State variableSheetVisible: boolean = false;
  @State variableSheetTitle: string = '';
  @State variableSheetKey: string = '';
  @State variableDraft: string = '';
  @State variableComment: string = '';
  /** H2-6：网页书「导入在线书籍文件」面板是否打开（上游 `BookInfoSheet.WebFiles`）。 */
  @State webFileSheetVisible: boolean = false;
  /** H2-6：面板标题。网页书是「导入在线书籍文件」，压缩包条目是「导入选择书籍」。 */
  @State webFileSheetTitle: string = '';
  /** H2-6：待选文件清单，来自 `WebBookService.getBookInfo().downloadUrls`。 */
  @State webFileCandidates: BookInfoWebFile[] = [];
  /** H2-7：选完文件后是否直接进阅读页（上游 `WebFiles.openAfterImport`）。 */
  @State webFileOpenAfterImport: boolean = false;
  /** H2-6：清单加载中（拉详情要发网络请求）。 */
  @State webFileLoading: boolean = false;
  /** H2-8：压缩包已下载到本地的路径，空串表示当前不在「选条目」阶段。 */
  @State webFileArchiveUri: string = '';
  /** H3-2：不支持文件提示框（上游 `BookInfoDialog.UnsupportedWebFile`）。 */
  @State unsupportedVisible: boolean = false;
  /** H3-2：提示框里显示的文件名。 */
  @State unsupportedFileName: string = '';
  /** H3-2：提示框确认后是否进阅读页。 */
  @State unsupportedOpenAfterImport: boolean = false;
  /** H3-2：提示框确认后要下载并交给外部应用的文件 url。 */
  @State unsupportedFileUrl: string = '';
  /**
   * 关联书籍分组。对齐上游 `BookInfoContract.kt:39 relatedBooks` 与
   * `BookInfoScreen.kt:482-497` 的 `state.relatedBooks.forEach { RelatedBooksBanner(...) }`。
   * 空数组表示没有关联书籍（书源没配 relatedBooks 规则、或兜底搜索也没结果）。
   */
  @State relatedBooks: RelatedBooksModule[] = [];
  /**
   * I-1：人物 / 世界知识 / 事记三组数据。对齐上游 `BookInfoContract.kt` 的
   * `characters` / `knowledgeEntries` / `recentEvents`，任一非空即渲染人物区。
   */
  @State characters: BookCharacterProfile[] = [];
  @State knowledgeEntries: BookKnowledgeEntry[] = [];
  @State recentEvents: BookCharacterEvent[] = [];
  /** I-2：四个入口按钮打开知识库面板，tab 决定落在哪个面板。 */
  private infoScroller: Scroller = new Scroller();

  aboutToAppear(): void {
    // 批11e：上游 `BookInfoScreen.kt:1293` 书名展开、`:1400-1402` 入架引导三标志都是
    // `rememberSaveable`，进程回收后返回时要活下来。必须在 `onDidBuild` 之前读——
    // `onDidBuild` 里的 `shelfHint` 副作用会依据 `awaitingShelfAddition` 决定要不要播引导。
    UiStateStore.open(this.getUIContext().getHostContext() as Context);
    this.titleExpanded = UiStateStore.getBoolean(BOOK_INFO_UI_NAMESPACE, 'titleExpanded', false);
    this.awaitingShelfAddition =
      UiStateStore.getBoolean(BOOK_INFO_UI_NAMESPACE, 'awaitingShelfAddition', false);
    this.showShelfRemoveHint = UiStateStore.getBoolean(BOOK_INFO_UI_NAMESPACE, 'showShelfRemoveHint', false);
    this.showLongPressGroupHint =
      UiStateStore.getBoolean(BOOK_INFO_UI_NAMESPACE, 'showLongPressGroupHint', false);
    this.loadFileSize();
    this.loadCoverSeedColor();
    this.refreshHighlightedTags();
    this.scheduleRelatedBooksLoad();
    this.scheduleKnowledgeLoad();
    this.bindChangeCoverModel();
  }

  /**
   * 批11d：build 之后收尾本帧声明的副作用。
   *
   * ArkUI 的 `build()` 里不能写普通语句（编译器要求「只能有一个根节点」），所以声明不写在
   * `build()` 里，而是写在这里——`onDidBuild` 在**每次** build 完成后调用，语义与 Compose
   * 每次重组重新评估 key 一致：本帧声明 → 与上次比对 → key 变了才重跑。
   *
   * 时机同样安全：此时已离开 build 阶段，副作用体改 `@State` 不会触发「build 期间修改状态」。
   */
  onDidBuild(): void {
    // 上游 `BookInfoScreen.kt:1398-1420` 的 `LaunchedEffect(inBookshelf)`：
    // key 是「这本书是否已在架」——加入书架后由 false 变 true，整段引导按新 key 重跑；
    // 换书（在架态不变）时 key 不变，不重跑。
    // KI-REL8：上游 BookInfoViewModel.kt:376-389 对私密书在 privateLocked 真正为 true 后
    // 自动申请一次验证（first{privateLocked}）。key 带上 locked 态，等设置就绪再触发；
    // autoUnlockBookKey 保证同一本书只弹一次，取消后停在脱敏页由「验证」按钮重试。
    this.effects.declare('privateUnlock', [this.book.id, this.isBookLocked()], () => {
      if (this.isBookLocked() && this.autoUnlockBookKey !== this.book.id) {
        this.autoUnlockBookKey = this.book.id;
        this.requestPrivateUnlock();
      }
      return undefined;
    });
    this.effects.declare('shelfHint', [this.book.notShelf !== true], () => {
      const nowOnShelf: boolean = this.book.notShelf !== true;
      if (this.awaitingShelfAddition && nowOnShelf) {
        this.awaitingShelfAddition = false;
        this.runShelfHintSequence();
        return () => {
          this.cancelShelfHintSequence();
        };
      }
      if (!nowOnShelf) {
        this.awaitingShelfAddition = false;
        this.showShelfRemoveHint = false;
        this.showLongPressGroupHint = false;
      }
      return undefined;
    });
    this.effects.sync();
  }

  /**
   * 批11d：离开页面时作废本页的副作用与定时器。
   *
   * 对齐上游「离开组合自动取消」：`LaunchedEffect(inBookshelf)` 的协程随组件离开组合被取消，
   * `relatedBooksLoadJob` 在 `onCleared` 里同样被取消。本地原来两个 `setTimeout` 都没有回收，
   * 页面销毁后仍会触发回调改已卸载组件的状态。
   */
  aboutToDisappear(): void {
    // 批11e：与 `aboutToAppear` 的读取成对，写回四条 `rememberSaveable` 的界面态。
    const values = new Map<string, UiStateValue>();
    values.set('titleExpanded', this.titleExpanded);
    values.set('awaitingShelfAddition', this.awaitingShelfAddition);
    values.set('showShelfRemoveHint', this.showShelfRemoveHint);
    values.set('showLongPressGroupHint', this.showLongPressGroupHint);
    void UiStateStore.commit(this.getUIContext().getHostContext() as Context, BOOK_INFO_UI_NAMESPACE, values);
    this.effects.dispose();
    this.cancelShelfHintSequence();
    this.cancelRelatedBooksLoad();
    this.closePrivatePasswordDialog();
  }

  // ===== KI-REL8：详情页私密锁（对齐上游 BookInfoViewModel/BookInfoScreen 的 privateLocked）=====

  /** 与书架同一把钥匙：书的实际 URL，避免用短 book.id 查不到授权集。 */
  private bookKeyOf(book: Book): string {
    return LocalBookRestorePlanner.bookUrlOf(book);
  }

  /** 当前所有私密分组的 id（对齐 BookshelfPage.privateGroupIds）。 */
  private privateGroupIdsOf(): number[] {
    return this.groups
      .filter((group: BookGroup) => group.isPrivate === true)
      .map((group: BookGroup) => group.groupId);
  }

  /** 这本书命中的第一个私密分组 id，没有则 0；单独授权时用它。 */
  private privateGroupIdOf(book: Book): number {
    const names = book.groupNames ?? [];
    const hit = this.groups.find((group: BookGroup) =>
      group.isPrivate === true && names.includes(group.groupName));
    return hit === undefined ? 0 : hit.groupId;
  }

  /**
   * 这本书现在要不要锁。判定与 BookshelfPage.isBookLocked 逐字对齐，
   * 只是这里只判当前 book（上游 `privateLocked = verifyOnOpenBook && lockedByEntry && !isTargetGranted`）。
   * 读 privateEnabled / privateUnlocked 两个 @StorageProp 是为了 build 有重绘依赖——
   * 少了它们，输对密码后本页不会从脱敏态切回正常态。
   */
  private isBookLocked(): boolean {
    if (this.privateEnabled !== true) { return false; }
    if (!this.privateVerifyOnOpenBook) { return false; }
    if (!isPrivateBook(this.book, this.privateGroupIdsOf())) { return false; }
    if (appContainer().privateAccess.get().unlockScope === PRIVATE_UNLOCK_EVERY_TIME) {
      const key = this.bookKeyOf(this.book);
      const groupId = this.privateGroupIdOf(this.book);
      const granted = this.privateGrantedBookKeys.indexOf(key) >= 0
        || (groupId > 0 && this.privateGrantedGroupIds.indexOf(groupId) >= 0);
      return !granted;
    }
    if (this.privateUnlocked) { return false; }
    return requiresPrivateUnlock(this.bookKeyOf(this.book), this.privateGroupIdOf(this.book));
  }

  /** 能弹系统生物验证框（上游 PrivateAccess.kt:70-72 canUseBiometricShortcut）。 */
  private canUseBiometricShortcut(): boolean {
    return appContainer().privateAccess.isBiometricEnabled() &&
      appContainer().privateAccess.detectBiometricStatus() === PrivateBiometricStatus.AVAILABLE;
  }

  /** 解锁成功统一收尾：按有效期授权并清空挂起目标（密码与生物两条路共用）。 */
  private completeUnlock(): void {
    if (appContainer().privateAccess.get().unlockScope === PRIVATE_UNLOCK_EVERY_TIME) {
      appContainer().privateAccess.grant(this.pendingUnlockBookKey, this.pendingUnlockGroupId);
    } else {
      appContainer().privateAccess.unlock();
    }
    this.closePrivatePasswordDialog();
    this.pendingUnlockGroupId = 0;
    this.pendingUnlockBookKey = '';
  }

  /**
   * 请求解锁，与上游 BookInfoViewModel.requestPrivateUnlock（:249-263）同一降级顺序：
   * 已经解锁直接放行 → 没设密码引导去设置 → 能生物先弹生物（失败回落密码）→ 密码框。
   */
  private requestPrivateUnlock(): void {
    if (!this.isBookLocked()) { return; }
    if (!this.privateHasPassword) {
      this.onUnavailableAction('请先到「我的 → 设置 → 隐私设置」设置本地密码');
      return;
    }
    this.pendingUnlockGroupId = this.privateGroupIdOf(this.book);
    this.pendingUnlockBookKey = this.bookKeyOf(this.book);
    this.privatePasswordInput = '';
    this.privatePasswordError = '';
    if (this.canUseBiometricShortcut()) {
      appContainer().privateAccess.authenticateBiometric(
        () => { this.completeUnlock(); },
        (_message: string) => { this.openPrivatePasswordDialog(); }
      );
      return;
    }
    this.openPrivatePasswordDialog();
  }

  /** 校验密码；成功后按有效期授权并关框（上游 submitPrivatePassword）。 */
  private async submitPrivatePassword(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const ok = await appContainer().privateAccess.verifyPassword(context, this.privatePasswordInput);
    if (!ok) {
      // 失败只报「密码错误」，不区分「没设过」与「不对」（与书架同口径）。
      this.closePrivatePasswordDialog();
      this.onUnavailableAction(Strings.get('private_unlock_password_error'));
      return;
    }
    this.completeUnlock();
  }

  @Builder
  private PrivatePasswordDialog() {
    AppAlertDialog({
      title: Strings.get('private_unlock_password_title'),
      confirmText: '确认',
      dismissText: '取消',
      onConfirm: () => { void this.submitPrivatePassword(); },
      onDismiss: () => { this.closePrivatePasswordDialog(); }
    }) {
      DialogTextInput({
        initialText: this.privatePasswordInput,
        placeholder: Strings.get('private_unlock_password_title'),
        maxLines: 1,
        isPassword: true,
        onValueChange: (value: string) => { this.privatePasswordInput = value; }
      })
    }
  }

  private openPrivatePasswordDialog(): void {
    this.privatePasswordInput = '';
    this.privatePasswordError = '';
    if (this.privatePasswordDialogId >= 0) { return; }
    this.privatePasswordDialogBuilder = (): void => { this.PrivatePasswordDialog(); };
    this.getUIContext().getPromptAction().openCustomDialog({
      builder: this.privatePasswordDialogBuilder,
      autoCancel: true,
      alignment: DialogAlignment.Center,
      onWillDismiss: () => {
        this.privatePasswordDialogId = -1;
        this.privatePasswordInput = '';
        this.privatePasswordError = '';
      }
    }).then((id: number) => {
      this.privatePasswordDialogId = id;
    }).catch((error: Error) => {
      AppLog.put(`[BookInfo] 打开私密密码对话框失败: ${error.message}`);
    });
  }

  private closePrivatePasswordDialog(): void {
    if (this.privatePasswordDialogId >= 0) {
      this.getUIContext().getPromptAction().closeCustomDialog(this.privatePasswordDialogId);
      this.privatePasswordDialogId = -1;
    }
    this.privatePasswordInput = '';
    this.privatePasswordError = '';
  }

  /** 上游 PrivateMaskLine（BookInfoScreen.kt:219-231）：圆角条，onSurface 12% 透明。 */
  @Builder
  private PrivateMaskLine(widthFraction: number, thickness: number, topMargin: number = 0) {
    Column().width(`${(widthFraction * 100).toFixed(0)}%`).height(thickness)
      .borderRadius(thickness / 2)
      .backgroundColor(withAlphaHex(this.themeColorTextSecondary, 0.12))
      .margin({ top: topMargin })
  }

  /**
   * 上游 BookInfoLockedContent（BookInfoScreen.kt:665-734）：刻意不画背景大图；
   * 头部只留封面遮罩 + 书名/作者/来源三条 PrivateMaskLine；正文直接给 PrivateLockedHint。
   * 三颗顶栏动作与 FAB 在 build 里按 isBookLocked 隐藏，脱敏态连阅读入口都不给。
   */
  @Builder
  private LockedContent() {
    Column() {
      Row() {
        TopBarBackButton({ onSelect: () => this.onBack() })
        Blank()
      }.width('100%').height(56 + this.appTopInset).padding({ top: this.appTopInset })
        .backgroundColor(this.themeColorSurfaceElevated)
      Scroll() {
        Column() {
          Row() {
            Stack({ alignContent: Alignment.Center }) {
              BookCover({
                book: this.book, displayWidth: 112, coverSettings: this.coverSettings,
                applyAspectRatio: true, clampAspectHeight: true, locked: true
              })
            }
            Column() {
              this.PrivateMaskLine(0.72, 20)
              this.PrivateMaskLine(0.42, 12, 8)
              this.PrivateMaskLine(0.30, 9, 8)
            }.layoutWeight(1).alignItems(HorizontalAlign.Start).margin({ left: 16 })
          }.width('100%').alignItems(VerticalAlign.Center)
            .padding({ left: 16, right: 16, top: 16, bottom: 8 })
          Column() {
            AppGlyph({ name: 'lock', glyphSize: 40, tint: this.themeColorOnSurfaceVariant })
            Text(Strings.get('private_locked_book_title')).fontSize(TITLE_LARGE)
              .fontWeight(FontWeight.Bold).fontColor(this.themeColorTextPrimary)
              .margin({ top: 16 })
            Text(this.privateHasPassword
              ? Strings.get('private_locked_book_desc') : Strings.get('private_content_no_password'))
              .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextSecondary)
              .textAlign(TextAlign.Center).margin({ top: 8 })
            Text(this.privateHasPassword
              ? Strings.get('private_verify_and_open') : Strings.get('set_local_password'))
              .fontSize(LABEL_LARGE).fontColor(this.themeColorAccent)
              .padding({ left: 20, right: 20, top: 10, bottom: 10 })
              .borderRadius(20).backgroundColor(this.themeColorPrimaryContainer)
              .margin({ top: 24 })
              .onClick(() => this.requestPrivateUnlock())
          }.width('100%').padding({ left: 24, right: 24, top: 28, bottom: 28 })
            .alignItems(HorizontalAlign.Center)
        }.width('100%').padding({ bottom: 96 })
      }.width('100%').layoutWeight(1).scrollBar(BarState.Off)
    }.width('100%').height('100%').backgroundColor(this.pageBaseColor())
  }

  /**
   * H2-1：建换封面容器并绑两个 sink。
   *
   * 上游 `ChangeCoverSheet` 用 `koinViewModel(key = "cover-$name-$author")` 按书名作者取容器；
   * 本地页面只可能给一本书换封面，所以页面级一个容器即可，
   * 书名作者在 `openCoverSheet()` 时通过 `open(context, name, author)` 灌进去
   * （对应上游 `LaunchedEffect(name, author) { viewModel.initData(name, author) }`）。
   */
  private bindChangeCoverModel(): void {
    if (this.changeCoverModel !== undefined) { return; }
    const model = new ChangeCoverViewModel(appContainer().searchBook);
    model.bindStateSink((state: ChangeCoverUiState): void => {
      this.changeCoverState = state;
    });
    model.bindEffectSink((effect: ChangeCoverEffect): void => {
      this.onChangeCoverEffect(effect);
    });
    this.changeCoverModel = model;
  }

  /** H2-1：容器结果三支。 */
  private onChangeCoverEffect(effect: ChangeCoverEffect): void {
    if (effect.kind === ChangeCoverEffectKind.Selected) {
      this.chooseCoverCandidate(effect.coverUrl);
      return;
    }
    if (effect.kind === ChangeCoverEffectKind.Dismissed) {
      this.coverSheetVisible = false;
      return;
    }
    // Failed：上游 `.catch { AppLog.put("封面换源搜索出错\n...") }` 不弹提示，
    // 失败原因已在日志面板里；这里只把状态回落到「未搜索」，界面自然显示空态文案。
  }

  /** H2-1：把面板动作转给容器（上游三个入口合并成一支 Intent）。 */
  private onChangeCoverIntent(intent: ChangeCoverIntent): void {
    const model = this.changeCoverModel;
    const context = this.getUIContext().getHostContext();
    if (model === undefined || context === undefined) { return; }
    model.onIntent(context, intent);
  }

  /**
   * I-1：人物 / 世界知识 / 事记加载。三组都取最新 20 条，与上游
   * `BookInfoViewModel` 的首屏取数口径一致（列表页才是全量）。
   * 读库失败时保持空数组，人物区自然不渲染，不打断页面。
   *
   * 换书守卫对齐上游三处 `if (currentBook?.bookUrl != bookUrl) return@launch`
   * （`BookInfoViewModel.kt:1918` / `:1945` / `:1965`）：换书后旧书的回包必须丢弃，
   * 否则会把新书的人物区覆盖成旧书数据。本地没有可取消的 Job，用发起时的 bookUrl 比对代替。
   */
  private scheduleKnowledgeLoad(): void {
    const context = this.getUIContext().getHostContext();
    const bookUrl = this.book.contentPath ?? '';
    this.characters = [];
    this.knowledgeEntries = [];
    this.recentEvents = [];
    if (context === undefined || bookUrl.length === 0) { return; }
    const isCurrentBook = (): boolean => (this.book.contentPath ?? '') === bookUrl;
    appContainer().bookKnowledge.getCharacterProfiles(context, bookUrl, 20)
      .then((rows: BookCharacterProfile[]) => {
        if (!isCurrentBook()) { return; }
        this.characters = rows;
      })
      .catch(() => {});
    appContainer().bookKnowledge.searchKnowledgeEntries(context, bookUrl, '', undefined, undefined, 20)
      .then((rows: BookKnowledgeEntry[]) => {
        if (!isCurrentBook()) { return; }
        this.knowledgeEntries = rows;
      })
      .catch(() => {});
    appContainer().bookKnowledge.getCharacterEvents(context, bookUrl, undefined, undefined, 20)
      .then((rows: BookCharacterEvent[]) => {
        if (!isCurrentBook()) { return; }
        this.recentEvents = rows;
      })
      .catch(() => {});
  }

  /**
   * 关联书籍加载。对齐上游 `BookInfoViewModel.kt:1990-2031 scheduleRelatedBooksLoad`：
   * 先 `delay(350L)` 让详情页首屏先出来，再拉书源；异常时清空列表，不打断页面。
   * 350ms 是上游原值，不是随手取的。
   *
   * 上游第一行就是 `relatedBooksLoadJob?.cancel()`——换书时上一轮还没结束的 delay 与请求
   * 一起作废。本地换书由 `@Watch('onBookPropChanged')` 触发重拉，所以这里必须先取消上一轮的
   * 定时器，否则旧定时器照样在 350ms 后触发、把新书的列表覆盖成旧结果（同名同作者的书更会
   * 绕过下面的书名/作者守卫）。
   */
  private scheduleRelatedBooksLoad(): void {
    this.cancelRelatedBooksLoad();
    this.relatedBooks = [];
    const sourceUrl = this.bookSourceUrl.length > 0 ? this.bookSourceUrl : (this.book.origin ?? '');
    if (sourceUrl.length === 0) { return; }
    const bookUrl = this.book.contentPath ?? '';
    const title: string = this.book.title;
    const author: string = this.book.author;
    this.relatedBooksTimer = setTimeout(() => {
      this.relatedBooksTimer = -1;
      RelatedBooksService.load(
        bookUrl,
        title,
        author,
        sourceUrl,
        this.relatedBooksAuthorFallback
      ).then((modules: RelatedBooksModule[]) => {
        // 上游 `isCurrentBookSource(book, source)` 守卫：过期结果直接丢弃。
        if (this.book.title !== title || this.book.author !== author) { return; }
        this.relatedBooks = modules;
      }).catch((e: Error) => {
        AppLog.put(`关联书籍加载失败 ${e.message}`);
        if (this.book.title !== title || this.book.author !== author) { return; }
        this.relatedBooks = [];
      });
    }, 350);
  }

  /** 取消未触发的关联书籍加载（key 变化或离开页面时调用）。 */
  private cancelRelatedBooksLoad(): void {
    if (this.relatedBooksTimer < 0) { return; }
    clearTimeout(this.relatedBooksTimer);
    this.relatedBooksTimer = -1;
  }

  /**
   * 这本书是否已在书架。上游按 bookUrl 查库判在架（BookInfoViewModel.kt:358-362），
   * 本地用 BookRepository.isSameBook（在线书按 contentPath=bookUrl，本地书按文件路径）。
   * 不能按派生 id 判：在线书 URL 多以「/」结尾，id 取末段成空串，会大面积误判在架。
   */
  private inBookshelf(): boolean {
    return this.books.some((item: Book) => appContainer().book.isSameBook(item, this.book));
  }

  /**
   * 冲突态：不在架、但书架里有同名书。对齐上游 `BookInfoScreen.kt:1423`
   * `conflictHighlight = !inBookshelf && hasShelfDuplicates`。
   * 批8（:369）：候选优先用 Index 传进来的 `shelfConflictCandidates`（带作者兼容判断），
   * 没有传时回退到本页按书名比对的老口径。
   */
  private shelfConflictHighlight(): boolean {
    return !this.inBookshelf() && this.conflictCandidates().length > 0;
  }

  /** 批8（:369）：同名副本候选，Index 传了就用它，没传就按书名比对。 */
  private conflictCandidates(): Book[] {
    if (this.shelfConflictCandidates.length > 0) { return this.shelfConflictCandidates; }
    return this.sameNameCopies();
  }

  /**
   * 书架卡文案，对齐上游 `BookInfoScreen.kt:1424-1430` 的五态顺序。
   *
   * 上游前两态（「点击删除」/「长按分组」）由 `LaunchedEffect(inBookshelf)` 在
   * 「刚加入书架」后的第 1 秒 / 第 2 秒各显示一次。批8（:369）本地补上了从详情页
   * 「放入书架」这条路，那两态现在真的到得了：`awaitingShelfAddition` 置位后等
   * `@Prop book` 变成在架，`onBookPropChanged` 里按 1000ms + 1000ms 播两段。
   */
  private shelfActionLabel(): string {
    if (this.showShelfRemoveHint) { return Strings.get('click_to_remove'); }
    if (this.showLongPressGroupHint) { return Strings.get('long_press_group'); }
    if (this.inBookshelf()) { return '已在书架'; }
    if (this.shelfConflictHighlight()) { return Strings.get('bookshelf_conflict_hint'); }
    return Strings.get('add_to_bookshelf');
  }

  /**
   * 批11d：入架引导的两段播报（上游 `BookInfoScreen.kt:1404-1418` 的两次 `delay(1000)`）。
   *
   * 上游这两段挂在 `LaunchedEffect(inBookshelf)` 里，key 一变整段协程被取消；本地原来写成
   * `setTimeout` 套 `setTimeout`，两次定时器都没有句柄，换书时旧定时器照样触发，把新书的
   * 提示状态搅乱。现在两段共用 `shelfHintTimer`，由 `cancelShelfHintSequence` 取消。
   *
   * 取消时**不复位**两个提示位：上游协程被取消也只是停在原地，状态由 `rememberSaveable`
   * 继续持有，重跑后按新 key 重新判断——这里保持同一语义。
   */
  private runShelfHintSequence(): void {
    this.cancelShelfHintSequence();
    this.showShelfRemoveHint = true;
    this.shelfHintTimer = setTimeout(() => {
      this.showShelfRemoveHint = false;
      this.showLongPressGroupHint = true;
      this.shelfHintTimer = setTimeout(() => {
        this.showLongPressGroupHint = false;
        this.shelfHintTimer = -1;
      }, 1000);
    }, 1000);
  }

  /** 取消入架引导（key 变化或离开页面时调用）。 */
  private cancelShelfHintSequence(): void {
    if (this.shelfHintTimer < 0) {
      return;
    }
    clearTimeout(this.shelfHintTimer);
    this.shelfHintTimer = -1;
  }

  /**
   * 批8（:369）：`@Prop book` 整体替换后同步数据（上游 `LaunchedEffect(inBookshelf)` 的引导段
   * 已改由 `build()` 里的 `effects.declare('shelfHint', ...)` 驱动，此处只负责数据重拉）。
   *
   * 换书要重拉关联书籍与知识库：上游 `BookInfoViewModel.kt:1990-2031` 每次 book 变化都会重跑一次
   * scheduleRelatedBooksLoad，并用 `isCurrentBookSource` 丢弃过期结果。
   */
  private onBookPropChanged(): void {
    this.scheduleRelatedBooksLoad();
    this.scheduleKnowledgeLoad();
  }

  /**
   * 书架卡点击：在架时走移出面板（:337）；不在架时——有同名副本先弹冲突面板（共存/迁移），
   * 没有就直接「放入书架」（对齐上游 `BookInfoViewModel.onShelfCardClick` 的分支顺序）。
   */
  private onShelfCardClick(): void {
    if (this.inBookshelf()) {
      this.requestRemoveFromShelf();
      return;
    }
    // H2-7：网页书不在架时「放入书架」先摊开文件清单（上游 `onShelfClick` 的
    // `else if (book.isWebFile) setSheet(WebFiles(openAfterImport = false))`）。
    if (this.isWebFileBook()) {
      this.openWebFileSheet(false);
      return;
    }
    if (this.conflictCandidates().length > 0) {
      this.conflictSheetVisible = true;
      return;
    }
    this.awaitingShelfAddition = true;
    this.onAddToShelf();
  }

  /** 批8（:369）：冲突面板点「共存」或「迁移」，交给 Index 落库后关面板。 */
  private applyShelfConflictChoice(existingId: string, mode: string): void {
    this.conflictSheetVisible = false;
    this.awaitingShelfAddition = true;
    this.onResolveShelfConflict(existingId, mode);
  }

  /**
   * 匹配源就是标签行的同一份数据（上游 `BookInfoViewModel.kt:1306-1308`：
   * 先 `getDisplayTagList()` 再 `parseHighlightedTags`），所以两边必须同源，
   * 否则会出现「标签行里还在、高亮区也有一份」的重复显示。
   */
  private refreshHighlightedTags(): void {
    this.highlightedTags = matchHighlightTags(this.allKindLabels(), this.highlightTagRules);
  }

  /**
   * 这本书当前是否走默认封面。
   *
   * 对齐上游 `CoilBookCover.kt:106-108 usesDefaultBookCover(path)`：
   * `cover.useDefaultCover || isDefaultCoverPath(path)`，而
   * `isDefaultCoverPath(path) = path.isNullOrBlank() || path == DefaultCoverPath`（`:95-96`）。
   */
  private usesDefaultCover(): boolean {
    if (this.coverSettings.useDefaultCover) { return true; }
    const coverUri = this.book.coverUri;
    return coverUri === undefined || coverUri.length === 0;
  }

  /**
   * 背景样式。对齐上游 `BookInfoScreen.kt:863-875`：使用默认封面时读默认封面那档
   * （`defaultCoverBackground`），否则读网络封面那档（`networkCoverBackground`）。
   */
  private backdropStyle(): BookInfoBackdropStyle {
    return resolveBookInfoBackdropStyleFor(this.usesDefaultCover(), this.defaultCoverBackground, this.networkCoverBackground);
  }

  /**
   * 取封面主色。
   *
   * 对齐上游 `BookInfoScreen.kt:807-858 rememberBookInfoColorTheme`：
   * - 前置：有封面可读、`showCover` 为真、`followCoverColor` 为真，任一不满足就不取色；
   * - 默认封面档取的是**相册里按 seed 选中的那张**（`BookCoverModel.getRandomDefaultPath(seed = book.name, isNight)`），
   *   不是书籍自带的 `coverPath`；网络封面档才用 `book.coverPath`。
   */
  private loadCoverSeedColor(): void {
    this.coverSeedColor = '';
    const sourceUri = this.coverSourceUri();
    if (sourceUri.length === 0) { return; }
    if (!this.backdropStyle().showCover || !this.followCoverColor) { return; }
    ImageSeedColorExtractor.extract(sourceUri).then((color: string) => {
      this.coverSeedColor = color;
    }).catch(() => {
      this.coverSeedColor = '';
    });
  }

  /**
   * 背景层与取色共用的封面图来源。
   *
   * 默认封面档：相册里按 `book.title` 为 seed 选中的那张（上游 `BookInfoScreen.kt:823`
   * 用 `getRandomDefaultPath(seed = book.name, isNight)`）；相册没有可用图时返回空串，
   * 背景层随之退化成纯主题色（上游此时 `rememberBookInfoColorTheme` 直接返回 null）。
   * 网络封面档：书籍自带的 `coverUri`。
   */
  private coverSourceUri(): string {
    if (this.usesDefaultCover()) {
      return appContainer().coverAlbum.defaultCoverPath(this.isNight, this.book.title);
    }
    const coverUri = this.book.coverUri;
    return coverUri === undefined ? '' : coverUri;
  }

  /** 取色叠层的颜色：主色半透明，对齐上游 `seedOverlay.copy(alpha = 0.34f)`。 */
  private seedOverlayColor(): string {
    const base: string = this.seedOverlayBaseColor();
    if (base.length === 0) { return ''; }
    return `#57${base.substring(1)}`;
  }

  /**
   * seed 叠层与渐变档共用的基色。
   *
   * 上游 `BookInfoScreen.kt:950-954` 是 `lerp(secondaryContainer, seedColor, 0.42f)` ——
   * 封面主色要先和主题的 secondaryContainer 按 0.42 插值，才拿去铺叠层与渐变。
   * 本地 `themeColorSecondaryContainer` 由 `data/ThemePalette.ets:1010` 广播，与上游同位。
   */
  private seedOverlayBaseColor(): string {
    if (this.coverSeedColor.length < 7) { return ''; }
    return lerpHexColor(this.themeColorSecondaryContainer, this.coverSeedColor, 0.42);
  }

  /**
   * 渐变层里某一档的主色。有 seed 就换成对应 alpha 的 8 位色，没有就返回全透明
   * —— 对齐上游 `seedOverlay.copy(alpha = 0.10f / 0.18f)` 在无 seed 时取 Transparent。
   */
  private seedGradientColor(alpha: number): string {
    const base: string = this.seedOverlayBaseColor();
    if (base.length === 0) { return '#00000000'; }
    const byte: number = Math.max(0, Math.min(255, Math.round(alpha * 255)));
    const hex: string = byte.toString(16).padStart(2, '0').toUpperCase();
    return `#${hex}${base.substring(1)}`;
  }

  /**
   * 渐变 0.40 那一档。上游写法是 `seedOverlay.copy(alpha = 0.18f)`，
   * 但注释写明了无 seed 时改取 `surface.copy(alpha = 0.35f)` —— 没有这一档，
   * 背景会从纯透明直接跳到 85% 底色，头部到内容之间就是一道硬边。
   */
  private midGradientColor(): string {
    return this.seedOverlayBaseColor().length > 0 ? this.seedGradientColor(0.18) : this.surfaceAlphaColor(0.35);
  }

  /**
   * 头部渐变的中档色，上游 `BookInfoScreen.kt:1195-1200`：
   * `applySeedOverlay` 为真取 `lerp(surface, seedColor, 0.08f).copy(alpha = 0.5f)`，
   * 否则取 `surface.copy(alpha = 0.5f)`。
   */
  private headerMidGradientColor(): string {
    const base: string = this.pageBaseColor();
    // 自定义背景图模式下 pageBaseColor() 是全透明，插值会算出黑色，这里直接给透明。
    if (base.length !== 7) { return '#00000000'; }
    if (this.backdropStyle().applySeedOverlay && this.coverSeedColor.length >= 7) {
      return withAlphaHex(lerpHexColor(base, this.coverSeedColor, 0.08), 0.5);
    }
    return this.withAlpha(base, 0.5);
  }

  /** 给 `#RRGGBB` 拼一个 8 位 alpha 前缀。 */
  private withAlpha(color: string, alpha: number): string {
    if (color.length < 7) { return color; }
    const byte: number = Math.max(0, Math.min(255, Math.round(alpha * 255)));
    const hex: string = byte.toString(16).padStart(2, '0').toUpperCase();
    return `#${hex}${color.substring(color.length - 6)}`;
  }

  /** 页面底色：跟随背景图与纯黑主题，正文卡片之外的那一层就用这个色。 */
  /**
   * 批7（:1164）：简介里 `<button>名称@onclick:脚本</button>` 的点击。
   *
   * 上游 `BookInfoViewModel.kt:560-562 IntroButtonClick -> runIntroJs("info button $name", click)`，
   * 由 `BookInfoRouteScreen.kt:318-336` 在书源上下文里跑脚本；本地走
   * `BookSourceCallback.runIntroJs`（异步运行时，能拿到 java.showBrowser / copyText / open）。
   */
  private handleIntroButtonClick(name: string, click: string): void {
    AppLog.put(`简介按钮：name=${name} click=${click}`);
    if (click.length === 0) {
      this.onUnavailableAction(`${name}：这个按钮没有绑定脚本`);
      return;
    }
    this.runIntroScript(`${name}`, click);
  }

  /** 批7（:1165）：简介里的图片单击。上游 `IntroImageClick(click)` 带的是脚本或地址。 */
  private handleIntroImageClick(click: string): void {
    AppLog.put(`简介图片：click=${click}`);
    const target = click.trim();
    if (target.length === 0) {
      this.onUnavailableAction('简介图片没有绑定动作');
      return;
    }
    // 上游 `IntroImageClick` 一律当脚本跑（`BookInfoViewModel.kt:563 runIntroJs("info image", click)`）。
    // 但本地 `<img>` 没写 `data-click` 时桥给的是 `src`（地址），地址不是合法脚本，
    // 直接执行会抛错；所以按「像地址就打开、否则当脚本跑」分派，两条路都留给用户可见结果。
    if (WantLauncher.isHttpUrl(target)) {
      this.openUrlInBrowser(target);
      return;
    }
    this.runIntroScript('info image', target);
  }

  /** 批7（:1165）：简介里的图片长按。上游 `IntroImageLongClick(source)` 只给图片地址，只做预览。 */
  private handleIntroImageLongClick(source: string): void {
    AppLog.put(`简介图片长按：source=${source}`);
    const target = source.trim();
    if (!WantLauncher.isHttpUrl(target)) {
      this.onUnavailableAction('这张图片没有可打开的地址');
      return;
    }
    this.openUrlInBrowser(target);
  }

  /** 用系统浏览器打开一个 http(s) 地址；打不开就明确告知，不静默失败。 */
  private openUrlInBrowser(url: string): void {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext | undefined;
    WantLauncher.openUrl(context, url).then((opened: boolean) => {
      if (!opened) {
        this.onUnavailableAction(`没有可用的浏览器打开：${url}`);
      }
    });
  }

  /**
   * 跑简介里绑定的书源脚本（对齐上游 `BookInfoViewModel.kt:572-577 runIntroJs`）。
   *
   * 上游 `runIntroJs` 在书源或书为空时直接 return（静默）；本地给一句明确提示，
   * 因为本地以本地书为主，静默会让人以为按钮坏了。
   */
  private runIntroScript(name: string, click: string): void {
    const sourceUrl = this.bookSourceUrl.length > 0 ? this.bookSourceUrl : (this.book.origin ?? '');
    if (sourceUrl.length === 0 || sourceUrl === 'loc_book') {
      this.onUnavailableAction(`${name}：这本书没有关联书源，脚本无法执行`);
      return;
    }
    this.isBusy = true;
    BookSourceCallback.runIntroJs(name, click, sourceUrl, this.book)
      .then((outcome: BookSourceButtonOutcome) => {
        this.isBusy = false;
        this.applyButtonOutcome(name, outcome);
      })
      .catch((error: Error) => {
        this.isBusy = false;
        this.onUnavailableAction(`${name} click error\n${error.message}`);
      });
  }

  /**
   * 把脚本跑完的宿主动作落到界面上。
   *
   * 对齐上游 `SourceLoginJsExtensions`：`java.showBrowser(url, html)` 开网页、
   * `java.toast(text)` 弹提示、`java.copyText(text)` 写剪贴板、`java.open(...)` 按名字分派。
   * 本地脚本跑在 WebView 里碰不到宿主，这些意图由引擎回传，这里统一落地。
   */
  private applyButtonOutcome(name: string, outcome: BookSourceButtonOutcome): void {
    if (outcome.error.length > 0) {
      this.onUnavailableAction(`${name} click error\n${outcome.error}`);
      return;
    }
    let acted = false;
    if (outcome.clipboard.length > 0) {
      const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, outcome.clipboard);
      pasteboard.getSystemPasteboard().setData(data).catch(() => {});
      acted = true;
    }
    if (outcome.requestedUrl.length > 0 && WantLauncher.isHttpUrl(outcome.requestedUrl)) {
      this.openUrlInBrowser(outcome.requestedUrl);
      acted = true;
    } else if (outcome.openUrl.length > 0 && WantLauncher.isHttpUrl(outcome.openUrl)) {
      this.openUrlInBrowser(outcome.openUrl);
      acted = true;
    }
    if (outcome.toastMessage.length > 0) {
      this.onUnavailableAction(outcome.toastMessage);
      acted = true;
    }
    if (!acted) {
      this.onUnavailableAction(`${name}：脚本执行完成`);
    }
  }

  private pageBaseColor(): string {
    if (this.themeAppBackground.length > 0) { return '#00000000'; }
    return this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary;
  }

  /** 页面底色加自定义 alpha，对齐上游 `surface.copy(alpha = 0.85f)`。 */
  private surfaceAlphaColor(alpha: number): string {
    const byte: number = Math.max(0, Math.min(255, Math.round(alpha * 255)));
    const hex: string = byte.toString(16).padStart(2, '0').toUpperCase();
    const base: string = this.pageBaseColor();
    return `#${hex}${base.substring(base.length - 6)}`;
  }

  private loadFileSize(): void {
    // 上游 `BookExtensions.kt:361-365` 取的是**源文件**大小（`FileDoc.fromFile(bookUrl).size`），
    // 本地 bookUrl 是转出来的正文副本，副本大小与源文件差得远（EPUB 尤其）。
    // 所以优先用导入时记下的 `sourceSize`，没有（老记录）才退回副本大小。
    if (this.book.sourceSize !== undefined && this.book.sourceSize > 0) {
      this.fileSizeLabel = this.formatFileSize(this.book.sourceSize);
      return;
    }
    if (this.book.contentPath === undefined) { return; }
    try {
      this.fileSizeLabel = this.formatFileSize(fileIo.statSync(this.book.contentPath).size);
    } catch (_) {
      this.fileSizeLabel = '';
    }
  }

  /**
   * 上游 `ConvertExtensions.kt:87-94 formatFileSize()` 的口径：
   * 单位表 `b / kb / M / G / T`，指数按 log10 计算，数值走 `DecimalFormat("#.##")`
   * （最多两位小数、不补零）。本地原来写的是 `1024 / 1.1 KB / 1.10 MB` 三档、
   * 大单位固定两位小数，与上游的 `5.23 M`、`3133 b` 这类输出不一致。
   */
  private formatFileSize(bytes: number): string {
    if (bytes <= 0) { return '0'; }
    const units: string[] = ['b', 'kb', 'M', 'G', 'T'];
    let digitGroups = Math.floor(Math.log10(bytes) / Math.log10(1024));
    digitGroups = Math.max(0, Math.min(units.length - 1, digitGroups));
    const scaled = bytes / Math.pow(1024, digitGroups);
    // 对应 DecimalFormat("#.##")：四舍五入到两位小数，去掉末尾多余的 0。
    const rounded = Math.round(scaled * 100) / 100;
    const text = Number.isInteger(rounded) ? `${rounded}` : `${rounded}`.replace(/0+$/, '');
    return `${text} ${units[digitGroups] ?? 'b'}`;
  }

  private getFormatLabel(): string {
    if (this.book.format === 'epub') { return 'EPUB'; }
    if (this.book.format === 'txt') { return 'TXT'; }
    if (this.book.format === 'pdf') { return 'PDF'; }
    if (this.book.format === 'mobi') { return 'MOBI'; }
    if (this.book.format === 'umd') { return 'UMD'; }
    // 原来这里 `return this.book.category`，与标签行里单独渲染的 category 撞成重复项，
    // 空 category 时还会漏出一个空标签。上游 `getBookTypeName()` 认不出类型时返回
    // 「未知书籍」，但那是要参与判断的字面量（upKind 会跳过它），不能直接显示。
    return '';
  }

  /**
   * 上游 `BookExtensions.kt:114-127 getBookTypeName()` 的口径。
   *
   * 上游分支顺序是 `isLocalTxt/isEpub/isUmd/isPdf/isMobi → isAudio → isImage → isOnLineTxt → isWebFile → 未知类型`，
   * 前五个格式分支由 `getFormatLabel()` 承担；`isOnLineTxt` 排在 `isWebFile` **之前**，
   * 所以文件源（`text or webFile` = 136）的在线书判成「小说」而不是「网页文件」—— 必须照这个顺序，
   * 否则文件源的书会在详情页被标成「网页文件」。
   * 认不出时返回空串，调用方据此跳过 —— 上游那里是「未知书籍」，但 upKind 明确
   * 只在 `typeName != "未知书籍"` 时才插入，语义等价。
   */
  private getBookTypeName(): string {
    const format = this.getFormatLabel();
    if (format.length > 0) { return format; }
    const type: number = this.book.type ?? 0;
    if (bookHasType(type, BOOK_TYPE_AUDIO)) { return '有声书'; }
    if (bookHasType(type, BOOK_TYPE_IMAGE)) { return Strings.get('manga'); }
    // 上游 isOnLineTxt = !isLocal && isType(text)。
    if (this.book.isLocal !== true && bookHasType(type, BOOK_TYPE_TEXT)) { return '小说'; }
    if (bookHasType(type, BOOK_TYPE_WEB_FILE)) { return Strings.get('web_file'); }
    return '';
  }

  private getCustomTags(): string[] {
    return (this.book.customTag ?? '').split(/[\n,，]/)
      .map((tag: string) => tag.trim()).filter((tag: string) => tag.length > 0);
  }

  /**
   * 标签行的内容，对齐上游 `BookExtensions.kt:343-379 upKind()` +
   * `:149-150 getDisplayTagList()`。
   *
   * 上游先把 `book.kind` 洗一遍（剔掉纯大小串与纯字数串、本地书在第 0 位插格式名、
   * 末尾补文件大小与字数），再取 `(customTagList + sourceTagList).distinct()`。
   * 本地 `book.kind` 的对应物是 `book.category`，`sourceTagList` 同理。
   *
   * 高亮命中的标签由 `refreshHighlightedTags()` 抽走，这里返回剩下的普通标签。
   */
  private regularKindLabels(): string[] {
    const all: string[] = this.allKindLabels();
    const highlighted: string[] = [];
    this.highlightedTags.forEach((item: HighlightedTag) => {
      item.matchedLabels.forEach((label: string) => highlighted.push(label));
    });
    return all.filter((label: string) => !highlighted.includes(label));
  }

  /** 洗过之后的完整标签数组（含高亮命中项），供高亮匹配与标签行共用。 */
  private allKindLabels(): string[] {
    // 上游两条正则：纯文件大小串、以「字」结尾的纯字数串。
    const fileSizePattern: RegExp = /^\d[\d,.]*\s*(b|kb|mb|gb|tb|k|m|g|t)$/i;
    const wordCountPattern: RegExp = /^.*?\d.*字$/;
    const kinds: string[] = (this.book.category ?? '').split(/[\n,，]/)
      .map((item: string) => item.trim())
      .filter((item: string) => item.length > 0
        && !fileSizePattern.test(item) && !wordCountPattern.test(item));
    // 本地书：在第 0 位插格式名（上游 `kinds.add(0, typeName)`）。
    if (this.book.isLocal) {
      const typeName = this.getBookTypeName();
      if (typeName.length > 0 && !kinds.includes(typeName)) { kinds.unshift(typeName); }
      // 再补文件大小。
      if (this.fileSizeLabel.length > 0) { kinds.push(this.fileSizeLabel); }
    }
    // 末尾补字数。
    const wordCount = (this.book.wordCount ?? '').trim();
    if (wordCount.length > 0) { kinds.push(wordCount); }
    // 再接用户自定义标签，最后整体去重（上游 `(getCustomTagList() + getSourceTagList()).distinct()`）。
    return Array.from(new Set(kinds.concat(this.getCustomTags())));
  }

  /**
   * 分组名那一格，对齐上游 `BookInfoScreen.kt:1363-1372` 的 `group_s`（`%s`）。
   *
   * 上游是 `bookGroupRepository.getGroupNames(book.group).joinToString(",")`，
   * 本地 `book.groupNames` 就是同源的名称集合；为空时不渲染这一格。
   */
  private groupNameLabel(): string {
    const names = this.book.groupNames ?? [];
    if (names.length > 0) { return names.join(','); }
    const legacy = (this.book.groupName ?? '').trim();
    return legacy.length > 0 ? legacy : '';
  }

  /** 第三行左段：状态。本地没有书源，这段永远不点击（:298）。 */
  private statusLabel(): string {
    if (appContainer().book.isBodyMissing(this.book)) { return 'Android 备份 · 正文缺失'; }
    return this.book.isLocal ? '本地书籍' : '书籍详情';
  }

  /**
   * 来源行文案，对齐上游 `origin_show`（`BookInfoScreen.kt:1334-1339`，只有 `book.originName`）。
   *
   * 本地 `books.originName` 列在 `BookRepository.toBookArgs` 里写的是
   * `book.androidOriginalPath ?? getFileName(bookUrl)`（`data/BookRepository.ets:1562`），
   * 但 `readBookRow` 没有把它读回 `Book`，所以这里按同一口径现算：
   * 有 Android 原始路径就用它，否则取正文文件名（含扩展名，和上游一致）。
   * 两者都空时按上游 `origin_show` 语义返回空串，整行不渲染。
   */
  private originNameLabel(): string {
    // 在线书的 `Book.originName` 就是书源名（上游 `BookList.kt:171` 在搜索结果落库时写入
    // `book.originName = bookSource.bookSourceName`）。本地这一列没读回 Book，
    // 由 Index 反查注入的 `bookSourceName` 顶上；都没有时按上游语义返回空串，整行不渲染。
    // 绝不能退回 `getFileName(contentPath)`：在线书的 contentPath 是 API 地址，
    // 取末段会得到「detail?&id=...&sign=...」这种请求串，整行显示成一串 URL。
    if (!this.book.isLocal) {
      if (this.bookSourceName.length > 0) { return this.bookSourceName; }
      return '';
    }
    // 上游 `Book.originName` 就是导入时的源文件名（`LocalBook.kt:268-278`）。
    // 本地优先用导入时记下的 `originFileName`；老记录没有这个字段时再退回
    // Android 迁移留下的原始路径 / 正文副本文件名。
    const importedName = this.book.originFileName ?? '';
    if (importedName.length > 0) { return importedName; }
    const original = this.book.androidOriginalPath ?? '';
    if (original.length > 0) { return original; }
    const bookUrl = this.book.contentPath ?? '';
    return bookUrl.length > 0 ? appContainer().book.getFileName(bookUrl) : '';
  }

  /**
   * 第三行右段：来源。
   *
   * 上游 `originName` 是书源名。批10（:553）起三档：本地书固定「本地文件」→ 有书源名就用书源名
   * （Index 注入的 `bookSourceName`，对齐上游 `Book.originName`）→ 都没才退 `androidOriginalPath`。
   */
  private sourceLabel(): string {
    if (this.book.isLocal) { return '本地文件'; }
    if (this.bookSourceName.length > 0) { return this.bookSourceName; }
    const path = this.book.androidOriginalPath ?? '';
    return path.length > 0 ? path : '未知来源';
  }

  /**
   * 点来源：上游进书源详情页，本地没有书源体系。
   *
   * 本地书按上游口径直接 return（点击没有任何反应）；非本地缺正文记录则把
   * 记录的原始路径提示出来，不假装能打开书源编辑页。
   */
  private onOriginClick(): void {
    if (this.book.isLocal) { return; }
    this.onUnavailableAction(`来源：${this.sourceLabel()}`);
  }

  /** 摘要已读状态三分支（:313）。顺序与上游一致：未读 → 已读完 → 已读 N 章。 */
  private readStateLabel(): string {
    const chapterIndex = this.book.chapterIndex ?? 0;
    const chapterPosition = this.book.chapterProgress ?? 0;
    if (chapterIndex === 0 && chapterPosition <= 0) { return '未读'; }
    const total = this.getChapterTotal();
    if (total > 0 && chapterIndex + 1 >= total) { return '已读完'; }
    return `已读 ${chapterIndex + 1} 章`;
  }

  /** 同名副本（:338）。上游按书名+作者判冲突，本地书目没有稳定的 bookUrl 分组，按书名比对。 */
  private sameNameCopies(): Book[] {
    return this.books.filter((item: Book) =>
      !appContainer().book.isSameBook(item, this.book) && item.title === this.book.title);
  }

  /** 传给 Index 定位书的稳定键：在线书用 contentPath(=bookUrl)，本地书用文件路径，兜底才用 id。 */
  private bookKey(book: Book): string {
    return book.contentPath ?? book.androidOriginalPath ?? book.id;
  }

  /**
   * 打开移出书架面板（:337）。关掉「删除前先确认」时直接移出，不弹面板（:291）。
   *
   * 两条路径的「是否删应用内副本」都取全局 `LocalConfig.deleteBookOriginal`：
   * - 不弹面板：上游 `BookInfoViewModel.kt:1420-1424 onShelfClick` 的 else 分支写的是
   *   `deleteBook(LocalConfig.deleteBookOriginal)`，本地原先硬编码 `true`，会无视用户上次的选择；
   * - 弹面板：勾选框初值来自 `state.deleteOriginal`（`BookInfoViewModel.kt:1829
   *   deleteOriginal = LocalConfig.deleteBookOriginal`），再进 `ShelfDeleteSheet.kt:60
   *   rememberSaveable { mutableStateOf(initialDeleteOriginal) }`。本地原先硬编码 `false`，
   *   导致「上次勾了删副本，这次又默认不勾」。
   */
  private requestRemoveFromShelf(): void {
    const deleteOriginal: boolean = appContainer().otherSettings.get().deleteBookOriginal;
    if (!this.deleteAlertEnabled) {
      this.onRemoveFromShelf(deleteOriginal);
      return;
    }
    this.deleteSourceChecked = deleteOriginal;
    this.deleteSheetVisible = true;
  }

  /** 封面长按看大图（:301）。两个路径都空时不打开，给提示。 */
  private openPhotoPreview(): void {
    const uri = displayCoverOf(this.book) ?? '';
    if (uri.length === 0) {
      this.onUnavailableAction('这本书没有封面');
      return;
    }
    this.photoPreviewFailed = false;
    this.photoPreviewVisible = true;
  }

  /**
   * H2-1：打开换封面面板（上游 `BookInfoIntent.CoverClick -> setSheet(BookInfoSheet.CoverPicker)`）。
   *
   * 面板本体走公共组件 `ChangeCoverSheet`（与编辑页共用同一份实现）——上游
   * `BookInfoScreen.kt:524` 与 `BookInfoEditScreen.kt:150` 调的是同一个 `ChangeCoverSheet` composable，
   * 本地原先在详情页另写了一份 `CoverSheet()`，两份实现并存。搜索、进度条、网格、停搜逻辑
   * 全在组件内部，这里只负责「打开」与「选中后回写」。
   */
  private openCoverSheet(): void {
    this.coverSheetVisible = true;
    // 上游 `LaunchedEffect(name, author) { viewModel.initData(name, author) }` +
    // `remember(show) { if (show) viewModel.dataFlow else flowOf(emptyList()) }`：
    // 打开面板才把书名作者灌进容器并开始读库/自动搜索。
    this.bindChangeCoverModel();
    const model = this.changeCoverModel;
    const context = this.getUIContext().getHostContext();
    if (model === undefined || context === undefined) { return; }
    model.open(context, this.book.title, this.book.author).catch((error: Object) => {
      AppLog.put(`封面换源搜索出错\n${error instanceof Error ? error.message : String(error)}`);
    });
  }

  /** H2-1：选中某个候选，回写封面并关面板（上游 `SelectCover -> updateCover`）。 */
  private chooseCoverCandidate(coverUrl: string): void {
    this.coverSheetVisible = false;
    this.onSelectCoverUrl(coverUrl);
  }

  /** 书名点击：带书名进搜索页（:296）。 */
  private searchByTitle(): void {
    this.runCallbackThen(CALLBACK_EVENT_CLICK_BOOK_NAME, this.book.title, () => {
      if (this.book.title.length === 0) { return; }
      this.onSearchKeyword(this.book.title);
    });
  }

  /**
   * 书名长按菜单里的「搜索书名」（:297 的 `RoundDropdownMenuItem(search)`）。
   *
   * 上游 `BookInfoScreen.kt:1303-1311` 这一项调的是 `onBookNameClick(true)`，
   * 也就是发 `LONG_CLICK_BOOK_NAME` 事件 —— 不是另起一个「只搜索」的动作。
   */
  private searchByTitleLong(): void {
    this.runCallbackThen(CALLBACK_EVENT_LONG_CLICK_BOOK_NAME, this.book.title, () => {
      if (this.book.title.length === 0) { return; }
      this.onSearchKeyword(this.book.title);
    });
  }

  /** 作者点击：带作者进搜索页；作者为空时给提示，不静默（:297）。 */
  private searchByAuthor(): void {
    this.searchByAuthorWith(false);
  }

  /** 作者长按：上游 `BookInfoScreen.kt:1330-1331` 的 `onLongClick = { onAuthorClick(true) }`。 */
  private searchByAuthorLong(): void {
    this.searchByAuthorWith(true);
  }

  private searchByAuthorWith(longClick: boolean): void {
    const author = this.book.author.trim();
    if (author.length === 0) {
      this.onUnavailableAction('作者未知，无法搜索作者');
      return;
    }
    this.runCallbackThen(
      longClick ? CALLBACK_EVENT_LONG_CLICK_AUTHOR : CALLBACK_EVENT_CLICK_AUTHOR,
      author,
      () => this.onSearchKeyword(author)
    );
  }

  /**
   * 跑一次书源点击回调，再决定要不要执行默认动作（对齐上游 `runSourceCallback`）。
   *
   * 上游 `BookInfoRouteScreen.kt:266-303`：脚本返回真值（`result.isTrue()`）就跳过 `noCall`
   * —— 也就是「书源自己处理了，宿主不再做默认动作」；返回假值或没返回才执行默认动作。
   * 本地书没有书源，直接走默认动作，不额外提示（这些动作本身都有可见结果）。
   */
  private runCallbackThen(event: string, resultText: string, defaultAction: () => void): void {
    const sourceUrl = this.bookSourceUrl.length > 0 ? this.bookSourceUrl : (this.book.origin ?? '');
    if (sourceUrl.length === 0 || sourceUrl === 'loc_book') {
      defaultAction();
      return;
    }
    BookSourceCallback.callBackBtn(event, sourceUrl, this.book, undefined, resultText)
      .then((outcome: BookSourceButtonOutcome) => {
        if (outcome.error.length > 0) {
          // 上游 `callBackBtn` 出错只记日志（`AppLog.put`），不打断点击的默认动作，
          // 但 `noCall` 也不会被调用（`try/catch` 在协程里，异常后直接结束）。
          // 本地照此：出错就不做默认动作，只把错误留痕 —— 与上游「异常即中断」一致。
          AppLog.put(`${event} 回调出错：${outcome.error}`);
          return;
        }
        if (outcome.handled) {
          // 书源接管了，宿主动作不再执行；但脚本自己可能要求开网页/复制/提示，照样落地。
          this.applyButtonOutcome(event, outcome);
          return;
        }
        this.applyButtonOutcome(event, outcome);
        defaultAction();
      })
      .catch((error: Error) => {
        AppLog.put(`${event} 回调异常：${error.message}`);
      });
  }

  private getChapterTotal(): number {
    // chapterTitles 已随迁移删除：章节数一律取 books 行的 totalChapterNum。
    const savedCount = Number(this.book.chapterCount ?? '0');
    return savedCount > 0 ? savedCount : 0;
  }

  private getReadChapterNumber(): number {
    if (this.book.progress <= 0 && (this.book.chapterProgress ?? 0) <= 0) { return 0; }
    return (this.book.chapterIndex ?? 0) + 1;
  }

  /** 动作卡「阅读记录」：先取数再显示自绘面板，避免异步期间闪空态。 */
  private async openReadRecordPanel(): Promise<void> {
    this.readRecordPanel = await this.onLoadBookReadRecord(this.book);
    this.readRecordPanelVisible = true;
  }

  /**
   * 自绘移出书架面板（:337），替代原来的系统确认框。
   *
   * 与上游 `ShelfDeleteSheet.kt` 的差异：上游勾选叫「删除源文件」，本地能删的只有
   * `BookRepository.discardImportedCopy` 清掉的 `book.contentPath`（应用内副本），
   * 用户选的原始文件应用无权删除，所以文案写「应用内副本」。
   */
  /**
   * G-8：副本来源名拼接，对齐上游 `ShelfDeleteSheet.kt:77-80`：
   * `copies.take(3).joinToString("】、【") { it.sourceName } + if (size > 3) "等" else ""`。
   */
  private deleteSourcesText(): string {
    const copies = this.conflictCandidates();
    const names: string[] = [];
    const limit = Math.min(3, copies.length);
    for (let i = 0; i < limit; i++) {
      names.push(copies[i].originName ?? Strings.get('local'));
    }
    return names.join('】、【') + (copies.length > 3 ? '等' : '');
  }

  /**
   * 上游 `ConflictBookCard`（定义在 `ui/widget/components/conflict/BookshelfConflictSheet.kt`）：
   * 52vp 5:7 封面 + 书名 + 作者（labelLargeEmphasized）+ 来源名（labelMediumEmphasized/primary）
   * + 章节数（labelSmallEmphasized/onSurfaceVariant），底色 onSheetContent。
   */
  @Builder
  private ConflictBookCard(item: Book) {
    Row() {
      BookCover({
        book: item, compact: true, fillWidth: false, displayWidth: 52, displayHeight: 73,
        coverSettings: this.coverSettings, isNight: this.isNight
      })
      Column() {
        Text(item.title).fontSize(LABEL_LARGE).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary).maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
        if (item.author.length > 0) {
          Text(item.author).fontSize(LABEL_LARGE).fontWeight(FontWeight.Medium)
            .fontColor(this.themeColorTextPrimary).maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%').margin({ top: 2 })
        }
        Text(item.originName ?? Strings.get('local')).fontSize(LABEL_MEDIUM).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorPrimary).maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%').margin({ top: 2 })
        Text(`共 ${item.chapterCount ?? '0'} 章`).fontSize(LABEL_SMALL)
          .fontColor(this.themeColorOnSurfaceVariant).maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%').margin({ top: 2 })
      }.layoutWeight(1).alignItems(HorizontalAlign.Start).margin({ left: 10 })
    }.width('100%').padding(10)
      .borderRadius(cardRadiusOf(this.themeCardOverride, this.themeCardRadius, 12))
      .backgroundColor(this.themeColorSurfaceElevated)
  }

  /**
   * 自绘移出书架面板（:337），替代原来的系统确认框。
   *
   * 对齐上游 `ShelfDeleteSheet.kt`（183 行）：
   * - G-1 标题 `sure_del`「是否确认删除?」；
   * - 当前书一张 `ConflictBookCard`；
   * - G-3/G-8/G-9 有副本时出消歧提示卡（12dp 圆角 + secondaryContainer 0.45 底 + info 图标 +
   *   `shelf_delete_other_copies_hint` + 最多 3 个来源名）；
   * - G-6 提示卡右下「查看该副本」（单副本）/「查看副本 (N)」（多副本，展开/收起）；
   * - G-7 多副本且展开时出 240vp 上限的副本列表；
   * - G-2 `delete_book_file`「删除源文件」勾选（本地只能删应用内副本，勾选下方补一行说明）；
   * - G-4 `cancel` / `delete`「取消」/「删除」。
   */
  @Builder
  private DeleteSheet() {
    Column() {
      Text(Strings.get('sure_del')).fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium).fontColor('#ECEEF2')
        .width('100%').margin({ bottom: 12 })
      this.ConflictBookCard(this.book)
      if (this.conflictCandidates().length > 0) {
        Column() {
          Row() {
            AppGlyph({ name: 'info', glyphSize: 18, tint: this.themeColorPrimary })
              .margin({ top: 2 })
            Text(`书架中仍保留有该书的其他 ${this.conflictCandidates().length} 个副本` +
              `（来自【${this.deleteSourcesText()}】），删除当前副本不影响其他副本。`)
              .fontSize(LABEL_SMALL).fontColor(this.themeColorTextPrimary)
              .layoutWeight(1).margin({ left: 8 })
          }.width('100%').alignItems(VerticalAlign.Top)
          Row() {
            Blank()
            if (this.conflictCandidates().length === 1) {
              Row() {
                Text(Strings.get('shelf_delete_view_copy')).fontSize(LABEL_MEDIUM)
                  .fontColor(this.themeColorOnSecondaryContainer)
                AppGlyph({
                  name: 'arrowForward', glyphSize: 14, tint: this.themeColorOnSecondaryContainer
                }).margin({ left: 4 })
              }.padding({ left: 10, right: 10, top: 6, bottom: 6 })
                .backgroundColor(this.themeColorSecondaryContainer).borderRadius(8)
                .onClick(() => this.onOpenShelfDuplicate(this.bookKey(this.conflictCandidates()[0])))
            } else {
              Row() {
                Text(`查看副本 (${this.conflictCandidates().length})`).fontSize(LABEL_MEDIUM)
                  .fontColor(this.themeColorOnSecondaryContainer)
                AppGlyph({
                  name: this.deleteShowCopiesList ? 'unfoldMore' : 'profileExpandMore',
                  glyphSize: 14, tint: this.themeColorOnSecondaryContainer
                }).margin({ left: 4 })
              }.padding({ left: 10, right: 10, top: 6, bottom: 6 })
                .backgroundColor(this.themeColorSecondaryContainer).borderRadius(8)
                .onClick(() => this.deleteShowCopiesList = !this.deleteShowCopiesList)
            }
          }.width('100%').margin({ top: 8 })
        }.width('100%').padding(12).margin({ top: 12 })
          .borderRadius(12)
          .backgroundColor(withAlphaHex(this.themeColorSecondaryContainer, 0.45))
      }
      if (this.conflictCandidates().length > 1 && this.deleteShowCopiesList) {
        List({ space: 8 }) {
          ForEach(this.conflictCandidates(), (item: Book) => {
            ListItem() {
              Column() {
                this.ConflictBookCard(item)
              }.width('100%')
                .onClick(() => this.onOpenShelfDuplicate(this.bookKey(item)))
            }
          }, (item: Book) => item.id)
        }.width('100%').constraintSize({ maxHeight: 240 })
          .scrollBar(BarState.Off).margin({ top: 8 })
      }
      if (this.book.isLocal) {
        Column() {
          Row() {
            Toggle({ type: ToggleType.Checkbox, isOn: this.deleteSourceChecked })
              .onChange((value: boolean) => this.deleteSourceChecked = value)
            Text(Strings.get('delete_book_file')).fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary)
              .margin({ left: 8 })
          }.width('100%')
          Text('本地只能清理应用内的导入副本，用户选择的原始文件应用无权删除。')
            .fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary)
            .width('100%').margin({ top: 2, left: 30 })
        }.width('100%').margin({ top: 12 })
      }
      Row() {
        Text('取消').fontSize(LABEL_LARGE).fontColor('#C5C7D0').textAlign(TextAlign.Center)
          .layoutWeight(1).padding({ top: 12, bottom: 12 }).backgroundColor('#2A2B33').borderRadius(14)
          .onClick(() => this.deleteSheetVisible = false)
        Text('删除').fontSize(LABEL_LARGE).fontColor('#101116').textAlign(TextAlign.Center)
          .layoutWeight(1).padding({ top: 12, bottom: 12 }).backgroundColor('#B9C6FF').borderRadius(14)
          .margin({ left: 10 }).onClick(() => {
            this.deleteSheetVisible = false;
            this.onRemoveFromShelf(this.deleteSourceChecked);
          })
      }.width('100%').margin({ top: 16 })
    }.width('100%').padding({ left: 20, right: 20, top: 8, bottom: 24 })
  }

  /**
   * 批8（:369）：同名冲突面板（共存 / 迁移）。
   *
   * 语义照上游 `ResolveBookshelfConflictUseCase.kt` 的文件头注释：
   * - 共存：两个副本都留架，阅读会话按各自 bookUrl 记账，**只搬元信息、不搬阅读记录**；
   * - 迁移：等价换源，旧书删除、阅读会话整体平移（平移不是累加）。
   * 落库在 Index（`resolveShelfConflictCoexist` / `resolveShelfConflictMigrate`），这里只做选择。
   */
  @Builder
  private ConflictSheet() {
    Column() {
      Text('发现同名书').fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium).fontColor('#ECEEF2')
        .width('100%').margin({ bottom: 8 })
      Text(`书架里已有 ${this.conflictCandidates().length} 本同名书：${this.book.title}`)
        .fontSize(TITLE_SMALL).lineHeight(TITLE_SMALL_LINE_HEIGHT).fontColor('#AEB0BA').width('100%')
      Text('共存＝两本都留在书架，只同步封面等元信息，阅读进度互不影响；'
        + '迁移＝用当前书源替换原书，原书的阅读进度整体搬到新书。')
        .fontSize(LABEL_MEDIUM).lineHeight(TITLE_SMALL_LINE_HEIGHT)
        .fontColor(this.themeColorTextTertiary).width('100%').margin({ top: 8 })
      ForEach(this.conflictCandidates(), (item: Book) => {
        Column() {
          Text(item.title).fontSize(TITLE_SMALL).fontColor('#ECEEF2').width('100%')
          Text(`${item.author.length > 0 ? item.author : '作者未知'} · ${item.originName ?? Strings.get('local')} · `
            + `已读 ${(item.chapterIndex ?? 0) + 1} 章`)
            .fontSize(LABEL_MEDIUM).fontColor('#AEB0BA').width('100%').margin({ top: 2 })
          Row() {
            Text(Strings.get('bookshelf_conflict_coexist')).fontSize(LABEL_LARGE).fontColor('#D0D2DB').textAlign(TextAlign.Center)
              .layoutWeight(1).padding({ top: 10, bottom: 10 }).backgroundColor('#2A2B33').borderRadius(12)
              .onClick(() => this.applyShelfConflictChoice(this.bookKey(item), 'coexist'))
            Text('迁移进度').fontSize(LABEL_LARGE).fontColor('#101116').textAlign(TextAlign.Center)
              .layoutWeight(1).padding({ top: 10, bottom: 10 }).backgroundColor('#B9C6FF').borderRadius(12)
              .margin({ left: 10 }).onClick(() => this.applyShelfConflictChoice(this.bookKey(item), 'migrate'))
          }.width('100%').margin({ top: 8 })
        }.width('100%').padding(12).borderRadius(cardRadiusOf(this.themeCardOverride, this.themeCardRadius, 14)).backgroundColor('#1B1C24')
          .margin({ top: 10 })
      }, (item: Book) => item.id)
      Text('取消').fontSize(LABEL_LARGE).fontColor('#C5C7D0').textAlign(TextAlign.Center)
        .width('100%').padding({ top: 12, bottom: 12 }).backgroundColor('#2A2B33').borderRadius(14)
        .margin({ top: 16 }).onClick(() => this.conflictSheetVisible = false)
    }.width('100%').padding({ left: 20, right: 20, top: 8, bottom: 24 })
  }

  /**
   * 批8（:1154）+ H-5：长按书架卡进入的分组选择面板。
   *
   * 上游 `BookInfoScreen.kt:532` 用的是 `GroupSelectSheet`（多选，位掩码加减）；
   * 本地早期版本落的是单选列表，H-5 起改由公共组件 `GroupSelectSheet` 承载，
   * 与书架管理页、书架页共用同一份实现。
   */
  @Builder
  private GroupSheet() {
    GroupSelectSheet({
      groups: this.groups,
      currentGroupNames: this.book.groupNames ?? [],
      books: this.books,
      onConfirm: (groupNames: string[]) => {
        this.groupSheetVisible = false;
        // 必须传 bookKey（contentPath/原路径）而不是 book.id：仓储侧 `setBooksGroups`
        // 的 SQL 是 `WHERE bookUrl = ?`，bookUrl 列存的是完整路径；book.id 是去掉后缀的
        // 文件名派生值，两者永远匹配不上，UPDATE 会静默影响 0 行（勾选重开就丢）。
        // 书架页同一条通道传的也是 bookKey（BookshelfPage.ets:1097 bookKey）。
        this.onSetBooksGroups([this.bookKey(this.book)], groupNames);
      },
      onCancel: () => { this.groupSheetVisible = false; },
      onMessage: (message: string) => this.onUnavailableAction(message),
      onChooseGroupCover: (groupId: number) => this.onChooseGroupCover(groupId),
      onChooseGroupCoverDraft: () => this.onChooseGroupCoverDraft(),
      onApplyTagGroupRules: () => this.onApplyTagGroupRules(),
      onReloadGroups: () => this.onReloadGroups()
    })
  }

  /** 书名长按菜单（:296）：搜索书名 + 展开/收起。 */
  @Builder
  private TitleMenu() {
    Menu() {
      MenuItem({ content: '搜索书名' }).height(48).onClick(() => this.searchByTitleLong())
      MenuItem({ content: this.titleExpanded ? '收起' : Strings.get('expand') }).height(48)
        .onClick(() => this.titleExpanded = !this.titleExpanded)
    }.backgroundColor('#17181E').fontColor('#F1F2F6').radius(20)
  }

  /** 封面全屏预览（:301）：点任意处关闭。 */

  /**
   * H3-3/H3-4：封面大图对话框。
   *
   * 上游 `BookInfoScreen.kt:2084-2109` 是 `AppAlertDialog(title = img_cover「封面」,
   * confirmText = "保存到相册", dismissText = cancel)`，内容为图片
   * （`heightIn(max = 420.dp).fillMaxWidth(0.6f)`）。本地没有通用 AlertDialog 组件，
   * 按本页既有约定自绘一层对话框浮层：卡片 + 标题 + 图片 + 底部「取消 / 保存到相册」。
   * 保存按钮用安全控件 SaveButton（免 WRITE_IMAGEVIDEO 权限），与阅读页一致。
   */
  @Builder
  private PhotoPreview() {
    Stack({ alignContent: Alignment.Center }) {
      // 遮罩：点空白关闭（上游 onDismissRequest 即取消）。
      Column().width('100%').height('100%').backgroundColor('#99000000')
        .onClick(() => { this.photoPreviewVisible = false; this.photoPreviewFailed = false; })
      Column() {
        Text(Strings.get('img_cover')).fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary).width('100%')
          .padding({ left: 4, right: 4, bottom: 12 })
        Image(this.photoPreviewSource())
          .objectFit(ImageFit.Contain)
          .constraintSize({ maxHeight: 420 })
          .width('100%')
          // 加载失败兜底到打包内置图，对齐上游 `PhotoDialog.kt:71` 的 `.error(BookCover.defaultDrawable)`
          // 与 `BookCover.kt:65-78`（相册为空时取 `R.drawable.image_cover_default`）。
          .onError(() => { this.photoPreviewFailed = true; })
        if (this.photoPreviewFailed) {
          Image($r('app.media.image_cover_default'))
            .objectFit(ImageFit.Contain).width('100%')
            .constraintSize({ maxHeight: 420 })
            .hitTestBehavior(HitTestMode.None)
        }
        Row() {
          Text('取消').fontSize(LABEL_LARGE).fontColor(this.themeColorTextSecondary)
            .height(40).padding({ left: 12, right: 12 })
            .onClick(() => { this.photoPreviewVisible = false; this.photoPreviewFailed = false; })
          Blank()
          // 安全控件免权限，写法同 `pages/ReaderPage.ets` 的阅读页图片保存。
          SaveButton({
            icon: SaveIconStyle.FULL_FILLED,
            text: SaveDescription.SAVE_IMAGE,
            buttonType: ButtonType.Capsule
          })
            .onClick(async (event: ClickEvent, result: SaveButtonOnClickResult) => {
              if (result === SaveButtonOnClickResult.SUCCESS) {
                await this.saveCoverToGallery();
              } else {
                this.onUnavailableAction('未获得保存权限');
              }
            })
        }.width('100%').margin({ top: 16 })
      }
      .width('86%').constraintSize({ maxWidth: 360 })
      .padding(18).borderRadius(22)
      .backgroundColor(this.themeColorSurfaceSecondary)
      .onClick(() => {})
    }.width('100%').height('100%').zIndex(1002)
  }

  /**
   * H3-4：把当前封面存到相册。
   *
   * 上游 `BookInfoViewModel.saveCoverToGallery(path)` 走 Coil 取 bitmap 再 `ImageSaveUtils.saveImageToGallery`；
   * 本地没有 Coil，用 `image.createImageSource` 读像素再打包 JPEG，写入走
   * `photoAccessHelper.createAsset`（写法同 `pages/ReaderPage.ets:2331-2364`）。
   * 网络封面 `image.createImageSource` 读不了 http，所以先用 rcp 下到 cacheDir。
   */
  private async saveCoverToGallery(): Promise<void> {
    const source = this.photoPreviewSource();
    if (typeof source !== 'string' || source.length === 0) {
      this.onUnavailableAction('没有可保存的封面');
      return;
    }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.onUnavailableAction('保存失败：无法访问本地存储');
      return;
    }
    this.isBusy = true;
    let localUri: string = source;
    let downloaded: string = '';
    let imageSource: image.ImageSource | undefined = undefined;
    let pixelMap: image.PixelMap | undefined = undefined;
    let packer: image.ImagePacker | undefined = undefined;
    try {
      if (source.startsWith('http://') || source.startsWith('https://')) {
        downloaded = `${context.cacheDir}/cover_${Date.now()}.img`;
        // 走全局客户端（批10 Q-1），不另建会话：封面的连接池与超时跟全站一致。
        const response = await HttpClient.downloadToFile(source, downloaded);
        if (response.statusCode < 200 || response.statusCode >= 300) {
          this.onUnavailableAction(`保存失败：下载封面出错（HTTP ${response.statusCode}）`);
          return;
        }
        localUri = downloaded;
      }
      imageSource = image.createImageSource(localUri);
      if (imageSource === undefined) {
        this.onUnavailableAction('保存失败：无法读取图片');
        return;
      }
      pixelMap = await imageSource.createPixelMap();
      if (pixelMap === undefined) {
        this.onUnavailableAction('保存失败：无法解码图片');
        return;
      }
      packer = image.createImagePacker();
      const options: image.PackingOption = { format: 'image/jpeg', quality: 100 };
      const packed = await packer.packToData(pixelMap, options);
      if (packed === undefined) {
        this.onUnavailableAction('保存失败：无法编码图片');
        return;
      }
      const bytes = new Uint8Array(packed);
      const helper = photoAccessHelper.getPhotoAccessHelper(context);
      const assetUri = await helper.createAsset(photoAccessHelper.PhotoType.IMAGE, 'jpg',
        { title: 'Cover_' + Date.now() });
      const file = fileIo.openSync(assetUri, fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
      try {
        fileIo.writeSync(file.fd, bytes.buffer);
      } finally {
        fileIo.closeSync(file);
      }
      // 上游成功文案是「保存成功」。
      this.onUnavailableAction(Strings.get('save_success'));
    } catch (error) {
      this.onUnavailableAction('保存出错：' + JSON.stringify(error));
    } finally {
      if (packer !== undefined) { await packer.release(); }
      if (pixelMap !== undefined) { await pixelMap.release(); }
      if (imageSource !== undefined) { imageSource.release(); }
      if (downloaded.length > 0) {
        try { fileIo.unlinkSync(downloaded); } catch (_) {}
      }
      this.isBusy = false;
    }
  }

  /**
   * H3-5：全屏忙碌指示器。
   * 上游 `BookInfoScreen.kt:2111-2119` 是 `AppAlertDialog(show = state.isBusy, onDismissRequest = {})`
   * 包一个居中的 `AppCircularProgressIndicator()`——点遮罩不关。
   */
  @Builder
  private BusyOverlay() {
    Stack({ alignContent: Alignment.Center }) {
      Column().width('100%').height('100%').backgroundColor('#99000000')
      LoadingProgress().width(48).height(48).color('#FFFFFF')
    }.width('100%').height('100%').zIndex(1003)
  }

  /**
   * H3-1：编辑备注对话框。
   *
   * 上游 `BookInfoScreen.kt:2049-2065`：`AppAlertDialog(title = edit_remark「编辑备注」,
   * content = AppTextField(label = book_remark「书籍备注」), confirmText = ok, dismissText = cancel)`。
   * 确认后走 `BookInfoIntent.UpdateRemark(remarkText)` → 落库；本地复用 `onSaveMetadata`
   * （其余字段原样回传，只换 remark）。
   */
  @Builder
  private RemarkDialog() {
    Stack({ alignContent: Alignment.Center }) {
      Column().width('100%').height('100%').backgroundColor('#99000000')
        .onClick(() => this.remarkDialogVisible = false)
      Column() {
        Text(Strings.get('edit_remark')).fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary).width('100%')
        Text(Strings.get('book_remark')).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextSecondary)
          .width('100%').margin({ top: 12, bottom: 4 })
        TextInput({ text: this.remarkDraft, placeholder: '' })
          .height(44).fontSize(BODY_MEDIUM).width('100%')
          .onChange((value: string) => { this.remarkDraft = value; })
        Row() {
          Text('取消').fontSize(LABEL_LARGE).fontColor(this.themeColorTextSecondary)
            .height(40).padding({ left: 12, right: 12 })
            .onClick(() => this.remarkDialogVisible = false)
          Blank()
          Text(Strings.get('dialog_confirm')).fontSize(LABEL_LARGE).fontColor(this.themeColorAccent)
            .height(40).padding({ left: 12, right: 12 })
            .onClick(() => { void this.submitRemark(); })
        }.width('100%').margin({ top: 16 })
      }
      .width('86%').constraintSize({ maxWidth: 360 })
      .padding(18).borderRadius(22)
      .backgroundColor(this.themeColorSurfaceSecondary)
      .onClick(() => {})
    }.width('100%').height('100%').zIndex(1004)
  }

  /** H3-1：提交备注，其余元数据原样回传（上游只改 remark）。 */
  private async submitRemark(): Promise<void> {
    this.isBusy = true;
    // 第九表 J-7：简介这里必须回传「显示简介」（`customIntro` 优先）。
    // `saveBookMetadata` 拿它和 `description` 原值比：相等就清掉 `customIntro`。
    // 若这里传 `description` 原值，而用户之前改写过简介，比较会判成「没改」，
    // 把用户的自定义简介顺手清空——只改备注却丢了简介。
    const ok = await this.onSaveMetadata(
      this.book.title, this.book.author, this.book.category,
      displayIntroOf(this.book), this.remarkDraft,
      this.book.customTag ?? '', this.book.groupNames ?? [],
      this.book.bookType ?? 'text', this.book.fixedType === true);
    this.isBusy = false;
    if (ok) {
      this.remarkDialogVisible = false;
    }
  }

  /** 全屏预览的图源：先自定义封面，再书籍封面；都空时直接用内置默认封面。 */
  private photoPreviewSource(): string | Resource {
    const display = displayCoverOf(this.book);
    if (display !== undefined && display.length > 0) { return display; }
    return $r('app.media.image_cover_default');
  }

  /**
   * 溢出菜单的项。
   *
   * 顺序照上游 `BookInfoScreen.kt:1034-1143` 的 `BookInfoOverflowMenu`，19 项一项不落：
   * custom_button → edit → refresh → read_record → book_disable_read_record →
   * re_sync_webdav → upload_to_remote → login → set_source_variable → set_book_variable →
   * copy_book_url → copy_toc_url → to_top → allow_update → split_long_chapter →
   * delete_alert → clear_cache → log → private。
   *
   * **上游的显示条件在本地一律不判**：上游这些项各自挂着 `bookSourceUi != null`、
   * `hasLogin`、`isLocal == false` 之类的前置条件。本地书目以本地书为主，按条件判会大面积不显示；
   * 书源体系在批 8 之后已接入（`bookSource/` 目录、`openSourceLogin()` / `openSourceEdit()`
   * 都已接上），但在线书的这些前置条件仍不全具备。按用户要求「哪怕不做实际功能也要把所有按钮
   * 做出来」，这里全部列出，未接入的项在 `onOverflowSelect` 里提示「未接入」。
   */
  private overflowItems(): UiMenuItem[] {
    const items: UiMenuItem[] = [
      { key: 'custom_button', title: Strings.get('custom_button') },
      { key: 'edit', title: Strings.get('edit') },
      { key: 'refresh', title: Strings.get('refresh') },
      { key: 'read_record', title: Strings.get('read_record') },
      {
        key: 'book_disable_read_record',
        title: Strings.get('book_disable_read_record'),
        selected: this.book.disableReadRecord === true
      },
      { key: 're_sync_webdav', title: Strings.get('re_sync_webdav') },
      { key: 'upload_to_remote', title: Strings.get('upload_to_remote') },
      { key: 'login', title: Strings.get('login') },
      { key: 'set_source_variable', title: Strings.get('set_source_variable') },
      { key: 'set_book_variable', title: Strings.get('set_book_variable') },
      { key: 'copy_book_url', title: Strings.get('copy_book_url') },
      { key: 'copy_toc_url', title: Strings.get('copy_toc_url') },
      { key: 'to_top', title: Strings.get('to_top') },
      // 允许更新：选中态对齐上游 isSelected = book.canUpdate（缺省视为 true）。
      { key: 'allow_update', title: '允许更新', selected: this.book.canUpdate !== false },
      // 拆分超长章节：勾选态对齐上游 `isSelected = book.splitLongChapter`（缺省 true），
      // 只在本地 TXT 上出现（上游 BookInfoScreen.kt:1115-1120 判 isLocal + text 类型）。
      {
        key: 'split_long_chapter',
        title: '拆分超长章节',
        selected: this.book.splitLongChapter !== false
      },
      { key: 'delete_alert', title: Strings.get('delete_alert'), selected: this.deleteAlertEnabled },
      { key: 'clear_cache', title: Strings.get('clear_cache') },
      { key: 'log', title: Strings.get('log') },
      {
        key: 'private',
        title: this.book.isPrivate === true ? '取消私密标记' : '标记为私密',
        selected: this.book.isPrivate === true
      }
    ];
    // D2-14：允许更新只对在线书籍开放（上游 `BookInfoScreen.kt:1107-1112`
    // `if (book?.isLocal == false)`）。本地 `isLocal` 未置位时按在线书处理，
    // 与上游「非本地才显示」同口径。
    return items.filter((item: UiMenuItem) => {
      if (item.key === 'allow_update') { return this.book.isLocal !== true; }
      return true;
    });
  }

  /** 点溢出菜单某一项。关闭在回调里做，面板自己不关自己。 */
  private onOverflowSelect(key: string): void {
    this.overflowVisible = false;
    if (key === 'edit') {
      this.onOpenEditPage();
    } else if (key === 'refresh') {
      this.onRefreshBookInfo(this.book);
    } else if (key === 'read_record') {
      this.openReadRecordPanel();
    } else if (key === 'book_disable_read_record') {
      this.onToggleDisableReadRecord(this.book, !(this.book.disableReadRecord === true));
    } else if (key === 'copy_book_url') {
      this.copyBookUrl();
    } else if (key === 'copy_toc_url') {
      this.copyTocUrl();
    } else if (key === 'login') {
      this.openSourceLogin();
    } else if (key === 'set_source_variable') {
      this.openSourceVariableSheet().catch((_error: Error) => {});
    } else if (key === 'set_book_variable') {
      this.openBookVariableSheet();
    } else if (key === 'upload_to_remote') {
      this.uploadBook();
    } else if (key === 're_sync_webdav') {
      // BOOKSHELF.md L279：上游 `BookInfoViewModel.kt:1589 BookInfoMenuAction.SyncRemote -> syncFromRemote()`，
      // 只在 book.isLocal 时跑（`BookInfoViewModel.kt:792`），由宿主完成「下载 → 重导入 → 换记录」。
      this.onSyncFromRemote(this.book);
    } else if (key === 'allow_update') {
      this.onToggleCanUpdate(this.book.canUpdate === false);
    } else if (key === 'to_top') {
      this.onTopBook();
    } else if (key === 'split_long_chapter') {
      this.onToggleSplitLongChapter();
    } else if (key === 'delete_alert') {
      this.onToggleDeleteAlert();
    } else if (key === 'clear_cache') {
      this.clearBookCache();
    } else if (key === 'log') {
      this.openLogSheet();
    } else if (key === 'private') {
      this.onSetPrivate(this.book, this.book.isPrivate !== true);
    } else if (key === 'custom_button') {
      // 批10（:554）书源自定义按钮。上游 `BookInfoScreen.kt:1042-1045` 只在
      // `bookSourceUi.hasCustomButton` 为真时列出该项，点击走
      // `BookInfoMenuAction.CustomButton -> RunSourceCallback(CLICK_CUSTOM_BUTTON, action = None)`
      // （`BookInfoViewModel.kt:1560-1568`），最终由 `SourceCallBack.callBackBtn` 跑
      // `ruleContent.callBackJs`；`action = None` 表示**没有默认动作**，脚本没处理就什么都不做。
      // 本地按同一口径执行：书源没开 eventListener / 没配 callBackJs 时静默（上游即如此）。
      this.runCustomButton();
    } else {
      // 其余项按仓库约定仍然列出来，点了给一句「未接入」，不留死按钮。
      this.onUnavailableAction(`${this.overflowTitleOf(key)} 未接入`);
    }
  }

  /**
   * 书源自定义按钮（对齐上游 `BookInfoMenuAction.CustomButton`）。
   *
   * 上游链路：`BookInfoViewModel.kt:1560-1568` 发
   * `RunSourceCallback(event = CLICK_CUSTOM_BUTTON, action = BookInfoCallbackAction.None)`
   * → `BookInfoRouteScreen.kt:266-303 runSourceCallback` → `SourceCallBack.callBackBtn`：
   * 书源为空 / 没开 `eventListener` / 没配 `callBackJs` 时调 `noCall`，而 `action = None`
   * 的 `noCall` 分支就是 `Unit` —— **什么都不做**；脚本返回真值也跳过 `noCall`；
   * 只有脚本抛错才 `AppLog.put` 记一条。
   *
   * 所以本地不弹「未接入」这种假提示：没配脚本就静默，配了就真跑，跑完把
   * `java.*` 的宿主动作落地（见 `applyButtonOutcome`）。
   */
  private runCustomButton(): void {
    const sourceUrl = this.bookSourceUrl.length > 0 ? this.bookSourceUrl : (this.book.origin ?? '');
    if (sourceUrl.length === 0 || sourceUrl === 'loc_book') {
      // 上游 `source == null` 时同样走 `noCall`，`action = None` 下无动作。本地给一句提示，
      // 否则用户点了没反应会以为按钮坏了（本地书占多数，这是有意的可感知差异）。
      this.onUnavailableAction('这本书没有关联书源，自定义按钮没有脚本可执行');
      return;
    }
    this.isBusy = true;
    BookSourceCallback.callBackBtn(CALLBACK_EVENT_CLICK_CUSTOM_BUTTON, sourceUrl, this.book, undefined)
      .then((outcome: BookSourceButtonOutcome) => {
        this.isBusy = false;
        // 上游 `action = None`：脚本没处理（handled=false）时也没有默认动作，
        // 只有真跑出了宿主动作才落地；两边都为空就保持安静，与上游一致。
        if (!outcome.ok) {
          if (outcome.error.length > 0) {
            this.onUnavailableAction(`自定义按钮 click error\n${outcome.error}`);
          }
          return;
        }
        this.applyButtonOutcome(Strings.get('custom_button'), outcome);
      })
      .catch((error: Error) => {
        this.isBusy = false;
        this.onUnavailableAction(`自定义按钮 click error\n${error.message}`);
      });
  }

  /**
   * H2-9 打开「设置源变量」面板。
   *
   * 对齐上游 `BookInfoViewModel.kt:708-760 requestSourceVariableSheet()`：
   * 取书源 sourceJson 里的 `variable`，标题 `set_source_variable`，key = 书源 URL；
   * 说明文案走 `getDisplayVariableComment("源变量，可在js中通过source.getVariable()获取")`
   * ——书源自带 `variableComment` 时优先用它。
   */
  private async openSourceVariableSheet(): Promise<void> {
    const sourceUrl = this.book.origin ?? '';
    if (sourceUrl.length === 0) {
      this.onUnavailableAction('这本书没有关联书源');
      return;
    }
    const matched = appContainer().bookSource.getAll()
      .find((item: BookSource) => item.bookSourceUrl === sourceUrl);
    if (matched === undefined) {
      this.onUnavailableAction('找不到这本书的书源');
      return;
    }
    // 源变量存在 caches 表的 sourceVariable_<key> 键（上游 BaseSource.getVariable，
    // BaseSource.kt:258-263），注释是书源自己的 variableComment 列。
    const context = this.getUIContext().getHostContext();
    const variable = context === undefined ? '' : await CacheManager.getVariable(context, sourceUrl);
    const comment = matched.variableComment ?? '';
    this.variableSheetTitle = Strings.get('set_source_variable');
    this.variableSheetKey = sourceUrl;
    this.variableDraft = variable;
    this.variableComment = comment.length > 0
      ? comment : '源变量，可在js中通过source.getVariable()获取';
    this.variableSheetVisible = true;
  }

  /**
   * H2-9 打开「设置书籍变量」面板。
   *
   * 对齐上游 `requestBookVariableSheet()`：编辑 `book.getCustomVariable()`，
   * 即 books.variable JSON 里的 `custom` 键；标题 `set_book_variable`。
   */
  private openBookVariableSheet(): void {
    let custom = '';
    if (this.book.variable !== undefined && this.book.variable.length > 0) {
      try {
        const parsed = JSON.parse(this.book.variable) as Record<string, Object>;
        const v = parsed['custom'];
        if (typeof v === 'string') { custom = v; }
      } catch (error) { /* 原 JSON 损坏时按空变量处理 */ }
    }
    this.variableSheetTitle = Strings.get('set_book_variable');
    this.variableSheetKey = this.book.id;
    this.variableDraft = custom;
    this.variableComment = '书籍变量，可在js中通过book.getVariable("custom")获取';
    this.variableSheetVisible = true;
  }

  /**
   * H2-9 保存变量。
   *
   * 对齐上游 `BookInfoViewModel.kt setVariable(key, variable)` 的两分支：
   * key 命中书源 URL → 写 `caches` 表的 `sourceVariable_<key>`（上游 `BaseSource.putVariable`）；
   * key 命中当前书 → 写 books.variable 的 custom 键并落库。
   */
  private async saveVariableSheet(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const variable = this.variableDraft;
    const key = this.variableSheetKey;
    const sourceUrl = this.book.origin ?? '';
    this.isBusy = true;
    try {
      if (key === sourceUrl && sourceUrl.length > 0) {
        const found = appContainer().bookSource.getAll()
          .find((item: BookSource) => item.bookSourceUrl === sourceUrl);
        if (found === undefined) {
          this.onUnavailableAction('找不到这本书的书源');
          return;
        }
        // 上游 `BaseSource.putVariable(variable)`（BaseSource.kt:230-253）：
        // 写 `caches` 表的 `sourceVariable_<key>` 键，不动书源实体。
        await CacheManager.putVariable(context, sourceUrl, variable);
      } else {
        let parsed: Record<string, string | number> = {};
        if (this.book.variable !== undefined && this.book.variable.length > 0) {
          try { parsed = JSON.parse(this.book.variable) as Record<string, string | number>; } catch (error) {
            parsed = {};
          }
        }
        parsed['custom'] = variable;
        const updated: Book = appContainer().book.copyBook(this.book);
        updated.variable = JSON.stringify(parsed);
        await appContainer().book.saveImportedBooks(context, [updated]);
        // 与上游 `BookInfoViewModel.kt:751-760` 的 `saveBook(it)` 一致：落库后立刻把新 variable
        // 交回 Index 同步 selectedBook，否则同一次会话里重开面板读到的还是旧值。
        this.onBookVariableSaved(updated.variable);
      }
      this.variableSheetVisible = false;
      this.onUnavailableAction('变量已保存');
    } catch (error) {
      this.onUnavailableAction(`保存变量失败：${error instanceof Error ? error.message : String(error)}`);
    } finally {
      this.isBusy = false;
    }
  }

  /** 按 key 反查菜单标题，给「未接入」提示用。 */
  private overflowTitleOf(key: string): string {
    const matched = this.overflowItems().find((item: UiMenuItem) => item.key === key);
    return matched === undefined ? key : matched.title;
  }

  /**
   * 拷贝书籍 URL（上游 `copy_book_url`）。
   *
   * 上游取 `book.bookUrl`；本地没有书源 URL，用 `androidOriginalPath`，
   * 再退到 `contentPath`。写剪贴板不需要 PasteButton 授权（读才需要）。
   */
  private copyBookUrl(): void {
    const url = (this.book.androidOriginalPath ?? '').length > 0
      ? (this.book.androidOriginalPath ?? '')
      : (this.book.contentPath ?? '');
    if (url.length === 0) {
      this.onUnavailableAction('这本书没有可拷贝的路径');
      return;
    }
    // 上游 `BookInfoViewModel.kt:1599-1606 CopyBookUrl -> RunSourceCallback(CLICK_COPY_BOOK_URL, CopyText(book.bookUrl))`。
    this.runCallbackThen(CALLBACK_EVENT_CLICK_COPY_BOOK_URL, url, () => {
      const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, url);
      pasteboard.getSystemPasteboard().setData(data).then(() => {
        this.onUnavailableAction('已拷贝书籍路径');
      }).catch(() => {
        this.onUnavailableAction('拷贝失败，剪贴板不可用');
      });
    });
  }

  /**
   * 拷贝目录链接（:288），对齐上游 CopyText(book.tocUrl)。
   * 语义陷阱：本地书的第 9 列被借用成 tocRule（章节正则），readBookRow 里本地书
   * 的 tocUrl 恒为 undefined。所以本地书必须提示「没有目录链接」，绝不能退去复制 tocRule。
   */
  private copyTocUrl(): void {
    const url = this.book.tocUrl ?? '';
    if (url.length === 0) {
      this.onUnavailableAction('本地书籍没有目录链接');
      return;
    }
    // 上游 `BookInfoViewModel.kt:1608-1615 CopyTocUrl -> RunSourceCallback(CLICK_COPY_TOC_URL, CopyText(book.tocUrl))`。
    this.runCallbackThen(CALLBACK_EVENT_CLICK_COPY_TOC_URL, url, () => {
      const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, url);
      pasteboard.getSystemPasteboard().setData(data).then(() => {
        this.onUnavailableAction('已复制目录链接');
      }).catch(() => {
        this.onUnavailableAction('复制失败，剪贴板不可用');
      });
    });
  }

  /**
   * 分享（:273 顶栏）。对齐上游 `utils/ContextExtensions.kt:298-308` 的 `Context.share(text, title)`：
   * `ACTION_SEND` + `EXTRA_SUBJECT` + `EXTRA_TEXT` + `createChooser`，接收方由系统枚举。
   * 鸿蒙对等物是 Share Kit 的 `systemShare.ShareController.show()`（见 `lib/SystemShare.ets`）；
   * 面板弹不出来才降级复制书名与链接并明确提示。
   * 分享内容按上游口径：书名 + 作者 + 书链（在线书 bookUrl，本地书 contentPath）。
   */
  private shareBook(): void {
    // 上游 `BookInfoViewModel.kt:1571-1585 Share -> RunSourceCallback(CLICK_SHARE_BOOK,
    // ShareText(chooserTitle = book.name, text = "${book.bookUrl}#$bookJson"))`：
    // 分享正文是「书籍地址 + # + 整本 book JSON」，接收方（另一台 Legado）能据此直接导入。
    const text = BookSourceCallback.shareTextOf(this.book);
    this.runCallbackThen(CALLBACK_EVENT_CLICK_SHARE_BOOK, text, () => {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext | undefined;
      if (context !== undefined) {
        sharePlainText(context, text, this.book.title).then((shown: boolean) => {
          if (!shown) {
            this.copyShareFallback(text);
          }
        });
        return;
      }
      this.copyShareFallback(text);
    });
  }

  /** 分享降级：系统无分享面板时复制到剪贴板，并明确告知用户（不静默降级）。 */
  private copyShareFallback(text: string): void {
    const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
    pasteboard.getSystemPasteboard().setData(data).then(() => {
      this.onUnavailableAction('已复制书名与链接');
    }).catch(() => {
      this.onUnavailableAction('分享失败，剪贴板不可用');
    });
  }

  /** 登录书源（:283）：本地书没有书源 URL，直接提示；否则把 URL 交给 Index 打开登录页。 */
  private openSourceLogin(): void {
    const sourceUrl = this.book.origin ?? '';
    if (sourceUrl.length === 0 || sourceUrl === 'loc_book') {
      this.onUnavailableAction('本地书籍没有书源，无法登录');
      return;
    }
    this.onOpenSourceLogin(sourceUrl);
  }

  /** 设置书源变量（:285）：变量面板在书源编辑页里，跳过去由用户点「变量」。 */
  private openSourceEdit(): void {
    const sourceUrl = this.book.origin ?? '';
    if (sourceUrl.length === 0 || sourceUrl === 'loc_book') {
      this.onUnavailableAction('本地书籍没有书源变量');
      return;
    }
    this.onOpenSourceEdit(sourceUrl);
  }

  /** 上传书籍（:278）：把唯一正文副本只读复制到 WebDAV，绝不删除或移动它。 */
  private uploadBook(): void {
    const localPath = this.book.contentPath ?? '';
    if (localPath.length === 0) {
      this.onUnavailableAction('本地书籍没有正文文件');
      return;
    }
    const fileName = localPath.substring(localPath.lastIndexOf('/') + 1);
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.onUnavailableAction('上传失败，无法获取应用上下文');
      return;
    }
    WebDavSync.uploadBookToRemote(context, localPath, fileName).then((remoteOrigin: string) => {
      AppLog.put(`[BookInfoPage] 已上传：${fileName} → ${remoteOrigin}`);
      // 上游 `RemoteBookWebDav.kt:77-93 upload(book)` 上传成功后立刻把远端地址写回
      // `book.origin`（`webDavTag + CustomUrl(putUrl).putAttribute("serverID", ...)`）并
      // `book.update()`。没有这一步，这本书的远端地址就丢了，「同步到远端」永远取不到
      // `getRemoteUrl()`。本地由宿主落库并同步 `selectedBook`。
      this.onBookUploaded(remoteOrigin);
      this.onUnavailableAction('已上传：' + fileName);
    }).catch((error: Error) => {
      // 失败路径也要留痕：toast 只活 2 秒，日志面板才是可复核的证据。
      AppLog.put(`[BookInfoPage] 上传失败：${fileName} → ${error.message}`);
      this.onUnavailableAction('上传失败：' + error.message);
    });
  }

  /** 溢出菜单面板：批 1 的卡片式菜单，挂在「更多」按钮的 bindPopup 上。 */
  @Builder
  private OverflowMenuPopup() {
    UiMenuPanel({
      items: this.overflowItems(),
      panelWidth: OVERFLOW_MENU_WIDTH,
      onSelect: (key: string) => this.onOverflowSelect(key)
    })
  }

  /**
   * 溢出菜单「清理缓存」（上游 `BookInfoMenuAction.ClearCache`，`BookInfoScreen.kt:1126-1129`）。
   *
   * 上游清的是 `clearBookCacheUseCase` 管的缓存目录，不动 `bookUrl` 指向的书源正文。
   * 本地 `book.contentPath` 是导入时转出的**唯一正文副本**，删了这本书就读不了了
   * （那是「缓存管理」页 `confirmDeleteCache` 的语义，且有「恢复本地书」兜底），
   * 所以这里只清内存里的章节行与正文缓存，不碰磁盘副本。
   */
  private clearBookCache(): void {
    // 上游 `BookInfoViewModel.kt:1621-1628 ClearCache -> RunSourceCallback(CLICK_CLEAR_CACHE, ClearCache)`。
    this.runCallbackThen(CALLBACK_EVENT_CLICK_CLEAR_CACHE, '', () => {
      appContainer().book.clearChapterCache();
      this.onUnavailableAction('已清理缓存');
    });
  }

  /** 溢出菜单「日志」（上游 `BookInfoMenuAction.ShowLog` → `AppLogSheet`）。 */
  private openLogSheet(): void {
    this.logEntries = AppLog.getAll();
    this.logSheetVisible = true;
  }

  /** I-3：角色枚举 → 中文名，对齐上游 `CharacterEntryCard` 的 `roleDisplayName`。 */
  private characterRoleLabel(role: string): string {
    if (role === BK_ROLE_MALE_LEAD) { return '男主'; }
    if (role === BK_ROLE_FEMALE_LEAD) { return '女主'; }
    if (role === BK_ROLE_MALE_SUPPORTING) { return '男配'; }
    if (role === BK_ROLE_FEMALE_SUPPORTING) { return '女配'; }
    return '';
  }

  /** I-3：`tagsJson` 是 JSON 数组字符串，这里只做展示用拼接（去括号引号，`·` 分隔）。 */
  private characterTagsText(profile: BookCharacterProfile): string {
    const raw = profile.tagsJson ?? '';
    const cleaned = raw.replace(/[\[\]"]/g, ' ').trim();
    if (cleaned.length === 0) { return ''; }
    return cleaned.split(',').map((part: string) => part.trim())
      .filter((part: string) => part.length > 0).join(' · ');
  }

  /** I-1：任一数据非空才渲染人物区，对齐上游 `BookInfoScreen.kt:437-441`。 */
  private hasKnowledgeSection(): boolean {
    return this.characters.length > 0
      || this.knowledgeEntries.length > 0
      || this.recentEvents.length > 0;
  }

  /**
   * I-2：人物区右上四个入口按钮（SmallTonalButton，32vp 高 + 8vp 内边距）。
   * E-6/E-8：上游这四个入口各开一个独立页面（`BookInfoScreen.kt:1469-1482`），
   * 本地由 `Index` 的 `openKnowledgeRoute` 接管，不再叠 sheet。
   */
  @Builder
  private CharacterActionButton(icon: AppGlyphName, label: string, action: () => void) {
    Row() {
      AppGlyph({ name: icon, glyphSize: 18, tint: this.themeColorAccent })
    }.height(32).padding({ left: 8, right: 8 })
      .accessibilityText(label)
      .onClick(() => action())
  }

  /**
   * I-3：人物条目卡。对齐上游 `BookInfoScreen.kt:2241-2322 CharacterEntryCard`：
   * 宽 160dp、`surfaceContainerLow` 底、内边距 10dp、行距 4dp；
   * 36dp 圆头像（`surfaceContainerHighest` 底，无图时人形图标）+ 姓名 labelLarge
   * + 角色 labelSmall/onSurfaceVariant；标签行 labelSmall/onSurfaceVariant 单行。
   */
  @Builder
  private CharacterEntryCard(profile: BookCharacterProfile) {
    Column() {
      Row({ space: 8 }) {
        Stack({ alignContent: Alignment.Center }) {
          if ((profile.avatarUri ?? '').length > 0) {
            Image(profile.avatarUri).width(36).height(36).borderRadius(18)
              .objectFit(ImageFit.Cover)
          } else {
            AppGlyph({ name: 'profile', glyphSize: 18, tint: this.themeColorOnSurfaceVariant })
          }
        }.width(36).height(36).borderRadius(18)
          .backgroundColor(this.themeColorSurfaceContainerHighest)
        Column() {
          Text(profile.name).fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
          if (this.characterRoleLabel(profile.role).length > 0) {
            Text(this.characterRoleLabel(profile.role)).fontSize(LABEL_SMALL)
              .fontColor(this.themeColorOnSurfaceVariant)
              .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
              .width('100%').margin({ top: 1 })
          }
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      }.width('100%').alignItems(VerticalAlign.Center)
      if (this.characterTagsText(profile).length > 0) {
        Text(this.characterTagsText(profile)).fontSize(LABEL_SMALL)
          .fontColor(this.themeColorOnSurfaceVariant)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%').margin({ top: 4 })
      }
    }.width(160).padding(10)
      .borderRadius(cardRadiusOf(this.themeCardOverride, this.themeCardRadius, 12))
      .backgroundColor(this.themeColorSurfaceContainerLow)
      .alignItems(HorizontalAlign.Start)
      .onClick(() => this.onOpenCharacterDetail(profile.id))
  }

  /**
   * I-1/I-2：人物区。对齐上游 `BookInfoScreen.kt:2171-2238 BookInfoCharacters`：
   * 标题固定是 `book_info_knowledge`「知识」（不是「人物」），右侧四个入口按钮，
   * 下方 `LazyRow` 横滑人物卡。
   */
  @Builder
  private BookInfoCharacters() {
    Column() {
      Row() {
        Text(Strings.get('book_info_knowledge')).fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Bold)
          .fontColor(this.themeColorTextPrimary).layoutWeight(1)
        this.CharacterActionButton('list', Strings.get('book_characters'), () => this.onOpenCharacterList())
        this.CharacterActionButton('group', Strings.get('character_network'), () => this.onOpenCharacterNetwork())
        this.CharacterActionButton('book', Strings.get('book_knowledge'), () => this.onOpenKnowledgeList())
        this.CharacterActionButton('profileTimeline', Strings.get('character_events'), () => this.onOpenEventList())
      }.width('100%').padding({ left: 16, right: 16 }).alignItems(VerticalAlign.Center)
      Scroll() {
        Row({ space: 8 }) {
          ForEach(this.characters, (item: BookCharacterProfile) => {
            this.CharacterEntryCard(item)
          }, (item: BookCharacterProfile) => item.id)
        }.align(Alignment.Start)
      }.width('100%').scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off)
        .align(Alignment.Start).padding({ left: 16, right: 16 })
    }.width('100%').padding({ top: 8, bottom: 8 })
      .backgroundColor(this.pageBaseColor()).alignItems(HorizontalAlign.Start)
  }

  /**
   * I-5：知识条目卡。对齐上游 `BookInfoScreen.kt:2374-2399 KnowledgeInfoCard`：
   * 宽 140dp、`surfaceContainerLow` 底、内边距 12dp、行距 4dp；
   * 标题 titleSmall 单行 + 摘要 bodySmall/onSurfaceVariant 两行（空则「暂无内容」）。
   */
  @Builder
  private KnowledgeInfoCard(title: string, summary: string) {
    Column() {
      Text(title).fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary)
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
      Text(summary.length > 0 ? summary : '暂无内容').fontSize(BODY_SMALL)
        .fontColor(this.themeColorOnSurfaceVariant).maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%').margin({ top: 4 })
    }.width(140).padding(12)
      .borderRadius(cardRadiusOf(this.themeCardOverride, this.themeCardRadius, 12))
      .backgroundColor(this.themeColorSurfaceContainerLow)
      .alignItems(HorizontalAlign.Start)
  }

  /**
   * I-4：知识区。对齐上游 `BookInfoScreen.kt:2325-2371 BookInfoKnowledge`：
   * 标题 `book_knowledge`「世界知识」+ 「查看全部」箭头，下方横滑知识卡。
   * 上游此 composable 已定义但**未在 BookInfoScreen 里调用**，本地同样保留不调用。
   */
  @Builder
  private BookInfoKnowledge() {
    Column() {
      Row() {
        Text(Strings.get('book_knowledge')).fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Bold)
          .fontColor(this.themeColorTextPrimary).layoutWeight(1)
        this.CharacterActionButton('arrowForward', Strings.get('view_all'), () => this.onOpenKnowledgeList())
      }.width('100%').padding({ left: 16, right: 16 }).alignItems(VerticalAlign.Center)
      Scroll() {
        Row({ space: 8 }) {
          ForEach(this.knowledgeEntries, (item: BookKnowledgeEntry) => {
            this.KnowledgeInfoCard(item.title, item.content)
          }, (item: BookKnowledgeEntry) => item.id)
        }.align(Alignment.Start)
      }.width('100%').scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off)
        .align(Alignment.Start).padding({ left: 16, right: 16 })
    }.width('100%').padding({ top: 8, bottom: 8 })
      .backgroundColor(this.pageBaseColor()).alignItems(HorizontalAlign.Start)
  }

  /**
   * I-7：事件条目卡。对齐上游 `BookInfoScreen.kt:2454-2479 EventInfoCard`：
   * 宽 160dp、内边距 12dp、行距 4dp，标题 titleSmall 单行 + 正文 bodySmall 两行。
   */
  @Builder
  private EventInfoCard(title: string, content: string) {
    Column() {
      Text(title).fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary)
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
      Text(content.length > 0 ? content : '暂无内容').fontSize(BODY_SMALL)
        .fontColor(this.themeColorOnSurfaceVariant).maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%').margin({ top: 4 })
    }.width(160).padding(12)
      .borderRadius(cardRadiusOf(this.themeCardOverride, this.themeCardRadius, 12))
      .backgroundColor(this.themeColorSurfaceContainerLow)
      .alignItems(HorizontalAlign.Start)
  }

  /** I-7：事件卡标题 = 「人物名 · 章节名」，两段都空时用「事件详情」。 */
  private eventTitleOf(event: BookCharacterEvent): string {
    const name = this.characterNameOf(event.characterId);
    const parts: string[] = [];
    if (name.length > 0) { parts.push(name); }
    if ((event.chapterTitle ?? '').length > 0) { parts.push(event.chapterTitle); }
    return parts.length > 0 ? parts.join(' · ') : Strings.get('event_detail');
  }

  private characterNameOf(characterId: string): string {
    for (let i = 0; i < this.characters.length; i++) {
      if (this.characters[i].id === characterId) { return this.characters[i].name; }
    }
    return '';
  }

  /**
   * I-6：事件区。对齐上游 `BookInfoScreen.kt:2402-2451 BookInfoEvents`：
   * 标题 `plot_events`「事记」+ 「查看全部」箭头，下方横滑事件卡。
   * 上游此 composable 已定义但**未在 BookInfoScreen 里调用**，本地同样保留不调用。
   */
  @Builder
  private BookInfoEvents() {
    Column() {
      Row() {
        Text(Strings.get('character_events')).fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Bold)
          .fontColor(this.themeColorTextPrimary).layoutWeight(1)
        this.CharacterActionButton('arrowForward', Strings.get('view_all'), () => this.onOpenEventList())
      }.width('100%').padding({ left: 16, right: 16 }).alignItems(VerticalAlign.Center)
      Scroll() {
        Row({ space: 8 }) {
          ForEach(this.recentEvents, (item: BookCharacterEvent) => {
            this.EventInfoCard(this.eventTitleOf(item), item.content)
          }, (item: BookCharacterEvent) => item.id)
        }.align(Alignment.Start)
      }.width('100%').scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off)
        .align(Alignment.Start).padding({ left: 16, right: 16 })
    }.width('100%').padding({ top: 8, bottom: 8 })
      .backgroundColor(this.pageBaseColor()).alignItems(HorizontalAlign.Start)
  }

  /**
   * 日志面板：对齐上游 `ui/widget/components/log/AppLogSheet.kt`（137 行）。
   * - 标题 `log`「日志」+ endAction 清空（`deleteSweep`）；
   * - 空态 `no_logs`「暂无日志」；
   * - 行 = 时间（labelMedium/outline）+ 正文（bodyMedium/onSurface，maxLines 2），整行可点；
   * - H-5：点行后弹 `LogDetailSheet`（上游 `LogDetailSheet.kt`：`AppAlertDialog` +
   *   `heightIn(max=400.dp)` 竖向滚动 + `bodySmall` 全文 + 确认键 `android.R.string.ok`）。
   */
  @Builder
  private LogSheet() {
    Stack({ alignContent: Alignment.Center }) {
      Column() {
        Row() {
          Text(Strings.get('log')).fontSize(TITLE_LARGE).fontWeight(FontWeight.Bold)
            .fontColor(this.themeColorTextPrimary)
          Blank()
          AppGlyph({ name: 'deleteSweep', glyphSize: 18, tint: this.themeColorAccent })
            // 上游 `AppLogSheet.kt:54-58`：清空键取 `R.string.clear`。
            .accessibilityText(Strings.get('clear'))
            .onClick(() => { AppLog.clear(); this.logEntries = []; })
        }.width('100%').padding({ left: 16, right: 16, top: 18, bottom: 12 })
        if (this.logEntries.length === 0) {
          Column() {
            Text(Strings.get('no_logs')).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
          }.layoutWeight(1).width('100%').justifyContent(FlexAlign.Center)
        } else {
          List() {
            ForEach(this.logEntries, (entry: AppLogEntry) => {
              ListItem() {
                // 上游 AppLogSheet.kt:115-135：时间行 labelMedium/outline，正文 bodyMedium/onSurface。
                Column() {
                  Text(AppLog.formatTime(entry.timestamp)).fontSize(LABEL_MEDIUM)
                    .fontColor(this.themeColorTextTertiary).width('100%')
                  Text(entry.content()).fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary)
                    .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
                    .width('100%').margin({ top: 4 })
                }.width('100%').alignItems(HorizontalAlign.Start)
              }.padding({ left: 16, right: 16, top: 12, bottom: 12 })
                .onClick(() => this.logDetailText = entry.content())
            }, (entry: AppLogEntry) => `${entry.timestamp}:${entry.message.length}`)
          }.layoutWeight(1).width('100%').scrollBar(BarState.Off)
        }
      }.width('100%').height('100%').backgroundColor('#17181E')
      if (this.logDetailText.length > 0) {
        Column() {
          Text('Log').fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium)
            .fontColor(this.themeColorTextPrimary).width('100%')
          Scroll() {
            Text(this.logDetailText).fontSize(BODY_SMALL)
              .fontColor(this.themeColorTextPrimary).width('100%')
              .copyOption(CopyOptions.LocalDevice)
          }.width('100%').constraintSize({ maxHeight: 400 }).margin({ top: 12 })
          Row() {
            Text('确认').fontSize(LABEL_LARGE).fontColor('#101116').textAlign(TextAlign.Center)
              .layoutWeight(1).padding({ top: 12, bottom: 12 })
              .backgroundColor('#B9C6FF').borderRadius(14)
              .onClick(() => this.logDetailText = '')
          }.width('100%').margin({ top: 16 })
        }.width('86%').constraintSize({ maxWidth: 360 }).padding(18)
          .backgroundColor(this.themeColorSurfaceElevated).borderRadius(16)
      }
    }.width('100%').height('100%')
  }

  build() {
    Column() {
      // KI-REL8：私密书未解锁时整页脱敏，连 FAB 与顶栏动作都不画
      // （上游 BookInfoScreen.kt:352-374 Crossfade 的 locked 分支）。
      if (this.isBookLocked()) {
        this.LockedContent()
      } else {
      // 内容层 + FAB 层：FAB 浮在内容右下角（上游 floatingActionButton），不占布局高度。
      Stack({ alignContent: Alignment.BottomEnd }) {
      Stack({ alignContent: Alignment.TopStart }) {
      if (this.backdropStyle().showCover && this.coverSourceUri().length > 0) {
        // 上游 BookInfoScreen.kt:965-989 的封面层不设 opacity，也不做淡入：整层靠 Crossfade
        // 换状态（书名/作者/封面/来源任一变化才重放），封面本身始终满不透明。
        // 本地原来挂 opacity 0→0.45 的 animateTo，等于把背景永远压掉一半，这里去掉。
        // 图片来源走 coverSourceUri()：默认封面档是相册里按 seed 选中的那张，不是 book.coverUri。
        Image(this.coverSourceUri()).width('100%').height(480).objectFit(ImageFit.Cover)
          .blur(this.backdropStyle().blurCover ? 24 : 0)
      }
      if (this.backdropStyle().applySeedOverlay && this.seedOverlayColor().length > 0) {
        // 上游 :991-997 是 `Modifier.fillMaxSize()`：叠层铺满整屏，不是只盖住封面的 480。
        Column().width('100%').height('100%').backgroundColor(this.seedOverlayColor())
      }
      // 第三层：固定竖向渐变，上游 BookInfoBackdrop（BookInfoScreen.kt:927-1023）的
      // Brush.verticalGradient(colorStops = 0f 透明 / 0.20f seed 0.10 / 0.40f seed 0.18 /
      // 0.60f surface 0.85 / 0.80f surface / 1f surface)。本地原本缺这一层，所以背景
      // 从封面图直接切到页面底色，滚到底是一圈硬边界。
      Column()
        .width('100%')
        .height('100%')
        .linearGradient({
          angle: 180,
          colors: [
            ['#00000000', 0.0],
            [this.seedGradientColor(0.10), 0.20],
            [this.midGradientColor(), 0.40],
            [this.surfaceAlphaColor(0.85), 0.60],
            [this.pageBaseColor(), 0.80],
            [this.pageBaseColor(), 1.0]
          ]
        })
        .hitTestBehavior(HitTestMode.None)
      Scroll(this.infoScroller) {
        Column() {
          Stack() {
            Column() {
            // 顶栏占位：66 = 56（顶栏）+ 10（原视觉留白）。打开全屏布局后还要让出状态栏那一段。
            Blank().height(66 + this.appTopInset)

            Row() {
              // 封面：点击换封面、长按看大图（:301）。容器在调用处包，BookCover 内部加
              // onClick 会吞掉书架整卡的点击。
              Stack({ alignContent: Alignment.Center }) {
                BookCover({ book: this.book, displayWidth: 112, coverSettings: this.coverSettings, applyAspectRatio: true, clampAspectHeight: true })
              }
                // 长按与短按必须互斥：onClick 与 gesture 并存时长按会顺带触发点击，
                // 实测表现为长按打开换封面选择器。用 Exclusive 手势组，长按优先。
                .gesture(
                  GestureGroup(GestureMode.Exclusive,
                    // 上游 `BookInfoScreen.kt:433-435`：单击开「封面换源」面板，长按才是大图预览。
                    LongPressGesture({ duration: 500 }).onAction(() => this.openPhotoPreview()),
                    TapGesture({ count: 1 }).onAction(() => this.openCoverSheet())
                  )
                )
                // 上游 `BookInfoScreen.kt:1164`：`coverDescription = stringResource(R.string.a11y_book_cover_actions, book.name)`，
                // 文案是「《%1$s》的封面，点击更换封面，长按预览」，与本地单击换源、长按预览一致。
                .accessibilityText(Strings.format('a11y_book_cover_actions', [this.book.title]))
              Column() {
                // 书名：点击进搜索、长按弹「搜索书名 / 展开收起」（:296）。
                Text(this.book.title).fontSize(HEADLINE_SMALL).fontWeight(FontWeight.Bold).fontColor('#F1F2F6')
                  .maxLines(this.titleExpanded ? 999 : 2).textOverflow({ overflow: TextOverflow.Ellipsis })
                  .onClick(() => this.searchByTitle())
                  .bindContextMenu(this.TitleMenu, ResponseType.LongPress,
                    { placement: Placement.BottomLeft })
                // 作者：点击进作者搜索（:297）。上游长按走另一分支，本地不做长按。
                // 上游 `BookInfoScreen.kt:1326` 传的是 `book.realAuthor`（= `getRealAuthor()`，
                // `data/entities/Book.kt:179`），即先按 `AppPattern.authorRegex`
                // （`constant/AppPattern.kt:36` `^\\s*作\\s*者[:：\\s]+|\\s+著`）剥掉「作者：」前缀
                // 与「 著」后缀；`author_show = %s`（zh-rCN strings.xml:249）本身没有字面前缀。
                // 原来直接显示 `book.author` 原值，「作者：张三 著」会整串露出来。
                Text(realAuthorOf(this.book.author).length > 0 ? realAuthorOf(this.book.author) : '作者未知')
                  .fontSize(BODY_LARGE).fontColor('#D0D2DB').margin({ top: 8 })
                  // 上游 `BookInfoScreen.kt:1326-1332` 是 `combinedClickable(onClick = onAuthorClick(false),
                  // onLongClick = onAuthorClick(true))`：短按发 `clickAuthor`、长按发 `longClickAuthor`，
                  // 两者都带 `Search(book.author)` 作为默认动作。本地用 Exclusive 手势组保证二者互斥
                  // （onClick 与 LongPressGesture 并存时长按会顺带触发点击，封面那处已踩过）。
                  .gesture(
                    GestureGroup(GestureMode.Exclusive,
                      LongPressGesture({ duration: 500 }).onAction(() => this.searchByAuthorLong()),
                      TapGesture({ count: 1 }).onAction(() => this.searchByAuthor())
                    )
                  )
                // 来源行：上游 `BookInfoScreen.kt:1334-1339` 只有一行
                // `origin_show`（`%s` = book.originName），没有「本地书籍 / 本地文件」这种
                // 状态前缀。本地原来拆成 statusLabel + ' · ' + sourceLabel 两段，
                // 用户在详情页看到的是「本地书籍 · 本地文件」，与上游不符，这里只留名字。
                Text(this.originNameLabel()).fontSize(LABEL_MEDIUM).fontColor(this.themeColorPrimary)
                  .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                  .margin({ top: 8 })
                  .onClick(() => this.onOriginClick())
                // 高亮标签行（:299）：在作者/来源行之后、普通标签行之前。
                if (this.highlightedTags.length > 0) {
                  Row() {
                    ForEach(this.highlightedTags, (item: HighlightedTag, index: number) => {
                      if (index > 0) {
                        Divider().vertical(true).height(18).strokeWidth(0.5).color('#6A6D77')
                          .margin({ left: 6, right: 6 })
                      }
                      Column() {
                        Text(item.title).fontSize(BODY_SMALL).fontColor('#E8C56B').maxLines(1)
                          .textOverflow({ overflow: TextOverflow.Ellipsis })
                        Text(item.matchedLabels.join('、')).fontSize(LABEL_SMALL).fontColor('#A99258')
                          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
                    }, (item: HighlightedTag, index: number) => `${index}-${item.title}`)
                  }.width('100%').margin({ top: 8 })
                }
              }.layoutWeight(1).alignItems(HorizontalAlign.Start).margin({ left: 16 })
            }.width('100%').alignItems(VerticalAlign.Center).padding({ left: 16, right: 16, top: 16, bottom: 8 })

            // 标签行拆两路，对齐上游 `BookInfoScreen.kt:1354-1385`：
            // 左边一个分组名（`groupNames` 单串），右边是 kindLabels 的横向列表。
            // 本地原来把 category / groupNames / 格式名 / 大小 / 自定义标签五路混在一个
            // Row 里，`getFormatLabel()` 的 else 又回落到 category，于是同一个词出现两次，
            // 中间夹着一个空标签 —— 就是用户看到的「中间一个空白很小的像标签」。
            if ((this.groupNameLabel().length > 0 || this.regularKindLabels().length > 0)) {
              Scroll() {
                Row() {
                  if (this.groupNameLabel().length > 0) {
                    BookInfoTag({ label: this.groupNameLabel() })
                  }
                  ForEach(this.regularKindLabels(), (tag: string) => {
                    BookInfoTag({ label: tag })
                  }, (tag: string) => tag)
                }
              }
              .scrollable(ScrollDirection.Horizontal)
              .scrollBar(BarState.Off)
              // Scroll 的内容默认居中（书架分组栏也踩过同一条），这里必须显式左对齐，
              // 否则两三个标签会飘到整行中间，与上游 LazyRow 的左起排布不一致。
              .align(Alignment.Start)
              .width('100%').padding({ left: 18, right: 18, bottom: 20 })
            }
            // 头部自己的竖向渐变，上游 `BookInfoScreen.kt:1188-1206`：
            // Transparent → lerp(surface, seedColor, 0.08).copy(0.5) → surface，
            // 没有 seed 时中档退成 surface.copy(0.5)。原来这块注释写「头部不设自己的底色」，
            // 那是漏实现：没有这层，头部文字直接压在封面图上，滚到内容区又是一刀切。
            }.width('100%')
              .linearGradient({
                angle: 180,
                colors: [
                  ['#00000000', 0.0],
                  [this.headerMidGradientColor(), 0.5],
                  [this.pageBaseColor(), 1.0]
                ]
              })
          }.width('100%')

          Column() {

          // 上游 BookInfoActions（BookInfoScreen.kt:1391-1493）只有 4 张卡：
          // 书架 / 查看目录 / 换源 / 阅读记录。「禁用阅读记录」在上游只存在于溢出菜单里。
          // 容器底色、内边距与 8dp 间距照 `:1436-1442`：Row 铺 surface 底、横向 16 纵向 8。
          Row({ space: 8 }) {
            BookInfoAction({
              // 图标三态照 `:1445-1449`：冲突 → Shuffle、在架 → Outlined.Book、其余 → BookmarkAdd。
              // 本地没有 BookmarkAdd 资源，未在架那档用已有的 bookmark 图标，语义同为「收藏」。
              icon: this.shelfConflictHighlight() ? 'shuffle'
                : (this.inBookshelf() ? 'book' : 'bookmark'),
              label: this.shelfActionLabel(),
              highlight: this.shelfConflictHighlight(),
              onSelect: () => this.onShelfCardClick(),
              // 批8（:1154）：长按从「进编辑页」改成「弹分组选择」；编辑页入口仍在顶栏
              // `TopBarButton({ icon: 'edit' ... })`，功能不丢。不在架的书没有分组，长按无效。
              onLongPress: () => {
                if (this.inBookshelf()) { this.groupSheetVisible = true; }
              }
            })
            BookInfoAction({ icon: 'list', label: Strings.get('view_toc'), onSelect: () => this.onOpenCatalog() })
            BookInfoAction({ icon: 'swap', label: Strings.get('change_origin'), onSelect: () => this.onOpenChangeSource() })
            BookInfoAction({ icon: 'profileTimeline', label: Strings.get('read_record'), onSelect: () => this.openReadRecordPanel() })
          }.width('100%')
            .padding({ left: 16, right: 16, top: 8, bottom: 8 })
            .backgroundColor(this.themeColorSurfacePrimary)

          // I-11：人物 / 知识 / 事记区在动作卡之后、摘要之前，
          // 对齐上游 `BookInfoScreen.kt:437-441`（BookInfoCharacters）先于 `:461`（BookInfoSummary）。
          if (this.hasKnowledgeSection()) {
            this.BookInfoCharacters()
          }

          Column() {
            // 上游 `toc_s = 在读 · %s`，%s 取 `book.durChapterTitle`，空时回落「加载中…」
            // （本地 durChapterTitle 对应 `book.lastChapter`）。
            Text(`在读 · ${this.book.lastChapter.length > 0 ? this.book.lastChapter : '加载中…'}`)
              .fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Bold).fontColor(this.themeColorTextPrimary)
            // 第二行是「最新章节」，不是「当前阅读章」：上游接的是 latestChapterTitle。
            Text(`最新 · ${this.book.latestChapterTitle ?? ''}`)
              .fontSize(BODY_MEDIUM).fontColor(this.themeColorOnSurfaceVariant).margin({ top: 4 })
            Row() {
              Text(this.getChapterTotal() > 0 ? `共 ${this.getChapterTotal()} 章` : '章节总数待读取')
                .fontSize(LABEL_MEDIUM).fontWeight(FontWeight.Bold).fontColor(this.themeColorPrimary)
              Text('  |  ').fontSize(LABEL_MEDIUM).fontColor(this.themeColorSecondary)
              Text(this.readStateLabel())
                .fontSize(LABEL_MEDIUM).fontColor(this.themeColorSecondary)
            }.margin({ top: 4 })
          }.width('100%').alignItems(HorizontalAlign.Start)
            // 上游 `BookInfoSummary`（BookInfoScreen.kt:1544-1550）是
            // `fillMaxWidth().background(surface).padding(start 16, end 16, top 8, bottom 16)`，
            // 铺满整宽、无圆角、无外边距。本地原来做成圆角 18 的独立卡片并带左右 16 外边距，
            // 往下滚时它就变成一张浮在正文上的卡片 —— 与上游的一整片底色不是一回事。
            .padding({ left: 16, right: 16, top: 8, bottom: 16 })

          if (appContainer().book.isBodyMissing(this.book)) {
            Column() {
              Text('已恢复书目与阅读位置，缺少正文文件')
                .fontSize(BODY_LARGE).fontWeight(FontWeight.Medium).fontColor('#F0B2A8')
              Text('Android 备份只保存书架记录和阅读位置，不包含 TXT / EPUB 正文。重新选择原书文件后才能继续阅读。')
                .fontSize(TITLE_SMALL).lineHeight(TITLE_SMALL_LINE_HEIGHT).fontColor(this.themeColorTextSecondary).margin({ top: 8 })
              if ((this.book.androidOriginalPath ?? '').length > 0) {
                Text(`Android 原路径：${this.book.androidOriginalPath ?? ''}`)
                  .fontSize(BODY_SMALL).lineHeight(BODY_SMALL_LINE_HEIGHT).fontColor(this.themeColorTextTertiary).margin({ top: 8 })
              }
            }.width('100%').alignItems(HorizontalAlign.Start).padding(16)
              .backgroundColor('#2A1D20').borderRadius(cardRadiusOf(this.themeCardOverride, this.themeCardRadius, 16)).margin({ left: 16, right: 16, bottom: 14 })
          }

          Column() {
            // 上游 `BookInfoScreen.kt:1533-1720 BookInfoSummary` 的简介区没有小标题、
            // 没有卡片底色，正文直接接在摘要下面，`bodyMedium` 也不设 maxLines。
            // 本地原来是一张「小说简介」标题 + 圆角 18 卡片，这一层去掉。
            //
            // 批7（:1156/:1157/:1158/:1164/:1165）：三个富文本前缀由 RichIntro 分派 ——
            // `<usehtml>` 与 `<useweb>` 走 Web（后者带同源拦截），`<md>` 走 MarkdownIntro，
            // 无前缀仍是这一处原来的 Text，字号行高颜色一个字没改。
            // 第九表 I-5：对齐上游 `BookInfoViewModel.kt:2113 intro = getDisplayIntro()` ——
            // 详情页展示的是「显示简介」（自定义简介优先），不是书源给的 intro 原值。
            // 编辑页把用户改写存进 `customIntro`（J-7），这里必须走同一个 getter 才看得到。
            if (displayIntroOf(this.book).trim().length > 0) {
              RichIntro({
                intro: displayIntroOf(this.book),
                baseUrl: this.bookBaseUrl,
                textColor: '#D0D2DB',
                webNotice: '简介页面含外部跳转，已拦截',
                onButtonClick: (name: string, click: string) => { this.handleIntroButtonClick(name, click); },
                onImageClick: (click: string) => { this.handleIntroImageClick(click); },
                onImageLongClick: (source: string) => { this.handleIntroImageLongClick(source); }
              })
            } else {
              // 上游 `R.string.intro_show_null` = 「简介：暂无简介」。
              Text(Strings.get('intro_show_null')).fontSize(TITLE_SMALL).lineHeight(TITLE_SMALL_LINE_HEIGHT).fontColor('#BFC1CB')
                .alignSelf(ItemAlign.Start)
            }
            if ((this.book.remark ?? '').trim().length > 0) {
              // 备注卡可点：整块进元数据面板（:315），不单给正文加点击区。
              Column() {
                Text('备注').fontSize(TITLE_SMALL).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
                  .alignSelf(ItemAlign.Start).margin({ top: 12 })
                Text(this.book.remark ?? '').fontSize(TITLE_SMALL).lineHeight(TITLE_SMALL_LINE_HEIGHT).fontColor('#BFC1CB')
                  .alignSelf(ItemAlign.Start).margin({ top: 4 })
              }.width('100%').onClick(() => {
                // H3-1：上游 `BookInfoScreen.kt:1598-1606` 点备注打开「编辑备注」对话框，
                // 不是跳编辑页。
                this.remarkDraft = this.book.remark ?? '';
                this.remarkDialogVisible = true;
              })
            }
          }.width('100%').alignItems(HorizontalAlign.Start)
            .padding({ left: 16, right: 16, top: 8, bottom: 24 })
          // 关联书籍：上游 `BookInfoScreen.kt:482-497` 在简介之后逐个 module 铺一条
          // `RelatedBooksBanner`，每条自带 `padding(bottom = 16.dp)`。书源没配 relatedBooks
          // 规则时，若开了「无关联规则时按作者搜索」，服务层会补一条「作者其它作品」。
          ForEach(this.relatedBooks, (module: RelatedBooksModule) => {
            RelatedBooksBanner({
              title: module.title,
              books: module.books,
              // 上游 `showMore = module.resolvedUrl.isNotBlank()`：只有规则里带 URL 的
              // 模块才给「更多」入口，作者兜底那条 url 是空串，没有更多页可去。
              showMore: module.resolvedUrl.length > 0,
              coverSettings: this.coverSettings,
              isNight: this.isNight,
              onSelectBook: (item: SearchBookItem) => this.onOpenRelatedBook(item),
              onMore: () => this.onOpenRelatedBooksMore(
                module.title,
                this.bookSourceUrl.length > 0 ? this.bookSourceUrl : (this.book.origin ?? ''),
                module.resolvedUrl
              )
            })
          }, (module: RelatedBooksModule) => module.key)
          // 头部以下铺一整片页面底色。上游 `BookInfoScreen.kt:419-427` 这一层是
          // `fillMaxWidth().background(surface).padding(bottom = 24.dp)`：动作卡、摘要、
          // 简介全部落在这一片不透明底色上，背景图只透在头部那一段。
          // 本地原来整列不铺底色，往下滚时封面图/渐变会从正文后面透出来，
          // 摘要那张圆角卡又浮在上面 —— 就是「下滑之后成这样了」的观感来源。
          }.width('100%').backgroundColor(this.pageBaseColor())
        }.width('100%').padding({ bottom: CONTENT_BOTTOM_INSET })
      }.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false }).width('100%').height('100%').scrollBar(BarState.Off).onScroll(() => {
        const shouldCollapse = Math.abs(this.infoScroller.currentOffset().yOffset) > 70;
        if (this.collapsedHeader !== shouldCollapse) { this.collapsedHeader = shouldCollapse; }
      })

      // 顶栏：上游 BookInfoTransparentTopAppBar（BookInfoScreen.kt:738-805）在顶部时完全透明，
      // 滚动后才是 scrolledContainerColor。三个动作按 BookInfoTopBarActions 的顺序：
      // 编辑（inBookshelf 才有）→ 分享 → 更多。
      // 模糊层独立成 Stack 的第一层：上游这条栏挂的是
      // `HazeStyle.kt:65-90 responsiveHazeEffectFixedStyle`，它**无条件**挂
      // `HazeProgressive.verticalGradient(1f, 0f)`（不读 enableProgressiveBlur），
      // 所以这里也用 ProgressiveBackdrop 分段递减，不用开关判断。
      Stack() {
        if (this.themeEnableBlur && this.themeTopBarBlurRadius > 0) {
          ProgressiveBackdrop({ blurRadius: this.themeTopBarBlurRadius })
        }
        Row() {
          TopBarBackButton({ onSelect: () => this.onBack() })
          Blank()
          Row({ space: topBarActionSpacing(this.themeTopBarButtonStyle) }) {
            // 文案对齐上游 `BookInfoScreen.kt:885-894`：编辑取 `R.string.edit`、分享取 `R.string.share`；
            // 更多取 `R.string.more_actions`（`BookInfoScreen.kt:913`），不是 `more_menu`。
            TopBarButton({ icon: 'edit', accessibilityLabel: Strings.get('edit'), onSelect: () => this.onOpenEditPage() })
            TopBarButton({ icon: 'share', accessibilityLabel: Strings.get('share'), onSelect: () => this.shareBook() })
            // menuMode: true 让 TopBarButton 不注册自己的 onSelect（否则内层点击会被它吃掉）；
            // bindPopup 要求宿主节点可点击，所以这里补一个只翻转显隐的 onClick。
            TopBarButton({ icon: 'more', menuMode: true, accessibilityLabel: Strings.get('more_actions') })
              .onClick(() => { this.overflowVisible = !this.overflowVisible; })
              .bindPopup(this.overflowVisible, {
                builder: this.OverflowMenuPopup,
                placement: Placement.BottomRight,
                popupColor: '#00000000',
                enableArrow: false,
                autoCancel: true,
                width: OVERFLOW_MENU_WIDTH,
                onStateChange: (event: PopupStateChangeParam) => {
                  this.overflowVisible = event.isVisible;
                }
              })
          }
          .height(topBarButtonSize(this.themeTopBarButtonStyle))
          .borderRadius(topBarButtonSize(this.themeTopBarButtonStyle) / 2)
        }.width('100%').height('100%')
          .padding({ left: TOP_BAR_SIDE_PADDING, right: TOP_BAR_ACTIONS_END, top: this.appTopInset })
          // 滚动后铺的是 `scrolledContainerColor` = surfaceContainer（本地 themeColorSurfaceElevated）。
          // 原来用的是 themeColorSurfacePrimary，与页面底色同值，看起来等于「没底色」。
          .backgroundColor(this.collapsedHeader ? this.themeColorSurfaceElevated : '#00000000')
          .animation({ duration: DURATION_FADE, curve: Curve.EaseInOut })
      }.width('100%').height(64 + this.appTopInset)
        // 模糊层要裁在本栏范围内：不裁的话分段横带会溢出到内容区。
        .clip(true)
      }.width('100%').height('100%').backgroundColor(bookCoverColor(this.book))

      // 阅读按钮：上游是 ExtendedFloatingActionButton，浮在内容右下角，不是常驻底栏。
      if (this.readRecordPanelVisible === false) {
        Row() {
          AppGlyph({
            name: 'book',
            glyphSize: 17,
            tint: this.themeColorOnPrimaryContainer
          })
          Text(appContainer().book.isBodyMissing(this.book) ? '缺少正文' : '阅读')
            .fontSize(TITLE_SMALL).fontWeight(FontWeight.Medium).margin({ left: 7 })
            .fontColor(this.themeColorOnPrimaryContainer)
        }
        .height(READ_FAB_HEIGHT)
        .padding({ left: 16, right: 20 })
        .borderRadius(16)
        // 上游 `BookInfoScreen.kt:337-343`：`ExtendedFloatingActionButton(containerColor =
        // LegadoTheme.colorScheme.primaryContainer, contentColor = onPrimaryContainer)`。
        // 本地原来取 `themeColorAccent`（= primary），是 filled 按钮的语义，与上游容器色不同。
        .backgroundColor(this.themeColorPrimaryContainer)
        // 半径 6 对齐上游 `BookInfoScreen.kt:337-343 ExtendedFloatingActionButton` 不传 elevation 时的默认值：
        // AOSP `ExtendedFabPrimaryTokens.ContainerElevation = ElevationTokens.Level3`，Level3 = 6dp。
        .shadow({ radius: 6, color: '#33000000', offsetY: 4 })
        .margin({ right: 16, bottom: 16 })
        .onClick(() => {
          // H2-7：网页书「阅读」先摊开文件清单，选完文件导入后再进阅读页
          // （上游 `onReadClick`：`if (book.isWebFile) setSheet(WebFiles(openAfterImport = true))`）。
          if (this.isWebFileBook()) {
            this.openWebFileSheet(true);
          } else {
            this.onRead();
          }
        })
      }
      }.width('100%').layoutWeight(1)
      } // KI-REL8：end else（未锁定）

      if (this.readRecordPanelVisible) {
        Stack({ alignContent: Alignment.Center }) {
          Column().width('100%').height('100%').backgroundColor('#99000000')
            .onClick(() => this.readRecordPanelVisible = false)
          Column() {
            Row() {
              Text(Strings.get('read_record')).fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium).fontColor('#ECEEF2').layoutWeight(1)
              Text('关闭').fontSize(LABEL_LARGE).fontColor('#C5C7D0').padding(8)
                .onClick(() => this.readRecordPanelVisible = false)
            }.width('100%').padding({ bottom: 12 })
            Column() {
              Text(Strings.get('home_total_read_books')).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextSecondary)
              Text(this.readRecordPanel.totalLabel).fontSize(HEADLINE_LARGE).fontWeight(FontWeight.Bold)
                .fontColor(this.themeColorAccent).margin({ top: 6 })
            }.width('100%').padding(16).backgroundColor('#292A31').borderRadius(cardRadiusOf(this.themeCardOverride, this.themeCardRadius, 14))
              .alignItems(HorizontalAlign.Start)
            if (this.readRecordPanel.days.length === 0) {
              Text(Strings.get('home_no_recent_reading')).fontSize(TITLE_SMALL).fontColor('#AEB0BA')
                .width('100%').textAlign(TextAlign.Center).margin({ top: 28, bottom: 28 })
            } else {
              Scroll() {
                Column() {
                  ForEach(this.readRecordPanel.days, (day: BookReadRecordDay) => {
                    Column() {
                      Text(day.dateLabel).fontSize(TITLE_SMALL).fontWeight(600)
                        .fontColor(this.themeColorTextPrimary).alignSelf(ItemAlign.Start)
                        .margin({ top: 14, bottom: 8 })
                      ForEach(day.sessions, (session: BookReadRecordSession, sessionIndex: number) => {
                        Stack({ alignContent: Alignment.TopStart }) {
                          Column().width(2).height(48).backgroundColor('#3A3C46').margin({ left: 11 })
                          Column().width(8).height(8).borderRadius(4)
                            .backgroundColor(this.themeColorAccent).margin({ left: 8, top: 8 })
                          Column() {
                            Text(`${session.timeLabel} · ${session.durationLabel}`).fontSize(TITLE_SMALL)
                              .fontColor(this.themeColorTextPrimary)
                            if (session.chapterLabel.length > 0) {
                              Text(session.chapterLabel).fontSize(BODY_SMALL)
                                .fontColor(this.themeColorTextTertiary).margin({ top: 4 })
                            }
                          }.width('100%').alignItems(HorizontalAlign.Start)
                            .padding({ left: 28, top: 6, bottom: 10 })
                        }.width('100%')
                      }, (session: BookReadRecordSession, sessionIndex: number) =>
                        `${day.dateLabel}-${sessionIndex}-${session.timeLabel}-${session.durationLabel}`)
                    }.width('100%').alignItems(HorizontalAlign.Start)
                  }, (day: BookReadRecordDay, dayIndex: number) => `${dayIndex}-${day.dateLabel}`)
                }.width('100%')
              }.edgeEffect(EdgeEffect.None).layoutWeight(1).scrollBar(BarState.Off)
            }
            Text(Strings.get('view_all')).fontSize(LABEL_LARGE).fontColor('#B9C6FF').textAlign(TextAlign.Center)
              .width('100%').padding({ top: 14, bottom: 4 })
              .onClick(() => {
                this.readRecordPanelVisible = false;
                this.onOpenReadRecords();
              })
          }.width('90%').height('72%').padding(18)
            .backgroundColor(this.themeColorSurfaceSecondary).borderRadius(22)
            .onClick(() => {})
        }.width('100%').height('100%').zIndex(1001)
      }
      if (this.photoPreviewVisible) {
        this.PhotoPreview()
      }
      // H3-5：全屏忙碌指示器浮在最上层。
      if (this.isBusy) {
        this.BusyOverlay()
      }
      // H3-1：编辑备注对话框。
      if (this.remarkDialogVisible) {
        this.RemarkDialog()
      }
      // H3-2：不支持文件提示框。
      if (this.unsupportedVisible) {
        this.UnsupportedDialog()
      }
    }.width('100%').height('100%').backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
      // 移出书架确认面板、日志面板与批8 的同名冲突面板共用这一个 bindSheet：
      // 同一节点挂两个 bindSheet 只有最后一个生效（书架页 :2118 踩过同一个坑），
      // 所以用一个合并条件 + 内容分支，不用两个独立 sheet。
      .bindSheet(this.deleteSheetVisible || this.logSheetVisible || this.conflictSheetVisible
        || this.groupSheetVisible || this.coverSheetVisible
        || this.variableSheetVisible || this.webFileSheetVisible,
        this.InfoSheetContent(), {
        height: this.logSheetVisible ? SheetSize.LARGE : SheetSize.FIT_CONTENT,
        dragBar: true,
        showClose: false,
        backgroundColor: this.themeColorSurfaceTertiary,
        onDisappear: () => {
          if (this.deleteSheetVisible) {
            this.deleteSheetVisible = false;
            // 每次打开都从未勾选起步（:339）。
            this.deleteSourceChecked = false;
          }
          this.conflictSheetVisible = false;
          this.groupSheetVisible = false;
          this.logSheetVisible = false;
          this.logDetailText = '';
          this.deleteShowCopiesList = false;
          // H2-1：面板关掉即收起换封面面板；在途搜索由 `ChangeCoverSheet`
          // 自己在 `aboutToDisappear` 里作废（它持有令牌）。
          this.coverSheetVisible = false;
          this.variableSheetVisible = false;
          // H2-6：面板收起时清空清单与压缩包路径，避免下次打开先闪上一次的文件。
          this.webFileSheetVisible = false;
          this.webFileCandidates = [];
          this.webFileArchiveUri = '';
          this.webFileSheetTitle = '';
          this.webFileLoading = false;
        }
      })
  }

  /** 详情页 sheet 内容：日志优先，其余落回移出书架确认面板。 */
  /**
   * H2-9 变量编辑面板。
   *
   * 对齐上游 `VariableEditorSheet.kt:29-71`：标题 + 右上「保存」按钮
   * （`MediumTonalButton(AppIcons.Check, action_save)`）、`AppTextField(label = "variable", minLines = 3)`、
   * `variable_comment` 小标题、可选中复制的说明正文（`SelectionContainer`）。
   */
  @Builder
  private VariableSheet() {
    Column() {
      Row() {
        Text(this.variableSheetTitle).fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary).layoutWeight(1)
        Text('保存').fontSize(LABEL_LARGE).fontColor(this.themeColorAccent)
          .height(40).padding({ left: 12, right: 12 })
          .accessibilityText(Strings.get('save'))
          .onClick(() => { void this.saveVariableSheet(); })
      }.width('100%').padding({ bottom: 12 })
      Text('variable').fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
        .width('100%').padding({ bottom: 6 })
      TextArea({ text: this.variableDraft, placeholder: '' })
        .width('100%').constraintSize({ minHeight: 96, maxHeight: 200 })
        .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary)
        .backgroundColor(this.themeColorSurfaceTertiary).borderRadius(8)
        .onChange((value: string) => { this.variableDraft = value; })
      Text('变量说明').fontSize(LABEL_MEDIUM).fontWeight(FontWeight.Medium)
        .fontColor(this.themeColorTextSecondary).width('100%')
        .padding({ top: 16, bottom: 6 })
      Scroll() {
        Text(this.variableComment).fontSize(BODY_MEDIUM).fontColor(this.themeColorTextSecondary)
          .width('100%').textAlign(TextAlign.Start)
          .copyOption(CopyOptions.LocalDevice)
      }.width('100%').constraintSize({ maxHeight: 200 })
    }.width('100%').padding({ left: 16, right: 16, top: 8, bottom: 16 })
  }


  /**
   * H2-7：这本书是不是网页书。
   *
   * 上游 `BookExtensions.kt:94` 的 `isWebFile = isType(webFile)`，按位判而不是看单值媒体类型：
   * 文件源的书是 `text or webFile` = 136，单值视图会把它读成 text，网页文件面板就再也打不开。
   */
  private isWebFileBook(): boolean {
    return bookHasType(this.book.type ?? 0, BOOK_TYPE_WEB_FILE);
  }

  /**
   * H2-6：打开网页书文件面板。
   *
   * 上游 `BookInfoViewModel.loadWebFile`：拉详情取 `downloadUrls` 再逐条转 `BookInfoWebFile`；
   * 失败时清空清单并 toast「LoadWebFileError」。本地同样在面板里显示加载态。
   */
  private openWebFileSheet(openAfterImport: boolean): void {
    this.webFileOpenAfterImport = openAfterImport;
    this.webFileSheetTitle = Strings.get('download_and_import_file');
    this.webFileCandidates = [];
    this.webFileArchiveUri = '';
    this.webFileSheetVisible = true;
    this.webFileLoading = true;
    WebFileCoordinator.loadFiles(this.book)
      .then((files: BookInfoWebFile[]) => {
        this.webFileCandidates = files;
        this.webFileLoading = false;
      })
      .catch((error: Error) => {
        this.webFileCandidates = [];
        this.webFileLoading = false;
        AppLog.put(`读取网页书文件清单失败：${error.message}`);
      });
  }

  /**
   * H2-6/H2-7/H2-8：选中一个文件。
   *
   * 上游 `handleWebFileSelection` 三分支：
   * `isSupported` → 下载后导入并可选进阅读页；
   * `isSupportDecompress` → 下载后列条目，单条目直接导、多条目转「导入选择书籍」面板；
   * 其余 → 弹「不支持」对话框。
   */
  private async selectWebFile(file: BookInfoWebFile): Promise<void> {
    if (WebFileCoordinator.isSupportedFile(file.name)) {
      this.isBusy = true;
      try {
        const downloaded = await this.downloadWebFile(file);
        if (downloaded.length === 0) { return; }
        await this.onImportWebFile(downloaded, this.webFileOpenAfterImport);
        this.webFileSheetVisible = false;
      } finally {
        this.isBusy = false;
      }
      return;
    }
    if (WebFileCoordinator.isArchiveFile(file.name)) {
      this.isBusy = true;
      try {
        const downloaded = await this.downloadWebFile(file);
        if (downloaded.length === 0) { return; }
        const context = this.getUIContext().getHostContext();
        if (context === undefined) {
          this.onUnavailableAction('无法访问本地存储');
          return;
        }
        const entries = await ArchiveImporter.listBookEntries(context, downloaded);
        if (entries.length === 0) {
          // 包内没有书文件（例如整包是图片），交给整包导入链路。
          await this.onImportWebArchiveEntries(downloaded, [], this.webFileOpenAfterImport);
          this.webFileSheetVisible = false;
          return;
        }
        if (entries.length === 1) {
          await this.onImportWebArchiveEntries(downloaded, entries, this.webFileOpenAfterImport);
          this.webFileSheetVisible = false;
          return;
        }
        // 多条目：换成「导入选择书籍」面板（上游 `BookInfoSheet.ArchiveEntries`）。
        this.webFileArchiveUri = downloaded;
        this.webFileSheetTitle = Strings.get('import_select_book');
        this.webFileCandidates = entries.map((name: string): BookInfoWebFile => {
          return { url: downloaded, name: name };
        });
      } catch (error) {
        this.onUnavailableAction(error instanceof Error ? `读取压缩包失败：${error.message}` : '读取压缩包失败');
      } finally {
        this.isBusy = false;
      }
      return;
    }
    // 既不是书文件也不是压缩包：上游弹 `UnsupportedWebFile`。
    this.unsupportedFileName = file.name;
    this.unsupportedFileUrl = file.url;
    this.unsupportedOpenAfterImport = this.webFileOpenAfterImport;
    this.unsupportedVisible = true;
  }

  /** 选完压缩包里的某一条：按条目导入（上游 `importArchiveBook(uri, name)`）。 */
  private async selectArchiveEntry(entryName: string): Promise<void> {
    if (this.webFileArchiveUri.length === 0) { return; }
    this.isBusy = true;
    try {
      await this.onImportWebArchiveEntries(this.webFileArchiveUri, [entryName], this.webFileOpenAfterImport);
      this.webFileSheetVisible = false;
    } finally {
      this.isBusy = false;
    }
  }

  /** 把网页书文件下到 cacheDir，返回本地路径；失败返回空串并 toast。 */
  private async downloadWebFile(file: BookInfoWebFile): Promise<string> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.onUnavailableAction('下载失败：无法访问本地存储');
      return '';
    }
    const target = `${context.cacheDir}/webfile/${WebFileCoordinator.safeFileName(file.name)}`;
    try {
      fileIo.mkdirSync(`${context.cacheDir}/webfile`, true);
    } catch (error) {
      // 目录已存在时 mkdirSync 抛错，忽略。
    }
    try {
      // 走全局客户端（批10 Q-1）。
      const response = await HttpClient.downloadToFile(file.url, target);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        this.onUnavailableAction(`下载失败：HTTP ${response.statusCode}`);
        return '';
      }
      return target;
    } catch (error) {
      this.onUnavailableAction(error instanceof Error ? `下载失败：${error.message}` : '下载失败');
      return '';
    }
  }

  /**
   * H3-2：不支持的文件——按上游 `OpenUnsupportedWebFile`，下载后交给外部应用打开。
   *
   * 上游弹的是 `AppAlertDialog(title = draw, text = file_not_supported(fileName),
   * confirmText = open_fun)`，确认后 `importOrDownloadWebFile<Uri>` 再 `OpenFile(uri, "*&#47;*")`。
   */
  private async openUnsupportedFile(): Promise<void> {
    const url = this.unsupportedFileUrl;
    const name = this.unsupportedFileName;
    this.unsupportedVisible = false;
    if (url.length === 0) { return; }
    this.isBusy = true;
    try {
      const downloaded = await this.downloadWebFile({ url: url, name: name });
      if (downloaded.length === 0) { return; }
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext | undefined;
      const opened = await WantLauncher.openFile(context, downloaded);
      if (!opened) {
        this.onUnavailableAction('没有可打开该文件的应用');
      }
    } finally {
      this.isBusy = false;
    }
  }

  /**
   * H2-6：网页书文件面板。
   *
   * 上游 `BookInfoSheets.kt:69-106 WebFileSheet`：`AppModalBottomSheet(title)`；
   * 空态一行文案；否则逐条 `GlassCard`（图标 + 文件名）。
   * 图标判据照上游：zip / rar / 7z 用压缩包图标，其余用图片/文件图标。
   */
  @Builder
  private WebFileSheet() {
    Column() {
      Row() {
        Text(this.webFileSheetTitle).fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary).layoutWeight(1)
      }.width('100%').padding({ bottom: 12 })

      if (this.webFileLoading) {
        Row() {
          LoadingProgress().width(24).height(24).color(this.themeColorAccent)
          Text('正在读取文件列表…').fontSize(BODY_MEDIUM).fontColor(this.themeColorTextTertiary)
            .margin({ left: 8 })
        }.width('100%').justifyContent(FlexAlign.Center).padding({ top: 24, bottom: 24 })
      } else if (this.webFileCandidates.length === 0) {
        Text('没有可导入的文件').fontSize(BODY_MEDIUM).fontColor(this.themeColorTextTertiary)
          .width('100%').textAlign(TextAlign.Center).padding({ top: 24, bottom: 24 })
      } else {
        List({ space: 8 }) {
          ForEach(this.webFileCandidates, (file: BookInfoWebFile) => {
            ListItem() {
              Row({ space: 12 }) {
                AppGlyph({
                  name: WebFileCoordinator.isArchiveFile(file.name) ? 'folder' : 'book',
                  glyphSize: 20,
                  tint: this.themeColorTextSecondary
                })
                Text(file.name).fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary)
                  .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).layoutWeight(1)
              }.width('100%').padding(16)
              .backgroundColor(this.themeColorSurfaceSecondary).borderRadius(12)
              .onClick(() => {
                if (this.webFileArchiveUri.length > 0) {
                  void this.selectArchiveEntry(file.name);
                } else {
                  void this.selectWebFile(file);
                }
              })
            }
          }, (file: BookInfoWebFile) => `${file.url}|${file.name}`)
        }.width('100%').constraintSize({ maxHeight: 480 })
      }
    }.width('100%').padding({ left: 16, right: 16, bottom: 16 })
  }

  /**
   * H3-2：不支持文件提示框。
   *
   * 上游 `BookInfoScreen.kt:2067-2082`：`title = draw「提醒」`、
   * `text = file_not_supported(fileName)`「文件 %1$s 不受支持，是否继续打开？」、
   * `confirmText = open_fun「打开方式」`、`dismissText = cancel「取消」`。
   */
  @Builder
  private UnsupportedDialog() {
    Stack({ alignContent: Alignment.Center }) {
      Column().width('100%').height('100%').backgroundColor('#99000000')
        .onClick(() => this.unsupportedVisible = false)
      Column() {
        Text(Strings.get('draw')).fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary).width('100%')
        Text(`文件 ${this.unsupportedFileName} 不受支持，是否继续打开？`)
          .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextSecondary)
          .width('100%').margin({ top: 12 })
        Row() {
          Text('取消').fontSize(LABEL_LARGE).fontColor(this.themeColorTextTertiary)
            .padding({ left: 12, right: 12, top: 8, bottom: 8 })
            .onClick(() => this.unsupportedVisible = false)
          Text(Strings.get('open_fun')).fontSize(LABEL_LARGE).fontColor(this.themeColorAccent)
            .padding({ left: 12, right: 12, top: 8, bottom: 8 })
            .margin({ left: 8 })
            .onClick(() => { void this.openUnsupportedFile(); })
        }.width('100%').justifyContent(FlexAlign.End).margin({ top: 20 })
      }.width('86%').constraintSize({ maxWidth: 360 }).padding(20)
      .borderRadius(22).backgroundColor(this.themeColorSurfaceSecondary)
    }.width('100%').height('100%').zIndex(1005)
  }

  @Builder
  InfoSheetContent() {
    if (this.webFileSheetVisible) {
      // H2-6：网页书文件面板（上游 `BookInfoSheet.WebFiles` / `ArchiveEntries`）。
      this.WebFileSheet()
    } else if (this.variableSheetVisible) {
      this.VariableSheet()
    } else if (this.coverSheetVisible) {
      // H2-1：换封面面板优先于其他面板（上游是独立 Sheet 类型）。
      // 走公共组件，与编辑页 `BookInfoEditPage` 共用同一份实现
      // （上游 `BookInfoScreen.kt:524` 与 `BookInfoEditScreen.kt:150` 调的是同一个 composable）。
      ChangeCoverSheet({
        state: this.changeCoverState,
        onIntent: (intent: ChangeCoverIntent): void => this.onChangeCoverIntent(intent),
        isNight: this.isNight,
        coverSettings: this.coverSettings
      })
    } else if (this.logSheetVisible) {
      this.LogSheet()
    } else if (this.conflictSheetVisible) {
      this.ConflictSheet()
    } else if (this.groupSheetVisible) {
      this.GroupSheet()
    } else {
      this.DeleteSheet()
    }
  }
}

@Component
struct BookTypeChoice {
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @Prop label: string = '';
  @Prop selected: boolean = false;
  onSelect: () => void = () => {};
  build() {
    Text(this.label).fontSize(LABEL_MEDIUM).fontColor(this.selected ? '#F1F2F6' : '#C5C7D0')
      .textAlign(TextAlign.Center).layoutWeight(1).padding({ top: 9, bottom: 9 })
      .backgroundColor(this.selected ? '#46476B' : this.themeColorSurfaceElevated).borderRadius(10)
      .margin({ right: 6 }).onClick(() => this.onSelect())
  }
}

@Component
struct BookInfoTag {
  /** 上游 `BookInfoScreen.kt:1354-1385` 的 TextCard：底 surfaceContainer、字 onSurfaceVariant。 */
  @StorageProp('themeColorSurfaceContainer') themeColorSurfaceContainer: string = '#F1F2F6';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#2E3038';
  @Prop label: string = '';
  build() {
    Text(this.label).fontSize(LABEL_LARGE_EMPHASIZED).fontColor(this.themeColorOnSurfaceVariant)
      .padding({ left: 10, right: 10, top: 6, bottom: 6 })
      .backgroundColor(this.themeColorSurfaceContainer).borderRadius(14).margin({ right: 8 })
  }
}

@Component
struct BookInfoAction {
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  /** 形状两键：功能卡在上游是 `BookInfoScreen.kt:1506` 的 `GlassCard`（不传 cornerRadius），跟随覆盖开关。 */
  @StorageProp('themeCardOverride') themeCardOverride: boolean = false;
  @StorageProp('themeCardRadius') themeCardRadius: number = 16;
  @Prop icon: AppGlyphName = 'book';
  @Prop label: string = '';
  /** 冲突态：底色用 secondaryContainer 档（本地降级成 surfaceElevated）。 */
  @Prop highlight: boolean = false;
  onSelect: () => void = () => {};
  /** 上游 `BookInfoActionCard` 的 `onLongClick`，只书架卡绑（`:1462`）。 */
  onLongPress: () => void = () => {};
  build() {
    Column() {
      AppGlyph({
        name: this.icon,
        glyphSize: 20,
        tint: this.highlight ? this.themeColorTextPrimary : this.themeColorTextSecondary
      }).margin({ bottom: 4 })
      // 上游 `:1495-1531` 文案是 bodySmall + maxLines 2，高度由内容决定，不是固定 72。
      Text(this.label)
        .fontSize(BODY_SMALL)
        .fontColor(this.highlight ? this.themeColorTextPrimary : this.themeColorTextSecondary)
        .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        .textAlign(TextAlign.Center)
    }.layoutWeight(1).constraintSize({ minHeight: 72 }).justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center).padding({ left: 8, right: 8, top: 12, bottom: 12 })
      .backgroundColor(this.themeAppBackground.length > 0
        ? Color.Transparent
        : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated))
      .borderRadius(cardRadiusOf(this.themeCardOverride, this.themeCardRadius, 16))
      .onClick(() => this.onSelect())
      .gesture(LongPressGesture({ duration: 500 }).onAction(() => this.onLongPress()))
  }
}
