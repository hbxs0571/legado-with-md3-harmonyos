/**
 * 时间/电量变化的系统事件源，以及页眉页脚要用的「当前时间文本 / 当前电量百分比」。
 *
 * ## 上游对应
 * `receiver/TimeBatteryReceiver.kt`：
 * ```kotlin
 * class TimeBatteryReceiver : BroadcastReceiver() {
 *     val filter = IntentFilter().apply {
 *         addAction(Intent.ACTION_TIME_TICK)
 *         addAction(Intent.ACTION_BATTERY_CHANGED)
 *     }
 *     override fun onReceive(context: Context, intent: Intent) {
 *         when (intent.action) {
 *             Intent.ACTION_TIME_TICK -> postEvent(EventBus.TIME_CHANGED, "")
 *             Intent.ACTION_BATTERY_CHANGED -> {
 *                 val level = intent.getIntExtra(BatteryManager.EXTRA_LEVEL, -1)
 *                 postEvent(EventBus.BATTERY_CHANGED, level)
 *             }
 *         }
 *     }
 * }
 * ```
 * 注册点在 `ui/book/read/ReadBookController.kt:3226 registerTimeBatteryReceiver()`
 * （`onResume` 注册、`onPause` 注销，带幂等标志）；接收侧在
 * `ui/book/read/ReadBookViewModel.kt:1796-1807 collectEventBus()`：
 * `TIME_CHANGED` → `pageTime = time` + `ReadBookEffect.UpTime`；
 * `BATTERY_CHANGED` → `pageBatteryPercent = level` + `ReadBookEffect.UpBattery(level)`。
 * 两个 effect 在 `ReadBookController.kt:2432` 都落到「重发阅读窗口」，
 * 因为时间/电量是烘进页眉页脚 decoration 的动态信息。
 *
 * ## 本地为什么这样落地
 * 鸿蒙没有 `BroadcastReceiver`，等价物是公共事件订阅
 * （`@ohos.commonEventManager.d.ts:257 COMMON_EVENT_BATTERY_CHANGED`、
 * `:389 COMMON_EVENT_TIME_TICK`）。订阅需要 `SystemCapability.Notification.CommonEvent`，
 * 这两个系统事件都不要求权限。
 *
 * 上游把「当前时间 / 当前电量」缓存在 ViewModel 的 `@Volatile var pageTime` /
 * `pageBatteryPercent` 上，页眉页脚绘制期直读这两个字段。本地没有 ViewModel 这一层，
 * 缓存放在本类的静态字段里，语义一致：**只在收到事件时刷新，绘制期只读缓存**，
 * 避免每帧都构造 `Date` 或读系统电量。
 *
 * ## 为什么单独成文件
 * 它同时承担「订阅系统事件」「广播 EventBus」「提供绘制期取值」三件事，
 * 塞进 `lib/AppVisibility.ets` 或 `constant/EventBus.ets` 都会让那两个文件职责变混。
 */
import { batteryInfo, commonEventManager, BusinessError } from '@kit.BasicServicesKit';
import { AppLog } from './AppLog';
import { EventBus } from '../help/event/EventBusChannel';
import { BATTERY_CHANGED, TIME_CHANGED } from '../constant/EventBus';

/** 订阅的系统事件：与上游 `IntentFilter` 的两条 action 一一对应。 */
const SUBSCRIBED_EVENTS: string[] = [
  commonEventManager.Support.COMMON_EVENT_TIME_TICK,
  commonEventManager.Support.COMMON_EVENT_BATTERY_CHANGED
];

export class TimeBatteryEvents {
  /** 当前订阅器；undefined 表示未订阅。上游靠 `timeBatteryReceiverRegistered` 标志防重入。 */
  private static subscriber: commonEventManager.CommonEventSubscriber | undefined = undefined;
  /** 上游 `ReadBookViewModel.pageTime`（形如 `HH:mm`）。 */
  private static timeText: string = '';
  /** 上游 `ReadBookViewModel.pageBatteryPercent`（0..100）。 */
  private static batteryPercent: number = 0;
  /** 是否有过一次刷新——没有时绘制期要现算，避免首帧页眉页脚是空串。 */
  private static primed: boolean = false;

