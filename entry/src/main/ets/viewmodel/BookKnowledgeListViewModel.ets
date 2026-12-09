/**
 * 世界知识列表页状态容器。逐项对齐上游
 * `ui/book/knowledge/BookKnowledgeListViewModel.kt`（100 行，全文）。
 *
 * 上游成员与本地对应：
 * - `init { load() }` → 幂等 `initialize(context, bookUrl, repository)`；
 * - `onIntent(SetTypeFilter(type))` → 先写 `typeFilter` 再 `load()`；
 * - `onIntent(OpenEntry(entryId))` → 发 `OpenKnowledgeDetail(bookUrl, entryId)`；
 * - `onIntent(AddEntry)` → 发 `OpenKnowledgeDetail(bookUrl, null)`（本地 `undefined`）；
 * - `refresh()` → 页面 `onPageShow` 调（上游是 `ON_RESUME` 观察者调 `onRefresh`）；
 * - `load()`：`searchKnowledgeEntries(bookUrl, "", typeFilter, null, 50)`，
 *   摘要取 `content.take(100)`；失败只回 Toast，**列表保持原值**。
 *
 * 与上游的一处必要差异：上游 `typeFilter` 是 `String?`，本地契约用
 * `string | undefined` 表达（`undefined` = 不过滤）。页面原来把这一项硬编码成
 * `undefined` 传给仓储，导致「按类型过滤」这条链路根本走不通 —— 容器按上游
 * 透传 `state.typeFilter`，这是本次一并修掉的差异。
 */
import { BookKnowledgeEntry, BookKnowledgeRepository } from '../data/repository/BookKnowledgeRepository';
import {
  KnowledgeEntryUi, KnowledgeListEffect, KnowledgeListIntent, KnowledgeListUiState,
  emptyKnowledgeListUiState, knowledgeListEffectOpenKnowledgeDetail, knowledgeListEffectShowToast
} from '../domain/contract/BookKnowledgeListContract';

/** 上游 `R.string.knowledge_list_load_failed` 的中文串（鸿蒙侧没有 R.string）。 */
const LOAD_FAILED_TEXT: string = '知识列表加载失败';

/** 上游 `load()` 的 `limit = 50`。 */
const LIST_LIMIT: number = 50;

/** 上游 `entry.content.take(100)`。 */
const SUMMARY_LIMIT: number = 100;

export class BookKnowledgeListViewModel {
  private state: KnowledgeListUiState = emptyKnowledgeListUiState();
  private notifyState: ((state: KnowledgeListUiState) => void) | undefined = undefined;
  private notifyEffect: ((effect: KnowledgeListEffect) => void) | undefined = undefined;
  private context: Context | undefined = undefined;
  private repository: BookKnowledgeRepository | undefined = undefined;
  private disposed: boolean = false;
  private initialized: boolean = false;
  private taskChain: Promise<void> = Promise.resolve();

  bindStateSink(sink: (state: KnowledgeListUiState) => void): void {
    this.notifyState = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: KnowledgeListEffect) => void): void {
    this.notifyEffect = sink;
  }

  currentState(): KnowledgeListUiState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    this.notifyState = undefined;
    this.notifyEffect = undefined;
  }

  /** 上游 `init { load() }`。幂等。 */
  initialize(context: Context, bookUrl: string, repository: BookKnowledgeRepository): void {
    if (this.initialized) {
      return;
    }
    this.initialized = true;
    this.context = context;
    this.repository = repository;
    this.state = emptyKnowledgeListUiState();
    this.state.bookUrl = bookUrl;
    this.state.isLoading = true;
    this.enqueue((): Promise<void> => this.load());
  }

  /** 上游 `refresh()`：页面 `onPageShow` 调。 */
  refresh(): void {
    if (this.disposed) {
      return;
    }
    this.enqueue((): Promise<void> => this.load());
  }

  onIntent(intent: KnowledgeListIntent): void {
    if (this.disposed) {
      return;
    }
    if (intent.kind === 'SetTypeFilter') {
      // 上游：先写 typeFilter，再重新加载。
      const nextType: string | undefined = intent.hasTextValue ? intent.textValue : undefined;
      this.mutate((state: KnowledgeListUiState): void => {
        state.typeFilter = nextType;
      });
      this.enqueue((): Promise<void> => this.load());
      return;
    }
    if (intent.kind === 'OpenEntry') {
      this.emit(knowledgeListEffectOpenKnowledgeDetail(this.state.bookUrl, intent.textValue));
      return;
    }
    if (intent.kind === 'AddEntry') {
      // 上游 `AddEntry` → `OpenKnowledgeDetail(bookUrl, null)`。
      this.emit(knowledgeListEffectOpenKnowledgeDetail(this.state.bookUrl, undefined));
    }
  }

  private async load(): Promise<void> {
    const context = this.context;
    const repository = this.repository;
    if (context === undefined || repository === undefined) {
      return;
    }
    const bookUrl: string = this.state.bookUrl;
    if (bookUrl.length === 0) {
      return;
    }
    // 上游在协程启动后先置 isLoading=true 再取数。
    const typeFilter: string | undefined = this.state.typeFilter;
    this.mutate((state: KnowledgeListUiState): void => {
      state.isLoading = true;
    });
    try {
      const entries: BookKnowledgeEntry[] = await repository.searchKnowledgeEntries(
        context, bookUrl, '', typeFilter, undefined, LIST_LIMIT);
      if (this.disposed) {
        return;
      }
      const mapped: KnowledgeEntryUi[] = entries.map((entry: BookKnowledgeEntry): KnowledgeEntryUi => {
        return {
          id: entry.id,
          type: entry.type,
          title: entry.title,
          summary: entry.content.slice(0, SUMMARY_LIMIT),
          source: entry.source
        };
      });
      this.mutate((state: KnowledgeListUiState): void => {
        state.isLoading = false;
        state.entries = mapped;
      });
    } catch (error) {
      if (this.disposed) {
        return;
      }
      // 上游 `catch (e: Throwable)`：只置 isLoading=false 再发 Toast，列表保持原值。
      this.mutate((state: KnowledgeListUiState): void => {
        state.isLoading = false;
      });
      const message: string = error instanceof Error && error.message.length > 0
        ? error.message : LOAD_FAILED_TEXT;
      this.emit(knowledgeListEffectShowToast(message));
    }
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain.then(task).catch((error: Error): void => {
      console.error(`[BookKnowledgeList] 动作失败：${error.message}`);
    });
  }

  private snapshot(): KnowledgeListUiState {
    const source: KnowledgeListUiState = this.state;
    const entries: KnowledgeEntryUi[] = source.entries.map((entry: KnowledgeEntryUi): KnowledgeEntryUi => {
      return {
        id: entry.id,
        type: entry.type,
        title: entry.title,
        summary: entry.summary,
        source: entry.source
      };
    });
    return {
      bookUrl: source.bookUrl,
      isLoading: source.isLoading,
      typeFilter: source.typeFilter,
      entries: entries
    };
  }

  private mutate(change: (state: KnowledgeListUiState) => void): void {
    const next: KnowledgeListUiState = this.snapshot();
    change(next);
    this.state = next;
    const sink = this.notifyState;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
  }

  private emit(effect: KnowledgeListEffect): void {
    const sink = this.notifyEffect;
    if (sink !== undefined) {
      sink(effect);
    }
  }
}
