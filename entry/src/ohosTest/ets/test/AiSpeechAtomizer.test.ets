import { describe, expect, it } from '@ohos/hypium';
import { AiSpeechAtomizer } from '../../../main/ets/reader/speech/AiSpeechAtomizer';
import {
  CanonicalSpeechParagraph,
  ChapterSpeechSegment,
  SPEECH_ROLE_CHARACTER,
  SPEECH_ROLE_NARRATOR,
  SPEECH_ROLE_THOUGHT,
  SPEECH_SOURCE_RULE,
  SpeakerCharacter
} from '../../../main/ets/model/readaloud/ReadAloudSpeechModels';
import { LocalCharacterSpeakerResolver } from '../../../main/ets/reader/speech/LocalCharacterSpeakerResolver';

/** 造一段（章内位置默认 0）。 */
function para(index: number, text: string, chapterPosition: number = 0): CanonicalSpeechParagraph {
  const value: CanonicalSpeechParagraph = {
    index: index,
    text: text,
    chapterPosition: chapterPosition
  };
  return value;
}

/** 造一个片段。 */
function segment(
  paragraphIndex: number,
  start: number,
  end: number,
  text: string,
  roleType: string
): ChapterSpeechSegment {
  const value: ChapterSpeechSegment = {
    id: `p${paragraphIndex}:${start}:${end}`,
    analysisId: 'analysis-test',
    bookUrl: 'test://book',
    chapterIndex: 0,
    paragraphIndex: paragraphIndex,
    start: start,
    end: end,
    chapterPosition: start,
    text: text,
    roleType: roleType as 'narrator' | 'character' | 'thought' | 'unknown',
    characterId: null,
    characterName: '',
    emotion: '',
    voiceEffect: '',
    confidence: 0.72,
    source: SPEECH_SOURCE_RULE,
    userLocked: false,
    createdAt: 0,
    updatedAt: 0
  };
  return value;
}

/** 造一个角色。 */
function character(id: string, name: string, aliases: string[]): SpeakerCharacter {
  const value: SpeakerCharacter = {
    id: id,
    name: name,
    aliases: aliases,
    role: '',
    voiceGender: 'unknown',
    voiceAgeBand: 'unknown',
    updatedAt: 0
  };
  return value;
}

/** 把 atom 拼成「起-止:文本」，便于整体比对。 */
function dumpAtoms(paragraph: CanonicalSpeechParagraph): string {
  const atoms = AiSpeechAtomizer.atomize(paragraph);
  const parts: string[] = [];
  for (let i = 0; i < atoms.length; i++) {
    parts.push(`${atoms[i].start}-${atoms[i].end}:${atoms[i].text}`);
  }
  return parts.join('|');
}

