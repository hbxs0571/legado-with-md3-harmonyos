// 多源搜索用例（P3 → 批3 迁入 domain/usecase）。
// 照上游 domain/usecase/SearchBooksUseCase.kt 的口径：
// 筛可搜源 → 限流并发 → 每完成一个就合并 → 取消/暂停 → 结果上限。
import { BookSource } from '@legado/sourceengine';
import { LegadoSourceMapper } from '../../bookSource/LegadoSourceMapper';
import { BookSourceRuntime, SourceSearchResult } from '../../bookSource/BookSourceRuntime';
import { SourceHttp } from '../../bookSource/SourceHttp';
import { MergedBook, SearchResultMerger } from '../../bookSource/SearchResultMerger';
import { SearchBookItem } from '../../bookSource/SourceModels';
import { appContainer } from '../../di/AppContainer';

/** 单源完成后的进度，UI 用来做「边搜边出」与四态。 */
export interface SearchProgress {
  finished: number;   // 已完成源数
  total: number;      // 参与搜索的源总数
  sourceName: string;
  bookCount: number;
  error: string;
  books: MergedBook[]; // 当前合并快照，UI 用它做「边搜边出」
}

/** 搜索总结果。 */
export interface SearchOutcome {
  books: MergedBook[];
  sourceTotal: number;
  sourceFinished: number;
  cancelled: boolean;
  /** 本页任一源声明支持下一页（上游 `SourceSearchResult.Found.supportsNextPage`）。 */
  supportsNextPage: boolean;
  /** 合并层已到结果上限（上游 `merger.resultLimitReached`）。 */
  resultLimitReached: boolean;
}

/**
 * 搜索范围：对齐上游 `BookSearchScope` 在用例里的三个入参。
 *   - `groups`：分组名集合（空 = 不按分组限制）
 *   - `sourceUrls`：书源 URL 集合（非空 = 只搜这些源）
 *   - `types`：书源类型集合（空 = 不限类型；上游 `request.types`）
 */
export interface SearchScopeFilter {
  groups: string[];
  sourceUrls: string[];
  types: number[];
}

/** 空范围（等价上游 `isAll()`）。 */
export function emptySearchScopeFilter(): SearchScopeFilter {
  const filter: SearchScopeFilter = { groups: [], sourceUrls: [], types: [] };
  return filter;
}

/** 单源搜索（展开书源面板用），对齐上游 `loadExpandedSourcePage`。 */
export interface SingleSourceOutcome {
  books: SearchBookItem[];
  error: string;
  supportsNextPage: boolean;
}

/**
 * 上游 `class BookSearchControl`：暂停/恢复搜索。
 *
 * 上游用 `MutableStateFlow<Boolean>` + `awaitResumed()` 让**已派发但还没跑的源**挂起等待，
 * 恢复后继续；`pause()` 不打断在途请求。
 *
 * 本地没有协程挂起，用一个「已暂停则等待」的轮询 Promise 实现同样的可见语义：
 * 每个 worker 在取下一个源之前 `await control.waitResumed()`，暂停期间 worker 停在
 * 该 await 上，不派发新请求、也不消耗源；`resume()` 之后立刻继续。
 * 与上游一致的两点：① 已在飞的请求不受 pause 影响（上游也是 `awaitResumed()` 在派发前调用）；
 * ② 恢复后从暂停处继续，不重头开始。
 */
export class BookSearchControl {
  private resumed: boolean = true;
  /** 暂停期间的等待者；`resume()` 时全部唤醒。 */
  private waiters: Array<() => void> = [];
  /** 轮询间隔（毫秒）：仅用于兜底，正常路径靠 waiters 立刻唤醒。 */
  private static readonly POLL_INTERVAL_MS: number = 50;

  /** 上游 `pause()`：后续源不再派发。 */
  pause(): void {
    this.resumed = false;
  }

  /** 上游 `resume()`：唤醒所有等待中的 worker。 */
  resume(): void {
    this.resumed = true;
    const pending: Array<() => void> = this.waiters;
    this.waiters = [];
    for (const wake of pending) {
      wake();
    }
  }

  /** 上游 `suspend fun awaitResumed()`：暂停时挂起，恢复后返回。 */
  async awaitResumed(): Promise<void> {
    // 未暂停直接返回（上游 `isResumed.first { it }` 对已为 true 的流立即返回）。
    while (!this.resumed) {
      // 等待 `resume()` 唤醒；同时按 POLL_INTERVAL_MS 复查一次，
      // 即使唤醒与注册交错导致漏通知也不会永久卡住。
      await new Promise<void>((resolve: () => void): void => {
        let done: boolean = false;
        const finish: () => void = (): void => {
          if (done) { return; }
          done = true;
          clearTimeout(timer);
          const index: number = this.waiters.indexOf(finish);
          if (index >= 0) {
            this.waiters.splice(index, 1);
          }
          resolve();
        };
        const timer: number = setTimeout(finish, BookSearchControl.POLL_INTERVAL_MS);
        this.waiters.push(finish);
      });
    }
  }

