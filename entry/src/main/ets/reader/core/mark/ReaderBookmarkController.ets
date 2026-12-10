/**
 * 书签（当前页范围/角标/下拉加书签）
 *
 * 从 `pages/ReaderPage.ets` 抽出（批12 拆分 ReaderPage，B 方案）。
 *
 * 搬迁纪律：方法体逐字照抄；页面侧的 `this.xxx` 由本类的同名访问器 / 转发方法解析，
 * 因此被搬方法体一行未改。
 */

import { Book } from '../../../model/Book';
import { BookRepository } from '../../../data/repository/BookRepository';
import { LocalReaderPage } from '../../../pages/LocalReaderPaginator';
import { LocalSemanticDocument } from '../../../data/model/LocalTextSemantics';
import { LocalTextSemantics } from '../../../data/model/LocalTextSemantics';
import { ReaderBookmark } from '../../../model/ReaderBookmark';
import { appContainer } from '../../../di/AppContainer';
import { chapterPosition } from '../navigation/ReaderPageIdentity';

interface ReaderBookmarkPageRange {
  start: number;
  end: number;
  text: string;
}

/** ReaderBookmarkController 所需的宿主能力。页面侧用 struct 直接实现本接口。 */
export interface ReaderBookmarkHost {
  // ---- 状态（页面 @State / @Prop / 字段的 get/set 桥）----
  getBook(): Book;
  getBookmarkBadgeImage(): string;
  getBookmarkBadgeSize(): number;
  getBookmarkPullArmed(): boolean;
  setBookmarkPullArmed(next: boolean): void;
  getBookmarkPullOffset(): number;
  setBookmarkPullOffset(next: number): void;
  getBookmarks(): ReaderBookmark[];
  getCanvasSelectionStart(): number;
  getCurrentPageIndex(): number;
  getLocalReaderPages(): LocalReaderPage[];
  getLocalSemanticContent(): string;
  getSwipeToAddBookmark(): boolean;
  getViewportHeight(): number;
  getLocalSemanticDocument(): LocalSemanticDocument;
  setLocalSemanticDocument(next: LocalSemanticDocument): void;
  getOnAddBookmark(): (chapterPosition: number, pageText: string) => void;
  setOnAddBookmark(next: (chapterPosition: number, pageText: string) => void): void;
  getOnToggleCurrentPageBookmark(): (start: number, end: number, pageText: string) => void;
  setOnToggleCurrentPageBookmark(next: (start: number, end: number, pageText: string) => void): void;
  getOnUnavailableAction(): (message: string) => void;
  setOnUnavailableAction(next: (message: string) => void): void;

  // ---- 页面动作 ----
  getUIContext(): UIContext;
  effectivePageAnim(): number;
  getChapterIndex(): number;
}

/** 书签（当前页范围/角标/下拉加书签） 逻辑。构造时接管宿主引用。 */
export class ReaderBookmarkController {
  private host: ReaderBookmarkHost;

  constructor(host: ReaderBookmarkHost) {
    this.host = host;
  }

  // ===== 访问器：把页面侧 get/set 桥成「像字段一样」的成员 =====

  get book(): Book {
    return this.host.getBook();
  }

  get bookmarkBadgeImage(): string {
    return this.host.getBookmarkBadgeImage();
  }

  get bookmarkBadgeSize(): number {
    return this.host.getBookmarkBadgeSize();
  }

  get bookmarkPullArmed(): boolean {
    return this.host.getBookmarkPullArmed();
  }

  set bookmarkPullArmed(next: boolean) {
    this.host.setBookmarkPullArmed(next);
  }

  get bookmarkPullOffset(): number {
    return this.host.getBookmarkPullOffset();
  }

  set bookmarkPullOffset(next: number) {
    this.host.setBookmarkPullOffset(next);
  }

  get bookmarks(): ReaderBookmark[] {
    return this.host.getBookmarks();
  }

