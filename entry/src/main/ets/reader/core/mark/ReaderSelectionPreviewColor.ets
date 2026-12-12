/**
 * 划词菜单的预览色解析（纯函数）
 *
 * 批12 判据③：`resolveSelectionPreviewColor` 原先在 `pages/ReaderPage.ets` 里，
 * 只做「已有标记沿用其色、否则回落到上次样式色」的判定，不碰 UI 状态。
 * 仓储解码（`decodeStyle`）由调用方以回调传入，core 不依赖 di 容器。
 *
 * 上游 `previewStyle` 带着用户在面板里选中的颜色；本地面板没有单独取色控件，
 * 颜色来自「上次用过的样式」（lastMarkingStyle）或已有标记。
 */

/** 标记的最小形状：本函数只用到 `id` 与 `color`。 */
export interface ReaderPreviewMarking {
  id: string;
  color: string;
}

/**
 * 解析划词菜单的预览色。
 *
 * @param existingId 正在编辑的已有标记 id（空串表示新建）
 * @param markings 当前书的标记列表
 * @param lastMarkingStyle 上次用过的样式串（`decodeStyle` 的入参）
 * @param decodeColor 样式串 → 颜色（页面侧注入 `appContainer().readerMarking.decodeStyle`）
 */
export function resolveReaderSelectionPreviewColor(existingId: string, markings: ReaderPreviewMarking[],
  lastMarkingStyle: string, decodeColor: (style: string) => string): string {
  if (existingId.length > 0) {
    for (const marking of markings) {
      if (marking.id === existingId) {
        return marking.color;
      }
    }
  }
  return decodeColor(lastMarkingStyle);
}
