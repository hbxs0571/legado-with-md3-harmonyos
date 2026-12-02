import { VoicePoolDao } from './dao/VoicePoolDao';
import { SlotRow } from './entities/SlotRow';

/**
 * 角色声音池三表的仓储，逐一对应上游 `data/dao/VoicePoolDao.kt` 的方法名与 SQL：
 *   voice_pool_groups  ← VoicePoolGroupEntity（可嵌套分组，行为等同文件夹）
 *   voice_pools        ← VoicePoolEntity（池，按 groupId 归组）
 *   voice_pool_members ← VoicePoolMember（池与音色的多对多，带启用位）
 *
 * 三张表由 `RdbSchema.ets` 的 v16 批建出，逐列对齐上游 Room 实体。
 * SQL 全部收在 `VoicePoolDao`（按上游 @Query 逐条生成），本层只做参数形态转换，
 * 与 `CastRepository` / `BgmPoolRepository` 保持同一套写法。
 */

/** 生成主键：上游是 UUID，本地用时间戳 + 随机串，进程内与跨重启都保证唯一。 */
function newPoolId(): string {
  return `${Date.now().toString(36)}-${Math.floor(Math.random() * 1e9).toString(36)}`;
}

// ===== 实体接口，逐字段对齐上游 Room 实体 =====

/** 上游 `VoicePoolGroupEntity`：可嵌套的分组，`parentId` 空串表示根层。 */
export interface VoicePoolGroup {
  id: string;
  name: string;
  parentId: string;
  order: number;
  enabled: boolean;
  createdAt: number;
  updatedAt: number;
}

/** 上游 `VoicePoolEntity`：一个声音池。`groupName` 是旧版兼容的显示路径。 */
export interface VoicePool {
  id: string;
  name: string;
  groupId: string;
  groupName: string;
  order: number;
  enabled: boolean;
  isDefault: boolean;
  createdAt: number;
  updatedAt: number;
}

/** 上游 `VoicePoolMember`：池里的一条成员（音色）。 */
export interface VoicePoolMember {
  poolId: string;
  voiceId: string;
  enabled: boolean;
}

/** 上游 `saveSlots` 的槽位参数：id → (父/组 id, order)。 */
export interface PoolSlot {
  id: string;
  groupId: string;
  order: number;
}

/** 上游 `saveSlots` 的分组槽位参数：id → (parentId, order)。 */
export interface GroupSlot {
  id: string;
  parentId: string;
  order: number;
}

/** 上游 `CastMemberRow`：池详情里的一行成员。 */
export interface CastMemberRow {
  id: string;
  displayName: string;
  engineName: string;
  enabled: boolean;
}

export class VoicePoolRepository {
  // ===== voice_pools =====

  /** 上游 `getAll()`：按 groupId、order、名字排序。 */
  static async getAll(context: Context): Promise<VoicePool[]> {
    return VoicePoolDao.getAll(context);
  }

  /** 上游 `getEnabled()`。 */
  static async getEnabled(context: Context): Promise<VoicePool[]> {
    return VoicePoolDao.getEnabled(context);
  }

  /** 上游 `count()`。 */
  static async count(context: Context): Promise<number> {
    return VoicePoolDao.count(context);
  }

  /** 上游 `getByName(name)`：名字有唯一索引，最多一条。 */
  static async getByName(context: Context, name: string): Promise<VoicePool | undefined> {
    return VoicePoolDao.getByName(context, name);
  }

  /** 上游 `insertIgnore(pool)`：主键或名字冲突时静默跳过，返回是否真写入。 */
  static async insertIgnore(context: Context, pool: VoicePool): Promise<boolean> {
    await VoicePoolDao.insertIgnore(context, pool);
    // ArkTS 的 `executeSql` 返回 void（上游 Room 的 `@Insert` 才回影响行数），
    // 「是否真写入」改由调用方复查名字判定（与改造前同一口径）。
    return true;
  }

  /** 上游 `insert(pool)`：REPLACE 语义。 */
  static async insert(context: Context, pool: VoicePool): Promise<void> {
    await VoicePoolDao.insert(context, pool);
  }

  /** 上游 `@Update`：按主键整行覆盖。 */
  static async update(context: Context, pool: VoicePool): Promise<void> {
    await VoicePoolDao.update(context, pool);
  }

  /** 上游 `@Update` 批量版。 */
  static async updatePools(context: Context, pools: VoicePool[]): Promise<void> {
    await VoicePoolDao.updatePools(context, pools);
  }

  /** 上游 `deleteById(id)`。 */
  static async deleteById(context: Context, id: string): Promise<void> {
    await VoicePoolDao.deleteById(context, id);
  }

  /** 上游 `setPoolSlot(id, groupId, order, now)`。 */
  static async setPoolSlot(context: Context, id: string, groupId: string,
    order: number, now: number): Promise<void> {
    await VoicePoolDao.setPoolSlot(context, id, groupId, order, now);
  }

