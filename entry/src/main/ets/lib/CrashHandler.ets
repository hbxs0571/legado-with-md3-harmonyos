import { AppLog } from './AppLog';
import { PlatformCrash } from '../platform/Crash';
import { appContainer } from '../di/AppContainer';

/**
 * 全局未捕获异常的落盘与退出，对应上游 `help/CrashHandler.kt`。
 *
 * 上游继承 `Thread.UncaughtExceptionHandler` 并 `Thread.setDefaultUncaughtExceptionHandler(this)`
 * （`CrashHandler.kt:36-38`）。ArkTS 侧对应的入口是 `errorManager.on('globalErrorOccurred')`
 * （`@ohos.app.ability.errorManager.d.ts:293`，`@since 18`），它同样能拿到整个进程任意线程的
 * 未捕获异常。**关键差别**：SDK 文档 `:279-282` 写明观察者捕获异常后「the application will
 * not exit automatically. You are advised to add a synchronous exit operation after the callback
 * function completes.」—— 所以回调里必须自己退出，否则进程会停在异常现场。
 *
 * 因此这里全部走同步路径：`CrashLogRepository.saveCrashInfoSync` 写日志、按开关抓堆转储、
 * 最后 `process.ProcessManager.exit(10)`（对齐上游 `Process.killProcess` + `exitProcess(10)`）。
 * 中间任何一步都不 await，否则退出可能赶在写盘之前。
 *
 * 平台调用（`errorManager` / `process`）一律经 `platform/Crash.ets`，本文件不直接 import 平台模块。
 */
export class CrashHandler {
  /** 退出码，对齐上游 `CrashHandler.kt:63 exitProcess(10)`。 */
  private static readonly EXIT_CODE: number = 10;
  /** 防止重入：堆转储或写盘再次抛错时不再递归进回调。 */
  private static handling: boolean = false;
  /** 已注册的观察者，供 `off` 使用。 */
  private static observer: ((reason: Error) => void) | undefined = undefined;
  /** 安装时拿到的 Context，冻结/卡死上报写崩溃日志时要复用。 */
  private static context: Context | undefined = undefined;

  /**
   * 装全局异常观察者。在 `EntryAbility.onCreate` 里调一次即可。
   *
   * 上游的 `shouldAbsorb` 分支（`CrashHandler.kt:41-46`）吸收 `CannotDeliverBroadcastException`
   * 与带 `OBSERVE_GRANT_REVOKE_PERMISSIONS` 的 `SecurityException` —— 那两条都是 Android
   * 框架自身的已知噪声，HarmonyOS 侧没有对应异常类型，所以这里不做吸收。
   */
  static install(context: Context): void {
    CrashHandler.context = context;
    if (CrashHandler.observer !== undefined) {
      return;
    }
    const observer = (reason: Error): void => {
      CrashHandler.handle(context, reason);
    };
    try {
      PlatformCrash.install(observer);
      CrashHandler.observer = observer;
    } catch (error) {
      // 低版本设备没有这个事件：退化成不落盘，但绝不能让启动流程失败。
      AppLog.put('注册全局异常观察者失败', error as Error);
    }
  }

  /** 摘掉观察者（测试与热重载用）。 */
  static uninstall(): void {
    const observer = CrashHandler.observer;
    if (observer === undefined) {
      return;
    }
    try {
      PlatformCrash.uninstall(observer);
    } catch (error) {
      // 摘不到也不影响后续，进程本来就要退出。
    }
    CrashHandler.observer = undefined;
  }

  /**
   * 记一条冻结记录：写崩溃日志，**不退出**。
   *
   * 任务书 R-2 要求「冻结/卡顿也走同一退出通道」——「同一通道」指的是同一套记录通道
   * （`CrashLogRepository` 落盘 + `AppLog`），退出与否要看严重程度：上游 `AppFreezeMonitor.kt`
   * 发现冻结只记一条日志（`:57`），不杀进程；本地同样只落盘不退出，否则用户正在编辑的内容会丢。
   * 真正卡死（主线程连续多个采样周期不转）由 `reportFreeze` 走退出。
   */
  static recordFreeze(what: string, extraMs: number): void {
    const context = CrashHandler.context;
    if (context === undefined) {
      return;
    }
    try {
      appContainer().crashLog.saveCrashInfoSync(context, new Error(`${what}，时长：${extraMs} 毫秒`));
    } catch (error) {
      // 落盘失败时 AppLog 那条记录仍在，不影响用户看到现象。
    }
  }

