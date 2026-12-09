/**
 * 全局 HTTP 客户端（批10 Q-1 / Q-2）。
 *
 * ## 上游对应
 * `legado-with-MD3/app/src/main/java/io/legado/app/help/http/HttpHelper.kt:73-145`
 * 的 `val okHttpClient: OkHttpClient by lazy { ... }`：一个进程级单例，
 * 连接池、超时、重定向、UA、代理、TLS 全部在构造时定死，业务侧只拿它发请求，
 * 不许自己 new 一个 `OkHttpClient`。同文件 `:199-238` 的 `getProxyClient(proxy)`
 * 是「按代理串换一个客户端」的唯一入口，结果进 `:29` 的 `proxyClientCache`。
 *
 * ## 本地为什么需要一个文件
 * 改造前 9 个文件各自建 rcp 会话（`entry/src/main/ets` 下检索会话构造调用命中 9 处），
 * 每处都自己拼超时、自己管关闭，会话之间不共享连接池。
 * 本文件把它们收成一处：**全局单例会话 + 受控的派生会话**，
 * 业务侧只调 `HttpClient.shared()` 或 `HttpClient.createSession(options)`。
 *
 * ## rcp 与 OkHttp 的能力差异（逐项，均为实测 d.ts）
 * 1. **没有 `retryOnConnectionFailure`**：`@hms.collaboration.rcp.d.ts` 的
 *    `Configuration`(`:2111`)、`TransferConfiguration`(`:1319`)、`Timeout`(`:1010`)
 *    都没有重试字段。所以这里不做请求级重试——对 POST 自动重发会重复副作用，
 *    上游的 `retryOnConnectionFailure` 也只重试连接级失败，不是请求重试。
 * 2. **缓存不是自动拦截**：`ResponseCache`(`:5156`) 要业务侧显式 `set`/`get`，
 *    不像 OkHttp 的 `Cache` 那样挂在拦截器链上自动生效。上游 `Cache(...)` 那 100 MB
 *    磁盘缓存因此**不搬**，见 `docs/` 批10 报告的挂号项。
 * 3. **TLS 校验证书**：上游 `sslSocketFactory(unsafeSSLSocketFactory, unsafeTrustManager)`
 *    是「完全不校验」，服务对象是书源里的自签站点。本地书源 HTTP 走
 *    `@legado/sourceengine` 自己的 `HttpClient.ts`，不经过本文件；本文件承载的是
 *    WebDAV / AI / 云 TTS / 直链上传 / 封面下载。**所以这里默认 `'system'`（正常校验）**，
 *    需要放行自签站点的调用方显式传 `verifyTls: false`。这是架构差异导致的必要偏离，
 *    不是省事。
 * 4. **cookie**：上游靠 `CookieManager`（`CookieManager.kt:24` 的 `CookieJar` 头触发）。
 *    rcp 的 cookie 仓库要自己实现 `ResponseCookies`/`RequestCookies`，本文件只做
 *    「请求级 `cookie` 头直传」，不实现持久 cookie 仓库（本地无消费方，见报告）。
 *
 * ## 用法
 * 1. 一般请求：用全局单例（共享连接池）
 *    `HttpClient.fetchText(url, 'GET', headers, undefined, longHttpTimeout())`；
 *    要原始响应就 `HttpClient.fetchRaw(HttpClient.shared(), url, method, headers, content, timeout)`。
 * 2. 需要会话级默认头（WebDAV 的 authorization、`downloadToFile` 没有 headers 参数）：
 *    `const session = HttpClient.createSession({ headers: { authorization: auth }, name: 'WebDav' })`，
 *    用完 `HttpClient.close(session)`。
 */
import { rcp } from '@kit.RemoteCommunicationKit';
import { util } from '@kit.ArkTS';
import { AppLog } from '../lib/AppLog';
import { DownloadCacheSettingsRepository } from '../data/repository/DownloadCacheSettingsRepository';

