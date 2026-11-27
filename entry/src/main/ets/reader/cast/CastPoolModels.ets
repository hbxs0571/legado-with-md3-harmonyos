/**
 * 声音池列表的行模型，逐一对应上游 `help/readaloud/cast/CastPoolModels.kt`：
 *   CastPoolRow   ← 池行（含成员计数与所属分组的启用态）
 *   CastGroupRow  ← 分组行（含从根算起的 path、depth 与 usable）
 *   CastMemberRow ← 池详情里的一行成员
 *   CastPoolDetail← 池行 + 它的成员
 *
 * 上游 `CastPoolRow.usable` 与 `CastGroupRow.usable` 都是派生属性（自己启用且整条祖先链都启用），
 * 本地用同名的 `usableOf*` 函数表达，避免在 ArkTS 接口里放 getter。
 */

/** 上游 `CastPoolRow`。`groupEnabled` 是所属分组链的 usable 结果。 */
export interface CastPoolRow {
  id: string;
  name: string;
  groupId: string;
  groupName: string;
  order: number;
  enabled: boolean;
  groupEnabled: boolean;
  isDefault: boolean;
  /** 成员总数，**只按还在的音色算**（上游 `listPools` 用 `!excluded` 过滤）。 */
  total: number;
  /** 其中启用着的成员数。 */
  enabledCount: number;
  subtitle: string;
}

/** 上游 `CastGroupRow`。`path` 是从根到自己的名字路径，`depth` 从 0 起。 */
export interface CastGroupRow {
  id: string;
  name: string;
  parentId: string;
  path: string;
  depth: number;
  order: number;
  enabled: boolean;
  /** 自己启用且整条祖先链都启用。 */
  usable: boolean;
}

/** 上游 `CastMemberRow`。`engineName` 取音色所属引擎的显示名。 */
export interface CastMemberRow {
  id: string;
  displayName: string;
  engineName: string;
  enabled: boolean;
}

/** 上游 `CastPoolDetail`。 */
export interface CastPoolDetail {
  pool: CastPoolRow;
  members: CastMemberRow[];
}

/** 上游 `CastPoolRow.usable`。 */
export function poolUsable(pool: CastPoolRow): boolean {
  return pool.enabled && pool.groupEnabled;
}

/** 造一条池行，字段顺序与上游 data class 一致。 */
export function castPoolRow(id: string, name: string, groupId: string, groupName: string,
  order: number, enabled: boolean, groupEnabled: boolean, isDefault: boolean, total: number,
  enabledCount: number, subtitle: string): CastPoolRow {
  return {
    id: id,
    name: name,
    groupId: groupId,
    groupName: groupName,
    order: order,
    enabled: enabled,
    groupEnabled: groupEnabled,
    isDefault: isDefault,
    total: total,
    enabledCount: enabledCount,
    subtitle: subtitle
  };
}

/** 造一条分组行。 */
export function castGroupRow(id: string, name: string, parentId: string, path: string,
  depth: number, order: number, enabled: boolean, usable: boolean): CastGroupRow {
  return {
    id: id,
    name: name,
    parentId: parentId,
    path: path,
    depth: depth,
    order: order,
    enabled: enabled,
    usable: usable
  };
}

/** 造一条成员行。 */
export function castMemberRow(id: string, displayName: string, engineName: string,
  enabled: boolean): CastMemberRow {
  return { id: id, displayName: displayName, engineName: engineName, enabled: enabled };
}
