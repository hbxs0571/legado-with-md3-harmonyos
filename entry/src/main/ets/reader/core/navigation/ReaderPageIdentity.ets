import {
  LocalReaderLine,
  LocalReaderLineItem,
  LocalReaderPage
} from '../../../pages/LocalReaderPaginator';

/**
 * 页身份与跨章页表定位的纯函数集合。
 *
 * 上游 `feature/reader/core/navigation/ReaderPageNavigator.kt:32-33` 的注释原文：
 *   "Page-table insertions, removals and same-id replacements must not reuse an old index."
 * 意思是：页表插入 / 删除 / 同 id 替换之后，旧数组下标不再有意义，必须按页身份
 * （`ReaderPageId(chapterIndex, pageIndex)`，`ReaderPage.kt:5`）重新查一次。
 *
 * 本地 `LocalReaderPage` 在页层批次 3 补上了可选的 `chapterIndex` / `pageIndex`
 * 两个身份字段（未填的旧页按 0/0 兜底），这里的函数都基于这两个字段工作：
 * - 批次 3：`rebasePageIndex`（页表变更后按身份重查下标）；
 * - 批次 4：`locateOrNull` / `chapterPosition` / `locateChapterPage` /
 *   `canTurnNext` / `canTurnPrevious`（页表跨章后的定位、章内页号换算、翻页边界）。
 *
 * 全部是零状态、零副作用的纯函数：`pages` 是「页表内下标 → 页」的有序数组，
 * `page.chapterIndex` / `page.pageIndex` 是页自身的身份，与数组下标是两回事——
 * 页表跨章后尤其不能混用。`ReaderCanvasWindow.of()` 按 `pages[pageIndex]` 取
 * 相邻四页，页表跨章后自然取到邻章页，故不需要改。
 */

/**
 * 页表变更后，用旧的「章号 + 章内页号」身份重新查新页表里的下标。
 *
 * 对齐上游 `ReaderPageNavigator.rebasePageIndex`（`:32-33`）与
 * `ReadBookController.kt:2949-2965` 的 `.indexOfFirst { ... }.takeIf { it >= 0 }`：
 * 返回匹配页在新 `pages` 里的数组下标；找不到（页被删、章被换出窗口）返回 `-1`，
 * 由调用方决定回退到哪一页，绝不复用旧下标。
 */
export function rebasePageIndex(
  pages: LocalReaderPage[], previousChapterIndex: number, previousPageIndex: number): number {
  for (let index = 0; index < pages.length; index++) {
    const page = pages[index];
    if (page === undefined) { continue; }
    const chapterIndex = page.chapterIndex ?? 0;
    const pageIndex = page.pageIndex ?? 0;
    if (chapterIndex === previousChapterIndex && pageIndex === previousPageIndex) {
      return index;
    }
  }
  // 对应上游 `.takeIf { it >= 0 }` 的 null 分支：身份已不在窗口里，不猜、不复用旧值。
  return -1;
}

/**
 * 当前页在「它所属的那一章」里的位置。
 *
 * 页表跨章（页层批次 4）后 `localReaderPages` 是窗口页表，数组下标不再是章内页号；
 * 页眉页脚、进度条、全书页码这些要显示「本章第几页 / 共几页」的地方都靠它现算。
 * 对齐上游 `ReaderPageNavigator.chapterPosition`（`:188-197`）返回的
 * `ReaderChapterPagePosition(chapterIndex, localIndex, chapterPages.size)`。
 */
export interface ReaderChapterPagePosition {
  chapterIndex: number;
  pageIndex: number;
  pageCount: number;
}

/**
 * 按章内字符坐标定位页下标；该章不在页表里返回 -1。
 *
 * 对齐上游 `ReaderPageNavigator.locateOrNull`（`:134-139`）：先按 chapterIndex 筛出
 * 该章的页，取最后一个 `pageStart <= chapterPosition` 的页，找不到则取该章第一页。
 * 上游注释（`:128-133`）强调「不把『未定位』折叠成 0，0 是全书首页的合法下标」，
 * 所以本函数返回 -1 表示「该章不在窗口里」，由调用方决定回退，绝不返回 0 冒充。
 *
 * 本地补一条：跳过 `titleOnly` 标题页（补查 A：标题行 startPosition 用 0 冒充正文
 * 坐标，让它参与比较会把 0% 定位拖进标题坐标空间）。与批次 4 之前
 * `ReaderPage.ets` 内联定位循环里 `if (page.titleOnly) { continue; }` 口径一致。
 */
