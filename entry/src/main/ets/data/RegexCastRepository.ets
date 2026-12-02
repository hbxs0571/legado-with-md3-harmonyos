import { RegexCastRuleDao } from './dao/RegexCastRuleDao';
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
    return RegexCastRuleDao.all(context);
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
    return RegexCastRuleDao.findEnabledForBook(context, name, origin);
  }

  /** 按主键取一条（上游 DAO 没有这条，本地给编辑回读用）。 */
  static async getRule(context: Context, id: number): Promise<RegexCastRule | undefined> {
    return RegexCastRuleDao.getRule(context, id);
  }

  /**
   * 上游 `insert`（OnConflictStrategy.REPLACE）：写入一条规则，返回落库后的 id。
   *
   * id 为 0 时走自增插入并把新 id 回读出来（上游靠 Room 的 `@PrimaryKey` 自动生成，
   * 界面存完立刻要拿 id 做列表 key）。
   */
  static async insert(context: Context, rule: RegexCastRule): Promise<number> {
    return RegexCastRuleDao.insertReturningId(context, RegexCastRepository.normalize(rule));
  }

  /** 上游 `update`：按 id 改一整行。 */
  static async update(context: Context, rule: RegexCastRule): Promise<void> {
    await RegexCastRuleDao.update(context, RegexCastRepository.normalize(rule));
  }

  /** 上游 `updateRules(List)`：拖拽排序后整批回写（一个事务，避免半截顺序）。 */
  static async updateRules(context: Context, rules: RegexCastRule[]): Promise<void> {
    if (rules.length === 0) {
      return;
    }
    await RegexCastRuleDao.updateRules(context, rules.map((rule: RegexCastRule) =>
      RegexCastRepository.normalize(rule)));
  }

  /** 按 id 删一条规则（上游 `delete(rule)` 收整条实体，本地入口只有 id）。 */
  static async delete(context: Context, id: number): Promise<void> {
    await RegexCastRuleDao.deleteById(context, id);
  }

  /** 上游 `setEnabled(id, enabled)`：只改开关，不动 `updatedAt`。 */
  static async setEnabled(context: Context, id: number, enabled: boolean): Promise<void> {
    await RegexCastRuleDao.setEnabled(context, id, enabled);
  }

  // ===== 分组 =====

  /** 上游 `getGroups()`：按 order、名字排序（不按 parentId 排，层级由 DFS 自己拉）。 */
  static async getGroups(context: Context): Promise<RegexCastGroup[]> {
    return RegexCastRuleDao.getGroups(context);
  }

  /** 上游 `getGroup(id)`。 */
  static async getGroup(context: Context, id: string): Promise<RegexCastGroup | undefined> {
    return RegexCastRuleDao.getGroup(context, id);
  }

  /** 上游 `getGroupByName(parentId, name)`：同父同名即同一个节点。 */
  static async getGroupByName(context: Context, parentId: string,
    name: string): Promise<RegexCastGroup | undefined> {
    return RegexCastRuleDao.getGroupByName(context, parentId, name);
  }

  /** 上游 `insertGroup`（OnConflictStrategy.REPLACE）。 */
  static async insertGroup(context: Context, group: RegexCastGroup): Promise<void> {
    await RegexCastRuleDao.insertGroup(context, group);
  }

  /** 上游 `updateGroups(List)`：拖拽排序后整批回写（一个事务）。 */
  static async updateGroups(context: Context, groups: RegexCastGroup[]): Promise<void> {
    if (groups.length === 0) {
      return;
    }
    await RegexCastRuleDao.updateGroups(context, groups);
  }

  /** 上游 `setGroupEnabled(id, enabled)`：只改开关，不动 `updatedAt`。 */
  static async setGroupEnabled(context: Context, id: string, enabled: boolean): Promise<void> {
    await RegexCastRuleDao.setGroupEnabled(context, id, enabled);
  }

  /** 上游 `deleteGroupById(id)`。 */
  static async deleteGroupById(context: Context, id: string): Promise<void> {
    await RegexCastRuleDao.deleteGroupById(context, id);
  }

  /** 上游 `moveRulesOutOfGroup(from, to)`：分组解散时把规则接到上一层（规则本身不删）。 */
  static async moveRulesOutOfGroup(context: Context, from: string, to: string): Promise<void> {
    await RegexCastRuleDao.moveRulesOutOfGroup(context, from, to);
  }

  /** 上游 `moveChildGroupsOutOfGroup(from, to)`：子分组上提一级。 */
  static async moveChildGroupsOutOfGroup(context: Context, from: string,
    to: string): Promise<void> {
    await RegexCastRuleDao.moveChildGroupsOutOfGroup(context, from, to);
  }

  /**
   * 上游 `saveSlots(ruleSlots, groupSlots)`：拖拽落点整批回写。
   *
   * 与上游同一做法——取全表建 id 索引，按落点 copy 出新实体再整批 update；
   * 只认这次列表里出现的行，收起的子树原样不动。两表各一个事务。
   */
  static async saveSlots(context: Context, ruleSlots: PoolSlot[],
    groupSlots: GroupSlot[]): Promise<void> {
    if (ruleSlots.length > 0) {
      const rules = await RegexCastRuleDao.all(context);
      const byId: Map<string, RegexCastRule> = new Map<string, RegexCastRule>();
      rules.forEach((rule: RegexCastRule) => byId.set(rule.id.toString(), rule));
      const updated: RegexCastRule[] = [];
      ruleSlots.forEach((slot: PoolSlot) => {
        const source = byId.get(slot.id);
        if (source === undefined) {
          return;
        }
        const copy = copyRegexCastRule(source);
        copy.groupId = slot.groupId;
        copy.order = slot.order;
        updated.push(copy);
      });
      if (updated.length > 0) {
        await RegexCastRuleDao.updateRules(context, updated);
      }
    }
    if (groupSlots.length > 0) {
      const groups = await RegexCastRuleDao.getGroups(context);
      const byId: Map<string, RegexCastGroup> = new Map<string, RegexCastGroup>();
      groups.forEach((group: RegexCastGroup) => byId.set(group.id, group));
      const updated: RegexCastGroup[] = [];
      groupSlots.forEach((slot: GroupSlot) => {
        const source = byId.get(slot.id);
        if (source === undefined) {
          return;
        }
        updated.push({
          id: source.id,
          name: source.name,
          parentId: slot.parentId,
          order: slot.order,
          enabled: source.enabled,
          createdAt: source.createdAt,
          updatedAt: source.updatedAt
        });
      });
      if (updated.length > 0) {
        await RegexCastRuleDao.updateGroups(context, updated);
      }
    }
  }

  // ===== 内部 =====

  /**
   * 空串与纯空白都按「不限」处理，与 `regex_cast_rules.scope` 在库里的口径一致。
   *
   * 上游 `RegexCastRule.scope` 是 `String?`，Room 原样存；本地历史上把空串折成 NULL，
   * 保持这个口径不变（老数据里两种写法都存在，读侧 `readNullableText` 也一并兜住）。
   */
  private static normalize(rule: RegexCastRule): RegexCastRule {
    const copy = copyRegexCastRule(rule);
    copy.scope = RegexCastRepository.nullableText(rule.scope);
    copy.excludeScope = RegexCastRepository.nullableText(rule.excludeScope);
    return copy;
  }

  private static nullableText(text: string | undefined): string | undefined {
    if (text === undefined) {
      return undefined;
    }
    const trimmed = text.trim();
    return trimmed.length > 0 ? trimmed : undefined;
  }
}