  /**
   * 开始订阅。幂等：已在订阅中直接返回。
   * 对应上游 `ReadBookController.registerTimeBatteryReceiver()`（`onResume` 调用）。
   */
  static start(): void {
    if (TimeBatteryEvents.subscriber !== undefined) {
      return;
    }
    // 先取一次当前值：订阅要等下一次系统事件才有回调，首帧页眉页脚不能是空串。
    TimeBatteryEvents.refreshTime();
    TimeBatteryEvents.refreshBattery();
    try {
      const info: commonEventManager.CommonEventSubscribeInfo = { events: SUBSCRIBED_EVENTS };
      const subscriber: commonEventManager.CommonEventSubscriber =
        commonEventManager.createSubscriberSync(info);
      commonEventManager.subscribe(subscriber,
        (error: BusinessError, data: commonEventManager.CommonEventData): void => {
          if (error) {
            AppLog.put('时间/电量事件回调失败', error);
            return;
          }
          TimeBatteryEvents.onCommonEvent(data);
        });
      TimeBatteryEvents.subscriber = subscriber;
    } catch (error) {
      // 订阅失败不影响阅读：绘制期会退化成现算（见 `currentTimeText` / `currentBatteryPercent`）。
      AppLog.put('订阅时间/电量公共事件失败', error);
    }
  }

  /**
   * 停止订阅。对应上游 `ReadBookController.unregisterTimeBatteryReceiver()`（`onPause` 调用）。
   * 缓存值保留：退出阅读页再进来时，首帧用的仍是上一次的值，随后事件会把它刷新。
   */
  static stop(): void {
    const subscriber = TimeBatteryEvents.subscriber;
    if (subscriber === undefined) {
      return;
    }
    TimeBatteryEvents.subscriber = undefined;
    try {
      commonEventManager.unsubscribe(subscriber);
    } catch (error) {
      AppLog.put('退订时间/电量公共事件失败', error);
    }
  }

  /**
   * 绘制期取当前时间文本（`HH:mm`）。
   * 缓存为空时现算一次——对应上游页眉页脚直读 `pageTime`，而 `pageTime` 在
   * `collectEventBus()` 之前由 `ReadBookController.onResume()` 的 `UpTime` 先填过一次。
   */
  static currentTimeText(): string {
    if (!TimeBatteryEvents.primed) {
      TimeBatteryEvents.refreshTime();
    }
    return TimeBatteryEvents.timeText;
  }

  /** 绘制期取当前电量百分比（0..100）。 */
  static currentBatteryPercent(): number {
    if (!TimeBatteryEvents.primed) {
      TimeBatteryEvents.refreshBattery();
    }
    return TimeBatteryEvents.batteryPercent;
  }

  /** 测试与热重载用：退订并清空缓存。 */
  static reset(): void {
    TimeBatteryEvents.stop();
    TimeBatteryEvents.timeText = '';
    TimeBatteryEvents.batteryPercent = 0;
    TimeBatteryEvents.primed = false;
  }

  /** 公共事件分发。事件名与上游两条 action 一一对应。 */
  private static onCommonEvent(data: commonEventManager.CommonEventData): void {
    if (data.event === commonEventManager.Support.COMMON_EVENT_TIME_TICK) {
      TimeBatteryEvents.refreshTime();
      // 上游 `postEvent(EventBus.TIME_CHANGED, "")`。
      EventBus.post(TIME_CHANGED, '');
      return;
    }
    if (data.event === commonEventManager.Support.COMMON_EVENT_BATTERY_CHANGED) {
      TimeBatteryEvents.refreshBattery();
      // 上游 `postEvent(EventBus.BATTERY_CHANGED, level)`，值是电量百分比。
      EventBus.post(BATTERY_CHANGED, TimeBatteryEvents.batteryPercent);
    }
  }

  private static refreshTime(): void {
    const now = new Date();
    const hours = now.getHours().toString().padStart(2, '0');
    const minutes = now.getMinutes().toString().padStart(2, '0');
    TimeBatteryEvents.timeText = `${hours}:${minutes}`;
    TimeBatteryEvents.primed = true;
  }

  private static refreshBattery(): void {
    try {
      // 鸿蒙的 `batterySOC` 就是百分比（0..100），与上游 `BatteryManager.EXTRA_LEVEL` 同量纲。
      TimeBatteryEvents.batteryPercent = Math.max(0, Math.min(100, batteryInfo.batterySOC));
    } catch (error) {
      AppLog.put('读取电池电量失败', error);
    }
    TimeBatteryEvents.primed = true;
  }
}
