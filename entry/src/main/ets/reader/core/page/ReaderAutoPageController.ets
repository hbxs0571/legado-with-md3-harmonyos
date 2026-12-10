/**
 * 自动翻页（定时器/速度/开关）
 *
 * 从 `pages/ReaderPage.ets` 抽出（批12 拆分 ReaderPage，B 方案）。
 *
 * 搬迁纪律：方法体逐字照抄；页面侧的 `this.xxx` 由本类的同名访问器 / 转发方法解析，
 * 因此被搬方法体一行未改。
 */

import { AnimatorResult } from '@kit.ArkUI';
import { LocalReaderPage } from '../../../pages/LocalReaderPaginator';
import { ReaderCanvasRenderController } from '../canvas/ReaderCanvasRenderController.ets';
import { ReaderCurlTouchPolicy } from '../transition/ReaderPageCurl';
import { ReaderPageTransition, ReaderPageTransitionPolicy, ReaderScrollCrossing, ReaderScrollPolicy, ReaderScrollResult, ReaderTransitionDirection, ReaderTransitionMode, ReaderTransitionTransforms, readerTransitionModeFromPageAnim } from '../../ReaderCanvasSurface';
import { canTurnNext, chapterPosition, locateChapterPage } from '../navigation/ReaderPageIdentity';
import { window } from '@kit.ArkUI';

/** ReaderAutoPageController 所需的宿主能力。页面侧用 struct 直接实现本接口。 */
export interface ReaderAutoPageHost {
  // ---- 状态（页面 @State / @Prop / 字段的 get/set 桥）----
  getAutoPageActive(): boolean;
  setAutoPageActive(next: boolean): void;
  getAutoPageSecondsRemaining(): number;
  setAutoPageSecondsRemaining(next: number): void;
  getAutoPageSettingsVisible(): boolean;
  setAutoPageSettingsVisible(next: boolean): void;
  getAutoPageWaitingForChapter(): boolean;
  setAutoPageWaitingForChapter(next: boolean): void;
  getAutoReadSpeedSeconds(): number;
  getControlsVisible(): boolean;
  getCurrentPageIndex(): number;
  getLocalReaderPages(): LocalReaderPage[];
  getViewportHeight(): number;
  getAutoPageRevealVp(): number;
  setAutoPageRevealVp(next: number): void;
  getOnAutoReadSpeedChange(): (seconds: number) => void;
  setOnAutoReadSpeedChange(next: (seconds: number) => void): void;
  getOnTurnChapterBoundary(): (delta: number) => void;
  setOnTurnChapterBoundary(next: (delta: number) => void): void;
  getReaderCanvasRenderControllerLogic(): ReaderCanvasRenderController;
  setReaderCanvasRenderControllerLogic(next: ReaderCanvasRenderController): void;
  getScrollMotionActive(): boolean;
  setScrollMotionActive(next: boolean): void;

  // ---- 页面动作 ----
  getUIContext(): UIContext;
  applyReaderScrollDelta(deltaPx: number): boolean;
  canTurnToNext(): boolean;
  readerThemeIsEInk(): boolean;
  turnReaderPage(delta: number): void;
  usesCanvasScroll(): boolean;
}

/** 自动翻页（定时器/速度/开关） 逻辑。构造时接管宿主引用。 */
export class ReaderAutoPageController {
  private host: ReaderAutoPageHost;

  private autoPageTimer: number = -1;
  private autoPageTurnAnimator: AnimatorResult | undefined = undefined;

  constructor(host: ReaderAutoPageHost) {
    this.host = host;
  }

  // ===== 访问器：把页面侧 get/set 桥成「像字段一样」的成员 =====

  get autoPageActive(): boolean {
    return this.host.getAutoPageActive();
  }

  set autoPageActive(next: boolean) {
    this.host.setAutoPageActive(next);
  }

  get autoPageSecondsRemaining(): number {
    return this.host.getAutoPageSecondsRemaining();
  }

  set autoPageSecondsRemaining(next: number) {
    this.host.setAutoPageSecondsRemaining(next);
  }

  get autoPageSettingsVisible(): boolean {
    return this.host.getAutoPageSettingsVisible();
  }

  set autoPageSettingsVisible(next: boolean) {
    this.host.setAutoPageSettingsVisible(next);
  }

  get autoPageWaitingForChapter(): boolean {
    return this.host.getAutoPageWaitingForChapter();
  }

