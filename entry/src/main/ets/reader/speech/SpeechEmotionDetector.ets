/**
 * 朗读情绪检测器，逐条对齐上游
 * `app/src/main/java/io/legado/app/help/readaloud/segment/SpeechEmotionDetector.kt`（30 行）。
 *
 * 上游是一个 `object`，八个 `Regex` 按声明顺序逐条 `containsMatchIn("$context$text")`，
 * 全不中返回 `Neutral`。**顺序就是优先级**：愤怒最先、平静最后，所以「怒道」在
 * 「笑道」之前命中时判 Angry 而不是 Cheerful。
 *
 * 这里刻意保留上游的「context 拼在 text 前面」语义：调用方传的 context 是引号前
 * 那段叙述（例如「张三怒道：」），拼在后面比只匹配引号内文字命中率高得多。
 */

import { SpeechEmotion } from '../../model/readaloud/ReadAloudSpeechModels';

/** 愤怒：怒道 / 咆哮 / 厉声 / 混蛋 等。上游 `angry`。 */
const ANGRY = /怒道|怒吼|吼道|咆哮|暴喝|厉声|愤怒|恼怒|气急|混蛋|该死/;
/** 恐惧：惊恐 / 颤声 / 发抖 / 不寒而栗 等。上游 `fearful`。 */
const FEARFUL = /惊恐|恐惧|害怕|畏惧|颤声|颤抖|发抖|毛骨悚然|不寒而栗/;
/** 悲伤：哭道 / 抽泣 / 哽咽 / 落泪 等。上游 `sad`。 */
const SAD = /哭道|哭喊|抽泣|哽咽|悲伤|悲痛|伤心|泪流|落泪|啜泣/;
/** 厌恶：唾弃 / 鄙夷 / 嗤之以鼻 等。上游 `disgusted`。 */
const DISGUSTED = /厌恶|嫌恶|恶心|鄙夷|不屑|嗤之以鼻/;
/** 愉悦：笑道 / 大笑 / 欢呼 / 喜悦 等。上游 `cheerful`。 */
const CHEERFUL = /笑道|笑着|大笑|轻笑|开心|高兴|欣喜|兴奋|欢呼|喜悦/;
/** 惊讶：惊呼 / 失声道 / 难以置信 / 竟然 等。上游 `surprised`。 */
const SURPRISED = /惊讶|震惊|惊呼|失声道|难以置信|怎么可能|竟然|居然/;
/** 低语：低声 / 耳语 / 喃喃 / 压低声音 等。上游 `whispering`。 */
const WHISPERING = /低声|轻声|小声|耳语|喃喃|呢喃|悄声|压低声音/;
/** 平静：淡淡地 / 从容 / 冷静 / 不紧不慢 等。上游 `calm`。 */
const CALM = /平静|淡淡地|淡然|从容|冷静|不紧不慢/;

export class SpeechEmotionDetector {
  /**
   * 判这一句该用什么情绪。`context` 是引号前的叙述片段（可空）。
   * 顺序严格照上游声明顺序，改动顺序就是改动优先级。
   */
  static detect(text: string, context: string = ''): SpeechEmotion {
    const haystack = context + text;
    if (ANGRY.test(haystack)) {
      return 'angry';
    }
    if (FEARFUL.test(haystack)) {
      return 'fearful';
    }
    if (SAD.test(haystack)) {
      return 'sad';
    }
    if (DISGUSTED.test(haystack)) {
      return 'disgusted';
    }
    if (CHEERFUL.test(haystack)) {
      return 'cheerful';
    }
    if (SURPRISED.test(haystack)) {
      return 'surprised';
    }
    if (WHISPERING.test(haystack)) {
      return 'whispering';
    }
    if (CALM.test(haystack)) {
      return 'calm';
    }
    return 'neutral';
  }
}
