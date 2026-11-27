/**
 * SSE（Server-Sent Events）解析，逐条对齐上游
 * `app/src/main/java/io/legado/app/data/repository/ai/AiSseUtils.kt`。
 *
 * 上游是在 OkHttp 的 `Response` 上同步读行；本地 rcp 的响应体只能在
 * `IncomingDataCallback` 里按块拿到字节，所以这里改成「喂字节 → 切行 → 发 data」的推送式解析，
 * 行与空行的判定规则、`[DONE]` 的终止条件、残余数据的补发全部与上游一致。
 *
 * 必须做对的两件事：
 * ① 跨块的多字节 UTF-8 字符要靠 `TextDecoder` 的 `stream` 选项接续，否则中文会被切坏；
 * ② 一个 SSE 事件可能跨多个数据块，`data:` 行要先攒着，遇到空行才算一条完整事件。
 */

import { util } from '@kit.ArkTS';

/** 上游 `SseItem` 三态：一条数据、一个错误、流结束。 */
export interface AiSseItem {
  kind: string;
  payload?: string;
  error?: Object;
}

export const AI_SSE_DATA: string = 'data';
export const AI_SSE_FAILURE: string = 'failure';
export const AI_SSE_END: string = 'end';

/**
 * 上游 `Response.readSseData(onData)` 的推送式对应物。
 *
 * 用法：
 * ```
 * const reader = new AiSseReader((payload) => { ... });
 * const request = new rcp.Request(url, 'POST', headers, body, undefined, undefined, configuration);
 * request.destination = (chunk: ArrayBuffer) => { reader.push(chunk); };
 * const response = await session.fetch(request);
 * reader.finish();
 * ```
 * 注意：`destination` 设成回调后 `response.body` 不再含数据，状态码仍要自己判。
 */
export class AiSseReader {
  private readonly onData: (payload: string) => void;
  private readonly decoder: util.TextDecoder;
  private pending: string = '';
  private dataLines: string[] = [];
  private finished: boolean = false;

  constructor(onData: (payload: string) => void) {
    this.onData = onData;
    this.decoder = util.TextDecoder.create('utf-8');
  }

  /** 流是否已经收到 `[DONE]`（收到之后可以忽略后续块）。 */
  isFinished(): boolean {
    return this.finished;
  }

  /** 喂一个响应块。 */
  push(chunk: ArrayBuffer): void {
    if (this.finished) {
      return;
    }
    // stream: true 表示「后面还有」，不完整的多字节序列留到下一次拼接。
    const text = this.decoder.decodeToString(new Uint8Array(chunk), { stream: true });
    this.pending += text;
    this.drainLines();
  }

  /** 流结束：把最后一段没有换行结尾的行也处理掉，再补发残余事件。 */
  finish(): void {
    if (this.finished) {
      return;
    }
    if (this.pending.length > 0) {
      this.handleLine(this.pending);
      this.pending = '';
    }
    if (this.dataLines.length > 0) {
      const payload = this.dataLines.join('\n').trim();
      this.dataLines = [];
      if (payload.length > 0 && payload !== '[DONE]') {
        this.onData(payload);
      }
    }
    this.finished = true;
  }

  private drainLines(): void {
    while (!this.finished) {
      const newlineIndex = this.pending.indexOf('\n');
      if (newlineIndex < 0) {
        return;
      }
      let line = this.pending.slice(0, newlineIndex);
      this.pending = this.pending.slice(newlineIndex + 1);
      // 上游 `readUtf8Line` 会去掉行尾的 \r（CRLF 流常见）。
      if (line.endsWith('\r')) {
        line = line.slice(0, line.length - 1);
      }
      this.handleLine(line);
    }
  }

  /** 上游 `pumpSse` 的单行处理：空行收尾一条事件，`data:` 行累积。 */
  private handleLine(line: string): void {
    if (this.finished) {
      return;
    }
    if (line.length === 0) {
      if (this.dataLines.length === 0) {
        return;
      }
      const payload = this.dataLines.join('\n').trim();
      this.dataLines = [];
      if (payload.length === 0) {
        return;
      }
      if (payload === '[DONE]') {
        this.finished = true;
        return;
      }
      this.onData(payload);
      return;
    }
    if (line.startsWith('data:')) {
      this.dataLines.push(line.slice('data:'.length).trimStart());
    }
  }
}

/** 上游 `String.toJsonObject()`：解析失败返回 undefined（调用方按空对象处理）。 */
export function aiToJsonObject(text: string): Record<string, Object> | undefined {
  if (text.trim().length === 0) {
    return undefined;
  }
  try {
    return JSON.parse(text) as Record<string, Object>;
  } catch (error) {
    return undefined;
  }
}

/** 上游 `JsonObject.getString(name)`：非字符串（含 JsonNull）一律返回 undefined。 */
export function aiJsonString(json: Record<string, Object> | undefined, name: string): string | undefined {
  if (json === undefined) {
    return undefined;
  }
  const value = json[name];
  return typeof value === 'string' ? value : undefined;
}

/** 上游 `JsonObject.asJsonObjectOrNull()`。 */
export function aiJsonObject(json: Record<string, Object> | undefined,
  name: string): Record<string, Object> | undefined {
  if (json === undefined) {
    return undefined;
  }
  const value = json[name];
  if (value === null || value === undefined || typeof value !== 'object') {
    return undefined;
  }
  return value as Record<string, Object>;
}

/** 上游 `JsonObject.asJsonArrayOrNull()`。 */
export function aiJsonArray(json: Record<string, Object> | undefined,
  name: string): Object[] | undefined {
  if (json === undefined) {
    return undefined;
  }
  const value = json[name];
  if (value === null || value === undefined || !Array.isArray(value)) {
    return undefined;
  }
  return value as Object[];
}

/** 上游 `JsonObject.getInt(name)` / `toIntOrNull`：非数字返回 undefined。 */
export function aiJsonInt(json: Record<string, Object> | undefined, name: string): number | undefined {
  if (json === undefined) {
    return undefined;
  }
  const value = json[name];
  if (typeof value === 'number' && Number.isFinite(value)) {
    return Math.trunc(value);
  }
  if (typeof value === 'string') {
    const parsed = Number.parseInt(value, 10);
    return Number.isNaN(parsed) ? undefined : parsed;
  }
  return undefined;
}

/** 上游 `extractApiErrorMessage()`：`error.message ?: error.code ?: 默认文案`。 */
export function aiExtractApiErrorMessage(json: Record<string, Object> | undefined): string {
  const errorObject = aiJsonObject(json, 'error');
  if (errorObject !== undefined) {
    const message = aiJsonString(errorObject, 'message');
    if (message !== undefined && message.length > 0) {
      return message;
    }
    const code = aiJsonString(errorObject, 'code');
    if (code !== undefined && code.length > 0) {
      return code;
    }
  }
  return 'AI provider returned an error';
}
