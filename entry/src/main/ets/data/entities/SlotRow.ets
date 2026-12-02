/**
 * 上游 `saveSlots` 的槽位参数类型（`BgmPoolDao` 与 `VoicePoolDao` 共用）。
 *
 * 上游签名是 `List<Pair<String, Pair<String, Int>>>`（id → (父级 id, 顺序)）：
 * 池槽位的父级是 groupId，分组槽位的父级是 parentId，两者形状相同。
 */
export interface SlotRow {
  id: string;
  parentId: string;
  order: number;
}
