import { BookKnowledgeDao } from './dao/BookKnowledgeDao';

/**
 * 知识库五表的仓储，逐一对应上游 `BookKnowledgeDao.kt` 的方法名与 SQL。
 *
 * 批8 B 组（:370-:374）：上游 `source` 默认值是 SOURCE_USER，手工录入是一等路径；
 * AI 抽取那一半依赖 AiToolRepository（本地 0 命中），不在本仓储范围。
 * SQL 全部收在 `BookKnowledgeDao`（按上游 @Query 逐条生成，含 coalesce / order by / limit，
 * 可空参数用 `? is null` 让绑定 null 时条件恒真，与 Room 的 `:x is null` 等价），
 * 本层只保留常量、实体接口与 create* 工厂。
 */

// ===== 常量，照抄上游 BookKnowledge.kt 的 companion object =====
export const BK_STATUS_DRAFT: number = 0;
export const BK_STATUS_ACTIVE: number = 1;
export const BK_STATUS_DISABLED: number = 2;
export const BK_STATUS_DELETED: number = 3;

export const BK_SOURCE_USER: string = 'user';
export const BK_SOURCE_AI: string = 'ai';
export const BK_SOURCE_IMPORT: string = 'import';

export const BK_ROLE_MALE_LEAD: string = 'male_lead';
export const BK_ROLE_FEMALE_LEAD: string = 'female_lead';
export const BK_ROLE_MALE_SUPPORTING: string = 'male_supporting';
export const BK_ROLE_FEMALE_SUPPORTING: string = 'female_supporting';

export const BK_TYPE_WORLD_RULE: string = 'world_rule';
export const BK_TYPE_LOCATION: string = 'location';
export const BK_TYPE_FACTION: string = 'faction';
export const BK_TYPE_OBJECT: string = 'object';
export const BK_TYPE_TERMINOLOGY: string = 'terminology';
export const BK_TYPE_TIMELINE: string = 'timeline';
export const BK_TYPE_STYLE: string = 'style';
export const BK_TYPE_THEME: string = 'theme';

/** 上游角色筛选顺序：全部 / 男配 / 女配 / 男主 / 女主。 */
export const BK_ROLE_FILTERS: string[] = [
  '', BK_ROLE_MALE_SUPPORTING, BK_ROLE_FEMALE_SUPPORTING, BK_ROLE_MALE_LEAD, BK_ROLE_FEMALE_LEAD
];

/** 生成主键：上游是 UUID，本地用时间戳 + 随机串，进程内与跨重启都保证唯一。 */
function newBkId(): string {
  return `${Date.now().toString(36)}-${Math.floor(Math.random() * 1e9).toString(36)}`;
}

// ===== 五个实体接口，逐字段对齐上游 Room 实体 =====
export interface CharacterProfile {
  id: string;
  bookUrl: string;
  name: string;
  aliasesJson: string;
  avatarUri?: string;
  tagsJson: string;
  role: string;
  voiceGender: string;
  voiceAgeBand: string;
  personality: string;
  summary: string;
  status: number;
  source: string;
  confidence: number;
  schemaVersion: number;
  createdAt: number;
  updatedAt: number;
}

export interface CharacterEvent {
  id: string;
  bookUrl: string;
  characterId: string;
  chapterIndex?: number;
  chapterTitle: string;
  eventTimeText: string;
  content: string;
  importance: number;
  sourceTextHash?: string;
  evidenceJson: string;
  source: string;
  confidence: number;
  schemaVersion: number;
  createdAt: number;
  updatedAt: number;
}

export interface CharacterRelation {
  id: string;
  bookUrl: string;
  fromCharacterId: string;
  toCharacterId: string;
  relationType: string;
  summary: string;
  attitude: string;
  evidenceJson: string;
  chapterIndex?: number;
  status: number;
  source: string;
  confidence: number;
  schemaVersion: number;
  createdAt: number;
  updatedAt: number;
}

