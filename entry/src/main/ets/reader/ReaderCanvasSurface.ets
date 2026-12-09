import { text, drawing, common2D } from '@kit.ArkGraphics2D';
import { image } from '@kit.ImageKit';
import {
  LocalReaderLine, LocalReaderLineItem, LocalReaderPage, LocalReaderRule
} from '../pages/LocalReaderPaginator';
import {
  CurlPoint, PageCurlFrame, PageCurlGeometry, ReaderCurlRenderPaths, ReaderCurlTouchPolicy,
  ReaderCurlVisualPolicy
} from './core/transition/ReaderPageCurl';
import {
  isNinePatchSource, ReaderNineSliceLayout, ReaderTextBackgroundImage, ReaderTextBackgroundRun
} from './platform/ReaderTextBackground';
import { ReaderSvgPath } from './platform/ReaderSvgPath';
import { CastCapsuleGeometry } from './cast/CastCapsuleGeometry';
import { CastCapsuleStyle } from './cast/CastCapsuleStyle';

/**
 * 画布正文渲染层（阶段 A）。
 *
 * 对齐上游 feature/reader/ReaderCanvasSurface.kt：
 * - 页面窗口（previous / current / next / nextPlus）而不是单页；
 * - 逐行逐元素绘制（paragraph.paint / drawImageRect），不再生成 Span 组件树；
 * - 转场按 ReaderPageTransition.kt 的 transforms() 计算每页位移与 z 序；
 * - 没有当前页就什么都不画（上游 `val current = pages.current ?: return`），
 *   绝不回落到「整章连续滚动」那套排版。
 *
 * 单位口径：进入画布的一切坐标都是物理像素（px）。Paragraph.layoutSync / paint /
 * TextStyle.fontSize / Run.getPositions 全按 px，而分页器按 vp 计算，所以由调用方
 * 用 vp2px / fp2px 换算好再塞进来，画布层不做 vp 换算。
 */

// ---------------------------------------------------------------------------
// 转场模型（照抄 ReaderPageTransition.kt）
// ---------------------------------------------------------------------------

export enum ReaderTransitionMode {
  COVER = 0,
  SLIDE = 1,
  SIMULATION = 2,
  SCROLL = 3,
  FADE = 4,
  NONE = 5
}

export enum ReaderTransitionDirection {
  NONE = 0,
  PREVIOUS = 1,
  NEXT = 2
}

/** `fromPageAnim(value: Int)`：0 覆盖 / 1 滑动 / 2 仿真 / 3 滚动 / 4 淡入 / 其他 无。 */
export function readerTransitionModeFromPageAnim(value: number): ReaderTransitionMode {
  if (value === 0) {
    return ReaderTransitionMode.COVER;
  }
  if (value === 1) {
    return ReaderTransitionMode.SLIDE;
  }
  if (value === 2) {
    return ReaderTransitionMode.SIMULATION;
  }
  if (value === 3) {
    return ReaderTransitionMode.SCROLL;
  }
  if (value === 4) {
    return ReaderTransitionMode.FADE;
  }
  return ReaderTransitionMode.NONE;
}

/** `data class ReaderPageTransform(translationX, translationY, alpha)`，长度单位 px。 */
export class ReaderPageTransform {
  translationX: number = 0;
  translationY: number = 0;
  alpha: number = 1;
}

/** `data class ReaderTransitionTransforms(previous, current, next, currentOnTop)`。 */
export class ReaderTransitionTransforms {
  previous: ReaderPageTransform = new ReaderPageTransform();
  current: ReaderPageTransform = new ReaderPageTransform();
  next: ReaderPageTransform = new ReaderPageTransform();
  currentOnTop: boolean = false;
  /**
   * 上游用 `previous == null` / `next == null` 表示「这一页本回合不参与绘制」。
   * 本地 transform 是必填对象，所以用这两个标记保留同一语义 —— 否则「无转场」时
   * 邻页会以位移 0 的身份盖在 current 上，画出错误的页。
   */
  drawsPrevious: boolean = false;
  drawsNext: boolean = false;
}

/** `data class ReaderPageTransition(direction, offsetPx, pageExtentPx, dragging)`。 */
export class ReaderPageTransition {
  direction: ReaderTransitionDirection = ReaderTransitionDirection.NONE;
  offsetPx: number = 0;
  pageExtentPx: number = 0;
  dragging: boolean = false;

  /** `progress = if (pageExtentPx <= 0f) 0f else (abs(offsetPx) / pageExtentPx).coerceIn(0f, 1f)`。 */
  progress(): number {
    if (this.pageExtentPx <= 0) {
      return 0;
    }
    const ratio = Math.abs(this.offsetPx) / this.pageExtentPx;
    return Math.min(1, Math.max(0, ratio));
  }

  clone(): ReaderPageTransition {
    const next = new ReaderPageTransition();
    next.direction = this.direction;
    next.offsetPx = this.offsetPx;
    next.pageExtentPx = this.pageExtentPx;
    next.dragging = this.dragging;
    return next;
  }
}

/** `data class ReaderTransitionDecision(targetOffsetPx, commit)`。 */
export class ReaderTransitionDecision {
  targetOffsetPx: number = 0;
  commit: boolean = false;
}

/** 拖动方向在 touch-slop 处锁定后不再改变（`ReaderHorizontalDrag.capture`）。 */
export function captureReaderDragDirection(totalDeltaPx: number): ReaderTransitionDirection {
  if (totalDeltaPx > 0) {
    return ReaderTransitionDirection.PREVIOUS;
  }
  if (totalDeltaPx < 0) {
    return ReaderTransitionDirection.NEXT;
  }
  return ReaderTransitionDirection.NONE;
}

/**
 * `object ReaderPageTransitionPolicy`：拖动钳制、松手判定、时长折算、transforms()。
 * 常量全部来自 ReaderPageTransition.kt / ReaderPageTurnSpeed.kt，不要改。
 */
export class ReaderPageTransitionPolicy {
  static readonly COMMIT_PROGRESS: number = 0.35;
  static readonly FLING_VELOCITY_PX_PER_SECOND: number = 900;
  static readonly BASE_DURATION_MILLIS: number = 360;
  /** 淡入转场松手判定阈值只有 10%（上游 ReaderCanvasSurface.kt:1457 的 `if (fade) 0.1f`）。 */
  static readonly FADE_COMMIT_PROGRESS: number = 0.1;
  /** 覆盖转场尾部阴影：宽 36dp、色 0x30111111（上游 ReaderCoverShadowPolicy）。 */
  static readonly COVER_SHADOW_WIDTH_DP: number = 36;
  static readonly COVER_SHADOW_ARGB: number = 0x30111111;

  /**
   * 上游 ReaderPageTransition.kt:88-96 `forComposedWindow`：组合窗口的当前页一旦就是
   * 刚提交翻页的目标页，说明新页已经接管画面，上一回合的残留位移必须清掉，
   * 否则会看到「新页带着旧位移滑进来」。
   */
  static forComposedWindow(transition: ReaderPageTransition, composedCurrentPageIndex: number,
    committedPageIndex: number): ReaderPageTransition {
    if (committedPageIndex >= 0 && composedCurrentPageIndex === committedPageIndex) {
      return new ReaderPageTransition();
    }
    return transition;
  }

  /** FADE 取整段基准时长，其余按剩余距离缩放（`settleDurationMillis`）。 */
  static settleDurationMillis(mode: ReaderTransitionMode, currentOffsetPx: number, targetOffsetPx: number,
    pageExtentPx: number, baseDurationMillis: number): number {
    if (mode === ReaderTransitionMode.FADE) {
      return baseDurationMillis;
    }
    if (pageExtentPx <= 0) {
      return 0;
    }
    const remaining = Math.abs(targetOffsetPx - currentOffsetPx) / pageExtentPx;
    const scaled = Math.trunc(baseDurationMillis * remaining);
    return Math.min(baseDurationMillis, Math.max(0, scaled));
  }

  /** 拖动期位移：方向锁定时按可用方向钳制；不可翻页时恒为 0 且 dragging=false。 */
  static drag(direction: ReaderTransitionDirection, deltaPx: number, pageExtentPx: number,
    hasPrevious: boolean, hasNext: boolean): ReaderPageTransition {
    // 上游 ReaderPageTransition.kt:142：页宽无效，或「位移为 0 且方向未锁定」时直接返回空转场，
    // 只把 pageExtentPx 带出去（后面 settleDurationMillis 靠它算时长）。
    if (pageExtentPx <= 0 || (deltaPx === 0 && direction === ReaderTransitionDirection.NONE)) {
      const empty = new ReaderPageTransition();
      empty.pageExtentPx = pageExtentPx;
      return empty;
    }
    const result = new ReaderPageTransition();
    result.direction = direction;
    result.pageExtentPx = pageExtentPx;
    let available = false;
    if (direction === ReaderTransitionDirection.PREVIOUS && hasPrevious) {
      available = true;
      result.offsetPx = Math.min(pageExtentPx, Math.max(0, deltaPx));
    } else if (direction === ReaderTransitionDirection.NEXT && hasNext) {
      available = true;
      result.offsetPx = Math.min(0, Math.max(-pageExtentPx, deltaPx));
    }
    if (!available) {
      result.offsetPx = 0;
      result.dragging = false;
      result.direction = ReaderTransitionDirection.NONE;
      return result;
    }
    result.dragging = result.offsetPx !== 0;
    return result;
  }

  /**
   * 松手判定（`release`）：
   * `commit = !cancelled && dragging && (movingForward ?: (progress >= 0.35 || velocityCommits))`。
   * 上游 `movingForward` 只在最后一段拖动方向明确时才有值，否则回落到位移/速度阈值。
   */
  static release(transition: ReaderPageTransition, velocityPxPerSecond: number,
    movingForward?: boolean, cancelled: boolean = false,
    commitProgress: number = ReaderPageTransitionPolicy.COMMIT_PROGRESS,
    lastDragDeltaPx?: number): ReaderTransitionDecision {
    const decision = new ReaderTransitionDecision();
    if (transition.direction === ReaderTransitionDirection.NONE) {
      return decision;
    }
    let velocityCommits = false;
    if (transition.direction === ReaderTransitionDirection.PREVIOUS) {
      velocityCommits = velocityPxPerSecond >= ReaderPageTransitionPolicy.FLING_VELOCITY_PX_PER_SECOND;
    } else if (transition.direction === ReaderTransitionDirection.NEXT) {
      velocityCommits = velocityPxPerSecond <= -ReaderPageTransitionPolicy.FLING_VELOCITY_PX_PER_SECOND;
    }
    // 上游 ReaderPageTransition.kt:170-173：松手时若拿到「最后一段非零拖动位移」，
    // 就以它的方向作为判定依据（Horizontal View delegate 的做法），拿不到才回落到
    // 位移进度与甩动速度阈值。
    let resolvedForward = movingForward;
    if (resolvedForward === undefined && lastDragDeltaPx !== undefined && lastDragDeltaPx !== 0) {
      resolvedForward = transition.direction === ReaderTransitionDirection.NEXT
        ? lastDragDeltaPx < 0
        : lastDragDeltaPx > 0;
    }
    const commitByDistance = resolvedForward !== undefined
      ? resolvedForward
      : (transition.progress() >= commitProgress || velocityCommits);
    decision.commit = !cancelled && transition.dragging && commitByDistance;
    if (decision.commit) {
      decision.targetOffsetPx = transition.direction === ReaderTransitionDirection.PREVIOUS
        ? transition.pageExtentPx
        : -transition.pageExtentPx;
    } else {
      decision.targetOffsetPx = 0;
    }
    return decision;
  }

  /**
   * `transforms(mode)`：阶段 A 只落地 COVER，其余分支先按上游语义写全，
   * 但 SLIDE / FADE / 折页 / 滚动在阶段 B 才接到手势与绘制。
   * 上游用 `previous/next == null` 表示「本回合不画这一页」，这里用 drawsPrevious/drawsNext 等价表达。
   */
  static transforms(mode: ReaderTransitionMode, transition: ReaderPageTransition,
    pageWidthPx: number): ReaderTransitionTransforms {
    const out = new ReaderTransitionTransforms();
    if (transition.direction === ReaderTransitionDirection.NONE) {
      // 上游 null 分支：只画 current，邻页一个都不参与（否则邻页位移 0 会盖在 current 上）
      return out;
    }
    const progress = transition.progress();
    const width = pageWidthPx;
    const offset = transition.offsetPx;
    if (transition.direction === ReaderTransitionDirection.PREVIOUS) {
      if (mode === ReaderTransitionMode.FADE) {
        out.previous.alpha = progress;
        out.drawsPrevious = true;
      } else if (mode === ReaderTransitionMode.COVER) {
        out.previous.translationX = -width + offset;
        out.drawsPrevious = true;
      } else if (mode === ReaderTransitionMode.SLIDE) {
        out.previous.translationX = -width + offset;
        out.current.translationX = offset;
        out.drawsPrevious = true;
      }
      return out;
    }
    // NEXT
    if (mode === ReaderTransitionMode.FADE) {
      out.next.alpha = progress;
      out.drawsNext = true;
    } else if (mode === ReaderTransitionMode.COVER) {
      // 旧页盖在上面滑出，新页位移 0 就在原位 —— 屏幕任何一帧都不会空。
      out.current.translationX = offset;
      out.currentOnTop = true;
      out.drawsNext = true;
    } else if (mode === ReaderTransitionMode.SLIDE) {
      out.current.translationX = offset;
      out.next.translationX = width + offset;
      out.currentOnTop = true;
      out.drawsNext = true;
    }
    return out;
  }
}

// ---------------------------------------------------------------------------
// 连续滚动（照抄 ReaderScrollState.kt）
// ---------------------------------------------------------------------------

export enum ReaderScrollCrossing {
  NONE = 0,
  PREVIOUS = 1,
  NEXT = 2
}

export class ReaderScrollResult {
  offsetPx: number = 0;
  crossing: ReaderScrollCrossing = ReaderScrollCrossing.NONE;
  hitBoundary: boolean = false;
}

/** 一行的纵向区间（滚动坐标系，已含 stackOffset）。 */
export class ReaderScrollLine {
  top: number = 0;
  bottom: number = 0;
  /** 本行有文字项（上游 `visible.filter { element is Text }` 的判据）。 */
  hasText: boolean = false;
  /** 本行有图片项（上游 `visible.any { element is Image }` 的判据）。 */
  hasImage: boolean = false;
}

/** 一行正文在滚动坐标系里的位置与身份（可见首行查询用）。 */
class ReaderVisibleTextLine {
  top: number = 0;
  chapterIndex: number = 0;
  startPosition: number = 0;
}

/**
 * 屏幕第一行正文的位置（上游 `ReaderVisibleTextPositionPolicy.ReaderVisibleTextPosition`，
 * `feature/reader/core/readaloud/ReaderVisibleTextPositionPolicy.kt`）。
 *
 * `chapterPosition` 是**渲染坐标**（`LocalReaderLine.startPosition` 口径），
 * 调用方用 `LocalTextSemantics.toSourcePosition` 转原文坐标再交给朗读。
 */
export class ReaderVisibleTextPosition {
  chapterIndex: number = 0;
  chapterPosition: number = 0;
}

export class ReaderScrollPolicy {
  /**
   * 滚动模式的下一页/上一页步距：滚到只剩一行，而不是整屏。
   *
   * 上游 `ReaderScrollPolicy.pageStep`：NEXT 取最远可见行的顶边、PREVIOUS 取最近
   * 可见行的底边，钳进 [0, viewport]；为 0（整屏都被同一行占满）时退回整屏。
   *
   * 还有一条短路（上游 `ReaderScrollState.kt:61`）：可见区里没有文字行，
   * **或者**当前页不保留行内图、而可见区里有图片元素时，直接退化成整屏——
   * 整页都是图时没有「滚到只剩一行」的意义。
   * `inlineImagesPreserveScrollLine` 对应上游 `ReaderPage.inlineImagesPreserveScrollLine`
   * （`LegacyReaderChapterPaginator.kt:278` = 图片样式为 INLINE，本地 `TEXT` 档）。
   */
  static pageStep(lines: ReaderScrollLine[], contentTopPx: number, contentBottomPx: number,
    isPrevious: boolean, viewportExtentPx: number, inlineImagesPreserveScrollLine: boolean = true): number {
    const viewport = viewportExtentPx > 0 ? viewportExtentPx : 1;
    let maxTop = -Number.MAX_VALUE;
    let minBottom = Number.MAX_VALUE;
    let visible = 0;
    let hasImage = false;
    for (const line of lines) {
      if (line.bottom <= contentTopPx || line.top >= contentBottomPx) {
        continue;
      }
      if (line.hasImage) {
        hasImage = true;
      }
      if (!line.hasText) {
        continue;
      }
      visible = visible + 1;
      if (line.top > maxTop) {
        maxTop = line.top;
      }
      if (line.bottom < minBottom) {
        minBottom = line.bottom;
      }
    }
    // 可见区里没有正文（整页是图或空白），或图片页不保留行：退化成整屏
    if (visible === 0 || (!inlineImagesPreserveScrollLine && hasImage)) {
      return isPrevious ? viewport : -viewport;
    }
    const raw = isPrevious
      ? viewport - (minBottom - contentTopPx)
      : maxTop - contentTopPx;
    const distance = Math.max(0, Math.min(viewport, raw));
    const effective = distance > 0 ? distance : viewport;
    return isPrevious ? effective : -effective;
  }

  /** 步进时长按位移折算（上游 stepDurationMillis，线性缓动）。 */
  static stepDurationMillis(distancePx: number, viewportExtentPx: number,
    animationSpeedMillis: number): number {
    if (viewportExtentPx <= 0) {
      return animationSpeedMillis;
    }
    const duration = animationSpeedMillis * Math.abs(distancePx) / viewportExtentPx;
    return Math.max(1, Math.trunc(duration));
  }

  /**
   * 把一次滚动位移落到偏移上，越过页边界时返回 crossing 让调用方换窗口。
   * 上游 `ReaderScrollPolicy.apply` 逐分支照抄，含「章末不够一屏时钳回」的兜底。
   */
  static apply(offsetPx: number, deltaPx: number, previousExtentPx: number,
    currentExtentPx: number, viewportExtentPx: number, hasPrevious: boolean,
    hasNext: boolean): ReaderScrollResult {
    const result = new ReaderScrollResult();
    if (currentExtentPx <= 0) {
      result.offsetPx = 0;
      return result;
    }
    const next = offsetPx + deltaPx;
    if (next > 0) {
      if (hasPrevious && previousExtentPx > 0) {
        result.offsetPx = next - previousExtentPx;
        result.crossing = ReaderScrollCrossing.PREVIOUS;
        return result;
      }
      result.offsetPx = 0;
      result.hitBoundary = true;
      return result;
    }
    if (!hasNext && next < 0 && next + currentExtentPx < viewportExtentPx) {
      result.offsetPx = Math.min(0, viewportExtentPx - currentExtentPx);
      result.hitBoundary = true;
      return result;
    }
    if (next < -currentExtentPx) {
      if (hasNext) {
        result.offsetPx = next + currentExtentPx;
        result.crossing = ReaderScrollCrossing.NEXT;
        return result;
      }
      result.offsetPx = Math.min(0, viewportExtentPx - currentExtentPx);
      result.hitBoundary = true;
      return result;
    }
    result.offsetPx = next;
    return result;
  }
}

/**
 * 抬手后的滚动惯性（上游 `ReaderCanvasSurface.kt:1414-1452` 的
 * `Animatable(0f).animateDecay(velocity, scrollDecay)`）。
 *
 * 上游用的是 Compose 的 spline-based decay（`rememberSplineBasedDecay`，
 * 见 `feature/reader/ReaderCanvasSurface.kt:17`/`:261`）。它的数值曲线就是
 * `android.widget.OverScroller.SplineOverScroller` 那一套：Compose 的
 * FlingCalculator 注释写明「Using the same math as ViewConfiguration
 * .getScrollFriction()」，采样表同样由 START_TENSION / END_TENSION / INFLEXION
 * 定出的三次贝塞尔反解而来。所以这里逐行照抄那套公式——先按物理系数算出
 * 总位移与总时长，再按 101 点采样表插值出任意时刻的位移比例，
 * 不再用早前自定的指数衰减（λ=3.3/s、固定 1200ms 上限）。
 * ArkUI 没有 animateDecay，把同一条曲线拆成「总位移 / 总时长 / 某时刻位移」
 * 三个纯函数，由调用方按帧驱动。
 */
export class ReaderScrollDecay {
  /** 上游 `OverScroller.DECELERATION_RATE = log(0.78)/log(0.9)`。 */
  static readonly DECELERATION_RATE: number = Math.log(0.78) / Math.log(0.9);
  /** 张力线交点在 (INFLEXION, 1) 处。 */
  static readonly INFLEXION: number = 0.35;
  static readonly START_TENSION: number = 0.5;
  static readonly END_TENSION: number = 1.0;
  /** 上游 `ViewConfiguration.getScrollFriction()` 的常量值。 */
  static readonly SCROLL_FRICTION: number = 0.015;
  /** 上游 `SensorManager.GRAVITY_EARTH`。 */
  static readonly GRAVITY_EARTH: number = 9.80665;
  /** 采样点数：上游 `OverScroller.NB_SAMPLES`。 */
  static readonly NB_SAMPLES: number = 100;

  private static splineBuilt: boolean = false;
  private static readonly SPLINE_POSITION: number[] = [];
  private static readonly SPLINE_TIME: number[] = [];

  /** 逐行照抄上游 `SplineOverScroller` 的静态块：二分求三次贝塞尔的反函数。 */
  private static buildSpline(): void {
    if (ReaderScrollDecay.splineBuilt) { return; }
    ReaderScrollDecay.splineBuilt = true;
    const p1 = ReaderScrollDecay.START_TENSION * ReaderScrollDecay.INFLEXION;
    const p2 = 1 - ReaderScrollDecay.END_TENSION * (1 - ReaderScrollDecay.INFLEXION);
    let xMin = 0;
    let yMin = 0;
    for (let i = 0; i < ReaderScrollDecay.NB_SAMPLES; i++) {
      const alpha = i / ReaderScrollDecay.NB_SAMPLES;
      let xMax = 1;
      let x = 0;
      let coef = 0;
      let tx = 0;
      while (true) {
        x = xMin + (xMax - xMin) / 2;
        coef = 3 * x * (1 - x);
        tx = coef * ((1 - x) * p1 + x * p2) + x * x * x;
        if (Math.abs(tx - alpha) < 1e-5) { break; }
        if (tx > alpha) { xMax = x; } else { xMin = x; }
      }
      ReaderScrollDecay.SPLINE_POSITION.push(
        coef * ((1 - x) * ReaderScrollDecay.START_TENSION + x) + x * x * x);

      let yMax = 1;
      let y = 0;
      let dy = 0;
      while (true) {
        y = yMin + (yMax - yMin) / 2;
        coef = 3 * y * (1 - y);
        dy = coef * ((1 - y) * ReaderScrollDecay.START_TENSION + y) + y * y * y;
        if (Math.abs(dy - alpha) < 1e-5) { break; }
        if (dy > alpha) { yMax = y; } else { yMin = y; }
      }
      ReaderScrollDecay.SPLINE_TIME.push(coef * ((1 - y) * p1 + y * p2) + y * y * y);
    }
    ReaderScrollDecay.SPLINE_POSITION.push(1);
    ReaderScrollDecay.SPLINE_TIME.push(1);
  }

  /** 上游 `mPhysicalCoeff = GRAVITY_EARTH * 39.37 * ppi * 0.84`，`ppi = density * 160`。 */
  private static physicalCoeff(densityPxPerVp: number): number {
    const ppi = Math.max(1, densityPxPerVp) * 160;
    return ReaderScrollDecay.GRAVITY_EARTH * 39.37 * ppi * 0.84;
  }

  /** 上游 `getSplineDeceleration`。 */
  private static splineDeceleration(velocityPxPerSecond: number, densityPxPerVp: number): number {
    return Math.log(ReaderScrollDecay.INFLEXION * Math.abs(velocityPxPerSecond) /
      (ReaderScrollDecay.SCROLL_FRICTION * ReaderScrollDecay.physicalCoeff(densityPxPerVp)));
  }

  /** 上游 `getSplineFlingDistance`（恒为正）。 */
  static flingDistance(velocityPxPerSecond: number, densityPxPerVp: number): number {
    if (velocityPxPerSecond === 0) { return 0; }
    const l = ReaderScrollDecay.splineDeceleration(velocityPxPerSecond, densityPxPerVp);
    const decelMinusOne = ReaderScrollDecay.DECELERATION_RATE - 1;
    return ReaderScrollDecay.SCROLL_FRICTION * ReaderScrollDecay.physicalCoeff(densityPxPerVp) *
      Math.exp(ReaderScrollDecay.DECELERATION_RATE / decelMinusOne * l);
  }

  /** 上游 `getSplineFlingDuration`（毫秒）。 */
  static flingDuration(velocityPxPerSecond: number, densityPxPerVp: number): number {
    if (velocityPxPerSecond === 0) { return 0; }
    const l = ReaderScrollDecay.splineDeceleration(velocityPxPerSecond, densityPxPerVp);
    const decelMinusOne = ReaderScrollDecay.DECELERATION_RATE - 1;
    return Math.max(0, Math.round(1000 * Math.exp(l / decelMinusOne)));
  }

  /** 带符号的总位移：上游 `mSplineDistance = totalDistance * signum(velocity)`。 */
  static totalDistance(velocityPxPerSecond: number, densityPxPerVp: number): number {
    const sign = velocityPxPerSecond < 0 ? -1 : 1;
    return sign * ReaderScrollDecay.flingDistance(velocityPxPerSecond, densityPxPerVp);
  }

  /**
   * 第 elapsedMillis 毫秒时已经滑过的距离（带符号）。
   * 上游 `SplineOverScroller.update()` 的 SPLINE 分支：按归一化时间在采样表里
   * 线性插值出位移系数，再乘总位移。
   */
  static distanceAt(velocityPxPerSecond: number, elapsedMillis: number, densityPxPerVp: number): number {
    const total = ReaderScrollDecay.totalDistance(velocityPxPerSecond, densityPxPerVp);
    const duration = ReaderScrollDecay.flingDuration(velocityPxPerSecond, densityPxPerVp);
    if (duration <= 0) { return total; }
    if (elapsedMillis >= duration) { return total; }
    if (elapsedMillis <= 0) { return 0; }
    ReaderScrollDecay.buildSpline();
    const t = elapsedMillis / duration;
    const index = Math.floor(ReaderScrollDecay.NB_SAMPLES * t);
    let distanceCoef = 1;
    if (index < ReaderScrollDecay.NB_SAMPLES) {
      const tInf = index / ReaderScrollDecay.NB_SAMPLES;
      const tSup = (index + 1) / ReaderScrollDecay.NB_SAMPLES;
      const dInf = ReaderScrollDecay.SPLINE_POSITION[index];
      const dSup = ReaderScrollDecay.SPLINE_POSITION[index + 1];
      const velocityCoef = (dSup - dInf) / (tSup - tInf);
      distanceCoef = dInf + (t - tInf) * velocityCoef;
    }
    return distanceCoef * total;
  }
}

// ---------------------------------------------------------------------------
// 页面窗口（照抄 ReaderPage.kt 的 ReaderPageWindow / ReaderPageNavigator.window）
// ---------------------------------------------------------------------------

/**
 * 一页位图快照的身份键。
 *
 * 对齐上游 `PageSnapshotKey`（`ReaderCanvasSurface.kt:2298-2311`）的口径：任何会改变该页像素的输入
 * 都必须进键，否则会命中过期位图。上游用 `pageId + revision + layoutRevision` 认页，本地
 * `LocalReaderPage` 没有这两个字段，改用「章内页号 + 页的起止字符位置 + 排版键」三元组——
 * 重排会换掉页对象、改字号会换排版键，两条都能让旧键失效。
 *
 * 选区不进键：上游把 `activeSelection` 放进键，结果是选区一动就整页 miss（等于不缓存）。
 * 本地改成「有选区时干脆不走快照」，效果等价且省一张全屏位图。
 */
export class ReaderPageSnapshotKey {
  /** 章内页号。 */
  pageIndex: number = 0;
  /** 页的起止字符位置（分页产物，重排必变）。 */
  startPosition: number = 0;
  endPosition: number = 0;
  /** 排版与配色签名（视口尺寸、字号、字体、背景色、强调色、预览样式全在里面）。 */
  layoutSignature: string = '';

  toString(): string {
    return `${this.pageIndex}|${this.startPosition}|${this.endPosition}|${this.layoutSignature}`;
  }
}

/**
 * 会话级页位图快照池，对齐上游 `PageSnapshotBitmapPool`（`ReaderCanvasSurface.kt:2348-2385`）。
 *
 * 上游靠 `GraphicsLayer.toImageBitmap()` 抓已渲染的整页；本地没有 GraphicsLayer，改成「离屏再画
 * 一遍到 PixelMap」（`image.createPixelMapSync` + `new drawing.Canvas(pixelMap)`，本机已探针验证
 * 可用）。成本结构相同：都是一次整页渲染换之后每帧只 blit。
 *
 * 容量取 3，照上游 `MAX_ENTRIES = 3` 的注释「三张全屏 ARGB 位图 ≈ 旧 View 的 cur/prev/next
 * 三张快照；再多就是白占内存」。本地折页一次要 base + reveal 两张，自动翻页揭示要 next 一张，
 * 三张刚好覆盖。
 */
export class ReaderPageSnapshotPool {
  private entries: Map<string, image.PixelMap> = new Map<string, image.PixelMap>();
  private order: string[] = [];
  /** 池容量。对外可见：渲染器要按「三张全屏位图」算内存预算。 */
  static readonly MAX_ENTRIES: number = 3;

  /** 命中返回位图（并把它挪到最近使用端），未命中返回 undefined。 */
  get(key: ReaderPageSnapshotKey): image.PixelMap | undefined {
    const text = key.toString();
    const hit = this.entries.get(text);
    if (hit === undefined) {
      return undefined;
    }
    const at = this.order.indexOf(text);
    if (at >= 0) {
      this.order.splice(at, 1);
    }
    this.order.push(text);
    return hit;
  }

  /** 放进池子；超容量时淘汰最久未用的那张并释放它。 */
  put(key: ReaderPageSnapshotKey, bitmap: image.PixelMap): void {
    const info = bitmap.getImageInfoSync();
    if (info.size.width <= 0 || info.size.height <= 0) {
      bitmap.release();
      return;
    }
    const text = key.toString();
    const old = this.entries.get(text);
    if (old !== undefined) {
      old.release();
      const at = this.order.indexOf(text);
      if (at >= 0) {
        this.order.splice(at, 1);
      }
    }
    this.entries.set(text, bitmap);
    this.order.push(text);
    while (this.order.length > ReaderPageSnapshotPool.MAX_ENTRIES) {
      const oldest = this.order.shift();
      if (oldest === undefined) {
        break;
      }
      const dropped = this.entries.get(oldest);
      this.entries.delete(oldest);
      dropped?.release();
    }
  }

  /** 清空并释放全部位图（换章 / 重排 / 换书时调）。 */
  clear(): void {
    for (const bitmap of this.entries.values()) {
      bitmap.release();
    }
    this.entries.clear();
    this.order = [];
  }
}

export class ReaderCanvasPage {  page: LocalReaderPage;
  pageIndex: number;

  constructor(page: LocalReaderPage, pageIndex: number) {
    this.page = page;
    this.pageIndex = pageIndex;
  }
}

export class ReaderCanvasWindow {
  previous: ReaderCanvasPage | undefined = undefined;
  current: ReaderCanvasPage | undefined = undefined;
  next: ReaderCanvasPage | undefined = undefined;
  nextPlus: ReaderCanvasPage | undefined = undefined;

  /** `ReaderPageNavigator.window(pages, pageIndex)`：一次给出相邻四页。 */
  static of(pages: LocalReaderPage[], pageIndex: number): ReaderCanvasWindow {
    const window = new ReaderCanvasWindow();
    if (pageIndex < 0 || pageIndex >= pages.length) {
      return window;
    }
    window.current = new ReaderCanvasPage(pages[pageIndex], pageIndex);
    if (pageIndex > 0) {
      window.previous = new ReaderCanvasPage(pages[pageIndex - 1], pageIndex - 1);
    }
    if (pageIndex + 1 < pages.length) {
      window.next = new ReaderCanvasPage(pages[pageIndex + 1], pageIndex + 1);
    }
    if (pageIndex + 2 < pages.length) {
      window.nextPlus = new ReaderCanvasPage(pages[pageIndex + 2], pageIndex + 2);
    }
    return window;
  }

  /** 预取用：窗口里所有非空页。 */
  all(): ReaderCanvasPage[] {
    const list: ReaderCanvasPage[] = [];
    if (this.previous !== undefined) {
      list.push(this.previous);
    }
    if (this.current !== undefined) {
      list.push(this.current);
    }
    if (this.next !== undefined) {
      list.push(this.next);
    }
    if (this.nextPlus !== undefined) {
      list.push(this.nextPlus);
    }
    return list;
  }
}

// ---------------------------------------------------------------------------
// 绘制输入
// ---------------------------------------------------------------------------

/** 版面几何，全部 px。列宽、正文宽高来自 ReaderPage 的既有布局计算（vp → px）。 */
export class ReaderCanvasLayout {
  /** 正文区左边缘（含 padding 与刘海内缩已算掉的列起点）。 */
  originXpx: number = 0;
  /** 正文区上边缘。 */
  originYpx: number = 0;
  bodyWidthPx: number = 0;
  bodyHeightPx: number = 0;
  columnCount: number = 1;
  columnStridePx: number = 0;
  /** 底部对齐的逐行位移（vp 的对齐值已换算成 px）。单列时用这一项。 */
  bottomJustifyGapPx: number = 0;
  /**
   * 逐列的底部对齐位移（px）。双页模式两列的剩余高度不同，上游 `justifyColumnBottom()`
   * 是按列各算一份的，所以这里存一份数组；为空时回落到 `bottomJustifyGapPx`。
   */
  bottomJustifyGapByColumn: number[] = [];
  /**
   * vp → px 的比例（等于 `vp2px(1)`）。
   * 分页器（LocalReaderPaginator）产出的行高、行距、字宽、图片尺寸全是 vp，
   * 而画布 context 与 Paragraph 一律按 px，所以这些量在绘制时必须乘上它。
   * 只作用于 vp 量：本类里已带 Px 后缀的字段与 style 里的 xPx 字段都已是 px，不要再乘。
   */
  vpScale: number = 1;
  viewportWidthPx: number = 0;
  viewportHeightPx: number = 0;
}

