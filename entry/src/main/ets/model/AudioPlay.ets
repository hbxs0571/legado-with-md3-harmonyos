/**
 * 有声书播放模型。
 *
 * ## 上游对应
 * `model/AudioPlay.kt`（481 行），逐成员对齐。上游是 `object AudioPlay : CoroutineScope by MainScope()`
 * 的进程级单例，本地按本工程既有约定改成全静态类（与 `ReadAloudBookSession` 同一口径）。
 *
 * ## 它管什么
 * 管「播放哪本书的哪一章、音频地址是什么、播放模式/倍速/定时是多少」，**不管解码**——
 * 解码与真正的播放进度在 `background/AudioPlayService.ets`（上游 `AudioPlayService.kt`）。
 * 两者靠三个静态状态互通：`AudioPlayService.isRun` / `pause` / `timeMinute`。
 *
 * ## 音频书与文本书的差别（决定了本文件为什么这么写）
 * 音频书的「正文」就是音频资源地址：上游 `BookContent.analyzeContent` 里
 * `if (!book.isAudio && !book.isVideo)` 才做 HTML 净化，音频书走
 * `bookChapter.putVariable("lyric", subContent)`（`model/webBook/BookContent.kt:159/235`）。
 * 所以本类 `loadPlayUrl()` 拿到的是**地址串**，直接交给播放器；歌词从 `chapter.variable`
 * 的 `lyric` 键取。
 *
 * ## 三处平台适配（不是简化，是本地没有对应物）
 * 1. 上游用 `CoroutineScope(MainScope())` + `Coroutine.async`；本地用 Promise 链 + `.catch`，
 *    不引定时器也不轮询。
 * 2. 上游 `context.startService<AudioPlayService> { action = ... }` 发的是 Android Intent；
 *    本地直接调 `AudioPlayService` 的静态入口（鸿蒙没有「发 Intent 给后台服务」这层）。
 * 3. 上游 `book.update()` 是 Room 的 `@Update` 整行写回；本地走 `BookRepository.updateBook`。
 */
import { common } from '@kit.AbilityKit';
import { AudioPlayMode, PlayStatus, audioPlayModeNext } from '../domain/contract/AudioPlayContract';
import { AudioPlayService } from '../background/AudioPlayService';
import { Book, BookChapter, BOOK_TYPE_AUDIO, bookHasType } from './Book';
import { BookSource } from './BookSource';
import { BookChapterDao } from '../data/dao/BookChapterDao';
import { BookDao } from '../data/dao/BookDao';
import { appContainer } from '../di/AppContainer';
import { appContext } from '../di/AppContext';
import { AppLog } from '../lib/AppLog';
import { BookSourceCallback } from '../bookSource/BookSourceCallback';
import { EventBus } from '../help/event/EventBusChannel';
import {
  AUDIO_BUFFER_PROGRESS, AUDIO_DS, AUDIO_PROGRESS, AUDIO_SIZE, AUDIO_SPEED, AUDIO_SUB_TITLE, PLAY_MODE_CHANGED
} from '../constant/EventBus';

/**
 * 上游 `interface CallBack { upLoading; upLyric; upLyricP }`。
 * 页面注册它来收「正在取资源链接 / 拿到歌词 / 歌词行号」三件事。
 */
export interface AudioPlayCallback {
  upLoading(loading: boolean): void;
  upLyric(lyric: string | undefined): void;
  upLyricP(position: number): void;
}

/** 书标识：本地 `bookUrlOf(book)` 同口径（`contentPath ?? androidOriginalPath ?? ''`）。 */
function bookUrlOf(book: Book | undefined): string {
  if (book === undefined) {
    return '';
  }
  return book.contentPath ?? book.androidOriginalPath ?? '';
}

/**
 * 上游 `BookExtensions.kt:709-731 simulatedTotalChapterNum()`：模拟追读时按起始日期与
 * 每日章数算出「今天应该解锁到第几章」。与 `pages/ReaderPage.ets:5786 simulatedChapterCount`
 * 同一套算法（那里是阅读页的私有方法，这里按同一口径复刻，避免把页面方法提成公共依赖）。
 */
