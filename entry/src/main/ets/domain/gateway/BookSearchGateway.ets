/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/BookSearchGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { BookSearchScope } from '../model/BookSearchScope';

import { BookSourcePart } from '../../data/entities/BookSourcePart';
import { SearchBook } from '../../data/entities/SearchBook';
import { BookSource } from '../../model/BookSource';

export interface BookSearchGateway {
  getBookSourceParts(scope: BookSearchScope): Promise<BookSourcePart[]>;
  getBookSource(sourceUrl: string): Promise<BookSource | undefined>;
  saveSearchBooks(books: SearchBook[]): Promise<void>;
}
