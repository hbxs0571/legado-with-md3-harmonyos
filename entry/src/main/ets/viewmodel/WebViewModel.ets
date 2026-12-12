/**
 * 通用内置网页（验证码页 / 源站浏览页）的状态容器，逐项对应上游
 * `ui/browser/WebViewModel.kt`（150 行，全文）与 `ui/browser/WebViewRouteScreen.kt`（332 行）：
 *   - `initData(intent) { ready = true }`（RouteScreen `:83-85`）→ 本地 `initialize(payload)`；
 *   - 顶栏四动作（`:127-159`）、返回（`:99-114`）、进度（`:257-261`）→ 对应各 Intent；
 *   - 长按存图（`:262-270`、`:303-317`）→ `saveImage`；
 *   - 下载提示（`:271-281`、`:318-330`）→ `pendingDownload*` + `StartPendingDownload`；
 *   - Cloudflare 探测（`:243-246`）→ `CloudflareProbed`；
 *   - 验证结果回传（`WebViewModel.kt:96-131`）→ `saveVerificationResult`；
 *   - `disableSource` / `deleteSource`（`WebViewModel.kt:133-147`）→ 同
 *     `OpenUrlConfirmViewModel` 的两个动作。
 *
 * 容器不持有 `WebviewController`：凡是控制器动作（刷新、返回、取 outerHTML、探测 Cloudflare）
 * 都以 Effect 交回页面执行，页面再把结果作为 Intent 送回来。
 */
import { image } from '@kit.ImageKit';
import { fileIo } from '@kit.CoreFileKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { util } from '@kit.ArkTS';
import { AnalyzeUrl, CookieStore } from '@legado/sourceengine';
import { AppLog } from '../lib/AppLog';
import { Strings } from '../lib/Strings';
import { WantLauncher } from '../lib/WantLauncher';
import { appContext } from '../di/AppContext';
import { appContainer } from '../di/AppContainer';
// 两个同名模型：`AnalyzeUrl` 要引擎侧 `BookSource`（`BookSourceRuntime.resolve` 返回的也是它），
// 仓储快照是本地 `BookSource`。两个都按用途起别名，避免拿错。
import { BookSource as EngineBookSource } from '@legado/sourceengine';
import { BookSource as LocalBookSource } from '../model/BookSource';
import { BookSourceRuntime } from '../bookSource/BookSourceRuntime';
import { SourceHttp } from '../bookSource/SourceHttp';
import { BookImageService } from '../bookSource/BookImageService';
import { WebVerificationStore } from '../bookSource/WebVerificationStore';
import { RssSourceDao } from '../data/dao/RssSourceDao';
import { RssArticleDao } from '../data/dao/RssArticleDao';
import { CacheManager } from '../data/repository/CacheManager';
import {
  WebInitPayload,
  WebIntent,
  WebIntentKind,
  WebEffect,
  WebUiStateModel,
  emptyWebInitPayload,
  emptyWebUiState,
  webUiStateModelOf,
  dispatchWebScheme,
  guessFileNameOf,
  webEffectFinish,
  webEffectShowMessage,
  webEffectCopyText,
  webEffectOpenExternalUrl,
  webEffectReloadPage,
  webEffectRequestOuterHtml,
  webEffectProbeCloudflare,
  webEffectStartDownload,
  webEffectImportBookSource,
  webEffectOpenOnlineImport
} from '../domain/contract/WebContract';
import { SOURCE_TYPE_RSS } from '../domain/contract/SourceInteractionContract';

function errorText(error: Object): string {
  if (error instanceof Error) {
    return error.message;
  }
  return String(error);
}

export class WebViewModel {
  private state: WebUiStateModel = webUiStateModelOf(emptyWebUiState());
  private notifyState: (state: WebUiStateModel) => void = (_state: WebUiStateModel): void => {};
  private notifyEffect: (effect: WebEffect) => void = (_effect: WebEffect): void => {};

