/**
 * 分组书籍计数（上游 `BookDao.kt:22-25` 的 `data class GroupBookCount`）。
 *
 * 上游用它统计「每个用户分组里有多少本书」：`UNION ALL` 把全部书与未分组书两段
 * 拼起来一次查完，避免 N 个分组发 N 次查询。
 */
export interface GroupBookCount {
  /** 分组 id；负数对应内置分组（见 `BookGroup` 的 IdXxx 常量）。 */
  groupId: number;
  /** 该分组下的书籍数量。 */
  count: number;
}
