/**
 * AI 协议层的公共支撑，逐条对齐上游
 * `app/src/main/java/io/legado/app/data/repository/ai/AiHandlerSupport.kt`。
 *
 * 两件事：① 会话头与自定义头的合并顺序；② 把 HTTP 失败翻译成一句能直接给用户看的话。
 */

import { AiProviderConfig } from '../model/AiGeneration';

/** 上游 `AI_SESSION_HEADER`：OpenCode 一类的服务端靠这个头把同一会话的请求路由到一起。 */
export const AI_SESSION_HEADER: string = 'x-opencode-session';

/** 上游 `MAX_ERROR_BODY_LENGTH`：错误响应体最多留 600 字，再长就截断加省略号。 */
const MAX_ERROR_BODY_LENGTH: number = 600;

/** 上游 `requiresSessionHeader()`：只有服务商身份里带 opencode 时才发会话头。 */
export function aiRequiresSessionHeader(provider: AiProviderConfig): boolean {
  const identity = `${provider.id} ${provider.name} ${provider.baseUrl}`.toLowerCase();
  return identity.indexOf('opencode') >= 0;
}

/**
 * 上游 `sessionHeaders(sessionId)`：
 * 传了非空 sessionId 就用它，否则退回服务商 id；两者都空则不发头。
 */
export function aiSessionHeaders(provider: AiProviderConfig,
  sessionId: string | undefined): Record<string, string> {
  const headers: Record<string, string> = {};
  if (!aiRequiresSessionHeader(provider)) {
    return headers;
  }
  let value = '';
  if (sessionId !== undefined && sessionId.trim().length > 0) {
    value = sessionId;
  } else if (provider.id.trim().length > 0) {
    value = provider.id;
  }
  if (value.length > 0) {
    headers[AI_SESSION_HEADER] = value;
  }
  return headers;
}

/**
 * 上游 `aiRequestHeaders(sessionId, protocolHeaders)`：
 * 四段按 `headers → sessionHeaders → customHeaders → protocolHeaders` 顺序覆盖合并，
 * 后面的段优先（协议必需头不能被用户自定义头盖掉）。
 */
export function aiRequestHeaders(provider: AiProviderConfig, sessionId: string | undefined,
  protocolHeaders: Record<string, string>): Record<string, string> {
  const merged: Record<string, string> = {};
  const baseKeys = Object.keys(provider.headers);
  for (let index = 0; index < baseKeys.length; index++) {
    const key = baseKeys[index];
    if (key !== undefined) {
      merged[key] = provider.headers[key] ?? '';
    }
  }
  const sessionHeaders = aiSessionHeaders(provider, sessionId);
  const sessionKeys = Object.keys(sessionHeaders);
  for (let index = 0; index < sessionKeys.length; index++) {
    const key = sessionKeys[index];
    if (key !== undefined) {
      merged[key] = sessionHeaders[key] ?? '';
    }
  }
  const customKeys = Object.keys(provider.customHeaders);
  for (let index = 0; index < customKeys.length; index++) {
    const key = customKeys[index];
    if (key !== undefined) {
      merged[key] = provider.customHeaders[key] ?? '';
    }
  }
  const protocolKeys = Object.keys(protocolHeaders);
  for (let index = 0; index < protocolKeys.length; index++) {
    const key = protocolKeys[index];
    if (key !== undefined) {
      merged[key] = protocolHeaders[key] ?? '';
    }
  }
  return merged;
}

/**
 * 上游 `httpErrorMessage()`：
 * 有响应体就带上（截断到 600 字），没有就只用状态码，最后才退到异常 message。
 */
export function aiHttpErrorMessage(statusCode: number, body: string | undefined,
  message: string | undefined): string {
  let detail = '';
  if (body !== undefined) {
    detail = body.trim();
  }
  if (detail.length === 0 && message !== undefined) {
    detail = message.trim();
  }
  if (detail.length === 0) {
    return `HTTP ${statusCode}`;
  }
  if (detail.length > MAX_ERROR_BODY_LENGTH) {
    detail = `${detail.slice(0, MAX_ERROR_BODY_LENGTH)}…`;
  }
  return `HTTP ${statusCode}: ${detail}`;
}
