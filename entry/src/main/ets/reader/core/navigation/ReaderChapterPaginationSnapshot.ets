/**
 * 一章分页结果的紧凑快照：只记每页起始位置，不存整张页表。
 *
 * ## 上游对应
 * `feature/reader/core/navigation/ReaderChapterPaginationSnapshot.kt`（全文 22 行），逐字段对齐：
 * `data class ReaderChapterPaginationSnapshot(chapterIndex: Int, pageStarts: List<Int>,
 * contentEnd: Int, generation: Long)`，以及它的 6 个派生方法。
 *
 * ## 为什么本地也要一份
 * 本地阅读页的页表是 `LocalReaderPage[]`（`pages/LocalReaderPaginator.ets:269`），
 * 页对象里带行、列、下划线、胶囊等绘制产物，**只存 pageStarts 反推不出整页**。
 * 所以 `reader/ReaderChapterPageCache.ets` 缓存整张页表，而不是这个快照。
 *
 * 但「朗读会话」需要的东西恰好就是这一份紧凑快照：它只关心「章内第几页从哪个字符开始」，
 * 用来把朗读位置映射回页码、以及判定「同一章的分页是否还能复用」（`generation`）。
 * 上游 `ReadAloudBookSession.prepareChapter()` 构造的正是它：
 * `ReaderChapterPaginationSnapshot(chapter.index, pages.map(ReaderPageNavigator::pageStart),
 * source.semanticContent.length, request.generation)`。
 *
 * 所以这里按上游原样建一份**纯数据 + 纯函数**，供朗读会话使用，不替代页表缓存。
 */
import { LocalReaderPage } from '../../../pages/LocalReaderPaginator';

export interface ReaderChapterPaginationSnapshot {
  /** 章号（`LocalReaderPage.chapterIndex` 同口径）。 */
  chapterIndex: number;
  /** 每页的起始字符位置，长度即页数。 */
  pageStarts: number[];
  /** 本章正文结束位置（上游 `source.semanticContent.length`）。 */
  contentEnd: number;
  /** 排版轮次令牌：换章 / 改排版设置时自增，用来判定快照是否过期。 */
  generation: number;
}

/** 上游 `ReaderChapterPaginationSnapshot.pageCount`。 */
export function paginationPageCount(snapshot: ReaderChapterPaginationSnapshot): number {
  return snapshot.pageStarts.length;
}

/** 上游 `lastPageStart`：没有页时返回 `undefined`（Kotlin 的 `lastOrNull()`）。 */
export function paginationLastPageStart(snapshot: ReaderChapterPaginationSnapshot): number | undefined {
  if (snapshot.pageStarts.length === 0) { return undefined; }
  return snapshot.pageStarts[snapshot.pageStarts.length - 1];
}

/**
 * 上游 `pageIndex(chapterPosition)`：
 * `pageStarts.indexOfLast { it <= chapterPosition }.coerceAtLeast(0).coerceAtMost((size - 1).coerceAtLeast(0))`。
 *
 * 注意 `coerceAtMost` 的上界是 `(size - 1).coerceAtLeast(0)`：空页表时上界是 0，
 * 于是返回 0 而不是 -1——调用方拿到的永远是合法下标，空表由 `pageStart()` 返回 undefined 兜底。
 */
export function paginationPageIndex(snapshot: ReaderChapterPaginationSnapshot, chapterPosition: number): number {
  const starts: number[] = snapshot.pageStarts;
  let found: number = -1;
  for (let index = 0; index < starts.length; index++) {
    const start = starts[index];
    if (start !== undefined && start <= chapterPosition) { found = index; }
  }
  const lower = found < 0 ? 0 : found;
  const upper = Math.max(0, starts.length - 1);
  return Math.min(lower, upper);
}

/** 上游 `pageStart(pageIndex)`：越界返回 `undefined`（Kotlin `getOrNull`）。 */
export function paginationPageStart(snapshot: ReaderChapterPaginationSnapshot,
  pageIndex: number): number | undefined {
  if (pageIndex < 0 || pageIndex >= snapshot.pageStarts.length) { return undefined; }
  return snapshot.pageStarts[pageIndex];
}

/** 上游 `nextPageStart(chapterPosition)`。 */
export function paginationNextPageStart(snapshot: ReaderChapterPaginationSnapshot,
  chapterPosition: number): number | undefined {
  return paginationPageStart(snapshot, paginationPageIndex(snapshot, chapterPosition) + 1);
}

/** 上游 `previousPageStart(chapterPosition)`。 */
export function paginationPreviousPageStart(snapshot: ReaderChapterPaginationSnapshot,
  chapterPosition: number): number | undefined {
  return paginationPageStart(snapshot, paginationPageIndex(snapshot, chapterPosition) - 1);
}

/**
 * 从本地页表构造快照（对齐上游 `pages.map(ReaderPageNavigator::pageStart)`）。
 *
 * `contentEnd` 由调用方给：本地页对象带 `endPosition`，但上游取的是
 * `source.semanticContent.length`（语义正文长度），两者在「末页末尾」上等价，
 * 取语义正文长度更稳——末页可能因分页留白而 `endPosition` 略小于全文。
 */
export function buildPaginationSnapshot(pages: LocalReaderPage[], chapterIndex: number,
  contentEnd: number, generation: number): ReaderChapterPaginationSnapshot {
  const starts: number[] = [];
  for (let index = 0; index < pages.length; index++) {
    const page = pages[index];
    if (page === undefined) { continue; }
    starts.push(page.startPosition);
  }
  return { chapterIndex: chapterIndex, pageStarts: starts, contentEnd: contentEnd, generation: generation };
}
