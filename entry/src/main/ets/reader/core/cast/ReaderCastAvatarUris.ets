/**
 * 角色头像 URI 收集（纯函数）
 *
 * 批12 判据③：`prefetchReaderCastAvatars` 原先在 `pages/ReaderPage.ets` 里，方法体
 * 只是三层遍历页表挑出 `roleCast` 的 `avatarUri`，不含任何 UI 状态；预取动作本身
 * （`readerCanvasRenderer.prefetchAvatars`）留在页面，因为那是渲染器实例。
 */

import { LocalReaderPage } from '../../../pages/LocalReaderPaginator';

/**
 * 从页表里收集角色卡的头像 URI（去重，保持出现顺序）。
 *
 * 只认 `item.kind === 'roleCast'`；空 URI 跳过（未配头像的角色卡不该进预取队列）。
 */
export function readerCastAvatarUris(pages: LocalReaderPage[]): string[] {
  const uris: string[] = [];
  for (let index = 0; index < pages.length; index++) {
    const page = pages[index];
    if (page === undefined) { continue; }
    for (let lineIndex = 0; lineIndex < page.lines.length; lineIndex++) {
      const line = page.lines[lineIndex];
      if (line === undefined) { continue; }
      for (let itemIndex = 0; itemIndex < line.items.length; itemIndex++) {
        const item = line.items[itemIndex];
        if (item === undefined || item.kind !== 'roleCast') { continue; }
        const uri = item.avatarUri ?? '';
        if (uri.length > 0 && !uris.includes(uri)) { uris.push(uri); }
      }
    }
  }
  return uris;
}