export interface KnowledgeEntry {
  id: string;
  bookUrl: string;
  type: string;
  title: string;
  keywordsJson: string;
  content: string;
  scopeStartChapter?: number;
  scopeEndChapter?: number;
  priority: number;
  source: string;
  confidence: number;
  evidenceJson: string;
  schemaVersion: number;
  createdAt: number;
  updatedAt: number;
}

export interface OutlineNode {
  id: string;
  bookUrl: string;
  parentId?: string;
  nodeType: string;
  title: string;
  summary: string;
  startChapterIndex?: number;
  endChapterIndex?: number;
  order: number;
  source: string;
  confidence: number;
  schemaVersion: number;
  createdAt: number;
  updatedAt: number;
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

  static async searchCharacterProfiles(context: Context, bookUrl: string, query: string,
    limit: number): Promise<CharacterProfile[]> {
    return BookKnowledgeDao.searchCharacterProfiles(context, bookUrl, query, limit);
  }

  static async getCharacterProfiles(context: Context, bookUrl: string,
    limit: number): Promise<CharacterProfile[]> {
    return BookKnowledgeDao.getCharacterProfiles(context, bookUrl, limit);
  }

  static async getCharacterProfile(context: Context, bookUrl: string,
    idOrName: string): Promise<CharacterProfile | undefined> {
    return BookKnowledgeDao.getCharacterProfile(context, bookUrl, idOrName);
  }

  static async getCharacterEvents(context: Context, bookUrl: string, characterId: string | undefined,
    maxChapterIndex: number | undefined, limit: number): Promise<CharacterEvent[]> {
    return BookKnowledgeDao.getCharacterEvents(context, bookUrl, characterId, maxChapterIndex, limit);
  }

  static async getCharacterRelations(context: Context, bookUrl: string, characterId: string,
    limit: number): Promise<CharacterRelation[]> {
    return BookKnowledgeDao.getCharacterRelations(context, bookUrl, characterId, limit);
  }

  static async getBookCharacterRelations(context: Context, bookUrl: string,
    limit: number): Promise<CharacterRelation[]> {
    return BookKnowledgeDao.getBookCharacterRelations(context, bookUrl, limit);
  }

  static async searchKnowledgeEntries(context: Context, bookUrl: string, query: string,
    type: string | undefined, chapterIndex: number | undefined, limit: number): Promise<KnowledgeEntry[]> {
    return BookKnowledgeDao.searchKnowledgeEntries(context, bookUrl, query, type, chapterIndex, limit);
  }

  static async getOutlineNodes(context: Context, bookUrl: string, chapterIndex: number | undefined,
    nodeType: string | undefined, limit: number): Promise<OutlineNode[]> {
    return BookKnowledgeDao.getOutlineNodes(context, bookUrl, chapterIndex, nodeType, limit);
  }

  /** 关系唯一性预检：上游 unique 索引是 (bookUrl, fromCharacterId, toCharacterId)，不含 relationType。 */
  static async hasRelation(context: Context, bookUrl: string, fromId: string,
    toId: string): Promise<boolean> {
    return BookKnowledgeDao.hasRelation(context, bookUrl, fromId, toId);
  }

  // ===== 工厂：填上游默认值 =====

