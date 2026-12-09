import { fileIo } from '@kit.CoreFileKit';
import { WebDav, WebDavEntry, WebDavError } from '../../lib/WebDav';
import {
  buildExportsUrl,
  buildWebDavRootUrl,
  DEFAULT_WEBDAV_ID,
  isWebDavConfigured,
  WebDavConfigStore,
  WebDavSettings
} from '../../lib/WebDavConfig';
import { Book } from '../../model/Book';
import {
  isRemoteBookCandidate,
  RemoteBook
} from '../../model/RemoteBook';
import { WebDavConfig } from '../../model/Server';
import { BookRepository } from './BookRepository';
import { ServerRepository } from './ServerRepository';

/**
 * 一套 WebDAV 服务器的解析结果：地址、凭据、以及它对应哪一条服务器记录。
 *
 * 对齐上游 `model/remote/RemoteBookWebDav(rootBookUrl, authorization, serverID)`：
 * 上游把「书籍根目录」与「serverID」一起塞进这个对象，`importRemoteBookToShelf`
 * 写 `origin` 属性段时要用 `serverID`（`RemoteBookRepository.kt:88-101`）。
 */
export interface RemoteBookDav {
  /** 书籍根目录，恒以 `/` 结尾。默认服务器是 `<WebDAV 根>/books/`，具名服务器是它自己的 url。 */
  rootBookUrl: string;
  account: string;
  password: string;
  /** `DEFAULT_WEBDAV_ID = -1` 表示「应用备份那套 WebDAV 配置」，与上游 Servers 面板首项「默认」同义。 */
  serverId: number;
  /** 是否默认服务器。面包屑首段据此显示 `books` 或 `/`（上游 `RemoteBookViewModel.kt:199-206`）。 */
  isDefault: boolean;
}

/**
 * 远程书籍仓储，对齐上游 `data/repository/RemoteBookRepository.kt`（146 行）
 * 与 `model/remote/RemoteBookWebDav.kt`（93 行）。
 *
 * 与上游的两处结构性差异，写在这里以免被当成疏漏：
 * 1. 上游 `RemoteBookManager` 是抽象基类，只有 WebDAV 一种实现；本地直接写成
 *    一个静态类，不引入单实现的抽象层。
 * 2. 上游用 `serverDao` 存多服务器；本地 `servers` 表由 `ServerRepository` 管，
 *    默认服务器回落到 `WebDavConfigStore`（备份页填的那套账号密码）。
 */
export class RemoteBookRepository {
  private readonly server: ServerRepository;
  private readonly book: BookRepository;

  /** 构造注入：依赖由 `di/AppContainer` 装配（对齐上游 Koin `single { XxxRepository(get()) }`）。 */
  constructor(server: ServerRepository, book: BookRepository) {
    this.server = server;
    this.book = book;
  }

  /**
   * 解析当前要用的 WebDAV 配置，对齐上游 `RemoteBookRepository.kt:27-46 getWebDav`
   * 与 `RemoteBookViewModel.kt:126-152 initData`：
   * 先按 `serverId` 查服务器记录，查不到（或就是默认）回落 `AppWebDav.defaultBookWebDav`。
   *
   * `serverId` 为默认值但 WebDAV 账号密码没填时抛「webDav没有配置」——
   * 上游 `initData` 里 `getDefaultBookWebDav() ?: throw NoStackTraceException("webDav没有配置")` 同文案。
   */
  async resolveDav(context: Context, serverId: number): Promise<RemoteBookDav> {
    if (serverId !== DEFAULT_WEBDAV_ID) {
      const server = this.server.get(serverId);
      if (server !== undefined && server.config !== undefined) {
        const parsed = this.parseWebDavConfig(server.config ?? '');
        if (parsed !== undefined && parsed.url.trim().length > 0) {
          return {
            rootBookUrl: this.ensureSlash(parsed.url.trim()),
            account: parsed.username,
            password: parsed.password,
            serverId: server.id,
            isDefault: false
          };
        }
      }
    }
    const settings: WebDavSettings = await WebDavConfigStore.load(context);
    if (!isWebDavConfigured(settings)) {
      throw new WebDavError('webDav没有配置', 0);
    }
    const root = buildWebDavRootUrl(settings);
    return {
      rootBookUrl: buildExportsUrl(root),
      account: settings.account,
      password: settings.password,
      serverId: DEFAULT_WEBDAV_ID,
      isDefault: true
    };
  }

