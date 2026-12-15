/**
 * 听书播放页状态容器，逐条对齐上游：
 *   - `ui/book/readaloud/player/ReadAloudPlayerViewModel.kt`（335 行）的 toUiState 投影、
 *     onIntent 20 支分派、cycleBgMode、目录列表映射缓存；
 *   - `ui/book/readaloud/player/ReadAloudPlayerCoordinator.kt:525-548` 的
 *     `ReadAloudPlayerSourceState` 状态模型（本文件 export 的同名 interface）；
 *   - `ui/book/readaloud/player/ReadAloudPlayerContract.kt`（108 行）的契约，本地契约见
 *     `domain/contract/ReadAloudPlayerContract.ets`（253 行，不改）。
 *
 * ## 架构差异与职责边界（对齐 upstream 时的本地适配）
 *
 * 上游是「VM + Coordinator」两层：Coordinator 用 Flow 封装引擎状态，VM 用 combine 把
 * coordinator.state / AppConfigStore 的背景档 / activeSheet 三股流合成 uiState。
 * 本地没有 Flow，全局 TTS 引擎（SystemTtsPlayer 单例）与朗读状态由 `pages/Index.ets`
 * 持有（它订阅 onStateChange/onTextChange/onUnitAdvance/onChapterEnd，被胶囊和控制条共用）。
 * 因此 **Coordinator 层留在 Index.ets，不搬、不改 Index.ets**，本容器只承接上游 VM 的
 * 全部真正逻辑：
 *   1. 通过注入的 `sourceProvider: () => ReadAloudPlayerSourceState` 拿到引擎状态快照
 *      （等价上游 `coordinator.snapshot()` / `coordinator.state` 的当前值）；
 *   2. 通过注入的 `handlers` 对象把动作分派给宿主的 Coordinator 等价操作（togglePause /
 *      stop / previousParagraph / ... / selectVoice / clearTtsCache / setBgMode）；
 *   3. 背景档由注入的 `handlers.setBgMode` 写回宿主偏好（见下方适配说明 1）；
 *   4. `SetSpeed` / `SetTimer` / `SetTimerMode` / `SetTimerChapters` /
 *      `SetFinishCurrentChapterAfterTimer` 经 `settingsGateway.update` 写持久化设置，
 *      `SelectVoice` 经 handlers 写回（写设置归 gateway，作用于当前播放实例归 handlers，
 *      与上游 Coordinator 各方法同构）；
 *   5. `SwitchToClassic` 发 `ReturnToClassic` effect，`OpenSheet` / `DismissSheet` 管 activeSheet；
 *   6. `SeekTo` 通过 handlers.seekTo 回传 `chapterLength`（取自当前 uiState，等价上游
 *      `uiState.value.chapterLength`）。
 *
 * ## 本地适配（均为架构差异，不改上游语义）
 *
 * 1. **背景档写回路径**。上游 `cycleBgMode` 把档位写 `AppConfigStore.putInt(
 *    PreferKey.readAloudPlayerBgMode)`（`ReadAloudPlayerViewModel.kt:222-230`），并通过
 *    `AppConfigStore.observeInt` 那一路 combine 回 uiState。本地没有 AppConfigStore：
 *    背景档持久化在 `data/repository/ReadAloudSettingsRepository.ets` 的
 *    `ReadAloudSettingsSnapshot.playerBgMode`（:60），由 Index.ets:15106-15114 的
 *    `onPlayerBgModeChange` 写回。领域模型 `domain/model/settings/ReadAloudSettings.ets`
 *    没有 `playerBgMode`，gateway 的 `toLocal` 也把它从 fallback 原样保留
 *    （`di/gateway/ReadAloudSettingsGatewayImpl.ets:145`），所以 **不能** 通过
 *    `settingsGateway.update` 写这个字段。本容器把新档位经 `handlers.setBgMode` 回调写回
 *    宿主真实偏好，自己只缓存一份当前档位（见 `bgModeValue`）用于 uiState 投影，不依赖
 *    gateway 的字段回读。
 * 2. **只读的全局运行态**。上游 `uiState.readAloudRunning = BaseReadAloudService.isRun`
 *    （`:286`）。本地 SystemTtsPlayer 不暴露 isRun，宿主 Index 用 `aloudStateNum` 等状态
 *    维持运行标记，所以本容器把它作为 source 的一个只读字段 `readAloudRunning`，
 *    由 sourceProvider 填入（超出上游 525-548 的字段集合，属于平台适配字段，见该字段注释）。
 * 3. **无 Flow 的状态发布**。上游 `uiState` 是 StateFlow，本地用 `bindStateSink` 回调推快照
 *    （对齐本地 `viewmodel/AllBookmarkViewModel.ets:112-119` 范式），`bindEffectSink` 推一次性
 *    副作用；`snapshot()` 深拷贝；内存字段（activeSheet / bgModeValue）改动后重算 state 再
 *    publish（AllBookmarkViewModel.ets:130-141 的注释记录了「改完必须重算」这个坑）。
 * 4. **纯函数的落点**。语速收敛、定时归一化用本地已有的
 *    `readaloud/PlaybackTimer.ets`（`coerceReadAloudSpeed` / `PlaybackTimer.normalize*`，
 *    对应上游 `ReadAloudPlayerCoordinator.kt:550-565` 与 `domain/model/PlaybackTimer.kt`），
 *    不在本文件重造。
 */

