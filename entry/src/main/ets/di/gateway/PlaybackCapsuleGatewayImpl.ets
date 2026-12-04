/**
 * `PlaybackCapsuleGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/service/playback/PlaybackCapsuleGatewayAdapter.kt`
 * 与 `domain/gateway/PlaybackCapsuleGateway.kt`。
 *
 * ## 上游做了什么
 * 胶囊是「朗读 / 有声书」两路播放的统一展示条。适配器维护两位可用性
 * （`availability: Pair<Boolean, Boolean>`），把两路各自的快照合成一个状态：
 *
 * ```kotlin
 * private val _state = MutableStateFlow(PlaybackCapsuleState())
 * override val state = availability.combine(_state) { … }.runningFold(PlaybackCapsuleState()) { previous, value ->
 *     val selected = selectPlaybackCapsule(value.readAloud, value.audioBook, previous.source)
 *     if (selected.source == null) previous.copy(source = null, isPaused = true) else selected
 * }
 * ```
 *
 * **`selected.source == null` 时不是直接返回空状态，而是保留上一帧的其它字段只把 source 置空、
 * isPaused 置真** —— 这样胶囊退场时还能用上一帧的封面做淡出，不会先闪成空白再消失。
 *
 * ## 本地差异（如实记录，不伪造）
 *
 * 1. **有声书侧读 `model/AudioPlay`**（批4 接入）。上游适配器读
 *    `AudioPlay.book?.bookUrl` / `AudioPlay.status` / `AudioPlay.durChapter` 等；
 *    本地对应物就是 `model/AudioPlay.ets`（上游 `model/AudioPlay.kt` 481 行的移植），
 *    播放动作转发到 `background/AudioPlayService.ets`（AVPlayer 承载）。
 *
 * 2. **朗读侧的事实来源是 `ReadAloudSessionStore`**（本轮新建，对齐上游
 *    `model/ReadAloudSessionStore.kt`）。上游适配器读的是 `BaseReadAloudService.isRun` 与
 *    `ReadAloud.bookSession`，本地对应的可达点就是那个 store。
 *
 * 3. **`state` 是 Promise 一次性快照**（本地接口签名如此），状态变化通过
 *    `onStateChanged` 订阅。
 */
import {
  PlaybackCapsuleSource,
  PlaybackCapsuleState,
  copyPlaybackCapsuleState,
  defaultPlaybackCapsuleState,
  selectPlaybackCapsule
} from '../../domain/model/PlaybackCapsuleState';
import { PlaybackCapsuleGateway } from '../../domain/gateway/PlaybackCapsuleGateway';
import {
  ReadAloudBookContext,
  ReadAloudSessionControls,
  ReadAloudSessionStore
} from '../../readaloud/ReadAloudSessionStore';
import { ReadAloudPlaybackInfo } from '../../model/readaloud/ReadAloudPlaybackQueue';
import { READ_ALOUD_SESSION_PAUSED, READ_ALOUD_SESSION_PLAYING } from '../../model/readaloud/ReadAloudSessionState';
import { AppLog } from '../../lib/AppLog';
import { AudioPlay } from '../../model/AudioPlay';
import { AudioPlayService } from '../../background/AudioPlayService';
import { PlayStatus } from '../../domain/contract/AudioPlayContract';
import { Book, BookChapter } from '../../model/Book';
import { EventBus, EventUnsubscribe } from '../../help/event/EventBusChannel';
import {
  ALOUD_STATE,
  AUDIO_PROGRESS,
  AUDIO_SIZE,
  AUDIO_STATE,
  AUDIO_SUB_TITLE,
  TTS_PROGRESS
} from '../../constant/EventBus';

/** 状态订阅者。 */
export type PlaybackCapsuleListener = (state: PlaybackCapsuleState) => void;

export class PlaybackCapsuleGatewayImpl implements PlaybackCapsuleGateway {
  /** 上游 `availability: MutableStateFlow(ReadAloud to AudioBook)`：两位分别是有没有会话。 */
  private readAloudAvailable: boolean = false;
  private audioBookAvailable: boolean = false;

