/**
 * 翻页手势（滚动翻页/水平拖动/惯性/章节切换）
 *
 * 从 `pages/ReaderPage.ets` 抽出（批12 拆分 ReaderPage，B 方案）。
 *
 * 搬迁纪律：方法体逐字照抄；页面侧的 `this.xxx` 由本类的同名访问器 / 转发方法解析，
 * 因此被搬方法体一行未改。
 */

import { AnimatorResult } from '@kit.ArkUI';
import { BOOK_TYPE_IMAGE, Book, bookHasType } from '../../../model/Book';
import { LocalReaderPage } from '../../../pages/LocalReaderPaginator';
import { ReaderAutoPageController } from './ReaderAutoPageController.ets';
import { ReaderCanvasDrawRequest, ReaderCanvasRenderer, ReaderPageTransition, ReaderTransitionMode } from '../../ReaderCanvasSurface';
import { ReaderCanvasRenderController } from '../canvas/ReaderCanvasRenderController.ets';
import { ReaderCanvasSelectionController } from '../canvas/ReaderCanvasSelectionController.ets';
import { ReaderCanvasWindow, ReaderPageTransitionPolicy, ReaderScrollDecay, ReaderScrollPolicy, ReaderTransitionDirection, ReaderTransitionTransforms, captureReaderDragDirection, readerTransitionModeFromPageAnim } from '../../ReaderCanvasSurface';
import { ReaderCurlTouchPolicy } from '../transition/ReaderPageCurl';
import { ReaderInfoController } from '../info/ReaderInfoController.ets';
import { ReaderPaginationController } from './ReaderPaginationController.ets';
import { ReaderProgressController } from './ReaderProgressController.ets';
import { ReaderVolumeKeyPageController } from './ReaderVolumeKeyPageController.ets';
import { Strings } from '../../../lib/Strings';
import { appContainer } from '../../../di/AppContainer';
import { canTurnNext, canTurnPrevious, chapterPosition, locateChapterPage } from '../navigation/ReaderPageIdentity';
import { window } from '@kit.ArkUI';

/** ReaderPageTurnController 所需的宿主能力。页面侧用 struct 直接实现本接口。 */
export interface ReaderPageTurnHost {
  // ---- 状态（页面 @State / @Prop / 字段的 get/set 桥）----
  getAnimationSpeed(): number;
  getAutoPageActive(): boolean;
  getCurrentPageIndex(): number;
  setCurrentPageIndex(next: number): void;
  getLocalReaderPages(): LocalReaderPage[];
  getNoAnimScrollPage(): boolean;
  getPageTouchSlop(): number;
  getPageTurnAnimating(): boolean;
  setPageTurnAnimating(next: boolean): void;
  getPageTurnOffsetX(): number;
  setPageTurnOffsetX(next: number): void;
  getPageTurnOffsetY(): number;
  setPageTurnOffsetY(next: number): void;
  getPageTurnOpacity(): number;
  setPageTurnOpacity(next: number): void;
  getReaderContentWidth(): number;
  getScrollOffset(): number;
  setScrollOffset(next: number): void;
  getViewportHeight(): number;
  getChapterBoundaryContinuation(): boolean;
  setChapterBoundaryContinuation(next: boolean): void;
  getCurlCornerY(): number;
  setCurlCornerY(next: number): void;
  getCurlPrevious(): boolean;
  setCurlPrevious(next: boolean): void;
  getCurlRevealProgress(): number;
  setCurlRevealProgress(next: number): void;
  getCurlTouchX(): number;
  setCurlTouchX(next: number): void;
  getCurlTouchY(): number;
  setCurlTouchY(next: number): void;
  getHorizontalDragLastOffsetVp(): number;
  setHorizontalDragLastOffsetVp(next: number): void;
  getHorizontalDragLocked(): boolean;
  setHorizontalDragLocked(next: boolean): void;
  getOnSelectChapterIndex(): (chapterIndex: number) => void;
  setOnSelectChapterIndex(next: (chapterIndex: number) => void): void;
  getOnTurnChapterBoundary(): (delta: number) => void;
  setOnTurnChapterBoundary(next: (delta: number) => void): void;
  getPendingChapterScrollVp(): number;
  setPendingChapterScrollVp(next: number): void;
  getReaderAutoPageControllerLogic(): ReaderAutoPageController;
  setReaderAutoPageControllerLogic(next: ReaderAutoPageController): void;
  getReaderCanvasRenderControllerLogic(): ReaderCanvasRenderController;
  setReaderCanvasRenderControllerLogic(next: ReaderCanvasRenderController): void;
  getReaderCanvasRenderer(): ReaderCanvasRenderer;
  setReaderCanvasRenderer(next: ReaderCanvasRenderer): void;
  getReaderCanvasSelectionControllerLogic(): ReaderCanvasSelectionController;
  setReaderCanvasSelectionControllerLogic(next: ReaderCanvasSelectionController): void;
  getReaderInfoControllerLogic(): ReaderInfoController;
  setReaderInfoControllerLogic(next: ReaderInfoController): void;
  getReaderPaginationControllerLogic(): ReaderPaginationController;
  setReaderPaginationControllerLogic(next: ReaderPaginationController): void;
  getReaderProgressControllerLogic(): ReaderProgressController;
  setReaderProgressControllerLogic(next: ReaderProgressController): void;
  getReaderVolumeKeyPageControllerLogic(): ReaderVolumeKeyPageController;
  setReaderVolumeKeyPageControllerLogic(next: ReaderVolumeKeyPageController): void;
  getScrollMotionActive(): boolean;
  setScrollMotionActive(next: boolean): void;
  getTurnAnimator(): AnimatorResult | undefined;
  setTurnAnimator(next: AnimatorResult | undefined): void;
  getTurnMode(): ReaderTransitionMode;
  setTurnMode(next: ReaderTransitionMode): void;
  getTurnTargetPageIndex(): number;
  setTurnTargetPageIndex(next: number): void;
  getTurnTransition(): ReaderPageTransition;
  setTurnTransition(next: ReaderPageTransition): void;

