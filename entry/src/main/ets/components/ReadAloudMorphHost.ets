/**
 * 「朗读胶囊 ↔ 听书播放页」的形变宿主，对应上游 `core/ui/player/PlayerMorphHost.kt`（632 行）。
 *
 * 上游把形变拆成三层，顺序即叠放顺序，本文件照搬：
 * 1. **视觉面**（`MorphPanelSurface`）：始终全屏布局，只按形变帧裁剪轮廓 + 铺底色。
 *    morph 期间零 measure —— 面板不是「缩小的播放页」，而是同一张全屏面被裁成胶囊形状，
 *    所以背景与内容在过渡中不会各自缩放走形。
 * 2. **内容层**（`MorphPlayerContent`）：不做几何缩放，只吃透明度并按同一轮廓裁剪。
 *    不缩放是为了不让文字被非等比拉伸；裁剪是为了让淡入发生在面板之内。
 *    未完全展开时清空语义 + 吞掉触摸（否则会点到看不见的播放页）。
 * 3. **飞行封面**（`MorphFlyingCover`）：唯一同时吃几何插值与内容绘制的元素。
 *
 * 与上游的能力面差异（两条，均为 ArkTS 限制，已在 h 表 H-17 行登记）：
 * - **无预测返回手势**：上游 `PredictiveBackHandler` 用 `event.progress` 逐事件驱动进度；
 *   全 SDK 搜 `predictiveBack` 只命中 `@ohos.multimodalInput.keyCode.d.ts:2020` 的无关注释，
 *   ArkUI 没有等价 API。本地只保留「返回键直接收起」与「下拉手势收起」两条路径。
 * - **无窗口圆角读取**：上游 `Build.VERSION.SDK_INT >= 31` 时读 `insets.getRoundedCorner`；
 *   ArkUI 无对应接口，`screenCornerRadii` 恒为全 0（上游在低版本也是这个行为）。
 */

import { curves, AnimatorOptions, AnimatorResult } from '@kit.ArkUI';
import { PathShape } from '@ohos.arkui.shape';
import {
  MorphRect,
  PlayerPanelCornerRadii,
  PlayerCoverMorphFrame,
  PlayerPanelMorphFrame,
  ZERO_CORNER_RADII,
  EMPTY_MORPH_RECT,
  morphRectIsEmpty,
  computeMorphVeil,
  computeMorphFaceBlend,
  computeMorphPanelAlpha,
  computeCapsuleCoverAlpha,
  computeMorphSettleVelocity,
  computePredictiveMorphProgress,
} from '../readaloud/PlayerMorphFrames';
import { ReadAloudMorphState, ReadAloudMorphStore } from '../readaloud/ReadAloudMorphState';
import { lerpHexColor } from '../data/model/ColorLerp';
import { PlayerBackground } from './PlayerBackground';
import { ImageSeedColorExtractor } from '../data/model/ImageSeedColorExtractor';

/** 流光档背景快照源节点 id：宿主与播放页两边共用（宿主模式背景在宿主里）。 */
export const READ_ALOUD_FLOW_BACKDROP_ID: string = 'read_aloud_flow_backdrop';

/**
 * 展开前最多等待多少个布局帧让胶囊锚点就绪（上游 `PlayerMorphAnchors.kt:8`
 * 的 `PLAYER_ANCHOR_WAIT_FRAMES = 60`）。
 *
 * 胶囊的 `onAreaChange` 比宿主挂载晚一帧才上报，不等待就会永远走纯淡入分支。
 */
const ANCHOR_WAIT_FRAMES: number = 60;
/** 锚点连续稳定多少帧才算就绪（上游 `PlayerMorphAnchors.kt:30` 的 `stableFrames >= 2`）。 */
const ANCHOR_STABLE_FRAMES: number = 2;
/** 逐帧检查的间隔（毫秒）；上游用 `withFrameNanos`，本地按 16ms 一帧轮询。 */
const ANCHOR_WAIT_INTERVAL_MS: number = 16;

