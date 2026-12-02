/**
 * `book_sources_part` 视图行（上游 `data/entities/BookSourcePart.kt`）。
 *
 * 上游把它声明成 Room 的 `@DatabaseView("book_sources_part")`，视图里只留书源列表页
 * 真正要用的 11 列，外加两个派生布尔（`hasLoginUrl` / `hasExploreUrl`）——
 * 书源规则本身（`ruleSearch` 等六段大 JSON）不进这个视图，列表页就不必把
 * 每条规则都读进内存。`BookSourceDao` 有 19 个方法直接查这个视图。
 *
 * 本地视图定义在 `RdbSchema.createBookSourcesPartView`，每次 `ensure()` 在迁移
 * 之后重建（v24 迁移会 RENAME/DROP `book_sources`，视图必须跟着重来）。
 */
export interface BookSourcePart {
  /** 书源 URL，主键。 */
  bookSourceUrl: string;
  /** 书源名称。 */
  bookSourceName: string;
  /** 分组串（逗号分隔，可空）。 */
  bookSourceGroup: string | null;
  /** 用户自定义排序号。 */
  customOrder: number;
  /** 是否启用。 */
  enabled: boolean;
  /** 是否参与发现页探索。 */
  enabledExplore: boolean;
  /** 派生：`loginUrl` 非空且非空白。 */
  hasLoginUrl: boolean;
  /** 上次更新时间戳。 */
  lastUpdateTime: number;
  /** 响应耗时（毫秒）。 */
  respondTime: number;
  /** 权重。 */
  weight: number;
  /** 派生：`exploreUrl` 非空且非空白。 */
  hasExploreUrl: boolean;
}