  // ---- 页面动作 ----
  getUIContext(): UIContext;
  effectiveImageStyle(): string;
  effectivePageAnim(): number;
  getBodyContentHeight(headerReserve: number, footerReserve: number): number;
  getChapterCount(): number;
  getChapterIndex(): number;
  notifyManualNavigation(): void;
  showChapterBoundaryMessage(delta: number): void;
  usesReaderCanvas(): boolean;
}

/** 翻页手势（滚动翻页/水平拖动/惯性/章节切换） 逻辑。构造时接管宿主引用。 */
export class ReaderPageTurnController {
  private host: ReaderPageTurnHost;

  private horizontalDragLastDeltaVp: number = 0;
  private horizontalDragOriginVp: number = 0;
  private horizontalDragPrevOffsetVp: number = 0;
  private pageTurnTimer: number = -1;
  private scrollFlingBoundaryTurned: boolean = false;

  constructor(host: ReaderPageTurnHost) {
    this.host = host;
  }

  // ===== 访问器：把页面侧 get/set 桥成「像字段一样」的成员 =====

  get animationSpeed(): number {
    return this.host.getAnimationSpeed();
  }

  get autoPageActive(): boolean {
    return this.host.getAutoPageActive();
  }

  get currentPageIndex(): number {
    return this.host.getCurrentPageIndex();
  }

  set currentPageIndex(next: number) {
    this.host.setCurrentPageIndex(next);
  }

  get localReaderPages(): LocalReaderPage[] {
    return this.host.getLocalReaderPages();
  }

  get noAnimScrollPage(): boolean {
    return this.host.getNoAnimScrollPage();
  }

  get pageTouchSlop(): number {
    return this.host.getPageTouchSlop();
  }

  get pageTurnAnimating(): boolean {
    return this.host.getPageTurnAnimating();
  }

  set pageTurnAnimating(next: boolean) {
    this.host.setPageTurnAnimating(next);
  }

  get pageTurnOffsetX(): number {
    return this.host.getPageTurnOffsetX();
  }

  set pageTurnOffsetX(next: number) {
    this.host.setPageTurnOffsetX(next);
  }

  get pageTurnOffsetY(): number {
    return this.host.getPageTurnOffsetY();
  }

  set pageTurnOffsetY(next: number) {
    this.host.setPageTurnOffsetY(next);
  }

  get pageTurnOpacity(): number {
    return this.host.getPageTurnOpacity();
  }

  set pageTurnOpacity(next: number) {
    this.host.setPageTurnOpacity(next);
  }

  get readerContentWidth(): number {
    return this.host.getReaderContentWidth();
  }

  get scrollOffset(): number {
    return this.host.getScrollOffset();
  }

  set scrollOffset(next: number) {
    this.host.setScrollOffset(next);
  }

  get viewportHeight(): number {
    return this.host.getViewportHeight();
  }

  get chapterBoundaryContinuation(): boolean {
    return this.host.getChapterBoundaryContinuation();
  }

  set chapterBoundaryContinuation(next: boolean) {
    this.host.setChapterBoundaryContinuation(next);
  }

  get curlCornerY(): number {
    return this.host.getCurlCornerY();
  }

  set curlCornerY(next: number) {
    this.host.setCurlCornerY(next);
  }

  get curlPrevious(): boolean {
    return this.host.getCurlPrevious();
  }

  set curlPrevious(next: boolean) {
    this.host.setCurlPrevious(next);
  }

  get curlRevealProgress(): number {
    return this.host.getCurlRevealProgress();
  }

  set curlRevealProgress(next: number) {
    this.host.setCurlRevealProgress(next);
  }

  get curlTouchX(): number {
    return this.host.getCurlTouchX();
  }

  set curlTouchX(next: number) {
    this.host.setCurlTouchX(next);
  }

  get curlTouchY(): number {
    return this.host.getCurlTouchY();
  }

  set curlTouchY(next: number) {
    this.host.setCurlTouchY(next);
  }

  get horizontalDragLastOffsetVp(): number {
    return this.host.getHorizontalDragLastOffsetVp();
  }

  set horizontalDragLastOffsetVp(next: number) {
    this.host.setHorizontalDragLastOffsetVp(next);
  }

  get horizontalDragLocked(): boolean {
    return this.host.getHorizontalDragLocked();
  }

  set horizontalDragLocked(next: boolean) {
    this.host.setHorizontalDragLocked(next);
  }

  get onSelectChapterIndex(): (chapterIndex: number) => void {
    return this.host.getOnSelectChapterIndex();
  }

  set onSelectChapterIndex(next: (chapterIndex: number) => void) {
    this.host.setOnSelectChapterIndex(next);
  }

  get onTurnChapterBoundary(): (delta: number) => void {
    return this.host.getOnTurnChapterBoundary();
  }

  set onTurnChapterBoundary(next: (delta: number) => void) {
    this.host.setOnTurnChapterBoundary(next);
  }

  get pendingChapterScrollVp(): number {
    return this.host.getPendingChapterScrollVp();
  }

  set pendingChapterScrollVp(next: number) {
    this.host.setPendingChapterScrollVp(next);
  }

  get readerAutoPageControllerLogic(): ReaderAutoPageController {
    return this.host.getReaderAutoPageControllerLogic();
  }

  set readerAutoPageControllerLogic(next: ReaderAutoPageController) {
    this.host.setReaderAutoPageControllerLogic(next);
  }

  get readerCanvasRenderControllerLogic(): ReaderCanvasRenderController {
    return this.host.getReaderCanvasRenderControllerLogic();
  }

  set readerCanvasRenderControllerLogic(next: ReaderCanvasRenderController) {
    this.host.setReaderCanvasRenderControllerLogic(next);
  }

  get readerCanvasRenderer(): ReaderCanvasRenderer {
    return this.host.getReaderCanvasRenderer();
  }

