/**
 * 页面状态容器基类，对应上游 `base/BaseViewModel.kt`（52 行）。
 *
 * 上游提供的是 `execute` / `executeLazy` / `submit` 三个协程包装：默认在
 * `Dispatchers.IO` 跑，完成后回到 `Dispatchers.Main`，并可挂一个 `Semaphore` 限流。
 * ArkTS 没有协程调度器也没有 Semaphore，等价物是：
 * - `execute(block)`：直接 await，异常交给 `onError`（页面/子类决定怎么提示）
 * - `executeLazy(block)`：返回一个可延后启动的闭包，调用了才跑
 * - `submit(block)`：block 自己返回 Promise，await 它的结果
 *
 * 与上游一致的部分：错误一律不吞——上游 `Coroutine` 默认把异常打进 `AppLog`，
 * 这里同样记 `AppLog.put` 后返回 `undefined`，由调用方判断。
 *
 * 生命周期：上游靠 `viewModelScope` 自动取消；ArkTS 没有作用域，子类在
 * `dispose()` 里把 `disposed` 置真，长任务在关键点检查它自行退出。
 */

import { AppLog } from '../lib/AppLog';

export class BaseViewModel {

  /** 子类 `dispose()` 后置真；长任务用 `isDisposed()` 自检。 */
  private disposed: boolean = false;

  /** 上游 `viewModelScope` 被取消的等价物。 */
  isDisposed(): boolean {
    return this.disposed;
  }

  /**
   * 上游 `execute(...)`：默认 IO 线程跑、完成后回主线程。
   *
   * ArkTS 里 `async` 函数本来就在调用方上下文续跑，不需要显式切线程；
   * 这里保留同名方法是为了让子类的移植代码与上游一一对应，读起来不用换脑。
   */
  async execute<T>(block: () => Promise<T>): Promise<T | undefined> {
    if (this.disposed) {
      return undefined;
    }
    try {
      const result: T = await block();
      return result;
    } catch (error) {
      this.logError('execute', error);
      return undefined;
    }
  }

  /**
   * 上游 `executeLazy(...)`：`CoroutineStart.LAZY`，返回的对象调 `invoke()` 才真正启动。
   *
   * 用法：`const job = vm.executeLazy(() => this.load()); ... ; await job();`
   */
  executeLazy<T>(block: () => Promise<T>): () => Promise<T | undefined> {
    let started: Promise<T | undefined> | undefined = undefined;
    return (): Promise<T | undefined> => {
      if (started === undefined) {
        started = this.execute(block);
      }
      return started;
    };
  }

  /**
   * 上游 `submit(...)`：block 自己返回 `Deferred<R>`，这里 await 它的结果。
   *
   * 本地 block 直接返回 `Promise<R>`，语义等价（上游的 `Deferred` 也是可 await 的）。
   */
  async submit<R>(block: () => Promise<R>): Promise<R | undefined> {
    return this.execute(block);
  }

  /** 上游 `Coroutine` 出错时打 `AppLog`；子类可覆盖以追加提示。 */
  protected logError(tag: string, error: Object): void {
    AppLog.put(`[${tag}] ${error instanceof Error ? error.message : String(error)}`,
      error instanceof Error ? error : undefined);
  }

  /** 子类覆盖：释放订阅、取消长任务。基类只置位。 */
  dispose(): void {
    this.disposed = true;
  }
}
