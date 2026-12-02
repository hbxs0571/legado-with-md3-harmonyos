import { RuleSub } from '../../model/RuleSub';

/**
 * `RuleSub` 与上游 Legado JSON 之间的转换。
 *
 * 上游 `ruleSubs` 是 7 列，末列就叫 `update`（SQL 关键字，但 Room 导出的建表语句里没加反引号）。
 * 备份导出时上游把整个实体交给 GSON 序列化，键序即字段声明序。
 */
interface RuleSubJson {
  id?: number;
  name?: string;
  url?: string;
  type?: number;
  customOrder?: number;
  autoUpdate?: boolean;
  update?: number;
}

export class RuleSubCodec {
  /**
   * 解析一条规则订阅；缺 id 时按上游默认取当前毫秒，
   * 并用 `assignedIds` 保证同批不撞主键（否则 INSERT OR REPLACE 会把前一条顶掉）。
   */
  static parse(json: string, assignedIds: number[]): RuleSub | null {
    let raw: RuleSubJson;
    try {
      raw = JSON.parse(json) as RuleSubJson;
    } catch (_) {
      return null;
    }
    if (raw === null || typeof raw !== 'object') {
      return null;
    }
    let id = typeof raw.id === 'number' && Number.isFinite(raw.id) && raw.id > 0 ? raw.id : Date.now();
    while (assignedIds.includes(id)) {
      id += 1;
    }
    assignedIds.push(id);
    return {
      id: id,
      name: RuleSubCodec.text(raw.name),
      url: RuleSubCodec.text(raw.url),
      type: RuleSubCodec.num(raw.type, 0),
      customOrder: RuleSubCodec.num(raw.customOrder, 0),
      autoUpdate: raw.autoUpdate === true,
      update: RuleSubCodec.num(raw.update, 0)
    };
  }

  /** 还原成上游 JSON 形状；键序照 RuleSub.kt 字段声明序，2 空格缩进。 */
  static stringify(rule: RuleSub): string {
    const out: RuleSubJson = {};
    out.id = rule.id;
    out.name = rule.name;
    out.url = rule.url;
    out.type = rule.type;
    out.customOrder = rule.customOrder;
    out.autoUpdate = rule.autoUpdate;
    out.update = rule.update;
    return JSON.stringify(out, null, 2);
  }

  private static text(value: string | undefined): string {
    return value === undefined || value === null ? '' : value;
  }

  private static num(value: number | undefined, fallback: number): number {
    return value === undefined || value === null || !Number.isFinite(value) ? fallback : value;
  }
}
