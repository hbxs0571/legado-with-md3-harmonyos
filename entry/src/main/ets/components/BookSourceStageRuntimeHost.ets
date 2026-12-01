import { webview } from '@kit.ArkWeb';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BookSourceStageWebRuntime } from '@legado/sourceengine';

const DOMAIN: number = 0x0001;
const TAG: string = 'StageHost';
// 探测节奏：每轮先导航、再试跑一句脚本，跑通即认为渲染进程可用。
const PROBE_INTERVAL_MS: number = 400;
const PROBE_ATTEMPTS: number = 8;
const PROBE_NAVIGATE_ATTEMPTS: number = 4;
const PROBE_LOG_ATTEMPTS: number = 2;
const PROBE_TIMEOUT_MS: number = 1200;
// 一轮重建失败（新节点迟迟不载入）时再换一个节点重试；有上限，避免无限重建。
const MAX_REBUILD_ROUNDS: number = 6;
const REBUILD_RETRY_DELAY_MS: number = 300;

/**
 * 宿主页 URL。
 *
 * 每次导航必须换成**内容不同**的 URL：`about:blank#n` 只是同文档的 fragment 跳转，
 * 实测既不触发 onPageBegin/onPageEnd，runJavaScript 也永远不返回。data URL 每次都是
 * 一次真正的导航。
 */
function hostPage(epoch: number): string {
  return `data:text/html,<html><body>host-${epoch}</body></html>`;
}

/**
 * 书源脚本运行环境的宿主 Web 组件。
 *
 * 上游 Legado 用 Rhino 在进程内跑书源脚本，脚本卡住只是那个协程卡住；本地把脚本放进
 * WebView 里跑，脚本里的同步 XHR 会占住渲染线程，超时后引擎只能把该 controller 摘掉
 * （quarantine）。摘掉之后必须换一个**新的 Web 节点 + 新的渲染进程**才能继续跑脚本：
 * 对同一个节点重新 loadUrl 不会让卡死的渲染线程复活。
 *
 * 因此这里的职责是：引擎要求重建时，销毁旧节点、建新节点、探活成功后向引擎登记 ready。
 */
@Component
export struct BookSourceStageRuntimeHost {
  // 每次恢复递增；ForEach 用它当 key，值变化即销毁旧 Web、建新 Web。
  @State hostEpoch: number = 0;
  private controller: webview.WebviewController = new webview.WebviewController();
  private probeGeneration: number = 0;
  private recovering: boolean = false;
  private rebuildRound: number = 0;

  aboutToAppear(): void {
    this.bind();
  }

  aboutToDisappear(): void {
    this.probeGeneration++;
    const runtime = BookSourceStageWebRuntime.get();
    runtime.clearResetHandler(this.controller);
    runtime.detach(this.controller);
  }

  private bind(): void {
    const runtime = BookSourceStageWebRuntime.get();
    runtime.attach(this.controller);
    runtime.setResetHandler((): void => {
      this.recoverHost();
    }, this.controller);
  }

  // 引擎隔离控制器后回调到这里：换一个全新的 Web 节点，让 ArkWeb 起一个新的渲染进程。
  private recoverHost(): void {
    // 引擎在 quarantine 之后紧跟着还会走一次 forced host rebuild，两次调用落在同一帧，
    // 这里只认第一次。
    if (this.recovering) {
      hilog.info(DOMAIN, TAG, 'recover skipped, already recovering');
      return;
    }
    this.recovering = true;
    this.probeGeneration++;
    const runtime = BookSourceStageWebRuntime.get();
    const stale = this.controller;
    // 旧控制器连同它卡死的渲染进程一起丢掉：先从引擎登记里摘掉，免得
    // findReadyController() 继续选中它。
    runtime.clearResetHandler(stale);
    runtime.detach(stale);
    hilog.info(DOMAIN, TAG, 'recover host, swap node to epoch=%{public}d round=%{public}d',
      this.hostEpoch + 1, this.rebuildRound);
    this.controller = new webview.WebviewController();
    this.hostEpoch++;
    // 新节点由 onControllerAttached → bind() → attach() 接管；onPageEnd 正常时
    // 直接置 ready，探测只作为兜底。
    this.probeUntilReady(this.probeGeneration, 0);
  }

