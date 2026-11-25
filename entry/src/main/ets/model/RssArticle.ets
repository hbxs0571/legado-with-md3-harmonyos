/**
 * 与 Android RssArticle 实体对齐的 RSS 文章。
 *
 * 上游：app/src/main/java/io/legado/app/data/entities/RssArticle.kt
 * @Entity(tableName = "rssArticles", primaryKeys = ["origin", "link", "sort"])。
 *
 * 三处取舍：
 * ① `order` 是 SQL 关键字，落库列名必须带反引号（见 RdbSchema.createRssArticles 与仓储 SQL）；
 * ② 上游 `group` 是 SQL 关键字，本地列名用 groupName，JSON 里仍是 group（与 RssStar 同口径）；
 * ③ 上游 `variableMap` 是 @Ignore 派生属性（由 variable 惰性解析），不落库、不进 JSON，不迁。
 */
export interface RssArticle {
  /** 复合主键之一；上游 var origin: String = ""。 */
  origin: string;
  /** 复合主键之一；上游 var link: String = ""。 */
  link: string;
  /** 复合主键之一；上游 var sort: String = ""。 */
  sort: string;
  /** 上游 var title: String = ""。 */
  title: string;
  /** 上游 var order: Long = 0，越大越新；列表按它倒序。 */
  order: number;
  /** 上游 var pubDate: String? = null。 */
  pubDate?: string;
  /** 上游 var description: String? = null；为空表示要解析内容页。 */
  description?: string;
  /** 上游 var content: String? = null。 */
  content?: string;
  /** 上游 var image: String? = null。 */
  image?: string;
  /** 上游 @ColumnInfo(defaultValue = "默认分组") var group: String。本地列名 groupName。 */
  groupName: string;
  /** 上游 @ColumnInfo(defaultValue = "0") var read: Boolean = false；由 rssReadRecords 左连接得出。 */
  read: boolean;
  /** 上游 var variable: String? = null（规则变量快照）。 */
  variable?: string;
  /** 上游 @ColumnInfo(defaultValue = "0") var type: Int = 0（0 网页 / 1 图片 / 2 视频）。 */
  type: number;
  /** 上游 @ColumnInfo(defaultValue = "0") var durPos: Int = 0（阅读进度）。 */
  durPos: number;
}
