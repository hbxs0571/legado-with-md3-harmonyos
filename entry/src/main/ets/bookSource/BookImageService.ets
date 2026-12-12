// 在线书正文图片缓存（第十一表 F-5/F-6）：对齐上游 help/book/BookHelp.kt 的图片三段式。
//
// 上游链路：BookContent.kt:244 `HtmlFormatter.formatKeepImg(content, rUrl)` 保留正文里的 <img>，
// 随后 BookHelp.flowImages(:348-356) 用 AppPattern.imgPattern 抽出 src 并拼成绝对地址，
// saveImages(:379-409) 并发下载，getImageFile(:653-654) 以 `MD5Utils.md5Encode16(src)` 命名落盘。
//
// 本地此前只有 EPUB/PDF 导入产出的 `[[EPUB_IMAGE:...]]` 标记，在线书的 <img> 从未被下载，
// 所以缓存页的章节进度只能给「下载正文」一档（F-5 恒 undefined、F-6 缺三档）。
// 本文件补齐抓取与落盘，供下载队列上报 IMAGES 阶段进度。
import { fileIo } from '@kit.CoreFileKit';
import { util, url } from '@kit.ArkTS';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { Book, BookChapter } from '../model/Book';
import { AppLog } from '../lib/AppLog';
import { ImageProgressListener } from '../data/model/OnlineBookProvider';
import { SourceHttp } from './SourceHttp';

/** 与上游 `AppPattern.imgPattern` 同一写法，也与本地 `ReaderBodyOnlyFilter.IMG_PATTERN` 一致。 */
const IMG_PATTERN: RegExp = new RegExp('<img[^>]*src="([^"]*(?:"[^>]+\\})?)"[^>]*>', 'g');
/**
 * 图片源串里「地址」与「逐图参数」的分隔符，与上游 `AnalyzeUrl.paramPattern` 同形
 * （`legado-with-MD3/app/src/main/java/io/legado/app/model/analyzeRule/AnalyzeUrl.kt:799`）：
 * 逗号后必须紧跟 `{`，地址里含逗号的防盗链参数不会被误切。
 */
