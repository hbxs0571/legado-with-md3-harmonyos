/**
 * 「所有书签」页状态容器。
 *
 * 逐项对齐上游 `ui/book/bookmark/AllBookmarkViewModel.kt`（300 行）：
 *   - 上游 `library = combine(bookmarkRepository.flowAll(), markingGateway.flowAll())`
 *     与 `uiState = combine(library, searchQuery, selectedBook, targetMarkingId).mapLatest(::buildUiState)`，
 *     本地没有 Flow，改为「两个仓储各读一次 → 内存里跑同一套 `buildUiState`」，动作后 `refresh()`；
 *   - `buildUiState` 的五步（聚 key → 逐本算计数与命中 → 过滤 → 排序 → 选中的书与明细）逐行照搬，
 *     包括「只在未进书且有搜索词时算 `matchedMarkingId`」和「明细按 (章节序, 章内偏移) 升序」；
 *   - `Export` 上游在 ViewModel 里直接开输出流写盘，本地 ArkTS 必须先由页面弹
 *     `DocumentViewPicker.save()` 拿 URI，所以 intent 带的是落点 `path`，写盘仍在容器做。
 *
 * 三处本地适配，都在代码处注明：
 *   1. **书籍查找**。上游 `bookRepository.getBook(name, author)` 按书名+作者查；本地
 *      `BookRepository` 没有这个方法，用 `loadImportedBooks()` 取全部在架书后按
 *      `title` + `author` 匹配。找不到时与上游一致：`coverPath`/`sourceOrigin`/`bookUrl` 留空。
 *   2. **笔记的正文摘录**。上游从 `anchorJson` 反序列化 `TextProcessAnchor` 取
 *      `selectedText` 与 `chapterPosition`；本地 `ReaderMarking` 把这两项拍平成字段，直接读。
 *   3. **批5 三支本地 intent**（任务书批5 :152 / :153）：`ToggleSortDescending` 落盘到
 *      `BookmarkListSettingsRepository`；`DeleteEntries` / `ExportSelected` 是批量操作。
 *      上游书签页没有选择模式，这三支是为「盘面 :152 批量删除」补的，页面上有独立入口。
 */

import { Context } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import {
  AllBookmarkBookKey,
  AllBookmarkBookUi,
  AllBookmarkDetailItemUi,
  AllBookmarkEffect,
  AllBookmarkIntent,
  AllBookmarkUiState,
  allBookmarkEffectShowMessage,
  emptyAllBookmarkUiState
} from '../domain/contract/AllBookmarkContract';
import { Book, bookCoverColor, bookCoverMark } from '../model/Book';
import { BookGroup } from '../model/BookGroup';
import { ReaderBookmark } from '../model/ReaderBookmark';
import { ReaderMarking } from '../model/ReaderMarking';
import { isPrivateBook, PRIVATE_STORE_GRANTED_BOOK_KEYS, PRIVATE_STORE_GRANTED_GROUP_IDS,
  PRIVATE_UNLOCK_EVERY_TIME, requiresPrivateUnlock } from '../data/repository/PrivateAccessRepository';
import { ReaderBookmarkExporter } from '../data/repository/ReaderBookmarkExporter';
import { appContainer } from '../di/AppContainer';
import { AppLog } from '../lib/AppLog';
import { Strings } from '../lib/Strings';

/** 上游 `Bookmark.matches(key)`：书名与作者都相等才算同一本。 */
function bookmarkMatches(bookmark: ReaderBookmark, key: AllBookmarkBookKey): boolean {
  return bookmark.bookName === key.name && bookmark.bookAuthor === key.author;
}

/** 上游 `BookMarking.matches(key)`。 */
function markingMatches(marking: ReaderMarking, key: AllBookmarkBookKey): boolean {
  return marking.bookName === key.name && marking.bookAuthor === key.author;
}

/** 上游 `BookMarking.matchesNoteQuery`：备注 / 划线文本 / 章名，忽略大小写。 */
function markingMatchesNoteQuery(marking: ReaderMarking, query: string): boolean {
  const needle = query.toLocaleLowerCase();
  return marking.note.toLocaleLowerCase().includes(needle) ||
    marking.selectedText.toLocaleLowerCase().includes(needle) ||
    marking.chapterName.toLocaleLowerCase().includes(needle);
}

