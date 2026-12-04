/**
 * 由上游 `app/src/main/java/io/legado/app/utils/eventBus/FlowEventBus.kt`（33 行）与
 * `app/src/main/java/io/legado/app/utils/EventBusExtensions.kt`（98 行）合并转换。
 *
 * ## 上游是什么
 * 上游有**两套并存**的事件通道：
 * 1. `FlowEventBus`（新，5 处发布）：`ConcurrentHashMap<String, MutableSharedFlow<Any>>`，
 *    每个 tag 一条 `MutableSharedFlow(replay = 1, extraBufferCapacity = 64, onBufferOverflow = DROP_OLDEST)`，
 *    `post` 在 `Dispatchers.Main.immediate` 上 `emit`。
 * 2. `LiveEventBus`（老，第三方库，76 处发布 / 约 30 处订阅）：经 `EventBusExtensions.kt` 的
 *    扩展函数暴露成 `postEvent` / `postEventDelay` / `postEventOrderly` 与
 *    `observeEvent` / `observeEventSticky`（Activity / Fragment / LifecycleService 三种宿主各一对）。
 *    它在 `App.kt:212-216` 配置为 `lifecycleObserverAlwaysActive(true).autoClear(false)`。
 *
 * ## 本地为什么合成一个
 * 鸿蒙上没有 Android 的 `Lifecycle`、`Fragment`、`LifecycleService`，那三对 `observeEvent` 的差别
 * 在本地不存在——本地订阅方是 ArkUI 页面的 `aboutToAppear` / `aboutToDisappear` 与纯类里的
 * 手动注册/注销。所以本文件提供一个通道，同时满足两套 API 的**语义**，而不是把两套宿主差异
 * 硬搬过来（那样只会多出三个空壳重载）。
 *
 * 逐项映射：
 * - `MutableSharedFlow(replay=1, extraBufferCapacity=64, DROP_OLDEST)` → 每 tag 一个
 *   `ChannelState { replayValue, hasReplay, listeners }`。`replay=1` 的含义是「新订阅者立即收到
 *   最后一个值」，对应 `observeSticky` 与 `FlowEventBus.with(tag)` 的收集语义；`DROP_OLDEST`
 *   在本地退化为「只保留最新一条 replay 值」，因为本地没有缓冲区——订阅是同步回调，
 *   不存在积压 64 条的窗口。
 * - `post`（非粘性）→ `postNonSticky`：只回调当前已注册的监听器，**不**写入 replay 槽。
 *   上游 `LiveEventBus.post` 正是非粘性；`postEvent` 系列全部走它。
 * - `postDelay` → `postDelay`：`setTimeout` 延迟后按非粘性发布。
 * - `postOrderly` → `postOrderly`：上游按投递顺序串行处理，本地用一条 Promise 链保证同一 tag
 *   的回调严格按调用顺序执行（回调里再 `await` 也不会打乱后续顺序）。
 * - `observeSticky` → `observe(tag, listener, sticky = true)`：注册后立刻用 replay 值回调一次
 *   （如果有），之后每次发布都回调。上游 `FlowEventBus.with(tag).collect` 等价于此。
 * - `observeForever` → 同上但由调用方负责 `unsubscribe()`；本地没有生命周期托管，
 *   `observe` 一律返回取消函数，调用方在 `aboutToDisappear` 里调它。
 * - `autoClear(false)` → 本地默认不清 replay 值；提供 `clear(tag)` / `clearAll()` 供显式清理。
 *
 * ## 上游没有的东西，这里也不加
 * 不提供优先级、不提供跨进程分发、不提供事件去重。上游都没有。
 */

/** 一个 tag 的通道状态。 */
class ChannelState {
  /** `replay = 1` 的那一个值；`hasReplay` 为 false 时无意义。 */
  replayValue: Object | undefined = undefined;
  /** 是否已经有过一次发布（决定 sticky 订阅是否立刻回调）。 */
  hasReplay: boolean = false;
  /** 已注册的监听器，按注册顺序。 */
  listeners: Array<(value: Object) => void> = [];
  /** `postOrderly` 的串行链尾。 */
  orderlyTail: Promise<void> = Promise.resolve();
}

/** 取消订阅函数，调用即注销；重复调用无副作用。 */
export type EventUnsubscribe = () => void;

/**
 * 事件通道。用法：
 * - 发布：`EventBus.post(tag, value)` / `EventBus.postSticky(tag, value)`
 * - 订阅：`const off = EventBus.observe(tag, (v) => { ... }, true)`
 * - 注销：`off()`
 */
export class EventBus {
  /** 每个 tag 一条通道，懒创建。 */
  private static channels: Map<string, ChannelState> = new Map<string, ChannelState>();

