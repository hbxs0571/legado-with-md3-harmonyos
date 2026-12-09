/**
 * RSS 分类页状态容器。
 *
 * 逐项对齐上游 `ui/rss/article/RssSortViewModel.kt`（145 行，全文）：
 * - `initDataSource(sourceUrl)`：读源；**源不存在时造一个只带 `sourceUrl` 的空壳**（上游
 *   `rssSource = RssSource(sourceUrl = src)`），不是报错——这样后面的 `loadSorts` 仍能
 *   退回 `sortUrls()` 的 `("", sourceUrl)` 兜底，页面不会空白；
 * - `loadSorts(sortUrl, searchKey)` 三分支：搜索模式只用 `searchUrl` 并标「搜索」；
 *   显式 `sortUrl` 走 `parseSortUrl`（JSON 对象 or 单条）；都没有走源的
 *   `sortUrls()` ——**这一段是本地此前缺失的**，它负责 `@js:`/`<js>` 求值、`&&`/换行切分、
 *   `::` 拆名址、全空退回源地址；
 * - `switchLayout()`：`articleStyle` 0→1→2→3→0 并落库；
 * - `read(article)`：写一条 `RssReadRecord`（record=link / title / readTime=now）；
 * - `clearArticles()` / `clearSortCache()` / `setSourceVariable()` /
 *   `getRecords()` / `countRecords()` / `deleteAllRecord()` /
 *   `updateRssSourceRedirectPolicy()` 逐一对应。
 *
 * 与上游的形态差异（都写在此处，便于核对）：
 * 1. 上游 `shouldShowExpandButton` 是订阅式 Flow，本地是「初始化读一次 + `RefreshSettings` 补读」；
 * 2. 上游 `execute { }` 是协程，本地是 `taskChain` 串行；
 * 3. 上游 `titleLiveData` 是 LiveData，本地把 `sourceName` 放进 UiState。
 */
import { common } from '@kit.AbilityKit';
import { AppLog } from '../lib/AppLog';
import { RssSource, emptyRssSource } from '../model/RssSource';
import { RssReadRecord } from '../model/RssReadRecord';
import { RssSourceRepository } from '../data/repository/RssSourceRepository';
import { RssArticleRepository } from '../data/repository/RssArticleRepository';
import { RssReadRecordRepository } from '../data/repository/RssReadRecordRepository';
import { BookshelfLayoutRepository } from '../data/repository/BookshelfLayoutRepository';
import { CacheManager } from '../data/repository/CacheManager';
import { RssSourceRules, RssSourceRulesParser } from '../bookSource/RssSourceRules';
import { RssSortItem, RssSortParser, RSS_SEARCH_SORT_TITLE } from '../bookSource/RssSortParser';
import { RssSourceSortUrls, RssSortPair } from '../bookSource/RssSourceSortUrls';
import { RssRedirectPolicy, rssRedirectPolicyFrom } from '../bookSource/RssRedirectPolicy';
import {
  RssSortEffect,
  RssSortIntent,
  RssSortUiState,
  emptyRssSortUiState,
  rssSortEffectRecordsLoaded,
  rssSortEffectShowToast
} from '../domain/contract/RssSortContract';

/** 上游 `appCtx.toastOnUi("保存失败: ${it.localizedMessage}")` 的前缀。 */
const SAVE_FAILED_PREFIX: string = '保存失败: ';

/**
 * 状态容器的可变实现。
 *
 * ArkTS 的 `@State` 靠换引用来感知变化，所以每次 `snapshot()` 都新建实例（接口不能 spread）。
 */
export class RssSortUiStateModel implements RssSortUiState {
  url: string = '';
  sourceUrl: string = '';
  sourceName: string = '';
  hasSearch: boolean = false;
  hasLogin: boolean = false;
  sourceSortUrl: string = '';
  sortList: RssSortItem[] = [];
  articleStyle: number = 0;
  redirectPolicy: RssRedirectPolicy = 'ALLOW_ALL';
  shouldShowExpandButton: boolean = false;

  constructor(init: RssSortUiState = emptyRssSortUiState()) {
    this.url = init.url;
    this.sourceUrl = init.sourceUrl;
    this.sourceName = init.sourceName;
    this.hasSearch = init.hasSearch;
    this.hasLogin = init.hasLogin;
    this.sourceSortUrl = init.sourceSortUrl;
    this.sortList = RssSortUiStateModel.copySortList(init.sortList);
    this.articleStyle = init.articleStyle;
    this.redirectPolicy = init.redirectPolicy;
    this.shouldShowExpandButton = init.shouldShowExpandButton;
  }

  clone(): RssSortUiStateModel {
    return new RssSortUiStateModel(this);
  }

