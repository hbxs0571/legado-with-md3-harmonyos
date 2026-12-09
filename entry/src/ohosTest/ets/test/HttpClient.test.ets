import { describe, expect, it } from '@ohos/hypium';
import { rcp } from '@kit.RemoteCommunicationKit';
import {
  defaultHttpTimeout,
  findHeaderKey,
  HttpClient,
  HttpError,
  HttpSessionOptions,
  HttpTextResponse,
  HttpTimeout,
  HTTP_CONNECT_TIMEOUT_MS,
  HTTP_MAX_CONNECTIONS_PER_HOST,
  HTTP_MAX_REDIRECTS,
  HTTP_MAX_TOTAL_CONNECTIONS,
  HTTP_TRANSFER_TIMEOUT_MS,
  longHttpTimeout,
  parseProxy,
  toWebProxy,
  unlimitedHttpTimeout
} from '../../../main/ets/net/HttpClient';

/**
 * 批10（网络收口）回归护栏：确认 `net/HttpClient` 的三层都真的成立。
 *
 * 分三段，各测一件不同的事：
 * 1. 纯函数段 —— 代理串解析、头名大小写、三个超时预设。这些错了不会报错，
 *    只会让代理悄悄失效、让 UA 重复写两遍，所以必须逐值断言。
 * 2. 真实网络段 —— 直连 `https://www.example.com`。这段是整个批10 的实质验收：
 *    会话能建、TLS 能通、`fetchText` 能把字节读成字符串、重定向后的地址能取到。
 *    **它需要设备联网**；离线时会失败，那说明环境不满足，不是实现有问题。
 * 3. 语义段 —— 非 2xx 不抛（rcp 原生行为，上游 OkHttp 同）、`ensureSuccess` 才抛、
 *    `HttpError` 带上状态码与正文。这一条是「错误归一」的落点。
 *
 * 用例不碰 UI，也不依赖任何登录态与第三方凭据（WebDAV / AI / 云 TTS 要真账号，
 * 不能塞进自动化）。
 */

/** 直连验收用的地址：IANA 保留域名，体积极小，长期稳定。 */
const REACHABLE_URL: string = 'https://www.example.com';

/** 404 验收用的地址：同域下的不存在路径，不会真的 404 之外还跳转。 */
const MISSING_URL: string = 'https://www.example.com/legado-harmonyos-not-found';

