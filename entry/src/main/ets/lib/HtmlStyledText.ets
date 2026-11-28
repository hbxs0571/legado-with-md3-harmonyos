import { HtmlNode, TEXT_NODE, parseBodyFragment } from './HtmlDom';

/**
 * HTML → 语义文本 + 行内样式区间，对齐 Android
 * `HtmlCompat.fromHtml(html, FROM_HTML_MODE_COMPACT, null, null)` 产出的 `Spanned`。
 *
 * 上游把 `Spanned` 逐字符喂给 `AndroidReaderHtmlSourceResolver.splitParagraphs`
 * （`app/src/main/java/io/legado/app/feature/reader/platform/AndroidReaderHtmlSourceResolver.kt:113-144`），
 * 每段文字带一个 `ReaderInlineSourceStyle`（`ReaderChapterSource.kt:82-94`，11 字段）：
 * `colorArgb` / `backgroundArgb` / `fontWeight` / `italic` / `underline` / `strikeThrough` /
 * `link` / `fontSizeScale` / `fontFamily` / `superscript` / `subscript`。
 *
 * 文本部分与 `HtmlSemanticText.ets` **逐字符相同**（换行口径、块级追加两个 `\n`、
 * `<br>` 一个 `\n`、`<img>` 一个替换字符、`script`/`style`/`title`/`head` 整棵丢弃），
 * 差别只在额外收集样式区间，所以段落切分、空行位置都不受影响。
 *
 * 样式来源严格照抄 AOSP `Html.HtmlToSpannedConverter`（`core/java/android/text/Html.java`），
 * **不多解析一个属性**：
 * - `<b>`/`<strong>` → `StyleSpan(BOLD)`
 * - `<i>`/`<em>`/`<cite>`/`<dfn>` → `StyleSpan(ITALIC)`
 * - `<u>` → `UnderlineSpan`；`<del>`/`<s>`/`<strike>` → `StrikethroughSpan`
 * - `<sup>` → `SuperscriptSpan`；`<sub>` → `SubscriptSpan`
 * - `<big>` → `RelativeSizeSpan(1.25f)`；`<small>` → `RelativeSizeSpan(0.8f)`
 * - `<h1>`..`<h6>` → `RelativeSizeSpan(HEADING_SIZES[level])` + `StyleSpan(BOLD)`，
 *   `HEADING_SIZES = { 1.5f, 1.4f, 1.3f, 1.2f, 1.1f, 1f }`（`Html.java` 的常量）
 * - `<tt>` → `TypefaceSpan("monospace")`
 * - `<font color= face=>` → `ForegroundColorSpan` + `TypefaceSpan`
 * - `<a href>` → `URLSpan`
 * - `<span style>` → 只认 `color` / `background(-color)` / `text-decoration: line-through`
 *   三项（`startCssStyle` 就这三项）；`font-weight` / `font-style` / `font-size`
 *   在 `fromHtml` 里**不产生任何 span**，这里同样不认。
 *
 * 注意 `<span style="color:#fff">` 的颜色：`#` 不是字母，AOSP 走
 * `XmlUtils.convertValueToInt`（不是 `Color.parseColor`），`#fff` 被当成十六进制数
 * `0xfff`，再 `| 0xFF000000` 得近黑色。这是上游的真实行为，这里照抄，不「修正」。
 */

/** 结束时要追加两个换行的块级元素（对齐 `FROM_HTML_MODE_COMPACT` 置的那组 flag）。 */
const BLOCK_TAGS: string[] = [
  'p', 'div', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6',
  'ul', 'ol', 'li', 'blockquote'
];

/** 内容整棵丢弃的元素（`fromHtml` 不输出它们）。 */
const SKIP_TAGS: string[] = ['script', 'style', 'title', 'head'];

/** 无 ImageGetter 时 `<img>` 落成的替换字符。 */
const IMAGE_REPLACEMENT: string = '\uFFFC';

/**
 * 样式区间标记。与 `HtmlSemanticText.ets` 的 link 标记（`\u0001`..`\u0003`）不重叠，
 * 两者不会同时出现在同一段输出里（本模块自己就把 link 当成样式的一个字段处理）。
 *
 * 编码：`STYLE_OPEN` + 样式表下标（十进制）+ `STYLE_SEP` 开区间，`STYLE_CLOSE` 关区间。
 * 用标记而不是另开一套偏移计算，是为了让区间端点跟着「剥标记」的过程一起走，
 * 不会因为控制字符被删掉而错位。
 */
