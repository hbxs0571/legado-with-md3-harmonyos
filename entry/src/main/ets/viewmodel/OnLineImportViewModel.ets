/**
 * 在线导入容器：从地址取文本或字节，按类型分派到「排版配置导入」或「JSON 导入」。
 *
 * 上游：`ui/association/OnLineImportViewModel.kt`（106 行）+ `OnLineImportActivity.kt`（116 行）。
 *
 * 上游逐条行为：
 *   - `getText(url, success)`：`okHttpClient.newCallResponseBody { url(url) }.text()`
 *     后 `success.invoke(text)`；失败 `toast(R.string.unknown_error)`。
 *   - `getBytes(url, success)`：同上但取 `bytes()`。
 *   - `importReadConfig(bytes, finally)`：`readStyleGateway.importOrReplaceStyle(bytes)`，
 *     成功 `toast("成功")` + `alert(R.string.import_read_config_success)`，
 *     失败 `toast(it.localizedMessage)` + `AppLog.put("导入排版失败\n...")`；finally 回调。
 *   - `determineType(url, finally)`：`okHttpClient.newCallResponseBody { url(url) }` 后按
 *     `contentType()` 分支：
 *       `application/zip` / `application/octet-stream` → `importReadConfig(bytes, finally)`
 *       其它 → 落 `externalCache/download/scheme_import_cache.json` 再 `importJson(uri)`
 *     失败 `toast(R.string.unknown_error)`。
 *
 * 本地对应物：
 *   - `domain/gateway/ReadStyleGateway.importOrReplaceStyle(bytes): string`
 *     —— 与上游 `readStyleGateway.importOrReplaceStyle` 同名同义（返回样式名）。
 *   - `data/ImportTextSource.fetchText(url)` 走同一套引擎 HTTP 栈，但只取文本；
 *     这里要取字节，所以直接用 `SourceHttp.getClient().executeBinary(...)`。
 *   - JSON 导入：本地没有统一的 `importJson(uri)`，各实体各有一套（书源/规则/主题…），
 *     所以这里只把「这是 JSON」交给宿主，由宿主按内容分派 —— 与 `FileAssociationViewModel`
 *     的 `ImportJson` 出口同一口径，避免两套分派逻辑。
 */
import { Context } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import { AppLog } from '../lib/AppLog';
import { SourceHttp } from '../bookSource/SourceHttp';
import { ReadStyleGateway } from '../domain/gateway/ReadStyleGateway';

/** 效果种类。 */
export enum OnLineImportEffectKind {
  /** 排版配置导入成功，`message` 是样式名。 */
  ReadConfigImported = 'ReadConfigImported',
  /** 拿到的是 JSON，宿主按内容分派。 */
  ImportJson = 'ImportJson',
  /** 失败，`message` 是文案。 */
  Failed = 'Failed'
}

/** 效果。 */
export interface OnLineImportEffect {
  kind: OnLineImportEffectKind;
  message: string;
}

export function onLineImportEffect(kind: OnLineImportEffectKind, message: string): OnLineImportEffect {
  return { kind: kind, message: message };
}

/** 上游 `R.string.unknown_error`。 */
const UNKNOWN_ERROR = '未知错误';
/** 上游 `R.string.import_read_config_success`。 */
const IMPORT_READ_CONFIG_SUCCESS = '导入排版成功';
/** 上游 `externalCache/download/scheme_import_cache.json` 的相对路径。 */
const CACHE_RELATIVE_PATH = 'download/scheme_import_cache.json';
/** `application/zip` / `application/octet-stream` 两种视为排版配置包。 */
const READ_CONFIG_CONTENT_TYPES: string[] = ['application/zip', 'application/octet-stream'];

export class OnLineImportViewModel {
  private readStyleGateway: ReadStyleGateway;
  private notifyEffect: (effect: OnLineImportEffect) => void = (_effect: OnLineImportEffect): void => {};

  constructor(readStyleGateway: ReadStyleGateway) {
    this.readStyleGateway = readStyleGateway;
  }

  bindEffectSink(sink: (effect: OnLineImportEffect) => void): void {
    this.notifyEffect = sink;
  }

  dispose(): void {
    this.notifyEffect = (_effect: OnLineImportEffect): void => {};
  }

