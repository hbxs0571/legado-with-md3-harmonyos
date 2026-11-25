// RSS/Atom 默认解析器（无 ruleArticles 的源走这里）。
//
// 上游：`app/src/main/java/io/legado/app/model/rss/RssParserDefault.kt`（150 行）。
// 上游用 XmlPullParser 逐 token 走，只认 9 个标签：
//   item / title / link / media:thumbnail(url 属性) / enclosure(url+type 属性)
//   / description / content:encoded / pubDate / time
// 注意上游只认 `item`，不认 Atom 的 `entry`——这是上游行为，本文件照抄，不擅自扩展。
//
// 为什么不用 `@ohos.xml` 的 XmlPullParser：它的 `ParseInfo` 只暴露 getName/getText，
// **没有 getAttributeValue**（`@ohos.xml.d.ts:423-560`），而 media:thumbnail 与 enclosure
// 的值全在属性里；`attributeWithTagCallbackFunction`（since 20）只能拿到
// (tagName, key, value) 三元组，与 token 流无法按层级配对。所以这里自己写一个
// 最小扫描器：RSS 的结构足够简单，扫描器只需正确处理 CDATA、实体与自闭合标签。
import { RssArticle } from '../model/RssArticle';

export interface RssParseResult {
  articles: RssArticle[];
  /** 下一页地址；默认解析器永远返回 undefined（对齐上游 `Pair(articleList, null)`）。 */
  nextPageUrl?: string;
}

/**
 * 解析过程中的游标：对应上游 `insideItem` / `currentArticle` / `articleList` 三个局部变量。
 *
 * 为什么要单独一个类：`walk()` 是递归的（item 内部还要往里走），三个状态必须跨递归层
 * 共享，不能当局部变量传。
 */
class RssItemState {
  readonly articles: RssArticle[] = [];
  insideItem: boolean = false;
  current: RssArticle | undefined = undefined;
  private readonly sourceUrl: string;
  private readonly sortName: string;

  constructor(sourceUrl: string, sortName: string) {
    this.sourceUrl = sourceUrl;
    this.sortName = sortName;
  }

  /** `START_TAG(item)`：开一个新条目。 */
  openItem(): void {
    this.insideItem = true;
    const article: RssArticle = {
      origin: this.sourceUrl,
      link: '',
      sort: this.sortName,
      title: '',
      order: 0,
      groupName: '默认分组',
      read: false,
      type: 0,
      durPos: 0
    };
    this.current = article;
  }

  /**
   * `END_TAG(item)`：收尾入列。
   *
   * 上游在 END_TAG 分支无条件 add（不判 title 是否为空）——`title` 为空只会在
   * `RssParserByRule.getItem` 里被丢弃，默认解析器这一层不丢。这里照抄。
   */
  closeItem(): void {
    this.insideItem = false;
    if (this.current !== undefined) {
      this.articles.push(this.current);
    }
    this.current = undefined;
  }
}

const RSS_ITEM: string = 'item';
const RSS_ITEM_TITLE: string = 'title';
const RSS_ITEM_LINK: string = 'link';
const RSS_ITEM_THUMBNAIL: string = 'media:thumbnail';
const RSS_ITEM_ENCLOSURE: string = 'enclosure';
const RSS_ITEM_DESCRIPTION: string = 'description';
const RSS_ITEM_CONTENT: string = 'content:encoded';
const RSS_ITEM_PUB_DATE: string = 'pubDate';
const RSS_ITEM_TIME: string = 'time';
const ATTR_URL: string = 'url';
const ATTR_TYPE: string = 'type';

export class RssParserDefault {
  /**
   * 解析 RSS XML；对齐上游 `parseXML(sortName, xml, sourceUrl)`。
   * 返回的每篇文章 origin = sourceUrl、sort = sortName（上游在 END_TAG 分支里赋值）。
   */
  static parseXml(sortName: string, xml: string, sourceUrl: string): RssParseResult {
    const result: RssParseResult = { articles: [] };
    if (xml.trim().length === 0) {
      return result;
    }
    // 递归下降遍历。为什么不是「先扫成扁平节点表再线性走」：上游 XmlPullParser 是流式的，
    // `<item>` 的 START_TAG 之后会继续 next() 逐个吐出子标签的 START_TAG，子标签因此
    // 能被逐个匹配。任何「先按闭合标签把 item 整段截下来」的做法都会把子标签一起吞掉，
    // title/link 一个都读不到（首版实现正是这样，结果恒为 0 条）。
    const state = new RssItemState(sourceUrl, sortName);
    RssParserDefault.walk(xml, 0, xml.length, state);
    result.articles = state.articles;
    return result;
  }