export function simulatedTotalChapterNum(book: Book, realCount: number): number {
  if (book.readSimulating !== true) {
    return realCount;
  }
  let daysPassed = 1;
  const start = book.startDate;
  if (start !== undefined && start.length >= 10) {
    const parts = start.split('-');
    const year = Number(parts[0]);
    const month = Number(parts[1]);
    const day = Number(parts[2]);
    if (Number.isInteger(year) && Number.isInteger(month) && Number.isInteger(day)) {
      // 自己拆年月日再 Date.UTC：Date.parse('yyyy-MM-dd') 按 UTC 解析，
      // 与本地日期口径混用会跨时区偏一天（与 ReaderPage 的注释同因）。
      const startUtc = Date.UTC(year, month - 1, day);
      const now = new Date();
      const todayUtc = Date.UTC(now.getFullYear(), now.getMonth(), now.getDate());
      daysPassed = Math.max(1, Math.floor((todayUtc - startUtc) / 86400000) + 1);
    }
  }
  const startChapter = Math.max(0, book.startChapter ?? 0);
  const daily = Math.max(0, book.dailyChapters ?? 3);
  const unlock = Math.max(0, startChapter + daysPassed * daily);
  return Math.min(realCount, unlock);
}

/** 这本书是不是音频书（上游 `Book.isAudio`，`BookExtensions.kt:57`）。 */
export function isAudioBook(book: Book | undefined): boolean {
  if (book === undefined) {
    return false;
  }
  if (book.bookType === 'audio') {
    return true;
  }
  return bookHasType(book.type ?? 0, BOOK_TYPE_AUDIO);
}

/** 从 `chapter.variable` 的 JSON 串里取歌词（上游 `chapter.getVariable("lyric")`）。 */
function lyricOf(chapter: BookChapter | undefined): string | undefined {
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
    if (lyric === undefined || lyric === null) {
      return undefined;
    }
    return lyric.length > 0 ? lyric : undefined;
  } catch (_) {
    return undefined;
  }
}

/**
 * 有声书播放模型（上游 `model/AudioPlay.kt`）。
 */
export class AudioPlay {
  /** 上游 `:58 var playMode = PlayMode.LIST_END_STOP`。 */
  private static mode: AudioPlayMode = AudioPlayMode.LIST_END_STOP;
  /** 上游 `:59 var speed = 1f`。 */
  private static playbackSpeed: number = 1;
  /** 上游 `:60 var status = Status.STOP`。 */
  private static playStatus: PlayStatus = PlayStatus.STOP;

  /** 上游 `var book: Book? = null`。 */
  private static currentBook: Book | undefined = undefined;
  /** 上游 `var bookSource: BookSource? = null`。 */
  private static currentSource: BookSource | undefined = undefined;
  /** 上游 `var chapterSize = 0`。 */
  private static realChapterSize: number = 0;
  /** 上游 `var simulatedChapterSize = 0`。 */
  private static playableChapterSize: number = 0;
  /** 上游 `var durChapterIndex = 0`。 */
  private static playChapterIndex: number = 0;
  /** 上游 `var durChapterPos = 0`。 */
  private static playChapterPos: number = 0;
  /** 上游 `var durChapter: BookChapter? = null`。 */
  private static playChapter: BookChapter | undefined = undefined;
  /** 上游 `var durPlayUrl = ""`（当前音频地址）。 */
  private static playUrl: string = '';
  /** 上游 `var durLyric: String? = null`。 */
  private static playLyric: string | undefined = undefined;
  /** 上游 `var durAudioSize = 0`（本章音频总时长毫秒）。 */
  private static audioSize: number = 0;
  /** 上游 `var inBookshelf = false`。 */
  private static inShelf: boolean = false;
  /** 上游 `var loadingChapters = arrayListOf<Int>()`（正在取地址的章号）。 */
  private static loadingChapters: Set<number> = new Set<number>();
  /** 上游 `var callback: CallBack? = null`。 */
  private static callback: AudioPlayCallback | undefined = undefined;

  // ---- 只读访问器（上游这些字段是公开 var，本地用 getter 保持外部只读） ----

  /** 上游 `AudioPlay.playMode`。 */
  static playMode(): AudioPlayMode {
    return AudioPlay.mode;
  }

  /** 上游 `AudioPlay.speed`。 */
  static speed(): number {
    return AudioPlay.playbackSpeed;
  }

  /** 上游 `AudioPlay.status`。 */
  static status(): PlayStatus {
    return AudioPlay.playStatus;
  }

