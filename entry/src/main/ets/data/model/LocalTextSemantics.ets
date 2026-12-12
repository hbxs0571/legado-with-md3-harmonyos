import {
  htmlToSemanticStyled, cloneParagraphStyle,
  SemanticInlineStyle, SemanticParagraphDecoration, SemanticParagraphSpan,
  SemanticParagraphStyle, SemanticStyleSpan
} from '../../lib/HtmlStyledText';
import { CastMarkers, CastQuoteTracker } from '../../reader/cast/CastMarkers';

export interface LocalSemanticPart {
  /**
   * `blank` 是「占一行高、不画字」的空行，对齐上游 `ReaderChapterInlineSource.BlankLine`
   * （`ReaderChapterSource.kt:55`）：它只可能出现在 `<usehtml>` 富文本块里——普通正文的
   * 空行在 `ContentProcessor.kt:247-260` 就被 trim 掉了，`textList` 里没有空串。
   */
  kind: 'text' | 'image' | 'blank' | 'bgm';
  value: string;
  startPosition: number;
  endPosition: number;
  leadingIndent: boolean;
  /**
   * 配乐胶囊（`kind === 'bgm'`）的曲目名。上游 `ReaderChapterInlineSource.BgmScene` 同时带
   * `poolName` / `trackName`（`ReaderChapterSource.kt:55` 同族定义），本地把池名放在 [value]、
   * 曲目名放这里，两者都只用于画胶囊，不进语义坐标。
   */
  bgmTrackName?: string;
  /** 配乐胶囊所属的正文段落序号（上游 `BgmScene.paragraphIndex`）。 */
  bgmParagraphOrdinal?: number;
  // 批 11：EPUB 行内样式（可选；普通 TXT 不带这些字段）。
  // 当前渲染走 ReaderCanvasStyleRange 区间注入，字段本身为将来按 part 直接渲染铺路。
  colorArgb?: number;
  bold?: boolean;
  italic?: boolean;
  underline?: boolean;
  /**
   * `<usehtml>` 富文本块的行内样式，逐字段对应上游 `ReaderInlineSourceStyle`
   * （`ReaderChapterSource.kt:82-94`，11 个字段）。普通正文段落恒为 undefined——
   * 上游只有 `AndroidReaderHtmlSourceResolver.styleAt()` 会产出它。
   *
   * 与上面四个旧字段的关系：那四个是批 11 给 EPUB 铺路的遗留字段，一直没有生产者；
   * 富文本块统一走这一个对象，避免两套语义并存。
   */
  inlineStyle?: SemanticInlineStyle;
  /**
   * 该段文字指向的链接地址。上游 `ReaderPage.kt:245` 的 `ReaderElement.Text.link`
   * 逐字符携带（来源 `<a href>`，`AndroidReaderHtmlSourceResolver.kt:172`）；
   * 本地只在富文本块的链接区间上带值，普通正文恒为空。
   */
  link?: string;
  /**
   * 图片段的**完整源串**（`uri;{json}` 原文，不含 `[[EPUB_IMAGE:` 与 `]]`）。
   *
   * [value] 只存 URI——图片尺寸查询、落盘文件名、绘制取图都按它做，多一个字符就对不上；
   * 而逐图排版参数（`style` / `width` / `click` 等）挂在 URI 之后的分号段里。上游从不改写
   * `<img src>`，参数天然留在正文里（`ReaderChapterBlockMeasurer.kt:449` 直接读 `item.source`）；
   * 本地把标记换成 `[[EPUB_IMAGE:uri;参数]]` 后必须单独留一份完整串，否则参数段没有承载位。
   * 只有 `kind === 'image'` 且源串带参数段时才有值。
   */
  imageSource?: string;
}

