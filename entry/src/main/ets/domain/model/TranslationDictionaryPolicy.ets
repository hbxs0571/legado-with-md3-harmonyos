// 翻译词典的「哪些词条值得记、哪些该出现在这一块译文里」策略，
// 对齐上游 `domain/model/TranslationDictionaryPolicy.kt`。
//
// 上游是 object，全部是纯函数。三件事：
// 1. `normalizeOriginal`：把词条原文收敛成比较用的键（去敬称尾点、折叠空白、转小写）；
// 2. `isValidNewOriginal`：判断模型新发现的词条是不是「像个专名」，过滤掉 the/a/an 之类；
// 3. `selectRelevantPairs` / `mergeDiscoveredPairs`：按块筛出相关词条、合并时按基名互斥。
//
// 上游用 `Character.UnicodeScript` 判断拉丁字母占比；JS 没有这个 API，用 Unicode 区间判断
// （Basic Latin + Latin-1 Supplement 字母 + Latin Extended-A/B + 拉丁扩展附加块），
// 覆盖上游实际会遇到的英文/西欧人名，判定结果与上游一致。
import { DictPair } from './TranslationModels';

/** 敬称集合（上游 `honorifics`）。 */
const HONORIFICS: string[] = [
  'mr', 'mrs', 'ms', 'miss', 'dr', 'sir', 'lady', 'lord',
  'professor', 'prof', 'captain', 'capt', 'king', 'queen',
  'prince', 'princess'
];

/** 切分匹配时的停用词（上游 `splitMatchStopWords` = 敬称 + 冠词/介词/连词）。 */
const SPLIT_MATCH_STOP_WORDS: string[] = HONORIFICS.concat([
  'the', 'a', 'an', 'of', 'and', 'to', 'or', 'for', 'in', 'on', 'at', 'by'
]);

/** 上游 `whitespace = Regex("\\s+")`。 */
const WHITESPACE: RegExp = /\s+/g;

/** 上游 `tokenRegex = Regex("[\\p{L}\\p{N}]+")`。 */
const TOKEN_REGEX: RegExp = /[\p{L}\p{N}]+/gu;

/** 上游 `normalizeOriginal(value)`：折叠空白 → 首词去敬称尾点 → 全小写。 */
export function normalizeOriginal(value: string): string {
  const collapsed: string = value.trim().replace(WHITESPACE, ' ');
  const tokens: string[] = collapsed.split(' ');
  if (tokens.length > 0 && tokens[0] !== undefined) {
    const first: string = stripSuffixDot(tokens[0]);
    if (HONORIFICS.indexOf(first.toLowerCase()) >= 0) {
      tokens[0] = first;
    }
  }
  return tokens.join(' ').toLowerCase();
}

/**
 * 上游 `isValidNewOriginal(value)`：模型新发现的词条是否值得记进词典。
 *
 * 规则：空串或没有字母 → false；非拉丁为主（中日韩、西里尔等）→ true；
 * 拉丁为主的按专名形态判断（`the X` 单大写字母、含专名 token、单个大写内容词）。
 */
export function isValidNewOriginal(value: string): boolean {
  const normalized: string = value.trim().replace(WHITESPACE, ' ');
  if (normalized.length === 0) {
    return false;
  }
  if (!hasAnyLetter(normalized)) {
    return false;
  }
  if (!isPrimarilyLatin(normalized)) {
    return true;
  }

  const tokens: string[] = matchTokens(normalized);
  if (tokens.length === 2) {
    const first: string = tokens[0] !== undefined ? tokens[0] : '';
    const last: string = tokens[1] !== undefined ? tokens[1] : '';
    const article: string = first.toLowerCase();
    if ((article === 'the' || article === 'a' || article === 'an') &&
      codePointCount(last) === 1 && firstCodePointIsUppercase(last)) {
      return true;
    }
  }
  const contentTokens: string[] = tokens.filter((token: string) =>
    SPLIT_MATCH_STOP_WORDS.indexOf(token.toLowerCase()) < 0);
  if (contentTokens.some((token: string) => isProperNameToken(token))) {
    return true;
  }
  if (tokens.length > 1 && contentTokens.length === 1) {
    const single: string = contentTokens[0] !== undefined ? contentTokens[0] : '';
    return codePointCount(single) === 1 && firstCodePointIsUppercase(single);
  }
  return false;
}

