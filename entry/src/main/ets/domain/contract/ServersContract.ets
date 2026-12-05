/**
 * 远程书籍「服务器列表」契约（状态 / Intent / Effect）。
 *
 * 上游 `ui/book/import/remote/ServersViewModel.kt`（21 行，全文）没有独立的 Contract 文件 ——
 * 它是 `BaseViewModel` 的直接子类，方法只有 `flowServers()` 与 `delete(server)`，状态由
 * `RemoteBookScreen` 自己持有。这里按本仓批6 的统一形态补一份契约，字段严格按上游那两个
 * 方法能产出的东西定义，不额外发明状态。
 *
 * 上游事实（`RemoteBookRepository.kt:130-144`）：
 * - `flowServers()` = `appDb.serverDao.observeAll()` —— 全表按 `sortNumber` 排序的流。
 * - `delete(server)` = `execute { remoteBookRepository.deleteServer(server) }`。
 *
 * 注意：全仓检索证实这两个容器**没有任何 Screen 消费者**（`grep -rn
 * "koinViewModel<ServersViewModel>"` 零命中）。上游实际走的是 `RemoteBookViewModel`
 * 自己的 `saveServer`/`deleteServer` + `RemoteBookSheet.Servers`。所以本容器是「按判据补齐
 * 的薄壳」，不要为它拆页面。
 */
import { Server } from '../../model/Server';

/** 服务器列表状态：上游由 `RemoteBookScreen` 直接持 `List<Server>`，这里收敛成一个字段。 */
export interface ServersUiState {
  servers: Server[];
  /** 删除进行中；上游 `BaseViewModel.execute` 期间界面会禁用按钮。 */
  deleting: boolean;
}

/** 空列表初值。 */
export function emptyServersUiState(): ServersUiState {
  return { servers: [], deleting: false };
}

/** 上游 `ServersViewModel` 只有两个动作：读列表（由 initialize 触发）、删一条。 */
export type ServersIntentKind = 'Delete';

export interface ServersIntent {
  kind: ServersIntentKind;
  server: Server | undefined;
}

/** 上游 `delete(server)`。 */
export function serversIntentDelete(server: Server): ServersIntent {
  return { kind: 'Delete', server: server };
}

/**
 * 上游 `delete` 失败时走 `BaseViewModel.execute` 的 `onError`（`AppLog.put` + toast）。
 * 这里把 toast 文本作为 Effect 交给宿主。
 */
export interface ServersEffect {
  kind: string;
  message: string;
}

/** 上游 `onError { context.toastOnUi(...) }` 的等价物。 */
export function serversEffectMessage(message: string): ServersEffect {
  return { kind: 'Message', message: message };
}

/** 删除成功后通知宿主重新读列表（上游靠 Flow 自动刷新，本地没有 Flow）。 */
export function serversEffectDeleted(): ServersEffect {
  return { kind: 'Deleted', message: '' };
}