  /**
   * 上游 `serviceAudioBookUrl`：音频服务当前持有的书 URL。
   * 只有它等于 `preparedAudioBookUrl` 时才算「这个 prepared 会话还活着」。
   */
  private serviceAudioBookUrl: string | undefined = undefined;
  /** 上游 `preparedAudioBookUrl`：已加载但尚未启动服务的有声书。 */
  private preparedAudioBookUrl: string | undefined = undefined;

  /** 上一帧状态（上游 `runningFold` 的 accumulator）。 */
  private current: PlaybackCapsuleState = defaultPlaybackCapsuleState();

  private readonly listeners: PlaybackCapsuleListener[] = [];

  /**
   * 上游 `PlaybackCapsuleGatewayAdapter.kt:44-53` 的 `events: callbackFlow`：
   * 订阅六个 tag，**任一变化都重新合成一次状态**。
   *
   * ```kotlin
   * val keys = listOf(
   *     EventBus.AUDIO_STATE, EventBus.AUDIO_PROGRESS, EventBus.AUDIO_SIZE,
   *     EventBus.AUDIO_SUB_TITLE, EventBus.ALOUD_STATE, EventBus.TTS_PROGRESS
   * )
   * keys.forEach { LiveEventBus.get<Any>(it).observeForever(observer) }
   * ```
   *
   * 为什么必须有这一条：胶囊的封面/标题/进度全来自 `AudioPlay` 与 `ReadAloudSessionStore`
   * 的**当前值**，只有引擎广播时它们才变；没有订阅就只能在页面主动 `refreshFromReadAloud()`
   * 时才更新，锁屏/后台切章时胶囊会停在旧标题。
   */
  private eventUnsubscribes: EventUnsubscribe[] = [];

  /** 订阅六个播放事件（幂等）。 */
  startListening(): void {
    if (this.eventUnsubscribes.length > 0) {
      return;
    }
    const tags: string[] = [
      AUDIO_STATE, AUDIO_PROGRESS, AUDIO_SIZE, AUDIO_SUB_TITLE, ALOUD_STATE, TTS_PROGRESS
    ];
    for (let index = 0; index < tags.length; index++) {
      this.eventUnsubscribes.push(EventBus.observe(tags[index], (): void => {
        this.publish();
      }));
    }
  }

  /** 退订六个播放事件。 */
  dispose(): void {
    const unsubscribes: EventUnsubscribe[] = this.eventUnsubscribes;
    this.eventUnsubscribes = [];
    for (let index = 0; index < unsubscribes.length; index++) {
      unsubscribes[index]();
    }
  }

  /** 上游 `override val state`：一次性快照。 */
  get state(): Promise<PlaybackCapsuleState> {
    return Promise.resolve(copyPlaybackCapsuleState(this.current));
  }

  /** 订阅胶囊状态变化。返回取消订阅函数。 */
  onStateChanged(listener: PlaybackCapsuleListener): () => void {
    this.listeners.push(listener);
    listener(copyPlaybackCapsuleState(this.current));
    return (): void => {
      const index = this.listeners.indexOf(listener);
      if (index >= 0) {
        this.listeners.splice(index, 1);
      }
    };
  }

  /**
   * 上游 `setSessionAvailable(source, available)`：
   * AudioBook 侧额外维护 `serviceAudioBookUrl` —— 变成可用时记下当前服务持有的书，
   * 变成不可用时先把 prepared 清掉再置空（避免留下指向已停服务的 prepared 书）。
   */
  setSessionAvailable(source: PlaybackCapsuleSource, available: boolean): void {
    if (source === PlaybackCapsuleSource.AudioBook) {
      if (available) {
        // 上游记的是 `AudioPlay.book?.bookUrl`（音频引擎持有的那本）。
        const book: Book | undefined = AudioPlay.book();
        this.serviceAudioBookUrl = book === undefined ? undefined : book.contentPath;
      } else {
        const prepared: string | undefined = this.serviceAudioBookUrl;
        this.serviceAudioBookUrl = undefined;
        if (prepared !== undefined) {
          this.clearPreparedAudioBook(prepared);
        }
      }
      this.audioBookAvailable = available;
    } else {
      this.readAloudAvailable = available;
    }
    this.publish();
  }

