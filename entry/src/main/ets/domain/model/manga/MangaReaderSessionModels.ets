/**
 * 由上游 `domain/model/manga/MangaReaderSessionModels.kt` 逐条转换。
 *
 * 转换约定：
 * - `@JvmInline value class MangaSessionId(val value: String)` → `type MangaSessionId = string`
 *   （本仓没有值类，字符串就是它的全部内容）。
 * - `sealed interface` 的每个变体 → 独立 interface + 判别字段 `kind`（ArkTS 不做判别联合收窄，
 *   用到的地方要显式断言，见 `MangaReaderSessionImpl`）。
 * - `Result<MangaChapterContent>` → `MangaChapterLoadResult`（成功带内容、失败带消息）。
 */

import { util } from '@kit.ArkTS';

/** 上游 `MangaSessionId`：会话标识，创建时取一个随机串。 */
export type MangaSessionId = string;

/** 上游 `MangaSessionId.create()`：`Uuid.random().toString()`。 */
export function createMangaSessionId(): MangaSessionId {
  return util.generateRandomUUID(false);
}

export interface MangaBookState {
  bookUrl: string;
  name: string;
  author: string;
  coverUrl: string | undefined;
  customCoverUrl: string | undefined;
  sourceOrigin: string | undefined;
  sourceName: string;
  sourceType: number | undefined;
  inBookshelf: boolean;
  scrollMode: number | undefined;
  sidePaddingDp: number | undefined;
  isLocal: boolean;
  /** 上游注释：保留目录标题，章节切换时在图片加载前就能显示章节名。 */
  chapterTitles: string[];
}

export interface MangaBookPresentation {
  scrollMode: number | undefined;
  sidePaddingDp: number | undefined;
}

export interface OpenedMangaBook {
  book: MangaBookState;
  chapterIndex: number;
  pageIndex: number;
  chapterCount: number;
  newerProgress?: MangaProgressState | undefined;
}

export interface MangaLoadToken {
  sessionId: MangaSessionId;
  revision: number;
  bookUrl: string;
  chapterIndex: number;
}

/** 上游 `MangaChapterState` 判别字段取值。 */
export const MANGA_CHAPTER_EMPTY: string = 'Empty';
export const MANGA_CHAPTER_LOADING: string = 'Loading';
export const MANGA_CHAPTER_READY: string = 'Ready';
export const MANGA_CHAPTER_FAILED: string = 'Failed';

/** 上游 `sealed interface MangaChapterState`。 */
export interface MangaChapterState {
  readonly kind: string;
}

/** 上游 `MangaChapterState.Empty`。 */
export interface MangaChapterEmptyState extends MangaChapterState {
  readonly kind: string;
}

/** 上游 `MangaChapterState.Loading(token)`。 */
export interface MangaChapterLoadingState extends MangaChapterState {
  readonly kind: string;
  token: MangaLoadToken;
}

/** 上游 `MangaChapterState.Ready(token, chapter)`。 */
export interface MangaChapterReadyState extends MangaChapterState {
  readonly kind: string;
  token: MangaLoadToken;
  chapter: MangaChapterContent;
}

/** 上游 `MangaChapterState.Failed(token, message, retryable = true)`。 */
export interface MangaChapterFailedState extends MangaChapterState {
  readonly kind: string;
  token: MangaLoadToken;
  message: string;
  retryable: boolean;
}

export function mangaChapterEmpty(): MangaChapterEmptyState {
  return { kind: MANGA_CHAPTER_EMPTY };
}

export function mangaChapterLoading(token: MangaLoadToken): MangaChapterLoadingState {
  return { kind: MANGA_CHAPTER_LOADING, token: token };
}

export function mangaChapterReady(token: MangaLoadToken, chapter: MangaChapterContent): MangaChapterReadyState {
  return { kind: MANGA_CHAPTER_READY, token: token, chapter: chapter };
}