/** 上游 `BookmarkDetailItemUi.matchesDetailQuery`：章名 / 摘录 / 备注，忽略大小写。 */
function detailItemMatchesQuery(item: AllBookmarkDetailItemUi, query: string): boolean {
  const needle = query.toLocaleLowerCase();
  return item.chapterName.toLocaleLowerCase().includes(needle) ||
    item.excerpt.toLocaleLowerCase().includes(needle) ||
    item.note.toLocaleLowerCase().includes(needle);
}

/** 书籍主键比较：上游 `data class BookmarkBookKey` 的相等语义。 */
function sameBookKey(left: AllBookmarkBookKey | undefined,
  right: AllBookmarkBookKey | undefined): boolean {
  if (left === undefined || right === undefined) { return left === right; }
  return left.name === right.name && left.author === right.author;
}

export class AllBookmarkViewModel {

  private state: AllBookmarkUiState = emptyAllBookmarkUiState();
  private stateSink: ((state: AllBookmarkUiState) => void) | undefined = undefined;
  private effectSink: ((effect: AllBookmarkEffect) => void) | undefined = undefined;

  /** 上游 `MutableStateFlow` 三个：搜索词、选中的书、待定位笔记。 */
  private searchQueryValue: string = '';
  private selectedBookValue: AllBookmarkBookKey | undefined = undefined;
  private targetMarkingIdValue: string = '';

  /** 两个仓储的原始表，等价上游 `library` 这条 combine 流。 */
  private bookmarks: ReaderBookmark[] = [];
  private markings: ReaderMarking[] = [];

  /** 在架书缓存：上游 `bookRepository.getBook(name, author)` 每本书查一次，本地一次性取全表。 */
  private cachedBooks: Book[] = [];

  /**
   * 用户分组快照，只用于私密判定（上游 `rememberPrivateLockedBookUrls` 里
   * `privateContentGateway.factsOf(url)` 的本地等价物）。
   */
  private cachedGroups: BookGroup[] = [];

  /** 落盘偏好：上游恒升序，本地批5（:153）多一个方向。 */
  private sortDescendingValue: boolean = false;

  /** 串行任务链：写盘、写库都排队，避免并发覆盖。 */
  private taskChain: Promise<void> = Promise.resolve();

  private context: Context | undefined = undefined;

