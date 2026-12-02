import { BgmPoolDao } from './dao/BgmPoolDao';
import { BgmSlotRow } from './entities/BgmSlotRow';
import { GroupSlot, PoolSlot } from './VoicePoolRepository';

/**
 * 背景音乐池四表的仓储，逐一对应上游 `data/dao/BgmPoolDao.kt` 的方法名与 SQL：
 *   bgm_pool_groups  ← BgmPoolGroupEntity（可嵌套分组，行为等同文件夹）
 *   bgm_pools        ← BgmPoolEntity（池，按 groupId 归组）
 *   bgm_pool_members ← BgmPoolMember（池与配乐的多对多，带启用位）
 *   bgm_tracks       ← BgmTrackEntity（配乐库，扁平一张表，只记副本绝对路径）
 *
 * 四张表由 `RdbSchema.ets` 的 v17 批建出，逐列对齐上游 Room 实体。
 * SQL 全部收在 `BgmPoolDao`（按上游 @Query 逐条生成），本层只做参数形态转换，
 * 与 `CastRepository` / `ReadRecordRepository` 保持同一套写法。
 */

// ===== 实体接口，逐字段对齐上游 Room 实体 =====

/** 上游 `BgmPoolGroupEntity`：可嵌套的分组，`parentId` 空串表示根层。 */
export interface BgmPoolGroup {
  id: string;
  name: string;
  parentId: string;
  order: number;
  enabled: boolean;
  createdAt: number;
  updatedAt: number;
}

/**
 * 上游 `BgmPoolEntity`：一个背景音乐池。
 *
 * 与 `VoicePool` 的差别：这里**没有 groupName 列**（上游 bgm_pools 也不存显示路径），
 * 分组显示路径由 Store 现查分组树后填到行模型上。
 */
export interface BgmPool {
  id: string;
  name: string;
  groupId: string;
  order: number;
  enabled: boolean;
  createdAt: number;
  updatedAt: number;
}

/** 上游 `BgmPoolMember`：池里的一条成员（配乐）。 */
export interface BgmPoolMember {
  poolId: string;
  trackId: string;
  enabled: boolean;
}

/**
 * 上游 `BgmTrackEntity`：配乐库里的一条曲目。
 *
 * `path` 是导入时复制进应用私有目录的副本绝对路径（不记 content uri）；
 * `volume` 是「这首曲子自己偏响/偏闷」那一层，实际播放还要乘总音量与段内音量。
 */
export interface BgmTrack {
  id: string;
  name: string;
  path: string;
  durationMs: number;
  sizeBytes: number;
  order: number;
  enabled: boolean;
  volume: number;
  createdAt: number;
  updatedAt: number;
}

export class BgmPoolRepository {
  // ===== bgm_tracks（配乐库，扁平） =====

  /** 上游 `getAll()`：按 order、名字排序。 */
  static async getAll(context: Context): Promise<BgmTrack[]> {
    return BgmPoolDao.getAll(context);
  }

  /** 上游 `getEnabled()`。 */
  static async getEnabled(context: Context): Promise<BgmTrack[]> {
    return BgmPoolDao.getEnabled(context);
  }

  /** 上游 `count()`。 */
  static async count(context: Context): Promise<number> {
    return BgmPoolDao.count(context);
  }

  /** 上游 `getByName(name)`：名字有唯一索引，最多一条。 */
  static async getByName(context: Context, name: string): Promise<BgmTrack | undefined> {
    return BgmPoolDao.getByName(context, name);
  }

  /** 上游 `getTrack(id)`。 */
  static async getTrack(context: Context, id: string): Promise<BgmTrack | undefined> {
    return BgmPoolDao.getTrack(context, id);
  }

  /** 上游 `insert(track)`：REPLACE 语义。 */
  static async insert(context: Context, track: BgmTrack): Promise<void> {
    await BgmPoolDao.insert(context, track);
  }

  /** 上游 `@Update`：按主键整行覆盖。 */
  static async update(context: Context, track: BgmTrack): Promise<void> {
    await BgmPoolDao.update(context, track);
  }

