/**
 * 标题排版（字号/字重/颜色/对齐/间距/分页标题）
 *
 * 从 `pages/ReaderPage.ets` 抽出（批12 拆分 ReaderPage，B 方案）。
 *
 * 搬迁纪律：方法体逐字照抄；页面侧的 `this.xxx` 由本类的同名访问器 / 转发方法解析，
 * 因此被搬方法体一行未改。
 */

import { Book } from '../../../model/Book';
import { BookRepository } from '../../../data/repository/BookRepository';
import { LocalReaderTitleBlock } from '../../../pages/LocalReaderPaginator';
import { LocalReaderTitleSegment } from '../../../pages/LocalReaderPaginator';
import { ReaderTitleSegment } from '../../../data/model/ReaderTitleSegmentation';
import { appContainer } from '../../../di/AppContainer';
import { readerTextGlyphCount } from '../style/ReaderCanvasStyleCodec';
import { segmentReaderTitle } from '../../../data/model/ReaderTitleSegmentation';

/** ReaderTitleLayoutController 所需的宿主能力。页面侧用 struct 直接实现本接口。 */
export interface ReaderTitleLayoutHost {
  // ---- 状态（页面 @State / @Prop / 字段的 get/set 桥）----
  getBook(): Book;
  getDisplayChapterTitle(): string;
  getFontSize(): number;
  getReaderNightMode(): boolean;
  getReaderTitleFontFamily(): string;
  getTextBold(): number;
  getTitleBold(): number;
  getTitleBottomSpacing(): number;
  getTitleColor(): string;
  getTitleColorNight(): string;
  getTitleLineSpacingExtra(): number;
  getTitleLineSpacingSub(): number;
  getTitleMode(): number;
  getTitleSegDistance(): number;
  getTitleSegFlag(): string;
  getTitleSegScaling(): number;
  getTitleSegType(): number;
  getTitleSize(): number;
  getTitleSizeRelative(): boolean;
  getTitleTopSpacing(): number;

  // ---- 页面动作 ----
  getUIContext(): UIContext;
  getReaderLetterSpacingVp(fontSize: number): number;
  getReaderTextLetterSpacingWidth(value: string, fontSize: number): number;
  getReadingTextColor(): string;
  isCurrentChapterVolume(): boolean;
  resolveTitleSegments(title: string): ReaderTitleSegment[];
}

/** 标题排版（字号/字重/颜色/对齐/间距/分页标题） 逻辑。构造时接管宿主引用。 */
export class ReaderTitleLayoutController {
  private host: ReaderTitleLayoutHost;

  constructor(host: ReaderTitleLayoutHost) {
    this.host = host;
  }

  // ===== 访问器：把页面侧 get/set 桥成「像字段一样」的成员 =====

  get book(): Book {
    return this.host.getBook();
  }

  get displayChapterTitle(): string {
    return this.host.getDisplayChapterTitle();
  }

  get fontSize(): number {
    return this.host.getFontSize();
  }

  get readerNightMode(): boolean {
    return this.host.getReaderNightMode();
  }

  get readerTitleFontFamily(): string {
    return this.host.getReaderTitleFontFamily();
  }

  get textBold(): number {
    return this.host.getTextBold();
  }

  get titleBold(): number {
    return this.host.getTitleBold();
  }

  get titleBottomSpacing(): number {
    return this.host.getTitleBottomSpacing();
  }

  get titleColor(): string {
    return this.host.getTitleColor();
  }

  get titleColorNight(): string {
    return this.host.getTitleColorNight();
  }

  get titleLineSpacingExtra(): number {
    return this.host.getTitleLineSpacingExtra();
  }

  get titleLineSpacingSub(): number {
    return this.host.getTitleLineSpacingSub();
  }

  get titleMode(): number {
    return this.host.getTitleMode();
  }

  get titleSegDistance(): number {
    return this.host.getTitleSegDistance();
  }

  get titleSegFlag(): string {
    return this.host.getTitleSegFlag();
  }

  get titleSegScaling(): number {
    return this.host.getTitleSegScaling();
  }

  get titleSegType(): number {
    return this.host.getTitleSegType();
  }

  get titleSize(): number {
    return this.host.getTitleSize();
  }

  get titleSizeRelative(): boolean {
    return this.host.getTitleSizeRelative();
  }

  get titleTopSpacing(): number {
    return this.host.getTitleTopSpacing();
  }

  getUIContext(): UIContext {
    return this.host.getUIContext();
  }

  // ===== 簇外页面方法的同名转发（方法体因此不用改） =====

  getReaderLetterSpacingVp(fontSize: number): number {
    return this.host.getReaderLetterSpacingVp(fontSize);
  }

  getReaderTextLetterSpacingWidth(value: string, fontSize: number): number {
    return this.host.getReaderTextLetterSpacingWidth(value, fontSize);
  }

  getReadingTextColor(): string {
    return this.host.getReadingTextColor();
  }

  isCurrentChapterVolume(): boolean {
    return this.host.isCurrentChapterVolume();
  }

