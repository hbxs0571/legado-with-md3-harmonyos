/**
 * 远程书籍「服务器配置」状态容器。逐项对齐上游
 * `ui/book/import/remote/ServerConfigViewModel.kt`（44 行，全文）。
 *
 * 上游三个成员：
 * - `var mServer: Server? = null`
 * - `init(id, onSuccess)`：`if (mServer != null) return`（旋转屏幕界面重建不重读）；
 *   `mServer = if (id != null) repository.getServer(id) else Server()`；成功后 `onSuccess()`。
 * - `save(server, onSuccess)`：`mServer?.let { deleteServer(it) }` → `mServer = server` →
 *   `saveServer(server)`；成功 `onSuccess()`，失败 `context.toastOnUi("保存出错\n...")`。
 *
 * 本地差异（都有实证）：
 *   ① 上游 `Server()` 默认值 `id = System.currentTimeMillis()`；本地同口径在 `init` 里生成。
 *   ② 上游 `execute {}` 的协程由 `BaseViewModel` 管理；本地用 `disposed` + 串行 `taskChain`。
 */
import { appContainer } from '../di/AppContainer';
import { AppLog } from '../lib/AppLog';
import { Server } from '../model/Server';
import {
  ServerConfigEffect,
  ServerConfigIntent,
  ServerConfigUiState,
  emptyServerConfigUiState,
  serverConfigEffectInitialized,
  serverConfigEffectMessage,
  serverConfigEffectSaved
} from '../domain/contract/ServerConfigContract';

export class ServerConfigViewModel {
  private state: ServerConfigUiState = emptyServerConfigUiState();
  private notifyState: ((state: ServerConfigUiState) => void) | undefined = undefined;
  private notifyEffect: ((effect: ServerConfigEffect) => void) | undefined = undefined;
  private context: Context | undefined = undefined;
  private disposed: boolean = false;
  private taskChain: Promise<void> = Promise.resolve();

  bindStateSink(sink: (state: ServerConfigUiState) => void): void {
    this.notifyState = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: ServerConfigEffect) => void): void {
    this.notifyEffect = sink;
  }

  currentState(): ServerConfigUiState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    this.notifyState = undefined;
    this.notifyEffect = undefined;
    this.context = undefined;
  }

  onIntent(context: Context, intent: ServerConfigIntent): void {
    if (this.disposed) {
      return;
    }
    this.context = context;
    this.enqueue((): Promise<void> => this.applyIntent(intent));
  }

  private async applyIntent(intent: ServerConfigIntent): Promise<void> {
    if (intent.kind === 'Init') {
      await this.init(intent.serverId);
    } else if (intent.kind === 'Save' && intent.server !== undefined) {
      await this.save(intent.server);
    }
  }

  /** 上游 `init(id, onSuccess)`。 */
  private async init(id: number | undefined): Promise<void> {
    // 上游 `if (mServer != null) return`：已经灌过就不再重读（旋转屏幕场景）。
    if (this.state.initialized) {
      return;
    }
    const context = this.context;
    if (context === undefined) {
      return;
    }
    let server: Server | undefined = undefined;
    if (id !== undefined) {
      try {
        await appContainer().server.load(context);
        server = appContainer().server.get(id);
      } catch (error) {
        AppLog.put(`服务器配置读取失败\n${error instanceof Error ? error.message : String(error)}`,
          error instanceof Error ? error : undefined);
      }
    }
    // 上游 `else Server()`：`id` 默认 `System.currentTimeMillis()`，`type` 默认 `WEBDAV`。
    const resolved: Server = server !== undefined ? copyServer(server) : newServer();
    if (this.disposed) {
      return;
    }
    this.mutate((state: ServerConfigUiState): void => {
      state.server = resolved;
      state.initialized = true;
    });
    this.emit(serverConfigEffectInitialized());
  }

  /** 上游 `save(server, onSuccess)`：先删旧的再存新的。 */
  private async save(server: Server): Promise<void> {
    const context = this.context;
    if (context === undefined) {
      return;
    }
    this.mutate((state: ServerConfigUiState): void => {
      state.saving = true;
    });
    try {
      const previous: Server | undefined = this.state.server;
      if (previous !== undefined) {
        await appContainer().server.deleteOne(context, previous);
      }
      await appContainer().server.saveOne(context, server);
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      AppLog.put(`服务器保存出错\n${message}`, error instanceof Error ? error : undefined);
      this.mutate((state: ServerConfigUiState): void => {
        state.saving = false;
      });
      // 上游 `context.toastOnUi("保存出错\n${it.localizedMessage}")`。
      this.emit(serverConfigEffectMessage(`保存出错\n${message}`));
      return;
    }
    if (this.disposed) {
      return;
    }
    this.mutate((state: ServerConfigUiState): void => {
      state.server = copyServer(server);
      state.initialized = true;
      state.saving = false;
    });
    this.emit(serverConfigEffectSaved());
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain.then(task).catch((error: Error): void => {
      AppLog.put(`服务器配置页动作失败\n${error.message}`, error);
    });
  }

  private snapshot(): ServerConfigUiState {
    return {
      server: this.state.server !== undefined ? copyServer(this.state.server) : undefined,
      initialized: this.state.initialized,
      saving: this.state.saving
    };
  }

  private mutate(change: (state: ServerConfigUiState) => void): void {
    const next: ServerConfigUiState = this.snapshot();
    change(next);
    this.state = next;
    const sink = this.notifyState;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
  }

  private emit(effect: ServerConfigEffect): void {
    const sink = this.notifyEffect;
    if (sink !== undefined) {
      sink(effect);
    }
  }
}

/** 上游 `Server()`：`id = System.currentTimeMillis()`、`type = TYPE.WEBDAV`、`sortNumber = 0`。 */
function newServer(): Server {
  return { id: Date.now(), name: '', type: 'WEBDAV', config: null, sortNumber: 0 };
}

/** ArkTS 没有展开运算符，逐字段复制。 */
function copyServer(server: Server): Server {
  return {
    id: server.id,
    name: server.name,
    type: server.type,
    config: server.config,
    sortNumber: server.sortNumber
  };
}
