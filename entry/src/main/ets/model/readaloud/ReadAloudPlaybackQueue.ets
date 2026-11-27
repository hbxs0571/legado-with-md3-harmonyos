/**
 * 朗读播放队列，逐条对齐上游 `domain/model/readaloud/ReadAloudPlaybackQueue.kt`。
 *
 * 上游这个队列是「按章内绝对字符位置定位」的，与阅读器分页完全解耦：
 * 每个 cue 带 `chapterStart`/`chapterEnd`，`cursorAt` 用二分找「哪一句包含这个位置」，
 * 前后翻就是下标加减一。本地朗读目前用 `unitStarts: number[]` 自己找下标，
 * 这里把上游的模型层补齐，供后续按 cue 播放与位置回写共用。
 */

import { CharacterPerformanceProfile, SpeechRoleType, SPEECH_ROLE_NARRATOR } from './ReadAloudSpeechModels';
import { ReadAloudVoice } from '../ReadAloudVoice';

/** 上游 `ReadAloudPlaybackCue`：队列里的一句话。 */
export interface ReadAloudPlaybackCue {
  text: string;
  /** 段首在整章 body 中的字符位置（含）。 */
  chapterStart: number;
  /** 段末在整章 body 中的字符位置（不含），非标题 cue 恒等于 `chapterStart + text.length`。 */
  chapterEnd: number;
  paragraphIndex: number;
  /** 这一段指定的音色；为空时由路由层回退。 */
  voice: ReadAloudVoice | null;
  fallbackVoices: ReadAloudVoice[];
  roleType: SpeechRoleType;
  characterId: string | null;
  emotion: string;
  voiceEffect: string;
  soundEffect: string;
  characterPerformance: CharacterPerformanceProfile | null;
  isChapterTitle: boolean;
}

/** 上游 `ReadAloudPlaybackCursor`：播放游标（第几句 + 句内偏移）。 */
export interface ReadAloudPlaybackCursor {
  cueIndex: number;
  offset: number;
}

/** 上游 `ReadAloudPlaybackInfo`：播报给界面的当前播放信息。 */
export interface ReadAloudPlaybackInfo {
  chapterPosition: number;
  chapterLength: number;
  text: string;
  engineName: string;
  characterName: string;
  roleType: SpeechRoleType;
  chapterTitle: string;
  chapterIndex: number;
}

/** 上游 `ReadAloudPlaybackInfo()` 的默认值（chapterIndex 为 -1 表示未知）。 */
export function defaultReadAloudPlaybackInfo(): ReadAloudPlaybackInfo {
  return {
    chapterPosition: 0,
    chapterLength: 0,
    text: '',
    engineName: '',
    characterName: '',
    roleType: SPEECH_ROLE_NARRATOR,
    chapterTitle: '',
    chapterIndex: -1
  };
}

/** 上游 `ReadAloudPlaybackCue` 的构造：只给必填项，其余取上游默认值。 */
export function readAloudPlaybackCue(text: string, chapterStart: number, chapterEnd: number,
  paragraphIndex: number, roleType: SpeechRoleType): ReadAloudPlaybackCue {
  return {
    text: text,
    chapterStart: chapterStart,
    chapterEnd: chapterEnd,
    paragraphIndex: paragraphIndex,
    voice: null,
    fallbackVoices: [],
    roleType: roleType,
    characterId: null,
    emotion: '',
    voiceEffect: '',
    soundEffect: '',
    characterPerformance: null,
    isChapterTitle: false
  };
}

/**
 * 上游 `ReadAloudPlaybackQueue` 的不可变实现。
 *
 * 上游构造时用 `init`/`require` 做两条断言（`chapterStart >= 0`、非标题 cue 的
 * `chapterEnd == chapterStart + text.length`），本地在 `buildReadAloudPlaybackQueue`
 * 里做同样校验并抛 `Error`（ArkTS 没有 `require`）。
 */
export class ReadAloudPlaybackQueue {
  readonly cues: ReadAloudPlaybackCue[];

  constructor(cues: ReadAloudPlaybackCue[]) {
    this.cues = cues;
  }

  /** 上游 `isEmpty`。 */
  isEmpty(): boolean {
    return this.cues.length === 0;
  }

  /**
   * 上游 `leadingTitleCueCount`：开头连续多少个章节标题 cue。
   * 上游写的是 `indexOfFirst { !isChapterTitle }`，找不到时取 `size`。
   */
  leadingTitleCueCount(): number {
    for (let index = 0; index < this.cues.length; index++) {
      const cue = this.cues[index];
      if (cue !== undefined && !cue.isChapterTitle) {
        return index;
      }
    }
    return this.cues.length;
  }

