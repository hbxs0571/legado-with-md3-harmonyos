/**
 * 换封面面板状态容器。对齐上游 `ui/book/changecover/ChangeCoverViewModel.kt`（186 行）。
 *
 * 上游这个 ViewModel 是旧式写法（`MutableLiveData` + `MutableStateFlow` + `callbackFlow`），
 * 没有 Intent 层。本地按批5 统一范式收敛成「状态 + 单一 onIntent + Effect」：
 *   1. 搜索本体已在 `bookSource/ChangeCoverCoordinator`（逐条对齐上游 `search()` / `startSearch()`）；
 *   2. 本容器负责上游 `dataFlow` 的那一段：先读库里已有候选（`getEnableHasCover`）、
 *      不足两条就自动开搜、流式回填、关闭时清空（上游 `awaitClose`）；
 *   3. 上游 `searchStateData` / `isSearching` 两套状态合并成 `ChangeCoverUiState.searching` 一项。
 *
 * 与上游的两处形态差异（都是本地平台约束，不是功能缺失）：
 *   - 上游 `viewModelScope.launch(searchPool!!)` 用协程调度器控制并发；本地 `ChangeCoverCoordinator`
 *     内部用 worker 池控制并发（并发度读同一个 `threadCount`），语义等价。
 *   - 上游 `stopSearch()` 靠 `task?.cancel()` 取消在途请求；本地没有协程取消，用自增令牌
 *     `searchToken` 作废在途结果（与 `ChangeCoverSheet` 原实现同一手法）。
 */
import { ChangeCoverCandidate, ChangeCoverCoordinator, CHANGE_COVER_DEFAULT_URL } from '../bookSource/ChangeCoverCoordinator';
import {
  ChangeCoverEffect,
  ChangeCoverEffectKind,
  ChangeCoverIntent,
  ChangeCoverIntentKind,
  ChangeCoverItem,
  ChangeCoverUiState,
  ChangeCoverUiStateModel,
  changeCoverEffectDismissed,
  changeCoverEffectFailed,
  changeCoverEffectSelected
} from '../domain/contract/ChangeCoverContract';
import { SearchBookItem } from '../bookSource/SourceModels';
import { SearchBookRepository } from '../data/repository/SearchBookRepository';
import { realAuthorOf } from '../data/repository/BookExportSettings';
import { appContainer } from '../di/AppContainer';
import { AppLog } from '../lib/AppLog';
import type { common } from '@kit.AbilityKit';
import { Strings } from '../lib/Strings';

/** 上游 `AppLog.put("封面换源搜索出错\n${it.localizedMessage}", it)` 的固定前缀。 */
const SEARCH_FAILED_PREFIX: string = '封面换源搜索出错';

export class ChangeCoverViewModel {
  private state: ChangeCoverUiStateModel = new ChangeCoverUiStateModel();
  private notifyState: (state: ChangeCoverUiStateModel) => void = () => {};
  private notifyEffect: (effect: ChangeCoverEffect) => void = () => {};

  /** 书名（上游 `name`）。 */
  private name: string = '';
  /** 作者，已去掉「作者：」前缀（上游 `author`）。 */
  private author: string = '';

  /** 搜索令牌：自增即作废在途结果，等价上游 `stopSearch()` 的协程取消。 */
  private searchToken: number = 0;
  /** 是否已经为当前书名作者跑过首屏（上游 `callbackFlow` 只在该面板组合时跑一次）。 */
  private prepared: boolean = false;

  private readonly searchBooks: SearchBookRepository;

  constructor(searchBooks: SearchBookRepository) {
    this.searchBooks = searchBooks;
  }

  bindStateSink(sink: (state: ChangeCoverUiStateModel) => void): void {
    this.notifyState = sink;
    this.notifyState(this.state.clone());
  }

  bindEffectSink(sink: (effect: ChangeCoverEffect) => void): void {
    this.notifyEffect = sink;
  }

  currentState(): ChangeCoverUiState {
    return this.state.clone();
  }