/** 正文样式，全部 px。 */
export class ReaderCanvasStyle {
  colorArgb: number = 0xFF000000;
  fontFamilies: string[] = [];
  fontSizePx: number = 16;
  /** 100..900，绘制时映射成 text.FontWeight 枚举。 */
  fontWeight: number = 400;
  italic: boolean = false;
  letterSpacingPx: number = 0;
  underline: boolean = false;
  underlineColorArgb: number = 0xFF000000;
  underlineWidthPx: number = 1;
  /** 下划线相对行盒底部的偏移（可负，对应 underlinePadding − 10）。 */
  underlineOffsetPx: number = 0;
  underlineExtend: boolean = false;
  dashIntervals: number[] = [];
  imagePlaceholderArgb: number = 0x2E808080;
  /**
   * 动态着重下划线开关（上游 useUnderline，PreferKey.kt:113）。
   *
   * 与 `underline` 是两回事：`underline` 给每一行正文都画一条线；
   * 这个只在「朗读中的行」与「搜索命中的行」上画，范围取整行
   * （上游 ReaderEmphasisUnderlineRun.kt 的注释：取命中元素自身边界会把线缩成
   * 命中词的宽度，与旧版 `TextLine.drawTextLine` 不一致）。
   */
  emphasisUnderline: boolean = false;
  /** 着重下划线颜色：上游取正文色（不是下划线色）。 */
  emphasisUnderlineColorArgb: number = 0xFF000000;
  /** 着重下划线粗细：上游取 underlineHeight。 */
  emphasisUnderlineWidthPx: number = 1;
  /** 着重下划线相对行底的偏移：上游固定 1dp。 */
  emphasisUnderlineBottomOffsetPx: number = 0;
  /**
   * 文字阴影开关（上游 textShadow，ReadBookConfig.kt:234-244）。
   *
   * 阴影不是段落样式：上游在 shaper 里调 `Paint.setShadowLayer(radius, dx, dy, color)`
   * （`AndroidReaderTextShaper.kt:40`），是绘制期效果，不影响排版与测宽。
   * 本地因此也不进 `getParagraph` 的缓存键，只在 `drawTextBoxText` 施加。
   */
  shadow: boolean = false;
  /** 阴影模糊半径（px），上游 shadowRadius，默认 16。 */
  shadowRadiusPx: number = 0;
  /** 阴影横向偏移（px，可负），上游 shadowDx，默认 1。 */
  shadowDxPx: number = 0;
  /** 阴影纵向偏移（px，可负），上游 shadowDy，默认 1。 */
  shadowDyPx: number = 0;
  /** 阴影颜色，上游 textShadowColor（日/夜各一个，默认都是 #3E3D3B）。 */
  shadowColorArgb: number = 0xFF3E3D3B;
}

/**
 * 章标题样式（全部 px）。
 *
 * 上游标题是排版流里的普通文本块，只是换了一套 paint
 * （`LegacyReaderPaginationStyleFactory.kt:99-113` 的 titleStyle/titlePaint）：
 * 字号、字重、字色、字距、行距倍率都跟正文分开。本地因此不能复用 `ReaderCanvasStyle`，
 * 否则标题会被当成正文画。
 */
export class ReaderCanvasTitleStyle {
  colorArgb: number = 0xFF000000;
  fontFamilies: string[] = [];
  /** 标题基准字号（px）；元素实际字号 = 它 × `LocalReaderLineItem.titleFontScale`。 */
  fontSizePx: number = 16;
  fontWeight: number = 400;
  /** 标题字距（px）。上游 titlePaint 不带 letterSpacing，默认 0。 */
  letterSpacingPx: number = 0;
  /** 1 = 水平居中（上游 `titleAlignment == CENTER`），0 = 起始对齐。 */
  align: number = 0;
}

/**
 * 一块待合并的文字底色矩形（画布坐标）。
 *
 * 上游 `feature/reader/core/style/ReaderBackgroundBounds.kt` 会把同一视觉行上相邻同色的
 * 底色块并成一条连续色带，否则排版按样式段切分后逐段铺色，字与字之间会留缝。
 */
class ReaderCanvasBackgroundRect {
  left: number = 0;
  top: number = 0;
  right: number = 0;
  bottom: number = 0;
  colorArgb: number = 0;
  /** 背景框边框：颜色 0 表示不描边；粗细与圆角是 px。 */
  borderColorArgb: number = 0;
  borderWidthPx: number = 0;
  borderRadiusPx: number = 0;
}

/** 一条高亮 / 笔记标记，start/end 是渲染坐标（与 LocalReaderLineItem 同口径）。 */
/** 分段后的「文本 + 生效样式」，供 ParagraphBuilder 逐段 pushStyle。 */
class ReaderCanvasStyledSegment {
  text: string = '';
  range: ReaderCanvasStyleRange | undefined = undefined;
}

/**
 * 选区样式预览（上游 `selectionPreviewStyle: TextProcessStyle?`）。
 *
 * 上游在「划词后当场选样式」（`MarkingDelegate.save` 的 `inlineMode` 分支）时把待选样式
 * 写进 `previewStyle`，画布据它在正文上直接预演：`backgroundArgb` 铺底色、
 * `decoration` 画下划线/删除线/荧光、`textColorArgb` 改字色
 * （`ReaderCanvasSurface.kt:2799-2801`、`:2889-2930`）。
 */
export class ReaderCanvasSelectionPreviewStyle {
  /** 0 表示不改字色，回落到元素自身样式色（上游 `textColor ?: previewBaseTextColor`）。 */
  textColorArgb: number = 0;
  /** 0 表示不铺底色（上游 `style.bgColor`）。 */
  backgroundArgb: number = 0;
  /** 与 ReaderCanvasStyleRange.decoration 同口径：0 无 / 1 实线 / 2 虚线 / 3 波浪 / 4 双线 / 6 删除线 / 7 荧光。 */
  decoration: number = 0;
  decorationArgb: number = 0;
  underlineWidthVp: number = 1;
  underlineOffsetVp: number = 0;
}

/**
 * 正文样式区间（高亮规则 / 划线「文字颜色」）。
 *
 * 坐标与 `LocalReaderLineItem.startPosition` 同口径（渲染坐标）。
 * 数组顺序即优先级：后面的区间覆盖前面的重叠部分——上游
 * `LegacyReaderStyleRangeMapper.map()` 里高亮规则按 `position` 升序、用户划线
 * 用 `priority = 10_000 + index` 压在上面，同一句里「上层的赢」。
 */
export class ReaderCanvasStyleRange {
  start: number = 0;
  /** 规则自带的下划线粗细（vp，0 表示沿用正文下划线的口径）。 */
  underlineWidthVp: number = 0;
  /** 规则自带的下划线偏移（vp，相对行盒底部，可负）。 */
  underlineOffsetVp: number = 0;
  end: number = 0;
  /** 0 表示不覆盖文字颜色。 */
  textColorArgb: number = 0;
  /** 0 表示没有底色。 */
  backgroundArgb: number = 0;
  /** 0 无 / 1 实线 / 2 虚线 / 3 波浪 / 4 双线 / 6 删除线（对齐 TextDecorationType）。 */
  decoration: number = 0;
  decorationArgb: number = 0;
  /** 文字背景图（气泡图）源路径，空串表示无。 */
  bgImage: string = '';
  /** 0 平铺 / 1 等比内缩居中裁剪 / 2 等比填充居中 / 3 九宫格。 */
  bgImageFit: number = 0;
  /** 图片大小 0.1~5。 */
  bgImageScale: number = 1;
  npLeft: number = 0.1;
  npRight: number = 0.1;
  npTop: number = 0.1;
  npBottom: number = 0.1;
  /** 九宫格左右偏移（vp，画布换算 px），可负。 */
  bgLengthOffsetLeft: number = 0;
  bgLengthOffsetRight: number = 0;
  /**
   * 命中排版：规则自带的字体族。空数组表示沿用正文默认字体。
   *
   * 上游 `LegacyReaderStyleRangeMapper.kt:210-300` 把 `fontPath` 解析成 family 后挂到
   * `ReaderCharacterStyle`，绘制时逐段换字体。
   */
  fontFamilies: string[] = [];
  /** 命中排版：字重 0 表示不覆盖；非 0 用 100..900 口径。 */
  fontWeightValue: number = 0;
  /** 命中排版：0 不覆盖 / 1 强制斜体 / -1 强制不斜。 */
  italicOverride: number = 0;
  /** 命中排版：字号偏移（px，规则里是 sp/dp 口径，注入时已换算）。 */
  fontSizeOffsetPx: number = 0;
  /** 命中排版：命中首字之前多出的间距（px）。 */
  letterSpacingBeforePx: number = 0;
  /** 命中排版：命中末字之后多出的间距（px）。 */
  letterSpacingAfterPx: number = 0;
  /**
   * 背景框边框：颜色 0 表示不描边（与上游 borderColor == null 同义）。
   * 粗细 / 圆角是 px（规则里是 dp，注入时已换算）。
   */
  borderColorArgb: number = 0;
  borderWidthPx: number = 0;
  borderRadiusPx: number = 0;
  /** 自定义 SVG 下划线（mode 5）的路径串，空串表示没配。 */
  underlineSvgPath: string = '';
  /**
   * 基线位移（px，正数下沉、负数上浮，0 表示不位移）。
   *
   * 对应上游 `ReaderChapterBlockMeasurer.kt:375-386`：上下标不改字号，只把基线
   * 上移 `ascent/2` 或下移 `descent/2`（`ReaderInlineSourceStyle.superscript` /
   * `subscript`）。SDK 侧载体是 `text.TextStyle.baselineShift`（`@ohos.graphics.text.d.ts:1209`）。
   */
  baselineShiftPx: number = 0;
}

export class ReaderCanvasMarking {
  start: number = 0;
  end: number = 0;
  /** 背景色（含 alpha）。 */
  backgroundArgb: number = 0;
  /** 0 无下划线 / 1 实线 / 2 虚线 / 3 波浪（波浪暂按实线画）。 */
  decoration: number = 0;
  decorationArgb: number = 0;
}

/**
 * 页眉页脚里单个槽位的内容（与上游 `ReaderPageTip` 同构）。
 *
 * 走画布绘制而不是 ArkUI 组件之后，槽位内容只能是「字符串 + 图形类型」这种纯数据：
 * 取数仍由 ReaderPage 负责（`getReaderInfoValue` / `isReaderInfoGraphic`），
 * 本类只描述怎么画。
 */
export class ReaderCanvasDecorationTip {
  /** 文字内容。图形型里 `BATTERY_INNER` / `BATTERY_CLASSIC` / `ARROW` 会把它画在图标旁边。 */
  text: string = '';
  /** 0 = 左、1 = 中、2 = 右（上游 `ReaderTipAlignment.START/CENTER/END`）。 */
  alignment: number = 0;
  /**
   * 0 = 纯文字；其余是本地图形型 tip 的编号（3/8/13/14/15/16，见 isReaderInfoGraphic）。
   * 直接沿用本地编号而不是另立一套枚举：绘制端照 ReaderInfoBattery 的四形态画，
   * 少一层映射就少一处「同一个 tip 在 ArkUI 与画布里长得不一样」的偏差。
   */
  visual: number = 0;
  batteryPercent: number = 0;
}

/**
 * 一整行页眉或页脚（与上游 `ReaderTipRow` 同构）。
 *
 * 纵向构成必须与分页器预留的那段高度逐项相等，否则分页按 A 排、画布按 B 画，
 * 末行会被页脚压住或留出一条空带：内容行 `lineHeightPx` + 分隔线 1px（可选）
 * + `paddingTopPx` + `paddingBottomPx`。
 */
export class ReaderCanvasDecorationRow {
  visible: boolean = false;
  tips: ReaderCanvasDecorationTip[] = [];
  colorArgb: number = 0xFF000000;
  fontSizePx: number = 0;
  fontFamilies: string[] = [];
  /** 内容行高（px）。ArkUI 版是固定的 18vp，搬进画布后按同一值换算，保持视觉不变。 */
  lineHeightPx: number = 0;
  paddingLeftPx: number = 0;
  paddingRightPx: number = 0;
  paddingTopPx: number = 0;
  paddingBottomPx: number = 0;
  /** 分隔线颜色；`< 0` 表示不画（上游 `dividerColorArgb?.let { ... }`）。 */
  dividerColorArgb: number = -1;
  /**
   * 分隔线厚度（px）。
   * 必须由调用方给出而不是画布里随手取 vpScale：分页器预留的是「1vp」，
   * 画布取整后如果与它不等，正文末行与分隔线之间会多出或少掉那一像素。
   */
  dividerThicknessPx: number = 0;
  /**
   * 整行在画布坐标系里的纵向起点（px）。
   * 页眉贴画布顶（0），页脚贴画布底，由调用方算好——画布不知道视口外还有多少内边距。
   */
  originYpx: number = 0;
}

export class ReaderCanvasDrawRequest {
  window: ReaderCanvasWindow = new ReaderCanvasWindow();
  transforms: ReaderTransitionTransforms = new ReaderTransitionTransforms();
  layout: ReaderCanvasLayout = new ReaderCanvasLayout();
  style: ReaderCanvasStyle = new ReaderCanvasStyle();
  /**
   * 章标题样式。标题行（`LocalReaderLine.titleLine === true`）按它绘制，
   * 不走 `style`——上游标题与正文是两套 paint（`LegacyReaderPaginationStyleFactory.kt:99-113`）。
   */
  titleStyle: ReaderCanvasTitleStyle = new ReaderCanvasTitleStyle();
  markings: ReaderCanvasMarking[] = [];
  /** 高亮规则命中的正文样式区间（底色/字色/下划线），与 markings 一起参与逐元素绘制。 */
  highlights: ReaderCanvasStyleRange[] = [];
  /**
   * 动态着重下划线的命中区间（渲染坐标）。
   *
   * 上游 `ReaderCanvasSurface.kt:3000-3002` 用 `isSearchResult(it) || isReadAloud(it)`
   * 逐元素判命中，但画线范围是整行——所以这里只要「哪一行命中」，行内的左右端
   * 由画布按该行 Text 元素的实际边界取，与上游 `line.minOf { left }`/`maxOf { right }` 同口径。
   */
  emphasisUnderlineRanges: ReaderCanvasStyleRange[] = [];
  /** 页面底色（画布先整体铺一层，滚动/翻页时就靠它保证不透明）。 */
  pageBackgroundArgb: number = 0xFFFFFFFF;
  /**
   * 强调色：链接、朗读段、搜索命中一律取它。
   *
   * 上游 `ReaderPage.kt:260` 的 `resolvedColorArgb(accentColorArgb)`：
   * `if (link != null || readAloud || searchResult) accentColorArgb else style.colorArgb`。
   * 朗读与搜索命中本地已在 highlights 里换过字色，这里只补链接一类。
   */
  accentColorArgb: number = 0xFFFF4D55;
  /**
   * 覆盖转场尾部阴影的起点（px，<0 表示本帧不画）。
   *
   * 上游 `ReaderCanvasSurface.kt:1663-1687`：COVER 且有位移时，在移动页的尾部边缘
   * 向右铺一条 36dp 的水平渐变（`0x30111111` → 透明），盖住下方静止页。
   */
  coverShadowEdgePx: number = -1;
  /**
   * 自动翻页：下一页从顶部揭开的高度（px），<=0 表示本帧不画。
   *
   * 上游 `ReaderCanvasSurface.kt:1700-1720`：分页模式下每帧把下一页按 `autoRevealPx`
   * 裁剪后贴上来，并在揭示线下沿画一条 1px 指示线。滚动模式不走这条路径。
   */
  autoRevealPx: number = 0;
  /** 自动翻页指示线颜色（上游 autoPageIndicatorColor = colorScheme.primary）。 */
  autoPageIndicatorArgb: number = 0xFF2E7CF6;
  /** 选区（渲染坐标，与 LocalReaderLineItem.startPosition 同口径）；start < 0 表示没有选区。 */
  selectionStart: number = -1;
  selectionEnd: number = -1;
  /**
   * 选区样式预览中（上游 `previewing = selectionPreviewStyle != null && activeSelection != null`）。
   *
   * 为真时命中元素要剔掉原有底色与下划线（上游 `withoutSelectionDecorations`，
   * `ReaderCanvasSurface.kt:2873-2879`），改由 `selectionPreviewStyle` 预演。
   */
  selectionPreviewing: boolean = false;
  /** 待选样式（划词面板里当前选中的效果）；`selectionPreviewing` 为真时才有意义。 */
  selectionPreviewStyle: ReaderCanvasSelectionPreviewStyle = new ReaderCanvasSelectionPreviewStyle();
  /** 选区底色，上游 legacySelectionFill = Color(0x63858585)。 */
  selectionColorArgb: number = 0x63858585;
  /** 把手：半径与描边（上游 SelectionHandleRadius = 7.dp、SelectionHandleStrokeWidth = 2.dp）。 */
  handleRadiusPx: number = 0;
  handleStrokeWidthPx: number = 0;
  handleFillArgb: number = 0xFFFFFFFF;
  handleStrokeArgb: number = 0xFF2E7CF6;
  /**
   * 两个把手各自的透明度（0..1）。
   *
   * 上游用 `animateFloatAsState` 做「拖动哪个就把哪个淡出、松手再淡入」：
   * 拖动中该把手淡出 90ms（`SelectionHandleFadeOutMillis`），松手淡入 140ms
   * （`SelectionHandleFadeInMillis`）。本地由 `ReaderPage` 用 `createAnimator`
   * 逐帧写这两个值，画布只按值绘制，不做动画。
   */
  handleStartAlpha: number = 1;
  handleEndAlpha: number = 1;
  /** 绘制后回填：选区首/末矩形与两个把手位置（px），调用方拿来给菜单定位与命中判定。 */
  selectionStartX: number = 0;
  selectionStartY: number = 0;
  selectionEndX: number = 0;
  selectionEndY: number = 0;
  selectionTopY: number = 0;
  selectionBottomY: number = 0;
  /** 回填：两个把手竖线的上端（矩形 top），把手是「竖线 + 圆柄」的胶囊形。 */
  selectionStartTopY: number = 0;
  selectionEndTopY: number = 0;
  /**
   * 折页（SIMULATION）的触点与角点，单位 px。
   *
   * 上游 `SimulationPageStack`：`touchX/touchY/cornerY/revealProgress` 由手势或收尾动画
   * 逐帧写入，绘制期只读。只有在 `transforms.mode === SIMULATION` 且 `curlActive` 时才走折页分支。
   */
  /**
   * 折页里每页自己的纸面底色（始终不透明）。
   *
   * 上游折页是把整页位图快照 blit 上去的，一张快照天然带着自己的纸底；
   * 本地是逐元素自绘，字与字之间是透明的，两页叠在一起会互相透出双重字影，
   * 所以折页里每画一页前先按这块底色铺一次纸面。
   */
  pageSurfaceArgb: number = 0xFFFFFFFF;
  /**
   * 纸面是否不透明（没有自定义背景图时为真）。
   *
   * 上游每页都是位图快照，一张快照天然不透明；本地逐元素自绘，字与字之间是空的。
   * 翻页转场两页会重叠在一起（COVER 旧页滑走时正压在新页上），不铺纸面就会两页
   * 文字互相透出。有自定义背景图时不能铺，否则图片被纸色盖住。
   */
  pageSurfaceOpaque: boolean = true;
  /**
   * 连续滚动（SCROLL）模式。
   *
   * 上游 `ReaderCanvasSurface.kt:1517-1540` 在滚动模式下走 `ScrollPageStack`：
   * 四页按 `scrollExtentPx` 首尾堆叠、整栈按 `scrollOffsetPx` 平移，
   * 而不是像分页那样给每页一个独立的翻页变换。
   */
  scrollActive: boolean = false;
  /** 整栈的纵向平移（px，≤0 表示已经往上滚过一段）。 */
  scrollOffsetPx: number = 0;
  /** 章末页额外留白（上游 CHAPTER_END_PADDING_DP = 20dp）。 */
  scrollEndPaddingPx: number = 0;
  /** 本章最后一页的下标（章末留白只加在它身上）。 */
  scrollLastPageIndex: number = -1;
  /**
   * 单图样式（上游 `ReaderPaginationConfig.singleImageStyle`，即图片样式 SINGLE）。
   *
   * 上游 `buildPage` 用它判 `isFullViewportPage`：单图样式的**正文页**恒收口到一屏，
   * 保证一屏一页；纯图片页沿用排版游标。详见 `pageScrollExtent`。
   */
  singleImageStyle: boolean = false;
  curlActive: boolean = false;
  curlTouchX: number = 0;
  curlTouchY: number = 0;
  curlCornerY: number = 0;
  curlRevealProgress: number = 1;
  /** 折页方向：true 表示上一页（从右往左翻回来），与 ReaderTransitionDirection 同义。 */
  curlPrevious: boolean = false;
  /**
   * 页眉装饰。第 5 批只搬页脚：页眉仍是画布之外的 ArkUI 节点（搬页眉要改
   * `layout.originYpx`，会牵动滚动模式的 pageStep 坐标系，留到页脚稳定后单独做），
   * 所以这一行恒为 `visible === false`，画布里不画页眉。
   */
  headerDecoration: ReaderCanvasDecorationRow = new ReaderCanvasDecorationRow();
  /**
   * 页脚装饰。`originYpx` 由调用方按正文区底边算（`layout.bodyHeightPx`），
   * 使内容行与分隔线占掉的高度正好等于 `getReaderInfoReserve(false)` 的预留。
   */
  footerDecoration: ReaderCanvasDecorationRow = new ReaderCanvasDecorationRow();
  /**
   * 角色胶囊的正文色与次色（上游 `castColorArgb = onSurface` / `castVariantArgb = onSurfaceVariant`，
   * `ReaderCanvasSurface.kt:1916-1917`）。胶囊底板、名字、池小字、图标全部由这两个色派生。
   */
  castColorArgb: number = 0xFF1B1C22;
  castVariantArgb: number = 0xFFC5C7C6;
  /**
   * 三颗胶囊当前生效的样式（上游 `CastCapsuleStyleStore.current(type)` 已按深浅模式解析过）。
   * 画布不碰 prefs：解析在 ReaderPage 侧做，这里只按样式画。
   */
  roleCapsuleStyle: CastCapsuleStyle = CastCapsuleStyle.defaultStyle();
  placeholderCapsuleStyle: CastCapsuleStyle = CastCapsuleStyle.defaultStyle();
  bgmCapsuleStyle: CastCapsuleStyle = CastCapsuleStyle.defaultStyle();
}

// ---------------------------------------------------------------------------
// 颜色 / 字重工具
// ---------------------------------------------------------------------------

/** ARGB 数值 → common2D.Color（0..255 整数）。 */
export function readerCanvasColor(argb: number): common2D.Color {
  // 规则颜色经 colorFromCss 的 | 0 存成有符号数（#FFFF00 = -256），取 abs 会把 alpha 抹成 0；
  // 统一按无符号 32 位解释，正数与负数两种 ARGB 表示都能还原出正确的 AARRGGBB。
  const value = Math.trunc(argb) >>> 0;
  const color: common2D.Color = {
    alpha: (value >>> 24) & 0xFF,
    red: (value >>> 16) & 0xFF,
    green: (value >>> 8) & 0xFF,
    blue: value & 0xFF
  };
  return color;
}

/** 带 alpha 覆盖。 */
export function readerCanvasAlphaColor(argb: number, alpha: number): common2D.Color {
  const base = readerCanvasColor(argb);
  const color: common2D.Color = {
    alpha: Math.min(255, Math.max(0, Math.round(alpha * 255))),
    red: base.red,
    green: base.green,
    blue: base.blue
  };
  return color;
}

/** 数值字重 → text.FontWeight 枚举（枚举不是数值，必须映射）。 */
export function readerCanvasFontWeight(weight: number): text.FontWeight {
  if (weight >= 900) {
    return text.FontWeight.W900;
  }
  if (weight >= 800) {
    return text.FontWeight.W800;
  }
  if (weight >= 700) {
    return text.FontWeight.W700;
  }
  if (weight >= 600) {
    return text.FontWeight.W600;
  }
  if (weight >= 500) {
    return text.FontWeight.W500;
  }
  if (weight >= 400) {
    return text.FontWeight.W400;
  }
  if (weight >= 300) {
    return text.FontWeight.W300;
  }
  if (weight >= 200) {
    return text.FontWeight.W200;
  }
  return text.FontWeight.W100;
}

/**
 * 一个已定位的行内元素盒（px，页内绝对坐标）。
 * 版面几何在绘制时顺带产出，命中测试直接复用，避免「绘制」与「命中」两套坐标算法漂移。
 */
export class ReaderCanvasItemBox {
  item: LocalReaderLineItem | undefined = undefined;
  lineIndex: number = 0;
  itemIndex: number = 0;
  /** 元素绘制左边缘。 */
  left: number = 0;
  /** 元素绘制上边缘（文本是段落排版顶边，图片是图顶边）。 */
  top: number = 0;
  widthPx: number = 1;
  heightPx: number = 1;
  /** 该行行盒顶边，选区高亮与把手定位要用。 */
  lineTop: number = 0;
  /** 行内拉伸叠进 letterSpacing 的附加间距（px）。 */
  extraSpacingPx: number = 0;
  /**
   * 排版期已建好的段落（#1010）。
   *
   * 版面几何是绘制时顺带产出的，段落也在那时建好了；早前没挂回 box，于是
   * 背景带 / 字形 / 下划线 / 背景图四条绘制路径每帧都要重新拼一次段落 key
   * 再查 Map（一页二十行、每行一个中文长串，一帧拼四遍）。挂回来之后同一帧
   * 内直接复用，`paragraphCache` 仍保留作跨页复用的兜底。
   *
   * 只有走 `layoutPage` 的路径会填它；`drawPage` 传进来的 cachedGeometry 与
   * 占位页不重新排版，所以绘制侧必须保留回落分支。
   */
  paragraph: ReaderCanvasParagraph | undefined = undefined;
}

/** 一行在版面上的位置。 */
export class ReaderCanvasLineBox {
  line: LocalReaderLine | undefined = undefined;
  lineIndex: number = 0;
  left: number = 0;
  top: number = 0;
  heightPx: number = 1;
}

/**
 * 一条已物化成绝对坐标的直线（对齐上游 `ReaderRuleDrawCommand`，
 * `ReaderPageDecorationDrawCache.kt:58-77`）：绘制时只需要 drawLine + 现成的 paint 参数。
 */
export class ReaderCanvasRuleBox {
  left: number = 0;
  /** 线段右端绝对 x。 */
  right: number = 0;
  /** 线段 y（水平线，起止同 y）。 */
  y: number = 0;
  colorArgb: number = 0xFF000000;
  widthPx: number = 1;
  /** 空数组 = 实线；两项 = DashPathEffect(on, off)。 */
  dashIntervals: number[] = [];
}

/**
 * 一个段落级标记（对齐上游 `ReaderElement.ParagraphMarker`，`ReaderPage.kt:336-341`）：
 * - `circular = false`：引用竖线，从 (x, top) 画到 (x, bottom)，粗细 `sizePx`；
 * - `circular = true`：列表圆点，圆心 (x, top)，半径 `sizePx`
 *   （上游 `drawCircle(radius = strokeWidthPx / 2f)`，而 BULLET 的 `strokeWidthPx = sizePx * 2f`）。
 */
export class ReaderCanvasMarkerBox {
  xPx: number = 0;
  topPx: number = 0;
  /** 非圆形标记的底端 y；圆形标记与 topPx 相同。 */
  bottomPx: number = 0;
  sizePx: number = 1;
  colorArgb: number = 0xFF000000;
  circular: boolean = false;
}

/**
 * 图片绘制几何（px，页内绝对坐标），对齐上游 `ReaderImageDrawLayout`
 * （`core/model/ReaderImageDrawLayout.kt`）。
 *
 * 上游分两条路：行内图 `inlineCell`（宽恒为一个字符格、高按实际位图长宽比、可上下溢出），
 * 整图 `fitCenter`（等比内接居中）。两条路都用**实际位图**尺寸算，从不用测量期的预留值。
 */
export class ReaderCanvasImageDrawLayout {
  leftPx: number = 0;
  topPx: number = 0;
  widthPx: number = 1;
  heightPx: number = 1;
}

/**
 * 一条已合并成连续区间的下划线（对齐上游 `ReaderUnderlineRun`，
 * `core/model/ReaderUnderlineRun.kt`）。
 *
 * 上游把同一视觉行上相邻、同线型的下划线并成一条再画：不并的话波浪线每个字重新起波、
 * 虚线每段重置相位。`left`/`right` 是页内绝对 x，`top`/`bottom` 是行盒绝对 y。
 */
export class ReaderCanvasUnderlineRun {
  range: ReaderCanvasStyleRange = new ReaderCanvasStyleRange();
  left: number = 0;
  right: number = 0;
  top: number = 0;
  bottom: number = 0;
}

/**
 * 位置命中结果：章内位置 + 所在页下标 + 是否落在标题坐标空间。
 *
 * 上游 `ReaderSelectionPolicy.extend` 需要「手指在哪一页」（滚动模式可以跨到邻章首页），
 * `startWord` / `extend` 需要「命中元素是不是标题」（标题与正文是两套坐标空间）。
 * 本地原先只返回一个位置，这两件事都拿不到。
 */
export interface ReaderCanvasPositionHit {
  /** 章内位置；-1 表示没命中（手指离文字太远）。 */
  position: number;
  /** 命中的页下标（`positionHitAt` 恒为当前页）。 */
  pageIndex: number;
  /** 命中元素是否属于标题坐标空间（`LocalReaderLineItem.titleFontScale` 已设）。 */
  isTitle: boolean;
}

/** 一页的版面几何。 */
export class ReaderCanvasPageGeometry {
  pageIndex: number = -1;
  boxes: ReaderCanvasItemBox[] = [];
  lines: ReaderCanvasLineBox[] = [];
  /** 本页的直线元素（来自 `LocalReaderPage.rules`），已物化成绝对坐标。 */
  rules: ReaderCanvasRuleBox[] = [];
  /** 本页的段落级标记（引用竖线 / 列表圆点），来自 `LocalReaderLine.markers`。 */
  markers: ReaderCanvasMarkerBox[] = [];
  /**
   * 连续滚动窗口里该页顶边相对 current 页顶的偏移（px，内容坐标系）。
   * 页内 boxes/lines 始终是「页内绝对坐标」不含滚动偏移；命中测试要把
   * 内容坐标 y 先减去这个值才是该页的页内坐标。非滚动绘制恒为 0。
   */
  scrollContentTopPx: number = 0;
  /** 该页在滚动栈里占的高度（px），与 scrollContentTopPx 一起界定内容坐标区间。 */
  scrollExtentPx: number = 0;
}

interface ReaderCanvasParagraph {
  paragraph: text.Paragraph;
  heightPx: number;
}

// ---------------------------------------------------------------------------
// 渲染器：段落缓存 + 图片缓存 + 逐行绘制
// ---------------------------------------------------------------------------

export class ReaderCanvasRenderer {
  /** 最近一次绘制产出的版面几何（订阅选区命中用）。 */
  private geometry: ReaderCanvasPageGeometry = new ReaderCanvasPageGeometry();
  /**
   * 连续滚动窗口里 current + next + nextPlus 三页的版面几何（key = pageIndex）。
   * 上游 `ReaderPageWindow.selectionPages()` 就是这三页、不含 previous。
   * 只在选区激活（selectionStart >= 0）期间登记：positionAt 是手势热路径，
   * 这里复用 draw 期已经算好的 geometry，不在命中时重新 layout。
   * 批6起几何本体来自 scrollDrawGeometry，不再逐帧 layoutPage。
   */
  private scrollWindowGeometry: Map<number, ReaderCanvasPageGeometry> =
    new Map<number, ReaderCanvasPageGeometry>();
  /** 上一帧是否处于「滚动 + 选区激活」态：只在状态切换时清空 Map，避免每帧重建。 */
  private scrollWindowSelectionActive: boolean = false;
  /**
   * 批6：滚动绘制几何缓存（key = pageIndex），滚动期间一直有效，含 previous 共四页。
   * 存的是 layoutPage 产出的「页内绝对坐标」，不含滚动偏移；偏移由 canvas.translate
   * 每帧施加，所以这里的东西与帧无关。依赖偏移的 scrollContentTopPx/scrollExtentPx
   * 由 drawScroll 每帧覆盖，不参与缓存命中。
   *
   * 「不做」：上游 ScrollPageDrawData 那 8 个字段（paints、decorationDrawCache 等）
   * 本地没有对应的 draw cache 对象，硬造一层等于重写绘制管线，故只缓存几何这一项最贵的部分。
   */
  private scrollDrawGeometry: Map<number, ReaderCanvasPageGeometry> =
    new Map<number, ReaderCanvasPageGeometry>();
  /**
   * 绘制几何缓存的失效键：排版参数 + 视口尺寸（窗口页引用的变化由 scrollDrawPages 单独判）。
   * 帧相关的 scrollOffsetPx 绝不进键，否则滚动时每帧重建，缓存失去意义。
   */
  private scrollGeometryKey: string = '';
  /** 上次缓存几何时窗口里的四页引用；任一页对象变了（换章/重排/翻页）就失效。 */
  private scrollDrawPages: (LocalReaderPage | undefined)[] = [];
  private paragraphCache: Map<string, ReaderCanvasParagraph> = new Map<string, ReaderCanvasParagraph>();
  /** 页眉页脚文字单独缓存：带省略号、按槽宽排版，与正文段落的排版口径不同，不能共用一把 key。 */
  private decorationParagraphCache: Map<string, ReaderCanvasParagraph> =
    new Map<string, ReaderCanvasParagraph>();
  private imageCache: Map<string, image.PixelMap> = new Map<string, image.PixelMap>();
  /**
   * 角色胶囊头像的位图缓存（上游 `CastAvatarCache`，6MB LruCache，绘制期同步读、未命中画首字符）。
   * 本地按条数收口：头像都是 512×512 的 JPEG 落盘件，64 条足够覆盖一本书的角色表。
   */
  private avatarCache: Map<string, image.PixelMap> = new Map<string, image.PixelMap>();
  private avatarLoading: Set<string> = new Set<string>();
  private imageLoading: Set<string> = new Set<string>();
  /** 文字背景图（气泡图）缓存：与正文图片分开，`.9.png` 必须按原尺寸解，否则引导边被降采样吃掉。 */
  private bgImageCache: Map<string, image.PixelMap> = new Map<string, image.PixelMap>();
  /** 每张气泡图占的字节数，用于按字节淘汰。 */
  private bgImageBytes: Map<string, number> = new Map<string, number>();
  private bgImageLoading: Set<string> = new Set<string>();
  /** 页位图快照池（对齐上游 `PageSnapshotBitmapPool`）。 */
  private pageSnapshots: ReaderPageSnapshotPool = new ReaderPageSnapshotPool();
  /** 快照池当前对应的排版签名；排版一变就整池作废，避免命中过期位图。 */
  private snapshotLayoutSignature: string = '';
  /** 折页五条路径与镜像矩阵，逐帧复用（Path.rewind 清形不换对象）。 */
  private curlPaths: ReaderCurlRenderPaths = new ReaderCurlRenderPaths();