  private static stateOf(tag: string): ChannelState {
    let state = EventBus.channels.get(tag);
    if (state === undefined) {
      state = new ChannelState();
      EventBus.channels.set(tag, state);
    }
    return state;
  }

  /**
   * 非粘性发布：只回调当前监听器，不写 replay 槽。
   * 对应上游 `LiveEventBus.post` / `postEvent`。
   */
  static post(tag: string, value: Object): void {
    const state = EventBus.stateOf(tag);
    // 复制一份再遍历：监听器回调里注销自己时不能把后面的监听器漏掉。
    const snapshot = state.listeners.slice();
    for (const listener of snapshot) {
      listener(value);
    }
  }

  /**
   * 粘性发布：写 replay 槽并回调当前监听器。
   * 对应上游 `FlowEventBus.post`（`MutableSharedFlow(replay = 1)` 的 `emit`）。
   */
  static postSticky(tag: string, value: Object): void {
    const state = EventBus.stateOf(tag);
    state.replayValue = value;
    state.hasReplay = true;
    EventBus.post(tag, value);
  }

  /**
   * 延迟发布。对应上游 `LiveEventBus.postDelay(event, delay)` / `postEventDelay`。
   * 延迟期间若调用方已注销全部监听器，到点后仍会发布——上游同样如此（延迟任务不随观察者消失取消）。
   */
  static postDelay(tag: string, value: Object, delayMs: number): void {
    setTimeout(() => {
      EventBus.post(tag, value);
    }, delayMs);
  }

  /**
   * 有序发布：同一 tag 的回调严格按调用顺序串行执行。
   * 对应上游 `LiveEventBus.postOrderly(event)` / `postEventOrderly`。
   *
   * 实现说明：回调是同步函数，串行链保证的是「后一次 post 的回调一定在前一次的回调全部返回之后
   * 才开始」，即使前一次回调里抛了异常也不会卡住后续（链上每个节点都 catch 掉）。
   */
  static postOrderly(tag: string, value: Object): void {
    const state = EventBus.stateOf(tag);
    state.orderlyTail = state.orderlyTail.then(() => {
      try {
        EventBus.post(tag, value);
      } catch (error) {
        // 单个监听器抛错不能阻断后续事件；上游 LiveEventBus 也是逐个通知、各自捕获。
      }
    });
  }

  /**
   * 订阅。
   * @param tag 通道名，取 `EventBusTags.ets` 的常量
   * @param listener 收到事件时调用
   * @param sticky true 时注册后立刻用 replay 值回调一次（若有），对应 `observeSticky`；
   *               false 时只接收之后的发布，对应 `observe` / `observeForever`
   * @returns 取消订阅函数
   */
  static observe(tag: string, listener: (value: Object) => void, sticky: boolean = false): EventUnsubscribe {
    const state = EventBus.stateOf(tag);
    state.listeners.push(listener);
    if (sticky && state.hasReplay) {
      const replay = state.replayValue;
      if (replay !== undefined) {
        listener(replay);
      }
    }
    let active = true;
    return () => {
      if (!active) {
        return;
      }
      active = false;
      const index = state.listeners.indexOf(listener);
      if (index >= 0) {
        state.listeners.splice(index, 1);
      }
    };
  }

  /**
   * 粘性订阅的便捷形式，等价 `observe(tag, listener, true)`。
   * 对应上游 `observeEventSticky`。
   */
  static observeSticky(tag: string, listener: (value: Object) => void): EventUnsubscribe {
    return EventBus.observe(tag, listener, true);
  }

  /** 读取某 tag 当前的 replay 值；没有发布过时返回 undefined。对应 `FlowEventBus.with(tag)` 的当前值。 */
  static replayOf(tag: string): Object | undefined {
    const state = EventBus.channels.get(tag);
    if (state === undefined || !state.hasReplay) {
      return undefined;
    }
    return state.replayValue;
  }

  /** 清掉某 tag 的 replay 值，不影响已注册的监听器。对应上游 `autoClear(false)` 下的显式清理。 */
  static clear(tag: string): void {
    const state = EventBus.channels.get(tag);
    if (state === undefined) {
      return;
    }
    state.replayValue = undefined;
    state.hasReplay = false;
  }

  /** 清掉全部 replay 值与监听器。仅供测试与「退出登录」这类全局重置使用。 */
  static clearAll(): void {
    EventBus.channels.clear();
  }

  /** 某 tag 当前的监听器数量。供测试断言「订阅后确实挂上了、注销后确实摘掉了」。 */
  static listenerCount(tag: string): number {
    const state = EventBus.channels.get(tag);
    return state === undefined ? 0 : state.listeners.length;
  }
}