export function locateOrNull(
  pages: LocalReaderPage[], chapterIndex: number, chapterPosition: number): number {
  let chapterFirst = -1;
  let located = -1;
  for (let index = 0; index < pages.length; index++) {
    const page = pages[index];
    if (page === undefined) { continue; }
    if ((page.chapterIndex ?? 0) !== chapterIndex) { continue; }
    if (page.titleOnly) { continue; }
    if (chapterFirst < 0) { chapterFirst = index; }
    // 同章页按章内页号升序，startPosition 随之单调不减；越过目标就可以停，
    // 对应批次 4 之前 `ReaderPage.ets` 内联定位循环里的 break（任务书 §批次 4）。
    if (page.startPosition > chapterPosition) { break; }
    located = index;
  }
  return located >= 0 ? located : chapterFirst;
}

/**
 * 页表内下标 → 该页所属章 + 章内页号 + 本章页数。
 *
 * 对齐上游 `ReaderPageNavigator.chapterPosition`（`:188-197`）：按页身份的
 * `chapterIndex` 筛出同章页，再按数组位置算章内序号（`indexOfFirst` 的本地等价）。
 * 页表内不存在该下标时返回 undefined，对应上游 `getOrNull(pageIndex) ?: return null`。
 */
export function chapterPosition(
  pages: LocalReaderPage[], pageIndex: number): ReaderChapterPagePosition | undefined {
  const page = pages[pageIndex];
  if (page === undefined) { return undefined; }
  const targetChapter = page.chapterIndex ?? 0;
  let localIndex = -1;
  let pageCount = 0;
  for (let index = 0; index < pages.length; index++) {
    const candidate = pages[index];
    if (candidate === undefined) { continue; }
    if ((candidate.chapterIndex ?? 0) !== targetChapter) { continue; }
    if (index === pageIndex) { localIndex = pageCount; }
    pageCount++;
  }
  if (localIndex < 0) { return undefined; }
  return { chapterIndex: targetChapter, pageIndex: localIndex, pageCount: pageCount };
}

/**
 * 按「章号 + 章内页号」定位页表内下标；该章不在页表里返回 -1。
 *
 * 对齐上游 `ReaderPageNavigator.locateChapterPage`（`:199-207`）：
 * `chapterPages[chapterPageIndex.coerceIn(chapterPages.indices)].index`。
 * `coerceIn` 的钳位让传入超大值即可拿到该章末页——向上翻章落章末就靠这一点，
 * 不需要调用方先数出本章有几页。
 */
export function locateChapterPage(
  pages: LocalReaderPage[], chapterIndex: number, chapterPageIndex: number): number {
  const chapterIndexes: number[] = [];
  for (let index = 0; index < pages.length; index++) {
    const page = pages[index];
    if (page === undefined) { continue; }
    if ((page.chapterIndex ?? 0) === chapterIndex) { chapterIndexes.push(index); }
  }
  if (chapterIndexes.length === 0) { return -1; }
  const clamped = Math.max(0, Math.min(chapterIndexes.length - 1, chapterPageIndex));
  return chapterIndexes[clamped] ?? -1;
}

/**
 * 能否往后翻：页表里还有下一页，或者还有下一章（由宿主换章）。
 *
 * 对齐上游 `ReaderPageNavigator.canTurnNext`（`:121-126`）的
 * `window.next != null || hasNextChapter`，以及 `:115-119` 的注释：邻章排版滞后时
 * 不能把「可翻的边界」误判成书末形成死端，放行要回到业务语义、把翻页交给宿主。
 * `window.next` 就是页表相邻的下一页（`ReaderPageNavigator.window` 按
 * `pages[pageIndex + 1]` 取），跨章页表下它可能是邻章的页——上游照放不误，
 * 换章落地由宿主在跨出当前章时触发，不在这里拦。
 */
