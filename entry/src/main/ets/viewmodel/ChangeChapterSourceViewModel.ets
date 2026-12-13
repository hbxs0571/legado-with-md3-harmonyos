/**
 * 更换本章源（换源搜章节）状态容器。对齐上游
 * `ui/book/changesource/ChangeChapterSourceViewModel.kt`（498 行，20 支 intent）。
 *
 * 上游形态与本地落点的对应关系：
 *   1. 上游 `_uiState: MutableStateFlow` + `_effects: MutableSharedFlow` →
 *      本地「状态快照 + 单一 onIntent + Effect」（与 `ChangeCoverViewModel` 同范式）。
 *   2. 上游 `searchJob: Job?` 靠协程取消 → 本地用自增令牌 `searchToken` 作废在途结果
 *      （本地没有协程取消，与 `ChangeCoverViewModel.startSearch` 同一手法）。
 *   3. 上游 `useCase.search(...)` 是 `Flow<SearchState>`（Started/Progress/Result/Finished）
 *      → 本地 `ChangeSourceSearchUseCase.searchCandidates(...)` 只有
 *      `onProgress(completed, total, results, sourceName)` + 最终数组。因此「逐条 Result
 *      落库」改成「每次 onProgress 拿累积结果做差量落库」，语义等价（每条候选只落一次）。
 *   4. 上游 `searchRepository.enabledGroups` / `enabledSources` 是 Flow 持续订阅 →
 *      本地没有 Flow，在 `open()` 里主动读一次（`BookSourceDao.flowEnabledGroups` /
 *      `flowEnabled`）。
 *   5. 上游 `searchScope: SearchScope` 是可变对象 → 本地 `scopeRaw: string`
 *      （`bookSource/SearchScopeCodec` 的编码串），改值即改 `scopeRaw`。
 *
 * 两处**上游有、本地没有**的依赖，按既有降级处理（不新造）：
 *   - 上游排序第二项 `SourceConfig.getSourceScore(origin)`：本地 `BookScoreRepository`
 *     只存书级评分、不累积源级总分（该文件头注释已声明），这里按 0 处理，等价于该项不生效。
 *   - 上游 `bookScoreFlow(searchBook): StateFlow<Int>`：本地评分是同步读，页面直接调
 *     `bookScoreOf(book)`，不再需要 Flow。
 */
import {
  ChangeChapterSourceEffect,
  ChangeChapterSourceIntent,
  ChangeChapterSourceUiState,
  ScopeUiState,
  changeChapterSourceEffectDismiss,
  changeChapterSourceEffectReplaceContent,
  changeChapterSourceEffectShowToast,
  scopeUiStateDefault
} from '../domain/contract/ChangeChapterSourceContract';
import { SearchBook } from '../data/entities/SearchBook';
import { BookSourcePart } from '../data/entities/BookSourcePart';
import { Book, BookChapter } from '../model/Book';
import { RemoteChapter } from '../bookSource/SourceModels';
import { SearchBookRepository } from '../data/repository/SearchBookRepository';
import {
  ChangeSourceCandidate,
  ChangeSourceSearchUseCase,
  SearchToken
} from '../domain/usecase/ChangeSourceSearchUseCase';
import {
  ChangeSourceSettings,
  ChangeSourceSettingsRepository,
  copyChangeSourceSettings
} from '../data/repository/ChangeSourceSettingsRepository';
import { GetChapterContentUseCase } from '../domain/usecase/GetChapterContentUseCase';
import { BookSourceRepository } from '../data/repository/BookSourceRepository';
import { BookScoreRepository } from '../data/repository/BookScoreRepository';
import { BookSearchGateway } from '../domain/gateway/BookSearchGateway';
import { BookSourceDao } from '../data/dao/BookSourceDao';
import {
  encodeGroups,
  encodeSources,
  scopeDisplayNames,
  scopeGroupNames,
  scopeIsAll,
  scopeIsSource,
  scopeSourceUrls,
  ScopeSourceItem
} from '../bookSource/SearchScopeCodec';
import { appContainer } from '../di/AppContainer';
import { appContext } from '../di/AppContext';
import { AppLog } from '../lib/AppLog';
import { Strings } from '../lib/Strings';
import type { common } from '@kit.AbilityKit';

/** 上游 `chapterNumRegex = "^\\[(\\d+)]".toRegex()`。 */
const CHAPTER_NUM_PATTERN: RegExp = new RegExp('^\\[(\\d+)]');

/** 上游 `getToc` / `getContent` 失败时的兜底日志前缀。 */
const TOC_FAILED_PREFIX: string = '更换章节源取目录出错';
const CONTENT_FAILED_PREFIX: string = '更换章节源取正文出错';

/**
 * `ChangeChapterSourceUiState` 的可变实现（本地范式：契约放 interface，实现放容器文件）。
 * 上游直接用 `data class` 的 `copy()`；本地用 `clone()`。
 */
export class ChangeChapterSourceUiStateModel implements ChangeChapterSourceUiState {
  searchQuery: string = '';
  isSearching: boolean = false;
  searchProgressDone: number = 0;
  searchProgressMessage: string = '';
  totalSourceCount: number = 0;
  searchResults: SearchBook[] = [];
  checkAuthor: boolean = true;
  loadInfo: boolean = true;
  loadToc: boolean = true;
  loadWordCount: boolean = true;
  showToc: boolean = false;
  selectedSourceName: string = '';
  tocItems: BookChapter[] = [];
  isLoadingToc: boolean = false;
  currentTocIndex: number = -1;
  scopeState: ScopeUiState = scopeUiStateDefault();
  enabledGroups: string[] = [];
  enabledSources: BookSourcePart[] = [];
  bookMap: Map<string, SearchBook> = new Map<string, SearchBook>();

