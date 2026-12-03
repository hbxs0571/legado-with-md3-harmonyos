/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/BookKnowledgeGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

// 上游 `BookKnowledgeGateway.kt:5-9` 从 `io.legado.app.data.entities` import 这五个实体，
// 本地落位与之对齐（`data/entities/BookKnowledge.ets`），不走 `domain/model`。
import { BookCharacterEvent, BookCharacterProfile, BookCharacterRelation, BookKnowledgeEntry, BookOutlineNode } from '../../data/entities/BookKnowledge';

export interface BookKnowledgeGateway {
  searchCharacterProfiles(bookUrl: string, query: string, limit?: number | undefined): Promise<BookCharacterProfile[]>;
  getCharacterProfiles(bookUrl: string, limit?: number | undefined): Promise<BookCharacterProfile[]>;
  getCharacterProfile(bookUrl: string, idOrName: string): Promise<BookCharacterProfile | undefined>;
  getCharacterEvents(bookUrl: string, characterId: string | undefined, maxChapterIndex: number | undefined, limit?: number | undefined): Promise<BookCharacterEvent[]>;
  getCharacterRelations(bookUrl: string, characterId: string, limit?: number | undefined): Promise<BookCharacterRelation[]>;
  getBookCharacterRelations(bookUrl: string, limit?: number | undefined): Promise<BookCharacterRelation[]>;
  searchKnowledgeEntries(bookUrl: string, query: string, type: string | undefined, chapterIndex: number | undefined, limit?: number | undefined): Promise<BookKnowledgeEntry[]>;
  getOutlineNodes(bookUrl: string, chapterIndex: number | undefined, nodeType: string | undefined, limit?: number | undefined): Promise<BookOutlineNode[]>;
  upsertCharacterProfile(profile: BookCharacterProfile): Promise<void>;
  upsertCharacterEvent(event: BookCharacterEvent): Promise<void>;
  upsertCharacterRelation(relation: BookCharacterRelation): Promise<void>;
  upsertKnowledgeEntry(entry: BookKnowledgeEntry): Promise<void>;
  upsertOutlineNode(node: BookOutlineNode): Promise<void>;
  deleteCharacterProfile(bookUrl: string, characterId: string, deleteRelations: boolean, deleteEvents: boolean): Promise<void>;
  deleteCharacterRelation(relationId: string): Promise<void>;
  deleteKnowledgeEntry(entryId: string): Promise<void>;
}
