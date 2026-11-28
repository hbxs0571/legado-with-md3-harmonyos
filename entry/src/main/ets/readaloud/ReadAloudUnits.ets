/**
 * 朗读单元构建：从「本章正文 + 本章设置」产出与画布同坐标的 `SpeechUnit` 序列。
 *
 * 上游把这件事放在 `HttpReadAloudService.getPreDownloadChapter`（`:1036`）与
 * `ReadAloudBookSession` 两处，但两处必须产出**完全相同**的单元集合——注释原文：
 * 「预合成必须与实时朗读用同一种划分方式解析，否则预合成好的音频与实际朗读单元对不上」。
 * 本地同样只有一份实现，实时朗读（`Index.toggleReadAloud`）与听书下载
 * （`AudioDownloadService`）都调这里，避免两套逻辑漂移。
 *
 * 链路四步，逐条对应上游：
 * 1. 按开关取本章角色标签与配乐场景（上游 `HttpReadAloudService.kt:1056-1061`）；
 * 2. `LocalTextSemantics.parse` 把正文变成带标记的语义文本（上游 `ReaderChapterSourceParser.parse`）；
 * 3. `SpeechSegmenter.segment` 按切段模式切行/标点（上游 `ReaderReadAloudChapter.create`）；
 * 4. `splitUnitsByCastSpans` 按角色台词边界再切（上游 `CastSpeechOverlay.kt:291-335 piecesOf`）。
 */
import type { Context } from '@kit.AbilityKit';
import { LocalTextSemantics } from '../data/LocalTextSemantics';
import { BgmSceneRepository, ChapterRoleAssignment, ChapterRoleAssignmentRepository } from '../data/CastRepository';
import { CastMarkers, CastQuoteTracker } from '../reader/cast/CastMarkers';
import { CastOverlayResult, CastSpeechOverlay } from '../reader/cast/CastSpeechOverlay';
import { RegexCastEffect } from '../reader/cast/RegexCastStore';
import { VoiceEffectStore } from '../reader/cast/VoiceEffectStore';
import { SpeechSegmenter, SpeechUnit } from './SpeechSegmenter';

/** 一章朗读单元的完整产物：正文坐标、单元序列、角色分配（下载侧还要拿它算文件名）。 */
export interface ReadAloudChapterUnits {
  /** 与画布同坐标的语义正文；`unit.start/end` 是它的下标。 */
  body: string;
  /** 最终单元序列（已按角色边界切过）。 */
  units: SpeechUnit[];
  /** 本章角色分配行，空数组表示未开多角色或本章无分配。 */
  assignments: ChapterRoleAssignment[];
}

/** 构建参数：正文与阅读/朗读两侧的排版开关。 */
export interface ReadAloudUnitOptions {
  rawBody: string;
  paragraphIndent: string;
  adaptSpecialStyle: boolean;
  /** 切段模式（`SpeechSegmenter.segment` 的 mode）。 */
  contentSplitMode: string;
  contentSplitSymbols: string;
  /** 多角色朗读开关（上游 `ReadConfig.multiRoleCast`）。 */
  multiRoleCast: boolean;
  /** 场景配乐开关（上游 `ReadConfig.bgmAssign`）。 */
  bgmAssign: boolean;
  /** 书标识（本地是 `Book.id`，同 `CastCharacter.bookUrl` 口径）。 */
  bookUrl: string;
  chapterIndex: number;
}