  /** 默认服务器的书籍根目录（不发请求，供面包屑首段与空态文案用）。 */
  async defaultRootBookUrl(context: Context): Promise<string> {
    const settings: WebDavSettings = await WebDavConfigStore.load(context);
    return buildExportsUrl(buildWebDavRootUrl(settings));
  }

  /**
   * 列出某目录下的书与子目录，对齐上游 `RemoteBookWebDav.kt:37-53 getRemoteBookList`：
   * 只保留「目录 / 书文件 / 压缩包」，并把「已在书架」标出来。
   *
   * `path` 为空时列根目录；上游 `RemoteBookRepository.loadBooks` 也是
   * `path ?: webDav.rootBookUrl`。`listFiles` 已经排除自身条目（`WebDav.kt:190-197`）。
   */
  async loadBooks(context: Context, dav: RemoteBookDav, path: string,
    localBooks: Book[]): Promise<RemoteBook[]> {
    const target = path.length > 0 ? path : dav.rootBookUrl;
    const client = new WebDav(dav.rootBookUrl, dav.account, dav.password);
    let entries: WebDavEntry[] = [];
    try {
      entries = await client.listFiles(target);
    } catch (error) {
      throw this.wrapError(error);
    } finally {
      client.close();
    }
    const books: RemoteBook[] = [];
    for (let index = 0; index < entries.length; index++) {
      const entry = entries[index];
      if (entry === undefined) {
        continue;
      }
      if (!isRemoteBookCandidate(entry.displayName, entry.isDirectory)) {
        continue;
      }
      const remoteBook: RemoteBook = {
        filename: entry.displayName,
        path: entry.url,
        size: entry.size,
        lastModify: entry.lastModified,
        contentType: entry.isDirectory ? 'folder' : this.contentTypeOf(entry.displayName),
        isOnBookShelf: entry.isDirectory
          ? false
          : this.isFileNameOnShelf(localBooks, entry.displayName)
      };
      books.push(remoteBook);
    }
    return books;
  }

  /**
   * 把远端文件下载到本地缓存目录，返回本地路径；调用方导入后自行删除。
   *
   * 上游 `RemoteBookWebDav.kt:62-70 downloadRemoteBook` 要求先有「书籍保存位置」
   * （`defaultBookTreeUri`），因为它直接往 SAF 目录写；鸿蒙这边导入器只收 uri、
   * 内部自己转存到 `files/books/`，所以这里落到 `cacheDir` 当中转，
   * 与 `WebDavSync.downloadRemoteBook`（r367 的「同步到远端」）同一套做法。
   *
   * **落点必须是稳定路径（不含时间戳）**：上游每次下载到 SAF 目录的同名文件，
   * uri 稳定，`LocalBook.importFiles` 因此能按 bookUrl 判重走「更新」分支；
   * 本地 `importSingleUri` 的 bookId 由 uri 派生，路径带时间戳就会每次裂出一本新书。
   */
  async downloadBook(context: Context, dav: RemoteBookDav, remoteBook: RemoteBook): Promise<string> {
    const fileName = remoteBook.filename.trim();
    if (fileName.length === 0) {
      throw new WebDavError('远程文件不存在', 0);
    }
    const directory = `${context.cacheDir}/remote-book`;
    try {
      if (!fileIo.accessSync(directory)) {
        fileIo.mkdirSync(directory);
      }
    } catch (error) {
      throw new WebDavError(`无法创建下载目录：${error instanceof Error ? error.message : String(error)}`, 0);
    }
    const localPath = `${directory}/${fileName}`;
    const client = new WebDav(dav.rootBookUrl, dav.account, dav.password);
    try {
      await client.downloadTo(remoteBook.path, localPath);
    } catch (error) {
      throw this.wrapError(error);
    } finally {
      client.close();
    }
    return localPath;
  }

