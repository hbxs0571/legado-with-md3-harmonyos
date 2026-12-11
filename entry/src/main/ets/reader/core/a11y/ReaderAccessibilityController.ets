/**
 * 无障碍（画布描述/状态/翻页动作）
 *
 * 从 `pages/ReaderPage.ets` 抽出（批12 拆分 ReaderPage，B 方案）。
 *
 * 搬迁纪律：方法体逐字照抄；页面侧的 `this.xxx` 由本类的同名访问器 / 转发方法解析，
 * 因此被搬方法体一行未改。
 */

import { LocalReaderPage } from '../../../pages/LocalReaderPaginator';
import { ReaderBookmarkController } from '../mark/ReaderBookmarkController.ets';
import { ReaderPageTurnController } from '../page/ReaderPageTurnController.ets';
import { appContainer } from '../../../di/AppContainer';
import { canTurnNext, canTurnPrevious } from '../navigation/ReaderPageIdentity';
import { window } from '@kit.ArkUI';

/** ReaderAccessibilityController 所需的宿主能力。页面侧用 struct 直接实现本接口。 */
export interface ReaderAccessibilityHost {
  // ---- 状态（页面 @State / @Prop / 字段的 get/set 桥）----
  getChapterTitle(): string;
  getCurrentPageIndex(): number;
  getLocalReaderPages(): LocalReaderPage[];
  getReaderBookmarkControllerLogic(): ReaderBookmarkController;
  setReaderBookmarkControllerLogic(next: ReaderBookmarkController): void;
  getReaderPageTurnControllerLogic(): ReaderPageTurnController;
  setReaderPageTurnControllerLogic(next: ReaderPageTurnController): void;

  // ---- 页面动作 ----
  getUIContext(): UIContext;
  currentChapterPageCount(): number;
  currentChapterPageIndex(): number;
  getChapterCount(): number;
  getChapterIndex(): number;
}

/** 无障碍（画布描述/状态/翻页动作） 逻辑。构造时接管宿主引用。 */
export class ReaderAccessibilityController {
  private host: ReaderAccessibilityHost;

  constructor(host: ReaderAccessibilityHost) {
    this.host = host;
  }

  // ===== 访问器：把页面侧 get/set 桥成「像字段一样」的成员 =====

  get chapterTitle(): string {
    return this.host.getChapterTitle();
  }

  get currentPageIndex(): number {
    return this.host.getCurrentPageIndex();
  }

  get localReaderPages(): LocalReaderPage[] {
    return this.host.getLocalReaderPages();
  }

  get readerBookmarkControllerLogic(): ReaderBookmarkController {
    return this.host.getReaderBookmarkControllerLogic();
  }

  set readerBookmarkControllerLogic(next: ReaderBookmarkController) {
    this.host.setReaderBookmarkControllerLogic(next);
  }

  get readerPageTurnControllerLogic(): ReaderPageTurnController {
    return this.host.getReaderPageTurnControllerLogic();
  }

  set readerPageTurnControllerLogic(next: ReaderPageTurnController) {
    this.host.setReaderPageTurnControllerLogic(next);
  }

  getUIContext(): UIContext {
    return this.host.getUIContext();
  }

  // ===== 簇外页面方法的同名转发（方法体因此不用改） =====

  currentChapterPageCount(): number {
    return this.host.currentChapterPageCount();
  }

  currentChapterPageIndex(): number {
    return this.host.currentChapterPageIndex();
  }

  getChapterCount(): number {
    return this.host.getChapterCount();
  }

  getChapterIndex(): number {
    return this.host.getChapterIndex();
  }

  // ===== 以下方法体逐字照抄自 ReaderPage.ets =====

  /**
   * 当前页可朗读的正文（上游 `ReaderAccessibilityPolicy.snapshot` 的 `text = current.text`，
   * 即当前页可见内容整段）。图片元素跳过，行间用换行分隔。
   */
  getCurrentPageAccessibilityText(): string {
    const page = this.localReaderPages[this.currentPageIndex];
    if (page === undefined) { return ''; }
    if (page.messageText !== undefined && page.messageText.length > 0) { return page.messageText; }
    const lines: string[] = [];
    for (let index = 0; index < page.lines.length; index++) {
      const line = page.lines[index];
      if (line === undefined) { continue; }
      let text = '';
      for (let itemIndex = 0; itemIndex < line.items.length; itemIndex++) {
        const item = line.items[itemIndex];
        if (item === undefined || item.kind !== 'text') { continue; }
        text += item.value;
      }
      if (text.length > 0) { lines.push(text); }
    }
    return lines.join('\n');
  }

