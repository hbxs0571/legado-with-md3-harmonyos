/**
 * 网络状态与 TCP 服务的平台适配层（批10 S-3）。
 *
 * ## 为什么要有这一层
 * 任务书 S-3：业务文件不再直接 import `@ohos.*` 平台专属模块。本文件收口
 * `@kit.NetworkKit` 的 `connection`（网络状态查询/监听）与 `socket`（本地 Web 服务的
 * TCP 服务端），让 `lib/NetworkProbe.ets` 与 `background/WebService.ets` 不再各自
 * import 平台包。
 *
 * 注意本文件**不管 HTTP**：HTTP 统一在 `net/HttpClient.ets`（Q-2）。
 *
 * ## 上游对应
 * - 网络状态：上游 `help/coil/CoverFetcher.kt:136` 的 `appCtx.isWifiConnect`；
 * - TCP 服务端：上游 `service/WebService.kt` 的 `NanoHTTPD`。
 *
 * ## 为什么需要缓存布尔值
 * ArkUI 的 build 是同步的（`BookCover.effectiveCoverUri` 在渲染里同步取封面 URI），
 * 没法在那一行 await 网络查询，所以状态查询一律走同步 API + 事件监听更新缓存。
 */
import { connection, socket } from '@kit.NetworkKit';

/** 网络承载类型。透传 `connection.NetBearType`。 */
export type PlatformNetBearType = connection.NetBearType;

/** TCP 服务端与连接。透传给调用方，避免它们 import 平台包。 */
export type PlatformTcpServer = socket.TCPSocketServer;
export type PlatformTcpConnection = socket.TCPSocketConnection;
export type PlatformSocketMessage = socket.SocketMessageInfo;

/** 一次网络能力快照。 */
export interface PlatformNetSnapshot {
  /** 查询是否成功；失败时调用方沿用上一次的值。 */
  known: boolean;
  /** 是否连在 WiFi 上。 */
  wifi: boolean;
  /** 当前是否有可用网络（netId 非 0）。 */
  available: boolean;
}

export class PlatformNetwork {
  /** WiFi 承载枚举值，等价 `connection.NetBearType.BEARER_WIFI`。 */
  static readonly BEARER_WIFI: PlatformNetBearType = connection.NetBearType.BEARER_WIFI;

  /**
   * 同步查一次当前默认网络。
   *
   * 上游 `isWifiConnect` 只认 WiFi 承载（以太网/蜂窝都不算）。
   * 查询异常（无网络权限等）时返回 `known: false`，调用方沿用旧值——
   * 探测失败就把所有网络封面吞掉，等于替用户关掉了封面，比多加载一张图更糟。
   */
  static snapshot(): PlatformNetSnapshot {
    try {
      const handle = connection.getDefaultNetSync();
      if (handle === undefined || handle.netId === 0) {
        return { known: true, wifi: false, available: false } as PlatformNetSnapshot;
      }
      const caps = connection.getNetCapabilitiesSync(handle);
      return { known: true, wifi: PlatformNetwork.isWifiBearer(caps), available: true } as PlatformNetSnapshot;
    } catch (error) {
      return { known: false, wifi: false, available: false } as PlatformNetSnapshot;
    }
  }

  /**
   * 注册网络能力变化监听。回调里调用方自己重新 `snapshot()`。
   * @returns 注销函数；注册失败时返回 null。
   */
  static watchCapabilities(onChange: () => void): (() => void) | null {
    try {
      const conn = connection.createNetConnection();
      conn.on('netCapabilitiesChange', () => {
        onChange();
      });
      // register 是 NetConnection 实例上的方法（@ohos.net.connection.d.ts:1586），
      // 不是 connection 命名空间的静态方法。
      conn.register((error: Error) => {
        if (error !== undefined && error !== null) {
          onChange();
        }
      });
      return (): void => {
        try {
          conn.unregister((error: Error) => {
            if (error !== undefined && error !== null) {
              onChange();
            }
          });
        } catch (_) {
          // 注销失败不影响进程后续，监听随进程结束自然消失。
        }
      };
    } catch (error) {
      return null;
    }
  }

  /** 构造一个 TCP 服务端实例。等价 `socket.constructTCPSocketServerInstance()`。 */
  static createTcpServer(): PlatformTcpServer {
    return socket.constructTCPSocketServerInstance();
  }

  /**
   * 取当前默认网络的链路地址（本机 IP）。
   *
   * 上游 `NetworkUtils.getLocalIPAddress()` 枚举所有非回环网卡；本地没有等价的
   * 「枚举网卡 IP」公开 API，只能用 `getDefaultNet()` + `getConnectionProperties()`
   * 拿默认网络的地址。拿不到时返回空数组，调用方按「网络不可用」处理
   * （上游此时 `hostAddress = network_connection_unavailable`）。
   */
  static async linkAddresses(): Promise<string[]> {
    try {
      const netHandle = await connection.getDefaultNet();
      const properties = await connection.getConnectionProperties(netHandle);
      const list: string[] = [];
      for (const link of properties.linkAddresses) {
        const ip: string = link.address.address;
        if (ip.length > 0 && ip !== '127.0.0.1' && ip !== '::1') {
          list.push(ip);
        }
      }
      return list;
    } catch (error) {
      return [];
    }
  }

  private static isWifiBearer(caps: connection.NetCapabilities): boolean {
    const bearers = caps.bearerTypes;
    if (bearers === undefined || bearers === null) {
      return false;
    }
    return bearers.includes(PlatformNetwork.BEARER_WIFI);
  }
}
