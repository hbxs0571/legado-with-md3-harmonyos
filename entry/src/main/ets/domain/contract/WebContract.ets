/**
 * 通用内置网页状态契约。对齐上游三个文件：
 *   - `ui/browser/WebViewModel.kt`（150 行）：页面数据与六个动作（initData / saveImage /
 *     webData2bitmap / saveVerificationResult / disableSource / deleteSource）；
 *   - `ui/browser/WebViewRouteScreen.kt`（332 行）：页面状态、四个顶栏动作、进度条、
 *     长按存图、下载提示、Cloudflare 探测；
 *   - `help/SourceVerificationHelp.kt`（145 行）：验证结果的内存回传（本地见
 *     `bookSource/WebVerificationStore.ets`）。
 *
 * 上游没有 Intent/Effect 层（旧式 ViewModel + Compose 直接改状态）。本地按批5 统一范式补出：
 * 页面状态进 `WebUiState`，用户动作与网页事件各对应一支 Intent，宿主侧动作（关页、复制、
 * 外开、下载、重新取 HTML）经 Effect 交回页面执行——容器不持有 `WebviewController`。
 */
import { SOURCE_TYPE_BOOK } from './SourceInteractionContract';

/**
 * 初始化载荷。对齐上游 `WebViewRouteScreen.kt:83-85` 的
 * `LaunchedEffect(intent) { viewModel.initData(intent) { ready = true } }`：
 * 上游从 Android `Intent` 里取六个 extra，本地改成一个显式对象。
 */
export interface WebInitPayload {
  /** 上游 `intent.getStringExtra("url")`；为空时上游抛 `NoStackTraceException("url不能为空")`。 */
  url: string;
  /** 上游 `intent.getStringExtra("html")`：只给 HTML 不给 URL 的加载方式。 */
  html: string;
  /** 上游 `intent.getStringExtra("title")`：`sourceName` 为空时顶栏用它兜底。 */
  title: string;
  /** 上游 `intent.getStringExtra("sourceName")`。 */
  sourceName: string;
  /** 上游 `intent.getStringExtra("sourceOrigin")`，即书源 key（`bookSourceUrl`）。 */
  sourceOrigin: string;
  /** 上游 `intent.getIntExtra("sourceType", SourceType.book.ordinal)`。 */
  sourceType: number;
  /** 上游 `intent.getBooleanExtra("sourceVerificationEnable", false)`。 */
  sourceVerificationEnable: boolean;
  /** 上游 `intent.getBooleanExtra("refetchAfterSuccess", true)`。 */
  refetchAfterSuccess: boolean;
}

/** 空载荷。 */
export function emptyWebInitPayload(): WebInitPayload {
  return {
    url: '',
    html: '',
    title: '',
    sourceName: '',
    sourceOrigin: '',
    sourceType: SOURCE_TYPE_BOOK,
    sourceVerificationEnable: false,
    refetchAfterSuccess: true
  };
}

/**
 * 页面状态。逐项对应上游：
 *   - `ready`（`WebViewRouteScreen.kt:66`）：`initData` 完成后才渲染 Web；
 *   - `progress`（`:67`）：`onProgressChanged` 写入，0..99 时显示进度条（`:300`）；
 *   - `pageTitle`（`:70`）：`onPageFinished` 里过滤后的标题，空串等价上游 `null`；
 *   - `baseUrl` / `headers` / `html` / `sourceName` / `sourceOrigin` / `sourceType` /
 *     `sourceVerificationEnable` / `refetchAfterSuccess`：`WebViewModel.kt:28-36` 的字段；
 *   - `cloudflareChallenge`（`:69`）：命中 `window._cf_chl_opt` 后置真，再消失即收尾；
 *   - `imageUrlToSave`（`:71`）：长按图片的地址，空串等价上游 `null`（面板关闭）；
 *   - `pendingDownloadUrl` / `pendingDownloadFileName`（`:72` 的 `Pair<String,String>`）；
 *   - `currentUrl`：上游直接读 `webView.url`（`:130`/`:145`），本地容器拿不到控制器，
 *     由页面在页面开始/结束时回报一份镜像。
 */