export default function httpClientTest(): void {
  describe('HttpClient', () => {
    it('parseProxy_recognises_scheme_host_port', 0, () => {
      const http = parseProxy('http://127.0.0.1:7890');
      expect(http !== undefined).assertTrue();
      if (http !== undefined) {
        expect(http.type).assertEqual('http');
        expect(http.host).assertEqual('127.0.0.1');
        expect(http.port).assertEqual(7890);
        expect(http.username === undefined).assertTrue();
      }

      const socks = parseProxy('socks5://10.0.0.2:1080');
      expect(socks !== undefined).assertTrue();
      if (socks !== undefined) {
        expect(socks.type).assertEqual('socks5');
        expect(socks.port).assertEqual(1080);
      }
    });

    it('parseProxy_splits_trailing_credentials', 0, () => {
      // 上游格式是 `type://host:port@user@pass`，账号密码挂在第一个 @ 之后。
      const parsed = parseProxy('http://proxy.example:8080@alice@s3cret');
      expect(parsed !== undefined).assertTrue();
      if (parsed !== undefined) {
        expect(parsed.host).assertEqual('proxy.example');
        expect(parsed.port).assertEqual(8080);
        expect(parsed.username).assertEqual('alice');
        expect(parsed.password).assertEqual('s3cret');
      }
    });

    it('parseProxy_rejects_empty_and_malformed', 0, () => {
      expect(parseProxy(undefined) === undefined).assertTrue();
      expect(parseProxy('') === undefined).assertTrue();
      expect(parseProxy('   ') === undefined).assertTrue();
      expect(parseProxy('127.0.0.1:7890') === undefined).assertTrue();
      expect(parseProxy('http://127.0.0.1') === undefined).assertTrue();
    });

    it('toWebProxy_puts_credentials_into_userinfo', 0, () => {
      const plain = toWebProxy({ type: 'http', host: 'h', port: 1 });
      expect(plain.url).assertEqual('http://h:1');

      const authed = toWebProxy({ type: 'socks5', host: 'h', port: 2, username: 'u', password: 'p' });
      expect(authed.url).assertEqual('socks5://u:p@h:2');
    });

    it('findHeaderKey_is_case_insensitive_and_returns_real_key', 0, () => {
      const headers: rcp.RequestHeaders = {};
      headers['user-agent'] = 'x';
      headers['Accept'] = 'y';
      expect(findHeaderKey(headers, 'User-Agent')).assertEqual('user-agent');
      expect(findHeaderKey(headers, 'ACCEPT')).assertEqual('Accept');
      expect(findHeaderKey(headers, 'X-Missing') === undefined).assertTrue();
    });

    it('timeout_presets_match_upstream_values', 0, () => {
      const normal: HttpTimeout = defaultHttpTimeout();
      expect(normal.connectMs).assertEqual(HTTP_CONNECT_TIMEOUT_MS);
      expect(normal.transferMs).assertEqual(HTTP_TRANSFER_TIMEOUT_MS);

      const long: HttpTimeout = longHttpTimeout();
      expect(long.connectMs).assertEqual(HTTP_CONNECT_TIMEOUT_MS);
      expect(long.transferMs).assertEqual(120000);

      // 0 表示不限：对应上游 AI 客户端 `readTimeout(0).callTimeout(0)`。
      const endless: HttpTimeout = unlimitedHttpTimeout();
      expect(endless.transferMs).assertEqual(0);

      expect(HTTP_MAX_CONNECTIONS_PER_HOST).assertEqual(6);
      expect(HTTP_MAX_TOTAL_CONNECTIONS).assertEqual(64);
      expect(HTTP_MAX_REDIRECTS).assertEqual(20);
    });

    it('shared_returns_same_session_and_does_not_leak_derived_count', 0, () => {
      const first = HttpClient.shared();
      const second = HttpClient.shared();
      expect(first === second).assertTrue();
      // 单例不属于派生会话，计数必须仍是 0，否则排障看不出真正的泄漏。
      expect(HttpClient.activeDerivedSessions()).assertEqual(0);
    });

    it('derived_sessions_are_counted_and_released', 0, () => {
      const before = HttpClient.activeDerivedSessions();
      const options: HttpSessionOptions = { name: 'test-derived' };
      const a = HttpClient.createSession(options);
      const b = HttpClient.createSession(options);
      expect(HttpClient.activeDerivedSessions()).assertEqual(before + 2);
      HttpClient.close(a);
      HttpClient.close(b);
      expect(HttpClient.activeDerivedSessions()).assertEqual(before);
    });

    it('fetchText_reads_real_https_body', 0, async () => {
      const response: HttpTextResponse = await HttpClient.fetchText(REACHABLE_URL, 'GET');
      expect(response.statusCode).assertEqual(200);
      expect(response.text.length > 0).assertTrue();
      // 内容断言不用整串相等：example.com 的正文随版本变，只认标题这个稳定特征。
      expect(response.text.indexOf('Example Domain') >= 0).assertTrue();
      expect(response.effectiveUrl.indexOf('example.com') >= 0).assertTrue();
    });

    it('non_2xx_does_not_throw_but_ensureSuccess_does', 0, async () => {
      const response: HttpTextResponse = await HttpClient.fetchText(MISSING_URL, 'GET');
      expect(response.statusCode).assertEqual(404);

      // 同一份响应经 ensureSuccess 必须抛 HttpError，并带上状态码与正文。
      const raw = await HttpClient.shared().fetch(HttpClient.buildRequest(MISSING_URL, 'GET'));
      let caught: HttpError | undefined = undefined;
      try {
        HttpClient.ensureSuccess(raw, '测试请求');
      } catch (error) {
        caught = error as HttpError;
      }
      expect(caught !== undefined).assertTrue();
      if (caught !== undefined) {
        expect(caught.statusCode).assertEqual(404);
        expect(caught.url.indexOf('example.com') >= 0).assertTrue();
        expect(caught.message.indexOf('测试请求') >= 0).assertTrue();
      }
    });
  });
}
