/**
 * 与 Android Cache 实体对齐的键值缓存。
 *
 * 上游：`app/src/main/java/io/legado/app/data/entities/Cache.kt`
 * `@Entity(tableName = "caches", indices = [(Index(value = ["key"], unique = true))])`。
 *
 * 用途：书源/订阅源变量、登录信息、`userInfo_*`、`loginHeader_*` 这类带过期时间的临时数据。
 * `deadline = 0` 表示永不过期（上游 `get(key, now)` 的判定是 `deadline = 0 or deadline > :now`）。
 *
 * 注意：`key` 是 SQL 关键字，建表与所有查询里都必须写成 `` `key` ``（反引号）。
 */
export interface Cache {
  /** 主键；上游 `@PrimaryKey val key: String = ""`。 */
  key: string;
  /** 上游 `var value: String? = null`，可空。 */
  value: string | null;
  /** 过期时间戳（毫秒），0 = 永不过期；上游 `var deadline: Long = 0L`。 */
  deadline: number;
}