  constructor(state?: ChangeChapterSourceUiState) {
    if (state === undefined) {
      return;
    }
    this.searchQuery = state.searchQuery;
    this.isSearching = state.isSearching;
    this.searchProgressDone = state.searchProgressDone;
    this.searchProgressMessage = state.searchProgressMessage;
    this.totalSourceCount = state.totalSourceCount;
    this.searchResults = state.searchResults.slice();
    this.checkAuthor = state.checkAuthor;
    this.loadInfo = state.loadInfo;
    this.loadToc = state.loadToc;
    this.loadWordCount = state.loadWordCount;
    this.showToc = state.showToc;
    this.selectedSourceName = state.selectedSourceName;
    this.tocItems = state.tocItems.slice();
    this.isLoadingToc = state.isLoadingToc;
    this.currentTocIndex = state.currentTocIndex;
    this.scopeState = {
      isAll: state.scopeState.isAll,
      isSource: state.scopeState.isSource,
      displayNames: state.scopeState.displayNames.slice(),
      sourceUrls: state.scopeState.sourceUrls.slice()
    };
    this.enabledGroups = state.enabledGroups.slice();
    this.enabledSources = state.enabledSources.slice();
    this.bookMap = new Map<string, SearchBook>(state.bookMap);
  }

  clone(): ChangeChapterSourceUiStateModel {
    return new ChangeChapterSourceUiStateModel(this);
  }
}

export class ChangeChapterSourceViewModel {
  private state: ChangeChapterSourceUiStateModel = new ChangeChapterSourceUiStateModel();
  private notifyState: (state: ChangeChapterSourceUiStateModel) => void = () => {};
  private notifyEffect: (effect: ChangeChapterSourceEffect) => void = () => {};

  /** 上游 `oldBook: Book?`。 */
  private oldBook: Book | null = null;
  /** 上游 `chapterIndex = 0`。 */
  private chapterIndex: number = 0;
  /** 上游 `chapterTitle = ""`。 */
  private chapterTitle: string = '';
  /** 上游 `screenKey = ""`（已 trim 的过滤词）。 */
  private screenKey: string = '';
  /** 上游 `searchResults = mutableListOf<SearchBook>()`。 */
  private searchResults: SearchBook[] = [];
  /** 上游 `bookMap = mutableMapOf<String, SearchBook>()`，键是 `primaryStr() = origin + bookUrl`。 */
  private bookMap: Map<string, SearchBook> = new Map<string, SearchBook>();
  /** 上游 `searchScope: SearchScope` → 本地编码串。 */
  private scopeRaw: string = '';

  /** 搜索令牌：自增即作废在途结果，等价上游 `searchJob?.cancel()`。 */
  private searchToken: number = 0;
  /** 是否有搜索在途（上游 `searchJob?.isActive`）。 */
  private searching: boolean = false;
  /** 宿主的 Context（`initData` 时灌入，后续所有 IO 都用它）。 */
  private context: common.Context | undefined = undefined;

  bindStateSink(sink: (state: ChangeChapterSourceUiStateModel) => void): void {
    this.notifyState = sink;
    this.notifyState(this.state.clone());
  }

  bindEffectSink(sink: (effect: ChangeChapterSourceEffect) => void): void {
    this.notifyEffect = sink;
  }

  currentState(): ChangeChapterSourceUiState {
    return this.state.clone();
  }

  dispose(): void {
    // 上游 `dispose() = stopSearch()`
    this.stopSearch();
    this.searchToken += 1;
    this.context = undefined;
    this.notifyState = () => {};
    this.notifyEffect = () => {};
  }

  /**
   * 上游 `initData(book, chapterIndex, chapterTitle)`：存三字段 + 复位目录视图 + 读库。
   *
   * 上游判据是 `if (searchJob?.isActive != true)`——搜索在途时不读库（避免把正在流式
   * 长出来的结果冲掉），本地用 `this.searching` 等价判断。
   */
  async initData(context: common.Context, book: Book, chapterIndex: number,
    chapterTitle: string): Promise<void> {
    this.context = context;
    this.oldBook = book;
    this.chapterIndex = chapterIndex;
    this.chapterTitle = chapterTitle;
    this.mutate((state: ChangeChapterSourceUiStateModel): void => {
      state.showToc = false;
      state.tocItems = [];
      state.isLoadingToc = false;
      state.currentTocIndex = -1;
      state.selectedSourceName = '';
    });
    if (this.searching) {
      return;
    }
    const dbBooks: SearchBook[] = await this.getDbSearchBooks();
    if (this.searchToken !== this.searchTokenSnapshot) {
      return;
    }
    if (dbBooks.length > 0) {
      this.searchResults = [];
      for (const row of dbBooks) {
        this.searchResults.push(row);
      }
      for (const row of dbBooks) {
        this.bookMap.set(ChangeChapterSourceViewModel.primaryStr(row), row);
      }
      this.filterResults();
    } else {
      await this.startSearch();
    }
  }

  /** `initData` 里判「在途结果是否已被作废」用的快照（上游靠协程自动取消）。 */
  private searchTokenSnapshot: number = 0;

  /**
   * 面板打开：上游 `init` 里三个 collect（设置 + 两个 Flow）在本地没有 Flow，
   * 改成打开时主动读一次，然后跑 `initData`。
   */
  async open(context: common.Context, book: Book, chapterIndex: number,
    chapterTitle: string): Promise<void> {
    this.context = context;
    await this.refreshEnvironment();
    this.searchTokenSnapshot = this.searchToken;
    await this.initData(context, book, chapterIndex, chapterTitle);
  }

