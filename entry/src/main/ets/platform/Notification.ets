/**
 * 通知的平台适配层（批10 S-3）。
 *
 * ## 为什么要有这一层
 * 任务书 S-3：业务文件不再直接 import `@ohos.*` 平台专属模块。本文件收口
 * `@kit.NotificationKit` 的 `notificationManager`，让 4 个消费方
 * （`background/BackgroundTaskHost.ets`、`data/ExportBackgroundTask.ets`、
 * `readaloud/ReadAloudBackgroundTask.ets`、`pages/AppPrivacySettingsPage.ets`）
 * 不再各自 import 平台包。
 *
 * ## 上游对应
 * 上游 `service/BaseService.kt:109-115` 的 `checkPermission()` 请求
 * `POST_NOTIFICATIONS`（Android 13 起默认拒绝），以及各 Service 的
 * `startForeground(id, notification)` / `notificationManager.cancel(id)`。
 *
 * ## 本层不是薄壳
 * 它把「发一条纯文本通知」这件事定死成一个入参模型，而不是把 `NotificationRequest`
 * 原样透传：通知内容类型只有 `NOTIFICATION_CONTENT_BASIC_TEXT` 一种用途，
 * 长时任务与朗读常驻通知都是「标题 + 正文」。需要富文本/进度条时再扩这个模型。
 */
import { notificationManager } from '@kit.NotificationKit';
import { common } from '@kit.AbilityKit';

/** 一条纯文本通知。 */
export interface PlatformNotificationText {
  /** 通知 id，同一个 id 会覆盖上一条（上游每个 Service 用固定 id）。 */
  id: number;
  title: string;
  text: string;
  /** 常驻不可划走，对应上游 `setOngoing(true)`。 */
  ongoing: boolean;
  /** 提醒通道。不传用 `SOCIAL_COMMUNICATION`（朗读常驻通知同口径）。 */
  slotType?: notificationManager.SlotType;
}

export class PlatformNotification {
  /** 社交沟通通道：有声音、有横幅。朗读常驻通知用它。 */
  static readonly SLOT_SOCIAL: notificationManager.SlotType = notificationManager.SlotType.SOCIAL_COMMUNICATION;
  /** 服务提醒通道：无声、低打扰。长时任务进度用它。 */
  static readonly SLOT_SERVICE: notificationManager.SlotType = notificationManager.SlotType.SERVICE_INFORMATION;

  /** 发布（或覆盖）一条纯文本通知。失败返回原因字符串，成功返回空串。 */
  static async publish(item: PlatformNotificationText): Promise<string> {
    const request: notificationManager.NotificationRequest = {
      id: item.id,
      notificationSlotType: item.slotType !== undefined ? item.slotType : PlatformNotification.SLOT_SERVICE,
      content: {
        notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
        normal: { title: item.title, text: item.text }
      },
      isOngoing: item.ongoing,
      isUnremovable: false,
      tapDismissed: false
    };
    try {
      await notificationManager.publish(request);
      return '';
    } catch (error) {
      return PlatformNotification.errorText(error);
    }
  }

  /** 撤销指定 id 的通知。通知本来就不存在时也会失败，属正常路径。 */
  static async cancel(id: number): Promise<string> {
    try {
      await notificationManager.cancel(id);
      return '';
    } catch (error) {
      return PlatformNotification.errorText(error);
    }
  }

  /** 是否已获得通知权限。查询失败按「未授权」处理，与上游一致。 */
  static async isEnabled(): Promise<boolean> {
    try {
      return await notificationManager.isNotificationEnabled();
    } catch (error) {
      return false;
    }
  }

  /**
   * 请求通知授权。`requestEnableNotification` 要求 UIAbilityContext（要挂对话框），
   * 传进来的必须是 UIAbilityContext，普通 Context 会被系统拒绝。
   */
  static async requestEnable(context: common.UIAbilityContext): Promise<string> {
    try {
      await notificationManager.requestEnableNotification(context);
      return '';
    } catch (error) {
      return PlatformNotification.errorText(error);
    }
  }

  private static errorText(error: Object): string {
    const typed = error as Error;
    return typed.message !== undefined && typed.message.length > 0 ? typed.message : String(error);
  }

  /**
   * 不带 Context 的授权请求。
   *
   * `requestEnableNotification()` 有两个重载（`@ohos.notificationManager.d.ts:768` 无参 /
   * `:799` 带 UIAbilityContext）。无参那条由系统按调用方所在窗口自己取上下文，
   * `pages/AppPrivacySettingsPage.ets` 手里没有 UIAbilityContext，走的是这条。
   */
  static async requestEnableInPage(): Promise<string> {
    try {
      await notificationManager.requestEnableNotification();
      return '';
    } catch (error) {
      return PlatformNotification.errorText(error);
    }
  }
}
