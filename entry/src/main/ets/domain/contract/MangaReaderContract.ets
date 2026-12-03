/**
 * 漫画阅读器契约。
 *
 * 上游 `ui/book/manga/MangaReaderContract.kt`（402 行）逐条对齐。
 *
 * 本地差异（都不是省略，逐条说明）：
 *  - 上游 `Color`（Compose）换成 ARGB `number`：ArkTS 无 Compose 类型，
 *    本地颜色一律走 `number`（`0xAARRGGBB`）。`menuSeedColor` 默认 `0xFF6750A4`。
 *  - 上游 `ImmutableList<T>` 换成 `T[]`：ArkTS 无持久化集合。
 *  - 上游 `MangaReaderText.Resource(resId: Int)` 的 `@StringRes` 换成资源语义键字符串
 *    （`resourceKey`），由界面层映射到实际文案；本地无 R 常量表。
 *  - 上游 `MangaBookSnapshot` 的 `readConfig` 是嵌套的 `MangaReadConfigSnapshot`（18 字段），
 *    本地 `BookEntity.readConfig` 是**原始 JSON 串**、`BookRepository` 已有 `StoredReadConfig`
 *    解析器负责读写（`data/BookRepository.ets:33`）。换源迁移只需整串搬过去，
 *    逐字段拆开再拼回去反而会丢掉本地解析器不认识的键（`ttsEngine`/`translationMode`/
 *    `mangaColorFilter`/`mangaBackground`），所以这里保留 `string | null`。
 *  - 上游 `MangaBookSnapshot` 的字段取自 `data/entities/Book`（Room 实体），
 *    本地对应物是 `data/entities/BookEntity.ets`（列名与上游一致），不是界面模型
 *    `model/Book.ets`（那边 `bookUrl`→`contentPath`、`name`→`title`、`intro`→`description`、
 *    `group: number`→`groupNames: string[]`，形态不同）。
 *  - 上游 `data object` 型 Intent/Sheet/Dialog 在本地统一成 `kind` 判别 + 工厂函数
 *    （与其余 50 余份契约同一写法，便于 ViewModel 里 `switch (intent.kind)`）。
 */

import { BookEntity } from '../../data/entities/BookEntity';
import { Book, BookChapter } from '../../model/Book';
import { BookProgress } from '../../model/BookProgress';
import { BookSource } from '../../model/BookSource';

/**
 * 上游 `ui/book/manga/config/MangaScrollMode.kt`（10 行）的五个常量。
 *
 * 本地没有这个 object，`model/Book.ets` 的 `mangaScrollMode?: number` 直接存数字，
 * 所以这里就地定义，供契约与界面共用同一份取值。
 */
export const MANGA_SCROLL_PAGE_LEFT_TO_RIGHT: number = 1;
export const MANGA_SCROLL_PAGE_RIGHT_TO_LEFT: number = 2;
export const MANGA_SCROLL_PAGE_TOP_TO_BOTTOM: number = 3;
export const MANGA_SCROLL_WEBTOON: number = 4;
export const MANGA_SCROLL_WEBTOON_WITH_GAP: number = 5;

/**
 * 换源用的旧书快照，上游 `ui/book/manga/MangaBookSnapshot.kt:7-115`。
 *
 * 字段与本地 `BookEntity` 一一对应（列名即字段名），`toBookEntity()` 重建实体、
 * `mangaBookSnapshotFrom(entity)` 从实体取快照。
 */
export interface MangaBookSnapshot {
  bookUrl: string;
  tocUrl: string;
  origin: string;
  originName: string;
  name: string;
  author: string;
  kind: string | undefined;
  customTag: string | undefined;
  coverUrl: string | undefined;
  customCoverUrl: string | undefined;
  intro: string | undefined;
  customIntro: string | undefined;
  remark: string | undefined;
  charset: string | undefined;
  type: number;
  /** 分组位掩码。上游是 `Long`，本地 `BookEntity.group` 也是 `number`。 */
  group: number;
  latestChapterTitle: string | undefined;
  latestChapterTime: number;
  lastCheckTime: number;
  lastCheckCount: number;
  totalChapterNum: number;
  durChapterTitle: string | undefined;
  durChapterIndex: number;
  durChapterPos: number;
  durChapterTime: number;
  wordCount: string | undefined;
  canUpdate: boolean;
  order: number;
  originOrder: number;
  variable: string | undefined;
  /** 阅读配置原始 JSON 串；理由见文件头注释。 */
  readConfig: string | undefined;
  syncTime: number;
  listIntro: string | undefined;
  isPrivate: boolean;
  disableReadRecord: boolean;
  /** 本地扩展列（上游 books 表没有），见 `data/entities/BookEntity.ets`。 */
  format: string;
}

/** 上游 `MangaBookSnapshot.from(book)`：从书实体取快照。 */
export function mangaBookSnapshotFrom(entity: BookEntity): MangaBookSnapshot {
  return {
    bookUrl: entity.bookUrl,
    tocUrl: entity.tocUrl,
    origin: entity.origin,
    originName: entity.originName,
    name: entity.name,
    author: entity.author,
    kind: entity.kind ?? undefined,
    customTag: entity.customTag ?? undefined,
    coverUrl: entity.coverUrl ?? undefined,
    customCoverUrl: entity.customCoverUrl ?? undefined,
    intro: entity.intro ?? undefined,
    customIntro: entity.customIntro ?? undefined,
    remark: entity.remark ?? undefined,
    charset: entity.charset ?? undefined,
    type: entity.type,
    group: entity.group,
    latestChapterTitle: entity.latestChapterTitle ?? undefined,
    latestChapterTime: entity.latestChapterTime,
    lastCheckTime: entity.lastCheckTime,
    lastCheckCount: entity.lastCheckCount,
    totalChapterNum: entity.totalChapterNum,
    durChapterTitle: entity.durChapterTitle ?? undefined,
    durChapterIndex: entity.durChapterIndex,
    durChapterPos: entity.durChapterPos,
    durChapterTime: entity.durChapterTime,
    wordCount: entity.wordCount ?? undefined,
    canUpdate: entity.canUpdate,
    order: entity.order,
    originOrder: entity.originOrder,
    variable: entity.variable ?? undefined,
    readConfig: entity.readConfig ?? undefined,
    syncTime: entity.syncTime,
    listIntro: entity.listIntro ?? undefined,
    isPrivate: entity.isPrivate,
    disableReadRecord: entity.disableReadRecord,
    format: entity.format
  };
}

