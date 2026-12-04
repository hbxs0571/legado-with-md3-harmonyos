import { Book, BookChapter } from '../model/Book';
import { BookSource } from '../model/BookSource';
import { AudioPlay, isAudioBook } from '../model/AudioPlay';
import { AudioPlayMode, PlayStatus } from '../domain/contract/AudioPlayContract';
import { PlayerChapterRow } from '../pages/ReadAloudPlayerPage';
import { EventBus, EventUnsubscribe } from '../help/event/EventBusChannel';
import { appContainer } from '../di/AppContainer';
import { appContext } from '../di/AppContext';
import { AudioPlayService } from '../background/AudioPlayService';
import {
  AUDIO_DS, AUDIO_PROGRESS, AUDIO_SIZE, AUDIO_SPEED, AUDIO_STATE, AUDIO_SUB_TITLE, PLAY_MODE_CHANGED
} from '../constant/EventBus';

/**
 * 有声书播放页的状态协调器，逐项对应上游 `ui/book/audio/AudioPlayCoordinator.kt`（303 行）。
 *
 * ## 上游形态与本地等价物
 * 上游用 `MutableSharedFlow` / `MutableStateFlow` / `combine` 把「7 个 EventBus 通道 + 手动刷新 +
 * 章节列表 + 两个设置流」合成一条 `AudioPlaySourceState`。ArkTS 没有 Flow，本地改成：
 * - 事件订阅：`EventBus.observe` 订阅同样的 7 个通道，任一触发就通知宿主重取快照；
 * - 章节列表：不缓存成流，取快照时按当前书的章节列表现算（上游 `flatMapLatest` 的目的正是
 *   「换书才重建、每秒进度不重建」——本地由宿主只在事件到达时重取，同样满足）；
 * - 设置流：由 ViewModel 直接读 `OtherSettingsRepository` / `ReadAloudSettingsRepository`。
 *
 * ## 为什么单独成类而不是塞进 ViewModel
 * 上游分工是「Coordinator 管播放动作与快照，ViewModel 管 intent 派发与 UI 状态映射」。
 * 保持这条分工，播放动作（togglePlay / skipTo / setSpeed …）就能被别的入口复用
 * （例如将来的通知栏或桌面卡片），不必拖上整个 UI 状态。
 */

/** 上游 `AudioPlayCoordinator.kt:283 AudioPlayBookState`：17 个字段。 */
export class AudioPlayBookState {
  bookUrl: string = '';
  name: string = '';
  author: string = '';
  coverPath: string | undefined = undefined;
  sourceOrigin: string | undefined = undefined;
  chapterIndex: number = 0;
  chapterTitle: string = '';
  lyric: string | undefined = undefined;
  status: PlayStatus = PlayStatus.STOP;
  position: number = 0;
  duration: number = 0;
  speed: number = 1;
  timerMinutes: number = 0;
  playMode: AudioPlayMode = AudioPlayMode.LIST_END_STOP;
  canLogin: boolean = false;
  canPrevious: boolean = false;
  canNext: boolean = false;
}

/** 上游 `AudioPlayCoordinator.kt:295 AudioPlaySourceState`：书状态 + 章节列表 + 三处阅读配置。 */
export class AudioPlaySourceState {
  book: AudioPlayBookState = new AudioPlayBookState();
  chapters: PlayerChapterRow[] = [];
  wakeLockEnabled: boolean = false;
  mediaControlEnabled: boolean = false;
  openCredits: number = 0;
  closeCredits: number = 0;
  audioGain: number = 0;
}

/** 上游 `AudioPlayCoordinator.kt:66` 订阅的七个通道。 */
const LIVE_EVENT_TAGS: string[] = [
  AUDIO_STATE, AUDIO_SUB_TITLE, AUDIO_SIZE, AUDIO_PROGRESS, AUDIO_SPEED, AUDIO_DS, PLAY_MODE_CHANGED
];

