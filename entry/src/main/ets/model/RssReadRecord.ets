/**
 * 与 Android RssReadRecord 实体对齐的 RSS 阅读记录。
 *
 * 上游：app/src/main/java/io/legado/app/data/entities/RssReadRecord.kt
 * @Entity(tableName = "rssReadRecords", indices = [Index(value = ["origin"])])，主键 record。
 *
 * 上游另有两个派生方法 `toRssArticle()` / `toStar()`：都是把记录转成文章/收藏的临时对象，
 * 本地在调用处直接构造，不放进模型层（避免模型层依赖另外两个模型）。
 */
export interface RssReadRecord {
  /** 主键；上游 val record: String（就是文章 link）。 */
  record: string;
  /** 上游 val title: String? = null。 */
  title?: string;
  /** 上游 val readTime: Long? = null。 */
  readTime?: number;
  /** 上游 val read: Boolean = true。 */
  read: boolean;
  /** 上游 @ColumnInfo(defaultValue = "") val origin: String = ""。 */
  origin: string;
  /** 上游 @ColumnInfo(defaultValue = "") var sort: String = ""。 */
  sort: string;
  /** 上游 var image: String? = null。 */
  image?: string;
  /** 上游 @ColumnInfo(defaultValue = "0") var type: Int = 0（0 网页 / 1 图片 / 2 视频）。 */
  type: number;
  /** 上游 @ColumnInfo(defaultValue = "0") var durPos: Int = 0（阅读进度）。 */
  durPos: number;
  /** 上游 var pubDate: String? = null。 */
  pubDate?: string;
}