/** 连接超时，对齐上游 `HttpHelper.kt:78 connectTimeout(15, TimeUnit.SECONDS)`。 */
export const HTTP_CONNECT_TIMEOUT_MS: number = 15000;
/** 传输超时，对齐上游 `HttpHelper.kt:80-81 readTimeout(60s)` / `callTimeout(60s)`。 */
export const HTTP_TRANSFER_TIMEOUT_MS: number = 60000;
/** 单主机最大连接数；rcp 默认值即 6（`@hms.collaboration.rcp.d.ts:2183` 注释），显式写出便于对照。 */
export const HTTP_MAX_CONNECTIONS_PER_HOST: number = 6;
/** 总连接数；rcp 默认值即 64（`@hms.collaboration.rcp.d.ts:2195` 注释），显式写出便于对照。 */
export const HTTP_MAX_TOTAL_CONNECTIONS: number = 64;
/** 最大重定向次数。上游没设 `maxAutoRedirects`，取 OkHttp 默认 20；rcp 默认 50（`:1331`）。 */
export const HTTP_MAX_REDIRECTS: number = 20;
/** UA 头名，对齐上游 `AppConst.kt:25 const val UA_NAME = "User-Agent"`。 */
export const HTTP_UA_HEADER: string = 'User-Agent';
/** UA 被显式置为这个字符串时表示「不要 UA」，对齐上游 `HttpHelper.kt:99 if (request.header(UA_NAME) == "null")`。 */
export const HTTP_UA_DISABLED_VALUE: string = 'null';
/** 上游 `HttpHelper.kt:104-105` 在 UA 拦截器里补的两个头。 */
export const HTTP_KEEP_ALIVE_HEADER: string = 'Keep-Alive';
export const HTTP_KEEP_ALIVE_VALUE: string = '300';
export const HTTP_CONNECTION_HEADER: string = 'Connection';
export const HTTP_CONNECTION_VALUE: string = 'Keep-Alive';

/** 超时对。`transferMs` 传 0 表示不限（上游 `readTimeout(0) + callTimeout(0)` 的语义）。 */
export interface HttpTimeout {
  connectMs?: number;
  transferMs?: number;
}

/** 默认超时：连接 15 s / 传输 60 s，对齐上游 `okHttpClient`。 */
export function defaultHttpTimeout(): HttpTimeout {
  return { connectMs: HTTP_CONNECT_TIMEOUT_MS, transferMs: HTTP_TRANSFER_TIMEOUT_MS };
}

/** 长传输：连接 15 s / 传输 120 s（改造前各调用点的取值，保持不变以免行为漂移）。 */
export function longHttpTimeout(): HttpTimeout {
  return { connectMs: HTTP_CONNECT_TIMEOUT_MS, transferMs: 120000 };
}

/** 不限传输：连接 15 s / 传输不限，对齐上游 `readTimeout(0) + callTimeout(0)`（AI 流式）。 */
export function unlimitedHttpTimeout(): HttpTimeout {
  return { connectMs: HTTP_CONNECT_TIMEOUT_MS, transferMs: 0 };
}

/** 建一个 rcp 超时对象。 */
export function httpTimeout(timeout: HttpTimeout): rcp.Timeout {
  const result: rcp.Timeout = {};
  if (timeout.connectMs !== undefined) {
    result.connectMs = timeout.connectMs;
  }
  if (timeout.transferMs !== undefined) {
    result.transferMs = timeout.transferMs;
  }
  return result;
}

/** HTTP 响应非 2xx 时的错误。上游 `OkHttpExceptionInterceptor` 做同类归一。 */
export class HttpError extends Error {
  readonly statusCode: number;
  readonly url: string;
  readonly body: string;

  constructor(statusCode: number, url: string, body: string, message?: string) {
    super(message !== undefined ? message : `HTTP ${statusCode} ${url}`);
    this.name = 'HttpError';
    this.statusCode = statusCode;
    this.url = url;
    this.body = body;
  }
}

/**
 * UA 拦截器，对齐上游 `HttpHelper.kt:96-106`。
 *
 * 上游逻辑三段，逐条搬：
 * 1. 请求没带 `User-Agent` → 补 `DownloadCacheSettings.userAgent`；
 * 2. 带了且值等于 `"null"` → 把这个头**删掉**（用户明确要求不发 UA）；
 * 3. 补 `Keep-Alive: 300` 与 `Connection: Keep-Alive`。
 *
 * 头名大小写：`rcp.RequestHeaders`(`@hms.collaboration.rcp.d.ts:756`) 是索引签名，
 * 规范键写的是小写（`'authorization'` / `'accept'`…），但调用方习惯写 `User-Agent`。
 * 这里统一按忽略大小写查找，写入时用上游拼写。
 */
