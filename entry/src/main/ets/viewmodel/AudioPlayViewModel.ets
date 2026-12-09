/**
 * 有声书播放页的状态层，逐项对应上游 `ui/book/audio/AudioPlayViewModel.kt`（370 行）。
 *
 * 上游是 `combine(coordinator.state, 背景模式流, 封面比例流, activeSheet)` 合成
 * `StateFlow<AudioPlayUiState>`，再配 `MutableSharedFlow<AudioPlayEffect>` 出队副作用。
 * ArkTS 没有 Flow，这里沿用 `BackupConfigViewModel` 已经确立的等价物：
 * - 状态：`AudioPlayUiState` 类 + `clone()`，页面 `@State` 整体替换即刷新；
 * - intent：`AudioPlayIntent` 接口 + `AudioPlayIntentKind` 枚举，`onIntent` 单一入口 switch 派发；
 * - effect：`AudioPlayEffect` 同形态，由 `bindEffectSink` 交给页面执行（页面持 context）。
 *
 * 状态形状直接复用 `domain/contract/AudioPlayContract.ets` 的 `AudioPlayUiState`
 * （26 字段与上游逐条对齐），本文件只补 `clone()` 与 UI 侧需要的派生逻辑。
 *
 * ## 上游文件锚点
 * ViewModel `:90-99` init / `:101-107` collectMediaButton / `:109-128` 两个回调 /
 * `:130-188` onIntent 二十六支 / `:190-224` changeTo / `:226-246` initBook、loadBookInfo、
 * loadChapterList / `:248-277` addToBookshelf / `:279-289` lyricLines 缓存 /
 * `:290-297` cycleBgMode、readBgMode / `:299-360` toUiState / `:363-370` parseAudioLyrics。
 */

import { Book, BookChapter } from '../model/Book';
import { BookSource } from '../model/BookSource';
import { AudioPlay, isAudioBook, simulatedTotalChapterNum } from '../model/AudioPlay';
import { AudioPlayService } from '../background/AudioPlayService';
import { appContainer } from '../di/AppContainer';
import { appContext } from '../di/AppContext';
import { AppLog } from '../lib/AppLog';
import { WebBookService } from '../bookSource/WebBookService';
import { RemoteBookDetail, RemoteChapter, SourceStageState } from '../bookSource/SourceModels';
import { BookSourceRuntime } from '../bookSource/BookSourceRuntime';
import { mergeOnlineBookDetail } from '../bookSource/OnlineBookDetailMerger';
import { EventBus, EventUnsubscribe } from '../help/event/EventBusChannel';
import { MEDIA_BUTTON } from '../constant/EventBus';
import { PlaybackTimer } from '../readaloud/PlaybackTimer';
import {
  AudioLyricLine, AudioPlayEffect, AudioPlayEffectKind, AudioPlayIntent, AudioPlayIntentKind,
  AudioPlayMode, AudioPlaySheet, AudioPlayUiState, CoverRatio, ReadAloudBgMode, PlayStatus,
  audioPlayEffectCopyPlayUrl, audioPlayEffectFinish, audioPlayEffectOpenBookReader,
  audioPlayEffectOpenChangeSource, audioPlayEffectOpenEditSource, audioPlayEffectOpenLogin,
  audioPlayEffectShowToast, emptyAudioPlayUiState
} from '../domain/contract/AudioPlayContract';
import {
  AudioPlayCoordinator, AudioPlaySourceState, audioBook, bookUrlOfBook, displayCoverOf, lyricOfChapter
} from './AudioPlayCoordinator';
import { Strings } from '../lib/Strings';

/** 上游 `AudioPlayViewModel.kt:363 parseAudioLyrics` 用的正则。 */
const LYRIC_TIME_PATTERN: RegExp = /\[(\d{1,3}):(\d{2})(?:[.:](\d{1,3}))?]/g;

/** 上游 `AudioPlayScreen.kt` 常量 `CREDITS_MAX_SECONDS`。 */
const CREDITS_MAX_SECONDS: number = 180;

/**
 * 解析 LRC 歌词，逐行对齐上游 `AudioPlayViewModel.kt:363-370`。
 *
 * 上游规则：每行取**最后一个**时间标签之后的文本作为歌词（一句歌词可能带多个时间标签，
 * 前面几个是同一句的重复出现时刻，文本只在最后一个标签之后切一次），然后为**每个**标签
 * 各生成一条记录 —— 即 `[00:01.00][00:31.00]重复句` 产出两条。毫秒部分按小数位长度换算：
 * 0 位→0、1 位→×100、2 位→×10、3 位及以上→取前三位。
 * 最后按时间升序排序（上游 `sortedBy { it.timestampMs }`）。
 */
