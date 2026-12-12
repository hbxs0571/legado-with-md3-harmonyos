/**
 * 阅读页版面度量（纯函数）
 *
 * 批12 判据③：这些函数原先都是 `pages/ReaderPage.ets` 的方法，但方法体里不碰任何
 * 页面生命周期或 UI 状态——输入全来自显式参数，输出是数值。留在页面上等于把引擎
 * 代码放在壳层，所以按判据「引擎代码全部在 reader/core/ 下」搬到这里。
 *
 * 搬迁纪律：算式逐字照抄，只把 `this.xxx` 改成入参；注释里的上游锚点原样保留。
 */

import { LocalReaderPage } from '../../../pages/LocalReaderPaginator';

/**
 * 状态栏占位高度（vp）。
 *
 * 对齐上游 `ui/book/read/ReaderContentAvoidancePolicy.kt:30-48` 的 statusPlaceholderGone 分支：
 * 占位存在时正文顶部让开一整条状态栏，hideStatusBar 打开时让位归零、正文上移贴顶。
 *
 * 与页眉是两件事，必须叠加：页眉是「画在让位区之下的一条装饰」，状态栏占位是「让位区本身」。
 * 上游 `LegacyReaderChapterPaginator.kt:267` 的 paddingTopPx = paddingTop + contentPaddingTop + headerExtent
 * 就是这个叠加关系。
 *
 * 读 TYPE_SYSTEM 的 topRect.height 后 px2vp 广播，与上游 statusBarTopPx 同源同口径。
 * 它由 getWindowAvoidArea 采样、不是逐帧跟随可见性——菜单开关不会改这个值，
 * 所以不会引入「开关菜单整章重排」。
 *
 * @param hideStatusBar 是否隐藏状态栏（上游 statusPlaceholderGone 的另一半 inMultiWindow 本地不存在）
 * @param appTopInset 采样到的状态栏高度（vp）
 */
export function readerStatusBarReserve(hideStatusBar: boolean, appTopInset: number): number {
  // 上游 statusPlaceholderGone = hideStatusBar || inMultiWindow。
  // 本地没有多窗口形态（docs/PROJECT.md 范围之外），只判 hideStatusBar。
  if (hideStatusBar) { return 0; }
  // 取整到 0.5vp：状态栏高度是设备常数，亚像素抖动会让分页键每帧变化、反复重排。
  return Math.max(0, Math.round(appTopInset * 2) / 2);
}

/** `calculateReaderBottomJustifyGaps` 的入参：把页面侧的读状态摊平成显式值。 */
export interface ReaderBottomJustifyInput {
  /** 列数（页面 `resolveReaderColumnCount()` 的结果，调用方保证 ≥1）。 */
  columns: number;
  /** 是否开启底部对齐（上游 `ReadBookConfig.textBottomJustify`）。 */
  textBottomJustify: boolean;
  /** 当前是否连续滚动档（滚动档没有「页底」概念）。 */
  canvasScroll: boolean;
  /** 页表（窗口表，含邻章页）。 */
  pages: LocalReaderPage[];
  /** 当前页下标。 */
  currentPageIndex: number;
  /** 页高（vp）。 */
  pageHeight: number;
  /** 行高（vp）。 */
  lineHeight: number;
  /** 标题预留行数。 */
  titleReservedLines: number;
}

/**
 * 逐列的底部对齐位移（上游 `ReaderPaginator.justifyColumnBottom()`）。
 *
 * 上游按列各算一份：每列有自己的行数与剩余高度，把整页行数混在一起摊分会让
 * 短的那一列被推下去。返回数组长度 = 列数；不需要对齐时返回全 0。
 */
export function calculateReaderBottomJustifyGaps(input: ReaderBottomJustifyInput): number[] {
  const columns = Math.max(1, input.columns);
  const zeros: number[] = [];
  for (let index = 0; index < columns; index++) { zeros.push(0); }
  if (!input.textBottomJustify) { return zeros; }
  // 连续滚动没有「页底」这个概念：页高就是内容高，把剩余高度摊进行间会把
  // 下一章的行推到本页已有的行上（画布按 extent 堆叠，靠位移区分页）。
  if (input.canvasScroll) { return zeros; }
  const page = input.pages[input.currentPageIndex];
  if (page === undefined || page.titleOnly || page.lines.length <= 1) { return zeros; }
  const result: number[] = [];
  for (let column = 0; column < columns; column++) {
    let columnLines = 0;
    let usedHeight = 0;
    let lastHeight = 0;
    let lastImageOnly = false;
    for (let index = 0; index < page.lines.length; index++) {
      const line = page.lines[index];
      if (line === undefined) { continue; }
      const lineColumn = page.lineColumns.length > index ? (page.lineColumns[index] ?? 0) : 0;
      if (lineColumn !== column) { continue; }
      columnLines++;
      usedHeight += line.verticalSpaceBefore + line.height + line.paragraphSpacingAfter;
      lastHeight = line.height;
      lastImageOnly = line.imageOnly;
    }
    if (columnLines <= 1 || lastImageOnly) { result.push(0); continue; }
    // 标题已进块流，页容量里已经扣过标题高度，这里不再二次扣预留。
    const surplus = input.pageHeight - usedHeight;
    // 上游两条提前返回：剩余高度还够一行（或为负）就不摊分
    if (surplus <= 0 || surplus >= lastHeight + input.lineHeight) { result.push(0); continue; }
    result.push(surplus / (columnLines - 1));
  }
  return result;
}

/** 阅读页背景图的 Image 源：空路径返回空串，其余补 `file://`。 */
export function readerBackgroundImageSource(path: string): string {
  if (path.length === 0) { return ''; }
  return path.startsWith('file://') ? path : `file://${path}`;
}

/** 阅读页背景图不透明度：百分比钳到 0..1。 */
export function readerBackgroundImageAlpha(percent: number): number {
  return Math.max(0, Math.min(1, percent / 100));
}

/**
 * 快速标记卡片宽度：上游 MarkingSelectionMenu.kt:99 `windowSize.width.toDp() - 32.dp`。
 * 阅读页的可用宽度就是 readerContentWidth，两侧各留 16vp 边距。
 *
 * @param readerContentWidth 正文区宽度（vp）；未就绪（≤0）时按 360 兜底。
 */
export function readerQuickMarkPanelWidth(readerContentWidth: number): number {
  const available = readerContentWidth > 0 ? readerContentWidth : 360;
  return Math.max(220, available - 32);
}