  /** 上游 `AudioPlay.book`。 */
  static book(): Book | undefined {
    return AudioPlay.currentBook;
  }

  /** 上游 `AudioPlay.bookSource`。 */
  static bookSource(): BookSource | undefined {
    return AudioPlay.currentSource;
  }

  /** 上游 `AudioPlay.chapterSize`。 */
  static chapterSize(): number {
    return AudioPlay.realChapterSize;
  }

  /** 上游 `AudioPlay.simulatedChapterSize`。 */
  static simulatedChapterSize(): number {
    return AudioPlay.playableChapterSize;
  }

  /**
   * 上游 `AudioPlay.chapterSize = cList.size`（`AudioPlayViewModel.kt:276` 重载目录后回写）。
   * 上游这两个字段是公开 var，本地是私有静态字段，所以留一个写入入口。
   */
  static setChapterSize(size: number): void {
    AudioPlay.realChapterSize = Math.max(0, size);
  }

  /** 上游 `AudioPlay.simulatedChapterSize = book.simulatedTotalChapterNum()`（同处 :277）。 */
  static setSimulatedChapterSize(size: number): void {
    AudioPlay.playableChapterSize = Math.max(0, size);
  }

  /**
   * 上游 `AudioPlay.book = book`（`AudioPlayViewModel.kt:210` 换源成功、`:243` 详情回填）。
   * 上游是公开 var，本地字段私有，留一个写入入口。
   */
  static setBookInstance(book: Book): void {
    AudioPlay.currentBook = book;
  }

  /** 上游 `AudioPlay.bookSource = source`（`AudioPlayViewModel.kt:211` / 协调器 `refreshBookSource`）。 */
  static setBookSource(source: BookSource | undefined): void {
    AudioPlay.currentSource = source;
  }

  /** 上游 `AudioPlay.durChapterIndex`。 */
  static durChapterIndex(): number {
    return AudioPlay.playChapterIndex;
  }

  /** 上游 `AudioPlay.durChapterPos`。 */
  static durChapterPos(): number {
    return AudioPlay.playChapterPos;
  }

  /** 上游 `AudioPlay.durChapter`。 */
  static durChapter(): BookChapter | undefined {
    return AudioPlay.playChapter;
  }

  /** 上游 `AudioPlay.durPlayUrl`。 */
  static durPlayUrl(): string {
    return AudioPlay.playUrl;
  }

  /** 上游 `AudioPlay.durLyric`。 */
  static durLyric(): string | undefined {
    return AudioPlay.playLyric;
  }

  /** 上游 `AudioPlay.durAudioSize`。 */
  static durAudioSize(): number {
    return AudioPlay.audioSize;
  }

  /** 上游 `AudioPlay.inBookshelf`。 */
  static inBookshelf(): boolean {
    return AudioPlay.inShelf;
  }

  /**
   * 上游 `AudioPlay.inBookshelf = inBookshelf`（`AudioPlayViewModel.kt:92`）。
   * 上游是公开 var，本地字段私有，留一个写入入口：从书架进播放页为 true、
   * 从搜索结果直接试听为 false，`finishAudioPlay()` 据此决定要不要回调 END_READ。
   */
  static setInBookshelf(value: boolean): void {
    AudioPlay.inShelf = value;
  }

  /** 上游 `AudioPlay.loadingChapters`。 */
  static isLoadingChapter(index: number): boolean {
    return AudioPlay.loadingChapters.has(index);
  }

  /** 上游 `AudioPlay.callback`（页面注册）。 */
  static setCallback(callback: AudioPlayCallback | undefined): void {
    AudioPlay.callback = callback;
  }

  /**
   * 上游 `:445 isPlayToEnd()`：已经是最后一章、且进度已经到本章音频末尾。
   * `loadPlayUrl` 用它决定是「从头播这一章」还是「开新的媒体项」。
   */
  static isPlayToEnd(): boolean {
    return AudioPlay.playChapterIndex + 1 === AudioPlay.playableChapterSize &&
      AudioPlay.playChapterPos === AudioPlay.audioSize;
  }

  // ---- 生命周期 ----