export function parseAudioLyrics(lyric: string | undefined): AudioLyricLine[] {
  const result: AudioLyricLine[] = [];
  if (lyric === undefined || lyric.length === 0) {
    return result;
  }
  const lines: string[] = lyric.split('\n');
  for (const rawLine of lines) {
    const line: string = rawLine.trim();
    if (line.length === 0) {
      continue;
    }
    LYRIC_TIME_PATTERN.lastIndex = 0;
    // 上游 `parseAudioLyrics` 先收集本行全部时间标签，再用**最后一个**标签的末尾切出歌词文本，
    // 然后为**每个**标签各生成一条记录（`matches.asSequence().mapNotNull`）——一句带多个标签
    // 就是同一句在多个时刻重复出现，不是只保留最后一次。这里必须同样处理。
    const matches: RegExpExecArray[] = [];
    let match: RegExpExecArray | null = LYRIC_TIME_PATTERN.exec(line);
    while (match !== null) {
      matches.push(match);
      match = LYRIC_TIME_PATTERN.exec(line);
    }
    if (matches.length === 0) {
      continue;
    }
    const lastMatch: RegExpExecArray = matches[matches.length - 1];
    const textStart: number = lastMatch.index + lastMatch[0].length;
    const text: string = line.substring(textStart).trim();
    if (text.length === 0) {
      continue;
    }
    for (const one of matches) {
      const minutes: number = parseInt(one[1], 10);
      const seconds: number = parseInt(one[2], 10);
      const fraction: string = one[3] ?? '';
      let millis: number = 0;
      if (fraction.length === 1) {
        millis = parseInt(fraction, 10) * 100;
      } else if (fraction.length === 2) {
        millis = parseInt(fraction, 10) * 10;
      } else if (fraction.length >= 3) {
        millis = parseInt(fraction.substring(0, 3), 10);
      }
      result.push({ timestampMs: (minutes * 60 + seconds) * 1000 + millis, text: text });
    }
  }
  result.sort((a: AudioLyricLine, b: AudioLyricLine): number => a.timestampMs - b.timestampMs);
  return result;
}

/** 上游 `playerBgModeLabel(bgMode)` 的取值：背景模式按钮的无障碍文案。 */
export function playerBgModeLabel(mode: ReadAloudBgMode): string {
  switch (mode) {
    case ReadAloudBgMode.Solid:
      return '纯色背景';
    case ReadAloudBgMode.Blur:
      return '模糊背景';
    case ReadAloudBgMode.FlowingLight:
      return '流光背景';
    default:
      return '透明背景';
  }
}

/** 上游 `playModeContentDescription`：播放模式的无障碍文案。 */
export function playModeContentDescription(mode: AudioPlayMode): string {
  switch (mode) {
    case AudioPlayMode.LIST_END_STOP:
      return Strings.get('audio_play_mode_sequence');
    case AudioPlayMode.SINGLE_LOOP:
      return Strings.get('audio_play_mode_single_loop');
    case AudioPlayMode.RANDOM:
      return Strings.get('audio_play_mode_random');
    default:
      return Strings.get('audio_play_mode_loop');
  }
}

/**
 * 播放页状态层。
 *
 * 上游构造参数是六个依赖（coordinator / bookRepository / 三个设置 Gateway / application）。
 * 本地依赖统一从 `appContainer()` 取，构造只留 coordinator。
 */
export class AudioPlayViewModel {
  private coordinator: AudioPlayCoordinator;
  private state: AudioPlayUiState = emptyAudioPlayUiState();
  private notifyState: (state: AudioPlayUiState) => void = (_state: AudioPlayUiState): void => {};
  private notifyEffect: (effect: AudioPlayEffect) => void = (_effect: AudioPlayEffect): void => {};
  private initialized: boolean = false;
  /** 上游 `lyricCacheKey` + `lyricCache`：歌词只在切章/换曲时变，避免每秒进度重复解析整篇 LRC。 */
  private lyricCacheKey: string = '';
  private lyricCache: AudioLyricLine[] = [];
  private mediaButtonOff: EventUnsubscribe | undefined = undefined;

