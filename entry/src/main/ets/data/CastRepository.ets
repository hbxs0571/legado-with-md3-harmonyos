import { ChapterRoleAssignmentDao } from './dao/ChapterRoleAssignmentDao';
import { CastCharacterDao } from './dao/CastCharacterDao';
import { BgmSceneDao } from './dao/BgmSceneDao';
import { ReadAloudVoiceDao } from './dao/ReadAloudVoiceDao';
import { BookKnowledgeRepository } from './BookKnowledgeRepository';

/**
 * 角色演出四表的仓储，逐一对应上游 DAO 的方法名与 SQL：
 *   chapter_role_assignments ← `ChapterRoleAssignmentDao.kt`（159 行）
 *   cast_characters          ← `CastCharacterDao.kt`（67 行）
 *   bgm_scene_marks          ← `BgmSceneDao.kt`（51 行）
 *   book_voice_bindings      ← `ReadAloudVoiceDao.kt` 的五个 binding 方法
 *
 * 前三张表由 `RdbSchema.ets` 的 v13 批建出，第四张由 v15 批建出；
 * 都逐列对齐上游 Room 实体。
 *
 * 表结构在 `RdbSchema.ets` 的 v13 批（`createChapterRoleAssignments` /
 * `createCastCharacters` / `createBgmSceneMarks`），逐列对齐上游 Room 实体。
 * 查询 SQL 逐字照抄上游 @Query（含 order by / distinct / group by），
 * 与 `BookKnowledgeRepository` 保持同一套写法：`relationalStore.ValueType[]` 绑参、
 * `RdbCodec` 取值、`finally { resultSet.close(); }` 收尾。
 */

/** 生成主键：上游是 UUID，本地用时间戳 + 随机串，进程内与跨重启都保证唯一。 */
function newCastId(): string {
  return `${Date.now().toString(36)}-${Math.floor(Math.random() * 1e9).toString(36)}`;
}

// ===== 实体接口，逐字段对齐上游 Room 实体 =====

/** 上游 `ChapterRoleAssignment.kt`：一句台词归谁念。 */
export interface ChapterRoleAssignment {
  bookUrl: string;
  chapterIndex: number;
  /** 章内开引号序号，从 0 起（`“ ‘ 「 『 " '` 计数，注入发生在正文处理之后）。 */
  quoteOrdinal: number;
  characterId: string;
  /** 冗余显示名，避免每次绘制都回查 cast_characters。 */
  characterName: string;
  /** 冗余声音池标签。 */
  voicePoolLabel: string;
  /** 只作用于这一句的变声器预设名，空 = 不变声。 */
  voiceEffect: string;
  createdAt: number;
  updatedAt: number;
}

/** 上游 `CastCharacter.kt`：一本书里的一个配音角色。 */
export interface CastCharacter {
  id: string;
  bookUrl: string;
  name: string;
  /** 声音池标签。 */
  poolLabel: string;
  /** 上游指向 read_aloud_voices.id；本地无该表，保留字段以便备份还原。 */
  voiceId: string;
  voiceEffect: string;
  sortOrder: number;
  /** 只填气泡栏的 HighlightRule JSON；本地无 HighlightRule 类型，按不透明字符串存取。 */
  bubbleRuleJson: string;
  createdAt: number;
  updatedAt: number;
}

/** 上游 `BgmSceneMark.kt`：一段正文配一段音乐。 */
export interface BgmSceneMark {
  bookUrl: string;
  chapterIndex: number;
  /** 正文段落序号，从 0 起（跳过空行，标题不算）。 */
  paragraphOrdinal: number;
  poolName: string;
  trackName: string;
  enabled: boolean;
  volume: number;
  createdAt: number;
  updatedAt: number;
}

/** 上游 `ChapterRoleAssignmentDao.getLastSeenBefore` 的行类型。 */
export interface CastLastSeen {
  characterId: string;
  characterName: string;
  lastChapterIndex: number;
}

