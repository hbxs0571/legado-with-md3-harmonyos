/**
 * 划词菜单（条目解析/折叠/宽度测量/动作分发）
 *
 * 从 `pages/ReaderPage.ets` 抽出（批12 拆分 ReaderPage，B 方案）。
 *
 * 搬迁纪律：方法体逐字照抄；页面侧的 `this.xxx` 由本类的同名访问器 / 转发方法解析，
 * 因此被搬方法体一行未改。
 */

import { BgmSceneStore } from '../../cast/BgmSceneStore';
import { LABEL_MEDIUM } from '../../../components/typography/TypographyTokens';
import { READER_SELECTION_MENU_SUPPORTED, ReaderSelectionMenuItem, parseReaderSelectionMenuConfig } from '../../../data/model/ReaderSelectionMenu';
import { ReaderAiTextController } from '../ai/ReaderAiTextController';
import { ReaderCanvasRenderController } from '../canvas/ReaderCanvasRenderController.ets';
import { ReaderCanvasSelectionController } from '../canvas/ReaderCanvasSelectionController.ets';
import { ReaderContentEditSheet } from '../../../components/ReaderContentEditSheet';
import { ReaderQuickMarkController } from '../mark/ReaderQuickMarkController.ets';
import { ReaderSelectionActionController } from './ReaderSelectionActionController.ets';
import { Strings } from '../../../lib/Strings';
import { selectionBodyStart, selectionIncludesTitle } from './ReaderSelection';

/** ReaderSelectionMenuController 所需的宿主能力。页面侧用 struct 直接实现本接口。 */
export interface ReaderSelectionMenuHost {
  // ---- 状态（页面 @State / @Prop / 字段的 get/set 桥）----
  getExpandTextMenu(): boolean;
  getReaderContentWidth(): number;
  getShowSelectMenuIcon(): boolean;
  getTextSelectMenuConfig(): string;
  getAiTextLogic(): ReaderAiTextController;
  setAiTextLogic(next: ReaderAiTextController): void;
  getOnOpenReplaceRulesWithPattern(): (pattern: string) => void;
  setOnOpenReplaceRulesWithPattern(next: (pattern: string) => void): void;
  getOnOpenSearchContent(): (initialQuery?: string) => void;
  setOnOpenSearchContent(next: (initialQuery?: string) => void): void;
  getReaderCanvasRenderControllerLogic(): ReaderCanvasRenderController;
  setReaderCanvasRenderControllerLogic(next: ReaderCanvasRenderController): void;
  getReaderCanvasSelectionControllerLogic(): ReaderCanvasSelectionController;
  setReaderCanvasSelectionControllerLogic(next: ReaderCanvasSelectionController): void;

  // ---- 页面动作 ----
  getUIContext(): UIContext;
  readonly readerQuickMarkControllerLogic: ReaderQuickMarkController;
  readonly readerSelectionActionControllerLogic: ReaderSelectionActionController;
  openBgmSceneAtSelection(before: boolean): void;
  openContentEditor(): void;
  openDictSheet(): void;
}

/** 划词菜单（条目解析/折叠/宽度测量/动作分发） 逻辑。构造时接管宿主引用。 */
export class ReaderSelectionMenuController {
  private host: ReaderSelectionMenuHost;

  constructor(host: ReaderSelectionMenuHost) {
    this.host = host;
  }

  // ===== 访问器：把页面侧 get/set 桥成「像字段一样」的成员 =====

  get expandTextMenu(): boolean {
    return this.host.getExpandTextMenu();
  }

  get readerContentWidth(): number {
    return this.host.getReaderContentWidth();
  }

  get showSelectMenuIcon(): boolean {
    return this.host.getShowSelectMenuIcon();
  }

  get textSelectMenuConfig(): string {
    return this.host.getTextSelectMenuConfig();
  }

  get aiTextLogic(): ReaderAiTextController {
    return this.host.getAiTextLogic();
  }

  set aiTextLogic(next: ReaderAiTextController) {
    this.host.setAiTextLogic(next);
  }

  get onOpenReplaceRulesWithPattern(): (pattern: string) => void {
    return this.host.getOnOpenReplaceRulesWithPattern();
  }

  set onOpenReplaceRulesWithPattern(next: (pattern: string) => void) {
    this.host.setOnOpenReplaceRulesWithPattern(next);
  }

  get onOpenSearchContent(): (initialQuery?: string) => void {
    return this.host.getOnOpenSearchContent();
  }