  /** 当前是否处于运行态（`pause()` 之后为 false）。 */
  isResumed(): boolean {
    return this.resumed;
  }
}

/** 上游 `SearchBooksUseCase.kt:393-398` 的三个分页正则。 */
const SEARCH_PAGE_SCRIPT_PATTERN: RegExp = /\{\{[\s\S]*?\}\}|<js>[\s\S]*?<\/js>|@js:[\s\S]*/i;
const SEARCH_PAGE_TOKEN_PATTERN: RegExp = /(?<![A-Za-z0-9_])page(?![A-Za-z0-9_])/;
const SEARCH_PAGE_GROUP_PATTERN: RegExp = /<[^<>]+>/;

/** 上游 `class SearchBooksUseCase(gateway: BookSearchGateway)`。 */
export class SearchBooksUseCase {
  /**
   * 并发上限：上游 `SearchViewModel.kt:651` 传
   * `downloadCacheSettingsGateway.currentSettings.threadCount` 给搜索，
   * 由 `WebBook.searchBookAwait` 里的 `Semaphore` 限流。本地同口径读该设置，
   * 不再写死 8。
   */
  private static concurrency(): number {
    const configured: number = appContainer().downloadCacheSettings.current().threadCount ?? 1;
    const usable: number = Number.isFinite(configured) ? Math.floor(configured) : 1;
    return Math.max(1, usable);
  }

  /**
   * 上游 `BookSource.supportsSearchPage()`（SearchBooksUseCase.kt:381-391）：
   * `searchUrl` 非空，且「脚本段里出现独立的 page 记号」或「静态段里含 <...> 占位」。
   * 纯字符串判定，不发请求。
   */
  static supportsSearchPage(source: BookSource): boolean {
    const url = source.searchUrl ?? '';
    if (url.length === 0) { return false; }
    const scripts = url.match(new RegExp(SEARCH_PAGE_SCRIPT_PATTERN.source, 'gi'));
    if (scripts !== null) {
      for (const script of scripts) {
        if (SEARCH_PAGE_TOKEN_PATTERN.test(script)) { return true; }
      }
    }
    const staticUrl = url.replace(new RegExp(SEARCH_PAGE_SCRIPT_PATTERN.source, 'gi'), '');
    return SEARCH_PAGE_GROUP_PATTERN.test(staticUrl);
  }

  /**
   * 多源并发搜索。onProgress 每完成一个源回调一次；shouldCancel 返回 true 时停止派发新源。
   * `control` 提供 pause/resume：暂停期间 worker 停在派发前，恢复后继续。
   * 已在飞行中的请求靠 AnalyzeUrl 的取消钩子收口（见 SourceHttp.newAnalyzer 的 setCancelCheck 扩展点）。
   */
  static async search(
    keyword: string, page: number, exactMatch: boolean,
    scope: SearchScopeFilter,
    onProgress: (p: SearchProgress) => void,
    shouldCancel: () => boolean,
    control?: BookSearchControl
  ): Promise<SearchOutcome> {
    const merger = new SearchResultMerger(keyword, exactMatch);
    const candidates: BookSource[] = SearchBooksUseCase.searchableSources(scope);
    let finished = 0;
    let supportsNextPage = false;
    // 取消钩子挂到引擎请求层：在途请求在限流队列/重试/重定向检查点立即退出，不等自然结束。
    SourceHttp.setCancelCheck(shouldCancel);

    // 固定并发窗口：用下标游标派发，避免一次 new 出 904 个 Promise。
    let next = 0;
    const worker = async (): Promise<void> => {
      while (true) {
        if (shouldCancel()) { return; }
        // 上游 `control.awaitResumed()` 在派发前调用：暂停期间不取新源。
        if (control !== undefined) {
          await control.awaitResumed();
          if (shouldCancel()) { return; }
        }
        const index = next;
        next += 1;
        if (index >= candidates.length) { return; }
        const source = candidates[index];
        // 上游 `:186-188`：第 2 页起，不支持翻页的源直接返回空结果，不再发请求。
        const pageSupported = SearchBooksUseCase.supportsSearchPage(source);
        if (page > 1 && !pageSupported) {
          finished += 1;
          onProgress({
            finished: finished, total: candidates.length, sourceName: source.bookSourceName,
            bookCount: 0, error: '', books: merger.getSortedList()
          });
          continue;
        }
        const result: SourceSearchResult = await BookSourceRuntime.searchOne(
          source.bookSourceUrl, keyword, page
        );
        if (!result.error) {
          for (const book of result.books) { merger.merge(book); }
          // 上游 `:129`：本页任一源「支持翻页且本页有结果」，就让 hasMore 保持为真。
          if (pageSupported && result.books.length > 0) { supportsNextPage = true; }
        }
        finished += 1;
        onProgress({
          finished: finished, total: candidates.length, sourceName: result.sourceName,
          bookCount: result.books.length, error: result.error, books: merger.getSortedList()
        });
      }
    };

    const workerCount = Math.min(SearchBooksUseCase.concurrency(), candidates.length);
    const workers: Promise<void>[] = [];
    for (let i = 0; i < workerCount; i++) { workers.push(worker()); }
    await Promise.all(workers);
    SourceHttp.clearCancelCheck();

    const cancelled = shouldCancel();
    return {
      books: merger.getSortedList(), sourceTotal: candidates.length,
      sourceFinished: finished, cancelled: cancelled,
      supportsNextPage: supportsNextPage,
      // `MAX_RESULTS` 就是上游 `resultLimitReached` 的等价物。
      resultLimitReached: merger.count() >= SearchResultMerger.MAX_RESULTS
    };
  }

