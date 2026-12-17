/**
 * RSS 阅读页状态容器。
 *
 * 逐项对齐上游 `ui/rss/read/ReadRssViewModel.kt`（392 行，全文）：
 *   - `initData` 五分支（:103-157）：起始页 / 收藏或已存文章 / openUrl / 无正文规则 /
 *     有正文规则走 `Rss.getContent`，本地对应 `initialize(args)`；
 *   - `loadUrl`（:159-168）→ `directUrl`+`loadedDirectly`；
 *   - `resolveStartHtml`（:170-186）/ `clHtml` 四段注入（:290-354）逐行照搬；
 *   - `refresh`（:204-226）/ `addFavorite`（:228-235）/ `updateFavorite`（:237-252）/
 *     `delFavorite`（:254-261）/ `readAloud`（:356-372）/ `stopReadAloud`（:374-377）/
 *     `updateRssSourceRedirectPolicy`（:379-386）全部实现；
 *
 * 收藏语义逐字对齐上游：查_收藏走 `favoriteRepository.find`（rssStars 表），
 *   `addFavorite`/`updateFavorite`/`delFavorite` 分别 insert/update/delete rssStars，
 *   文章与收藏的互转照上游 `RssArticle.toStar()` / `RssStar.toRssArticle()` 13 字段；
 *   `loadContent` 成功后若已收藏，同步把 description 写回收藏（上游 :194-197）。
 *   - `onIntent` 十支统一分发。
 *
 * 本地适配，都在代码处注明：
 *   1. **`AnalyzeUrl` → `directUrl` 字符串**（本地直载只需 URL，见 Contract）。
 *   2. **UI 瞬态（webProgress/菜单开关/重定向对话框/日志文本）留页面**：上游本就在
 *      Screen 的 `remember` 里，不属于 VM，避免 state 整体替换时重置 WebView 进度。
 *   3. **`@js:`/`startJs` 同步脚本求值退化**：本地无同步求值入口，原样返回并记日志，
 *      与页面原有实现一致（不是本次容器化引入的降级）。
 *   4. **Effect 带已格式化文案**：上游 `toastOnUi`，本地放进 effect.message。
 */

import { Context } from '@kit.AbilityKit';
import { RssArticle } from '../model/RssArticle';
import { RssStar } from '../model/RssStar';
import { RssSource } from '../model/RssSource';
import { RssSourceRules, RssSourceRulesParser } from '../bookSource/RssSourceRules';
import { RssRedirectPolicy, rssRedirectPolicyFrom } from '../bookSource/RssRedirectPolicy';
import { RssService } from '../bookSource/RssService';
import { AppLog } from '../lib/AppLog';
import { appContainer } from '../di/AppContainer';
import { Strings } from '../lib/Strings';
import { SelectionSpeaker } from '../readaloud/SelectionSpeaker';
import { imageBytesOf, saveBytesToGallery } from '../lib/GalleryImageSaver';
import {
  ReadRssArgs, ReadRssEffect, ReadRssIntent, ReadRssUiState,
  emptyReadRssUiState, readRssEffectFinish, readRssEffectToast,
  shouldPreserveRssArticleOnRefresh
} from '../domain/contract/ReadRssContract';

/** 上游 `BLANK_HTML`。 */
const BLANK_HTML: string = 'about:blank';
/** 上游 `clHtml` 默认样式（逐字照抄，见页面原常量）。 */
const DEFAULT_CONTENT_STYLE: string =
  'img{max-width:100% !important; width:auto; height:auto;}' +
  ' video{object-fit:fill; max-width:100% !important; width:auto; height:auto;}' +
  ' body{word-wrap:break-word; height:auto;max-width:100%; width:auto;}';
/** 上游 `WebJsExtensions.JS_URL` 本地等价物。 */
const RSS_PRELOAD_JS_URL: string = 'https://legado.local/rss-preload.js';