  static copySortList(list: RssSortItem[]): RssSortItem[] {
    const copy: RssSortItem[] = [];
    for (let index = 0; index < list.length; index++) {
      const item = list[index];
      const next: RssSortItem = { title: item.title, url: item.url };
      copy.push(next);
    }
    return copy;
  }
}

export class RssSortViewModel {
  private state: RssSortUiStateModel = new RssSortUiStateModel();
  private stateSink: ((state: RssSortUiState) => void) | undefined = undefined;
  private effectSink: ((effect: RssSortEffect) => void) | undefined = undefined;

  private sourceRepository: RssSourceRepository | undefined = undefined;
  private articleRepository: RssArticleRepository | undefined = undefined;
  private recordRepository: RssReadRecordRepository | undefined = undefined;
  private layoutRepository: BookshelfLayoutRepository | undefined = undefined;
  private contextValue: common.Context | undefined = undefined;

  private disposed: boolean = false;
  private initialized: boolean = false;
  private taskChain: Promise<void> = Promise.resolve();

  /** 上游 `var rssSource: RssSource?`；本地用 undefined 表示 null。 */
  private source: RssSource | undefined = undefined;
  /** 上游 `var order = System.currentTimeMillis()`；`clearArticles` 会重置。 */
  private order: number = Date.now();
  /** 最近一次 `getRecords()` 的结果，供页面直接取。 */
  private records: RssReadRecord[] = [];

  bindStateSink(sink: (state: RssSortUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: RssSortEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): RssSortUiState {
    return this.snapshot();
  }

  /** 上游 `rssSource?.sourceUrl`（源变量编辑与重定向策略要用）。 */
  currentSourceUrl(): string {
    const source = this.source;
    return source === undefined ? '' : source.sourceUrl;
  }

  /**
   * 当前源的规则对象（页面抓文章要用）。
   *
   * 上游页面直接从 `viewModel.rssSource` 拿实体；本地把实体投影成规则对象给引擎，
   * 投影是纯函数，放在这里省得页面再持有一份 `RssSource`。
   */
  currentRules(): RssSourceRules | undefined {
    const source = this.source;
    if (source === undefined) {
      return undefined;
    }
    return RssSourceRulesParser.fromSource(source);
  }

  /** 上游 `rssSource?.getVariable()` 的当前值（打开源变量编辑框时预填）。 */
  currentSourceVariable(): Promise<string> {
    const context = this.contextValue;
    const source = this.source;
    if (context === undefined || source === undefined) {
      return Promise.resolve('');
    }
    return CacheManager.getVariable(context, source.sourceUrl);
  }

  /** 最近一次 `LoadRecords` 的结果。 */
  currentRecords(): RssReadRecord[] {
    return this.records.slice();
  }

  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.effectSink = undefined;
  }

  /** 幂等初始化；依赖由宿主注入（上游走构造注入）。 */
  initialize(
    context: common.Context,
    sourceRepository: RssSourceRepository,
    articleRepository: RssArticleRepository,
    recordRepository: RssReadRecordRepository,
    layoutRepository: BookshelfLayoutRepository
  ): void {
    this.contextValue = context;
    this.sourceRepository = sourceRepository;
    this.articleRepository = articleRepository;
    this.recordRepository = recordRepository;
    this.layoutRepository = layoutRepository;
    if (!this.initialized) {
      this.initialized = true;
      // 上游 `shouldShowExpandButton` 的 stateIn 初值是 false，随后由 Flow 推送真值；
      // 本地初始化时直接读一次当前设置，等价于「订阅后的第一次推送」。
      this.readExpandButtonSetting();
    }
  }

  onIntent(intent: RssSortIntent): void {
    if (this.disposed) {
      return;
    }
    if (intent.kind === 'InitDataSource') {
      this.enqueue(() => this.initDataSource(intent.sourceUrl));
      return;
    }
    if (intent.kind === 'LoadSorts') {
      this.enqueue(() => this.loadSorts(intent.sortUrl, intent.searchKey));
      return;
    }
    if (intent.kind === 'RefreshSettings') {
      this.readExpandButtonSetting();
      return;
    }
    if (intent.kind === 'ClearSortCache') {
      this.enqueue(() => this.clearSortCache());
      return;
    }
    if (intent.kind === 'SwitchLayout') {
      this.enqueue(() => this.switchLayout());
      return;
    }
    if (intent.kind === 'Read') {
      this.enqueue(() => this.read(intent.link, intent.title));
      return;
    }
    if (intent.kind === 'ClearArticles') {
      this.enqueue(() => this.clearArticles());
      return;
    }
    if (intent.kind === 'SetSourceVariable') {
      this.enqueue(() => this.setSourceVariable(intent.variable));
      return;
    }
    if (intent.kind === 'LoadRecords') {
      this.enqueue(() => this.loadRecords());
      return;
    }
    if (intent.kind === 'DeleteAllRecord') {
      this.enqueue(() => this.deleteAllRecord());
      return;
    }
    this.enqueue(() => this.updateRedirectPolicy(intent.redirectPolicy));
  }