/** 两个矩形是否完全相等（上游 Kotlin 的 `Rect` 是值类型，直接用 `==`）。 */
function sameMorphRect(a: MorphRect, b: MorphRect): boolean {
  return a.left === b.left && a.top === b.top && a.right === b.right && a.bottom === b.bottom;
}

/** 拖动结算时用速度投影的秒数（上游 `SETTLE_PROJECTION_SECONDS = 0.1f`）。 */
const SETTLE_PROJECTION_SECONDS: number = 0.1;
/** 收起时一整段拖动的下限距离（上游 `120.dp.toPx()`）。 */
const DRAG_RANGE_MIN_VP: number = 120;
/** 宿主存在判据的进度阈值（上游 `hostPresent = visible || progress > 0.001f`）。 */
const HOST_PRESENT_EPSILON: number = 0.001;

/** 圆角矩形裁剪路径，按像素坐标生成 SVG path 命令。 */
function roundedRectCommands(rect: MorphRect, radii: PlayerPanelCornerRadii): string {
  const left: number = rect.left;
  const top: number = rect.top;
  const right: number = rect.right;
  const bottom: number = rect.bottom;
  const width: number = right - left;
  const height: number = bottom - top;
  if (width <= 0 || height <= 0) {
    return '';
  }
  const maxRadius: number = Math.min(width, height) / 2;
  const clamp = (value: number): number => {
    if (value < 0) {
      return 0;
    }
    return value > maxRadius ? maxRadius : value;
  };
  const tl: number = clamp(radii.topLeft);
  const tr: number = clamp(radii.topRight);
  const br: number = clamp(radii.bottomRight);
  const bl: number = clamp(radii.bottomLeft);
  const parts: string[] = [];
  parts.push(`M${left + tl} ${top}`);
  parts.push(`L${right - tr} ${top}`);
  if (tr > 0) {
    parts.push(`A${tr} ${tr} 0 0 1 ${right} ${top + tr}`);
  }
  parts.push(`L${right} ${bottom - br}`);
  if (br > 0) {
    parts.push(`A${br} ${br} 0 0 1 ${right - br} ${bottom}`);
  }
  parts.push(`L${left + bl} ${bottom}`);
  if (bl > 0) {
    parts.push(`A${bl} ${bl} 0 0 1 ${left} ${bottom - bl}`);
  }
  parts.push(`L${left} ${top + tl}`);
  if (tl > 0) {
    parts.push(`A${tl} ${tl} 0 0 1 ${left + tl} ${top}`);
  }
  parts.push('Z');
  return parts.join(' ');
}

@Component
export struct ReadAloudMorphHost {
  /** 是否应当展开（true = 播放页可见）。 */
  @Prop @Watch('onVisibleChange') visible: boolean = false;
  /** 起点胶囊的底色，空串表示由胶囊上报值决定。 */
  @Prop containerColor: string = '#FFFFFF';
  /** 飞行封面用的封面地址（上游 `appearance.coverPath`）；空串时飞行层退化为纯色块。 */
  @Prop coverUri: string = '';
  /** 封面缺失时的占位底色。 */
  @Prop coverPlaceholderColor: string = '#3A3B42';
  /** 背景层档位（0 纯色 / 1 封面模糊 / 2 流动光 / 3 透明），对应播放页 bgIndex。 */
  @Prop bgIndex: number = 0;
  /** 背景层用的封面地址（与播放页同一份）。 */
  @Prop bgCoverUri: string = '';
  /** 播放页底色（主题 surfacePrimary）。 */
  @Prop bgSurfaceColor: string = '#17181D';
  /** 封面取色种子（上游播放页 `coverSeedColor`，宿主自己算，避免上层重复取色）。 */
  @State private bgSeedColor: string = '';
  /**
   * 播放页内容（顶栏 / 三页 / 底栏），由宿主按形变进度套透明度与裁剪。
   * 只留这一个 @BuilderParam：ArkTS 规定用尾随 builder 语法调用组件时必须有且只有一个。
   */
  @BuilderParam content: () => void = this.emptyBuilder;
  /** 收起动画结束后真正关闭播放页。 */
  onCollapsed: () => void = () => {};