export interface WebUiState {
  ready: boolean;
  progress: number;
  pageTitle: string;
  baseUrl: string;
  headers: Map<string, string>;
  html: string;
  sourceName: string;
  sourceOrigin: string;
  sourceType: number;
  sourceVerificationEnable: boolean;
  refetchAfterSuccess: boolean;
  cloudflareChallenge: boolean;
  imageUrlToSave: string;
  pendingDownloadUrl: string;
  pendingDownloadFileName: string;
  currentUrl: string;
  /** 上游 `intent.getStringExtra("title")`，顶栏兜底用。 */
  fallbackTitle: string;
}

/** 空状态：未就绪、进度 0、无标题、无验证开关。 */
export function emptyWebUiState(): WebUiState {
  return {
    ready: false,
    progress: 0,
    pageTitle: '',
    baseUrl: '',
    headers: new Map<string, string>(),
    html: '',
    sourceName: '',
    sourceOrigin: '',
    sourceType: SOURCE_TYPE_BOOK,
    sourceVerificationEnable: false,
    refetchAfterSuccess: true,
    cloudflareChallenge: false,
    imageUrlToSave: '',
    pendingDownloadUrl: '',
    pendingDownloadFileName: '',
    currentUrl: '',
    fallbackTitle: ''
  };
}

/**
 * 状态容器用的可变模型。
 *
 * ArkTS 不能对接口做展开拷贝（没有对象 spread），`headers` 是 `Map` 也得逐键复制，
 * 所以这里显式实现 `clone()`，与 `ChangeCoverUiStateModel` 同一手法。
 */
export class WebUiStateModel implements WebUiState {
  ready: boolean = false;
  progress: number = 0;
  pageTitle: string = '';
  baseUrl: string = '';
  headers: Map<string, string> = new Map<string, string>();
  html: string = '';
  sourceName: string = '';
  sourceOrigin: string = '';
  sourceType: number = SOURCE_TYPE_BOOK;
  sourceVerificationEnable: boolean = false;
  refetchAfterSuccess: boolean = true;
  cloudflareChallenge: boolean = false;
  imageUrlToSave: string = '';
  pendingDownloadUrl: string = '';
  pendingDownloadFileName: string = '';
  currentUrl: string = '';
  fallbackTitle: string = '';

  clone(): WebUiStateModel {
    const copy = new WebUiStateModel();
    copy.ready = this.ready;
    copy.progress = this.progress;
    copy.pageTitle = this.pageTitle;
    copy.baseUrl = this.baseUrl;
    copy.headers = new Map<string, string>(this.headers);
    copy.html = this.html;
    copy.sourceName = this.sourceName;
    copy.sourceOrigin = this.sourceOrigin;
    copy.sourceType = this.sourceType;
    copy.sourceVerificationEnable = this.sourceVerificationEnable;
    copy.refetchAfterSuccess = this.refetchAfterSuccess;
    copy.cloudflareChallenge = this.cloudflareChallenge;
    copy.imageUrlToSave = this.imageUrlToSave;
    copy.pendingDownloadUrl = this.pendingDownloadUrl;
    copy.pendingDownloadFileName = this.pendingDownloadFileName;
    copy.currentUrl = this.currentUrl;
    copy.fallbackTitle = this.fallbackTitle;
    return copy;
  }
}

/** 从契约接口值造可 clone 的类实例。 */
export function webUiStateModelOf(state: WebUiState): WebUiStateModel {
  const next = new WebUiStateModel();
  next.ready = state.ready;
  next.progress = state.progress;
  next.pageTitle = state.pageTitle;
  next.baseUrl = state.baseUrl;
  next.headers = new Map<string, string>(state.headers);
  next.html = state.html;
  next.sourceName = state.sourceName;
  next.sourceOrigin = state.sourceOrigin;
  next.sourceType = state.sourceType;
  next.sourceVerificationEnable = state.sourceVerificationEnable;
  next.refetchAfterSuccess = state.refetchAfterSuccess;
  next.cloudflareChallenge = state.cloudflareChallenge;
  next.imageUrlToSave = state.imageUrlToSave;
  next.pendingDownloadUrl = state.pendingDownloadUrl;
  next.pendingDownloadFileName = state.pendingDownloadFileName;
  next.currentUrl = state.currentUrl;
  next.fallbackTitle = state.fallbackTitle;
  return next;
}