export class ReadAloudUnits {
  /**
   * 构建一章的朗读单元。`bookUrl` 为空或本章无正文时返回空 units，调用方自行提示。
   */
  static async build(context: Context, options: ReadAloudUnitOptions): Promise<ReadAloudChapterUnits> {
    const castLabels: Map<number, string> = new Map<number, string>();
    const bgmScenes: Map<number, [string, string]> = new Map<number, [string, string]>();
    const assignments: ChapterRoleAssignment[] = [];
    if (options.bookUrl.length > 0) {
      if (options.multiRoleCast) {
        // 变声器快照必须先刷一次：VoiceEffectStore 只在版本号变化时重读，
        // 不刷的话 presets/effectsOfCharacter 是空的，ofSpeech 恒返回 undefined。
        await VoiceEffectStore.refresh(context);
        const rows = await ChapterRoleAssignmentRepository.getForChapter(
          context, options.bookUrl, options.chapterIndex);
        for (let i = 0; i < rows.length; i++) {
          const row = rows[i];
          if (row === undefined || row.characterId.length === 0 || row.characterName.length === 0) { continue; }
          const marker = CastMarkers.markerText(row.characterName, row.voicePoolLabel);
          if (marker !== undefined) { castLabels.set(row.quoteOrdinal, marker); }
          assignments.push(row);
        }
      }
      if (options.bgmAssign) {
        const marks = await BgmSceneRepository.getChapter(context, options.bookUrl, options.chapterIndex);
        for (let i = 0; i < marks.length; i++) {
          const mark = marks[i];
          if (mark === undefined || !mark.enabled || mark.poolName.length === 0) { continue; }
          bgmScenes.set(mark.paragraphOrdinal, [mark.poolName, mark.trackName]);
        }
      }
    }
    const semantic = LocalTextSemantics.parse(options.rawBody, options.paragraphIndent,
      options.adaptSpecialStyle, castLabels, bgmScenes);
    const body = semantic.content;
    const baseUnits: SpeechUnit[] = SpeechSegmenter.segment(
      body, options.contentSplitMode, options.contentSplitSymbols);
    const castUnits: SpeechUnit[] = ReadAloudUnits.splitByCastSpans(body, baseUnits, assignments);
    // ⑤ 正则角色覆盖（上游 `CastSpeechOverlay.apply` 里与正则相关的那两段）。
    // 顺序不能颠倒：分配表那层按引号切完才有稳定的单元边界，正则再在单元内部切，
    // 两层的切块因此可以嵌套共存（上游也是先 piecesOf 再 RegexCastSplitter.split）。
    //
    // 正则角色不跟「多角色朗读」开关（上游 `:59-61` 注释原话：它只被自己那条规则的
    // 启用状态管），所以这里无条件查、无条件切。规则表为空时切块退化成原序列，但
    // 「不发声单元仍要丢掉」那一步照样跑（上游 `:71` / `:76-81` 两条提前返回都调 dropSilentUnits）。
    const effects: RegexCastEffect[] = await CastSpeechOverlay.effectsForBook(context, options.bookUrl);
    const covered: CastOverlayResult = CastSpeechOverlay.apply(castUnits, effects);
    if (effects.length > 0 || covered.blankDropped > 0) {
      console.info(`[RegexCast] 本章 ${castUnits.length} 单元 → ${covered.units.length} 块，`
        + `顶音色 ${covered.regexVoiced} 段、吞字放音效 ${covered.regexMuted} 段、丢空白 ${covered.blankDropped} 个`);
    }
    return { body: body, units: covered.units, assignments: assignments };
  }