const STYLE_OPEN: string = '\u0004';
const STYLE_SEP: string = '\u0005';
const STYLE_CLOSE: string = '\u0006';

/**
 * 段落级样式区间标记，机制与行内样式的 `STYLE_*` 同构（开标记 + 样式表下标 + 分隔符开区间，
 * 关标记关区间），只是挂在另一张样式表上。
 *
 * 段落级样式对应 AOSP `Html.java` 在块级元素上产出的三类 span：
 * - `<blockquote>` → `QuoteSpan`（`Html.java:1026` 的 `end(text, Blockquote.class, new QuoteSpan())`）
 * - `<li>` → `BulletSpan`（`Html.java:1016` 的 `end(text, Bullet.class, new BulletSpan())`）
 * - 块级元素 `style="text-align:start|center|end"` → `AlignmentSpan.Standard`
 *   （`startBlockElement` 的 `Html.java:966-987` 记 mark，`endBlockElement` 的 `:990-1000` 落 span）
 *
 * 上游 `AndroidReaderHtmlSourceResolver.finishParagraph` 按段落区间反查这三类 span，
 * 所以本地也必须保留「样式覆盖了哪些字符」的区间信息，不能只在块入口记一个布尔。
 */
const PARA_OPEN: string = '\u0007';
const PARA_SEP: string = '\u0008';
const PARA_CLOSE: string = '\u0009';

/**
 * `QuoteSpan` 默认值：`STANDARD_STRIPE_WIDTH_PX = 2`、`STANDARD_GAP_WIDTH_PX = 2`、
 * `STANDARD_COLOR = 0xff0000ff`（`QuoteSpan.java:64-75`）；`getLeadingMargin` 恒返回
 * `stripeWidth + gapWidth = 4`（`QuoteSpan.java:186-188`）。
 */
export const QUOTE_STRIPE_WIDTH_PX: number = 2;
export const QUOTE_MARGIN_PX: number = 4;
export const QUOTE_DEFAULT_COLOR: number = 0xFF0000FF;

/**
 * `BulletSpan` 默认值：`STANDARD_BULLET_RADIUS = 4`、`STANDARD_GAP_WIDTH = 2`、
 * `STANDARD_COLOR = 0`（第三参 `wantColor = false`，用正文色）；`getLeadingMargin` 恒返回
 * `2 * bulletRadius + gapWidth = 10`（`BulletSpan.java:174-176`）。
 */
export const BULLET_RADIUS_PX: number = 4;
export const BULLET_MARGIN_PX: number = 10;

/**
 * 段落对齐档，对齐上游 `ReaderTextAlignment`（`ReaderPaginator.kt:18`）经
 * `AndroidReaderHtmlSourceResolver.kt:181-185` 的映射：
 * `ALIGN_CENTER → CENTER`、`ALIGN_OPPOSITE → END`、其余（含 `ALIGN_NORMAL`）→ `START`。
 * `-1` 表示这个块没有 `text-align`（上游是 nullable，回落正文对齐）。
 */
export const TEXT_ALIGN_UNSET: number = -1;
export const TEXT_ALIGN_START: number = 0;
export const TEXT_ALIGN_CENTER: number = 1;
export const TEXT_ALIGN_END: number = 2;

/** `Html.java:706-711` 的 `getTextAlignPattern()`：`(?:\s+|\A)text-align\s*:\s*(\S*)\b`。
 *  Java 的 `\A` 在非 multiline 下等价 JS 的 `^`。正则无 `g` 标志，`exec` 不会残留 `lastIndex`。 */
const TEXT_ALIGN_PATTERN: RegExp =
  new RegExp('(?:\\s+|^)text-align\\s*:\\s*(\\S*)\\b', 'i');

/** 标题相对字号（`Html.java` 的 `HEADING_SIZES`）。 */
const HEADING_SIZES: number[] = [1.5, 1.4, 1.3, 1.2, 1.1, 1];

/** `<big>` / `<small>` 的相对字号（`handleEndTag` 里的字面量）。 */
const BIG_SIZE_SCALE: number = 1.25;
const SMALL_SIZE_SCALE: number = 0.8;

