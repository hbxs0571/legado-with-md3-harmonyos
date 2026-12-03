/**
 * 与 Android SearchBook 实体对齐的「搜索结果暂存」。
 *
 * 上游：`app/src/main/java/io/legado/app/data/entities/SearchBook.kt`
 * `@Entity(tableName = "searchBooks", indices = [(Index(value = ["bookUrl"], unique = true)),
 * (Index(value = ["origin"]))], foreignKeys = [ForeignKey(entity = BookSource::class,
 * parentColumns = ["bookSourceUrl"], childColumns = ["origin"], onDelete = CASCADE)])`，
 * 主键 `bookUrl`。
 *
 * 与本地 `bookSource/SourceModels.ets` 的 `SearchBookItem` 的区别：那个是搜索结果页的
 * 展示态（`lastChapter`/`updateTime`/`infoHtml`/`tocHtml`），这张表是上游原样的落库结构 ——
 * 列名是 `latestChapterTitle`/`time`，还带 `originOrder`/`chapterWordCountText`/
 * `chapterWordCount`/`respondTime` 四个展示排序与字数统计用的列。两者在仓储边界转换。
 *
 * 上游 `init` 块对超长字段做了截断（`kind` 前 1000 字符、`intro` 前 5000、
 * `latestChapterTitle` 前 200），截断在写入侧做，这里只声明列。
 */
export interface SearchBook {
  /** 主键；上游 `@PrimaryKey val bookUrl: String`。 */
  bookUrl: string;
  /** 书源 URL（外键指向 book_sources.bookSourceUrl，级联删除）；上游 `val origin: String`。 */
  origin: string;
  /** 书源名称快照；上游 `val originName: String`。 */
  originName: string;
  /** 书籍类型位掩码；上游 `val type: Int = BookType.text`。 */
  type: number;
  /** 上游 `val name: String`。 */
  name: string;
  /** 上游 `val author: String`。 */
  author: string;
  /** 分类串；上游 `val kind: String? = null`。 */
  kind: string | null;
  /** 上游 `val coverUrl: String? = null`。 */
  coverUrl: string | null;
  /** 简介；上游 `val intro: String? = null`。 */
  intro: string | null;
  /** 格式化字数文本，如「1.2万字」；上游 `val wordCount: String? = null`。 */
  wordCount: string | null;
  /** 最新章节标题；上游 `val latestChapterTitle: String? = null`。 */
  latestChapterTitle: string | null;
  /** 目录页地址；上游 `val tocUrl: String`。 */
  tocUrl: string;
  /** 搜索命中时间戳；上游 `val time: Long`。 */
  time: number;
  /** 搜索期变量（规则里 `java.put` 落的）；上游 `val variable: String? = null`。 */
  variable: string | null;
  /** 书源排序号快照；上游 `val originOrder: Int`。 */
  originOrder: number;
  /** 字数统计文本（来自详情页）；上游 `val chapterWordCountText: String? = null`。 */
  chapterWordCountText: string | null;
  /** 字数统计数值，-1 = 未统计；上游 `val chapterWordCount: Int = -1`。 */
  chapterWordCount: number;
  /** 书源响应耗时（毫秒），-1 = 未记录；上游 `val respondTime: Int = -1`。 */
  respondTime: number;
  /**
   * 详情页原文（搜索期临时字段，不落库）；上游 `@Ignore override var infoHtml: String? = null`。
   *
   * 上游标了 `@Ignore`：它只在搜索结果转成书籍、第一次取目录时被复用，避免多请求一次详情页。
   * 本地没有 `@Ignore` 概念（实体就是普通 interface，SQL 列由 DAO 手写），
   * 所以这里加字段不会改变表结构 —— **只要 DAO 的 INSERT/UPDATE 不列它即可**。
   */
  infoHtml?: string | null;
  /**
   * 目录页原文（搜索期临时字段，不落库）；上游 `@Ignore override var tocHtml: String? = null`。
   *
   * 同上：仅供 `SearchBook.toBook()` 复制到 `Book.tocHtml`。
   */
  tocHtml?: string | null;
}
