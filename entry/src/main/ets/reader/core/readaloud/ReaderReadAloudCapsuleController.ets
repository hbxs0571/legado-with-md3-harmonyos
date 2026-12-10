/**
 * 朗读胶囊（折叠/拖动/封面旋转/位置持久化）
 *
 * 从 `pages/ReaderPage.ets` 抽出（批12 拆分 ReaderPage，B 方案）。
 *
 * 搬迁纪律：方法体逐字照抄；页面侧的 `this.xxx` 由本类的同名访问器 / 转发方法解析，
 * 因此被搬方法体一行未改。
 */

import { ANY_ANCHOR_KIND, ReadAloudMorphStore } from '../../../readaloud/ReadAloudMorphState';
import { ReadAloudSettingsSnapshot } from '../../../data/repository/ReadAloudSettingsRepository';
import { ReadAloudSpan } from '../../../readaloud/SystemTtsPlayer';
import { ReaderCanvasRenderController } from '../canvas/ReaderCanvasRenderController.ets';
import { ReaderCanvasRenderer } from '../../ReaderCanvasSurface';
import { ReaderCanvasSelectionController } from '../canvas/ReaderCanvasSelectionController.ets';
import { appContainer } from '../../../di/AppContainer';
import { copyReadAloudSettings } from '../../../data/repository/ReadAloudSettingsRepository';

/** ReaderReadAloudCapsuleController 所需的宿主能力。页面侧用 struct 直接实现本接口。 */
export interface ReaderReadAloudCapsuleHost {
  // ---- 状态（页面 @State / @Prop / 字段的 get/set 桥）----
  getBgmSceneOrdinal(): number;
  setBgmSceneOrdinal(next: number): void;
  getBgmSceneVisible(): boolean;
  setBgmSceneVisible(next: boolean): void;
  getCapsuleAloudState(): number;
  getCapsuleCollapsed(): boolean;
  setCapsuleCollapsed(next: boolean): void;
  getCapsuleCoverAngle(): number;
  setCapsuleCoverAngle(next: number): void;
  getCapsuleWidthAnim(): number;
  setCapsuleWidthAnim(next: number): void;
  getCapsuleX(): number;
  setCapsuleX(next: number): void;
  getCapsuleY(): number;
  setCapsuleY(next: number): void;
  getLocalSemanticContent(): string;
  getReadAloudActive(): boolean;
  getReadAloudCapsuleSettings(): ReadAloudSettingsSnapshot;
  getReadAloudSpan(): ReadAloudSpan;
  getReaderContentWidth(): number;
  getReaderNightMode(): boolean;
  getViewportHeight(): number;
  getCapsuleCollapseTimer(): number;
  setCapsuleCollapseTimer(next: number): void;
  getCapsuleCoverSize(): number;
  getCapsuleCoverTimer(): number;
  setCapsuleCoverTimer(next: number): void;
  getCapsuleHeight(): number;
  getCapsulePosInitialized(): boolean;
  setCapsulePosInitialized(next: boolean): void;
  getCapsuleWidthCollapsed(): number;
  getOnCapsuleOpenPlayer(): () => void;
  setOnCapsuleOpenPlayer(next: () => void): void;
  getReaderCanvasRenderer(): ReaderCanvasRenderer;
  setReaderCanvasRenderer(next: ReaderCanvasRenderer): void;

  // ---- 页面动作 ----
  getUIContext(): UIContext;
  readonly readerCanvasRenderControllerLogic: ReaderCanvasRenderController;
  readonly readerCanvasSelectionControllerLogic: ReaderCanvasSelectionController;
}

/** 朗读胶囊（折叠/拖动/封面旋转/位置持久化） 逻辑。构造时接管宿主引用。 */
export class ReaderReadAloudCapsuleController {
  private host: ReaderReadAloudCapsuleHost;

  private readonly capsuleCenterFromBottom: number = 72;
  private readonly capsuleWidthExpanded: number = 140;

  constructor(host: ReaderReadAloudCapsuleHost) {
    this.host = host;
  }

  // ===== 访问器：把页面侧 get/set 桥成「像字段一样」的成员 =====

  get bgmSceneOrdinal(): number {
    return this.host.getBgmSceneOrdinal();
  }

  set bgmSceneOrdinal(next: number) {
    this.host.setBgmSceneOrdinal(next);
  }

  get bgmSceneVisible(): boolean {
    return this.host.getBgmSceneVisible();
  }

  set bgmSceneVisible(next: boolean) {
    this.host.setBgmSceneVisible(next);
  }

