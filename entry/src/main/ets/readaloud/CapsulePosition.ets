/**
 * 朗读胶囊的位置换算（纯函数，无平台依赖）。
 *
 * ## 上游对应
 * `feature/readaloud/overlay/CapsulePosition.kt`（52 行）逐函数照搬，包括数值与边界条件。
 *
 * 上游头注释原文：
 * `/** 位置保存为相对屏幕底部中央的中心偏移，尺寸、导航栏和折叠状态不参与保存。 *​/`
 *
 * ## 为什么单独成文件
 * 上游把这个文件放在 `feature/readaloud/overlay/`，而窗口适配器在 `service/readaloud/`。
 * 前者是纯计算（可测、无 Context），后者是 Android 窗口 API 的封装。本地保持同样的分界：
 * 本文件只做数学，不碰任何 `@ohos.*`；窗口相关的一切在
 * `background/ReadAloudOverlayWindow.ets`。
 *
 * ## 本地复用点
 * `pages/ReaderPage.ets` 的 `capsuleRenderX()` / `persistCapsulePosition()` /
 * PanGesture 松手吸附，原先各写了一遍同类公式（注释里已标「上游 capsulePresentationOffsetX」
 * 「上游 snapCapsuleOffsetX」「上游 capsuleDockSide」）。改由本文件统一提供，避免三处公式漂移。
 */

/**
 * 胶囊中心距屏幕底部的默认距离（vp）。
 *
 * 上游 `CapsulePosition.kt:6` `const val CapsuleDefaultCenterFromBottomDp = 72f`。
 * 保存的是「相对底部中央的中心偏移」，默认 0,0 → 中心落在屏幕水平中央、距底 72vp。
 */
export const CAPSULE_DEFAULT_CENTER_FROM_BOTTOM_DP: number = 72;

/**
 * 由「中心偏移」算出窗口左上角的 y（px）。
 *
 * 上游 `capsuleWindowY(offsetYDp, density, heightPx) = ((72f - offsetYDp) * density - heightPx / 2f).roundToInt()`。
 *
 * `offsetYDp` 为正表示中心向上偏（远离底部），所以是 `72 - offsetY`。
 */
export function capsuleWindowY(offsetYDp: number, density: number, heightPx: number): number {
  return Math.round((CAPSULE_DEFAULT_CENTER_FROM_BOTTOM_DP - offsetYDp) * density - heightPx / 2);
}

/**
 * 由窗口左上角的 y（px）反算「中心偏移」。
 *
 * 上游 `capsuleOffsetY(windowY, density, heightPx) = CapsuleDefaultCenterFromBottomDp - (windowY + heightPx / 2f) / density`。
 * 与 [capsuleWindowY] 互逆。
 */
export function capsuleOffsetY(windowY: number, density: number, heightPx: number): number {
  return CAPSULE_DEFAULT_CENTER_FROM_BOTTOM_DP - (windowY + heightPx / 2) / density;
}

/**
 * 松手时吸附靠近的左右边缘，中间区域保持手动位置。
 *
 * 上游 `snapCapsuleOffsetX(offsetXDp, screenWidthDp)`：距边 ≤ 72vp 就吸到 ±edge，
 * 否则原样返回（先钳到 [-edge, edge]）。
 */
export function snapCapsuleOffsetX(offsetXDp: number, screenWidthDp: number): number {
  const edge: number = Math.max(0, screenWidthDp) / 2;
  const x: number = Math.max(-edge, Math.min(offsetXDp, edge));
  if (edge - Math.abs(x) <= 72) {
    return x < 0 ? -edge : edge;
  }
  return x;
}

/**
 * 贴边判定：-1 贴左、1 贴右、0 居中。
 *
 * 上游 `capsuleDockSide(offsetXDp, screenWidthDp)`：容差 0.5vp。
 * 上游注释原文：`/** 保存的是完整封面的中心；吸附时中心正好在屏幕边线上。 *​/`
 */
export function capsuleDockSide(offsetXDp: number, screenWidthDp: number): number {
  const edge: number = screenWidthDp / 2;
  if (edge <= 0) { return 0; }
  if (offsetXDp <= -edge + 0.5) { return -1; }
  if (offsetXDp >= edge - 0.5) { return 1; }
  return 0;
}

/**
 * 展开态的横向偏移：把「完整胶囊宽度」也收进屏内。
 *
 * 上游 `capsuleVisibleOffsetX(offsetXDp, screenWidthDp, visibleWidthDp)`：
 * 上限是 `(屏宽 - 可见宽) / 2`，下限取 0（屏比胶囊还窄时不允许负上限）。
 */
export function capsuleVisibleOffsetX(offsetXDp: number, screenWidthDp: number,
  visibleWidthDp: number): number {
  const max: number = Math.max(0, (screenWidthDp - visibleWidthDp) / 2);
  return Math.max(-max, Math.min(offsetXDp, max));
}

/**
 * 折叠 ↔ 展开过程中的横向位置：在「迷你位置」与「展开位置」之间按进度插值。
 *
 * 上游 `capsulePresentationOffsetX(offsetXDp, screenWidthDp, footprintWidthDp, expansion)`。
 * 上游注释原文：
 * `/** 迷你封面中心可到边线上；展开时随同一进度连续让位，始终保留完整封面。 *​/`
 *
 * `expansion` 会先钳到 [0,1]，越界值不会让胶囊飞出屏幕。
 */
export function capsulePresentationOffsetX(offsetXDp: number, screenWidthDp: number,
  footprintWidthDp: number, expansion: number): number {
  const edge: number = Math.max(0, screenWidthDp) / 2;
  const mini: number = Math.max(-edge, Math.min(offsetXDp, edge));
  const expanded: number = capsuleVisibleOffsetX(offsetXDp, screenWidthDp, footprintWidthDp);
  const progress: number = Math.max(0, Math.min(expansion, 1));
  return mini + (expanded - mini) * progress;
}
