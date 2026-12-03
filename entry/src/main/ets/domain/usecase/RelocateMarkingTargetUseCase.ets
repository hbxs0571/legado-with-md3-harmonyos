/**
 * 划线/批注锚点重定位（上游 `domain/usecase/RelocateMarkingTargetUseCase.kt`，46 行）。
 *
 * 上游逻辑逐条对齐如下：
 * - `locate(anchor, candidates): Target?` 遍历每个候选章的正文，用
 *   `occurrences(content, anchor.selectedText)` 找出选中文字的全部出现位置，
 *   为每个位置造一条 `Match(Target(chapterIndex, position), score(...))`。
 * - 取最高分那条；**最高分并列时返回 null**（注释原文：Returns only a unique best match,
 *   leaving ambiguous targets for user confirmation）。
 * - `occurrences`：`text.isBlank()` 返回空；`indexOf` 循环，下一轮从
 *   `position + text.length` 起找（不重叠计数）。
 * - `score`：`contextBefore` 非空且 `content[0, position]` 以它结尾 → +4；
 *   `contextAfter` 非空且 `content[end, ...]` 以它开头 → +4。所以「前后文都对上」= 8 分。
 *
 * 关键语义：**只返回唯一最优解**。最高分并列（含「全部 0 分」这种常见情形）时返回
 * `undefined`，把歧义留给用户确认 —— 猜一个位置比不定位更糟，因为它会静默改掉用户
 * 原本准确的划线。
 */
import { TextProcessAnchor } from '../model/BookContentProcessModels';

/** 候选正文（上游 `Candidate`）：一章一段正文，`chapterIndex` 是该章在目录里的下标。 */
export interface MarkingCandidate {
  chapterIndex: number;
  content: string;
}

/** 定位结果（上游 `Target`）：`chapterPosition` 是 `selectedText` 在该章正文里的起始偏移。 */
export interface MarkingTarget {
  chapterIndex: number;
  chapterPosition: number;
}

/** 内部打分项（上游私有 `Match`）。 */
interface MarkingMatch {
  target: MarkingTarget;
  score: number;
}

export class RelocateMarkingTargetUseCase {

  locate(anchor: TextProcessAnchor, candidates: MarkingCandidate[]): MarkingTarget | undefined {
    const matches: MarkingMatch[] = [];
    for (const candidate of candidates) {
      const positions: number[] = this.occurrences(candidate.content, anchor.selectedText);
      for (const position of positions) {
        matches.push({
          target: { chapterIndex: candidate.chapterIndex, chapterPosition: position },
          score: this.score(candidate, position, anchor)
        });
      }
    }
    if (matches.length === 0) {
      return undefined;
    }
    // 上游 `maxByOrNull` 在并列时取第一个，这里同样取第一个（并列本来就要被下面的唯一性判定挡掉）。
    let best: MarkingMatch = matches[0];
    for (const match of matches) {
      if (match.score > best.score) {
        best = match;
      }
    }
    // 唯一性判定：最高分出现两次及以上就放弃，交用户确认。
    let bestCount: number = 0;
    for (const match of matches) {
      if (match.score === best.score) {
        bestCount += 1;
      }
    }
    return bestCount === 1 ? best.target : undefined;
  }

  /**
   * 找出 `text` 在 `content` 里的全部出现位置（含重叠推进规则照上游：
   * 下一轮从 `position + text.length` 起找，不重叠计数）。
   */
  private occurrences(content: string, text: string): number[] {
    if (text.trim().length === 0) {
      return [];
    }
    const result: number[] = [];
    let position: number = content.indexOf(text);
    while (position >= 0) {
      result.push(position);
      position = content.indexOf(text, position + text.length);
    }
    return result;
  }

  private score(candidate: MarkingCandidate, position: number, anchor: TextProcessAnchor): number {
    const end: number = position + anchor.selectedText.length;
    let score: number = 0;
    if (anchor.contextBefore.trim().length > 0 &&
      candidate.content.substring(0, position).endsWith(anchor.contextBefore)) {
      score += 4;
    }
    if (anchor.contextAfter.trim().length > 0 &&
      candidate.content.substring(end).startsWith(anchor.contextAfter)) {
      score += 4;
    }
    return score;
  }
}
