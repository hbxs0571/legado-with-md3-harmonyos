/**
 * 「所有书签」页契约。
 *
 * 逐条对齐上游 `ui/book/bookmark/AllBookmarkViewModel.kt`（300 行）：
 * `BookmarkBookKey` / `BookmarkBookUi` / `BookmarkDetailItemUi` / `BookmarkUiState` /
 * `AllBookmarkIntent`（7 支）/ `AllBookmarkEffect`（1 支）。
 *
 * 本地适配四处，都写在对应字段旁：
 * 1. **sealed → 判别字段**。上游 `sealed interface BookmarkDetailItemUi` 有 `SavedBookmark`
 *    与 `Marking` 两支；ArkTS 无密封类，用 `kind` 判别字段 + 平铺字段表达，与
 *    `UiStateBasics.ets` 文件头的既有约定一致。
 * 2. **ImmutableList → 普通数组**。本地不引 `kotlinx.collections.immutable`，靠「状态对象
 *    整体替换、数组不就地改」保证等价语义。
 * 3. **导出参数**。上游 `Export(treeUri: Uri, isMarkdown, book)` 在 ViewModel 里直接
 *    `FileDoc.fromUri(...).createFileIfNotExist(fileName).openOutputStream()` 写盘；本地
 *    ArkTS 必须先由页面弹 `DocumentViewPicker.save()` 拿 URI，容器只拿到落点路径。
 *    所以 Intent 承载 `path` + `isMarkdown` + 书名作者，写盘仍由容器做（与
 *    `ReplaceRuleViewModel.exportSelection(path)` 同口径）。
 * 4. **批5 两处本地扩展**（任务书批5 :152 / :153，上游无对应物，保留并标注）：
 *    `ToggleSortDescending` 与 `DeleteEntries` / `ExportSelected` 批量操作。
 */
import { ReaderBookmark } from '../../model/ReaderBookmark';

/**
 * 上游 `AllBookmarkViewModel.kt:38` `data class BookmarkBookKey(val name: String, val author: String)`。
 *
 * 上游用「书名 + 作者」而不是 bookUrl 作书籍主键：同一本书换源后 bookUrl 会变，但书名作者不变，
 * 书签与笔记仍应归到一起。
 */
export interface AllBookmarkBookKey {
  name: string;
  author: string;
}

/** 上游 `AllBookmarkViewModel.kt:41-50` `BookmarkBookUi`。 */
export interface AllBookmarkBookUi {
  key: AllBookmarkBookKey;
  /** 本地书籍主键（`Book.id`），用于找回 `Book` 取封面；书不在书架时为空串。 */
  bookId: string;
  /** 上游 `coverPath`：`book.getDisplayCover()`，本地是自定义封面优先的 coverUri。 */
  coverPath: string;
  /** 本地占位封面用的底色与首字（上游由内置封面图提供）。 */
  coverColor: string;
  coverMark: string;
  /** 上游 `sourceOrigin`：`book.origin`。 */
  sourceOrigin: string;
  bookUrl: string;
  bookmarkCount: number;
  markingCount: number;
  /** 搜索命中的那条笔记 id；为空表示这本不是「笔记命中」进来的。 */
  matchedMarkingId: string;
  /**
   * 私密且未获准（上游 `BookOverview` 的 `locked`）。
   *
   * 上游由 `rememberPrivateLockedBookUrls(books.mapNotNull { it.bookUrl })` 现算，
   * 依赖 `privateAccessGateway.state` / `.settings` 两条流；本地没有流，改为容器在
   * `compose()` 里按当前快照算好放进状态，页面再用 `@StorageProp` 订阅私密开关
   * 触发重绘并调 `refresh()` 重算（见 `AllBookmarksPage.ets`）。
   *
   * 锁定态下：整块文字不渲染、不铺占位条、不显示「已隐藏」，只留模糊封面。
   */
  locked: boolean;
}

/** 上游 `BookmarkDetailItemUi` 的两支。 */
export type AllBookmarkDetailKind = 'bookmark' | 'note';

