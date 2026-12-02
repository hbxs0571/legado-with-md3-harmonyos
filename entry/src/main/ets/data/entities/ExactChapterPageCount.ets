/**
 * 与 Android ExactChapterPageCountEntity 实体对齐的「章节精确分页缓存」。
 *
 * 上游：`app/src/main/java/io/legado/app/data/entities/ExactChapterPageCountEntity.kt`
 * `@Entity(tableName = "exact_chapter_page_counts", primaryKeys = ["bookId","chapterId","layoutSignature"],
 * indices = [Index(value = ["bookId","layoutSignature"])],
 * foreignKeys = [ForeignKey(entity = Book::class, parentColumns = ["bookUrl"],
 * childColumns = ["bookId"], onDelete = ForeignKey.CASCADE)])`。
 *
 * 用途：按「书籍 + 章节 + 排版签名 + 引擎版本」缓存这一章的精确页数，
 * 排版签名变化（字号/行距/边距/屏幕尺寸）或引擎版本升级都会自然失效重算。
 */
export interface ExactChapterPageCount {
  /** 复合主键之一；外键指向 `books.bookUrl`，级联删除。上游 `val bookId: String`。 */
  bookId: string;
  /** 复合主键之一；上游 `val chapterId: String`。 */
  chapterId: string;
  /** 上游 `val chapterIndex: Int`。 */
  chapterIndex: number;
  /** 正文内容哈希，正文变了就失效；上游 `val contentHash: Long`。 */
  contentHash: number;
  /** 复合主键之一；排版签名（字号/行距/边距/视口等算出来的值）。上游 `val layoutSignature: Long`。 */
  layoutSignature: number;
  /** 分页引擎版本，算法改动时升版让旧缓存失效。上游 `val engineVersion: Int`。 */
  engineVersion: number;
  /** 缓存的页数。上游 `val pageCount: Int`。 */
  pageCount: number;
  /** 上游 `val updatedAt: Long`。 */
  updatedAt: number;
}
