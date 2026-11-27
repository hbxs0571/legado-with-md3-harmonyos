/**
 * 「朗读胶囊 ↔ 听书播放页」形变的纯几何计算，逐函数对齐上游
 * `ui/book/readaloud/morph/PlayerMorphFrames.kt`（261 行）。
 *
 * 形变使用单一 0..1 进度。面板始终按全屏布局，本实现按最终坐标裁剪面板，
 * 不缩放圆角，也不随进度重测面板布局。
 *
 * **面板与封面使用不同的几何曲线**：
 * - 视觉面（板子）：单一线性 t；
 * - 封面：位置分量 e1 = 1-(1-t)²（先快）+ 尺寸分量 e2 = t²（先慢）。
 * 共用一条曲线会变成「一个框在等比放大」，板子和封面没有层次。
 *
 * 只有「面」和「封面」吃几何插值，文字控件只吃透明度（见 computeMorphVeil），
 * 否则文字会被非等比缩放拉糊。
 *
 * 本文件不碰 UI、不碰 SDK，只做数值计算，因此可在 ohosTest 里直接 import 断言。
 */

/** 矩形（左上右下，单位与调用方一致）。 */
export interface MorphRect {
  left: number;
  top: number;
  right: number;
  bottom: number;
}

/** 四角半径（对应上游 PlayerPanelCornerRadii）。 */
export interface PlayerPanelCornerRadii {
  topLeft: number;
  topRight: number;
  bottomRight: number;
  bottomLeft: number;
}

/** 视觉面形变帧。 */
export interface PlayerPanelMorphFrame {
  bounds: MorphRect;
  cornerRadiusPx: number;
  shadowAlpha: number;
  cornerRadii: PlayerPanelCornerRadii;
}

/** 封面形变帧。 */
export interface PlayerCoverMorphFrame {
  bounds: MorphRect;
  cornerRadiusPx: number;
  imageScale: number;
  imageRotationDeg: number;
  shadowAlpha: number;
}

/** 遮罩 / 内容开始淡入的下限点（上游 MORPH_VEIL_START）。 */
export const MORPH_VEIL_START: number = 0.20;
/** 遮罩 / 内容完全不透明的上限点（上游 MORPH_VEIL_END）。 */
export const MORPH_VEIL_END: number = 0.65;
/**
 * 封面旋转归零的进度点。
 * 必须早于内容淡入：胶囊展开前期旋转即平滑归零，交接处不产生抖动。
 */
export const MORPH_ROTATION_SETTLE: number = 0.20;
/**
 * 收起时保留播放页背景，只有进度降到最后 15% 才交还胶囊底色。
 * progress 是展开进度：0 为胶囊，1 为播放页，不能把收起末段误写为 0.85..1。
 */
export const MORPH_FACE_BLEND_START: number = 0;
export const MORPH_FACE_BLEND_END: number = 0.15;

/** 空矩形（对应上游 Rect.Zero / isEmpty 判据）。 */
export const EMPTY_MORPH_RECT: MorphRect = { left: 0, top: 0, right: 0, bottom: 0 };

/** 四角半径全零。 */
export const ZERO_CORNER_RADII: PlayerPanelCornerRadii =
  { topLeft: 0, topRight: 0, bottomRight: 0, bottomLeft: 0 };

/** 构造四角同值的半径（对应上游 PlayerPanelCornerRadii.all）。 */
export function allCornerRadii(radius: number): PlayerPanelCornerRadii {
  return { topLeft: radius, topRight: radius, bottomRight: radius, bottomLeft: radius };
}

/** 矩形是否为空（上游 Rect.isEmpty：宽或高不为正即空）。 */
export function morphRectIsEmpty(rect: MorphRect): boolean {
  return rect.right - rect.left <= 0 || rect.bottom - rect.top <= 0;
}

export function morphRectWidth(rect: MorphRect): number {
  return rect.right - rect.left;
}

export function morphRectHeight(rect: MorphRect): number {
  return rect.bottom - rect.top;
}

export function morphRectCenterX(rect: MorphRect): number {
  return (rect.left + rect.right) / 2;
}

export function morphRectCenterY(rect: MorphRect): number {
  return (rect.top + rect.bottom) / 2;
}

function lerp(a: number, b: number, t: number): number {
  return a + (b - a) * t;
}

/** 两端导数为零的缓动；进度类曲线用它接缝更顺。 */
export function smoothstep(x: number): number {
  const c: number = Math.max(0, Math.min(1, x));
  return c * c * (3 - 2 * c);
}

