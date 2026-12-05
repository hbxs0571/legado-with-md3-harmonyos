/**
 * 「我的」页状态容器。
 *
 * 逐项对齐上游 `ui/main/my/MyViewModel.kt`（101 行）：
 * - `init` 里订阅 `EventBus.WEB_SERVICE`，收到事件**只刷新、不覆盖** —— 现读 `WebService.isRun()`
 *   与 `WebService.hostAddress()`，而不是把事件负载当状态（上游注释：「回放的旧事件只触发刷新，
 *   不能覆盖服务的当前状态和地址」）。
 * - `ToggleWebService`：在跑就停；没跑就直接启动。上游在「没跑」时还要先判
 *   `LocalNetworkAccess.isGranted(context)`，不通过才发 `RequestLocalNetworkPermission`；
 *   鸿蒙没有本地网络权限这一类（见 `constant/EventBus.ets` 的成因说明），这一分支恒为已授权。
 * - `StartWebService`：直接启动，供将来宿主拿到权限结果后调用。
 *
 * 与上游的两处形态差异（不是简化）：
 * 1. 上游 `WebService.start(context)` 在服务内部读端口；本地 `WebService.start(port)` 要传参，
 *    端口从 `OtherSettingsGateway.currentSettings.webPort` 取（上游 `PreferKey.webPort`，默认 1122）。
 * 2. 上游启动/停止失败没有任何反馈（`WebService.start` 内部 `catch` 只 `stopSelf()`），
 *    本地 `WebService.start` 返回 `false` 表示失败；容器把失败发成 `ShowMessage`，
 *    否则开关会静默弹回。这类错误处理文案属 `docs/CODE-CONVENTIONS.md` 第十节允许的新增。
 */
import { WEB_SERVICE } from '../constant/EventBus';
import { AppLog } from '../lib/AppLog';
import { EventBus, EventUnsubscribe } from '../help/event/EventBusChannel';
import { WebService } from '../background/WebService';
import { OtherSettingsGateway } from '../domain/gateway/OtherSettingsGateway';
import {
  emptyMyUiState,
  MyEffect,
  MyIntent,
  MyUiState,
  WEB_SERVICE_START_FAILED,
  myEffectRequestLocalNetworkPermission,
  myEffectShowMessage
} from '../domain/contract/MyContract';

/** 上游 `PreferKey.webPort` 的默认值（`OtherSettingsRepository.ets:101` 同值）。 */
const DEFAULT_WEB_PORT: number = 1122;

/** 上游 `MyUiState` 的本地可变镜像（ArkTS 不能 spread，逐字段重建）。 */
export class MyUiStateModel implements MyUiState {
  isWebServiceRun: boolean;
  webServiceAddress: string;

  constructor(source?: MyUiState) {
    this.isWebServiceRun = source === undefined ? false : source.isWebServiceRun;
    this.webServiceAddress = source === undefined ? '' : source.webServiceAddress;
  }

  clone(): MyUiStateModel {
    return new MyUiStateModel(this);
  }
}

export class MyViewModel {
  private state: MyUiStateModel;
  private stateSink: ((state: MyUiState) => void) | undefined = undefined;
  private effectSink: ((effect: MyEffect) => void) | undefined = undefined;
  private settings: OtherSettingsGateway | undefined = undefined;
  private unsubscribe: EventUnsubscribe | undefined = undefined;
  private disposed: boolean = false;
  private initialized: boolean = false;
  /** 串行链：状态写入按调用顺序执行，避免并发点开关时后到的旧结果覆盖新状态。 */
  private taskChain: Promise<void> = Promise.resolve();

  constructor() {
    this.state = new MyUiStateModel(emptyMyUiState());
  }

  bindStateSink(sink: (state: MyUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: MyEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): MyUiState {
    return this.snapshot();
  }

  /**
   * 首次进入页面时调用；重复调用无副作用。
   *
   * 上游在 `init` 里用 `WebService.isRun` / `WebService.hostAddress` 初始化，本地同样现读，
   * 不依赖事件回放。
   */
  initialize(settings: OtherSettingsGateway): void {
    if (this.initialized || this.disposed) {
      return;
    }
    this.initialized = true;
    this.settings = settings;
    this.syncFromService();
    this.unsubscribe = EventBus.observe(WEB_SERVICE, (): void => {
      // 上游注释：回放的旧事件只触发刷新，不能覆盖服务的当前状态和地址。
      this.syncFromService();
    });
  }

  dispose(): void {
    if (this.disposed) {
      return;
    }
    this.disposed = true;
    const off = this.unsubscribe;
    this.unsubscribe = undefined;
    if (off !== undefined) {
      off();
    }
  }

  onIntent(intent: MyIntent): void {
    if (this.disposed) {
      return;
    }
    this.enqueue((): Promise<void> => this.applyIntent(intent));
  }

  /** 现读服务真状态写回（上游 `_uiState.update { copy(...) }` 的等价物）。 */
  private syncFromService(): void {
    const running = WebService.isRun();
    const address = running ? WebService.hostAddress() : '';
    if (this.state.isWebServiceRun === running && this.state.webServiceAddress === address) {
      return;
    }
    this.mutate((state: MyUiStateModel): void => {
      state.isWebServiceRun = running;
      state.webServiceAddress = address;
    });
  }

  private async applyIntent(intent: MyIntent): Promise<void> {
    if (intent.kind === 'StartWebService') {
      await this.startService();
      return;
    }
    // ToggleWebService
    if (WebService.isRun()) {
      await this.stopService();
      return;
    }
    // 上游此处还有 `LocalNetworkAccess.isGranted(context)` 一判；
    // 鸿蒙没有本地网络权限这一类，恒为已授权，直接启动。
    await this.startService();
  }

  private async startService(): Promise<void> {
    const settings = this.settings;
    if (settings === undefined) {
      return;
    }
    // 上游 `PreferKey.webPort` 默认 1122；域模型该字段可选，缺省时按上游默认值。
    const configured = settings.currentSettings.webPort;
    const port = configured === undefined ? DEFAULT_WEB_PORT : configured;
    try {
      const started = await WebService.start(port);
      this.syncFromService();
      if (!started) {
        this.emit(myEffectShowMessage(WEB_SERVICE_START_FAILED));
      }
    } catch (error) {
      AppLog.put(`[MyViewModel] 启动 Web 服务出错`, error);
      this.syncFromService();
      this.emit(myEffectShowMessage(WEB_SERVICE_START_FAILED));
    }
  }

  private async stopService(): Promise<void> {
    try {
      await WebService.stop();
    } catch (error) {
      AppLog.put(`[MyViewModel] 停止 Web 服务出错`, error);
    }
    this.syncFromService();
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain.then(task).catch((error: Error): void => {
      AppLog.put(`[MyViewModel] 意图处理失败：${error.message}`, error);
    });
  }

  private snapshot(): MyUiState {
    return this.state.clone();
  }

  private mutate(change: (state: MyUiStateModel) => void): void {
    const next = this.state.clone();
    change(next);
    this.state = next;
    const sink = this.stateSink;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
  }

  private emit(effect: MyEffect): void {
    const sink = this.effectSink;
    if (sink !== undefined) {
      sink(effect);
    }
  }
}

/**
 * 上游 `MyEffect.RequestLocalNetworkPermission` 在本地没有发送点，这里导出一个显式构造，
 * 供测试断言常量与工厂对齐；页面侧不应调用。
 */
export function myRequestLocalNetworkPermissionEffect(): MyEffect {
  return myEffectRequestLocalNetworkPermission();
}