  /** 上游 `init` 的三个 collect 的一次性版本：四开关 + 启用分组 + 启用源。 */
  private async refreshEnvironment(): Promise<void> {
    const context: common.Context = this.contextOf();
    const settings: ChangeSourceSettings = await this.currentSettings(context);
    this.scopeRaw = settings.searchScope;
    const groups: string[] = await BookSourceDao.flowEnabledGroups(context);
    const sources: BookSourcePart[] = await BookSourceDao.flowEnabled(context);
    this.mutate((state: ChangeChapterSourceUiStateModel): void => {
      state.checkAuthor = settings.checkAuthor;
      state.loadInfo = settings.loadInfo;
      state.loadToc = settings.loadToc;
      state.loadWordCount = settings.loadWordCount;
      state.enabledGroups = groups;
      state.enabledSources = sources;
      state.scopeState = ChangeChapterSourceViewModel.scopeStateOf(this.scopeRaw);
    });
  }

  /** 单一入口：上游 `onIntent(intent)` 的 20 支。 */
  onIntent(context: common.Context, intent: ChangeChapterSourceIntent): void {
    this.context = context;
    const kind: string = intent.kind;

    if (kind === 'UpdateQuery') {
      // 上游 `screenKey = intent.query.trim()`，但 `searchQuery` 存原值（输入框要显示原样）。
      this.screenKey = intent.textValue.trim();
      this.mutate((state: ChangeChapterSourceUiStateModel): void => {
        state.searchQuery = intent.textValue;
      });
      this.filterResults();
      return;
    }

    if (kind === 'StartStopSearch') {
      if (this.searching) {
        this.stopSearch();
      } else {
        this.run(this.startSearch());
      }
      return;
    }

    if (kind === 'Refresh') {
      this.run(this.startSearch());
      return;
    }

    if (kind === 'SelectSource') {
      const book: SearchBook | undefined = intent.searchBook;
      if (book !== undefined) {
        this.run(this.selectSource(book));
      }
      return;
    }

    if (kind === 'BackFromToc') {
      this.mutate((state: ChangeChapterSourceUiStateModel): void => {
        state.showToc = false;
        state.tocItems = [];
        state.isLoadingToc = false;
        state.currentTocIndex = -1;
      });
      return;
    }

    if (kind === 'SelectChapter') {
      const chapter: BookChapter | undefined = intent.chapter;
      if (chapter !== undefined) {
        this.run(this.selectChapter(chapter));
      }
      return;
    }

    if (kind === 'SetCheckAuthor') {
      const enabled: boolean = intent.boolValue;
      this.mutate((state: ChangeChapterSourceUiStateModel): void => {
        state.checkAuthor = enabled;
      });
      this.run(this.updateSetting((value: ChangeSourceSettings): ChangeSourceSettings => {
        const next: ChangeSourceSettings = copyChangeSourceSettings(value);
        next.checkAuthor = enabled;
        return next;
      }));
      this.run(this.refreshResults());
      return;
    }

    if (kind === 'SetLoadInfo') {
      // 上游只更新设置与状态，**不重搜**（详情开关只影响下一次搜索）。
      const enabled: boolean = intent.boolValue;
      this.mutate((state: ChangeChapterSourceUiStateModel): void => {
        state.loadInfo = enabled;
      });
      this.run(this.updateSetting((value: ChangeSourceSettings): ChangeSourceSettings => {
        const next: ChangeSourceSettings = copyChangeSourceSettings(value);
        next.loadInfo = enabled;
        return next;
      }));
      return;
    }

    if (kind === 'SetLoadToc') {
      const enabled: boolean = intent.boolValue;
      this.mutate((state: ChangeChapterSourceUiStateModel): void => {
        state.loadToc = enabled;
      });
      this.run(this.updateSetting((value: ChangeSourceSettings): ChangeSourceSettings => {
        const next: ChangeSourceSettings = copyChangeSourceSettings(value);
        next.loadToc = enabled;
        return next;
      }));
      return;
    }

    if (kind === 'SetLoadWordCount') {
      const enabled: boolean = intent.boolValue;
      this.mutate((state: ChangeChapterSourceUiStateModel): void => {
        state.loadWordCount = enabled;
      });
      this.run(this.updateSetting((value: ChangeSourceSettings): ChangeSourceSettings => {
        const next: ChangeSourceSettings = copyChangeSourceSettings(value);
        next.loadWordCount = enabled;
        return next;
      }));
      if (enabled) {
        this.run(this.startSearch());
      } else {
        this.run(this.refreshResults());
      }
      return;
    }

    if (kind === 'TopSource') {
      const book: SearchBook | undefined = intent.searchBook;
      if (book !== undefined) {
        this.run(this.setBookScore(book, 1));
        this.run(this.refreshResults());
      }
      return;
    }

    if (kind === 'BottomSource') {
      const book: SearchBook | undefined = intent.searchBook;
      if (book !== undefined) {
        this.run(this.setBookScore(book, 0));
        this.run(this.refreshResults());
      }
      return;
    }

    if (kind === 'DisableSource') {
      const book: SearchBook | undefined = intent.searchBook;
      if (book !== undefined) {
        this.run(this.disableSource(book));
      }
      return;
    }

    if (kind === 'DeleteSource') {
      const book: SearchBook | undefined = intent.searchBook;
      if (book !== undefined) {
        this.run(this.deleteSource(book));
      }
      return;
    }

    if (kind === 'ShowFilterSheet') {
      // 上游 `// Handled by UI`：面板的显示状态由页面自己持有。
      return;
    }

    if (kind === 'DismissFilterSheet') {
      // 同上。
      return;
    }

    if (kind === 'SelectAllScope') {
      this.scopeRaw = encodeGroups([]);
      this.updateScopeState();
      return;
    }

    if (kind === 'ToggleScopeGroup') {
      this.toggleScopeGroup(intent.textValue);
      return;
    }

    if (kind === 'ToggleScopeSource') {
      const source: BookSourcePart | undefined = intent.source;
      if (source !== undefined) {
        this.toggleScopeSource(source);
      }
      return;
    }

    if (kind === 'ApplyScope') {
      const value: string = this.scopeRaw;
      this.run(this.updateSetting((current: ChangeSourceSettings): ChangeSourceSettings => {
        const next: ChangeSourceSettings = copyChangeSourceSettings(current);
        next.searchScope = value;
        return next;
      }));
      this.run(this.refreshResults());
      return;
    }
  }

