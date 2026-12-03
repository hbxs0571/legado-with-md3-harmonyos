/**
 * `BookKnowledgeGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/domain/gateway/BookKnowledgeGateway.kt`。
 *
 * 上游由 `BookKnowledgeRepository` 实现，16 个方法与本地 `data/BookKnowledgeRepository.ets`
 * 逐个同名。两处形状差异，都在这里抹平：
 *
 * 1. **Context**：本地仓储方法首参是 `Context`，接口照上游不带，这里统一传 `appContext()`。
 * 2. **`limit` 的默认值**：上游接口给每个查询写了 Kotlin 默认参数
 *    （`searchCharacterProfiles` 8、`getCharacterProfiles` 30、`getCharacterEvents` 20、
 *    `getCharacterRelations` 20、`getBookCharacterRelations` 120、
 *    `searchKnowledgeEntries` 12、`getOutlineNodes` 20），ArkTS 接口不能带默认值，
 *    所以默认值落在这里的 `DEFAULT_*_LIMIT` 常量上，调用方不传时用它们补齐。
 * 3. **`deleteCharacterProfile`**：上游接口带 `deleteRelations` / `deleteEvents` 两个开关，
 *    上游实现是删完主行后按开关再调 `dao.deleteRelationsForCharacter` /
 *    `dao.deleteEventsForCharacter`；本地仓储只有一个无开关的删除方法，
 *    两个连带删除方法在仓储里都公开，所以这里按开关分两次调。
 */
import {
  BookCharacterEvent,
  BookCharacterProfile,
  BookCharacterRelation,
  BookKnowledgeEntry,
  BookOutlineNode
} from '../../data/entities/BookKnowledge';
import { BookKnowledgeGateway } from '../../domain/gateway/BookKnowledgeGateway';
import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';

/** 上游 `BookKnowledgeGateway.kt` 各查询的 Kotlin 默认 limit。 */
const DEFAULT_SEARCH_CHARACTER_LIMIT: number = 8;
const DEFAULT_CHARACTER_LIST_LIMIT: number = 30;
const DEFAULT_CHARACTER_EVENT_LIMIT: number = 20;
const DEFAULT_CHARACTER_RELATION_LIMIT: number = 20;
const DEFAULT_BOOK_RELATION_LIMIT: number = 120;
const DEFAULT_KNOWLEDGE_LIMIT: number = 12;
const DEFAULT_OUTLINE_LIMIT: number = 20;

export class BookKnowledgeGatewayImpl implements BookKnowledgeGateway {
  async searchCharacterProfiles(bookUrl: string, query: string,
    limit?: number | undefined): Promise<BookCharacterProfile[]> {
    return await appContainer().bookKnowledge.searchCharacterProfiles(
      appContext(), bookUrl, query,
      limit === undefined ? DEFAULT_SEARCH_CHARACTER_LIMIT : limit);
  }

  async getCharacterProfiles(bookUrl: string,
    limit?: number | undefined): Promise<BookCharacterProfile[]> {
    return await appContainer().bookKnowledge.getCharacterProfiles(
      appContext(), bookUrl, limit === undefined ? DEFAULT_CHARACTER_LIST_LIMIT : limit);
  }

  async getCharacterProfile(bookUrl: string,
    idOrName: string): Promise<BookCharacterProfile | undefined> {
    return await appContainer().bookKnowledge.getCharacterProfile(appContext(), bookUrl, idOrName);
  }

  async getCharacterEvents(bookUrl: string, characterId: string | undefined,
    maxChapterIndex: number | undefined,
    limit?: number | undefined): Promise<BookCharacterEvent[]> {
    return await appContainer().bookKnowledge.getCharacterEvents(
      appContext(), bookUrl, characterId, maxChapterIndex,
      limit === undefined ? DEFAULT_CHARACTER_EVENT_LIMIT : limit);
  }

  async getCharacterRelations(bookUrl: string, characterId: string,
    limit?: number | undefined): Promise<BookCharacterRelation[]> {
    return await appContainer().bookKnowledge.getCharacterRelations(
      appContext(), bookUrl, characterId,
      limit === undefined ? DEFAULT_CHARACTER_RELATION_LIMIT : limit);
  }

  async getBookCharacterRelations(bookUrl: string,
    limit?: number | undefined): Promise<BookCharacterRelation[]> {
    return await appContainer().bookKnowledge.getBookCharacterRelations(
      appContext(), bookUrl, limit === undefined ? DEFAULT_BOOK_RELATION_LIMIT : limit);
  }

  async searchKnowledgeEntries(bookUrl: string, query: string, type: string | undefined,
    chapterIndex: number | undefined,
    limit?: number | undefined): Promise<BookKnowledgeEntry[]> {
    return await appContainer().bookKnowledge.searchKnowledgeEntries(
      appContext(), bookUrl, query, type, chapterIndex,
      limit === undefined ? DEFAULT_KNOWLEDGE_LIMIT : limit);
  }

  async getOutlineNodes(bookUrl: string, chapterIndex: number | undefined,
    nodeType: string | undefined,
    limit?: number | undefined): Promise<BookOutlineNode[]> {
    return await appContainer().bookKnowledge.getOutlineNodes(
      appContext(), bookUrl, chapterIndex, nodeType,
      limit === undefined ? DEFAULT_OUTLINE_LIMIT : limit);
  }

  async upsertCharacterProfile(profile: BookCharacterProfile): Promise<void> {
    await appContainer().bookKnowledge.upsertCharacterProfile(appContext(), profile);
  }

  async upsertCharacterEvent(event: BookCharacterEvent): Promise<void> {
    await appContainer().bookKnowledge.upsertCharacterEvent(appContext(), event);
  }

  async upsertCharacterRelation(relation: BookCharacterRelation): Promise<void> {
    await appContainer().bookKnowledge.upsertCharacterRelation(appContext(), relation);
  }

  async upsertKnowledgeEntry(entry: BookKnowledgeEntry): Promise<void> {
    await appContainer().bookKnowledge.upsertKnowledgeEntry(appContext(), entry);
  }

  async upsertOutlineNode(node: BookOutlineNode): Promise<void> {
    await appContainer().bookKnowledge.upsertOutlineNode(appContext(), node);
  }

  async deleteCharacterProfile(bookUrl: string, characterId: string,
    deleteRelations: boolean, deleteEvents: boolean): Promise<void> {
    const repo = appContainer().bookKnowledge;
    await repo.deleteCharacterProfile(appContext(), bookUrl, characterId);
    if (deleteRelations) {
      await repo.deleteRelationsForCharacter(appContext(), characterId);
    }
    if (deleteEvents) {
      await repo.deleteEventsForCharacter(appContext(), bookUrl, characterId);
    }
  }

  async deleteCharacterRelation(relationId: string): Promise<void> {
    await appContainer().bookKnowledge.deleteCharacterRelation(appContext(), relationId);
  }

  async deleteKnowledgeEntry(entryId: string): Promise<void> {
    await appContainer().bookKnowledge.deleteKnowledgeEntry(appContext(), entryId);
  }
}
