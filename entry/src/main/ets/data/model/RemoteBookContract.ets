/**
 * 远程书籍页的状态契约（批5 状态归属）。
 *
 * 对齐上游 `app/src/main/java/io/legado/app/ui/book/import/remote/RemoteBookViewModel.kt`：
 * - `RemoteBookUiState`（:62-77）：`items` / `selectedIds` / `searchKey` / `interaction`
 *   / `navigation` / `sortKey` / `sortAscending` / `servers` / `selectedServerId`；
 * - `RemoteBookIntent`（:79-100）：Initialize / Refresh / SearchToggle / SearchChange /
 *   SortToggle / SelectAll / SelectInvert / ClearSelection / ToggleSelection / OpenItem /
 *   NavigateBack / NavigateToLevel / NavigateToDir / AddBooks / SelectServer / …
 * - `RemoteBookEffect`（:102-109）：ShowToast / OpenBook / 归档确认等。
 *
 * 与上游的组织差异（不是删项，是 ArkTS 没有 Kotlin 的 data class + Flow）：
 * 1. 上游把状态拆成 `InternalState` + `InteractionState` + `NavigationState` 三层再 combine，
 *    本地合成一个 `RemoteBookUiState` class。字段一一对应，没有丢字段：
 *    `interaction.isLoading`→`isLoading`、`interaction.isUploading`→`busy`、
 *    `interaction.isSearchMode`→`searchMode`、`navigation.pathNames`→由 `pathNames()` 现算、
 *    `navigation.canGoBack`→`dirStack.length > 0`。
 * 2. 上游 `selectedIds: Set<Any>`，本地用 `selectedPaths: string[]`（路径即 id，见
 *    `RemoteBookItemUi.id = remoteBook.path`），保持顺序便于界面显示「已选 N 项」。
 * 3. 上游的服务器配置表单是独立的 `ServerConfigViewModel`；本地页面原先就在本 struct 内，
 *    本轮按「状态归属」一并搬进本容器，`serverName`~`showPassword` 五个字段对应上游
 *    `ServerConfigSheet` 的本地状态，不是新增。
 *
 * 纯计算函数（`visibleItems` / `pathNames` / `isSelected` / `isCheckable` /
 * `selectedBooks` / `sortMenuItems`）放这里而不是容器里：它们只读状态、无副作用，
 * 页面与容器共用同一份，避免两处判定漂移（对齐上游 `combine` 里的派生逻辑只写一次）。
 */
import { RemoteBook, RemoteBookSort, remoteBookIsDir,
  sortRemoteBooks } from '../../model/RemoteBook';
import { Book } from '../../model/Book';
import { RemoteBookDav } from '../../data/repository/RemoteBookRepository';
import { Server } from '../../model/Server';
import { DEFAULT_WEBDAV_ID } from '../../lib/WebDavConfig';

/** 面板态：'' | 'servers' | 'serverConfig'，一个 bindSheet 内的分支。 */
export type RemoteBookSheet = '' | 'servers' | 'serverConfig';
/** 确认框态：'' | 'downloadArchive' | 'reImport'。 */
export type RemoteBookDialog = '' | 'downloadArchive' | 'reImport';
/** 服务器配置表单字段（`SetServerField` 的 field 取值）。 */
export type RemoteServerField = 'name' | 'url' | 'username' | 'password';

/**
 * 远程书籍页完整界面态，字段与本地页面原 22 个 `@State` 一一对应。
 * 页面只留一个 `@State uiState`，业务态全部由容器持有并整份回推。
 */
export class RemoteBookUiState {
  /** 当前 WebDAV 解析结果；未初始化前为 undefined。 */
  dav: RemoteBookDav | undefined = undefined;
  /** 当前目录列出的书与子目录（未过滤/未排序）。 */
  items: RemoteBook[] = [];
  /** 目录栈，进入子目录时压栈。 */
  dirStack: RemoteBook[] = [];
  /** 勾选的项路径。 */
  selectedPaths: string[] = [];
  searchKey: string = '';
  searchMode: boolean = false;
  /** 对齐上游 `sortKey: RemoteBookSort`，本地沿用原有的 number（enum 数值）。 */
  sortKey: number = RemoteBookSort.Default;
  sortAscending: boolean = false;
  /** 上游 `interaction.isLoading`。 */
  isLoading: boolean = false;
  /** 上游 `interaction.isUploading`（批量导入中）。 */
  busy: boolean = false;
  servers: Server[] = [];
  selectedServerId: number = DEFAULT_WEBDAV_ID;
  activeSheet: RemoteBookSheet = '';
  editingServer: Server | undefined = undefined;
  serverName: string = '';
  serverUrl: string = '';
  serverUsername: string = '';
  serverPassword: string = '';
  showPassword: boolean = false;
  dialogMode: RemoteBookDialog = '';
  dialogBook: RemoteBook | undefined = undefined;
  sortMenuVisible: boolean = false;
}

