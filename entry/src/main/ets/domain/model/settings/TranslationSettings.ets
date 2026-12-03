/**
 * 由上游 `TranslationSettings.kt` 逐条转换（见 tmp/_d_modelgen.py 的转换规则）。
 */

export interface TranslationSettings {
  provider?: string;
  targetLanguage?: string;
  maxCharsPerChunk?: number;
  concurrentChunks?: number;
  retryCount?: number;
}
