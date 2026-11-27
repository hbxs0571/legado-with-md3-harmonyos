/**
 * AI 请求的重试与多 key 轮换，逐条对齐上游
 * `app/src/main/java/io/legado/app/data/repository/ai/AiRetryUtils.kt`。
 *
 * 两件事：① 一个 apiKey 里可以用逗号塞多个 key，失败时换下一个；
 * ② 可重试的失败按指数退避重试，退避带抖动，避免同一时刻一堆请求一起重试。
 */

import { AiHttpException } from '../model/AiGeneration';

/** 上游 `retryableStatusCodes = setOf(429, 502, 503)`：限流与网关临时故障才值得重试。 */
const RETRYABLE_STATUS_CODES: number[] = [429, 502, 503];

/** 上游 `baseDelayMs = 1000`。 */
const BASE_DELAY_MS: number = 1000;

/** 上游 `maxDelayMs = 30000`。 */
const MAX_DELAY_MS: number = 30000;

/** 上游 `KeyRotator`：按逗号切分多个 key，轮流用。 */
export class AiKeyRotator {
  private readonly keys: string[];
  private index: number = 0;

  constructor(rawKey: string) {
    const parts = rawKey.split(',');
    const trimmed: string[] = [];
    for (let cursor = 0; cursor < parts.length; cursor++) {
      const part = parts[cursor];
      if (part !== undefined) {
        const value = part.trim();
        if (value.length > 0) {
          trimmed.push(value);
        }
      }
    }
    this.keys = trimmed;
  }

  /** 上游 `currentKey`：没有 key 时返回空串（调用方按「配置不完整」报错）。 */
  currentKey(): string {
    if (this.keys.length === 0) {
      return '';
    }
    return this.keys[this.index % this.keys.length] ?? '';
  }

  /** 上游 `hasMultipleKeys`。 */
  hasMultipleKeys(): boolean {
    return this.keys.length > 1;
  }

  /** 上游 `rotate()`：只有多 key 时才前进，单 key 转了也没意义。 */
  rotate(): void {
    if (this.keys.length > 1) {
      this.index = (this.index + 1) % this.keys.length;
    }
  }
}

/**
 * 上游 `isRetryable(e)`：
 * `AiHttpException` 只看状态码；其它异常扫 message 里有没有 `HTTP <code>` 或 `<code>:`。
 */
export function aiIsRetryable(error: Object): boolean {
  if (error instanceof AiHttpException) {
    return RETRYABLE_STATUS_CODES.indexOf(error.statusCode) >= 0;
  }
  const message = error instanceof Error ? error.message : String(error);
  for (let index = 0; index < RETRYABLE_STATUS_CODES.length; index++) {
    const code = RETRYABLE_STATUS_CODES[index];
    if (code === undefined) {
      continue;
    }
    if (message.indexOf(`HTTP ${code}`) >= 0 || message.indexOf(`${code}:`) >= 0) {
      return true;
    }
  }
  return false;
}

function sleep(ms: number): Promise<void> {
  return new Promise<void>((resolve: () => void) => {
    setTimeout(() => resolve(), ms);
  });
}

/**
 * 上游 `retryWithBackoff`：
 * 每次失败先判断可重试，可重试就换 key、按 `baseDelayMs * 2^(attempt-1)` 退避（封顶 30s），
 * 再加 0..1/4 退避时长的随机抖动，最后才真正等待。
 *
 * 上游用 `Random.nextLong(0, cappedDelay / 4 + 1)`，这里用 `Math.random()` 生成同一区间。
 */
export async function aiRetryWithBackoff<T>(
  block: () => Promise<T>,
  maxAttempts: number = 3,
  keyRotator?: AiKeyRotator,
  onRetry?: (attempt: number, error: Object) => void
): Promise<T> {
  let lastError: Object = new Error('AI request failed');
  for (let attempt = 1; attempt <= maxAttempts; attempt++) {
    try {
      return await block();
    } catch (error) {
      lastError = error as Object;
      if (!aiIsRetryable(lastError) || attempt >= maxAttempts) {
        // ArkTS 的 throw 只接受 Error 及其子类（arkts-limited-throw）。
        throw lastError instanceof Error ? lastError : new Error(String(lastError));
      }
      if (keyRotator !== undefined) {
        keyRotator.rotate();
      }
      if (onRetry !== undefined) {
        onRetry(attempt, lastError);
      }
      // 上游 `baseDelayMs * (1L shl (attempt - 1))`，再夹到 maxDelayMs。
      const exponentialDelay = BASE_DELAY_MS * Math.pow(2, attempt - 1);
      const cappedDelay = Math.min(exponentialDelay, MAX_DELAY_MS);
      const jitter = Math.floor(Math.random() * (Math.floor(cappedDelay / 4) + 1));
      await sleep(cappedDelay + jitter);
    }
  }
  throw lastError as Error;
}
