import { RuleSub } from '../model/RuleSub';
import { RuleSubDao } from './dao/RuleSubDao';
import { RuleSubCodec } from './codec/RuleSubCodec';

/** 批量导入结果，供界面如实反馈新增与覆盖的条数。 */
export interface RuleSubImportOutcome {
  added: number;
  updated: number;
  skipped: number;
}

/**
 * 规则订阅仓储，对齐上游 `ruleSubs` 表（Room 实体 RuleSub.kt，7 列）。
 *
 * 批1 结构对齐：本地此前把末列 `update` 折进 `sourceJson`。上游该列就叫 `update`
 * （SQL 关键字，但 Room 导出的建表语句里没加反引号，SQLite 在该位置接受它作为列名）。
 * 现在逐列存储，`sourceJson` 不再存在。
 *
 * 首次使用返回空集，不自动生成默认数据；load() 把整表读进缓存，getAll() 同步读缓存，
 * 写操作落库后更新缓存。采用合并导入语义：同主键覆盖、其余新增，本地独有条目保留，
 * 避免「恢复一份旧备份就把新数据删光」。
 */
export class RuleSubRepository {
  private static saveQueue: Promise<void> = Promise.resolve();
  private static cachedRules: RuleSub[] = [];

  /** 从关系库读全表进缓存；读取失败时留空缓存，不让备份链路崩掉。 */
  static async load(context: Context): Promise<RuleSub[]> {
    let rules: RuleSub[] = [];
    try {
      rules = await RuleSubDao.all(context);
    } catch (error) {
      console.error(`规则订阅读取失败：${error instanceof Error ? error.message : String(error)}`);
      rules = [];
    }
    RuleSubRepository.cachedRules = RuleSubRepository.copyRules(rules);
    return RuleSubRepository.copyRules(RuleSubRepository.cachedRules);
  }

  /** 取当前缓存快照，供备份与界面同步读取；缓存只在 load() 后非空。 */
  static getAll(): RuleSub[] {
    return RuleSubRepository.copyRules(RuleSubRepository.cachedRules);
  }

  /**
   * 导出为与上游同形的 JSON 数组。
   *
   * 上游备份走 GSON 序列化整个实体，7 个字段逐键输出；
   * 这里按上游 `RuleSub.kt` 的字段声明序重建，再拼成数组（2 空格缩进对齐 GSON prettyPrinting）。
   */
  static exportRules(rules: RuleSub[]): string {
    if (rules.length === 0) { return '[]'; }
    const parts: string[] = [];
    for (let index = 0; index < rules.length; index++) {
      const rule = rules[index];
      if (rule === undefined) { continue; }
      if (!Number.isFinite(rule.id)) { continue; }
      parts.push(RuleSubCodec.stringify(rule));
    }
    if (parts.length === 0) { return '[]'; }
    return `[\n${parts.join(',\n')}\n]`;
  }

  /** 合并导入：同主键覆盖、其余新增，非法主键计 skipped 后跳过。 */
  static async importRules(context: Context, incoming: RuleSub[]): Promise<RuleSubImportOutcome> {
    const next: RuleSub[] = RuleSubRepository.copyRules(RuleSubRepository.cachedRules);
    let added = 0;
    let updated = 0;
    let skipped = 0;
    incoming.forEach((rule: RuleSub) => {
      if (!RuleSubRepository.isRule(rule)) {
        skipped += 1;
        return;
      }
      const existingIndex = next.findIndex((item: RuleSub) => item.id === rule.id);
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
    await RuleSubRepository.save(context, next);
    return { added: added, updated: updated, skipped: skipped };
  }

  /** 整表写回：串行队列内 DELETE + 逐行 INSERT OR REPLACE，整体包在事务里。 */
  static save(context: Context, rules: RuleSub[]): Promise<RuleSub[]> {
    const operation = RuleSubRepository.saveQueue.then(async (): Promise<RuleSub[]> => {
      try {
        await RuleSubRepository.replaceAll(context, rules);
      } catch (error) {
        // ArkTS 限制：catch 到的值类型不确定，不能直接 throw（arkts-limited-throw）。
        throw new Error(`规则订阅写入失败：${error instanceof Error ? error.message : String(error)}`);
      }
      RuleSubRepository.cachedRules = RuleSubRepository.copyRules(rules);
      return RuleSubRepository.copyRules(rules);
    });
    RuleSubRepository.saveQueue = operation.then((): void => {}, (_error: Error): void => {});
    return operation;
  }

  /** 整表重写；事务由 DAO 内部统一开，嵌套调用走 SAVEPOINT。 */
  private static async replaceAll(context: Context, rules: RuleSub[]): Promise<void> {
    await RuleSubDao.deleteAll(context);
    await RuleSubDao.insert(context, rules);
  }

  /** 逐字段复制；接口是纯数据结构，展开复制可避免缓存与调用方共享引用。 */
  private static copyRule(rule: RuleSub): RuleSub {
    return {
      id: rule.id,
      name: rule.name,
      url: rule.url,
      type: rule.type,
      customOrder: rule.customOrder,
      autoUpdate: rule.autoUpdate,
      update: rule.update
    };
  }

  private static copyRules(rules: RuleSub[]): RuleSub[] {
    return rules.map((rule: RuleSub) => RuleSubRepository.copyRule(rule));
  }

  private static isRule(value: RuleSub): boolean {
    return value !== null && value !== undefined && typeof value === 'object' && typeof value.id === 'number' && Number.isFinite(value.id);
  }
}
