/**
 * 远程书籍「服务器列表」状态容器。逐项对齐上游
 * `ui/book/import/remote/ServersViewModel.kt`（21 行，全文）。
 *
 * 上游两个成员：
 * - `flowServers() = remoteBookRepository.flowServers()`（= `serverDao.observeAll()`）
 * - `delete(server) { execute { remoteBookRepository.deleteServer(server) } }`
 *
 * 本地差异（都有实证）：
 *   ① 上游 `flowServers()` 返回 Flow，本地 `ServerRepository` 只有一次性 `getAll()`。
 *      「持续回读」用 `initialize(context)` 读一次 + 每次删除后重读表达。
 *   ② 上游 `execute {}` 的协程由 `BaseViewModel` 管理；本地用 `disposed` + 串行 `taskChain`。
 */
import { appContainer } from '../di/AppContainer';
import { AppLog } from '../lib/AppLog';
import { Server } from '../model/Server';
import {
  ServersEffect,
  ServersIntent,
  ServersUiState,
  emptyServersUiState,
  serversEffectDeleted,
  serversEffectMessage
} from '../domain/contract/ServersContract';

export class ServersViewModel {
  private state: ServersUiState = emptyServersUiState();
  private notifyState: ((state: ServersUiState) => void) | undefined = undefined;
  private notifyEffect: ((effect: ServersEffect) => void) | undefined = undefined;
  private context: Context | undefined = undefined;
  private disposed: boolean = false;
  private initialized: boolean = false;
  private taskChain: Promise<void> = Promise.resolve();

  bindStateSink(sink: (state: ServersUiState) => void): void {
    this.notifyState = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: ServersEffect) => void): void {
    this.notifyEffect = sink;
  }

  currentState(): ServersUiState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    this.notifyState = undefined;
    this.notifyEffect = undefined;
    this.context = undefined;
  }

  /** 上游 `flowServers()` 的一次性等价物。幂等。 */
  initialize(context: Context): void {
    this.context = context;
    if (this.initialized) {
      return;
    }
    this.initialized = true;
    this.enqueue((): Promise<void> => this.reload());
  }

  onIntent(intent: ServersIntent): void {
    if (this.disposed) {
      return;
    }
    this.enqueue((): Promise<void> => this.applyIntent(intent));
  }

  private async applyIntent(intent: ServersIntent): Promise<void> {
    if (intent.kind === 'Delete' && intent.server !== undefined) {
      await this.deleteServer(intent.server);
    }
  }

  /** 上游 `delete(server)`。 */
  private async deleteServer(server: Server): Promise<void> {
    const context = this.context;
    if (context === undefined) {
      return;
    }
    this.mutate((state: ServersUiState): void => {
      state.deleting = true;
    });
    try {
      await appContainer().server.deleteOne(context, server);
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      AppLog.put(`服务器删除失败\n${message}`, error instanceof Error ? error : undefined);
      this.mutate((state: ServersUiState): void => {
        state.deleting = false;
      });
      this.emit(serversEffectMessage(message));
      return;
    }
    if (this.disposed) {
      return;
    }
    await this.reload();
    this.mutate((state: ServersUiState): void => {
      state.deleting = false;
    });
    this.emit(serversEffectDeleted());
  }

  private async reload(): Promise<void> {
    const context = this.context;
    if (context === undefined) {
      return;
    }
    let servers: Server[] = [];
    try {
      await appContainer().server.load(context);
      servers = appContainer().server.getAll();
    } catch (error) {
      AppLog.put(`服务器列表读取失败\n${error instanceof Error ? error.message : String(error)}`,
        error instanceof Error ? error : undefined);
    }
    if (this.disposed) {
      return;
    }
    this.mutate((state: ServersUiState): void => {
      state.servers = copyServers(servers);
    });
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain.then(task).catch((error: Error): void => {
      AppLog.put(`服务器列表页动作失败\n${error.message}`, error);
    });
  }

  private snapshot(): ServersUiState {
    return { servers: copyServers(this.state.servers), deleting: this.state.deleting };
  }

  private mutate(change: (state: ServersUiState) => void): void {
    const next: ServersUiState = this.snapshot();
    change(next);
    this.state = next;
    const sink = this.notifyState;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
  }

  private emit(effect: ServersEffect): void {
    const sink = this.notifyEffect;
    if (sink !== undefined) {
      sink(effect);
    }
  }
}

/** ArkTS 没有展开运算符，逐条复制。 */
function copyServers(servers: Server[]): Server[] {
  const result: Server[] = [];
  for (let index = 0; index < servers.length; index++) {
    const item = servers[index];
    result.push({
      id: item.id,
      name: item.name,
      type: item.type,
      config: item.config,
      sortNumber: item.sortNumber
    });
  }
  return result;
}
