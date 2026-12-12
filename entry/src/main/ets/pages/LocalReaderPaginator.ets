import { LocalSemanticDocument, LocalSemanticParagraph, LocalSemanticPart } from '../data/model/LocalTextSemantics';
import { SemanticInlineStyle, SemanticParagraphDecoration } from '../lib/HtmlStyledText';
import { CastLineLayout, CastLinePiece, LocalReaderCastLayout } from '../reader/cast/CastLineLayout';
import { resolveReaderImageOptions } from '../reader/legacy/ReaderImageOptionsResolver';
import {
  isReaderStandaloneImage,
  readerImageRequestedWidthPx,
  resolveReaderImageLayout
} from '../reader/core/layout/ReaderImageLayout';
import { ReaderImageLayoutMode } from '../reader/core/layout/ReaderImageOptions';
import {
  ReaderTextLayoutEngine,
  ReaderTextLayoutItem,
  ReaderTextLayoutLine,
  ReaderTextLayoutPart,
  ReaderTextLayoutStyle
} from '../reader/core/layout/ReaderTextLayoutEngine';

export interface LocalReaderLineItem {
  /**
   * `text` 是普通文字；`image` 是行内图片；`roleCast` / `bgmScene` 是角色演出与配乐胶囊，
   * 对齐上游 `ReaderMeasuredInlineItem.RoleCast` / `BgmScene`（`ReaderPaginator.kt:158-199`）：
   * 它们有固定宽高、不可断行、不参与两端对齐的 gap 拉伸。
   */
  kind: 'text' | 'image' | 'roleCast' | 'bgmScene';
  value: string;
  width: number;
  height: number;
  startPosition: number;
  endPosition: number;
  leadingIndent: boolean;
  /**
   * 章标题字号的相对倍数（0 或未设置表示正文元素）。
   *
   * 上游标题是排版流里的普通文本块，只是带 `isTitle` 标记、字号按段缩放
   * （`ReaderChapterSource.kt:8-14`、`ReaderChapterBlockMeasurer.kt:260-270`）。
   * 绘制层据此换用标题样式，而不是另起一套画布外组件。
   */
  titleFontScale?: number;
  /** 角色胶囊：声音池标签（`RoleCast.voicePoolLabel`）。 */
  voicePoolLabel?: string;
  /** 角色胶囊：本句在章内的引号序号（`RoleCast.quoteOrdinal`），用于反查变声标记。 */
  quoteOrdinal?: number;
  /** 角色胶囊：是否挂变声标记（`RoleCast.voiceEffectMark`）。 */
  voiceEffectMark?: boolean;
  /** 角色胶囊：角色 id 与头像地址（`RoleCast.characterId` / `avatarUri`）。 */
  characterId?: string;
  avatarUri?: string;
  /** 配乐胶囊：曲目名与所属正文段落序号（`BgmScene.trackName` / `paragraphIndex`）。 */
  trackName?: string;
  paragraphOrdinal?: number;
  /**
   * 行内图标记（对齐上游 `ReaderElement.Image.inline`）。
   *
   * 绘制期要用它分流：行内图按「宽恒为一个字符格、高随实际位图长宽比」重算几何
   * （`ReaderImageDrawLayout.inlineCell`），整图按「等比内接居中」重算（`fitCenter`）。
   * 不标的话画布只能照测量期的 box 铺满，位图长宽比与测量值不一致时会被拉伸变形。
   */
  inlineImage?: boolean;
  /**
   * 该片段指向的链接地址。上游 `ReaderPage.kt:245` 的 `ReaderElement.Text.link`，
   * 绘制时改取强调色并加下划线（`ReaderPage.kt:260/:263` 的 `resolvedColorArgb`
   * 与 `drawsLinkUnderline`）。
   */
  link?: string;
  /**
   * `<usehtml>` 富文本块的行内样式（上游 `ReaderInlineSourceStyle`，11 字段）。
   *
   * 普通正文恒为空：上游只有 `AndroidReaderHtmlSourceResolver.styleAt()` 会产出它。
   * 分页期只做透传，不改测宽与行高（对齐 `ReaderChapterBlockMeasurer.kt:329` 的
   * `baseStyle.merge(item.style)` 只改字形属性），落画面由画布按区间注入。
   */
  inlineStyle?: SemanticInlineStyle;
  /**
   * 块级图片的水平对齐：0 = 列左（START）、1 = 列居中（CENTER）、2 = 列右（END）。
   *
   * 对齐上游 `ReaderPaginator.kt:651-654 addImage()`：上游在**排版期**就把 x 折进元素
   * 坐标（`START/JUSTIFY -> columnLeft()`、`CENTER -> columnLeft() + (列宽-宽)/2`、
   * `END -> columnLeft() + 列宽 - 宽`），绘制期只按 bounds 铺。本地分页器不算绝对 x，
   * 所以把对齐档带进 item，由 `ReaderCanvasSurface.layoutPage` 在版面阶段换算成 box.left。
   * 取值来自书级 `imageStyle` 的 `LEFT`/`RIGHT`（上游 `LegacyReaderChapterPaginator.kt:154-159`），
   * 未设置按 CENTER。
   */
  imageAlignment?: number;
}

export interface LocalReaderLine {
  items: LocalReaderLineItem[];
  height: number;
  paragraphSpacingAfter: number;
  imageOnly: boolean;
  verticalSpaceBefore: number;
  startPosition: number;
  endPosition: number;
  justifyGap: number;
  /** 该行未拉伸时的文字实际宽度，供自绘下划线决定线段右端。 */
  contentWidth: number;
  /** 1 = 本行水平居中（标题段），0 或未设置 = 按正文对齐。 */
  titleAlign?: number;
  /** 本行是章标题行：不参与两端对齐，也不落正文命中样式。 */
  titleLine?: boolean;
  /**
   * HTML 富文本块的按词边界对齐：本行每个空格额外摊到的宽度（vp）。
   *
   * 对齐上游 `addInlineParagraph` 的 `wordSpaceExtra`（`ReaderPaginator.kt:864-867`）：
   * 剩余宽度均分给行内空格，而不是每个字间隙——中英混排时后者会把英文单词拆散。
   * `justifyAtWordBoundaries` 由 `ReaderChapterBlockMeasurer.kt:313` 置为 `fromHtmlBlock`，
   * 所以只有 `<usehtml>` 富文本块的行会是非零；其余恒为 0。
   */
  wordSpaceExtra: number;
  /**
   * 本段首行的左缩进宽度（vp），对应上游 `ReaderMeasuredBlock.InlineParagraph.indentWidthPx`
   * （`ReaderChapterBlockMeasurer.kt:305-307`：`indentWidthPx = if (needsIndent) bodyIndentWidth
   * else htmlFirstLineMargin`）。
   *
   * 上游的 `needsIndent`（两字正文缩进）与 HTML 段落 margin **互斥**：有正文缩进时 margin 不叠加。
   * 本地同样：`LocalSemanticPart.leadingIndent` 为真的段，这个字段恒为 0。
   * 画布按它把本行文字整体右移，断行期也已按 `contentWidth - 本值` 收紧（两处必须同源）。
   */
  firstLineMarginVp?: number;
  /**
   * 本段续行的左缩进宽度（vp），对应上游 `restLineIndentWidthPx`。
   *
   * 上游 `ReaderPaginator.kt:841` 落笔时 `val indent = if (lineIndex == 0) indentWidth
   * else paragraph.restLineIndentWidthPx`，断行期（`:722-745`）也按同一对值收紧可用宽，
   * 所以续行缩进**每行都要扣**，不是只扣首行。
   */
  restLineMarginVp?: number;
  /**
   * 本段的对齐档：-1 未指定 / 0 左（START）/ 1 居中（CENTER）/ 2 右（END）。
   *
   * 对齐上游 `ReaderPaginator.kt:872-874`：`x = columnLeft() + indent + when(alignment) {
   * CENTER -> (available - naturalWidth) / 2; END -> (available - naturalWidth); else -> 0 }`。
   * 与 `titleAlign` 是两套东西：`titleAlign` 只服务章标题段，这里是 HTML 块级 `text-align`。
   */
  alignment?: number;
  /**
   * 本段的段落装饰标记（引用块竖线 / 列表圆点），对齐上游 `ReaderElement.ParagraphMarker`
   * （`ReaderPage.kt:336-341`）。坐标为「相对列左 x + 相对行盒顶 y」，由画布物化成绝对坐标。
   *
   * 上游 BULLET **只在本段第 0 行**产出（`ReaderPaginator.kt:877-905` 的 `if (lineIndex == 0)`），
   * 所以续行上只有 QUOTE 竖线。
   */
  markers?: LocalReaderMarker[];
}

/**
 * 一条已定型的直线（对齐上游 `ReaderElement.Rule`，`ReaderPage.kt:343-352`）。
 *
 * 上游由 `ReaderPaginator.addPageUnderline()`（`ReaderPaginator.kt:436-452`）在每行末尾
 * 追加一个 Rule，把整页正文下划线做成**分页产物**：线段起止与颜色/线型在分页期定死，
 * 绘制期只按 bounds 画一条线。本地原来在绘制期用 `drawLineUnderline()` 按当前样式现算，
 * 样式一变整屏下划线跟着变，和上游「随页定型」的行为不同。
 *
 * 本地分页器不计算行的绝对 y（y 由 `ReaderCanvasSurface.layoutPage` 现算），
 * 所以这里记「挂在本页第几行」而不是绝对坐标；y 由绘制层按 `lineIndex` 取行盒后物化。
 * 长度单位与分页器其余量一致：vp。
 */
export interface LocalReaderRule {
  /** 挂在本页 `lines` 的第几行。 */
  lineIndex: number;
  /** 线段起点相对列左的偏移（vp）。上游 extendToColumn 时为 0（= 列左）。 */
  startVp: number;
  /** 线段终点相对列左的偏移（vp）。 */
  endVp: number;
  /** 相对行盒底部的偏移（vp），可负（对应 underlinePadding − 10）。 */
  offsetVp: number;
  colorArgb: number;
  widthVp: number;
  dashed: boolean;
  dashOnVp: number;
  dashOffVp: number;
}

/**
 * 整页正文下划线的分页期配置（对齐上游 `ReaderPageUnderline`，`ReaderPaginator.kt:21-29`）。
 *
 * 上游由 `LegacyReaderPaginationStyleFactory.kt:65-77` 从阅读配置构造后交给分页器；
 * 本地由 `ReaderPage.buildReaderPageUnderline()` 构造。长度单位 vp（与分页器一致）。
 */
export interface LocalReaderPageUnderline {
  colorArgb: number;
  widthVp: number;
  offsetVp: number;
  extendToColumn: boolean;
  dashed: boolean;
  dashOnVp: number;
  dashOffVp: number;
}

/** 一段章标题（按 `titleSegType` 切段后的结果）。 */
export interface LocalReaderTitleSegment {
  text: string;
  /** 相对标题基准字号的倍数（副标题段由 `titleSegScaling` 缩放）。 */
  fontSizeScale: number;
  /**
   * 该段的行高（vp）。
   *
   * 上游首段与副标题段用不同的行距倍率（`titleLineSpacingExtra` / `titleLineSpacingSub`，
   * 见 `LegacyReaderPaginationStyleFactory.kt:98-101`），所以行高按段算好带进来，
   * 分页器不自己推。
   */
  lineHeightVp: number;
  /** 该段之后的分段间距（vp）。 */
  spacingAfter: number;
  /**
   * 该段的字体族，顺序即回退顺序（上游标题与正文共用一套断行，字体族必须一起带进来，
   * 否则断出来的行宽与画出来的行宽对不上）。
   */
  fontFamilies: string[];
  /** 该段的字号（fp，已按 `fontSizeScale` 缩放后的绝对值）。 */
  fontSizeFp: number;
  /** 该段的字重（100..900）。 */
  fontWeight: number;
  /** 该段的字间距（vp）。 */
  letterSpacingVp: number;
}

/**
 * 章标题块：上游把标题当普通文本块排进块流，与正文共用同一个 `y` 游标与
 * 同一条「`y + 行高 > contentBottom` 就换页」判定（`ReaderPaginator.kt:1112-1116`）。
 * 这里同样按块交给分页器，标题因此会跟着正文一起翻页、一起滚动。
 */
export interface LocalReaderTitleBlock {
  segments: LocalReaderTitleSegment[];
  /** 标题块上间距（vp，上游 `titleTopSpacingPx`）。 */
  topSpacing: number;
  /** 标题排完、后面接正文时的下间距（vp，上游 `titleBottomSpacingPx`）。 */
  bottomSpacing: number;
  /** 标题是否水平居中（上游 `titleAlignment`）。 */
  centered: boolean;
  /** 标题排完后强制断页（上游 `titlePageBreakAfter`）。 */
  pageBreakAfter: boolean;
  /** 首页只有标题时整页垂直居中（上游 `titlePageCenterVertical`）。 */
  centerVertical: boolean;
  /** 按段内相对字号倍率测量文字宽度（vp）。 */
  measureWidth: (text: string, fontSizeScale: number) => number;
  /**
   * vp → px 的换算比例（`UIContext.vp2px(1)`）。
   *
   * 标题改走正文同一个断行引擎（#1016）后，引擎的 `ReaderTextLayoutStyle` 需要这两个比例；
   * 它们只跟设备密度有关，按块带进来比逐段带更省。
   */
  vpScalePx: number;
  /** fp → px 的换算比例（`UIContext.fp2px(1)`）。 */
  fpScalePx: number;
}

/**
 * 一条段落装饰标记（对齐上游 `ReaderElement.ParagraphMarker`，`ReaderPage.kt:336-341`）。
 *
 * 上游两种形态（`ReaderPaginator.kt:877-905`）：
 * - QUOTE：`bounds = (colLeft + leadingOffset + size/2, y) - (同 x, y + lineHeight)`，
 *   `strokeWidthPx = sizePx`，`circular = false` → 竖线；
 * - BULLET：`bounds = (colLeft + leadingOffset + size, y + lineHeight/2) - (同 x, 同 y)`，
 *   `strokeWidthPx = sizePx * 2`，`circular = true` → 实心圆（半径 = strokeWidthPx / 2 = sizePx）。
 *
 * 本地分页器不算行的绝对 y，所以这里记「相对列左的 x」与「相对行盒顶的 y」，由绘制层物化。
 * 长度单位与分页器其余量一致：vp。
 */
export interface LocalReaderMarker {
  /** 相对列左的 x（vp）：竖线是线心 x，圆点是圆心 x。 */
  xVp: number;
  /** 相对行盒顶的纵向位置（vp）：竖线是线顶，圆点是圆心 y。 */
  yVp: number;
  /** 竖线的线底相对行盒顶的偏移（vp）；圆点忽略本字段。 */
  bottomVp: number;
  /** 竖线的线宽 / 圆点的半径（vp）。 */
  sizeVp: number;
  /** 线色或圆色；`0` 表示回落正文色（上游 `BulletSpan` 的 wantColor=false）。 */
  colorArgb: number;
  /** 真 = 画圆点（BULLET），假 = 画竖线（QUOTE）。 */
  circular: boolean;
}