/** `Color.parseColor` 的命名色表（`android.graphics.Color` 的 `sColorNameMap`）。 */
const COLOR_NAMES: Map<string, number> = new Map<string, number>([
  ['black', 0xFF000000], ['darkgray', 0xFF444444], ['gray', 0xFF888888],
  ['lightgray', 0xFFCCCCCC], ['white', 0xFFFFFFFF], ['red', 0xFFFF0000],
  ['green', 0xFF00FF00], ['blue', 0xFF0000FF], ['yellow', 0xFFFFFF00],
  ['cyan', 0xFF00FFFF], ['magenta', 0xFFFF00FF], ['aqua', 0xFF00FFFF],
  ['fuchsia', 0xFFFF00FF], ['darkgrey', 0xFF444444], ['grey', 0xFF888888],
  ['lightgrey', 0xFFCCCCCC], ['lime', 0xFF00FF00], ['maroon', 0xFF800000],
  ['navy', 0xFF000080], ['olive', 0xFF808000], ['purple', 0xFF800080],
  ['silver', 0xFFC0C0C0], ['teal', 0xFF008080]
]);

/** 一段文字携带的行内样式，逐字段对齐上游 `ReaderInlineSourceStyle`。 */
export class SemanticInlineStyle {
  /** 文字色（含 alpha，0 表示不覆盖）。上游 `colorArgb`。 */
  colorArgb: number = 0;
  /** 底色（含 alpha，0 表示没有）。上游 `backgroundArgb`。 */
  backgroundArgb: number = 0;
  /** 是否加粗。上游 `fontWeight` 有值即 700。 */
  bold: boolean = false;
  /** 是否斜体。上游 `italic`。 */
  italic: boolean = false;
  /** 下划线。上游 `underline`。 */
  underline: boolean = false;
  /** 删除线。上游 `strikeThrough`。 */
  strikeThrough: boolean = false;
  /** 链接地址，空串表示无。上游 `link`。 */
  link: string = '';
  /** 相对字号倍数，1 表示不缩放。上游 `fontSizeScale`。 */
  fontSizeScale: number = 1;
  /** 字体族，空串表示沿用正文默认。上游 `fontFamily`。 */
  fontFamily: string = '';
  /** 上标。上游 `superscript`。 */
  superscript: boolean = false;
  /** 下标。上游 `subscript`。 */
  subscript: boolean = false;
}

/** 语义文本里一段样式覆盖的区间（纯文本下标，左闭右开）。 */
export class SemanticStyleSpan {
  start: number = 0;
  end: number = 0;
  style: SemanticInlineStyle = new SemanticInlineStyle();
}

/** 段落级装饰，对齐上游 `ReaderParagraphDecoration`（`ReaderChapterBlockMeasurer.kt:25-40`）。 */
export class SemanticParagraphDecoration {
  /** `'quote'` = `<blockquote>` 的竖线，`'bullet'` = `<li>` 的圆点。 */
  kind: string = 'quote';
  /** 颜色（含 alpha）。0 表示回落到正文色（`BulletSpan` 的 `wantColor = false`）。 */
  colorArgb: number = 0;
  /** 竖线宽度 / 圆点半径（px，与上游同单位）。 */
  sizePx: number = 0;
  /** 相对列左的偏移（px）：嵌套时是「前面所有装饰的 margin 之和」。 */
  leadingOffsetPx: number = 0;
}

/**
 * 一个段落的段落级样式，对齐上游 `ReaderHtmlParagraph` 的四项。
 *
 * `firstLineMarginPx` / `restLineMarginPx` 是**同一批 span 的两个和**：AOSP
 * `LeadingMarginSpan.getLeadingMargin(first)` 对首行与续行可以给不同值，上游
 * `finishParagraph` 就是分别 sum 了一遍（`AndroidReaderHtmlSourceResolver.kt:70-72`）。
 */
export class SemanticParagraphStyle {
  /** 首行左边距（px）。 */
  firstLineMarginPx: number = 0;
  /** 续行左边距（px）。 */
  restLineMarginPx: number = 0;
  /** 段落对齐：-1 = 没有 `text-align`（用正文对齐），0 = start，1 = center，2 = end。 */
  alignment: number = TEXT_ALIGN_UNSET;
  /** 装饰列表，按 span 起点升序（外层在前）。 */
  decorations: SemanticParagraphDecoration[] = [];
}

/** 语义文本里一段段落级样式覆盖的区间（纯文本下标，左闭右开）。 */
export class SemanticParagraphSpan {
  start: number = 0;
  end: number = 0;
  style: SemanticParagraphStyle = new SemanticParagraphStyle();
}

/** 带样式区间的语义文本。 */
export class SemanticTextWithStyles {
  text: string = '';
  styles: SemanticStyleSpan[] = [];
  /** 段落级样式区间（与 `styles` 互不干扰：一个管字、一个管段）。 */
  paragraphs: SemanticParagraphSpan[] = [];
}