export function mangaChapterFailed(token: MangaLoadToken, message: string,
  retryable: boolean = true): MangaChapterFailedState {
  return { kind: MANGA_CHAPTER_FAILED, token: token, message: message, retryable: retryable };
}

export interface MangaSessionState {
  sessionId: MangaSessionId;
  revision: number;
  book: MangaBookState | undefined;
  chapterIndex: number;
  pageIndex: number;
  chapterCount: number;
  previousChapter: MangaChapterState;
  currentChapter: MangaChapterState;
  nextChapter: MangaChapterState;
  resumed: boolean;
  openError: string | undefined;
}

/** 上游 `MangaSessionState.accepts(token)`：会话、修订号、书目三者全等才认。 */
export function mangaSessionAccepts(state: MangaSessionState, token: MangaLoadToken): boolean {
  if (token.sessionId !== state.sessionId || token.revision !== state.revision) {
    return false;
  }
  const book: MangaBookState | undefined = state.book;
  return book !== undefined && token.bookUrl === book.bookUrl;
}

/** 上游 `MangaSessionState.tokenFor(chapterIndex)`：没有书时返回 null。 */
export function mangaSessionTokenFor(state: MangaSessionState, chapterIndex: number): MangaLoadToken | undefined {
  const book: MangaBookState | undefined = state.book;
  if (book === undefined) {
    return undefined;
  }
  return {
    sessionId: state.sessionId,
    revision: state.revision,
    bookUrl: book.bookUrl,
    chapterIndex: chapterIndex
  };
}

/** 上游 `MangaSessionCommand` 判别字段取值。 */
export const MANGA_CMD_OPEN: string = 'Open';
export const MANGA_CMD_OPEN_CHAPTER: string = 'OpenChapter';
export const MANGA_CMD_PREVIOUS_CHAPTER: string = 'PreviousChapter';
export const MANGA_CMD_NEXT_CHAPTER: string = 'NextChapter';
export const MANGA_CMD_PROMOTE_VISIBLE_CHAPTER: string = 'PromoteVisibleChapter';
export const MANGA_CMD_VISIBLE_PAGE_CHANGED: string = 'VisiblePageChanged';
export const MANGA_CMD_PERSIST_VISIBLE_PROGRESS: string = 'PersistVisibleProgress';
export const MANGA_CMD_RETRY_CHAPTER: string = 'RetryChapter';
export const MANGA_CMD_REQUEST_ADJACENT_CHAPTER: string = 'RequestAdjacentChapter';
export const MANGA_CMD_PREFETCH_COUNT_CHANGED: string = 'PrefetchCountChanged';
export const MANGA_CMD_BOOK_PRESENTATION_OBSERVED: string = 'BookPresentationObserved';
export const MANGA_CMD_APPLY_PROGRESS: string = 'ApplyProgress';
export const MANGA_CMD_CHAPTER_LOADED: string = 'ChapterLoaded';
export const MANGA_CMD_RESUME: string = 'Resume';
export const MANGA_CMD_PAUSE: string = 'Pause';
export const MANGA_CMD_NETWORK_AVAILABLE: string = 'NetworkAvailable';
export const MANGA_CMD_CLOSE: string = 'Close';

/** 上游 `sealed interface MangaSessionCommand`。 */
export interface MangaSessionCommand {
  readonly kind: string;
}

/** 上游 `MangaSessionCommand.Open(bookUrl, inBookshelf, chapterChanged)`。 */
export interface MangaOpenCommand extends MangaSessionCommand {
  readonly kind: string;
  bookUrl: string | undefined;
  inBookshelf: boolean;
  chapterChanged: boolean;
}

/** 上游 `MangaSessionCommand.OpenChapter(chapterIndex, pageIndex = 0)`。 */
export interface MangaOpenChapterCommand extends MangaSessionCommand {
  readonly kind: string;
  chapterIndex: number;
  pageIndex: number;
}

