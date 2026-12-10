/**
 * 进度恢复（保存/恢复/上报/跳章）
 *
 * 从 `pages/ReaderPage.ets` 抽出（批12 拆分 ReaderPage，B 方案）。
 *
 * 搬迁纪律：方法体逐字照抄；页面侧的 `this.xxx` 由本类的同名访问器 / 转发方法解析，
 * 因此被搬方法体一行未改。
 */

import { Book } from '../../../model/Book';
import { LocalReaderPage } from '../../../pages/LocalReaderPaginator';
import { LocalSemanticDocument } from '../../../data/model/LocalTextSemantics';
import { LocalTextSemantics } from '../../../data/model/LocalTextSemantics';
import { ReaderCanvasRenderController } from '../canvas/ReaderCanvasRenderController.ets';
import { ReaderCanvasSelectionController } from '../canvas/ReaderCanvasSelectionController.ets';
import { ReaderChapterPagePosition } from '../navigation/ReaderPageIdentity';
import { ReaderScrollPolicy } from '../../ReaderCanvasSurface';
import { ReaderVolumeKeyPageController } from './ReaderVolumeKeyPageController.ets';
import { appContainer } from '../../../di/AppContainer';
import { chapterPosition, locateChapterPage } from '../navigation/ReaderPageIdentity';

/**
 * 页面 struct 上被本簇方法引用的静态常量镜像（改名 ReaderPageStatics，
 * 避免与页面同名 struct 在类型空间冲突）。
 * struct 搬不走，但这些值是布局/标识常量，镜像后方法体只需把前缀换成本类名。
 */
class ReaderPageStatics {
  static readonly SCROLL_PROGRESS_THROTTLE_MS: number = 250;
}

/** ReaderProgressController 所需的宿主能力。页面侧用 struct 直接实现本接口。 */
export interface ReaderProgressHost {
  // ---- 状态（页面 @State / @Prop / 字段的 get/set 桥）----
  getBook(): Book;
  getContent(): string;
  getCurrentPageIndex(): number;
  setCurrentPageIndex(next: number): void;
  getLastReportedProgress(): number;
  setLastReportedProgress(next: number): void;
  getLocalReaderPages(): LocalReaderPage[];
  getLocalSemanticContent(): string;
  getReaderProgress(): number;
  setReaderProgress(next: number): void;
  getRestoredProgressPosition(): boolean;
  setRestoredProgressPosition(next: boolean): void;
  getScrollOffset(): number;
  setScrollOffset(next: number): void;
  getStartPositionPending(): boolean;
  getLocalSemanticDocument(): LocalSemanticDocument;
  setLocalSemanticDocument(next: LocalSemanticDocument): void;
  getOnProgressChange(): (bookId: string, chapterIndex: number, progress: number,
    chapterPosition: number, androidCoordinate: boolean) => void;
  setOnProgressChange(next: (bookId: string, chapterIndex: number, progress: number,
    chapterPosition: number, androidCoordinate: boolean) => void): void;
  getReaderCanvasRenderControllerLogic(): ReaderCanvasRenderController;
  setReaderCanvasRenderControllerLogic(next: ReaderCanvasRenderController): void;
  getReaderCanvasSelectionControllerLogic(): ReaderCanvasSelectionController;
  setReaderCanvasSelectionControllerLogic(next: ReaderCanvasSelectionController): void;
  getScrollDrivenHandoffChapter(): number;
  setScrollDrivenHandoffChapter(next: number): void;
  getScrollProgressTimer(): number;
  setScrollProgressTimer(next: number): void;

  // ---- 页面动作 ----
  getUIContext(): UIContext;
  readonly readerVolumeKeyPageControllerLogic: ReaderVolumeKeyPageController;
  currentChapterPosition(): ReaderChapterPagePosition | undefined;
  getChapterIndex(): number;
  notifyManualNavigation(): void;
  readerScrollAbsoluteOffset(): number;
  readerScrollTotalHeight(): number;
  seekReaderScrollAbsolute(target: number): void;
  syncProgressIndexFromPosition(): void;
  usesCanvasScroll(): boolean;
  usesLocalPagination(): boolean;
}

/** 进度恢复（保存/恢复/上报/跳章） 逻辑。构造时接管宿主引用。 */
export class ReaderProgressController {
  private host: ReaderProgressHost;

  private pendingScrollProgress: number = 0;

  constructor(host: ReaderProgressHost) {
    this.host = host;
  }

  // ===== 访问器：把页面侧 get/set 桥成「像字段一样」的成员 =====

  get book(): Book {
    return this.host.getBook();
  }

  get content(): string {
    return this.host.getContent();
  }

  get currentPageIndex(): number {
    return this.host.getCurrentPageIndex();
  }

  set currentPageIndex(next: number) {
    this.host.setCurrentPageIndex(next);
  }

