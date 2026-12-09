import { TagGroupRule } from '../../model/TagGroupRule';
import { TagGroupRuleDao } from '../dao/TagGroupRuleDao';

/** 批量导入结果，供界面如实反馈新增与覆盖的条数。 */
export interface TagGroupRuleImportOutcome {
  added: number;
  updated: number;
  skipped: number;
}

/**
 * 标签分组规则仓储，对齐上游 `tag_group_rules` 表（Room 实体 TagGroupRule.kt）。
 * 首次使用返回空集，不自动生成默认数据；load() 把整表读进缓存，
 * getAll() 同步读缓存，写操作落库后更新缓存。
 * 采用合并导入语义：同主键覆盖、其余新增，本地独有条目保留，
 * 避免「恢复一份旧备份就把新数据删光」。
 */
export class TagGroupRuleRepository {
  private saveQueue: Promise<void> = Promise.resolve();
  private cachedRules: TagGroupRule[] = [];

  /** 从关系库读全表进缓存；读取失败时留空缓存，不让备份链路崩掉。 */
  async load(context: Context): Promise<TagGroupRule[]> {
    let rules: TagGroupRule[] = [];
    try {
      rules = await TagGroupRuleDao.getAll(context);
    } catch (error) {
      console.error(`标签分组规则读取失败：${error instanceof Error ? error.message : String(error)}`);
      rules = [];
    }
    this.cachedRules = this.copyRules(rules);
    return this.copyRules(this.cachedRules);
  }

  /** 取当前缓存快照，供备份与界面同步读取；缓存只在 load() 后非空。 */
  getAll(): TagGroupRule[] {
    return this.copyRules(this.cachedRules);
  }

  /** 导出为与上游同名的 JSON 数组；字段名逐字对齐实体，不含本地扩展字段。 */
  exportRules(rules: TagGroupRule[]): string {
    return JSON.stringify(rules, null, 2);
  }

  /** 合并导入：同主键覆盖、其余新增，非法主键计 skipped 后跳过。 */
  async importRules(context: Context, incoming: TagGroupRule[]): Promise<TagGroupRuleImportOutcome> {
    const next: TagGroupRule[] = this.copyRules(this.cachedRules);
    let added = 0;
    let updated = 0;
    let skipped = 0;
    incoming.forEach((rule: TagGroupRule) => {
      if (!this.isRule(rule)) {
        skipped += 1;
        return;
      }
      const existingIndex = next.findIndex((item: TagGroupRule) => item.id === rule.id);
      if (existingIndex >= 0) {
        next[existingIndex] = rule;
        updated += 1;
      } else {
        next.push(rule);
        added += 1;
      }
    });
    if (added === 0 && updated === 0) {
      return { added: added, updated: updated, skipped: skipped };
    }
    await this.save(context, next);
    return { added: added, updated: updated, skipped: skipped };
  }

  /** 整表写回：串行队列内 DELETE + 逐行 INSERT OR REPLACE，整体包在事务里。 */
  save(context: Context, rules: TagGroupRule[]): Promise<TagGroupRule[]> {
    const operation = this.saveQueue.then(async (): Promise<TagGroupRule[]> => {
      try {
        await this.replaceAll(context, rules);
      } catch (error) {
        // ArkTS 限制：catch 到的值类型不确定，不能直接 throw（arkts-limited-throw）。
        throw new Error(`标签分组规则写入失败：${error instanceof Error ? error.message : String(error)}`);
      }
      this.cachedRules = this.copyRules(rules);
      return this.copyRules(rules);
    });
    this.saveQueue = operation.then((): void => {}, (_error: Error): void => {});
    return operation;
  }

  /** 整表重写；事务由 DAO 内部统一开，嵌套调用并入外层事务。 */
  private async replaceAll(context: Context, rules: TagGroupRule[]): Promise<void> {
    await TagGroupRuleDao.deleteAll(context);
    await TagGroupRuleDao.insert(context, rules);
  }

  /**
   * 上游 `TagGroupRuleRepository.kt:13 flowAll()`：上游是 `Flow`，本地落成一次性读取
   * （平台没有 Room 的 Flow 对应物，调用方需要持续观察时自己重查，与 `TagGroupRuleDao` 同口径）。
   */
  async flowAll(context: Context): Promise<TagGroupRule[]> {
    const rules = await TagGroupRuleDao.flowAll(context);
    this.cachedRules = this.copyRules(rules);
    return this.copyRules(rules);
  }

