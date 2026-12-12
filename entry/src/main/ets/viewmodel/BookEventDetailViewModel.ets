/**
 * 事件详情页状态容器。逐项对齐上游
 * `ui/book/knowledge/BookEventDetailViewModel.kt`（175 行，全文）。
 *
 * 上游成员与本地对应：
 * - `init { load() }` → 幂等 `initialize(context, bookUrl, eventId, repository)`；
 * - `onIntent` 六支：前五支只改状态，`Save` 走 `save()`；
 * - `load()`：`eventId ?: return`（新建不加载）→ `getCharacterEvents(bookUrl, null, null, 200)`
 *   找同 id 事件 → 找到则 `getCharacterProfiles(bookUrl, 200)` 反查人物名，五个字段一次性写回；
 *   找不到发 `event_not_found`；异常发 `localizedMessage ?: load_failed`；
 * - `save()`：`content.trim()` 为空发 `event_content_empty` 并中止；`characterName.trim()` 非空时
 *   `getCharacterProfile(bookUrl, name)` 查不到就**新建一条人物档案**再 upsert；
 *   事件实体沿用 `existing?.source / confidence / schemaVersion / createdAt`（上游 `?:` 语义）。
 *
 * 上游的 `currentEvent` 私有字段在本地是 `currentEvent`，作用是保存时沿用已有字段，
 * 不重新查库；`load()` 里赋值，`save()` 成功后也回填。
 */
import {
  BookCharacterEvent, BookCharacterProfile, BookKnowledgeRepository
} from '../data/repository/BookKnowledgeRepository';
import { BK_SOURCE_USER, BK_STATUS_ACTIVE } from '../data/repository/BookKnowledgeRepository';
import {
  EventDetailEffect, EventDetailIntent, EventDetailUiState,
  emptyEventDetailUiState, eventDetailEffectShowToast
} from '../domain/contract/BookEventListContract';
import { Strings } from '../lib/Strings';

/** 上游 `getCharacterEvents(..., limit = 200)` / `getCharacterProfiles(..., 200)` 的两处上限。 */
const EVENT_SCAN_LIMIT: number = 200;
const PROFILE_SCAN_LIMIT: number = 200;

export class BookEventDetailViewModel {
  private state: EventDetailUiState = emptyEventDetailUiState();
  private notifyState: ((state: EventDetailUiState) => void) | undefined = undefined;
  private notifyEffect: ((effect: EventDetailEffect) => void) | undefined = undefined;
  private context: Context | undefined = undefined;
  private repository: BookKnowledgeRepository | undefined = undefined;
  /** 上游 `private var currentEvent: BookCharacterEvent?`。 */
  private currentEvent: BookCharacterEvent | undefined = undefined;
  private disposed: boolean = false;
  private initialized: boolean = false;
  private taskChain: Promise<void> = Promise.resolve();

