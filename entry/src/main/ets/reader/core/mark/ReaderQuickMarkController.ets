/**
 * 快速标记（面板/取色/应用/删除）
 *
 * 从 `pages/ReaderPage.ets` 抽出（批12 拆分 ReaderPage，B 方案）。
 *
 * 搬迁纪律：方法体逐字照抄；页面侧的 `this.xxx` 由本类的同名访问器 / 转发方法解析，
 * 因此被搬方法体一行未改。
 */

import { Book } from '../../../model/Book';
import { ReaderCanvasSelectionController } from '../canvas/ReaderCanvasSelectionController.ets';
import { ReaderHighlightRule } from '../../../model/ReaderHighlightRule';
import { ReaderMarking, ReaderMarkingEffect } from '../../../model/ReaderMarking';
import { ReaderSelectionActionController } from '../selection/ReaderSelectionActionController.ets';
import { appContainer } from '../../../di/AppContainer';
import { chapterPosition } from '../navigation/ReaderPageIdentity';

/** ReaderQuickMarkController 所需的宿主能力。页面侧用 struct 直接实现本接口。 */
export interface ReaderQuickMarkHost {
  // ---- 状态（页面 @State / @Prop / 字段的 get/set 桥）----
  getBook(): Book;
  getCanvasSelectionMenuX(): number;
  getCanvasSelectionMenuY(): number;
  getLastMarkingStyle(): string;
  getMarkings(): ReaderMarking[];
  getQuickMarkAnchorX(): number;
  setQuickMarkAnchorX(next: number): void;
  getQuickMarkAnchorY(): number;
  setQuickMarkAnchorY(next: number): void;
  getQuickMarkColor(): string;
  setQuickMarkColor(next: string): void;
  getQuickMarkColorPickerVisible(): boolean;
  setQuickMarkColorPickerVisible(next: boolean): void;
  getQuickMarkColorSeed(): string;
  setQuickMarkColorSeed(next: string): void;
  getQuickMarkExistingId(): string;
  setQuickMarkExistingId(next: string): void;
  getQuickMarkNote(): string;
  setQuickMarkNote(next: string): void;
  getQuickMarkStyle(): ReaderMarkingEffect;
  setQuickMarkStyle(next: ReaderMarkingEffect): void;
  getQuickMarkVisible(): boolean;
  getReaderContentWidth(): number;
  getViewportHeight(): number;
  getOnApplyQuickMarking(): (chapterPosition: number, endPosition: number, selectedText: string, effect: ReaderMarkingEffect, color: string, note: string, existingId: string) => void;
  setOnApplyQuickMarking(next: (chapterPosition: number, endPosition: number, selectedText: string, effect: ReaderMarkingEffect, color: string, note: string, existingId: string) => void): void;
  getOnCreateMarking(): (chapterPosition: number, endPosition: number, selectedText: string) => void;
  setOnCreateMarking(next: (chapterPosition: number, endPosition: number, selectedText: string) => void): void;
  getOnDeleteQuickMarking(): (markingId: string) => void;
  setOnDeleteQuickMarking(next: (markingId: string) => void): void;
  getOnUnavailableAction(): (message: string) => void;
  setOnUnavailableAction(next: (message: string) => void): void;
  getPendingMarkingEnd(): number;
  setPendingMarkingEnd(next: number): void;
  getPendingMarkingStart(): number;
  setPendingMarkingStart(next: number): void;
  getPendingMarkingText(): string;
  setPendingMarkingText(next: string): void;
  getReaderCanvasSelectionControllerLogic(): ReaderCanvasSelectionController;
  setReaderCanvasSelectionControllerLogic(next: ReaderCanvasSelectionController): void;

  // ---- 页面动作 ----
  getUIContext(): UIContext;
  readonly readerCanvasSelectionControllerLogic: ReaderCanvasSelectionController;
  readonly readerSelectionActionControllerLogic: ReaderSelectionActionController;
  getChapterIndex(): number;
  quickMarkPanelWidth(): number;
  setQuickMarkVisible(visible: boolean): void;
}

/** 快速标记（面板/取色/应用/删除） 逻辑。构造时接管宿主引用。 */
export class ReaderQuickMarkController {
  private host: ReaderQuickMarkHost;

  constructor(host: ReaderQuickMarkHost) {
    this.host = host;
  }

  // ===== 访问器：把页面侧 get/set 桥成「像字段一样」的成员 =====