export function canTurnNext(
  pages: LocalReaderPage[], pageIndex: number, hasNextChapter: boolean): boolean {
  return pages[pageIndex + 1] !== undefined || hasNextChapter;
}

/**
 * 能否往回翻：页表里还有上一页，或者还有上一章。
 * 对齐上游 `ReaderPageNavigator.canTurnPrevious`（`:124-126`）的
 * `window.previous != null || hasPreviousChapter`，`window.previous` 等价于
 * `pages[pageIndex - 1]` 存在。
 */
export function canTurnPrevious(
  pages: LocalReaderPage[], pageIndex: number, hasPreviousChapter: boolean): boolean {
  return (pageIndex > 0 && pages[pageIndex - 1] !== undefined) || hasPreviousChapter;
}
// ==== 上游 ReaderPageNavigator 纯函数面（B-101）====
// 上游 ReaderPageNavigator.kt:8-28 的三个 data class。`ReaderChapterPagePosition` 已在上文定义。

/** 上游 `ReaderNavigationResult`（:8-12）：翻页结果。`hitBoundary` = 目标越界被钳住。 */
export interface ReaderNavigationResult {
  pageIndex: number;
  hitBoundary: boolean;
}

/**
 * 上游 `ReaderPageContext`（:20-28）：一页的正文上下文（书签、朗读、TTS 分段都用它）。
 *
 * `chapterTitle` 上游挂在 `ReaderPage.chapterTitle` 上，本地页表不带章名，改为入参传入。
 * `contentStartPosition` / `anchorText` 在「本页只有标题」时为 undefined（上游 null）。
 */
export interface ReaderPageContext {
  chapterIndex: number;
  chapterTitle: string;
  startPosition: number;
  endPosition: number;
  text: string;
  contentStartPosition: number | undefined;
  anchorText: string | undefined;
}

/** 章内字符区间（首尾都含）。对齐上游 `IntRange`。 */
export interface ReaderPositionRange {
  first: number;
  last: number;
}

/**
 * 单个行内元素占据的章内字符区间。对齐上游 `ReaderPageNavigator.elementRange`（:277-283）：
 * - Text → `chapterPosition until (chapterPosition + value.length)`；
 * - Image / Spacer → 单点；
 * - 其余（Review / Action / RoleCast / BgmScene / ParagraphMarker / Rule）→ null。
 *
 * 本地对应：`kind === 'text'` 是 Text；`kind === 'image'` 是 Image（行内图也走这条）；
 * `roleCast` / `bgmScene` 是胶囊，上游同属 inline item 且 elementRange 无分支，故返回 undefined。
 */
export function lineItemRange(item: LocalReaderLineItem): ReaderPositionRange | undefined {
  if (item.kind === 'text') {
    return { first: item.startPosition, last: item.startPosition + Math.max(1, item.value.length) - 1 };
  }
  if (item.kind === 'image') {
    return { first: item.startPosition, last: item.startPosition };
  }
  return undefined;
}

/**
 * 一整行占据的章内字符区间。
 *
 * 上游没有「行」这一层（元素是逐字的 `ReaderElement.Text`），本地按行聚合：
 * 取行内所有可定位元素的最小起点与最大终点。两处本地语义要保留：
 * - 标题行（`titleLine === true`）返回 undefined——标题与正文是两套坐标空间
 *   （上游 `elementRange` 对 `emphasized` 的 Text 返回 null，注释见 `pageStart`）；
 * - 空行（`items` 为空，对应上游 `ReaderElement.Spacer`）退成单点。
 */
export function lineRange(line: LocalReaderLine): ReaderPositionRange | undefined {
  if (line.titleLine === true) { return undefined; }
  if (line.items.length === 0) {
    return { first: line.startPosition, last: line.startPosition };
  }
  let first = Number.MAX_SAFE_INTEGER;
  let last = -Number.MAX_SAFE_INTEGER;
  let found = false;
  for (const item of line.items) {
    const range = lineItemRange(item);
    if (range === undefined) { continue; }
    found = true;
    if (range.first < first) { first = range.first; }
    if (range.last > last) { last = range.last; }
  }
  if (!found) {
    // 整行只有胶囊（roleCast / bgmScene）：上游 elementRange 对这两类返回 null，
    // 但本地胶囊带章内位置，丢掉会让页首/段落定位把胶囊行当成不存在。
    return { first: line.startPosition, last: line.endPosition };
  }
  return { first: first, last: last };
}