  bindStateSink(sink: (state: EventDetailUiState) => void): void {
    this.notifyState = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: EventDetailEffect) => void): void {
    this.notifyEffect = sink;
  }

  currentState(): EventDetailUiState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    this.notifyState = undefined;
    this.notifyEffect = undefined;
  }

  /**
   * 上游 `init { load() }` 与构造器初值 `isLoading = eventId != null`。
   * 幂等：同一容器只初始化一次，重复调用直接返回。
   */
  initialize(context: Context, bookUrl: string, eventId: string | undefined,
    repository: BookKnowledgeRepository): void {
    if (this.initialized) {
      return;
    }
    this.initialized = true;
    this.context = context;
    this.repository = repository;
    const state: EventDetailUiState = emptyEventDetailUiState();
    state.bookUrl = bookUrl;
    state.eventId = eventId;
    // 上游构造器：`isLoading = eventId != null`，新建页不转圈。
    state.isLoading = eventId !== undefined && eventId.length > 0;
    this.state = state;
    if (state.isLoading) {
      this.enqueue((): Promise<void> => this.load());
    }
  }

  onIntent(intent: EventDetailIntent): void {
    if (this.disposed) {
      return;
    }
    if (intent.kind === 'SetCharacterName') {
      this.mutate((state: EventDetailUiState): void => {
        state.characterName = intent.textValue;
      });
      return;
    }
    if (intent.kind === 'SetChapterTitle') {
      this.mutate((state: EventDetailUiState): void => {
        state.chapterTitle = intent.textValue;
      });
      return;
    }
    if (intent.kind === 'SetEventTimeText') {
      this.mutate((state: EventDetailUiState): void => {
        state.eventTimeText = intent.textValue;
      });
      return;
    }
    if (intent.kind === 'SetContent') {
      this.mutate((state: EventDetailUiState): void => {
        state.content = intent.textValue;
      });
      return;
    }
    if (intent.kind === 'SetImportance') {
      this.mutate((state: EventDetailUiState): void => {
        state.importance = intent.numberValue;
      });
      return;
    }
    if (intent.kind === 'Save') {
      this.enqueue((): Promise<void> => this.save());
    }
  }

  /** 上游 `load()`。 */
  private async load(): Promise<void> {
    const context = this.context;
    const repository = this.repository;
    if (context === undefined || repository === undefined) {
      return;
    }
    const eventId: string | undefined = this.state.eventId;
    // 上游 `val eventId = state.eventId ?: return`：新建页不查库。
    if (eventId === undefined || eventId.length === 0) {
      return;
    }
    const bookUrl: string = this.state.bookUrl;
    this.mutate((state: EventDetailUiState): void => {
      state.isLoading = true;
    });
    try {
      const events: BookCharacterEvent[] =
        await repository.getCharacterEvents(context, bookUrl, undefined, undefined, EVENT_SCAN_LIMIT);
      if (this.disposed) {
        return;
      }
      const found: BookCharacterEvent | undefined =
        events.find((event: BookCharacterEvent): boolean => event.id === eventId);
      if (found === undefined) {
        this.currentEvent = undefined;
        this.mutate((state: EventDetailUiState): void => {
          state.isLoading = false;
        });
        this.emit(eventDetailEffectShowToast(Strings.get('event_not_found', '事件不存在')));
        return;
      }
      this.currentEvent = found;
      const profiles: BookCharacterProfile[] =
        await repository.getCharacterProfiles(context, bookUrl, PROFILE_SCAN_LIMIT);
      if (this.disposed) {
        return;
      }
      const owner: BookCharacterProfile | undefined =
        profiles.find((profile: BookCharacterProfile): boolean => profile.id === found.characterId);
      const characterName: string = owner !== undefined ? owner.name : '';
      // 上游五个字段一次性 copy，中间不产生「半个状态」。
      this.mutate((state: EventDetailUiState): void => {
        state.isLoading = false;
        state.characterName = characterName;
        state.chapterTitle = found.chapterTitle;
        state.eventTimeText = found.eventTimeText;
        state.content = found.content;
        state.importance = found.importance;
      });
    } catch (error) {
      if (this.disposed) {
        return;
      }
      this.mutate((state: EventDetailUiState): void => {
        state.isLoading = false;
      });
      this.emit(eventDetailEffectShowToast(this.errorMessage(error, 'load_failed', '加载失败')));
    }
  }

  /** 上游 `save()`。 */
  private async save(): Promise<void> {
    const context = this.context;
    const repository = this.repository;
    if (context === undefined || repository === undefined) {
      return;
    }
    const state: EventDetailUiState = this.snapshot();
    const content: string = state.content.trim();
    if (content.length === 0) {
      this.emit(eventDetailEffectShowToast(
        Strings.get('event_content_empty', '事件内容不能为空')));
      return;
    }
    this.mutate((current: EventDetailUiState): void => {
      current.isSaving = true;
    });
    try {
      const characterName: string = state.characterName.trim();
      let character: BookCharacterProfile | undefined = undefined;
      if (characterName.length > 0) {
        character = await repository.getCharacterProfile(context, state.bookUrl, characterName);
        if (character === undefined) {
          const now: number = Date.now();
          const created: BookCharacterProfile = {
            id: BookEventDetailViewModel.newId(),
            bookUrl: state.bookUrl,
            name: characterName,
            aliasesJson: '[]',
            avatarUri: undefined,
            tagsJson: '[]',
            role: '',
            voiceGender: 'unknown',
            voiceAgeBand: 'unknown',
            personality: '',
            summary: '',
            status: BK_STATUS_ACTIVE,
            source: BK_SOURCE_USER,
            confidence: 1,
            schemaVersion: 1,
            createdAt: now,
            updatedAt: now
          };
          await repository.upsertCharacterProfile(context, created);
          character = created;
        }
      }
      if (this.disposed) {
        return;
      }
      const now: number = Date.now();
      const existing: BookCharacterEvent | undefined = this.currentEvent;
      const eventId: string = existing !== undefined
        ? existing.id
        : (state.eventId !== undefined && state.eventId.length > 0
          ? state.eventId : BookEventDetailViewModel.newId());
      const event: BookCharacterEvent = {
        id: eventId,
        bookUrl: state.bookUrl,
        characterId: character !== undefined ? character.id : '',
        chapterIndex: existing !== undefined ? existing.chapterIndex : undefined,
        chapterTitle: state.chapterTitle.trim(),
        eventTimeText: state.eventTimeText.trim(),
        content: content,
        importance: state.importance,
        sourceTextHash: existing !== undefined ? existing.sourceTextHash : undefined,
        evidenceJson: existing !== undefined ? existing.evidenceJson : '[]',
        // 上游 `source = existing?.source ?: SOURCE_USER` 等四个 `?:` 语义。
        source: existing !== undefined ? existing.source : BK_SOURCE_USER,
        confidence: existing !== undefined ? existing.confidence : 1,
        schemaVersion: existing !== undefined ? existing.schemaVersion : 1,
        createdAt: existing !== undefined ? existing.createdAt : now,
        updatedAt: now
      };
      await repository.upsertCharacterEvent(context, event);
      if (this.disposed) {
        return;
      }
      this.currentEvent = event;
      this.mutate((current: EventDetailUiState): void => {
        current.eventId = event.id;
        current.isSaving = false;
      });
      this.emit(eventDetailEffectShowToast(Strings.get('knowledge_saved', '已保存')));
    } catch (error) {
      if (this.disposed) {
        return;
      }
      this.mutate((current: EventDetailUiState): void => {
        current.isSaving = false;
      });
      this.emit(eventDetailEffectShowToast(this.errorMessage(error, 'save_failed', '保存失败')));
    }
  }

  /** 上游 `e.localizedMessage ?: getString(默认键)`。 */
  private errorMessage(error: Object, key: string, fallback: string): string {
    if (error instanceof Error && error.message.length > 0) {
      return error.message;
    }
    return Strings.get(key, fallback);
  }

  /** 上游 `Uuid.random().toString()`；本地同仓储的 `newBkId()` 口径。 */
  private static newId(): string {
    return `${Date.now().toString(36)}-${Math.floor(Math.random() * 1e9).toString(36)}`;
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain.then(task).catch((error: Error): void => {
      console.error(`[BookEventDetail] 动作失败：${error.message}`);
    });
  }

  private snapshot(): EventDetailUiState {
    const source: EventDetailUiState = this.state;
    return {
      bookUrl: source.bookUrl,
      eventId: source.eventId,
      isLoading: source.isLoading,
      isSaving: source.isSaving,
      characterName: source.characterName,
      chapterTitle: source.chapterTitle,
      eventTimeText: source.eventTimeText,
      content: source.content,
      importance: source.importance
    };
  }

  private mutate(change: (state: EventDetailUiState) => void): void {
    const next: EventDetailUiState = this.snapshot();
    change(next);
    this.state = next;
    const sink = this.notifyState;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
  }

  private emit(effect: EventDetailEffect): void {
    const sink = this.notifyEffect;
    if (sink !== undefined) {
      sink(effect);
    }
  }
}