  /**
   * 上游 `WebViewModel.intent!!.getStringExtra("url")`：`saveVerificationResult` 重取时用的是
   * 这个原始 URL，不是 `baseUrl`（后者已被 URL 规则改写）。
   */
  private initialUrl: string = '';
  /** 正在等页面回传 `document.documentElement.outerHTML`（上游 `evaluateJavascript` 回调）。 */
  private awaitingOuterHtml: boolean = false;
  /** 动作串行化：存图、删源都是写操作，不能并发。 */
  private writeChain: Promise<void> = Promise.resolve();
  /** 宿主关页动作（上游 `onFinish()`）。 */
  private onFinish: () => void = (): void => {};

  bindStateSink(sink: (state: WebUiStateModel) => void): void {
    this.notifyState = sink;
    this.notifyState(this.state.clone());
  }

  bindEffectSink(sink: (effect: WebEffect) => void): void {
    this.notifyEffect = sink;
  }

  /** 宿主把「关页」动作交进来（上游 `onFinish`）。 */
  bindFinishAction(action: () => void): void {
    this.onFinish = action;
  }

  currentState(): WebUiStateModel {
    return this.state.clone();
  }

  dispose(): void {
    this.notifyState = (_state: WebUiStateModel): void => {};
    this.notifyEffect = (_effect: WebEffect): void => {};
    this.onFinish = (): void => {};
  }

  /**
   * 上游 `initData(intent, success)`（`WebViewModel.kt:40-65`）：
   * ```
   * url = intent.getStringExtra("url") ?: throw NoStackTraceException("url不能为空")
   * ...
   * val source = SourceHelp.getSource(sourceOrigin, sourceType)
   * val analyzeUrl = AnalyzeUrl(url, source = source, coroutineContext = coroutineContext)
   * baseUrl = analyzeUrl.url
   * headerMap.putAll(analyzeUrl.headerMap)
   * if (html.isNullOrEmpty() && analyzeUrl.isPost()) html = analyzeUrl.getStrResponseAwait(useWebView = false).body
   * ```
   * 本地引擎的 `AnalyzeUrl` 没有同步的 `url` / `headerMap` 取值口（`parse` 同步但 @js: URL 规则
   * 求值在 `evaluateUrlRule` 里是异步的），所以改用 `prepareRequest(url)`：它按 `fetch` 同一口径
   * 求值 URL 规则并 `buildRequest`，返回的 `url` / `method` / `headers` 就是上游那三样。
   */
  async initialize(payload: WebInitPayload): Promise<void> {
    this.initialUrl = payload.url;
    const url = payload.url;
    const html = payload.html;
    if (url.trim().length === 0 && html.length === 0) {
      // 上游抛 `NoStackTraceException("url不能为空")`，onError 里 toast `"error\n${localizedMessage}"`。
      this.notifyEffect(webEffectShowMessage(`error\nurl不能为空`));
      return;
    }
    let baseUrl = url;
    let headers: Map<string, string> = new Map<string, string>();
    let resolvedHtml = html;
    try {
      if (url.trim().length > 0) {
        const source: EngineBookSource | null = payload.sourceOrigin.length > 0 ?
          BookSourceRuntime.resolve(payload.sourceOrigin) : null;
        const analyzer = new AnalyzeUrl(source, SourceHttp.getClient());
        analyzer.setRequestTimeout(15000);
        const request = await analyzer.prepareRequest(url);
        if (request.url.length > 0) {
          baseUrl = request.url;
        }
        headers = WebViewModel.headersOf(request.headers);
        // 上游 `if (html.isNullOrEmpty() && analyzeUrl.isPost())`：POST 源要先自己把响应体取回来，
        // 因为 Web 页没法用 GET 复现一次 POST。
        if (resolvedHtml.length === 0 && request.method.toUpperCase() === 'POST') {
          const response = await analyzer.fetch(url);
          if (response.success) {
            resolvedHtml = response.body;
          }
        }
      }
    } catch (error) {
      // 上游 `onError { context.toastOnUi("error\n${it.localizedMessage}") }`，且不回调 success，
      // 于是 `ready` 保持 false、页面停在加载态。
      AppLog.put(`内置网页初始化失败\n${errorText(error)}`);
      this.notifyEffect(webEffectShowMessage(`error\n${errorText(error)}`));
      return;
    }
    this.state = webUiStateModelOf({
      ready: true,
      progress: 0,
      pageTitle: '',
      baseUrl: baseUrl,
      headers: headers,
      html: resolvedHtml,
      sourceName: payload.sourceName,
      sourceOrigin: payload.sourceOrigin,
      sourceType: payload.sourceType,
      sourceVerificationEnable: payload.sourceVerificationEnable,
      refetchAfterSuccess: payload.refetchAfterSuccess,
      cloudflareChallenge: false,
      imageUrlToSave: '',
      pendingDownloadUrl: '',
      pendingDownloadFileName: '',
      currentUrl: baseUrl,
      fallbackTitle: payload.title
    });
    this.notifyState(this.state.clone());
  }

