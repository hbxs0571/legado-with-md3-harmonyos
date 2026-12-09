/**
 * 书籍导出的后台承载。
 *
 * ## 上游对应
 * `service/ExportBookService.kt`（约 1100 行）。上游是 Android 前台 Service：
 * `startService<ExportBookService> { action = start }`，Service 从 Intent 取
 * `bookUrl` 与 `BookExportRequest`，在 `lifecycleScope` 里跑
 * `ExportBookUseCase`，边写边更新通知「正在导出《书名》 N/M」，
 * `IntentAction.stop` 取消。
 *
 * ## 本地怎么落
 * 导出逻辑早在 `data/ExportBackgroundTask.ets`（113 行，已含 DATA_TRANSFER
 * 长时任务 + `updateProgress(bookName, index, total)`）与 `data/BookExporter.ets`。
 * 本类只做 Service 那一层：把「开始/结束/取消」三个入口收口成与上游同名的类，
 * 避免调用方直接摸 `ExportBackgroundTask` 的静态方法。
 *
 * **不是新增能力，是把已有能力套上上游的类名与入口形态。**
 */
import { ExportBackgroundTask } from '../data/repository/ExportBackgroundTask';
import { EventBus } from '../help/event/EventBusChannel';
import { EXPORT_BOOK } from '../constant/EventBus';

export class ExportBookService {
  /** 上游 `ExportBookService.isRun`。 */
  static isRunning(): boolean {
    return ExportBackgroundTask.isRunning();
  }

  /** 开始导出（上游 `IntentAction.start`）。调用方随后调 `updateProgress`。 */
  static async start(context: Context): Promise<void> {
    await ExportBackgroundTask.begin(context);
  }

  /** 刷新进度（上游通知里的「N/M」）。 */
  static async updateProgress(bookName: string, index: number, total: number): Promise<void> {
    await ExportBackgroundTask.updateProgress(bookName, index, total);
  }

  /**
   * 单本导出完成（上游 `ExportBookService.kt:399/448/455` 三处
   * `postEvent(EventBus.EXPORT_BOOK, book.bookUrl)`）。
   *
   * 界面据此把行内文案从「正在导出…」翻成结果，不必轮询。
   */
  static notifyBookExported(bookUrl: string): void {
    EventBus.post(EXPORT_BOOK, bookUrl);
  }

  /** 结束（上游 `IntentAction.stop` 的正常收尾）。 */
  static async stop(): Promise<void> {
    await ExportBackgroundTask.end();
  }

  /** 取消（上游 `IntentAction.stop` 的取消语义：撤掉通知但保留已写文件）。 */
  static async cancel(): Promise<void> {
    await ExportBackgroundTask.cancelNotification();
  }
}