/**
 * 上游 `BookmarkDetailItemUi`：`SavedBookmark(bookmark)` 与 `Marking(marking, selectedText)`。
 *
 * 上游 `stableId` 分别是 `"bookmark:${time}"` 与 `"marking:${id}"`；本地沿用同一格式，
 * 这样列表 key 与选中集合在两端语义一致。
 */
export interface AllBookmarkDetailItemUi {
  stableId: string;
  kind: AllBookmarkDetailKind;
  /** 底层记录主键：书签是 `createdAt`（表主键 time），笔记是 `ReaderMarking.id`。 */
  recordId: string;
  chapterIndex: number;
  chapterPosition: number;
  chapterName: string;
  /** 书签的 `bookText` / 笔记的 `selectedText`。 */
  excerpt: string;
  /** 书签的 `content` / 笔记的 `note`。 */
  note: string;
  /** 记录自带的书源地址，与当前书籍不一致时页面显示「其他书源」。 */
  sourceUrl: string;
  /**
   * 上游 `SavedBookmark(bookmark)` 携带的完整书签记录：编辑弹层要把它发回
   * `UpdateBookmark` / `DeleteBookmark`；笔记支（`Marking`）没有对应物，为 undefined。
   */
  bookmark: ReaderBookmark | undefined;
}

/** 上游 `AllBookmarkViewModel.kt:52-60` `BookmarkUiState`。 */
export interface AllBookmarkUiState {
  isLoading: boolean;
  books: AllBookmarkBookUi[];
  selectedBook: AllBookmarkBookUi | undefined;
  detailItems: AllBookmarkDetailItemUi[];
  searchQuery: string;
  /** 进入某本书后要滚到的那条笔记；滚完由 `TargetConsumed` 清空。 */
  targetMarkingId: string;
  /** 上游 `error: Throwable?`；本地存已格式化文案。 */
  error: string;
  /** 任务书批5（:153）：排列方向，落盘在 `BookmarkListSettingsRepository`。上游恒升序。 */
  sortDescending: boolean;
}

export function emptyAllBookmarkUiState(): AllBookmarkUiState {
  return {
    isLoading: true,
    books: [],
    selectedBook: undefined,
    detailItems: [],
    searchQuery: '',
    targetMarkingId: '',
    error: '',
    sortDescending: false
  };
}

/** 上游 `AllBookmarkIntent`（7 支）+ 本地批5 三支。 */
export type AllBookmarkIntentKind =
  'SetSearchQuery' | 'OpenBook' | 'CloseBook' | 'TargetConsumed' |
  'UpdateBookmark' | 'DeleteBookmark' | 'Export' |
  'ToggleSortDescending' | 'DeleteEntries' | 'ExportSelected';

/**
 * 单一 intent 结构 + `kind` 判别（ArkTS 无 sealed class，与 `ReplaceRuleContract.ets` 同范式）。
 *
 * 槽位分工：
 * - `textValue` —— 搜索词 / 导出落点路径 / 导出书名
 * - `secondText` —— 导出作者
 * - `boolValue` —— `isMarkdown`
 * - `ids` —— 批量删除的书签 `recordId`，或批量导出选中的 `stableId`
 * - `secondIds` —— 批量删除的笔记 `recordId`
 * - `bookKey` —— `OpenBook` 的目标书
 * - `targetMarkingId` —— `OpenBook` 顺带定位的笔记
 * - `bookmark` —— `UpdateBookmark` / `DeleteBookmark` 的目标书签
 */
export interface AllBookmarkIntent {
  kind: AllBookmarkIntentKind;
  textValue: string;
  secondText: string;
  boolValue: boolean;
  ids: string[];
  secondIds: string[];
  bookKey: AllBookmarkBookKey | undefined;
  targetMarkingId: string;
  bookmark: ReaderBookmark | undefined;
}

function allBookmarkIntent(kind: AllBookmarkIntentKind): AllBookmarkIntent {
  return {
    kind: kind,
    textValue: '',
    secondText: '',
    boolValue: false,
    ids: [],
    secondIds: [],
    bookKey: undefined,
    targetMarkingId: '',
    bookmark: undefined
  };
}