  resolveTitleSegments(title: string = this.displayChapterTitle): ReaderTitleSegment[] {
    return this.host.resolveTitleSegments(title);
  }

  // ===== 以下方法体逐字照抄自 ReaderPage.ets =====

  getReaderFontWeight(): number {
    if (this.textBold === 0) { return 400; }
    if (this.textBold === 1) { return 900; }
    if (this.textBold === 2) { return 300; }
    return Math.max(100, Math.min(900, this.textBold));
  }

  /**
   * 标题字号（fp），对齐上游 ReadBookConfig.kt:669-676：
   * 相对模式 = 正文字号 + titleSize，绝对模式 = titleSize，两者都至少 1。
   */
  resolveTitleSizeFp(): number {
    const resolved = this.titleSizeRelative ? this.fontSize + this.titleSize : this.titleSize;
    return Math.max(1, resolved);
  }

  /**
   * 标题字重，对齐上游 LegacyReaderPaginationStyleFactory.kt:113-119 的 resolveWeight：
   * 1 → 900、2 → 300、100..900 原值、其余（含默认 500）→ 400。
   */
  resolveTitleWeight(): number {
    if (this.titleBold === 1) { return 900; }
    if (this.titleBold === 2) { return 300; }
    if (this.titleBold >= 100 && this.titleBold <= 900) { return this.titleBold; }
    return 400;
  }

  /** 标题颜色：配置为空串表示未设置，回落正文色（上游 resolvedTitleColor 取 0 时同理）。 */
  resolveTitleColor(): string {
    const configured = this.readerNightMode ? this.titleColorNight : this.titleColor;
    return configured.length > 0 ? configured : this.getReadingTextColor();
  }

  /** 标题对齐：0 居左、1 居中、2 隐藏（隐藏时不渲染，这里只处理前两种）。 */
  resolveTitleAlign(): TextAlign {
    return this.titleMode === 1 ? TextAlign.Center : TextAlign.Start;
  }

  /** 标题上间距，上游 titleTopSpacing 按 dp 直接换算（LegacyReaderPaginationStyleFactory.kt:101）。 */
  resolveTitleTopSpacing(): number {
    return Math.max(0, this.titleTopSpacing);
  }

  /** 标题下间距，上游 titleBottomSpacing 按 dp 直接换算。 */
  resolveTitleBottomSpacing(): number {
    return Math.max(0, this.titleBottomSpacing);
  }

  /**
   * 标题行距倍率，对齐上游 LegacyReaderPaginationStyleFactory.kt:98-101：
   * titleLineSpacingExtra / 10 与 titleLineSpacingSub / 10 都是「行高的十分之几」。
   * 首段用 Extra，副标题段用 Sub。
   */
  resolveTitleLineSpacingFactor(isSubtitle: boolean): number {
    const configured = isSubtitle ? this.titleLineSpacingSub : this.titleLineSpacingExtra;
    return Math.max(0, configured) / 10;
  }

  /** 是否渲染标题：上游 titleMode 为 2 时整块隐藏（ReadBookConfig.kt:267）。 */
  isReaderTitleVisible(): boolean {
    return this.titleMode !== 2 && this.displayChapterTitle.length > 0;
  }

  /**
   * 标题在分页时占多少行。逐段累加每段的行高（首段用 titleLineSpacingExtra，
   * 副标题段用 titleLineSpacingSub），再加上下间距与段间距。
   * 上游标题参与排版度量（LegacyReaderPaginationStyleFactory.kt:51-57），这里同口径。
   */
  measureTitleReservedLines(context: UIContext, width: number, lineHeight: number,
    title: string = this.displayChapterTitle): number {
    // 标题不渲染（titleMode 为 2 或标题为空）时不占任何行高。
    if (!this.isReaderTitleVisible() || title.length === 0) { return 0; }
    const segments = segmentReaderTitle(title, {
      type: this.titleSegType,
      distance: this.titleSegDistance,
      delimiter: this.titleSegFlag,
      subtitleScale: this.titleSegScaling
    });
    const baseSize = this.resolveTitleSizeFp();
    let total = 0;
    for (let index = 0; index < segments.length; index++) {
      const segment = segments[index] as ReaderTitleSegment;
      const segmentSize = Math.max(1, baseSize * segment.fontSizeScale);
      const segmentWidth = appContainer().readerFont.measureTextWidth(
        context, segment.text, this.readerTitleFontFamily, segmentSize, this.resolveTitleWeight()) +
        this.getReaderTextLetterSpacingWidth(segment.text, segmentSize);
      const baseHeight = appContainer().readerFont.measureLineHeight(
        context, this.readerTitleFontFamily, segmentSize);
      const spacedHeight = baseHeight * (1 + this.resolveTitleLineSpacingFactor(segment.isSubtitle));
      const lines = Math.max(1, Math.ceil(segmentWidth / Math.max(1, width)));
      total += lines * spacedHeight;
    }
    return Math.ceil((total + this.titleTopSpacing + this.titleBottomSpacing) / lineHeight);
  }

