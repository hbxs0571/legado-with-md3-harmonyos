/**
 * 「朗读胶囊 ↔ 听书播放页」形变的锚点仓库，对应上游
 * `ui/book/readaloud/morph/ReadAloudMorphState.kt`（318 行）。
 *
 * 与上游的两处结构性差异，都是 ArkTS 能力面决定的，不是简化：
 * 1. **进度不放在本类里**。上游用 `Animatable<Float>` 持有进度，读 `progress.value` 拿到
 *    逐帧插值后的值。ArkTS 的 `animateTo` 逐帧插值发生在渲染层，`@State` 字段本身只在
 *    起止两端被赋值，读它拿不到中间帧。所以本类的方法都收一个 `progress` 参数，
 *    由宿主组件在 build() 里把当前帧的进度传进来。
 * 2. **没有 CompositionLocal**。上游用 `LocalReadAloudMorph` 把状态注入组合树，两端
 *    （胶囊 / 播放页）各自 `LocalReadAloudMorph.current` 取。ArkTS 没有等价机制，
 *    改用模块级单例 `ReadAloudMorphStore`（见文件末尾），语义等价：全应用唯一一份形变锚点。
 *
 * 冻结守卫是这一层的全部价值，不能省：过渡期间（0 < progress < 1）两端上报必须被忽略，
 * 否则面板起点会中途跳位、面色跟着换，收起时尤其明显。
 */

import {
  MorphRect,
  PlayerPanelCornerRadii,
  PlayerCoverMorphFrame,
  PlayerPanelMorphFrame,
  ZERO_CORNER_RADII,
  EMPTY_MORPH_RECT,
  computePanelMorphFrame,
  computeCoverMorphFrame,
  computeMorphVeil,
  morphRectIsEmpty,
} from './PlayerMorphFrames';

/** 胶囊锚点种类：阅读界面可拖拽胶囊 / 底栏式全局胶囊。 */
export enum CapsuleAnchorKind {
  /** 阅读界面里可拖拽的胶囊。 */
  HomeBar = 0,
  /** 全局（底栏式）胶囊。 */
  Global = 1,
}

/** 未知锚点种类（上游用 null 表示「不限」）。 */
export const ANY_ANCHOR_KIND: number = -1;

/** 胶囊进度环的上报值（上游 `CapsuleProgressRing`）。 */
export interface CapsuleProgressRing {
  progress: number;
  color: string;
  strokeWidthPx: number;
}

/** 胶囊与播放页共用的锚点仓库。 */
export class ReadAloudMorphState {
  /** 播放面展开后的目标矩形（宿主容器，即整窗）。 */
  screenBounds: MorphRect = EMPTY_MORPH_RECT;
  /** 宿主容器四角圆角（窗口圆角；无圆角时全 0）。 */
  screenCornerRadii: PlayerPanelCornerRadii = ZERO_CORNER_RADII;

  /**
   * 当前形变进度（0 = 与胶囊重合，1 = 满屏）。
   *
   * 上游由 `Animatable<Float>` 自己持有进度，读 `progress.value` 就能拿到逐帧插值；
   * ArkTS 的 `animateTo` 只在渲染层插值，`@State` 读不到中间帧，所以宿主用
   * `@ohos.animator` 的 `onframe` 把每一帧写进这个字段，供播放页上报时判断守卫。
   */
  currentProgress: number = 0;

  /** 胶囊整体矩形与圆角。 */
  panelStartBounds: MorphRect = EMPTY_MORPH_RECT;
  panelStartCornerRadiusPx: number = 0;

  /**
   * 起点胶囊的底色。
   *
   * 面板在进度 0 时要与胶囊完全重合，所以底色必须由胶囊上报：阅读界面的可拖拽胶囊是
   * 黑白纯色，底栏式胶囊是主题容器色，两者不同，宿主猜不出来。
   * 空串表示「未指定」，此时沿用播放页容器色。
   */
  panelStartColor: string = '';

  /** 胶囊封面矩形与圆角。 */
  coverStartBounds: MorphRect = EMPTY_MORPH_RECT;
  coverStartCornerRadiusPx: number = 0;

  /** 播放页封面页的封面矩形与圆角。 */
  coverEndBounds: MorphRect = EMPTY_MORPH_RECT;
  coverEndCornerRadiusPx: number = 0;

  /** 关闭前是否位于封面页；动画中冻结，目录/歌词返回时在胶囊位置渐显封面。 */
  coverPageVisible: boolean = true;

  /** 胶囊封面的旋转角，形变期间回落到 0。 */
  coverRotationDeg: number = 0;

  /** 用户是否正在拖动进度（胶囊 ↔ 播放页）。 */
  dragging: boolean = false;

  /** 不同播放会话可以共用胶囊位置，但不能把封面当作同一张图片飞行。 */
  capsuleCoverLinked: boolean = true;

  /** 本次展开是否退化为纯淡入（锚点等待失败后固定，迟到的测量不能中途改变路径）。 */
  fadeOnlyOpening: boolean = false;