import {
  PlayerChapterRow,
} from '../pages/ReadAloudPlayerPage';
import {
  ReadAloudPlayerEffect,
  ReadAloudPlayerIntent,
  ReadAloudPlayerSheet,
  ReadAloudPlayerUiState,
  ReadAloudTextLineUi,
  emptyReadAloudPlayerUiState,
  readAloudPlayerEffectReturnToClassic,
  readAloudPlayerEffectTtsCacheCleared,
} from '../domain/contract/ReadAloudPlayerContract';
import {
  ReadAloudBgMode,
} from '../domain/contract/AudioPlayContract';
import {
  ReadAloudSettings,
  ReadAloudTimerMode,
  readAloudTimerModeFromStorage,
} from '../domain/model/settings/ReadAloudSettings';
import {
  ReadAloudSettingsGateway,
} from '../domain/gateway/ReadAloudSettingsGateway';
import {
  ReadAloudVoiceItemUi,
} from '../readaloud/ReadAloudVoiceCatalog';
import {
  PlaybackTimer,
  coerceReadAloudSpeed,
} from '../readaloud/PlaybackTimer';

/**
 * 上游 `ReadAloudPlayerCoordinator.kt:518-523 ReadAloudChapterSourceState`。
 * 与本地 `PlayerChapterRow`（`pages/ReadAloudPlayerPage.ets:46-51`）字段同名同义。
 */
export interface ReadAloudChapterSourceState {
  index: number;
  title: string;
  isVolume: boolean;
  tocLevel: number;
}

/**
 * 上游 `ReadAloudPlayerCoordinator.kt:525-548 ReadAloudPlayerSourceState`。
 *
 * 由宿主（Index.ets 接线时）从 Coordinator 等价状态组装，VM 每次 refresh / onIntent 前
 * 通过注入的 sourceProvider 取一份快照。字段逐项照抄上游；`readAloudRunning` 是唯一的
 * 本地适配字段（见文件头适配 2）。
 */
export interface ReadAloudPlayerSourceState {
  bookUrl: string;
  bookName: string;
  author: string;
  coverPath: string | undefined;
  sourceOrigin: string | undefined;
  chapterIndex: number;
  chapterTitle: string;
  chapters: ReadAloudChapterSourceState[];
  chapterText: string;
  textLines: ReadAloudTextLineUi[];
  chapterPosition: number;
  chapterLength: number;
  playbackText: string;
  engineName: string;
  speakerName: string;
  isPaused: boolean;
  speed: number;
  timerMinutes: number;
  timerMode: string;
  timerChapters: number;
  finishCurrentChapterAfterTimer: boolean;
  voices: ReadAloudVoiceItemUi[];
  /** 本地适配：上游投影 `BaseReadAloudService.isRun`，由宿主注入。 */
  readAloudRunning: boolean;
}