  static createProfile(bookUrl: string, input: NewCharacterProfile): CharacterProfile {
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

  static createRelation(bookUrl: string, input: NewCharacterRelation): CharacterRelation {
    const now = Date.now();
    return {
      id: newBkId(), bookUrl, fromCharacterId: input.fromCharacterId, toCharacterId: input.toCharacterId,
      relationType: input.relationType, summary: input.summary ?? '', attitude: input.attitude ?? '',
      evidenceJson: '[]', chapterIndex: input.chapterIndex, status: BK_STATUS_ACTIVE,
      source: BK_SOURCE_USER, confidence: 1, schemaVersion: 1, createdAt: now, updatedAt: now
    };
  }

  static createEntry(bookUrl: string, input: NewKnowledgeEntry): KnowledgeEntry {
    const now = Date.now();
    return {
      id: newBkId(), bookUrl, type: input.type, title: input.title,
      keywordsJson: input.keywordsJson ?? '[]', content: input.content ?? '',
      scopeStartChapter: input.scopeStartChapter, scopeEndChapter: input.scopeEndChapter,
      priority: input.priority ?? 0, source: BK_SOURCE_USER, confidence: 1,
      evidenceJson: '[]', schemaVersion: 1, createdAt: now, updatedAt: now
    };
  }

  static createEvent(bookUrl: string, input: NewCharacterEvent): CharacterEvent {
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

  static async upsertCharacterProfile(context: Context, profile: CharacterProfile): Promise<void> {
    await BookKnowledgeDao.upsertCharacterProfile(context, profile);
  }

  static async upsertCharacterEvent(context: Context, event: CharacterEvent): Promise<void> {
    await BookKnowledgeDao.upsertCharacterEvent(context, event);
  }

  static async upsertCharacterRelation(context: Context, relation: CharacterRelation): Promise<void> {
    await BookKnowledgeDao.upsertCharacterRelation(context, relation);
  }

  static async upsertKnowledgeEntry(context: Context, entry: KnowledgeEntry): Promise<void> {
    await BookKnowledgeDao.upsertKnowledgeEntry(context, entry);
  }

  static async upsertOutlineNode(context: Context, node: OutlineNode): Promise<void> {
    await BookKnowledgeDao.upsertOutlineNode(context, node);
  }

  // ===== 删除：逐条对齐上游 BookKnowledgeDao.kt:160-173 =====
  // 角色/关系明细/事件/知识是硬删；只有「删角色时连带处理关系」用 status=3 软删
  // （上游 :163 deleteRelationsForCharacter 是 update status=3）。
  // 改判说明：任务书 B.7 写「删角色 status=3」，但上游 BookKnowledgeDao.kt:160
  // 的 deleteCharacterProfile 是 `delete from` 硬删，按用户长期偏好「任务书与上游不符按上游」，
  // 角色硬删；status=3 用在上游真正使用它的关系表，与上游源码一致。

  static async deleteCharacterProfile(context: Context, bookUrl: string, characterId: string): Promise<void> {
    await BookKnowledgeDao.deleteCharacterProfile(context, bookUrl, characterId);
  }

  /** 删单条事件（面板删除按钮用）；上游 DAO 只按角色批量删，本地面板要能删单条。 */
  static async deleteCharacterEvent(context: Context, eventId: string): Promise<void> {
    await BookKnowledgeDao.deleteCharacterEvent(context, eventId);
  }

  static async deleteRelationsForCharacter(context: Context, characterId: string): Promise<void> {
    await BookKnowledgeDao.deleteRelationsForCharacter(context, characterId);
  }

  static async deleteEventsForCharacter(context: Context, bookUrl: string, characterId: string): Promise<void> {
    await BookKnowledgeDao.deleteEventsForCharacter(context, bookUrl, characterId);
  }

  static async deleteCharacterRelation(context: Context, relationId: string): Promise<void> {
    await BookKnowledgeDao.deleteCharacterRelation(context, relationId);
  }

  static async deleteKnowledgeEntry(context: Context, entryId: string): Promise<void> {
    await BookKnowledgeDao.deleteKnowledgeEntry(context, entryId);
  }

  /**
   * 删书连带清五表。上游 DeleteBooksUseCase 会级联删这些内容，
   * 本地 relationalStore 外键 CASCADE 实测不生效，必须显式删，
   * 否则私密书的角色名还留在库里（数据泄漏）。
   */
  static async deleteBookKnowledge(context: Context, bookUrl: string): Promise<void> {
    await BookKnowledgeDao.deleteBookKnowledge(context, bookUrl);
  }
}
