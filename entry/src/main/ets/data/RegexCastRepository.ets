import { relationalStore } from '@kit.ArkData';
import { RdbStore } from './RdbStore';
import { RdbSchema } from './RdbSchema';
import { RdbCodec } from './RdbCodec';
import { PoolSlot, GroupSlot } from './VoicePoolRepository';

/**
 * 正则角色（规则 + 分组树）的仓储，逐条对应上游 `data/dao/RegexCastRuleDao.kt`：
 *   all / findEnabledForBook / insert / update / updateRules / delete / setEnabled
 *   getGroups / getGroup / getGroupByName / insertGroup / updateGroups
 *   setGroupEnabled / deleteGroupById / moveRulesOutOfGroup / moveChildGroupsOutOfGroup
 *
 * 两张表由 `RdbSchema.ets` 的 v19 批建出，逐列对齐上游 `RegexCastRule.kt` / `RegexCastGroup.kt`。
 * 查询 SQL 逐字照抄上游 @Query（含 order by 与 COLLATE NOCASE），
 * 与 `VoicePoolRepository` / `BgmPoolRepository` 保持同一套写法。
 *
 * 与声音池/背景音乐池不同，规则表的主键是自增整数（上游 `@PrimaryKey(autoGenerate = true)`），
 * 因为「正则角色」是用户随手加的一条条匹配规则，没有天然的稳定身份；
 * 分组表仍用 UUID 主键（上游如此），且 `(parentId, name)` 唯一。
 */

// ===== 声音池种类（上游 RegexCastRule 的 companion object 两常量） =====

/** 换音色念。 */
export const REGEX_CAST_POOL_ROLE: string = 'role';
/** 不念，改放配乐。 */
export const REGEX_CAST_POOL_BGM: string = 'bgm';

// ===== 实体接口，逐字段对齐上游 Room 实体 =====

/**
 * 上游 `RegexCastRule`：正文命中 `pattern` 时，换成别的音色念（role），
 * 或者不念、改放一段配乐（bgm）。
 */
export interface RegexCastRule {
  /** 自增主键，新建时为 0（上游 `id = 0` 表示未落库）。 */
  id: number;
  /** 只在列表认人，不参与匹配。 */
  name: string;
  /** 匹配串：`useRegex` 为真时按正则解释，否则按字面量。 */
  pattern: string;
  /** 是否按正则解释 `pattern`。 */
  useRegex: boolean;
  /** 声音池种类：`role` 换音色念 / `bgm` 放配乐。 */
  poolKind: string;
  /** 角色声音池 id（role）或背景音乐池 id（bgm），空 = 不限池。 */
  poolId: string;
  /** 池内条目 id：role 是音色 id、bgm 是配乐 id，空 = 池内随机。 */
  itemId: string;
  /** 变声器预设名，空 = 不变声；只对 role 有意义。 */
  voiceEffect: string;
  /** 所属分组 id，空 = 未分组。 */
  groupId: string;
  enabled: boolean;
  order: number;
  /** 只在这些书/书源里生效（包含匹配），空 = 不限。 */
  scope: string | undefined;
  /** 在这些书/书源里不生效（包含匹配），空 = 不限。 */
  excludeScope: string | undefined;
  createdAt: number;
  updatedAt: number;
}

/** 上游 `RegexCastGroup`：可嵌套分组，关掉等于整棵子树停用。 */
export interface RegexCastGroup {
  id: string;
  name: string;
  /** 父分组 id，空串 = 根层。 */
  parentId: string;
  order: number;
  enabled: boolean;
  createdAt: number;
  updatedAt: number;
}

/** 造一条空规则（上游 `RegexCastRule()` 的空构造，id = 0 表示未落库）。 */
export function regexCastRule(): RegexCastRule {
  return {
    id: 0,
    name: '',
    pattern: '',
    useRegex: true,
    poolKind: REGEX_CAST_POOL_ROLE,
    poolId: '',
    itemId: '',
    voiceEffect: '',
    groupId: '',
    enabled: true,
    order: 0,
    scope: undefined,
    excludeScope: undefined,
    createdAt: 0,
    updatedAt: 0
  };
}

/** 复制一条规则并覆盖若干字段（ArkTS 没有 data class copy，用函数表达）。 */
export function copyRegexCastRule(source: RegexCastRule): RegexCastRule {
  return {
    id: source.id,
    name: source.name,
    pattern: source.pattern,
    useRegex: source.useRegex,
    poolKind: source.poolKind,
    poolId: source.poolId,
    itemId: source.itemId,
    voiceEffect: source.voiceEffect,
    groupId: source.groupId,
    enabled: source.enabled,
    order: source.order,
    scope: source.scope,
    excludeScope: source.excludeScope,
    createdAt: source.createdAt,
    updatedAt: source.updatedAt
  };
}

