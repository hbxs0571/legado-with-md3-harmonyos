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
  remoteBookDisplayName,
  RemoteBook,
  RemoteBookSort,
  remoteBookIsDir
} from '../model/RemoteBook';
import { Server } from '../model/Server';
import { RemoteBookDav } from '../data/repository/RemoteBookRepository';
import { DEFAULT_WEBDAV_ID } from '../lib/WebDavConfig';
import { AppLog } from '../lib/AppLog';
import { appContainer } from '../di/AppContainer';
import { Strings } from '../lib/Strings';
import {
  RemoteBookUiState, RemoteBookIntent, RemoteBookEffectKind, emptyRemoteBookUiState,
  remoteBookIntent, remoteBookBoolIntent, remoteBookKeyIntent, remoteBookSortIntent,
  remoteBookItemIntent, remoteBookIndexIntent, remoteBookServerIntent,
  remoteBookServerIdIntent, remoteBookFieldIntent,
  remoteBookPathNames, remoteBookVisibleItems, remoteBookIsSelected,
  remoteBookIsCheckable, remoteBookSelectedBooks, remoteBookSortMenuItems
} from '../data/model/RemoteBookContract';
import {
  RemoteBookViewModel, RemoteBookImportHandler, RemoteBookOpenHandler
} from '../viewmodel/RemoteBookViewModel';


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

  /**
   * 书架上的书，用于「已在书架」判定（上游 `localBooks`）。
   * 容器持有快照，父级书架变化时必须同步进去并重列当前目录，否则导入后判定读到旧值。
   */
  @Prop @Watch('onBooksChanged') books: Book[] = [];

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

  /**
   * 页面唯一的状态源（批5 容器化）：22 个散落的 @State 收敛到容器的一个 UiState 对象，
   * 由 `bindStateSink` 整份回推 —— ArkTS 的 @State 只跟踪一层，就地改字段不会重绘。
   * UI 区直接读 `this.uiState.xxx`；所有写操作都改走 `dispatch(intent)`，
   * 页面不再直接持有可写业务态。
   *
   * 注意（E-060）：不要在 struct 里写「读 @State 字段的自定义 getter」（如
   * `get activeSheet() { return this.uiState.activeSheet }`）。ArkTS 编译器会把这类
   * getter 整个丢掉，运行时 `this.activeSheet` 是 undefined，进页即崩。
   */
  @State uiState: RemoteBookUiState = emptyRemoteBookUiState();
  private model: RemoteBookViewModel | undefined = undefined;

  aboutToAppear(): void {
    this.bindModel();
  }

  aboutToDisappear(): void {
    if (this.model !== undefined) {
      this.model.dispose();
      this.model = undefined;
    }
  }

  /** 父级书架变化时同步进容器并重列当前目录，让「已在书架」标记及时刷新。 */
  private onBooksChanged(): void {
    if (this.model === undefined) {
      return;
    }
    this.model.attachBooks(this.books);
    // 只在容器已初始化（dav 已就绪）后重列，避免冷启动竞态。
    if (this.uiState.dav !== undefined) {
      this.refreshData();
    }
  }

  /** 建容器并绑两个 sink；状态整份替换，效果转成页面既有的 onMessage / onOpenBook。 */
  private bindModel(): void {
    if (this.model !== undefined) {
      this.model.attachBooks(this.books);
      return;
    }
    const model = new RemoteBookViewModel(
      appContainer().remoteBook, appContainer().server, appContainer().otherSettings);
    model.bindStateSink((state: RemoteBookUiState): void => {
      this.uiState = state;
    });
    model.bindEffectSink((effect): void => {
      if (effect.kind === RemoteBookEffectKind.ShowMessage) {
        this.onMessage(effect.message);
      } else if (effect.kind === RemoteBookEffectKind.OpenBook && effect.book !== undefined) {
        this.onOpenBook(effect.book!);
      }
    });
    model.attachBooks(this.books);
    this.model = model;
    const context = this.context();
    if (context === undefined) {
      this.onMessage('初始化webDav出错:无法获取应用上下文');
      return;
    }
    // 冷启动 getAll() 是空缓存，先 load 一次，再 initData（原页面的两步）。
    model.loadServers(context).catch((error: Object) =>
      AppLog.put(`[RemoteBook] 读取服务器列表失败：${
        error instanceof Error ? error.message : String(error)}`));
    this.initData();
  }

  /** 把所有意图转给容器；context / 宿主回调在这里注入，页面其余方法只负责组装 Intent。 */
  private dispatch(intent: RemoteBookIntent): void {
    const model = this.model;
    const context = this.context();
    if (model === undefined || context === undefined) {
      return;
    }
    const onImport: RemoteBookImportHandler = this.onImportRemoteFile;
    const onOpen: RemoteBookOpenHandler = (book: Book): void => { this.onOpenBook(book); };
    model.onIntent(context, intent, onImport, onOpen);
  }

  // ---- 以下 helper 保留原签名供 UI 调用，实现全部转调容器（批5 状态归属）----

  private context(): Context | undefined {
    return this.getUIContext().getHostContext();
  }

  private initData(): void {
    this.dispatch(remoteBookIntent('Initialize'));
  }

  private loadServers(): void {
    // loadServers 在 bindModel 里已随 Initialize 一并执行，这里保留空实现供可能的外部调用。
  }

  private refreshData(): void {
    this.dispatch(remoteBookIntent('Refresh'));
  }

  private navigateToDir(book: RemoteBook): void {
    // 进入子目录：容器没有单独 intent，用 OpenItem 走同一条分支（目录→压栈→列目录）。
    this.dispatch(remoteBookItemIntent('OpenItem', book));
  }

  private navigateBack(): void {
    this.dispatch(remoteBookIntent('NavigateBack'));
  }

  private navigateToLevel(index: number): void {
    this.dispatch(remoteBookIndexIntent('NavigateToLevel', index));
  }

  private pathNames(): string[] {
    return remoteBookPathNames(this.uiState);
  }

  private visibleItems(): RemoteBook[] {
    return remoteBookVisibleItems(this.uiState);
  }

  private toggleSort(sort: number): void {
    this.dispatch(remoteBookSortIntent('ToggleSort', sort));
  }

  private isSelected(book: RemoteBook): boolean {
    return remoteBookIsSelected(this.uiState, book.path);
  }

  private isCheckable(book: RemoteBook): boolean {
    return remoteBookIsCheckable(book);
  }

  private toggleSelection(book: RemoteBook): void {
    this.dispatch(remoteBookItemIntent('ToggleSelection', book));
  }

  private selectAllCheckable(): void {
    this.dispatch(remoteBookIntent('SelectAll'));
  }

  private invertSelection(): void {
    this.dispatch(remoteBookIntent('InvertSelection'));
  }

  private clearSelection(): void {
    this.dispatch(remoteBookIntent('ClearSelection'));
  }

  private selectedBooks(): RemoteBook[] {
    return remoteBookSelectedBooks(this.uiState);
  }

  /** 下载并导入一批远端书，对齐上游 `addToBookshelf(remoteBooks)`。 */
  private addBooks(books: RemoteBook[]): void {
    const model = this.model;
    const context = this.context();
    if (model === undefined || context === undefined || books.length === 0) {
      return;
    }
    model.addBooks(context, books, this.onImportRemoteFile).catch((error: Object) =>
      AppLog.put(`[RemoteBook] 导入出错：${
        error instanceof Error ? error.message : String(error)}`));
  }

  /**
   * 点列表项：目录进下一层；未上架切换勾选；已在书架则打开，压缩包走 `DownloadArchive` 确认框。
   */
  private onOpenItem(book: RemoteBook): void {
    this.dispatch(remoteBookItemIntent('OpenItem', book));
  }

  /** 尾部「加入」按钮，对齐上游 `onAddClick`。 */
  private onAddClick(book: RemoteBook): void {
    this.addBooks([book]);
  }

  /** 尾部「更新」按钮，对齐上游 `onUpdateClick` → `ReImport` 确认框。 */
  private onUpdateClick(book: RemoteBook): void {
    this.dispatch(remoteBookItemIntent('SetDialog', book, 'reImport'));
  }

  /** 服务器列表：首项固定「默认」，其后是 `servers` 表里的具名服务器。 */
  private selectServer(serverId: number): void {
    this.dispatch(remoteBookServerIdIntent('SelectServer', serverId));
  }

  private openServerConfig(server: Server | undefined): void {
    this.dispatch(remoteBookServerIntent('OpenServerConfig', server));
  }

  private saveServer(): void {
    this.dispatch(remoteBookIntent('SaveServer'));
  }

  private deleteServer(server: Server): void {
    this.dispatch(remoteBookServerIntent('DeleteServer', server));
  }

  private sortMenuItems(): UiMenuItem[] {
    return remoteBookSortMenuItems(this.uiState);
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

      if (this.uiState.dirStack.length > 0) {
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
          .accessibilityText(Strings.get('a11y_parent_folder'));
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
        Text(Strings.get('server_config'))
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
          .accessibilityText(Strings.get('add'));
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 8, bottom: 8 });

      Scroll() {
        Column() {
          // 首项固定「默认」，对齐上游 `selectedServerId == AppConst.DEFAULT_WEBDAV_ID` 判定。
          SelectionItemCard({
            title: '默认',
            subtitle: '应用备份的 WebDav 配置',
            isSelected: this.uiState.selectedServerId === DEFAULT_WEBDAV_ID,
            onToggleSelection: () => {
              this.selectServer(DEFAULT_WEBDAV_ID);
            }
          })
            .margin({ bottom: REMOTE_ROW_GAP });

          ForEach(this.uiState.servers, (server: Server) => {
            Row() {
              SelectionItemCard({
                title: server.name,
                subtitle: appContainer().remoteBook.parseConfigForEdit(server.config ?? '').url,
                isSelected: this.uiState.selectedServerId === server.id,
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
                .accessibilityText(Strings.get('edit'));
              AppGlyph({ name: 'delete', glyphSize: 18, tint: this.themeColorTextSecondary })
                .width(32)
                .height(32)
                .onClick(() => {
                  this.deleteServer(server);
                })
                .accessibilityText(Strings.get('delete'));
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
           this.dispatch(remoteBookIntent('CloseSheet'));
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
        Text(this.uiState.editingServer === undefined ? '添加服务器配置' : '编辑服务器配置')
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
      TextInput({ text: this.uiState.serverName, placeholder: '名称' })
        .height(44)
        .fontSize(TITLE_SMALL)
        .margin({ top: 4, bottom: 12 })
       .onChange((value: string) => {
         this.dispatch(remoteBookFieldIntent('SetServerField', 'name', value));
       });

      Text('URL')
        .fontSize(LABEL_MEDIUM)
        .fontColor(this.themeColorTextSecondary)
        .width('100%');
      TextInput({ text: this.uiState.serverUrl, placeholder: 'https://dav.example.com/dav/' })
        .height(44)
        .fontSize(TITLE_SMALL)
        .margin({ top: 4, bottom: 12 })
       .onChange((value: string) => {
         this.dispatch(remoteBookFieldIntent('SetServerField', 'url', value));
       });

      Text('用户名')
        .fontSize(LABEL_MEDIUM)
        .fontColor(this.themeColorTextSecondary)
        .width('100%');
      TextInput({ text: this.uiState.serverUsername, placeholder: '用户名' })
        .height(44)
        .fontSize(TITLE_SMALL)
        .margin({ top: 4, bottom: 12 })
       .onChange((value: string) => {
         this.dispatch(remoteBookFieldIntent('SetServerField', 'username', value));
       });

      Text('密码')
        .fontSize(LABEL_MEDIUM)
        .fontColor(this.themeColorTextSecondary)
        .width('100%');
      Row() {
        TextInput({ text: this.uiState.serverPassword, placeholder: '密码' })
          .type(this.uiState.showPassword ? InputType.Normal : InputType.Password)
          .layoutWeight(1)
          .height(44)
          .fontSize(TITLE_SMALL)
         .onChange((value: string) => {
           this.dispatch(remoteBookFieldIntent('SetServerField', 'password', value));
         });
        AppGlyph({
          name: this.uiState.showPassword ? 'visibilityOff' : 'visibility',
          glyphSize: 20,
          tint: this.themeColorTextSecondary
        })
          .width(40)
          .height(40)
         .onClick(() => {
           this.dispatch(remoteBookIntent('ToggleShowPassword'));
         })
          .accessibilityText(this.uiState.showPassword ? Strings.get('hide_password') : Strings.get('show_password'));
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
           this.dispatch(remoteBookIntent('ShowServers'));
         });
        Button('保存')
          .type(ButtonType.Normal)
          .layoutWeight(1)
          .height(40)
          .fontSize(LABEL_LARGE)
          .fontColor(this.themeColorSurfacePrimary)
          .backgroundColor(this.themeColorAccent)
          .borderRadius(20)
          .enabled(this.uiState.serverName.trim().length > 0 && this.uiState.serverUrl.trim().length > 0)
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
    if (this.uiState.activeSheet === 'serverConfig') {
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
           this.dispatch(remoteBookBoolIntent('ToggleSearchMode', !this.uiState.searchMode));
         })
         .accessibilityText(Strings.get('search'));
        AppGlyph({ name: 'cloud', glyphSize: 20, tint: this.themeColorTextPrimary })
          .width(REMOTE_ACTION_SIZE)
          .height(REMOTE_ACTION_SIZE)
         .onClick(() => {
           this.dispatch(remoteBookIntent('ShowServers'));
         })
         .accessibilityText(Strings.get('a11y_server_list'));
        AppGlyph({ name: 'more', glyphSize: 20, tint: this.themeColorTextPrimary })
          .width(REMOTE_ACTION_SIZE)
          .height(REMOTE_ACTION_SIZE)
         .onClick(() => {
           this.dispatch(remoteBookIntent('ToggleSortMenu'));
         })
         .accessibilityText(Strings.get('sort'))
          .bindPopup(this.uiState.sortMenuVisible, {
            builder: this.SortMenu,
            placement: Placement.BottomRight,
            popupColor: '#00000000',
            enableArrow: false,
            autoCancel: true,
            width: REMOTE_MENU_WIDTH,
           onStateChange: (event: PopupStateChangeParam) => {
             this.dispatch(remoteBookBoolIntent('SetSortMenu', event.isVisible));
           }
          });
      }
      .width('100%')
      .padding({ left: 12, right: 12, top: 8 + this.appTopInset, bottom: 8 });

      if (this.uiState.searchMode) {
        Row() {
          TextInput({ text: this.uiState.searchKey, placeholder: '搜索' })
            .layoutWeight(1)
            .height(40)
            .fontSize(TITLE_SMALL)
           .onChange((value: string) => {
             this.dispatch(remoteBookKeyIntent('SetSearchKey', value));
           });
          Text(Strings.get('clear'))
            .fontSize(BODY_SMALL)
            .fontColor(this.themeColorAccent)
           .onClick(() => {
             this.dispatch(remoteBookKeyIntent('SetSearchKey', ''));
           });
        }
        .width('100%')
        .padding({ left: 16, right: 16, bottom: 8 });
      }

      this.PathBar();

      if (this.uiState.isLoading && this.visibleItems().length === 0) {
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
      if (this.uiState.selectedPaths.length > 0) {
        Row({ space: 8 }) {
          Text(`已选 ${this.uiState.selectedPaths.length} 项`)
            .fontSize(BODY_SMALL)
            .fontColor(this.themeColorTextSecondary)
            .layoutWeight(1);
          Text(Strings.get('clear'))
            .fontSize(BODY_SMALL)
            .fontColor(this.themeColorAccent)
            .padding({ left: 8, right: 8, top: 6, bottom: 6 })
            .onClick(() => this.clearSelection());
          Text(Strings.get('select_all'))
            .fontSize(BODY_SMALL)
            .fontColor(this.themeColorAccent)
            .padding({ left: 8, right: 8, top: 6, bottom: 6 })
            .onClick(() => this.selectAllCheckable());
          Text('反选')
            .fontSize(BODY_SMALL)
            .fontColor(this.themeColorAccent)
            .padding({ left: 8, right: 8, top: 6, bottom: 6 })
            .onClick(() => this.invertSelection());
          Text(this.uiState.busy ? '导入中…' : '添加至书架')
            .fontSize(LABEL_LARGE)
            .fontColor(this.themeColorSurfacePrimary)
            .padding({ left: 14, right: 14, top: 8, bottom: 8 })
            .borderRadius(16)
            .backgroundColor(this.uiState.busy ? this.themeColorTextTertiary : this.themeColorAccent)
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
    .bindSheet(this.uiState.activeSheet.length > 0, this.SheetContent(), {
      height: SheetSize.FIT_CONTENT,
      dragBar: true,
      showClose: false,
      backgroundColor: this.themeColorSurfaceTertiary,
     onDisappear: () => {
       this.dispatch(remoteBookIntent('CloseSheet'));
     }
    })
  }

  @Builder
  private SortMenu() {
    UiMenuPanel({
      items: this.sortMenuItems(),
      panelWidth: REMOTE_MENU_WIDTH,
     onSelect: (key: string) => {
       this.dispatch(remoteBookBoolIntent('SetSortMenu', false));
       if (key === 'name') {
          this.toggleSort(RemoteBookSort.Name);
        } else if (key === 'time') {
          this.toggleSort(RemoteBookSort.Default);
        }
      }
    });
  }
}
