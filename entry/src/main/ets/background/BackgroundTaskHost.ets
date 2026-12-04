/**
 * 后台长时任务的统一承载层。
 *
 * ## 上游对应
 * 上游 `service/` 下 10 个 Android `Service`（`AudioPlayService` / `BaseReadAloudService` /
 * `BookSourceCheckService` / `CacheBookService` / `DownloadService` / `ExportBookService` /
 * `HttpReadAloudService` / `TTSReadAloudService` / `WebService` / `WebTileService`）
 * 共同的三件事：
 * 1. `startForeground(id, notification)` —— 前台通知，保证切后台不被杀；
 * 2. `onStartCommand` 的 `IntentAction.start/stop` 分支 —— 开始/停止；
 * 3. `stopSelf()` + `notificationManager.cancel(id)` —— 收尾。
 *
 * 鸿蒙没有常驻 Service，对应能力是 `backgroundTaskManager.startBackgroundRunning()`：
 * 申请成功期间应用退到后台仍可继续执行，申请失败则退化为前台执行（系统可能挂起）。
 * 本类把「申请/释放 + 通知发布/撤销」抽出来，13 个服务各自只写自己的业务动作。
 *
 * ## 为什么不是「一个类包打天下」
 * 长时任务类型（`BackgroundMode`）决定了系统怎么管：`DATA_TRANSFER` 要求持续更新进度、
 * `AUDIO_PLAYBACK` 要求连 AVSession（`@ohos.resourceschedule.backgroundTaskManager.d.ts:1139`，
 * API 20 起不连会弹不受控通知）。类型选错会被系统取消（`SYSTEM_CANCEL_*` 一组错误码）。
 * 所以每个服务各自声明自己的 `mode`，本类只做共性部分。
 *
 * ## 失败语义
 * 申请失败不抛异常：上游 `ForegroundServiceStartNotAllowedException` 也是捕获后继续
 * （`WebTileService.kt:69`）。调用方按「前台执行」继续，行为与改造前一致。
 */
import { backgroundTaskManager } from '@kit.BackgroundTasksKit';
import { wantAgent, Want } from '@kit.AbilityKit';
import { notificationManager } from '@kit.NotificationKit';
import { BusinessError } from '@kit.BasicServicesKit';

/** 一个长时任务承载实例。每个服务持有一个，key 是服务名。 */
export class BackgroundTaskHost {
  private readonly name: string;
  private readonly mode: backgroundTaskManager.BackgroundMode;
  private readonly notificationId: number;
  private runningContext: Context | null = null;
  private running: boolean = false;
  /** 申请失败后本次会话不再重试，避免每次操作都打一条失败日志（与 `ExportBackgroundTask` 同口径）。 */
  private unavailable: boolean = false;

  constructor(name: string, mode: backgroundTaskManager.BackgroundMode, notificationId: number) {
    this.name = name;
    this.mode = mode;
    this.notificationId = notificationId;
  }

  /** 是否已持有长时任务。 */
  isRunning(): boolean {
    return this.running;
  }

  /** 该服务是否已被系统拒绝过一次（供测试与调试面板查询）。 */
  isUnavailable(): boolean {
    return this.unavailable;
  }

  /**
   * 申请长时任务并发布前台通知。
   *
   * 顺序与上游一致：先 `startForeground`（发通知）再开始干活，用户能立刻看到「正在做什么」。
   * 通知发不出去（用户关了通知权限）不影响任务本身。
   */
  async begin(context: Context, title: string, text: string): Promise<void> {
    if (this.running || this.unavailable) {
      return;
    }
    this.runningContext = context;
    await this.publish(title, text);
    try {
      const want: Want = { bundleName: 'io.legado.harmony', abilityName: 'EntryAbility' };
      const info: wantAgent.WantAgentInfo = {
        wants: [want],
        actionType: wantAgent.OperationType.START_ABILITY,
        requestCode: 0
      };
      const agent = await wantAgent.getWantAgent(info);
      await backgroundTaskManager.startBackgroundRunning(context, this.mode, agent);
      this.running = true;
      console.info(`[${this.name}] 长时任务已开启 mode=${this.mode}`);
    } catch (error) {
      // 退化为前台执行：行为与改造前一致，只是切后台可能被挂起。
      this.unavailable = true;
      console.warn(`[${this.name}] 长时任务申请失败，退回前台执行: ${BackgroundTaskHost.errorText(error as BusinessError)}`);
    }
  }

  /** 刷新通知文案（进度类服务每完成一项调一次，兼作 `DATA_TRANSFER` 的存活心跳）。 */
  async update(title: string, text: string): Promise<void> {
    await this.publish(title, text);
  }

  /** 收尾：撤通知 + 释放长时任务。可重复调用。 */
  async end(): Promise<void> {
    await this.cancelNotification();
    const context = this.runningContext;
    if (this.running && context !== null) {
      try {
        await backgroundTaskManager.stopBackgroundRunning(context);
      } catch (error) {
        console.warn(`[${this.name}] 长时任务结束失败: ${BackgroundTaskHost.errorText(error as BusinessError)}`);
      }
    }
    this.running = false;
    this.runningContext = null;
  }

  private async publish(title: string, text: string): Promise<void> {
    const request: notificationManager.NotificationRequest = {
      id: this.notificationId,
      content: {
        notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
        normal: { title: title, text: text }
      }
    };
    try {
      await notificationManager.publish(request);
    } catch (error) {
      console.warn(`[${this.name}] 通知发布失败: ${BackgroundTaskHost.errorText(error as BusinessError)}`);
    }
  }

  private async cancelNotification(): Promise<void> {
    try {
      await notificationManager.cancel(this.notificationId);
    } catch (error) {
      // 通知本来就不存在时也会抛，属于正常路径，只记 info。
      console.info(`[${this.name}] 撤销通知: ${BackgroundTaskHost.errorText(error as BusinessError)}`);
    }
  }

  private static errorText(error: BusinessError): string {
    return error.message ?? String(error);
  }
}

/**
 * 通知 id 分配表，对齐上游 `constant/NotificationId.kt` 的分段。
 * 上游每个 Service 用一个固定 id，互相不覆盖；本地沿用同样的固定值。
 */
export const NOTIFICATION_ID_AUDIO_PLAY: number = 0x1001;
export const NOTIFICATION_ID_READ_ALOUD: number = 0x1002;
export const NOTIFICATION_ID_EXPORT: number = 0x1003;
export const NOTIFICATION_ID_CACHE_BOOK: number = 0x1004;
export const NOTIFICATION_ID_DOWNLOAD: number = 0x1005;
export const NOTIFICATION_ID_WEB_SERVICE: number = 0x1006;
export const NOTIFICATION_ID_BOOK_SOURCE_CHECK: number = 0x1007;
