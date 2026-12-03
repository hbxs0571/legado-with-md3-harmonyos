/**
 * 由上游 `app/src/main/java/io/legado/app/domain/usecase/UploadReadingProgressUseCase.kt`
 * 逐条转换。
 *
 * 上游全文（13 行）：
 * ```
 * class UploadReadingProgressUseCase(private val readingProgressGateway: ReadingProgressGateway) {
 *     suspend fun execute(progress: ReadingProgress): Long? {
 *         return readingProgressGateway.uploadProgress(progress)
 *     }
 * }
 * ```
 */

import { ReadingProgressGateway } from '../gateway/ReadingProgressGateway';
import { ReadingProgress } from '../model/ReadingProgress';

export class UploadReadingProgressUseCase {
  private readonly gateway: ReadingProgressGateway;

  constructor(gateway: ReadingProgressGateway) {
    this.gateway = gateway;
  }

  async execute(progress: ReadingProgress): Promise<number | undefined> {
    return await this.gateway.uploadProgress(progress);
  }
}
