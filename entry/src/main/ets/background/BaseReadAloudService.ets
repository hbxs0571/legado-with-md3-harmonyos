/**
 * 朗读播放的后台承载（上游 `service/BaseReadAloudService.kt` 的公共基座）。
 *
 * ## 上游对应
 * `service/BaseReadAloudService.kt`（约 2600 行）是 `HttpReadAloudService` 与
 * `TTSReadAloudService` 的共同基类。它做四件事：
 * 1. **前台服务 + 通知**：`startForegroundNotification()` 发一条常驻通知，
 *    带播放/暂停、上一章/下一章、停止五个动作按钮；
 * 2. **AVSession / MediaSession**：锁屏、蓝牙耳机、车机的媒体控制都走它；
 * 3. **定时关闭**：`IntentAction.addTimer` / `setTimer`；
 * 4. **播放状态机**：`play`/`pause`/`resume`/`prevParagraph`/`nextParagraph`/
 *    `prev`/`next` 七个动作。
 *
 * ## 本地怎么落
 * 第 1、2、4 项本地已在 `readaloud/ReadAloudBackgroundTask.ets`（315 行，
 * `AUDIO_PLAYBACK` 长时任务 + AVSession + 通知 id 9001 + `setControlHandlers`
 * 五动作 + `onAudioBecomingNoisy`）落地，`readaloud/SystemTtsPlayer.ets` 与
 * `readaloud/HttpTtsPlayer.ets` 提供播放器。
 *
 * 本类把这些收口成与上游同名的「基座」，让 `HttpReadAloudService` /
 * `TtsReadAloudService` 两个承载共用同一份生命周期，**不重复开长时任务**
 * （系统对同一应用重复申请 `AUDIO_PLAYBACK` 会拒绝）。
 *
 * ## 定时关闭
 * 上游定时器在 Service 里用 `Handler.postDelayed`；本地对应
 * `readaloud/ReadAloudSessionStore.ets` 的 `updateTimer(minutes)` +
 * `updateTimerChapters(chapters)`（按分钟或按章两种模式，与
 * `domain/model/settings/ReadAloudSettings.ets:46 ReadAloudTimerMode` 一致）。
 * 本类只做转发，不自己计时——计时归会话存储，避免两处各算一份。
 */
import { ReadAloudBackgroundTask, ReadAloudControlHandlers } from '../readaloud/ReadAloudBackgroundTask';
import { ReadAloudSessionStore } from '../readaloud/ReadAloudSessionStore';
import { ReadAloudState } from '../readaloud/SystemTtsPlayer';
import { ReadAloudTimerMode } from '../domain/model/settings/ReadAloudSettings';

export class BaseReadAloudService {
  /** 上游 `BaseReadAloudService.isRun`。 */
  static isRun(): boolean {
    return ReadAloudBackgroundTask.isRunning();
  }

  /**
   * 注册媒体控制回调（上游 `setSessionCallback` / `onPlay`/`onPause`/...）。
   *
   * 上游五个动作分别走 `IntentAction.play`/`pause`/`prev`/`next`/`stop`；
   * 本地由调用方把五个回调传进来，`ReadAloudBackgroundTask` 负责把它们接到
   * AVSession 与通知按钮上。
   */
  static setControlHandlers(handlers: ReadAloudControlHandlers): void {
    ReadAloudBackgroundTask.setControlHandlers(handlers);
  }

  /** 开始朗读（上游 `startForegroundNotification()` + `play`）。 */
  static async begin(context: Context): Promise<void> {
    await ReadAloudBackgroundTask.begin(context);
  }

  /** 结束朗读（上游 `onDestroy`：撤通知 + 释放 AVSession）。 */
  static async end(): Promise<void> {
    await ReadAloudBackgroundTask.end();
  }

  /** 刷新播放状态到通知（上游 `upMediaSessionPlaybackState` + `updateNotification`）。 */
  static async updateState(state: ReadAloudState): Promise<void> {
    await ReadAloudBackgroundTask.updateState(state);
  }

  /** 刷新书名/章节标题（上游 `upNotification` 里的 title/content）。 */
  static async updateMeta(title: string, chapter: string): Promise<void> {
    await ReadAloudBackgroundTask.updateMeta(title, chapter);
  }

  /**
   * 设置定时关闭（上游 `IntentAction.setTimer`）。
   *
   * `minutes <= 0` 表示关闭定时（上游 `PlaybackTimer.normalize` 把负数归零）。
   */
  static setTimer(minutes: number, mode: ReadAloudTimerMode = ReadAloudTimerMode.Minute): void {
    if (mode === ReadAloudTimerMode.Chapter) {
      ReadAloudSessionStore.updateTimerChapters(Math.max(0, minutes));
    } else {
      ReadAloudSessionStore.updateTimer(Math.max(0, minutes));
    }
  }

  /** 在现有定时上加分钟（上游 `IntentAction.addTimer`）。 */
  static addTimer(minutes: number): void {
    const current: number = ReadAloudSessionStore.state().timerMinutes;
    ReadAloudSessionStore.updateTimer(Math.max(0, current + minutes));
  }

  /** 当前剩余分钟（上游 `PlaybackTimer.minutes`）。 */
  static timerMinutes(): number {
    return ReadAloudSessionStore.state().timerMinutes;
  }

  /**
   * 当前按章定时的剩余章数（上游 `PlaybackTimer.chapters`）。
   *
   * 本地 `ReadAloudSessionState` 只存 `timerMinutes` 与 `timerChapters` 两个数，
   * **没有 `timerMode` 字段**——模式由调用方自己记（朗读页的 `timerMode` @State），
   * 因为同一时刻只有一个定时在生效，存两份会不一致。
   */
  static timerChapters(): number {
    return ReadAloudSessionStore.state().timerChapters;
  }
}