  dispose(): void {
    // 上游 `onCleared() { searchPool?.close() }` + `awaitClose { searchBooks.clear(); ... }`
    this.searchToken += 1;
    this.prepared = false;
    this.notifyState = () => {};
    this.notifyEffect = () => {};
  }

  /**
   * 上游 `initData(name, author)`：换书时重置。
   *
   * 上游是 `LaunchedEffect(name, author) { viewModel.initData(name, author) }`，
   * 面板每次打开都会重跑；本地同口径，书名作者不变则不重置（避免重开面板把结果清掉）。
   */
  initData(name: string, author: string): void {
    const realAuthor: string = ChangeCoverViewModel.stripAuthorPrefix(author);
    if (this.prepared && this.name === name && this.author === realAuthor) {
      return;
    }
    this.searchToken += 1;
    this.name = name;
    this.author = realAuthor;
    this.prepared = true;
    this.mutate((state: ChangeCoverUiStateModel): void => {
      state.candidates = [];
      state.searching = false;
    });
  }

  /**
   * 上游 `callbackFlow` 的开头：读库里已有候选 → 推一次 → 不足两条就自动开搜。
   *
   * 上游判据是 `if (searchBooks.size <= 1) startSearch()`，而 `searchBooks` 不含默认封面
   * （默认封面是 `trySend` 时拼上去的），所以「库里 0 或 1 条」都算不足，要联网补。
   */
  async prepare(context: common.Context): Promise<void> {
    if (this.name.length === 0) { return; }
    const token: number = this.searchToken;
    let cached: SearchBookItem[] = [];
    try {
      cached = await this.searchBooks.enableHasCover(context, this.name, this.author);
    } catch (error) {
      AppLog.put(`${SEARCH_FAILED_PREFIX}\n${ChangeCoverViewModel.errorText(error)}`);
    }
    if (token !== this.searchToken) { return; }
    const rows: ChangeCoverItem[] = cached.map((item: SearchBookItem): ChangeCoverItem => {
      return ChangeCoverViewModel.toItem(item);
    });
    this.mutate((state: ChangeCoverUiStateModel): void => {
      state.candidates = [ChangeCoverViewModel.defaultItem(this.name, this.author)].concat(rows);
    });
    if (rows.length <= 1) {
      await this.startSearch(context);
    }
  }

  /**
   * 面板打开（上游 `show = true` 开始收集 `dataFlow`）。
   *
   * 先把书名作者灌进去（上游 `LaunchedEffect(name, author) { viewModel.initData(...) }`），
   * 再跑上游 `callbackFlow` 的开头：读库 → 推一次 → 不足两条自动开搜。
   */
  async open(context: common.Context, name: string, author: string): Promise<void> {
    this.initData(name, author);
    await this.prepare(context);
  }

  /** 上游 `startOrStopSearch()`：空闲时开搜、搜索中则停。 */
  onIntent(context: common.Context, intent: ChangeCoverIntent): void {
    if (intent.kind === ChangeCoverIntentKind.Open) {
      this.prepare(context).catch((error: Object) => {
        this.fail(error);
      });
      return;
    }
    if (intent.kind === ChangeCoverIntentKind.Select) {
      this.select(intent.textValue);
      return;
    }
    if (intent.kind === ChangeCoverIntentKind.ToggleSearch) {
      if (this.state.searching) {
        this.stopSearch();
      } else {
        this.startSearch(context).catch((error: Object) => {
          this.fail(error);
        });
      }
      return;
    }
    // Dismiss：上游 `DisposableEffect(show) { onDispose { viewModel.stopSearch() } }`
    this.stopSearch();
    this.notifyEffect(changeCoverEffectDismissed());
  }

  /** 选中一项：上游 `onSelect(item.coverUrl.orEmpty())`，面板随即关闭。 */
  private select(coverUrl: string): void {
    this.searchToken += 1;
    this.mutate((state: ChangeCoverUiStateModel): void => {
      state.searching = false;
    });
    this.notifyEffect(changeCoverEffectSelected(coverUrl));
  }

