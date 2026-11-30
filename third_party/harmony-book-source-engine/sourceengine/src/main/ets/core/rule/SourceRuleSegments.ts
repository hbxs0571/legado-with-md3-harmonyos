/**
 * 上游 `AnalyzeRule.splitSourceRule`（AnalyzeRule.kt:539-577）的等价实现。
 *
 * 上游把一条规则切成若干段（`<js>…</js>`、`@js:…`、`@webjs:…` 与普通选择器段），
 * 逐段求值、上一段的结果作为下一段的输入。本地此前只有 `AnalyzeRule.getElements`
 * 内部的单段处理（只认「整条就是一个 `<js>` 块」或「整条以 `:` 开头」），
 * `<js>…</js>$.data.books`、`.book-card@js:…` 这类多段规则会被整条丢弃。
 *
 * 段模式取值与上游 `AnalyzeRule.Mode` 对齐：
 *   - `default`：jsoup 选择器（本地由 AnalyzeRule.matchElements 实现）
 *   - `js` / `webjs`：完整脚本（本地送 ArkWeb 执行）
 *   - `regex`：`allInOne` 且整条以 `:` 开头时的全正则
 *   - `json` / `xpath`：`@Json:` / `@XPath:` 前缀，或 `$.` / `$[` / `/` 开头
 *
 * 前缀改写与 `@put:{...}` 抽取按上游 `SourceRule.init` 的顺序：先改写前缀，再抽 put。
 */

export class SourceRuleMode {
  static readonly DEFAULT: string = 'default';
  static readonly JS: string = 'js';
  static readonly WEB_JS: string = 'webjs';
  static readonly REGEX: string = 'regex';
  static readonly JSON: string = 'json';
  static readonly XPATH: string = 'xpath';
}

/** 一段规则：规则文本 + 模式 + 该段携带的 `@put:` 变量。 */
export class SourceRuleSegment {
  rule: string = '';
  mode: string = SourceRuleMode.DEFAULT;
  putMap: Record<string, string> = {};

  constructor(rule: string = '', mode: string = SourceRuleMode.DEFAULT) {
    this.rule = rule;
    this.mode = mode;
  }
}

// 上游 AppPattern.kt:5-8：`@js:` 组贪婪到串尾，`<js>…</js>` 组非贪婪。
const JS_PATTERN_SOURCE: string = '<js>([\\w\\W]*?)</js>|@js:([\\w\\W]*)';
const WEB_JS_PATTERN_SOURCE: string = '@webjs:([\\w\\W]{5,})';
// 上游 AnalyzeRule.kt:955 `putPattern`。
const PUT_PATTERN_SOURCE: string = '@put:(\\{[^}]+?\\})';

/** 上游 `trim { it <= ' ' }`：只削掉码点不大于空格的 ASCII 空白，不碰全角空格。 */
function trimAsciiSpace(value: string): string {
  let start = 0;
  let end = value.length;
  while (start < end && value.charCodeAt(start) <= 32) start++;
  while (end > start && value.charCodeAt(end - 1) <= 32) end--;
  return value.substring(start, end);
}

