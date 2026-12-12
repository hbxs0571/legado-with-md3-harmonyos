/**
 * 画布预取窗口与文字背景图源收集（纯函数）
 *
 * 批12 判据③：`prefetchReaderCanvasWindow` 原先在 `pages/ReaderPage.ets` 里。
 * 真正发起预取的动作（`readerCanvasRenderer.prefetch` / `prefetchBackgrounds`）
 * 必须留在页面，因为渲染器是页面持有的实例；但「窗口取哪几页」「要预热哪些
 * 气泡背景图」是纯数据判定，搬到这里。
 *
 * 上游锚点：绘制请求要连版面一起传（批9 :1009），因为图片解码尺寸按版面实际
 * 铺开的像素算，而版面只在 layoutPage 里产出。
 */

import { ReaderCanvasWindow } from '../../ReaderCanvasSurface';
import { LocalReaderPage } from '../../../pages/LocalReaderPaginator';

/**
 * 从高亮列表里收集文字背景图（气泡图）的源，去重且保持出现顺序。
 * 空串跳过——没有背景图的高亮不该进预取队列。
 */
export function readerCanvasBackgroundSources(backgroundImages: string[]): string[] {
  const sources: string[] = [];
  for (const bgImage of backgroundImages) {
    if (bgImage.length > 0 && !sources.includes(bgImage)) {
      sources.push(bgImage);
    }
  }
  return sources;
}

/**
 * 当前预取窗口。页表为空时返回 undefined（页面侧据此直接返回，不发起预取）。
 */
export function readerCanvasPrefetchWindow(pages: LocalReaderPage[], currentPageIndex: number): ReaderCanvasWindow | undefined {
  if (pages.length === 0) { return undefined; }
  return ReaderCanvasWindow.of(pages, currentPageIndex);
}
