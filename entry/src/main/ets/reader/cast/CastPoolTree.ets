import { CastGroupRow, CastPoolRow } from './CastPoolModels';
import { GroupSlot, PoolSlot } from '../../data/repository/VoicePoolRepository';

/**
 * 「分组树 + 池」列表的纯逻辑：拉平、拖动落点归属、松手回写的整表计划。
 *
 * 对齐上游 `ui/book/readaloud/cast/CastPoolTree.kt`（146 行）：角色声音池与背景音乐池
 * 用的是同一套交互、同一套行模型，所以这套规则只写一遍；写两份迟早分叉。
 */

/** 「未分组」段的 id：不对应分组行，只作拖动落点与收起状态用。 */
export const UNGROUPED_ID: string = '';
export const UNGROUPED_KEY: string = 'row_ungrouped';
export const GROUP_KEY: string = 'row_group_';
export const POOL_KEY: string = 'row_pool_';

/** 上游 `PoolTreeRow`。`isUngroupedHeader` = 顶部的「未分组」表头：可作落点，但不可拖动/改名/删除。 */
export interface PoolTreeRow {
  key: string;
  groupId: string;
  isGroup: boolean;
  isUngroupedHeader: boolean;
  depth: number;
  title: string;
  group: CastGroupRow | undefined;
  pool: CastPoolRow | undefined;
}

/** 造一行（ArkTS 没有默认参数可选字段的 data class 语义，用工厂函数逐字段给全）。 */
export function poolTreeRow(key: string, groupId: string, isGroup: boolean,
  isUngroupedHeader: boolean, depth: number, title: string,
  group: CastGroupRow | undefined, pool: CastPoolRow | undefined): PoolTreeRow {
  return {
    key: key,
    groupId: groupId,
    isGroup: isGroup,
    isUngroupedHeader: isUngroupedHeader,
    depth: depth,
    title: title,
    group: group,
    pool: pool
  };
}

/**
 * 分组树 + 池 → 页面的一条拉平列表（拖动排序就作用在它上面）。
 *
 * 顺序：未分组表头 → 未分组的池 → 各分组（DFS，子组紧跟父组、缩进一层）→ 组内池。
 * 收起的分组只留表头，整棵子树隐藏。搜索时不分层，直接列命中的池。
 */
export function buildPoolTreeRows(groups: CastGroupRow[], pools: CastPoolRow[],
  collapsed: Set<string>, query: string): PoolTreeRow[] {
  const trimmed = query.trim();
  if (trimmed.length > 0) {
    const hit: PoolTreeRow[] = [];
    const lower = trimmed.toLowerCase();
    for (let index = 0; index < pools.length; index++) {
      const pool = pools[index];
      if (pool === undefined) {
        continue;
      }
      if (pool.name.toLowerCase().indexOf(lower) < 0 && pool.groupName.toLowerCase().indexOf(lower) < 0) {
        continue;
      }
      hit.push(poolTreeRow(POOL_KEY + pool.id, pool.groupId, false, false, 0, '', undefined, pool));
    }
    return hit;
  }
  const byGroup: Map<string, CastPoolRow[]> = new Map<string, CastPoolRow[]>();
  for (let index = 0; index < pools.length; index++) {
    const pool = pools[index];
    if (pool === undefined) {
      continue;
    }
    const bucket = byGroup.get(pool.groupId);
    if (bucket === undefined) {
      byGroup.set(pool.groupId, [pool]);
    } else {
      bucket.push(pool);
    }
  }
  const rows: PoolTreeRow[] = [];
  rows.push(poolTreeRow(UNGROUPED_KEY, UNGROUPED_ID, true, true, 0, '', undefined, undefined));
  if (!collapsed.has(UNGROUPED_ID)) {
    const rootPools = byGroup.get(UNGROUPED_ID);
    if (rootPools !== undefined) {
      for (let index = 0; index < rootPools.length; index++) {
        const pool = rootPools[index];
        if (pool !== undefined) {
          rows.push(poolTreeRow(POOL_KEY + pool.id, UNGROUPED_ID, false, false, 1, '', undefined, pool));
        }
      }
    }
  }
  // listGroups() 已经是 DFS 前序：收起某组后，比它更深的所有行都属于它的子树，整段跳过。
  let hiddenDepth = Number.MAX_SAFE_INTEGER;
  for (let index = 0; index < groups.length; index++) {
    const group = groups[index];
    if (group === undefined) {
      continue;
    }
    if (group.depth > hiddenDepth) {
      continue;
    }
    hiddenDepth = Number.MAX_SAFE_INTEGER;
    rows.push(poolTreeRow(GROUP_KEY + group.id, group.id, true, false, group.depth, group.name, group, undefined));
    if (collapsed.has(group.id)) {
      hiddenDepth = group.depth;
      continue;
    }
    const groupPools = byGroup.get(group.id);
    if (groupPools === undefined) {
      continue;
    }
    for (let cursor = 0; cursor < groupPools.length; cursor++) {
      const pool = groupPools[cursor];
      if (pool !== undefined) {
        rows.push(poolTreeRow(POOL_KEY + pool.id, group.id, false, false, group.depth + 1, '', undefined, pool));
      }
    }
  }
  return rows;
}