  /** 量装饰文字用的排版宽度：足够大即可，装饰文字是单行不换行。 */
  private static readonly MEASURE_WIDTH_PX: number = 100000;
  private static readonly PARAGRAPH_CACHE_LIMIT: number = 1024;
  private static readonly IMAGE_CACHE_LIMIT: number = 32;
  /**
   * 单张图解码宽度上限（px）。
   * 绘制侧 drawImageBox 会把图拉伸到行盒，解出远超行盒的位图是纯浪费：
   * 3000px 宽的插图画在 300px 行盒里，内存差 100 倍。
   * 取 1600 的理由：1280 宽的模拟器上，整宽图（含左右边距）约 1200px；
   * 1600 留出约 1.3 倍余量，既不缩常见图，又能挡住手机拍摄级的超大图。
   */
  private static readonly IMAGE_DECODE_MAX_WIDTH: number = 1600;
  /** 头像缓存条数上限（上游 CastAvatarCache 按 6MB 收口，本地头像固定 512²，按条数等价收口）。 */
  private static readonly AVATAR_CACHE_LIMIT: number = 64;
  /** 头像解码边长：胶囊里最大也就一个行高（字号 × 1.35），128px 足够且省内存。 */
  private static readonly AVATAR_DECODE_SIDE: number = 128;
  /**
   * 气泡图缓存字节上限（上游 ReaderTextBackgroundLoader.kt:26-30 用 maxOf(16MB, maxMemory/8)）。
   * 按字节而不是按条数：九宫格 .9.png 必须原尺寸解，单张可达几十 MB，
   * 上游注释明确说按条数会让 18MB 的大图一进就被挤出去。
   */
  private static readonly BG_IMAGE_CACHE_BYTES_LIMIT: number = 16 * 1024 * 1024;
  /**
   * 页快照位图的单边上限（px）。
   *
   * 1280×2832 的一张 RGBA 全屏位图约 14.5MB，池子 3 张约 43MB——这是上游也接受的代价
   * （它同样是三张全屏位图）。但平板横屏 2560×1600 会翻到 65MB/张，三张近 200MB，
   * 所以超过 2048 的单边直接不缓存，退回逐帧重画。
   */
  private static readonly SNAPSHOT_BUDGET_BYTES: number = 64 * 1024 * 1024;
  /**
   * 图片缓存的「代」号，对应上游 ReaderImageCachePolicy.withGeneration
   * （ReaderImageCachePolicy.kt:11-12）与 ReadBookController.readerImageGenerations。
   *
   * 为什么需要它：重复导入同一本书时 EpubRepository.importFromUri 先
   * `clearAssets(context, bookId)` 删掉 epub-assets/<bookId>，再从 0 重写
   * `<bookId>/0.img`（EpubRepository.ets:183 / :935）——**路径不变、内容全换**。
   * 而缓存 key 里的 source 就是这条路径，尺寸也没变，光加尺寸维度挡不住旧图。
   * 换代之后旧 key 全部不再命中，不必逐个 delete。
   */
  private static imageCacheGeneration: number = 0;

  /**
   * 页位图快照能力的探针标记：只在首帧跑一次。
   *
   * 上游靠 `GraphicsLayer.toImageBitmap()` 把已渲染的整页抓成位图（`ReaderCanvasSurface.kt:2360-2385`），
   * 本地没有 GraphicsLayer，只能「离屏再画一遍到 PixelMap」——成本结构相同（都是一次整页渲染），
   * 收益也相同（之后每帧只 blit）。这个探针先确认 `image.createPixelMapSync` + `drawing.Canvas(pixelMap)`
   * 在本机真能组合工作，跑不通就整条通道不用。
   */
  private static snapshotProbeDone: boolean = false;
  /** 探针结果：true 表示本机支持离屏 PixelMap 快照。 */
  private static snapshotSupported: boolean = false;

  /**
   * 图片缓存 key = `source|宽x高|generation=N`。
   * 前两段照上游 ReaderImageCachePolicy.key（ReaderImageCachePolicy.kt:5-6），
   * 第三段照 withGeneration（:11-12）。
   *
   * 为什么要尺寸维度：同一张图在两种显示尺寸下必须是两条缓存，各自按目标尺寸解码。
   * 只按 source 做 key 会逼所有尺寸共用一份解码结果——小图白占大图的内存，
   * 大图在小位置又糊。尺寸取整到 px，避免亚像素抖动造出无数条缓存。
   */
  private static imageCacheKey(source: string, widthPx: number, heightPx: number): string {
    const width = Math.max(1, Math.round(widthPx));
    const height = Math.max(1, Math.round(heightPx));
    return `${source}|${width}x${height}|generation=${ReaderCanvasRenderer.imageCacheGeneration}`;
  }

  /**
   * 探针：确认「离屏 PixelMap + drawing.Canvas」这条快照通道在本机可用。
   *
   * 只验三件事：① 能建空 PixelMap；② 能把它当 drawing.Canvas 的绘制目标；③ 能把这张
   * PixelMap 用 `drawImage` 贴到另一张画布上（快照复用的最后一步）。任一环节抛错就整条
   * 通道不用，绘制退回逐帧重画（当前行为）。
   */
  private static probeSnapshotSupport(): void {
    if (ReaderCanvasRenderer.snapshotProbeDone) {
      return;
    }
    ReaderCanvasRenderer.snapshotProbeDone = true;
    try {
      const size: image.Size = { width: 64, height: 64 };
      const source = image.createPixelMapSync({
        size: size,
        pixelFormat: image.PixelMapFormat.RGBA_8888,
        editable: true
      });
      const sourceCanvas = new drawing.Canvas(source);
      const brush = new drawing.Brush();
      brush.setColor(0xFFFF0000);
      sourceCanvas.attachBrush(brush);
      sourceCanvas.drawRect(0, 0, 64, 64);
      sourceCanvas.detachBrush();
      const target = image.createPixelMapSync({
        size: size,
        pixelFormat: image.PixelMapFormat.RGBA_8888,
        editable: true
      });
      const targetCanvas = new drawing.Canvas(target);
      targetCanvas.drawImage(source, 0, 0);
      const info = source.getImageInfoSync();
      ReaderCanvasRenderer.snapshotSupported = true;
      console.info(`[SNAPSHOT-PROBE] ok ${info.size.width}x${info.size.height}`);
      source.release();
      target.release();
    } catch (error) {
      ReaderCanvasRenderer.snapshotSupported = false;
      console.error(`[SNAPSHOT-PROBE] fail ${error}`);
    }
  }

  /** 换掉所有已有缓存（上游 readerImageGenerations 的换代语义）。 */
  private static bumpImageGeneration(): void {
    ReaderCanvasRenderer.imageCacheGeneration++;
  }

  /**
   * 让所有已缓存的图片失效。
   *
   * 用在「重导入同一本书」这种时机：渲染器是 ReaderPage 的实例成员，Index 拿不到实例，
   * 但换代只要动静态计数器就够了——旧 key 从此不再命中，下次进阅读页一定重新解码。
   * 旧 PixelMap 不会立刻释放，由阅读页的 clear() 或 FIFO 淘汰（IMAGE_CACHE_LIMIT）
   * 回收；条数有上限，不会无限涨。
   */
  static invalidateImageCache(): void {
    ReaderCanvasRenderer.bumpImageGeneration();
  }

  /**
   * 按 source 前缀清掉这张图的所有尺寸缓存（上游 belongsToSource，ReaderImageCachePolicy.kt:8-9）。
   * 换代已经能让旧 key 失效，但旧 PixelMap 还挂在 Map 里占内存，
   * 重导入这种「同一 source 内容全换」的时机要连内存一起放掉。
   */
  releaseImageSource(source: string): void {
    const prefix = `${source}|`;
    for (const key of Array.from(this.imageCache.keys())) {
      if (!key.startsWith(prefix)) {
        continue;
      }
      this.imageCache.get(key)?.release();
      this.imageCache.delete(key);
    }
  }

  /**
   * 预取：把窗口里四页用到的图片全部解进 LRU。
   * 上游注释：翻页前先把 LRU 解好，绘制期直读必然命中，新页就不会出现
   * 「有字无气泡」的那一两帧（翻页闪一下）。
   */
  async prefetch(window: ReaderCanvasWindow, request: ReaderCanvasDrawRequest): Promise<void> {
    // 解码尺寸要按「图实际铺多大」算，而那个尺寸只在版面几何里才有（layoutPage 产出的
    // box.widthPx / box.heightPx）。所以预取改成先过一遍 layoutPage、再扫 geometry.boxes，
    // 不能像早前那样只扫 page.lines 里的 item——那里没有尺寸，只能猜一个上限。
    for (const entry of window.all()) {
      const geometry = this.layoutPage(entry.page, entry.pageIndex, request);
      for (const box of geometry.boxes) {
        const item = box.item;
        if (item === undefined || item.kind !== 'image') {
          continue;
        }
        const key = ReaderCanvasRenderer.imageCacheKey(item.value, box.widthPx, box.heightPx);
        if (this.imageCache.has(key) || this.imageLoading.has(key)) {
          continue;
        }
        await this.loadImage(item.value, box.widthPx, box.heightPx);
      }
    }
  }

  private async loadImage(source: string, targetWidthPx: number, targetHeightPx: number): Promise<void> {
    const key = ReaderCanvasRenderer.imageCacheKey(source, targetWidthPx, targetHeightPx);
    this.imageLoading.add(key);
    try {
      const imageSource = image.createImageSource(source);
      const info = await imageSource.getImageInfo();
      // 原图按像素算（info.size 就是像素），目标宽取「版面给的显示宽度」并受解码上限收口：
      // 上游同样把 bounds.width 传给 decodeBitmap，再由 calculateInSampleSize
      // （BitmapUtils.kt:65-80）按 outWidth / width 降采样。
      const naturalWidth = Math.max(1, Math.round(info.size.width));
      const naturalHeight = Math.max(1, Math.round(info.size.height));
      const wanted = targetWidthPx > 0
        ? Math.round(targetWidthPx)
        : ReaderCanvasRenderer.IMAGE_DECODE_MAX_WIDTH;
      const capWidth = Math.min(ReaderCanvasRenderer.IMAGE_DECODE_MAX_WIDTH, Math.max(1, wanted));
      // 图本身比目标还小就按原尺寸解（不放大，放大只会糊且白占内存）。
      const scale = naturalWidth > capWidth ? capWidth / naturalWidth : 1;
      const desiredWidth = Math.max(1, Math.round(naturalWidth * scale));
      const desiredHeight = Math.max(1, Math.round(naturalHeight * scale));
      console.info(`[ReaderCanvas] 图片解码 ${source} 目标 ${capWidth}px → desiredSize ${desiredWidth}x${desiredHeight}`);
      const pixelMap = await imageSource.createPixelMap({
        desiredSize: { width: desiredWidth, height: desiredHeight }
      });
      this.imageCache.set(key, pixelMap);
      imageSource.release();
    } catch (error) {
      // 解不开的图留着当占位，不影响正文绘制
      console.warn(`[ReaderCanvas] 图片预取失败: ${error}`);
    } finally {
      this.imageLoading.delete(key);
    }
    if (this.imageCache.size > ReaderCanvasRenderer.IMAGE_CACHE_LIMIT) {
      // 超出上限就丢最早进来的那张（Map 保持插入顺序）
      let firstKey: string = '';
      for (const key of this.imageCache.keys()) {
        firstKey = key;
        break;
      }
      if (firstKey.length > 0) {
        const dropped = this.imageCache.get(firstKey);
        this.imageCache.delete(firstKey);
        dropped?.release();
      }
    }
  }

  /**
   * 预取文字背景图：规则里的 bgImage 源，`.9.png` 按原尺寸解，其余按 density 降采样。
   * 上游在排版期就预热（LegacyReaderStyleRangeMapper 遍历 runs 逐个 load），
   * 否则气泡会晚一两帧才出现。
   */
  async prefetchBackgrounds(sources: string[]): Promise<void> {
    for (const source of sources) {
      if (source.length === 0) {
        continue;
      }
      if (this.bgImageCache.has(source) || this.bgImageLoading.has(source)) {
        continue;
      }
      await this.loadBackgroundImage(source);
    }
  }

  private static pixelMapBytes(pixelMap: image.PixelMap): number {
    try {
      return pixelMap.getPixelBytesNumber();
    } catch (error) {
      // 已 release 或非可读格式时退回 0，让淘汰逻辑按条数兜底
      return 0;
    }
  }

  private async loadBackgroundImage(source: string): Promise<void> {
    this.bgImageLoading.add(source);
    try {
      const imageSource = image.createImageSource(source);
      const info = await imageSource.getImageInfo();
      const isNinePatch = isNinePatchSource(source);
      const density = info.density > 0 ? info.density / 160 : 1;
      // 九宫格引导边只有 1px，降采样会吃掉切线，必须原尺寸解出
      const pixelMap = await imageSource.createPixelMap(isNinePatch
        ? { editable: false }
        : {
          desiredSize: {
            width: Math.max(1, Math.round(info.size.width / density)),
            height: Math.max(1, Math.round(info.size.height / density))
          }
        });
      this.bgImageCache.set(source, pixelMap);
      this.bgImageBytes.set(source, ReaderCanvasRenderer.pixelMapBytes(pixelMap));
      imageSource.release();
    } catch (error) {
      console.warn(`[ReaderCanvas] 文字背景图预取失败: ${error}`);
    } finally {
      this.bgImageLoading.delete(source);
    }
    // 按字节淘汰（上游 ReaderTextBackgroundLoader.kt:26-30）。
    // 原实现按条数（16 条），九宫格大图一进就把小图挤光，滚动时小图反复重解。
    let totalBytes: number = 0;
    for (const bytes of this.bgImageBytes.values()) {
      totalBytes += bytes;
    }
    while (totalBytes > ReaderCanvasRenderer.BG_IMAGE_CACHE_BYTES_LIMIT && this.bgImageCache.size > 1) {
      let firstKey: string = '';
      for (const key of this.bgImageCache.keys()) {
        firstKey = key;
        break;
      }
      if (firstKey.length === 0) {
        break;
      }
      const dropped = this.bgImageCache.get(firstKey);
      const droppedBytes: number = this.bgImageBytes.get(firstKey) ?? 0;
      this.bgImageCache.delete(firstKey);
      this.bgImageBytes.delete(firstKey);
      totalBytes -= droppedBytes;
      dropped?.release();
    }
  }

  clear(): void {
    this.paragraphCache.clear();
    for (const pixelMap of this.imageCache.values()) {
      pixelMap.release();
    }
    this.imageCache.clear();
    this.imageLoading.clear();
    for (const pixelMap of this.bgImageCache.values()) {
      pixelMap.release();
    }
    this.bgImageCache.clear();
    this.bgImageBytes.clear();
    this.bgImageLoading.clear();
    // 换代：即便有 PixelMap 没被 release（比如某个 key 在遍历后又被塞进来），
    // 旧 key 也不会再命中，下一帧一定重新解码。
    ReaderCanvasRenderer.bumpImageGeneration();
  }

  /** 只清段落缓存（字体、字号、颜色、对齐等样式变更时调用）。 */
  clearParagraphs(): void {
    this.paragraphCache.clear();
    // 页眉页脚文字也按字号/字体族缓存，样式一变同样要失效，否则会继续用旧字形画。
    this.decorationParagraphCache.clear();
  }

  /**
   * 绘制一帧。z 序照上游 ReaderCanvasSurface.kt:1636-1650：
   * currentOnTop → 先 next、再 current、再 previous；否则 previous、current、next。
   */
  draw(canvas: drawing.Canvas, request: ReaderCanvasDrawRequest): void {
    ReaderCanvasRenderer.probeSnapshotSupport();
    const window = request.window;
    const transforms = request.transforms;

    // 先铺一层不透明底色，再判断有没有当前页。
    // 「没有当前页」在上游是 `pages.current ?: return`（直接不绘制，不换排版兜底），
    // 但底色必须照铺：Canvas 是透明的，不铺就会露出下层的自定义背景图，
    // 于是「还没排好」的那一两帧会闪一下背景——这属于我们要避免的空帧。
    const brush = new drawing.Brush();
    brush.setColor(readerCanvasColor(request.pageBackgroundArgb));
    canvas.attachBrush(brush);
    canvas.drawRect(0, 0, request.layout.viewportWidthPx, request.layout.viewportHeightPx);
    canvas.detachBrush();
    if (window.current === undefined) {
      // 没有当前页就不画正文，绝不回落到「整章连续滚动」那套排版
      // 页眉页脚与正文无关，空帧也要照常画，否则底部会闪一下空白。
      this.drawPageDecoration(canvas, request);
      return;
    }
    // 仿真折页走独立合成路径（上游 SimulationPageStack）：
    // 底下是翻起的那一页的整页、上层按曲线裁剪出折页与背面。
    // 覆盖整页自绘，不能用任何 slot 平移近似。
    if (request.curlActive) {
      this.drawCurl(canvas, request);
      this.drawPageDecoration(canvas, request);
      return;
    }
    // 连续滚动：四页按 extent 首尾堆叠、整栈平移（上游 ScrollPageStack）
    if (request.scrollActive) {
      this.drawScroll(canvas, request);
      this.drawPageDecoration(canvas, request);
      return;
    }
    // z 序严格照上游 ReaderCanvasSurface.kt:1643-1663：
    //   currentOnTop && drawsNext → next
    //   → current
    //   → drawsPrevious → previous
    //   → !currentOnTop && drawsNext → next
    // 不能简单地「按方向前后颠倒」：PREVIOUS 时 currentOnTop=false，
    // previous 必须画在 current 之上（它才是滑进来的那一页）。
    if (transforms.currentOnTop && transforms.drawsNext) {
      this.drawSlot(canvas, window.next, transforms.next, request, false, false);
    }
    this.drawSlot(canvas, window.current, transforms.current, request, true, true);
    if (transforms.drawsPrevious) {
      this.drawSlot(canvas, window.previous, transforms.previous, request, false, false);
    }
    if (!transforms.currentOnTop && transforms.drawsNext) {
      this.drawSlot(canvas, window.next, transforms.next, request, false, false);
    }
    // 覆盖转场尾部阴影画在四页之后：它就是「移动页盖在静止页上」的那道投影。
    if (request.coverShadowEdgePx >= 0) {
      this.drawCoverShadow(canvas, request);
    }
    // 自动翻页：下一页从顶部揭开，揭示线下沿一条 1px 指示线。
    if (request.autoRevealPx > 0) {
      this.drawAutoPageReveal(canvas, request);
    }
    // 装饰统一在正文之后画：折页/滚动分支各自 return，画在它们内部会丢；
    // 固定在视口而不随翻页/滚动平移，是本批的取舍（见证据包）。
    this.drawPageDecoration(canvas, request);

  }

  /**
   * 页眉页脚装饰：正文槽画完之后统一画一次，固定在视口。
   *
   * 折页/滚动两条分支在 draw() 里各自 return，装饰不能画进它们内部（会被丢），
   * 所以四个出口都在 draw() 里、正文绘制之后调本方法。装饰不随翻页/滚动平移，
   * 是本批的取舍（上游折页/滚动下装饰也固定在视口，见证据包）。
   */
  private drawPageDecoration(canvas: drawing.Canvas, request: ReaderCanvasDrawRequest): void {
    this.drawDecorationRow(canvas, request, request.headerDecoration);
    this.drawDecorationRow(canvas, request, request.footerDecoration);
  }

  /**
   * 画一行装饰：三个槽位按上游 drawTipRow 的 barrier 规则分配宽度，
   * 再逐槽画文字或图形，最后在内容行下方补分隔线。
   *
   * 纵向构成复刻 ArkUI 版 ReaderInfoRow：paddingTop + 内容行 18vp + 分隔线（可选）
   * + paddingBottom；整行高与 getReaderInfoReserve() 的预留逐项相等，
   * 否则分页按 A 排、画布按 B 画，开书时会二次重排（第 3 批的抖动）。
   */
  private drawDecorationRow(canvas: drawing.Canvas, request: ReaderCanvasDrawRequest,
    row: ReaderCanvasDecorationRow): void {
    if (!row.visible) {
      return;
    }
    const width = request.layout.viewportWidthPx;
    const leftEdge = row.paddingLeftPx;
    const rightEdge = Math.max(leftEdge, width - row.paddingRightPx);
    const contentTop = row.originYpx + row.paddingTopPx;
    const fullWidth = Math.max(1, rightEdge - leftEdge);

    // 先按整行可用宽给每个槽排版一次，拿到自然宽（上游用 measureText 干这件事）。
    const paragraphs: Array<ReaderCanvasParagraph | undefined> = [];
    const naturalWidths: number[] = [];
    for (let i = 0; i < row.tips.length; i++) {
      const tip = row.tips[i];
      if (tip.visual !== 0) {
        paragraphs.push(undefined);
        naturalWidths.push(this.decorationGraphicWidth(request, row, tip));
      } else {
        const built = this.getDecorationParagraph(tip.text, row, fullWidth);
        paragraphs.push(built);
        naturalWidths.push(built !== undefined ? built.paragraph.getLongestLine() : 0);
      }
    }

    // 中/右槽起点挤出的左边界：上游 drawTipRow 的 barrierStart，只有 START 槽受它限制。
    let barrierStart = rightEdge;
    for (let i = 0; i < row.tips.length; i++) {
      const tip = row.tips[i];
      if (tip.alignment === 1) {
        barrierStart = Math.min(barrierStart, width / 2 - naturalWidths[i] / 2);
      } else if (tip.alignment === 2) {
        barrierStart = Math.min(barrierStart, rightEdge - naturalWidths[i]);
      }
    }
    barrierStart = Math.max(leftEdge, barrierStart);

    for (let i = 0; i < row.tips.length; i++) {
      const tip = row.tips[i];
      const available = tip.alignment === 0
        ? Math.max(0, barrierStart - leftEdge)
        : Math.max(0, rightEdge - leftEdge);
      let x = leftEdge;
      if (tip.alignment === 1) {
        x = width / 2 - naturalWidths[i] / 2;
      } else if (tip.alignment === 2) {
        x = rightEdge - naturalWidths[i];
      }
      if (tip.visual !== 0) {
        this.drawDecorationGraphic(canvas, request, row, tip, x, contentTop, available);
      } else {
        let paragraph = paragraphs[i];
        // START 槽被中/右槽挤窄时按真实可用宽重排一次，让省略号落在正确位置。
        if (tip.alignment === 0 && naturalWidths[i] > available + 0.5) {
          paragraph = this.getDecorationParagraph(tip.text, row, available);
        }
        if (paragraph !== undefined) {
          const textTop = contentTop + Math.max(0, (row.lineHeightPx - paragraph.heightPx) / 2);
          canvas.save();
          paragraph.paragraph.paint(canvas, x, textTop);
          canvas.restore();
        }
      }
    }
    this.drawDecorationDivider(canvas, request, row, contentTop + row.lineHeightPx);
  }

  /**
   * 电池外框矢量：上游 res/drawable/ic_battery.xml 的 pathData（viewport 960×960），逐字搬运。
   * 上游是 24dp 的 VectorDrawable，靠 setBounds + centerCrop 放大到 28×12dp 并垂直裁掉两侧各 8dp。
   */
  private static readonly BATTERY_PATH_DATA: string =
    'M175.38,680Q135.64,680 107.82,652.18Q80,624.36 80,584.62L80,375.38Q80,335.64 107.82,307.82' +
    'Q135.64,280 175.38,280L700,280Q739.74,280 767.56,307.82Q795.38,335.64 795.38,375.38L795.38,584.62' +
    'Q795.38,624.36 767.56,652.18Q739.74,680 700,680L175.38,680ZM175.38,640L700,640Q723.54,640 739.46,624.08' +
    'Q755.38,608.15 755.38,584.62L755.38,375.38Q755.38,351.85 739.46,335.92Q723.54,320 700,320L175.38,320' +
    'Q151.85,320 135.92,335.92Q120,351.85 120,375.38L120,584.62Q120,608.15 135.92,624.08Q151.85,640 175.38,640' +
    'ZM835.38,564.62L835.38,396.15L847.69,396.15Q861.42,396.15 870.71,405.44Q880,414.73 880,428.46L880,532.31' +
    'Q880,546.04 870.71,555.33Q861.42,564.62 847.69,564.62L835.38,564.62Z';

  /** 解析后的电池外框路径（惰性解析；ReaderSvgPath 内部还有一层 LRU，这里只挡重复解析开销）。 */
  private static batteryOutlinePath: drawing.Path | undefined = undefined;

  /** 上游 font/number.ttf 的 Typeface（CLASSIC 形态专用字体），惰性加载，失败则不换字体。 */
  private static batteryClassicTypeface: drawing.Typeface | undefined = undefined;
  private static batteryClassicTypefaceLoaded: boolean = false;

  /** 图形型槽位的自然宽：逐项复刻上游 visualTipWidthPx（unit = vp、gap = 4vp、batteryWidth = 28vp）。 */
  private decorationGraphicWidth(request: ReaderCanvasDrawRequest, row: ReaderCanvasDecorationRow,
    tip: ReaderCanvasDecorationTip): number {
    const vp = Math.max(0.0001, request.layout.vpScale);
    const gap = 4 * vp;
    const batteryWidth = 28 * vp;
    const percent = Math.max(0, Math.min(100, tip.batteryPercent));
    const numberWidth = this.measureDecorationText(percent.toString(), row);
    const textWidth = this.measureDecorationText(tip.text, row);
    if (tip.visual === 3) {
      // BATTERY_OUTER：外框 + 2vp 间隙 + 框外数字
      return batteryWidth + 2 * vp + numberWidth;
    }
    if (tip.visual === 8 || tip.visual === 13) {
      // BATTERY_INNER：可选文字 + 4vp 间隙 + 外框
      return (tip.text.length > 0 ? textWidth + gap : 0) + batteryWidth;
    }
    if (tip.visual === 14) {
      // BATTERY_ICON：只有外框
      return batteryWidth;
    }
    if (tip.visual === 15 || tip.visual === 16) {
      // BATTERY_CLASSIC：可选文字 + 4vp 间隙 + 数字 + 10vp（数字外框与电极）
      return (tip.text.length > 0 ? textWidth + gap : 0) + numberWidth + 10 * vp;
    }
    if (tip.visual === 12 || tip.visual === 17) {
      // ARROW：12vp 箭头 + 8vp 间隙 + 文字
      return 12 * vp + 8 * vp + textWidth;
    }
    return textWidth;
  }

  /** 用装饰文字那套字号量宽（上游用 Paint.measureText，本地走已排版的 Paragraph 取最长行）。 */
  private measureDecorationText(value: string, row: ReaderCanvasDecorationRow): number {
    if (value.length === 0) {
      return 0;
    }
    const built = this.getDecorationParagraph(value, row, ReaderCanvasRenderer.MEASURE_WIDTH_PX);
    return built !== undefined ? built.paragraph.getLongestLine() : 0;
  }

  /** 指定 Typeface 时按该字体量宽（CLASSIC 的 number.ttf 与正文度量不同）。 */
  private measureDecorationTextWithTypeface(value: string, row: ReaderCanvasDecorationRow,
    typeface: drawing.Typeface | undefined): number {
    if (value.length === 0) {
      return 0;
    }
    if (typeface === undefined) {
      return this.measureDecorationText(value, row);
    }
    const font = new drawing.Font();
    font.setSize(Math.max(1, row.fontSizePx));
    font.setTypeface(typeface);
    return font.measureText(value, drawing.TextEncoding.TEXT_ENCODING_UTF16);
  }

  /** 装饰行的字体度量（上游用 paint.fontMetrics）。 */
  private decorationFontMetrics(row: ReaderCanvasDecorationRow): drawing.FontMetrics {
    const font = new drawing.Font();
    font.setSize(Math.max(1, row.fontSizePx));
    return font.getMetrics();
  }

  /**
   * 文字基线：上游 headerBaseline = paddingTop − fontTop、footerBaseline = height − paddingBottom − fontBottom，
   * 两者都等价于「让文字行在 contentTop..contentTop+lineHeightPx 内垂直居中」。
   */
  private decorationBaseline(row: ReaderCanvasDecorationRow, contentTop: number): number {
    const metrics = this.decorationFontMetrics(row);
    const lineHeight = Math.max(1, row.lineHeightPx);
    const textHeight = metrics.descent - metrics.ascent;
    return contentTop + Math.max(0, (lineHeight - textHeight) / 2) - metrics.ascent;
  }

  /** 惰性取电池外框路径。 */
  private batteryPath(): drawing.Path | undefined {
    if (ReaderCanvasRenderer.batteryOutlinePath === undefined) {
      ReaderCanvasRenderer.batteryOutlinePath =
        ReaderSvgPath.parse(ReaderCanvasRenderer.BATTERY_PATH_DATA);
    }
    return ReaderCanvasRenderer.batteryOutlinePath;
  }

  /** 惰性取 number.ttf 的 Typeface（上游 batteryClassicTypeface）。 */
  private numberTypeface(): drawing.Typeface | undefined {
    if (!ReaderCanvasRenderer.batteryClassicTypefaceLoaded) {
      ReaderCanvasRenderer.batteryClassicTypefaceLoaded = true;
      try {
        ReaderCanvasRenderer.batteryClassicTypeface =
          drawing.Typeface.makeFromRawFile($rawfile('font/number.ttf'));
      } catch (error) {
        ReaderCanvasRenderer.batteryClassicTypeface = undefined;
      }
    }
    return ReaderCanvasRenderer.batteryClassicTypeface;
  }

  /** 画一段装饰文字：给了 Typeface 就用 TextBlob 按基线画（CLASSIC 专用字体），否则走已排版 Paragraph。 */
  private drawDecorationText(canvas: drawing.Canvas, row: ReaderCanvasDecorationRow, value: string,
    left: number, baseline: number, typeface: drawing.Typeface | undefined): void {
    if (value.length === 0) {
      return;
    }
    if (typeface !== undefined) {
      const font = new drawing.Font();
      font.setSize(Math.max(1, row.fontSizePx));
      font.setTypeface(typeface);
      const blob = drawing.TextBlob.makeFromString(value, font,
        drawing.TextEncoding.TEXT_ENCODING_UTF16);
      const brush = new drawing.Brush();
      brush.setColor(readerCanvasColor(row.colorArgb));
      canvas.attachBrush(brush);
      canvas.drawTextBlob(blob, left, baseline);
      canvas.detachBrush();
      return;
    }
    const metrics = this.decorationFontMetrics(row);
    const built = this.getDecorationParagraph(value, row, ReaderCanvasRenderer.MEASURE_WIDTH_PX);
    if (built === undefined) {
      return;
    }
    canvas.save();
    built.paragraph.paint(canvas, left, baseline + metrics.ascent);
    canvas.restore();
  }

  /**
   * 电池图形：逐项复刻上游 drawBatteryGlyph。
   * 外框走 ic_battery 矢量（28×12dp、centerCrop 裁掉上下各 8vp），电量填充 17vp×百分比，
   * INNER 形态把数字画在框内（8vp、居中、伪粗），外框与数字统一 alpha 194/255。
   */
  private drawBatteryGlyph(canvas: drawing.Canvas, row: ReaderCanvasDecorationRow, left: number,
    baseline: number, vp: number, metrics: drawing.FontMetrics, batteryPercent: number,
    drawNumberInside: boolean, fillInner: boolean): void {
    const tint = readerCanvasColor(row.colorArgb);
    const faded: common2D.Color = { alpha: 194, red: tint.red, green: tint.green, blue: tint.blue };
    const iconTop = baseline + (metrics.ascent + metrics.descent) / 2 - 6 * vp;
    const outline = this.batteryPath();
    if (outline !== undefined) {
      // viewport 960 → 28vp 等比缩放，再按上游 setBounds(iconTop − 8vp .. iconTop + 20vp) 的裁切窗口定位。
      const scale = (28 * vp) / 960;
      canvas.save();
      canvas.translate(left, iconTop - 8 * vp);
      canvas.scale(scale, scale);
      const brush = new drawing.Brush();
      brush.setColor(faded);
      canvas.attachBrush(brush);
      canvas.drawPath(outline);
      canvas.detachBrush();
      canvas.restore();
    }
    const percent = Math.max(0, Math.min(100, batteryPercent));
    const innerWidth = 17 * vp * percent / 100;
    if (fillInner && innerWidth > 0) {
      const fillRect: common2D.Rect = {
        left: left + 4.2 * vp, top: iconTop + 2 * vp,
        right: left + 4.2 * vp + innerWidth, bottom: iconTop + 10 * vp
      };
      const fill = new drawing.Brush();
      fill.setColor(faded);
      canvas.attachBrush(fill);
      canvas.drawRoundRect(new drawing.RoundRect(fillRect, vp, vp));
      canvas.detachBrush();
    }
    if (drawNumberInside) {
      const number = percent.toString();
      const numberFont = new drawing.Font();
      numberFont.setSize(8 * vp);
      numberFont.enableEmbolden(true);
      const numberMetrics = numberFont.getMetrics();
      const centerY = iconTop + 6 * vp - (numberMetrics.ascent + numberMetrics.descent) / 2;
      const numberWidth = numberFont.measureText(number, drawing.TextEncoding.TEXT_ENCODING_UTF16);
      const blob = drawing.TextBlob.makeFromString(number, numberFont,
        drawing.TextEncoding.TEXT_ENCODING_UTF16);
      const brush = new drawing.Brush();
      brush.setColor(faded);
      canvas.attachBrush(brush);
      canvas.drawTextBlob(blob, left + 12.8 * vp - numberWidth / 2, centerY);
      canvas.detachBrush();
    }
  }

