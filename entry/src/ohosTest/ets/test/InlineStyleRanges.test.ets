/**
 * `inlineStyleToCanvasRange` 的映射用例。
 *
 * 被测算的是上游 `ReaderChapterBlockMeasurer.kt:737-746`
 * `ReaderTextStyle.merge(override: ReaderInlineSourceStyle)` 的本地等价物：
 * HTML 行内样式怎么折成画布 `ReaderCanvasStyleRange`。
 */
import { describe, expect, it } from '@ohos/hypium';
import { emptyInlineStyle, SemanticInlineStyle } from '../../../main/ets/lib/HtmlStyledText';
import { inlineStyleToCanvasRange } from '../../../main/ets/lib/InlineStyleRanges';
import { ReaderCanvasStyleRange } from '../../../main/ets/reader/ReaderCanvasSurface';

const BASE_FONT_PX: number = 88;
const BODY_COLOR: number = 0xFFE5E6EB;

function styled(): SemanticInlineStyle {
  const style: SemanticInlineStyle = emptyInlineStyle();
  return style;
}

export default function inlineStyleRangesTest(): void {
  describe('InlineStyleRanges', () => {
    it('keepsStartAndEndPositions', 0, () => {
      const range: ReaderCanvasStyleRange =
        inlineStyleToCanvasRange(styled(), 12, 34, BASE_FONT_PX, BODY_COLOR);
      expect(range.start).assertEqual(12);
      expect(range.end).assertEqual(34);
    });

    it('emptyStyleOnlyCarriesBodyColorFallback', 0, () => {
      const range: ReaderCanvasStyleRange =
        inlineStyleToCanvasRange(styled(), 0, 5, BASE_FONT_PX, BODY_COLOR);
      // 没有行内字色 → 文字色不覆盖（0），线色兜到正文色。
      expect(range.textColorArgb).assertEqual(0);
      expect(range.backgroundArgb).assertEqual(0);
      expect(range.fontWeightValue).assertEqual(0);
      expect(range.italicOverride).assertEqual(0);
      expect(range.decoration).assertEqual(0);
      expect(range.decorationArgb).assertEqual(BODY_COLOR);
      expect(range.fontSizeOffsetPx).assertEqual(0);
      expect(range.baselineShiftPx).assertEqual(0);
    });

    it('mapsBoldToFontWeight700', 0, () => {
      const style: SemanticInlineStyle = styled();
      style.bold = true;
      const range: ReaderCanvasStyleRange =
        inlineStyleToCanvasRange(style, 0, 1, BASE_FONT_PX, BODY_COLOR);
      expect(range.fontWeightValue).assertEqual(700);
    });

    it('mapsItalicToItalicOverride', 0, () => {
      const style: SemanticInlineStyle = styled();
      style.italic = true;
      const range: ReaderCanvasStyleRange =
        inlineStyleToCanvasRange(style, 0, 1, BASE_FONT_PX, BODY_COLOR);
      expect(range.italicOverride).assertEqual(1);
    });

    it('mapsUnderlineToSolidDecoration', 0, () => {
      const style: SemanticInlineStyle = styled();
      style.underline = true;
      const range: ReaderCanvasStyleRange =
        inlineStyleToCanvasRange(style, 0, 1, BASE_FONT_PX, BODY_COLOR);
      expect(range.decoration).assertEqual(1);
    });

    it('mapsStrikeThroughToDecoration6', 0, () => {
      const style: SemanticInlineStyle = styled();
      style.strikeThrough = true;
      const range: ReaderCanvasStyleRange =
        inlineStyleToCanvasRange(style, 0, 1, BASE_FONT_PX, BODY_COLOR);
      expect(range.decoration).assertEqual(6);
    });

    it('strikeThroughWinsWhenBothPresent', 0, () => {
      // 本地画布只有单一 decoration 槽位，两者同时命中时删除线优先。
      const style: SemanticInlineStyle = styled();
      style.underline = true;
      style.strikeThrough = true;
      const range: ReaderCanvasStyleRange =
        inlineStyleToCanvasRange(style, 0, 1, BASE_FONT_PX, BODY_COLOR);
      expect(range.decoration).assertEqual(6);
    });

    it('lineColorFollowsInlineTextColor', 0, () => {
      const style: SemanticInlineStyle = styled();
      style.colorArgb = 0xFFFF00FF;
      style.underline = true;
      const range: ReaderCanvasStyleRange =
        inlineStyleToCanvasRange(style, 0, 1, BASE_FONT_PX, BODY_COLOR);
      expect(range.textColorArgb).assertEqual(0xFFFF00FF);
      // 线色优先取行内字色，不落到正文色。
      expect(range.decorationArgb).assertEqual(0xFFFF00FF);
    });

    it('mapsBackgroundColor', 0, () => {
      const style: SemanticInlineStyle = styled();
      style.backgroundArgb = 0xFFFFFF00;
      const range: ReaderCanvasStyleRange =
        inlineStyleToCanvasRange(style, 0, 1, BASE_FONT_PX, BODY_COLOR);
      expect(range.backgroundArgb).assertEqual(0xFFFFFF00);
    });

    it('mapsFontFamily', 0, () => {
      const style: SemanticInlineStyle = styled();
      style.fontFamily = 'monospace';
      const range: ReaderCanvasStyleRange =
        inlineStyleToCanvasRange(style, 0, 1, BASE_FONT_PX, BODY_COLOR);
      expect(range.fontFamilies.length).assertEqual(1);
      expect(range.fontFamilies[0]).assertEqual('monospace');
    });

    it('emptyFontFamilyLeavesFamiliesUntouched', 0, () => {
      const range: ReaderCanvasStyleRange =
        inlineStyleToCanvasRange(styled(), 0, 1, BASE_FONT_PX, BODY_COLOR);
      expect(range.fontFamilies.length).assertEqual(0);
    });

    it('mapsFontSizeScaleToPixelOffset', 0, () => {
      const style: SemanticInlineStyle = styled();
      style.fontSizeScale = 1.5;
      const range: ReaderCanvasStyleRange =
        inlineStyleToCanvasRange(style, 0, 1, BASE_FONT_PX, BODY_COLOR);
      // 88 * (1.5 - 1) = 44
      expect(range.fontSizeOffsetPx).assertEqual(44);
    });

    it('smallFontSizeScaleGivesNegativeOffset', 0, () => {
      const style: SemanticInlineStyle = styled();
      style.fontSizeScale = 0.8;
      const range: ReaderCanvasStyleRange =
        inlineStyleToCanvasRange(style, 0, 1, BASE_FONT_PX, BODY_COLOR);
      // 88 * (0.8 - 1) = -17.6 → -18
      expect(range.fontSizeOffsetPx).assertEqual(-18);
    });

    it('superscriptShiftsBaselineUpByHalfFont', 0, () => {
      const style: SemanticInlineStyle = styled();
      style.superscript = true;
      const range: ReaderCanvasStyleRange =
        inlineStyleToCanvasRange(style, 0, 1, BASE_FONT_PX, BODY_COLOR);
      expect(range.baselineShiftPx).assertEqual(-BASE_FONT_PX / 2);
    });

    it('subscriptShiftsBaselineDownByHalfFont', 0, () => {
      const style: SemanticInlineStyle = styled();
      style.subscript = true;
      const range: ReaderCanvasStyleRange =
        inlineStyleToCanvasRange(style, 0, 1, BASE_FONT_PX, BODY_COLOR);
      expect(range.baselineShiftPx).assertEqual(BASE_FONT_PX / 2);
    });

    it('superAndSubscriptCancelOut', 0, () => {
      // 上游是两段直接相加（ReaderChapterBlockMeasurer.kt:385-386）。
      const style: SemanticInlineStyle = styled();
      style.superscript = true;
      style.subscript = true;
      const range: ReaderCanvasStyleRange =
        inlineStyleToCanvasRange(style, 0, 1, BASE_FONT_PX, BODY_COLOR);
      expect(range.baselineShiftPx).assertEqual(0);
    });
  });
}
