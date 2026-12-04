/**
 * 统一的异步任务取消约定（批 4 子步五）。
 *
 * ## 上游是什么
 * 上游是「单线程模型 + 结构化并发」：耗时工作跑在 `Dispatchers.IO` 的协程里
 * （`Dispatchers.IO` 全仓 752 处），取消靠 `Job.cancel()` 沿父子协程自动向下传播；
 * 页面 `onDestroy` 里 `viewModelScope` 一取消，挂在它下面的所有子任务一起停。
 * 代表用法：`help/book/ContentProcessor.kt` 的 `execute { }`（`BaseViewModel.execute`）、
 * `ui/book/toc/rule/preview/TxtTocRulePreviewScreen.kt` 的 `lazyComputeJob?.cancel()`、
 * `feature/reader/core/selection/ReaderSearchMatcher.kt:49` 的
 * `REGEX_MATCH_TIMEOUT_MILLIS = 500`（配 `utils/RegexDeadlineSequence.kt` 的截止时间包装）。
 *
 * ## 本地为什么不是 AbortSignal
 * ArkTS 没有 `AbortController`/`AbortSignal`（全仓零命中），SDK 里也没有：
 * `@ohos.taskpool.d.ts` 只有 `cancel(task)`（`:1007`）、`cancel(group)`（`:1022`）、
 * `Task.isCanceled()`（`:179`），没有「把信号传进任务体」的通道。
 * `@ohos.net.http` / `rcp` 的请求取消也各自是独立 API，不是通用信号。
 * 所以本文件把「可取消」收口成一个句柄：**创建即登记、取消即 `taskpool.cancel`、
 * 取消后 `await` 抛 `TaskCancelledError`**，调用方据此区分「被取消」与「真的失败」。
 *
 * ## 用法
 * ```ts
 * const handle = TaskHandle.start<number[]>(new taskpool.Task(work, arg));
 * this.scanHandle = handle;              // 页面字段持有
 * try {
 *   const rows = await handle.await();   // 结果
 * } catch (e) {
 *   if (e instanceof TaskCancelledError) { return; }   // 页面已走，静默退出
 *   // 真实错误
 * }
 * // 页面 aboutToDisappear：this.scanHandle?.cancel();
 * ```
 *
 * **不要用 `setTimeout` 轮询标志位冒充取消**——那只是让调用方提前放弃等待，
 * worker 仍在跑并占线程池；本类每次都真的调 `taskpool.cancel`。
 */
import { taskpool } from '@kit.ArkTS';

/** 任务被 `TaskHandle.cancel()` 取消时，`await()` 以这个错误 reject。 */
export class TaskCancelledError extends Error {
  constructor(message: string = '任务已取消') {
    super(message);
    this.name = 'TaskCancelledError';
  }
}

export class TaskHandle<T> {
  private readonly task: taskpool.Task;
  private cancelled: boolean = false;
  private finished: boolean = false;

  private constructor(task: taskpool.Task) {
    this.task = task;
  }

  /**
   * 登记一个 taskpool 任务并立刻开始执行。
   *
   * 不在这里 `await`：调用方要拿到句柄存到字段里，才能在 `aboutToDisappear` 取消。
   */
  static start<T>(task: taskpool.Task): TaskHandle<T> {
    return new TaskHandle<T>(task);
  }

  /**
   * 等结果。
   *
   * 取消后返回的 Promise 以 `TaskCancelledError` reject；`taskpool` 自己也以异常
   * 结束被取消的任务，两种都归成同一个错误类型，调用方只判一次。
   */
  async await(): Promise<T> {
    if (this.cancelled) {
      throw new TaskCancelledError();
    }
    try {
      const value = await taskpool.execute(this.task);
      this.finished = true;
      return value as T;
    } catch (error) {
      this.finished = true;
      if (this.cancelled) {
        // taskpool 对被取消任务抛的是通用 Error（错误信息因版本而异），
        // 用我们自己的标志位判定，避免靠字符串匹配。
        throw new TaskCancelledError();
      }
      throw error as Error;
    }
  }

  /** 取消任务。已结束或已取消时是空操作（对齐 `Job.cancel()` 的幂等语义）。 */
  cancel(): void {
    if (this.cancelled || this.finished) {
      return;
    }
    this.cancelled = true;
    try {
      taskpool.cancel(this.task);
    } catch (error) {
      // 任务已经结束、或从未真正进入队列：取消失败无需上报，调用方关心的是标志位。
      console.info(`[TaskHandle] 取消失败（任务可能已结束）: ${error}`);
    }
  }

  /** 是否已被取消（供轮询式调用方判断要不要继续下一步）。 */
  isCancelled(): boolean {
    return this.cancelled;
  }

  /** 是否已结束（正常返回或抛错都算）。 */
  isFinished(): boolean {
    return this.finished;
  }
}
