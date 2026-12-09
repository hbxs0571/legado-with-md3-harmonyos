/**
 * 一本书的配音角色仓储，逐条对齐上游
 * `app/src/main/java/io/legado/app/help/readaloud/cast/BookCastStore.kt`（371 行）。
 *
 * 这一层是「配音页」的唯一数据入口：列表取数、改名换池、换音色换变声器、
 * 气泡规则、新建与删除角色，全在这里。上游同一份文件还负责三件事，本地按各自
 * 归属拆开：
 * - 自动补音色 → `CastVoicePicker.ensureVoice`（本目录）
 * - 官方人物档案镜像 → `CastProfileMirror.ensure`（本目录）
 * - 章节重排 → 上游 `reloadReaderChapter` 靠 `ReadContentProcessDelegate` 重载当前章；
 *   本地正文是自绘分页，等价物是 `ReaderPage.rebuildReaderPages()`，由阅读页在
 *   角色数据变动后自己重跑（本层只暴露 `revision` 供消费侧判断要不要重排）。
 */

import { CastCharacter, CastCharacterRepository, ChapterRoleAssignmentRepository } from '../../data/repository/CastRepository';
import {
  BK_STATUS_ACTIVE,
  BookKnowledgeRepository,
  BookCharacterProfile
} from '../../data/repository/BookKnowledgeRepository';
import { ReadAloudVoiceRepository } from '../../data/repository/ReadAloudVoiceRepository';
import { ReadAloudVoice } from '../../model/ReadAloudVoice';
import { CastMarkers } from './CastMarkers';
import { CastProfileMirror } from './CastProfileMirror';
import { CastVoicePicker } from './CastVoicePicker';
import { VoiceEffectStore } from './VoiceEffectStore';
import { VoicePoolStore } from './VoicePoolStore';
import { appContainer } from '../../di/AppContainer';

/** 上游 `BookCastStore.BookCharacterRow`：配音页一行的展示数据。 */
export interface BookCharacterRow {
  id: string;
  name: string;
  /** 角色声音池（权威值；官方档案的 voiceAgeBand 列存的就是它）。 */
  poolLabel: string;
  voiceId: string;
  /** 音色显示名，查不到时为空串。 */
  voiceName: string;
  /** 角色级变声器预设名，空 = 不变声。 */
  voiceEffect: string;
  /** 拖动排序位，0 = 没排过（按档次默认放置）。 */
  sortOrder: number;
  /** 这个角色在全书里出现过的章节数。 */
  chapterCount: number;
  /** 全书里归到这个角色的台词条数。 */
  lineCount: number;
  /** 角色自己的气泡（只填了气泡那几栏的高亮规则 JSON），空 = 没设。 */
  bubbleRuleJson: string;
}

/** 上游 `BookCastStore.VoiceCandidate`：编辑弹层里的音色候选。 */
export interface CastVoiceCandidate {
  id: string;
  displayName: string;
  /** 这条音色所属的全部池名（换池时用来判断当前音色还合不合法）。 */
  poolNames: string[];
}

/** 上游 `BookCastStore.EditBundle`：编辑一个角色需要的全部候选。 */
export interface CastEditBundle {
  /** 启用的声音池名。 */
  pools: string[];
  voices: CastVoiceCandidate[];
  /** 同书其他角色（名字候选：点一下把对方的池/音色/变声器整套抄过来）。 */
  characters: CastEditBundleCharacter[];
  /** 启用的变声器预设名。 */
  effects: string[];
}

/** 上游 `CastAssignmentStore.CastCandidate`。 */
export interface CastEditBundleCharacter {
  id: string;
  name: string;
  poolLabel: string;
  voiceId: string;
  voiceEffect: string;
}

/** 生成主键：与 `CastRepository.newCastId` 同式（时间戳 + 随机串）。 */
function newBookCastId(): string {
  return `${Date.now().toString(36)}-${Math.floor(Math.random() * 1e9).toString(36)}`;
}

