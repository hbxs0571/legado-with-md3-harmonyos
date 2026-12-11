/**
 * 点击分发（正文/划线/图片/动作菜单）
 *
 * 从 `pages/ReaderPage.ets` 抽出（批12 拆分 ReaderPage，B 方案）。
 *
 * 搬迁纪律：方法体逐字照抄；页面侧的 `this.xxx` 由本类的同名访问器 / 转发方法解析，
 * 因此被搬方法体一行未改。
 */

import { KeyCode } from '@kit.InputKit';
import { ReaderBookmarkController } from '../mark/ReaderBookmarkController.ets';
import { ReaderCanvasRenderController } from '../canvas/ReaderCanvasRenderController.ets';
import { ReaderCanvasRenderer } from '../../ReaderCanvasSurface';
import { ReaderCanvasSelectionController } from '../canvas/ReaderCanvasSelectionController.ets';
import { ReaderContentEditSheet } from '../../../components/ReaderContentEditSheet';
import { ReaderImagePreview } from '../../../components/ReaderImagePreview';
import { ReaderMarking } from '../../../model/ReaderMarking';
import { ReaderPageTurnController } from '../page/ReaderPageTurnController.ets';
import { ReaderProgressController } from '../page/ReaderProgressController.ets';
import { ReaderReadAloudCapsuleController } from '../readaloud/ReaderReadAloudCapsuleController.ets';
import { ReaderSearchNavItem } from '../../../model/ReaderSearchNav';
import { ReaderVolumeKeyPageController } from '../page/ReaderVolumeKeyPageController.ets';
import { Strings } from '../../../lib/Strings';
import { appContainer } from '../../../di/AppContainer';
import { chapterPosition } from '../navigation/ReaderPageIdentity';

/** ReaderTapDispatchController 所需的宿主能力。页面侧用 struct 直接实现本接口。 */
export interface ReaderTapDispatchHost {
  // ---- 状态（页面 @State / @Prop / 字段的 get/set 桥）----
  getAutoPageActive(): boolean;
  getAutoPageSettingsVisible(): boolean;
  setAutoPageSettingsVisible(next: boolean): void;
  getCanvasSelectionMenuVisible(): boolean;
  getClickImageBehavior(): string;
  getClickRegionActions(): string[];
  getControlsVisible(): boolean;
  setControlsVisible(next: boolean): void;
  getMarkings(): ReaderMarking[];
  getReadAloudActive(): boolean;
  getReaderContentWidth(): number;
  getReplaceEnabled(): boolean;
  getSearchNavIndex(): number;
  getSearchNavItems(): ReaderSearchNavItem[];
  getSelectionMenuMoreVisible(): boolean;
  setSelectionMenuMoreVisible(next: boolean): void;
  getViewportHeight(): number;
  getOnOpenCatalog(): () => void;
  setOnOpenCatalog(next: () => void): void;
  getOnOpenMarking(): (markingId: string) => void;
  setOnOpenMarking(next: (markingId: string) => void): void;
  getOnOpenReadAloudDefaultInterface(): () => void;
  setOnOpenReadAloudDefaultInterface(next: () => void): void;
  getOnOpenSearchContent(): (initialQuery?: string) => void;
  setOnOpenSearchContent(next: (initialQuery?: string) => void): void;
  getOnReadAloudNextParagraph(): () => void;
  setOnReadAloudNextParagraph(next: () => void): void;
  getOnReadAloudPauseToggle(): () => void;
  setOnReadAloudPauseToggle(next: () => void): void;
  getOnReadAloudPrevParagraph(): () => void;
  setOnReadAloudPrevParagraph(next: () => void): void;
  getOnReplaceEnabledChange(): (enabled: boolean) => void;
  setOnReplaceEnabledChange(next: (enabled: boolean) => void): void;
  getOnTurnChapterBoundary(): (delta: number) => void;
  setOnTurnChapterBoundary(next: (delta: number) => void): void;
  getOnUnavailableAction(): (message: string) => void;
  setOnUnavailableAction(next: (message: string) => void): void;
  getReaderBookmarkControllerLogic(): ReaderBookmarkController;
  setReaderBookmarkControllerLogic(next: ReaderBookmarkController): void;
  getReaderCanvasRenderControllerLogic(): ReaderCanvasRenderController;
  setReaderCanvasRenderControllerLogic(next: ReaderCanvasRenderController): void;
  getReaderCanvasRenderer(): ReaderCanvasRenderer;
  setReaderCanvasRenderer(next: ReaderCanvasRenderer): void;
  getReaderCanvasSelectionControllerLogic(): ReaderCanvasSelectionController;
  setReaderCanvasSelectionControllerLogic(next: ReaderCanvasSelectionController): void;
  getReaderPageTurnControllerLogic(): ReaderPageTurnController;
  setReaderPageTurnControllerLogic(next: ReaderPageTurnController): void;
  getReaderProgressControllerLogic(): ReaderProgressController;
  setReaderProgressControllerLogic(next: ReaderProgressController): void;
  getReaderReadAloudCapsuleControllerLogic(): ReaderReadAloudCapsuleController;
  setReaderReadAloudCapsuleControllerLogic(next: ReaderReadAloudCapsuleController): void;
  getReaderVolumeKeyPageControllerLogic(): ReaderVolumeKeyPageController;
  setReaderVolumeKeyPageControllerLogic(next: ReaderVolumeKeyPageController): void;

