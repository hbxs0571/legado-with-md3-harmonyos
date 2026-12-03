/**
 * 由上游 `app/src/main/java/io/legado/app/domain/repository/BookDomainRepository.kt`
 * 逐条转换（7 个方法）。
 *
 * 上游全文：
 * ```
 * interface BookDomainRepository {
 *     suspend fun getCacheableBooks(bookUrls: Set<String>): List<CacheableBook>
 *     suspend fun getDeletableBooks(bookUrls: Set<String>): List<DeletableBook>
 *     suspend fun getBookGroupAssignments(bookUrls: Set<String>): List<BookGroupAssignment>
 *     suspend fun updateBookGroups(assignments: List<BookGroupAssignment>)
 *     suspend fun removeGroupFromBooks(groupId: Long)
 *     suspend fun deleteBooks(bookUrls: Set<String>)
 *     suspend fun deleteChaptersByBook(bookUrl: String)
 * }
 * ```
 *
 * 这是**领域侧的仓储接口**（不是 gateway）：它只被 UseCase 依赖，实现放在
 * `data/BookDomainRepository`。上游同样把它与 gateway 分开放（`domain/repository/`）。
 *
 * `Set<String>` → `string[]`：ArkTS 没有 Set 字面量习惯，调用方本来就是从数组来的；
 * 实现内部按 bookUrl 去重（上游靠 `Set` 天然去重）。
 */

import { BookGroupAssignment } from '../model/BookGroupAssignment';
import { CacheableBook } from '../../data/entities/CacheableBook';
import { DeletableBook } from '../model/DeletableBook';

export interface BookDomainRepository {
  getCacheableBooks(bookUrls: string[]): Promise<CacheableBook[]>;
  getDeletableBooks(bookUrls: string[]): Promise<DeletableBook[]>;
  getBookGroupAssignments(bookUrls: string[]): Promise<BookGroupAssignment[]>;
  updateBookGroups(assignments: BookGroupAssignment[]): Promise<void>;
  removeGroupFromBooks(groupId: number): Promise<void>;
  deleteBooks(bookUrls: string[]): Promise<void>;
  deleteChaptersByBook(bookUrl: string): Promise<void>;
}
