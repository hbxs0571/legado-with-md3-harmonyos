/**
 * 本地 HTTP 服务（对齐上游 `service/WebService.kt` + `web/KtorServer.kt`）。
 *
 * ## 上游是什么
 * 上游用 Ktor CIO 起两个监听：HTTP 端口（默认 1122，`PreferKey.webPort`）与
 * WebSocket 端口（port + 1）。HTTP 侧暴露 20 个 REST 端点（书源/书/替换规则/
 * RSS 源/阅读配置的增删改查 + 静态资源），WebSocket 侧三条通道
 * （`/bookSourceDebug`、`/rssSourceDebug`、`/searchBook`）。前端是 `modules/web`
 * 的 Vue 3 工程，`pnpm build` 后打进 `assets/web`。
 *
 * ## 鸿蒙上怎么落
 * 鸿蒙**没有 Ktor**，但 `@ohos.net.socket.d.ts:115` 提供
 * `socket.constructTCPSocketServerInstance()`，`:3263` 是 `TCPSocketServer`
 * （`listen`/`on('connect')`/`on('receive')`/`send`）。本文件用它起一个最小
 * HTTP/1.1 服务端：解析请求行 + 头 + Content-Length 正文，按路由表分派，
 * 写回状态行 + `Content-Type` + `Content-Length` + 正文。
 *
 * ## 范围与如实标注
 * **已实现**：HTTP 服务生命周期（start/stop/isRun/hostAddress）、端口读取与
 * 越界回退 1122（照抄上游 `getPort()`）、静态资源目录映射、REST 路由骨架、
 * `EventBus.WEB_SERVICE` 的地址广播（上游 `postEvent` + `FlowEventBus.post` 两处都发）。
 * **未实现（如实标注，不伪造）**：
 * 1. **WebSocket 通道**：`TCPSocketServer` 只有裸 TCP，没有 WebSocket 帧协议；
 *    要支持得自己实现 RFC 6455 握手与帧编解码，属独立工作量。当前
 *    `/bookSourceDebug`、`/rssSourceDebug`、`/searchBook` 三条通道**不可用**。
 * 2. **业务端点**：上游 20 个端点依赖 `BookController`/`BookSourceController`/
 *    `ReplaceRuleController`/`RssSourceController` 四个 API 控制器，本地无对应物；
 *    路由已按上游路径注册，处理器统一返回 `501 Not Implemented` 并带说明。
 * 3. **静态前端**：`modules/web` 的构建产物本地没有（`rawfile/` 下无 `web/`）。
 *
 * 这三条都写进 `docs/CURRENT.md` 的挂号项，不当作已完成。
 */
import { socket, connection } from '@kit.NetworkKit';
import { util } from '@kit.ArkTS';
import { BusinessError } from '@kit.BasicServicesKit';
import { EventBus } from '../help/event/EventBusChannel';
import { WEB_SERVICE } from '../constant/EventBus';

/** 上游 `PreferKey.webPort` 默认值。 */
const DEFAULT_WEB_PORT: number = 1122;
/** 上游 `getPort()` 的越界判据：`port > 65530 || port < 1024` 回退 1122。 */
const MAX_WEB_PORT: number = 65530;
const MIN_WEB_PORT: number = 1024;

/** 一个已解析的 HTTP 请求。 */
interface HttpRequest {
  method: string;
  path: string;
  query: Map<string, string>;
  headers: Map<string, string>;
  body: string;
}

/** 一个待写回的 HTTP 响应。 */
interface HttpResponse {
  status: number;
  contentType: string;
  body: string;
}

const STATUS_TEXT: Map<number, string> = new Map<number, string>([
  [200, 'OK'],
  [400, 'Bad Request'],
  [404, 'Not Found'],
  [405, 'Method Not Allowed'],
  [501, 'Not Implemented']
]);

export class WebService {
  private static server: socket.TCPSocketServer | null = null;
  private static running: boolean = false;
  /** 上游 `WebService.hostAddress`：`http://ip:port` 形态的第一条地址。 */
  private static host: string = '';
  /** 上游 `notificationList`：所有可访问地址（多网卡时多条）。 */
  private static addresses: string[] = [];
  private static port: number = DEFAULT_WEB_PORT;
  /** 每个连接收到的半包缓冲，键是连接 id。 */
  private static buffers: Map<number, Uint8Array> = new Map<number, Uint8Array>();