  // ---- 页面动作 ----
  getUIContext(): UIContext;
  getChapterIndex(): number;
  handleReaderKeyPage(delta: number, longPress: boolean): void;
  openContentEditor(): void;
  openReaderImagePreview(uri: string): void;
}

/** 点击分发（正文/划线/图片/动作菜单） 逻辑。构造时接管宿主引用。 */
export class ReaderTapDispatchController {
  private host: ReaderTapDispatchHost;

  private imageTapTimestamp: number = 0;
  private lastReaderTapTimestamp: number = 0;

  constructor(host: ReaderTapDispatchHost) {
    this.host = host;
  }

  // ===== 访问器：把页面侧 get/set 桥成「像字段一样」的成员 =====

  get autoPageActive(): boolean {
    return this.host.getAutoPageActive();
  }

  get autoPageSettingsVisible(): boolean {
    return this.host.getAutoPageSettingsVisible();
  }

  set autoPageSettingsVisible(next: boolean) {
    this.host.setAutoPageSettingsVisible(next);
  }

  get canvasSelectionMenuVisible(): boolean {
    return this.host.getCanvasSelectionMenuVisible();
  }

  get clickImageBehavior(): string {
    return this.host.getClickImageBehavior();
  }

  get clickRegionActions(): string[] {
    return this.host.getClickRegionActions();
  }

  get controlsVisible(): boolean {
    return this.host.getControlsVisible();
  }

  set controlsVisible(next: boolean) {
    this.host.setControlsVisible(next);
  }

  get markings(): ReaderMarking[] {
    return this.host.getMarkings();
  }

  get readAloudActive(): boolean {
    return this.host.getReadAloudActive();
  }

  get readerContentWidth(): number {
    return this.host.getReaderContentWidth();
  }

  get replaceEnabled(): boolean {
    return this.host.getReplaceEnabled();
  }

  get searchNavIndex(): number {
    return this.host.getSearchNavIndex();
  }