export interface LocalReaderPage {
  lines: LocalReaderLine[];
  startPosition: number;
  endPosition: number;
  titleOnly: boolean;
  /**
   * 每行落在第几列（双页模式用），长度与 `lines` 相同。
   * 对齐上游 `ReaderPaginator.advanceColumn()`：先填满第 0 列再填第 1 列，
   * 两列都满才 `finishPage()`，即「一个 page 装两列」。单页模式下全为 0。
   */
  lineColumns: number[];
  /**
   * 整屏居中的提示文案（「加载数据中…」/「继续滑动以加载下一章…」）。
   * 有值即占位页：不排正文，`lines` 为空，绘制时整屏居中画这一行字。
   * 对齐上游 `ReadBookController.centeredReaderMessagePage`（`ReadBookController.kt:3051-3100`）。
   */
  messageText?: string;
  /**
   * 整页内容垂直居中。
   *
   * 上游 `titlePageCenterVertical`：页成型后回改第一页，把整页元素按 `delta` 平移
   * （`ReaderPaginator.kt:50-51`、`:369-389`）。判据是「页内全是 `emphasized` 的 Text」，
   * 即本页只有标题。
   */
  centerVertical?: boolean;
  /**
   * 本页逐列的底部对齐位移（vp）。
   *
   * 对齐上游 `ReaderPaginator.justifyColumnBottom()`（`feature/reader/core/layout/ReaderPaginator.kt:481-499`）：
   * 上游把位移直接写进元素 bounds（shiftElement），所以它是**分页产物**——每页带着自己的值定型，翻页不再变。
   * 本地原来在绘制期按「当前页」现算一份、画布上所有页共用，翻页时整屏行位置会跳。
   * 长度为列数（1 或 2），空或全 0 表示不需要对齐。
   */
  bottomJustifyGapByColumn?: number[];
  /**
   * 页身份：本页属于第几章（对齐上游 `ReaderPageId.chapterIndex`，`ReaderPage.kt:5`）。
   * 可选是为了不一次改崩下游 52 处 `currentPageIndex` 引用；页层批次 3 只补身份、不改行为，
   * 页层批次 4 页表跨章后由各章 `paginate()` 结果拼窗口表时按此字段筛章。
   */
  chapterIndex?: number;
  /**
   * 章内页号（对齐上游 `ReaderPageId.pageIndex`）：本页在本章页序列里的 0..n-1。
   * 注意它不是页表内下标——页表跨章后两者不同；章内页号由身份字段现算，不复用数组下标。
   */
  pageIndex?: number;
  /**
   * 本页的直线元素（对齐上游 `ReaderPage.elements` 里的 `ReaderElement.Rule`）。
   *
   * 和 `bottomJustifyGapByColumn` 同一条路：上游把下划线写进元素列表，所以它是分页产物，
   * 每页带着自己的线段定型。可选是为了兼容没有该字段的老缓存页——绘制层遇到
   * `undefined` 时回落到绘制期现算（见 `ReaderCanvasSurface.layoutPage`）。
   */
  rules?: LocalReaderRule[];
}

export interface LocalReaderImageSize {
  width: number;
  height: number;
}

/**
 * 命中排版对排版的唯一影响（上游 `ReaderChapterBlockMeasurer.kt:376-392`）：
 * 只有字号偏移会改行高，行上/下距是行级留白；颜色、下划线、字重、斜体都只影响绘制。
 * 数值与 `lineHeight` 同单位（vp）。
 */
export interface LocalReaderSizeOffset {
  start: number;
  endExclusive: number;
  extraHeight: number;
  padTop: number;
  padBottom: number;
}

/** 一行命中排版折算出的行高与上下留白（内部用）。 */
interface LocalReaderLineMetrics {
  height: number;
  padTop: number;
  padBottom: number;
}

/**
 * 一张图排完之后的几何结论（内部用，三个 `paginate` 变体共用）。
 *
 * 对齐上游 `ReaderChapterBlockMeasurer.kt:461-472` 的两步：先按逐图 `width` 参数把原图尺寸
 * 换成「请求宽」，再用 `resolveImageLayout` 的结论判行内还是整图。
 */
interface LocalReaderImageDecision {
  /** 换过请求宽之后的图宽（原图比例，未乘页面缩放）。 */
  sourceWidth: number;
  /** 换过请求宽之后的图高。 */
  sourceHeight: number;
  /** 最终排版模式。 */
  mode: ReaderImageLayoutMode;
  /** 是否整图（非行内）。 */
  standalone: boolean;
  /** 整图水平对齐（0 起始 / 1 居中 / 2 末端）。 */
  alignment: number;
}

/**
 * 决定一张图怎么排：逐图参数优先，缺失回落书级。
 *
 * 三个 `paginate` 变体（同步 / 异步 / 无命中样式）此前各自重复一份
 * `normalizedImageStyle === 'TEXT'` 判断，只认书级 `imageStyle`；`[[EPUB_IMAGE:uri;{json}]]`
 * 的分号段被整段丢弃。这里按上游 `ReaderChapterBlockMeasurer.kt:449-472` 收拢成一处。
 *
 * 缺尺寸（`sourceWidth <= 0`）的兜底不在这里：普通书「当成不存在」、图片书用整页占位，
 * 那是调用点的既有口径，保持不动。
 *
 * @param part 图片片段（`imageSource` 带参数段，缺失表示这张图没有逐图参数）
 * @param htmlParagraph 该图是否来自 `<usehtml>` 富文本块（决定 `TEXT` 的判定口径）
 * @param bookImageStyle 书级 `imageStyle`
 * @param sourceWidth 原图宽（vp，已按尺寸缓存查过）
 * @param sourceHeight 原图高（vp）
 * @param standaloneImageThreshold 书级整图阈值（AUTO 模式下超此尺寸即整图）
 * @param availableWidth 正文可用宽（`width` 参数为百分比时的基准）
 * @param bookImageAlignment 书级整图对齐（0 起始 / 1 居中 / 2 末端），由调用点按上游
 *   `LegacyReaderChapterPaginator.kt:155-159` 从书级 `imageStyle` 算出后传进来
 */
function resolveLocalReaderImageDecision(part: LocalSemanticPart, htmlParagraph: boolean,
  bookImageStyle: string, bookImageAlignment: number, sourceWidth: number, sourceHeight: number,
  standaloneImageThreshold: number, availableWidth: number): LocalReaderImageDecision {
  const options = part.imageSource === undefined
    ? undefined
    : resolveReaderImageOptions(part.imageSource, htmlParagraph);
  const layout = resolveReaderImageLayout(options, htmlParagraph, bookImageStyle, bookImageAlignment);
  // 请求宽：比例按正文可用宽折算，px 直接用；换宽时高按原图比例跟着变
  // （上游 `ReaderImageDimensions.withWidth`，`:726-729`）。
  const requestedWidth = readerImageRequestedWidthPx(options, availableWidth);
  let width = sourceWidth;
  let height = sourceHeight;
  if (requestedWidth !== undefined && requestedWidth > 0 && sourceWidth > 0) {
    width = requestedWidth;
    height = sourceHeight * requestedWidth / sourceWidth;
  }
  return {
    sourceWidth: width,
    sourceHeight: height,
    mode: layout.mode,
    standalone: isReaderStandaloneImage(layout.mode, width, height, standaloneImageThreshold),
    alignment: layout.alignment
  };
}

/**
 * 按设备字体度量分页，保留 Android 字符坐标，并对齐默认正文的非末行字距。
 *
 * 断行交给系统原生文本引擎（`reader/ReaderTextLayoutEngine.ets` → `@ohos.graphics.text`），
 * 与上游 Android 的 `StaticLayout` 同一底座：中文避头尾、中西文混排断点、字距都按系统
 * 语言惯例处理。本类只负责「行落在哪一列、行高多少、切到哪一页」。
 */
export class LocalReaderPaginator {

  /** 把一行文本切成 codePoint 序列，供章标题折行（代理对算一个 cluster）。 */
  private static toClusters(text: string): string[] {
    const clusters: string[] = [];
    let cursor = 0;
    while (cursor < text.length) {
      const codePoint = text.codePointAt(cursor);
      const step = codePoint !== undefined && codePoint > 0xFFFF ? 2 : 1;
      clusters.push(text.substring(cursor, cursor + step));
      cursor += step;
    }
    return clusters;
  }

  /**
   * 按行区间扫一遍命中排版，求该行需要抬到多高、上下各留多少白。
   *
   * 旧实现逐字推进游标；改成按行算之后，判据变成「行区间与命中区间是否相交」，
   * 一行里只要有一个字落在命中区，整行就按该区的字号偏移抬高——与逐字取 `max` 等价。
   */
  private static metricsForRange(startPosition: number, endPosition: number, lineHeight: number,
    sizeOffsets: LocalReaderSizeOffset[]): LocalReaderLineMetrics {
    let height = lineHeight;
    let padTop = 0;
    let padBottom = 0;
    for (let index = 0; index < sizeOffsets.length; index++) {
      const span = sizeOffsets[index];
      if (span === undefined) { continue; }
      if (span.endExclusive <= startPosition || span.start >= endPosition) { continue; }
      height = Math.max(height, Math.max(1, lineHeight + span.extraHeight));
      padTop = Math.max(padTop, span.padTop);
      padBottom = Math.max(padBottom, span.padBottom);
    }
    return { height: height, padTop: padTop, padBottom: padBottom };
  }