  /**
   * 上游 `:450 register(context)`：绑定 Activity 上下文，让后续 `context.startService` 有落脚点。
   * 本地没有 Activity/Service 上下文之分，只留入口对齐（真正取上下文一律走 `appContext()`）。
   */
  static register(): void {
  }

  /** 上游 `:457 unregister(context)`：`coroutineContext.cancelChildren()`。本地没有协程，空实现。 */
  static unregister(): void {
  }

  /** 上游 `:465 registerService(context)`。 */
  static registerService(): void {
  }

  /** 上游 `:469 unregisterService()`。 */
  static unregisterService(): void {
  }

  // ---- 数据装载 ----

  /**
   * 上游 `:78 changePlayMode()`：切换播放模式，落盘到 `book.playMode`，广播 `PLAY_MODE_CHANGED`。
   */
  static changePlayMode(): AudioPlayMode {
    AudioPlay.mode = audioPlayModeNext(AudioPlay.mode);
    const book = AudioPlay.currentBook;
    if (book !== undefined) {
      book.playMode = AudioPlay.mode as number;
      AudioPlay.saveRead();
      void AudioPlay.persistBook(book);
    }
    EventBus.post(PLAY_MODE_CHANGED, AudioPlay.mode);
    return AudioPlay.mode;
  }

  /**
   * 上游 `:85 upData(book)`：换书或换章时刷新章数与进度。
   *
   * 上游在 `durChapterIndex != book.durChapterIndex` 时先 `stopPlay()` 再改内部章号——
   * 也就是「阅读页翻章 → 有声书跟着换」这条路径。本地照抄。
   */
  static async upData(book: Book): Promise<void> {
    const context: common.Context = appContext();
    AudioPlay.currentBook = book;
    const bookUrl = bookUrlOf(book);
    AudioPlay.realChapterSize = await BookChapterDao.getChapterCount(context, bookUrl);
    AudioPlay.playableChapterSize = simulatedTotalChapterNum(book, AudioPlay.realChapterSize);
    const nextIndex = book.chapterIndex ?? 0;
    if (AudioPlay.playChapterIndex !== nextIndex) {
      AudioPlay.stopPlay();
      AudioPlay.playChapterIndex = nextIndex;
      AudioPlay.playChapterPos = book.chapterProgress ?? 0;
      AudioPlay.playUrl = '';
      AudioPlay.audioSize = 0;
    }
    await AudioPlay.upDurChapter();
  }

  /**
   * 上游 `:103 resetData(book)`：换书时整体重置（清地址、恢复播放模式、通知书源开始阅读）。
   */
  static async resetData(book: Book): Promise<void> {
    const context: common.Context = appContext();
    await AudioPlay.stop();
    AudioPlay.currentBook = book;
    const bookUrl = bookUrlOf(book);
    AudioPlay.realChapterSize = await BookChapterDao.getChapterCount(context, bookUrl);
    AudioPlay.playableChapterSize = simulatedTotalChapterNum(book, AudioPlay.realChapterSize);
    AudioPlay.currentSource = await AudioPlay.sourceOf(book);
    AudioPlay.playChapterIndex = book.chapterIndex ?? 0;
    AudioPlay.playChapterPos = book.chapterProgress ?? 0;
    AudioPlay.playUrl = '';
    AudioPlay.audioSize = 0;
    AudioPlay.inShelf = book.isLocal !== true;
    const storedMode = book.playMode;
    if (storedMode !== undefined && storedMode >= 0 && storedMode <= 3) {
      AudioPlay.mode = storedMode as AudioPlayMode;
      EventBus.post(PLAY_MODE_CHANGED, AudioPlay.mode);
    }
    await AudioPlay.upDurChapter();
    const sourceUrl = AudioPlay.currentSource === undefined ? '' : AudioPlay.currentSource.bookSourceUrl;
    BookSourceCallback.callBackBook('startRead', sourceUrl, book, AudioPlay.playChapter);
    EventBus.post(AUDIO_BUFFER_PROGRESS, 0);
  }