  get canvasSelectionStart(): number {
    return this.host.getCanvasSelectionStart();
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

  get swipeToAddBookmark(): boolean {
    return this.host.getSwipeToAddBookmark();
  }

  get viewportHeight(): number {
    return this.host.getViewportHeight();
  }

  get localSemanticDocument(): LocalSemanticDocument {
    return this.host.getLocalSemanticDocument();
  }

  set localSemanticDocument(next: LocalSemanticDocument) {
    this.host.setLocalSemanticDocument(next);
  }

  get onAddBookmark(): (chapterPosition: number, pageText: string) => void {
    return this.host.getOnAddBookmark();
  }

  set onAddBookmark(next: (chapterPosition: number, pageText: string) => void) {
    this.host.setOnAddBookmark(next);
  }

  get onToggleCurrentPageBookmark(): (start: number, end: number, pageText: string) => void {
    return this.host.getOnToggleCurrentPageBookmark();
  }

  set onToggleCurrentPageBookmark(next: (start: number, end: number, pageText: string) => void) {
    this.host.setOnToggleCurrentPageBookmark(next);
  }

  get onUnavailableAction(): (message: string) => void {
    return this.host.getOnUnavailableAction();
  }

  set onUnavailableAction(next: (message: string) => void) {
    this.host.setOnUnavailableAction(next);
  }

  getUIContext(): UIContext {
    return this.host.getUIContext();
  }

  // ===== 簇外页面方法的同名转发（方法体因此不用改） =====

  effectivePageAnim(): number {
    return this.host.effectivePageAnim();
  }

  getChapterIndex(): number {
    return this.host.getChapterIndex();
  }

  // ===== 以下方法体逐字照抄自 ReaderPage.ets =====

  getCurrentPageBookmarkRange(): ReaderBookmarkPageRange | undefined {
    const page = this.localReaderPages[this.currentPageIndex];
    if (page === undefined || page.titleOnly) { return undefined; }
    const renderStart = Math.max(0, Math.min(this.localSemanticContent.length, page.startPosition));
    const renderEnd = Math.max(renderStart, Math.min(this.localSemanticContent.length, page.endPosition));
    if (renderEnd <= renderStart) { return undefined; }
    const start = LocalTextSemantics.toSourcePosition(this.localSemanticDocument, renderStart);
    const end = LocalTextSemantics.toSourcePosition(this.localSemanticDocument, renderEnd);
    if (end <= start) { return undefined; }
    return { start: start, end: end, text: this.localSemanticContent.substring(renderStart, renderEnd).trim() };
  }

  /**
   * 当前页是否已有书签，用于决定右上角角标是否显示。
   * 与 `hasBookmarkOnCurrentPage()` 复用同一页码区间判断，但额外要求本书匹配。
   */
  shouldShowBookmarkBadge(): boolean {
    if (this.bookmarkBadgeSize <= 0) { return false; }
    // 上游只在分页模式显示角标（滚动模式没有固定页面边界）。
    if (this.effectivePageAnim() === 3) { return false; }
    return this.hasBookmarkOnCurrentPage();
  }

  /**
   * 把设置里存的沙箱绝对路径转成 `Image()` 能读的 `file://` URI。
   * `Image()` 不接受裸沙箱路径，直接传会渲染成空白；设置里存的是路径本身，
   * 与 `BookGroupRepository`/`BookRepository` 存封面图的约定一致，前缀在渲染时补。
   */
  badgeImageSource(): string {
    const path = this.bookmarkBadgeImage;
    return path.startsWith('file://') ? path : `file://${path}`;
  }

  hasBookmarkOnCurrentPage(): boolean {
    const pageRange = this.getCurrentPageBookmarkRange();
    if (pageRange === undefined) { return false; }
    const chapterIndex = this.getChapterIndex();
    for (let index = 0; index < this.bookmarks.length; index++) {
      const bookmark = this.bookmarks[index];
      if (bookmark !== undefined && bookmark.bookId === this.book.id &&
        bookmark.chapterIndex === chapterIndex && bookmark.chapterPosition >= pageRange.start &&
        bookmark.chapterPosition < pageRange.end) { return true; }
    }
    return false;
  }

  /**
   * 下拉书签的候选判定与位移折算（上游 `PullBookmarkGesture.drag`，`PullBookmarkGesture.kt:52-79`）。
   *
   * 四个条件缺一不可：开关打开、分页模式、无选区、纵向主导且向下。
   * 选区排除在上游是 `bookmarkEnabled = swipeToAddBookmark && textSelection == null`
   * （`ReaderCanvasSurface.kt:996`），不是 `drag()` 的 `selectionActive` 参数——那个参数在
   * `pullBookmark()`（`:1875`）里硬编码传 `false`，所以本地同样不引入它。
   *
   * 位移上限是页高的 0.6 倍（`MAX_PAGE_OFFSET_RATIO`），触发阈值 80vp
   * （`ACTIVATION_DISTANCE_DP`，按 density 折算，本地 vp 已经是密度无关单位）。
   */
  updateBookmarkPull(event: GestureEvent): void {
    if (!this.swipeToAddBookmark || this.effectivePageAnim() === 3 ||
      this.canvasSelectionStart >= 0 ||
      event.offsetY <= 0 || event.offsetY <= Math.abs(event.offsetX) * 1.5) {
      this.bookmarkPullOffset = 0;
      this.bookmarkPullArmed = false;
      return;
    }
    this.bookmarkPullOffset = Math.min(event.offsetY, Math.max(0, this.viewportHeight * 0.6));
    this.bookmarkPullArmed = event.offsetY >= 80;
  }

  /**
   * 松手：先按最终位移再算一次候选，命中就切书签，然后把位移用 180ms 回弹归零。
   *
   * 上游 `ReaderCanvasSurface.kt:1390-1414` 分三步：
   * ① 用 `pointerPosition - down.position` 重新算一次 `pullBookmark`（不是最后一个 MOVE 样本）；
   * ② `shouldToggleOnRelease(bookmarkDrag, releasePull)` = 拖过 + 仍是候选 + 已过阈值；
   * ③ 无论切没切，都起 `Animatable(bookmarkOffset).animateTo(0f, tween(180))` 把页面拉回去。
   * 本地原先直接 `bookmarkPullOffset = 0` 是瞬跳，缺了第③步的回弹手感。
   */
  finishBookmarkPull(event: GestureEvent): void {
    this.updateBookmarkPull(event);
    const shouldToggle = this.bookmarkPullArmed;
    const pageRange = shouldToggle ? this.getCurrentPageBookmarkRange() : undefined;
    this.bookmarkPullArmed = false;
    if (pageRange !== undefined) {
      this.onToggleCurrentPageBookmark(pageRange.start, pageRange.end, pageRange.text);
    }
    // 回弹时长与缓动对齐 `PullBookmarkDefaults.RETURN_DURATION_MILLIS = 180` +
    // Compose `tween()` 的默认缓动 FastOutSlowInEasing。
    this.getUIContext().animateTo({ duration: 180, curve: Curve.FastOutSlowIn }, () => {
      this.bookmarkPullOffset = 0;
    });
  }

  addCurrentPageBookmark(): void {
    const page = this.localReaderPages[this.currentPageIndex];
    if (page === undefined) {
      this.onUnavailableAction('当前页尚未完成分页，暂时无法添加书签');
      return;
    }
    const start = Math.max(0, Math.min(this.localSemanticContent.length, page.startPosition));
    const end = Math.max(start, Math.min(this.localSemanticContent.length, page.endPosition));
    this.onAddBookmark(start, this.localSemanticContent.substring(start, end).trim());
  }
}