/**
 * 上游 `MangaBookSnapshot.toBook()`：把快照重建回书实体。
 *
 * 上游返回 `Book`（Room 实体）；本地返回 `BookEntity`（同样是表行），
 * 由调用方交给 `BookRepository` 落库。
 */
export function mangaBookSnapshotToEntity(snapshot: MangaBookSnapshot): BookEntity {
  return {
    bookUrl: snapshot.bookUrl,
    tocUrl: snapshot.tocUrl,
    origin: snapshot.origin,
    originName: snapshot.originName,
    name: snapshot.name,
    author: snapshot.author,
    kind: snapshot.kind ?? null,
    customTag: snapshot.customTag ?? null,
    coverUrl: snapshot.coverUrl ?? null,
    customCoverUrl: snapshot.customCoverUrl ?? null,
    intro: snapshot.intro ?? null,
    customIntro: snapshot.customIntro ?? null,
    remark: snapshot.remark ?? null,
    charset: snapshot.charset ?? null,
    type: snapshot.type,
    group: snapshot.group,
    isPrivate: snapshot.isPrivate,
    latestChapterTitle: snapshot.latestChapterTitle ?? null,
    latestChapterTime: snapshot.latestChapterTime,
    lastCheckTime: snapshot.lastCheckTime,
    lastCheckCount: snapshot.lastCheckCount,
    totalChapterNum: snapshot.totalChapterNum,
    durChapterTitle: snapshot.durChapterTitle ?? null,
    durChapterIndex: snapshot.durChapterIndex,
    durChapterPos: snapshot.durChapterPos,
    durChapterTime: snapshot.durChapterTime,
    wordCount: snapshot.wordCount ?? null,
    canUpdate: snapshot.canUpdate,
    disableReadRecord: snapshot.disableReadRecord,
    order: snapshot.order,
    originOrder: snapshot.originOrder,
    variable: snapshot.variable ?? null,
    readConfig: snapshot.readConfig ?? null,
    syncTime: snapshot.syncTime,
    listIntro: snapshot.listIntro ?? null,
    format: snapshot.format
  };
}

/** 上游 `MangaReaderUiState`（35 个字段，逐一照抄默认值）。 */
export interface MangaReaderUiState {
  bookName: string;
  bookAuthor: string;
  bookUrl: string;
  coverUrl: string | undefined;
  customCoverUrl: string | undefined;
  chapterName: string;
  chapterUrl: string | undefined;
  sourceName: string;
  sourceUrl: string | undefined;
  sourceType: number | undefined;
  sourceCustomButtonAvailable: boolean;
  changeSourceBook: MangaBookSnapshot | undefined;
  pages: MangaReaderItemUi[];
  currentItemIndex: number;
  footerItemIndex: number | undefined;
  currentPage: number;
  pageCount: number;
  chapterIndex: number;
  chapterCount: number;
  cacheAvailable: boolean;
  isLoading: boolean;
  isChapterLoading: boolean;
  pendingChapterIndex: number | undefined;
  navigationId: number;
  errorMessage: MangaReaderText | undefined;
  pendingMessages: MangaReaderMessage[];
  menuVisible: boolean;
  autoReadEnabled: boolean;
  activeSheet: MangaReaderSheet | undefined;
  activeDialog: MangaReaderDialog | undefined;
  settingsCategory: MangaReaderSettingsCategory | undefined;
  inBookshelf: boolean;
  confirmAddToShelf: boolean;
  scrollRequest: MangaScrollRequest | undefined;
  settings: MangaReaderSettings;
}

/** 页面加载状态四分支，上游 `MangaPageLoadState`（:97-108）。 */
export type MangaPageLoadStateKind = 'Queued' | 'Loading' | 'Ready' | 'Failed';

export interface MangaPageLoadState {
  kind: MangaPageLoadStateKind;
  /**
   * 下载百分比 0..100；服务端未返回 Content-Length 时为 undefined，
   * 此时界面退回不确定进度（只转圈，不显示数字）。
   */
  progress: number | undefined;
  message: string | undefined;
}

export function mangaPageLoadQueued(): MangaPageLoadState {
  return { kind: 'Queued', progress: undefined, message: undefined };
}

export function mangaPageLoadLoading(progress?: number): MangaPageLoadState {
  return { kind: 'Loading', progress: progress, message: undefined };
}

export function mangaPageLoadReady(): MangaPageLoadState {
  return { kind: 'Ready', progress: undefined, message: undefined };
}

export function mangaPageLoadFailed(message?: string): MangaPageLoadState {
  return { kind: 'Failed', progress: undefined, message: message };
}

/**
 * 阅读器列表项三分支，上游 `MangaReaderItemUi`（:55-94）。
 *
 * ArkTS 不支持带字段的判别联合继承，这里用 `kind` 收拢成单一接口，
 * 未使用的字段留 `undefined`；`mangaReaderItemIsPage(item)` 等判定函数代替 `is` 检查。
 */
export type MangaReaderItemKind = 'Page' | 'ChapterEdge' | 'ChapterTransition';

export interface MangaReaderItemUi {
  kind: MangaReaderItemKind;
  key: string;
  /** Page：图片地址。 */
  imageUrl: string;
  /** Page：所属书地址（与 `MangaPageRequestId.bookUrl` 同源）。 */
  bookUrl: string;
  chapterIndex: number;
  chapterCount: number;
  /** Page：章内页码。 */
  pageIndex: number;
  pageCount: number;
  chapterName: string;
  /** Page：章节主题（书源给的补充说明）。 */
  chapterSubject: string;
  /** Page：加载状态。 */
  loadState: MangaPageLoadState;
  /** Page：重试代次，每次重试 +1，用来作废旧回调。 */
  retryRevision: number;
  /** ChapterEdge：提示文案。 */
  message: string;
  /** ChapterEdge：是否显示为加载中。 */
  loading: boolean;
  /** ChapterEdge / ChapterTransition：点重试要加载的章节序号。 */
  retryChapterIndex: number | undefined;
  /** ChapterEdge：是否整屏显示。 */
  fullScreen: boolean;
  /** ChapterTransition：方向。 */
  direction: MangaChapterTransitionDirection | undefined;
  /** ChapterTransition：目标章节序号（越界时为 undefined）。 */
  targetChapterIndex: number | undefined;
  /** ChapterTransition：当前章节名。 */
  currentChapterName: string;
  /** ChapterTransition：目标章节名。 */
  targetChapterName: string | undefined;
  /** ChapterTransition：目标章节状态。 */
  targetStatus: MangaChapterTransitionStatus | undefined;
  /** ChapterTransition：状态说明（加载中/失败原因）。 */
  statusMessage: string | undefined;
}