/**
 * 页首的章内位置（排除标题）。对齐上游 `pageStart`（:261-275）。
 *
 * 返回 undefined 表示本页没有任何可定位的正文元素（全标题页）；上游此时返回 0。
 * 本地把「0」留给调用方决定——`ReaderPage.readerPageBodyStart` 需要退回 `page.startPosition`
 * （标题坐标空间），直接给 0 会把朗读定位拖进标题坐标。
 */
export function pageStart(page: LocalReaderPage): number | undefined {
  let start = Number.MAX_SAFE_INTEGER;
  for (const line of page.lines) {
    const range = lineRange(line);
    if (range === undefined) { continue; }
    if (range.first < start) { start = range.first; }
  }
  return start === Number.MAX_SAFE_INTEGER ? undefined : start;
}

/**
 * 章内位置是否落在本页覆盖的区间内。对齐上游 `containsChapterPosition`（:161-173）。
 * 正文区间半开、标题另一套坐标，所以这里只统计非标题行的最小/最大端点。
 */
export function containsChapterPosition(page: LocalReaderPage, chapterPosition: number): boolean {
  let start = Number.MAX_SAFE_INTEGER;
  let endInclusive = -Number.MAX_SAFE_INTEGER;
  for (const line of page.lines) {
    const range = lineRange(line);
    if (range === undefined) { continue; }
    if (range.first < start) { start = range.first; }
    if (range.last > endInclusive) { endInclusive = range.last; }
  }
  if (endInclusive === -Number.MAX_SAFE_INTEGER) { return false; }
  return chapterPosition >= start && chapterPosition <= endInclusive;
}

/**
 * 该章内位置所属的正文段落序号。对齐上游 `bodyParagraphAt`（:53-60）：
 * 同章内所有非标题、`paragraphIndex >= 0`、`chapterPosition <= 目标` 的元素里
 * 取 `chapterPosition` 最大的那个的 `paragraphIndex`。
 *
 * 本地 `paragraphOrdinal` 就是上游 `paragraphIndex`（配乐胶囊/角色胶囊与正文段共享编号）。
 */
export function bodyParagraphAt(
  pages: LocalReaderPage[], chapterIndex: number, chapterPosition: number): number | undefined {
  let bestOrdinal: number | undefined = undefined;
  let bestPosition = -Number.MAX_SAFE_INTEGER;
  for (const page of pages) {
    if ((page.chapterIndex ?? 0) !== chapterIndex) { continue; }
    for (const line of page.lines) {
      if (line.titleLine === true) { continue; }
      for (const item of line.items) {
        if (item.kind !== 'text') { continue; }
        const ordinal = item.paragraphOrdinal;
        if (ordinal === undefined || ordinal < 0) { continue; }
        if (item.startPosition > chapterPosition) { continue; }
        if (item.startPosition > bestPosition) {
          bestPosition = item.startPosition;
          bestOrdinal = ordinal;
        }
      }
    }
  }
  return bestOrdinal;
}

/**
 * 加载交接期保留的页集合。对齐上游 `retainChapterWindow`（:35-43）：
 * 保留目标章前后各一章的页，外加正在显示的章。
 */
export function retainChapterWindow(
  pages: LocalReaderPage[], chapterIndex: number, displayedChapterIndex: number | undefined): LocalReaderPage[] {
  const retained: LocalReaderPage[] = [];
  for (const page of pages) {
    const pageChapter = page.chapterIndex ?? 0;
    if ((pageChapter >= chapterIndex - 1 && pageChapter <= chapterIndex + 1) ||
      (displayedChapterIndex !== undefined && pageChapter === displayedChapterIndex)) {
      retained.push(page);
    }
  }
  return retained;
}