  /** 上游 `initDataSource(sourceUrl)`。 */
  private async initDataSource(sourceUrl: string): Promise<void> {
    const repository = this.sourceRepository;
    const context = this.contextValue;
    if (repository === undefined || context === undefined) {
      return;
    }
    this.mutate((state: RssSortUiStateModel) => {
      state.url = sourceUrl;
    });
    if (sourceUrl.length === 0) {
      this.source = undefined;
      return;
    }
    let found: RssSource | undefined = undefined;
    try {
      found = await repository.getByKey(context, sourceUrl);
    } catch (error) {
      AppLog.put('RSS 源读取失败', error instanceof Error ? error : undefined);
      found = undefined;
    }
    if (this.disposed) {
      return;
    }
    if (found === undefined) {
      // 上游 `?: run { rssSource = RssSource(sourceUrl = src) }`：造空壳，不报错。
      found = emptyRssSource(sourceUrl);
    }
    this.source = found;
    this.mutate((state: RssSortUiStateModel) => {
      state.sourceUrl = found === undefined ? '' : found.sourceUrl;
      state.sourceName = found === undefined ? '' : found.sourceName;
      state.hasSearch = found !== undefined && (found.searchUrl ?? '').length > 0;
      state.hasLogin = found !== undefined && (found.loginUrl ?? '').length > 0;
      state.sourceSortUrl = found === undefined ? '' : (found.sortUrl ?? '');
      state.articleStyle = found === undefined ? 0 : found.articleStyle;
      state.redirectPolicy = rssRedirectPolicyFrom(found === undefined ? '' : found.redirectPolicy);
    });
  }

  /** 上游 `loadSorts(sortUrl, searchKey)`。 */
  private async loadSorts(sortUrl: string, searchKey: string): Promise<void> {
    const context = this.contextValue;
    const source = this.source;
    if (context === undefined) {
      return;
    }
    let list: RssSortItem[] = [];
    if (searchKey.length > 0) {
      // 上游：`rssSource?.searchUrl?.takeIf { it.isNotBlank() }?.let { listOf("搜索" to it) }.orEmpty()`
      const searchUrl = source === undefined ? '' : (source.searchUrl ?? '');
      if (searchUrl.length > 0) {
        const single: RssSortItem = { title: RSS_SEARCH_SORT_TITLE, url: searchUrl };
        list = [single];
      }
    } else if (sortUrl.length > 0) {
      list = RssSortParser.parseSortUrl(sortUrl);
    } else if (source !== undefined) {
      // 上游 `rssSource?.sortUrls().orEmpty()`：走带 `@js:` 求值与 `&&` 切分的那条链路。
      const rules: RssSourceRules = RssSourceRulesParser.fromSource(source);
      const pairs: RssSortPair[] = await RssSourceSortUrls.resolve(context, rules);
      if (this.disposed) {
        return;
      }
      const items: RssSortItem[] = [];
      for (let index = 0; index < pairs.length; index++) {
        const item: RssSortItem = { title: pairs[index].name, url: pairs[index].url };
        items.push(item);
      }
      list = items;
    }
    if (this.disposed) {
      return;
    }
    this.mutate((state: RssSortUiStateModel) => {
      state.sortList = RssSortUiStateModel.copySortList(list);
    });
  }

  /** 读 `shouldShowExpandButton`（上游 `bookshelfSettingsGateway.settings.map{...}`）。 */
  private readExpandButtonSetting(): void {
    const repository = this.layoutRepository;
    if (repository === undefined) {
      return;
    }
    const settings = repository.get();
    this.mutate((state: RssSortUiStateModel) => {
      state.shouldShowExpandButton = settings.showBookshelfTabMenu;
    });
  }

  /** 上游 `clearSortCache()`：删掉 `md5(sourceUrl + sortUrl)` 的缓存键。 */
  private async clearSortCache(): Promise<void> {
    const context = this.contextValue;
    const source = this.source;
    if (context === undefined || source === undefined) {
      return;
    }
    const rules: RssSourceRules = RssSourceRulesParser.fromSource(source);
    await RssSourceSortUrls.removeCache(context, rules);
  }

