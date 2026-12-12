/**
 * 世界知识详情页状态容器。逐项对齐上游
 * `ui/book/knowledge/BookKnowledgeDetailViewModel.kt`（208 行，全文）。
 *
 * 上游成员与本地对应：
 * - `init { load() }` → 幂等 `initialize(context, bookUrl, entryId, repository)`；
 * - `onIntent` 十一支：九支只改状态，`Save` 走 `save()`、`Delete` 走 `delete()`；
 * - `load()`：`entryId ?: return`（新建不加载）→ `searchKnowledgeEntries(bookUrl, "", null, null, 200)`
 *   找同 id 条目（**上游就是全量取再按 id 找，不是按 id 查**）→ 找到则把 type/title/content/
 *   keywords/scopeStart/scopeEnd/priority 七个字段一次性写回；找不到发 `knowledge_not_found`；
 * - `save()`：`title.trim()` 为空发 `knowledge_title_empty` 并中止；`keywords` 序列化成 JSON 数组、
 *   `content.trim()`、章节号 `toIntOrNull()`（解析失败即 null）、
 *   `source/confidence/schemaVersion/createdAt` 沿用 `existing?.` 语义；
 * - `delete()`：`currentEntry ?: return`（**只有加载过的条目才能删**），成功后发 `NavigateBack`。
 *
 * 上游两个私有扩展 `String?.toKeywordList()`（:198-204）与 `ImmutableList<String>.toKeywordsJson()`
 * （:206-208）在本地是 `keywordsOf(json)` / `keywordsJson(list)` 两个静态函数。
 * 上游用 GSON；本地库里有 `jsonArrayToList` / `listToJsonArray`（`data/model/KnowledgeContract.ets`）
 * 已按同一语义实现（去重、去空、转义），直接复用而不是再造第三份。
 */
import {
  BookKnowledgeEntry, BookKnowledgeRepository
} from '../data/repository/BookKnowledgeRepository';
import { BK_SOURCE_USER } from '../data/repository/BookKnowledgeRepository';
import { jsonArrayToList, listToJsonArray } from '../data/model/KnowledgeContract';
import {
  KnowledgeDetailEffect, KnowledgeDetailIntent, KnowledgeDetailUiState,
  emptyKnowledgeDetailUiState, knowledgeDetailEffectNavigateBack, knowledgeDetailEffectShowToast
} from '../domain/contract/BookKnowledgeListContract';
import { Strings } from '../lib/Strings';

/** 上游 `searchKnowledgeEntries(..., limit = 200)`。 */
const ENTRY_SCAN_LIMIT: number = 200;

export class BookKnowledgeDetailViewModel {
  private state: KnowledgeDetailUiState = emptyKnowledgeDetailUiState();
  private notifyState: ((state: KnowledgeDetailUiState) => void) | undefined = undefined;
  private notifyEffect: ((effect: KnowledgeDetailEffect) => void) | undefined = undefined;
  private onFinish: (() => void) | undefined = undefined;
  private context: Context | undefined = undefined;
  private repository: BookKnowledgeRepository | undefined = undefined;
  /** 上游 `private var currentEntry: BookKnowledgeEntry?`。 */
  private currentEntry: BookKnowledgeEntry | undefined = undefined;
  private disposed: boolean = false;
  private initialized: boolean = false;
  private taskChain: Promise<void> = Promise.resolve();