export interface LocalSemanticParagraph {
  parts: LocalSemanticPart[];
  startPosition: number;
  endPosition: number;
  /** 该段是 `[newpage]` 分页标记，只有 `adaptSpecialStyle` 开启时才会被识别（上游 `ReaderChapterSource.kt:158`）。 */
  pageBreak: boolean;
  /** 该段是 `<usehtml>...</usehtml>` 富文本块，只有 `adaptSpecialStyle` 开启时才会被识别（上游 `ReaderChapterSource.kt:162`）。 */
  richHtml: boolean;
  /**
   * 段落级左边距（px），对齐上游 `ReaderHtmlParagraph.firstLineMarginPx`
   * （`ReaderChapterBlockMeasurer.kt:25-40`）。只有 `<usehtml>` 富文本块里的
   * `<blockquote>` / `<li>` 会产生；其余段落恒为 0。
   */
  firstLineMarginPx?: number;
  /** 续行左边距（px），对齐上游 `ReaderHtmlParagraph.restLineMarginPx`。 */
  restLineMarginPx?: number;
  /**
   * 段落对齐：-1 = 没有 `text-align`（回落正文对齐），0 = start，1 = center，2 = end。
   * 对齐上游 `ReaderHtmlParagraph.alignment`，值域见 `ReaderTextAlignment`。
   */
  alignment?: number;
  /** 段落装饰（`<blockquote>` 竖线 / `<li>` 圆点），对齐上游 `ReaderHtmlParagraph.decorations`。 */
  decorations?: SemanticParagraphDecoration[];
}

/**
 * 从语义文本的段落级区间表里取出「覆盖 [start, end] 的最内层那一个」样式。
 *
 * 上游 `AndroidReaderHtmlSourceResolver.finishParagraph` 用
 * `probeEnd = (end + 1).coerceAtMost(text.length)` 探 span——段落 span 落在段尾换行上，
 * 不多看一位就取不到，所以这里同样把 `end` 放宽一格。
 *
 * 嵌套时（`<blockquote><li>...</li></blockquote>`）`SemanticParagraphStyle` 已在
 * `appendStyledNode` 里逐层合并过（margin 相加、装饰累积），所以这里只取最内层那一个，
 * 不能把相交的几条再合并一次（会双计 margin）。判定「最内层」= 起点最靠后；
 * 起点相同则取终点最靠前。
 */
function resolveParagraphStyle(spans: SemanticParagraphSpan[], start: number,
  end: number): SemanticParagraphStyle | undefined {
  const probeEnd = end + 1;
  let picked: SemanticParagraphSpan | undefined = undefined;
  for (let index = 0; index < spans.length; index++) {
    const span = spans[index];
    if (span === undefined) { continue; }
    // 半开区间：`Android.getSpans(start, end)` 判 spanEnd <= paragraphStart 不算重叠，
    // 否则「上一段的 span 恰好收在本段起点」会把上一段的 alignment 继承下来。
    if (span.start >= probeEnd || span.end <= start) { continue; }
    if (picked === undefined || span.start > picked.start ||
      (span.start === picked.start && span.end < picked.end)) {
      picked = span;
    }
  }
  return picked === undefined ? undefined : cloneParagraphStyle(picked.style);
}

export interface LocalSemanticDocument {
  paragraphs: LocalSemanticParagraph[];
  content: string;
  /** 不含 HOS 为显示缩进补入的字符，和 Android 正文章内位置同源。 */
  sourceLength: number;
  /** 渲染坐标到原文坐标的映射，虚拟缩进映射到同一个原文位置。 */
  sourcePositionMap: number[];
}

/** 按 Android 默认章节正文管线生成段落、图片占位和字符坐标。 */
export class LocalTextSemantics {
  static fromRawBody(rawBody: string): string {
    return LocalTextSemantics.parse(rawBody).content;
  }

  static toSourcePosition(document: LocalSemanticDocument, renderPosition: number): number {
    const index = Math.max(0, Math.min(document.content.length, Math.trunc(renderPosition)));
    return document.sourcePositionMap[index] ?? document.sourceLength;
  }

  static toRenderPosition(document: LocalSemanticDocument, sourcePosition: number): number {
    const target = Math.max(0, Math.min(document.sourceLength, Math.trunc(sourcePosition)));
    for (let index = 0; index < document.sourcePositionMap.length; index++) {
      if ((document.sourcePositionMap[index] ?? 0) >= target) { return index; }
    }
    return document.content.length;
  }