/**
 * 宿主动作回调集合，对应上游 Coordinator 的各操作方法。
 *
 * 方法名与上游 `ReadAloudPlayerCoordinator.kt` 的 public 方法一一对应；返回 Promise 的
 * 是上游 `suspend fun`（`clearTtsCache` / `setSpeed` / `setTimer` / `setTimerMode` /
 * `setTimerChapters` / `setFinishCurrentChapterAfterTimer` / `selectVoice`），其余是普通 fun。
 * 本地 Coordinator 层留在 Index.ets，这些方法由接线方指向那里的实现。
 *
 * 接线契约：`setSpeed` / `setTimer` / `setTimerMode` / `setTimerChapters` /
 * `setFinishCurrentChapterAfterTimer` 只负责把已写好的设置作用到播放实例（上游 coordinator
 * 内部第二步），不要再写一遍持久化设置——持久化已由本容器通过 settingsGateway.update 完成；
 * `setBgMode` 例外，它承担背景档的全部持久化（上游写 AppConfigStore，本地写宿主偏好）。
 */
export interface ReadAloudPlayerHandlers {
  /** 上游 `coordinator.refresh()`（:222），让宿主重建 source 快照。 */
  refresh: () => void;
  /** 上游 `coordinator.togglePause()`（:295）。 */
  togglePause: () => void;
  /** 上游 `coordinator.stop()`（:307）。 */
  stop: () => void;
  /** 上游 `coordinator.previousParagraph()`（:309）。 */
  previousParagraph: () => void;
  /** 上游 `coordinator.nextParagraph()`（:310）。 */
  nextParagraph: () => void;
  /** 上游 `coordinator.previousChapter()`（:311）。 */
  previousChapter: () => void;
  /** 上游 `coordinator.nextChapter()`（:312）。 */
  nextChapter: () => void;
  /** 上游 `coordinator.selectChapter(index)`（:313）。 */
  selectChapter: (index: number) => void;
  /** 上游 `coordinator.seekTo(chapterPosition, chapterLength)`（:375）。 */
  seekTo: (chapterPosition: number, chapterLength: number) => void;
  /** 上游 `coordinator.clearTtsCache()`（:315）。 */
  clearTtsCache: () => Promise<void>;
  /** 上游 `coordinator.setSpeed(value)`（:319）。 */
  setSpeed: (value: number) => Promise<void>;
  /** 上游 `coordinator.setTimer(minutes)`（:324）。 */
  setTimer: (minutes: number) => Promise<void>;
  /** 上游 `coordinator.setTimerMode(mode)`（:338）。 */
  setTimerMode: (mode: ReadAloudTimerMode) => Promise<void>;
  /** 上游 `coordinator.setTimerChapters(chapters)`（:358）。 */
  setTimerChapters: (chapters: number) => Promise<void>;
  /** 上游 `coordinator.setFinishCurrentChapterAfterTimer(value)`（:371）。 */
  setFinishCurrentChapterAfterTimer: (value: boolean) => Promise<void>;
  /** 上游 `coordinator.selectVoice(voiceId)`（:380）。 */
  selectVoice: (voiceId: string) => Promise<void>;
  /** 本地适配：背景档写回（见文件头适配 1，上游是 AppConfigStore.putInt）。 */
  setBgMode: (mode: number) => Promise<void>;
}

/** 上游 `ReadAloudPlayerViewModel.kt:29-33` 的构造参数，本地改为可注入的函数对象。 */
export class ReadAloudPlayerViewModel {
  private state: ReadAloudPlayerUiState = emptyReadAloudPlayerUiState();
  private stateSink: ((state: ReadAloudPlayerUiState) => void) | undefined = undefined;
  private effectSink: ((effect: ReadAloudPlayerEffect) => void) | undefined = undefined;

  /** 上游 `combine(... activeSheet ...)` 的第三股流，本地是内存字段。 */
  private activeSheet: ReadAloudPlayerSheet | undefined = undefined;
  /**
   * 上游 `AppConfigStore.observeInt(PreferKey.readAloudPlayerBgMode)` 那一路 combine 的当前值；
   * 初始回退 `ReadAloudBgMode.Blur`（上游 `ReadAloudPlayerViewModel.kt:62, :302-305`）。
   */
  private bgModeValue: number = ReadAloudBgMode.Blur;

