/**
 * 阅读页全文搜索状态容器。
 *
 * 上游：`ui/book/searchContent/SearchContentViewModel.kt`（295 行）。
 * 对应 `pages/ReaderSearchPage.ets`——此前 12 个业务 @State 与全部异步搜索逻辑内联在页面，
 * 并直连 BookRepository / ReaderSearchHistoryRepository；本容器按 r453–r456 已验证的范式收口：
 * 权威状态整份回推（snapshot）、写操作走 dispatch(intent)、一次性外部效果走 host 回调。
 *
 * 1:1 对齐上游的要点（不可丢）：
 * - `searchGeneration` 代次校验（上游 :104-108）：被防抖取消的旧搜索在逐章回调里仍会执行，
 *   没有代次校验会把新搜索刚置上的 isSearching 提前改回 false（进度条提前消失）。
 * - 确认搜索才记历史（上游 :80-84/:194-196）：输入过程的自动搜索只做预览，不把拼音/半截词写进历史。
 * - 搜索结果不设上限（上游 SearchContentRepository.search() 全量 addAll），逐章增量 emit。
 * - 「仅本书」按书名 + 作者过滤（上游 search_content_history 无 bookId 列）。
 *
 * 本地既有行为（与上游对齐后的产物，迁移时原样保留）：
 * - 260ms 防抖 setTimeout（避免每敲一个字都重开全文扫描）；
 * - 正则匹配走 worker + 500ms 预算（ReaderSearchRegex.run），超时章跳过并计数；
 * - 顶栏「替换/正则」点击后 1 秒文字提示（上游 AnimatedActionButtonCore.delay(1000)）；
 * - 空态颜文字（上游 EmptyMessage.kt:40-43 faces，点一下换一个）。
 */
import { Context } from '@kit.AbilityKit';
import { Book, BookChapter } from '../model/Book';
import { ReaderSearchHistoryEntry } from '../model/ReaderSearchHistory';
import { ReaderSearchNavItem } from '../model/ReaderSearchNav';
import { BookRepository } from '../data/repository/BookRepository';
import { LocalTextSemantics } from '../data/model/LocalTextSemantics';
import { ReaderSearchHistoryRepository } from '../data/repository/ReaderSearchHistoryRepository';
import { ReaderSearchRegex } from '../data/model/ReaderSearchRegex';
import { appContainer } from '../di/AppContainer';
import { Strings } from '../lib/Strings';

/** 空态颜文字列表，逐字照抄上游 EmptyMessage.kt:40-43 的 faces 默认值。 */
const EMPTY_MESSAGE_FACES: string[] = [
  '(；′⌒`)', '(つ﹏⊂)', '(•̀ᴗ•́)و', '(๑•́ ₃ •̀๑)',
  '(눈‸눈)', '(ಥ﹏ಥ)', '(｡•́︿•̀｡)'
];

const EMPTY_BOOK: Book = {
  id: '', title: '', author: '', category: '', lastChapter: '', progress: 0, isLocal: true
};

export interface ReaderSearchHit {
  position: number;
  length: number;
}

export interface ReaderSearchMatch {
  key: string;
  chapterIndex: number;
  chapterTitle: string;
  position: number;
  excerpt: string;
  excerptMatchStart: number;
  matchLength: number;
  progressPercent: number;
  isCurrentChapter: boolean;
}

/** 容器整份回推的业务快照（页面同名镜像 @State，UI 只读字段、不写 getter，避开 E-060）。 */
export interface SearchContentSnapshot {
  query: string;
  matches: ReaderSearchMatch[];
  /** 「仅本书」过滤后的历史（派生字段，页面直接渲染，避免 struct 内 getter）。 */
  visibleHistory: ReaderSearchHistoryEntry[];
  searchHistory: ReaderSearchHistoryEntry[];
  searching: boolean;
  regexMode: boolean;
  replaceEnabled: boolean;
  historyOnlyThisBook: boolean;
  searchProgress: number;
  searchError: string;
  timedOutChapterCount: number;
  actionHint: string;
  chapterRows: BookChapter[];
  emptyFace: string;
}

function emptySearchContentSnapshot(): SearchContentSnapshot {
  return {
    query: '', matches: [], visibleHistory: [], searchHistory: [], searching: false,
    regexMode: false, replaceEnabled: false, historyOnlyThisBook: true,
    searchProgress: 0, searchError: '', timedOutChapterCount: 0, actionHint: '',
    chapterRows: [], emptyFace: EMPTY_MESSAGE_FACES[0]
  };
}

