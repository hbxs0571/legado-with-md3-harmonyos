import { HighlightTagRule } from '../../model/HighlightTagRule';
import { HighlightTagRuleDao } from '../dao/HighlightTagRuleDao';

/** 批量导入结果，供界面如实反馈新增与覆盖的条数。 */
export interface HighlightTagRuleImportOutcome {
  added: number;
  updated: number;
  skipped: number;
}

/**
 * 高亮标签规则仓储，对齐上游 `highlight_tag_rules` 表（Room 实体 HighlightTagRule.kt）。
 * 首次使用返回空集，不自动生成默认数据；load() 把整表读进缓存，
 * getAll() 同步读缓存，写操作落库后更新缓存。
 * 采用合并导入语义：同主键覆盖、其余新增，本地独有条目保留，
 * 避免「恢复一份旧备份就把新数据删光」。
 */
export class HighlightTagRuleRepository {
  private saveQueue: Promise<void> = Promise.resolve();
  private cachedRules: HighlightTagRule[] = [];

  /** 从关系库读全表进缓存；读取失败时留空缓存，不让备份链路崩掉。 */
  async load(context: Context): Promise<HighlightTagRule[]> {
    let rules: HighlightTagRule[] = [];
    try {
      rules = await HighlightTagRuleDao.getAll(context);
    } catch (error) {
      console.error(`高亮标签规则读取失败：${error instanceof Error ? error.message : String(error)}`);
      rules = [];
    }
    this.cachedRules = this.copyRules(rules);
    return this.copyRules(this.cachedRules);
  }

  /** 取当前缓存快照，供备份与界面同步读取；缓存只在 load() 后非空。 */
  getAll(): HighlightTagRule[] {
    return this.copyRules(this.cachedRules);
  }

  /** 导出为与上游同名的 JSON 数组；字段名逐字对齐实体，不含本地扩展字段。 */
  exportRules(rules: HighlightTagRule[]): string {
    return JSON.stringify(rules, null, 2);
  }

