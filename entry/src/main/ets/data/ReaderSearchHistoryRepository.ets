import { preferences } from '@kit.ArkData';
import { Book } from '../model/Book';
import { ReaderSearchHistoryEntry } from '../model/ReaderSearchHistory';
import { SearchContentHistory } from './entities/SearchContentHistory';
import { SearchContentHistoryDao } from './dao/SearchContentHistoryDao';

/**
 * 搜索历史仓储。
 *
 * 表结构对齐上游 SearchContentHistory.kt：主键 id 自增，索引 (bookName, bookAuthor, query) UNIQUE。
 * 上游没有 bookId 列，所以「按书过滤」改用书名 + 作者——
 * 这与上游 SearchContentHistoryDao.getByBook 完全一致，也与上游已知问题
 * （同名同作者的两本书共享搜索历史）保持一致，本批不修。
 *
 * 本地 id 原本是 `bookId|query` 拼出来的字符串，现在由库自增生成，
 * 读出时转成字符串交给 UI，id 只用于列表 key 与删除定位，不参与业务判断。
 *
 * SQL 全部在 `SearchContentHistoryDao` 里；本仓储只做 id 的字符串化与空查询词过滤。
 */
export class ReaderSearchHistoryRepository {
  private static readonly preferenceName: string = 'legado_reader_search_history';
  private static readonly preferenceKey: string = 'records_v1';
  private static saveQueue: Promise<void> = Promise.resolve();

  /** 上游 SearchContentHistoryDao.getAll：按时间倒序。 */
  static async load(context: Context): Promise<ReaderSearchHistoryEntry[]> {
    try {
      const rows = await SearchContentHistoryDao.getAll(context);
      return ReaderSearchHistoryRepository.toEntries(rows);
    } catch (error) {
      // 不再回退读 preferences：老数据已由 RdbCleanup 清掉，回退只会读到空
      console.error(`搜索历史读取失败：${error instanceof Error ? error.message : String(error)}`);
      return [];
    }
  }

  /**
   * 记录一次搜索。
   * 上游靠 UNIQUE 索引 + onConflict=REPLACE 实现「同书同词只留一条」，
   * 这里同样走 `insert or replace`，冲突时 time 被更新成当前时间。
   */
  static async saveQuery(context: Context, book: Book, query: string): Promise<ReaderSearchHistoryEntry[]> {
    const normalized = query.trim();
    if (normalized.length === 0) { return ReaderSearchHistoryRepository.load(context); }
    const operation = ReaderSearchHistoryRepository.saveQueue.then(async (): Promise<void> => {
      const row: SearchContentHistory = {
        id: 0,
        bookName: book.title,
        bookAuthor: book.author,
        query: normalized,
        time: Date.now()
      };
      await SearchContentHistoryDao.insert(context, row);
    });
    ReaderSearchHistoryRepository.saveQueue = operation.catch(() => {});
    await operation;
    return ReaderSearchHistoryRepository.load(context);
  }

  static async delete(context: Context, id: string): Promise<ReaderSearchHistoryEntry[]> {
    const numericId = Number.parseInt(id, 10);
    if (Number.isInteger(numericId)) {
      const operation = ReaderSearchHistoryRepository.saveQueue.then(async (): Promise<void> => {
        await SearchContentHistoryDao.delete(context, numericId);
      });
      ReaderSearchHistoryRepository.saveQueue = operation.catch(() => {});
      await operation;
    }
    return ReaderSearchHistoryRepository.load(context);
  }

  /**
   * 清空搜索历史。
   * 上游 deleteByBook 用 bookName + bookAuthor 定位，本方法签名与之对齐
   * （原签名是 bookId，因表里没有该列而不得不改；全项目仅 ReaderSearchPage 一处调用）。
   */
  static async clear(
    context: Context,
    bookName: string,
    bookAuthor: string,
    onlyThisBook: boolean
  ): Promise<ReaderSearchHistoryEntry[]> {
    const operation = ReaderSearchHistoryRepository.saveQueue.then(async (): Promise<void> => {
      if (onlyThisBook) {
        await SearchContentHistoryDao.deleteByBook(context, bookName, bookAuthor);
      } else {
        await SearchContentHistoryDao.deleteAll(context);
      }
    });
    ReaderSearchHistoryRepository.saveQueue = operation.catch(() => {});
    await operation;
    return ReaderSearchHistoryRepository.load(context);
  }

  /** 搬迁：由 RdbMigration 在它自己的事务里调用，DAO 内部的写操作会走 SAVEPOINT 嵌套。 */
  static async migrateFromPreferences(context: Context): Promise<void> {
    const entries = await ReaderSearchHistoryRepository.loadFromPreferences(context);
    await SearchContentHistoryDao.deleteAll(context);
    for (let index = 0; index < entries.length; index++) {
      const entry = entries[index];
      if (entry === undefined) { continue; }
      const row: SearchContentHistory = {
        id: 0,
        bookName: entry.bookName,
        bookAuthor: entry.bookAuthor,
        query: entry.query,
        time: entry.updatedAt
      };
      await SearchContentHistoryDao.insert(context, row);
    }
  }

  /**
   * 表行 → 界面模型。
   * 空查询词没有展示价值，与迁移前的过滤口径一致。
   */
  private static toEntries(rows: SearchContentHistory[]): ReaderSearchHistoryEntry[] {
    const entries: ReaderSearchHistoryEntry[] = [];
    for (let index = 0; index < rows.length; index++) {
      const row = rows[index];
      if (row === undefined) { continue; }
      if (row.query.trim().length === 0) { continue; }
      entries.push({
        id: row.id.toString(),
        bookName: row.bookName === null ? '' : row.bookName,
        bookAuthor: row.bookAuthor === null ? '' : row.bookAuthor,
        query: row.query,
        updatedAt: row.time
      });
    }
    return entries;
  }

  /**
   * 旧 preferences 解析（JSON 数组）。
   * 搬迁用；老数据的 bookId 字段直接丢弃——
   * 表结构对齐上游后没有这一列，而按书名 + 作者过滤与上游行为一致。
   */
  private static async loadFromPreferences(context: Context): Promise<ReaderSearchHistoryEntry[]> {
    try {
      const store = await preferences.getPreferences(context, ReaderSearchHistoryRepository.preferenceName);
      const saved = await store.get(ReaderSearchHistoryRepository.preferenceKey, '[]');
      if (typeof saved !== 'string') { return []; }
      const parsed: ReaderSearchHistoryEntry[] = JSON.parse(saved);
      const entries: ReaderSearchHistoryEntry[] = [];
      for (let index = 0; index < parsed.length; index++) {
        const entry = parsed[index];
        if (entry === undefined || entry === null) { continue; }
        if (typeof entry.bookName !== 'string' || typeof entry.bookAuthor !== 'string' ||
          typeof entry.query !== 'string' || !Number.isFinite(entry.updatedAt)) { continue; }
        if (entry.query.trim().length === 0) { continue; }
        entries.push({
          id: typeof entry.id === 'string' ? entry.id : '',
          bookName: entry.bookName,
          bookAuthor: entry.bookAuthor,
          query: entry.query,
          updatedAt: entry.updatedAt
        });
      }
      return entries.sort((left: ReaderSearchHistoryEntry, right: ReaderSearchHistoryEntry) =>
        right.updatedAt - left.updatedAt);
    } catch (_) {
      return [];
    }
  }
}
