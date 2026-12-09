/**
 * 字典查词弹层，对齐上游 `ui/dict/DictSheet.kt`（367 行）+ `DictViewModel.kt` + `DictContract.kt`。
 *
 * 上游行为逐条照搬：
 * - `LaunchedEffect(show, word) { if (show) Load(word) }` —— 只有弹层打开才查词。
 * - `load(word)`：先 trim；空词置 `BlankWord` 直接返回；否则读启用的字典规则，
 *   没有规则置 `NoRules`，有规则置 `pages` 全空后从第 0 条开始 `searchRule`。
 * - `selectRule(index)`：越界返回；该页正在加载、或已有内容、或已判定无结果时只切下标不重查。
 * - `searchRule(index, word)`：置加载中并清空该页；跑 `DictRule.search`；
 *   回来先比对 `word` 与规则对象是否还是原来那个（防止旧请求覆盖新结果）；
 *   结果空串置 `NoResult`，否则填 `htmlContent`。
 * - `openSelectedRuleInWebView()`：用当前规则的 `urlRule` 求值出网址，交给外部打开；
 *   求值异常把 message 冒泡出去。
 * - 规则数 > 1 时出页签 + 左右翻页；单条时直接渲染那一页。
 * - 空态三档文案：`输入不能为空` / `内容为空` / `没有内容哦`（上游 `cannot_empty` /
 *   `empty` / `search_empty`）。
 *
 * 本地承载差异（两处，都不改行为）：
 * 1. 上游 `HtmlContent` 是 WebView 渲染 HTML，本地由 `RichIntro` 的 `<usehtml>` 分支承载
 *    （`RichIntro` 的注释就写明它对齐 `ui/widget/components/text/HtmlContent.kt:377-395`），
 *    高度由 `document.body.scrollHeight` 回读自适应。
 * 2. 上游 `DictWebSheet` 是在字典弹层里再叠一层 bottomSheet 显示网页；本地统一走
 *    `onOpenWebPage`（阅读页既有回调，落到 `SourceWebPage` 整页打开）。
 */
import { AnalyzeRule, AnalyzeUrl } from '@legado/sourceengine';
import { Context } from '@kit.AbilityKit';
import { ReaderSheetShell } from './ReaderSheetShell';
import { AppTabRow } from './AppTabRow';
import { RichIntro } from './RichIntro';
import { AppGlyph } from './AppGlyph';
import { DictRule } from '../model/DictRule';
import { DictRuleRepository } from '../data/repository/DictRuleRepository';
import { SourceHttp } from '../bookSource/SourceHttp';
import {
  BODY_MEDIUM, BODY_SMALL, LABEL_LARGE_EMPHASIZED, LABEL_MEDIUM, TITLE_MEDIUM
} from './typography/TypographyTokens';
import { appContainer } from '../di/AppContainer';
import { Strings } from '../lib/Strings';

/** 加载态占位高度，对齐上游 `height(200.dp)`。 */
const DICT_LOADING_HEIGHT: number = 200;
/** 空态内边距，对齐上游 `padding(32.dp)`。 */
const DICT_EMPTY_PADDING: number = 32;
/** 单条规则时 HTML 区左右内边距，对齐上游 `padding(horizontal = 32.dp, vertical = 16.dp)`。 */
const DICT_HTML_PADDING_H: number = 32;
const DICT_HTML_PADDING_V: number = 16;
/** 翻页器兜底高度，对齐上游 `fallbackHeight = 200.dp`。 */
const DICT_PAGER_FALLBACK_HEIGHT: number = 200;
/** 翻页器高度上限：再高就让内容自己滚。 */
const DICT_PAGER_MAX_HEIGHT: number = 480;
/** 字典请求超时，与 SourceHttp 的全局单例一致。 */
const DICT_REQUEST_TIMEOUT_MS: number = 15000;

/** 空态原因，对齐上游 `sealed interface DictEmptyReason`。 */
export type DictEmptyReason = '' | 'blank_word' | 'no_rules' | 'no_result';

/** 单条规则的一页状态，对齐上游 `DictPageUiState`。 */
export interface DictPageState {
  isLoading: boolean;
  htmlContent: string;
  emptyReason: DictEmptyReason;
}

function emptyPageState(): DictPageState {
  return { isLoading: false, htmlContent: '', emptyReason: '' };
}

@Component
export struct DictSheet {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';

  @Prop @Watch('onQueryChanged') show: boolean = false;
  /** 待查词，上游弹层标题就是它。 */
  @Prop @Watch('onQueryChanged') word: string = '';

