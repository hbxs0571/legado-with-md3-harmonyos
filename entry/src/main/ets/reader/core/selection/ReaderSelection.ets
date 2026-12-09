/**
 * 选区模型：锚点 + 焦点双端点，标题与正文两套坐标空间。
 *
 * 对齐上游 `core/selection/ReaderSelection.kt`（273 行）：
 * - 选区由 `anchor` / `focus` 两个端点组成，两端各自带「是否标题」与「所属章」，
 *   派生出的 `start` / `endInclusive` 按文档顺序（章 → 标题在前 → 位置）排序，
 *   所以同一个选区既能正向拖也能反向拖，绘制与取词不必各写一套。
 * - 标题与正文是**独立**的坐标空间：标题段在本地分页器里位置恒为 0，
 *   与正文 0 号位置重叠，靠 `isTitle` 这一维区分（上游 `comparePosition`
 *   在「两侧标题性不同」时直接判标题在前）。
 * - 滚动模式的连续堆叠允许 focus 落到邻章页（上游 `focusChapterIndex`），
 *   anchor 始终在当前章。
 *
 * 本地与上游的表达差异：上游端点位置是 `ReaderElement.Text.chapterPosition`（含端点），
 * 本地画布用的是「左闭右开」的 `[start, end)` 区间。两者在边界处差一，所以本模块内部
 * 一律按上游的**含端点**语义存 `focus`，由 `selectionEndExclusive()` 换成开区间给画布用。
 */
import { LocalReaderLineItem, LocalReaderPage } from '../../../pages/LocalReaderPaginator';

/** 选区端点（上游 `ReaderSelectionEndpoint`）。 */
export enum ReaderSelectionEndpoint {
  ANCHOR = 0,
  FOCUS = 1
}

/** 选区状态（上游 `ReaderSelection` 的六个字段）。 */
export interface ReaderSelectionState {
  /** anchor 所在章。 */
  chapterIndex: number;
  /** 锚点位置（含端点语义）。 */
  anchor: number;
  /** 焦点位置（含端点语义）。 */
  focus: number;
  /** 锚点是否落在标题坐标空间。 */
  anchorIsTitle: boolean;
  /** 焦点是否落在标题坐标空间。 */
  focusIsTitle: boolean;
  /** focus 所在章；分页模式恒等于 `chapterIndex`。 */
  focusChapterIndex: number;
}

/** 造一个选区：默认两端同章、同坐标空间（上游 `ReaderSelection(...)` 的默认参数）。 */
export function createReaderSelection(chapterIndex: number, anchor: number, focus: number,
  isTitle: boolean = false, focusChapterIndex: number = chapterIndex): ReaderSelectionState {
  return {
    chapterIndex: chapterIndex,
    anchor: anchor,
    focus: focus,
    anchorIsTitle: isTitle,
    focusIsTitle: isTitle,
    focusChapterIndex: focusChapterIndex
  };
}

/**
 * 文档顺序比较（上游 `comparePosition`）：先比章，再比「标题 / 正文」这一维
 * （标题恒在正文前），最后比位置。
 */
export function compareSelectionPosition(leftChapter: number, leftIsTitle: boolean, left: number,
  rightChapter: number, rightIsTitle: boolean, right: number): number {
  if (leftChapter !== rightChapter) {
    return leftChapter < rightChapter ? -1 : 1;
  }
  if (leftIsTitle === rightIsTitle) {
    if (left === right) {
      return 0;
    }
    return left < right ? -1 : 1;
  }
  return leftIsTitle ? -1 : 1;
}

/** 选区是否正向（anchor 在 focus 之前或同点）。 */
export function selectionForward(state: ReaderSelectionState): boolean {
  return compareSelectionPosition(state.chapterIndex, state.anchorIsTitle, state.anchor,
    state.focusChapterIndex, state.focusIsTitle, state.focus) <= 0;
}

/** 起点所在章。 */
export function selectionStartChapterIndex(state: ReaderSelectionState): number {
  return selectionForward(state) ? state.chapterIndex : state.focusChapterIndex;
}

/** 终点所在章。 */
export function selectionEndChapterIndex(state: ReaderSelectionState): number {
  return selectionForward(state) ? state.focusChapterIndex : state.chapterIndex;
}

/** 起点是否落在标题坐标空间。 */
export function selectionStartIsTitle(state: ReaderSelectionState): boolean {
  return selectionForward(state) ? state.anchorIsTitle : state.focusIsTitle;
}

/** 终点是否落在标题坐标空间。 */
export function selectionEndIsTitle(state: ReaderSelectionState): boolean {
  return selectionForward(state) ? state.focusIsTitle : state.anchorIsTitle;
}

/** 起点位置（含端点语义）。 */
export function selectionStart(state: ReaderSelectionState): number {
  return selectionForward(state) ? state.anchor : state.focus;
}

/** 终点位置（含端点语义）。 */
export function selectionEndInclusive(state: ReaderSelectionState): number {
  return selectionForward(state) ? state.focus : state.anchor;
}