/** 加载前的初始态。 */
export function emptyRemoteBookUiState(): RemoteBookUiState {
  return new RemoteBookUiState();
}

/**
 * 整体替换 `uiState`：ArkTS 的 `@State` 只跟踪一层，就地改字段不会触发重绘，
 * 必须换一个新对象（与 `BookInfoEditContract.ets:179 cloneBookInfoEditUiState` 同款）。
 */
export function cloneRemoteBookUiState(source: RemoteBookUiState): RemoteBookUiState {
  const next = new RemoteBookUiState();
  next.dav = source.dav;
  next.items = source.items.slice(0);
  next.dirStack = source.dirStack.slice(0);
  next.selectedPaths = source.selectedPaths.slice(0);
  next.searchKey = source.searchKey;
  next.searchMode = source.searchMode;
  next.sortKey = source.sortKey;
  next.sortAscending = source.sortAscending;
  next.isLoading = source.isLoading;
  next.busy = source.busy;
  next.servers = source.servers.slice(0);
  next.selectedServerId = source.selectedServerId;
  next.activeSheet = source.activeSheet;
  next.editingServer = source.editingServer;
  next.serverName = source.serverName;
  next.serverUrl = source.serverUrl;
  next.serverUsername = source.serverUsername;
  next.serverPassword = source.serverPassword;
  next.showPassword = source.showPassword;
  next.dialogMode = source.dialogMode;
  next.dialogBook = source.dialogBook;
  next.sortMenuVisible = source.sortMenuVisible;
  return next;
}

/** 对齐上游 `RemoteBookIntent` 的每一类动作。 */
export type RemoteBookIntentKind =
  | 'Initialize'
  | 'Refresh'
  | 'ToggleSearchMode'
  | 'SetSearchKey'
  | 'ToggleSort'
  | 'ToggleSelection'
  | 'SelectAll'
  | 'InvertSelection'
  | 'ClearSelection'
  | 'OpenItem'
  | 'NavigateBack'
  | 'NavigateToLevel'
  | 'ToggleSortMenu'
  | 'SetSortMenu'
  | 'OpenServersSheet'
  | 'CloseSheet'
  | 'ShowServers'
  | 'OpenServerConfig'
  | 'SetServerField'
  | 'ToggleShowPassword'
  | 'SaveServer'
  | 'DeleteServer'
  | 'SelectServer'
  | 'SetDialog'
  | 'DismissDialog';

/** 意图载体：所有字段都有默认值，工厂函数只设置本类需要的那几个。 */
export class RemoteBookIntent {
  kind: RemoteBookIntentKind = 'Initialize';
  enabled: boolean = false;
  key: string = '';
  /** ToggleSort 的排序键，取值见 `RemoteBookSort`。 */
  sort: number = RemoteBookSort.Default;
  book: RemoteBook | undefined = undefined;
  /** NavigateToLevel 的面包屑下标。 */
  index: number = 0;
  server: Server | undefined = undefined;
  serverId: number = DEFAULT_WEBDAV_ID;
  /** SetServerField 的字段名。 */
  field: RemoteServerField = 'name';
  value: string = '';
  dialogMode: RemoteBookDialog = '';
}

/** 只带 kind 的意图。 */
export function remoteBookIntent(kind: RemoteBookIntentKind): RemoteBookIntent {
  const intent = new RemoteBookIntent();
  intent.kind = kind;
  return intent;
}

/** 带布尔值的意图（ToggleSearchMode）。 */
export function remoteBookBoolIntent(kind: RemoteBookIntentKind, enabled: boolean): RemoteBookIntent {
  const intent = new RemoteBookIntent();
  intent.kind = kind;
  intent.enabled = enabled;
  return intent;
}

/** 带搜索词的意图（SetSearchKey），词放在 `key`。 */
export function remoteBookKeyIntent(kind: RemoteBookIntentKind, key: string): RemoteBookIntent {
  const intent = new RemoteBookIntent();
  intent.kind = kind;
  intent.key = key;
  return intent;
}

/** 带排序键的意图（ToggleSort）。 */
export function remoteBookSortIntent(kind: RemoteBookIntentKind, sort: number): RemoteBookIntent {
  const intent = new RemoteBookIntent();
  intent.kind = kind;
  intent.sort = sort;
  return intent;
}

/** 带远端书条目的意图（ToggleSelection / OpenItem / SetDialog 的 book）。 */
export function remoteBookItemIntent(kind: RemoteBookIntentKind, book: RemoteBook,
  dialogMode: RemoteBookDialog = ''): RemoteBookIntent {
  const intent = new RemoteBookIntent();
  intent.kind = kind;
  intent.book = book;
  intent.dialogMode = dialogMode;
  return intent;
}

