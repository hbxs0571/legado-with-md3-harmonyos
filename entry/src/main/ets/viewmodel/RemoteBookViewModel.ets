/**
 * 远程书籍页容器（对齐上游 `ui/book/import/remote/RemoteBookViewModel.kt`，542 行）。
 *
 * 上游形态：
 * - `InternalState` + `InteractionState` + `NavigationState` 三层 StateFlow，
 *   `uiState = combine(...)` 派生 `RemoteBookUiState`；
 * - `dispatch(intent)` 单一入口，`onIntent(intent)` 按 `when` 分支；
 * - 一次性效果走 `MutableSharedFlow<RemoteBookEffect>`（`ShowToast` / `OpenBook` 等）。
 *
 * 本地没有 Flow，沿用第十一表 cache / 书籍编辑页的「状态对象 + 推送 sink」约定：
 * - `bindStateSink()` 绑定即回推当前值，之后每次状态变更推一次**新对象**；
 * - `bindEffectSink()` 推一次性效果；
 * - `onIntent(intent)` 单入口，clone → 分支 → publish；
 * - 页面 `aboutToDisappear` 调 `dispose()` 断开两个 sink。
 *
 * ## 与上游的偏离（都是本地形态决定，不是删项）
 *
 * 1. **三层状态合成一个 `RemoteBookUiState`**：上游 combine 里的派生
 *    （`pathNames` / `canGoBack` / `sortBooks` / 搜索过滤）在本地是纯函数，放在
 *    `RemoteBookContract.ets` 里，页面与容器共用，判定只有一份。
 * 2. **导入/打开书的落点在宿主**：上游 `addToBookshelf` 直接用 `LocalBook.importFiles`
 *    写库；本地导入走页面注入的 `onImportRemoteFile(localPath, origin, filename)` 回调
 *    （宿主 `Index` 的既有链路），打开本地书走 `onOpenBook(book)` 回调。容器不碰 UI 导航。
 * 3. **服务器配置表单**：上游是独立 `ServerConfigViewModel`，本地页面原先就内联在
 *    `RemoteBookPage` 内；本轮一并按「状态归属」搬入本容器，字段一一对应，不是新增。
 */
import { Context } from '@kit.AbilityKit';
import { Book } from '../model/Book';
import {
  RemoteBook, isRemoteArchive, selectableRemotePaths
} from '../model/RemoteBook';
import { RemoteBookDav, RemoteBookRepository } from '../data/repository/RemoteBookRepository';
import { ServerRepository } from '../data/repository/ServerRepository';
import { OtherSettingsRepository } from '../data/repository/OtherSettingsRepository';
import { Server, WebDavConfig } from '../model/Server';
import { copyOtherSettings } from '../data/repository/OtherSettingsRepository';
import { AppLog } from '../lib/AppLog';
import { DEFAULT_WEBDAV_ID } from '../lib/WebDavConfig';
import {
  RemoteBookUiState, RemoteBookIntent, RemoteBookEffect,
  RemoteBookEffectKind, RemoteBookDialog, emptyRemoteBookUiState, cloneRemoteBookUiState
} from '../data/model/RemoteBookContract';

/** 宿主注入：导入一本已下载的远端书，返回是否成功。 */
export type RemoteBookImportHandler = (
  localPath: string, origin: string, filename: string) => Promise<boolean>;
/** 宿主注入：打开书架上已有的书。 */
export type RemoteBookOpenHandler = (book: Book) => void;

export class RemoteBookViewModel {
  private state: RemoteBookUiState = emptyRemoteBookUiState();
  private stateSink: ((state: RemoteBookUiState) => void) | undefined = undefined;
  private effectSink: ((effect: RemoteBookEffect) => void) | undefined = undefined;
  private readonly remoteBook: RemoteBookRepository;
  private readonly servers: ServerRepository;
  private readonly otherSettings: OtherSettingsRepository;
  /** 书架上的本地书，由页面 `@Prop books` 注入（上游 `localBooks`）。 */
  private books: Book[] = [];
  private disposed: boolean = false;

  constructor(remoteBook: RemoteBookRepository, servers: ServerRepository,
    otherSettings: OtherSettingsRepository) {
    this.remoteBook = remoteBook;
    this.servers = servers;
    this.otherSettings = otherSettings;
  }

  /** 宿主书架变化时同步进来（`@Prop books` 是单向的，页面需显式转发）。 */
  attachBooks(books: Book[]): void {
    this.books = books.slice(0);
  }