  set autoPageWaitingForChapter(next: boolean) {
    this.host.setAutoPageWaitingForChapter(next);
  }

  get autoReadSpeedSeconds(): number {
    return this.host.getAutoReadSpeedSeconds();
  }

  get controlsVisible(): boolean {
    return this.host.getControlsVisible();
  }

  get currentPageIndex(): number {
    return this.host.getCurrentPageIndex();
  }

  get localReaderPages(): LocalReaderPage[] {
    return this.host.getLocalReaderPages();
  }

  get viewportHeight(): number {
    return this.host.getViewportHeight();
  }

  get autoPageRevealVp(): number {
    return this.host.getAutoPageRevealVp();
  }

  set autoPageRevealVp(next: number) {
    this.host.setAutoPageRevealVp(next);
  }

  get onAutoReadSpeedChange(): (seconds: number) => void {
    return this.host.getOnAutoReadSpeedChange();
  }

  set onAutoReadSpeedChange(next: (seconds: number) => void) {
    this.host.setOnAutoReadSpeedChange(next);
  }

  get onTurnChapterBoundary(): (delta: number) => void {
    return this.host.getOnTurnChapterBoundary();
  }

  set onTurnChapterBoundary(next: (delta: number) => void) {
    this.host.setOnTurnChapterBoundary(next);
  }

  get readerCanvasRenderControllerLogic(): ReaderCanvasRenderController {
    return this.host.getReaderCanvasRenderControllerLogic();
  }

  set readerCanvasRenderControllerLogic(next: ReaderCanvasRenderController) {
    this.host.setReaderCanvasRenderControllerLogic(next);
  }

  get scrollMotionActive(): boolean {
    return this.host.getScrollMotionActive();
  }

  set scrollMotionActive(next: boolean) {
    this.host.setScrollMotionActive(next);
  }

  getUIContext(): UIContext {
    return this.host.getUIContext();
  }

  // ===== 簇外页面方法的同名转发（方法体因此不用改） =====

  applyReaderScrollDelta(deltaPx: number): boolean {
    return this.host.applyReaderScrollDelta(deltaPx);
  }

  canTurnToNext(): boolean {
    return this.host.canTurnToNext();
  }

  readerThemeIsEInk(): boolean {
    return this.host.readerThemeIsEInk();
  }

  turnReaderPage(delta: number): void {
    this.host.turnReaderPage(delta);
  }

  usesCanvasScroll(): boolean {
    return this.host.usesCanvasScroll();
  }

  // ===== 以下方法体逐字照抄自 ReaderPage.ets =====

  /** 底栏的渐变模糊背景层。方向取反：上淡下浓。 */
  stopAutoPageTimer(): void {
    if (this.autoPageTimer >= 0) {
      clearTimeout(this.autoPageTimer);
      this.autoPageTimer = -1;
    }
    this.cancelAutoPageTurn();
  }

  cancelAutoPageTurn(): void {
    // 电子书主题的 DISCRETE 档是一次性定时器（上游 `delay(autoPageRemainingMillis)`），
    // 与逐帧动画是两条路径，取消时两条都要断，否则关了自动翻页还会在到点时翻一页。
    if (this.autoPageTimer >= 0) {
      clearTimeout(this.autoPageTimer);
      this.autoPageTimer = -1;
    }
    if (this.autoPageTurnAnimator !== undefined) {
      this.autoPageTurnAnimator.cancel();
      this.autoPageTurnAnimator = undefined;
    }
    if (this.autoPageRevealVp !== 0) {
      this.autoPageRevealVp = 0;
      this.readerCanvasRenderControllerLogic.paintReaderCanvas();
    }
  }

