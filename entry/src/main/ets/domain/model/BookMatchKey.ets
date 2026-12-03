// 「是否算同一部作品」的比对键，对齐上游 `domain/model/BookMatchKey.kt`。
//
// 上游注释：加入书架查重、阅读记录归属确认都依赖这个判断，必须共用同一份实现——如果一边按
// 规范化比较、另一边按原始字符串比较，就会出现「查重说有两本、归属确认却以为只有一本」。
// 因此本文件是全仓唯一的身份规范化实现，`data/ReadRecordRepository.ets` 的
// `normalizeIdentity` 也转调这里，不再各写一份正则。

/**
 * 空白折叠正则。上游是 Kotlin 的 `Regex("[\\p{Z}\\s]+")`：
 * `\p{Z}` 覆盖 U+0020 / U+00A0 / U+1680 / U+2000–U+200A / U+202F / U+205F / U+3000，
 * `\s` 再补上 \t \r \n 等 ASCII 空白。JS 的 `\p{Z}` 需要 `u` 标志。
 */
const WHITESPACE: RegExp = /[\p{Z}\s]+/gu;

/** 上游 `ReadRecordIdentity.normalize`：折叠连续空白并去除首尾空白。 */
export function normalizeBookIdentity(value: string): string {
  const source: string = value === undefined || value === null ? '' : value;
  return source.replace(WHITESPACE, ' ').trim();
}

/** 上游 `ReadRecordIdentity.bookName`。 */
export function bookMatchKeyOf(value: string): string {
  return normalizeBookIdentity(normalizeNfkc(value));
}

/**
 * 上游 `Normalizer.normalize(value, Normalizer.Form.NFKC)`。
 *
 * 不同书源经常给出全角/半角混排的书名（如「ＡＢＣ」与「ABC」），NFKC 把兼容字符
 * 归一到标准写法后再比对。运行时不支持 `String.prototype.normalize` 时原样返回，
 * 此时退化为「不做兼容归一」，但空白折叠仍然生效。
 */
function normalizeNfkc(value: string): string {
  const source: string = value === undefined || value === null ? '' : value;
  try {
    return source.normalize('NFKC');
  } catch (error) {
    return source;
  }
}

/** 上游 `BookMatchKey.authorCompatible`：任一方作者为空时视为可能同一部作品（旧记录的作者常缺失）。 */
export function authorCompatible(left: string, right: string): boolean {
  const leftText: string = left === undefined || left === null ? '' : left;
  const rightText: string = right === undefined || right === null ? '' : right;
  if (leftText.trim().length === 0 || rightText.trim().length === 0) {
    return true;
  }
  return leftText === rightText;
}