/**
 * 意图。逐项对应上游的调用点：
 *   - `Initialize`：`LaunchedEffect(intent) { viewModel.initData(intent) { ready = true } }`（`:83-85`）；
 *   - `Refresh` / `OpenInBrowser` / `CopyUrl` / `Confirm`：顶栏四个动作（`:127-159`）；
 *   - `Back`：`handleBack()`（`:99-105`）；
 *   - `PageFinished` / `ProgressChanged`：WebClient 回调（`:233-260`；上游只覆写了
 *     `onPageFinished` 与 `onProgressChanged`，没有 `onPageStarted` / `onReceivedTitle`，
 *     本地不另造这两个触发点）；
 *   - `UrlIntercepted`：`handleUrl(uri)`（`:204-231`）；
 *   - `ImageLongPressed` / `SaveImage` / `DismissImageSheet`：长按存图（`:262-270`、`:303-317`）；
 *   - `DownloadRequested` / `ConsumeDownload`：下载提示（`:271-281`、`:318-330`）；
 *   - `HtmlLoaded` / `CloudflareProbed`：页面替容器跑的两次 `evaluateJavascript`；
 *   - `DisableSource` / `DeleteSource`：`WebViewModel.kt:133-147` 的两个动作（上游由
 *     `OpenUrlConfirmActivity` 触发，Web 页面上没有入口，本地只保留容器能力）。
 */
export enum WebIntentKind {
  Initialize = 'Initialize',
  Refresh = 'Refresh',
  OpenInBrowser = 'OpenInBrowser',
  CopyUrl = 'CopyUrl',
  Confirm = 'Confirm',
  Back = 'Back',
  PageFinished = 'PageFinished',
  ProgressChanged = 'ProgressChanged',
  UrlIntercepted = 'UrlIntercepted',
  ImageLongPressed = 'ImageLongPressed',
  SaveImage = 'SaveImage',
  DismissImageSheet = 'DismissImageSheet',
  DownloadRequested = 'DownloadRequested',
  StartPendingDownload = 'StartPendingDownload',
  ConsumeDownload = 'ConsumeDownload',
  HtmlLoaded = 'HtmlLoaded',
  CloudflareProbed = 'CloudflareProbed',
  DisableSource = 'DisableSource',
  DeleteSource = 'DeleteSource'
}

/**
 * 意图载荷。所有变体共用同一组字段（未用到的填空值），与 `ChangeCoverIntent` 同风格：
 *   - `textValue`：主文本（URL、标题、图片地址、HTML、`"true"`/`"false"` 探测结果）；
 *   - `secondValue`：次文本（下载时的 `contentDisposition`）；
 *   - `thirdValue`：第三文本（下载时的 `mimetype`）；
 *   - `numberValue`：数值（`ProgressChanged` 的进度）；
 *   - `payload`：初始化载荷。
 */
export interface WebIntent {
  kind: WebIntentKind;
  textValue: string;
  secondValue: string;
  thirdValue: string;
  numberValue: number;
  payload: WebInitPayload;
}

/** 造一支只带 kind 的意图，其余字段填默认值。 */
function bareWebIntent(kind: WebIntentKind): WebIntent {
  return {
    kind: kind,
    textValue: '',
    secondValue: '',
    thirdValue: '',
    numberValue: 0,
    payload: emptyWebInitPayload()
  };
}

export function webIntentInitialize(payload: WebInitPayload): WebIntent {
  const intent = bareWebIntent(WebIntentKind.Initialize);
  intent.payload = payload;
  return intent;
}

export function webIntentRefresh(): WebIntent {
  return bareWebIntent(WebIntentKind.Refresh);
}

