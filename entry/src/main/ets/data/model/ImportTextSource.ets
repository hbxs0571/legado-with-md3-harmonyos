/**
 * 批量导入的文本获取与分类，五个 Import 容器共用。
 *
 * 上游五个 Import ViewModel 的 `importSourceAwait(text)` 是同一个骨架：
 *   when {
 *     text.isJsonObject() -> 单条
 *     text.isJsonArray()  -> 多条
 *     text.isAbsUrl()     -> importSourceUrl(text)
 *     text.isUri()        -> 递归读本地文件
 *     else                -> throw NoStackTraceException(getString(R.string.wrong_format))
 *   }
 * 其中 `importSourceUrl` 五份完全一致：
 *   if (url.endsWith("#requestWithoutUA")) { url(去掉后缀); header(AppConst.UA_NAME, "null") }
 * 这段差异只在于「拿到文本之后怎么解析」，所以取文本与分类放在这里共用，
 * 各容器只实现自己的解析与查重。
 *
 * 上游 `isJsonObject` / `isJsonArray` / `isAbsUrl` / `isUri` 的判定在
 * `utils/StringExtensions.kt`：isJsonObject 是 trim 后以 `{` 开头且能 parse 成对象，
 * isJsonArray 是 trim 后以 `[` 开头且能 parse 成数组，isAbsUrl 只认 http/https 前缀，
 * isUri 认 `content://` / `file://` 前缀。这里逐条照抄。
 */
import { util } from '@kit.ArkTS';
import { fileIo } from '@kit.CoreFileKit';
import { SourceHttp } from '../../bookSource/SourceHttp';

/** 文本分类结果。 */
export enum ImportTextKind {
  JsonObject = 'JsonObject',
  JsonArray = 'JsonArray',
  Url = 'Url',
  Uri = 'Uri',
  Unknown = 'Unknown'
}

/** 上游 `AppConst.UA_NAME`。 */
const UA_NAME = 'User-Agent';
/** 上游 `#requestWithoutUA` 后缀：请求时把 UA 写成 "null"。 */
const NO_UA_SUFFIX = '#requestWithoutUA';
/** 上游 `R.string.wrong_format`。 */
export const WRONG_FORMAT = '格式不对';

export class ImportTextSource {
  /** 对齐上游 `text.isAbsUrl()`：只认 http/https。 */
  static isAbsUrl(text: string): boolean {
    const trimmed = text.trim();
    return trimmed.startsWith('http://') || trimmed.startsWith('https://');
  }

  /** 对齐上游 `text.isUri()`：content:// 与 file:// 两种。 */
  static isUri(text: string): boolean {
    const trimmed = text.trim();
    return trimmed.startsWith('content://') || trimmed.startsWith('file://');
  }

  /** 对齐上游 `text.isJsonObject()`：trim 后以 `{` 开头且能 parse。 */
  static isJsonObject(text: string): boolean {
    const trimmed = text.trim();
    if (!trimmed.startsWith('{')) {
      return false;
    }
    try {
      JSON.parse(trimmed);
      return true;
    } catch (_) {
      return false;
    }
  }

  /** 对齐上游 `text.isJsonArray()`：trim 后以 `[` 开头且能 parse。 */
  static isJsonArray(text: string): boolean {
    const trimmed = text.trim();
    if (!trimmed.startsWith('[')) {
      return false;
    }
    try {
      JSON.parse(trimmed);
      return true;
    } catch (_) {
      return false;
    }
  }

  /** 分类；顺序与上游 when 分支一致（对象 → 数组 → URL → URI）。 */
  static classify(text: string): ImportTextKind {
    if (ImportTextSource.isJsonObject(text)) {
      return ImportTextKind.JsonObject;
    }
    if (ImportTextSource.isJsonArray(text)) {
      return ImportTextKind.JsonArray;
    }
    if (ImportTextSource.isAbsUrl(text)) {
      return ImportTextKind.Url;
    }
    if (ImportTextSource.isUri(text)) {
      return ImportTextKind.Uri;
    }
    return ImportTextKind.Unknown;
  }

  /**
   * 按地址取文本，对齐上游 `importSourceUrl`：
   * `#requestWithoutUA` 后缀截掉后把 UA 写成 "null"。
   *
   * 上游用 `okHttpClient.newCallResponseBody{}.decompressed().text()`，本地走
   * `SourceHttp.getClient().execute(...)`（同一套引擎 HTTP 栈，带 cookie jar 与解压）。
   * 与 `pages/ProfileSubPages.ets` 里字典规则页既有的在线导入写法同口径。
   */
  static async fetchText(url: string): Promise<string> {
    let target = url.trim();
    const headers: Record<string, string> = {};
    if (target.endsWith(NO_UA_SUFFIX)) {
      target = target.substring(0, target.length - NO_UA_SUFFIX.length);
      headers[UA_NAME] = 'null';
    }
    const response = await SourceHttp.getClient().execute({
      url: target,
      method: 'GET',
      headers: headers,
      useCookieJar: false
    });
    if (!response.success || response.statusCode < 200 || response.statusCode >= 300) {
      throw new Error(`HTTP ${response.statusCode} ${response.error ?? ''}`.trim());
    }
    return response.body;
  }

  /**
   * 读本地文件文本，对齐上游 `text.toUri().readText(appCtx)`。
   * 上游是 `ContentResolver.openInputStream` + 解码；本地用 fileIo 读同一条 URI。
   */
  static readUriText(uri: string): string {
    const file = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
    try {
      const stat = fileIo.statSync(file.fd);
      if (stat.size <= 0) {
        return '';
      }
      const buffer = new ArrayBuffer(stat.size);
      fileIo.readSync(file.fd, buffer);
      return new util.TextDecoder('utf-8').decodeToString(new Uint8Array(buffer));
    } finally {
      fileIo.closeSync(file);
    }
  }

  /**
   * 把任意输入解析成文本：URL 先下载、URI 先读文件，其余原样返回。
   * 五份上游代码里这是递归的两步（`importSourceAwait` 遇到 url/uri 会重新进来一次），
   * 这里收成一个循环，避免递归深度不受控。
   */
  static async resolveText(raw: string): Promise<string> {
    let current = raw.trim();
    // 上游靠递归处理「URL 返回的还是 URL」这种情况；这里限三次，超过按格式不对。
    for (let depth = 0; depth < 3; depth++) {
      const kind = ImportTextSource.classify(current);
      if (kind === ImportTextKind.Url) {
        current = (await ImportTextSource.fetchText(current)).trim();
        continue;
      }
      if (kind === ImportTextKind.Uri) {
        current = ImportTextSource.readUriText(current).trim();
        continue;
      }
      return current;
    }
    throw new Error(WRONG_FORMAT);
  }
}
