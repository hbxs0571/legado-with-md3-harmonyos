/**
 * 应用可见性（前台/后台）的进程级标志。
 *
 * ## 上游对应
 * `help/LifecycleHelp.kt`：
 * ```kotlin
 * object LifecycleHelp {
 *     val appVisible = MutableStateFlow(false)
 *     private var startedCount = 0
 *     ...
 * }
 * ```
 * 上游靠 `Application.ActivityLifecycleCallbacks` 数「有几个 Activity 处于 started」，
 * 归零即视为不可见。`ReadAloudOverlayWindow.kt:96` 直接 collect 它来决定悬浮胶囊的显隐。
 *
 * ## 本地为什么需要它
 * 鸿蒙的 UIAbility 生命周期是 `onForeground` / `onBackground`（`entryability/EntryAbility.ets:141`
 * 与 `:132`），没有「多个页面各自 started」的概念——一个 UIAbility 就是一个应用前台态。
 * 所以本地等价物是一个布尔标志，由 `EntryAbility` 的两个回调写入。
 *
 * ## 订阅方式
 * 上游是 `StateFlow`，本地用监听器数组（与 `help/event/EventBusChannel.ets` 的做法一致）：
 * 注册即回调当前值，之后每次变化再回调一次。取消订阅返回的函数。
 *
 * ## 为什么单独成文件而不是塞进 `lib/AppStateKeys.ets`
 * 那个文件是 `AppStorage` 的键表（跨组件共享），本文件是「进程级事实 + 订阅」，
 * 两者职责不同。悬浮窗要的是「变化通知」，不是「读一个键的当前值」。
 */
import { AppLog } from './AppLog';

/** 可见性监听器。 */
export type AppVisibilityListener = (visible: boolean) => void;

export class AppVisibility {
  /** 上游 `LifecycleHelp.appVisible.value` 的本地等价物：默认 false（进程刚起，还没进前台）。 */
  private static visible: boolean = false;
  private static listeners: AppVisibilityListener[] = [];

  /** 当前是否可见（上游 `LifecycleHelp.appVisible.value`）。 */
  static isVisible(): boolean {
    return AppVisibility.visible;
  }

  /**
   * 写入可见性。`EntryAbility.onForeground()` 传 true、`onBackground()` 传 false。
   * 值没变时不重复通知——上游 `StateFlow` 对相同值不发射。
   */
  static setVisible(visible: boolean): void {
    if (AppVisibility.visible === visible) {
      return;
    }
    AppVisibility.visible = visible;
    const snapshot: AppVisibilityListener[] = AppVisibility.listeners.slice();
    for (let index = 0; index < snapshot.length; index++) {
      const listener = snapshot[index];
      if (listener === undefined) {
        continue;
      }
      try {
        listener(visible);
      } catch (error) {
        AppLog.put('应用可见性监听器失败', error);
      }
    }
  }

  /**
   * 订阅可见性变化，返回取消函数。
   * 与上游 `collect` 一致：注册时立即用当前值回调一次，调用方不必自己补一次初值。
   */
  static observe(listener: AppVisibilityListener): () => void {
    AppVisibility.listeners.push(listener);
    try {
      listener(AppVisibility.visible);
    } catch (error) {
      AppLog.put('应用可见性监听器失败', error);
    }
    return (): void => {
      const index = AppVisibility.listeners.indexOf(listener);
      if (index >= 0) {
        AppVisibility.listeners.splice(index, 1);
      }
    };
  }

  /** 测试与热重载用：清空订阅者并复位。 */
  static reset(): void {
    AppVisibility.listeners = [];
    AppVisibility.visible = false;
  }
}