export function allBookmarkIntentSetSearchQuery(query: string): AllBookmarkIntent {
  const it = allBookmarkIntent('SetSearchQuery');
  it.textValue = query;
  return it;
}

/** 上游 `OpenBook(key, targetMarkingId = null)`。 */
export function allBookmarkIntentOpenBook(key: AllBookmarkBookKey,
  targetMarkingId: string = ''): AllBookmarkIntent {
  const it = allBookmarkIntent('OpenBook');
  it.bookKey = key;
  it.targetMarkingId = targetMarkingId;
  return it;
}

export function allBookmarkIntentCloseBook(): AllBookmarkIntent {
  return allBookmarkIntent('CloseBook');
}

export function allBookmarkIntentTargetConsumed(): AllBookmarkIntent {
  return allBookmarkIntent('TargetConsumed');
}

export function allBookmarkIntentUpdateBookmark(bookmark: ReaderBookmark): AllBookmarkIntent {
  const it = allBookmarkIntent('UpdateBookmark');
  it.bookmark = bookmark;
  return it;
}

export function allBookmarkIntentDeleteBookmark(bookmark: ReaderBookmark): AllBookmarkIntent {
  const it = allBookmarkIntent('DeleteBookmark');
  it.bookmark = bookmark;
  return it;
}

/**
 * 上游 `Export(treeUri, isMarkdown, book)`。
 *
 * 本地 `path` 是页面用 `DocumentViewPicker.save()` 拿到的目标文件 URI 字符串；
 * 页面负责弹选择器并给出默认文件名（`ReaderBookmarkExporter.buildAllBookmarksFileName`），
 * 容器负责取数、生成内容与写盘。
 */
export function allBookmarkIntentExport(path: string, isMarkdown: boolean,
  bookName: string, bookAuthor: string): AllBookmarkIntent {
  const it = allBookmarkIntent('Export');
  it.textValue = path;
  it.boolValue = isMarkdown;
  it.secondText = bookAuthor;
  it.bookKey = { name: bookName, author: bookAuthor };
  return it;
}

/** 任务书批5（:153）：翻转排列方向。上游没有方向开关。 */
export function allBookmarkIntentToggleSortDescending(): AllBookmarkIntent {
  return allBookmarkIntent('ToggleSortDescending');
}

/**
 * 任务书批5（:152）：批量删除。
 *
 * 书签与笔记在两个仓储里，分开传 `recordId`，容器各自整表重写落盘。
 */
export function allBookmarkIntentDeleteEntries(bookmarkIds: string[],
  markingIds: string[]): AllBookmarkIntent {
  const it = allBookmarkIntent('DeleteEntries');
  it.ids = bookmarkIds;
  it.secondIds = markingIds;
  return it;
}

/**
 * 任务书批5（:152）：批量导出选中条目。
 *
 * `ids` 是选中的 `stableId` 列表；`path` 与 `isMarkdown` 的语义同 `Export`。
 */
export function allBookmarkIntentExportSelected(ids: string[], isMarkdown: boolean, path: string,
  bookName: string, bookAuthor: string): AllBookmarkIntent {
  const it = allBookmarkIntent('ExportSelected');
  it.ids = ids;
  it.boolValue = isMarkdown;
  it.textValue = path;
  it.secondText = bookAuthor;
  it.bookKey = { name: bookName, author: bookAuthor };
  return it;
}

/**
 * 上游 `AllBookmarkEffect`（只有 `ShowMessage`）。
 *
 * `actionLabel` / `url` 与其余规则容器同口径，本页用不到时留空。
 */
export interface AllBookmarkEffect {
  kind: string;
  message: string;
  actionLabel: string;
  url: string;
}

export function allBookmarkEffectShowMessage(message: string, actionLabel: string = '',
  url: string = ''): AllBookmarkEffect {
  return { kind: 'ShowMessage', message: message, actionLabel: actionLabel, url: url };
}
