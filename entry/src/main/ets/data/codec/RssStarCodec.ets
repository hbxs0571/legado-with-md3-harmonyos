import { RssStar } from '../../model/RssStar';

/**
 * `RssStar` 与上游 Legado JSON 之间的转换。
 *
 * 上游 `rssStars` 是 13 列；备份导出时上游把整个实体交给 GSON 序列化，键序即字段声明序，null 不输出。
 * 列名 `group` 是 SQL 关键字，但 JSON 键就叫 `group`（上游字段名），不改名。
 * `variableMap` 是上游 `@Ignore` 派生属性，不进 JSON。
 */
interface RssStarJson {
  origin?: string;
  sort?: string;
  title?: string;
  starTime?: number;
  link?: string;
  pubDate?: string;
  description?: string;
  content?: string;
  image?: string;
  group?: string;
  variable?: string;
  type?: number;
  durPos?: number;
}

export class RssStarCodec {
  /** 解析一条收藏；origin 或 link 为空返回 null（没有落库依据），由调用方计 skipped。 */
  static parse(json: string): RssStar | null {
    let raw: RssStarJson;
    try {
      raw = JSON.parse(json) as RssStarJson;
    } catch (_) {
      return null;
    }
    if (raw === null || typeof raw !== 'object') {
      return null;
    }
    const origin = RssStarCodec.text(raw.origin);
    const link = RssStarCodec.text(raw.link);
    if (origin.length === 0 || link.length === 0) {
      return null;
    }
    return {
      origin: origin,
      sort: RssStarCodec.text(raw.sort),
      title: RssStarCodec.text(raw.title),
      starTime: RssStarCodec.num(raw.starTime, 0),
      link: link,
      pubDate: RssStarCodec.optionalText(raw.pubDate),
      description: RssStarCodec.optionalText(raw.description),
      content: RssStarCodec.optionalText(raw.content),
      image: RssStarCodec.optionalText(raw.image),
      group: RssStarCodec.text(raw.group).length === 0 ? '默认分组' : RssStarCodec.text(raw.group),
      variable: RssStarCodec.optionalText(raw.variable),
      type: RssStarCodec.num(raw.type, 0),
      durPos: RssStarCodec.num(raw.durPos, 0)
    };
  }

  /** 还原成上游 JSON 形状；键序照 RssStar.kt 字段声明序，null 不输出，2 空格缩进。 */
  static stringify(rule: RssStar): string {
    const out: RssStarJson = {};
    out.origin = rule.origin;
    out.sort = rule.sort;
    out.title = rule.title;
    out.starTime = rule.starTime;
    out.link = rule.link;
    if (rule.pubDate !== undefined && rule.pubDate !== null) { out.pubDate = rule.pubDate; }
    if (rule.description !== undefined && rule.description !== null) { out.description = rule.description; }
    if (rule.content !== undefined && rule.content !== null) { out.content = rule.content; }
    if (rule.image !== undefined && rule.image !== null) { out.image = rule.image; }
    out.group = rule.group;
    if (rule.variable !== undefined && rule.variable !== null) { out.variable = rule.variable; }
    out.type = rule.type;
    out.durPos = rule.durPos;
    return JSON.stringify(out, null, 2);
  }

  private static text(value: string | undefined): string {
    return value === undefined || value === null ? '' : value;
  }

  private static optionalText(value: string | undefined): string | undefined {
    if (value === undefined || value === null) { return undefined; }
    return value;
  }

  private static num(value: number | undefined, fallback: number): number {
    return value === undefined || value === null || !Number.isFinite(value) ? fallback : value;
  }
}