  /**
   * 遍历 [from, to) 区间内的标签，按上游 XmlPullParser 的 token 语义累积文章。
   *
   * 与上游逐条对应的分支：
   * - `item` 的 START_TAG → insideItem = true；其 END_TAG → 收尾入列（上游在 END_TAG 分支 add）。
   * - `title` / `link` / `description` / `content:encoded` / `time` → 等价 `nextText()`，
   *   取该标签的全部内文本（含 CDATA 拼接），然后跳到 `</tag>` 之后。
   * - `pubDate` → 上游先 next() 取紧随的 TEXT 再 continue（不消费内层标签），这里取直接文本。
   * - `media:thumbnail` / `enclosure` → 只读属性，内文本无意义，跳过。
   * - 其它标签 → 继续往里走（上游同样会 next() 进去；里面若出现 `title` 等仍会被匹配）。
   */
  private static walk(xml: string, from: number, to: number, state: RssItemState): void {
    let cursor = from;
    while (cursor < to) {
      const open = xml.indexOf('<', cursor);
      if (open < 0 || open >= to) {
        return;
      }
      // 注释
      if (xml.startsWith('<!--', open)) {
        const close = xml.indexOf('-->', open + 4);
        cursor = close < 0 || close >= to ? to : close + 3;
        continue;
      }
      // 标签外的 CDATA：上游会当 TEXT token，item 外无意义，跳过
      if (xml.startsWith('<![CDATA[', open)) {
        const close = xml.indexOf(']]>', open + 9);
        cursor = close < 0 || close >= to ? to : close + 3;
        continue;
      }
      // 处理指令 / DOCTYPE
      if (xml.startsWith('<?', open)) {
        const close = xml.indexOf('?>', open + 2);
        cursor = close < 0 || close >= to ? to : close + 2;
        continue;
      }
      if (xml.startsWith('<!', open)) {
        const close = xml.indexOf('>', open + 2);
        cursor = close < 0 || close >= to ? to : close + 1;
        continue;
      }
      // 结束标签：由调用方按配对关系消费，走到这里说明是孤立的，跳过
      if (xml.startsWith('</', open)) {
        const close = xml.indexOf('>', open + 2);
        cursor = close < 0 || close >= to ? to : close + 1;
        continue;
      }
      const tagEnd = RssParserDefault.findTagEnd(xml, open + 1);
      if (tagEnd < 0 || tagEnd >= to) {
        return;
      }
      const inner = xml.substring(open + 1, tagEnd);
      const selfClosing = inner.endsWith('/');
      const body = selfClosing ? inner.substring(0, inner.length - 1) : inner;
      const nameEnd = RssParserDefault.nameEnd(body);
      const name = body.substring(0, nameEnd);
      if (name.length === 0) {
        cursor = tagEnd + 1;
        continue;
      }
      const lower = name.toLowerCase();
      const attrs = RssParserDefault.parseAttrs(body.substring(nameEnd));
      // 自闭合标签没有内文本，也不可能有子标签
      if (selfClosing) {
        RssParserDefault.applyLeaf(lower, attrs, '', state);
        cursor = tagEnd + 1;
        continue;
      }
      const closeIndex = RssParserDefault.findCloseTag(xml, name, tagEnd + 1);
      const innerEnd = closeIndex < 0 || closeIndex >= to ? to : closeIndex;
      const closeEnd = closeIndex < 0 || closeIndex >= to ? to : RssParserDefault.afterCloseTag(xml, closeIndex);
      if (lower === RSS_ITEM.toLowerCase()) {
        // START_TAG(item)：开一个新条目，递归读它的子标签
        state.openItem();
        RssParserDefault.walk(xml, tagEnd + 1, innerEnd, state);
        // END_TAG(item)：收尾入列（上游只在 END_TAG 分支 add）
        state.closeItem();
      } else if (RssParserDefault.isTextLeaf(lower)) {
        // nextText() 语义：整段内文本（含 CDATA），不往里递归
        const text = RssParserDefault.textOf(xml.substring(tagEnd + 1, innerEnd));
        RssParserDefault.applyLeaf(lower, attrs, text, state);
      } else if (RssParserDefault.isAttrLeaf(lower)) {
        RssParserDefault.applyLeaf(lower, attrs, '', state);
      } else {
        // 其它容器标签：继续往里走
        RssParserDefault.walk(xml, tagEnd + 1, innerEnd, state);
      }
      cursor = closeEnd;
    }
  }

