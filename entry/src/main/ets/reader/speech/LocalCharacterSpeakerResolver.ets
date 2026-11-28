/**
 * 在不调用 AI 的前提下，用「上下文里出现过谁的名字」把角色型片段归给具体角色。
 * 对应上游 `app/src/main/java/io/legado/app/help/readaloud/resolve/LocalCharacterSpeakerResolver.kt`（108 行）。
 *
 * 判定方式（与上游逐条一致）：
 * - 只处理 `!userLocked && characterId == null && roleType in {Character, Thought}` 的片段；
 * - 取片段**之前**最多 64 字与**之后**最多 64 字作上下文；
 * - 命中「别名 + 说话动词 + 冒号/逗号」在**前**，或「前导标点 + 别名 + 说话动词」在**后**，即算；
 * - 候选去重后**必须唯一**（`singleOrNull`）才落，多个角色都对上时放弃；
 * - 落定后置信取 `max(原置信, 0.94)`，来源标 `local`。
 *
 * 别名表按「名字 + 别名」归一化建索引，**同一别名被多个角色拥有就丢弃**，
 * 避免「他」这种通用称呼把台词乱归人；候选按别名长度降序，长的先比。
 */
import {
  CanonicalSpeechParagraph,
  ChapterSpeechSegment,
  SPEECH_SOURCE_LOCAL,
  SpeechRoleType,
  SPEECH_ROLE_THOUGHT,
  SpeakerCharacter
} from '../../model/readaloud/ReadAloudSpeechModels';

export const LOCAL_CHARACTER_RESOLVER_VERSION: string = 'local-character-resolver-v1';

/** 上下文取多少字（上游 `CONTEXT_LENGTH = 64`）。 */
const CONTEXT_LENGTH: number = 64;
/** 落地置信下限（上游 `0.94f`）。 */
const LOCAL_CONFIDENCE: number = 0.94;

const SPEECH_VERB: string =
  '(?:说道|说|问道|问|答道|答|喊道|喊|叫道|叫|喝道|笑道|低声道|沉声道|怒道|开口道)';
const THOUGHT_VERB: string = '(?:心想|心道|暗道|想道)';

/**
 * 上游用 `[\p{L}\p{N}_]` 表示「字母或数字」。
 * ArkTS 的 RegExp 支持 `u` 标志，但这里改用显式范围（拉丁、数字、下划线、汉字、假名），
 * 既覆盖中文小说的实际文本，又不依赖引擎对 Unicode property escape 的支持。
 */
const WORD_CHAR: string = 'A-Za-z0-9_\\u4e00-\\u9fff\\u3040-\\u30ff';

/** 一个「别名 → 角色」候选，正则按别名预先编好。 */
class AliasCandidate {
  readonly alias: string;
  readonly character: SpeakerCharacter;
  private readonly beforeSpeech: RegExp;
  private readonly beforeVerb: RegExp;
  private readonly after: RegExp;
  private readonly beforeThought: RegExp;

  constructor(alias: string, character: SpeakerCharacter) {
    this.alias = alias;
    this.character = character;
    const escaped: string = LocalCharacterSpeakerResolver.escapeRegex(alias);
    // 前置断言：别名前面不是字母数字（避免「李四」命中「王李四」这种更长名字的尾巴）。
    const head: string = `(?<![${WORD_CHAR}])${escaped}`;
    this.beforeSpeech = new RegExp(`${head}\\s*(?:${SPEECH_VERB}|${THOUGHT_VERB})?\\s*[：:]\\s*$`);
    this.beforeVerb = new RegExp(`${head}\\s*(?:${SPEECH_VERB}|${THOUGHT_VERB})\\s*[，,\\s]*$`);
    this.after = new RegExp(
      `^[，,。.!！?？\\s]*(?<![${WORD_CHAR}])${escaped}\\s*(?:${SPEECH_VERB}|${THOUGHT_VERB})`
    );
    // 心理活动专用：只要「别名 + 心想类动词」，后面跟什么标点都算。
    this.beforeThought = new RegExp(`${head}\\s*${THOUGHT_VERB}\\s*[，,：:\\s]*$`);
  }