/** 上游 `ChapterRoleAssignmentDao.countByCharacter` 的行类型。 */
export interface CharacterAssignmentCount {
  characterId: string;
  count: number;
}

/** 上游 `ChapterRoleAssignmentDao.getCastRefsForBook` 的行类型。 */
export interface CastRef {
  characterId: string;
  characterName: string;
}

/**
 * 上游 `ReadAloudSpeech.kt:55` 的 `BookVoiceBinding`：某本书里「谁该用哪条音色」。
 *
 * 这是发音链路读音色的**权威**来源；`cast_characters.voiceId` 只给界面用。
 * 上游 `CastVoicePicker.kt:60-118` 负责把后者镜像到前者。
 * 主键是 (bookUrl, subjectType, subjectId) 三列。
 */
export interface BookVoiceBinding {
  bookUrl: string;
  /** 上游 `BookVoiceBinding.SUBJECT_*` 九个取值之一，见下面的常量。 */
  subjectType: string;
  /** 主体 id：角色用 `cast_characters.id`，其他类型用发音分析产出的主体 id。 */
  subjectId: string;
  voiceId: string;
  /** 用户手动锁定的绑定不被自动同步覆盖。 */
  locked: boolean;
  /** 上游 `BookVoiceBinding.SOURCE_*`：user / auto / import。 */
  source: string;
  confidence: number;
  createdAt: number;
  updatedAt: number;
}

/** 上游 `BookVoiceBinding.SUBJECT_CHARACTER`。 */
export const BINDING_SUBJECT_CHARACTER: string = 'character';
/** 上游 `BookVoiceBinding.SUBJECT_NARRATOR`。 */
export const BINDING_SUBJECT_NARRATOR: string = 'narrator';
/** 上游 `BookVoiceBinding.SUBJECT_UNKNOWN_MALE`。 */
export const BINDING_SUBJECT_UNKNOWN_MALE: string = 'unknown_male';
/** 上游 `BookVoiceBinding.SUBJECT_UNKNOWN_FEMALE`。 */
export const BINDING_SUBJECT_UNKNOWN_FEMALE: string = 'unknown_female';
/** 上游 `BookVoiceBinding.SUBJECT_MALE_LEAD`。 */
export const BINDING_SUBJECT_MALE_LEAD: string = 'male_lead';
/** 上游 `BookVoiceBinding.SUBJECT_FEMALE_LEAD`。 */
export const BINDING_SUBJECT_FEMALE_LEAD: string = 'female_lead';
/** 上游 `BookVoiceBinding.SUBJECT_MALE_SUPPORTING`。 */
export const BINDING_SUBJECT_MALE_SUPPORTING: string = 'male_supporting';
/** 上游 `BookVoiceBinding.SUBJECT_FEMALE_SUPPORTING`。 */
export const BINDING_SUBJECT_FEMALE_SUPPORTING: string = 'female_supporting';
/** 上游 `BookVoiceBinding.SUBJECT_UNKNOWN`。 */
export const BINDING_SUBJECT_UNKNOWN: string = 'unknown';

/** 上游 `BookVoiceBinding.SOURCE_USER`：用户手动指定。 */
export const BINDING_SOURCE_USER: string = 'user';
/** 上游 `BookVoiceBinding.SOURCE_AUTO`：自动匹配。 */
export const BINDING_SOURCE_AUTO: string = 'auto';
/** 上游 `BookVoiceBinding.SOURCE_IMPORT`：随备份导入。 */
export const BINDING_SOURCE_IMPORT: string = 'import';

// ===== 角色演出分配 =====

export class ChapterRoleAssignmentRepository {
  /** 上游 `getForChapter`：本章全部分配，按引号序号升序。 */
  static async getForChapter(context: Context, bookUrl: string,
    chapterIndex: number): Promise<ChapterRoleAssignment[]> {
    return ChapterRoleAssignmentDao.getForChapter(context, bookUrl, chapterIndex);
  }