export class AudioPlayCoordinator {
  private listener: (() => void) | undefined = undefined;
  private unsubscribes: EventUnsubscribe[] = [];
  private loading: boolean = false;
  /** 章节行缓存（上游 `chapters` 流的当前值）。 */
  private chapterRows: PlayerChapterRow[] = [];
  /** 上面这份行属于哪本书，用于对齐上游 `bookUrl.distinctUntilChanged()`。 */
  private chapterRowsBookUrl: string = '';

  /** 上游 `liveEvents`：订阅七个通道，任一到达就通知宿主重取快照。 */
  start(): void {
    if (this.unsubscribes.length > 0) {
      return;
    }
    for (const tag of LIVE_EVENT_TAGS) {
      this.unsubscribes.push(EventBus.observe(tag, (value: Object): void => {
        // 上游 `if (value is Float) AudioPlay.speed = value`：倍速由服务回报，回写模型。
        // 必须用 `applySpeedFromService`（只赋值不广播）——用 `setSpeed()` 会再 post 一次
        // `AUDIO_SPEED`，形成 `post → 回调 → setSpeed → post` 的无限递归，实测栈溢出崩溃。
        if (tag === AUDIO_SPEED && typeof value === 'number') {
          AudioPlay.applySpeedFromService(value);
        }
        this.notify();
      }, true));
    }
  }

  /**
   * 上游 `ViewModel.onCleared()` 里 `job.cancel()` 的等价物：退订七个通道。
   *
   * 名字不能叫 `stop()` —— 上游 `stop()` 是「停播放」这个业务动作，两个语义挤一个名字
   * 会变成重复实现（ArkTS 直接报 `Duplicate function implementation`）。
   */
  dispose(): void {
    for (const off of this.unsubscribes) {
      off();
    }
    this.unsubscribes = [];
    this.listener = undefined;
  }

  bindListener(listener: (() => void) | undefined): void {
    this.listener = listener;
  }

  /** 上游 `refreshRequests`：手动触发一次快照重取。 */
  refresh(): void {
    this.notify();
  }

  /** 上游 `loading` 状态：页面据此在播放键上转圈。 */
  setLoading(loading: boolean): void {
    this.loading = loading;
    this.notify();
  }

  isLoading(): boolean {
    return this.loading;
  }

  /** 上游 `snapshot()`：给 `stateIn` 的 initialValue 用，此时还没有章节列表。 */
  snapshot(): AudioPlaySourceState {
    const state = new AudioPlaySourceState();
    state.book = this.snapshotBook();
    return state;
  }

  /** 上游 `snapshotBook()`：从 `AudioPlay` 与当前书现取 17 个字段。 */
  snapshotBook(): AudioPlayBookState {
    const book = AudioPlay.book();
    const chapter = AudioPlay.durChapter();
    const source = AudioPlay.bookSource();
    const state = new AudioPlayBookState();
    state.bookUrl = book === undefined ? '' : bookUrlOfBook(book);
    state.name = book === undefined ? '' : book.title;
    state.author = book === undefined ? '' : book.author;
    // 上游 `book?.getDisplayCover()`：自定义封面优先（BookExtensions.kt:getDisplayCover）。
    state.coverPath = book === undefined ? undefined : displayCoverOf(book);
    state.sourceOrigin = book === undefined ? undefined : book.origin;
    state.chapterIndex = AudioPlay.durChapterIndex();
    state.chapterTitle = chapter === undefined ? '' : chapter.title;
    state.lyric = lyricOfChapter(chapter) ?? AudioPlay.durLyric();
    state.status = AudioPlay.status();
    state.position = AudioPlay.durChapterPos();
    state.duration = AudioPlay.durAudioSize();
    state.speed = AudioPlay.speed();
    state.timerMinutes = timerMinutesOf();
    state.playMode = AudioPlay.playMode();
    state.canLogin = source !== undefined && source.loginUrl !== undefined &&
      source.loginUrl !== null && source.loginUrl.length > 0;
    state.canPrevious = AudioPlay.durChapterIndex() > 0;
    state.canNext = AudioPlay.durChapterIndex() < AudioPlay.simulatedChapterSize() - 1;
    return state;
  }