const IMAGE_PARAM_SEPARATOR: RegExp = /\s*,\s*(?=\{)/;
/** 上游 `SourceImageDecoder.MAX_BYTES = 8 * 1024 * 1024`：超过这个体积的图片直接判失败。 */
const MAX_IMAGE_BYTES: number = 8 * 1024 * 1024;
/** 图片子目录名，对齐上游 `cacheImageFolderName`。 */
const IMAGE_DIR: string = 'images';

export class BookImageService {
  /**
   * 抽出正文里所有图片的绝对地址，对齐上游 `BookHelp.flowImages`。
   * 上游对每个 match 取 `groupValues[1]`，空则跳过，再 `NetworkUtils.getAbsoluteURL(chapter.url, src)`。
   */
  static flowImages(chapterUrl: string, content: string): string[] {
    const result: string[] = [];
    IMG_PATTERN.lastIndex = 0;
    let match: RegExpExecArray | null = IMG_PATTERN.exec(content);
    while (match !== null) {
      const raw = match[1] ?? '';
      if (raw.length > 0) {
        const absolute = BookImageService.absoluteUrl(chapterUrl, raw);
        // 上游 getAbsoluteURL 对 `javascript:` 开头返回空串，这里同样过滤掉。
        if (absolute.length > 0) {
          result.push(absolute);
        }
      }
      match = IMG_PATTERN.exec(content);
    }
    IMG_PATTERN.lastIndex = 0;
    return result;
  }

  /** 图片张数，对齐上游 `BookHelp.countImagesInContent`。 */
  static countImages(chapterUrl: string, content: string): number {
    return BookImageService.flowImages(chapterUrl, content).length;
  }

  /**
   * 把相对地址拼成绝对地址，对齐上游 `NetworkUtils.getAbsoluteURL`（NetworkUtils.kt:166-195）。
   * 判据逐条照抄：base 为空 → trim 后原样；data URL → 原样；`javascript` 开头 → 空串；
   * 已是绝对 URL → 原样；否则按 base 解析（`.`/`..` 归一化），解析失败退回 trim 值。
   */
  static absoluteUrl(baseUrl: string, relativePath: string): string {
    const trimmed = relativePath.trim();
    if (baseUrl.length === 0) {
      return trimmed;
    }
    if (trimmed.length === 0) {
      return trimmed;
    }
    if (trimmed.startsWith('data:')) {
      return trimmed;
    }
    if (trimmed.startsWith('javascript')) {
      return '';
    }
    if (/^[a-zA-Z][a-zA-Z0-9+.-]*:/.test(trimmed)) {
      return trimmed;
    }
    // 上游 baseURL 取 `substringBefore(",")`：chapter.url 可能是逗号分隔的多段。
    const commaIndex = baseUrl.indexOf(',');
    const basePart = commaIndex >= 0 ? baseUrl.substring(0, commaIndex) : baseUrl;
    try {
      return new url.URL(trimmed, basePart).toString();
    } catch (error) {
      AppLog.put(`图片地址拼接失败 ${error instanceof Error ? error.message : String(error)}`);
      return trimmed;
    }
  }

  /**
   * 图片缓存目录。
   * 上游分两级（`bookImageDir` 书级 + `chapterImageDir` 章节级），本地正文按单文件 `.nb` 存、没有章节目录，
   * 所以取书级目录；文件名用 src 的 md5，同一张图跨章节自然复用，与上游语义一致。
   */
  static imageDirOf(cacheDir: string): string {
    const dir = `${cacheDir}/${IMAGE_DIR}`;
    try {
      if (!fileIo.accessSync(dir)) {
        fileIo.mkdirSync(dir, true);
      }
    } catch (error) {
      AppLog.put(`创建图片缓存目录失败 ${error instanceof Error ? error.message : String(error)}`);
    }
    return dir;
  }

  /**
   * 图片文件名，对齐上游 `getImageFile(dir, src) = File(dir, "${md5Encode16(src)}.${getImageSuffix(src)}")`。
   * `md5Encode16` 是 32 位 MD5 的第 8~24 个字符（`MD5Utils.kt:21-25`）。
   */
  static imageFileOf(dir: string, src: string): string {
    return `${dir}/${BookImageService.md5Encode16(src)}.${BookImageService.imageSuffixOf(src)}`;
  }

  /** 32 位 MD5 取中间 16 位，对齐上游 `MD5Utils.md5Encode16`。 */
  private static md5Encode16(text: string): string {
    try {
      const md = cryptoFramework.createMd('MD5');
      md.updateSync({ data: new Uint8Array(new util.TextEncoder().encodeInto(text)) });
      const bytes = md.digestSync().data;
      let hex = '';
      for (let index = 0; index < bytes.length; index++) {
        hex += bytes[index].toString(16).padStart(2, '0');
      }
      return hex.length >= 24 ? hex.substring(8, 24) : hex;
    } catch (error) {
      AppLog.put(`图片文件名哈希失败 ${error instanceof Error ? error.message : String(error)}`);
      // 哈希不可用时退化为长度 + 末段，保证同名同址映射稳定（与 OnlineBookService.md5 的兜底思路一致）。
      return `${text.length.toString(16)}${Math.abs(text.length * 31 % 0xffff).toString(16).padStart(4, '0')}`;
    }
  }

  /** 图片后缀，对齐上游 `UrlUtil.getSuffix(src, "jpg")`：取路径末段扩展名，兜底 jpg。 */
  static imageSuffixOf(src: string): string {
    const withoutQuery = src.split('?')[0].split('#')[0];
    const slash = withoutQuery.lastIndexOf('/');
    const name = slash >= 0 ? withoutQuery.substring(slash + 1) : withoutQuery;
    const dot = name.lastIndexOf('.');
    if (dot > 0 && dot < name.length - 1) {
      const suffix = name.substring(dot + 1).toLowerCase();
      if (/^[a-z0-9]{1,5}$/.test(suffix)) {
        return suffix;
      }
    }
    return 'jpg';
  }

  /**
   * 抓一张图片的原始字节。
   * 引擎 `AnalyzeUrl` 只暴露文本 `fetch()`，二进制走 `HttpClient.executeBinary`
   * （范式见引擎 `core/nativesource/SourceCoverLoader.ts`）；客户端复用 `SourceHttp` 的单例，
   * 这样 cookie 会话与连接池和正文请求是同一套。
   */
  static async fetchBytes(sourceUrl: string, imageUrl: string): Promise<Uint8Array> {
    const client = SourceHttp.getClient();
    const response = await client.executeBinary({
      url: imageUrl,
      method: 'GET',
      headers: {
        'Accept': 'image/*',
        'User-Agent': 'Mozilla/5.0',
        'Accept-Language': 'zh-CN,zh;q=0.9,en;q=0.8'
      },
      cookieSource: sourceUrl,
      connectTimeout: 10000,
      readTimeout: 15000
    }, MAX_IMAGE_BYTES);
    if (!response.success) {
      throw new Error(response.error ?? '图片下载失败');
    }
    const data = response.data;
    if (data.length === 0 || data.length > MAX_IMAGE_BYTES) {
      throw new Error('图片字节长度异常');
    }
    return data;
  }

  /** 写一张图片到磁盘；已存在则跳过（上游 `saveImageFile` 也先判有效再下）。 */
  private static writeImage(file: string, bytes: Uint8Array): void {
    if (fileIo.accessSync(file)) {
      return;
    }
    const handle = fileIo.openSync(file,
      fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
    try {
      fileIo.writeSync(handle.fd, bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength));
    } finally {
      fileIo.closeSync(handle);
    }
  }

  /**
   * 下载一章的全部图片，对齐上游 `BookHelp.saveImages`。
   * 返回失败张数；`onProgress` 先报 `(0, total)`，每张结束（无论成败）报一次 `(completed, total)`。
   * 单张失败不中断整章——上游也是 `failures++` 后继续。
   */
  static async saveImages(sourceUrl: string, cacheDir: string, chapterUrl: string, content: string,
    onProgress?: ImageProgressListener): Promise<number> {
    const images = BookImageService.flowImages(chapterUrl, content);
    const total = images.length;
    if (onProgress !== undefined) {
      onProgress({ completed: 0, total: total });
    }
    if (total === 0) {
      return 0;
    }
    const dir = BookImageService.imageDirOf(cacheDir);
    let failures = 0;
    let completed = 0;
    for (const imageUrl of images) {
      try {
        const file = BookImageService.imageFileOf(dir, imageUrl);
        if (!fileIo.accessSync(file)) {
          const bytes = await BookImageService.fetchBytes(sourceUrl, imageUrl);
          BookImageService.writeImage(file, bytes);
        }
      } catch (error) {
        failures++;
        AppLog.put(`图片下载失败 ${imageUrl} ${error instanceof Error ? error.message : String(error)}`);
      }
      completed++;
      if (onProgress !== undefined) {
        onProgress({ completed: completed, total: total });
      }
    }
    return failures;
  }

  /** 删除一本书的全部图片缓存，供 `clearBookCache` 复用。 */
  static clearImages(cacheDir: string): void {
    const dir = `${cacheDir}/${IMAGE_DIR}`;
    try {
      if (!fileIo.accessSync(dir)) {
        return;
      }
      const names = fileIo.listFileSync(dir);
      for (const name of names) {
        try {
          fileIo.unlinkSync(`${dir}/${name}`);
        } catch (error) {
          AppLog.put(`删除图片失败 ${name} ${error instanceof Error ? error.message : String(error)}`);
        }
      }
      fileIo.rmdirSync(dir);
    } catch (error) {
      AppLog.put(`清理图片目录失败 ${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /**
   * 把正文里的 `<img src>` 改写成阅读器认识的本地图片标记。
   * 阅读器（`ReaderPage.getReaderContentSegments`）只认 `[[EPUB_IMAGE:路径]]`，
   * 在线书的 `<img>` 若原样留在正文里就只是一串标签文本。改写后图片才真正显示出来。
   * 未成功落盘的图片直接丢掉标签，避免留下空图位。
   *
   * **逐图参数段必须原样带走**（批12）：`<img src="a.jpg,{"style":"FULL","width":"80%"}"` 的
   * 逗号段是这张图的排版参数，上游从不去改写 `<img>`、参数天然留在正文里
   * （`ReaderChapterBlockMeasurer.kt:449` 直接读 `item.source`）。本地换成标记时必须把它接在
   * 路径之后：`[[EPUB_IMAGE:路径;{"style":"FULL"}]]`，否则 `style`/`width`/`click`/`js`
   * 全部丢失，逐图排版退化成只有书级配置。
   */
  static rewriteContent(cacheDir: string, chapterUrl: string, content: string): string {
    const dir = `${cacheDir}/${IMAGE_DIR}`;
    return content.replace(IMG_PATTERN, (whole: string, src: string): string => {
      const raw = src ?? '';
      if (raw.length === 0) {
        return '';
      }
      // 注意：绝对地址与落盘文件名都按**含参数整串**算，与 `saveImages` 的 `flowImages`
      // 保持同一口径（上游 `getImageFile(dir, src)` 的 src 也是含参数的整串），
      // 否则同一张图在下载与改写两处会算出不同 md5，标记永远命中不到已落盘的文件。
      const absolute = BookImageService.absoluteUrl(chapterUrl, raw);
      if (absolute.length === 0) {
        return '';
      }
      const file = BookImageService.imageFileOf(dir, absolute);
      if (!fileIo.accessSync(file)) {
        return '';
      }
      // 切出参数段拼回标记：分隔符与上游 `paramPattern` 同形（逗号后必须紧跟 `{`），
      // 地址里含逗号的防盗链参数不会被误切。
      const separator = IMAGE_PARAM_SEPARATOR.exec(raw);
      if (separator === null) {
        return `\n[[EPUB_IMAGE:${file}]]\n`;
      }
      const params = raw.substring(separator.index + separator[0].length).trim();
      if (params.length === 0) {
        return `\n[[EPUB_IMAGE:${file}]]\n`;
      }
      return `\n[[EPUB_IMAGE:${file};${params}]]\n`;
    });
  }

  /** 供调用方判断一本书是否已有图片目录。 */
  static hasImages(cacheDir: string): boolean {
    return fileIo.accessSync(`${cacheDir}/${IMAGE_DIR}`);
  }

  /** 未使用参数占位：保持与上游 `saveImages(bookSource, book, bookChapter, ...)` 的签名形状可比。 */
  static describeBook(book: Book, chapter: BookChapter): string {
    return `${book.title}#${chapter.index}`;
  }
}
