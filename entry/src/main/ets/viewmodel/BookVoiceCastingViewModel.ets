/**
 * 分角色朗读（配音）页状态容器。
 *
 * 逐项对齐上游 `ui/book/readaloud/casting/BookVoiceCastingViewModel.kt`（306 行）：
 *   - 上游 `init { load() }`，本地 `initialize(context)` 后立刻拉一次；
 *   - `load()` 先读「配音角色行 + 启用的人物档案 + 音色引擎名」，再收集
 *     `observeVoices()` / `observeBindings()` 两条流合成状态；
 *   - `publishState()` 把列表拼成「一条旁白 + 若干角色卡」：旁白只列这一条，
 *     不列「未知男/未知女/未知」三条兜底（上游注释明说）；
 *   - 排序口径：拖过排序的（`sortOrder > 0`）按用户排的那份走，其余排后面，
 *     再按角色档次（男主/女主 → 男女配 → 其余）、台词数降序、名字；
 *   - 四支 intent：`Refresh` / `SetNarratorVoice` / `SaveCharacterOrder` / `SetAvatar`。
 *
 * 与上游的结构差异（都是本地没有对应能力，不做假实现）：
 *   1. **没有 Flow**。上游 `combine(observeVoices(), observeBindings(bookUrl))` 是持续订阅，
 *      本地 `ReadAloudVoiceGateway` 的两个 `observe*` 已按转换约定退化成一次性读，
 *      所以 `load()` 每次重新读一遍再 `publishState()`。页面在每次改完数据后发 `Refresh`，
 *      效果与上游订阅一致（只是少了「别处改了这里自动变」的推送）。
 *   2. **`BookCastStore.reloadReaderChapter` 没有等价物**。上游换头像后会重载当前章，
 *      让正文胶囊上的头像跟着换；本地正文是自绘分页，等价物是阅读页自己跑
 *      `ReaderPage.rebuildReaderPages()`（见 `reader/cast/BookCastStore.ets` 文件头注释）。
 *      本层不伪造这个调用，只在 `setAvatar` 处留注释说明由阅读页负责。
 *
 * 数据口径修正（相对本地上一版页面自持实现）：
 *   档案与配音角色**按 id 对应**（上游 `castingItem(profile, castRows[profile.id])`）。
 *   上一版按 `profile.name` 找档案，档案改名或重名时会张冠李戴，这里改回按 id。
 */

import { Context } from '@kit.AbilityKit';
import {
  BookVoiceCastingEffect,
  BookVoiceCastingIntent,
  BookVoiceCastingUiState,
  CastingSubjectKind,
  VoiceCastingItemUi,
  VoiceOptionUi,
  bookVoiceCastingEffectShowToast,
  emptyBookVoiceCastingUiState
} from '../domain/contract/BookVoiceCastingContract';
import { BookKnowledgeGateway } from '../domain/gateway/BookKnowledgeGateway';
import { ReadAloudVoiceGateway } from '../domain/gateway/ReadAloudVoiceGateway';
import { ReadStyleGateway } from '../domain/gateway/ReadStyleGateway';
import { BookCastStore, BookCharacterRow } from '../reader/cast/BookCastStore';
import { VoicePoolStore } from '../reader/cast/VoicePoolStore';
import { CharacterAvatarStore } from '../data/repository/CharacterAvatarStore';
import {
  BINDING_SOURCE_USER,
  BINDING_SUBJECT_CHARACTER,
  BINDING_SUBJECT_NARRATOR,
  BookVoiceBinding
} from '../data/repository/CastRepository';
import {
  BK_ROLE_FEMALE_LEAD,
  BK_ROLE_FEMALE_SUPPORTING,
  BK_ROLE_MALE_LEAD,
  BK_ROLE_MALE_SUPPORTING,
  BK_STATUS_ACTIVE,
  BookCharacterProfile
} from '../data/entities/BookKnowledge';
import { ReadAloudVoice } from '../model/ReadAloudVoice';
import { appContainer } from '../di/AppContainer';
import { Strings } from '../lib/Strings';