  /** 绑定状态出口；绑定即回推当前值。 */
  bindStateSink(sink: (state: RemoteBookUiState) => void): void {
    this.stateSink = sink;
    sink(this.state);
  }

  bindEffectSink(sink: (effect: RemoteBookEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): RemoteBookUiState {
    return this.state;
  }

  /** 页面离开时断开两个 sink，之后的推送全部丢弃。 */
  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.effectSink = undefined;
  }

  /**
   * 单一意图入口。异步分支（加载/导入/保存服务器）不在此处同步 publish，
   * 由各自的 async 方法在操作前后改状态并 publish。
   */
  onIntent(context: Context, intent: RemoteBookIntent,
    onImport: RemoteBookImportHandler, onOpenBook: RemoteBookOpenHandler): void {
    switch (intent.kind) {
      case 'Initialize':
        this.initData(context).catch((error: Object) => this.reportInitError(error));
        break;
      case 'Refresh':
        // 上游 refreshData() 重列的是「当前目录」，不是根目录。
        this.refreshCurrentDir(context).catch((error: Object) => this.reportLoadError(error));
        break;
      case 'ToggleSearchMode': {
        const next = cloneRemoteBookUiState(this.state);
        next.searchMode = intent.enabled;
        if (!intent.enabled) {
          next.searchKey = '';
        }
        this.state = next;
        this.publish();
        break;
      }
      case 'SetSearchKey': {
        const next = cloneRemoteBookUiState(this.state);
        next.searchKey = intent.key;
        this.state = next;
        this.publish();
        break;
      }
      case 'ToggleSort': {
        const next = cloneRemoteBookUiState(this.state);
        if (next.sortKey === intent.sort) {
          next.sortAscending = !next.sortAscending;
        } else {
          next.sortKey = intent.sort;
          next.sortAscending = true;
        }
        this.state = next;
        this.publish();
        break;
      }
      case 'ToggleSelection': {
        const book = intent.book;
        if (book !== undefined) {
          this.toggleSelectionPath(book.path);
        }
        break;
      }
      case 'SelectAll': {
        const next = cloneRemoteBookUiState(this.state);
        next.selectedPaths = selectableRemotePaths(next.items);
        this.state = next;
        this.publish();
        break;
      }
      case 'InvertSelection': {
        const next = cloneRemoteBookUiState(this.state);
        const checkable = selectableRemotePaths(next.items);
        const inverted: string[] = [];
        for (let i = 0; i < checkable.length; i++) {
          const path = checkable[i];
          if (path !== undefined && next.selectedPaths.indexOf(path) < 0) {
            inverted.push(path);
          }
        }
        next.selectedPaths = inverted;
        this.state = next;
        this.publish();
        break;
      }
      case 'ClearSelection': {
        const next = cloneRemoteBookUiState(this.state);
        next.selectedPaths = [];
        this.state = next;
        this.publish();
        break;
      }
      case 'OpenItem': {
        const book = intent.book;
        if (book === undefined) {
          break;
        }
        this.openItem(context, book, onOpenBook).catch((error: Object) =>
          this.emitMessage(error instanceof Error ? error.message : String(error)));
        break;
      }
      case 'NavigateBack': {
        const next = cloneRemoteBookUiState(this.state);
        const newStack = next.dirStack.slice(0, next.dirStack.length - 1);
        next.dirStack = newStack;
        next.selectedPaths = [];
        this.state = next;
        this.publish();
        const lastPath = newStack.length > 0 ? newStack[newStack.length - 1].path : '';
        this.loadRemoteBookList(context, lastPath).catch((error: Object) => this.reportLoadError(error));
        break;
      }
      case 'NavigateToLevel': {
        const next = cloneRemoteBookUiState(this.state);
        if (intent.index < 0 || intent.index > next.dirStack.length) {
          break;
        }
        let targetPath = '';
        if (intent.index === 0) {
          next.dirStack = [];
        } else {
          const newStack = next.dirStack.slice(0, intent.index);
          next.dirStack = newStack;
          targetPath = newStack.length > 0 ? newStack[newStack.length - 1].path : '';
        }
        next.selectedPaths = [];
        this.state = next;
        this.publish();
        this.loadRemoteBookList(context, targetPath).catch((error: Object) => this.reportLoadError(error));
        break;
      }
      case 'ToggleSortMenu': {
        const next = cloneRemoteBookUiState(this.state);
        next.sortMenuVisible = !next.sortMenuVisible;
        this.state = next;
        this.publish();
        break;
      }
      case 'SetSortMenu': {
        const next = cloneRemoteBookUiState(this.state);
        next.sortMenuVisible = intent.enabled;
        this.state = next;
        this.publish();
        break;
      }
      case 'ShowServers': {
        const next = cloneRemoteBookUiState(this.state);
        next.activeSheet = 'servers';
        next.editingServer = undefined;
        this.state = next;
        this.publish();
        break;
      }
      case 'OpenServersSheet': {
        const next = cloneRemoteBookUiState(this.state);
        next.activeSheet = 'servers';
        this.state = next;
        this.publish();
        break;
      }
      case 'CloseSheet': {
        const next = cloneRemoteBookUiState(this.state);
        next.activeSheet = '';
        next.editingServer = undefined;
        this.state = next;
        this.publish();
        break;
      }
      case 'OpenServerConfig': {
        const next = cloneRemoteBookUiState(this.state);
        const server = intent.server;
        next.editingServer = server;
        if (server !== undefined) {
          const parsed = this.remoteBook.parseConfigForEdit(server.config ?? '');
          next.serverName = server.name;
          next.serverUrl = parsed.url;
          next.serverUsername = parsed.username;
          next.serverPassword = parsed.password;
        } else {
          next.serverName = '';
          next.serverUrl = '';
          next.serverUsername = '';
          next.serverPassword = '';
        }
        next.showPassword = false;
        next.activeSheet = 'serverConfig';
        this.state = next;
        this.publish();
        break;
      }
      case 'SetServerField': {
        const next = cloneRemoteBookUiState(this.state);
        if (intent.field === 'name') {
          next.serverName = intent.value;
        } else if (intent.field === 'url') {
          next.serverUrl = intent.value;
        } else if (intent.field === 'username') {
          next.serverUsername = intent.value;
        } else if (intent.field === 'password') {
          next.serverPassword = intent.value;
        }
        this.state = next;
        this.publish();
        break;
      }
      case 'ToggleShowPassword': {
        const next = cloneRemoteBookUiState(this.state);
        next.showPassword = !next.showPassword;
        this.state = next;
        this.publish();
        break;
      }
      case 'SaveServer':
        this.saveServer(context).catch((error: Object) => this.reportSaveError(error, '保存服务器失败'));
        break;
      case 'DeleteServer': {
        const server = intent.server;
        if (server !== undefined) {
          this.deleteServer(context, server).catch((error: Object) =>
            this.reportSaveError(error, '删除服务器失败'));
        }
        break;
      }
      case 'SelectServer':
        this.selectServer(context, intent.serverId).catch((error: Object) =>
          this.reportSaveError(error, '保存服务器选择失败'));
        break;
      case 'SetDialog': {
        const book = intent.book;
        if (book === undefined) {
          break;
        }
        this.setDialog(book, intent.dialogMode);
        break;
      }
      case 'DismissDialog': {
        const next = cloneRemoteBookUiState(this.state);
        next.dialogMode = '';
        next.dialogBook = undefined;
        this.state = next;
        this.publish();
        break;
      }
      default:
        break;
    }
  }