  /**
   * 单源搜索（展开书源面板）：只跑一个源，返回原始 `SearchBookItem` 列表。
   * 对齐上游 `SearchViewModel.loadExpandedSourcePage` 用 `exploreBooksUseCase` 单源取页的语义。
   */
  static async searchSingle(
    sourceUrl: string, keyword: string, page: number, _exactMatch: boolean
  ): Promise<SingleSourceOutcome> {
    const local = appContainer().bookSource.getAll().find((item) => item.bookSourceUrl === sourceUrl);
    if (local === undefined || !local.enabled) {
      return { books: [], error: '书源不存在或未启用', supportsNextPage: false };
    }
    let source: BookSource | null = null;
    try {
      source = LegadoSourceMapper.fromLocal(local);
    } catch (error) {
      return {
        books: [], supportsNextPage: false,
        error: `书源解析失败：${error instanceof Error ? error.message : String(error)}`
      };
    }
    if (source === null) {
      return { books: [], error: '书源解析失败', supportsNextPage: false };
    }
    const pageSupported = SearchBooksUseCase.supportsSearchPage(source);
    if (page > 1 && !pageSupported) {
      return { books: [], error: '', supportsNextPage: false };
    }
    const result: SourceSearchResult = await BookSourceRuntime.searchOne(sourceUrl, keyword, page);
    return {
      books: result.books,
      error: result.error,
      supportsNextPage: pageSupported && result.books.length > 0
    };
  }

  /**
   * 筛出可搜索源：启用 + 文本类型 + searchUrl 非空（对齐上游 :89-105），
   * 再按范围收口——源 URL 集合非空时只留这些源，分组集合非空时只留组内源，
   * 类型集合非空时只留这些类型（上游 `request.types?.contains(source.bookSourceType)`）。
   */
  private static searchableSources(scope: SearchScopeFilter): BookSource[] {
    const result: BookSource[] = [];
    const all = appContainer().bookSource.getAll();
    for (const local of all) {
      if (!local.enabled) { continue; }
      // 上游筛源不判类型为文本，类型过滤交给下面的 `scope.types`。
      if (scope.sourceUrls.length > 0 && !scope.sourceUrls.includes(local.bookSourceUrl)) { continue; }
      if (scope.groups.length > 0) {
        const group = local.bookSourceGroup ?? '';
        let hit = false;
        for (const name of scope.groups) {
          if (group === name) { hit = true; break; }
        }
        if (!hit) { continue; }
      }
      if (scope.types.length > 0 && !scope.types.includes(local.bookSourceType)) { continue; }
      let source: BookSource | null = null;
      try {
        source = LegadoSourceMapper.fromLocal(local);
      } catch (_) {
        continue;
      }
      if (source !== null && source.searchUrl.length > 0) { result.push(source); }
    }
    return result;
  }

  /** 供「搜索在线书源」按钮判断是否有可用源（按范围收口后）。 */
  static hasSearchableSource(scope: SearchScopeFilter): boolean {
    return SearchBooksUseCase.searchableSources(scope).length > 0;
  }
}
