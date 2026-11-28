import { describe, it, expect } from '@ohos/hypium';
import {
  htmlToSemanticStyled, SemanticInlineStyle, SemanticStyleSpan, SemanticTextWithStyles,
  emptyInlineStyle, cloneInlineStyle, inlineStyleEquals, inlineStyleIsEmpty, mergeInlineStyle,
  parseHtmlColorForTest
} from '../../../main/ets/lib/HtmlStyledText';
import { htmlToSemanticTextWithLinks, SemanticTextWithLinks } from '../../../main/ets/lib/HtmlSemanticText';

/**
 * `HtmlStyledText` 的两类断言：
 * ① **文本一致性** —— 与 `HtmlSemanticText.htmlToSemanticTextWithLinks` 逐字符相同。
 *    这是硬约束：样式层不能改变段落切分与空行位置，否则排版会跟着变。
 * ② **样式正确性** —— 逐标签对照 AOSP `Html.HtmlToSpannedConverter` 的 span 产出。
 */

/** 取纯文本下标 [start, end) 区间上的样式，未覆盖返回空样式。 */
function styleAt(result: SemanticTextWithStyles, index: number): SemanticInlineStyle {
  for (let cursor = 0; cursor < result.styles.length; cursor++) {
    const span = result.styles[cursor];
    if (span === undefined) { continue; }
    if (index >= span.start && index < span.end) { return span.style; }
  }
  return emptyInlineStyle();
}

/** 找出文字片段第一次出现的下标。 */
function indexOfText(result: SemanticTextWithStyles, text: string): number {
  return result.text.indexOf(text);
}

/** 断言文本与 `HtmlSemanticText` 一致。 */
function assertTextParity(html: string): void {
  const styled = htmlToSemanticStyled(html);
  const plain: SemanticTextWithLinks = htmlToSemanticTextWithLinks(html);
  expect(styled.text).assertEqual(plain.text);
}