export class RegexCastRepository {
  // ===== 规则 =====

  /** 上游 `all()`：全表按 order、id 排序（id 兜底保证同 order 时顺序稳定）。 */
  static async all(context: Context): Promise<RegexCastRule[]> {
    const sql = 'SELECT * FROM regex_cast_rules ORDER BY `order` ASC, id ASC';
    return RegexCastRepository.queryRules(context, sql, []);
  }

  /**
   * 上游 `findEnabledForBook(name, origin)`：取这本书启用的规则。
   *
   * 书级筛选口径逐字照抄上游 SQL：
   * - `scope` 为空不限；否则书名或书源名**包含** scope 串才生效；
   * - `excludeScope` 为空不限；否则书名与书源名都**不包含**它才生效。
   */
  static async findEnabledForBook(context: Context, name: string,
    origin: string): Promise<RegexCastRule[]> {
    const sql = 'SELECT * FROM regex_cast_rules WHERE enabled = 1 ' +
      "AND (scope IS NULL OR scope = '' OR scope LIKE '%' || ? || '%' OR scope LIKE '%' || ? || '%') " +
      "AND (excludeScope IS NULL OR excludeScope = '' OR (excludeScope NOT LIKE '%' || ? || '%' " +
      "AND excludeScope NOT LIKE '%' || ? || '%')) ORDER BY `order` ASC, id ASC";
    return RegexCastRepository.queryRules(context, sql, [name, origin, name, origin]);
  }

  /** 上游 `getRule(id)`：按主键取一条（上游没有这条，本地给编辑回读用）。 */
  static async getRule(context: Context, id: number): Promise<RegexCastRule | undefined> {
    const rows = await RegexCastRepository.queryRules(
      context, 'SELECT * FROM regex_cast_rules WHERE id = ?', [id]);
    return rows.length > 0 ? rows[0] : undefined;
  }