  static paginate(
    document: LocalSemanticDocument,
    contentWidth: number,
    contentHeight: number,
    lineHeight: number,
    paragraphSpacing: number,
    measureTextWidth: (text: string) => number,
    imageSizes: Map<string, LocalReaderImageSize>,
    imageStyle: string,
    standaloneImageThreshold: number,
    inlineImageWidth: number,
    firstPageReservedLines: number,
    fullJustify: boolean = true,
    columnCount: number = 1,
    sizeOffsets: LocalReaderSizeOffset[] = [],
    titleBlock: LocalReaderTitleBlock | undefined = undefined,
    textStyle: ReaderTextLayoutStyle | undefined = undefined,
    // 页身份的章号：放最后、可选，不动已有形参顺序。页层批次 3 只补身份、不改行为；
    // 单章页表时调用方不传即为 0，页层批次 4 拼窗口表时各章传各章的 chapterIndex。
    chapterIndex: number = 0,
    // 底部对齐的两个判据原本在 ReaderPage 里（@Prop textBottomJustify / usesCanvasScroll()），
    // 现在对齐位移要在分页期算进页产物，判据必须一起下沉。默认 false = 老行为（不算）。
    textBottomJustify: boolean = false,
    continuousScroll: boolean = false,
    // 整页正文下划线的分页期配置。放最后、可选：不传即「没有下划线」，与老调用等价。
    pageUnderline: LocalReaderPageUnderline | undefined = undefined,
    // 角色演出 / 配乐胶囊的分页期配置。不传即「没有角色演出」，与老调用逐字节等价
    // （对齐上游 `ReaderCastOptions.Disabled`：`castTracker` 为 null，整条胶囊通道不启用）。
    castLayout: LocalReaderCastLayout | undefined = undefined,
    // HTML 富文本块的额外行距（对齐上游 `htmlLineSpacingAddPx`，`LegacyReaderChapterPaginator.kt:280-281`）。
    // 单位是**原始设置值**（默认 6），不是 `baseLineHeight * 值 / 10` 那个换算值——
    // 旧 `setTypeHtml` 的 `setLineSpacing(paragraphSpacing.toFloat(), ...)` 就是这么传的。
    htmlLineSpacingAddPx: number = 0,
    // 行距倍率（`lineSpacing / 10`）。本地 lineHeight 已乘过一次，HTML 块要再乘一次才对得上上游。
    lineSpacingMultiplier: number = 1,
    // 块级图片的水平对齐档（0 = 列左 / 1 = 列居中 / 2 = 列右）。
    // 对齐上游 `LegacyReaderChapterPaginator.kt:154-159` 的 imageAlignment：
    // 只在排版期影响 x，不影响行高与页数，所以三套实现都要传同一份。
    imageAlignment: number = 1,
    // HTML 段落 margin 的 px→vp 系数（调用方传 `context.px2vp(1)`）。
    // AOSP 的 `QuoteSpan`/`BulletSpan` 的 `getLeadingMargin` 单位是 px，本地分页器全链路是 vp，
    // 所以必须显式折算；不传即 1（当作已经是 vp，与老调用等价）。
    paragraphMarginPxToVp: number = 1
  ): LocalReaderPage[] {
    const columns = columnCount >= 2 ? 2 : 1;
    if (contentWidth <= 0 || contentHeight <= 0 || lineHeight <= 0) {
      return [{ lines: [], startPosition: 0, endPosition: document.content.length,
        titleOnly: false, lineColumns: [], chapterIndex: chapterIndex, pageIndex: 0 }];
    }
    // 断行交给系统引擎；没有字体样式时引擎退回逐 cluster 自量（老口径）。
    const engine = new ReaderTextLayoutEngine(contentWidth, textStyle, measureTextWidth);
    const pages: LocalReaderPage[] = [];
    let pageLines: LocalReaderLine[] = [];
    let pageColumns: number[] = [];
    // 本页已产出的直线元素（对齐上游 elements 里的 Rule 序列）。
    let pageRules: LocalReaderRule[] = [];
    let pageStart = 0;
    let pageEnd = 0;
    let pageUsedHeight = 0;
    // 当前正在填的列号；上游 ReaderPaginator 用 columnIndex。
    let columnIndex = 0;
    let lineItems: LocalReaderLineItem[] = [];
    let lineWidth = 0;
    let currentLineHeight = lineHeight;
    // 命中排版的字号偏移与行上下距：只有落在命中区里的字才抬高本行、加留白。
    let currentLinePadTop = 0;
    let currentLinePadBottom = 0;
    // 角色演出：只有 `enabled` 为真才走胶囊通道（对齐上游 `ReaderCastOptions.Disabled`
    // 让 `castTracker` 为 null、整条通道不启用）。测宽与字号由调用方注入。
    const castLayoutRef: LocalReaderCastLayout | undefined =
      castLayout !== undefined && castLayout.options.enabled ? castLayout : undefined;
    const castMeasureLabel = (value: string): number =>
      castLayoutRef !== undefined ? castLayoutRef.measureLabel(value) : 0;
    const castFontSizeVp: number = castLayoutRef !== undefined ? castLayoutRef.fontSizeVp : 0;
    /**
     * 把一个胶囊塞进当前行。
     *
     * 胶囊是原子项：不可断行、宽度固定、不参与两端对齐的 gap 拉伸
     * （对齐上游 `ReaderMeasuredInlineItem.RoleCast` / `BgmScene` 与
     * `ReaderPaginator.kt:1000-1010` 的 `gapStretches` 判据）；行高取「正文行高 / 胶囊高」较大者。
     */
    const pushCastPiece = (piece: CastLinePiece): void => {
      const capsuleHeight = CastLineLayout.capsuleHeight(castFontSizeVp);
      const height = Math.max(lineHeight, capsuleHeight);
      if (lineItems.length > 0 && lineWidth + piece.widthVp > contentWidth) {
        appendLine(undefined, true);
      }
      currentLineHeight = Math.max(currentLineHeight, height);
      lineItems.push({
        kind: piece.kind === 'bgmScene' ? 'bgmScene' : 'roleCast',
        value: piece.text, width: piece.widthVp, height: height,
        startPosition: piece.startOffset, endPosition: piece.endOffset, leadingIndent: false,
        voicePoolLabel: piece.voicePoolLabel, quoteOrdinal: piece.quoteOrdinal,
        voiceEffectMark: piece.voiceEffectMark, characterId: piece.characterId,
        avatarUri: piece.avatarUri, trackName: piece.trackName,
        paragraphOrdinal: piece.paragraphOrdinal
      });
      lineWidth += piece.widthVp;
    };

    const currentPageCapacity = (): number => Math.max(lineHeight,
      contentHeight - (pages.length === 0 ? Math.max(0, firstPageReservedLines) * lineHeight : 0));
    // 本页逐列的底部对齐位移（vp）。对齐上游 justifyColumnBottom()：
    // ① 整页只有一行、或某列只有一行时不摊分；② 该列最后一行独占图片时不摊分；
    // ③ 剩余高度还够一行（行高 + 乘过倍率的行距）时不摊分；④ 按「列内行数 - 1」等分剩余高度。
    // 上游把位移写进元素坐标，所以必须在成页时算完、跟着页走，不能留到绘制期按当前页现算。
    const computeBottomJustifyGaps = (capacity: number): number[] => {
      const zeros: number[] = [];
      for (let column = 0; column < columns; column++) { zeros.push(0); }
      if (!textBottomJustify || pageLines.length <= 1) { return zeros; }
      // 连续滚动没有「页底」：摊分会把下一章的行推到本页已有行上（画布按 extent 堆叠，靠位移区分页）。
      if (continuousScroll) { return zeros; }
      const result: number[] = [];
      for (let column = 0; column < columns; column++) {
        let columnLines = 0;
        let usedHeight = 0;
        let lastHeight = 0;
        let lastSpacingAfter = 0;
        let lastImageOnly = false;
        for (let index = 0; index < pageLines.length; index++) {
          const line = pageLines[index];
          if (line === undefined) { continue; }
          const lineColumn = pageColumns.length > index ? (pageColumns[index] ?? 0) : 0;
          if (lineColumn !== column) { continue; }
          columnLines++;
          usedHeight += line.verticalSpaceBefore + line.height + line.paragraphSpacingAfter;
          lastHeight = line.height;
          lastSpacingAfter = line.paragraphSpacingAfter;
          lastImageOnly = line.imageOnly;
        }
        if (columnLines <= 1 || lastImageOnly) { result.push(0); continue; }
        // 上游 surplus = contentBottomPx - last.bottom，而 last.bottom 不含末行的段后距。
        // 若不扣掉 lastSpacingAfter，surplus 会偏小、末行落不到页底，观感仍与上游不符。
        const surplus = capacity - (usedHeight - lastSpacingAfter);
        // 上游判据 contentBottomPx - (last.bottom + reservedLineSpacing) >= lastHeight 的等价式：
        // surplus >= lastHeight + lineHeight 就不摊分（lineHeight 已是乘过 lineSpacing 倍率的行高）。
        if (surplus <= 0 || surplus >= lastHeight + lineHeight) { result.push(0); continue; }
        result.push(surplus / (columnLines - 1));
      }
      return result;
    };
    const flushPage = (): void => {
      if (pageLines.length === 0) { return; }
      // 标题页判定：本页所有行都是标题行（titleLine===true）。
      // 与上游 ReaderPaginator 把标题当普通文本块排进同一 y 游标、靠 titleLine 标记区分一致；
      // 之前这里硬编码 false，导致下游 9 处 titleOnly 分支全成死代码（见 layer2-decision §2A）。
      const pageIsTitleOnly = pageLines.length > 0 &&
        pageLines.every((line: LocalReaderLine) => line.titleLine === true);
      pages.push({
        lines: pageLines, startPosition: pageStart, endPosition: pageEnd,
        titleOnly: pageIsTitleOnly, lineColumns: pageColumns,
        // 章内页号就是本批内的 0..n-1；页层批次 4 页表跨章后它不等于数组下标。
        chapterIndex: chapterIndex, pageIndex: pages.length,
        bottomJustifyGapByColumn: computeBottomJustifyGaps(currentPageCapacity()),
        rules: pageRules
      });
      pageLines = [];
      pageColumns = [];
      pageRules = [];
      pageUsedHeight = 0;
      columnIndex = 0;
    };
    /** 当前列已满：还有下一列就换列（清空已用高度），否则出页。对齐 advanceColumn()。 */
    const advanceColumn = (): void => {
      if (columnIndex + 1 < columns) {
        columnIndex++;
        pageUsedHeight = 0;
        return;
      }
      flushPage();
    };
    /**
     * 空行：对齐上游 `ReaderPaginator.addBlankLine`（`ReaderPaginator.kt:1091-1110`）——
     * 追加一个 `ReaderElement.Spacer`，占一行高、不画字，也**不落页下划线 Rule**
     * （上游 `addBlankLine` 不调 `addPageUnderline`）。
     * 只在 `<usehtml>` 富文本块里出现：普通正文的空行在 `ContentProcessor.kt:247-260` 就被 trim 掉了。
     */
    const appendBlankLine = (startPosition: number, endPosition: number,
      spacingAfter: number = 0): void => {
      if (pageLines.length > 0 && pageUsedHeight + lineHeight > currentPageCapacity()) {
        advanceColumn();
      }
      if (pageLines.length === 0) { pageStart = startPosition; }
      pageLines.push({
        items: [], height: lineHeight, paragraphSpacingAfter: spacingAfter,
        imageOnly: false, verticalSpaceBefore: 0,
        startPosition: startPosition, endPosition: endPosition,
        justifyGap: 0, contentWidth: 0, titleAlign: 0, titleLine: false, wordSpaceExtra: 0,
        firstLineMarginVp: 0, restLineMarginVp: 0, alignment: -1, markers: []
      });
      pageColumns.push(columnIndex);
      pageUsedHeight += lineHeight + spacingAfter;
      // 空段落的 endPosition 可能与 startPosition 相同（语义层空段不推进正文坐标），
      // 直接赋值会把 pageEnd 往回拉，取大值更安全。
      pageEnd = Math.max(pageEnd, endPosition);
    };

    // ---- 段落级富文本上下文（HTML 块级 margin / text-align / 引用块竖线 / 列表圆点）----
    // 上游 `ReaderPaginatedText` 逐段落持有 firstLineMarginPx / restLineMarginPx / alignment /
    // decorations（`ReaderChapterBlockMeasurer.kt:305-311`），落笔时逐行消费。本地分页器的
    // appendLine 是闭包、没有段落对象在手，所以用一组闭包变量承载「当前段落」的这四项，
    // 由 addParagraph 在开头设置、appendLine 在落地时读取。
    let paraFirstMarginVp = 0;
    let paraRestMarginVp = 0;
    let paraAlignment = -1;
    let paraDecorations: SemanticParagraphDecoration[] = [];
    let paraLineIndex = 0;
    /**
     * 下一个落地行应使用的左缩进（vp）；-1 表示按 `paraLineIndex` 常规判定。
     *
     * 存在的理由：断行期用的是 `runFirstIndent`（行内图片占位时为 0），画布必须用同一个值，
     * 否则「断行按 0 扣宽、画布按 margin 右移」会溢出。flushRun 设值、appendLine 取值后清回 -1。
     */
    let paraNextLineIndentVp = -1;
    /**
     * 把段落装饰物化成行上的标记。
     *
     * 逐条对齐上游 `ReaderPaginator.kt:877-905`：
     * - QUOTE：x = 列左 + leadingOffset + size/2，竖线从行顶到行底，线宽 = size；
     * - BULLET：只在段内第 0 行产出，x = 列左 + leadingOffset + size，圆心 y = 行顶 + 行高/2，
     *   线宽 = size*2（画圆时半径取一半，即 size）。
     * 颜色：装饰自带色优先（上游 `decoration.colorArgb ?: markerColor`），
     * 回落本行首个文本项的字色，再回落纯黑（`ReaderPaginator.kt:876`）。
     */
    const buildParagraphMarkers = (lineHeightVp: number,
      markerColorArgb: number): LocalReaderMarker[] => {
      const result: LocalReaderMarker[] = [];
      for (let index = 0; index < paraDecorations.length; index++) {
        const decoration = paraDecorations[index];
        if (decoration === undefined) { continue; }
        const sizeVp = decoration.sizePx * paragraphMarginPxToVp;
        const offsetVp = decoration.leadingOffsetPx * paragraphMarginPxToVp;
        // 两级回落：装饰自带色 → 本行首字的内联字色 → 0（「未指定」，由画布用正文色兜底）。
        // 上游 `:876` 的 `markerColorArgb ?: 0xff000000` 之所以等价于正文色，是因为它的
        // markerColorArgb 取自已合并样式（含正文色）；本地 inlineStyle 不含正文色，
        // 所以把「未指定」透到画布，由 `request.style.colorArgb` 兜底。
        const colorArgb = decoration.colorArgb !== 0
          ? decoration.colorArgb
          : markerColorArgb;
        if (decoration.kind === 'bullet') {
          // 上游 `if (lineIndex == 0)`：圆点只画在段首行。
          if (paraLineIndex !== 0) { continue; }
          result.push({
            xVp: offsetVp + sizeVp, yVp: lineHeightVp / 2, bottomVp: lineHeightVp / 2,
            sizeVp: sizeVp, colorArgb: colorArgb, circular: true
          });
        } else {
          result.push({
            xVp: offsetVp + sizeVp / 2, yVp: 0, bottomVp: lineHeightVp,
            sizeVp: sizeVp, colorArgb: colorArgb, circular: false
          });
        }
      }
      return result;
    };
    const appendLine = (
      endPosition?: number,
      justify: boolean = false,
      spacingAfter: number = 0,
      verticalSpaceBefore: number = 0,
      pageBreakBefore: boolean = false,
      pageBreakAfter: boolean = false,
      titleLine: boolean = false,
      titleAlign: number = 0,
      htmlBlock: boolean = false
    ): void => {
      if (lineItems.length === 0) { return; }
      const lineStart = lineItems[0]?.startPosition ?? 0;
      const lastItem = lineItems[lineItems.length - 1];
      const lineEnd = Math.max(endPosition ?? 0, lastItem?.endPosition ?? lineStart);
      let itemCount = 0;
      let leadingIndentCount = 0;
      let naturalWidth = 0;
      // 逐个 cluster 记「它是不是胶囊」，供两端对齐算可拉伸间隙用：
      // 上游 `gapStretches(itemIndex)` 要求间隙两侧都不是胶囊
      // （`ReaderPaginator.kt:1000-1010`），否则拉伸会把胶囊推开或压扁。
      const clusterCapsule: boolean[] = [];
      for (let itemIndex = 0; itemIndex < lineItems.length; itemIndex++) {
        const item = lineItems[itemIndex];
        if (item === undefined) { continue; }
        naturalWidth += item.width;
        if (item.kind === 'image' || item.kind === 'roleCast' || item.kind === 'bgmScene') {
          itemCount++;
          clusterCapsule.push(true);
        } else {
          let textCursor = 0;
          let clusterCount = 0;
          while (textCursor < item.value.length) {
            const codePoint = item.value.codePointAt(textCursor);
            textCursor += codePoint !== undefined && codePoint > 0xFFFF ? 2 : 1;
            clusterCount++;
            clusterCapsule.push(false);
          }
          itemCount += clusterCount;
          if (item.leadingIndent) { leadingIndentCount += clusterCount; }
        }
      }
      // 对齐 Android 正文两端对齐：首行缩进间距不拉伸，段末行不走这条分支。
      // 标题行同样不拉伸——上游标题块 `bodyAlignment` 只作用在正文，标题按自己的对齐排。
      // 间隙总数 = cluster 数 - 1，再扣掉落在缩进上、以及贴着胶囊的那些
      // （上游 `itemIndex >= indentItems && itemIndex < itemCount - 1` 且两侧都不是胶囊）。
      let stretchableGaps = 0;
      for (let gapIndex = Math.max(0, leadingIndentCount); gapIndex < clusterCapsule.length - 1; gapIndex++) {
        if (clusterCapsule[gapIndex] === true || clusterCapsule[gapIndex + 1] === true) { continue; }
        stretchableGaps++;
      }
      // HTML 富文本块按词边界拉伸（上游 `justifyAtWordBoundaries`，`ReaderPaginator.kt:864-867`）：
      // 剩余宽度均分给行内空格，而不是每个字间隙——中英混排时后者会把英文单词拆开。
      // 这是 addInlineParagraph 与 addParagraph 唯一影响行内几何的差异。
      let wordSpaceCount = 0;
      if (htmlBlock) {
        for (let wordIndex = 0; wordIndex < lineItems.length; wordIndex++) {
          const wordItem = lineItems[wordIndex];
          if (wordItem !== undefined && wordItem.kind === 'text' && wordItem.value === ' ') {
            wordSpaceCount++;
          }
        }
      }
      const wordResidual = justify && fullJustify && !titleLine
        ? Math.max(0, contentWidth - naturalWidth) : 0;
      const wordSpaceExtra = htmlBlock && wordSpaceCount > 1
        ? wordResidual / wordSpaceCount : 0;
      // 空格已经把剩余宽度吃干净时字间隙不再拉伸（上游 `if (wordSpaceExtra == 0f && ...)`）。
      const justifyGap = wordSpaceExtra === 0 && justify && fullJustify && !titleLine &&
        stretchableGaps > 0
        ? Math.max(0, (contentWidth - naturalWidth) / stretchableGaps) : 0;
      if (pageBreakBefore && pageLines.length > 0) { flushPage(); }
      if (pageLines.length > 0 &&
        pageUsedHeight + verticalSpaceBefore + currentLinePadTop + currentLineHeight +
          currentLinePadBottom > currentPageCapacity()) {
        advanceColumn();
      }
      if (pageLines.length === 0) { pageStart = lineStart; }
      // HTML 富文本块的额外行距：上游 `(actualLineHeight * m + add) * m`，纯文本 `actualLineHeight * m`。
      // 本地 currentLineHeight 已是 `actualLineHeight * m`，差额 = `(currentLineHeight + add) * m - currentLineHeight`。
      // 折进行后空白：上游同样把这段算在 linePadBottom 之后、段后距之前。
      const htmlExtraSpacing = htmlBlock && htmlLineSpacingAddPx > 0
        ? (currentLineHeight + htmlLineSpacingAddPx) * lineSpacingMultiplier - currentLineHeight : 0;
      // 本行左缩进：优先取 flushRun 记下的实际值，否则按段内行序判定（上游 `:841`）。
      const lineIndentVp = paraNextLineIndentVp >= 0
        ? paraNextLineIndentVp
        : (paraLineIndex === 0 ? paraFirstMarginVp : paraRestMarginVp);
      paraNextLineIndentVp = -1;
      // 段落装饰标记（引用块竖线 / 列表圆点）先物化：需要本行行高与首字色。
      const markerColorArgb = lineItems.length > 0
        ? (lineItems[0]?.inlineStyle?.colorArgb ?? 0) : 0;
      const markers = buildParagraphMarkers(currentLineHeight, markerColorArgb);
      const line: LocalReaderLine = {
        items: lineItems,
        height: currentLineHeight,
        paragraphSpacingAfter: spacingAfter + currentLinePadBottom + htmlExtraSpacing,
        imageOnly: lineItems.length === 1 && lineItems[0]?.kind === 'image',
        verticalSpaceBefore: verticalSpaceBefore + currentLinePadTop,
        startPosition: lineStart,
        endPosition: lineEnd,
        justifyGap: justifyGap,
        contentWidth: naturalWidth,
        titleAlign: titleAlign,
        titleLine: titleLine,
        wordSpaceExtra: wordSpaceExtra,
        // 段落级字段：上游逐段落持有、逐行消费（`ReaderChapterBlockMeasurer.kt:305-311`）。
        firstLineMarginVp: lineIndentVp,
        restLineMarginVp: paraRestMarginVp,
        alignment: paraAlignment,
        markers: markers
      };
      pageLines.push(line);
      pageColumns.push(columnIndex);
      // 段落内行序号（上游 `lineIndex`）：BULLET 只在第 0 行产出。
      paraLineIndex++;
      // 整页正文下划线：对齐上游 addPageUnderline（ReaderPaginator.kt:436-452）——
      // 在每行元素之后追加一个 Rule，bounds 是 (start, 行底+offset)-(end, 同 y)。
      // 上游 start/end 取该行元素的包围盒（extendToColumn 时取整列），
      // 且**不判标题**：标题段与正文段走同一个 addParagraph 分支，同样落这条线。
      // 图片行没有文字元素包围盒（上游走 addImage，不调 addPageUnderline），故跳过。
      if (pageUnderline !== undefined && !line.imageOnly) {
        const lineRight = naturalWidth + justifyGap * stretchableGaps +
          wordSpaceExtra * wordSpaceCount;
        pageRules.push({
          lineIndex: pageLines.length - 1,
          startVp: 0,
          endVp: pageUnderline.extendToColumn ? contentWidth : lineRight,
          offsetVp: pageUnderline.offsetVp,
          colorArgb: pageUnderline.colorArgb,
          widthVp: pageUnderline.widthVp,
          dashed: pageUnderline.dashed,
          dashOnVp: pageUnderline.dashOnVp,
          dashOffVp: pageUnderline.dashOffVp
        });
      }
      pageUsedHeight += verticalSpaceBefore + currentLinePadTop + currentLineHeight +
        currentLinePadBottom + spacingAfter;
      pageEnd = lineEnd;
      lineItems = [];
      lineWidth = 0;
      currentLineHeight = lineHeight;
      currentLinePadTop = 0;
      currentLinePadBottom = 0;
      if (pageBreakAfter) { flushPage(); }
    };
    /**
     * 把系统引擎给出的一行落进当前行缓冲。
     *
     * `keepOpen` 为真时不落地，只把片段推进 `lineItems`——行内图片要接着排在同一行，
     * 必须先留着这一行的空位（上游 `TEXT` 图片样式与文字同排）。
     */
    const applyTextLine = (layoutLine: ReaderTextLayoutLine, lineEndPosition: number,
      justify: boolean, spacingAfter: number, keepOpen: boolean,
      htmlBlock: boolean = false): void => {
      if (layoutLine.items.length === 0) { return; }
      const metrics = LocalReaderPaginator.metricsForRange(layoutLine.startPosition,
        layoutLine.endPosition, lineHeight, sizeOffsets);
      for (let itemIndex = 0; itemIndex < layoutLine.items.length; itemIndex++) {
        const layoutItem = layoutLine.items[itemIndex];
        if (layoutItem === undefined) { continue; }
        lineItems.push({
          kind: 'text', value: layoutItem.value, width: layoutItem.width, height: lineHeight,
          startPosition: layoutItem.startPosition, endPosition: layoutItem.endPosition,
          leadingIndent: layoutItem.leadingIndent, link: layoutItem.link,
          inlineStyle: layoutItem.inlineStyle
        });
      }
      lineWidth += layoutLine.width;
      currentLineHeight = Math.max(currentLineHeight, metrics.height);
      currentLinePadTop = Math.max(currentLinePadTop, metrics.padTop);
      currentLinePadBottom = Math.max(currentLinePadBottom, metrics.padBottom);
      if (keepOpen) { return; }
      appendLine(lineEndPosition, justify, spacingAfter, 0, false, false, false, 0, htmlBlock);
    };
    const addParagraph = (paragraph: LocalSemanticParagraph): void => {
      // `<usehtml>` 富文本块走按词边界对齐（上游 `justifyAtWordBoundaries = fromHtmlBlock`）。
      const htmlBlock: boolean = paragraph.richHtml === true;
      // 段落级富文本：上游逐段落持有 margin / alignment / decorations
      // （`ReaderChapterBlockMeasurer.kt:305-311`），落笔时逐行消费。
      // 这里在段落开头把它们装进闭包变量，appendLine 落地时读取。
      paraFirstMarginVp = (paragraph.firstLineMarginPx ?? 0) * paragraphMarginPxToVp;
      paraRestMarginVp = (paragraph.restLineMarginPx ?? 0) * paragraphMarginPxToVp;
      paraAlignment = paragraph.alignment ?? -1;
      paraDecorations = paragraph.decorations ?? [];
      paraLineIndex = 0;
      paraNextLineIndentVp = -1;
      // 上游 `needsIndent`（正文两字缩进）与 HTML 段落 margin 互斥（`:306-308`）：
      // 本段首个 part 带正文缩进时，margin 一律不叠加，避免双倍缩进。
      const paragraphIndented = paragraph.parts.length > 0 && paragraph.parts[0] !== undefined
        && paragraph.parts[0].leadingIndent === true;
      if (paragraphIndented) { paraFirstMarginVp = 0; paraRestMarginVp = 0; }
      // 上游 `htmlFirstLineMargin = if (emittedContent) restLineMarginPx else firstLineMarginPx`
      // （`:304`）：段内已经落过内容之后，后续 run 的首行改用续行 margin。
      let paragraphEmitted = false;
      // 连续文本 part 先攒成一段再交给系统引擎断行：断点要跨 part 连续，
      // 逐 part 单独断行会在 part 边界人为制造换行（行内图片、富文本块都会切 part）。
      let runParts: ReaderTextLayoutPart[] = [];
      const flushRun = (finalEndPosition: number, keepLastLine: boolean, lastJustify: boolean,
        lastSpacing: number): void => {
        if (runParts.length === 0) { return; }
        const pendingParts: ReaderTextLayoutPart[] = runParts;
        runParts = [];
        // 行内图片已经占满整行时先换行，否则这一段文字会挤在同一行里。
        if (lineItems.length > 0 && lineWidth >= contentWidth) { appendLine(undefined, true); }
        // 首行剩余宽度 = 内容宽 - 当前行已排掉的宽度（只有行内图片会是非零）。
        const firstLineWidth = lineItems.length > 0 ? lineWidth : 0;
        // 本 run 首行的左缩进：段内首 run 用 firstLineMargin，之后改用续行 margin
        // （上游 `htmlFirstLineMargin`，`ReaderChapterBlockMeasurer.kt:304`）；
        // 首行已有内容（行内图片占位）时不再叠加，否则会把图挤下去。
        const runFirstIndent = lineItems.length > 0 ? 0
          : (paragraphEmitted ? paraRestMarginVp : paraFirstMarginVp);
        // 续行可用宽度：上游 `ChineseLineBreaker(widthPx = contentWidthPx - restLineIndentWidthPx)`
        // （`ReaderPaginator.kt:722-745`），续行每行都要扣，不是只扣首行。
        const restWidthVp = Math.max(0, contentWidth - paraRestMarginVp);
        // 本 run 首行实际用的缩进要告诉 appendLine：画布必须与断行同源，否则文字会溢出。
        paraNextLineIndentVp = runFirstIndent;
        const layoutLines = engine.layout(pendingParts, firstLineWidth, restWidthVp, runFirstIndent);
        if (layoutLines.length > 0) { paragraphEmitted = true; }
        for (let index = 0; index < layoutLines.length; index++) {
          const layoutLine = layoutLines[index];
          if (layoutLine === undefined) { continue; }
          const isLastLine = index === layoutLines.length - 1;
          const lineEnd = isLastLine
            ? Math.max(finalEndPosition, layoutLine.endPosition) : layoutLine.endPosition;
          applyTextLine(layoutLine, lineEnd, isLastLine ? lastJustify : true,
            isLastLine ? lastSpacing : 0, isLastLine && keepLastLine, htmlBlock);
        }
      };
      for (let partIndex = 0; partIndex < paragraph.parts.length; partIndex++) {
        const part = paragraph.parts[partIndex];
        if (part === undefined) { continue; }
        if (part.kind === 'blank') {
          flushRun(part.startPosition, false, false, 0);
          appendBlankLine(part.startPosition, part.endPosition, paragraphSpacing);
          continue;
        }
        if (part.kind === 'bgm') {
          // 配乐胶囊自成一行（上游 BgmScene 单独成一个 Paragraph 块，见
          // `ReaderChapterSource.kt:203-217`）：先收掉前面文字，再落这一行。
          flushRun(part.startPosition, false, false, 0);
          pushCastPiece(CastLineLayout.buildBgmScene(part.value, part.bgmTrackName ?? '',
            part.bgmParagraphOrdinal ?? -1, castMeasureLabel, castFontSizeVp));
          appendLine(part.endPosition, false, paragraphSpacing);
          continue;
        }
        if (part.kind === 'text') {
          if (castLayoutRef === undefined) {
            runParts.push({
              value: part.value, startPosition: part.startPosition, leadingIndent: part.leadingIndent,
              link: part.link, inlineStyle: part.inlineStyle
            });
            continue;
          }
          // 角色演出：把片段按 `<<名字（池）>>` 标记切成文字与胶囊，胶囊与文字同行流动
          // （上游 `ReaderChapterBlockMeasurer.kt:400-433` 逐 cluster 展开、胶囊当原子项）。
          const pieces = CastLineLayout.splitText(part.value, castLayoutRef.tracker,
            castLayoutRef.options, castMeasureLabel, castFontSizeVp,
            castLayoutRef.roleStyle, castLayoutRef.placeholderStyle);
          for (let pieceIndex = 0; pieceIndex < pieces.length; pieceIndex++) {
            const piece = pieces[pieceIndex];
            if (piece === undefined) { continue; }
            if (piece.kind === 'text') {
              if (piece.text.length === 0) { continue; }
              runParts.push({
                value: piece.text,
                startPosition: part.startPosition + piece.startOffset,
                leadingIndent: part.leadingIndent && piece.startOffset === 0,
                link: part.link, inlineStyle: part.inlineStyle
              });
            } else {
              // 胶囊不可断：先把已有文字按行收掉（末行留着），再接在同行后面。
              flushRun(part.startPosition + piece.startOffset, true, false, 0);
              pushCastPiece(piece);
            }
          }
          continue;
        }
        const intrinsic = imageSizes.get(part.value);
        let sourceWidth = intrinsic?.width ?? 0;
        let sourceHeight = intrinsic?.height ?? 0;
        // 尺寸还没到：普通书当成不存在继续排；图片书（SINGLE）由下面分支给整页占位。
        if (sourceWidth <= 0 || sourceHeight <= 0) {
          // 图片书（SINGLE）缺尺寸时用整页占位，避免首屏空白或全书页数少算（批 8）；
          // 普通书维持「当成不存在」的旧口径，避免把带插图的 TXT 误判成图片书。
          if (imageStyle.toUpperCase() !== 'SINGLE') { continue; }
          sourceWidth = contentWidth;
          sourceHeight = contentHeight * 0.9;
        }
        // 逐图参数（批12）：`[[EPUB_IMAGE:uri;{json}]]` 的分号段决定这张图怎么排，
        // 缺失才回落书级 `imageStyle`（上游 `ReaderChapterBlockMeasurer.kt:449-472`）。
        const decision = resolveLocalReaderImageDecision(part, htmlBlock, imageStyle, imageAlignment,
          sourceWidth, sourceHeight, standaloneImageThreshold, contentWidth);
        sourceWidth = decision.sourceWidth;
        sourceHeight = decision.sourceHeight;
        if (!decision.standalone) {
          // 行内图片与文字同排：把文字流的末行留着不落地，图片接在同一行后面。
          flushRun(part.startPosition, true, false, 0);
          const width = Math.max(1, inlineImageWidth);
          const height = width * sourceHeight / sourceWidth;
          if (lineItems.length > 0 && lineWidth + width > contentWidth) { appendLine(undefined, true); }
          currentLineHeight = Math.max(currentLineHeight, height);
          lineItems.push({
            kind: 'image', value: part.value, width: width, height: height,
            startPosition: part.startPosition, endPosition: part.endPosition,
            leadingIndent: false, inlineImage: true
          });
          lineWidth += width;
          continue;
        }

        const singlePage = decision.mode === ReaderImageLayoutMode.SINGLE_PAGE;
        const fullWidth = decision.mode === ReaderImageLayoutMode.FULL_WIDTH;
        // 块级图片独占整行：先把前面的文字收掉，末行按上游口径继续参与拉伸。
        flushRun(part.startPosition, false, true, paragraphSpacing);
        if (singlePage && pageLines.length > 0) { flushPage(); }
        let availablePageHeight = currentPageCapacity();
        let scale = singlePage || fullWidth
          ? Math.min(contentWidth / sourceWidth, availablePageHeight / sourceHeight)
          : Math.min(1, contentWidth / sourceWidth, availablePageHeight / sourceHeight);
        let width = sourceWidth * scale;
        let height = sourceHeight * scale;
        if (pageLines.length > 0 && pageUsedHeight + height > currentPageCapacity()) {
          flushPage();
          availablePageHeight = currentPageCapacity();
          scale = singlePage || fullWidth
            ? Math.min(contentWidth / sourceWidth, availablePageHeight / sourceHeight)
            : Math.min(1, contentWidth / sourceWidth, availablePageHeight / sourceHeight);
          width = sourceWidth * scale;
          height = sourceHeight * scale;
        }
        const verticalSpaceBefore = singlePage ? Math.max(0, (availablePageHeight - height) / 2) : 0;
        currentLineHeight = height;
        lineItems.push({
          kind: 'image', value: part.value, width: width, height: height,
          startPosition: part.startPosition, endPosition: part.endPosition,
          leadingIndent: false, inlineImage: false,
            imageAlignment: decision.alignment
        });
        lineWidth = width;
        appendLine(part.endPosition, false, paragraphSpacing, verticalSpaceBefore, singlePage, singlePage);
      }
      flushRun(paragraph.endPosition, false, false, paragraphSpacing);
    };

    /**
     * 章标题块：按段排成标题行，走与正文完全相同的 `appendLine` / `advanceColumn` 通道，
     * 因此标题会跟着正文一起翻页、一起滚动，不会被挤到画布外面去。
     *
     * 间距口径对齐上游 `ReaderPaginator.processBlock`（`:411`、`:425-430`）：
     * 首段之前加 `titleTopSpacingPx`，每段之后加「下一段还是标题 → 分段间距，否则 → 章标题下间距」。
     *
     * 断行改走与正文同一个 `ReaderTextLayoutEngine`（#1016）：上游 `ReaderPaginator.kt:1112-1113`
     * 标题与正文共用一套排版流程，`isTitle` 只影响间距与 bounds。早前标题逐 cluster 累宽硬切，
     * 中文标题末尾的句号会被顶到下一行行首、「」会被切到行尾、英文单词会被拆开，与正文的
     * 禁则表现不一致。这里给标题单独构造一个引擎实例（字体族/字号/字重/字间距按段带），
     * 用它算出的行替代逐字累宽循环。
     */
    const addTitleBlock = (block: LocalReaderTitleBlock): void => {
      for (let segmentIndex = 0; segmentIndex < block.segments.length; segmentIndex++) {
        const segment = block.segments[segmentIndex];
        if (segment === undefined || segment.text.length === 0) { continue; }
        const isLastSegment = segmentIndex === block.segments.length - 1;
        const segmentLineHeight = Math.max(1, segment.lineHeightVp);
        const spacingAfter = isLastSegment
          ? Math.max(0, block.bottomSpacing)
          : Math.max(0, segment.spacingAfter);
        const titleStyle: ReaderTextLayoutStyle = {
          fontFamilies: segment.fontFamilies,
          fontSizeFp: segment.fontSizeFp,
          letterSpacingVp: segment.letterSpacingVp,
          fontWeight: segment.fontWeight,
          vpScalePx: block.vpScalePx,
          fpScalePx: block.fpScalePx
        };
        const titleEngine = new ReaderTextLayoutEngine(contentWidth, titleStyle,
          (value: string): number => block.measureWidth(value, segment.fontSizeScale));
        // ReaderTextLayoutPart 只有 value / startPosition / leadingIndent，标题没有段首缩进。
        const titleLines = titleEngine.layout([
          { value: segment.text, startPosition: 0, leadingIndent: false }
        ]);
        for (let lineIndex = 0; lineIndex < titleLines.length; lineIndex++) {
          const titleLine = titleLines[lineIndex];
          if (titleLine === undefined) { continue; }
          // ReaderTextLayoutLine 没有 text 字段，行文本要自己从 items 拼。
          const titleText = titleLine.items.map((item: ReaderTextLayoutItem): string => item.value).join('');
          lineItems = [{
            kind: 'text', value: titleText,
            width: titleLine.width, height: segmentLineHeight,
            startPosition: 0, endPosition: 0, leadingIndent: false,
            titleFontScale: segment.fontSizeScale
          }];
          currentLineHeight = segmentLineHeight;
          // 标题上间距只加在整个标题块的第一行上（上游 `if (isTitle && index == 0) y += titleTopSpacingPx`）。
          const verticalSpaceBefore = lineIndex === 0 ? Math.max(0, block.topSpacing) : 0;
          const spacing = lineIndex === titleLines.length - 1 ? spacingAfter : 0;
          appendLine(undefined, false, spacing, verticalSpaceBefore, false, false, true,
            block.centered ? 1 : 0);
        }
      }
      // 上游 titlePageBreakAfter：标题段排版结束后立即断页，让章标题独占一页。
      if (block.pageBreakAfter && pageLines.length > 0) { flushPage(); }
    };

    // 标题块恒在块流最前（上游 `ReaderChapterSource.kt:109-111`：titles + body）。
    if (titleBlock !== undefined && titleBlock.segments.length > 0) {
      addTitleBlock(titleBlock);
    }

    for (let index = 0; index < document.paragraphs.length; index++) {
      const paragraph = document.paragraphs[index];
      if (paragraph === undefined) { continue; }
      if (paragraph.pageBreak) {
        // `[newpage]`：本段之后强制换页（上游 ReaderChapterSourceBlock.PageBreak）。
        if (pageLines.length > 0) { flushPage(); }
        continue;
      }
      addParagraph(paragraph);
    }
    flushPage();
    if (pages.length === 0) {
      return [{ lines: [], startPosition: 0, endPosition: document.content.length, titleOnly: false, lineColumns: [] }];
    }
    // 上游 titlePageCenterVertical：第一页只有标题时整页垂直居中
    // （`ReaderPaginator.kt:369-389` 按「页内全是 emphasized 的 Text」判定）。
    if (titleBlock !== undefined && titleBlock.centerVertical) {
      const first = pages[0];
      if (first !== undefined && first.lines.length > 0 &&
        first.lines.every((line: LocalReaderLine) => line.titleLine === true)) {
        first.centerVertical = true;
      }
    }
    return pages;
  }