  /**
   * 画图形型槽位：按上游 drawVisualTip 的六个 visual 分支分派。
   * 本地 tip 编号与上游 ReaderTipVisual 的对应：3 → OUTER、8/13 → INNER、14 → ICON、
   * 15/16 → CLASSIC、12/17 → ARROW（见 ReadTipType.kt 与 LegacyReaderPageDecorationFactory.kt）。
   */
  private drawDecorationGraphic(canvas: drawing.Canvas, request: ReaderCanvasDrawRequest,
    row: ReaderCanvasDecorationRow, tip: ReaderCanvasDecorationTip,
    left: number, contentTop: number, available: number): void {
    const vp = Math.max(0.0001, request.layout.vpScale);
    const tint = readerCanvasColor(row.colorArgb);
    const metrics = this.decorationFontMetrics(row);
    const baseline = this.decorationBaseline(row, contentTop);
    const gap = 4 * vp;
    const batteryWidth = 28 * vp;
    const percent = Math.max(0, Math.min(100, tip.batteryPercent));
    const number = percent.toString();
    const textWidth = this.measureDecorationText(tip.text, row);
    if (tip.visual === 3) {
      // BATTERY_OUTER：外框（填内）+ 框外数字
      this.drawBatteryGlyph(canvas, row, left, baseline, vp, metrics, percent, false, true);
      this.drawDecorationText(canvas, row, number, left + batteryWidth + 2 * vp, baseline, undefined);
      return;
    }
    if (tip.visual === 8 || tip.visual === 13) {
      // BATTERY_INNER：可选文字在前，外框（只留框与框内数字）在后
      let batteryLeft = left;
      if (tip.text.length > 0) {
        this.drawDecorationText(canvas, row, tip.text, left, baseline, undefined);
        batteryLeft = left + textWidth + gap;
      }
      this.drawBatteryGlyph(canvas, row, batteryLeft, baseline, vp, metrics, percent, true, false);
      return;
    }
    if (tip.visual === 14) {
      // BATTERY_ICON：只有外框（填内），不带数字
      this.drawBatteryGlyph(canvas, row, left, baseline, vp, metrics, percent, false, true);
      return;
    }
    if (tip.visual === 15 || tip.visual === 16) {
      // BATTERY_CLASSIC：number.ttf 画数字 + 描边矩形 + 右侧电极
      const typeface = this.numberTypeface();
      const numberWidth = this.measureDecorationTextWithTypeface(number, row, typeface);
      let numberLeft = left + 4 * vp;
      if (tip.text.length > 0) {
        this.drawDecorationText(canvas, row, tip.text, left, baseline, typeface);
        numberLeft = left + this.measureDecorationTextWithTypeface(tip.text, row, typeface) + gap + 4 * vp;
      }
      this.drawDecorationText(canvas, row, number, numberLeft, baseline, typeface);
      const top = baseline + metrics.ascent - 2 * vp;
      const bottom = baseline + metrics.descent + 2 * vp;
      const framePen = new drawing.Pen();
      framePen.setColor(tint);
      framePen.setStrokeWidth(Math.max(1, vp));
      framePen.setAntiAlias(true);
      canvas.attachPen(framePen);
      canvas.drawRect(numberLeft - 2 * vp, top, numberLeft + numberWidth + 2 * vp, bottom);
      canvas.detachPen();
      const poleRect: common2D.Rect = {
        left: numberLeft + numberWidth + 2 * vp, top: top + (bottom - top) / 3,
        right: numberLeft + numberWidth + 4 * vp, bottom: bottom - (bottom - top) / 3
      };
      const poleBrush = new drawing.Brush();
      poleBrush.setColor(tint);
      canvas.attachBrush(poleBrush);
      canvas.drawRect(poleRect);
      canvas.detachBrush();
      return;
    }
    if (tip.visual === 12 || tip.visual === 17) {
      // ARROW：折线箭头（1.5vp、方帽、尖角、alpha 194）+ 20vp 处文字
      const centerY = baseline + (metrics.ascent + metrics.descent) / 2;
      const arrow = new drawing.Path();
      arrow.moveTo(left + 8 * vp, centerY - 5 * vp);
      arrow.lineTo(left + 3 * vp, centerY);
      arrow.lineTo(left + 8 * vp, centerY + 5 * vp);
      const faded: common2D.Color = { alpha: 194, red: tint.red, green: tint.green, blue: tint.blue };
      const pen = new drawing.Pen();
      pen.setColor(faded);
      pen.setStrokeWidth(1.5 * vp);
      pen.setAntiAlias(true);
      pen.setCapStyle(drawing.CapStyle.SQUARE_CAP);
      pen.setJoinStyle(drawing.JoinStyle.MITER_JOIN);
      canvas.attachPen(pen);
      canvas.drawPath(arrow);
      canvas.detachPen();
      this.drawDecorationText(canvas, row, tip.text, left + 20 * vp, baseline, undefined);
      return;
    }
    // 其余编号走纯文字分支（上游 TEXT），由 drawDecorationRow 处理，这里只兜底。
    const built = this.getDecorationParagraph(tip.text, row, Math.max(1, available));
    if (built !== undefined) {
      const textTop = contentTop + Math.max(0, (row.lineHeightPx - built.heightPx) / 2);
      canvas.save();
      built.paragraph.paint(canvas, left, textTop);
      canvas.restore();
    }
  }

  /** 分隔线画在内容行下方，厚度由调用方给的 vp 值换算后取整，避免高 DPI 上消失。 */
  private drawDecorationDivider(canvas: drawing.Canvas, request: ReaderCanvasDrawRequest,
    row: ReaderCanvasDecorationRow, dividerY: number): void {
    if (row.dividerColorArgb < 0) {
      return;
    }
    const thickness = Math.max(1, Math.round(row.dividerThicknessPx));
    const brush = new drawing.Brush();
    brush.setColor(readerCanvasColor(row.dividerColorArgb));
    canvas.attachBrush(brush);
    canvas.drawRect(row.paddingLeftPx, dividerY,
      request.layout.viewportWidthPx - row.paddingRightPx, dividerY + thickness);
    canvas.detachBrush();
  }

  /**
   * 装饰文字的 Paragraph：带 ellipsis、按槽宽精确排版，与正文 getParagraph 分开缓存。
   * 正文那份排版宽度留了一个字号的余量（防止 letterSpacing 丢字），装饰不需要拉伸，
   * 按精确宽度排版才能让省略号落在正确位置。
   */
  private getDecorationParagraph(value: string, row: ReaderCanvasDecorationRow,
    widthPx: number): ReaderCanvasParagraph | undefined {
    if (value.length === 0) {
      return undefined;
    }
    const width = Math.max(1, Math.round(widthPx));
    const key = `${row.fontFamilies.join(',')}|${row.fontSizePx}|${row.colorArgb}|${width}|${value}`;
    const cached = this.decorationParagraphCache.get(key);
    if (cached !== undefined) {
      return cached;
    }
    let built: ReaderCanvasParagraph | undefined = undefined;
    try {
      const textStyle: text.TextStyle = {
        fontFamilies: row.fontFamilies.length > 0 ? row.fontFamilies : undefined,
        fontSize: row.fontSizePx,
        color: readerCanvasColor(row.colorArgb),
        // SDK 里 ellipsis 属于 TextStyle 而非 ParagraphStyle：默认空串即系统 …（U+2026），
        // 这里显式给出并配 END，让 START 槽被挤窄时省略号落在末尾。
        ellipsis: '…',
        ellipsisMode: text.EllipsisMode.END
      };
      const paragraphStyle: text.ParagraphStyle = {
        textStyle: textStyle,
        align: text.TextAlign.START,
        maxLines: 1
      };
      const builder = new text.ParagraphBuilder(paragraphStyle, text.FontCollection.getGlobalInstance());
      builder.pushStyle(textStyle);
      builder.addText(value);
      const paragraph = builder.build();
      paragraph.layoutSync(width);
      built = { paragraph: paragraph, heightPx: paragraph.getHeight() };
    } catch (error) {
      console.warn(`[ReaderCanvas] 页脚段落构建失败: ${error}`);
      return undefined;
    }
    if (this.decorationParagraphCache.size >= ReaderCanvasRenderer.PARAGRAPH_CACHE_LIMIT) {
      this.decorationParagraphCache.clear();
    }
    this.decorationParagraphCache.set(key, built);
    return built;
  }

  /**
   * 自动翻页一帧：把下一页按揭示高度从顶部裁出来贴上，再画 1px 指示线。
   *
   * 逐项照上游 `ReaderCanvasSurface.kt:1700-1720`：
   * `clipRect(bottom = reveal)` 内画下一页本身，指示线画在揭示线下沿（reveal - 1px）。
   * 本地没有「页快照层」，直接用同一套 `drawSlot` 重画下一页，效果等价。
   */
  private drawAutoPageReveal(canvas: drawing.Canvas,
    request: ReaderCanvasDrawRequest): void {
    const layout = request.layout;
    const reveal = Math.min(request.autoRevealPx, layout.viewportHeightPx);
    if (reveal <= 0) {
      return;
    }
    canvas.save();
    canvas.clipRect({
      left: 0, top: 0, right: layout.viewportWidthPx, bottom: reveal
    }, drawing.ClipOp.INTERSECT, true);
    // 上游把下一页录进 `autoPageSnapshotLayer` 后每帧只 `drawLayer`（`:1700-1720`）；
    // 本地命中快照池就一次 blit，未命中才逐元素重画。
    const slot: ReaderCanvasPage | undefined = request.window.next;
    if (slot !== undefined) {
      this.drawPageSnapshotOrSlot(canvas, slot, request, false, false);
    }
    canvas.restore();
    // 指示线：揭示线本身，宽 1px、贴在下沿（上游 indicatorTopPx = reveal - 1）
    const pen = new drawing.Pen();
    pen.setColor(readerCanvasColor(request.autoPageIndicatorArgb));
    pen.setStrokeWidth(1);
    canvas.attachPen(pen);
    const y = Math.max(0, reveal - 1);
    canvas.drawLine(0, y, layout.viewportWidthPx, y);
    canvas.detachPen();
  }

  /**
   * 覆盖转场尾部阴影：从边缘向右 36dp 的水平渐变（`0x30111111` → 透明）。
   *
   * 上游 `ReaderCoverShadowPolicy.edgePx()`：PREVIOUS 取位移量本身，
   * NEXT 取「页宽 + 位移」。这里由调用方算好边缘位置传进来。
   */
  private drawCoverShadow(canvas: drawing.Canvas, request: ReaderCanvasDrawRequest): void {
    const edge = request.coverShadowEdgePx;
    const vp = Math.max(0.0001, request.layout.vpScale);
    const shadowWidth = ReaderPageTransitionPolicy.COVER_SHADOW_WIDTH_DP * vp;
    if (shadowWidth <= 0) {
      return;
    }
    const startPoint: common2D.Point = { x: edge, y: 0 };
    const endPoint: common2D.Point = { x: edge + shadowWidth, y: 0 };
    const brush = new drawing.Brush();
    brush.setShaderEffect(drawing.ShaderEffect.createLinearGradient(startPoint, endPoint,
      [ReaderPageTransitionPolicy.COVER_SHADOW_ARGB, 0x00000000], drawing.TileMode.CLAMP, null, null));
    canvas.attachBrush(brush);
    canvas.drawRect(edge, 0, edge + shadowWidth, request.layout.viewportHeightPx);
    canvas.detachBrush();
  }

  /**
   * 连续滚动一帧（上游 `ScrollPageStack`，ReaderCanvasSurface.kt:1903-2057）。
   *
   * previous 放在 `offset − extent(previous)`、current 放在 `offset`、
   * next 放在 `offset + extent(current)`、nextPlus 再往后一页；
   * 每页按自己的 stackOffset 平移后整页绘制，超出视口的部分裁掉。
   */
  private drawScroll(canvas: drawing.Canvas, request: ReaderCanvasDrawRequest): void {
    const window = request.window;
    const current = window.current;
    if (current === undefined) {
      return;
    }
    const offset = request.scrollOffsetPx;
    const currentExtent = this.pageScrollExtent(current.page, current.pageIndex, request);
    // 选区激活期间才登记窗口几何供跨页命中（上游 ReaderPageWindow.selectionPages()
    // = current + next + nextPlus，不含 previous）。positionAt 是手势热路径：
    // 这里直接复用 draw 期已经算好的 geometry（layoutPage 已经在 drawPage 里跑完），
    // 命中时绝不重新 layout；每帧覆盖登记只是几次 Map.set，不是重建 Map。
    // 必须每帧覆盖：拖选区到底缘会触发自动滚动，current 页会换，若只登记一次，
    // 旧的 scrollContentTopPx（相对旧 current 顶）就会把命中算到错误的页。
    // 批6：绘制几何缓存的失效判定。只由「窗口四页的引用变化」或「排版/视口参数变化」
    // 触发，帧相关的 scrollOffsetPx 绝不进这两个键，否则滚动时每帧都重建，缓存白做。
    const slots: (ReaderCanvasPage | undefined)[] =
      [window.previous, window.current, window.next, window.nextPlus];
    const pages: (LocalReaderPage | undefined)[] =
      slots.map((slot: ReaderCanvasPage | undefined) => slot === undefined ? undefined : slot.page);
    const pagesChanged = pages.length !== this.scrollDrawPages.length ||
      pages.some((page: LocalReaderPage | undefined, index: number) =>
        page !== this.scrollDrawPages[index]);
    const scrollLayout = request.layout;
    const scrollStyle = request.style;
    // 键覆盖 layoutPage 真正依赖的排版量：正文字号/字体/字重/斜体/字距、标题样式、
    // 列布局与逐列底部对齐位移、视口尺寸。这些都是滚动期间恒定的量，不会让滚动帧 miss；
    // 只在用户改排版设置时失效。markings/highlights 不进键——它们变化必伴随 readerContentRevision
    // 递增触发页表重建，页对象引用变化（pagesChanged）已能捕获。
    const titleStyle = request.titleStyle;
    const nextGeometryKey =
      `${scrollLayout.originXpx}x${scrollLayout.originYpx}` +
      `|${scrollLayout.bodyWidthPx}x${scrollLayout.bodyHeightPx}` +
      `|${scrollLayout.columnCount}|${scrollLayout.columnStridePx}|${scrollLayout.vpScale}` +
      `|${scrollLayout.bottomJustifyGapPx}|${scrollLayout.bottomJustifyGapByColumn.join(',')}` +
      `|${scrollStyle.fontSizePx}|${scrollStyle.fontWeight}|${scrollStyle.letterSpacingPx}` +
      `|${scrollStyle.fontFamilies.join(',')}|${scrollStyle.italic ? 1 : 0}` +
      `|${titleStyle.fontSizePx}|${titleStyle.fontWeight}|${titleStyle.letterSpacingPx}` +
      `|${titleStyle.fontFamilies.join(',')}|${titleStyle.align}`;
    if (pagesChanged || nextGeometryKey !== this.scrollGeometryKey) {
      this.scrollGeometryKey = nextGeometryKey;
      this.scrollDrawPages = pages;
      // 换章/重排/改字号/视口变化：旧的行盒与图片框坐标全部作废。
      this.scrollDrawGeometry.clear();
    }
    const selectionActive = request.selectionStart >= 0;
    if (!selectionActive && this.scrollWindowSelectionActive) {
      // 选区刚结束：清一次即可，之后每帧都不再碰 Map。
      this.scrollWindowGeometry.clear();
    }
    if (selectionActive) {
      this.scrollWindowGeometry.clear();
    }
    this.scrollWindowSelectionActive = selectionActive;
    if (window.previous !== undefined) {
      this.drawScrollSlot(canvas, window.previous,
        offset - this.pageScrollExtent(window.previous.page, window.previous.pageIndex, request),
        request, false, false);
    }
    // current 仍是唯一回填把手坐标的一页（recordGeometry=true → reportHandles=true）。
    const currentGeom = this.drawScrollSlot(canvas, current, offset, request, true, true);
    if (selectionActive && currentGeom !== undefined) {
      currentGeom.scrollContentTopPx = 0;
      currentGeom.scrollExtentPx = currentExtent;
      this.scrollWindowGeometry.set(current.pageIndex, currentGeom);
    }
    if (window.next !== undefined) {
      const nextExtent = this.pageScrollExtent(window.next.page, window.next.pageIndex, request);
      const nextOffset = offset + currentExtent;
      // next / nextPlus 也画选区高亮，让选区能跨过页交界；但 recordGeometry=false，
      // 于是 reportHandles=false——邻页只画条带、不回填把手、不顶掉 current 的 this.geometry。
      const nextGeom = this.drawScrollSlot(canvas, window.next, nextOffset, request,
        false, selectionActive);
      if (selectionActive && nextGeom !== undefined) {
        nextGeom.scrollContentTopPx = currentExtent;
        nextGeom.scrollExtentPx = nextExtent;
        this.scrollWindowGeometry.set(window.next.pageIndex, nextGeom);
      }
      if (window.nextPlus !== undefined) {
        const nextPlusExtent = this.pageScrollExtent(window.nextPlus.page,
          window.nextPlus.pageIndex, request);
        const nextPlusGeom = this.drawScrollSlot(canvas, window.nextPlus,
          nextOffset + nextExtent, request, false, selectionActive);
        if (selectionActive && nextPlusGeom !== undefined) {
          nextPlusGeom.scrollContentTopPx = currentExtent + nextExtent;
          nextPlusGeom.scrollExtentPx = nextPlusExtent;
          this.scrollWindowGeometry.set(window.nextPlus.pageIndex, nextPlusGeom);
        }
      }
    }
  }

  /** 滚动栈里的一页：按 stackOffset 平移后整页画，超出视口的部分裁掉。 */
  /**
   * 滚动窗口的字形裁剪余量（px）：上游 `ReaderPageContentClip.kt:14-27` 的
   * `contentClipPadPx` 取页内所有文字元素的 max(阴影半径 + 2, 斜体字号 * 0.25)，
   * `ReaderPageWindow.contentClipRect()` 再取窗口四页的最大值。
   */
  private windowContentClipPadPx(request: ReaderCanvasDrawRequest): number {
    const SHADOW_RADIUS_PADDING_PX = 2;
    const ITALIC_PAD_RATIO = 0.25;
    const window = request.window;
    const slots: (ReaderCanvasPage | undefined)[] =
      [window.previous, window.current, window.next, window.nextPlus];
    let pad = 0;
    for (const slot of slots) {
      if (slot === undefined) {
        continue;
      }
      for (const line of slot.page.lines) {
        for (const item of line.items) {
          if (item.kind !== 'text') {
            continue;
          }
          const style = this.itemTextStyle(request, item);
          if (style.shadow) {
            pad = Math.max(pad, Math.max(0, style.shadowRadiusPx) + SHADOW_RADIUS_PADDING_PX);
          }
          if (style.italic) {
            pad = Math.max(pad, style.fontSizePx * ITALIC_PAD_RATIO);
          }
        }
      }
    }
    return pad;
  }

  private drawScrollSlot(canvas: drawing.Canvas, slot: ReaderCanvasPage,
    stackOffsetY: number, request: ReaderCanvasDrawRequest,
    recordGeometry: boolean, drawSelection: boolean): ReaderCanvasPageGeometry | undefined {
    const layout = request.layout;
    canvas.save();
    // 滚动栈天然会画出视口之外（上一页还在上面、下一页还在下面），必须裁。
    // 裁剪边界是「正文区」而不是整屏：页眉页脚搬进画布后，正文区上下各有一条
    // 装饰带（页眉 0..originYpx、页脚 originYpx+bodyHeightPx..），正文画进那两条
    // 会和页眉页脚文字叠在一起（用户截图里页脚两行压在正文最后一行上就是这个）。
    const bodyTopPx = layout.originYpx;
    const bodyBottomPx = layout.originYpx + layout.bodyHeightPx;
    // 字形余量：上游 ReaderPageContentClip.kt:68-87 的 ReaderPageWindow.contentClipRect()
    // 把视口上下各外扩 `pad`（= 页内所有文字的 max(阴影半径 + 2, 斜体字号 * 0.25)），
    // 否则贴边裁切会把文字阴影和斜体字缘切掉。左右本来就裁到整屏宽，不需要放宽。
    const clipPadPx = this.windowContentClipPadPx(request);
    canvas.clipRect({
      left: 0, top: bodyTopPx - clipPadPx, right: layout.viewportWidthPx,
      bottom: bodyBottomPx + clipPadPx
    }, drawing.ClipOp.INTERSECT, true);
    canvas.translate(0, stackOffsetY);
    // 滚动栈这里**不铺纸面**：上游 ScrollPageStack（ReaderCanvasSurface.kt:1975-1988）只做
    // translate、不填底色，整屏底色由 draw() 开头那一层负责。曾在这里铺整屏不透明纸面，
    // 结果 next 页的纸面（起点 = offset + currentExtent）盖掉 current 页内容底部一个
    // originYpx（状态栏占位 + 页眉预留）——表现就是每页末尾半行字看不见。
    // 批6：几何本体只依赖页内容与排版（页内绝对坐标，不含滚动偏移），跨帧复用。
    // 占位页没有正文几何，也不缓存。
    let geometry: ReaderCanvasPageGeometry | undefined;
    if (slot.page.messageText !== undefined) {
      geometry = undefined;
    } else {
      geometry = this.scrollDrawGeometry.get(slot.pageIndex);
      if (geometry === undefined) {
        geometry = this.layoutPage(slot.page, slot.pageIndex, request);
        this.scrollDrawGeometry.set(slot.pageIndex, geometry);
      }
    }
    // 几何复用只省去逐行定位/图片测量；画面每帧照常重画，平移由上面的 canvas.translate 施加。
    // 只有 recordGeometry 的那一页（current）回填选区把手坐标，邻页不顶掉 current 的端点。
    const drawn = this.drawPage(canvas, slot.page, slot.pageIndex, request,
      recordGeometry, drawSelection, recordGeometry, geometry);
    canvas.restore();
    return drawn;
  }

  /**
   * 一页在滚动栈里占的高度（px）。
   *
   * 上游 `scrollExtentPx` 就是排版游标（`ReaderPaginator.kt:1126-1172`）：
   * 章末页额外加 `chapterEndPaddingPx`，且**不**向内容区高度收口——收口会让
   * 残页后面的空白顶满一屏，必须滚过整屏空白才接上下一章正文。
   * 两个例外都要算进来：标题页垂直居中的位移（`centeredPageShiftPx`）、
   * 单图样式的正文页收口到一屏（`isFullViewportPage`）。
   */
  pageScrollExtent(page: LocalReaderPage, pageIndex: number,
    request: ReaderCanvasDrawRequest): number {
    const vp = Math.max(0.0001, request.layout.vpScale);
    let used = 0;
    for (const line of page.lines) {
      used += (line.verticalSpaceBefore + line.height + line.paragraphSpacingAfter) * vp;
    }
    if ((page.titleOnly || page.messageText !== undefined) && used <= 0) {
      used = Math.max(1, request.layout.bodyHeightPx);
    }
    // 卷名/空正文章整页标题的垂直居中位移必须计入覆盖高度（上游 `centeredPageShiftPx`，
    // ReaderPaginator.kt:1136-1138），否则下一章正文会压在本页卷名上。
    let centeredShift = 0;
    if (page.centerVertical === true) {
      centeredShift = this.pageCenterOffset(page, request);
    }
    let extent = Math.max(1, used + centeredShift);
    // 单图样式的正文页恒为一屏（上游 `isFullViewportPage`，ReaderPaginator.kt:1139-1146）：
    // 旧 `setTypeText` 逐行收口到 `visibleHeight`，保证一屏一页。纯图片页沿用排版游标
    // （`setTypeImage` 只把 durY 移到竖直居中位置，不做收口），所以按「本页是否含文本」
    // 区分，而不是整章一律收口。
    const hasNonImageContent = page.lines.some((line: LocalReaderLine) => !line.imageOnly);
    if (request.singleImageStyle && hasNonImageContent) {
      extent = Math.max(extent, request.layout.bodyHeightPx);
    }
    if (request.scrollLastPageIndex >= 0 && pageIndex === request.scrollLastPageIndex) {
      extent += request.scrollEndPaddingPx;
    }
    return extent;
  }

  /**
   * 四页在滚动坐标系里的所有文字行区间（pageStep 用）。
   * 行坐标已含 stackOffset，调用方只需再传正文区的 contentTop / contentBottom。
   */
  scrollLineBoxes(request: ReaderCanvasDrawRequest): ReaderScrollLine[] {
    const window = request.window;
    const lines: ReaderScrollLine[] = [];
    const current = window.current;
    if (current === undefined) {
      return lines;
    }
    const offset = request.scrollOffsetPx;
    const currentExtent = this.pageScrollExtent(current.page, current.pageIndex, request);
    if (window.previous !== undefined) {
      this.pushScrollLineBoxes(lines, window.previous,
        offset - this.pageScrollExtent(window.previous.page, window.previous.pageIndex, request),
        request);
    }
    this.pushScrollLineBoxes(lines, current, offset, request);
    if (window.next !== undefined) {
      const nextOffset = offset + currentExtent;
      this.pushScrollLineBoxes(lines, window.next, nextOffset, request);
      if (window.nextPlus !== undefined) {
        this.pushScrollLineBoxes(lines, window.nextPlus,
          nextOffset + this.pageScrollExtent(window.next.page, window.next.pageIndex, request),
          request);
      }
    }
    return lines;
  }

  /**
   * 屏幕第一行正文的位置（上游 `ReaderVisibleTextPositionPolicy`）。
   *
   * 滚动模式扫窗口四页在滚动坐标系里的可见行，翻页模式只看当前页；
   * 两种模式都跳过标题行——上游注释明确「Chapter titles are represented by
   * emphasized text and must not become the speech anchor」，本地对应
   * `line.titleLine === true`。只有图片/胶囊的行也不参与（上游只认
   * `ReaderElement.Text`，本地对应 `kind === 'text'` 的行内项）。
   */
  visibleBodyTextPosition(request: ReaderCanvasDrawRequest): ReaderVisibleTextPosition | undefined {
    const window = request.window;
    const current = window.current;
    if (current === undefined) {
      return undefined;
    }
    const lines: ReaderVisibleTextLine[] = [];
    if (request.scrollActive) {
      const offset = request.scrollOffsetPx;
      if (window.previous !== undefined) {
        this.pushVisibleTextLines(lines, window.previous,
          offset - this.pageScrollExtent(window.previous.page, window.previous.pageIndex, request),
          request);
      }
      this.pushVisibleTextLines(lines, current, offset, request);
      if (window.next !== undefined) {
        const nextOffset = offset + this.pageScrollExtent(current.page, current.pageIndex, request);
        this.pushVisibleTextLines(lines, window.next, nextOffset, request);
        if (window.nextPlus !== undefined) {
          this.pushVisibleTextLines(lines, window.nextPlus,
            nextOffset + this.pageScrollExtent(window.next.page, window.next.pageIndex, request),
            request);
        }
      }
    } else {
      this.pushVisibleTextLines(lines, current, 0, request);
    }
    if (lines.length === 0) {
      return undefined;
    }
    const contentTopPx = request.layout.originYpx;
    const contentBottomPx = contentTopPx + Math.max(1, request.layout.viewportHeightPx);
    let best: ReaderVisibleTextLine | undefined = undefined;
    for (const line of lines) {
      if (!request.scrollActive) {
        // 翻页模式：当前页里正文最靠前的那一行（上游 firstBodyTextOfCurrentPage）
        if (best === undefined || line.startPosition < best.startPosition) {
          best = line;
        }
        continue;
      }
      // 滚动模式：纵向落在可见区内的行里取最上一行（上游 firstVisibleBodyText）
      if (line.top >= contentBottomPx || line.top + 1 <= contentTopPx) {
        continue;
      }
      if (best === undefined || line.top < best.top) {
        best = line;
      }
    }
    if (best === undefined) {
      return undefined;
    }
    const position = new ReaderVisibleTextPosition();
    position.chapterIndex = best.chapterIndex;
    position.chapterPosition = best.startPosition;
    return position;
  }

  /** 收集一页里所有正文行的纵向区间与身份（滚动坐标系，已含 stackOffset）。 */
  private pushVisibleTextLines(out: ReaderVisibleTextLine[], slot: ReaderCanvasPage,
    stackOffsetY: number, request: ReaderCanvasDrawRequest): void {
    const vp = Math.max(0.0001, request.layout.vpScale);
    const chapterIndex = slot.page.chapterIndex ?? 0;
    let used = 0;
    for (const line of slot.page.lines) {
      const top = stackOffsetY + used + line.verticalSpaceBefore * vp;
      used += (line.verticalSpaceBefore + line.height + line.paragraphSpacingAfter) * vp;
      if (line.titleLine === true) {
        continue;
      }
      let hasText = false;
      for (const item of line.items) {
        if (item.kind === 'text') {
          hasText = true;
          break;
        }
      }
      if (!hasText) {
        continue;
      }
      const entry = new ReaderVisibleTextLine();
      entry.top = top;
      entry.chapterIndex = chapterIndex;
      entry.startPosition = line.startPosition;
      out.push(entry);
    }
  }

  private pushScrollLineBoxes(out: ReaderScrollLine[], slot: ReaderCanvasPage,
    stackOffsetY: number, request: ReaderCanvasDrawRequest): void {
    const vp = Math.max(0.0001, request.layout.vpScale);
    let used = 0;
    for (const line of slot.page.lines) {
      const top = stackOffsetY + used + line.verticalSpaceBefore * vp;
      const box = new ReaderScrollLine();
      box.top = top;
      box.bottom = top + Math.max(1, line.height * vp);
      for (const item of line.items) {
        if (item.kind === 'image') {
          box.hasImage = true;
        } else if (item.kind === 'text') {
          box.hasText = true;
        }
      }
      out.push(box);
      used += (line.verticalSpaceBefore + line.height + line.paragraphSpacingAfter) * vp;
    }
  }

  private drawSlot(canvas: drawing.Canvas, slot: ReaderCanvasPage | undefined,
    transform: ReaderPageTransform, request: ReaderCanvasDrawRequest,
    recordGeometry: boolean, drawSelection: boolean): void {
    if (slot === undefined) {
      return;
    }
    const alpha = Math.min(1, Math.max(0, transform.alpha));
    if (alpha <= 0) {
      return;
    }
    canvas.save();
    canvas.translate(transform.translationX, transform.translationY);
    // 每页先铺自己的纸面：转场里两页会重叠，不铺就会互相透出（见 pageSurfaceOpaque 注释）
    if (request.pageSurfaceOpaque) {
      this.fillPageSurface(canvas, request, request.layout.viewportWidthPx,
        request.layout.viewportHeightPx);
    }
    let layerPushed = false;
    if (alpha < 1) {
      const brush = new drawing.Brush();
      brush.setColor(readerCanvasAlphaColor(0xFF000000, alpha));
      canvas.saveLayer(null, brush);
      layerPushed = true;
    }
    this.drawPage(canvas, slot.page, slot.pageIndex, request, recordGeometry, drawSelection);
    if (layerPushed) {
      canvas.restore();
    }
    canvas.restore();
  }

  /**
   * 仿真折页一帧。
   *
   * 逐项照上游 `ReaderCanvasSurface.kt:2200-2320` 的 `Canvas {}`：
   * 1. `PageCurlGeometry.calculate(...)` 取几何；退化（null）时用水平平移兜底，
   *    否则新页会整整一帧不见；
   * 2. 先整页画「翻起的那一页」（basePage）：折页曲线与它内接折线之间有一圈数像素
   *    宽的月牙既不属于 reveal 也不属于 back，Compose 画布没有底页就会露出画布底色；
   * 3. `clip(front) ∩ clip(reveal)` 内画露出的下一页 + 背面阴影；
   * 4. `clip(front) ∩ clip(back)` 内先铺纸背底色，再用镜像矩阵把 basePage 翻过来，
   *    最后压折缝阴影；
   * 5. 正面两道阴影：先在「折页之外」取差集，再各自裁剪成楔形。
   */
  private drawCurl(canvas: drawing.Canvas, request: ReaderCanvasDrawRequest): void {
    const window = request.window;
    const layout = request.layout;
    const width = Math.max(1, layout.viewportWidthPx);
    const height = Math.max(1, layout.viewportHeightPx);
    const isPrevious = request.curlPrevious;
    // 上游：`basePage = if (NEXT) pages.current else pages.previous`、
    //       `revealPage = if (NEXT) pages.next else pages.current`。
    const baseSlot = isPrevious ? window.previous : window.current;
    const revealSlot = isPrevious ? window.current : window.next;
    if (baseSlot === undefined || revealSlot === undefined) {
      // 邻页还没排好：换成水平平移兜底，保持目标页可见（上游 frame == null 的同款处理）
      this.drawSlot(canvas, revealSlot, new ReaderPageTransform(), request, true, true);
      return;
    }
    const touchX = ReaderCurlTouchPolicy.revealX(isPrevious, request.curlTouchX, width,
      request.curlRevealProgress);
    const touchY = Math.min(height - 0.1, Math.max(0.1, request.curlTouchY));
    const frame = PageCurlGeometry.calculate(width, height, touchX, touchY,
      new CurlPoint(width, request.curlCornerY));
    if (frame === undefined) {
      // 折页几何退化（返回 null）时只剩底页，新页会整整一帧不见：用便宜的
      // 水平平移兜底，保持目标页可见，等下一帧有效折页几何再恢复。
      this.fillPageSurface(canvas, request, width, height);
      this.drawPage(canvas, revealSlot.page, revealSlot.pageIndex, request, true, false);
      canvas.save();
      canvas.translate(isPrevious ? -width : 0, 0);
      this.drawPage(canvas, baseSlot.page, baseSlot.pageIndex, request, false, false);
      canvas.restore();
      return;
    }
    const paths = this.curlPaths.update(frame, width, height);
    // 1) 底页整页：月牙区靠它兜底。
    // 上游这里贴的是底页的位图快照（`drawPageSnapshot(baseBitmap, ...)`）；本地命中快照池就
    // 一次 blit，未命中才铺纸面 + 逐元素重画。快照自带纸底，所以不再重复 fillPageSurface。
    const baseBitmap = this.snapshotPage(baseSlot.page, baseSlot.pageIndex, request);
    if (baseBitmap !== undefined) {
      canvas.drawImage(baseBitmap, 0, 0);
    } else {
      this.fillPageSurface(canvas, request, width, height);
      this.drawPage(canvas, baseSlot.page, baseSlot.pageIndex, request, true, false);
    }
    // 2) 折页下方露出的下一页 + 背面阴影
    canvas.save();
    canvas.clipPath(paths.front, drawing.ClipOp.INTERSECT, true);
    canvas.clipPath(paths.reveal, drawing.ClipOp.INTERSECT, true);
    // 露出的下一页同样走快照（上游 `drawPageSnapshot(revealBitmap, revealLayer, ...)`）。
    const revealBitmap = this.snapshotPage(revealSlot.page, revealSlot.pageIndex, request);
    if (revealBitmap !== undefined) {
      canvas.drawImage(revealBitmap, 0, 0);
    } else {
      this.fillPageSurface(canvas, request, width, height);
      this.drawPage(canvas, revealSlot.page, revealSlot.pageIndex, request, false, false);
    }
    this.drawCurlBackShadow(canvas, frame, width, height);
    canvas.restore();
    // 3) 翻起的纸背（镜像的底页）+ 折缝阴影
    canvas.save();
    canvas.clipPath(paths.front, drawing.ClipOp.INTERSECT, true);
    canvas.clipPath(paths.back, drawing.ClipOp.INTERSECT, true);
    // 纸背底色：对照旧 View `drawColor(背景图平均色)`，遮住下面的当前页，
    // 让翻起的纸片是一张不透明的纸而不是透出正面内容。
    this.fillPageSurface(canvas, request, width, height);
    // 镜像绘制前先在源坐标裁剪：否则变换后会采样到页面外，形成暗楔形。
    canvas.save();
    canvas.clipRect({ left: 0, top: 0, right: width, bottom: height },
      drawing.ClipOp.INTERSECT, true);
    canvas.setMatrix(paths.mirror);
    // 纸背就是镜像的底页：同一张快照，命中池子直接 blit（上游同样复用 baseBitmap）。
    const backBitmap = this.snapshotPage(baseSlot.page, baseSlot.pageIndex, request);
    if (backBitmap !== undefined) {
      canvas.drawImage(backBitmap, 0, 0);
    } else {
      this.drawPage(canvas, baseSlot.page, baseSlot.pageIndex, request, false, false);
    }
    canvas.restore();
    canvas.resetMatrix();
    this.drawCurlFolderShadow(canvas, frame, width, height);
    canvas.restore();
    // 4) 正面两道阴影
    this.drawCurlFrontShadows(canvas, frame, paths, width, height);
  }