  /**
   * 按 Android 默认章节正文管线生成段落、图片占位和字符坐标。
   *
   * [adaptSpecialStyle] 对齐上游 `ReadSettings.adaptSpecialStyle`（默认开）：开启时 `[newpage]`
   * 独占一段即成为一个换页点、`<usehtml>...</usehtml>` 整段成为富文本块（渲染层不显示源码）；
   * 关闭时两者都按字面文字显示（`ReaderChapterSource.kt:158-166`、`ReaderBodyOnlyFilter.kt:56-60`）。
   */
  static parse(rawBody: string, paragraphIndent: string = '　　', adaptSpecialStyle: boolean = true,
    castLabels: Map<number, string> | undefined = undefined,
    bgmScenes: Map<number, [string, string]> | undefined = undefined): LocalSemanticDocument {
    const paragraphs: LocalSemanticParagraph[] = [];
    const semanticContent: string[] = [];
    const sourcePositionMap: number[] = [0];
    const imagePattern: RegExp = /\[\[EPUB_IMAGE:([^;\r\n\]]+)(;[^\r\n]*?)?\]\]/g;
    const lines = rawBody.length === 0 ? [] : rawBody.split(/\r\n|\n|\r/);
    let position = 0;
    let sourcePosition = 0;
    // 正文段落序号（跳过空行与分页标记），对齐上游 `ReaderChapterSource.parse` 的
    // `paragraphs.forEachIndexed { paragraphIndex, ... }`：配乐胶囊按它挂段落。
    let paragraphIndex = 0;
    // 多角色分配锚点跟踪器：章级共享，跨段落累加引号序号（上游 `ReaderChapterSource.kt:152`）。
    // 只有 `castLabels` 非 undefined 时才真正注入；tracker 本身无副作用。
    const castTracker = new CastQuoteTracker();
    const injectCast = (text: string): string => {
      if (castLabels === undefined) {
        return text;
      }
      return CastMarkers.injectParagraph(text, castTracker, castLabels);
    };
    const appendRenderOnly = (value: string): void => {
      semanticContent.push(value);
      for (let unit = 0; unit < value.length; unit++) {
        sourcePositionMap.push(sourcePosition);
        position++;
      }
    };
    const appendBoth = (value: string): void => {
      semanticContent.push(value);
      for (let unit = 0; unit < value.length; unit++) {
        position++;
        sourcePosition++;
        sourcePositionMap.push(sourcePosition);
      }
    };
    const appendSourceOnly = (value: string): void => {
      sourcePosition += value.length;
      sourcePositionMap[sourcePositionMap.length - 1] = sourcePosition;
    };
    for (let index = 0; index < lines.length; index++) {
      const line = lines[index] ?? '';
      let start = 0;
      let end = line.length;
      while (start < end && ((line.charCodeAt(start) ?? 0) <= 0x20 || line[start] === '　')) {
        start++;
      }
      while (end > start && ((line.charCodeAt(end - 1) ?? 0) <= 0x20 || line[end - 1] === '　')) {
        end--;
      }
      if (end > start) {
        const paragraphText = line.substring(start, end);
        const trimmedText = paragraphText.trim();
        if (adaptSpecialStyle && trimmedText === '[newpage]') {
          // 分页标记：独占一段，渲染层据此换页，不显示源码（上游 ReaderChapterSource.kt:158）。
          appendSourceOnly(line.substring(0, start));
          const pageBreakStart = position;
          appendBoth(paragraphText);
          appendSourceOnly(line.substring(end));
          appendBoth('\n');
          paragraphs.push({
            parts: [], startPosition: pageBreakStart, endPosition: position,
            pageBreak: true, richHtml: false
          });
          continue;
        }
        const isRichHtml = adaptSpecialStyle && trimmedText.startsWith('<usehtml>') &&
          trimmedText.endsWith('</usehtml>');
        const parts: LocalSemanticPart[] = [];
        const paragraphStart = position;
        // 整段只有图片标记时才走纯图片段。参数段里可能含 `]`（`{"js":"a[0]"}`），
        // 所以结尾 `]]` 必须靠非贪婪 `*?` 让位，不能用「不含 `]`」的字符类。
        const imageOnlyParagraph = /^\s*(?:\[\[EPUB_IMAGE:[^;\r\n\]]+(?:;[^\r\n]*?)?\]\]\s*)+$/.test(paragraphText);
        appendSourceOnly(line.substring(0, start));
        if (isRichHtml) {
          // 富文本块：对齐上游 `ReaderChapterSource.kt:162-169` —— 语义文本取
          // `htmlSemanticTextResolver.resolve(html)`，生产实现是
          // `HtmlCompat.fromHtml(html, FROM_HTML_MODE_COMPACT).toString()`
          // （`AndroidReaderHtmlSourceResolver.kt:35-37`），**不是**原样 HTML 源码。
          // 随后 `ReaderChapterBlockMeasurer.kt:588-609` 把语义文本按 `\n` 切成多段、
          // 每段各自成块；空段落变成 `BlankLine`（同文件 `:636-668`），排版时占一行高不画字。
          const html = trimmedText.substring('<usehtml>'.length,
            trimmedText.length - '</usehtml>'.length);
          const semanticBlock = htmlToSemanticStyled(html);
          const semanticText = semanticBlock.text;
          const semanticStyles: SemanticStyleSpan[] = semanticBlock.styles;
          const semanticParagraphs: SemanticParagraphSpan[] = semanticBlock.paragraphs;
          // 逐字符按 `\n` 切段，照抄上游 `splitParagraphs`（`AndroidReaderHtmlSourceResolver.kt:113-144`）：
          // 遇到 `\n` 就收一段，`preserveEmpty = 当前段是否为空`——所以**行首与连续的空行保留**，
          // 而末尾那一段（`\n` 之后没有内容）走的是 `finishParagraph(text.length)`，
          // `preserveEmpty` 用默认 false，即**末尾空段被丢掉**。
          let segmentStart = 0;
          for (let cursor = 0; cursor <= semanticText.length; cursor++) {
            const isEnd = cursor === semanticText.length;
            if (!isEnd && semanticText[cursor] !== '\n') { continue; }
            const segment = semanticText.substring(segmentStart, cursor);
            const partStart = position;
            const lineParts: LocalSemanticPart[] = [];
            if (segment.length > 0) {
              // 按样式区间把一段文字切开：每段各自带 `inlineStyle`，未覆盖的段不带。
              // 等价上游 `ReaderElement.Text` 逐字符携带 `ReaderInlineSourceStyle`
              // （`AndroidReaderHtmlSourceResolver.kt:113-144` 的 `styleAt(text, index)`）——
              // 上游是逐字符取样式、相邻同样式再合并成一段，这里由解析层已经合并好区间，
              // 只在区间边界处切开，结果等价。
              let segmentCursor = 0;
              for (let styleIndex = 0; styleIndex < semanticStyles.length; styleIndex++) {
                const span = semanticStyles[styleIndex];
                if (span === undefined) { continue; }
                const spanStart = Math.max(span.start, segmentStart) - segmentStart;
                const spanEnd = Math.min(span.end, segmentStart + segment.length) - segmentStart;
                if (spanEnd <= segmentCursor) { continue; }
                if (spanStart > segmentCursor) {
                  lineParts.push({
                    kind: 'text', value: segment.substring(segmentCursor, spanStart),
                    startPosition: position + segmentCursor, endPosition: position + spanStart,
                    leadingIndent: false
                  });
                }
                const styledStart = Math.max(spanStart, segmentCursor);
                lineParts.push({
                  kind: 'text', value: segment.substring(styledStart, spanEnd),
                  startPosition: position + styledStart, endPosition: position + spanEnd,
                  leadingIndent: false,
                  link: span.style.link.length > 0 ? span.style.link : undefined,
                  inlineStyle: span.style
                });
                segmentCursor = spanEnd;
              }
              if (segmentCursor < segment.length) {
                lineParts.push({
                  kind: 'text', value: segment.substring(segmentCursor),
                  startPosition: position + segmentCursor, endPosition: position + segment.length,
                  leadingIndent: false
                });
              }
              appendBoth(segment);
            } else if (!isEnd) {
              // 空段落：零宽 part，排版层据此排一行空行（上游 BlankLine → ReaderElement.Spacer）。
              lineParts.push({
                kind: 'blank', value: '', startPosition: position,
                endPosition: position, leadingIndent: false
              });
            }
            if (!isEnd) { appendBoth('\n'); }
            if (lineParts.length > 0) {
              // 段落级样式按「段在语义文本里的区间」查：`[segmentStart, cursor)`。
              const paraStyle = resolveParagraphStyle(semanticParagraphs, segmentStart, cursor);
;
              paragraphs.push({
                parts: lineParts, startPosition: partStart, endPosition: position,
                pageBreak: false, richHtml: true,
                firstLineMarginPx: paraStyle === undefined ? 0 : paraStyle.firstLineMarginPx,
                restLineMarginPx: paraStyle === undefined ? 0 : paraStyle.restLineMarginPx,
                alignment: paraStyle === undefined ? -1 : paraStyle.alignment,
                decorations: paraStyle === undefined ? [] : paraStyle.decorations
              });
            }
            segmentStart = cursor + 1;
          }
          // 语义文本为空时仍要占一个段落，否则整块富文本在页面上凭空消失。
          if (paragraphs.length === 0 || semanticText.length === 0) {
            const blankStart = position;
            appendBoth('\n');
            // 上游 `finishParagraph` 的 `preserveEmpty` 分支同样带 margin / alignment / 装饰，
            // 空段落也能被 <blockquote> 的竖线覆盖到。
            const blankStyle = resolveParagraphStyle(semanticParagraphs, 0, 0);
            paragraphs.push({
              parts: [{ kind: 'blank', value: '', startPosition: blankStart,
                endPosition: blankStart, leadingIndent: false }],
              startPosition: blankStart, endPosition: position,
              pageBreak: false, richHtml: true,
              firstLineMarginPx: blankStyle === undefined ? 0 : blankStyle.firstLineMarginPx,
              restLineMarginPx: blankStyle === undefined ? 0 : blankStyle.restLineMarginPx,
              alignment: blankStyle === undefined ? -1 : blankStyle.alignment,
              decorations: blankStyle === undefined ? [] : blankStyle.decorations
            });
          }
          // 块尾换行：上游 `ReaderChapterSource.kt:167-168` 在语义文本之后
          // `semanticContent.append(semanticText).append('\n'); position += semanticLength + 1`。
          appendBoth('\n');
          appendSourceOnly(line.substring(end));
          continue;
        }
        if (!imageOnlyParagraph && paragraphIndent.length > 0) {
          parts.push({ kind: 'text', value: paragraphIndent, startPosition: position,
            endPosition: position + paragraphIndent.length, leadingIndent: true });
          appendRenderOnly(paragraphIndent);
        }
        let cursor = 0;
        let match: RegExpExecArray | null = imagePattern.exec(paragraphText);
        while (match !== null) {
          if (match.index > cursor) {
            const text = paragraphText.substring(cursor, match.index);
            const castText = injectCast(text);
            parts.push({ kind: 'text', value: castText, startPosition: position, endPosition: position + castText.length, leadingIndent: false });
            appendBoth(castText);
          }
          const imageUri = match[1] ?? '';
          if (imageUri.length > 0) {
            const imageParam = match[2] ?? '';
            // 带参数段时留一份完整源串：`value` 只存 URI（尺寸查询/落盘/取图都按它做），
            // 参数段单独挂在 `imageSource` 上供 `resolveReaderImageOptions` 解析。
            if (imageParam.length > 0) {
              parts.push({
                kind: 'image', value: imageUri, imageSource: imageUri + imageParam,
                startPosition: position, endPosition: position + 1, leadingIndent: false
              });
            } else {
              parts.push({ kind: 'image', value: imageUri, startPosition: position, endPosition: position + 1, leadingIndent: false });
            }
            appendBoth('\uFFFC');
          }
          cursor = match.index + match[0].length;
          match = imagePattern.exec(paragraphText);
        }
        imagePattern.lastIndex = 0;
        if (cursor < paragraphText.length) {
          const text = paragraphText.substring(cursor);
          const castText = injectCast(text);
          parts.push({ kind: 'text', value: castText, startPosition: position, endPosition: position + castText.length, leadingIndent: false });
          appendBoth(castText);
        }
        appendSourceOnly(line.substring(end));
        appendBoth('\n');
        // 配乐胶囊自成一段、排在正文段之前、零语义字符（上游 ReaderChapterSource.kt:203-217：
        // `bgmScenes[paragraphIndex]?.takeIf { inlineItems.isNotEmpty() }` → 先 push BgmScene 段，再 push 正文段）。
        const bgmScene = bgmScenes !== undefined ? bgmScenes.get(paragraphIndex) : undefined;
        if (bgmScene !== undefined && parts.length > 0) {
          paragraphs.push({
            parts: [{ kind: 'bgm', value: bgmScene[0], startPosition: position, endPosition: position, leadingIndent: false,
              bgmTrackName: bgmScene[1], bgmParagraphOrdinal: paragraphIndex }],
            startPosition: position, endPosition: position, pageBreak: false, richHtml: false
          });
        }
        paragraphs.push({ parts: parts, startPosition: paragraphStart, endPosition: position, pageBreak: false, richHtml: false });
        paragraphIndex += 1;
      } else {
        // 空段落不绘制，但原文换行仍占 Android 正文字符坐标。
        appendSourceOnly(line);
        appendSourceOnly('\n');
      }
    }
    return {
      paragraphs: paragraphs,
      content: semanticContent.join(''),
      sourceLength: sourcePosition,
      sourcePositionMap: sourcePositionMap
    };
  }
}
