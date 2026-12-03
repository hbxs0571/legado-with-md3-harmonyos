import { AppGlyph } from '../components/AppGlyph';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { SelectionItemCard } from '../components/booksource/SelectionItemCard';
import { UiMenuItem, UiMenuPanel } from '../components/UiMenu';
import {
  BODY_MEDIUM,
  BODY_SMALL,
  HEADLINE_SMALL,
  LABEL_LARGE,
  LABEL_MEDIUM,
  LABEL_SMALL,
  TITLE_LARGE,
  TITLE_MEDIUM,
  TITLE_SMALL
} from '../components/typography/TypographyTokens';
import { Book } from '../model/Book';
import {
  formatRemoteDate,
  formatRemoteFileSize,
  isRemoteArchive,
  remoteBookDisplayName,
  RemoteBook,
  RemoteBookSort,
  remoteBookIsDir,
  selectableRemotePaths,
  sortRemoteBooks
} from '../model/RemoteBook';
import { Server } from '../model/Server';
import { RemoteBookDav, RemoteBookRepository } from '../data/RemoteBookRepository';
import { ServerRepository } from '../data/ServerRepository';
import { OtherSettingsRepository } from '../data/OtherSettingsRepository';
import { DEFAULT_WEBDAV_ID } from '../lib/WebDavConfig';
import { AppLog } from '../lib/AppLog';
import { appContainer } from '../di/AppContainer';


/** WebDAV 连接参数，序列化后存 servers.config（对齐上游 `Server.config` 列）。 */
interface WebDavConfigJson {
  url: string;
  username: string;
  password: string;
}

/** 排序菜单宽度，与书架页的 `UiMenuPanel` 调用点同口径。 */
const REMOTE_MENU_WIDTH: number = 240;
/** 列表项圆角，对齐上游 `GlassCard` 默认形状。 */
const REMOTE_CARD_RADIUS: number = 12;
/** 行间间距，对齐上游 `LazyColumn` 默认 0（卡片自带上下 4dp 外边距）。 */
const REMOTE_ROW_GAP: number = 8;
/** 顶栏按钮尺寸，与 `BookshelfManagePage` 的图标按钮一致。 */
const REMOTE_ACTION_SIZE: number = 40;

/**
 * 远程书籍页（对齐上游 `ui/book/import/remote/RemoteBookScreen.kt`，749 行）。
 *
 * 入口：书架「更多」菜单第一项「远程书籍」（上游 `BookshelfScreen.kt:695`）。
 * 结构逐段对齐上游：
 * - 顶栏：返回 / 标题「远程书籍」/ 搜索 / 服务器列表 / 排序菜单；
 * - 面包屑 `PathNavigationBar`（首段默认服务器显示 `books`，具名服务器显示 `/`）；
 * - 列表 `RemoteBookItem`（目录 / 已在书架 / 未上架三种图标，尾部「加入 / 更新」按钮）；
 * - 选择模式底栏（清除 / 全选 / 反选 + 「添加至书架」）；
 * - 服务器面板与服务器配置表单共用一个 `bindSheet`（同一节点多挂只有最后一个生效）；
 * - 两个确认框 `DownloadArchive` / `ReImport`。
 *
 * 与上游的三处结构性差异（均为平台能力差异，不是省事）：
 * 1. 上游下载后写进 SAF 目录（`defaultBookTreeUri`）再 `LocalBook.importFiles`；
 *    鸿蒙没有 SAF 目录枚举，本地落到 `cacheDir` 中转再交给宿主导入器转存到 `files/books/`，
 *    与 r367「同步到远端」同一套做法（`WebDavSync.downloadRemoteBook`）。
 * 2. 上游点「已在书架的压缩包」会去 SAF 目录找同名文件、找到就直接读条目；本地没有这个
 *    目录可查，一律按「未找到」走 `DownloadArchive` 确认框（文案与上游一致）。
 * 3. 上游 `FileDoc`/`ArchiveUtils` 换成 `ArchiveImporter`，能力等价（zip/cbz/rar/7z）。
 */
