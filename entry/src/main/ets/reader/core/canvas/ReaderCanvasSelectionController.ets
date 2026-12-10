/**
 * 画布选择（长按选词/手柄/放大镜/菜单定位）
 *
 * 从 `pages/ReaderPage.ets` 抽出（批12 拆分 ReaderPage，B 方案）。
 *
 * 搬迁纪律：方法体逐字照抄；页面侧的 `this.xxx` 由本类的同名访问器 / 转发方法解析，
 * 因此被搬方法体一行未改。
 */

import { AnimatorResult, Magnifier } from '@kit.ArkUI';
import { LocalReaderLineItem } from '../../../pages/LocalReaderPaginator';
import { LocalReaderPage } from '../../../pages/LocalReaderPaginator';
import { ReaderCanvasDrawRequest, ReaderCanvasPositionHit } from '../../ReaderCanvasSurface';
import { ReaderCanvasRenderController } from './ReaderCanvasRenderController.ets';
import { ReaderCanvasRenderer } from '../../ReaderCanvasSurface';
import { ReaderHaptics } from '../../../data/model/ReaderHaptics';
import { ReaderSelectionEndpoint, ReaderSelectionState, selectionEndExclusive, selectionEnsureOrder, selectionExtend, selectionMoveEndpoint, selectionSelectedText, selectionStart, selectionStartAt, selectionStartWordAt, selectionVisualEndEndpoint, selectionVisualStartEndpoint } from '../selection/ReaderSelection';
import { appContainer } from '../../../di/AppContainer';
import { readerCanvasHandleDistance } from '../style/ReaderCanvasStyleCodec';

interface ReaderMarkingRange {
  start: number;
  end: number;
}

/**
 * 页面 struct 上被本簇方法引用的静态常量镜像（改名 ReaderPageStatics，
 * 避免与页面同名 struct 在类型空间冲突）。
 * struct 搬不走，但这些值是布局/标识常量，镜像后方法体只需把前缀换成本类名。
 */
class ReaderPageStatics {
  static readonly CANVAS_HANDLE_FADE_IN_MILLIS: number = 140;
  static readonly CANVAS_HANDLE_FADE_OUT_MILLIS: number = 90;
  static readonly CANVAS_ID: string = 'reader_canvas';
  static readonly STACK_ID: string = 'reader_root_stack';
}

/** ReaderCanvasSelectionController 所需的宿主能力。页面侧用 struct 直接实现本接口。 */
export interface ReaderCanvasSelectionHost {
  // ---- 状态（页面 @State / @Prop / 字段的 get/set 桥）----
  getCanvasSelectionDragging(): number;
  setCanvasSelectionDragging(next: number): void;
  getCanvasSelectionEnd(): number;
  setCanvasSelectionEnd(next: number): void;
  getCanvasSelectionMenuClosing(): boolean;
  setCanvasSelectionMenuClosing(next: boolean): void;
  getCanvasSelectionMenuHeightVp(): number;
  getCanvasSelectionMenuProgress(): number;
  setCanvasSelectionMenuProgress(next: number): void;
  getCanvasSelectionMenuVisible(): boolean;
  setCanvasSelectionMenuVisible(next: boolean): void;
  getCanvasSelectionMenuWidthVp(): number;
  getCanvasSelectionMenuX(): number;
  setCanvasSelectionMenuX(next: number): void;
  getCanvasSelectionMenuY(): number;
  setCanvasSelectionMenuY(next: number): void;
  getCanvasSelectionStart(): number;
  setCanvasSelectionStart(next: number): void;
  getCurrentPageIndex(): number;
  getLocalReaderPages(): LocalReaderPage[];
  getLocalSemanticContent(): string;
  getReaderContentWidth(): number;
  getScrollOffset(): number;
  getSelectVibrator(): boolean;
  getSelectionMenuMoreVisible(): boolean;
  setSelectionMenuMoreVisible(next: boolean): void;
  getViewportHeight(): number;
  getCanvasHandleDragCenterYPx(): number | undefined;
  setCanvasHandleDragCenterYPx(next: number | undefined): void;
  getCanvasHandleEndAlpha(): number;
  setCanvasHandleEndAlpha(next: number): void;
  getCanvasHandleEndTopY(): number;
  setCanvasHandleEndTopY(next: number): void;
  getCanvasHandleEndX(): number;
  setCanvasHandleEndX(next: number): void;
  getCanvasHandleEndY(): number;
  setCanvasHandleEndY(next: number): void;
  getCanvasHandleGrabOffsetX(): number;
  setCanvasHandleGrabOffsetX(next: number): void;
  getCanvasHandleGrabOffsetY(): number;
  setCanvasHandleGrabOffsetY(next: number): void;
  getCanvasHandleStartAlpha(): number;
  setCanvasHandleStartAlpha(next: number): void;
  getCanvasHandleStartTopY(): number;
  setCanvasHandleStartTopY(next: number): void;
  getCanvasHandleStartX(): number;
  setCanvasHandleStartX(next: number): void;
  getCanvasHandleStartY(): number;
  setCanvasHandleStartY(next: number): void;
  getCanvasSelection(): ReaderSelectionState | undefined;
  setCanvasSelection(next: ReaderSelectionState | undefined): void;
  getOnSelectionMenuVisibilityChange(): (visible: boolean) => void;
  setOnSelectionMenuVisibilityChange(next: (visible: boolean) => void): void;
  getPendingMarkingEnd(): number;
  setPendingMarkingEnd(next: number): void;
  getPendingMarkingStart(): number;
  setPendingMarkingStart(next: number): void;
  getPendingMarkingText(): string;
  setPendingMarkingText(next: string): void;
  getReaderCanvasOffsetYVp(): number;
  setReaderCanvasOffsetYVp(next: number): void;
  getReaderCanvasRenderer(): ReaderCanvasRenderer;
  setReaderCanvasRenderer(next: ReaderCanvasRenderer): void;
  getSelectionMagnifier(): Magnifier | null;
  setSelectionMagnifier(next: Magnifier | null): void;