  /** 形变进度：0 = 与胶囊重合，1 = 播放页满屏。 */
  @State private progress: number = 0;
  /** 宿主是否需要存在于树上（收起动画跑完前不能撤）。 */
  @State private hostPresent: boolean = false;
  /** 拖动中（内容层要放行触摸）。 */
  @State private dragging: boolean = false;
  /** 拖动起始进度。 */
  @State private dragStartProgress: number = 0;
  /** 锚点等待已消耗的帧数（上游 `awaitPlayerMorphAnchors` 的 `repeat` 计数）。 */
  private anchorWaitFrames: number = 0;
  /** 锚点连续稳定帧数（上游 `stableFrames`）。 */
  private anchorStableFrames: number = 0;
  /** 上一帧的面板起点矩形，用于稳定性比对。 */
  private anchorPrevPanel: MorphRect = EMPTY_MORPH_RECT;
  /** 上一帧的封面起点矩形，用于稳定性比对。 */
  private anchorPrevCover: MorphRect = EMPTY_MORPH_RECT;

  private morph: ReadAloudMorphState = ReadAloudMorphStore.get();
  private animator: AnimatorResult | null = null;
  /** 宿主容器的像素矩形，用于计算拖动距离。 */
  private hostWidthPx: number = 0;
  private hostHeightPx: number = 0;
  /** 下拉手势累计位移（vp）。 */
  private dragOffsetVp: number = 0;

  @Builder
  emptyBuilder() {
  }

  aboutToAppear(): void {
    this.loadBgSeedColor();
    if (this.visible) {
      this.open();
    }
  }

  /** 封面取色（上游播放页同一套 `ImageSeedColorExtractor`）。 */
  private loadBgSeedColor(): void {
    if (this.bgCoverUri.length === 0) {
      this.bgSeedColor = '';
      return;
    }
    ImageSeedColorExtractor.extract(this.bgCoverUri).then((color: string) => {
      this.bgSeedColor = color;
    }).catch(() => {
      this.bgSeedColor = '';
    });
  }

  /** 背景实际明暗（上游播放页 `isDarkBg`：封面模糊恒暗，其余跟随底色明暗）。 */
  private bgDark(): boolean {
    if (this.bgIndex === 1) {
      return true;
    }
    return !this.isLightColor(this.bgSurfaceColor);
  }

  private isLightColor(hex: string): boolean {
    const h: string = hex.replace('#', '');
    if (h.length < 6) {
      return false;
    }
    const r: number = parseInt(h.substring(0, 2), 16);
    const g: number = parseInt(h.substring(2, 4), 16);
    const b: number = parseInt(h.substring(4, 6), 16);
    return (r * 299 + g * 587 + b * 114) / 1000 > 128;
  }

  aboutToDisappear(): void {
    this.stopAnimator();
    this.morph.clearStartAnchors(this.progress);
  }

  /** 外部 visible 变化：展开或收起。 */
  onVisibleChange(): void {
    if (this.visible) {
      this.open();
    } else {
      this.collapse();
    }
  }

  private open(): void {
    this.hostPresent = true;
    if (this.progress <= 0) {
      this.morph.prepareOpeningAnchors();
      // 上游 `PlayerMorphHost.kt:135-143` 的 `LaunchedEffect`：先冻结起点，
      // 再 `awaitPlayerMorphAnchors` 等锚点稳定，拿不到才退化为纯淡入。
      this.awaitAnchorsThenAnimate();
      return;
    }
    this.animateTo(1, 0);
  }

