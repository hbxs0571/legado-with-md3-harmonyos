/**
 * 正则角色覆盖层：按本书生效的正则角色规则切分朗读单元，并把「哪一块换哪个音色念 /
 * 哪一块不念改放音频」落到单元上。
 *
 * 上游：app/src/main/java/io/legado/app/help/readaloud/cast/CastSpeechOverlay.kt 的
 * `apply` 中与正则相关的两段（`:60-66` 取 effects、`:232-249` 逐单元切块并合并 carrySound）
 * 与 `dropSilentUnits`（`:257-287`）。
 *
 * 与上游的两处结构差异（都不是简化，是本地管线形态不同）：
 * 1. 上游 `CastSpeechOverlay.apply` 一次同时做「分配表引号角色」与「正则角色」两层覆盖，
 *    因为两者都改 `SpeechPlanItem` 的音色。本地分配表那层已经在 `ReadAloudUnits.splitByCastSpans`
 *    里按引号切过单元并挂了 `characterId`/`voiceEffect`，所以这里只补正则这一层，
 *    避免同一件事在两处各切一遍。
 * 2. 上游在覆盖时会顺手把「角色音色被删/停用」的情况退回旁白并记日志；本地音色可用性判定
 *    收在 `ReadAloudCueRouter.isExecutable` 与 `SpeechVoiceRouter.route` 的候选过滤里，
 *    这里只做切分与音效，不重复判可用性。
 *
 * 与上游对齐的三条硬约束：
 * - **正则角色不跟「多角色朗读」开关**：它只被自己那条规则的启用状态管。规则命中就换音色
 *   （或吞字放音效），多角色朗读关着也生效 —— 这是上游 `:59-61` 注释的原话。
 * - 换音色的块必须单独成块（一块只有一个音色、一个变声器预设）。
 * - 抹掉角色标记后只剩空白的单元不进队列：它送进引擎只会得到一段无声音频，
 *   听感就是段与段之间凭空顿一下；单元身上挂的音效不丢，并给下一个单元。
 */
import type { Context } from '@kit.AbilityKit';
import { BookRepository } from '../../data/repository/BookRepository';
import { SpeechUnit } from '../../readaloud/SpeechSegmenter';
import { CastMarkers } from './CastMarkers';
import { RegexCastEffect, RegexCastStore } from './RegexCastStore';
import { RegexCastPart, RegexCastSplitResult, RegexCastSplitter } from './RegexCastSplitter';
import { appContainer } from '../../di/AppContainer';

/** 覆盖结果：新单元序列 + 统计（进日志，便于真机排查「规则写了却没生效」）。 */
export interface CastOverlayResult {
  units: SpeechUnit[];
  /** 正则顶掉音色的块数。 */
  regexVoiced: number;
  /** 正则吞字放音效的块数。 */
  regexMuted: number;
  /** 只剩空白被丢掉的单元数。 */
  blankDropped: number;
}

/** 丢掉空白单元后的产物。 */
export interface CastSilentDropResult {
  units: SpeechUnit[];
  dropped: number;
}

export class CastSpeechOverlay {
  /**
   * 查这本书生效的正则角色规则。
   *
   * 上游 `:62-64`：`appDb.bookDao.getBook(bookUrl)?.let { RegexCastRuleStore.effectsFor(it) }`，
   * 取不到书（书已删）就当没有规则 —— 整章朗读不该因为一条规则查询失败停住。
   */
  static async effectsForBook(context: Context, bookUrl: string): Promise<RegexCastEffect[]> {
    if (bookUrl.length === 0) {
      return [];
    }
    try {
      const book = await appContainer().book.getBookByUrl(context, bookUrl);
      if (book === undefined) {
        return [];
      }
      const name: string = book.title ?? '';
      const origin: string = book.origin ?? '';
      const resolved = await RegexCastStore.effectsFor(context, name, origin);
      if (resolved.skipped.length > 0) {
        for (let i = 0; i < resolved.skipped.length; i++) {
          const skip = resolved.skipped[i];
          if (skip === undefined) {
            continue;
          }
          console.info(`[RegexCast] 规则「${skip.ruleName}」被跳过：${skip.reason}`);
        }
      }
      return resolved.effects;
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      console.warn(`[RegexCast] 读取正则角色规则失败，本章按原计划朗读：${message}`);
      return [];
    }
  }

