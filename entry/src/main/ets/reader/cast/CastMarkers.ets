import { CastParsed, CastMatch, CastSyntax, CastSyntaxHolder } from './CastSyntax';

/** 一组引号：开符号 → 闭符号。 */
export class QuotePair {
  open: string;
  close: string;

  constructor(open: string, close: string) {
    this.open = open;
    this.close = close;
  }
}

/**
 * 多角色分配标记：`<<角色名（声音池）>>`。
 *
 * 对齐上游 `feature/reader/core/cast/CastMarkers.kt`。
 * 权威存储是 chapter_role_assignments 表；构建章节内容（正文处理之后、
 * 源解析之前）把已分配标记注入到对应锚点开引号之后：
 * 阅读器测量期把标记展开成行内角色胶囊（ReaderElement.RoleCast），
 * 朗读链路把标记当普通文本（「TTS 也读得到」角色名）。未分配的锚点不落文本——
 * 由测量侧同规则跟踪器就地合成「未分配」占位胶囊，不占语义坐标。
 * 原文缓存不被改写，本地 txt 的字节偏移体系不受影响，
 * 关闭开关或重新拉取源文也不会丢分配。
 *
 * 具体符号（`<<` `>>` `（` `）`）来自 CastSyntaxHolder.current，用户在
 * 「多角色规则 → 多角色识别」里可改；本类只做转发，不写字面量。
 */
export class CastMarkers {
  /** 当前生效的符号配置；名字里禁止出现的字符由它定义。 */
  private static get syntax(): CastSyntax {
    return CastSyntaxHolder.current;
  }

  /** 成对引号表（与朗读分段器一致）：开 → 闭。不参与用户配置，见 CastSyntax 说明。 */
  static readonly QUOTE_PAIRS: QuotePair[] = [
    new QuotePair('“', '”'), new QuotePair('‘', '’'), new QuotePair('「', '」'),
    new QuotePair('『', '』'), new QuotePair('"', '"'), new QuotePair('\'', '\''),
  ];

  /**
   * 只当闭符号、从不作开符号的那几个引号（`” ’ 」 』`）。开闭同字的那两个不在此列。
   *
   * 用场见 CastQuoteTracker.feed：栈顶等的是别的闭符号时，只有这一列的字符才允许把栈弹到
   * 真正等它的那层；开闭同字的仍先按「闭合栈顶」处理，语义不变。
   */
  static readonly CLOSE_ONLY_QUOTES: string = CastMarkers.buildCloseOnly();

  /**
   * QUOTE_PAIRS 里「单引号」那一类的开字符（弯单引号 `‘` 与直单引号 `'`）。
   *
   * 中文排版用单引号包内心独白（心声），双引号/方头引号是正常台词，
   * 所以这一档只认单引号。
   */
  static readonly SINGLE_QUOTE_OPENS: string = '‘\'';

  /** 名字合法性（弹层输入与标记语法双重约束）。 */
  static isValidName(name: string): boolean {
    return CastMarkers.syntax.isValidName(name);
  }

  /** 已分配标记全文；名字非法返回 undefined。 */
  static markerText(characterName: string, voicePoolLabel: string): string | undefined {
    return CastMarkers.syntax.markerText(characterName, voicePoolLabel);
  }

  /** 胶囊显示标签：`名字（池）`。 */
  static labelOf(characterName: string, voicePoolLabel: string): string {
    return CastMarkers.syntax.labelOf(characterName, voicePoolLabel);
  }

  /**
   * 朗读侧：把标记换成**等长**空格。
   *
   * 朗读偏移（readAloudNumber、播放队列的 chapterStart/End）都按含标记的正文算，
   * 删字符会让队列校验和进度定位全线错位，所以偏移计算用的那一份只能原地抹掉。
   * 真正送进引擎与显示的那一份用 strip，不留这串空格。
   */
  static blank(text: string): string {
    const markers = CastMarkers.markerRanges(text);
    if (markers.length === 0) {
      return text;
    }
    let out = text;
    // 从后往前替换，避免前面的替换改变后面区间的下标。
    for (let index = markers.length - 1; index >= 0; index--) {
      const range = markers[index];
      const spaces = ' '.repeat(range.end - range.start);
      out = out.substring(0, range.start) + spaces + out.substring(range.end);
    }
    return out;
  }

  /** 整段删掉标记：只在偏移已经用完、马上要发声或上屏的最后一步用。 */
  static strip(text: string): string {
    return CastMarkers.stripKeepingOffsets(text, 0).text;
  }

