/**
 * 关系网页状态容器。逐项对齐上游
 * `ui/book/knowledge/BookCharacterNetworkViewModel.kt`（288 行，全文）。
 *
 * 上游成员与本地对应：
 * - `init { load() }` → 幂等 `initialize(context, bookUrl, gateway)` 后立刻 `load()`；
 * - `onIntent` 十二支：`OpenCharacter` 发 `OpenCharacterDetail` Effect（不查库）；
 *   五支 `SetNewXxx` 只改草稿字段；三支 `SetRelationXxx` 走 `updateRelation`；
 *   `SaveRelation` / `DeleteRelation` / `AddRelation` 各自落库；
 * - `refresh()` = `load()`，供页面回前台时调用（上游 `DisposableEffect` 里 `ON_RESUME -> onRefresh`）；
 * - `load()`：`getCharacterProfiles(bookUrl, 120)` + `getBookCharacterRelations(bookUrl, 200)`，
 *   建 `profileMap` / `relationMap` 两张私有表，再把关系映射成编辑态；
 * - `addRelation()`：两个名字 `trim()` 后任一为空发 `relation_fill_both` 并中止（**不置 `isSaving`**）；
 *   否则 `findOrCreateProfile` 各取一条 → 新建关系 upsert → 清空五个草稿字段 → 发 `relation_added`
 *   → 重载；
 * - `saveRelation(id)`：从 `relations` 取编辑态、从 `relationMap` 取原记录，**两个都没有就直接 return**；
 *   原记录改写三个字段（`source` 强制 `user`、`updatedAt` 取当前）后 upsert，成功只更新 `relationMap`
 *   与 `isSaving`，**不重载**（上游如此）；
 * - `deleteRelation(id)`：`relationMap[id] == null` 直接 return；删除成功才重载；
 * - `findOrCreateProfile(name)`：先查内存 `profileMap` 按 `name` 精确匹配 → 再查库
 *   `getCharacterProfile(bookUrl, name)` → 都没有就新建一条只有名字与来源的档案并 upsert。
 *
 * 与上游的结构差异（都是本地没有对应能力，不做假实现）：
 *   1. **没有 Flow**。上游 `MutableStateFlow` / `MutableSharedFlow(extraBufferCapacity = 8)`
 *      本地退化成 `bindStateSink` / `bindEffectSink` 两个回调（与 `BookCharacterDetailViewModel`
 *      同形）。
 *   2. **没有 `viewModelScope`**。上游每个动作都 `launch` 出去，本地用 `enqueue` 串行链保证
 *      落库顺序（与同目录其余容器一致）。
 *   3. **`CancellationException` 透传**。上游 `catch (e: CancellationException) { throw e }`
 *      是为了不把取消当成失败；本地没有协程取消语义，`enqueue` 的 `catch` 已吞掉异常并打日志，
 *      各动作内部只处理「失败」一种分支。
 *   4. **`CharacterNodeUi.avatarUri`**：上游是 `String?`，本地契约里是 `string | undefined`，
 *      映射时 `profile.avatarUri` 直接透传（不兜 `''`），空值由页面判空。
 */

import { Context } from '@kit.AbilityKit';
import {
  BookCharacterProfile, BookCharacterRelation,
  BK_SOURCE_USER, BK_STATUS_ACTIVE, BK_VOICE_GENDER_UNKNOWN, BK_VOICE_AGE_UNKNOWN
} from '../data/entities/BookKnowledge';
import { BookKnowledgeGateway } from '../domain/gateway/BookKnowledgeGateway';
import {
  CharacterNetworkEffect, CharacterNetworkIntent, CharacterNetworkUiState,
  CharacterNodeUi, CharacterRelationEditorUi,
  characterNetworkEffectOpenCharacterDetail, characterNetworkEffectShowToast,
  emptyCharacterNetworkUiState
} from '../domain/contract/BookKnowledgeContract';
import { Strings } from '../lib/Strings';

/** 上游 `getCharacterProfiles(bookUrl, 120)`。 */
const PROFILE_LIMIT: number = 120;
/** 上游 `getBookCharacterRelations(bookUrl, 200)`。 */
const RELATION_LIMIT: number = 200;

