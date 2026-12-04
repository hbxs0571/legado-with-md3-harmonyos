import { util } from '@kit.ArkTS';
import { webview } from '@kit.ArkWeb';
import { Book, BookChapter, BookSource } from '../../model/data/Book';
import { BookSourceRuntimeStore } from './BookSourceRuntimeStore';
import { CookieStore } from '../http/CookieStore';
import { HttpClient, HttpBinaryResponse, HttpResponse } from '../http/HttpClient';
import { AnalyzeUrl } from '../rule/AnalyzeUrl';
import { AnalyzeRule } from '../rule/AnalyzeRule';
import { RuleContext } from '../rule/RuleContext';
import { SourceRuntimeStage } from './BookSourceRuntimeRouter';
import { BookSourceLoginCrypto } from './BookSourceLoginCrypto';
import { BookSourceExecutionJournal, BookSourceHostActionKind } from './BookSourceExecutionJournal';
import { BookSourceDebugContext } from './BookSourceDebugModels';
import { SourceScriptNotice } from './SourceScriptNotice';
import { SourceEngineHost } from '../host/SourceEngineHost';
import { StageScriptCompletion } from './StageScriptCompletion';
import { STAGE_CRYPTO_SOURCE } from './StageCryptoSource';
import { STAGE_JSOUP_SOURCE } from './StageJsoupSource';

export class StageWebRuntimeRequest {
  source: BookSource = new BookSource();
  book: Book | null = null;
  chapter: BookChapter | null = null;
  /**
   * 逐 item 的章节对象，下标与 `content` 数组对齐。上游 `BookChapterList.kt:232-271` 在同一个
   * AnalyzeRule 实例上逐条 `setChapter(bookChapter)`，章级 java.put 落在各自章节上；目录批要
   * 一次跑完整本目录，就得按 item 切换章节，不能一章一次往返。为空时所有 item 共用 `chapter`。
   */
  chapters: BookChapter[] = [];
  code: string = '';
  content: string = '';
  contextContent: string = '';
  baseUrl: string = '';
  /** 上游 `setRedirectUrl(res.url)`：脚本里 `java.getString(rule, true)` 按它绝对化。空串=未设置。 */
  redirectUrl: string = '';
  /**
   * 上游 `AnalyzeRule.evalJS` 绑定里的 `rssArticle`（AnalyzeRule.kt:843）：RSS 规则脚本直接读当前
   * 文章字段。JSON 串，空串表示不是 RSS 场景（脚本里 `rssArticle` 为 undefined）。
   */
  rssArticle: string = '';
  variables: Record<string, string> = {};
  readerActionMode: boolean = false;
  networkTimeoutMs: number = 20000;
  maxResponseBytes: number = 8 * 1024 * 1024;
  maxTotalResponseBytes: number = 16 * 1024 * 1024;
  maxInputBytes: number = 20 * 1024 * 1024;
  maxRequestCount: number = 12;
  /**
   * Use Rhino's script value when ArkWeb's completion value is `undefined` (see StageScriptCompletion).
   * Callers that send a generated wrapper whose own value is always explicit can turn it off.
   */
  rhinoCompletion: boolean = true;
  stage: string = SourceRuntimeStage.URL;
  ownerId: string = '';
  debugContext: BookSourceDebugContext | null = null;
  /**
   * Receives the batches a search script hands over through java.emitSearch(batch) while it is still running, so an
   * aggregating script can show one site's books before it searches the next. A batch is delivered once, as soon as
   * the replay pass that produced it ends; batches computed from placeholder responses wait for the pass that has the
   * real response (see deliverSearchBatches).
   */
  onPartialResult: ((text: string) => void) | null = null;
  /**
   * 预置响应：调用方已经拿到的那一次响应，按 requestSpec 形态（url + ',' + JSON）给出 spec，
   * 并附带响应体与响应头。注入脚本会把全局 result 指向它，等价于上游 evalJS(script, audioResponse)
   * 把上一次响应作为 result 传进 loginCheckJs。
   */
  seedSpec: string = '';
  seedBody: string = '';
  /** JSON 对象串，保留原始头名大小写。 */
  seedHeaders: string = '';
  /**
   * 脚本通过 java.ajax()/java.getResponse() 再次取响应时的抓取器。给 null 时走引擎自带的文本抓取；
   * 朗读合成要拿二进制音频字节，所以由调用方提供，返回体同时保留字节与文本。
   */
  binaryFetcher: ((spec: string) => Promise<HttpBinaryResponse>) | null = null;
  /**
   * `java.openUrl(url, mimeType)` 的宿主处理（上游 `JsExtensions.kt:1162-1185`）。
   * 上游在脚本线程里直接 startActivity 再返回，脚本视角是同步的；这里脚本会拿到占位值，
   * 宿主 await 完这个回调后整段脚本重放一次。返回 true 表示已交给系统打开。
   */
  onOpenUrl: ((url: string, mimeType: string) => Promise<boolean>) | null = null;
  /**
   * `java.getVerificationCode(imageUrl)` 的宿主处理（上游 `JsExtensions.kt:372-378`）。
   * 上游阻塞等待用户在验证码对话框里输入；这里同样 await 宿主回调拿到用户输入后重放脚本。
   * 返回空串表示用户取消，脚本按「验证结果为空」失败。
   */
  onVerificationCode: ((imageUrl: string) => Promise<string>) | null = null;

  applyStageBudget(stage: string): void {
    this.stage = stage || SourceRuntimeStage.URL;
    if (this.stage === SourceRuntimeStage.SEARCH || this.stage === SourceRuntimeStage.EXPLORE) {
      this.maxResponseBytes = 2 * 1024 * 1024;
      this.maxTotalResponseBytes = 4 * 1024 * 1024;
      this.maxInputBytes = 8 * 1024 * 1024;
      this.maxRequestCount = 6;
      // Menu/URL scripts feed interactive screens and run on the serial bridge; a shorter
      // timeout keeps one hung endpoint from stalling every queued source.
      this.networkTimeoutMs = 15000;
    } else if (this.stage === SourceRuntimeStage.BOOK_INFO) {
      this.maxResponseBytes = 4 * 1024 * 1024;
      this.maxTotalResponseBytes = 6 * 1024 * 1024;
      this.maxInputBytes = 12 * 1024 * 1024;
      this.maxRequestCount = 8;
    } else if (this.stage === SourceRuntimeStage.TOC) {
      this.maxResponseBytes = 4 * 1024 * 1024;
      this.maxTotalResponseBytes = 8 * 1024 * 1024;
      this.maxInputBytes = 16 * 1024 * 1024;
      this.maxRequestCount = 8;
    } else if (this.stage === SourceRuntimeStage.CONTENT ||
      this.stage === SourceRuntimeStage.READER_ACTION) {
      this.maxResponseBytes = 6 * 1024 * 1024;
      this.maxTotalResponseBytes = 10 * 1024 * 1024;
      this.maxInputBytes = 20 * 1024 * 1024;
      this.maxRequestCount = 8;
    } else {
      this.maxResponseBytes = 2 * 1024 * 1024;
      this.maxTotalResponseBytes = 4 * 1024 * 1024;
      this.maxInputBytes = 8 * 1024 * 1024;
      this.maxRequestCount = 4;
    }
  }
}

export class StageWebRuntimeResult {
  value: string = '';
  variable: string = '';
  bookVariable: string = '';
  /** 章节级变量（上游 BookChapter.putVariable），回放后写回 chapter.variable。 */
  chapterVariable: string = '';
  /**
   * 逐 item 章节变量数组的 JSON 串（下标与请求的 `chapters` 对齐）。目录批在同一个脚本里
   * 逐条切换章节，每条章节上的 java.put 都要各自带回，宿主再写进对应章节。
   */
  chapterVariables: string = '';
  bookType: string = '';
  chapterImgUrl: string = '';
  bookDurChapterIndex: string = '';
  bookImageStyle: string = '';
  requestedUrl: string = '';
  requestedHtml: string = '';
  toastMessage: string = '';
  errorMessage: string = '';
  /**
   * 脚本调用 `java.copyText(text)` 时要写入剪贴板的内容；空串表示没有这个动作。
   * 注入脚本跑在 WebView 里碰不到剪贴板，只能把文本回传给宿主由宿主落盘。
   */
  pendingClipboard: string = '';
  /**
   * `java.open(name, url, title, origin)` 的四个参数（上游 `RssJsExtensions.open`）。
   * 上游第一个参数是动作名（login / sort / rss / search / explore），不是 URL，
   * 所以单独回传，宿主按 name 分派。
   */
  openName: string = '';
  openUrl: string = '';
  openTitle: string = '';
  openOrigin: string = '';
  // 'true' when the script called java.refreshExplore() / source.refreshExplore().
  refreshExploreRequested: string = '';
  /**
   * 'true' when the script called `java.refreshBookInfo()` / `java.refreshBookToc()` /
   * `java.refreshContent()`。上游这三个方法在 `ui/login/SourceLoginJsExtensions.kt:61/65/69`
   * 里各发一个 EventBus 事件（REFRESH_BOOK_INFO / REFRESH_BOOK_TOC / REFRESH_BOOK_CONTENT），
   * 由书详情页与阅读页订阅后重载书信息 / 目录 / 正文。注入脚本跑在 WebView 里发不了事件，
   * 只能把动作回传宿主。
   */
  refreshBookInfoRequested: string = '';
  refreshBookTocRequested: string = '';
  refreshContentRequested: string = '';
  /**
   * 脚本最后真正解析出响应体的那个 spec（注入脚本的 lastSpec）。调用方据此判断脚本是否重发过请求：
   * 等于 seedSpec 表示沿用调用方给的响应，否则本次抓取到的字节在 binaryBody 里。
   */
  binarySpec: string = '';
  /** binarySpec 对应的响应字节；空数组表示本次没有新的二进制响应。 */
  binaryBody: Uint8Array = new Uint8Array();
}

class StageWebRuntimeStep extends StageWebRuntimeResult {
  pendingAjax: string = '';
  pendingStringRules: string = '[]';
  inputFallbackUsed: boolean = false;
  pendingHeaders: string = '{}';
  pendingCookie: string = '';
  pendingCrypto: string = '';
  /** JSON：`{url, mimeType}`，脚本调了 `java.openUrl(url, mimeType)` 时的待办动作。 */
  pendingOpenUrl: string = '';
  /** JSON：`{imageUrl}`，脚本调了 `java.getVerificationCode(imageUrl)` 时的待办动作。 */
  pendingVerification: string = '';
  loginHeader: string = '';
  cookieOperations: string = '[]';
  cacheState: string = '{}';
  javaState: string = '{}';
  sourceState: string = '{}';
  logs: string = '[]';
  searchBatches: string = '[]';
  lastResponseSpec: string = '';
}

class StageWebRuntimeCookieOperation {
  operation: string = '';
  url: string = '';
  value: string = '';
  name: string = '';
}

class StageWebRuntimeTask {
  request: StageWebRuntimeRequest = new StageWebRuntimeRequest();
  estimatedBytes: number = 0;
  resolve: ((value: StageWebRuntimeResult) => void) | null = null;
  reject: ((reason: Error) => void) | null = null;
}

/**
 * Shared ArkWeb host for complex non-login source scripts. Calls are serialized and every
 * network/cookie side effect is replayed through the native bridge before a result is accepted.
 */
export class BookSourceStageWebRuntime {
  private static readonly MAX_QUEUED_TASKS: number = 16;
  private static readonly MAX_QUEUED_BYTES: number = 24 * 1024 * 1024;
  private static readonly MAX_CACHE_SOURCES: number = 24;
  private static readonly MAX_CACHE_ENTRIES_PER_SOURCE: number = 128;
  private static readonly MAX_CACHE_BYTES_PER_SOURCE: number = 512 * 1024;
  private static readonly MAX_CACHE_BYTES_TOTAL: number = 4 * 1024 * 1024;
  // ArkWeb keeps native compiler/renderer allocations outside the ArkTS heap. Rebuilding the
  // hidden host frequently prevents a sequence of large user-supplied libraries from growing
  // those allocations until HarmonyOS reports a foreground THREAD_BLOCK freeze. Six completed
  // tasks still bounds growth while halving the rebuild stalls multi-request sources incur.
  private static readonly RECYCLE_TASK_INTERVAL: number = 6;
  // A wait that stays unsuccessful past this point is treated as a stuck host (missing
  // lifecycle callback or an unfinished reset) instead of a normal attach race.
  private static readonly RECOVERY_GRACE_MS: number = 1500;
  private static readonly RECOVERY_INTERVAL_MS: number = 3000;
  private static readonly RECOVERY_REBUILD_WAIT_MS: number = 6000;
  private static readonly PROBE_TIMEOUT_MS: number = 2500;
  private static readonly PROBE_NONE: number = 0;
  private static readonly PROBE_ADOPTED: number = 1;
  private static readonly PROBE_DEAD: number = 2;
  private static instance: BookSourceStageWebRuntime | null = null;
  private controller: webview.WebviewController | null = null;
  private controllers: webview.WebviewController[] = [];
  private readyControllers: Set<webview.WebviewController> = new Set<webview.WebviewController>();
  private ready: boolean = false;
  private tasks: StageWebRuntimeTask[] = [];
  private queuedBytes: number = 0;
  private running: boolean = false;
  private activeTask: StageWebRuntimeTask | null = null;
  private workers = new Map<StageWebRuntimeTask, BookSourceStageWebRuntime>();
  private activeHttpClient: HttpClient | null = null;
  private cancelledOwners: Set<string> = new Set<string>();
  private caches: Record<string, Record<string, string>> = {};
  private cacheTouchedAt: Record<string, number> = {};
  private resetHandler: (() => void) | null = null;
  private resetHandlerController: webview.WebviewController | null = null;
  private resetRequested: boolean = false;
  private completedTaskCount: number = 0;
  private lastRecoveryAttemptAt: number = 0;
  private probeBusy: boolean = false;

  static get(): BookSourceStageWebRuntime {
    if (!BookSourceStageWebRuntime.instance) {
      BookSourceStageWebRuntime.instance = new BookSourceStageWebRuntime();
    }
    return BookSourceStageWebRuntime.instance;
  }

  setResetHandler(handler: (() => void) | null,
    controller: webview.WebviewController | null = this.controller): void {
    this.resetHandler = handler;
    this.resetHandlerController = handler ? controller : null;
  }

  clearResetHandler(controller: webview.WebviewController): void {
    if (this.resetHandlerController !== controller) return;
    this.resetHandler = null;
    this.resetHandlerController = null;
  }

  attach(controller: webview.WebviewController): void {
    this.controllers = this.controllers.filter((item: webview.WebviewController): boolean => item !== controller);
    this.controllers.push(controller);
    this.controller = controller;
    this.ready = this.readyControllers.has(controller);
    this.resetRequested = false;
    this.completedTaskCount = 0;
    console.info('[StageWebRuntime] attach, ' + this.describeState());
  }

  setReady(ready: boolean, controller: webview.WebviewController | null = null): void {
    const target = controller || this.controller;
    if (!target) return;
    if (ready) this.readyControllers.add(target);
    else this.readyControllers.delete(target);
    if (this.controller === target) this.ready = ready;
    // Drain queued tasks even when the recovered controller is not `this.controller`:
    // executeTask dispatches through findReadyController(), not this field.
    if (ready) this.startNext();
  }

  async waitUntilAvailable(timeoutMs: number = 5000): Promise<boolean> {
    if (SourceEngineHost.scriptExecutor()) return true;
    if (this.isAvailable()) return true;
    const startedAt = Date.now();
    let deadline = startedAt + Math.max(100, timeoutMs);
    while (Date.now() < deadline) {
      await new Promise<void>((resolve) => setTimeout(resolve, 50));
      if (this.isAvailable()) return true;
      // Past the grace window a plain race is unlikely; recover a stuck host instead of
      // failing into the permanent "not ready" notice (see recoverAvailability).
      if (Date.now() - startedAt >= BookSourceStageWebRuntime.RECOVERY_GRACE_MS &&
        Date.now() - this.lastRecoveryAttemptAt >= BookSourceStageWebRuntime.RECOVERY_INTERVAL_MS) {
        this.lastRecoveryAttemptAt = Date.now();
        const rebuildRequested = await this.recoverAvailability();
        if (rebuildRequested) {
          deadline = Math.max(deadline, Date.now() + BookSourceStageWebRuntime.RECOVERY_REBUILD_WAIT_MS);
        }
      }
    }
    return this.isAvailable();
  }

  detach(controller: webview.WebviewController): void {
    this.controllers = this.controllers.filter((item: webview.WebviewController): boolean => item !== controller);
    this.readyControllers.delete(controller);
    console.info('[StageWebRuntime] detach, ' + this.describeState());
    if (this.controller !== controller) return;
    this.controller = this.controllers.length > 0 ? this.controllers[this.controllers.length - 1] : null;
    this.ready = !!this.controller && this.readyControllers.has(this.controller);
    if (this.ready) this.startNext();
  }

  isAvailable(): boolean {
    if (SourceEngineHost.scriptExecutor()) return true;
    return this.findReadyController() !== null;
  }

  execute(request: StageWebRuntimeRequest): Promise<StageWebRuntimeResult> {
    return new Promise<StageWebRuntimeResult>((resolve, reject) => {
      if (SourceEngineHost.isCancelled(request.source) ||
        (request.ownerId && this.cancelledOwners.has(request.ownerId))) {
        reject(new Error('书源脚本任务已取消'));
        return;
      }
      const estimatedBytes = this.estimateRequestBytes(request);
      const inputLimit = Math.max(256 * 1024,
        Math.min(request.maxInputBytes || 20 * 1024 * 1024, 24 * 1024 * 1024));
      if (estimatedBytes > inputLimit) {
        reject(new Error(`书源脚本输入过大(${Math.ceil(estimatedBytes / 1024)} KiB)`));
        return;
      }
      if (this.tasks.length + this.workers.size >= BookSourceStageWebRuntime.MAX_QUEUED_TASKS ||
        this.queuedBytes + estimatedBytes > BookSourceStageWebRuntime.MAX_QUEUED_BYTES) {
        reject(new Error('书源脚本队列繁忙，请稍后重试'));
        return;
      }
      const task = new StageWebRuntimeTask();
      task.request = request;
      task.estimatedBytes = estimatedBytes;
      task.resolve = resolve;
      task.reject = reject;
      const executor = SourceEngineHost.scriptExecutor();
      if (executor && executor.concurrent) {
        // A host executor that runs every script in its own bounded context can take tasks in parallel. Each task
        // gets a throwaway runtime sharing the cancellation set and script caches; the ArkWeb path stays serial.
        const worker = new BookSourceStageWebRuntime();
        worker.cancelledOwners = this.cancelledOwners;
        worker.caches = this.caches;
        worker.cacheTouchedAt = this.cacheTouchedAt;
        worker.activeTask = task;
        this.workers.set(task, worker);
        this.queuedBytes += estimatedBytes;
        worker.executeTask(request).then(resolve, reject).finally((): void => {
          this.workers.delete(task);
          this.queuedBytes = Math.max(0, this.queuedBytes - estimatedBytes);
          worker.activeTask = null;
          worker.activeHttpClient = null;
        });
        return;
      }
      this.tasks.push(task);
      this.queuedBytes += estimatedBytes;
      this.startNext();
    });
  }