  /** 片段**之前**的上下文能不能说明是这人说的。 */
  matchesBefore(context: string, roleType: SpeechRoleType): boolean {
    if (roleType === SPEECH_ROLE_THOUGHT && this.beforeThought.test(context)) {
      return true;
    }
    return this.beforeSpeech.test(context) || this.beforeVerb.test(context);
  }

  /** 片段**之后**的上下文能不能说明是这人说的（「……」，张三说道）。 */
  matchesAfter(context: string): boolean {
    return this.after.test(context);
  }
}

export class LocalCharacterSpeakerResolver {
  /**
   * 把角色型片段归到具体角色。
   * 片段表、角色表任一为空直接原样返回（上游同样早退）。
   */
  static resolve(
    paragraphs: CanonicalSpeechParagraph[],
    segments: ChapterSpeechSegment[],
    characters: SpeakerCharacter[]
  ): ChapterSpeechSegment[] {
    if (segments.length === 0 || characters.length === 0) {
      return segments;
    }
    const paragraphsByIndex: Map<number, CanonicalSpeechParagraph> =
      new Map<number, CanonicalSpeechParagraph>();
    for (let i = 0; i < paragraphs.length; i++) {
      paragraphsByIndex.set(paragraphs[i].index, paragraphs[i]);
    }
    const candidates: AliasCandidate[] = LocalCharacterSpeakerResolver.buildAliasCandidates(characters);
    if (candidates.length === 0) {
      return segments;
    }
    const resolved: ChapterSpeechSegment[] = [];
    for (let i = 0; i < segments.length; i++) {
      const segment: ChapterSpeechSegment = segments[i];
      if (!LocalCharacterSpeakerResolver.shouldResolve(segment)) {
        resolved.push(segment);
        continue;
      }
      const paragraph: CanonicalSpeechParagraph | undefined = paragraphsByIndex.get(segment.paragraphIndex);
      if (paragraph === undefined) {
        resolved.push(segment);
        continue;
      }
      const text: string = paragraph.text;
      const start: number = LocalCharacterSpeakerResolver.clamp(segment.start, 0, text.length);
      const end: number = LocalCharacterSpeakerResolver.clamp(segment.end, start, text.length);
      // 上游 `substring(0, start).takeLast(64)`：只留紧邻片段的尾部。
      const head: string = text.substring(0, start);
      const before: string = head.length > CONTEXT_LENGTH ? head.substring(head.length - CONTEXT_LENGTH) : head;
      // 上游 `substring(end).take(64)`：只留紧邻片段的头部。
      const tail: string = text.substring(end);
      const after: string = tail.length > CONTEXT_LENGTH ? tail.substring(0, CONTEXT_LENGTH) : tail;
      const matches: SpeakerCharacter[] = [];
      const seen: Set<string> = new Set<string>();
      for (let k = 0; k < candidates.length; k++) {
        const candidate: AliasCandidate = candidates[k];
        if (!candidate.matchesBefore(before, segment.roleType) && !candidate.matchesAfter(after)) {
          continue;
        }
        if (seen.has(candidate.character.id)) {
          continue;
        }
        seen.add(candidate.character.id);
        matches.push(candidate.character);
        // 上游 `.take(2)`：拿到两个就够判「有歧义」了。
        if (matches.length >= 2) {
          break;
        }
      }
      // 上游 `singleOrNull()`：唯一才落，多解一律放弃。
      if (matches.length !== 1) {
        resolved.push(segment);
        continue;
      }
      const character: SpeakerCharacter = matches[0];
      resolved.push(LocalCharacterSpeakerResolver.copyWithCharacter(segment, character));
    }
    return resolved;
  }

  /** 上游 `ChapterSpeechSegment.shouldResolve`。 */
  private static shouldResolve(segment: ChapterSpeechSegment): boolean {
    if (segment.userLocked || segment.characterId !== null) {
      return false;
    }
    return segment.roleType === 'character' || segment.roleType === SPEECH_ROLE_THOUGHT;
  }