  /** 上游 `prepareAudioBook(bookUrl)`：记下「已加载但未启动」的书，胶囊据此显示暂停态。 */
  prepareAudioBook(bookUrl: string): void {
    this.preparedAudioBookUrl = bookUrl;
    this.publish();
  }

  /** 上游 `clearPreparedAudioBook(bookUrl)`：只清匹配的那一本，别把后来准备的清掉。 */
  clearPreparedAudioBook(bookUrl: string): void {
    if (this.preparedAudioBookUrl === bookUrl) {
      this.preparedAudioBookUrl = undefined;
    }
    if (this.serviceAudioBookUrl === bookUrl) {
      this.serviceAudioBookUrl = undefined;
    }
    this.publish();
  }

  /**
   * 上游 `togglePause(source)`：**只有当前展示的那一路**才响应
   * （`ownsSelectedSession`），否则会出现「胶囊显示朗读、点暂停却停了后台有声书」。
   */
  togglePause(source: PlaybackCapsuleSource): void {
    if (!this.ownsSelectedSession(source)) {
      return;
    }
    if (source === PlaybackCapsuleSource.ReadAloud) {
      const controls: ReadAloudSessionControls | undefined = ReadAloudSessionStore.readControls();
      if (controls === undefined) {
        return;
      }
      // 上游按 `BaseReadAloudService.pause` 的真假决定 resume/pause。
      if (ReadAloudSessionStore.isPlaying()) {
        controls.onPause();
      } else {
        controls.onPlay();
      }
      return;
    }
    // 有声书：上游三分支 —— 已暂停则 `AudioPlay.resume(context)`，否则 `AudioPlay.pause(context)`。
    // 暂停/续播都走 `AudioPlay`（它再转发到 `AudioPlayService`），与朗读侧同形。
    if (AudioPlayService.isPaused()) {
      AudioPlay.resume();
    } else {
      AudioPlay.pause();
    }
  }

  /** 上游 `stop(source)`：同样只对当前展示的那一路生效。 */
  stop(source: PlaybackCapsuleSource): void {
    if (!this.ownsSelectedSession(source)) {
      return;
    }
    if (source === PlaybackCapsuleSource.ReadAloud) {
      const controls: ReadAloudSessionControls | undefined = ReadAloudSessionStore.readControls();
      if (controls !== undefined) {
        controls.onStop();
      }
      return;
    }
    const prepared: string | undefined = this.preparedAudioBookUrl;
    if (prepared !== undefined) {
      this.clearPreparedAudioBook(prepared);
    }
    // 上游 `stop(source)` 的有声书分支：`AudioPlay.stop()` 停服务并落进度。
    AudioPlay.stop();
  }

  /**
   * 上游 `ownsSelectedSession(source)`：
   * 胶囊当前展示的就是这一路，且这一路确实有会话。
   */
  private ownsSelectedSession(source: PlaybackCapsuleSource): boolean {
    if (this.current.source !== source) {
      return false;
    }
    if (source === PlaybackCapsuleSource.ReadAloud) {
      return this.readAloudAvailable;
    }
    return this.audioBookAvailable
      || (this.preparedAudioBookUrl !== undefined && this.preparedAudioBookUrl === this.serviceAudioBookUrl);
  }

  /** 上游 `readAloudSnapshot()`：读 `ReadAloudSessionStore` 拼朗读侧快照。 */
  private readAloudSnapshot(): PlaybackCapsuleState {
    if (!this.readAloudAvailable) {
      return defaultPlaybackCapsuleState();
    }
    const book: ReadAloudBookContext | undefined = ReadAloudSessionStore.bookContext();
    if (book === undefined) {
      return defaultPlaybackCapsuleState();
    }
    const session = ReadAloudSessionStore.state();
    const playback: ReadAloudPlaybackInfo = session.playback;
    return {
      source: PlaybackCapsuleSource.ReadAloud,
      bookUrl: book.bookUrl,
      bookName: book.bookName,
      author: book.author,
      coverPath: book.coverPath,
      sourceOrigin: book.sourceOrigin,
      isPaused: session.status !== READ_ALOUD_SESSION_PLAYING,
      progress: ReadAloudSessionStore.progressRatio(),
      inBookshelf: book.inBookshelf,
      chapterTitle: playback.chapterTitle,
      chapterIndex: playback.chapterIndex
    };
  }