  /** 上游 `getDbSearchBooks()`：按书名/作者/过滤词/分组读库里已有候选。 */
  private async getDbSearchBooks(): Promise<SearchBook[]> {
    const book: Book | null = this.oldBook;
    if (book === null) {
      return [];
    }
    const name: string = book.title;
    const author: string = book.author;
    if (name.length === 0) {
      return [];
    }
    // 上游 `group = when { isAll() || isSource() -> ""; else -> names.size == 1 ? names.first() : "" }`
    let group: string = '';
    if (!scopeIsAll(this.scopeRaw) && !scopeIsSource(this.scopeRaw)) {
      const names: string[] = scopeGroupNames(this.scopeRaw);
      group = names.length === 1 ? names[0] : '';
    }
    // 上游 `bookAuthor = if (settings.checkAuthor) author else ""`
    const bookAuthor: string = this.state.checkAuthor ? author : '';
    return await appContainer().searchBook.findChangeSourceBooks(
      this.contextOf(), name, bookAuthor, this.screenKey, group);
  }

  /**
   * 上游 `startSearch()`：停旧任务 → 清结果 → 落源总数 → 流式搜索 + 逐条落库。
   *
   * 上游用 `useCase.search(...)` 的 `Flow<SearchState>`；本地只有 `searchCandidates`，
   * 因此在 `onProgress` 里拿累积结果做差量：新出现的候选落库一次，然后整表重排。
   */
  private async startSearch(): Promise<void> {
    const book: Book | null = this.oldBook;
    if (book === null) {
      return;
    }
    this.stopSearch();
    const token: number = this.searchToken;
    const removedResults: SearchBook[] = this.searchResults.slice();
    this.searchResults = [];
    this.bookMap = new Map<string, SearchBook>();
    const context: common.Context = this.contextOf();
    const settings: ChangeSourceSettings = await this.currentSettings(context);
    this.scopeRaw = settings.searchScope;
    const parts: BookSourcePart[] = await appContainer().bookSearchGateway
      .getBookSourceParts({ raw: this.scopeRaw });
    if (token !== this.searchToken) {
      return;
    }
    this.mutate((state: ChangeChapterSourceUiStateModel): void => {
      state.totalSourceCount = parts.length;
      state.searchProgressDone = 0;
      state.searchProgressMessage = '';
    });
    this.filterResults();
    if (removedResults.length > 0) {
      try {
        await appContainer().searchBook.deleteSearchBooks(context, removedResults);
      } catch (error) {
        AppLog.put(`更换章节源清理旧候选出错\n${ChangeChapterSourceViewModel.errorText(error)}`);
      }
    }
    if (token !== this.searchToken) {
      return;
    }
    this.searching = true;
    this.mutate((state: ChangeChapterSourceUiStateModel): void => {
      state.isSearching = true;
    });
    const searchToken: SearchToken = new SearchToken();
    const name: string = book.title;
    const author: string = book.author;
    const onProgress: (done: number, total: number, results: ChangeSourceCandidate[],
      sourceName: string) => void = (done: number, total: number,
      results: ChangeSourceCandidate[], sourceName: string): void => {
        if (token !== this.searchToken) {
          searchToken.cancel();
          return;
        }
        this.acceptCandidates(context, results, false);
        this.mutate((state: ChangeChapterSourceUiStateModel): void => {
          state.searchProgressDone = done;
          state.searchProgressMessage = sourceName;
          state.totalSourceCount = total;
        });
      };
    let finalResults: ChangeSourceCandidate[] = [];
    try {
      finalResults = await ChangeSourceSearchUseCase.searchCandidates(
        name, author, book.origin !== undefined ? book.origin : '', settings, book, true, false,
        onProgress, searchToken);
    } catch (error) {
      this.searching = false;
      this.mutate((state: ChangeChapterSourceUiStateModel): void => {
        state.isSearching = false;
      });
      AppLog.put(`更换章节源搜索出错\n${ChangeChapterSourceViewModel.errorText(error)}`);
      this.notifyEffect(changeChapterSourceEffectShowToast(
        ChangeChapterSourceViewModel.errorText(error)));
      return;
    }
    if (token !== this.searchToken) {
      return;
    }
    this.acceptCandidates(context, finalResults, true);
    this.searching = false;
    // 上游 `Finished -> isSearching = false`
    this.mutate((state: ChangeChapterSourceUiStateModel): void => {
      state.isSearching = false;
    });
  }

