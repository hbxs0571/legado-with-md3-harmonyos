/**
 * 朗读会话的进程内状态源，逐条对齐上游
 * `app/src/main/java/io/legado/app/model/ReadAloudSessionStore.kt`（StateFlow 持有，不落盘）。
 *
 * 上游用它回答三个问题：现在播没播、播到哪、定时器还剩多少；「跟随朗读位置」标志也在里面。
 * 本地原先只有 `model/readaloud/ReadAloudSessionState.ets` 的数据结构、没有持有者，
 * 页面 `pages/Index.ets` 用几个 @State 各自记一份。这里补上持有者，让
 * `PlaybackCapsuleGatewayImpl` 与后续的朗读 UseCase 有一个共同的读点。
 *
 * ## 两处平台适配（上游不需要，本地必须补）
 *
 * 1. **书上下文**。上游 `PlaybackCapsuleGatewayAdapter.readAloudSnapshot()` 直接从
 *    `ReadAloud.bookSession.book` 取书名/作者/封面/来源，因为 `BaseReadAloudService` 持有
 *    `Book` 实体。本地播放器 `SystemTtsPlayer` 只带 `bookUrl` + 章名（见 `setBookContext`），
 *    拿不到 `Book`。所以这里额外存一份 `ReadAloudBookContext`，由页面在启动朗读时写入。
 *
 * 2. **控制回调**。上游 `togglePause` 直接调 `BaseReadAloudService.pause` 这个伴生对象静态属性，
 *    是「服务级」的可达点。本地播放器实例是页面的私有字段，网关够不到，因此这里存一组
 *    控制回调，由页面注册（与 `ReadAloudBackgroundTask.setControlHandlers` 同一份 handler 对象）。
 *
 * 二者都只做「把页面已知的事实暴露给网关」，不改变任何播放行为。
 */
import { ReadAloudPlaybackInfo, defaultReadAloudPlaybackInfo } from '../model/readaloud/ReadAloudPlaybackQueue';
import {
  READ_ALOUD_SESSION_IDLE,
  ReadAloudSessionState,
  ReadAloudSessionStatus,
  copyReadAloudSessionState,
  defaultReadAloudSessionState
} from '../model/readaloud/ReadAloudSessionState';

/** 当前朗读书的最小上下文（上游从 `ReadAloud.bookSession.book` 直接读，本地补存）。 */
export interface ReadAloudBookContext {
  bookUrl: string;
  bookName: string;
  author: string;
  coverPath: string | undefined;
  sourceOrigin: string | undefined;
  inBookshelf: boolean;
}

/** 朗读控制回调（与 `ReadAloudControlHandlers` 的播放/暂停/停止三项同义）。 */
export interface ReadAloudSessionControls {
  onPlay: () => void;
  onPause: () => void;
  onStop: () => void;
}

export class ReadAloudSessionStore {
  private static stateValue: ReadAloudSessionState = defaultReadAloudSessionState();
  private static book: ReadAloudBookContext | undefined = undefined;
  private static controls: ReadAloudSessionControls | undefined = undefined;

  /** 上游 `val state: StateFlow<ReadAloudSessionState>`：本地取一次性快照。 */
  static state(): ReadAloudSessionState {
    return copyReadAloudSessionState(ReadAloudSessionStore.stateValue);
  }

  /** 上游 `setStatus(status)`。 */
  static setStatus(status: ReadAloudSessionStatus): void {
    const next: ReadAloudSessionState = copyReadAloudSessionState(ReadAloudSessionStore.stateValue);
    next.status = status;
    ReadAloudSessionStore.stateValue = next;
  }

  /** 上游 `updatePlayback(playback)`。 */
  static updatePlayback(playback: ReadAloudPlaybackInfo): void {
    const next: ReadAloudSessionState = copyReadAloudSessionState(ReadAloudSessionStore.stateValue);
    next.playback = playback;
    ReadAloudSessionStore.stateValue = next;
  }

  /** 上游 `updateTimer(minutes)`。 */
  static updateTimer(minutes: number): void {
    const next: ReadAloudSessionState = copyReadAloudSessionState(ReadAloudSessionStore.stateValue);
    next.timerMinutes = minutes;
    ReadAloudSessionStore.stateValue = next;
  }

  /** 上游 `updateTimerChapters(chapters)`。 */
  static updateTimerChapters(chapters: number): void {
    const next: ReadAloudSessionState = copyReadAloudSessionState(ReadAloudSessionStore.stateValue);
    next.timerChapters = chapters;
    ReadAloudSessionStore.stateValue = next;
  }

  /** 上游 `detachReadAloudFollow()`：用户手动翻页/跳章，页面脱离朗读位置。 */
  static detachReadAloudFollow(): void {
    const next: ReadAloudSessionState = copyReadAloudSessionState(ReadAloudSessionStore.stateValue);
    next.followReadAloudPosition = false;
    ReadAloudSessionStore.stateValue = next;
  }

  /** 上游 `restoreReadAloudFollow()`：回到朗读位置或新会话开始时恢复跟随。 */
  static restoreReadAloudFollow(): void {
    const next: ReadAloudSessionState = copyReadAloudSessionState(ReadAloudSessionStore.stateValue);
    next.followReadAloudPosition = true;
    ReadAloudSessionStore.stateValue = next;
  }

  /** 上游 `stop()`：整份回到默认值。 */
  static stop(): void {
    ReadAloudSessionStore.stateValue = defaultReadAloudSessionState();
    ReadAloudSessionStore.book = undefined;
  }

  /** 本地补充：当前朗读书上下文（见文件头第 1 条）。 */
  static setBookContext(book: ReadAloudBookContext | undefined): void {
    ReadAloudSessionStore.book = book;
  }

  /** 本地补充：读当前朗读书上下文。 */
  static bookContext(): ReadAloudBookContext | undefined {
    return ReadAloudSessionStore.book;
  }

  /** 本地补充：注册控制回调（见文件头第 2 条）。 */
  static setControls(controls: ReadAloudSessionControls | undefined): void {
    ReadAloudSessionStore.controls = controls;
  }

  /** 本地补充：取控制回调（未注册时返回 undefined）。 */
  static readControls(): ReadAloudSessionControls | undefined {
    return ReadAloudSessionStore.controls;
  }

  /** 会话是否在播（上游 `session.status == Playing`）。 */
  static isPlaying(): boolean {
    return ReadAloudSessionStore.stateValue.status === 'playing';
  }

  /** 会话是否空闲（上游 `status == Idle`；也用作「服务没在跑」的判据）。 */
  static isIdle(): boolean {
    return ReadAloudSessionStore.stateValue.status === READ_ALOUD_SESSION_IDLE;
  }

  /** 播放进度：章内位置 / 章长，夹在 0..1（上游 `progress` 的计算）。 */
  static progressRatio(): number {
    const playback: ReadAloudPlaybackInfo = ReadAloudSessionStore.stateValue.playback;
    const length: number = Math.max(1, playback.chapterLength);
    return Math.max(0, Math.min(1, playback.chapterPosition / length));
  }
}
