/**
 * 上游 `data/dao/BookKnowledgeDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { BookCharacterEvent } from '../repository/BookKnowledgeRepository';
import { BookCharacterProfile } from '../repository/BookKnowledgeRepository';
import { BookCharacterRelation } from '../repository/BookKnowledgeRepository';
import { BookKnowledgeEntry } from '../repository/BookKnowledgeRepository';
import { BookOutlineNode } from '../repository/BookKnowledgeRepository';

export class BookKnowledgeDao {
  /**
   * 上游 `@Query("select * from book_character_profiles         where bookUrl = :bookUrl           and status != ${BookCharacterProfile.STATUS_DELETED}           and (:query = '' or name like '%' || :query || '%' or aliasesJson like '%' || :query || '%' or summary like '%' || :query || '%')         order by updatedAt desc         limit :limit")`
   * `suspend fun searchCharacterProfiles( bookUrl: String, query: String, limit: Int, ): List<BookCharacterProfile>`
   */
  static async searchCharacterProfiles(context: Context, bookUrl: string, query: string, limit: number): Promise<BookCharacterProfile[]> {
    const sql: string = 'select * from book_character_profiles\n        where bookUrl = ?\n          and status != 3\n          and (? = \'\' or name like \'%\' || ? || \'%\' or aliasesJson like \'%\' || ? || \'%\' or summary like \'%\' || ? || \'%\')\n        order by updatedAt desc\n        limit ?';
    const args: RdbValue[] = [bookUrl, query, query, query, query, limit];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookCharacterProfile[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookKnowledgeDao.readCharacterProfile(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_character_profiles         where bookUrl = :bookUrl           and status != ${BookCharacterProfile.STATUS_DELETED}         order by updatedAt desc         limit :limit")`
   * `suspend fun getCharacterProfiles( bookUrl: String, limit: Int, ): List<BookCharacterProfile>`
   */
  static async getCharacterProfiles(context: Context, bookUrl: string, limit: number): Promise<BookCharacterProfile[]> {
    const sql: string = 'select * from book_character_profiles\n        where bookUrl = ?\n          and status != 3\n        order by updatedAt desc\n        limit ?';
    const args: RdbValue[] = [bookUrl, limit];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookCharacterProfile[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookKnowledgeDao.readCharacterProfile(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_character_profiles         where bookUrl = :bookUrl           and status != ${BookCharacterProfile.STATUS_DELETED}           and (id = :idOrName or name = :idOrName or aliasesJson like '%' || :idOrName || '%')         order by updatedAt desc         limit 1")`
   * `suspend fun getCharacterProfile(bookUrl: String, idOrName: String): BookCharacterProfile?`
   */
  static async getCharacterProfile(context: Context, bookUrl: string, idOrName: string): Promise<BookCharacterProfile | undefined> {
    const sql: string = 'select * from book_character_profiles\n        where bookUrl = ?\n          and status != 3\n          and (id = ? or name = ? or aliasesJson like \'%\' || ? || \'%\')\n        order by updatedAt desc\n        limit 1';
    const args: RdbValue[] = [bookUrl, idOrName, idOrName, idOrName];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return BookKnowledgeDao.readCharacterProfile(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("select * from book_character_events         where bookUrl = :bookUrl           and (:characterId is null or characterId = :characterId)           and (:maxChapterIndex is null or chapterIndex is null or chapterIndex <= :maxChapterIndex)         order by coalesce(chapterIndex, 2147483647), importance desc, updatedAt desc         limit :limit")`
   * `suspend fun getCharacterEvents( bookUrl: String, characterId: String?, maxChapterIndex: Int?, limit: Int, ): List<BookCharacterEvent>`
   */
  static async getCharacterEvents(context: Context, bookUrl: string, characterId: string | undefined, maxChapterIndex: number | undefined, limit: number): Promise<BookCharacterEvent[]> {
    const sql: string = 'select * from book_character_events\n        where bookUrl = ?\n          and (? is null or characterId = ?)\n          and (? is null or chapterIndex is null or chapterIndex <= ?)\n        order by coalesce(chapterIndex, 2147483647), importance desc, updatedAt desc\n        limit ?';
    const args: RdbValue[] = [bookUrl, characterId ?? null, characterId ?? null, maxChapterIndex ?? null, maxChapterIndex ?? null, limit];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookCharacterEvent[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookKnowledgeDao.readCharacterEvent(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_character_relations         where bookUrl = :bookUrl           and status != ${BookCharacterProfile.STATUS_DELETED}           and (fromCharacterId = :characterId or toCharacterId = :characterId)         order by updatedAt desc         limit :limit")`
   * `suspend fun getCharacterRelations( bookUrl: String, characterId: String, limit: Int, ): List<BookCharacterRelation>`
   */
  static async getCharacterRelations(context: Context, bookUrl: string, characterId: string, limit: number): Promise<BookCharacterRelation[]> {
    const sql: string = 'select * from book_character_relations\n        where bookUrl = ?\n          and status != 3\n          and (fromCharacterId = ? or toCharacterId = ?)\n        order by updatedAt desc\n        limit ?';
    const args: RdbValue[] = [bookUrl, characterId, characterId, limit];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookCharacterRelation[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookKnowledgeDao.readCharacterRelation(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_character_relations         where bookUrl = :bookUrl           and status != ${BookCharacterProfile.STATUS_DELETED}         order by updatedAt desc         limit :limit")`
   * `suspend fun getBookCharacterRelations( bookUrl: String, limit: Int, ): List<BookCharacterRelation>`
   */
  static async getBookCharacterRelations(context: Context, bookUrl: string, limit: number): Promise<BookCharacterRelation[]> {
    const sql: string = 'select * from book_character_relations\n        where bookUrl = ?\n          and status != 3\n        order by updatedAt desc\n        limit ?';
    const args: RdbValue[] = [bookUrl, limit];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookCharacterRelation[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookKnowledgeDao.readCharacterRelation(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_knowledge_entries         where bookUrl = :bookUrl           and (:type is null or type = :type)           and (:chapterIndex is null                or (scopeStartChapter is null or scopeStartChapter <= :chapterIndex)                and (scopeEndChapter is null or scopeEndChapter >= :chapterIndex))           and (:query = '' or title like '%' || :query || '%' or keywordsJson like '%' || :query || '%' or content like '%' || :query || '%')         order by priority desc, updatedAt desc         limit :limit")`
   * `suspend fun searchKnowledgeEntries( bookUrl: String, query: String, type: String?, chapterIndex: Int?, limit: Int, ): List<BookKnowledgeEntry>`
   */
  static async searchKnowledgeEntries(context: Context, bookUrl: string, query: string, type: string | undefined, chapterIndex: number | undefined, limit: number): Promise<BookKnowledgeEntry[]> {
    const sql: string = 'select * from book_knowledge_entries\n        where bookUrl = ?\n          and (? is null or type = ?)\n          and (? is null\n               or (scopeStartChapter is null or scopeStartChapter <= ?)\n               and (scopeEndChapter is null or scopeEndChapter >= ?))\n          and (? = \'\' or title like \'%\' || ? || \'%\' or keywordsJson like \'%\' || ? || \'%\' or content like \'%\' || ? || \'%\')\n        order by priority desc, updatedAt desc\n        limit ?';
    const args: RdbValue[] = [bookUrl, type ?? null, type ?? null, chapterIndex ?? null, chapterIndex ?? null, chapterIndex ?? null, query, query, query, query, limit];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookKnowledgeEntry[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookKnowledgeDao.readKnowledgeEntry(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("select * from book_outline_nodes         where bookUrl = :bookUrl           and (:nodeType is null or nodeType = :nodeType)           and (:chapterIndex is null                or (startChapterIndex is null or startChapterIndex <= :chapterIndex)                and (endChapterIndex is null or endChapterIndex >= :chapterIndex))         order by coalesce(startChapterIndex, -1), `order`, updatedAt desc         limit :limit")`
   * `suspend fun getOutlineNodes( bookUrl: String, chapterIndex: Int?, nodeType: String?, limit: Int, ): List<BookOutlineNode>`
   */
  static async getOutlineNodes(context: Context, bookUrl: string, chapterIndex: number | undefined, nodeType: string | undefined, limit: number): Promise<BookOutlineNode[]> {
    const sql: string = 'select * from book_outline_nodes\n        where bookUrl = ?\n          and (? is null or nodeType = ?)\n          and (? is null\n               or (startChapterIndex is null or startChapterIndex <= ?)\n               and (endChapterIndex is null or endChapterIndex >= ?))\n        order by coalesce(startChapterIndex, -1), `order`, updatedAt desc\n        limit ?';
    const args: RdbValue[] = [bookUrl, nodeType ?? null, nodeType ?? null, chapterIndex ?? null, chapterIndex ?? null, chapterIndex ?? null, limit];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BookOutlineNode[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BookKnowledgeDao.readOutlineNode(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("delete from book_character_profiles where bookUrl = :bookUrl and id = :characterId")`
   * `suspend fun deleteCharacterProfile(bookUrl: String, characterId: String)`
   */
  static async deleteCharacterProfile(context: Context, bookUrl: string, characterId: string): Promise<void> {
    const sql: string = 'delete from book_character_profiles where bookUrl = ? and id = ?';
    const args: RdbValue[] = [bookUrl, characterId];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("update book_character_relations set status = ${BookCharacterProfile.STATUS_DELETED} where fromCharacterId = :characterId or toCharacterId = :characterId")`
   * `suspend fun deleteRelationsForCharacter(characterId: String)`
   */
  static async deleteRelationsForCharacter(context: Context, characterId: string): Promise<void> {
    const sql: string = 'update book_character_relations set status = 3 where fromCharacterId = ? or toCharacterId = ?';
    const args: RdbValue[] = [characterId, characterId];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("delete from book_character_events where bookUrl = :bookUrl and characterId = :characterId")`
   * `suspend fun deleteEventsForCharacter(bookUrl: String, characterId: String)`
   */
  static async deleteEventsForCharacter(context: Context, bookUrl: string, characterId: string): Promise<void> {
    const sql: string = 'delete from book_character_events where bookUrl = ? and characterId = ?';
    const args: RdbValue[] = [bookUrl, characterId];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("delete from book_character_relations where id = :relationId")`
   * `suspend fun deleteCharacterRelation(relationId: String)`
   */
  static async deleteCharacterRelation(context: Context, relationId: string): Promise<void> {
    const sql: string = 'delete from book_character_relations where id = ?';
    const args: RdbValue[] = [relationId];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("delete from book_knowledge_entries where id = :entryId")`
   * `suspend fun deleteKnowledgeEntry(entryId: String)`
   */
  static async deleteKnowledgeEntry(context: Context, entryId: string): Promise<void> {
    const sql: string = 'delete from book_knowledge_entries where id = ?';
    const args: RdbValue[] = [entryId];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun upsertCharacterProfile(profile: BookCharacterProfile)`
   */
  static async upsertCharacterProfile(context: Context, profile: BookCharacterProfile): Promise<void> {
    const sql: string = 'insert or replace into `book_character_profiles` (`id`, `bookUrl`, `name`, `aliasesJson`, `avatarUri`, `tagsJson`, `role`, `voiceGender`, `voiceAgeBand`, `personality`, `summary`, `status`, `source`, `confidence`, `schemaVersion`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      profile.id,
      profile.bookUrl,
      profile.name,
      profile.aliasesJson,
      profile.avatarUri ?? null,
      profile.tagsJson,
      profile.role,
      profile.voiceGender,
      profile.voiceAgeBand,
      profile.personality,
      profile.summary,
      profile.status,
      profile.source,
      profile.confidence,
      profile.schemaVersion,
      profile.createdAt,
      profile.updatedAt,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun upsertCharacterEvent(event: BookCharacterEvent)`
   */
  static async upsertCharacterEvent(context: Context, event: BookCharacterEvent): Promise<void> {
    const sql: string = 'insert or replace into `book_character_events` (`id`, `bookUrl`, `characterId`, `chapterIndex`, `chapterTitle`, `eventTimeText`, `content`, `importance`, `sourceTextHash`, `evidenceJson`, `source`, `confidence`, `schemaVersion`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      event.id,
      event.bookUrl,
      event.characterId,
      event.chapterIndex ?? null,
      event.chapterTitle,
      event.eventTimeText,
      event.content,
      event.importance,
      event.sourceTextHash ?? null,
      event.evidenceJson,
      event.source,
      event.confidence,
      event.schemaVersion,
      event.createdAt,
      event.updatedAt,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun upsertCharacterRelation(relation: BookCharacterRelation)`
   */
  static async upsertCharacterRelation(context: Context, relation: BookCharacterRelation): Promise<void> {
    const sql: string = 'insert or replace into `book_character_relations` (`id`, `bookUrl`, `fromCharacterId`, `toCharacterId`, `relationType`, `summary`, `attitude`, `evidenceJson`, `chapterIndex`, `status`, `source`, `confidence`, `schemaVersion`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      relation.id,
      relation.bookUrl,
      relation.fromCharacterId,
      relation.toCharacterId,
      relation.relationType,
      relation.summary,
      relation.attitude,
      relation.evidenceJson,
      relation.chapterIndex ?? null,
      relation.status,
      relation.source,
      relation.confidence,
      relation.schemaVersion,
      relation.createdAt,
      relation.updatedAt,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun upsertKnowledgeEntry(entry: BookKnowledgeEntry)`
   */
  static async upsertKnowledgeEntry(context: Context, entry: BookKnowledgeEntry): Promise<void> {
    const sql: string = 'insert or replace into `book_knowledge_entries` (`id`, `bookUrl`, `type`, `title`, `keywordsJson`, `content`, `scopeStartChapter`, `scopeEndChapter`, `priority`, `source`, `confidence`, `evidenceJson`, `schemaVersion`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      entry.id,
      entry.bookUrl,
      entry.type,
      entry.title,
      entry.keywordsJson,
      entry.content,
      entry.scopeStartChapter ?? null,
      entry.scopeEndChapter ?? null,
      entry.priority,
      entry.source,
      entry.confidence,
      entry.evidenceJson,
      entry.schemaVersion,
      entry.createdAt,
      entry.updatedAt,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun upsertOutlineNode(node: BookOutlineNode)`
   */
  static async upsertOutlineNode(context: Context, node: BookOutlineNode): Promise<void> {
    const sql: string = 'insert or replace into `book_outline_nodes` (`id`, `bookUrl`, `parentId`, `nodeType`, `title`, `summary`, `startChapterIndex`, `endChapterIndex`, `order`, `source`, `confidence`, `schemaVersion`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      node.id,
      node.bookUrl,
      node.parentId ?? null,
      node.nodeType,
      node.title,
      node.summary,
      node.startChapterIndex ?? null,
      node.endChapterIndex ?? null,
      node.order,
      node.source,
      node.confidence,
      node.schemaVersion,
      node.createdAt,
      node.updatedAt,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 关系唯一性预检：上游 unique 索引是 (bookUrl, fromCharacterId, toCharacterId)，不含 relationType。
   * 上游没有对应 DAO 方法（Room 靠索引冲突兜底），本地在插入前先查一次给用户可读提示。
   */
  static async hasRelation(context: Context, bookUrl: string, fromId: string,
    toId: string): Promise<boolean> {
    const sql: string = 'select count(*) as cnt from book_character_relations where bookUrl = ? ' +
      'and fromCharacterId = ? and toCharacterId = ?';
    const args: RdbValue[] = [bookUrl, fromId, toId];
    const rows = await RdbQuery.queryRows(context, sql, args);
    if (rows.length === 0) {
      return false;
    }
    const value = rows[0]['cnt'];
    return typeof value === 'number' && value > 0;
  }

  /**
   * 删单条事件（本地面板删除按钮用）。
   * 上游 DAO 只按角色批量删（`deleteEventsForCharacter`），单条删除是本地扩展。
   */
  static async deleteCharacterEvent(context: Context, eventId: string): Promise<void> {
    const sql: string = 'delete from book_character_events where id = ?';
    const args: RdbValue[] = [eventId];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 删书连带清五表。
   *
   * 上游 DeleteBooksUseCase 依赖外键级联，本地 relationalStore 的外键 CASCADE 实测不生效，
   * 必须显式逐表删——否则私密书的角色名会留在库里（数据泄漏）。
   * 上游没有对应 DAO 方法，属本地扩展。
   */
  static async deleteBookKnowledge(context: Context, bookUrl: string): Promise<void> {
    const tables: string[] = [
      'book_character_profiles', 'book_character_events', 'book_character_relations',
      'book_knowledge_entries', 'book_outline_nodes'
    ];
    await RdbQuery.inTransaction(context, async () => {
      for (let i = 0; i < tables.length; i++) {
        const sql: string = 'delete from ' + tables[i] + ' where bookUrl = ?';
        const args: RdbValue[] = [bookUrl];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  private static readCharacterEvent(resultSet: relationalStore.ResultSet): BookCharacterEvent {
    return {
      id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id')),
      bookUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookUrl')),
      characterId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'characterId')),
      chapterIndex: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'chapterIndex')),
      chapterTitle: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'chapterTitle')),
      eventTimeText: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'eventTimeText')),
      content: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'content')),
      importance: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'importance')),
      sourceTextHash: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'sourceTextHash')),
      evidenceJson: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'evidenceJson')),
      source: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'source')),
      confidence: RdbCodec.real(resultSet, RdbCodec.column(resultSet, 'confidence')),
      schemaVersion: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'schemaVersion')),
      createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt')),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt')),
    };
  }
  private static readCharacterProfile(resultSet: relationalStore.ResultSet): BookCharacterProfile {
    return {
      id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id')),
      bookUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookUrl')),
      name: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name')),
      aliasesJson: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'aliasesJson')),
      avatarUri: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'avatarUri')),
      tagsJson: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'tagsJson')),
      role: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'role')),
      voiceGender: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'voiceGender')),
      voiceAgeBand: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'voiceAgeBand')),
      personality: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'personality')),
      summary: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'summary')),
      status: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'status')),
      source: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'source')),
      confidence: RdbCodec.real(resultSet, RdbCodec.column(resultSet, 'confidence')),
      schemaVersion: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'schemaVersion')),
      createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt')),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt')),
    };
  }
  private static readCharacterRelation(resultSet: relationalStore.ResultSet): BookCharacterRelation {
    return {
      id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id')),
      bookUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookUrl')),
      fromCharacterId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'fromCharacterId')),
      toCharacterId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'toCharacterId')),
      relationType: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'relationType')),
      summary: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'summary')),
      attitude: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'attitude')),
      evidenceJson: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'evidenceJson')),
      chapterIndex: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'chapterIndex')),
      status: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'status')),
      source: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'source')),
      confidence: RdbCodec.real(resultSet, RdbCodec.column(resultSet, 'confidence')),
      schemaVersion: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'schemaVersion')),
      createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt')),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt')),
    };
  }
  private static readKnowledgeEntry(resultSet: relationalStore.ResultSet): BookKnowledgeEntry {
    return {
      id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id')),
      bookUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookUrl')),
      type: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'type')),
      title: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'title')),
      keywordsJson: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'keywordsJson')),
      content: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'content')),
      scopeStartChapter: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'scopeStartChapter')),
      scopeEndChapter: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'scopeEndChapter')),
      priority: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'priority')),
      source: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'source')),
      confidence: RdbCodec.real(resultSet, RdbCodec.column(resultSet, 'confidence')),
      evidenceJson: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'evidenceJson')),
      schemaVersion: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'schemaVersion')),
      createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt')),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt')),
    };
  }
  private static readOutlineNode(resultSet: relationalStore.ResultSet): BookOutlineNode {
    return {
      id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id')),
      bookUrl: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'bookUrl')),
      parentId: RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, 'parentId')),
      nodeType: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'nodeType')),
      title: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'title')),
      summary: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'summary')),
      startChapterIndex: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'startChapterIndex')),
      endChapterIndex: RdbCodec.optionalInteger(resultSet, RdbCodec.column(resultSet, 'endChapterIndex')),
      order: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'order')),
      source: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'source')),
      confidence: RdbCodec.real(resultSet, RdbCodec.column(resultSet, 'confidence')),
      schemaVersion: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'schemaVersion')),
      createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt')),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt')),
    };
  }
}