  /**
   * 流式分页（#1013）：与 `paginate` 逐字同一套排版规则，区别只在「排出页就立刻交出去」。
   *
   * 上游 `ReaderPaginator.kt:1119 emitPage` 每成型一页就 `onPage?.invoke(page)`，大章不必等
   * 整章排完才看见第一屏。本地 `paginate` 是同步返回整章，被 `rebuildReaderPages` 直接 await
   * 会破三处不变量（两处调用点当场用返回值算位置、`countPagesIncrementally` 的页数必须逐页
   * 相等、`ReaderChapterPageCache` 的写入时机），所以流式只能另起一个方法、由调用方决定走哪条。
   *
   * 三个差异（其余与 `paginate` 一字不差，改这里必须同步改那边）：
   * ① `flushPage` 推出页后立刻 `onPage(page, pages.length - 1)`；
   * ② 每排 8 行 `await` 一次让出 UI 线程（同 `countPagesIncrementally`，不是每页一次）；
   * ③ 每次让出前判 `shouldAbort`，为真就停下并返回已排出的页——**不用异常中止**，
   *    异常会走到调用方的 catch 被当成排版失败、退回同步重排一遍。
   */
  static async paginateStreaming(
    document: LocalSemanticDocument,
    contentWidth: number,
    contentHeight: number,
    lineHeight: number,
    paragraphSpacing: number,
    measureTextWidth: (text: string) => number,
    imageSizes: Map<string, LocalReaderImageSize>,
    imageStyle: string,
    standaloneImageThreshold: number,
    inlineImageWidth: number,
    firstPageReservedLines: number,
    onPage: (page: LocalReaderPage, pageIndex: number) => void,
    shouldAbort: () => boolean = (): boolean => false,
    fullJustify: boolean = true,
    columnCount: number = 1,
    sizeOffsets: LocalReaderSizeOffset[] = [],
    titleBlock: LocalReaderTitleBlock | undefined = undefined,
    textStyle: ReaderTextLayoutStyle | undefined = undefined,
    chapterIndex: number = 0,
    textBottomJustify: boolean = false,
    continuousScroll: boolean = false,
    // 与 paginate 同一份分页期下划线配置（见 LocalReaderPageUnderline 注释）。
    pageUnderline: LocalReaderPageUnderline | undefined = undefined,
    // 与 paginate 同一份角色演出配置（见 LocalReaderCastLayout 注释）。
    castLayout: LocalReaderCastLayout | undefined = undefined,
    // 与 paginate 同一份 HTML 行距配置：会改变行推进量，不传会与 paginate 页数不等。
    htmlLineSpacingAddPx: number = 0,
    lineSpacingMultiplier: number = 1,
    // 块级图片的水平对齐档（0 = 列左 / 1 = 列居中 / 2 = 列右）。
    // 对齐上游 `LegacyReaderChapterPaginator.kt:154-159` 的 imageAlignment：
    // 只在排版期影响 x，不影响行高与页数，所以三套实现都要传同一份。
    imageAlignment: number = 1,
    // 与 paginate 同一份 margin 折算系数：margin 改变断行宽度、进而改页数，两路必须一致。
    paragraphMarginPxToVp: number = 1
  ): Promise<LocalReaderPage[]> {
    const columns = columnCount >= 2 ? 2 : 1;
    if (contentWidth <= 0 || contentHeight <= 0 || lineHeight <= 0) {
      const empty: LocalReaderPage = {
        lines: [], startPosition: 0, endPosition: document.content.length,
        titleOnly: false, lineColumns: [], chapterIndex: chapterIndex, pageIndex: 0
      };
      onPage(empty, 0);
      return [empty];
    }
    const engine = new ReaderTextLayoutEngine(contentWidth, textStyle, measureTextWidth);
    const pages: LocalReaderPage[] = [];
    let pageLines: LocalReaderLine[] = [];
    let pageColumns: number[] = [];
    // 本页已产出的直线元素（与 paginate 同口径）。
    let pageRules: LocalReaderRule[] = [];
    let pageStart = 0;
    let pageEnd = 0;
    let pageUsedHeight = 0;
    let columnIndex = 0;
    let lineItems: LocalReaderLineItem[] = [];
    let lineWidth = 0;
    let currentLineHeight = lineHeight;
    let currentLinePadTop = 0;
    let currentLinePadBottom = 0;
    // 每排 8 行让一次 UI 线程（与 countPagesIncrementally 同口径）。
    let emittedLineCount = 0;
    // 角色演出（与 paginate 同口径）。
    const castLayoutRef: LocalReaderCastLayout | undefined =
      castLayout !== undefined && castLayout.options.enabled ? castLayout : undefined;
    const castMeasureLabel = (value: string): number =>
      castLayoutRef !== undefined ? castLayoutRef.measureLabel(value) : 0;
    const castFontSizeVp: number = castLayoutRef !== undefined ? castLayoutRef.fontSizeVp : 0;
    const pushCastPiece = (piece: CastLinePiece): void => {
      const capsuleHeight = CastLineLayout.capsuleHeight(castFontSizeVp);
      const height = Math.max(lineHeight, capsuleHeight);
      if (lineItems.length > 0 && lineWidth + piece.widthVp > contentWidth) {
        appendLine(undefined, true);
      }
      currentLineHeight = Math.max(currentLineHeight, height);
      lineItems.push({
        kind: piece.kind === 'bgmScene' ? 'bgmScene' : 'roleCast',
        value: piece.text, width: piece.widthVp, height: height,
        startPosition: piece.startOffset, endPosition: piece.endOffset, leadingIndent: false,
        voicePoolLabel: piece.voicePoolLabel, quoteOrdinal: piece.quoteOrdinal,
        voiceEffectMark: piece.voiceEffectMark, characterId: piece.characterId,
        avatarUri: piece.avatarUri, trackName: piece.trackName,
        paragraphOrdinal: piece.paragraphOrdinal
      });
      lineWidth += piece.widthVp;
    };
    // shouldAbort 为真时置起，各层循环看到就收手。
    let stopRequested = false;

    const currentPageCapacity = (): number => Math.max(lineHeight,
      contentHeight - (pages.length === 0 ? Math.max(0, firstPageReservedLines) * lineHeight : 0));
    const computeBottomJustifyGaps = (capacity: number): number[] => {
      const zeros: number[] = [];
      for (let column = 0; column < columns; column++) { zeros.push(0); }
      if (!textBottomJustify || pageLines.length <= 1) { return zeros; }
      if (continuousScroll) { return zeros; }
      const result: number[] = [];
      for (let column = 0; column < columns; column++) {
        let columnLines = 0;
        let usedHeight = 0;
        let lastHeight = 0;
        let lastSpacingAfter = 0;
        let lastImageOnly = false;
        for (let index = 0; index < pageLines.length; index++) {
          const line = pageLines[index];
          if (line === undefined) { continue; }
          const lineColumn = pageColumns.length > index ? (pageColumns[index] ?? 0) : 0;
          if (lineColumn !== column) { continue; }
          columnLines++;
          usedHeight += line.verticalSpaceBefore + line.height + line.paragraphSpacingAfter;
          lastHeight = line.height;
          lastSpacingAfter = line.paragraphSpacingAfter;
          lastImageOnly = line.imageOnly;
        }
        if (columnLines <= 1 || lastImageOnly) { result.push(0); continue; }
        const surplus = capacity - (usedHeight - lastSpacingAfter);
        if (surplus <= 0 || surplus >= lastHeight + lineHeight) { result.push(0); continue; }
        result.push(surplus / (columnLines - 1));
      }
      return result;
    };
    const flushPage = (): void => {
      if (pageLines.length === 0) { return; }
      const pageIsTitleOnly = pageLines.length > 0 &&
        pageLines.every((line: LocalReaderLine) => line.titleLine === true);
      const page: LocalReaderPage = {
        lines: pageLines, startPosition: pageStart, endPosition: pageEnd,
        titleOnly: pageIsTitleOnly, lineColumns: pageColumns,
        chapterIndex: chapterIndex, pageIndex: pages.length,
        bottomJustifyGapByColumn: computeBottomJustifyGaps(currentPageCapacity()),
        rules: pageRules
      };
      pages.push(page);
      // 与 paginate 的唯一行为差异：推出即交出（#1013）。
      onPage(page, pages.length - 1);
      pageLines = [];
      pageColumns = [];
      pageRules = [];
      pageUsedHeight = 0;
      columnIndex = 0;
    };
    const advanceColumn = (): void => {
      if (columnIndex + 1 < columns) {
        columnIndex++;
        pageUsedHeight = 0;
        return;
      }
      flushPage();
    };
    /**
     * 空行：对齐上游 `ReaderPaginator.addBlankLine`（`ReaderPaginator.kt:1091-1110`）——
     * 追加一个 `ReaderElement.Spacer`，占一行高、不画字，也**不落页下划线 Rule**
     * （上游 `addBlankLine` 不调 `addPageUnderline`）。
     * 只在 `<usehtml>` 富文本块里出现：普通正文的空行在 `ContentProcessor.kt:247-260` 就被 trim 掉了。
     */
    const appendBlankLine = (startPosition: number, endPosition: number,
      spacingAfter: number = 0): void => {
      if (pageLines.length > 0 && pageUsedHeight + lineHeight > currentPageCapacity()) {
        advanceColumn();
      }
      if (pageLines.length === 0) { pageStart = startPosition; }
      pageLines.push({
        items: [], height: lineHeight, paragraphSpacingAfter: spacingAfter,
        imageOnly: false, verticalSpaceBefore: 0,
        startPosition: startPosition, endPosition: endPosition,
        justifyGap: 0, contentWidth: 0, titleAlign: 0, titleLine: false, wordSpaceExtra: 0,
        firstLineMarginVp: 0, restLineMarginVp: 0, alignment: -1, markers: []
      });
      pageColumns.push(columnIndex);
      pageUsedHeight += lineHeight + spacingAfter;
      // 空段落的 endPosition 可能与 startPosition 相同（语义层空段不推进正文坐标），
      // 直接赋值会把 pageEnd 往回拉，取大值更安全。
      pageEnd = Math.max(pageEnd, endPosition);
    };

    // ---- 段落级富文本上下文（HTML 块级 margin / text-align / 引用块竖线 / 列表圆点）----
    // 上游 `ReaderPaginatedText` 逐段落持有 firstLineMarginPx / restLineMarginPx / alignment /
    // decorations（`ReaderChapterBlockMeasurer.kt:305-311`），落笔时逐行消费。本地分页器的
    // appendLine 是闭包、没有段落对象在手，所以用一组闭包变量承载「当前段落」的这四项，
    // 由 addParagraph 在开头设置、appendLine 在落地时读取。
    let paraFirstMarginVp = 0;
    let paraRestMarginVp = 0;
    let paraAlignment = -1;
    let paraDecorations: SemanticParagraphDecoration[] = [];
    let paraLineIndex = 0;
    /**
     * 下一个落地行应使用的左缩进（vp）；-1 表示按 `paraLineIndex` 常规判定。
     *
     * 存在的理由：断行期用的是 `runFirstIndent`（行内图片占位时为 0），画布必须用同一个值，
     * 否则「断行按 0 扣宽、画布按 margin 右移」会溢出。flushRun 设值、appendLine 取值后清回 -1。
     */
    let paraNextLineIndentVp = -1;
    /**
     * 把段落装饰物化成行上的标记。
     *
     * 逐条对齐上游 `ReaderPaginator.kt:877-905`：
     * - QUOTE：x = 列左 + leadingOffset + size/2，竖线从行顶到行底，线宽 = size；
     * - BULLET：只在段内第 0 行产出，x = 列左 + leadingOffset + size，圆心 y = 行顶 + 行高/2，
     *   线宽 = size*2（画圆时半径取一半，即 size）。
     * 颜色：装饰自带色优先（上游 `decoration.colorArgb ?: markerColor`），
     * 回落本行首个文本项的字色，再回落纯黑（`ReaderPaginator.kt:876`）。
     */
    const buildParagraphMarkers = (lineHeightVp: number,
      markerColorArgb: number): LocalReaderMarker[] => {
      const result: LocalReaderMarker[] = [];
      for (let index = 0; index < paraDecorations.length; index++) {
        const decoration = paraDecorations[index];
        if (decoration === undefined) { continue; }
        const sizeVp = decoration.sizePx * paragraphMarginPxToVp;
        const offsetVp = decoration.leadingOffsetPx * paragraphMarginPxToVp;
        // 两级回落：装饰自带色 → 本行首字的内联字色 → 0（「未指定」，由画布用正文色兜底）。
        // 上游 `:876` 的 `markerColorArgb ?: 0xff000000` 之所以等价于正文色，是因为它的
        // markerColorArgb 取自已合并样式（含正文色）；本地 inlineStyle 不含正文色，
        // 所以把「未指定」透到画布，由 `request.style.colorArgb` 兜底。
        const colorArgb = decoration.colorArgb !== 0
          ? decoration.colorArgb
          : markerColorArgb;
        if (decoration.kind === 'bullet') {
          // 上游 `if (lineIndex == 0)`：圆点只画在段首行。
          if (paraLineIndex !== 0) { continue; }
          result.push({
            xVp: offsetVp + sizeVp, yVp: lineHeightVp / 2, bottomVp: lineHeightVp / 2,
            sizeVp: sizeVp, colorArgb: colorArgb, circular: true
          });
        } else {
          result.push({
            xVp: offsetVp + sizeVp / 2, yVp: 0, bottomVp: lineHeightVp,
            sizeVp: sizeVp, colorArgb: colorArgb, circular: false
          });
        }
      }
      return result;
    };
    const appendLine = (
      endPosition?: number,
      justify: boolean = false,
      spacingAfter: number = 0,
      verticalSpaceBefore: number = 0,
      pageBreakBefore: boolean = false,
      pageBreakAfter: boolean = false,
      titleLine: boolean = false,
      titleAlign: number = 0,
      htmlBlock: boolean = false
    ): void => {
      if (lineItems.length === 0) { return; }
      const lineStart = lineItems[0]?.startPosition ?? 0;
      const lastItem = lineItems[lineItems.length - 1];
      const lineEnd = Math.max(endPosition ?? 0, lastItem?.endPosition ?? lineStart);
      let itemCount = 0;
      let leadingIndentCount = 0;
      let naturalWidth = 0;
      for (let itemIndex = 0; itemIndex < lineItems.length; itemIndex++) {
        const item = lineItems[itemIndex];
        if (item === undefined) { continue; }
        naturalWidth += item.width;
        if (item.kind === 'image') {
          itemCount++;
        } else {
          let textCursor = 0;
          let clusterCount = 0;
          while (textCursor < item.value.length) {
            const codePoint = item.value.codePointAt(textCursor);
            textCursor += codePoint !== undefined && codePoint > 0xFFFF ? 2 : 1;
            clusterCount++;
          }
          itemCount += clusterCount;
          if (item.leadingIndent) { leadingIndentCount += clusterCount; }
        }
      }
      const stretchableGaps = Math.max(0, itemCount - 1 - Math.max(0, leadingIndentCount));
      // HTML 富文本块按词边界拉伸（上游 `justifyAtWordBoundaries`，`ReaderPaginator.kt:864-867`）：
      // 剩余宽度均分给行内空格，而不是每个字间隙——中英混排时后者会把英文单词拆开。
      // 这是 addInlineParagraph 与 addParagraph 唯一影响行内几何的差异。
      let wordSpaceCount = 0;
      if (htmlBlock) {
        for (let wordIndex = 0; wordIndex < lineItems.length; wordIndex++) {
          const wordItem = lineItems[wordIndex];
          if (wordItem !== undefined && wordItem.kind === 'text' && wordItem.value === ' ') {
            wordSpaceCount++;
          }
        }
      }
      const wordResidual = justify && fullJustify && !titleLine
        ? Math.max(0, contentWidth - naturalWidth) : 0;
      const wordSpaceExtra = htmlBlock && wordSpaceCount > 1
        ? wordResidual / wordSpaceCount : 0;
      // 空格已经把剩余宽度吃干净时字间隙不再拉伸（上游 `if (wordSpaceExtra == 0f && ...)`）。
      const justifyGap = wordSpaceExtra === 0 && justify && fullJustify && !titleLine &&
        stretchableGaps > 0
        ? Math.max(0, (contentWidth - naturalWidth) / stretchableGaps) : 0;
      if (pageBreakBefore && pageLines.length > 0) { flushPage(); }
      if (pageLines.length > 0 &&
        pageUsedHeight + verticalSpaceBefore + currentLinePadTop + currentLineHeight +
          currentLinePadBottom > currentPageCapacity()) {
        advanceColumn();
      }
      if (pageLines.length === 0) { pageStart = lineStart; }
      // HTML 富文本块的额外行距：上游 `(actualLineHeight * m + add) * m`，纯文本 `actualLineHeight * m`。
      // 本地 currentLineHeight 已是 `actualLineHeight * m`，差额 = `(currentLineHeight + add) * m - currentLineHeight`。
      // 折进行后空白：上游同样把这段算在 linePadBottom 之后、段后距之前。
      const htmlExtraSpacing = htmlBlock && htmlLineSpacingAddPx > 0
        ? (currentLineHeight + htmlLineSpacingAddPx) * lineSpacingMultiplier - currentLineHeight : 0;
      // 本行左缩进：优先取 flushRun 记下的实际值，否则按段内行序判定（上游 `:841`）。
      const lineIndentVp = paraNextLineIndentVp >= 0
        ? paraNextLineIndentVp
        : (paraLineIndex === 0 ? paraFirstMarginVp : paraRestMarginVp);
      paraNextLineIndentVp = -1;
      // 段落装饰标记（引用块竖线 / 列表圆点）先物化：需要本行行高与首字色。
      const markerColorArgb = lineItems.length > 0
        ? (lineItems[0]?.inlineStyle?.colorArgb ?? 0) : 0;
      const markers = buildParagraphMarkers(currentLineHeight, markerColorArgb);
      const line: LocalReaderLine = {
        items: lineItems,
        height: currentLineHeight,
        paragraphSpacingAfter: spacingAfter + currentLinePadBottom + htmlExtraSpacing,
        imageOnly: lineItems.length === 1 && lineItems[0]?.kind === 'image',
        verticalSpaceBefore: verticalSpaceBefore + currentLinePadTop,
        startPosition: lineStart,
        endPosition: lineEnd,
        justifyGap: justifyGap,
        contentWidth: naturalWidth,
        titleAlign: titleAlign,
        titleLine: titleLine,
        wordSpaceExtra: wordSpaceExtra,
        // 段落级字段：上游逐段落持有、逐行消费（`ReaderChapterBlockMeasurer.kt:305-311`）。
        firstLineMarginVp: lineIndentVp,
        restLineMarginVp: paraRestMarginVp,
        alignment: paraAlignment,
        markers: markers
      };
      pageLines.push(line);
      pageColumns.push(columnIndex);
      // 段落内行序号（上游 `lineIndex`）：BULLET 只在第 0 行产出。
      paraLineIndex++;
      // 与 paginate 的 appendLine 同一段逻辑：整页下划线随行定型（上游 addPageUnderline）。
      if (pageUnderline !== undefined && !line.imageOnly) {
        const lineRight = naturalWidth + justifyGap * stretchableGaps +
          wordSpaceExtra * wordSpaceCount;
        pageRules.push({
          lineIndex: pageLines.length - 1,
          startVp: 0,
          endVp: pageUnderline.extendToColumn ? contentWidth : lineRight,
          offsetVp: pageUnderline.offsetVp,
          colorArgb: pageUnderline.colorArgb,
          widthVp: pageUnderline.widthVp,
          dashed: pageUnderline.dashed,
          dashOnVp: pageUnderline.dashOnVp,
          dashOffVp: pageUnderline.dashOffVp
        });
      }
      pageUsedHeight += verticalSpaceBefore + currentLinePadTop + currentLineHeight +
        currentLinePadBottom + spacingAfter;
      pageEnd = lineEnd;
      lineItems = [];
      lineWidth = 0;
      currentLineHeight = lineHeight;
      currentLinePadTop = 0;
      currentLinePadBottom = 0;
      emittedLineCount++;
      if (pageBreakAfter) { flushPage(); }
    };
    const yieldToUi = async (): Promise<void> => {
      if (shouldAbort()) { stopRequested = true; return; }
      await new Promise<void>((resolve: () => void) => setTimeout(resolve, 0));
      if (shouldAbort()) { stopRequested = true; }
    };
    const applyTextLine = (layoutLine: ReaderTextLayoutLine, lineEndPosition: number,
      justify: boolean, spacingAfter: number, keepOpen: boolean,
      htmlBlock: boolean = false): void => {
      if (layoutLine.items.length === 0) { return; }
      const metrics = LocalReaderPaginator.metricsForRange(layoutLine.startPosition,
        layoutLine.endPosition, lineHeight, sizeOffsets);
      for (let itemIndex = 0; itemIndex < layoutLine.items.length; itemIndex++) {
        const layoutItem = layoutLine.items[itemIndex];
        if (layoutItem === undefined) { continue; }
        lineItems.push({
          kind: 'text', value: layoutItem.value, width: layoutItem.width, height: lineHeight,
          startPosition: layoutItem.startPosition, endPosition: layoutItem.endPosition,
          leadingIndent: layoutItem.leadingIndent, link: layoutItem.link,
          inlineStyle: layoutItem.inlineStyle
        });
      }
      lineWidth += layoutLine.width;
      currentLineHeight = Math.max(currentLineHeight, metrics.height);
      currentLinePadTop = Math.max(currentLinePadTop, metrics.padTop);
      currentLinePadBottom = Math.max(currentLinePadBottom, metrics.padBottom);
      if (keepOpen) { return; }
      appendLine(lineEndPosition, justify, spacingAfter, 0, false, false, false, 0, htmlBlock);
    };
    const addParagraph = async (paragraph: LocalSemanticParagraph): Promise<void> => {
      // `<usehtml>` 富文本块走按词边界对齐（上游 `justifyAtWordBoundaries = fromHtmlBlock`）。
      const htmlBlock: boolean = paragraph.richHtml === true;
      // 段落级富文本：上游逐段落持有 margin / alignment / decorations
      // （`ReaderChapterBlockMeasurer.kt:305-311`），落笔时逐行消费。
      // 这里在段落开头把它们装进闭包变量，appendLine 落地时读取。
      paraFirstMarginVp = (paragraph.firstLineMarginPx ?? 0) * paragraphMarginPxToVp;
      paraRestMarginVp = (paragraph.restLineMarginPx ?? 0) * paragraphMarginPxToVp;
      paraAlignment = paragraph.alignment ?? -1;
      paraDecorations = paragraph.decorations ?? [];
      paraLineIndex = 0;
      paraNextLineIndentVp = -1;
      // 上游 `needsIndent`（正文两字缩进）与 HTML 段落 margin 互斥（`:306-308`）：
      // 本段首个 part 带正文缩进时，margin 一律不叠加，避免双倍缩进。
      const paragraphIndented = paragraph.parts.length > 0 && paragraph.parts[0] !== undefined
        && paragraph.parts[0].leadingIndent === true;
      if (paragraphIndented) { paraFirstMarginVp = 0; paraRestMarginVp = 0; }
      // 上游 `htmlFirstLineMargin = if (emittedContent) restLineMarginPx else firstLineMarginPx`
      // （`:304`）：段内已经落过内容之后，后续 run 的首行改用续行 margin。
      let paragraphEmitted = false;
      let runParts: ReaderTextLayoutPart[] = [];
      const flushRun = async (finalEndPosition: number, keepLastLine: boolean,
        lastJustify: boolean, lastSpacing: number): Promise<void> => {
        if (runParts.length === 0) { return; }
        const pendingParts: ReaderTextLayoutPart[] = runParts;
        runParts = [];
        if (lineItems.length > 0 && lineWidth >= contentWidth) { appendLine(undefined, true); }
        const firstLineWidth = lineItems.length > 0 ? lineWidth : 0;
        // 本 run 首行的左缩进：段内首 run 用 firstLineMargin，之后改用续行 margin
        // （上游 `htmlFirstLineMargin`，`ReaderChapterBlockMeasurer.kt:304`）；
        // 首行已有内容（行内图片占位）时不再叠加，否则会把图挤下去。
        const runFirstIndent = lineItems.length > 0 ? 0
          : (paragraphEmitted ? paraRestMarginVp : paraFirstMarginVp);
        // 续行可用宽度：上游 `ChineseLineBreaker(widthPx = contentWidthPx - restLineIndentWidthPx)`
        // （`ReaderPaginator.kt:722-745`），续行每行都要扣，不是只扣首行。
        const restWidthVp = Math.max(0, contentWidth - paraRestMarginVp);
        // 本 run 首行实际用的缩进要告诉 appendLine：画布必须与断行同源，否则文字会溢出。
        paraNextLineIndentVp = runFirstIndent;
        const layoutLines = engine.layout(pendingParts, firstLineWidth, restWidthVp, runFirstIndent);
        if (layoutLines.length > 0) { paragraphEmitted = true; }
        for (let index = 0; index < layoutLines.length; index++) {
          if (stopRequested) { return; }
          const layoutLine = layoutLines[index];
          if (layoutLine === undefined) { continue; }
          const isLastLine = index === layoutLines.length - 1;
          const lineEnd = isLastLine
            ? Math.max(finalEndPosition, layoutLine.endPosition) : layoutLine.endPosition;
          applyTextLine(layoutLine, lineEnd, isLastLine ? lastJustify : true,
            isLastLine ? lastSpacing : 0, isLastLine && keepLastLine, htmlBlock);
          if (emittedLineCount % 8 === 0) { await yieldToUi(); }
        }
      };
      for (let partIndex = 0; partIndex < paragraph.parts.length; partIndex++) {
        if (stopRequested) { return; }
        const part = paragraph.parts[partIndex];
        if (part === undefined) { continue; }
        if (part.kind === 'blank') {
          await flushRun(part.startPosition, false, false, 0);
          appendBlankLine(part.startPosition, part.endPosition, paragraphSpacing);
          continue;
        }
        if (part.kind === 'bgm') {
          await flushRun(part.startPosition, false, false, 0);
          pushCastPiece(CastLineLayout.buildBgmScene(part.value, part.bgmTrackName ?? '',
            part.bgmParagraphOrdinal ?? -1, castMeasureLabel, castFontSizeVp));
          appendLine(part.endPosition, false, paragraphSpacing);
          continue;
        }
        if (part.kind === 'text') {
          if (castLayoutRef === undefined) {
            runParts.push({
              value: part.value, startPosition: part.startPosition, leadingIndent: part.leadingIndent,
              link: part.link, inlineStyle: part.inlineStyle
            });
            continue;
          }
          const pieces = CastLineLayout.splitText(part.value, castLayoutRef.tracker,
            castLayoutRef.options, castMeasureLabel, castFontSizeVp,
            castLayoutRef.roleStyle, castLayoutRef.placeholderStyle);
          for (let pieceIndex = 0; pieceIndex < pieces.length; pieceIndex++) {
            const piece = pieces[pieceIndex];
            if (piece === undefined) { continue; }
            if (piece.kind === 'text') {
              if (piece.text.length === 0) { continue; }
              runParts.push({
                value: piece.text,
                startPosition: part.startPosition + piece.startOffset,
                leadingIndent: part.leadingIndent && piece.startOffset === 0,
                link: part.link, inlineStyle: part.inlineStyle
              });
            } else {
              await flushRun(part.startPosition + piece.startOffset, true, false, 0);
              pushCastPiece(piece);
            }
          }
          continue;
        }
        const intrinsic = imageSizes.get(part.value);
        let sourceWidth = intrinsic?.width ?? 0;
        let sourceHeight = intrinsic?.height ?? 0;
        if (sourceWidth <= 0 || sourceHeight <= 0) {
          if (imageStyle.toUpperCase() !== 'SINGLE') { continue; }
          sourceWidth = contentWidth;
          sourceHeight = contentHeight * 0.9;
        }
        // 逐图参数（批12）：与同步变体同一份判定，`[[EPUB_IMAGE:uri;{json}]]` 的分号段优先。
        const decision = resolveLocalReaderImageDecision(part, htmlBlock, imageStyle, imageAlignment,
          sourceWidth, sourceHeight, standaloneImageThreshold, contentWidth);
        sourceWidth = decision.sourceWidth;
        sourceHeight = decision.sourceHeight;
        if (!decision.standalone) {
          await flushRun(part.startPosition, true, false, 0);
          const width = Math.max(1, inlineImageWidth);
          const height = width * sourceHeight / sourceWidth;
          if (lineItems.length > 0 && lineWidth + width > contentWidth) { appendLine(undefined, true); }
          currentLineHeight = Math.max(currentLineHeight, height);
          lineItems.push({
            kind: 'image', value: part.value, width: width, height: height,
            startPosition: part.startPosition, endPosition: part.endPosition,
            leadingIndent: false, inlineImage: true
          });
          lineWidth += width;
          continue;
        }
        const singlePage = decision.mode === ReaderImageLayoutMode.SINGLE_PAGE;
        const fullWidth = decision.mode === ReaderImageLayoutMode.FULL_WIDTH;
        await flushRun(part.startPosition, false, true, paragraphSpacing);
        if (singlePage && pageLines.length > 0) { flushPage(); }
        let availablePageHeight = currentPageCapacity();
        let scale = singlePage || fullWidth
          ? Math.min(contentWidth / sourceWidth, availablePageHeight / sourceHeight)
          : Math.min(1, contentWidth / sourceWidth, availablePageHeight / sourceHeight);
        let width = sourceWidth * scale;
        let height = sourceHeight * scale;
        if (pageLines.length > 0 && pageUsedHeight + height > currentPageCapacity()) {
          flushPage();
          availablePageHeight = currentPageCapacity();
          scale = singlePage || fullWidth
            ? Math.min(contentWidth / sourceWidth, availablePageHeight / sourceHeight)
            : Math.min(1, contentWidth / sourceWidth, availablePageHeight / sourceHeight);
          width = sourceWidth * scale;
          height = sourceHeight * scale;
        }
        const verticalSpaceBefore = singlePage ? Math.max(0, (availablePageHeight - height) / 2) : 0;
        currentLineHeight = height;
        lineItems.push({
          kind: 'image', value: part.value, width: width, height: height,
          startPosition: part.startPosition, endPosition: part.endPosition,
          leadingIndent: false, inlineImage: false,
            imageAlignment: decision.alignment
        });
        lineWidth = width;
        appendLine(part.endPosition, false, paragraphSpacing, verticalSpaceBefore, singlePage, singlePage);
      }
      await flushRun(paragraph.endPosition, false, false, paragraphSpacing);
    };

    const addTitleBlock = (block: LocalReaderTitleBlock): void => {
      for (let segmentIndex = 0; segmentIndex < block.segments.length; segmentIndex++) {
        const segment = block.segments[segmentIndex];
        if (segment === undefined || segment.text.length === 0) { continue; }
        const isLastSegment = segmentIndex === block.segments.length - 1;
        const segmentLineHeight = Math.max(1, segment.lineHeightVp);
        const spacingAfter = isLastSegment
          ? Math.max(0, block.bottomSpacing)
          : Math.max(0, segment.spacingAfter);
        const titleStyle: ReaderTextLayoutStyle = {
          fontFamilies: segment.fontFamilies,
          fontSizeFp: segment.fontSizeFp,
          letterSpacingVp: segment.letterSpacingVp,
          fontWeight: segment.fontWeight,
          vpScalePx: block.vpScalePx,
          fpScalePx: block.fpScalePx
        };
        const titleEngine = new ReaderTextLayoutEngine(contentWidth, titleStyle,
          (value: string): number => block.measureWidth(value, segment.fontSizeScale));
        const titleLines = titleEngine.layout([
          { value: segment.text, startPosition: 0, leadingIndent: false }
        ]);
        for (let lineIndex = 0; lineIndex < titleLines.length; lineIndex++) {
          const titleLine = titleLines[lineIndex];
          if (titleLine === undefined) { continue; }
          const titleText = titleLine.items.map((item: ReaderTextLayoutItem): string => item.value).join('');
          lineItems = [{
            kind: 'text', value: titleText,
            width: titleLine.width, height: segmentLineHeight,
            startPosition: 0, endPosition: 0, leadingIndent: false,
            titleFontScale: segment.fontSizeScale
          }];
          currentLineHeight = segmentLineHeight;
          const verticalSpaceBefore = lineIndex === 0 ? Math.max(0, block.topSpacing) : 0;
          const spacing = lineIndex === titleLines.length - 1 ? spacingAfter : 0;
          appendLine(undefined, false, spacing, verticalSpaceBefore, false, false, true,
            block.centered ? 1 : 0);
        }
      }
      if (block.pageBreakAfter && pageLines.length > 0) { flushPage(); }
    };

    if (titleBlock !== undefined && titleBlock.segments.length > 0) {
      addTitleBlock(titleBlock);
    }

    for (let index = 0; index < document.paragraphs.length; index++) {
      if (stopRequested) { break; }
      const paragraph = document.paragraphs[index];
      if (paragraph === undefined) { continue; }
      if (paragraph.pageBreak) {
        if (pageLines.length > 0) { flushPage(); }
        continue;
      }
      await addParagraph(paragraph);
    }
    if (!stopRequested) {
      flushPage();
    }
    if (pages.length === 0) {
      const empty: LocalReaderPage = {
        lines: [], startPosition: 0, endPosition: document.content.length,
        titleOnly: false, lineColumns: [], chapterIndex: chapterIndex, pageIndex: 0
      };
      onPage(empty, 0);
      return [empty];
    }
    if (titleBlock !== undefined && titleBlock.centerVertical) {
      const first = pages[0];
      if (first !== undefined && first.lines.length > 0 &&
        first.lines.every((line: LocalReaderLine) => line.titleLine === true)) {
        first.centerVertical = true;
      }
    }
    return pages;
  }