  /** 上游 `getForBook`：全书分配，按章、再按引号序号升序。 */
  static async getForBook(context: Context, bookUrl: string): Promise<ChapterRoleAssignment[]> {
    return ChapterRoleAssignmentDao.getForBook(context, bookUrl);
  }

  /** 上游 `getAssignedChapters`：已分配过的章号去重列表。 */
  static async getAssignedChapters(context: Context, bookUrl: string): Promise<number[]> {
    return ChapterRoleAssignmentDao.getAssignedChapters(context, bookUrl);
  }

  /** 上游 `getLastSeenBefore`：每个角色在本章之前最后一次出现的章号。 */
  static async getLastSeenBefore(context: Context, bookUrl: string,
    chapterIndex: number): Promise<CastLastSeen[]> {
    return ChapterRoleAssignmentDao.getLastSeenBefore(context, bookUrl, chapterIndex);
  }

  /** 上游 `getOne`：单句分配。 */
  static async getOne(context: Context, bookUrl: string, chapterIndex: number,
    quoteOrdinal: number): Promise<ChapterRoleAssignment | undefined> {
    return ChapterRoleAssignmentDao.getOne(context, bookUrl, chapterIndex, quoteOrdinal);
  }

  /** 上游 `@Upsert upsert`：主键冲突就整行覆盖。 */
  static async upsert(context: Context, assignment: ChapterRoleAssignment): Promise<void> {
    await ChapterRoleAssignmentDao.upsert(context, assignment);
  }

  /** 上游 `updateForCharacter`：角色改名/换池后，把全书旧记录里的冗余字段刷一遍。 */
  static async updateForCharacter(context: Context, bookUrl: string, characterId: string,
    characterName: string, voicePoolLabel: string, now: number): Promise<void> {
    await ChapterRoleAssignmentDao.updateForCharacter(
      context, bookUrl, characterId, characterName, voicePoolLabel, now);
  }

  /** 上游 `deleteChapter`。 */
  static async deleteChapter(context: Context, bookUrl: string, chapterIndex: number): Promise<void> {
    await ChapterRoleAssignmentDao.deleteChapter(context, bookUrl, chapterIndex);
  }

  /** 上游 `deleteOne`。 */
  static async deleteOne(context: Context, bookUrl: string, chapterIndex: number,
    quoteOrdinal: number): Promise<void> {
    await ChapterRoleAssignmentDao.deleteOne(context, bookUrl, chapterIndex, quoteOrdinal);
  }

  /** 上游 `deleteForCharacter`：删掉一个角色的全部分配。 */
  static async deleteForCharacter(context: Context, bookUrl: string,
    characterId: string): Promise<void> {
    await ChapterRoleAssignmentDao.deleteForCharacter(context, bookUrl, characterId);
  }

  /**
   * 上游 `countByCharacter`：每个角色分配了多少句（全书维度，不带 bookUrl）。
   *
   * 上游 `ChapterRoleAssignmentDao.kt:124` 的 SQL 没有 WHERE，调用方
   * `VoicePoolStore.kt:499` 也是一次取全表再按 characterId 查，所以这里同样不收 bookUrl。
   */
  static async countByCharacter(context: Context): Promise<CharacterAssignmentCount[]> {
    return ChapterRoleAssignmentDao.countByCharacter(context);
  }

  /** 上游 `getCastRefsForBook`：本书出现过的角色去重列表。 */
  static async getCastRefsForBook(context: Context, bookUrl: string): Promise<CastRef[]> {
    return ChapterRoleAssignmentDao.getCastRefsForBook(context, bookUrl);
  }

  /** 删书时清掉本书全部分配；上游靠逐角色删，本地补一条按书清理的扩展语句。 */
  static async deleteForBook(context: Context, bookUrl: string): Promise<void> {
    await ChapterRoleAssignmentDao.deleteForBook(context, bookUrl);
  }
}

// ===== 配音角色 =====

