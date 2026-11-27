/**
 * HTTP 朗读源的情绪映射，逐条对齐上游 `help/readaloud/playback/HttpTtsEmotionMapper.kt`。
 *
 * 上游注释原文：「只发送目录声明过的值；未知情绪交给源默认值，不猜测源的私有标签。」
 * 目录由源自己通过 `speakersJson` 里的 `emotionsJson` 声明，映射时只认目录里出现过的
 * `emotionTag` / `emotionName`；目录为空（旧源）时原样把情绪名当 tag 发出去，
 * 兼容源自己那套 JS 映射。
 */

/** 上游 `HttpTtsEmotionMapper.VERSION`：情绪目录格式版本，进缓存键。 */
export const HTTP_TTS_EMOTION_VERSION: string = 'http-emotion-v1';

/** 上游 `domain/model/readaloud/HttpTtsEmotionDraft`：目录里的一项。 */
export interface HttpTtsEmotionDraft {
  /** 发给源的标签（上游 `emotionTag`）。 */
  emotionTag: string;
  /** 展示名（上游 `emotionName`）。 */
  emotionName: string;
}

/** 同义词组，逐条照抄上游 `aliases`（九组）。 */
const EMOTION_ALIASES: string[][] = [
  ['neutral', 'default', '默认', '中性', '正常'],
  ['cheerful', 'happy', '开心', '高兴', '快乐', '愉快'],
  ['sad', 'sadness', '悲伤', '伤心', '难过'],
  ['angry', 'anger', '愤怒', '生气'],
  ['fearful', 'fear', 'scared', '害怕', '恐惧'],
  ['surprised', 'surprise', '惊讶', '吃惊'],
  ['disgusted', 'disgust', '厌恶', '反感'],
  ['whispering', 'whisper', '耳语', '小声', '低语'],
  ['calm', '平静', '冷静']
];

export class HttpTtsEmotionMapper {
  /** 解析音色的情绪目录；空串/非法 JSON 都按空目录处理（上游 runCatching 后 getOrDefault）。 */
  static parseCatalog(json: string | undefined): HttpTtsEmotionDraft[] {
    if (json === undefined || json.length === 0) {
      return [];
    }
    try {
      const parsed: Object = JSON.parse(json) as Object;
      if (!Array.isArray(parsed)) {
        return [];
      }
      const rows: HttpTtsEmotionDraft[] = [];
      const array = parsed as Object[];
      for (let index = 0; index < array.length; index++) {
        const item = array[index];
        if (item === undefined || item === null) {
          continue;
        }
        const record = item as Record<string, Object>;
        const tag = record.emotionTag;
        const name = record.emotionName;
        rows.push({
          emotionTag: typeof tag === 'string' ? tag : '',
          emotionName: typeof name === 'string' ? name : ''
        });
      }
      return rows;
    } catch (_) {
      return [];
    }
  }

  /**
   * 把情绪名映射成源声明的标签。
   *
   * 上游四步：目录空 → 原样返回（旧源自己映射）；精确匹配 tag 或 name（忽略大小写）；
   * 按同义词组匹配；回落第一组（默认/中性）那档，仍无则返回两个空串。
   */
  static map(emotion: string, catalog: HttpTtsEmotionDraft[]): HttpTtsEmotionDraft {
    if (catalog.length === 0) {
      return { emotionTag: '', emotionName: emotion };
    }
    const key = emotion.trim().toLowerCase();
    for (let index = 0; index < catalog.length; index++) {
      const item = catalog[index];
      if (item === undefined) {
        continue;
      }
      if (item.emotionTag.toLowerCase() === key || item.emotionName.toLowerCase() === key) {
        return item;
      }
    }
    let synonyms: string[] = [];
    for (let group = 0; group < EMOTION_ALIASES.length; group++) {
      const aliases = EMOTION_ALIASES[group];
      if (aliases !== undefined && aliases.indexOf(key) >= 0) {
        synonyms = aliases;
        break;
      }
    }
    if (synonyms.length > 0) {
      for (let index = 0; index < catalog.length; index++) {
        const item = catalog[index];
        if (item === undefined) {
          continue;
        }
        const tag = item.emotionTag.toLowerCase();
        const name = item.emotionName.toLowerCase();
        if (synonyms.indexOf(tag) >= 0 || synonyms.indexOf(name) >= 0) {
          return item;
        }
      }
    }
    const fallback = EMOTION_ALIASES[0];
    if (fallback !== undefined) {
      for (let index = 0; index < catalog.length; index++) {
        const item = catalog[index];
        if (item === undefined) {
          continue;
        }
        if (fallback.indexOf(item.emotionTag.toLowerCase()) >= 0 ||
          fallback.indexOf(item.emotionName.toLowerCase()) >= 0) {
          return item;
        }
      }
    }
    return { emotionTag: '', emotionName: '' };
  }
}