  cancelOwner(ownerId: string): void {
    if (!ownerId) return;
    this.cancelledOwners.add(ownerId);
    for (const worker of this.workers.values()) worker.cancelOwner(ownerId);
    const remaining: StageWebRuntimeTask[] = [];
    for (const task of this.tasks) {
      if (task.request.ownerId === ownerId) {
        this.queuedBytes = Math.max(0, this.queuedBytes - task.estimatedBytes);
        if (task.reject) task.reject(new Error('书源脚本任务已取消'));
      } else {
        remaining.push(task);
      }
    }
    this.tasks = remaining;
    if (this.activeTask?.request.ownerId === ownerId && this.activeHttpClient) {
      this.activeHttpClient.cancelAll();
    }
  }

  clearOwner(ownerId: string): void {
    if (ownerId) this.cancelledOwners.delete(ownerId);
  }

  private scheduleIdleRecovery(): void {
    const now = Date.now();
    if (now - this.lastRecoveryAttemptAt < BookSourceStageWebRuntime.RECOVERY_INTERVAL_MS) return;
    this.lastRecoveryAttemptAt = now;
    this.recoverAvailability().catch((): void => {});
  }

  /**
   * A hidden ArkWeb host can become permanently unavailable in two ways that no lifecycle
   * callback ever fixes by itself: a rebuild whose onControllerAttached never fires leaves no
   * controller and a reset request nothing can complete, and a suspended renderer never
   * reaches onPageEnd. Probe attached controllers and force the host page to rebuild its Web
   * node. Returns true when a rebuild was requested and the caller should extend its wait.
   */
  private async recoverAvailability(): Promise<boolean> {
    if (this.isAvailable()) return false;
    const probeOutcome = await this.probeNotReadyControllers();
    if (probeOutcome === BookSourceStageWebRuntime.PROBE_ADOPTED) return false;
    const stuckReset = this.resetRequested;
    const deadRenderer = probeOutcome === BookSourceStageWebRuntime.PROBE_DEAD;
    // A host that is merely still attaching (cold start: no controller, no pending reset) must
    // not be remounted here, that would only prolong startup.
    if (stuckReset || deadRenderer) {
      this.forceHostRebuild();
      return true;
    }
    return false;
  }

  /** Outcome of probing attached-but-not-ready controllers: none attached, adopted, or dead. */
  private async probeNotReadyControllers(): Promise<number> {
    if (this.probeBusy) return BookSourceStageWebRuntime.PROBE_NONE;
    const candidates = this.controllers.filter((item: webview.WebviewController): boolean =>
      !this.readyControllers.has(item));
    if (candidates.length === 0) return BookSourceStageWebRuntime.PROBE_NONE;
    this.probeBusy = true;
    try {
      for (const controller of candidates) {
        const alive = await this.probeController(controller);
        if (this.controllers.indexOf(controller) < 0) continue; // detached while probing
        if (alive) {
          // Readiness only means "the JS context answers runJavaScript"; a resolved probe is
          // sufficient even when onPageEnd was missed.
          console.info('[StageWebRuntime] controller recovered by probe, ' + this.describeState());
          this.setReady(true, controller);
          return BookSourceStageWebRuntime.PROBE_ADOPTED;
        }
      }
      return BookSourceStageWebRuntime.PROBE_DEAD;
    } finally {
      this.probeBusy = false;
    }
  }

  private probeController(controller: webview.WebviewController): Promise<boolean> {
    return new Promise<boolean>((resolve) => {
      let settled = false;
      let timer = -1;
      const finish = (value: boolean): void => {
        if (settled) return;
        settled = true;
        if (timer >= 0) clearTimeout(timer);
        resolve(value);
      };
      timer = setTimeout((): void => finish(false), BookSourceStageWebRuntime.PROBE_TIMEOUT_MS);
      controller.runJavaScript('1')
        .then((): void => finish(true))
        .catch((): void => finish(false));
    });
  }

  /** Re-invoke the host page's reset handler. Each host guards re-entry itself. */
  private forceHostRebuild(): void {
    const handler = this.resetHandler;
    if (!handler) {
      console.warn('[StageWebRuntime] recovery impossible, no reset handler, ' + this.describeState());
      return;
    }
    this.resetRequested = true;
    console.warn('[StageWebRuntime] forced host rebuild, ' + this.describeState());
    handler();
  }

  private describeState(): string {
    return `hosts=${this.controllers.length} ready=${this.readyControllers.size}` +
      ` reset=${this.resetRequested} running=${this.running}` +
      ` queued=${this.tasks.length} done=${this.completedTaskCount}`;
  }

  /** Compact URL preview for diagnostics. Keeps the query (to spot per-replay changes) but
   *  drops obvious credential params and truncates. */
  private summarizeUrl(spec: string): string {
    let value = (spec || '').trim();
    const optionAt = value.indexOf(',{');
    if (optionAt > 0) value = value.substring(0, optionAt).trim();
    value = value.replace(/([?&](?:token|sign|key|secret|password|session|auth)[^&]*)/gi, '$1·');
    return value.length > 160 ? value.substring(0, 160) + '…' : value;
  }

  /** Translates raw transport errors (e.g. HarmonyOS "Operation timeout") into readable text. */
  private humanizeNetworkError(raw: string): string {
    const value = (raw || '').trim();
    if (!value) return '书源脚本网络请求失败';
    if (/2300028|operation\s+timeout|timed?\s*out|timeout/i.test(value)) {
      return `接口请求超时：源站长时间无响应（${this.hostFromSpec(value)}）`;
    }
    if (/2300002|2300003|2300005|2300006|2300007|connect/i.test(value)) {
      return `无法连接源站（${this.hostFromSpec(value)}）：${value}`;
    }
    return value;
  }