  get capsuleAloudState(): number {
    return this.host.getCapsuleAloudState();
  }

  get capsuleCollapsed(): boolean {
    return this.host.getCapsuleCollapsed();
  }

  set capsuleCollapsed(next: boolean) {
    this.host.setCapsuleCollapsed(next);
  }

  get capsuleCoverAngle(): number {
    return this.host.getCapsuleCoverAngle();
  }

  set capsuleCoverAngle(next: number) {
    this.host.setCapsuleCoverAngle(next);
  }

  get capsuleWidthAnim(): number {
    return this.host.getCapsuleWidthAnim();
  }

  set capsuleWidthAnim(next: number) {
    this.host.setCapsuleWidthAnim(next);
  }

  get capsuleX(): number {
    return this.host.getCapsuleX();
  }

  set capsuleX(next: number) {
    this.host.setCapsuleX(next);
  }

  get capsuleY(): number {
    return this.host.getCapsuleY();
  }

  set capsuleY(next: number) {
    this.host.setCapsuleY(next);
  }

  get localSemanticContent(): string {
    return this.host.getLocalSemanticContent();
  }

  get readAloudActive(): boolean {
    return this.host.getReadAloudActive();
  }

  get readAloudCapsuleSettings(): ReadAloudSettingsSnapshot {
    return this.host.getReadAloudCapsuleSettings();
  }

  get readAloudSpan(): ReadAloudSpan {
    return this.host.getReadAloudSpan();
  }

  get readerContentWidth(): number {
    return this.host.getReaderContentWidth();
  }

  get readerNightMode(): boolean {
    return this.host.getReaderNightMode();
  }

  get viewportHeight(): number {
    return this.host.getViewportHeight();
  }

  get capsuleCollapseTimer(): number {
    return this.host.getCapsuleCollapseTimer();
  }

  set capsuleCollapseTimer(next: number) {
    this.host.setCapsuleCollapseTimer(next);
  }

  get capsuleCoverSize(): number {
    return this.host.getCapsuleCoverSize();
  }


  get capsuleCoverTimer(): number {
    return this.host.getCapsuleCoverTimer();
  }

  set capsuleCoverTimer(next: number) {
    this.host.setCapsuleCoverTimer(next);
  }

  get capsuleHeight(): number {
    return this.host.getCapsuleHeight();
  }


  get capsulePosInitialized(): boolean {
    return this.host.getCapsulePosInitialized();
  }

  set capsulePosInitialized(next: boolean) {
    this.host.setCapsulePosInitialized(next);
  }

  get capsuleWidthCollapsed(): number {
    return this.host.getCapsuleWidthCollapsed();
  }


  get onCapsuleOpenPlayer(): () => void {
    return this.host.getOnCapsuleOpenPlayer();
  }

  set onCapsuleOpenPlayer(next: () => void) {
    this.host.setOnCapsuleOpenPlayer(next);
  }



  get readerCanvasRenderer(): ReaderCanvasRenderer {
    return this.host.getReaderCanvasRenderer();
  }

  set readerCanvasRenderer(next: ReaderCanvasRenderer) {
    this.host.setReaderCanvasRenderer(next);
  }



  getUIContext(): UIContext {
    return this.host.getUIContext();
  }

  get readerCanvasRenderControllerLogic(): ReaderCanvasRenderController {
    return this.host.readerCanvasRenderControllerLogic;
  }

  get readerCanvasSelectionControllerLogic(): ReaderCanvasSelectionController {
    return this.host.readerCanvasSelectionControllerLogic;
  }

  // ===== 簇外页面方法的同名转发（方法体因此不用改） =====

  // ===== 以下方法体逐字照抄自 ReaderPage.ets =====

  /** 进度环百分比：当前段首坐标 / 本章正文长度（与段高亮同一语义坐标口径）。 */
  currentAloudProgress(): number {
    const total = this.localSemanticContent.length;
    if (total <= 0 || this.readAloudSpan.start < 0) { return 0; }
    return Math.max(0, Math.min(100,
      Math.round(this.readAloudSpan.start / total * 100)));
  }

  /** 胶囊是否处于暂停态：上游 isPaused 决定封面是否旋转、播放暂停图标方向。 */
  capsulePaused(): boolean {
    return this.capsuleAloudState !== 1;
  }