  set readerCanvasRenderer(next: ReaderCanvasRenderer) {
    this.host.setReaderCanvasRenderer(next);
  }

  get readerCanvasSelectionControllerLogic(): ReaderCanvasSelectionController {
    return this.host.getReaderCanvasSelectionControllerLogic();
  }

  set readerCanvasSelectionControllerLogic(next: ReaderCanvasSelectionController) {
    this.host.setReaderCanvasSelectionControllerLogic(next);
  }

  get readerInfoControllerLogic(): ReaderInfoController {
    return this.host.getReaderInfoControllerLogic();
  }

  set readerInfoControllerLogic(next: ReaderInfoController) {
    this.host.setReaderInfoControllerLogic(next);
  }

  get readerPaginationControllerLogic(): ReaderPaginationController {
    return this.host.getReaderPaginationControllerLogic();
  }

  set readerPaginationControllerLogic(next: ReaderPaginationController) {
    this.host.setReaderPaginationControllerLogic(next);
  }

  get readerProgressControllerLogic(): ReaderProgressController {
    return this.host.getReaderProgressControllerLogic();
  }

  set readerProgressControllerLogic(next: ReaderProgressController) {
    this.host.setReaderProgressControllerLogic(next);
  }

  get readerVolumeKeyPageControllerLogic(): ReaderVolumeKeyPageController {
    return this.host.getReaderVolumeKeyPageControllerLogic();
  }

  set readerVolumeKeyPageControllerLogic(next: ReaderVolumeKeyPageController) {
    this.host.setReaderVolumeKeyPageControllerLogic(next);
  }

  get scrollMotionActive(): boolean {
    return this.host.getScrollMotionActive();
  }

  set scrollMotionActive(next: boolean) {
    this.host.setScrollMotionActive(next);
  }

  get turnAnimator(): AnimatorResult | undefined {
    return this.host.getTurnAnimator();
  }

  set turnAnimator(next: AnimatorResult | undefined) {
    this.host.setTurnAnimator(next);
  }

  get turnMode(): ReaderTransitionMode {
    return this.host.getTurnMode();
  }

  set turnMode(next: ReaderTransitionMode) {
    this.host.setTurnMode(next);
  }

  get turnTargetPageIndex(): number {
    return this.host.getTurnTargetPageIndex();
  }

  set turnTargetPageIndex(next: number) {
    this.host.setTurnTargetPageIndex(next);
  }

  get turnTransition(): ReaderPageTransition {
    return this.host.getTurnTransition();
  }

  set turnTransition(next: ReaderPageTransition) {
    this.host.setTurnTransition(next);
  }

  getUIContext(): UIContext {
    return this.host.getUIContext();
  }

  // ===== 簇外页面方法的同名转发（方法体因此不用改） =====

  effectiveImageStyle(): string {
    return this.host.effectiveImageStyle();
  }

  effectivePageAnim(): number {
    return this.host.effectivePageAnim();
  }

  getBodyContentHeight(headerReserve: number, footerReserve: number): number {
    return this.host.getBodyContentHeight(headerReserve, footerReserve);
  }

  getChapterCount(): number {
    return this.host.getChapterCount();
  }

  getChapterIndex(): number {
    return this.host.getChapterIndex();
  }

  notifyManualNavigation(): void {
    this.host.notifyManualNavigation();
  }

  showChapterBoundaryMessage(delta: number): void {
    this.host.showChapterBoundaryMessage(delta);
  }

  usesReaderCanvas(): boolean {
    return this.host.usesReaderCanvas();
  }

  // ===== 以下方法体逐字照抄自 ReaderPage.ets =====

  /**
   * 连续滚动的一次翻页（上游 `tapScrollPage`，ReaderCanvasSurface.kt:679-737）。
   *
   * 步距不是整屏而是「滚到只剩一行」（`ReaderScrollPolicy.pageStep`），
   * 时长按位移折算，缓动固定线性（上游 ScrollPageStack 的 tween 就是 LinearEasing）。
   */
  turnReaderScrollPage(delta: number): void {
    const window = ReaderCanvasWindow.of(this.localReaderPages, this.currentPageIndex);
    const current = window.current;
    if (current === undefined) {
      return;
    }
    const context = this.getUIContext();
    const request = this.readerCanvasRenderControllerLogic.buildReaderCanvasRequest(new ReaderTransitionTransforms());
    const viewportExtentPx = context.vp2px(Math.max(1, this.viewportHeight));
    const contentTopPx = this.readerScrollContentTopPx(request);
    const contentBottomPx = contentTopPx + viewportExtentPx;
    const lines = this.readerCanvasRenderer.scrollLineBoxes(request);
    const isPrevious = delta < 0;
    // 上游 `ReaderPage.inlineImagesPreserveScrollLine`（ReaderPage.kt:368）：
    // `LegacyReaderChapterPaginator.kt:278` 取 `imageLayoutMode == ReaderImageLayoutMode.INLINE`，
    // 本地对应图片样式 `TEXT` 档——只有它把图当行内字符，图片页仍能「滚到只剩一行」。
    const inlineImagesPreserveScrollLine = this.effectiveImageStyle() === 'TEXT';
    const distancePx = ReaderScrollPolicy.pageStep(lines, contentTopPx, contentBottomPx,
      isPrevious, viewportExtentPx, inlineImagesPreserveScrollLine);
    if (this.noAnimScrollPage) {
      if (this.readerPaginationControllerLogic.applyReaderScrollDelta(distancePx)) {
        this.onTurnChapterBoundary(delta > 0 ? 1 : -1);
      }
      return;
    }
    const baseDuration = [240, 300, 360, 540][this.animationSpeed] ?? 360;
    const duration = Math.max(1,
      ReaderScrollPolicy.stepDurationMillis(distancePx, viewportExtentPx, baseDuration));
    this.pageTurnAnimating = true;
    this.cancelTurnAnimator();
    // 上游以 scrollMotionActive 为自动阅读效应的 key：动画期间挂起，结束重启
    this.enterScrollMotion();
    let applied = 0;
    let hitBoundary = false;
    const animator = context.createAnimator({
      duration, easing: 'linear', delay: 0, fill: 'forwards', direction: 'normal', iterations: 1, begin: 0, end: 1
    });
    animator.onFrame = (progress: number) => {
      const target = distancePx * progress;
      if (this.readerPaginationControllerLogic.applyReaderScrollDelta(target - applied)) {
        hitBoundary = true;
      }
      applied = target;
    };
    animator.onFinish = () => {
      this.pageTurnAnimating = false;
      this.turnAnimator = undefined;
      this.leaveScrollMotion();
      this.readerProgressControllerLogic.updateProgress();
      // 上游 tapScrollPage 触界抛 ReaderScrollBoundaryReached 直接跳出这一段，
      // 顺带把这一下点击转成翻章；本地在动画收尾时补同样的动作。
      if (hitBoundary) {
        this.onTurnChapterBoundary(delta > 0 ? 1 : -1);
      }
    };
    this.turnAnimator = animator;
    animator.play();
  }

