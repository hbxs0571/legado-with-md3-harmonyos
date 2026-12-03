/**
 * 由上游 `app/src/main/java/io/legado/app/data/entities/BookKnowledge.kt`（193 行）逐条转换。
 *
 * 落位对齐上游：上游这五个实体是 Room `@Entity`，定义在 `data/entities/`，
 * `data/dao/BookKnowledgeDao.kt:7-11` 与 `domain/gateway/BookKnowledgeGateway.kt:5-9`
 * 都从 `io.legado.app.data.entities` import。本地此前把实体写在 `data/BookKnowledgeRepository.ets`
 * 里、又在 `domain/model/BookKnowledge.ets` 另立一套，两处都与上游落位不符，这里统一到正确位置。
 *
 * 转换约定：
 * - `data class` → `export interface`，字段名与顺序照抄；
 * - Kotlin 默认值在这里不体现（interface 无默认值），由 `BookKnowledgeRepository.create*`
 *   工厂按上游默认值填充，与本地既有做法一致；
 * - `String?` → `| undefined`；`Float` → `number`；`Long` → `number`；
 * - `companion object` 的常量导出为同前缀的大写常量（上游 `BookCharacterProfile.STATUS_ACTIVE`
 *   → 本地 `BK_STATUS_ACTIVE`，与本地既有命名一致，避免 ArkTS 不支持类静态成员挂 interface）。
 */

// ===== BookCharacterProfile.companion object =====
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

export const BK_ALL_ROLES: string[] = [
  BK_ROLE_MALE_LEAD, BK_ROLE_FEMALE_LEAD, BK_ROLE_MALE_SUPPORTING, BK_ROLE_FEMALE_SUPPORTING
];

export const BK_VOICE_GENDER_MALE: string = 'male';
export const BK_VOICE_GENDER_FEMALE: string = 'female';
export const BK_VOICE_GENDER_UNKNOWN: string = 'unknown';

export const BK_ALL_VOICE_GENDERS: string[] = [
  BK_VOICE_GENDER_MALE, BK_VOICE_GENDER_FEMALE, BK_VOICE_GENDER_UNKNOWN
];

export const BK_VOICE_AGE_CHILD: string = 'child';
export const BK_VOICE_AGE_TEEN: string = 'teen';
export const BK_VOICE_AGE_YOUNG_ADULT: string = 'young_adult';
export const BK_VOICE_AGE_ADULT: string = 'adult';
export const BK_VOICE_AGE_ELDERLY: string = 'elderly';
export const BK_VOICE_AGE_UNKNOWN: string = 'unknown';

export const BK_ALL_VOICE_AGE_BANDS: string[] = [
  BK_VOICE_AGE_CHILD, BK_VOICE_AGE_TEEN, BK_VOICE_AGE_YOUNG_ADULT,
  BK_VOICE_AGE_ADULT, BK_VOICE_AGE_ELDERLY, BK_VOICE_AGE_UNKNOWN
];

// ===== BookKnowledgeEntry.companion object =====
export const BK_TYPE_WORLD_RULE: string = 'world_rule';
export const BK_TYPE_LOCATION: string = 'location';
export const BK_TYPE_FACTION: string = 'faction';
export const BK_TYPE_OBJECT: string = 'object';
export const BK_TYPE_TERMINOLOGY: string = 'terminology';
export const BK_TYPE_TIMELINE: string = 'timeline';
export const BK_TYPE_STYLE: string = 'style';
export const BK_TYPE_THEME: string = 'theme';

// ===== BookOutlineNode.companion object =====
export const BK_OUTLINE_TYPE_BOOK: string = 'book';
export const BK_OUTLINE_TYPE_VOLUME: string = 'volume';
export const BK_OUTLINE_TYPE_ARC: string = 'arc';
export const BK_OUTLINE_TYPE_CHAPTER: string = 'chapter';
export const BK_OUTLINE_TYPE_SCENE: string = 'scene';

/** 上游角色筛选顺序：全部 / 男配 / 女配 / 男主 / 女主。 */
export const BK_ROLE_FILTERS: string[] = [
  '', BK_ROLE_MALE_SUPPORTING, BK_ROLE_FEMALE_SUPPORTING, BK_ROLE_MALE_LEAD, BK_ROLE_FEMALE_LEAD
];

/** 表 `book_character_profiles`。索引：`(bookUrl, name)` 唯一、`(bookUrl, updatedAt)`。 */
export interface BookCharacterProfile {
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

/** 表 `book_character_events`。索引：`(bookUrl, characterId, chapterIndex)`、`(bookUrl, chapterIndex)`。 */
export interface BookCharacterEvent {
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

/** 表 `book_character_relations`。索引：`(bookUrl, fromCharacterId, toCharacterId)` 唯一、两侧各一条。 */
export interface BookCharacterRelation {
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

/** 表 `book_knowledge_entries`。索引：`(bookUrl, type, priority)`、`(bookUrl, title)`。 */
export interface BookKnowledgeEntry {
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

/**
 * 表 `book_outline_nodes`。索引：`(bookUrl, nodeType, startChapterIndex, endChapterIndex)`、
 * `(bookUrl, parentId, order)`。
 */
export interface BookOutlineNode {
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