  /**
   * 排版与配色签名：进快照键的那一半「与页无关」的部分。
   *
   * 上游 `pageSnapshotKey` 逐字段列了 `backgroundArgb / backgroundImageIdentity /
   * backgroundImageAlpha / selectionArgb / readAloudArgb / previewStyle / widthPx / heightPx`
   * （`ReaderCanvasSurface.kt:2324-2338`）。本地把这些连同 `layoutPage` 真正依赖的排版量
   * 一起拼成字符串，任何一项变化都会让整池快照失效。
   */
  private buildSnapshotLayoutSignature(request: ReaderCanvasDrawRequest): string {
    const layout = request.layout;
    const style = request.style;
    const titleStyle = request.titleStyle;
    const preview = request.selectionPreviewStyle;
    const parts: string[] = [];
    parts.push(`${layout.viewportWidthPx}x${layout.viewportHeightPx}`);
    parts.push(`${layout.originXpx},${layout.originYpx},${layout.bodyWidthPx},${layout.bodyHeightPx}`);
    parts.push(`${layout.columnCount},${layout.columnStridePx},${layout.vpScale}`);
    parts.push(`${layout.bottomJustifyGapPx},${layout.bottomJustifyGapByColumn.join(',')}`);
    parts.push(`${style.fontSizePx},${style.fontWeight},${style.letterSpacingPx},${style.italic ? 1 : 0}`);
    parts.push(`${style.fontFamilies.join(',')},${style.colorArgb},${style.underline ? 1 : 0}`);
    parts.push(`${titleStyle.fontSizePx},${titleStyle.fontWeight},${titleStyle.align}`);
    parts.push(`${request.pageBackgroundArgb},${request.pageSurfaceArgb},${request.pageSurfaceOpaque ? 1 : 0}`);
    parts.push(`${request.accentColorArgb},${request.selectionColorArgb}`);
    parts.push(`${request.selectionPreviewing ? 1 : 0},${preview.textColorArgb},${preview.backgroundArgb}`);
    parts.push(`${preview.decoration},${preview.decorationArgb}`);
    return parts.join('|');
  }

  /**
   * 该页的异步像素源是否都已就绪（上游 `isSnapshotSettled`，`ReaderCanvasSurface.kt:2394-2418`）。
   *
   * 上游判「内联图 / 文字背景图 / 书签角标」三者都解码完成；本地对应的就是三张缓存：
   * `imageCache`（正文插图）、`bgImageCache`（气泡背景图）、`avatarCache`（角色头像）。
   * 未就绪时不能拍快照——否则会把「加载中」的占位块固化进池子，之后每次折页都拿它当快照。
   */
  private isSnapshotSettled(page: LocalReaderPage, request: ReaderCanvasDrawRequest): boolean {
    const vp = Math.max(0.0001, request.layout.vpScale);
    for (const line of page.lines) {
      for (const item of line.items) {
        if (item.kind === 'image') {
          const key = ReaderCanvasRenderer.imageCacheKey(item.value,
            Math.max(1, item.width * vp), Math.max(1, item.height * vp));
          if (!this.imageCache.has(key)) {
            return false;
          }
        } else if (item.kind === 'roleCast') {
          // 角色胶囊头像还没解出来时画的是首字符，固化进快照就再也不更新。
          if (item.value.length > 0 && !this.avatarCache.has(item.value)) {
            return false;
          }
        }
      }
    }
    return true;
  }

  /**
   * 取一页的位图快照：命中直接返回，未命中先离屏渲染一遍再入池。
   *
   * 离屏渲染用 `image.createPixelMapSync` 建一张与视口同尺寸的空位图，再 `new drawing.Canvas(pixelMap)`
   * 把整页画进去（纸面 + 正文 + 下划线，与折页里那份一致：不画选区、不回填把手）。
   * 这条通道在本机由 `probeSnapshotSupport()` 探针验证可用；探针失败时整条通道关闭，
   * 绘制退回逐帧重画（改动前的行为）。
   */
  private snapshotPage(page: LocalReaderPage, pageIndex: number,
    request: ReaderCanvasDrawRequest): image.PixelMap | undefined {
    if (!ReaderCanvasRenderer.snapshotSupported) {
      return undefined;
    }
    // 有选区时不走快照：上游把 activeSelection 放进键，等价于「选区一动就 miss」，
    // 这里直接跳过，省一张全屏位图也省一次整页离屏渲染。
    if (request.selectionStart >= 0) {
      return undefined;
    }
    const width = Math.max(1, Math.round(request.layout.viewportWidthPx));
    const height = Math.max(1, Math.round(request.layout.viewportHeightPx));
    // 按「三张全屏 RGBA 位图」的总字节判定，而不是单边上限：
    // 上游 `PageSnapshotBitmapPool`（ReaderCanvasSurface.kt:2348-2385）只限条目数
    // `MAX_ENTRIES = 3`、不限单张尺寸，三张全屏位图约 43MB 是它明确接受的代价。
    // 本地长屏手机 1280x2832 单张 14.5MB、三张 43MB，用单边 2048 上限会把整条通道关掉。
    const perBitmapBytes = width * height * 4;
    if (perBitmapBytes * ReaderPageSnapshotPool.MAX_ENTRIES >
      ReaderCanvasRenderer.SNAPSHOT_BUDGET_BYTES) {
      return undefined;
    }
    const signature = this.buildSnapshotLayoutSignature(request);
    if (signature !== this.snapshotLayoutSignature) {
      // 排版/配色变了：整池作废（上游靠 key 里的字段自然失效，本地池子小，直接清）。
      this.pageSnapshots.clear();
      this.snapshotLayoutSignature = signature;
    }
    const key = new ReaderPageSnapshotKey();
    key.pageIndex = pageIndex;
    key.startPosition = page.startPosition;
    key.endPosition = page.endPosition;
    key.layoutSignature = signature;
    const hit = this.pageSnapshots.get(key);
    if (hit !== undefined) {
      console.info(`[SNAPSHOT] hit page=${pageIndex}`);
      return hit;
    }
    if (!this.isSnapshotSettled(page, request)) {
      console.info(`[SNAPSHOT] unsettled page=${pageIndex}`);
      return undefined;
    }
    let bitmap: image.PixelMap | undefined = undefined;
    try {
      const size: image.Size = { width: width, height: height };
      bitmap = image.createPixelMapSync({
        size: size,
        pixelFormat: image.PixelMapFormat.RGBA_8888,
        editable: true
      });
      const offscreen = new drawing.Canvas(bitmap);
      // 先铺纸面：快照天然要带自己的纸底（上游注释「一张快照天然带着自己的纸底」）。
      this.fillPageSurface(offscreen, request, width, height);
      // recordGeometry=false：离屏那遍不能顶掉 current 页的命中几何。
      // drawSelection=false：与折页里的画法一致，选区不进快照。
      this.drawPage(offscreen, page, pageIndex, request, false, false, false);
    } catch (error) {
      console.error(`[SNAPSHOT] render fail ${error}`);
      if (bitmap !== undefined) {
        bitmap.release();
      }
      ReaderCanvasRenderer.snapshotSupported = false;
      return undefined;
    }
    this.pageSnapshots.put(key, bitmap);
    console.info(`[SNAPSHOT] build page=${pageIndex} ${width}x${height}`);
    return bitmap;
  }

  /** 把一页贴到画布上：有位图就 blit 一次，没有才退回逐元素重画（上游 `drawPageSnapshot`）。 */
  private drawPageSnapshotOrSlot(canvas: drawing.Canvas, slot: ReaderCanvasPage | undefined,
    request: ReaderCanvasDrawRequest, recordGeometry: boolean,
    drawSelection: boolean): void {
    if (slot === undefined) {
      return;
    }
    const bitmap = this.snapshotPage(slot.page, slot.pageIndex, request);
    if (bitmap !== undefined) {
      canvas.drawImage(bitmap, 0, 0);
      return;
    }
    this.drawPage(canvas, slot.page, slot.pageIndex, request, recordGeometry, drawSelection);
  }

  /** 清空页快照池（换章 / 重排 / 释放资源时调）。 */
  clearPageSnapshots(): void {
    this.pageSnapshots.clear();
    this.snapshotLayoutSignature = '';
  }

  /** 铺一页的纸面底色（不透明），折页里每次画页面前都要先铺。 */
  private fillPageSurface(canvas: drawing.Canvas, request: ReaderCanvasDrawRequest,
    width: number, height: number): void {
    const brush = new drawing.Brush();
    brush.setColor(readerCanvasColor(request.pageSurfaceArgb));
    canvas.attachBrush(brush);
    canvas.drawRect(0, 0, width, height);
    canvas.detachBrush();
  }

  /** 背面阴影：折页与底页之间的过渡暗带，沿 start1 旋转后画一条水平渐变。 */
  private drawCurlBackShadow(canvas: drawing.Canvas, frame: PageCurlFrame, width: number,
    height: number): void {
    const reverse = ReaderCurlRenderPaths.isReverse(frame, width, height);
    const shadowWidth = frame.touchToCornerDistance / 4;
    const left = reverse ? frame.start1.x : frame.start1.x - shadowWidth;
    const right = reverse ? frame.start1.x + shadowWidth : frame.start1.x;
    if (right <= left) {
      return;
    }
    const diagonal = Math.sqrt(width * width + height * height);
    const colors = reverse
      ? [ReaderCurlVisualPolicy.BACK_SHADOW_DARK_ARGB, 0x00000000]
      : [0x00000000, ReaderCurlVisualPolicy.BACK_SHADOW_DARK_ARGB];
    this.drawGradientRect(canvas, frame.degrees, frame.start1.x, frame.start1.y,
      left, frame.start1.y, right - left, diagonal, colors, true);
  }

  /** 折缝阴影：折页根部一道更深的窄带，让「折起来」有厚度。 */
  private drawCurlFolderShadow(canvas: drawing.Canvas, frame: PageCurlFrame, width: number,
    height: number): void {
    const folderWidth = Math.max(1, Math.min(
      Math.abs((frame.start1.x - frame.control1.x) / 2),
      Math.abs((frame.start2.y - frame.control2.y) / 2)));
    const reverse = ReaderCurlRenderPaths.isReverse(frame, width, height);
    const left = reverse ? frame.start1.x - 1 : frame.start1.x - folderWidth - 1;
    const right = reverse ? frame.start1.x + folderWidth + 1 : frame.start1.x + 1;
    if (right <= left) {
      return;
    }
    const diagonal = Math.sqrt(width * width + height * height);
    const colors = reverse
      ? [0x00000000, ReaderCurlVisualPolicy.FOLDER_SHADOW_DARK_ARGB]
      : [ReaderCurlVisualPolicy.FOLDER_SHADOW_DARK_ARGB, 0x00000000];
    this.drawGradientRect(canvas, frame.degrees, frame.start1.x, frame.start1.y,
      left, frame.start1.y, right - left, diagonal, colors, true);
  }

  /**
   * 正面两道阴影：先在「折页之外」取差集，再各自裁剪成楔形。
   * 上游注释：两条阴影共用同一个裁剪遮罩，别为每条阴影各来一次。
   */
  private drawCurlFrontShadows(canvas: drawing.Canvas, frame: PageCurlFrame,
    paths: ReaderCurlRenderPaths, width: number, height: number): void {
    const reverse = ReaderCurlRenderPaths.isReverse(frame, width, height);
    const diagonal = Math.sqrt(width * width + height * height);
    canvas.save();
    canvas.clipPath(paths.front, drawing.ClipOp.DIFFERENCE, true);
    // 水平楔形
    canvas.save();
    canvas.clipPath(paths.frontShadowHorizontal, drawing.ClipOp.INTERSECT, true);
    const horizontalLeft = reverse ? frame.control1.x : frame.control1.x - 25;
    const horizontalRight = reverse ? frame.control1.x + 25 : frame.control1.x + 1;
    if (horizontalRight > horizontalLeft) {
      const rotation = Math.atan2(frame.touch.x - frame.control1.x,
        frame.control1.y - frame.touch.y) * 180 / Math.PI;
      const colors = reverse
        ? [ReaderCurlVisualPolicy.FRONT_SHADOW_DARK_ARGB, 0x00000000]
        : [0x00000000, ReaderCurlVisualPolicy.FRONT_SHADOW_DARK_ARGB];
      this.drawGradientRect(canvas, rotation, frame.control1.x, frame.control1.y,
        horizontalLeft, frame.control1.y - diagonal, horizontalRight - horizontalLeft,
        diagonal, colors, true);
    }
    canvas.restore();
    // 垂直楔形
    canvas.save();
    canvas.clipPath(paths.frontShadowVertical, drawing.ClipOp.INTERSECT, true);
    const verticalTop = reverse ? frame.control2.y : frame.control2.y - 25;
    const verticalBottom = reverse ? frame.control2.y + 25 : frame.control2.y + 1;
    if (verticalBottom > verticalTop) {
      const rotation = Math.atan2(frame.control2.y - frame.touch.y,
        frame.control2.x - frame.touch.x) * 180 / Math.PI;
      const colors = reverse
        ? [ReaderCurlVisualPolicy.FRONT_SHADOW_DARK_ARGB, 0x00000000]
        : [0x00000000, ReaderCurlVisualPolicy.FRONT_SHADOW_DARK_ARGB];
      this.drawGradientRect(canvas, rotation, frame.control2.x, frame.control2.y,
        0, verticalTop, width, verticalBottom - verticalTop, colors, false);
    }
    canvas.restore();
    canvas.restore();
  }

  /**
   * 在 (rotateX, rotateY) 处旋转 degrees 后画一个线性渐变矩形。
   *
   * `horizontal` 为真时渐变沿 x（左右），否则沿 y（上下）；上游对应
   * `Brush.horizontalGradient` / `Brush.verticalGradient`，色标位置一致。
   */
  private drawGradientRect(canvas: drawing.Canvas, degrees: number, rotateX: number,
    rotateY: number, left: number, top: number, rectWidth: number, rectHeight: number,
    colors: number[], horizontal: boolean): void {
    if (rectWidth <= 0 || rectHeight <= 0) {
      return;
    }
    const startPoint: common2D.Point = horizontal
      ? { x: left, y: top }
      : { x: left, y: top };
    const endPoint: common2D.Point = horizontal
      ? { x: left + rectWidth, y: top }
      : { x: left, y: top + rectHeight };
    canvas.save();
    canvas.rotate(degrees, rotateX, rotateY);
    const brush = new drawing.Brush();
    brush.setShaderEffect(drawing.ShaderEffect.createLinearGradient(startPoint, endPoint,
      colors, drawing.TileMode.CLAMP, null, null));
    canvas.attachBrush(brush);
    canvas.drawRect(left, top, left + rectWidth, top + rectHeight);
    canvas.detachBrush();
    canvas.restore();
  }

  /**
   * 一页：先算版面几何，再逐元素绘制，最后把选区压在最上层。
   * 上游顺序是「先画字，再把选区块压上去」（ReaderCanvasSurface.kt legacySelectionFill 注释）。
   */
  private drawPage(canvas: drawing.Canvas, page: LocalReaderPage, pageIndex: number,
    request: ReaderCanvasDrawRequest, recordGeometry: boolean,
    drawSelection: boolean, reportHandles: boolean = true,
    cachedGeometry?: ReaderCanvasPageGeometry): ReaderCanvasPageGeometry | undefined {
    // Paragraph.paint() 内部会 push 不配对的裁剪层且不恢复：逐框 save/restore 之后
    // 画布栈仍会比进入时多出几层，后面自绘的选区底色/把手就全落在残留 clip 里被裁掉
    // （表现为「drawRect 被调用但一个像素都不落」）。这里记下进入时的栈深，
    // 画选区前统一归位。
    const entrySaveCount = canvas.getSaveCount();
    // 占位页：整屏居中的一行提示，没有正文几何。
    // 对齐上游 centeredReaderMessagePage（ReadBookController.kt:3051-3100）。
    if (page.messageText !== undefined) {
      this.drawMessagePage(canvas, page, request);
      canvas.restoreToCount(entrySaveCount);
      return undefined;
    }
    // 批6：滚动路径传进来的是跨帧缓存的几何（帧无关）；其余路径（翻页/折页）仍现算。
    const geometry = cachedGeometry ?? this.layoutPage(page, pageIndex, request);
    // 只有「手指正在操作的那一页」才把几何记成命中测试的依据。
    // 四页窗口是一次绘制里按 z 序画完的，若每页都覆盖 this.geometry，
    // 最后画的邻页会顶掉当前页的坐标，长按选词就会选到邻页的字符区间，
    // 选区也被画到邻页的平移位置上（表现为「选区跑偏到屏幕外」）。
    if (recordGeometry) {
      this.geometry = geometry;
    }
    // 分层绘制，对齐上游 `ReaderCanvasSurface.kt:2767-2869` 的绘制顺序：
    // 第一层文字背景（色带 + 半高高亮）→ 第二层正文与图片 → 第三层选区 →
    // 第四层下划线（标记下划线 + 规则下划线）。上游把下划线放在 `selectedTextBounds`
    // 之后画，所以选区盖不住下划线；本地原先每个文字框「底色→字形→下划线」一口气画完，
    // 选区最后再压上去，会把下划线整条盖掉。
    for (const box of geometry.boxes) {
      if (box.item !== undefined && box.item.kind === 'text') {
        this.drawTextBoxBackground(canvas, box, request);
      }
    }
    // 文字背景图（气泡图）：上游顺序在「色带之后、字形之前」（textBackgroundBands → textBackgrounds → 正文）。
    // 色块画完再铺气泡，气泡画在字形下面，所以必须整页收集合并成 run 后统一画。
    this.drawTextBackgrounds(canvas, geometry, request);
    // 预览底色画在正文之前（上游 `drawSelectionStylePreview(..., beforeText = true)`
    // 在 `page.elements.forEach` 之前调用）。
    this.drawSelectionStylePreview(canvas, geometry, request, true);
    for (const box of geometry.boxes) {
      if (box.item === undefined) {
        continue;
      }
      if (box.item.kind === 'image') {
        this.drawImageBox(canvas, box, request);
      } else if (box.item.kind === 'roleCast') {
        this.drawRoleCast(canvas, box, request);
      } else if (box.item.kind === 'bgmScene') {
        this.drawBgmScene(canvas, box, request);
      } else {
        this.drawTextBoxText(canvas, box, request);
      }
    }
    // 整页文字下划线：上游把它做成页内元素（ReaderElement.Rule），绘制期只按 bounds 画线
    // （ReaderPageDecorationDrawCache.kt:58-77）。这里同样先看本页有没有分页期定型的
    // rules——有就照它画，没有（老缓存页 / 占位页）才回落到绘制期现算。
    if (geometry.rules.length > 0) {
      for (const ruleBox of geometry.rules) {
        this.drawRuleBox(canvas, ruleBox);
      }
    } else if (request.style.underline) {
      for (const lineBox of geometry.lines) {
        if (lineBox.line !== undefined) {
          this.drawLineUnderline(canvas, lineBox, request);
        }
      }
    }
    // 段落级标记（引用竖线 / 列表圆点）：上游把它们也做成页内元素
    // （ReaderElement.ParagraphMarker），绘制期只按 bounds 与 circular 分支画。
    for (const markerBox of geometry.markers) {
      this.drawMarkerBox(canvas, markerBox);
    }
    canvas.restoreToCount(entrySaveCount);
    if (drawSelection) {
      // 滚动窗口里 current / next / nextPlus 三页都要画高亮；只有 recordGeometry
      // 的那一页（current）回填把手坐标，避免邻页的页内坐标顶掉端点位置。
      this.drawSelection(canvas, geometry, request, reportHandles);
    }
    // 第四层：所有下划线统一压在选区之上。
    for (const box of geometry.boxes) {
      if (box.item !== undefined && box.item.kind === 'text') {
        this.drawTextBoxUnderlines(canvas, box, request);
      }
    }
    // 预览下划线画在正文与正式下划线之后（上游 `styledUnderlines` → `beforeText = false`）。
    this.drawSelectionStylePreview(canvas, geometry, request, false);
    // 第五层：动态着重下划线（朗读中 / 搜索命中的整行），压在标记与高亮下划线之上。
    this.drawEmphasisUnderlines(canvas, geometry, request);
    // 把版面几何交回调用方：滚动窗口要按页登记，供 positionAtScrollWindow 跨页命中。
    return geometry;
  }

  /**
   * 版面：把分页器的行/元素摆成绝对坐标。
   * 这条遍历是绘制与命中测试的唯一来源——不要再另写一套坐标计算，
   * 否则选区高亮会和字形对不上。
   */
  private layoutPage(page: LocalReaderPage, pageIndex: number,
    request: ReaderCanvasDrawRequest): ReaderCanvasPageGeometry {
    const layout = request.layout;
    const columnCount = Math.max(1, layout.columnCount);
    const stride = layout.columnStridePx > 0 ? layout.columnStridePx : layout.bodyWidthPx;
    // 分页器的行高/行距/行内字宽都是 vp，进入绘制统一乘 vpScale 换成 px
    const vp = Math.max(0.0001, layout.vpScale);
    const geometry = new ReaderCanvasPageGeometry();
    geometry.pageIndex = pageIndex;
    const used: number[] = [];
    const lineCount: number[] = [];
    for (let i = 0; i < columnCount; i++) {
      used.push(0);
      lineCount.push(0);
    }
    // 底部对齐的位移是分页产物（见 LocalReaderPage.bottomJustifyGapByColumn 的注释）：
    // 上游在 justifyColumnBottom() 里把位移写进元素坐标，每页带着自己的值定型。
    // 所以先取本页的，页上没有（占位页 / 老缓存页）才回落到 layout 里那份。
    const pageGaps = page.bottomJustifyGapByColumn;
    // 单位：分页器整条链路是 vp（见 LocalReaderPage.bottomJustifyGapByColumn 的注释），
    // 而 layout 那份是 px（ReaderPage 侧已经 vp2px 过）。合并进同一个数组前必须把页内值乘上
    // vpScale，否则位移只有应有的 1/vpScale——密度 3.5 时每行只移 28.6%，末行差出 100px 以上。
    let gaps = layout.bottomJustifyGapByColumn;
    if (pageGaps !== undefined && pageGaps.length > 0) {
      const pageGapsPx: number[] = [];
      for (let index = 0; index < pageGaps.length; index++) {
        pageGapsPx.push((pageGaps[index] ?? 0) * vp);
      }
      gaps = pageGapsPx;
    }
    // 标题页垂直居中（上游 titlePageCenterVertical，`ReaderPaginator.kt:369-389`）：
    // 页成型后按「整页内容高度」算一次平移量，把元素整体下移半个剩余高度。
    const centerVertical = page.centerVertical === true;
    const centerOffset = centerVertical ? this.pageCenterOffset(page, request) : 0;
    for (let index = 0; index < page.lines.length; index++) {
      const line = page.lines[index];
      const column = page.lineColumns.length > index ? page.lineColumns[index] : 0;
      const safeColumn = Math.min(columnCount - 1, Math.max(0, column));
      const columnGap = gaps.length > safeColumn ? (gaps[safeColumn] ?? 0) : layout.bottomJustifyGapPx;
      const top = layout.originYpx + centerOffset + used[safeColumn] + line.verticalSpaceBefore * vp +
        columnGap * lineCount[safeColumn];
      const left = layout.originXpx + safeColumn * stride;
      const lineBox = new ReaderCanvasLineBox();
      lineBox.line = line;
      lineBox.lineIndex = index;
      lineBox.left = left;
      lineBox.top = top;
      lineBox.heightPx = Math.max(1, line.height * vp);
      geometry.lines.push(lineBox);
      // 标题行水平居中：上游在排版期就把对齐折进 bounds.left
      // （`ReaderPaginator.kt:870`），这里同样在版面阶段算好起点。
      const titleCentered = line.titleAlign === 1;
      // 段落级富文本：首行缩进与对齐都在排版期折进 x 起点（上游 `ReaderPaginator.kt:841` 的
      // `val indent = if (lineIndex == 0) indentWidth else paragraph.restLineIndentWidthPx`
      // 与 `:872-874` 的 `columnLeft() + indent + when(alignment)`）。
      const lineIndentPx = (line.firstLineMarginVp ?? 0) * vp;
      const lineAlign = line.alignment ?? -1;
      let lineAlignPx = 0;
      if (lineAlign === 1 || lineAlign === 2) {
        const columnWidthPx = columnCount > 1 ? stride : layout.bodyWidthPx;
        const availablePx = Math.max(0, columnWidthPx - lineIndentPx);
        const naturalWidthPx = line.contentWidth * vp;
        const residualPx = Math.max(0, availablePx - naturalWidthPx);
        lineAlignPx = lineAlign === 1 ? residualPx / 2 : residualPx;
      }
      let cursor = left + lineIndentPx + lineAlignPx;
    if ((line.alignment ?? -1) !== -1) {
      const firstText = line.items.length > 0 ? line.items[0].value : '';
;
    }
      for (let itemIndex = 0; itemIndex < line.items.length; itemIndex++) {
        const item = line.items[itemIndex];
        const nextItem: LocalReaderLineItem | undefined =
          itemIndex + 1 < line.items.length ? line.items[itemIndex + 1] : undefined;
        const box = new ReaderCanvasItemBox();
        box.item = item;
        box.lineIndex = index;
        box.itemIndex = itemIndex;
        box.left = cursor;
        box.lineTop = top;
        if (item.kind === 'image') {
          box.widthPx = Math.max(1, item.width * vp);
          box.heightPx = Math.max(1, item.height * vp);
          box.top = top + Math.max(0, (line.height * vp - box.heightPx) / 2);
          // 块级图片水平对齐：上游在排版期就把 x 定死
          // （`ReaderPaginator.kt:651-654 addImage()`），本地在版面阶段换算成 box.left。
          // 对齐档来自书级 imageStyle 的 LEFT / RIGHT（`LegacyReaderChapterPaginator.kt:154-159`）。
          const imageAlign = item.imageAlignment;
          if (imageAlign !== undefined && imageAlign !== 1) {
            const columnWidthPx = columnCount > 1 ? stride : layout.bodyWidthPx;
            if (imageAlign === 0) {
              box.left = left;
            } else if (imageAlign === 2) {
              box.left = left + Math.max(0, columnWidthPx - box.widthPx);
            }
          }
        } else if (item.kind === 'roleCast' || item.kind === 'bgmScene') {
          // 胶囊：宽高在分页期定死（CastCapsuleGeometry 量的），这里只换单位并垂直居中于行盒。
          // 上游 `ReaderPaginator.kt:980-1016` 的 capTop = y + (actualLineHeight - item.heightPx) / 2f。
          box.widthPx = Math.max(1, item.width * vp);
          box.heightPx = Math.max(1, item.height * vp);
          box.top = top + Math.max(0, (line.height * vp - box.heightPx) / 2);
        } else {
          // 行内拉伸：分页器的 justifyGap 是老 Span 路径「每个字形之后」补的间距
          // （getReaderGlyphGapAfter）。Paragraph 的 letterSpacing 正是逐字形加的，
          // 且最后一个字形之后的间距不计入绘制范围，所以叠进 letterSpacing 与老路径等价。
          const extraSpacingPx = line.justifyGap > 0 && !item.leadingIndent ? line.justifyGap * vp : 0;
          box.extraSpacingPx = extraSpacingPx;
          // HTML 块按词边界对齐：这段宽度落在空格自己身上，不摊给每个字间隙
          // （上游 `addInlineParagraph` 的 `expandedWordSpace`，`ReaderPaginator.kt:918`）。
          const wordExtraPx = line.wordSpaceExtra > 0 && item.value === ' '
            ? line.wordSpaceExtra * vp : 0;
          box.widthPx = Math.max(1, item.width * vp +
            extraSpacingPx * Math.max(0, item.value.length - 1) + wordExtraPx);
          const built = this.getParagraph(item.value, this.itemTextStyle(request, item), box.widthPx,
            extraSpacingPx, this.itemStyleRanges(request, item));
          // 建好的段落挂回 box，绘制四条路径直接复用（#1010）。
          box.paragraph = built;
          const builtHeight = built !== undefined ? built.heightPx : line.height * vp;
          box.top = top + Math.max(0, (line.height * vp - builtHeight) / 2);
          box.heightPx = builtHeight;
          // 标题行水平居中：上游在排版期就把对齐折进 bounds.left（`ReaderPaginator.kt:870`）。
          if (titleCentered) {
            const columnWidthPx = columnCount > 1 ? stride : layout.bodyWidthPx;
            box.left = left + Math.max(0, (columnWidthPx - box.widthPx) / 2);
          }
        }
        geometry.boxes.push(box);
        // 行内推进：leadingIndent 与末项之后不加 justifyGap（对齐 getReaderLineGapAfter）
        const gap = !item.leadingIndent && nextItem !== undefined && !nextItem.leadingIndent
          ? line.justifyGap : 0;
        const wordCursorExtra = line.wordSpaceExtra > 0 && item.value === ' '
          ? line.wordSpaceExtra : 0;
        if ((line.alignment ?? -1) !== -1) {
;
        }
        cursor += (item.width + gap + wordCursorExtra) * vp;
      }
      // 段落级标记：分页器已按行定型（LocalReaderMarker 记 x/上下端/粗细/是否圆形），
      // 这里只把 vp 换成 px 并挂到该行的行盒上，对齐上游 ParagraphMarker 的 bounds。
      const lineMarkers = line.markers;
      if (lineMarkers !== undefined) {
        for (const marker of lineMarkers) {
          const markerBox = new ReaderCanvasMarkerBox();
          markerBox.xPx = lineBox.left + marker.xVp * vp;
          markerBox.topPx = lineBox.top + marker.yVp * vp;
          markerBox.bottomPx = lineBox.top + marker.bottomVp * vp;
          markerBox.sizePx = Math.max(1, marker.sizeVp * vp);
          // 0 表示「装饰未指定颜色」，用正文色兜底：上游 `ReaderPaginator.kt:876` 的
          // `markerColorArgb ?: 0xff000000` 之所以等价于正文色，是因为它的 markerColorArgb
          // 取自已合并样式（含正文色）。本地 inlineStyle 不含正文色，故在此兜底。
          markerBox.colorArgb = marker.colorArgb !== 0 ? marker.colorArgb : request.style.colorArgb;
          markerBox.circular = marker.circular;
          geometry.markers.push(markerBox);
        }
      }
      if ((line.alignment ?? -1) !== -1 || (line.markers !== undefined && line.markers.length > 0)) {
;
      }
      used[safeColumn] += (line.verticalSpaceBefore + line.height + line.paragraphSpacingAfter) * vp;
      lineCount[safeColumn] = lineCount[safeColumn] + 1;
    }
    // 直线元素：分页器已按行定型（LocalReaderRule 记 lineIndex + 起止 + 偏移），
    // 这里只把 vp 换成 px 并挂到那一行的行盒上。对齐上游 ReaderElement.Rule 的 bounds。
    const pageRules = page.rules;
    if (pageRules !== undefined) {
      for (const rule of pageRules) {
        const lineBox = geometry.lines[rule.lineIndex];
        if (lineBox === undefined) {
          continue;
        }
        const ruleBox = new ReaderCanvasRuleBox();
        ruleBox.left = lineBox.left + rule.startVp * vp;
        ruleBox.right = lineBox.left + rule.endVp * vp;
        ruleBox.y = lineBox.top + lineBox.heightPx + rule.offsetVp * vp;
        ruleBox.colorArgb = rule.colorArgb;
        ruleBox.widthPx = Math.max(1, rule.widthVp * vp);
        ruleBox.dashIntervals = rule.dashed
          ? [Math.max(0.1, rule.dashOnVp * vp), Math.max(0.1, rule.dashOffVp * vp)]
          : [];
        geometry.rules.push(ruleBox);
      }
    }
    return geometry;
  }

