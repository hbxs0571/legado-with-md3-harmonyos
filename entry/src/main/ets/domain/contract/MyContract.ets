/**
 * 「我的」页容器契约（状态 / Intent / Effect）。
 *
 * 逐项对齐上游 `ui/main/my/MyViewModel.kt`（101 行，全文）。
 *
 * ## 上游是什么
 * - `MyUiState(isWebServiceRun=false, webServiceAddress="")` —— 只有两个字段，
 *   整个页面的其余内容（规则段五项、其它段八项）都是 `MyScreen.kt` 里写死的静态行，
 *   点击只发 `PrefClickEvent`，不经过状态。
 * - `MyIntent` 两支：`ToggleWebService` / `StartWebService`。
 * - `MyEffect` 一支：`RequestLocalNetworkPermission`（Android 17 起 Web 服务需要
 *   本地网络权限才能被其他设备访问，`MyScreen.kt` 收到后 `launch(ACCESS_LOCAL_NETWORK)`）。
 * - `init` 里订阅 `FlowEventBus.with<String>(EventBus.WEB_SERVICE)`，收到事件时
 *   **只刷新、不覆盖**：`val running = WebService.isRun` 现读服务真状态，
 *   `copy(isWebServiceRun = running, webServiceAddress = if (running) WebService.hostAddress else "")`。
 *   注释写明「回放的旧事件只触发刷新，不能覆盖服务的当前状态和地址」。
 *
 * ## 本地两处平台差异（都不伪造）
 * 1. **`MyEffect.RequestLocalNetworkPermission` 保留常量但不发**：鸿蒙权限表里没有
 *    「本地网络」这一类权限（详见 `constant/EventBus.ets` 里 `LOCAL_NETWORK_PERMISSION_REQUIRED`
 *    的成因说明），因此 `LocalNetworkAccess.isGranted` 这条分支在本地恒为「已授权」，
 *    `ToggleWebService` 永远走直接启动。Effect 常量留着是为了与上游逐条对齐。
 * 2. **`WebService.start(context)` 在本地要传端口**：本地 `background/WebService.ets:109`
 *    的签名是 `start(port: number)`，端口取设置里的 `webPort`（上游 `PreferKey.webPort`，
 *    默认 1122，`OtherSettingsRepository.ets:101`）。上游 `WebService.start(context)`
 *    在服务内部读设置，本地把这次读取放到容器里，语义相同。
 */
import { PrefClickEvent } from './MainContract';

/** 上游 `MyViewModel.kt:19-23 MyUiState`。 */
export interface MyUiState {
  isWebServiceRun: boolean;
  webServiceAddress: string;
}

/** 上游 `MyUiState()` 的默认值。 */
export function emptyMyUiState(): MyUiState {
  return { isWebServiceRun: false, webServiceAddress: '' };
}

/** 上游 `MyIntent` 两类的判别值。 */
export type MyIntentKind = 'ToggleWebService' | 'StartWebService';

/** 上游 `MyIntent`（两支都无参数）。 */
export interface MyIntent {
  kind: MyIntentKind;
}

/** 上游 `MyIntent.ToggleWebService`：开关被点，按当前状态决定启动还是停止。 */
export function myIntentToggleWebService(): MyIntent {
  return { kind: 'ToggleWebService' };
}

/**
 * 上游 `MyIntent.StartWebService`：本地网络权限授予后由界面触发，避免再次进入申请分支。
 *
 * 鸿蒙没有这条权限链路（见文件头），但 Intent 与工厂保留，宿主若将来拿到权限结果可直接发。
 */
export function myIntentStartWebService(): MyIntent {
  return { kind: 'StartWebService' };
}

/** 上游 `MyEffect` 一类的判别值。 */
export type MyEffectKind = 'RequestLocalNetworkPermission' | 'ShowMessage';

/**
 * 上游 `MyEffect`。
 *
 * `RequestLocalNetworkPermission` 是上游唯一一支；`ShowMessage` 是本地补的 ——
 * 上游启动/停止失败时没有任何反馈（`WebService.start` 内部 `catch` 只 `stopSelf()`），
 * 本地 `WebService.start` 返回 `false` 表示失败，容器需要把失败告诉用户，
 * 否则开关会静默弹回。这类「错误处理文案」按 `docs/CODE-CONVENTIONS.md` 第十节属合法新增。
 */
export interface MyEffect {
  kind: MyEffectKind;
  /** `ShowMessage` 用。 */
  message: string;
}

/** 上游 `MyEffect.RequestLocalNetworkPermission`。 */
export function myEffectRequestLocalNetworkPermission(): MyEffect {
  return { kind: 'RequestLocalNetworkPermission', message: '' };
}

/** 本地补：Web 服务启动失败。 */
export function myEffectShowMessage(message: string): MyEffect {
  return { kind: 'ShowMessage', message: message };
}

/**
 * 「我的」页点击事件到 Intent 的映射。
 *
 * 上游 `MyScreen.kt` 里 `PrefClickEvent.ToggleWebService` 走的是 `onIntent(MyIntent.ToggleWebService)`，
 * 其余十二支走 `onNavigate(PrefClickEvent)`（由 `MainViewModel` 转成 `MainEffect`）。
 * 本地这条转接原先没有消费者，这里提供唯一的映射入口，宿主不必自己写 `when`。
 */
export function myIntentOfPrefClick(event: PrefClickEvent): MyIntent | undefined {
  if (event.kind === 'ToggleWebService') {
    return myIntentToggleWebService();
  }
  return undefined;
}

/** Web 服务启动失败时的提示（本地补，上游无此文案）。 */
export const WEB_SERVICE_START_FAILED: string = 'Web 服务启动失败';
