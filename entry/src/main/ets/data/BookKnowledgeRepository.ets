import { BookKnowledgeDao } from './dao/BookKnowledgeDao';
import {
  BK_STATUS_DRAFT, BK_STATUS_ACTIVE, BK_STATUS_DISABLED, BK_STATUS_DELETED,
  BK_SOURCE_USER, BK_SOURCE_AI, BK_SOURCE_IMPORT, BK_ROLE_MALE_LEAD,
  BK_ROLE_FEMALE_LEAD, BK_ROLE_MALE_SUPPORTING, BK_ROLE_FEMALE_SUPPORTING, BK_ALL_ROLES,
  BK_ROLE_FILTERS, BK_VOICE_GENDER_MALE, BK_VOICE_GENDER_FEMALE, BK_VOICE_GENDER_UNKNOWN,
  BK_ALL_VOICE_GENDERS, BK_VOICE_AGE_CHILD, BK_VOICE_AGE_TEEN, BK_VOICE_AGE_YOUNG_ADULT,
  BK_VOICE_AGE_ADULT, BK_VOICE_AGE_ELDERLY, BK_VOICE_AGE_UNKNOWN, BK_ALL_VOICE_AGE_BANDS,
  BK_TYPE_WORLD_RULE, BK_TYPE_LOCATION, BK_TYPE_FACTION, BK_TYPE_OBJECT,
  BK_TYPE_TERMINOLOGY, BK_TYPE_TIMELINE, BK_TYPE_STYLE, BK_TYPE_THEME,
  BK_OUTLINE_TYPE_BOOK, BK_OUTLINE_TYPE_VOLUME, BK_OUTLINE_TYPE_ARC, BK_OUTLINE_TYPE_CHAPTER,
  BK_OUTLINE_TYPE_SCENE, BookCharacterProfile, BookCharacterEvent, BookCharacterRelation,
  BookKnowledgeEntry, BookOutlineNode,
} from './entities/BookKnowledge';

/**
 * 知识库五表的仓储，逐一对应上游 `BookKnowledgeDao.kt` 的方法名与 SQL。
 *
 * 批8 B 组（:370-:374）：上游 `source` 默认值是 SOURCE_USER，手工录入是一等路径；
 * AI 抽取那一半依赖 AiToolRepository（本地 0 命中），不在本仓储范围。
 * SQL 全部收在 `BookKnowledgeDao`（按上游 @Query 逐条生成，含 coalesce / order by / limit，
 * 可空参数用 `? is null` 让绑定 null 时条件恒真，与 Room 的 `:x is null` 等价），
 * 本层只保留常量、实体接口与 create* 工厂。
 */

// ===== 常量与五个实体：定义已搬到 `data/entities/BookKnowledge.ets`（对齐上游落位），
// 这里只转出，既有 `import { BK_STATUS_ACTIVE } from '../data/BookKnowledgeRepository'`
// 一类调用点无需改动。 =====
export {
  BK_STATUS_DRAFT, BK_STATUS_ACTIVE, BK_STATUS_DISABLED, BK_STATUS_DELETED,
  BK_SOURCE_USER, BK_SOURCE_AI, BK_SOURCE_IMPORT,
  BK_ROLE_MALE_LEAD, BK_ROLE_FEMALE_LEAD, BK_ROLE_MALE_SUPPORTING, BK_ROLE_FEMALE_SUPPORTING,
  BK_ALL_ROLES, BK_ROLE_FILTERS,
  BK_VOICE_GENDER_MALE, BK_VOICE_GENDER_FEMALE, BK_VOICE_GENDER_UNKNOWN, BK_ALL_VOICE_GENDERS,
  BK_VOICE_AGE_CHILD, BK_VOICE_AGE_TEEN, BK_VOICE_AGE_YOUNG_ADULT,
  BK_VOICE_AGE_ADULT, BK_VOICE_AGE_ELDERLY, BK_VOICE_AGE_UNKNOWN, BK_ALL_VOICE_AGE_BANDS,
  BK_TYPE_WORLD_RULE, BK_TYPE_LOCATION, BK_TYPE_FACTION, BK_TYPE_OBJECT,
  BK_TYPE_TERMINOLOGY, BK_TYPE_TIMELINE, BK_TYPE_STYLE, BK_TYPE_THEME,
  BK_OUTLINE_TYPE_BOOK, BK_OUTLINE_TYPE_VOLUME, BK_OUTLINE_TYPE_ARC,
  BK_OUTLINE_TYPE_CHAPTER, BK_OUTLINE_TYPE_SCENE
} from './entities/BookKnowledge';
export type {
  BookCharacterProfile, BookCharacterEvent, BookCharacterRelation,
  BookKnowledgeEntry, BookOutlineNode
} from './entities/BookKnowledge';
/** 生成主键：上游是 UUID，本地用时间戳 + 随机串，进程内与跨重启都保证唯一。 */
function newBkId(): string {
  return `${Date.now().toString(36)}-${Math.floor(Math.random() * 1e9).toString(36)}`;
}

