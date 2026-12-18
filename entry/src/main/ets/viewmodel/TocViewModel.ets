/**
 * 目录页状态容器（阶段B「补状态容器到103个」）。
 *
 * 对齐上游 `ui/book/toc/TocViewModel.kt`（1141 行）：上游 `TocUiState` +
 * `TocActionState` 的业务子集、`TocIntent` 收敛后的 17 类、`TocEffect.ShowMessage`，
 * 单一 `onIntent` 入口。派生逻辑（章节行过滤/折叠/逆序/标题替换）对齐上游
 * `filterData` 是 `uiState` 派生值的口径——输入不变就不重算。
 *
 * ## 与页面的边界（本地架构差异，见 docs/CODE-CONVENTIONS.md）
 * - 上游 VM 由父级 Compose 持有；本地 CatalogPage 是宿主，本身持有 VM。
 * - 由父级 Index 传入的 @Prop（`book`/`showWordCount`/`ascending`/
 *   `useTitleReplacement`/`isSplitLongChapter`）与写盘行为（更新目录/反转/替换规则/
 *   拆分长章）保留在页面，经 `attachConfig` 注入本容器；本容器只接管页面**内部**
 *   业务 @State（章节行、派生目录行、折叠卷、搜索词、多选态、下载状态）与它们的派生逻辑。
 * - 需要 context 的仓储调用一律走 `onIntent(context, ...)` 的参数注入，容器不拿全局 context。
 * - 宿主回调（加书签/下载选中/删除分配/删除听书）通过 `TocHost` 注入；一次性效果
 *   （错误提示）走 effectSink。
 */
import { Context } from '@kit.AbilityKit';
import { Book, BookChapter } from '../model/Book';
import { ChapterDownloadQueue, DownloadState } from '../bookSource/ChapterDownloadQueue';
import { TocRefreshOutcome, RefreshTocUseCase } from '../domain/usecase/RefreshTocUseCase';
import { appContainer } from '../di/AppContainer';
import { AppLog } from '../lib/AppLog';
import {
  CatalogChapter,
  emptyTocUiState,
  showTocMessage,
  TocEffect,
  TocIntent,
  TocUiState
} from '../domain/contract/TocContract';

/** 宿主注入：四个写盘/批量回调（对齐上游 TocViewModel 的四个业务方法）。 */
export interface TocHost {
  onAddBookmarksForChapters: (indexes: number[]) => void;
  onDownloadSelectedChapters: (indexes: number[]) => void;
  onDeleteAssignmentsForChapters: (indexes: number[]) => void;
  onDeleteAudioDownloadsForChapters: (indexes: number[]) => void;
}

/** 局部 patch：只列要改的字段，其余沿用当前 uiState（对齐上游 `copy(...)`）。 */
interface TocStatePatch {
  chapterRows?: BookChapter[];
  chapterView?: CatalogChapter[];
  collapsedVolumes?: Set<number>;
  query?: string;
  selectionMode?: boolean;
  selectedChapterIndexes?: Set<number>;
  chapterDownloadStates?: Map<number, DownloadState>;
}

export class TocViewModel {
  /** 权威业务状态（对齐上游 `_uiState`）。 */
  private uiState: TocUiState = emptyTocUiState();

  /** 父级 @Prop 注入（上游是 bookState / tocPreferences / config 的各个 flow）。 */
  private book: Book = {
    id: '', title: '', author: '', category: '', lastChapter: '', progress: 0, isLocal: true
  };
  private useTitleReplacement: boolean = false;
  private ascending: boolean = true;

  /** 页面注入的 context（仓储调用只在 onIntent/attach 时由页面给）。 */
  private context: Context | undefined = undefined;
  private downloadUnsubscribe: (() => void) | undefined = undefined;

  private stateSink: ((state: TocUiState) => void) | undefined = undefined;
  private effectSink: ((effect: TocEffect) => void) | undefined = undefined;
  private host: TocHost | undefined = undefined;
  private disposed: boolean = false;

  constructor() {
  }

  // ───────────────────────── 绑定 / 生命周期 ─────────────────────────

  /** 绑定状态出口；绑定即回推当前值。 */
  bindStateSink(sink: (state: TocUiState) => void): void {
    this.stateSink = sink;
    this.publish();
  }