/** 空样式（所有字段都是「不覆盖」）。 */
export function emptyInlineStyle(): SemanticInlineStyle {
  return new SemanticInlineStyle();
}

/** 复制一份样式，避免多条区间共享同一个对象后被误改。 */
export function cloneInlineStyle(source: SemanticInlineStyle): SemanticInlineStyle {
  const copy = new SemanticInlineStyle();
  copy.colorArgb = source.colorArgb;
  copy.backgroundArgb = source.backgroundArgb;
  copy.bold = source.bold;
  copy.italic = source.italic;
  copy.underline = source.underline;
  copy.strikeThrough = source.strikeThrough;
  copy.link = source.link;
  copy.fontSizeScale = source.fontSizeScale;
  copy.fontFamily = source.fontFamily;
  copy.superscript = source.superscript;
  copy.subscript = source.subscript;
  return copy;
}

/** 复制一份段落级装饰。 */
function cloneParagraphDecoration(source: SemanticParagraphDecoration): SemanticParagraphDecoration {
  const copy = new SemanticParagraphDecoration();
  copy.kind = source.kind;
  copy.colorArgb = source.colorArgb;
  copy.sizePx = source.sizePx;
  copy.leadingOffsetPx = source.leadingOffsetPx;
  return copy;
}

/** 复制一份段落级样式（装饰列表逐项深拷贝，避免多段共享同一对象后被误改）。 */
export function cloneParagraphStyle(source: SemanticParagraphStyle): SemanticParagraphStyle {
  const copy = new SemanticParagraphStyle();
  copy.firstLineMarginPx = source.firstLineMarginPx;
  copy.restLineMarginPx = source.restLineMarginPx;
  copy.alignment = source.alignment;
  const decorations: SemanticParagraphDecoration[] = [];
  for (let index = 0; index < source.decorations.length; index++) {
    const decoration = source.decorations[index];
    if (decoration === undefined) { continue; }
    decorations.push(cloneParagraphDecoration(decoration));
  }
  copy.decorations = decorations;
  return copy;
}

/**
 * 叠加段落级样式：外层为底、内层追加。
 *
 * 与 AOSP 的段落 span 叠加语义一致——margin 相加（`sumOf { getLeadingMargin(first) }`
 * 会把嵌套的每一层都算进去）、装饰按顺序累积（`leadingOffset` 逐层累加）、
 * 对齐取内层（上游 `getSpans(...).lastOrNull()?.alignment`，内层 mark 更靠后）。
 */
export function mergeParagraphStyle(base: SemanticParagraphStyle,
  over: SemanticParagraphStyle): SemanticParagraphStyle {
  const merged = new SemanticParagraphStyle();
  merged.firstLineMarginPx = base.firstLineMarginPx + over.firstLineMarginPx;
  merged.restLineMarginPx = base.restLineMarginPx + over.restLineMarginPx;
  merged.alignment = over.alignment !== TEXT_ALIGN_UNSET ? over.alignment : base.alignment;
  merged.decorations = base.decorations.concat(over.decorations);
  return merged;
}

/** 从 `style` 属性里取 `text-align`，返回 `TEXT_ALIGN_*`；没有或不认识返回 `TEXT_ALIGN_UNSET`。 */
function parseTextAlign(style: string): number {
  const hit = TEXT_ALIGN_PATTERN.exec(style);
  if (hit === null) { return TEXT_ALIGN_UNSET; }
  const value = hit[1];
  if (value === undefined) { return TEXT_ALIGN_UNSET; }
  const lower = value.toLowerCase();
  if (lower === 'start') { return TEXT_ALIGN_START; }
  if (lower === 'center') { return TEXT_ALIGN_CENTER; }
  if (lower === 'end') { return TEXT_ALIGN_END; }
  return TEXT_ALIGN_UNSET;
}

/**
 * 一个块级元素自身贡献的段落级样式；没有贡献返回 `undefined`。
 *
 * `offsetBasePx` 是祖先装饰累积的 margin 之和（上游 `leadingOffset += span.getLeadingMargin(true)`
 * 在 `when` 之外每轮执行，所以嵌套时内层装饰的偏移是外层的 margin）。
 */
