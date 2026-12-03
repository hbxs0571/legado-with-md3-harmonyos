/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/DictionaryGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { BookDictionary, DictPair } from '../model/TranslationModels';

import { Book } from '../../model/Book';

export interface DictionaryGateway {
  getBookDictionaries(book: Book): BookDictionary;
  mergeDiscoveredPairs(book: Book, newPairs: DictPair[]): BookDictionary;
  clearBookDictionary(book: Book): void;
}
