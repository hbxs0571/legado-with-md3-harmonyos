/**
 * 正文编辑域的状态契约。
 *
 * 逐项对齐上游 `ui/book/read/ReadContentEditContract.kt`（22 行，全文）。
 * 上游注释：该域由 `ReadContentEditDelegate` 独立持有，**不再以 6 个平铺字段挂在
 * `ReadBookUiState` 上**；sheet 的开合仍由 `ReadBookUiState.sheetStack` 统一持有。
 * 因此本文件同样只有 UiState，没有 Intent / Effect。
 */
export interface ContentEditUiState {
  loading: boolean;
  /**
   * 编辑器正文；`bodyOnly` 打开时非正文片段已折叠成 `〔图片1〕` 这类占位标记。
   */
  text: string;
  /**
   * 章名编辑框：`chapters.title` 原值。
   *
   * 上游注释明确「原样回写，避免把转换后的显示名写进库里」——
   * 编辑框里显示与保存的都是库值，简繁转换只发生在渲染层。
   */
  chapterTitle: string;
  /** 仅显示正文：图片/富文本/分页标记以占位符显示，保存时原样写回。 */
  bodyOnly: boolean;
  cursorOffset: number;
  isLocalTxt: boolean;
  saveToSource: boolean;
}

/** 上游 `ContentEditUiState()` 的默认值。 */
export function emptyContentEditUiState(): ContentEditUiState {
  return {
    loading: false,
    text: '',
    chapterTitle: '',
    bodyOnly: false,
    cursorOffset: 0,
    isLocalTxt: false,
    saveToSource: false
  };
}