  /**
   * 画布的无障碍描述：正文 + 章节 + 翻页可用性。
   * 上游在 `Box.clearAndSetSemantics` 里一次性给出这几项（`ReaderCanvasSurface.kt:922-980`）：
   * `text`、书签状态、`verticalScrollAxisRange`（能否前后翻）、两个自定义动作（上一页/下一页）、
   * `onClick` 呼菜单。
   *
   * 其中 `verticalScrollAxisRange` 与 `scrollBy` 在 ArkUI 无等价能力：
   * - `accessibilityActionOptions({ scrollStep })`（units.d.ts:3520，@since 23）官方文档明写
   *   「仅对 Slider 组件配置生效，其他组件配置不生效」；
   * - `accessibilityScrollTriggerable` 只是布尔开关，无方向与位移量回调；
   * - `onAccessibilityActionIntercept` 能拦到的只有 ACCESSIBILITY_CLICK（其它只有
   *   UNDEFINED_ACTION），拿不到滚动类动作。
   */
  getCanvasAccessibilityDescription(): string {
    const pageText = this.getCurrentPageAccessibilityText();
    const parts: string[] = [];
    if (pageText.length > 0) { parts.push(pageText); }
    parts.push(`第 ${this.getChapterIndex() + 1} 章 ${this.chapterTitle}`);
    return parts.join('\n');
  }

  /** 无障碍状态描述：书签状态 + 能否前后翻（上游 accessibilityPage 的 stateDescription 与滚动轴范围）。 */
  getCanvasAccessibilityStateDescription(): string {
    const states: string[] = [];
    states.push(this.readerBookmarkControllerLogic.hasBookmarkOnCurrentPage() ? '本页已加书签' : '本页未加书签');
    states.push(`第 ${this.currentChapterPageIndex() + 1} 页，共 ${this.currentChapterPageCount()} 页`);
    return states.join('，');
  }

  /** 无障碍翻页：越界不动（上游 accessibilityPageTurn 的守卫）。 */
  accessibilityTurnPage(forward: boolean): void {
    this.readerPageTurnControllerLogic.turnReaderPage(forward ? 1 : -1);
  }

  /**
   * 上一页是否可达，对齐上游 `ReaderPageNavigator.kt:125-126 canTurnPrevious`：
   * 窗口内有上一页，或还有上一章。
   *
   * 上游窗口是跨章的四页（previous/current/next），所以章首时 `window.previous`
   * 指向上一章末页、仍为真；本地 `localReaderPages` 只装本章页表，不含相邻章，
   * 因此按「章内还有上一页，或章索引大于 0」判定，与上游最终放行条件同构。
   */
  canAccessibilityTurnPrevious(): boolean {
    if (this.getChapterIndex() > 0) { return true; }
    if (this.readerPageTurnControllerLogic.usesCanvasScroll()) { return false; }
    return this.currentChapterPageIndex() > 0;
  }

  /** 下一页是否可达，对齐上游 `ReaderPageNavigator.kt:121-122 canTurnNext`（同上一页口径）。 */
  canAccessibilityTurnNext(): boolean {
    if (this.getChapterIndex() < this.getChapterCount() - 1) { return true; }
    if (this.readerPageTurnControllerLogic.usesCanvasScroll()) { return false; }
    return this.currentChapterPageIndex() < this.currentChapterPageCount() - 1;
  }

  /**
   * 读屏自定义动作表，对齐上游 `ReaderCanvasSurface.kt:955-965` 的 `customActions = buildList {...}`：
   * 只有确实能翻的方向才挂动作。原来本地两枚动作恒挂，读到全书第一页时「上一页」仍在，
   * 读屏用户点了没反应，属上游没有的假控件。
   */
  canvasAccessibilityActions(): AccessibilityCustomAction[] {
    const actions: AccessibilityCustomAction[] = [];
    if (this.canAccessibilityTurnPrevious()) {
      actions.push({ name: '上一页', onAction: () => { this.accessibilityTurnPage(false); } });
    }
    if (this.canAccessibilityTurnNext()) {
      actions.push({ name: '下一页', onAction: () => { this.accessibilityTurnPage(true); } });
    }
    return actions;
  }
}