class UserAgentInterceptor implements rcp.Interceptor {
  private readonly settings: DownloadCacheSettingsRepository;

  constructor() {
    this.settings = new DownloadCacheSettingsRepository();
  }

  async intercept(context: rcp.RequestContext, next: rcp.RequestHandler): Promise<rcp.Response> {
    try {
      this.apply(context.request);
    } catch (error) {
      // 拦截器里读设置失败不能阻断请求：UA 只是锦上添花。
      AppLog.put('补 UA 失败', error as Error);
    }
    return next.handle(context);
  }

  private apply(request: rcp.Request): void {
    const headers: rcp.RequestHeaders = request.headers !== undefined ? request.headers : {};
    const existing = findHeaderKey(headers, HTTP_UA_HEADER);
    if (existing === undefined) {
      const userAgent = this.settings.current().userAgent;
      if (userAgent !== undefined && userAgent.length > 0) {
        headers[HTTP_UA_HEADER] = userAgent;
      }
    } else {
      const value = headers[existing];
      if (value === HTTP_UA_DISABLED_VALUE) {
        // ArkTS 禁用 delete 运算符，用重建对象的方式摘掉这个头。
        const rebuilt: rcp.RequestHeaders = {};
        const keys = Object.keys(headers);
        for (let i = 0; i < keys.length; i++) {
          const key = keys[i];
          if (key !== existing) {
            rebuilt[key] = headers[key];
          }
        }
        request.headers = rebuilt;
      }
    }
    const target: rcp.RequestHeaders = request.headers !== undefined ? request.headers : headers;
    if (findHeaderKey(target, HTTP_KEEP_ALIVE_HEADER) === undefined) {
      target[HTTP_KEEP_ALIVE_HEADER] = HTTP_KEEP_ALIVE_VALUE;
    }
    if (findHeaderKey(target, HTTP_CONNECTION_HEADER) === undefined) {
      target[HTTP_CONNECTION_HEADER] = HTTP_CONNECTION_VALUE;
    }
    request.headers = target;
  }
}

/** 忽略大小写找一个头名，返回**头表里实际用的那个键**（供重写与删除）。 */
export function findHeaderKey(headers: rcp.RequestHeaders, name: string): string | undefined {
  const lower = name.toLowerCase();
  const keys = Object.keys(headers);
  for (let i = 0; i < keys.length; i++) {
    if (keys[i].toLowerCase() === lower) {
      return keys[i];
    }
  }
  return undefined;
}

/** 建会话时的选项。 */
export interface HttpSessionOptions {
  /** 会话级默认头（WebDAV 的 authorization 靠它，因为 `downloadToFile` 没有 headers 参数）。 */
  headers?: Record<string, string>;
  /** 会话级默认超时；请求级仍可覆盖。 */
  timeout?: HttpTimeout;
  /** 日志与排障用的名字，只影响日志前缀。 */
  name?: string;
  /** 代理串，格式对齐上游 `HttpHelper.kt:203` 的正则；空表示直连。 */
  proxy?: string;
  /**
   * 是否校验证书。默认 `true`（走系统校验）。
   * 传 `false` 对应上游 `sslSocketFactory(unsafeSSLSocketFactory, ...)`（`HttpHelper.kt:86`），
   * 只给「必须访问自签站点」的调用方用，并在调用点写明理由。
   */
  verifyTls?: boolean;
  /** 是否挂 UA 拦截器，默认 `true`。 */
  userAgent?: boolean;
}

/** 已解析的代理串。对应上游 `getProxyClient` 里正则的四个分组。 */
export interface HttpProxyConfig {
  type: 'http' | 'socks4' | 'socks5';
  host: string;
  port: number;
  username?: string;
  password?: string;
}