  /**
   * 排版本题块用的章标题。
   *
   * 章节缓存（`BookRepository.cachedChapterTitles`，同步可读）是唯一来源：
   * 邻章预排时当前章标题还没切过去，真页重排时 `displayChapterTitle` 又滞后于
   * `applyTitle`，只有章节缓存两处都能立刻拿到**同一个**字符串。标题块参与排版流
   * （会占行、会决定首页断页），两边只要差一个字，排出来的页数和页内断点就不同，
   * 页表整表替换时必然错位。显示层的替换规则效果留在页眉，不进排版。
   */
  resolvePaginationTitle(chapterIndex: number): string {
    const titles = appContainer().book.cachedChapterTitles(this.book);
    const cached = titles[chapterIndex];
    if (cached !== undefined && cached.length > 0) { return cached; }
    return this.displayChapterTitle;
  }

  /**
   * 构造章标题块，交给分页器排进块流。
   *
   * 上游标题是带 `isTitle` 标记的普通文本块，与正文共用同一个 `y` 游标和同一条换页判定
   * （`ReaderPaginator.kt:1112-1116`），所以标题会跟着正文一起翻页、一起滚动。
   * 本地旧实现把标题留在画布外当 ArkUI 组件，滚动模式下标题不跟着滚，就成了 KI-REL2。
   *
   * 三个开关的口径照抄上游唯一生产赋值处 `LegacyReaderChapterPaginator.kt:291`、`:321-326`：
   * - `titlePageBreakAfter = singleImage && content.textList.isNotEmpty()`
   *   —— 只有单图模式且本章有正文，标题才独占一页；空正文的单图章不插纯标题页。
   * - `titlePageCenterVertical = content.textList.isEmpty() || singleImage`
   *   —— 空正文或单图模式时首页整页垂直居中。
   * - `titleAlignment = CENTER` 当 `titleMode == 1 || isVolume || 空正文 || singleImage`。
   *
   * @param contentLength 本章正文的字符数（用于判断「有没有正文」）
   * @param singleImage 当前是否单图模式（`activeImageStyle === 'SINGLE'`）
   */
  buildReaderTitleBlock(context: UIContext, width: number, lineHeight: number,
    contentLength: number, singleImage: boolean, title: string = this.displayChapterTitle): LocalReaderTitleBlock | undefined {
    if (this.titleMode === 2 || title.length === 0) { return undefined; }
    const segments = this.resolveTitleSegments(title);
    if (segments.length === 0) { return undefined; }
    const baseSize = this.resolveTitleSizeFp();
    const hasBody = contentLength > 0;
    const isVolume = this.isCurrentChapterVolume();
    const titleSegments: LocalReaderTitleSegment[] = [];
    for (let index = 0; index < segments.length; index++) {
      const segment = segments[index] as ReaderTitleSegment;
      const segmentSize = Math.max(1, baseSize * segment.fontSizeScale);
      const baseHeight = appContainer().readerFont.measureLineHeight(context, this.readerTitleFontFamily, segmentSize);
      const segmentLineHeight = Math.max(1, baseHeight * (1 + this.resolveTitleLineSpacingFactor(segment.isSubtitle)));
      // 段间距：上游 `processBlock` 里「下一段还是标题 → titleSegmentSpacingPx × titleSpacingScale」，
      // 这里下一段是副标题就用副标题段距，否则用正文段距的同等口径。
      const nextSegment = index + 1 < segments.length ? segments[index + 1] as ReaderTitleSegment : undefined;
      const spacingAfter = nextSegment === undefined ? 0
        : Math.max(1, baseSize * (nextSegment.fontSizeScale)) * this.resolveTitleLineSpacingFactor(nextSegment.isSubtitle);
      titleSegments.push({
        text: segment.text,
        fontSizeScale: segment.fontSizeScale,
        lineHeightVp: segmentLineHeight,
        spacingAfter: spacingAfter,
        // 标题改走正文同一个断行引擎（#1016）后，引擎要按段拿字体族/字号/字重/字间距，
        // 否则断出来的行宽与画出来的行宽对不上（断行说放得下、绘制却超出去）。
        fontFamilies: [this.readerTitleFontFamily],
        fontSizeFp: segmentSize,
        fontWeight: this.resolveTitleWeight(),
        letterSpacingVp: this.getReaderLetterSpacingVp(segmentSize)
      });
    }
    return {
      segments: titleSegments,
      topSpacing: this.resolveTitleTopSpacing(),
      bottomSpacing: this.resolveTitleBottomSpacing(),
      centered: this.titleMode === 1 || isVolume || !hasBody || singleImage,
      pageBreakAfter: singleImage && hasBody,
      centerVertical: !hasBody || singleImage,
      measureWidth: (text: string, fontSizeScale: number): number => {
        const size = Math.max(1, baseSize * fontSizeScale);
        return appContainer().readerFont.measureTextWidth(context, text, this.readerTitleFontFamily, size,
          this.resolveTitleWeight()) + this.getReaderTextLetterSpacingWidth(text, size);
      },
      vpScalePx: context.vp2px(1),
      fpScalePx: context.fp2px(1)
    };
  }
}