  bindStateSink(sink: (state: AllBookmarkUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: AllBookmarkEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): AllBookmarkUiState {
    return this.snapshot();
  }

  /** 等当前排队的写盘/写库任务全部落地（页面切走前用）。 */
  awaitIdle(): Promise<void> {
    return this.taskChain;
  }

  /**
   * 重算一次状态，不重读两张表。
   *
   * 上游靠 `privateAccessGateway.state` / `.settings` 两条流驱动 `rememberPrivateLockedBookUrls`
   * 重算；本地没有流，由页面在私密相关 `@StorageProp` 变化时显式调这里，遮罩才会跟着变。
   * `onIntent` 里只改内存字段（搜索词 / 选中的书 / 定位笔记）的分支也走这里 —— 这些字段
   * 是 `compose()` 的输入，改完必须重算 `this.state`，否则 `publish()` 发出去的还是旧快照。
   */
  refresh(): void {
    this.state = this.compose(this.state.error);
    this.publish();
  }

  /** 首屏加载：读两张表 + 排序方向偏好，然后跑一次 `buildUiState`。 */
  initialize(context: Context): void {
    this.context = context;
    this.enqueue(async (): Promise<void> => {
      try {
        this.bookmarks = await appContainer().readerBookmark.load(context);
        this.markings = await appContainer().readerMarking.load(context);
        this.sortDescendingValue = await appContainer().bookmarkListSettings.loadSortDescending(context);
        await this.refreshBooks();
      } catch (error) {
        this.state = this.compose(error instanceof Error ? error.message : String(error));
        this.publish();
        return;
      }
      this.state = this.compose('');
      this.publish();
    });
  }

  dispose(): void {
    this.stateSink = undefined;
    this.effectSink = undefined;
    this.context = undefined;
  }

  onIntent(intent: AllBookmarkIntent): void {
    if (intent.kind === 'SetSearchQuery') {
      this.searchQueryValue = intent.textValue;
      this.refresh();
      return;
    }
    if (intent.kind === 'OpenBook') {
      // 上游：进书同时清搜索词并记下要定位的笔记
      this.selectedBookValue = intent.bookKey;
      this.targetMarkingIdValue = intent.targetMarkingId;
      this.searchQueryValue = '';
      this.refresh();
      return;
    }
    if (intent.kind === 'CloseBook') {
      this.selectedBookValue = undefined;
      this.targetMarkingIdValue = '';
      this.searchQueryValue = '';
      this.refresh();
      return;
    }
    if (intent.kind === 'TargetConsumed') {
      this.targetMarkingIdValue = '';
      this.refresh();
      return;
    }
    if (intent.kind === 'UpdateBookmark') {
      this.updateBookmark(intent.bookmark);
      return;
    }
    if (intent.kind === 'DeleteBookmark') {
      this.deleteBookmark(intent.bookmark);
      return;
    }
    if (intent.kind === 'Export') {
      this.exportBook(intent.textValue, intent.boolValue, intent.bookKey, false, []);
      return;
    }
    if (intent.kind === 'ToggleSortDescending') {
      this.toggleSortDescending();
      return;
    }
    if (intent.kind === 'DeleteEntries') {
      this.deleteEntries(intent.ids, intent.secondIds);
      return;
    }
    if (intent.kind === 'ExportSelected') {
      this.exportBook(intent.textValue, intent.boolValue, intent.bookKey, true, intent.ids);
      return;
    }
  }

  /**
   * 上游 `buildUiState(raw)` 的本地实现。
   *
   * 五步与上游一一对应，唯一差别是书籍查找（见文件头适配 1）与方向（批5 :153）：
   * 上游 `sortedWith(compareBy(chapterIndex, chapterPosition))` 恒升序，本地在
   * `sortDescending` 为真时把两个比较键都取反 —— 与 `AllBookmarksPage` 现有行为一致。
   */
  private compose(errorMessage: string): AllBookmarkUiState {
    const query = this.searchQueryValue.trim();
    const books: AllBookmarkBookUi[] = [];
    const bookMap = this.bookIndex();
    // 1. 聚 key：书签与笔记各出一次「书名+作者」，去重
    const keys: AllBookmarkBookKey[] = [];
    this.bookmarks.forEach((bookmark: ReaderBookmark) => {
      this.appendKey(keys, { name: bookmark.bookName, author: bookmark.bookAuthor });
    });
    this.markings.forEach((marking: ReaderMarking) => {
      this.appendKey(keys, { name: marking.bookName, author: marking.bookAuthor });
    });
    // 2. 逐本算计数、命中笔记、封面
    keys.forEach((key: AllBookmarkBookKey) => {
      const bookMarkings = this.markings.filter((marking: ReaderMarking) => markingMatches(marking, key));
      let matchedMarkingId = '';
      // 上游只在「没进书 && 有搜索词」时算命中；进书后由明细列表自己过滤
      if (this.selectedBookValue === undefined && query.length > 0) {
        const hit = bookMarkings.find((marking: ReaderMarking) => markingMatchesNoteQuery(marking, query));
        matchedMarkingId = hit === undefined ? '' : hit.id;
      }
      const book = bookMap.get(`${key.name}\u0000${key.author}`);
      const item: AllBookmarkBookUi = {
        key: key,
        bookId: book === undefined ? '' : book.id,
        coverPath: book === undefined ? '' : (book.customCoverUri ?? book.coverUri ?? ''),
        coverColor: book === undefined ? '#39424B' : bookCoverColor(book),
        coverMark: book === undefined ? (key.name.length > 0 ? key.name.substring(0, 1) : '书') : bookCoverMark(book),
        sourceOrigin: book === undefined ? '' : (book.origin ?? ''),
        bookUrl: book === undefined ? '' : (book.androidOriginalPath ?? book.contentPath ?? book.id),
        bookmarkCount: this.bookmarks.filter((bookmark: ReaderBookmark) => bookmarkMatches(bookmark, key)).length,
        markingCount: bookMarkings.length,
        matchedMarkingId: matchedMarkingId,
        locked: this.isLocked(book)
      };
      // 3. 过滤：进了书就全留；没进书且有搜索词时只留有笔记命中的
      if (this.selectedBookValue !== undefined || query.length === 0 || matchedMarkingId.length > 0) {
        books.push(item);
      }
    });
    // 4. 按书名升序（上游 `sortedBy { it.key.name }`）
    books.sort((left: AllBookmarkBookUi, right: AllBookmarkBookUi): number => {
      if (left.key.name === right.key.name) { return 0; }
      return left.key.name < right.key.name ? -1 : 1;
    });
    // 5. 选中的书：先在本表里找，找不到按 key 现造一份（上游同一回退）
    let selected: AllBookmarkBookUi | undefined = undefined;
    if (this.selectedBookValue !== undefined) {
      const key = this.selectedBookValue;
      const found = books.find((item: AllBookmarkBookUi) => sameBookKey(item.key, key));
      if (found !== undefined) {
        selected = found;
      } else {
        const book = bookMap.get(`${key.name}\u0000${key.author}`);
        selected = {
          key: key,
          bookId: book === undefined ? '' : book.id,
          coverPath: book === undefined ? '' : (book.customCoverUri ?? book.coverUri ?? ''),
          coverColor: book === undefined ? '#39424B' : bookCoverColor(book),
          coverMark: book === undefined ? (key.name.length > 0 ? key.name.substring(0, 1) : '书') : bookCoverMark(book),
          sourceOrigin: book === undefined ? '' : (book.origin ?? ''),
          bookUrl: book === undefined ? '' : (book.androidOriginalPath ?? book.contentPath ?? book.id),
          bookmarkCount: this.bookmarks.filter((bookmark: ReaderBookmark) => bookmarkMatches(bookmark, key)).length,
          markingCount: this.markings.filter((marking: ReaderMarking) => markingMatches(marking, key)).length,
          matchedMarkingId: '',
          locked: this.isLocked(book)
        };
      }
    }
    // 6. 明细：书签 + 笔记合成一表，按 (章节序, 章内偏移) 排序
    let detailItems: AllBookmarkDetailItemUi[] = [];
    if (selected !== undefined) {
      const key = selected.key;
      const merged: AllBookmarkDetailItemUi[] = [];
      this.bookmarks
        .filter((bookmark: ReaderBookmark) => bookmarkMatches(bookmark, key))
        .forEach((bookmark: ReaderBookmark) => {
          merged.push({
            stableId: `bookmark:${bookmark.createdAt}`,
            kind: 'bookmark',
            recordId: `${bookmark.createdAt}`,
            chapterIndex: bookmark.chapterIndex,
            chapterPosition: bookmark.chapterPosition,
            chapterName: bookmark.chapterName,
            excerpt: bookmark.bookText,
            note: bookmark.content,
            sourceUrl: bookmark.bookUrl,
            bookmark: bookmark
          });
        });
      this.markings
        .filter((marking: ReaderMarking) => markingMatches(marking, key))
        .forEach((marking: ReaderMarking) => {
          merged.push({
            stableId: `marking:${marking.id}`,
            kind: 'note',
            recordId: marking.id,
            chapterIndex: marking.chapterIndex,
            chapterPosition: marking.chapterPosition,
            chapterName: marking.chapterName,
            excerpt: marking.selectedText,
            note: marking.note,
            sourceUrl: marking.bookUrl,
            bookmark: undefined
          });
        });
      const direction = this.sortDescendingValue ? -1 : 1;
      detailItems = merged
        .filter((item: AllBookmarkDetailItemUi) => query.length === 0 || detailItemMatchesQuery(item, query))
        .sort((left: AllBookmarkDetailItemUi, right: AllBookmarkDetailItemUi): number => {
          if (left.chapterIndex !== right.chapterIndex) {
            return (left.chapterIndex - right.chapterIndex) * direction;
          }
          return (left.chapterPosition - right.chapterPosition) * direction;
        });
    }
    return {
      isLoading: false,
      books: books,
      selectedBook: selected,
      detailItems: detailItems,
      searchQuery: this.searchQueryValue,
      targetMarkingId: this.targetMarkingIdValue,
      error: errorMessage,
      sortDescending: this.sortDescendingValue
    };
  }

  /** 在架书按「书名+作者」建索引；同名同作者取第一本（与上游 `getBook` 一致）。 */
  private bookIndex(): Map<string, Book> {
    const index = new Map<string, Book>();
    for (const book of this.cachedBooks) {
      const key = `${book.title}\u0000${book.author}`;
      if (!index.has(key)) { index.set(key, book); }
    }
    return index;
  }

  /** 读一次在架书，供封面与书源信息使用。 */
  private async refreshBooks(): Promise<void> {
    const context = this.context;
    if (context === undefined) { return; }
    try {
      this.cachedBooks = await appContainer().book.loadImportedBooks(context);
    } catch (error) {
      AppLog.put(`所有书签：读取书架失败 ${error instanceof Error ? error.message : String(error)}`);
      this.cachedBooks = [];
    }
    // 分组是同步读（`BookGroupRepository.getAll()` 读的是内存表），失败时留空 ——
    // 判定链在拿不到分组时会退化成「不锁」，与私密开关关闭同效。
    try {
      this.cachedGroups = appContainer().bookGroup.getAll();
    } catch (error) {
      AppLog.put(`所有书签：读取分组失败 ${error instanceof Error ? error.message : String(error)}`);
      this.cachedGroups = [];
    }
  }

  /** 私密分组 id（`BookshelfPage.ets:1746-1750` 同口径）。 */
  private privateGroupIds(): number[] {
    return this.cachedGroups
      .filter((group: BookGroup) => group.isPrivate === true)
      .map((group: BookGroup) => group.groupId);
  }

  /** 这本书命中的第一个私密分组 id，没有则 0。 */
  private privateGroupIdOf(book: Book): number {
    const names = book.groupNames ?? [];
    const hit = this.cachedGroups.find((group: BookGroup) =>
      group.isPrivate === true && names.includes(group.groupName));
    return hit === undefined ? 0 : hit.groupId;
  }

  /**
   * 这本书当前要不要遮罩（上游 `rememberPrivateLockedBookUrls` 的本地实现）。
   *
   * 判定链照 `BookshelfPage.ets:1767-1781 isBookLocked`，只是入口换成「按 bookUrl 找书」：
   * 上游按 `factsOf(bookUrl)` 查事实，本地书签表里没有 bookUrl 指向书架的稳定键，
   * 所以容器在 `compose()` 里已经按书名+作者找回 `Book`，这里直接拿 `Book` 判。
   */
  private isLocked(book: Book | undefined): boolean {
    if (book === undefined) { return false; }
    const settings = appContainer().privateAccess.get();
    if (!settings.enabled) { return false; }
    if (!settings.verifyOnOpenBook) { return false; }
    if (!isPrivateBook(book, this.privateGroupIds())) { return false; }
    const key = appContainer().book.bookUrlOf(book);
    const groupId = this.privateGroupIdOf(book);
    if (settings.unlockScope === PRIVATE_UNLOCK_EVERY_TIME) {
      const granted = AppStorage.get<string[]>(PRIVATE_STORE_GRANTED_BOOK_KEYS) ?? [];
      const grantedGroups = AppStorage.get<number[]>(PRIVATE_STORE_GRANTED_GROUP_IDS) ?? [];
      return !(granted.indexOf(key) >= 0 || (groupId > 0 && grantedGroups.indexOf(groupId) >= 0));
    }
    if (settings.unlocked) { return false; }
    return requiresPrivateUnlock(key, groupId);
  }

  /** 上游 `UpdateBookmark`：`bookmarkRepository.save(bookmark)`。 */
  private updateBookmark(bookmark: ReaderBookmark | undefined): void {
    if (bookmark === undefined) { return; }
    const context = this.context;
    if (context === undefined) { return; }
    this.enqueue(async (): Promise<void> => {
      const next: ReaderBookmark[] = [];
      for (const item of this.bookmarks) {
        next.push(item.id === bookmark.id ? bookmark : item);
      }
      try {
        await appContainer().readerBookmark.save(context, next);
        this.bookmarks = next;
        this.state = this.compose('');
        this.publish();
      } catch (error) {
        this.emit(allBookmarkEffectShowMessage(
          `保存书签失败：${error instanceof Error ? error.message : String(error)}`));
      }
    });
  }

  /** 上游 `DeleteBookmark`：`bookmarkRepository.delete(bookmark)`。 */
  private deleteBookmark(bookmark: ReaderBookmark | undefined): void {
    if (bookmark === undefined) { return; }
    const context = this.context;
    if (context === undefined) { return; }
    this.enqueue(async (): Promise<void> => {
      const next = this.bookmarks.filter((item: ReaderBookmark) => item.id !== bookmark.id);
      try {
        await appContainer().readerBookmark.save(context, next);
        this.bookmarks = next;
        this.state = this.compose('');
        this.publish();
      } catch (error) {
        this.emit(allBookmarkEffectShowMessage(
          `删除书签失败：${error instanceof Error ? error.message : String(error)}`));
      }
    });
  }

  /**
   * 批5（:152）批量删除：书签与笔记分属两个仓储，各自整表重写。
   * `bookmarkIds` 是 `createdAt` 字符串（表主键），`markingIds` 是 `ReaderMarking.id`。
   */
  private deleteEntries(bookmarkIds: string[], markingIds: string[]): void {
    const context = this.context;
    if (context === undefined) { return; }
    if (bookmarkIds.length === 0 && markingIds.length === 0) { return; }
    this.enqueue(async (): Promise<void> => {
      const bookmarkSet = new Set<string>(bookmarkIds);
      const markingSet = new Set<string>(markingIds);
      const nextBookmarks = this.bookmarks.filter((item: ReaderBookmark) => !bookmarkSet.has(`${item.createdAt}`));
      const nextMarkings = this.markings.filter((item: ReaderMarking) => !markingSet.has(item.id));
      const removed = (this.bookmarks.length - nextBookmarks.length) + (this.markings.length - nextMarkings.length);
      try {
        if (nextBookmarks.length !== this.bookmarks.length) {
          await appContainer().readerBookmark.save(context, nextBookmarks);
          this.bookmarks = nextBookmarks;
        }
        if (nextMarkings.length !== this.markings.length) {
          await appContainer().readerMarking.save(context, nextMarkings);
          this.markings = nextMarkings;
        }
        this.state = this.compose('');
        this.publish();
        this.emit(allBookmarkEffectShowMessage(`已删除 ${removed} 条`));
      } catch (error) {
        this.emit(allBookmarkEffectShowMessage(
          `书签删除失败，请重试：${error instanceof Error ? error.message : String(error)}`));
      }
    });
  }

  /** 批5（:153）：翻方向并落盘，失败时回滚界面值。 */
  private toggleSortDescending(): void {
    const next = !this.sortDescendingValue;
    this.sortDescendingValue = next;
    this.state = this.compose('');
    this.publish();
    const context = this.context;
    if (context === undefined) { return; }
    this.enqueue(async (): Promise<void> => {
      try {
        await appContainer().bookmarkListSettings.saveSortDescending(context, next);
      } catch (error) {
        this.sortDescendingValue = !next;
        this.state = this.compose('');
        this.publish();
        this.emit(allBookmarkEffectShowMessage('排序方向保存失败，请重试'));
      }
    });
  }

  /**
   * 上游 `exportBook(treeUri, markdown, key)`。
   *
   * 差别只在落点：上游自己 `FileDoc.fromUri(treeUri, true).createFileIfNotExist(fileName)`，
   * 本地页面已经用 `DocumentViewPicker.save()` 建好文件，这里直接按 `path` 写。
   * `selectedOnly` 为真时只导出 `ids`（`stableId`）命中的条目（批5 :152）。
   */
  private exportBook(path: string, isMarkdown: boolean, key: AllBookmarkBookKey | undefined,
    selectedOnly: boolean, ids: string[]): void {
    if (path.trim().length === 0) { return; }
    if (key === undefined) { return; }
    const context = this.context;
    if (context === undefined) { return; }
    this.enqueue(async (): Promise<void> => {
      const idSet = new Set<string>(ids);
      const bookmarks = this.bookmarks
        .filter((item: ReaderBookmark) => bookmarkMatches(item, key))
        .filter((item: ReaderBookmark) => !selectedOnly || idSet.has(`bookmark:${item.createdAt}`));
      const markings = this.markings
        .filter((item: ReaderMarking) => markingMatches(item, key))
        .filter((item: ReaderMarking) => !selectedOnly || idSet.has(`marking:${item.id}`));
      if (bookmarks.length === 0 && markings.length === 0) {
        this.emit(allBookmarkEffectShowMessage(Strings.get('no_bookmarks_to_export')));
        return;
      }
      const content = isMarkdown
        ? ReaderBookmarkExporter.toAllBookmarksMarkdown(key.name, key.author, bookmarks, markings)
        : ReaderBookmarkExporter.toAllBookmarksJson(bookmarks, markings);
      let file: fileIo.File | undefined = undefined;
      try {
        file = fileIo.openSync(path,
          fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
        fileIo.writeSync(file.fd, content);
        this.emit(allBookmarkEffectShowMessage(Strings.get('export_success')));
      } catch (error) {
        AppLog.put(`所有书签导出失败：${error instanceof Error ? error.message : String(error)}`,
          error instanceof Error ? error : undefined);
        this.emit(allBookmarkEffectShowMessage('书签导出失败'));
      } finally {
        if (file !== undefined) {
          try {
            fileIo.closeSync(file);
          } catch (_) {
          }
        }
      }
    });
  }

  /** 去重追加书籍 key（上游 `.distinct()`）。 */
  private appendKey(keys: AllBookmarkBookKey[], key: AllBookmarkBookKey): void {
    for (const item of keys) {
      if (item.name === key.name && item.author === key.author) { return; }
    }
    keys.push(key);
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain.then(task).catch((error: Error) => {
      AppLog.put(`所有书签：任务失败 ${error.message}`);
    });
  }

  private publish(): void {
    const sink = this.stateSink;
    if (sink !== undefined) {
      sink(this.snapshot());
    }
  }

  private emit(effect: AllBookmarkEffect): void {
    const sink = this.effectSink;
    if (sink !== undefined) {
      sink(effect);
    }
  }

  /** 状态快照：数组与对象都深拷贝，避免界面与容器共享引用。 */
  private snapshot(): AllBookmarkUiState {
    const books: AllBookmarkBookUi[] = this.state.books.map((item: AllBookmarkBookUi): AllBookmarkBookUi => {
      return {
        key: { name: item.key.name, author: item.key.author },
        bookId: item.bookId,
        coverPath: item.coverPath,
        coverColor: item.coverColor,
        coverMark: item.coverMark,
        sourceOrigin: item.sourceOrigin,
        bookUrl: item.bookUrl,
        bookmarkCount: item.bookmarkCount,
        markingCount: item.markingCount,
        matchedMarkingId: item.matchedMarkingId,
        locked: item.locked
      };
    });
    const detailItems: AllBookmarkDetailItemUi[] =
      this.state.detailItems.map((item: AllBookmarkDetailItemUi): AllBookmarkDetailItemUi => {
        return {
          stableId: item.stableId,
          kind: item.kind,
          recordId: item.recordId,
          chapterIndex: item.chapterIndex,
          chapterPosition: item.chapterPosition,
          chapterName: item.chapterName,
          excerpt: item.excerpt,
          note: item.note,
          sourceUrl: item.sourceUrl,
          bookmark: item.bookmark === undefined ? undefined : {
            id: item.bookmark.id, bookId: item.bookmark.bookId,
            bookName: item.bookmark.bookName, bookAuthor: item.bookmark.bookAuthor,
            bookUrl: item.bookmark.bookUrl, chapterIndex: item.bookmark.chapterIndex,
            chapterName: item.bookmark.chapterName, chapterPosition: item.bookmark.chapterPosition,
            bookText: item.bookmark.bookText, content: item.bookmark.content,
            createdAt: item.bookmark.createdAt
          }
        };
      });
    const selected = this.state.selectedBook;
    return {
      isLoading: this.state.isLoading,
      books: books,
      selectedBook: selected === undefined ? undefined : {
        key: { name: selected.key.name, author: selected.key.author },
        bookId: selected.bookId,
        coverPath: selected.coverPath,
        coverColor: selected.coverColor,
        coverMark: selected.coverMark,
        sourceOrigin: selected.sourceOrigin,
        bookUrl: selected.bookUrl,
        bookmarkCount: selected.bookmarkCount,
        markingCount: selected.markingCount,
        matchedMarkingId: selected.matchedMarkingId,
        locked: selected.locked
      },
      detailItems: detailItems,
      searchQuery: this.state.searchQuery,
      targetMarkingId: this.state.targetMarkingId,
      error: this.state.error,
      sortDescending: this.state.sortDescending
    };
  }
}