  /**
   * 上游 `audioBookSnapshot()`：从音频引擎读当前会话。
   *
   * 上游那条 `!availability.second && preparedAudioBookUrl != book.bookUrl → 空` 的判据
   * 在这里照原样：服务持有书与 prepared 不匹配时返回空状态，否则按 `AudioPlay` 的真实字段拼。
   */
  private audioBookSnapshot(): PlaybackCapsuleState {
    if (!this.audioBookAvailable) {
      return defaultPlaybackCapsuleState();
    }
    if (this.preparedAudioBookUrl === undefined
      || this.preparedAudioBookUrl !== this.serviceAudioBookUrl) {
      return defaultPlaybackCapsuleState();
    }
    const book: Book | undefined = AudioPlay.book();
    if (book === undefined) {
      return defaultPlaybackCapsuleState();
    }
    const chapter: BookChapter | undefined = AudioPlay.durChapter();
    const audioSize: number = AudioPlay.durAudioSize();
    const position: number = AudioPlay.durChapterPos();
    return {
      source: PlaybackCapsuleSource.AudioBook,
      bookUrl: book.contentPath,
      bookName: book.title,
      author: book.author,
      coverPath: book.coverUri,
      sourceOrigin: book.origin,
      isPaused: AudioPlay.status() !== PlayStatus.PLAY,
      // 上游 `progress` 是 0..1 的播放比例；音频大小未知时按 0 处理（与上游 `durAudioSize == 0` 同）。
      progress: audioSize <= 0 ? 0 : Math.max(0, Math.min(1, position / audioSize)),
      inBookshelf: AudioPlay.inBookshelf(),
      chapterTitle: chapter === undefined ? book.lastChapter : chapter.title,
      chapterIndex: AudioPlay.durChapterIndex()
    };
  }

  /**
   * 上游 `runningFold` 的那一步：合成两路快照并做「退场保留上一帧」处理。
   */
  private publish(): void {
    const readAloud: PlaybackCapsuleState = this.readAloudSnapshot();
    const audioBook: PlaybackCapsuleState = this.audioBookSnapshot();
    const selected: PlaybackCapsuleState = selectPlaybackCapsule(
      readAloud, audioBook, this.current.source);
    if (selected.source === undefined) {
      // 上游：`previous.copy(source = null, isPaused = true)` —— 保留封面供淡出。
      const previous: PlaybackCapsuleState = copyPlaybackCapsuleState(this.current);
      previous.source = undefined;
      previous.isPaused = true;
      this.current = previous;
    } else {
      this.current = copyPlaybackCapsuleState(selected);
    }
    this.notify();
  }

  private notify(): void {
    const snapshot: PlaybackCapsuleState = copyPlaybackCapsuleState(this.current);
    const listeners: PlaybackCapsuleListener[] = this.listeners.slice();
    for (let index = 0; index < listeners.length; index++) {
      try {
        listeners[index](snapshot);
      } catch (_) {
        // 单个订阅者抛错不影响其他订阅者。
      }
    }
  }

  /**
   * 朗读会话三态变化时由页面调用（对齐上游 `BaseReadAloudService` 每次 emit 都触发合成）。
   * 页面在 `SystemTtsPlayer.onStateChange` 里调它，胶囊就会跟着更新。
   */
  refreshFromReadAloud(): void {
    const status = ReadAloudSessionStore.state().status;
    this.readAloudAvailable = status === READ_ALOUD_SESSION_PLAYING || status === READ_ALOUD_SESSION_PAUSED;
    this.publish();
  }
}
