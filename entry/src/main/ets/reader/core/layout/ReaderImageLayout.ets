// 批12：单张图的排版决策（对齐上游 `ReaderChapterBlockMeasurer.kt:694 resolveImageLayout`）。
//
// 上游把「这张图到底行内还是整图、对齐在哪、用哪个占位字」收在一个纯函数里，行内源与
// 独立图两个分支共用同一份决策。本地此前把这段逻辑散在 `LocalReaderPaginator` 的三个
// `paginate` 变体里（三处逐字重复的 `normalizedImageStyle` 判断），且只认书级 `imageStyle`。
//
// ## 上游的两条路径规则并不一致（`ReaderChapterBlockMeasurer.kt:678-693` 原文）
//
// **纯文本（`getTextChapter` 的 `else` 分支）**
// - 书级 `imgStyleText` 固定用 `srcReplaceChar`（`袮`）占位，单图 JSON 的布局参数**不覆盖
//   书级**，但按参考项目保留其点击动作。
// - 否则单图 style 才能覆盖书级；TEXT 只认字面量 `"text"`/`"TEXT"`，`"Text"` 走整图。
//
// **HTML 段落（`setTypeHtml`）**
// - 不受书级短路影响：书级 `imageStyle` 只是「单图 style 缺失」时的 fallback。
// - 单图 style 用 `iStyle?.uppercase() == "TEXT"`（不区分大小写）判内联。
// - src 里没有 `,{...}` 时直接按书级样式整图排版：**不做 <80px 自动行内**。
//
// 这两条不一致是旧版的真实行为，不是可以「顺手统一」的瑕疵——统一了就会让一批书源
// 的段评图从整图变行内（或反过来），所以逐条照搬。
import {
  READER_ALIGNMENT_CENTER,
  ReaderImageLayoutMode,
  ReaderImageOptions,
  ReaderInlineImagePlaceholder
} from './ReaderImageOptions';

/** 书级 `imageStyle` 的三档取值（对齐上游 `Book.imgStyleText` / `imgStyleFull` / `imgStyleSingle`）。 */
const BOOK_IMAGE_STYLE_TEXT: string = 'TEXT';
const BOOK_IMAGE_STYLE_FULL: string = 'FULL';
const BOOK_IMAGE_STYLE_SINGLE: string = 'SINGLE';

/**
 * 书级 `imageStyle` → 排版模式，对齐上游 `LegacyReaderChapterPaginator.kt:148-153`。
 *
 * `DEFAULT`（以及任何其它取值）都落到 `AUTO`——由下面的尺寸阈值决定行内还是整图。
 */
export function readerImageLayoutModeOfBookStyle(bookImageStyle: string): ReaderImageLayoutMode {
  const style = bookImageStyle.toUpperCase();
  if (style === BOOK_IMAGE_STYLE_TEXT) {
    return ReaderImageLayoutMode.INLINE;
  }
  if (style === BOOK_IMAGE_STYLE_FULL) {
    return ReaderImageLayoutMode.FULL_WIDTH;
  }
  if (style === BOOK_IMAGE_STYLE_SINGLE) {
    return ReaderImageLayoutMode.SINGLE_PAGE;
  }
  return ReaderImageLayoutMode.AUTO;
}

/**
 * 书级 `imageStyle` → 整图水平对齐，对齐上游 `LegacyReaderChapterPaginator.kt:155-159`。
 *
 * 只有 `LEFT` / `RIGHT` 有值，其余返回 `undefined`——表示「书级没指定，交给下游兜底居中」。
 */
export function readerImageBookAlignmentOf(bookImageStyle: string): number | undefined {
  const style = bookImageStyle.toUpperCase();
  if (style === 'LEFT') {
    return 0;
  }
  if (style === 'RIGHT') {
    return 2;
  }
  return undefined;
}

/** 单张图的最终排版决策，对齐上游 `ReaderResolvedImageLayout`（`:672-676`）。 */
export interface ReaderResolvedImageLayout {
  /** 最终排版模式。 */
  mode: ReaderImageLayoutMode;
  /** 行内图用哪个占位字量宽（只对 INLINE 有意义）。 */
  placeholder: ReaderInlineImagePlaceholder;
  /** 整图水平对齐（本地值域：0 起始 / 1 居中 / 2 末端）。 */
  alignment: number;
}

/**
 * 决定一张图怎么排，逐条对齐上游 `ReaderChapterBlockMeasurer.kt:694-724`。
 *
 * @param options 这张图的逐图参数；`undefined` 表示源串里没有参数段
 * @param htmlParagraph 是否来自 HTML 段落（`<usehtml>`）
 * @param bookImageStyle 书级 `imageStyle`
 * @param bookImageAlignment 书级整图对齐（0 起始 / 1 居中 / 2 末端）；`undefined` 表示
 *   调用点没算，退回从 `bookImageStyle` 反推（两者等价，见 `readerImageBookAlignmentOf`）
 * @param imagePageBreakBefore 书级是否「图前断页」
 * @param imagePageBreakAfter 书级是否「图后断页」
 */
