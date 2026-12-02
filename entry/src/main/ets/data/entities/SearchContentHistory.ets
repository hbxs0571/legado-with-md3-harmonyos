/**
 * 与 Android SearchContentHistory 实体对齐的「正文内搜索历史」。
 *
 * 上游：`app/src/main/java/io/legado/app/data/entities/SearchContentHistory.kt`
 * `@Entity(tableName = "search_content_history", indices = [(Index(value = ["bookName","bookAuthor","query"],
 * unique = true))])`，主键 `id` 自增。
 *
 * 与本地 `model/ReaderSearchHistory.ets` 的 `ReaderSearchHistoryEntry` 的区别：
 * 本地展示模型把 `id` 转成字符串、把 `time` 叫 `updatedAt`，并且不带唯一索引语义。
 * 这张表是上游原样的落库结构，两者在仓储边界转换。
 *
 * 注意表名与 `search_keywords` 不同：本表是「在某一本书正文里搜过什么词」，
 * `search_keywords` 是「全局搜索框的搜索词」。
 */
export interface SearchContentHistory {
  /** 自增主键；上游 `@PrimaryKey(autoGenerate = true) val id: Long = 0`。 */
  id: number;
  /** 书名；上游 `val bookName: String? = null`，可空（全局搜索时为 null）。 */
  bookName: string | null;
  /** 作者；上游 `val bookAuthor: String? = null`。 */
  bookAuthor: string | null;
  /** 搜索词；上游 `val query: String = ""`。 */
  query: string;
  /** 搜索时刻；上游 `val time: Long`。 */
  time: number;
}
