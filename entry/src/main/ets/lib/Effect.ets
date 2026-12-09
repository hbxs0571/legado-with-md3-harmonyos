/**
 * 声明式副作用：对齐 Compose 的 `LaunchedEffect` / `DisposableEffect`。
 *
 * ## 上游是什么
 * 上游全仓 `LaunchedEffect` **652 处**，两个核心语义：
 * 1. **key 驱动重跑**——`LaunchedEffect(a, b)` 在 `a` 或 `b` 变化时，先取消上一次的协程，
 *    再以新值重跑一次；key 不变则什么都不做（不会每帧重跑）。
 * 2. **离开组合自动取消**——组件离开组合时协程被取消，挂在它下面的 `Dispatchers.IO`
 *    任务随之停（`Job.cancel()` 沿父子协程向下传播）。
 *
 * `DisposableEffect(key)` 是同族的另一形态：body 不是 suspend 函数，而是**同步返回一个
 * 清理闭包**，key 变化或离开组合时执行该闭包。代表用法：
 * `ui/book/read/sheet/CastSheetCard.kt:124` `LaunchedEffect(Unit) { armed = true }`。
 *
 * ## 本地为什么需要它
 * 本地原来只有 `aboutToAppear` / `aboutToDisappear`：前者**只在组件出现时执行一次**，
 * 既不能声明 key（值变了不会重跑），也没有取消通道（异步任务只能在 `aboutToDisappear`
 * 里手工 `cancel`）；后者只在销毁时跑。于是「某个值变了重新请求」这类逻辑被写成
 * `@Watch` + 手工去重标志位，`@Watch` 全仓 201 处里不少是这个用途。
 *
 * 典型反例（改前 `BookInfoPage.ets` 的入架引导）：`@Watch('onBookPropChanged')` 里
 * `setTimeout` 套 `setTimeout`，两次各 1000ms。上游是
 * `BookInfoScreen.kt:1404-1418 LaunchedEffect(inBookshelf) { ... delay(1000) ... delay(1000) }`——
 * key 一变，**上一段还没跑完的 delay 被取消**；本地两个定时器没人管，book 连续变化时
 * 旧定时器仍会执行，把提示状态搅乱。
 *
 * ## 执行时机（关键）
 * `declare` **只登记，不执行**；`sync` 才比对并执行。这与 Compose 一致：
 * `LaunchedEffect` 的 body 在**组合应用之后**启动，不在组合期间跑。
 *
 * 本地对应 `onDidBuild()`：声明与 `sync()` 都写在它里面——
 * 这样 body 改 `@State` 时已经离开 build 阶段，不会触发「build 期间修改状态」。
 *
 * **不能把 `declare` 写进 `build()`**：ArkUI 的 `@Entry` 组件要求 `build()` 只能有一个根
 * 节点、且不能夹普通语句，写进去直接编译失败（实测报
 * `In an '@Entry' decorated component, the 'build' method can have only one root node`）。
 *
 * ## 用法
 * ```ts
 * // 组件字段
 * private effects: EffectScope = new EffectScope();
 *
 * onDidBuild(): void {
 *   // 声明本帧想跑什么。key 用数组，可多个，语义同 `LaunchedEffect(a, b)`。
 *   this.effects.declare('shelfHint', [this.book.notShelf !== true], () => {
 *     this.runShelfHintSequence();
 *     return () => { this.cancelShelfHintSequence(); };   // 可选：key 变或离开时执行
 *   });
 *   this.effects.sync();          // 比对 key，变了才重跑
 * }
 *
 * aboutToDisappear(): void { this.effects.dispose(); } // 离开时执行全部 cleanup
 * ```
 *
 * **`declare` 必须每帧都跑到**。`onDidBuild` 在每次 build 完成后调用，正好满足；若某个
 * `declare` 被条件包住而这一帧没跑到，`sync` 会把它当成「分支退出」而 cleanup 掉——
 * 这正是 Compose 里 `if (show) { LaunchedEffect(...) }` 的语义，不是缺陷。
 *
 * ## 什么时候不该用它
 * - **纯值观察**（「这个值变了我就重新算一个派生值」）继续用 `@Watch`：它同步、无分配、
 *   不需要帧边界，比本类更合适。本类是为「需要取消的异步工作」和「需要配对的注册/注销」准备的。
 * - **一次性初始化**（读一次配置、建一次模型容器）继续用 `aboutToAppear`：它没有 key，
 *   也没有需要清理的异步任务，套一层只是多一个 Map。
 */
import { AppLog } from './AppLog';

/** 清理函数：key 变化或组件离开时执行（对齐 `DisposableEffect` 的 `onDispose`）。 */
export type EffectCleanup = () => void;

/** 副作用体：同步执行，可选返回清理函数。 */
export type EffectBody = () => EffectCleanup | undefined;

/** 可作 key 的标量。对象/数组请由调用方转成稳定的字符串（如 `bookUrl`、`String(items.length)`）。 */
export type EffectKey = string | number | boolean;

/** 本帧 `declare` 的登记项。 */
class PendingDecl {
  readonly name: string;
  readonly keyText: string;
  readonly body: EffectBody;

  constructor(name: string, keyText: string, body: EffectBody) {
    this.name = name;
    this.keyText = keyText;
    this.body = body;
  }
}