  /**
   * 去掉标记的那一句 + **引擎下标 → text 之前的正文下标**的还原表。
   *
   * 标记是整段删掉的，引擎回来的 onRangeStart 下标因此比正文下标靠前若干字符；
   * 不换算回去，朗读进度、翻页判定和「从半句接着念」的偏移就全都错位。
   * text 是正文从 base 起的那一截，所以 Spoken.storedOf 直接给出正文绝对下标。
   * base 为 0 时就是纯去标记（显示、文件合成都用它，不碰偏移）。
   */
  static stripKeepingOffsets(text: string, base: number = 0): CastSpoken {
    const markers = CastMarkers.markerRanges(text);
    const storedEnd = base + text.length;
    if (markers.length === 0) {
      return new CastSpoken(text, base, storedEnd, markers);
    }
    let out = '';
    let cursor = 0;
    for (let index = 0; index < markers.length; index++) {
      const range = markers[index];
      out += text.substring(cursor, range.start);
      cursor = range.end;
    }
    out += text.substring(cursor);
    return new CastSpoken(out, base, storedEnd, markers);
  }

  /** 段内标记出现位置（绝对偏移由调用方补）。 */
  static markerRanges(text: string): CastRange[] {
    return CastMarkers.syntax.findMarkers(text).map((item: CastMatch) => new CastRange(item.start, item.end));
  }

  /** 从标记原文或 `名字（池）` 标签解析。 */
  static parse(text: string): CastParsed | undefined {
    return CastMarkers.syntax.parse(text);
  }

  /** 标记在段内的出现。 */
  static findMarkers(paragraph: string): CastMatch[] {
    return CastMarkers.syntax.findMarkers(paragraph);
  }

  /**
   * 把已分配标记注入一个段落的可见文本：锚点开引号后插 assignmentLabels
   * 命中的标记（未命中不插，由测量侧就地合成占位胶囊）。tracker 章级共享、
   * 每段都要喂——序号推进必须连续。
   */
  static injectParagraph(paragraph: string, tracker: CastQuoteTracker,
    assignmentLabels: Map<number, string>): string {
    if (paragraph.length === 0) {
      return paragraph;
    }
    let out = '';
    for (let index = 0; index < paragraph.length; index++) {
      const ch = paragraph.charAt(index);
      out += ch;
      if (tracker.feed(ch)) {
        const label = assignmentLabels.get(tracker.lastCastOrdinal);
        if (label !== undefined) {
          out += label;
        }
      }
    }
    return out;
  }

  private static buildCloseOnly(): string {
    let closeOnly = '';
    for (let index = 0; index < CastMarkers.QUOTE_PAIRS.length; index++) {
      const pair = CastMarkers.QUOTE_PAIRS[index];
      let isOpenSomewhere = false;
      for (let inner = 0; inner < CastMarkers.QUOTE_PAIRS.length; inner++) {
        if (CastMarkers.QUOTE_PAIRS[inner].open === pair.close) {
          isOpenSomewhere = true;
          break;
        }
      }
      if (!isOpenSomewhere && closeOnly.indexOf(pair.close) < 0) {
        closeOnly += pair.close;
      }
    }
    return closeOnly;
  }
}

/** 段内一段标记占用的区间 [start, end)。 */
export class CastRange {
  start: number;
  end: number;

  constructor(start: number, end: number) {
    this.start = start;
    this.end = end;
  }
}

/** 一段锚点对话：[start] 是开引号在喂入流里的下标，[endExclusive] 是闭引号后一位。 */
export class ClosedSpan {
  ordinal: number;
  start: number;
  endExclusive: number;

  constructor(ordinal: number, start: number, endExclusive: number) {
    this.ordinal = ordinal;
    this.start = start;
    this.endExclusive = endExclusive;
  }
}

/** 引号栈里的一帧：期望的闭符号、它占用的锚点序号（非锚点为 -1）、开符号在流里的下标。 */
class QuoteFrame {
  close: string;
  ordinal: number;
  openAt: number;

  constructor(close: string, ordinal: number, openAt: number) {
    this.close = close;
    this.ordinal = ordinal;
    this.openAt = openAt;
  }
}