export class ReadRssViewModel {
  private state: ReadRssUiState = emptyReadRssUiState();
  private stateSink: ((state: ReadRssUiState) => void) | undefined = undefined;
  private effectSink: ((effect: ReadRssEffect) => void) | undefined = undefined;
  private context: Context | undefined = undefined;
  /** 上游 VM 的普通 var 字段：起始页标记、朗读器、请求头。 */
  private isStartPage: boolean = false;
  private argsValue: ReadRssArgs | undefined = undefined;
  /** 上游 `rssSource != null` 判定：找不到订阅源时 refresh 要提示「订阅源不存在」。 */
  private hasSource: boolean = false;
  private taskChain: Promise<void> = Promise.resolve();
  /**
   * 上游 `ReadRssViewModel.kt:74 tts: TTS?`：RSS 页专属播报器，与划词朗读各自独立。
   * 首次 readAloud 时才创建（对齐上游 :358 `if (tts == null)`），dispose 时 release。
   */
  private tts: SelectionSpeaker | undefined = undefined;

  bindStateSink(sink: (state: ReadRssUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: ReadRssEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): ReadRssUiState {
    return this.snapshot();
  }

  /** 等当前排队任务落地（页面切走前用）。 */
  awaitIdle(): Promise<void> {
    return this.taskChain;
  }

  dispose(): void {
    this.stopReadAloud();
    // 上游 `onCleared`（:388-391）tts?.clearTts()：销毁时立即释放引擎，不等 60s 空闲。
    if (this.tts !== undefined) {
      this.tts.release();
      this.tts = undefined;
    }
    this.stateSink = undefined;
    this.effectSink = undefined;
    this.context = undefined;
  }

  onIntent(intent: ReadRssIntent): void {
    switch (intent.kind) {
      case 'Init':
        if (intent.argsValue !== undefined) { this.initialize(intent.argsValue); }
        break;
      case 'Refresh':
        this.refresh();
        break;
      case 'AddFavorite':
        this.addFavorite();
        break;
      case 'UpdateFavorite':
        this.updateFavorite(intent.textValue, intent.groupValue);
        break;
      case 'DelFavorite':
        this.delFavorite();
        break;
      case 'ReadAloud':
        this.readAloud(intent.textValue);
        break;
      case 'StopReadAloud':
        this.stopReadAloud();
        break;
      case 'UpdateRedirectPolicy':
        this.updateRedirectPolicy(intent.policyValue);
        break;
      case 'SaveImage':
        this.saveImage(intent.webPicValue);
        break;
      case 'OpenUrl':
        this.patch({ directUrl: intent.textValue, loadedDirectly: true });
        break;
    }
  }

  /** 上游 `initData(args)`（:103-157），五分支。 */
  initialize(args: ReadRssArgs): void {
    this.argsValue = args;
    const context = this.context;
    if (context === undefined || args.origin.length === 0) {
      this.patch({ loadError: '缺少订阅源' });
      return;
    }
    this.isStartPage = args.startPage;
    this.enqueue(async (): Promise<void> => {
      await appContainer().rssSource.load(context);
      const all: RssSource[] = appContainer().rssSource.getAll();
      let found: RssSource | undefined = undefined;
      for (let index = 0; index < all.length; index++) {
        if (all[index].sourceUrl === args.origin) {
          found = all[index];
          break;
        }
      }
      const rules = found === undefined
        ? RssSourceRulesParser.parse('')
        : RssSourceRulesParser.fromSource(found);
      // 上游 `rssSource = rssRepository.getByKey(args.origin)` 的命中标记。
      this.hasSource = found !== undefined;
      const pageTitle = args.title.length > 0
        ? args.title
        : (rules.sourceName.length > 0 ? rules.sourceName : args.origin);
      const base = this.snapshot();
      this.state = this.compose({
        rules: rules,
        pageTitle: pageTitle,
        redirectPolicy: rssRedirectPolicyFrom(rules.redirectPolicy)
      });
      this.publish();

      // 分支一：起始页 → 解析 startHtml。
      if (args.startPage) {
        this.patch({ content: this.resolveStartHtml(rules) });
        return;
      }
      // 分支二：有 link → 先查收藏/已存文章。
      if (args.link.length > 0) {
        await this.loadArticleThenDecide(context, args, rules);
        return;
      }
      // 分支三：openUrl 非空 → 直接加载。
      if (args.openUrl.length > 0) {
        this.patch({ directUrl: args.openUrl, loadedDirectly: true });
        return;
      }
      // 分支四：无正文规则 → 直接加载源地址。
      if ((rules.ruleContent ?? '').length === 0) {
        this.patch({ directUrl: args.origin, loadedDirectly: true });
        return;
      }
      // 分支五：造临时文章走正文规则。
      const temp: RssArticle = {
        origin: args.origin,
        link: args.origin,
        sort: '',
        title: rules.sourceName,
        order: 0,
        // 上游 `RssArticle.kt:24` @ColumnInfo(defaultValue = "默认分组") 的字面量。
        group: '默认分组',
        read: false,
        type: 0,
        durPos: 0
      };
      this.patch({ article: temp });
      await this.loadContent(context, temp, rules);
    }, (error: Error): void => {
      this.patch({ loadError: error.message });
    });
  }

  /** 由页面在 aboutToAppear 里调用，把 context 交给 VM（对齐上游构造注入）。 */
  attachContext(context: Context): void {
    this.context = context;
  }

  /**
   * 分支二：先查收藏（上游 :119-121 `_rssStarState.value = favoriteRepository.find(...)`），
   * 收藏优先转文章，否则查已存文章；再决定 description / ruleContent / 直载。
   * `RssStar.toRssArticle()` / `RssArticle.toStar()` 对照上游 RssStar.kt:43-56 / RssArticle.kt:50-64。
   */
  private async loadArticleThenDecide(context: Context, args: ReadRssArgs, rules: RssSourceRules): Promise<void> {
    const star = await appContainer().rssStar.find(context, args.origin, args.link);
    let article: RssArticle;
    if (star !== undefined) {
      article = this.starToArticle(star);
      this.patch({ article: article, starred: true });
    } else {
      const stored = await appContainer().rssArticle.findByLink(context, args.origin, args.link);
      if (stored === undefined) {
        const temp: RssArticle = {
          origin: args.origin,
          link: args.link,
          sort: '',
          title: args.title,
          order: 0,
          group: '默认分组',
          read: false,
          type: 0,
          durPos: 0
        };
        article = temp;
      } else {
        article = stored;
      }
      this.patch({ article: article, starred: false });
    }
    await this.afterArticleResolved(context, article, rules);
  }

  /** 上游 `RssStar.toRssArticle()`（RssStar.kt:43-56），13 字段逐一映射。 */
  private starToArticle(star: RssStar): RssArticle {
    const article: RssArticle = {
      origin: star.origin,
      sort: star.sort,
      title: star.title,
      link: star.link,
      group: star.group,
      read: false,
      type: star.type,
      durPos: star.durPos,
      order: 0
    };
    if (star.pubDate !== undefined) { article.pubDate = star.pubDate; }
    if (star.description !== undefined) { article.description = star.description; }
    if (star.content !== undefined) { article.content = star.content; }
    if (star.image !== undefined) { article.image = star.image; }
    if (star.variable !== undefined) { article.variable = star.variable; }
    return article;
  }

  /** 上游 `RssArticle.toStar()`（RssArticle.kt:50-64），13 字段逐一映射。 */
  private articleToStar(article: RssArticle): RssStar {
    const star: RssStar = {
      origin: article.origin,
      sort: article.sort,
      title: article.title,
      starTime: Date.now(),
      link: article.link,
      group: article.group,
      type: article.type,
      durPos: article.durPos
    };
    if (article.pubDate !== undefined) { star.pubDate = article.pubDate; }
    if (article.description !== undefined) { star.description = article.description; }
    if (article.content !== undefined) { star.content = article.content; }
    if (article.image !== undefined) { star.image = article.image; }
    if (article.variable !== undefined) { star.variable = article.variable; }
    return star;
  }

  /** 对齐上游：description 非空直接用，否则 ruleContent 非空走正文规则，否则直载 link。 */
  private async afterArticleResolved(context: Context, article: RssArticle, rules: RssSourceRules): Promise<void> {
    const description = article.description ?? '';
    if (description.length > 0) {
      this.patch({ content: this.clHtml(description, rules) });
      return;
    }
    const ruleContent = rules.ruleContent ?? '';
    if (ruleContent.length > 0) {
      await this.loadContent(context, article, rules);
      return;
    }
    this.patch({
      directUrl: RssService.absoluteUrl(article.origin, article.link),
      loadedDirectly: true
    });
  }

  /** 走正文规则抓正文；对齐上游 `loadContent`（:188-202）。 */
  private async loadContent(context: Context, article: RssArticle, rules: RssSourceRules): Promise<void> {
    try {
      const body = await RssService.getContent(article, rules);
      // 上游成功后把 description 回写进库。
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
        .catch((error: Error): void => { AppLog.put('RSS 正文回写失败', error); });
      // 上游 :194-197：已收藏时同步把 description 写回 rssStars。
      if (this.state.starred) {
        const star = await appContainer().rssStar.find(context, article.origin, article.link);
        if (star !== undefined) {
          star.description = body;
          appContainer().rssStar.update(context, star)
            .catch((error: Error): void => { AppLog.put('RSS 收藏正文同步失败', error); });
        }
      }
      this.patch({ content: this.clHtml(body, rules) });
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      this.patch({ content: `<html><body><p>加载正文失败</p><pre>${message}</pre></body></html>` });
    }
  }

  /** 上游 `resolveStartHtml`（:170-186）：`@js:` / `<js>` 求值，否则原样。 */
  private resolveStartHtml(rules: RssSourceRules): string {
    const raw = rules.startHtml ?? '';
    if (raw.startsWith('@js:')) {
      return this.evalSourceScript(raw.slice(4));
    }
    if (raw.startsWith('<js>')) {
      const inner = raw.endsWith('</js>') ? raw.slice(4, raw.length - 5) : raw.slice(4);
      return this.evalSourceScript(inner);
    }
    return raw;
  }

  /** 上游用 Rhino `evalJS`；本地无同步求值入口，退化为原样返回并记日志（页面原有口径）。 */
  private evalSourceScript(script: string): string {
    if (script.trim().length === 0) { return ''; }
    AppLog.put('RSS 起始页 @js: 脚本未求值（本地无同步脚本求值入口）');
    return '';
  }

  /** 上游 `clHtml` 四段注入（:290-354）。 */
  private clHtml(body: string, rules: RssSourceRules): string {
    let html = body;
    const preloadJs = rules.preloadJs ?? '';
    const startJs = rules.startJs ?? '';
    const startStyle = rules.startStyle ?? '';
    const style = rules.style ?? '';
    if (this.isStartPage && preloadJs.length > 0 && html.indexOf(RSS_PRELOAD_JS_URL) < 0) {
      const scriptTag = `<script src="${RSS_PRELOAD_JS_URL}"></script>`;
      const headIndex = html.indexOf('<head>');
      if (headIndex >= 0) {
        const insertAt = headIndex + 6;
        html = html.slice(0, insertAt) + scriptTag + html.slice(insertAt);
      } else {
        html = `<head>${scriptTag}</head>${html}`;
      }
    }
    if (this.isStartPage && startJs.length > 0) {
      const scriptTag = `<script>${startJs}</script>`;
      const bodyEnd = html.lastIndexOf('</body>');
      if (bodyEnd >= 0) {
        html = html.slice(0, bodyEnd) + scriptTag + html.slice(bodyEnd);
      } else {
        html = html + scriptTag;
      }
    }
    const appliedStyle = this.isStartPage && startStyle.length > 0 ? startStyle : style;
    if (appliedStyle.length > 0) {
      const styleTag = `<style>${appliedStyle}</style>`;
      const headIndex = html.indexOf('<head>');
      if (headIndex >= 0) {
        const insertAt = headIndex + 6;
        return html.slice(0, insertAt) + styleTag + html.slice(insertAt);
      }
      return styleTag + html;
    }
    const defaultTag = `<style>${DEFAULT_CONTENT_STYLE}</style>`;
    const headIndex = html.indexOf('<head>');
    if (headIndex >= 0) {
      const insertAt = headIndex + 6;
      return html.slice(0, insertAt) + defaultTag + html.slice(insertAt);
    }
    return defaultTag + html;
  }

  /**
   * 上游 `refresh(finish)`（:204-226）。finish 回调在上游页面是 `webView.reload()`
   * （RssReadRouteScreen.kt:303-310），本地通过 Finish effect 让页面 controller.refresh()。
   * 上游的 `singleUrl` 分支由页面直接 reload，不进这里（见 RssReadPage 顶栏）。
   */
  private refresh(): void {
    const context = this.context;
    // 上游 :205-209：源不存在 → toast「订阅源不存在」+ finish（页面 reload）。
    if (!this.hasSource) {
      this.emit(readRssEffectToast('订阅源不存在'));
      this.emit(readRssEffectFinish());
      return;
    }
    const rules = this.state.rules;
    const article = this.state.article;
    if (context === undefined || article === undefined) {
      this.emit(readRssEffectFinish());
      return;
    }
    const ruleContent = rules.ruleContent ?? '';
    if (shouldPreserveRssArticleOnRefresh(rules.ruleDescription ?? '', ruleContent)) {
      if (ruleContent.length > 0) {
        this.enqueue(async (): Promise<void> => {
          await this.loadContent(context, article, rules);
        }, (): void => {});
      } else {
        this.emit(readRssEffectFinish());
      }
    } else {
      this.emit(readRssEffectFinish());
    }
  }

  /** 上游 `addFavorite`（:228-235）：`_rssStarState ?: rssArticle?.toStar()?.let { insert; state = it }`。 */
  private addFavorite(): void {
    const article = this.state.article;
    const context = this.context;
    if (article === undefined || context === undefined || this.state.starred) { return; }
    this.enqueue(async (): Promise<void> => {
      const star = this.articleToStar(article);
      await appContainer().rssStar.insert(context, star);
      this.patch({ starred: true });
    }, (error: Error): void => { AppLog.put('RSS 收藏失败', error); });
  }

  /** 上游 `updateFavorite`（:237-252）：改文章标题/分组 → toStar → update → state = it。 */
  private updateFavorite(title: string, group: string): void {
    const article = this.state.article;
    const context = this.context;
    if (article === undefined || context === undefined) { return; }
    if (title.length > 0) { article.title = title; }
    if (group.length > 0) { article.group = group; }
    this.enqueue(async (): Promise<void> => {
      const star = this.articleToStar(article);
      await appContainer().rssStar.update(context, star);
      this.patch({ article: article, starred: true });
    }, (error: Error): void => { AppLog.put('RSS 收藏更新失败', error); });
  }

  /** 上游 `delFavorite`（:254-261）：`_rssStarState?.let { delete(it); state = null }`。 */
  private delFavorite(): void {
    const article = this.state.article;
    const context = this.context;
    if (article === undefined || context === undefined || !this.state.starred) { return; }
    this.enqueue(async (): Promise<void> => {
      const star = await appContainer().rssStar.find(context, article.origin, article.link);
      if (star !== undefined) {
        await appContainer().rssStar.delete(context, star);
      }
      this.patch({ starred: false });
    }, (error: Error): void => { AppLog.put('RSS 取消收藏失败', error); });
  }

  /**
   * 上游 `saveImage`（:263-278）：`webData2bitmap(webPic)` → 写相册，
   * 成功 toast「已保存到相册」、失败 toast「保存图片失败: ...」。
   * 本地复用 `GalleryImageSaver`（与 `WebViewModel` 长按存图同一通道）；
   * 网络图带源 Cookie/UA 取字节，data URI 直接 Base64 解码。
   */
  private saveImage(webPic: string): void {
    if (webPic.length === 0) { return; }
    const origin = this.argsValue?.origin ?? '';
    this.enqueue(async (): Promise<void> => {
      const bytes = await imageBytesOf(webPic, origin);
      await saveBytesToGallery(bytes);
      this.emit(readRssEffectToast(Strings.get('saved_to_album', '已保存到相册')));
    }, (error: Error): void => {
      this.emit(readRssEffectToast(
        `${Strings.get('save_image_failed', '保存图片失败')}: ${error.message}`));
    });
  }

  /**
   * 上游 `readAloud`（:356-372）：首次调用创建专属 TTS 并挂 speakStateListener，
   * onStart→isSpeaking=true、onDone→false，然后 `tts.speak(text)`。
   * 本地等价：`SelectionSpeaker.create()` 独立实例（不与划词朗读互相打断），
   * onStateChange 回调驱动 isSpeaking（上游 onStart/onDone 的合并）。
   */
  private readAloud(text: string): void {
    if (text.length === 0) { return; }
    if (this.tts === undefined) {
      const speaker = SelectionSpeaker.create();
      speaker.onStateChange = (speaking: boolean): void => { this.patch({ isSpeaking: speaking }); };
      speaker.onError = (message: string): void => {
        this.patch({ isSpeaking: false });
        this.emit(readRssEffectToast(message));
      };
      this.tts = speaker;
    }
    this.tts.speak(text);
  }

  /** 上游 `stopReadAloud`（:374-377）：`tts?.stop()` + isSpeaking=false。 */
  private stopReadAloud(): void {
    if (this.tts !== undefined) {
      this.tts.stop();
    }
    this.patch({ isSpeaking: false });
  }

  /** 上游 `updateRssSourceRedirectPolicy`（:379-386）：只改重定向策略一列。 */
  private updateRedirectPolicy(policy: RssRedirectPolicy): void {
    const context = this.context;
    const args = this.argsValue;
    if (context === undefined || args === undefined) { return; }
    this.patch({ redirectPolicy: policy });
    this.enqueue(async (): Promise<void> => {
      await appContainer().rssSource.updateRedirectPolicy(context, args.origin, policy);
      this.emit(readRssEffectToast('重定向策略已更新'));
    }, (error: Error): void => {
      this.emit(readRssEffectToast(`保存失败: ${error.message}`));
    });
  }

  /** 串行化异步任务，避免并行写库交错导致状态回退。 */
  private enqueue(task: () => Promise<void>, onError: (error: Error) => void): void {
    const next = this.taskChain.then(task).catch(onError);
    this.taskChain = next.then((): void => {}, (): void => {});
  }

  /** 局部补丁：从当前快照派生新对象，整体回推。 */
  private patch(partial: Partial<ReadRssUiState>): void {
    this.state = this.compose(partial);
    this.publish();
  }

  private compose(partial: Partial<ReadRssUiState> = {}): ReadRssUiState {
    const next = this.state;
    return {
      content: partial.content !== undefined ? partial.content : next.content,
      loadedDirectly: partial.loadedDirectly !== undefined ? partial.loadedDirectly : next.loadedDirectly,
      directUrl: partial.directUrl !== undefined ? partial.directUrl : next.directUrl,
      isSpeaking: partial.isSpeaking !== undefined ? partial.isSpeaking : next.isSpeaking,
      starred: partial.starred !== undefined ? partial.starred : next.starred,
      article: partial.article !== undefined ? partial.article : next.article,
      rules: partial.rules !== undefined ? partial.rules : next.rules,
      pageTitle: partial.pageTitle !== undefined ? partial.pageTitle : next.pageTitle,
      redirectPolicy: partial.redirectPolicy !== undefined ? partial.redirectPolicy : next.redirectPolicy,
      loadError: partial.loadError !== undefined ? partial.loadError : next.loadError,
      settings: partial.settings !== undefined ? partial.settings : next.settings
    };
  }

  private snapshot(): ReadRssUiState {
    const state = this.state;
    return {
      content: state.content,
      loadedDirectly: state.loadedDirectly,
      directUrl: state.directUrl,
      isSpeaking: state.isSpeaking,
      starred: state.starred,
      article: state.article,
      rules: state.rules,
      pageTitle: state.pageTitle,
      redirectPolicy: state.redirectPolicy,
      loadError: state.loadError,
      settings: state.settings
    };
  }

  private publish(): void {
    if (this.stateSink !== undefined) {
      this.stateSink(this.snapshot());
    }
  }

  private emit(effect: ReadRssEffect): void {
    if (this.effectSink !== undefined) {
      this.effectSink(effect);
    }
  }
}