  /**
   * 上游 `insert`（OnConflictStrategy.REPLACE）：写入一条规则。
   *
   * id 为 0 时走自增插入并把新 id 回填到返回的规则上（上游靠 Room 的 `@PrimaryKey` 自动生成，
   * 界面存完立刻要拿 id 做列表 key，所以这里显式回查一次 last_insert_rowid）。
   */
  static async insert(context: Context, rule: RegexCastRule): Promise<number> {
    const store = await RegexCastRepository.store(context);
    const sql = 'INSERT OR REPLACE INTO regex_cast_rules ' +
      '(id, name, pattern, useRegex, poolKind, poolId, itemId, voiceEffect, groupId, enabled, ' +
      '`order`, scope, excludeScope, createdAt, updatedAt) ' +
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
    const args: relationalStore.ValueType[] = [
      rule.id, rule.name, rule.pattern, rule.useRegex ? 1 : 0, rule.poolKind, rule.poolId,
      rule.itemId, rule.voiceEffect, rule.groupId, rule.enabled ? 1 : 0, rule.order,
      RegexCastRepository.nullableText(rule.scope), RegexCastRepository.nullableText(rule.excludeScope),
      rule.createdAt, rule.updatedAt
    ];
    await store.executeSql(sql, args);
    if (rule.id !== 0) {
      return rule.id;
    }
    const resultSet = await store.querySql('SELECT last_insert_rowid() AS newId', []);
    try {
      if (resultSet.goToNextRow()) {
        return RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'newId'), 0);
      }
      return 0;
    } finally {
      resultSet.close();
    }
  }

  /** 上游 `update`：按 id 改一整行。 */
  static async update(context: Context, rule: RegexCastRule): Promise<void> {
    const store = await RegexCastRepository.store(context);
    const sql = 'UPDATE regex_cast_rules SET name = ?, pattern = ?, useRegex = ?, poolKind = ?, ' +
      'poolId = ?, itemId = ?, voiceEffect = ?, groupId = ?, enabled = ?, `order` = ?, ' +
      'scope = ?, excludeScope = ?, createdAt = ?, updatedAt = ? WHERE id = ?';
    const args: relationalStore.ValueType[] = [
      rule.name, rule.pattern, rule.useRegex ? 1 : 0, rule.poolKind, rule.poolId,
      rule.itemId, rule.voiceEffect, rule.groupId, rule.enabled ? 1 : 0, rule.order,
      RegexCastRepository.nullableText(rule.scope), RegexCastRepository.nullableText(rule.excludeScope),
      rule.createdAt, rule.updatedAt, rule.id
    ];
    await store.executeSql(sql, args);
  }

  /** 上游 `updateRules(List)`：拖拽排序后整批回写（一个事务，避免半截顺序）。 */
  static async updateRules(context: Context, rules: RegexCastRule[]): Promise<void> {
    if (rules.length === 0) {
      return;
    }
    const store = await RegexCastRepository.store(context);
    store.beginTransaction();
    try {
      for (let index = 0; index < rules.length; index++) {
        const rule = rules[index];
        if (rule === undefined) {
          continue;
        }
        await RegexCastRepository.update(context, rule);
      }
      store.commit();
    } catch (error) {
      store.rollBack();
      throw error as Error;
    }
  }

  /** 上游 `delete`：按 id 删一条规则。 */
  static async delete(context: Context, id: number): Promise<void> {
    const store = await RegexCastRepository.store(context);
    await store.executeSql('DELETE FROM regex_cast_rules WHERE id = ?', [id]);
  }

  /** 上游 `setEnabled(id, enabled)`。 */
  static async setEnabled(context: Context, id: number, enabled: boolean,
    now: number): Promise<void> {
    const store = await RegexCastRepository.store(context);
    await store.executeSql(
      'UPDATE regex_cast_rules SET enabled = ?, updatedAt = ? WHERE id = ?',
      [enabled ? 1 : 0, now, id]);
  }

  // ===== 分组 =====

  /** 上游 `getGroups()`：按 order、名字排序（不按 parentId 排，层级由 DFS 自己拉）。 */
  static async getGroups(context: Context): Promise<RegexCastGroup[]> {
    const sql = 'SELECT * FROM regex_cast_groups ORDER BY `order` ASC, name COLLATE NOCASE';
    return RegexCastRepository.queryGroups(context, sql, []);
  }

  /** 上游 `getGroup(id)`。 */
  static async getGroup(context: Context, id: string): Promise<RegexCastGroup | undefined> {
    const rows = await RegexCastRepository.queryGroups(
      context, 'SELECT * FROM regex_cast_groups WHERE id = ?', [id]);
    return rows.length > 0 ? rows[0] : undefined;
  }

  /** 上游 `getGroupByName(parentId, name)`：同父同名即同一个节点。 */
  static async getGroupByName(context: Context, parentId: string,
    name: string): Promise<RegexCastGroup | undefined> {
    const rows = await RegexCastRepository.queryGroups(
      context, 'SELECT * FROM regex_cast_groups WHERE parentId = ? AND name = ?',
      [parentId, name]);
    return rows.length > 0 ? rows[0] : undefined;
  }

  /** 上游 `insertGroup`（OnConflictStrategy.REPLACE）。 */
  static async insertGroup(context: Context, group: RegexCastGroup): Promise<void> {
    const store = await RegexCastRepository.store(context);
    const sql = 'INSERT OR REPLACE INTO regex_cast_groups ' +
      '(id, name, parentId, `order`, enabled, createdAt, updatedAt) VALUES (?, ?, ?, ?, ?, ?, ?)';
    await store.executeSql(sql, [
      group.id, group.name, group.parentId, group.order, group.enabled ? 1 : 0,
      group.createdAt, group.updatedAt
    ]);
  }

  /** 上游 `updateGroups(List)`：拖拽排序后整批回写（一个事务）。 */
  static async updateGroups(context: Context, groups: RegexCastGroup[]): Promise<void> {
    if (groups.length === 0) {
      return;
    }
    const store = await RegexCastRepository.store(context);
    store.beginTransaction();
    try {
      for (let index = 0; index < groups.length; index++) {
        const group = groups[index];
        if (group === undefined) {
          continue;
        }
        await RegexCastRepository.insertGroup(context, group);
      }
      store.commit();
    } catch (error) {
      store.rollBack();
      throw error as Error;
    }
  }

  /** 上游 `setGroupEnabled(id, enabled)`。 */
  static async setGroupEnabled(context: Context, id: string, enabled: boolean,
    now: number): Promise<void> {
    const store = await RegexCastRepository.store(context);
    await store.executeSql(
      'UPDATE regex_cast_groups SET enabled = ?, updatedAt = ? WHERE id = ?',
      [enabled ? 1 : 0, now, id]);
  }

  /** 上游 `deleteGroupById(id)`。 */
  static async deleteGroupById(context: Context, id: string): Promise<void> {
    const store = await RegexCastRepository.store(context);
    await store.executeSql('DELETE FROM regex_cast_groups WHERE id = ?', [id]);
  }

  /** 上游 `moveRulesOutOfGroup(from, to)`：分组解散时把规则接到上一层（规则本身不删）。 */
  static async moveRulesOutOfGroup(context: Context, from: string, to: string,
    now: number): Promise<void> {
    const store = await RegexCastRepository.store(context);
    await store.executeSql(
      'UPDATE regex_cast_rules SET groupId = ?, updatedAt = ? WHERE groupId = ?',
      [to, now, from]);
  }

  /** 上游 `moveChildGroupsOutOfGroup(from, to)`：子分组上提一级。 */
  static async moveChildGroupsOutOfGroup(context: Context, from: string, to: string,
    now: number): Promise<void> {
    const store = await RegexCastRepository.store(context);
    await store.executeSql(
      'UPDATE regex_cast_groups SET parentId = ?, updatedAt = ? WHERE parentId = ?',
      [to, now, from]);
  }

  /** 上游 `saveSlots(ruleSlots, groupSlots)`：拖拽落点整批回写（一个事务，两表一起改）。 */
  static async saveSlots(context: Context, ruleSlots: PoolSlot[], groupSlots: GroupSlot[],
    now: number): Promise<void> {
    const store = await RegexCastRepository.store(context);
    store.beginTransaction();
    try {
      for (let index = 0; index < ruleSlots.length; index++) {
        const slot = ruleSlots[index];
        if (slot === undefined) {
          continue;
        }
        const id = Number.parseInt(slot.id, 10);
        if (Number.isNaN(id)) {
          continue;
        }
        await store.executeSql(
          'UPDATE regex_cast_rules SET groupId = ?, `order` = ?, updatedAt = ? WHERE id = ?',
          [slot.groupId, slot.order, now, id]);
      }
      for (let index = 0; index < groupSlots.length; index++) {
        const slot = groupSlots[index];
        if (slot === undefined) {
          continue;
        }
        await store.executeSql(
          'UPDATE regex_cast_groups SET parentId = ?, `order` = ?, updatedAt = ? WHERE id = ?',
          [slot.parentId, slot.order, now, slot.id]);
      }
      store.commit();
    } catch (error) {
      store.rollBack();
      throw error as Error;
    }
  }

  // ===== 内部 =====

  /** 空串与纯空白都按「不限」处理，与 `regex_cast_rules.scope` 在库里的口径一致。 */
  private static nullableText(text: string | undefined): relationalStore.ValueType {
    if (text === undefined) {
      return null;
    }
    const trimmed = text.trim();
    return trimmed.length > 0 ? trimmed : null;
  }

  private static async queryRules(context: Context, sql: string,
    args: relationalStore.ValueType[]): Promise<RegexCastRule[]> {
    const result: RegexCastRule[] = [];
    const store = await RegexCastRepository.store(context);
    const resultSet = await store.querySql(sql, args);
    try {
      while (resultSet.goToNextRow()) {
        result.push({
          id: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'id'), 0),
          name: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'name'), ''),
          pattern: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'pattern'), ''),
          useRegex: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'useRegex'), true),
          poolKind: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'poolKind'),
            REGEX_CAST_POOL_ROLE),
          poolId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'poolId'), ''),
          itemId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'itemId'), ''),
          voiceEffect: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'voiceEffect'), ''),
          groupId: RdbCodec.text(resultSet, RdbCodec.column(resultSet, 'groupId'), ''),
          enabled: RdbCodec.boolean(resultSet, RdbCodec.column(resultSet, 'enabled'), true),
          order: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'order'), 0),
          scope: RegexCastRepository.readNullableText(resultSet, 'scope'),
          excludeScope: RegexCastRepository.readNullableText(resultSet, 'excludeScope'),
          createdAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'createdAt'), 0),
          updatedAt: RdbCodec.integer(resultSet, RdbCodec.column(resultSet, 'updatedAt'), 0)
        });
      }
    } finally {
      resultSet.close();
    }
    return result;
  }

  /** 读可空文本列：NULL 与空串都归「不限」（与写入侧的口径对齐）。 */
  private static readNullableText(resultSet: relationalStore.ResultSet,
    column: string): string | undefined {
    const value = RdbCodec.optionalText(resultSet, RdbCodec.column(resultSet, column));
    if (value === undefined || value.length === 0) {
      return undefined;
    }
    return value;
  }

  private static async queryGroups(context: Context, sql: string,
    args: relationalStore.ValueType[]): Promise<RegexCastGroup[]> {
    const result: RegexCastGroup[] = [];
    const store = await RegexCastRepository.store(context);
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

  private static async store(context: Context): Promise<relationalStore.RdbStore> {
    const store = await RdbStore.getStore(context);
    await RdbSchema.ensure(store);
    return store;
  }
}