  /** 上游 `setEnabled(id, enabled, now)`。 */
  static async setEnabled(context: Context, id: string, enabled: boolean,
    now: number): Promise<void> {
    await BgmPoolDao.setEnabled(context, id, enabled, now);
  }

  /** 上游 `setOrder(id, order)`。 */
  static async setOrder(context: Context, id: string, order: number): Promise<void> {
    await BgmPoolDao.setOrder(context, id, order);
  }

  /** 上游 `setVolume(id, volume, now)`。 */
  static async setVolume(context: Context, id: string, volume: number, now: number): Promise<void> {
    await BgmPoolDao.setVolume(context, id, volume, now);
  }

  /** 上游 `setName(id, name, now)`。 */
  static async setName(context: Context, id: string, name: string, now: number): Promise<void> {
    await BgmPoolDao.setName(context, id, name, now);
  }

  /**
   * 上游 `getPoolNamesOfTrack(trackId)`：这条配乐所在的全部池名。
   *
   * 场景标记 `BgmSceneMark` 记的是 `poolName` + `trackName` 两个**名字**而不是 id，
   * 所以改配乐名必须连带把引用它的场景一起改掉，而且只能限在这些池里改。
   * 上游 `List<String>` 不会含 null；DAO 侧按 `optionalText` 取值，这里滤掉空值。
   */
  static async getPoolNamesOfTrack(context: Context, trackId: string): Promise<string[]> {
    const rows = await BgmPoolDao.getPoolNamesOfTrack(context, trackId);
    const result: string[] = [];
    for (const row of rows) {
      if (row !== undefined) {
        result.push(row);
      }
    }
    return result;
  }

  /** 上游 `@Delete`：删行。 */
  static async delete(context: Context, id: string): Promise<void> {
    await BgmPoolDao.deleteById(context, id);
  }

  // ===== bgm_pools =====

  /** 上游 `getPools()`：按 groupId、order、名字排序。 */
  static async getPools(context: Context): Promise<BgmPool[]> {
    return BgmPoolDao.getPools(context);
  }

  /** 上游 `getPool(id)`。 */
  static async getPool(context: Context, id: string): Promise<BgmPool | undefined> {
    return BgmPoolDao.getPool(context, id);
  }

  /** 上游 `getPoolByName(name)`：名字有唯一索引，最多一条。 */
  static async getPoolByName(context: Context, name: string): Promise<BgmPool | undefined> {
    return BgmPoolDao.getPoolByName(context, name);
  }

  /** 上游 `insertPool(pool)`：REPLACE 语义。 */
  static async insertPool(context: Context, pool: BgmPool): Promise<void> {
    await BgmPoolDao.insertPool(context, pool);
  }

  /** 上游 `@Update`：按主键整行覆盖。 */
  static async updatePool(context: Context, pool: BgmPool): Promise<void> {
    await BgmPoolDao.updatePool(context, pool);
  }

  /** 上游 `@Update` 批量版。 */
  static async updatePools(context: Context, pools: BgmPool[]): Promise<void> {
    await BgmPoolDao.updatePools(context, pools);
  }

  /** 上游 `deletePoolById(id)`。 */
  static async deletePoolById(context: Context, id: string): Promise<void> {
    await BgmPoolDao.deletePoolById(context, id);
  }

  /** 上游 `setPoolSlot(id, groupId, order, now)`。 */
  static async setPoolSlot(context: Context, id: string, groupId: string,
    order: number, now: number): Promise<void> {
    await BgmPoolDao.setPoolSlot(context, id, groupId, order, now);
  }

  // ===== bgm_pool_members =====

  /** 上游 `getAllMembers()`。 */
  static async getAllMembers(context: Context): Promise<BgmPoolMember[]> {
    return BgmPoolDao.getAllMembers(context);
  }

  /** 上游 `getMembers(poolId)`。 */
  static async getMembers(context: Context, poolId: string): Promise<BgmPoolMember[]> {
    return BgmPoolDao.getMembers(context, poolId);
  }

