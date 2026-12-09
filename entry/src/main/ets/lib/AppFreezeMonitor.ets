/**
 * 主线程卡顿与冻结监控，对应上游 `help/AppFreezeMonitor.kt`。
 *
 * ## 上游怎么做的
 * 上游在独立线程（`HandlerThread("AppFreezeMonitor")`）上每 3000 ms 跑一次 runnable，
 * 每次算 `elapsed = current - previous`，`extra = elapsed - 3000`，`extra > 300` 就
 * 记一条「检测到应用被系统冻结，时长：$extra 毫秒」（`AppFreezeMonitor.kt:52-62`）。
 * 开关 `recordLog` 关掉时移除 runnable 并注销屏幕广播接收器。
 *
 * ## 本地为什么把采样器放在主线程上
 * 上游放在独立线程是为了「进程整体被冻结」时监控线程还能醒过来记账。HarmonyOS 侧
 * 没有 `HandlerThread`，但**主线程上的定时器同样能测出主线程被占住多久**：定时器
 * 回调跑在主线程的事件循环里，主线程一旦被长任务占住或进程被系统冻结，回调就发不出去，
 * 恢复后立即补跑，`elapsed` 自然远大于 3000 ms。这与上游测的是同一件事（这段墙钟时间里
 * 事件循环没能按时转），只是观测点从「旁路线程」变成「事件循环自身」。
 *
 * ## 慢、冻结、卡死三档（任务书 B10.5 要求能区分「慢」与「卡死」）
 * - `SLOW_EXTRA_MS = 300`：比采样周期多出 300 ms 以上 —— 一次长任务或一次 GC 停顿。
 *   只记 AppLog，不写崩溃日志。这是上游唯一的判定阈值（`AppFreezeMonitor.kt:57`）。
 * - `FREEZE_EXTRA_MS = 3000`：整整错过一个采样周期 —— 系统冻结或主线程被长任务占满。
 *   写崩溃日志（走 `CrashHandler` 的落盘通道）+ AppLog，但**不退出**：此时应用还能继续用，
 *   替用户杀进程等于替他丢编辑中的内容。
 * - `STUCK_EXTRA_MS = 15000`：连续五个采样周期都没转 —— 界面已经彻底无响应，
 *   走 `CrashHandler` 的同一退出通道退出（任务书 R-2 的「冻结/卡顿也走同一退出通道」）。
 *   阈值取 15 s 而不是 3 s：主线程卡 3 秒内恢复属常见（大文件解析、书源 JS 执行），
 *   杀了它用户会认为应用崩了；15 s 已经是任何用户都会认定「卡死」的量级。
 */
import { systemDateTime } from '@kit.BasicServicesKit';
import { AppLog } from './AppLog';
import { CrashHandler } from './CrashHandler';
import { DispatchersMonitor } from './DispatchersMonitor';
import { appContainer } from '../di/AppContainer';
import { appContext } from '../di/AppContext';

/** 采样周期，对齐上游 `handler.postDelayed(this, 3000)`。 */
const SAMPLE_INTERVAL_MS: number = 3000;
/** 「慢」的判定：超出采样周期 300 ms，对齐上游 `extra > 300`。 */
const SLOW_EXTRA_MS: number = 300;
/** 「冻结」的判定：整整错过一个采样周期。 */
const FREEZE_EXTRA_MS: number = 3000;
/** 「卡死」的判定：连续五个采样周期都没转，走退出通道。 */
const STUCK_EXTRA_MS: number = 15000;

export class AppFreezeMonitor {
  /** 定时器 id；非 undefined 表示已在监控。 */
  private static timer: number | undefined = undefined;
  /** 上一次采样时刻（`getUptime(STARTUP)` 毫秒）。 */
  private static previous: number = 0;
  /** 已上报过的连续冻结次数，用于避免同一段卡顿每个周期都写一份崩溃日志。 */
  private static consecutiveFreezes: number = 0;

  /**
   * 装监控。在 `EntryAbility.onCreate` 里 `CrashHandler.install` 之后调一次。
   *
   * 开关语义照上游 `AppFreezeMonitor.kt:37-47`：`recordLog` 关闭时停掉采样；
   * 已经装过且开关仍开着就直接返回，不重复挂定时器。
   *
   * 这里必须自己先 `load` 一次其它设置：上游读的是同步 SharedPreferences，
   * `App.onCreate` 里就能拿到真值；本地 `OtherSettingsRepository.get()` 只返回
   * 已加载的缓存，启动这一刻还没人 load 过，拿到的是默认值（`recordLog: false`），
   * 监控会因此永远起不来。
   */
  static install(): void {
    AppFreezeMonitor.loadSwitchThenApply();
  }

  /**
   * 开关切换后立即生效（设置页拨「记录日志」时调）。
   *
   * 上游靠 `recordLog` 的 Flow 订阅自动启停；本地没有 Flow，由写入方显式通知，
   * 避免「用户打开了开关却要重启应用才生效」。
   */
  static applySwitch(enabled: boolean): void {
    if (!enabled) {
      AppFreezeMonitor.stop();
      return;
    }
    if (AppFreezeMonitor.timer !== undefined) {
      return;
    }
    AppFreezeMonitor.previous = AppFreezeMonitor.now();
    AppFreezeMonitor.consecutiveFreezes = 0;
    AppFreezeMonitor.schedule();
  }

