/**
 * 人物详情页状态容器。逐项对齐上游
 * `ui/book/knowledge/BookCharacterDetailViewModel.kt`（298 行，全文）。
 *
 * 上游成员与本地对应：
 * - `init { load() }` → 幂等 `initialize(context, bookUrl, characterId, gateway)` 后立刻 `load()`。
 *   **新建页也要 load**：`characterId` 为空时虽然不查档案，但仍要取 `poolNames` 与全书人物表
 *   （关系映射要用 `nameMap`），上游同样无条件跑 `load()`；
 * - `onIntent` 十三支：十支只改状态，`SetAvatarUri` 改完**立刻 `save()`**（上游注释：
 *   「头像不是打字：选完/填完就该定下来，当场落库；只改界面状态要等手点『保存』才生效，
 *   退出重进即丢」），`Save` → `save()`，`Delete` → `delete()`；
 * - `load()`：`characterId?.let { getCharacterProfile }` → events(30) → relations(80) →
 *   profiles(80) 建 `nameMap` → `VoicePoolStore.enabledPoolNames()`，然后**一次性 copy
 *   十四个字段**（中间不产生「半个状态」）；
 * - `save()`：`name.trim()` 为空发 `character_name_empty` 并中止（**不置 `isSaving`**）；
 *   `status/confidence/schemaVersion/createdAt` 四个字段沿用 `existing?.` 语义；
 *   IO 里五步：upsert 档案 → `BookCastStore.syncFromProfile` → `CastMemoryMirror.applyProfileToMemory`
 *   → 条件性重排当前章 → 条件性删旧头像；
 * - `delete()`：`currentProfile ?: return`（**只有加载过的档案才能删**）→ 走
 *   `BookKnowledgeGateway.deleteCharacterProfile`（四参带两个开关）→ `BookCastStore.deleteCharacter`
 *   → 发 `NavigateBack`。
 *
 * 与上游的结构差异（都是本地没有对应能力，不做假实现）：
 *   1. **`BookCastStore.reloadReaderChapter` 本地没有等价物**。上游保存后重载当前章，让正文
 *      胶囊上的头像与名字跟着换；本地正文是自绘分页，等价物是阅读页自己跑
 *      `ReaderPage.rebuildReaderPages()`（先例见 `viewmodel/BookVoiceCastingViewModel.ets`
 *      文件头第 2 条与 `reader/cast/BookCastStore.ets` 文件头注释）。本层不伪造这个调用，
 *      只在原位置留注释说明由阅读页负责。
 *   2. **没有 Flow**。上游 `MutableStateFlow` / `MutableSharedFlow` 本地退化成
 *      `bindStateSink` / `bindEffectSink` 两个回调（与 `BookKnowledgeDetailViewModel` 同形）。
 *   3. **`BookCastStore.deleteCharacter` 的 name 参数**：上游是 `String?`，本地是
 *      `string | undefined`，语义一致，直接透传。
 */

import { Context } from '@kit.AbilityKit';
import {
  BookCharacterEvent, BookCharacterProfile, BookCharacterRelation,
  BK_SOURCE_USER, BK_STATUS_ACTIVE, BK_VOICE_GENDER_UNKNOWN
} from '../data/entities/BookKnowledge';
import { BookKnowledgeGateway } from '../domain/gateway/BookKnowledgeGateway';
import {
  CharacterDetailEffect, CharacterDetailIntent, CharacterDetailUiState,
  CharacterEventUi, CharacterRelationUi,
  characterDetailEffectNavigateBack, characterDetailEffectShowToast,
  emptyCharacterDetailUiState
} from '../domain/contract/BookKnowledgeContract';
import { aliasesToText, jsonArrayToList, listToJsonArray, textToAliasesJson } from '../data/model/KnowledgeContract';
import { BookCastStore } from '../reader/cast/BookCastStore';
import { CastMemoryMirror } from '../reader/cast/CastMemoryMirror';
import { VoicePoolStore } from '../reader/cast/VoicePoolStore';
import { CharacterAvatarStore } from '../data/repository/CharacterAvatarStore';
import { Strings } from '../lib/Strings';