  onIntent(intent: WebIntent): void {
    switch (intent.kind) {
      case WebIntentKind.Refresh:
        this.notifyEffect(webEffectReloadPage());
        break;
      case WebIntentKind.OpenInBrowser:
        this.openInBrowser();
        break;
      case WebIntentKind.CopyUrl:
        this.copyUrl();
        break;
      case WebIntentKind.Confirm:
        this.enqueue((): Promise<void> => this.finishWithVerification());
        break;
      case WebIntentKind.Back:
        this.handleBack();
        break;
      case WebIntentKind.PageFinished:
        this.onPageFinished(intent.textValue, intent.secondValue, intent.thirdValue);
        break;
      case WebIntentKind.ProgressChanged:
        this.mutate((state: WebUiStateModel): void => {
          state.progress = intent.numberValue;
        });
        break;
      case WebIntentKind.UrlIntercepted:
        this.handleUrl(intent.textValue);
        break;
      case WebIntentKind.ImageLongPressed:
        this.mutate((state: WebUiStateModel): void => {
          state.imageUrlToSave = intent.textValue;
        });
        break;
      case WebIntentKind.SaveImage:
        this.enqueue((): Promise<void> => this.saveImage());
        break;
      case WebIntentKind.DismissImageSheet:
        this.mutate((state: WebUiStateModel): void => {
          state.imageUrlToSave = '';
        });
        break;
      case WebIntentKind.DownloadRequested:
        this.onDownloadRequested(intent.textValue, intent.secondValue, intent.thirdValue);
        break;
      case WebIntentKind.StartPendingDownload:
        this.startPendingDownload();
        break;
      case WebIntentKind.ConsumeDownload:
        this.clearPendingDownload();
        break;
      case WebIntentKind.HtmlLoaded:
        this.onHtmlLoaded(intent.textValue);
        break;
      case WebIntentKind.CloudflareProbed:
        this.onCloudflareProbed(intent.textValue);
        break;
      case WebIntentKind.DisableSource:
        this.disableSource();
        break;
      case WebIntentKind.DeleteSource:
        this.deleteSource();
        break;
      default:
        break;
    }
  }

  /**
   * 上游 `:134-140`：`currentUrl?.takeIf { startsWith("http://") || startsWith("https://") } ?: baseUrl`。
   */
  private openInBrowser(): void {
    const current = this.state.currentUrl;
    const externalUrl = (current.startsWith('http://') || current.startsWith('https://')) ? current : this.state.baseUrl;
    if (externalUrl.trim().length === 0) {
      return;
    }
    this.notifyEffect(webEffectOpenExternalUrl(externalUrl));
  }

  /** 上游 `:146-149`：`webView?.url.orEmpty().takeIf { isNotBlank() } ?: baseUrl`，然后 `sendToClip`。 */
  private copyUrl(): void {
    const current = this.state.currentUrl.trim().length > 0 ? this.state.currentUrl : this.state.baseUrl;
    if (current.length === 0) {
      return;
    }
    this.notifyEffect(webEffectCopyText(current));
  }

  /**
   * 上游 `handleBack()`（`:99-105`）：
   * `if (sourceVerificationEnable) finishWithVerification() else finishScreen()`。
   * 上游的「网页能后退就后退」由 `BackHandler`（`:107-114`）在系统返回键上先判
   * `canGoBack() && size > 1`；本地页面在 `onBackPress` 里做同一件事，只有退无可退时才发本 Intent。
   */
  private handleBack(): void {
    if (this.state.sourceVerificationEnable) {
      this.enqueue((): Promise<void> => this.finishWithVerification());
      return;
    }
    this.finishScreen();
  }