export class CastCharacterRepository {
  /** 上游 `getByBook`：按名字不区分大小写、再按更新时间排序。 */
  static async getByBook(context: Context, bookUrl: string): Promise<CastCharacter[]> {
    return CastCharacterDao.getByBook(context, bookUrl);
  }

  /** 上游 `getById`。 */
  static async getById(context: Context, id: string): Promise<CastCharacter | undefined> {
    return CastCharacterDao.getById(context, id);
  }

  /**
   * 上游 `getByName`：同一本书里同名角色（可能命中多池，所以是列表）。
   *
   * 上游 `CastCharacterDao.kt` 返回 `List<CastCharacter>`，调用方用 `.any { ... }`
   * 判撞名；本地照此返回数组，调用方自己判空。
   */
  static async getByName(context: Context, bookUrl: string, name: string): Promise<CastCharacter[]> {
    return CastCharacterDao.getByName(context, bookUrl, name);
  }

  /** 上游 `getAllGlobal`：全书所有角色（配音表页用），按名字不区分大小写排序。 */
  static async getAllGlobal(context: Context): Promise<CastCharacter[]> {
    return CastCharacterDao.getAllGlobal(context);
  }

  /** 上游 `getBubbleRefs`：所有非空气泡规则 JSON，给底图垃圾回收用。 */
  static async getBubbleRefs(context: Context): Promise<(string | undefined)[]> {
    return CastCharacterDao.getBubbleRefs(context);
  }

  /** 上游 `getByNameAndPool`：同名不同池是两条记录。 */
  static async getByNameAndPool(context: Context, bookUrl: string, name: string,
    poolLabel: string): Promise<CastCharacter | undefined> {
    return CastCharacterDao.getByNameAndPool(context, bookUrl, name, poolLabel);
  }

  /** 上游 `@Insert(onConflict = IGNORE) insertIgnore`：已存在就静默跳过。 */
  static async insertIgnore(context: Context, character: CastCharacter): Promise<void> {
    await CastCharacterDao.insertIgnore(context, character);
  }

  /** 上游 `@Update update`：整行按主键覆盖。 */
  static async update(context: Context, character: CastCharacter): Promise<void> {
    await CastCharacterDao.update(context, character);
  }

  /** 上游 `setSortOrder`：配音表拖拽排序（上游只改 sortOrder，不动 updatedAt）。 */
  static async setSortOrder(context: Context, id: string, sortOrder: number): Promise<void> {
    await CastCharacterDao.setSortOrder(context, id, sortOrder);
  }

  /** 上游 `delete`。 */
  static async delete(context: Context, id: string): Promise<void> {
    await CastCharacterDao.delete(context, id);
  }

  /** 删书时清掉本书全部角色；上游靠逐角色删，本地补一条按书清理的扩展语句。 */
  static async deleteForBook(context: Context, bookUrl: string): Promise<void> {
    await CastCharacterDao.deleteForBook(context, bookUrl);
  }

  /** 新建一条角色记录：主键与时间戳在这里生成，调用方只给内容。 */
  static async create(context: Context, bookUrl: string, name: string, poolLabel: string): Promise<string> {
    const now = Date.now();
    const id = newCastId();
    const character: CastCharacter = {
      id: id, bookUrl: bookUrl, name: name, poolLabel: poolLabel, voiceId: '', voiceEffect: '',
      sortOrder: 0, bubbleRuleJson: '', createdAt: now, updatedAt: now
    };
    await CastCharacterDao.insertIgnore(context, character);
    return id;
  }
}

// ===== 配乐场景 =====

export class BgmSceneRepository {
  /** 上游 `getChapter`：本章全部配乐标记，按段落序号升序。 */
  static async getChapter(context: Context, bookUrl: string,
    chapterIndex: number): Promise<BgmSceneMark[]> {
    return BgmSceneDao.getChapter(context, bookUrl, chapterIndex);
  }

  /** 上游 `countForBook`。 */
  static async countForBook(context: Context, bookUrl: string): Promise<number> {
    return BgmSceneDao.countForBook(context, bookUrl);
  }