  onDismiss: () => void = () => {};
  /** 打开当前规则的网页版（上游 `DictEffect.OpenWebPage`）。 */
  onOpenWebPage: (title: string, url: string) => void = (_title: string, _url: string) => {};
  /** 求值网址失败时的提示（上游 `DictEffect.ShowToast`）。 */
  onNotice: (message: string) => void = (_message: string) => {};

  /** 已 trim 的词。 */
  @State private query: string = '';
  @State private rules: DictRule[] = [];
  @State private selectedIndex: number = 0;
  @State private pages: DictPageState[] = [];
  /** 整体空态（空词、无规则），对齐上游 `DictUiState.emptyReason`。 */
  @State private emptyReason: DictEmptyReason = '';
  /** 翻页器高度：取各页实测高度的最大值，兜底 200（对齐上游 `rememberPagerAnimatedHeight`）。 */
  @State private pagerHeight: number = DICT_PAGER_FALLBACK_HEIGHT;

  private pageHeights: number[] = [];
  /** 当前在途请求的序号：换词或换规则时自增，旧结果回来对不上就丢。 */
  private requestSeq: number = 0;

  onQueryChanged(): void {
    if (this.show) {
      this.load(this.word);
    }
  }

  aboutToAppear(): void {
    if (this.show) {
      this.load(this.word);
    }
  }

