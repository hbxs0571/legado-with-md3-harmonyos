/**
 * 把一段朗读文字按正则角色规则切开。
 *
 * 上游：app/src/main/java/io/legado/app/help/readaloud/cast/RegexCastSplitter.kt（152 行）。
 * 纯函数，不碰数据库也不碰引擎：切完的每一块带着「这段用哪个音色念」或「这块文字不念、
 * 改放这段音频」。朗读单元是按章内坐标排的，所以切出来的块必须各自带绝对起点，
 * 中间被吃掉的那段文字就地留一个空洞（后面的单元起点跟着往后挪，区间不重叠就行）。
 *
 * 匹配定位用**抹平版**文字（角色标记等长替换成空格，见 `CastMarkers.blank`）：只在标记
 * 之外找命中，但切片仍切原文，下标两边一致。
 *
 * 音效串的格式本文件是唯一定义处（`SOUND_SEPARATOR` / `OFFSET_SEPARATOR`），
 * 生产方是 `split`，解析方是 `readaloud/ReaderCueSounds.ets`，两边必须用同一对分隔符。
 */
import { RegexCastEffect } from './RegexCastStore';

/**
 * 切出来的一块。
 * - `voiceId` 非空 = 这一块换那个音色念（优先级在装配侧落地）；
 * - `sound` 非空 = 这一块起播时并行放这些音频（多条以 `SOUND_SEPARATOR` 分隔）。
 */
export interface RegexCastPart {
  /** 这一块在整章正文里的绝对起点。 */
  start: number;
  text: string;
  /** 换这个音色念；`undefined` 表示这条规则不换音色。 */
  voiceId: string | undefined;
  /** 要并行播放的音频串，空串 = 没有。 */
  sound: string;
  /** 命中它的那条规则叫什么：只进日志，认得出是哪条规则顶掉了原声。 */
  label: string;
  /** 命中它的那条规则的变声器预设名，空串 = 不变声。 */
  voiceEffect: string;
}

/** `split` 的产物。`parts` 为空时（整段文字都被「不念」吃掉），`trailingSound` 交给下一个单元。 */
export interface RegexCastSplitResult {
  parts: RegexCastPart[];
  trailingSound: string;
}

/** 一条命中：区间 + 规则在 effects 里的下标（rank，用于同位置排序）。 */
class RegexCastHit {
  start: number = 0;
  end: number = 0;
  rank: number = 0;
  voiceId: string | undefined = undefined;
  soundPath: string | undefined = undefined;
  label: string = '';
  voiceEffect: string = '';

  constructor(start: number, end: number, rank: number, effect: RegexCastEffect) {
    this.start = start;
    this.end = end;
    this.rank = rank;
    this.voiceId = effect.voiceId;
    this.soundPath = effect.soundPath;
    this.label = effect.label;
    this.voiceEffect = effect.voiceEffect;
  }
}

/** 多条音频挂在同一个朗读单元上时的分隔符。 */
export const SOUND_SEPARATOR: string = '\n';

/** 一条音频的「延迟千分位」分隔符；解析端按行内第一个该字符拆分。 */
export const OFFSET_SEPARATOR: string = '#';

export class RegexCastSplitter {
  /** 两段音效串并成一段（去重、保持 `SOUND_SEPARATOR` 格式），对齐上游 `mergeSound`。 */
  static mergeSound(left: string, right: string): string {
    const merged: string[] = [];
    const push = (value: string): void => {
      const trimmed = value.trim();
      if (trimmed.length === 0) {
        return;
      }
      if (merged.indexOf(trimmed) < 0) {
        merged.push(trimmed);
      }
    };
    const leftParts = left.split(SOUND_SEPARATOR);
    for (let i = 0; i < leftParts.length; i++) {
      push(leftParts[i]);
    }
    const rightParts = right.split(SOUND_SEPARATOR);
    for (let i = 0; i < rightParts.length; i++) {
      push(rightParts[i]);
    }
    return merged.join(SOUND_SEPARATOR);
  }

  /** 单块（没命中任何规则时的退化形态），`sound` 可为空。 */
  static plainPart(start: number, text: string): RegexCastPart {
    return { start: start, text: text, voiceId: undefined, sound: '', label: '', voiceEffect: '' };
  }