  /** 上游 `@Insert(onConflict = REPLACE) put`。 */
  static async put(context: Context, mark: BgmSceneMark): Promise<void> {
    await BgmSceneDao.put(context, mark);
  }

  /** 上游 `delete(bookUrl, chapterIndex, ordinal)`。 */
  static async delete(context: Context, bookUrl: string, chapterIndex: number,
    paragraphOrdinal: number): Promise<void> {
    await BgmSceneDao.delete(context, bookUrl, chapterIndex, paragraphOrdinal);
  }

  /** 上游 `deleteChapter`。 */
  static async deleteChapter(context: Context, bookUrl: string, chapterIndex: number): Promise<void> {
    await BgmSceneDao.deleteChapter(context, bookUrl, chapterIndex);
  }

  /** 上游 `deleteForBook`。 */
  static async deleteForBook(context: Context, bookUrl: string): Promise<void> {
    await BgmSceneDao.deleteForBook(context, bookUrl);
  }

  /**
   * 上游 `renameTrackInPools(oldName, newName, poolNames, now)`：曲目改名后把引用同步过去。
   * 上游按 poolNames 拼 `IN` 更新；空列表时上游会拼出非法 SQL，本地照旧提前返回。
   */
  static async renameTrackInPools(context: Context, oldName: string, newName: string,
    poolNames: string[], now: number): Promise<void> {
    if (poolNames.length === 0) {
      return;
    }
    await BgmSceneDao.renameTrackInPools(context, oldName, newName, poolNames, now);
  }
}

// ===== 音色绑定 =====

/**
 * `book_voice_bindings` 的仓储，逐方法对应上游 `ReadAloudVoiceDao.kt` 的
 * `observeBindings` / `getBindings` / `getBinding` / `upsertBinding` / `deleteBinding`。
 *
 * 上游 `observeBindings` 是 Flow，本地没有响应式查询，统一改成一次性读，
 * 调用方在写完之后自己重读（与 `CastRepository.ets` 里其余三个仓储同口径）。
 */
export class BookVoiceBindingRepository {
  /** 上游 `getBindings(bookUrl)`：全书绑定，按主体类型、主体 id 升序。 */
  static async getBindings(context: Context, bookUrl: string): Promise<BookVoiceBinding[]> {
    return ReadAloudVoiceDao.getBindings(context, bookUrl);
  }

  /** 上游 `getBinding(bookUrl, subjectType, subjectId)`：单条，取不到返回 undefined。 */
  static async getBinding(context: Context, bookUrl: string, subjectType: string,
    subjectId: string): Promise<BookVoiceBinding | undefined> {
    return ReadAloudVoiceDao.getBinding(context, bookUrl, subjectType, subjectId);
  }

  /** 上游 `@Insert(onConflict = REPLACE) upsertBinding`：主键冲突就整行覆盖。 */
  static async upsertBinding(context: Context, binding: BookVoiceBinding): Promise<void> {
    await ReadAloudVoiceDao.upsertBinding(context, binding);
  }

  /** 上游 `@Delete deleteBinding`：按三列主键删一行。 */
  static async deleteBinding(context: Context, bookUrl: string, subjectType: string,
    subjectId: string): Promise<void> {
    const binding: BookVoiceBinding = {
      bookUrl: bookUrl, subjectType: subjectType, subjectId: subjectId,
      voiceId: '', locked: false, source: '', confidence: 0, createdAt: 0, updatedAt: 0
    };
    await ReadAloudVoiceDao.deleteBinding(context, binding);
  }

