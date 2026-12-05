/**
 * RSS 源调试页状态容器。逐项对齐上游
 * `ui/rss/source/debug/RssSourceDebugViewModel.kt`（100 行，全文）。
 *
 * 上游成员与本地对应：
 * - `_uiState` / `_effects` → 本类的 `state` 与两个 sink；
 * - `init` 不在上游（上游由 Screen 的 LaunchedEffect 发 `Load`），本地同样由页面调 `initialize` 再发 `Load`；
 * - `onIntent` 十支 → 本类 `onIntent` 十支，逐支照搬；
 * - `load(url)` → 仓储按 url 找源、造示例、`query="我的"`、`status=Idle`；找不到源时 `status=Failed` + Toast；
 * - `start()` → 校验源与 query，重置条目与状态，交给协调器跑；
 * - `stop()` → 让协调器停下，`Running` 才转 `Cancelled`；
 * - `onDebugEvent` → 条目追加并裁到 1000 条，`Error→Failed`、`Completed→Success`。
 *
 * 与上游的一处实现差异（不是行为差异）：上游 `Debug.Session` 是一条 Flow，本地协调器把条目推进
 * `DebugEventBus`，因此这里订阅总线而不是订阅 session —— 两者都保证「一次调试一条流、结束后不再来条目」。
 */
import {
  RssSourceDebugEffect, RssSourceDebugExampleUi, RssSourceDebugIntent, RssSourceDebugTarget,
  RssSourceDebugUiState, emptyRssSourceDebugUiState, rssSourceDebugEffectShowMessage
} from '../domain/contract/RssSourceDebugContract';
import { DebugEntry, DebugEventKind, DebugStatus } from '../bookSource/BookSourceDebugModels';
import { DebugEventBus, DebugRunResult } from '../bookSource/BookSourceDebugCoordinator';
import { RssSourceDebugCoordinator } from '../bookSource/RssSourceDebugCoordinator';
import { RssSourceRules, RssSourceRulesParser } from '../bookSource/RssSourceRules';
import { RssSortPair, RssSourceSortUrls } from '../bookSource/RssSourceSortUrls';
import { RssSource } from '../model/RssSource';
import { RssSourceDao } from '../data/dao/RssSourceDao';
import { appContainer } from '../di/AppContainer';

/** 上游 `Debug` 的条目上限：`takeLast(1000)`。 */
const MAX_ENTRIES: number = 1000;
/** 上游 `load()` 的默认查询词。 */
const DEFAULT_QUERY: string = '我的';

export class RssSourceDebugViewModel {
  private state: RssSourceDebugUiState = emptyRssSourceDebugUiState();
  private notifyState: ((state: RssSourceDebugUiState) => void) | undefined = undefined;
  private notifyEffect: ((effect: RssSourceDebugEffect) => void) | undefined = undefined;
  private context: Context | undefined = undefined;
  private source: RssSource | undefined = undefined;
  private rules: RssSourceRules | undefined = undefined;
  private running: boolean = false;
  private disposed: boolean = false;
  private taskChain: Promise<void> = Promise.resolve();
  /** 总线订阅回调，dispose 时要用同一个引用退订。 */
  private onBusEvent: (entries: DebugEntry[]) => void = (entries: DebugEntry[]): void => {
    this.applyBusEntries(entries);
  };

