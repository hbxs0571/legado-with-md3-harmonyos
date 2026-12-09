import { describe, it, expect } from '@ohos/hypium';
import {
  htmlToSemanticStyled, SemanticParagraphSpan, SemanticParagraphStyle, SemanticTextWithStyles,
  TEXT_ALIGN_CENTER, TEXT_ALIGN_END, TEXT_ALIGN_START, TEXT_ALIGN_UNSET, QUOTE_MARGIN_PX, BULLET_MARGIN_PX,
  QUOTE_DEFAULT_COLOR, QUOTE_STRIPE_WIDTH_PX, BULLET_RADIUS_PX
} from '../../../main/ets/lib/HtmlStyledText';
import {
  LocalSemanticDocument, LocalTextSemantics, LocalSemanticParagraph
} from '../../../main/ets/data/model/LocalTextSemantics';
import { htmlToSemanticTextWithLinks, SemanticTextWithLinks } from '../../../main/ets/lib/HtmlSemanticText';

/**
 * 段落级富文本（对齐 AOSP `Html.HtmlToSpannedConverter` 的三类段落 span）：
 * - `<blockquote>` → `QuoteSpan`（`stripeWidth=2`、`gap=2`、`color=0xff0000ff`、`getLeadingMargin` 恒 4）；
 * - `<li>` → `BulletSpan`（`radius=4`、`gap=2`、`color=0` 表示用正文色、`getLeadingMargin` 恒 10）；
 * - 块级 `style="text-align:start|center|end"` → `AlignmentSpan`。
 *
 * 另断言「段落级信息不改变纯文本」——这是硬约束，改了切段就跟着改排版。
 */

/** 取覆盖下标 index 的段落样式；未覆盖返回空样式（避免非空断言，ArkTS 不支持 `!`）。 */
function paragraphStyleAt(result: SemanticTextWithStyles, index: number): SemanticParagraphStyle {
  for (let cursor = 0; cursor < result.paragraphs.length; cursor++) {
    const span: SemanticParagraphSpan | undefined = result.paragraphs[cursor];
    if (span === undefined) { continue; }
    if (index >= span.start && index < span.end) { return span.style; }
  }
  return new SemanticParagraphStyle();
}

/** 把一段 HTML 包成单行 `<usehtml>` 块喂给语义解析（上游同样按单行判首尾）。 */
function parseRich(html: string): LocalSemanticDocument {
  return LocalTextSemantics.parse(`<usehtml>${html}</usehtml>`, '　　', true);
}

/** 取第一个有正文的段落；没有则返回一个空白段落（避免非空断言）。 */
function firstParagraph(document: LocalSemanticDocument): LocalSemanticParagraph {
  for (let index = 0; index < document.paragraphs.length; index++) {
    const paragraph: LocalSemanticParagraph | undefined = document.paragraphs[index];
    if (paragraph === undefined) { continue; }
    if (paragraph.parts.length > 0) { return paragraph; }
  }
  return { parts: [], startPosition: 0, endPosition: 0, pageBreak: false, richHtml: false };
}