/**
 * 一本书的配音角色仓储。
 *
 * 所有方法都是无状态的静态方法，`context` 由调用方给；音色表读的是
 * `ReadAloudVoiceRepository` 的进程内缓存，调用方需先 `load()`。
 */
export class BookCastStore {
  /**
   * 角色数据版本号：任何会改变正文呈现的写操作（改名/换池/换变声器/气泡/删除）
   * 都会 +1，阅读页拿它决定要不要重排当前章。
   */
  static revision: number = 0;

  /** 上游 `BookCastStore.rowsForBook`：配音页列表的全部行。 */
  static async rowsForBook(context: Context, bookUrl: string): Promise<BookCharacterRow[]> {
    if (bookUrl.length === 0) {
      return [];
    }
    // 进页面先把官方档案导进来（官方人物页建的角色，配音页要能看见）。
    await BookCastStore.migrateLegacyProfiles(context, bookUrl);
    const characters = await appContainer().castCharacter.getByBook(context, bookUrl);
    const voiceNames: Map<string, string> = BookCastStore.voiceNameMap();
    // 每个角色补一次音色（没选过、池里有可用音色的自动挑一个）。
    const ensured: CastCharacter[] = [];
    for (let index = 0; index < characters.length; index++) {
      const character = characters[index];
      if (character === undefined) {
        continue;
      }
      ensured.push(await CastVoicePicker.ensureVoice(context, character));
    }
    const assignments = await appContainer().chapterRoleAssignment.getForBook(context, bookUrl);
    const chaptersByCharacter: Map<string, Set<number>> = new Map<string, Set<number>>();
    const linesByCharacter: Map<string, number> = new Map<string, number>();
    for (let index = 0; index < assignments.length; index++) {
      const row = assignments[index];
      if (row === undefined || row.characterId.length === 0) {
        continue;
      }
      let chapters = chaptersByCharacter.get(row.characterId);
      if (chapters === undefined) {
        chapters = new Set<number>();
        chaptersByCharacter.set(row.characterId, chapters);
      }
      chapters.add(row.chapterIndex);
      const lines = linesByCharacter.get(row.characterId);
      linesByCharacter.set(row.characterId, lines === undefined ? 1 : lines + 1);
    }
    const rows: BookCharacterRow[] = [];
    for (let index = 0; index < ensured.length; index++) {
      const character = ensured[index];
      if (character === undefined) {
        continue;
      }
      const chapters = chaptersByCharacter.get(character.id);
      const lines = linesByCharacter.get(character.id);
      rows.push({
        id: character.id,
        name: character.name,
        poolLabel: character.poolLabel,
        voiceId: character.voiceId,
        voiceName: voiceNames.get(character.voiceId) ?? '',
        voiceEffect: character.voiceEffect,
        sortOrder: character.sortOrder,
        chapterCount: chapters === undefined ? 0 : chapters.size,
        lineCount: lines === undefined ? 0 : lines,
        bubbleRuleJson: character.bubbleRuleJson
      });
    }
    return rows;
  }

  /**
   * 上游 `BookCastStore.saveCharacterOrder`：整表重编号。
   *
   * 传进来的顺序按 1..n 写，没在列表里的角色把 `sortOrder` 清零
   * （清到 0 才会回到「按档次默认放置」）。
   */
  static async saveCharacterOrder(context: Context, bookUrl: string, characterIds: string[]): Promise<void> {
    for (let index = 0; index < characterIds.length; index++) {
      const id = characterIds[index];
      if (id === undefined) {
        continue;
      }
      await appContainer().castCharacter.setSortOrder(context, id, index + 1);
    }
    const ordered: Set<string> = new Set<string>(characterIds);
    const characters = await appContainer().castCharacter.getByBook(context, bookUrl);
    for (let index = 0; index < characters.length; index++) {
      const character = characters[index];
      if (character === undefined || ordered.has(character.id) || character.sortOrder === 0) {
        continue;
      }
      await appContainer().castCharacter.setSortOrder(context, character.id, 0);
    }
  }