/** 构造一个 Page 项。 */
export function mangaReaderItemPage(
  key: string,
  imageUrl: string,
  bookUrl: string,
  chapterIndex: number,
  chapterCount: number,
  pageIndex: number,
  pageCount: number,
  chapterName: string,
  chapterSubject: string,
  loadState: MangaPageLoadState,
  retryRevision: number
): MangaReaderItemUi {
  return {
    kind: 'Page',
    key: key,
    imageUrl: imageUrl,
    bookUrl: bookUrl,
    chapterIndex: chapterIndex,
    chapterCount: chapterCount,
    pageIndex: pageIndex,
    pageCount: pageCount,
    chapterName: chapterName,
    chapterSubject: chapterSubject,
    loadState: loadState,
    retryRevision: retryRevision,
    message: '',
    loading: false,
    retryChapterIndex: undefined,
    fullScreen: false,
    direction: undefined,
    targetChapterIndex: undefined,
    currentChapterName: '',
    targetChapterName: undefined,
    targetStatus: undefined,
    statusMessage: undefined
  };
}

/** 构造一个 ChapterEdge 项（卷首页/章尾提示）。 */
export function mangaReaderItemChapterEdge(
  key: string,
  message: string,
  loading: boolean,
  retryChapterIndex: number | undefined,
  fullScreen: boolean
): MangaReaderItemUi {
  return {
    kind: 'ChapterEdge',
    key: key,
    imageUrl: '',
    bookUrl: '',
    chapterIndex: -1,
    chapterCount: 0,
    pageIndex: 0,
    pageCount: 0,
    chapterName: '',
    chapterSubject: '',
    loadState: mangaPageLoadQueued(),
    retryRevision: 0,
    message: message,
    loading: loading,
    retryChapterIndex: retryChapterIndex,
    fullScreen: fullScreen,
    direction: undefined,
    targetChapterIndex: undefined,
    currentChapterName: '',
    targetChapterName: undefined,
    targetStatus: undefined,
    statusMessage: undefined
  };
}

/** 构造一个 ChapterTransition 项（章与章之间的明确边界）。 */
export function mangaReaderItemChapterTransition(
  key: string,
  direction: MangaChapterTransitionDirection,
  targetChapterIndex: number | undefined,
  currentChapterName: string,
  targetChapterName: string | undefined,
  targetStatus: MangaChapterTransitionStatus,
  statusMessage: string | undefined,
  retryChapterIndex: number | undefined
): MangaReaderItemUi {
  return {
    kind: 'ChapterTransition',
    key: key,
    imageUrl: '',
    bookUrl: '',
    chapterIndex: -1,
    chapterCount: 0,
    pageIndex: 0,
    pageCount: 0,
    chapterName: '',
    chapterSubject: '',
    loadState: mangaPageLoadQueued(),
    retryRevision: 0,
    message: '',
    loading: false,
    retryChapterIndex: retryChapterIndex,
    fullScreen: false,
    direction: direction,
    targetChapterIndex: targetChapterIndex,
    currentChapterName: currentChapterName,
    targetChapterName: targetChapterName,
    targetStatus: targetStatus,
    statusMessage: statusMessage
  };
}

/** 代替上游 `is MangaReaderItemUi.Page`。 */
export function mangaReaderItemIsPage(item: MangaReaderItemUi): boolean {
  return item.kind === 'Page';
}

/** 章间过渡方向，上游 `MangaChapterTransitionDirection`（:111）。 */
export type MangaChapterTransitionDirection = 'PREVIOUS' | 'NEXT';

/** 章间过渡目标状态，上游 `MangaChapterTransitionStatus`（:114）。 */
export type MangaChapterTransitionStatus =
  | 'WAITING'
  | 'LOADING'
  | 'READY'
  | 'FAILED'
  | 'UNAVAILABLE';

/**
 * 阅读器运行时设置，上游 `MangaReaderSettings`（:117-170，52 个字段）。
 *
 * **与 `domain/model/settings/MangaSettings.ets` 是两层东西**：那份是全局偏好
 * （`data/MangaSettingsRepository.ets` 的 46 个 `KEY_*` 键），本份是
 * `MangaReaderViewModel.readSettings()` 从全局偏好 + 书级覆盖 + `colorFilter`/`footerConfig`
 * 两段 JSON 合成出来的运行时快照。字段名与默认值逐项照抄上游。
 */
export interface MangaReaderSettings {
  scrollMode: number;
  sidePaddingPercent: number;
  /** ARGB 颜色；上游 `Color.Black` = 0xFF000000。 */
  backgroundColor: number;
  autoBackground: boolean;
  pageScaleType: number;
  zoomStartPosition: number;
  widePageMode: number;
  doublePageMode: number;
  doublePageCoverSingle: boolean;
  doublePageInvert: boolean;
  doublePageShift: boolean;
  disableScale: boolean;
  disableScrollAnimation: boolean;
  disableCrossFade: boolean;
  disableClickScroll: boolean;
  longPressEnabled: boolean;
  preDownloadCount: number;
  chapterPrefetchCount: number;
  previousChapterPrefetchCount: number;
  autoOfflineCache: boolean;
  autoReadSpeed: number;
  volumeKeyPage: boolean;
  reverseVolumeKeyPage: boolean;
  hideMangaTitle: boolean;
  autoBrightness: boolean;
  brightness: number;
  enableGray: boolean;
  enableEInk: boolean;
  eInkThreshold: number;
  filterRed: number;
  filterGreen: number;
  filterBlue: number;
  filterAlpha: number;
  hideFooter: boolean;
  hideChapterName: boolean;
  hidePageNumber: boolean;
  hidePageNumberLabel: boolean;
  hideChapter: boolean;
  hideChapterLabel: boolean;
  hideProgress: boolean;
  hideProgressLabel: boolean;
  footerAlignment: number;
  menuTopBarLiquidGlass: boolean;
  menuBottomBarLiquidGlass: boolean;
  menuBottomBarFloating: boolean;
  menuBottomBarBlur: boolean;
  menuTopBarCompact: boolean;
  menuColorSource: number;
  /** ARGB；上游 `Color(0xFF6750A4)`。 */
  menuSeedColor: number;
  menuPaletteStyle: string;
  sourceOrigin: string | undefined;
  clickActions: number[];
}

