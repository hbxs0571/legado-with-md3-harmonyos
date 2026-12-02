/**
 * 与 Android `Book` 实体（`data/entities/Book.kt`）一比一对应的 `books` 表行。
 *
 * **为什么不直接用 `model/Book.ets` 的 `Book`**：那个是本仓的界面模型，61 个字段里
 * 有 `id`/`title`/`category`/`coverUri`/`progress`/`contentPath`/`bookType` 这些
 * 派生值与展示态，而 `books` 表只有 35 列，列名也不一样（`name` 不是 `title`、
 * `coverUrl` 不是 `coverUri`）。上游 Room 的 DAO 直接用实体做查询返回类型，
 * 所以这里需要一份列名即字段名的表行结构；界面模型保持不动，
 * 两者在 `BookRepository` 边界转换。
 *
 * 列顺序与 `RdbSchema.createBooks` 的建表语句一致，便于按列号读取时对照。
 */
export interface BookEntity {
  /** 主键；上游 `@PrimaryKey val bookUrl: String = ""`。 */
  bookUrl: string;
  /** 目录地址；本地书为空串。上游 `val tocUrl: String = ""`。 */
  tocUrl: string;
  /** 书源 URL；本地书是 `loc_book`。上游 `val origin: String = BookType.localTag`。 */
  origin: string;
  /** 书源名称快照；本地书是导入时的源文件名。上游 `val originName: String = ""`。 */
  originName: string;
  /** 书名；上游 `var name: String = ""`。 */
  name: string;
  /** 作者；上游 `var author: String = ""`。 */
  author: string;
  /** 分类串；上游 `var kind: String? = null`。 */
  kind: string | null;
  /** 用户自定义标签（逗号分隔）；上游 `var customTag: String? = null`。 */
  customTag: string | null;
  /** 封面地址；上游 `var coverUrl: String? = null`。 */
  coverUrl: string | null;
  /** 用户自定义封面地址；上游 `var customCoverUrl: String? = null`。 */
  customCoverUrl: string | null;
  /** 简介；上游 `var intro: String? = null`。 */
  intro: string | null;
  /** 用户改写的简介；展示时优先于 intro。上游 `var customIntro: String? = null`。 */
  customIntro: string | null;
  /** 备注；上游 `var remark: String? = null`。 */
  remark: string | null;
  /** 本地文本编码；上游 `var charset: String? = null`。 */
  charset: string | null;
  /** 类型位掩码（BookType）；上游 `var type: Int = BookType.text`。 */
  type: number;
  /** 分组位掩码；上游 `var group: Long = 0`。 */
  group: number;
  /** 是否私密（私密分组内的书不进书架公共视图）；上游 `var isPrivate: Boolean = false`。 */
  isPrivate: boolean;
  /** 最新章节标题；上游 `var latestChapterTitle: String? = null`。 */
  latestChapterTitle: string | null;
  /** 最新章节时间戳；上游 `var latestChapterTime: Long = 0`。 */
  latestChapterTime: number;
  /** 上次检查更新时间戳；上游 `var lastCheckTime: Long = 0`。 */
  lastCheckTime: number;
  /** 上次检查发现的新章节数；上游 `var lastCheckCount: Int = 0`。 */
  lastCheckCount: number;
  /** 总章节数；上游 `var totalChapterNum: Int = 0`。 */
  totalChapterNum: number;
  /** 当前阅读到的章节标题；上游 `var durChapterTitle: String? = null`。 */
  durChapterTitle: string | null;
  /** 当前阅读到的章节序号；上游 `var durChapterIndex: Int = 0`。 */
  durChapterIndex: number;
  /** 当前章节内的字符偏移；上游 `var durChapterPos: Int = 0`。 */
  durChapterPos: number;
  /** 当前章节的最后阅读时间戳；上游 `var durChapterTime: Long = 0`。 */
  durChapterTime: number;
  /** 格式化字数文本；上游 `var wordCount: String? = null`。 */
  wordCount: string | null;
  /** 是否允许更新目录；上游 `var canUpdate: Boolean = true`。 */
  canUpdate: boolean;
  /** 是否禁用阅读记录；上游 `var disableReadRecord: Boolean = false`。 */
  disableReadRecord: boolean;
  /** 书架排序号；上游 `var order: Int = 0`。 */
  order: number;
  /** 书源排序号快照；上游 `var originOrder: Int = 0`。 */
  originOrder: number;
  /** 书籍变量（规则里 `java.put` 落的 JSON）；上游 `var variable: String? = null`。 */
  variable: string | null;
  /** 阅读配置 JSON（`ReadConfig` 序列化）；上游 `var readConfig: String? = null`。 */
  readConfig: string | null;
  /** 同步时间戳；上游 `var syncTime: Long = 0`。 */
  syncTime: number;
  /** 列表页简介（书源给的短简介）；上游 `var listIntro: String? = null`。 */
  listIntro: string | null;
  /**
   * 本地文件格式（epub/txt/mobi…）。**这是本地扩展列，上游 books 表没有**。
   *
   * 本地 `RdbSchema.createBooks` 在建表时加了这一列（Room 133.json 里没有），
   * 用来区分导入的本地书格式。DAO 的 insert/update 必须写全所有列，
   * 否则 `INSERT OR REPLACE` 会把 format 重置成默认空串、本地书变回「未知格式」。
   */
  format: string;
}