  /** 上游 `finishScreen()`（`:87-92`）：先 `checkResult` 唤醒等结果的引擎线程，再 `onFinish()`。 */
  private finishScreen(): void {
    if (this.state.sourceVerificationEnable && this.state.sourceOrigin.length > 0) {
      WebVerificationStore.checkResult(this.state.sourceOrigin);
    }
    this.notifyEffect(webEffectFinish());
  }

  /**
   * 上游 `finishWithVerification()`（`:94-97`）：`val currentWebView = webView ?: return finishScreen()`。
   * 本地页面始终有控制器，只要 `ready` 就能取 outerHTML。
   */
  private async finishWithVerification(): Promise<void> {
    if (!this.state.ready) {
      this.finishScreen();
      return;
    }
    await this.saveVerificationResult();
  }

  /**
   * 上游 `saveVerificationResult(webView, success)`（`WebViewModel.kt:96-131`）：
   * ```
   * if (!sourceVerificationEnable) return success.invoke()
   * if (refetchAfterSuccess) execute { url = intent!!.getStringExtra("url")!!;
   *     html = AnalyzeUrl(url, headerMapF = headerMap, source = ...).getStrResponseAwait(useWebView = false).body;
   *     SourceVerificationHelp.setResult(sourceOrigin, html ?: "") }
   *   .onSuccess { success() }.onError { SourceVerificationHelp.checkResult(sourceOrigin); success() }
   * else webView.evaluateJavascript("document.documentElement.outerHTML") { ... setResult ... }
   * ```
   *
   * `headerMapF = headerMap` 在本地对应 `AnalyzeUrl` 构造函数的第三参 `runtimeSourceHeaders`
   * 加 `useScriptResolvedHeaders()`：这样重取请求带的就是首屏那套头，而不是重新按源规则算一遍。
   */
  private async saveVerificationResult(): Promise<void> {
    if (!this.state.sourceVerificationEnable) {
      this.notifyEffect(webEffectFinish());
      return;
    }
    const origin = this.state.sourceOrigin;
    if (this.state.refetchAfterSuccess) {
      try {
        const source: EngineBookSource | null = origin.length > 0 ? BookSourceRuntime.resolve(origin) : null;
        const analyzer = new AnalyzeUrl(source, SourceHttp.getClient(),
          WebViewModel.headerRecord(this.state.headers));
        analyzer.useScriptResolvedHeaders();
        analyzer.setRequestTimeout(15000);
        const targetUrl = this.initialUrl.length > 0 ? this.initialUrl : this.state.baseUrl;
        const response = await analyzer.fetch(targetUrl);
        if (!response.success) {
          throw new Error(response.error ?? `HTTP ${response.statusCode}`);
        }
        if (origin.length > 0) {
          WebVerificationStore.setResult(origin, response.body, targetUrl);
        }
      } catch (error) {
        AppLog.put(`验证结果重取失败\n${errorText(error)}`);
        // 上游 onError：`checkResult(sourceOrigin)` 唤醒引擎，让它自己再取一次。
        if (origin.length > 0) {
          WebVerificationStore.checkResult(origin);
        }
      }
      this.notifyEffect(webEffectFinish());
      return;
    }
    // 上游 else 分支：取页面当前 HTML 当验证结果。Android 的 `evaluateJavascript` 回调给的是
    // JSON 编码串（所以上游要 `StringEscapeUtils.unescapeJson(it).trim('"')`）；ArkWeb 的
    // `runJavaScript` 直接给字符串，本地不需要再反转义。
    this.awaitingOuterHtml = true;
    this.notifyEffect(webEffectRequestOuterHtml());
  }

