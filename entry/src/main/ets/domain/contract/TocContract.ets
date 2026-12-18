// 目录页契约层：UiState / Intent / Effect。
//
// 对齐上游 `ui/book/toc/TocViewModel.kt`（1141 行）：
// - `TocUiState`（上游 `TocUiState` + `TocActionState` 的业务子集）
// - `CatalogChapter`（上游 `TocItemUi` 的展示子集）
// - `TocIntent`（对齐上游 26 变体中由页面内部状态/派生逻辑承担的部分）
// - `TocEffect`（上游 `TocEffect.ShowMessage`）
//
// 边界说明：本容器只收页面**内部**业务 @State（章节行、派生目录行、折叠卷、
// 搜索词、多选态、下载状态）与它们的派生逻辑；`showWordCount`/`ascending`/
// `useTitleReplacement`/`isSplitLongChapter` 等由父级 Index 持有的 @Prop 以及
// 「更新目录/反转/替换规则/拆分长章」等写盘行为仍走页面已有的父级回调
// （本地架构差异：VM 由父级持有，页面是宿主，见 docs/CODE-CONVENTIONS.md）。
import { BookChapter } from '../../model/Book';
import { DownloadState } from '../../bookSource/ChapterDownloadQueue';

/** 目录行的展示子集（对齐上游 `TocItemUi`：id/title/isVolume/tocLevel/wordCount）。 */
export interface CatalogChapter {
  title: string;
  index: number;
  isVolume: boolean;
  isInVolume: boolean;
  /** 卷标题 0、卷内章节 1，与上游 `tocLevel` 同口径。 */
  tocLevel: number;
  /** 本章预存字数，空串表示该章没有预存字数。 */
  wordCount: string;
}

/**
 * 目录页内部业务状态。
 * 对齐上游 `TocUiState`（book/chapters/collapsedVolumes）+ `TocActionState`
 * （items/searchKey/selectedIds）中由页面自身承担的部分。
 */
export interface TocUiState {
  /** 从 chapters 表读一次的章节行（对应上游 `originalChapters`）。 */
  chapterRows: BookChapter[];
  /** 按搜索词/折叠/排序算一次的目录行（对应上游 `uiState.action.items` 派生值）。 */
  chapterView: CatalogChapter[];
  /** 已折叠的卷头章节下标（对应上游 `collapsedVolumes`）。 */
  collapsedVolumes: Set<number>;
  /** 目录搜索词（对应上游 `TocActionState.searchKey`）。 */
  query: string;
  /** 多选模式（对应上游 selectionMode，上游由 selected 非空派生）。 */
  selectionMode: boolean;
  /** 已选中的章节下标（对应上游 `TocActionState.selectedIds`）。 */
  selectedChapterIndexes: Set<number>;
  /** 每章下载状态（对应上游 `TocItemUi.downloadState`，键为章节下标）。 */
  chapterDownloadStates: Map<number, DownloadState>;
}

/** 空状态（对齐上游 data class 默认值）。 */
export function emptyTocUiState(): TocUiState {
  const state: TocUiState = {
    chapterRows: [],
    chapterView: [],
    collapsedVolumes: new Set<number>(),
    query: '',
    selectionMode: false,
    selectedChapterIndexes: new Set<number>(),
    chapterDownloadStates: new Map<number, DownloadState>()
  };
  return state;
}

/**
 * 一条 Intent。上游每种 Intent 携带字段不同，这里用可空字段并集承载，
 * 各 kind 只读自己那几个（与上游 `when` 分支一一对应）。
 */
export interface TocIntent {
  kind: TocIntentKind;
  /** 章节下标（ToggleVolume/ToggleSelection/EnterSelectionMode/DownloadChapter）。 */
  index: number;
  /** 搜索词（SetSearchQuery）。 */
  query: string;
}

/** 收敛后的 Intent 种类（对齐上游 `TocIntent`，只列页面内部状态/派生逻辑承担的部分）。 */
export type TocIntentKind =
  | 'LoadBook'
  | 'SetSearchQuery'
  | 'ToggleVolume'
  | 'ExpandAllVolumes'
  | 'CollapseAllVolumes'
  | 'EnterSelectionMode'
  | 'ToggleSelection'
  | 'ClearSelection'
  | 'SelectAll'
  | 'InvertSelection'
  | 'SelectFromLast'
  | 'AddBookmarksForSelected'
  | 'DownloadSelected'
  | 'DeleteAssignmentsForSelected'
  | 'DeleteAudioDownloadsForSelected'
  | 'DownloadChapter';

/** 造一条 Intent：只填 `kind` 与该 kind 需要的字段，其余保持默认。 */
export function tocIntent(kind: TocIntentKind): TocIntent {
  const intent: TocIntent = { kind: kind, index: -1, query: '' };
  return intent;
}

/** Effect 种类（上游只有 `TocEffect.ShowMessage`）。 */
export type TocEffectKind = 'ShowMessage';

/** 一条 Effect。`ShowMessage` 带上游的 message。 */
export interface TocEffect {
  kind: TocEffectKind;
  message: string;
}

/** 造一条 ShowMessage Effect（对齐上游 `TocViewModel.showMessage`）。 */
export function showTocMessage(message: string): TocEffect {
  const effect: TocEffect = { kind: 'ShowMessage', message: message };
  return effect;
}