  private hostFromSpec(spec: string): string {
    const match = (spec || '').match(/^https?:\/\/([^/?#]+)/i);
    return match ? match[1] : '未知主机';
  }

  private startNext(): void {
    if (this.running) return;
    if (!this.isAvailable()) {
      // Queued tasks with no usable controller would otherwise wait forever: nothing calls
      // setReady() once lifecycle callbacks have been missed. Nudge the recovery path.
      if (this.tasks.length > 0) this.scheduleIdleRecovery();
      return;
    }
    if (this.tasks.length === 0) return;
    const task = this.tasks.shift();
    if (!task) return;
    this.queuedBytes = Math.max(0, this.queuedBytes - task.estimatedBytes);
    this.running = true;
    this.activeTask = task;
    this.executeTask(task.request)
      .then((value: StageWebRuntimeResult): void => {
        SourceScriptNotice.emit(task.request.stage, task.request.source.bookSourceName, value.toastMessage);
        if (task.resolve) task.resolve(value);
      })
      .catch((error: Error): void => {
        if (task.reject) task.reject(error);
      })
      .finally((): void => {
        this.activeTask = null;
        this.activeHttpClient = null;
        this.running = false;
        this.completedTaskCount++;
        if (this.maybeRecycleController()) return;
        this.startNext();
      });
  }

  private async executeTask(request: StageWebRuntimeRequest): Promise<StageWebRuntimeResult> {
    this.ensureNotCancelled(request);
    // Coordinators may hold a source snapshot (a reader keeps the one it opened with) while the
    // login/editor page saves new state. Persisted state is authoritative, including an EMPTY value:
    // an empty login header after the user logged out is the logout itself, so the snapshot's old
    // token must neither be sent nor written back. (Letting a non-empty snapshot win over an empty
    // database brought a revoked token back after every logout, and the account could not log in again.)
    const persistence = BookSourceRuntimeStore.forSource(request.source);
    const persistedAtStart = persistence ? await persistence.getBookSource(request.source.bookSourceUrl) : null;
    if (persistedAtStart) {
      request.source.variable = persistedAtStart.variable || '';
      request.source.loginHeader = persistedAtStart.loginHeader || '';
      request.source.loginInfo = persistedAtStart.loginInfo || '';
    }
    // What the script saw when it started; on completion only the fields it actually changed are saved.
    const variableAtStart = request.source.variable || '';
    const loginHeaderAtStart = request.source.loginHeader || '';
    const sourceKey = request.source.bookSourceUrl || request.source.bookSourceName || 'source';
    const journal = new BookSourceExecutionJournal();
    const responses: Record<string, string> = journal.responses;
    // 【预置响应】调用方已拿到的那一次响应（朗读合成就是首次音频请求）。注入脚本把全局 result
    // 指向它，等价上游 evalJS(script, audioResponse)。先记录再跑脚本，脚本第一轮就能读到真响应体。
    if (request.seedSpec) {
      journal.recordResponse(request.seedSpec, request.seedBody || '');
      if (request.seedHeaders) {
        try {
          journal.recordResponseHeaders(request.seedSpec,
            JSON.parse(request.seedHeaders) as Record<string, string>);
        } catch (_) {
          journal.recordResponseHeaders(request.seedSpec, {});
        }
      }
    }
    // 【二进制响应】java.ajax()/java.getResponse() 交给 binaryFetcher 抓到的字节按 spec 存放，
    // 脚本跑完后按 lastResponseSpec 取回，调用方据此拿到重发后的音频字节。
    const binaryBodies: Record<string, Uint8Array> = {};
    // java.getString()/getStringList() accept the full Legado rule syntax (CSS, @text/@html,
    // ## 替换链), which only the native rule engine implements. The ArkWeb bridge records every
    // distinct rule here and replays the script once the values are available, exactly like the
    // java.ajax/cookie/crypto host actions.
    const stringResults: Record<string, string> = {};
    const cookies: Record<string, string> = {};
    let cacheState = this.caches[sourceKey] || {};
    const fixedNow = Date.now();
    const randomSeed = Math.max(1, Math.floor(Math.random() * 0x7fffffff));
    let requestCount = 0;
    let totalResponseBytes = 0;
    let lastResponseBody = '';
    let deliveredBatches = 0;
    // A replay that requests the SAME spec again means the cached response was not reused —
    // that is the runaway pattern the request guard exists to stop. Distinct legitimate
    // requests (a source fetching several categories/tabs) are bounded separately.
    const issuedSpecs: Record<string, number> = {};
    const stageCode = await this.prepareStageCode(request);
    for (let stepIndex = 0; stepIndex < 20; stepIndex++) {
      this.ensureNotCancelled(request);
      const timingId = SourceEngineHost.id(request.source);
      const buildStartedAt = Date.now();
      const script = this.buildScript(request, stageCode, responses, stringResults, cookies, cacheState,
        fixedNow, randomSeed, journal.responseHeaders);
      if (timingId > 0) SourceEngineHost.end(timingId, 'stage-script-build', buildStartedAt, `replay=${stepIndex}`);
      const raw = await this.runJavaScript(script, request.source.bookSourceUrl, timingId);
      this.ensureNotCancelled(request);
      const step = this.parseStep(raw);
      if (request.onPartialResult && step.searchBatches !== '[]') {
        deliveredBatches = this.deliverSearchBatches(request.onPartialResult, step.searchBatches, deliveredBatches);
      }
      if (request.debugContext && step.logs) {
        try {
          const logs = JSON.parse(step.logs) as Object[];
          for (const item of logs || []) {
            const record = item as Record<string, Object>;
            request.debugContext.addLog(String(record['level'] || 'info'), String(record['message'] || ''));
          }
        } catch (_) {
        }
      }
      request.source.variable = step.variable;
      request.source.loginHeader = step.loginHeader;
      // java.ajax() is synchronous from the source script's point of view, while this bridge fulfils it by
      // replaying the script after each native request. Source/java mutations made before that AJAX therefore
      // belong to the next replay and to the request currently being issued. Carry them in the task-local source
      // snapshot immediately, but do not persist them to the database until the script reaches a completed pass.
      //
      // This is also required by sources that discover a per-account API domain, store it with source.put(), and
      // then call java.ajax() on that domain. AnalyzeUrl scopes login headers to trusted source-state URLs; without
      // this task-local merge, the freshly selected domain is not trusted until after the request has already
      // returned 401. Cache state remains deliberately deferred below because caching a speculative empty AJAX
      // result can poison later passes.
      request.source.loginInfo = this.mergeRuntimeState(request.source.loginInfo || '',
        step.javaState, step.sourceState);
      if (request.book) {
        request.book.variable = step.bookVariable;
        const bookType = Number(step.bookType);
        if (step.bookType && Number.isFinite(bookType)) request.book.type = bookType;
        const durChapterIndex = Number(step.bookDurChapterIndex);
        if (step.bookDurChapterIndex && Number.isFinite(durChapterIndex) && durChapterIndex >= 0) {
          request.book.durChapterIndex = Math.round(durChapterIndex);
        }
        if (step.bookImageStyle) request.book.setImageStyle(step.bookImageStyle);
      }
      if (request.chapter) {
        if (step.chapterVariable) request.chapter.variable = step.chapterVariable;
        if (step.chapterImgUrl) request.chapter.variable = this.setVariableValue(request.chapter.variable, 'imgUrl', step.chapterImgUrl);
      }
      // 逐条章节变量：目录批在同一个脚本里逐条切章节，每条的章级变量各自带回，写回对应章节。
      if (step.chapterVariables && request.chapters.length > 0) {
        try {
          const list = JSON.parse(step.chapterVariables) as Object[];
          if (Array.isArray(list)) {
            for (let index = 0; index < list.length && index < request.chapters.length; index++) {
              const item = request.chapters[index];
              if (item) item.variable = JSON.stringify(list[index] || {});
            }
          }
        } catch (_) {
        }
      }
      let nextCacheState: Record<string, string> = {};
      try {
        nextCacheState = JSON.parse(step.cacheState || '{}') as Record<string, string>;
      } catch (_) {
        nextCacheState = {};
      }
      this.applyCookieOperations(step.cookieOperations, journal, request.source.bookSourceUrl);
      if (step.pendingCookie) {
        cookies[step.pendingCookie] =
          CookieStore.forSource(request.source.bookSourceUrl).getCookie(step.pendingCookie);
        continue;
      }
      if (step.pendingCrypto) {
        const responseKey = `crypto:${step.pendingCrypto}`;
        if (journal.markRequestStarted(`${BookSourceHostActionKind.CRYPTO_REQUEST}\n${step.pendingCrypto}`)) {
          journal.recordResponse(responseKey, await BookSourceLoginCrypto.execute(step.pendingCrypto));
        }
        continue;
      }
      if (step.pendingOpenUrl) {
        // 上游 `JsExtensions.kt:1162-1185`：`legado://`/`yuedu://` 交给在线导入，其余交给系统打开。
        // 脚本视角同步，这里处理完把结果写进响应表再重放，脚本下一轮就能拿到 true/false。
        const responseKey = `openUrl:${step.pendingOpenUrl}`;
        if (journal.markRequestStarted(`${BookSourceHostActionKind.OPEN_URL}\n${step.pendingOpenUrl}`)) {
          journal.recordResponse(responseKey, await this.runOpenUrl(request, step.pendingOpenUrl));
        }
        continue;
      }
      if (step.pendingVerification) {
        const responseKey = `verification:${step.pendingVerification}`;
        if (journal.markRequestStarted(`${BookSourceHostActionKind.VERIFICATION_REQUEST}\n${step.pendingVerification}`)) {
          journal.recordResponse(responseKey, await this.runVerificationCode(request, step.pendingVerification));
        }
        continue;
      }
      if (step.pendingAjax) {
        const spec = step.pendingAjax;
        const reissued = Object.prototype.hasOwnProperty.call(issuedSpecs, spec);
        issuedSpecs[spec] = (issuedSpecs[spec] || 0) + 1;
        const repeatCount = issuedSpecs[spec];
        requestCount++;
        // Distinct legitimate requests are allowed up to a hard ceiling tied to the 20-pass
        // replay limit; reissuing the SAME spec repeatedly (cached response never consumed)
        // trips the tighter runaway threshold regardless of budget.
        const distinctLimit = Math.max(request.maxRequestCount || 12, 16);
        const repeatLimit = Math.max(1, Math.min(request.maxRequestCount || 12, 12));
        console.info('[StageWebRuntime] fetch #' + requestCount +
          ' step=' + stepIndex + (reissued ? ' reissue=' + repeatCount : '') +
          ' src=' + (request.source.bookSourceName || '') +
          ' url=' + this.summarizeUrl(spec));
        if (reissued && repeatCount > repeatLimit) {
          console.warn('[StageWebRuntime] repeated request storm for ' +
            (request.source.bookSourceName || '') + ' x' + repeatCount + ', ' + this.describeState());
          throw new Error('书源脚本网络请求次数过多');
        }
        if (requestCount > distinctLimit) {
          console.warn('[StageWebRuntime] request ceiling exceeded for ' +
            (request.source.bookSourceName || '') + ', ' + this.describeState());
          throw new Error('书源脚本网络请求次数过多');
        }
        journal.markRequestStarted(`${BookSourceHostActionKind.HTTP_REQUEST}\n${spec}`);
        const fetchStartedAt = Date.now();
        // 调用方给了二进制抓取器时优先用它：朗读合成要保留音频字节，文本抓取会把二进制读坏。
        let binaryResponse: HttpBinaryResponse | null = null;
        if (request.binaryFetcher) {
          binaryResponse = await request.binaryFetcher(spec);
        }
        let response: HttpResponse;
        if (binaryResponse) {
          const asText: HttpResponse = {
            url: binaryResponse.url || spec,
            statusCode: binaryResponse.statusCode,
            headers: binaryResponse.headers || {},
            body: this.decodeUtf8Bytes(binaryResponse.data),
            success: binaryResponse.success,
            error: binaryResponse.error
          };
          response = asText;
        } else {
          response = await this.fetch(request, spec, step.pendingHeaders);
        }
        if (binaryResponse && binaryResponse.data) {
          binaryBodies[spec] = binaryResponse.data;
        }
        console.info('[StageWebRuntime] fetch done in ' + (Date.now() - fetchStartedAt) + 'ms' +
          ' status=' + response.statusCode + (response.success ? '' : ' err=' + (response.error || '').slice(0, 60)));
        this.ensureNotCancelled(request);
        if (!response.success && response.statusCode === 0) {
          // Rhino raises inside java.ajax so the source script's own try/catch can absorb a dead
          // optional endpoint. The replay host cannot throw into the script; recording the
          // failure as the response body gives the script the same chance to recover instead of
          // killing the whole stage (e.g. paragraph-comment servers that are simply offline).
          console.warn('[StageWebRuntime] request failed, recording error body: ' +
            (response.error || 'network error'));
          journal.recordResponse(spec,
            JSON.stringify({ code: 599, message: this.humanizeNetworkError(response.error) }));
          continue;
        }
        // A UTF-8 BOM is transport metadata, not part of the JavaScript-facing response body.
        // Some imported source helpers feed java.ajax() directly into JSON.parse(), where ArkWeb
        // does not consistently discard U+FEFF. Normalize it once at the native bridge boundary.
        const responseBody = (response.body || '').replace(/^\uFEFF/, '');
        lastResponseBody = responseBody;
        // A content rule that hides its failures behind a fallback selector would otherwise leave no
        // trace of *why* nothing was extracted. Record the server's own message in the debug log.
        if (request.debugContext && request.stage === SourceRuntimeStage.CONTENT) {
          const apiMessage = this.responseMessage(responseBody);
          if (apiMessage) request.debugContext.addLog('warn', `接口返回：${apiMessage}`);
        }
        // ArkTS/ArkWeb exchange response bodies as UTF-16 strings. Count their in-memory
        // footprint instead of only character count so the cumulative guard remains useful.
        totalResponseBytes += responseBody.length * 2;
        const responseLimit = Math.max(64 * 1024,
          Math.min(request.maxResponseBytes || 8 * 1024 * 1024, 8 * 1024 * 1024));
        const totalLimit = Math.max(responseLimit,
          Math.min(request.maxTotalResponseBytes || 16 * 1024 * 1024, 16 * 1024 * 1024));
        if (totalResponseBytes > totalLimit) {
          throw new Error('书源脚本累计响应过大');
        }
        journal.recordResponse(step.pendingAjax, responseBody);
        journal.recordResponseHeaders(step.pendingAjax, response.headers);
        this.captureResponseCookies(cookies, step.pendingAjax, response.url || '', response.headers,
          request.source.bookSourceUrl);
        continue;
      }
      if (step.pendingStringRules && step.pendingStringRules !== '[]') {
        this.resolvePendingStringRules(request, step.pendingStringRules, stringResults);
        continue;
      }
      if (step.errorMessage) throw new Error(this.smallApiError(lastResponseBody) || step.errorMessage);
      // The bridge evaluates `text(evaluated) || text(globalThis.result)`, so an empty script
      // result silently becomes the rule's *input* content. For a content rule that is the chapter
      // page itself: the reader then shows the page navigation instead of the article, and a failed
      // java.ajax() looks like "the script fetched the wrong page". Surface the real reason instead
      // of returning the input page, and always leave a warning for the other stages.
      if (step.inputFallbackUsed) {
        const fallbackReason = this.responseMessage(lastResponseBody) ||
          '脚本未返回内容，已放弃把输入内容当作规则结果';
        if (request.debugContext) request.debugContext.addLog('warn', fallbackReason);
        if (request.stage === SourceRuntimeStage.CONTENT) throw new Error(fallbackReason);
      }
      // A pass that requests async work is speculative: java.ajax()/cookie/crypto return a
      // placeholder and the complete script is evaluated again after the result arrives. Commit
      // script cache/runtime state only after a pass finishes, otherwise a placeholder can poison
      // the next evaluation (for example, caching an empty paragraph-comment summary).
      cacheState = this.storeCache(sourceKey, nextCacheState, cacheState);
      const persistedBeforeSave = persistence ? await persistence.getBookSource(request.source.bookSourceUrl) : null;
      if (persistedBeforeSave) {
        // A stage task may run for seconds while the login page logs out or logs in again. Write
        // back only what this script itself changed; everything else keeps the latest saved value,
        // so a task that started with the old token cannot overwrite the new one when it finishes.
        const scriptVariable = request.source.variable || '';
        const scriptLoginHeader = request.source.loginHeader || '';
        request.source.variable = scriptVariable !== variableAtStart ?
          scriptVariable : (persistedBeforeSave.variable || '');
        request.source.loginHeader = scriptLoginHeader !== loginHeaderAtStart ?
          scriptLoginHeader : (persistedBeforeSave.loginHeader || '');
        request.source.loginInfo = this.mergeRuntimeState(
          persistedBeforeSave.loginInfo || request.source.loginInfo || '',
          step.javaState, step.sourceState);
      }
      if (persistence) {
        await persistence.updateBookSourceLoginRuntime(request.source.bookSourceUrl,
          request.source.variable || '', request.source.loginHeader || '', request.source.loginInfo || '');
      }
      // 脚本最后解析出响应体的 spec 就是它真正采用的响应；重发过就用重发那一份的字节，
      // 没重发（lastResponseSpec 等于 seedSpec）则留空，调用方沿用自己拿到的 seed 字节。
      const finalSpec = step.lastResponseSpec || request.seedSpec || '';
      step.binarySpec = finalSpec;
      const finalBytes = binaryBodies[finalSpec];
      if (finalBytes) step.binaryBody = finalBytes;
      return step;
    }
    throw new Error('书源脚本执行步骤过多');
  }

  /**
   * Hands the batches one pass emitted through java.emitSearch() to the caller. Every replay runs the script from the
   * top with the same fixed clock and random seed, so the batches before a pass's first pending host action are the
   * same every time and only the ones past `delivered` are new. A batch emitted after a pending action was computed
   * from a placeholder response and is skipped: the replay that has the real response emits it again, this time
   * before any pending action.
   */
  private deliverSearchBatches(callback: (text: string) => void, encoded: string, delivered: number): number {
    let batches: Record<string, Object>[] = [];
    try {
      const parsed = JSON.parse(encoded) as Object;
      if (Array.isArray(parsed)) batches = parsed as Record<string, Object>[];
    } catch (_) {
      return delivered;
    }
    let settled = 0;
    for (const batch of batches) {
      if (!batch || batch['speculative'] === true) break;
      settled++;
    }
    for (; delivered < settled; delivered++) {
      try {
        callback(String(batches[delivered]['text'] || ''));
      } catch (e) {
        console.warn('[StageWebRuntime] partial search result callback failed:', e);
      }
    }
    return delivered;
  }

  private smallApiError(body: string): string {
    const value = (body || '').trim();
    if (!value || value.length > 4096 || !value.startsWith('{')) return '';
    try {
      const root = JSON.parse(value) as Record<string, Object>;
      if (!root || typeof root !== 'object' || Array.isArray(root)) return '';
      const success = root['success'];
      const code = String(root['code'] === undefined ? root['status'] || '' : root['code']);
      if (success === true || code === '0' || code === '200') return '';
      for (const key of ['error', 'message', 'msg', 'detail']) {
        const message = String(root[key] || '').trim();
        if (message && !/^(?:ok|success|成功)$/i.test(message)) return message;
      }
      return '';
    } catch (_) {
      return '';
    }
  }

  /**
   * Evaluate `java.getString()` / `java.getStringList()` rules requested by the ArkWeb bridge.
   * The bridge collects the distinct rules of a pass and returns a placeholder; the native rule
   * engine then produces the values and the script is replayed. Results are keyed by shape+rule so
   * the same rule/text and rule/list pair resolve once per stage execution.
   */
  private resolvePendingStringRules(request: StageWebRuntimeRequest, raw: string,
    stringResults: Record<string, string>): void {
    let items: Object[] = [];
    try {
      const parsed = JSON.parse(raw || '[]') as Object;
      if (Array.isArray(parsed)) items = parsed as Object[];
    } catch (_) {
      items = [];
    }
    if (items.length === 0) return;
    // The bridge evaluates java.getString() against S.contextContent || S.content; mirror that
    // exactly so host-resolved rules see the same document as JSON path lookups.
    const content = request.contextContent && request.contextContent !== request.content ?
      request.contextContent : request.content;
    const analyzer = new AnalyzeRule(content || '', request.baseUrl || '',
      this.buildStringRuleContext(request)).setNoticeScope(request.stage, request.source.bookSourceName);
    // 上游 `AnalyzeRule.setRedirectUrl(res.url)`：脚本里的 java.getString(rule, true) 按最终地址绝对化。
    if (request.redirectUrl) analyzer.setRedirectUrl(request.redirectUrl);
    for (const item of items) {
      if (!item || typeof item !== 'object' || Array.isArray(item)) continue;
      const record = item as Record<string, Object>;
      const rule = String(record['rule'] || '');
      if (!rule) continue;
      const asList = String(record['list']) === 'true';
      const key = `${asList ? 'L' : 'S'}:${rule}`;
      if (Object.prototype.hasOwnProperty.call(stringResults, key)) continue;
      try {
        stringResults[key] = asList ? JSON.stringify(analyzer.getStringList(rule)) :
          analyzer.getString(rule);
      } catch (_) {
        stringResults[key] = asList ? '[]' : '';
      }
    }
  }

  private buildStringRuleContext(request: StageWebRuntimeRequest): RuleContext {
    const ctx = new RuleContext();
    const source = request.source;
    ctx.put('source.bookSourceUrl', source.bookSourceUrl || '');
    ctx.put('bookSourceUrl', source.bookSourceUrl || '');
    ctx.put('source.bookSourceName', source.bookSourceName || '');
    ctx.put('bookSourceName', source.bookSourceName || '');
    ctx.put('source.jsLib', source.jsLib || '');
    ctx.put('jsLib', source.jsLib || '');
    ctx.put('source.variable', source.variable || '');
    if (request.book) {
      ctx.put('book.name', request.book.name || '');
      ctx.put('book.author', request.book.author || '');
      ctx.put('book.bookUrl', request.book.bookUrl || '');
    }
    if (request.chapter) {
      ctx.put('chapter.title', request.chapter.title || '');
      ctx.put('chapter.url', request.chapter.url || '');
      ctx.put('chapterTitle', request.chapter.title || '');
    }
    return ctx;
  }

  /**
   * Extract a server-provided failure message. Unlike smallApiError() this must not assume the
   * `code === 0` success convention: it is only called after the script already produced nothing,
   * so any message field is a better diagnostic than a generic placeholder.
   */
  private responseMessage(body: string): string {
    const value = (body || '').trim();
    if (!value || value.length > 4096 || !value.startsWith('{')) return '';
    try {
      const root = JSON.parse(value) as Record<string, Object>;
      if (!root || typeof root !== 'object' || Array.isArray(root)) return '';
      for (const key of ['error', 'message', 'msg', 'detail']) {
        const message = String(root[key] || '').trim();
        if (message && !/^(?:ok|success|成功|获取成功)$/i.test(message)) return message;
      }
    } catch (_) {
    }
    return '';
  }

  private async fetch(request: StageWebRuntimeRequest, requestUrl: string,
    runtimeHeadersRaw: string = '{}'): Promise<HttpResponse> {
    const timeout = Math.max(3000, Math.min(request.networkTimeoutMs || 20000, 30000));
    const responseLimit = Math.max(64 * 1024,
      Math.min(request.maxResponseBytes || 8 * 1024 * 1024, 8 * 1024 * 1024));
    const client = new HttpClient(timeout);
    this.activeHttpClient = client;
    try {
      let runtimeHeaders: Record<string, string> = {};
      try {
        const parsed = JSON.parse(runtimeHeadersRaw || '{}') as Record<string, Object>;
        if (parsed && typeof parsed === 'object' && !Array.isArray(parsed)) {
          for (const key of Object.keys(parsed)) {
            const name = String(key || '').trim();
            const value = parsed[key];
            if (name && value !== undefined && value !== null && typeof value !== 'object') {
              runtimeHeaders[name] = String(value);
            }
          }
        }
      } catch (_) {
      }
      return await new AnalyzeUrl(request.source, client, runtimeHeaders)
        .useScriptResolvedHeaders()
        .setNoTimeoutRetry(true)
        .fetch(requestUrl, responseLimit, request.debugContext);
    } finally {
      if (this.activeHttpClient === client) this.activeHttpClient = null;
    }
  }

  private captureResponseCookies(target: Record<string, string>, requestSpec: string,
    responseUrl: string, responseHeaders: Record<string, string>, sourceUrl: string): void {
    const urls: string[] = [];
    const requestUrl = this.requestUrlFromSpec(requestSpec);
    for (const value of [requestUrl, responseUrl]) {
      const clean = (value || '').trim();
      if (!clean || !/^https?:\/\//i.test(clean) || urls.includes(clean)) continue;
      urls.push(clean);
      const origin = clean.match(/^(https?:\/\/[^/?#]+)/i);
      if (origin && origin[1] && !urls.includes(origin[1])) urls.push(origin[1]);
    }
    let setCookie = '';
    for (const key of Object.keys(responseHeaders || {})) {
      if (key.toLowerCase() === 'set-cookie') {
        setCookie = String(responseHeaders[key] || '');
        break;
      }
    }
    for (const url of urls) target[url] = setCookie || CookieStore.forSource(sourceUrl).getCookie(url);
  }

  private requestUrlFromSpec(spec: string): string {
    const value = (spec || '').trim();
    const optionAt = value.indexOf(',{');
    return optionAt > 0 ? value.substring(0, optionAt).trim() : value;
  }

  private ensureNotCancelled(request: StageWebRuntimeRequest): void {
    if (request.ownerId && this.cancelledOwners.has(request.ownerId)) {
      throw new Error('书源脚本任务已取消');
    }
  }

  private async runJavaScript(script: string, sourceUrl: string, timingId: number): Promise<string> {
    if (SourceEngineHost.scriptExecutor()) return SourceEngineHost.evaluate(script, sourceUrl, timingId);
    let controller = this.findReadyController();
    // A routed detail page can mount its hidden Web host while the Index host is still alive.
    // During onControllerAttached -> onPageBegin -> onPageEnd, `this.controller` temporarily
    // points at an unready controller although another attached controller is usable. Also, the
    // database refresh at the start of a task gives that lifecycle race a chance to happen after
    // the queue has already accepted the task. Resolve a ready attached controller at the actual
    // execution point and wait for remount/recycle recovery when none is ready.
    if (!controller) {
      const available = await this.waitUntilAvailable(5000);
      if (available) controller = this.findReadyController();
    }
    if (!controller) {
      console.warn('[StageWebRuntime] unavailable after wait, ' + this.describeState());
      throw new Error('书源脚本运行环境未就绪');
    }
    return this.runJavaScriptOnController(controller, script);
  }

  private runJavaScriptOnController(controller: webview.WebviewController, script: string): Promise<string> {
    return new Promise<string>((resolve, reject) => {
      let completed = false;
      const timer = setTimeout(() => {
        if (completed) return;
        completed = true;
        this.quarantineController(controller, '书源脚本引擎响应超时');
        reject(new Error('书源脚本引擎响应超时'));
      }, 20000);
      controller.runJavaScript(script)
        .then((value: string): void => {
          if (completed) return;
          completed = true;
          clearTimeout(timer);
          resolve(value);
        })
        .catch((error: Error): void => {
          if (completed) return;
          completed = true;
          clearTimeout(timer);
          reject(error);
        });
    });
  }

  private findReadyController(): webview.WebviewController | null {
    if (this.controller && this.readyControllers.has(this.controller)) return this.controller;
    for (let index = this.controllers.length - 1; index >= 0; index--) {
      const candidate = this.controllers[index];
      if (this.readyControllers.has(candidate)) return candidate;
    }
    return null;
  }

  /** A timed-out renderer must not receive the next queued script. Rebuild the hidden Web host first. */
  private quarantineController(controller: webview.WebviewController, reason: string): void {
    console.warn('[StageWebRuntime] quarantine: ' + reason + ', ' + this.describeState());
    this.readyControllers.delete(controller);
    this.controllers = this.controllers.filter((item: webview.WebviewController): boolean => item !== controller);
    if (this.controller === controller) {
      this.controller = this.controllers.length > 0 ? this.controllers[this.controllers.length - 1] : null;
      this.ready = !!this.controller && this.readyControllers.has(this.controller);
    }
    if (this.ready || this.resetRequested || !this.resetHandler ||
      this.resetHandlerController !== controller) return;
    this.resetRequested = true;
    console.warn('[StageWebRuntime] reset requested:', reason);
    this.resetHandler();
  }

  private maybeRecycleController(): boolean {
    if (this.completedTaskCount < BookSourceStageWebRuntime.RECYCLE_TASK_INTERVAL ||
      this.resetRequested || !this.controller || !this.resetHandler ||
      this.resetHandlerController !== this.controller) {
      return false;
    }
    const controller = this.controller;
    const handler = this.resetHandler;
    this.readyControllers.delete(controller);
    this.controllers = this.controllers.filter((item: webview.WebviewController): boolean => item !== controller);
    this.controller = this.controllers.length > 0 ? this.controllers[this.controllers.length - 1] : null;
    this.ready = !!this.controller && this.readyControllers.has(this.controller);
    this.resetRequested = true;
    this.completedTaskCount = 0;
    console.info('[StageWebRuntime] recycle requested after task budget');
    handler();
    return true;
  }

  private estimateRequestBytes(request: StageWebRuntimeRequest): number {
    let total = this.utf16Bytes(request.content);
    if (request.contextContent && request.contextContent !== request.content) {
      total += this.utf16Bytes(request.contextContent);
    }
    total += this.utf16Bytes(request.code);
    total += this.utf16Bytes(request.source.jsLib);
    total += this.utf16Bytes(request.source.header);
    total += this.utf16Bytes(request.source.loginHeader);
    total += this.utf16Bytes(request.source.loginInfo);
    total += this.utf16Bytes(request.source.variable);
    try {
      total += this.utf16Bytes(JSON.stringify(request.variables || {}));
    } catch (_) {}
    return total;
  }

  private utf16Bytes(value: string): number {
    return (value || '').length * 2;
  }

  /**
   * Commits only what this pass changed relative to `before` onto the latest stored cache. Serially this equals
   * storing `rawState`; with parallel host workers it keeps another task's writes to unrelated keys.
   */
  private storeCache(sourceKey: string, rawState: Record<string, string>,
    before: Record<string, string>): Record<string, string> {
    const merged: Record<string, string> = { ...(this.caches[sourceKey] || {}) };
    for (const key of new Set<string>([...Object.keys(before), ...Object.keys(rawState)])) {
      if (before[key] === rawState[key]) continue;
      if (Object.prototype.hasOwnProperty.call(rawState, key)) {
        merged[key] = rawState[key];
      } else {
        delete merged[key];
      }
    }
    rawState = merged;
    const state: Record<string, string> = {};
    const keys = Object.keys(rawState || {});
    const selectedKeys: string[] = [];
    let bytes = 0;
    for (let i = keys.length - 1; i >= 0 &&
      selectedKeys.length < BookSourceStageWebRuntime.MAX_CACHE_ENTRIES_PER_SOURCE; i--) {
      const key = keys[i];
      const value = String(rawState[key] || '');
      const entryBytes = this.utf16Bytes(key) + this.utf16Bytes(value);
      if (entryBytes > BookSourceStageWebRuntime.MAX_CACHE_BYTES_PER_SOURCE ||
        bytes + entryBytes > BookSourceStageWebRuntime.MAX_CACHE_BYTES_PER_SOURCE) {
        continue;
      }
      selectedKeys.unshift(key);
      bytes += entryBytes;
    }
    for (const key of selectedKeys) state[key] = String(rawState[key] || '');
    this.caches[sourceKey] = state;
    this.cacheTouchedAt[sourceKey] = Date.now();
    this.pruneCaches();
    return this.caches[sourceKey] || {};
  }

  private pruneCaches(): void {
    const sourceKeys = Object.keys(this.caches);
    sourceKeys.sort((left: string, right: string): number =>
      (this.cacheTouchedAt[left] || 0) - (this.cacheTouchedAt[right] || 0));
    let totalBytes = 0;
    const sizes: Record<string, number> = {};
    for (const sourceKey of sourceKeys) {
      let sourceBytes = 0;
      const state = this.caches[sourceKey] || {};
      for (const key of Object.keys(state)) {
        sourceBytes += this.utf16Bytes(key) + this.utf16Bytes(String(state[key] || ''));
      }
      sizes[sourceKey] = sourceBytes;
      totalBytes += sourceBytes;
    }
    while (sourceKeys.length > BookSourceStageWebRuntime.MAX_CACHE_SOURCES ||
      totalBytes > BookSourceStageWebRuntime.MAX_CACHE_BYTES_TOTAL) {
      const oldest = sourceKeys.shift();
      if (!oldest) break;
      totalBytes = Math.max(0, totalBytes - (sizes[oldest] || 0));
      delete this.caches[oldest];
      delete this.cacheTouchedAt[oldest];
    }
  }

  /**
   * Normalizes the stage code and, when it may rely on Rhino's script value, wraps its expression
   * statements once per distinct script (parsed inside the Web host, then cached). A parse failure
   * keeps the original code; a host failure is not cached so the next run can try again.
   */
  private async prepareStageCode(request: StageWebRuntimeRequest): Promise<string> {
    const code = this.normalizeScript(request.code || '');
    if (!request.rhinoCompletion || !StageScriptCompletion.isCandidate(code)) return code;
    const cached = StageScriptCompletion.cached(code);
    if (cached !== undefined) return cached;
    let prepared = code;
    try {
      const raw = await this.runJavaScript(StageScriptCompletion.locateScript(code),
        request.source.bookSourceUrl, SourceEngineHost.id(request.source));
      prepared = StageScriptCompletion.instrument(code, raw);
    } catch (error) {
      console.warn('[StageWebRuntime] script value preparation failed, using original code: ' +
        (error instanceof Error ? error.message : String(error)));
      return code;
    }
    this.ensureNotCancelled(request);
    StageScriptCompletion.remember(code, prepared);
    return prepared;
  }

  private buildScript(request: StageWebRuntimeRequest, stageCode: string, responses: Record<string, string>,
    stringResults: Record<string, string>, cookies: Record<string, string>,
    cacheState: Record<string, string>, fixedNow: number, randomSeed: number,
    responseHeaders: Record<string, string> = {}): string {
    const bookVariables = this.parseRecord(request.book ? request.book.variable : '');
    const chapterVariables = this.parseRecord(request.chapter ? request.chapter.variable : '');
    // 逐 item 章节：目录批在同一个脚本里逐条切章节（上游 BookChapterList.kt:232-271），
    // 每条章节的变量与状态都要能各自被 java.put 写入并各自带回。
    const chapterVariablesList: string[] = [];
    const chapterStateList: Object[] = [];
    for (let index = 0; index < request.chapters.length; index++) {
      const itemChapter = request.chapters[index];
      chapterVariablesList.push(itemChapter ? (itemChapter.variable || '') : '');
      chapterStateList.push(itemChapter ? {
        url: itemChapter.url, title: itemChapter.title, bookUrl: itemChapter.bookUrl,
        index: itemChapter.index, isVip: itemChapter.isVip, isPay: itemChapter.isPay,
        resourceUrl: itemChapter.resourceUrl, tag: itemChapter.tag
      } : {});
    }
    const loginInfo = this.parseLoginInfo(request.source.loginInfo || '');
    const javaState = this.parseRuntimeJavaState(request.source.loginInfo || '');
    const sourceState = this.parseRuntimeObjectState(request.source.loginInfo || '', 'source');
    const contextContent = request.contextContent && request.contextContent !== request.content ?
      request.contextContent : '';
    const state = JSON.stringify({
      sourceUrl: request.source.bookSourceUrl || '',
      sourceName: request.source.bookSourceName || '',
      sourceHeader: request.source.header || '',
      sourceLoginHeader: request.source.loginHeader || '',
      sourceLoginUrl: request.source.loginUrl || '',
      variable: request.source.variable || '',
      content: request.content || '',
      contextContent: contextContent,
      baseUrl: request.baseUrl || request.source.bookSourceUrl || '',
      variables: request.variables || {},
        bookVariables: bookVariables,
        chapterVariables: chapterVariables,
        chapterVariablesList: chapterVariablesList,
        chapterStateList: chapterStateList,
        // 上游 java.put/get 的优先级链是 chapter → book → ruleData → source
        // （AnalyzeRule.kt:801-827）。注入脚本必须知道这两层是否存在，才能把写入落到正确的层，
        // 否则七猫 ruleBookInfo.name 的 @put:{"bid":…} 会掉进无主的 javaData，正文阶段读不到。
        bookPresent: !!request.book,
        // 逐条章节也意味着存在章节层（目录批 chapters 非空但共用 chapter 为 null）。
        chapterPresent: !!request.chapter || request.chapters.length > 0,
        bookType: request.book ? request.book.type : 0,
        bookState: request.book ? {
          bookUrl: request.book.bookUrl, tocUrl: request.book.tocUrl, origin: request.book.origin,
          originName: request.book.originName, name: request.book.name, author: request.book.author,
          kind: request.book.kind, coverUrl: request.book.coverUrl, intro: request.book.intro,
          totalChapterNum: request.book.totalChapterNum, durChapterTitle: request.book.durChapterTitle,
          durChapterIndex: request.book.durChapterIndex, durChapterPos: request.book.durChapterPos,
          order: request.book.order, originOrder: request.book.originOrder,
          imageStyle: request.book.getImageStyle()
        } : {},
        chapterTitle: request.chapter ? request.chapter.title : '',
        chapterImgUrl: request.chapter ? this.variableValue(request.chapter.variable, 'imgUrl') : '',
        chapterState: request.chapter ? {
          url: request.chapter.url, title: request.chapter.title, bookUrl: request.chapter.bookUrl,
          index: request.chapter.index, isVip: request.chapter.isVip, isPay: request.chapter.isPay,
          resourceUrl: request.chapter.resourceUrl, tag: request.chapter.tag
        } : {},
      responses: responses || {},
      responseHeaders: responseHeaders || {},
      stringResults: stringResults || {},
      cookies: cookies || {},
      cache: cacheState || {},
      fixedNow: fixedNow,
      randomSeed: randomSeed,
      loginInfo: loginInfo,
      javaState: javaState,
      sourceState: sourceState,
      // 上游 `evalJS` 的 rssArticle 绑定（AnalyzeRule.kt:843）：RSS 规则脚本读当前文章字段。
      rssArticle: request.rssArticle || '',
      readerActionMode: request.readerActionMode,
      seedSpec: request.seedSpec || ''
    });
    const library = this.normalizeScript(request.source.jsLib || '');
    const exposeFunctions = this.functionExposeScript(library);
    const code = `${library}\n${exposeFunctions}\n${stageCode}\n//# sourceURL=book-source-stage.js`;
    const stateBase64 = this.encodeBase64(state);
    const codeBase64 = this.encodeBase64(code);
    return `(function(){` +
      // 【base64 → UTF-8 解码】原来写成 decodeURIComponent(escape(atob(v)))，这条路对中文是断的：
      // escape() 把非 Latin-1 字符转成 %u798F 形式，而 decodeURIComponent 不认 %uXXXX，会抛 URIError；
      // catch 退回 atob(v) 得到的是「每个 UTF-8 字节一个字符」的乱码串，JSON.parse 随即抛
      // SyntaxError: Invalid or unexpected token。由于 state 里必然带书源名/书名/正文等中文，
      // 这条路径会让所有中文书源的 stage 脚本整体失效（@js: URL 规则求值全部失败）。
      // 改为标准的 base64 → 字节 → UTF-8 解码，与下方 b64d() 同一写法。
      `function dec(v){try{const s=atob(String(v??''));const a=[];for(let i=0;i<s.length;i++)a.push(s.charCodeAt(i)&255);` +
      `return new TextDecoder().decode(new Uint8Array(a));}catch(e){return '';}}` +
      `const S=JSON.parse(dec('${stateBase64}'));let pending='',lastSpec=String(S.seedSpec||''),pendingHeaders='{}',pendingCookie='',pendingCrypto='',pendingStringRules=[],url='',browserHtml='',toast='',error='',logs=[],refreshExploreRequested=false,refreshBookInfoRequested=false,refreshBookTocRequested=false,refreshContentRequested=false,searchBatches=[],pendingClipboard='',openName='',openUrl='',openTitle='',openOrigin='',pendingOpenUrl='',pendingVerification='';` +
      `const cookieOps=[];const sourceData=Object.assign({},S.sourceState||{});` +
      `const cacheData=Object.assign({},S.cache||{});` +
      `const infoMap=Object.create(null);` +
      `Object.defineProperty(infoMap,'get',{enumerable:false,value:function(k){return this[String(k??'')]??'';}});` +
      `Object.defineProperty(infoMap,'put',{enumerable:false,value:function(k,v){this[String(k??'')]=v;return v;}});` +
      `Object.defineProperty(infoMap,'save',{enumerable:false,value:function(){return true;}});` +
      `var getResponseSeq=0;const javaData=Object.assign({},S.javaState||{});const loginMap=Object.assign({},S.loginInfo||{});` +
      `Object.defineProperty(loginMap,'get',{enumerable:false,value:function(k){return this[k]??'';}});` +
      `Object.defineProperty(loginMap,'put',{enumerable:false,value:function(k,v){this[k]=v;return v;}});` +
      `const bookData=Object.assign({},S.bookVariables||{});` +
      // 目录批逐条切章节：chapterDataList 存每条的章节变量，chapterStateList 存每条的章节状态。
      // java.__setChapterIndex(i) 在每条 item 求值前把当前章节切到第 i 条，等价于上游
      // BookChapterList.kt:232-271 在同一个 AnalyzeRule 上逐条 setChapter(bookChapter)。
      `const chapterDataList=(Array.isArray(S.chapterVariablesList)&&S.chapterVariablesList.length)?` +
      `S.chapterVariablesList.map(function(v){try{return JSON.parse(String(v||'{}'));}catch(e){return {};}}):null;` +
      `const chapterStateList=Array.isArray(S.chapterStateList)?S.chapterStateList:null;` +
      `let chapterData=chapterDataList?chapterDataList[0]||{}:Object.assign({},S.chapterVariables||{});` +
      `const NativeDate=globalThis.Date;const FixedDate=function(){const a=Array.from(arguments);` +
      `if(new.target)return Reflect.construct(NativeDate,a.length?a:[S.fixedNow]);return new NativeDate(S.fixedNow).toString();};` +
      `FixedDate.now=function(){return S.fixedNow;};FixedDate.parse=NativeDate.parse;FixedDate.UTC=NativeDate.UTC;` +
      `FixedDate.prototype=NativeDate.prototype;const Date=FixedDate;let randomState=(Number(S.randomSeed)||1)>>>0;` +
      `const Math=Object.create(globalThis.Math);Math.random=function(){randomState=(randomState*1664525+1013904223)>>>0;` +
      `return randomState/4294967296;};` +
      `const previousNames=Array.isArray(globalThis.__legadoHarmonyStageExposedNames)?` +
      `globalThis.__legadoHarmonyStageExposedNames:[];for(const oldName of previousNames){` +
      `try{delete globalThis[oldName];}catch(e){globalThis[oldName]=undefined;}}` +
      `globalThis.__legadoHarmonyStageExposedNames=[];` +
      // 纯 JS 摘要与对称加密（见 StageCryptoSource.ts 的注释）：必须在脚本内同步完成，
      // 不能走宿主 cryptoOp 桥 —— 宿主桥每次调用都要重放整个脚本，上限 20 轮，
      // 书源 jsLib 里逐行算 md5 / 逐段解密动辄上百次调用，必然打爆。
      STAGE_CRYPTO_SOURCE +
      // org.jsoup 桥（见 StageJsoupSource.ts 的注释）：41 个书源用 Jsoup.parse 解析 HTML。
      // ArkWeb 有完整 DOM，所以用 DOMParser 建树 + 原生选择器，不自己写 CSS 引擎。
      STAGE_JSOUP_SOURCE +
      `function digestHex(alg,data){return __legadoCryptoFacade.digestHex(alg,data);}` +
      `function digestBytes(alg,data){return __legadoCryptoFacade.toBytes(hexToBytes(__legadoCryptoFacade.digestHex(alg,data)));}` +
      `function bytes(v){if(v instanceof Uint8Array)return Array.from(v);if(Array.isArray(v))return v;` +
      `return Array.from(new TextEncoder().encode(String(v??'')));}` +
      `function b64e(v){try{let s='';for(const x of bytes(v))s+=String.fromCharCode(Number(x)&255);return btoa(s);}catch(e){return '';}}` +
      `function b64d(v){try{const s=atob(String(v??''));const a=[];for(let i=0;i<s.length;i++)a.push(s.charCodeAt(i)&255);` +
      `return new TextDecoder().decode(new Uint8Array(a));}catch(e){return '';}}` +
      `function hexD(v){try{v=String(v??'').replace(/\\s+/g,'');const a=[];for(let i=0;i<v.length;i+=2)` +
      `a.push(parseInt(v.substring(i,i+2),16));return new TextDecoder().decode(new Uint8Array(a));}catch(e){return '';}}` +
      `function hexE(v){return bytes(v).map(function(x){return Number(x).toString(16).padStart(2,'0');}).join('');}` +
      `function b64bytes(v){try{const s=atob(String(v??''));const a=[];for(let i=0;i<s.length;i++)a.push(s.charCodeAt(i)&255);` +
      `return a;}catch(e){return [];}}` +
      // 对称加密同样在脚本内同步执行（理由见上方 STAGE_CRYPTO_SOURCE 的注释）。
      // 仅 RSA 这类系统框架才有能力的算法仍走 cryptoOp。
      `function symmetricCrypto(t,k,iv){return {` +
      `encrypt:function(v){return __legadoCryptoFacade.symmetricCryptoImpl(t,k,iv,'encrypt',v);},` +
      `encryptStr:function(v){return __legadoCryptoFacade.symmetricCryptoImpl(t,k,iv,'encryptStr',v);},` +
      `encryptBase64:function(v){return __legadoCryptoFacade.symmetricCryptoImpl(t,k,iv,'encryptBase64',v);},` +
      `encryptHex:function(v){return __legadoCryptoFacade.symmetricCryptoImpl(t,k,iv,'encryptHex',v);},` +
      `decrypt:function(v){return __legadoCryptoFacade.symmetricCryptoImpl(t,k,iv,'decrypt',v);},` +
      `decryptStr:function(v){return __legadoCryptoFacade.symmetricCryptoImpl(t,k,iv,'decryptStr',v);}};}` +
      `function cryptoOp(transformation,key,iv,method,data){const request=JSON.stringify({` +
      `transformation:String(transformation??''),key:Array.isArray(key)?key:String(key??''),` +
      `iv:Array.isArray(iv)?iv:String(iv??''),method:method,data:Array.isArray(data)?data:String(data??'')});` +
      `const responseKey='crypto:'+request;if(Object.prototype.hasOwnProperty.call(S.responses,responseKey)){` +
      `let response;try{response=JSON.parse(S.responses[responseKey]);}catch(e){throw new Error('加密桥接返回异常');}` +
      `if(!response||response.success!==true)throw new Error(response&&response.error?response.error:'加密桥接失败');` +
      `return response.value;}if(!pendingCrypto)pendingCrypto=request;return method.indexOf('Str')>=0||` +
      `method.indexOf('Base64')>=0||method.indexOf('Hex')>=0?'':[];}` +
      `let contextValue=S.contextContent||S.content;function pathValue(path){try{let value=typeof contextValue==='string'?JSON.parse(contextValue):contextValue;` +
      `const parts=String(path??'').replace(/^\\$\\.?/,'').split('.').filter(Boolean);for(const p of parts){` +
      `if(value===null||value===undefined)return '';value=value[p];}return value===null||value===undefined?'':value;}catch(e){return '';}}` +
      `function ruleResultValue(k,list){k=String(k??'');const store=S.stringResults||{};const key=(list?'L:':'S:')+k;` +
      `if(Object.prototype.hasOwnProperty.call(store,key)){const raw=store[key]??'';if(!list)return raw;` +
      `try{const parsed=JSON.parse(raw);return Array.isArray(parsed)?parsed:(raw===''?[]:[raw]);}catch(e){return [];}}` +
      `const direct=pathValue(k);if(direct!==''&&direct!==null&&direct!==undefined){` +
      `if(list)return Array.isArray(direct)?direct:[direct];return typeof direct==='string'?direct:JSON.stringify(direct);}` +
      `if(!pendingStringRules.some(function(r){return r.rule===k&&r.list===list;}))pendingStringRules.push({rule:k,list:list});` +
      `return list?[]:'';}` +
      `function decodeEntities(v){return String(v??'').replace(/&(nbsp|lt|gt|quot|apos|amp|#39|#x27);/gi,function(_,n){` +
      `n=String(n).toLowerCase();if(n==='nbsp')return ' ';if(n==='lt')return '<';if(n==='gt')return '>';` +
      `if(n==='quot')return String.fromCharCode(34);if(n==='amp')return '&';return String.fromCharCode(39);});}` +
      `function elementText(html){return decodeEntities(String(html??'').replace(/<(script|style)[\\s\\S]*?<\\/(script|style)>/gi,' ')` +
      `.replace(/<[^>]*>/g,' ')).replace(/\\s+/g,' ').trim();}` +
      `function elementOwnText(html){var inner=String(html??'').replace(/^<[^>]*>/,'').replace(/<[^>]*>$/,'');` +
      `return decodeEntities(inner.replace(/<[a-zA-Z][^>]*>[\\s\\S]*?<\\/[a-zA-Z][^>]*>/g,' ').replace(/<[^>]*>/g,' '))` +
      `.replace(/\\s+/g,' ').trim();}` +
      `function elementAttrs(html){var start=String(html??'').match(/^<([a-zA-Z][a-zA-Z0-9_-]*)((?:\\s[^<>]*?)?)\\/?>/);` +
      `var attrs={};if(start&&start[2]){var re=/([A-Za-z_:][-A-Za-z0-9_:.]*)\\s*=\\s*(?:"([^"]*)"|'([^']*)'|([^\\s"'=<>` + "`" + `]+))/g;var m;` +
      `while((m=re.exec(start[2]))!==null){attrs[m[1].toLowerCase()]=m[2]!=null?m[2]:(m[3]!=null?m[3]:(m[4]!=null?m[4]:''));}}return attrs;}` +
      `function elementFromHtml(html){var attrs=elementAttrs(html);` +
      `return {attr:function(n){var v=attrs[String(n??'').toLowerCase()];return v===undefined?'':v;},` +
      `hasAttr:function(n){return attrs[String(n??'').toLowerCase()]!==undefined;},` +
      `text:function(){return elementText(html);},ownText:function(){return elementOwnText(html);},` +
      `html:function(){return html;},toString:function(){return elementText(html);}};}` +
      `function getElementList(k){var list=ruleResultValue(String(k??'')+'@html',true);` +
      `return list.map(function(item){return elementFromHtml(item);});}` +
      `const cookieData=Object.assign({},S.cookies||{});const cookie={getCookie:function(k){k=String(k??'');` +
      `if(Object.prototype.hasOwnProperty.call(cookieData,k))return cookieData[k]??'';if(!pendingCookie)pendingCookie=k;return '';},` +
      `getKey:function(k,n){const v=this.getCookie(k);const m=String(v).match(new RegExp('(?:^|;\\\\s*)'+n+'=([^;]*)'));return m?m[1]:'';},` +
      `setCookie:function(k,v){k=String(k??'');v=String(v??'');cookieData[k]=v;cookieOps.push({operation:'set',url:k,value:v,name:''});return v;},` +
      `replaceCookie:function(k,v){k=String(k??'');v=String(v??'');cookieData[k]=v;cookieOps.push({operation:'replace',url:k,value:v,name:''});return v;},` +
      `removeCookie:function(k,n){k=String(k??'');n=String(n??'');cookieOps.push({operation:'remove',url:k,value:'',name:n});` +
      `cookieData[k]='';return true;}};` +
      `function loginHeaderMap(){if(!S.sourceLoginHeader)return null;let v;try{v=JSON.parse(S.sourceLoginHeader);}catch(e){return null;}` +
      `if(!v||typeof v!=='object'||Array.isArray(v)||Object.keys(v).length===0)return null;for(const k of Object.keys(v)){` +
      `const m=String(v[k]??'').match(/^Bearer\\s+([A-Za-z0-9_-]+)\\.([A-Za-z0-9_-]+)\\./i);if(!m)continue;try{` +
      `let p=m[2].replace(/-/g,'+').replace(/_/g,'/');while(p.length%4)p+='=';const d=JSON.parse(b64d(p)||'{}');` +
      `if(Number(d.exp||0)>0&&Number(d.exp)*1000<=Number(S.fixedNow)+30000)return null;}catch(e){}}return v;}` +
      `const source={key:S.sourceUrl,bookSourceUrl:S.sourceUrl,bookSourceName:S.sourceName,header:S.sourceHeader,loginUrl:S.sourceLoginUrl||'',` +
      `getKey:function(){return S.sourceUrl;},getTag:function(){return S.sourceName;},getSource:function(){return this;},` +
      `getLoginHeader:function(){return S.sourceLoginHeader||'';},` +
      `getLoginHeaderMap:loginHeaderMap,` +
      `putLoginHeader:function(v){S.sourceLoginHeader=typeof v==='string'?v:JSON.stringify(v??'');return S.sourceLoginHeader;},` +
      `removeLoginHeader:function(){S.sourceLoginHeader='';return '';},` +
      `getHeaderMap:function(hasLoginHeader){var map={};` +
      `try{map=headerObject(sourceHeaders());}catch(e){map={};}` +
      `if(hasLoginHeader){try{var lh=loginHeaderMap();if(lh){for(var lk in lh)map[lk]=String(lh[lk]);}}catch(e){}}` +
      `return map;},` +
      `getVariable:function(){return S.variable||'';},setVariable:function(v){S.variable=String(v??'');return S.variable;},` +
      `refreshExplore:function(){refreshExploreRequested=true;return true;},` +
      `get:function(k){return sourceData[String(k??'')]??'';},put:function(k,v){sourceData[String(k??'')]=v;return v;},` +
      `putLoginInfo:function(v){if(typeof v==='string'){try{v=JSON.parse(v);}catch(e){return v;}}` +
      `if(v&&typeof v==='object')Object.assign(loginMap,v);return v;},` +
      `getLoginInfo:function(k){return arguments.length?(loginMap[k]??''):JSON.stringify(loginMap);},` +
      `getLoginInfoMap:function(){return loginMap;},` +
      `login:function(){var raw=String(S.sourceLoginUrl||'');if(!raw.trim())return false;` +
      `var script=raw;if(/^@js:/i.test(raw))script=raw.substring(4);` +
      `else if(/^<js>/i.test(raw))script=raw.substring(4,raw.lastIndexOf('<'));` +
      `if(!script.trim())return false;` +
      `eval(script+"\\nif(typeof login==='function'){login.apply(this);}else{throw new Error('Function login not implements!!!');}");` +
      `return true;}};` +
      `const book=Object.assign({},S.bookState||{});book.type=Number(S.bookType||book.type||0);` +
      `book.getVariable=function(k){return bookData[String(k??'')]??'';};` +
      `book.putVariable=function(k,v){bookData[String(k??'')]=String(v??'');return v;};` +
      `book.setVariable=book.putVariable;book.setUseReplaceRule=function(v){` +
      `if(!this.readConfig||typeof this.readConfig!=='object')this.readConfig={};` +
      `this.readConfig.useReplaceRule=!!v;return !!v;};` +
      `if(!book.readConfig||typeof book.readConfig!=='object')book.readConfig={};` +
      `Object.defineProperty(book,'variable',{configurable:true,get:function(){return JSON.stringify(bookData);},` +
      `set:function(v){let next={};try{next=JSON.parse(String(v||'{}'));}catch(e){}for(const k of Object.keys(bookData))delete bookData[k];` +
      `if(next&&typeof next==='object')Object.assign(bookData,next);}});book.abstract=book.intro||book.abstract||'';` +
      `const chapter=Object.assign({},S.chapterState||{});chapter.title=String(S.chapterTitle||chapter.title||'');` +
      `chapter.imgUrl=String(S.chapterImgUrl||chapter.imgUrl||'');` +
      // 方法用不可枚举属性挂载：__setChapterIndex 切章节时只清数据键，不会把方法一起删掉。
      `Object.defineProperty(chapter,'getVariable',{configurable:true,enumerable:false,` +
      `value:function(k){return chapterData[String(k??'')]??'';}});` +
      `Object.defineProperty(chapter,'putVariable',{configurable:true,enumerable:false,` +
      `value:function(k,v){chapterData[String(k??'')]=String(v??'');return v;}});` +
      `Object.defineProperty(chapter,'setVariable',{configurable:true,enumerable:false,` +
      `value:function(k,v){chapterData[String(k??'')]=String(v??'');return v;}});` +
      `Object.defineProperty(chapter,'update',{configurable:true,enumerable:false,value:function(){return true;}});` +
      `Object.defineProperty(chapter,'variable',{configurable:true,enumerable:false,get:function(){return JSON.stringify(chapterData);},` +
      `set:function(v){let next={};try{next=JSON.parse(String(v||'{}'));}catch(e){}for(const k of Object.keys(chapterData))delete chapterData[k];` +
      `if(next&&typeof next==='object')Object.assign(chapterData,next);}});` +
      // 逐条切章节：目录批在同一个脚本里跑完整个目录，每条 item 求值前切到它自己的章节。
      `function __setChapterIndex(i){if(!chapterDataList)return true;` +
      `const idx=Math.max(0,Math.min(chapterDataList.length-1,Number(i)||0));` +
      `chapterData=chapterDataList[idx]||{};` +
      `for(const k of Object.keys(chapter))delete chapter[k];` +
      `const st=(chapterStateList&&chapterStateList[idx])?chapterStateList[idx]:{};Object.assign(chapter,st);` +
      `chapter.title=String(st.title||'');chapter.imgUrl='';return true;}` +
      `const cache={get:function(k){return cacheData[k]??null;},getFromMemory:function(k){return cacheData[k]??null;},` +
      `put:function(k,v){cacheData[k]=v;return v;},putMemory:function(k,v){cacheData[k]=v;return v;},` +
      `delete:function(k){delete cacheData[k];return true;}};` +
      `function stableDeviceId(){let value=String(javaData.__legadoHarmonyDeviceId||'').trim();` +
      `if(!/^[0-9a-f]{16}$/i.test(value)){value='';for(let i=0;i<16;i++)value+=Math.floor(Math.random()*16).toString(16);` +
      `javaData.__legadoHarmonyDeviceId=value;}return value;}` +
      // 上游 java.randomUUID() 是 `Uuid.random().toString()`（JsExtensions.kt:1152），
      // 即小写带连字符的 v4 UUID；书源常拿它拼设备号与请求 id（七猫系列、酷我、酷安、独阅读等）。
      `function randomUuidText(){const hex='0123456789abcdef';const bytes=[];` +
      `for(let i=0;i<16;i++)bytes.push(Math.floor(Math.random()*256));` +
      `bytes[6]=(bytes[6]&0x0f)|0x40;bytes[8]=(bytes[8]&0x3f)|0x80;let s='';` +
      `for(let i=0;i<16;i++){s+=hex[(bytes[i]>>4)&15]+hex[bytes[i]&15];` +
      `if(i===3||i===5||i===7||i===9)s+='-';}return s;}` +
      `function specUrl(v){v=String(v??'');const i=v.indexOf(',{');return i>0?v.substring(0,i):v;}` +
      `function responseCookieList(v){const ignored={path:1,domain:1,expires:1,'max-age':1,secure:1,httponly:1,samesite:1,priority:1};` +
      `const values=[];const seen={};const re=/(?:^|[;,\\r\\n]\\s*)([A-Za-z0-9_.-]+)=([^;,\\r\\n]*)/g;let m;` +
      `while((m=re.exec(String(v??'')))!==null){const n=m[1],k=n.toLowerCase();if(ignored[k]||seen[k])continue;` +
      `seen[k]=1;values.push(n+'='+String(m[2]??'').trim());}return values.join(', ');}` +
      `function responseObject(v){v=String(v??'');lastSpec=v;let body='';` +
      `if(Object.prototype.hasOwnProperty.call(S.responses,v))body=S.responses[v]??'';else if(!pending)pending=v;` +
      `const obj={body:function(){var s=new String(body);s.string=function(){return body;};` +
      `s.bytes=function(){return body;};return s;},code:function(){return body?200:599;},` +
      `isSuccessful:function(){return !!body;},headers:function(){var map={};` +
      `try{map=JSON.parse((S.responseHeaders||{})[v]||'{}');}catch(e){map={};}` +
      `var upper={};for(var hk in map){upper[String(hk).toUpperCase()]=String(map[hk]);}` +
      `return {get:function(n){var name=String(n??'');if(map[name]!==undefined&&map[name]!==null)return String(map[name]);` +
      `var u=upper[name.toUpperCase()];return u===undefined?null:u;},` +
      `names:function(){return Object.keys(map);}};},` +
      `cookies:function(){const u=specUrl(v);` +
      `const c=responseCookieList(cookieData[u]);return {toString:function(){return c;},size:function(){return c?c.split(',').length:0;}};},` +
      `toString:function(){return body;}};` +
      `try{Object.defineProperty(obj,'__legadoBody',{value:body,enumerable:false});}catch(e){}` +
      `return obj;}` +
      `function requestSpec(method,u,b,h){const options={method:String(method||'GET').toUpperCase()};` +
      `if(b!==undefined&&b!==null)options.body=typeof b==='string'?b:JSON.stringify(b);` +
      `if(h&&typeof h==='object')options.headers=h;return String(u??'')+','+JSON.stringify(options);}` +
      `function headerObject(v){if(!v)return {};if(typeof v==='string'){const s=v.trim();if(!s)return {};` +
      `try{v=JSON.parse(s);}catch(e){const o={};for(const line of s.split(/[\\r\\n]+/)){const i=line.indexOf(':');` +
      `if(i>0)o[line.substring(0,i).trim()]=line.substring(i+1).trim();}return o;}}` +
      `if(!v||typeof v!=='object'||Array.isArray(v))return {};const o={};for(const k of Object.keys(v)){` +
      `const x=v[k];if(x!==undefined&&x!==null&&typeof x!=='object')o[String(k)]=String(x);}return o;}` +
      `function sourceHeaders(){const raw=String(S.sourceHeader||'').trim();if(!raw)return {};` +
      `const block=/^<js>([\\s\\S]*)<\\/js>$/i.exec(raw);` +
      `const script=/^@?js\\s*:/i.test(raw)?raw.replace(/^@?js\\s*:/i,''):(block?block[1]:null);` +
      `if(script!==null){try{return headerObject((0,eval)(script));}catch(e){return {};}}` +
      `return headerObject(raw);}` +
      `function browserDocument(h,p){let html=typeof h==='string'?h:'';const preload=typeof p==='string'?p:'';` +
      `if(!preload)return html;const safe=preload.replace(/<\\/script/gi,'<\\\\/script');` +
      `const bridge='<script>(function(){var memory={};var java=window.java||{ajax:function(u){` +
      `var x=new XMLHttpRequest();x.open("GET",String(u||""),false);x.send(null);` +
      `if(x.status!==0&&(x.status<200||x.status>=400))throw new Error("HTTP "+x.status);return x.responseText||"";},` +
      `get:function(u){var b=this.ajax(u);return {body:function(){return b;}};},` +
      `log:function(){},toast:function(){},longToast:function(){}};` +
      `var cache=window.cache||{get:function(k){return memory[String(k)]||null;},` +
      `put:function(k,v){memory[String(k)]=v;return v;},getMemory:function(k){return memory[String(k)]||null;},` +
      `putMemory:function(k,v){memory[String(k)]=v;return v;}};'+safe+'})();<\\/script>';` +
      `const head=html.match(/<head\\b[^>]*>/i);return head?html.replace(head[0],head[0]+bridge):bridge+html;}` +
      `const java={ajax:function(v){v=String(v??'');if(Object.prototype.hasOwnProperty.call(S.responses,v))return S.responses[v];` +
      `if(!pending){pending=v;pendingHeaders=JSON.stringify(sourceHeaders());}return '{}';},` +
      `ajaxAll:function(v){const list=Array.isArray(v)?v:[v];return list.map(responseObject);},` +
      `post:function(u,b,h){return responseObject(requestSpec('POST',u,b,h));},` +
      // 上游 java.put/get 就是 AnalyzeRule 自身（AnalyzeRule.kt:834），优先级链
      // chapter → book → ruleData → source（:801-827）；ruleData 在这里就是 book。
      // 原来 put 只写 javaData、get 只读 javaData，@put:{"bid":…} 与 java.get('bid')
      // 因此永远对不上，七猫等 55+ 个源的正文章节全部失败。
      `put:function(k,v){k=String(k??'');if(S.chapterPresent){chapterData[k]=String(v??'');}` +
      `else if(S.bookPresent){bookData[k]=String(v??'');}else{javaData[k]=v;}return v;},` +
      `get:function(k,h){if(arguments.length>1)return responseObject(requestSpec('GET',k,null,h));` +
      `k=String(k??'');` +
      `if(S.chapterPresent&&Object.prototype.hasOwnProperty.call(chapterData,k)&&chapterData[k]!=='')return chapterData[k];` +
      `if(S.bookPresent&&Object.prototype.hasOwnProperty.call(bookData,k)&&bookData[k]!=='')return bookData[k];` +
      `if(Object.prototype.hasOwnProperty.call(sourceData,k)&&sourceData[k]!=='')return sourceData[k];` +
      `return Object.prototype.hasOwnProperty.call(javaData,k)?javaData[k]:null;},` +
      `getHeaderMap:function(hasLoginHeader){return source.getHeaderMap(hasLoginHeader);},` +
      `getResponse:function(){var raw=String(lastSpec||'');if(!raw)return responseObject('');` +
      `var i=raw.indexOf(',{');var u=i>0?raw.substring(0,i):raw;var opts={};` +
      `try{opts=JSON.parse(i>0?raw.substring(i+1):'{}');}catch(e){opts={};}` +
      `var h=source.getHeaderMap(true);` +
      // 上游 java.getResponse() 是真重发一次请求，不能命中上一次的响应缓存；
      // 加一个递增标记让 spec 每次都不同（AnalyzeUrl 的 parseOption 只认已知字段，多余字段被忽略）。
      `getResponseSeq++;opts.__legadoResend=getResponseSeq;` +
      `var spec=requestSpec(opts.method||'GET',u,opts.body===undefined?null:opts.body,h);` +
      `spec=spec.replace(/}$/,',"__legadoResend":'+getResponseSeq+'}');` +
      `pending='';pendingHeaders=JSON.stringify(h);lastSpec=spec;return responseObject(spec);},` +
      `log:function(v){logs.push({level:'info',message:String(v??'')});return v===undefined?'':v;},` +
      `logType:function(v){logs.push({level:'info',message:String(v??'')});return v===undefined?'':v;},` +
      `toast:function(v){toast=String(v??'');return toast;},longToast:function(v){toast=String(v??'');return toast;},` +
      `androidId:stableDeviceId,deviceID:function(){if(S.readerActionMode)return stableDeviceId();` +
      `throw new Error('deviceID unavailable');},qread:function(){throw new Error('qread unavailable');},` +
      `randomUUID:randomUuidText,` +
      `base64Encode:b64e,base64EncodeToString:b64e,base64Decode:b64d,base64DecodeToString:b64d,` +
      `base64DecodeToByteArray:function(v){try{const s=atob(String(v??''));const a=[];` +
      `for(let i=0;i<s.length;i++)a.push(s.charCodeAt(i)&255);return a;}catch(e){return [];}} ,` +
      `hexDecodeToString:hexD,hexEncodeToString:hexE,getCookie:function(k,n){` +
      `return arguments.length>1?cookie.getKey(k,n):cookie.getCookie(k);},` +
      `md5Encode:function(v){return digestHex('MD5',String(v??''));},` +
      `md5Encode32:function(v){return digestHex('MD5',String(v??''));},` +
      `md5Encode16:function(v){return String(digestHex('MD5',String(v??''))).substring(8,24);},` +
      // Legado's symmetric-crypto helpers, all evaluated in-script (see STAGE_CRYPTO_SOURCE).
      `createSymmetricCrypto:function(t,k,iv){return symmetricCrypto(t,k,iv);},` +
      `aesBase64DecodeToString:function(d,k,t,iv){return __legadoCryptoFacade.symmetricCryptoImpl(t,k,iv,'decryptStr',d);},` +
      `aesDecodeToString:function(d,k,t,iv){return __legadoCryptoFacade.symmetricCryptoImpl(t,k,iv,'decryptStr',d);},` +
      `aesEncodeToBase64String:function(d,k,t,iv){return __legadoCryptoFacade.symmetricCryptoImpl(t,k,iv,'encryptBase64',d);},` +
      `aesDecodeArgsBase64Str:function(d,k,m,p,iv){return __legadoCryptoFacade.symmetricCryptoImpl('AES/'+m+'/'+p,b64bytes(k),b64bytes(iv),'decryptStr',d);},` +
      `aesEncodeArgsBase64Str:function(d,k,m,p,iv){return __legadoCryptoFacade.symmetricCryptoImpl('AES/'+m+'/'+p,b64bytes(k),b64bytes(iv),'encryptBase64',d);},` +
      `tripleDESDecodeStr:function(d,k,m,p,iv){return __legadoCryptoFacade.symmetricCryptoImpl('DESede/'+m+'/'+p,k,iv,'decryptStr',d);},` +
      `tripleDESEncodeBase64Str:function(d,k,m,p,iv){return __legadoCryptoFacade.symmetricCryptoImpl('DESede/'+m+'/'+p,k,iv,'encryptBase64',d);},` +
      `tripleDESDecodeArgsBase64Str:function(d,k,m,p,iv){return __legadoCryptoFacade.symmetricCryptoImpl('DESede/'+m+'/'+p,b64bytes(k),b64bytes(iv),'decryptStr',d);},` +
      `tripleDESEncodeArgsBase64Str:function(d,k,m,p,iv){return __legadoCryptoFacade.symmetricCryptoImpl('DESede/'+m+'/'+p,b64bytes(k),b64bytes(iv),'encryptBase64',d);},` +
      `__setContextContent:function(v,index){` +
      // 逐条切章节（上游 BookChapterList.kt:232-271 的 setChapter 语义）：目录批在同一个脚本里
      // 跑完整个目录，每条 item 求值前必须切到它自己的章节，章级 java.put 才落到对的章节上。
      `if(arguments.length>1)__setChapterIndex(index);` +
      `contextValue=v;if(v&&typeof v==='object'){const raw=JSON.stringify(v);` +
      `try{Object.defineProperty(v,'toString',{configurable:true,enumerable:false,value:function(){return raw;}});}catch(e){}` +
      `try{Object.defineProperty(v,Symbol.toPrimitive,{configurable:true,enumerable:false,value:function(){return raw;}});}catch(e){}` +
      `globalThis.result=v;}else{globalThis.result=v==null?'':v;}return true;},` +
      `getString:function(k){return ruleResultValue(k,false);},` +
      `getStringList:function(k){return ruleResultValue(k,true);},` +
      `getElement:function(k){return getElementList(k);},` +
      `setContent:function(v){this.__setContextContent(typeof v==='string'?v:JSON.stringify(v??''));return true;},` +
      `timeFormat:function(v){try{return new NativeDate(Number(v)).toISOString().replace('T',' ').replace('Z','');}catch(e){return String(v??'');}},` +
      `timeFormatUTC:function(v){try{return new NativeDate(Number(v)).toISOString();}catch(e){return String(v??'');}},` +
      `startBrowser:function(u){url=String(u??'');return {body:function(){return '';}};},` +
      `startBrowserAwait:function(u){url=String(u??'');return {body:function(){return '';}};},` +
      `startBrowserDp:function(u){url=String(u??'');return {body:function(){return '';}};},` +
      `showReadingBrowser:function(u){url=String(u??'');return {body:function(){return '';}};},` +
      // Sources call showBrowser in two shapes: showBrowser(url, html, preloadJs) wants a built
      // document, while paragraph-comment bubbles call showBrowser(url, null, null, config) where
      // the trailing object only describes the host sheet. With no html there is nothing to build:
      // keep requestedHtml empty so the reader opens the URL itself instead of a blank document
      // that would inject the config JSON as if it were script.
      `showBrowser:function(u,h,p){url=String(u??'');` +
      `browserHtml=(typeof h==='string'&&h)?browserDocument(h,p):'';` +
      `return {body:function(){return browserHtml;}};},` +
      `open:function(n,u,t,o){openName=String(n??'');openUrl=String(u??'');openTitle=String(t??'');` +
      `openOrigin=String(o??'');return openUrl||openName;},` +
      // 上游 `JsExtensions.kt:1162-1185 java.openUrl(url, mimeType)`：`legado://`/`yuedu://` 走在线导入，
      // 其余交给系统按 scheme 打开（先弹「是否跳转」确认）。脚本视角同步，这里按 cryptoOp 的
      // 「记录待办 → 宿主处理 → 重放」模式实现：pendingOpenUrl 非空时返回占位值 ''。
      `openUrl:function(u,m){const request=JSON.stringify({url:String(u??''),mimeType:String(m??'')});` +
      `const responseKey='openUrl:'+request;` +
      `if(Object.prototype.hasOwnProperty.call(S.responses,responseKey)){let r;try{r=JSON.parse(S.responses[responseKey]);}catch(e){return '';}` +
      `return r&&r.success===true;}` +
      `if(!pendingOpenUrl)pendingOpenUrl=request;return false;},` +
      // 上游 `JsExtensions.kt:372-378 java.getVerificationCode(imageUrl)`：弹图片验证码对话框，
      // 阻塞到用户输入后返回文本；用户取消时上游抛「验证结果为空」。
      `getVerificationCode:function(u){const request=JSON.stringify({imageUrl:String(u??'')});` +
      `const responseKey='verification:'+request;` +
      `if(Object.prototype.hasOwnProperty.call(S.responses,responseKey)){let r;try{r=JSON.parse(S.responses[responseKey]);}catch(e){throw new Error('验证码桥接返回异常');}` +
      `if(!r||r.success!==true)throw new Error(r&&r.error?r.error:'验证结果为空');return String(r.value??'');}` +
      `if(!pendingVerification)pendingVerification=request;return '';},` +
      // 上游 `RssJsExtensions` 没有 copyText；`SourceLoginJsExtensions.copyText(text)` 才把文本塞进剪贴板。
      // WebView 里碰不到系统剪贴板，回传给宿主写。
      `copyText:function(v){pendingClipboard=String(v??'');return true;},` +
      `webView:function(){throw new Error('java.webView仅登录动作可用');},` +
      `getWebViewUA:function(){return 'Mozilla/5.0 (Linux; HarmonyOS) AppleWebKit/537.36 Mobile Safari/537.36';},` +
      `getAppVariant:function(){return 'harmony';},` +
      `refreshExplore:function(){refreshExploreRequested=true;return true;},` +
      // 上游 `SourceLoginJsExtensions.kt:61/65/69` 的三个 JS 桥方法：登录脚本里调了就让宿主去重载。
      // 本地与 refreshExplore 同口径，只置标志位，由宿主读完结果后发对应 EventBus 事件。
      `refreshBookInfo:function(){refreshBookInfoRequested=true;return true;},` +
      `refreshBookToc:function(){refreshBookTocRequested=true;return true;},` +
      // A batch emitted after this pass asked the host for something was computed from a placeholder and is
      // marked speculative; the native side only delivers the settled prefix (see deliverSearchBatches).
      `emitSearch:function(v){searchBatches.push({text:text(v),speculative:!!(pending||pendingCookie||pendingCrypto||pendingStringRules.length||pendingOpenUrl||pendingVerification)});return true;},` +
      `refreshContent:function(){refreshContentRequested=true;return true;},upConfig:function(){return true;},searchBook:function(){return true;}};` +
      // 上游书源大量直接调用 Rhino 暴露的 Java 类（`Packages.javax.crypto.*`、`Packages.java.util.*`、
      // `Packages.cn.hutool.*`）。ArkWeb 里没有 Java 运行时，这里按书源真实用到的子集补一套纯 JS 实现；
      // 对称加密与摘要在注入脚本内就地同步实现（STAGE_CRYPTO_SOURCE），不走宿主桥：
      // 宿主桥每次调用都要重放整个脚本，上限 20 轮，而书源 jsLib 逐行算 md5 是常态。
      // 其余（字节数组、Base64、java.lang.String、Inflater）同样在脚本内实现。
      `function TimeoutCancellationException(){}` +
      `function toByteArray(v){if(v===null||v===undefined)return [];if(typeof v==='number')return [v&255];` +
      `if(typeof v==='string')return Array.from(new TextEncoder().encode(v));` +
      `if(Array.isArray(v)){const a=[];for(let i=0;i<v.length;i++)a.push(Number(v[i])&255);return a;}` +
      `if(v instanceof Uint8Array)return Array.from(v);` +
      `if(typeof v.length==='number'){const a=[];for(let i=0;i<v.length;i++)a.push(Number(v[i])&255);return a;}return [];}` +
      `function bytesToText(a,charset){try{return new TextDecoder(String(charset||'utf-8').toLowerCase()).decode(new Uint8Array(toByteArray(a)));}catch(e){return '';}}` +
      `function b64ToBytes(v){try{let s=String(v??'').replace(/-/g,'+').replace(/_/g,'/');` +
      `while(s.length%4)s+='=';const raw=atob(s);const a=[];for(let i=0;i<raw.length;i++)a.push(raw.charCodeAt(i)&255);` +
      `return a;}catch(e){return [];}}` +
      `function bytesToB64(a){try{const x=toByteArray(a);let s='';for(let i=0;i<x.length;i++)s+=String.fromCharCode(x[i]&255);` +
      `return btoa(s);}catch(e){return '';}}` +
      `function hexToBytes(v){v=String(v??'').replace(/[^0-9a-fA-F]/g,'');const a=[];` +
      `for(let i=0;i+1<v.length;i+=2)a.push(parseInt(v.substring(i,i+2),16));return a;}` +
      // java.lang.String：书源里三种用法都要支持——1 参转字符串、2 参（bytes, charset）、4 参（bytes, offset, len, charset）。
      `function JavaString(value){if(!(this instanceof JavaString))return String(value);` +
      `if(arguments.length>=4){const a=toByteArray(value);const off=Number(arguments[1])||0;const len=Number(arguments[2])||0;` +
      `this.__value=bytesToText(a.slice(off,off+len),arguments[3]);}` +
      `else if(arguments.length===2){this.__value=bytesToText(toByteArray(value),arguments[1]);}` +
      `else{this.__value=value===null||value===undefined?'null':String(value);}}` +
      `JavaString.prototype.toString=function(){return this.__value;};` +
      `JavaString.prototype.valueOf=function(){return this.__value;};` +
      `JavaString.prototype.getBytes=function(){return toByteArray(this.__value);};` +
      `JavaString.prototype.length=function(){return this.__value.length;};` +
      `JavaString.prototype.isEmpty=function(){return this.__value.length===0;};` +
      `JavaString.prototype.substring=function(a,b){return new JavaString(this.__value.substring(a,b));};` +
      `JavaString.prototype.charAt=function(i){return new JavaString(this.__value.charAt(i));};` +
      `JavaString.prototype.indexOf=function(s){return this.__value.indexOf(String(s));};` +
      `JavaString.prototype.lastIndexOf=function(s){return this.__value.lastIndexOf(String(s));};` +
      `JavaString.prototype.contains=function(s){return this.__value.indexOf(String(s))>=0;};` +
      `JavaString.prototype.startsWith=function(s){return this.__value.indexOf(String(s))===0;};` +
      `JavaString.prototype.endsWith=function(s){const t=String(s);return this.__value.slice(-t.length)===t;};` +
      `JavaString.prototype.equals=function(o){return this.__value===String(o);};` +
      `JavaString.prototype.equalsIgnoreCase=function(o){return this.__value.toLowerCase()===String(o).toLowerCase();};` +
      `JavaString.prototype.trim=function(){return new JavaString(this.__value.trim());};` +
      `JavaString.prototype.toUpperCase=function(){return new JavaString(this.__value.toUpperCase());};` +
      `JavaString.prototype.toLowerCase=function(){return new JavaString(this.__value.toLowerCase());};` +
      `JavaString.prototype.replace=function(a,b){return new JavaString(this.__value.split(String(a)).join(String(b)));};` +
      `JavaString.prototype.split=function(s){return this.__value.split(String(s)).map(function(x){return new JavaString(x);});};` +
      `JavaString.prototype.concat=function(s){return new JavaString(this.__value+String(s));};` +
      `JavaString.valueOf=function(v){return String(v);};` +
      // java.util.Arrays：只实现书源实际用到的几个静态方法。
      `const javaArrays={copyOf:function(a,n){const s=toByteArray(a);const size=Number(n)||0;const r=[];` +
      `for(let i=0;i<size;i++)r.push(i<s.length?s[i]:0);return r;},` +
      `copyOfRange:function(a,f,t){const s=toByteArray(a);const from=Number(f)||0;const to=Number(t)||0;const r=[];` +
      `for(let i=from;i<to&&i<s.length;i++)r.push(s[i]);return r;},` +
      `fill:function(a,v){for(let i=0;i<a.length;i++)a[i]=v;return a;},` +
      `sort:function(a){const s=toByteArray(a);s.sort(function(p,q){return p-q;});return s;},` +
      `equals:function(a,b){const x=toByteArray(a);const y=toByteArray(b);if(x.length!==y.length)return false;` +
      `for(let i=0;i<x.length;i++){if(x[i]!==y[i])return false;}return true;},` +
      `asList:function(a){return toByteArray(a);}};` +
      `const javaBase64Decoder={decode:function(v){return b64ToBytes(String(v??''));},` +
      `decodeToString:function(v){return bytesToText(b64ToBytes(String(v??'')));}};` +
      `const javaBase64Encoder={encodeToString:function(v){return bytesToB64(toByteArray(v));},` +
      `encode:function(v){return toByteArray(v);}};` +
      // javax.crypto：Cipher 已在脚本内同步加解密（见 symmetricCrypto）。
      `function JavaSecretKeySpec(bytes,alg){this.__bytes=toByteArray(bytes);this.__alg=String(alg||'');` +
      `this.getEncoded=function(){return this.__bytes;};this.getAlgorithm=function(){return this.__alg;};}` +
      `function JavaIvParameterSpec(bytes){this.__bytes=toByteArray(bytes);this.getIV=function(){return this.__bytes;};}` +
      `function JavaGcmParameterSpec(bytes,tag){this.__bytes=toByteArray(bytes);this.__tag=Number(tag)||128;` +
      `this.getIV=function(){return this.__bytes;};this.getTLen=function(){return this.__tag;};}` +
      `function JavaCipher(t){this.__t=String(t||'');this.__mode=1;this.__key=[];this.__iv=[];` +
      `this.init=function(mode,key,spec){this.__mode=Number(mode)||1;` +
      `this.__key=key&&key.getEncoded?key.getEncoded():toByteArray(key);` +
      `this.__iv=spec&&spec.getIV?spec.getIV():(spec?toByteArray(spec):[]);return true;};` +
      `this.doFinal=function(data){return symmetricCrypto(this.__t,this.__key,this.__iv)[` +
      `this.__mode===2?'decrypt':'encrypt'](toByteArray(data));};` +
      `this.update=function(){return [];};this.getAlgorithm=function(){return this.__t;};}` +
      // java.security.MessageDigest：摘要用脚本内纯 JS 实现。
      // 走宿主的 cryptoOp 桥会让每次调用都触发一轮完整脚本重放（ArkWeb 侧 java.* 桥接是
      // 「记录请求 → 重放」模型），而书源 jsLib 里常见的「逐段算 md5」动辄上百次调用，
      // 20 轮重放上限必然打爆。Rhino 侧是同步执行，所以摘要必须在脚本里就地算完。
      `function JavaMessageDigest(alg){this.__alg=String(alg||'MD5').toUpperCase();this.__buf=[];` +
      `this.update=function(data){this.__buf=this.__buf.concat(toByteArray(data));return true;};` +
      `this.digest=function(data){const all=data?this.__buf.concat(toByteArray(data)):this.__buf;` +
      `return hexToBytes(digestHex(this.__alg,all));};` +
      `this.getAlgorithm=function(){return this.__alg;};}` +
      // java.util.zip.Inflater：纯 JS 的 raw deflate 解压（七猫 epub 正文走这里）。
      `function inflateRaw(input,nowrap){const src=toByteArray(input);let pos=nowrap?0:2;let bitBuf=0;let bitCnt=0;` +
      `const out=[];function bits(n){while(bitCnt<n){bitBuf|=(src[pos++]||0)<<bitCnt;bitCnt+=8;}` +
      `const v=bitBuf&((1<<n)-1);bitBuf>>>=n;bitCnt-=n;return v;}` +
      `function buildHuffman(lengths){let maxBits=0;for(let i=0;i<lengths.length;i++){if(lengths[i]>maxBits)maxBits=lengths[i];}` +
      `const blCount=[];for(let i=0;i<=maxBits;i++)blCount.push(0);` +
      `for(let i=0;i<lengths.length;i++){if(lengths[i])blCount[lengths[i]]++;}` +
      `const nextCode=[];for(let i=0;i<=maxBits;i++)nextCode.push(0);let code=0;` +
      `for(let b=1;b<=maxBits;b++){code=(code+(blCount[b-1]||0))<<1;nextCode[b]=code;}` +
      `const map={};for(let i=0;i<lengths.length;i++){const l=lengths[i];if(!l)continue;` +
      `map[l+':'+nextCode[l]]=i;nextCode[l]++;}return {maxBits:maxBits,map:map};}` +
      `function decodeSym(h){let code=0;for(let len=1;len<=h.maxBits;len++){code=(code<<1)|bits(1);` +
      `const s=h.map[len+':'+code];if(s!==undefined)return s;}throw new Error('inflate: 无效的哈夫曼码');}` +
      `const lenBase=[3,4,5,6,7,8,9,10,11,13,15,17,19,23,27,31,35,43,51,59,67,83,99,115,131,163,195,227,258];` +
      `const lenExtra=[0,0,0,0,0,0,0,0,1,1,1,1,2,2,2,2,3,3,3,3,4,4,4,4,5,5,5,5,0];` +
      `const distBase=[1,2,3,4,5,7,9,13,17,25,33,49,65,97,129,193,257,385,513,769,1025,1537,2049,3073,4097,6145,8193,12289,16385,24577];` +
      `const distExtra=[0,0,0,0,1,1,2,2,3,3,4,4,5,5,6,6,7,7,8,8,9,9,10,10,11,11,12,12,13,13];` +
      `let last=0;while(!last){last=bits(1);const type=bits(2);` +
      `if(type===0){bitBuf=0;bitCnt=0;const n=(src[pos]|(src[pos+1]<<8));pos+=4;` +
      `for(let i=0;i<n;i++)out.push(src[pos++]);continue;}` +
      `let lit;let dist;if(type===1){const ll=[];for(let i=0;i<288;i++){` +
      `ll.push(i<144?8:(i<256?9:(i<280?7:8)));}const dl=[];for(let i=0;i<30;i++)dl.push(5);` +
      `lit=buildHuffman(ll);dist=buildHuffman(dl);}` +
      `else if(type===2){const hlit=bits(5)+257;const hdist=bits(5)+1;const hclen=bits(4)+4;` +
      `const order=[16,17,18,0,8,7,9,6,10,5,11,4,12,3,13,2,14,1,15];const clLens=[];` +
      `for(let i=0;i<19;i++)clLens.push(0);for(let i=0;i<hclen;i++)clLens[order[i]]=bits(3);` +
      `const clHuff=buildHuffman(clLens);const lens=[];` +
      `while(lens.length<hlit+hdist){const sym=decodeSym(clHuff);` +
      `if(sym<16)lens.push(sym);` +
      `else if(sym===16){const prev=lens[lens.length-1];const n=bits(2)+3;for(let i=0;i<n;i++)lens.push(prev);}` +
      `else if(sym===17){const n=bits(3)+3;for(let i=0;i<n;i++)lens.push(0);}` +
      `else{const n=bits(7)+11;for(let i=0;i<n;i++)lens.push(0);}}` +
      `lit=buildHuffman(lens.slice(0,hlit));dist=buildHuffman(lens.slice(hlit));}` +
      `else{throw new Error('inflate: 无效的块类型');}` +
      `for(;;){const sym=decodeSym(lit);if(sym<256){out.push(sym);continue;}` +
      `if(sym===256)break;const li=sym-257;const length=lenBase[li]+bits(lenExtra[li]);` +
      `const ds=decodeSym(dist);const distance=distBase[ds]+bits(distExtra[ds]);` +
      `const start=out.length-distance;for(let i=0;i<length;i++)out.push(out[start+i]);}}return out;}` +
      `function JavaInflater(nowrap){this.__nowrap=!!nowrap;this.__input=[];` +
      `this.setInput=function(a,off,len){const s=toByteArray(a);const from=Number(off)||0;` +
      `const size=len===undefined?s.length-from:Number(len);this.__input=s.slice(from,from+size);return true;};` +
      `this.inflate=function(out){const data=inflateRaw(this.__input,this.__nowrap);` +
      `for(let i=0;i<data.length&&i<out.length;i++)out[i]=data[i];return data.length;};` +
      `this.end=function(){return true;};this.finished=function(){return true;};}` +
      `const javaDigestUtil={md5Hex:function(v){return digestHex('MD5',String(v??''));},` +
      `sha256Hex:function(v){return digestHex('SHA256',String(v??''));},` +
      `sha1Hex:function(v){return digestHex('SHA1',String(v??''));}};` +
      // android.util.Base64：8 个源用它，且都显式依赖 Android 的 flags 语义
      // （`encodeToString(bytes, 2)` 即 NO_WRAP，不带换行；`decode(s, 2)` 同理容忍换行）。
      // 上游 Legado 跑在 Android 上这是真类，Rhino 里同样可达，所以按 Android 语义实现。
      `const ANDROID_BASE64_DEFAULT=0,ANDROID_BASE64_NO_PADDING=1,ANDROID_BASE64_NO_WRAP=2,` +
      `ANDROID_BASE64_CRLF=4,ANDROID_BASE64_URL_SAFE=8,ANDROID_BASE64_NO_CLOSE=16;` +
      `function androidBase64Encode(bytes,flags){let text=bytesToB64(toByteArray(bytes));` +
      `const noWrap=((Number(flags)||0)&ANDROID_BASE64_NO_WRAP)!==0;` +
      `const noPadding=((Number(flags)||0)&ANDROID_BASE64_NO_PADDING)!==0;` +
      `const urlSafe=((Number(flags)||0)&ANDROID_BASE64_URL_SAFE)!==0;` +
      `if(urlSafe)text=text.replace(/\\+/g,'-').replace(/\\//g,'_');` +
      `if(noPadding)text=text.replace(/=+$/,'');` +
      `if(!noWrap)text=text.replace(/(.{76})/g,'$1\\r\\n');` +
      `return text;}` +
      `const androidBase64={DEFAULT:ANDROID_BASE64_DEFAULT,NO_PADDING:ANDROID_BASE64_NO_PADDING,` +
      `NO_WRAP:ANDROID_BASE64_NO_WRAP,CRLF:ANDROID_BASE64_CRLF,URL_SAFE:ANDROID_BASE64_URL_SAFE,` +
      `NO_CLOSE:ANDROID_BASE64_NO_CLOSE,` +
      `encodeToString:function(bytes,flags){return androidBase64Encode(bytes,flags);},` +
      `encode:function(bytes,flags){return toByteArray(androidBase64Encode(bytes,flags));},` +
      `decode:function(text,flags){let s=String(text??'').replace(/[\\r\\n\\t ]/g,'');` +
      `if(((Number(flags)||0)&ANDROID_BASE64_URL_SAFE)!==0)s=s.replace(/-/g,'+').replace(/_/g,'/');` +
      `while(s.length%4)s+='=';return b64ToBytes(s);},` +
      `decodeToString:function(text,flags){return bytesToText(androidBase64.decode(text,flags));}};` +
      // android.text.TextUtils：起点中文等源用它判空。
      `const androidTextUtils={isEmpty:function(v){return v===null||v===undefined||String(v).length===0;},` +
      `isNotEmpty:function(v){return !androidTextUtils.isEmpty(v);},` +
      `join:function(sep,items){return (items||[]).join(String(sep??''));},` +
      `split:function(text,sep){const s=String(text??'');return s.length===0?[]:s.split(String(sep??''));},` +
      `equals:function(a,b){return String(a??'')===String(b??'');},` +
      `substring:function(s,a,b){return String(s??'').substring(Number(a)||0,b===undefined?undefined:Number(b));}};` +
      // java.lang.Thread.sleep：书源用它做请求间隔（爱书库子、纸间阅读、独阅读等）。
      // ArkWeb 里不能真阻塞主线程，改成忙等一小段（书源要的只是「慢一点再发下一个请求」）。
      // 计时必须用 NativeDate：本脚本下方把 Date 换成了返回固定 S.fixedNow 的 FixedDate，
      // 用它取 now 会得到常量，`while(now<until)` 永远不成立 → 整段脚本死循环到 20s 超时
      // （蓝批小说 jsLib 的 sleepToast → sleep → Thread.sleep 就踩这条）。
      `const javaThread={sleep:function(ms){const until=NativeDate.now()+(Number(ms)||0);` +
      `while(NativeDate.now()<until){/* 书源用它控速，不能真阻塞事件循环，这里只是短等 */}return true;},` +
      `currentThread:function(){return {getName:function(){return 'main';},sleep:javaThread.sleep};}};` +
      // java.lang.StringBuilder：花花短剧等源用 readLine 循环拼接。
      `function JavaStringBuilder(init){const parts=[];if(init!==undefined)parts.push(String(init));` +
      `this.append=function(v){parts.push(v===null||v===undefined?'null':String(v));return this;};` +
      `this.toString=function(){return parts.join('');};this.length=function(){return parts.join('').length;};` +
      `this.reverse=function(){parts.reverse();parts.reverse();const t=parts.join('');parts.length=0;` +
      `parts.push(t.split('').reverse().join(''));return this;};}` +
      // java.io.ByteArrayOutputStream：纸间阅读、听友在线用它拼字节。
      `function JavaByteArrayOutputStream(){const buf=[];` +
      `this.write=function(v,off,len){if(Array.isArray(v)||v instanceof Uint8Array){` +
      `const a=toByteArray(v);const from=Number(off)||0;const size=len===undefined?a.length-from:Number(len);` +
      `for(let i=0;i<size;i++)buf.push(a[from+i]&255);}else{buf.push(Number(v)&255);}return true;};` +
      `this.toByteArray=function(){return buf.slice();};this.size=function(){return buf.length;};` +
      `this.reset=function(){buf.length=0;};this.toString=function(){return bytesToText(buf);};` +
      `this.close=function(){return true;};}` +
      // java.security.SecureRandom：纸间阅读用它生成随机串。
      `function JavaSecureRandom(){this.nextInt=function(n){const bound=Number(n)||0;` +
      `return bound>0?Math.floor(Math.random()*bound):(Math.random()*4294967296|0);};` +
      `this.nextBytes=function(arr){const a=toByteArray(arr);for(let i=0;i<a.length;i++)a[i]=Math.floor(Math.random()*256);` +
      `if(arr&&typeof arr.length==='number'){for(let i=0;i<a.length;i++)arr[i]=a[i];}return a;};` +
      `this.nextLong=function(){return Math.floor(Math.random()*9007199254740991);};` +
      `this.nextDouble=function(){return Math.random();};}` +
      // javax.crypto.Mac：纸间阅读做 PBKDF2/HMAC。走脚本内 HMAC（纯 JS），
      // 不能走宿主桥——理由同 MessageDigest（20 轮重放上限）。
      `function JavaMac(alg){this.__alg=String(alg||'HmacSHA256').toUpperCase();this.__key=[];` +
      `this.init=function(key,keyAlg){this.__key=key&&key.getEncoded?key.getEncoded():toByteArray(key);` +
      `if(keyAlg)this.__alg=String(keyAlg).toUpperCase();return true;};` +
      `this.doFinal=function(data){const bytes=toByteArray(data);` +
      `if(this.__alg.indexOf('SHA256')>=0||this.__alg.indexOf('SHA-256')>=0)` +
      `return hexToBytes(hmacHex('HMACSHA256',this.__key,bytes));` +
      `return hexToBytes(hmacHex('HMACSHA1',this.__key,bytes));};` +
      `this.getAlgorithm=function(){return this.__alg;};}` +
      // java.nio.ByteBuffer：纸间阅读用 allocate(4).putInt(n).array()。
      `const javaByteBuffer={allocate:function(size){const buf=[];for(let i=0;i<Number(size);i++)buf.push(0);` +
      `return {putInt:function(v){const n=Number(v)|0;buf[0]=(n>>>24)&255;buf[1]=(n>>>16)&255;` +
      `buf[2]=(n>>>8)&255;buf[3]=n&255;return this;},` +
      `put:function(v){if(Array.isArray(v)||v instanceof Uint8Array){const a=toByteArray(v);` +
      `for(let i=0;i<a.length&&i<buf.length;i++)buf[i]=a[i];}return this;},` +
      `array:function(){return buf.slice();},` +
      `getInt:function(){const b=buf;return ((b[0]&255)<<24)|((b[1]&255)<<16)|((b[2]&255)<<8)|(b[3]&255);}};}};` +
      // java.net.URL：速读谷子/包子漫画/花花短剧直接拿它开 socket 或 URLConnection。
      // ArkWeb 里没有阻塞式网络栈，这里只提供解析部分（host/port/protocol/path），
      // 请求交给 java.ajax 走宿主（书源的真实取数路径本来也是 java.ajax）。
      `function JavaUrl(raw){const text=String(raw??'');const m=text.match(/^([A-Za-z][\\w+.-]*):\\/\\/([^\\/?#]*)([^?#]*)(\\?[^#]*)?/);` +
      `const protocol=m?m[1].toLowerCase()+':':'';const authority=m?m[2]:'';` +
      `const colon=authority.lastIndexOf(':');const hasPort=colon>0&&/^\\d+$/.test(authority.substring(colon+1));` +
      `this.getProtocol=function(){return protocol;};` +
      `this.getHost=function(){return hasPort?authority.substring(0,colon):authority;};` +
      `this.getPort=function(){return hasPort?Number(authority.substring(colon+1)):-1;};` +
      `this.getDefaultPort=function(){return protocol==='https:'?443:(protocol==='http:'?80:-1);};` +
      `this.getPath=function(){return m?m[3]:text;};` +
      `this.getQuery=function(){return m&&m[4]?m[4].substring(1):null;};` +
      `this.toString=function(){return text;};this.toExternalForm=function(){return text;};` +
      `this.openConnection=function(){throw new Error('java.net.URL.openConnection 在鸿蒙侧不可用，请改用 java.ajax');};` +
      `this.openStream=function(){throw new Error('java.net.URL.openStream 在鸿蒙侧不可用，请改用 java.ajax');};}` +
      `const Packages={io:{legato:{kazusa:{utils:{TimeoutCancellationException:TimeoutCancellationException}}}},` +
      `java:{lang:{String:JavaString,` +
      `Integer:{parseInt:function(v){return parseInt(String(v),10);},valueOf:function(v){return parseInt(String(v),10);},` +
      `MAX_VALUE:2147483647,MIN_VALUE:-2147483648},` +
      `Long:{parseLong:function(v){return Number(String(v));},valueOf:function(v){return Number(String(v));}},` +
      `Double:{parseDouble:function(v){return Number(String(v));},valueOf:function(v){return Number(String(v));}},` +
      `Boolean:{parseBoolean:function(v){return String(v)==='true';},valueOf:function(v){return String(v)==='true';}},` +
      `Character:{isDigit:function(c){return /^[0-9]$/.test(String(c));},isLetter:function(c){return /^[A-Za-z]$/.test(String(c));}},` +
      `System:{currentTimeMillis:function(){return Date.now();},` +
      `arraycopy:function(a,ap,b,bp,n){for(let i=0;i<n;i++)b[bp+i]=a[ap+i];return true;}},` +
      // java.lang.Thread / StringBuilder：书源用 Thread.sleep 控速（6 源）、用 StringBuilder 拼正文（花花短剧）。
      `Thread:javaThread,StringBuilder:JavaStringBuilder},` +
      `util:{Arrays:javaArrays,` +
      `Base64:{getDecoder:function(){return javaBase64Decoder;},getEncoder:function(){return javaBase64Encoder;},` +
      `getUrlDecoder:function(){return javaBase64Decoder;},getUrlEncoder:function(){return javaBase64Encoder;},` +
      `decode:function(v){return b64ToBytes(String(v??''));},encodeToString:function(v){return bytesToB64(toByteArray(v));}},` +
      `zip:{Inflater:JavaInflater},` +
      // java.util.UUID：书源直接写 `Packages.java.util.UUID.randomUUID().toString()`
      // （七猫聚合、七猫听书），语义同上游 java.randomUUID()。
      `UUID:{randomUUID:function(){const value=randomUuidText();` +
      `return {toString:function(){return value;},valueOf:function(){return value;}};}} ,` +
      `HashMap:function(){const m={};this.put=function(k,v){m[String(k)]=v;return v;};` +
      `this.get=function(k){return m[String(k)];};this.containsKey=function(k){return Object.prototype.hasOwnProperty.call(m,String(k));};` +
      `this.size=function(){return Object.keys(m).length;};this.keySet=function(){return Object.keys(m);};},` +
      `ArrayList:function(){const a=[];this.add=function(v){a.push(v);return true;};this.get=function(i){return a[i];};` +
      `this.size=function(){return a.length;};this.toArray=function(){return a.slice();};` +
      `this.isEmpty=function(){return a.length===0;};}},` +
      // java.io.ByteArrayOutputStream：听友在线、纸间阅读用它拼字节。
      `io:{ByteArrayOutputStream:JavaByteArrayOutputStream},` +
      // java.nio.ByteBuffer：纸间阅读用 allocate(4).putInt(n).array()。
      `nio:{ByteBuffer:javaByteBuffer},` +
      // java.net.URL：包子漫画、花花短剧、速读谷子拿它解析协议/主机/端口；
      // 阻塞式网络在鸿蒙侧没有对应能力，openConnection/openStream 明确抛错指向 java.ajax。
      `net:{URL:JavaUrl,URI:JavaUrl},` +
      `security:{MessageDigest:{getInstance:function(a){return new JavaMessageDigest(a);}},` +
      // java.security.SecureRandom：纸间阅读生成随机串，语义等价于脚本内 Math.random 派生。
      `SecureRandom:JavaSecureRandom}},` +
      // javax / cn / android 是 Packages 的顶层包，不在 java 下面
      // （书源写的是 Packages.javax.crypto.*、Packages.cn.hutool.*、Packages.android.util.Base64）。
      `javax:{crypto:{Cipher:{getInstance:function(t){return new JavaCipher(t);},ENCRYPT_MODE:1,DECRYPT_MODE:2},` +
      // javax.crypto.Mac：纸间阅读做 HMAC，走脚本内纯 JS 实现（同 MessageDigest 的理由）。
      `Mac:{getInstance:function(a){return new JavaMac(a);}},` +
      `spec:{SecretKeySpec:JavaSecretKeySpec,IvParameterSpec:JavaIvParameterSpec,GCMParameterSpec:JavaGcmParameterSpec}}},` +
      `cn:{hutool:{crypto:{digest:{DigestUtil:javaDigestUtil}}}},` +
      // android.util.Base64（8 源）与 android.text.TextUtils（2 源）：
      // 上游跑在 Android 上，Rhino 里这些是真类；鸿蒙侧按 Android 语义补。
      `android:{util:{Base64:androidBase64},text:{TextUtils:androidTextUtils}},` +
      // org.jsoup（41 源）：ArkWeb 本身有 DOM，用 DOMParser + 原生选择器实现，
      // 详见 StageJsoupSource.ts 的说明。
      `org:{jsoup:{Jsoup:__legadoJsoup.Jsoup,Element:__legadoJsoup.Element,Elements:__legadoJsoup.Elements}}};` +
      `function JavaImporter(){return {importClass:function(){return true;},importPackage:function(){return true;}};}` +
      `function importClass(){return true;}function importPackage(){return true;}` +
      `globalThis.source=source;globalThis.book=book;globalThis.chapter=chapter;globalThis.java=java;` +
      `globalThis.cache=cache;globalThis.cookie=cookie;globalThis.infoMap=infoMap;` +
      `const runtimeScope=Object.create(globalThis);runtimeScope.source=source;runtimeScope.book=book;` +
      `runtimeScope.chapter=chapter;runtimeScope.java=java;runtimeScope.cache=cache;runtimeScope.cookie=cookie;` +
      `runtimeScope.infoMap=infoMap;` +
      `globalThis.__legadoHarmonyStageScope=runtimeScope;` +
      `globalThis.Packages=Packages;globalThis.org=Packages.org;globalThis.baseUrl=S.baseUrl;globalThis.result=(S.seedSpec&&Object.prototype.hasOwnProperty.call(S.responses,S.seedSpec))?responseObject(S.seedSpec):S.content;globalThis.src=S.content;` +
      // 上游 `val rssArticle get() = ruleData as? RssArticle`（AnalyzeRule.kt:843）：
      // 非 RSS 场景 S.rssArticle 为空串，此时不挂全局，脚本里 rssArticle 为 undefined。
      `if(S.rssArticle){try{globalThis.rssArticle=JSON.parse(S.rssArticle);}catch(e){globalThis.rssArticle=undefined;}}` +
      `globalThis.title=S.chapterTitle||'';Object.keys(bookData).forEach(function(k){` +
      `if(/^[A-Za-z_$][A-Za-z0-9_$]*$/.test(k)&&globalThis[k]===undefined)globalThis[k]=bookData[k];});` +
      `Object.keys(S.variables||{}).forEach(function(k){globalThis[k]=S.variables[k];});` +
      `${StageScriptCompletion.prelude()}` +
      `let evaluated;try{evaluated=(function(){return eval(dec('${codeBase64}'));}).call(globalThis);` +
      `if(evaluated===undefined&&${StageScriptCompletion.STATE}.set)evaluated=${StageScriptCompletion.STATE}.value;}` +
      `catch(e){error=String((e&&e.name?e.name+': ':'')+((e&&e.message)||e||'脚本执行失败')+(e&&e.stack?'\\n'+e.stack:''));}` +
      `function text(v){if(typeof v==='string')return v;if(v===undefined||v===null)return '';` +
      `if(typeof v==='object'&&typeof v.__legadoBody==='string')return v.__legadoBody;` +
      `try{return JSON.stringify(v);}catch(e){return String(v);}}` +
      `const evaluatedText=text(evaluated);const fallbackText=text(globalThis.result);` +
      `const usedInputFallback=!evaluatedText&&!error&&fallbackText===String(S.content||'');` +
      `const value=evaluatedText||fallbackText;` +
      `return encodeURIComponent(JSON.stringify({pendingAjax:pending,pendingStringRules:JSON.stringify(pendingStringRules),inputFallbackUsed:usedInputFallback,pendingHeaders:pendingHeaders,pendingCookie:pendingCookie,pendingCrypto:pendingCrypto,` +
      `cookieOperations:JSON.stringify(cookieOps),variable:S.variable||'',loginHeader:S.sourceLoginHeader||'',` +
      `bookVariable:JSON.stringify(bookData),chapterVariable:JSON.stringify(chapterData),` +
      // 逐条章节变量数组：目录批在同一个脚本里跑完整本目录，每条的章级变量要各自带回宿主。
      `chapterVariables:chapterDataList?JSON.stringify(chapterDataList):'',bookType:String(book.type??''),chapterImgUrl:String(chapter.imgUrl??''),` +
      `bookDurChapterIndex:String(book.durChapterIndex??''),bookImageStyle:String(book.imageStyle??''),` +
      `cacheState:JSON.stringify(cacheData),javaState:JSON.stringify(javaData),sourceState:JSON.stringify(sourceData),logs:JSON.stringify(logs),` +
      `refreshExploreRequested:refreshExploreRequested?'true':'false',searchBatches:JSON.stringify(searchBatches),` +
      `refreshBookInfoRequested:refreshBookInfoRequested?'true':'false',` +
      `refreshBookTocRequested:refreshBookTocRequested?'true':'false',` +
      `refreshContentRequested:refreshContentRequested?'true':'false',` +
      `value:value,requestedUrl:url,requestedHtml:browserHtml,toastMessage:toast,errorMessage:error,` +
      `pendingClipboard:pendingClipboard,openName:openName,openUrl:openUrl,openTitle:openTitle,openOrigin:openOrigin,` +
      `pendingOpenUrl:pendingOpenUrl,pendingVerification:pendingVerification,` +
      `lastResponseSpec:lastSpec}));})()`;
  }

  private async runOpenUrl(request: StageWebRuntimeRequest, encoded: string): Promise<string> {
    let url = '';
    let mimeType = '';
    try {
      const record = JSON.parse(encoded || '{}') as Record<string, Object>;
      url = String(record['url'] || '');
      mimeType = String(record['mimeType'] || '');
    } catch (_) {
      return JSON.stringify({ success: false, error: '跳转参数解析失败' });
    }
    if (url.length === 0) return JSON.stringify({ success: false, error: '跳转地址为空' });
    // 上游 `JsExtensions.kt:1161` 的 `require(url.length < 64 * 1024)`。
    if (url.length >= 64 * 1024) return JSON.stringify({ success: false, error: 'openUrl parameter url too long' });
    const sourceName = request.source ? request.source.bookSourceName : '';
    const sourceUrl = request.source ? request.source.bookSourceUrl : '';
    const hostInteraction = SourceEngineHost.userInteraction();
    try {
      let opened = false;
      if (request.onOpenUrl !== null) {
        opened = await request.onOpenUrl(url, mimeType);
      } else if (hostInteraction) {
        opened = await hostInteraction.openUrl(sourceUrl, sourceName, url, mimeType);
      } else {
        return JSON.stringify({ success: false, error: '当前界面无法处理书源跳转' });
      }
      return JSON.stringify({ success: opened === true });
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      return JSON.stringify({ success: false, error: message });
    }
  }

  private async runVerificationCode(request: StageWebRuntimeRequest, encoded: string): Promise<string> {
    let imageUrl = '';
    try {
      const record = JSON.parse(encoded || '{}') as Record<string, Object>;
      imageUrl = String(record['imageUrl'] || '');
    } catch (_) {
      return JSON.stringify({ success: false, error: '验证码参数解析失败' });
    }
    // 上游 `SourceVerificationHelp.kt:59` 的 `require(url.length < 64 * 1024)`。
    if (imageUrl.length >= 64 * 1024) return JSON.stringify({ success: false, error: 'getVerificationCode parameter url too long' });
    const sourceName = request.source ? request.source.bookSourceName : '';
    const sourceUrl = request.source ? request.source.bookSourceUrl : '';
    const hostInteraction = SourceEngineHost.userInteraction();
    try {
      let value = '';
      if (request.onVerificationCode !== null) {
        value = await request.onVerificationCode(imageUrl);
      } else if (hostInteraction) {
        value = await hostInteraction.verificationCode(sourceUrl, sourceName, imageUrl);
      } else {
        return JSON.stringify({ success: false, error: '当前界面无法弹出验证码输入' });
      }
      // 上游 `SourceVerificationHelp.kt:90`：结果为空按「验证结果为空」失败。
      if (value.length === 0) return JSON.stringify({ success: false, error: '验证结果为空' });
      return JSON.stringify({ success: true, value: value });
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      return JSON.stringify({ success: false, error: message });
    }
  }

  private parseStep(raw: string): StageWebRuntimeStep {
    let value = (raw || '').trim();
    // ArkWeb serializes a JavaScript string result as a JSON string on some system versions.
    // Decode that wrapper with JSON.parse so escaped quotes/backslashes survive.  The old
    // substring approach happened to work for simple payloads, but corrupts a result as soon as
    // it contains the JSON-encoded dynamic source headers used by authenticated sources.
    if (value.startsWith('"') && value.endsWith('"')) {
      try {
        value = String(JSON.parse(value));
      } catch (_) {
        value = value.substring(1, value.length - 1);
      }
    } else if (value.startsWith("'") && value.endsWith("'")) {
      value = value.substring(1, value.length - 1);
    }
    try {
      const record = JSON.parse(decodeURIComponent(value)) as Record<string, Object>;
      const step = new StageWebRuntimeStep();
      step.pendingAjax = String(record['pendingAjax'] || '');
      step.pendingStringRules = String(record['pendingStringRules'] || '[]');
      step.inputFallbackUsed = String(record['inputFallbackUsed'] || '') === 'true';
      step.pendingHeaders = String(record['pendingHeaders'] || '{}');
      step.pendingCookie = String(record['pendingCookie'] || '');
      step.pendingCrypto = String(record['pendingCrypto'] || '');
      step.pendingOpenUrl = String(record['pendingOpenUrl'] || '');
      step.pendingVerification = String(record['pendingVerification'] || '');
      step.cookieOperations = String(record['cookieOperations'] || '[]');
      step.variable = String(record['variable'] || '');
      step.loginHeader = String(record['loginHeader'] || '');
      step.bookVariable = String(record['bookVariable'] || '{}');
      step.chapterVariable = String(record['chapterVariable'] || '{}');
      step.chapterVariables = String(record['chapterVariables'] || '');
      step.bookType = String(record['bookType'] || '');
      step.chapterImgUrl = String(record['chapterImgUrl'] || '');
      step.bookDurChapterIndex = String(record['bookDurChapterIndex'] || '');
      step.bookImageStyle = String(record['bookImageStyle'] || '');
      step.cacheState = String(record['cacheState'] || '{}');
      step.javaState = String(record['javaState'] || '{}');
      step.sourceState = String(record['sourceState'] || '{}');
      step.logs = String(record['logs'] || '[]');
      step.value = String(record['value'] || '');
      step.requestedUrl = String(record['requestedUrl'] || '');
      step.requestedHtml = String(record['requestedHtml'] || '');
      step.toastMessage = String(record['toastMessage'] || '');
      step.errorMessage = String(record['errorMessage'] || '');
      step.pendingClipboard = String(record['pendingClipboard'] || '');
      step.openName = String(record['openName'] || '');
      step.openUrl = String(record['openUrl'] || '');
      step.openTitle = String(record['openTitle'] || '');
      step.openOrigin = String(record['openOrigin'] || '');
      step.refreshExploreRequested = String(record['refreshExploreRequested'] || '');
      step.refreshBookInfoRequested = String(record['refreshBookInfoRequested'] || '');
      step.refreshBookTocRequested = String(record['refreshBookTocRequested'] || '');
      step.refreshContentRequested = String(record['refreshContentRequested'] || '');
      step.searchBatches = String(record['searchBatches'] || '[]');
      step.lastResponseSpec = String(record['lastResponseSpec'] || '');
      return step;
    } catch (error) {
      // Never print the returned value: it can contain credentials or copyrighted content.
      console.warn('[StageWebRuntime] invalid result envelope, length=' + value.length +
        ', encoded=' + String(value.indexOf('%7B') >= 0 || value.indexOf('%7b') >= 0) +
        ', error=' + String(error));
      const step = new StageWebRuntimeStep();
      step.errorMessage = '书源脚本返回格式异常';
      return step;
    }
  }

  /**
   * 二进制响应转文本：脚本侧 java.ajax() 拿到的是字符串，而二进制抓取器给的是字节，
   * 这里按 UTF-8 解码一次让回放语义一致（音频字节本身另走 binaryBodies）。
   */
  private decodeUtf8Bytes(bytes: Uint8Array): string {
    if (!bytes || bytes.length === 0) return '';
    try {
      return util.TextDecoder.create('utf-8').decodeToString(bytes, { stream: false });
    } catch (_) {
      return '';
    }
  }

  private variableValue(raw: string, key: string): string {
    try {
      const record = JSON.parse(raw || '{}') as Record<string, Object>;
      return String(record[key] || '');
    } catch (_) {
      return '';
    }
  }

  private setVariableValue(raw: string, key: string, value: string): string {
    let record: Record<string, Object> = {};
    try {
      record = JSON.parse(raw || '{}') as Record<string, Object>;
    } catch (_) {
      record = {};
    }
    record[key] = value;
    return JSON.stringify(record);
  }

  private functionExposeScript(script: string): string {
    const names: string[] = [];
    const regex = /\bfunction\s+([A-Za-z_$][A-Za-z0-9_$]*)\s*\(/g;
    let match: RegExpExecArray | null;
    while ((match = regex.exec(script || '')) !== null) {
      const name = match[1] || '';
      if (name && !names.includes(name)) names.push(name);
    }
    let code = `globalThis.__legadoHarmonyStageExposedNames=${JSON.stringify(names)};`;
    for (const name of names) {
      // Legado jsLib helpers use `this` as the runtime scope (`this.source`, `this.java`, ...).
      // ArkWeb can supply an intermediate function receiver after a packed script aliases a
      // helper. Keep a single Rhino-compatible global scope for every exposed source function.
      code += `if(typeof ${name}==='function'){let original=${name};${name}=function(){return original.apply(` +
        `(globalThis.__legadoHarmonyStageScope||globalThis),arguments);};` +
        `globalThis[${JSON.stringify(name)}]=${name};}`;
    }
    return code;
  }

  private normalizeScript(script: string): string {
    // Rhino/Legado sources sometimes redeclare a function argument while applying a default:
    // `function f(sourceUrl) { let sourceUrl = sourceUrl || host; }`. Chromium correctly rejects
    // this as a duplicate lexical declaration. Rewriting only the self-fallback declaration keeps
    // the intended assignment and also covers the same legacy pattern with other argument names.
    return this.relaxParameterShadowing((script || '')
      .replace(/\b(?:let|const)\s+([A-Za-z_$][A-Za-z0-9_$]*)\s*=\s*\1\s*\|\|/g,
        (_match: string, name: string): string => `${name} = ${name} ||`)
      // Rhino accepts a destructuring parameter without the parentheses required by ECMAScript,
      // for example `.map([title, list] => ...)`.  Limit the compatibility rewrite to callback
      // methods so array literals and ordinary arrow functions are not changed accidentally.
      .replace(/(\b(?:map|flatMap|filter|forEach|find|some|every|reduce)\s*\(\s*)(\[[^\]\r\n]+\]|\{[^}\r\n]+\})\s*=>/g,
        (_match: string, prefix: string, parameter: string): string => `${prefix}(${parameter}) =>`));
  }

  /**
   * Rhino（上游引擎）把 let/const 当 var 处理，因此「函数体里重复声明同名参数」的写法在上游能跑：
   *   function showCom(bu){ let bu = book ? String(book.tocUrl) : ""; ... }
   * Chromium 的 let/const 是真正的词法声明，会直接抛
   *   SyntaxError: Identifier 'bu' has already been declared
   * 而 buildScript 把 jsLib 与 stage 代码拼成一段执行，所以 jsLib 里任何一处这种写法都会让整个阶段
   * （含发现页分类求值）失效 —— 哔哩哔哩源的 jsLib 正是这种写法。
   * 这里只把「与所在函数参数同名」的 let/const 声明降级成 var，恢复 Rhino 的语义；
   * 其余 let/const 一律不动，避免改变块级作用域。
   */
  private relaxParameterShadowing(script: string): string {
    const text = script || '';
    if (text.length === 0) {
      return text;
    }
    const code = this.codeMask(text);
    const spans: Array<[number, number]> = [];
    const functionRegex = /\bfunction\b\s*[A-Za-z_$][A-Za-z0-9_$]*\s*\(([^)]*)\)\s*\{/g;
    let match: RegExpExecArray | null;
    while ((match = functionRegex.exec(text)) !== null) {
      const params = this.parameterNames(match[1] || '');
      if (params.length === 0) {
        continue;
      }
      const open = match.index + match[0].length - 1;
      const close = this.matchBrace(text, code, open);
      if (close < 0) {
        continue;
      }
      for (const name of params) {
        const pattern = new RegExp(`\\b(let|const)(\\s+)${this.escapeRegExp(name)}(?=\\s*[=,;\\[])`, 'g');
        let decl: RegExpExecArray | null;
        while ((decl = pattern.exec(text)) !== null) {
          if (decl.index >= close) {
            break;
          }
          if (decl.index > open && code[decl.index]) {
            spans.push([decl.index, decl.index + (decl[1] || '').length]);
          }
        }
      }
    }
    if (spans.length === 0) {
      return text;
    }
    spans.sort((left: [number, number], right: [number, number]): number => left[0] - right[0]);
    let result = '';
    let cursor = 0;
    for (const span of spans) {
      if (span[0] < cursor) {
        continue;
      }
      result += text.substring(cursor, span[0]) + 'var';
      cursor = span[1];
    }
    result += text.substring(cursor);
    return result;
  }

  /** 函数形参名列表，跳过默认值与解构。 */
  private parameterNames(raw: string): string[] {
    const names: string[] = [];
    for (const part of raw.split(',')) {
      const name = part.trim().replace(/=.*$/, '').trim();
      if (/^[A-Za-z_$][A-Za-z0-9_$]*$/.test(name) && !names.includes(name)) {
        names.push(name);
      }
    }
    return names;
  }

  /** 标记哪些位置属于「代码」（不在字符串、模板串或注释里），用于避免改写字符串内容。 */
  private codeMask(text: string): boolean[] {
    const mask: boolean[] = new Array<boolean>(text.length).fill(true);
    let index = 0;
    while (index < text.length) {
      const ch = text.charAt(index);
      if (ch === '"' || ch === '\'' || ch === '`') {
        const end = this.skipQuoted(text, index);
        for (let k = index; k < end && k < text.length; k++) {
          mask[k] = false;
        }
        index = end;
        continue;
      }
      if (ch === '/' && text.charAt(index + 1) === '/') {
        let end = text.indexOf('\n', index);
        if (end < 0) {
          end = text.length;
        }
        for (let k = index; k < end; k++) {
          mask[k] = false;
        }
        index = end;
        continue;
      }
      if (ch === '/' && text.charAt(index + 1) === '*') {
        const close = text.indexOf('*/', index + 2);
        const end = close < 0 ? text.length : close + 2;
        for (let k = index; k < end; k++) {
          mask[k] = false;
        }
        index = end;
        continue;
      }
      index++;
    }
    return mask;
  }

  private skipQuoted(text: string, start: number): number {
    const quote = text.charAt(start);
    let index = start + 1;
    while (index < text.length) {
      const ch = text.charAt(index);
      if (ch === '\\') {
        index += 2;
        continue;
      }
      if (ch === quote) {
        return index + 1;
      }
      if (ch === '\n' && quote !== '`') {
        return index + 1;
      }
      index++;
    }
    return text.length;
  }

  /** 从 `{` 位置向后找配对的 `}`，忽略字符串与注释里的花括号。 */
  private matchBrace(text: string, code: boolean[], open: number): number {
    let depth = 0;
    for (let index = open; index < text.length; index++) {
      if (!code[index]) {
        continue;
      }
      const ch = text.charAt(index);
      if (ch === '{') {
        depth++;
      } else if (ch === '}') {
        depth--;
        if (depth === 0) {
          return index;
        }
      }
    }
    return -1;
  }

  private escapeRegExp(value: string): string {
    return value.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  }

  private applyCookieOperations(raw: string, journal: BookSourceExecutionJournal, sourceUrl: string): void {
    const jar = CookieStore.forSource(sourceUrl);
    let records: Object[] = [];
    try {
      const value = JSON.parse(raw || '[]') as Object;
      if (Array.isArray(value)) records = value;
    } catch (_) {}
    for (const item of records) {
      if (!item || typeof item !== 'object' || Array.isArray(item)) continue;
      const record = item as Record<string, Object>;
      const operation = new StageWebRuntimeCookieOperation();
      operation.operation = String(record['operation'] || '');
      operation.url = String(record['url'] || '');
      operation.value = String(record['value'] || '');
      operation.name = String(record['name'] || '');
      const key = `${operation.operation}\n${operation.url}\n${operation.name}\n${operation.value}`;
      if (!operation.url || !journal.markOperationApplied(BookSourceHostActionKind.COOKIE_MUTATION, key)) continue;
      if (operation.operation === 'set') jar.setCookies(operation.url, operation.value);
      if (operation.operation === 'replace') jar.replaceCookies(operation.url, operation.value);
      if (operation.operation === 'remove') jar.removeCookie(operation.url, operation.name || undefined);
    }
    if (records.length > 0) jar.saveAsync();
  }

  private parseRecord(raw: string): Record<string, string> {
    try {
      const value = JSON.parse(raw || '{}') as Record<string, Object>;
      const result: Record<string, string> = {};
      for (const key of Object.keys(value)) result[key] = String(value[key] || '');
      return result;
    } catch (_) {
      return {};
    }
  }

  private parseLoginInfo(raw: string): Record<string, string> {
    try {
      const value = JSON.parse(raw || '{}') as Record<string, Object>;
      const result: Record<string, string> = {};
      for (const key of Object.keys(value)) {
        if (key !== '__legadoHarmonyRuntime') result[key] = String(value[key] || '');
      }
      return result;
    } catch (_) {
      return {};
    }
  }

  private parseRuntimeJavaState(raw: string): Record<string, Object> {
    return this.parseRuntimeObjectState(raw, 'java');
  }

  private parseRuntimeObjectState(raw: string, stateKey: string): Record<string, Object> {
    try {
      const loginInfo = JSON.parse(raw || '{}') as Record<string, Object>;
      let runtime = loginInfo['__legadoHarmonyRuntime'];
      if (typeof runtime === 'string') runtime = JSON.parse(runtime) as Object;
      if (!runtime || typeof runtime !== 'object' || Array.isArray(runtime)) return {};
      const state = (runtime as Record<string, Object>)[stateKey];
      if (!state || typeof state !== 'object' || Array.isArray(state)) return {};
      return state as Record<string, Object>;
    } catch (_) {
      return {};
    }
  }

  private mergeRuntimeState(raw: string, javaStateRaw: string, sourceStateRaw: string): string {
    let loginInfo: Record<string, Object> = {};
    try {
      const parsed = JSON.parse(raw || '{}') as Object;
      if (parsed && typeof parsed === 'object' && !Array.isArray(parsed)) {
        loginInfo = parsed as Record<string, Object>;
      }
    } catch (_) {}
    let runtime: Record<string, Object> = {};
    const existingRuntime = loginInfo['__legadoHarmonyRuntime'];
    try {
      const parsedRuntime = typeof existingRuntime === 'string' ? JSON.parse(existingRuntime) as Object : existingRuntime;
      if (parsedRuntime && typeof parsedRuntime === 'object' && !Array.isArray(parsedRuntime)) {
        runtime = parsedRuntime as Record<string, Object>;
      }
    } catch (_) {}
    // Nothing to record and nothing recorded before: keep loginInfo untouched instead of adding an empty wrapper.
    if (!existingRuntime && Object.keys(this.parseObjectState(javaStateRaw)).length === 0 &&
      Object.keys(this.parseObjectState(sourceStateRaw)).length === 0) {
      return raw;
    }
    runtime['java'] = this.parseObjectState(javaStateRaw);
    runtime['source'] = this.parseObjectState(sourceStateRaw);
    // Script cache is a bounded in-memory acceleration structure. Persisting it inside loginInfo
    // duplicated potentially large values in the database and in every later runtime request.
    delete runtime['cache'];
    loginInfo['__legadoHarmonyRuntime'] = JSON.stringify(runtime);
    return JSON.stringify(loginInfo);
  }

  private parseObjectState(raw: string): Record<string, Object> {
    try {
      const parsed = JSON.parse(raw || '{}') as Object;
      if (parsed && typeof parsed === 'object' && !Array.isArray(parsed)) {
        return parsed as Record<string, Object>;
      }
    } catch (_) {}
    return {};
  }

  private encodeBase64(value: string): string {
    const bytes = new util.TextEncoder().encodeInto(value || '');
    // 【base64 结果必须去掉换行】Base64Helper.encodeToStringSync 会按固定列宽折行插入 '\n'。
    // 这两个结果都被直接内插进单引号字符串字面量（`dec('${stateBase64}')` / `eval(dec('${codeBase64}'))`），
    // 一旦带换行，整段脚本在解析阶段就抛 SyntaxError: Invalid or unexpected token，
    // 表现为所有 @js: URL 规则求值失败。这里统一压掉空白，保证拼出来的脚本是单行字面量。
    const encoded = new util.Base64Helper().encodeToStringSync(bytes);
    return encoded.replace(/[\r\n\t ]/g, '');
  }
}