  // ---- 页面动作 ----
  getUIContext(): UIContext;
  readonly readerCanvasRenderControllerLogic: ReaderCanvasRenderController;
  getChapterIndex(): number;
  usesCanvasScroll(): boolean;
}

/** 画布选择（长按选词/手柄/放大镜/菜单定位） 逻辑。构造时接管宿主引用。 */
export class ReaderCanvasSelectionController {
  private host: ReaderCanvasSelectionHost;

  private canvasHandleAnimator: AnimatorResult | undefined = undefined;
  private canvasLongPressTimer: number = -1;
  private canvasSelectionMenuAnimator: AnimatorResult | undefined = undefined;
  private pendingMarkingRanges: Map<number, ReaderMarkingRange> = new Map<number, ReaderMarkingRange>();
  private selectionMagnifierBound: boolean = false;

  constructor(host: ReaderCanvasSelectionHost) {
    this.host = host;
  }

  // ===== 访问器：把页面侧 get/set 桥成「像字段一样」的成员 =====

  get canvasSelectionDragging(): number {
    return this.host.getCanvasSelectionDragging();
  }

  set canvasSelectionDragging(next: number) {
    this.host.setCanvasSelectionDragging(next);
  }

  get canvasSelectionEnd(): number {
    return this.host.getCanvasSelectionEnd();
  }

  set canvasSelectionEnd(next: number) {
    this.host.setCanvasSelectionEnd(next);
  }

  get canvasSelectionMenuClosing(): boolean {
    return this.host.getCanvasSelectionMenuClosing();
  }

  set canvasSelectionMenuClosing(next: boolean) {
    this.host.setCanvasSelectionMenuClosing(next);
  }

  get canvasSelectionMenuHeightVp(): number {
    return this.host.getCanvasSelectionMenuHeightVp();
  }

  get canvasSelectionMenuProgress(): number {
    return this.host.getCanvasSelectionMenuProgress();
  }

  set canvasSelectionMenuProgress(next: number) {
    this.host.setCanvasSelectionMenuProgress(next);
  }

  get canvasSelectionMenuVisible(): boolean {
    return this.host.getCanvasSelectionMenuVisible();
  }

  set canvasSelectionMenuVisible(next: boolean) {
    this.host.setCanvasSelectionMenuVisible(next);
  }

  get canvasSelectionMenuWidthVp(): number {
    return this.host.getCanvasSelectionMenuWidthVp();
  }

  get canvasSelectionMenuX(): number {
    return this.host.getCanvasSelectionMenuX();
  }

  set canvasSelectionMenuX(next: number) {
    this.host.setCanvasSelectionMenuX(next);
  }

  get canvasSelectionMenuY(): number {
    return this.host.getCanvasSelectionMenuY();
  }

  set canvasSelectionMenuY(next: number) {
    this.host.setCanvasSelectionMenuY(next);
  }

  get canvasSelectionStart(): number {
    return this.host.getCanvasSelectionStart();
  }

  set canvasSelectionStart(next: number) {
    this.host.setCanvasSelectionStart(next);
  }

  get currentPageIndex(): number {
    return this.host.getCurrentPageIndex();
  }

  get localReaderPages(): LocalReaderPage[] {
    return this.host.getLocalReaderPages();
  }

  get localSemanticContent(): string {
    return this.host.getLocalSemanticContent();
  }

  get readerContentWidth(): number {
    return this.host.getReaderContentWidth();
  }

  get scrollOffset(): number {
    return this.host.getScrollOffset();
  }

  get selectVibrator(): boolean {
    return this.host.getSelectVibrator();
  }

  get selectionMenuMoreVisible(): boolean {
    return this.host.getSelectionMenuMoreVisible();
  }

  set selectionMenuMoreVisible(next: boolean) {
    this.host.setSelectionMenuMoreVisible(next);
  }

  get viewportHeight(): number {
    return this.host.getViewportHeight();
  }

  get canvasHandleDragCenterYPx(): number | undefined {
    return this.host.getCanvasHandleDragCenterYPx();
  }

  set canvasHandleDragCenterYPx(next: number | undefined) {
    this.host.setCanvasHandleDragCenterYPx(next);
  }

  get canvasHandleEndAlpha(): number {
    return this.host.getCanvasHandleEndAlpha();
  }

  set canvasHandleEndAlpha(next: number) {
    this.host.setCanvasHandleEndAlpha(next);
  }

  get canvasHandleEndTopY(): number {
    return this.host.getCanvasHandleEndTopY();
  }

  set canvasHandleEndTopY(next: number) {
    this.host.setCanvasHandleEndTopY(next);
  }

  get canvasHandleEndX(): number {
    return this.host.getCanvasHandleEndX();
  }

  set canvasHandleEndX(next: number) {
    this.host.setCanvasHandleEndX(next);
  }

  get canvasHandleEndY(): number {
    return this.host.getCanvasHandleEndY();
  }