  /**
   * 目录列表映射缓存，对齐上游 `ReadAloudPlayerViewModel.kt:232-256`：
   * `chaptersCacheSource` 是上一帧 chapters 的引用，`chaptersCache` 是映射结果；
   * 同一个 source 数组（TTS 逐词回调不会换 chapters 引用）直接复用，不重新 map。
   */
  private chaptersCacheSource: ReadAloudChapterSourceState[] | undefined = undefined;
  private chaptersCache: PlayerChapterRow[] = [];

  /** 注入依赖显式字段声明 + 构造函数赋值（对齐 `BookInfoEditViewModel.ets:56-65` 本地范式）。 */
  private readonly sourceProvider: () => ReadAloudPlayerSourceState;
  private readonly handlers: ReadAloudPlayerHandlers;
  private readonly settingsGateway: ReadAloudSettingsGateway;

  /**
   * @param sourceProvider 引擎状态快照提供者（等价 `coordinator.snapshot()`）。
   * @param handlers 宿主动作回调集合（对应 Coordinator 的各操作方法）。
   * @param settingsGateway 听书设置网关：承接上游 coordinator 内部的设置写入语义。
   */
  constructor(
    sourceProvider: () => ReadAloudPlayerSourceState,
    handlers: ReadAloudPlayerHandlers,
    settingsGateway: ReadAloudSettingsGateway,
  ) {
    this.sourceProvider = sourceProvider;
    this.handlers = handlers;
    this.settingsGateway = settingsGateway;
    this.refresh();
  }

