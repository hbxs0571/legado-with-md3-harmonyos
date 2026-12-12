// 批12：逐图排版参数解析（对齐上游 `legacy/LegacyReaderImageOptionsResolver.kt`，81 行）。
//
// 上游把这个解析放在 `legacy/` 层，理由是「源串 JSON 解析留在旧输入边界，Canvas 内核只收
// 类型化参数」（该文件头注释原话）。本地同样把它留在排版入口，不渗进分页算法。
//
// ## 源串形状
//
// 图片源串由「地址」+ 可选「,{json}」组成，两者用**逗号**分隔，逗号两侧可有空白：
//
//     a.jpg,{"style":"FULL","width":"80%","click":"...","js":"..."}
//
// 上游分隔符正则 `paramPattern = Regex("\\s*,\\s*(?=\\{)")`
// （`legado-with-MD3/app/src/main/java/io/legado/app/model/analyzeRule/AnalyzeUrl.kt:799`）。
// 本地正文里图片标记的形态是 `[[EPUB_IMAGE:uri;参数段]]`——**分号之后整段**就是这里的
// 「,{json}」的内容（不含前导逗号），见 `ReaderContentSegmenter` 的切分正则。
//
// ## 为什么 style 的判据分两条路径
//
// 上游两条旧路径对「文字嵌入」的判定并不一致（该文件 `:26-29` 注释）：
// - HTML（`setTypeHtml`）用 `iStyle?.uppercase() == "TEXT"`，**不区分大小写**；
// - 纯文本（`getTextChapter`）用字面量 `iStyle == "text" || iStyle == "TEXT"`，
//   于是 `"Text"`、`"TEXT "` 这类拼写会走「按整图排版」。
// 所以解析器必须知道自己是替哪条路径解析，才能给出与旧版相同的结果。
import {
  READER_ALIGNMENT_CENTER,
  READER_ALIGNMENT_END,
  READER_ALIGNMENT_START,
  ReaderImageLayoutMode,
  ReaderImageOptions,
  ReaderInlineImagePlaceholder
} from '../core/layout/ReaderImageOptions';

/** 与 `Book.imgStyleText` 一致；这里不引入数据层依赖，靠调用点传入同样取值。 */
const IMG_STYLE_TEXT: string = 'TEXT';
const IMG_STYLE_TEXT_LOWERCASE: string = 'text';

/**
 * 源串里「地址」与「参数」之间的分隔符。
 *
 * 上游是 `\s*,\s*(?=\{)`——逗号后必须紧跟 `{`，这样地址里含逗号（部分站点的防盗链参数）
 * 不会被误切。这里逐字照抄。
 */