/** 新建实体用的最小入参，其余字段在 create* 里填上游默认值。 */
export interface NewCharacterProfile {
  name: string;
  aliasesJson?: string;
  avatarUri?: string;
  tagsJson?: string;
  role?: string;
  personality?: string;
  summary?: string;
  status?: number;
}
export interface NewCharacterRelation {
  fromCharacterId: string;
  toCharacterId: string;
  relationType: string;
  summary?: string;
  attitude?: string;
  chapterIndex?: number;
}
export interface NewKnowledgeEntry {
  type: string;
  title: string;
  keywordsJson?: string;
  content?: string;
  scopeStartChapter?: number;
  scopeEndChapter?: number;
  priority?: number;
}
export interface NewCharacterEvent {
  characterId: string;
  chapterIndex?: number;
  chapterTitle?: string;
  eventTimeText?: string;
  content: string;
  importance?: number;
}

export class BookKnowledgeRepository {
  // ===== 查询方法，SQL 全在 BookKnowledgeDao（逐条对应 BookKnowledgeDao.kt 的 @Query） =====

  async searchCharacterProfiles(context: Context, bookUrl: string, query: string,
    limit: number): Promise<BookCharacterProfile[]> {
    return BookKnowledgeDao.searchCharacterProfiles(context, bookUrl, query, limit);
  }

  async getCharacterProfiles(context: Context, bookUrl: string,
    limit: number): Promise<BookCharacterProfile[]> {
    return BookKnowledgeDao.getCharacterProfiles(context, bookUrl, limit);
  }

  async getCharacterProfile(context: Context, bookUrl: string,
    idOrName: string): Promise<BookCharacterProfile | undefined> {
    return BookKnowledgeDao.getCharacterProfile(context, bookUrl, idOrName);
  }

  async getCharacterEvents(context: Context, bookUrl: string, characterId: string | undefined,
    maxChapterIndex: number | undefined, limit: number): Promise<BookCharacterEvent[]> {
    return BookKnowledgeDao.getCharacterEvents(context, bookUrl, characterId, maxChapterIndex, limit);
  }

  async getCharacterRelations(context: Context, bookUrl: string, characterId: string,
    limit: number): Promise<BookCharacterRelation[]> {
    return BookKnowledgeDao.getCharacterRelations(context, bookUrl, characterId, limit);
  }

  async getBookCharacterRelations(context: Context, bookUrl: string,
    limit: number): Promise<BookCharacterRelation[]> {
    return BookKnowledgeDao.getBookCharacterRelations(context, bookUrl, limit);
  }

  async searchKnowledgeEntries(context: Context, bookUrl: string, query: string,
    type: string | undefined, chapterIndex: number | undefined, limit: number): Promise<BookKnowledgeEntry[]> {
    return BookKnowledgeDao.searchKnowledgeEntries(context, bookUrl, query, type, chapterIndex, limit);
  }

  async getOutlineNodes(context: Context, bookUrl: string, chapterIndex: number | undefined,
    nodeType: string | undefined, limit: number): Promise<BookOutlineNode[]> {
    return BookKnowledgeDao.getOutlineNodes(context, bookUrl, chapterIndex, nodeType, limit);
  }

  /** 关系唯一性预检：上游 unique 索引是 (bookUrl, fromCharacterId, toCharacterId)，不含 relationType。 */
  async hasRelation(context: Context, bookUrl: string, fromId: string,
    toId: string): Promise<boolean> {
    return BookKnowledgeDao.hasRelation(context, bookUrl, fromId, toId);
  }

  // ===== 工厂：填上游默认值 =====

  createProfile(bookUrl: string, input: NewCharacterProfile): BookCharacterProfile {
    const now = Date.now();
    return {
      id: newBkId(), bookUrl, name: input.name,
      aliasesJson: input.aliasesJson ?? '[]', avatarUri: input.avatarUri,
      tagsJson: input.tagsJson ?? '[]', role: input.role ?? '',
      voiceGender: 'unknown', voiceAgeBand: 'unknown',
      personality: input.personality ?? '', summary: input.summary ?? '',
      status: input.status ?? BK_STATUS_ACTIVE, source: BK_SOURCE_USER,
      confidence: 1, schemaVersion: 1, createdAt: now, updatedAt: now
    };
  }