  /** 上游 `:243 upDurChapter()`：按章号取章节行、算音频时长、广播副标题/时长/进度。 */
  static async upDurChapter(): Promise<void> {
    const book = AudioPlay.currentBook;
    if (book === undefined) {
      return;
    }
    const context: common.Context = appContext();
    const chapter = await BookChapterDao.getChapterByIndex(context, bookUrlOf(book),
      AudioPlay.playChapterIndex);
    AudioPlay.playChapter = chapter;
    AudioPlay.audioSize = chapter === undefined || chapter.end === undefined
      ? 0 : Math.trunc(chapter.end);
    const title = chapter === undefined ? '' : chapter.title;
    EventBus.post(AUDIO_SUB_TITLE, title);
    EventBus.post(AUDIO_SIZE, AudioPlay.audioSize);
    EventBus.post(AUDIO_PROGRESS, AudioPlay.playChapterPos);
  }

  /** 上游 `:127 addLoading(index)`。 */
  private static addLoading(index: number): boolean {
    if (AudioPlay.loadingChapters.has(index)) {
      return false;
    }
    AudioPlay.loadingChapters.add(index);
    return true;
  }

  /** 上游 `:135 removeLoading(index)`。 */
  private static removeLoading(index: number): void {
    AudioPlay.loadingChapters.delete(index);
  }

  /**
   * 上游 `:141 loadOrUpPlayUrl()`：已经有地址就直接播，否则先去取地址。
   */
  static loadOrUpPlayUrl(): void {
    if (AudioPlay.playUrl.length === 0) {
      void AudioPlay.loadPlayUrl();
    } else {
      AudioPlay.upPlayUrl();
    }
  }

  /**
   * 上游 `:152-202 loadPlayUrl()`：按书源规则取本章音频地址。
   *
   * 三条与上游一致的行为：
   * 1. 分卷行（`chapter.isVolume`）不播，直接跳到下一章；
   * 2. 取到空串视为失败，提示「未获取到资源链接」并清歌词；
   * 3. 取地址期间 `loadingChapters` 里挂着章号，页面据此显示转圈。
   */
  static async loadPlayUrl(): Promise<void> {
    const index = AudioPlay.playChapterIndex;
    const book = AudioPlay.currentBook;
    if (book === undefined) {
      return;
    }
    if (!AudioPlay.addLoading(index)) {
      return;
    }
    await AudioPlay.upDurChapter();
    const chapter = AudioPlay.playChapter;
    if (chapter === undefined) {
      AudioPlay.removeLoading(index);
      return;
    }
    if (chapter.isVolume) {
      AudioPlay.removeLoading(index);
      AudioPlay.skipTo(index + 1);
      return;
    }
    AudioPlay.upLoading(true);
    try {
      const source = AudioPlay.currentSource ?? await AudioPlay.sourceOf(book);
      AudioPlay.currentSource = source;
      const content = await appContainer().book.readChapter(book, chapter.title, chapter.index);
      if (content.length === 0) {
        AppLog.put('未获取到资源链接');
        AudioPlay.playLyric = undefined;
        AudioPlay.callback?.upLyric(undefined);
        return;
      }
      AudioPlay.contentLoadFinish(chapter, content);
    } catch (error) {
      AppLog.put(`获取资源链接出错\n${error instanceof Error ? error.message : String(error)}`, error);
      AudioPlay.upLoading(false);
      AudioPlay.playLyric = undefined;
      AudioPlay.callback?.upLyric(undefined);
    } finally {
      AudioPlay.removeLoading(index);
    }
  }

  /**
   * 上游 `:204 contentLoadFinish(chapter, content)`：只有在「还是同一章」时才写地址，
   * 避免慢请求回来覆盖掉用户已经切走的那一章。
   */
  private static contentLoadFinish(chapter: BookChapter, content: string): void {
    const book = AudioPlay.currentBook;
    if (book === undefined || chapter.index !== (book.chapterIndex ?? 0)) {
      return;
    }
    AudioPlay.playUrl = content;
    AudioPlay.playLyric = lyricOf(chapter);
    AudioPlay.upPlayUrl();
    AudioPlay.callback?.upLyric(AudioPlay.playLyric);
  }

  /** 上游 `:214 upPlayUrl()`。 */
  private static upPlayUrl(): void {
    if (AudioPlay.isPlayToEnd()) {
      AudioPlay.playNew();
    } else {
      AudioPlay.play();
    }
  }

