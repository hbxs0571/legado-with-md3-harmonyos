/**
 * 多角色标记语法：`<markStart>名字<poolStart>声音池<poolEnd><markEnd>`。
 *
 * 对齐上游 `feature/reader/core/cast/CastSyntax.kt`。
 * 符号可被用户在「多角色规则 → 多角色识别」里改（默认 `<<` `>>` `（` `）`），
 * 所以标记的生成与解析都必须走本类而不是字面量。除括号形式外，解析侧还接受
 * ALT_SEPARATORS 里的单字符分隔（`名字.男青年`、`名字·男青年`），因为外部写出的
 * 标记形式不统一；生成侧始终输出配置的括号形式。
 *
 * 引号对（CastMarkers.QUOTE_PAIRS）不参与配置：锚点序号按引号数出来，
 * 改了会让已存的 quoteOrdinal 全部错位。
 */
export class CastSyntax {
  static readonly DEFAULT_MARK_START: string = '<<';
  static readonly DEFAULT_MARK_END: string = '>>';
  static readonly DEFAULT_POOL_START: string = '（';
  static readonly DEFAULT_POOL_END: string = '）';

  /**
   * 声音池的单字符等价分隔（解析侧接受，生成侧不用）。
   *
   * `·` 以前在这里，于是它同时进不了名字 —— 可 AI 自己就产出 `弗朗茨·罗库斯`
   * 这类音译名，这些角色因此永远建不成配音行。生成侧从来只输出 `名（池）`
   * 括号形式，去掉这一个等价分隔不影响我们自己写的标记。
   */
  static readonly ALT_SEPARATORS: string = '.,、';

  markStart: string;
  markEnd: string;
  poolStart: string;
  poolEnd: string;

  /** 名字/池里禁止出现的字符：包裹符号 + 池符号 + 分隔符 + 引号，防止名字本身破坏标记语法。 */
  private readonly forbidden: string;
  /** 已分配标记的正则：配置形式 `<<名（池）>>`/`<<名>>`，以及 `.`/`·` 等等价分隔形式。 */
  readonly markerRegex: RegExp;
  private readonly nameRegex: RegExp;

  constructor(markStart: string = CastSyntax.DEFAULT_MARK_START,
    markEnd: string = CastSyntax.DEFAULT_MARK_END,
    poolStart: string = CastSyntax.DEFAULT_POOL_START,
    poolEnd: string = CastSyntax.DEFAULT_POOL_END) {
    this.markStart = markStart;
    this.markEnd = markEnd;
    this.poolStart = poolStart;
    this.poolEnd = poolEnd;
    this.forbidden = CastSyntax.buildForbidden(markStart, markEnd, poolStart, poolEnd);
    const cls = CastSyntax.escapeForCharacterClass(this.forbidden);
    const alt = CastSyntax.escapeForCharacterClass(CastSyntax.ALT_SEPARATORS);
    const pattern = `${CastSyntax.escapeRegex(markStart)}([^${cls}]{1,24})` +
      `(?:${CastSyntax.escapeRegex(poolStart)}([^${cls}]{1,12})${CastSyntax.escapeRegex(poolEnd)}` +
      `|[${alt}]([^${cls}]{1,12}))?${CastSyntax.escapeRegex(markEnd)}`;
    this.markerRegex = new RegExp(pattern, 'g');
    this.nameRegex = new RegExp(`^[^${cls}]{1,24}$`);
  }

  /** 名字合法性（弹层输入与标记语法双重约束）。 */
  isValidName(name: string): boolean {
    return this.nameRegex.test(name.trim());
  }

  /** 标记全文；名字非法返回 null。 */
  markerText(characterName: string, voicePoolLabel: string): string | undefined {
    const name = CastSyntax.takeChars(characterName.trim(), 24);
    if (!this.isValidName(name)) {
      return undefined;
    }
    const pool = CastSyntax.takeChars(voicePoolLabel.trim(), 12);
    if (pool.length === 0) {
      return `${this.markStart}${name}${this.markEnd}`;
    }
    return `${this.markStart}${name}${this.poolStart}${pool}${this.poolEnd}${this.markEnd}`;
  }

  /** 胶囊显示标签：`名字（池）`，与标记同一份符号配置。 */
  labelOf(characterName: string, voicePoolLabel: string): string {
    const name = CastSyntax.takeChars(characterName.trim(), 24);
    const pool = CastSyntax.takeChars(voicePoolLabel.trim(), 12);
    if (pool.length === 0) {
      return name;
    }
    return `${name}${this.poolStart}${pool}${this.poolEnd}`;
  }