  /**
   * 把一批候选并进 `searchResults`：新出现的候选落库一次，然后整表重排。
   *
   * 上游是「每来一条 `Result` 就 `searchResults.add` + `bookMap[key]` + `saveSearchBook` +
   * `filterResults()`」，本地 `onProgress` 给的是累积数组，所以按 `primaryStr` 判重后
   * 只落新增项，效果一致。
   */
  private acceptCandidates(context: common.Context, candidates: ChangeSourceCandidate[],
    final: boolean): void {
    const added: SearchBook[] = [];
    for (const candidate of candidates) {
      if (candidate.book === null) {
        // 上游失败的源根本不发 `Result`，这里跳过。
        continue;
      }
      const row: SearchBook | undefined = ChangeChapterSourceViewModel.toSearchBook(candidate);
      if (row === undefined) {
        continue;
      }
      const key: string = ChangeChapterSourceViewModel.primaryStr(row);
      if (this.bookMap.has(key)) {
        continue;
      }
      this.bookMap.set(key, row);
      this.searchResults.push(row);
      added.push(row);
    }
    for (const row of added) {
      // 上游 `searchRepository.saveSearchBook(searchBook)`
      appContainer().searchBook.saveSearchBook(context, row).catch((error: Object) => {
        AppLog.put(`更换章节源落库候选出错\n${ChangeChapterSourceViewModel.errorText(error)}`);
      });
    }
    this.filterResults();
    if (final) {
      this.mutate((state: ChangeChapterSourceUiStateModel): void => {
        state.searchResults = this.state.searchResults.slice();
      });
    }
  }

  /** 上游 `stopSearch()`：取消在途、状态回落到「未搜索」。 */
  private stopSearch(): void {
    this.searchToken += 1;
    this.searching = false;
    if (!this.state.isSearching) {
      return;
    }
    this.mutate((state: ChangeChapterSourceUiStateModel): void => {
      state.isSearching = false;
    });
  }

  /** 上游 `refreshResults()`：重读库里候选，空了就重搜。 */
  private async refreshResults(): Promise<void> {
    const token: number = this.searchToken;
    const dbBooks: SearchBook[] = await this.getDbSearchBooks();
    if (token !== this.searchToken) {
      return;
    }
    this.searchResults = [];
    this.bookMap = new Map<string, SearchBook>();
    if (dbBooks.length > 0) {
      for (const row of dbBooks) {
        this.searchResults.push(row);
        this.bookMap.set(ChangeChapterSourceViewModel.primaryStr(row), row);
      }
      this.filterResults();
    } else {
      await this.startSearch();
    }
  }

  /**
   * 上游 `filterResults()`：按 `screenKey` 过滤（书名 / 源名），再按上游 comparator 排序。
   *
   * 上游 comparator 六项：`bookScore` 降 → `SourceConfig.getSourceScore` 降 →
   * `chapterWordCount > 1000` 降 → `getChapterNum(chapterWordCountText)` 降 →
   * `chapterWordCount` 降 → `originOrder` 升；后三项只在 `loadWordCount` 打开时参与。
   * 本地没有源级评分（见文件头注释），第二项按 0 处理即跳过。
   */
  private filterResults(): void {
    const key: string = this.screenKey;
    let filtered: SearchBook[] = this.searchResults.slice();
    if (key.length > 0) {
      filtered = this.searchResults.filter((book: SearchBook): boolean => {
        return book.name.indexOf(key) >= 0 || book.originName.indexOf(key) >= 0;
      });
    }
    const loadWordCount: boolean = this.state.loadWordCount;
    filtered.sort((left: SearchBook, right: SearchBook): number => {
      return ChangeChapterSourceViewModel.compareResults(left, right, loadWordCount);
    });
    this.mutate((state: ChangeChapterSourceUiStateModel): void => {
      state.searchResults = filtered;
      state.bookMap = new Map<string, SearchBook>(this.bookMap);
    });
  }

  /** 上游 comparator（见 `filterResults` 注释）。返回负值表示 `left` 排在前面。 */
  private static compareResults(left: SearchBook, right: SearchBook,
    loadWordCount: boolean): number {
    const leftScore: number = appContainer().bookScore
      .get(left.origin, left.name, left.author);
    const rightScore: number = appContainer().bookScore
      .get(right.origin, right.name, right.author);
    if (leftScore !== rightScore) {
      return rightScore - leftScore;
    }
    if (loadWordCount) {
      const leftBig: number = left.chapterWordCount > 1000 ? 1 : 0;
      const rightBig: number = right.chapterWordCount > 1000 ? 1 : 0;
      if (leftBig !== rightBig) {
        return rightBig - leftBig;
      }
      const leftNum: number = ChangeChapterSourceViewModel.getChapterNum(left.chapterWordCountText);
      const rightNum: number = ChangeChapterSourceViewModel.getChapterNum(right.chapterWordCountText);
      if (leftNum !== rightNum) {
        return rightNum - leftNum;
      }
      if (left.chapterWordCount !== right.chapterWordCount) {
        return right.chapterWordCount - left.chapterWordCount;
      }
    }
    return left.originOrder - right.originOrder;
  }

  /** 上游 `getChapterNum(text)`：从 `"[12] 章节名\n字数：3456"` 里取出 12。 */
  private static getChapterNum(text: string | null): number {
    if (text === null || text.trim().length === 0) {
      return 0;
    }
    const matched: RegExpMatchArray | null = text.match(CHAPTER_NUM_PATTERN);
    if (matched === null) {
      return 0;
    }
    const value: number = Number.parseInt(matched[1], 10);
    return Number.isNaN(value) ? 0 : value;
  }

