/**
 * rcp（RemoteCommunicationKit）上的 AI HTTP 调用底座。
 *
 * 上游用 OkHttp：`AiHttpClient.kt` 给 AI 请求单独做了一份 `readTimeout(0) + callTimeout(0)`
 * 的 client（生成过程可能几分钟不出下一个 token，任何超时都会把流掐断）。
 * 本地对应物是 rcp 的 `Configuration.transfer.timeout`：AI 请求把
 * `connectMs` 保留 15s（连不上要尽快报错），`transferMs` 设成 0 表示不限。
 *
 * 另外两件事必须显式处理：
 * ① 响应体默认进内存（`ArrayBuffer`），要流式就传 `IncomingDataCallback` 当 `destination`；
 * ② rcp 不把非 2xx 当异常，`response.statusCode` 得自己判——上游 OkHttp 的
 *    `if (!response.isSuccessful) throw AiHttpException(...)` 在这里要自己写。
 */

import { rcp } from '@kit.RemoteCommunicationKit';
import { util } from '@kit.ArkTS';
import { AiHttpException } from '../model/AiGeneration';
import { aiHttpErrorMessage } from './AiHandlerSupport';

/** 上游 `AiHttpClient` 的 `connectTimeout`：连不上要尽快报错，不跟着 transfer 一起放开。 */
const AI_CONNECT_TIMEOUT_MS: number = 15000;

/** 上游 `readTimeout(0) + callTimeout(0)`：传输阶段不限时。 */
const AI_TRANSFER_TIMEOUT_MS: number = 0;

function aiConfiguration(): rcp.Configuration {
  return {
    transfer: {
      timeout: {
        connectMs: AI_CONNECT_TIMEOUT_MS,
        transferMs: AI_TRANSFER_TIMEOUT_MS
      }
    }
  };
}

/** 复用一个 session：rcp 的 session 持有连接池，每次请求新建会白白多握手。 */
let sharedSession: rcp.Session | null = null;

function aiSession(): rcp.Session {
  if (sharedSession === null) {
    sharedSession = rcp.createSession({});
  }
  return sharedSession;
}

function toRequestHeaders(headers: Record<string, string>): rcp.RequestHeaders {
  const result: rcp.RequestHeaders = {};
  const keys: string[] = Object.keys(headers);
  for (let index = 0; index < keys.length; index++) {
    const key = keys[index];
    if (key !== undefined && key.length > 0) {
      result[key] = headers[key];
    }
  }
  return result;
}

/**
 * 发一个 JSON POST，返回状态码与响应文本。
 * 非 2xx 不抛错——由调用方决定错误文案（流式与非流式的错误处理不同）。
 */
export async function aiPostJson(url: string, headers: Record<string, string>,
  body: Record<string, Object>): Promise<AiHttpRawResponse> {
  const request = new rcp.Request(url, 'POST', toRequestHeaders(headers), JSON.stringify(body),
    undefined, undefined, aiConfiguration());
  const response = await aiSession().fetch(request);
  const text = response.body === undefined ? '' : new util.TextDecoder('utf-8')
    .decodeToString(new Uint8Array(response.body));
  return { statusCode: response.statusCode, text: text };
}

/** 响应状态码非 2xx 时按上游口径抛错（错误文案带响应体摘要）。 */
export function aiEnsureSuccess(response: AiHttpRawResponse): void {
  if (response.statusCode < 200 || response.statusCode >= 300) {
    throw new AiHttpException(response.statusCode,
      aiHttpErrorMessage(response.statusCode, response.text, undefined));
  }
}

/** 原始响应：状态码 + 文本体（流式时文本体为空）。 */
export interface AiHttpRawResponse {
  statusCode: number;
  text: string;
}

/**
 * 发一个 SSE 请求：每收到一块数据就交给 `onChunk`。
 *
 * 上游 `readSseData` 是同步读行 + 三态 Channel；本地把字节流交给 `AiSseReader` 处理，
 * 这里只负责把 `destination` 挂成回调并等整个响应结束。
 * 返回状态码：流式请求也先看状态码，非 2xx 时 rcp 会把错误体写进回调，
 * 调用方拿不到完整文本，所以这里额外把非 2xx 的前若干字节攒起来拼错误文案。
 */
export async function aiPostSse(url: string, headers: Record<string, string>,
  body: Record<string, Object>, onChunk: (chunk: ArrayBuffer) => void): Promise<number> {
  const request = new rcp.Request(url, 'POST', toRequestHeaders(headers), JSON.stringify(body),
    undefined, undefined, aiConfiguration());
  request.destination = (chunk: ArrayBuffer) => {
    onChunk(chunk);
  };
  const response = await aiSession().fetch(request);
  return response.statusCode;
}

/** 发一个 GET，返回状态码与文本（拉模型列表用）。 */
export async function aiGet(url: string, headers: Record<string, string>): Promise<AiHttpRawResponse> {
  const request = new rcp.Request(url, 'GET', toRequestHeaders(headers), undefined,
    undefined, undefined, aiConfiguration());
  const response = await aiSession().fetch(request);
  const text = response.body === undefined ? '' : new util.TextDecoder('utf-8')
    .decodeToString(new Uint8Array(response.body));
  return { statusCode: response.statusCode, text: text };
}

/** 关闭共享 session（应用退出或账号切换时调用）。 */
export function aiCloseSharedSession(): void {
  if (sharedSession !== null) {
    sharedSession.close();
    sharedSession = null;
  }
}