  /**
   * 按角色台词边界切成多块、每块各带自己的角色与变声器，逐条对齐上游
   * `help/readaloud/cast/CastSpeechOverlay.kt:291-335 piecesOf`。
   *
   * 为什么必须切：一个段落里可能同时有旁白和好几角色的对白，整段套一个角色的变声器
   * 会把旁白也念成那个角色的音色。切完之后每块只带自己的角色，念到谁就换谁的音色。
   */
  static splitByCastSpans(body: string, units: SpeechUnit[],
    assignments: ChapterRoleAssignment[]): SpeechUnit[] {
    if (units.length === 0 || assignments.length === 0) {
      return units;
    }
    const effectOfQuote: Map<number, ChapterRoleAssignment> = new Map<number, ChapterRoleAssignment>();
    for (let i = 0; i < assignments.length; i++) {
      const row = assignments[i];
      if (row === undefined) { continue; }
      if (row.voiceEffect.length === 0 && row.characterId.length === 0) { continue; }
      effectOfQuote.set(row.quoteOrdinal, row);
    }
    if (effectOfQuote.size === 0) {
      return units;
    }
    // ① 逐字符走一遍，收集所有「有分配」的引号区间（章内绝对下标）。
    const tracker = new CastQuoteTracker();
    const starts: number[] = [];
    const ends: number[] = [];
    const rowsOfSpan: ChapterRoleAssignment[] = [];
    for (let i = 0; i < body.length; i++) {
      tracker.feed(body.charAt(i));
      const closed = tracker.lastClosedSpan;
      if (closed === undefined) { continue; }
      const row = effectOfQuote.get(closed.ordinal);
      if (row === undefined) { continue; }
      starts.push(closed.start);
      ends.push(closed.endExclusive);
      rowsOfSpan.push(row);
    }
    if (starts.length === 0) {
      return units;
    }
    const out: SpeechUnit[] = [];
    for (let u = 0; u < units.length; u++) {
      const unit = units[u];
      if (unit === undefined) { continue; }
      // ② 与本单元相交的 span 下标，按起点升序（与上游 sortedBy { it.start } 同）。
      const own: number[] = [];
      for (let s = 0; s < starts.length; s++) {
        const start = starts[s];
        const end = ends[s];
        if (start === undefined || end === undefined) { continue; }
        if (start < unit.end && end > unit.start) { own.push(s); }
      }
      if (own.length === 0) {
        out.push(unit);
        continue;
      }
      own.sort((a: number, b: number): number => (starts[a] ?? 0) - (starts[b] ?? 0));
      // 切点：本单元两端 + 每个 span 的两端（coerce 进本单元区间），去重排序。
      const cuts: number[] = [unit.start, unit.end];
      for (let o = 0; o < own.length; o++) {
        const s = own[o] ?? 0;
        cuts.push(Math.max(unit.start, Math.min(unit.end, starts[s] ?? unit.start)));
        cuts.push(Math.max(unit.start, Math.min(unit.end, ends[s] ?? unit.end)));
      }
      cuts.sort((a: number, b: number): number => a - b);
      // pieces 与 pieceRows 平行：pieces[i] 归 pieceRows[i] 这个角色（undefined = 旁白）。
      const pieces: SpeechUnit[] = [];
      const pieceRows: (ChapterRoleAssignment | undefined)[] = [];
      for (let c = 1; c < cuts.length; c++) {
        const from = cuts[c - 1];
        const to = cuts[c];
        if (from === undefined || to === undefined || to <= from) { continue; }
        // ③ 起点最靠后那条：嵌套引号都分配过时，念的是里层那个角色。
        let row: ChapterRoleAssignment | undefined = undefined;
        let bestStart = -1;
        for (let o = 0; o < own.length; o++) {
          const s = own[o] ?? 0;
          const start = starts[s] ?? 0;
          const end = ends[s] ?? 0;
          if (start <= from && from < end && start > bestStart) {
            bestStart = start;
            row = rowsOfSpan[s];
          }
        }
        const slice = body.substring(from, to);
        // ④ 同一角色的相邻片段合并（比较角色引用，与上游 `pieces[tail].span === span` 同）。
        const tail = pieces.length - 1;
        const tailRow = tail >= 0 ? pieceRows[tail] : undefined;
        const tailPiece = tail >= 0 ? pieces[tail] : undefined;
        if (tailPiece !== undefined && tailRow === row) {
          pieces[tail] = {
            start: tailPiece.start, end: to, text: tailPiece.text + slice,
            voiceEffect: tailPiece.voiceEffect, characterId: tailPiece.characterId
          };
        } else {
          const effect = row === undefined || row.voiceEffect.length === 0 ? undefined : row.voiceEffect;
          const characterId = row === undefined || row.characterId.length === 0 ? undefined : row.characterId;
          pieces.push({ start: from, end: to, text: slice, voiceEffect: effect, characterId: characterId });
          pieceRows.push(row);
        }
      }
      // ⑤ 抹掉标记后只剩空白的碎片丢掉；全丢则回退整段（与上游 ifEmpty 同）。
      let keptCount = 0;
      for (let p = 0; p < pieces.length; p++) {
        const piece = pieces[p];
        if (piece === undefined) { continue; }
        if (CastMarkers.blank(piece.text).trim().length === 0) { continue; }
        out.push(piece);
        keptCount = keptCount + 1;
      }
      if (keptCount === 0) {
        out.push(unit);
      }
    }
    return out;
  }
}