  /**
   * 自动翻页的一个整页周期：逐帧推进，而不是整页跳。
   *
   * 上游 `ReaderCanvasSurface.kt:890-920`：分页模式每帧 `autoRevealPx += viewport / 时长 * 帧间隔`，
   * 满一屏就翻页并把 `autoRevealPx` 归零；滚动模式则把同样的速度摊到 `scrollOffset` 上。
   * 本地用 `createAnimator` 逐帧回调代替 `withFrameNanos` 循环。
   */
  startAutoPageTurn(): void {
    this.cancelAutoPageTurn();
    if (!this.autoPageActive || this.controlsVisible || this.autoPageSettingsVisible ||
      this.autoPageWaitingForChapter) {
      return;
    }
    // 上游 `if (scrollMotionActive) return@LaunchedEffect`：滚动动画期间不自动翻屏
    if (this.scrollMotionActive) {
      return;
    }
    const context = this.getUIContext();
    const duration = Math.max(1, Math.round(this.autoReadSpeedSeconds * 1000));
    const scrollMode = this.usesCanvasScroll();
    const viewportPx = context.vp2px(Math.max(1, this.viewportHeight));
    // 电子书主题走 DISCRETE 档：上游 `ReaderAutoPagePolicy.visualMode(isEInkMode)` 为
    // DISCRETE 时**不揭示**，只等满一个整页时长后直接翻页（旧 `AutoPager` 电子墨水分支：
    // `pause()` 只 removeCallbacks，`resume()` 重新 postDelayed，整段重新计时）。
    // 逐帧动画在墨水屏上会留下残影，所以这条路径必须与 PROGRESSIVE 分开。
    // 上游 `ReaderAutoPagePolicy.visualMode(isEInkMode)` **只看电子墨水主题**，与
    // transitionMode 无关：墨水屏 + 连续滚动同样是 DISCRETE 档（不逐帧揭示，等满
    // 一个整页时长直接推进一屏）。本地原来多判了 `&& !scrollMode`，墨水屏下开滚动
    // 会掉回 PROGRESSIVE 逐帧平滑滚动——那正是墨水屏最忌讳的残影路径。
    if (this.readerThemeIsEInk()) {
      this.autoPageRevealVp = 0;
      this.autoPageTimer = setTimeout(() => {
        this.autoPageTimer = -1;
        if (!this.autoPageActive) {
          return;
        }
        if (!this.canTurnToNext()) {
          this.autoPageActive = false;
          this.readerCanvasRenderControllerLogic.paintReaderCanvas();
          return;
        }
        const position = chapterPosition(this.localReaderPages, this.currentPageIndex);
        if (position !== undefined && position.pageIndex + 1 < position.pageCount) {
          this.turnReaderPage(1);
        } else {
          this.autoPageWaitingForChapter = true;
          this.onTurnChapterBoundary(1);
        }
        this.startAutoPageTurn();
      }, duration);
      return;
    }
    let appliedPx = 0;
    const animator = context.createAnimator({
      duration, easing: 'linear', delay: 0, fill: 'forwards', direction: 'normal', iterations: 1, begin: 0, end: 1
    });
    animator.onFrame = (progress: number) => {
      const clamped = Math.max(0, Math.min(1, progress));
      if (scrollMode) {
        // 滚动模式没有「下一页」，整段时间匀速推进一屏（上游 SCROLL 分支同口径）
        const target = viewportPx * clamped;
        this.applyReaderScrollDelta(target - appliedPx);
        appliedPx = target;
        return;
      }
      this.autoPageRevealVp = context.px2vp(viewportPx * clamped);
      this.readerCanvasRenderControllerLogic.paintReaderCanvas();
    };
    animator.onFinish = () => {
      this.autoPageTurnAnimator = undefined;
      if (!scrollMode && this.autoPageRevealVp !== 0) {
        this.autoPageRevealVp = 0;
      }
      if (!this.autoPageActive) {
        this.readerCanvasRenderControllerLogic.paintReaderCanvas();
        return;
      }
      if (!this.canTurnToNext()) {
        // 上游在分页模式翻到头就停；滚动模式不自动关（由用户停）
        if (!scrollMode) {
          this.autoPageActive = false;
          this.readerCanvasRenderControllerLogic.paintReaderCanvas();
          return;
        }
        this.startAutoPageTurn();
        return;
      }
      const position = chapterPosition(this.localReaderPages, this.currentPageIndex);
      if (position !== undefined && position.pageIndex + 1 < position.pageCount) {
        this.turnReaderPage(1);
      } else {
        this.autoPageWaitingForChapter = true;
        this.onTurnChapterBoundary(1);
      }
      this.startAutoPageTurn();
    };
    this.autoPageTurnAnimator = animator;
    animator.play();
  }

  toggleAutoPage(): void {
    if (this.autoPageActive) {
      this.autoPageSettingsVisible = true;
      return;
    }
    this.autoPageActive = true;
    this.autoPageSecondsRemaining = this.autoReadSpeedSeconds;
    this.stopAutoPageTimer();
    this.startAutoPageTurn();
  }

  setAutoPageSpeed(seconds: number): void {
    const value = Math.max(1, Math.min(120, Math.round(seconds)));
    this.autoPageSecondsRemaining = value;
    this.onAutoReadSpeedChange(value);
  }
}
