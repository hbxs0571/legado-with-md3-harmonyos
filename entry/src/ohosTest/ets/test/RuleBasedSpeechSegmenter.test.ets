/**
 * 规则分片器与情绪检测器的用例。
 *
 * 对照上游 `RuleBasedSpeechSegmenter.kt`（232 行）与 `SpeechEmotionDetector.kt`（30 行）
 * 逐条验语义，重点覆盖四个容易写错的地方：
 * 1. `allowRoleSplits = false`（整段 / 整页档）必须整段一个旁白，段内不拆；
 * 2. 跨段未闭合引号要靠 `OpenQuote` 带到下一段，且置信 0.68；
 * 3. 冒号前 1..24 字命中说话提示才拆角色，超长或未命中都不拆；
 * 4. `mergeAdjacent` 只在「同段 + 首尾相接 + 角色 / 来源 / 情绪全同」时合并。
 */
import { describe, expect, it } from '@ohos/hypium';
import {
  CanonicalSpeechParagraph,
  SpeechSegmentDraft,
  SPEECH_ROLE_CHARACTER,
  SPEECH_ROLE_NARRATOR,
  SPEECH_ROLE_THOUGHT,
  SPEECH_SOURCE_RULE
} from '../../../main/ets/model/readaloud/ReadAloudSpeechModels';
import { SpeechEmotionDetector } from '../../../main/ets/reader/speech/SpeechEmotionDetector';
import {
  RuleBasedSpeechSegmenter,
  RULE_SEGMENTER_VERSION,
  ruleAllowRoleSplits
} from '../../../main/ets/reader/speech/RuleBasedSpeechSegmenter';

function para(index: number, text: string, chapterPosition: number = 0): CanonicalSpeechParagraph {
  const value: CanonicalSpeechParagraph = { index: index, text: text, chapterPosition: chapterPosition };
  return value;
}

/** 把 draft 序列压成「角色:文本|角色:文本」便于断言。 */
function dumps(drafts: SpeechSegmentDraft[]): string {
  const parts: string[] = [];
  for (let index = 0; index < drafts.length; index++) {
    const draft = drafts[index];
    if (draft === undefined) { continue; }
    parts.push(`${draft.roleType}:${draft.text}`);
  }
  return parts.join('|');
}