/** 终点位置换成画布用的开区间（本地 `[start, end)`）。 */
export function selectionEndExclusive(state: ReaderSelectionState): number {
  return selectionEndInclusive(state) + 1;
}

/** 选区是否含标题（上游 `includesTitle`）。 */
export function selectionIncludesTitle(state: ReaderSelectionState): boolean {
  return state.anchorIsTitle || state.focusIsTitle;
}

/**
 * 正文起点（上游 `bodyStart`）：两端都在标题里就没有正文起点；
 * 含标题时正文从 0 开始（标题占满正文坐标之前的位置）；否则就是选区起点。
 */
export function selectionBodyStart(state: ReaderSelectionState): number | undefined {
  if (state.anchorIsTitle && state.focusIsTitle) {
    return undefined;
  }
  if (selectionIncludesTitle(state)) {
    return 0;
  }
  return selectionStart(state);
}

/** 元素是否落在选区内（上游 `ReaderSelection.contains`）。 */
export function selectionContains(state: ReaderSelectionState, item: LocalReaderLineItem,
  pageChapterIndex: number): boolean {
  const itemIsTitle = item.titleFontScale !== undefined;
  const position = item.startPosition;
  const fromStart = compareSelectionPosition(pageChapterIndex, itemIsTitle, position,
    selectionStartChapterIndex(state), selectionStartIsTitle(state), selectionStart(state));
  if (fromStart < 0) {
    return false;
  }
  const toEnd = compareSelectionPosition(pageChapterIndex, itemIsTitle, position,
    selectionEndChapterIndex(state), selectionEndIsTitle(state), selectionEndInclusive(state));
  return toEnd <= 0;
}

/** 移动起点（上游 `moveStart`）：正向时改 anchor，反向时改 focus。 */
export function selectionMoveStart(state: ReaderSelectionState, position: number,
  isTitle: boolean = false, chapter: number = selectionStartChapterIndex(state)): ReaderSelectionState {
  if (selectionForward(state)) {
    return {
      chapterIndex: chapter,
      anchor: position,
      focus: state.focus,
      anchorIsTitle: isTitle,
      focusIsTitle: state.focusIsTitle,
      focusChapterIndex: state.focusChapterIndex
    };
  }
  return {
    chapterIndex: state.chapterIndex,
    anchor: state.anchor,
    focus: position,
    anchorIsTitle: state.anchorIsTitle,
    focusIsTitle: isTitle,
    focusChapterIndex: chapter
  };
}

/** 移动终点（上游 `moveEnd`）：正向时改 focus，反向时改 anchor。 */
export function selectionMoveEnd(state: ReaderSelectionState, position: number,
  isTitle: boolean = false, chapter: number = selectionEndChapterIndex(state)): ReaderSelectionState {
  if (selectionForward(state)) {
    return {
      chapterIndex: state.chapterIndex,
      anchor: state.anchor,
      focus: position,
      anchorIsTitle: state.anchorIsTitle,
      focusIsTitle: isTitle,
      focusChapterIndex: chapter
    };
  }
  return {
    chapterIndex: chapter,
    anchor: position,
    focus: state.focus,
    anchorIsTitle: isTitle,
    focusIsTitle: state.focusIsTitle,
    focusChapterIndex: state.focusChapterIndex
  };
}

/** 视觉起点是哪个端点（上游 `visualStartEndpoint`）。 */
export function selectionVisualStartEndpoint(state: ReaderSelectionState): ReaderSelectionEndpoint {
  return selectionForward(state) ? ReaderSelectionEndpoint.ANCHOR : ReaderSelectionEndpoint.FOCUS;
}

/** 视觉终点是哪个端点（上游 `visualEndEndpoint`）。 */
export function selectionVisualEndEndpoint(state: ReaderSelectionState): ReaderSelectionEndpoint {
  return selectionForward(state) ? ReaderSelectionEndpoint.FOCUS : ReaderSelectionEndpoint.ANCHOR;
}

/** 按端点身份移动（上游 `moveEndpoint`）：拖把手时用它，不受正反向影响。 */
export function selectionMoveEndpoint(state: ReaderSelectionState, endpoint: ReaderSelectionEndpoint,
  position: number, isTitle: boolean = false,
  chapter: number = endpoint === ReaderSelectionEndpoint.ANCHOR ? state.chapterIndex : state.focusChapterIndex):
  ReaderSelectionState {
  if (endpoint === ReaderSelectionEndpoint.ANCHOR) {
    return {
      chapterIndex: chapter,
      anchor: position,
      focus: state.focus,
      anchorIsTitle: isTitle,
      focusIsTitle: state.focusIsTitle,
      focusChapterIndex: state.focusChapterIndex
    };
  }
  return {
    chapterIndex: state.chapterIndex,
    anchor: state.anchor,
    focus: position,
    anchorIsTitle: state.anchorIsTitle,
    focusIsTitle: isTitle,
    focusChapterIndex: chapter
  };
}

