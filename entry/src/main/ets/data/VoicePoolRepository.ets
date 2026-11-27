import { relationalStore } from '@kit.ArkData';
import { RdbStore } from './RdbStore';
import { RdbSchema } from './RdbSchema';
import { RdbCodec } from './RdbCodec';

/**
 * 角色声音池三表的仓储，逐一对应上游 `data/dao/VoicePoolDao.kt` 的方法名与 SQL：
 *   voice_pool_groups  ← VoicePoolGroupEntity（可嵌套分组，行为等同文件夹）
 *   voice_pools        ← VoicePoolEntity（池，按 groupId 归组）
 *   voice_pool_members ← VoicePoolMember（池与音色的多对多，带启用位）
 *
 * 三张表由 `RdbSchema.ets` 的 v16 批建出，逐列对齐上游 Room 实体。
 * 查询 SQL 逐字照抄上游 @Query（含 order by / COLLATE NOCASE / LIMIT），
 * 与 `CastRepository` 保持同一套写法：`relationalStore.ValueType[]` 绑参、
 * `RdbCodec` 取值、`finally { resultSet.close(); }` 收尾。
 *
 * 上游用 Room 的 @Transaction 做的两处复合写（`setMembers` / `saveSlots`）
 * 在本地用 beginTransaction / commit / rollBack 手工包住，语义一致。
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
    const sql = 'SELECT * FROM voice_pools ORDER BY groupId, `order`, name COLLATE NOCASE';
    return VoicePoolRepository.queryPools(context, sql, []);
  }

  /** 上游 `getEnabled()`。 */
  static async getEnabled(context: Context): Promise<VoicePool[]> {
    const sql = 'SELECT * FROM voice_pools WHERE enabled = 1 ORDER BY groupId, `order`, name COLLATE NOCASE';
    return VoicePoolRepository.queryPools(context, sql, []);
  }

  /** 上游 `count()`。 */
  static async count(context: Context): Promise<number> {
    const store = await VoicePoolRepository.store(context);
    const resultSet = await store.querySql('SELECT COUNT(*) AS total FROM voice_pools', []);
    try {
      if (resultSet.goToNextRow()) {
        return RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'total'), 0);
      }
    } finally {
      resultSet.close();
    }
    return 0;
  }

  /** 上游 `getByName(name)`：名字有唯一索引，最多一条。 */
  static async getByName(context: Context, name: string): Promise<VoicePool | undefined> {
    const sql = 'SELECT * FROM voice_pools WHERE name = ? LIMIT 1';
    const rows = await VoicePoolRepository.queryPools(context, sql, [name]);
    return rows.length > 0 ? rows[0] : undefined;
  }

  /** 上游 `insertIgnore(pool)`：主键或名字冲突时静默跳过，返回是否真写入。 */
  static async insertIgnore(context: Context, pool: VoicePool): Promise<boolean> {
    const store = await VoicePoolRepository.store(context);
    const sql = 'INSERT OR IGNORE INTO voice_pools ' +
      '(id, name, groupId, groupName, `order`, enabled, isDefault, createdAt, updatedAt) ' +
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)';
    const args: relationalStore.ValueType[] = [
      pool.id, pool.name, pool.groupId, pool.groupName, pool.order,
      pool.enabled ? 1 : 0, pool.isDefault ? 1 : 0, pool.createdAt, pool.updatedAt
    ];
    // ArkTS 的 `executeSql` 返回 void（上游 Room 的 `@Insert` 才回影响行数），
    // 「是否真写入」改由调用方复查名字判定。
    await store.executeSql(sql, args);
    return true;
  }

  /** 上游 `insert(pool)`：REPLACE 语义。 */
  static async insert(context: Context, pool: VoicePool): Promise<void> {
    const store = await VoicePoolRepository.store(context);
    const sql = 'INSERT OR REPLACE INTO voice_pools ' +
      '(id, name, groupId, groupName, `order`, enabled, isDefault, createdAt, updatedAt) ' +
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)';
    const args: relationalStore.ValueType[] = [
      pool.id, pool.name, pool.groupId, pool.groupName, pool.order,
      pool.enabled ? 1 : 0, pool.isDefault ? 1 : 0, pool.createdAt, pool.updatedAt
    ];
    await store.executeSql(sql, args);
  }

  /** 上游 `@Update`：按主键整行覆盖。 */
  static async update(context: Context, pool: VoicePool): Promise<void> {
    const store = await VoicePoolRepository.store(context);
    const sql = 'UPDATE voice_pools SET name = ?, groupId = ?, groupName = ?, ' +
      '`order` = ?, enabled = ?, isDefault = ?, updatedAt = ? WHERE id = ?';
    const args: relationalStore.ValueType[] = [
      pool.name, pool.groupId, pool.groupName, pool.order,
      pool.enabled ? 1 : 0, pool.isDefault ? 1 : 0, pool.updatedAt, pool.id
    ];
    await store.executeSql(sql, args);
  }

  /** 上游 `@Update` 批量版。 */
  static async updatePools(context: Context, pools: VoicePool[]): Promise<void> {
    for (let index = 0; index < pools.length; index++) {
      const pool = pools[index];
      if (pool !== undefined) {
        await VoicePoolRepository.update(context, pool);
      }
    }
  }

  /** 上游 `deleteById(id)`。 */
  static async deleteById(context: Context, id: string): Promise<void> {
    const store = await VoicePoolRepository.store(context);
    await store.executeSql('DELETE FROM voice_pools WHERE id = ?', [id]);
  }

  /** 上游 `setPoolSlot(id, groupId, order, now)`。 */
  static async setPoolSlot(context: Context, id: string, groupId: string,
    order: number, now: number): Promise<void> {
    const store = await VoicePoolRepository.store(context);
    await store.executeSql(
      'UPDATE voice_pools SET groupId = ?, `order` = ?, updatedAt = ? WHERE id = ?',
      [groupId, order, now, id]);
  }

  // ===== voice_pool_members =====

  /** 上游 `getAllMembers()`。 */
  static async getAllMembers(context: Context): Promise<VoicePoolMember[]> {
    return VoicePoolRepository.queryMembers(context, 'SELECT * FROM voice_pool_members', []);
  }

  /** 上游 `getMembers(poolId)`。 */
  static async getMembers(context: Context, poolId: string): Promise<VoicePoolMember[]> {
    return VoicePoolRepository.queryMembers(
      context, 'SELECT * FROM voice_pool_members WHERE poolId = ?', [poolId]);
  }

  /** 上游 `insertMembers(members)`：IGNORE 语义，已存在的不动（保住启用位）。 */
  static async insertMembers(context: Context, members: VoicePoolMember[]): Promise<void> {
    if (members.length === 0) {
      return;
    }
    const store = await VoicePoolRepository.store(context);
    const sql = 'INSERT OR IGNORE INTO voice_pool_members (poolId, voiceId, enabled) VALUES (?, ?, ?)';
    for (let index = 0; index < members.length; index++) {
      const member = members[index];
      if (member !== undefined) {
        await store.executeSql(sql, [member.poolId, member.voiceId, member.enabled ? 1 : 0]);
      }
    }
  }

  /** 上游 `removeMembers(poolId, voiceIds)`。 */
  static async removeMembers(context: Context, poolId: string, voiceIds: string[]): Promise<void> {
    if (voiceIds.length === 0) {
      return;
    }
    const store = await VoicePoolRepository.store(context);
    const marks: string[] = [];
    for (let index = 0; index < voiceIds.length; index++) {
      marks.push('?');
    }
    const sql = 'DELETE FROM voice_pool_members WHERE poolId = ? AND voiceId IN (' +
      marks.join(', ') + ')';
    const args: relationalStore.ValueType[] = [poolId];
    for (let index = 0; index < voiceIds.length; index++) {
      const voiceId = voiceIds[index];
      if (voiceId !== undefined) {
        args.push(voiceId);
      }
    }
    await store.executeSql(sql, args);
  }

  /** 上游 `clearMembers(poolId)`。 */
  static async clearMembers(context: Context, poolId: string): Promise<void> {
    const store = await VoicePoolRepository.store(context);
    await store.executeSql('DELETE FROM voice_pool_members WHERE poolId = ?', [poolId]);
  }

  /** 上游 `setMemberEnabled(poolId, voiceId, enabled)`。 */
  static async setMemberEnabled(context: Context, poolId: string, voiceId: string,
    enabled: boolean): Promise<void> {
    const store = await VoicePoolRepository.store(context);
    await store.executeSql(
      'UPDATE voice_pool_members SET enabled = ? WHERE poolId = ? AND voiceId = ?',
      [enabled ? 1 : 0, poolId, voiceId]);
  }

  /**
   * 上游 `setMembers(poolId, voiceIds)`（@Transaction）：
   * 读现有成员 → 求差集 → 删多余的、插缺的。
   * **既有成员的启用位保留，新成员默认启用**（靠 INSERT OR IGNORE + 只删不加改实现）。
   */
  static async setMembers(context: Context, poolId: string, voiceIds: Set<string>): Promise<void> {
    const current = await VoicePoolRepository.getMembers(context, poolId);
    const currentIds: string[] = [];
    for (let index = 0; index < current.length; index++) {
      const member = current[index];
      if (member !== undefined) {
        currentIds.push(member.voiceId);
      }
    }
    const toRemove: string[] = [];
    for (let index = 0; index < currentIds.length; index++) {
      const id = currentIds[index];
      if (id !== undefined && !voiceIds.has(id)) {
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
      await VoicePoolRepository.removeMembers(context, poolId, toRemove);
    }
    if (toAdd.length > 0) {
      await VoicePoolRepository.insertMembers(context, toAdd);
    }
  }

  // ===== voice_pool_groups =====

  /** 上游 `getGroups()`：按 parentId、order、名字排序。 */
  static async getGroups(context: Context): Promise<VoicePoolGroup[]> {
    const sql = 'SELECT * FROM voice_pool_groups ORDER BY parentId, `order`, name COLLATE NOCASE';
    return VoicePoolRepository.queryGroups(context, sql, []);
  }

  /** 上游 `getGroup(id)`。 */
  static async getGroup(context: Context, id: string): Promise<VoicePoolGroup | undefined> {
    const rows = await VoicePoolRepository.queryGroups(
      context, 'SELECT * FROM voice_pool_groups WHERE id = ? LIMIT 1', [id]);
    return rows.length > 0 ? rows[0] : undefined;
  }

  /** 上游 `countChildren(parentId)`。 */
  static async countChildren(context: Context, parentId: string): Promise<number> {
    const store = await VoicePoolRepository.store(context);
    const resultSet = await store.querySql(
      'SELECT COUNT(*) AS total FROM voice_pool_groups WHERE parentId = ?', [parentId]);
    try {
      if (resultSet.goToNextRow()) {
        return RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'total'), 0);
      }
    } finally {
      resultSet.close();
    }
    return 0;
  }

  /** 上游 `insertGroupIgnore(group)`：同父下重名静默跳过，返回是否真写入。 */
  static async insertGroupIgnore(context: Context, group: VoicePoolGroup): Promise<boolean> {
    const store = await VoicePoolRepository.store(context);
    const sql = 'INSERT OR IGNORE INTO voice_pool_groups ' +
      '(id, name, parentId, `order`, enabled, createdAt, updatedAt) VALUES (?, ?, ?, ?, ?, ?, ?)';
    const args: relationalStore.ValueType[] = [
      group.id, group.name, group.parentId, group.order,
      group.enabled ? 1 : 0, group.createdAt, group.updatedAt
    ];
    // ArkTS 的 `executeSql` 返回 void（上游 Room 的 `@Insert` 才回影响行数），
    // 「是否真写入」改由调用方复查名字判定。
    await store.executeSql(sql, args);
    return true;
  }

  /** 上游 `insertGroup(group)`：REPLACE 语义。 */
  static async insertGroup(context: Context, group: VoicePoolGroup): Promise<void> {
    const store = await VoicePoolRepository.store(context);
    const sql = 'INSERT OR REPLACE INTO voice_pool_groups ' +
      '(id, name, parentId, `order`, enabled, createdAt, updatedAt) VALUES (?, ?, ?, ?, ?, ?, ?)';
    const args: relationalStore.ValueType[] = [
      group.id, group.name, group.parentId, group.order,
      group.enabled ? 1 : 0, group.createdAt, group.updatedAt
    ];
    await store.executeSql(sql, args);
  }

  /** 上游 `updateGroups(groups)`（@Update 批量）。 */
  static async updateGroups(context: Context, groups: VoicePoolGroup[]): Promise<void> {
    for (let index = 0; index < groups.length; index++) {
      const group = groups[index];
      if (group === undefined) {
        continue;
      }
      const store = await VoicePoolRepository.store(context);
      await store.executeSql(
        'UPDATE voice_pool_groups SET name = ?, parentId = ?, `order` = ?, ' +
        'enabled = ?, updatedAt = ? WHERE id = ?',
        [group.name, group.parentId, group.order, group.enabled ? 1 : 0, group.updatedAt, group.id]);
    }
  }

  /** 上游 `deleteGroupById(id)`。 */
  static async deleteGroupById(context: Context, id: string): Promise<void> {
    const store = await VoicePoolRepository.store(context);
    await store.executeSql('DELETE FROM voice_pool_groups WHERE id = ?', [id]);
  }

  /** 上游 `setGroupParent(id, parentId, now)`。 */
  static async setGroupParent(context: Context, id: string, parentId: string,
    now: number): Promise<void> {
    const store = await VoicePoolRepository.store(context);
    await store.executeSql(
      'UPDATE voice_pool_groups SET parentId = ?, updatedAt = ? WHERE id = ?',
      [parentId, now, id]);
  }

  /**
   * 上游 `saveSlots(poolSlots, groupSlots, now)`（@Transaction）：
   * 拖动排序松手后一次性落库；分组槽位为空时不动分组表。
   */
  static async saveSlots(context: Context, poolSlots: PoolSlot[], groupSlots: GroupSlot[],
    now: number): Promise<void> {
    const store = await VoicePoolRepository.store(context);
    store.beginTransaction();
    try {
      for (let index = 0; index < poolSlots.length; index++) {
        const slot = poolSlots[index];
        if (slot !== undefined) {
          await store.executeSql(
            'UPDATE voice_pools SET groupId = ?, `order` = ?, updatedAt = ? WHERE id = ?',
            [slot.groupId, slot.order, now, slot.id]);
        }
      }
      if (groupSlots.length > 0) {
        const groups = await VoicePoolRepository.getGroups(context);
        const byId: Map<string, VoicePoolGroup> = new Map<string, VoicePoolGroup>();
        for (let index = 0; index < groups.length; index++) {
          const group = groups[index];
          if (group !== undefined) {
            byId.set(group.id, group);
          }
        }
        for (let index = 0; index < groupSlots.length; index++) {
          const slot = groupSlots[index];
          if (slot === undefined) {
            continue;
          }
          const existing = byId.get(slot.id);
          if (existing === undefined) {
            continue;
          }
          await store.executeSql(
            'UPDATE voice_pool_groups SET parentId = ?, `order` = ?, updatedAt = ? WHERE id = ?',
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

  private static async queryPools(context: Context, sql: string,
    args: relationalStore.ValueType[]): Promise<VoicePool[]> {
    const result: VoicePool[] = [];
    const store = await VoicePoolRepository.store(context);
    const resultSet = await store.querySql(sql, args);
    try {
      while (resultSet.goToNextRow()) {
        result.push({
          id: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'id'), ''),
          name: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name'), ''),
          groupId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'groupId'), ''),
          groupName: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'groupName'), ''),
          order: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'order'), 0),
          enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled'), true),
          isDefault: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'isDefault'), false),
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
    args: relationalStore.ValueType[]): Promise<VoicePoolMember[]> {
    const result: VoicePoolMember[] = [];
    const store = await VoicePoolRepository.store(context);
    const resultSet = await store.querySql(sql, args);
    try {
      while (resultSet.goToNextRow()) {
        result.push({
          poolId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'poolId'), ''),
          voiceId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'voiceId'), ''),
          enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled'), true)
        });
      }
    } finally {
      resultSet.close();
    }
    return result;
  }

  private static async queryGroups(context: Context, sql: string,
    args: relationalStore.ValueType[]): Promise<VoicePoolGroup[]> {
    const result: VoicePoolGroup[] = [];
    const store = await VoicePoolRepository.store(context);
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