export function resolveReaderImageLayout(options: ReaderImageOptions | undefined,
  htmlParagraph: boolean, bookImageStyle: string,
  bookImageAlignment: number | undefined = undefined,
  imagePageBreakBefore: boolean = false, imagePageBreakAfter: boolean = false): ReaderResolvedImageLayout {
  const bookMode = readerImageLayoutModeOfBookStyle(bookImageStyle);
  // 上游 `ReaderChapterBlockMeasurer.kt:710`/`:722` 用的是 paginator 算好传进来的
  // `imageAlignment`（`LegacyReaderChapterPaginator.kt:155-159`），内部不再反推。
  // 本地保留了反推兜底：朗读侧重排等路径拿不到书级对齐时仍能给出同一结果。
  const bookAlignment = bookImageAlignment !== undefined
    ? bookImageAlignment
    : readerImageBookAlignmentOf(bookImageStyle);

  // ① 纯文本路径的书级短路：书级就是「文字嵌入」时，逐图参数不覆盖布局（只保留点击动作）。
  if (!htmlParagraph && bookMode === ReaderImageLayoutMode.INLINE) {
    return {
      mode: ReaderImageLayoutMode.INLINE,
      placeholder: ReaderInlineImagePlaceholder.SRC_REPLACE,
      alignment: READER_ALIGNMENT_CENTER
    };
  }

  // ② HTML 段落且这张图没有参数段：旧 `setTypeImage(imageStyle)` 直接整图，
  //    不做「小图自动行内」。对齐只认书级，书级没指定就居中。
  if (htmlParagraph && options === undefined) {
    return {
      mode: ReaderImageLayoutMode.STANDALONE,
      placeholder: ReaderInlineImagePlaceholder.SRC_REPLACE,
      alignment: bookAlignment ?? READER_ALIGNMENT_CENTER
    };
  }

  // ③ 其余：逐图参数优先；没有参数段时按书级模式，
  //    书级同时要求图前图后断页时升为整页独占。
  let mode: ReaderImageLayoutMode;
  if (options !== undefined && options.layoutMode !== null) {
    mode = options.layoutMode;
  } else if (imagePageBreakBefore && imagePageBreakAfter) {
    mode = ReaderImageLayoutMode.SINGLE_PAGE;
  } else {
    mode = bookMode;
  }

  return {
    mode: mode,
    placeholder: options !== undefined ? options.inlinePlaceholder : ReaderInlineImagePlaceholder.SRC_REPLACE,
    // 旧版对齐取自「有效样式」：单图 style 优先，缺失才回落书级，都没有则居中。
    alignment: (options !== undefined && options.horizontalAlignment !== null)
      ? options.horizontalAlignment
      : (bookAlignment ?? READER_ALIGNMENT_CENTER)
  };
}

/**
 * 这张图是否独立成块（而非行内），对齐上游 `ReaderChapterBlockMeasurer.kt:467-472`。
 *
 * 判据：模式不是 INLINE，且满足任一——
 * - 模式显式是 STANDALONE / FULL_WIDTH / SINGLE_PAGE；
 * - 图的宽或高达到书级「整图阈值」（默认 80px）。
 *
 * 最后两条就是「小图自动嵌入」的逆判据：AUTO 模式下的小图走行内。
 */
export function isReaderStandaloneImage(mode: ReaderImageLayoutMode,
  imageWidthPx: number, imageHeightPx: number, standaloneThresholdPx: number): boolean {
  if (mode === ReaderImageLayoutMode.INLINE) {
    return false;
  }
  if (mode === ReaderImageLayoutMode.STANDALONE || mode === ReaderImageLayoutMode.FULL_WIDTH ||
    mode === ReaderImageLayoutMode.SINGLE_PAGE) {
    return true;
  }
  return imageWidthPx >= standaloneThresholdPx || imageHeightPx >= standaloneThresholdPx;
}

/**
 * 请求宽（`width` 参数）折算成实际 px，对齐上游 `:461-464`。
 *
 * 比例形式以正文可用宽为基准，px 形式直接用；两者都没有时返回 `undefined`（保持原宽）。
 */
export function readerImageRequestedWidthPx(options: ReaderImageOptions | undefined,
  availableWidthPx: number): number | undefined {
  if (options === undefined) {
    return undefined;
  }
  if (options.requestedWidthFraction !== null && availableWidthPx > 0) {
    return availableWidthPx * options.requestedWidthFraction;
  }
  if (options.requestedWidthPx !== null) {
    return options.requestedWidthPx;
  }
  return undefined;
}
