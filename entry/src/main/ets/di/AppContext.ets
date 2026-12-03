/**
 * 应用级 Context 持有者。
 *
 * 上游 Kotlin 侧所有 Repository 都靠 Koin 注入的 `appContext` 或 `application` 拿环境，
 * 接口签名里因此不带 Context；本地仓储方法一律把 `context: Context` 作为第一个参数，
 * 而 `domain/gateway` 的接口签名照上游写、也不带 Context。
 *
 * 这一层就是两者的桥：`EntryAbility.onCreate` 把 UIAbilityContext 记下来，
 * gateway 的实现类通过 `appContext()` 取用，于是接口签名保持与上游一致。
 *
 * 为什么不放在 `AppContainer` 里：容器要装配 gateway 实现，实现又要用 Context，
 * 放进容器会形成 `AppContainer → impl → AppContainer` 的模块环。放在独立模块里两头都不成环。
 */

import { common } from '@kit.AbilityKit';

let currentContext: common.Context | undefined = undefined;

/** 记录应用上下文，由 `EntryAbility.onCreate` 调用一次。 */
export function setAppContext(context: common.Context): void {
  currentContext = context;
}

/** 取应用上下文；未初始化时抛错，避免把 `undefined` 静默传进仓储。 */
export function appContext(): common.Context {
  if (currentContext === undefined) {
    throw new Error('AppContext 尚未初始化：EntryAbility.onCreate 必须调用 setAppContext');
  }
  return currentContext;
}

/** 上下文是否已就绪，供启动早期可能先于 onCreate 的调用点做保护。 */
export function hasAppContext(): boolean {
  return currentContext !== undefined;
}