  /**
   * 横向拖动的逐帧更新（上游 `ReaderCanvasSurface.kt:1304-1330`）。
   *
   * 越过 touch-slop 时锁定方向并记下锁定点，之后位移都从锁定点算——
   * 上游注释：方向在 touch-slop 处捕获，可见位移从捕获点开始。
   * 折页模式另外写触点，让纸角跟着手指走。
   */
  updateHorizontalPageDrag(event: GestureEvent): void {
    if (this.effectivePageAnim() === 5) { return; }
    if (this.usesCanvasScroll()) { return; }
    const context = this.getUIContext();
    const slop = this.pageTouchSlop > 0 ? this.pageTouchSlop : 36;
    if (!this.horizontalDragLocked) {
      if (Math.abs(event.offsetX) < slop) { return; }
      this.horizontalDragLocked = true;
      this.horizontalDragOriginVp = event.offsetX;
      this.horizontalDragPrevOffsetVp = event.offsetX;
      this.horizontalDragLastDeltaVp = 0;
      // 折页：记下锁定时的触点，收尾要把它送出对边
      if (this.turnMode === ReaderTransitionMode.SIMULATION) {
        this.curlRevealProgress = 1;
      }
    }
    // 逐帧位移：上游按 PointerEvent 的 positionChange() 取，本地用累计 offsetX 差分。
    const frameDeltaVp = event.offsetX - this.horizontalDragPrevOffsetVp;
    this.horizontalDragPrevOffsetVp = event.offsetX;
    if (frameDeltaVp !== 0) { this.horizontalDragLastDeltaVp = frameDeltaVp; }
    const direction = captureReaderDragDirection(event.offsetX - this.horizontalDragOriginVp);
    if (direction === ReaderTransitionDirection.NONE) { return; }
    const pageExtentPx = context.vp2px(Math.max(1, this.readerContentWidth));
    const dragPx = context.vp2px(event.offsetX - this.horizontalDragOriginVp);
    const transition = ReaderPageTransitionPolicy.drag(direction, dragPx, pageExtentPx,
      this.canTurnToPrevious(), this.canTurnToNext());
    if (transition.direction === ReaderTransitionDirection.NONE) {
      this.horizontalDragLastOffsetVp = 0;
      return;
    }
    const mode = readerTransitionModeFromPageAnim(this.effectivePageAnim());
    this.turnMode = mode;
    this.turnTransition = transition;
    this.horizontalDragLastOffsetVp = context.px2vp(transition.offsetPx);
    if (mode === ReaderTransitionMode.SIMULATION) {
      const isPrevious = direction === ReaderTransitionDirection.PREVIOUS;
      const pageHeightPx = context.vp2px(Math.max(1, this.viewportHeight));
      const finger = event.fingerList !== undefined && event.fingerList.length > 0
        ? event.fingerList[0] : undefined;
      const fingerX = finger === undefined ? 0 : context.vp2px(finger.localX);
      const fingerY = finger === undefined ? 0 : context.vp2px(finger.localY);
      this.curlPrevious = isPrevious;
      this.curlCornerY = ReaderCurlTouchPolicy.cornerY(isPrevious, fingerY, pageHeightPx);
      this.curlTouchX = ReaderCurlTouchPolicy.dragX(isPrevious, fingerX, pageExtentPx);
      this.curlTouchY = ReaderCurlTouchPolicy.dragY(isPrevious, fingerY, fingerY, pageHeightPx);
    }
    this.readerCanvasRenderControllerLogic.paintReaderCanvas();
  }