  bindEffectSink(sink: (effect: TocEffect) => void): void {
    this.effectSink = sink;
  }

  bindHost(host: TocHost): void {
    this.host = host;
  }

  currentState(): TocUiState {
    return this.uiState;
  }

  /**
   * 页面 aboutToAppear 调：注入 context、订阅下载队列、首次加载章节行。
   * 对齐上游 `TocViewModel` 的 init + `cachedChapterRescan`（LoadBook）。
   */
  start(context: Context): void {
    this.context = context;
    this.downloadUnsubscribe = ChapterDownloadQueue.subscribe((): void => {
      this.refreshChapterDownloadStates();
    });
    this.loadChapterRows();
  }

  dispose(): void {
    this.disposed = true;
    if (this.downloadUnsubscribe !== undefined) {
      this.downloadUnsubscribe();
      this.downloadUnsubscribe = undefined;
    }
    this.stateSink = undefined;
    this.effectSink = undefined;
    this.host = undefined;
    this.context = undefined;
  }

  /**
   * 父级 @Prop 变化（book/selectedChapter/useTitleReplacement/ascending）时页面转发。
   * 标题替换开关与正倒序变化都要重算目录行（对齐页面原 `@Watch('onChapterViewInputChanged')`）。
   */
  attachConfig(book: Book, useTitleReplacement: boolean, ascending: boolean): void {
    const viewInputsChanged: boolean =
      this.useTitleReplacement !== useTitleReplacement || this.ascending !== ascending;
    this.book = book;
    this.useTitleReplacement = useTitleReplacement;
    this.ascending = ascending;
    if (viewInputsChanged && this.uiState.chapterRows.length > 0) {
      this.rebuildChapterView();
    }
  }

  // ───────────────────────── 状态合成 / 回推 ─────────────────────────

  /** 整份回推快照；ArkTS 的 @State 只跟踪一层，就地改字段不会重绘。 */
  private publish(): void {
    if (this.disposed) { return; }
    const sink = this.stateSink;
    if (sink !== undefined) { sink(this.uiState); }
  }

  private emitEffect(effect: TocEffect): void {
    if (this.disposed) { return; }
    const sink = this.effectSink;
    if (sink !== undefined) { sink(effect); }
  }

  private showMessage(message: string): void {
    this.emitEffect(showTocMessage(message));
  }

  /** 局部 patch，整份替换 uiState（对齐上游 `_xxx.update { it.copy(...) }`）。 */
  private writeState(patch: TocStatePatch): void {
    const current = this.uiState;
    const next: TocUiState = {
      chapterRows: patch.chapterRows !== undefined ? patch.chapterRows : current.chapterRows,
      chapterView: patch.chapterView !== undefined ? patch.chapterView : current.chapterView,
      collapsedVolumes: patch.collapsedVolumes !== undefined ? patch.collapsedVolumes : current.collapsedVolumes,
      query: patch.query !== undefined ? patch.query : current.query,
      selectionMode: patch.selectionMode !== undefined ? patch.selectionMode : current.selectionMode,
      selectedChapterIndexes: patch.selectedChapterIndexes !== undefined
        ? patch.selectedChapterIndexes : current.selectedChapterIndexes,
      chapterDownloadStates: patch.chapterDownloadStates !== undefined
        ? patch.chapterDownloadStates : current.chapterDownloadStates
    };
    this.uiState = next;
    this.publish();
  }

  // ───────────────────────── 派生逻辑（上游 filterData/filterCollapsedToc） ─────────────────────────

  /** 卷内判断：往上找最近的一个卷标题，与上游 tocLevel 的语义一致。 */
  private isInsideAnyVolume(chapterIndex: number, rows: BookChapter[]): boolean {
    for (let index = chapterIndex - 1; index >= 0; index--) {
      if (rows[index]?.isVolume === true) { return true; }
    }
    return false;
  }