export default function aiSpeechAtomizerTest(): void {
  describe('AiSpeechAtomizer', (): void => {
    it('empty_paragraph_returns_empty', 0, (): void => {
      expect(AiSpeechAtomizer.atomize(para(0, '')).length).assertEqual(0);
    });

    it('plain_paragraph_single_atom', 0, (): void => {
      expect(dumpAtoms(para(0, '这是一段普通旁白'))).assertEqual('0-8:这是一段普通旁白');
    });

    it('curly_quote_splits_before_open_and_after_close', 0, (): void => {
      // 开引号在字符**之前**切、闭引号在字符**之后**切 → 引号贴在外侧，整段仍是一块。
      expect(dumpAtoms(para(0, '\u201c\u4f60\u597d\u201d'))).assertEqual('0-4:\u201c\u4f60\u597d\u201d');
    });

    it('sentence_end_swallows_following_close_quote', 0, (): void => {
      // 句末「。」之后连带吞掉闭引号再切：收尾引号留在前一个 atom 里
      // 句末「。」之后连带吞掉闭引号再切：收尾引号留在前一块，后面的旁白单独成块。
      expect(dumpAtoms(para(0, '\u201c\u8d70\u5427\u3002\u201d\u4ed6\u8bf4'))).assertEqual(
        '0-5:\u201c\u8d70\u5427\u3002\u201d|5-7:\u4ed6\u8bf4'
      );
    });

    it('straight_double_quote_alternates', 0, (): void => {
      // 与弯引号同语义：`"` 开在之前、闭在之后。
      expect(dumpAtoms(para(0, '"hi"'))).assertEqual('0-4:"hi"');
    });

    it('apostrophe_inside_word_not_a_quote', 0, (): void => {
      expect(dumpAtoms(para(0, "don't"))).assertEqual("0-5:don't");
    });

    it('atom_id_contains_paragraph_and_range', 0, (): void => {
      const atoms = AiSpeechAtomizer.atomize(para(7, '\u4f60\u597d\u3002\u518d\u89c1\u3002'));
      expect(atoms[0].id).assertEqual('p7:0:3');
      expect(atoms[0].paragraphIndex).assertEqual(7);
      expect(atoms.length).assertEqual(2);
    });
  });

  describe('LocalCharacterSpeakerResolver', (): void => {
    it('empty_segments_or_characters_returns_input', 0, (): void => {
      const paragraphs: CanonicalSpeechParagraph[] = [para(0, '张三说道：“走吧。”')];
      const segments: ChapterSpeechSegment[] = [segment(0, 3, 9, '“走吧。”', SPEECH_ROLE_CHARACTER)];
      expect(LocalCharacterSpeakerResolver.resolve(paragraphs, segments, []).length).assertEqual(1);
      expect(LocalCharacterSpeakerResolver.resolve([], [], [character('c1', '张三', [])]).length).assertEqual(0);
    });

    it('name_before_colon_resolves_speaker', 0, (): void => {
      const text: string = '\u5f20\u4e09\u8bf4\u9053\uff1a\u201c\u8d70\u5427\u3002\u201d';
      const paragraphs: CanonicalSpeechParagraph[] = [para(0, text)];
      const segments: ChapterSpeechSegment[] = [segment(0, 3, 9, '\u201c\u8d70\u5427\u3002\u201d', SPEECH_ROLE_CHARACTER)];
      const characters: SpeakerCharacter[] = [character('c1', '\u5f20\u4e09', [])];
      const resolved = LocalCharacterSpeakerResolver.resolve(paragraphs, segments, characters);
      expect(resolved.length).assertEqual(1);
      expect(resolved[0].characterId).assertEqual('c1');
      expect(resolved[0].characterName).assertEqual('\u5f20\u4e09');
      expect(resolved[0].confidence).assertEqual(0.94);
      expect(resolved[0].source).assertEqual('local');
    });

    it('name_after_quote_resolves_speaker', 0, (): void => {
      const text: string = '\u201c\u8d70\u5427\u3002\u201d\u674e\u56db\u8bf4\u9053';
      const paragraphs: CanonicalSpeechParagraph[] = [para(0, text)];
      const segments: ChapterSpeechSegment[] = [segment(0, 0, 5, '\u201c\u8d70\u5427\u3002\u201d', SPEECH_ROLE_CHARACTER)];
      const characters: SpeakerCharacter[] = [character('c2', '\u674e\u56db', [])];
      const resolved = LocalCharacterSpeakerResolver.resolve(paragraphs, segments, characters);
      expect(resolved[0].characterId).assertEqual('c2');
    });

    it('aliases_and_name_both_indexed', 0, (): void => {
      const text: string = '\u201c\u8d70\u5427\u3002\u201d\u963f\u4e09\u8bf4\u9053';
      const paragraphs: CanonicalSpeechParagraph[] = [para(0, text)];
      const segments: ChapterSpeechSegment[] = [segment(0, 0, 5, '\u201c\u8d70\u5427\u3002\u201d', SPEECH_ROLE_CHARACTER)];
      const characters: SpeakerCharacter[] = [character('c1', '\u5f20\u4e09', ['\u963f\u4e09'])];
      const resolved = LocalCharacterSpeakerResolver.resolve(paragraphs, segments, characters);
      expect(resolved[0].characterId).assertEqual('c1');
    });

    it('ambiguous_two_characters_gives_up', 0, (): void => {
      const text: string = '\u5f20\u4e09\u548c\u674e\u56db\u90fd\u8bf4\uff1a\u201c\u8d70\u5427\u3002\u201d';
      const paragraphs: CanonicalSpeechParagraph[] = [para(0, text)];
      const segments: ChapterSpeechSegment[] = [segment(0, 7, 13, '\u201c\u8d70\u5427\u3002\u201d', SPEECH_ROLE_CHARACTER)];
      const characters: SpeakerCharacter[] = [
        character('c1', '\u5f20\u4e09', []),
        character('c2', '\u674e\u56db', [])
      ];
      const resolved = LocalCharacterSpeakerResolver.resolve(paragraphs, segments, characters);
      expect(resolved[0].characterId === null).assertTrue();
    });

    it('narrator_segment_untouched', 0, (): void => {
      const text: string = '\u5f20\u4e09\u8bf4\u9053\u3002';
      const paragraphs: CanonicalSpeechParagraph[] = [para(0, text)];
      const segments: ChapterSpeechSegment[] = [segment(0, 0, 5, text, SPEECH_ROLE_NARRATOR)];
      const characters: SpeakerCharacter[] = [character('c1', '\u5f20\u4e09', [])];
      const resolved = LocalCharacterSpeakerResolver.resolve(paragraphs, segments, characters);
      expect(resolved[0].characterId === null).assertTrue();
      expect(resolved[0].source).assertEqual('rule');
    });

    it('user_locked_segment_untouched', 0, (): void => {
      const text: string = '\u5f20\u4e09\u8bf4\u9053\uff1a\u201c\u8d70\u5427\u3002\u201d';
      const paragraphs: CanonicalSpeechParagraph[] = [para(0, text)];
      const locked = segment(0, 3, 9, '\u201c\u8d70\u5427\u3002\u201d', SPEECH_ROLE_CHARACTER);
      locked.userLocked = true;
      const characters: SpeakerCharacter[] = [character('c1', '\u5f20\u4e09', [])];
      const resolved = LocalCharacterSpeakerResolver.resolve(paragraphs, [locked], characters);
      expect(resolved[0].characterId === null).assertTrue();
    });

    it('thought_role_uses_thought_verb', 0, (): void => {
      const text: string = '\u5f20\u4e09\u5fc3\u60f3\uff1a\u4ed6\u4e0d\u4f1a\u6765\u4e86';
      const paragraphs: CanonicalSpeechParagraph[] = [para(0, text)];
      const segments: ChapterSpeechSegment[] = [segment(0, 4, 10, '\u4ed6\u4e0d\u4f1a\u6765\u4e86', SPEECH_ROLE_THOUGHT)];
      const characters: SpeakerCharacter[] = [character('c1', '\u5f20\u4e09', [])];
      const resolved = LocalCharacterSpeakerResolver.resolve(paragraphs, segments, characters);
      expect(resolved[0].characterId).assertEqual('c1');
    });

    it('shared_alias_dropped', 0, (): void => {
      // 两个角色共用别名「老三」→ 该别名整条丢弃，不能把台词乱归
      const text: string = '\u8001\u4e09\u8bf4\u9053\uff1a\u201c\u8d70\u5427\u3002\u201d';
      const paragraphs: CanonicalSpeechParagraph[] = [para(0, text)];
      const segments: ChapterSpeechSegment[] = [segment(0, 3, 9, '\u201c\u8d70\u5427\u3002\u201d', SPEECH_ROLE_CHARACTER)];
      const characters: SpeakerCharacter[] = [
        character('c1', '\u5f20\u4e09', ['\u8001\u4e09']),
        character('c2', '\u674e\u56db', ['\u8001\u4e09'])
      ];
      const resolved = LocalCharacterSpeakerResolver.resolve(paragraphs, segments, characters);
      expect(resolved[0].characterId === null).assertTrue();
    });
  });
}
