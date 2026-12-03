/**
 * 由上游 `TranslationCache.kt` 逐条转换（见 tmp/_d_modelgen.py 的转换规则）。
 */

/**
 * Chunk-level translation cache record stored in .chunks.jsonl files.
 * File path already contains bookUrl/chapterIndex/targetLanguage — chunkIndex is the key.
 */
export interface TranslationCache {
  chunkIndex: number;
  originalChunkContent: string;
  translatedChunkContent: string | undefined;
  status?: number;
  errorMessage?: string | undefined;
  originalContentHash: string;
  provider?: string;
}