  set canvasHandleEndY(next: number) {
    this.host.setCanvasHandleEndY(next);
  }

  get canvasHandleGrabOffsetX(): number {
    return this.host.getCanvasHandleGrabOffsetX();
  }

  set canvasHandleGrabOffsetX(next: number) {
    this.host.setCanvasHandleGrabOffsetX(next);
  }

  get canvasHandleGrabOffsetY(): number {
    return this.host.getCanvasHandleGrabOffsetY();
  }

  set canvasHandleGrabOffsetY(next: number) {
    this.host.setCanvasHandleGrabOffsetY(next);
  }

  get canvasHandleStartAlpha(): number {
    return this.host.getCanvasHandleStartAlpha();
  }

  set canvasHandleStartAlpha(next: number) {
    this.host.setCanvasHandleStartAlpha(next);
  }

  get canvasHandleStartTopY(): number {
    return this.host.getCanvasHandleStartTopY();
  }

  set canvasHandleStartTopY(next: number) {
    this.host.setCanvasHandleStartTopY(next);
  }

  get canvasHandleStartX(): number {
    return this.host.getCanvasHandleStartX();
  }

  set canvasHandleStartX(next: number) {
    this.host.setCanvasHandleStartX(next);
  }

  get canvasHandleStartY(): number {
    return this.host.getCanvasHandleStartY();
  }

  set canvasHandleStartY(next: number) {
    this.host.setCanvasHandleStartY(next);
  }

  get canvasSelection(): ReaderSelectionState | undefined {
    return this.host.getCanvasSelection();
  }

  set canvasSelection(next: ReaderSelectionState | undefined) {
    this.host.setCanvasSelection(next);
  }

  get onSelectionMenuVisibilityChange(): (visible: boolean) => void {
    return this.host.getOnSelectionMenuVisibilityChange();
  }

  set onSelectionMenuVisibilityChange(next: (visible: boolean) => void) {
    this.host.setOnSelectionMenuVisibilityChange(next);
  }

  get pendingMarkingEnd(): number {
    return this.host.getPendingMarkingEnd();
  }

  set pendingMarkingEnd(next: number) {
    this.host.setPendingMarkingEnd(next);
  }

  get pendingMarkingStart(): number {
    return this.host.getPendingMarkingStart();
  }

  set pendingMarkingStart(next: number) {
    this.host.setPendingMarkingStart(next);
  }

  get pendingMarkingText(): string {
    return this.host.getPendingMarkingText();
  }

  set pendingMarkingText(next: string) {
    this.host.setPendingMarkingText(next);
  }

  get readerCanvasOffsetYVp(): number {
    return this.host.getReaderCanvasOffsetYVp();
  }

  set readerCanvasOffsetYVp(next: number) {
    this.host.setReaderCanvasOffsetYVp(next);
  }

  get readerCanvasRenderer(): ReaderCanvasRenderer {
    return this.host.getReaderCanvasRenderer();
  }

  set readerCanvasRenderer(next: ReaderCanvasRenderer) {
    this.host.setReaderCanvasRenderer(next);
  }

  get selectionMagnifier(): Magnifier | null {
    return this.host.getSelectionMagnifier();
  }

  set selectionMagnifier(next: Magnifier | null) {
    this.host.setSelectionMagnifier(next);
  }

  getUIContext(): UIContext {
    return this.host.getUIContext();
  }

  get readerCanvasRenderControllerLogic(): ReaderCanvasRenderController {
    return this.host.readerCanvasRenderControllerLogic;
  }

  // ===== 簇外页面方法的同名转发（方法体因此不用改） =====

  getChapterIndex(): number {
    return this.host.getChapterIndex();
  }

  usesCanvasScroll(): boolean {
    return this.host.usesCanvasScroll();
  }

  // ===== 以下方法体逐字照抄自 ReaderPage.ets =====

  /**
   * 划词菜单进出场：进度 0→1 淡入 + 缩放 0.94→1；关闭时 1→0 淡出 + 缩放 1→0.96。
   *
   * 时长与比例照上游 `SelectionMenuMotion.kt`：入场淡入 360ms、缩放 400ms（整段统一按 400ms
   * 跑完，透明度先到 1）、退场淡出 320ms、缩放 280ms（整段按 320ms）。
   */
  animateCanvasSelectionMenu(show: boolean): void {
    if (this.canvasSelectionMenuAnimator !== undefined) {
      this.canvasSelectionMenuAnimator.cancel();
      this.canvasSelectionMenuAnimator = undefined;
    }
    const context = this.getUIContext();
    const duration = show ? 400 : 320;
    const startProgress = this.canvasSelectionMenuProgress;
    const endProgress = show ? 1 : 0;
    if (startProgress === endProgress) {
      return;
    }
    // 上游 SelectionMenuMotion.kt:26/30 的 ENTER_SCALE = 0.94f、EXIT_SCALE = 0.96f 不对称，
    // 缩放目标值由方向决定，先记下方向再跑帧。
    this.canvasSelectionMenuClosing = !show;
    if (!show) {
      // 上游 TextActionSelectionMenu.kt:115-119：`LaunchedEffect(menuState) {
      //   if (menuState == null) showMoreMenu = false }` —— 菜单一消失，二级弹层开关立刻归位。
      // 本地所有关闭路径都会走到这里，写在此处即等价，不必逐处补。
      this.selectionMenuMoreVisible = false;
    }
    const animator = context.createAnimator({
      duration, easing: 'ease-out', delay: 0, fill: 'forwards', direction: 'normal',
      iterations: 1, begin: 0, end: 1
    });
    animator.onFrame = (progress: number) => {
      const value = Math.max(0, Math.min(1, progress));
      this.canvasSelectionMenuProgress = startProgress + (endProgress - startProgress) * value;
    };
    animator.onFinish = () => {
      this.canvasSelectionMenuProgress = endProgress;
      this.canvasSelectionMenuAnimator = undefined;
    };
    this.canvasSelectionMenuAnimator = animator;
    animator.play();
  }