  /**
   * 对齐上游 `initData()`：解析当前选中的服务器，失败弹 toast 且关闭 loading。
   * 成功后再由页面调 `Refresh` 列目录（上游 `onSuccess` 回调即页面里 `loadRemoteBookList`）。
   */
  async initData(context: Context): Promise<boolean> {
    const serverId: number = this.otherSettings.get().remoteServerId;
    try {
      const dav: RemoteBookDav = await this.remoteBook.resolveDav(context, serverId);
      const next = cloneRemoteBookUiState(this.state);
      next.dav = dav;
      next.isLoading = false;
      next.selectedServerId = dav.isDefault ? DEFAULT_WEBDAV_ID : dav.serverId;
      this.state = next;
      this.publish();
      // 上游 initData(onSuccess) 的 onSuccess 回调就是页面的 loadRemoteBookList()，
      // 本地把这一步固化进容器，页面只发一个 Initialize 意图即可。
      await this.loadRemoteBookList(context);
      return true;
    } catch (error) {
      this.emitMessage(`初始化webDav出错:${error instanceof Error ? error.message : String(error)}`);
      const next = cloneRemoteBookUiState(this.state);
      next.isLoading = false;
      this.state = next;
      this.publish();
      return false;
    }
  }

  /** 对齐上游 `loadRemoteBookList(path)`：加载目录，成功替换 items，失败弹 toast。 */
  async loadRemoteBookList(context: Context, path?: string): Promise<void> {
    const dav = this.state.dav;
    if (dav === undefined) {
      return;
    }
    let loading = cloneRemoteBookUiState(this.state);
    loading.isLoading = true;
    this.state = loading;
    this.publish();
    try {
      const books = await this.remoteBook.loadBooks(context, dav, path ?? '', this.books);
      const next = cloneRemoteBookUiState(this.state);
      next.items = books;
      this.state = next;
      this.publish();
    } catch (error) {
      const message = `获取webDav书籍出错\n${error instanceof Error ? error.message : String(error)}`;
      AppLog.put(message);
      this.emitMessage(message);
    } finally {
      const done = cloneRemoteBookUiState(this.state);
      done.isLoading = false;
      this.state = done;
      this.publish();
    }
  }