  /** 按上游 tween(320) 连续展开/折叠；仅展开态重新起自动收起计时。 */
  setCapsuleCollapsed(collapsed: boolean): void {
    const target = collapsed ? this.capsuleWidthCollapsed : this.capsuleWidthExpanded;
    this.getUIContext().animateTo({ duration: 320, curve: Curve.EaseInOut }, () => {
      this.capsuleWidthAnim = target;
      this.capsuleCollapsed = collapsed;
    });
    if (!collapsed) { this.resetCapsuleCollapseTimer(); }
  }

  /** 上游封面播放时 20 秒转一圈（coverRotation:141-149），暂停即停。 */
  syncCapsuleCoverRotation(): void {
    if (this.capsuleCoverTimer >= 0) {
      clearInterval(this.capsuleCoverTimer);
      this.capsuleCoverTimer = -1;
    }
    if (!this.readAloudActive || this.capsuleAloudState !== 1) { return; }
    this.capsuleCoverTimer = setInterval(() => {
      this.capsuleCoverAngle = (this.capsuleCoverAngle + 3) % 360;
    }, 100);
  }

  /** 封面点击（上游 :310-313）：折叠/半展开时先展开，完全展开时打开听书界面 player。 */
  onCapsuleCoverClick(): void {
    if (this.capsuleCollapsed) {
      this.setCapsuleCollapsed(false);
    } else {
      this.onCapsuleOpenPlayer();
    }
    this.resetCapsuleCollapseTimer();
  }

  /** 任何触摸重置自动收起计时；仅在播放中 + 开关开 + 当前展开时重新计时。 */
  resetCapsuleCollapseTimer(): void {
    if (this.capsuleCollapseTimer >= 0) {
      clearTimeout(this.capsuleCollapseTimer);
      this.capsuleCollapseTimer = -1;
    }
    if (this.readAloudActive && this.readAloudCapsuleSettings.capsuleAutoCollapse && !this.capsuleCollapsed) {
      this.capsuleCollapseTimer = setTimeout(() => {
        this.setCapsuleCollapsed(true);
        this.capsuleCollapseTimer = -1;
      }, 3000);
    }
  }

  /**
   * 上游 CapsulePosition.kt:5-6 明确：偏好存的是相对屏幕底部中央的中心偏移（vp），
   * 不是左上坐标。默认 0,0 → 胶囊中心落在屏幕中央、距底 72vp（上游 CapsuleDefaultCenterFromBottomDp）。
   */
  syncCapsulePositionFromSettings(): void {
    if (this.readerContentWidth <= 0 || this.viewportHeight <= 0) { return; }
    this.capsuleX = this.readerContentWidth / 2 + this.readAloudCapsuleSettings.capsuleOffsetX;
    this.capsuleY = this.viewportHeight - this.capsuleCenterFromBottom
      - this.readAloudCapsuleSettings.capsuleOffsetY;
    // 上游 collapsed 初值（ReadAloudCapsule.kt:166）：保存位置贴左右边缘则初始即折叠。
    const edge = this.readerContentWidth / 2;
    this.capsuleCollapsed = edge > 0 &&
      (this.readAloudCapsuleSettings.capsuleOffsetX <= -edge + 0.5 ||
       this.readAloudCapsuleSettings.capsuleOffsetX >= edge - 0.5);
    this.capsuleWidthAnim = this.capsuleCollapsed
      ? this.capsuleWidthCollapsed : this.capsuleWidthExpanded;
    this.capsulePosInitialized = true;
  }

  /** 胶囊是否可见：播放中 + 设置开启。 */
  capsuleVisible(): boolean {
    return this.readAloudActive && this.readAloudCapsuleSettings.showReadAloudCapsule;
  }

  /** 位置钳位：限制在视口内，否则拖出屏幕就再也找不回来（本地必须多写）。 */
  clampCapsule(x: number, y: number): void {
    const halfW = this.capsuleCurrentWidth() / 2;
    const halfH = this.capsuleHeight / 2;
    this.capsuleX = Math.max(halfW, Math.min(x, this.readerContentWidth - halfW));
    this.capsuleY = Math.max(halfH, Math.min(y, this.viewportHeight - halfH));
  }

  /** 胶囊当前宽度：展开态揭示按钮，折叠态只剩封面。 */
  capsuleCurrentWidth(): number {
    return this.capsuleCollapsed ? this.capsuleWidthCollapsed : this.capsuleWidthExpanded;
  }

  /**
   * 上游 capsulePresentationOffsetX（CapsulePosition.kt:42-52）：展开时中心连续让位，
   * 保证完整胶囊不出屏。本地按当前渲染宽度把中心再钳位一次（不改存储的 capsuleX）。
   */
  capsuleRenderX(): number {
    const half = this.capsuleWidthAnim / 2;
    const w = this.readerContentWidth > 0 ? this.readerContentWidth : half * 2;
    return Math.max(half, Math.min(this.capsuleX, w - half));
  }

