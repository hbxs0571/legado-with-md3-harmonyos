/**
 * 规则分片器，逐条对齐上游
 * `app/src/main/java/io/legado/app/help/readaloud/segment/RuleBasedSpeechSegmenter.kt`（232 行）。
 *
 * 它把一章的规范化段落切成「朗读片段」，并给每段判定：
 * - `roleType`：旁白 / 角色台词 / 心声 / 未知
 * - `confidence`：这次判定的可信度（供后续 AI 补全决定要不要动它）
 * - `emotion`：这一句该用什么情绪念（走 `SpeechEmotionDetector`）
 *
 * 关键的上游语义（照抄，不自行优化）：
 * 1. `allowRoleSplits = false`（整段 / 整页划分）时**每段整段一个 Narrator / 0.95**，
 *    段内不再按引号或冒号拆——这是「默认就是整段」的直接体现（见上游 `ContentSplitPolicies.forMode`）。
 * 2. 跨段未闭合的引号用 `OpenQuote` 携带到下一段：本段收 0.68 置信，下一段先吃掉到闭引号为止。
 * 3. 引号内的文本按 `quoteRole` 判角色，判为角色 / 心声时给 0.72，旁白时给 0.72 但情绪留空。
 * 4. 冒号前 1..24 字命中 `speechCueRegex`（说 / 问道 / 笑道…）时切成
 *    `Narrator(0.9)` + `Character(0.58)` 两段，后者带情绪。
 * 5. `mergeAdjacent` 把「同段、首尾相接、角色 / 来源 / 情绪全同」的相邻段合并，置信取较小值。
 *
 * 本地与上游的两处表达差异（语义等价）：
 * - 上游 `CanonicalSpeechParagraph.segment(...)` 是扩展函数、`characterId` / `voiceEffect` / `source`
 *   走 data class 默认值；ArkTS 接口没有默认值，故统一由 `makeDraft` 补齐为
 *   `null` / 空串 / `rule`。
 * - 上游 `String.isLetterOrDigit` 是 Unicode 语义；本地按码点判断常用区（ASCII 数字字母、
 *   CJK 统一表意文字、日文假名），只为判断英文撇号 `'` 是不是词内撇号，覆盖面足够。
 */

import {
  CanonicalSpeechParagraph,
  SpeechResolutionSource,
  SpeechRoleType,
  SpeechSegmentDraft,
  SPEECH_ROLE_CHARACTER,
  SPEECH_ROLE_NARRATOR,
  SPEECH_ROLE_THOUGHT,
  SPEECH_SOURCE_RULE
} from '../../model/readaloud/ReadAloudSpeechModels';
import { SpeechEmotionDetector } from './SpeechEmotionDetector';

/** 上游 `RuleBasedSpeechSegmenter.VERSION`：参与缓存键，改语义必须改它。 */
export const RULE_SEGMENTER_VERSION: string = 'rule-segmenter-v3-content-split';

/** 上游 `OpenQuote`：跨段携带的未闭合引号状态。 */
interface OpenQuote {
  /** 该配对的闭引号字符。 */
  close: string;
  /** 引号内文本的角色判定。 */
  roleType: SpeechRoleType;
  /** 引号内文本的的情绪判定。 */
  emotion: string;
}

/**
 * 上游 `ContentSplitPolicies.forMode` 的 mode→allowRoleSplits 映射，落到本地四档存储值：
 * - `symbols`（按符号）→ 允许段内角色拆分；
 * - `default`（默认，上游把它重写成 Paragraph）/ `paragraph`（整段）/ `page`（整页）→ 不允许。
 *
 * 上游注释原话：「默认就是整段」——划分方式与多角色朗读是两个独立设置，
 * 开了多角色不该偷偷把句子切碎；段内的台词边界由 `CastSpeechOverlay` 在整段之上切开。
 */
export function ruleAllowRoleSplits(contentSplitMode: string): boolean {
  return contentSplitMode === 'symbols';
}

/** 规则分片器。 */
export class RuleBasedSpeechSegmenter {
  /** 上游 `quotePairs`：开引号 → 闭引号。`"` 与 `'` 自配对。 */
  private static readonly QUOTE_PAIRS: Map<string, string> = new Map<string, string>([
    ['\u201c', '\u201d'],  // “ ”
    ['\u2018', '\u2019'],  // ‘ ’
    ['\u300c', '\u300d'],  // 「 」
    ['\u300e', '\u300f'],  // 『 』
    ['"', '"'],
    ['\'', '\'']
  ]);

