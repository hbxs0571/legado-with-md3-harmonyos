/**
 * 远程书籍「服务器配置」契约（状态 / Intent / Effect）。
 *
 * 上游 `ui/book/import/remote/ServerConfigViewModel.kt`（44 行，全文）同样是 `BaseViewModel`
 * 直接子类，没有独立 Contract。这里按本仓批6 统一形态补一份，字段只取上游真实拥有的东西。
 *
 * 上游三个成员：
 * - `var mServer: Server? = null`
 * - `init(id, onSuccess)`：`if (mServer != null) return`（**旋转屏幕界面重建时不重读**），
 *   否则 `mServer = if (id != null) repository.getServer(id) else Server()`，成功后回调。
 * - `save(server, onSuccess)`：`mServer?.let { deleteServer(it) }` → `mServer = server` →
 *   `saveServer(server)`；失败 `context.toastOnUi("保存出错\n${it.localizedMessage}")`。
 *
 * 同 `ServersContract.ets` 的说明：上游没有任何 Screen 消费这两个容器，它们是按判据补齐的
 * 薄壳，不要为它们拆页面。
 */
import { Server } from '../../model/Server';

/** 上游 `mServer` + 表单的加载态。 */
export interface ServerConfigUiState {
  /** 上游 `mServer`：当前正在编辑的服务器；`undefined` 表示还没 init。 */
  server: Server | undefined;
  /** 已灌过一次数据（上游靠 `mServer != null` 判断，这里显式化，便于区分「新服务器」与「未初始化」）。 */
  initialized: boolean;
  saving: boolean;
}

export function emptyServerConfigUiState(): ServerConfigUiState {
  return { server: undefined, initialized: false, saving: false };
}

/** 上游只有 `init(id, onSuccess)` 与 `save(server, onSuccess)` 两个动作。 */
export type ServerConfigIntentKind = 'Init' | 'Save';

export interface ServerConfigIntent {
  kind: ServerConfigIntentKind;
  /** 仅 `Init` 使用：`undefined` 表示新建（上游 `id == null` → `Server()`）。 */
  serverId: number | undefined;
  /** 仅 `Save` 使用。 */
  server: Server | undefined;
}

/** 上游 `init(id, onSuccess)`。 */
export function serverConfigIntentInit(serverId: number | undefined): ServerConfigIntent {
  return { kind: 'Init', serverId: serverId, server: undefined };
}

/** 上游 `save(server, onSuccess)`。 */
export function serverConfigIntentSave(server: Server): ServerConfigIntent {
  return { kind: 'Save', serverId: undefined, server: server };
}

/** 上游 `onSuccess` 回调 / `onError` toast。 */
export interface ServerConfigEffect {
  kind: string;
  message: string;
}

/** `init` 完成（上游 `onSuccess.invoke()`）。 */
export function serverConfigEffectInitialized(): ServerConfigEffect {
  return { kind: 'Initialized', message: '' };
}

/** `save` 完成（上游 `onSuccess.invoke()`）。 */
export function serverConfigEffectSaved(): ServerConfigEffect {
  return { kind: 'Saved', message: '' };
}

/** 上游 `context.toastOnUi("保存出错\n${it.localizedMessage}")`。 */
export function serverConfigEffectMessage(message: string): ServerConfigEffect {
  return { kind: 'Message', message: message };
}