  /**
   * 按正则规则切分单元。
   *
   * 没有规则时**仍然要丢掉不发声单元**：上游 `:71` 的提前返回是
   * `if (!multiRole && effects.isEmpty()) return dropSilentUnits(plan).first`，
   * `:76-81` 的「正文里没有角色标记」分支同样调 `dropSilentUnits`——两条路都跑。
   * 这类单元送进引擎只得到一段无声音频，听感是段与段之间凭空顿一下；早先这里
   * 直接原样返回，等于把这条口径丢了。
   */
  static apply(units: SpeechUnit[], effects: RegexCastEffect[]): CastOverlayResult {
    if (units.length === 0) {
      return { units: units, regexVoiced: 0, regexMuted: 0, blankDropped: 0 };
    }
    if (effects.length === 0) {
      const unmodified: CastSilentDropResult = CastSpeechOverlay.dropSilentUnits(units);
      return {
        units: unmodified.units,
        regexVoiced: 0,
        regexMuted: 0,
        blankDropped: unmodified.dropped
      };
    }
    const result: SpeechUnit[] = [];
    let regexVoiced: number = 0;
    let regexMuted: number = 0;
    // 整段文字都被「不念」吃掉时，音频没有后继单元可挂，先攒着落到下一个朗读单元上。
    let carrySound: string = '';
    for (let index = 0; index < units.length; index++) {
      const unit = units[index];
      if (unit === undefined) {
        continue;
      }
      // 抹平版只用来定位：标记等长替换成空格，命中不会落进标记内部，但切片仍切原文，
      // 两边下标因此可以直接对应。
      const blanked: string = CastMarkers.blank(unit.text);
      const split: RegexCastSplitResult = RegexCastSplitter.split(unit.start, unit.text, blanked, effects);
      carrySound = RegexCastSplitter.mergeSound(carrySound, split.trailingSound);
      for (let p = 0; p < split.parts.length; p++) {
        const part = split.parts[p];
        if (part === undefined) {
          continue;
        }
        const piece = CastSpeechOverlay.buildUnit(unit, part);
        if (piece === undefined) {
          continue;
        }
        if (part.voiceId !== undefined && part.voiceId.length > 0) {
          regexVoiced = regexVoiced + 1;
        }
        if (part.sound.length > 0) {
          regexMuted = regexMuted + 1;
        }
        result.push(piece);
      }
    }
    if (carrySound.length > 0 && result.length > 0) {
      // 章末只剩音效、后面没有单元可挂：并到最后一个朗读单元上，随它起播响。
      const lastIndex = result.length - 1;
      const last = result[lastIndex];
      if (last !== undefined) {
        last.soundEffect = RegexCastSplitter.mergeSound(last.soundEffect ?? '', carrySound);
      }
    }
    const kept = CastSpeechOverlay.dropSilentUnits(result);
    return {
      units: kept.units,
      regexVoiced: regexVoiced,
      regexMuted: regexMuted,
      blankDropped: kept.dropped
    };
  }

  /**
   * 一个切块 → 一个朗读单元。坐标按切块自己的绝对起点算，所以被音效吃掉的那段文字
   * 在这里就是个空洞：前后两块各归各的坐标，区间只留缝、不重叠（播放队列不许重叠）。
   *
   * 变声器优先级与音色一致：正则规则自带的预设 > 分配表那一段（`unit.voiceEffect`）。
   * 音色没顶上（规则没指定音色）时不能套正则的变声器，否则「按原声读」就成了原声加混响。
   *
   * 字段逐个显式拷贝而不是 `Object.assign`：ArkTS 的 `arkts-limited-stdlib` 禁用后者。
   */
  private static buildUnit(unit: SpeechUnit, part: RegexCastPart): SpeechUnit | undefined {
    if (part.text.length === 0) {
      return undefined;
    }
    const hasVoice: boolean = part.voiceId !== undefined && part.voiceId.length > 0;
    const piece: SpeechUnit = {
      start: part.start,
      end: part.start + part.text.length,
      text: part.text,
      voiceEffect: unit.voiceEffect,
      characterId: unit.characterId,
      regexVoiceId: unit.regexVoiceId,
      soundEffect: unit.soundEffect
    };
    if (part.sound.length > 0) {
      piece.soundEffect = RegexCastSplitter.mergeSound(piece.soundEffect ?? '', part.sound);
    }
    if (hasVoice) {
      piece.regexVoiceId = part.voiceId;
      if (part.voiceEffect.length > 0) {
        piece.voiceEffect = part.voiceEffect;
      }
    }
    return piece;
  }

  /**
   * 丢掉「一个字符都没有」的朗读单元（上游 `:257-287 dropSilentUnits`）。
   *
   * 判据是抹掉角色标记后仍为纯空白：正文里的空行、命中正好落在段首缩进之后，都会造出
   * 这种单元。`——`、`……` 这类整段纯符号**不丢**，那是正文，原样交给引擎决定念法。
   *
   * 单元身上挂的音效不丢：并给下一个单元（章末则并回最后一个）。
   */
  static dropSilentUnits(items: SpeechUnit[]): CastSilentDropResult {
    const kept: SpeechUnit[] = [];
    let blankSound: string = '';
    let dropped: number = 0;
    for (let index = 0; index < items.length; index++) {
      const item = items[index];
      if (item === undefined) {
        continue;
      }
      if (CastMarkers.blank(item.text).trim().length === 0) {
        blankSound = RegexCastSplitter.mergeSound(blankSound, item.soundEffect ?? '');
        dropped = dropped + 1;
        continue;
      }
      if (blankSound.length > 0) {
        item.soundEffect = RegexCastSplitter.mergeSound(blankSound, item.soundEffect ?? '');
        blankSound = '';
      }
      kept.push(item);
    }
    if (blankSound.length > 0 && kept.length > 0) {
      const lastIndex = kept.length - 1;
      const last = kept[lastIndex];
      if (last !== undefined) {
        last.soundEffect = RegexCastSplitter.mergeSound(last.soundEffect ?? '', blankSound);
      }
    }
    return { units: kept, dropped: dropped };
  }
}