  /** 起点是否来自书架封面（不受胶囊类型限制，直接作为有效起点）。 */
  isCoverAnchor: boolean = false;

  /** 胶囊进度环。 */
  capsuleProgressRing: CapsuleProgressRing | null = null;

  private latestCoverEndBounds: MorphRect = EMPTY_MORPH_RECT;
  private latestCoverEndRadiusPx: number = 0;

  private expectedAnchorKind: number = ANY_ANCHOR_KIND;
  private panelAnchorKind: number = ANY_ANCHOR_KIND;
  private coverAnchorKind: number = ANY_ANCHOR_KIND;

  /** 播放面是否已完全展开（也是「内容可交互」的判据）。 */
  expanded(progress: number): boolean {
    return progress >= 1;
  }

  /** 内容可见度：前 85% 保持全透明（上游 `val veil get() = computeMorphVeil(progress.value)`）。 */
  veil(progress: number): number {
    return computeMorphVeil(progress);
  }

  /** 过渡期间冻结的判据：0 < progress < 1。 */
  private inTransition(progress: number): boolean {
    return progress > 0 && !this.expanded(progress);
  }

  private panelAnchorMatches(): boolean {
    return this.expectedAnchorKind === ANY_ANCHOR_KIND
      || this.panelAnchorKind === this.expectedAnchorKind;
  }

  private coverAnchorMatches(): boolean {
    return this.expectedAnchorKind === ANY_ANCHOR_KIND
      || this.coverAnchorKind === this.expectedAnchorKind;
  }

  /** 两端锚点是否齐备（路由交接不能用上一种胶囊的残留测量开始动画）。 */
  hasCapsuleAnchors(): boolean {
    return !morphRectIsEmpty(this.panelStartBounds) && !morphRectIsEmpty(this.coverStartBounds)
      && (this.isCoverAnchor || (this.panelAnchorMatches() && this.coverAnchorMatches()));
  }

  reportScreenBounds(bounds: MorphRect): void {
    this.screenBounds = bounds;
  }

  reportScreenCorners(radii: PlayerPanelCornerRadii): void {
    this.screenCornerRadii = radii;
  }

  reportProgressRing(ring: CapsuleProgressRing | null): void {
    this.capsuleProgressRing = ring;
  }

  /** 路由交接不能用上一种胶囊的残留测量开始动画。 */
  expectCapsuleAnchors(progress: number, kind: number): void {
    if (progress <= 0 || this.expanded(progress)) {
      this.expectedAnchorKind = kind;
    }
  }

  reportCapsuleCoverLinked(progress: number, linked: boolean): void {
    if (progress <= 0 || this.expanded(progress)) {
      this.capsuleCoverLinked = linked;
    }
  }

  /**
   * 上报胶囊端点。收起和完全展开时可更新，只有过渡期间冻结。
   *
   * 过渡开始后冻结、完全展开后重新接收真实位置：胶囊可能在启动播放后才出现，
   * 或发生折叠改变尺寸、用户点击时折叠态在展开、路由切换让阅读界面的可拖拽胶囊退出
   * 而底栏式胶囊进场。不冻结的话面板起点会中途跳位、面色跟着换。
   */
  reportPanelStart(progress: number, bounds: MorphRect, cornerRadiusPx: number,
    surfaceColor: string = '', anchorKind: number = ANY_ANCHOR_KIND): void {
    if (this.fadeOnlyOpening || this.inTransition(progress)) {
      return;
    }
    this.panelAnchorKind = anchorKind;
    this.panelStartBounds = bounds;
    this.panelStartCornerRadiusPx = cornerRadiusPx;
    if (surfaceColor.length > 0) {
      this.panelStartColor = surfaceColor;
    }
  }

  /**
   * 上报封面起点。矩形同样只在进度 0 时冻结；旋转角**每次都写**。
   *
   * 旋转角是例外：胶囊封面在形变全程仍在转，飞行封面必须跟着它，落地那一刻才接得上
   * （胶囊自己的封面是同一角度）。冻结它反而会在收尾时看到一次跳角。
   */
  reportCoverStart(progress: number, bounds: MorphRect, cornerRadiusPx: number,
    rotationDeg: number = 0, anchorKind: number = ANY_ANCHOR_KIND): void {
    if (!this.fadeOnlyOpening && (progress <= 0 || this.expanded(progress))) {
      this.coverAnchorKind = anchorKind;
      this.coverStartBounds = bounds;
      this.coverStartCornerRadiusPx = cornerRadiusPx;
    }
    this.reportCoverRotation(rotationDeg);
  }

  /** 旋转不触发布局回调，独立同步当前角度，保留已冻结的几何起点。 */
  reportCoverRotation(rotationDeg: number): void {
    this.coverRotationDeg = rotationDeg;
  }