/** 对齐上游 `SearchContentIntent` 的分支 + 本地两个 UI 动作（定位/换颜文字）。 */
export enum SearchContentIntentKind {
  UpdateQuery = 'UpdateQuery',
  SubmitSearch = 'SubmitSearch',
  ToggleReplace = 'ToggleReplace',
  ToggleRegex = 'ToggleRegex',
  ToggleHistoryScope = 'ToggleHistoryScope',
  DeleteHistory = 'DeleteHistory',
  ClearHistory = 'ClearHistory',
  StopSearch = 'StopSearch',
  OpenResult = 'OpenResult',
  LeaveSearch = 'LeaveSearch',
  LocateCurrent = 'LocateCurrent',
  CycleEmptyFace = 'CycleEmptyFace'
}

export interface SearchContentIntent {
  kind: SearchContentIntentKind;
  value?: string;
  enabled?: boolean;
  historyId?: string;
  match?: ReaderSearchMatch;
}

export function makeSearchContentIntent(
  kind: SearchContentIntentKind,
  value: string = '',
  enabled: boolean = false,
  historyId: string = '',
  match?: ReaderSearchMatch
): SearchContentIntent {
  const intent: SearchContentIntent = {
    kind: kind, value: value, enabled: enabled, historyId: historyId, match: match
  };
  return intent;
}

/** 宿主注入：页面提供 Context 与外部效果回调（函数类型属性语法，避开 arkts-no-untyped-obj-literals）。 */
export interface SearchContentHost {
  getContext: () => Context | undefined;
  onUnavailableAction: (message: string) => void;
  onOpenResult: (chapterIndex: number, position: number,
    items: ReaderSearchNavItem[], index: number) => void;
  onScrollToResult: (index: number) => void;
}

export class SearchContentViewModel {
  private snapshot: SearchContentSnapshot = emptySearchContentSnapshot();
  private book: Book = EMPTY_BOOK;
  private context: Context | undefined = undefined;

  private readonly bookRepo: BookRepository;
  private readonly historyRepo: ReaderSearchHistoryRepository;

  private stateSink: ((state: SearchContentSnapshot) => void) | undefined = undefined;
  private host: SearchContentHost | undefined = undefined;

  /** 每次发起/停止搜索自增，挡住被防抖取消的旧任务回调。 */
  private searchGeneration: number = 0;
  private historyGeneration: number = 0;
  private searchTimer: number = -1;
  private actionHintTimer: number = -1;
  private disposed: boolean = false;

  constructor(bookRepo?: BookRepository, historyRepo?: ReaderSearchHistoryRepository) {
    this.bookRepo = bookRepo !== undefined ? bookRepo : appContainer().book;
    this.historyRepo = historyRepo !== undefined ? historyRepo : appContainer().readerSearchHistory;
  }

  bindStateSink(sink: (state: SearchContentSnapshot) => void): void {
    this.stateSink = sink;
    this.publish();
  }

  bindHost(host: SearchContentHost): void {
    this.host = host;
  }

  currentState(): SearchContentSnapshot {
    return this.snapshot;
  }

  dispose(): void {
    this.disposed = true;
    this.searchGeneration++;
    this.historyGeneration++;
    if (this.searchTimer >= 0) {
      clearTimeout(this.searchTimer);
      this.searchTimer = -1;
    }
    if (this.actionHintTimer >= 0) {
      clearTimeout(this.actionHintTimer);
      this.actionHintTimer = -1;
    }
    this.stateSink = undefined;
    this.host = undefined;
    this.context = undefined;
  }

  /** 页面 aboutToAppear 注入：书 + 划词初值，随后加载章节行与历史。 */
  attach(book: Book, initialQuery: string): void {
    this.book = book;
    // :224 划词全文搜索：预填搜索框，不自动搜（对齐上游 initialSearchWord 语义）。
    if (initialQuery.length > 0) {
      this.patch({ query: initialQuery });
    }
    const ctx = this.host !== undefined ? this.host.getContext() : undefined;
    if (ctx !== undefined) {
      this.context = ctx;
      this.reloadSearchHistory();
      this.loadChapterRows(ctx);
    }
  }

