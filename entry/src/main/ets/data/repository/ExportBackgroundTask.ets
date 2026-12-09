/**
 * 导出书籍的后台长时任务。
 *
 * 对齐上游 `service/ExportBookService.kt`（1010 行）：上游是 Android 前台 Service，
 * `startService<ExportBookService> { action = start; putExtra("bookUrl" / "exportType" / "exportPath") }`
 * 之后导出在 Service 里跑，用户切走应用也继续，完成才 `stopSelf()`。
 * 鸿蒙没有「常驻 Service」，对应能力是 `backgroundTaskManager` 的 **DATA_TRANSFER 长时任务**
 * （`@ohos.resourceschedule.backgroundTaskManager.d.ts:1133 DATA_TRANSFER = 1`），
 * 申请期间应用退到后台仍可继续跑 I/O——这正是导出需要的。
 *
 * 系统约束（SDK 注释实测）：
 * - `:1124` DATA_TRANSFER 任务若「长时间不更新进度」会被系统取消
 *   （`SYSTEM_CANCEL_DATA_TRANSFER_NOT_UPDATE = 12`，`:1657`），
 *   所以每导完一本都调 `updateProgress()` 刷新一次通知与进度。
 * - `:1511` 传输速率过低也会被取消（`SYSTEM_CANCEL_DATA_TRANSFER_LOW_SPEED = 4`），
 *   这条由导出的实际耗时决定，代码里无法规避，申请失败时静默降级为前台导出。
 *
 * 与朗读长时任务（`readaloud/ReadAloudBackgroundTask.ets`）的分工：
 * 那个绑 AUDIO_PLAYBACK + AVSession，这个绑 DATA_TRANSFER + 进度通知，互不复用。
 *
 * 批10 S-3：平台调用收进 `platform/BackgroundTask.ets` 与 `platform/Notification.ets`，
 * 本文件不再 import `@kit.BackgroundTasksKit` / `@kit.NotificationKit`。
 */
import { PlatformBackgroundTask } from '../../platform/BackgroundTask';
import { PlatformNotification, PlatformNotificationText } from '../../platform/Notification';

/** 导出通知的固定 id（上游 `NotificationId.ExportBook` / `NotificationId.ExportBookService`）。 */
const EXPORT_NOTIFICATION_ID: number = 0x1003;

export class ExportBackgroundTask {
  private static runningContext: Context | null = null;
  private static running: boolean = false;
  /** 申请失败（无权限 / 系统拒绝）后本次会话不再重试，避免每本书都弹一次失败日志。 */
  private static unavailable: boolean = false;

  /** 是否正在导出（对齐上游 `ExportBookService.isRun`）。 */
  static isRunning(): boolean {
    return ExportBackgroundTask.running;
  }

  /** 开始导出：申请 DATA_TRANSFER 长时任务。失败不抛，调用方按前台导出继续。 */
  static async begin(context: Context): Promise<void> {
    if (ExportBackgroundTask.running || ExportBackgroundTask.unavailable) {
      return;
    }
    ExportBackgroundTask.runningContext = context;
    const grant = await PlatformBackgroundTask.start(context, PlatformBackgroundTask.MODE_DATA_TRANSFER);
    if (grant.granted) {
      ExportBackgroundTask.running = true;
      console.info('[Export] 长时任务 DATA_TRANSFER 已开启');
      return;
    }
    // 长时任务申请不到就退回前台导出：行为与改造前一致，只是切后台可能被挂起。
    ExportBackgroundTask.unavailable = true;
    console.warn(`[Export] 长时任务申请失败，退回前台导出: ${grant.message}`);
  }

  /** 结束导出：撤通知 + 结束长时任务。 */
  static async end(): Promise<void> {
    await ExportBackgroundTask.cancelNotification();
    const context = ExportBackgroundTask.runningContext;
    if (ExportBackgroundTask.running && context !== null) {
      const message = await PlatformBackgroundTask.stop(context);
      if (message.length > 0) {
        console.warn(`[Export] 长时任务结束失败: ${message}`);
      }
    }
    ExportBackgroundTask.running = false;
    ExportBackgroundTask.runningContext = null;
  }

  /**
   * 刷新进度通知。
   *
   * 两个作用：① 用户切后台时能在通知栏看到「正在导出第 N / 共 M 本」；
   * ② 满足系统对 DATA_TRANSFER 任务「必须持续更新」的要求，否则会被判超时取消。
   * 通知发不出去（用户关了通知权限）不影响导出本身，只记 warn。
   */
  static async updateProgress(bookName: string, index: number, total: number): Promise<void> {
    const item: PlatformNotificationText = {
      id: EXPORT_NOTIFICATION_ID,
      title: '正在导出书籍',
      text: `《${bookName}》 第 ${index} / 共 ${total} 本`,
      // 导出进度通知要常驻到导出结束：DATA_TRANSFER 的「持续更新」靠的就是它一直在。
      ongoing: true,
      slotType: PlatformNotification.SLOT_SERVICE
    };
    const message = await PlatformNotification.publish(item);
    if (message.length > 0) {
      console.warn(`[Export] 进度通知发布失败: ${message}`);
    }
  }

  /** 导出全部完成：撤掉进度通知（上游 `onDestroy` 里 `notificationManager.cancel(NotificationId.ExportBook)`）。 */
  static async cancelNotification(): Promise<void> {
    const message = await PlatformNotification.cancel(EXPORT_NOTIFICATION_ID);
    if (message.length > 0) {
      // 通知本来就不存在时也会抛，属于正常路径，只记 debug。
      console.info(`[Export] 撤销进度通知: ${message}`);
    }
  }
}