  /**
   * 上报封面终点。
   *
   * Pager 会把不可见的封面放到屏幕外，不能用它覆盖封面页的真实终点，所以空矩形直接丢弃；
   * 非封面页时只记「最新布局」，等回到封面页再补上。
   */
  reportCoverEnd(bounds: MorphRect, cornerRadiusPx: number): void {
    if (morphRectIsEmpty(bounds)) {
      return;
    }
    this.latestCoverEndBounds = bounds;
    this.latestCoverEndRadiusPx = cornerRadiusPx;
    if (!this.coverPageVisible) {
      return;
    }
    this.coverEndBounds = bounds;
    this.coverEndCornerRadiusPx = cornerRadiusPx;
  }

  reportCoverPageVisible(progress: number, visible: boolean): void {
    if (progress > 0 && !this.expanded(progress)) {
      return;
    }
    this.coverPageVisible = visible;
    // Pager 的最终布局可能先于可见性事件到达；回到封面页时补上最新布局。
    if (visible && !morphRectIsEmpty(this.latestCoverEndBounds)) {
      this.coverEndBounds = this.latestCoverEndBounds;
      this.coverEndCornerRadiusPx = this.latestCoverEndRadiusPx;
    }
  }

  /** 上报来自书架封面的形变锚点。不受胶囊类型限制，直接作为有效起点。 */
  reportBookCoverAnchor(progress: number, bounds: MorphRect, cornerRadiusPx: number): void {
    if (progress > 0 && !this.expanded(progress)) {
      return;
    }
    this.isCoverAnchor = true;
    this.fadeOnlyOpening = false;
    this.panelStartBounds = bounds;
    this.panelStartCornerRadiusPx = cornerRadiusPx;
    this.coverStartBounds = bounds;
    this.coverStartCornerRadiusPx = cornerRadiusPx;
    this.panelStartColor = '';
    this.capsuleProgressRing = null;
  }

  /** 锚点等待失败后固定本次展开为淡入，迟到的测量不能在中途改变路径。 */
  useFadeOnlyOpening(): void {
    this.clearStartAnchors(0);
    this.fadeOnlyOpening = true;
  }

  /** 路由/朗读会话改变后不沿用上一种胶囊的起点。 */
  clearStartAnchors(progress: number): void {
    if (progress > 0 && !this.expanded(progress)) {
      return;
    }
    this.isCoverAnchor = false;
    this.panelStartBounds = EMPTY_MORPH_RECT;
    this.coverStartBounds = EMPTY_MORPH_RECT;
    this.panelStartCornerRadiusPx = 0;
    this.coverStartCornerRadiusPx = 0;
    this.panelStartColor = '';
    this.capsuleProgressRing = null;
  }

  prepareOpeningAnchors(): void {
    this.fadeOnlyOpening = false;
  }

  /** 视觉面形变帧；两端未测量时退化为不做几何插值。 */
  panelFrame(progress: number): PlayerPanelMorphFrame | undefined {
    return computePanelMorphFrame(
      progress,
      this.panelAnchorMatches() ? this.panelStartBounds : EMPTY_MORPH_RECT,
      this.screenBounds,
      this.panelStartCornerRadiusPx,
      0,
      this.screenCornerRadii,
    );
  }

  /** 封面形变帧；缺任一端就没有飞行封面。 */
  coverFrame(progress: number): PlayerCoverMorphFrame | undefined {
    if (!this.capsuleCoverLinked || !this.coverAnchorMatches()
      || morphRectIsEmpty(this.coverStartBounds)) {
      return undefined;
    }
    const start: MorphRect = this.coverStartBounds;
    if (this.coverPageVisible && morphRectIsEmpty(this.coverEndBounds)) {
      return undefined;
    }
    const end: MorphRect = morphRectIsEmpty(this.coverEndBounds) ? start : this.coverEndBounds;
    return computeCoverMorphFrame(
      this.coverPageVisible ? progress : 0,
      start,
      end,
      this.coverStartCornerRadiusPx,
      this.coverEndCornerRadiusPx,
      this.coverRotationDeg,
    );
  }

  /**
   * 手势拖动一整段收起所需的像素距离，用于把位移换算成进度。
   *
   * 上游 `(screenBounds.height * 0.45f).coerceAtLeast(120.dp.toPx())`；
   * `minRangePx` 由调用方按当前密度换算 120vp 后传入。
   */
  dragRangePx(progress: number, minRangePx: number): number {
    const screenHeight: number = this.screenBounds.bottom - this.screenBounds.top;
    const target: number = screenHeight * 0.45;
    return target > minRangePx ? target : minRangePx;
  }
}

/**
 * 形变锚点的全应用单例。
 *
 * 上游靠 `LocalReadAloudMorph`（CompositionLocal）把同一份状态注入胶囊与播放页两端；
 * ArkTS 没有等价机制，用模块级单例承载，语义等价。这是纯动画状态，
 * 不进 ViewModel、不进 UiState、不持久化（上游注释原文如此）。
 */
export class ReadAloudMorphStore {
  private static readonly state: ReadAloudMorphState = new ReadAloudMorphState();

  static get(): ReadAloudMorphState {
    return ReadAloudMorphStore.state;
  }
}