  /**
   * 先读一次其它设置再决定装不装。
   *
   * 启动这一刻还没人 `load` 过其它设置，`OtherSettingsRepository.get()` 只返回
   * 已加载的缓存（默认值 `recordLog: false`），直接读会让监控永远起不来。
   * 上游读的是同步 SharedPreferences，`App.onCreate` 里就有真值，本地必须自己 load。
   */
  private static async loadSwitchThenApply(): Promise<void> {
    let recordLog = false;
    try {
      const settings = await appContainer().otherSettings.load(appContext());
      recordLog = settings.recordLog;
    } catch (error) {
      AppLog.put('卡顿监控读取日志开关失败，本次不启动', error as Error);
      return;
    }
    AppFreezeMonitor.applySwitch(recordLog);
  }

  /** 停监控（开关关闭、或测试用）。 */
  static stop(): void {
    if (AppFreezeMonitor.timer === undefined) {
      return;
    }
    clearTimeout(AppFreezeMonitor.timer);
    AppFreezeMonitor.timer = undefined;
    AppFreezeMonitor.consecutiveFreezes = 0;
  }

  /** 是否正在监控。 */
  static isRunning(): boolean {
    return AppFreezeMonitor.timer !== undefined;
  }

  /**
   * 排下一次采样。每次都用 `setTimeout` 而不是 `setInterval`：`setInterval` 在主线程
   * 被长时间占用后会把积压的多次回调一次性补齐，`elapsed` 变成 0 附近的一串值，
   * 反而掩盖了那次停顿。`setTimeout` 链式排程只在本次回调跑完后才排下一次，
   * 所以「上一轮到这一轮之间隔了多久」就是真实的墙钟时间。
   */
  private static schedule(): void {
    AppFreezeMonitor.timer = setTimeout(() => {
      AppFreezeMonitor.tick();
      if (AppFreezeMonitor.timer !== undefined) {
        AppFreezeMonitor.schedule();
      }
    }, SAMPLE_INTERVAL_MS);
  }

  /** 一次采样：算超时量并分档上报。 */
  private static tick(): void {
    // 开关在运行中被关掉时，本轮之后不再排下一次（对齐上游 `:60-64`）。
    if (!appContainer().otherSettings.get().recordLog) {
      AppFreezeMonitor.timer = undefined;
      DispatchersMonitor.reset();
      return;
    }
    // 调度器积压与主线程卡顿同一周期采样：两个监控各起一个定时器会互相挤，
    // 主线程被占住时误差反而放大（见 DispatchersMonitor 文件头）。
    DispatchersMonitor.sample();
    const current = AppFreezeMonitor.now();
    const elapsed = current - AppFreezeMonitor.previous;
    const extra = elapsed - SAMPLE_INTERVAL_MS;
    AppFreezeMonitor.previous = current;
    if (extra <= SLOW_EXTRA_MS) {
      AppFreezeMonitor.consecutiveFreezes = 0;
      return;
    }
    if (extra >= STUCK_EXTRA_MS) {
      AppFreezeMonitor.consecutiveFreezes = 0;
      AppLog.put(`主线程卡死 ${extra} 毫秒（连续 ${Math.floor(elapsed / SAMPLE_INTERVAL_MS)} 个采样周期未转），准备退出`);
      // R-2：卡死走与崩溃同一条记录与退出通道。
      CrashHandler.reportFreeze('主线程卡死', extra);
      return;
    }
    if (extra >= FREEZE_EXTRA_MS) {
      AppFreezeMonitor.consecutiveFreezes++;
      // 同一段冻结只写一次崩溃日志：每 3 秒重复写会把崩溃目录刷满，
      // 反而让用户真正要看的那份崩溃记录被挤出列表。
      if (AppFreezeMonitor.consecutiveFreezes === 1) {
        AppLog.put(`检测到主线程冻结，时长：${extra} 毫秒`);
        CrashHandler.recordFreeze('主线程冻结', extra);
      }
      return;
    }
    AppFreezeMonitor.consecutiveFreezes = 0;
    AppLog.put(`主线程卡顿 ${extra} 毫秒`);
  }

  /**
   * 当前单调时间（毫秒）。
   *
   * 用 `getUptime(STARTUP)` 而不是 `Date.now()`：后者受系统时间调整影响，
   * 用户改一次时间就会算出一个负的或巨大的 `elapsed`。`STARTUP` 含深睡，
   * 与上游 `SystemClock.uptimeMillis()` 同口径。
   */
  private static now(): number {
    try {
      return systemDateTime.getUptime(systemDateTime.TimeType.STARTUP);
    } catch (error) {
      // 取不到单调时间时退化成墙钟：只影响数值精度，不影响分档逻辑。
      return Date.now();
    }
  }
}