/** 上游 `CastRoleTier` 三档（导出给页面按档取整卡外观）。 */
export const ROLE_TIER_LEAD: number = 0;
export const ROLE_TIER_SUPPORTING: number = 1;
export const ROLE_TIER_UNASSIGNED: number = 2;

/** 上游 `Int.MAX_VALUE`：没排过序的角色排到最后。 */
const SORT_ORDER_UNSET: number = 2147483647;

/** 上游 `BookVoiceCastingViewModel` 的档案读取上限（与 prune/ensure 同一口径）。 */
const PROFILE_LIMIT: number = 500;

/**
 * 上游 `castRoleTierOf(role)`：把档案里的英文角色键折成三档。
 *
 * 这一页要把男女主一眼挑出来，整卡外观（底色/描边/投影）按它分。
 */
export function castRoleTierOf(role: string): number {
  if (role === BK_ROLE_MALE_LEAD || role === BK_ROLE_FEMALE_LEAD) {
    return ROLE_TIER_LEAD;
  }
  if (role === BK_ROLE_MALE_SUPPORTING || role === BK_ROLE_FEMALE_SUPPORTING) {
    return ROLE_TIER_SUPPORTING;
  }
  return ROLE_TIER_UNASSIGNED;
}

/**
 * 上游 `castRoleLabelRes(role)` 的中文名。
 *
 * 档案的 `role` 存的是 `male_lead` 这类英文键，直接显示就是英文；
 * 未知值返回空串，调用方保留原值以便暴露真正的新增取值（上游同口径返回 null）。
 */
export function castRoleLabelOf(role: string): string {
  switch (role) {
    case BK_ROLE_MALE_LEAD:
      return '男主';
    case BK_ROLE_FEMALE_LEAD:
      return '女主';
    case BK_ROLE_MALE_SUPPORTING:
      return '男配';
    case BK_ROLE_FEMALE_SUPPORTING:
      return '女配';
    default:
      return '';
  }
}

/** 逐字段复制一份档案（ArkTS 没有对象展开，`setAvatar` 要不可变更新）。 */
function copyCharacterProfile(profile: BookCharacterProfile,
  avatarUri: string | undefined, updatedAt: number): BookCharacterProfile {
  return {
    id: profile.id,
    bookUrl: profile.bookUrl,
    name: profile.name,
    aliasesJson: profile.aliasesJson,
    avatarUri: avatarUri,
    tagsJson: profile.tagsJson,
    role: profile.role,
    voiceGender: profile.voiceGender,
    voiceAgeBand: profile.voiceAgeBand,
    personality: profile.personality,
    summary: profile.summary,
    status: profile.status,
    source: profile.source,
    confidence: profile.confidence,
    schemaVersion: profile.schemaVersion,
    createdAt: profile.createdAt,
    updatedAt: updatedAt
  };
}

/** 上游 `specialItem(subject, kind)`：旁白那条卡的骨架。 */
function specialItem(kind: CastingSubjectKind): VoiceCastingItemUi {
  return {
    subjectType: BINDING_SUBJECT_NARRATOR,
    subjectId: BINDING_SUBJECT_NARRATOR,
    kind: kind,
    name: '',
    description: '',
    role: '',
    avatarUri: undefined,
    bubbleRuleJson: '',
    hasBinding: false,
    voiceId: '',
    voiceName: '',
    voiceAvailable: false,
    poolLabel: '',
    voiceEffect: '',
    chapterCount: 0,
    lineCount: 0,
    sortOrder: 0
  };
}

export class BookVoiceCastingViewModel {

  private state: BookVoiceCastingUiState = emptyBookVoiceCastingUiState();
  private stateSink: ((state: BookVoiceCastingUiState) => void) | undefined = undefined;
  private effectSink: ((effect: BookVoiceCastingEffect) => void) | undefined = undefined;
  private contextValue: Context | undefined = undefined;
  private initialized: boolean = false;
  private disposed: boolean = false;

