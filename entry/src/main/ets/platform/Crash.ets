/**
 * 崩溃与进程退出的平台适配层（批10 S-3）。
 *
 * ## 为什么要有这一层
 * 任务书 S-3：业务文件不再直接 import `@ohos.*` 平台专属模块，平台能力统一收进
 * `platform/`。本文件只做一件事——把「装未捕获异常观察者」和「同步退出进程」
 * 这两个 HarmonyOS 专属 API 包起来，让 `lib/CrashHandler.ets` 只写业务逻辑。
 *
 * ## 上游对应
 * 上游 `help/CrashHandler.kt:36-38` 的 `Thread.setDefaultUncaughtExceptionHandler(this)`
 * 与 `:63` 的 `exitProcess(10)`。HarmonyOS 侧的等价物：
 * - 观察者：`errorManager.on('globalErrorOccurred', cb)`（`@ohos.app.ability.errorManager.d.ts:293`，`@since 18`）；
 * - 退出：`new process.ProcessManager().exit(code)`（`@ohos.process.d.ts:39`/`:113`，实例方法不是静态方法）。
 *
 * ## 一个必须记住的语义差别
 * SDK 文档 `@ohos.app.ability.errorManager.d.ts:279-282` 写明观察者捕获异常后
 * 「the application will not exit automatically」，所以调用方拿到回调后必须自己退出。
 * 本文件只负责「调得动」，不替调用方决定要不要退出。
 */
import { errorManager } from '@kit.AbilityKit';
import { process } from '@kit.ArkTS';

/** 未捕获异常回调。参数是原始 Error，调用方自己决定怎么落盘。 */
export type GlobalErrorObserver = (reason: Error) => void;

export class PlatformCrash {
  /**
   * 装全局未捕获异常观察者。低版本设备没有这个事件时抛 BusinessError，
   * 由调用方捕获并降级（不能因此让启动流程失败）。
   */
  static install(observer: GlobalErrorObserver): void {
    errorManager.on('globalErrorOccurred', observer);
  }

  /** 摘掉观察者。摘不到时抛，由调用方决定是否吞。 */
  static uninstall(observer: GlobalErrorObserver): void {
    errorManager.off('globalErrorOccurred', observer);
  }

  /**
   * 同步退出进程。
   *
   * 用 `ProcessManager` 的实例方法而不是静态方法：`@ohos.process.d.ts:113` 的
   * `exit(code: number): void` 挂在类实例上，静态调用在 ArkTS 里编译不过。
   */
  static exitProcess(code: number): void {
    new process.ProcessManager().exit(code);
  }
}
