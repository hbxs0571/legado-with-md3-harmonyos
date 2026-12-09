/**
 * 事件列表页状态容器。逐项对齐上游
 * `ui/book/knowledge/BookEventListViewModel.kt`（98 行，全文）。
 *
 * 上游成员与本地对应：
 * - `init { load() }` → 幂等 `initialize(context, bookUrl)`；
 * - `onIntent(OpenEvent(eventId))` → 发 `EventListEffect.OpenEventDetail(bookUrl, eventId)`；
 * - `onIntent(AddEvent)` → 发 `EventListEffect.OpenEventDetail(bookUrl, null)`（本地空串）；
 * - `refresh()` → 页面 `onPageShow` 调它（上游是 `ON_RESUME` 观察者调 `onRefresh`）；
 * - `load()`：`getCharacterEvents(bookUrl, null, null, 100)` + `getCharacterProfiles(bookUrl, 200)`
 *   反查人物名；失败只回 Toast，**列表保持原值**（上游同样只 `copy(isLoading = false)`）。
 *
 * 上游 limit 是 100；本地 `pages/knowledge/EventListPage.ets` 原来写的是 200，
 * 这里按上游改回 100 —— 上限影响「最近 100 条」的语义，不是随便取的大数。
 */
import {
  BookCharacterEvent, BookCharacterProfile, BookKnowledgeRepository
} from '../data/repository/BookKnowledgeRepository';
import {
  EventListEffect, EventListItemUi, EventListIntent, EventListUiState,
  emptyEventListUiState, eventListEffectOpenEventDetail, eventListEffectShowToast
} from '../domain/contract/BookEventListContract';

/** 上游 `R.string.event_list_load_failed` 的中文串（鸿蒙侧没有 R.string）。 */
const LOAD_FAILED_TEXT: string = '事件列表加载失败';

export class BookEventListViewModel {
  private state: EventListUiState = emptyEventListUiState();
  private notifyState: ((state: EventListUiState) => void) | undefined = undefined;
  private notifyEffect: ((effect: EventListEffect) => void) | undefined = undefined;
  private context: Context | undefined = undefined;
  private repository: BookKnowledgeRepository | undefined = undefined;
  private disposed: boolean = false;
  private initialized: boolean = false;
  private taskChain: Promise<void> = Promise.resolve();

  bindStateSink(sink: (state: EventListUiState) => void): void {
    this.notifyState = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: EventListEffect) => void): void {
    this.notifyEffect = sink;
  }

  currentState(): EventListUiState {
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
    this.state = emptyEventListUiState();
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

  onIntent(intent: EventListIntent): void {
    if (this.disposed) {
      return;
    }
    // 上游两支都只发 Effect，不碰状态。
    if (intent.kind === 'OpenEvent') {
      this.emit(eventListEffectOpenEventDetail(this.state.bookUrl, intent.textValue));
      return;
    }
    if (intent.kind === 'AddEvent') {
      this.emit(eventListEffectOpenEventDetail(this.state.bookUrl, ''));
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
    this.mutate((state: EventListUiState): void => {
      state.isLoading = true;
    });
    try {
      const events: BookCharacterEvent[] =
        await repository.getCharacterEvents(context, bookUrl, undefined, undefined, 100);
      const profiles: BookCharacterProfile[] =
        await repository.getCharacterProfiles(context, bookUrl, 200);
      if (this.disposed) {
        return;
      }
      const nameMap: Map<string, string> = new Map<string, string>();
      for (let index = 0; index < profiles.length; index++) {
        nameMap.set(profiles[index].id, profiles[index].name);
      }
      const entries: EventListItemUi[] = events.map((event: BookCharacterEvent): EventListItemUi => {
        return {
          id: event.id,
          chapterTitle: event.chapterTitle,
          eventTimeText: event.eventTimeText,
          content: event.content,
          importance: event.importance,
          characterName: nameMap.get(event.characterId) ?? ''
        };
      });
      this.mutate((state: EventListUiState): void => {
        state.isLoading = false;
        state.entries = entries;
      });
    } catch (error) {
      if (this.disposed) {
        return;
      }
      // 上游 `catch (e: Throwable)`：只置 isLoading=false 再发 Toast，列表保持原值。
      this.mutate((state: EventListUiState): void => {
        state.isLoading = false;
      });
      const message: string = error instanceof Error && error.message.length > 0
        ? error.message : LOAD_FAILED_TEXT;
      this.emit(eventListEffectShowToast(message));
    }
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain.then(task).catch((error: Error): void => {
      console.error(`[BookEventList] 动作失败：${error.message}`);
    });
  }

  private snapshot(): EventListUiState {
    const source: EventListUiState = this.state;
    const entries: EventListItemUi[] = source.entries.map((entry: EventListItemUi): EventListItemUi => {
      return {
        id: entry.id,
        chapterTitle: entry.chapterTitle,
        eventTimeText: entry.eventTimeText,
        content: entry.content,
        importance: entry.importance,
        characterName: entry.characterName
      };
    });
    return { bookUrl: source.bookUrl, isLoading: source.isLoading, entries: entries };
  }

  private mutate(change: (state: EventListUiState) => void): void {
    const next: EventListUiState = this.snapshot();
    change(next);
    this.state = next;
    const sink = this.notifyState;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
  }

  private emit(effect: EventListEffect): void {
    const sink = this.notifyEffect;
    if (sink !== undefined) {
      sink(effect);
    }
  }
}