  /** 这些标签取「全部内文本」（上游 nextText()）。 */
  private static isTextLeaf(lower: string): boolean {
    return lower === RSS_ITEM_TITLE.toLowerCase()
      || lower === RSS_ITEM_LINK.toLowerCase()
      || lower === RSS_ITEM_DESCRIPTION.toLowerCase()
      || lower === RSS_ITEM_CONTENT.toLowerCase()
      || lower === RSS_ITEM_PUB_DATE.toLowerCase()
      || lower === RSS_ITEM_TIME.toLowerCase();
  }

  /** 这些标签只读属性（上游 getAttributeValue），内文本无意义。 */
  private static isAttrLeaf(lower: string): boolean {
    return lower === RSS_ITEM_THUMBNAIL.toLowerCase() || lower === RSS_ITEM_ENCLOSURE.toLowerCase();
  }

  /** 把单个字段写进当前条目；insideItem 为 false 时上游一律忽略。 */
  private static applyLeaf(lower: string, attrs: Record<string, string>, text: string, state: RssItemState): void {
    if (!state.insideItem) {
      return;
    }
    const current = state.current;
    if (current === undefined) {
      return;
    }
    if (lower === RSS_ITEM_TITLE.toLowerCase()) {
      current.title = text.trim();
    } else if (lower === RSS_ITEM_LINK.toLowerCase()) {
      current.link = text.trim();
    } else if (lower === RSS_ITEM_THUMBNAIL.toLowerCase()) {
      const url = attrs[ATTR_URL];
      if (url !== undefined) {
        current.image = url;
      }
    } else if (lower === RSS_ITEM_ENCLOSURE.toLowerCase()) {
      const type = attrs[ATTR_TYPE];
      // 上游只把 type 含 image/ 的 enclosure 当图片。
      if (type !== undefined && type.indexOf('image/') >= 0) {
        const url = attrs[ATTR_URL];
        if (url !== undefined) {
          current.image = url;
        }
      }
    } else if (lower === RSS_ITEM_DESCRIPTION.toLowerCase()) {
      const description = text.trim();
      current.description = description;
      if (current.image === undefined) {
        const found = RssParserDefault.firstImageUrl(description);
        if (found !== undefined) {
          current.image = found;
        }
      }
    } else if (lower === RSS_ITEM_CONTENT.toLowerCase()) {
      const content = text.trim();
      current.content = content;
      if (current.image === undefined) {
        const found = RssParserDefault.firstImageUrl(content);
        if (found !== undefined) {
          current.image = found;
        }
      }
    } else if (lower === RSS_ITEM_PUB_DATE.toLowerCase()) {
      const trimmed = text.trim();
      if (trimmed.length > 0) {
        current.pubDate = trimmed;
      }
    } else if (lower === RSS_ITEM_TIME.toLowerCase()) {
      // 上游 time 分支直接 nextText() 赋值，不 trim
      if (text.length > 0) {
        current.pubDate = text;
      }
    }
  }

  /**
   * 找第一个 `<img ...>` 的 src；对齐上游 `getImageUrl`（正则 `<img [^>]*>` + `src\s*=\s*"([^"]+)"`）。
   * 上游正则要求 `<img ` 带空格，本文件照抄，不改宽松度。
   */
  private static firstImageUrl(input: string): string | undefined {
    const tagPattern = new RegExp('<img [^>]*>');
    const tagMatch = tagPattern.exec(input);
    if (tagMatch === null) {
      return undefined;
    }
    const srcPattern = new RegExp('src\\s*=\\s*"([^"]+)"');
    const srcMatch = srcPattern.exec(tagMatch[0]);
    if (srcMatch === null) {
      return undefined;
    }
    const value = srcMatch[1].trim();
    return value.length > 0 ? value : undefined;
  }

  /** 结束标签 `>` 之后的下标。 */
  private static afterCloseTag(xml: string, closeIndex: number): number {
    const closeEnd = xml.indexOf('>', closeIndex);
    return closeEnd < 0 ? xml.length : closeEnd + 1;
  }

  /** 找 `>`，跳过引号内的 `>`（属性值里可能有）。 */
  private static findTagEnd(xml: string, from: number): number {
    let quote = '';
    for (let index = from; index < xml.length; index++) {
      const ch = xml.charAt(index);
      if (quote.length > 0) {
        if (ch === quote) {
          quote = '';
        }
        continue;
      }
      if (ch === '"' || ch === '\'') {
        quote = ch;
        continue;
      }
      if (ch === '>') {
        return index;
      }
    }
    return -1;
  }

  /** 标签名到第一个空白为止。 */
  private static nameEnd(body: string): number {
    for (let index = 0; index < body.length; index++) {
      const ch = body.charAt(index);
      if (ch === ' ' || ch === '\t' || ch === '\n' || ch === '\r') {
        return index;
      }
    }
    return body.length;
  }