  get book(): Book {
    return this.host.getBook();
  }

  get canvasSelectionMenuX(): number {
    return this.host.getCanvasSelectionMenuX();
  }

  get canvasSelectionMenuY(): number {
    return this.host.getCanvasSelectionMenuY();
  }

  get lastMarkingStyle(): string {
    return this.host.getLastMarkingStyle();
  }

  get markings(): ReaderMarking[] {
    return this.host.getMarkings();
  }

  get quickMarkAnchorX(): number {
    return this.host.getQuickMarkAnchorX();
  }

  set quickMarkAnchorX(next: number) {
    this.host.setQuickMarkAnchorX(next);
  }

  get quickMarkAnchorY(): number {
    return this.host.getQuickMarkAnchorY();
  }

  set quickMarkAnchorY(next: number) {
    this.host.setQuickMarkAnchorY(next);
  }

  get quickMarkColor(): string {
    return this.host.getQuickMarkColor();
  }

  set quickMarkColor(next: string) {
    this.host.setQuickMarkColor(next);
  }

  get quickMarkColorPickerVisible(): boolean {
    return this.host.getQuickMarkColorPickerVisible();
  }

  set quickMarkColorPickerVisible(next: boolean) {
    this.host.setQuickMarkColorPickerVisible(next);
  }

  get quickMarkColorSeed(): string {
    return this.host.getQuickMarkColorSeed();
  }

  set quickMarkColorSeed(next: string) {
    this.host.setQuickMarkColorSeed(next);
  }

  get quickMarkExistingId(): string {
    return this.host.getQuickMarkExistingId();
  }

  set quickMarkExistingId(next: string) {
    this.host.setQuickMarkExistingId(next);
  }

  get quickMarkNote(): string {
    return this.host.getQuickMarkNote();
  }

  set quickMarkNote(next: string) {
    this.host.setQuickMarkNote(next);
  }

  get quickMarkStyle(): ReaderMarkingEffect {
    return this.host.getQuickMarkStyle();
  }

  set quickMarkStyle(next: ReaderMarkingEffect) {
    this.host.setQuickMarkStyle(next);
  }

  get quickMarkVisible(): boolean {
    return this.host.getQuickMarkVisible();
  }

  get readerContentWidth(): number {
    return this.host.getReaderContentWidth();
  }

  get viewportHeight(): number {
    return this.host.getViewportHeight();
  }

  get onApplyQuickMarking(): (chapterPosition: number, endPosition: number, selectedText: string, effect: ReaderMarkingEffect, color: string, note: string, existingId: string) => void {
    return this.host.getOnApplyQuickMarking();
  }

  set onApplyQuickMarking(next: (chapterPosition: number, endPosition: number, selectedText: string, effect: ReaderMarkingEffect, color: string, note: string, existingId: string) => void) {
    this.host.setOnApplyQuickMarking(next);
  }

  get onCreateMarking(): (chapterPosition: number, endPosition: number, selectedText: string) => void {
    return this.host.getOnCreateMarking();
  }

  set onCreateMarking(next: (chapterPosition: number, endPosition: number, selectedText: string) => void) {
    this.host.setOnCreateMarking(next);
  }

  get onDeleteQuickMarking(): (markingId: string) => void {
    return this.host.getOnDeleteQuickMarking();
  }

  set onDeleteQuickMarking(next: (markingId: string) => void) {
    this.host.setOnDeleteQuickMarking(next);
  }

  get onUnavailableAction(): (message: string) => void {
    return this.host.getOnUnavailableAction();
  }