/** 一个已生效的副作用槽。 */
class EffectSlot {
  readonly keyText: string;
  readonly cleanup: EffectCleanup | undefined;

  constructor(keyText: string, cleanup: EffectCleanup | undefined) {
    this.keyText = keyText;
    this.cleanup = cleanup;
  }
}

/** 副作用作用域。一个组件一个实例，作为字段持有。 */
export class EffectScope {
  /** 已生效的槽。 */
  private slots: Map<string, EffectSlot> = new Map<string, EffectSlot>();
  /** 本帧登记的项（`sync` 后清空）。 */
  private pending: Map<string, PendingDecl> = new Map<string, PendingDecl>();
  private disposed: boolean = false;

  /**
   * 声明一个副作用。**只登记，不执行**——执行发生在 `sync()`。
   *
   * @param name 稳定标识，同一组件内唯一（用业务名，不要用行号）。
   * @param keys key 列表，语义同 `LaunchedEffect(a, b)`：任一变化即重跑。
   * @param body 副作用体，返回清理函数（可选）。
   */
  declare(name: string, keys: EffectKey[], body: EffectBody): void {
    if (this.disposed) {
      // 组件已销毁还在声明：说明调用点不在 build 路径上。静默忽略。
      AppLog.put(`[EffectScope] ${name} 在已销毁的作用域上声明，已忽略`);
      return;
    }
    this.pending.set(name, new PendingDecl(name, EffectScope.serialize(keys), body));
  }

  /**
   * 收尾本帧：比对 `pending` 与已生效的槽，做三件事。
   *
   * 1. 本帧新声明、之前没有 → 执行 body（对齐 LaunchedEffect 首次进入组合即执行）；
   * 2. 之前有、本帧也声明、但 key 变了 → 先 cleanup 旧的、再执行 body（取消后重跑）；
   * 3. 之前有、本帧没声明 → cleanup 并移除（对齐 `if (show) { LaunchedEffect(...) }` 分支退出）。
   *
   * key 相同则什么都不做——这是「不会每帧重跑」的保证。
   */
  sync(): void {
    if (this.disposed) {
      return;
    }
    const next: Map<string, EffectSlot> = new Map<string, EffectSlot>();

    // ① / ②：本帧声明的项。
    this.pending.forEach((decl: PendingDecl, name: string) => {
      const existing: EffectSlot | undefined = this.slots.get(name);
      if (existing !== undefined && existing.keyText === decl.keyText) {
        // key 没变：原样保留，不重跑。
        next.set(name, existing);
        return;
      }
      if (existing !== undefined) {
        // key 变了：先清理旧的。
        this.runCleanup(name, existing.cleanup);
      }
      next.set(name, new EffectSlot(decl.keyText, this.runBody(name, decl.body)));
    });

    // ③：之前有、本帧没声明的槽，cleanup 后丢弃。
    this.slots.forEach((slot: EffectSlot, name: string) => {
      if (!this.pending.has(name)) {
        this.runCleanup(name, slot.cleanup);
      }
    });

    this.slots = next;
    this.pending.clear();
  }

  /** 执行全部清理函数并停用（`aboutToDisappear` 里调用）。幂等。 */
  dispose(): void {
    if (this.disposed) {
      return;
    }
    this.disposed = true;
    this.slots.forEach((slot: EffectSlot, name: string) => {
      this.runCleanup(name, slot.cleanup);
    });
    this.slots.clear();
    this.pending.clear();
  }

  /** 当前生效的槽数（供测试与排查）。 */
  size(): number {
    return this.slots.size;
  }

  /** 某个槽是否生效（供测试与排查）。 */
  has(name: string): boolean {
    return this.slots.has(name);
  }

  /** 某个槽当前生效的 key（供测试与排查；不存在返回空串）。 */
  keyOf(name: string): string {
    const slot: EffectSlot | undefined = this.slots.get(name);
    return slot === undefined ? '' : slot.keyText;
  }

  /** 跑 body，捕获异常——一个副作用炸掉不该拖垮整页构建。 */
  private runBody(name: string, body: EffectBody): EffectCleanup | undefined {
    try {
      return body();
    } catch (error) {
      AppLog.put(`[EffectScope] ${name} 执行失败: ${error}`);
      return undefined;
    }
  }

  /** 跑清理函数，同样捕获异常（清理失败不该阻断其余槽的清理）。 */
  private runCleanup(name: string, cleanup: EffectCleanup | undefined): void {
    if (cleanup === undefined) {
      return;
    }
    try {
      cleanup();
    } catch (error) {
      AppLog.put(`[EffectScope] ${name} 清理失败: ${error}`);
    }
  }

  /**
   * key 序列化。
   *
   * 用 `JSON.stringify` 而不是 `String(k)` 拼接：`[1, 23]` 与 `[12, 3]` 拼成 `"123"` 会撞车，
   * JSON 会保留分隔符。key 里不要放对象——对象走 `JSON.stringify` 后属性顺序不同就会误判
   * 「变了」，调用方应先转成稳定标量。
   */
  private static serialize(keys: EffectKey[]): string {
    if (keys.length === 0) {
      // 空 key 对齐 `LaunchedEffect(Unit)`：永不重跑，只在首次进入时执行一次。
      return '';
    }
    return JSON.stringify(keys);
  }
}