  /** 上游 `bookUrl`。 */
  private bookUrlValue: string = '';
  /** 上游 `profiles`：只保留 `STATUS_ACTIVE` 的那批。 */
  private profiles: BookCharacterProfile[] = [];
  /** 上游 `castRows`：配音角色行，按 id 索引。 */
  private castRows: Map<string, BookCharacterRow> = new Map<string, BookCharacterRow>();
  /** 上游 `orphanRows`：只有角色行、没有可用档案的那批。 */
  private orphanRows: BookCharacterRow[] = [];
  /** 上游 `voices` / `bindings` / `engineNames`。 */
  private voices: ReadAloudVoice[] = [];
  private bindings: BookVoiceBinding[] = [];
  private engineNames: Map<string, string> = new Map<string, string>();
  /** 串行任务链：所有读写按调用顺序执行，避免并发写同一张表。 */
  private taskChain: Promise<void> = Promise.resolve();

  // ---- 页面绑定 ----

  bindStateSink(sink: (state: BookVoiceCastingUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: BookVoiceCastingEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): BookVoiceCastingUiState {
    return this.snapshot();
  }

  /** 上游 `init { load() }`：首次进来拉一次；重复调用不再重拉。 */
  initialize(context: Context, bookUrl: string): void {
    this.contextValue = context;
    this.bookUrlValue = bookUrl;
    const first: boolean = !this.initialized;
    this.initialized = true;
    if (first) {
      this.load();
    }
  }

  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.effectSink = undefined;
    this.contextValue = undefined;
  }

  // ---- 上游 `onIntent` 四支 ----

  onIntent(intent: BookVoiceCastingIntent): void {
    switch (intent.kind) {
      case 'Refresh':
        this.load();
        break;
      case 'SetNarratorVoice':
        this.setNarratorVoice(intent.textValue);
        break;
      case 'SaveCharacterOrder':
        this.saveCharacterOrder(intent.characterIds);
        break;
      case 'SetAvatar':
        this.setAvatar(intent.textValue, intent.secondText);
        break;
      default:
        break;
    }
  }

  // ---- 上游 `load()` ----

  /**
   * 上游 `load()`：读角色行 + 启用档案 + 引擎名，再取音色与绑定合成状态。
   *
   * 上游用 `loadJob?.cancel()` 防重入；本地没有 Job，用串行链保证顺序，
   * 后一次 `load()` 覆盖前一次的结果（与取消后再跑一次等价）。
   */
  private load(): void {
    this.enqueue(async (): Promise<void> => {
      const context: Context = this.context();
      if (this.bookUrlValue.length === 0) {
        this.mutate((): void => {
          this.state.isLoading = false;
        });
        return;
      }
      this.mutate((): void => {
        this.state.isLoading = true;
      });
      try {
        // 上游先跑 rowsForBook：它会双向补齐缺的那一边（只有档案的补成角色、
        // 只有角色的补出档案），不先跑的话老角色会显示成「还没有人物档案」。
        const rows: BookCharacterRow[] = await BookCastStore.rowsForBook(context, this.bookUrlValue);
        const rowsById: Map<string, BookCharacterRow> = new Map<string, BookCharacterRow>();
        for (let index = 0; index < rows.length; index++) {
          const row = rows[index];
          if (row !== undefined) {
            rowsById.set(row.id, row);
          }
        }
        this.engineNames = await VoicePoolStore.voiceEngineNames(context);
        const allProfiles: BookCharacterProfile[] =
          await this.knowledgeGateway().getCharacterProfiles(this.bookUrlValue, PROFILE_LIMIT);
        const active: BookCharacterProfile[] = [];
        for (let index = 0; index < allProfiles.length; index++) {
          const profile = allProfiles[index];
          if (profile !== undefined && profile.status === BK_STATUS_ACTIVE) {
            active.push(profile);
          }
        }
        this.profiles = active;
        this.castRows = rowsById;
        // 上游 `castingSources(...)`：只有角色行、没有可用档案的那批也要列出来，
        // 否则角色会从配音页凭空消失，而正文胶囊列表照旧找他得到。
        const profileIds: Set<string> = new Set<string>();
        for (let index = 0; index < active.length; index++) {
          const profile = active[index];
          if (profile !== undefined) {
            profileIds.add(profile.id);
          }
        }
        const orphans: BookCharacterRow[] = [];
        rowsById.forEach((row: BookCharacterRow): void => {
          if (!profileIds.has(row.id)) {
            orphans.push(row);
          }
        });
        this.orphanRows = orphans;
        this.voices = await this.voiceGateway().observeVoices();
        this.bindings = await this.voiceGateway().observeBindings(this.bookUrlValue);
        this.publishState();
      } catch (error) {
        this.mutate((): void => {
          this.state.isLoading = false;
        });
        this.showLoadError(error);
      }
    });
  }