export class BookCharacterNetworkViewModel {
  private state: CharacterNetworkUiState = emptyCharacterNetworkUiState();
  private notifyState: ((state: CharacterNetworkUiState) => void) | undefined = undefined;
  private notifyEffect: ((effect: CharacterNetworkEffect) => void) | undefined = undefined;
  private context: Context | undefined = undefined;
  private gateway: BookKnowledgeGateway | undefined = undefined;
  /** 上游 `private var profileMap: Map<String, BookCharacterProfile>`。 */
  private profileMap: Map<string, BookCharacterProfile> = new Map<string, BookCharacterProfile>();
  /** 上游 `private var relationMap: Map<String, BookCharacterRelation>`。 */
  private relationMap: Map<string, BookCharacterRelation> = new Map<string, BookCharacterRelation>();
  private disposed: boolean = false;
  private initialized: boolean = false;
  private taskChain: Promise<void> = Promise.resolve();

  bindStateSink(sink: (state: CharacterNetworkUiState) => void): void {
    this.notifyState = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: CharacterNetworkEffect) => void): void {
    this.notifyEffect = sink;
  }

  currentState(): CharacterNetworkUiState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    this.notifyState = undefined;
    this.notifyEffect = undefined;
  }

  /**
   * 上游构造器初值 `CharacterNetworkUiState(bookUrl, isLoading = true)` 加 `init { load() }`。
   * 幂等：重复调用直接返回。
   */
  initialize(context: Context, bookUrl: string, gateway: BookKnowledgeGateway): void {
    if (this.initialized) {
      return;
    }
    this.initialized = true;
    this.context = context;
    this.gateway = gateway;
    const state: CharacterNetworkUiState = emptyCharacterNetworkUiState();
    state.bookUrl = bookUrl;
    state.isLoading = true;
    this.state = state;
    this.enqueue((): Promise<void> => this.load());
  }

  onIntent(intent: CharacterNetworkIntent): void {
    if (this.disposed) {
      return;
    }
    if (intent.kind === 'OpenCharacter') {
      // 上游只发 Effect，不改状态、不查库。
      this.emit(characterNetworkEffectOpenCharacterDetail(this.state.bookUrl, intent.textValue));
      return;
    }
    if (intent.kind === 'SetNewFromName') {
      this.mutate((state: CharacterNetworkUiState): void => {
        state.newFromName = intent.textValue;
      });
      return;
    }
    if (intent.kind === 'SetNewToName') {
      this.mutate((state: CharacterNetworkUiState): void => {
        state.newToName = intent.textValue;
      });
      return;
    }
    if (intent.kind === 'SetNewRelationType') {
      this.mutate((state: CharacterNetworkUiState): void => {
        state.newRelationType = intent.textValue;
      });
      return;
    }
    if (intent.kind === 'SetNewSummary') {
      this.mutate((state: CharacterNetworkUiState): void => {
        state.newSummary = intent.textValue;
      });
      return;
    }
    if (intent.kind === 'SetNewAttitude') {
      this.mutate((state: CharacterNetworkUiState): void => {
        state.newAttitude = intent.textValue;
      });
      return;
    }
    if (intent.kind === 'SetRelationType') {
      this.updateRelation(intent.relationId, 'relationType', intent.textValue);
      return;
    }
    if (intent.kind === 'SetRelationSummary') {
      this.updateRelation(intent.relationId, 'summary', intent.textValue);
      return;
    }
    if (intent.kind === 'SetRelationAttitude') {
      this.updateRelation(intent.relationId, 'attitude', intent.textValue);
      return;
    }
    if (intent.kind === 'SaveRelation') {
      this.enqueue((): Promise<void> => this.saveRelation(intent.relationId));
      return;
    }
    if (intent.kind === 'DeleteRelation') {
      this.enqueue((): Promise<void> => this.deleteRelation(intent.relationId));
      return;
    }
    if (intent.kind === 'AddRelation') {
      this.enqueue((): Promise<void> => this.addRelation());
      return;
    }
  }

  /** 上游 `refresh()` = `load()`；页面回前台时调（`ON_RESUME -> onRefresh`）。 */
  refresh(): void {
    if (this.disposed) {
      return;
    }
    this.enqueue((): Promise<void> => this.load());
  }

  /** 上游 `load()`：profiles(120) + relations(200)，建两张表再映射成 UI 结构。 */
  private async load(): Promise<void> {
    const gateway = this.gateway;
    if (gateway === undefined) {
      return;
    }
    const bookUrl: string = this.state.bookUrl;
    this.mutate((state: CharacterNetworkUiState): void => {
      state.isLoading = true;
    });
    try {
      const profiles: BookCharacterProfile[] = await gateway.getCharacterProfiles(bookUrl, PROFILE_LIMIT);
      const relations: BookCharacterRelation[] =
        await gateway.getBookCharacterRelations(bookUrl, RELATION_LIMIT);
      if (this.disposed) {
        return;
      }
      const profileMap: Map<string, BookCharacterProfile> = new Map<string, BookCharacterProfile>();
      for (const profile of profiles) {
        profileMap.set(profile.id, profile);
      }
      const relationMap: Map<string, BookCharacterRelation> = new Map<string, BookCharacterRelation>();
      for (const relation of relations) {
        relationMap.set(relation.id, relation);
      }
      this.profileMap = profileMap;
      this.relationMap = relationMap;
      // 一次性写全：中间不产生「半个状态」。
      const next: CharacterNetworkUiState = this.snapshot();
      next.isLoading = false;
      next.characters = profiles.map((profile: BookCharacterProfile): CharacterNodeUi => {
        return {
          id: profile.id,
          name: profile.name,
          avatarUri: profile.avatarUri,
          summary: profile.summary
        };
      });
      next.relations = relations.map((relation: BookCharacterRelation): CharacterRelationEditorUi => {
        return BookCharacterNetworkViewModel.toEditorUi(relation, profileMap);
      });
      this.state = next;
      this.publish();
    } catch (error) {
      if (this.disposed) {
        return;
      }
      this.mutate((state: CharacterNetworkUiState): void => {
        state.isLoading = false;
      });
      this.emit(characterNetworkEffectShowToast(
        this.errorMessage(error, 'relation_network_load_failed', '加载人物关系失败')));
    }
  }

  /** 上游 `updateRelation(relationId, transform)`：就地改一条编辑态。 */
  private updateRelation(relationId: string, field: string, value: string): void {
    this.mutate((state: CharacterNetworkUiState): void => {
      state.relations = state.relations.map(
        (relation: CharacterRelationEditorUi): CharacterRelationEditorUi => {
          if (relation.id !== relationId) {
            return relation;
          }
          const changed: CharacterRelationEditorUi = {
            id: relation.id,
            fromCharacterId: relation.fromCharacterId,
            toCharacterId: relation.toCharacterId,
            fromName: relation.fromName,
            toName: relation.toName,
            relationType: relation.relationType,
            summary: relation.summary,
            attitude: relation.attitude
          };
          if (field === 'relationType') {
            changed.relationType = value;
          } else if (field === 'summary') {
            changed.summary = value;
          } else if (field === 'attitude') {
            changed.attitude = value;
          }
          return changed;
        });
    });
  }

  /** 上游 `addRelation()`。 */
  private async addRelation(): Promise<void> {
    const gateway = this.gateway;
    if (gateway === undefined) {
      return;
    }
    const state: CharacterNetworkUiState = this.state;
    const fromName: string = state.newFromName.trim();
    const toName: string = state.newToName.trim();
    if (fromName.length === 0 || toName.length === 0) {
      this.emit(characterNetworkEffectShowToast(Strings.get('relation_fill_both', '请填写关系双方')));
      return;
    }
    this.mutate((current: CharacterNetworkUiState): void => {
      current.isSaving = true;
    });
    try {
      const fromProfile: BookCharacterProfile = await this.findOrCreateProfile(fromName);
      const toProfile: BookCharacterProfile = await this.findOrCreateProfile(toName);
      const now: number = Date.now();
      const relation: BookCharacterRelation = {
        id: BookCharacterNetworkViewModel.newId(),
        bookUrl: state.bookUrl,
        fromCharacterId: fromProfile.id,
        toCharacterId: toProfile.id,
        relationType: state.newRelationType.trim(),
        summary: state.newSummary.trim(),
        attitude: state.newAttitude.trim(),
        evidenceJson: '[]',
        chapterIndex: undefined,
        status: BK_STATUS_ACTIVE,
        source: BK_SOURCE_USER,
        confidence: 1,
        schemaVersion: 1,
        createdAt: now,
        updatedAt: now
      };
      await gateway.upsertCharacterRelation(relation);
      if (this.disposed) {
        return;
      }
      const next: CharacterNetworkUiState = this.snapshot();
      next.isSaving = false;
      next.newFromName = '';
      next.newToName = '';
      next.newRelationType = '';
      next.newSummary = '';
      next.newAttitude = '';
      this.state = next;
      this.publish();
      this.emit(characterNetworkEffectShowToast(Strings.get('relation_added', '已新增人物关系')));
      // 上游新增成功后 `load()` 重载。
      await this.load();
    } catch (error) {
      if (this.disposed) {
        return;
      }
      this.mutate((current: CharacterNetworkUiState): void => {
        current.isSaving = false;
      });
      this.emit(characterNetworkEffectShowToast(
        this.errorMessage(error, 'relation_add_failed', '新增人物关系失败')));
    }
  }

  /** 上游 `saveRelation(relationId)`：取库里那条原始记录改写三个字段。 */
  private async saveRelation(relationId: string): Promise<void> {
    const gateway = this.gateway;
    if (gateway === undefined) {
      return;
    }
    const editor: CharacterRelationEditorUi | undefined =
      this.state.relations.find((item: CharacterRelationEditorUi): boolean => item.id === relationId);
    const existing: BookCharacterRelation | undefined = this.relationMap.get(relationId);
    // 上游 `?: return`：编辑态或原记录缺一就什么都不做（不报错、不置 isSaving）。
    if (editor === undefined || existing === undefined) {
      return;
    }
    this.mutate((current: CharacterNetworkUiState): void => {
      current.isSaving = true;
    });
    try {
      const relation: BookCharacterRelation = {
        id: existing.id,
        bookUrl: existing.bookUrl,
        fromCharacterId: existing.fromCharacterId,
        toCharacterId: existing.toCharacterId,
        relationType: editor.relationType.trim(),
        summary: editor.summary.trim(),
        attitude: editor.attitude.trim(),
        evidenceJson: existing.evidenceJson,
        chapterIndex: existing.chapterIndex,
        status: existing.status,
        source: BK_SOURCE_USER,
        confidence: existing.confidence,
        schemaVersion: existing.schemaVersion,
        createdAt: existing.createdAt,
        updatedAt: Date.now()
      };
      await gateway.upsertCharacterRelation(relation);
      if (this.disposed) {
        return;
      }
      // 上游保存后只更新 relationMap，不重载列表（与 addRelation 不同）。
      this.relationMap.set(relation.id, relation);
      this.mutate((current: CharacterNetworkUiState): void => {
        current.isSaving = false;
      });
      this.emit(characterNetworkEffectShowToast(Strings.get('relation_saved', '已保存人物关系')));
    } catch (error) {
      if (this.disposed) {
        return;
      }
      this.mutate((current: CharacterNetworkUiState): void => {
        current.isSaving = false;
      });
      this.emit(characterNetworkEffectShowToast(
        this.errorMessage(error, 'relation_save_failed', '保存人物关系失败')));
    }
  }

  /** 上游 `deleteRelation(relationId)`。 */
  private async deleteRelation(relationId: string): Promise<void> {
    const gateway = this.gateway;
    if (gateway === undefined) {
      return;
    }
    if (!this.relationMap.has(relationId)) {
      return;
    }
    try {
      await gateway.deleteCharacterRelation(relationId);
      if (this.disposed) {
        return;
      }
      await this.load();
    } catch (error) {
      if (this.disposed) {
        return;
      }
      this.emit(characterNetworkEffectShowToast(
        this.errorMessage(error, 'delete_failed', '删除失败')));
    }
  }

  /**
   * 上游 `findOrCreateProfile(name)`：先查内存 `profileMap` 按名字精确匹配，
   * 再查库 `getCharacterProfile(bookUrl, name)`，都没有就新建一条只有名字与来源的档案。
   */
  private async findOrCreateProfile(name: string): Promise<BookCharacterProfile> {
    const gateway = this.gateway;
    const bookUrl: string = this.state.bookUrl;
    if (gateway === undefined) {
      throw new Error(Strings.get('relation_add_failed', '新增人物关系失败'));
    }
    for (const profile of this.profileMap.values()) {
      if (profile.name === name) {
        return profile;
      }
    }
    const existing: BookCharacterProfile | undefined =
      await gateway.getCharacterProfile(bookUrl, name);
    if (existing !== undefined) {
      this.profileMap.set(existing.id, existing);
      return existing;
    }
    const now: number = Date.now();
    const created: BookCharacterProfile = {
      id: BookCharacterNetworkViewModel.newId(),
      bookUrl: bookUrl,
      name: name,
      aliasesJson: '[]',
      avatarUri: undefined,
      tagsJson: '[]',
      role: '',
      voiceGender: BK_VOICE_GENDER_UNKNOWN,
      voiceAgeBand: BK_VOICE_AGE_UNKNOWN,
      personality: '',
      summary: '',
      status: BK_STATUS_ACTIVE,
      source: BK_SOURCE_USER,
      confidence: 1,
      schemaVersion: 1,
      createdAt: now,
      updatedAt: now
    };
    await gateway.upsertCharacterProfile(created);
    this.profileMap.set(created.id, created);
    return created;
  }

  /**
   * 上游 `BookCharacterRelation.toEditorUi()`：名字查不到时显示 `character_deleted`
   * （「已删除人物」）。上游用 `appCtx.getString`，本地走 `Strings`。
   */
  private static toEditorUi(relation: BookCharacterRelation,
    profileMap: Map<string, BookCharacterProfile>): CharacterRelationEditorUi {
    const from: BookCharacterProfile | undefined = profileMap.get(relation.fromCharacterId);
    const to: BookCharacterProfile | undefined = profileMap.get(relation.toCharacterId);
    const deleted: string = Strings.get('character_deleted', '已删除人物');
    return {
      id: relation.id,
      fromCharacterId: relation.fromCharacterId,
      toCharacterId: relation.toCharacterId,
      fromName: from !== undefined ? from.name : deleted,
      toName: to !== undefined ? to.name : deleted,
      relationType: relation.relationType,
      summary: relation.summary,
      attitude: relation.attitude
    };
  }

  /** 上游 `e.localizedMessage ?: getString(默认键)`。 */
  private errorMessage(error: Object, key: string, fallback: string): string {
    if (error instanceof Error && error.message.length > 0) {
      return error.message;
    }
    return Strings.get(key, fallback);
  }

  /** 上游 `Uuid.random().toString()`；本地同仓储的 `newId()` 口径。 */
  private static newId(): string {
    return `${Date.now().toString(36)}-${Math.floor(Math.random() * 1e9).toString(36)}`;
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain.then(task).catch((error: Error): void => {
      console.error(`[BookCharacterNetwork] 动作失败：${error.message}`);
    });
  }

  private snapshot(): CharacterNetworkUiState {
    const source: CharacterNetworkUiState = this.state;
    return {
      bookUrl: source.bookUrl,
      isLoading: source.isLoading,
      isSaving: source.isSaving,
      characters: source.characters.slice(),
      relations: source.relations.slice(),
      newFromName: source.newFromName,
      newToName: source.newToName,
      newRelationType: source.newRelationType,
      newSummary: source.newSummary,
      newAttitude: source.newAttitude
    };
  }

  private mutate(change: (state: CharacterNetworkUiState) => void): void {
    const next: CharacterNetworkUiState = this.snapshot();
    change(next);
    this.state = next;
    this.publish();
  }

  private publish(): void {
    const sink = this.notifyState;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
  }

  private emit(effect: CharacterNetworkEffect): void {
    const sink = this.notifyEffect;
    if (sink !== undefined) {
      sink(effect);
    }
  }
}
