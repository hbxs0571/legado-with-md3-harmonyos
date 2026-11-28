/**
 * AI 分片的最小单元（atom）切分，对应上游
 * `app/src/main/java/io/legado/app/help/readaloud/segment/AiSpeechAtomizer.kt`（65 行）。
 *
 * 「AI 理解分片」把整章的段落到模型，让模型决定哪些文字属于同一个发声片段。
 * 模型不该看到「段」这个粗粒度，因为一段里常常混着旁白 + 引号 + 旁白；
 * 所以先把段落切成「从句级」的 atom，模型只需把这些 atom 分组。
 *
 * atom 的边界来源（与上游逐条一致）：
 * - 直双引号 `"` 开合各切一刀（state 交替跟踪）；
 * - 直单引号 `'` 同样，但英文撇号（`don't`）不算；
 * - 弯引号「“‘」在字符**前面**切、「”’」在字符**后面**切；
 * - 句末标点（。！？! ?；;）之后**连带**吞掉连续闭引号再切一刀，
 *   这样「他说：“走吧。”」的收尾引号落在前一個 atom 里。
 *
 * 每个 atom 的 id 形如 `p<段号>:<起>:<止>`，供模型回传时对齐。
 */
import { CanonicalSpeechParagraph } from '../../model/readaloud/ReadAloudSpeechModels';

/** 一个 atom：段落内的一段连续文本。 */
export interface AiSpeechAtom {
  id: string;
  paragraphIndex: number;
  start: number;
  end: number;
  text: string;
}

const OPEN_QUOTES: string = '\u201c\u2018\u300c\u300e';
const CLOSE_QUOTES: string = '\u201d\u2019\u300d\u300f';
/** 句末标点后要一并吞掉的「闭引号」集合（含直引号）。 */
const ALL_CLOSE_QUOTES: string = '\u201d\u2019\u300d\u300f"\'';
const SENTENCE_ENDS: string = '\u3002\uff01\uff1f!?\uff1b;';

export class AiSpeechAtomizer {
  /** 把一段切成若干 atom；空段落返回空数组。 */
  static atomize(paragraph: CanonicalSpeechParagraph): AiSpeechAtom[] {
    const text: string = paragraph.text;
    if (text.length === 0) {
      return [];
    }
    // 上游用 sortedSetOf：去重 + 升序。这里用 Set 收集、最后排序。
    const boundaries: Set<number> = new Set<number>();
    boundaries.add(0);
    boundaries.add(text.length);
    let straightDoubleOpen: boolean = false;
    let straightSingleOpen: boolean = false;
    let index: number = 0;
    while (index < text.length) {
      const ch: string = text.charAt(index);
      if (ch === '"') {
        boundaries.add(straightDoubleOpen ? index + 1 : index);
        straightDoubleOpen = !straightDoubleOpen;
      } else if (ch === '\'' && !AiSpeechAtomizer.isWordApostrophe(text, index)) {
        boundaries.add(straightSingleOpen ? index + 1 : index);
        straightSingleOpen = !straightSingleOpen;
      } else if (OPEN_QUOTES.indexOf(ch) >= 0) {
        boundaries.add(index);
      } else if (CLOSE_QUOTES.indexOf(ch) >= 0) {
        boundaries.add(index + 1);
      }
      if (SENTENCE_ENDS.indexOf(ch) >= 0) {
        let end: number = index + 1;
        while (end < text.length && ALL_CLOSE_QUOTES.indexOf(text.charAt(end)) >= 0) {
          const tail: string = text.charAt(end);
          if (tail === '"') {
            straightDoubleOpen = false;
          }
          if (tail === '\'') {
            straightSingleOpen = false;
          }
          end++;
        }
        boundaries.add(end);
        // 上游用 `index = end - 1` 再 `index++`：跳过被吞掉的闭引号，避免重复处理。
        index = end - 1;
      }
      index++;
    }
    const sorted: number[] = Array.from(boundaries);
    sorted.sort((left: number, right: number): number => left - right);
    const atoms: AiSpeechAtom[] = [];
    for (let i = 0; i + 1 < sorted.length; i++) {
      const start: number = sorted[i];
      const end: number = sorted[i + 1];
      if (start >= end) {
        continue;
      }
      atoms.push({
        id: `p${paragraph.index}:${start}:${end}`,
        paragraphIndex: paragraph.index,
        start: start,
        end: end,
        text: text.substring(start, end)
      });
    }
    return atoms;
  }

  /** 英文撇号（`don't` 里的 `'`）不算引号：两侧都是字母数字时视为词内符号。 */
  private static isWordApostrophe(text: string, index: number): boolean {
    if (index <= 0 || index + 1 >= text.length) {
      return false;
    }
    return AiSpeechAtomizer.isLetterOrDigit(text.charAt(index - 1))
      && AiSpeechAtomizer.isLetterOrDigit(text.charAt(index + 1));
  }

  /** 与上游 `Char.isLetterOrDigit()` 在本书场景下的等价判断（拉丁、数字、汉字、假名）。 */
  private static isLetterOrDigit(ch: string): boolean {
    if (ch.length === 0) {
      return false;
    }
    const code: number = ch.charCodeAt(0);
    if (code >= 0x30 && code <= 0x39) {
      return true;
    }
    if ((code >= 0x41 && code <= 0x5a) || (code >= 0x61 && code <= 0x7a)) {
      return true;
    }
    if (code >= 0x4e00 && code <= 0x9fff) {
      return true;
    }
    return code >= 0x3040 && code <= 0x30ff;
  }
}