  /** 对齐上游 `DictViewModel.load`。 */
  private async load(word: string): Promise<void> {
    const query: string = (word ?? '').trim();
    this.requestSeq += 1;
    this.query = query;
    this.rules = [];
    this.pages = [];
    this.selectedIndex = 0;
    this.pageHeights = [];
    this.pagerHeight = DICT_PAGER_FALLBACK_HEIGHT;
    if (query.length === 0) {
      this.emptyReason = 'blank_word';
      return;
    }
    this.emptyReason = '';
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.emptyReason = 'no_rules';
      return;
    }
    let loaded: DictRule[] = [];
    try {
      loaded = await appContainer().dictRule.load(context as Context);
    } catch (_) {
      loaded = [];
    }
    const enabled: DictRule[] = [];
    for (let index = 0; index < loaded.length; index++) {
      const rule = loaded[index];
      if (rule !== undefined && rule.enabled === true) {
        enabled.push(rule);
      }
    }
    this.rules = enabled;
    const blankPages: DictPageState[] = [];
    for (let index = 0; index < enabled.length; index++) {
      blankPages.push(emptyPageState());
    }
    this.pages = blankPages;
    this.pageHeights = new Array<number>(enabled.length).fill(0);
    if (enabled.length === 0) {
      this.emptyReason = 'no_rules';
      return;
    }
    await this.searchRule(0, query);
  }

  /** 对齐上游 `DictViewModel.selectRule`：已有结果或正在加载时只切下标。 */
  private selectRule(index: number): void {
    if (index < 0 || index >= this.rules.length) {
      return;
    }
    const page = this.pages[index];
    const hasResult = page !== undefined && (page.isLoading || page.htmlContent.length > 0 ||
      page.emptyReason === 'no_result');
    this.selectedIndex = index;
    if (hasResult) {
      return;
    }
    this.searchRule(index, this.query);
  }

  /** 对齐上游 `DictViewModel.searchRule`。 */
  private async searchRule(index: number, word: string): Promise<void> {
    const rule = this.rules[index];
    if (rule === undefined) {
      return;
    }
    this.requestSeq += 1;
    const seq: number = this.requestSeq;
    this.selectedIndex = index;
    this.emptyReason = '';
    this.updatePage(index, true, '', '');
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.updatePage(index, false, '', 'no_result');
      return;
    }
    let result: string = '';
    try {
      result = await DictSheet.searchRule(rule, word);
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      if (seq === this.requestSeq) {
        this.updatePage(index, false, '', 'no_result');
        this.onNotice(message.length > 0 ? message : 'ERROR');
      }
      return;
    }
    // 回来先确认还是同一次请求、同一条规则（上游 `it.word != word || rules[index] !== rule`）。
    if (seq !== this.requestSeq || this.rules[index] !== rule || this.query !== word) {
      return;
    }
    if (result.trim().length === 0) {
      this.updatePage(index, false, '', 'no_result');
      return;
    }
    this.updatePage(index, false, result, '');
  }

  /**
   * 上游 `DictRule.search`：先按 `urlRule` 取正文，再按 `showRule` 抽取。
   *
   * 注意：上游在解析 URL 之前会先跑 `AnalyzeUrl.kt:204-228 replaceKeyPageJs()`，
   * 把 `{{...}}` 内嵌脚本求值成真实串（字典规则里的 `{{key}}` 就是这么变成关键字的）。
   * 引擎的 `setUrlContext` 只给 `@js:`/`<js>` 脚本注入变量，不做 `{{}}` 文本替换，
   * 所以这里必须先用 `SourceHttp.evalTemplate` 预求值，否则 `{{key}}` 会原样发出去。
   */
  private static async searchRule(rule: DictRule, word: string): Promise<string> {
    const au = new AnalyzeUrl(null, SourceHttp.getClient());
    au.setRequestTimeout(DICT_REQUEST_TIMEOUT_MS);
    au.setUrlContext(word, 1);
    const urlRule: string = SourceHttp.evalTemplate(rule.urlRule, word, 1);
    const response = await au.fetch(urlRule);
    const body: string = response.body ?? '';
    const showRule: string = (rule.showRule ?? '').trim();
    if (showRule.length === 0) {
      return body;
    }
    const analyzer = new AnalyzeRule(body, response.url ?? '');
    return analyzer.getString(showRule);
  }

  /** 对齐上游 `DictViewModel.openSelectedRuleInWebView`。 */
  private async openSelectedRuleInWebView(): Promise<void> {
    const rule = this.rules[this.selectedIndex];
    if (rule === undefined || this.query.length === 0) {
      return;
    }
    try {
      const au = new AnalyzeUrl(null, SourceHttp.getClient());
      au.setRequestTimeout(DICT_REQUEST_TIMEOUT_MS);
      au.setUrlContext(this.query, 1);
      // 与 searchRule 同理：先按上游 replaceKeyPageJs 求值 `{{...}}` 再解析。
      const url: string = au.parse(SourceHttp.evalTemplate(rule.urlRule, this.query, 1)).url ?? '';
      if (url.length > 0) {
        this.onOpenWebPage(rule.name, url);
      }
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      this.onNotice(message.length > 0 ? message : 'ERROR');
    }
  }

  private updatePage(index: number, isLoading: boolean, htmlContent: string,
    emptyReason: DictEmptyReason): void {
    if (index < 0 || index >= this.pages.length) {
      return;
    }
    const next: DictPageState[] = [];
    for (let i = 0; i < this.pages.length; i++) {
      const page = this.pages[i];
      if (i === index) {
        next.push({ isLoading: isLoading, htmlContent: htmlContent, emptyReason: emptyReason });
      } else {
        next.push(page);
      }
    }
    this.pages = next;
  }

  /** 空态文案，对齐上游 `DictSheet.kt:209-217`。 */
  private emptyMessageFor(reason: DictEmptyReason): string {
    if (reason === 'blank_word') {
      return Strings.get('cannot_empty');
    }
    if (reason === 'no_rules') {
      return Strings.get('empty');
    }
    if (reason === 'no_result') {
      return Strings.get('search_empty');
    }
    return '';
  }

  private pageEmptyMessage(index: number): string {
    const page = this.pages[index];
    if (page === undefined) {
      return this.emptyMessageFor(this.emptyReason);
    }
    if (page.emptyReason !== '') {
      return this.emptyMessageFor(page.emptyReason);
    }
    if (this.emptyReason !== '') {
      return this.emptyMessageFor(this.emptyReason);
    }
    return '';
  }

  private currentPage(): DictPageState {
    const page = this.pages[this.selectedIndex];
    return page === undefined ? emptyPageState() : page;
  }

  private canOpenWeb(): boolean {
    return this.rules.length > 0 && this.query.length > 0;
  }

  /** 记录某页实测高度，翻页器取最大值（对齐上游按页 `onSizeChanged` + 取最大）。 */
  private recordPageHeight(index: number, height: number): void {
    if (!Number.isFinite(height) || height <= 0) {
      return;
    }
    while (this.pageHeights.length <= index) {
      this.pageHeights.push(0);
    }
    if (Math.abs(this.pageHeights[index] - height) < 4) {
      return;
    }
    this.pageHeights[index] = height;
    let tallest: number = 0;
    for (let i = 0; i < this.pageHeights.length; i++) {
      if (this.pageHeights[i] > tallest) {
        tallest = this.pageHeights[i];
      }
    }
    const next: number = Math.min(Math.max(tallest, DICT_PAGER_FALLBACK_HEIGHT / 2), DICT_PAGER_MAX_HEIGHT);
    if (Math.abs(next - this.pagerHeight) >= 4) {
      this.pagerHeight = next;
    }
  }

  @Builder
  private titleRow() {
    Row() {
      Text(this.query.length > 0 ? this.query : Strings.get('dict'))
        .fontSize(TITLE_MEDIUM)
        .fontColor(this.themeColorTextPrimary)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1);
      // 上游 endAction = MediumTonalButton(icon = OpenInBrowser, contentDescription = 网页)。
      Row() {
        AppGlyph({ name: 'web', glyphSize: 20, tint: this.themeColorTextSecondary })
        Text(Strings.get('source_tab_web_view'))
          .fontSize(LABEL_MEDIUM)
          .fontColor(this.canOpenWeb() ? this.themeColorAccent : this.themeColorTextTertiary)
          .margin({ left: 6 })
      }
      .padding({ left: 10, right: 10, top: 6, bottom: 6 })
      .enabled(this.canOpenWeb())
      .onClick(() => {
        this.openSelectedRuleInWebView();
      })
      .accessibilityText(Strings.get('source_tab_web_view'))
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 8 })
  }

  @Builder
  private pageBody(index: number) {
    Column() {
      if (this.pages[index] !== undefined && this.pages[index].isLoading) {
        Column() {
          LoadingProgress().width(36).height(36).color(this.themeColorAccent)
        }
        .width('100%')
        .height(DICT_LOADING_HEIGHT)
        .justifyContent(FlexAlign.Center)
      } else if (this.pageEmptyMessage(index).length > 0) {
        Column() {
          Text(this.pageEmptyMessage(index))
            .fontSize(BODY_MEDIUM)
            .fontColor(this.themeColorTextTertiary)
            .textAlign(TextAlign.Center)
        }
        .width('100%')
        .padding(DICT_EMPTY_PADDING)
        .justifyContent(FlexAlign.Center)
      } else if (this.pages[index] !== undefined && this.pages[index].htmlContent.length > 0) {
        // 上游 HtmlContent 的本地承载就是 RichIntro 的 <usehtml> 分支。
        RichIntro({
          intro: '<usehtml>' + this.pages[index].htmlContent + '</usehtml>',
          baseUrl: '',
          textColor: this.themeColorTextPrimary
        })
          .padding({
            left: DICT_HTML_PADDING_H,
            right: DICT_HTML_PADDING_H,
            top: DICT_HTML_PADDING_V,
            bottom: DICT_HTML_PADDING_V
          })
      }
    }
    .width('100%')
    .onAreaChange((_oldValue: Area, newValue: Area) => {
      this.recordPageHeight(index, Number(newValue.height));
    })
  }

  @Builder
  private singlePage() {
    Scroll() {
      Column() {
        this.pageBody(this.selectedIndex);
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
    .scrollable(ScrollDirection.Vertical)
    .scrollBar(BarState.Off)
    .align(Alignment.Top)
    .width('100%')
    .constraintSize({ maxHeight: DICT_PAGER_MAX_HEIGHT })
    .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
  }

  @Builder
  private pagedContent() {
    Column() {
      AppTabRow({
        titles: this.ruleTitles(),
        selectedIndex: this.selectedIndex,
        onSelect: (index: number) => {
          this.selectRule(index);
        }
      })
        .padding({ left: 16, right: 16 })
      Scroll() {
        Column() {
          this.pageBody(this.selectedIndex);
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }
      .scrollable(ScrollDirection.Vertical)
      .scrollBar(BarState.Off)
      .align(Alignment.Top)
      .width('100%')
      .constraintSize({ maxHeight: this.pagerHeight })
      .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
    }
    .width('100%')
  }

  private ruleTitles(): string[] {
    const titles: string[] = [];
    for (let index = 0; index < this.rules.length; index++) {
      titles.push(this.rules[index].name);
    }
    return titles;
  }

  build() {
    if (!this.show) {
      Blank()
    } else {
      ReaderSheetShell({
        scrimColor: '#52000000',
        panelColor: this.themeColorSurfaceSecondary,
        panelHeight: 'auto',
        onDismiss: () => {
          this.onDismiss();
        }
      }) {
        Column() {
          this.titleRow()
          if (this.rules.length > 1) {
            this.pagedContent()
          } else {
            this.singlePage()
          }
          Blank().height(12)
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }
    }
  }
}