  /**
   * 横向拖动松手（上游 `settlePageTurn(release(...))`）。
   *
   * 判定口径全在 `ReaderPageTransitionPolicy.release()`：位移过 35% 或甩动过 900 px/s 就翻，
   * 否则回弹。收尾动画从当前位移起步，不回到 0 再重放，避免松手瞬间画面跳一下。
   */
  finishHorizontalPageDrag(event: GestureEvent): void {
    const locked = this.horizontalDragLocked;
    const startOffsetVp = this.horizontalDragLastOffsetVp;
    this.horizontalDragLocked = false;
    this.horizontalDragLastOffsetVp = 0;
    if (!locked) {
      // 兜底：某些注入式输入只给抬手不给逐帧回调，此时退回「按总位移判翻页」，
      // 保证翻页永远不会因为拿不到 update 而失灵。
      const slop = this.pageTouchSlop > 0 ? this.pageTouchSlop : 36;
      if (event.offsetX < -slop) { this.turnReaderPage(1); }
      else if (event.offsetX > slop) { this.turnReaderPage(-1); }
      return;
    }
    const context = this.getUIContext();
    const pageExtentPx = context.vp2px(Math.max(1, this.readerContentWidth));
    // ArkUI 的 velocityX 单位是 vp/s，正方向「左→右」，与 offsetX 同号
    const velocityPxPerSecond = context.vp2px(event.velocityX ?? 0);
    const transition = this.turnTransition;
    const mode = readerTransitionModeFromPageAnim(this.effectivePageAnim());
    // 淡入转场松手判定只要求过 10%，而且不看甩动速度：上游
    // ReaderCanvasSurface.kt:1455-1462 在 fade 时把 velocityPxPerSecond 传 0、
    // commitProgress 传 0.1f。否则屏幕上刚淡了一点的手势会被当成「没翻」弹回去。
    const fadeTurn = mode === ReaderTransitionMode.FADE;
    // 上游 ReaderCanvasSurface.kt:1457-1463：淡入转场不传最后一段位移（`if (fade) null`），
    // 其余转场传 `lastHorizontalDelta`。
    const decision = ReaderPageTransitionPolicy.release(transition, fadeTurn ? 0 : velocityPxPerSecond,
      undefined, false,
      fadeTurn ? ReaderPageTransitionPolicy.FADE_COMMIT_PROGRESS
        : ReaderPageTransitionPolicy.COMMIT_PROGRESS,
      fadeTurn ? undefined : context.vp2px(this.horizontalDragLastDeltaVp));
    const isPrevious = transition.direction === ReaderTransitionDirection.PREVIOUS;
    const targetOffsetPx = decision.targetOffsetPx;
    const currentOffsetPx = context.vp2px(startOffsetVp);
    const baseDuration = [240, 300, 360, 540][this.animationSpeed] ?? 360;
    if (mode === ReaderTransitionMode.NONE) {
      // 无动画：直接按判定结果落页
      this.turnMode = ReaderTransitionMode.NONE;
      this.turnTransition = new ReaderPageTransition();
      if (decision.commit) {
        this.commitDraggedPageTurn(isPrevious);
      } else {
        this.readerCanvasRenderControllerLogic.paintReaderCanvas();
      }
      return;
    }
    const duration = Math.max(1, ReaderPageTransitionPolicy.settleDurationMillis(
      mode, currentOffsetPx, targetOffsetPx, pageExtentPx, baseDuration));
    this.pageTurnAnimating = true;
    this.cancelTurnAnimator();
    const animator = context.createAnimator({
      duration: duration,
      easing: mode === ReaderTransitionMode.SIMULATION ? 'linear' : 'ease-out',
      delay: 0,
      fill: 'forwards',
      direction: 'normal',
      iterations: 1,
      begin: 0,
      end: 1
    });
    animator.onFrame = (progress: number) => {
      this.turnTransition.offsetPx = currentOffsetPx + (targetOffsetPx - currentOffsetPx) * progress;
      this.readerCanvasRenderControllerLogic.paintReaderCanvas();
    };
    animator.onFinish = () => {
      this.turnAnimator = undefined;
      this.pageTurnAnimating = false;
      this.turnTransition = new ReaderPageTransition();
      this.turnMode = ReaderTransitionMode.NONE;
      if (decision.commit) {
        this.commitDraggedPageTurn(isPrevious);
      } else {
        this.readerCanvasRenderControllerLogic.paintReaderCanvas();
      }
    };
    this.turnAnimator = animator;
    animator.play();
  }

  /**
   * 抬手惯性：把首帧速度交给指数衰减曲线，逐帧落到 scrollOffset 上。
   * 撞到章边界就停下（上游 `throw ReaderScrollBoundaryReached()` 跳出这段）。
   */
  startReaderScrollFling(velocityYVpPerSecond: number): void {
    if (!this.usesCanvasScroll()) { return; }
    // 页层批次 4：每次抬手惯性重置换章去重标记（防连跳的粒度是「一次惯性」）。
    this.scrollFlingBoundaryTurned = false;
    const context = this.getUIContext();
    const velocityPxPerSecond = context.vp2px(velocityYVpPerSecond);
    // 上游 spline decay 的摩擦系数按 density 现算物理系数（OverScroller 的
    // mPhysicalCoeff = GRAVITY_EARTH * 39.37 * ppi * 0.84，ppi = density * 160）。
    const densityPxPerVp = context.vp2px(1);
    const totalPx = ReaderScrollDecay.totalDistance(velocityPxPerSecond, densityPxPerVp);
    // 时长不再是自定的 1200ms，而是上游 getSplineFlingDuration 算出来的值。
    const durationMillis = Math.max(1, ReaderScrollDecay.flingDuration(velocityPxPerSecond, densityPxPerVp));
    // 位移不到一行就不值得起动画，直接停住
    if (Math.abs(totalPx) < context.vp2px(8)) { return; }
    this.cancelTurnAnimator();
    // 上游以 scrollMotionActive 为自动阅读效应的 key：惯性期间挂起，结束重启
    this.enterScrollMotion();
    let applied = 0;
    // 撞边界即终止：对齐上游 :1438 的 if (result.hitBoundary) throw
    // ReaderScrollBoundaryReached()。旧实现刻意「继续喂帧」以免甩到章末突然
    // 停住，代价是每帧重走钳位分支，画面被反复拽回边界 —— 那正是松手回弹。
    let stopped = false;
    const animator = context.createAnimator({
      duration: durationMillis,
      easing: 'linear',
      delay: 0,
      fill: 'forwards',
      direction: 'normal',
      iterations: 1,
      begin: 0,
      end: 1
    });
    animator.onFrame = (progress: number) => {
      const target = ReaderScrollDecay.distanceAt(velocityPxPerSecond,
        progress * durationMillis, densityPxPerVp);
      const step = target - applied;
      applied = target;
      if (stopped || step === 0) { return; }
      // 页层批次 4：命中章边界后**不结束惯性**。旧实现在这里 `cancelTurnAnimator()`
      // 直接掐掉动画，视觉上就是「甩到章末突然停住」，正是要修掉的那一半。
      // 现在惯性继续把位移喂给页表：章末之后是占位页或已排好的邻章页，
      // 能一直推到底，换章请求只发一次（`scrollFlingBoundaryTurned` 去重）。
      const hitBoundary = this.readerPaginationControllerLogic.applyReaderScrollDelta(step);
      if (hitBoundary) {
        stopped = true;
        if (!this.scrollFlingBoundaryTurned) {
          this.scrollFlingBoundaryTurned = true;
          this.readerProgressControllerLogic.updateProgress();
          this.onTurnChapterBoundary(step < 0 ? 1 : -1);
        }
      }
    };
    animator.onFinish = () => {
      this.turnAnimator = undefined;
      this.leaveScrollMotion();
      this.readerProgressControllerLogic.updateProgress();
    };
    this.turnAnimator = animator;
    animator.play();
  }