export function webIntentOpenInBrowser(): WebIntent {
  return bareWebIntent(WebIntentKind.OpenInBrowser);
}

export function webIntentCopyUrl(): WebIntent {
  return bareWebIntent(WebIntentKind.CopyUrl);
}

export function webIntentConfirm(): WebIntent {
  return bareWebIntent(WebIntentKind.Confirm);
}

export function webIntentBack(): WebIntent {
  return bareWebIntent(WebIntentKind.Back);
}

/**
 * 页面加载结束（上游 `onPageFinished(view, url)`，`WebViewRouteScreen.kt:233-247`）。
 * `textValue` 是 URL，`secondValue` 是标题，`thirdValue` 是 Cookie
 * （上游 `AndroidCookieManager.getInstance().getCookie(url)?.let { CookieStore.setCookie(url, it) }`；
 * 本地 `WebviewController.fetchCookie(url)` 是异步的，只能由页面取到后一起回传）。
 */
export function webIntentPageFinished(url: string, title: string, cookie: string): WebIntent {
  const intent = bareWebIntent(WebIntentKind.PageFinished);
  intent.textValue = url;
  intent.secondValue = title;
  intent.thirdValue = cookie;
  return intent;
}

/** 进度变化（上游 `onProgressChanged`）。 */
export function webIntentProgressChanged(progress: number): WebIntent {
  const intent = bareWebIntent(WebIntentKind.ProgressChanged);
  intent.numberValue = progress;
  return intent;
}

/** 拦截到非 http(s) 链接（上游 `handleUrl(uri)`）。 */
export function webIntentUrlIntercepted(url: string): WebIntent {
  const intent = bareWebIntent(WebIntentKind.UrlIntercepted);
  intent.textValue = url;
  return intent;
}

/** 长按命中图片（上游 `setOnLongClickListener`）。 */
export function webIntentImageLongPressed(url: string): WebIntent {
  const intent = bareWebIntent(WebIntentKind.ImageLongPressed);
  intent.textValue = url;
  return intent;
}

export function webIntentSaveImage(): WebIntent {
  return bareWebIntent(WebIntentKind.SaveImage);
}

export function webIntentDismissImageSheet(): WebIntent {
  return bareWebIntent(WebIntentKind.DismissImageSheet);
}

/**
 * 下载请求（上游 `setDownloadListener`）。
 * `contentDisposition` 与 `mimeType` 用于推算落盘文件名（上游 `URLUtil.guessFileName`）。
 */
export function webIntentDownloadRequested(url: string, contentDisposition: string, mimeType: string): WebIntent {
  const intent = bareWebIntent(WebIntentKind.DownloadRequested);
  intent.textValue = url;
  intent.secondValue = contentDisposition;
  intent.thirdValue = mimeType;
  return intent;
}

/** 下载提示已被处理（上游 `if (pendingDownload == download) pendingDownload = null`）。 */
export function webIntentConsumeDownload(): WebIntent {
  return bareWebIntent(WebIntentKind.ConsumeDownload);
}

/**
 * 点了下载提示上的「下载」按钮（上游 `if (result == SnackbarResult.ActionPerformed)
 * Download.start(context, download.first, download.second)`，`WebViewRouteScreen.kt:326-328`）。
 * 上游用 `SnackbarHostState` 的 action 承接，本地没有 snackbar，改成页面提示条上的按钮。
 */
export function webIntentStartPendingDownload(): WebIntent {
  return bareWebIntent(WebIntentKind.StartPendingDownload);
}

/** 页面回传 `document.documentElement.outerHTML`（上游 `evaluateJavascript` 的回调）。 */
export function webIntentHtmlLoaded(html: string): WebIntent {
  const intent = bareWebIntent(WebIntentKind.HtmlLoaded);
  intent.textValue = html;
  return intent;
}

/** 页面回传 `!!window._cf_chl_opt` 的结果，`'true'` 或 `'false'`。 */
export function webIntentCloudflareProbed(result: string): WebIntent {
  const intent = bareWebIntent(WebIntentKind.CloudflareProbed);
  intent.textValue = result;
  return intent;
}