  /** 上游 `sentencePunctuation`：判断引号内文本像不像「一整句」。 */
  private static readonly SENTENCE_PUNCTUATION: string = '\u3002\uff01\uff1f\u2026!?';

  /** 上游 `thoughtCueRegex`：引号前 24 字里出现这些词就判成心声。 */
  private static readonly THOUGHT_CUE_REGEX: RegExp = /(?:\u5fc3\u60f3|\u5fc3\u9053|\u6697\u9053|\u60f3\u9053)[\uff0c,\uff1a:\s]*$/;

  /** 上游 `speechCueRegex`：冒号前 1..24 字是「某某说 / 问道 / 笑道…」才拆角色。 */
  private static readonly SPEECH_CUE_REGEX: RegExp =
    /(?:\u8bf4|\u8bf4\u9053|\u95ee|\u95ee\u9053|\u7b54|\u7b54\u9053|\u558a|\u558a\u9053|\u53eb|\u53eb\u9053|\u559d\u9053|\u7b11\u9053|\u4f4e\u58f0\u9053|\u6c89\u58f0\u9053|\u6012\u9053|\u5f00\u53e3\u9053)$/;

  /**
   * 上游 `segment(paragraphs, policy)` 的主入口。
   * `allowRoleSplits` 用 `ruleAllowRoleSplits(contentSplitMode)` 算出来传进来。
   */
  static segmentSpeechChapter(
    paragraphs: CanonicalSpeechParagraph[],
    allowRoleSplits: boolean
  ): SpeechSegmentDraft[] {
    const result: SpeechSegmentDraft[] = [];
    if (paragraphs.length === 0) {
      return result;
    }
    if (!allowRoleSplits) {
      // 整段 / 整页划分：段落即单元，段内不再切分。
      for (let index = 0; index < paragraphs.length; index++) {
        const paragraph: CanonicalSpeechParagraph = paragraphs[index];
        const text: string = paragraph.text;
        if (text.length === 0) {
          continue;
        }
        result.push(RuleBasedSpeechSegmenter.makeDraft(
          paragraph, 0, text.length, SPEECH_ROLE_NARRATOR, 0.95, ''
        ));
      }
      return result;
    }
    let openQuote: OpenQuote | null = null;
    for (let index = 0; index < paragraphs.length; index++) {
      const paragraph: CanonicalSpeechParagraph = paragraphs[index];
      const text: string = paragraph.text;
      if (text.length === 0) {
        continue;
      }
      let cursor: number = 0;
      if (openQuote !== null) {
        const carried: OpenQuote = openQuote;
        const closeIndex: number = text.indexOf(carried.close);
        if (closeIndex < 0) {
          // 整段都还在引号里：整段收下，引号继续往下带。
          result.push(RuleBasedSpeechSegmenter.makeDraft(
            paragraph, 0, text.length, carried.roleType, 0.68, carried.emotion
          ));
          continue;
        }
        result.push(RuleBasedSpeechSegmenter.makeDraft(
          paragraph, 0, closeIndex + 1, carried.roleType, 0.68, carried.emotion
        ));
        cursor = closeIndex + 1;
        openQuote = null;
      }
      while (cursor < text.length) {
        const openIndex: number = RuleBasedSpeechSegmenter.indexOfNextQuote(text, cursor);
        if (openIndex < 0) {
          RuleBasedSpeechSegmenter.addPlainSegments(result, paragraph, cursor, text.length);
          break;
        }
        RuleBasedSpeechSegmenter.addPlainSegments(result, paragraph, cursor, openIndex);
        const open: string = text.charAt(openIndex);
        const closeChar: string | undefined = RuleBasedSpeechSegmenter.QUOTE_PAIRS.get(open);
        if (closeChar === undefined) {
          // 上游 `getValue` 会抛；`indexOfNextQuote` 保证进不来，这里只做防御。
          break;
        }
        const closeIndex: number = text.indexOf(closeChar, openIndex + 1);
        const roleType: SpeechRoleType =
          RuleBasedSpeechSegmenter.quoteRole(text, openIndex, closeIndex);
        const context: string = text.substring(Math.max(0, openIndex - 32), openIndex);
        const spokenEnd: number = closeIndex < 0 ? text.length : closeIndex;
        const spokenText: string = text.substring(openIndex + 1, spokenEnd);
        const emotion: string = roleType === SPEECH_ROLE_NARRATOR
          ? ''
          : SpeechEmotionDetector.detect(spokenText, context);
        if (closeIndex < 0) {
          result.push(RuleBasedSpeechSegmenter.makeDraft(
            paragraph, openIndex, text.length, roleType, 0.68, emotion
          ));
          const quote: OpenQuote = { close: closeChar, roleType: roleType, emotion: emotion };
          openQuote = quote;
          break;
        }
        result.push(RuleBasedSpeechSegmenter.makeDraft(
          paragraph, openIndex, closeIndex + 1, roleType, 0.72, emotion
        ));
        cursor = closeIndex + 1;
      }
    }
    return RuleBasedSpeechSegmenter.mergeAdjacent(result);
  }