function tagParagraphStyle(node: HtmlNode, offsetBasePx: number): SemanticParagraphStyle | undefined {
  const style = new SemanticParagraphStyle();
  let touched = false;
  if (node.tagName === 'blockquote') {
    const decoration = new SemanticParagraphDecoration();
    decoration.kind = 'quote';
    // QuoteSpan 没有 wantColor 回落：颜色恒取 span.color。
    decoration.colorArgb = QUOTE_DEFAULT_COLOR;
    decoration.sizePx = QUOTE_STRIPE_WIDTH_PX;
    decoration.leadingOffsetPx = offsetBasePx;
    style.decorations.push(decoration);
    style.firstLineMarginPx += QUOTE_MARGIN_PX;
    style.restLineMarginPx += QUOTE_MARGIN_PX;
    touched = true;
  } else if (node.tagName === 'li') {
    const decoration = new SemanticParagraphDecoration();
    decoration.kind = 'bullet';
    // BulletSpan 默认 wantColor = false：颜色 0 表示用正文色（上游 takeUnless { it == 0 }）。
    decoration.colorArgb = 0;
    decoration.sizePx = BULLET_RADIUS_PX;
    decoration.leadingOffsetPx = offsetBasePx;
    style.decorations.push(decoration);
    style.firstLineMarginPx += BULLET_MARGIN_PX;
    style.restLineMarginPx += BULLET_MARGIN_PX;
    touched = true;
  }
  // AOSP 只在 startBlockElement 里解析 text-align，也就是只有块级元素会产 AlignmentSpan。
  const styleText = node.attributes.get('style');
  if (styleText !== undefined && styleText.length > 0) {
    const align = parseTextAlign(styleText);
    if (align !== TEXT_ALIGN_UNSET) {
      style.alignment = align;
      touched = true;
    }
  }
  return touched ? style : undefined;
}

/** 判断样式是否为空（空样式不必产出区间）。 */
export function inlineStyleIsEmpty(style: SemanticInlineStyle): boolean {
  return style.colorArgb === 0 && style.backgroundArgb === 0 && !style.bold && !style.italic &&
    !style.underline && !style.strikeThrough && style.link.length === 0 &&
    style.fontSizeScale === 1 && style.fontFamily.length === 0 &&
    !style.superscript && !style.subscript;
}

/**
 * 叠加样式：外层样式为底，内层覆盖。
 *
 * 与 AOSP 的 span 叠加语义一致——同类型 span 后者覆盖前者（`ForegroundColorSpan.lastOrNull()`），
 * 字号倍数相乘（`RelativeSizeSpan.fold(1f) { scale, span -> scale * span.sizeChange }`），
 * 下划线/删除线/上下标是「有任一为真即为真」。
 */
export function mergeInlineStyle(base: SemanticInlineStyle,
  over: SemanticInlineStyle): SemanticInlineStyle {
  const merged = cloneInlineStyle(base);
  if (over.colorArgb !== 0) { merged.colorArgb = over.colorArgb; }
  if (over.backgroundArgb !== 0) { merged.backgroundArgb = over.backgroundArgb; }
  if (over.bold) { merged.bold = true; }
  if (over.italic) { merged.italic = true; }
  if (over.underline) { merged.underline = true; }
  if (over.strikeThrough) { merged.strikeThrough = true; }
  if (over.link.length > 0) { merged.link = over.link; }
  if (over.fontSizeScale !== 1) { merged.fontSizeScale = merged.fontSizeScale * over.fontSizeScale; }
  if (over.fontFamily.length > 0) { merged.fontFamily = over.fontFamily; }
  if (over.superscript) { merged.superscript = true; }
  if (over.subscript) { merged.subscript = true; }
  return merged;
}

