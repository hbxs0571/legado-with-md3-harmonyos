/**
 * 字典查词弹层视图，对齐上游 `ui/dict/DictSheet.kt`（368 行，全文）。
 *
 * 本组件只负责渲染与转发，状态全部来自 `viewmodel/DictViewModel.ets`：
 * - `LaunchedEffect(show, word) { if (show) Load(word) }` → `@Watch('onQueryChanged')` 发 `dictIntentLoad`；
 * - 内容分支逐条照抄 `DictContent`：规则数 > 1 出页签 + 翻页，否则单页；
 * - 单页空态回退 `state.pages.getOrNull(selectedIndex) ?: DictPageUiState(emptyReason = state.emptyReason)`；
 * - 每页三支：`isLoading` → 200dp 居中进度圈；`emptyMessage != null` → 32dp 内边距的空态；
 *   `htmlContent.isNotBlank()` → HTML 内容；
 * - 页签切换：`AppTabRow` 点击发 `dictIntentSelectRule(index)`；上游还会在翻页落定后发
 *   `SelectRule(settledPage)`，本地页签是点击式（非滑动分页），点击即等价于落定。
 *
 * 三处本地承载差异，都在代码处注明：
 * 1. 上游 `HtmlContent` 是 WebView 渲染 HTML，本地由 `RichIntro` 的 `<usehtml>` 分支承载
 *    （`RichIntro` 注释即写明对齐 `ui/widget/components/text/HtmlContent.kt:377-395`）。
 * 2. 上游 `DictWebSheet` 是在字典弹层里再叠一层 bottomSheet 显示网页；本地由容器的
 *    `OpenWebPage` effect 交给页面（落到 `SourceWebPage` 整页打开），弹层只发 intent、不自己开页。
 * 3. 上游 `rememberPagerAnimatedHeight` 是带动画的翻页器高度；本地取各页实测高度的最大值
 *    并夹在 [fallback/2, max] 之间（行为差异已在本文件常量注释与 `docs` 记录）。
 */
import { ReaderSheetShell } from './ReaderSheetShell';
import { AppTabRow } from './AppTabRow';
import { RichIntro } from './RichIntro';
import { AppGlyph } from './AppGlyph';
import {
  DictEmptyReason,
  DictIntent,
  DictPageUiState,
  DictUiState,
  dictIntentLoad,
  dictIntentOpenSelectedRuleInWebView,
  dictIntentSelectRule,
  emptyDictUiState
} from '../domain/contract/DictContract';
import {
  BODY_MEDIUM, LABEL_MEDIUM, TITLE_MEDIUM
} from './typography/TypographyTokens';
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

@Component
export struct DictSheet {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';

  @Prop @Watch('onQueryChanged') show: boolean = false;
  /** 待查词，上游弹层标题就是它（未 trim 的原文）。 */
  @Prop @Watch('onQueryChanged') word: string = '';
  /** 容器状态快照。 */
  @Prop state: DictUiState = emptyDictUiState();

  onDismiss: () => void = () => {};
  onIntent: (intent: DictIntent) => void = (_intent: DictIntent) => {};

  /** 翻页器高度：取各页实测高度的最大值，兜底 200（对齐上游 `rememberPagerAnimatedHeight`）。 */
  @State private pagerHeight: number = DICT_PAGER_FALLBACK_HEIGHT;

  private pageHeights: number[] = [];

  onQueryChanged(): void {
    if (this.show) {
      this.onIntent(dictIntentLoad(this.word));
    }
  }

  aboutToAppear(): void {
    if (this.show) {
      this.onIntent(dictIntentLoad(this.word));
    }
  }

  /** 上游 `state.selectedIndex.coerceIn(0, state.rules.lastIndex.coerceAtLeast(0))`。 */
  private effectiveIndex(): number {
    const last: number = this.state.rules.length - 1;
    const upper: number = last > 0 ? last : 0;
    if (this.state.selectedIndex < 0) {
      return 0;
    }
    return this.state.selectedIndex > upper ? upper : this.state.selectedIndex;
  }

  /** 空态文案，对齐上游 `DictContent` 里的 `emptyMessageFor`。 */
  private emptyMessageFor(reason: DictEmptyReason | undefined): string {
    if (reason === 'BlankWord') {
      return Strings.get('cannot_empty');
    }
    if (reason === 'NoRules') {
      return Strings.get('empty');
    }
    if (reason === 'NoResult') {
      return Strings.get('search_empty');
    }
    return '';
  }

  /** 单页取 `pages[selectedIndex]`，缺失时回退整页空态（上游 `?: DictPageUiState(emptyReason = state.emptyReason)`）。 */
  private pageStateAt(index: number): DictPageUiState {
    const page: DictPageUiState | undefined = this.state.pages[index];
    if (page === undefined) {
      return { isLoading: false, htmlContent: '', emptyReason: this.state.emptyReason };
    }
    return page;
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

  private ruleTitles(): string[] {
    return this.state.rules.map((rule): string => rule.name);
  }

  @Builder
  private titleRow() {
    Row() {
      Text(this.word.length > 0 ? this.word : Strings.get('dict'))
        .fontSize(TITLE_MEDIUM)
        .fontColor(this.themeColorTextPrimary)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1);
      // 上游 `MediumTonalButton(icon = OpenInBrowser, contentDescription = 网页)`：无禁用态，
      // 规则缺失或词为空时由容器提前返回，所以这里不加 `.enabled()`、也不改色。
      Row() {
        AppGlyph({ name: 'web', glyphSize: 20, tint: this.themeColorTextSecondary })
        Text(Strings.get('source_tab_web_view'))
          .fontSize(LABEL_MEDIUM)
          .fontColor(this.themeColorAccent)
          .margin({ left: 6 })
      }
      .padding({ left: 10, right: 10, top: 6, bottom: 6 })
      .onClick(() => {
        this.onIntent(dictIntentOpenSelectedRuleInWebView());
      })
      .accessibilityText(Strings.get('source_tab_web_view'))
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 8 })
  }

  @Builder
  private pageBody(index: number) {
    Column() {
      if (this.pageStateAt(index).isLoading) {
        Column() {
          LoadingProgress().width(36).height(36).color(this.themeColorAccent)
        }
        .width('100%')
        .height(DICT_LOADING_HEIGHT)
        .justifyContent(FlexAlign.Center)
      } else if (this.emptyMessageFor(this.pageStateAt(index).emptyReason).length > 0) {
        Column() {
          Text(this.emptyMessageFor(this.pageStateAt(index).emptyReason))
            .fontSize(BODY_MEDIUM)
            .fontColor(this.themeColorTextTertiary)
            .textAlign(TextAlign.Center)
        }
        .width('100%')
        .padding(DICT_EMPTY_PADDING)
        .justifyContent(FlexAlign.Center)
      } else if (this.pageStateAt(index).htmlContent.length > 0) {
        // 上游 HtmlContent 的本地承载就是 RichIntro 的 <usehtml> 分支。
        RichIntro({
          intro: '<usehtml>' + this.pageStateAt(index).htmlContent + '</usehtml>',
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
        this.pageBody(this.effectiveIndex());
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
        selectedIndex: this.effectiveIndex(),
        onSelect: (index: number) => {
          this.onIntent(dictIntentSelectRule(index));
        }
      })
        .padding({ left: 16, right: 16 })
      Scroll() {
        Column() {
          this.pageBody(this.effectiveIndex());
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
          if (this.state.rules.length > 1) {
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