/** 上游 `MangaReaderSettings()` 默认值，逐项照抄。 */
export function mangaReaderSettingsDefault(): MangaReaderSettings {
  return {
    scrollMode: MANGA_SCROLL_WEBTOON,
    sidePaddingPercent: 0,
    backgroundColor: 0xFF000000,
    autoBackground: false,
    pageScaleType: 0,
    zoomStartPosition: 0,
    widePageMode: 0,
    doublePageMode: 0,
    doublePageCoverSingle: true,
    doublePageInvert: false,
    doublePageShift: false,
    disableScale: true,
    disableScrollAnimation: false,
    disableCrossFade: false,
    disableClickScroll: false,
    longPressEnabled: true,
    preDownloadCount: 10,
    chapterPrefetchCount: 0,
    previousChapterPrefetchCount: 0,
    autoOfflineCache: false,
    autoReadSpeed: 3,
    volumeKeyPage: false,
    reverseVolumeKeyPage: false,
    hideMangaTitle: false,
    autoBrightness: true,
    brightness: 0,
    enableGray: false,
    enableEInk: false,
    eInkThreshold: 150,
    filterRed: 0,
    filterGreen: 0,
    filterBlue: 0,
    filterAlpha: 0,
    hideFooter: false,
    hideChapterName: false,
    hidePageNumber: false,
    hidePageNumberLabel: false,
    hideChapter: false,
    hideChapterLabel: false,
    hideProgress: false,
    hideProgressLabel: false,
    footerAlignment: 0,
    menuTopBarLiquidGlass: false,
    menuBottomBarLiquidGlass: false,
    menuBottomBarFloating: true,
    menuBottomBarBlur: false,
    menuTopBarCompact: false,
    menuColorSource: 0,
    menuSeedColor: 0xFF6750A4,
    menuPaletteStyle: 'tonalSpot',
    sourceOrigin: undefined,
    clickActions: [-1, -1, 1, 2, 0, 1, 2, 1, 1]
  };
}

/** 程序化滚动请求，上游 `MangaScrollRequest`（:173）。 */
export interface MangaScrollRequest {
  id: number;
  itemIndex: number;
  animated: boolean;
}

export function mangaScrollRequest(id: number, itemIndex: number, animated: boolean): MangaScrollRequest {
  return { id: id, itemIndex: itemIndex, animated: animated };
}

/** 待展示消息，上游 `MangaReaderMessage`（:176-179）。 */
export interface MangaReaderMessage {
  id: number;
  content: MangaReaderText;
}

/** 可本地化文本两分支，上游 `MangaReaderText`（:182-189）。 */
export type MangaReaderTextKind = 'Resource' | 'Dynamic';

export interface MangaReaderText {
  kind: MangaReaderTextKind;
  /** Resource：资源语义键（上游是 `@StringRes resId`，本地无 R 常量表）。 */
  resourceKey: string;
  /** Resource：格式化参数。 */
  args: string[];
  /** Dynamic：已经拼好的文案。 */
  value: string;
}

export function mangaReaderTextResource(resourceKey: string, args: string[]): MangaReaderText {
  return { kind: 'Resource', resourceKey: resourceKey, args: args, value: '' };
}

export function mangaReaderTextDynamic(value: string): MangaReaderText {
  return { kind: 'Dynamic', resourceKey: '', args: [], value: value };
}

/** 上游 `MangaReaderUiState` 的默认值。 */
export function emptyMangaReaderUiState(): MangaReaderUiState {
  return {
    bookName: '',
    bookAuthor: '',
    bookUrl: '',
    coverUrl: undefined,
    customCoverUrl: undefined,
    chapterName: '',
    chapterUrl: undefined,
    sourceName: '',
    sourceUrl: undefined,
    sourceType: undefined,
    sourceCustomButtonAvailable: false,
    changeSourceBook: undefined,
    pages: [],
    currentItemIndex: 0,
    footerItemIndex: undefined,
    currentPage: 0,
    pageCount: 0,
    chapterIndex: 0,
    chapterCount: 0,
    cacheAvailable: false,
    isLoading: true,
    isChapterLoading: false,
    pendingChapterIndex: undefined,
    navigationId: 0,
    errorMessage: undefined,
    pendingMessages: [],
    menuVisible: false,
    autoReadEnabled: false,
    activeSheet: undefined,
    activeDialog: undefined,
    settingsCategory: undefined,
    inBookshelf: true,
    confirmAddToShelf: true,
    scrollRequest: undefined,
    settings: mangaReaderSettingsDefault()
  };
}

/** 底部/侧边面板五分支，上游 `MangaReaderSheet`（:282-292）。 */
export type MangaReaderSheetKind = 'Catalog' | 'ChangeSource' | 'SourceActions' | 'CacheActions' | 'PageActions';

export interface MangaReaderSheet {
  kind: MangaReaderSheetKind;
  /** PageActions：长按的那张图。 */
  pageKey: string;
  /** PageActions：跨页模式下的配对图。 */
  companionPageKey: string | undefined;
  /** PageActions：配对图是否在前。 */
  companionBeforePage: boolean;
}

export function mangaReaderSheetCatalog(): MangaReaderSheet {
  return { kind: 'Catalog', pageKey: '', companionPageKey: undefined, companionBeforePage: false };
}

export function mangaReaderSheetChangeSource(): MangaReaderSheet {
  return { kind: 'ChangeSource', pageKey: '', companionPageKey: undefined, companionBeforePage: false };
}

export function mangaReaderSheetSourceActions(): MangaReaderSheet {
  return { kind: 'SourceActions', pageKey: '', companionPageKey: undefined, companionBeforePage: false };
}

export function mangaReaderSheetCacheActions(): MangaReaderSheet {
  return { kind: 'CacheActions', pageKey: '', companionPageKey: undefined, companionBeforePage: false };
}

export function mangaReaderSheetPageActions(
  pageKey: string,
  companionPageKey: string | undefined,
  companionBeforePage: boolean
): MangaReaderSheet {
  return {
    kind: 'PageActions',
    pageKey: pageKey,
    companionPageKey: companionPageKey,
    companionBeforePage: companionBeforePage
  };
}