  // ---- 上游 `publishState()` ----

  private publishState(): void {
    const voicesById: Map<string, ReadAloudVoice> = new Map<string, ReadAloudVoice>();
    for (let index = 0; index < this.voices.length; index++) {
      const voice = this.voices[index];
      if (voice !== undefined) {
        voicesById.set(voice.id, voice);
      }
    }
    const bindingsBySubject: Map<string, BookVoiceBinding> = new Map<string, BookVoiceBinding>();
    for (let index = 0; index < this.bindings.length; index++) {
      const binding = this.bindings[index];
      if (binding !== undefined) {
        bindingsBySubject.set(`${binding.subjectType}\u0000${binding.subjectId}`, binding);
      }
    }
    const specialItems: VoiceCastingItemUi[] = [specialItem(CastingSubjectKind.NARRATOR)];
    const characterItems: VoiceCastingItemUi[] = [];
    for (let index = 0; index < this.profiles.length; index++) {
      const profile = this.profiles[index];
      if (profile !== undefined) {
        characterItems.push(this.castingItem(profile, this.castRows.get(profile.id)));
      }
    }
    for (let index = 0; index < this.orphanRows.length; index++) {
      const row = this.orphanRows[index];
      if (row !== undefined) {
        characterItems.push(this.castingItem(undefined, row));
      }
    }
    characterItems.sort((left: VoiceCastingItemUi, right: VoiceCastingItemUi): number => {
      const leftOrder: number = left.sortOrder > 0 ? left.sortOrder : SORT_ORDER_UNSET;
      const rightOrder: number = right.sortOrder > 0 ? right.sortOrder : SORT_ORDER_UNSET;
      if (leftOrder !== rightOrder) {
        return leftOrder - rightOrder;
      }
      const leftTier: number = castRoleTierOf(left.role);
      const rightTier: number = castRoleTierOf(right.role);
      if (leftTier !== rightTier) {
        return leftTier - rightTier;
      }
      if (left.lineCount !== right.lineCount) {
        return right.lineCount - left.lineCount;
      }
      return left.name.localeCompare(right.name);
    });
    const rawItems: VoiceCastingItemUi[] = specialItems.concat(characterItems);
    const items: VoiceCastingItemUi[] = [];
    for (let index = 0; index < rawItems.length; index++) {
      const item = rawItems[index];
      if (item === undefined) {
        continue;
      }
      const binding: BookVoiceBinding | undefined =
        bindingsBySubject.get(`${item.subjectType}\u0000${item.subjectId}`);
      const voice: ReadAloudVoice | undefined =
        binding === undefined ? undefined : voicesById.get(binding.voiceId);
      const next: VoiceCastingItemUi = {
        subjectType: item.subjectType,
        subjectId: item.subjectId,
        kind: item.kind,
        name: item.name,
        description: item.description,
        role: item.role,
        avatarUri: item.avatarUri,
        bubbleRuleJson: item.bubbleRuleJson,
        hasBinding: binding !== undefined,
        voiceId: binding === undefined ? '' : binding.voiceId,
        voiceName: voice === undefined ? '' : voice.displayName,
        voiceAvailable: voice !== undefined && voice.available && voice.enabled,
        poolLabel: item.poolLabel,
        voiceEffect: item.voiceEffect,
        chapterCount: item.chapterCount,
        lineCount: item.lineCount,
        sortOrder: item.sortOrder
      };
      items.push(next);
    }
    const voiceOptions: VoiceOptionUi[] = [];
    for (let index = 0; index < this.voices.length; index++) {
      const voice = this.voices[index];
      if (voice === undefined) {
        continue;
      }
      const engineName: string | undefined = this.engineNames.get(voice.id);
      voiceOptions.push({
        id: voice.id,
        name: voice.displayName,
        engineType: voice.engineType,
        engineName: engineName === undefined ? voice.engineId : engineName,
        selectable: voice.available && voice.enabled
      });
    }
    // 上游 `compareByDescending { selectable }.thenBy { engineType }.thenBy { name.lowercase() }`
    voiceOptions.sort((left: VoiceOptionUi, right: VoiceOptionUi): number => {
      if (left.selectable !== right.selectable) {
        return left.selectable ? -1 : 1;
      }
      if (left.engineType !== right.engineType) {
        return left.engineType < right.engineType ? -1 : 1;
      }
      return left.name.toLowerCase().localeCompare(right.name.toLowerCase());
    });
    const configNames: string[] = [];
    const styleItems = this.styleGateway().currentState.items;
    if (styleItems !== undefined) {
      for (let index = 0; index < styleItems.length; index++) {
        const style = styleItems[index];
        if (style !== undefined && style.name.trim().length > 0) {
          configNames.push(style.name);
        }
      }
    }
    this.mutate((): void => {
      this.state.bookUrl = this.bookUrlValue;
      this.state.isLoading = false;
      this.state.items = items;
      this.state.voices = voiceOptions;
      this.state.configNames = configNames;
    });
  }