  /** 去掉标记包裹并拆出名字与池：接受括号与单字符分隔两种内部形式。 */
  parse(text: string): CastParsed | undefined {
    const regex = new RegExp(this.markerRegex.source);
    const match = regex.exec(text.trim());
    if (match === null) {
      return undefined;
    }
    const name = match[1] !== undefined ? match[1].trim() : '';
    let pool = match[2] !== undefined ? match[2] : '';
    if (pool.trim().length === 0 && match[3] !== undefined) {
      pool = match[3];
    }
    if (name.length === 0) {
      return undefined;
    }
    return new CastParsed(name, pool.trim());
  }

  /** 标记在段内的全部出现位置与内容。 */
  findMarkers(paragraph: string): CastMatch[] {
    const result: CastMatch[] = [];
    const regex = new RegExp(this.markerRegex.source, 'g');
    let match = regex.exec(paragraph);
    while (match !== null) {
      const raw = match[0];
      const name = match[1] !== undefined ? match[1].trim() : '';
      let pool = match[2] !== undefined ? match[2] : '';
      if (pool.trim().length === 0 && match[3] !== undefined) {
        pool = match[3];
      }
      result.push(new CastMatch(match.index, match.index + raw.length, raw, name, pool.trim()));
      if (raw.length === 0) {
        regex.lastIndex++;
      }
      match = regex.exec(paragraph);
    }
    return result;
  }

  /** 名字/池里禁止出现的字符集合（构造期算一次）。 */
  private static buildForbidden(markStart: string, markEnd: string, poolStart: string,
    poolEnd: string): string {
    const chars: string[] = [];
    CastSyntax.pushChars(chars, markStart);
    CastSyntax.pushChars(chars, markEnd);
    CastSyntax.pushChars(chars, poolStart);
    CastSyntax.pushChars(chars, poolEnd);
    CastSyntax.pushChars(chars, CastSyntax.ALT_SEPARATORS);
    // & 是 HTML 语义文本的转义起点，任何符号配置下都不允许进名字。
    // ｜ | ， 是「本书角色记忆」一行的字段与别名分隔符（CastMemoryMirror.parseLine 就是按它们切的）：
    // 名字里带上任何一个会把记忆那一行劈成两截，之后按名字找回本行会找回另一行。
    const extras: string[] = ['“', '”', '‘', '’', '「', '」', '『', '』', '"', '\'', '\n', '&', '｜', '|', '，'];
    for (let index = 0; index < extras.length; index++) {
      chars.push(extras[index]);
    }
    const unique: string[] = [];
    for (let index = 0; index < chars.length; index++) {
      if (unique.indexOf(chars[index]) < 0) {
        unique.push(chars[index]);
      }
    }
    return unique.join('');
  }

  private static pushChars(target: string[], value: string): void {
    for (let index = 0; index < value.length; index++) {
      target.push(value.charAt(index));
    }
  }

  /** 用户自定义符号会原样进正则字符类，这几个字符必须先转义，否则 RegExp 构造抛错。 */
  private static escapeForCharacterClass(value: string): string {
    let out = '';
    for (let index = 0; index < value.length; index++) {
      const ch = value.charAt(index);
      if (ch === '\\' || ch === ']' || ch === '^' || ch === '-' || ch === '[') {
        out += '\\';
      }
      out += ch;
    }
    return out;
  }

  private static escapeRegex(value: string): string {
    let out = '';
    for (let index = 0; index < value.length; index++) {
      const ch = value.charAt(index);
      if ('\\^$.*+?()[]{}|/'.indexOf(ch) >= 0) {
        out += '\\';
      }
      out += ch;
    }
    return out;
  }

  /** 上游 `.take(24)` / `.take(12)` 的等价：按 UTF-16 码元截断（与 Kotlin 的 take 一致）。 */
  private static takeChars(value: string, count: number): string {
    return value.length <= count ? value : value.substring(0, count);
  }
}

/** 解析结果：名字 + 声音池标签。 */
export class CastParsed {
  name: string;
  voicePoolLabel: string;

  constructor(name: string, voicePoolLabel: string) {
    this.name = name;
    this.voicePoolLabel = voicePoolLabel;
  }
}

/** 段内一次标记命中的位置与内容。 */
export class CastMatch {
  start: number;
  end: number;
  raw: string;
  name: string;
  voicePoolLabel: string;

  constructor(start: number, end: number, raw: string, name: string, voicePoolLabel: string) {
    this.start = start;
    this.end = end;
    this.raw = raw;
    this.name = name;
    this.voicePoolLabel = voicePoolLabel;
  }
}

/**
 * 当前生效的标记语法。运行时由 CastSyntaxStore 从 prefs 装载；
 * 未装载时用默认符号，保证纯排版链路（测量、分段）永远可用。
 */
export class CastSyntaxHolder {
  private static currentSyntax: CastSyntax = new CastSyntax();

  static get current(): CastSyntax {
    return CastSyntaxHolder.currentSyntax;
  }

  static set current(value: CastSyntax) {
    CastSyntaxHolder.currentSyntax = value;
  }
}