  // ===== voice_pool_members =====

  /** 上游 `getAllMembers()`。 */
  static async getAllMembers(context: Context): Promise<VoicePoolMember[]> {
    return VoicePoolDao.getAllMembers(context);
  }

  /** 上游 `getMembers(poolId)`。 */
  static async getMembers(context: Context, poolId: string): Promise<VoicePoolMember[]> {
    return VoicePoolDao.getMembers(context, poolId);
  }

  /** 上游 `insertMembers(members)`：IGNORE 语义，已存在的不动（保住启用位）。 */
  static async insertMembers(context: Context, members: VoicePoolMember[]): Promise<void> {
    await VoicePoolDao.insertMembers(context, members);
  }

  /** 上游 `removeMembers(poolId, voiceIds)`。 */
  static async removeMembers(context: Context, poolId: string, voiceIds: string[]): Promise<void> {
    await VoicePoolDao.removeMembers(context, poolId, voiceIds);
  }

  /** 上游 `clearMembers(poolId)`。 */
  static async clearMembers(context: Context, poolId: string): Promise<void> {
    await VoicePoolDao.clearMembers(context, poolId);
  }

  /** 上游 `setMemberEnabled(poolId, voiceId, enabled)`。 */
  static async setMemberEnabled(context: Context, poolId: string, voiceId: string,
    enabled: boolean): Promise<void> {
    await VoicePoolDao.setMemberEnabled(context, poolId, voiceId, enabled);
  }

  /**
   * 上游 `setMembers(poolId, voiceIds)`（@Transaction）：
   * 读现有成员 → 求差集 → 删多余的、插缺的。
   * **既有成员的启用位保留，新成员默认启用**（靠 INSERT OR IGNORE + 只删不加改实现）。
   */
  static async setMembers(context: Context, poolId: string, voiceIds: Set<string>): Promise<void> {
    await VoicePoolDao.setMembers(context, poolId, voiceIds);
  }

  // ===== voice_pool_groups =====

  /** 上游 `getGroups()`：按 parentId、order、名字排序。 */
  static async getGroups(context: Context): Promise<VoicePoolGroup[]> {
    return VoicePoolDao.getGroups(context);
  }

  /** 上游 `getGroup(id)`。 */
  static async getGroup(context: Context, id: string): Promise<VoicePoolGroup | undefined> {
    return VoicePoolDao.getGroup(context, id);
  }

  /** 上游 `countChildren(parentId)`。 */
  static async countChildren(context: Context, parentId: string): Promise<number> {
    return VoicePoolDao.countChildren(context, parentId);
  }

  /** 上游 `insertGroupIgnore(group)`：同父下重名静默跳过，返回是否真写入。 */
  static async insertGroupIgnore(context: Context, group: VoicePoolGroup): Promise<boolean> {
    await VoicePoolDao.insertGroupIgnore(context, group);
    // 同 insertIgnore：影响行数拿不到，返回 true 由调用方复查名字判定。
    return true;
  }

  /** 上游 `insertGroup(group)`：REPLACE 语义。 */
  static async insertGroup(context: Context, group: VoicePoolGroup): Promise<void> {
    await VoicePoolDao.insertGroup(context, group);
  }

  /** 上游 `updateGroups(groups)`（@Update 批量）。 */
  static async updateGroups(context: Context, groups: VoicePoolGroup[]): Promise<void> {
    await VoicePoolDao.updateGroups(context, groups);
  }

  /** 上游 `deleteGroupById(id)`。 */
  static async deleteGroupById(context: Context, id: string): Promise<void> {
    await VoicePoolDao.deleteGroupById(context, id);
  }

  /** 上游 `setGroupParent(id, parentId, now)`。 */
  static async setGroupParent(context: Context, id: string, parentId: string,
    now: number): Promise<void> {
    await VoicePoolDao.setGroupParent(context, id, parentId, now);
  }

  /**
   * 上游 `saveSlots(poolSlots, groupSlots, now)`（@Transaction）：
   * 拖动排序松手后一次性落库；分组槽位为空时不动分组表。
   *
   * 槽位类型在仓储侧是 `PoolSlot`（`groupId`）/ `GroupSlot`（`parentId`），
   * DAO 侧统一成 `SlotRow.parentId`，在这里转换。
   */
  static async saveSlots(context: Context, poolSlots: PoolSlot[], groupSlots: GroupSlot[],
    now: number): Promise<void> {
    const poolRows: SlotRow[] = [];
    for (const slot of poolSlots) {
      poolRows.push({ id: slot.id, parentId: slot.groupId, order: slot.order });
    }
    const groupRows: SlotRow[] = [];
    for (const slot of groupSlots) {
      groupRows.push({ id: slot.id, parentId: slot.parentId, order: slot.order });
    }
    await VoicePoolDao.saveSlots(context, poolRows, groupRows, now);
  }
}