/** 判断字符是不是 ASCII 字母（对齐 `Character.isLetter` 的常用子集，颜色值只会是 ASCII）。 */
function isAsciiLetter(c: string): boolean {
  return (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z');
}

/**
 * `XmlUtils.convertValueToInt(charSeq, -1)` 的等价实现。
 *
 * 支持可选负号、`0x`/`0X`/`#` 十六进制前缀、`0` 开头的八进制、十进制。
 * 解析失败返回 -1（调用方据此判定「不设颜色」）。
 */
function convertValueToInt(raw: string): number {
  const text = raw.trim();
  if (text.length === 0) { return -1; }
  let sign = 1;
  let index = 0;
  let base = 10;
  if (text.charAt(0) === '-') { sign = -1; index = 1; }
  if (index < text.length) {
    const first = text.charAt(index);
    if (first === '0' && index + 1 < text.length) {
      const second = text.charAt(index + 1);
      if (second === 'x' || second === 'X') { index += 2; base = 16; }
      else if (second === '#') { index += 2; base = 16; }
      else { index += 1; base = 8; }
    } else if (first === '#') {
      index += 1;
      base = 16;
    }
  }
  const digits = text.substring(index);
  if (digits.length === 0) { return -1; }
  const parsed = Number.parseInt(digits, base);
  if (!Number.isFinite(parsed)) { return -1; }
  return (parsed * sign) | 0;
}

/**
 * `Html.getHtmlColor(color)` 的等价实现（`FROM_HTML_MODE_COMPACT` 未开 CSS 颜色表）。
 *
 * 首字符是字母 → 走 `Color.parseColor`（只认 `#` 前缀与命名色，长度必须 7 或 9）；
 * 否则走 `XmlUtils.convertValueToInt`。返回 -1 表示无法识别。
 */
function parseHtmlColor(raw: string): number {
  const color = raw.trim();
  if (color.length === 0) { return -1; }
  if (isAsciiLetter(color.charAt(0))) {
    if (color.charAt(0) === '#') {
      // 不可达（首字符不是字母），保留分支便于对照上游结构。
      return -1;
    }
    const named = COLOR_NAMES.get(color.toLowerCase());
    return named === undefined ? -1 : named;
  }
  return convertValueToInt(color);
}

/**
 * 供测试直接验证颜色解析（生产路径只经 `cssInlineStyle` 调用）。
 * 返回未 `| 0xFF000000` 的原始值，与 `Html.getHtmlColor` 一致。
 */
export function parseHtmlColorForTest(raw: string): number {
  return parseHtmlColor(raw);
}

/** 取 CSS 声明里某个属性的值，未命中返回空串。 */
function cssProperty(style: string, name: string): string {
  const pattern = new RegExp('(?:\\s+|^)' + name + '\\s*:\\s*([^;]+)', 'i');
  const hit = pattern.exec(style);
  if (hit === null) { return ''; }
  const value = hit[1];
  return value === undefined ? '' : value.trim();
}

/** 把 `<span style>` / `<p style>` 上的 CSS 折成样式（只认 AOSP `startCssStyle` 的三项）。 */
function cssInlineStyle(style: string): SemanticInlineStyle {
  const result = new SemanticInlineStyle();
  if (style.length === 0) { return result; }
  const colorText = cssProperty(style, 'color');
  if (colorText.length > 0) {
    const color = parseHtmlColor(colorText);
    // 上游 `new Foreground(c | 0xFF000000)`：强制不透明。
    if (color !== -1) { result.colorArgb = (color | 0xFF000000) | 0; }
  }
  const backgroundText = cssProperty(style, 'background(?:-color)?');
  if (backgroundText.length > 0) {
    const color = parseHtmlColor(backgroundText);
    if (color !== -1) { result.backgroundArgb = (color | 0xFF000000) | 0; }
  }
  const decoration = cssProperty(style, 'text-decoration');
  if (decoration.length > 0 && decoration.toLowerCase() === 'line-through') {
    result.strikeThrough = true;
  }
  return result;
}

/** 取标签自身带来的样式，`undefined` 表示这个标签不加样式。 */
function tagInlineStyle(node: HtmlNode): SemanticInlineStyle | undefined {
  const tag = node.tagName;
  if (tag === 'b' || tag === 'strong') {
    const style = new SemanticInlineStyle();
    style.bold = true;
    return style;
  }
  if (tag === 'i' || tag === 'em' || tag === 'cite' || tag === 'dfn') {
    const style = new SemanticInlineStyle();
    style.italic = true;
    return style;
  }
  if (tag === 'u') {
    const style = new SemanticInlineStyle();
    style.underline = true;
    return style;
  }
  if (tag === 'del' || tag === 's' || tag === 'strike') {
    const style = new SemanticInlineStyle();
    style.strikeThrough = true;
    return style;
  }
  if (tag === 'sup') {
    const style = new SemanticInlineStyle();
    style.superscript = true;
    return style;
  }
  if (tag === 'sub') {
    const style = new SemanticInlineStyle();
    style.subscript = true;
    return style;
  }
  if (tag === 'big') {
    const style = new SemanticInlineStyle();
    style.fontSizeScale = BIG_SIZE_SCALE;
    return style;
  }
  if (tag === 'small') {
    const style = new SemanticInlineStyle();
    style.fontSizeScale = SMALL_SIZE_SCALE;
    return style;
  }
  if (tag.length === 2 && (tag.charAt(0) === 'h') &&
    tag.charAt(1) >= '1' && tag.charAt(1) <= '6') {
    const level = tag.charCodeAt(1) - '1'.charCodeAt(0);
    const style = new SemanticInlineStyle();
    style.fontSizeScale = HEADING_SIZES[level] ?? 1;
    style.bold = true;
    return style;
  }
  if (tag === 'tt') {
    const style = new SemanticInlineStyle();
    style.fontFamily = 'monospace';
    return style;
  }
  if (tag === 'font') {
    const style = new SemanticInlineStyle();
    let touched = false;
    const colorText = node.attributes.get('color');
    if (colorText !== undefined && colorText.length > 0) {
      const color = parseHtmlColor(colorText);
      if (color !== -1) {
        style.colorArgb = (color | 0xFF000000) | 0;
        touched = true;
      }
    }
    const face = node.attributes.get('face');
    if (face !== undefined && face.length > 0) {
      style.fontFamily = face;
      touched = true;
    }
    return touched ? style : undefined;
  }
  if (tag === 'a') {
    const href = node.attributes.get('href');
    if (href === undefined || href.length === 0) { return undefined; }
    const style = new SemanticInlineStyle();
    style.link = href;
    return style;
  }
  if (tag === 'span' || tag === 'p') {
    const styleText = node.attributes.get('style');
    if (styleText === undefined || styleText.length === 0) { return undefined; }
    const style = cssInlineStyle(styleText);
    return inlineStyleIsEmpty(style) ? undefined : style;
  }
  return undefined;
}

/**
 * 递归输出带样式标记的文本。
 *
 * 与 `HtmlSemanticText.appendNode` 的文本口径逐字符一致，唯一差别是文本节点外面
 * 多包一对 `STYLE_OPEN`/`STYLE_CLOSE` 标记（样式非空时才包）。
 */
function appendStyledNode(node: HtmlNode, out: string[], styles: SemanticInlineStyle[],
  current: SemanticInlineStyle, paraStyles: SemanticParagraphStyle[],
  currentPara: SemanticParagraphStyle | undefined): void {
  if (node.tagName === TEXT_NODE) {
    if (node.text.length > 0) {
      if (inlineStyleIsEmpty(current)) {
        out.push(node.text);
      } else {
        const index = styles.length;
        styles.push(cloneInlineStyle(current));
        out.push(STYLE_OPEN);
        out.push(String(index));
        out.push(STYLE_SEP);
        out.push(node.text);
        out.push(STYLE_CLOSE);
      }
    }
    return;
  }
  if (SKIP_TAGS.indexOf(node.tagName) >= 0) { return; }
  if (node.tagName === 'br') {
    out.push('\n');
    return;
  }
  if (node.tagName === 'img') {
    out.push(IMAGE_REPLACEMENT);
    return;
  }
  const added = tagInlineStyle(node);
  const next = added === undefined ? current : mergeInlineStyle(current, added);
  const isBlock = BLOCK_TAGS.indexOf(node.tagName) >= 0;
  // 段落级贡献：块级元素自身可能是 <blockquote> / <li>，也可能带 style="text-align:..."。
  const paraAdded = isBlock
    ? tagParagraphStyle(node, currentPara === undefined ? 0 : currentPara.firstLineMarginPx)
    : undefined;
  let nextPara = currentPara;
  let openedPara = -1;
  if (paraAdded !== undefined) {
    nextPara = currentPara === undefined ? paraAdded : mergeParagraphStyle(currentPara, paraAdded);
    openedPara = paraStyles.length;
    paraStyles.push(nextPara);
    out.push(PARA_OPEN);
    out.push(String(openedPara));
    out.push(PARA_SEP);
  }
  for (let index = 0; index < node.children.length; index++) {
    const child = node.children[index];
    if (child === undefined) { continue; }
    appendStyledNode(child, out, styles, next, paraStyles, nextPara);
  }
  if (isBlock) {
    out.push('\n\n');
  }
  // 对齐 AOSP `endBlockElement`：先 `appendNewlines` 再 `end(text, class, span)`，
  // 所以关标记落在块后换行之后，空段落也能被这段 span 覆盖到。
  if (openedPara >= 0) {
    out.push(PARA_CLOSE);
  }
}

/**
 * 把一段 HTML 转成「语义文本 + 行内样式区间」。
 *
 * 文本与 `htmlToSemanticTextWithLinks(html).text` 逐字符相同；样式区间用纯文本下标表示，
 * 相邻且样式完全相同的区间会合并成一段（减少 part 碎片，视觉等价）。
 */
export function htmlToSemanticStyled(html: string): SemanticTextWithStyles {
  const result = new SemanticTextWithStyles();
  if (html.length === 0) { return result; }
  let body: HtmlNode;
  try {
    body = parseBodyFragment(html);
  } catch (_) {
    return result;
  }
  const out: string[] = [];
  const styles: SemanticInlineStyle[] = [];
  const paraStyles: SemanticParagraphStyle[] = [];
  const empty = new SemanticInlineStyle();
  for (let index = 0; index < body.children.length; index++) {
    const child = body.children[index];
    if (child === undefined) { continue; }
    appendStyledNode(child, out, styles, empty, paraStyles, undefined);
  }
  const marked = out.join('');
  let plain = '';
  let openIndex = -1;
  let openStart = 0;
  let paraOpenIndex = -1;
  let paraOpenStart = 0;
  let indexBuffer = '';
  // 0 = 不读下标，1 = 正在读行内样式下标，2 = 正在读段落样式下标。
  let readingIndex = 0;
  const spans: SemanticStyleSpan[] = [];
  const paraSpans: SemanticParagraphSpan[] = [];
  for (let index = 0; index < marked.length; index++) {
    const current = marked.charAt(index);
    if (current === STYLE_OPEN) {
      openIndex = -1;
      indexBuffer = '';
      readingIndex = 1;
      continue;
    }
    if (current === PARA_OPEN) {
      paraOpenIndex = -1;
      indexBuffer = '';
      readingIndex = 2;
      continue;
    }
    if (current === STYLE_SEP) {
      const parsed = Number.parseInt(indexBuffer, 10);
      openIndex = Number.isFinite(parsed) ? parsed : -1;
      openStart = plain.length;
      indexBuffer = '';
      readingIndex = 0;
      continue;
    }
    if (current === PARA_SEP) {
      const parsed = Number.parseInt(indexBuffer, 10);
      paraOpenIndex = Number.isFinite(parsed) ? parsed : -1;
      paraOpenStart = plain.length;
      indexBuffer = '';
      readingIndex = 0;
      continue;
    }
    if (current === STYLE_CLOSE) {
      if (openIndex >= 0 && plain.length > openStart) {
        const style = styles[openIndex];
        if (style !== undefined) {
          const span = new SemanticStyleSpan();
          span.start = openStart;
          span.end = plain.length;
          span.style = cloneInlineStyle(style);
          spans.push(span);
        }
      }
      openIndex = -1;
      readingIndex = 0;
      continue;
    }
    if (current === PARA_CLOSE) {
      if (paraOpenIndex >= 0 && plain.length > paraOpenStart) {
        const paraStyle = paraStyles[paraOpenIndex];
        if (paraStyle !== undefined) {
          const paraSpan = new SemanticParagraphSpan();
          paraSpan.start = paraOpenStart;
          paraSpan.end = plain.length;
          paraSpan.style = cloneParagraphStyle(paraStyle);
          paraSpans.push(paraSpan);
        }
      }
      paraOpenIndex = -1;
      readingIndex = 0;
      continue;
    }
    if (readingIndex !== 0) {
      indexBuffer += current;
      continue;
    }
    plain += current;
  }
  result.text = plain;
  result.styles = mergeAdjacentStyleSpans(spans);
  result.paragraphs = paraSpans;
  return result;
}

/** 合并「首尾相接且样式完全相同」的相邻区间。 */
function mergeAdjacentStyleSpans(spans: SemanticStyleSpan[]): SemanticStyleSpan[] {
  if (spans.length <= 1) { return spans; }
  const sorted = spans.slice().sort((a: SemanticStyleSpan, b: SemanticStyleSpan) => a.start - b.start);
  const merged: SemanticStyleSpan[] = [];
  for (let index = 0; index < sorted.length; index++) {
    const item = sorted[index];
    if (item === undefined) { continue; }
    const last = merged.length > 0 ? merged[merged.length - 1] : undefined;
    if (last !== undefined && last.end === item.start && inlineStyleEquals(last.style, item.style)) {
      last.end = item.end;
    } else {
      merged.push(item);
    }
  }
  return merged;
}

/** 逐字段比较两份样式。 */
export function inlineStyleEquals(a: SemanticInlineStyle, b: SemanticInlineStyle): boolean {
  return a.colorArgb === b.colorArgb && a.backgroundArgb === b.backgroundArgb &&
    a.bold === b.bold && a.italic === b.italic && a.underline === b.underline &&
    a.strikeThrough === b.strikeThrough && a.link === b.link &&
    a.fontSizeScale === b.fontSizeScale && a.fontFamily === b.fontFamily &&
    a.superscript === b.superscript && a.subscript === b.subscript;
}