  /**
   * 上游 `CanonicalSpeechParagraph.segment(...)` 的等价物。
   * `chapterPosition` 是段首在整章 body 中的绝对位置，**由段落基址 + 段内偏移算出**，
   * 调用方不得自行累加（上游注释：按页切分不引入换行符，累加会漂移）。
   */
  private static makeDraft(
    paragraph: CanonicalSpeechParagraph,
    start: number,
    end: number,
    roleType: SpeechRoleType,
    confidence: number,
    emotion: string
  ): SpeechSegmentDraft {
    const draft: SpeechSegmentDraft = {
      paragraphIndex: paragraph.index,
      start: start,
      end: end,
      chapterPosition: paragraph.chapterPosition + start,
      text: paragraph.text.substring(start, end),
      roleType: roleType,
      confidence: confidence,
      emotion: emotion,
      characterId: null,
      voiceEffect: '',
      source: SPEECH_SOURCE_RULE
    };
    return draft;
  }

  /**
   * 上游 `addPlainSegments`：引号外的文本怎么切。
   * 冒号前 1..24 字是说话提示（说 / 问道 / 笑道…）时切 `Narrator(0.9)` + `Character(0.58)`，
   * 否则整段 `Narrator(0.95)`。
   */
  private static addPlainSegments(
    output: SpeechSegmentDraft[],
    paragraph: CanonicalSpeechParagraph,
    start: number,
    end: number
  ): void {
    if (start >= end) {
      return;
    }
    const text: string = paragraph.text;
    let colon: number = -1;
    for (let index = start; index < end; index++) {
      const value: string = text.charAt(index);
      if (value === '\uff1a' || value === ':') {
        colon = index;
        break;
      }
    }
    if (colon >= 0) {
      const cue: string = RuleBasedSpeechSegmenter.trimEnd(text.substring(start, colon));
      if (cue.length >= 1 && cue.length <= 24
        && RuleBasedSpeechSegmenter.SPEECH_CUE_REGEX.test(cue)) {
        output.push(RuleBasedSpeechSegmenter.makeDraft(
          paragraph, start, colon + 1, SPEECH_ROLE_NARRATOR, 0.9, ''
        ));
        if (colon + 1 < end) {
          const emotion: string = SpeechEmotionDetector.detect(
            text.substring(colon + 1, end), cue
          );
          output.push(RuleBasedSpeechSegmenter.makeDraft(
            paragraph, colon + 1, end, SPEECH_ROLE_CHARACTER, 0.58, emotion
          ));
        }
        return;
      }
    }
    output.push(RuleBasedSpeechSegmenter.makeDraft(
      paragraph, start, end, SPEECH_ROLE_NARRATOR, 0.95, ''
    ));
  }

  /**
   * 上游 `quoteRole`：引号里这段话是谁说的。
   * 1. 引号前 24 字命中 `thoughtCueRegex`（心想 / 暗道…）→ 心声
   * 2. 引号未闭合 → 角色（后面肯定还有内容）
   * 3. 引号内长度 ≥ 6 或含句末标点 → 角色；否则旁白（短的「是的」之类算旁白）
   */
  private static quoteRole(text: string, openIndex: number, closeIndex: number): SpeechRoleType {
    const contextBefore: string = text.substring(Math.max(0, openIndex - 24), openIndex);
    if (RuleBasedSpeechSegmenter.THOUGHT_CUE_REGEX.test(contextBefore)) {
      return SPEECH_ROLE_THOUGHT;
    }
    if (closeIndex < 0) {
      return SPEECH_ROLE_CHARACTER;
    }
    const inner: string = text.substring(openIndex + 1, closeIndex).trim();
    if (inner.length >= 6 || RuleBasedSpeechSegmenter.hasSentencePunctuation(inner)) {
      return SPEECH_ROLE_CHARACTER;
    }
    return SPEECH_ROLE_NARRATOR;
  }