export default function htmlParagraphStyleTest(): void {
  describe('HtmlParagraphStyle', () => {
    /**
     * `<blockquote>` 产出 quote 装饰，margin 恒 4（`QuoteSpan.getLeadingMargin` 不看 first）。
     */
    it('blockquoteProducesQuoteDecoration', 0, () => {
      const result = htmlToSemanticStyled('<blockquote>引文</blockquote>');
      const style = paragraphStyleAt(result, result.text.indexOf('引文'));
      expect(style.decorations.length).assertEqual(1);
      const decoration = style.decorations[0];
      expect(decoration !== undefined).assertTrue();
      if (decoration === undefined) { return; }
      expect(decoration.kind).assertEqual('quote');
      expect(decoration.colorArgb).assertEqual(QUOTE_DEFAULT_COLOR);
      expect(decoration.sizePx).assertEqual(QUOTE_STRIPE_WIDTH_PX);
      expect(decoration.leadingOffsetPx).assertEqual(0);
      expect(style.firstLineMarginPx).assertEqual(QUOTE_MARGIN_PX);
      expect(style.restLineMarginPx).assertEqual(QUOTE_MARGIN_PX);
    });

    /**
     * `<li>` 产出 bullet 装饰，颜色 0 表示回落正文色（`BulletSpan` 默认 wantColor=false）。
     */
    it('listItemProducesBulletDecoration', 0, () => {
      const result = htmlToSemanticStyled('<ul><li>条目</li></ul>');
      const style = paragraphStyleAt(result, result.text.indexOf('条目'));
      expect(style.decorations.length).assertEqual(1);
      const decoration = style.decorations[0];
      expect(decoration !== undefined).assertTrue();
      if (decoration === undefined) { return; }
      expect(decoration.kind).assertEqual('bullet');
      // BulletSpan 默认 wantColor = false，颜色 0 由绘制期回落正文色。
      expect(decoration.colorArgb).assertEqual(0);
      expect(decoration.sizePx).assertEqual(BULLET_RADIUS_PX);
      expect(style.firstLineMarginPx).assertEqual(BULLET_MARGIN_PX);
      expect(style.restLineMarginPx).assertEqual(BULLET_MARGIN_PX);
    });

    /**
     * 嵌套 `<blockquote>`：margin 累加（同一批 span 求和），`leadingOffsetPx` 也累加
     * （上游 `leadingOffset += span.getLeadingMargin(true)` 在 when 之外每轮执行）。
     */
    it('nestedBlockquoteAccumulatesMarginAndOffset', 0, () => {
      const result = htmlToSemanticStyled('<blockquote><blockquote>双层</blockquote></blockquote>');
      const style = paragraphStyleAt(result, result.text.indexOf('双层'));
      expect(style.decorations.length).assertEqual(2);
      expect(style.firstLineMarginPx).assertEqual(QUOTE_MARGIN_PX * 2);
      expect(style.restLineMarginPx).assertEqual(QUOTE_MARGIN_PX * 2);
      const outer = style.decorations[0];
      const inner = style.decorations[1];
      expect(outer !== undefined).assertTrue();
      expect(inner !== undefined).assertTrue();
      if (outer === undefined || inner === undefined) { return; }
      // 内层 decoration 的 offset 是外层 margin 之和。
      expect(outer.leadingOffsetPx).assertEqual(0);
      expect(inner.leadingOffsetPx).assertEqual(QUOTE_MARGIN_PX);
    });

    /**
     * 块级 `style="text-align:center"` 产居中档；`end` 产末尾档；`start` 视为未设置。
     */
    it('blockTextAlignProducesAlignment', 0, () => {
      const centered = htmlToSemanticStyled('<p style="text-align:center">居中</p>');
      expect(paragraphStyleAt(centered, centered.text.indexOf('居中')).alignment)
        .assertEqual(TEXT_ALIGN_CENTER);

      const ended = htmlToSemanticStyled('<p style="text-align:end">末尾</p>');
      expect(paragraphStyleAt(ended, ended.text.indexOf('末尾')).alignment)
        .assertEqual(TEXT_ALIGN_END);

      // 上游 `AndroidReaderHtmlSourceResolver.kt:181-185`：ALIGN_NORMAL（= start）映射成 START，
      // 只有「没有 text-align」才是哨兵 -1。START 与 -1 在落笔时同走 else 分支（`ReaderPaginator.kt:872-874`），
      // 所以视觉等价，但取值不同，断言必须按上游口径写 START。
      const started = htmlToSemanticStyled('<p style="text-align:start">开头</p>');
      expect(paragraphStyleAt(started, started.text.indexOf('开头')).alignment)
        .assertEqual(TEXT_ALIGN_START);
      // 没有 text-align 的块级元素不产 AlignmentSpan，对齐保持哨兵值。
      const plain = htmlToSemanticStyled('<p>无对齐</p>');
      expect(paragraphStyleAt(plain, plain.text.indexOf('无对齐')).alignment)
        .assertEqual(TEXT_ALIGN_UNSET);
    });

    /**
     * 段落级样式不影响纯文本：与 `HtmlSemanticText` 逐字符相同。
     *
     * 这是硬约束——段落级标记若漏进纯文本，切段与空行都会跟着变，整章排版就错位了。
     */
    it('paragraphStyleKeepsPlainTextUnchanged', 0, () => {
      const html = '<blockquote>甲</blockquote><ul><li>乙</li></ul><p style="text-align:center">丙</p>';
      const styled = htmlToSemanticStyled(html);
      const plain = htmlToSemanticTextWithLinks(html);
      expect(styled.text).assertEqual(plain.text);
    });

    /**
     * 语义层把段落样式挂到 `LocalSemanticParagraph` 上（供分页器消费）。
     */
    it('semanticParagraphCarriesQuoteStyle', 0, () => {
      const paragraph = firstParagraph(parseRich('<blockquote>引文段落</blockquote>'));
      expect(paragraph.firstLineMarginPx).assertEqual(QUOTE_MARGIN_PX);
      expect(paragraph.restLineMarginPx).assertEqual(QUOTE_MARGIN_PX);
      const decorations = paragraph.decorations;
      expect(decorations !== undefined).assertTrue();
      if (decorations === undefined) { return; }
      expect(decorations.length).assertEqual(1);
      expect(decorations[0].kind).assertEqual('quote');
    });

    /**
     * 列表项在语义层同样带 bullet 装饰。
     */
    it('semanticParagraphCarriesBulletStyle', 0, () => {
      const paragraph = firstParagraph(parseRich('<ul><li>列表项</li></ul>'));
      expect(paragraph.firstLineMarginPx).assertEqual(BULLET_MARGIN_PX);
      const decorations = paragraph.decorations;
      expect(decorations !== undefined).assertTrue();
      if (decorations === undefined) { return; }
      expect(decorations.length).assertEqual(1);
      expect(decorations[0].kind).assertEqual('bullet');
    });

    /**
     * 普通段落不带段落级信息（margin 为零、对齐为哨兵值、装饰为空）。
     */
    it('plainParagraphHasNoParagraphStyle', 0, () => {
      const paragraph = firstParagraph(parseRich('<p>普通段落</p>'));
      expect(paragraph.firstLineMarginPx).assertEqual(0);
      expect(paragraph.restLineMarginPx).assertEqual(0);
      expect(paragraph.alignment).assertEqual(TEXT_ALIGN_UNSET);
      const decorations = paragraph.decorations;
      expect(decorations === undefined || decorations.length === 0).assertTrue();
    });
  });
}
