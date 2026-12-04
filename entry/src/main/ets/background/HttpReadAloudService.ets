/**
 * 在线朗读（HTTP TTS）的后台承载。
 *
 * ## 上游对应
 * `service/HttpReadAloudService.kt`（约 2700 行）。上游继承 `BaseReadAloudService`，
 * 在 `onStartCommand` 里处理 `play` 与 `downloadReadAloudAudio` /
 * `cancelDownloadReadAloudAudio` 两类动作；播放走 `HttpTtsPlayer`（流式合成），
 * 下载走 `AudioDownloadService`。
 *
 * ## 本地怎么落
 * 播放侧 `readaloud/HttpTtsPlayer.ets`（1100+ 行，`synthesizeToFile`/`speak`/
 * 流式与文件双模）与下载侧 `readaloud/AudioDownloadService.ets`（`start`/`cancel`）
 * 都已存在。本类只做 Service 那一层：
 * - 播放期间用 **AUDIO_PLAYBACK 长时任务**（`readaloud/ReadAloudBackgroundTask.ets`）
 * - 下载期间用 **DATA_TRANSFER 长时任务**（`BackgroundTaskHost`）
 *
 * ## 与 TTSReadAloudService 的分工
 * 上游把「在线 TTS」与「系统 TTS」拆成两个 Service，各自持自己的播放器与通知。
 * 本地同样拆成两个承载类，共用 `ReadAloudBackgroundTask` 的 AVSession 通道。
 */
import { backgroundTaskManager } from '@kit.BackgroundTasksKit';
import { AudioDownloadService } from '../readaloud/AudioDownloadService';
import { ReadAloudBackgroundTask } from '../readaloud/ReadAloudBackgroundTask';
import { BackgroundTaskHost, NOTIFICATION_ID_READ_ALOUD } from './BackgroundTaskHost';
import { Book } from '../model/Book';

export class HttpReadAloudService {
  /** 下载用的长时任务（与播放用的 AVSession 通道分开）。 */
  private static readonly downloadHost: BackgroundTaskHost = new BackgroundTaskHost(
    'HttpReadAloudService', backgroundTaskManager.BackgroundMode.DATA_TRANSFER,
    NOTIFICATION_ID_READ_ALOUD);

  /**
   * 开始在线朗读播放（上游 `IntentAction.play`）。
   *
   * 上游在 `BaseReadAloudService.onStartCommand` 里先 `startForeground` 再起播放；
   * 本地对应 `ReadAloudBackgroundTask.begin(context)`。
   */
  static async startPlayback(context: Context): Promise<void> {
    await ReadAloudBackgroundTask.begin(context);
  }

  /** 停止播放（上游 `IntentAction.stop`）。 */
  static async stopPlayback(): Promise<void> {
    await ReadAloudBackgroundTask.end();
  }

  /** 是否正在播放（上游 `BaseReadAloudService.isRun`）。 */
  static isPlaying(): boolean {
    return ReadAloudBackgroundTask.isRunning();
  }

  /**
   * 下载听书音频（上游 `IntentAction.downloadReadAloudAudio`）。
   *
   * `start == end` 表示只下这一章（上游同一入口的两个用法）。
   */
  static async downloadAudio(context: Context, book: Book, start: number, end: number,
    onNotice: (message: string) => void = (_message: string): void => {}): Promise<void> {
    await HttpReadAloudService.downloadHost.begin(context, '正在下载听书音频',
      `《${book.title}》 ${start + 1}-${end + 1} 章`);
    try {
      await AudioDownloadService.start(context, book, start, end, onNotice);
    } finally {
      await HttpReadAloudService.downloadHost.end();
    }
  }

  /** 取消下载（上游 `IntentAction.cancelDownloadReadAloudAudio`）。 */
  static async cancelDownload(): Promise<void> {
    AudioDownloadService.cancel();
    await HttpReadAloudService.downloadHost.end();
  }

  /** 是否有听书下载在跑（上游 `AudioDownloadService.isRunning`）。 */
  static isDownloading(): boolean {
    return AudioDownloadService.isRunning();
  }
}