/** 长按图片菜单的动作，上游 `MangaPageAction`（:294）。 */
export type MangaPageAction = 'SAVE' | 'SAVE_SPREAD' | 'SHARE' | 'SHARE_SPREAD' | 'COPY' | 'COPY_SPREAD' | 'SET_COVER';

/** 离线缓存范围，上游 `MangaCacheSelection`（:296）。 */
export type MangaCacheSelection = 'CURRENT' | 'FOLLOWING' | 'ALL';

/** 设置页分类，上游 `MangaReaderSettingsCategory`（:298）。 */
export type MangaReaderSettingsCategory = 'READER' | 'FOOTER' | 'MENU' | 'FILTER' | 'CLICK_ACTIONS' | 'AUTO_READ';

/** 对话框三分支，上游 `MangaReaderDialog`（:300-304）。 */
export type MangaReaderDialogKind = 'AddToShelf' | 'ConfirmPay' | 'ConfirmProgress';

export interface MangaReaderDialog {
  kind: MangaReaderDialogKind;
  /** ConfirmPay：章节名。 */
  chapterName: string;
  /** ConfirmProgress：远端进度。 */
  progress: BookProgress | undefined;
}

export function mangaReaderDialogAddToShelf(): MangaReaderDialog {
  return { kind: 'AddToShelf', chapterName: '', progress: undefined };
}

export function mangaReaderDialogConfirmPay(chapterName: string): MangaReaderDialog {
  return { kind: 'ConfirmPay', chapterName: chapterName, progress: undefined };
}

export function mangaReaderDialogConfirmProgress(progress: BookProgress): MangaReaderDialog {
  return { kind: 'ConfirmProgress', chapterName: '', progress: progress };
}

/** 设置项键，上游 `MangaReaderSettingKey`（:306-358，51 项）。 */
export type MangaReaderSettingKey =
  | 'SCROLL_MODE'
  | 'SIDE_PADDING'
  | 'BACKGROUND_RED'
  | 'BACKGROUND_GREEN'
  | 'BACKGROUND_BLUE'
  | 'AUTO_BACKGROUND'
  | 'PAGE_SCALE_TYPE'
  | 'ZOOM_START_POSITION'
  | 'WIDE_PAGE_MODE'
  | 'DOUBLE_PAGE_MODE'
  | 'DOUBLE_PAGE_COVER_SINGLE'
  | 'DOUBLE_PAGE_INVERT'
  | 'DOUBLE_PAGE_SHIFT'
  | 'DISABLE_SCALE'
  | 'DISABLE_SCROLL_ANIMATION'
  | 'DISABLE_CROSS_FADE'
  | 'DISABLE_CLICK_SCROLL'
  | 'LONG_PRESS'
  | 'PRE_DOWNLOAD'
  | 'CHAPTER_PREFETCH'
  | 'CHAPTER_PREFETCH_PREV'
  | 'AUTO_OFFLINE_CACHE'
  | 'AUTO_READ_SPEED'
  | 'VOLUME_KEY_PAGE'
  | 'REVERSE_VOLUME_KEY_PAGE'
  | 'HIDE_MANGA_TITLE'
  | 'ENABLE_GRAY'
  | 'ENABLE_EINK'
  | 'EINK_THRESHOLD'
  | 'FILTER_RED'
  | 'FILTER_GREEN'
  | 'FILTER_BLUE'
  | 'FILTER_ALPHA'
  | 'AUTO_BRIGHTNESS'
  | 'BRIGHTNESS'
  | 'HIDE_FOOTER'
  | 'HIDE_CHAPTER_NAME'
  | 'HIDE_PAGE_NUMBER'
  | 'HIDE_PAGE_NUMBER_LABEL'
  | 'HIDE_CHAPTER'
  | 'HIDE_CHAPTER_LABEL'
  | 'HIDE_PROGRESS'
  | 'HIDE_PROGRESS_LABEL'
  | 'FOOTER_ALIGNMENT'
  | 'MENU_TOP_BAR_LIQUID_GLASS'
  | 'MENU_BOTTOM_BAR_LIQUID_GLASS'
  | 'MENU_BOTTOM_BAR_FLOATING'
  | 'MENU_BOTTOM_BAR_BLUR'
  | 'MENU_TOP_BAR_COMPACT'
  | 'MENU_COLOR_SOURCE'
  | 'MENU_SEED_COLOR';

/**
 * 用户意图，上游 `MangaReaderIntent`（:191-280，56 支）。
 *
 * 字段收拢到统一槽位，每个 kind 一个工厂函数：
 * `textValue` / `secondText` 存字符串，`numberValue` / `secondNumber` 存整数，
 * `boolValue` 存开关，其余为结构化载荷。
 */
export type MangaReaderIntentKind =
  | 'Initialize'
  | 'ResumeSession'
  | 'PauseSession'
  | 'NetworkAvailable'
  | 'RefreshBookSource'
  | 'ReloadContent'
  | 'ApplyReadingProgress'
  | 'OpenChapter'
  | 'ChangeSourceBook'
  | 'AddExternalBookToShelf'
  | 'AddCurrentBookToShelf'
  | 'DiscardCurrentBookAndExit'
  | 'DismissDialog'
  | 'DisableCurrentSource'
  | 'RequestPayCurrentChapter'
  | 'PayCurrentChapter'
  | 'OpenSourceLogin'
  | 'OpenSourceEdit'
  | 'SourceCustomButton'
  | 'BackPressed'
  | 'CloseReader'
  | 'ToggleMenu'
  | 'HideMenu'
  | 'Retry'
  | 'PreviousChapter'
  | 'NextChapter'
  | 'OpenCatalog'
  | 'OpenBookInfo'
  | 'OpenChapterUrl'
  | 'ChangeSource'
  | 'RefreshChapter'
  | 'OpenSettings'
  | 'CloseSettings'
  | 'OpenSourceActions'
  | 'OpenCacheActions'
  | 'CacheChapters'
  | 'ToggleAutoRead'
  | 'DismissSheet'
  | 'UpdateSetting'
  | 'UpdateMenuPaletteStyle'
  | 'UpdateClickAction'
  | 'RetryChapter'
  | 'RequestAdjacentChapter'
  | 'PageLoadStarted'
  | 'PageLoadSucceeded'
  | 'PageLoadFailed'
  | 'RetryPage'
  | 'RetryFailedPagesInChapter'
  | 'PageStep'
  | 'SeekToPage'
  | 'VisibleItemChanged'
  | 'FooterItemChanged'
  | 'PagerScrollChanged'
  | 'LongPressPage'
  | 'ExecutePageAction'
  | 'MessageShown';