/** 上游七个无参命令：`PreviousChapter` / `NextChapter` / `PersistVisibleProgress` /
 * `Resume` / `Pause` / `NetworkAvailable` / `Close`。 */
export interface MangaSimpleCommand extends MangaSessionCommand {
  readonly kind: string;
}

/** 上游 `PromoteVisibleChapter(chapterIndex, pageIndex)` / `VisiblePageChanged(...)`。 */
export interface MangaVisibleChapterCommand extends MangaSessionCommand {
  readonly kind: string;
  chapterIndex: number;
  pageIndex: number;
}

/** 上游 `RetryChapter(chapterIndex)` / `RequestAdjacentChapter(chapterIndex)`。 */
export interface MangaChapterCommand extends MangaSessionCommand {
  readonly kind: string;
  chapterIndex: number;
}

/** 上游 `PrefetchCountChanged(nextCount, prevCount, autoOfflineCache = true)`。 */
export interface MangaPrefetchCountCommand extends MangaSessionCommand {
  readonly kind: string;
  nextCount: number;
  prevCount: number;
  autoOfflineCache: boolean;
}

/** 上游 `BookPresentationObserved(bookUrl, presentation)`。 */
export interface MangaPresentationCommand extends MangaSessionCommand {
  readonly kind: string;
  bookUrl: string;
  presentation: MangaBookPresentation;
}

/** 上游 `ApplyProgress(progress)`。 */
export interface MangaApplyProgressCommand extends MangaSessionCommand {
  readonly kind: string;
  progress: MangaProgressState;
}

/** 上游 `ChapterLoaded(token, result: Result<MangaChapterContent>)` 的结果部分。 */
export interface MangaChapterLoadResult {
  ok: boolean;
  chapter?: MangaChapterContent | undefined;
  message?: string | undefined;
}

/** 上游 `ChapterLoaded(token, result)`。 */
export interface MangaChapterLoadedCommand extends MangaSessionCommand {
  readonly kind: string;
  token: MangaLoadToken;
  result: MangaChapterLoadResult;
}

/** 上游 `MangaSessionEvent` 判别字段取值。 */
export const MANGA_EVT_CONFIRM_PROGRESS: string = 'ConfirmProgress';
export const MANGA_EVT_MESSAGE: string = 'Message';
export const MANGA_EVT_OPEN_PAYMENT_URL: string = 'OpenPaymentUrl';

/** 上游 `sealed interface MangaSessionEvent`。 */
export interface MangaSessionEvent {
  readonly kind: string;
}

/** 上游 `MangaSessionEvent.ConfirmProgress(progress)`。 */
export interface MangaConfirmProgressEvent extends MangaSessionEvent {
  readonly kind: string;
  progress: MangaProgressState;
}

/** 上游 `MangaSessionEvent.Message(message)`。 */
export interface MangaMessageEvent extends MangaSessionEvent {
  readonly kind: string;
  message: string;
}

/** 上游 `MangaSessionEvent.OpenPaymentUrl(url, sourceOrigin, sourceName, sourceType)`。 */
export interface MangaOpenPaymentUrlEvent extends MangaSessionEvent {
  readonly kind: string;
  url: string;
  sourceOrigin: string | undefined;
  sourceName: string | undefined;
  sourceType: number | undefined;
}

export interface MangaProgressState {
  bookName: string;
  bookAuthor: string;
  chapterIndex: number;
  pageIndex: number;
  chapterTitle: string | undefined;
  updatedAt: number;
}

export interface MangaChapterContent {
  chapterIndex: number;
  chapterTitle: string;
  chapterUrl: string | undefined;
  pages: MangaPageContent[];
  isVolume: boolean;
  /** 章节主体（上游 `BookChapter.getFileName()` 去后缀）：在线原图据此落到缓存目录。 */
  chapterSubject: string;
}

export interface MangaPageContent {
  imageUrl: string;
  pageIndex: number;
  pageCount: number;
}