  /**
   * 上游 `castingItem(profile, row)`：一张角色卡。
   *
   * `profile` 为空 = 这个人只有配音角色行（档案被停用/删掉，或两套 id 对不上），
   * 池、音色、变声、气泡都以角色行为准 —— 那本来就是配音侧的权威值。
   */
  private castingItem(profile: BookCharacterProfile | undefined,
    row: BookCharacterRow | undefined): VoiceCastingItemUi {
    const role: string = profile === undefined ? '' : profile.role;
    const label: string = castRoleLabelOf(role);
    const poolFromRow: string | undefined = row === undefined ? undefined : row.poolLabel;
    const poolFallback: string = profile === undefined
      ? '' : VoicePoolStore.poolNameOrEmpty(profile.voiceAgeBand);
    const name: string = row === undefined
      ? (profile === undefined ? '' : profile.name)
      : row.name;
    const subjectId: string = profile !== undefined ? profile.id : (row === undefined ? '' : row.id);
    return {
      subjectType: BINDING_SUBJECT_CHARACTER,
      subjectId: subjectId,
      kind: CastingSubjectKind.CHARACTER,
      name: name,
      // 档案的 role 存英文键，直接显示就成了英文；翻成中文名，未知值原样保留
      description: label.length > 0 ? label : role,
      role: role,
      avatarUri: profile === undefined ? undefined : profile.avatarUri,
      poolLabel: poolFromRow !== undefined ? poolFromRow : poolFallback,
      voiceEffect: row === undefined ? '' : row.voiceEffect,
      chapterCount: row === undefined ? 0 : row.chapterCount,
      lineCount: row === undefined ? 0 : row.lineCount,
      sortOrder: row === undefined ? 0 : row.sortOrder,
      bubbleRuleJson: row === undefined ? '' : row.bubbleRuleJson,
      hasBinding: false,
      voiceId: '',
      voiceName: '',
      voiceAvailable: false
    };
  }

