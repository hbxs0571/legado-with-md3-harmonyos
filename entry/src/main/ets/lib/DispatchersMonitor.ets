/**
 * 调度器积压监控，对应上游 `help/DispatchersMonitor.kt`。
 *
 * ## 上游怎么做的
 * 上游对 IO / Default / Main 三个 dispatcher 各起一个循环：往目标 dispatcher 上排一个
 * `delay(3000)` 的空任务，用 `select` 等它 5000 ms，超时就记
 * 「Dispatcher $d is timed out waiting for for 5000ms.」（`DispatchersMonitor.kt:44-58`）。
 * 判据的本质是「往这个调度器排一个 3 秒就能跑完的活，5 秒了还没回来 → 它被前面的活堵住了」。
 *
 * ## 本地对应物
 * ArkTS 侧没有 `CoroutineDispatcher`，唯一的通用调度器是 `taskpool`
 * （`@ohos.taskpool.d.ts`）。本地也没有 worker 基础设施（`entry/src/main/ets/workers`
 * 不存在、`ThreadWorker` 全仓 0 处），所以监控直接读 `taskpool.getTaskPoolInfo()`：
 * `TaskPoolInfo.taskInfos` 每项带 `state`（`WAITING=1` / `RUNNING=2` / `CANCELED=3`）
 * 与 `duration`（`@ohos.taskpool.d.ts:779-800`）。这与上游是同一件事的两种观测方式：
 * 上游量「我排的活多久没回来」，这里量「队列里积压了多少个、跑了多久」。
 *
 * ## 判定（任务书 B10.5 要求有阈值、能区分「慢」与「卡死」）
 * - `BACKLOG_WARN = 8`：WAITING 超过 8 个且最久的一个已等待 5 s 以上 → 记一条「调度器积压」。
 *   8 这个数是 taskpool 默认线程数 4（`@ohos.taskpool.d.ts` 的 `MAX_THREADS` 默认值）的两倍，
 *   再往上说明消费速度已经明显跟不上提交速度。
 * - `STUCK_MS = 30000`：单个任务 RUNNING 超过 30 s → 记一条「任务疑似卡死」并带上任务名。
 *   这与上游「5 秒没回来」是同一判据的放宽版：本地 taskpool 上跑的正是书源 JS、
 *   正则搜索、TXT 分章扫描这类动辄十几秒的活，按 5 秒判会把正常任务全判成卡死。
 *
 * 监控自身由 `AppFreezeMonitor` 的采样周期驱动（同一个定时器），不另起定时器：
 * 两个监控若各起一个 3 秒定时器，主线程被占住时它们会互相挤，反而放大误差。
 */
import { taskpool } from '@kit.ArkTS';
import { AppLog } from './AppLog';

/** 积压告警阈值：等待中的任务数。 */
const BACKLOG_WARN: number = 8;
/** 积压告警阈值：最久那个任务已等待多久（毫秒）。 */
const BACKLOG_WAIT_MS: number = 5000;
/** 卡死判定：单个任务已运行多久（毫秒）。 */
const STUCK_MS: number = 30000;

export class DispatchersMonitor {
  /** 上一次告警时看到的积压任务数，用于避免同一次积压每 3 秒刷一条日志。 */
  private static lastBacklog: number = 0;
  /** 已上报过卡死的任务 id，避免同一个任务反复上报。 */
  private static reportedStuck: number[] = [];

  /**
   * 采样一次。
   *
   * 由 `AppFreezeMonitor.tick()` 在每个采样周期调用。任何异常都吞掉：
   * 监控自身出错绝不能让应用多一条崩溃日志。
   */
  static sample(): void {
    let info: taskpool.TaskPoolInfo;
    try {
      info = taskpool.getTaskPoolInfo();
    } catch (error) {
      // taskpool 尚未初始化或平台不支持时静默退出，不写日志（每次采样都写会把日志刷满）。
      return;
    }
    DispatchersMonitor.checkBacklog(info);
    DispatchersMonitor.checkStuck(info);
  }

  /** 复位（停监控时调用）。 */
  static reset(): void {
    DispatchersMonitor.lastBacklog = 0;
    DispatchersMonitor.reportedStuck = [];
  }

  /** 积压检查：WAITING 数量 + 最久等待时长。 */
  private static checkBacklog(info: taskpool.TaskPoolInfo): void {
    const tasks = info.taskInfos;
    let waiting = 0;
    let longest = 0;
    for (let index = 0; index < tasks.length; index++) {
      const task = tasks[index];
      if (task.state !== taskpool.State.WAITING) {
        continue;
      }
      waiting++;
      const duration = task.duration ?? 0;
      if (duration > longest) {
        longest = duration;
      }
    }
    if (waiting >= BACKLOG_WARN && longest >= BACKLOG_WAIT_MS) {
      // 只在积压进一步加重时才再记一条，否则同一段积压会每 3 秒刷一行。
      if (waiting > DispatchersMonitor.lastBacklog) {
        AppLog.put(`调度器积压：${waiting} 个任务等待中，最久已等 ${longest} 毫秒`);
      }
      DispatchersMonitor.lastBacklog = waiting;
      return;
    }
    DispatchersMonitor.lastBacklog = 0;
  }

  /** 卡死检查：RUNNING 超过阈值的任务，带任务名。 */
  private static checkStuck(info: taskpool.TaskPoolInfo): void {
    const tasks = info.taskInfos;
    const stillStuck: number[] = [];
    for (let index = 0; index < tasks.length; index++) {
      const task = tasks[index];
      if (task.state !== taskpool.State.RUNNING) {
        continue;
      }
      const duration = task.duration ?? 0;
      if (duration < STUCK_MS) {
        continue;
      }
      stillStuck.push(task.taskId);
      if (DispatchersMonitor.reportedStuck.indexOf(task.taskId) >= 0) {
        continue;
      }
      AppLog.put(`任务疑似卡死：${task.name}（id ${task.taskId}）已运行 ${duration} 毫秒`);
    }
    // 已经结束的任务从记录里自然消失，下一轮同名任务可以重新上报。
    DispatchersMonitor.reportedStuck = stillStuck;
  }
}
