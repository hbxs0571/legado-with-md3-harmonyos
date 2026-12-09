/**
 * RSS 文章列表状态容器。
 *
 * 逐项对齐上游 `ui/rss/article/RssArticlesViewModel.kt`（161 行，全文）：
 * - 分页游标：`order` / `nextPageUrl` / `page`（`sortName` / `sortUrl` / `searchKey` 由 `init` 写入）；
 * - 首屏 `loadArticles`：重置分页 → 抓第一页 → 逐条 `order--` → 落库（REPLACE）→
 *   `ruleNextPage` 非空时清理旧数据 → `hasMore = 非空 && ruleNextPage 非空`；
 * - 翻页 `loadMore`：三连守卫 → `nextPageUrl` 空则返回 → `page++` → 抓页 →
 *   **首末两条都已在库时停止**（上游 `loadMoreSuccess` 的 `shouldStop`）→ 否则 `append`（IGNORE）；
 * - 错误：`errorMessage` 进状态（页脚显示）+ 一次性 Effect 弹 toast。
 *
 * 与上游的形态差异（都写在此处，便于核对）：
 * 1. 上游 `_loadState` 是 `StateFlow`，本地是「现拼快照 + sink 推送」；
 * 2. 上游用 `viewModelScope.launch(IO)` 管并发，本地用 `taskChain` 串行，避免两页同时落库；
 * 3. 上游 `Rss.getArticles(viewModelScope, ...)` 内部带取消，本地 `RssService.getArticles`
 *    是普通 Promise，`dispose()` 之后靠 `disposed` 标记丢弃回包。
 */
import { common } from '@kit.AbilityKit';
import { AppLog } from '../lib/AppLog';
import { RssArticle } from '../model/RssArticle';
import { RssArticleRepository } from '../data/repository/RssArticleRepository';
import { RssService, RssArticlesResult } from '../bookSource/RssService';
import { RssSourceRules } from '../bookSource/RssSourceRules';
import {
  RssArticlesEffect,
  RssArticlesIntent,
  RssArticlesLoadState,
  emptyRssArticlesLoadState,
  rssArticlesEffectShowToast
} from '../domain/contract/RssArticlesContract';

/** 抓取失败的日志标签；上游 `AppLog.put("rss获取内容失败", it)`。 */
const LOG_FETCH_FAILED: string = 'rss获取内容失败';

/**
 * 状态容器的可变实现。
 *
 * 单独建类而不是直接改接口字段：ArkTS 的 `@State` 要能感知变化，必须整体换引用，
 * 所以每次 `snapshot()` 都新建一个实例（不能 spread，ArkTS 不展开接口）。
 */
export class RssArticlesLoadStateModel implements RssArticlesLoadState {
  isRefreshing: boolean = false;
  isLoadingMore: boolean = false;
  hasMore: boolean = true;
  errorMessage: string = '';

  constructor(init: RssArticlesLoadState = emptyRssArticlesLoadState()) {
    this.isRefreshing = init.isRefreshing;
    this.isLoadingMore = init.isLoadingMore;
    this.hasMore = init.hasMore;
    this.errorMessage = init.errorMessage;
  }

  clone(): RssArticlesLoadStateModel {
    return new RssArticlesLoadStateModel(this);
  }
}

export class RssArticlesViewModel {
  private state: RssArticlesLoadStateModel = new RssArticlesLoadStateModel();
  private stateSink: ((state: RssArticlesLoadState) => void) | undefined = undefined;
  private effectSink: ((effect: RssArticlesEffect) => void) | undefined = undefined;

  private repository: RssArticleRepository | undefined = undefined;
  private contextValue: common.Context | undefined = undefined;

  private disposed: boolean = false;
  private initialized: boolean = false;
  private taskChain: Promise<void> = Promise.resolve();

  /** 上游 `var order = System.currentTimeMillis()`；每落一条递减。 */
  private order: number = Date.now();
  /** 上游 `private var nextPageUrl: String? = null`。 */
  private nextPageUrl: string = '';
  /** 上游 `var sortName: String = ""`。 */
  private sortName: string = '';
  /** 上游 `var sortUrl: String = ""`。 */
  private sortUrl: string = '';
  /** 上游 `var searchKey: String? = null`。 */
  private searchKey: string = '';
  /** 上游 `var page = 1`。 */
  private page: number = 1;