  /**
   * 记一条卡死记录并退出进程：这是 R-2 里「走同一退出通道」的落点。
   *
   * 与 `handle` 共用 `handling` 防重入与 `EXIT_CODE`，区别只在触发源不是未捕获异常。
   */
  static reportFreeze(what: string, extraMs: number): void {
    if (CrashHandler.handling) {
      return;
    }
    CrashHandler.handling = true;
    try {
      CrashHandler.recordFreeze(what, extraMs);
    } catch (error) {
      // 同上，落盘失败不阻塞退出。
    } finally {
      CrashHandler.exitProcess();
    }
  }

  /**
   * 异常处理主体，对齐上游 `CrashHandler.handleException`。
   *
   * 上游在 `handleException` 里返回 false 时回落到系统默认处理器（`mDefaultHandler`）；
   * HarmonyOS 侧没有「交回默认处理器」的等价做法，写盘失败也要退出，否则进程卡死。
   */
  private static handle(context: Context, reason: Error): void {
    if (CrashHandler.handling) {
      return;
    }
    CrashHandler.handling = true;
    try {
      const crashFileName = CrashHandler.saveCrashInfo(context, reason);
      // 上游 `CrashHandler.kt:105-107`：OOM 且开关打开时额外抓一份堆转储。
      if (CrashHandler.isOutOfMemory(reason) && appContainer().otherSettings.get().recordHeapDump) {
        CrashHandler.dumpHeapSafely(context);
      }
      AppLog.put(`发生未捕获的异常，已写入 ${crashFileName}`, reason);
    } catch (error) {
      // 落盘本身出错也要继续退出，不能停在异常现场。
    } finally {
      CrashHandler.exitProcess();
    }
  }

  /** 写崩溃日志，失败返回空串。上游 `saveCrashInfo2File` 的调用点。 */
  private static saveCrashInfo(context: Context, reason: Error): string {
    try {
      return appContainer().crashLog.saveCrashInfoSync(context, reason);
    } catch (error) {
      return '';
    }
  }

  /**
   * 抓一份堆转储。失败只记日志 —— 上游 `doHeapDump` 同样是同步调用，异常交给外层。
   *
   * 这里用 Promise 的 then 而不是 await：崩溃回调里没有可让位的微任务循环，
   * 抓完就直接退出；`createHeapDump` 内部第一段是同步的清理与快照导出。
   */
  private static dumpHeapSafely(context: Context): void {
    try {
      appContainer().crashLog.createHeapDumpSync(context, false);
    } catch (error) {
      // 堆转储失败不影响崩溃日志已经落盘这个事实。
    }
  }

  /** 判断异常链里是否出现 `OutOfMemoryError`，对齐上游 `ex is OutOfMemoryError || ex.cause is OutOfMemoryError`。 */
  private static isOutOfMemory(reason: Error): boolean {
    const name = reason.name;
    if (name === 'OutOfMemoryError') {
      return true;
    }
    const message = reason.message;
    return message !== undefined && message.indexOf('OutOfMemory') >= 0;
  }

  /** 同步退出进程，对齐上游 `Process.killProcess(Process.myPid())` + `exitProcess(10)`。 */
  private static exitProcess(): void {
    try {
      // `exit` 是 `ProcessManager` 的实例方法（`@ohos.process.d.ts:39`/`:113`），不是静态方法。
      PlatformCrash.exitProcess(CrashHandler.EXIT_CODE);
    } catch (error) {
      // exit 本身不可用时没有别的兜底手段，只能让它继续往下走。
    }
  }
}