  /** 松手存偏好：把钳位后的坐标写回仓库（capsuleOffsetX/Y）。 */
  persistCapsulePosition(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) { return; }
    const updated: ReadAloudSettingsSnapshot =
      copyReadAloudSettings(this.readAloudCapsuleSettings);
    // 反弹回上游坐标语义：相对底部中央的中心偏移。
    // 边缘吸附时 capsuleX 被设为视口边界（0 或屏宽），要还原成 ±edge 供 dockSide 判定，
    // 而不是 (0 - W/2) 直接存。
    const halfW: number = this.readerContentWidth / 2;
    if (this.capsuleX <= 0) {
      updated.capsuleOffsetX = -halfW;
    } else if (this.capsuleX >= this.readerContentWidth) {
      updated.capsuleOffsetX = halfW;
    } else {
      updated.capsuleOffsetX = this.capsuleX - halfW;
    }
    updated.capsuleOffsetY = this.viewportHeight - this.capsuleCenterFromBottom - this.capsuleY;
    appContainer().readAloudSettings.save(context, updated);
  }

  /**
   * 上报朗读胶囊的形变起点，供听书界面开合动画使用（对齐上游 ReadAloudMorphState.reportPanelStart）。
   *
   * 胶囊是自绘节点，只能在 onAreaChange 里读到矩形；上报时机必然是收起态（进度 0），
   * 所以进度固定传 0，与上游 reportPanelStart 的守卫（进度为 0 或已展开才写）一致。
   */
  reportCapsuleMorphAnchors(panel: Area): void {
    const ctx = this.getUIContext();
    const xPx = ctx.vp2px(Number(panel.position.x));
    const yPx = ctx.vp2px(Number(panel.position.y));
    const wPx = ctx.vp2px(Number(panel.width));
    const hPx = ctx.vp2px(Number(panel.height));
    if (wPx <= 0 || hPx <= 0) {
      return;
    }
    const morph = ReadAloudMorphStore.get();
    // 面板：矩形 + 圆角 28vp + 日白夜黑底色（上游 capsuleSurfaceColor 不跟随主题）。
    morph.reportPanelStart(0, { left: xPx, top: yPx, right: xPx + wPx, bottom: yPx + hPx },
      ctx.vp2px(this.capsuleHeight / 2), this.readerNightMode ? '#FF000000' : '#FFFFFFFF', ANY_ANCHOR_KIND);
    // 封面：面板内左侧 4vp 内边距 + 48vp 圆图，垂直居中（面板 56vp 高）。
    const coverLeft = xPx + ctx.vp2px(4);
    const coverTop = yPx + (hPx - ctx.vp2px(this.capsuleCoverSize)) / 2;
    const coverSize = ctx.vp2px(this.capsuleCoverSize);
    morph.reportCoverStart(0,
      { left: coverLeft, top: coverTop, right: coverLeft + coverSize, bottom: coverTop + coverSize },
      coverSize / 2, this.capsuleCoverAngle, ANY_ANCHOR_KIND);
  }

  /**
   * 点角色胶囊 / 配乐胶囊。
   *
   * 对齐上游 `ReadBookController.kt:601-609`：角色胶囊走 `ReadBookSheet.RoleCast(quoteOrdinal)`，
   * 配乐胶囊走 `ReadBookSheet.BgmScene(element.paragraphIndex)`。本地角色分配窗口已有独立入口
   * （朗读配置页的「人物与角色配音」），这里只接配乐胶囊，角色胶囊维持原有点击行为不拦截。
   */
  handleCapsuleTap(x: number, y: number): boolean {
    const context = this.getUIContext();
    const xpx = context.vp2px(x);
    const ypx = this.readerCanvasSelectionControllerLogic.canvasContentY(this.readerCanvasSelectionControllerLogic.canvasViewportY(context, y));
    const box = this.readerCanvasRenderer.hitTestCapsuleBox(xpx, ypx);
    if (box === undefined || box.item === undefined) {
      return false;
    }
    const item = box.item;
    if (item.kind !== 'bgmScene') {
      return false;
    }
    const ordinal = item.paragraphOrdinal;
    if (ordinal === undefined || ordinal < 0) {
      return false;
    }
    this.bgmSceneOrdinal = ordinal;
    this.bgmSceneVisible = true;
    this.readerCanvasRenderControllerLogic.paintReaderCanvas();
    return true;
  }
}