  /**
   * 菜单锚点：默认贴选区**下沿**（上游 `TextActionSelectionMenu.kt:674-735`）。
   *
   * 上游把菜单放在选区下方，并给末端选择柄留出净空（柄圆心在行底 +7dp、直径 14dp，
   * 预留 14dp）；只有下方放不下、上方放得下时才翻到上方。本地原来优先弹上方，
   * 选页面顶部第一行时菜单会盖住页眉，改成同一口径。
   */
  refreshCanvasSelectionMenuAnchor(request: ReaderCanvasDrawRequest): void {
    const context = this.getUIContext();
    // 选区坐标是画布局部 px，菜单定位在外层 Stack 里，所以要加上画布自身在 Stack 中的偏移
    const offsetVp = this.readerCanvasOffsetYVp;
    const topVp = offsetVp + context.px2vp(Math.max(0, request.selectionTopY));
    const bottomVp = offsetVp + context.px2vp(Math.max(0, request.selectionBottomY));
    const centerVp = context.px2vp((request.selectionStartX + request.selectionEndX) / 2);
    // 菜单卡宽度是内容自适应（折叠态带「更多」、展开态多行），用实测宽度参与夹取；
    // 还没测得宽度时退回 160 估算。
    const availableVp = Math.max(120, this.readerContentWidth > 0 ? this.readerContentWidth : 360);
    const menuWidthVp = this.canvasSelectionMenuWidthVp > 0
      ? Math.min(this.canvasSelectionMenuWidthVp, availableVp * 0.92)
      : 160;
    // 落位常量逐项对齐上游 `TextMenuPositionProvider`（TextActionSelectionMenu.kt:668-708）：
    //   marginHorizontal = 16dp、marginVertical = 12dp、textMargin = 4dp、
    //   cursorHandleClearance = 14dp（选择柄圆心挂在行底 +7dp、直径再占 14dp）。
    const horizontalMarginVp: number = 16;
    const verticalMarginVp: number = 12;
    const textMarginVp: number = 4;
    const handleClearanceVp: number = 14;
    const menuHeightVp = this.canvasSelectionMenuHeightVp > 0
      ? Math.min(this.canvasSelectionMenuHeightVp, Math.max(44, this.viewportHeight * 0.5))
      : 44;
    // 上游判定用的是「卡片高」，卡片高不含投影留边，与本地实测高度同口径。
    const enoughBelow = this.viewportHeight - bottomVp >
      menuHeightVp + textMarginVp + handleClearanceVp + verticalMarginVp;
    const enoughAbove = topVp > menuHeightVp + textMarginVp + verticalMarginVp;
    // 三分支：
    //   下方够 → 贴选区下沿展开，避开整个选区与末端把手（y = 选区下沿 + 14 + 4）；
    //   下方不够但上方够 → 上翻，末行压在选区上沿（y = 选区上沿 - 卡片高 - 4）；
    //   两边都不够 → 仍贴下沿，x 改用选区末端。
    const startXVp = context.px2vp(Math.max(0, request.selectionStartX));
    const endXVp = context.px2vp(Math.max(0, request.selectionEndX));
    const anchorXVp = enoughBelow || enoughAbove ? startXVp : endXVp;
    let menuY = bottomVp + handleClearanceVp + textMarginVp;
    if (!enoughBelow && enoughAbove) {
      menuY = topVp - menuHeightVp - textMarginVp;
    }
    // 最终夹取：上游 minX/maxX 各留 marginHorizontal，minY/maxY 各留 marginVertical。
    const maxXVp = Math.max(horizontalMarginVp, availableVp - menuWidthVp - horizontalMarginVp);
    const menuX = Math.max(horizontalMarginVp, Math.min(maxXVp, anchorXVp));
    const maxYVp = Math.max(verticalMarginVp, this.viewportHeight - menuHeightVp - verticalMarginVp);
    menuY = Math.max(verticalMarginVp, Math.min(maxYVp, menuY));
    // 只在真的变了才写 @State，否则每次 paint 都触发一次 UI 重建，形成重绘循环
    if (Math.abs(menuX - this.canvasSelectionMenuX) > 0.5) {
      this.canvasSelectionMenuX = menuX;
    }
    if (Math.abs(menuY - this.canvasSelectionMenuY) > 0.5) {
      this.canvasSelectionMenuY = menuY;
    }
  }

  /** 只重置选区状态，不触发重绘（重排/翻页路径里调用，之后自己会画一次）。 */
  resetCanvasSelectionState(): void {
    this.canvasCancelLongPress();
    this.canvasSelection = undefined;
    this.canvasSelectionStart = -1;
    this.canvasSelectionEnd = -1;
    this.canvasSelectionDragging = 0;
    this.canvasHandleStartAlpha = 1;
    this.canvasHandleEndAlpha = 1;
    this.setCanvasSelectionMenuVisible(false);
    this.canvasSelectionMenuProgress = 0;
    this.selectionMenuMoreVisible = false;
    this.pendingMarkingRanges.clear();
    this.pendingMarkingStart = -1;
    this.pendingMarkingEnd = -1;
    this.pendingMarkingText = '';
    // F-66：清选区同步收起放大镜（上游 :486/:786/:797/:843/:1078 都把
    // selectionMagnifierSource 置 null）。
    this.hideSelectionMagnifier();
  }