  // 这一轮新节点没起来：换下一个节点再试，最多 MAX_REBUILD_ROUNDS 轮。
  private scheduleRebuildRetry(): void {
    this.recovering = false;
    if (this.rebuildRound >= MAX_REBUILD_ROUNDS) {
      hilog.warn(DOMAIN, TAG, 'rebuild rounds exhausted, wait for engine to retry');
      return;
    }
    this.rebuildRound++;
    const generation = this.probeGeneration;
    setTimeout((): void => {
      if (generation !== this.probeGeneration) {
        return;
      }
      this.recoverHost();
    }, REBUILD_RETRY_DELAY_MS);
  }

  // 兜底探测：探通即置 ready，不再单纯依赖 onPageEnd。
  //
  // 每轮探测前先主动导航一次：重建出来的节点不会自己载入（实测 onControllerAttached
  // 之后既没有 onPageBegin 也没有 onPageEnd），而 runJavaScript 又要求页面已经载入，
  // 所以必须在这里反复把宿主页推上去，直到它真的开始跑脚本。
  private probeUntilReady(generation: number, attempt: number): void {
    if (generation !== this.probeGeneration) {
      return;
    }
    if (attempt >= PROBE_ATTEMPTS) {
      hilog.warn(DOMAIN, TAG, 'probe gave up after %{public}d attempts', attempt);
      this.scheduleRebuildRetry();
      return;
    }
    setTimeout((): void => {
      if (generation !== this.probeGeneration) {
        return;
      }
      if (attempt < PROBE_NAVIGATE_ATTEMPTS) {
        try {
          this.controller.loadUrl(hostPage(this.hostEpoch));
        } catch (error) {
          hilog.warn(DOMAIN, TAG, 'probe load page failed: %{public}s', String(error));
        }
      }
      let settled = false;
      const timer = setTimeout((): void => {
        if (settled) {
          return;
        }
        settled = true;
        this.probeUntilReady(generation, attempt + 1);
      }, PROBE_TIMEOUT_MS);
      this.controller.runJavaScript('1').then((value: string): void => {
        if (settled || generation !== this.probeGeneration) {
          return;
        }
        settled = true;
        clearTimeout(timer);
        hilog.info(DOMAIN, TAG, 'probe ready after %{public}d attempt(s), reply=%{public}s',
          attempt + 1, value);
        this.recovering = false;
        this.rebuildRound = 0;
        BookSourceStageWebRuntime.get().setReady(true, this.controller);
      }).catch((error: Error): void => {
        if (settled || generation !== this.probeGeneration) {
          return;
        }
        settled = true;
        clearTimeout(timer);
        if (attempt < PROBE_LOG_ATTEMPTS) {
          hilog.warn(DOMAIN, TAG, 'probe attempt %{public}d failed: %{public}s',
            attempt + 1, String(error));
        }
        this.probeUntilReady(generation, attempt + 1);
      });
    }, PROBE_INTERVAL_MS);
  }

  build() {
    Stack() {
      // 用 ForEach 的 key 驱动节点重建：recoverHost() 里 hostEpoch++ 之后，旧 Web 节点
      // 被销毁、新节点带着新 controller 建起来。Web({ controller }) 不是 @State 依赖，
      // 只改 this.controller 不会让 build 重跑，必须靠这个 key。
      ForEach([this.hostEpoch], (epoch: number) => {
        Web({ src: hostPage(epoch), controller: this.controller })
          .javaScriptAccess(true)
          .domStorageAccess(true)
          .width(200)
          .height(200)
          .opacity(0.01)
          .onControllerAttached(() => {
            hilog.info(DOMAIN, TAG, 'controller attached, epoch=%{public}d', epoch);
            // 控制器真正创建后再 attach（attach 内部按 controller 去重，重复调用安全）。
            this.bind();
          })
          .onPageBegin(() => {
            hilog.info(DOMAIN, TAG, 'page begin, epoch=%{public}d', epoch);
          })
          .onPageEnd(() => {
            hilog.info(DOMAIN, TAG, 'page end, epoch=%{public}d', epoch);
            this.recovering = false;
            this.rebuildRound = 0;
            BookSourceStageWebRuntime.get().setReady(true, this.controller);
          })
      }, (epoch: number): string => `${epoch}`)
    }
    // 容器必须给到和 Web 一样的尺寸：1x1 容器裁住 200x200 的 Web 时，Web 不会被真正
    // 渲染，onPageEnd 永不触发、runJavaScript 永不返回。
    // 藏起来靠透明度 + 负 zIndex + 不吃点击，不靠尺寸裁剪。
    .width(200)
    .height(200)
    .opacity(0.01)
    .zIndex(-1)
    .hitTestBehavior(HitTestMode.None)
    .position({ x: 0, y: 0 })
  }
}