  /**
   * 把角色音色镜像进绑定表，对齐上游 `CastVoicePicker.kt:60-118` 的 `syncBinding`。
   *
   * 只在该书角色档案里存在同名 profile 时才写——绑定主体必须是发音分析产出的
   * profileId，凭空插入的绑定永远读不到，只会污染配音页。用户手动锁定的绑定
   * 不被覆盖，`force` 例外（那条音色已经被删掉了）。
   * 上游没有档案就 `return`，本地返回 false 表示「没写」。
   */
  static async syncCharacterBinding(context: Context, bookUrl: string, characterId: string,
    characterName: string, voiceId: string, force: boolean, now: number): Promise<boolean> {
    if (bookUrl.length === 0 || characterName.length === 0) {
      return false;
    }
    const profile = await BookKnowledgeRepository.getCharacterProfile(context, bookUrl, characterName);
    if (profile === undefined) {
      return false;
    }
    const existing = await ReadAloudVoiceDao.getBinding(
      context, bookUrl, BINDING_SUBJECT_CHARACTER, profile.id);
    if (existing !== undefined && existing.locked && !force) {
      return false;
    }
    if (existing === undefined || existing.voiceId !== voiceId) {
      const binding: BookVoiceBinding = {
        bookUrl: bookUrl,
        subjectType: BINDING_SUBJECT_CHARACTER,
        subjectId: profile.id,
        voiceId: voiceId,
        locked: existing !== undefined ? existing.locked : false,
        source: existing !== undefined ? existing.source : BINDING_SOURCE_USER,
        confidence: existing !== undefined ? existing.confidence : 1,
        createdAt: existing !== undefined ? existing.createdAt : now,
        updatedAt: now
      };
      await ReadAloudVoiceDao.upsertBinding(context, binding);
      return true;
    }
    return false;
  }

  /**
   * 用户手动指定角色音色后的绑定写入，对齐上游 `CastVoicePicker.kt:60-95`：
   * 空 voiceId 删绑定；同值且已锁定则跳过；否则写 locked = true 的绑定。
   * subjectIds 取角色 id 加上该书同名档案的全部 id（上游同一个 filter 去重）。
   */
  static async lockCharacterVoice(context: Context, bookUrl: string, characterId: string,
    characterName: string, voiceId: string, now: number): Promise<void> {
    if (bookUrl.length === 0 || characterId.length === 0) {
      return;
    }
    const subjectIds: string[] = [characterId];
    if (characterName.length > 0) {
      const profiles = await BookKnowledgeRepository.getCharacterProfiles(context, bookUrl, 500);
      for (let index = 0; index < profiles.length; index++) {
        const profile = profiles[index];
        if (profile !== undefined && profile.bookUrl === bookUrl && profile.name === characterName &&
          subjectIds.indexOf(profile.id) < 0) {
          subjectIds.push(profile.id);
        }
      }
    }
    for (let index = 0; index < subjectIds.length; index++) {
      const subjectId = subjectIds[index];
      if (subjectId === undefined) {
        continue;
      }
      const existing = await ReadAloudVoiceDao.getBinding(
        context, bookUrl, BINDING_SUBJECT_CHARACTER, subjectId);
      if (voiceId.length === 0) {
        if (existing !== undefined) {
          await BookVoiceBindingRepository.deleteBinding(
            context, bookUrl, BINDING_SUBJECT_CHARACTER, subjectId);
        }
        continue;
      }
      if (existing !== undefined && existing.voiceId === voiceId && existing.locked) {
        continue;
      }
      const binding: BookVoiceBinding = {
        bookUrl: bookUrl,
        subjectType: BINDING_SUBJECT_CHARACTER,
        subjectId: subjectId,
        voiceId: voiceId,
        locked: true,
        source: existing !== undefined ? existing.source : BINDING_SOURCE_USER,
        confidence: existing !== undefined ? existing.confidence : 1,
        createdAt: existing !== undefined ? existing.createdAt : now,
        updatedAt: now
      };
      await ReadAloudVoiceDao.upsertBinding(context, binding);
    }
  }

  /** 整本书的绑定全删；上游没有同名方法，书删除时随书清理用（与其余三表的 deleteForBook 同口径）。 */
  static async deleteForBook(context: Context, bookUrl: string): Promise<void> {
    await ReadAloudVoiceDao.deleteBindingsForBook(context, bookUrl);
  }
}