  /** 上游 `BookCastStore.editBundle`：编辑弹层的四组候选。 */
  static async editBundle(context: Context, bookUrl: string): Promise<CastEditBundle> {
    await VoicePoolStore.ensureSeeded(context);
    const pools = await VoicePoolStore.enabledPoolNames(context);
    // `voicePoolMap` 返回「音色 id -> 所属可用池名集合」（一个音色可以同时在多个池里），
    // 不是单个池名，所以这里必须是 Set 而不是 string。
    const poolOf: Map<string, Set<string>> = await VoicePoolStore.voicePoolMap(context);
    const voices = appContainer().readAloudVoice.getEnabledVoices(BookCastStore.httpSourceIds(context));
    const candidates: CastVoiceCandidate[] = [];
    for (let index = 0; index < voices.length; index++) {
      const voice = voices[index];
      if (voice === undefined) {
        continue;
      }
      const poolSet = poolOf.get(voice.id);
      candidates.push({
        id: voice.id,
        displayName: voice.displayName,
        poolNames: poolSet === undefined ? [] : Array.from(poolSet)
      });
    }
    const characters = await appContainer().castCharacter.getByBook(context, bookUrl);
    const characterCandidates: CastEditBundleCharacter[] = [];
    for (let index = 0; index < characters.length; index++) {
      const character = characters[index];
      if (character === undefined) {
        continue;
      }
      characterCandidates.push({
        id: character.id,
        name: character.name,
        poolLabel: character.poolLabel,
        voiceId: character.voiceId,
        voiceEffect: character.voiceEffect
      });
    }
    const effects = await VoiceEffectStore.enabledNames(context);
    return { pools: pools, voices: candidates, characters: characterCandidates, effects: effects };
  }

  /**
   * 上游 `BookCastStore.updateCharacter`：改一个角色的全部可改字段。
   *
   * 返回 false 的三种情形：名字为空/非法、同池重名、角色不存在。
   */
  static async updateCharacter(context: Context, bookUrl: string, characterId: string, name: string,
    poolLabel: string, voiceId: string, voiceEffect: string): Promise<boolean> {
    const character = await appContainer().castCharacter.getById(context, characterId);
    if (character === undefined || character.bookUrl !== bookUrl) {
      return false;
    }
    const trimmed = name.trim();
    if (trimmed.length === 0 || !CastMarkers.isValidName(trimmed)) {
      return false;
    }
    const pool = poolLabel.trim().substring(0, 12);
    const now = Date.now();
    if (trimmed !== character.name || pool !== character.poolLabel) {
      // 上游 `BookCastStore.kt:137` 用 `.any { it.id != characterId && it.poolLabel == pool }`
      // 判撞名；DAO 的 getByName 按上游返回同名列表，所以这里也按列表判。
      const sameName = await appContainer().castCharacter.getByName(context, bookUrl, trimmed);
      if (sameName.some((item: CastCharacter) => item.id !== characterId && item.poolLabel === pool)) {
        return false;
      }
    }
    const next: CastCharacter = {
      id: character.id,
      bookUrl: character.bookUrl,
      name: trimmed,
      poolLabel: pool,
      voiceId: voiceId,
      voiceEffect: voiceEffect.trim().substring(0, 24),
      sortOrder: character.sortOrder,
      bubbleRuleJson: character.bubbleRuleJson,
      createdAt: character.createdAt,
      updatedAt: now
    };
    const ensured = await CastVoicePicker.ensureVoice(context, next);
    await appContainer().castCharacter.update(context, ensured);
    await CastProfileMirror.ensure(context, ensured);
    // 变声器变了要让朗读侧的字符快照失效，否则新变声要等重启。
    if (ensured.voiceEffect !== character.voiceEffect) {
      VoiceEffectStore.invalidateCharacters();
    }
    await appContainer().chapterRoleAssignment.updateForCharacter(context, bookUrl, ensured.id, ensured.name,
      ensured.poolLabel, now);
    // 无条件把用户绑定拉回当前这一份（用户手选的音色以这里为准）。
    await CastVoicePicker.bindUserVoice(context, ensured);
    // 名字/池/变声器任一变化都会改变正文里画出来的胶囊，需要重排当前章。
    if (ensured.name !== character.name || ensured.poolLabel !== character.poolLabel ||
      ensured.voiceEffect !== character.voiceEffect) {
      BookCastStore.revision += 1;
    }
    return true;
  }