export function webIntentDisableSource(): WebIntent {
  return bareWebIntent(WebIntentKind.DisableSource);
}

export function webIntentDeleteSource(): WebIntent {
  return bareWebIntent(WebIntentKind.DeleteSource);
}

/**
 * 副作用。容器不持有 `WebviewController`、不弹 UI、不落盘，凡是需要页面或系统能力的动作
 * 都以 Effect 交回宿主：
 *   - `ShowMessage`：Toast（上游 `context.toastOnUi(...)`）；
 *   - `CopyText`：写系统粘贴板（上游 `context.sendToClip(currentUrl)`）；
 *   - `OpenExternalUrl`：交给系统浏览器（上游 `context.openUrl(externalUrl)`）；
 *   - `ReloadPage` / `RequestOuterHtml` / `ProbeCloudflare` / `GoBack`：控制器动作；
 *   - `StartDownload`：落盘下载（上游 `Download.start(context, url, fileName)`）；
 *   - `ImportBookSource` / `OpenOnlineImport`：`legado://` / `yuedu://` 两条分流；
 *   - `Finish`：关闭本页（上游 `onFinish()`）。
 */
export enum WebEffectKind {
  ShowMessage = 'ShowMessage',
  CopyText = 'CopyText',
  OpenExternalUrl = 'OpenExternalUrl',
  ReloadPage = 'ReloadPage',
  RequestOuterHtml = 'RequestOuterHtml',
  ProbeCloudflare = 'ProbeCloudflare',
  StartDownload = 'StartDownload',
  ImportBookSource = 'ImportBookSource',
  OpenOnlineImport = 'OpenOnlineImport',
  GoBack = 'GoBack',
  Finish = 'Finish'
}

export interface WebEffect {
  kind: WebEffectKind;
  message: string;
  text: string;
  url: string;
  fileName: string;
}

function bareWebEffect(kind: WebEffectKind): WebEffect {
  return { kind: kind, message: '', text: '', url: '', fileName: '' };
}

export function webEffectShowMessage(message: string): WebEffect {
  const effect = bareWebEffect(WebEffectKind.ShowMessage);
  effect.message = message;
  return effect;
}

export function webEffectCopyText(text: string): WebEffect {
  const effect = bareWebEffect(WebEffectKind.CopyText);
  effect.text = text;
  return effect;
}

export function webEffectOpenExternalUrl(url: string): WebEffect {
  const effect = bareWebEffect(WebEffectKind.OpenExternalUrl);
  effect.url = url;
  return effect;
}

export function webEffectReloadPage(): WebEffect {
  return bareWebEffect(WebEffectKind.ReloadPage);
}

export function webEffectRequestOuterHtml(): WebEffect {
  return bareWebEffect(WebEffectKind.RequestOuterHtml);
}

export function webEffectProbeCloudflare(): WebEffect {
  return bareWebEffect(WebEffectKind.ProbeCloudflare);
}

export function webEffectStartDownload(url: string, fileName: string): WebEffect {
  const effect = bareWebEffect(WebEffectKind.StartDownload);
  effect.url = url;
  effect.fileName = fileName;
  return effect;
}

export function webEffectImportBookSource(url: string): WebEffect {
  const effect = bareWebEffect(WebEffectKind.ImportBookSource);
  effect.url = url;
  return effect;
}

export function webEffectOpenOnlineImport(url: string): WebEffect {
  const effect = bareWebEffect(WebEffectKind.OpenOnlineImport);
  effect.url = url;
  return effect;
}

export function webEffectGoBack(): WebEffect {
  return bareWebEffect(WebEffectKind.GoBack);
}

export function webEffectFinish(): WebEffect {
  return bareWebEffect(WebEffectKind.Finish);
}