  /**
   * 上游 `onPageFinished(view, url)`（`WebViewRouteScreen.kt:233-247`）：
   * ```
   * pageTitle = view.title?.takeIf { it.isNotBlank() && it != url && it != view.url }
   * AndroidCookieManager.getCookie(url)?.let { CookieStore.setCookie(url, it) }
   * if (sourceVerificationEnable) view.evaluateJavascript("!!window._cf_chl_opt") { ... }
   * ```
   * 本地 `WebviewController.fetchCookie(url)` 是异步的，由页面取到后随 Intent 一起回传。
   */
  private onPageFinished(url: string, title: string, cookie: string): void {
    const normalizedTitle = title.trim();
    const nextTitle = (normalizedTitle.length > 0 && normalizedTitle !== url &&
      normalizedTitle !== this.state.currentUrl) ? normalizedTitle : '';
    this.mutate((state: WebUiStateModel): void => {
      state.currentUrl = url;
      state.pageTitle = nextTitle;
    });
    if (cookie.trim().length > 0 && url.length > 0) {
      const scope = this.state.sourceOrigin.length > 0 ? this.state.sourceOrigin : url;
      try {
        CookieStore.forSource(scope).setCookies(url, cookie);
      } catch (error) {
        AppLog.put(`网页 Cookie 回写失败\n${errorText(error)}`);
      }
    }
    if (this.state.sourceVerificationEnable) {
      this.notifyEffect(webEffectProbeCloudflare());
    }
  }