  createRelation(bookUrl: string, input: NewCharacterRelation): BookCharacterRelation {
    const now = Date.now();
    return {
      id: newBkId(), bookUrl, fromCharacterId: input.fromCharacterId, toCharacterId: input.toCharacterId,
      relationType: input.relationType, summary: input.summary ?? '', attitude: input.attitude ?? '',
      evidenceJson: '[]', chapterIndex: input.chapterIndex, status: BK_STATUS_ACTIVE,
      source: BK_SOURCE_USER, confidence: 1, schemaVersion: 1, createdAt: now, updatedAt: now
    };
  }

  createEntry(bookUrl: string, input: NewKnowledgeEntry): BookKnowledgeEntry {
    const now = Date.now();
    return {
      id: newBkId(), bookUrl, type: input.type, title: input.title,
      keywordsJson: input.keywordsJson ?? '[]', content: input.content ?? '',
      scopeStartChapter: input.scopeStartChapter, scopeEndChapter: input.scopeEndChapter,
      priority: input.priority ?? 0, source: BK_SOURCE_USER, confidence: 1,
      evidenceJson: '[]', schemaVersion: 1, createdAt: now, updatedAt: now
    };
  }

  createEvent(bookUrl: string, input: NewCharacterEvent): BookCharacterEvent {
    const now = Date.now();
    return {
      id: newBkId(), bookUrl, characterId: input.characterId, chapterIndex: input.chapterIndex,
      chapterTitle: input.chapterTitle ?? '', eventTimeText: input.eventTimeText ?? '',
      content: input.content, importance: input.importance ?? 0, sourceTextHash: undefined,
      evidenceJson: '[]', source: BK_SOURCE_USER, confidence: 1, schemaVersion: 1,
      createdAt: now, updatedAt: now
    };
  }

  // ===== 写入（INSERT OR REPLACE，对齐 Room 的 OnConflictStrategy.REPLACE） =====

  async upsertCharacterProfile(context: Context, profile: BookCharacterProfile): Promise<void> {
    await BookKnowledgeDao.upsertCharacterProfile(context, profile);
  }

  async upsertCharacterEvent(context: Context, event: BookCharacterEvent): Promise<void> {
    await BookKnowledgeDao.upsertCharacterEvent(context, event);
  }

  async upsertCharacterRelation(context: Context, relation: BookCharacterRelation): Promise<void> {
    await BookKnowledgeDao.upsertCharacterRelation(context, relation);
  }

  async upsertKnowledgeEntry(context: Context, entry: BookKnowledgeEntry): Promise<void> {
    await BookKnowledgeDao.upsertKnowledgeEntry(context, entry);
  }

  async upsertOutlineNode(context: Context, node: BookOutlineNode): Promise<void> {
    await BookKnowledgeDao.upsertOutlineNode(context, node);
  }

  // ===== 删除：逐条对齐上游 BookKnowledgeDao.kt:160-173 =====
  // 角色/关系明细/事件/知识是硬删；只有「删角色时连带处理关系」用 status=3 软删
  // （上游 :163 deleteRelationsForCharacter 是 update status=3）。
  // 改判说明：任务书 B.7 写「删角色 status=3」，但上游 BookKnowledgeDao.kt:160
  // 的 deleteCharacterProfile 是 `delete from` 硬删，按用户长期偏好「任务书与上游不符按上游」，
  // 角色硬删；status=3 用在上游真正使用它的关系表，与上游源码一致。

  async deleteCharacterProfile(context: Context, bookUrl: string, characterId: string): Promise<void> {
    await BookKnowledgeDao.deleteCharacterProfile(context, bookUrl, characterId);
  }

  /** 删单条事件（面板删除按钮用）；上游 DAO 只按角色批量删，本地面板要能删单条。 */
  async deleteCharacterEvent(context: Context, eventId: string): Promise<void> {
    await BookKnowledgeDao.deleteCharacterEvent(context, eventId);
  }

  async deleteRelationsForCharacter(context: Context, characterId: string): Promise<void> {
    await BookKnowledgeDao.deleteRelationsForCharacter(context, characterId);
  }

  async deleteEventsForCharacter(context: Context, bookUrl: string, characterId: string): Promise<void> {
    await BookKnowledgeDao.deleteEventsForCharacter(context, bookUrl, characterId);
  }

  async deleteCharacterRelation(context: Context, relationId: string): Promise<void> {
    await BookKnowledgeDao.deleteCharacterRelation(context, relationId);
  }

  async deleteKnowledgeEntry(context: Context, entryId: string): Promise<void> {
    await BookKnowledgeDao.deleteKnowledgeEntry(context, entryId);
  }

  /**
   * 删书连带清五表。上游 DeleteBooksUseCase 会级联删这些内容，
   * 本地 relationalStore 外键 CASCADE 实测不生效，必须显式删，
   * 否则私密书的角色名还留在库里（数据泄漏）。
   */
  async deleteBookKnowledge(context: Context, bookUrl: string): Promise<void> {
    await BookKnowledgeDao.deleteBookKnowledge(context, bookUrl);
  }
}