  /** 上游 `BookCastStore.updateBubble`：改一个角色的气泡规则。 */
  static async updateBubble(context: Context, bookUrl: string, characterId: string,
    bubbleJson: string): Promise<boolean> {
    const character = await appContainer().castCharacter.getById(context, characterId);
    if (character === undefined || character.bookUrl !== bookUrl) {
      return false;
    }
    if (character.bubbleRuleJson === bubbleJson) {
      return true;
    }
    const next: CastCharacter = {
      id: character.id,
      bookUrl: character.bookUrl,
      name: character.name,
      poolLabel: character.poolLabel,
      voiceId: character.voiceId,
      voiceEffect: character.voiceEffect,
      sortOrder: character.sortOrder,
      bubbleRuleJson: bubbleJson,
      createdAt: character.createdAt,
      updatedAt: Date.now()
    };
    await appContainer().castCharacter.update(context, next);
    BookCastStore.revision += 1;
    return true;
  }

  /**
   * 上游 `BookCastStore.createCharacter`：新建一个配音角色。
   *
   * 返回 false：名字为空/非法、同池重名、写库失败。
   */
  static async createCharacter(context: Context, bookUrl: string, name: string, poolLabel: string,
    voiceId: string): Promise<boolean> {
    const trimmed = name.trim();
    if (trimmed.length === 0 || !CastMarkers.isValidName(trimmed)) {
      return false;
    }
    const pool = poolLabel.trim().substring(0, 12);
    const sameName = await appContainer().castCharacter.getByNameAndPool(context, bookUrl, trimmed, pool);
    if (sameName !== undefined) {
      return false;
    }
    const now = Date.now();
    const character: CastCharacter = {
      id: newBookCastId(),
      bookUrl: bookUrl,
      name: trimmed,
      poolLabel: pool,
      voiceId: voiceId,
      voiceEffect: '',
      sortOrder: 0,
      bubbleRuleJson: '',
      createdAt: now,
      updatedAt: now
    };
    await appContainer().castCharacter.insertIgnore(context, character);
    const ensured = await CastVoicePicker.ensureVoice(context, character);
    await CastProfileMirror.ensure(context, ensured);
    await CastVoicePicker.bindUserVoice(context, ensured);
    BookCastStore.revision += 1;
    return true;
  }

