/**
 * 由上游 `app/src/main/java/io/legado/app/domain/usecase/RemoveBookGroupAssignmentUseCase.kt`
 * 逐条转换。
 *
 * 上游全文（12 行）：
 * ```
 * class RemoveBookGroupAssignmentUseCase(private val bookRepository: BookDomainRepository) {
 *     suspend fun execute(groupId: Long) {
 *         bookRepository.removeGroupFromBooks(groupId)
 *     }
 * }
 * ```
 */

import { BookDomainRepository } from '../repository/BookDomainRepository';

export class RemoveBookGroupAssignmentUseCase {
  private readonly bookRepository: BookDomainRepository;

  constructor(bookRepository: BookDomainRepository) {
    this.bookRepository = bookRepository;
  }

  async execute(groupId: number): Promise<void> {
    await this.bookRepository.removeGroupFromBooks(groupId);
  }
}
