/**
 * 与 Android RssArticle 实体逐字段对齐的 RSS 文章。
 *
 * 上游：app/src/main/java/io/legado/app/data/entities/RssArticle.kt
 * `@Entity(tableName = "rssArticles", primaryKeys = ["origin", "link", "sort"])`，14 列。
 *
 * 结构对齐说明（批1）：本地此前把 `group` 改名 `groupName`、并多出默认值写法。
 * 上游列名就叫 `group`（SQL 关键字，落库时加反引号），这里改回 `group`，与 RssStar 同口径。
 * `order` 同样是关键字，落库带反引号。
 *
 * `variableMap` 是上游的 `@Ignore` 派生属性，不落库，这里也不声明。
 * `read` 上游标了 `@ColumnInfo(defaultValue = "0")`，但真值来自 `RssArticleDao` 左连接 rssReadRecords，
 * 本列只建不用（与上游一致）。
 */
export interface RssArticle {
  /** 复合主键之一；上游 override var origin: String = ""。 */
  origin: string;
  /** 上游 var sort: String = ""。 */
  sort: string;
  /** 上游 var title: String = ""。 */
  title: string;
  /** 上游 var order: Long = 0，越大越新；列表按它倒序。 */
  order: number;
  /** 复合主键之一；上游 override var link: String = ""。 */
  link: string;
  /** 上游 var pubDate: String? = null。 */
  pubDate?: string | null;
  /** 上游 var description: String? = null；为空表示要解析内容页。 */
  description?: string | null;
  /** 上游 var content: String? = null。 */
  content?: string | null;
  /** 上游 var image: String? = null。 */
  image?: string | null;
  /** 上游 @ColumnInfo(defaultValue = "默认分组") var group: String = "默认分组"。 */
  group: string;
  /** 上游 var read: Boolean = false；由 rssReadRecords 左连接得出。 */
  read: boolean;
  /** 上游 override var variable: String? = null（规则变量快照）。 */
  variable?: string | null;
  /** 类型 0 网页 / 1 图片 / 2 视频；上游 @ColumnInfo(defaultValue = "0") var type: Int = 0。 */
  type: number;
  /** 阅读进度；上游 @ColumnInfo(defaultValue = "0") var durPos: Int = 0。 */
  durPos: number;
}
