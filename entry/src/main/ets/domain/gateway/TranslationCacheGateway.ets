/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/TranslationCacheGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { TranslationCache } from '../model/TranslationCache';

import { Book, BookChapter } from '../../model/Book';

export interface TranslationCacheGateway {
  getCacheFile(book: Book, bookChapter: BookChapter, targetLanguage: string): string;
  readTranslation(book: Book, bookChapter: BookChapter, targetLanguage: string): Promise<string | undefined>;
  writeTranslation(book: Book, bookChapter: BookChapter, targetLanguage: string, content: string): Promise<void>;
  deleteTranslation(book: Book, bookChapter: BookChapter, targetLanguage: string): Promise<void>;
  deleteTranslationForBook(book: Book, targetLanguage: string): Promise<void>;
  deleteAllTranslation(): Promise<void>;
  getTranslationCacheSize(): number;
  computeContentHash(content: string): string;
  computeCacheKey(bookUrl: string, chapterIndex: number, chunkIndex: number, targetLanguage: string): string;
  getCachedChunks(book: Book, bookChapter: BookChapter, targetLanguage: string, contentHash: string): Promise<TranslationCache[]>;
  getCachedChunk(book: Book, bookChapter: BookChapter, targetLanguage: string, chunkIndex: number): Promise<TranslationCache | undefined>;
  saveChunk(book: Book, bookChapter: BookChapter, targetLanguage: string, chunkIndex: number, originalChunkContent: string, originalContentHash: string, provider: string, status: number, translatedContent: string | undefined, errorMessage: string | undefined): Promise<void>;
  clearChunkCacheForChapter(book: Book, bookChapter: BookChapter, targetLanguage: string): Promise<void>;
  clearChunkCacheForBook(book: Book, targetLanguage: string): Promise<void>;
  clearAllChunkCache(): Promise<void>;
}