  /**
   * 上游 `:225 play()`：从当前进度续播。
   *
   * 注意上游这里是**无条件**的 `context.startService<AudioPlayService> { action = play }`——
   * `startService` 自己会把服务拉起来，所以首次播放不需要先单独 start 一次。
   * 本地没有「发 Intent 给后台服务」这层，改成「服务没跑就先 start，再执行动作」，
   * 否则 `isRun()` 为假时动作被丢掉，首次播放会静默无反应。
   */
  static play(): void {
    AudioPlay.ensureServiceThen(() => {
      AudioPlayService.play();
    });
  }

  /** 上游 `:234 playNew()`：从头播本章。 */
  static playNew(): void {
    AudioPlay.ensureServiceThen(() => {
      AudioPlayService.playNew();
    });
  }

  /** 服务没跑就先起来再执行动作（替代上游 `startService` 顺带拉起服务的行为）。 */
  private static ensureServiceThen(action: () => void): void {
    if (AudioPlayService.isRun()) {
      action();
      return;
    }
    AudioPlayService.start(appContext()).then(() => {
      action();
    }).catch((error: Error) => {
      AppLog.put('启动有声书播放服务失败', error);
    });
  }

  // ---- 控制 ----

  /** 上游 `:253 pause(context)`。 */
  static pause(): void {
    if (AudioPlayService.isRun()) {
      AudioPlayService.pauseFromUi();
    }
  }

  /** 上游 `:261 resume(context)`。 */
  static resume(): void {
    if (AudioPlayService.isRun()) {
      AudioPlayService.resumeFromUi();
    }
  }

  /** 上游 `:269 stop()`：停播放器但保留服务。 */
  static async stop(): Promise<void> {
    if (AudioPlayService.isRun()) {
      await AudioPlayService.stopPlay();
    }
  }

  /** 上游 `:277 adjustSpeed(adjust)`。 */
  static adjustSpeed(speed: number): void {
    if (AudioPlayService.isRun()) {
      AudioPlayService.adjustSpeed(speed);
    }
  }

  /**
   * 上游 `:286 adjustGain(gain)`：增益落在 `book.audioGain` 上并异步落盘。
   */
  static adjustGain(gain: number): void {
    const book = AudioPlay.currentBook;
    if (book !== undefined) {
      book.audioGain = gain;
      void AudioPlay.persistBook(book);
    }
    if (AudioPlayService.isRun()) {
      AudioPlayService.adjustGain(gain);
    }
  }

  /**
   * 上游 `:300 adjustProgress(position)`：拖进度。
   *
   * 上游先写 `durChapterPos` 并 `saveRead()`，再发 `adjustProgress` 给服务——
   * 也就是「先记账再让播放器跟」，掉帧时进度也不会丢。本地照抄。
   */
  static adjustProgress(position: number): void {
    AudioPlay.playChapterPos = position;
    AudioPlay.saveRead();
    if (AudioPlayService.isRun()) {
      AudioPlayService.adjustProgress(position);
    }
  }

  /**
   * 上游 `:311 skipTo(index)`：跳到指定章（越界不跳）。
   */
  static skipTo(index: number): void {
    void (async (): Promise<void> => {
      await AudioPlay.stopPlay();
      if (index >= 0 && index < AudioPlay.playableChapterSize) {
        AudioPlay.playChapterIndex = index;
        AudioPlay.playChapterPos = 0;
        AudioPlay.playUrl = '';
        AudioPlay.saveRead();
        await AudioPlay.loadPlayUrl();
      }
    })();
  }

  /** 上游 `:324 prev()`：上一章；已在第一章则不动。 */
  static prev(): void {
    void (async (): Promise<void> => {
      await AudioPlay.stopPlay();
      if (AudioPlay.playChapterIndex > 0) {
        AudioPlay.playChapterIndex -= 1;
        AudioPlay.playChapterPos = 0;
        AudioPlay.playUrl = '';
        AudioPlay.saveRead();
        await AudioPlay.loadPlayUrl();
      }
    })();
  }