  constructor(coordinator: AudioPlayCoordinator) {
    this.coordinator = coordinator;
    this.coordinator.bindListener((): void => {
      this.syncFromCoordinator();
    });
  }

  /** 挂接状态订阅：每次转移后推一份新实例给页面 @State。 */
  bindStateSink(sink: (state: AudioPlayUiState) => void): void {
    this.notifyState = sink;
    this.notifyState(this.cloneState());
  }

  /** 挂接副作用订阅。 */
  bindEffectSink(sink: (effect: AudioPlayEffect) => void): void {
    this.notifyEffect = sink;
  }

  currentState(): AudioPlayUiState {
    return this.state;
  }

  /** 上游 `init(bookUrl, inBookshelf)`（ViewModel :90-99）。 */
  async init(bookUrl: string, inBookshelf: boolean): Promise<void> {
    if (this.initialized) {
      return;
    }
    this.initialized = true;
    this.collectMediaButton();
    AudioPlay.setInBookshelf(inBookshelf);
    const effectiveBookUrl: string = bookUrl.length > 0 ? bookUrl : bookUrlOfBookOrEmpty(AudioPlay.book());
    if (effectiveBookUrl.length === 0) {
      return;
    }
    const book = await appContainer().book.getBookByUrl(appContext(), effectiveBookUrl);
    if (book === undefined || book === null) {
      return;
    }
    await this.initBook(book);
  }

  /** 上游 `collectMediaButton()`（ViewModel :101-107）：媒体键按下就切换播放。 */
  private collectMediaButton(): void {
    this.mediaButtonOff = EventBus.observe(MEDIA_BUTTON, (value: Object): void => {
      if (value === true) {
        this.coordinator.togglePlay();
      }
    });
  }

  /** 上游 `onLoadingChanged` / `onLyricChanged` 两个回调（ViewModel :109-128）。 */
  onLoadingChanged(loading: boolean): void {
    this.coordinator.setLoading(loading);
  }

  onLyricChanged(): void {
    this.coordinator.refresh();
  }

  /** 唯一入口：上游 `onIntent(intent)`（ViewModel :130-188）。 */
  onIntent(intent: AudioPlayIntent): void {
    switch (intent.kind) {
      case AudioPlayIntentKind.Init:
        void this.init(intent.textValue, intent.boolValue);
        break;
      case AudioPlayIntentKind.Refresh:
        this.coordinator.refresh();
        break;
      case AudioPlayIntentKind.TogglePlay:
        this.coordinator.togglePlay();
        break;
      case AudioPlayIntentKind.Stop:
        this.coordinator.stop();
        break;
      case AudioPlayIntentKind.PreviousChapter:
        this.coordinator.previous();
        break;
      case AudioPlayIntentKind.NextChapter:
        this.coordinator.next();
        break;
      case AudioPlayIntentKind.SelectChapter:
        this.coordinator.skipTo(intent.numberValue);
        break;
      case AudioPlayIntentKind.SeekTo:
        this.coordinator.seekTo(intent.numberValue);
        break;
      case AudioPlayIntentKind.ChangePlayMode:
        this.coordinator.changePlayMode();
        break;
      case AudioPlayIntentKind.SetSpeed:
        this.coordinator.setSpeed(intent.speedValue);
        break;
      case AudioPlayIntentKind.SetTimer:
        this.coordinator.setTimer(intent.numberValue);
        break;
      case AudioPlayIntentKind.SetOpenCredits:
        this.coordinator.setOpenCredits(intent.numberValue);
        break;
      case AudioPlayIntentKind.SetCloseCredits:
        this.coordinator.setCloseCredits(intent.numberValue);
        break;
      case AudioPlayIntentKind.SetAudioGain:
        this.coordinator.setAudioGain(intent.numberValue);
        break;
      case AudioPlayIntentKind.CycleBgMode:
        this.cycleBgMode();
        break;
      case AudioPlayIntentKind.SetCoverRatio:
        void appContainer().audioPlaySettings.setCoverRatio(appContext(), intent.numberValue as CoverRatio);
        this.syncFromCoordinator();
        break;
      case AudioPlayIntentKind.OpenSheet:
        this.mutate((state: AudioPlayUiState): void => {
          state.activeSheet = intent.sheet;
        });
        break;
      case AudioPlayIntentKind.DismissSheet:
        this.mutate((state: AudioPlayUiState): void => {
          state.activeSheet = undefined;
        });
        break;
      case AudioPlayIntentKind.ChangeSource: {
        const book = AudioPlay.book();
        this.emit(audioPlayEffectOpenChangeSource(book === undefined ? '' : book.title,
          book === undefined ? '' : book.author));
        break;
      }
      case AudioPlayIntentKind.Login: {
        const source = AudioPlay.bookSource();
        const loginUrl: string = source === undefined ? '' : (source.loginUrl ?? '');
        if (loginUrl.length > 0) {
          this.emit(audioPlayEffectOpenLogin(source === undefined ? '' : source.bookSourceUrl));
        }
        break;
      }
      case AudioPlayIntentKind.CopyPlayUrl:
        this.emit(audioPlayEffectCopyPlayUrl());
        break;
      case AudioPlayIntentKind.EditSource: {
        const source = AudioPlay.bookSource();
        this.emit(audioPlayEffectOpenEditSource(source === undefined ? '' : source.bookSourceUrl));
        break;
      }
      case AudioPlayIntentKind.ToggleWakeLock:
        void this.toggleWakeLock();
        break;
      case AudioPlayIntentKind.ToggleMediaControl:
        void this.toggleMediaControl();
        break;
      case AudioPlayIntentKind.SourceEdited:
        this.coordinator.refreshBookSource();
        break;
      case AudioPlayIntentKind.BackPressed:
        this.emit(audioPlayEffectFinish());
        break;
      default:
        break;
    }
  }