@Component
export struct RemoteBookPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#5C5F6B';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#858792';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#EDEEF2';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceContainer') themeColorSurfaceContainer: string = '#F1F2F6';
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#DCE7C8';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorOutlineVariant') themeColorOutlineVariant: string = '#C4C6D0';
  @StorageProp('themeAppBackground') themeAppBackground: string = '#F5F6F8';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @StorageProp('appTopInset') appTopInset: number = 0;

  /** 书架上的书，用于「已在书架」判定（上游 `localBooks`）。 */
  @Prop books: Book[] = [];

  onBack: () => void = () => {};
  /** 打开书架上已有的那本（上游 `OpenBook` 效果）。 */
  onOpenBook: (book: Book) => void = (_book: Book) => {};
  /**
   * 把下载好的远端文件交给宿主导入并落库，返回是否成功。
   * 宿主负责 `importSingleUri` / `ArchiveImporter` 与 `origin` 写入（与本地导入共用一套落库逻辑）。
   */
  onImportRemoteFile: (localPath: string, origin: string, fileName: string) => Promise<boolean> =
    async (_localPath: string, _origin: string, _fileName: string) => false;
  onMessage: (message: string) => void = (_message: string) => {};

  /** 当前 WebDAV 解析结果；未初始化前为空。 */
  @State dav: RemoteBookDav | undefined = undefined;
  @State items: RemoteBook[] = [];
  @State dirStack: RemoteBook[] = [];
  @State selectedPaths: string[] = [];
  @State searchKey: string = '';
  @State searchMode: boolean = false;
  @State sortKey: number = RemoteBookSort.Default;
  @State sortAscending: boolean = false;
  @State isLoading: boolean = false;
  @State busy: boolean = false;
  @State servers: Server[] = [];
  @State selectedServerId: number = DEFAULT_WEBDAV_ID;
  /** '' | 'servers' | 'serverConfig'，一个 bindSheet 内的分支。 */
  @State activeSheet: string = '';
  @State editingServer: Server | undefined = undefined;
  @State serverName: string = '';
  @State serverUrl: string = '';
  @State serverUsername: string = '';
  @State serverPassword: string = '';
  @State showPassword: boolean = false;
  /** '' | 'downloadArchive' | 'reImport'。 */
  @State dialogMode: string = '';
  @State dialogBook: RemoteBook | undefined = undefined;
  @State sortMenuVisible: boolean = false;

  aboutToAppear(): void {
    // `ServerRepository.getAll()` 只读进程内缓存，缓存只在 `load()` 后非空；
    // 冷启动直接读会拿到空表（服务器面板只剩「默认」一项）。上游 `flowServers()`
    // 是数据库 Flow，天然带首次数据，这里补一次 load 与之等价。
    this.loadServers();
    this.initData();
  }

  private async loadServers(): Promise<void> {
    const context = this.context();
    if (context === undefined) {
      return;
    }
    try {
      this.servers = await appContainer().server.load(context);
    } catch (error) {
      AppLog.put(`[RemoteBook] 读取服务器列表失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  private context(): Context | undefined {
    return this.getUIContext().getHostContext();
  }

  /** 对齐上游 `RemoteBookViewModel.kt:126-152 initData`。 */
  private async initData(): Promise<void> {
    const context = this.context();
    if (context === undefined) {
      this.onMessage('初始化webDav出错:无法获取应用上下文');
      return;
    }
    try {
      const settings = appContainer().otherSettings.get();
      const serverId = settings.remoteServerId;
      const dav = await appContainer().remoteBook.resolveDav(context, serverId);
      this.dav = dav;
      this.selectedServerId = dav.serverId;
      this.dirStack = [];
      this.selectedPaths = [];
      await this.loadRemoteBookList('');
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      AppLog.put(`[RemoteBook] 初始化 webDav 出错：${message}`);
      this.onMessage(`初始化webDav出错:${message}`);
    }
  }

  /** 对齐上游 `loadRemoteBookList(path)`。 */
  private async loadRemoteBookList(path: string): Promise<void> {
    const context = this.context();
    const dav = this.dav;
    if (context === undefined || dav === undefined) {
      return;
    }
    this.isLoading = true;
    try {
      this.items = await appContainer().remoteBook.loadBooks(context, dav, path, this.books);
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      AppLog.put(`[RemoteBook] 获取 webDav 书籍出错：${message}`);
      this.onMessage(`获取webDav书籍出错:${message}`);
    } finally {
      this.isLoading = false;
    }
  }

  /** 对齐上游 `refreshData()`：重列当前目录。 */
  private async refreshData(): Promise<void> {
    const last = this.dirStack.length > 0 ? this.dirStack[this.dirStack.length - 1] : undefined;
    await this.loadRemoteBookList(last !== undefined ? last.path : '');
  }

  /** 对齐上游 `navigateToDir(book)`。 */
  private async navigateToDir(book: RemoteBook): Promise<void> {
    this.dirStack = [...this.dirStack, book];
    this.selectedPaths = [];
    await this.loadRemoteBookList(book.path);
  }

  /** 对齐上游 `navigateBack()`：目录栈弹一层，再列上一层的路径。 */
  private async navigateBack(): Promise<void> {
    if (this.dirStack.length === 0) {
      return;
    }
    const nextStack = this.dirStack.slice(0, this.dirStack.length - 1);
    this.dirStack = nextStack;
    this.selectedPaths = [];
    const lastPath = nextStack.length > 0 ? nextStack[nextStack.length - 1].path : '';
    await this.loadRemoteBookList(lastPath);
  }

  /** 对齐上游 `navigateToLevel(index)`：点面包屑第 index 段。 */
  private async navigateToLevel(index: number): Promise<void> {
    if (index < 0 || index > this.dirStack.length) {
      return;
    }
    if (index === 0) {
      this.dirStack = [];
      this.selectedPaths = [];
      await this.loadRemoteBookList('');
      return;
    }
    const nextStack = this.dirStack.slice(0, index);
    this.dirStack = nextStack;
    this.selectedPaths = [];
    const lastPath = nextStack.length > 0 ? nextStack[nextStack.length - 1].path : '';
    await this.loadRemoteBookList(lastPath);
  }

  /** 面包屑文案，对齐上游 `pathNames`：默认服务器首段是 `books`，具名服务器是 `/`。 */
  private pathNames(): string[] {
    const dav = this.dav;
    const names: string[] = [dav !== undefined && dav.isDefault ? 'books' : '/'];
    for (let index = 0; index < this.dirStack.length; index += 1) {
      const dir = this.dirStack[index];
      if (dir !== undefined) {
        names.push(dir.filename);
      }
    }
    return names;
  }

  /** 对齐上游 `sortBooks` + 搜索过滤（上游 `searchKey` 在 `RemoteBookUiState` 里）。 */
  private visibleItems(): RemoteBook[] {
    const key = this.searchKey.trim().toLowerCase();
    const filtered: RemoteBook[] = [];
    for (let index = 0; index < this.items.length; index += 1) {
      const item = this.items[index];
      if (item === undefined) {
        continue;
      }
      if (key.length > 0 && item.filename.toLowerCase().indexOf(key) < 0) {
        continue;
      }
      filtered.push(item);
    }
    return sortRemoteBooks(filtered, this.sortKey, this.sortAscending);
  }

  /** 对齐上游 `toggleSort`：同键翻转方向，异键置升序。 */
  private toggleSort(sort: number): void {
    if (this.sortKey === sort) {
      this.sortAscending = !this.sortAscending;
    } else {
      this.sortKey = sort;
      this.sortAscending = true;
    }
  }

  private isSelected(book: RemoteBook): boolean {
    return this.selectedPaths.indexOf(book.path) >= 0;
  }

  /** 只有「非目录且未上架」的项可勾选，对齐上游 `selectAllCheckable` 的过滤条件。 */
  private isCheckable(book: RemoteBook): boolean {
    return !remoteBookIsDir(book) && !book.isOnBookShelf;
  }

  private toggleSelection(book: RemoteBook): void {
    if (!this.isCheckable(book)) {
      return;
    }
    if (this.isSelected(book)) {
      this.selectedPaths = this.selectedPaths.filter((path: string) => path !== book.path);
    } else {
      this.selectedPaths = [...this.selectedPaths, book.path];
    }
  }

  /** 对齐上游 `selectAllCheckable()`：只取可勾选项。 */
  private selectAllCheckable(): void {
    this.selectedPaths = selectableRemotePaths(this.items);
  }

  /** 对齐上游 `invertSelection()`：可勾选集合减去已选。 */
  private invertSelection(): void {
    const checkable = selectableRemotePaths(this.items);
    const next: string[] = [];
    for (let index = 0; index < checkable.length; index += 1) {
      const path = checkable[index];
      if (path !== undefined && this.selectedPaths.indexOf(path) < 0) {
        next.push(path);
      }
    }
    this.selectedPaths = next;
  }

  private clearSelection(): void {
    this.selectedPaths = [];
  }

  private selectedBooks(): RemoteBook[] {
    const result: RemoteBook[] = [];
    for (let index = 0; index < this.items.length; index += 1) {
      const item = this.items[index];
      if (item !== undefined && this.selectedPaths.indexOf(item.path) >= 0) {
        result.push(item);
      }
    }
    return result;
  }

  /**
   * 下载并导入一批远端书，对齐上游 `addToBookshelf(remoteBooks)`：
   * 逐本 `downloadBook` → 导入 → 写 `origin` → 落库，成功清空选择。
   */
  private async addBooks(books: RemoteBook[]): Promise<void> {
    const dav = this.dav;
    const context = this.context();
    if (this.busy || dav === undefined || context === undefined || books.length === 0) {
      return;
    }
    this.busy = true;
    let success = 0;
    let failed = 0;
    try {
      for (let index = 0; index < books.length; index += 1) {
        const book = books[index];
        if (book === undefined) {
          continue;
        }
        let localPath = '';
        try {
          localPath = await appContainer().remoteBook.downloadBook(context, dav, book);
          const origin = appContainer().remoteBook.buildOrigin(book, dav.serverId);
          const ok = await this.onImportRemoteFile(localPath, origin, book.filename);
          if (ok) {
            success += 1;
          } else {
            failed += 1;
          }
        } catch (error) {
          failed += 1;
          const message = error instanceof Error ? error.message : String(error);
          AppLog.put(`[RemoteBook] 导入出错：${book.filename} → ${message}`);
        } finally {
          appContainer().remoteBook.removeTempFile(localPath);
        }
      }
    } finally {
      this.busy = false;
    }
    this.selectedPaths = [];
    await this.refreshData();
    if (failed === 0) {
      this.onMessage(`已导入 ${success} 本`);
    } else {
      this.onMessage(`已导入 ${success} 本，${failed} 本失败`);
    }
  }

  /**
   * 点列表项，对齐上游 `onOpenItem(remoteBook)`：
   * 目录进下一层；未上架切换勾选；已在书架则打开，压缩包走 `DownloadArchive` 确认框。
   */
  private async onOpenItem(book: RemoteBook): Promise<void> {
    if (remoteBookIsDir(book)) {
      await this.navigateToDir(book);
      return;
    }
    if (!book.isOnBookShelf) {
      this.toggleSelection(book);
      return;
    }
    if (isRemoteArchive(book.filename)) {
      // 上游会先到 SAF 目录找同名压缩包，找到就直接读条目；本地没有这个目录可查，
      // 一律按「未找到」处理 —— 文案与上游 `archive_not_found` 一致。
      this.dialogBook = book;
      this.dialogMode = 'downloadArchive';
      return;
    }
    const local = appContainer().remoteBook.findBookByFileName(this.books, book.filename);
    if (local === undefined) {
      // 记录在架但取不到书（正文缺失）：按上游 `getLocalBook` 返回 null 的处理，什么都不做。
      return;
    }
    this.onOpenBook(local);
  }

  /** 尾部「加入」按钮，对齐上游 `onAddClick`。 */
  private async onAddClick(book: RemoteBook): Promise<void> {
    await this.addBooks([book]);
  }

  /** 尾部「更新」按钮，对齐上游 `onUpdateClick` → `ReImport` 确认框。 */
  private onUpdateClick(book: RemoteBook): void {
    this.dialogBook = book;
    this.dialogMode = 'reImport';
  }

  /** 服务器列表：首项固定「默认」，其后是 `servers` 表里的具名服务器。 */
  private async selectServer(serverId: number): Promise<void> {
    const context = this.context();
    if (context === undefined) {
      return;
    }
    try {
      await appContainer().otherSettings.save(context, {
        defaultBookTreeUri: appContainer().otherSettings.get().defaultBookTreeUri,
        sourceEditMaxLine: appContainer().otherSettings.get().sourceEditMaxLine,
        webPort: appContainer().otherSettings.get().webPort,
        recordLog: appContainer().otherSettings.get().recordLog,
        recordHeapDump: appContainer().otherSettings.get().recordHeapDump,
        fontSort: appContainer().otherSettings.get().fontSort,
        deleteBookOriginal: appContainer().otherSettings.get().deleteBookOriginal,
        remoteServerId: serverId
      });
    } catch (error) {
      this.onMessage(error instanceof Error ? error.message : '保存服务器选择失败');
      return;
    }
    this.activeSheet = '';
    // 上游 `RemoteBookViewModel.kt:499-512 selectServer`：先 `update { copy(remoteServerId) }`、
    // `selectedServerId = serverId`、清 dirList，再 `initData { loadRemoteBookList() }`。
    // 选中态必须在 `initData` 之前就改：`initData` 里 `resolveDav` 抛异常（例如默认配置没填账号）
    // 时走不到 `this.selectedServerId = dav.serverId`，面板会继续显示旧的服务器被选中。
    this.selectedServerId = serverId;
    this.dirStack = [];
    this.selectedPaths = [];
    await this.initData();
  }

  private openServerConfig(server: Server | undefined): void {
    this.editingServer = server;
    if (server !== undefined) {
      this.serverName = server.name;
      const parsed = appContainer().remoteBook.parseConfigForEdit(server.config ?? '');
      this.serverUrl = parsed.url;
      this.serverUsername = parsed.username;
      this.serverPassword = parsed.password;
    } else {
      this.serverName = '';
      this.serverUrl = '';
      this.serverUsername = '';
      this.serverPassword = '';
    }
    this.showPassword = false;
    this.activeSheet = 'serverConfig';
  }

  /** 对齐上游 `saveServer(server)`：落库；若正是当前服务器则重新初始化。 */
  private async saveServer(): Promise<void> {
    const context = this.context();
    if (context === undefined) {
      return;
    }
    const name = this.serverName.trim();
    const url = this.serverUrl.trim();
    if (name.length === 0 || url.length === 0) {
      return;
    }
    // WebDAV 连接参数：上游把整份配置序列化进 servers.config（`Server.kt` 的 config 列）。
    const configObject: WebDavConfigJson = {
      url: url,
      username: this.serverUsername,
      password: this.serverPassword
    };
    const config = JSON.stringify(configObject);
    const existing = this.editingServer;
    const server: Server = {
      id: existing !== undefined ? existing.id : appContainer().server.nextId(),
      name: name,
      type: existing !== undefined ? existing.type : 'WEBDAV',
      config: config,
      sortNumber: existing !== undefined ? existing.sortNumber : this.servers.length
    };
    try {
      await appContainer().server.saveOne(context, server);
    } catch (error) {
      this.onMessage(error instanceof Error ? error.message : '保存服务器失败');
      return;
    }
    this.servers = appContainer().server.getAll();
    this.editingServer = undefined;
    this.activeSheet = 'servers';
    const current = appContainer().otherSettings.get().remoteServerId;
    if (current === server.id) {
      await this.initData();
    }
  }

  private async deleteServer(server: Server): Promise<void> {
    const context = this.context();
    if (context === undefined) {
      return;
    }
    try {
      await appContainer().server.deleteOne(context, server);
    } catch (error) {
      this.onMessage(error instanceof Error ? error.message : '删除服务器失败');
      return;
    }
    this.servers = appContainer().server.getAll();
    if (appContainer().otherSettings.get().remoteServerId === server.id) {
      await this.selectServer(DEFAULT_WEBDAV_ID);
    }
  }

  private sortMenuItems(): UiMenuItem[] {
    return [
      {
        key: 'name',
        title: '按名称排序',
        selected: this.sortKey === RemoteBookSort.Name
      },
      {
        key: 'time',
        title: '按时间排序',
        selected: this.sortKey === RemoteBookSort.Default
      }
    ];
  }

  @Builder
  private RemoteRow(book: RemoteBook) {
    Row() {
      AppGlyph({
        name: remoteBookIsDir(book) ? 'folder' : (book.isOnBookShelf ? 'book' : 'cloudDownload'),
        glyphSize: 20,
        tint: remoteBookIsDir(book) ? this.themeColorAccent : this.themeColorTextSecondary
      })
        .width(28)
        .height(28);

      Column() {
        Text(remoteBookDisplayName(book))
          .fontSize(TITLE_MEDIUM)
          .fontColor(this.themeColorTextPrimary)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%');
        if (!remoteBookIsDir(book)) {
          Row() {
            Text(book.contentType.toUpperCase())
              .fontSize(LABEL_SMALL)
              .fontColor(this.themeColorTextSecondary)
              .padding({ left: 4, right: 4, top: 2, bottom: 2 })
              .borderRadius(4)
              .backgroundColor(this.themeColorSurfaceTertiary);
            Text(`${formatRemoteFileSize(book.size)} • ${formatRemoteDate(book.lastModify)}`)
              .fontSize(LABEL_MEDIUM)
              .fontColor(this.themeColorTextSecondary)
              .margin({ left: 6 });
          }
          .width('100%')
          .margin({ top: 2 });
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      .margin({ left: 12 });

      if (this.isCheckable(book)) {
        Stack({ alignContent: Alignment.Center }) {
          Column()
            .width(18)
            .height(18)
            .borderRadius(9)
            .backgroundColor(this.isSelected(book) ? this.themeColorAccent : '#00000000')
            .border({
              width: 1.5,
              color: this.isSelected(book) ? this.themeColorAccent : this.themeColorTextTertiary
            });
          if (this.isSelected(book)) {
            AppGlyph({ name: 'profileCheck', glyphSize: 12, tint: '#FFFFFF' });
          }
        }
        .width(26)
        .height(26)
        .margin({ left: 8 });
      }

      if (!remoteBookIsDir(book)) {
        Text(book.isOnBookShelf ? '更新' : '加入')
          .fontSize(LABEL_LARGE)
          .fontColor(this.themeColorAccent)
          .padding({ left: 10, right: 10, top: 6, bottom: 6 })
          .borderRadius(8)
          .backgroundColor(this.themeColorSurfaceTertiary)
          .margin({ left: 8 })
          .onClick(() => {
            if (book.isOnBookShelf) {
              this.onUpdateClick(book);
            } else {
              this.onAddClick(book);
            }
          });
      }
    }
    .width('100%')
    .padding({ left: 16, right: 12, top: 12, bottom: 12 })
    .borderRadius(REMOTE_CARD_RADIUS)
    .backgroundColor(this.isSelected(book) ? this.themeColorSecondaryContainer : this.themeColorSurfaceElevated)
    .onClick(() => {
      this.onOpenItem(book);
    });
  }

  /** 面包屑，对齐上游 `PathNavigationBar`。 */
  @Builder
  private PathBar() {
    Row({ space: 8 }) {
      Scroll() {
        Row({ space: 4 }) {
          ForEach(this.pathNames(), (name: string, index: number) => {
            Row({ space: 4 }) {
              Text(name)
                .fontSize(LABEL_SMALL)
                .fontWeight(index === this.pathNames().length - 1 ? FontWeight.Bold : FontWeight.Normal)
                .fontColor(index === this.pathNames().length - 1
                  ? this.themeColorAccent
                  : this.themeColorTextSecondary)
                .padding({ left: 4, right: 4, top: 4, bottom: 4 })
                .onClick(() => {
                  if (index !== this.pathNames().length - 1) {
                    this.navigateToLevel(index);
                  }
                });
              if (index !== this.pathNames().length - 1) {
                AppGlyph({
                  name: 'keyboardArrowRight',
                  glyphSize: 12,
                  tint: this.themeColorTextTertiary
                });
              }
            };
          }, (name: string, index: number) => `${index}_${name}`);
        }
        .padding({ left: 8, right: 8, top: 4, bottom: 4 });
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .layoutWeight(1)
      .backgroundColor(this.themeColorSurfaceContainer)
      .borderRadius(12);

      if (this.dirStack.length > 0) {
        Text('↑')
          .fontSize(LABEL_LARGE)
          .fontColor(this.themeColorAccent)
          .width(36)
          .height(36)
          .textAlign(TextAlign.Center)
          .borderRadius(18)
          .backgroundColor(this.themeColorSurfaceTertiary)
          .onClick(() => {
            this.navigateBack();
          })
          .accessibilityText('返回上级目录');
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, bottom: 4 });
  }

  /** 服务器面板，对齐上游 `ServersSheetContent`。 */
  @Builder
  private ServersSheet() {
    Column() {
      Row() {
        Text('服务器配置')
          .fontSize(TITLE_LARGE)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary)
          .layoutWeight(1);
        AppGlyph({ name: 'add', glyphSize: 20, tint: this.themeColorTextPrimary })
          .width(REMOTE_ACTION_SIZE)
          .height(REMOTE_ACTION_SIZE)
          .onClick(() => {
            this.openServerConfig(undefined);
          })
          .accessibilityText('添加');
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 8, bottom: 8 });

      Scroll() {
        Column() {
          // 首项固定「默认」，对齐上游 `selectedServerId == AppConst.DEFAULT_WEBDAV_ID` 判定。
          SelectionItemCard({
            title: '默认',
            subtitle: '应用备份的 WebDav 配置',
            isSelected: this.selectedServerId === DEFAULT_WEBDAV_ID,
            onToggleSelection: () => {
              this.selectServer(DEFAULT_WEBDAV_ID);
            }
          })
            .margin({ bottom: REMOTE_ROW_GAP });

          ForEach(this.servers, (server: Server) => {
            Row() {
              SelectionItemCard({
                title: server.name,
                subtitle: appContainer().remoteBook.parseConfigForEdit(server.config ?? '').url,
                isSelected: this.selectedServerId === server.id,
                onToggleSelection: () => {
                  this.selectServer(server.id);
                }
              })
                .layoutWeight(1);

              AppGlyph({ name: 'edit', glyphSize: 18, tint: this.themeColorTextSecondary })
                .width(32)
                .height(32)
                .onClick(() => {
                  this.openServerConfig(server);
                })
                .accessibilityText('编辑');
              AppGlyph({ name: 'delete', glyphSize: 18, tint: this.themeColorTextSecondary })
                .width(32)
                .height(32)
                .onClick(() => {
                  this.deleteServer(server);
                })
                .accessibilityText('删除');
            }
            .width('100%')
            .margin({ bottom: REMOTE_ROW_GAP });
          }, (server: Server) => `${server.id}`);
        }
        .width('100%');
      }
      .constraintSize({ maxHeight: 560 })
      .scrollBar(BarState.Off);

      Text('取消')
        .fontSize(LABEL_LARGE)
        .fontColor(this.themeColorTextSecondary)
        .width('100%')
        .height(44)
        .textAlign(TextAlign.Center)
        .margin({ top: 8 })
        .onClick(() => {
          this.activeSheet = '';
        });
    }
    .width('100%')
    .padding({ left: 20, right: 20, bottom: 24 });
  }

  /** 服务器配置表单，对齐上游 `ServerConfigSheetContent`。 */
  @Builder
  private ServerConfigSheet() {
    Column() {
      Row() {
        Text(this.editingServer === undefined ? '添加服务器配置' : '编辑服务器配置')
          .fontSize(TITLE_LARGE)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary)
          .layoutWeight(1);
      }
      .width('100%')
      .padding({ bottom: 12 });

      Text('名称')
        .fontSize(LABEL_MEDIUM)
        .fontColor(this.themeColorTextSecondary)
        .width('100%');
      TextInput({ text: this.serverName, placeholder: '名称' })
        .height(44)
        .fontSize(TITLE_SMALL)
        .margin({ top: 4, bottom: 12 })
        .onChange((value: string) => {
          this.serverName = value;
        });

      Text('URL')
        .fontSize(LABEL_MEDIUM)
        .fontColor(this.themeColorTextSecondary)
        .width('100%');
      TextInput({ text: this.serverUrl, placeholder: 'https://dav.example.com/dav/' })
        .height(44)
        .fontSize(TITLE_SMALL)
        .margin({ top: 4, bottom: 12 })
        .onChange((value: string) => {
          this.serverUrl = value;
        });

      Text('用户名')
        .fontSize(LABEL_MEDIUM)
        .fontColor(this.themeColorTextSecondary)
        .width('100%');
      TextInput({ text: this.serverUsername, placeholder: '用户名' })
        .height(44)
        .fontSize(TITLE_SMALL)
        .margin({ top: 4, bottom: 12 })
        .onChange((value: string) => {
          this.serverUsername = value;
        });

      Text('密码')
        .fontSize(LABEL_MEDIUM)
        .fontColor(this.themeColorTextSecondary)
        .width('100%');
      Row() {
        TextInput({ text: this.serverPassword, placeholder: '密码' })
          .type(this.showPassword ? InputType.Normal : InputType.Password)
          .layoutWeight(1)
          .height(44)
          .fontSize(TITLE_SMALL)
          .onChange((value: string) => {
            this.serverPassword = value;
          });
        AppGlyph({
          name: this.showPassword ? 'visibilityOff' : 'visibility',
          glyphSize: 20,
          tint: this.themeColorTextSecondary
        })
          .width(40)
          .height(40)
          .onClick(() => {
            this.showPassword = !this.showPassword;
          })
          .accessibilityText(this.showPassword ? '隐藏密码' : '显示密码');
      }
      .width('100%')
      .margin({ top: 4, bottom: 24 });

      Row({ space: 12 }) {
        Button('取消')
          .type(ButtonType.Normal)
          .layoutWeight(1)
          .height(40)
          .fontSize(LABEL_LARGE)
          .fontColor(this.themeColorAccent)
          .backgroundColor(Color.Transparent)
          .borderRadius(20)
          .border({ width: 1.5, color: this.themeColorAccent })
          .onClick(() => {
            this.activeSheet = 'servers';
          });
        Button('保存')
          .type(ButtonType.Normal)
          .layoutWeight(1)
          .height(40)
          .fontSize(LABEL_LARGE)
          .fontColor(this.themeColorSurfacePrimary)
          .backgroundColor(this.themeColorAccent)
          .borderRadius(20)
          .enabled(this.serverName.trim().length > 0 && this.serverUrl.trim().length > 0)
          .onClick(() => {
            this.saveServer();
          });
      }
      .width('100%');
    }
    .width('100%')
    .padding({ left: 20, right: 20, bottom: 24 })
    .alignItems(HorizontalAlign.Start);
  }

  @Builder
  private SheetContent() {
    if (this.activeSheet === 'serverConfig') {
      this.ServerConfigSheet();
    } else {
      this.ServersSheet();
    }
  }

  build() {
    Column() {
      // 顶栏：返回 / 标题 / 搜索 / 服务器列表 / 排序。
      Row() {
        Text('‹ 返回')
          .fontSize(LABEL_LARGE)
          .fontColor(this.themeColorAccent)
          .onClick(() => this.onBack());
        Text('远程书籍')
          .fontSize(TITLE_LARGE)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary)
          .margin({ left: 12 })
          .layoutWeight(1)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis });
        AppGlyph({ name: 'search', glyphSize: 20, tint: this.themeColorTextPrimary })
          .width(REMOTE_ACTION_SIZE)
          .height(REMOTE_ACTION_SIZE)
          .onClick(() => {
            this.searchMode = !this.searchMode;
            if (!this.searchMode) {
              this.searchKey = '';
            }
          })
          .accessibilityText('搜索');
        AppGlyph({ name: 'cloud', glyphSize: 20, tint: this.themeColorTextPrimary })
          .width(REMOTE_ACTION_SIZE)
          .height(REMOTE_ACTION_SIZE)
          .onClick(() => {
            this.activeSheet = 'servers';
          })
          .accessibilityText('服务器列表');
        AppGlyph({ name: 'more', glyphSize: 20, tint: this.themeColorTextPrimary })
          .width(REMOTE_ACTION_SIZE)
          .height(REMOTE_ACTION_SIZE)
          .onClick(() => {
            this.sortMenuVisible = !this.sortMenuVisible;
          })
          .accessibilityText('排序')
          .bindPopup(this.sortMenuVisible, {
            builder: this.SortMenu,
            placement: Placement.BottomRight,
            popupColor: '#00000000',
            enableArrow: false,
            autoCancel: true,
            width: REMOTE_MENU_WIDTH,
            onStateChange: (event: PopupStateChangeParam) => {
              this.sortMenuVisible = event.isVisible;
            }
          });
      }
      .width('100%')
      .padding({ left: 12, right: 12, top: 8 + this.appTopInset, bottom: 8 });

      if (this.searchMode) {
        Row() {
          TextInput({ text: this.searchKey, placeholder: '搜索' })
            .layoutWeight(1)
            .height(40)
            .fontSize(TITLE_SMALL)
            .onChange((value: string) => {
              this.searchKey = value;
            });
          Text('清除')
            .fontSize(BODY_SMALL)
            .fontColor(this.themeColorAccent)
            .onClick(() => {
              this.searchKey = '';
            });
        }
        .width('100%')
        .padding({ left: 16, right: 16, bottom: 8 });
      }

      this.PathBar();

      if (this.isLoading && this.visibleItems().length === 0) {
        Column() {
          LoadingProgress().width(40).height(40).color(this.themeColorAccent);
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center);
      } else if (this.visibleItems().length === 0) {
        Column() {
          Text('没有内容')
            .fontSize(BODY_MEDIUM)
            .fontColor(this.themeColorTextTertiary);
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center);
      } else {
        List({ space: REMOTE_ROW_GAP }) {
          ForEach(this.visibleItems(), (book: RemoteBook) => {
            ListItem() {
              this.RemoteRow(book);
            }
          }, (book: RemoteBook) => `${book.path}_${book.isOnBookShelf ? '1' : '0'}_${this.isSelected(book) ? '1' : '0'}`);
        }
        .width('100%')
        .layoutWeight(1)
        .padding({ left: 16, right: 16 })
        .scrollBar(BarState.Off);
      }

      // 选择模式底栏，对齐上游 `SelectionActions`（清除 / 全选 / 反选 + 「添加至书架」）。
      if (this.selectedPaths.length > 0) {
        Row({ space: 8 }) {
          Text(`已选 ${this.selectedPaths.length} 项`)
            .fontSize(BODY_SMALL)
            .fontColor(this.themeColorTextSecondary)
            .layoutWeight(1);
          Text('清除')
            .fontSize(BODY_SMALL)
            .fontColor(this.themeColorAccent)
            .padding({ left: 8, right: 8, top: 6, bottom: 6 })
            .onClick(() => this.clearSelection());
          Text('全选')
            .fontSize(BODY_SMALL)
            .fontColor(this.themeColorAccent)
            .padding({ left: 8, right: 8, top: 6, bottom: 6 })
            .onClick(() => this.selectAllCheckable());
          Text('反选')
            .fontSize(BODY_SMALL)
            .fontColor(this.themeColorAccent)
            .padding({ left: 8, right: 8, top: 6, bottom: 6 })
            .onClick(() => this.invertSelection());
          Text(this.busy ? '导入中…' : '添加至书架')
            .fontSize(LABEL_LARGE)
            .fontColor(this.themeColorSurfacePrimary)
            .padding({ left: 14, right: 14, top: 8, bottom: 8 })
            .borderRadius(16)
            .backgroundColor(this.busy ? this.themeColorTextTertiary : this.themeColorAccent)
            .onClick(() => {
              this.addBooks(this.selectedBooks());
            });
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 8, bottom: 8 });
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.themePureBlack ? '#000000' : this.themeAppBackground)
    .bindSheet(this.activeSheet.length > 0, this.SheetContent(), {
      height: SheetSize.FIT_CONTENT,
      dragBar: true,
      showClose: false,
      backgroundColor: this.themeColorSurfaceTertiary,
      onDisappear: () => {
        this.activeSheet = '';
        this.editingServer = undefined;
      }
    })
  }

  @Builder
  private SortMenu() {
    UiMenuPanel({
      items: this.sortMenuItems(),
      panelWidth: REMOTE_MENU_WIDTH,
      onSelect: (key: string) => {
        this.sortMenuVisible = false;
        if (key === 'name') {
          this.toggleSort(RemoteBookSort.Name);
        } else if (key === 'time') {
          this.toggleSort(RemoteBookSort.Default);
        }
      }
    });
  }
}