const PARAM_SEPARATOR: RegExp = /\s*,\s*(?=\{)/;

/** 解析出来的键值对表；键保持原样，查找时再做大小写不敏感匹配。 */
type ImageSourceParams = Record<string, string>;

/**
 * 从图片源串里取出参数表。
 *
 * @param source 图片源串（地址，或地址 + `,{json}`，或本地标记的分号参数段）
 * @returns 键值对表；没有参数段或 JSON 解析失败时返回 `undefined`
 */
export function readerImageSourceParams(source: string): ImageSourceParams | undefined {
  if (source.length === 0) {
    return undefined;
  }
  // 本地 `[[EPUB_IMAGE:uri;参数]]` 的分号段：先把分号之后整段当成参数体。
  // 上游没有这个形态（它只有逗号形态），这是本地标记格式的适配，不是新增语义：
  // 分号后的内容原本就被所有解析点丢弃，这里只是把它接到上游同一条解析路径上。
  const semicolonIndex = source.indexOf(';');
  let body: string | undefined = undefined;
  if (semicolonIndex >= 0) {
    body = source.substring(semicolonIndex + 1).trim();
  } else {
    const separator = PARAM_SEPARATOR.exec(source);
    if (separator !== null) {
      body = source.substring(separator.index + separator[0].length).trim();
    }
  }
  if (body === undefined || body.length === 0 || !body.startsWith('{')) {
    return undefined;
  }
  try {
    const parsed: object = JSON.parse(body) as object;
    if (parsed === null || typeof parsed !== 'object') {
      return undefined;
    }
    const record = parsed as Record<string, Object>;
    const result: ImageSourceParams = {};
    const keys: string[] = Object.keys(record);
    for (let index = 0; index < keys.length; index++) {
      const key = keys[index];
      if (key === undefined) {
        continue;
      }
      const value = record[key];
      // 上游 `GSON.fromJsonObject<Map<String, String>>` 只接受字符串值；
      // 数字/布尔值在这里一并转成字符串，等价于 Gson 的宽松转换。
      if (typeof value === 'string') {
        result[key] = value as string;
      } else if (typeof value === 'number' || typeof value === 'boolean') {
        result[key] = String(value);
      }
    }
    return result;
  } catch (error) {
    return undefined;
  }
}

/** 大小写不敏感取值，对齐上游 `Map<String, String>.valueIgnoreCase`。 */
function valueIgnoreCase(params: ImageSourceParams, name: string): string | undefined {
  const direct = params[name];
  if (direct !== undefined) {
    return direct;
  }
  const keys: string[] = Object.keys(params);
  const lower = name.toLowerCase();
  for (let index = 0; index < keys.length; index++) {
    const key = keys[index];
    if (key !== undefined && key.toLowerCase() === lower) {
      return params[key];
    }
  }
  return undefined;
}

/** 两条旧路径对「文字嵌入」的判据不同，见文件头说明。 */
function textIsInline(rawStyle: string, htmlParagraph: boolean): boolean {
  if (htmlParagraph) {
    return rawStyle.toUpperCase() === IMG_STYLE_TEXT;
  }
  return rawStyle === IMG_STYLE_TEXT || rawStyle === IMG_STYLE_TEXT_LOWERCASE;
}

/**
 * 解析一张图的排版参数，对齐上游 `LegacyReaderImageOptionsResolver.resolve`。
 *
 * @param source 图片源串
 * @param htmlParagraph 该图是否来自 HTML 段落（`<usehtml>`）；决定 `TEXT` 的判定口径
 * @returns 参数对象；源串里没有参数段时返回 `undefined`（由调用方回落书级配置）
 */
export function resolveReaderImageOptions(source: string,
  htmlParagraph: boolean): ReaderImageOptions | undefined {
  const params = readerImageSourceParams(source);
  if (params === undefined) {
    return undefined;
  }
  const rawStyle = valueIgnoreCase(params, 'style');
  const style = rawStyle === undefined ? undefined : rawStyle.toUpperCase();
  const width = valueIgnoreCase(params, 'width');

  let layoutMode: ReaderImageLayoutMode | null = null;
  if (rawStyle !== undefined) {
    if (textIsInline(rawStyle, htmlParagraph)) {
      layoutMode = ReaderImageLayoutMode.INLINE;
    } else if (style === 'FULL') {
      layoutMode = ReaderImageLayoutMode.FULL_WIDTH;
    } else if (style === 'SINGLE') {
      layoutMode = ReaderImageLayoutMode.SINGLE_PAGE;
    } else {
      layoutMode = ReaderImageLayoutMode.STANDALONE;
    }
  }

  // 宽：以 `%` 结尾的当比例，否则当 px；两者都要求 > 0（上游 `takeIf { it > 0f }`）。
  let requestedWidthPx: number | null = null;
  let requestedWidthFraction: number | null = null;
  if (width !== undefined) {
    if (width.endsWith('%')) {
      const fraction = Number.parseFloat(width.substring(0, width.length - 1)) / 100;
      if (!Number.isNaN(fraction) && fraction > 0) {
        requestedWidthFraction = fraction;
      }
    } else {
      const px = Number.parseFloat(width);
      if (!Number.isNaN(px) && px > 0) {
        requestedWidthPx = px;
      }
    }
  }

  // 对齐：单图 style 存在就只用它（不是 LEFT/RIGHT 即居中，**不**回落到书级）；
  // 缺失时才交回书级（上游 `:40-41` 注释）。
  let horizontalAlignment: number | null = null;
  if (style === 'LEFT') {
    horizontalAlignment = READER_ALIGNMENT_START;
  } else if (style === 'RIGHT') {
    horizontalAlignment = READER_ALIGNMENT_END;
  } else if (rawStyle !== undefined) {
    horizontalAlignment = READER_ALIGNMENT_CENTER;
  }

  // 动作：`pclick` 优先于 `click`，空串当没配。
  let action: string | null = null;
  const pclick = valueIgnoreCase(params, 'pclick');
  const click = valueIgnoreCase(params, 'click');
  if (pclick !== undefined && pclick.trim().length > 0) {
    action = pclick;
  } else if (click !== undefined && click.trim().length > 0) {
    action = click;
  }

  // 占位字只是纯文本路径的概念：`"text"` 用 `袮`、`"TEXT"` 用 `꧁`。
  // 旧 HTML 路径的行内图宽来自 ImageSpan 的 advance（没有占位字），这里取纯文本默认的 `袮`。
  const inlinePlaceholder = (!htmlParagraph && rawStyle === IMG_STYLE_TEXT)
    ? ReaderInlineImagePlaceholder.REVIEW
    : ReaderInlineImagePlaceholder.SRC_REPLACE;

  const options: ReaderImageOptions = {
    layoutMode: layoutMode,
    requestedWidthPx: requestedWidthPx,
    requestedWidthFraction: requestedWidthFraction,
    horizontalAlignment: horizontalAlignment,
    action: action,
    inlinePlaceholder: inlinePlaceholder
  };
  return options;
}

/** 取源串里的 `js` 脚本，对齐上游 `LegacyReaderImageOptionsResolver.legacyScript`。 */
export function readerImageLegacyScript(source: string): string | undefined {
  const params = readerImageSourceParams(source);
  if (params === undefined) {
    return undefined;
  }
  const script = valueIgnoreCase(params, 'js');
  if (script === undefined || script.trim().length === 0) {
    return undefined;
  }
  return script;
}

/**
 * 该动作是否是段落规则协议，对齐上游 `isParagraphRuleAction`。
 *
 * 这类动作需要 ParagraphRule 的规则和变量宿主，不能当书源 JS 执行。
 */
export function isReaderParagraphRuleAction(action: string): boolean {
  const trimmed = action.trimStart();
  return trimmed.startsWith('paragraphRule:') || trimmed.startsWith('rule:');
}