  /**
   * 逆序：保「父在子前」。
   * 对齐上游 `TocHierarchy.kt:56-86` 的 `reverseTocHierarchy()`——先把章节按卷分组、
   * 整组倒排、组内章节再倒排，所以倒序后卷标题仍排在它的子章之前。
   */
  private reverseTocHierarchy(chapters: CatalogChapter[], rows: BookChapter[]): CatalogChapter[] {
    const reversed: CatalogChapter[] = [];
    let volumeHead: CatalogChapter | undefined = undefined;
    let buffer: CatalogChapter[] = [];
    const flush = (): void => {
      if (volumeHead !== undefined) { reversed.push(volumeHead); }
      for (let index = buffer.length - 1; index >= 0; index--) {
        const item = buffer[index];
        if (item !== undefined) { reversed.push(item); }
      }
      volumeHead = undefined;
      buffer = [];
    };
    for (let index = 0; index < chapters.length; index++) {
      const chapter = chapters[index];
      if (chapter === undefined) { continue; }
      if (chapter.isVolume) {
        flush();
        volumeHead = chapter;
        buffer = [];
        continue;
      }
      const row = rows[chapter.index];
      if (row !== undefined && row.isVolume) { flush(); }
      buffer.push(chapter);
    }
    flush();
    return reversed;
  }

  /**
   * 重算目录行：只在「章节行变了 / 搜索词变了 / 折叠态变了 / 排序变了 / 标题替换变了」时调一次。
   * 对齐上游 `TocViewModel.filterData`：它是 `uiState` 的派生值，输入不变就不重算。
   */
  private rebuildChapterView(): void {
    const keyword = this.uiState.query.trim();
    const rows = this.uiState.chapterRows;
    const chapters: CatalogChapter[] = [];
    const searching = keyword.length > 0;
    let insideCollapsedVolume = false;
    for (let index = 0; index < rows.length; index++) {
      const row = rows[index];
      if (row === undefined) { continue; }
      const isVolume = row.isVolume;
      if (!searching) {
        if (isVolume) { insideCollapsedVolume = this.uiState.collapsedVolumes.has(index); }
        else if (insideCollapsedVolume) { continue; }
      }
      const displayTitle = this.useTitleReplacement
        ? appContainer().replaceRule.applyTitle(this.book, row.title) : row.title;
      // 搜索时卷名永远保留（上游 TocViewModel.filterData：
      // `it.displayTitle.contains(key, true) || it.chapter.isVolume`），忽略大小写。
      const matched = displayTitle.toLowerCase().includes(keyword.toLowerCase());
      if (matched || (searching && isVolume)) {
        chapters.push({
          title: displayTitle,
          index: index,
          isVolume: isVolume,
          isInVolume: !isVolume && this.isInsideAnyVolume(index, rows),
          tocLevel: row.tocLevel,
          wordCount: row.wordCount ?? ''
        });
      }
    }
    const view = this.ascending ? chapters : this.reverseTocHierarchy(chapters, rows);
    this.writeState({ chapterView: view });
  }

  // ───────────────────────── 仓储调用（上游 repository / use case） ─────────────────────────

  /** 目录先用库里的即时显示，网络刷新放到后台补齐（对齐上游 ReadBook.upToc）。 */
  private async loadChapterRows(): Promise<void> {
    const context = this.context;
    if (context === undefined) { return; }
    try {
      const rows: BookChapter[] = await appContainer().book.loadChapters(context, this.book);
      this.writeState({ chapterRows: rows });
    } catch (error) {
      this.writeState({ chapterRows: [] });
      const detail = error instanceof Error ? error.message : `${error}`;
      this.showMessage(`目录加载失败：${detail}`);
      return;
    }
    // 在线目录失败时 loadChapters 静默返回空数组，靠 lastTocError 区分「加载失败」与「真的没有目录」。
    if (appContainer().book.lastTocError.length > 0) {
      this.showMessage(`目录加载失败：${appContainer().book.lastTocError}`);
    }
    this.rebuildChapterView();
    this.refreshChapterDownloadStates();
    this.refreshTocInBackground();
  }