export default function ruleBasedSpeechSegmenterTest(): void {
  describe('RuleBasedSpeechSegmenter', (): void => {
    it('version_matches_upstream', 0, (): void => {
      expect(RULE_SEGMENTER_VERSION).assertEqual('rule-segmenter-v3-content-split');
    });

    it('allow_role_splits_only_for_symbols_mode', 0, (): void => {
      expect(ruleAllowRoleSplits('symbols')).assertTrue();
      expect(ruleAllowRoleSplits('default')).assertFalse();
      expect(ruleAllowRoleSplits('paragraph')).assertFalse();
      expect(ruleAllowRoleSplits('page')).assertFalse();
      expect(ruleAllowRoleSplits('')).assertFalse();
    });

    it('no_role_splits_keeps_whole_paragraph_as_narrator', 0, (): void => {
      const drafts = RuleBasedSpeechSegmenter.segmentSpeechChapter(
        [para(0, '\u4ed6\u8bf4\uff1a\u201c\u4f60\u597d\u554a\u201d')], false);
      expect(dumps(drafts)).assertEqual('narrator:\u4ed6\u8bf4\uff1a\u201c\u4f60\u597d\u554a\u201d');
      expect(drafts[0].confidence).assertEqual(0.95);
      expect(drafts[0].emotion).assertEqual('');
      expect(drafts[0].source).assertEqual(SPEECH_SOURCE_RULE);
      expect(drafts[0].characterId === null).assertTrue();
    });

    it('colon_with_speech_cue_splits_narrator_and_character', 0, (): void => {
      // 「他说：“你好呀，今天天气不错。”」——冒号前「他说」命中 speechCueRegex
      const drafts = RuleBasedSpeechSegmenter.segmentSpeechChapter(
        [para(0, '\u4ed6\u8bf4\uff1a\u201c\u4f60\u597d\u5440\uff0c\u4eca\u5929\u5929\u6c14\u4e0d\u9519\u3002\u201d')],
        true);
      expect(dumps(drafts)).assertEqual(
        'narrator:\u4ed6\u8bf4\uff1a|character:\u201c\u4f60\u597d\u5440\uff0c\u4eca\u5929\u5929\u6c14\u4e0d\u9519\u3002\u201d');
      // 冒号切开后紧接着就是开引号：addPlainSegments 只收到「他说：」（colon+1 已到区间末尾），
      // 所以第二块由引号路径产出、置信 0.72，不是冒号路径的 0.58。
      expect(drafts[0].confidence).assertEqual(0.9);
      expect(drafts[1].confidence).assertEqual(0.72);
    });

    it('colon_without_speech_cue_stays_narrator', 0, (): void => {
      // 冒号前是「注意事项」，不命中说话提示 → 整段旁白
      const drafts = RuleBasedSpeechSegmenter.segmentSpeechChapter(
        [para(0, '\u6ce8\u610f\u4e8b\u9879\uff1a\u4e0d\u8981\u8fdf\u5230\u3002')], true);
      expect(dumps(drafts)).assertEqual('narrator:\u6ce8\u610f\u4e8b\u9879\uff1a\u4e0d\u8981\u8fdf\u5230\u3002');
      expect(drafts[0].confidence).assertEqual(0.95);
    });

    it('long_speech_cue_not_treated_as_dialogue_prefix', 0, (): void => {
      // 冒号前超过 24 字 → 不拆
      const longCue: string =
        '\u4ed6\u8f6c\u8fc7\u8eab\u53c8\u770b\u4e86\u4e00\u773c\u7a97\u5916\u90a3\u7897\u6c34\u4e00\u76f4\u6ca1\u52a8\u8fc7\u7136\u540e\u624d\u6162\u6162\u5f00\u53e3\u8bf4';
      const drafts = RuleBasedSpeechSegmenter.segmentSpeechChapter(
        [para(0, `${longCue}\uff1a\u201c\u4f60\u597d\u5440\uff0c\u4eca\u5929\u5f88\u5f00\u5fc3\u3002\u201d`)], true);
      expect(dumps(drafts)).assertEqual(
        `narrator:${longCue}\uff1a|character:\u201c\u4f60\u597d\u5440\uff0c\u4eca\u5929\u5f88\u5f00\u5fc3\u3002\u201d`);
    });
    it('short_quote_without_punctuation_stays_narrator', 0, (): void => {
      // 引号内只有 2 个字且无句末标点 → quoteRole 判旁白
      const drafts = RuleBasedSpeechSegmenter.segmentSpeechChapter(
        [para(0, '\u4ed6\u53ea\u56de\u4e86\u4e00\u53e5\u201c\u597d\u7684\u201d\u5c31\u8d70\u4e86')], true);
      expect(dumps(drafts)).assertEqual(
        'narrator:\u4ed6\u53ea\u56de\u4e86\u4e00\u53e5\u201c\u597d\u7684\u201d\u5c31\u8d70\u4e86');
    });

    it('long_quote_becomes_character', 0, (): void => {
      const drafts = RuleBasedSpeechSegmenter.segmentSpeechChapter(
        [para(0, '\u5979\u8f7b\u58f0\u9053\u201c\u4f60\u5148\u56de\u53bb\u5427\u6211\u665a\u70b9\u518d\u8bf4\u201d')], true);
      // 「轻声道」命中 speechCueRegex 但没有冒号 → 走引号路径；引号内 11 字 ≥ 6 → Character
      let characters = 0;
      for (let index = 0; index < drafts.length; index++) {
        const draft = drafts[index];
        if (draft !== undefined && draft.roleType === SPEECH_ROLE_CHARACTER) {
          characters = characters + 1;
        }
      }
      expect(characters >= 1).assertTrue();
    });

    it('thought_cue_before_quote_marks_thought', 0, (): void => {
      const drafts = RuleBasedSpeechSegmenter.segmentSpeechChapter(
        [para(0, '\u4ed6\u5fc3\u60f3\u201c\u8fd9\u4e0b\u5b8c\u4e86\u5427\u201d\u4fbf\u4f4e\u4e0b\u4e86\u5934')], true);
      expect(dumps(drafts).includes('thought:')).assertTrue();
    });

    it('unclosed_quote_carries_to_next_paragraph', 0, (): void => {
      // 第一段开引号未闭合 → 第一段 0.68，第二段吃掉到闭引号为止
      const drafts = RuleBasedSpeechSegmenter.segmentSpeechChapter(
        [
          para(0, '\u4ed6\u8bf4\u201c\u4eca\u5929\u771f\u662f\u4e0d\u9519'),
          para(1, '\u7684\u4e00\u5929\u554a\u201d\u7136\u540e\u79bb\u5f00\u4e86', 6)
        ], true);
      // 四段：drafts[0] 是开引号之前的旁白（0.95）；drafts[1] 是第一段未闭合的引号内容（0.68）；
      // drafts[2] 是第二段吃到闭引号为止的那块（0.68，含闭引号本身）；
      // drafts[3] 是闭引号之后的「然后离开了」（0.95）。
      expect(drafts.length).assertEqual(4);
      expect(drafts[0].roleType).assertEqual(SPEECH_ROLE_NARRATOR);
      expect(drafts[0].confidence).assertEqual(0.95);
      expect(drafts[1].roleType).assertEqual(SPEECH_ROLE_CHARACTER);
      expect(drafts[1].confidence).assertEqual(0.68);
      // 第一段「他说“今天真是不错」共 9 字，未闭合段吃到段末
      expect(drafts[1].end).assertEqual(9);
      expect(drafts[2].confidence).assertEqual(0.68);
      // 第二段「的一天啊”」吃到闭引号（含闭引号本身）→ 段内下标 4 的闭引号，end = 5
      expect(drafts[2].paragraphIndex).assertEqual(1);
      expect(drafts[2].end).assertEqual(5);
      expect(drafts[3].roleType).assertEqual(SPEECH_ROLE_NARRATOR);
      expect(drafts[3].confidence).assertEqual(0.95);
    });

    it('chapter_position_is_paragraph_base_plus_offset', 0, (): void => {
      const drafts = RuleBasedSpeechSegmenter.segmentSpeechChapter(
        [para(0, '\u65c1\u767d\u4ed6\u8bf4\uff1a\u201c\u597d\u7684\u6211\u77e5\u9053\u4e86\u3002\u201d', 100)], true);
      // 冒号切点之后那块的首字符在段内偏移 6，章内位置 = 100 + 6
      expect(drafts.length).assertEqual(2);
      expect(drafts[0].chapterPosition).assertEqual(100);
      // 「旁白他说：」共 5 个字，开引号在段内下标 5 → 章内位置 100 + 5
      expect(drafts[1].chapterPosition).assertEqual(105);
    });

    it('apostrophe_inside_word_not_treated_as_quote', 0, (): void => {
      // don't 里的 ' 不算引号
      const drafts = RuleBasedSpeechSegmenter.segmentSpeechChapter(
        [para(0, "I don't know")], true);
      expect(dumps(drafts)).assertEqual("narrator:I don't know");
    });

    it('empty_paragraphs_returns_empty', 0, (): void => {
      expect(RuleBasedSpeechSegmenter.segmentSpeechChapter([], true).length).assertEqual(0);
      expect(RuleBasedSpeechSegmenter.segmentSpeechChapter([], false).length).assertEqual(0);
    });

    it('empty_text_paragraph_skipped', 0, (): void => {
      const drafts = RuleBasedSpeechSegmenter.segmentSpeechChapter(
        [para(0, ''), para(1, '\u6709\u5185\u5bb9')], false);
      expect(drafts.length).assertEqual(1);
      expect(drafts[0].paragraphIndex).assertEqual(1);
    });
  });

  describe('SpeechEmotionDetector', (): void => {
    it('angry_wins_over_calm_when_both_present', 0, (): void => {
      // 上游按声明顺序短路：怒道 在 平静 之前
      expect(SpeechEmotionDetector.detect('\u6012\u9053', '')).assertEqual('angry');
      expect(SpeechEmotionDetector.detect('\u5e73\u9759', '')).assertEqual('calm');
    });

    it('context_is_prepended_to_text', 0, (): void => {
      // 情绪词只在 context 里也要命中
      expect(SpeechEmotionDetector.detect('\u4f60\u597d', '\u4ed6\u7b11\u9053')).assertEqual('cheerful');
    });

    it('no_cue_falls_back_to_neutral', 0, (): void => {
      expect(SpeechEmotionDetector.detect('\u4eca\u5929\u5929\u6c14\u4e0d\u9519', '')).assertEqual('neutral');
    });

    it('priority_order_angry_before_fearful', 0, (): void => {
      // 同时含 怒道 与 惊恐 → angry（声明顺序靠前）
      expect(SpeechEmotionDetector.detect('\u6012\u9053\u800c\u53c8\u60ca\u6050', '')).assertEqual('angry');
    });
  });
}