  set onUnavailableAction(next: (message: string) => void) {
    this.host.setOnUnavailableAction(next);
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

  get readerCanvasSelectionControllerLogic(): ReaderCanvasSelectionController {
    return this.host.readerCanvasSelectionControllerLogic;
  }

  get readerSelectionActionControllerLogic(): ReaderSelectionActionController {
    return this.host.readerSelectionActionControllerLogic;
  }

  // ===== 簇外页面方法的同名转发（方法体因此不用改） =====

  getChapterIndex(): number {
    return this.host.getChapterIndex();
  }

  quickMarkPanelWidth(): number {
    return this.host.quickMarkPanelWidth();
  }

  setQuickMarkVisible(visible: boolean): void {
    this.host.setQuickMarkVisible(visible);
  }

  // ===== 以下方法体逐字照抄自 ReaderPage.ets =====

  /**
   * 批5（:127）行内快速标记：打开贴选区的样式面板。
   *
   * 命中判定按「同一章节 + 同一区间 + 同一段选中文字」找已有标记（上游 OpenQuickMarkingEdit 的口径），
   * 命中就把它的样式与备注预填进来，点「应用」时走编辑而不是新建，避免同一段文字叠两条标记。
   */
  openQuickMarkPanel(): void {
    if (!this.book.isLocal || appContainer().book.isBodyMissing(this.book)) {
      this.onUnavailableAction('划线与笔记仅支持已有本地正文的书籍');
      return;
    }
    const start = this.pendingMarkingStart;
    const end = this.pendingMarkingEnd;
    const selectedText = this.readerSelectionActionControllerLogic.selectedText();
    if (start < 0 || end <= start || selectedText.length === 0) {
      this.onUnavailableAction('没有取得有效的正文选区，请重新选择文字');
      return;
    }
    // 面板锚在划词菜单刚让出来的位置（菜单本来就贴着选区，见 refreshCanvasSelectionMenuAnchor）。
    // 宽度对齐上游 MarkingSelectionMenu.kt:99 的 `windowSize.width.toDp() - 32.dp`；
    // 高度取上游 MARKING_MENU_ESTIMATED_HEIGHT（240dp），只用于决定往上翻还是往下展开。
    const panelWidth = this.quickMarkPanelWidth();
    const panelHeight = 240;
    const maxX = Math.max(4, this.readerContentWidth - panelWidth - 4);
    this.quickMarkAnchorX = Math.min(Math.max(4, this.canvasSelectionMenuX), maxX);
    this.quickMarkAnchorY = this.canvasSelectionMenuY + panelHeight <= this.viewportHeight - 4
      ? this.canvasSelectionMenuY
      : Math.max(4, this.canvasSelectionMenuY - panelHeight - 8);
    const existing = this.findMarkingForExactRange(start, end, selectedText);
    this.quickMarkExistingId = existing === undefined ? '' : existing.id;
    this.quickMarkStyle = existing === undefined ? this.readerLastMarkingEffect() : existing.effect;
    this.quickMarkColor = existing === undefined
      ? appContainer().readerMarking.decodeStyle(this.lastMarkingStyle).color
      : existing.color;
    this.quickMarkNote = existing === undefined ? '' : existing.note;
    this.setQuickMarkVisible(true);
  }

  /** 卡片高度变了（换行、备注多行）时重新夹取锚点，避免超出屏幕底部。 */
  onQuickMarkPanelSizeChanged(height: number): void {
    if (!this.quickMarkVisible || height <= 0) {
      return;
    }
    const maxY = Math.max(4, this.viewportHeight - height - 4);
    if (this.quickMarkAnchorY > maxY) {
      this.quickMarkAnchorY = maxY;
    }
  }

  closeQuickMarkPanel(): void {
    this.setQuickMarkVisible(false);
    this.readerCanvasSelectionControllerLogic.clearCanvasSelection();
  }

  /** 同章 + 同区间 + 同文字；与 getMarkingForTextRange 的「相交」口径不同，这里要求完全一致。 */
  findMarkingForExactRange(start: number, end: number, selectedText: string): ReaderMarking | undefined {
    const chapterIndex = this.getChapterIndex();
    for (let index = 0; index < this.markings.length; index++) {
      const marking = this.markings[index];
      if (marking !== undefined && marking.chapterIndex === chapterIndex &&
        marking.chapterPosition === start && marking.endPosition === end &&
        marking.selectedText === selectedText) {
        return marking;
      }
    }
    return undefined;
  }

  applyQuickMarking(): void {
    const start = this.pendingMarkingStart;
    const end = this.pendingMarkingEnd;
    const selectedText = this.readerSelectionActionControllerLogic.selectedText();
    if (start < 0 || end <= start || selectedText.length === 0) {
      this.onUnavailableAction('没有取得有效的正文选区，请重新选择文字');
      return;
    }
    this.onApplyQuickMarking(start, end, selectedText, this.quickMarkStyle, this.quickMarkColor,
      this.quickMarkNote, this.quickMarkExistingId);
    this.setQuickMarkVisible(false);
    this.readerCanvasSelectionControllerLogic.clearCanvasSelection();
  }

  /**
   * 打开「自定义颜色」取色器（上游 MarkingSelectionMenu.kt:369-380 的 ColorPickerSheet）。
   * 起始色用当前色，选完立即按「当前样式 + 新色」落库并退出规则模式。
   */
  openQuickMarkColorPicker(): void {
    this.quickMarkColorSeed = this.quickMarkColor;
    this.quickMarkColorPickerVisible = true;
  }

  /** 防抖自动保存：落库但不关面板（上游 onApply 在备注变化时也会调，卡片仍留着）。 */
  applyQuickMarkingKeepingPanel(): void {
    const start = this.pendingMarkingStart;
    const end = this.pendingMarkingEnd;
    const selectedText = this.readerSelectionActionControllerLogic.selectedText();
    if (start < 0 || end <= start || selectedText.length === 0) {
      return;
    }
    this.onApplyQuickMarking(start, end, selectedText, this.quickMarkStyle, this.quickMarkColor,
      this.quickMarkNote, this.quickMarkExistingId);
  }

  deleteQuickMarking(): void {
    if (this.quickMarkExistingId.length === 0) {
      return;
    }
    this.onDeleteQuickMarking(this.quickMarkExistingId);
    this.setQuickMarkVisible(false);
    this.readerCanvasSelectionControllerLogic.clearCanvasSelection();
  }

  createMarkingFromCurrentSelection(): void {
    const start = this.pendingMarkingStart;
    const end = this.pendingMarkingEnd;
    const selectedText = this.pendingMarkingText;
    this.pendingMarkingStart = -1;
    this.pendingMarkingEnd = -1;
    this.pendingMarkingText = '';
    if (!this.book.isLocal || appContainer().book.isBodyMissing(this.book)) {
      this.onUnavailableAction('划线与笔记仅支持已有本地正文的书籍');
      return;
    }
    if (start < 0 || end <= start || selectedText.length === 0) {
      this.onUnavailableAction('没有取得有效的正文选区，请重新选择文字');
      return;
    }
    this.onCreateMarking(start, end, selectedText);
  }

  getMarkingForTextRange(start: number, end: number): ReaderMarking | undefined {
    const chapterIndex = this.getChapterIndex();
    for (let index = this.markings.length - 1; index >= 0; index--) {
      const marking = this.markings[index];
      if (marking !== undefined && marking.enabled && marking.chapterIndex === chapterIndex &&
        marking.chapterPosition < end && marking.endPosition > start) {
        return marking;
      }
    }
    return undefined;
  }

  /**
   * 高亮规则的下划线模式反推标记效果，对齐上游 `MarkingEffect.fromStyle`。
   * 与 ReaderMarkingEditor 的 effectFromUnderlineMode 同口径。
   */
  quickMarkRuleEffect(rule: ReaderHighlightRule): ReaderMarkingEffect {
    if (rule.underlineMode === 2) { return 'dashed'; }
    if (rule.underlineMode === 3) { return 'wave'; }
    if (rule.underlineMode === 6) { return 'strike'; }
    if (rule.underlineMode === 7) { return 'highlight'; }
    if (rule.underlineMode === 0 && rule.bgColor !== undefined) { return 'background'; }
    if (rule.underlineMode === 0 && rule.textColor !== undefined) { return 'text'; }
    return 'solid';
  }

  /** 规则的展示色：下划线色优先，其次字色，再次背景色（对齐上游 MarkingRuleTile 的色点）。 */
  quickMarkRuleColor(rule: ReaderHighlightRule): string {
    const candidates: (number | null | undefined)[] = [rule.underlineColor, rule.textColor, rule.bgColor];
    for (let index = 0; index < candidates.length; index++) {
      const value = candidates[index];
      if (value === null || value === undefined) { continue; }
      const unsigned = value >>> 0;
      const channel = (input: number): string => input.toString(16).padStart(2, '0');
      return `#${channel((unsigned >>> 16) & 0xFF)}${channel((unsigned >>> 8) & 0xFF)}` +
        `${channel(unsigned & 0xFF)}`.toUpperCase();
    }
    return '';
  }

  /** 上次用过的样式（上游「记住上次样式」）；没记过就按实线下划线（decodeStyle 自带默认回落）。 */
  readerLastMarkingEffect(): ReaderMarkingEffect {
    return appContainer().readerMarking.decodeStyle(this.lastMarkingStyle).effect;
  }
}
