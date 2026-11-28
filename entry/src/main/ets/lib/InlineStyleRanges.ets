/**
 * HTML 行内样式 → 画布样式区间的纯函数映射。
 *
 * 上游 `ReaderChapterBlockMeasurer.kt:737-746` 的 `ReaderTextStyle.merge(override: ReaderInlineSourceStyle)`
 * 逐字段决定行内样式怎么叠到正文样式上：
 *
 * ```
 * copy(colorArgb = override.colorArgb ?: colorArgb,
 *      backgroundArgb = override.backgroundArgb ?: backgroundArgb,
 *      fontWeight = override.fontWeight ?: fontWeight,
 *      italic = override.italic ?: italic,
 *      fontSizePx = fontSizePx * override.fontSizeScale,
 *      fontFamily = override.fontFamily ?: fontFamily,
 *      strikeThrough = override.strikeThrough || strikeThrough,
 *      nativeUnderline = override.underline || nativeUnderline)
 * ```
 *
 * 本地画布用 `ReaderCanvasStyleRange` 承载同一批字段（0 / 空串表示「不覆盖」），
 * 这里只做一次映射，供 `ReaderPage.buildInlineStyleRanges()` 调用；抽成独立函数是为了能单测，
 * 不必起整页排版。
 */
import { ReaderCanvasStyleRange } from '../reader/ReaderCanvasSurface';
import { SemanticInlineStyle } from './HtmlStyledText';

/**
 * 把一条行内样式折成画布样式区间。
 *
 * @param style 上游 `ReaderInlineSourceStyle` 的本地等价物
 * @param startPosition 区间起点（渲染坐标，与 `LocalReaderLineItem.startPosition` 同口径）
 * @param endPosition 区间终点（不含）
 * @param baseFontSizePx 正文基准字号（px）；字号倍率与上下标位移都按它换算
 * @param fallbackTextColorArgb 正文色（ARGB）；线色兜底用
 */
export function inlineStyleToCanvasRange(style: SemanticInlineStyle, startPosition: number,
  endPosition: number, baseFontSizePx: number, fallbackTextColorArgb: number): ReaderCanvasStyleRange {
  const range = new ReaderCanvasStyleRange();
  range.start = startPosition;
  range.end = endPosition;
  range.textColorArgb = style.colorArgb;
  range.backgroundArgb = style.backgroundArgb;
  // 上游 `<b>` / `<strong>` 在 styleAt 里落到 fontWeight = 700（AndroidReaderHtmlSourceResolver.kt）。
  range.fontWeightValue = style.bold ? 700 : 0;
  range.italicOverride = style.italic ? 1 : 0;
  // 下划线与删除线在上游是两个独立布尔（nativeUnderline / strikeThrough 各一槽）；
  // 本地画布只有单一 decoration 槽位，同时命中时删除线优先。
  range.decoration = style.strikeThrough ? 6 : (style.underline ? 1 : 0);
  // 线色兜底：上游 `underlineColor ?: textColor ?: ReadBookConfig.textColor`
  // （`LegacyReaderStyleRangeMapper.kt:337-340`）。HTML 行内样式没有独立线色，
  // 只有行内字色可用，最终兜到正文色；写 0 会让线以全透明画出来（看不见）。
  range.decorationArgb = style.colorArgb !== 0 ? style.colorArgb : fallbackTextColorArgb;
  if (style.fontFamily.length > 0) {
    range.fontFamilies = [style.fontFamily];
  }
  // 字号倍率折算成偏移量：上游是 fontSizePx * override.fontSizeScale。
  if (style.fontSizeScale !== 1) {
    range.fontSizeOffsetPx = Math.round(baseFontSizePx * (style.fontSizeScale - 1));
  }
  // 上下标只位移基线、字号不变（ReaderChapterBlockMeasurer.kt:385-386）；
  // 两者同时命中时相互抵消，因为上游是两段直接相加。
  if (style.superscript || style.subscript) {
    const half = baseFontSizePx / 2;
    range.baselineShiftPx = (style.superscript ? -half : 0) + (style.subscript ? half : 0);
  }
  return range;
}