  /**
   * 等锚点稳定再展开（上游 `PlayerMorphAnchors.kt:11-35` 的 `awaitPlayerMorphAnchors`）。
   *
   * 逐帧比对 `panelStartBounds` 与 `coverStartBounds`：只有「屏幕矩形非空、封面终点就绪、
   * 胶囊锚点齐全」且连续 `ANCHOR_STABLE_FRAMES` 帧不变时才返回 true；
   * 最多等 `ANCHOR_WAIT_FRAMES` 帧，超时就退化为纯淡入（不虚构坐标）。
   */
  private awaitAnchorsThenAnimate(): void {
    // 已由书架封面提供精准锚点时立即就绪，无需等待胶囊（上游 `:16`）。
    if (this.morph.isCoverAnchor && !morphRectIsEmpty(this.morph.panelStartBounds)) {
      this.animateTo(1, 0);
      return;
    }
    this.anchorWaitFrames = 0;
    this.anchorStableFrames = 0;
    this.anchorPrevPanel = EMPTY_MORPH_RECT;
    this.anchorPrevCover = EMPTY_MORPH_RECT;
    this.tickAnchorWait();
  }

  /** 单帧锚点检查；未就绪就排下一帧（等价上游 `withFrameNanos { }` 循环）。 */
  private tickAnchorWait(): void {
    if (this.anchorWaitFrames >= ANCHOR_WAIT_FRAMES) {
      // 超时：本次展开固定为淡入，迟到的测量不能在中途改变路径（上游 `:142`）。
      this.morph.useFadeOnlyOpening();
      this.animateTo(1, 0);
      return;
    }
    this.anchorWaitFrames++;
    const panel: MorphRect = this.morph.panelStartBounds;
    const cover: MorphRect = this.morph.coverStartBounds;
    const ready: boolean = !morphRectIsEmpty(this.morph.screenBounds)
      && (!this.morph.coverPageVisible || !this.morph.capsuleCoverLinked
        || !morphRectIsEmpty(this.morph.coverEndBounds))
      && this.morph.hasCapsuleAnchors();
    const stable: boolean = ready && sameMorphRect(panel, this.anchorPrevPanel)
      && sameMorphRect(cover, this.anchorPrevCover);
    this.anchorStableFrames = stable ? this.anchorStableFrames + 1 : 0;
    if (this.anchorStableFrames >= ANCHOR_STABLE_FRAMES) {
      this.animateTo(1, 0);
      return;
    }
    this.anchorPrevPanel = panel;
    this.anchorPrevCover = cover;
    setTimeout(() => { this.tickAnchorWait(); }, ANCHOR_WAIT_INTERVAL_MS);
  }

  private collapse(): void {
    if (this.progress <= 0) {
      this.hostPresent = false;
      this.onCollapsed();
      return;
    }
    this.animateTo(0, 0);
  }

  /**
   * 驱动进度动画。
   *
   * ArkTS 的 `animateTo` 逐帧插值在渲染层完成，`@State` 字段本身只在起止两端被赋值，
   * 读它拿不到中间帧。所以这里用 `@ohos.animator` 的 `onframe` 回调把每一帧的进度
   * 显式写进 `@State` —— 形变的视觉面、内容层、飞行封面全靠这个值驱动。
   */
  private animateTo(target: number, initialVelocity: number): void {
    this.stopAnimator();
    const from: number = this.progress;
    const to: number = target < 0 ? 0 : (target > 1 ? 1 : target);
    const velocity: number = computeMorphSettleVelocity(from, to, initialVelocity);
    // 上游用临界阻尼弹簧（dampingRatio 1、stiffness 260）；本地折算成等价的时长与曲线。
    // 速度越大时长越短，保持「甩得越狠收得越快」的手感。
    const baseDuration: number = 380;
    const speedBoost: number = Math.min(220, Math.abs(velocity) * 90);
    const duration: number = Math.max(120, Math.round(baseDuration - speedBoost));
    const options: AnimatorOptions = {
      duration: duration,
      easing: 'cubic-bezier(0.2, 0, 0, 1)',
      delay: 0,
      fill: 'forwards',
      direction: 'normal',
      iterations: 1,
      begin: from,
      end: to,
    };
    const created: AnimatorResult = this.getUIContext().createAnimator(options);
    this.animator = created;
    created.onframe = (value: number): void => {
      this.progress = value;
      this.morph.currentProgress = value;
    };
    created.onfinish = (): void => {
      this.progress = to;
      this.morph.currentProgress = to;
      this.dragging = false;
      this.animator = null;
      if (to <= 0) {
        this.hostPresent = false;
        this.onCollapsed();
      }
    };
    created.play();
  }