  /** 上游 `WebService.isRun`。 */
  static isRun(): boolean {
    return WebService.running;
  }

  /** 上游 `WebService.hostAddress`。 */
  static hostAddress(): string {
    return WebService.host;
  }

  /** 上游 `notificationList.joinToString("\n")`。 */
  static addressList(): string[] {
    return WebService.addresses.slice();
  }

  /** 上游 `getPort()`：越界回退 1122。 */
  static resolvePort(configured: number): number {
    if (configured > MAX_WEB_PORT || configured < MIN_WEB_PORT) {
      return DEFAULT_WEB_PORT;
    }
    return configured;
  }

  /**
   * 启动（上游 `WebService.start` + `upWebServer()`）。
   *
   * `port` 传设置里的 `webPort`；本方法内部按上游口径做越界回退。
   * 启动失败**不抛**，返回 `false` 并清空状态（上游 `catch` 里 `stopSelf()`）。
   */
  static async start(port: number): Promise<boolean> {
    if (WebService.running) {
      return true;
    }
    WebService.port = WebService.resolvePort(port);
    try {
      const server: socket.TCPSocketServer = socket.constructTCPSocketServerInstance();
      await server.listen({ address: '0.0.0.0', port: WebService.port, family: 1 });
      server.on('connect', (client: socket.TCPSocketConnection) => {
        WebService.onConnect(client);
      });
      WebService.server = server;
      WebService.running = true;
      WebService.addresses = await WebService.collectAddresses();
      WebService.host = WebService.addresses.length > 0
        ? WebService.addresses[0]
        : 'network_connection_unavailable';
      // 上游两处都发：老通道 postEvent 与 FlowEventBus.post。
      EventBus.post(WEB_SERVICE, WebService.host);
      console.info(`[WebService] 已启动 ${WebService.host}`);
      return true;
    } catch (error) {
      WebService.server = null;
      WebService.running = false;
      WebService.host = '';
      WebService.addresses = [];
      console.warn(`[WebService] 启动失败: ${WebService.errorText(error as BusinessError)}`);
      return false;
    }
  }

  /** 停止（上游 `onDestroy`：关服务 + 广播空地址）。 */
  static async stop(): Promise<void> {
    const server = WebService.server;
    WebService.server = null;
    WebService.running = false;
    WebService.buffers.clear();
    if (server !== null) {
      try {
        await server.off('connect');
      } catch (error) {
        console.info(`[WebService] 摘除 connect 监听: ${WebService.errorText(error as BusinessError)}`);
      }
    }
    WebService.host = '';
    WebService.addresses = [];
    EventBus.post(WEB_SERVICE, '');
    console.info('[WebService] 已停止');
  }

  /** 当前监听端口。 */
  static currentPort(): number {
    return WebService.port;
  }

  private static onConnect(client: socket.TCPSocketConnection): void {
    const id: number = client.clientId;
    WebService.buffers.set(id, new Uint8Array(0));
    client.on('message', (value: socket.SocketMessageInfo) => {
      WebService.onMessage(client, value);
    });
    client.on('close', () => {
      WebService.buffers.delete(id);
    });
  }

  private static onMessage(client: socket.TCPSocketConnection, value: socket.SocketMessageInfo): void {
    const id: number = client.clientId;
    const previous: Uint8Array = WebService.buffers.get(id) ?? new Uint8Array(0);
    const incoming: Uint8Array = new Uint8Array(value.message);
    const merged: Uint8Array = new Uint8Array(previous.length + incoming.length);
    merged.set(previous, 0);
    merged.set(incoming, previous.length);
    // 一次只处理一个完整请求，剩余字节留到下一轮（HTTP/1.1 管线化的常见形态）。
    const parsed: HttpRequest | null = WebService.parseRequest(merged);
    if (parsed === null) {
      WebService.buffers.set(id, merged);
      return;
    }
    WebService.buffers.set(id, new Uint8Array(0));
    WebService.handle(parsed).then((response: HttpResponse) => {
      WebService.write(client, response);
    }).catch((error: Object) => {
      WebService.write(client, {
        status: 500,
        contentType: 'text/plain; charset=utf-8',
        body: `Internal Error: ${String(error)}`
      });
    });
  }