  /**
   * 上游 `BookCastStore.deleteCharacter`：删一个角色并清掉它留下的全部痕迹。
   *
   * 传进来的 id 可能是角色行 id，也可能是官方档案 id（两套 id 在旧数据里混用过），
   * 所以两侧都认。`name` 非空时把同书同名角色一起删掉。
   */
  static async deleteCharacter(context: Context, bookUrl: string, characterId: string,
    name: string | undefined): Promise<void> {
    const character = await appContainer().castCharacter.getById(context, characterId);
    const profileById = await appContainer().bookKnowledge.getCharacterProfile(context, bookUrl, characterId);
    const doomedName = name !== undefined && name.length > 0
      ? name
      : (character !== undefined ? character.name : (profileById !== undefined ? profileById.name : ''));
    // ① 官方档案（硬删，连关系与事件一起清）。
    const profileIds: string[] = [];
    if (profileById !== undefined) {
      profileIds.push(profileById.id);
    }
    if (doomedName.length > 0) {
      const profiles = await appContainer().bookKnowledge.getCharacterProfiles(context, bookUrl, 500);
      for (let index = 0; index < profiles.length; index++) {
        const profile = profiles[index];
        if (profile !== undefined && profile.bookUrl === bookUrl && profile.name === doomedName &&
          profileIds.indexOf(profile.id) < 0) {
          profileIds.push(profile.id);
        }
      }
    }
    for (let index = 0; index < profileIds.length; index++) {
      const profileId = profileIds[index];
      if (profileId === undefined) {
        continue;
      }
      await appContainer().bookKnowledge.deleteRelationsForCharacter(context, profileId);
      await appContainer().bookKnowledge.deleteEventsForCharacter(context, bookUrl, profileId);
      await appContainer().bookKnowledge.deleteCharacterProfile(context, bookUrl, profileId);
    }
    // ② 音色绑定（角色行 id 与档案 id 两套都要清）。
    if (character !== undefined) {
      await CastVoicePicker.forgetVoiceBinding(context, bookUrl, character.id);
    }
    for (let index = 0; index < profileIds.length; index++) {
      const profileId = profileIds[index];
      if (profileId === undefined) {
        continue;
      }
      await CastVoicePicker.forgetVoiceBinding(context, bookUrl, profileId);
    }
    // ③ 变声器快照（角色 id 与档案 id 各一次）。
    if (character !== undefined) {
      VoiceEffectStore.forgetCharacter(character.id);
    }
    for (let index = 0; index < profileIds.length; index++) {
      const profileId = profileIds[index];
      if (profileId === undefined) {
        continue;
      }
      VoiceEffectStore.forgetCharacter(profileId);
    }
    // ④ 角色行本身，以及同书同名的其他行（旧数据里可能留了多份）。
    if (character !== undefined) {
      await appContainer().castCharacter.delete(context, character.id);
    }
    if (doomedName.length > 0) {
      const characters = await appContainer().castCharacter.getByBook(context, bookUrl);
      for (let index = 0; index < characters.length; index++) {
        const row = characters[index];
        if (row !== undefined && row.name === doomedName && row.id !== characterId) {
          await appContainer().castCharacter.delete(context, row.id);
          VoiceEffectStore.forgetCharacter(row.id);
        }
      }
    }
    BookCastStore.revision += 1;
  }

  /**
   * 上游 `BookCastStore.syncFromProfile`：官方人物页改名/换池后，配音角色跟着改。
   *
   * 返回 false：名字非法、角色不存在、无变化、同池撞名。
   */
  static async syncFromProfile(context: Context, bookUrl: string, profileId: string, name: string,
    poolLabel: string): Promise<boolean> {
    const trimmed = name.trim();
    if (trimmed.length === 0 || !CastMarkers.isValidName(trimmed)) {
      return false;
    }
    const pool = poolLabel.trim().substring(0, 12);
    const character = await appContainer().castCharacter.getById(context, profileId);
    if (character === undefined || character.bookUrl !== bookUrl) {
      return false;
    }
    if (character.name === trimmed && character.poolLabel === pool) {
      return false;
    }
    const sameName = await appContainer().castCharacter.getByName(context, bookUrl, trimmed);
    if (sameName.some((item: CastCharacter) => item.id !== character.id && item.poolLabel === pool)) {
      return false;
    }
    const now = Date.now();
    const next: CastCharacter = {
      id: character.id,
      bookUrl: character.bookUrl,
      name: trimmed,
      poolLabel: pool,
      voiceId: character.voiceId,
      voiceEffect: character.voiceEffect,
      sortOrder: character.sortOrder,
      bubbleRuleJson: character.bubbleRuleJson,
      createdAt: character.createdAt,
      updatedAt: now
    };
    const ensured = await CastVoicePicker.ensureVoice(context, next);
    await appContainer().castCharacter.update(context, ensured);
    await appContainer().chapterRoleAssignment.updateForCharacter(context, bookUrl, ensured.id, ensured.name,
      ensured.poolLabel, now);
    BookCastStore.revision += 1;
    return true;
  }

