/**
 * 由上游 `app/src/main/java/io/legado/app/domain/usecase/CacheBookChaptersUseCase.kt`
 * 逐条转换。
 *
 * 上游全文（36 行）：
 * ```
 * class CacheBookChaptersUseCase(private val bookCacheDownloadGateway: BookCacheDownloadGateway) {
 *     suspend fun execute(bookUrl: String, chapterIndices: Iterable<Int>): Int {
 *         val indices = chapterIndices.distinct()
 *         if (indices.isEmpty()) return 0
 *         bookCacheDownloadGateway.start(CacheDownloadRequest(
 *             bookUrl = bookUrl,
 *             selection = ChapterSelection.Indices(indices.toSet()),
 *             source = CacheDownloadSource.Manual,
 *         ))
 *         return indices.size
 *     }
 *
 *     suspend fun executeRange(bookUrl: String, startIndex: Int, endIndex: Int): Int {
 *         if (endIndex < startIndex) return 0
 *         bookCacheDownloadGateway.start(CacheDownloadRequest(
 *             bookUrl = bookUrl,
 *             selection = ChapterSelection.Range(startIndex, endIndex),
 *             source = CacheDownloadSource.Manual,
 *         ))
 *         return endIndex - startIndex + 1
 *     }
 * }
 * ```
 * `Iterable<Int>` → `number[]`；`distinct()` 保留首次出现顺序（本地手写去重，
 * 与 Kotlin 的 `distinct()` 同语义）。
 */

import { BookCacheDownloadGateway } from '../gateway/BookCacheDownloadGateway';
import {
  cacheDownloadRequest,
  CACHE_DOWNLOAD_SOURCE_MANUAL,
  chapterSelectionIndices,
  chapterSelectionRange,
} from '../../model/cache/CacheDownloadModels';

export class CacheBookChaptersUseCase {
  private readonly gateway: BookCacheDownloadGateway;

  constructor(gateway: BookCacheDownloadGateway) {
    this.gateway = gateway;
  }

  /** 缓存指定的若干章；返回真正下发的章数（去重后）。 */
  async execute(bookUrl: string, chapterIndices: number[]): Promise<number> {
    const indices: number[] = [];
    for (let index = 0; index < chapterIndices.length; index++) {
      const chapterIndex = chapterIndices[index];
      if (indices.indexOf(chapterIndex) < 0) {
        indices.push(chapterIndex);
      }
    }
    if (indices.length === 0) {
      return 0;
    }
    this.gateway.start(cacheDownloadRequest(bookUrl,
      chapterSelectionIndices(indices), CACHE_DOWNLOAD_SOURCE_MANUAL));
    return indices.length;
  }

  /** 缓存区间；返回区间长度（含两端）。 */
  async executeRange(bookUrl: string, startIndex: number, endIndex: number): Promise<number> {
    if (endIndex < startIndex) {
      return 0;
    }
    this.gateway.start(cacheDownloadRequest(bookUrl,
      chapterSelectionRange(startIndex, endIndex), CACHE_DOWNLOAD_SOURCE_MANUAL));
    return endIndex - startIndex + 1;
  }
}