/**
 * 解析代理串，对齐上游 `HttpHelper.kt:203` 的
 * `"(http|socks4|socks5)://(.*):(\\d{2,5})(@.*@.*)?".toRegex()`。
 *
 * 上游格式是 `type://host:port@user@pass`（账号密码挂在 `@` 后面，且以 `@` 分隔）。
 * 解析不出来返回 `undefined`，调用方按直连处理（上游也是 `?: return okHttpClient`）。
 */
export function parseProxy(raw: string | undefined): HttpProxyConfig | undefined {
  if (raw === undefined) {
    return undefined;
  }
  const text = raw.trim();
  if (text.length === 0) {
    return undefined;
  }
  const match = new RegExp('(http|socks4|socks5)://(.*):(\\d{2,5})(@.*@.*)?').exec(text);
  if (match === null) {
    return undefined;
  }
  const typeText = match[1];
  const host = match[2];
  const port = Number.parseInt(match[3], 10);
  if (host.length === 0 || Number.isNaN(port)) {
    return undefined;
  }
  const config: HttpProxyConfig = {
    type: typeText === 'http' ? 'http' : (typeText === 'socks4' ? 'socks4' : 'socks5'),
    host: host,
    port: port
  };
  const credentials = match[4];
  if (credentials !== undefined) {
    // 上游 `groupValues[4].split("@")[1]` / `[2]`：第一段是前导空串。
    const parts = credentials.split('@');
    if (parts.length >= 3) {
      config.username = parts[1];
      config.password = parts[2];
    }
  }
  return config;
}

/** 把解析结果转成 rcp 的 `WebProxy`（`@hms.collaboration.rcp.d.ts:2595`）。 */
export function toWebProxy(config: HttpProxyConfig): rcp.WebProxy {
  const proxy: rcp.WebProxy = {
    url: `${config.type}://${config.host}:${config.port}`
  };
  if (config.username !== undefined && config.password !== undefined) {
    // 上游用 `proxyAuthenticator` 加 `Proxy-Authorization: Credentials.basic(...)`。
    // rcp 的 WebProxy 没有 authenticator 通道，这里把账号密码放进 URL 的 userinfo，
    // 由系统在网络层生成代理认证头。
    proxy.url = `${config.type}://${config.username}:${config.password}@${config.host}:${config.port}`;
  }
  return proxy;
}

/**
 * 进程级 HTTP 客户端。
 *
 * 与上游 `okHttpClient` 的对应关系：
 * - `shared()` ↔ `okHttpClient`（单例、共享连接池）；
 * - `createSession(options)` ↔ `getProxyClient(proxy)`（派生客户端），本地还多承担
 *   「会话级默认头」这一个上游不需要的场景（OkHttp 的 `downloadToFile` 等价物
 *   在本地没有 headers 参数，见 `lib/WebDav.ets` 的注释）。
 */
export class HttpClient {
  private static sharedSession: rcp.Session | undefined = undefined;
  /** 派生会话计数，供排障时确认没有泄漏（`close()` 递减）。 */
  private static derivedCount: number = 0;

  /** 全局单例会话。首次调用时创建，之后一直复用（连接池、TLS 会话都在里面）。 */
  static shared(): rcp.Session {
    let session = HttpClient.sharedSession;
    if (session === undefined) {
      session = HttpClient.createSession({ name: 'shared' });
      HttpClient.sharedSession = session;
      // createSession 无条件 +1，但单例不属于「派生会话」，这里抵掉，
      // 否则 `activeDerivedSessions()` 会永远显示至少 1 个，排障时看不出泄漏。
      HttpClient.derivedCount = Math.max(0, HttpClient.derivedCount - 1);
    }
    return session;
  }