  private stopAnimator(): void {
    if (this.animator !== null) {
      this.animator.cancel();
      this.animator = null;
    }
  }

  /** 面板轮廓：起点与终点任一未测量时不裁剪（上游 `frame == null` 分支）。 */
  private panelFrame(): PlayerPanelMorphFrame | undefined {
    return this.morph.panelFrame(this.progress);
  }

  /** 视觉面透明度（上游 `computeMorphPanelAlpha`）。 */
  private panelAlpha(): number {
    if (this.panelFrame() === undefined) {
      return computeMorphVeil(this.progress);
    }
    return computeMorphPanelAlpha(this.progress);
  }

  /** 内容可见度（上游 `morph.veil`）。 */
  private contentAlpha(): number {
    return computeMorphVeil(this.progress);
  }

  /** 底色交接（上游 `computeMorphFaceBlend`）：胶囊的脸 → 播放页底色。 */
  private surfaceColor(): string {
    const collapsed: string = this.morph.panelStartColor.length > 0
      ? this.morph.panelStartColor : this.containerColor;
    if (this.panelFrame() === undefined) {
      return this.containerColor;
    }
    return lerpHexColor(collapsed, this.containerColor, computeMorphFaceBlend(this.progress));
  }

  /** 背景层透明度：起点是胶囊的脸，展开后才是播放页背景。 */
  private backgroundAlpha(): number {
    if (this.panelFrame() === undefined) {
      return 1;
    }
    return computeMorphFaceBlend(this.progress);
  }

  /**
   * 飞行封面帧。
   *
   * 上游把帧计算放进 `graphicsLayer` 的延迟读取里，避免每帧重组导致 AsyncImage 重发请求；
   * ArkTS 的 `@State` 一改就会重组，所以这里只在**几何**上跟随帧，封面图本身用
   * 固定尺寸的 `Image` + `objectFit` 承载，不重建节点。
   */
  private coverFrame(): PlayerCoverMorphFrame | undefined {
    return this.morph.coverFrame(this.progress);
  }

  /** 下拉手势的进度换算区间（像素）。 */
  private dragRangePx(): number {
    const minPx: number = this.getUIContext().vp2px(DRAG_RANGE_MIN_VP);
    return this.morph.dragRangePx(this.progress, minPx);
  }

  private beginDrag(): void {
    this.stopAnimator();
    this.dragging = true;
    this.dragStartProgress = this.progress;
    this.dragOffsetVp = 0;
    this.morph.dragging = true;
  }

  private onDragUpdate(offsetYVp: number): void {
    // 只在向下拖时换算进度；向上拖在满屏态无意义（上游 `dragAmount < 0 && progress >= 1` 早退）。
    const delta: number = offsetYVp - this.dragOffsetVp;
    this.dragOffsetVp = offsetYVp;
    if (delta < 0 && this.progress >= 1) {
      return;
    }
    const rangePx: number = this.dragRangePx();
    const rangeVp: number = this.getUIContext().px2vp(rangePx);
    if (rangeVp <= 0) {
      return;
    }
    const next: number = this.progress - delta / rangeVp;
    this.progress = next < 0 ? 0 : (next > 1 ? 1 : next);
  }

  private finishDrag(velocityYVp: number): void {
    this.morph.dragging = false;
    // 上游用速度投影 0.1s 后的进度决定吸附方向（`SETTLE_PROJECTION_SECONDS`）。
    const rangePx: number = this.dragRangePx();
    const rangeVp: number = this.getUIContext().px2vp(rangePx);
    const projected: number = rangeVp > 0
      ? this.progress - (velocityYVp * SETTLE_PROJECTION_SECONDS) / rangeVp : this.progress;
    const target: number = projected >= 0.5 ? 1 : 0;
    this.animateTo(target, -velocityYVp / Math.max(1, rangeVp));
  }

