/**
 * 朗读定位用的页表算法（纯函数）
 *
 * 批12 判据③：这三个方法原先在 `pages/ReaderPage.ets` 里，但方法体只做页表遍历
 * 与算术，不碰 UI 状态。按判据「引擎代码全部在 reader/core/ 下」搬到这里，
 * 页面侧保留同名方法转发（朗读/翻页的调用点与 Host 接口签名都不变）。
 *
 * 搬迁纪律：算式与提前返回条件逐字照抄，只把 `this.xxx` 改成入参。
 * 上游锚点（`BaseReadAloudService.kt:2137-2149` 等）原样保留。
 */

import { LocalReaderPage } from '../../../pages/LocalReaderPaginator';
import { pageStart } from '../navigation/ReaderPageIdentity';

/**
 * 页内正文首行的章内字符位置。严格对齐上游 `ReaderPageNavigator.pageStart`(:267-275)：
 * 取页内「非标题元素」的最小 startPosition。本地标题行 titleLine=true 且 startPosition=0，
 * 与正文不同坐标空间，不能当页首，否则朗读定位会被拖进标题坐标。全标题页回退到
 * page.startPosition（对应上游 start==Int.MAX 时返回 0）。
 */
export function readerPageBodyStart(page: LocalReaderPage): number {
  // B-101 已接入：判定收敛到 ReaderPageIdentity.pageStart（上游 ReaderPageNavigator.kt:261-275），
  // 不再在这里另写一套「跳过标题行取最小起点」。
  const start = pageStart(page);
  return start === undefined ? page.startPosition : start;
}

/**
 * 对齐上游 `BaseReadAloudService.findReadAloudPageIndex`(:2137-2149)：
 * 从本章第一页起，只要朗读位置超过下一章内页的 pageStart（排除标题）就往后翻。
 * chapterPages 是本章各页在页表里的下标，按章内页序排列。
 */
export function readerFindReadAloudPageOrdinal(pages: LocalReaderPage[], chapterPosition: number,
  chapterPages: number[]): number {
  if (chapterPages.length === 0) { return 0; }
  let ordinal = 0;
  while (ordinal + 1 < chapterPages.length) {
    const nextIdx = chapterPages[ordinal + 1] ?? -1;
    const nextPage = pages[nextIdx];
    if (nextPage === undefined) { break; }
    if (chapterPosition > readerPageBodyStart(nextPage)) { ordinal++; } else { break; }
  }
  return ordinal;
}

/** `readerChapterPageStartVp` 的入参：把页面侧的读状态与控制器调用摊平成显式值。 */
export interface ReaderChapterPageStartInput {
  /** 页表（窗口表，含邻章页）。 */
  pages: LocalReaderPage[];
  /** 当前页下标。 */
  currentPageIndex: number;
  /** 当前章号（页面 `getChapterIndex()` 的结果）。 */
  chapterIndex: number;
  /** 正文可用高度（vp），即页面 `getBodyContentHeight(headerReserve, footerReserve)`。 */
  bodyHeight: number;
}

/**
 * 章内第 chapterOrdinal 页「正文首行」的绝对位移（vp）。对齐上游
 * syncReaderToPlaybackPage → chapter.pageStart(pageIndex)：朗读跨页时把可见页定位到
 * 目标页正文首行（排除标题），页内不连续滚动。
 * - 目标页之前的章内页：累加整页 extent（滚动栈里页与页紧挨）；
 * - 目标页本身：只累加正文首行之前那几行（标题行）的高度，使正文首行落在视口顶部。
 * extent 口径与 seekReaderScrollAbsolute / readerScrollAbsoluteOffset 一致。
 */
export function readerChapterPageStartVp(input: ReaderChapterPageStartInput, chapterOrdinal: number): number {
  const pages = input.pages;
  const current = pages[input.currentPageIndex];
  const currentChapter = current?.chapterIndex ?? input.chapterIndex;
  const bodyHeight = input.bodyHeight;
  let startVp = 0;
  let order = 0;
  for (let index = 0; index < pages.length && order <= chapterOrdinal; index++) {
    const page = pages[index];
    if (page === undefined || (page.chapterIndex ?? 0) !== currentChapter) { continue; }
    if (order < chapterOrdinal) {
      let used = 0;
      for (const line of page.lines) {
        used += line.verticalSpaceBefore + line.height + line.paragraphSpacingAfter;
      }
      if (page.titleOnly && used <= 0) { used = Math.max(1, bodyHeight); }
      startVp += Math.max(1, used);
    } else {
      const bodyStart = readerPageBodyStart(page);
      for (const line of page.lines) {
        if (line.titleLine === true || line.startPosition >= bodyStart) { break; }
        startVp += line.verticalSpaceBefore + line.height + line.paragraphSpacingAfter;
      }
    }
    order++;
  }
  return startVp;
}

/**
 * 真实章节数：目录缓存里有标题就按标题数，否则按书籍章节数字段，再兜底 1。
 *
 * @param cachedChapterTitles 目录缓存里的章节标题（`appContainer().book.cachedChapterTitles(book)`）
 * @param chapterCountField 书籍的 `chapterCount` 原始字段（可能是空串或非数字）
 */
export function readerRealChapterCount(cachedChapterTitles: string[], chapterCountField: string): number {
  if (cachedChapterTitles.length > 0) {
    return cachedChapterTitles.length;
  }
  const count = Number(chapterCountField ?? '');
  return Number.isInteger(count) && count > 0 ? count : 1;
}

/**
 * 收集本章各页在页表里的下标（按章内页序）。朗读定位每次都要这份列表：
 * 上游 `BaseReadAloudService.findReadAloudPageIndex`(:2137-2149) 也是先筛本章页再逐页比。
 */
export function readerChapterPageIndices(pages: LocalReaderPage[], chapterIndex: number): number[] {
  const chapterPages: number[] = [];
  for (let i = 0; i < pages.length; i++) {
    const pg = pages[i];
    if (pg !== undefined && (pg.chapterIndex ?? 0) === chapterIndex) { chapterPages.push(i); }
  }
  return chapterPages;
}