  /**
   * 建一个会话。
   *
   * 参数全部在这里定死，业务侧不许自己拼 `SessionConfiguration`：
   * 连接池上限、超时、重定向、UA 拦截器、代理、TLS 校验策略。
   */
  static createSession(options?: HttpSessionOptions): rcp.Session {
    const name = options !== undefined && options.name !== undefined ? options.name : 'anonymous';
    const timeout = options !== undefined && options.timeout !== undefined
      ? options.timeout
      : defaultHttpTimeout();
    const transfer: rcp.TransferConfiguration = {
      autoRedirect: true,
      maxAutoRedirects: HTTP_MAX_REDIRECTS,
      timeout: httpTimeout(timeout)
    };
    const configuration: rcp.Configuration = { transfer: transfer };
    // 代理：上游 `getProxyClient(proxy)` 解析后 `proxy(Proxy(...))`。
    // rcp 的 proxy 是会话级配置（`@hms.collaboration.rcp.d.ts:2135`），与上游形态一致。
    if (options !== undefined && options.proxy !== undefined && options.proxy.length > 0) {
      const parsed = parseProxy(options.proxy);
      if (parsed !== undefined) {
        configuration.proxy = toWebProxy(parsed);
      } else {
        AppLog.put(`代理串解析失败，按直连处理: ${options.proxy}`);
      }
    }
    // TLS：默认走系统校验；`verifyTls: false` 对应上游的 unsafe SSL（见文件头第 3 条）。
    const security: rcp.SecurityConfiguration = {
      remoteValidation: (options !== undefined && options.verifyTls === false) ? 'skip' : 'system'
    };
    configuration.security = security;

    // 连接池在会话级（`@hms.collaboration.rcp.d.ts:4446` 的 `connectionConfiguration`），
    // 不在请求级 `Configuration` 里 —— 写错层级会编译报「对象字面量只能指定已知属性」。
    const connection: rcp.ConnectionConfiguration = {
      maxConnectionsPerHost: HTTP_MAX_CONNECTIONS_PER_HOST,
      maxTotalConnections: HTTP_MAX_TOTAL_CONNECTIONS
    };
    const sessionConfig: rcp.SessionConfiguration = {
      requestConfiguration: configuration,
      connectionConfiguration: connection
    };
    if (options !== undefined && options.headers !== undefined) {
      const headers: rcp.RequestHeaders = {};
      const keys = Object.keys(options.headers);
      for (let i = 0; i < keys.length; i++) {
        headers[keys[i]] = options.headers[keys[i]];
      }
      sessionConfig.headers = headers;
    }
    if (options === undefined || options.userAgent !== false) {
      sessionConfig.interceptors = [new UserAgentInterceptor()];
    }
    const session = rcp.createSession(sessionConfig);
    if (options !== undefined && options.name !== undefined) {
      HttpClient.derivedCount++;
    }
    console.info(`[HttpClient] 会话已创建 name=${name} connectMs=${timeout.connectMs} transferMs=${timeout.transferMs}`);
    return session;
  }

  /** 关闭一个会话。全局单例也能关，关掉后下次 `shared()` 会重建。 */
  static close(session: rcp.Session | undefined): void {
    if (session === undefined) {
      return;
    }
    if (session === HttpClient.sharedSession) {
      HttpClient.sharedSession = undefined;
    } else {
      HttpClient.derivedCount = Math.max(0, HttpClient.derivedCount - 1);
    }
    try {
      session.close();
    } catch (error) {
      AppLog.put('关闭 HTTP 会话失败', error as Error);
    }
  }

  /** 关闭全局单例（应用退出与测试用）。 */
  static closeShared(): void {
    HttpClient.close(HttpClient.sharedSession);
  }

  /** 当前派生会话数，供排障。 */
  static activeDerivedSessions(): number {
    return HttpClient.derivedCount;
  }

  /**
   * 拼一个请求。
   *
   * `content` 支持字符串（UTF-8 文本）与 ArrayBuffer（二进制）。
   * 上游对应 `Request.Builder().url(...).method(...).headers(...).body(...)`。
   */
  static buildRequest(
    url: string,
    method: string,
    headers?: Record<string, string>,
    content?: string | ArrayBuffer,
    timeout?: HttpTimeout
  ): rcp.Request {
    const requestHeaders: rcp.RequestHeaders | undefined = headers !== undefined
      ? HttpClient.toRequestHeaders(headers)
      : undefined;
    let body: rcp.RequestContent | undefined = undefined;
    if (content !== undefined) {
      // `RawDataContent = string | ArrayBuffer | object`（`@hms.collaboration.rcp.d.ts:78`），
      // 字符串直接传即可，rcp 按 UTF-8 编码；这里显式编码成 ArrayBuffer 是为了与
      // `AiHttpClient` 改造前的行为保持一致（`JSON.stringify` 后由 TextEncoder 编码）。
      if (typeof content === 'string') {
        body = new util.TextEncoder().encodeInto(content);
      } else {
        body = content;
      }
    }
    const request = new rcp.Request(url, method, requestHeaders, body, undefined, undefined,
      HttpClient.requestConfiguration(timeout));
    return request;
  }