  get lastReportedProgress(): number {
    return this.host.getLastReportedProgress();
  }

  set lastReportedProgress(next: number) {
    this.host.setLastReportedProgress(next);
  }

  get localReaderPages(): LocalReaderPage[] {
    return this.host.getLocalReaderPages();
  }

  get localSemanticContent(): string {
    return this.host.getLocalSemanticContent();
  }

  get readerProgress(): number {
    return this.host.getReaderProgress();
  }

  set readerProgress(next: number) {
    this.host.setReaderProgress(next);
  }

  get restoredProgressPosition(): boolean {
    return this.host.getRestoredProgressPosition();
  }

  set restoredProgressPosition(next: boolean) {
    this.host.setRestoredProgressPosition(next);
  }

  get scrollOffset(): number {
    return this.host.getScrollOffset();
  }

  set scrollOffset(next: number) {
    this.host.setScrollOffset(next);
  }

  get startPositionPending(): boolean {
    return this.host.getStartPositionPending();
  }

  get localSemanticDocument(): LocalSemanticDocument {
    return this.host.getLocalSemanticDocument();
  }

  set localSemanticDocument(next: LocalSemanticDocument) {
    this.host.setLocalSemanticDocument(next);
  }

  get onProgressChange(): (bookId: string, chapterIndex: number, progress: number,
    chapterPosition: number, androidCoordinate: boolean) => void {
    return this.host.getOnProgressChange();
  }

  set onProgressChange(next: (bookId: string, chapterIndex: number, progress: number,
    chapterPosition: number, androidCoordinate: boolean) => void) {
    this.host.setOnProgressChange(next);
  }

  get readerCanvasRenderControllerLogic(): ReaderCanvasRenderController {
    return this.host.getReaderCanvasRenderControllerLogic();
  }

  set readerCanvasRenderControllerLogic(next: ReaderCanvasRenderController) {
    this.host.setReaderCanvasRenderControllerLogic(next);
  }

  get readerCanvasSelectionControllerLogic(): ReaderCanvasSelectionController {
    return this.host.getReaderCanvasSelectionControllerLogic();
  }

  set readerCanvasSelectionControllerLogic(next: ReaderCanvasSelectionController) {
    this.host.setReaderCanvasSelectionControllerLogic(next);
  }

  get scrollDrivenHandoffChapter(): number {
    return this.host.getScrollDrivenHandoffChapter();
  }

  set scrollDrivenHandoffChapter(next: number) {
    this.host.setScrollDrivenHandoffChapter(next);
  }

  get scrollProgressTimer(): number {
    return this.host.getScrollProgressTimer();
  }

  set scrollProgressTimer(next: number) {
    this.host.setScrollProgressTimer(next);
  }

  getUIContext(): UIContext {
    return this.host.getUIContext();
  }

  get readerVolumeKeyPageControllerLogic(): ReaderVolumeKeyPageController {
    return this.host.readerVolumeKeyPageControllerLogic;
  }

  // ===== 簇外页面方法的同名转发（方法体因此不用改） =====

  currentChapterPosition(): ReaderChapterPagePosition | undefined {
    return this.host.currentChapterPosition();
  }

  getChapterIndex(): number {
    return this.host.getChapterIndex();
  }

  notifyManualNavigation(): void {
    this.host.notifyManualNavigation();
  }

  readerScrollAbsoluteOffset(): number {
    return this.host.readerScrollAbsoluteOffset();
  }

  readerScrollTotalHeight(): number {
    return this.host.readerScrollTotalHeight();
  }

  seekReaderScrollAbsolute(target: number): void {
    this.host.seekReaderScrollAbsolute(target);
  }

  syncProgressIndexFromPosition(): void {
    this.host.syncProgressIndexFromPosition();
  }

  usesCanvasScroll(): boolean {
    return this.host.usesCanvasScroll();
  }

  usesLocalPagination(): boolean {
    return this.host.usesLocalPagination();
  }

  // ===== 以下方法体逐字照抄自 ReaderPage.ets =====

  /**
   * 滚动模式下的进度刷新。上游 `ReadBookViewModel.kt:2506-2518` 把滚动热路径的进度发布
   * 延迟 250ms 再做（`composeProgressJob` + `delay(250L)`），拖拽期不逐帧刷新底栏，
   * 否则进度条数字跟着手指抖。这里同口径：连续调用只保留最后一次，250ms 后才真正落到
   * `sliderProgressIndex` 与进度回调上。
   */
  updateProgress(): void {
    if (this.usesLocalPagination()) { return; }
    if (this.startPositionPending) { return; }
    const totalScrollHeight = this.readerScrollTotalHeight();
    if (totalScrollHeight <= 0) {
      return;
    }
    const progress = Math.max(0, Math.min(100,
      Math.round(this.readerScrollAbsoluteOffset() / totalScrollHeight * 100)));
    this.readerProgress = progress;
    if (!this.usesCanvasScroll()) {
      this.applyScrollProgress(progress);
      return;
    }
    this.pendingScrollProgress = progress;
    if (this.scrollProgressTimer >= 0) {
      clearTimeout(this.scrollProgressTimer);
    }
    this.scrollProgressTimer = setTimeout(() => {
      this.scrollProgressTimer = -1;
      this.applyScrollProgress(this.pendingScrollProgress);
    }, ReaderPageStatics.SCROLL_PROGRESS_THROTTLE_MS);
  }