  /**
   * 画一条页内直线元素（对齐上游 `ReaderRuleDrawCommand.draw`）：
   * 颜色、粗细、虚实全部来自元素本身，不看当前样式。
   */
  private drawRuleBox(canvas: drawing.Canvas, ruleBox: ReaderCanvasRuleBox): void {
    const pen = new drawing.Pen();
    pen.setColor(readerCanvasColor(ruleBox.colorArgb));
    pen.setStrokeWidth(Math.max(1, ruleBox.widthPx));
    pen.setAntiAlias(true);
    if (ruleBox.dashIntervals.length >= 2) {
      pen.setPathEffect(drawing.PathEffect.createDashPathEffect(ruleBox.dashIntervals, 0));
    }
    canvas.attachPen(pen);
    canvas.drawLine(ruleBox.left, ruleBox.y, ruleBox.right, ruleBox.y);
    canvas.detachPen();
  }

  /**
   * 画一个段落级标记（对齐上游 `ReaderCanvasSurface.kt:2074-2086`）：
   * `circular` 走 `drawCircle(半径 = strokeWidthPx / 2f, 圆心 = bounds.left/top)`，
   * 否则走 `drawLine(bounds.left/top → bounds.right/bottom)`——竖线即同 x 的上下两点。
   */
  private drawMarkerBox(canvas: drawing.Canvas, markerBox: ReaderCanvasMarkerBox): void {
    if (markerBox.circular) {
      const brush = new drawing.Brush();
      brush.setColor(readerCanvasColor(markerBox.colorArgb));
      brush.setAntiAlias(true);
      canvas.attachBrush(brush);
      canvas.drawCircle(markerBox.xPx, markerBox.topPx, markerBox.sizePx);
      canvas.detachBrush();
      return;
    }
    const pen = new drawing.Pen();
    pen.setColor(readerCanvasColor(markerBox.colorArgb));
    pen.setStrokeWidth(markerBox.sizePx);
    pen.setAntiAlias(true);
    canvas.attachPen(pen);
    canvas.drawLine(markerBox.xPx, markerBox.topPx, markerBox.xPx, markerBox.bottomPx);
    canvas.detachPen();
  }

  /**
   * 行下划线（老路径）：只在页对象没有 `rules` 时使用——即进程内老缓存页。
   * 有 `rules` 的页一律走 `drawRuleBox`，线段由分页期定型。
   */
  private drawLineUnderline(canvas: drawing.Canvas, lineBox: ReaderCanvasLineBox,
    request: ReaderCanvasDrawRequest): void {
    const line = lineBox.line;
    if (line === undefined || line.imageOnly) {
      return;
    }
    // 空行（富文本块里的 BlankLine，items 为空）不画下划线：
    // 上游 addPageUnderline 在 `elements.size <= underlineElementStart` 时直接 return，
    // 而空行只追加了一个 Spacer，没有文字元素包围盒。
    if (line.items.length === 0) {
      return;
    }
    // 上游 addPageUnderline 不判标题：标题段与正文段走同一个 addParagraph 分支，
    // `ReaderPaginator.kt:609` 一样追加 Rule，所以这里也不排除标题行。
    const layout = request.layout;
    const vp = Math.max(0.0001, layout.vpScale);
    const lineEnd = request.style.underlineExtend
      ? layout.bodyWidthPx
      : Math.max(0, Math.min(layout.bodyWidthPx, line.contentWidth * vp));
    const underlineY = lineBox.top + lineBox.heightPx + request.style.underlineOffsetPx;
    const pen = new drawing.Pen();
    pen.setColor(readerCanvasColor(request.style.underlineColorArgb));
    pen.setStrokeWidth(Math.max(1, request.style.underlineWidthPx));
    pen.setAntiAlias(true);
    if (request.style.dashIntervals.length >= 2) {
      pen.setPathEffect(drawing.PathEffect.createDashPathEffect(request.style.dashIntervals, 0));
    }
    canvas.attachPen(pen);
    canvas.drawLine(lineBox.left, underlineY, lineBox.left + lineEnd, underlineY);
    canvas.detachPen();
  }

  /**
   * 文字元素的第一层：高亮规则的色带与标记的半高底色，都在字形之下。
   * 上游把这批底色整页铺完再画正文（`textBackgroundBands` → `halfHighlights` → 正文），
   * 逐框画也没问题——它们本来就都落在字形下缘以下。
   */
  /**
   * 取元素段落：优先用排版期挂在 box 上的那份（#1010）。
   *
   * 回落分支必须留：`drawPage` 拿到 cachedGeometry 时不会重新 `layoutPage`，
   * 而 `scrollDrawGeometry` 里的几何也可能是上一帧留下的（box.paragraph 有值，
   * 但样式已变时它会被 `scrollGeometryKey` 整体清掉，不会读到旧样式）。
   * 占位页走 `drawMessagePage`，根本不进这里。
   */
  private boxParagraph(box: ReaderCanvasItemBox, request: ReaderCanvasDrawRequest,
    item: LocalReaderLineItem): ReaderCanvasParagraph | undefined {
    if (box.paragraph !== undefined) {
      return box.paragraph;
    }
    return this.getParagraph(item.value, this.itemTextStyle(request, item), box.widthPx,
      box.extraSpacingPx, this.itemStyleRanges(request, item));
  }

  /**
   * 该元素是否落在当前选区内（上游 `ReaderSelection.contains`）。
   *
   * 标题元素不参与：标题字符不在正文坐标里（`startPosition/endPosition` 都是 0），
   * 套用正文选区会误命中——这与 `itemStyleRanges` 对标题返回空是同一口径。
   */
  private selectionHits(item: LocalReaderLineItem, request: ReaderCanvasDrawRequest): boolean {
    if (request.selectionStart < 0 || request.selectionEnd <= request.selectionStart) {
      return false;
    }
    if (item.titleFontScale !== undefined) {
      return false;
    }
    return item.startPosition < request.selectionEnd && item.endPosition > request.selectionStart;
  }

  /** 预览期该元素是否要剔掉原有底色与下划线（上游 `withoutSelectionDecorations`）。 */
  private suppressSelectionDecorations(item: LocalReaderLineItem,
    request: ReaderCanvasDrawRequest): boolean {
    return request.selectionPreviewing && this.selectionHits(item, request);
  }

  private drawTextBoxBackground(canvas: drawing.Canvas, box: ReaderCanvasItemBox,
    request: ReaderCanvasDrawRequest): void {
    const item = box.item;
    if (item === undefined) {
      return;
    }
    const built = this.boxParagraph(box, request, item);
    if (built === undefined) {
      return;
    }
    // 预览期命中元素先剔掉原有底色：上游 `withoutSelectionDecorations` 把
    // `backgroundArgb` 置空，再由 `drawSelectionStylePreview` 按待选样式重铺，
    // 否则旧标记底色会和预览底色叠成两层。
    if (this.suppressSelectionDecorations(item, request)) {
      return;
    }
    this.drawBackgroundBands(canvas, item, built, box.left, box.top, request);
    this.drawMarkingBackgrounds(canvas, item, built, box.left, box.top, request);
  }

  /** 文字元素的第二层：字形本身。 */
  private drawTextBoxText(canvas: drawing.Canvas, box: ReaderCanvasItemBox,
    request: ReaderCanvasDrawRequest): void {
    const item = box.item;
    if (item === undefined) {
      return;
    }
    const built = this.boxParagraph(box, request, item);
    if (built === undefined) {
      return;
    }
    // 预览期命中元素改字色（上游 `ReaderCanvasSurface.kt:2799-2801`：
    // `selectionPreviewStyle.textColor ?: page.previewBaseTextColor(e)`）。
    // 未配字色时回落元素自身样式色，等价 `previewBaseTextColor`。
    let paintBuilt = built;
    // 链接段取强调色并加下划线（上游 `ReaderPage.kt:260` 的 `resolvedColorArgb`
    // 与 `:263` 的 `drawsLinkUnderline`，绘制期落在
    // `ReaderCanvasSurface.kt:2805-2806` 的 `paint.color` / `paint.isUnderlineText`）。
    // 链接段自带 `link`，逐片段覆盖即可，不影响同段其余文字。
    if (item.link !== undefined && item.value.length > 0 && !request.selectionPreviewing) {
      const linkStyle = this.itemTextStyle(request, item);
      const linkOverride = new ReaderCanvasStyle();
      linkOverride.colorArgb = request.accentColorArgb;
      linkOverride.fontFamilies = linkStyle.fontFamilies;
      linkOverride.fontSizePx = linkStyle.fontSizePx;
      linkOverride.fontWeight = linkStyle.fontWeight;
      linkOverride.italic = linkStyle.italic;
      linkOverride.letterSpacingPx = linkStyle.letterSpacingPx;
      const linkRanges: ReaderCanvasStyleRange[] = [];
      const linkRange = new ReaderCanvasStyleRange();
      linkRange.start = 0;
      linkRange.end = item.value.length;
      linkRange.decoration = 1;
      linkRange.decorationArgb = request.accentColorArgb;
      linkRanges.push(linkRange);
      const linkBuilt = this.getParagraph(item.value, linkOverride, box.widthPx,
        box.extraSpacingPx, linkRanges);
      if (linkBuilt !== undefined) {
        paintBuilt = linkBuilt;
      }
    }
    if (request.selectionPreviewing && this.selectionHits(item, request) &&
      request.selectionPreviewStyle.textColorArgb !== 0) {
      const previewStyle = this.itemTextStyle(request, item);
      const colorOverride = new ReaderCanvasStyle();
      colorOverride.colorArgb = request.selectionPreviewStyle.textColorArgb;
      colorOverride.fontFamilies = previewStyle.fontFamilies;
      colorOverride.fontSizePx = previewStyle.fontSizePx;
      colorOverride.fontWeight = previewStyle.fontWeight;
      colorOverride.italic = previewStyle.italic;
      colorOverride.letterSpacingPx = previewStyle.letterSpacingPx;
      // 不传样式区间：上游是 `paint.color = 预览色` 整段覆盖，逐字符的字色区间
      // 会把它压回去，预览就看不见了；装饰（底色/下划线）已在上面被剔除，
      // 这里不传区间不会漏画东西。
      const rebuilt = this.getParagraph(item.value, colorOverride, box.widthPx, box.extraSpacingPx);
      if (rebuilt !== undefined) {
        paintBuilt = rebuilt;
      }
    }
    this.drawTextShadow(canvas, box, request, item, built);
    // Paragraph.paint 会改动 canvas 的画笔/裁剪状态且不恢复，
    // 后面还要用同一块画布画选区，所以这里必须 save/restore 兜住。
    canvas.save();
    paintBuilt.paragraph.paint(canvas, box.left, box.top);
    canvas.restore();
  }

  /**
   * 文字阴影（上游 `AndroidReaderTextShaper.kt:40` 的
   * `Paint.setShadowLayer(radius, dx, dy, color)`）。
   *
   * 为什么不用 `text.TextShadow`：`@ohos.graphics.text.d.ts` 的
   * `TextShadow.point` 注释写明横纵坐标都必须 ≥ 0，而上游允许负偏移
   * （本地设置范围也是 -50..50）。所以改成「整层滤镜」：
   *
   * 1. `canvas.saveLayer(rect, brush)` 开一层离屏；
   * 2. 层内先 `translate(dx, dy)` 再画一遍正文——负偏移天然支持；
   * 3. `restoreToCount` 时 brush 生效：`colorFilter(SRC_IN)` 把整层像素染成
   *    阴影色（保留字形的 alpha 轮廓），`maskFilter(blur)` 把它模糊。
   *
   * 模糊 sigma 按 Android `Paint.setShadowLayer` 的原式换算：
   * `sigma = radius * 0.57735 + 0.5`（Skia 的 `BlurMaskFilter` 口径）。
   */
  private drawTextShadow(canvas: drawing.Canvas, box: ReaderCanvasItemBox,
    request: ReaderCanvasDrawRequest, item: LocalReaderLineItem, built: ReaderCanvasParagraph): void {
    const style = this.itemTextStyle(request, item);
    if (!style.shadow || style.shadowRadiusPx <= 0) {
      return;
    }
    const sigma = Math.max(0.1, style.shadowRadiusPx * 0.57735 + 0.5);
    const brush = new drawing.Brush();
    brush.setAntiAlias(true);
    brush.setColorFilter(drawing.ColorFilter.createBlendModeColorFilter(
      readerCanvasColor(style.shadowColorArgb), drawing.BlendMode.SRC_IN));
    brush.setMaskFilter(drawing.MaskFilter.createBlurMaskFilter(drawing.BlurType.NORMAL, sigma));
    // 图层矩形要兜住模糊外扩与偏移，否则 restore 时被裁掉一半阴影。
    const padPx = sigma * 3 + Math.abs(style.shadowDxPx) + Math.abs(style.shadowDyPx) + 2;
    const layerRect: common2D.Rect = {
      left: box.left - padPx,
      top: box.top - padPx,
      right: box.left + box.widthPx + padPx,
      bottom: box.top + box.heightPx + padPx
    };
    const layerSaveCount = canvas.saveLayer(layerRect, brush);
    canvas.translate(style.shadowDxPx, style.shadowDyPx);
    built.paragraph.paint(canvas, box.left, box.top);
    canvas.restoreToCount(layerSaveCount);
  }

  /**
   * 选区样式预览（上游 `ReaderCanvasSurface.kt:2889-2930`
   * `drawSelectionStylePreview(style, bounds, beforeText)`）。
   *
   * `beforeText = true`：画在正文之前——铺待选样式的底色，荧光（decoration 7）画行盒下半截；
   * `beforeText = false`：画在正文之后——按下划线口径画线（实线/虚线/波浪/双线/删除线），
   * 线型与偏移复用 `drawOneStyledUnderline`，与正式标记的观感完全一致。
   *
   * 字色不在这里改：`drawTextBoxText` 会按 `previewStyle.textColorArgb` 重建段落。
   */
  private drawSelectionStylePreview(canvas: drawing.Canvas, geometry: ReaderCanvasPageGeometry,
    request: ReaderCanvasDrawRequest, beforeText: boolean): void {
    if (!request.selectionPreviewing) {
      return;
    }
    const style = request.selectionPreviewStyle;
    const vp = Math.max(0.0001, request.layout.vpScale);
    const drawFill = beforeText && (style.backgroundArgb !== 0 || style.decoration === 7);
    const drawLine = !beforeText && style.decoration !== 0 && style.decoration !== 7;
    if (!drawFill && !drawLine) {
      return;
    }
    const brush = new drawing.Brush();
    for (const box of geometry.boxes) {
      const item = box.item;
      if (item === undefined || item.kind !== 'text') {
        continue;
      }
      if (!this.selectionHits(item, request)) {
        continue;
      }
      const built = this.boxParagraph(box, request, item);
      if (built === undefined) {
        continue;
      }
      const start = Math.max(request.selectionStart, item.startPosition);
      const end = Math.min(request.selectionEnd, item.endPosition);
      if (end <= start) {
        continue;
      }
      const boxes = built.paragraph.getRectsForRange(
        { start: start - item.startPosition, end: end - item.startPosition },
        text.RectWidthStyle.TIGHT,
        text.RectHeightStyle.TIGHT
      );
      for (const rectBox of boxes) {
        const startX = box.left + rectBox.rect.left;
        const endX = box.left + rectBox.rect.right;
        if (endX <= startX) {
          continue;
        }
        const boxTop = box.top + rectBox.rect.top;
        const boxBottom = box.top + rectBox.rect.bottom;
        if (drawFill) {
          if (style.backgroundArgb !== 0) {
            brush.setColor(readerCanvasColor(style.backgroundArgb));
            canvas.attachBrush(brush);
            canvas.drawRect(startX, boxTop, endX, boxBottom);
            canvas.detachBrush();
          }
          if (style.decoration === 7) {
            // 荧光：把行盒下半截整块填成待选颜色（上游 `ReaderHalfHighlightDrawCommand`）
            brush.setColor(readerCanvasColor(style.decorationArgb));
            canvas.attachBrush(brush);
            canvas.drawRect(startX, boxTop + (boxBottom - boxTop) * 0.5, endX, boxBottom);
            canvas.detachBrush();
          }
          continue;
        }
        const previewRange = new ReaderCanvasStyleRange();
        previewRange.decoration = style.decoration;
        previewRange.decorationArgb = style.decorationArgb;
        previewRange.underlineWidthVp = style.underlineWidthVp;
        previewRange.underlineOffsetVp = style.underlineOffsetVp;
        this.drawOneStyledUnderline(canvas, previewRange, startX, endX, boxTop, boxBottom, vp);
      }
    }
  }

  /**
   * 文字元素的第四层：标记下划线 + 高亮规则下划线。
   * 上游在选区之后画（`dynamicEmphasisUnderlineRuns` → `contentRules` → `styledUnderlines`），
   * 所以即使整段被选中，下划线仍然清晰可见。
   */
  /**
   * 动态着重下划线：整行一条线。
   *
   * 上游 `ReaderEmphasisUnderlineRun.kt`：按 `(bounds.top, bounds.bottom)` 把一页的
   * Text 元素分行，命中只决定「哪一行要划线」，线的范围始终是整行
   * （`startPx = line.minOf { it.bounds.left }`、`endPx = line.maxOf { it.bounds.right }`、
   * `yPx = line.maxOf { it.bounds.bottom } - style.bottomOffsetPx`）。
   */
  private drawEmphasisUnderlines(canvas: drawing.Canvas, geometry: ReaderCanvasPageGeometry,
    request: ReaderCanvasDrawRequest): void {
    const style = request.style;
    if (!style.emphasisUnderline || request.emphasisUnderlineRanges.length === 0) {
      return;
    }
    const pen = new drawing.Pen();
    pen.setColor(readerCanvasColor(style.emphasisUnderlineColorArgb));
    pen.setStrokeWidth(Math.max(1, style.emphasisUnderlineWidthPx));
    pen.setAntiAlias(true);
    for (const lineBox of geometry.lines) {
      let left = Number.POSITIVE_INFINITY;
      let right = Number.NEGATIVE_INFINITY;
      let bottom = Number.NEGATIVE_INFINITY;
      let hit = false;
      for (const box of geometry.boxes) {
        const item = box.item;
        if (item === undefined || item.kind !== 'text' || box.lineIndex !== lineBox.lineIndex) {
          continue;
        }
        left = Math.min(left, box.left);
        right = Math.max(right, box.left + box.widthPx);
        bottom = Math.max(bottom, box.top + box.heightPx);
        if (!hit) {
          for (const range of request.emphasisUnderlineRanges) {
            if (range.start < item.endPosition && range.end > item.startPosition) {
              hit = true;
              break;
            }
          }
        }
      }
      if (!hit || right <= left) {
        continue;
      }
      const y = bottom - style.emphasisUnderlineBottomOffsetPx;
      canvas.attachPen(pen);
      canvas.drawLine(left, y, right, y);
      canvas.detachPen();
    }
  }

  private drawTextBoxUnderlines(canvas: drawing.Canvas, box: ReaderCanvasItemBox,
    request: ReaderCanvasDrawRequest): void {
    const item = box.item;
    if (item === undefined) {
      return;
    }
    const built = this.boxParagraph(box, request, item);
    if (built === undefined) {
      return;
    }
    // 预览期命中元素剔掉原有下划线（上游 `withoutSelectionDecorations` 把 `underline`
    // 置空），改由 `drawSelectionStylePreview(beforeText = false)` 按待选样式重画。
    if (this.suppressSelectionDecorations(item, request)) {
      return;
    }
    this.drawMarkingUnderlines(canvas, item, built, box.left, box.top, request);
    this.drawStyledUnderlines(canvas, item, built, box.left, box.top, request);
  }

  /**
   * 占位页：把一行提示画在正文区正中。
   *
   * 上游 `centeredReaderMessagePage` 用 `StaticLayout` 单段，`blockTop =
   * contentTop + ((contentBottom - contentTop - layout.height) / 2f).coerceAtLeast(0f)`
   * 且逐行横向居中（`ReadBookController.kt:3080-3095`）。
   */
  private drawMessagePage(canvas: drawing.Canvas, page: LocalReaderPage,
    request: ReaderCanvasDrawRequest): void {
    const text = page.messageText;
    if (text === undefined || text.length === 0) {
      return;
    }
    const layout = request.layout;
    const built = this.getParagraph(text, request.style, layout.bodyWidthPx, 0, []);
    if (built === undefined) {
      return;
    }
    const top = layout.originYpx +
      Math.max(0, (layout.bodyHeightPx - built.heightPx) / 2);
    // 上游逐行 `x = contentLeft + ((contentWidth - lineWidth) / 2f)`，单行时等价于整行横向居中
    const lineWidth = built.paragraph.getLongestLine();
    const left = layout.originXpx + Math.max(0, (layout.bodyWidthPx - lineWidth) / 2);
    canvas.save();
    built.paragraph.paint(canvas, left, top);
    canvas.restore();
  }

  /** 图片元素：解不开时画灰底占位（上游 Color.Gray.copy(alpha = .18f)）。 */
  private drawImageBox(canvas: drawing.Canvas, box: ReaderCanvasItemBox,
    request: ReaderCanvasDrawRequest): void {
    const item = box.item;
    if (item === undefined) {
      return;
    }
    const pixelMap = this.imageCache.get(
      ReaderCanvasRenderer.imageCacheKey(item.value, box.widthPx, box.heightPx));
    if (pixelMap === undefined) {
      const brush = new drawing.Brush();
      brush.setColor(readerCanvasColor(request.style.imagePlaceholderArgb));
      canvas.attachBrush(brush);
      canvas.drawRect(box.left, box.top, box.left + box.widthPx, box.top + box.heightPx);
      canvas.detachBrush();
      return;
    }
    // 绘制期按**实际位图**重算几何，对齐上游 `ReaderImageDrawLayout.forElement`
    // （core/model/ReaderImageDrawLayout.kt）：分页期只按测量期的长宽比预留行盒，
    // 位图真实长宽比可能与之不同（测量期拿不到图、或图是后来才加载的）。
    // 直接按 box 铺满会把图画变形——上游从不用测量值决定绘制矩形。
    const layout = ReaderCanvasRenderer.imageDrawLayout(item, box, pixelMap);
    const rect: common2D.Rect = {
      left: layout.leftPx,
      top: layout.topPx,
      right: layout.leftPx + layout.widthPx,
      bottom: layout.topPx + layout.heightPx
    };
    canvas.drawImageRect(pixelMap, rect);
  }

  /**
   * 图片绘制几何，对齐上游 `ReaderImageDrawLayout`（`core/model/ReaderImageDrawLayout.kt`）。
   *
   * - 行内图（`inline`）走 `inlineCell`：宽恒等于行盒里的那个字符格，高按**实际位图**长宽比换算，
   *   `(container.height - height) / 2` 为负时向上下对称溢出——旧 View 的 `ImageColumn.draw`
   *   就是这么画的，绝不内接留白（内接会让它在测量期长宽比与位图不一致时被画小）。
   * - 整图走 `fitCenter`：按比例内接居中。
   */
  private static imageDrawLayout(item: LocalReaderLineItem, box: ReaderCanvasItemBox,
    pixelMap: image.PixelMap): ReaderCanvasImageDrawLayout {
    const containerWidth = box.widthPx;
    const containerHeight = box.heightPx;
    const info = pixelMap.getImageInfoSync();
    const imageWidth = Math.max(1, Math.round(info.size.width));
    const imageHeight = Math.max(1, Math.round(info.size.height));
    if (item.inlineImage === true) {
      // inlineCell：宽 = 容器宽，高 = 宽 × 位图高/位图宽，垂直居中（可溢出）。
      const height = containerWidth * imageHeight / imageWidth;
      return {
        leftPx: box.left,
        topPx: box.top + (containerHeight - height) / 2,
        widthPx: containerWidth,
        heightPx: height
      };
    }
    // fitCenter：等比内接居中。
    const scale = Math.min(containerWidth / imageWidth, containerHeight / imageHeight);
    const width = imageWidth * scale;
    const height = imageHeight * scale;
    return {
      leftPx: box.left + (containerWidth - width) / 2,
      topPx: box.top + (containerHeight - height) / 2,
      widthPx: width,
      heightPx: height
    };
  }

  /**
   * 胶囊底板：圆角矩形 + 可选自定义底图。对齐上游 `drawCapsuleBackground`
   * （`ReaderCanvasSurface.kt:3206-3235`）。
   *
   * 底色规则与上游一致：样式里给了 `bgColor` 就用它；没给则取前景色、只留 RGB、alpha 固定 34/255
   * （那层薄雾让胶囊在任意纸色上都看得出边界，又不抢正文）。
   */
  private drawCapsuleBackground(canvas: drawing.Canvas, left: number, top: number,
    right: number, bottom: number, style: CastCapsuleStyle, baseArgb: number): void {
    const height = bottom - top;
    if (height <= 0 || right <= left) {
      return;
    }
    const radius = style.cornerPx(height);
    const frame: common2D.Rect = { left: left, top: top, right: right, bottom: bottom };
    const fillArgb = style.bgColor !== 0
      ? style.bgColor
      : ((baseArgb & 0x00FFFFFF) | (34 << 24));
    const brush = new drawing.Brush();
    brush.setColor(readerCanvasColor(fillArgb));
    canvas.attachBrush(brush);
    canvas.drawRoundRect(new drawing.RoundRect(frame, radius, radius));
    canvas.detachBrush();
    if (style.bgImage.length === 0) {
      return;
    }
    const pixelMap = this.bgImageCache.get(style.bgImage);
    if (pixelMap === undefined) {
      // 底图还没解好：底板已经铺上了，这一帧先不带图，不画错。
      return;
    }
    const info = pixelMap.getImageInfoSync();
    const bitmapWidth = info.size.width;
    const bitmapHeight = info.size.height;
    if (bitmapWidth <= 0 || bitmapHeight <= 0) {
      return;
    }
    // 等比铺满居中裁：上游 CastCapsuleImageCache.coverRects 的等价算法。
    const coverScale = Math.max((right - left) / bitmapWidth, (bottom - top) / bitmapHeight);
    const drawnWidth = bitmapWidth * coverScale;
    const drawnHeight = bitmapHeight * coverScale;
    const drawnLeft = left + ((right - left) - drawnWidth) / 2;
    const drawnTop = top + ((bottom - top) - drawnHeight) / 2;
    const destination: common2D.Rect = {
      left: drawnLeft, top: drawnTop,
      right: drawnLeft + drawnWidth, bottom: drawnTop + drawnHeight
    };
    const clip = new drawing.Path();
    clip.addRoundRect(new drawing.RoundRect(frame, radius, radius));
    const saveCount = canvas.getSaveCount();
    canvas.save();
    canvas.clipPath(clip, drawing.ClipOp.INTERSECT, true);
    canvas.drawImageRect(pixelMap, destination,
      new drawing.SamplingOptions(drawing.FilterMode.FILTER_MODE_LINEAR));
    canvas.restoreToCount(saveCount);
  }

  /**
   * 胶囊文字色：底板不透明时按亮度在黑白之间选，否则沿用传入的前景色。
   * 对齐上游 `labelColor`（`ReaderCanvasSurface.kt:3391-3402`）。
   */
  private static castLabelColor(baseArgb: number, style: CastCapsuleStyle): number {
    if (style.bgColor === 0) {
      return baseArgb;
    }
    const backgroundValue = Math.trunc(style.bgColor) >>> 0;
    const alpha = (backgroundValue >>> 24) & 0xFF;
    if (alpha < 128) {
      return baseArgb;
    }
    const backgroundLuma = ((backgroundValue >>> 16) & 0xFF) * 0.299 +
      ((backgroundValue >>> 8) & 0xFF) * 0.587 + (backgroundValue & 0xFF) * 0.114;
    const baseValue = Math.trunc(baseArgb) >>> 0;
    const baseLuma = ((baseValue >>> 16) & 0xFF) * 0.299 +
      ((baseValue >>> 8) & 0xFF) * 0.587 + (baseValue & 0xFF) * 0.114;
    return backgroundLuma > baseLuma ? 0xFF000000 : 0xFFFFFFFF;
  }

  /**
   * 胶囊内文字的段落：字号与颜色由调用方给，字体族跟随正文（上游同样 `Paint(bodyPaint)` 再改字号）。
   */
  private getCastParagraph(value: string, request: ReaderCanvasDrawRequest, colorArgb: number,
    fontSizePx: number, widthPx: number): ReaderCanvasParagraph | undefined {
    if (value.length === 0) {
      return undefined;
    }
    const style = new ReaderCanvasStyle();
    style.colorArgb = colorArgb;
    style.fontFamilies = request.style.fontFamilies;
    style.fontSizePx = fontSizePx;
    style.fontWeight = request.style.fontWeight;
    style.italic = false;
    style.letterSpacingPx = 0;
    return this.getParagraph(value, style, widthPx, 0, []);
  }

  /**
   * 未分配角色的占位图标：头（小圆）+ 肩（下半弧）。
   * 对齐上游 `drawCastPersonIcon`（`ReaderCanvasSurface.kt:3406-3423`）。
   */
  private drawCastPersonIcon(canvas: drawing.Canvas, centerX: number, centerY: number,
    diameter: number, colorArgb: number): void {
    if (diameter <= 0) {
      return;
    }
    const brush = new drawing.Brush();
    brush.setColor(readerCanvasColor(colorArgb));
    brush.setAntiAlias(true);
    canvas.attachBrush(brush);
    const head = new drawing.Path();
    head.addCircle(centerX, centerY - diameter * 0.16, diameter * 0.17);
    canvas.drawPath(head);
    const shoulders = new drawing.Path();
    shoulders.addArc({
      left: centerX - diameter * 0.29,
      top: centerY + diameter * 0.06,
      right: centerX + diameter * 0.29,
      bottom: centerY + diameter * 0.52
    }, 180, 180);
    shoulders.close();
    canvas.drawPath(shoulders);
    canvas.detachBrush();
  }

  /**
   * 变声标记：四根高低不同的圆头竖条（均衡器）。
   * 对齐上游 `drawCastEffectMark`（`ReaderCanvasSurface.kt:3426-3445`）。
   */
  private drawCastEffectMark(canvas: drawing.Canvas, centerX: number, centerY: number,
    width: number, colorArgb: number): void {
    if (width <= 0) {
      return;
    }
    const pen = new drawing.Pen();
    pen.setColor(readerCanvasColor(colorArgb));
    pen.setAntiAlias(true);
    pen.setStrokeWidth(Math.max(1, width * 0.16));
    pen.setCapStyle(drawing.CapStyle.ROUND_CAP);
    const heights: number[] = [0.4, 0.85, 0.55, 1];
    const step = width / heights.length;
    canvas.attachPen(pen);
    for (let index = 0; index < heights.length; index++) {
      const x = centerX - width / 2 + step * (index + 0.5);
      const half = width * (heights[index] ?? 1) / 2;
      canvas.drawLine(x, centerY - half, x, centerY + half);
    }
    canvas.detachPen();
  }

  /**
   * 配乐胶囊：`♪ 声音池名`。对齐上游 `drawBgmScene`（`ReaderCanvasSurface.kt:3241-3268`）。
   */
  private drawBgmScene(canvas: drawing.Canvas, box: ReaderCanvasItemBox,
    request: ReaderCanvasDrawRequest): void {
    const item = box.item;
    if (item === undefined || box.heightPx <= 0 || box.widthPx <= 0) {
      return;
    }
    const style = request.bgmCapsuleStyle;
    const height = box.heightPx;
    const right = box.left + box.widthPx;
    const bottom = box.top + height;
    this.drawCapsuleBackground(canvas, box.left, box.top, right, bottom, style,
      request.castVariantArgb);
    const label = CastCapsuleGeometry.bgmLabel(item.value);
    const fontSizePx = height / CastCapsuleGeometry.HEIGHT_RATIO * CastCapsuleGeometry.TEXT_SCALE;
    const textLeft = box.left + height * CastCapsuleGeometry.PAD_RATIO;
    const built = this.getCastParagraph(label, request,
      ReaderCanvasRenderer.castLabelColor(request.castColorArgb, style), fontSizePx,
      Math.max(1, right - textLeft));
    if (built === undefined) {
      return;
    }
    const top = box.top + Math.max(0, (height - built.heightPx) / 2);
    canvas.save();
    built.paragraph.paint(canvas, textLeft, top);
    canvas.restore();
  }