  get searchNavItems(): ReaderSearchNavItem[] {
    return this.host.getSearchNavItems();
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

  get onOpenCatalog(): () => void {
    return this.host.getOnOpenCatalog();
  }

  set onOpenCatalog(next: () => void) {
    this.host.setOnOpenCatalog(next);
  }

  get onOpenMarking(): (markingId: string) => void {
    return this.host.getOnOpenMarking();
  }

  set onOpenMarking(next: (markingId: string) => void) {
    this.host.setOnOpenMarking(next);
  }

  get onOpenReadAloudDefaultInterface(): () => void {
    return this.host.getOnOpenReadAloudDefaultInterface();
  }

  set onOpenReadAloudDefaultInterface(next: () => void) {
    this.host.setOnOpenReadAloudDefaultInterface(next);
  }

  get onOpenSearchContent(): (initialQuery?: string) => void {
    return this.host.getOnOpenSearchContent();
  }

  set onOpenSearchContent(next: (initialQuery?: string) => void) {
    this.host.setOnOpenSearchContent(next);
  }

  get onReadAloudNextParagraph(): () => void {
    return this.host.getOnReadAloudNextParagraph();
  }

  set onReadAloudNextParagraph(next: () => void) {
    this.host.setOnReadAloudNextParagraph(next);
  }

  get onReadAloudPauseToggle(): () => void {
    return this.host.getOnReadAloudPauseToggle();
  }

  set onReadAloudPauseToggle(next: () => void) {
    this.host.setOnReadAloudPauseToggle(next);
  }

  get onReadAloudPrevParagraph(): () => void {
    return this.host.getOnReadAloudPrevParagraph();
  }

  set onReadAloudPrevParagraph(next: () => void) {
    this.host.setOnReadAloudPrevParagraph(next);
  }

  get onReplaceEnabledChange(): (enabled: boolean) => void {
    return this.host.getOnReplaceEnabledChange();
  }

  set onReplaceEnabledChange(next: (enabled: boolean) => void) {
    this.host.setOnReplaceEnabledChange(next);
  }

  get onTurnChapterBoundary(): (delta: number) => void {
    return this.host.getOnTurnChapterBoundary();
  }

  set onTurnChapterBoundary(next: (delta: number) => void) {
    this.host.setOnTurnChapterBoundary(next);
  }

  get onUnavailableAction(): (message: string) => void {
    return this.host.getOnUnavailableAction();
  }

  set onUnavailableAction(next: (message: string) => void) {
    this.host.setOnUnavailableAction(next);
  }

  get readerBookmarkControllerLogic(): ReaderBookmarkController {
    return this.host.getReaderBookmarkControllerLogic();
  }

  set readerBookmarkControllerLogic(next: ReaderBookmarkController) {
    this.host.setReaderBookmarkControllerLogic(next);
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

  get readerPageTurnControllerLogic(): ReaderPageTurnController {
    return this.host.getReaderPageTurnControllerLogic();
  }

  set readerPageTurnControllerLogic(next: ReaderPageTurnController) {
    this.host.setReaderPageTurnControllerLogic(next);
  }

  get readerProgressControllerLogic(): ReaderProgressController {
    return this.host.getReaderProgressControllerLogic();
  }

  set readerProgressControllerLogic(next: ReaderProgressController) {
    this.host.setReaderProgressControllerLogic(next);
  }

  get readerReadAloudCapsuleControllerLogic(): ReaderReadAloudCapsuleController {
    return this.host.getReaderReadAloudCapsuleControllerLogic();
  }

  set readerReadAloudCapsuleControllerLogic(next: ReaderReadAloudCapsuleController) {
    this.host.setReaderReadAloudCapsuleControllerLogic(next);
  }

  get readerVolumeKeyPageControllerLogic(): ReaderVolumeKeyPageController {
    return this.host.getReaderVolumeKeyPageControllerLogic();
  }

  set readerVolumeKeyPageControllerLogic(next: ReaderVolumeKeyPageController) {
    this.host.setReaderVolumeKeyPageControllerLogic(next);
  }

  getUIContext(): UIContext {
    return this.host.getUIContext();
  }

  // ===== 簇外页面方法的同名转发（方法体因此不用改） =====

  getChapterIndex(): number {
    return this.host.getChapterIndex();
  }

  handleReaderKeyPage(delta: number, longPress: boolean): void {
    this.host.handleReaderKeyPage(delta, longPress);
  }

  openContentEditor(): void {
    this.host.openContentEditor();
  }

  openReaderImagePreview(uri: string): void {
    this.host.openReaderImagePreview(uri);
  }

  // ===== 以下方法体逐字照抄自 ReaderPage.ets =====

  /**
   * 按键总入口，逐条照抄上游 ReadBookController.kt:2709-2777 的 onKeyDown 分支顺序：
   * 自定义映射 → 音量键（受 volumeKeyPage / volumeKeyPageOnPlay 管）→ PAGE_UP/PAGE_DOWN →
   * SPACE → DPAD 四向 → MEDIA_NEXT/MEDIA_PREVIOUS（换章而非翻页）。
   * 返回是否已消费该键。
   */
  handleReaderKeyDown(code: number, longPress: boolean): boolean {
    const mapped = this.readerVolumeKeyPageControllerLogic.matchPageKey(code);
    if (mapped !== 0) {
      this.handleReaderKeyPage(mapped, longPress);
      return true;
    }
    if (code === KeyCode.KEYCODE_VOLUME_UP) { return this.readerVolumeKeyPageControllerLogic.handleVolumeKeyPage(-1, longPress); }
    if (code === KeyCode.KEYCODE_VOLUME_DOWN) { return this.readerVolumeKeyPageControllerLogic.handleVolumeKeyPage(1, longPress); }
    if (code === KeyCode.KEYCODE_PAGE_UP) {
      this.handleReaderKeyPage(-1, longPress);
      return true;
    }
    if (code === KeyCode.KEYCODE_PAGE_DOWN) {
      this.handleReaderKeyPage(1, longPress);
      return true;
    }
    if (code === KeyCode.KEYCODE_SPACE) {
      this.handleReaderKeyPage(1, longPress);
      return true;
    }
    if (code === KeyCode.KEYCODE_DPAD_UP || code === KeyCode.KEYCODE_DPAD_LEFT) {
      this.handleReaderKeyPage(-1, longPress);
      return true;
    }
    if (code === KeyCode.KEYCODE_DPAD_DOWN || code === KeyCode.KEYCODE_DPAD_RIGHT) {
      this.handleReaderKeyPage(1, longPress);
      return true;
    }
    if (code === KeyCode.KEYCODE_MEDIA_NEXT) {
      this.onTurnChapterBoundary(1);
      return true;
    }
    if (code === KeyCode.KEYCODE_MEDIA_PREVIOUS) {
      this.onTurnChapterBoundary(-1);
      return true;
    }
    return false;
  }

  handleReaderTap(event: ClickEvent): void {
    this.handleReaderTapAt(event.x, event.y);
  }

  /**
   * 点正文里的划线文字 = 打开该条笔记。
   *
   * 上游 `ui/book/read/ReadBookController.kt:591-620 onComposeReaderElementClick`：命中
   * `ReaderElement.Text` 时先看 `markingId != null` → `onMarkingClick(markingId)`；本地等价于
   * 「手指位置落在哪条划线的字符范围里」，用画布的 `positionAt` 拿到字符下标再比区间。
   *
   * 返回 true 表示这次点击已经被笔记消费掉，不再走分区动作。
   */
  handleMarkingTap(x: number, y: number): boolean {
    if (this.markings.length === 0) {
      return false;
    }
    const context = this.getUIContext();
    const xpx = context.vp2px(x);
    const ypx = this.readerCanvasSelectionControllerLogic.canvasContentY(this.readerCanvasSelectionControllerLogic.canvasViewportY(context, y));
    const position = this.readerCanvasRenderer.positionAt(xpx, ypx, this.readerCanvasRenderControllerLogic.buildReaderCanvasStyle());
    if (position < 0) {
      return false;
    }
    const chapterIndex = this.getChapterIndex();
    for (let index = this.markings.length - 1; index >= 0; index--) {
      const marking = this.markings[index];
      if (marking === undefined || !marking.enabled || marking.chapterIndex !== chapterIndex) {
        continue;
      }
      if (marking.chapterPosition <= position && marking.endPosition > position) {
        this.onOpenMarking(marking.id);
        return true;
      }
    }
    return false;
  }

  /**
   * 点击正文里的图片：四档行为照上游 `ReadBookController.kt:674-693 handleComposeImageClick`。
   *
   * - `0`（默认）：单击开大图
   * - `1`：直接开大图
   * - `2`：只把图片动作交给书源处理；本地没有在线书源动作，等价于不响应
   * - `3`：不响应
   * - `4`：双击才开大图（双击窗口 300ms）
   *
   * 返回 true 表示这次点击已经被图片消费掉。
   */
  handleImageTap(x: number, y: number): boolean {
    const way = this.clickImageBehavior;
    if (way === '3') {
      return false;
    }
    const context = this.getUIContext();
    const xpx = context.vp2px(x);
    const ypx = this.readerCanvasSelectionControllerLogic.canvasContentY(this.readerCanvasSelectionControllerLogic.canvasViewportY(context, y));
    const box = this.readerCanvasRenderer.hitTestImageBox(xpx, ypx);
    if (box === undefined || box.item === undefined) {
      return false;
    }
    const uri = box.item.value;
    if (uri.length === 0) {
      return false;
    }
    const now = Date.now();
    const debounced = now - this.imageTapTimestamp < 300;
    this.imageTapTimestamp = now;
    if (way === '2') {
      // 上游只有在「在线 TXT + 有 action」时才执行；本地没有图片动作来源，等同不响应。
      return false;
    }
    if (way === '4') {
      // 双击才执行：第一次点击只记账，第二次落在窗口内才开图。
      if (!debounced) {
        return true;
      }
      this.openReaderImagePreview(uri);
      return true;
    }
    // `0` 与 `1` 都是单击开大图（上游 `1` 无条件开、默认分支忽略 300ms 去抖）。
    this.openReaderImagePreview(uri);
    return true;
  }

  handleReaderTapAt(x: number, y: number): void {
    const now = Date.now();
    if (now - this.lastReaderTapTimestamp < 90) { return; }
    this.lastReaderTapTimestamp = now;
    if (this.readerContentWidth <= 0 || this.viewportHeight <= 0) { return; }
    // 划词菜单展开时，点菜单以外的正文区先关菜单、本次点击不再下发分区动作。
    // 上游 `TextActionSelectionMenu.kt:147-158` 主卡 Popup 带 `dismissOnClickOutside = !showMoreMenu`，
    // 命中外部点击时 Popup 消费该事件并关闭；更多弹层打开时（`:255-268` 的 `dismissOnClickOutside = true`）
    // 外部点击先关内层，主卡保留。拖选区手柄走 PanGesture、不经过这里，因此不会误关。
    if (this.canvasSelectionMenuVisible) {
      if (this.selectionMenuMoreVisible) {
        this.selectionMenuMoreVisible = false;
        return;
      }
      this.readerCanvasSelectionControllerLogic.setCanvasSelectionMenuVisible(false);
      this.readerCanvasSelectionControllerLogic.animateCanvasSelectionMenu(false);
      this.readerCanvasRenderControllerLogic.paintReaderCanvas();
      return;
    }
    // 点划线文字优先于分区动作：命中了就打开那条笔记（上游 markingId 分支排在最前）。
    if (this.handleMarkingTap(x, y)) { return; }
    // 其次看图：命中图片就按 clickImgWay 四档处理（上游 onComposeReaderElementClick 的 Image 分支）。
    if (this.handleImageTap(x, y)) { return; }
    if (this.readerReadAloudCapsuleControllerLogic.handleCapsuleTap(x, y)) { return; }
    const column = Math.max(0, Math.min(2, Math.floor(x / this.readerContentWidth * 3)));
    const row = Math.max(0, Math.min(2, Math.floor(y / this.viewportHeight * 3)));
    this.performReaderTapAction(row * 3 + column);
  }

  performReaderTapAction(index: number): void {
    // 上游没有「正中格特殊优先级」：优先级属于「菜单」这个动作本身
    // （见 showReaderComposeActionMenu 的注释），任何格子配成菜单都走同一套。
    const action = this.clickRegionActions[index] ?? Strings.get('non_action');
    if (action === '无操作') { return; }
    if (action === '菜单') {
      this.showReaderComposeActionMenu();
      return;
    }
    if (action === '下一页') { this.readerPageTurnControllerLogic.turnReaderPage(1); return; }
    if (action === '上一页') { this.readerPageTurnControllerLogic.turnReaderPage(-1); return; }
    if (action === '下一章') { this.readerPageTurnControllerLogic.turnReaderChapter(1); return; }
    if (action === '上一章') { this.readerPageTurnControllerLogic.turnReaderChapter(-1); return; }
    if (action === '添加书签') { this.readerBookmarkControllerLogic.addCurrentPageBookmark(); return; }
    if (action === '编辑内容') {
      this.openContentEditor();
      return;
    }
    if (action === '替换(启用/禁用)') { this.onReplaceEnabledChange(!this.replaceEnabled); return; }
    if (action === '目录') { this.onOpenCatalog(); return; }
    if (action === '全文搜索') { this.onOpenSearchContent(); return; }
    if (action === '同步阅读进度') { this.readerProgressControllerLogic.reportReaderPageProgress(); return; }
    if (action === '朗读上一段') { this.onReadAloudPrevParagraph(); return; }
    if (action === '朗读下一段') { this.onReadAloudNextParagraph(); return; }
    if (action === '朗读暂停/继续') { this.onReadAloudPauseToggle(); return; }
    this.onUnavailableAction(`${action}功能尚未迁移`);
  }

  /**
   * 「菜单」动作的统一实现，逐档照抄上游 `ui/book/read/ReadBookController.kt:626-634`
   * 的 `showComposeActionMenu()`：
   *
   * ```
   * when {
   *     ReadBook.isCurrentBookReadAloud -> ReadBookIntent.ReadAloudAction
   *     isAutoPage                      -> OpenReadMenuRoute(ReadBookMenuRoute.AutoRead)
   *     state.isShowingSearchResult     -> ShowSearchMenu
   *     else                            -> ShowMenu
   * }
   * ```
   *
   * 上游把它挂在 `ReaderTapAction.MENU` 上（`ReaderCanvasSurface.kt:742`
   * `ReaderTapAction.MENU -> onToggleMenu()`，`ReadBookRouteScreen.kt:739`
   * `onToggleMenu = controller::showComposeActionMenu`）——**不是正中格专属**，
   * 任何格子配成「菜单」都走这四档。前三档命中即消费。
   *
   * 末档 ShowMenu 是「显示」而非「翻转」：上游 `ReadBookViewModel.kt:794-797`
   * 直接 `menuState = ReadBookMenuState(visible = true)`。翻转语义只属于
   * `ReadBookIntent.ToggleMenu`（`ReadBookViewModel.kt:783-792`），两者不要混。
   */
  showReaderComposeActionMenu(): void {
    // 第一档：朗读中 → 开朗读界面（上游 ReadAloudAction → openDefaultInterface）。
    if (this.readAloudActive) {
      this.onOpenReadAloudDefaultInterface();
      return;
    }
    // 第二档：自动翻页中 → 开自动翻页面板（让用户能调速/关掉），而不是开主菜单。
    if (this.autoPageActive) {
      this.autoPageSettingsVisible = true;
      return;
    }
    // 第三档：搜索结果显示中 → 让搜索条回来（上游 ShowSearchMenu 置 searchMenuVisible = true）。
    // 本地搜索条被主菜单挤掉的条件是 controlsVisible 为真（见 searchResultOverlayVisible），
    // 所以这里把菜单收起，效果等同上游把搜索条重新顶上来。
    if (this.searchNavItems.length > 0 && this.searchNavIndex >= 0 &&
      this.searchNavIndex < this.searchNavItems.length) {
      if (this.controlsVisible) {
        this.controlsVisible = false;
      }
      return;
    }
    // 末档 ShowMenu：只显示，不翻转。
    this.controlsVisible = true;
  }
}