  /** 把节流后的进度落到滑块与进度回调上。 */
  applyScrollProgress(progress: number): void {
    this.syncProgressIndexFromPosition();
    if (progress !== this.lastReportedProgress) {
      this.lastReportedProgress = progress;
      this.emitReaderProgress(progress, Math.round(this.content.length * progress / 100), false);
    }
  }

  restoreProgressPosition(): void {
    if (this.usesLocalPagination()) { return; }
    if (this.startPositionPending) { return; }
    if (this.restoredProgressPosition) {
      return;
    }
    // 页层批次 4：滚动驱动换章进行中不走绝对位移还原。
    // 这里还有一套位置（页表下标 + 页内偏移）是用户眼睛正看着的，
    // 用宿主的整章百分比覆盖它就是一次回跳。
    if (this.usesCanvasScroll() && this.scrollDrivenHandoffChapter >= 0) {
      return;
    }
    const totalScrollHeight = this.readerScrollTotalHeight();
    if (totalScrollHeight <= 0) {
      return;
    }
    this.restoredProgressPosition = true;
    const chapterProgress = this.book.chapterProgress ?? 0;
    this.seekReaderScrollAbsolute(totalScrollHeight * chapterProgress / 100);
    this.readerProgress = chapterProgress;
    this.lastReportedProgress = chapterProgress;
    this.syncProgressIndexFromPosition();
    this.readerCanvasRenderControllerLogic.paintReaderCanvas();
  }

  /**
   * 页码档：把滑块值（章内页号）换算成窗口页表下标并跳过去。
   * 上游 ReadBookController.publishDirectReaderWindow 每换页刷新、ViewModel 节流落库。
   * currentChapterPosition() 为 undefined（页表未就绪）时直接 return，不加兜底。
   */
  seekToChapterPage(chapterPageIndex: number): void {
    const position = this.currentChapterPosition();
    if (position === undefined) { return; }
    const target = locateChapterPage(this.localReaderPages, position.chapterIndex, chapterPageIndex);
    if (target < 0) { return; }
    if (this.scrollProgressTimer >= 0) {
      clearTimeout(this.scrollProgressTimer);
      this.scrollProgressTimer = -1;
    }
    this.currentPageIndex = target;
    this.scrollOffset = 0;
    this.readerCanvasSelectionControllerLogic.resetCanvasSelectionState();
    this.readerCanvasRenderControllerLogic.paintReaderCanvas();
    this.reportReaderPageProgress();
    this.notifyManualNavigation();
  }

  reportReaderPageProgress(): void {
    const page = this.localReaderPages[this.currentPageIndex];
    if (page === undefined) { return; }
    this.readerVolumeKeyPageControllerLogic.resolveStartPosition();
    this.syncProgressIndexFromPosition();
    const renderPosition = Math.max(0, Math.min(this.localSemanticContent.length, page.startPosition));
    const position = LocalTextSemantics.toSourcePosition(this.localSemanticDocument, renderPosition);
    const progress = this.localSemanticDocument.sourceLength > 0
      ? position / this.localSemanticDocument.sourceLength * 100 : 0;
    this.readerProgress = progress;
    this.lastReportedProgress = Math.round(progress);
    this.emitReaderProgress(progress, position, true);
  }

  emitReaderProgress(progress: number, chapterPosition: number, androidCoordinate: boolean): void {
    // 滚动模式跨章后，可见页可能已经落在邻章（手指滚过去的），而 `book.chapterIndex`
    // 要等换章请求往返才更新。进度几何（`readerScrollContentHeight` /
    // `readerScrollAbsoluteOffset`）一律按**当前页所属章**算，这里报的章号必须同口径，
    // 否则宿主会把「下一章的百分比」记到上一章上。
    // 宿主那侧有章号闸门（`acceptReaderProgress` 发现章号不符就丢弃），
    // 短暂的不一致只会丢一帧进度，不会写坏数据。
    const pageChapter = this.usesCanvasScroll()
      ? (this.currentChapterPosition()?.chapterIndex ?? this.getChapterIndex())
      : this.getChapterIndex();
    this.onProgressChange(this.book.id, pageChapter, progress, chapterPosition, androidCoordinate);
  }
}