  /**
   * 进入滚动动画：挂起自动阅读（上游 scrollMotionActive 置真后效应重启并 return）。
   */
  enterScrollMotion(): void {
    this.scrollMotionActive = true;
    this.readerAutoPageControllerLogic.cancelAutoPageTurn();
  }

  /**
   * 离开滚动动画：自动阅读仍开启时重启（上游效应再次重启、整段重新计时）。
   */
  leaveScrollMotion(): void {
    this.scrollMotionActive = false;
    if (this.autoPageActive) {
      this.readerAutoPageControllerLogic.startAutoPageTurn();
    }
  }

  turnReaderPage(delta: number): void {
    if (this.pageTurnAnimating) { return; }    if (this.usesReaderCanvas() && this.localReaderPages.length === 0) { return; }
    if (this.usesCanvasScroll()) {
      this.turnReaderScrollPage(delta);
      return;
    }
    // 页层批次 4：`delta` 是章内翻页数，先按 `chapterPosition` 换算成章内页号，
    // 再 `locateChapterPage` 换回窗口页表下标；越出本章就交给换章回调。
    const position = chapterPosition(this.localReaderPages, this.currentPageIndex);
    const localNext = position === undefined ? -1 : position.pageIndex + delta;
    const nextPageIndex = position === undefined ? -1
      : locateChapterPage(this.localReaderPages, position.chapterIndex, localNext);
    this.readerVolumeKeyPageControllerLogic.resolveStartPosition();
    if (position === undefined || localNext < 0 || localNext >= position.pageCount || nextPageIndex < 0) {
      this.showChapterBoundaryMessage(delta);
      this.onTurnChapterBoundary(delta);
      return;
    }
    if (this.effectivePageAnim() === 5) {
      this.currentPageIndex = nextPageIndex;
      this.readerProgressControllerLogic.reportReaderPageProgress();
      // 无动画翻页也要重绘：currentPageIndex 是 @State 但没有 @Watch，画布不会自己刷新。
      this.readerCanvasRenderControllerLogic.paintReaderCanvas();
      this.notifyManualNavigation();
      return;
    }
    const durationBySpeed: number[] = [240, 300, 360, 540];
    const baseDuration = durationBySpeed[this.animationSpeed] ?? 360;
    // 翻页方向：进度只增不减，负值一律算 PREVIOUS（上游 ReaderHorizontalDrag.capture 同口径）
    const turnDirection = delta > 0 ? ReaderTransitionDirection.NEXT : ReaderTransitionDirection.PREVIOUS;
    const mode = readerTransitionModeFromPageAnim(this.effectivePageAnim());
    const pageExtentPx = this.getUIContext().vp2px(Math.max(1, this.readerContentWidth));
    const pageHeightPx = this.getUIContext().vp2px(Math.max(1, this.viewportHeight));
    const targetOffsetPx = turnDirection === ReaderTransitionDirection.NEXT ? -pageExtentPx : pageExtentPx;
    const isPrevious = turnDirection === ReaderTransitionDirection.PREVIOUS;
    // 仿真折页的触点起讫：起点由 ReaderCurlTouchPolicy.programmaticX/Y 给出，
    // 终点把纸页送过对边，时长按剩余距离折算（上游 settlePageTurn 同款）。
    const simulation = mode === ReaderTransitionMode.SIMULATION;
    const startCurlX = simulation ? ReaderCurlTouchPolicy.programmaticX(isPrevious, pageExtentPx) : 0;
    const startCurlY = simulation
      ? ReaderCurlTouchPolicy.programmaticY(isPrevious, this.curlTouchY, pageHeightPx) : 0;
    const endCurlX = isPrevious ? pageExtentPx : -pageExtentPx;
    const endCurlY = simulation
      ? ReaderCurlTouchPolicy.settledY(
        ReaderCurlTouchPolicy.cornerY(isPrevious, startCurlY, pageHeightPx), pageHeightPx) : 0;
    if (simulation) {
      this.curlPrevious = isPrevious;
      this.curlRevealProgress = 1;
      this.curlTouchX = startCurlX;
      this.curlTouchY = startCurlY;
      this.curlCornerY = ReaderCurlTouchPolicy.cornerY(isPrevious, startCurlY, pageHeightPx);
    }
    const duration = simulation
      ? Math.max(1, ReaderCurlTouchPolicy.settleDurationMillis(startCurlX, endCurlX, pageExtentPx, baseDuration))
      : Math.max(1,
        ReaderPageTransitionPolicy.settleDurationMillis(mode, 0, targetOffsetPx, pageExtentPx, baseDuration));
    this.pageTurnAnimating = true;
    this.turnMode = mode;
    this.turnTargetPageIndex = nextPageIndex;
    this.turnTransition = new ReaderPageTransition();
    this.turnTransition.direction = turnDirection;
    this.turnTransition.pageExtentPx = pageExtentPx;
    this.turnTransition.dragging = true;
    // 转场交给画布自己画：旧页盖在新页上滑走，中间不留空帧。
    // 不在这里用 animateTo 平移 ArkUI 节点——上游的位移是各页独立变换，不是整块视图移出再移回。
    this.cancelTurnAnimator();
    const animator = this.getUIContext().createAnimator({
      duration: duration,
      // 折页用线性：滑出本身就是主体动作，减速收尾会让人以为翻页卡住
      easing: simulation ? 'linear' : 'ease-out',
      delay: 0,
      fill: 'forwards',
      direction: 'normal',
      iterations: 1,
      begin: 0,
      end: 1
    });
    animator.onFrame = (progress: number) => {
      if (simulation) {
        this.curlTouchX = startCurlX + (endCurlX - startCurlX) * progress;
        this.curlTouchY = startCurlY + (endCurlY - startCurlY) * progress;
      } else {
        this.turnTransition.offsetPx = targetOffsetPx * progress;
      }
      this.readerCanvasRenderControllerLogic.paintReaderCanvas();
    };
    animator.onFinish = () => {
      this.currentPageIndex = this.turnTargetPageIndex;
      this.turnTargetPageIndex = -1;
      this.turnMode = ReaderTransitionMode.NONE;
      this.turnTransition = new ReaderPageTransition();
      this.pageTurnAnimating = false;
      this.turnAnimator = undefined;
      // 上游 ReaderSelectionLifecyclePolicy：程序化翻页要清选区，否则旧页的选区会画到新页上
      this.readerCanvasSelectionControllerLogic.resetCanvasSelectionState();
      this.readerProgressControllerLogic.reportReaderPageProgress();
      this.readerCanvasRenderControllerLogic.paintReaderCanvas();
    };
    this.turnAnimator = animator;
    animator.play();
  }