export default function htmlStyledTextTest(): void {
  describe('HtmlStyledText', () => {
    /**
     * 文本一致性：覆盖块级、行内、图片、实体、嵌套、空串六类输入。
     */
    it('text_matchesPlainSemanticText', 0, () => {
      assertTextParity('');
      assertTextParity('<p>一段文字</p>');
      assertTextParity('<p>第一段</p><p>第二段</p>');
      assertTextParity('<div>外层<div>内层</div>尾巴</div>');
      assertTextParity('<b>粗</b><i>斜</i><u>下划线</u>普通');
      assertTextParity('<h1>标题一</h1><h3>标题三</h3>');
      assertTextParity('<ul><li>条目一</li><li>条目二</li></ul>');
      assertTextParity('<blockquote>引用</blockquote>');
      assertTextParity('前<br>后');
      assertTextParity('<p>图<img src="a.png">文</p>');
      assertTextParity('<script>丢弃</script><style>丢弃</style>正文');
      assertTextParity('<p>&nbsp;&amp;&lt;&gt;</p>');
      assertTextParity('<a href="http://x">链接</a>后面');
      assertTextParity('<span style="color:#ff0000">红</span>');
      assertTextParity('<b><i>粗斜</i>粗</b>普通');
    });

    /**
     * `<b>` / `<strong>` → 加粗；`<i>` / `<em>` / `<cite>` / `<dfn>` → 斜体。
     */
    it('boldAndItalic', 0, () => {
      const bold = htmlToSemanticStyled('<b>粗</b>');
      const boldStyle = styleAt(bold, 0);
      expect(boldStyle.bold).assertTrue();
      expect(boldStyle.italic).assertFalse();

      const strong = htmlToSemanticStyled('<strong>粗</strong>');
      expect(styleAt(strong, 0).bold).assertTrue();

      const italic = htmlToSemanticStyled('<i>斜</i>');
      expect(styleAt(italic, 0).italic).assertTrue();

      const em = htmlToSemanticStyled('<em>斜</em>');
      expect(styleAt(em, 0).italic).assertTrue();

      const cite = htmlToSemanticStyled('<cite>斜</cite>');
      expect(styleAt(cite, 0).italic).assertTrue();

      const dfn = htmlToSemanticStyled('<dfn>斜</dfn>');
      expect(styleAt(dfn, 0).italic).assertTrue();
    });

    /**
     * `<u>` → 下划线；`<del>` / `<s>` / `<strike>` → 删除线。
     */
    it('underlineAndStrike', 0, () => {
      const underline = htmlToSemanticStyled('<u>线</u>');
      expect(styleAt(underline, 0).underline).assertTrue();
      expect(styleAt(underline, 0).strikeThrough).assertFalse();

      const del = htmlToSemanticStyled('<del>删</del>');
      expect(styleAt(del, 0).strikeThrough).assertTrue();

      const s = htmlToSemanticStyled('<s>删</s>');
      expect(styleAt(s, 0).strikeThrough).assertTrue();

      const strike = htmlToSemanticStyled('<strike>删</strike>');
      expect(styleAt(strike, 0).strikeThrough).assertTrue();
    });

    /**
     * `<sup>` / `<sub>` → 上下标。
     */
    it('superscriptAndSubscript', 0, () => {
      const sup = htmlToSemanticStyled('<sup>上</sup>');
      expect(styleAt(sup, 0).superscript).assertTrue();
      expect(styleAt(sup, 0).subscript).assertFalse();

      const sub = htmlToSemanticStyled('<sub>下</sub>');
      expect(styleAt(sub, 0).subscript).assertTrue();
      expect(styleAt(sub, 0).superscript).assertFalse();
    });

    /**
     * `<big>` 1.25、`<small>` 0.8、`<h1>`..`<h6>` 依次 1.5/1.4/1.3/1.2/1.1/1.0 且加粗。
     */
    it('fontSizeScale', 0, () => {
      const big = htmlToSemanticStyled('<big>大</big>');
      expect(Math.abs(styleAt(big, 0).fontSizeScale - 1.25) < 0.0001).assertTrue();

      const small = htmlToSemanticStyled('<small>小</small>');
      expect(Math.abs(styleAt(small, 0).fontSizeScale - 0.8) < 0.0001).assertTrue();

      const expected: number[] = [1.5, 1.4, 1.3, 1.2, 1.1, 1.0];
      for (let level = 1; level <= 6; level++) {
        const result = htmlToSemanticStyled(`<h${level}>标题</h${level}>`);
        const style = styleAt(result, indexOfText(result, '标题'));
        expect(Math.abs(style.fontSizeScale - expected[level - 1]) < 0.0001).assertTrue();
        expect(style.bold).assertTrue();
      }
    });

    /**
     * `<tt>` → `monospace`；`<font face>` → 字体族。
     */
    it('fontFamily', 0, () => {
      const tt = htmlToSemanticStyled('<tt>等宽</tt>');
      expect(styleAt(tt, 0).fontFamily).assertEqual('monospace');

      const font = htmlToSemanticStyled('<font face="楷体">字</font>');
      expect(styleAt(font, 0).fontFamily).assertEqual('楷体');
    });

    /**
     * `<span style>` 只认 `color` / `background(-color)` / `text-decoration: line-through`。
     *
     * `#ff0000` 首字符不是字母，走 `XmlUtils.convertValueToInt` 得 `0xff0000`，
     * 再 `| 0xFF000000` 得 `0xFFFF0000`。
     */
    it('cssStyleColors', 0, () => {
      const red = htmlToSemanticStyled('<span style="color:#ff0000">红</span>');
      expect(styleAt(red, 0).colorArgb).assertEqual(0xFFFF0000 | 0);

      const bg = htmlToSemanticStyled('<span style="background-color:#00ff00">绿底</span>');
      expect(styleAt(bg, 0).backgroundArgb).assertEqual(0xFF00FF00 | 0);

      const bgShort = htmlToSemanticStyled('<span style="background:#0000ff">蓝底</span>');
      expect(styleAt(bgShort, 0).backgroundArgb).assertEqual(0xFF0000FF | 0);

      const lineThrough = htmlToSemanticStyled('<span style="text-decoration:line-through">删</span>');
      expect(styleAt(lineThrough, 0).strikeThrough).assertTrue();

      // AOSP 的 startCssStyle 不认 underline，这里同样不认。
      const lineUnderline = htmlToSemanticStyled('<span style="text-decoration:underline">下</span>');
      expect(styleAt(lineUnderline, 0).underline).assertFalse();
    });

    /**
     * AOSP `fromHtml` 不解析 `font-weight` / `font-style` / `font-size`，这里同样不认。
     */
    it('cssStyleIgnoresUnsupportedProperties', 0, () => {
      const bold = htmlToSemanticStyled('<span style="font-weight:bold">不该粗</span>');
      expect(styleAt(bold, 0).bold).assertFalse();

      const italic = htmlToSemanticStyled('<span style="font-style:italic">不该斜</span>');
      expect(styleAt(italic, 0).italic).assertFalse();

      const size = htmlToSemanticStyled('<span style="font-size:20px">不该变</span>');
      expect(Math.abs(styleAt(size, 0).fontSizeScale - 1) < 0.0001).assertTrue();
    });

    /**
     * `<p style="color:...">` 也走 `startCssStyle`（AOSP `handleStartTag` 里 p 同时调
     * `startBlockElement` 与 `startCssStyle`），所以整段文字带颜色。
     */
    it('paragraphCssStyle', 0, () => {
      const result = htmlToSemanticStyled('<p style="color:#0000ff">整段蓝</p>');
      const style = styleAt(result, indexOfText(result, '整段蓝'));
      expect(style.colorArgb).assertEqual(0xFF0000FF | 0);
    });

    /**
     * `<a href>` → 链接；没有 href 的 `<a>` 不产生链接。
     */
    it('link', 0, () => {
      const linked = htmlToSemanticStyled('<a href="http://a/b">链接</a>');
      expect(styleAt(linked, indexOfText(linked, '链接')).link).assertEqual('http://a/b');

      const noHref = htmlToSemanticStyled('<a>无链接</a>');
      expect(styleAt(noHref, indexOfText(noHref, '无链接')).link).assertEqual('');
    });

    /**
     * 嵌套样式叠加：`<b><i>x</i></b>` 的文字同时带加粗与斜体，
     * 且外层兄弟文字只带加粗（不会因为内层而外溢）。
     */
    it('nestedStyleMerge', 0, () => {
      const result = htmlToSemanticStyled('<b>甲<i>乙</i>丙</b>丁');
      const first = styleAt(result, indexOfText(result, '甲'));
      expect(first.bold).assertTrue();
      expect(first.italic).assertFalse();

      const second = styleAt(result, indexOfText(result, '乙'));
      expect(second.bold).assertTrue();
      expect(second.italic).assertTrue();

      const third = styleAt(result, indexOfText(result, '丙'));
      expect(third.bold).assertTrue();
      expect(third.italic).assertFalse();

      const fourth = styleAt(result, indexOfText(result, '丁'));
      expect(fourth.bold).assertFalse();
      expect(fourth.italic).assertFalse();
    });

    /**
     * 字号倍数相乘（对齐 `RelativeSizeSpan` 的 `fold { scale * sizeChange }`）。
     */
    it('nestedFontSizeScaleMultiplies', 0, () => {
      const result = htmlToSemanticStyled('<big><big>更大</big></big>');
      const style = styleAt(result, indexOfText(result, '更大'));
      expect(Math.abs(style.fontSizeScale - 1.5625) < 0.0001).assertTrue();
    });

    /**
     * 纯文本不含样式时不产出任何区间（避免给每段正文都挂一条空区间）。
     */
    it('plainTextHasNoStyleSpan', 0, () => {
      const result = htmlToSemanticStyled('<p>没有任何样式</p>');
      expect(result.styles.length).assertEqual(0);
    });

    /**
     * 区间不重叠且按 start 升序，覆盖的字符数不超过文本长度。
     */
    it('styleSpansAreOrderedAndDisjoint', 0, () => {
      const result = htmlToSemanticStyled(
        '<p><b>甲</b><i>乙</i><span style="color:#ff0000">丙</span>丁</p>');
      let previousEnd = 0;
      for (let index = 0; index < result.styles.length; index++) {
        const span = result.styles[index];
        expect(span.start >= previousEnd).assertTrue();
        expect(span.end > span.start).assertTrue();
        expect(span.end <= result.text.length).assertTrue();
        previousEnd = span.end;
      }
    });

    /**
     * 工具函数：空判定、复制独立性、叠加规则。
     */
    it('styleHelpers', 0, () => {
      const empty = emptyInlineStyle();
      expect(inlineStyleIsEmpty(empty)).assertTrue();

      const bold = new SemanticInlineStyle();
      bold.bold = true;
      expect(inlineStyleIsEmpty(bold)).assertFalse();

      const copy = cloneInlineStyle(bold);
      copy.italic = true;
      expect(bold.italic).assertFalse();
      expect(copy.italic).assertTrue();

      const merged = mergeInlineStyle(bold, copy);
      expect(merged.bold).assertTrue();
      expect(merged.italic).assertTrue();

      expect(inlineStyleEquals(bold, cloneInlineStyle(bold))).assertTrue();
      expect(inlineStyleEquals(bold, copy)).assertFalse();
    });

    /**
     * 颜色解析：十六进制、命名色、非法值三种。
     */
    it('colorParsing', 0, () => {
      expect(parseHtmlColorForTest('#ff0000')).assertEqual(0xFF0000);
      expect(parseHtmlColorForTest('0xff00ff')).assertEqual(0xFF00FF);
      // ARGB 在本地用无符号 number 承载（画布侧 readerCanvasColor 会 >>> 0），
      // 对应上游 Color.RED 的 int32 -65536 的同一批位。
      expect(parseHtmlColorForTest('red')).assertEqual(0xFFFF0000);
      expect(parseHtmlColorForTest('notacolor')).assertEqual(-1);
    });

    /**
     * 无样式的标签不改变文本（`<div>` / `<p>` 的换行仍是两个 `\n`）。
     */
    it('blockSeparatorsUnchanged', 0, () => {
      const result = htmlToSemanticStyled('<p>甲</p><p>乙</p>');
      expect(result.text).assertEqual('甲\n\n乙\n\n');
    });

    /**
     * 空样式对象与 `undefined` 分支：`<font>` 无 color/face 时不产生样式。
     */
    it('emptyFontProducesNoStyle', 0, () => {
      const result = htmlToSemanticStyled('<font>无属性</font>');
      expect(result.styles.length).assertEqual(0);
      expect(styleAt(result, indexOfText(result, '无属性')).colorArgb).assertEqual(0);
    });
  });
}
