/**
 * 划线 / 高亮笔记域的状态契约。
 *
 * 逐项对齐上游 `ui/book/read/MarkingContract.kt`（33 行，全文）。
 * 该域**无独立屏幕**，只承载一次「选中文段 → 配置样式/备注 → 保存」的临时会话，
 * 所以只有 UiState，**没有 Intent / Effect**（上游同样没有）。
 */
import { BookMarking } from '../../data/entities/BookMarking';
import { Bookmark } from '../../data/entities/Bookmark';
import { ReaderHighlightRule } from '../../model/ReaderHighlightRule';
import { TextProcessStyle } from '../model/BookContentProcessModels';

/**
 * 上游 `:19-33 MarkingUiState`（7 字段）。
 *
 * 字段语义逐条照抄上游注释：
 * - `selection`：当前选中的文段，与普通书签同构；
 * - `editing`：同一锚点已有的标记，再次选中划线时预填样式与备注进入编辑模式；
 * - `highlightRules`：供 Sheet 复用样式预设；
 * - `loading`：编辑模式异步加载标记期间的占位，避免 Sheet 先空再弹内容；
 * - `inlineMode`：选中文段浮层拥有本次编辑会话时为真；
 * - `previewStyle`：浮层内预览样式，**画在选区上、不重新分页**；
 * - `inlineDirty`：发生过一次浮层内保存，关闭时需刷新一次已落盘的分页快照。
 */
export interface MarkingUiState {
  selection: Bookmark | undefined;
  editing: BookMarking | undefined;
  highlightRules: ReaderHighlightRule[];
  loading: boolean;
  inlineMode: boolean;
  previewStyle: TextProcessStyle | undefined;
  inlineDirty: boolean;
}

/** 上游 `MarkingUiState()` 的默认值：全部为空 / false。 */
export function emptyMarkingUiState(): MarkingUiState {
  return {
    selection: undefined,
    editing: undefined,
    highlightRules: [],
    loading: false,
    inlineMode: false,
    previewStyle: undefined,
    inlineDirty: false
  };
}