  dispatch(intent: SearchContentIntent): void {
    if (this.disposed) { return; }
    switch (intent.kind) {
      case SearchContentIntentKind.UpdateQuery:
        this.scheduleSearch(intent.value !== undefined ? intent.value : '');
        break;
      case SearchContentIntentKind.SubmitSearch:
        this.submitSearch(intent.value !== undefined ? intent.value : '');
        break;
      case SearchContentIntentKind.ToggleReplace:
        this.toggleReplaceMode();
        break;
      case SearchContentIntentKind.ToggleRegex:
        this.toggleRegexMode();
        break;
      case SearchContentIntentKind.ToggleHistoryScope:
        this.toggleHistoryScope();
        break;
      case SearchContentIntentKind.DeleteHistory:
        this.deleteSearchHistory(intent.historyId !== undefined ? intent.historyId : '');
        break;
      case SearchContentIntentKind.ClearHistory:
        this.clearSearchHistory();
        break;
      case SearchContentIntentKind.StopSearch:
        this.stopSearch();
        break;
      case SearchContentIntentKind.OpenResult:
        if (intent.match !== undefined) { this.openResult(intent.match); }
        break;
      case SearchContentIntentKind.LeaveSearch:
        this.leaveSearch();
        break;
      case SearchContentIntentKind.LocateCurrent:
        this.locateCurrentChapter();
        break;
      case SearchContentIntentKind.CycleEmptyFace:
        this.cycleEmptyFace();
        break;
      default:
        break;
    }
  }

  // ───────────────────────── 状态回推 ─────────────────────────

  private publish(): void {
    if (this.disposed) { return; }
    const sink = this.stateSink;
    if (sink !== undefined) { sink(this.snapshot); }
  }

  /** 上游 search_content_history 无 bookId 列，按书名 + 作者过滤（同上游 getByBook）。 */
  private visibleHistoryOf(s: SearchContentSnapshot): ReaderSearchHistoryEntry[] {
    if (!s.historyOnlyThisBook) { return s.searchHistory.slice(); }
    return s.searchHistory.filter((entry: ReaderSearchHistoryEntry): boolean =>
      entry.bookName === this.book.title && entry.bookAuthor === this.book.author);
  }

  /** 整份替换快照（对齐上游 `_uiState.update { it.copy(...) }`）。visibleHistory 每次重算。 */
  private patch(p: Partial<SearchContentSnapshot>): void {
    const cur = this.snapshot;
    const next: SearchContentSnapshot = {
      query: p.query !== undefined ? p.query : cur.query,
      matches: p.matches !== undefined ? p.matches : cur.matches,
      visibleHistory: [],
      searchHistory: p.searchHistory !== undefined ? p.searchHistory : cur.searchHistory,
      searching: p.searching !== undefined ? p.searching : cur.searching,
      regexMode: p.regexMode !== undefined ? p.regexMode : cur.regexMode,
      replaceEnabled: p.replaceEnabled !== undefined ? p.replaceEnabled : cur.replaceEnabled,
      historyOnlyThisBook: p.historyOnlyThisBook !== undefined ? p.historyOnlyThisBook : cur.historyOnlyThisBook,
      searchProgress: p.searchProgress !== undefined ? p.searchProgress : cur.searchProgress,
      searchError: p.searchError !== undefined ? p.searchError : cur.searchError,
      timedOutChapterCount: p.timedOutChapterCount !== undefined ? p.timedOutChapterCount : cur.timedOutChapterCount,
      actionHint: p.actionHint !== undefined ? p.actionHint : cur.actionHint,
      chapterRows: p.chapterRows !== undefined ? p.chapterRows : cur.chapterRows,
      emptyFace: p.emptyFace !== undefined ? p.emptyFace : cur.emptyFace
    };
    next.visibleHistory = this.visibleHistoryOf(next);
    this.snapshot = next;
    this.publish();
  }

  // ───────────────────────── 派生 / 异步能力 ─────────────────────────

  private async loadChapterRows(context: Context): Promise<void> {
    try {
      const rows = await this.bookRepo.loadChapters(context, this.book);
      if (!this.disposed) { this.patch({ chapterRows: rows }); }
    } catch (_) {
      if (!this.disposed) { this.patch({ chapterRows: [] }); }
    }
  }

  private async reloadSearchHistory(): Promise<void> {
    const context = this.context;
    const generation = ++this.historyGeneration;
    if (context === undefined) { return; }
    const entries = await this.historyRepo.load(context);
    if (generation === this.historyGeneration && !this.disposed) {
      this.patch({ searchHistory: entries });
    }
  }

  /** 顶栏 1 秒文字提示（上游 AnimatedActionButtonCore.kt:49-54 delay(1000)）。 */
  private showActionHint(text: string): void {
    this.patch({ actionHint: text });
    if (this.actionHintTimer >= 0) {
      clearTimeout(this.actionHintTimer);
    }
    this.actionHintTimer = setTimeout(() => {
      this.actionHintTimer = -1;
      if (!this.disposed) { this.patch({ actionHint: '' }); }
    }, 1000);
  }