  /** 距上次检查超过 10 分钟才后台再抓一次（对齐 RefreshTocUseCase.needsCheck）。 */
  private refreshTocInBackground(): void {
    if (!RefreshTocUseCase.needsCheck(this.book)) { return; }
    const context = this.context;
    if (context === undefined) { return; }
    const bookUrl = this.book.contentPath ?? this.book.androidOriginalPath ?? '';
    if (bookUrl.length === 0) { return; }
    RefreshTocUseCase.execute(context, bookUrl).then((outcome: TocRefreshOutcome): void => {
      const rows = outcome.chapters;
      if (rows.length === 0 || rows.length === this.uiState.chapterRows.length) { return; }
      this.writeState({ chapterRows: rows });
      this.rebuildChapterView();
      this.refreshChapterDownloadStates();
    }).catch((error: Error): void => {
      // 后台刷新失败不影响已经显示的目录，只记日志（对齐上游）。
      AppLog.put('[Catalog] 后台刷新目录失败 ' + bookUrl + ' ' + error.message);
    });
  }

  /** 把队列里每章的档位摊成 Map，整表换新才触发列表刷新。 */
  refreshChapterDownloadStates(): void {
    if (!appContainer().book.isOnlineBook(this.book)) {
      if (this.uiState.chapterDownloadStates.size > 0) {
        this.writeState({ chapterDownloadStates: new Map<number, DownloadState>() });
      }
      return;
    }
    const bookUrl = this.book.contentPath ?? this.book.androidOriginalPath ?? '';
    const next = new Map<number, DownloadState>();
    this.uiState.chapterRows.forEach((row: BookChapter): void => {
      const state = ChapterDownloadQueue.chapterState(bookUrl, row.index);
      if (state !== 'idle') { next.set(row.index, state); }
    });
    this.writeState({ chapterDownloadStates: next });
  }

  /** 点下载图标：空闲/失败/完成 → 只把这章入队；排队中/下载中 → 停整本（队列按书停）。 */
  private toggleChapterDownload(chapterIndex: number): void {
    const bookUrl = this.book.contentPath ?? this.book.androidOriginalPath ?? '';
    const state = this.uiState.chapterDownloadStates.get(chapterIndex) ?? 'idle';
    if (state === 'queued' || state === 'running') {
      ChapterDownloadQueue.stop(bookUrl);
      this.refreshChapterDownloadStates();
      return;
    }
    const row = this.uiState.chapterRows.find((item: BookChapter): boolean => item.index === chapterIndex);
    if (row === undefined) { return; }
    ChapterDownloadQueue.enqueue(this.book, [row]);
    this.refreshChapterDownloadStates();
  }

  /** 选中的章节列表，按上游 `deleteSelectedChapters` 口径去掉分卷行（`filterNot { it.isVolume }`）。 */
  private selectedChapterIndexList(): number[] {
    const indexes: number[] = [];
    this.uiState.selectedChapterIndexes.forEach((index: number): void => {
      const row = this.uiState.chapterView.find((chapter: CatalogChapter): boolean => chapter.index === index);
      if (row === undefined || !row.isVolume) { indexes.push(index); }
    });
    indexes.sort((a: number, b: number): number => a - b);
    return indexes;
  }

  // ───────────────────────── Intent 分派（单一入口） ─────────────────────────