  /** 清空画布选区与菜单。 */
  clearCanvasSelection(): void {
    this.resetCanvasSelectionState();
    this.readerCanvasRenderControllerLogic.paintReaderCanvas();
  }

  canvasCancelLongPress(): void {
    if (this.canvasLongPressTimer >= 0) {
      clearTimeout(this.canvasLongPressTimer);
      this.canvasLongPressTimer = -1;
    }
  }

  /** 长按：起选。上游 ReaderSelectionPolicy.startWord —— 命中整词而不是单字。 */
  startCanvasSelectionAt(xpx: number, ypx: number): void {
    const geo = this.readerCanvasRenderer.getGeometry();
    const box = this.readerCanvasRenderer.hitTestTextBox(xpx, ypx);
    if (box === undefined || box.item === undefined) {
      this.clearCanvasSelection();
      return;
    }
    const style = this.readerCanvasRenderControllerLogic.buildReaderCanvasStyle();
    const offset = this.readerCanvasRenderer.glyphOffsetAt(box, xpx, ypx, style);
    const word = this.readerCanvasRenderer.wordRangeAt(box, offset, style);
    const item = box.item;
    const chapterIndex = this.getChapterIndex();
    let selection: ReaderSelectionState;
    if (word !== undefined && word.end > word.start) {
      // 上游 ReaderSelectionPolicy.startWord：命中整词，焦点落在词末字符（含端点）。
      selection = selectionStartWordAt(chapterIndex, item, word.start, word.end);
    } else {
      // 空词（标点、空白）退化成单字，避免长按没反应。
      // 若偏移已经贴到元素末尾，锚点就等于 item.endPosition，焦点再取同一点会得到零长选区：
      // drawSelection 拿不到任何矩形，两个把手也就无处可放
      // （表现为「长按有菜单但看不见选区、也抓不到把手」）。这种情况向前退一格。
      const hitOffset = Math.max(0, Math.min(Math.max(0, item.value.length - 1), offset - 1));
      selection = selectionStartAt(chapterIndex, item, hitOffset);
    }
    this.canvasSelection = selection;
    this.canvasSelectionStart = selectionStart(selection);
    this.canvasSelectionEnd = selectionEndExclusive(selection);
    this.canvasSelectionDragging = 0;
    this.setCanvasSelectionMenuVisible(true);
    this.selectionMenuMoreVisible = false;
    this.animateCanvasSelectionMenu(true);
    ReaderHaptics.selectionStart(this.selectVibrator);
    this.syncCanvasSelectionToPending();
    this.readerCanvasRenderControllerLogic.paintReaderCanvas();
    // 上游 :1104 长按起选时把放大镜采样点设到 FOCUS 端（本地即视觉终点）。
    // 起选当下还没抓把手，按「不拖动」口径取终点竖线中点。
    this.syncSelectionMagnifier(2);
  }

  /**
   * 拖把手：按抓到的把手把另一端点固定，只移动被抓的那一端。
   * 上游是 grabbingStart/grabbingEnd + handleGrabOffset，本地等价于「锁定另一端」。
   */
  dragCanvasSelectionTo(fingerXpx: number, fingerYpx: number): void {
    if (this.canvasSelectionDragging === 0 || this.canvasSelectionStart < 0) {
      return;
    }
    // 把手逻辑位置 = 手指 − 抓取偏移；圆心在行底下方一个 radius，减掉 radius 才回到行底。
    // 上游 selectionDragHandleCenter 之后再用 `y - selectionHandleRadiusPx` 做 hit-test。
    const radius = this.getUIContext().vp2px(7);
    const xpx = fingerXpx - this.canvasHandleGrabOffsetX;
    const ypx = fingerYpx - this.canvasHandleGrabOffsetY - radius;
    const style = this.readerCanvasRenderControllerLogic.buildReaderCanvasStyle();
    // 滚动模式选区要能跨 current + next + nextPlus（上游 ReaderPageWindow
    // .selectionPages()，last = 2）：窗口四页按 extent 堆叠，手指传进来的 ypx 已经是
    // canvasContentY() 换算的内容坐标，交给窗口命中按「落在哪一页内容区间」选 geometry。
    // 翻页模式仍走单页 positionAt（上游 extend 翻页 last = 0，只选当前页）。
    const scroll = this.usesCanvasScroll();
    const hit = scroll
      ? this.readerCanvasRenderer.positionHitAtScrollWindow(xpx, ypx, style)
      : this.readerCanvasRenderer.positionHitAt(xpx, ypx, style);
    if (hit.position < 0) {
      return;
    }
    const current = this.canvasSelection;
    if (current === undefined) {
      return;
    }
    // 被抓的把手决定移动哪个端点：1 = 视觉起点，2 = 视觉终点。
    // 上游 moveEndpoint 按端点身份改，不受正反向影响——反向拖过起点后两个把手会换位置，
    // 但继续拖的仍是同一个端点，否则手指一动端点就跳回另一头。
    const endpoint = this.canvasSelectionDragging === 1
      ? selectionVisualStartEndpoint(current) : selectionVisualEndEndpoint(current);
    // 滚动模式允许 focus 落到邻章页（上游 extend 的 allowChapterCrossing = isScroll）。
    const page = this.localReaderPages[hit.pageIndex];
    const hitChapter = page !== undefined && page.chapterIndex !== undefined
      ? page.chapterIndex : this.getChapterIndex();
    let next: ReaderSelectionState;
    if (endpoint === ReaderSelectionEndpoint.ANCHOR) {
      next = selectionMoveEndpoint(current, endpoint, hit.position, hit.isTitle, hitChapter);
    } else if (scroll && hitChapter !== current.chapterIndex) {
      // 终点跨到邻章：等价上游 extend 的 copy(focus, focusIsTitle, focusChapterIndex)。
      next = selectionExtend(current, this.selectionItemForHit(hit), hitChapter, true);
    } else {
      next = selectionMoveEndpoint(current, endpoint, hit.position, hit.isTitle, hitChapter);
    }
    next = selectionEnsureOrder(next);
    this.canvasSelection = next;
    this.canvasSelectionStart = selectionStart(next);
    this.canvasSelectionEnd = selectionEndExclusive(next);
    ReaderHaptics.selectionMove(this.selectVibrator);
    this.syncCanvasSelectionToPending();
    this.readerCanvasRenderControllerLogic.paintReaderCanvas();
    // F-66：拖动中逐帧更新放大镜采样点。上游 :1178/:1211 用
    // selectionCursorCenter(updatedSelection, movingEndpoint, draggedHandleCenter)，
    // 这里把当前圆心记下来交给 syncSelectionMagnifier 换算平移量。
    this.canvasHandleDragCenterYPx = fingerYpx - this.canvasHandleGrabOffsetY;
    this.syncSelectionMagnifier(this.canvasSelectionDragging);
  }