/**
 * `legado://` / `yuedu://` 链接的分流判定，对齐上游 `WebViewRouteScreen.kt:204-231`：
 * ```
 * "legado", "yuedu" -> {
 *     val importUrl = uri.getQueryParameter("src")
 *     val isBookSourceImport = uri.path == "/bookSource" ||
 *         (uri.path == "/importonline" && uri.host.equals("booksource", true))
 *     if (isBookSourceImport && !importUrl.isNullOrBlank()) onImportBookSource(importUrl)
 *     else context.startActivity(Intent(context, OnLineImportActivity::class.java).setData(uri))
 *     true
 * }
 * ```
 *
 * 本地 `Index.ets` 的 `handleOnlineImportUrl`（`:13525-13552`）用 `endsWith('/booksource')`
 * 判定，比上游宽（上游要求 path 精确等于 `/bookSource`，或 host 是 `booksource` 且 path 是
 * `/importonline`）。这里按上游口径返回，不沿用本地那套宽松判定。
 */
export interface WebSchemeDispatch {
  /** 是否属于本页要处理的协议（`legado` / `yuedu`）。 */
  handled: boolean;
  /** 是否需要直接导入书源（`isBookSourceImport && src 非空`）。 */
  importBookSource: boolean;
  /** `?src=` 的值，没有则空串。 */
  importUrl: string;
}

/** 解析 `scheme://host/path?query`，只取本页判定要用的三段。 */
function splitSchemeUrl(rawUrl: string): Map<string, string> {
  const result: Map<string, string> = new Map<string, string>();
  const colon = rawUrl.indexOf('://');
  if (colon < 0) {
    return result;
  }
  result.set('scheme', rawUrl.substring(0, colon).toLowerCase());
  let rest = rawUrl.substring(colon + 3);
  const hashIndex = rest.indexOf('#');
  if (hashIndex >= 0) {
    rest = rest.substring(0, hashIndex);
  }
  let query = '';
  const queryIndex = rest.indexOf('?');
  if (queryIndex >= 0) {
    query = rest.substring(queryIndex + 1);
    rest = rest.substring(0, queryIndex);
  }
  const slashIndex = rest.indexOf('/');
  const host = slashIndex >= 0 ? rest.substring(0, slashIndex) : rest;
  const path = slashIndex >= 0 ? rest.substring(slashIndex) : '';
  result.set('host', host);
  result.set('path', path);
  result.set('query', query);
  return result;
}

/** 从查询串里取一个参数，找不到返回空串。 */
function queryParameter(query: string, name: string): string {
  if (query.length === 0) {
    return '';
  }
  const parts: string[] = query.split('&');
  for (const part of parts) {
    const eq = part.indexOf('=');
    const key = eq >= 0 ? part.substring(0, eq) : part;
    if (key !== name) {
      continue;
    }
    const value = eq >= 0 ? part.substring(eq + 1) : '';
    try {
      return decodeURIComponent(value);
    } catch (error) {
      return value;
    }
  }
  return '';
}

/** 上游 `handleUrl(uri)` 的协议分流。 */
export function dispatchWebScheme(rawUrl: string): WebSchemeDispatch {
  const parts = splitSchemeUrl(rawUrl);
  const scheme = parts.get('scheme') ?? '';
  if (scheme !== 'legado' && scheme !== 'yuedu') {
    return { handled: false, importBookSource: false, importUrl: '' };
  }
  const path = parts.get('path') ?? '';
  const host = parts.get('host') ?? '';
  const importUrl = queryParameter(parts.get('query') ?? '', 'src');
  const isBookSourceImport: boolean = path === '/bookSource' ||
    (path === '/importonline' && host.toLowerCase() === 'booksource');
  return {
    handled: true,
    importBookSource: isBookSourceImport && importUrl.trim().length > 0,
    importUrl: importUrl
  };
}