  /**
   * 切一块正文。`base` 是 `raw` 在整章里的绝对起点；`blanked` 是 `raw` 抹掉角色标记后
   * 的等长版本（只用于定位，切片仍切 `raw`）。
   */
  static split(base: number, raw: string, blanked: string, effects: RegexCastEffect[]): RegexCastSplitResult {
    if (raw.length === 0) {
      return { parts: [], trailingSound: '' };
    }
    if (effects.length === 0) {
      return { parts: [RegexCastSplitter.plainPart(base, raw)], trailingSound: '' };
    }
    const hits: RegexCastHit[] = [];
    for (let rank = 0; rank < effects.length; rank++) {
      const effect = effects[rank];
      if (effect === undefined) {
        continue;
      }
      // g 正则的 lastIndex 会跨调用残留，每次都重建一份。
      const pattern = new RegExp(effect.pattern.source,
        effect.pattern.flags.indexOf('g') >= 0 ? effect.pattern.flags : `${effect.pattern.flags}g`);
      let match = pattern.exec(blanked);
      while (match !== null) {
        const from = match.index;
        const to = from + match[0].length;
        // 空命中（如 `a*` 匹配空串）会把文字切成无穷块，直接不收。
        if (to > from) {
          hits.push(new RegexCastHit(from, to, rank, effect));
        }
        if (match[0].length === 0) {
          pattern.lastIndex = pattern.lastIndex + 1;
        }
        match = pattern.exec(blanked);
      }
    }
    if (hits.length === 0) {
      return { parts: [RegexCastSplitter.plainPart(base, raw)], trailingSound: '' };
    }
    // 同一位置只应用排序在前的那条规则；起点相同的按 rank 升序。
    hits.sort((a: RegexCastHit, b: RegexCastHit): number => {
      if (a.start !== b.start) {
        return a.start - b.start;
      }
      return a.rank - b.rank;
    });

    const parts: RegexCastPart[] = [];
    const pendingPath: string[] = [];
    const pendingAt: number[] = [];
    let text: string = '';
    let blockStart: number = -1;

    const append = (from: number, to: number): void => {
      if (to <= from) {
        return;
      }
      if (blockStart < 0) {
        blockStart = from;
      }
      text = text + raw.substring(from, to);
    };

    /**
     * 收一块。
     *
     * 音效只把命中的那几个字从文字里抠掉、把音频挂在这一块上，**不另起一块**：
     * 一个朗读单元对应一次向 TTS 引擎要音频的请求，整条合成链路是串行的，
     * 多一个单元就多一次串行等待。音频按命中字符在单元内的占比（千分位）延迟起播。
     *
     * 只剩空白的块（正文每段开头的两个全角空格、命中正好在段首时最常见）**不成块**：
     * 它送进引擎只会得到一段无声音频，听感就是命中前先空一下。留着的音效不丢，
     * 跟着 `pending` 挂到后面那一块上（整段都没有实文时走 `trailingSound`）。
     */
    const close = (): void => {
      if (blockStart < 0) {
        return;
      }
      const spoken: string = text;
      if (spoken.trim().length === 0) {
        text = '';
        blockStart = -1;
        return;
      }
      const length: number = Math.max(1, spoken.length);
      const sounds: string[] = [];
      for (let i = 0; i < pendingPath.length; i++) {
        const path = pendingPath[i];
        const at = pendingAt[i];
        if (path === undefined || at === undefined) {
          continue;
        }
        const permille: number = Math.max(0, Math.min(1000, Math.trunc((at - blockStart) * 1000 / length)));
        sounds.push(permille > 0 ? `${path}${OFFSET_SEPARATOR}${permille}` : path);
      }
      parts.push({
        start: base + blockStart,
        text: spoken,
        voiceId: undefined,
        sound: sounds.join(SOUND_SEPARATOR),
        label: '',
        voiceEffect: ''
      });
      pendingPath.length = 0;
      pendingAt.length = 0;
      text = '';
      blockStart = -1;
    };

    let cursor: number = 0;
    for (let i = 0; i < hits.length; i++) {
      const hit = hits[i];
      if (hit === undefined || hit.start < cursor) {
        // 与前一条重叠：整条丢掉（上游 `if (hit.start < cursor) return@forEach`）。
        continue;
      }
      append(cursor, hit.start);
      cursor = hit.end;
      if (hit.voiceId !== undefined && hit.voiceId.length > 0) {
        // 换音色必须单独成一块：一块只有一个音色（变声器同理，一块只套一个预设）。
        close();
        parts.push({
          start: base + hit.start,
          text: raw.substring(hit.start, hit.end),
          voiceId: hit.voiceId,
          sound: '',
          label: hit.label,
          voiceEffect: hit.voiceEffect
        });
      } else if (hit.soundPath !== undefined && hit.soundPath.length > 0) {
        pendingPath.push(hit.soundPath);
        pendingAt.push(hit.start);
      }
    }
    append(cursor, raw.length);
    close();

    if (parts.length === 0) {
      // 整段都被「不念」吃掉：音频交给下一个单元。
      const trailing: string[] = [];
      for (let i = 0; i < pendingPath.length; i++) {
        const path = pendingPath[i];
        if (path !== undefined && path.length > 0) {
          trailing.push(path);
        }
      }
      return { parts: [], trailingSound: trailing.join(SOUND_SEPARATOR) };
    }
    if (pendingPath.length > 0) {
      // 音频落在整段末尾、没有「后面那块」可挂：并到最后一块上，随它起播响。
      const trailing: string[] = [];
      for (let i = 0; i < pendingPath.length; i++) {
        const path = pendingPath[i];
        if (path !== undefined && path.length > 0) {
          trailing.push(path);
        }
      }
      const lastIndex = parts.length - 1;
      const last = parts[lastIndex];
      if (last !== undefined) {
        last.sound = RegexCastSplitter.mergeSound(last.sound, trailing.join(SOUND_SEPARATOR));
      }
    }
    return { parts: parts, trailingSound: '' };
  }
}