  private onDragCancel(): void {
    this.morph.dragging = false;
    this.animateTo(this.progress >= 0.5 ? 1 : 0, 0);
  }

  /**
   * 记录宿主容器矩形，供拖动距离换算。
   *
   * 上游用 `onGloballyPositioned` 上报 `screenBounds`；本地在 `onAreaChange` 里换算成像素。
   */
  private reportHostArea(widthVp: number, heightVp: number): void {
    const context = this.getUIContext();
    this.hostWidthPx = context.vp2px(widthVp);
    this.hostHeightPx = context.vp2px(heightVp);
    const bounds: MorphRect = {
      left: 0,
      top: 0,
      right: this.hostWidthPx,
      bottom: this.hostHeightPx,
    };
    this.morph.reportScreenBounds(bounds);
    this.morph.reportScreenCorners(ZERO_CORNER_RADII);
  }

  /** 内容层是否可交互（上游 `expanded`）。 */
  private contentInteractive(): boolean {
    return this.progress >= 1;
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      if (this.hostPresent) {
        // ---- 第 1 层：视觉面 ----
        // 全屏布局不变，只按形变帧裁剪轮廓。完全展开后取消裁剪（上游
        // `clip = !morph.expanded && frame != null && !screen.isEmpty`）。
        Stack({ alignContent: Alignment.TopStart }) {
          PlayerBackground({
            bgIndex: this.bgIndex,
            coverUri: this.bgCoverUri,
            seedColor: this.bgSeedColor,
            dark: this.bgDark(),
            surfaceColor: this.bgSurfaceColor,
          })
        }
        .width('100%').height('100%')
        // 流光档的文字玻璃要拿这张背景做快照（上游 `rememberBlurBackdrop()`）；
        // 宿主模式下背景画在这里，id 必须挂在宿主这一层，播放页里那份不渲染。
        .id(READ_ALOUD_FLOW_BACKDROP_ID)
        .backgroundColor(this.surfaceColor())
        .opacity(this.panelAlpha())
        .clipShape(this.panelClipShape())
        .hitTestBehavior(HitTestMode.None)

        // ---- 第 2 层：内容层 ----
        // 不做几何缩放，只吃透明度并按同一轮廓裁剪；未展开时清空语义 + 吞掉触摸。
        Stack({ alignContent: Alignment.TopStart }) {
          this.content()
        }
        .width('100%').height('100%')
        .opacity(this.contentAlpha())
        .clipShape(this.panelClipShape())
        .accessibilityLevel(this.contentInteractive() ? 'auto' : 'no')
        .hitTestBehavior(this.contentInteractive() || this.dragging
          ? HitTestMode.Default : HitTestMode.None)

        // ---- 第 3 层：飞行封面 ----
        this.FlyingCover()

      }
    }
    .width('100%').height('100%')
    // 下拉收起手势。
    //
    // 上游 `PlayerMorphHost.kt:257-300` 把 `detectVerticalDragGestures` 挂在包裹内容的
    // 同一个容器上，不是独立叠一层透明层 —— 叠层会被内容层子节点先吃掉竖直手势
    // （实测 `beginDrag` 零命中）。这里同样挂在根容器，用 `parallelGesture` 让父子
    // 都能收到：父级只在「向下拖」时改进度，向上拖不动进度（等价上游
    // `dragAmount < 0f && morph.progress.value >= 1f` 的早退不消费）。
    .parallelGesture(
      PanGesture({ direction: PanDirection.Vertical, distance: 5 })
        .onActionStart(() => { this.beginDrag(); })
        .onActionUpdate((event: GestureEvent) => { this.onDragUpdate(event.offsetY); })
        .onActionEnd((event: GestureEvent) => { this.finishDrag(event.velocityY); })
        .onActionCancel(() => { this.onDragCancel(); })
    )
    .onAreaChange((_oldValue: Area, newValue: Area) => {
      this.reportHostArea(Number(newValue.width), Number(newValue.height));
    })
  }

  /** 面板轮廓裁剪形状；帧缺失时返回空路径（不裁剪）。 */
  private panelClipShape(): PathShape | undefined {
    const frame: PlayerPanelMorphFrame | undefined = this.panelFrame();
    if (frame === undefined || this.progress >= 1) {
      return undefined;
    }
    const screen: MorphRect = this.morph.screenBounds;
    const local: MorphRect = {
      left: frame.bounds.left - screen.left,
      top: frame.bounds.top - screen.top,
      right: frame.bounds.right - screen.left,
      bottom: frame.bounds.bottom - screen.top,
    };
    const commands: string = roundedRectCommands(local, frame.cornerRadii);
    if (commands.length === 0) {
      return undefined;
    }
    return new PathShape({ commands: commands });
  }

  /**
   * 飞行封面：唯一同时吃几何插值与内容绘制的元素。
   *
   * 上游三条取舍照搬：① 封面页不交叉淡出（进度到 1 才让位给页面封面）；
   * ② 帧只用于几何，封面图用固定解码尺寸承载，避免每帧重建导致重新发请求；
   * ③ 按帧的真实宽高重新布局，而不是非等比 scale（否则封面会被压扁）。
   */
  @Builder
  FlyingCover() {
    if (this.coverFrame() !== undefined) {
      Stack() {
        if (this.coverUri.length > 0) {
          Image(this.coverUri)
            .width('100%').height('100%')
            .objectFit(ImageFit.Cover)
        } else {
          Column()
            .width('100%').height('100%')
            .backgroundColor(this.coverPlaceholderColor)
        }
      }
      .width(this.coverFrameWidthVp())
      .height(this.coverFrameHeightVp())
      .borderRadius(this.coverFrameRadiusVp())
      .clip(true)
      .position({ x: this.coverFrameLeftVp(), y: this.coverFrameTopVp() })
      .opacity(this.flyingCoverAlpha())
      .rotate({ angle: this.coverFrameRotation() })
      .hitTestBehavior(HitTestMode.None)
      .zIndex(2)
    }
  }

  /** 飞行封面透明度（上游 `computeMorphFlyingCoverAlpha`）。 */
  private flyingCoverAlpha(): number {
    if (this.progress <= 0 || this.progress >= 1) {
      return 0;
    }
    return this.morph.coverPageVisible ? 1 : computeCapsuleCoverAlpha(this.progress);
  }

  private coverFrameRotation(): number {
    const frame: PlayerCoverMorphFrame | undefined = this.coverFrame();
    return frame === undefined ? 0 : frame.imageRotationDeg;
  }

  private coverFrameLeftVp(): number {
    const frame: PlayerCoverMorphFrame | undefined = this.coverFrame();
    if (frame === undefined) {
      return 0;
    }
    const screen: MorphRect = this.morph.screenBounds;
    return this.getUIContext().px2vp(frame.bounds.left - screen.left);
  }

  private coverFrameTopVp(): number {
    const frame: PlayerCoverMorphFrame | undefined = this.coverFrame();
    if (frame === undefined) {
      return 0;
    }
    const screen: MorphRect = this.morph.screenBounds;
    return this.getUIContext().px2vp(frame.bounds.top - screen.top);
  }

  private coverFrameWidthVp(): number {
    const frame: PlayerCoverMorphFrame | undefined = this.coverFrame();
    if (frame === undefined) {
      return 0;
    }
    return this.getUIContext().px2vp(frame.bounds.right - frame.bounds.left);
  }

  private coverFrameHeightVp(): number {
    const frame: PlayerCoverMorphFrame | undefined = this.coverFrame();
    if (frame === undefined) {
      return 0;
    }
    return this.getUIContext().px2vp(frame.bounds.bottom - frame.bounds.top);
  }

  private coverFrameRadiusVp(): number {
    const frame: PlayerCoverMorphFrame | undefined = this.coverFrame();
    if (frame === undefined) {
      return 0;
    }
    return this.getUIContext().px2vp(frame.cornerRadiusPx);
  }
}