  /**
   * 跨章拖动时给 `selectionExtend` 造一个「只带位置」的元素。
   *
   * 上游 `extend` 取的是 `page.elementAt(x, y)` 命中的真实元素；本地命中结果已经把
   * 位置与标题性算出来了，这里只补 `selectionExtend` 需要的两个字段，
   * 不去反查 box（拖把手是手势热路径，反查要走一遍几何扫描）。
   */
  selectionItemForHit(hit: ReaderCanvasPositionHit): LocalReaderLineItem {
    const item: LocalReaderLineItem = {
      kind: 'text', value: '', width: 0, height: 0,
      startPosition: hit.position, endPosition: hit.position, leadingIndent: false
    };
    if (hit.isTitle) {
      item.titleFontScale = 1;
    }
    return item;
  }

  /** 把画布选区写进 pendingMarking*，菜单动作（复制/书签/笔记）照旧可用。 */
  syncCanvasSelectionToPending(): void {
    const start = this.canvasSelectionStart;
    const end = this.canvasSelectionEnd;
    this.pendingMarkingRanges.clear();
    if (start < 0 || end <= start) {
      this.pendingMarkingStart = -1;
      this.pendingMarkingEnd = -1;
      this.pendingMarkingText = '';
      return;
    }
    const page = this.localReaderPages[this.currentPageIndex];
    if (page === undefined) {
      return;
    }
    // 画布选区跨多行时按行拆成多个 range，与老 Span 路径的 part 记账等价
    for (let index = 0; index < page.lines.length; index++) {
      const line = page.lines[index];
      const lineStart = Math.max(start, line.startPosition);
      const lineEnd = Math.min(end, line.endPosition);
      if (lineEnd <= lineStart) {
        continue;
      }
      const range: ReaderMarkingRange = { start: lineStart, end: lineEnd };
      this.pendingMarkingRanges.set(index, range);
    }
    // 取词走选区模型（上游 selectedText(pages)）：滚动模式跨到邻章页时，
    // 扁平区间拼不出邻章文字，模型能按文档顺序把多页命中元素拼起来。
    const selected = this.canvasSelection !== undefined
      ? selectionSelectedText(this.canvasSelection, this.localReaderPages) : '';
    if (selected.length > 0) {
      this.pendingMarkingStart = start;
      this.pendingMarkingEnd = end;
      this.pendingMarkingText = selected;
      return;
    }
    this.rebuildCanvasPendingMarkingRange(start, end);
  }

  /** 画布版 rebuildPendingMarkingRange：坐标已是渲染坐标，直接映射回源坐标再 trim。 */
  rebuildCanvasPendingMarkingRange(start: number, end: number): void {
    const renderStart = Math.max(0, Math.min(this.localSemanticContent.length, start));
    const renderEnd = Math.max(renderStart, Math.min(this.localSemanticContent.length, end));
    const rawText = this.localSemanticContent.substring(renderStart, renderEnd);
    const leftTrim = rawText.length - rawText.trimStart().length;
    const selectedText = rawText.trim();
    if (selectedText.length === 0) {
      this.pendingMarkingStart = -1;
      this.pendingMarkingEnd = -1;
      this.pendingMarkingText = '';
      return;
    }
    this.pendingMarkingStart = renderStart + leftTrim;
    this.pendingMarkingEnd = this.pendingMarkingStart + selectedText.length;
    this.pendingMarkingText = selectedText;
  }