  bindStateSink(sink: (state: KnowledgeDetailUiState) => void): void {
    this.notifyState = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: KnowledgeDetailEffect) => void): void {
    this.notifyEffect = sink;
  }

  /** 上游 `KnowledgeDetailEffect.NavigateBack` → `onBack()`。 */
  bindFinishAction(action: () => void): void {
    this.onFinish = action;
  }

  currentState(): KnowledgeDetailUiState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    this.notifyState = undefined;
    this.notifyEffect = undefined;
    this.onFinish = undefined;
  }

  /**
   * 上游构造器初值 `KnowledgeDetailUiState(bookUrl, entryId, isLoading = entryId != null)`
   * 加 `init { load() }`。幂等：重复调用直接返回。
   */
  initialize(context: Context, bookUrl: string, entryId: string | undefined,
    repository: BookKnowledgeRepository): void {
    if (this.initialized) {
      return;
    }
    this.initialized = true;
    this.context = context;
    this.repository = repository;
    const state: KnowledgeDetailUiState = emptyKnowledgeDetailUiState();
    state.bookUrl = bookUrl;
    state.entryId = entryId;
    // 上游 `isLoading = entryId != null`：新建页不转圈。
    state.isLoading = entryId !== undefined && entryId.length > 0;
    this.state = state;
    if (state.isLoading) {
      this.enqueue((): Promise<void> => this.load());
    }
  }

  onIntent(intent: KnowledgeDetailIntent): void {
    if (this.disposed) {
      return;
    }
    if (intent.kind === 'SetType') {
      this.mutate((state: KnowledgeDetailUiState): void => {
        state.type = intent.textValue;
      });
      return;
    }
    if (intent.kind === 'SetTitle') {
      this.mutate((state: KnowledgeDetailUiState): void => {
        state.title = intent.textValue;
      });
      return;
    }
    if (intent.kind === 'SetContent') {
      this.mutate((state: KnowledgeDetailUiState): void => {
        state.content = intent.textValue;
      });
      return;
    }
    if (intent.kind === 'SetKeywordInput') {
      this.mutate((state: KnowledgeDetailUiState): void => {
        state.keywordInput = intent.textValue;
      });
      return;
    }
    if (intent.kind === 'AddKeyword') {
      this.addKeyword(intent.textValue);
      return;
    }
    if (intent.kind === 'RemoveKeyword') {
      this.removeKeyword(intent.numberValue);
      return;
    }
    if (intent.kind === 'SetScopeStart') {
      this.mutate((state: KnowledgeDetailUiState): void => {
        state.scopeStartChapter = intent.textValue;
      });
      return;
    }
    if (intent.kind === 'SetScopeEnd') {
      this.mutate((state: KnowledgeDetailUiState): void => {
        state.scopeEndChapter = intent.textValue;
      });
      return;
    }
    if (intent.kind === 'SetPriority') {
      this.mutate((state: KnowledgeDetailUiState): void => {
        state.priority = intent.numberValue;
      });
      return;
    }
    if (intent.kind === 'Save') {
      this.enqueue((): Promise<void> => this.save());
      return;
    }
    if (intent.kind === 'Delete') {
      this.enqueue((): Promise<void> => this.deleteEntry());
    }
  }

  /** 上游 `AddKeyword`：`kw.trim()` 非空才加，加完清空输入框，且 `distinct()` 去重。 */
  private addKeyword(keyword: string): void {
    const trimmed: string = keyword.trim();
    if (trimmed.length === 0) {
      return;
    }
    this.mutate((state: KnowledgeDetailUiState): void => {
      if (state.keywords.indexOf(trimmed) < 0) {
        state.keywords = state.keywords.concat([trimmed]);
      }
      state.keywordInput = '';
    });
  }

  /** 上游 `RemoveKeyword`：`filterIndexed { index, _ -> index != intent.index }`。 */
  private removeKeyword(index: number): void {
    this.mutate((state: KnowledgeDetailUiState): void => {
      state.keywords = state.keywords.filter(
        (_item: string, position: number): boolean => position !== index);
    });
  }

  /** 上游 `load()`。 */
  private async load(): Promise<void> {
    const context = this.context;
    const repository = this.repository;
    if (context === undefined || repository === undefined) {
      return;
    }
    const entryId: string | undefined = this.state.entryId;
    // 上游 `val entryId = state.entryId ?: return`：新建页不查库。
    if (entryId === undefined || entryId.length === 0) {
      return;
    }
    const bookUrl: string = this.state.bookUrl;
    this.mutate((state: KnowledgeDetailUiState): void => {
      state.isLoading = true;
    });
    try {
      const entries: BookKnowledgeEntry[] = await repository.searchKnowledgeEntries(
        context, bookUrl, '', undefined, undefined, ENTRY_SCAN_LIMIT);
      if (this.disposed) {
        return;
      }
      const found: BookKnowledgeEntry | undefined =
        entries.find((entry: BookKnowledgeEntry): boolean => entry.id === entryId);
      if (found === undefined) {
        this.currentEntry = undefined;
        this.mutate((state: KnowledgeDetailUiState): void => {
          state.isLoading = false;
        });
        this.emit(knowledgeDetailEffectShowToast(
          Strings.get('knowledge_not_found', '知识条目不存在')));
        return;
      }
      this.currentEntry = found;
      // 上游七个字段一次性 copy，中间不产生「半个状态」。
      this.mutate((state: KnowledgeDetailUiState): void => {
        state.isLoading = false;
        state.type = found.type;
        state.title = found.title;
        state.content = found.content;
        state.keywords = jsonArrayToList(found.keywordsJson);
        state.scopeStartChapter = found.scopeStartChapter === undefined
          ? '' : `${found.scopeStartChapter}`;
        state.scopeEndChapter = found.scopeEndChapter === undefined
          ? '' : `${found.scopeEndChapter}`;
        state.priority = found.priority;
      });
    } catch (error) {
      if (this.disposed) {
        return;
      }
      this.mutate((state: KnowledgeDetailUiState): void => {
        state.isLoading = false;
      });
      this.emit(knowledgeDetailEffectShowToast(this.errorMessage(error, 'load_failed', '加载失败')));
    }
  }

  /** 上游 `save()`。 */
  private async save(): Promise<void> {
    const context = this.context;
    const repository = this.repository;
    if (context === undefined || repository === undefined) {
      return;
    }
    const state: KnowledgeDetailUiState = this.snapshot();
    const title: string = state.title.trim();
    if (title.length === 0) {
      this.emit(knowledgeDetailEffectShowToast(
        Strings.get('knowledge_title_empty', '标题不能为空')));
      return;
    }
    this.mutate((current: KnowledgeDetailUiState): void => {
      current.isSaving = true;
    });
    try {
      const now: number = Date.now();
      const existing: BookKnowledgeEntry | undefined = this.currentEntry;
      const entryId: string = existing !== undefined
        ? existing.id
        : (state.entryId !== undefined && state.entryId.length > 0
          ? state.entryId : BookKnowledgeDetailViewModel.newId());
      const entry: BookKnowledgeEntry = {
        id: entryId,
        bookUrl: state.bookUrl,
        type: state.type,
        title: title,
        keywordsJson: listToJsonArray(state.keywords),
        content: state.content.trim(),
        scopeStartChapter: BookKnowledgeDetailViewModel.parseIntOrUndefined(state.scopeStartChapter),
        scopeEndChapter: BookKnowledgeDetailViewModel.parseIntOrUndefined(state.scopeEndChapter),
        priority: state.priority,
        // 上游 `source = existing?.source ?: SOURCE_USER` 等四个 `?:` 语义。
        source: existing !== undefined ? existing.source : BK_SOURCE_USER,
        confidence: existing !== undefined ? existing.confidence : 1,
        evidenceJson: existing !== undefined ? existing.evidenceJson : '[]',
        schemaVersion: existing !== undefined ? existing.schemaVersion : 1,
        createdAt: existing !== undefined ? existing.createdAt : now,
        updatedAt: now
      };
      await repository.upsertKnowledgeEntry(context, entry);
      if (this.disposed) {
        return;
      }
      this.currentEntry = entry;
      this.mutate((current: KnowledgeDetailUiState): void => {
        current.entryId = entry.id;
        current.isSaving = false;
      });
      this.emit(knowledgeDetailEffectShowToast(Strings.get('knowledge_saved', '已保存')));
    } catch (error) {
      if (this.disposed) {
        return;
      }
      this.mutate((current: KnowledgeDetailUiState): void => {
        current.isSaving = false;
      });
      this.emit(knowledgeDetailEffectShowToast(this.errorMessage(error, 'save_failed', '保存失败')));
    }
  }

  /** 上游 `delete()`：`currentEntry ?: return`，成功发 `NavigateBack`。 */
  private async deleteEntry(): Promise<void> {
    const context = this.context;
    const repository = this.repository;
    const entry: BookKnowledgeEntry | undefined = this.currentEntry;
    if (context === undefined || repository === undefined || entry === undefined) {
      return;
    }
    try {
      await repository.deleteKnowledgeEntry(context, entry.id);
      if (this.disposed) {
        return;
      }
      this.currentEntry = undefined;
      this.emit(knowledgeDetailEffectNavigateBack());
      const finish = this.onFinish;
      if (finish !== undefined) {
        finish();
      }
    } catch (error) {
      if (this.disposed) {
        return;
      }
      this.emit(knowledgeDetailEffectShowToast(this.errorMessage(error, 'delete_failed', '删除失败')));
    }
  }

  /** 上游 `e.localizedMessage ?: getString(默认键)`。 */
  private errorMessage(error: Object, key: string, fallback: string): string {
    if (error instanceof Error && error.message.length > 0) {
      return error.message;
    }
    return Strings.get(key, fallback);
  }

  /** 上游 `toIntOrNull()`：解析失败即 null（本地用 undefined 表达）。 */
  private static parseIntOrUndefined(raw: string): number | undefined {
    const trimmed: string = raw.trim();
    if (trimmed.length === 0) {
      return undefined;
    }
    const value: number = Number.parseInt(trimmed, 10);
    return Number.isNaN(value) ? undefined : value;
  }

  /** 上游 `Uuid.random().toString()`；本地同仓储的 `newBkId()` 口径。 */
  private static newId(): string {
    return `${Date.now().toString(36)}-${Math.floor(Math.random() * 1e9).toString(36)}`;
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain.then(task).catch((error: Error): void => {
      console.error(`[BookKnowledgeDetail] 动作失败：${error.message}`);
    });
  }

  private snapshot(): KnowledgeDetailUiState {
    const source: KnowledgeDetailUiState = this.state;
    return {
      bookUrl: source.bookUrl,
      entryId: source.entryId,
      isLoading: source.isLoading,
      isSaving: source.isSaving,
      type: source.type,
      title: source.title,
      content: source.content,
      keywords: source.keywords.slice(),
      keywordInput: source.keywordInput,
      scopeStartChapter: source.scopeStartChapter,
      scopeEndChapter: source.scopeEndChapter,
      priority: source.priority
    };
  }

  private mutate(change: (state: KnowledgeDetailUiState) => void): void {
    const next: KnowledgeDetailUiState = this.snapshot();
    change(next);
    this.state = next;
    const sink = this.notifyState;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
  }

  private emit(effect: KnowledgeDetailEffect): void {
    const sink = this.notifyEffect;
    if (sink !== undefined) {
      sink(effect);
    }
  }
}