export interface MangaReaderIntent {
  kind: MangaReaderIntentKind;
  textValue: string;
  secondText: string;
  numberValue: number;
  secondNumber: number;
  thirdNumber: number;
  fourthNumber: number;
  boolValue: boolean;
  /** Initialize：书地址（可空，空表示沿用当前书）。 */
  bookUrl: string | undefined;
  /** ChangeSourceBook / AddExternalBookToShelf：目标书。 */
  book: Book | undefined;
  /** ChangeSourceBook / AddExternalBookToShelf：目标目录。 */
  toc: BookChapter[];
  /** ApplyReadingProgress / 进度相关。 */
  progress: BookProgress | undefined;
  /** OpenSettings：设置分类。 */
  settingsCategory: MangaReaderSettingsCategory | undefined;
  /** CacheChapters：缓存范围。 */
  cacheSelection: MangaCacheSelection | undefined;
  /** UpdateSetting：设置项键。 */
  settingKey: MangaReaderSettingKey | undefined;
  /** ExecutePageAction：长按菜单动作。 */
  pageAction: MangaPageAction | undefined;
  /** 页面加载回调携带的请求标识。 */
  requestId: MangaPageRequestId | undefined;
}

function mangaReaderIntentBase(kind: MangaReaderIntentKind): MangaReaderIntent {
  return {
    kind: kind,
    textValue: '',
    secondText: '',
    numberValue: 0,
    secondNumber: 0,
    thirdNumber: 0,
    fourthNumber: 0,
    boolValue: false,
    bookUrl: undefined,
    book: undefined,
    toc: [],
    progress: undefined,
    settingsCategory: undefined,
    cacheSelection: undefined,
    settingKey: undefined,
    pageAction: undefined,
    requestId: undefined
  };
}

/** 无载荷的 30 支：`ResumeSession` / `PauseSession` / `NetworkAvailable` / `RefreshBookSource` /
 *  `ReloadContent` / `AddCurrentBookToShelf` / `DiscardCurrentBookAndExit` / `DismissDialog` /
 *  `DisableCurrentSource` / `RequestPayCurrentChapter` / `PayCurrentChapter` / `OpenSourceLogin` /
 *  `OpenSourceEdit` / `BackPressed` / `CloseReader` / `ToggleMenu` / `HideMenu` / `Retry` /
 *  `PreviousChapter` / `NextChapter` / `OpenCatalog` / `OpenBookInfo` / `OpenChapterUrl` /
 *  `ChangeSource` / `RefreshChapter` / `CloseSettings` / `OpenSourceActions` / `OpenCacheActions` /
 *  `ToggleAutoRead` / `DismissSheet`。 */
export function mangaReaderIntentSimple(kind: MangaReaderIntentKind): MangaReaderIntent {
  return mangaReaderIntentBase(kind);
}

/** `Initialize(bookUrl, inBookshelf, chapterChanged)`。 */
export function mangaReaderIntentInitialize(
  bookUrl: string | undefined,
  inBookshelf: boolean,
  chapterChanged: boolean
): MangaReaderIntent {
  const intent = mangaReaderIntentBase('Initialize');
  intent.bookUrl = bookUrl;
  intent.boolValue = inBookshelf;
  intent.secondNumber = chapterChanged ? 1 : 0;
  return intent;
}

/** `ApplyReadingProgress(progress)`。 */
export function mangaReaderIntentApplyReadingProgress(progress: BookProgress): MangaReaderIntent {
  const intent = mangaReaderIntentBase('ApplyReadingProgress');
  intent.progress = progress;
  return intent;
}

/** `OpenChapter(chapterIndex, pageIndex)`。 */
export function mangaReaderIntentOpenChapter(chapterIndex: number, pageIndex: number): MangaReaderIntent {
  const intent = mangaReaderIntentBase('OpenChapter');
  intent.numberValue = chapterIndex;
  intent.secondNumber = pageIndex;
  return intent;
}

/** `ChangeSourceBook(book, toc)`。 */
export function mangaReaderIntentChangeSourceBook(book: Book, toc: BookChapter[]): MangaReaderIntent {
  const intent = mangaReaderIntentBase('ChangeSourceBook');
  intent.book = book;
  intent.toc = toc;
  return intent;
}

/** `AddExternalBookToShelf(book, toc)`。 */
export function mangaReaderIntentAddExternalBookToShelf(book: Book, toc: BookChapter[]): MangaReaderIntent {
  const intent = mangaReaderIntentBase('AddExternalBookToShelf');
  intent.book = book;
  intent.toc = toc;
  return intent;
}

/** `SourceCustomButton(longClick)`。 */
export function mangaReaderIntentSourceCustomButton(longClick: boolean): MangaReaderIntent {
  const intent = mangaReaderIntentBase('SourceCustomButton');
  intent.boolValue = longClick;
  return intent;
}

/** `OpenSettings(category)`。 */
export function mangaReaderIntentOpenSettings(category: MangaReaderSettingsCategory): MangaReaderIntent {
  const intent = mangaReaderIntentBase('OpenSettings');
  intent.settingsCategory = category;
  return intent;
}

/** `CacheChapters(selection)`。 */
export function mangaReaderIntentCacheChapters(selection: MangaCacheSelection): MangaReaderIntent {
  const intent = mangaReaderIntentBase('CacheChapters');
  intent.cacheSelection = selection;
  return intent;
}

/** `UpdateSetting(key, value)`。 */
export function mangaReaderIntentUpdateSetting(key: MangaReaderSettingKey, value: number): MangaReaderIntent {
  const intent = mangaReaderIntentBase('UpdateSetting');
  intent.settingKey = key;
  intent.numberValue = value;
  return intent;
}

/** `UpdateMenuPaletteStyle(value)`。 */
export function mangaReaderIntentUpdateMenuPaletteStyle(value: string): MangaReaderIntent {
  const intent = mangaReaderIntentBase('UpdateMenuPaletteStyle');
  intent.textValue = value;
  return intent;
}

/** `UpdateClickAction(index, action)`。 */
export function mangaReaderIntentUpdateClickAction(index: number, action: number): MangaReaderIntent {
  const intent = mangaReaderIntentBase('UpdateClickAction');
  intent.numberValue = index;
  intent.secondNumber = action;
  return intent;
}

