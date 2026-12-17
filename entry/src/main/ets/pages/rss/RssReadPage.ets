/**
 * RSS 阅读页。
 *
 * 上游：app/src/main/java/io/legado/app/ui/rss/read/RssReadRouteScreen.kt（593 行）
 *     + ReadRssViewModel.kt（392 行）+ RssReadWebController.kt（540 行）
 *     + RssJsExtensions.kt（210 行）+ RedirectPolicy.kt（27 行）。
 *
 * 与上游的形态对应：
 * - 内容来源五分支（`ReadRssViewModel.initData`）：起始页 / 收藏或已存文章 / openUrl /
 *   无正文规则的网页 / 有正文规则走 `Rss.getContent`。
 * - `clHtml` 四段注入：preloadJs 的 JS_URL、startJs、style/startStyle、默认图片与 body 样式。
 * - 顶栏：返回 + 刷新 + 收藏（起始页除外）+ 更多（分享 / 朗读 / 登录 / 重定向策略 / 日志 / 浏览器打开）。
 * - 重定向策略六档，与上游 `handleRedirect` 的判定逐一对应。
 * - JS 桥 `legadoRss`：对齐上游 `RssJsExtensions.open(name, url, title, origin)` 六分支，
 *   其中 `explore` 分支就是上游 `RssJsExtensions.kt:197` 的 ExploreShow 入口。
 */
import { webview } from '@kit.ArkWeb';
import { AppTopBar, TopBarBackButton, TopBarButton } from '../../components/TopBar';
import { AppAlertDialog } from '../../components/AppAlertDialog';
import { AppGlyph } from '../../components/AppGlyph';
import { SPACE_12, SPACE_16, SPACE_4, SPACE_8 } from '../../components/UiTokens';
import { BODY_MEDIUM, BODY_SMALL, LABEL_MEDIUM, TITLE_SMALL } from '../../components/typography/TypographyTokens';
import { CookieStore } from '@legado/sourceengine';
import { RssArticle } from '../../model/RssArticle';
import { ReadRssViewModel } from '../../viewmodel/ReadRssViewModel';
import { ReadRssUiState, ReadRssEffect,
  readRssIntentInit, readRssIntentRefresh, readRssIntentAddFavorite,
  readRssIntentUpdateRedirectPolicy, readRssIntentOpenUrl,
  readRssIntentReadAloud, readRssIntentStopReadAloud,
  readRssIntentSaveImage } from '../../domain/contract/ReadRssContract';
import { RssService } from '../../bookSource/RssService';
import { RssSourceRules, RssSourceRulesParser } from '../../bookSource/RssSourceRules';
import {
  RssRedirectPolicy,
  RSS_REDIRECT_POLICIES,
  rssRedirectPolicyTitle
} from '../../bookSource/RssRedirectPolicy';
import { AppLog } from '../../lib/AppLog';
import { Strings } from '../../lib/Strings';
import { htmlToPlainText } from '../../lib/HtmlFormatter';

/** 上游 `BLANK_HTML`。 */
const BLANK_HTML: string = 'about:blank';

/**
 * JS 桥对象。方法体默认空实现，页面 `aboutToAppear` 里换成真回调 ——
 * 与 `entry/src/main/ets/components/RichIntro.ets` 的 `IntroBridge` 同款做法，
 * 避免桥在页面未就绪时被网页提前触发导致崩溃。
 */
export class RssJsBridge {
  /** 上游 `open(name, url, title, origin)` 的统一入口。 */
  open: (name: string, url: string, title: string, origin: string) => void =
    (_name: string, _url: string, _title: string, _origin: string): void => {};
  /** 上游 `JsExtensions.getString`。 */
  getString: (rule: string, content: string, isUrl: boolean) => string =
    (_rule: string, _content: string, _isUrl: boolean): string => '';
  /** 上游 `JsExtensions.getStringList`，返回 JSON 数组字符串。 */
  getStringList: (rule: string, content: string, isUrl: boolean) => string =
    (_rule: string, _content: string, _isUrl: boolean): string => '[]';
  /** 上游 `JsExtensions.getSource()`，返回源 JSON。 */
  getSource: () => string = (): string => '';
}