  bindStateSink(sink: (state: RssArticlesLoadState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: RssArticlesEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): RssArticlesLoadState {
    return this.snapshot();
  }

  /** 当前分页游标；页面回读数据库时要用 `sortName` 当 `sort` 列的值。 */
  currentSortName(): string {
    return this.sortName;
  }

  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.effectSink = undefined;
  }

  /** 幂等初始化；重复调用只补依赖，不重置状态（上游靠构造注入，本地靠这一步）。 */
  initialize(context: common.Context, repository: RssArticleRepository): void {
    this.contextValue = context;
    this.repository = repository;
    this.initialized = true;
  }

  /**
   * 派发 Intent。
   *
   * `rules` 只在 `LoadArticles` / `LoadMore` 时需要（上游从参数拿 `rssSource`），
   * `Init` 不需要，所以允许传 `undefined`。
   */
  onIntent(intent: RssArticlesIntent, rules: RssSourceRules | undefined): void {
    if (this.disposed) {
      return;
    }
    if (intent.kind === 'Init') {
      this.applyInit(intent.sortName, intent.sortUrl, intent.searchKey);
      return;
    }
    if (rules === undefined) {
      return;
    }
    if (intent.kind === 'LoadArticles') {
      this.enqueue(() => this.loadArticles(rules));
      return;
    }
    this.enqueue(() => this.loadMore(rules));
  }

  /**
   * 上游 `init(sortName, sortUrl, searchKey)`：同参直接返回，异参重置分页与状态。
   *
   * 上游的 `return` 是为了避免 `HorizontalPager` 每页重组时反复重置；本地页面
   * `onPageShow` 会重复调用，同样需要这个短路。
   */
  private applyInit(sortName: string, sortUrl: string, searchKey: string): void {
    if (this.sortName === sortName && this.sortUrl === sortUrl && this.searchKey === searchKey) {
      return;
    }
    this.sortName = sortName;
    this.sortUrl = sortUrl;
    this.searchKey = searchKey;
    this.page = 1;
    this.nextPageUrl = '';
    this.mutate((state: RssArticlesLoadStateModel) => {
      state.isRefreshing = false;
      state.isLoadingMore = false;
      state.hasMore = true;
      state.errorMessage = '';
    });
  }

  /** 上游 `loadArticles(rssSource)`。 */
  private async loadArticles(rules: RssSourceRules): Promise<void> {
    const repository = this.repository;
    const context = this.contextValue;
    if (repository === undefined || context === undefined) {
      return;
    }
    this.mutate((state: RssArticlesLoadStateModel) => {
      state.isRefreshing = true;
      state.isLoadingMore = false;
      state.errorMessage = '';
      state.hasMore = true;
    });
    this.page = 1;
    this.order = Date.now();
    try {
      const result: RssArticlesResult =
        await RssService.getArticles(this.sortName, this.sortUrl, rules, 1, this.searchKey);
      if (this.disposed) {
        return;
      }
      this.nextPageUrl = result.nextPageUrl;
      const stamped = this.stampOrder(result.articles);
      await repository.insert(context, stamped);
      if (this.disposed) {
        return;
      }
      const ruleNextPage = rules.ruleNextPage ?? '';
      if (ruleNextPage.length > 0) {
        await repository.clearOld(context, rules.sourceUrl, this.sortName, this.order);
      }
      if (this.disposed) {
        return;
      }
      // 上游：`hasMore = articles.isNotEmpty() && !rssSource.ruleNextPage.isNullOrEmpty()`
      const hasMore = result.articles.length > 0 && ruleNextPage.length > 0;
      this.mutate((state: RssArticlesLoadStateModel) => {
        state.isRefreshing = false;
        state.isLoadingMore = false;
        state.hasMore = hasMore;
        state.errorMessage = '';
      });
    } catch (error) {
      if (this.disposed) {
        return;
      }
      const message = error instanceof Error ? error.message : String(error);
      AppLog.put(LOG_FETCH_FAILED, error instanceof Error ? error : undefined);
      this.mutate((state: RssArticlesLoadStateModel) => {
        state.isRefreshing = false;
        state.isLoadingMore = false;
        state.hasMore = false;
        state.errorMessage = message;
      });
      this.emit(rssArticlesEffectShowToast(message));
    }
  }