  bindStateSink(sink: (state: RssSourceDebugUiState) => void): void {
    this.notifyState = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: RssSourceDebugEffect) => void): void {
    this.notifyEffect = sink;
  }

  currentState(): RssSourceDebugUiState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    this.stop();
    DebugEventBus.unsubscribe(this.onBusEvent);
    this.notifyState = undefined;
    this.notifyEffect = undefined;
  }

  onIntent(intent: RssSourceDebugIntent): void {
    if (this.disposed) {
      return;
    }
    if (intent.kind === 'Load') {
      this.enqueue((): Promise<void> => this.load(intent.sourceUrl));
      return;
    }
    if (intent.kind === 'SetQuery') {
      this.mutate((state: RssSourceDebugUiState): void => {
        state.query = intent.textValue;
      });
      return;
    }
    if (intent.kind === 'SelectTarget') {
      this.mutate((state: RssSourceDebugUiState): void => {
        state.target = intent.target;
      });
      return;
    }
    if (intent.kind === 'SelectFilter') {
      this.mutate((state: RssSourceDebugUiState): void => {
        state.filter = intent.filter;
      });
      return;
    }
    if (intent.kind === 'UseExample') {
      const example = intent.example;
      if (example === undefined) {
        return;
      }
      this.mutate((state: RssSourceDebugUiState): void => {
        state.target = example.target;
        state.query = example.value;
      });
      return;
    }
    if (intent.kind === 'ShowEntry') {
      this.mutate((state: RssSourceDebugUiState): void => {
        state.selectedEntryId = intent.entryId;
      });
      return;
    }
    if (intent.kind === 'DismissEntry') {
      this.mutate((state: RssSourceDebugUiState): void => {
        state.selectedEntryId = undefined;
      });
      return;
    }
    if (intent.kind === 'Start') {
      this.enqueue((): Promise<void> => this.start());
      return;
    }
    if (intent.kind === 'Stop') {
      this.stop();
      return;
    }
    if (intent.kind === 'Clear') {
      // 上游 `copy(entries = persistentListOf())`；本地同时清总线，否则订阅回调会把旧条目灌回来。
      DebugEventBus.clear();
      this.mutate((state: RssSourceDebugUiState): void => {
        state.entries = [];
      });
    }
  }

  /** 上游 `load(url)`：找源、造示例、灌默认查询词、状态转 Idle。 */
  private async load(sourceUrl: string): Promise<void> {
    const context = this.context;
    if (context === undefined) {
      return;
    }
    const all: RssSource[] = appContainer().rssSource.getAll();
    let loaded: RssSource | undefined = undefined;
    if (sourceUrl.length > 0) {
      for (const item of all) {
        if (item.sourceUrl === sourceUrl) {
          loaded = item;
          break;
        }
      }
      // 缓存快照只在 `RssSourceRepository.load()` 之后才非空；调试页可能先于订阅页打开，
      // 所以缓存没命中时直接查表（上游 `RssSourceEditRepository.findByUrl` 就是查 DAO）。
      if (loaded === undefined) {
        loaded = await RssSourceDao.getByKey(context, sourceUrl);
      }
    }
    this.source = loaded;
    if (loaded === undefined) {
      this.mutate((state: RssSourceDebugUiState): void => {
        state.status = 'Failed';
      });
      this.emit(rssSourceDebugEffectShowMessage('未获取到订阅源'));
      return;
    }
    const rules: RssSourceRules = RssSourceRulesParser.fromSource(loaded);
    this.rules = rules;
    // 上游：前两条固定是「我的」「系统」两条搜索示例，其余是各分类（地址非空的才收）。
    const examples: RssSourceDebugExampleUi[] = [];
    examples.push(RssSourceDebugViewModel.exampleOf('我的', RssSourceDebugTarget.Search, '我的'));
    examples.push(RssSourceDebugViewModel.exampleOf('系统', RssSourceDebugTarget.Search, '系统'));
    const pairs: RssSortPair[] = await RssSourceSortUrls.resolve(context, rules);
    for (const pair of pairs) {
      if (pair.url.length === 0) {
        continue;
      }
      examples.push(RssSourceDebugViewModel.exampleOf(pair.name, RssSourceDebugTarget.Sort, pair.url));
    }
    const distinct: RssSourceDebugExampleUi[] = RssSourceDebugViewModel.distinctExamples(examples);
    const name: string = loaded.sourceName;
    this.mutate((state: RssSourceDebugUiState): void => {
      state.sourceName = name;
      state.query = DEFAULT_QUERY;
      state.examples = distinct;
      state.status = 'Idle';
    });
  }

  /** 上游 `start()`：校验 → 清条目 → 转 Running → 起调试。 */
  private async start(): Promise<void> {
    const context = this.context;
    const rules = this.rules;
    if (context === undefined) {
      return;
    }
    if (rules === undefined) {
      this.emit(rssSourceDebugEffectShowMessage('未获取到订阅源'));
      return;
    }
    const state = this.snapshot();
    if (state.query.trim().length === 0) {
      this.emit(rssSourceDebugEffectShowMessage('调试内容不能为空'));
      return;
    }
    // 上游 `session?.cancel()`：上一次还在跑就先停。
    if (this.running) {
      this.stop();
    }
    DebugEventBus.begin();
    DebugEventBus.subscribe(this.onBusEvent);
    this.running = true;
    this.mutate((current: RssSourceDebugUiState): void => {
      current.entries = [];
      current.status = 'Running';
    });
    const target: string = state.target === RssSourceDebugTarget.Sort
      ? 'Sort'
      : (state.target === RssSourceDebugTarget.Content ? 'Content' : 'Search');
    const result: DebugRunResult =
      await RssSourceDebugCoordinator.run(context, rules.sourceUrl, target, state.query);
    if (this.disposed) {
      return;
    }
    this.running = false;
    // 上游 collectSession 收完事件后：若还是同一个 session，就把它置空并把 Running 转 Cancelled。
    // 协调器已经按 Error/Completed 推过终态条目，这里只补「既非成功也非失败」的收尾。
    if (result.status === 'Cancelled') {
      this.mutate((current: RssSourceDebugUiState): void => {
        if (current.status === 'Running') {
          current.status = 'Cancelled';
        }
      });
    }
  }

  /** 上游 `stop()`：取消会话，只有 Running 才转 Cancelled。 */
  private stop(): void {
    DebugEventBus.stop();
    this.running = false;
    this.mutate((state: RssSourceDebugUiState): void => {
      if (state.status === 'Running') {
        state.status = 'Cancelled';
      }
    });
  }

  /** 总线推来新条目：整体替换并逐条判定终态（对齐上游 `onDebugEvent`）。 */
  private applyBusEntries(entries: DebugEntry[]): void {
    if (this.disposed) {
      return;
    }
    const kept: DebugEntry[] = entries.length > MAX_ENTRIES
      ? entries.slice(entries.length - MAX_ENTRIES)
      : entries.slice();
    this.mutate((state: RssSourceDebugUiState): void => {
      state.entries = kept;
      const last: DebugEntry | undefined = kept.length > 0 ? kept[kept.length - 1] : undefined;
      if (last === undefined) {
        return;
      }
      const kind: DebugEventKind = last.kind;
      if (kind === 'Error') {
        state.status = 'Failed';
      } else if (kind === 'Completed') {
        state.status = 'Success';
      }
    });
  }

  /** 上游 `distinctBy { it.target to it.value }`。 */
  private static distinctExamples(list: RssSourceDebugExampleUi[]): RssSourceDebugExampleUi[] {
    const seen: string[] = [];
    const result: RssSourceDebugExampleUi[] = [];
    for (const item of list) {
      const key: string = `${item.target}:${item.value}`;
      if (seen.indexOf(key) >= 0) {
        continue;
      }
      seen.push(key);
      result.push(item);
    }
    return result;
  }

  private static exampleOf(title: string, target: RssSourceDebugTarget, value: string): RssSourceDebugExampleUi {
    const example: RssSourceDebugExampleUi = { title: title, target: target, value: value };
    return example;
  }

  /** 页面调：把 context 交给容器（上游靠 Koin 注入，本地没有容器作用域）。 */
  initialize(context: Context, sourceUrl: string): void {
    if (this.disposed) {
      return;
    }
    this.context = context;
    this.enqueue((): Promise<void> => this.load(sourceUrl));
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain.then(task).catch((error: Error): void => {
      console.error(`[RssSourceDebug] 动作失败：${error.message}`);
    });
  }

  private snapshot(): RssSourceDebugUiState {
    const source: RssSourceDebugUiState = this.state;
    const entries: DebugEntry[] = source.entries.map((entry: DebugEntry): DebugEntry => {
      return {
        id: entry.id, kind: entry.kind, message: entry.message,
        timestamp: entry.timestamp, elapsedMs: entry.elapsedMs
      };
    });
    const examples: RssSourceDebugExampleUi[] =
      source.examples.map((example: RssSourceDebugExampleUi): RssSourceDebugExampleUi => {
        return { title: example.title, target: example.target, value: example.value };
      });
    return {
      sourceName: source.sourceName,
      query: source.query,
      target: source.target,
      status: source.status,
      filter: source.filter,
      entries: entries,
      examples: examples,
      selectedEntryId: source.selectedEntryId
    };
  }

  private mutate(change: (state: RssSourceDebugUiState) => void): void {
    const next: RssSourceDebugUiState = this.snapshot();
    change(next);
    this.state = next;
    const sink = this.notifyState;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
  }

  private emit(effect: RssSourceDebugEffect): void {
    const sink = this.notifyEffect;
    if (sink !== undefined) {
      sink(effect);
    }
  }
}