  /**
   * 手指在画布视口内的 y（px）。
   *
   * 手势挂在最外层 Stack 上，`finger.localY` 相对 Stack；画布顶边用窗口坐标取，
   * 再减掉 Stack 自己在窗口里的顶边，得到「画布视口内」的像素偏移。
   */
  canvasViewportY(context: UIContext, localYVp: number): number {
    // 手指 localY 相对外层 Stack，画布顶边相对 Stack 的距离要自己求：
    // 两者都用 getRectangleById 的 windowOffset（同一套屏幕坐标），相减时状态栏高度自动抵消。
    // 只减 `Area.position.y` 会漏掉父容器的标题栏/页眉占位（实测差 180px）。
    const canvasTop = this.componentWindowTopPx(ReaderPageStatics.CANVAS_ID);
    const stackTop = this.componentWindowTopPx(ReaderPageStatics.STACK_ID);
    const topPx = canvasTop - stackTop;
    return Math.max(0, context.vp2px(localYVp) - topPx);
  }

  /** 组件在屏幕上的顶边（px）；取不到时返回 0。 */
  componentWindowTopPx(id: string): number {
    try {
      const rect = this.getUIContext().getComponentUtils().getRectangleById(id);
      if (rect !== undefined && rect.windowOffset !== undefined) {
        return rect.windowOffset.y;
      }
    } catch (error) {
      // 组件还没上树时取不到
    }
    return 0;
  }

  canvasContentY(viewportYpx: number): number {
    if (!this.usesCanvasScroll()) {
      return viewportYpx;
    }
    // drawScrollSlot 里是 `canvas.translate(0, scrollOffsetPx)`，即
    // 屏幕 y = 内容 y + scrollOffsetPx，反过来内容 y = 屏幕 y − scrollOffsetPx。
    return viewportYpx - this.getUIContext().vp2px(this.scrollOffset);
  }

  /**
   * 命中判定照上游 `ReaderCanvasSurface.kt:1028`：热区 28vp，且把「竖线 + 圆柄」当作
   * 一个胶囊形手柄，求手指到「竖线顶端—圆心」中轴线的最短距离，而不是到圆心的直线距离。
   * 圆心本身在矩形 bottom 下方一个 radius 处，所以手指按在圆下方一点也能抓住。
   */
  canvasHandleHit(xpx: number, ypx: number): number {
    if (this.canvasSelectionStart < 0 || this.canvasSelectionEnd <= this.canvasSelectionStart) {
      return 0;
    }
    const hitRadius = this.getUIContext().vp2px(28);
    const startDistance = readerCanvasHandleDistance(xpx, ypx, this.canvasHandleStartX,
      this.canvasHandleStartTopY, this.canvasHandleStartY);
    const endDistance = readerCanvasHandleDistance(xpx, ypx, this.canvasHandleEndX,
      this.canvasHandleEndTopY, this.canvasHandleEndY);
    if (startDistance <= hitRadius && startDistance <= endDistance) {
      return 1;
    }
    if (endDistance <= hitRadius) {
      return 2;
    }
    return 0;
  }

  /**
   * 把手淡入淡出：拖哪个就把哪个淡出，松手一起淡入。
   *
   * 上游 `animateFloatAsState` + tween，淡出 90ms（`SelectionHandleFadeOutMillis`）、
   * 淡入 140ms（`SelectionHandleFadeInMillis`）—— 淡出快、淡入慢，拖动手感才不糊。
   * 画布只读透明度，所以这里用 createAnimator 逐帧写字段并重绘。
   */
  animateCanvasHandleTo(targetStart: number, targetEnd: number, duration: number): void {
    if (this.canvasHandleAnimator !== undefined) {
      try {
        this.canvasHandleAnimator.cancel();
      } catch (error) {
        console.error(`[ReaderPage] 取消选区把手动画失败: ${error}`);
      }
      this.canvasHandleAnimator = undefined;
    }
    const fromStart = this.canvasHandleStartAlpha;
    const fromEnd = this.canvasHandleEndAlpha;
    if (duration <= 0) {
      this.canvasHandleStartAlpha = targetStart;
      this.canvasHandleEndAlpha = targetEnd;
      this.readerCanvasRenderControllerLogic.paintReaderCanvas();
      return;
    }
    const animator = this.getUIContext().createAnimator({
      duration: duration,
      easing: 'ease-out',
      delay: 0,
      fill: 'forwards',
      direction: 'normal',
      iterations: 1,
      begin: 0,
      end: 1
    });
    animator.onFrame = (progress: number) => {
      this.canvasHandleStartAlpha = fromStart + (targetStart - fromStart) * progress;
      this.canvasHandleEndAlpha = fromEnd + (targetEnd - fromEnd) * progress;
      this.readerCanvasRenderControllerLogic.paintReaderCanvas();
    };
    animator.onFinish = () => {
      this.canvasHandleStartAlpha = targetStart;
      this.canvasHandleEndAlpha = targetEnd;
      this.canvasHandleAnimator = undefined;
      this.readerCanvasRenderControllerLogic.paintReaderCanvas();
    };
    this.canvasHandleAnimator = animator;
    animator.play();
  }