  /** 删除下载中转文件；失败只记日志，不影响导入结果。 */
  removeTempFile(localPath: string): void {
    if (localPath.length === 0) {
      return;
    }
    try {
      if (fileIo.accessSync(localPath)) {
        fileIo.unlinkSync(localPath);
      }
    } catch (error) {
      console.error(`[RemoteBook] 清理临时文件失败: ${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /**
   * 远端文件名是否已在书架，对齐上游 `RemoteBookViewModel.kt:182-224 uiState`：
   * `val localFileNames = localBooks.map { it.originName }.toSet()`，逐项 `localFileNames.contains(book.filename)`。
   *
   * **不能复用 `BookRepository.isFileOnShelf`**：那个方法按书名比对，是本地导入确认页的口径
   * （`pages/Index.ets:9313`）；上游远程页比的是**原始文件名**，两者在「同名不同文件」时会给出
   * 不同答案。这里用 `originFileName`（本地导入时写入，`BookRepository.ets:911`）比对，
   * 缺失时退回 `contentPath` 的文件名，再退回书名 + 原后缀。
   */
  isFileNameOnShelf(localBooks: Book[], fileName: string): boolean {
    return this.findBookByFileName(localBooks, fileName) !== undefined;
  }

  /** 按远端文件名找书架上的那本，对齐上游 `BookImportRepository.kt:18-20 findByFileName`。 */
  findBookByFileName(localBooks: Book[], fileName: string): Book | undefined {
    const target = fileName.trim();
    if (target.length === 0) {
      return undefined;
    }
    return localBooks.find((book: Book) => {
      if (!this.book.isPersistableBook(book)) {
        return false;
      }
      const originFileName = book.originFileName ?? '';
      if (originFileName === target) {
        return true;
      }
      const contentPath = book.contentPath ?? '';
      if (contentPath.length > 0) {
        const slash = contentPath.lastIndexOf('/');
        const localName = slash >= 0 ? contentPath.substring(slash + 1) : contentPath;
        if (localName === target) {
          return true;
        }
      }
      return false;
    });
  }

  /**
   * 远端地址写进 `origin`，对齐上游 `RemoteBookRepository.kt:88-101 importRemoteBookToShelf`：
   * `book.origin = BookType.webDavTag + CustomUrl(remoteBook.path).putAttribute("serverID", serverID).toString()`。
   *
   * `CustomUrl.toString()` 在属性非空时输出 `url,{"serverID":-1}`；本地没有 `CustomUrl`，
   * 直接拼同一形态 —— `model/Book.ets` 的 `bookRemoteUrl` 按上游
   * `AnalyzeUrl.kt:799 Regex("\\s*,\\s*(?=\\{)")` 剥属性段，两边口径一致。
   */
  buildOrigin(remoteBook: RemoteBook, serverId: number): string {
    return `webDav::${remoteBook.path},{"serverID":${serverId}}`;
  }

  /**
   * 取服务器配置里的 `{url, username, password}`。
   * 上游 `Server.kt getWebDavConfig()` 用 GSON 反序列化；本地手写取值，
   * 任何一段缺失都返回 undefined（宁可回落默认配置，也不要拼出半截地址）。
   */
  parseConfigForEdit(config: string | undefined): WebDavConfig {
    if (config === undefined || config.length === 0) {
      return { url: '', username: '', password: '' };
    }
    const parsed = this.parseWebDavConfig(config);
    return parsed !== undefined ? parsed : { url: '', username: '', password: '' };
  }

  private parseWebDavConfig(config: string): WebDavConfig | undefined {
    try {
      const parsed = JSON.parse(config) as WebDavConfig;
      if (parsed === null || parsed === undefined || typeof parsed !== 'object') {
        return undefined;
      }
      const url = typeof parsed.url === 'string' ? parsed.url : '';
      const username = typeof parsed.username === 'string' ? parsed.username : '';
      const password = typeof parsed.password === 'string' ? parsed.password : '';
      return { url: url, username: username, password: password };
    } catch (_) {
      return undefined;
    }
  }

  /** 上游 `displayName.substringAfterLast(".")`：没有 `.` 时返回整串（Kotlin 语义）。 */
  private contentTypeOf(fileName: string): string {
    const dot = fileName.lastIndexOf('.');
    return dot >= 0 && dot < fileName.length - 1 ? fileName.substring(dot + 1) : fileName;
  }

  private ensureSlash(value: string): string {
    if (value.length === 0) {
      return value;
    }
    return value.endsWith('/') ? value : value + '/';
  }

  /** 统一错误形态：网络层抛的各种异常都转成面向用户的 `WebDavError`。 */
  private wrapError(error: ESObject): WebDavError {
    if (error instanceof WebDavError) {
      return error;
    }
    const message = error instanceof Error ? error.message : String(error);
    return new WebDavError(`访问 WebDAV 失败：${message}`, 0);
  }
}