/**
 * 当前页两侧「书里存在、页表里还没有」的邻章号。对齐上游 `missingAdjacentChapters`（:82-92）。
 *
 * 本地占位页判据是 `messageText !== undefined`（对应上游 `isPlaceholder`）。
 * 判定不看邻章正文是否已缓存：正文已缓存、只差排版恰恰最容易读到章末。
 */
export function missingAdjacentChapters(
  pages: LocalReaderPage[], pageIndex: number, chapterCount: number): number[] {
  const page = pages[pageIndex];
  if (page === undefined || page.messageText !== undefined) { return []; }
  const chapterIndex = page.chapterIndex ?? 0;
  const candidates: number[] = [chapterIndex - 1, chapterIndex + 1];
  const missing: number[] = [];
  for (const chapter of candidates) {
    if (chapter < 0 || chapter >= chapterCount) { continue; }
    let present = false;
    for (const candidate of pages) {
      if ((candidate.chapterIndex ?? 0) === chapter) { present = true; break; }
    }
    if (!present) { missing.push(chapter); }
  }
  return missing;
}

/**
 * 章末第三槽是否需要「继续滑动以加载下一章…」兜底页。
 * 对齐上游 `needsSwipeTipNextPlus`（:101-102）：有下一章、第三槽存在、第四槽不存在。
 */
export function needsSwipeTipNextPlus(
  pages: LocalReaderPage[], pageIndex: number, hasNextChapter: boolean): boolean {
  return hasNextChapter && pages[pageIndex + 1] !== undefined && pages[pageIndex + 2] === undefined;
}

/**
 * 相对翻页。对齐上游 `move`（:104-108）：目标钳进页表范围，钳住即 `hitBoundary`。
 */
export function move(pages: LocalReaderPage[], pageIndex: number, delta: number): ReaderNavigationResult {
  if (pages.length === 0) { return { pageIndex: 0, hitBoundary: true }; }
  const requested = pageIndex + delta;
  const target = Math.max(0, Math.min(pages.length - 1, requested));
  return { pageIndex: target, hitBoundary: target !== requested };
}

/** 定位，未命中折回 0。对齐上游 `locate`（:141-142）——仅供「确定能接受 0」的调用方。 */
export function locate(pages: LocalReaderPage[], chapterIndex: number, chapterPosition: number): number {
  const located = locateOrNull(pages, chapterIndex, chapterPosition);
  return located >= 0 ? located : 0;
}

/**
 * 只在「该页真的覆盖目标位置」时才返回下标。对齐上游 `locateReadyPage`（:144-159）：
 * 流式分页期间最后一张页可能只是排到一半的残页，不能顶替尚未排出来的保存位置。
 */
export function locateReadyPage(
  pages: LocalReaderPage[], chapterIndex: number, chapterPosition: number,
  chapterStreaming: boolean): number | undefined {
  const index = locateOrNull(pages, chapterIndex, chapterPosition);
  if (index < 0) { return undefined; }
  if (!chapterStreaming) { return index; }
  const following = pages[index + 1];
  const hasFollowingPage = following !== undefined && (following.chapterIndex ?? 0) === chapterIndex;
  if (hasFollowingPage) { return index; }
  const page = pages[index];
  if (page !== undefined && containsChapterPosition(page, chapterPosition)) { return index; }
  return undefined;
}

/**
 * 排版完成后的落点。对齐上游 `locateAfterPagination`（:175-186）：
 * 先按章内位置定位；定位不到就按上一页身份重查（插页会改下标，不能复用旧下标）。
 */
export function locateAfterPagination(
  pages: LocalReaderPage[], chapterIndex: number, chapterPosition: number,
  previousChapterIndex: number | undefined, previousPageIndex: number | undefined): number | undefined {
  const located = locateOrNull(pages, chapterIndex, chapterPosition);
  if (located >= 0) { return located; }
  if (previousChapterIndex === undefined || previousPageIndex === undefined) { return undefined; }
  const rebased = rebasePageIndex(pages, previousChapterIndex, previousPageIndex);
  return rebased >= 0 ? rebased : undefined;
}