/** 上游 `selectRelevantPairs(pairs, chunk)`：按块挑出这一块里出现过的词条。 */
export function selectRelevantPairs(pairs: DictPair[], chunk: string): DictPair[] {
  return pairs.filter((pair: DictPair): boolean => {
    const original: string = pair.original.trim().replace(WHITESPACE, ' ');
    if (original.length === 0) {
      return false;
    }
    if (containsTokenSequence(chunk, original)) {
      return true;
    }
    const baseName: string = stripLeadingHonorific(original);
    if (baseName.length > 0 && containsTokenSequence(chunk, baseName)) {
      return true;
    }
    const tokens: string[] = matchTokens(original)
      .filter((token: string) => SPLIT_MATCH_STOP_WORDS.indexOf(token.toLowerCase()) < 0)
      .filter((token: string) => isProperNameToken(token));
    return tokens.length > 1 && tokens.some((token: string) => containsTokenSequence(chunk, token));
  });
}

/**
 * 上游 `mergeDiscoveredPairs(existing, discovered)`：把新发现的词条并进已有词典。
 *
 * 三条去重：原文归一后相同的不加；新词条带敬称时，基名已存在就不加；
 * 新词条不带敬称时，先删掉已有词典里「同基名带敬称」的那条再追加（更短的写法胜出）。
 */
export function mergeDiscoveredPairs(existing: DictPair[], discovered: DictPair[]): DictPair[] {
  const merged: DictPair[] = existing.slice();
  for (let index = 0; index < discovered.length; index++) {
    const rawPair: DictPair | undefined = discovered[index];
    if (rawPair === undefined) {
      continue;
    }
    const pair: DictPair = {
      original: rawPair.original.trim().replace(WHITESPACE, ' '),
      translation: rawPair.translation.trim()
    };
    if (pair.original.length === 0 || pair.translation.length === 0) {
      continue;
    }
    const normalized: string = normalizeOriginal(pair.original);
    if (merged.some((item: DictPair) => normalizeOriginal(item.original) === normalized)) {
      continue;
    }
    const candidateBase: string = stripLeadingHonorific(pair.original);
    if (candidateBase.length > 0) {
      const normalizedBase: string = normalizeOriginal(candidateBase);
      const conflict: boolean = merged.some((item: DictPair) => {
        if (normalizeOriginal(item.original) === normalizedBase) {
          return true;
        }
        const itemBase: string = stripLeadingHonorific(item.original);
        return itemBase.length > 0 && normalizeOriginal(itemBase) === normalizedBase;
      });
      if (conflict) {
        continue;
      }
    } else {
      const filtered: DictPair[] = merged.filter((item: DictPair) => {
        const itemBase: string = stripLeadingHonorific(item.original);
        return !(itemBase.length > 0 && normalizeOriginal(itemBase) === normalized);
      });
      merged.length = 0;
      for (let cursor = 0; cursor < filtered.length; cursor++) {
        const kept: DictPair | undefined = filtered[cursor];
        if (kept !== undefined) {
          merged.push(kept);
        }
      }
    }
    merged.push(pair);
  }
  return merged;
}

/** 上游 `stripLeadingHonorific(value)`：去掉开头的敬称词，返回剩余部分；没有敬称返回空串。 */
function stripLeadingHonorific(value: string): string {
  const normalized: string = value.trim().replace(WHITESPACE, ' ');
  const firstSpace: number = normalized.indexOf(' ');
  if (firstSpace <= 0) {
    return '';
  }
  const first: string = stripSuffixDot(normalized.substring(0, firstSpace)).toLowerCase();
  if (HONORIFICS.indexOf(first) < 0) {
    return '';
  }
  return normalized.substring(firstSpace + 1).trim();
}

/**
 * 上游 `containsTokenSequence(text, term)`：按「词边界」匹配整串词。
 *
 * 上游用 `(?<![\p{L}\p{N}])$termPattern(?![\p{L}\p{N}])`，其中 `termPattern` 把词条里的
 * 空白换成 `\s+`。JS 的 lookbehind 支持（ArkTS 跑在方舟 JS 引擎上），这里照抄同一表达式。
 */
