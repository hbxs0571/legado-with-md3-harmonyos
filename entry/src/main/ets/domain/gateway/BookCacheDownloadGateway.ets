/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/BookCacheDownloadGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 *
 * 上游四个 `start` 是**同名重载**（`CacheDownloadRequest` / `List<CacheDownloadRequest>` /
 * `(bookUrl, List<Int>)` / `(bookUrl, startIndex, endIndex)`），ArkTS 不支持同名多签名，
 * 因此按参数形状拆成三个方法名：
 * - `start(request)` 与 `start(requests)` 合并为 `start(request: CacheDownloadRequest | CacheDownloadRequest[])`，
 *   两者都是「直接给请求对象」，靠入参是否为数组区分，语义不变；
 * - `(bookUrl, chapterIndices)` → `startChapters`；
 * - `(bookUrl, startIndex, endIndex)` → `startRange`。
 * 实现侧三者都落到同一套入队逻辑，行为与上游一致。
 */

import { CacheDownloadRequest } from '../../model/cache/CacheDownloadModels';

export interface BookCacheDownloadGateway {
  /** 上游 `start(request)` 与 `start(requests)`。 */
  start(request: CacheDownloadRequest | CacheDownloadRequest[]): Promise<void>;
  /** 上游 `start(bookUrl, chapterIndices)`。 */
  startChapters(bookUrl: string, chapterIndices: number[]): Promise<void>;
  /** 上游 `start(bookUrl, startIndex, endIndex)`。 */
  startRange(bookUrl: string, startIndex: number, endIndex: number): Promise<void>;
}
