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
import { RssReadRecord } from '../../model/RssReadRecord';
import { RssSource } from '../../model/RssSource';
import { RssArticleRepository } from '../../data/repository/RssArticleRepository';
import { RssReadRecordRepository } from '../../data/repository/RssReadRecordRepository';
import { RssSourceRepository } from '../../data/repository/RssSourceRepository';
import { RssService } from '../../bookSource/RssService';
import { RssSourceRules, RssSourceRulesParser } from '../../bookSource/RssSourceRules';
import {
  RssRedirectPolicy,
  RSS_REDIRECT_POLICIES,
  rssRedirectPolicyFrom,
  rssRedirectPolicyTitle
} from '../../bookSource/RssRedirectPolicy';
import { AppLog } from '../../lib/AppLog';
import { appContainer } from '../../di/AppContainer';
import { Strings } from '../../lib/Strings';

/** 上游 `BLANK_HTML`。 */
const BLANK_HTML: string = 'about:blank';
/** 上游 `clHtml` 注入的默认样式（逐字照抄）。 */
const DEFAULT_CONTENT_STYLE: string =
  'img{max-width:100% !important; width:auto; height:auto;}' +
  ' video{object-fit:fill; max-width:100% !important; width:auto; height:auto;}' +
  ' body{word-wrap:break-word; height:auto;max-width:100%; width:auto;}';