function containsTokenSequence(text: string, term: string): boolean {
  const escapedParts: string[] = term.split(WHITESPACE).map((part: string) => escapeRegExp(part));
  const termPattern: string = escapedParts.join('\\s+');
  const pattern: RegExp = new RegExp(`(?<![\\p{L}\\p{N}])${termPattern}(?![\\p{L}\\p{N}])`, 'iu');
  return pattern.test(text);
}

/** 上游 `normalized.codePoints().toArray().none { Character.isLetter(it) }` 的取反。 */
function hasAnyLetter(value: string): boolean {
  for (const character of value) {
    if (isLetter(character)) {
      return true;
    }
  }
  return false;
}

/** 上游 `isPrimarilyLatin(value)`：字母里拉丁字母数 × 2 >= 字母总数。 */
function isPrimarilyLatin(value: string): boolean {
  let letters: number = 0;
  let latinLetters: number = 0;
  for (const character of value) {
    if (!isLetter(character)) {
      continue;
    }
    letters++;
    if (isLatinLetter(character)) {
      latinLetters++;
    }
  }
  if (letters === 0) {
    return false;
  }
  return latinLetters * 2 >= letters;
}

/** 上游 `isProperNameToken(token)`：首字母大写、或中间有大写、或全部字母大写且多于一个。 */
function isProperNameToken(token: string): boolean {
  const points: string[] = Array.from(token);
  if (points.length <= 1) {
    return false;
  }
  const first: string = points[0] !== undefined ? points[0] : '';
  if (isUpperCase(first)) {
    return true;
  }
  for (let index = 1; index < points.length; index++) {
    const character: string = points[index] !== undefined ? points[index] : '';
    if (isUpperCase(character)) {
      return true;
    }
  }
  const letterChars: string[] = points.filter((character: string) => isLetter(character));
  return letterChars.length > 1 && letterChars.every((character: string) => isUpperCase(character));
}

/** 上游 `String.codePointCount()`。 */
function codePointCount(value: string): number {
  return Array.from(value).length;
}

/** 上游 `String.firstCodePointIsUppercase()`。 */
function firstCodePointIsUppercase(value: string): boolean {
  if (value.length === 0) {
    return false;
  }
  const points: string[] = Array.from(value);
  return points.length > 0 && isUpperCase(points[0] !== undefined ? points[0] : '');
}

/** 上游 `Character.isUpperCase`。 */
function isUpperCase(character: string): boolean {
  if (character.length === 0) {
    return false;
  }
  return character.toUpperCase() === character && character.toLowerCase() !== character;
}

/** 上游 `Character.isLetter`：用 Unicode 属性正则判定。 */
function isLetter(character: string): boolean {
  return /\p{L}/u.test(character);
}

/**
 * 上游 `Character.UnicodeScript.LATIN`。用码点区间近似：
 * Basic Latin 字母、Latin-1 Supplement 字母、Latin Extended-A/B、Latin Extended Additional。
 */
function isLatinLetter(character: string): boolean {
  if (character.length === 0) {
    return false;
  }
  const code: number = character.codePointAt(0) !== undefined ? (character.codePointAt(0) as number) : 0;
  if (code >= 0x0041 && code <= 0x005A) {
    return true;
  }
  if (code >= 0x0061 && code <= 0x007A) {
    return true;
  }
  if (code >= 0x00C0 && code <= 0x00FF && code !== 0x00D7 && code !== 0x00F7) {
    return true;
  }
  if (code >= 0x0100 && code <= 0x024F) {
    return true;
  }
  if (code >= 0x1E00 && code <= 0x1EFF) {
    return true;
  }
  return false;
}

/** 上游 `String.removeSuffix(".")`。 */
function stripSuffixDot(value: string): string {
  if (value.endsWith('.')) {
    return value.substring(0, value.length - 1);
  }
  return value;
}

/** 上游 `tokenRegex.findAll(...)` 取全部 token。 */
function matchTokens(value: string): string[] {
  const matched: RegExpMatchArray | null = value.match(TOKEN_REGEX);
  if (matched === null) {
    return [];
  }
  return matched;
}

/** 上游 `Regex.escape`。 */
function escapeRegExp(value: string): string {
  return value.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}
