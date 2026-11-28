import { describe, expect, it } from '@ohos/hypium';
import { RegexCastEffect } from '../../../main/ets/reader/cast/RegexCastStore';
import { RegexCastPart, RegexCastSplitResult, RegexCastSplitter, SOUND_SEPARATOR,
  OFFSET_SEPARATOR } from '../../../main/ets/reader/cast/RegexCastSplitter';
import { CastOverlayResult, CastSilentDropResult, CastSpeechOverlay } from '../../../main/ets/reader/cast/CastSpeechOverlay';
import { SpeechUnit } from '../../../main/ets/readaloud/SpeechSegmenter';
import { CueSound, ReaderCueSounds } from '../../../main/ets/readaloud/ReaderCueSounds';

/**
 * 正则角色切块与音效串解析的纯函数校验。
 *
 * 这两层最容易坏在四类地方，且坏掉时都不会报错、只会「听起来不对」：
 * ① 换音色的命中没有单独成块 —— 一块只能有一个音色，否则整块都换了声音；
 * ② 音效的命中另起了块 —— 多一个朗读单元就多一次串行 TTS 合成，听起来是莫名停顿；
 * ③ 只剩空白的块没丢掉 —— 那段送进引擎只得到无声音频，命中前先空一下；
 * ④ 千分位算错 —— 音效不在该响的位置响。
 *
 * 全部按上游 `help/readaloud/cast/RegexCastSplitter.kt` 的行为写断言。
 */

/** 换音色的规则。 */
function voiceEffect(label: string, pattern: string, voiceId: string): RegexCastEffect {
  return {
    label: label,
    pattern: new RegExp(pattern),
    voiceId: voiceId,
    soundPath: undefined,
    voiceEffect: ''
  };
}

/** 放音效的规则（命中字不念）。 */
function soundEffect(label: string, pattern: string, soundPath: string): RegexCastEffect {
  return {
    label: label,
    pattern: new RegExp(pattern),
    voiceId: undefined,
    soundPath: soundPath,
    voiceEffect: ''
  };
}

/** 把 parts 拼成「起点:文本」串，便于整段比对。 */
function dump(parts: RegexCastPart[]): string {
  const out: string[] = [];
  for (let i = 0; i < parts.length; i++) {
    const part = parts[i];
    if (part === undefined) {
      continue;
    }
    out.push(`${part.start}:${part.text}`);
  }
  return out.join('|');
}

