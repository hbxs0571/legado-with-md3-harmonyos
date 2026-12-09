/**
 * 上游 `data/dao/BgmPoolDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { BgmPool } from '../repository/BgmPoolRepository';
import { BgmPoolGroup } from '../repository/BgmPoolRepository';
import { BgmPoolMember } from '../repository/BgmPoolRepository';
import { BgmTrack } from '../repository/BgmPoolRepository';
import { BgmSlotRow } from '../entities/BgmSlotRow';

export class BgmPoolDao {
  /**
   * 上游 `@Query("SELECT * FROM bgm_tracks ORDER BY `order`, name COLLATE NOCASE")`
   * `suspend fun getAll(): List<BgmTrackEntity>`
   */
  static async getAll(context: Context): Promise<BgmTrack[]> {
    const sql: string = 'SELECT * FROM bgm_tracks ORDER BY `order`, name COLLATE NOCASE';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BgmTrack[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BgmPoolDao.readBgmTrack(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM bgm_tracks WHERE enabled = 1 ORDER BY `order`, name COLLATE NOCASE")`
   * `suspend fun getEnabled(): List<BgmTrackEntity>`
   */
  static async getEnabled(context: Context): Promise<BgmTrack[]> {
    const sql: string = 'SELECT * FROM bgm_tracks WHERE enabled = 1 ORDER BY `order`, name COLLATE NOCASE';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BgmTrack[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BgmPoolDao.readBgmTrack(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT COUNT(*) FROM bgm_tracks")`
   * `suspend fun count(): Int`
   */
  static async count(context: Context): Promise<number> {
    const sql: string = 'SELECT COUNT(*) FROM bgm_tracks';
    const resultSet = await RdbQuery.query(context, sql);
    try {
      if (!resultSet.goToFirstRow()) {
        return 0;
      }
      return RdbCodec.integer(resultSet, 0);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT * FROM bgm_tracks WHERE name = :name LIMIT 1")`
   * `suspend fun getByName(name: String): BgmTrackEntity?`
   */
  static async getByName(context: Context, name: string): Promise<BgmTrack | undefined> {
    const sql: string = 'SELECT * FROM bgm_tracks WHERE name = ? LIMIT 1';
    const args: RdbValue[] = [name];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return BgmPoolDao.readBgmTrack(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT * FROM bgm_tracks WHERE id = :id LIMIT 1")`
   * `suspend fun getTrack(id: String): BgmTrackEntity?`
   */
  static async getTrack(context: Context, id: string): Promise<BgmTrack | undefined> {
    const sql: string = 'SELECT * FROM bgm_tracks WHERE id = ? LIMIT 1';
    const args: RdbValue[] = [id];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return BgmPoolDao.readBgmTrack(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("UPDATE bgm_tracks SET enabled = :enabled, updatedAt = :now WHERE id = :id")`
   * `suspend fun setEnabled(id: String, enabled: Boolean, now: Long = System.currentTimeMillis())`
   */
  static async setEnabled(context: Context, id: string, enabled: boolean, now: number): Promise<void> {
    const sql: string = 'UPDATE bgm_tracks SET enabled = ?, updatedAt = ? WHERE id = ?';
    const args: RdbValue[] = [enabled, now, id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("UPDATE bgm_tracks SET `order` = :order WHERE id = :id")`
   * `suspend fun setOrder(id: String, order: Int)`
   */
  static async setOrder(context: Context, id: string, order: number): Promise<void> {
    const sql: string = 'UPDATE bgm_tracks SET `order` = ? WHERE id = ?';
    const args: RdbValue[] = [order, id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("UPDATE bgm_tracks SET volume = :volume, updatedAt = :now WHERE id = :id")`
   * `suspend fun setVolume(id: String, volume: Float, now: Long = System.currentTimeMillis())`
   */
  static async setVolume(context: Context, id: string, volume: number, now: number): Promise<void> {
    const sql: string = 'UPDATE bgm_tracks SET volume = ?, updatedAt = ? WHERE id = ?';
    const args: RdbValue[] = [volume, now, id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("UPDATE bgm_tracks SET name = :name, updatedAt = :now WHERE id = :id")`
   * `suspend fun setName(id: String, name: String, now: Long = System.currentTimeMillis())`
   */
  static async setName(context: Context, id: string, name: string, now: number): Promise<void> {
    const sql: string = 'UPDATE bgm_tracks SET name = ?, updatedAt = ? WHERE id = ?';
    const args: RdbValue[] = [name, now, id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("SELECT p.name FROM bgm_pools p JOIN bgm_pool_members m ON m.poolId = p.id WHERE m.trackId = :trackId")`
   * `suspend fun getPoolNamesOfTrack(trackId: String): List<String>`
   */
  static async getPoolNamesOfTrack(context: Context, trackId: string): Promise<(string | undefined)[]> {
    const sql: string = 'SELECT p.name FROM bgm_pools p JOIN bgm_pool_members m ON m.poolId = p.id WHERE m.trackId = ?';
    const args: RdbValue[] = [trackId];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      const list: (string | undefined)[] = [];
      while (resultSet.goToNextRow()) {
        list.push(RdbCodec.optionalText(resultSet, 0));
      }
      return list;
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT * FROM bgm_pools ORDER BY groupId, `order`, name COLLATE NOCASE")`
   * `suspend fun getPools(): List<BgmPoolEntity>`
   */
  static async getPools(context: Context): Promise<BgmPool[]> {
    const sql: string = 'SELECT * FROM bgm_pools ORDER BY groupId, `order`, name COLLATE NOCASE';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BgmPool[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BgmPoolDao.readBgmPool(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM bgm_pools WHERE id = :id LIMIT 1")`
   * `suspend fun getPool(id: String): BgmPoolEntity?`
   */
  static async getPool(context: Context, id: string): Promise<BgmPool | undefined> {
    const sql: string = 'SELECT * FROM bgm_pools WHERE id = ? LIMIT 1';
    const args: RdbValue[] = [id];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return BgmPoolDao.readBgmPool(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT * FROM bgm_pools WHERE name = :name LIMIT 1")`
   * `suspend fun getPoolByName(name: String): BgmPoolEntity?`
   */
  static async getPoolByName(context: Context, name: string): Promise<BgmPool | undefined> {
    const sql: string = 'SELECT * FROM bgm_pools WHERE name = ? LIMIT 1';
    const args: RdbValue[] = [name];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return BgmPoolDao.readBgmPool(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("DELETE FROM bgm_pools WHERE id = :id")`
   * `suspend fun deletePoolById(id: String)`
   */
  static async deletePoolById(context: Context, id: string): Promise<void> {
    const sql: string = 'DELETE FROM bgm_pools WHERE id = ?';
    const args: RdbValue[] = [id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("UPDATE bgm_pools SET groupId = :groupId, `order` = :order, updatedAt = :now WHERE id = :id")`
   * `suspend fun setPoolSlot(id: String, groupId: String, order: Int, now: Long)`
   */
  static async setPoolSlot(context: Context, id: string, groupId: string, order: number, now: number): Promise<void> {
    const sql: string = 'UPDATE bgm_pools SET groupId = ?, `order` = ?, updatedAt = ? WHERE id = ?';
    const args: RdbValue[] = [groupId, order, now, id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("SELECT * FROM bgm_pool_members")`
   * `suspend fun getAllMembers(): List<BgmPoolMember>`
   */
  static async getAllMembers(context: Context): Promise<BgmPoolMember[]> {
    const sql: string = 'SELECT * FROM bgm_pool_members';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BgmPoolMember[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BgmPoolDao.readBgmPoolMember(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM bgm_pool_members WHERE poolId = :poolId")`
   * `suspend fun getMembers(poolId: String): List<BgmPoolMember>`
   */
  static async getMembers(context: Context, poolId: string): Promise<BgmPoolMember[]> {
    const sql: string = 'SELECT * FROM bgm_pool_members WHERE poolId = ?';
    const args: RdbValue[] = [poolId];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: BgmPoolMember[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BgmPoolDao.readBgmPoolMember(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("DELETE FROM bgm_pool_members WHERE poolId = :poolId AND trackId IN (:trackIds)")`
   * `suspend fun removeMembers(poolId: String, trackIds: List<String>)`
   */
  static async removeMembers(context: Context, poolId: string, trackIds: string[]): Promise<void> {
    const trackIdsPlaceholders: string = trackIds.map(() => '?').join(', ');
    const sql: string = 'DELETE FROM bgm_pool_members WHERE poolId = ? AND trackId IN ' + '(' + trackIdsPlaceholders + ')';
    const args: RdbValue[] = [poolId, ...trackIds];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("DELETE FROM bgm_pool_members WHERE poolId = :poolId")`
   * `suspend fun clearMembers(poolId: String)`
   */
  static async clearMembers(context: Context, poolId: string): Promise<void> {
    const sql: string = 'DELETE FROM bgm_pool_members WHERE poolId = ?';
    const args: RdbValue[] = [poolId];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("DELETE FROM bgm_pool_members WHERE trackId = :trackId")`
   * `suspend fun clearTrackMembership(trackId: String)`
   */
  static async clearTrackMembership(context: Context, trackId: string): Promise<void> {
    const sql: string = 'DELETE FROM bgm_pool_members WHERE trackId = ?';
    const args: RdbValue[] = [trackId];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("UPDATE bgm_pool_members SET enabled = :enabled WHERE poolId = :poolId AND trackId = :trackId")`
   * `suspend fun setMemberEnabled(poolId: String, trackId: String, enabled: Boolean)`
   */
  static async setMemberEnabled(context: Context, poolId: string, trackId: string, enabled: boolean): Promise<void> {
    const sql: string = 'UPDATE bgm_pool_members SET enabled = ? WHERE poolId = ? AND trackId = ?';
    const args: RdbValue[] = [enabled, poolId, trackId];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("SELECT * FROM bgm_pool_groups ORDER BY parentId, `order`, name COLLATE NOCASE")`
   * `suspend fun getGroups(): List<BgmPoolGroupEntity>`
   */
  static async getGroups(context: Context): Promise<BgmPoolGroup[]> {
    const sql: string = 'SELECT * FROM bgm_pool_groups ORDER BY parentId, `order`, name COLLATE NOCASE';
    const resultSet = await RdbQuery.query(context, sql);
    const list: BgmPoolGroup[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(BgmPoolDao.readBgmPoolGroup(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM bgm_pool_groups WHERE id = :id LIMIT 1")`
   * `suspend fun getGroup(id: String): BgmPoolGroupEntity?`
   */
  static async getGroup(context: Context, id: string): Promise<BgmPoolGroup | undefined> {
    const sql: string = 'SELECT * FROM bgm_pool_groups WHERE id = ? LIMIT 1';
    const args: RdbValue[] = [id];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return BgmPoolDao.readBgmPoolGroup(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("DELETE FROM bgm_pool_groups WHERE id = :id")`
   * `suspend fun deleteGroupById(id: String)`
   */
  static async deleteGroupById(context: Context, id: string): Promise<void> {
    const sql: string = 'DELETE FROM bgm_pool_groups WHERE id = ?';
    const args: RdbValue[] = [id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("UPDATE bgm_pool_groups SET parentId = :parentId, updatedAt = :now WHERE id = :id")`
   * `suspend fun setGroupParent(id: String, parentId: String, now: Long)`
   */
  static async setGroupParent(context: Context, id: string, parentId: string, now: number): Promise<void> {
    const sql: string = 'UPDATE bgm_pool_groups SET parentId = ?, updatedAt = ? WHERE id = ?';
    const args: RdbValue[] = [parentId, now, id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insert(track: BgmTrackEntity)`
   */
  static async insert(context: Context, track: BgmTrack): Promise<void> {
    const sql: string = 'insert or replace into `bgm_tracks` (`id`, `name`, `path`, `durationMs`, `sizeBytes`, `order`, `enabled`, `volume`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      track.id,
      track.name,
      track.path,
      track.durationMs,
      track.sizeBytes,
      track.order,
      track.enabled,
      track.volume,
      track.createdAt,
      track.updatedAt,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Update fun update(track: BgmTrackEntity)`
   */
  static async update(context: Context, track: BgmTrack): Promise<void> {
    const sql: string = 'update `bgm_tracks` set `name` = ?, `path` = ?, `durationMs` = ?, `sizeBytes` = ?, `order` = ?, `enabled` = ?, `volume` = ?, `createdAt` = ?, `updatedAt` = ? where `id` = ?';
    const args: RdbValue[] = [
      track.name,
      track.path,
      track.durationMs,
      track.sizeBytes,
      track.order,
      track.enabled,
      track.volume,
      track.createdAt,
      track.updatedAt,
      track.id,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Delete fun delete(track: BgmTrackEntity)`
   */
  static async delete(context: Context, track: BgmTrack): Promise<void> {
    const sql: string = 'delete from `bgm_tracks` where `id` = ?';
    const args: RdbValue[] = [track.id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insertPool(pool: BgmPoolEntity)`
   */
  static async insertPool(context: Context, pool: BgmPool): Promise<void> {
    const sql: string = 'insert or replace into `bgm_pools` (`id`, `name`, `groupId`, `order`, `enabled`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      pool.id,
      pool.name,
      pool.groupId,
      pool.order,
      pool.enabled,
      pool.createdAt,
      pool.updatedAt,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Update fun updatePool(pool: BgmPoolEntity)`
   */
  static async updatePool(context: Context, pool: BgmPool): Promise<void> {
    const sql: string = 'update `bgm_pools` set `name` = ?, `groupId` = ?, `order` = ?, `enabled` = ?, `createdAt` = ?, `updatedAt` = ? where `id` = ?';
    const args: RdbValue[] = [
      pool.name,
      pool.groupId,
      pool.order,
      pool.enabled,
      pool.createdAt,
      pool.updatedAt,
      pool.id,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Update fun updatePools(pools: List<BgmPoolEntity>)`
   */
  static async updatePools(context: Context, pools: BgmPool[]): Promise<void> {
    const sql: string = 'update `bgm_pools` set `name` = ?, `groupId` = ?, `order` = ?, `enabled` = ?, `createdAt` = ?, `updatedAt` = ? where `id` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of pools) {
        const args: RdbValue[] = [
          item.name,
          item.groupId,
          item.order,
          item.enabled,
          item.createdAt,
          item.updatedAt,
          item.id,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.IGNORE) fun insertMembers(members: List<BgmPoolMember>)`
   */
  static async insertMembers(context: Context, members: BgmPoolMember[]): Promise<void> {
    const sql: string = 'insert or ignore into `bgm_pool_members` (`poolId`, `trackId`, `enabled`) values (?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of members) {
        const args: RdbValue[] = [
          item.poolId,
          item.trackId,
          item.enabled,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insertGroup(group: BgmPoolGroupEntity)`
   */
  static async insertGroup(context: Context, group: BgmPoolGroup): Promise<void> {
    const sql: string = 'insert or replace into `bgm_pool_groups` (`id`, `name`, `parentId`, `order`, `enabled`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      group.id,
      group.name,
      group.parentId,
      group.order,
      group.enabled,
      group.createdAt,
      group.updatedAt,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Update fun updateGroups(groups: List<BgmPoolGroupEntity>)`
   */
  static async updateGroups(context: Context, groups: BgmPoolGroup[]): Promise<void> {
    const sql: string = 'update `bgm_pool_groups` set `name` = ?, `parentId` = ?, `order` = ?, `enabled` = ?, `createdAt` = ?, `updatedAt` = ? where `id` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of groups) {
        const args: RdbValue[] = [
          item.name,
          item.parentId,
          item.order,
          item.enabled,
          item.createdAt,
          item.updatedAt,
          item.id,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Transaction suspend fun setMembers(poolId: String, trackIds: Set<String>)`
   *
   * 成员全量替换：保留既有成员的启用状态，新成员默认启用。
   * 上游是 `trackIds - current` / `current - trackIds` 两个集合差；
   * 这里用数组 + indexOf 实现同样的差集，顺序无关。
   */
  static async setMembers(context: Context, poolId: string, trackIds: Set<string>): Promise<void> {
    const current = await BgmPoolDao.getMembers(context, poolId);
    const currentIds: string[] = [];
    for (const member of current) {
      currentIds.push(member.trackId);
    }
    const toRemove: string[] = [];
    for (const id of currentIds) {
      if (!trackIds.has(id)) {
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
      await BgmPoolDao.removeMembers(context, poolId, toRemove);
    }
    if (toAdd.length > 0) {
      await BgmPoolDao.insertMembers(context, toAdd);
    }
  }

  /**
   * 上游 `@Transaction suspend fun saveSlots(poolSlots, groupSlots, now)`
   *
   * 一次拖动结束后的整表回写：池的（分组, 顺序）和分组的（父级, 顺序）各自全量重写。
   * 上游先按 id 取出分组实体再 copy 写回；本地直接按 id 逐条 UPDATE，结果一致。
   */
  static async saveSlots(context: Context, poolSlots: BgmSlotRow[], groupSlots: BgmSlotRow[],
    now: number): Promise<void> {
    await RdbQuery.inTransaction(context, async () => {
      for (const slot of poolSlots) {
        await BgmPoolDao.setPoolSlot(context, slot.id, slot.parentId, slot.order, now);
      }
      for (const slot of groupSlots) {
        await BgmPoolDao.setGroupParent(context, slot.id, slot.parentId, now);
      }
    });
  }

  /**
   * 上游 `@Delete suspend fun delete(track: BgmTrackEntity)` 的主键删除形式。
   *
   * Room 为 @Delete 生成的 SQL 就是 `DELETE FROM bgm_tracks WHERE id = ?`；
   * 仓储侧调用点只持有 id，因此直接用同一条语句，不必先查实体。
   */
  static async deleteById(context: Context, id: string): Promise<void> {
    const sql: string = 'DELETE FROM `bgm_tracks` WHERE `id` = ?';
    const args: RdbValue[] = [id];
    await RdbQuery.execute(context, sql, args);
  }

  private static readBgmPool(resultSet: relationalStore.ResultSet): BgmPool {
    return {
      id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id')),
      name: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name')),
      groupId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'groupId')),
      order: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'order')),
      enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled')),
      createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt')),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt')),
    };
  }
  private static readBgmPoolGroup(resultSet: relationalStore.ResultSet): BgmPoolGroup {
    return {
      id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id')),
      name: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name')),
      parentId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'parentId')),
      order: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'order')),
      enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled')),
      createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt')),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt')),
    };
  }
  private static readBgmPoolMember(resultSet: relationalStore.ResultSet): BgmPoolMember {
    return {
      poolId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'poolId')),
      trackId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'trackId')),
      enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled')),
    };
  }
  private static readBgmTrack(resultSet: relationalStore.ResultSet): BgmTrack {
    return {
      id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id')),
      name: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name')),
      path: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'path')),
      durationMs: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'durationMs')),
      sizeBytes: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'sizeBytes')),
      order: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'order')),
      enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled')),
      volume: RdbCodec.real(resultSet, RdbCodec.column(resultSet, 'volume')),
      createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt')),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt')),
    };
  }
}