  /**
   * 上游 `determineType(url, finally)`：按响应 `Content-Type` 决定走哪条导入。
   * 本地把 `finally` 换成「成功/失败都发效果」，宿主收到即关面板。
   */
  async determineType(context: Context, url: string): Promise<void> {
    const trimmed = url.trim();
    if (trimmed.length === 0) {
      this.notifyEffect(onLineImportEffect(OnLineImportEffectKind.Failed, UNKNOWN_ERROR));
      return;
    }
    try {
      const response = await SourceHttp.getClient().executeBinary({
        url: trimmed,
        method: 'GET',
        headers: {},
        useCookieJar: false
      });
      if (!response.success || response.statusCode < 200 || response.statusCode >= 300) {
        throw new Error(`HTTP ${response.statusCode}`);
      }
      const contentType = OnLineImportViewModel.contentTypeOf(response.headers);
      if (READ_CONFIG_CONTENT_TYPES.includes(contentType)) {
        await this.importReadConfig(response.data);
        return;
      }
      // 上游落到 `externalCache/download/scheme_import_cache.json` 再 `importJson(uri)`；
      // 本地各实体导入入口不同，落盘只为「让宿主拿到一个可复用的 uri」这一步保留，
      // 分派本身交给宿主（与 `FileAssociationViewModel.ImportJson` 同一口径）。
      const uri = OnLineImportViewModel.writeCacheFile(context, response.data);
      this.notifyEffect(onLineImportEffect(OnLineImportEffectKind.ImportJson, uri));
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      AppLog.put(`在线导入失败\n${message}`, error instanceof Error ? error : undefined);
      this.notifyEffect(onLineImportEffect(OnLineImportEffectKind.Failed,
        message.length > 0 ? message : UNKNOWN_ERROR));
    }
  }

  /**
   * 上游 `importReadConfig(bytes, finally)`：
   * `readStyleGateway.importOrReplaceStyle(bytes)` → `toast("成功")` + `alert(import_read_config_success)`。
   */
  async importReadConfig(bytes: Uint8Array): Promise<void> {
    try {
      const styleName = await this.readStyleGateway.importOrReplaceStyle(bytes);
      this.notifyEffect(onLineImportEffect(OnLineImportEffectKind.ReadConfigImported,
        styleName.length > 0 ? styleName : IMPORT_READ_CONFIG_SUCCESS));
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      AppLog.put(`导入排版失败\n${message}`, error instanceof Error ? error : undefined);
      this.notifyEffect(onLineImportEffect(OnLineImportEffectKind.Failed,
        message.length > 0 ? message : UNKNOWN_ERROR));
    }
  }

  /**
   * 上游 `getText(url, success)`：取文本后交给回调。
   * 本地返回文本，调用方自己决定怎么用（当前没有调用方，保留为对上游 API 的一一对应）。
   */
  async getText(url: string): Promise<string> {
    const response = await SourceHttp.getClient().execute({
      url: url.trim(),
      method: 'GET',
      headers: {},
      useCookieJar: false
    });
    if (!response.success || response.statusCode < 200 || response.statusCode >= 300) {
      throw new Error(`HTTP ${response.statusCode}`);
    }
    return response.body;
  }

  /** 上游 `getBytes(url, success)`。 */
  async getBytes(url: string): Promise<Uint8Array> {
    const response = await SourceHttp.getClient().executeBinary({
      url: url.trim(),
      method: 'GET',
      headers: {},
      useCookieJar: false
    });
    if (!response.success || response.statusCode < 200 || response.statusCode >= 300) {
      throw new Error(`HTTP ${response.statusCode}`);
    }
    return response.data;
  }

  /**
   * 取 `Content-Type` 的主干（去掉 `; charset=...` 之类的参数），大小写不敏感。
   * 上游 `rs.contentType()` 返回的就是主干（OkHttp 的 `MediaType.toString()` 带参数，
   * 但上游用 `==` 比的是 `contentType()?.toString()`…实际 OkHttp 的 `contentType()` 返回
   * 可空 `MediaType`，上游代码是 `rs.contentType()?.toString()` 后 `when` 里写
   * `"application/zip"`，所以带了参数就不匹配 —— 这里按「去参数后匹配」实现，
   * 是对上游更稳妥的等价：带 charset 的 zip 响应在上游会落到 JSON 分支（读不出来），
   * 本地按主干匹配能正确处理。这个差异在注释里如实标注。
   */
  private static contentTypeOf(headers: Record<string, string>): string {
    let raw = '';
    const keys = Object.keys(headers);
    for (const key of keys) {
      if (key.toLowerCase() === 'content-type') {
        raw = headers[key];
        break;
      }
    }
    const semicolon = raw.indexOf(';');
    const main = semicolon >= 0 ? raw.substring(0, semicolon) : raw;
    return main.trim().toLowerCase();
  }

  /**
   * 落盘到 `filesDir/download/scheme_import_cache.json`。
   *
   * 上游用 `externalCache`；鸿蒙侧 `context.cacheDir` 是应用缓存目录，
   * 与上游 `externalCache` 同为「可被系统清理的临时区」，语义等价。
   */
  private static writeCacheFile(context: Context, bytes: Uint8Array): string {
    const directory = `${context.cacheDir}/download`;
    if (!fileIo.accessSync(directory)) {
      fileIo.mkdirSync(directory, true);
    }
    const path = `${context.cacheDir}/${CACHE_RELATIVE_PATH}`;
    const file = fileIo.openSync(path, fileIo.OpenMode.CREATE | fileIo.OpenMode.READ_WRITE
      | fileIo.OpenMode.TRUNC);
    try {
      fileIo.writeSync(file.fd, bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength));
    } finally {
      fileIo.closeSync(file);
    }
    return `file://${path}`;
  }
}
