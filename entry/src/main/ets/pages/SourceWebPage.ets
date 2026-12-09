// 通用 WebView 页（P9，任务书 13.4）。对齐上游 WebViewRouteScreen/WebViewModel：
// 用于验证码页、源站正文加载、startBrowser 类规则。接受 URL + 可选 HTML 回传回调。
// cookie 由引擎 CookieStore 统一注入（configCookieSync），onPageEnd 回传 document 的 outerHTML。
import { webview } from '@kit.ArkWeb';
import { AppTopBar, TopBarBackButton, TopBarButton } from '../components/TopBar';
import { CookieStore } from '@legado/sourceengine';
import { Strings } from '../lib/Strings';

@Component
export struct SourceWebPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';

  @Prop title: string = Strings.get('source_tab_web_view');
  @Prop url: string = '';
  /**
   * 内联 HTML。上游 `java.showBrowser(url, html, preloadJs, config)` 允许只给 HTML，
   * `BottomWebViewDialog.kt:526` 走 `loadDataWithBaseURL(url, html, "text/html", "utf-8", url)`；
   * 这里用 `loadData` 对齐（baseUrl 由 `loadData` 的 `baseUrl` 参数给同一 url）。
   * 非空时忽略 `url` 的导航，改加载这份 HTML。
   */
  @Prop html: string = '';
  /** 页面加载完成后把完整 HTML 回传；不传则只做浏览。 */
  onHtmlLoaded: (html: string) => void = (_html: string) => {};
  onBack: () => void = () => {};

  private controller: webview.WebviewController = new webview.WebviewController();
  @State private loading: boolean = true;
  @State private pageTitle: string = '';

  aboutToAppear(): void {
    if (this.url.trim().length > 0) {
      const cookie = CookieStore.forSource(this.url).getCookie(this.url);
      if (cookie.trim().length > 0) {
        CookieStore.forSource(this.url).setCookies(this.url, cookie);
      }
    }
  }

  // @BuilderParam 槽位须传 @Builder 方法引用；内联 lambda 直接实例化 struct 会
  // 在运行时变成裸构造函数调用（class constructor cannot called without 'new'）。
  @Builder webNavSlot() {
    TopBarBackButton({ onSelect: () => this.onBack() })
  }

  @Builder webActionsSlot() {
    // 文案取上游 `ui/browser/WebViewRouteScreen.kt:75` 的 `refreshDescription = R.string.refresh`
    // （中文「刷新」）。上游该页顶栏还有「浏览器打开」「拷贝 URL」「确认」三个动作
    // （`:76-78` 的 `open_in_browser` / `copy_url` / `ok`），本地这一页只保留了刷新。
    TopBarButton({ icon: 'web', showDivider: false, accessibilityLabel: Strings.get('refresh'), onSelect: () => {
      // 刷新：重新加载当前 URL。
      if (this.url.trim().length > 0) { this.controller.refresh(); }
    } })
  }

  build() {
    Column() {
      AppTopBar({
        title: this.pageTitle.length > 0 ? this.pageTitle : this.title,
        hasNavigation: true,
        navigationIcon: () => { this.webNavSlot() },
        actions: () => { this.webActionsSlot() }
      })
      if (this.loading) {
        LoadingProgress().width(28).height(28).color(this.themeColorAccent)
      }
      // html 非空时按上游 `loadDataWithBaseURL(url, html, "text/html", "utf-8", url)` 加载：
      // Web 组件的 `src` 只吃 URL，内联 HTML 要等控制器挂上后走 `loadData`。
      if (this.html.length > 0) {
        Web({ src: '', controller: this.controller })
          .javaScriptAccess(true)
          .domStorageAccess(true)
          .width('100%').layoutWeight(1)
          .onControllerAttached(() => {
            this.controller.loadData(this.html, 'text/html', 'utf-8', this.url, this.url);
          })
          .onPageBegin(() => { this.loading = true; })
          .onPageEnd(() => {
            this.loading = false;
            this.pageTitle = this.controller.getTitle();
            this.controller.runJavaScript('document.documentElement.outerHTML')
              .then((html: string) => { this.onHtmlLoaded(html); })
              .catch(() => { /* 跨域或脚本被拦时忽略回传 */ });
          })
      } else {
        Web({ src: this.url, controller: this.controller })
          .javaScriptAccess(true)
          .domStorageAccess(true)
          .width('100%').layoutWeight(1)
          .onPageBegin(() => { this.loading = true; })
          .onPageEnd(() => {
            this.loading = false;
            this.pageTitle = this.controller.getTitle();
            // 回传 HTML：抓 document.documentElement.outerHTML。
            this.controller.runJavaScript('document.documentElement.outerHTML')
              .then((html: string) => { this.onHtmlLoaded(html); })
              .catch(() => { /* 跨域或脚本被拦时忽略回传 */ });
          })
      }
    }
    .width('100%').height('100%')
    .backgroundColor(this.themeAppBackground.length > 0 ? this.themeAppBackground : '#FFFFFF')
  }
}