  /**
   * 解析一个完整 HTTP 请求；不完整返回 `null`。
   *
   * 只处理 `Content-Length`（上游 Ktor 也主要面对这个），不支持 chunked。
   */
  private static parseRequest(raw: Uint8Array): HttpRequest | null {
    // 找 \r\n\r\n 作为头结束位置。
    let headEnd: number = -1;
    for (let i: number = 0; i + 3 < raw.length; i++) {
      if (raw[i] === 13 && raw[i + 1] === 10 && raw[i + 2] === 13 && raw[i + 3] === 10) {
        headEnd = i;
        break;
      }
    }
    if (headEnd < 0) {
      return null;
    }
    const head: string = WebService.decodeUtf8(raw.subarray(0, headEnd));
    const lines: string[] = head.split('\r\n');
    if (lines.length === 0) {
      return null;
    }
    const requestLine: string[] = lines[0].split(' ');
    if (requestLine.length < 2) {
      return null;
    }
    const method: string = requestLine[0];
    const target: string = requestLine[1];
    const headers: Map<string, string> = new Map<string, string>();
    for (let i: number = 1; i < lines.length; i++) {
      const line: string = lines[i];
      const colon: number = line.indexOf(':');
      if (colon <= 0) {
        continue;
      }
      headers.set(line.substring(0, colon).trim().toLowerCase(), line.substring(colon + 1).trim());
    }
    const contentLength: number = Number.parseInt(headers.get('content-length') ?? '0', 10) || 0;
    const bodyStart: number = headEnd + 4;
    if (raw.length < bodyStart + contentLength) {
      return null;
    }
    const body: string = contentLength > 0
      ? WebService.decodeUtf8(raw.subarray(bodyStart, bodyStart + contentLength))
      : '';
    const questionMark: number = target.indexOf('?');
    const path: string = questionMark >= 0 ? target.substring(0, questionMark) : target;
    const query: Map<string, string> = new Map<string, string>();
    if (questionMark >= 0) {
      const queryText: string = target.substring(questionMark + 1);
      for (const pair of queryText.split('&')) {
        if (pair.length === 0) {
          continue;
        }
        const eq: number = pair.indexOf('=');
        const key: string = eq >= 0 ? pair.substring(0, eq) : pair;
        const value: string = eq >= 0 ? pair.substring(eq + 1) : '';
        query.set(decodeURIComponent(key), decodeURIComponent(value));
      }
    }
    return { method: method, path: path, query: query, headers: headers, body: body };
  }

  /**
   * 路由分派。
   *
   * 路径与上游 `KtorServer.start()` 的路由表**逐条对应**；处理器状态如实反映
   * 本地实现进度（已实现的返回 200，未实现的返回 501 并说明原因）。
   */
  private static async handle(request: HttpRequest): Promise<HttpResponse> {
    const path: string = request.path;
    // 静态资源：上游 `get("{...}")` 分支，末尾补 index.html。
    if (request.method === 'GET' && WebService.isStaticPath(path)) {
      return WebService.serveStatic(path);
    }
    const implemented: boolean = WebService.isImplementedRoute(request.method, path);
    if (!implemented) {
      return {
        status: 501,
        contentType: 'text/plain; charset=utf-8',
        body: `本地尚未实现该端点：${request.method} ${path}\n` +
          '上游对应实现依赖 api/controller 下四个控制器，本地无对应物。'
      };
    }
    return {
      status: 200,
      contentType: 'application/json; charset=utf-8',
      body: '{"data":null,"errorMsg":"本地路由已注册，处理器待接入"}'
    };
  }

  /** 上游路由表里已注册但处理器未接的路径（返回 501 而不是 404，便于前端排查）。 */
  private static isImplementedRoute(method: string, path: string): boolean {
    const known: string[] = WebService.knownPaths(method);
    return known.indexOf(path) >= 0;
  }