  private submitSearch(value: string): void {
    const keyword = value.trim();
    if (keyword.length === 0) { return; }
    this.scheduleSearch(keyword);
    const context = this.context;
    if (context === undefined) { return; }
    this.historyRepo.saveQuery(context, this.book, keyword).then(
      (entries: ReaderSearchHistoryEntry[]): void => {
        if (!this.disposed) { this.patch({ searchHistory: entries }); }
      }
    ).catch(() => {
      if (this.host !== undefined) { this.host.onUnavailableAction('搜索历史保存失败'); }
    });
  }

  private deleteSearchHistory(id: string): void {
    const context = this.context;
    if (context === undefined) { return; }
    this.historyRepo.delete(context, id).then((entries: ReaderSearchHistoryEntry[]): void => {
      if (!this.disposed) { this.patch({ searchHistory: entries }); }
    }).catch(() => {
      if (this.host !== undefined) { this.host.onUnavailableAction('删除搜索历史失败'); }
    });
  }

  private clearSearchHistory(): void {
    const context = this.context;
    if (context === undefined) { return; }
    this.historyRepo.clear(context, this.book.title, this.book.author,
      this.snapshot.historyOnlyThisBook).then((entries: ReaderSearchHistoryEntry[]): void => {
      if (!this.disposed) { this.patch({ searchHistory: entries }); }
    }).catch(() => {
      if (this.host !== undefined) { this.host.onUnavailableAction('清除搜索历史失败'); }
    });
  }

  private toggleHistoryScope(): void {
    this.patch({ historyOnlyThisBook: !this.snapshot.historyOnlyThisBook });
  }

  private toggleReplaceMode(): void {
    const enabled = !this.snapshot.replaceEnabled;
    this.patch({ replaceEnabled: enabled });
    this.showActionHint(enabled ? '替换开启' : '替换关闭');
    if (this.snapshot.query.trim().length > 0) {
      this.scheduleSearch(this.snapshot.query);
    }
  }

  private toggleRegexMode(): void {
    const enabled = !this.snapshot.regexMode;
    this.patch({ regexMode: enabled });
    this.showActionHint(enabled ? '正则开启' : '正则关闭');
    if (this.snapshot.query.trim().length > 0) {
      this.scheduleSearch(this.snapshot.query);
    }
  }

  private cycleEmptyFace(): void {
    const nextIndex = Math.floor(Math.random() * EMPTY_MESSAGE_FACES.length);
    this.patch({ emptyFace: EMPTY_MESSAGE_FACES[nextIndex] });
  }

  /**
   * 防抖调度搜索。上游没有 260ms 防抖（它是 Flow 逐章 emit），本地为省全文扫描加的一拍，
   * 迁移时保留。generation 自增挡住旧任务。
   */
  private scheduleSearch(value: string): void {
    this.patch({ query: value });
    this.searchGeneration++;
    const generation = this.searchGeneration;
    if (this.searchTimer >= 0) {
      clearTimeout(this.searchTimer);
      this.searchTimer = -1;
    }
    this.patch({ matches: [], searchProgress: 0, searchError: '', timedOutChapterCount: 0 });
    const keyword = value.trim();
    if (keyword.length === 0) {
      this.patch({ searching: false });
      return;
    }
    if (this.book.contentPath === undefined || this.snapshot.chapterRows.length === 0) {
      this.patch({ searching: false, searchError: '这本书没有可搜索的本地正文' });
      return;
    }
    this.patch({ searching: true });
    this.searchTimer = setTimeout(() => {
      this.searchTimer = -1;
      this.loadChaptersAndSearch(generation, keyword);
    }, 260);
  }