  /**
   * 上游 `:337 next()`：按播放模式换章。四种模式逐支照抄：
   * LIST_END_STOP 只前进（末尾停）、SINGLE_LOOP 重播本章、RANDOM 随机、LIST_LOOP 取模循环。
   */
  static next(): void {
    void AudioPlay.stopPlay();
    const size = AudioPlay.playableChapterSize;
    if (size <= 0) {
      return;
    }
    switch (AudioPlay.mode) {
      case AudioPlayMode.LIST_END_STOP: {
        if (AudioPlay.playChapterIndex + 1 < size) {
          AudioPlay.playChapterIndex += 1;
          AudioPlay.playChapterPos = 0;
          AudioPlay.playUrl = '';
          AudioPlay.saveRead();
          void AudioPlay.loadPlayUrl();
        }
        break;
      }
      case AudioPlayMode.SINGLE_LOOP: {
        AudioPlay.playChapterPos = 0;
        AudioPlay.playUrl = '';
        AudioPlay.saveRead();
        void AudioPlay.loadPlayUrl();
        break;
      }
      case AudioPlayMode.RANDOM: {
        AudioPlay.playChapterIndex = Math.floor(Math.random() * size);
        AudioPlay.playChapterPos = 0;
        AudioPlay.playUrl = '';
        AudioPlay.saveRead();
        void AudioPlay.loadPlayUrl();
        break;
      }
      default: {
        AudioPlay.playChapterIndex = (AudioPlay.playChapterIndex + 1) % size;
        AudioPlay.playChapterPos = 0;
        AudioPlay.playUrl = '';
        AudioPlay.saveRead();
        void AudioPlay.loadPlayUrl();
        break;
      }
    }
  }

  /** 上游 `:375 setTimer(minute)`。服务没跑时只记状态并广播。 */
  static setTimer(minute: number): void {
    if (AudioPlayService.isRun()) {
      AudioPlayService.setTimer(minute);
    } else {
      AudioPlayService.setTimerIdle(minute);
      EventBus.post(AUDIO_DS, AudioPlayService.timeMinute());
    }
  }

  /** 上游 `:388 addTimer()`。 */
  static addTimer(): void {
    AudioPlayService.addTimer();
  }

  /** 上游 `:394 stopPlay()`：让服务停掉当前媒体项（保留服务）。 */
  static async stopPlay(): Promise<void> {
    if (AudioPlayService.isRun()) {
      await AudioPlayService.stopPlay();
    }
  }

  // ---- 进度落盘 ----

  /**
   * 上游 `:402-426 saveRead()`：写进度、换章时刷新章节标题并回调书源。
   *
   * 上游整段在 `Coroutine.async` 里跑（不阻塞播放线程），本地同样异步执行、不 await。
   * 标题替换走本地 `ReplaceRuleRepository.applyTitle`——它内部已做简繁转换与逐条替换，
   * 与上游 `chapter.getDisplayTitle(processor.getTitleReplaceRules(), useReplaceRule,
   * chineseConverterType)` 同口径。
   */
  static saveRead(): void {
    const book = AudioPlay.currentBook;
    if (book === undefined) {
      return;
    }
    const snapshot = AudioPlay.currentSource;
    const index = AudioPlay.playChapterIndex;
    const position = AudioPlay.playChapterPos;
    const chapter = AudioPlay.playChapter;
    const now = Date.now();
    const chapterChanged = (book.chapterIndex ?? 0) !== index;
    book.lastCheckCount = 0;
    book.durChapterTime = now;
    book.chapterIndex = index;
    book.chapterProgress = position;
    void (async (): Promise<void> => {
      try {
        const context: common.Context = appContext();
        await BookDao.upReadProgress(context, bookUrlOf(book), index, position, now);
        if (chapterChanged && chapter !== undefined) {
          const displayTitle = appContainer().replaceRule.applyTitle(book, chapter.title);
          book.lastChapter = displayTitle;
          BookSourceCallback.callBackBook('saveRead',
            snapshot === undefined ? '' : snapshot.bookSourceUrl, book, chapter);
        }
        await appContainer().book.updateBook(context, book);
      } catch (error) {
        AppLog.put(`保存有声书进度失败\n${error instanceof Error ? error.message : String(error)}`, error);
      }
    })();
  }

  /**
   * 上游 `:427 saveDurChapter(audioSize)`：把音频总时长写回 `chapter.end`。
   *
   * 上游注释没写原因，但这是「下次打开这本书，进度条能画出总长」的前提——
   * 章节行 `end` 本来是文本书的字节偏移，音频书借用它存毫秒时长。
   */
  static saveDurChapter(audioSize: number): void {
    const chapter = AudioPlay.playChapter;
    if (chapter === undefined) {
      return;
    }
    AudioPlay.audioSize = Math.trunc(audioSize);
    const updated: BookChapter = chapter;
    updated.end = Math.trunc(audioSize);
    void (async (): Promise<void> => {
      try {
        await BookChapterDao.update(appContext(), [updated]);
      } catch (error) {
        AppLog.put(`保存音频时长失败\n${error instanceof Error ? error.message : String(error)}`, error);
      }
    })();
  }