  /**
   * 上游 `selectSource(searchBook)`：切到目录视图并取该源的目录。
   *
   * 上游 `getToc` 返回 `List<BookChapter>`；本地 `GetChapterContentUseCase.getToc`
   * 返回 `RemoteChapter[]`，这里按 `bookSource/OnlineBookService.ets:184-206` 的口径投影，
   * 因为 `tocItems` 的类型与 `getDurChapterIndex` 的入参都是 `BookChapter`。
   */
  private async selectSource(searchBook: SearchBook): Promise<void> {
    const context: common.Context = this.contextOf();
    const book: Book = ChangeChapterSourceViewModel.toBook(searchBook);
    this.mutate((state: ChangeChapterSourceUiStateModel): void => {
      state.showToc = true;
      state.selectedSourceName = searchBook.originName;
      state.isLoadingToc = true;
      state.currentTocIndex = -1;
    });
    const token: number = this.searchToken;
    try {
      const tocResult = await appContainer().getChapterContent.getToc(book);
      if (token !== this.searchToken) {
        return;
      }
      const bookUrl: string = book.contentPath !== undefined ? book.contentPath : book.id;
      const toc: BookChapter[] = [];
      for (let index = 0; index < tocResult.chapters.length; index++) {
        toc.push(ChangeChapterSourceViewModel.toBookChapter(tocResult.chapters[index], index, bookUrl));
      }
      const totalChapterNum: number = ChangeChapterSourceViewModel.totalChapterNumOf(this.oldBook);
      let currentTocIndex: number = appContainer().getChapterContent
        .getDurChapterIndex(this.chapterIndex, this.chapterTitle, toc, totalChapterNum);
      if (currentTocIndex < 0 || currentTocIndex >= toc.length) {
        currentTocIndex = -1;
      }
      this.mutate((state: ChangeChapterSourceUiStateModel): void => {
        state.tocItems = toc;
        state.isLoadingToc = false;
        state.currentTocIndex = currentTocIndex;
      });
    } catch (error) {
      AppLog.put(`${TOC_FAILED_PREFIX}\n${ChangeChapterSourceViewModel.errorText(error)}`);
      this.mutate((state: ChangeChapterSourceUiStateModel): void => {
        state.showToc = false;
        state.isLoadingToc = false;
        state.currentTocIndex = -1;
      });
      this.notifyEffect(changeChapterSourceEffectShowToast(Strings.get('error_load_toc')));
    }
  }

  /**
   * 上游 `selectChapter(chapter)`：取选中章的正文，替换阅读器正文并关面板。
   *
   * 上游从 `searchResults.find { it.originName == selectedSourceName }` 反查源，
   * 这里同样反查（不用 `bookMap`，因为 `bookMap` 的键是 `origin + bookUrl`）。
   */
  private async selectChapter(chapter: BookChapter): Promise<void> {
    const book: Book | null = this.oldBook;
    if (book === null) {
      return;
    }
    const selectedSourceName: string = this.state.selectedSourceName;
    let selectedSearchBook: SearchBook | undefined = undefined;
    for (const row of this.state.searchResults) {
      if (row.originName === selectedSourceName) {
        selectedSearchBook = row;
        break;
      }
    }
    if (selectedSearchBook === undefined) {
      return;
    }
    this.mutate((state: ChangeChapterSourceUiStateModel): void => {
      state.isLoadingToc = true;
    });
    const token: number = this.searchToken;
    const searchBook: Book = ChangeChapterSourceViewModel.toBook(selectedSearchBook);
    const toc: BookChapter[] = this.state.tocItems;
    const nextIndex: number = chapter.index + 1;
    const nextChapterUrl: string | undefined = nextIndex >= 0 && nextIndex < toc.length
      ? toc[nextIndex].url : undefined;
    try {
      const content: string = await appContainer().getChapterContent
        .getContent(searchBook, chapter, nextChapterUrl);
      if (token !== this.searchToken) {
        return;
      }
      this.mutate((state: ChangeChapterSourceUiStateModel): void => {
        state.isLoadingToc = false;
      });
      this.notifyEffect(changeChapterSourceEffectReplaceContent(content));
      this.notifyEffect(changeChapterSourceEffectDismiss());
    } catch (error) {
      if (token !== this.searchToken) {
        return;
      }
      AppLog.put(`${CONTENT_FAILED_PREFIX}\n${ChangeChapterSourceViewModel.errorText(error)}`);
      this.mutate((state: ChangeChapterSourceUiStateModel): void => {
        state.isLoadingToc = false;
      });
      this.notifyEffect(changeChapterSourceEffectShowToast(Strings.get('error_get_content')));
    }
  }

  /** 上游 `updateScopeState()`：按 `searchScope` 重灌 `ScopeUiState`。 */
  private updateScopeState(): void {
    const scopeState: ScopeUiState = ChangeChapterSourceViewModel.scopeStateOf(this.scopeRaw);
    this.mutate((state: ChangeChapterSourceUiStateModel): void => {
      state.scopeState = scopeState;
    });
  }

  /**
   * 上游 `ToggleScopeGroup(groupName)`：
   * `if (isSource()) update("")` → 在 `displayNames` 里增删 → `update(selected)`。
   */
  private toggleScopeGroup(groupName: string): void {
    if (scopeIsSource(this.scopeRaw)) {
      this.scopeRaw = encodeGroups([]);
    }
    const selected: Set<string> = new Set<string>(scopeDisplayNames(this.scopeRaw));
    if (selected.has(groupName)) {
      selected.delete(groupName);
    } else {
      selected.add(groupName);
    }
    const list: string[] = [];
    selected.forEach((name: string): void => {
      list.push(name);
    });
    this.scopeRaw = encodeGroups(list);
    this.updateScopeState();
  }

  /**
   * 上游 `ToggleScopeSource(source)`：
   * `selectedUrls = if (isSource()) sourceUrls.toMutableSet() else mutableSetOf()` →
   * 按 `bookSourceUrl` 增删 → 空则 `update("")`，否则用当前启用源里筛出的子集编码。
   */
  private toggleScopeSource(source: BookSourcePart): void {
    const selectedUrls: Set<string> = scopeIsSource(this.scopeRaw)
      ? new Set<string>(scopeSourceUrls(this.scopeRaw))
      : new Set<string>();
    const url: string = source.bookSourceUrl;
    if (selectedUrls.has(url)) {
      selectedUrls.delete(url);
    } else {
      selectedUrls.add(url);
    }
    if (selectedUrls.size === 0) {
      this.scopeRaw = encodeSources([]);
    } else {
      const picked: ScopeSourceItem[] = [];
      for (const part of this.state.enabledSources) {
        if (selectedUrls.has(part.bookSourceUrl)) {
          picked.push({ name: part.bookSourceName, url: part.bookSourceUrl });
        }
      }
      this.scopeRaw = encodeSources(picked);
    }
    this.updateScopeState();
  }