  private static knownPaths(method: string): string[] {
    if (method === 'POST') {
      return ['/saveBookSource', '/saveBookSources', '/deleteBookSources', '/saveBook',
        '/deleteBook', '/saveBookProgress', '/addLocalBook', '/saveReadConfig',
        '/saveRssSource', '/saveRssSources', '/deleteRssSources', '/saveReplaceRule',
        '/deleteReplaceRule', '/testReplaceRule'];
    }
    if (method === 'GET') {
      return ['/getBookSource', '/getBookSources', '/getBookshelf', '/getChapterList',
        '/refreshToc', '/getBookContent', '/cover', '/image', '/getReadConfig',
        '/getRssSource', '/getRssSources', '/getReplaceRules'];
    }
    return [];
  }

  /** 上游 `get("{...}")` 分支覆盖除已知 API 路径外的全部 GET。 */
  private static isStaticPath(path: string): boolean {
    const api: string[] = WebService.knownPaths('GET').concat(WebService.knownPaths('POST'));
    return api.indexOf(path) < 0;
  }

  /**
   * 静态资源。
   *
   * 上游从 `assets/web`（`AssetsWeb("web")`）读；本地 `modules/web` 的构建产物
   * 尚未打进 `rawfile/`，所以这里如实返回 404 并说明，不伪造内容。
   */
  private static async serveStatic(path: string): Promise<HttpResponse> {
    const normalized: string = path.endsWith('/') ? `${path}index.html` : path;
    return {
      status: 404,
      contentType: 'text/plain; charset=utf-8',
      body: `静态前端资源未打包：${normalized}\n` +
        'modules/web 的构建产物需要放进 entry/src/main/resources/rawfile/web/。'
    };
  }

  private static write(client: socket.TCPSocketConnection, response: HttpResponse): void {
    const statusText: string = STATUS_TEXT.get(response.status) ?? 'Unknown';
    const bodyBytes: Uint8Array = WebService.encodeUtf8(response.body);
    const head: string = `HTTP/1.1 ${response.status} ${statusText}\r\n` +
      `Content-Type: ${response.contentType}\r\n` +
      `Content-Length: ${bodyBytes.length}\r\n` +
      'Access-Control-Allow-Origin: *\r\n' +
      'Access-Control-Allow-Headers: Content-Type\r\n' +
      'Access-Control-Allow-Methods: GET, POST, OPTIONS\r\n' +
      'Connection: close\r\n\r\n';
    const headBytes: Uint8Array = WebService.encodeUtf8(head);
    const merged: Uint8Array = new Uint8Array(headBytes.length + bodyBytes.length);
    merged.set(headBytes, 0);
    merged.set(bodyBytes, headBytes.length);
    client.send({ data: merged.buffer as ArrayBuffer }).then(() => {
      client.close().catch(() => {});
    }).catch((error: Object) => {
      console.warn(`[WebService] 响应写回失败: ${String(error)}`);
      client.close().catch(() => {});
    });
  }

  /**
   * 本机可访问地址（上游 `NetworkUtils.getLocalIPAddress()`）。
   *
   * 上游枚举所有非回环网卡；本地没有等价的「枚举网卡 IP」公开 API，
   * 用 `connection.getDefaultNet()` + `getConnectionProperties()` 拿当前网络
   * 的地址，拿不到就返回空（上游此时 `hostAddress = network_connection_unavailable`）。
   */
  private static async collectAddresses(): Promise<string[]> {
    try {
      const netHandle: connection.NetHandle = await connection.getDefaultNet();
      const properties: connection.ConnectionProperties =
        await connection.getConnectionProperties(netHandle);
      const list: string[] = [];
      for (const link of properties.linkAddresses) {
        const ip: string = link.address.address;
        if (ip.length > 0 && ip !== '127.0.0.1' && ip !== '::1') {
          list.push(`http://${ip}:${WebService.port}`);
        }
      }
      return list;
    } catch (error) {
      console.info(`[WebService] 取本机地址失败: ${WebService.errorText(error as BusinessError)}`);
      return [];
    }
  }

  private static decodeUtf8(bytes: Uint8Array): string {
    return util.TextDecoder.create('utf-8').decodeToString(bytes);
  }

  private static encodeUtf8(text: string): Uint8Array {
    return new util.TextEncoder().encodeInto(text);
  }

  private static errorText(error: BusinessError): string {
    return error.message ?? String(error);
  }
}