  /**
   * 角色胶囊：底板 → 头像（或人形占位图标）→ 名字 → 池小字 → 变声标记。
   * 对齐上游 `drawRoleCast`（`ReaderCanvasSurface.kt:3277-3388`）。
   */
  private drawRoleCast(canvas: drawing.Canvas, box: ReaderCanvasItemBox,
    request: ReaderCanvasDrawRequest): void {
    const item = box.item;
    if (item === undefined || box.heightPx <= 0 || box.widthPx <= 0) {
      return;
    }
    const name = item.value;
    const assigned = name.length > 0;
    const style = assigned ? request.roleCapsuleStyle : request.placeholderCapsuleStyle;
    const height = box.heightPx;
    const right = box.left + box.widthPx;
    const bottom = box.top + height;
    this.drawCapsuleBackground(canvas, box.left, box.top, right, bottom, style,
      request.castVariantArgb);
    const centerY = (box.top + bottom) / 2;
    const diameter = style.avatarDiameter(height);
    const avatarLeft = box.left + style.avatarLeft(height);
    const avatarCenterY = centerY + style.avatarCenterOffset(height);
    const textColorArgb = ReaderCanvasRenderer.castLabelColor(request.castColorArgb, style);
    const variantColorArgb = ReaderCanvasRenderer.castLabelColor(request.castVariantArgb, style);
    const textPx = height / CastCapsuleGeometry.HEIGHT_RATIO * CastCapsuleGeometry.TEXT_SCALE;
    if (!assigned) {
      // 未分配：整颗胶囊只画人形图标，一个字都不落。
      this.drawCastPersonIcon(canvas, avatarLeft + diameter / 2, avatarCenterY, diameter,
        variantColorArgb);
      return;
    }
    if (style.showAvatar) {
      this.drawCastAvatar(canvas, item.avatarUri ?? '', avatarLeft, avatarCenterY, diameter,
        style, variantColorArgb, name.substring(0, 1), request);
    }
    const nameBuilt = style.showName
      ? this.getCastParagraph(name, request, textColorArgb, textPx,
        Math.max(1, right - (box.left + CastCapsuleGeometry.textLeftPx(height, style))))
      : undefined;
    if (nameBuilt !== undefined) {
      const nameLeft = box.left + CastCapsuleGeometry.textLeftPx(height, style);
      const nameTop = centerY - nameBuilt.heightPx / 2;
      canvas.save();
      nameBuilt.paragraph.paint(canvas, nameLeft, nameTop);
      canvas.restore();
    }
    const poolLabel = item.voicePoolLabel ?? '';
    if (style.showPool && poolLabel.length > 0) {
      // 名字宽：上游用 name.measureText(e.name)；本地取段落实际行宽（同一把尺子量出来的）。
      const nameWidth = nameBuilt !== undefined ? nameBuilt.paragraph.getLongestLine() : 0;
      const poolPx = textPx * CastCapsuleGeometry.POOL_SCALE;
      const poolBuilt = this.getCastParagraph(poolLabel, request, variantColorArgb, poolPx,
        Math.max(1, right - (box.left + CastCapsuleGeometry.poolLeftPx(height, style, nameWidth))));
      if (poolBuilt !== undefined) {
        const poolLeft = box.left + CastCapsuleGeometry.poolLeftPx(height, style, nameWidth);
        const poolTop = centerY - poolBuilt.heightPx / 2;
        canvas.save();
        poolBuilt.paragraph.paint(canvas, poolLeft, poolTop);
        canvas.restore();
      }
    }
    if (item.voiceEffectMark === true) {
      const badge = height * CastCapsuleGeometry.EFFECT_RATIO;
      this.drawCastEffectMark(canvas, right - height * CastCapsuleGeometry.PAD_RATIO - badge / 2,
        centerY, badge, variantColorArgb);
    }
  }

  /**
   * 头像：有位图画位图（按 `avatarCornerPx` 圆角裁），没有就画首字符圆角底。
   * 对齐上游 `drawRoleCast` 的头像分支（`ReaderCanvasSurface.kt:3299-3345`）。
   */
  private drawCastAvatar(canvas: drawing.Canvas, avatarUri: string, left: number, centerY: number,
    diameter: number, style: CastCapsuleStyle, variantColorArgb: number, initial: string,
    request: ReaderCanvasDrawRequest): void {
    if (diameter <= 0) {
      return;
    }
    const radius = style.avatarCornerPx(diameter);
    const top = centerY - diameter / 2;
    const frame: common2D.Rect = { left: left, top: top, right: left + diameter, bottom: top + diameter };
    const pixelMap = avatarUri.length > 0 ? this.avatarCache.get(avatarUri) : undefined;
    if (pixelMap !== undefined) {
      const clip = new drawing.Path();
      clip.addRoundRect(new drawing.RoundRect(frame, radius, radius));
      const saveCount = canvas.getSaveCount();
      canvas.save();
      canvas.clipPath(clip, drawing.ClipOp.INTERSECT, true);
      canvas.drawImageRect(pixelMap, frame,
        new drawing.SamplingOptions(drawing.FilterMode.FILTER_MODE_LINEAR));
      canvas.restoreToCount(saveCount);
      return;
    }
    // 无位图：半透明圆角底 + 名字首字符（上游 `(variantArgb and 0x00FFFFFF) or (90 shl 24)`）。
    const brush = new drawing.Brush();
    brush.setColor(readerCanvasColor((variantColorArgb & 0x00FFFFFF) | (90 << 24)));
    canvas.attachBrush(brush);
    canvas.drawRoundRect(new drawing.RoundRect(frame, radius, radius));
    canvas.detachBrush();
    const textPx = diameter * 0.55;
    const built = this.getCastParagraph(initial.length > 0 ? initial : '?', request,
      variantColorArgb, textPx, Math.max(1, diameter));
    if (built === undefined) {
      return;
    }
    const lineWidth = built.paragraph.getLongestLine();
    const textLeft = left + Math.max(0, (diameter - lineWidth) / 2);
    const textTop = centerY - built.heightPx / 2;
    canvas.save();
    built.paragraph.paint(canvas, textLeft, textTop);
    canvas.restore();
  }

  /**
   * 预取角色头像（上游 `CastRenderOptions.load` 里 `.take(64).forEach { CastAvatarCache.load(it) }`）。
   * 绘制期只同步读缓存，未命中就画首字符，所以这一步必须在翻页前跑完。
   */
  async prefetchAvatars(uris: string[]): Promise<void> {
    for (const uri of uris) {
      if (uri.length === 0) {
        continue;
      }
      if (this.avatarCache.has(uri) || this.avatarLoading.has(uri)) {
        continue;
      }
      await this.loadAvatar(uri);
    }
  }

  /**
   * 解一张头像：居中裁正方形（上游 `centerSquareCrop`，只裁形状、不打圆角——圆角由胶囊样式定）。
   */
  private async loadAvatar(uri: string): Promise<void> {
    this.avatarLoading.add(uri);
    try {
      const imageSource = image.createImageSource(uri);
      const info = await imageSource.getImageInfo();
      const naturalWidth = Math.max(1, Math.round(info.size.width));
      const naturalHeight = Math.max(1, Math.round(info.size.height));
      const side = Math.min(naturalWidth, naturalHeight);
      const region: image.Region = {
        x: Math.floor((naturalWidth - side) / 2),
        y: Math.floor((naturalHeight - side) / 2),
        size: { width: side, height: side }
      };
      const pixelMap = await imageSource.createPixelMap({
        desiredRegion: region,
        desiredSize: { width: ReaderCanvasRenderer.AVATAR_DECODE_SIDE,
          height: ReaderCanvasRenderer.AVATAR_DECODE_SIDE },
        cropAndScaleStrategy: image.CropAndScaleStrategy.CROP_FIRST
      });
      this.avatarCache.set(uri, pixelMap);
      imageSource.release();
    } catch (error) {
      // 解不开的头像回落首字符，不阻断绘制
      console.warn(`[ReaderCanvas] 头像解码失败: ${error}`);
    } finally {
      this.avatarLoading.delete(uri);
    }
    if (this.avatarCache.size > ReaderCanvasRenderer.AVATAR_CACHE_LIMIT) {
      let firstKey: string = '';
      for (const key of this.avatarCache.keys()) {
        firstKey = key;
        break;
      }
      if (firstKey.length > 0) {
        const dropped = this.avatarCache.get(firstKey);
        this.avatarCache.delete(firstKey);
        dropped?.release();
      }
    }
  }

  /**
   * 文字背景图（气泡图）：整页收集各文字元素里命中背景图规则的矩形，按
   * 「同图 + 同行 + 相邻」合并成 run，再逐 run 按四种 fit 模式绘制。
   * 上游 `ReaderTextBackgroundRun.textBackgroundRuns()`。
   */
  private drawTextBackgrounds(canvas: drawing.Canvas, geometry: ReaderCanvasPageGeometry,
    request: ReaderCanvasDrawRequest): void {
    if (request.highlights.length === 0) {
      return;
    }
    // 收集候选：每个命中区间一段矩形，带图描述；单位都是画布 px。
    const candidates: ReaderTextBackgroundRun[] = [];
    const vpScale = Math.max(0.0001, request.layout.vpScale);
    for (const box of geometry.boxes) {
      if (box.item === undefined || box.item.kind !== 'text') {
        continue;
      }
      const item = box.item;
      const ranges = this.itemStyleRanges(request, item);
      if (ranges.length === 0) {
        continue;
      }
      const built = this.boxParagraph(box, request, item);
      if (built === undefined) {
        continue;
      }
      for (const range of ranges) {
        if (range.bgImage.length === 0) {
          continue;
        }
        const boxes = built.paragraph.getRectsForRange(
          { start: range.start, end: range.end },
          text.RectWidthStyle.TIGHT,
          text.RectHeightStyle.TIGHT
        );
        for (const rectBox of boxes) {
          const run = new ReaderTextBackgroundRun();
          run.image.source = range.bgImage;
          run.image.fit = range.bgImageFit;
          run.image.scale = range.bgImageScale;
          run.image.ninePatchLeft = range.npLeft;
          run.image.ninePatchRight = range.npRight;
          run.image.ninePatchTop = range.npTop;
          run.image.ninePatchBottom = range.npBottom;
          // 规则里的左右偏移是 dp，画布层统一 px
          run.image.lengthOffsetLeftPx = range.bgLengthOffsetLeft * vpScale;
          run.image.lengthOffsetRightPx = range.bgLengthOffsetRight * vpScale;
          run.contentLeft = box.left + rectBox.rect.left;
          run.contentTop = box.top + rectBox.rect.top;
          run.contentRight = box.left + rectBox.rect.right;
          run.contentBottom = box.top + rectBox.rect.bottom;
          run.frameLeft = run.contentLeft;
          run.frameTop = run.contentTop;
          run.frameRight = run.contentRight;
          run.frameBottom = run.contentBottom;
          candidates.push(run);
        }
      }
    }
    if (candidates.length === 0) {
      return;
    }
    const runs = ReaderCanvasRenderer.mergeTextBackgroundRuns(candidates);
    for (const run of runs) {
      const pixelMap = this.bgImageCache.get(run.image.source);
      if (pixelMap === undefined) {
        // 还没解出来就异步补一帧，下一帧重绘后再画，避免首帧空气泡
        if (!this.bgImageLoading.has(run.image.source)) {
          this.loadBackgroundImage(run.image.source);
        }
        continue;
      }
      this.drawTextBackground(canvas, pixelMap, run);
    }
  }

  /** 同图背景矩形合并：同图描述 + 同行（top 差 < 0.5）+ 相邻（间隙 < 1px）。 */
  private static mergeTextBackgroundRuns(runs: ReaderTextBackgroundRun[]): ReaderTextBackgroundRun[] {
    const sorted = runs.slice();
    sorted.sort((a: ReaderTextBackgroundRun, b: ReaderTextBackgroundRun): number => {
      if (Math.abs(a.contentTop - b.contentTop) > 0.5) {
        return a.contentTop - b.contentTop;
      }
      return a.contentLeft - b.contentLeft;
    });
    const merged: ReaderTextBackgroundRun[] = [];
    for (const run of sorted) {
      const previous = merged.length > 0 ? merged[merged.length - 1] : undefined;
      if (previous !== undefined && previous.image.source === run.image.source &&
        previous.image.fit === run.image.fit && previous.image.scale === run.image.scale &&
        previous.image.ninePatchLeft === run.image.ninePatchLeft &&
        previous.image.ninePatchRight === run.image.ninePatchRight &&
        previous.image.ninePatchTop === run.image.ninePatchTop &&
        previous.image.ninePatchBottom === run.image.ninePatchBottom &&
        previous.image.lengthOffsetLeftPx === run.image.lengthOffsetLeftPx &&
        previous.image.lengthOffsetRightPx === run.image.lengthOffsetRightPx &&
        Math.abs(previous.contentTop - run.contentTop) < 0.5 &&
        Math.abs(previous.contentBottom - run.contentBottom) < 0.5 &&
        run.contentLeft - previous.contentRight < 1) {
        previous.contentRight = Math.max(previous.contentRight, run.contentRight);
        previous.frameRight = previous.contentRight;
        previous.frameBottom = Math.max(previous.frameBottom, run.frameBottom);
        continue;
      }
      merged.push(run);
    }
    return merged;
  }

  /**
   * 画一条背景图 run。四种 fit 照上游 `ReaderCanvasSurface.kt drawTextBackground`：
   * 1 内缩居中裁剪 / 2 等比填充居中 / 3 九宫格 / else（0）平铺。
   */
  private drawTextBackground(canvas: drawing.Canvas, pixelMap: image.PixelMap,
    run: ReaderTextBackgroundRun): void {
    const info = pixelMap.getImageInfoSync();
    const bitmapWidth = info.size.width;
    const bitmapHeight = info.size.height;
    if (bitmapWidth <= 0 || bitmapHeight <= 0) {
      return;
    }
    // 拿位图尺寸回填四条切线厚度与中间带高（只对九宫格生效）
    const imageDesc = run.image.withBitmapSize(bitmapWidth, bitmapHeight);
    const scale = imageDesc.sizeFactor();
    const lineHeightPx = run.contentHeight();
    const frameTop = run.contentTop - imageDesc.frameTopPx(lineHeightPx);
    const frameBottom = run.contentBottom + imageDesc.frameBottomPx(lineHeightPx);
    const frameLeft = run.contentLeft - imageDesc.frameLeftPx(lineHeightPx);
    const frameRight = run.contentRight + imageDesc.frameRightPx(lineHeightPx);
    const sampling = new drawing.SamplingOptions(drawing.FilterMode.FILTER_MODE_LINEAR);
    const entrySaveCount = canvas.getSaveCount();
    if (imageDesc.fit === 1) {
      // 等比内缩居中裁剪：图不放大，只按 scale 缩放后居中截取覆盖内容区
      const width = (run.contentRight - run.contentLeft) * scale;
      const height = width * bitmapHeight / bitmapWidth;
      const left = run.contentLeft + (run.contentWidth() - width) / 2;
      const top = run.contentTop + (run.contentHeight() - height) / 2;
      const destination: common2D.Rect = {
        left: left,
        top: top,
        right: left + width,
        bottom: top + height
      };
      canvas.save();
      canvas.clipRect(destination);
      canvas.drawImageRect(pixelMap, destination, sampling);
      canvas.restoreToCount(entrySaveCount);
      return;
    }
    if (imageDesc.fit === 2) {
      // 等比填充居中：放大到刚好盖满内容区，超出部分裁掉
      const fitScale = Math.max(
        run.contentWidth() / bitmapWidth,
        run.contentHeight() / bitmapHeight
      ) * scale;
      const width = bitmapWidth * fitScale;
      const height = bitmapHeight * fitScale;
      const left = run.contentLeft + (run.contentWidth() - width) / 2;
      const top = run.contentTop + (run.contentHeight() - height) / 2;
      const destination: common2D.Rect = {
        left: left,
        top: top,
        right: left + width,
        bottom: top + height
      };
      canvas.save();
      canvas.clipRect(destination);
      canvas.drawImageRect(pixelMap, destination, sampling);
      canvas.restoreToCount(entrySaveCount);
      return;
    }
    if (imageDesc.fit === 3) {
      // 九宫格：逐格 clipRect(destination) + drawImageRectWithSrc(painted)
      const cells = ReaderNineSliceLayout.cells(
        bitmapWidth, bitmapHeight,
        run.contentLeft, run.contentTop, run.contentRight, run.contentBottom,
        frameLeft, frameTop, frameRight, frameBottom, imageDesc
      );
      for (const cell of cells) {
        const clip: common2D.Rect = {
          left: cell.destLeft,
          top: cell.destTop,
          right: cell.destRight,
          bottom: cell.destBottom
        };
        const src: common2D.Rect = {
          left: cell.sourceLeft,
          top: cell.sourceTop,
          right: cell.sourceRight,
          bottom: cell.sourceBottom
        };
        const painted: common2D.Rect = {
          left: cell.paintLeft,
          top: cell.paintTop,
          right: cell.paintRight,
          bottom: cell.paintBottom
        };
        const cellSaveCount = canvas.getSaveCount();
        canvas.save();
        canvas.clipRect(clip);
        canvas.drawImageRectWithSrc(pixelMap, src, painted, sampling, drawing.SrcRectConstraint.FAST);
        canvas.restoreToCount(cellSaveCount);
      }
      return;
    }
    // fit 0：平铺。ImageShader(REPEAT) + 缩放 + 平移到内容区左上角。
    const matrix = new drawing.Matrix();
    matrix.setScale(scale, scale, 0, 0);
    matrix.postTranslate(run.contentLeft, run.contentTop);
    const shader = drawing.ShaderEffect.createImageShader(
      pixelMap, drawing.TileMode.REPEAT, drawing.TileMode.REPEAT, sampling, matrix);
    const brush = new drawing.Brush();
    brush.setShaderEffect(shader);
    canvas.attachBrush(brush);
    canvas.drawRect(run.contentLeft, run.contentTop, run.contentRight, run.contentBottom);
    canvas.detachBrush();
    canvas.restoreToCount(entrySaveCount);
  }

  /**
   * 选区：先用 getRectsForRange 拿每个元素内的矩形并合并成条带，再画把手。
   * 上游注释「先画字，再把选区块压上去」，所以这一步必须在所有元素之后。
   */
  /**
   * 把同一视觉行上相邻的字形盒并成一条连续色带。
   * 对齐上游 `List<ReaderRect>.mergeSelectionBounds(minimumLineOverlap = 0.5f)`
   * （`core/selection/ReaderSelectionBounds.kt`）：
   *
   * - 相邻两盒的垂直重叠 ≥ 较矮者高度的一半，算同一行；
   * - 同一行且水平间隙 ≤ 较矮者高度的一半，并成一个包围盒；
   * - 否则各自成条。
   *
   * 上游注释：「Joins sequential glyph boxes on the same visual line into one continuous
   * selection band.」逐盒画会在相邻字之间留细缝。
   */
  private static mergeSelectionBounds(rects: common2D.Rect[]): common2D.Rect[] {
    if (rects.length < 2) {
      return rects;
    }
    const minimumLineOverlap = 0.5;
    const result: common2D.Rect[] = [];
    for (const rect of rects) {
      const previous = result.length > 0 ? result[result.length - 1] : undefined;
      let sameLine = false;
      let horizontalGap = Number.POSITIVE_INFINITY;
      if (previous !== undefined) {
        const previousHeight = previous.bottom - previous.top;
        const rectHeight = rect.bottom - rect.top;
        const minHeight = Math.min(previousHeight, rectHeight);
        const verticalOverlap = Math.max(0,
          Math.min(previous.bottom, rect.bottom) - Math.max(previous.top, rect.top));
        sameLine = verticalOverlap >= minHeight * minimumLineOverlap;
        horizontalGap = Math.max(rect.left - previous.right, previous.left - rect.right, 0);
        const joinGap = minHeight * 0.5;
        if (sameLine && horizontalGap <= joinGap) {
          result[result.length - 1] = {
            left: Math.min(previous.left, rect.left),
            top: Math.min(previous.top, rect.top),
            right: Math.max(previous.right, rect.right),
            bottom: Math.max(previous.bottom, rect.bottom)
          };
          continue;
        }
      }
      result.push(rect);
    }
    return result;
  }

  private drawSelection(canvas: drawing.Canvas, geometry: ReaderCanvasPageGeometry,
    request: ReaderCanvasDrawRequest, reportHandles: boolean = true): void {
    if (request.selectionStart < 0 || request.selectionEnd <= request.selectionStart) {
      return;
    }
    // 滚动窗口里邻页也画高亮条带，但高亮矩形与把手都落在「页内绝对坐标」上，
    // 绘制时该页的 canvas 已经 translate 过 stackOffsetY，所以这里不再加偏移。
    // 只有 current 页回填到 request 的把手/锚点坐标。
    const rawRects: common2D.Rect[] = [];
    for (const box of geometry.boxes) {
      const item = box.item;
      if (item === undefined || item.kind !== 'text') {
        continue;
      }
      const start = Math.max(request.selectionStart, item.startPosition);
      const end = Math.min(request.selectionEnd, item.endPosition);
      if (end <= start) {
        continue;
      }
      const built = this.getParagraph(item.value, this.itemTextStyle(request, item), box.widthPx,
        box.extraSpacingPx);
      if (built === undefined) {
        continue;
      }
      const boxes = built.paragraph.getRectsForRange(
        { start: start - item.startPosition, end: end - item.startPosition },
        text.RectWidthStyle.TIGHT,
        text.RectHeightStyle.TIGHT
      );
      for (const textBox of boxes) {
        rawRects.push({
          left: box.left + textBox.rect.left,
          top: box.top + textBox.rect.top,
          right: box.left + textBox.rect.right,
          bottom: box.top + textBox.rect.bottom
        });
      }
    }
    // 同一行内相邻的字形盒先并成连续色带再画（上游 `mergeSelectionBounds()`，
    // `core/selection/ReaderSelectionBounds.kt`）：逐盒画会在相邻字之间留细缝，
    // 上游从旧 View 起就是一条整带。
    const mergedRects = ReaderCanvasRenderer.mergeSelectionBounds(rawRects);
    let firstRect: common2D.Rect | undefined = undefined;
    let lastRect: common2D.Rect | undefined = undefined;
    for (const rect of mergedRects) {
      // 每个矩形都新建画笔并立即 detach：Paragraph.paint 会改动 canvas 的画笔状态，
      // 复用同一个 Brush 时后面几段会出现「drawRect 被调用但不落像素」。
      const fill = new drawing.Brush();
      fill.setColor(readerCanvasColor(request.selectionColorArgb));
      canvas.attachBrush(fill);
      canvas.drawRect(rect.left, rect.top, rect.right, rect.bottom);
      canvas.detachBrush();
      if (firstRect === undefined) {
        firstRect = rect;
      }
      lastRect = rect;
    }
    if (firstRect === undefined || lastRect === undefined) {
      return;
    }
    // 邻页（next / nextPlus）只负责把落在自己身上的高亮条带画出来：
    // 整段选区只有一对端点，回填到 request 的把手坐标会顶掉 current 页的，
    // 且邻页 canvas 已 translate 过 stackOffsetY，页内坐标与视口内容坐标差一整段
    // extent，回填出去会让菜单和 handle hit-test 跑偏。端点仍由 current 页统一回填。
    if (!reportHandles) {
      return;
    }
    // 把手几何照上游 drawPinHandle：竖线贴矩形左右边从 top 画到 bottom，
    // 圆柄圆心在 bottom + radius（不是矩形竖直中心）。命中判定用的就是这两个圆心。
    const radius = Math.max(0, request.handleRadiusPx);
    request.selectionStartX = firstRect.left;
    request.selectionStartTopY = firstRect.top;
    request.selectionStartY = firstRect.bottom + radius;
    request.selectionEndX = lastRect.right;
    request.selectionEndTopY = lastRect.top;
    request.selectionEndY = lastRect.bottom + radius;
    request.selectionTopY = Math.min(firstRect.top, lastRect.top);
    request.selectionBottomY = Math.max(firstRect.bottom, lastRect.bottom);
    if (radius <= 0) {
      return;
    }
    const strokeWidth = Math.max(1, request.handleStrokeWidthPx);
    // 上游竖线只画到矩形 bottom（`Offset(lineX, lineBottom)`），圆柄另画在
    // bottom + radius 处；画到圆心会让竖线多出一段穿过行间的尾巴。
    this.drawPinHandle(canvas, request.selectionStartX, request.selectionStartTopY,
      request.selectionStartY - radius, request.selectionStartY, radius, strokeWidth,
      request.handleStartAlpha, request.handleFillArgb, request.handleStrokeArgb);
    this.drawPinHandle(canvas, request.selectionEndX, request.selectionEndTopY,
      request.selectionEndY - radius, request.selectionEndY, radius, strokeWidth,
      request.handleEndAlpha, request.handleFillArgb, request.handleStrokeArgb);
  }

  /**
   * 单个把手：竖线 + 圆柄，同一支笔的圆角描边（上游 `StrokeCap.Round`）。
   * 透明度为 0 时整支跳过，避免淡出后还留一道边。
   */
  private drawPinHandle(canvas: drawing.Canvas, x: number, lineTop: number, lineBottom: number,
    centerY: number, radius: number, strokeWidth: number, alpha: number,
    fillArgb: number, strokeArgb: number): void {
    if (alpha <= 0.001) {
      return;
    }
    const stroke = readerCanvasAlphaColor(strokeArgb, alpha);
    // 竖线：从矩形上沿画到圆心，与圆柄拼成一个胶囊
    const pen = new drawing.Pen();
    pen.setColor(stroke);
    pen.setStrokeWidth(strokeWidth);
    pen.setAntiAlias(true);
    pen.setCapStyle(drawing.CapStyle.ROUND_CAP);
    canvas.attachPen(pen);
    canvas.drawLine(x, lineTop, x, lineBottom);
    canvas.detachPen();
    // 圆柄：先填色再描边
    const fill = new drawing.Brush();
    fill.setColor(readerCanvasAlphaColor(fillArgb, alpha));
    fill.setAntiAlias(true);
    canvas.attachBrush(fill);
    canvas.drawCircle(x, centerY, radius);
    canvas.detachBrush();
    const ring = new drawing.Pen();
    ring.setColor(stroke);
    ring.setStrokeWidth(strokeWidth);
    ring.setAntiAlias(true);
    canvas.attachPen(ring);
    canvas.drawCircle(x, centerY, radius);
    canvas.detachPen();
  }

  /** 最近一次绘制产出的版面几何（命中测试用）。 */
  getGeometry(): ReaderCanvasPageGeometry {
    return this.geometry;
  }

  /**
   * 按屏幕点找命中的文字元素盒：先按 y 找最近的一行（超过一行高就算没命中），
   * 再在那一行里按 x 找元素（落在盒内直接命中，否则取水平距离最近的）。
   */
  hitTestTextBox(x: number, y: number): ReaderCanvasItemBox | undefined {
    let bestLine: ReaderCanvasLineBox | undefined = undefined;
    let bestLineDistance = Number.MAX_VALUE;
    for (const lineBox of this.geometry.lines) {
      const center = lineBox.top + lineBox.heightPx / 2;
      const distance = Math.abs(y - center);
      if (distance < bestLineDistance) {
        bestLineDistance = distance;
        bestLine = lineBox;
      }
    }
    if (bestLine === undefined || bestLineDistance > bestLine.heightPx) {
      return undefined;
    }
    {
      const dump: string[] = [];
      for (const lb of this.geometry.lines) {
        const n = this.geometry.boxes.filter((b) => b.lineIndex === lb.lineIndex).length;
        dump.push(`${lb.lineIndex}:${lb.top.toFixed(0)}/${lb.heightPx.toFixed(0)}x${n}`);
      }
    }
    let best: ReaderCanvasItemBox | undefined = undefined;
    let bestDistance = Number.MAX_VALUE;
    for (const box of this.geometry.boxes) {
      const item = box.item;
      if (item === undefined || item.kind !== 'text' || box.lineIndex !== bestLine.lineIndex) {
        continue;
      }
      const right = box.left + box.widthPx;
      if (x >= box.left && x <= right) {
        return box;
      }
      const distance = x < box.left ? box.left - x : x - right;
      if (distance < bestDistance) {
        bestDistance = distance;
        best = box;
      }
    }
    return best;
  }

  /**
   * 按屏幕点找命中的图片元素盒。
   *
   * 严格落在盒内才算命中，对齐上游 `ReaderPage.elementAt(x, y)`：
   * `elements.firstOrNull { (if (it is Image) it.touchBounds else it.bounds).contains(x, y) }`
   * （`core/model/ReaderPage.kt:387-389`）。`touchBounds` 默认就等于 `bounds`
   * （`ReaderPage.kt:281`），所以这里用盒矩形做 contains 即可。
   *
   * 早前这里带「半行高容差」的最近盒回退：点在图片外面一点也算点中，会误开大图，
   * 与上游不一致，已去掉。
   */
  hitTestImageBox(x: number, y: number): ReaderCanvasItemBox | undefined {
    for (const box of this.geometry.boxes) {
      const item = box.item;
      if (item === undefined || item.kind !== 'image') {
        continue;
      }
      const right = box.left + box.widthPx;
      const bottom = box.top + box.heightPx;
      if (x >= box.left && x <= right && y >= box.top && y <= bottom) {
        return box;
      }
    }
    return undefined;
  }

  /**
   * 命中角色胶囊或配乐胶囊。
   *
   * 对齐上游 `ReadBookController.kt:601-609`：点角色胶囊开分配角色窗口、点 ♪ 胶囊开场景配乐窗口。
   * 与 `hitTestImageBox` 同一口径——严格落在盒内才算命中（上游 `ReaderPage.elementAt` 的
   * `bounds.contains(x, y)`），不做半行高容差回退，否则会误触发邻近胶囊。
   */
  hitTestCapsuleBox(x: number, y: number): ReaderCanvasItemBox | undefined {
    for (const box of this.geometry.boxes) {
      const item = box.item;
      if (item === undefined || (item.kind !== 'roleCast' && item.kind !== 'bgmScene')) {
        continue;
      }
      const right = box.left + box.widthPx;
      const bottom = box.top + box.heightPx;
      if (x >= box.left && x <= right && y >= box.top && y <= bottom) {
        return box;
      }
    }
    return undefined;
  }

  /** 盒内字形偏移：屏幕点先换算成段落局部坐标，再问 Paragraph。 */
  /**
   * 把页面坐标换算成章节正文位置（上游 `ReaderSelectionPolicy.start(page, x, y)` 的等价物）。
   *
   * 分页器把一行切成很多小元素（标点、样式变化各起一个），单个元素只有几个字。
   * 若只在命中的那个元素里取字形偏移，拖到元素右边界外就被 clamp 在元素末尾，
   * 选区再也扩不出去 —— 表现为「拖把手不动」。这里在同一行的所有元素间继续推进：
   * 落在某个元素内就取它的字形偏移，超出最后一个元素就取行尾位置。
   */
  positionAt(x: number, y: number, style: ReaderCanvasStyle): number {
    return this.positionHitAt(x, y, style).position;
  }

  /** 单页命中：位置 + 是否落在标题坐标空间（上游 `elementAt` 之后取 `it.emphasized`）。 */
  positionHitAt(x: number, y: number, style: ReaderCanvasStyle): ReaderCanvasPositionHit {
    return this.positionHitAtGeometry(x, y, style, this.geometry);
  }

  /**
   * 滚动模式跨页命中（上游 `ReaderPageWindow.selectionPages()` = current + next
   * + nextPlus，不含 previous）。
   *
   * y 是 `ReaderPage.ets` 的 `canvasContentY()` 换算出的「内容坐标」，即相对窗口
   * current 页顶的偏移；drawScroll 登记窗口几何时给每页写了 scrollContentTopPx
   * （relative content top）与 scrollExtentPx，于是三页的内容区间分别是
   * [0,e1)、[e1,e1+e2)、[e1+e2,e1+e2+e3)。y 落在哪一页区间，就用那一页的
   * geometry 并把 y 减去该页 top 还原成页内坐标，再走同一套找行/取字形偏移逻辑。
   * 位置返回值始终是章内全局 startPosition，跨页选区 [start,end] 才能连续。
   *
   * 几何来自 draw 期已算好的 Map（每帧覆盖登记），这里绝不重新 layout：
   * 拖把手是手势热路径，每次都建新 Paragraph 会掉帧。
   */
  positionAtScrollWindow(x: number, y: number, style: ReaderCanvasStyle): number {
    return this.positionHitAtScrollWindow(x, y, style).position;
  }

  /** 滚动窗口命中：位置 + 命中页下标 + 是否标题（跨章选区要按页分坐标空间）。 */
  positionHitAtScrollWindow(x: number, y: number, style: ReaderCanvasStyle): ReaderCanvasPositionHit {
    if (this.scrollWindowGeometry.size === 0) {
      // 选区刚起、滚动帧还没登记过窗口几何：退回单页，行为与改动前一致。
      return this.positionHitAt(x, y, style);
    }
    let nearest: ReaderCanvasPageGeometry | undefined = undefined;
    let nearestTop = 0;
    let nearestDistance = Number.MAX_VALUE;
    for (const geometry of this.scrollWindowGeometry.values()) {
      const top = geometry.scrollContentTopPx;
      const bottom = top + geometry.scrollExtentPx;
      if (y >= top && y < bottom) {
        return this.positionHitAtGeometry(x, y - top, style, geometry);
      }
      // 拖出三页窗口时（往回拖到 previous 方向，或越过 nextPlus 尾部）别让端点
      // 突然变成 -1：记下最近的一页，用钳到该页内的坐标继续找行。
      const distance = y < top ? top - y : y - bottom;
      if (distance < nearestDistance) {
        nearestDistance = distance;
        nearest = geometry;
        nearestTop = top;
      }
    }
    if (nearest === undefined) {
      return this.positionHitAt(x, y, style);
    }
    const localY = Math.max(0, Math.min(nearest.scrollExtentPx, y - nearestTop));
    return this.positionHitAtGeometry(x, localY, style, nearest);
  }

  /** 在指定页的 geometry 里取命中（positionHitAt 与 positionHitAtScrollWindow 共用）。 */
  private positionHitAtGeometry(x: number, y: number, style: ReaderCanvasStyle,
    geometry: ReaderCanvasPageGeometry): ReaderCanvasPositionHit {
    const line = this.nearestLineIn(geometry, y);
    if (line === undefined) {
      return { position: -1, pageIndex: geometry.pageIndex, isTitle: false };
    }
    let lastEnd = -1;
    let lastEndIsTitle = false;
    let firstStart = -1;
    let firstStartIsTitle = false;
    for (const box of geometry.boxes) {
      const item = box.item;
      if (item === undefined || item.kind !== 'text' || box.lineIndex !== line.lineIndex) {
        continue;
      }
      // 标题与正文是两套坐标空间（上游 emphasized）：标题段位置恒为 0，只能靠这一维区分。
      const isTitle = item.titleFontScale !== undefined;
      if (firstStart < 0 || item.startPosition < firstStart) {
        firstStart = item.startPosition;
        firstStartIsTitle = isTitle;
      }
      if (item.endPosition > lastEnd) {
        lastEnd = item.endPosition;
        lastEndIsTitle = isTitle;
      }
      if (x <= box.left + box.widthPx) {
        if (x <= box.left) {
          return { position: item.startPosition, pageIndex: geometry.pageIndex, isTitle: isTitle };
        }
        return {
          position: item.startPosition + this.glyphOffsetAt(box, x, y, style),
          pageIndex: geometry.pageIndex,
          isTitle: isTitle
        };
      }
    }
    if (lastEnd >= 0) {
      return { position: lastEnd, pageIndex: geometry.pageIndex, isTitle: lastEndIsTitle };
    }
    return { position: firstStart, pageIndex: geometry.pageIndex, isTitle: firstStartIsTitle };
  }