  /**
   * 按同一排版规则计页；不构造整书页面对象，定期让出 UI 线程。
   *
   * 断行同样走 `ReaderTextLayoutEngine`，保证全书画布页数与当页排版用的是同一套断点。
   */
  static async countPagesIncrementally(
    document: LocalSemanticDocument,
    contentWidth: number,
    contentHeight: number,
    lineHeight: number,
    paragraphSpacing: number,
    measureTextWidth: (text: string) => number,
    imageSizes: Map<string, LocalReaderImageSize>,
    imageStyle: string,
    standaloneImageThreshold: number,
    inlineImageWidth: number,
    firstPageReservedLines: number,
    columnCount: number = 1,
    sizeOffsets: LocalReaderSizeOffset[] = [],
    titleBlock: LocalReaderTitleBlock | undefined = undefined,
    textStyle: ReaderTextLayoutStyle | undefined = undefined,
    // 与 paginate 同一份角色演出配置：胶囊会改变行高与断行，不传会与 paginate 页数不等。
    castLayout: LocalReaderCastLayout | undefined = undefined,
    // 与 paginate 同一份 HTML 行距配置：会改变行推进量，不传会与 paginate 页数不等。
    htmlLineSpacingAddPx: number = 0,
    lineSpacingMultiplier: number = 1,
    // 块级图片的水平对齐档（0 = 列左 / 1 = 列居中 / 2 = 列右）。
    // 对齐上游 `LegacyReaderChapterPaginator.kt:154-159` 的 imageAlignment：
    // 只在排版期影响 x，不影响行高与页数，所以三套实现都要传同一份。
    imageAlignment: number = 1,
    // 段落级富文本的 margin 由 AOSP span 给出、单位是 px；本路虽不建行对象，
    // 但 margin 会缩小断行可用宽度（上游 `ReaderPaginator.kt:722-745` 的
    // `widthPx = contentWidthPx - restLineIndentWidthPx`），页数必须与 paginate 同源。
    paragraphMarginPxToVp: number = 1
  ): Promise<number> {
    const columns = columnCount >= 2 ? 2 : 1;
    if (contentWidth <= 0 || contentHeight <= 0 || lineHeight <= 0) { return 1; }
    const engine = new ReaderTextLayoutEngine(contentWidth, textStyle, measureTextWidth);
    let pageCount = 0;
    let pageLineCount = 0;
    let pageUsedHeight = 0;
    // 与 paginate 同一套换列规则，否则全书画布与当页排版对不上。
    let columnIndex = 0;
    let lineItems: LocalReaderLineItem[] = [];
    let lineWidth = 0;
    let currentLineHeight = lineHeight;
    // 命中排版的字号偏移与行上下距：只有落在命中区里的字才抬高本行、加留白。
    let currentLinePadTop = 0;
    let currentLinePadBottom = 0;
    // 每排 8 行让一次 UI 线程，替代原先「每 256 个字让一次」的节流。
    let emittedLineCount = 0;
    // 角色演出（与 paginate 同口径）：只数页的实现也要按胶囊宽高占位，
    // 否则行高与断行和 paginate 不一致、页数对不上。
    const castLayoutRef: LocalReaderCastLayout | undefined =
      castLayout !== undefined && castLayout.options.enabled ? castLayout : undefined;
    const castMeasureLabel = (value: string): number =>
      castLayoutRef !== undefined ? castLayoutRef.measureLabel(value) : 0;
    const castFontSizeVp: number = castLayoutRef !== undefined ? castLayoutRef.fontSizeVp : 0;
    const pushCastPiece = (piece: CastLinePiece): void => {
      const capsuleHeight = CastLineLayout.capsuleHeight(castFontSizeVp);
      const height = Math.max(lineHeight, capsuleHeight);
      if (lineItems.length > 0 && lineWidth + piece.widthVp > contentWidth) {
        appendLine();
      }
      currentLineHeight = Math.max(currentLineHeight, height);
      lineItems.push({
        kind: piece.kind === 'bgmScene' ? 'bgmScene' : 'roleCast',
        value: piece.text, width: piece.widthVp, height: height,
        startPosition: piece.startOffset, endPosition: piece.endOffset, leadingIndent: false,
        voicePoolLabel: piece.voicePoolLabel, quoteOrdinal: piece.quoteOrdinal,
        voiceEffectMark: piece.voiceEffectMark, characterId: piece.characterId,
        avatarUri: piece.avatarUri, trackName: piece.trackName,
        paragraphOrdinal: piece.paragraphOrdinal
      });
      lineWidth += piece.widthVp;
    };

    const currentPageCapacity = (): number => Math.max(lineHeight,
      contentHeight - (pageCount === 0 ? Math.max(0, firstPageReservedLines) * lineHeight : 0));
    const flushPage = (): void => {
      if (pageLineCount === 0) { return; }
      pageCount++;
      pageLineCount = 0;
      pageUsedHeight = 0;
      columnIndex = 0;
    };
    const advanceColumn = (): void => {
      if (columnIndex + 1 < columns) {
        columnIndex++;
        pageUsedHeight = 0;
        return;
      }
      flushPage();
    };
    /** 空行：只数页的实现也占一行高（`ReaderPaginator.kt:1091-1110`）。 */
    const appendBlankLine = (spacingAfter: number = 0): void => {
      if (pageLineCount > 0 && pageUsedHeight + lineHeight > currentPageCapacity()) {
        advanceColumn();
      }
      pageLineCount++;
      pageUsedHeight += lineHeight + spacingAfter;
    };

    // ---- 段落级富文本上下文（HTML 块级 margin / text-align / 引用块竖线 / 列表圆点）----
    // 上游 `ReaderPaginatedText` 逐段落持有 firstLineMarginPx / restLineMarginPx / alignment /
    // decorations（`ReaderChapterBlockMeasurer.kt:305-311`），落笔时逐行消费。本地分页器的
    // appendLine 是闭包、没有段落对象在手，所以用一组闭包变量承载「当前段落」的这四项，
    // 由 addParagraph 在开头设置、appendLine 在落地时读取。
    let paraFirstMarginVp = 0;
    let paraRestMarginVp = 0;
    let paraAlignment = -1;
    let paraDecorations: SemanticParagraphDecoration[] = [];
    let paraLineIndex = 0;
    /**
     * 下一个落地行应使用的左缩进（vp）；-1 表示按 `paraLineIndex` 常规判定。
     *
     * 存在的理由：断行期用的是 `runFirstIndent`（行内图片占位时为 0），画布必须用同一个值，
     * 否则「断行按 0 扣宽、画布按 margin 右移」会溢出。flushRun 设值、appendLine 取值后清回 -1。
     */
    let paraNextLineIndentVp = -1;
    /**
     * 把段落装饰物化成行上的标记。
     *
     * 逐条对齐上游 `ReaderPaginator.kt:877-905`：
     * - QUOTE：x = 列左 + leadingOffset + size/2，竖线从行顶到行底，线宽 = size；
     * - BULLET：只在段内第 0 行产出，x = 列左 + leadingOffset + size，圆心 y = 行顶 + 行高/2，
     *   线宽 = size*2（画圆时半径取一半，即 size）。
     * 颜色：装饰自带色优先（上游 `decoration.colorArgb ?: markerColor`），
     * 回落本行首个文本项的字色，再回落纯黑（`ReaderPaginator.kt:876`）。
     */
    const buildParagraphMarkers = (lineHeightVp: number,
      markerColorArgb: number): LocalReaderMarker[] => {
      const result: LocalReaderMarker[] = [];
      for (let index = 0; index < paraDecorations.length; index++) {
        const decoration = paraDecorations[index];
        if (decoration === undefined) { continue; }
        const sizeVp = decoration.sizePx * paragraphMarginPxToVp;
        const offsetVp = decoration.leadingOffsetPx * paragraphMarginPxToVp;
        // 两级回落：装饰自带色 → 本行首字的内联字色 → 0（「未指定」，由画布用正文色兜底）。
        // 上游 `:876` 的 `markerColorArgb ?: 0xff000000` 之所以等价于正文色，是因为它的
        // markerColorArgb 取自已合并样式（含正文色）；本地 inlineStyle 不含正文色，
        // 所以把「未指定」透到画布，由 `request.style.colorArgb` 兜底。
        const colorArgb = decoration.colorArgb !== 0
          ? decoration.colorArgb
          : markerColorArgb;
        if (decoration.kind === 'bullet') {
          // 上游 `if (lineIndex == 0)`：圆点只画在段首行。
          if (paraLineIndex !== 0) { continue; }
          result.push({
            xVp: offsetVp + sizeVp, yVp: lineHeightVp / 2, bottomVp: lineHeightVp / 2,
            sizeVp: sizeVp, colorArgb: colorArgb, circular: true
          });
        } else {
          result.push({
            xVp: offsetVp + sizeVp / 2, yVp: 0, bottomVp: lineHeightVp,
            sizeVp: sizeVp, colorArgb: colorArgb, circular: false
          });
        }
      }
      return result;
    };
    const appendLine = (
      spacingAfter: number = 0,
      verticalSpaceBefore: number = 0,
      pageBreakBefore: boolean = false,
      pageBreakAfter: boolean = false,
      htmlBlock: boolean = false
    ): void => {
      if (lineItems.length === 0) { return; }
      if (pageBreakBefore && pageLineCount > 0) { flushPage(); }
      // HTML 富文本块的额外行距（与 paginate 同口径，否则页数与当页排版对不上）。
      const htmlExtraSpacing = htmlBlock && htmlLineSpacingAddPx > 0
        ? (currentLineHeight + htmlLineSpacingAddPx) * lineSpacingMultiplier - currentLineHeight : 0;
      if (pageLineCount > 0 &&
        pageUsedHeight + verticalSpaceBefore + currentLinePadTop + currentLineHeight +
          currentLinePadBottom > currentPageCapacity()) {
        advanceColumn();
      }
      pageLineCount++;
      paraLineIndex++;
      pageUsedHeight += verticalSpaceBefore + currentLinePadTop + currentLineHeight +
        currentLinePadBottom + spacingAfter + htmlExtraSpacing;
      lineItems = [];
      lineWidth = 0;
      currentLineHeight = lineHeight;
      currentLinePadTop = 0;
      currentLinePadBottom = 0;
      if (pageBreakAfter) { flushPage(); }
    };
    const addTitleBlock = (block: LocalReaderTitleBlock): void => {
      for (let segmentIndex = 0; segmentIndex < block.segments.length; segmentIndex++) {
        const segment = block.segments[segmentIndex];
        if (segment === undefined || segment.text.length === 0) { continue; }
        const isLastSegment = segmentIndex === block.segments.length - 1;
        const segmentLineHeight = Math.max(1, segment.lineHeightVp);
        const spacingAfter = isLastSegment
          ? Math.max(0, block.bottomSpacing)
          : Math.max(0, segment.spacingAfter);
        const titleStyle: ReaderTextLayoutStyle = {
          fontFamilies: segment.fontFamilies,
          fontSizeFp: segment.fontSizeFp,
          letterSpacingVp: segment.letterSpacingVp,
          fontWeight: segment.fontWeight,
          vpScalePx: block.vpScalePx,
          fpScalePx: block.fpScalePx
        };
        const titleEngine = new ReaderTextLayoutEngine(contentWidth, titleStyle,
          (value: string): number => block.measureWidth(value, segment.fontSizeScale));
        const titleLines = titleEngine.layout([
          { value: segment.text, startPosition: 0, leadingIndent: false }
        ]);
        for (let lineIndex = 0; lineIndex < titleLines.length; lineIndex++) {
          const titleLine = titleLines[lineIndex];
          if (titleLine === undefined) { continue; }
          const titleText = titleLine.items.map((item: ReaderTextLayoutItem): string => item.value).join('');
          lineItems = [{
            kind: 'text', value: titleText, width: titleLine.width, height: segmentLineHeight,
            startPosition: 0, endPosition: 0, leadingIndent: false,
            titleFontScale: segment.fontSizeScale
          }];
          currentLineHeight = segmentLineHeight;
          const verticalSpaceBefore = lineIndex === 0 ? Math.max(0, block.topSpacing) : 0;
          const spacing = lineIndex === titleLines.length - 1 ? spacingAfter : 0;
          appendLine(spacing, verticalSpaceBefore);
        }
      }
      if (block.pageBreakAfter && pageLineCount > 0) { flushPage(); }
    };

    // 标题块恒在块流最前（上游 `ReaderChapterSource.kt:109-111`：titles + body）。
    if (titleBlock !== undefined && titleBlock.segments.length > 0) {
      addTitleBlock(titleBlock);
    }

    const yieldToUi = async (): Promise<void> => {
      await new Promise<void>((resolve: () => void) => setTimeout(resolve, 0));
    };
    const addParagraph = async (paragraph: LocalSemanticParagraph): Promise<void> => {
      // `<usehtml>` 富文本块走 HTML 行推进口径（与 paginate 同源）。
      const htmlBlock: boolean = paragraph.richHtml === true;
      // 段落级富文本：上游逐段落持有 margin / alignment / decorations
      // （`ReaderChapterBlockMeasurer.kt:305-311`），落笔时逐行消费。
      // 这里在段落开头把它们装进闭包变量，appendLine 落地时读取。
      paraFirstMarginVp = (paragraph.firstLineMarginPx ?? 0) * paragraphMarginPxToVp;
      paraRestMarginVp = (paragraph.restLineMarginPx ?? 0) * paragraphMarginPxToVp;
      paraAlignment = paragraph.alignment ?? -1;
      paraDecorations = paragraph.decorations ?? [];
      paraLineIndex = 0;
      paraNextLineIndentVp = -1;
      // 上游 `needsIndent`（正文两字缩进）与 HTML 段落 margin 互斥（`:306-308`）：
      // 本段首个 part 带正文缩进时，margin 一律不叠加，避免双倍缩进。
      const paragraphIndented = paragraph.parts.length > 0 && paragraph.parts[0] !== undefined
        && paragraph.parts[0].leadingIndent === true;
      if (paragraphIndented) { paraFirstMarginVp = 0; paraRestMarginVp = 0; }
      // 上游 `htmlFirstLineMargin = if (emittedContent) restLineMarginPx else firstLineMarginPx`
      // （`:304`）：段内已经落过内容之后，后续 run 的首行改用续行 margin。
      let paragraphEmitted = false;
      let runParts: ReaderTextLayoutPart[] = [];
      const flushRun = async (keepLastLine: boolean, lastSpacing: number): Promise<void> => {
        if (runParts.length === 0) { return; }
        const pendingParts: ReaderTextLayoutPart[] = runParts;
        runParts = [];
        if (lineItems.length > 0 && lineWidth >= contentWidth) { appendLine(); }
        const firstLineWidth = lineItems.length > 0 ? lineWidth : 0;
        // 本 run 首行的左缩进：段内首 run 用 firstLineMargin，之后改用续行 margin
        // （上游 `htmlFirstLineMargin`，`ReaderChapterBlockMeasurer.kt:304`）；
        // 首行已有内容（行内图片占位）时不再叠加，否则会把图挤下去。
        const runFirstIndent = lineItems.length > 0 ? 0
          : (paragraphEmitted ? paraRestMarginVp : paraFirstMarginVp);
        // 续行可用宽度：上游 `ChineseLineBreaker(widthPx = contentWidthPx - restLineIndentWidthPx)`
        // （`ReaderPaginator.kt:722-745`），续行每行都要扣，不是只扣首行。
        const restWidthVp = Math.max(0, contentWidth - paraRestMarginVp);
        // 本 run 首行实际用的缩进要告诉 appendLine：画布必须与断行同源，否则文字会溢出。
        paraNextLineIndentVp = runFirstIndent;
        const layoutLines = engine.layout(pendingParts, firstLineWidth, restWidthVp, runFirstIndent);
        if (layoutLines.length > 0) { paragraphEmitted = true; }
        for (let index = 0; index < layoutLines.length; index++) {
          const layoutLine = layoutLines[index];
          if (layoutLine === undefined || layoutLine.items.length === 0) { continue; }
          const isLastLine = index === layoutLines.length - 1;
          const metrics = LocalReaderPaginator.metricsForRange(layoutLine.startPosition,
            layoutLine.endPosition, lineHeight, sizeOffsets);
          for (let itemIndex = 0; itemIndex < layoutLine.items.length; itemIndex++) {
            const layoutItem = layoutLine.items[itemIndex];
            if (layoutItem === undefined) { continue; }
            lineItems.push({
              kind: 'text', value: layoutItem.value, width: layoutItem.width, height: lineHeight,
              startPosition: layoutItem.startPosition, endPosition: layoutItem.endPosition,
              leadingIndent: layoutItem.leadingIndent, link: layoutItem.link,
              inlineStyle: layoutItem.inlineStyle
            });
          }
          lineWidth += layoutLine.width;
          currentLineHeight = Math.max(currentLineHeight, metrics.height);
          currentLinePadTop = Math.max(currentLinePadTop, metrics.padTop);
          currentLinePadBottom = Math.max(currentLinePadBottom, metrics.padBottom);
          if (isLastLine && keepLastLine) { continue; }
          appendLine(isLastLine ? lastSpacing : 0, 0, false, false, htmlBlock);
          emittedLineCount++;
          if (emittedLineCount % 8 === 0) { await yieldToUi(); }
        }
      };
      for (let partIndex = 0; partIndex < paragraph.parts.length; partIndex++) {
        const part: LocalSemanticPart | undefined = paragraph.parts[partIndex];
        if (part === undefined) { continue; }
        if (part.kind === 'blank') {
          await flushRun(false, 0);
          appendBlankLine(paragraphSpacing);
          continue;
        }
        if (part.kind === 'bgm') {
          await flushRun(false, 0);
          pushCastPiece(CastLineLayout.buildBgmScene(part.value, part.bgmTrackName ?? '',
            part.bgmParagraphOrdinal ?? -1, castMeasureLabel, castFontSizeVp));
          appendLine(paragraphSpacing);
          continue;
        }
        if (part.kind === 'text') {
          if (castLayoutRef === undefined) {
            runParts.push({
              value: part.value, startPosition: part.startPosition, leadingIndent: part.leadingIndent,
              link: part.link, inlineStyle: part.inlineStyle
            });
            continue;
          }
          const pieces = CastLineLayout.splitText(part.value, castLayoutRef.tracker,
            castLayoutRef.options, castMeasureLabel, castFontSizeVp,
            castLayoutRef.roleStyle, castLayoutRef.placeholderStyle);
          for (let pieceIndex = 0; pieceIndex < pieces.length; pieceIndex++) {
            const piece = pieces[pieceIndex];
            if (piece === undefined) { continue; }
            if (piece.kind === 'text') {
              if (piece.text.length === 0) { continue; }
              runParts.push({
                value: piece.text,
                startPosition: part.startPosition + piece.startOffset,
                leadingIndent: part.leadingIndent && piece.startOffset === 0,
                link: part.link, inlineStyle: part.inlineStyle
              });
            } else {
              await flushRun(true, 0);
              pushCastPiece(piece);
            }
          }
          continue;
        }
        const intrinsic = imageSizes.get(part.value);
        let sourceWidth = intrinsic?.width ?? 0;
        let sourceHeight = intrinsic?.height ?? 0;
        if (sourceWidth <= 0 || sourceHeight <= 0) {
          // 图片书（SINGLE）缺尺寸时用整页占位，避免首屏空白或全书页数少算（批 8）；
          // 普通书维持「当成不存在」的旧口径，避免把带插图的 TXT 误判成图片书。
          if (imageStyle.toUpperCase() !== 'SINGLE') { continue; }
          sourceWidth = contentWidth;
          sourceHeight = contentHeight * 0.9;
        }
        // 逐图参数（批12）：与另外两个变体同一份判定，`[[EPUB_IMAGE:uri;{json}]]` 的分号段优先。
        const decision = resolveLocalReaderImageDecision(part, htmlBlock, imageStyle, imageAlignment,
          sourceWidth, sourceHeight, standaloneImageThreshold, contentWidth);
        sourceWidth = decision.sourceWidth;
        sourceHeight = decision.sourceHeight;
        if (!decision.standalone) {
          await flushRun(true, 0);
          const width = Math.max(1, inlineImageWidth);
          const height = width * sourceHeight / sourceWidth;
          if (lineItems.length > 0 && lineWidth + width > contentWidth) { appendLine(); }
          currentLineHeight = Math.max(currentLineHeight, height);
          lineItems.push({
            kind: 'image', value: part.value, width: width, height: height,
            startPosition: part.startPosition, endPosition: part.endPosition, leadingIndent: false,
            inlineImage: true
          });
          lineWidth += width;
          continue;
        }
        const singlePage = decision.mode === ReaderImageLayoutMode.SINGLE_PAGE;
        const fullWidth = decision.mode === ReaderImageLayoutMode.FULL_WIDTH;
        await flushRun(false, paragraphSpacing);
        if (singlePage && pageLineCount > 0) { flushPage(); }
        let availablePageHeight = currentPageCapacity();
        let scale = singlePage || fullWidth
          ? Math.min(contentWidth / sourceWidth, availablePageHeight / sourceHeight)
          : Math.min(1, contentWidth / sourceWidth, availablePageHeight / sourceHeight);
        let width = sourceWidth * scale;
        let height = sourceHeight * scale;
        if (pageLineCount > 0 && pageUsedHeight + height > currentPageCapacity()) {
          flushPage();
          availablePageHeight = currentPageCapacity();
          scale = singlePage || fullWidth
            ? Math.min(contentWidth / sourceWidth, availablePageHeight / sourceHeight)
            : Math.min(1, contentWidth / sourceWidth, availablePageHeight / sourceHeight);
          width = sourceWidth * scale;
          height = sourceHeight * scale;
        }
        const verticalSpaceBefore = singlePage ? Math.max(0, (availablePageHeight - height) / 2) : 0;
        currentLineHeight = height;
        lineItems.push({
          kind: 'image', value: part.value, width: width, height: height,
          startPosition: part.startPosition, endPosition: part.endPosition, leadingIndent: false,
          inlineImage: false,
          imageAlignment: decision.alignment
        });
        lineWidth = width;
        appendLine(paragraphSpacing, verticalSpaceBefore, singlePage, singlePage);
      }
      await flushRun(false, paragraphSpacing);
      await yieldToUi();
    };

    for (let index = 0; index < document.paragraphs.length; index++) {
      const paragraph = document.paragraphs[index];
      if (paragraph === undefined) { continue; }
      if (paragraph.pageBreak) {
        // 与 paginate 同一套分页标记语义，否则全书画布页数与当页排版对不上。
        if (pageLineCount > 0) { flushPage(); }
        continue;
      }
      await addParagraph(paragraph);
    }
    flushPage();
    return Math.max(1, pageCount);
  }
}