  /** 拖动翻页落地：改索引并重绘；到章边界就交给换章回调。 */
  commitDraggedPageTurn(isPrevious: boolean): void {
    // 页层批次 4：章内 ±1 页换算成窗口页表下标，章边界按 `chapterPosition` 判。
    const position = chapterPosition(this.localReaderPages, this.currentPageIndex);
    const localNext = position === undefined ? -1 : position.pageIndex + (isPrevious ? -1 : 1);
    if (position === undefined || localNext < 0 || localNext >= position.pageCount) {
      this.readerCanvasSelectionControllerLogic.resetCanvasSelectionState();
      this.readerCanvasRenderControllerLogic.paintReaderCanvas();
      this.showChapterBoundaryMessage(isPrevious ? -1 : 1);
      this.onTurnChapterBoundary(isPrevious ? -1 : 1);
      return;
    }
    const nextPageIndex = locateChapterPage(this.localReaderPages, position.chapterIndex, localNext);
    this.currentPageIndex = nextPageIndex;
    this.readerCanvasSelectionControllerLogic.resetCanvasSelectionState();
    this.readerProgressControllerLogic.reportReaderPageProgress();
    this.readerCanvasRenderControllerLogic.paintReaderCanvas();
    this.notifyManualNavigation();
  }

  /** 打断正在跑的转场动画（关页、换章、重建分页时都要先停）。 */
  cancelTurnAnimator(): void {    const animator = this.turnAnimator;
    this.turnAnimator = undefined;
    if (animator !== undefined) {
      try {
        animator.cancel();
      } catch (error) {
        console.error(`[ReaderPage] 取消翻页动画失败: ${error}`);
      }
    }
  }

  resetPageTurnTransition(): void {
    if (this.pageTurnTimer >= 0) {
      clearTimeout(this.pageTurnTimer);
      this.pageTurnTimer = -1;
    }
    this.cancelTurnAnimator();
    this.turnMode = ReaderTransitionMode.NONE;
    this.turnTransition = new ReaderPageTransition();
    this.turnTargetPageIndex = -1;
    this.pageTurnOffsetX = 0;
    this.pageTurnOffsetY = 0;
    this.pageTurnOpacity = 1;
    this.pageTurnAnimating = false;
  }

  turnReaderChapter(delta: number): void {
    this.onSelectChapterIndex(this.getChapterIndex() + delta);
  }

  /** 滚动坐标系里正文区的顶边（画布局部 px）。 */
  readerScrollContentTopPx(request: ReaderCanvasDrawRequest): number {
    // 画布自己从 0 开始画，正文顶边就是 layout.originYpx；页眉与标题在画布之外
    return request.layout.originYpx;
  }

  /** 当前页还能不能往回翻（上游 `canTurnPrevious`：窗口有上一页或还有上一章）。 */
  canTurnToPrevious(): boolean {
    return canTurnPrevious(this.localReaderPages, this.currentPageIndex, this.getChapterIndex() > 0);
  }

  /** 当前页还能不能往后翻（上游 `canTurnNext`：窗口有下一页或还有下一章）。 */
  canTurnToNext(): boolean {
    return canTurnNext(this.localReaderPages, this.currentPageIndex,
      this.getChapterIndex() + 1 < this.getChapterCount());
  }

  /**
   * 连续滚动也走画布（上游 ReaderCanvasSurface.kt:1517-1540 的 ScrollPageStack）。
   *
   * 改造前滚动模式退回 ArkUI `Scroll` 把整章铺开，一是有两套排版（KI-EXP2 的残留形态），
   * 二是拿不到行几何，KI-C3 的下划线四项与选区都只得分页模式才有。
   */
  usesCanvasScroll(): boolean {
    // P3-E：在线书同样走连续滚动画布。
    return this.effectivePageAnim() === 3;
  }

