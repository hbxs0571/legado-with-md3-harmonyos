// 通用内置网页页（对齐上游 `ui/browser/WebViewRouteScreen.kt` 332 行 + `ui/browser/WebViewModel.kt` 150 行）。
//
// 本文件是**纯视图**：状态全部来自 `viewmodel/WebViewModel.ets`（`WebUiStateModel`），
// 交互只发 `WebIntent`。页面自己保留三样东西：
//   1. `WebviewController` 与 ArkWeb 的 SDK 属性（上游在 `VisibleWebViewCompose` 的
//      `onCreated { createdWebView.apply { settings... } }` 里直接设 WebSettings）；
//   2. `onLoadIntercept` / `onContextMenuShow` / `onDownloadStart` 这类只能在组件上挂的回调；
//   3. 长按存图的底部选项面板排版（上游 `OptionSheet` 是 UI 层组件）。
//
// 容器动作（刷新、返回、取 outerHTML、探测 Cloudflare）以 Effect 回到这里执行，结果再作为
// Intent 送回容器——容器不持有控制器。
import { webview } from '@kit.ArkWeb';
import { pasteboard } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';
import { AppTopBar, TopBarBackButton, TopBarButton } from '../components/TopBar';
import { AppGlyph } from '../components/AppGlyph';
import { LABEL_MEDIUM, TITLE_MEDIUM } from '../components/typography/TypographyTokens';
import { Strings } from '../lib/Strings';
import { AppLog } from '../lib/AppLog';
import { WantLauncher } from '../lib/WantLauncher';
import { DownloadService } from '../background/DownloadService';
import { WebViewModel } from '../viewmodel/WebViewModel';
import {
  WebEffect,
  WebEffectKind,
  WebInitPayload,
  WebIntent,
  WebUiStateModel,
  emptyWebInitPayload,
  webIntentBack,
  webIntentCloudflareProbed,
  webIntentConfirm,
  webIntentConsumeDownload,
  webIntentCopyUrl,
  webIntentDownloadRequested,
  webIntentDismissImageSheet,
  webIntentHtmlLoaded,
  webIntentImageLongPressed,
  webIntentOpenInBrowser,
  webIntentPageFinished,
  webIntentProgressChanged,
  webIntentRefresh,
  webIntentSaveImage,
  webIntentStartPendingDownload,
  webIntentUrlIntercepted
} from '../domain/contract/WebContract';

/** `document.documentElement.outerHTML`：上游 `evaluateJavascript` 的同一段脚本。 */
const OUTER_HTML_SCRIPT: string = 'document.documentElement.outerHTML';
/** 上游 `WebViewRouteScreen.kt:243` 的 `evaluateJavascript("!!window._cf_chl_opt")`。 */
const CLOUDFLARE_SCRIPT: string = '!!window._cf_chl_opt';