  /**
   * F-66：算出放大镜应该采样的画布内容坐标（px），对齐上游 `selectionCursorCenter`
   * （`ReaderCanvasSurface.kt:450-469`）。
   *
   * 上游口径：
   *   bound = selectionEndpointBound(selection, endpoint)  // 端点所在行的矩形
   *   visualStart = endpoint == selection.visualStartEndpoint()
   *   logicalLineCenter = (visualStart ? bound.left : bound.right, (bound.top + bound.bottom) / 2)
   *   logicalHandleCenter = (logicalLineCenter.x, bound.bottom + selectionHandleRadiusPx)
   *   return logicalLineCenter + ((draggedHandleCenter ?: logicalHandleCenter) - logicalHandleCenter)
   *
   * 本地已有的等价量：
   *   - 端点行矩形的 left/right → canvasHandleStartX / canvasHandleEndX
   *   - 行矩形 bottom + radius → canvasHandleStartY / canvasHandleEndY（画布 :4487/:4491 就是这么回填的）
   *   - 行矩形 top → canvasHandleStartTopY / canvasHandleEndTopY
   *   - draggedHandleCenter → 手指 − 抓取偏移（canvasHandleGrabOffsetX/Y）
   *
   * 展开后就是「竖线中点 + (圆心偏移)」：不拖动时等于竖线中点，拖动时等于
   * `draggedHandleCenter - radius`（圆心减半径回到行底，再取竖线中点同一 x）。
   * 返回 undefined 表示不该显示放大镜（上游返回 null 时 `sourceCenter = Offset.Unspecified`）。
   */
  selectionMagnifierCenterPx(endpoint: number): number[] | undefined {
    if (this.canvasSelectionStart < 0 || endpoint === 0) {
      return undefined;
    }
    const lineX = endpoint === 1 ? this.canvasHandleStartX : this.canvasHandleEndX;
    const lineTop = endpoint === 1 ? this.canvasHandleStartTopY : this.canvasHandleEndTopY;
    const circleY = endpoint === 1 ? this.canvasHandleStartY : this.canvasHandleEndY;
    // 两个把手都没回填（选区刚建、还没画过一帧）时不该显示。
    if (lineX <= 0 && circleY <= 0) {
      return undefined;
    }
    // 竖线中点：y = (top + bottom) / 2，bottom = 圆心 y − radius。
    const radius = this.getUIContext().vp2px(7);
    const bottom = circleY - radius;
    let x = lineX;
    let y = (lineTop + bottom) / 2;
    if (this.canvasSelectionDragging !== 0) {
      // 拖动中：竖线与圆柄作为整体平移，放大镜采样平移后的竖线中段。
      // 手指 − 抓取偏移 = 当前圆心；圆心 − radius = 当前行底；行底 − 原行底 = 平移量。
      const draggedCircleY = this.canvasHandleDragCenterYPx;
      if (draggedCircleY !== undefined) {
        const shift = draggedCircleY - circleY;
        y += shift;
      }
    }
    return [x, y];
  }

  /**
   * F-66：按上游 `selectionMagnifierSource` 的时机显示/更新/隐藏放大镜。
   *
   * 上游是 Compose 的 `Modifier.magnifier`：`sourceCenter` 为 Offset.Unspecified 时不显示，
   * 每帧组合都会按新值重绘；本地 `Magnifier` 不会自动跟随内容变化，SDK 文档明写
   * 「content changes 后必须再调 show 才能更新」，因此每次选区/拖动变化都调一次。
   */
  syncSelectionMagnifier(endpoint: number): void {
    const center = this.selectionMagnifierCenterPx(endpoint);
    if (center === undefined) {
      this.hideSelectionMagnifier();
      return;
    }
    const context = this.getUIContext();
    if (this.selectionMagnifier === null) {
      this.selectionMagnifier = context.getMagnifier();
    }
    const magnifier = this.selectionMagnifier;
    if (magnifier === null) {
      return;
    }
    if (!this.selectionMagnifierBound) {
      magnifier.bind(ReaderPageStatics.CANVAS_ID);
      this.selectionMagnifierBound = true;
    }
    // show 的坐标相对画布左上角、单位 vp；上面算出的是画布内容坐标 px，
    // 滚动模式下内容坐标 = 视口坐标 + scrollOffset，要先减回去才是相对画布的坐标。
    const scrollPx = this.usesCanvasScroll() ? context.vp2px(this.scrollOffset) : 0;
    magnifier.show(context.px2vp(center[0]), context.px2vp(center[1] - scrollPx));
  }

  /** F-66：收起放大镜（上游把 `selectionMagnifierSource` 置 null 的全部时机）。 */
  hideSelectionMagnifier(): void {
    if (this.selectionMagnifier !== null && this.selectionMagnifierBound) {
      this.selectionMagnifier.unbind();
    }
    this.selectionMagnifierBound = false;
    this.canvasHandleDragCenterYPx = undefined;
  }

  fadeCanvasHandleForDrag(dragging: number): void {
    if (dragging === 1) {
      this.animateCanvasHandleTo(0, 1, ReaderPageStatics.CANVAS_HANDLE_FADE_OUT_MILLIS);
    } else if (dragging === 2) {
      this.animateCanvasHandleTo(1, 0, ReaderPageStatics.CANVAS_HANDLE_FADE_OUT_MILLIS);
    }
  }

  /** 松手：两个把手都恢复显示。 */
  restoreCanvasHandleAlpha(): void {
    this.animateCanvasHandleTo(1, 1, ReaderPageStatics.CANVAS_HANDLE_FADE_IN_MILLIS);
  }

  /** 划词菜单可见性的唯一写入口：同时把状态上报给 Index（返回键判定用）。 */
  setCanvasSelectionMenuVisible(visible: boolean): void {
    if (this.canvasSelectionMenuVisible === visible) {
      return;
    }
    this.canvasSelectionMenuVisible = visible;
    this.onSelectionMenuVisibilityChange(visible);
  }
}