/**
 * 一页的正文上下文。对齐上游 `pageContext`（:209-259）。
 *
 * - `startPosition`：本页非标题元素的最小起点；
 * - `endPosition`：下一页同章页的最小起点（且必须大于本页起点），否则本页最大终点 + 1；
 * - `contentStartPosition` / `anchorText`：本页第一个正文段落（按 `paragraphOrdinal` 分组后
 *   起点最小的那段）的起点与拼接文字；
 * - 全页无正文元素、且没有标题行 → undefined（上游返回 null）。
 */
export function pageContext(
  pages: LocalReaderPage[], pageIndex: number, chapterTitle: string): ReaderPageContext | undefined {
  const page = pages[pageIndex];
  if (page === undefined) { return undefined; }
  let hasPosition = false;
  let start = 0;
  let contentEnd = 0;
  let hasTitleLine = false;
  for (const line of page.lines) {
    if (line.titleLine === true) { hasTitleLine = true; continue; }
    const range = lineRange(line);
    if (range === undefined) { continue; }
    if (!hasPosition) {
      hasPosition = true;
      start = range.first;
      contentEnd = range.last + 1;
    } else {
      if (range.first < start) { start = range.first; }
      if (range.last + 1 > contentEnd) { contentEnd = range.last + 1; }
    }
  }
  if (!hasPosition && !hasTitleLine) { return undefined; }

  let nextPageStart: number | undefined = undefined;
  const nextPage = pages[pageIndex + 1];
  if (nextPage !== undefined && (nextPage.chapterIndex ?? 0) === (page.chapterIndex ?? 0)) {
    for (const line of nextPage.lines) {
      if (line.titleLine === true) { continue; }
      const range = lineRange(line);
      if (range === undefined) { continue; }
      if (nextPageStart === undefined || range.first < nextPageStart) { nextPageStart = range.first; }
    }
  }
  if (nextPageStart !== undefined && nextPageStart <= start) { nextPageStart = undefined; }

  // 第一个正文段落：按 paragraphOrdinal 分组，取组内起点最小的那组。
  let firstParagraphOrdinal: number | undefined = undefined;
  let firstParagraphStart = Number.MAX_SAFE_INTEGER;
  for (const line of page.lines) {
    if (line.titleLine === true) { continue; }
    for (const item of line.items) {
      if (item.kind !== 'text') { continue; }
      const ordinal = item.paragraphOrdinal;
      if (ordinal === undefined || ordinal < 0) { continue; }
      if (item.startPosition < firstParagraphStart) {
        firstParagraphStart = item.startPosition;
        firstParagraphOrdinal = ordinal;
      }
    }
  }
  let anchorText: string | undefined = undefined;
  if (firstParagraphOrdinal !== undefined) {
    const pieces: string[] = [];
    for (const line of page.lines) {
      if (line.titleLine === true) { continue; }
      for (const item of line.items) {
        if (item.kind !== 'text') { continue; }
        if (item.paragraphOrdinal !== firstParagraphOrdinal) { continue; }
        pieces.push(item.value);
      }
    }
    const joined = pieces.join('').trim();
    if (joined.length > 0) { anchorText = joined; }
  }

  const endPosition = nextPageStart !== undefined ? nextPageStart : Math.max(contentEnd, start + 1);
  return {
    chapterIndex: page.chapterIndex ?? 0,
    chapterTitle: chapterTitle,
    startPosition: start,
    endPosition: endPosition,
    text: page.lines.length === 0 ? '' : pageContextText(page),
    contentStartPosition: firstParagraphOrdinal === undefined ? undefined : firstParagraphStart,
    anchorText: anchorText
  };
}

/** 页正文拼接（对齐上游 `page.text`：上游分页期就在累 `pageText`，本地按行现拼）。 */
function pageContextText(page: LocalReaderPage): string {
  const pieces: string[] = [];
  for (const line of page.lines) {
    if (line.items.length === 0) { continue; }
    for (const item of line.items) {
      if (item.kind !== 'text') { continue; }
      pieces.push(item.value);
    }
    pieces.push('\n');
  }
  return pieces.join('');
}