  /** 上游 `:436 playPositionChanged(position)`：播放器每秒回报的位置。 */
  static playPositionChanged(position: number): void {
    AudioPlay.playChapterPos = position;
    AudioPlay.saveRead();
  }

  /** 上游 `:441 upLoading(loading)`。 */
  static upLoading(loading: boolean): void {
    AudioPlay.callback?.upLoading(loading);
  }

  /**
   * 上游 `AudioPlayCoordinator.refreshBookSource()`：书源被编辑后重新取一次。
   * 上游是 `AudioPlay.bookSource = AudioPlay.book?.getBookSource()`——
   * 登录态、请求头、规则都可能刚改过，旧的书源对象不能再用。
   */
  static refreshBookSource(): void {
    const book = AudioPlay.currentBook;
    if (book === undefined) {
      return;
    }
    void (async (): Promise<void> => {
      AudioPlay.currentSource = await AudioPlay.sourceOf(book);
    })();
  }

  /** 供服务在状态变化时回写模型状态（上游直接改 `AudioPlay.status`）。 */
  static setStatus(status: PlayStatus): void {
    AudioPlay.playStatus = status;
  }

  /** 供服务在倍速变化时回写模型（上游直接改 `AudioPlay.speed`）。 */
  static setSpeed(speed: number): void {
    AudioPlay.playbackSpeed = speed;
    EventBus.post(AUDIO_SPEED, speed);
  }

  /**
   * 只回写字段、不广播。
   *
   * 上游 `AudioPlayCoordinator.kt:81` 的 `if (value is Float) AudioPlay.speed = value` 是
   * **裸赋值**——它不触发事件，所以「服务广播 → 协调器回写」不会成环。
   * 本地早期让协调器调 `setSpeed()`（会再 post 一次 `AUDIO_SPEED`），结果是
   * `post → 回调 → setSpeed → post → …` 无限递归，实测崩在
   * `RangeError: Stack overflow!`（jscrash 里 `EventBusChannel.ets:85/87` 与
   * `AudioPlay.ets:783` 交替出现）。协调器的回写必须走这个入口。
   */
  static applySpeedFromService(speed: number): void {
    AudioPlay.playbackSpeed = speed;
  }

  // ---- 内部 ----

  /** 按 `book.origin` 找书源（上游 `book.getBookSource()`）。 */
  private static async sourceOf(book: Book): Promise<BookSource | undefined> {
    const origin = book.origin ?? '';
    if (origin.length === 0) {
      return undefined;
    }
    const all: BookSource[] = appContainer().bookSource.getAll();
    for (let index = 0; index < all.length; index++) {
      if (all[index].bookSourceUrl === origin) {
        return all[index];
      }
    }
    return undefined;
  }

  /** 上游 `book.update()`：整行写回。 */
  private static async persistBook(book: Book): Promise<void> {
    try {
      await appContainer().book.updateBook(appContext(), book);
    } catch (error) {
      AppLog.put(`保存有声书设置失败\n${error instanceof Error ? error.message : String(error)}`, error);
    }
  }

  /** 测试与换书时清空全部状态（上游没有这个方法，本地为可复现验证补的）。 */
  static reset(): void {
    AudioPlay.mode = AudioPlayMode.LIST_END_STOP;
    AudioPlay.playbackSpeed = 1;
    AudioPlay.playStatus = PlayStatus.STOP;
    AudioPlay.currentBook = undefined;
    AudioPlay.currentSource = undefined;
    AudioPlay.realChapterSize = 0;
    AudioPlay.playableChapterSize = 0;
    AudioPlay.playChapterIndex = 0;
    AudioPlay.playChapterPos = 0;
    AudioPlay.playChapter = undefined;
    AudioPlay.playUrl = '';
    AudioPlay.playLyric = undefined;
    AudioPlay.audioSize = 0;
    AudioPlay.inShelf = false;
    AudioPlay.loadingChapters.clear();
    AudioPlay.callback = undefined;
  }
}
