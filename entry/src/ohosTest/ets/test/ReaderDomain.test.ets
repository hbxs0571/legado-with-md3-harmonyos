import { describe, expect, it } from '@ohos/hypium';
import {
  PlaybackTimer,
  READ_ALOUD_SPEED_MAX,
  READ_ALOUD_SPEED_MIN,
  coerceReadAloudSpeed,
  formatReadAloudSpeedLabel,
  readAloudPlaybackRate
} from '../../../main/ets/readaloud/PlaybackTimer';
import { HttpTtsEmotionDraft, HttpTtsEmotionMapper } from '../../../main/ets/readaloud/HttpTtsEmotionMapper';
import { SpeechSegmenter, SpeechUnit } from '../../../main/ets/readaloud/SpeechSegmenter';
import { CastMatch, CastParsed, CastSyntax } from '../../../main/ets/reader/cast/CastSyntax';

/**
 * 阅读域纯逻辑单测。
 *
 * 这四个模块都是零 import 的纯函数（不碰 UI、不碰 RDB、不碰 SDK），
 * 所以能在 ohosTest 里直接 import 主模块源码跑断言，不依赖设备状态。
 * 每条断言的期望值都对着上游 Kotlin 实现算过，注释里写了上游出处。
 */
export default function readerDomainTest(): void {
  describe('PlaybackTimer 播放定时', () => {
    it('分钟数收敛到 0..180', 0, () => {
      // 上游 domain/model/PlaybackTimer.kt normalize：coerceIn(MIN_MINUTES, MAX_MINUTES)
      expect(PlaybackTimer.normalize(-5)).assertEqual(0);
      expect(PlaybackTimer.normalize(0)).assertEqual(0);
      expect(PlaybackTimer.normalize(12.7)).assertEqual(12);
      expect(PlaybackTimer.normalize(180)).assertEqual(180);
      expect(PlaybackTimer.normalize(200)).assertEqual(180);
    });

    it('加一次步进按 10 分钟走，到上限回零', 0, () => {
      expect(PlaybackTimer.addIncrement(0)).assertEqual(10);
      expect(PlaybackTimer.addIncrement(50)).assertEqual(60);
      expect(PlaybackTimer.addIncrement(175)).assertEqual(180);
      // 已在上限时回到 0，不是停在 180
      expect(PlaybackTimer.addIncrement(180)).assertEqual(0);
    });

    it('章节定时收敛到 0..50 且只递减不减成负数', 0, () => {
      expect(PlaybackTimer.normalizeChapters(-3)).assertEqual(0);
      expect(PlaybackTimer.normalizeChapters(60)).assertEqual(50);
      expect(PlaybackTimer.normalizeChapters(7.9)).assertEqual(7);
      expect(PlaybackTimer.consumeChapter(0)).assertEqual(0);
      expect(PlaybackTimer.consumeChapter(3)).assertEqual(2);
    });

    it('语速档位收敛到 0..80', 0, () => {
      // 上游 ReadAloudPlayerCoordinator.kt:551-554
      expect(READ_ALOUD_SPEED_MIN).assertEqual(0);
      expect(READ_ALOUD_SPEED_MAX).assertEqual(80);
      expect(coerceReadAloudSpeed(-1)).assertEqual(0);
      expect(coerceReadAloudSpeed(100)).assertEqual(80);
      expect(coerceReadAloudSpeed(5.9)).assertEqual(5);
    });

    it('语速档位显示倍率整数补一位小数', 0, () => {
      // 上游 formatReadAloudSpeedLabel：(speed + 5) / 10
      expect(formatReadAloudSpeedLabel(5)).assertEqual('1.0');
      expect(formatReadAloudSpeedLabel(0)).assertEqual('0.5');
      expect(formatReadAloudSpeedLabel(10)).assertEqual('1.5');
      expect(formatReadAloudSpeedLabel(15)).assertEqual('2.0');
      expect(formatReadAloudSpeedLabel(80)).assertEqual('8.5');
    });

    it('播放倍率夹进 AVPlayer 的 0.125..8', 0, () => {
      // AVPlayer.setPlaybackRate 越界抛 5400108，所以档位 0 也不能给 0.5 以下的 0.125 下限之外的值
      expect(readAloudPlaybackRate(5)).assertEqual(1);
      expect(readAloudPlaybackRate(0)).assertEqual(0.5);
      expect(readAloudPlaybackRate(80)).assertEqual(8);
      // 档位 0 → 0.5 仍在区间内；负档位被 coerce 到 0 后同样是 0.5
      expect(readAloudPlaybackRate(-10)).assertEqual(0.5);
    });
  });

  describe('HttpTtsEmotionMapper 情绪映射', () => {
    it('目录解析容错：空串与非 JSON 都当空目录', 0, () => {
      // 上游 HttpTtsEmotionMapper.parseCatalog 用 runCatching 兜底
      expect(HttpTtsEmotionMapper.parseCatalog(undefined).length).assertEqual(0);
      expect(HttpTtsEmotionMapper.parseCatalog('').length).assertEqual(0);
      expect(HttpTtsEmotionMapper.parseCatalog('not-json').length).assertEqual(0);
      expect(HttpTtsEmotionMapper.parseCatalog('{"a":1}').length).assertEqual(0);
    });

    it('目录解析取 emotionTag 与 emotionName', 0, () => {
      const catalog: HttpTtsEmotionDraft[] =
        HttpTtsEmotionMapper.parseCatalog('[{"emotionTag":"happy","emotionName":"开心"}]');
      expect(catalog.length).assertEqual(1);
      if (catalog.length === 1) {
        const item = catalog[0];
        expect(item.emotionTag).assertEqual('happy');
        expect(item.emotionName).assertEqual('开心');
      }
    });

    it('目录为空时原样把情绪名当 tag 交给源', 0, () => {
      // 旧源没有目录，靠自己的 JS 映射；上游此时返回 (emotionTag = "", emotionName = emotion)
      const mapped: HttpTtsEmotionDraft = HttpTtsEmotionMapper.map('开心', []);
      expect(mapped.emotionTag).assertEqual('');
      expect(mapped.emotionName).assertEqual('开心');
    });

    it('精确匹配 tag 与 name 都忽略大小写', 0, () => {
      const catalog: HttpTtsEmotionDraft[] = [{ emotionTag: 'Happy', emotionName: '开心' }];
      expect(HttpTtsEmotionMapper.map('happy', catalog).emotionTag).assertEqual('Happy');
      expect(HttpTtsEmotionMapper.map('开心', catalog).emotionTag).assertEqual('Happy');
      expect(HttpTtsEmotionMapper.map('HAPPY', catalog).emotionTag).assertEqual('Happy');
    });

    it('同义词组匹配：高兴 命中 happy/开心 那一组', 0, () => {
      // 九组别名里第二组是 cheerful/happy/开心/高兴/快乐/愉快
      const catalog: HttpTtsEmotionDraft[] = [{ emotionTag: 'joy', emotionName: '开心' }];
      expect(HttpTtsEmotionMapper.map('高兴', catalog).emotionTag).assertEqual('joy');
      expect(HttpTtsEmotionMapper.map('愉快', catalog).emotionTag).assertEqual('joy');
    });

    it('都不匹配时回落第一组（中性/默认）', 0, () => {
      const catalog: HttpTtsEmotionDraft[] = [{ emotionTag: 'neutral-tag', emotionName: '中性' }];
      expect(HttpTtsEmotionMapper.map('完全未知', catalog).emotionTag).assertEqual('neutral-tag');
    });

    it('回落也没有时返回两个空串', 0, () => {
      const catalog: HttpTtsEmotionDraft[] = [{ emotionTag: 'angry', emotionName: '愤怒' }];
      const mapped: HttpTtsEmotionDraft = HttpTtsEmotionMapper.map('完全未知', catalog);
      expect(mapped.emotionTag).assertEqual('');
      expect(mapped.emotionName).assertEqual('');
    });
  });

  describe('SpeechSegmenter 朗读切段', () => {
    it('按换行切段并记录整章区间', 0, () => {
      const body = '第一行\n第二行';
      const units: SpeechUnit[] = SpeechSegmenter.segment(body, 'paragraph', '');
      expect(units.length).assertEqual(2);
      if (units.length === 2) {
        expect(units[0].start).assertEqual(0);
        expect(units[0].end).assertEqual(3);
        expect(units[0].text).assertEqual('第一行');
        // 换行符本身不计入任何单元，所以第二段从 4 开始
        expect(units[1].start).assertEqual(4);
        expect(units[1].end).assertEqual(7);
        expect(units[1].text).assertEqual('第二行');
      }
    });

    it('空行被丢弃，但区间仍然对得上原正文', 0, () => {
      const body = 'a\n\nb';
      const units: SpeechUnit[] = SpeechSegmenter.segment(body, 'paragraph', '');
      expect(units.length).assertEqual(2);
      if (units.length === 2) {
        expect(units[0].text).assertEqual('a');
        expect(units[1].text).assertEqual('b');
        expect(units[1].start).assertEqual(3);
        expect(body.substring(units[1].start, units[1].end)).assertEqual('b');
      }
    });

    it('空正文切出 0 段', 0, () => {
      expect(SpeechSegmenter.segment('', 'paragraph', '').length).assertEqual(0);
      expect(SpeechSegmenter.segment('', 'symbols', '').length).assertEqual(0);
    });

    it('page 档透明返回空数组，由调用方按页切', 0, () => {
      // 上游这一档不自己切；本地约定返回空数组
      expect(SpeechSegmenter.segment('任意正文', 'page', '').length).assertEqual(0);
    });

    it('symbols 档未配置标点时回退四个句末标点', 0, () => {
      const units: SpeechUnit[] = SpeechSegmenter.segment('甲。乙！丙', 'symbols', '');
      expect(units.length).assertEqual(3);
      if (units.length === 3) {
        expect(units[0].text).assertEqual('甲。');
        expect(units[1].text).assertEqual('乙！');
        expect(units[2].text).assertEqual('丙');
      }
    });

    it('symbols 档只认用户配置的标点', 0, () => {
      // 只配了逗号，句号不切
      const units: SpeechUnit[] = SpeechSegmenter.segment('甲。乙，丙', 'symbols', '，');
      expect(units.length).assertEqual(2);
      if (units.length === 2) {
        expect(units[0].text).assertEqual('甲。乙，');
        expect(units[1].text).assertEqual('丙');
      }
    });

    it('连续标点合并进同一单元末尾', 0, () => {
      const units: SpeechUnit[] = SpeechSegmenter.segment('甲。。。乙', 'symbols', '');
      expect(units.length).assertEqual(2);
      if (units.length === 2) {
        expect(units[0].text).assertEqual('甲。。。');
        expect(units[1].text).assertEqual('乙');
      }
    });

    it('未知档位按行段落兜底，不丢正文', 0, () => {
      const units: SpeechUnit[] = SpeechSegmenter.segment('一行\n二行', 'unknown-mode', '');
      expect(units.length).assertEqual(2);
    });
  });

  describe('CastSyntax 多角色标记语法', () => {
    it('默认符号生成括号形式标记', 0, () => {
      const syntax = new CastSyntax();
      expect(syntax.markerText('张三', '男声')).assertEqual('<<张三（男声）>>');
      // 池名为空时只输出名字
      expect(syntax.markerText('张三', '')).assertEqual('<<张三>>');
      expect(syntax.markerText('张三', '   ')).assertEqual('<<张三>>');
    });

    it('名字非法（空或超长）时生成返回 undefined', 0, () => {
      const syntax = new CastSyntax();
      expect(syntax.markerText('', '男声') === undefined).assertTrue();
      // 名字上限 24 个码元
      expect(syntax.markerText('名'.repeat(25), '')).assertEqual('<<' + '名'.repeat(24) + '>>');
    });

    it('解析括号形式与单字符分隔形式', 0, () => {
      const syntax = new CastSyntax();
      const bracket: CastParsed | undefined = syntax.parse('<<张三（男声）>>');
      expect(bracket !== undefined).assertTrue();
      if (bracket !== undefined) {
        expect(bracket.name).assertEqual('张三');
        expect(bracket.voicePoolLabel).assertEqual('男声');
      }
      // ALT_SEPARATORS 里的 '.' 是解析侧等价分隔
      const dotted: CastParsed | undefined = syntax.parse('<<张三.男声>>');
      expect(dotted !== undefined).assertTrue();
      if (dotted !== undefined) {
        expect(dotted.name).assertEqual('张三');
        expect(dotted.voicePoolLabel).assertEqual('男声');
      }
    });

    it('没有标记包裹的纯文本解析不出结果', 0, () => {
      const syntax = new CastSyntax();
      expect(syntax.parse('张三') === undefined).assertTrue();
      expect(syntax.parse('') === undefined).assertTrue();
      // 只有半个包裹也不算标记
      expect(syntax.parse('<<张三') === undefined).assertTrue();
    });

    it('findMarkers 找出段内全部标记', 0, () => {
      const syntax = new CastSyntax();
      const matches: CastMatch[] = syntax.findMarkers('前<<张三>>后<<李四（女声）>>');
      expect(matches.length).assertEqual(2);
      if (matches.length === 2) {
        expect(matches[0].name).assertEqual('张三');
        expect(matches[0].voicePoolLabel).assertEqual('');
        expect(matches[1].name).assertEqual('李四');
        expect(matches[1].voicePoolLabel).assertEqual('女声');
      }
    });

    it('胶囊标签与标记共用同一份符号配置', 0, () => {
      const syntax = new CastSyntax();
      expect(syntax.labelOf('张三', '男声')).assertEqual('张三（男声）');
      expect(syntax.labelOf('张三', '')).assertEqual('张三');
    });

    it('名字合法性判定', 0, () => {
      const syntax = new CastSyntax();
      expect(syntax.isValidName('张三')).assertTrue();
      expect(syntax.isValidName('')).assertFalse();
      // 逗号是记忆行的字段分隔符，禁止进名字
      expect(syntax.isValidName('张，三')).assertFalse();
      // 引号会破坏标记语法
      expect(syntax.isValidName('张"三')).assertFalse();
    });

    it('自定义符号生效', 0, () => {
      const syntax = new CastSyntax('【', '】', '[', ']');
      expect(syntax.markerText('张三', '男声')).assertEqual('【张三[男声]】');
      const parsed: CastParsed | undefined = syntax.parse('【张三[男声]】');
      expect(parsed !== undefined).assertTrue();
      if (parsed !== undefined) {
        expect(parsed.name).assertEqual('张三');
        expect(parsed.voicePoolLabel).assertEqual('男声');
      }
    });
  });
}
