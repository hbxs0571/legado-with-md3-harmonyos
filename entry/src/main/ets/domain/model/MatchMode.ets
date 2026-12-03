// 搜索匹配模式，对齐上游 `domain/model/MatchMode.kt`。
//
// 上游是 `enum class MatchMode(val value: Int)`，`of(value)` 越界时回落 `DEFAULT`。
// ArkTS 的 enum 不能带构造参数，这里用「数值枚举 + 查表函数」保持同一语义。
export enum MatchMode {
  DEFAULT = 0,
  EXACT = 1
}

/** 上游 `MatchMode.Companion.of(value)`：越界回落 `DEFAULT`。 */
export function matchModeOf(value: number): MatchMode {
  if (value === MatchMode.EXACT) {
    return MatchMode.EXACT;
  }
  return MatchMode.DEFAULT;
}