/** 位置曲线：先快后慢。 */
export function morphPositionEase(t: number): number {
  return 1 - (1 - t) * (1 - t);
}

/** 尺寸曲线：先慢后快。 */
export function morphSizeEase(t: number): number {
  return t * t;
}

/** 圆角上限：不得超过较短边的一半（上游 coerceIn(0f, minOf(w, h) / 2f)）。 */
function clampRadius(value: number, w: number, h: number): number {
  return Math.max(0, Math.min(value, Math.min(w, h) / 2));
}

/**
 * 视觉面形变：从 start（胶囊矩形）长到 end（全屏矩形）。
 *
 * **几何用单一线性 t**，与封面的两段式曲线刻意分开。
 * 两条曲线共用一条的后果是「一个框在等比放大」，板子和封面之间没有层次：
 * 板子匀速长大、封面先慢后快，才有「封面从里面长出来」的观感。
 *
 * 起点或终点未测量时返回 undefined，调用方退化为不做几何插值。
 */
export function computePanelMorphFrame(
  progress: number,
  start: MorphRect,
  end: MorphRect,
  startCornerRadiusPx: number,
  endCornerRadiusPx: number,
  endCornerRadii: PlayerPanelCornerRadii = allCornerRadii(endCornerRadiusPx),
): PlayerPanelMorphFrame | undefined {
  if (morphRectIsEmpty(start) || morphRectIsEmpty(end)) {
    return undefined;
  }
  const t: number = Math.max(0, Math.min(1, progress));
  const w: number = lerp(morphRectWidth(start), morphRectWidth(end), t);
  const h: number = lerp(morphRectHeight(start), morphRectHeight(end), t);
  const halfMin: number = Math.min(w, h) * 0.5;
  const cornerRadiusPx: number =
    lerp(startCornerRadiusPx, Math.min(endCornerRadiusPx, halfMin), t);
  return {
    bounds: {
      left: lerp(start.left, end.left, t),
      top: lerp(start.top, end.top, t),
      right: lerp(start.right, end.right, t),
      bottom: lerp(start.bottom, end.bottom, t),
    },
    cornerRadiusPx: cornerRadiusPx,
    // 阴影比尺寸收敛得快一点（收敛在 e2≈0.85）。
    shadowAlpha: lerp(1, 0, morphSizeEase(t)),
    cornerRadii: {
      topLeft: clampRadius(lerp(startCornerRadiusPx, endCornerRadii.topLeft, t), w, h),
      topRight: clampRadius(lerp(startCornerRadiusPx, endCornerRadii.topRight, t), w, h),
      bottomRight: clampRadius(lerp(startCornerRadiusPx, endCornerRadii.bottomRight, t), w, h),
      bottomLeft: clampRadius(lerp(startCornerRadiusPx, endCornerRadii.bottomLeft, t), w, h),
    },
  };
}

/**
 * 把累加旋转角折到 (-180, 180]。
 *
 * 胶囊封面是「每 12 秒转一圈」的累加动画（Animatable 一直在 +360），
 * 播放十几分钟后这个值可以到几千度。直接拿它做 × (1 - e2) 的插值，
 * 收起时飞行封面会顺着插值把前面攒下的每一圈都转一遍——这正是「返回时封面旋转很多次」的来源。
 *
 * 视觉上旋转角取模 360 完全等价，折到 (-180, 180] 还顺带保证走最短路径：
 * 形变期间最多转过半圈。
 */
export function normalizeMorphRotationDeg(deg: number): number {
  if (!Number.isFinite(deg)) {
    return 0;
  }
  const wrapped: number = deg % 360;
  if (wrapped > 180) {
    return wrapped - 360;
  }
  if (wrapped <= -180) {
    return wrapped + 360;
  }
  return wrapped;
}

/**
 * 封面形变：从胶囊里的圆形小封面长到播放页封面页的大封面。
 *
 * imageRotationDeg 是胶囊封面当前的旋转角（累加值），先归一化到半圈以内，
 * 再在 MORPH_ROTATION_SETTLE 之前回落到 0 —— 必须早于内容淡入，交接才不会「转着落地」。
 */
