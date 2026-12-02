import { SearchBookItem } from '../bookSource/SourceModels';
import { SearchBook } from './entities/SearchBook';
import { SearchBookDao } from './dao/SearchBookDao';

/**
 * 搜索结果缓存仓储（对应上游 `data/dao/SearchBookDao.kt` + `SearchRepository`）。
 *
 * 上游在探索页每抓一页就 `saveSearchBooksUseCase.save(result.books)`，
 * 把结果写进 searchBooks 表；这张表随后被换源（`changeSourceSearch`）、
 * 换封面（`getEnableHasCover`）、精确搜索（`getFirstByNameAuthor`）复用。
 * 本地原先完全不落库，探索页翻完即丢，这三条链路都拿不到数据。
 *
 * 表结构见 `RdbSchema.createSearchBooks`（v12）。
 * 写入口径对齐上游 `SearchBook` 的 `init { }`：kind 截 1000、intro 截 5000、
 * latestChapterTitle 截 200。
 *
 * SQL 全部在 `SearchBookDao` 里；本仓储负责表行（`SearchBook`）与界面模型
 * （`SearchBookItem`，见 `bookSource/SourceModels.ets`）之间的字段名与截断转换。
 */
export class SearchBookRepository {
  /**
   * 上游 `SearchBook.type: Int = BookType.text`（`SearchBook.kt:34`）。
   *
   * 这个默认值只在该条结果没带 type 时兜底（老缓存、或调用方手工构造的条目）。
   * 正常链路里 type 由 `BookList.getSearchItem`（`BookList.kt:212`）按书源类型写好，
   * 图片源搜出来就是 64、音频源是 32，不再是「一律 8」。
   */
  private static readonly typeText: number = 8;
  /** 上游 `init` 里的三个截断长度。 */
  private static readonly kindLimit: number = 1000;
  private static readonly introLimit: number = 5000;
  private static readonly chapterTitleLimit: number = 200;

  /** 串行化写入，避免同页多批结果互相覆盖。 */
  private static saveQueue: Promise<void> = Promise.resolve();

  /**
   * 批量写入搜索结果（上游 `SaveSearchBooksUseCase.save(books)`）。
   *
   * 冲突策略是 REPLACE：同一 bookUrl 再次搜到就刷新时间与章节名，
   * 与上游 `@Insert(onConflict = OnConflictStrategy.REPLACE)` 一致。
   * 没有 bookUrl 的条目直接跳过——它是主键，空值写进去会互相覆盖。
   */
  static async save(context: Context, books: SearchBookItem[]): Promise<void> {
    if (books.length === 0) { return; }
    const operation = SearchBookRepository.saveQueue.then(async (): Promise<void> => {
      const now = Date.now();
      const rows: SearchBook[] = [];
      for (let index = 0; index < books.length; index++) {
        const book = books[index];
        if (book === undefined || book.bookUrl.length === 0) { continue; }
        rows.push({
          bookUrl: book.bookUrl,
          origin: book.origin,
          originName: book.originName,
          type: book.type === undefined ? SearchBookRepository.typeText : book.type,
          name: book.name,
          author: book.author,
          kind: SearchBookRepository.clip(book.kind, SearchBookRepository.kindLimit),
          coverUrl: book.coverUrl,
          intro: SearchBookRepository.clip(book.intro, SearchBookRepository.introLimit),
          wordCount: book.wordCount,
          latestChapterTitle:
            SearchBookRepository.clip(book.lastChapter, SearchBookRepository.chapterTitleLimit),
          tocUrl: book.tocUrl,
          time: now,
          // 搜索结果没有变量表与耗时数据，与上游新建实例的默认值一致
          variable: null,
          originOrder: 0,
          chapterWordCountText: null,
          chapterWordCount: -1,
          respondTime: -1
        });
      }
      if (rows.length === 0) { return; }
      await SearchBookDao.insert(context, rows);
    });
    SearchBookRepository.saveQueue = operation.catch(() => {});
    await operation;
  }

  /** 上游 `SearchBookDao.getSearchBook(bookUrl)`；没有返回 undefined。 */
  static async get(context: Context, bookUrl: string): Promise<SearchBookItem | undefined> {
    if (bookUrl.length === 0) { return undefined; }
    try {
      const row = await SearchBookDao.getSearchBook(context, bookUrl);
      return row === undefined ? undefined : SearchBookRepository.toItem(row);
    } catch (error) {
      console.error(`搜索缓存读取失败：${error instanceof Error ? error.message : String(error)}`);
      return undefined;
    }
  }

  /** 上游 `SearchBookDao.getFirstByNameAuthor`；没有返回 undefined。 */
  static async firstByNameAuthor(
    context: Context, name: string, author: string
  ): Promise<SearchBookItem | undefined> {
    try {
      const row = await SearchBookDao.getFirstByNameAuthor(context, name, author);
      return row === undefined ? undefined : SearchBookRepository.toItem(row);
    } catch (error) {
      console.error(`搜索缓存读取失败：${error instanceof Error ? error.message : String(error)}`);
      return undefined;
    }
  }

  /** 上游 `SearchBookDao.getEnableHasCover`：换封面面板用它列出候选封面。 */
  static async enableHasCover(
    context: Context, name: string, author: string
  ): Promise<SearchBookItem[]> {
    try {
      const rows = await SearchBookDao.getEnableHasCover(context, name, author);
      const books: SearchBookItem[] = [];
      for (let index = 0; index < rows.length; index++) {
        const row = rows[index];
        if (row === undefined) { continue; }
        books.push(SearchBookRepository.toItem(row));
      }
      return books;
    } catch (error) {
      console.error(`搜索缓存读取失败：${error instanceof Error ? error.message : String(error)}`);
      return [];
    }
  }

  /**
   * 上游 `SearchBookDao.clearExpired(time)`。
   * 上游没有定时清理任务，只有备份恢复后按时间裁一次；本地同样只在需要时显式调用。
   */
  static async clearExpired(context: Context, before: number): Promise<void> {
    const operation = SearchBookRepository.saveQueue.then(async (): Promise<void> => {
      await SearchBookDao.clearExpired(context, before);
    });
    SearchBookRepository.saveQueue = operation.catch(() => {});
    await operation;
  }

  /** 上游 `init` 的 `take(n)`；n <= 0 视为不截断（上游 take 对非正数返回空串，这里跟随）。 */
  private static clip(value: string, limit: number): string {
    if (limit <= 0) { return ''; }
    return value.length > limit ? value.substring(0, limit) : value;
  }

  /** 把一行 searchBooks 读成 UI 层用的 SearchBookItem（字段名对齐 SourceModels）。 */
  private static toItem(row: SearchBook): SearchBookItem {
    return {
      bookUrl: row.bookUrl,
      origin: row.origin,
      originName: row.originName,
      name: row.name,
      author: row.author,
      kind: row.kind === null ? '' : row.kind,
      coverUrl: row.coverUrl === null ? '' : row.coverUrl,
      intro: row.intro === null ? '' : row.intro,
      // 上游字段名是 latestChapterTitle，UI 层的 SearchBookItem 沿用 lastChapter
      lastChapter: row.latestChapterTitle === null ? '' : row.latestChapterTitle,
      wordCount: row.wordCount === null ? '' : row.wordCount,
      // updateTime 是搜索结果里的「更新于」文本，不是 time 列（time 是缓存写入时刻）
      updateTime: '',
      tocUrl: row.tocUrl,
      // 上游 SearchBook.type 落库；读回后供换源/换封面按类型过滤。
      type: row.type,
      variable: row.variable === null ? undefined : row.variable
    };
  }
}