  /** 上游 `cycleBgMode()`（ViewModel :290-294）：四态顺序循环并落盘。 */
  private cycleBgMode(): void {
    const current: ReadAloudBgMode = appContainer().audioPlaySettings.currentBgMode();
    let next: ReadAloudBgMode = ReadAloudBgMode.Solid;
    switch (current) {
      case ReadAloudBgMode.Solid:
        next = ReadAloudBgMode.Blur;
        break;
      case ReadAloudBgMode.Blur:
        next = ReadAloudBgMode.FlowingLight;
        break;
      case ReadAloudBgMode.FlowingLight:
        next = ReadAloudBgMode.Transparent;
        break;
      default:
        next = ReadAloudBgMode.Solid;
        break;
    }
    void appContainer().audioPlaySettings.setBgMode(appContext(), next);
    this.syncFromCoordinator();
  }

  /** 上游 `ToggleWakeLock`：`otherSettingsGateway.update { audioPlayUseWakeLock = !it }`。 */
  private async toggleWakeLock(): Promise<void> {
    try {
      await appContainer().otherSettingsGateway.update((settings) => {
        settings.audioPlayUseWakeLock = !settings.audioPlayUseWakeLock;
        return settings;
      });
      this.syncFromCoordinator();
    } catch (error) {
      AppLog.put(`切换音频服务唤醒锁失败: ${errorMessage(error)}`);
    }
  }

  /** 上游 `ToggleMediaControl`：`readAloudSettingsGateway.update { systemMediaControlCompatibilityChange }`。 */
  private async toggleMediaControl(): Promise<void> {
    try {
      await appContainer().readAloudSettingsGateway.update((settings) => {
        settings.systemMediaControlCompatibilityChange = !settings.systemMediaControlCompatibilityChange;
        return settings;
      });
      this.syncFromCoordinator();
    } catch (error) {
      AppLog.put(`切换系统媒体控制兼容失败: ${errorMessage(error)}`);
    }
  }

  /** 上游 `initBook(book)`（ViewModel :226-234）。 */
  private async initBook(book: Book): Promise<void> {
    const current = AudioPlay.book();
    const isSameBook: boolean = current !== undefined && bookUrlOfBook(current) === bookUrlOfBook(book);
    if (isSameBook) {
      await AudioPlay.upData(book);
    } else {
      await AudioPlay.resetData(book);
    }
    this.coordinator.prepareBook(bookUrlOfBook(book));
    let working: Book = book;
    if ((working.tocUrl ?? '').length === 0) {
      const merged: Book | undefined = await this.loadBookInfo(working);
      if (merged === undefined) {
        this.coordinator.refresh();
        return;
      }
      // 上游 `WebBook.getBookInfoAwait` 就地改 book 实例，本地合并返回新实例，
      // 这里替换模型持有的实例，后续步骤用同一份。
      working = merged;
      AudioPlay.setBookInstance(merged);
    }
    if (AudioPlay.chapterSize() === 0) {
      const listOk: boolean = await this.loadChapterList(working);
      if (!listOk) {
        this.coordinator.refresh();
        return;
      }
    }
    // 上游 `chapters` 流在 `bookUrl` 变化时从库里重取章节（`flowChapters`）。
    // 本地冷启动进播放页时内存缓存是空的，必须显式读一次库，否则目录页显示「目录列表为空」。
    await this.coordinator.loadChapters(true);
    this.coordinator.refresh();
  }