@Component
export struct RssReadPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorOnSurfaceVariant') themeColorOnSurfaceVariant: string = '#45464F';
  @StorageProp('themeColorSurfaceContainerLow') themeColorSurfaceContainerLow: string = '#F1F2F7';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#FBF8FD';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @StorageProp('themeAppBackground') themeAppBackground: string = '';

  /** 标题（来自列表页）。 */
  @Prop title: string = '';
  /** 源地址。 */
  @Prop origin: string = '';
  /** 文章链接；空串表示没有具体文章。 */
  @Prop link: string = '';
  /** 直开地址；非空时优先于 link（对齐上游 `ReadRssArgs.openUrl`）。 */
  @Prop openUrl: string = '';
  /** 是否起始页（源的 startHtml）。 */
  @Prop startPage: boolean = false;
  onBack: () => void = () => {};
  /** JS 桥里的 `explore` 分支：打开 ExploreShow（上游 `createExploreShowIntent`）。 */
  onOpenExploreShow: (title: string, sourceUrl: string, exploreUrl: string) => void =
    (_title: string, _sourceUrl: string, _exploreUrl: string) => {};
  /** JS 桥里的 `sort` 分支：跳到另一个分类。 */
  onOpenSort: (sortName: string, sortUrl: string) => void =
    (_sortName: string, _sortUrl: string) => {};
  /** JS 桥里的 `search` 分支：按关键词搜索。 */
  onOpenSearch: (key: string, sourceUrl: string) => void =
    (_key: string, _sourceUrl: string) => {};

  @State private rules: RssSourceRules = RssSourceRulesParser.parse('');
  @State private article: RssArticle | undefined = undefined;
  /**
   * 内联 HTML 正文。
   *
   * 必须挂 `@Watch`：正文是异步取回来的（`loadArticleThenDecide` → `findByLink` →
   * `afterArticleResolved`），而 `Web.onControllerAttached` 只在组件挂载时触发一次，
   * 那一刻 `content` 还是空串，`loadData('')` 之后不会再有第二次加载 —— 表现为
   * 顶栏标题正常、正文区整块空白。上游是 Compose 状态驱动，content 变了自动重组，
   * 这里用 watch 手动补一次 loadData 达到同样效果。
   */
  @State @Watch('onContentChanged') private content: string = '';
  @State private pageTitle: string = '';
  @State private webProgress: number = 100;
  @State private showMenu: boolean = false;
  @State private showRedirectMenu: boolean = false;
  @State private showLog: boolean = false;
  @State private redirectPolicy: RssRedirectPolicy = 'ALLOW_ALL';
  @State private pendingRedirect: string = '';
  @State private pendingRedirectFrom: string = '';
  @State private askRedirectVisible: boolean = false;
  @State private starred: boolean = false;
  /** 上游 `isSpeakingState`（ReadRssViewModel.kt:85-86）：朗读中时菜单项显示「停止朗读」。 */
  @State private isSpeaking: boolean = false;
  /** 上游 `imageUrlToSave`（RssReadWebController.kt:464-484）：长按图片暂存的地址。 */
  @State private imageUrlToSave: string = '';
  @State private logText: string = '';
  @State private loadError: string = '';

  /** 业务状态容器（对齐上游 VM/Screen 分工）：业务状态归 VM，WebView 瞬态留页面。 */
  private readonly vm: ReadRssViewModel = new ReadRssViewModel();

  private controller: webview.WebviewController = new webview.WebviewController();
  private bridge: RssJsBridge = new RssJsBridge();
  /**
   * 直开 URL（AnalyzeUrl 等价物）：非空时不用内联 HTML，改为直接加载该地址。
   *
   * 与 `loadedDirectly` 都必须 `@State`：它们在 `afterArticleResolved` 里是**异步**
   * 赋值的，普通成员变量不会触发重渲染，`build()` 的分支判断就永远停在初始态，
   * 表现为「正文规则为空 → 本该直载网页」时页面全白。
   */
  @State private directUrl: string = '';
  /** 已解析出的正文来源是否走 WebView 直载（上游 `_urlState` 非空）。 */
  @State private loadedDirectly: boolean = false;
  /** Web 组件是否已挂载出 controller（`loadData` 必须在挂载后调用）。 */
  private webAttached: boolean = false;

  aboutToAppear(): void {
    const context = this.getUIContext().getHostContext() ?? undefined;
    if (context !== undefined) {
      this.vm.attachContext(context);
    }
    this.vm.bindStateSink((state: ReadRssUiState) => this.applyState(state));
    this.vm.bindEffectSink((effect: ReadRssEffect) => {
      if (effect.kind === 'Toast' && effect.message.length > 0) {
        this.toast(effect.message);
      } else if (effect.kind === 'Finish') {
        // 上游 `viewModel.refresh { webView?.reload() }`：finish 回调是 reload，不是关页。
        this.controller.refresh();
      }
    });
    this.bindBridge();
    this.vm.onIntent(readRssIntentInit({
      title: this.title,
      origin: this.origin,
      link: this.link,
      openUrl: this.openUrl,
      startPage: this.startPage
    }));
  }

  aboutToDisappear(): void {
    this.vm.dispose();
  }

  /** VM 快照 → 页面 @State 镜像（WebView 状态仍由页面持有）。 */
  private applyState(state: ReadRssUiState): void {
    this.rules = state.rules;
    this.article = state.article;
    this.content = state.content;
    this.pageTitle = state.pageTitle;
    this.starred = state.starred;
    this.redirectPolicy = state.redirectPolicy;
    this.isSpeaking = state.isSpeaking;
    this.directUrl = state.directUrl;
    this.loadedDirectly = state.loadedDirectly;
    this.loadError = state.loadError;
  }

  /** 正文异步到达后补一次 loadData（见 `content` 字段上的注释）。 */
  private onContentChanged(): void {
    if (this.loadedDirectly || this.content.length === 0 || !this.webAttached) {
      return;
    }
    this.loadInlineContent();
  }

  /** 把当前 `content` 交给 WebView；baseUrl 按 `loadWithBaseUrl` 决定。 */
  private loadInlineContent(): void {
    const baseUrl = this.rules.loadWithBaseUrl
      ? RssService.absoluteUrl(this.origin, this.article?.link ?? '')
      : BLANK_HTML;
    this.controller.loadData(this.content, 'text/html', 'UTF-8',
      baseUrl.length > 0 ? baseUrl : BLANK_HTML);
  }

  /**
   * 取 WebView 当前文档全文朗读。
   *
   * 对齐上游 `RssReadRouteScreen.kt:358-364`：
   * 上游用 evaluateJavascript 取 document.documentElement.outerHTML，再 unescapeJson +
   * 去首尾引号 + `Jsoup.parse().text()` 交给 readAloud。本地用 `runJavaScript` 取同一内容，
   * `htmlToPlainText` 等价 `Jsoup.parse().text()`，`unwrapJsonString` 兼容上游那一步的
   * 转义外壳；取不到或空白时退到内联正文，仍为空则提示。
   */
  private readAloudFromWeb(): void {
    this.controller.runJavaScript('document.documentElement.outerHTML').then((value: string): void => {
      let text = htmlToPlainText(this.unwrapJsonString(value));
      if (text.length === 0) {
        text = htmlToPlainText(this.content);
      }
      if (text.length === 0) {
        this.toast('暂无可朗读的内容');
        return;
      }
      this.vm.onIntent(readRssIntentReadAloud(text));
    }).catch((): void => {
      // runJavaScript 失败时退回内联正文（防御性兜底，未实测触发条件）。
      const text = htmlToPlainText(this.content);
      if (text.length === 0) {
        this.toast('暂无可朗读的内容');
        return;
      }
      this.vm.onIntent(readRssIntentReadAloud(text));
    });
  }

  /**
   * 拆掉 evaluateJavascript 风格的 JSON 字符串外壳，对齐上游
   * `StringEscapeUtils.unescapeJson(it).replace("^\"|\"$".toRegex(), "")`（:361）。
   * 鸿蒙 runJavaScript 的返回形态本轮未实测；本函数只在首尾都恰好是引号且能被
   * JSON.parse 解出字符串时才解包，对 outerHTML（以 `<html>` 开头）不会误伤，
   * 作为兼容两种返回形态的兜底。
   */
  private unwrapJsonString(value: string): string {
    const trimmed = value.trim();
    if (trimmed.length < 2 || trimmed.charAt(0) !== '"' || trimmed.charAt(trimmed.length - 1) !== '"') {
      return value;
    }
    try {
      const parsed: string = JSON.parse(trimmed) as string;
      return parsed.length > 0 ? parsed : value;
    } catch (_error) {
      return value;
    }
  }

  /** 换掉桥上的空实现（对齐 `RichIntro.aboutToAppear` 的做法）。 */
  private bindBridge(): void {
    this.bridge.open = (name: string, url: string, title: string, origin: string): void => {
      this.handleJsOpen(name, url, title, origin);
    };
    this.bridge.getSource = (): string => JSON.stringify(this.rules);
  }

  /** 上游 `RssJsExtensions.open(name, url, title, origin)` 六分支。 */
  private handleJsOpen(name: string, url: string, title: string, origin: string): void {
    if (name === 'explore') {
      // 上游 `RssJsExtensions.kt:191-206`：
      //   val toSource = origin?.let { appDb.bookSourceDao.getBookSource(o) }
      //       ?: (source as? BookSource) ?: return@launch
      // 即**用 JS 传进来的 origin 去查书源**，而不是用当前 RSS 源的地址 ——
      // RSS 源本身不是 BookSource，回退分支必然落空，所以 origin 为空时上游直接
      // 不跳转。本地此前误传 `this.origin`（RSS 源地址），结果 ExploreShow 拿着
      // sspai.com 去书源表里找不到，显示「找不到这本书的书源」。
      if (origin.length === 0) {
        AppLog.put(`RSS JS 桥 explore 分支缺少 origin，按上游语义不跳转（title=${title}）`);
        return;
      }
      this.showMenu = false;
      this.onOpenExploreShow(title, origin, url);
      return;
    }
    if (name === 'sort') {
      // 上游：url 是 JSON 对象则直接用，否则 `{title: url}`。
      if (url.trim().startsWith('{')) {
        this.onOpenSort('', url);
      } else {
        this.onOpenSort(title, url);
      }
      return;
    }
    if (name === 'rss') {
      // 上游：先查收藏/文章，再按 link 打开；本地直接换成当前页目标（经 VM 统一置 urlState）。
      this.vm.onIntent(readRssIntentOpenUrl(url));
      return;
    }
    if (name === 'search') {
      this.onOpenSearch(url, origin.length > 0 ? origin : this.origin);
      return;
    }
    if (name === 'login') {
      this.vm.onIntent(readRssIntentOpenUrl(url));
      return;
    }
    // 其余（含 `book` 等书源侧动作）本地无对应页面，记日志不静默。
    AppLog.put(`RSS JS 桥收到未支持的动作：${name}`);
  }

  /** 收藏当前文章（对齐上游 `addFavorite`，业务已移入 VM）。 */
  private addFavorite(): void {
    this.vm.onIntent(readRssIntentAddFavorite());
  }

  /** 重定向判定；对齐上游 `handleRedirect` 六策略。返回 true 表示拦截。 */
  private shouldBlockRedirect(target: string): boolean {
    const current = this.controller.getUrl();
    const crossOrigin = !this.sameOrigin(current, target);
    if (this.redirectPolicy === 'ALLOW_ALL') {
      return false;
    }
    if (this.redirectPolicy === 'BLOCK_ALL') {
      this.toast('已阻止重定向');
      return true;
    }
    if (this.redirectPolicy === 'BLOCK_CROSS_ORIGIN') {
      if (crossOrigin) { this.toast('已阻止跨域重定向'); }
      return crossOrigin;
    }
    if (this.redirectPolicy === 'ASK_SAME_DOMAIN_BLOCK_CROSS') {
      if (crossOrigin) {
        this.toast('已阻止域外跳转');
        return true;
      }
      this.askRedirect(current, target);
      return true;
    }
    if (this.redirectPolicy === 'ASK_CROSS_ORIGIN') {
      if (!crossOrigin) { return false; }
      this.askRedirect(current, target);
      return true;
    }
    // ASK_ALWAYS
    this.askRedirect(current, target);
    return true;
  }

  private askRedirect(from: string, to: string): void {
    this.pendingRedirectFrom = from;
    this.pendingRedirect = to;
    this.askRedirectVisible = true;
  }

  /** 同源判定：只比 host（上游用 `Uri.parse` 的 host 比对）。 */
  private sameOrigin(left: string, right: string): boolean {
    const hostOf = (raw: string): string => {
      const schemeEnd = raw.indexOf('://');
      if (schemeEnd < 0) { return ''; }
      const rest = raw.slice(schemeEnd + 3);
      let end = rest.length;
      const slash = rest.indexOf('/');
      const query = rest.indexOf('?');
      const hash = rest.indexOf('#');
      if (slash >= 0 && slash < end) { end = slash; }
      if (query >= 0 && query < end) { end = query; }
      if (hash >= 0 && hash < end) { end = hash; }
      const hostPort = rest.slice(0, end);
      const colon = hostPort.indexOf(':');
      return colon >= 0 ? hostPort.slice(0, colon) : hostPort;
    };
    const leftHost = hostOf(left);
    const rightHost = hostOf(right);
    if (leftHost.length === 0 || rightHost.length === 0) { return false; }
    return leftHost === rightHost;
  }

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  /**
   * 上游 `RssReadWebController.kt:464-484`：长按命中图片后弹选项面板，
   * 单个「保存」动作 → `viewModel.saveImage(webPic)`。
   */
  private onImageLongPressed(imageUrl: string): void {
    this.imageUrlToSave = imageUrl;
  }

  @Builder
  imageOptionSheet() {
    Column() {
      Text(Strings.get('select_operation'))
        .fontSize(TITLE_SMALL).fontWeight(FontWeight.Medium)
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
          const imageUrl = this.imageUrlToSave;
          this.imageUrlToSave = '';
          this.vm.onIntent(readRssIntentSaveImage(imageUrl));
        })
      }
      .width('100%').padding({ top: 12 })
      Row().width('100%').height(24)
    }
    .width('100%').padding({ left: 16, right: 16, top: 16 })
  }

  private updateRedirectPolicy(policy: RssRedirectPolicy): void {
    this.redirectPolicy = policy;
    this.showRedirectMenu = false;
    // 业务（写回源 redirectPolicy 列）已移入 VM，对齐上游 `updateRssSourceRedirectPolicy`。
    this.vm.onIntent(readRssIntentUpdateRedirectPolicy(policy));
  }

  private loadLog(): void {
    const entries = AppLog.getAll();
    const lines: string[] = [];
    for (let index = 0; index < entries.length && index < 200; index++) {
      lines.push(entries[index].message);
    }
    this.logText = lines.join('\n');
    this.showLog = true;
  }

  @Builder
  navSlot() {
    TopBarBackButton({ onSelect: () => this.onBack() })
  }

  @Builder
  topActions() {
    TopBarButton({
      icon: 'profileRefresh',
      accessibilityLabel: Strings.get('refresh'),
      onSelect: () => {
        // 上游 :303-310：singleUrl 直接 reload，否则 refresh{reload}。
        if (this.rules.singleUrl) {
          this.controller.refresh();
        } else {
          this.vm.onIntent(readRssIntentRefresh());
        }
      }
    })
    if (!this.startPage) {
      TopBarButton({
        icon: this.starred ? 'star' : 'bookmark',
        accessibilityLabel: Strings.get('favorite'),
        onSelect: () => this.addFavorite()
      })
    }
    TopBarButton({
      icon: 'more',
      accessibilityLabel: '更多',
      onSelect: () => { this.showMenu = !this.showMenu; }
    })
  }

  @Builder
  menuItem(label: string, action: () => void) {
    Text(label)
      .fontSize(BODY_MEDIUM)
      .fontColor(this.themeColorTextPrimary)
      .width('100%')
      .padding({ top: SPACE_12, bottom: SPACE_12 })
      .textAlign(TextAlign.Start)
      .onClick(action)
  }

  /** 更多菜单七项；顺序对齐上游 `RssReadRouteScreen`。 */
  @Builder
  menuSheet() {
    Column({ space: SPACE_4 }) {
      this.menuItem(Strings.get('share'), () => {
        this.showMenu = false;
        const url = this.controller.getUrl();
        const target = url.length > 0 ? url : (this.article?.link ?? '');
        if (target.length === 0) {
          this.toast('链接为空');
          return;
        }
        this.toast(`链接：${target}`);
      })
      this.menuItem(Strings.get(this.isSpeaking ? 'aloud_stop' : 'read_aloud'), () => {
        this.showMenu = false;
        // 对齐上游 RssReadRouteScreen.kt:353-366：朗读中则停止，否则取
        // document.documentElement.outerHTML → Jsoup.parse().text() → viewModel.readAloud。
        if (this.isSpeaking) {
          this.vm.onIntent(readRssIntentStopReadAloud());
        } else {
          this.readAloudFromWeb();
        }
      })
      if ((this.rules.loginUrl ?? '').length > 0) {
        this.menuItem(Strings.get('login'), () => {
          this.showMenu = false;
          this.directUrl = this.rules.loginUrl ?? '';
          this.loadedDirectly = true;
        })
      }
      this.menuItem('重定向策略', () => {
        this.showMenu = false;
        this.showRedirectMenu = true;
      })
      this.menuItem(Strings.get('log'), () => {
        this.showMenu = false;
        this.loadLog();
      })
      this.menuItem(Strings.get('open_in_browser'), () => {
        this.showMenu = false;
        const url = this.controller.getUrl();
        if (url.length === 0) {
          this.toast('链接为空');
          return;
        }
        this.toast(`链接：${url}`);
      })
    }
    .width('100%')
    .padding(SPACE_16)
    .backgroundColor(this.themeColorSurfacePrimary)
    .borderRadius({ topLeft: 28, topRight: 28 })
  }

  @Builder
  redirectSheet() {
    Column({ space: SPACE_4 }) {
      Text('重定向策略')
        .fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary)
        .width('100%').padding({ bottom: SPACE_8 }).textAlign(TextAlign.Start)
      ForEach(RSS_REDIRECT_POLICIES, (policy: RssRedirectPolicy) => {
        Row() {
          Text(rssRedirectPolicyTitle(policy))
            .fontSize(BODY_MEDIUM)
            .fontColor(policy === this.redirectPolicy ? this.themeColorAccent : this.themeColorTextPrimary)
            .layoutWeight(1)
            .textAlign(TextAlign.Start)
          if (policy === this.redirectPolicy) {
            AppGlyph({ name: 'profileCheck', glyphSize: 18, tint: this.themeColorAccent })
          }
        }
        .width('100%')
        .padding({ top: SPACE_12, bottom: SPACE_12 })
        .onClick(() => this.updateRedirectPolicy(policy))
      }, (policy: RssRedirectPolicy) => policy)
    }
    .width('100%')
    .padding(SPACE_16)
    .backgroundColor(this.themeColorSurfacePrimary)
    .borderRadius({ topLeft: 28, topRight: 28 })
  }

  @Builder
  logSheet() {
    Column({ space: SPACE_8 }) {
      Row() {
        Text(Strings.get('log')).fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary)
          .layoutWeight(1).textAlign(TextAlign.Start)
        Text('关闭').fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
          .onClick(() => { this.showLog = false; })
      }
      .width('100%')
      Scroll() {
        Text(this.logText.length > 0 ? this.logText : Strings.get('no_logs'))
          .fontSize(BODY_SMALL)
          .fontColor(this.themeColorOnSurfaceVariant)
          .width('100%')
          .textAlign(TextAlign.Start)
      }
      .width('100%')
      .constraintSize({ maxHeight: 480 })
    }
    .width('100%')
    .padding(SPACE_16)
    .backgroundColor(this.themeColorSurfacePrimary)
    .borderRadius({ topLeft: 28, topRight: 28 })
  }

  build() {
    Stack() {
      Column() {
        AppTopBar({
          title: this.pageTitle.length > 0 ? this.pageTitle : Strings.get('rss'),
          hasNavigation: true,
          navigationIcon: () => { this.navSlot() },
          actions: () => { this.topActions() }
        })
        if (this.webProgress >= 0 && this.webProgress <= 99) {
          Progress({ value: this.webProgress, total: 100, type: ProgressType.Linear })
            .width('100%').height(2).color(this.themeColorAccent)
        }
        if (this.loadError.length > 0) {
          Column() {
            Text(this.loadError).fontSize(BODY_MEDIUM).fontColor(this.themeColorOnSurfaceVariant)
              .textAlign(TextAlign.Center)
          }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center).padding(SPACE_16)
        } else if (this.loadedDirectly) {
          // 直载：src 用真实地址，cookie 由引擎 CookieStore 注入。
          Web({ src: this.directUrl, controller: this.controller })
            .javaScriptAccess(this.rules.enableJs)
            .domStorageAccess(true)
            .javaScriptProxy({
              object: this.bridge,
              name: 'legadoRss',
              methodList: ['open', 'getString', 'getStringList', 'getSource'],
              controller: this.controller
            })
            .width('100%').layoutWeight(1)
            .onPageBegin(() => { this.webProgress = 0; })
            .onProgressChange((event) => { this.webProgress = event.newProgress; })
            .onPageEnd(() => {
              this.webProgress = 100;
              const webTitle = this.controller.getTitle();
              if (webTitle.length > 0 && webTitle !== BLANK_HTML) {
                this.pageTitle = webTitle;
              }
              this.syncCookies();
              if ((this.rules.injectJs ?? '').length > 0) {
                this.controller.runJavaScript(this.rules.injectJs ?? '').catch(() => {});
              }
            })
            .onLoadIntercept((event) => this.shouldBlockRedirect(event.data.getRequestUrl()))
            .onContextMenuShow((event) => {
              if (!event.param.existsImageContents()) {
                return false;
              }
              const imageUrl = event.param.getSourceUrl();
              if (imageUrl.length === 0) {
                return false;
              }
              this.onImageLongPressed(imageUrl);
              return true;
            })
        } else {
          // 内联 HTML：走 loadData，baseUrl 按 `loadWithBaseUrl` 决定。
          Web({ src: '', controller: this.controller })
            .javaScriptAccess(this.rules.enableJs)
            .domStorageAccess(true)
            .javaScriptProxy({
              object: this.bridge,
              name: 'legadoRss',
              methodList: ['open', 'getString', 'getStringList', 'getSource'],
              controller: this.controller
            })
            .width('100%').layoutWeight(1)
            .onControllerAttached(() => {
              this.webAttached = true;
              // 正文可能已经先到（同步路径：description 直接可用），此时立即加载；
              // 还没到则由 `onContentChanged` 补上。
              if (this.content.length > 0) {
                this.loadInlineContent();
              }
            })
            .onPageEnd(() => {
              this.webProgress = 100;
              const webTitle = this.controller.getTitle();
              if (webTitle.length > 0 && webTitle !== BLANK_HTML) {
                this.pageTitle = webTitle;
              }
              if ((this.rules.injectJs ?? '').length > 0) {
                this.controller.runJavaScript(this.rules.injectJs ?? '').catch(() => {});
              }
            })
            .onContextMenuShow((event) => {
              if (!event.param.existsImageContents()) {
                return false;
              }
              const imageUrl = event.param.getSourceUrl();
              if (imageUrl.length === 0) {
                return false;
              }
              this.onImageLongPressed(imageUrl);
              return true;
            })
        }
      }
      .width('100%')
      .height('100%')

      if (this.showMenu) {
        Column() {
          Blank().layoutWeight(1).width('100%').accessibilityLevel('no').onClick(() => { this.showMenu = false; })
          this.menuSheet()
        }.width('100%').height('100%')
      }
      if (this.showRedirectMenu) {
        Column() {
          Blank().layoutWeight(1).width('100%').accessibilityLevel('no').onClick(() => { this.showRedirectMenu = false; })
          this.redirectSheet()
        }.width('100%').height('100%')
      }
      if (this.showLog) {
        Column() {
          Blank().layoutWeight(1).width('100%').accessibilityLevel('no').onClick(() => { this.showLog = false; })
          this.logSheet()
        }.width('100%').height('100%')
      }
      if (this.askRedirectVisible) {
        Column() {
          AppAlertDialog({
            title: '重定向请求',
            text: `是否允许页面跳转？\n\n来源：${this.pendingRedirectFrom.length > 0 ? this.pendingRedirectFrom : '未知'}\n目标：${this.pendingRedirect}`,
            confirmText: '允许',
            dismissText: Strings.get('refuse'),
            onConfirm: () => {
              this.askRedirectVisible = false;
              this.controller.loadUrl(this.pendingRedirect);
              this.pendingRedirect = '';
            },
            onDismiss: () => {
              this.askRedirectVisible = false;
              this.pendingRedirect = '';
            }
          })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor('#66000000')
      }
      // 长按存图面板宿主必须常驻（bindSheet 绑定时值为 true 才弹，见 SourceWebPage 同款做法）。
      // 必须是 Stack 的子节点：@Entry 组件 build 只允许单一根，不能与 Stack 并列。
      Column().width(0).height(0)
        .bindSheet(this.imageUrlToSave.length > 0, this.imageOptionSheet(), {
          height: SheetSize.FIT_CONTENT,
          dragBar: true,
          showClose: false,
          onDisappear: () => { this.imageUrlToSave = ''; }
        })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.themeAppBackground.length > 0
      ? Color.Transparent
      : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
  }

  /** 把 WebView 里的 cookie 回写进引擎 CookieStore（对齐上游 `onPageFinished` 回写）。 */
  private syncCookies(): void {
    const url = this.controller.getUrl();
    if (url.length === 0) {
      return;
    }
    webview.WebCookieManager.fetchCookie(url)
      .then((cookie: string) => {
        if (cookie.length > 0) {
          CookieStore.setCookies(url, cookie);
        }
      })
      .catch(() => { /* 跨域或未就绪时忽略 */ });
  }
}
