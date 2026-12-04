/**
 * 由上游 `app/src/main/java/io/legado/app/help/EventMessage.kt`（49 行）逐条转换。
 *
 * ## 上游是什么
 * 一个 what / tag / obj 三元组消息体，带四个 `obtain` 工厂与两个来源判定：
 * `isFrom(tag)`（单 tag 相等）与 `maybeFrom(vararg tags)`（多 tag 命中任一）。
 * 它自己不带发布能力——发布由 `EventBusExtensions.kt` 的 `postEvent` 完成，
 * `EventMessage` 只是被当作 `obj` 载荷传过去的一种约定形态。
 *
 * ## 本地为什么这样落
 * - `Any? obj` → `Object | undefined`。ArkTS 没有 Kotlin 的 `Any?`，`Object` 是它的对应物，
 *   可空用 `| undefined` 表达，**不用空对象冒充 null**（那样 `isFrom` 之外的分支会误判）。
 * - `TextUtils.equals(tag, this.tag)` → 直接 `===`。上游用 `TextUtils.equals` 只是为了避免
 *   NPE，ArkTS 的 `===` 对 `undefined` 本来就安全，不需要额外空判。
 * - `maybeFrom(vararg tags)` → `maybeFrom(tags: string[])`。ArkTS 支持 rest 参数，但用数组
 *   显式传入在调用点更清楚，且避免 `listOf(*tags).contains(tag)` 那种展开写法。
 * - 四个 `obtain` 工厂 → 四个同名静态方法。ArkTS 的类静态方法调用形式与 Kotlin companion 一致。
 *
 * ## 上游没有的东西，这里也不加
 * 上游 `EventMessage` 没有 `copy`、没有序列化、没有 `what` 的枚举约束（`what: Int?` 是裸整数，
 * 具体含义由发布方与订阅方私下约定）。本文件保持同样的松散形态，不擅自定义 what 的取值表。
 */

/** 上游 `class EventMessage`。 */
export class EventMessage {
  /** 整数标识；含义由发布方与订阅方约定，上游没有集中定义。 */
  what: number | undefined = undefined;
  /** 通道名，通常取 `EventBusTags.ets` 的常量。 */
  tag: string | undefined = undefined;
  /** 载荷。 */
  obj: Object | undefined = undefined;

  /** 上游 `isFrom(tag)`：这条消息是否来自指定 tag。 */
  isFrom(tag: string): boolean {
    return this.tag === tag;
  }

  /** 上游 `maybeFrom(vararg tags)`：这条消息是否来自其中任一 tag。 */
  maybeFrom(tags: string[]): boolean {
    return tags.indexOf(this.tag as string) >= 0;
  }

  /** 上游 `obtain(tag)`。 */
  static obtainByTag(tag: string): EventMessage {
    const message = new EventMessage();
    message.tag = tag;
    return message;
  }

  /** 上游 `obtain(what)`。 */
  static obtainByWhat(what: number): EventMessage {
    const message = new EventMessage();
    message.what = what;
    return message;
  }

  /** 上游 `obtain(what, obj)`。 */
  static obtainWithWhat(what: number, obj: Object): EventMessage {
    const message = new EventMessage();
    message.what = what;
    message.obj = obj;
    return message;
  }

  /** 上游 `obtain(tag, obj)`。 */
  static obtainWithTag(tag: string, obj: Object): EventMessage {
    const message = new EventMessage();
    message.tag = tag;
    message.obj = obj;
    return message;
  }
}