/** 带下标的意图（NavigateToLevel）。 */
export function remoteBookIndexIntent(kind: RemoteBookIntentKind, index: number): RemoteBookIntent {
  const intent = new RemoteBookIntent();
  intent.kind = kind;
  intent.index = index;
  return intent;
}

/** 带服务器的意图（OpenServerConfig / DeleteServer）。 */
export function remoteBookServerIntent(kind: RemoteBookIntentKind,
  server: Server | undefined): RemoteBookIntent {
  const intent = new RemoteBookIntent();
  intent.kind = kind;
  intent.server = server;
  return intent;
}

/** 带服务器 id 的意图（SelectServer）。 */
export function remoteBookServerIdIntent(kind: RemoteBookIntentKind, serverId: number): RemoteBookIntent {
  const intent = new RemoteBookIntent();
  intent.kind = kind;
  intent.serverId = serverId;
  return intent;
}

/** 带字段名和新值的意图（SetServerField）。 */
export function remoteBookFieldIntent(kind: RemoteBookIntentKind, field: RemoteServerField,
  value: string): RemoteBookIntent {
  const intent = new RemoteBookIntent();
  intent.kind = kind;
  intent.field = field;
  intent.value = value;
  return intent;
}

/** 容器向页面推的一次性效果，对齐上游 `RemoteBookEffect`。 */
export enum RemoteBookEffectKind {
  /** 上游 `ShowToast`：页面转成 `onMessage`。 */
  ShowMessage = 0,
  /** 上游 `OpenBook`：打开书架上已有的那本。 */
  OpenBook = 1
}

export class RemoteBookEffect {
  kind: RemoteBookEffectKind = RemoteBookEffectKind.ShowMessage;
  message: string = '';
  /** OpenBook 时携带的本地书。 */
  book: Book | undefined = undefined;
}

// ---- 下面的纯计算函数只读状态，无副作用，页面与容器共用 ----

/** 面包屑文案，对齐上游 `navigation.pathNames`：默认服务器首段 `books`，具名服务器 `/`。 */
export function remoteBookPathNames(state: RemoteBookUiState): string[] {
  const dav = state.dav;
  const names: string[] = [dav !== undefined && dav.isDefault ? 'books' : '/'];
  for (let index = 0; index < state.dirStack.length; index += 1) {
    const dir = state.dirStack[index];
    if (dir !== undefined) {
      names.push(dir.filename);
    }
  }
  return names;
}

/** 对齐上游 `combine` 里的搜索过滤 + `sortBooks`。 */
export function remoteBookVisibleItems(state: RemoteBookUiState): RemoteBook[] {
  const key = state.searchKey.trim().toLowerCase();
  const filtered: RemoteBook[] = [];
  for (let index = 0; index < state.items.length; index += 1) {
    const item = state.items[index];
    if (item === undefined) {
      continue;
    }
    if (key.length > 0 && item.filename.toLowerCase().indexOf(key) < 0) {
      continue;
    }
    filtered.push(item);
  }
  return sortRemoteBooks(filtered, state.sortKey, state.sortAscending);
}

/** 是否已勾选。 */
export function remoteBookIsSelected(state: RemoteBookUiState, path: string): boolean {
  return state.selectedPaths.indexOf(path) >= 0;
}

/** 只有「非目录且未上架」的项可勾选，对齐上游 `selectAllCheckable` 的过滤条件。 */
export function remoteBookIsCheckable(book: RemoteBook): boolean {
  return !remoteBookIsDir(book) && !book.isOnBookShelf;
}

/** 勾选中的书（按当前目录顺序），对齐上游 `selectedBooks`。 */
export function remoteBookSelectedBooks(state: RemoteBookUiState): RemoteBook[] {
  const result: RemoteBook[] = [];
  for (let index = 0; index < state.items.length; index += 1) {
    const item = state.items[index];
    if (item !== undefined && state.selectedPaths.indexOf(item.path) >= 0) {
      result.push(item);
    }
  }
  return result;
}

/** 排序菜单两项，对齐上游 `sortMenuItems()`。 */
export function remoteBookSortMenuItems(state: RemoteBookUiState): UiMenuItemLike[] {
  return [
    { key: 'name', title: '按名称排序', selected: state.sortKey === RemoteBookSort.Name },
    { key: 'time', title: '按时间排序', selected: state.sortKey === RemoteBookSort.Default }
  ];
}

/** 排序菜单项结构（避免契约依赖 components/UiMenu，保持纯数据层）。 */
export interface UiMenuItemLike {
  key: string;
  title: string;
  selected: boolean;
}
