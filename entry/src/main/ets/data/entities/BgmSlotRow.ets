/**
 * 上游 `BgmPoolDao.saveSlots` 的槽位参数类型。
 *
 * 上游签名是 `List<Pair<String, Pair<String, Int>>>`（id → (父级 id, 顺序)）；
 * 池槽位的父级是 groupId，分组槽位的父级是 parentId。
 */
export interface BgmSlotRow {
  id: string;
  parentId: string;
  order: number;
}
