/**
 * 与 Android RssStar 实体逐字段对齐的 RSS 收藏。
 *
 * 上游：app/src/main/java/io/legado/app/data/entities/RssStar.kt
 * `@Entity(tableName = "rssStars", primaryKeys = ["origin", "link"])`，13 列。
 *
 * 结构对齐说明（批1）：本地此前只落 8 列 + 一列 sourceJson，上游是 13 列逐列存储。
 * 列名 `group` 是 SQL 关键字，落库时按上游写法加反引号（见 RdbSchema.createRssStars），
 * 实体字段沿用上游名字 `group`，不再改名 groupName——改名会让「实体字段名 = 列名」这条
 * 上游唯一的例外（ReplaceRule.order → sortOrder）之外多出一个例外。
 *
 * `variableMap` 是上游的 `@Ignore` 派生属性（由 variable 惰性解析），不落库，这里也不声明。
 */
export interface RssStar {
  /** 复合主键之一；上游 override var origin: String = ""。 */
  origin: string;
  /** 上游 var sort: String = ""。 */
  sort: string;
  /** 上游 var title: String = ""。 */
  title: string;
  /** 上游 var starTime: Long = 0。 */
  starTime: number;
  /** 复合主键之一；上游 override var link: String = ""。 */
  link: string;
  /** 上游 var pubDate: String? = null。 */
  pubDate?: string | null;
  /** 上游 var description: String? = null。 */
  description?: string | null;
  /** 上游 var content: String? = null。 */
  content?: string | null;
  /** 上游 var image: String? = null。 */
  image?: string | null;
  /** 上游 @ColumnInfo(defaultValue = "默认分组") var group: String = "默认分组"。 */
  group: string;
  /** 上游 override var variable: String? = null。 */
  variable?: string | null;
  /** 类型 0 网页 / 1 图片 / 2 视频；上游 @ColumnInfo(defaultValue = "0") var type: Int = 0。 */
  type: number;
  /** 阅读进度；上游 @ColumnInfo(defaultValue = "0") var durPos: Int = 0。 */
  durPos: number;
}