  /** 上游 `startSearch()`：先停旧任务、清空结果、再按启用书源逐个搜。 */
  private async startSearch(context: common.Context): Promise<void> {
    this.stopSearch();
    const token: number = this.searchToken;
    this.mutate((state: ChangeCoverUiStateModel): void => {
      state.candidates = [ChangeCoverViewModel.defaultItem(this.name, this.author)];
      state.searching = true;
    });
    let list: ChangeCoverCandidate[] = [];
    try {
      list = await ChangeCoverCoordinator.searchCovers(
        this.name,
        this.author,
        (candidates: ChangeCoverCandidate[]): void => {
          // 流式回填：上游每命中一本就 `trySend` 一次，界面立刻长出一项。
          if (token !== this.searchToken) { return; }
          this.mutate((state: ChangeCoverUiStateModel): void => {
            state.candidates = ChangeCoverViewModel.toItems(candidates, this.name, this.author);
          });
        }
      );
    } catch (error) {
      if (token !== this.searchToken) { return; }
      this.fail(error);
      return;
    }
    if (token !== this.searchToken) { return; }
    this.mutate((state: ChangeCoverUiStateModel): void => {
      state.candidates = ChangeCoverViewModel.toItems(list, this.name, this.author);
      state.searching = false;
    });
  }

  /** 上游 `stopSearch()`：取消在途、状态回落到「未搜索」。 */
  private stopSearch(): void {
    this.searchToken += 1;
    if (!this.state.searching) { return; }
    this.mutate((state: ChangeCoverUiStateModel): void => {
      state.searching = false;
    });
  }

  /** 上游 `.catch { AppLog.put("封面换源搜索出错\n${it.localizedMessage}", it) }`。 */
  private fail(error: Object): void {
    const message: string = ChangeCoverViewModel.errorText(error);
    AppLog.put(`${SEARCH_FAILED_PREFIX}\n${message}`);
    this.mutate((state: ChangeCoverUiStateModel): void => {
      state.searching = false;
    });
    this.notifyEffect(changeCoverEffectFailed(message));
  }

  private mutate(change: (state: ChangeCoverUiStateModel) => void): void {
    const next: ChangeCoverUiStateModel = this.state.clone();
    change(next);
    this.state = next;
    this.notifyState(next.clone());
  }

  /** 默认封面项。上游 `defaultCover`：`SearchBook(originName = "默认封面", coverUrl = "use_default_cover")`。 */
  private static defaultItem(name: string, author: string): ChangeCoverItem {
    return {
      coverUrl: CHANGE_COVER_DEFAULT_URL,
      name: name,
      author: author,
      origin: '',
      originName: Strings.get('default_cover')
    };
  }

  private static toItem(item: SearchBookItem): ChangeCoverItem {
    return {
      coverUrl: item.coverUrl,
      name: item.name,
      author: item.author,
      origin: item.origin,
      originName: item.originName
    };
  }

  private static toItems(
    candidates: ChangeCoverCandidate[], name: string, author: string
  ): ChangeCoverItem[] {
    const items: ChangeCoverItem[] = [ChangeCoverViewModel.defaultItem(name, author)];
    for (const candidate of candidates) {
      // 协调器返回的首项也是默认封面（同一个哨兵值），跳过以免重复。
      if (candidate.coverUrl === CHANGE_COVER_DEFAULT_URL) { continue; }
      items.push({
        coverUrl: candidate.coverUrl,
        name: name,
        author: author,
        origin: candidate.sourceUrl,
        originName: candidate.originName
      });
    }
    return items;
  }

  /** 上游 `author.replace(AppPattern.authorRegex, "")`。 */
  private static stripAuthorPrefix(author: string): string {
    return realAuthorOf(author);
  }

  private static errorText(error: Object): string {
    if (error instanceof Error) { return error.message; }
    return String(error);
  }
}