  /**
   * 对齐上游 `addToBookshelf(remoteBooks)`：逐本下载 → 宿主导入 → 写 origin → 清选择 → 刷新。
   * 上游 `isUploading` 对应本地 `busy`。
   */
  async addBooks(context: Context, books: RemoteBook[],
    onImport: RemoteBookImportHandler): Promise<void> {
    const dav = this.state.dav;
    if (dav === undefined || this.state.busy || books.length === 0) {
      return;
    }
    this.updateBusy(true);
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
          localPath = await this.remoteBook.downloadBook(context, dav, book);
          const origin = this.remoteBook.buildOrigin(book, dav.serverId);
          const ok = await onImport(localPath, origin, book.filename);
          if (ok) {
            success += 1;
          } else {
            failed += 1;
          }
        } catch (error) {
          failed += 1;
          AppLog.put(`[RemoteBook] 导入出错：${book.filename} → ${
            error instanceof Error ? error.message : String(error)}`);
        } finally {
          this.remoteBook.removeTempFile(localPath);
        }
      }
    } finally {
      this.updateBusy(false);
    }
    const cleared = cloneRemoteBookUiState(this.state);
    cleared.selectedPaths = [];
    this.state = cleared;
    this.publish();
    await this.refreshCurrentDir(context);
    this.emitMessage(failed === 0
      ? `已导入 ${success} 本`
      : `已导入 ${success} 本，${failed} 本失败`);
  }

  /** 重列当前目录（dirStack 栈顶路径），对齐上游 refreshData()。 */
  private async refreshCurrentDir(context: Context): Promise<void> {
    const stack = this.state.dirStack;
    const current = stack.length > 0 ? stack[stack.length - 1].path : '';
    await this.loadRemoteBookList(context, current);
  }

  /** 进入子目录：压栈后列新目录。 */
  async navigateToDir(context: Context, book: RemoteBook): Promise<void> {
    const next = cloneRemoteBookUiState(this.state);
    next.dirStack = [...next.dirStack, book];
    next.selectedPaths = [];
    this.state = next;
    this.publish();
    await this.loadRemoteBookList(context, book.path);
  }

  /**
   * 点列表项：目录进下一层；未上架切换勾选；已在书架则打开（压缩包走确认框）。
   */
  private async openItem(context: Context, book: RemoteBook,
    onOpenBook: RemoteBookOpenHandler): Promise<void> {
    if (book.contentType === 'folder') {
      await this.navigateToDir(context, book);
      return;
    }
    if (!book.isOnBookShelf) {
      this.toggleSelectionPath(book.path);
      return;
    }
    if (isRemoteArchive(book.filename)) {
      this.setDialog(book, 'downloadArchive');
      return;
    }
    const local = this.remoteBook.findBookByFileName(this.books, book.filename);
    if (local !== undefined) {
      this.emitOpenBook(local);
    }
  }

  /** 对齐上游 `selectServer`：先改选中态再 initData（失败时面板仍显示新选中）。 */
  async selectServer(context: Context, serverId: number): Promise<void> {
    try {
      const settings = copyOtherSettings(this.otherSettings.get());
      settings.remoteServerId = serverId;
      await this.otherSettings.save(context, settings);
    } catch (error) {
      this.emitMessage(error instanceof Error ? error.message : '保存服务器选择失败');
      return;
    }
    const next = cloneRemoteBookUiState(this.state);
    next.selectedServerId = serverId;
    next.dirStack = [];
    next.selectedPaths = [];
    this.state = next;
    this.publish();
    // 上游 selectServer 先 update remoteServerId 再 initData；initData 里 resolveDav 可能抛错，
    // 选中态必须先改，否则面板继续显示旧服务器。save() 已刷新缓存，这里不再手动改。
    // initData 内部已含一次 loadRemoteBookList（上游 onSuccess 回调），不要再列第二遍。
    await this.initData(context);
  }

  /** 对齐上游 `saveServer(server)`：落库；若正是当前服务器则重新初始化。 */
  async saveServer(context: Context): Promise<void> {
    const state = this.state;
    const name = state.serverName.trim();
    const url = state.serverUrl.trim();
    if (name.length === 0 || url.length === 0) {
      return;
    }
    const configObject: WebDavConfig = {
      url: url,
      username: state.serverUsername,
      password: state.serverPassword
    };
    const config = JSON.stringify(configObject);
    const existing = state.editingServer;
    const server: Server = {
      id: existing !== undefined ? existing.id : this.servers.nextId(),
      name: name,
      type: existing !== undefined ? existing.type : 'WEBDAV',
      config: config,
      sortNumber: existing !== undefined ? existing.sortNumber : state.servers.length
    };
    await this.servers.saveOne(context, server);
    const next = cloneRemoteBookUiState(this.state);
    next.servers = this.servers.getAll();
    next.editingServer = undefined;
    next.activeSheet = 'servers';
    this.state = next;
    this.publish();
    if (this.otherSettings.get().remoteServerId === server.id) {
      // initData 已含一次列目录（上游 onSuccess），不重复调用。
      await this.initData(context);
    }
  }

  /** 删除服务器：落库；若删的正是当前服务器则切回默认。 */
  async deleteServer(context: Context, server: Server): Promise<void> {
    await this.servers.deleteOne(context, server);
    const next = cloneRemoteBookUiState(this.state);
    next.servers = this.servers.getAll();
    this.state = next;
    this.publish();
    if (this.otherSettings.get().remoteServerId === server.id) {
      await this.selectServer(context, DEFAULT_WEBDAV_ID);
    }
  }

  /**
   * 页面初始化时读取服务器列表。
   * 冷启动直接 `getAll()` 会拿到空缓存，先 `load(context)` 一次
   * （对齐页面原先 `await appContainer().server.load(context)` 的行为）。
   */
  async loadServers(context: Context): Promise<void> {
    try {
      await this.servers.load(context);
    } catch (error) {
      AppLog.put(`[RemoteBook] 读取服务器列表失败：${
        error instanceof Error ? error.message : String(error)}`);
    }
    const next = cloneRemoteBookUiState(this.state);
    next.servers = this.servers.getAll();
    this.state = next;
    this.publish();
  }

  /** 供宿主在「打开压缩包」确认框走完后续流程时清空对话框态。 */
  setDialog(book: RemoteBook, dialogMode: RemoteBookDialog): void {
    const next = cloneRemoteBookUiState(this.state);
    next.dialogBook = book;
    next.dialogMode = dialogMode;
    this.state = next;
    this.publish();
  }

  /** 勾选/取消一个路径（只有非目录且未上架的项可勾选）。 */
  private toggleSelectionPath(path: string): void {
    const next = cloneRemoteBookUiState(this.state);
    const selected = next.selectedPaths.indexOf(path);
    if (selected >= 0) {
      next.selectedPaths = next.selectedPaths.filter((item: string) => item !== path);
    } else {
      next.selectedPaths = [...next.selectedPaths, path];
    }
    this.state = next;
    this.publish();
  }

  private updateBusy(busy: boolean): void {
    const next = cloneRemoteBookUiState(this.state);
    next.busy = busy;
    this.state = next;
    this.publish();
  }

  private publish(): void {
    if (this.disposed) {
      return;
    }
    const sink = this.stateSink;
    if (sink !== undefined) {
      sink(this.state);
    }
  }

  private emitMessage(message: string): void {
    if (this.disposed || message.length === 0) {
      return;
    }
    const sink = this.effectSink;
    if (sink !== undefined) {
      const effect = new RemoteBookEffect();
      effect.kind = RemoteBookEffectKind.ShowMessage;
      effect.message = message;
      sink(effect);
    }
  }

  private emitOpenBook(book: Book): void {
    if (this.disposed) {
      return;
    }
    const sink = this.effectSink;
    if (sink !== undefined) {
      const effect = new RemoteBookEffect();
      effect.kind = RemoteBookEffectKind.OpenBook;
      effect.book = book;
      sink(effect);
    }
  }

  private reportInitError(error: Object): void {
    this.emitMessage(`初始化webDav出错:${error instanceof Error ? error.message : String(error)}`);
  }

  private reportLoadError(error: Object): void {
    this.emitMessage(`获取webDav书籍出错\n${error instanceof Error ? error.message : String(error)}`);
  }

  private reportSaveError(error: Object, prefix: string): void {
    const message = error instanceof Error ? error.message : String(error);
    this.emitMessage(message.length > 0 ? message : prefix);
  }
}