export class SourceRuleSegments {
  /**
   * 切分规则。
   *
   * `allInOne` 与上游 `getElements` 的调用一致（传 true）：整条规则以 `:` 开头时，
   * 首段按正则处理并且剥掉那个冒号（上游 `start = 1`）。
   */
  static split(ruleStr: string, allInOne: boolean = false): SourceRuleSegment[] {
    const segments: SourceRuleSegment[] = [];
    if (!ruleStr) return segments;
    let mode: string = SourceRuleMode.DEFAULT;
    let start = 0;
    if (allInOne && ruleStr.startsWith(':')) {
      mode = SourceRuleMode.REGEX;
      start = 1;
    }
    // 先扫 `<js>` / `@js:` 段。
    const jsPattern = new RegExp(JS_PATTERN_SOURCE, 'gi');
    let match: RegExpExecArray | null = jsPattern.exec(ruleStr);
    while (match !== null) {
      if (match.index > start) {
        const piece = trimAsciiSpace(ruleStr.substring(start, match.index));
        if (piece.length > 0) segments.push(SourceRuleSegments.create(piece, mode));
      }
      // 上游取 `groupValues[2].ifEmpty { groupValues[1] }`：`@js:` 组优先，空则用 `<js>` 组。
      const tagged = match[2] || '';
      const code = tagged.length > 0 ? tagged : (match[1] || '');
      segments.push(SourceRuleSegments.create(trimAsciiSpace(code), SourceRuleMode.JS));
      start = match.index + match[0].length;
      match = jsPattern.exec(ruleStr);
    }
    // 再扫 `@webjs:` 段。上游这里用 findAll 从头扫，落在已消费区间内的匹配会重复入列并把
    // start 回退；这里跳过区间内的匹配，不复制那个边界缺陷（实际规则不会在 `<js>` 块内写
    // `@webjs:`）。
    const webJsPattern = new RegExp(WEB_JS_PATTERN_SOURCE, 'gi');
    let webMatch: RegExpExecArray | null = webJsPattern.exec(ruleStr);
    while (webMatch !== null) {
      if (webMatch.index >= start) {
        if (webMatch.index > start) {
          const piece = trimAsciiSpace(ruleStr.substring(start, webMatch.index));
          if (piece.length > 0) segments.push(SourceRuleSegments.create(piece, mode));
        }
        segments.push(SourceRuleSegments.create(trimAsciiSpace(webMatch[1] || ''), SourceRuleMode.WEB_JS));
        start = webMatch.index + webMatch[0].length;
      }
      webMatch = webJsPattern.exec(ruleStr);
    }
    // 尾段。
    if (ruleStr.length > start) {
      const piece = trimAsciiSpace(ruleStr.substring(start));
      if (piece.length > 0) segments.push(SourceRuleSegments.create(piece, mode));
    }
    return segments;
  }

  /** 造一段：先按上游 `SourceRule.init` 改写前缀模式，再抽 `@put:`。 */
  private static create(rule: string, mode: string): SourceRuleSegment {
    let value = rule;
    let finalMode = mode;
    if (finalMode !== SourceRuleMode.JS && finalMode !== SourceRuleMode.REGEX) {
      const lower = value.toLowerCase();
      if (lower.startsWith('@css:')) {
        // AnalyzeRule 自己会剥 `@css:`，这里只锁定模式。
        finalMode = SourceRuleMode.DEFAULT;
      } else if (value.startsWith('@@')) {
        finalMode = SourceRuleMode.DEFAULT;
        value = value.substring(2);
      } else if (lower.startsWith('@xpath:')) {
        finalMode = SourceRuleMode.XPATH;
        value = value.substring(7);
      } else if (lower.startsWith('@json:')) {
        finalMode = SourceRuleMode.JSON;
        value = value.substring(6);
      } else if (value.startsWith('$.') || value.startsWith('$[')) {
        finalMode = SourceRuleMode.JSON;
      } else if (value.startsWith('/')) {
        finalMode = SourceRuleMode.XPATH;
      }
    }
    const segment = new SourceRuleSegment(value, finalMode);
    segment.putMap = SourceRuleSegments.extractPut(value);
    return segment;
  }

  /** 抽走所有 `@put:{...}`，返回「变量名 → 字面量值」。 */
  private static extractPut(rule: string): Record<string, string> {
    const putMap: Record<string, string> = {};
    let value = rule;
    for (;;) {
      const match = new RegExp(PUT_PATTERN_SOURCE, 'i').exec(value);
      if (match === null) break;
      const body = match[1] || '';
      try {
        const parsed = JSON.parse(body) as Record<string, Object>;
        for (const key of Object.keys(parsed)) putMap[key] = String(parsed[key] ?? '');
      } catch (_) {
        // 上游用 GSON 解析，失败时同样静默丢弃这一段 put。
      }
      value = value.substring(0, match.index) + value.substring(match.index + match[0].length);
    }
    return putMap;
  }
}