  /** 上游 `updateSetting(transform) = launch { gateway.update(transform) }`。 */
  private async updateSetting(transform: (value: ChangeSourceSettings) => ChangeSourceSettings):
    Promise<void> {
    const context: common.Context = this.contextOf();
    try {
      await appContainer().changeSourceSettings.update(context, transform);
    } catch (error) {
      AppLog.put(`更换章节源写设置出错\n${ChangeChapterSourceViewModel.errorText(error)}`);
    }
  }

  /** 上游 `useCase.topSource` / `bottomSource` = `setBookScore(book, 1 / 0)`。 */
  private async setBookScore(book: SearchBook, score: number): Promise<void> {
    const context: common.Context = this.contextOf();
    await appContainer().bookScore.set(context, book.origin, book.name, book.author, score);
  }

  /**
   * 面板上的「置顶」按钮：上游 `onBookScoreClick(sb)` =
   * `setBookScore(sb, currentScore > 0 ? 0 : 1)`，本地 `BookScoreRepository.toggle` 等价。
   */
  async toggleBookScore(context: common.Context, book: SearchBook): Promise<void> {
    await appContainer().bookScore.toggle(context, book.origin, book.name, book.author);
    this.filterResults();
  }

  /** 上游 `bookScoreFlow(searchBook)` 的同步版：页面直接读，不需要 Flow。 */
  bookScoreOf(book: SearchBook): number {
    return appContainer().bookScore.get(book.origin, book.name, book.author);
  }

  /**
   * 范围筛选面板确认（上游 `ApplyScope` 的实际语义）。
   *
   * 上游 `ScopeSelectSheet` 是受控面板：勾选时逐项发 `SelectAllScope` / `ToggleScopeGroup` /
   * `ToggleScopeSource`，`searchScope` 早就改好了，`ApplyScope` 只负责落库 + 重搜。
   * 本地 `components/booksource/ScopeSelectSheet.ets` 是 draft 内部状态、点「确认」才一次性
   * 回传（`ScopeSelection`），所以选中项必须在这里编码，否则落库的是打开面板前的旧值。
   */
  async applyScope(groupNames: string[], sourceNames: string[], sourceUrls: string[],
    isSourceScope: boolean): Promise<void> {
    const sources: ScopeSourceItem[] = [];
    for (let index = 0; index < sourceUrls.length; index += 1) {
      const name: string = index < sourceNames.length ? sourceNames[index] : '';
      sources.push({ name: name, url: sourceUrls[index] });
    }
    this.scopeRaw = isSourceScope ? encodeSources(sources) : encodeGroups(groupNames);
    this.updateScopeState();
    const value: string = this.scopeRaw;
    await this.updateSetting((current: ChangeSourceSettings): ChangeSourceSettings => {
      const next: ChangeSourceSettings = copyChangeSourceSettings(current);
      next.searchScope = value;
      return next;
    });
    await this.refreshResults();
  }

  /**
   * 上游 `useCase.disableSource(searchBook)`：把该书源置为停用。
   * 本地 `BookSourceRepository.disableOne` 逐行对齐（`BookSourceDao.enable(..., false)` + 缓存同步）。
   */
  private async disableSource(book: SearchBook): Promise<void> {
    const context: common.Context = this.contextOf();
    try {
      await appContainer().bookSource.disableOne(context, book.origin);
    } catch (error) {
      AppLog.put(`更换章节源停用书源出错\n${ChangeChapterSourceViewModel.errorText(error)}`);
    }
    this.dropResult(book);
  }

  /**
   * 上游 `useCase.deleteSource(searchBook)`：`SourceHelp.deleteBookSource(origin)` +
   * `searchBookDao.delete(searchBook)`。本地 `BookSourceRepository.deleteOne` 做前一半，
   * 后一半走 `SearchBookRepository.deleteSearchBooks`。
   */
  private async deleteSource(book: SearchBook): Promise<void> {
    const context: common.Context = this.contextOf();
    try {
      await appContainer().bookSource.deleteOne(context, book.origin);
    } catch (error) {
      AppLog.put(`更换章节源删除书源出错\n${ChangeChapterSourceViewModel.errorText(error)}`);
    }
    try {
      await appContainer().searchBook.deleteSearchBooks(context, [book]);
    } catch (error) {
      AppLog.put(`更换章节源删除候选出错\n${ChangeChapterSourceViewModel.errorText(error)}`);
    }
    this.dropResult(book);
  }

  /** 上游 `searchResults.remove(book)` + `filterResults()`。 */
  private dropResult(book: SearchBook): void {
    const key: string = ChangeChapterSourceViewModel.primaryStr(book);
    this.bookMap.delete(key);
    const kept: SearchBook[] = [];
    for (const row of this.searchResults) {
      if (ChangeChapterSourceViewModel.primaryStr(row) !== key) {
        kept.push(row);
      }
    }
    this.searchResults = kept;
    this.filterResults();
  }

  private async currentSettings(context: common.Context): Promise<ChangeSourceSettings> {
    const repo: ChangeSourceSettingsRepository = appContainer().changeSourceSettings;
    await repo.load(context);
    return copyChangeSourceSettings(repo.current());
  }

  private contextOf(): common.Context {
    const context: common.Context | undefined = this.context;
    return context !== undefined ? context : appContext();
  }

