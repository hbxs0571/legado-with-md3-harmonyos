/**
 * 正文内容指纹与页表小工具（纯函数）
 *
 * 批12 判据③：这几个函数原先都是 `pages/ReaderPage.ets` 的方法，方法体不碰页面
 * 生命周期或 UI 状态，却被 `reader/core/*` 通过 Host 接口反向调回来执行——等于把
 * 引擎代码留在壳层。按判据「引擎代码全部在 reader/core/ 下」搬到这里，页面侧只留
 * 一行转发（Host 接口签名不变）。
 *
 * 搬迁纪律：算式逐字照抄，只把 `this.localReaderPages` 之类的读状态改成入参。
 */

import { LocalReaderPage } from '../../../pages/LocalReaderPaginator';

/**
 * 正文内容指纹（FNV-1a 32 位），供章页快照键区分同一章的不同正文。
 *
 * 不能用 `readerContentRevision`：它单调递增，换回同一章会永远 miss 快照；
 * 正文没变时指纹稳定仍能命中，编辑正文后指纹改变就让旧页表失效。
 */
export function readerContentFingerprint(text: string): string {
  let hash = 2166136261;
  for (let i = 0; i < text.length; i++) {
    hash ^= text.charCodeAt(i);
    hash = Math.imul(hash, 16777619) >>> 0;
  }
  return hash.toString(36);
}

/**
 * 该章是否已经有排好的页。
 *
 * 窗口表最多装「当前章 ±1」，所以只要判断该章有没有被排进来过。
 * 占位页不参与这个判断——占位页是「等着被替换」的记号，不是「已经有正文」。
 */
export function readerHasChapterPages(pages: LocalReaderPage[], chapterIndex: number): boolean {
  for (const page of pages) {
    if ((page.chapterIndex ?? 0) === chapterIndex && page.messageText === undefined) { return true; }
  }
  return false;
}

/**
 * 按 Unicode 码点反转正文（竖排/从右往左阅读时用）。
 *
 * 逐个 UTF-16 码元扫描，遇到高位代理（0xD800..0xDBFF）且后随低位代理
 * （0xDC00..0xDFFF）就整体取两个码元，否则单码元——避免把 emoji 之类的
 * 增补平面字符拆成两个孤立代理项。
 */
export function readerReverseByCodePoint(content: string): string {
  const characters: string[] = [];
  for (let index = 0; index < content.length; index++) {
    const firstUnit = content.charCodeAt(index);
    if (firstUnit >= 0xD800 && firstUnit <= 0xDBFF && index + 1 < content.length) {
      const secondUnit = content.charCodeAt(index + 1);
      if (secondUnit >= 0xDC00 && secondUnit <= 0xDFFF) {
        characters.push(content.substring(index, index + 2));
        index++;
        continue;
      }
    }
    characters.push(content.charAt(index));
  }
  let reversed: string = '';
  for (let index = characters.length - 1; index >= 0; index--) {
    reversed += characters[index] ?? '';
  }
  return reversed;
}
