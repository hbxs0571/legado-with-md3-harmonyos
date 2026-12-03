/**
 * 由上游 `app/src/main/java/io/legado/app/domain/usecase/UpdateBooksGroupUseCase.kt`
 * 逐条转换。
 *
 * 上游全文（25 行）：
 * ```
 * class UpdateBooksGroupUseCase(private val bookRepository: BookDomainRepository) {
 *     suspend fun replaceGroup(bookUrls: Set<String>, groupId: Long) {
 *         updateGroups(bookUrls) { groupId }
 *     }
 *
 *     suspend fun updateGroups(bookUrls: Set<String>, transform: (Long) -> Long) {
 *         if (bookUrls.isEmpty()) return
 *         val updateGroups = bookRepository.getBookGroupAssignments(bookUrls).mapNotNull { book ->
 *             val targetGroup = transform(book.group)
 *             if (targetGroup == book.group) null else book.copy(group = targetGroup)
 *         }
 *         bookRepository.updateBookGroups(updateGroups)
 *     }
 * }
 * ```
 * `(Long) -> Long` → `(group: number) => number`；`mapNotNull` 的「没变就丢掉」
 * 语义照抄（否则 `updateBookGroups` 会把整批书都写一遍）。
 */

import { BookDomainRepository } from '../repository/BookDomainRepository';
import { BookGroupAssignment } from '../model/BookGroupAssignment';

export class UpdateBooksGroupUseCase {
  private readonly bookRepository: BookDomainRepository;

  constructor(bookRepository: BookDomainRepository) {
    this.bookRepository = bookRepository;
  }

  /** 上游 `replaceGroup(bookUrls, groupId)`：整批替换成同一个分组。 */
  async replaceGroup(bookUrls: string[], groupId: number): Promise<void> {
    await this.updateGroups(bookUrls, (): number => groupId);
  }

  /** 上游 `updateGroups(bookUrls, transform)`：逐本换算目标分组，没变的丢掉。 */
  async updateGroups(bookUrls: string[], transform: (group: number) => number): Promise<void> {
    if (bookUrls.length === 0) {
      return;
    }
    const assignments = await this.bookRepository.getBookGroupAssignments(bookUrls);
    const changed: BookGroupAssignment[] = [];
    for (let index = 0; index < assignments.length; index++) {
      const assignment = assignments[index];
      const targetGroup = transform(assignment.group);
      if (targetGroup !== assignment.group) {
        changed.push({ bookUrl: assignment.bookUrl, group: targetGroup });
      }
    }
    await this.bookRepository.updateBookGroups(changed);
  }
}