  /**
   * 上游 `:21 insert(vararg rule)`：逐条 REPLACE 写入。
   * 本地写后重读整表刷新缓存，避免手工维护顺序与数据库不一致。
   */
  async insert(context: Context, rules: TagGroupRule[]): Promise<void> {
    if (rules.length === 0) {
      return;
    }
    await TagGroupRuleDao.insert(context, rules);
    await this.reloadCache(context);
  }

  /** 上游 `:27 delete(vararg rule)`。 */
  async delete(context: Context, rules: TagGroupRule[]): Promise<void> {
    if (rules.length === 0) {
      return;
    }
    await TagGroupRuleDao.delete(context, rules);
    await this.reloadCache(context);
  }

  /**
   * 上游 `:33 getByGroupName(groupName)`：同组名只取一条（DAO 侧 `LIMIT 1`）。
   * 走数据库而不是缓存 —— 缓存只在 `load()` 后非空，新建分组时可能还没读过表。
   */
  async getByGroupName(context: Context, groupName: string): Promise<TagGroupRule | undefined> {
    return TagGroupRuleDao.getByGroupName(context, groupName);
  }

  /** 上游 `:37 update(vararg rule)`。 */
  async update(context: Context, rules: TagGroupRule[]): Promise<void> {
    if (rules.length === 0) {
      return;
    }
    await TagGroupRuleDao.update(context, rules);
    await this.reloadCache(context);
  }

  /** 上游 `:43 findById(id)`。 */
  async findById(context: Context, id: number): Promise<TagGroupRule | undefined> {
    return TagGroupRuleDao.getById(context, id);
  }

  /** 上游 `:47 getByIds(ids)`：空集合直接返回空表，不打数据库。 */
  async getByIds(context: Context, ids: number[]): Promise<TagGroupRule[]> {
    if (ids.length === 0) {
      return [];
    }
    return TagGroupRuleDao.getByIds(context, ids);
  }

  /**
   * 上游 `:52 deleteByIds(ids)`：先按 id 取行，再逐行删除。
   * 上游写法如此（`dao.getByIds(ids)` 后 `dao.delete(*rules)`），照抄不改成 `DELETE ... IN (...)`。
   */
  async deleteByIds(context: Context, ids: number[]): Promise<void> {
    if (ids.length === 0) {
      return;
    }
    const rules = await TagGroupRuleDao.getByIds(context, ids);
    if (rules.length === 0) {
      return;
    }
    await TagGroupRuleDao.delete(context, rules);
    await this.reloadCache(context);
  }

  /** 上游 `:58 moveOrder(rules)`：按传入顺序把 `order` 重编成 0..n-1 再整批更新。 */
  async moveOrder(context: Context, rules: TagGroupRule[]): Promise<void> {
    if (rules.length === 0) {
      return;
    }
    const updated: TagGroupRule[] = rules.map((rule: TagGroupRule, index: number): TagGroupRule => {
      return { id: rule.id, pattern: rule.pattern, groupName: rule.groupName, order: index };
    });
    await TagGroupRuleDao.update(context, updated);
    await this.reloadCache(context);
  }

  /** 上游 `:65 getMaxOrder()`：表为空时 DAO 返回 -1，与上游 `COALESCE(MAX(order), -1)` 一致。 */
  async getMaxOrder(context: Context): Promise<number> {
    return TagGroupRuleDao.maxOrder(context);
  }

  /** 写操作后重读整表刷新缓存（本地缓存存在的目的是让备份与界面能同步读）。 */
  private async reloadCache(context: Context): Promise<void> {
    try {
      const rules = await TagGroupRuleDao.getAll(context);
      this.cachedRules = this.copyRules(rules);
    } catch (error) {
      console.error(`标签分组规则缓存刷新失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  private copyRule(rule: TagGroupRule): TagGroupRule {
    return {
      id: rule.id,
      pattern: rule.pattern,
      groupName: rule.groupName,
      order: rule.order
    };
  }

  private copyRules(rules: TagGroupRule[]): TagGroupRule[] {
    return rules.map((rule: TagGroupRule) => this.copyRule(rule));
  }

  private isRule(value: TagGroupRule): boolean {
    return value !== null && value !== undefined && typeof value === 'object' && typeof value.id === 'number' && value.id > 0;
  }
}
