/**
 * 书源调试页状态容器。
 *
 * 逐项对齐上游 `ui/book/source/debug/BookSourceDebugViewModel.kt`（151 行，全文）：
 *   - 上游 `init` 不自动 load，由页面 `Load(sourceUrl)` 触发；本地保留同样时序，
 *     但 `initialize` 只建立依赖、不读数据。
 *   - 上游 `session: Debug.Session?` 提供 `events: Flow<Event>`；本地引擎没有可读的
 *     日志流（`BookSourceDebugContext` 是拉取式、宿主未透传），因此用
 *     `bookSource/BookSourceDebugCoordinator.ets` 的 `DebugEventBus` 当会话事件源 ——
 *     它的 `{kind,message,timestamp,elapsedMs}` 与上游 `Debug.Event` 同形，
 *     `MAX_LOG_ENTRIES=1000` 也与上游 `takeLast(MAX_LOG_ENTRIES)` 一致。
 *   - 上游 `onDebugEvent` 的终态规则逐字照搬：`Error→Failed`、`Completed→Success`，
 *     其余 kind 保持原状态。
 *   - 上游 `Session.emit` 在 Error/Completed 时关闭会话；本地由协调器 `run()` 返回
 *     `DebugRunResult` 充当终态，容器在 await 之后用它兜底（协调器目前不发 Completed）。
 *   - `nextId` 上游是 `AtomicLong`，本地由总线内部递增，容器不再自己发号。
 */
import { BookSource } from '../model/BookSource';
import {
  DebugEntry, DebugEventKind, DebugFilter, DebugStatus, DebugTarget
} from '../bookSource/BookSourceDebugModels';
import {
  BookSourceDebugCoordinator, DebugEventBus, DebugRunResult
} from '../bookSource/BookSourceDebugCoordinator';
import { ExploreKindParser } from '../bookSource/ExploreKind';
import { appContainer } from '../di/AppContainer';
import {
  BookSourceDebugEffect, BookSourceDebugExampleUi, BookSourceDebugIntent, BookSourceDebugUiState,
  bookSourceDebugEffectShowMessage, emptyBookSourceDebugUiState
} from '../domain/contract/BookSourceDebugContract';

/** 可变的界面状态实现，字段与契约接口逐项对应。 */
export class BookSourceDebugUiStateModel implements BookSourceDebugUiState {
  sourceName: string = '';
  query: string = '';
  target: DebugTarget = 'Search';
  status: DebugStatus = 'Loading';
  filter: DebugFilter = 'All';
  entries: DebugEntry[] = [];
  examples: BookSourceDebugExampleUi[] = [];
  selectedEntryId: number | undefined = undefined;

  constructor(state?: BookSourceDebugUiState) {
    if (state !== undefined) {
      this.sourceName = state.sourceName;
      this.query = state.query;
      this.target = state.target;
      this.status = state.status;
      this.filter = state.filter;
      this.entries = state.entries.map((entry: DebugEntry) => BookSourceDebugUiStateModel.copyEntry(entry));
      this.examples = state.examples.map((example: BookSourceDebugExampleUi) =>
      BookSourceDebugUiStateModel.copyExample(example));
      this.selectedEntryId = state.selectedEntryId;
    }
  }

  /** 深拷贝：状态快照不能与调用方共享引用。 */
  clone(): BookSourceDebugUiStateModel {
    return new BookSourceDebugUiStateModel(this);
  }

  /** 逐字段复制日志条目（ArkTS 不能用对象展开语法）。 */
  static copyEntry(entry: DebugEntry): DebugEntry {
    return {
      id: entry.id,
      kind: entry.kind,
      message: entry.message,
      timestamp: entry.timestamp,
      elapsedMs: entry.elapsedMs
    };
  }

  static copyExample(example: BookSourceDebugExampleUi): BookSourceDebugExampleUi {
    return { title: example.title, target: example.target, value: example.value };
  }
}

/** 发现分类投影（只取调试示例要的 title/url 两项）。 */
interface DebugKindExample {
  title: string;
  url: string;
}

