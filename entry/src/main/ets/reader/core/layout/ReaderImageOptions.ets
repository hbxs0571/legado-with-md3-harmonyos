// 批12：逐图排版参数（对齐上游 `ReaderChapterBlockMeasurer.kt` 的图片段类型）。
//
// 上游把「单张图怎么排」从书级 `imageStyle` 里拆出来，做成每条图片源串自带的一小段 JSON：
// 正文里写作 `<img src="a.jpg,{&quot;style&quot;:&quot;FULL&quot;}">`，源串与参数之间用逗号分隔。
// 分页层对每张图先查这段参数，查不到才回落到书级 `imageStyle`。
//
// 本地此前只有书级 `imageStyle` 一条路径（见 `LocalReaderPaginator.ets` 的三处
// `normalizedImageStyle`），逐图参数整层缺失——正文里 `[[EPUB_IMAGE:uri;…]]` 的分号段
// 在所有解析点都被直接丢弃。本文件补齐类型与解析，消费点见 `LocalReaderPaginator`。

/**
 * 图片排版模式，对齐上游 `ReaderImageLayoutMode`（`ReaderChapterBlockMeasurer.kt:44`）。
 *
 * - `AUTO`：没配，由测量层按尺寸判断行内还是独立成块
 * - `INLINE`：与文字同行（行内图）
 * - `STANDALONE`：独立成块，但不强制占满整页
 * - `FULL_WIDTH`：独立成块且横向撑满正文宽
 * - `SINGLE_PAGE`：独占一整页（图片书）
 */
export enum ReaderImageLayoutMode {
  AUTO = 'AUTO',
  INLINE = 'INLINE',
  STANDALONE = 'STANDALONE',
  FULL_WIDTH = 'FULL_WIDTH',
  SINGLE_PAGE = 'SINGLE_PAGE'
}

/**
 * 行内图的占位字，对齐上游 `ReaderInlineImagePlaceholder`
 * （`ReaderChapterBlockMeasurer.kt:51`）。
 *
 * 行内图的「宽」不是字号，而是占位字在**本段**字体下的实际 advance。三个值分别对应
 * 上游旧实现里的三种插入来源。
 */
export enum ReaderInlineImagePlaceholder {
  /** 旧 `srcReplaceChar`（`袮`）：书级 `imgStyleText`、单图 style 精确为 `"text"`。 */
  SRC_REPLACE = '\u888E',
  /** 旧 `reviewChar`（`꧁`）：仅单图 style 精确为 `"TEXT"`（段评图标）。 */
  REVIEW = '\uA9C1',
  /** 框架给 `ImageSpan` 插入的对象替换字符，只用于旧 HTML 行末特例。 */
  OBJECT_REPLACEMENT = '\uFFFC'
}

/**
 * 单张图的排版参数，对齐上游 `ReaderImageOptions`（`ReaderChapterBlockMeasurer.kt:68`）。
 *
 * 每个字段为 `null` 都表示「这张图没配」，由排版层回落到书级配置——不是「配成零」。
 */
export interface ReaderImageOptions {
  /** 排版模式；`null` 表示源串里没有 `style` 键。 */
  layoutMode: ReaderImageLayoutMode | null;
  /** 以 px 为单位的请求宽；`null` 表示没配或配的是百分比。 */
  requestedWidthPx: number | null;
  /** 以正文宽为基准的比例（0..1）；`null` 表示没配或配的是 px。 */
  requestedWidthFraction: number | null;
  /** 横向对齐：-1 未指定 / 0 起始 / 1 居中 / 2 末端，对齐本地 `alignment` 值域。 */
  horizontalAlignment: number | null;
  /** 点击动作（上游 `pclick` 优先于 `click`）；`null` 表示没配。 */
  action: string | null;
  /** 行内图用哪个占位字量宽。 */
  inlinePlaceholder: ReaderInlineImagePlaceholder;
}

/** 对齐本地 `alignment` 值域的「未指定」。 */
export const READER_ALIGNMENT_UNSPECIFIED: number = -1;
/** 起始对齐（上游 `ReaderTextAlignment.START`）。 */
export const READER_ALIGNMENT_START: number = 0;
/** 居中对齐（上游 `ReaderTextAlignment.CENTER`）。 */
export const READER_ALIGNMENT_CENTER: number = 1;
/** 末端对齐（上游 `ReaderTextAlignment.END`）。 */
export const READER_ALIGNMENT_END: number = 2;