  /** 请求级配置。不传 `timeout` 时用默认超时，避免落回 rcp 的 60 s 默认而丢掉上游口径。 */
  static requestConfiguration(timeout?: HttpTimeout): rcp.Configuration {
    const effective = timeout !== undefined ? timeout : defaultHttpTimeout();
    const transfer: rcp.TransferConfiguration = {
      autoRedirect: true,
      maxAutoRedirects: HTTP_MAX_REDIRECTS,
      timeout: httpTimeout(effective)
    };
    const configuration: rcp.Configuration = { transfer: transfer };
    return configuration;
  }

  /** `Record<string, string>` → `rcp.RequestHeaders`。 */
  static toRequestHeaders(headers: Record<string, string>): rcp.RequestHeaders {
    const result: rcp.RequestHeaders = {};
    const keys = Object.keys(headers);
    for (let i = 0; i < keys.length; i++) {
      result[keys[i]] = headers[keys[i]];
    }
    return result;
  }

  /**
   * 读响应体为文本。
   *
   * rcp 的 `Response.body` 是 `ArrayBuffer`（`@hms.collaboration.rcp.d.ts:3071`），
   * 不像 OkHttp 的 `response.body?.string()` 直接给字符串。
   */
  static responseText(response: rcp.Response): string {
    const body = response.body;
    if (body === undefined) {
      return '';
    }
    try {
      return util.TextDecoder.create('utf-8').decodeToString(new Uint8Array(body));
    } catch (error) {
      return '';
    }
  }