  /** 上游 `loadMore(rssSource)`。 */
  private async loadMore(rules: RssSourceRules): Promise<void> {
    const repository = this.repository;
    const context = this.contextValue;
    if (repository === undefined || context === undefined) {
      return;
    }
    // 上游三连守卫：正在刷新 / 正在翻页 / 已无更多，任一成立都不翻。
    if (this.state.isRefreshing || this.state.isLoadingMore || !this.state.hasMore) {
      return;
    }
    if (this.nextPageUrl.length === 0) {
      return;
    }
    this.mutate((state: RssArticlesLoadStateModel) => {
      state.isLoadingMore = true;
      state.errorMessage = '';
    });
    this.page = this.page + 1;
    const pageUrl = this.nextPageUrl;
    try {
      const result: RssArticlesResult =
        await RssService.getArticles(this.sortName, pageUrl, rules, this.page, this.searchKey);
      if (this.disposed) {
        return;
      }
      this.nextPageUrl = result.nextPageUrl;
      await this.loadMoreSuccess(context, repository, result.articles);
    } catch (error) {
      if (this.disposed) {
        return;
      }
      const message = error instanceof Error ? error.message : String(error);
      AppLog.put(LOG_FETCH_FAILED, error instanceof Error ? error : undefined);
      if (this.page > 1) {
        this.page = this.page - 1;
      }
      this.mutate((state: RssArticlesLoadStateModel) => {
        state.isLoadingMore = false;
        state.errorMessage = message;
      });
      this.emit(rssArticlesEffectShowToast(message));
    }
  }

  /**
   * 上游 `loadMoreSuccess(articles)`。
   *
   * 关键一步是 `shouldStop`：首条与末条都已入库，说明源无视页码返回了同一页，
   * 再翻下去会无限重复。本地页面此前没有这一段，是真实缺项。
   */
  private async loadMoreSuccess(
    context: common.Context,
    repository: RssArticleRepository,
    articles: RssArticle[]
  ): Promise<void> {
    if (articles.length === 0) {
      this.mutate((state: RssArticlesLoadStateModel) => {
        state.isLoadingMore = false;
        state.hasMore = false;
      });
      return;
    }
    const firstArticle = articles[0];
    const lastArticle = articles[articles.length - 1];
    const dbFirst = await repository.findByLink(context, firstArticle.origin, firstArticle.link);
    const dbLast = await repository.findByLink(context, lastArticle.origin, lastArticle.link);
    if (this.disposed) {
      return;
    }
    if (dbFirst !== undefined && dbLast !== undefined) {
      this.mutate((state: RssArticlesLoadStateModel) => {
        state.isLoadingMore = false;
        state.hasMore = false;
      });
      return;
    }
    const stamped = this.stampOrder(articles);
    await repository.append(context, stamped);
    if (this.disposed) {
      return;
    }
    const hasMore = this.nextPageUrl.length > 0;
    this.mutate((state: RssArticlesLoadStateModel) => {
      state.isLoadingMore = false;
      state.hasMore = hasMore;
      state.errorMessage = '';
    });
  }

  /** 上游 `articles.forEach { it.order = order-- }`。 */
  private stampOrder(articles: RssArticle[]): RssArticle[] {
    const stamped: RssArticle[] = [];
    for (let index = 0; index < articles.length; index++) {
      const source = articles[index];
      const copy: RssArticle = {
        origin: source.origin,
        sort: source.sort,
        title: source.title,
        order: this.order,
        link: source.link,
        group: source.group,
        read: source.read,
        type: source.type,
        durPos: source.durPos
      };
      if (source.pubDate !== undefined) { copy.pubDate = source.pubDate; }
      if (source.description !== undefined) { copy.description = source.description; }
      if (source.content !== undefined) { copy.content = source.content; }
      if (source.image !== undefined) { copy.image = source.image; }
      if (source.variable !== undefined) { copy.variable = source.variable; }
      this.order = this.order - 1;
      stamped.push(copy);
    }
    return stamped;
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain.then(task).catch((error: Error) => {
      AppLog.put('RSS 文章容器任务失败', error);
    });
  }

  private snapshot(): RssArticlesLoadStateModel {
    return this.state.clone();
  }

  private mutate(change: (state: RssArticlesLoadStateModel) => void): void {
    const next = this.state.clone();
    change(next);
    this.state = next;
    const sink = this.stateSink;
    if (sink !== undefined) {
      sink(next);
    }
  }

  private emit(effect: RssArticlesEffect): void {
    const sink = this.effectSink;
    if (sink !== undefined) {
      sink(effect);
    }
  }
}
