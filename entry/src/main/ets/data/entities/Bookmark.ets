/**
 * 与 Android Bookmark 实体对齐的书签。
 *
 * 上游：`app/src/main/java/io/legado/app/data/entities/Bookmark.kt`
 * `@Entity(tableName = "bookmarks", indices = [(Index(value = ["bookName","bookAuthor"]))])`，
 * 主键是 `time`（书签创建时刻，天然唯一且可排序）。
 *
 * 与本地既有的 `model/ReaderBookmark.ets` 的区别：`ReaderBookmark` 是阅读页的展示态
 * （带 `id`/`bookId`/`createdAt`），而这张表是上游原样的持久化结构 ——
 * 上游没有自增 id，书签身份就是 `time`；位置存的是 `chapterPos`（章内字符偏移），
 * 不是本地展示模型里的 `chapterPosition`。两者在仓储边界互相转换。
 */
export interface Bookmark {
  /** 主键；书签创建时间戳（毫秒）。上游 `@PrimaryKey val time: Long = System.currentTimeMillis()`。 */
  time: number;
  /** 上游 `val bookName: String = ""`。 */
  bookName: string;
  /** 上游 `val bookAuthor: String = ""`。 */
  bookAuthor: string;
  /** 上游 `val bookUrl: String = ""`。 */
  bookUrl: string;
  /** 上游 `val chapterIndex: Int = 0`。 */
  chapterIndex: number;
  /** 章内字符偏移；上游 `val chapterPos: Int = 0`。 */
  chapterPos: number;
  /** 上游 `val chapterName: String = ""`。 */
  chapterName: string;
  /** 书签所在段落的正文摘要；上游 `val bookText: String = ""`。 */
  bookText: string;
  /** 用户写的备注；上游 `val content: String = ""`。 */
  content: string;
}
