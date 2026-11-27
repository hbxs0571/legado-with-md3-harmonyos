import { HtmlNode, TEXT_NODE, parseBodyFragment } from './HtmlDom';

/**
 * HTML → 语义纯文本，对齐 Android
 * `HtmlCompat.fromHtml(html, HtmlCompat.FROM_HTML_MODE_COMPACT).toString()`。
 *
 * 为什么要这一层：上游 `<usehtml>…</usehtml>` 段的「语义文本」由
 * `AndroidReaderHtmlSemanticTextResolver` 给出（`AndroidReaderHtmlSourceResolver.kt:35-37`），
 * 它返回 `fromHtml(...).toString()`；随后 `splitParagraphs` 按 `\n` 切段，
 * 空段落变成 `ReaderChapterInlineSource.BlankLine`（同文件 `:99-109`），排版时是
 * `ReaderElement.Spacer`——占一行高、不画字（`ReaderPaginator.kt:1091-1110`）。
 * 也就是说富文本块之间的空行是**语义文本里的连续换行**带来的，不是源 HTML 里的空行。
 *
 * 换行口径照抄 `HtmlToSpannedConverter`：
 * - 块级元素（p/div/h1-h6/ul/ol/li/blockquote）结束追加两个 `\n`
 *   （`FROM_HTML_MODE_COMPACT` 置了对应的 `FROM_HTML_SEPARATOR_LINE_BREAK_*`，
 *   走 `endBlockElementInner` 的 `appendNewlines(text, 2)`）；
 * - `<br>` 追加一个 `\n`；
 * - `<img>` 变成一个替换字符 `\uFFFC`（不给 ImageGetter 时框架用 fallback drawable，
 *   字符仍是这一个，尺寸另由 `ImageSpan.htmlSpanExtent()` 取）；
 * - `script`/`style`/`title`/`head` 整棵子树丢弃。
 *
 * 文本节点按原样拼接，**不折叠空白**：`fromHtml` 不折叠，折叠会改变段落切分，
 * 进而改变空行位置。实体已在 `parseBodyFragment` 里解码，这里不再处理。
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
 * 链接标记：把 `<a href>` 的 href 内嵌进语义文本，供上层还原成带 `link` 的文本段。
 *
 * 上游靠 `Spanned` 的 `URLSpan` 逐字符取 href
 * （`AndroidReaderHtmlSourceResolver.kt:172`），本地是纯文本管线没有 Span，
 * 只能用三个不可见控制字符把区间与 href 夹出来，解析完即丢弃。
 */
const LINK_OPEN: string = '\u0001';
const LINK_SEP: string = '\u0002';
const LINK_CLOSE: string = '\u0003';

function appendNode(node: HtmlNode, out: string[]): void {
  if (node.tagName === TEXT_NODE) {
    if (node.text.length > 0) { out.push(node.text); }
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
  if (node.tagName === 'a') {
    const href = node.attributes.get('href');
    if (href !== undefined && href.length > 0) {
      out.push(LINK_OPEN);
      out.push(href);
      out.push(LINK_SEP);
      for (let linkIndex = 0; linkIndex < node.children.length; linkIndex++) {
        const linkChild = node.children[linkIndex];
        if (linkChild === undefined) { continue; }
        appendNode(linkChild, out);
      }
      out.push(LINK_CLOSE);
      return;
    }
  }
  for (let index = 0; index < node.children.length; index++) {
    const child = node.children[index];
    if (child === undefined) { continue; }
    appendNode(child, out);
  }
  if (BLOCK_TAGS.indexOf(node.tagName) >= 0) {
    out.push('\n\n');
  }
}

/**
 * 把一段 HTML 转成 `fromHtml(FROM_HTML_MODE_COMPACT)` 的等价纯文本。
 *
 * 空 HTML 返回空串；解析失败（`HtmlDom` 对残缺标签是容错的，正常不会抛）时返回空串，
 * 让上层按「富文本块没有内容」处理，而不是把 HTML 源码漏进正文。
 */
export function htmlToSemanticText(html: string): string {
  // 标记在 `htmlToSemanticTextWithLinks` 里剥掉，这里直接复用它的纯文本结果，
  // 避免两个入口对链接段给出不同文本（标记字符不能漏进正文）。
  return htmlToSemanticTextWithLinks(html).text;
}

/** 语义文本里一段链接覆盖的区间（纯文本下标，左闭右开）。 */
export interface SemanticLinkSpan {
  start: number;
  end: number;
  link: string;
}

/** 带链接区间的语义文本。 */
export interface SemanticTextWithLinks {
  text: string;
  links: SemanticLinkSpan[];
}

/**
 * 同 `htmlToSemanticText`，另把 `<a href>` 覆盖的区间单独给出。
 *
 * 文本部分与 `htmlToSemanticText` 逐字符相同（标记在返回前已剥掉），
 * 所以段落切分、空行位置都不受影响；链接区间用纯文本下标表示。
 */
export function htmlToSemanticTextWithLinks(html: string): SemanticTextWithLinks {
  const result: SemanticTextWithLinks = { text: '', links: [] };
  if (html.length === 0) { return result; }
  let body: HtmlNode;
  try {
    body = parseBodyFragment(html);
  } catch (_) {
    return result;
  }
  const out: string[] = [];
  for (let index = 0; index < body.children.length; index++) {
    const child = body.children[index];
    if (child === undefined) { continue; }
    appendNode(child, out);
  }
  const marked = out.join('');
  let plain = '';
  let openStart = -1;
  let openLink = '';
  let hrefBuffer = '';
  let readingHref = false;
  for (let index = 0; index < marked.length; index++) {
    const current = marked[index];
    if (current === LINK_OPEN) {
      openStart = plain.length;
      openLink = '';
      hrefBuffer = '';
      readingHref = true;
      continue;
    }
    if (current === LINK_SEP) {
      openLink = hrefBuffer;
      hrefBuffer = '';
      readingHref = false;
      continue;
    }
    if (current === LINK_CLOSE) {
      if (openStart >= 0 && openLink.length > 0 && plain.length > openStart) {
        result.links.push({ start: openStart, end: plain.length, link: openLink });
      }
      openStart = -1;
      openLink = '';
      readingHref = false;
      continue;
    }
    if (readingHref) {
      hrefBuffer += current;
      continue;
    }
    plain += current;
  }
  result.text = plain;
  return result;
}