  private mutate(change: (state: ChangeChapterSourceUiStateModel) => void): void {
    const next: ChangeChapterSourceUiStateModel = this.state.clone();
    change(next);
    this.state = next;
    this.notifyState(next.clone());
  }

  /** 异步动作统一收口，避免每处都写 `.catch`。 */
  private run(action: Promise<void>): void {
    action.catch((error: Object) => {
      AppLog.put(`更换章节源动作出错\n${ChangeChapterSourceViewModel.errorText(error)}`);
    });
  }

  /** 上游 `SearchBook.primaryStr() = origin + bookUrl`。 */
  private static primaryStr(book: SearchBook): string {
    return book.origin + book.bookUrl;
  }

  /** 上游 `Book.totalChapterNum`（本地是 `chapterCount: string`），解析失败给 0。 */
  private static totalChapterNumOf(book: Book | null): number {
    if (book === null) {
      return 0;
    }
    const raw: string | undefined = book.chapterCount;
    if (raw === undefined || raw.length === 0) {
      return 0;
    }
    const value: number = Number.parseInt(raw, 10);
    return Number.isNaN(value) ? 0 : value;
  }

  /** 按 `searchScope` 编码串算出 `ScopeUiState`（上游 `updateScopeState` 的取值口径）。 */
  private static scopeStateOf(raw: string): ScopeUiState {
    return {
      isAll: scopeIsAll(raw),
      isSource: scopeIsSource(raw),
      displayNames: scopeDisplayNames(raw),
      sourceUrls: scopeSourceUrls(raw)
    };
  }

  /**
   * `ChangeSourceCandidate` → 表行 `SearchBook`。
   *
   * 字段来源：`book` 是引擎层搜到的 `SearchBookItem`，其余（字数、响应时间、源序）
   * 由 `ChangeSourceSearchUseCase` 的探测阶段补齐。`book === null` 的候选是失败项，
   * 上游不发 `Result`，调用方已跳过。
   */
  private static toSearchBook(candidate: ChangeSourceCandidate): SearchBook | undefined {
    const item = candidate.book;
    if (item === null) {
      return undefined;
    }
    const row: SearchBook = {
      bookUrl: item.bookUrl,
      origin: candidate.sourceUrl,
      originName: candidate.sourceName,
      type: item.type === undefined ? 8 : item.type,
      name: item.name,
      author: item.author,
      kind: item.kind.length > 0 ? item.kind : null,
      coverUrl: item.coverUrl.length > 0 ? item.coverUrl : null,
      intro: item.intro.length > 0 ? item.intro : null,
      wordCount: item.wordCount.length > 0 ? item.wordCount : null,
      latestChapterTitle: candidate.lastChapterTitle.length > 0 ? candidate.lastChapterTitle : null,
      tocUrl: item.tocUrl,
      time: Date.now(),
      variable: item.variable === undefined ? null : item.variable,
      originOrder: candidate.originOrder,
      chapterWordCountText: candidate.chapterWordCountText.length > 0
        ? candidate.chapterWordCountText : null,
      chapterWordCount: candidate.chapterWordCount,
      respondTime: candidate.respondTime
    };
    if (item.infoHtml !== undefined) {
      row.infoHtml = item.infoHtml;
    }
    return row;
  }

  /**
   * 上游 `SearchBook.toBook()`（`data/entities/SearchBook.kt:126-145`）。
   *
   * 本地 `Book` 与上游字段名的对应：`title` ↔ `name`、`contentPath` ↔ `bookUrl`
   * （`GetChapterContentUseCase.bookUrlOf` 就是这么读的）、`description` ↔ `intro`、
   * `lastChapter` ↔ `latestChapterTitle`。上游 `listIntro = intro` 本地没有对应字段。
   */
  private static toBook(book: SearchBook): Book {
    const result: Book = {
      id: book.bookUrl,
      title: book.name,
      author: book.author,
      category: book.kind !== null ? book.kind : '',
      lastChapter: book.latestChapterTitle !== null ? book.latestChapterTitle : '',
      progress: 0,
      isLocal: false,
      chapterIndex: 0,
      chapterProgress: 0,
      coverUri: book.coverUrl !== null ? book.coverUrl : undefined,
      contentPath: book.bookUrl,
      type: book.type,
      description: book.intro !== null ? book.intro : '',
      latestChapterTitle: book.latestChapterTitle !== null ? book.latestChapterTitle : undefined,
      wordCount: book.wordCount !== null ? book.wordCount : undefined,
      order: book.originOrder,
      origin: book.origin,
      originName: book.originName,
      notShelf: false,
      tocUrl: book.tocUrl
    };
    if (book.variable !== null) {
      result.variable = book.variable;
    }
    if (book.infoHtml !== undefined && book.infoHtml !== null) {
      result.infoHtml = book.infoHtml;
    }
    if (book.tocHtml !== undefined && book.tocHtml !== null) {
      result.tocHtml = book.tocHtml;
    }
    return result;
  }

  /**
   * `RemoteChapter` → `BookChapter`，逐字照
   * `bookSource/OnlineBookService.ets:184-206` 的投影口径（目录列表要显示分卷层级）。
   */
  private static toBookChapter(chapter: RemoteChapter, index: number,
    bookUrl: string): BookChapter {
    const volume: boolean = chapter.isVolume === true;
    return {
      url: chapter.url,
      title: chapter.title,
      isVolume: volume,
      tocLevel: volume ? 0 : 1,
      bookUrl: bookUrl,
      index: index,
      isVip: chapter.isVip === true,
      isPay: chapter.isPay === true,
      variable: chapter.variable !== undefined ? chapter.variable : ''
    };
  }

  private static errorText(error: Object): string {
    if (error instanceof Error) {
      return error.message;
    }
    return String(error);
  }
}