  /** 解析 `key="value"` / `key='value'`；无引号的值也接受（宽松）。 */
  private static parseAttrs(source: string): Record<string, string> {
    const attrs: Record<string, string> = {};
    let index = 0;
    while (index < source.length) {
      while (index < source.length && /\s/.test(source.charAt(index))) {
        index++;
      }
      if (index >= source.length) {
        break;
      }
      const eq = source.indexOf('=', index);
      if (eq < 0) {
        break;
      }
      const key = source.substring(index, eq).trim();
      let valueStart = eq + 1;
      while (valueStart < source.length && /\s/.test(source.charAt(valueStart))) {
        valueStart++;
      }
      const quote = source.charAt(valueStart);
      let value = '';
      if (quote === '"' || quote === '\'') {
        const close = source.indexOf(quote, valueStart + 1);
        if (close < 0) {
          value = source.substring(valueStart + 1);
          index = source.length;
        } else {
          value = source.substring(valueStart + 1, close);
          index = close + 1;
        }
      } else {
        let stop = valueStart;
        while (stop < source.length && !/\s/.test(source.charAt(stop))) {
          stop++;
        }
        value = source.substring(valueStart, stop);
        index = stop;
      }
      if (key.length > 0) {
        attrs[key] = value;
      }
    }
    return attrs;
  }

  /** 找 `</name>`；大小写不敏感（上游 XmlPullParser 对 HTML 型 RSS 也容忍）。 */
  private static findCloseTag(xml: string, name: string, from: number): number {
    const lowerXml = xml.toLowerCase();
    const needle = '</' + name.toLowerCase();
    let cursor = from;
    while (cursor < xml.length) {
      const found = lowerXml.indexOf(needle, cursor);
      if (found < 0) {
        return -1;
      }
      // 确认是完整标签名（后面紧跟空白或 >），避免 `</title2>` 误配 `title`
      const after = found + needle.length;
      const ch = after < xml.length ? xml.charAt(after) : '>';
      if (ch === '>' || /\s/.test(ch)) {
        return found;
      }
      cursor = found + needle.length;
    }
    return -1;
  }

  /**
   * 取标签内的纯文本：对齐 XmlPullParser.nextText() 的语义——
   * 拼接所有子文本（嵌套标签本身丢掉、其文本保留），CDATA 原样取出，普通文本解码实体。
   */
  private static textOf(inner: string): string {
    if (inner.length === 0) {
      return '';
    }
    const parts: string[] = [];
    let cursor = 0;
    while (cursor < inner.length) {
      const open = inner.indexOf('<', cursor);
      if (open < 0) {
        parts.push(RssParserDefault.decodeEntities(inner.substring(cursor)));
        break;
      }
      if (open > cursor) {
        parts.push(RssParserDefault.decodeEntities(inner.substring(cursor, open)));
      }
      if (inner.startsWith('<![CDATA[', open)) {
        const close = inner.indexOf(']]>', open + 9);
        if (close < 0) {
          parts.push(inner.substring(open + 9));
          break;
        }
        // CDATA 不解码实体，原样保留（上游 XmlPullParser 同样原样给文本）
        parts.push(inner.substring(open + 9, close));
        cursor = close + 3;
        continue;
      }
      if (inner.startsWith('<!--', open)) {
        const close = inner.indexOf('-->', open + 4);
        cursor = close < 0 ? inner.length : close + 3;
        continue;
      }
      const tagEnd = RssParserDefault.findTagEnd(inner, open + 1);
      cursor = tagEnd < 0 ? inner.length : tagEnd + 1;
    }
    return parts.join('');
  }

  /** 解码常见 XML/HTML 实体；数字实体支持十进制与十六进制。 */
  private static decodeEntities(text: string): string {
    if (text.indexOf('&') < 0) {
      return text;
    }
    let result = text;
    result = result.replace(/&lt;/g, '<');
    result = result.replace(/&gt;/g, '>');
    result = result.replace(/&quot;/g, '"');
    result = result.replace(/&apos;/g, '\'');
    result = result.replace(/&nbsp;/g, ' ');
    result = result.replace(/&#(\d+);/g, (match: string, code: string): string => {
      const value = Number.parseInt(code, 10);
      return Number.isNaN(value) ? match : String.fromCharCode(value);
    });
    result = result.replace(/&#[xX]([0-9a-fA-F]+);/g, (match: string, code: string): string => {
      const value = Number.parseInt(code, 16);
      return Number.isNaN(value) ? match : String.fromCharCode(value);
    });
    // &amp; 必须最后替换，否则 `&amp;lt;` 会被二次解码成 `<`
    result = result.replace(/&amp;/g, '&');
    return result;
  }
}
