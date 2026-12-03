import { preferences } from '@kit.ArkData';
import { Bookmark } from './entities/Bookmark';
import { ReaderBookmark } from '../model/ReaderBookmark';
import { BookmarkDao } from './dao/BookmarkDao';
import { RdbQuery } from './RdbQuery';
import { BookRepository } from './BookRepository';

/**
 * 书签仓储。
 *
 * 表结构对齐上游 Bookmark.kt：主键是 time（= 本地 createdAt），
 * 没有本地独有的 id / bookId 列。这两个字段在读出时按需反推：
 *   bookId  ← 从 bookUrl 取文件名去掉 .txt（本地书 bookUrl = <filesDir>/books/<bookId>.txt）
 *   id      ← bookId + '-' + time，与本地原有 id 格式一致
 * 这样 UI 层的 40 处 bookmark.id / bookmark.bookId 引用零改动。
 *
 * preferences 的旧解析逻辑保留在这里：搬迁要用，DB 不可用时 load 也要回退到它。
 */
export class ReaderBookmarkRepository {
  private static readonly preferenceName: string = 'legado_reader_bookmarks';
  private static saveQueue: Promise<void> = Promise.resolve();

  static async load(context: Context): Promise<ReaderBookmark[]> {
    try {
      // 上游 BookmarkDao.all 的排序：书名、作者按拼音，再按章节与章内位置。
      const rows = await BookmarkDao.all(context);
      const bookmarks: ReaderBookmark[] = [];
      for (const row of rows) {
        bookmarks.push(ReaderBookmarkRepository.toModel(row));
      }
      return bookmarks;
    } catch (error) {
      // 不再回退读 preferences：老数据已由 RdbCleanup 清掉，回退只会读到空。
      // 记日志并返回空表，调用方按「没有书签」处理，与上游 DAO 读到空表一致。
      console.error(`书签读取失败：${error instanceof Error ? error.message : String(error)}`);
      return [];
    }
  }

  static save(context: Context, bookmarks: ReaderBookmark[]): Promise<void> {
    const operation = ReaderBookmarkRepository.saveQueue.then(async (): Promise<void> => {
      await ReaderBookmarkRepository.replaceAll(context, bookmarks);
    });
    ReaderBookmarkRepository.saveQueue = operation.catch(() => {});
    return operation;
  }

  /**
   * 搬迁：把 preferences 里的老数据写入 DB。
   * 由 RdbMigration 在它自己的事务里调用；DAO 的写方法会并入外层事务，不会死锁。
   */
  static async migrateFromPreferences(context: Context): Promise<void> {
    const bookmarks = await ReaderBookmarkRepository.loadFromPreferences(context);
    await ReaderBookmarkRepository.replaceAll(context, bookmarks);
  }

  /** 整表重写：先清空再逐条插入。 */
  private static async replaceAll(context: Context, bookmarks: ReaderBookmark[]): Promise<void> {
    await BookmarkDao.deleteAll(context);
    // 主键 time 可能撞车（同毫秒创建），用已占用的集合递增消解
    const usedTimes: Set<number> = new Set<number>();
    const rows: Bookmark[] = [];
    for (let index = 0; index < bookmarks.length; index++) {
      const bookmark = bookmarks[index];
      if (bookmark === undefined) { continue; }
      rows.push({
        time: ReaderBookmarkRepository.uniqueTime(usedTimes, bookmark.createdAt),
        bookName: bookmark.bookName,
        bookAuthor: bookmark.bookAuthor,
        bookUrl: bookmark.bookUrl,
        chapterIndex: bookmark.chapterIndex,
        chapterPos: bookmark.chapterPosition,
        chapterName: bookmark.chapterName,
        bookText: bookmark.bookText,
        content: bookmark.content
      });
    }
    await BookmarkDao.insert(context, rows);
  }

