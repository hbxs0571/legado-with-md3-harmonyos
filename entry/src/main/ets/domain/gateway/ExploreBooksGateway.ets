/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/ExploreBooksGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { SearchBook } from '../../data/entities/SearchBook';
import { BookSource } from '../../model/BookSource';

export interface ExploreBooksGateway {
  getBookSource(sourceUrl: string): Promise<BookSource | undefined>;
  exploreBooks(bookSource: BookSource, url: string, page: number, key?: string | undefined): Promise<SearchBook[]>;
  saveSearchBooks(books: SearchBook[]): Promise<void>;
}