/** 上游 `WebJsExtensions.JS_URL` 在本地的等价物：注入 preloadJs 的虚拟脚本地址。 */
const RSS_PRELOAD_JS_URL: string = 'https://legado.local/rss-preload.js';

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
  @State private logText: string = '';
  @State private loadError: string = '';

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
    this.bindBridge();
    this.initData();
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

  /** 换掉桥上的空实现（对齐 `RichIntro.aboutToAppear` 的做法）。 */
  private bindBridge(): void {
    this.bridge.open = (name: string, url: string, title: string, origin: string): void => {
      this.handleJsOpen(name, url, title, origin);
    };
    this.bridge.getSource = (): string => JSON.stringify(this.rules);
  }

  /** 对齐上游 `ReadRssViewModel.initData` 五分支。 */
  private initData(): void {
    const context = this.getUIContext().getHostContext() ?? undefined;
    if (context === undefined || this.origin.length === 0) {
      this.loadError = '缺少订阅源';
      return;
    }
    appContainer().rssSource.load(context).then(() => {
      const all: RssSource[] = appContainer().rssSource.getAll();
      let found: RssSource | undefined = undefined;
      for (let index = 0; index < all.length; index++) {
        if (all[index].sourceUrl === this.origin) {
          found = all[index];
          break;
        }
      }
      const rules = found === undefined
        ? RssSourceRulesParser.parse('')
        : RssSourceRulesParser.fromSource(found);
      this.rules = rules;
      this.redirectPolicy = rssRedirectPolicyFrom(rules.redirectPolicy);
      this.pageTitle = this.title.length > 0
        ? this.title
        : (rules.sourceName.length > 0 ? rules.sourceName : this.origin);
      // 分支一：起始页 → 解析 startHtml。
      if (this.startPage) {
        this.content = this.resolveStartHtml();
        return;
      }
      // 分支二：有 link → 先查收藏/已存文章。
      if (this.link.length > 0) {
        this.loadArticleThenDecide();
        return;
      }
      // 分支三：openUrl 非空 → 直接加载。
      if (this.openUrl.length > 0) {
        this.directUrl = this.openUrl;
        this.loadedDirectly = true;
        return;
      }
      // 分支四：无正文规则 → 直接加载源地址。
      if ((rules.ruleContent ?? '').length === 0) {
        this.directUrl = this.origin;
        this.loadedDirectly = true;
        return;
      }
      // 分支五：造临时文章走正文规则。
      const temp: RssArticle = {
        origin: this.origin,
        link: this.origin,
        sort: '',
        title: rules.sourceName,
        order: 0,
        // RssArticle.group 是落库字段，上游 `RssArticle.kt:24` 的
        // `@ColumnInfo(defaultValue = "默认分组")` 就是这串字面量，不走资源表。
        group: '默认分组',
        read: false,
        type: 0,
        durPos: 0
      };
      this.article = temp;
      this.loadContent(temp);
    }).catch((error: Error) => {
      this.loadError = error.message;
    });
  }

  /** 分支二：先查已存文章 / 阅读记录，再决定用 description 还是走正文规则。 */
  private loadArticleThenDecide(): void {
    const context = this.getUIContext().getHostContext() ?? undefined;
    if (context === undefined) {
      return;
    }
    appContainer().rssArticle.findByLink(context, this.origin, this.link)
      .then((stored: RssArticle | undefined) => {
        if (stored === undefined) {
          // 库里没有：造临时文章，走正文规则或直接加载。
          const temp: RssArticle = {
            origin: this.origin,
            link: this.link,
            sort: '',
            title: this.title,
            order: 0,
            // 同上一处：落库字段，保持上游 `RssArticle.kt:24` 的字面量。
            group: '默认分组',
            read: false,
            type: 0,
            durPos: 0
          };
          this.article = temp;
          this.afterArticleResolved(temp);
          return;
        }
        this.article = stored;
        this.afterArticleResolved(stored);
      })
      .catch((error: Error) => {
        this.loadError = error.message;
      });
  }

  /** 对齐上游：description 非空直接用，否则 ruleContent 非空走正文规则，否则直接加载 link。 */
  private afterArticleResolved(article: RssArticle): void {
    const description = article.description ?? '';
    if (description.length > 0) {
      this.content = this.clHtml(description);
      return;
    }
    const ruleContent = this.rules.ruleContent ?? '';
    if (ruleContent.length > 0) {
      this.loadContent(article);
      return;
    }
    this.directUrl = RssService.absoluteUrl(article.origin, article.link);
    this.loadedDirectly = true;
  }

  /** 走正文规则抓正文；对齐上游 `loadContent`。 */
  private loadContent(article: RssArticle): void {
    RssService.getContent(article, this.rules)
      .then((body: string) => {
        // 上游成功后把 description 回写进库，下次列表/详情直接用。
        const context = this.getUIContext().getHostContext() ?? undefined;
        if (context !== undefined) {
          const updated: RssArticle = {
            origin: article.origin,
            link: article.link,
            sort: article.sort,
            title: article.title,
            order: article.order,
            group: article.group,
            read: article.read,
            type: article.type,
            durPos: article.durPos,
            content: body
          };
          if (article.pubDate !== undefined) { updated.pubDate = article.pubDate; }
          if (article.description !== undefined) { updated.description = article.description; }
          if (article.image !== undefined) { updated.image = article.image; }
          if (article.variable !== undefined) { updated.variable = article.variable; }
          appContainer().rssArticle.update(context, updated)
            .catch((error: Error) => AppLog.put('RSS 正文回写失败', error));
        }
        this.content = this.clHtml(body);
      })
      .catch((error: Error) => {
        this.content = `<html><body><p>加载正文失败</p><pre>${error.message}</pre></body></html>`;
      });
  }

  /** 上游 `resolveStartHtml`：`@js:` / `<js>` 前缀求值，否则原样。 */
  private resolveStartHtml(): string {
    const raw = this.rules.startHtml ?? '';
    if (raw.startsWith('@js:')) {
      return this.evalSourceScript(raw.slice(4));
    }
    if (raw.startsWith('<js>')) {
      const inner = raw.endsWith('</js>') ? raw.slice(4, raw.length - 5) : raw.slice(4);
      return this.evalSourceScript(inner);
    }
    return raw;
  }

  /**
   * 求值源的 `@js:` 片段。
   *
   * 上游用 Rhino `source.evalJS(...)`；本地没有可用的同步脚本求值入口
   * （引擎 `JsRuntime` 是手写表达式求值器，`BookSourceScriptRunner` 是异步的），
   * 这里退化为「原样返回」，与上游在脚本为空时的行为一致；非空脚本的情况
   * 记一条日志，避免静默。
   */
  private evalSourceScript(script: string): string {
    if (script.trim().length === 0) {
      return '';
    }
    AppLog.put('RSS 起始页 @js: 脚本未求值（本地无同步脚本求值入口）');
    return '';
  }

  /**
   * 上游 `clHtml` 四段注入。
   * ① 起始页有 preloadJs 且 HTML 未含 JS_URL → 在 `<head>` 后插脚本地址；
   * ② 起始页有 startJs → `</body>` 前插 `<script>`；
   * ③ style/startStyle 非空 → 包 `<style>`；
   * ④ 都没有 → 注入默认图片与 body 样式。
   */
  private clHtml(body: string): string {
    let html = body;
    const preloadJs = this.rules.preloadJs ?? '';
    const startJs = this.rules.startJs ?? '';
    const startStyle = this.rules.startStyle ?? '';
    const style = this.rules.style ?? '';

    if (this.startPage && preloadJs.length > 0 && html.indexOf(RSS_PRELOAD_JS_URL) < 0) {
      const scriptTag = `<script src="${RSS_PRELOAD_JS_URL}"></script>`;
      const headIndex = html.indexOf('<head>');
      if (headIndex >= 0) {
        const insertAt = headIndex + 6;
        html = html.slice(0, insertAt) + scriptTag + html.slice(insertAt);
      } else {
        html = `<head>${scriptTag}</head>${html}`;
      }
    }
    if (this.startPage && startJs.length > 0) {
      const scriptTag = `<script>${startJs}</script>`;
      const bodyEnd = html.lastIndexOf('</body>');
      if (bodyEnd >= 0) {
        html = html.slice(0, bodyEnd) + scriptTag + html.slice(bodyEnd);
      } else {
        html = html + scriptTag;
      }
    }
    const appliedStyle = this.startPage && startStyle.length > 0 ? startStyle : style;
    if (appliedStyle.length > 0) {
      const styleTag = `<style>${appliedStyle}</style>`;
      const headIndex = html.indexOf('<head>');
      if (headIndex >= 0) {
        const insertAt = headIndex + 6;
        return html.slice(0, insertAt) + styleTag + html.slice(insertAt);
      }
      return styleTag + html;
    }
    // 默认样式：上游在没有自定义 style 时注入，保证图片不溢出、正文可换行。
    const defaultTag = `<style>${DEFAULT_CONTENT_STYLE}</style>`;
    const headIndex = html.indexOf('<head>');
    if (headIndex >= 0) {
      const insertAt = headIndex + 6;
      return html.slice(0, insertAt) + defaultTag + html.slice(insertAt);
    }
    return defaultTag + html;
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
      // 上游：先查收藏/文章，再按 link 打开；本地直接换成当前页目标。
      this.directUrl = url;
      this.loadedDirectly = true;
      return;
    }
    if (name === 'search') {
      this.onOpenSearch(url, origin.length > 0 ? origin : this.origin);
      return;
    }
    if (name === 'login') {
      this.directUrl = url;
      this.loadedDirectly = true;
      return;
    }
    // 其余（含 `book` 等书源侧动作）本地无对应页面，记日志不静默。
    AppLog.put(`RSS JS 桥收到未支持的动作：${name}`);
  }

  /** 收藏当前文章（对齐上游 `addFavorite`）。 */
  private addFavorite(): void {
    const article = this.article;
    if (article === undefined) {
      return;
    }
    const context = this.getUIContext().getHostContext() ?? undefined;
    if (context === undefined) {
      return;
    }
    const record: RssReadRecord = {
      record: article.link,
      read: true,
      origin: article.origin,
      sort: article.sort,
      type: article.type,
      durPos: article.durPos,
      readTime: Date.now()
    };
    record.title = article.title;
    // RssArticle 的这两列可空（上游 Room 列可空），RssReadRecord 用 undefined 表示没有。
    if (article.image !== undefined && article.image !== null) { record.image = article.image; }
    if (article.pubDate !== undefined && article.pubDate !== null) { record.pubDate = article.pubDate; }
    appContainer().rssReadRecord.upsertRecord(context, record)
      .then(() => { this.starred = true; })
      .catch((error: Error) => AppLog.put('RSS 收藏失败', error));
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

  private updateRedirectPolicy(policy: RssRedirectPolicy): void {
    this.redirectPolicy = policy;
    this.showRedirectMenu = false;
    // 上游 `updateRssSourceRedirectPolicy`：把策略写回源 JSON。
    const context = this.getUIContext().getHostContext() ?? undefined;
    if (context === undefined) {
      return;
    }
    const all: RssSource[] = appContainer().rssSource.getAll();
    const next: RssSource[] = [];
    for (let index = 0; index < all.length; index++) {
      const item = all[index];
      if (item.sourceUrl !== this.origin) {
        next.push(item);
        continue;
      }
      // 批1 结构对齐后 redirectPolicy 是 rssSources 的独立列，直接改这一列，
      // 其余 44 列原样带过去（逐字段复制必须写全，否则会被写成列默认值）。
      const updated: RssSource = appContainer().rssSource.copyRule(item);
      updated.redirectPolicy = policy;
      next.push(updated);
    }
    appContainer().rssSource.save(context, next)
      .then(() => { this.toast('重定向策略已更新'); })
      .catch((error: Error) => AppLog.put('RSS 重定向策略保存失败', error));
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
      onSelect: () => { this.controller.refresh(); }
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
      this.menuItem(Strings.get('read_aloud'), () => {
        this.showMenu = false;
        // 上游取 outerHTML → 去标签 → TTS；本地 TTS 在阅读器内，RSS 页无朗读通道。
        this.toast('朗读暂未接入');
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