  /** 上游 `switchLayout()`：0→1→2→3→0 并落库。 */
  private async switchLayout(): Promise<void> {
    const repository = this.sourceRepository;
    const context = this.contextValue;
    const source = this.source;
    if (repository === undefined || context === undefined || source === undefined) {
      return;
    }
    const next = source.articleStyle < 3 ? source.articleStyle + 1 : 0;
    source.articleStyle = next;
    this.mutate((state: RssSortUiStateModel) => {
      state.articleStyle = next;
    });
    try {
      await repository.updateSources(context, [source]);
    } catch (error) {
      AppLog.put('RSS 布局切换落库失败', error instanceof Error ? error : undefined);
      this.emit(rssSortEffectShowToast(error instanceof Error ? error.message : String(error)));
    }
  }

  /** 上游 `read(rssArticle)`：写一条阅读记录。 */
  private async read(link: string, title: string): Promise<void> {
    const repository = this.recordRepository;
    const context = this.contextValue;
    const source = this.source;
    if (repository === undefined || context === undefined) {
      return;
    }
    const record: RssReadRecord = {
      record: link,
      read: true,
      origin: source === undefined ? '' : source.sourceUrl,
      sort: '',
      type: 0,
      durPos: 0,
      readTime: Date.now()
    };
    record.title = title;
    try {
      await repository.insertRecord(context, record);
    } catch (error) {
      AppLog.put('RSS 阅读记录写入失败', error instanceof Error ? error : undefined);
    }
  }

  /** 上游 `clearArticles()`：删该源全部文章并重置 order。 */
  private async clearArticles(): Promise<void> {
    const repository = this.articleRepository;
    const context = this.contextValue;
    if (repository === undefined || context === undefined) {
      return;
    }
    const url = this.state.url;
    if (url.length > 0) {
      try {
        await repository.deleteByOrigin(context, url);
      } catch (error) {
        AppLog.put('RSS 清空文章失败', error instanceof Error ? error : undefined);
      }
    }
    this.order = Date.now();
  }

  /** 上游 `setSourceVariable(variable)`；空串等价上游传 `null`。 */
  private async setSourceVariable(variable: string): Promise<void> {
    const context = this.contextValue;
    const source = this.source;
    if (context === undefined || source === undefined) {
      return;
    }
    try {
      await CacheManager.putVariable(context, source.sourceUrl, variable.length === 0 ? null : variable);
    } catch (error) {
      AppLog.put('RSS 源变量写入失败', error instanceof Error ? error : undefined);
    }
  }

  /** 上游 `getRecords()`。 */
  private async loadRecords(): Promise<void> {
    const repository = this.recordRepository;
    const context = this.contextValue;
    if (repository === undefined || context === undefined) {
      return;
    }
    try {
      const rows = await repository.getRecords(context);
      if (this.disposed) {
        return;
      }
      this.records = rows;
      this.emit(rssSortEffectRecordsLoaded());
    } catch (error) {
      AppLog.put('RSS 阅读记录读取失败', error instanceof Error ? error : undefined);
    }
  }

  /** 上游 `deleteAllRecord()`。 */
  private async deleteAllRecord(): Promise<void> {
    const repository = this.recordRepository;
    const context = this.contextValue;
    if (repository === undefined || context === undefined) {
      return;
    }
    try {
      await repository.deleteAllRecord(context);
      this.records = [];
    } catch (error) {
      AppLog.put('RSS 阅读记录清空失败', error instanceof Error ? error : undefined);
    }
  }

  /** 上游 `updateRssSourceRedirectPolicy(sourceUrl, policy)`。 */
  private async updateRedirectPolicy(redirectPolicy: string): Promise<void> {
    const repository = this.sourceRepository;
    const context = this.contextValue;
    const source = this.source;
    if (repository === undefined || context === undefined || source === undefined) {
      return;
    }
    try {
      await repository.updateRedirectPolicy(context, source.sourceUrl, redirectPolicy);
      source.redirectPolicy = redirectPolicy;
      this.mutate((state: RssSortUiStateModel) => {
        state.redirectPolicy = rssRedirectPolicyFrom(redirectPolicy);
      });
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      AppLog.put('RSS 重定向策略保存失败', error instanceof Error ? error : undefined);
      this.emit(rssSortEffectShowToast(SAVE_FAILED_PREFIX + message));
    }
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain.then(task).catch((error: Error) => {
      AppLog.put('RSS 分类容器任务失败', error);
    });
  }

  private snapshot(): RssSortUiStateModel {
    return this.state.clone();
  }

  private mutate(change: (state: RssSortUiStateModel) => void): void {
    const next = this.state.clone();
    change(next);
    this.state = next;
    const sink = this.stateSink;
    if (sink !== undefined) {
      sink(next);
    }
  }

  private emit(effect: RssSortEffect): void {
    const sink = this.effectSink;
    if (sink !== undefined) {
      sink(effect);
    }
  }
}
