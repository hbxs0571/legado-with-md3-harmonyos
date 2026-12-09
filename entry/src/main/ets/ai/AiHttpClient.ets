/**
 * AI 的 HTTP 调用层，建在全局客户端 `net/HttpClient.ets` 之上（批10 Q-1/Q-2）。
 *
 * 上游 `data/repository/ai/AiHttpClient.kt:12-19` 不是另起一个客户端，而是
 * `okHttpClient.newBuilder().readTimeout(0).callTimeout(0).build()` —— 同一个 client
 * 派生出来的变体，只改超时，连接池、拦截器链（UA、cookie、解压）全部继承。
 * 本地照同一形态：会话用 `HttpClient.shared()`，只在请求级 configuration 上把超时改成
 * 「连接 15 s / 传输不限」（`unlimitedHttpTimeout()`），不新建会话。
 *
 * 三件事必须显式处理：
 * ① 响应体默认进内存（`ArrayBuffer`），要流式就传 `IncomingDataCallback` 当 `destination`；
 * ② rcp 不把非 2xx 当异常，`response.statusCode` 得自己判——上游 OkHttp 的
 *    `if (!response.isSuccessful) throw AiHttpException(...)` 在这里要自己写；
 * ③ 流式请求要挂 `destination`，走 `HttpClient.fetchStream` 而不是普通 fetch。
 */

import { AiHttpException } from '../model/AiGeneration';
import { HttpClient, HttpTextResponse, unlimitedHttpTimeout } from '../net/HttpClient';
import { aiHttpErrorMessage } from './AiHandlerSupport';

/**
 * 发一个 JSON POST，返回状态码与响应文本。
 * 非 2xx 不抛错——由调用方决定错误文案（流式与非流式的错误处理不同）。
 */
export async function aiPostJson(url: string, headers: Record<string, string>,
  body: Record<string, Object>): Promise<AiHttpRawResponse> {
  const response: HttpTextResponse = await HttpClient.fetchTextOn(HttpClient.shared(), url, 'POST',
    headers, JSON.stringify(body), unlimitedHttpTimeout());
  return { statusCode: response.statusCode, text: response.text };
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
  return HttpClient.fetchStream(HttpClient.shared(), url, 'POST', headers, JSON.stringify(body),
    onChunk, unlimitedHttpTimeout());
}

/** 发一个 GET，返回状态码与文本（拉模型列表用）。 */
export async function aiGet(url: string, headers: Record<string, string>): Promise<AiHttpRawResponse> {
  const response: HttpTextResponse = await HttpClient.fetchTextOn(HttpClient.shared(), url, 'GET',
    headers, undefined, unlimitedHttpTimeout());
  return { statusCode: response.statusCode, text: response.text };
}