  /** 上游 `inner.any(sentencePunctuation::contains)`。 */
  private static hasSentencePunctuation(text: string): boolean {
    for (let index = 0; index < text.length; index++) {
      if (RuleBasedSpeechSegmenter.SENTENCE_PUNCTUATION.indexOf(text.charAt(index)) >= 0) {
        return true;
      }
    }
    return false;
  }

  /** 上游 `String.indexOfNextQuote`：跳过英文词内撇号后找下一个开引号。 */
  private static indexOfNextQuote(text: string, start: number): number {
    let index: number = start;
    while (index < text.length) {
      const value: string = text.charAt(index);
      if (RuleBasedSpeechSegmenter.QUOTE_PAIRS.has(value)
        && !RuleBasedSpeechSegmenter.isWordApostrophe(text, index)) {
        return index;
      }
      index++;
    }
    return -1;
  }

  /** 上游 `String.isWordApostrophe`：`'` 两侧都是字母数字时算英文撇号（don't），不是引号。 */
  private static isWordApostrophe(text: string, index: number): boolean {
    if (text.charAt(index) !== '\'') {
      return false;
    }
    const before: string = index - 1 < 0 ? '' : text.charAt(index - 1);
    const after: string = index + 1 >= text.length ? '' : text.charAt(index + 1);
    return RuleBasedSpeechSegmenter.isLetterOrDigit(before)
      && RuleBasedSpeechSegmenter.isLetterOrDigit(after);
  }

  /**
   * 上游 `Char.isLetterOrDigit` 的本地近似：ASCII 数字 / 字母、CJK 统一表意文字、日文假名。
   * 只用于判英文撇号，不需要覆盖全部 Unicode 类别。
   */
  private static isLetterOrDigit(value: string): boolean {
    if (value.length === 0) {
      return false;
    }
    const code: number = value.charCodeAt(0);
    if (code >= 0x30 && code <= 0x39) {
      return true;
    }
    if (code >= 0x41 && code <= 0x5A) {
      return true;
    }
    if (code >= 0x61 && code <= 0x7A) {
      return true;
    }
    if (code >= 0x4E00 && code <= 0x9FFF) {
      return true;
    }
    if (code >= 0x3040 && code <= 0x30FF) {
      return true;
    }
    return false;
  }

  /** 上游 `trimEnd()`（Kotlin 的 `String.trimEnd()` 去尾部空白）。 */
  private static trimEnd(text: string): string {
    let end: number = text.length;
    while (end > 0) {
      const value: string = text.charAt(end - 1);
      if (value === ' ' || value === '\t' || value === '\n' || value === '\r'
        || value === '\u3000') {
        end--;
        continue;
      }
      break;
    }
    return text.substring(0, end);
  }

  /**
   * 上游 `mergeAdjacent`：相邻且同段、首尾相接、角色 / 来源 / 情绪全同的段合并，
   * `confidence` 取较小值（合并后可信度不能高于任一半）。
   */
  private static mergeAdjacent(segments: SpeechSegmentDraft[]): SpeechSegmentDraft[] {
    if (segments.length < 2) {
      return segments;
    }
    const result: SpeechSegmentDraft[] = [];
    for (let index = 0; index < segments.length; index++) {
      const segment: SpeechSegmentDraft = segments[index];
      if (result.length === 0) {
        result.push(segment);
        continue;
      }
      const previous: SpeechSegmentDraft = result[result.length - 1];
      const mergeable: boolean = previous.paragraphIndex === segment.paragraphIndex
        && previous.end === segment.start
        && previous.roleType === segment.roleType
        && previous.source === segment.source
        && previous.emotion === segment.emotion;
      if (!mergeable) {
        result.push(segment);
        continue;
      }
      const merged: SpeechSegmentDraft = {
        paragraphIndex: previous.paragraphIndex,
        start: previous.start,
        end: segment.end,
        chapterPosition: previous.chapterPosition,
        text: previous.text + segment.text,
        roleType: previous.roleType,
        confidence: Math.min(previous.confidence, segment.confidence),
        emotion: previous.emotion,
        characterId: previous.characterId,
        voiceEffect: previous.voiceEffect,
        source: previous.source
      };
      result[result.length - 1] = merged;
    }
    return result;
  }
}
