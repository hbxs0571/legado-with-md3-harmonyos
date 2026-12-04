/**
 * Web 服务快捷开关的后台承载。
 *
 * ## 上游对应
 * `service/WebTileService.kt`（约 90 行）。上游是 Android 7.0+ 的
 * `TileService`（下拉快捷设置面板里的磁贴）：`onStartListening` 时按
 * `WebService.isRun` 更新磁贴状态，`onClick` 里 `WebService.start(context)` /
 * `WebService.stop(context)` 切换。`WebService.kt:222-235 upTile(active)` 在服务
 * 启停时反向调它，让磁贴跟着变。
 *
 * ## 鸿蒙上怎么落
 * **鸿蒙没有「快捷设置面板磁贴」这个能力**——`@ohos.app.form.*` 是桌面卡片
 * （FormExtensionAbility），不是下拉面板磁贴；两者入口、生命周期、系统权限都不同。
 * 所以这里**如实标注不可用**，不伪造一个「磁贴」出来。
 *
 * 保留同名同签名的入口，等鸿蒙提供对应能力（或决定改用桌面卡片）时只改本类。
 * 上游那套「磁贴 ↔ 服务」双向同步的语义写在这里，作为将来实现的依据。
 */
import { WebService } from './WebService';

export class WebTileService {
  /**
   * 磁贴当前是否激活（上游 `onStartListening` 里读 `WebService.isRun` 决定磁贴状态）。
   *
   * 本地无磁贴，本方法只是把 `WebService.isRun()` 透出去，供将来桌面卡片复用。
   */
  static isActive(): boolean {
    return WebService.isRun();
  }

  /**
   * 磁贴被点击（上游 `onClick`）。
   *
   * 返回 `true` 表示「已开启」，`false` 表示「已关闭」。
   * 本地无磁贴，此方法**不会被系统调用**，只作为将来实现的入口占位。
   */
  static async toggle(port: number): Promise<boolean> {
    if (WebService.isRun()) {
      await WebService.stop();
      return false;
    }
    return await WebService.start(port);
  }

  /**
   * 平台能力说明。
   *
   * 上游磁贴依赖 Android `TileService`（API 24+）。鸿蒙侧可用的近似能力是
   * 桌面服务卡片（`FormExtensionAbility` + `@ohos.app.form.formProvider`），
   * 但需要单独开发卡片页面与刷新机制，且用户添加卡片与下拉磁贴的使用路径不同。
   * **当前版本不提供磁贴入口**，Web 服务只能从设置页开关。
   */
  static readonly UNAVAILABLE_REASON: string =
    '鸿蒙无快捷设置面板磁贴能力，Web 服务请从设置页开启';
}
