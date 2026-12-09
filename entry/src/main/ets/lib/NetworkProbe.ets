// 批3（r359）：网络状态探针。
// 「仅 WiFi 加载封面」要用它（上游 legado-with-MD3/.../help/coil/CoverFetcher.kt:136
// `if (loadOnlyWifi && !appCtx.isWifiConnect) throw IOException(...)`）；
// 批 2 的章节预下载也要同一份判断，所以单独抽出来，别让两边各写一套。
//
// 注意：ArkUI 的 build 是同步的（BookCover.effectiveCoverUri 在渲染里同步取封面 URI），
// 没法在那一行 await 网络查询，所以这里维持一个缓存的布尔值：
// 启动时查一次 + 注册 netCapabilitiesChange 监听后续变化。
//
// 批10 S-3：平台调用（`connection.*`）收进 `platform/Network.ets`，本文件不再直接 import
// `@kit.NetworkKit`。归一后的差别只有一处：平台层把「查询失败」显式标成 `known: false`，
// 而原先靠 catch 吞异常，两者语义一致（查询失败 → 沿用旧值）。
import { PlatformNetwork, PlatformNetSnapshot } from '../platform/Network';

export class NetworkProbe {
  /**
   * 最近一次判断结果。**未知时按「在 WiFi 上」处理**（true）：
   * 探测失败就把所有网络封面吞掉，等于替用户关掉了封面，比多加载一张图更糟。
   */
  private static onWifi: boolean = true;
  private static started: boolean = false;
  /** 注销能力变化监听的函数，由 `platform/Network.ets` 的 `watchCapabilities` 返回。 */
  private static unwatch: (() => void) | undefined = undefined;
  /**
   * 当前是否有可用网络。**未知时按「有网」处理**，理由同 `onWifi`：
   * 探测失败就说没网，会把该做的同步静默跳过，比多试一次更糟。
   */
  private static available: boolean = true;
  /** 可用性从「无」变「有」时逐个回调（对应上游 `ReadBookViewModel.onNetworkChanged`）。 */
  private static availabilityListeners: Array<() => void> = [];

  static isOnWifi(): boolean {
    return NetworkProbe.onWifi;
  }

  static isAvailable(): boolean {
    return NetworkProbe.available;
  }

  /**
   * 注册「网络恢复可用」回调。只在这一刻触发，不做防抖 ——
   * 调用方自己判断要不要做事（上游 `onNetworkChanged` 里也是靠 `syncBookProgressPlus` 等条件过滤）。
   */
  static onAvailable(listener: () => void): void {
    if (!NetworkProbe.availabilityListeners.includes(listener)) {
      NetworkProbe.availabilityListeners.push(listener);
    }
  }

  /** 同步查询一次当前默认网络，返回判断结果。查询失败保持上一次的值。 */
  static refresh(): boolean {
    const snapshot: PlatformNetSnapshot = PlatformNetwork.snapshot();
    // known=false 表示平台查询失败（无权限 / 异常），沿用旧值，不做任何判断。
    if (!snapshot.known) {
      return NetworkProbe.onWifi;
    }
    if (!snapshot.available) {
      NetworkProbe.onWifi = false;
      NetworkProbe.setAvailable(false);
      return NetworkProbe.onWifi;
    }
    NetworkProbe.onWifi = snapshot.wifi;
    NetworkProbe.setAvailable(true);
    return NetworkProbe.onWifi;
  }

  /** 只有「无 → 有」这一跳才通知，避免网络类型在 WiFi/蜂窝之间切换时重复触发。 */
  private static setAvailable(next: boolean): void {
    if (NetworkProbe.available === next) { return; }
    NetworkProbe.available = next;
    if (!next) { return; }
    for (const listener of NetworkProbe.availabilityListeners) {
      try {
        listener();
      } catch (e) {
        // 单个回调出错不能连累其它订阅者。
      }
    }
  }

  /** 注册一次监听并同步初值。重复调用无副作用。 */
  static async ensureStarted(): Promise<void> {
    if (NetworkProbe.started) { return; }
    NetworkProbe.started = true;
    NetworkProbe.refresh();
    try {
      const unwatch = PlatformNetwork.watchCapabilities(() => {
        NetworkProbe.refresh();
      });
      if (unwatch === null) {
        // 平台不支持监听时退化成「只在启动时判断一次」，不影响封面本身能显示。
        NetworkProbe.started = false;
        return;
      }
      NetworkProbe.unwatch = unwatch;
    } catch (e) {
      NetworkProbe.started = false;
    }
  }

  /** 摘掉监听（测试用）。 */
  static stop(): void {
    const unwatch = NetworkProbe.unwatch;
    NetworkProbe.unwatch = undefined;
    NetworkProbe.started = false;
    if (unwatch === undefined) {
      return;
    }
    try {
      unwatch();
    } catch (e) {
      // 摘不到也不影响后续查询。
    }
  }
}
