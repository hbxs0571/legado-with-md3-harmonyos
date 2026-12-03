/**
 * 由上游 `app/src/main/java/io/legado/app/domain/usecase/GetReadingProgressUseCase.kt`
 * 逐条转换。
 *
 * 上游全文（26 行）：
 * ```
 * class GetReadingProgressUseCase(private val readingProgressGateway: ReadingProgressGateway) {
 *     val isConfigured: Boolean get() = readingProgressGateway.isConfigured
 *     /** 云端进度同步可用性变更流；UI 侧状态不得只依赖 [isConfigured] 的一次性快照。 *\/
 *     val isConfiguredFlow: Flow<Boolean> get() = readingProgressGateway.isConfiguredFlow
 *     /** 补齐缺失的云端配置（幂等；已初始化成功时为 no-op）。 *\/
 *     suspend fun ensureConfigured() { readingProgressGateway.ensureConfigured() }
 *     suspend fun execute(name: String, author: String): ReadingProgress? {
 *         return readingProgressGateway.getProgress(name, author)
 *     }
 * }
 * ```
 * `Flow<Boolean>` → `Promise<boolean>`：本地无 Flow，网关一次性取当前值
 * （`ReadingProgressGateway.ets` 的 `isConfiguredFlow` 就是 `Promise<boolean>`）。
 */

import { ReadingProgressGateway } from '../gateway/ReadingProgressGateway';
import { ReadingProgress } from '../model/ReadingProgress';

export class GetReadingProgressUseCase {
  private readonly gateway: ReadingProgressGateway;

  constructor(gateway: ReadingProgressGateway) {
    this.gateway = gateway;
  }

  get isConfigured(): boolean {
    return this.gateway.isConfigured;
  }

  /** 上游 `isConfiguredFlow`：云端进度同步可用性。UI 侧不得只依赖一次性快照。 */
  get isConfiguredFlow(): Promise<boolean> {
    return this.gateway.isConfiguredFlow;
  }

  /** 补齐缺失的云端配置（幂等；已初始化成功时为 no-op）。 */
  async ensureConfigured(): Promise<void> {
    await this.gateway.ensureConfigured();
  }

  async execute(name: string, author: string): Promise<ReadingProgress | undefined> {
    return await this.gateway.getProgress(name, author);
  }
}
