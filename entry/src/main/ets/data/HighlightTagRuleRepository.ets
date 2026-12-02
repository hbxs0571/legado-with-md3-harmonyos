import { HighlightTagRule } from '../model/HighlightTagRule';
import { HighlightTagRuleDao } from './dao/HighlightTagRuleDao';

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
  private static saveQueue: Promise<void> = Promise.resolve();
  private static cachedRules: HighlightTagRule[] = [];

  /** 从关系库读全表进缓存；读取失败时留空缓存，不让备份链路崩掉。 */
  static async load(context: Context): Promise<HighlightTagRule[]> {
    let rules: HighlightTagRule[] = [];
    try {
      rules = await HighlightTagRuleDao.getAll(context);
    } catch (error) {
      console.error(`高亮标签规则读取失败：${error instanceof Error ? error.message : String(error)}`);
      rules = [];
    }
    HighlightTagRuleRepository.cachedRules = HighlightTagRuleRepository.copyRules(rules);
    return HighlightTagRuleRepository.copyRules(HighlightTagRuleRepository.cachedRules);
  }

  /** 取当前缓存快照，供备份与界面同步读取；缓存只在 load() 后非空。 */
  static getAll(): HighlightTagRule[] {
    return HighlightTagRuleRepository.copyRules(HighlightTagRuleRepository.cachedRules);
  }

  /** 导出为与上游同名的 JSON 数组；字段名逐字对齐实体，不含本地扩展字段。 */
  static exportRules(rules: HighlightTagRule[]): string {
    return JSON.stringify(rules, null, 2);
  }

  /** 合并导入：同主键覆盖、其余新增，非法主键计 skipped 后跳过。 */
  static async importRules(context: Context, incoming: HighlightTagRule[]): Promise<HighlightTagRuleImportOutcome> {
    const next: HighlightTagRule[] = HighlightTagRuleRepository.copyRules(HighlightTagRuleRepository.cachedRules);
    let added = 0;
    let updated = 0;
    let skipped = 0;
    incoming.forEach((rule: HighlightTagRule) => {
      if (!HighlightTagRuleRepository.isRule(rule)) {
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
    await HighlightTagRuleRepository.save(context, next);
    return { added: added, updated: updated, skipped: skipped };
  }

  /** 整表写回：串行队列内 DELETE + 逐行 INSERT OR REPLACE，整体包在事务里。 */
  static save(context: Context, rules: HighlightTagRule[]): Promise<HighlightTagRule[]> {
    const operation = HighlightTagRuleRepository.saveQueue.then(async (): Promise<HighlightTagRule[]> => {
      try {
        await HighlightTagRuleRepository.replaceAll(context, rules);
      } catch (error) {
        // ArkTS 限制：catch 到的值类型不确定，不能直接 throw（arkts-limited-throw）。
        throw new Error(`高亮标签规则写入失败：${error instanceof Error ? error.message : String(error)}`);
      }
      HighlightTagRuleRepository.cachedRules = HighlightTagRuleRepository.copyRules(rules);
      return HighlightTagRuleRepository.copyRules(rules);
    });
    HighlightTagRuleRepository.saveQueue = operation.then((): void => {}, (_error: Error): void => {});
    return operation;
  }

  /** 整表重写；事务由 DAO 内部统一开，嵌套调用走 SAVEPOINT。 */
  private static async replaceAll(context: Context, rules: HighlightTagRule[]): Promise<void> {
    await HighlightTagRuleDao.deleteAll(context);
    await HighlightTagRuleDao.insert(context, rules);
  }

  private static copyRule(rule: HighlightTagRule): HighlightTagRule {
    return {
      id: rule.id,
      title: rule.title,
      pattern: rule.pattern,
      enabled: rule.enabled,
      order: rule.order
    };
  }

  private static copyRules(rules: HighlightTagRule[]): HighlightTagRule[] {
    return rules.map((rule: HighlightTagRule) => HighlightTagRuleRepository.copyRule(rule));
  }

  private static isRule(value: HighlightTagRule): boolean {
    return value !== null && value !== undefined && typeof value === 'object' && typeof value.id === 'number' && value.id > 0;
  }
}