  // ---- 上游 `setNarratorVoice` ----

  /**
   * 旁白的音色绑定。旁白不是角色，没有名字/声音池/变声器可存，只有这一条绑定：
   * 空 voiceId 就是删掉绑定，朗读侧回落到朗读引擎自己的默认发音人。
   */
  private setNarratorVoice(voiceId: string): void {
    this.enqueue(async (): Promise<void> => {
      const context: Context = this.context();
      let binding: BookVoiceBinding | undefined = undefined;
      for (let index = 0; index < this.bindings.length; index++) {
        const candidate = this.bindings[index];
        if (candidate !== undefined && candidate.subjectType === BINDING_SUBJECT_NARRATOR
          && candidate.subjectId === BINDING_SUBJECT_NARRATOR) {
          binding = candidate;
          break;
        }
      }
      try {
        if (voiceId.trim().length === 0) {
          if (binding === undefined) {
            return;
          }
          await this.voiceGateway().deleteBinding(binding);
          this.bindings = await this.voiceGateway().observeBindings(this.bookUrlValue);
          this.publishState();
          return;
        }
        let usable: ReadAloudVoice | undefined = undefined;
        for (let index = 0; index < this.voices.length; index++) {
          const voice = this.voices[index];
          if (voice !== undefined && voice.id === voiceId && voice.available && voice.enabled) {
            usable = voice;
            break;
          }
        }
        // 上游 `?: return`：选了不可用/已停用的音色就什么都不做（不静默改成别的音色）
        if (usable === undefined) {
          return;
        }
        const now: number = Date.now();
        const next: BookVoiceBinding = {
          bookUrl: this.bookUrlValue,
          subjectType: BINDING_SUBJECT_NARRATOR,
          subjectId: BINDING_SUBJECT_NARRATOR,
          voiceId: usable.id,
          locked: true,
          source: BINDING_SOURCE_USER,
          confidence: 1,
          createdAt: binding === undefined ? now : binding.createdAt,
          updatedAt: now
        };
        await this.voiceGateway().upsertBinding(next);
        this.bindings = await this.voiceGateway().observeBindings(this.bookUrlValue);
        this.publishState();
      } catch (error) {
        this.showSaveError(error);
      }
    });
  }

  // ---- 上游 `saveCharacterOrder` ----

  /** 上游只写库、不重发状态：页面在拖动结束后自己发 `Refresh`。 */
  private saveCharacterOrder(characterIds: string[]): void {
    this.enqueue(async (): Promise<void> => {
      const context: Context = this.context();
      try {
        await BookCastStore.saveCharacterOrder(context, this.bookUrlValue, characterIds);
      } catch (error) {
        this.showSaveError(error);
      }
    });
  }

  // ---- 上游 `setAvatar` ----

  /**
   * 卡片菜单里换头像：只改档案上那一列，其余字段原样写回。
   *
   * 换下来的那份是本地图就删掉（已经没人引用它了）。上游接着调
   * `BookCastStore.reloadReaderChapter(bookUrl)` 让正文胶囊上的头像跟着换；
   * 本地正文是自绘分页，那一步由阅读页自己跑 `rebuildReaderPages()`，
   * 本层没有对应入口，也不伪造（见文件头「与上游的结构差异」第 2 条）。
   */
  private setAvatar(characterId: string, avatarUri: string): void {
    this.enqueue(async (): Promise<void> => {
      const context: Context = this.context();
      let profile: BookCharacterProfile | undefined = undefined;
      for (let index = 0; index < this.profiles.length; index++) {
        const candidate = this.profiles[index];
        if (candidate !== undefined && candidate.id === characterId) {
          profile = candidate;
          break;
        }
      }
      if (profile === undefined) {
        return;
      }
      const trimmed: string = avatarUri.trim();
      const updated: BookCharacterProfile =
        copyCharacterProfile(profile, trimmed.length > 0 ? trimmed : undefined, Date.now());
      try {
        await this.knowledgeGateway().upsertCharacterProfile(updated);
        if (profile.avatarUri !== updated.avatarUri) {
          const old: string | undefined = profile.avatarUri;
          if (old !== undefined && old.length > 0) {
            CharacterAvatarStore.delete(context, old);
          }
        }
        const nextProfiles: BookCharacterProfile[] = [];
        for (let index = 0; index < this.profiles.length; index++) {
          const candidate = this.profiles[index];
          if (candidate === undefined) {
            continue;
          }
          nextProfiles.push(candidate.id === updated.id ? updated : candidate);
        }
        this.profiles = nextProfiles;
        this.publishState();
      } catch (error) {
        this.showSaveError(error);
      }
    });
  }