  /**
   * 上游 `handleUrl(uri)`（`:204-231`）：
   * `"http","https" -> false`（放行）；`"legado","yuedu"` → 书源导入或在线导入页；
   * 其余 → `context.openUrl(uri)` 并拦截。
   */
  private handleUrl(rawUrl: string): void {
    const lower = rawUrl.toLowerCase();
    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      return;
    }
    const dispatch = dispatchWebScheme(rawUrl);
    if (dispatch.handled) {
      if (dispatch.importBookSource) {
        this.notifyEffect(webEffectImportBookSource(dispatch.importUrl));
      } else {
        this.notifyEffect(webEffectOpenOnlineImport(rawUrl));
      }
      return;
    }
    this.notifyEffect(webEffectOpenExternalUrl(rawUrl));
  }

  /**
   * 上游 `setDownloadListener`（`:271-281`）：
   * `URLUtil.guessFileName(url, contentDisposition, mimeType)` → `URLDecoder.decode(..., "UTF-8")`。
   * 本地的 `guessFileNameOf` 已在内部做 `decodeURIComponent`，这里不再二次解码
   * （再解一次会把文件名里的 `%` 吃掉）。
   */
  private onDownloadRequested(url: string, contentDisposition: string, mimeType: string): void {
    const fileName = guessFileNameOf(url, contentDisposition, mimeType);
    this.mutate((state: WebUiStateModel): void => {
      state.pendingDownloadUrl = url;
      state.pendingDownloadFileName = fileName;
    });
  }

  /** 上游 `:326-328`：点了提示上的下载动作 → `Download.start(context, url, fileName)`。 */
  private startPendingDownload(): void {
    const url = this.state.pendingDownloadUrl;
    const fileName = this.state.pendingDownloadFileName;
    if (url.length === 0) {
      return;
    }
    this.notifyEffect(webEffectStartDownload(url, fileName));
    this.clearPendingDownload();
  }

  /** 上游 `:329 if (pendingDownload == download) pendingDownload = null`。 */
  private clearPendingDownload(): void {
    this.mutate((state: WebUiStateModel): void => {
      state.pendingDownloadUrl = '';
      state.pendingDownloadFileName = '';
    });
  }

  /**
   * 页面回传 `document.documentElement.outerHTML`。两种来源：
   *   1. 正常加载结束的 HTML 回传（原 `SourceWebPage` 的 `onHtmlLoaded` 用途）；
   *   2. `saveVerificationResult` 不重取分支的验证结果。
   */
  private onHtmlLoaded(html: string): void {
    if (this.awaitingOuterHtml) {
      this.awaitingOuterHtml = false;
      const origin = this.state.sourceOrigin;
      if (origin.length > 0) {
        WebVerificationStore.setResult(origin, html, this.state.currentUrl);
      }
      this.notifyEffect(webEffectFinish());
      return;
    }
    this.mutate((state: WebUiStateModel): void => {
      state.html = html;
    });
  }

  /** 上游 `:243-246`：`"true"` → 记下遇到挑战；挑战消失（`"false"` 且之前为真）→ 收尾。 */
  private onCloudflareProbed(result: string): void {
    if (result === 'true') {
      this.mutate((state: WebUiStateModel): void => {
        state.cloudflareChallenge = true;
      });
      return;
    }
    if (this.state.cloudflareChallenge) {
      this.enqueue((): Promise<void> => this.finishWithVerification());
    }
  }

  /**
   * 上游 `saveImage(webPic)`（`WebViewModel.kt:67-86`）：
   * ```
   * byteArray = webData2bitmap(webPic) ?: throw Throwable("NULL")
   * val success = ImageSaveUtils.saveImageToGallery(context, byteArray, folderName = "Legado")
   * if (!success) throw Throwable("保存到相册失败")
   * onError { ACache.get().remove(imagePathKey); toastOnUi("保存图片失败: ${it.localizedMessage}") }
   * onSuccess { toastOnUi("已保存到相册") }
   * ```
   * 平台差异（用户可见）：HarmonyOS 的 `photoAccessHelper.createAsset` 不能指定相册子目录，
   * 图片落在系统默认相册，没有上游的 `Legado` 目录。
   */
  private async saveImage(): Promise<void> {
    const webPic = this.state.imageUrlToSave;
    this.mutate((state: WebUiStateModel): void => {
      state.imageUrlToSave = '';
    });
    if (webPic.length === 0) {
      return;
    }
    try {
      const bytes = await WebViewModel.imageBytesOf(webPic, this.state.sourceOrigin);
      await WebViewModel.saveBytesToGallery(bytes);
      this.notifyEffect(webEffectShowMessage(Strings.get('saved_to_album', '已保存到相册')));
    } catch (error) {
      this.notifyEffect(webEffectShowMessage(
        `${Strings.get('save_image_failed', '保存图片失败')}: ${errorText(error)}`));
    }
  }

  /** 上游 `disableSource(block)` → `SourceHelp.enableSource(sourceOrigin, sourceType, false)`。 */
  private disableSource(): void {
    const origin = this.state.sourceOrigin;
    const type = this.state.sourceType;
    if (origin.length === 0) {
      return;
    }
    this.enqueue(async (): Promise<void> => {
      const context = appContext();
      if (type === SOURCE_TYPE_RSS) {
        await RssSourceDao.enable(context, origin, false);
      } else {
        await appContainer().bookSource.disableOne(context, origin);
      }
      this.notifyEffect(webEffectShowMessage('书源已禁用'));
    });
  }

  /**
   * 上游 `deleteSource(block)` → `SourceHelp.deleteSource(sourceOrigin, sourceType)`。
   * 连带清理与 `OpenUrlConfirmViewModel.deleteSource` 同口径（`SourceHelp.kt:78-104`）。
   */
  private deleteSource(): void {
    const origin = this.state.sourceOrigin;
    const type = this.state.sourceType;
    if (origin.length === 0) {
      return;
    }
    this.enqueue(async (): Promise<void> => {
      const context = appContext();
      if (type === SOURCE_TYPE_RSS) {
        await RssSourceDao.deleteByUrl(context, origin);
        await RssArticleDao.delete(context, origin);
        await CacheManager.clearSourceVariables(context, origin);
      } else {
        const all: LocalBookSource[] = appContainer().bookSource.getAll();
        const exists = all.some((item: LocalBookSource): boolean => item.bookSourceUrl === origin);
        if (!exists) {
          this.notifyEffect(webEffectShowMessage('该书源已不存在'));
          return;
        }
        await appContainer().bookSource.deleteOne(context, origin);
        await CacheManager.clearSourceVariables(context, origin);
      }
      this.notifyEffect(webEffectShowMessage('书源已删除'));
    });
  }

  /** 状态整体替换，驱动页面刷新。 */
  private mutate(change: (state: WebUiStateModel) => void): void {
    const next = this.state.clone();
    change(next);
    this.state = next;
    this.notifyState(next.clone());
  }

  /** 串行执行并统一兜错（上游 `execute{}.onSuccess{}` 的等价物）。 */
  private enqueue(task: () => Promise<void>): void {
    const running = this.writeChain.then(task).catch((error: Object): void => {
      AppLog.put(`内置网页动作失败\n${errorText(error)}`);
      this.notifyEffect(webEffectShowMessage(errorText(error)));
    });
    this.writeChain = running.then((): void => {}, (_error: Error): void => {});
  }

  /**
   * 上游 `headerMap` 是 `HashMap<String,String>`，不含 Cookie（Cookie 由 CookieManager 与
   * `enabledCookieJar` 管）。本地 `buildRequest` 会把源 Cookie 合进请求头，这里剔掉
   * `Cookie` / `proxy` 两个非网页请求头语义的键，其余原样交给 `loadUrl(url, headers)`。
   */
  private static headersOf(headers: Record<string, string>): Map<string, string> {
    const result: Map<string, string> = new Map<string, string>();
    for (const key of Object.keys(headers)) {
      const lower = key.toLowerCase();
      if (lower === 'cookie' || lower === 'proxy') {
        continue;
      }
      result.set(key, String(headers[key] ?? ''));
    }
    return result;
  }

  private static headerRecord(headers: Map<string, string>): Record<string, string> {
    const record: Record<string, string> = {};
    headers.forEach((value: string, key: string): void => {
      record[key] = value;
    });
    return record;
  }

  /**
   * 上游 `webData2bitmap(data)`：`URLUtil.isValidUrl(data)` 走网络字节，否则按 data URI 取
   * `data.split(",")[1]` 做 Base64 解码。网络分支用 `BookImageService.fetchBytes`：它带着
   * 该源的 Cookie 与 UA，等价于上游那个共用的 `okHttpClient`。
   */
  private static async imageBytesOf(webPic: string, sourceOrigin: string): Promise<Uint8Array> {
    if (WantLauncher.isHttpUrl(webPic)) {
      return await BookImageService.fetchBytes(sourceOrigin, webPic);
    }
    const comma = webPic.indexOf(',');
    const payload = comma >= 0 ? webPic.substring(comma + 1) : webPic;
    const bytes = new util.Base64Helper().decodeSync(payload);
    if (bytes.length === 0) {
      throw new Error('NULL');
    }
    return bytes;
  }

  /**
   * 上游 `ImageSaveUtils.saveImageToGallery(context, bytes, folderName = "Legado")`。
   * 本地照 `components/ReaderImagePreview.ets:170-203` 的写法：ImageSource → PixelMap →
   * ImagePacker(JPEG 100) → `photoAccessHelper.createAsset` → `fileIo` 写入。
   */
  private static async saveBytesToGallery(bytes: Uint8Array): Promise<void> {
    const context = appContext();
    let source: image.ImageSource | undefined = undefined;
    let pixelMap: image.PixelMap | undefined = undefined;
    let packer: image.ImagePacker | undefined = undefined;
    try {
      source = image.createImageSource(bytes.buffer as ArrayBuffer);
      pixelMap = await source.createPixelMap();
      packer = image.createImagePacker();
      const options: image.PackingOption = { format: 'image/jpeg', quality: 100 };
      const packed = await packer.packToData(pixelMap, options);
      const data = new Uint8Array(packed);
      const helper = photoAccessHelper.getPhotoAccessHelper(context);
      const assetUri = await helper.createAsset(photoAccessHelper.PhotoType.IMAGE, 'jpg',
        { title: 'WEB_' + Date.now() });
      const file = fileIo.openSync(assetUri, fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
      try {
        fileIo.writeSync(file.fd, data.buffer);
      } finally {
        fileIo.closeSync(file);
      }
    } finally {
      if (packer !== undefined) {
        await packer.release();
      }
      if (pixelMap !== undefined) {
        await pixelMap.release();
      }
      if (source !== undefined) {
        source.release();
      }
    }
  }
}

/** 空载荷的再导出：页面挂载前要先造一份，避免各处重复写字段。 */
export function emptyWebPayload(): WebInitPayload {
  return emptyWebInitPayload();
}
