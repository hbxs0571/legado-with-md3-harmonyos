/**
 * 系统 TTS 朗读的后台承载。
 *
 * ## 上游对应
 * `service/TTSReadAloudService.kt`（约 900 行）。上游继承 `BaseReadAloudService`，
 * `onStartCommand` 只处理 `play`；播放器是系统 `TextToSpeech`，
 * 音频由 `SynthesizeCallback` 回来后再喂给 ExoPlayer。
 *
 * ## 本地怎么落
 * 播放器是 `readaloud/SystemTtsPlayer.ets`（`getInstance()` + `onStateChange` 回调 +
 * `ReadAloudState` 枚举）。后台承载同样走 `readaloud/ReadAloudBackgroundTask.ets`
 * 的 AUDIO_PLAYBACK 长时任务 + AVSession。
 *
 * ## 与 HttpReadAloudService 的差别
 * 上游两个 Service 各持一个播放器实例与通知 id；本地两者共用同一份
 * `ReadAloudBackgroundTask`（同一时刻只可能有一个在播），所以这里只是入口别名，
 * 不另开长时任务——**再开一个 AUDIO_PLAYBACK 任务会被系统判重复而失败**。
 */
import { ReadAloudBackgroundTask } from '../readaloud/ReadAloudBackgroundTask';

export class TtsReadAloudService {
  /**
   * 开始系统 TTS 朗读（上游 `IntentAction.play`）。
   *
   * 与 `HttpReadAloudService.startPlayback` 共用同一个长时任务，
   * 重复调用时 `ReadAloudBackgroundTask.begin` 内部已做幂等判断。
   */
  static async start(context: Context): Promise<void> {
    await ReadAloudBackgroundTask.begin(context);
  }

  /** 停止（上游 `IntentAction.stop`）。 */
  static async stop(): Promise<void> {
    await ReadAloudBackgroundTask.end();
  }

  /** 是否正在朗读（上游 `BaseReadAloudService.isRun`）。 */
  static isRunning(): boolean {
    return ReadAloudBackgroundTask.isRunning();
  }
}