  /** 逐章扫描本地正文：普通 indexOf / 正则 worker（500ms 预算）+ 进度与结果增量回推。 */
  private async loadChaptersAndSearch(generation: number, keyword: string): Promise<void> {
    if (generation !== this.searchGeneration) { return; }
    const results: ReaderSearchMatch[] = [];
    const chapterRows = this.snapshot.chapterRows;
    const chapterCount = chapterRows.length;
    const regexMode = this.snapshot.regexMode;
    const replaceEnabled = this.snapshot.replaceEnabled;
    try {
      await this.bookRepo.forEachChapter(this.book,
        async (content: string, chapterIndex: number): Promise<boolean> => {
          if (generation !== this.searchGeneration) { return false; }
          const row = chapterRows[chapterIndex];
          const chapterTitle = row !== undefined ? row.title : this.book.lastChapter;
          const semanticContent = LocalTextSemantics.fromRawBody(content);
          const chapterMatches: ReaderSearchMatch[] = [];
          const hits: ReaderSearchHit[] = [];
          if (regexMode) {
            // 正则丢到 worker 线程并带 500ms 预算（上游 REGEX_MATCH_TIMEOUT_MILLIS）：
            // 灾难性回溯最多卡这一章 500ms，超时就跳过本章继续搜。
            try {
              const regexResult = await ReaderSearchRegex.run(semanticContent, keyword, Number.MAX_SAFE_INTEGER);
              if (regexResult.timedOut) {
                this.patch({
                  timedOutChapterCount: this.snapshot.timedOutChapterCount + 1,
                  searchProgress: chapterIndex + 1
                });
                return generation === this.searchGeneration;
              }
              for (let hitIndex = 0; hitIndex < regexResult.hits.length; hitIndex++) {
                const hit = regexResult.hits[hitIndex];
                if (hit === undefined) { continue; }
                hits.push({ position: hit.position, length: hit.length });
              }
            } catch (_) {
              this.patch({ searching: false, searchError: Strings.get('invalid_regex') });
              return false;
            }
          } else {
            let position = semanticContent.indexOf(keyword);
            while (position >= 0) {
              hits.push({ position: position, length: keyword.length });
              position = semanticContent.indexOf(keyword, position + Math.max(1, keyword.length));
            }
          }
          for (let hitIndex = 0; hitIndex < hits.length; hitIndex++) {
            const hit = hits[hitIndex];
            if (hit === undefined) { continue; }
            const excerptStart = Math.max(0, hit.position - 12);
            const excerptEnd = Math.min(semanticContent.length, hit.position + hit.length + 12);
            chapterMatches.push({
              key: chapterIndex.toString() + '-' + hit.position.toString(),
              chapterIndex: chapterIndex,
              chapterTitle: chapterTitle,
              position: hit.position,
              excerpt: semanticContent.substring(excerptStart, excerptEnd).replace(/\n/g, ' ').trim(),
              excerptMatchStart: hit.position - excerptStart,
              matchLength: hit.length,
              progressPercent: chapterCount > 0 ? (chapterIndex + 1) / chapterCount * 100 : 0,
              isCurrentChapter: chapterIndex === (this.book.chapterIndex !== undefined ? this.book.chapterIndex : -1)
            });
          }
          results.push(...chapterMatches);
          this.patch({ searchProgress: chapterIndex + 1, matches: results.slice() });
          return generation === this.searchGeneration;
        }, replaceEnabled);
      if (generation === this.searchGeneration) {
        this.patch({ searching: false });
      }
    } catch (_) {
      if (generation === this.searchGeneration) {
        this.patch({ searching: false, searchError: '读取本地章节失败，搜索已停止' });
      }
    }
  }

  private stopSearch(): void {
    this.searchGeneration++;
    if (this.searchTimer >= 0) {
      clearTimeout(this.searchTimer);
      this.searchTimer = -1;
    }
    this.patch({ searching: false });
  }

  private leaveSearch(): void {
    this.stopSearch();
    this.patch({ query: '', matches: [], searchError: '' });
  }

  private locateCurrentChapter(): void {
    const currentChapter = this.book.chapterIndex !== undefined ? this.book.chapterIndex : -1;
    const matches = this.snapshot.matches;
    let targetIndex = -1;
    for (let i = 0; i < matches.length; i++) {
      const match = matches[i];
      if (match !== undefined && match.chapterIndex === currentChapter) {
        targetIndex = i;
        break;
      }
    }
    if (targetIndex >= 0 && this.host !== undefined) {
      this.host.onScrollToResult(targetIndex);
    }
  }

  private openResult(match: ReaderSearchMatch): void {
    this.stopSearch();
    const results = this.snapshot.matches;
    // 用稳定 key 而非对象引用比较：ArkUI 的 @State 会代理数组元素，页面回传的
    // match 与容器 snapshot 里的原始对象可能不是同一引用，=== 会漏判。
    let index = -1;
    for (let i = 0; i < results.length; i++) {
      const item = results[i];
      if (item !== undefined && item.key === match.key) { index = i; break; }
    }
    if (index < 0) { return; }
    if (this.host === undefined) { return; }
    const items: ReaderSearchNavItem[] = [];
    for (let i = 0; i < results.length; i++) {
      const item = results[i];
      if (item === undefined) { continue; }
      const nav: ReaderSearchNavItem = {
        chapterIndex: item.chapterIndex,
        position: item.position,
        chapterTitle: item.chapterTitle,
        matchLength: item.matchLength
      };
      items.push(nav);
    }
    this.host.onOpenResult(match.chapterIndex, match.position, items, index);
  }
}