export class BookSourceDebugViewModel {
  private state: BookSourceDebugUiStateModel = new BookSourceDebugUiStateModel(emptyBookSourceDebugUiState());
  private stateSink: ((state: BookSourceDebugUiState) => void) | undefined = undefined;
  private effectSink: ((effect: BookSourceDebugEffect) => void) | undefined = undefined;
  private source: BookSource | undefined = undefined;
  private disposed: boolean = false;
  /** 本容器是否正在跑一次调试：对应上游 `session != null`。 */
  private running: boolean = false;
  /** 总线回调要能反注册，存成字段保证同一个函数引用。 */
  private busListener: (entries: DebugEntry[]) => void = (entries: DebugEntry[]): void => {
    this.onBusEntries(entries);
  };

  bindStateSink(sink: (state: BookSourceDebugUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: BookSourceDebugEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): BookSourceDebugUiState {
    return this.snapshot();
  }

  /**
   * 页面 `aboutToDisappear` 调。
   *
   * 对应上游 `onCleared()`：取消 session。本地没有可取消的协程句柄，
   * 停掉总线即让协调器在下一个 checkpoint 退出（`BookSourceDebugCoordinator.checkStop()`）。
   */
  dispose(): void {
    this.disposed = true;
    if (this.running) {
      DebugEventBus.stop();
      this.running = false;
    }
    DebugEventBus.unsubscribe(this.busListener);
    this.stateSink = undefined;
    this.effectSink = undefined;
  }

  /**
   * 建立依赖并订阅总线。
   *
   * 上游容器构造时就持有 `repository`；本地书源走 `appContainer().bookSource` 同步整表，
   * 不需要 context，但为与其余容器同形仍接收 context（不使用）。
   */
  initialize(_context: Context | undefined): void {
    DebugEventBus.subscribe(this.busListener);
  }

  onIntent(intent: BookSourceDebugIntent): void {
    if (this.disposed) {
      return;
    }
    const kind: string = intent.kind;
    if (kind === 'Load') {
      this.load(intent.textValue.length === 0 ? undefined : intent.textValue);
      return;
    }
    if (kind === 'SetQuery') {
      this.mutate((state: BookSourceDebugUiStateModel): void => {
        state.query = intent.textValue;
      });
      return;
    }
    if (kind === 'SelectTarget') {
      const target: DebugTarget = intent.textValue as DebugTarget;
      this.mutate((state: BookSourceDebugUiStateModel): void => {
        state.target = target;
      });
      return;
    }
    if (kind === 'SelectFilter') {
      const filter: DebugFilter = intent.textValue as DebugFilter;
      this.mutate((state: BookSourceDebugUiStateModel): void => {
        state.filter = filter;
      });
      return;
    }
    if (kind === 'UseExample') {
      const example: BookSourceDebugExampleUi | undefined = intent.example;
      if (example === undefined) {
        return;
      }
      // 上游 `UseExample` 同时改 target 与 query。
      this.mutate((state: BookSourceDebugUiStateModel): void => {
        state.target = example.target;
        state.query = example.value;
      });
      return;
    }
    if (kind === 'ShowEntry') {
      this.mutate((state: BookSourceDebugUiStateModel): void => {
        state.selectedEntryId = intent.numberValue;
      });
      return;
    }
    if (kind === 'DismissEntry') {
      this.mutate((state: BookSourceDebugUiStateModel): void => {
        state.selectedEntryId = undefined;
      });
      return;
    }
    if (kind === 'Start') {
      this.start();
      return;
    }
    if (kind === 'Stop') {
      this.stop();
      return;
    }
    if (kind === 'Clear') {
      // 上游 `Clear` 只清 entries，不动 selectedEntryId —— 选中项随 entries 消失自然失效。
      DebugEventBus.clear();
      this.mutate((state: BookSourceDebugUiStateModel): void => {
        state.entries = [];
      });
    }
  }

  /**
   * 对齐上游 `load(sourceUrl)`：
   * 书源不存在 → `status=Failed` + `ShowMessage("未获取到书源")`；
   * 否则示例 = [关键字→搜索, "系统"→搜索, 各发现分类→发现]，去重后把首个示例值灌进 query。
   */
  private load(sourceUrl: string | undefined): void {
    let loaded: BookSource | undefined = undefined;
    if (sourceUrl !== undefined) {
      const all: BookSource[] = appContainer().bookSource.getAll();
      for (const item of all) {
        if (item.bookSourceUrl === sourceUrl) {
          loaded = item;
          break;
        }
      }
    }
    this.source = loaded;
    if (loaded === undefined) {
      this.mutate((state: BookSourceDebugUiStateModel): void => {
        state.status = 'Failed';
      });
      this.emit(bookSourceDebugEffectShowMessage('未获取到书源'));
      return;
    }
    const loadedSource: BookSource = loaded;
    const examples: BookSourceDebugExampleUi[] = this.buildExamples(loadedSource);
    this.mutate((state: BookSourceDebugUiStateModel): void => {
      state.sourceName = loadedSource.bookSourceName;
      state.query = examples.length > 0 ? examples[0].value : '';
      state.status = 'Idle';
      state.examples = examples;
    });
  }

  /**
   * 上游 `load()` 里的 `buildList { ... }` 三段：
   * `ruleSearch.checkKeyWord`（空则「我的」）→ 搜索、`"系统"` → 搜索、`exploreKinds()` 每个 url 非空的 → 发现。
   *
   * `exploreKinds()` 在 `BookSourceExtensions.kt:52-103`，本地等价物是
   * `ExploreKindParser.parse(exploreUrlOf(source.exploreUrl))`。上游那层 `try/catch` 兜底
   * （拿不到分类就当没有）这里照搬：解析出 `ERROR:` 分类不算示例。
   */
  private buildExamples(source: BookSource): BookSourceDebugExampleUi[] {
    const ruleSearchText: string = source.ruleSearch === undefined || source.ruleSearch === null
      ? '' : source.ruleSearch;
    const configured: string = this.readCheckKeyWord(ruleSearchText);
    const keyword: string = configured.trim().length === 0 ? '我的' : configured;
    const raw: BookSourceDebugExampleUi[] = [];
    raw.push({ title: keyword, target: 'Search', value: keyword });
    raw.push({ title: '系统', target: 'Search', value: '系统' });
    let kinds: DebugKindExample[] = [];
    try {
      const exploreUrl: string = ExploreKindParser.exploreUrlOf(source.exploreUrl);
      const parsed = ExploreKindParser.parse(exploreUrl);
      for (const kind of parsed) {
        if (kind.title.startsWith('ERROR:')) {
          continue;
        }
        const url: string = kind.url;
        if (url.trim().length === 0) {
          continue;
        }
        kinds.push({ title: kind.title, url: url });
      }
    } catch (_) {
      kinds = [];
    }
    for (const kind of kinds) {
      raw.push({ title: kind.title, target: 'Explore', value: kind.url });
    }
    // 上游 `.distinctBy { it.target to it.value }`。
    const seen: string[] = [];
    const result: BookSourceDebugExampleUi[] = [];
    for (const item of raw) {
      const key: string = item.target + '::' + item.value;
      if (seen.indexOf(key) >= 0) {
        continue;
      }
      seen.push(key);
      result.push(item);
    }
    return result;
  }

  /** 从 `ruleSearch` 列（JSON 文本）取 `checkKeyWord`；取不到返回空串。 */
  private readCheckKeyWord(ruleSearch: string | undefined): string {
    if (ruleSearch === undefined || ruleSearch.length === 0) {
      return '';
    }
    try {
      const parsed = JSON.parse(ruleSearch) as Record<string, Object>;
      if (parsed === null || typeof parsed !== 'object') {
        return '';
      }
      const value: Object = parsed['checkKeyWord'];
      return typeof value === 'string' ? value as string : '';
    } catch (_) {
      return '';
    }
  }

  /**
   * 对齐上游 `start()`：
   * 无源 → `ShowMessage("未获取到书源")`；query 空 → `ShowMessage("调试内容不能为空")`；
   * 否则清日志、`status=Running`、按 target 拼 key 起会话。
   */
  private start(): void {
    const current: BookSource | undefined = this.source;
    if (current === undefined) {
      this.emit(bookSourceDebugEffectShowMessage('未获取到书源'));
      return;
    }
    const query: string = this.state.query;
    if (query.trim().length === 0) {
      this.emit(bookSourceDebugEffectShowMessage('调试内容不能为空'));
      return;
    }
    if (this.running) {
      DebugEventBus.stop();
    }
    // 上游 `entries = persistentListOf(); status = Running`。
    DebugEventBus.clear();
    this.running = true;
    this.mutate((state: BookSourceDebugUiStateModel): void => {
      state.entries = [];
      state.selectedEntryId = undefined;
      state.status = 'Running';
    });
    const sourceUrl: string = current.bookSourceUrl;
    const target: DebugTarget = this.state.target;
    // key 协议（搜索原文 / 发现:: / ++ / --）由协调器内部按 `buildDebugKey` 拼，容器不再重复拼。
    BookSourceDebugCoordinator.run(sourceUrl, target, query).then((result: DebugRunResult): void => {
      if (this.disposed) {
        return;
      }
      this.running = false;
      // 协调器目前不发 Completed 事件，终态由返回值兜底；已被事件判成 Failed 的保持 Failed。
      this.mutate((state: BookSourceDebugUiStateModel): void => {
        if (state.status === 'Running') {
          state.status = result.status;
        }
      });
    }).catch((error: Error): void => {
      if (this.disposed) {
        return;
      }
      this.running = false;
      this.mutate((state: BookSourceDebugUiStateModel): void => {
        if (state.status === 'Running') {
          state.status = 'Failed';
        }
      });
      this.emit(bookSourceDebugEffectShowMessage(error.message));
    });
  }

  /** 对齐上游 `stop()`：取消会话；Running 则置 Cancelled。 */
  private stop(): void {
    DebugEventBus.stop();
    this.running = false;
    this.mutate((state: BookSourceDebugUiStateModel): void => {
      if (state.status === 'Running') {
        state.status = 'Cancelled';
      }
    });
  }

  /**
   * 总线回调：整份快照替换 entries，并按「新增条目的 kind」推进状态。
   *
   * 上游是逐条 `onDebugEvent`，这里为了不重放历史条目，只对 `lastId` 之后的新条目应用终态规则；
   * 清空后 id 从头开始（`DebugEventBus.clear()` 把 seq 归零），所以用「长度变小即视为重置」兜底。
   */
  private onBusEntries(entries: DebugEntry[]): void {
    if (this.disposed) {
      return;
    }
    const previous: DebugEntry[] = this.state.entries;
    const reset: boolean = entries.length < previous.length;
    let lastSeenId: number = 0;
    if (!reset && previous.length > 0) {
      lastSeenId = previous[previous.length - 1].id;
    }
    let nextStatus: DebugStatus = this.state.status;
    for (const entry of entries) {
      if (!reset && entry.id <= lastSeenId) {
        continue;
      }
      if (entry.kind === 'Error') {
        nextStatus = 'Failed';
      } else if (entry.kind === 'Completed') {
        nextStatus = 'Success';
      }
    }
    this.mutate((state: BookSourceDebugUiStateModel): void => {
      state.entries = entries.map((entry: DebugEntry) => BookSourceDebugUiStateModel.copyEntry(entry));
      state.status = nextStatus;
    });
  }

  private snapshot(): BookSourceDebugUiState {
    const source: BookSourceDebugUiStateModel = this.state;
    return {
      sourceName: source.sourceName,
      query: source.query,
      target: source.target,
      status: source.status,
      filter: source.filter,
      entries: source.entries.map((entry: DebugEntry) => BookSourceDebugUiStateModel.copyEntry(entry)),
      examples: source.examples.map((example: BookSourceDebugExampleUi) =>
      BookSourceDebugUiStateModel.copyExample(example)),
      selectedEntryId: source.selectedEntryId
    };
  }

  private mutate(change: (state: BookSourceDebugUiStateModel) => void): void {
    const next: BookSourceDebugUiStateModel = this.state.clone();
    change(next);
    this.state = next;
    const sink = this.stateSink;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
  }

  private emit(effect: BookSourceDebugEffect): void {
    const sink = this.effectSink;
    if (sink !== undefined) {
      sink(effect);
    }
  }
}

/** 事件种类在本容器内只用于类型标注，再导出一次方便页面少一个 import。 */
export type BookSourceDebugEventKindRef = DebugEventKind;