/**
 * 章级「分配锚点引号」跟踪器：注入侧与测量侧各持一个实例、喂同一字符流、同规则，
 * 保证 ordinal 一致。规则：
 * - 收到与栈顶期望闭引号相同的字符 → 出栈（嵌套引号优先按闭合处理）；
 * - 收到 CLOSE_ONLY_QUOTES 的闭字符、但栈顶等的是别的闭号 → 一路弹到真正等它的那层。
 *   内层那个引号本来就没有自己的闭符号（台词里混进的英文撇号、源文漏了半边引号），
 *   不弹就等于让栈永久满着：本章之后每个开引号都进不了锚点，整章只剩下第一条胶囊；
 * - 收到引号对的开字符：只有栈空（深度 0）才算「分配锚点」、才占用下一个 ordinal；更深的嵌套引号
 *   说的还是同一个人，既不发胶囊也不排号。入栈仍然要做，否则嵌套那句的闭引号会去关外层那句。
 */
export class CastQuoteTracker {
  private stack: QuoteFrame[] = [];
  private nextOrdinal: number = 0;
  private position: number = 0;

  /** 最近一次命中的锚点 ordinal（仅 feed 返回 true 后有效）。 */
  lastCastOrdinal: number = -1;

  /** 本次 feed 是否刚好闭合了一段锚点对话（每次 feed 重置，仅返回后有效）。 */
  lastClosedSpan: ClosedSpan | undefined = undefined;

  /**
   * 已经喂进去多少个字符。跟踪器是章级共享的，lastClosedSpan 的下标因此是**整章**的；
   * 一段一段喂的调用方要先记下进段前的这个数，再减回去才能落回本段字符串。
   */
  get fedCharacters(): number {
    return this.position;
  }

  feed(ch: string): boolean {
    this.lastClosedSpan = undefined;
    const at = this.position;
    this.position = this.position + 1;
    const top = this.stack.length > 0 ? this.stack[this.stack.length - 1] : undefined;
    if (top !== undefined && ch === top.close) {
      this.stack.pop();
      if (top.ordinal >= 0) {
        this.lastClosedSpan = new ClosedSpan(top.ordinal, top.openAt, at + 1);
      }
      return false;
    }
    if (CastMarkers.CLOSE_ONLY_QUOTES.indexOf(ch) >= 0) {
      let depth = -1;
      for (let index = this.stack.length - 1; index >= 0; index--) {
        if (this.stack[index].close === ch) {
          depth = index;
          break;
        }
      }
      if (depth >= 0) {
        while (this.stack.length > depth + 1) {
          this.stack.pop();
        }
        const frame = this.stack.pop();
        if (frame !== undefined && frame.ordinal >= 0) {
          this.lastClosedSpan = new ClosedSpan(frame.ordinal, frame.openAt, at + 1);
        }
      }
      return false;
    }
    for (let index = 0; index < CastMarkers.QUOTE_PAIRS.length; index++) {
      const pair = CastMarkers.QUOTE_PAIRS[index];
      if (ch === pair.open) {
        const numbered = this.stack.length === 0;
        this.stack.push(new QuoteFrame(pair.close, numbered ? this.nextOrdinal : -1, at));
        if (numbered) {
          this.lastCastOrdinal = this.nextOrdinal;
          this.nextOrdinal = this.nextOrdinal + 1;
          return true;
        }
        return false;
      }
    }
    return false;
  }
}

/**
 * 去掉标记的那一句 + 下标还原表。
 *
 * map 把引擎回传的下标换算回正文（含标记）的绝对下标：标记是整段删掉的，
 * 所以引擎下标落在第 N 段标记之前时，要补上它前面删掉的全部字符数。
 */
export class CastSpoken {
  text: string;
  private base: number;
  private storedEnd: number;
  private markers: CastRange[];

  constructor(text: string, base: number, storedEnd: number, markers: CastRange[]) {
    this.text = text;
    this.base = base;
    this.storedEnd = storedEnd;
    this.markers = markers;
  }

  /** 原样送给引擎（标记不删）：两份下标天然一致。 */
  static passThrough(text: string, base: number = 0): CastSpoken {
    return new CastSpoken(text, base, base + text.length, []);
  }

  /** 引擎回传的下标 → 正文（含标记）的绝对下标。 */
  storedOf(spokenIndex: number): number {
    const spoken = CastSpoken.clamp(spokenIndex, 0, this.text.length);
    let removed = 0;
    for (let index = 0; index < this.markers.length; index++) {
      const range = this.markers[index];
      // 引擎下标落在这一段标记之前：它前面删掉的字符数就是 removed
      if (spoken < range.start - removed) {
        break;
      }
      removed += range.end - range.start;
    }
    return CastSpoken.clamp(this.base + spoken + removed, this.base, this.storedEnd);
  }

  private static clamp(value: number, min: number, max: number): number {
    if (value < min) {
      return min;
    }
    return value > max ? max : value;
  }
}