/** `RetryChapter(chapterIndex)`。 */
export function mangaReaderIntentRetryChapter(chapterIndex: number): MangaReaderIntent {
  const intent = mangaReaderIntentBase('RetryChapter');
  intent.numberValue = chapterIndex;
  return intent;
}

/** `RequestAdjacentChapter(chapterIndex)`。 */
export function mangaReaderIntentRequestAdjacentChapter(chapterIndex: number): MangaReaderIntent {
  const intent = mangaReaderIntentBase('RequestAdjacentChapter');
  intent.numberValue = chapterIndex;
  return intent;
}

/** `PageLoadStarted(requestId, force)`。 */
export function mangaReaderIntentPageLoadStarted(requestId: MangaPageRequestId, force: boolean): MangaReaderIntent {
  const intent = mangaReaderIntentBase('PageLoadStarted');
  intent.requestId = requestId;
  intent.boolValue = force;
  return intent;
}

/** `PageLoadSucceeded(requestId)`。 */
export function mangaReaderIntentPageLoadSucceeded(requestId: MangaPageRequestId): MangaReaderIntent {
  const intent = mangaReaderIntentBase('PageLoadSucceeded');
  intent.requestId = requestId;
  return intent;
}

/** `PageLoadFailed(requestId, message)`。 */
export function mangaReaderIntentPageLoadFailed(
  requestId: MangaPageRequestId,
  message: string | undefined
): MangaReaderIntent {
  const intent = mangaReaderIntentBase('PageLoadFailed');
  intent.requestId = requestId;
  intent.textValue = message ?? '';
  return intent;
}

/** `RetryPage(key)`。 */
export function mangaReaderIntentRetryPage(key: string): MangaReaderIntent {
  const intent = mangaReaderIntentBase('RetryPage');
  intent.textValue = key;
  return intent;
}

/** `RetryFailedPagesInChapter(chapterIndex)`。 */
export function mangaReaderIntentRetryFailedPagesInChapter(chapterIndex: number): MangaReaderIntent {
  const intent = mangaReaderIntentBase('RetryFailedPagesInChapter');
  intent.numberValue = chapterIndex;
  return intent;
}

/** `PageStep(direction)`。 */
export function mangaReaderIntentPageStep(direction: number): MangaReaderIntent {
  const intent = mangaReaderIntentBase('PageStep');
  intent.numberValue = direction;
  return intent;
}

/** `SeekToPage(pageIndex)`。 */
export function mangaReaderIntentSeekToPage(pageIndex: number): MangaReaderIntent {
  const intent = mangaReaderIntentBase('SeekToPage');
  intent.numberValue = pageIndex;
  return intent;
}

/**
 * `VisibleItemChanged(itemIndex, firstItemIndex, lastItemIndex, currentChapterVisible, navigationId)`。
 *
 * 上游后两个参数默认取 `itemIndex`，这里由调用方显式传入。
 */
export function mangaReaderIntentVisibleItemChanged(
  itemIndex: number,
  firstItemIndex: number,
  lastItemIndex: number,
  currentChapterVisible: boolean,
  navigationId: number
): MangaReaderIntent {
  const intent = mangaReaderIntentBase('VisibleItemChanged');
  intent.numberValue = itemIndex;
  intent.secondNumber = firstItemIndex;
  intent.thirdNumber = lastItemIndex;
  intent.boolValue = currentChapterVisible;
  intent.fourthNumber = navigationId;
  return intent;
}

/** `FooterItemChanged(itemIndex, navigationId)`。 */
export function mangaReaderIntentFooterItemChanged(itemIndex: number, navigationId: number): MangaReaderIntent {
  const intent = mangaReaderIntentBase('FooterItemChanged');
  intent.numberValue = itemIndex;
  intent.secondNumber = navigationId;
  return intent;
}

/** `PagerScrollChanged(inProgress)`。 */
export function mangaReaderIntentPagerScrollChanged(inProgress: boolean): MangaReaderIntent {
  const intent = mangaReaderIntentBase('PagerScrollChanged');
  intent.boolValue = inProgress;
  return intent;
}

/** `LongPressPage(pageKey, companionPageKey, companionBeforePage)`。 */
export function mangaReaderIntentLongPressPage(
  pageKey: string,
  companionPageKey: string | undefined,
  companionBeforePage: boolean
): MangaReaderIntent {
  const intent = mangaReaderIntentBase('LongPressPage');
  intent.textValue = pageKey;
  intent.secondText = companionPageKey ?? '';
  intent.boolValue = companionBeforePage;
  return intent;
}

/** `ExecutePageAction(action)`。 */
export function mangaReaderIntentExecutePageAction(action: MangaPageAction): MangaReaderIntent {
  const intent = mangaReaderIntentBase('ExecutePageAction');
  intent.pageAction = action;
  return intent;
}

/** `MessageShown(id)`。 */
export function mangaReaderIntentMessageShown(id: number): MangaReaderIntent {
  const intent = mangaReaderIntentBase('MessageShown');
  intent.numberValue = id;
  return intent;
}

/** 页面跳转与外部动作，上游 `MangaReaderEffect`（:360-382，11 支）。 */
export type MangaReaderEffectKind =
  | 'Finish'
  | 'OpenBookInfo'
  | 'OpenChapterUrl'
  | 'OpenSourceLogin'
  | 'OpenSourceEdit'
  | 'RunSourceCustomButton'
  | 'OpenPaymentUrl'
  | 'SetWindowBrightness'
  | 'SetSystemBarsVisible'
  | 'ShareImage'
  | 'CopyImage';

export interface MangaReaderEffect {
  kind: MangaReaderEffectKind;
  /** Finish：书架是否有变化。 */
  boolValue: boolean;
  /** OpenChapterUrl / OpenPaymentUrl / ShareImage / CopyImage / OpenSourceLogin / OpenSourceEdit：地址或路径。 */
  textValue: string;
  /** OpenChapterUrl：是否走外部浏览器。 */
  secondBool: boolean;
  /** OpenPaymentUrl：书源信息。 */
  sourceOrigin: string | undefined;
  sourceName: string | undefined;
  sourceType: number | undefined;
  /** SetWindowBrightness。 */
  auto: boolean;
  brightness: number;
  /** RunSourceCustomButton。 */
  event: string;
  source: BookSource | undefined;
  book: Book | undefined;
  chapter: BookChapter | undefined;
}