  /** 取一个未被占用的时间戳：撞车时 +1 直到空闲。 */
  private static uniqueTime(usedTimes: Set<number>, candidate: number): number {
    let time = Number.isFinite(candidate) && candidate > 0 ? Math.trunc(candidate) : Date.now();
    while (usedTimes.has(time)) {
      time += 1;
    }
    usedTimes.add(time);
    return time;
  }

  /** 表行 → 界面模型。id / bookId 由 bookUrl 与 time 反推（表里没有这两列）。 */
  private static toModel(row: Bookmark): ReaderBookmark {
    const bookId = ReaderBookmarkRepository.bookIdFromBookUrl(row.bookUrl);
    return {
      id: `${bookId}-${row.time.toString()}`,
      bookId: bookId,
      bookName: row.bookName,
      bookAuthor: row.bookAuthor,
      bookUrl: row.bookUrl,
      chapterIndex: row.chapterIndex,
      chapterName: row.chapterName,
      chapterPosition: row.chapterPos,
      bookText: row.bookText,
      content: row.content,
      createdAt: row.time
    };
  }

  /**
   * 从 bookUrl 反推 bookId。
   *
   * 必须与 `Book.id` 的派生口径完全一致，否则界面按 `bookmark.bookId === book.id`
   * 过滤时会漏掉书签。统一走 `BookRepository.bookIdFromUrl`：取文件名末段、
   * 去掉最后一个 `.` 及之后（`.txt` / `.epub` / `.pdf` 等一视同仁）。
   * 早先这里只去 `.txt`，导致 epub 等非 txt 书的书签 bookId 带着扩展名、永远匹配不上。
   */
  private static bookIdFromBookUrl(bookUrl: string): string {
    if (bookUrl.length === 0) { return ''; }
    return BookRepository.bookIdFromUrl(bookUrl);
  }

  /**
   * 旧 preferences 解析。格式：`v1\n` 头 + 每行 11 字段用 | 分隔、每字段 encodeURIComponent，
   * 字段序 [id, bookId, bookName, bookAuthor, bookUrl, chapterIndex, chapterName,
   * chapterPosition, bookText, content, createdAt]。
   * 搬迁与 DB 回退都用这份逻辑，保持与迁移前完全一致。
   */
  private static async loadFromPreferences(context: Context): Promise<ReaderBookmark[]> {
    try {
      const store = await preferences.getPreferences(context, ReaderBookmarkRepository.preferenceName);
      const value = await store.get('records', 'v1\n');
      if (typeof value !== 'string' || !value.startsWith('v1\n')) { return []; }
      const rows = value.substring(3).split('\n');
      const bookmarks: ReaderBookmark[] = [];
      for (let index = 0; index < rows.length; index++) {
        const row = rows[index];
        if (row === undefined || row.length === 0) { continue; }
        const fields = row.split('|');
        if (fields.length !== 11) { continue; }
        try {
          const chapterIndex = Number(fields[5]);
          const chapterPosition = Number(fields[7]);
          const createdAt = Number(fields[10]);
          if (!Number.isInteger(chapterIndex) || chapterIndex < 0 ||
            !Number.isInteger(chapterPosition) || chapterPosition < 0 ||
            !Number.isFinite(createdAt) || createdAt <= 0) { continue; }
          bookmarks.push({
            id: decodeURIComponent(fields[0]),
            bookId: decodeURIComponent(fields[1]),
            bookName: decodeURIComponent(fields[2]),
            bookAuthor: decodeURIComponent(fields[3]),
            bookUrl: decodeURIComponent(fields[4]),
            chapterIndex: chapterIndex,
            chapterName: decodeURIComponent(fields[6]),
            chapterPosition: chapterPosition,
            bookText: decodeURIComponent(fields[8]),
            content: decodeURIComponent(fields[9]),
            createdAt: createdAt
          });
        } catch (_) {
          continue;
        }
      }
      return bookmarks;
    } catch (_) {
      return [];
    }
  }
}
