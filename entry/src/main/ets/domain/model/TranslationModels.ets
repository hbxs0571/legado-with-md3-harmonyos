/**
 * 由上游 `TranslationModels.kt` 逐条转换（见 tmp/_d_modelgen.py 的转换规则）。
 */

/**
 * A pair of original text and its translation, used for maintaining
 * consistent terminology across multiple translation chunks.
 */
export interface DictPair {
  original: string;
  translation: string;
}

/**
 * A pair of original text and its translation, used for maintaining
 * consistent terminology across multiple translation chunks.
 * /
 * data class DictPair(
 * val original: String,
 * val translation: String
 * )
 * /**
 * Collection of dictionary pairs with metadata.
 */
export interface BookDictionary {
  bookUrl: string;
  pairs?: DictPair[];
  updatedAt?: number;
}

/**
 * A pair of original text and its translation, used for maintaining
 * consistent terminology across multiple translation chunks.
 * /
 * data class DictPair(
 * val original: String,
 * val translation: String
 * )
 * /**
 * Collection of dictionary pairs with metadata.
 * /
 * data class BookDictionary(
 * val bookUrl: String,
 * val pairs: List<DictPair> = emptyList(),
 * val updatedAt: Long = System.currentTimeMillis()
 * )
 * /**
 * A chunk of text for translation, with its index and paragraph mapping.
 */
export interface TextChunk {
  index: number;
  content: string;
  paragraphIndices: number[];
}

/**
 * A pair of original text and its translation, used for maintaining
 * consistent terminology across multiple translation chunks.
 * /
 * data class DictPair(
 * val original: String,
 * val translation: String
 * )
 * /**
 * Collection of dictionary pairs with metadata.
 * /
 * data class BookDictionary(
 * val bookUrl: String,
 * val pairs: List<DictPair> = emptyList(),
 * val updatedAt: Long = System.currentTimeMillis()
 * )
 * /**
 * A chunk of text for translation, with its index and paragraph mapping.
 * /
 * data class TextChunk(
 * val index: Int,
 * val content: String,
 * val paragraphIndices: List<Int>
 * )
 * /**
 * Reasons for retrying a translation request.
 * Used to analyze failures and decide appropriate retry strategies.
 */
export interface RetryReason {
}