  /**
   * 上游 `chapters` 流：`bookRepository.flowChapters(bookUrl)` 从**数据库**取章节列表
   * （`AudioPlayCoordinator.kt:97-100`，`bookUrl.distinctUntilChanged().flatMapLatest { ... }`）。
   *
   * 本地不能读 `cachedChapters()`——那是内存缓存，只有 `loadChapters()` 跑过才有值；
   * 冷启动直接进播放页时缓存是空的，目录页会显示「目录列表为空」。
   * 所以这里由 `loadChapters()` 异步从库里填 `chapterRows`，本方法只做同步投影。
   */
  chapters(): PlayerChapterRow[] {
    return this.chapterRows.slice();
  }

  /**
   * 从数据库重取章节列表（上游 `flowChapters` 的一次性等价物）。
   *
   * `bookUrl` 与上次相同且已有行时直接返回——上游靠 `distinctUntilChanged` 避免
   * 每秒 `AUDIO_PROGRESS` 回调都重建整个列表。
   */
  async loadChapters(force: boolean = false): Promise<void> {
    const book = AudioPlay.book();
    if (book === undefined) {
      this.chapterRows = [];
      this.chapterRowsBookUrl = '';
      return;
    }
    const bookUrl = bookUrlOfBook(book);
    if (bookUrl.length === 0) {
      this.chapterRows = [];
      this.chapterRowsBookUrl = '';
      return;
    }
    if (!force && this.chapterRowsBookUrl === bookUrl && this.chapterRows.length > 0) {
      return;
    }
    const chapters: BookChapter[] = await appContainer().book.getChapterList(appContext(), bookUrl);
    const rows: PlayerChapterRow[] = [];
    for (const chapter of chapters) {
      rows.push({
        index: chapter.index,
        title: chapter.title,
        isVolume: chapter.isVolume,
        tocLevel: chapter.tocLevel
      });
    }
    this.chapterRows = rows;
    this.chapterRowsBookUrl = bookUrl;
    this.notify();
  }

  // ---- 动作（逐条对齐上游 AudioPlayCoordinator） ----

  /** 上游 `togglePlay()`：播放中→暂停、暂停→续播、其余→取地址后播。 */
  togglePlay(): void {
    switch (AudioPlay.status()) {
      case PlayStatus.PLAY:
        AudioPlay.pause();
        break;
      case PlayStatus.PAUSE:
        AudioPlay.resume();
        break;
      default:
        AudioPlay.loadOrUpPlayUrl();
        break;
    }
  }

  /** 上游 `prepareBook(bookUrl)`：让播放胶囊提前准备这本书。 */
  prepareBook(bookUrl: string): void {
    appContainer().playbackCapsuleGateway.prepareAudioBook(bookUrl);
  }

  /** 上游 `stop()`：清掉胶囊的预备态，再停播放。 */
  stop(): void {
    const book = AudioPlay.book();
    if (book !== undefined) {
      appContainer().playbackCapsuleGateway.clearPreparedAudioBook(bookUrlOfBook(book));
    }
    void AudioPlay.stop();
  }

  previous(): void {
    AudioPlay.prev();
  }

  next(): void {
    AudioPlay.next();
  }

  skipTo(index: number): void {
    AudioPlay.skipTo(index);
  }

  seekTo(positionMs: number): void {
    AudioPlay.adjustProgress(positionMs);
  }

  changePlayMode(): void {
    AudioPlay.changePlayMode();
  }