/**
 * 下载文件名推算，对齐上游 `WebViewRouteScreen.kt:271-281` 用的
 * `URLUtil.guessFileName(url, contentDisposition, mimeType)`。
 *
 * `URLUtil` 是 Android 框架类，上游仓里没有它的实现（`legado-with-MD3` 只调用），
 * 所以这里按该 API 的公开行为重写，**不是逐行移植**。行为顺序：
 *   1. `content-disposition` 里的 `filename*=UTF-8''xxx` / `filename="xxx"` / `filename=xxx`；
 *   2. 上面拿不到就用 URL：先整体 `decodeURIComponent`，切掉 `?` 之后，取最后一段
 *      （URL 以 `/` 结尾时视为没有文件名）；
 *   3. 都没有则兜底 `downloadfile`；
 *   4. 文件名里没有扩展名时按 `mimeType` 补：`text/html` → `.html`、其它 `text/*` → `.txt`、
 *      其余 `.bin`。
 *
 * 与 Android 的差异（用户可见）：`MimeTypeMap` 的完整映射表没有搬过来，只保留上面三条
 * 常见分支，因此 `application/epub+zip` 这类会落到 `.bin`（上游会给 `.epub`）。
 */
export function guessFileNameOf(url: string, contentDisposition: string, mimeType: string): string {
  let fileName: string = guessFromContentDisposition(contentDisposition);
  if (fileName.length === 0) {
    fileName = guessFromUrl(url);
  }
  if (fileName.length === 0) {
    fileName = 'downloadfile';
  }
  // 文件名里可能残留路径分隔符，取最后一段。
  const slash = fileName.lastIndexOf('/');
  if (slash >= 0 && slash < fileName.length - 1) {
    fileName = fileName.substring(slash + 1);
  }
  const dot = fileName.lastIndexOf('.');
  if (dot < 0 || dot >= fileName.length - 1) {
    const base = dot >= 0 ? fileName.substring(0, dot) : fileName;
    return base + extensionForMime(mimeType);
  }
  return fileName;
}

/** 从 `content-disposition` 里取文件名，取不到返回空串。 */
function guessFromContentDisposition(contentDisposition: string): string {
  if (contentDisposition === undefined || contentDisposition === null || contentDisposition.length === 0) {
    return '';
  }
  // RFC 5987：filename*=UTF-8''%E4%B8%AD.txt
  const extended = /filename\*\s*=\s*([^;]+)/i.exec(contentDisposition);
  if (extended !== null) {
    let value = extended[1].trim();
    const quoteIndex = value.indexOf("''");
    if (quoteIndex >= 0) {
      value = value.substring(quoteIndex + 2);
    }
    const unquoted = stripQuotes(value);
    try {
      return decodeURIComponent(unquoted);
    } catch (error) {
      return unquoted;
    }
  }
  const plain = /filename\s*=\s*([^;]+)/i.exec(contentDisposition);
  if (plain !== null) {
    return stripQuotes(plain[1].trim());
  }
  return '';
}

/** 去掉包裹文件名的成对引号。 */
function stripQuotes(value: string): string {
  if (value.length >= 2) {
    const first = value.charAt(0);
    const last = value.charAt(value.length - 1);
    if ((first === '"' && last === '"') || (first === '\'' && last === '\'')) {
      return value.substring(1, value.length - 1);
    }
  }
  return value;
}

/** 从 URL 末段取文件名，取不到返回空串。 */
function guessFromUrl(url: string): string {
  if (url === undefined || url === null || url.length === 0) {
    return '';
  }
  let decoded = url;
  try {
    decoded = decodeURIComponent(url);
  } catch (error) {
    decoded = url;
  }
  const queryIndex = decoded.indexOf('?');
  if (queryIndex > 0) {
    decoded = decoded.substring(0, queryIndex);
  }
  if (decoded.endsWith('/')) {
    return '';
  }
  const slash = decoded.lastIndexOf('/');
  if (slash >= 0 && slash < decoded.length - 1) {
    return decoded.substring(slash + 1);
  }
  return slash < 0 ? decoded : '';
}

/** 按 mimeType 推扩展名，对齐 Android 的三条常见分支。 */
function extensionForMime(mimeType: string): string {
  const lower: string = (mimeType ?? '').toLowerCase();
  if (lower.length === 0) {
    return '.bin';
  }
  if (lower === 'text/html') {
    return '.html';
  }
  if (lower.startsWith('text/')) {
    return '.txt';
  }
  return '.bin';
}
