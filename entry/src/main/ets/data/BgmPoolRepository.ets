import { relationalStore } from '@kit.ArkData';
import { RdbStore } from './RdbStore';
import { RdbSchema } from './RdbSchema';
import { RdbCodec } from './RdbCodec';
import { GroupSlot, PoolSlot } from './VoicePoolRepository';

/**
 * 背景音乐池四表的仓储，逐一对应上游 `data/dao/BgmPoolDao.kt` 的方法名与 SQL：
 *   bgm_pool_groups  ← BgmPoolGroupEntity（可嵌套分组，行为等同文件夹）
 *   bgm_pools        ← BgmPoolEntity（池，按 groupId 归组）
 *   bgm_pool_members ← BgmPoolMember（池与配乐的多对多，带启用位）
 *   bgm_tracks       ← BgmTrackEntity（配乐库，扁平一张表，只记副本绝对路径）
 *
 * 四张表由 `RdbSchema.ets` 的 v17 批建出，逐列对齐上游 Room 实体。
 * 查询 SQL 逐字照抄上游 @Query（含 order by / COLLATE NOCASE / LIMIT），
 * 与 `VoicePoolRepository` 保持同一套写法：`relationalStore.ValueType[]` 绑参、
 * `RdbCodec` 取值、`finally { resultSet.close(); }` 收尾。
 *
 * 上游用 Room 的 @Transaction 做的两处复合写（`setMembers` / `saveSlots`）
 * 在本地用 beginTransaction / commit / rollBack 手工包住，语义一致。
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
    const sql = 'SELECT * FROM bgm_tracks ORDER BY `order`, name COLLATE NOCASE';
    return BgmPoolRepository.queryTracks(context, sql, []);
  }

  /** 上游 `getEnabled()`。 */
  static async getEnabled(context: Context): Promise<BgmTrack[]> {
    const sql = 'SELECT * FROM bgm_tracks WHERE enabled = 1 ORDER BY `order`, name COLLATE NOCASE';
    return BgmPoolRepository.queryTracks(context, sql, []);
  }

  /** 上游 `count()`。 */
  static async count(context: Context): Promise<number> {
    return BgmPoolRepository.countRows(context, 'SELECT COUNT(*) AS total FROM bgm_tracks');
  }

  /** 上游 `getByName(name)`：名字有唯一索引，最多一条。 */
  static async getByName(context: Context, name: string): Promise<BgmTrack | undefined> {
    const rows = await BgmPoolRepository.queryTracks(
      context, 'SELECT * FROM bgm_tracks WHERE name = ? LIMIT 1', [name]);
    return rows.length > 0 ? rows[0] : undefined;
  }

  /** 上游 `getTrack(id)`。 */
  static async getTrack(context: Context, id: string): Promise<BgmTrack | undefined> {
    const rows = await BgmPoolRepository.queryTracks(
      context, 'SELECT * FROM bgm_tracks WHERE id = ? LIMIT 1', [id]);
    return rows.length > 0 ? rows[0] : undefined;
  }

  /** 上游 `insert(track)`：REPLACE 语义。 */
  static async insert(context: Context, track: BgmTrack): Promise<void> {
    const store = await BgmPoolRepository.store(context);
    const sql = 'INSERT OR REPLACE INTO bgm_tracks ' +
      '(id, name, path, durationMs, sizeBytes, `order`, enabled, volume, createdAt, updatedAt) ' +
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    const args: relationalStore.ValueType[] = [
      track.id, track.name, track.path, track.durationMs, track.sizeBytes, track.order,
      track.enabled ? 1 : 0, track.volume, track.createdAt, track.updatedAt
    ];
    await store.executeSql(sql, args);
  }

  /** 上游 `@Update`：按主键整行覆盖。 */
  static async update(context: Context, track: BgmTrack): Promise<void> {
    const store = await BgmPoolRepository.store(context);
    const sql = 'UPDATE bgm_tracks SET name = ?, path = ?, durationMs = ?, sizeBytes = ?, ' +
      '`order` = ?, enabled = ?, volume = ?, updatedAt = ? WHERE id = ?';
    const args: relationalStore.ValueType[] = [
      track.name, track.path, track.durationMs, track.sizeBytes, track.order,
      track.enabled ? 1 : 0, track.volume, track.updatedAt, track.id
    ];
    await store.executeSql(sql, args);
  }

  /** 上游 `setEnabled(id, enabled, now)`。 */
  static async setEnabled(context: Context, id: string, enabled: boolean,
    now: number): Promise<void> {
    const store = await BgmPoolRepository.store(context);
    await store.executeSql('UPDATE bgm_tracks SET enabled = ?, updatedAt = ? WHERE id = ?',
      [enabled ? 1 : 0, now, id]);
  }

  /** 上游 `setOrder(id, order)`。 */
  static async setOrder(context: Context, id: string, order: number): Promise<void> {
    const store = await BgmPoolRepository.store(context);
    await store.executeSql('UPDATE bgm_tracks SET `order` = ? WHERE id = ?', [order, id]);
  }

  /** 上游 `setVolume(id, volume, now)`。 */
  static async setVolume(context: Context, id: string, volume: number, now: number): Promise<void> {
    const store = await BgmPoolRepository.store(context);
    await store.executeSql('UPDATE bgm_tracks SET volume = ?, updatedAt = ? WHERE id = ?',
      [volume, now, id]);
  }

  /** 上游 `setName(id, name, now)`。 */
  static async setName(context: Context, id: string, name: string, now: number): Promise<void> {
    const store = await BgmPoolRepository.store(context);
    await store.executeSql('UPDATE bgm_tracks SET name = ?, updatedAt = ? WHERE id = ?',
      [name, now, id]);
  }

  /**
   * 上游 `getPoolNamesOfTrack(trackId)`：这条配乐所在的全部池名。
   *
   * 场景标记 `BgmSceneMark` 记的是 `poolName` + `trackName` 两个**名字**而不是 id，
   * 所以改配乐名必须连带把引用它的场景一起改掉，而且只能限在这些池里改。
   */
  static async getPoolNamesOfTrack(context: Context, trackId: string): Promise<string[]> {
    const sql = 'SELECT p.name AS name FROM bgm_pools p ' +
      'JOIN bgm_pool_members m ON m.poolId = p.id WHERE m.trackId = ?';
    const result: string[] = [];
    const store = await BgmPoolRepository.store(context);
    const resultSet = await store.querySql(sql, [trackId]);
    try {
      while (resultSet.goToNextRow()) {
        result.push(RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name'), ''));
      }
    } finally {
      resultSet.close();
    }
    return result;
  }

  /** 上游 `@Delete`：删行。 */
  static async delete(context: Context, id: string): Promise<void> {
    const store = await BgmPoolRepository.store(context);
    await store.executeSql('DELETE FROM bgm_tracks WHERE id = ?', [id]);
  }

  // ===== bgm_pools =====

  /** 上游 `getPools()`：按 groupId、order、名字排序。 */
  static async getPools(context: Context): Promise<BgmPool[]> {
    const sql = 'SELECT * FROM bgm_pools ORDER BY groupId, `order`, name COLLATE NOCASE';
    return BgmPoolRepository.queryPools(context, sql, []);
  }

  /** 上游 `getPool(id)`。 */
  static async getPool(context: Context, id: string): Promise<BgmPool | undefined> {
    const rows = await BgmPoolRepository.queryPools(
      context, 'SELECT * FROM bgm_pools WHERE id = ? LIMIT 1', [id]);
    return rows.length > 0 ? rows[0] : undefined;
  }

  /** 上游 `getPoolByName(name)`：名字有唯一索引，最多一条。 */
  static async getPoolByName(context: Context, name: string): Promise<BgmPool | undefined> {
    const rows = await BgmPoolRepository.queryPools(
      context, 'SELECT * FROM bgm_pools WHERE name = ? LIMIT 1', [name]);
    return rows.length > 0 ? rows[0] : undefined;
  }

  /** 上游 `insertPool(pool)`：REPLACE 语义。 */
  static async insertPool(context: Context, pool: BgmPool): Promise<void> {
    const store = await BgmPoolRepository.store(context);
    const sql = 'INSERT OR REPLACE INTO bgm_pools ' +
      '(id, name, groupId, `order`, enabled, createdAt, updatedAt) VALUES (?, ?, ?, ?, ?, ?, ?)';
    const args: relationalStore.ValueType[] = [
      pool.id, pool.name, pool.groupId, pool.order, pool.enabled ? 1 : 0,
      pool.createdAt, pool.updatedAt
    ];
    await store.executeSql(sql, args);
  }

  /** 上游 `@Update`：按主键整行覆盖。 */
  static async updatePool(context: Context, pool: BgmPool): Promise<void> {
    const store = await BgmPoolRepository.store(context);
    const sql = 'UPDATE bgm_pools SET name = ?, groupId = ?, `order` = ?, enabled = ?, ' +
      'updatedAt = ? WHERE id = ?';
    const args: relationalStore.ValueType[] = [
      pool.name, pool.groupId, pool.order, pool.enabled ? 1 : 0, pool.updatedAt, pool.id
    ];
    await store.executeSql(sql, args);
  }

  /** 上游 `@Update` 批量版。 */
  static async updatePools(context: Context, pools: BgmPool[]): Promise<void> {
    for (let index = 0; index < pools.length; index++) {
      const pool = pools[index];
      if (pool !== undefined) {
        await BgmPoolRepository.updatePool(context, pool);
      }
    }
  }

  /** 上游 `deletePoolById(id)`。 */
  static async deletePoolById(context: Context, id: string): Promise<void> {
    const store = await BgmPoolRepository.store(context);
    await store.executeSql('DELETE FROM bgm_pools WHERE id = ?', [id]);
  }

  /** 上游 `setPoolSlot(id, groupId, order, now)`。 */
  static async setPoolSlot(context: Context, id: string, groupId: string,
    order: number, now: number): Promise<void> {
    const store = await BgmPoolRepository.store(context);
    await store.executeSql(
      'UPDATE bgm_pools SET groupId = ?, `order` = ?, updatedAt = ? WHERE id = ?',
      [groupId, order, now, id]);
  }

  // ===== bgm_pool_members =====

  /** 上游 `getAllMembers()`。 */
  static async getAllMembers(context: Context): Promise<BgmPoolMember[]> {
    return BgmPoolRepository.queryMembers(context, 'SELECT * FROM bgm_pool_members', []);
  }

  /** 上游 `getMembers(poolId)`。 */
  static async getMembers(context: Context, poolId: string): Promise<BgmPoolMember[]> {
    return BgmPoolRepository.queryMembers(
      context, 'SELECT * FROM bgm_pool_members WHERE poolId = ?', [poolId]);
  }

  /** 上游 `insertMembers(members)`：IGNORE 语义，已存在的不动（保住启用位）。 */
  static async insertMembers(context: Context, members: BgmPoolMember[]): Promise<void> {
    if (members.length === 0) {
      return;
    }
    const store = await BgmPoolRepository.store(context);
    const sql = 'INSERT OR IGNORE INTO bgm_pool_members (poolId, trackId, enabled) VALUES (?, ?, ?)';
    for (let index = 0; index < members.length; index++) {
      const member = members[index];
      if (member !== undefined) {
        await store.executeSql(sql, [member.poolId, member.trackId, member.enabled ? 1 : 0]);
      }
    }
  }

  /** 上游 `removeMembers(poolId, trackIds)`。 */
  static async removeMembers(context: Context, poolId: string, trackIds: string[]): Promise<void> {
    if (trackIds.length === 0) {
      return;
    }
    const store = await BgmPoolRepository.store(context);
    const marks: string[] = [];
    for (let index = 0; index < trackIds.length; index++) {
      marks.push('?');
    }
    const sql = 'DELETE FROM bgm_pool_members WHERE poolId = ? AND trackId IN (' +
      marks.join(', ') + ')';
    const args: relationalStore.ValueType[] = [poolId];
    for (let index = 0; index < trackIds.length; index++) {
      const trackId = trackIds[index];
      if (trackId !== undefined) {
        args.push(trackId);
      }
    }
    await store.executeSql(sql, args);
  }

  /** 上游 `clearMembers(poolId)`。 */
  static async clearMembers(context: Context, poolId: string): Promise<void> {
    const store = await BgmPoolRepository.store(context);
    await store.executeSql('DELETE FROM bgm_pool_members WHERE poolId = ?', [poolId]);
  }

  /** 上游 `clearTrackMembership(trackId)`：配乐删掉后清掉它的归属行，否则池计数会出现「有数没项」。 */
  static async clearTrackMembership(context: Context, trackId: string): Promise<void> {
    const store = await BgmPoolRepository.store(context);
    await store.executeSql('DELETE FROM bgm_pool_members WHERE trackId = ?', [trackId]);
  }

  /** 上游 `setMemberEnabled(poolId, trackId, enabled)`。 */
  static async setMemberEnabled(context: Context, poolId: string, trackId: string,
    enabled: boolean): Promise<void> {
    const store = await BgmPoolRepository.store(context);
    await store.executeSql(
      'UPDATE bgm_pool_members SET enabled = ? WHERE poolId = ? AND trackId = ?',
      [enabled ? 1 : 0, poolId, trackId]);
  }

  /**
   * 上游 `setMembers(poolId, trackIds)`（@Transaction）：
   * 读现有成员 → 求差集 → 删多余的、插缺的。
   * **既有成员的启用位保留，新成员默认启用**（靠 INSERT OR IGNORE + 只删不加改实现）。
   */
  static async setMembers(context: Context, poolId: string, trackIds: Set<string>): Promise<void> {
    const current = await BgmPoolRepository.getMembers(context, poolId);
    const currentIds: string[] = [];
    for (let index = 0; index < current.length; index++) {
      const member = current[index];
      if (member !== undefined) {
        currentIds.push(member.trackId);
      }
    }
    const toRemove: string[] = [];
    for (let index = 0; index < currentIds.length; index++) {
      const id = currentIds[index];
      if (id !== undefined && !trackIds.has(id)) {
        toRemove.push(id);
      }
    }
    const toAdd: BgmPoolMember[] = [];
    trackIds.forEach((id: string): void => {
      if (currentIds.indexOf(id) < 0) {
        toAdd.push({ poolId: poolId, trackId: id, enabled: true });
      }
    });
    if (toRemove.length > 0) {
      await BgmPoolRepository.removeMembers(context, poolId, toRemove);
    }
    if (toAdd.length > 0) {
      await BgmPoolRepository.insertMembers(context, toAdd);
    }
  }

  // ===== bgm_pool_groups =====

  /** 上游 `getGroups()`：按 parentId、order、名字排序。 */
  static async getGroups(context: Context): Promise<BgmPoolGroup[]> {
    const sql = 'SELECT * FROM bgm_pool_groups ORDER BY parentId, `order`, name COLLATE NOCASE';
    return BgmPoolRepository.queryGroups(context, sql, []);
  }

  /** 上游 `getGroup(id)`。 */
  static async getGroup(context: Context, id: string): Promise<BgmPoolGroup | undefined> {
    const rows = await BgmPoolRepository.queryGroups(
      context, 'SELECT * FROM bgm_pool_groups WHERE id = ? LIMIT 1', [id]);
    return rows.length > 0 ? rows[0] : undefined;
  }

  /** 上游 `insertGroup(group)`：REPLACE 语义。 */
  static async insertGroup(context: Context, group: BgmPoolGroup): Promise<void> {
    const store = await BgmPoolRepository.store(context);
    const sql = 'INSERT OR REPLACE INTO bgm_pool_groups ' +
      '(id, name, parentId, `order`, enabled, createdAt, updatedAt) VALUES (?, ?, ?, ?, ?, ?, ?)';
    const args: relationalStore.ValueType[] = [
      group.id, group.name, group.parentId, group.order, group.enabled ? 1 : 0,
      group.createdAt, group.updatedAt
    ];
    await store.executeSql(sql, args);
  }

  /** 上游 `updateGroups(groups)`（@Update 批量）。 */
  static async updateGroups(context: Context, groups: BgmPoolGroup[]): Promise<void> {
    const store = await BgmPoolRepository.store(context);
    for (let index = 0; index < groups.length; index++) {
      const group = groups[index];
      if (group === undefined) {
        continue;
      }
      await store.executeSql(
        'UPDATE bgm_pool_groups SET name = ?, parentId = ?, `order` = ?, ' +
        'enabled = ?, updatedAt = ? WHERE id = ?',
        [group.name, group.parentId, group.order, group.enabled ? 1 : 0, group.updatedAt, group.id]);
    }
  }

  /** 上游 `deleteGroupById(id)`。 */
  static async deleteGroupById(context: Context, id: string): Promise<void> {
    const store = await BgmPoolRepository.store(context);
    await store.executeSql('DELETE FROM bgm_pool_groups WHERE id = ?', [id]);
  }

  /** 上游 `setGroupParent(id, parentId, now)`。 */
  static async setGroupParent(context: Context, id: string, parentId: string,
    now: number): Promise<void> {
    const store = await BgmPoolRepository.store(context);
    await store.executeSql(
      'UPDATE bgm_pool_groups SET parentId = ?, updatedAt = ? WHERE id = ?',
      [parentId, now, id]);
  }

  /**
   * 上游 `saveSlots(poolSlots, groupSlots, now)`（@Transaction）：
   * 拖动排序松手后一次性落库；分组槽位为空时不动分组表。
   */
  static async saveSlots(context: Context, poolSlots: PoolSlot[], groupSlots: GroupSlot[],
    now: number): Promise<void> {
    const store = await BgmPoolRepository.store(context);
    store.beginTransaction();
    try {
      for (let index = 0; index < poolSlots.length; index++) {
        const slot = poolSlots[index];
        if (slot !== undefined) {
          await store.executeSql(
            'UPDATE bgm_pools SET groupId = ?, `order` = ?, updatedAt = ? WHERE id = ?',
            [slot.groupId, slot.order, now, slot.id]);
        }
      }
      for (let index = 0; index < groupSlots.length; index++) {
        const slot = groupSlots[index];
        if (slot !== undefined) {
          await store.executeSql(
            'UPDATE bgm_pool_groups SET parentId = ?, `order` = ?, updatedAt = ? WHERE id = ?',
            [slot.parentId, slot.order, now, slot.id]);
        }
      }
      store.commit();
    } catch (error) {
      store.rollBack();
      throw error as Error;
    }
  }

  // ===== 内部：建连、取值 =====

  private static async store(context: Context): Promise<relationalStore.RdbStore> {
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    return store;
  }

  private static async countRows(context: Context, sql: string): Promise<number> {
    const store = await BgmPoolRepository.store(context);
    const resultSet = await store.querySql(sql, []);
    try {
      if (resultSet.goToNextRow()) {
        return RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'total'), 0);
      }
    } finally {
      resultSet.close();
    }
    return 0;
  }

  private static async queryTracks(context: Context, sql: string,
    args: relationalStore.ValueType[]): Promise<BgmTrack[]> {
    const result: BgmTrack[] = [];
    const store = await BgmPoolRepository.store(context);
    const resultSet = await store.querySql(sql, args);
    try {
      while (resultSet.goToNextRow()) {
        result.push({
          id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id'), ''),
          name: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name'), ''),
          path: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'path'), ''),
          durationMs: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'durationMs'), 0),
          sizeBytes: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'sizeBytes'), 0),
          order: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'order'), 0),
          enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled'), true),
          volume: RdbCodec.real(resultSet, RdbCodec.column(resultSet, 'volume'), 1),
          createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt'), 0),
          updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt'), 0)
        });
      }
    } finally {
      resultSet.close();
    }
    return result;
  }

  private static async queryPools(context: Context, sql: string,
    args: relationalStore.ValueType[]): Promise<BgmPool[]> {
    const result: BgmPool[] = [];
    const store = await BgmPoolRepository.store(context);
    const resultSet = await store.querySql(sql, args);
    try {
      while (resultSet.goToNextRow()) {
        result.push({
          id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id'), ''),
          name: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name'), ''),
          groupId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'groupId'), ''),
          order: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'order'), 0),
          enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled'), true),
          createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt'), 0),
          updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt'), 0)
        });
      }
    } finally {
      resultSet.close();
    }
    return result;
  }

  private static async queryMembers(context: Context, sql: string,
    args: relationalStore.ValueType[]): Promise<BgmPoolMember[]> {
    const result: BgmPoolMember[] = [];
    const store = await BgmPoolRepository.store(context);
    const resultSet = await store.querySql(sql, args);
    try {
      while (resultSet.goToNextRow()) {
        result.push({
          poolId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'poolId'), ''),
          trackId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'trackId'), ''),
          enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled'), true)
        });
      }
    } finally {
      resultSet.close();
    }
    return result;
  }

  private static async queryGroups(context: Context, sql: string,
    args: relationalStore.ValueType[]): Promise<BgmPoolGroup[]> {
    const result: BgmPoolGroup[] = [];
    const store = await BgmPoolRepository.store(context);
    const resultSet = await store.querySql(sql, args);
    try {
      while (resultSet.goToNextRow()) {
        result.push({
          id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id'), ''),
          name: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name'), ''),
          parentId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'parentId'), ''),
          order: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'order'), 0),
          enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled'), true),
          createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt'), 0),
          updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt'), 0)
        });
      }
    } finally {
      resultSet.close();
    }
    return result;
  }
}
