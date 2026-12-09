/**
 * 上游 `data/dao/VoicePoolDao.kt` 的本地等价物。
 *
 * 方法名、SQL 与参数顺序照上游逐条对齐；`Flow<T>` 在本平台没有对应能力，
 * 一律落成 `Promise<T>` 一次性读取（调用方需要持续观察时自己重查）。
 * 所有方法都要传 `Context`：本地不设全局单例，库句柄由 `RdbQuery` 统一持有。
 */
import { Context } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { RdbQuery, RdbValue } from '../repository/RdbQuery';
import { RdbCodec } from '../repository/RdbCodec';
import { VoicePool } from '../repository/VoicePoolRepository';
import { VoicePoolGroup } from '../repository/VoicePoolRepository';
import { VoicePoolMember } from '../repository/VoicePoolRepository';
import { SlotRow } from '../entities/SlotRow';

export class VoicePoolDao {
  /**
   * 上游 `@Query("SELECT * FROM voice_pools ORDER BY groupId, `order`, name COLLATE NOCASE")`
   * `suspend fun getAll(): List<VoicePoolEntity>`
   */
  static async getAll(context: Context): Promise<VoicePool[]> {
    const sql: string = 'SELECT * FROM voice_pools ORDER BY groupId, `order`, name COLLATE NOCASE';
    const resultSet = await RdbQuery.query(context, sql);
    const list: VoicePool[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(VoicePoolDao.readVoicePool(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM voice_pools WHERE enabled = 1 ORDER BY groupId, `order`, name COLLATE NOCASE")`
   * `suspend fun getEnabled(): List<VoicePoolEntity>`
   */
  static async getEnabled(context: Context): Promise<VoicePool[]> {
    const sql: string = 'SELECT * FROM voice_pools WHERE enabled = 1 ORDER BY groupId, `order`, name COLLATE NOCASE';
    const resultSet = await RdbQuery.query(context, sql);
    const list: VoicePool[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(VoicePoolDao.readVoicePool(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT COUNT(*) FROM voice_pools")`
   * `suspend fun count(): Int`
   */
  static async count(context: Context): Promise<number> {
    const sql: string = 'SELECT COUNT(*) FROM voice_pools';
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
   * 上游 `@Query("SELECT * FROM voice_pools WHERE name = :name LIMIT 1")`
   * `suspend fun getByName(name: String): VoicePoolEntity?`
   */
  static async getByName(context: Context, name: string): Promise<VoicePool | undefined> {
    const sql: string = 'SELECT * FROM voice_pools WHERE name = ? LIMIT 1';
    const args: RdbValue[] = [name];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return VoicePoolDao.readVoicePool(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("DELETE FROM voice_pools WHERE id = :id")`
   * `suspend fun deleteById(id: String)`
   */
  static async deleteById(context: Context, id: string): Promise<void> {
    const sql: string = 'DELETE FROM voice_pools WHERE id = ?';
    const args: RdbValue[] = [id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("SELECT * FROM voice_pool_members")`
   * `suspend fun getAllMembers(): List<VoicePoolMember>`
   */
  static async getAllMembers(context: Context): Promise<VoicePoolMember[]> {
    const sql: string = 'SELECT * FROM voice_pool_members';
    const resultSet = await RdbQuery.query(context, sql);
    const list: VoicePoolMember[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(VoicePoolDao.readVoicePoolMember(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM voice_pool_members WHERE poolId = :poolId")`
   * `suspend fun getMembers(poolId: String): List<VoicePoolMember>`
   */
  static async getMembers(context: Context, poolId: string): Promise<VoicePoolMember[]> {
    const sql: string = 'SELECT * FROM voice_pool_members WHERE poolId = ?';
    const args: RdbValue[] = [poolId];
    const resultSet = await RdbQuery.query(context, sql, args);
    const list: VoicePoolMember[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(VoicePoolDao.readVoicePoolMember(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("DELETE FROM voice_pool_members WHERE poolId = :poolId AND voiceId IN (:voiceIds)")`
   * `suspend fun removeMembers(poolId: String, voiceIds: List<String>)`
   */
  static async removeMembers(context: Context, poolId: string, voiceIds: string[]): Promise<void> {
    const voiceIdsPlaceholders: string = voiceIds.map(() => '?').join(', ');
    const sql: string = 'DELETE FROM voice_pool_members WHERE poolId = ? AND voiceId IN ' + '(' + voiceIdsPlaceholders + ')';
    const args: RdbValue[] = [poolId, ...voiceIds];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("DELETE FROM voice_pool_members WHERE poolId = :poolId")`
   * `suspend fun clearMembers(poolId: String)`
   */
  static async clearMembers(context: Context, poolId: string): Promise<void> {
    const sql: string = 'DELETE FROM voice_pool_members WHERE poolId = ?';
    const args: RdbValue[] = [poolId];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("UPDATE voice_pool_members SET enabled = :enabled WHERE poolId = :poolId AND voiceId = :voiceId")`
   * `suspend fun setMemberEnabled(poolId: String, voiceId: String, enabled: Boolean)`
   */
  static async setMemberEnabled(context: Context, poolId: string, voiceId: string, enabled: boolean): Promise<void> {
    const sql: string = 'UPDATE voice_pool_members SET enabled = ? WHERE poolId = ? AND voiceId = ?';
    const args: RdbValue[] = [enabled, poolId, voiceId];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("SELECT * FROM voice_pool_groups ORDER BY parentId, `order`, name COLLATE NOCASE")`
   * `suspend fun getGroups(): List<VoicePoolGroupEntity>`
   */
  static async getGroups(context: Context): Promise<VoicePoolGroup[]> {
    const sql: string = 'SELECT * FROM voice_pool_groups ORDER BY parentId, `order`, name COLLATE NOCASE';
    const resultSet = await RdbQuery.query(context, sql);
    const list: VoicePoolGroup[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(VoicePoolDao.readVoicePoolGroup(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  /**
   * 上游 `@Query("SELECT * FROM voice_pool_groups WHERE id = :id LIMIT 1")`
   * `suspend fun getGroup(id: String): VoicePoolGroupEntity?`
   */
  static async getGroup(context: Context, id: string): Promise<VoicePoolGroup | undefined> {
    const sql: string = 'SELECT * FROM voice_pool_groups WHERE id = ? LIMIT 1';
    const args: RdbValue[] = [id];
    const resultSet = await RdbQuery.query(context, sql, args);
    try {
      if (!resultSet.goToFirstRow()) {
        return undefined;
      }
      return VoicePoolDao.readVoicePoolGroup(resultSet);
    } finally {
      resultSet.close();
    }
  }

  /**
   * 上游 `@Query("SELECT COUNT(*) FROM voice_pool_groups WHERE parentId = :parentId")`
   * `suspend fun countChildren(parentId: String): Int`
   */
  static async countChildren(context: Context, parentId: string): Promise<number> {
    const sql: string = 'SELECT COUNT(*) FROM voice_pool_groups WHERE parentId = ?';
    const args: RdbValue[] = [parentId];
    const resultSet = await RdbQuery.query(context, sql, args);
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
   * 上游 `@Query("DELETE FROM voice_pool_groups WHERE id = :id")`
   * `suspend fun deleteGroupById(id: String)`
   */
  static async deleteGroupById(context: Context, id: string): Promise<void> {
    const sql: string = 'DELETE FROM voice_pool_groups WHERE id = ?';
    const args: RdbValue[] = [id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("UPDATE voice_pool_groups SET parentId = :parentId, updatedAt = :now WHERE id = :id")`
   * `suspend fun setGroupParent(id: String, parentId: String, now: Long)`
   */
  static async setGroupParent(context: Context, id: string, parentId: string, now: number): Promise<void> {
    const sql: string = 'UPDATE voice_pool_groups SET parentId = ?, updatedAt = ? WHERE id = ?';
    const args: RdbValue[] = [parentId, now, id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Query("UPDATE voice_pools SET groupId = :groupId, `order` = :order, updatedAt = :now WHERE id = :id")`
   * `suspend fun setPoolSlot(id: String, groupId: String, order: Int, now: Long)`
   */
  static async setPoolSlot(context: Context, id: string, groupId: string, order: number, now: number): Promise<void> {
    const sql: string = 'UPDATE voice_pools SET groupId = ?, `order` = ?, updatedAt = ? WHERE id = ?';
    const args: RdbValue[] = [groupId, order, now, id];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.IGNORE) fun insertIgnore(pool: VoicePoolEntity)`
   */
  static async insertIgnore(context: Context, pool: VoicePool): Promise<void> {
    const sql: string = 'insert or ignore into `voice_pools` (`id`, `name`, `groupId`, `groupName`, `order`, `enabled`, `isDefault`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      pool.id,
      pool.name,
      pool.groupId,
      pool.groupName,
      pool.order,
      pool.enabled,
      pool.isDefault,
      pool.createdAt,
      pool.updatedAt,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insert(pool: VoicePoolEntity)`
   */
  static async insert(context: Context, pool: VoicePool): Promise<void> {
    const sql: string = 'insert or replace into `voice_pools` (`id`, `name`, `groupId`, `groupName`, `order`, `enabled`, `isDefault`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?, ?, ?)';
    const args: RdbValue[] = [
      pool.id,
      pool.name,
      pool.groupId,
      pool.groupName,
      pool.order,
      pool.enabled,
      pool.isDefault,
      pool.createdAt,
      pool.updatedAt,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Update fun update(pool: VoicePoolEntity)`
   */
  static async update(context: Context, pool: VoicePool): Promise<void> {
    const sql: string = 'update `voice_pools` set `name` = ?, `groupId` = ?, `groupName` = ?, `order` = ?, `enabled` = ?, `isDefault` = ?, `createdAt` = ?, `updatedAt` = ? where `id` = ?';
    const args: RdbValue[] = [
      pool.name,
      pool.groupId,
      pool.groupName,
      pool.order,
      pool.enabled,
      pool.isDefault,
      pool.createdAt,
      pool.updatedAt,
      pool.id,
    ];
    await RdbQuery.execute(context, sql, args);
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.IGNORE) fun insertMembers(members: List<VoicePoolMember>)`
   */
  static async insertMembers(context: Context, members: VoicePoolMember[]): Promise<void> {
    const sql: string = 'insert or ignore into `voice_pool_members` (`poolId`, `voiceId`, `enabled`) values (?, ?, ?)';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of members) {
        const args: RdbValue[] = [
          item.poolId,
          item.voiceId,
          item.enabled,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Insert(onConflict = OnConflictStrategy.IGNORE) fun insertGroupIgnore(group: VoicePoolGroupEntity)`
   */
  static async insertGroupIgnore(context: Context, group: VoicePoolGroup): Promise<void> {
    const sql: string = 'insert or ignore into `voice_pool_groups` (`id`, `name`, `parentId`, `order`, `enabled`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?)';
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
   * 上游 `@Insert(onConflict = OnConflictStrategy.REPLACE) fun insertGroup(group: VoicePoolGroupEntity)`
   */
  static async insertGroup(context: Context, group: VoicePoolGroup): Promise<void> {
    const sql: string = 'insert or replace into `voice_pool_groups` (`id`, `name`, `parentId`, `order`, `enabled`, `createdAt`, `updatedAt`) values (?, ?, ?, ?, ?, ?, ?)';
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
   * 上游 `@Update fun updateGroups(groups: List<VoicePoolGroupEntity>)`
   */
  static async updateGroups(context: Context, groups: VoicePoolGroup[]): Promise<void> {
    const sql: string = 'update `voice_pool_groups` set `name` = ?, `parentId` = ?, `order` = ?, `enabled` = ?, `createdAt` = ?, `updatedAt` = ? where `id` = ?';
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
   * 上游 `@Update fun updatePools(pools: List<VoicePoolEntity>)`
   */
  static async updatePools(context: Context, pools: VoicePool[]): Promise<void> {
    const sql: string = 'update `voice_pools` set `name` = ?, `groupId` = ?, `groupName` = ?, `order` = ?, `enabled` = ?, `isDefault` = ?, `createdAt` = ?, `updatedAt` = ? where `id` = ?';
    await RdbQuery.inTransaction(context, async () => {
      for (const item of pools) {
        const args: RdbValue[] = [
          item.name,
          item.groupId,
          item.groupName,
          item.order,
          item.enabled,
          item.isDefault,
          item.createdAt,
          item.updatedAt,
          item.id,
        ];
        await RdbQuery.execute(context, sql, args);
      }
    });
  }

  /**
   * 上游 `@Transaction suspend fun setMembers(poolId: String, voiceIds: Set<String>)`
   *
   * 成员全量替换：保留既有成员的启用状态，新成员默认启用。
   * 上游是 `voiceIds - current` / `current - voiceIds` 两个集合差；
   * 这里用数组 + indexOf 实现同样的差集，顺序无关。
   */
  static async setMembers(context: Context, poolId: string, voiceIds: Set<string>): Promise<void> {
    const current = await VoicePoolDao.getMembers(context, poolId);
    const currentIds: string[] = [];
    for (const member of current) {
      currentIds.push(member.voiceId);
    }
    const toRemove: string[] = [];
    for (const id of currentIds) {
      if (!voiceIds.has(id)) {
        toRemove.push(id);
      }
    }
    const toAdd: VoicePoolMember[] = [];
    voiceIds.forEach((id: string): void => {
      if (currentIds.indexOf(id) < 0) {
        toAdd.push({ poolId: poolId, voiceId: id, enabled: true });
      }
    });
    if (toRemove.length > 0) {
      await VoicePoolDao.removeMembers(context, poolId, toRemove);
    }
    if (toAdd.length > 0) {
      await VoicePoolDao.insertMembers(context, toAdd);
    }
  }

  /**
   * 上游 `@Transaction suspend fun saveSlots(poolSlots, groupSlots, now)`
   *
   * 一次拖动结束后的整表回写：池的（分组, 顺序）和分组的（父级, 顺序）各自全量重写。
   * 上游对分组先按 id 取出实体、取不到就跳过；这里同样先取分组表再逐条比对。
   */
  static async saveSlots(context: Context, poolSlots: SlotRow[], groupSlots: SlotRow[],
    now: number): Promise<void> {
    await RdbQuery.inTransaction(context, async () => {
      for (const slot of poolSlots) {
        await VoicePoolDao.setPoolSlot(context, slot.id, slot.parentId, slot.order, now);
      }
      if (groupSlots.length > 0) {
        const groups = await VoicePoolDao.getGroups(context);
        const byId: Map<string, VoicePoolGroup> = new Map<string, VoicePoolGroup>();
        for (const group of groups) {
          byId.set(group.id, group);
        }
        for (const slot of groupSlots) {
          if (byId.get(slot.id) === undefined) {
            continue;
          }
          await VoicePoolDao.setGroupParent(context, slot.id, slot.parentId, now);
        }
      }
    });
  }

  private static readVoicePool(resultSet: relationalStore.ResultSet): VoicePool {
    return {
      id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id')),
      name: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name')),
      groupId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'groupId')),
      groupName: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'groupName')),
      order: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'order')),
      enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled')),
      isDefault: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'isDefault')),
      createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt')),
      updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt')),
    };
  }
  private static readVoicePoolGroup(resultSet: relationalStore.ResultSet): VoicePoolGroup {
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
  private static readVoicePoolMember(resultSet: relationalStore.ResultSet): VoicePoolMember {
    return {
      poolId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'poolId')),
      voiceId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'voiceId')),
      enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled')),
    };
  }
}