  bindStateSink(sink: (state: ReadAloudPlayerUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: ReadAloudPlayerEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): ReadAloudPlayerUiState {
    return this.snapshot();
  }

  /**
   * 取一份新的 source 快照并重算 uiState，对齐上游 `uiState` combine 的任一输入变化。
   * 宿主在引擎状态变化（onStateChange / onTextChange / onUnitAdvance / onChapterEnd）后调用。
   * 注意：改了本容器内存字段（activeSheet / bgModeValue）后也必须调用本方法再 publish，
   * 否则 state 里还是旧快照（见文件头适配 3）。
   */
  refresh(): void {
    this.state = this.toUiState(this.sourceProvider(), this.bgModeValue, this.activeSheet);
    this.publish();
  }

  /** 页面销毁时调用，断开回调避免野指针（对齐本地 VM 范式）。 */
  dispose(): void {
    this.stateSink = undefined;
    this.effectSink = undefined;
  }

  /** 上游 `onIntent(intent)`（:72-115）的 20 支分派。 */
  onIntent(intent: ReadAloudPlayerIntent): void {
    switch (intent.kind) {
      case 'Refresh':
        this.handlers.refresh();
        this.refresh();
        break;
      case 'TogglePause':
        this.handlers.togglePause();
        break;
      case 'StopReadAloud':
        this.handlers.stop();
        break;
      case 'PreviousParagraph':
        this.handlers.previousParagraph();
        break;
      case 'NextParagraph':
        this.handlers.nextParagraph();
        break;
      case 'PreviousChapter':
        this.handlers.previousChapter();
        break;
      case 'NextChapter':
        this.handlers.nextChapter();
        break;
      case 'SwitchToClassic':
        // 上游 :81：只发 effect，由宿主决定怎么回经典界面。
        this.emit(readAloudPlayerEffectReturnToClassic());
        break;
      case 'CycleBgMode':
        this.cycleBgMode();
        break;
      case 'SelectChapter':
        this.handlers.selectChapter(intent.numberValue);
        break;
      case 'SetBgMode':
        // 上游 :84-87 写 AppConfigStore；本地经 handlers 写偏好（文件头适配 1）。
        this.setBgMode(intent.numberValue);
        break;
      case 'SetSpeed':
        this.setSpeed(intent.numberValue);
        break;
      case 'SetTimer':
        this.setTimer(intent.numberValue);
        break;
      case 'SetTimerMode':
        // 上游 :94-96 把 storage 字符串转枚举后交给 coordinator。
        this.setTimerMode(readAloudTimerModeFromStorage(intent.textValue));
        break;
      case 'SetTimerChapters':
        this.setTimerChapters(intent.numberValue);
        break;
      case 'SetFinishCurrentChapterAfterTimer':
        this.setFinishCurrentChapterAfterTimer(intent.boolValue);
        break;
      case 'SelectVoice':
        void this.handlers.selectVoice(intent.textValue).then(() => {
          // 上游 selectVoice 尾部有 `refresh()`（Coordinator.kt:438），换音色后状态变了。
          this.handlers.refresh();
          this.refresh();
        });
        break;
      case 'OpenSheet':
        // 上游 :108：activeSheet.value = intent.sheet，改完 combine 会重算 uiState。
        this.activeSheet = intent.sheet;
        this.refresh();
        break;
      case 'DismissSheet':
        // 上游 :109：activeSheet.value = null。
        this.activeSheet = undefined;
        this.refresh();
        break;
      case 'SeekTo':
        // 上游 :110-113：chapterLength 取当前 uiState（不是 source）。
        this.handlers.seekTo(intent.numberValue, this.state.chapterLength);
        break;
      default:
        break;
    }
  }

  /**
   * 上游 `clearTtsCache()`（:215-220）：干完活发 `TtsCacheCleared` effect。
   * 上游是 internal 方法，由页面直接调；本地保留 public 供宿主调用。
   */
  clearTtsCache(): void {
    void this.handlers.clearTtsCache().then((): void => {
      this.emit(readAloudPlayerEffectTtsCacheCleared());
    });
  }

  /** 上游 `cycleBgMode()`（:222-230）：Solid→Blur→FlowingLight→Transparent→Solid。 */
  private cycleBgMode(): void {
    const next: number = this.nextBgMode(this.bgModeValue);
    this.setBgMode(next);
  }

  /** 上游 `when (readBgMode())` 的四档循环（:223-228）。 */
  private nextBgMode(mode: number): number {
    if (mode === ReadAloudBgMode.Solid) {
      return ReadAloudBgMode.Blur;
    }
    if (mode === ReadAloudBgMode.Blur) {
      return ReadAloudBgMode.FlowingLight;
    }
    if (mode === ReadAloudBgMode.FlowingLight) {
      return ReadAloudBgMode.Transparent;
    }
    // else -> Solid（上游 :227）
    return ReadAloudBgMode.Solid;
  }

  /**
   * 背景档设置。上游 CycleBgMode 与 SetBgMode 都直接写 AppConfigStore，没有 coordinator 调用；
   * 本地更新缓存并重算 state，真实持久化交给 handlers.setBgMode 写回宿主偏好（文件头适配 1）。
   */
  private setBgMode(value: number): void {
    const mode: number = Math.max(ReadAloudBgMode.Solid, Math.min(ReadAloudBgMode.Transparent, Math.trunc(value)));
    this.bgModeValue = mode;
    this.refresh();
    // 领域模型没有 playerBgMode 字段（见文件头适配 1），gateway 的 toLocal 对 playerBgMode
    // 又是从 fallback 原样保留（ReadAloudSettingsGatewayImpl.ets:145），所以这里不能用
    // gateway.update 写这个字段——真实的持久化由 handlers.setBgMode 完成。此处不调用
    // gateway.update，避免误导读者以为档位经由设置网关写盘。
    void this.handlers.setBgMode(mode);
  }

  /**
   * 上游 `coordinator.setSpeed(value)`（Coordinator.kt:319-322）：
   * `coerceIn(READ_ALOUD_SPEED_MIN, READ_ALOUD_SPEED_MAX)` 后写 `ttsSpeechRate`，再 `upTtsSpeechRate`。
   * 设置写入归 gateway，播放实例刷新归 handlers（与上游 coordinator 内部两步同构）。
   */
  private setSpeed(value: number): void {
    const speed: number = coerceReadAloudSpeed(value);
    void this.settingsGateway.update((settings: ReadAloudSettings): ReadAloudSettings => {
      settings.ttsSpeechRate = speed;
      return settings;
    }).then((): void => {
      // 落盘完成后再驱动播放实例：scheduleAloudTimer 等宿主方法读的是设置快照，
      // 必须与 gateway.update 串行，否则会读到写盘前的旧值。
      this.refresh();
      void this.handlers.setSpeed(speed);
    });
  }

  /**
   * 上游 `coordinator.setTimer(minutes)`（Coordinator.kt:324-335）：
   * 归一化分钟、切到 Minute 模式、清章节配额，再驱动播放实例。
   */
  private setTimer(minutes: number): void {
    const timer: number = PlaybackTimer.normalize(minutes);
    void this.settingsGateway.update((settings: ReadAloudSettings): ReadAloudSettings => {
      settings.ttsTimer = timer;
      settings.timerMode = ReadAloudTimerMode.Minute;
      settings.timerChapters = 0;
      return settings;
    }).then((): void => { this.refresh(); void this.handlers.setTimer(timer); });
  }

  /**
   * 上游 `coordinator.setTimerMode(mode)`（Coordinator.kt:338-355）：
   * 切过去的模式若没设过值等于关闭；两种模式互斥，各清对方的配额。
   */
  private setTimerMode(mode: ReadAloudTimerMode): void {
    void this.settingsGateway.update((settings: ReadAloudSettings): ReadAloudSettings => {
      settings.timerMode = mode;
      settings.ttsTimer = mode === ReadAloudTimerMode.Chapter ? 0 : settings.ttsTimer;
      settings.timerChapters = mode === ReadAloudTimerMode.Minute ? 0 : settings.timerChapters;
      return settings;
    }).then((): void => { this.refresh(); void this.handlers.setTimerMode(mode); });
  }

  /** 上游 `coordinator.setTimerChapters(chapters)`（Coordinator.kt:358-368）。 */
  private setTimerChapters(chapters: number): void {
    const quota: number = PlaybackTimer.normalizeChapters(chapters);
    void this.settingsGateway.update((settings: ReadAloudSettings): ReadAloudSettings => {
      settings.timerChapters = quota;
      settings.timerMode = ReadAloudTimerMode.Chapter;
      settings.ttsTimer = 0;
      return settings;
    }).then((): void => { this.refresh(); void this.handlers.setTimerChapters(quota); });
  }

  /** 上游 `coordinator.setFinishCurrentChapterAfterTimer(value)`（Coordinator.kt:371-373）。 */
  private setFinishCurrentChapterAfterTimer(value: boolean): void {
    void this.settingsGateway.update((settings: ReadAloudSettings): ReadAloudSettings => {
      settings.finishCurrentChapterAfterTimer = value;
      return settings;
    }).then((): void => { this.refresh(); void this.handlers.setFinishCurrentChapterAfterTimer(value); });
  }

  /**
   * 上游 `toUiState(source, bgMode, sheet)`（ReadAloudPlayerViewModel.kt:258-296）的 22 字段投影。
   * 本地契约字段数 22（见 `domain/contract/ReadAloudPlayerContract.ets:39-77`），
   * 上游 Kotlin 契约的 `voices` 等字段已含在内。
   */
  private toUiState(source: ReadAloudPlayerSourceState, bgMode: number,
    sheet: ReadAloudPlayerSheet | undefined): ReadAloudPlayerUiState {
    // 上游 :263-265：indexOfLast { it.chapterPosition <= source.chapterPosition }。
    // ArkTS 数组没有 indexOfLast，用倒序循环实现同一语义；没有命中时为 -1。
    let activeIndex: number = -1;
    for (let i: number = source.textLines.length - 1; i >= 0; i--) {
      if (source.textLines[i].chapterPosition <= source.chapterPosition) {
        activeIndex = i;
        break;
      }
    }
    // 上游 :266：chapters 映射带缓存（:232-256）。
    const chapters: PlayerChapterRow[] = this.chaptersOf(source.chapters);
    const activeLine: ReadAloudTextLineUi | undefined =
      activeIndex >= 0 ? source.textLines[activeIndex] : undefined;
    // 上游 :280：getOrNull(activeIndex + 1)?.text.orEmpty()。
    const nextLine: ReadAloudTextLineUi | undefined =
      activeIndex + 1 >= 0 && activeIndex + 1 < source.textLines.length
        ? source.textLines[activeIndex + 1] : undefined;
    return {
      bookUrl: source.bookUrl,
      bookName: source.bookName,
      author: source.author,
      coverPath: source.coverPath,
      sourceOrigin: source.sourceOrigin,
      chapterIndex: source.chapterIndex,
      chapterTitle: source.chapterTitle,
      chapters: chapters,
      chapterText: source.chapterText,
      textLines: source.textLines,
      activeTextLine: activeIndex,
      // 上游 :279：getOrNull(activeIndex)?.text ?: source.playbackText。
      currentText: activeLine === undefined ? source.playbackText : activeLine.text,
      nextText: nextLine === undefined ? '' : nextLine.text,
      chapterPosition: source.chapterPosition,
      chapterLength: source.chapterLength,
      engineName: source.engineName,
      speakerName: source.speakerName,
      isPaused: source.isPaused,
      // 上游 :286：BaseReadAloudService.isRun（本地适配字段，见文件头适配 2）。
      readAloudRunning: source.readAloudRunning,
      speed: source.speed,
      timerMinutes: source.timerMinutes,
      timerMode: source.timerMode,
      timerChapters: source.timerChapters,
      finishCurrentChapterAfterTimer: source.finishCurrentChapterAfterTimer,
      bgMode: bgMode,
      activeSheet: sheet,
      voices: source.voices,
    };
  }

  /** 上游 `chaptersOf(source)`（:241-256）：只在 chapters 数组引用变化时重映射。 */
  private chaptersOf(source: ReadAloudChapterSourceState[]): PlayerChapterRow[] {
    if (this.chaptersCacheSource === source) {
      return this.chaptersCache;
    }
    const rows: PlayerChapterRow[] = source.map(
      (chapter: ReadAloudChapterSourceState): PlayerChapterRow => {
        return {
          index: chapter.index,
          title: chapter.title,
          isVolume: chapter.isVolume,
          tocLevel: chapter.tocLevel,
        };
      });
    this.chaptersCacheSource = source;
    this.chaptersCache = rows;
    return rows;
  }

  /** 上游 `effect(value)`（:298-300）：_effects.tryEmit。 */
  private emit(effect: ReadAloudPlayerEffect): void {
    const sink = this.effectSink;
    if (sink !== undefined) {
      sink(effect);
    }
  }

  private publish(): void {
    const sink = this.stateSink;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
  }

  /** 状态快照：数组与对象逐层拷贝，避免界面与容器共享引用（对齐本地 VM 范式）。 */
  private snapshot(): ReadAloudPlayerUiState {
    const state = this.state;
    const chapters: PlayerChapterRow[] = state.chapters.map(
      (row: PlayerChapterRow): PlayerChapterRow => {
        return { index: row.index, title: row.title, isVolume: row.isVolume, tocLevel: row.tocLevel };
      });
    const textLines: ReadAloudTextLineUi[] = state.textLines.map(
      (line: ReadAloudTextLineUi): ReadAloudTextLineUi => {
        return { text: line.text, chapterPosition: line.chapterPosition };
      });
    const voices: ReadAloudVoiceItemUi[] = state.voices.map(
      (voice: ReadAloudVoiceItemUi): ReadAloudVoiceItemUi => {
        return {
          id: voice.id,
          name: voice.name,
          engineType: voice.engineType,
          engineId: voice.engineId,
          engineName: voice.engineName,
          isSelected: voice.isSelected,
          isEngineDefault: voice.isEngineDefault,
          systemPerson: voice.systemPerson,
        };
      });
    const sheet: ReadAloudPlayerSheet | undefined = state.activeSheet;
    return {
      bookUrl: state.bookUrl,
      bookName: state.bookName,
      author: state.author,
      coverPath: state.coverPath,
      sourceOrigin: state.sourceOrigin,
      chapterIndex: state.chapterIndex,
      chapterTitle: state.chapterTitle,
      chapters: chapters,
      chapterText: state.chapterText,
      textLines: textLines,
      activeTextLine: state.activeTextLine,
      currentText: state.currentText,
      nextText: state.nextText,
      chapterPosition: state.chapterPosition,
      chapterLength: state.chapterLength,
      engineName: state.engineName,
      speakerName: state.speakerName,
      isPaused: state.isPaused,
      readAloudRunning: state.readAloudRunning,
      speed: state.speed,
      timerMinutes: state.timerMinutes,
      timerMode: state.timerMode,
      timerChapters: state.timerChapters,
      finishCurrentChapterAfterTimer: state.finishCurrentChapterAfterTimer,
      bgMode: state.bgMode,
      activeSheet: sheet === undefined ? undefined : { kind: sheet.kind },
      voices: voices,
    };
  }
}