  /** 上游 `insertMembers(members)`：IGNORE 语义，已存在的不动（保住启用位）。 */
  static async insertMembers(context: Context, members: BgmPoolMember[]): Promise<void> {
    await BgmPoolDao.insertMembers(context, members);
  }

  /** 上游 `removeMembers(poolId, trackIds)`。 */
  static async removeMembers(context: Context, poolId: string, trackIds: string[]): Promise<void> {
    await BgmPoolDao.removeMembers(context, poolId, trackIds);
  }

  /** 上游 `clearMembers(poolId)`。 */
  static async clearMembers(context: Context, poolId: string): Promise<void> {
    await BgmPoolDao.clearMembers(context, poolId);
  }

  /** 上游 `clearTrackMembership(trackId)`：配乐删掉后清掉它的归属行，否则池计数会出现「有数没项」。 */
  static async clearTrackMembership(context: Context, trackId: string): Promise<void> {
    await BgmPoolDao.clearTrackMembership(context, trackId);
  }

  /** 上游 `setMemberEnabled(poolId, trackId, enabled)`。 */
  static async setMemberEnabled(context: Context, poolId: string, trackId: string,
    enabled: boolean): Promise<void> {
    await BgmPoolDao.setMemberEnabled(context, poolId, trackId, enabled);
  }

  /**
   * 上游 `setMembers(poolId, trackIds)`（@Transaction）：
   * 读现有成员 → 求差集 → 删多余的、插缺的。
   * **既有成员的启用位保留，新成员默认启用**（靠 INSERT OR IGNORE + 只删不加改实现）。
   */
  static async setMembers(context: Context, poolId: string, trackIds: Set<string>): Promise<void> {
    await BgmPoolDao.setMembers(context, poolId, trackIds);
  }

  // ===== bgm_pool_groups =====

  /** 上游 `getGroups()`：按 parentId、order、名字排序。 */
  static async getGroups(context: Context): Promise<BgmPoolGroup[]> {
    return BgmPoolDao.getGroups(context);
  }

  /** 上游 `getGroup(id)`。 */
  static async getGroup(context: Context, id: string): Promise<BgmPoolGroup | undefined> {
    return BgmPoolDao.getGroup(context, id);
  }

  /** 上游 `insertGroup(group)`：REPLACE 语义。 */
  static async insertGroup(context: Context, group: BgmPoolGroup): Promise<void> {
    await BgmPoolDao.insertGroup(context, group);
  }

  /** 上游 `updateGroups(groups)`（@Update 批量）。 */
  static async updateGroups(context: Context, groups: BgmPoolGroup[]): Promise<void> {
    await BgmPoolDao.updateGroups(context, groups);
  }

  /** 上游 `deleteGroupById(id)`。 */
  static async deleteGroupById(context: Context, id: string): Promise<void> {
    await BgmPoolDao.deleteGroupById(context, id);
  }

  /** 上游 `setGroupParent(id, parentId, now)`。 */
  static async setGroupParent(context: Context, id: string, parentId: string,
    now: number): Promise<void> {
    await BgmPoolDao.setGroupParent(context, id, parentId, now);
  }

  /**
   * 上游 `saveSlots(poolSlots, groupSlots, now)`（@Transaction）：
   * 拖动排序松手后一次性落库；分组槽位为空时不动分组表。
   *
   * 槽位类型在仓储侧是 `PoolSlot`（`groupId`）/ `GroupSlot`（`parentId`），
   * DAO 侧统一成 `BgmSlotRow.parentId`，在这里转换。
   */
  static async saveSlots(context: Context, poolSlots: PoolSlot[], groupSlots: GroupSlot[],
    now: number): Promise<void> {
    const poolRows: BgmSlotRow[] = [];
    for (const slot of poolSlots) {
      poolRows.push({ id: slot.id, parentId: slot.groupId, order: slot.order });
    }
    const groupRows: BgmSlotRow[] = [];
    for (const slot of groupSlots) {
      groupRows.push({ id: slot.id, parentId: slot.parentId, order: slot.order });
    }
    await BgmPoolDao.saveSlots(context, poolRows, groupRows, now);
  }
}