  /**
   * 上游 `CastAssignmentStore.migrateLegacyProfiles`：把官方人物档案导成配音角色。
   *
   * 只有档案没有角色行的补一条；已有角色行但官方侧改了名/池的，同步过来
   * （名字非法或同池撞名时保持原样，不硬改）。
   */
  static async migrateLegacyProfiles(context: Context, bookUrl: string): Promise<void> {
    if (bookUrl.length === 0) {
      return;
    }
    const profiles = await appContainer().bookKnowledge.getCharacterProfiles(context, bookUrl, 500);
    const active: BookCharacterProfile[] = [];
    for (let index = 0; index < profiles.length; index++) {
      const profile = profiles[index];
      if (profile !== undefined && profile.bookUrl === bookUrl && profile.status === BK_STATUS_ACTIVE) {
        active.push(profile);
      }
    }
    if (active.length === 0) {
      return;
    }
    const existing = await appContainer().castCharacter.getByBook(context, bookUrl);
    const byId: Map<string, CastCharacter> = new Map<string, CastCharacter>();
    for (let index = 0; index < existing.length; index++) {
      const row = existing[index];
      if (row !== undefined) {
        byId.set(row.id, row);
      }
    }
    const now = Date.now();
    let changed = false;
    for (let index = 0; index < active.length; index++) {
      const profile = active[index];
      if (profile === undefined) {
        continue;
      }
      const pool = VoicePoolStore.poolNameOrEmpty(profile.voiceAgeBand);
      const row = byId.get(profile.id);
      if (row === undefined) {
        const voiceId = await BookCastStore.boundVoiceId(context, bookUrl, profile.id);
        await appContainer().castCharacter.insertIgnore(context, {
          id: profile.id,
          bookUrl: bookUrl,
          name: profile.name,
          poolLabel: pool,
          voiceId: voiceId,
          voiceEffect: '',
          sortOrder: 0,
          bubbleRuleJson: '',
          createdAt: profile.createdAt,
          updatedAt: profile.updatedAt
        });
        changed = true;
        continue;
      }
      const trimmed = profile.name.trim();
      if (trimmed.length === 0 || !CastMarkers.isValidName(trimmed)) {
        continue;
      }
      if (trimmed === row.name && pool === row.poolLabel) {
        continue;
      }
      const clash = await appContainer().castCharacter.getByName(context, bookUrl, trimmed);
      if (clash.some((item: CastCharacter) => item.id !== row.id && item.poolLabel === pool)) {
        continue;
      }
      await appContainer().castCharacter.update(context, {
        id: row.id,
        bookUrl: row.bookUrl,
        name: trimmed,
        poolLabel: pool,
        voiceId: row.voiceId,
        voiceEffect: row.voiceEffect,
        sortOrder: row.sortOrder,
        bubbleRuleJson: row.bubbleRuleJson,
        createdAt: row.createdAt,
        updatedAt: now
      });
      await appContainer().chapterRoleAssignment.updateForCharacter(context, bookUrl, row.id, trimmed, pool, now);
      changed = true;
    }
    await CastProfileMirror.backfillAll(context, bookUrl);
    if (changed) {
      BookCastStore.revision += 1;
    }
  }

  /** 音色 id → 显示名（只取已启用的那批，与上游 `readAloudVoiceDao.getVoices()` 同口径）。 */
  private static voiceNameMap(): Map<string, string> {
    const names: Map<string, string> = new Map<string, string>();
    const voices: ReadAloudVoice[] = appContainer().readAloudVoice.getAll();
    for (let index = 0; index < voices.length; index++) {
      const voice = voices[index];
      if (voice !== undefined) {
        names.set(voice.id, voice.displayName);
      }
    }
    return names;
  }

  /** 当前 httpTTS 源 id 集合（`getEnabledVoices` 用它剔掉孤儿音色）。 */
  private static httpSourceIds(context: Context): string[] {
    const voices: ReadAloudVoice[] = appContainer().readAloudVoice.getAll();
    const ids: string[] = [];
    for (let index = 0; index < voices.length; index++) {
      const voice = voices[index];
      if (voice !== undefined && voice.engineType === 'http' && ids.indexOf(voice.engineId) < 0) {
        ids.push(voice.engineId);
      }
    }
    return ids;
  }

  /** 取某主体已绑定的音色 id，没有则空串。 */
  private static async boundVoiceId(context: Context, bookUrl: string, subjectId: string): Promise<string> {
    const binding = await CastVoicePicker.boundVoiceId(context, bookUrl, subjectId);
    return binding;
  }
}