export default function regexCastSplitterTest(): void {
  describe('RegexCastSplitter', (): void => {
    // 没有规则时整段一块，坐标等于传入的 base。
    it('split_no_effects_single_part', 0, (): void => {
      const result: RegexCastSplitResult = RegexCastSplitter.split(100, '一段正文', '一段正文', []);
      expect(result.parts.length).assertEqual(1);
      expect(result.parts[0].start).assertEqual(100);
      expect(result.parts[0].text).assertEqual('一段正文');
      expect(result.trailingSound).assertEqual('');
    });

    it('split_empty_raw_no_part', 0, (): void => {
      const result: RegexCastSplitResult = RegexCastSplitter.split(0, '', '', []);
      expect(result.parts.length).assertEqual(0);
      expect(result.trailingSound).assertEqual('');
    });

    // 规则没命中任何文字时，同样退化成一整块。
    it('split_effect_no_hit_single_part', 0, (): void => {
      const result: RegexCastSplitResult = RegexCastSplitter.split(0, '一段正文', '一段正文',
        [voiceEffect('v', '不存在的词', 'voice-1')]);
      expect(result.parts.length).assertEqual(1);
      expect(result.parts[0].text).assertEqual('一段正文');
    });

    // 换音色的命中必须单独成块：前段 + 命中段 + 后段，起点全部是章内绝对坐标。
    it('split_voice_hit_splits_into_three', 0, (): void => {
      const result: RegexCastSplitResult = RegexCastSplitter.split(0, '前面世界后面', '前面世界后面',
        [voiceEffect('v', '世界', 'voice-1')]);
      expect(result.parts.length).assertEqual(3);
      expect(dump(result.parts)).assertEqual('0:前面|2:世界|4:后面');
      expect(result.parts[1].voiceId).assertEqual('voice-1');
      expect(result.parts[0].voiceId).assertEqual(undefined);
    });

    // 起点要按 base 平移，切块自己的坐标是相对的。
    it('split_voice_hit_offsets_by_base', 0, (): void => {
      const result: RegexCastSplitResult = RegexCastSplitter.split(50, '前面世界后面', '前面世界后面',
        [voiceEffect('v', '世界', 'voice-1')]);
      expect(dump(result.parts)).assertEqual('50:前面|52:世界|54:后面');
    });

    // 音效的命中不另起块：字被抠掉，音频挂在同一块上，按命中位置给千分位。
    it('split_sound_hit_mutes_without_new_block', 0, (): void => {
      const result: RegexCastSplitResult = RegexCastSplitter.split(0, '前面世界后面', '前面世界后面',
        [soundEffect('s', '世界', 'a.mp3')]);
      expect(result.parts.length).assertEqual(1);
      expect(result.parts[0].text).assertEqual('前面后面');
      // 命中起点 2、块长 4 → 2 * 1000 / 4 = 500
      expect(result.parts[0].sound).assertEqual(`a.mp3${OFFSET_SEPARATOR}500`);
    });

    // 命中在块首时千分位是 0，串里不拼 `#0`（上游 `permille > 0` 才拼）。
    it('split_sound_at_head_no_offset', 0, (): void => {
      const result: RegexCastSplitResult = RegexCastSplitter.split(0, '世界后面', '世界后面',
        [soundEffect('s', '世界', 'a.mp3')]);
      expect(result.parts.length).assertEqual(1);
      expect(result.parts[0].text).assertEqual('后面');
      expect(result.parts[0].sound).assertEqual('a.mp3');
    });

    // 同一位置两条规则只认排序在前的那条，重叠的整条丢掉。
    it('split_overlap_dropped', 0, (): void => {
      const result: RegexCastSplitResult = RegexCastSplitter.split(0, 'abcdef', 'abcdef', [
        voiceEffect('a', 'abc', 'voice-a'),
        voiceEffect('b', 'bcd', 'voice-b')
      ]);
      expect(dump(result.parts)).assertEqual('0:abc|3:def');
      expect(result.parts[0].voiceId).assertEqual('voice-a');
    });

    // 只剩空白的块不成块（正文每段开头的缩进最常撞上）：不送引擎，否则命中前先空一下。
    it('split_blank_block_dropped', 0, (): void => {
      const result: RegexCastSplitResult = RegexCastSplitter.split(0, '  世界后面', '  世界后面',
        [voiceEffect('v', '世界', 'voice-1')]);
      expect(dump(result.parts)).assertEqual('2:世界|4:后面');
    });

    // 整段文字都被「不念」吃掉：没有块，音频交给下一个单元。
    it('split_whole_muted_returns_trailing_sound', 0, (): void => {
      const result: RegexCastSplitResult = RegexCastSplitter.split(0, '世界', '世界',
        [soundEffect('s', '世界', 'a.mp3')]);
      expect(result.parts.length).assertEqual(0);
      expect(result.trailingSound).assertEqual('a.mp3');
    });

    // 音频落在整段末尾：close 时随该块一起算进千分位，不再二次合并（pending 已在 close 清空）。
    it('split_trailing_sound_counted_in_last_block', 0, (): void => {
      const result: RegexCastSplitResult = RegexCastSplitter.split(0, '前面世界', '前面世界',
        [soundEffect('s', '世界', 'a.mp3')]);
      expect(result.parts.length).assertEqual(1);
      expect(result.parts[0].text).assertEqual('前面');
      // 命中起点 2、块长 2 → 2 * 1000 / 2 = 1000
      expect(result.parts[0].sound).assertEqual(`a.mp3${OFFSET_SEPARATOR}1000`);
    });

    // 空命中（如 `a*`）不能把文字切成无穷块。
    it('split_empty_match_skipped', 0, (): void => {
      const result: RegexCastSplitResult = RegexCastSplitter.split(0, 'bbb', 'bbb',
        [voiceEffect('v', 'a*', 'voice-1')]);
      expect(result.parts.length).assertEqual(1);
      expect(result.parts[0].text).assertEqual('bbb');
    });

    // 多个音效命中同一块：按行拼起来，去重。
    it('split_two_sounds_same_block_joined', 0, (): void => {
      const result: RegexCastSplitResult = RegexCastSplitter.split(0, '甲世界乙宇宙丙', '甲世界乙宇宙丙', [
        soundEffect('s1', '世界', 'a.mp3'),
        soundEffect('s2', '宇宙', 'b.mp3')
      ]);
      expect(result.parts.length).assertEqual(1);
      expect(result.parts[0].text).assertEqual('甲乙丙');
      const sounds: string[] = result.parts[0].sound.split(SOUND_SEPARATOR);
      expect(sounds.length).assertEqual(2);
      expect(sounds[0].startsWith('a.mp3')).assertTrue();
      expect(sounds[1].startsWith('b.mp3')).assertTrue();
    });

    it('merge_sound_dedup_and_trim', 0, (): void => {
      const merged: string = RegexCastSplitter.mergeSound(
        `a.mp3${SOUND_SEPARATOR}b.mp3`,
        `b.mp3${SOUND_SEPARATOR} ${SOUND_SEPARATOR}c.mp3`);
      expect(merged).assertEqual(`a.mp3${SOUND_SEPARATOR}b.mp3${SOUND_SEPARATOR}c.mp3`);
    });

    it('plain_part_has_no_voice_or_sound', 0, (): void => {
      const part: RegexCastPart = RegexCastSplitter.plainPart(7, '文字');
      expect(part.start).assertEqual(7);
      expect(part.text).assertEqual('文字');
      expect(part.voiceId).assertEqual(undefined);
      expect(part.sound).assertEqual('');
    });
  });

  describe('CastSpeechOverlay', (): void => {
    // 没有规则时仍要丢掉不发声单元：上游两条提前返回都调 dropSilentUnits。
    it('apply_no_effects_still_drops_blank', 0, (): void => {
      const units: SpeechUnit[] = [
        { start: 0, end: 2, text: '  ' },
        { start: 2, end: 6, text: '正文一' },
        { start: 6, end: 9, text: '   ' }
      ];
      const result: CastOverlayResult = CastSpeechOverlay.apply(units, []);
      expect(result.units.length).assertEqual(1);
      expect(result.units[0].text).assertEqual('正文一');
      expect(result.blankDropped).assertEqual(2);
      expect(result.regexVoiced).assertEqual(0);
    });

    it('apply_empty_units_no_change', 0, (): void => {
      const result: CastOverlayResult = CastSpeechOverlay.apply([], []);
      expect(result.units.length).assertEqual(0);
      expect(result.blankDropped).assertEqual(0);
    });

    // 换音色的命中把单元切成三块，只有中间那块带 regexVoiceId。
    it('apply_voice_hit_sets_regex_voice', 0, (): void => {
      const units: SpeechUnit[] = [{ start: 0, end: 6, text: '前面世界后面' }];
      const result: CastOverlayResult = CastSpeechOverlay.apply(units,
        [voiceEffect('角色', '世界', 'voice-9')]);
      expect(result.units.length).assertEqual(3);
      expect(result.regexVoiced).assertEqual(1);
      expect(result.units[0].regexVoiceId).assertEqual(undefined);
      expect(result.units[1].regexVoiceId).assertEqual('voice-9');
      expect(result.units[1].text).assertEqual('世界');
      // 坐标必须跟着切块走，且不重叠
      expect(result.units[0].start).assertEqual(0);
      expect(result.units[1].start).assertEqual(2);
      expect(result.units[2].start).assertEqual(4);
      expect(result.units[0].end <= result.units[1].start).assertTrue();
      expect(result.units[1].end <= result.units[2].start).assertTrue();
    });

    // 音效命中：字被吞掉，音频挂在本块，不新增单元。
    it('apply_sound_hit_keeps_single_unit', 0, (): void => {
      const units: SpeechUnit[] = [{ start: 0, end: 6, text: '前面世界后面' }];
      const result: CastOverlayResult = CastSpeechOverlay.apply(units,
        [soundEffect('配乐', '世界', 'bgm.mp3')]);
      expect(result.units.length).assertEqual(1);
      expect(result.units[0].text).assertEqual('前面后面');
      expect(result.regexMuted).assertEqual(1);
      expect(result.units[0].soundEffect).assertEqual(`bgm.mp3${OFFSET_SEPARATOR}500`);
    });

    // 整单元被吞掉时音频不能丢：并给下一个单元。
    it('apply_whole_unit_muted_sound_moves_next', 0, (): void => {
      const units: SpeechUnit[] = [
        { start: 0, end: 2, text: '世界' },
        { start: 2, end: 6, text: '正文一' }
      ];
      const result: CastOverlayResult = CastSpeechOverlay.apply(units,
        [soundEffect('配乐', '世界', 'bgm.mp3')]);
      expect(result.units.length).assertEqual(1);
      expect(result.units[0].text).assertEqual('正文一');
      expect(result.units[0].soundEffect).assertEqual('bgm.mp3');
    });

    it('drop_silent_units_keeps_symbols', 0, (): void => {
      // `——`、`……` 是正文，不能当空白丢掉
      const units: SpeechUnit[] = [
        { start: 0, end: 2, text: '——' },
        { start: 2, end: 5, text: '   ' }
      ];
      const result: CastSilentDropResult = CastSpeechOverlay.dropSilentUnits(units);
      expect(result.units.length).assertEqual(1);
      expect(result.units[0].text).assertEqual('——');
      expect(result.dropped).assertEqual(1);
    });

    // 章末被丢掉的单元，音效并回最后一个单元。
    it('drop_silent_units_tail_sound_merged_back', 0, (): void => {
      const units: SpeechUnit[] = [
        { start: 0, end: 3, text: '正文一' },
        { start: 3, end: 5, text: '  ', soundEffect: 'tail.mp3' }
      ];
      const result: CastSilentDropResult = CastSpeechOverlay.dropSilentUnits(units);
      expect(result.units.length).assertEqual(1);
      expect(result.units[0].soundEffect).assertEqual('tail.mp3');
      expect(result.dropped).assertEqual(1);
    });
  });

  describe('ReaderCueSounds', (): void => {
    it('parse_empty_returns_empty', 0, (): void => {
      expect(ReaderCueSounds.parse('').length).assertEqual(0);
    });

    // 没有 `#` 的音效千分位为 0（立刻响）。
    it('parse_without_offset_permille_zero', 0, (): void => {
      const sounds: CueSound[] = ReaderCueSounds.parse('/data/a.mp3');
      expect(sounds.length).assertEqual(1);
      expect(sounds[0].path).assertEqual('/data/a.mp3');
      expect(sounds[0].permille).assertEqual(0);
    });

    it('parse_with_offset_permille', 0, (): void => {
      const sounds: CueSound[] = ReaderCueSounds.parse('/data/a.mp3#500');
      expect(sounds.length).assertEqual(1);
      expect(sounds[0].path).assertEqual('/data/a.mp3');
      expect(sounds[0].permille).assertEqual(500);
    });

    // 越界与非法值都要收敛，不能让 setTimeout 拿到 NaN。
    it('parse_clamps_and_survives_bad_offset', 0, (): void => {
      const over: CueSound[] = ReaderCueSounds.parse('/data/a.mp3#2000');
      expect(over[0].permille).assertEqual(1000);
      const bad: CueSound[] = ReaderCueSounds.parse('/data/a.mp3#abc');
      expect(bad[0].permille).assertEqual(0);
    });

    // 多条音效以换行分隔；空行跳过。
    it('parse_multi_lines_skip_blank', 0, (): void => {
      const sounds: CueSound[] = ReaderCueSounds.parse(
        `/data/a.mp3${SOUND_SEPARATOR}${SOUND_SEPARATOR}/data/b.mp3#250`);
      expect(sounds.length).assertEqual(2);
      expect(sounds[0].path).assertEqual('/data/a.mp3');
      expect(sounds[1].path).assertEqual('/data/b.mp3');
      expect(sounds[1].permille).assertEqual(250);
    });

    // 同一个单元只响一次：翻页重入、onDone 重进都会再问一次，重响就叠音了。
    it('take_same_unit_only_once', 0, (): void => {
      const sounds: ReaderCueSounds = ReaderCueSounds.getInstance();
      sounds.reset();
      expect(sounds.take(120, '/data/a.mp3').length).assertEqual(1);
      expect(sounds.take(120, '/data/a.mp3').length).assertEqual(0);
      // 换一个单元起点就重新给
      expect(sounds.take(240, '/data/a.mp3').length).assertEqual(1);
      sounds.reset();
      // reset 之后同一个起点重新生效
      expect(sounds.take(240, '/data/a.mp3').length).assertEqual(1);
      sounds.reset();
    });

    it('take_empty_effect_returns_empty', 0, (): void => {
      const sounds: ReaderCueSounds = ReaderCueSounds.getInstance();
      sounds.reset();
      expect(sounds.take(10, '').length).assertEqual(0);
    });
  });
}