  /**
   * 上游 `cursorAt`：按章内绝对位置定位到句与句内偏移。
   *
   * 只在正文 cue（跳过开头标题）上二分：`chapterEnd <= position` 说明还在后面、
   * `chapterStart > position` 说明已经过了、否则就是这一句。没命中时取插入点前一位
   * （夹到最后一句），偏移按 `position - chapterStart` 夹进 `0..text.length`。
   */
  cursorAt(chapterPosition: number): ReadAloudPlaybackCursor | null {
    const bodyStartIndex = this.leadingTitleCueCount();
    if (bodyStartIndex >= this.cues.length) {
      return null;
    }
    const position = Math.max(0, chapterPosition);
    let low = bodyStartIndex;
    let high = this.cues.length - 1;
    let found = -1;
    // 上游用 binarySearch(comparator)，这里手写等价二分：找第一个 chapterEnd > position 的 cue。
    while (low <= high) {
      const mid = Math.floor((low + high) / 2);
      const cue = this.cues[mid];
      if (cue === undefined) {
        break;
      }
      if (cue.chapterEnd <= position) {
        low = mid + 1;
      } else if (cue.chapterStart > position) {
        high = mid - 1;
      } else {
        found = mid;
        break;
      }
    }
    const index = found >= 0 ? found : Math.min(Math.max(low, bodyStartIndex), this.cues.length - 1);
    const cue = this.cues[index];
    if (cue === undefined) {
      return null;
    }
    return {
      cueIndex: index,
      offset: Math.min(Math.max(0, position - cue.chapterStart), cue.text.length)
    };
  }

  /** 上游 `previous`：越界返回 null，偏移归 0。 */
  previous(cursor: ReadAloudPlaybackCursor): ReadAloudPlaybackCursor | null {
    const index = cursor.cueIndex - 1;
    if (index < 0 || index >= this.cues.length) {
      return null;
    }
    return { cueIndex: index, offset: 0 };
  }

  /** 上游 `next`：越界返回 null，偏移归 0。 */
  next(cursor: ReadAloudPlaybackCursor): ReadAloudPlaybackCursor | null {
    const index = cursor.cueIndex + 1;
    if (index < 0 || index >= this.cues.length) {
      return null;
    }
    return { cueIndex: index, offset: 0 };
  }

  /**
   * 上游 `withChapterTitle`：在队首插一条章节标题 cue。
   * 标题 trim 后为空、队列为空、或队首已经是标题时原样返回。
   */
  withChapterTitle(title: string): ReadAloudPlaybackQueue {
    const normalizedTitle = title.trim();
    if (normalizedTitle.length === 0 || this.cues.length === 0) {
      return this;
    }
    const first = this.cues[0];
    if (first !== undefined && first.isChapterTitle) {
      return this;
    }
    const titleCue = readAloudPlaybackCue(normalizedTitle, 0, 0, -1, SPEECH_ROLE_NARRATOR);
    titleCue.isChapterTitle = true;
    const next: ReadAloudPlaybackCue[] = [titleCue];
    for (let index = 0; index < this.cues.length; index++) {
      const cue = this.cues[index];
      if (cue !== undefined) {
        next.push(cue);
      }
    }
    return new ReadAloudPlaybackQueue(next);
  }

  /** 上游 `Empty`。 */
  static empty(): ReadAloudPlaybackQueue {
    return new ReadAloudPlaybackQueue([]);
  }

  /**
   * 上游 `from(plan, narration)`：把播放计划转成队列。
   *
   * 上游按 `compareBy(chapterStart, chapterEnd)` 排序后断言相邻不重叠；本地照做，
   * 重叠时抛 `Error`（上游是 `require` 抛 IllegalArgumentException）。
   */
  static from(cues: ReadAloudPlaybackCue[]): ReadAloudPlaybackQueue {
    if (cues.length === 0) {
      return ReadAloudPlaybackQueue.empty();
    }
    const sorted: ReadAloudPlaybackCue[] = [];
    for (let index = 0; index < cues.length; index++) {
      const cue = cues[index];
      if (cue !== undefined) {
        sorted.push(cue);
      }
    }
    sorted.sort((left: ReadAloudPlaybackCue, right: ReadAloudPlaybackCue): number => {
      if (left.chapterStart !== right.chapterStart) {
        return left.chapterStart - right.chapterStart;
      }
      return left.chapterEnd - right.chapterEnd;
    });
    for (let index = 1; index < sorted.length; index++) {
      const left = sorted[index - 1];
      const right = sorted[index];
      if (left !== undefined && right !== undefined && left.chapterEnd > right.chapterStart) {
        throw new Error('Playback cues must not overlap');
      }
    }
    return new ReadAloudPlaybackQueue(sorted);
  }
}