  /**
   * 上游 `loadBookInfo(book)`（ViewModel :236-246）：成功返回合并后的书，失败返回 undefined。
   *
   * 上游 `val bookSource = AudioPlay.bookSource ?: return true`：没有书源不算失败，
   * 本地对应「原样返回 book」。
   */
  private async loadBookInfo(book: Book): Promise<Book | undefined> {
    const source = AudioPlay.bookSource();
    if (source === undefined) {
      return book;
    }
    try {
      const stage = new SourceStageState();
      stage.bookVariable = book.variable ?? '';
      const detail: RemoteBookDetail = await BookSourceRuntime.detail(source.bookSourceUrl,
        bookUrlOfBook(book), stage, book.infoHtml ?? '');
      return mergeOnlineBookDetail(book, detail);
    } catch (error) {
      AppLog.put(`详情页出错: ${errorMessage(error)}`);
      this.emit(audioPlayEffectShowToast(`详情页出错: ${errorMessage(error)}`));
      return undefined;
    }
  }

  /** 上游 `loadChapterList(book)`（ViewModel :248-277）：拉目录、换库、重设章数。 */
  private async loadChapterList(book: Book): Promise<boolean> {
    const source = AudioPlay.bookSource();
    if (source === undefined) {
      return true;
    }
    try {
      const stage = new SourceStageState();
      stage.bookVariable = book.variable ?? '';
      const remote: RemoteChapter[] = await BookSourceRuntime.toc(source.bookSourceUrl,
        bookUrlOfBook(book), book.tocUrl ?? '', stage, book.tocHtml ?? '');
      const chapters: BookChapter[] = [];
      for (let i = 0; i < remote.length; i++) {
        const item: RemoteChapter = remote[i];
        const isVolume: boolean = item.isVolume === true;
        // `BookChapter` 是接口，ArkTS 不允许 `new` 接口，用带类型的对象字面量构造
        // （与 `domain/usecase/AddBookUseCase.ets:163` 同一写法）。
        const chapter: BookChapter = {
          url: item.url,
          title: item.title,
          isVolume: isVolume,
          tocLevel: isVolume ? 0 : 1,
          bookUrl: bookUrlOfBook(book),
          index: i,
          isVip: item.isVip,
          isPay: item.isPay,
          baseUrl: '',
          variable: item.variable ?? ''
        };
        chapters.push(chapter);
      }
      await appContainer().book.saveChapters(appContext(), bookUrlOfBook(book), chapters);
      AudioPlay.setChapterSize(chapters.length);
      AudioPlay.setSimulatedChapterSize(simulatedTotalChapterNum(book, chapters.length));
      AudioPlay.upDurChapter();
      return true;
    } catch (error) {
      AppLog.put(`加载目录失败: ${errorMessage(error)}`);
      this.emit(audioPlayEffectShowToast(`加载目录失败: ${errorMessage(error)}`));
      return false;
    }
  }

  /**
   * 上游 `changeTo` / `addToBookshelf`（ViewModel :190-224 / :248-277）。
   *
   * 本地不在这里重写一份：播放页的换源面板复用 `pages/Index.ets` 已有的
   * `ChangeSourceSheet` + `applyChangeSource`（`Index.ets:9799`，含章节迁移、
   * 另存为新书、批量换源三条分支），上游这两段在本地等价物就是那条链路。
   * 在 ViewModel 里再写一份会让「换源」出现两套口径。
   */