  /** 合并导入：同主键覆盖、其余新增，非法主键计 skipped 后跳过。 */
  async importRules(context: Context, incoming: HighlightTagRule[]): Promise<HighlightTagRuleImportOutcome> {
    const next: HighlightTagRule[] = this.copyRules(this.cachedRules);
    let added = 0;
    let updated = 0;
    let skipped = 0;
    incoming.forEach((rule: HighlightTagRule) => {
      if (!this.isRule(rule)) {
        skipped += 1;
        return;
      }
      const existingIndex = next.findIndex((item: HighlightTagRule) => item.id === rule.id);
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
  save(context: Context, rules: HighlightTagRule[]): Promise<HighlightTagRule[]> {
    const operation = this.saveQueue.then(async (): Promise<HighlightTagRule[]> => {
      try {
        await this.replaceAll(context, rules);
      } catch (error) {
        // ArkTS 限制：catch 到的值类型不确定，不能直接 throw（arkts-limited-throw）。
        throw new Error(`高亮标签规则写入失败：${error instanceof Error ? error.message : String(error)}`);
      }
      this.cachedRules = this.copyRules(rules);
      return this.copyRules(rules);
    });
    this.saveQueue = operation.then((): void => {}, (_error: Error): void => {});
    return operation;
  }

  // ---- 上游 HighlightTagRuleRepository.kt 的读写方法 ----
  // 上游这批方法都是 `dao.*` 的一行转调；本地多一步「写后重读整表刷新缓存」，
  // 因为本地缓存同时被备份链路与界面同步读取，手工维护顺序容易与库不一致。

  /**
   * 上游 `HighlightTagRuleRepository.kt flowAll()`：上游是 `Flow`，本地落成一次性读取
   * （平台没有 Room 的 Flow 对应物，调用方需要持续观察时自己重查，与 `HighlightTagRuleDao` 同口径）。
   */
  async flowAll(context: Context): Promise<HighlightTagRule[]> {
    const rules = await HighlightTagRuleDao.flowAll(context);
    this.cachedRules = this.copyRules(rules);
    return this.copyRules(rules);
  }

  /** 上游 `getEnabled()`：只取启用的规则，按 `order` 升序（高亮渲染用）。 */
  async getEnabled(context: Context): Promise<HighlightTagRule[]> {
    return HighlightTagRuleDao.getEnabled(context);
  }

  /** 上游 `insert(vararg rule)`：逐条 REPLACE 写入。 */
  async insert(context: Context, rules: HighlightTagRule[]): Promise<void> {
    if (rules.length === 0) {
      return;
    }
    await HighlightTagRuleDao.insert(context, rules);
    await this.reloadCache(context);
  }

  /** 上游 `delete(vararg rule)`。 */
  async delete(context: Context, rules: HighlightTagRule[]): Promise<void> {
    if (rules.length === 0) {
      return;
    }
    await HighlightTagRuleDao.delete(context, rules);
    await this.reloadCache(context);
  }

  /** 上游 `update(vararg rule)`。 */
  async update(context: Context, rules: HighlightTagRule[]): Promise<void> {
    if (rules.length === 0) {
      return;
    }
    await HighlightTagRuleDao.update(context, rules);
    await this.reloadCache(context);
  }

  /** 上游 `findById(id)`。 */
  async findById(context: Context, id: number): Promise<HighlightTagRule | undefined> {
    return HighlightTagRuleDao.getById(context, id);
  }

  /** 上游 `getByIds(ids)`：空集合直接返回空表，不打数据库。 */
  async getByIds(context: Context, ids: number[]): Promise<HighlightTagRule[]> {
    if (ids.length === 0) {
      return [];
    }
    return HighlightTagRuleDao.getByIds(context, ids);
  }

  /** 上游 `enableByIds(ids)`：空集合直接返回；先取行、改字段，再整批 update。 */
  async enableByIds(context: Context, ids: number[]): Promise<void> {
    if (ids.length === 0) {
      return;
    }
    const rules = await HighlightTagRuleDao.getByIds(context, ids);
    if (rules.length === 0) {
      return;
    }
    const updated: HighlightTagRule[] = rules.map((rule: HighlightTagRule): HighlightTagRule => {
      return { id: rule.id, title: rule.title, pattern: rule.pattern, enabled: true, order: rule.order };
    });
    await HighlightTagRuleDao.update(context, updated);
    await this.reloadCache(context);
  }

  /** 上游 `disableByIds(ids)`：与 `enableByIds` 同构，只把 enabled 写 false。 */
  async disableByIds(context: Context, ids: number[]): Promise<void> {
    if (ids.length === 0) {
      return;
    }
    const rules = await HighlightTagRuleDao.getByIds(context, ids);
    if (rules.length === 0) {
      return;
    }
    const updated: HighlightTagRule[] = rules.map((rule: HighlightTagRule): HighlightTagRule => {
      return { id: rule.id, title: rule.title, pattern: rule.pattern, enabled: false, order: rule.order };
    });
    await HighlightTagRuleDao.update(context, updated);
    await this.reloadCache(context);
  }

  /**
   * 上游 `deleteByIds(ids)`：先按 id 取行，再逐行删除。
   * 上游写法如此（`dao.getByIds(ids)` 后 `dao.delete(*rules)`），照抄不改成 `DELETE ... IN (...)`。
   */
  async deleteByIds(context: Context, ids: number[]): Promise<void> {
    if (ids.length === 0) {
      return;
    }
    const rules = await HighlightTagRuleDao.getByIds(context, ids);
    if (rules.length === 0) {
      return;
    }
    await HighlightTagRuleDao.delete(context, rules);
    await this.reloadCache(context);
  }

  /** 上游 `moveOrder(rules)`：按传入顺序把 `order` 重编成 0..n-1 再整批更新。 */
  async moveOrder(context: Context, rules: HighlightTagRule[]): Promise<void> {
    if (rules.length === 0) {
      return;
    }
    const updated: HighlightTagRule[] = rules.map((rule: HighlightTagRule, index: number): HighlightTagRule => {
      return { id: rule.id, title: rule.title, pattern: rule.pattern, enabled: rule.enabled, order: index };
    });
    await HighlightTagRuleDao.update(context, updated);
    await this.reloadCache(context);
  }

  /** 写操作后重读整表刷新缓存（缓存存在的目的是让备份与界面能同步读）。 */
  private async reloadCache(context: Context): Promise<void> {
    try {
      const rules = await HighlightTagRuleDao.getAll(context);
      this.cachedRules = this.copyRules(rules);
    } catch (error) {
      console.error(`高亮标签规则缓存刷新失败：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /** 整表重写；事务由 DAO 内部统一开，嵌套调用并入外层事务。 */
  private async replaceAll(context: Context, rules: HighlightTagRule[]): Promise<void> {
    await HighlightTagRuleDao.deleteAll(context);
    await HighlightTagRuleDao.insert(context, rules);
  }

  private copyRule(rule: HighlightTagRule): HighlightTagRule {
    return {
      id: rule.id,
      title: rule.title,
      pattern: rule.pattern,
      enabled: rule.enabled,
      order: rule.order
    };
  }

  private copyRules(rules: HighlightTagRule[]): HighlightTagRule[] {
    return rules.map((rule: HighlightTagRule) => this.copyRule(rule));
  }

  private isRule(value: HighlightTagRule): boolean {
    return value !== null && value !== undefined && typeof value === 'object' && typeof value.id === 'number' && value.id > 0;
  }
}