/** 上游 `getCharacterEvents(bookUrl, profile.id, null, 30)`。 */
const EVENT_LIMIT: number = 30;
/** 上游 `getCharacterRelations(bookUrl, profile.id, 80)`。 */
const RELATION_LIMIT: number = 80;
/** 上游 `getCharacterProfiles(bookUrl, 80)`：关系映射取名的池子。 */
const PROFILE_LIMIT: number = 80;

export class BookCharacterDetailViewModel {
  private state: CharacterDetailUiState = emptyCharacterDetailUiState();
  private notifyState: ((state: CharacterDetailUiState) => void) | undefined = undefined;
  private notifyEffect: ((effect: CharacterDetailEffect) => void) | undefined = undefined;
  private onFinish: (() => void) | undefined = undefined;
  private context: Context | undefined = undefined;
  private gateway: BookKnowledgeGateway | undefined = undefined;
  /** 上游 `private var currentProfile: BookCharacterProfile?`。 */
  private currentProfile: BookCharacterProfile | undefined = undefined;
  private disposed: boolean = false;
  private initialized: boolean = false;
  private taskChain: Promise<void> = Promise.resolve();

  bindStateSink(sink: (state: CharacterDetailUiState) => void): void {
    this.notifyState = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: CharacterDetailEffect) => void): void {
    this.notifyEffect = sink;
  }

  /** 上游 `CharacterDetailEffect.NavigateBack` → `onBack()`。 */
  bindFinishAction(action: () => void): void {
    this.onFinish = action;
  }

  currentState(): CharacterDetailUiState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    this.notifyState = undefined;
    this.notifyEffect = undefined;
    this.onFinish = undefined;
  }

  /**
   * 上游构造器初值 `CharacterDetailUiState(bookUrl, characterId, isLoading = true)`
   * 加 `init { load() }`。幂等：重复调用直接返回。
   */
  initialize(context: Context, bookUrl: string, characterId: string | undefined,
    gateway: BookKnowledgeGateway): void {
    if (this.initialized) {
      return;
    }
    this.initialized = true;
    this.context = context;
    this.gateway = gateway;
    const state: CharacterDetailUiState = emptyCharacterDetailUiState();
    state.bookUrl = bookUrl;
    state.characterId = characterId;
    // 上游 `isLoading = true` 写在构造初值里，load 一开始还会再置一次。
    state.isLoading = true;
    this.state = state;
    this.enqueue((): Promise<void> => this.load());
  }

  onIntent(intent: CharacterDetailIntent): void {
    if (this.disposed) {
      return;
    }
    if (intent.kind === 'SetName') {
      this.mutate((state: CharacterDetailUiState): void => {
        state.name = intent.textValue;
      });
      return;
    }
    if (intent.kind === 'SetAliasesText') {
      this.mutate((state: CharacterDetailUiState): void => {
        state.aliasesText = intent.textValue;
      });
      return;
    }
    if (intent.kind === 'SetAvatarUri') {
      // 上游 `SetAvatarUri`：先改状态再立刻落库。头像不是打字，选完就该定下来。
      this.mutate((state: CharacterDetailUiState): void => {
        state.avatarUri = intent.textValue;
      });
      this.enqueue((): Promise<void> => this.save());
      return;
    }
    if (intent.kind === 'SetTagInput') {
      this.mutate((state: CharacterDetailUiState): void => {
        state.tagInput = intent.textValue;
      });
      return;
    }
    if (intent.kind === 'AddTag') {
      this.addTag(intent.textValue);
      return;
    }
    if (intent.kind === 'RemoveTag') {
      this.removeTag(intent.numberValue);
      return;
    }
    if (intent.kind === 'SetRole') {
      this.mutate((state: CharacterDetailUiState): void => {
        state.role = intent.textValue;
      });
      return;
    }
    if (intent.kind === 'SetVoiceGender') {
      this.mutate((state: CharacterDetailUiState): void => {
        state.voiceGender = intent.textValue;
      });
      return;
    }
    if (intent.kind === 'SetVoicePool') {
      this.mutate((state: CharacterDetailUiState): void => {
        state.voicePool = intent.textValue;
      });
      return;
    }
    if (intent.kind === 'SetPersonality') {
      this.mutate((state: CharacterDetailUiState): void => {
        state.personality = intent.textValue;
      });
      return;
    }
    if (intent.kind === 'SetSummary') {
      this.mutate((state: CharacterDetailUiState): void => {
        state.summary = intent.textValue;
      });
      return;
    }
    if (intent.kind === 'Save') {
      this.enqueue((): Promise<void> => this.save());
      return;
    }
    if (intent.kind === 'Delete') {
      this.enqueue((): Promise<void> => this.deleteProfile(intent.boolValue, intent.secondBoolValue));
    }
  }

  /** 上游 `AddTag`：`tag.trim()` 非空才加，加完清空输入框，且 `distinct()` 去重。 */
  private addTag(tag: string): void {
    const trimmed: string = tag.trim();
    if (trimmed.length === 0) {
      return;
    }
    this.mutate((state: CharacterDetailUiState): void => {
      if (state.tags.indexOf(trimmed) < 0) {
        state.tags = state.tags.concat([trimmed]);
      }
      state.tagInput = '';
    });
  }

  /** 上游 `RemoveTag`：`filterIndexed { index, _ -> index != intent.index }`。 */
  private removeTag(index: number): void {
    this.mutate((state: CharacterDetailUiState): void => {
      state.tags = state.tags.filter(
        (_item: string, position: number): boolean => position !== index);
    });
  }

  /** 上游 `load()`。 */
  private async load(): Promise<void> {
    const context = this.context;
    const gateway = this.gateway;
    if (context === undefined || gateway === undefined) {
      return;
    }
    const state: CharacterDetailUiState = this.snapshot();
    this.mutate((current: CharacterDetailUiState): void => {
      current.isLoading = true;
    });
    try {
      const characterId: string | undefined = state.characterId;
      // 上游 `state.characterId?.let { getCharacterProfile(...) }`：新建页不查档案。
      const profile: BookCharacterProfile | undefined =
        characterId === undefined || characterId.length === 0
          ? undefined
          : await gateway.getCharacterProfile(state.bookUrl, characterId);
      this.currentProfile = profile;
      const events: BookCharacterEvent[] = profile === undefined
        ? []
        : await gateway.getCharacterEvents(state.bookUrl, profile.id, undefined, EVENT_LIMIT);
      const relations: BookCharacterRelation[] = profile === undefined
        ? []
        : await gateway.getCharacterRelations(state.bookUrl, profile.id, RELATION_LIMIT);
      const profiles: BookCharacterProfile[] =
        await gateway.getCharacterProfiles(state.bookUrl, PROFILE_LIMIT);
      const nameMap: Map<string, string> = new Map<string, string>();
      for (let i = 0; i < profiles.length; i++) {
        nameMap.set(profiles[i].id, profiles[i].name);
      }
      const poolNames: string[] = await VoicePoolStore.enabledPoolNames(context);
      if (this.disposed) {
        return;
      }
      // 上游一次性 copy 十四个字段，中间不产生「半个状态」。
      this.mutate((current: CharacterDetailUiState): void => {
        current.isLoading = false;
        current.characterId = profile !== undefined ? profile.id : state.characterId;
        current.name = profile !== undefined ? profile.name : '';
        current.aliasesText = profile !== undefined ? aliasesToText(profile.aliasesJson) : '';
        current.avatarUri = profile !== undefined ? (profile.avatarUri ?? '') : '';
        current.tags = profile !== undefined ? jsonArrayToList(profile.tagsJson) : [];
        current.role = profile !== undefined ? profile.role : '';
        // 上游 `profile?.voiceGender ?: VOICE_GENDER_UNKNOWN`：只在 profile 缺失时兜底，
        // 空串不兜底（`voiceGender` 在实体上非空，正常不会为空串）。
        current.voiceGender = profile !== undefined ? profile.voiceGender : BK_VOICE_GENDER_UNKNOWN;
        current.voicePool = VoicePoolStore.poolNameOrEmpty(
          profile !== undefined ? profile.voiceAgeBand : undefined);
        current.poolNames = poolNames.slice();
        current.personality = profile !== undefined ? profile.personality : '';
        current.summary = profile !== undefined ? profile.summary : '';
        current.events = BookCharacterDetailViewModel.eventUiOf(events);
        current.relations = BookCharacterDetailViewModel.relationUiOf(relations, nameMap);
      });
    } catch (error) {
      if (this.disposed) {
        return;
      }
      this.mutate((current: CharacterDetailUiState): void => {
        current.isLoading = false;
      });
      this.emit(characterDetailEffectShowToast(
        this.errorMessage(error, 'character_load_failed', '加载人物失败')));
    }
  }

  /** 上游 `save()`。 */
  private async save(): Promise<void> {
    const context = this.context;
    const gateway = this.gateway;
    if (context === undefined || gateway === undefined) {
      return;
    }
    const state: CharacterDetailUiState = this.snapshot();
    const name: string = state.name.trim();
    if (name.length === 0) {
      // 上游在这里直接 return，**不置 isSaving**。
      this.emit(characterDetailEffectShowToast(
        Strings.get('character_name_empty', '人物名称不能为空')));
      return;
    }
    this.mutate((current: CharacterDetailUiState): void => {
      current.isSaving = true;
    });
    try {
      const now: number = Date.now();
      const existing: BookCharacterProfile | undefined = this.currentProfile;
      const profile: BookCharacterProfile = {
        id: existing !== undefined
          ? existing.id
          : (state.characterId !== undefined && state.characterId.length > 0
            ? state.characterId : BookCharacterDetailViewModel.newId()),
        bookUrl: state.bookUrl,
        name: name,
        aliasesJson: textToAliasesJson(state.aliasesText),
        avatarUri: state.avatarUri.trim().length > 0 ? state.avatarUri.trim() : undefined,
        tagsJson: listToJsonArray(state.tags),
        role: state.role,
        voiceGender: state.voiceGender,
        // 上游直接把 `voicePool` 写进 `voiceAgeBand` 列，不做 `poolNameOrEmpty`。
        voiceAgeBand: state.voicePool,
        personality: state.personality.trim(),
        summary: state.summary.trim(),
        // 上游四个 `existing?.` 语义：重建时保留原有状态位、置信度、版本与创建时间。
        status: existing !== undefined ? existing.status : BK_STATUS_ACTIVE,
        source: BK_SOURCE_USER,
        confidence: existing !== undefined ? existing.confidence : 1,
        schemaVersion: existing !== undefined ? existing.schemaVersion : 1,
        createdAt: existing !== undefined ? existing.createdAt : now,
        updatedAt: now
      };
      const previousProfile: BookCharacterProfile | undefined = this.currentProfile;
      const avatarChanged: boolean =
        (previousProfile !== undefined ? (previousProfile.avatarUri ?? '') : '')
          !== (profile.avatarUri ?? '');
      await gateway.upsertCharacterProfile(profile);
      // 档案与配音角色是同一份信息（档案 id 就是角色 id）：这里改了名字或池，
      // 分配表与朗读音色要立刻跟着改，否则朗读还在用旧池。
      const castChanged: boolean = await BookCastStore.syncFromProfile(
        context, profile.bookUrl, profile.id, profile.name,
        VoicePoolStore.poolNameOrEmpty(profile.voiceAgeBand));
      // 本书角色记忆也认这一份：AI 下一趟读的就是它，不改这里人物页补的别名
      // 与简介对下一次分配等于不存在。
      await CastMemoryMirror.applyProfileToMemory(context, profile.bookUrl, profile);
      if (castChanged || avatarChanged) {
        // 胶囊上那张图与那行字都是分页时定下来的，不换一次重排就还是旧的。
        //
        // 上游在这里调 `BookCastStore.reloadReaderChapter(profile.bookUrl)`；
        // 本地没有这个等价物 —— 正文是自绘分页，重排由阅读页自己跑
        // `ReaderPage.rebuildReaderPages()`（先例见 `viewmodel/BookVoiceCastingViewModel.ets`
        // 文件头第 2 条）。本层不伪造这个调用，只保留这段说明。
      }
      if (avatarChanged && previousProfile !== undefined
        && previousProfile.avatarUri !== undefined) {
        // 换掉的本地头像到这一步才真没人引用了：若在选完新图就立刻删旧文件，
        // 用户不保存退出后，档案里留着的会是已被删掉的地址。
        CharacterAvatarStore.delete(context, previousProfile.avatarUri);
      }
      if (this.disposed) {
        return;
      }
      this.currentProfile = profile;
      this.mutate((current: CharacterDetailUiState): void => {
        current.characterId = profile.id;
        current.isSaving = false;
      });
      this.emit(characterDetailEffectShowToast(Strings.get('character_saved', '已保存人物档案')));
    } catch (error) {
      if (this.disposed) {
        return;
      }
      this.mutate((current: CharacterDetailUiState): void => {
        current.isSaving = false;
      });
      this.emit(characterDetailEffectShowToast(
        this.errorMessage(error, 'character_save_failed', '保存人物失败')));
    }
  }

  /** 上游 `delete(intent)`：`currentProfile ?: return`，成功发 `NavigateBack`。 */
  private async deleteProfile(deleteRelations: boolean, deleteEvents: boolean): Promise<void> {
    const context = this.context;
    const gateway = this.gateway;
    const profile: BookCharacterProfile | undefined = this.currentProfile;
    // 上游 `val profile = currentProfile ?: return`：只有加载过的档案才能删。
    if (context === undefined || gateway === undefined || profile === undefined) {
      return;
    }
    try {
      await gateway.deleteCharacterProfile(
        profile.bookUrl, profile.id, deleteRelations, deleteEvents);
      // 档案没了，以它建档的配音角色、分配句与音色绑定也不能留在表里。
      await BookCastStore.deleteCharacter(context, profile.bookUrl, profile.id, profile.name);
      if (this.disposed) {
        return;
      }
      this.currentProfile = undefined;
      this.emit(characterDetailEffectNavigateBack());
      const finish = this.onFinish;
      if (finish !== undefined) {
        finish();
      }
    } catch (error) {
      if (this.disposed) {
        return;
      }
      this.emit(characterDetailEffectShowToast(
        this.errorMessage(error, 'delete_failed', '删除失败')));
    }
  }

  /**
   * 上游 `events.map { CharacterEventUi(id, title, content) }`。
   * `title` 是 `listOfNotNull(chapterTitle, eventTimeText).joinToString(" · ")`，
   * 两者都空时兜底 `getString(character_events)`。
   */
  private static eventUiOf(events: BookCharacterEvent[]): CharacterEventUi[] {
    const fallback: string = Strings.get('character_events', '事记');
    return events.map((event: BookCharacterEvent): CharacterEventUi => {
      const parts: string[] = [];
      if (event.chapterTitle.trim().length > 0) {
        parts.push(event.chapterTitle.trim());
      }
      if (event.eventTimeText.trim().length > 0) {
        parts.push(event.eventTimeText.trim());
      }
      const joined: string = parts.join(' · ');
      return {
        id: event.id,
        title: joined.length > 0 ? joined : fallback,
        content: event.content
      };
    });
  }

  /** 上游 `relations.map { CharacterRelationUi(id, nameMap[from], nameMap[to], ...) }`。 */
  private static relationUiOf(relations: BookCharacterRelation[],
    nameMap: Map<string, string>): CharacterRelationUi[] {
    return relations.map((relation: BookCharacterRelation): CharacterRelationUi => {
      const fromName: string | undefined = nameMap.get(relation.fromCharacterId);
      const toName: string | undefined = nameMap.get(relation.toCharacterId);
      return {
        id: relation.id,
        fromName: fromName !== undefined ? fromName : '',
        toName: toName !== undefined ? toName : '',
        relationType: relation.relationType,
        summary: relation.summary,
        attitude: relation.attitude
      };
    });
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
      console.error(`[BookCharacterDetail] 动作失败：${error.message}`);
    });
  }

  private snapshot(): CharacterDetailUiState {
    const source: CharacterDetailUiState = this.state;
    return {
      bookUrl: source.bookUrl,
      characterId: source.characterId,
      isLoading: source.isLoading,
      isSaving: source.isSaving,
      name: source.name,
      aliasesText: source.aliasesText,
      avatarUri: source.avatarUri,
      tags: source.tags.slice(),
      tagInput: source.tagInput,
      role: source.role,
      voiceGender: source.voiceGender,
      voicePool: source.voicePool,
      poolNames: source.poolNames.slice(),
      personality: source.personality,
      summary: source.summary,
      events: source.events.slice(),
      relations: source.relations.slice()
    };
  }

  private mutate(change: (state: CharacterDetailUiState) => void): void {
    const next: CharacterDetailUiState = this.snapshot();
    change(next);
    this.state = next;
    const sink = this.notifyState;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
  }

  private emit(effect: CharacterDetailEffect): void {
    const sink = this.notifyEffect;
    if (sink !== undefined) {
      sink(effect);
    }
  }
}