  /** 非 2xx 抛 `HttpError`；2xx 原样返回。上游 `OkHttpExceptionInterceptor` 的等价语义。 */
  static ensureSuccess(response: rcp.Response, what: string): rcp.Response {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response;
    }
    const text = HttpClient.responseText(response);
    throw new HttpError(response.statusCode, HttpClient.effectiveUrlOf(response, what), text,
      `${what}失败：HTTP ${response.statusCode}`);
  }

  /**
   * 取响应最终地址的字符串形态。
   *
   * `Response.effectiveUrl` 是 `url.URL` 对象（`@hms.collaboration.rcp.d.ts:3085` 的
   * `readonly effectiveUrl?: URL`，而 `:31 export type URL = url.URL`），不是字符串；
   * 没有重定向时它是 `undefined`，回落到调用方给的地址。
   */
  static effectiveUrlOf(response: rcp.Response, fallback: string): string {
    const effective = response.effectiveUrl;
    if (effective === undefined) {
      return fallback;
    }
    try {
      return effective.toString();
    } catch (error) {
      return fallback;
    }
  }

  /**
   * 发一个请求并返回「状态码 + 文本 + 最终地址」。
   *
   * 这是全局单例上的通用入口：绝大多数调用点只需要这三样，不必自己建会话、
   * 自己拼超时、自己 close。上游对应 `okHttpClient.newCall(request).execute()`
   * 之后读 `response.code` / `response.body?.string()` / `response.request.url`。
   */
  static async fetchText(url: string, method: string, headers?: Record<string, string>,
    content?: string | ArrayBuffer, timeout?: HttpTimeout): Promise<HttpTextResponse> {
    const request = HttpClient.buildRequest(url, method, headers, content, timeout);
    const response = await HttpClient.shared().fetch(request);
    return {
      statusCode: response.statusCode,
      text: HttpClient.responseText(response),
      effectiveUrl: HttpClient.effectiveUrlOf(response, url)
    };
  }

  /**
   * 在**指定会话**上发请求并返回文本。给需要会话级默认头的调用方用
   * （WebDAV 的 authorization、DirectLinkUpload 的上传头）。
   */
  static async fetchTextOn(session: rcp.Session, url: string, method: string,
    headers?: Record<string, string>, content?: string | ArrayBuffer,
    timeout?: HttpTimeout): Promise<HttpTextResponse> {
    const request = HttpClient.buildRequest(url, method, headers, content, timeout);
    const response = await session.fetch(request);
    return {
      statusCode: response.statusCode,
      text: HttpClient.responseText(response),
      effectiveUrl: HttpClient.effectiveUrlOf(response, url)
    };
  }

  /**
   * 在**指定会话**上发请求并返回原始 `rcp.Response`。
   *
   * 给需要自己挂 `destination`（流式回调）或自己读二进制的调用方用：AI 的 SSE、
   * 云 TTS 的音频分片都属于这一类，它们拿到的不是文本而是字节流。
   */
  static async fetchRaw(session: rcp.Session, url: string, method: string,
    headers?: Record<string, string>, content?: rcp.RequestContent,
    timeout?: HttpTimeout): Promise<rcp.Response> {
    const requestHeaders: rcp.RequestHeaders | undefined = headers !== undefined
      ? HttpClient.toRequestHeaders(headers)
      : undefined;
    return HttpClient.fetchRawWithHeaders(session, url, method, requestHeaders, content, timeout);
  }

  /**
   * 与 `fetchRaw` 同形，但直接收 `rcp.RequestHeaders`。
   *
   * 云 TTS 各家的头是 `string | string[] | undefined` 混编（`@hms.collaboration.rcp.d.ts:756`），
   * 收不进 `Record<string, string>`；这条入口让它们不必为了调用客户端而改自己的头结构。
   */
  static async fetchRawWithHeaders(session: rcp.Session, url: string, method: string,
    headers: rcp.RequestHeaders | undefined, content: rcp.RequestContent | undefined,
    timeout?: HttpTimeout): Promise<rcp.Response> {
    const request = new rcp.Request(url, method, headers, content, undefined, undefined,
      HttpClient.requestConfiguration(timeout));
    return session.fetch(request);
  }

  /**
   * 流式请求：每收到一块数据就交给 `onChunk`，返回状态码。
   *
   * 上游对应 OkHttp 的 `response.body.source()` 边读边吐；rcp 侧是给 `Request.destination`
   * 挂一个 `IncomingDataCallback`（`@hms.collaboration.rcp.d.ts:2963` 的
   * `destination?: IncomingDataCallback | ...`），挂上之后 `Response.body` 不再进内存。
   * AI 的 SSE 与云 TTS 的音频分片都走这条。
   */
  static async fetchStream(session: rcp.Session, url: string, method: string,
    headers: Record<string, string> | undefined, content: rcp.RequestContent | undefined,
    onChunk: (chunk: ArrayBuffer) => void, timeout?: HttpTimeout): Promise<number> {
    const request = HttpClient.buildStreamRequest(url, method, headers, content, timeout);
    request.destination = onChunk;
    const response = await session.fetch(request);
    return response.statusCode;
  }

  /** `fetchStream` 用：与 `buildRequest` 同形，但 content 放宽到 `rcp.RequestContent`。 */
  static buildStreamRequest(url: string, method: string,
    headers: Record<string, string> | undefined, content: rcp.RequestContent | undefined,
    timeout?: HttpTimeout): rcp.Request {
    const requestHeaders: rcp.RequestHeaders | undefined = headers !== undefined
      ? HttpClient.toRequestHeaders(headers)
      : undefined;
    return new rcp.Request(url, method, requestHeaders, content, undefined, undefined,
      HttpClient.requestConfiguration(timeout));
  }

  /**
   * 下载到文件。
   *
   * rcp 的 `downloadToFile` 没有 headers 参数（`@hms.collaboration.rcp.d.ts:3958`
   * 只有 `url` 与 `downloadTo`），所以需要认证的下载必须走带会话级默认头的派生会话；
   * 不需要头的（封面、网页书文件）用全局单例即可。
   */
  static async downloadToFile(url: string, targetPath: string,
    session?: rcp.Session): Promise<rcp.Response> {
    const effective = session !== undefined ? session : HttpClient.shared();
    const destination: rcp.DownloadToFile = { kind: 'file', file: targetPath };
    return effective.downloadToFile(url, destination);
  }
}

/** 一次请求的结果：状态码 + 文本体 + 最终地址（重定向后）。 */
export interface HttpTextResponse {
  statusCode: number;
  text: string;
  effectiveUrl: string;
}
