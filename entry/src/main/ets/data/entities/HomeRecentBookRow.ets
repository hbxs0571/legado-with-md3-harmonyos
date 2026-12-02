/**
 * 阅读记录首页的「最近在读书」（上游 `data/entities/readRecord/HomeRecentBookRow.kt`）。
 *
 * 上游 `ReadRecordDao.getHomeRecentBooks(limit)` 用一条 CTE 完成两件事：
 * 先从 `readRecord` 按书取最近阅读时间并排序截断，再 left join `books`
 * 补上封面与进度。结果里书名/作者来自阅读记录（记录可能在书被删后仍存在），
 * 其余来自 books，书已删时为 null。
 */
export interface HomeRecentBookRow {
  /** 阅读记录里的书名。 */
  recordName: string;
  /** 阅读记录里的作者。 */
  recordAuthor: string;
  /** books 里的书籍 URL；书已删时为 null。 */
  bookUrl: string | null;
  /** books 里的书源 URL。 */
  origin: string | null;
  /** 封面地址。 */
  coverUrl: string | null;
  /** 用户自定义封面地址。 */
  customCoverUrl: string | null;
  /** 当前章节标题。 */
  chapterTitle: string | null;
  /** 总章节数。 */
  totalChapterNum: number | null;
  /** 当前章节序号。 */
  chapterIndex: number | null;
}