  /**
   * 滚动模式的整章内容高度（vp）：所有页的滚动 extent 累加。
   *
   * 上游 `scrollExtentPx` 就是排版游标，章末页再加 `chapterEndPaddingPx`；
   * 这里与画布 `pageScrollExtent()` 用同一套累加口径，保证进度条与实际可滚范围一致。
   */
  readerScrollContentHeight(): number {
    const pages = this.localReaderPages;
    if (pages.length === 0) {
      return Math.max(0, this.viewportHeight);
    }
    // 页层批次 4：滚动进度是「本章」的进度，窗口表里的邻章页不能算进本章可滚高度，
    // 否则分母偏大、进度条与跳百分比都会漂移（B8 第 8 行偏移延续本轮仍不做）。
    const current = pages[this.currentPageIndex];
    const currentChapter = current?.chapterIndex ?? this.getChapterIndex();
    const endPadding = 20;
    const bodyHeight = this.getBodyContentHeight(
      this.readerInfoControllerLogic.isReaderHeaderVisible() ? this.readerInfoControllerLogic.getReaderInfoReserve(true) : 0,
      this.readerInfoControllerLogic.isReaderFooterVisible() ? this.readerInfoControllerLogic.getReaderInfoReserve(false) : 0);
    let total = 0;
    let lastChapterPage = false;
    for (let index = 0; index < pages.length; index++) {
      const page = pages[index];
      if (page === undefined) {
        continue;
      }
      if ((page.chapterIndex ?? 0) !== currentChapter) {
        continue;
      }
      let used = 0;
      for (const line of page.lines) {
        used += line.verticalSpaceBefore + line.height + line.paragraphSpacingAfter;
      }
      if (page.titleOnly && used <= 0) {
        used = Math.max(1, bodyHeight);
      }
      total += Math.max(1, used);
      lastChapterPage = true;
    }
    // 章末页再加 chapterEndPadding：只有本章真的有页时才加。
    if (lastChapterPage) {
      total += endPadding;
    }
    // 内容不足一屏时也要能停在一屏的高度上，与上游 minOf(0, viewport - extent) 同口径
    return Math.max(1, total);
  }

  /**
   * 滚动模式的可滚高度（vp）：整章内容高减去一屏。
   *
   * 画布把整章按页堆叠绘制，`scrollOffset` 就是这个堆叠坐标系里的平移量，
   * 所以可滚范围不再是 `Scroll` 组件的内容尺寸，而是 `readerScrollContentHeight()`。
   */
  readerScrollTotalHeight(): number {
    return Math.max(0, this.readerScrollContentHeight() - this.viewportHeight);
  }

  /**
   * 章内绝对滚动位移（vp）：当前页之前的页 extent 之和 + 当前页内偏移。
   *
   * `scrollOffset` 只记「相对当前页」的平移（上游 scrollOffsetState 同口径），
   * 直接用它会每换一页就把进度打回 0，进度条与「跳到百分比」都会错。
   */
  readerScrollAbsoluteOffset(): number {
    const pages = this.localReaderPages;
    // 页层批次 4：只累加「本章、当前页之前」的页 extent，窗口表里排在前面的
    // 上一章页不算进本章绝对位移。
    const current = pages[this.currentPageIndex];
    const currentChapter = current?.chapterIndex ?? this.getChapterIndex();
    let before = 0;
    for (let index = 0; index < this.currentPageIndex && index < pages.length; index++) {
      const page = pages[index];
      if (page === undefined) { continue; }
      if ((page.chapterIndex ?? 0) !== currentChapter) { continue; }
      let used = 0;
      for (const line of page.lines) {
        used += line.verticalSpaceBefore + line.height + line.paragraphSpacingAfter;
      }
      if (page.titleOnly && used <= 0) {
        used = Math.max(1, this.getBodyContentHeight(
          this.readerInfoControllerLogic.isReaderHeaderVisible() ? this.readerInfoControllerLogic.getReaderInfoReserve(true) : 0,
          this.readerInfoControllerLogic.isReaderFooterVisible() ? this.readerInfoControllerLogic.getReaderInfoReserve(false) : 0));
      }
      before += Math.max(1, used);
    }
    // scrollOffset 负值=往后读（见 ReaderScrollPolicy.apply 的 crossing NEXT），
    // 故当前页内已读量是 -scrollOffset（正值），绝对位移随阅读前进递增。
    return before - this.scrollOffset;
  }

  /** 把章内绝对位移还原成「当前页索引 + 页内偏移」。 */
  seekReaderScrollAbsolute(target: number): void {
    if (!this.chapterBoundaryContinuation) { this.pendingChapterScrollVp = 0; }
    const pages = this.localReaderPages;
    if (pages.length === 0) {
      return;
    }
    // 页层批次 4：只在本章页里还原「当前页索引 + 页内偏移」，
    // 窗口表里的邻章页不参与，落点 `index` 仍是窗口页表下标。
    const current = pages[this.currentPageIndex];
    const currentChapter = current?.chapterIndex ?? this.getChapterIndex();
    const chapterIndexes: number[] = [];
    for (let index = 0; index < pages.length; index++) {
      const page = pages[index];
      if (page === undefined) { continue; }
      if ((page.chapterIndex ?? 0) === currentChapter) { chapterIndexes.push(index); }
    }
    const footerReserve = this.readerInfoControllerLogic.isReaderFooterVisible() ? this.readerInfoControllerLogic.getReaderInfoReserve(false) : 0;
    const headerReserve = this.readerInfoControllerLogic.isReaderHeaderVisible() ? this.readerInfoControllerLogic.getReaderInfoReserve(true) : 0;
    const bodyHeight = this.getBodyContentHeight(headerReserve, footerReserve);
    let remaining = Math.max(0, target);
    for (let order = 0; order < chapterIndexes.length; order++) {
      const index = chapterIndexes[order] ?? -1;
      const page = pages[index];
      if (page === undefined) { continue; }
      let used = 0;
      for (const line of page.lines) {
        used += line.verticalSpaceBefore + line.height + line.paragraphSpacingAfter;
      }
      if (page.titleOnly && used <= 0) { used = Math.max(1, bodyHeight); }
      const extent = Math.max(1, used);
      if (remaining < extent || order === chapterIndexes.length - 1) {
        this.currentPageIndex = index;
        // 与 readerScrollAbsoluteOffset 互逆：页内已读 remaining → scrollOffset 取负。
        // 批4 曾写成正值，导致朗读高亮跟随时内容往回滚。
        this.scrollOffset = -Math.min(remaining, Math.max(0, extent - 1));
        return;
      }
      remaining -= extent;
    }
  }
}