  /** 上游 `toUiState(...)`（ViewModel :299-360）：把协调器快照 + 三个设置合成页面状态。 */
  private syncFromCoordinator(): void {
    const source: AudioPlaySourceState = this.coordinator.snapshot();
    source.chapters = this.coordinator.chapters();
    const next: AudioPlayUiState = emptyAudioPlayUiState();
    next.bookUrl = source.book.bookUrl;
    next.bookName = source.book.name;
    next.author = source.book.author;
    next.coverPath = source.book.coverPath;
    next.sourceOrigin = source.book.sourceOrigin;
    next.chapterIndex = source.book.chapterIndex;
    next.chapterTitle = source.book.chapterTitle;
    next.chapters = source.chapters;
    next.lyricLines = this.lyricLines(source.book.lyric, source.book.bookUrl, source.book.chapterIndex);
    next.status = source.book.status;
    next.isLoading = this.coordinator.isLoading();
    next.position = source.book.position;
    next.duration = source.book.duration;
    next.speed = source.book.speed;
    next.timerMinutes = source.book.timerMinutes;
    next.playMode = source.book.playMode;
    next.bgMode = appContainer().audioPlaySettings.currentBgMode();
    next.coverRatio = appContainer().audioPlaySettings.currentCoverRatio();
    next.canLogin = source.book.canLogin;
    next.wakeLockEnabled = appContainer().otherSettings.get().audioPlayUseWakeLock;
    next.mediaControlEnabled = appContainer().readAloudSettings.currentSettings().systemMediaControlCompatibilityChange;
    next.canPrevious = source.book.canPrevious;
    next.canNext = source.book.canNext;
    next.openCredits = source.openCredits;
    next.closeCredits = source.closeCredits;
    next.audioGain = source.audioGain;
    next.activeSheet = this.state.activeSheet;
    this.state = next;
    this.notifyState(this.cloneState());
  }

  /** 上游 `lyricLines`（ViewModel :279-289）：键没变就复用缓存。 */
  private lyricLines(lyric: string | undefined, bookUrl: string, chapterIndex: number): AudioLyricLine[] {
    const key: string = `${bookUrl}#${chapterIndex}#${lyric === undefined ? '' : lyric}`;
    if (key === this.lyricCacheKey) {
      return this.lyricCache;
    }
    this.lyricCacheKey = key;
    this.lyricCache = parseAudioLyrics(lyric);
    return this.lyricCache;
  }

  /** 状态转移：clone 一份、改、整体推给页面。 */
  private mutate(change: (state: AudioPlayUiState) => void): void {
    const next: AudioPlayUiState = this.cloneState();
    change(next);
    this.state = next;
    this.notifyState(this.cloneState());
  }

  private cloneState(): AudioPlayUiState {
    const next: AudioPlayUiState = emptyAudioPlayUiState();
    next.bookUrl = this.state.bookUrl;
    next.bookName = this.state.bookName;
    next.author = this.state.author;
    next.coverPath = this.state.coverPath;
    next.sourceOrigin = this.state.sourceOrigin;
    next.chapterIndex = this.state.chapterIndex;
    next.chapterTitle = this.state.chapterTitle;
    next.chapters = this.state.chapters.slice();
    next.lyricLines = this.state.lyricLines.slice();
    next.status = this.state.status;
    next.isLoading = this.state.isLoading;
    next.position = this.state.position;
    next.duration = this.state.duration;
    next.speed = this.state.speed;
    next.timerMinutes = this.state.timerMinutes;
    next.playMode = this.state.playMode;
    next.bgMode = this.state.bgMode;
    next.coverRatio = this.state.coverRatio;
    next.canLogin = this.state.canLogin;
    next.wakeLockEnabled = this.state.wakeLockEnabled;
    next.mediaControlEnabled = this.state.mediaControlEnabled;
    next.canPrevious = this.state.canPrevious;
    next.canNext = this.state.canNext;
    next.openCredits = this.state.openCredits;
    next.closeCredits = this.state.closeCredits;
    next.audioGain = this.state.audioGain;
    next.activeSheet = this.state.activeSheet;
    return next;
  }

  private emit(effect: AudioPlayEffect): void {
    this.notifyEffect(effect);
  }

  /** 页面卸载：上游 `onCleared()`。 */
  dispose(): void {
    if (this.mediaButtonOff !== undefined) {
      this.mediaButtonOff();
      this.mediaButtonOff = undefined;
    }
    this.coordinator.dispose();
  }
}

/** `AudioPlay.book()` 可能为 undefined，取 URL 时兜底空串。 */
function bookUrlOfBookOrEmpty(book: Book | undefined): string {
  return book === undefined ? '' : bookUrlOfBook(book);
}

function errorMessage(error: Object): string {
  return error instanceof Error ? error.message : String(error);
}

/** 供页面判断是否音频书。 */
export { audioBook, displayCoverOf, lyricOfChapter, AudioPlaySheet };