/**
 * 选区至少保留一个字符：本地画布按 `[start, end)` 画高亮与把手，
 * 零长选区拿不到任何矩形（表现为「有菜单但看不见选区」）。
 * 上游靠 View 的手势阈值保证不会出现零长，本地在模型层兜住。
 */
export function selectionEnsureOrder(state: ReaderSelectionState): ReaderSelectionState {
  if (selectionStart(state) <= selectionEndInclusive(state)) {
    return state;
  }
  return selectionMoveEnd(state, selectionStart(state));
}

/** 命中元素时的选区（上游 `ReaderSelectionPolicy.start`）。 */
export function selectionStartAt(chapterIndex: number, item: LocalReaderLineItem,
  offset: number): ReaderSelectionState {
  const position = item.startPosition + Math.max(0, offset);
  return createReaderSelection(chapterIndex, position, position, item.titleFontScale !== undefined);
}

/** 命中整词时的选区（上游 `ReaderSelectionPolicy.startWord` 的落点部分）。 */
export function selectionStartWordAt(chapterIndex: number, item: LocalReaderLineItem,
  wordStart: number, wordEnd: number): ReaderSelectionState {
  const isTitle = item.titleFontScale !== undefined;
  const anchor = item.startPosition + Math.max(0, wordStart);
  const focus = item.startPosition + Math.max(0, wordEnd - 1);
  return createReaderSelection(chapterIndex, anchor, focus, isTitle);
}

/**
 * 拖动焦点（上游 `ReaderSelectionPolicy.extend`）。
 *
 * `allowChapterCrossing` 只在滚动模式传 true：视口里堆叠的就是当前页与下一章首页。
 * 分页模式保持单章，与旧 View 的 `last = if (isScroll) 2 else 0` 一致。
 */
export function selectionExtend(state: ReaderSelectionState, item: LocalReaderLineItem,
  pageChapterIndex: number, allowChapterCrossing: boolean = false): ReaderSelectionState {
  if (!allowChapterCrossing && state.chapterIndex !== pageChapterIndex) {
    return state;
  }
  const isTitle = item.titleFontScale !== undefined;
  return {
    chapterIndex: state.chapterIndex,
    anchor: state.anchor,
    focus: item.startPosition,
    anchorIsTitle: state.anchorIsTitle,
    focusIsTitle: isTitle,
    focusChapterIndex: pageChapterIndex
  };
}

/**
 * 选区取词（上游 `selectedText(pages)`）：按文档顺序拼命中元素，
 * 换章、换坐标空间或换段时补一个换行。
 *
 * 上游用 `paragraphIndex` 判「换段」；本地 item 没有段号，只有行级 `titleLine`
 * 与胶囊的 `paragraphOrdinal`。这里用「换行」在两个地方补齐：换章、换坐标空间，
 * 以及同一行内出现胶囊（胶囊带 `paragraphOrdinal`，说明跨到另一段）。
 */
export function selectionSelectedText(state: ReaderSelectionState, pages: LocalReaderPage[]): string {
  interface Hit {
    chapterIndex: number;
    isTitle: boolean;
    position: number;
    value: string;
    paragraphOrdinal: number;
  }
  const hits: Hit[] = [];
  const seen: Set<string> = new Set<string>();
  for (const page of pages) {
    const chapterIndex = page.chapterIndex ?? 0;
    for (const line of page.lines) {
      for (const item of line.items) {
        if (item.kind !== 'text') {
          continue;
        }
        if (!selectionContains(state, item, chapterIndex)) {
          continue;
        }
        const isTitle = item.titleFontScale !== undefined;
        const key = `${chapterIndex}|${isTitle ? 1 : 0}|${item.startPosition}|${item.value}`;
        if (seen.has(key)) {
          continue;
        }
        seen.add(key);
        hits.push({
          chapterIndex: chapterIndex,
          isTitle: isTitle,
          position: item.startPosition,
          value: item.value,
          paragraphOrdinal: item.paragraphOrdinal ?? -1
        });
      }
    }
  }
  hits.sort((left: Hit, right: Hit): number => {
    if (left.chapterIndex !== right.chapterIndex) {
      return left.chapterIndex - right.chapterIndex;
    }
    if (left.isTitle !== right.isTitle) {
      return left.isTitle ? -1 : 1;
    }
    return left.position - right.position;
  });
  let text = '';
  let previous: Hit | undefined = undefined;
  for (const hit of hits) {
    if (previous !== undefined) {
      const crossedChapter = previous.chapterIndex !== hit.chapterIndex;
      const crossedSpace = previous.isTitle !== hit.isTitle;
      const crossedParagraph = previous.paragraphOrdinal >= 0 && hit.paragraphOrdinal >= 0 &&
        previous.paragraphOrdinal !== hit.paragraphOrdinal;
      if (crossedChapter || crossedSpace || crossedParagraph) {
        text += '\n';
      }
    }
    text += hit.value;
    previous = hit;
  }
  return text;
}
