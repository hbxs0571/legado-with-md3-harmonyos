import { htmlToSemanticTextWithLinks, SemanticLinkSpan } from '../lib/HtmlSemanticText';
import { CastMarkers, CastQuoteTracker } from '../reader/cast/CastMarkers';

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
   * 该段文字指向的链接地址。上游 `ReaderPage.kt:245` 的 `ReaderElement.Text.link`
   * 逐字符携带（来源 `<a href>`，`AndroidReaderHtmlSourceResolver.kt:172`）；
   * 本地只在富文本块的链接区间上带值，普通正文恒为空。
   */
  link?: string;
}

export interface LocalSemanticParagraph {
  parts: LocalSemanticPart[];
  startPosition: number;
  endPosition: number;
  /** 该段是 `[newpage]` 分页标记，只有 `adaptSpecialStyle` 开启时才会被识别（上游 `ReaderChapterSource.kt:158`）。 */
  pageBreak: boolean;
  /** 该段是 `<usehtml>...</usehtml>` 富文本块，只有 `adaptSpecialStyle` 开启时才会被识别（上游 `ReaderChapterSource.kt:162`）。 */
  richHtml: boolean;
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
    const imagePattern: RegExp = /\[\[EPUB_IMAGE:([^;\]\r\n]+)(?:;[^\]\r\n]*)?\]\]/g;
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
        const imageOnlyParagraph = /^\s*(?:\[\[EPUB_IMAGE:[^;\]\r\n]+(?:;[^\]\r\n]*)?\]\]\s*)+$/.test(paragraphText);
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
          const semanticBlock = htmlToSemanticTextWithLinks(html);
          const semanticText = semanticBlock.text;
          const semanticLinks: SemanticLinkSpan[] = semanticBlock.links;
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
              // 链接区间把一段文字再切开：每段各自带 `link`，未覆盖的段不带
              // （等价上游 `ReaderElement.Text` 逐字符携带 `link`）。
              let segmentCursor = 0;
              for (let linkIndex = 0; linkIndex < semanticLinks.length; linkIndex++) {
                const span = semanticLinks[linkIndex];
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
                const linkStart = Math.max(spanStart, segmentCursor);
                lineParts.push({
                  kind: 'text', value: segment.substring(linkStart, spanEnd),
                  startPosition: position + linkStart, endPosition: position + spanEnd,
                  leadingIndent: false, link: span.link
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
              paragraphs.push({
                parts: lineParts, startPosition: partStart, endPosition: position,
                pageBreak: false, richHtml: true
              });
            }
            segmentStart = cursor + 1;
          }
          // 语义文本为空时仍要占一个段落，否则整块富文本在页面上凭空消失。
          if (paragraphs.length === 0 || semanticText.length === 0) {
            const blankStart = position;
            appendBoth('\n');
            paragraphs.push({
              parts: [{ kind: 'blank', value: '', startPosition: blankStart,
                endPosition: blankStart, leadingIndent: false }],
              startPosition: blankStart, endPosition: position,
              pageBreak: false, richHtml: true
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
            parts.push({ kind: 'image', value: imageUri, startPosition: position, endPosition: position + 1, leadingIndent: false });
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