  /** 找纵向最近的行盒；超出一行高度就返回 undefined（手指离文字太远）。 */
  private nearestLineIn(geometry: ReaderCanvasPageGeometry,
    y: number): ReaderCanvasLineBox | undefined {
    let best: ReaderCanvasLineBox | undefined = undefined;
    let bestDistance = Number.MAX_VALUE;
    for (const lineBox of geometry.lines) {
      const center = lineBox.top + lineBox.heightPx / 2;
      const distance = Math.abs(y - center);
      if (distance < bestDistance) {
        bestDistance = distance;
        best = lineBox;
      }
    }
    if (best === undefined || bestDistance > best.heightPx) {
      return undefined;
    }
    return best;
  }

  glyphOffsetAt(box: ReaderCanvasItemBox, x: number, y: number,
    style: ReaderCanvasStyle): number {
    const item = box.item;
    if (item === undefined) {
      return 0;
    }
    const built = this.getParagraph(item.value, style, box.widthPx, box.extraSpacingPx);
    if (built === undefined) {
      return 0;
    }
    try {
      const position = built.paragraph.getGlyphPositionAtCoordinate(x - box.left, y - box.top);
      return Math.max(0, Math.min(item.value.length, position.position));
    } catch (error) {
      return 0;
    }
  }

  /** 整词边界（长按选词）：局部 index 范围，调用方再加上元素的 startPosition。 */
  wordRangeAt(box: ReaderCanvasItemBox, offset: number,
    style: ReaderCanvasStyle): text.Range | undefined {
    const item = box.item;
    if (item === undefined) {
      return undefined;
    }
    const built = this.getParagraph(item.value, style, box.widthPx, box.extraSpacingPx);
    if (built === undefined) {
      return undefined;
    }
    try {
      const range = built.paragraph.getWordBoundary(Math.max(0, Math.min(item.value.length, offset)));
      return range;
    } catch (error) {
      return undefined;
    }
  }

  private drawMarkingBackgrounds(canvas: drawing.Canvas, item: LocalReaderLineItem,
    built: ReaderCanvasParagraph, left: number, top: number, request: ReaderCanvasDrawRequest): void {
    if (request.markings.length === 0) {
      return;
    }
    const brush = new drawing.Brush();
    for (const marking of request.markings) {
      if (marking.backgroundArgb === 0) {
        continue;
      }
      const start = Math.max(marking.start, item.startPosition);
      const end = Math.min(marking.end, item.endPosition);
      if (end <= start) {
        continue;
      }
      const localStart = start - item.startPosition;
      const localEnd = end - item.startPosition;
      brush.setColor(readerCanvasColor(marking.backgroundArgb));
      canvas.attachBrush(brush);
      const boxes = built.paragraph.getRectsForRange(
        { start: localStart, end: localEnd },
        text.RectWidthStyle.TIGHT,
        text.RectHeightStyle.TIGHT
      );
      for (const box of boxes) {
        canvas.drawRect(left + box.rect.left, top + box.rect.top, left + box.rect.right, top + box.rect.bottom);
      }
      canvas.detachBrush();
    }
  }

  /**
   * 高亮规则的文字底色：收集本元素的底色矩形后按「同行 + 同色 + 间隙容差」合并成色带。
   *
   * 上游 `ReaderBackgroundBounds.mergeBackgroundBounds(minimumLineOverlap = 0.5f)`：
   * 垂直重叠 >= 较矮者高度的 50% 视为同一视觉行；水平间隙 <= 较矮者高度的 50% 视为连续。
   * 不合并的话，排版按样式段切分后每段各铺一次色，字与字之间会看到一格一格的断口。
   */
  private drawBackgroundBands(canvas: drawing.Canvas, item: LocalReaderLineItem,
    built: ReaderCanvasParagraph, left: number, top: number,
    request: ReaderCanvasDrawRequest): void {
    if (request.highlights.length === 0) {
      return;
    }
    const ranges = this.styleRangesForItem(item, request);
    if (ranges.length === 0) {
      return;
    }
    const rects: ReaderCanvasBackgroundRect[] = [];
    for (const range of ranges) {
      // 背景色与边框色都是 0 才跳过：只配了边框色的规则也要画。
      if (range.backgroundArgb === 0 && (range.borderColorArgb ?? 0) === 0) {
        continue;
      }
      const boxes = built.paragraph.getRectsForRange(
        { start: range.start, end: range.end },
        text.RectWidthStyle.TIGHT,
        text.RectHeightStyle.TIGHT
      );
      for (const box of boxes) {
        const rect = new ReaderCanvasBackgroundRect();
        rect.left = left + box.rect.left;
        rect.top = top + box.rect.top;
        rect.right = left + box.rect.right;
        rect.bottom = top + box.rect.bottom;
        rect.colorArgb = range.backgroundArgb;
        rect.borderColorArgb = range.borderColorArgb;
        rect.borderWidthPx = range.borderWidthPx;
        rect.borderRadiusPx = range.borderRadiusPx;
        rects.push(rect);
      }
    }
    if (rects.length === 0) {
      return;
    }
    const bands = ReaderCanvasRenderer.mergeBackgroundBands(rects);
    for (const band of bands) {
      // 圆角夹到宽高较小一边的一半：半径超出的圆角矩形在窄行盒上会画出交叉弧线。
      const halfHeight = (band.bottom - band.top) / 2;
      const halfWidth = (band.right - band.left) / 2;
      const radiusPx = Math.max(0, Math.min(band.borderRadiusPx, Math.min(halfWidth, halfHeight)));
      const rounded = radiusPx > 0;
      const rect: common2D.Rect = {
        left: band.left, top: band.top, right: band.right, bottom: band.bottom
      };
      if (band.colorArgb !== 0) {
        const brush = new drawing.Brush();
        brush.setColor(readerCanvasColor(band.colorArgb));
        canvas.attachBrush(brush);
        if (rounded) {
          canvas.drawRoundRect(new drawing.RoundRect(rect, radiusPx, radiusPx));
        } else {
          canvas.drawRect(band.left, band.top, band.right, band.bottom);
        }
        canvas.detachBrush();
      }
      if (band.borderColorArgb !== 0 && band.borderWidthPx > 0) {
        const pen = new drawing.Pen();
        pen.setColor(readerCanvasColor(band.borderColorArgb));
        pen.setStrokeWidth(band.borderWidthPx);
        pen.setAntiAlias(true);
        canvas.attachPen(pen);
        if (rounded) {
          canvas.drawRoundRect(new drawing.RoundRect(rect, radiusPx, radiusPx));
        } else {
          canvas.drawRect(band.left, band.top, band.right, band.bottom);
        }
        canvas.detachPen();
      }
    }
  }

  /** 同色矩形合并：按上游 `mergeBackgroundBounds` 的两条判定（同行重叠 + 间隙容差）。 */
  private static mergeBackgroundBands(rects: ReaderCanvasBackgroundRect[]): ReaderCanvasBackgroundRect[] {
    const sorted = rects.slice();
    // 先按视觉行（top）再按 left 排，保证同一行的块挨在一起
    sorted.sort((a: ReaderCanvasBackgroundRect, b: ReaderCanvasBackgroundRect): number => {
      if (Math.abs(a.top - b.top) > 0.5) {
        return a.top - b.top;
      }
      return a.left - b.left;
    });
    const bands: ReaderCanvasBackgroundRect[] = [];
    for (const rect of sorted) {
      const previous = bands.length > 0 ? bands[bands.length - 1] : undefined;
      if (previous === undefined) {
        bands.push(rect);
        continue;
      }
      const overlap = Math.min(previous.bottom, rect.bottom) - Math.max(previous.top, rect.top);
      const minHeight = Math.min(previous.bottom - previous.top, rect.bottom - rect.top);
      const sameLine = minHeight > 0 && overlap >= minHeight * 0.5;
      const joinGap = minHeight * 0.5;
      const horizontalGap = Math.max(rect.left - previous.right, previous.left - rect.right, 0);
      if (sameLine && previous.colorArgb === rect.colorArgb &&
        previous.borderColorArgb === rect.borderColorArgb &&
        previous.borderWidthPx === rect.borderWidthPx &&
        previous.borderRadiusPx === rect.borderRadiusPx &&
        horizontalGap <= joinGap) {
        previous.left = Math.min(previous.left, rect.left);
        previous.top = Math.min(previous.top, rect.top);
        previous.right = Math.max(previous.right, rect.right);
        previous.bottom = Math.max(previous.bottom, rect.bottom);
        previous.borderColorArgb = rect.borderColorArgb;
        previous.borderWidthPx = rect.borderWidthPx;
        previous.borderRadiusPx = rect.borderRadiusPx;
      } else {
        bands.push(rect);
      }
    }
    return bands;
  }

  /**
   * 高亮规则的下划线线型：逐行手绘，不用系统 `TextDecoration`。
   *
   * 上游 `feature/reader/platform/ReaderPageDecorationDrawCache.kt:58-152`
   * 的 `ReaderUnderlineDrawCommand.draw()` 按 mode 分支自己画：1 实线、2 虚线、
   * 3 波浪（振幅 3dp、波长 12dp）、4 双线（间距 3dp + 线宽）、6 删除线（52% 高）、
   * 7 荧光（下半高填充）。系统 `TextDecorationStyle` 只有 WAVY/DOUBLE 两种且参数不可调，
   * 画出来与上游的观感差得远，所以这里照上游手绘。
   */
  private drawStyledUnderlines(canvas: drawing.Canvas, item: LocalReaderLineItem,
    built: ReaderCanvasParagraph, left: number, top: number,
    request: ReaderCanvasDrawRequest): void {
    const ranges = this.styleRangesForItem(item, request);
    if (ranges.length === 0) {
      return;
    }
    const vp = Math.max(0.0001, request.layout.vpScale);
    // 先把所有「生效样式 × 行盒」收集起来，再按上游 `ReaderPage.underlineRuns()`
    // （`core/model/ReaderUnderlineRun.kt`）的规则合并成连续 run：
    // 同一视觉行（top/bottom 差 < 0.5px）、同一线型参数、且后一段的 left 不早于前一段的 right，
    // 就并成一条，右端取后者。
    // 上游注释：「A continuous rule on the same visual row must span those gaps, just as the
    // old TextLine renderer did, otherwise waves restart for every character.」
    // 逐段画会让波浪线每个字重新起波、虚线每段重置相位。
    const runs: ReaderCanvasUnderlineRun[] = [];
    for (const range of ranges) {
      // 1 实线仍交给系统段落绘制（见 segmentStyle），这里只画系统没有的线型
      if (range.decoration === 0 || range.decoration === 1) {
        continue;
      }
      const boxes = built.paragraph.getRectsForRange(
        { start: range.start, end: range.end },
        text.RectWidthStyle.TIGHT,
        text.RectHeightStyle.TIGHT
      );
      for (const box of boxes) {
        const startX = left + box.rect.left;
        const endX = left + box.rect.right;
        if (endX <= startX) {
          continue;
        }
        ReaderCanvasRenderer.appendUnderlineRun(runs, range, startX, endX,
          top + box.rect.top, top + box.rect.bottom);
      }
    }
    for (const run of runs) {
      this.drawOneStyledUnderline(canvas, run.range, run.left, run.right,
        run.top, run.bottom, vp);
    }
  }

  /**
   * 把一段下划线并进已有 run，规则逐条对齐上游 `ReaderPage.underlineRuns()`
   * （`core/model/ReaderUnderlineRun.kt`）：
   *
   * - 前一段必须是同款线型（`previous.underline == underline`，数据类相等 → 逐字段相等）；
   * - 同一视觉行：`abs(top 差) < 0.5f && abs(bottom 差) < 0.5f`；
   * - 顺序向右且不重叠：`text.bounds.left >= previous.bounds.right`；
   * - 命中则把 run 的右端推到后一段的右端，否则新起一条。
   */
  private static appendUnderlineRun(runs: ReaderCanvasUnderlineRun[],
    range: ReaderCanvasStyleRange, left: number, right: number,
    top: number, bottom: number): void {
    const previous = runs.length > 0 ? runs[runs.length - 1] : undefined;
    if (previous !== undefined && ReaderCanvasRenderer.sameUnderlineStyle(previous.range, range) &&
      Math.abs(previous.top - top) < 0.5 && Math.abs(previous.bottom - bottom) < 0.5 &&
      left >= previous.right) {
      previous.right = right;
      return;
    }
    runs.push({ range: range, left: left, right: right, top: top, bottom: bottom });
  }

  /** 两条样式范围的下划线参数是否完全相同（对应上游 `ReaderUnderline` 数据类相等）。 */
  private static sameUnderlineStyle(left: ReaderCanvasStyleRange,
    right: ReaderCanvasStyleRange): boolean {
    return left.decoration === right.decoration &&
      left.decorationArgb === right.decorationArgb &&
      left.underlineWidthVp === right.underlineWidthVp &&
      left.underlineOffsetVp === right.underlineOffsetVp &&
      left.underlineSvgPath === right.underlineSvgPath;
  }

  /** 一条下划线/删除线/荧光底色（区间已按行盒切好）。 */
  private drawOneStyledUnderline(canvas: drawing.Canvas, range: ReaderCanvasStyleRange,
    startX: number, endX: number, boxTop: number, boxBottom: number, vp: number): void {
    const widthPx = Math.max(1,
      range.underlineWidthVp > 0 ? range.underlineWidthVp * vp : 1);
    const offsetPx = range.underlineOffsetVp * vp;
    const y = boxBottom + offsetPx;
    // 7 荧光：把行盒下半截整块填成下划线色（上游 ReaderHalfHighlightDrawCommand）
    if (range.decoration === 7) {
      const brush = new drawing.Brush();
      brush.setColor(readerCanvasColor(range.decorationArgb));
      canvas.attachBrush(brush);
      const halfTop = boxTop + (boxBottom - boxTop) * 0.5;
      canvas.drawRect(startX, halfTop, endX, boxBottom);
      canvas.detachBrush();
      return;
    }
    // 6 删除线：画在行盒 52% 高处（上游 mode 6 分支）
    const lineY = range.decoration === 6 ? boxTop + (boxBottom - boxTop) * 0.52 : y;
    const pen = new drawing.Pen();
    pen.setColor(readerCanvasColor(range.decorationArgb));
    pen.setStrokeWidth(widthPx);
    pen.setAntiAlias(true);
    if (range.decoration === 2) {
      // 2 虚线：上游默认 8dp 实 / 5dp 空（dashOnPx = 8.dpToPx()、dashOffPx = 5.dpToPx()）
      const dashOn = Math.max(0.1, 8 * vp);
      const dashOff = Math.max(0.1, 5 * vp);
      canvas.attachPen(pen);
      let x = startX;
      while (x < endX) {
        canvas.drawLine(x, lineY, Math.min(x + dashOn, endX), lineY);
        x += dashOn + dashOff;
      }
      canvas.detachPen();
      return;
    }
    if (range.decoration === 3) {
      // 3 波浪：振幅 3dp、波长 12dp，用四分之一波长的二次贝塞尔交替上下
      const waveLength = Math.max(0.1, 12 * vp);
      const amplitude = 3 * vp;
      const path = new drawing.Path();
      path.moveTo(startX, lineY);
      let x = startX;
      while (x < endX) {
        const next = Math.min(x + waveLength, endX);
        path.quadTo((x + next) / 2, lineY - amplitude, next, lineY);
        x = next;
        if (x < endX) {
          const nextDown = Math.min(x + waveLength, endX);
          path.quadTo((x + nextDown) / 2, lineY + amplitude, nextDown, lineY);
          x = nextDown;
        }
      }
      canvas.attachPen(pen);
      canvas.drawPath(path);
      canvas.detachPen();
      return;
    }
    if (range.decoration === 4) {
      // 4 双线：第二条在第一条下方「间距 3dp + 线宽」处（上游 doubleLineGapPx = 3.dp）
      const secondY = lineY + 3 * vp + widthPx;
      canvas.attachPen(pen);
      canvas.drawLine(startX, lineY, endX, lineY);
      canvas.drawLine(startX, secondY, endX, secondY);
      canvas.detachPen();
      return;
    }
    if (range.decoration === 5) {
      // 5 自定义 SVG（上游 ReaderPageDecorationDrawCache.kt:101-107）：
      // 把一条 100 宽、基线 50 的坐标系整体横向拉伸到当前行宽，Y 不缩放。
      // 解析失败（含 A/a 未支持）时不画，不退化成长实线。
      const svgPath = ReaderSvgPath.parse(range.underlineSvgPath);
      const spanPx = endX - startX;
      if (svgPath === undefined || spanPx < 0.1) {
        return;
      }
      canvas.save();
      // 上游 `ReaderUnderlineDrawCommand` 的 mode 5 分支：
      //   canvas.translate(start, y - SVG_BASELINE_Y)   // SVG_BASELINE_Y = 50f，直接当 px 用
      //   canvas.scale((end - start) / SVG_BASE_WIDTH, 1f)  // SVG_BASE_WIDTH = 100f
      // 两处都**不乘 density**——path 坐标是 SVG 原始单位，横向整体拉伸到行宽，纵向不缩放。
      // 这里曾多乘一次 vp：X 只画到 spanPx/vp（短了 vp 倍）、Y 偏移放大 vp 倍，与注释「Y 不缩放」矛盾。
      canvas.translate(startX, lineY - 50);
      canvas.scale(spanPx / 100, 1);
      canvas.attachPen(pen);
      canvas.drawPath(svgPath);
      canvas.detachPen();
      canvas.restore();
      return;
    }
    // 兜底：1 实线，以及任何没进上面分支的取值（含 data 里不存在的 mode）。
    // mode 5 自定义 SVG 在上面单独分支，不再走这里。
    canvas.attachPen(pen);
    canvas.drawLine(startX, lineY, endX, lineY);
    canvas.detachPen();
  }

  private drawMarkingUnderlines(canvas: drawing.Canvas, item: LocalReaderLineItem,
    built: ReaderCanvasParagraph, left: number, top: number, request: ReaderCanvasDrawRequest): void {
    if (request.markings.length === 0) {
      return;
    }
    const pen = new drawing.Pen();
    pen.setStrokeWidth(Math.max(1, request.style.underlineWidthPx));
    pen.setAntiAlias(true);
    for (const marking of request.markings) {
      if (marking.decoration === 0) {
        continue;
      }
      const start = Math.max(marking.start, item.startPosition);
      const end = Math.min(marking.end, item.endPosition);
      if (end <= start) {
        continue;
      }
      pen.setColor(readerCanvasColor(marking.decorationArgb));
      if (marking.decoration === 2 && request.style.dashIntervals.length >= 2) {
        pen.setPathEffect(drawing.PathEffect.createDashPathEffect(request.style.dashIntervals, 0));
      } else {
        pen.setPathEffect(null);
      }
      canvas.attachPen(pen);
      const boxes = built.paragraph.getRectsForRange(
        { start: start - item.startPosition, end: end - item.startPosition },
        text.RectWidthStyle.TIGHT,
        text.RectHeightStyle.TIGHT
      );
      for (const box of boxes) {
        const y = top + box.rect.bottom;
        canvas.drawLine(left + box.rect.left, y, left + box.rect.right, y);
      }
      canvas.detachPen();
    }
  }

  /** 段落缓存：key 必须含全部影响排版与外观的输入，否则样式切换会命中旧段落。 */
  /** 分段样式的缓存签名：任何一栏变化都必须换 key。 */
  private static styleSignature(ranges: ReaderCanvasStyleRange[]): string {
    let out = '';
    for (const range of ranges) {
      out += `${range.start}-${range.end}-${range.textColorArgb}-${range.backgroundArgb}-` +
        `${range.decoration}-${range.decorationArgb}-${range.bgImage}-${range.bgImageFit}-` +
        `${range.bgImageScale}-${range.npLeft}-${range.npRight}-${range.npTop}-${range.npBottom}-` +
        `${range.bgLengthOffsetLeft}-${range.bgLengthOffsetRight}-` +
        `${range.fontFamilies.join(',')}-${range.fontWeightValue}-${range.italicOverride}-` +
        `${range.fontSizeOffsetPx}-${range.letterSpacingBeforePx}-${range.letterSpacingAfterPx}-` +
        `${range.underlineSvgPath};`;
    }
    return out;
  }

  /**
   * 按区间边界把一段文字切成「文本 + 生效样式」的小段。
   * 区间顺序即优先级：后出现的覆盖先出现的（高亮规则在前、用户划线在后）。
   */
  private static splitStyledSegments(value: string,
    ranges: ReaderCanvasStyleRange[]): ReaderCanvasStyledSegment[] {
    if (ranges.length === 0) {
      return [{ text: value, range: undefined }];
    }
    const points: number[] = [0, value.length];
    for (const range of ranges) {
      points.push(Math.max(0, Math.min(value.length, range.start)));
      points.push(Math.max(0, Math.min(value.length, range.end)));
    }
    points.sort((left: number, right: number) => left - right);
    const cuts: number[] = [];
    for (const point of points) {
      if (cuts.length === 0 || cuts[cuts.length - 1] !== point) {
        cuts.push(point);
      }
    }
    const segments: ReaderCanvasStyledSegment[] = [];
    for (let index = 0; index + 1 < cuts.length; index++) {
      const start = cuts[index];
      const end = cuts[index + 1];
      if (start === undefined || end === undefined || end <= start) {
        continue;
      }
      let winner: ReaderCanvasStyleRange | undefined = undefined;
      for (const range of ranges) {
        if (range.start <= start && range.end >= end) {
          winner = range;
        }
      }
      segments.push({ text: value.substring(start, end), range: winner });
    }
    return segments;
  }

  /**
   * 把基础 TextStyle 与一段生效样式合成。
   * 老路径用 `textBackgroundStyle` 铺底色，画布对应 `backgroundRect`；
   * 下划线对应 `decoration`（虚线/波浪/双线由 `decorationStyle` 表达）。
   */
  private static segmentStyle(base: text.TextStyle,
    range: ReaderCanvasStyleRange | undefined): text.TextStyle {
    if (range === undefined) {
      return base;
    }
    // 命中排版：字体族 / 字重 / 斜体 / 字号偏移逐项覆盖，规则里为 0 或空表示不覆盖。
    const baseFontSize: number = typeof base.fontSize === 'number' ? base.fontSize : 0;
    const baseLetterSpacing: number = typeof base.letterSpacing === 'number' ? base.letterSpacing : 0;
    const out: text.TextStyle = {
      fontFamilies: range.fontFamilies.length > 0 ? range.fontFamilies : base.fontFamilies,
      fontSize: range.fontSizeOffsetPx !== 0
        ? Math.max(1, baseFontSize + range.fontSizeOffsetPx) : base.fontSize,
      fontWeight: range.fontWeightValue > 0
        ? readerCanvasFontWeight(range.fontWeightValue) : base.fontWeight,
      fontStyle: range.italicOverride > 0 ? text.FontStyle.ITALIC
        : (range.italicOverride < 0 ? text.FontStyle.NORMAL : base.fontStyle),
      // 命中字距：上游把一次命中拆成首/中/尾三段，只有首字带 before、尾字带 after。
      // 走到这里的每段都只覆盖一个字，所以直接叠进 letterSpacing 就落在该字上。
      letterSpacing: baseLetterSpacing + range.letterSpacingBeforePx + range.letterSpacingAfterPx,
      color: range.textColorArgb !== 0 ? readerCanvasColor(range.textColorArgb) : base.color
    };
    // 上下标：上游只位移基线、不改字号（ReaderChapterBlockMeasurer.kt:385-386）。
    if (range.baselineShiftPx !== 0) {
      out.baselineShift = range.baselineShiftPx;
    }
    // 底色不交给系统 backgroundRect：那是逐段铺色、相邻段之间会留缝。
    // 底色统一由 drawBackgroundBands 收集后合并成连续色带再画（上游 mergeBackgroundBounds）。
    // 只有 1 实线交给系统段落绘制；其余线型（虚线/波浪/双线/删除线/荧光）
    // 由 drawStyledUnderlines 手绘，口径才对得上上游。
    if (range.decoration === 1) {
      const decoration: text.Decoration = {
        textDecoration: ReaderCanvasRenderer.decorationType(range.decoration),
        color: readerCanvasColor(range.decorationArgb !== 0 ? range.decorationArgb : range.textColorArgb),
        decorationStyle: ReaderCanvasRenderer.decorationLineStyle(range.decoration),
        decorationThicknessScale: 1
      };
      out.decoration = decoration;
    }
    return out;
  }

  private static decorationType(mode: number): text.TextDecorationType {
    if (mode === 6) {
      return text.TextDecorationType.LINE_THROUGH;
    }
    if (mode >= 1 && mode <= 4) {
      return text.TextDecorationType.UNDERLINE;
    }
    return text.TextDecorationType.NONE;
  }

  private static decorationLineStyle(mode: number): text.TextDecorationStyle {
    if (mode === 2) {
      return text.TextDecorationStyle.DASHED;
    }
    if (mode === 3) {
      return text.TextDecorationStyle.WAVY;
    }
    if (mode === 4) {
      return text.TextDecorationStyle.DOUBLE;
    }
    return text.TextDecorationStyle.SOLID;
  }

  /** 取该元素命中的样式区间（换算成元素内局部下标，顺序不变）。 */
  private styleRangesForItem(item: LocalReaderLineItem,
    request: ReaderCanvasDrawRequest): ReaderCanvasStyleRange[] {
    const out: ReaderCanvasStyleRange[] = [];
    if (request.highlights.length === 0) {
      return out;
    }
    for (const range of request.highlights) {
      const start = Math.max(range.start, item.startPosition);
      const end = Math.min(range.end, item.endPosition);
      if (end <= start) {
        continue;
      }
      const local = new ReaderCanvasStyleRange();
      local.start = start - item.startPosition;
      local.end = end - item.startPosition;
      local.textColorArgb = range.textColorArgb;
      local.backgroundArgb = range.backgroundArgb;
      local.decoration = range.decoration;
      local.decorationArgb = range.decorationArgb;
      local.underlineWidthVp = range.underlineWidthVp;
      local.underlineOffsetVp = range.underlineOffsetVp;
      // mode 5 自定义 SVG 的路径串必须逐字段传递，漏了画布侧拿到空串就不画
      local.underlineSvgPath = range.underlineSvgPath;
      local.bgImage = range.bgImage;
      local.bgImageFit = range.bgImageFit;
      local.bgImageScale = range.bgImageScale;
      local.npLeft = range.npLeft;
      local.npRight = range.npRight;
      local.npTop = range.npTop;
      local.npBottom = range.npBottom;
      local.bgLengthOffsetLeft = range.bgLengthOffsetLeft;
      local.bgLengthOffsetRight = range.bgLengthOffsetRight;
      // 边框三字段必须逐字段传递：漏一个，画布侧就拿不到描边参数
      local.borderColorArgb = range.borderColorArgb;
      local.borderWidthPx = range.borderWidthPx;
      local.borderRadiusPx = range.borderRadiusPx;
      // 命中排版与字体替换：逐字段抄下来，漏一个就画不出来
      local.fontFamilies = range.fontFamilies;
      local.fontWeightValue = range.fontWeightValue;
      local.italicOverride = range.italicOverride;
      local.fontSizeOffsetPx = range.fontSizeOffsetPx;
      local.letterSpacingBeforePx = range.letterSpacingBeforePx;
      local.letterSpacingAfterPx = range.letterSpacingAfterPx;
      local.baselineShiftPx = range.baselineShiftPx;
      out.push(local);
    }
    return out;
  }

  /**
   * 章标题行用的段落：字号按 `titleFontScale` 缩放，字重/字色取标题样式。
   *
   * 上游标题与正文共用同一套 `StaticLayout` 排版通道，只是喂进去的是 titlePaint
   * （`LegacyReaderPaginationStyleFactory.kt:99-113`、`ReaderChapterBlockMeasurer.kt:259-262`）。
   * 这里同理：折进一个 `ReaderCanvasStyle` 后交给同一个 `getParagraph`，
   * 段落缓存与字形渲染都与正文一致，只是参数不同。
   */
  private titleParagraphStyle(request: ReaderCanvasDrawRequest, fontScale: number): ReaderCanvasStyle {
    const titleStyle = request.titleStyle;
    const scale = fontScale > 0 ? fontScale : 1;
    const style = new ReaderCanvasStyle();
    style.colorArgb = titleStyle.colorArgb;
    style.fontFamilies = titleStyle.fontFamilies;
    style.fontSizePx = Math.max(1, titleStyle.fontSizePx * scale);
    style.fontWeight = titleStyle.fontWeight;
    style.italic = false;
    style.letterSpacingPx = titleStyle.letterSpacingPx;
    // 标题不参与正文的下划线/标记下划线，这里全部关掉。
    style.underline = false;
    style.underlineExtend = false;
    style.dashIntervals = [];
    style.imagePlaceholderArgb = request.style.imagePlaceholderArgb;
    // 标题继承正文阴影：上游 LegacyReaderPaginationStyleFactory.kt:38-43 的
    // `titleStyle = bodyStyle.copy(...)` 只覆盖颜色/字号/字重，shadow 原样带过去。
    style.shadow = request.style.shadow;
    style.shadowRadiusPx = request.style.shadowRadiusPx;
    style.shadowDxPx = request.style.shadowDxPx;
    style.shadowDyPx = request.style.shadowDyPx;
    style.shadowColorArgb = request.style.shadowColorArgb;
    return style;
  }

  /**
   * 元素该用哪套样式：标题元素走 `titleStyle`，其余走正文 `style`。
   * 上游标题与正文是两套 paint，但共用同一条排版通道
   * （`LegacyReaderPaginationStyleFactory.kt:99-113`）。
   */
  private itemTextStyle(request: ReaderCanvasDrawRequest, item: LocalReaderLineItem): ReaderCanvasStyle {
    const scale = item.titleFontScale;
    if (scale === undefined) {
      return request.style;
    }
    return this.titleParagraphStyle(request, scale);
  }

  /**
   * 元素该带哪些命中样式区间：标题不带。
   * 标题字符不在正文坐标里（`startPosition/endPosition` 都是 0），套用正文区间会错位。
   */
  private itemStyleRanges(request: ReaderCanvasDrawRequest, item: LocalReaderLineItem): ReaderCanvasStyleRange[] {
    if (item.titleFontScale !== undefined) {
      return [];
    }
    return this.styleRangesForItem(item, request);
  }

  /**
   * 标题页垂直居中时整页元素要下移多少（px）。
   *
   * 上游 `ReaderPaginator.kt:369-389`：页成型后量出本页元素总高，按
   * `(contentBottom - contentTop - pageHeight) / 2` 平移。这里同样只对
   * `page.centerVertical` 的页生效（上游由 `titlePageCenterVertical` 决定）。
   */
  private pageCenterOffset(page: LocalReaderPage, request: ReaderCanvasDrawRequest): number {
    const layout = request.layout;
    const vp = Math.max(0.0001, layout.vpScale);
    let total = 0;
    for (let index = 0; index < page.lines.length; index++) {
      const line = page.lines[index];
      if (line === undefined) { continue; }
      total += (line.verticalSpaceBefore + line.height + line.paragraphSpacingAfter) * vp;
    }
    return Math.max(0, (layout.bodyHeightPx - total) / 2);
  }

  private getParagraph(value: string, style: ReaderCanvasStyle, widthPx: number,
    extraSpacingPx: number = 0, ranges: ReaderCanvasStyleRange[] = []): ReaderCanvasParagraph | undefined {
    if (value.length === 0) {
      return undefined;
    }
    // extraSpacingPx 是行内拉伸叠进 letterSpacing 的部分，必须进 key，否则拉伸量不同的行会命中同一段落
    const letterSpacingPx = style.letterSpacingPx + extraSpacingPx;
    // 分段样式也要进 key：同一段文字在不同高亮规则下是不同的段落
    const signature = ranges.length === 0 ? '' : ReaderCanvasRenderer.styleSignature(ranges);
    // 字色也要进 key：选区样式预览会给同一段文字换一套字色重建段落
    // （上游 `paint.color` 逐元素改），若不进 key 会命中旧字色的缓存段落。
    const key = `${style.fontFamilies.join(',')}|${style.fontSizePx}|${style.fontWeight}|${style.italic ? 1 : 0}` +
      `|${style.colorArgb}|${letterSpacingPx}|${Math.round(widthPx)}|${signature}|${value}`;
    const cached = this.paragraphCache.get(key);
    if (cached !== undefined) {
      return cached;
    }
    let built: ReaderCanvasParagraph | undefined = undefined;
    try {
      const textStyle: text.TextStyle = {
        fontFamilies: style.fontFamilies.length > 0 ? style.fontFamilies : undefined,
        fontSize: style.fontSizePx,
        fontWeight: readerCanvasFontWeight(style.fontWeight),
        fontStyle: style.italic ? text.FontStyle.ITALIC : text.FontStyle.NORMAL,
        letterSpacing: letterSpacingPx,
        color: readerCanvasColor(style.colorArgb)
      };
      const paragraphStyle: text.ParagraphStyle = {
        textStyle: textStyle,
        align: text.TextAlign.START,
        maxLines: 1
      };
      const builder = new text.ParagraphBuilder(paragraphStyle, text.FontCollection.getGlobalInstance());
      const segments = ReaderCanvasRenderer.splitStyledSegments(value, ranges);
      if (segments.length <= 1 && ranges.length === 0) {
        builder.pushStyle(textStyle);
        builder.addText(value);
      } else {
        // 分段：每段 pushStyle 后再 addText，等价于老路径的逐样式 Span
        for (const segment of segments) {
          builder.pushStyle(ReaderCanvasRenderer.segmentStyle(textStyle, segment.range));
          builder.addText(segment.text);
          builder.popStyle();
        }
      }
      const paragraph = builder.build();
      // 排版宽度要比测量宽度留一点余量：分页器的宽度是「测量结果 + 字间距」算出来的，
      // 与 Paragraph 自己带 letterSpacing 的真实排版可能差零点几 px；若按 item.width 精确排版，
      // 超出的那一点会被 maxLines:1 直接截掉，等于丢字。余量给一个字号，画的时候仍从 left 起画。
      paragraph.layoutSync(Math.max(1, widthPx) + Math.ceil(Math.max(1, style.fontSizePx)));
      built = { paragraph: paragraph, heightPx: paragraph.getHeight() };
    } catch (error) {
      console.warn(`[ReaderCanvas] 段落构建失败: ${error}`);
      return undefined;
    }
    if (this.paragraphCache.size >= ReaderCanvasRenderer.PARAGRAPH_CACHE_LIMIT) {
      this.paragraphCache.clear();
    }
    this.paragraphCache.set(key, built);
    return built;
  }
}