  set onOpenSearchContent(next: (initialQuery?: string) => void) {
    this.host.setOnOpenSearchContent(next);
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

  getUIContext(): UIContext {
    return this.host.getUIContext();
  }

  get readerQuickMarkControllerLogic(): ReaderQuickMarkController {
    return this.host.readerQuickMarkControllerLogic;
  }

  get readerSelectionActionControllerLogic(): ReaderSelectionActionController {
    return this.host.readerSelectionActionControllerLogic;
  }

  // ===== 簇外页面方法的同名转发（方法体因此不用改） =====

  openBgmSceneAtSelection(before: boolean): void {
    this.host.openBgmSceneAtSelection(before);
  }

  openContentEditor(): void {
    this.host.openContentEditor();
  }

  openDictSheet(): void {
    this.host.openDictSheet();
  }

  // ===== 以下方法体逐字照抄自 ReaderPage.ets =====

  /**
   * 折叠态快捷条条目区的宽度上限。
   *
   * 对齐上游 `QuickMenuView`（TextActionSelectionMenu.kt:354-410）的布局：
   * 卡片按内容撑开，右端固定是「1dp 分隔线 + 三点钮」，条目区拿剩下的宽度并在内部横向滚动。
   * 三点钮宽 = 左 12 + 右 16 padding + 16dp 图标 = 44vp，加 1vp 分隔线共 45vp。
   * 卡片上限取 `readerContentWidth - 16`（左右各 8vp 余量，见折叠态 constraintSize 处注释）。
   */
  readerSelectionQuickItemsMaxWidth(): number {
    const cardMax = Math.max(200, this.readerContentWidth - 16);
    return Math.max(120, cardMax - 45);
  }

  /**
   * 当前该出现在菜单里的条目。
   * 上游读配置的顺序与「配置里没提到的条目追加到末尾」都交给 `parseReaderSelectionMenuConfig`；
   * 这里再按 `showState` 与本地能力过滤。
   */
  resolveSelectionMenuItems(): ReaderSelectionMenuItem[] {
    const items = parseReaderSelectionMenuConfig(this.textSelectMenuConfig);
    const visible: ReaderSelectionMenuItem[] = [];
    const collapsed: ReaderSelectionMenuItem[] = [];
    for (let index = 0; index < items.length; index++) {
      const item = items[index];
      if (item === undefined || item.group === 2) { continue; }
      if (!READER_SELECTION_MENU_SUPPORTED.includes(item.id)) { continue; }
      if (item.group === 1) {
        collapsed.push(item);
      } else {
        visible.push(item);
      }
    }
    // expandTextMenu 为真时折叠项与一级同排（上游 activeMultiItems = showState 0 或 1）；
    // 为假时折叠项只出现在「更多」二级弹层里，主卡始终只放一级项。
    if (this.expandTextMenu) {
      return visible.concat(collapsed);
    }
    return visible;
  }

  /** 折叠项（只给「更多」二级弹层用）。 */
  collapsedSelectionMenuItems(): ReaderSelectionMenuItem[] {
    const items = parseReaderSelectionMenuConfig(this.textSelectMenuConfig);
    const collapsed: ReaderSelectionMenuItem[] = [];
    for (let index = 0; index < items.length; index++) {
      const item = items[index];
      if (item === undefined || item.group !== 1) { continue; }
      if (!READER_SELECTION_MENU_SUPPORTED.includes(item.id)) { continue; }
      collapsed.push(item);
    }
    return collapsed;
  }

  /** 未展开时是否还有折叠项被收起来（决定要不要提示「更多」，本地不做弹层）。 */
  hasCollapsedSelectionMenuItem(): boolean {
    if (this.expandTextMenu) { return false; }
    const items = parseReaderSelectionMenuConfig(this.textSelectMenuConfig);
    for (let index = 0; index < items.length; index++) {
      const item = items[index];
      if (item === undefined || item.group !== 1) { continue; }
      if (READER_SELECTION_MENU_SUPPORTED.includes(item.id)) { return true; }
    }
    return false;
  }

  /**
   * 「更多」二级弹层的卡片宽度，对齐上游 `.width(IntrinsicSize.Max)`（TAS:480）——
   * 宽度等于最宽子项的自然宽度，同时夹进正文区（上游靠父容器约束实现这一半）。
   *
   * 为什么不能直接用 `LayoutPolicy.wrapContent`：见卡片处注释，子项全是相对宽度时会塌成 0。
   * 这里按每行的真实构成量算：
   * - 折叠项行：padding 16 + [图标 20 + 间距 12] + 文字 + padding 16
   * - 「编辑菜单项」行：同上（图标恒 20、间距恒 12）
   * - 返回箭头行：padding 16 + 图标 20 + padding 16
   * 取三者的最大值；字号用 LABEL_MEDIUM（折叠项与编辑菜单项都是这个），
   * 图标与间距按实际渲染值。
   */
  readerSelectionMoreMenuWidth(): number {
    const horizontalPadding = 32;   // 左右各 16
    const iconWidth = this.showSelectMenuIcon ? 32 : 0;  // 图标 20 + 间距 12
    let widest = horizontalPadding + 20;  // 返回箭头行：20 图标
    const items = this.collapsedSelectionMenuItems();
    for (let index = 0; index < items.length; index++) {
      const item = items[index];
      if (item === undefined) { continue; }
      widest = Math.max(widest, horizontalPadding + iconWidth + this.measureMenuLabelWidth(item.title));
    }
    // 「编辑菜单项」行恒有 20 图标 + 12 间距。
    widest = Math.max(widest, horizontalPadding + 32 + this.measureMenuLabelWidth(Strings.get('edit_menu_items')));
    // 夹进正文区，并留出上游 menuShadowPadding 的余量。
    return Math.min(widest, Math.max(160, this.readerContentWidth - 32));
  }

  /** 量一行菜单文字的自然宽度（vp），字体与渲染处一致：LABEL_MEDIUM、默认字重。 */
  measureMenuLabelWidth(text: string): number {
    if (text.length === 0) { return 0; }
    try {
      const metrics = this.getUIContext().getMeasureUtils().measureTextSize({
        textContent: text,
        fontSize: LABEL_MEDIUM
      });
      const rawWidth = metrics.width ?? 0;
      let widthPx = 0;
      if (typeof rawWidth === 'number') {
        widthPx = rawWidth;
      } else if (typeof rawWidth === 'string') {
        widthPx = Number.parseFloat(rawWidth);
      }
      const widthVp = this.getUIContext().px2vp(Number.isFinite(widthPx) ? widthPx : 0);
      return Number.isFinite(widthVp) && widthVp > 0 ? widthVp : text.length * LABEL_MEDIUM;
    } catch (error) {
      // 测量失败时按字号估算，保证卡片不塌成 0 宽。
      console.warn('[ReaderPage] measureMenuLabelWidth 失败，按字号估算');
      return text.length * LABEL_MEDIUM;
    }
  }

  /** 划词菜单条目的动作分发；白名单 READER_SELECTION_MENU_SUPPORTED 里的每一项在这里都有真分支。 */
  runSelectionMenuAction(id: string): void {
    // 老路径的 bindSelectionMenu 会在点中条目后自动收起菜单，画布上得自己收：
    // 只藏菜单、保留选区色块，与 ArkUI 点完菜单仍保持选中的行为一致。
    this.readerCanvasSelectionControllerLogic.setCanvasSelectionMenuVisible(false);
    this.readerCanvasSelectionControllerLogic.animateCanvasSelectionMenu(false);
    this.readerCanvasRenderControllerLogic.paintReaderCanvas();
    if (id === 'menu_copy') { this.readerSelectionActionControllerLogic.copyCurrentSelection(); return; }
    if (id === 'menu_bookmark') { this.readerSelectionActionControllerLogic.bookmarkCurrentSelection(); return; }
    if (id === 'menu_mark') { this.readerQuickMarkControllerLogic.openQuickMarkPanel(); return; }
    // 批4（r358）：五项接真，每一项都有独立真处理函数。
    if (id === 'menu_share_str') { this.readerSelectionActionControllerLogic.shareSelection(); return; }
    if (id === 'menu_browser') { this.readerSelectionActionControllerLogic.openSelectionInBrowser(); return; }
    if (id === 'menu_aloud') { this.readerSelectionActionControllerLogic.readAloudFromSelection(); return; }
    if (id === 'menu_replace') { this.onOpenReplaceRulesWithPattern(this.readerSelectionActionControllerLogic.selectedText()); return; }
    if (id === 'menu_search_content') { this.onOpenSearchContent(this.readerSelectionActionControllerLogic.selectedText()); return; }
    // 上游 `ReadBookController.kt:2054 menu_edit -> OpenContentEdit`：正文编辑入口。
    if (id === 'menu_edit') { this.openContentEditor(); return; }
    // 上游 `ReadBookController.kt:2056-2068`：menu_ai_clean / menu_ai_rewrite。
    if (id === 'menu_ai_clean') { this.aiTextLogic.openAiTextClean(); return; }

    if (id === 'menu_ai_rewrite') { this.aiTextLogic.openAiTextRewrite(); return; }
    // 上游 `ReadBookController.kt:2060 menu_dict -> TextActionDict`：按选中文字查字典。
    if (id === 'menu_dict') { this.openDictSheet(); return; }
    // 上游 `ReadBookController.kt:2106-2110`：menu_insert_bgm_before / menu_insert_bgm_after。
    if (id === 'menu_insert_bgm_before') { this.openBgmSceneAtSelection(true); return; }
    if (id === 'menu_insert_bgm_after') { this.openBgmSceneAtSelection(false); return; }
  }
}