  // ---- 依赖与内部工具 ----

  private knowledgeGateway(): BookKnowledgeGateway {
    return appContainer().bookKnowledgeGateway;
  }

  private voiceGateway(): ReadAloudVoiceGateway {
    return appContainer().readAloudVoiceGateway;
  }

  private styleGateway(): ReadStyleGateway {
    return appContainer().readStyleGateway;
  }

  private context(): Context {
    if (this.contextValue === undefined) {
      throw new Error('BookVoiceCastingViewModel 尚未 initialize');
    }
    return this.contextValue;
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain
      .then(task)
      .catch((error: Error): void => {
        console.error(`配音页操作失败：${error.message}`);
      });
  }

  private snapshot(): BookVoiceCastingUiState {
    // 逐项复制：状态快照不能与容器内部共享引用（页面拿到的 items 会被 ForEach 读）
    const items: VoiceCastingItemUi[] = this.state.items.map(
      (item: VoiceCastingItemUi): VoiceCastingItemUi => {
        return {
          subjectType: item.subjectType,
          subjectId: item.subjectId,
          kind: item.kind,
          name: item.name,
          description: item.description,
          role: item.role,
          avatarUri: item.avatarUri,
          bubbleRuleJson: item.bubbleRuleJson,
          hasBinding: item.hasBinding,
          voiceId: item.voiceId,
          voiceName: item.voiceName,
          voiceAvailable: item.voiceAvailable,
          poolLabel: item.poolLabel,
          voiceEffect: item.voiceEffect,
          chapterCount: item.chapterCount,
          lineCount: item.lineCount,
          sortOrder: item.sortOrder
        };
      });
    const voices: VoiceOptionUi[] = this.state.voices.map((voice: VoiceOptionUi): VoiceOptionUi => {
      return {
        id: voice.id,
        name: voice.name,
        engineType: voice.engineType,
        engineName: voice.engineName,
        selectable: voice.selectable
      };
    });
    return {
      bookUrl: this.state.bookUrl,
      isLoading: this.state.isLoading,
      items: items,
      voices: voices,
      configNames: this.state.configNames.slice()
    };
  }

  private mutate(change: () => void): void {
    change();
    this.publish();
  }

  private publish(): void {
    if (this.disposed) {
      return;
    }
    if (this.stateSink !== undefined) {
      this.stateSink(this.snapshot());
    }
  }

  private emit(effect: BookVoiceCastingEffect): void {
    if (this.disposed) {
      return;
    }
    if (this.effectSink !== undefined) {
      this.effectSink(effect);
    }
  }

  /** 上游 `R.string.load_failed` = 加载失败。 */
  private showLoadError(error: Object): void {
    const message: string = error instanceof Error && error.message.length > 0
      ? error.message : '加载失败';
    this.emit(bookVoiceCastingEffectShowToast(message));
  }

  /** 上游 `R.string.save_error` = 保存出错。 */
  private showSaveError(error: Object): void {
    const message: string = error instanceof Error && error.message.length > 0
      ? error.message : Strings.get('save_error');
    this.emit(bookVoiceCastingEffectShowToast(message));
  }
}
