/**
 * 与 Android Cookie 实体对齐的持久化 Cookie。
 *
 * 上游：`app/src/main/java/io/legado/app/data/entities/Cookie.kt`
 * `@Entity(tableName = "cookies", indices = [(Index(value = ["url"], unique = true))])`。
 *
 * 两种行共表：普通 HTTP Cookie 以域名/URL 为键；OkHttp 的 CookieJar 存的行
 * URL 里含 `|`（`url like '%|%'`），`CookieDao.deleteOkHttp()` 就是按这个特征清理。
 */
export interface Cookie {
  /** 主键；上游 `@PrimaryKey var url: String = ""`。 */
  url: string;
  /** 上游 `var cookie: String = ""`。 */
  cookie: string;
}