  onIntent(context: Context, intent: TocIntent): void {
    this.context = context;
    const kind = intent.kind;
    if (kind === 'LoadBook') {
      this.loadChapterRows();
    } else if (kind === 'SetSearchQuery') {
      this.writeState({ query: intent.query });
      this.rebuildChapterView();
    } else if (kind === 'ToggleVolume') {
      const next = new Set<number>(this.uiState.collapsedVolumes);
      if (next.has(intent.index)) { next.delete(intent.index); } else { next.add(intent.index); }
      this.writeState({ collapsedVolumes: next });
      this.rebuildChapterView();
    } else if (kind === 'ExpandAllVolumes') {
      this.writeState({ collapsedVolumes: new Set<number>() });
      this.rebuildChapterView();
    } else if (kind === 'CollapseAllVolumes') {
      const volumes = new Set<number>();
      this.uiState.chapterRows.forEach((row: BookChapter): void => {
        if (row.isVolume) { volumes.add(row.index); }
      });
      this.writeState({ collapsedVolumes: volumes });
      this.rebuildChapterView();
    } else if (kind === 'EnterSelectionMode') {
      const next = new Set<number>(this.uiState.selectedChapterIndexes);
      next.add(intent.index);
      this.writeState({ selectionMode: true, selectedChapterIndexes: next });
    } else if (kind === 'ToggleSelection') {
      const next = new Set<number>(this.uiState.selectedChapterIndexes);
      if (next.has(intent.index)) { next.delete(intent.index); } else { next.add(intent.index); }
      this.writeState({ selectionMode: next.size > 0, selectedChapterIndexes: next });
    } else if (kind === 'ClearSelection') {
      this.writeState({ selectionMode: false, selectedChapterIndexes: new Set<number>() });
    } else if (kind === 'SelectAll') {
      const next = new Set<number>();
      this.uiState.chapterView.forEach((chapter: CatalogChapter): void => {
        if (!chapter.isVolume) { next.add(chapter.index); }
      });
      this.writeState({ selectionMode: next.size > 0, selectedChapterIndexes: next });
    } else if (kind === 'InvertSelection') {
      const next = new Set<number>();
      this.uiState.chapterView.forEach((chapter: CatalogChapter): void => {
        if (!chapter.isVolume && !this.uiState.selectedChapterIndexes.has(chapter.index)) {
          next.add(chapter.index);
        }
      });
      this.writeState({ selectionMode: next.size > 0, selectedChapterIndexes: next });
    } else if (kind === 'SelectFromLast') {
      this.selectFromLast();
    } else if (kind === 'AddBookmarksForSelected') {
      const indexes = this.selectedChapterIndexList();
      if (indexes.length === 0) { return; }
      const host = this.host;
      if (host !== undefined) { host.onAddBookmarksForChapters(indexes); }
      this.writeState({ selectionMode: false, selectedChapterIndexes: new Set<number>() });
    } else if (kind === 'DownloadSelected') {
      const indexes = this.selectedChapterIndexList();
      if (indexes.length === 0) { return; }
      const host = this.host;
      if (host !== undefined) { host.onDownloadSelectedChapters(indexes); }
      this.writeState({ selectionMode: false, selectedChapterIndexes: new Set<number>() });
    } else if (kind === 'DeleteAssignmentsForSelected') {
      const indexes = this.selectedChapterIndexList();
      if (indexes.length === 0) { return; }
      const host = this.host;
      if (host !== undefined) { host.onDeleteAssignmentsForChapters(indexes); }
      this.writeState({ selectionMode: false, selectedChapterIndexes: new Set<number>() });
    } else if (kind === 'DeleteAudioDownloadsForSelected') {
      const indexes = this.selectedChapterIndexList();
      if (indexes.length === 0) { return; }
      const host = this.host;
      if (host !== undefined) { host.onDeleteAudioDownloadsForChapters(indexes); }
      this.writeState({ selectionMode: false, selectedChapterIndexes: new Set<number>() });
    } else if (kind === 'DownloadChapter') {
      this.toggleChapterDownload(intent.index);
    }
  }

  /**
   * 选择后续：把「已选里位置最靠后的那一章」之后的所有章加入选择。
   * 对齐上游 `TocViewModel.kt:794-800 selectFromLast`：①取已选里 id 最大的
   * ②在当前显示顺序里找位置 ③把它之后的全部加入（不取消前面已选的），卷标题不进选择。
   * 顺序源必须是 chapterView（已过滤/可能逆序），不是 chapterRows。
   */
  private selectFromLast(): void {
    if (this.uiState.selectedChapterIndexes.size === 0) { return; }
    let maxSelectedIndex: number = -1;
    this.uiState.selectedChapterIndexes.forEach((index: number): void => {
      if (index > maxSelectedIndex) { maxSelectedIndex = index; }
    });
    let position: number = -1;
    for (let i = 0; i < this.uiState.chapterView.length; i++) {
      const chapter = this.uiState.chapterView[i];
      if (chapter !== undefined && chapter.index === maxSelectedIndex) { position = i; break; }
    }
    if (position < 0) { return; }
    const next = new Set<number>();
    this.uiState.selectedChapterIndexes.forEach((index: number): void => { next.add(index); });
    for (let i = position + 1; i < this.uiState.chapterView.length; i++) {
      const chapter = this.uiState.chapterView[i];
      if (chapter === undefined || chapter.isVolume) { continue; }
      next.add(chapter.index);
    }
    this.writeState({ selectionMode: next.size > 0, selectedChapterIndexes: next });
  }
}
