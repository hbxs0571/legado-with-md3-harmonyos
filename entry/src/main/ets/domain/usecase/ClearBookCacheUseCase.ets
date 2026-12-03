/**
 * 由上游 `app/src/main/java/io/legado/app/domain/usecase/ClearBookCacheUseCase.kt`
 * 逐条转换。
 *
 * 上游全文（21 行）：
 * ```
 * class ClearBookCacheUseCase(private val bookCacheCleanupGateway: BookCacheCleanupGateway) {
 *     fun executeAll() { bookCacheCleanupGateway.clearAll() }
 *     suspend fun execute(bookUrl: String): String? {
 *         return if (bookCacheCleanupGateway.clear(bookUrl)) bookUrl else null
 *     }
 *     suspend fun execute(bookUrls: Set<String>): List<String> {
 *         if (bookUrls.isEmpty()) return emptyList()
 *         return bookUrls.mapNotNull { execute(it) }
 *     }
 * }
 * ```
 * 上游两个 `execute` 重载本地拆成 `execute`（单个）与 `executeMany`（批量）——
 * ArkTS 不支持同名重载。批量版本逐个调用单个版本，**保持「失败的不进结果」语义**
 * （上游 `mapNotNull`）。
 */

import { BookCacheCleanupGateway } from '../gateway/BookCacheCleanupGateway';

export class ClearBookCacheUseCase {
  private readonly gateway: BookCacheCleanupGateway;

  constructor(gateway: BookCacheCleanupGateway) {
    this.gateway = gateway;
  }

  executeAll(): void {
    this.gateway.clearAll();
  }

  /** 清一本；返回清掉的 bookUrl，失败返回 undefined（上游 `String?`）。 */
  async execute(bookUrl: string): Promise<string | undefined> {
    const cleared = await this.gateway.clear(bookUrl);
    return cleared ? bookUrl : undefined;
  }

  /** 批量清；只返回真正清掉的那些。 */
  async executeMany(bookUrls: string[]): Promise<string[]> {
    if (bookUrls.length === 0) {
      return [];
    }
    const cleared: string[] = [];
    for (let index = 0; index < bookUrls.length; index++) {
      const result = await this.execute(bookUrls[index]);
      if (result !== undefined) {
        cleared.push(result);
      }
    }
    return cleared;
  }
}