  /**
   * 上游 `setSpeed(value)`：`AudioPlay.speed = value; AudioPlay.adjustSpeed(value)`。
   *
   * 第一步在上游是裸赋值；本地 `AudioPlay.setSpeed()` 会顺带 post 一次 `AUDIO_SPEED`，
   * 而 `adjustSpeed()` 到服务里还会再 post 一次（上游 `upSpeed()` 的 `postEvent`），
   * 于是同一次操作广播两遍。这里用只赋值不广播的入口，让广播次数与上游一致（一次）。
   */
  setSpeed(value: number): void {
    AudioPlay.applySpeedFromService(value);
    AudioPlay.adjustSpeed(value);
  }

  setTimer(minutes: number): void {
    AudioPlay.setTimer(minutes);
  }

  /** 上游 `setOpenCredits(seconds)`：`coerceIn(0, 180)` 后落盘。 */
  setOpenCredits(seconds: number): void {
    const book = AudioPlay.book();
    if (book === undefined) {
      return;
    }
    book.openCredits = Math.min(180, Math.max(0, Math.trunc(seconds)));
    void persistBook(book);
    this.notify();
  }

  /** 上游 `setCloseCredits(seconds)`。 */
  setCloseCredits(seconds: number): void {
    const book = AudioPlay.book();
    if (book === undefined) {
      return;
    }
    book.closeCredits = Math.min(180, Math.max(0, Math.trunc(seconds)));
    void persistBook(book);
    this.notify();
  }

  setAudioGain(gainMb: number): void {
    AudioPlay.adjustGain(gainMb);
    this.notify();
  }

  /** 上游 `refreshBookSource()`：书源被编辑后重新取一次（登录态/规则可能变了）。 */
  refreshBookSource(): void {
    const book = AudioPlay.book();
    if (book === undefined) {
      return;
    }
    AudioPlay.refreshBookSource();
    this.notify();
  }

  private notify(): void {
    const listener = this.listener;
    if (listener !== undefined) {
      listener();
    }
  }
}

/** 上游 `book.bookUrl`。 */
export function bookUrlOfBook(book: Book): string {
  return book.contentPath ?? book.androidOriginalPath ?? '';
}

/**
 * 上游 `Book.getDisplayCover()`（`BookExtensions.kt`）：
 * 有自定义封面用自定义，否则用书源自带的封面。
 */
export function displayCoverOf(book: Book): string | undefined {
  const custom = book.customCoverUri;
  if (custom !== undefined && custom.length > 0) {
    return custom;
  }
  const cover = book.coverUri;
  return cover !== undefined && cover.length > 0 ? cover : undefined;
}

/** 上游 `chapter.getVariable("lyric")`：`variable` 是 JSON 串，取 `lyric` 键。 */
export function lyricOfChapter(chapter: BookChapter | undefined): string | undefined {
  if (chapter === undefined) {
    return undefined;
  }
  const raw = chapter.variable ?? '';
  if (raw.length === 0) {
    return undefined;
  }
  try {
    const parsed: Record<string, string> = JSON.parse(raw) as Record<string, string>;
    const lyric = parsed['lyric'];
    if (lyric === undefined || lyric === null || lyric.length === 0) {
      return undefined;
    }
    return lyric;
  } catch (_) {
    return undefined;
  }
}

/** 定时关闭的剩余分钟：服务在跑读服务，否则读模型的待生效值。 */
function timerMinutesOf(): number {
  return AudioPlayService.timeMinute();
}

/** 上游 `book.update()`：整行写回（本地走 `BookRepository.updateBook`）。 */
async function persistBook(book: Book): Promise<void> {
  try {
    await appContainer().book.updateBook(appContext(), book);
  } catch (error) {
    console.error(`[AudioPlay] 保存片头片尾失败: ${error instanceof Error ? error.message : String(error)}`);
  }
}

/** 这本书是不是音频书（转出，供 ViewModel 判断是否该跳播放页）。 */
export function audioBook(book: Book | undefined): boolean {
  return isAudioBook(book);
}

/** 书源对象转出（供 ViewModel 判断登录入口）。 */
export type { BookSource };