  /** 落定角色：逐字段拷一份（ArkTS 没有 `copy`，也不能用 `Object.assign`）。 */
  private static copyWithCharacter(
    segment: ChapterSpeechSegment,
    character: SpeakerCharacter
  ): ChapterSpeechSegment {
    const confidence: number = segment.confidence > LOCAL_CONFIDENCE ? segment.confidence : LOCAL_CONFIDENCE;
    const updated: ChapterSpeechSegment = {
      id: segment.id,
      analysisId: segment.analysisId,
      bookUrl: segment.bookUrl,
      chapterIndex: segment.chapterIndex,
      paragraphIndex: segment.paragraphIndex,
      start: segment.start,
      end: segment.end,
      chapterPosition: segment.chapterPosition,
      text: segment.text,
      roleType: segment.roleType,
      characterId: character.id,
      characterName: character.name,
      emotion: segment.emotion,
      voiceEffect: segment.voiceEffect,
      confidence: confidence,
      source: SPEECH_SOURCE_LOCAL,
      userLocked: segment.userLocked,
      createdAt: segment.createdAt,
      updatedAt: segment.updatedAt
    };
    return updated;
  }

  /** 按「名字 + 别名」建候选；同一别名被多个角色拥有则丢弃。 */
  private static buildAliasCandidates(characters: SpeakerCharacter[]): AliasCandidate[] {
    const ownersByAlias: Map<string, SpeakerCharacter[]> = new Map<string, SpeakerCharacter[]>();
    for (let i = 0; i < characters.length; i++) {
      const character: SpeakerCharacter = characters[i];
      const rawNames: string[] = [character.name];
      for (let k = 0; k < character.aliases.length; k++) {
        rawNames.push(character.aliases[k]);
      }
      const localSeen: Set<string> = new Set<string>();
      for (let k = 0; k < rawNames.length; k++) {
        const alias: string = LocalCharacterSpeakerResolver.normalizeAlias(rawNames[k]);
        if (alias.length === 0 || localSeen.has(alias)) {
          continue;
        }
        localSeen.add(alias);
        const owners: SpeakerCharacter[] | undefined = ownersByAlias.get(alias);
        if (owners === undefined) {
          ownersByAlias.set(alias, [character]);
        } else {
          // 同一别名可能被同一角色从「名字」和「别名」两处重复登记，这里按 id 去重。
          let duplicated: boolean = false;
          for (let m = 0; m < owners.length; m++) {
            if (owners[m].id === character.id) {
              duplicated = true;
              break;
            }
          }
          if (!duplicated) {
            owners.push(character);
          }
        }
      }
    }
    const candidates: AliasCandidate[] = [];
    ownersByAlias.forEach((owners: SpeakerCharacter[], alias: string): void => {
      // 上游 `owners.distinctBy(id).singleOrNull()`：多个角色共用同一别名时整条丢弃。
      if (owners.length !== 1) {
        return;
      }
      candidates.push(new AliasCandidate(alias, owners[0]));
    });
    // 上游 `sortedByDescending { it.alias.length }`：长别名先比，避免「张三」抢「张三丰」。
    candidates.sort((left: AliasCandidate, right: AliasCandidate): number => right.alias.length - left.alias.length);
    return candidates;
  }

  /** 上游 `normalizeAlias()`：去空白、去包裹引号与标点。 */
  private static normalizeAlias(value: string): string {
    let result: string = value.trim();
    const wrappers: string = '\u201c\u201d\u2018\u2019"\'《》，,。：:';
    let changed: boolean = true;
    while (changed && result.length > 0) {
      changed = false;
      const head: string = result.charAt(0);
      if (wrappers.indexOf(head) >= 0) {
        result = result.substring(1);
        changed = true;
        continue;
      }
      const last: string = result.charAt(result.length - 1);
      if (wrappers.indexOf(last) >= 0) {
        result = result.substring(0, result.length - 1);
        changed = true;
      }
    }
    return result.replace(new RegExp('\\s+', 'g'), '');
  }

  /** 与 Kotlin `Regex.escape` 等价：把正则元字符转成字面量。AliasCandidate 也要用，故公开。 */
  static escapeRegex(value: string): string {
    return value.replace(new RegExp('[.*+?^${}()|[\\]\\\\]', 'g'), '\\$&');
  }

  private static clamp(value: number, low: number, high: number): number {
    if (value < low) {
      return low;
    }
    return value > high ? high : value;
  }
}