/** [candidateId] 是不是 [ancestorId] 自己或后代 —— 是就不能把后者拖到前者下面，会成环。 */
export function isGroupDescendant(candidateId: string, ancestorId: string,
  groupParent: Map<string, string>): boolean {
  let cursor: string | undefined = candidateId;
  let guard = 0;
  while (cursor !== undefined && cursor.length > 0 && guard < 32) {
    if (cursor === ancestorId) {
      return true;
    }
    cursor = groupParent.get(cursor);
    guard++;
  }
  return false;
}

/**
 * 被拖行的落点归属（文件夹那种「范围」算法；`undefined` = 非法落点、保持原父级）。
 *
 * 默认：松手位置往上找最近的一个分组头，落在谁的范围里就归谁；一路向上没有分组头 =
 * 未分组（池）/ 根层（分组）。
 *
 * 例外（这才是「拖出」）：上下两侧紧挨着两个分组头，且下面那个不比上面那个深 —— 说明
 * 这一格根本不在上面那个组的范围里，而是两个同级组之间的缝隙，落点层级跟下面那个齐。
 * 没有这条，把子组挪回根层就只能一路拖到列表最顶上。
 */
export function dropParentOf(rows: PoolTreeRow[], index: number,
  groupParent: Map<string, string>): string | undefined {
  if (index < 0 || index >= rows.length) {
    return undefined;
  }
  const row = rows[index];
  if (row === undefined) {
    return undefined;
  }
  const above = index - 1 >= 0 ? rows[index - 1].group : undefined;
  const below = index + 1 < rows.length ? rows[index + 1].group : undefined;
  let parent: string;
  if (above !== undefined && below !== undefined && below.depth <= above.depth) {
    parent = groupParent.get(below.id) ?? below.parentId;
  } else {
    parent = UNGROUPED_ID;
    for (let cursor = index - 1; cursor >= 0; cursor--) {
      const header = rows[cursor].group;
      if (header !== undefined) {
        parent = header.id;
        break;
      }
    }
  }
  const group = row.group;
  if (group === undefined) {
    return parent;
  }
  if (parent.length === 0) {
    return parent;
  }
  if (parent === group.id || isGroupDescendant(parent, group.id, groupParent)) {
    return undefined;
  }
  return parent;
}

/** 一次拖动结束后的回写计划：池槽位与分组槽位两份列表，交给 `VoicePoolStore.saveSlots`。 */
export interface PoolSavePlan {
  poolSlots: PoolSlot[];
  groupSlots: GroupSlot[];
}

/**
 * 松手落库计划：顺序按当前可见列表整体回写，但父级只重算「被拖的那一行」。
 *
 * reorderable 一次只挪一行，分组表头会被单独拖离自己的子树。要是按可见顺序反推所有行
 * 的父级，一个组头挪走就会把它名下的池算到别的组头上 —— 那是改坏无关数据。所以其余行的
 * parentId/groupId 原样保留，组头被拖到别处时整棵子树自然跟着走；收起的子树不在列表里，
 * 同样不动。
 *
 * 返回 `undefined` = 不该回写（搜索态下列表是拉平的命中结果，回写会打乱归属）。
 */
export function savePlan(rows: PoolTreeRow[], pools: CastPoolRow[], groups: CastGroupRow[],
  draggedKey: string): PoolSavePlan | undefined {
  const targets: PoolTreeRow[] = [];
  for (let index = 0; index < rows.length; index++) {
    const row = rows[index];
    if (row !== undefined && !row.isUngroupedHeader) {
      targets.push(row);
    }
  }
  if (targets.length === 0) {
    return undefined;
  }
  const poolParent: Map<string, string> = new Map<string, string>();
  for (let index = 0; index < pools.length; index++) {
    const pool = pools[index];
    if (pool !== undefined) {
      poolParent.set(pool.id, pool.groupId);
    }
  }
  const groupParent: Map<string, string> = new Map<string, string>();
  for (let index = 0; index < groups.length; index++) {
    const group = groups[index];
    if (group !== undefined) {
      groupParent.set(group.id, group.parentId);
    }
  }
  let draggedIndex = -1;
  for (let index = 0; index < targets.length; index++) {
    const row = targets[index];
    if (row !== undefined && row.key === draggedKey) {
      draggedIndex = index;
      break;
    }
  }
  if (draggedIndex >= 0) {
    const row = targets[draggedIndex];
    const target = dropParentOf(targets, draggedIndex, groupParent);
    if (row !== undefined && target !== undefined) {
      const pool = row.pool;
      if (pool !== undefined) {
        poolParent.set(pool.id, target);
      }
      const group = row.group;
      if (group !== undefined) {
        groupParent.set(group.id, target);
      }
    }
  }
  const poolSlots: PoolSlot[] = [];
  const groupSlots: GroupSlot[] = [];
  for (let index = 0; index < targets.length; index++) {
    const row = targets[index];
    if (row === undefined) {
      continue;
    }
    const pool = row.pool;
    if (pool !== undefined) {
      poolSlots.push({ id: pool.id, groupId: poolParent.get(pool.id) ?? pool.groupId, order: index });
    }
    const group = row.group;
    if (group !== undefined) {
      groupSlots.push({ id: group.id, parentId: groupParent.get(group.id) ?? group.parentId, order: index });
    }
  }
  return { poolSlots: poolSlots, groupSlots: groupSlots };
}
