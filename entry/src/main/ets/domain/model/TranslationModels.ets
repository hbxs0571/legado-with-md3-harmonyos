/**
 * 由上游 `TranslationModels.kt` 逐条转换（见 tmp/_d_modelgen.py 的转换规则）。
 */

/**
 * A pair of original text and its translation, used for maintaining
 * consistent terminology across multiple translation chunks.
 *
 * 上游 `TranslationModels.kt:9-13`。
 */
export interface DictPair {
  original: string;
  translation: string;
}

/**
 * Collection of dictionary pairs with metadata.
 *
 * 上游 `TranslationModels.kt:18-22`。
 */
export interface BookDictionary {
  bookUrl: string;
  pairs?: DictPair[];
  updatedAt?: number;
}

/**
 * A chunk of text for translation, with its index and paragraph mapping.
 *
 * 上游 `TranslationModels.kt:27-31`。
 *
 * 本地只在 `model/AiReadTextModels.ets` 保留一份定义（`ContentChunker` 就在那里落地），
 * 这里再导出，避免两份同形接口在 ArkTS 里互不兼容。
 */
export { TextChunk } from '../../model/AiReadTextModels';

/**
 * Reasons for retrying a translation request.
 * Used to analyze failures and decide appropriate retry strategies.
 *
 * 上游 `TranslationModels.kt:36-64`。
 */
export enum RetryReason {
  /** Network connectivity issues */
  NetworkError = 'NETWORK_ERROR',
  /** API returned rate limit error (429) */
  RateLimit = 'RATE_LIMIT',
  /** API returned server error (5xx) */
  ServerError = 'SERVER_ERROR',
  /** API returned authentication/permission error (401, 403) */
  AuthError = 'AUTH_ERROR',
  /** Request timeout */
  Timeout = 'TIMEOUT',
  /** API returned empty response */
  EmptyResponse = 'EMPTY_RESPONSE',
  /** Malformed response that couldn't be parsed */
  ParseError = 'PARSE_ERROR',
  /** Unknown error that might be transient */
  Unknown = 'UNKNOWN',
  /** No retry needed, permanent failure */
  PermanentFailure = 'PERMANENT_FAILURE'
}