export function computeCoverMorphFrame(
  progress: number,
  start: MorphRect,
  end: MorphRect,
  startCornerRadiusPx: number,
  endCornerRadiusPx: number,
  imageRotationDeg: number = 0,
): PlayerCoverMorphFrame | undefined {
  if (morphRectIsEmpty(start) || morphRectIsEmpty(end)) {
    return undefined;
  }
  const t: number = Math.max(0, Math.min(1, progress));
  const e1: number = morphPositionEase(t);
  const e2: number = morphSizeEase(t);

  // 中心的 X 与 Y 用**不同**的缓动：X 先快（贴着胶囊横向就位），Y 跟尺寸一样先慢。
  // 这是「从胶囊里长出来」而不是「从胶囊里滑出来」的关键。
  const cx: number = lerp(morphRectCenterX(start), morphRectCenterX(end), e1);
  const cy: number = lerp(morphRectCenterY(start), morphRectCenterY(end), e2);
  const w: number = lerp(morphRectWidth(start), morphRectWidth(end), e2);
  const h: number = lerp(morphRectHeight(start), morphRectHeight(end), e2);
  const maxRadius: number = Math.min(w, h) * 0.5;
  return {
    bounds: { left: cx - w / 2, top: cy - h / 2, right: cx + w / 2, bottom: cy + h / 2 },
    cornerRadiusPx: Math.min(lerp(startCornerRadiusPx, endCornerRadiusPx, e2), maxRadius),
    // 页面封面不缩放，终点必须与它逐像素一致。
    imageScale: 1,
    imageRotationDeg: normalizeMorphRotationDeg(imageRotationDeg) *
      (1 - smoothstep(t / MORPH_ROTATION_SETTLE)),
    shadowAlpha: lerp(1, 0, e2),
  };
}

/**
 * 内容可见度：前 MORPH_VEIL_START 段保持全透明，最后一段才淡入。
 *
 * 单独一条曲线是刻意的：内容一旦参与几何缩放就会被拉糊，所以它只吃透明度。
 * 收起时反过来用（进度越小越透明）。
 *
 * 内容可见度使用 smoothstep 平滑窗口，保证收起中后期优雅淡出、展开中前期自然显现。
 */
export function computeMorphVeil(
  progress: number,
  veilStart: number = MORPH_VEIL_START,
  veilEnd: number = MORPH_VEIL_END,
): number {
  const t: number = Math.max(0, Math.min(1, progress));
  if (t <= veilStart) {
    return 0;
  }
  if (t >= veilEnd) {
    return 1;
  }
  return smoothstep((t - veilStart) / (veilEnd - veilStart));
}

/**
 * 视觉面的交接进度：0 = 完全是起点胶囊的脸，1 = 完全是播放页背景。
 *
 * 面板的起点就是胶囊本身（同矩形、同圆角），所以进度 0 时面板必须长得和胶囊一模一样，
 * 否则一按下去就会「先跳到播放页配色、再从那里缩小回胶囊」——收起时最明显。
 * 单条曲线同时驱动底色与背景透明度，两者不会脱节。
 */
export function computeMorphFaceBlend(
  progress: number,
  blendStart: number = MORPH_FACE_BLEND_START,
  blendEnd: number = MORPH_FACE_BLEND_END,
): number {
  const t: number = Math.max(0, Math.min(1, progress));
  if (blendEnd <= blendStart) {
    return t >= blendEnd ? 1 : 0;
  }
  return Math.max(0, Math.min(1, (t - blendStart) / (blendEnd - blendStart)));
}

/** 接近胶囊时交还原始材质，避免进度归零时才把纯色面切换成玻璃。 */
export function computeMorphPanelAlpha(progress: number): number {
  return smoothstep(progress / 0.15);
}

/** 胶囊封面与播放面使用同一淡入/淡出曲线，收起末段连续交接。 */
export function computeCapsuleCoverAlpha(progress: number): number {
  return 1 - computeMorphPanelAlpha(progress);
}

/** 无封面页面返回时，封面留在胶囊端点，随末段材质交接平滑渐显。 */
export function computeMorphFlyingCoverAlpha(progress: number, coverPageVisible: boolean): number {
  if (progress <= 0 || progress >= 1) {
    return 0;
  }
  return coverPageVisible ? 1 : 1 - computeMorphPanelAlpha(progress);
}

/** 临界阻尼弹簧临近终点的速度上限：避免甩动越过端点后切换封面。 */
export function computeMorphSettleVelocity(
  current: number, target: number, velocity: number,
): number {
  const distance: number = Math.abs(target - current);
  const limit: number = Math.min(3, Math.sqrt(260) * distance);
  return Math.max(-limit, Math.min(velocity, limit));
}

/** 系统返回只预览部分收起，保留剩余运动交给确认后的弹簧；取消时仍能恢复。 */
export function computePredictiveMorphProgress(
  startProgress: number, backProgress: number,
): number {
  return Math.max(0, Math.min(1, startProgress)) *
    (1 - 0.45 * Math.max(0, Math.min(1, backProgress)));
}