function mangaReaderEffectBase(kind: MangaReaderEffectKind): MangaReaderEffect {
  return {
    kind: kind,
    boolValue: false,
    textValue: '',
    secondBool: false,
    sourceOrigin: undefined,
    sourceName: undefined,
    sourceType: undefined,
    auto: false,
    brightness: 0,
    event: '',
    source: undefined,
    book: undefined,
    chapter: undefined
  };
}

/** `Finish(bookshelfChanged)`。 */
export function mangaReaderEffectFinish(bookshelfChanged: boolean): MangaReaderEffect {
  const effect = mangaReaderEffectBase('Finish');
  effect.boolValue = bookshelfChanged;
  return effect;
}

/** `OpenBookInfo`。 */
export function mangaReaderEffectOpenBookInfo(): MangaReaderEffect {
  return mangaReaderEffectBase('OpenBookInfo');
}

/** `OpenChapterUrl(externalBrowser)`。 */
export function mangaReaderEffectOpenChapterUrl(externalBrowser: boolean): MangaReaderEffect {
  const effect = mangaReaderEffectBase('OpenChapterUrl');
  effect.secondBool = externalBrowser;
  return effect;
}

/** `OpenSourceLogin(sourceUrl)`。 */
export function mangaReaderEffectOpenSourceLogin(sourceUrl: string): MangaReaderEffect {
  const effect = mangaReaderEffectBase('OpenSourceLogin');
  effect.textValue = sourceUrl;
  return effect;
}

/** `OpenSourceEdit(sourceUrl)`。 */
export function mangaReaderEffectOpenSourceEdit(sourceUrl: string): MangaReaderEffect {
  const effect = mangaReaderEffectBase('OpenSourceEdit');
  effect.textValue = sourceUrl;
  return effect;
}

/** `RunSourceCustomButton(event, source, book, chapter)`。 */
export function mangaReaderEffectRunSourceCustomButton(
  event: string,
  source: BookSource,
  book: Book,
  chapter: BookChapter | undefined
): MangaReaderEffect {
  const effect = mangaReaderEffectBase('RunSourceCustomButton');
  effect.event = event;
  effect.source = source;
  effect.book = book;
  effect.chapter = chapter;
  return effect;
}

/** `OpenPaymentUrl(url, sourceOrigin, sourceName, sourceType)`。 */
export function mangaReaderEffectOpenPaymentUrl(
  url: string,
  sourceOrigin: string | undefined,
  sourceName: string | undefined,
  sourceType: number | undefined
): MangaReaderEffect {
  const effect = mangaReaderEffectBase('OpenPaymentUrl');
  effect.textValue = url;
  effect.sourceOrigin = sourceOrigin;
  effect.sourceName = sourceName;
  effect.sourceType = sourceType;
  return effect;
}

/** `SetWindowBrightness(auto, brightness)`。 */
export function mangaReaderEffectSetWindowBrightness(auto: boolean, brightness: number): MangaReaderEffect {
  const effect = mangaReaderEffectBase('SetWindowBrightness');
  effect.auto = auto;
  effect.brightness = brightness;
  return effect;
}

/** `SetSystemBarsVisible(visible)`。 */
export function mangaReaderEffectSetSystemBarsVisible(visible: boolean): MangaReaderEffect {
  const effect = mangaReaderEffectBase('SetSystemBarsVisible');
  effect.boolValue = visible;
  return effect;
}

/** `ShareImage(filePath)`。 */
export function mangaReaderEffectShareImage(filePath: string): MangaReaderEffect {
  const effect = mangaReaderEffectBase('ShareImage');
  effect.textValue = filePath;
  return effect;
}

/** `CopyImage(filePath)`。 */
export function mangaReaderEffectCopyImage(filePath: string): MangaReaderEffect {
  const effect = mangaReaderEffectBase('CopyImage');
  effect.textValue = filePath;
  return effect;
}

/**
 * 加载回调的身份标识，上游 `MangaPageRequestId`（:386）。
 *
 * 必须同时匹配书籍、页面与重试代次，否则旧回调会覆盖新图的状态。
 */
export interface MangaPageRequestId {
  bookUrl: string;
  key: string;
  retryRevision: number;
}

export function mangaPageRequestId(bookUrl: string, key: string, retryRevision: number): MangaPageRequestId {
  return { bookUrl: bookUrl, key: key, retryRevision: retryRevision };
}

/** 上游 `MangaReaderItemUi.Page.requestId` 扩展属性。 */
export function mangaPageRequestIdOf(item: MangaReaderItemUi): MangaPageRequestId {
  return mangaPageRequestId(item.bookUrl, item.key, item.retryRevision);
}

/**
 * 上游 `reduceImageLoad(requestId, next, force)`（:391-402）。
 *
 * 三条规则逐条照抄：
 *  1. `requestId` 不匹配 → 原样返回（旧回调作废）；
 *  2. 非 `force` 且目标是 `Loading`、当前已 `Ready` → 忽略（已加载完的图不回退成转圈）；
 *  3. 目标 `Loading` 时保留已有百分比（同图多个展示请求的 `onStart` 先后到达，
 *     直接塞 `Loading()` 会把已走到的进度清回「不确定」）。
 */
export function reduceMangaImageLoad(
  item: MangaReaderItemUi,
  requestId: MangaPageRequestId,
  next: MangaPageLoadState,
  force: boolean
): MangaReaderItemUi {
  // 上游这个扩展函数定义在 `MangaReaderItemUi.Page` 上，只有页项有加载状态。
  if (item.kind !== 'Page') {
    return item;
  }
  const current = mangaPageRequestIdOf(item);
  if (current.bookUrl !== requestId.bookUrl ||
    current.key !== requestId.key ||
    current.retryRevision !== requestId.retryRevision) {
    return item;
  }
  if (!force && next.kind === 'Loading' && item.loadState.kind === 'Ready') {
    return item;
  }
  let reduced = next;
  if (next.kind === 'Loading') {
    const previousProgress = item.loadState.kind === 'Loading' ? item.loadState.progress : undefined;
    reduced = mangaPageLoadLoading(previousProgress !== undefined ? previousProgress : next.progress);
  }
  return mangaReaderItemPage(
    item.key,
    item.imageUrl,
    item.bookUrl,
    item.chapterIndex,
    item.chapterCount,
    item.pageIndex,
    item.pageCount,
    item.chapterName,
    item.chapterSubject,
    reduced,
    item.retryRevision
  );
}