@Component
export struct SourceWebPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';

  /**
   * 入参对应上游 `MainIntent.createWebViewIntent(...)` 的八个 extra
   * （`MainIntent.kt:91-114`）。宿主（`Index.ets`）在 `openSourceWeb` 一处统一填。
   */
  @Prop @Watch('onPayloadChanged') url: string = '';
  /**
   * 内联 HTML。上游 `startBrowser(source, url, title, saveResult, refetchAfterSuccess, html)`
   * 允许只给 HTML（`SourceVerificationHelp.kt:98-119`），此时用
   * `loadDataWithBaseURL(baseUrl, html, "text/html", "utf-8", baseUrl)` 加载。
   */
  @Prop @Watch('onPayloadChanged') html: string = '';
  @Prop @Watch('onPayloadChanged') fallbackTitle: string = '';
  @Prop @Watch('onPayloadChanged') sourceName: string = '';
  @Prop @Watch('onPayloadChanged') sourceOrigin: string = '';
  @Prop sourceType: number = 0;
  /** 上游 `saveResult`：true 表示这是「取验证结果」的网页，确认时把 HTML 交回引擎。 */
  @Prop @Watch('onPayloadChanged') sourceVerificationEnable: boolean = false;
  /** 上游 `refetchAfterSuccess`：确认后是「容器重取一遍」还是「取当前页面 HTML」。 */
  @Prop refetchAfterSuccess: boolean = true;
  /**
   * 宿主返回键转发计数。ArkUI 的 `onBackPress` 只挂在 @Entry 页面上，本 struct 由 `Index.ets`
   * 条件挂载、收不到系统返回键（同 `Index.ets:16726` 对书源编辑页的说明），所以宿主在
   * `handleSystemBack` 里递增这个值，页面据此先试网页后退、退无可退才发 `Back`。
   */
  @Prop @Watch('onBackRevisionChanged') backRevision: number = 0;
  /** 关页（上游 `onFinish`）。 */
  onBack: () => void = () => {};
  /** 上游 `handleUrl` 的 `legado://import/bookSource` 分支 → 宿主打开书源管理并带 URL 导入。 */
  onImportBookSource: (url: string) => void = (_url: string) => {};
  /** 其余 `legado://import/...` → 宿主走在线导入页。 */
  onOpenOnlineImport: (url: string) => void = (_url: string) => {};

  private controller: webview.WebviewController = new webview.WebviewController();
  private model: WebViewModel | undefined = undefined;
  @State private state: WebUiStateModel = new WebUiStateModel();
  /** 存图选项面板的显隐（由 `state.imageUrlToSave` 派生，见 `onStateChanged`）。 */
  @State private imageSheetVisible: boolean = false;
  /** 已处理过的返回键计数，避免 `@Watch` 初值触发一次空转发。 */
  private handledBackRevision: number = 0;

  aboutToAppear(): void {
    const model = new WebViewModel();
    this.model = model;
    model.bindStateSink((state: WebUiStateModel): void => { this.onStateChanged(state); });
    model.bindEffectSink((effect: WebEffect): void => { this.onEffect(effect); });
    model.bindFinishAction((): void => { this.onBack(); });
    model.initialize(this.payload());
  }

  aboutToDisappear(): void {
    this.model?.dispose();
    this.model = undefined;
  }

  /** 上游 `MainIntent` 的八个 extra → 容器入参。 */
  private payload(): WebInitPayload {
    const payload = emptyWebInitPayload();
    payload.url = this.url;
    payload.html = this.html;
    payload.title = this.fallbackTitle;
    payload.sourceName = this.sourceName;
    payload.sourceOrigin = this.sourceOrigin;
    payload.sourceType = this.sourceType;
    payload.sourceVerificationEnable = this.sourceVerificationEnable;
    payload.refetchAfterSuccess = this.refetchAfterSuccess;
    return payload;
  }

  private onPayloadChanged(): void {
    if (this.model !== undefined) {
      this.model.initialize(this.payload());
    }
  }

  private onBackRevisionChanged(): void {
    if (this.backRevision === this.handledBackRevision) {
      return;
    }
    this.handledBackRevision = this.backRevision;
    // 上游 `BackHandler`（`WebViewRouteScreen.kt:107-114`）：网页能后退且历史多于一条时后退，
    // 否则才走 `handleBack()`（验证页 → 收尾，普通页 → 关页）。
    if (this.state.ready && this.controller.accessBackward()) {
      this.controller.backward();
      return;
    }
    this.dispatch(webIntentBack());
  }

  private onStateChanged(state: WebUiStateModel): void {
    this.state = state;
    const shouldShowImageSheet = state.imageUrlToSave.length > 0;
    if (shouldShowImageSheet !== this.imageSheetVisible) {
      this.imageSheetVisible = shouldShowImageSheet;
    }
  }

  private dispatch(intent: WebIntent): void {
    this.model?.onIntent(intent);
  }

  /** 顶栏标题：上游 `pageTitle ?: sourceName.ifBlank { title ?: loadingText }`。 */
  private displayTitle(): string {
    if (this.state.pageTitle.length > 0) {
      return this.state.pageTitle;
    }
    if (this.state.sourceName.length > 0) {
      return this.state.sourceName;
    }
    if (this.state.fallbackTitle.length > 0) {
      return this.state.fallbackTitle;
    }
    return Strings.get('loading');
  }

  /** 入口 URL：内联 HTML 时 `src` 留空，等控制器挂上后走 `loadData`。 */
  private webSrc(): string {
    return this.state.html.length > 0 ? '' : this.state.baseUrl;
  }

  /** `loadUrl(url, headers)` 的入参形态（`@ohos.web.webview.d.ts:44-62` 的 `WebHeader`）。 */
  private webHeaders(): Array<webview.WebHeader> {
    const result: Array<webview.WebHeader> = [];
    this.state.headers.forEach((value: string, key: string): void => {
      result.push({ headerKey: key, headerValue: value });
    });
    return result;
  }

  private hostContext(): common.UIAbilityContext | undefined {
    return this.getUIContext().getHostContext() as common.UIAbilityContext | undefined;
  }

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  private async copyToClipboard(text: string): Promise<void> {
    try {
      const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
      await pasteboard.getSystemPasteboard().setData(data);
      // 上游 `Context.sendToClip` 是 `setPrimaryClip` + `longToastOnUi(R.string.copy_complete)`。
      this.toast(Strings.get('copy_complete'));
    } catch (error) {
      AppLog.put(`拷贝 URL 失败\n${error instanceof Error ? error.message : String(error)}`);
    }
  }

  private async openExternal(url: string): Promise<void> {
    const opened = await WantLauncher.openUrl(this.hostContext(), url);
    if (!opened) {
      // 上游 `Context.openUrl` 的 catch：`toastOnUi(e.localizedMessage ?: "open url error")`。
      this.toast(Strings.get('can_not_open'));
    }
  }

  /**
   * 容器交回的动作。控制器相关的四支（刷新 / 返回 / 取 outerHTML / 探测 Cloudflare）在这里执行，
   * 结果作为 Intent 送回容器；其余是纯宿主动作（剪贴板、外开、下载、导入、关页）。
   */
  private onEffect(effect: WebEffect): void {
    switch (effect.kind) {
      case WebEffectKind.ShowMessage:
        this.toast(effect.message);
        break;
      case WebEffectKind.CopyText:
        this.copyToClipboard(effect.text);
        break;
      case WebEffectKind.OpenExternalUrl:
        this.openExternal(effect.url);
        break;
      case WebEffectKind.ReloadPage:
        this.controller.refresh();
        break;
      case WebEffectKind.RequestOuterHtml:
        this.runScript(OUTER_HTML_SCRIPT);
        break;
      case WebEffectKind.ProbeCloudflare:
        this.runScript(CLOUDFLARE_SCRIPT);
        break;
      case WebEffectKind.StartDownload:
        this.startDownload(effect.url, effect.fileName);
        break;
      case WebEffectKind.ImportBookSource:
        this.onImportBookSource(effect.url);
        break;
      case WebEffectKind.OpenOnlineImport:
        this.onOpenOnlineImport(effect.url);
        break;
      case WebEffectKind.GoBack:
        this.controller.backward();
        break;
      case WebEffectKind.Finish:
        this.onBack();
        break;
      default:
        break;
    }
  }

  /**
   * 取页面脚本结果。`RequestOuterHtml` 回 `HtmlLoaded`、`ProbeCloudflare` 回 `CloudflareProbed`，
   * 两支共用同一段 `runJavaScript`（上游分别是 `evaluateJavascript(...) { }` 的两个回调）。
   */
  private runScript(script: string): void {
    this.controller.runJavaScript(script)
      .then((result: string): void => {
        if (script === OUTER_HTML_SCRIPT) {
          this.dispatch(webIntentHtmlLoaded(result));
        } else {
          this.dispatch(webIntentCloudflareProbed(result));
        }
      })
      .catch((error: Object): void => {
        // 跨域或脚本被拦：上游 `evaluateJavascript` 回调也会拿到 null，这里按空串回传，
        // 让容器走同一分支（存图/验证的失败原因由容器统一提示）。
        AppLog.put(`网页脚本执行失败\n${error instanceof Error ? error.message : String(error)}`);
        if (script === OUTER_HTML_SCRIPT) {
          this.dispatch(webIntentHtmlLoaded(''));
        } else {
          this.dispatch(webIntentCloudflareProbed('false'));
        }
      });
  }

  /** 上游 `:326-327`：`Download.start(context, download.first, download.second)`。 */
  private async startDownload(url: string, fileName: string): Promise<void> {
    const context = this.hostContext();
    if (context === undefined) {
      return;
    }
    const started = await DownloadService.start(context, url, fileName);
    if (!started) {
      this.toast(Strings.get('error'));
    }
  }

  // @BuilderParam 槽位须传 @Builder 方法引用；内联 lambda 直接实例化 struct 会
  // 在运行时变成裸构造函数调用（class constructor cannot called without 'new'）。
  @Builder webNavSlot() {
    TopBarBackButton({ onSelect: () => { this.dispatch(webIntentBack()); } })
  }

  /**
   * 上游顶栏四个动作（`WebViewRouteScreen.kt:127-159`）：刷新、浏览器打开、拷贝 URL、确认。
   * 图标取 `Icons.Default.Refresh/OpenInBrowser/ContentCopy/Check`；本地 `AppGlyphName` 没有
   * `open_in_new`，用语义最接近的 `'link'`（上游该按钮就是「用外部浏览器打开这个链接」）。
   */
  @Builder webActionsSlot() {
    Row() {
      TopBarButton({
        icon: 'profileRefresh', accessibilityLabel: Strings.get('refresh'),
        onSelect: () => { this.dispatch(webIntentRefresh()); }
      })
      TopBarButton({
        icon: 'link', accessibilityLabel: Strings.get('open_in_browser'),
        onSelect: () => { this.dispatch(webIntentOpenInBrowser()); }
      })
      TopBarButton({
        icon: 'contentCopy', accessibilityLabel: Strings.get('copy_url'),
        onSelect: () => { this.dispatch(webIntentCopyUrl()); }
      })
      TopBarButton({
        icon: 'profileCheck', showDivider: false, accessibilityLabel: Strings.get('ok'),
        onSelect: () => { this.dispatch(webIntentConfirm()); }
      })
    }
  }

  /**
   * 长按图片的选项面板，对齐上游 `OptionSheet(show = imageUrlToSave != null, title = select_operation)`
   * + 单个 `OptionCard(icon = Save, text = save_action)`（`WebViewRouteScreen.kt:303-317`）。
   */
  @Builder ImageOptionSheet() {
    Column() {
      Text(Strings.get('select_operation'))
        .fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium)
        .fontColor(this.themeColorTextPrimary)
        .maxLines(1).width('100%').textAlign(TextAlign.Center)
        .padding({ left: 56, right: 56 })
      Row() {
        Column() {
          AppGlyph({ name: 'profileSave', glyphSize: 32, tint: this.themeColorAccent })
          Text(Strings.get('action_save'))
            .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary)
            .maxLines(1).margin({ top: 8 })
        }
        .width('100%').height(100)
        .justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
        .backgroundColor(this.themeColorSurfacePrimary).borderRadius(12)
        .onClick(() => {
          this.imageSheetVisible = false;
          this.dispatch(webIntentSaveImage());
        })
      }
      .width('100%').padding({ top: 12 })
      // 上游 `OptionSheet.kt:49` 在卡片流之后有 `Spacer(height = 24.dp)`。
      Row().width('100%').height(24)
    }
    .width('100%').padding({ left: 16, right: 16, top: 16 })
  }

  /** 下载提示。上游用带动作钮的 Snackbar（`WebViewRouteScreen.kt:318-330`）；本地没有 snackbar
   *  组件（提示统一走 toast），带动作的这一档按 `SubscriptionSubPages.ets:869-893` 的既有做法
   *  用对话框承载：正文是文件名，动作钮文案沿用上游 `download`。 */
  private showDownloadPrompt(url: string, fileName: string): void {
    this.getUIContext().showAlertDialog({
      title: fileName,
      message: url,
      autoCancel: true,
      primaryButton: { value: Strings.get('cancel'), action: () => { this.dispatch(webIntentConsumeDownload()); } },
      secondaryButton: {
        value: Strings.get('action_download'),
        action: () => { this.dispatch(webIntentStartPendingDownload()); }
      }
    });
  }

  build() {
    Column() {
      AppTopBar({
        title: this.displayTitle(),
        hasNavigation: true,
        navigationIcon: () => { this.webNavSlot() },
        actions: () => { this.webActionsSlot() }
      })
      // 上游 `:300 if (progress in 0..99) AppLinearProgressIndicator(Modifier.fillMaxWidth())`。
      if (this.state.progress >= 0 && this.state.progress <= 99) {
        Progress({ value: this.state.progress, total: 100, type: ProgressType.Linear })
          .width('100%').height(3).color(this.themeColorAccent)
      }
      // 上游 `:166 if (ready)` 才渲染 WebView；未 ready 时内容区是空的。本地沿用原页面的
      // LoadingProgress 占位，让「正在求值 URL 规则 / 正在取 POST 响应体」这一段有可见反馈。
      if (this.state.ready) {
        Web({ src: this.webSrc(), controller: this.controller })
          // 上游 `settings.javaScriptEnabled = true`。
          .javaScriptAccess(true)
          // 上游 `settings.domStorageEnabled = true`。
          .domStorageAccess(true)
          // 上游 `settings.mixedContentMode = MIXED_CONTENT_ALWAYS_ALLOW`。
          .mixedMode(MixedMode.All)
          // 上游 `settings.useWideViewPort / loadWithOverviewMode / builtInZoomControls = true`
          // （`displayZoomControls = false` 在 ArkWeb 里由 `zoomAccess` 一并决定）。
          .zoomAccess(true)
          // 上游 `settings.allowContentAccess = true`：允许 content:// 资源。ArkWeb 对应的开关是
          // `fileAccess`（允许访问本地文件与内容提供者），是平台能给出的最接近语义。
          .fileAccess(true)
          .width('100%').layoutWeight(1)
          .onControllerAttached(() => {
            // 上游 `viewModel.headerMap[AppConst.UA_NAME]?.let { userAgentString = it }`。
            const ua = this.state.headers.get('User-Agent') ?? this.state.headers.get('user-agent');
            if (ua !== undefined && ua.length > 0) {
              this.controller.setCustomUserAgent(ua);
            }
            // 上游 `:282-295`：有 HTML 走 `loadDataWithBaseURL(baseUrl, html, ...)`，
            // 否则 `loadUrl(baseUrl, headerMap)`。
            if (this.state.html.length > 0) {
              this.controller.loadData(this.state.html, 'text/html', 'utf-8',
                this.state.baseUrl, this.state.baseUrl);
              return;
            }
            const headers = this.webHeaders();
            if (this.state.baseUrl.length > 0 && headers.length > 0) {
              this.controller.loadUrl(this.state.baseUrl, headers);
            }
          })
          .onProgressChange((event) => {
            this.dispatch(webIntentProgressChanged(event.newProgress));
          })
          .onPageEnd((event) => {
            // 上游 `onPageFinished` 里取 `view.title` 与 `AndroidCookieManager.getCookie(url)`；
            // ArkWeb 的 cookie 要单独问 `WebCookieManager`，同步接口即可。
            let cookie = '';
            try {
              cookie = webview.WebCookieManager.fetchCookieSync(event.url);
            } catch (error) {
              AppLog.put(`读取网页 Cookie 失败\n${error instanceof Error ? error.message : String(error)}`);
            }
            this.dispatch(webIntentPageFinished(event.url, this.controller.getTitle(), cookie));
          })
          // 上游 `shouldOverrideUrlLoading` 两个重载都走 `handleUrl`：http(s) 放行，其余拦截。
          .onLoadIntercept((event) => {
            const target = event.data.getRequestUrl();
            if (/^https?:\/\//i.test(target)) {
              return false;
            }
            this.dispatch(webIntentUrlIntercepted(target));
            return true;
          })
          // 上游 `setOnLongClickListener`（`:262-270`）：只认图片，取 `result.extra` 当图片地址。
          .onContextMenuShow((event) => {
            if (!event.param.existsImageContents()) {
              return false;
            }
            const imageUrl = event.param.getSourceUrl();
            if (imageUrl.length === 0) {
              return false;
            }
            this.dispatch(webIntentImageLongPressed(imageUrl));
            return true;
          })
          // 上游 `setDownloadListener`（`:271-281`）：先记下来，再弹带「下载」动作的提示。
          .onDownloadStart((event) => {
            this.dispatch(webIntentDownloadRequested(event.url, event.contentDisposition, event.mimetype));
            this.showDownloadPrompt(event.url, event.url.substring(event.url.lastIndexOf('/') + 1));
          })
          // 上游 `onReceivedSslError { handler?.proceed() }`：内置网页只用于取验证结果与浏览，
          // 不做证书校验（与上游一致）。
          .onSslErrorEventReceive((event) => {
            event.handler.handleConfirm();
          })
      } else {
        Column() {
          LoadingProgress().width(28).height(28).color(this.themeColorAccent)
        }
        .width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
      }
      // 长按存图面板：`bindSheet` 的宿主必须常驻，否则 `bindSheet` 绑定时值已为 true 不会弹出
      // （同 `Index.ets:19046-19048` 对登录弹层的说明）。
      Column().width(0).height(0)
        .bindSheet(this.imageSheetVisible, this.ImageOptionSheet(), {
          height: SheetSize.FIT_CONTENT,
          dragBar: true,
          showClose: false,
          onDisappear: () => {
            this.imageSheetVisible = false;
            this.dispatch(webIntentDismissImageSheet());
          }
        })
    }
    .width('100%').height('100%')
    .backgroundColor(this.themeAppBackground.length > 0 ? this.themeAppBackground : '#FFFFFF')
  }
}
