/**
 * 阅读器画布渲染（请求构建/装饰/标记/高亮/绘制）
 *
 * 从 `pages/ReaderPage.ets` 抽出（批12 拆分 ReaderPage，B 方案）。
 *
 * 搬迁纪律：方法体逐字照抄；页面侧的 `this.xxx` 由本类的同名访问器 / 转发方法解析，
 * 因此被搬方法体一行未改。
 */

import { BOOK_TYPE_IMAGE, Book, bookHasType } from '../../../model/Book';
import { BookContentProcessEngine } from '../../../data/model/BookContentProcessEngine';
import { CAST_STYLE_BGM, CAST_STYLE_PLACEHOLDER, CAST_STYLE_ROLE, CastCapsuleStyleStore } from '../../cast/CastCapsuleStyleStore';
import { CastBubbleStyle } from '../../cast/CastLineLayout';
import { CastMarkers, CastQuoteTracker } from '../../cast/CastMarkers';
import { EpubInlineStyleRange } from '../../../data/repository/EpubRepository';
import { LocalReaderCastOptions } from '../../cast/CastLineLayout';
import { LocalReaderLineItem, LocalReaderPaginator, LocalReaderSizeOffset } from '../../../pages/LocalReaderPaginator';
import { LocalReaderPage } from '../../../pages/LocalReaderPaginator';
import { LocalSemanticDocument } from '../../../data/model/LocalTextSemantics';
import { LocalTextSemantics } from '../../../data/model/LocalTextSemantics';
import { ReadAloudSpan } from '../../../readaloud/SystemTtsPlayer';
import { ReaderCanvasDecorationRow, ReaderCanvasDecorationTip, ReaderCanvasDrawRequest, ReaderCanvasLayout, ReaderCanvasMarking, ReaderCanvasSelectionPreviewStyle, ReaderCanvasStyle, ReaderCanvasStyleRange, ReaderCanvasTitleStyle, ReaderCanvasWindow, ReaderPageTransitionPolicy, ReaderTransitionMode, ReaderTransitionTransforms } from '../../ReaderCanvasSurface';
import { ReaderCanvasRenderer, ReaderPageTransition } from '../../ReaderCanvasSurface';
import { ReaderChapterPageCache } from '../navigation/ReaderChapterPageCache';
import { ReaderHighlightRange } from '../../../model/ReaderHighlightRule';
import { ReaderHighlightRuleEngine } from '../../../data/model/ReaderHighlightRuleEngine';
import { ReaderInfoSettings, ReaderPaddingSettings } from '../../../data/repository/ReaderSettingsRepository';
import { ReaderMarking } from '../../../model/ReaderMarking';
import { ReaderMenuStyleController } from '../menu/ReaderMenuStyleController.ets';
import { ReaderSearchNavItem } from '../../../model/ReaderSearchNav';
import { ReplaceRuleRepository } from '../../../data/repository/ReplaceRuleRepository';
import { SemanticInlineStyle } from '../../../lib/HtmlStyledText';
import { TimeBatteryEvents } from '../../../lib/TimeBatteryEvents';
import { appContainer } from '../../../di/AppContainer';
import { chapterPosition, locateChapterPage } from '../navigation/ReaderPageIdentity';
import { fileIo } from '@kit.CoreFileKit';
import { inlineStyleToCanvasRange } from '../../../lib/InlineStyleRanges';
import { readerCanvasArgb, readerCanvasHighlightDecoration, readerCanvasMarkingBackgroundArgb, readerCanvasMarkingDecoration } from '../style/ReaderCanvasStyleCodec';
import { readerColumnCount } from '../../../data/model/ReaderColumnMode';
import { selectionStart } from '../selection/ReaderSelection';
import { window } from '@kit.ArkUI';

interface ReaderIntrinsicImageSize {
  width: number;
  height: number;
}

interface ReaderMarkingRange {
  start: number;
  end: number;
}

/** ReaderCanvasRenderController 所需的宿主能力。页面侧用 struct 直接实现本接口。 */
export interface ReaderCanvasRenderHost {
  // ---- 状态（页面 @State / @Prop / 字段的 get/set 桥）----
  getBook(): Book;
  getCanvasSelectionEnd(): number;
  getCanvasSelectionMenuVisible(): boolean;
  getCanvasSelectionStart(): number;
  getCastOptions(): LocalReaderCastOptions;
  getCurrentPageIndex(): number;
  getFontSize(): number;
  getInfoSettings(): ReaderInfoSettings;
  getLocalReaderPages(): LocalReaderPage[];
  getLocalSemanticContent(): string;
  getMarkings(): ReaderMarking[];
  getPaddingSettings(): ReaderPaddingSettings;
  getPaperColor(): string;
  getQuickMarkVisible(): boolean;
  getReadAloudSpan(): ReadAloudSpan;
  getReaderBackgroundImage(): string;
  getReaderBodyFontFamily(): string;
  getReaderBottomJustifyGap(): number;
  getReaderContentRevision(): number;
  getReaderContentWidth(): number;
  getReaderHighlightRanges(): ReaderHighlightRange[];
  getReaderNightMode(): boolean;
  getReaderTitleFontFamily(): string;
  getScrollOffset(): number;
  getSearchNavIndex(): number;
  getSearchNavItems(): ReaderSearchNavItem[];
  getShadowDx(): number;
  getShadowDy(): number;
  getShadowRadius(): number;
  getTextAccentColor(): string;
  getTextItalic(): boolean;
  getTextShadow(): boolean;
  getTextShadowColor(): string;
  getTextShadowColorN(): string;
  getThemeColorOnSurfaceVariant(): string;
  getThemeColorTextPrimary(): string;
  getUnderline(): boolean;
  getUnderlineExtend(): boolean;
  getUseUnderline(): boolean;
  getViewportHeight(): number;
  getAutoPageRevealVp(): number;
  setAutoPageRevealVp(next: number): void;
  getCanvasHandleEndAlpha(): number;
  setCanvasHandleEndAlpha(next: number): void;
  getCanvasHandleEndTopY(): number;
  setCanvasHandleEndTopY(next: number): void;
  getCanvasHandleEndX(): number;
  setCanvasHandleEndX(next: number): void;
  getCanvasHandleEndY(): number;
  setCanvasHandleEndY(next: number): void;
  getCanvasHandleStartAlpha(): number;
  setCanvasHandleStartAlpha(next: number): void;
  getCanvasHandleStartTopY(): number;
  setCanvasHandleStartTopY(next: number): void;
  getCanvasHandleStartX(): number;
  setCanvasHandleStartX(next: number): void;
  getCanvasHandleStartY(): number;
  setCanvasHandleStartY(next: number): void;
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
  getLocalSemanticDocument(): LocalSemanticDocument;
  setLocalSemanticDocument(next: LocalSemanticDocument): void;
  getReaderBottomJustifyLineHeight(): number;
  setReaderBottomJustifyLineHeight(next: number): void;
  getReaderBottomJustifyPageHeight(): number;
  setReaderBottomJustifyPageHeight(next: number): void;
  getReaderBottomJustifyTitleLines(): number;
  setReaderBottomJustifyTitleLines(next: number): void;
  getReaderCanvasBodyHeightVp(): number;
  setReaderCanvasBodyHeightVp(next: number): void;
  getReaderCanvasContext(): DrawingRenderingContext;
  setReaderCanvasContext(next: DrawingRenderingContext): void;
  getReaderCanvasReady(): boolean;
  setReaderCanvasReady(next: boolean): void;
  getReaderCanvasRenderer(): ReaderCanvasRenderer;
  setReaderCanvasRenderer(next: ReaderCanvasRenderer): void;
  getTurnMode(): ReaderTransitionMode;
  setTurnMode(next: ReaderTransitionMode): void;
  getTurnTargetPageIndex(): number;
  setTurnTargetPageIndex(next: number): void;
  getTurnTransition(): ReaderPageTransition;
  setTurnTransition(next: ReaderPageTransition): void;

  // ---- 页面动作 ----
  getUIContext(): UIContext;
  readonly readerMenuStyleControllerLogic: ReaderMenuStyleController;
  calculateReaderBottomJustifyGaps(pageHeight: number, lineHeight: number, titleReservedLines: number): number[];
  canPaintReaderCanvas(): boolean;
  effectiveImageStyle(): string;
  getBodyContentHeight(headerReserve: number, footerReserve: number): number;
  getBodyContentWidth(): number;
  getChapterIndex(): number;
  getColumnStrideWidth(): number;
  getReaderFontWeight(): number;
  getReaderInfoColor(isHeader: boolean): string;
  getReaderInfoDividerColor(): string;
  getReaderInfoFontSize(isHeader: boolean): number;
  getReaderInfoReserve(isHeader: boolean): number;
  getReaderInfoTemplate(isHeader: boolean, position: number): string;
  getReaderInfoType(isHeader: boolean, position: number): number;
  getReaderInfoValue(type: number, customTemplate: string): string;
  getReaderLetterSpacingVp(fontSize: number): number;
  getReaderUnderlineColor(): string;
  getReadingTextColor(): string;
  highlightRuleFontFamilies(path: string | null | undefined): string[];
  isReaderFooterVisible(): boolean;
  isReaderHeaderVisible(): boolean;
  isReaderInfoDuplicated(isHeader: boolean, position: number): boolean;
  isReaderInfoGraphic(type: number): boolean;
  readerCutoutLeftInset(): number;
  readerInfoBatteryPercent(): number;
  readerInfoFontFamily(isHeader: boolean): string;
  readerInfoGraphicKeepsText(type: number): boolean;
  readerStatusBarReserve(): number;
  rebuildReaderPages(forceProgressCommit: boolean, onlyImageSizesChanged: boolean): void;
  refreshCanvasSelectionMenuAnchor(request: ReaderCanvasDrawRequest): void;
  resolveReaderColumnCount(): number;
  resolveSelectionPreviewStyle(): ReaderCanvasSelectionPreviewStyle;
  resolveTitleAlign(): TextAlign;
  resolveTitleColor(): string;
  resolveTitleSizeFp(): number;
  resolveTitleWeight(): number;
  resolveUnderlineDashArray(): number[];
  resolveUnderlineOffsetVp(): number;
  resolveUnderlineWidthVp(): number;
  usesCanvasScroll(): boolean;
}

/** 阅读器画布渲染（请求构建/装饰/标记/高亮/绘制） 逻辑。构造时接管宿主引用。 */
export class ReaderCanvasRenderController {
  private host: ReaderCanvasRenderHost;

  private canvasHighlightSignature: string = '';
  private canvasHighlights: ReaderCanvasStyleRange[] = [];
  private epubStyleCache: Map<string, Record<string, EpubInlineStyleRange[]> | null> = new Map();

  constructor(host: ReaderCanvasRenderHost) {
    this.host = host;
  }

  // ===== 访问器：把页面侧 get/set 桥成「像字段一样」的成员 =====

  get book(): Book {
    return this.host.getBook();
  }

  get canvasSelectionEnd(): number {
    return this.host.getCanvasSelectionEnd();
  }

  get canvasSelectionMenuVisible(): boolean {
    return this.host.getCanvasSelectionMenuVisible();
  }

  get canvasSelectionStart(): number {
    return this.host.getCanvasSelectionStart();
  }

  get castOptions(): LocalReaderCastOptions {
    return this.host.getCastOptions();
  }

  get currentPageIndex(): number {
    return this.host.getCurrentPageIndex();
  }

  get fontSize(): number {
    return this.host.getFontSize();
  }

  get infoSettings(): ReaderInfoSettings {
    return this.host.getInfoSettings();
  }

  get localReaderPages(): LocalReaderPage[] {
    return this.host.getLocalReaderPages();
  }

  get localSemanticContent(): string {
    return this.host.getLocalSemanticContent();
  }

  get markings(): ReaderMarking[] {
    return this.host.getMarkings();
  }

  get paddingSettings(): ReaderPaddingSettings {
    return this.host.getPaddingSettings();
  }

  get paperColor(): string {
    return this.host.getPaperColor();
  }

  get quickMarkVisible(): boolean {
    return this.host.getQuickMarkVisible();
  }

  get readAloudSpan(): ReadAloudSpan {
    return this.host.getReadAloudSpan();
  }

  get readerBackgroundImage(): string {
    return this.host.getReaderBackgroundImage();
  }

  get readerBodyFontFamily(): string {
    return this.host.getReaderBodyFontFamily();
  }

  get readerBottomJustifyGap(): number {
    return this.host.getReaderBottomJustifyGap();
  }

  get readerContentRevision(): number {
    return this.host.getReaderContentRevision();
  }

  get readerContentWidth(): number {
    return this.host.getReaderContentWidth();
  }

  get readerHighlightRanges(): ReaderHighlightRange[] {
    return this.host.getReaderHighlightRanges();
  }

  get readerNightMode(): boolean {
    return this.host.getReaderNightMode();
  }

  get readerTitleFontFamily(): string {
    return this.host.getReaderTitleFontFamily();
  }

  get scrollOffset(): number {
    return this.host.getScrollOffset();
  }

  get searchNavIndex(): number {
    return this.host.getSearchNavIndex();
  }

  get searchNavItems(): ReaderSearchNavItem[] {
    return this.host.getSearchNavItems();
  }

  get shadowDx(): number {
    return this.host.getShadowDx();
  }

  get shadowDy(): number {
    return this.host.getShadowDy();
  }

  get shadowRadius(): number {
    return this.host.getShadowRadius();
  }

  get textAccentColor(): string {
    return this.host.getTextAccentColor();
  }

  get textItalic(): boolean {
    return this.host.getTextItalic();
  }

  get textShadow(): boolean {
    return this.host.getTextShadow();
  }

  get textShadowColor(): string {
    return this.host.getTextShadowColor();
  }

  get textShadowColorN(): string {
    return this.host.getTextShadowColorN();
  }

  get themeColorOnSurfaceVariant(): string {
    return this.host.getThemeColorOnSurfaceVariant();
  }

  get themeColorTextPrimary(): string {
    return this.host.getThemeColorTextPrimary();
  }

  get underline(): boolean {
    return this.host.getUnderline();
  }

  get underlineExtend(): boolean {
    return this.host.getUnderlineExtend();
  }

  get useUnderline(): boolean {
    return this.host.getUseUnderline();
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

  get localSemanticDocument(): LocalSemanticDocument {
    return this.host.getLocalSemanticDocument();
  }

  set localSemanticDocument(next: LocalSemanticDocument) {
    this.host.setLocalSemanticDocument(next);
  }

  get readerBottomJustifyLineHeight(): number {
    return this.host.getReaderBottomJustifyLineHeight();
  }

  set readerBottomJustifyLineHeight(next: number) {
    this.host.setReaderBottomJustifyLineHeight(next);
  }

  get readerBottomJustifyPageHeight(): number {
    return this.host.getReaderBottomJustifyPageHeight();
  }

  set readerBottomJustifyPageHeight(next: number) {
    this.host.setReaderBottomJustifyPageHeight(next);
  }

  get readerBottomJustifyTitleLines(): number {
    return this.host.getReaderBottomJustifyTitleLines();
  }

  set readerBottomJustifyTitleLines(next: number) {
    this.host.setReaderBottomJustifyTitleLines(next);
  }

  get readerCanvasBodyHeightVp(): number {
    return this.host.getReaderCanvasBodyHeightVp();
  }

  set readerCanvasBodyHeightVp(next: number) {
    this.host.setReaderCanvasBodyHeightVp(next);
  }

  get readerCanvasContext(): DrawingRenderingContext {
    return this.host.getReaderCanvasContext();
  }

  set readerCanvasContext(next: DrawingRenderingContext) {
    this.host.setReaderCanvasContext(next);
  }

  get readerCanvasReady(): boolean {
    return this.host.getReaderCanvasReady();
  }

  set readerCanvasReady(next: boolean) {
    this.host.setReaderCanvasReady(next);
  }

  get readerCanvasRenderer(): ReaderCanvasRenderer {
    return this.host.getReaderCanvasRenderer();
  }

  set readerCanvasRenderer(next: ReaderCanvasRenderer) {
    this.host.setReaderCanvasRenderer(next);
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

  get readerMenuStyleControllerLogic(): ReaderMenuStyleController {
    return this.host.readerMenuStyleControllerLogic;
  }

  // ===== 簇外页面方法的同名转发（方法体因此不用改） =====

  calculateReaderBottomJustifyGaps(pageHeight: number, lineHeight: number, titleReservedLines: number): number[] {
    return this.host.calculateReaderBottomJustifyGaps(pageHeight, lineHeight, titleReservedLines);
  }

  canPaintReaderCanvas(): boolean {
    return this.host.canPaintReaderCanvas();
  }

  effectiveImageStyle(): string {
    return this.host.effectiveImageStyle();
  }

  getBodyContentHeight(headerReserve: number, footerReserve: number): number {
    return this.host.getBodyContentHeight(headerReserve, footerReserve);
  }

  getBodyContentWidth(): number {
    return this.host.getBodyContentWidth();
  }

  getChapterIndex(): number {
    return this.host.getChapterIndex();
  }

  getColumnStrideWidth(): number {
    return this.host.getColumnStrideWidth();
  }

  getReaderFontWeight(): number {
    return this.host.getReaderFontWeight();
  }

  getReaderInfoColor(isHeader: boolean): string {
    return this.host.getReaderInfoColor(isHeader);
  }

  getReaderInfoDividerColor(): string {
    return this.host.getReaderInfoDividerColor();
  }

  getReaderInfoFontSize(isHeader: boolean): number {
    return this.host.getReaderInfoFontSize(isHeader);
  }

  getReaderInfoReserve(isHeader: boolean): number {
    return this.host.getReaderInfoReserve(isHeader);
  }

  getReaderInfoTemplate(isHeader: boolean, position: number): string {
    return this.host.getReaderInfoTemplate(isHeader, position);
  }

  getReaderInfoType(isHeader: boolean, position: number): number {
    return this.host.getReaderInfoType(isHeader, position);
  }

  getReaderInfoValue(type: number, customTemplate: string): string {
    return this.host.getReaderInfoValue(type, customTemplate);
  }

  getReaderLetterSpacingVp(fontSize: number): number {
    return this.host.getReaderLetterSpacingVp(fontSize);
  }

  getReaderUnderlineColor(): string {
    return this.host.getReaderUnderlineColor();
  }

  getReadingTextColor(): string {
    return this.host.getReadingTextColor();
  }

  highlightRuleFontFamilies(path: string | null | undefined): string[] {
    return this.host.highlightRuleFontFamilies(path);
  }

  isReaderFooterVisible(): boolean {
    return this.host.isReaderFooterVisible();
  }

  isReaderHeaderVisible(): boolean {
    return this.host.isReaderHeaderVisible();
  }

  isReaderInfoDuplicated(isHeader: boolean, position: number): boolean {
    return this.host.isReaderInfoDuplicated(isHeader, position);
  }

  isReaderInfoGraphic(type: number): boolean {
    return this.host.isReaderInfoGraphic(type);
  }

  readerCutoutLeftInset(): number {
    return this.host.readerCutoutLeftInset();
  }

  readerInfoBatteryPercent(): number {
    return this.host.readerInfoBatteryPercent();
  }

  readerInfoFontFamily(isHeader: boolean): string {
    return this.host.readerInfoFontFamily(isHeader);
  }

  readerInfoGraphicKeepsText(type: number): boolean {
    return this.host.readerInfoGraphicKeepsText(type);
  }

  readerStatusBarReserve(): number {
    return this.host.readerStatusBarReserve();
  }

  rebuildReaderPages(forceProgressCommit: boolean = false, onlyImageSizesChanged: boolean = false): void {
    this.host.rebuildReaderPages(forceProgressCommit, onlyImageSizesChanged);
  }

  refreshCanvasSelectionMenuAnchor(request: ReaderCanvasDrawRequest): void {
    this.host.refreshCanvasSelectionMenuAnchor(request);
  }

  resolveReaderColumnCount(): number {
    return this.host.resolveReaderColumnCount();
  }

  resolveSelectionPreviewStyle(): ReaderCanvasSelectionPreviewStyle {
    return this.host.resolveSelectionPreviewStyle();
  }

  resolveTitleAlign(): TextAlign {
    return this.host.resolveTitleAlign();
  }

  resolveTitleColor(): string {
    return this.host.resolveTitleColor();
  }

  resolveTitleSizeFp(): number {
    return this.host.resolveTitleSizeFp();
  }

  resolveTitleWeight(): number {
    return this.host.resolveTitleWeight();
  }

  resolveUnderlineDashArray(): number[] {
    return this.host.resolveUnderlineDashArray();
  }

  resolveUnderlineOffsetVp(): number {
    return this.host.resolveUnderlineOffsetVp();
  }

  resolveUnderlineWidthVp(): number {
    return this.host.resolveUnderlineWidthVp();
  }

  usesCanvasScroll(): boolean {
    return this.host.usesCanvasScroll();
  }

  // ===== 以下方法体逐字照抄自 ReaderPage.ets =====

  buildReaderCanvasRequest(transforms: ReaderTransitionTransforms): ReaderCanvasDrawRequest {
    const request = new ReaderCanvasDrawRequest();
    request.window = ReaderCanvasWindow.of(this.localReaderPages, this.currentPageIndex);
    request.transforms = transforms;
    // 覆盖转场：移动页尾部外侧 36dp 的渐变阴影（上游 ReaderCanvasSurface.kt:1663-1687）。
    // 位移为 0 时不画——那正是「两页重合」的那一帧。
    if (this.turnMode === ReaderTransitionMode.COVER) {
      const pageWidthPx = this.getUIContext().vp2px(Math.max(1, this.readerContentWidth));
      const offsetPx = transforms.currentOnTop
        ? transforms.current.translationX
        : transforms.previous.translationX + pageWidthPx;
      if (offsetPx !== 0) {
        request.coverShadowEdgePx = transforms.currentOnTop
          ? pageWidthPx + offsetPx
          : offsetPx;
      }
    }
    // 自动翻页：分页模式下把「下一页揭开多少」带给画布，滚动模式不画（上游 else 分支）
    if (this.autoPageRevealVp > 0 && !this.usesCanvasScroll()) {
      request.autoRevealPx = this.getUIContext().vp2px(this.autoPageRevealVp);
      request.autoPageIndicatorArgb = readerCanvasArgb(this.readerMenuStyleControllerLogic.readerMenuAccentTint(), 0xFF2E7CF6);
    }
    request.layout = this.buildReaderCanvasLayout();
    request.style = this.buildReaderCanvasStyle();
    request.titleStyle = this.buildReaderCanvasTitleStyle();
    request.markings = this.buildReaderCanvasMarkings();
    request.highlights = this.buildReaderCanvasHighlights();
    request.emphasisUnderlineRanges = this.buildReaderEmphasisUnderlineRanges();
    // 链接、朗读段、搜索命中统一取强调色（上游 `ReaderPage.kt:260` 的
    // `resolvedColorArgb(accentColorArgb)`）。
    request.accentColorArgb = readerCanvasArgb(this.textAccentColor, 0xFFFF4D55);
    request.pageBackgroundArgb = this.readerCanvasPageBackgroundArgb();
    // 角色演出胶囊（b 表 B-38~B-43）：文字色取主题的 onSurface / onSurfaceVariant
    // （上游 ReaderCanvasSurface.kt:1916-1917），样式按当前深浅模式解析。
    request.castColorArgb = readerCanvasArgb(this.themeColorTextPrimary, 0xFF1B1C22);
    request.castVariantArgb = readerCanvasArgb(this.themeColorOnSurfaceVariant, 0xFFC5C7C6);
    request.roleCapsuleStyle = CastCapsuleStyleStore.current(CAST_STYLE_ROLE, this.readerNightMode);
    request.placeholderCapsuleStyle =
      CastCapsuleStyleStore.current(CAST_STYLE_PLACEHOLDER, this.readerNightMode);
    request.bgmCapsuleStyle = CastCapsuleStyleStore.current(CAST_STYLE_BGM, this.readerNightMode);
    // 纸面底色始终不透明：折页时每页要先铺自己的纸，否则两页文字互相透出
    request.pageSurfaceArgb = readerCanvasArgb(this.paperColor, 0xFFFFFFFF);
    // 有自定义背景图时不铺纸面，否则背景图被纸色盖住
    request.pageSurfaceOpaque = this.readerBackgroundImage.length === 0;
    // 仿真折页：触点逐帧写入，绘制期只读；只有 SIMULATION 才走折页分支
    request.curlActive = this.turnMode === ReaderTransitionMode.SIMULATION;
    request.curlTouchX = this.curlTouchX;
    request.curlTouchY = this.curlTouchY;
    request.curlCornerY = this.curlCornerY;
    request.curlRevealProgress = this.curlRevealProgress;
    request.curlPrevious = this.curlPrevious;
    // 连续滚动：四页按 extent 堆叠、整栈按 scrollOffset 平移（上游 ScrollPageStack）。
    // 章末页要留一章末余白（上游 CHAPTER_END_PADDING_DP = 20dp），否则残页后面
    // 直接贴上一句「下一章」，与旧 View 的 `height = durY + 20dp` 不一致。
    request.scrollActive = this.usesCanvasScroll();
    request.scrollOffsetPx = this.getUIContext().vp2px(this.scrollOffset);
    request.scrollEndPaddingPx = this.getUIContext().vp2px(20);
    // 单图样式的正文页在滚动栈里恒占一屏（上游 `isFullViewportPage`，ReaderPaginator.kt:1142）。
    request.singleImageStyle = this.effectiveImageStyle() === 'SINGLE';
    // 页层批次 4：章末 20dp padding 只加给「当前章末页」在窗口表里的下标。
    // 单章页表时 length-1 就是章末；跨章窗口下 length-1 是下一章末页，
    // 直接沿用会把 padding 加错页、让本章滚动 extent 与进度条分母不一致。
    const scrollCurrent = this.localReaderPages[this.currentPageIndex];
    const scrollChapter = scrollCurrent?.chapterIndex ?? this.getChapterIndex();
    // 第三参取一个必然超出章内页数的值，`locateChapterPage` 内部会钳到该章末页。
    // 用 MAX_SAFE_INTEGER 而不是 `length`，免得依赖「表长必然大于本章页数」这个隐含前提。
    request.scrollLastPageIndex = locateChapterPage(
      this.localReaderPages, scrollChapter, Number.MAX_SAFE_INTEGER);
    // 选区：渲染坐标直接来自长按/拖把手，画布按元素切分后用 getRectsForRange 出高亮条带。
    request.selectionStart = this.canvasSelectionStart;
    request.selectionEnd = this.canvasSelectionEnd;
    // 选区样式预览：面板打开 + 有选区即预览中（上游 inlineMode），
    // 命中元素会剔掉原有底色与下划线，改按待选样式预演。
    const previewStyle = this.resolveSelectionPreviewStyle();
    request.selectionPreviewStyle = previewStyle;
    request.selectionPreviewing = this.quickMarkVisible && this.canvasSelectionStart >= 0 &&
      this.canvasSelectionEnd > this.canvasSelectionStart;
    const context = this.getUIContext();
    // 上游 SelectionHandleRadius = 7.dp、SelectionHandleStrokeWidth = 2.dp
    request.handleRadiusPx = context.vp2px(7);
    request.handleStrokeWidthPx = context.vp2px(2);
    // 上游 handleColor = selectionColor.copy(alpha = 1f)：竖线与圆柄同一支灰色，
    // 不再是「白圆 + 纸色描边」——纸色描边在深色纸上等于没有边，圆柄会糊成一团。
    request.handleFillArgb = request.selectionColorArgb | 0xFF000000;
    request.handleStrokeArgb = request.selectionColorArgb | 0xFF000000;
    request.handleStartAlpha = this.canvasHandleStartAlpha;
    request.handleEndAlpha = this.canvasHandleEndAlpha;
    // 页眉页脚都搬进画布：两行装饰的取数与纵向尺寸各自喂给渲染层，
    // 取数口径仍走 ReaderInfoSlot 那套，页眉页脚共用一处，改一处两边都坏。
    request.headerDecoration = this.buildReaderHeaderDecoration(request);
    request.footerDecoration = this.buildReaderFooterDecoration(request);
    return request;
  }

  /**
   * 把页脚槽位从 ArkUI 组件翻译成画布可画的纯数据。
   *
   * 取数口径与 ReaderInfoSlot 完全一致（type / value / 图形型 / 重复留空），
   * 只把「画什么组件」换成「字符串 + 图形型编号」；纵向各项都用 vp2px 换算，
   * 逐项对齐 getReaderInfoReserve(false) 的预留，分页与绘制才不会各算一套。
   */
  buildReaderFooterDecoration(request: ReaderCanvasDrawRequest): ReaderCanvasDecorationRow {
    const row = new ReaderCanvasDecorationRow();
    row.visible = this.isReaderFooterVisible();
    if (!row.visible) {
      return row;
    }
    const context = this.getUIContext();
    // 页脚贴在正文区**底边之下**：正文区从 originYpx 开始、高 bodyHeightPx，
    // 所以底边 = originYpx + bodyHeightPx。原来直接用 bodyHeightPx 当坐标，
    // 少加了 originYpx，页脚会画进正文区里（状态栏占位加上后误差更大）。
    row.originYpx = request.layout.originYpx + request.layout.bodyHeightPx;
    row.lineHeightPx = context.vp2px(18);
    row.fontSizePx = context.vp2px(this.getReaderInfoFontSize(false));
    row.fontFamilies = [this.readerInfoFontFamily(false)];
    row.colorArgb = readerCanvasArgb(this.getReaderInfoColor(false), 0xFF000000);
    const twoColumns = this.resolveReaderColumnCount() > 1;
    row.paddingLeftPx = context.vp2px(this.paddingSettings.footerPaddingLeft +
      (twoColumns ? this.paddingSettings.paddingLeft : 0));
    row.paddingRightPx = context.vp2px(this.paddingSettings.footerPaddingRight +
      (twoColumns ? this.paddingSettings.paddingRight : 0));
    row.paddingTopPx = context.vp2px(2 + this.paddingSettings.footerPaddingTop);
    row.paddingBottomPx = context.vp2px(2 + this.paddingSettings.footerPaddingBottom);
    if (this.infoSettings.showFooterLine) {
      row.dividerColorArgb = readerCanvasArgb(this.getReaderInfoDividerColor(), -1);
      row.dividerThicknessPx = context.vp2px(1);
    }
    for (let position = 0; position < 3; position++) {
      const type = this.getReaderInfoType(false, position);
      const duplicated = this.isReaderInfoDuplicated(false, position);
      const graphic = this.isReaderInfoGraphic(type) && !duplicated;
      const value = this.getReaderInfoValue(type, this.getReaderInfoTemplate(false, position));
      const tip = new ReaderCanvasDecorationTip();
      tip.alignment = position;
      tip.batteryPercent = this.readerInfoBatteryPercent();
      if (graphic) {
        tip.visual = type;
        tip.text = this.readerInfoGraphicKeepsText(type) ? value : '';
      } else {
        tip.visual = 0;
        tip.text = duplicated ? '' : value;
      }
      // 空槽整条丢弃：上游 tips() 也是 text 为空且非图形就不收，避免占位挤压中/右槽。
      if (tip.visual === 0 && tip.text.length === 0) {
        continue;
      }
      row.tips.push(tip);
    }
    return row;
  }

  /**
   * 把页眉槽位从 ArkUI 组件翻译成画布可画的纯数据。
   *
   * 与页脚版同一套口径，只是取数换成页眉那一侧：页眉让开状态栏（originYpx 取
   * readerStatusBarReserve，见下方 6318 起的说明），正文由 layout.originYpx 让出
   * headerReserve。各项都用 vp2px 换算，逐项对齐
   * getReaderInfoReserve(true) 的预留，分页与绘制才不会各算一套。
   */
  buildReaderHeaderDecoration(request: ReaderCanvasDrawRequest): ReaderCanvasDecorationRow {
    const row = new ReaderCanvasDecorationRow();
    row.visible = this.isReaderHeaderVisible();
    if (!row.visible) {
      return row;
    }
    const context = this.getUIContext();
    // 页眉不是贴画布顶，而是贴在状态栏让位区之下——上游页眉装饰行的
    // paddingTopPx 里含 contentPaddingTopPx（LegacyReaderPageDecorationFactory.kt:185），
    // 所以状态栏那一条是空的，页眉从它下面开始。
    row.originYpx = context.vp2px(this.readerStatusBarReserve());
    row.lineHeightPx = context.vp2px(18);
    row.fontSizePx = context.vp2px(this.getReaderInfoFontSize(true));
    row.fontFamilies = [this.readerInfoFontFamily(true)];
    row.colorArgb = readerCanvasArgb(this.getReaderInfoColor(true), 0xFF000000);
    const twoColumns = this.resolveReaderColumnCount() > 1;
    row.paddingLeftPx = context.vp2px(this.paddingSettings.headerPaddingLeft +
      (twoColumns ? this.paddingSettings.paddingLeft : 0));
    row.paddingRightPx = context.vp2px(this.paddingSettings.headerPaddingRight +
      (twoColumns ? this.paddingSettings.paddingRight : 0));
    row.paddingTopPx = context.vp2px(2 + this.paddingSettings.headerPaddingTop);
    row.paddingBottomPx = context.vp2px(2 + this.paddingSettings.headerPaddingBottom);
    if (this.infoSettings.showHeaderLine) {
      row.dividerColorArgb = readerCanvasArgb(this.getReaderInfoDividerColor(), -1);
      row.dividerThicknessPx = context.vp2px(1);
    }
    for (let position = 0; position < 3; position++) {
      const type = this.getReaderInfoType(true, position);
      const duplicated = this.isReaderInfoDuplicated(true, position);
      const graphic = this.isReaderInfoGraphic(type) && !duplicated;
      const value = this.getReaderInfoValue(type, this.getReaderInfoTemplate(true, position));
      const tip = new ReaderCanvasDecorationTip();
      tip.alignment = position;
      tip.batteryPercent = this.readerInfoBatteryPercent();
      if (graphic) {
        tip.visual = type;
        tip.text = this.readerInfoGraphicKeepsText(type) ? value : '';
      } else {
        tip.visual = 0;
        tip.text = duplicated ? '' : value;
      }
      // 空槽整条丢弃：与页脚同口径，避免占位挤压中/右槽。
      if (tip.visual === 0 && tip.text.length === 0) {
        continue;
      }
      row.tips.push(tip);
    }
    return row;
  }

  buildReaderCanvasLayout(): ReaderCanvasLayout {
    const layout = new ReaderCanvasLayout();
    const context = this.getUIContext();
    const columnCount = Math.max(1, this.resolveReaderColumnCount());
    const stride = Math.max(1, this.getColumnStrideWidth());
    layout.columnCount = columnCount;
    layout.columnStridePx = context.vp2px(stride);
    layout.bodyWidthPx = context.vp2px(this.getBodyContentWidth());
    layout.bodyHeightPx = context.vp2px(this.getBodyContentHeight(
      this.isReaderHeaderVisible() ? this.getReaderInfoReserve(true) : 0,
      this.isReaderFooterVisible() ? this.getReaderInfoReserve(false) : 0));
    // 列起点：第一列带左内边距与刘海内缩，第二列再偏移一个 stride。
    const leftPadding = context.vp2px(this.paddingSettings.paddingLeft + this.readerCutoutLeftInset());
    layout.originXpx = leftPadding;
    const headerReserve = this.isReaderHeaderVisible() ? this.getReaderInfoReserve(true) : 0;
    // 正文纵向原点 = 状态栏占位 + 页眉预留。上游页眉装饰行的 paddingTop 就是
    // headerPaddingTop + contentPaddingTop（LegacyReaderPageDecorationFactory.kt:185），
    // 正文从装饰行下方开始，所以两笔都要加进来。
    layout.originYpx = context.vp2px(this.readerStatusBarReserve() + headerReserve);
    layout.bottomJustifyGapPx = context.vp2px(this.readerBottomJustifyGap);
    // 双页模式按列各算一份（上游 justifyColumnBottom 逐列摊分）
    if (columnCount > 1) {
      const perColumn = this.calculateReaderBottomJustifyGaps(
        this.readerBottomJustifyPageHeight, this.readerBottomJustifyLineHeight,
        this.readerBottomJustifyTitleLines);
      const gapsPx: number[] = [];
      for (let index = 0; index < perColumn.length; index++) {
        gapsPx.push(context.vp2px(perColumn[index] ?? 0));
      }
      layout.bottomJustifyGapByColumn = gapsPx;
    }
    // 分页器的行高/字宽/图片尺寸都是 vp，绘制层要按 px 排，比例从这里带下去
    layout.vpScale = context.vp2px(1);
    layout.viewportWidthPx = context.vp2px(Math.max(1, this.readerContentWidth));
    layout.viewportHeightPx = context.vp2px(Math.max(1, this.viewportHeight));
    return layout;
  }

  /**
   * 章标题的绘制样式。上游标题与正文是两套 paint
   * （`LegacyReaderPaginationStyleFactory.kt:99-113`），字号、字重、字色都分开配。
   * 元素实际字号 = 这里的基准字号 × `LocalReaderLineItem.titleFontScale`。
   */
  buildReaderCanvasTitleStyle(): ReaderCanvasTitleStyle {
    const style = new ReaderCanvasTitleStyle();
    const context = this.getUIContext();
    style.colorArgb = readerCanvasArgb(this.resolveTitleColor(), 0xFF000000);
    style.fontFamilies = [this.readerTitleFontFamily];
    style.fontSizePx = context.fp2px(this.resolveTitleSizeFp());
    style.fontWeight = this.resolveTitleWeight();
    // 上游 titlePaint 不带 letterSpacing；本地标题也按 0 画，保持与分页器测量一致。
    style.letterSpacingPx = 0;
    style.align = this.resolveTitleAlign() === TextAlign.Center ? 1 : 0;
    return style;
  }

  buildReaderCanvasStyle(): ReaderCanvasStyle {
    const style = new ReaderCanvasStyle();
    const context = this.getUIContext();
    style.colorArgb = readerCanvasArgb(this.getReadingTextColor(), 0xFF000000);
    style.fontFamilies = [this.readerBodyFontFamily];
    // 字号与字距都按设置值：上游 `LegacyReaderPaginationStyleFactory.kt:34` 只做 sp→px，
    // `:294` 的字距是 `bodyPaint.letterSpacing * bodyPaint.textSize`（同样不带系数）。
    style.fontSizePx = context.fp2px(this.fontSize);
    style.fontWeight = this.getReaderFontWeight();
    style.italic = this.textItalic;
    style.letterSpacingPx = context.vp2px(this.getReaderLetterSpacingVp(this.fontSize));
    style.underline = this.underline;
    style.underlineColorArgb = readerCanvasArgb(this.getReaderUnderlineColor(), 0xFF3E3D3B);
    style.underlineWidthPx = context.vp2px(this.resolveUnderlineWidthVp());
    style.underlineOffsetPx = context.vp2px(this.resolveUnderlineOffsetVp());
    style.underlineExtend = this.underlineExtend;
    style.dashIntervals = this.resolveUnderlineDashArray().map((value: number) => context.vp2px(value));
    // 动态着重下划线：上游 LegacyReaderPaginationStyleFactory.kt:78-85 取正文色、
    // 粗细取 underlineHeight、底部偏移固定 1dp（不是 underlinePadding − 10）。
    style.emphasisUnderline = this.useUnderline;
    style.emphasisUnderlineColorArgb = style.colorArgb;
    style.emphasisUnderlineWidthPx = style.underlineWidthPx;
    style.emphasisUnderlineBottomOffsetPx = context.vp2px(1);
    // 文字阴影：上游 LegacyReaderPaginationStyleFactory.kt:38-43 把
    // textShadow/shadowRadius/shadowDx/shadowDy/textShadowColor 装进 ReaderTextShadow，
    // 标题样式是 bodyStyle.copy(...) 且不重设 shadow，所以标题同样带阴影。
    // 颜色日/夜各一份（上游 shadowColor/shadowColorN 默认都是 #3E3D3B）。
    style.shadow = this.textShadow;
    style.shadowRadiusPx = context.vp2px(this.shadowRadius);
    style.shadowDxPx = context.vp2px(this.shadowDx);
    style.shadowDyPx = context.vp2px(this.shadowDy);
    style.shadowColorArgb = readerCanvasArgb(
      this.readerNightMode ? this.textShadowColorN : this.textShadowColor, 0xFF3E3D3B);
    return style;
  }

  /**
   * 动态着重下划线的「哪些行要划线」：上游 ReaderCanvasSurface.kt:3000-3002
   * 只对 `isSearchResult(it) || isReadAloud(it)` 的行画，范围取整行。
   * 这里返回渲染坐标区间，画布按行判定命中后从行首画到行尾。
   */
  buildReaderEmphasisUnderlineRanges(): ReaderCanvasStyleRange[] {
    const list: ReaderCanvasStyleRange[] = [];
    if (this.readAloudSpan.start >= 0 && this.readAloudSpan.end > this.readAloudSpan.start) {
      const spoken = new ReaderCanvasStyleRange();
      spoken.start = this.readAloudSpan.start;
      spoken.end = Math.min(this.readAloudSpan.end, this.localSemanticContent.length);
      list.push(spoken);
    }
    const searchHit = this.searchNavItems[this.searchNavIndex];
    if (searchHit !== undefined && searchHit.chapterIndex === this.getChapterIndex() &&
      searchHit.matchLength > 0) {
      const hit = new ReaderCanvasStyleRange();
      hit.start = Math.max(0, searchHit.position);
      hit.end = Math.min(this.localSemanticContent.length, hit.start + searchHit.matchLength);
      if (hit.end > hit.start) {
        list.push(hit);
      }
    }
    return list;
  }

  buildReaderCanvasMarkings(): ReaderCanvasMarking[] {
    const list: ReaderCanvasMarking[] = [];
    const page = this.localReaderPages[this.currentPageIndex];
    if (page === undefined) {
      return list;
    }
    const chapterIndex = this.getChapterIndex();
    for (let index = 0; index < this.markings.length; index++) {
      const marking = this.markings[index];
      if (!marking.enabled || marking.chapterIndex !== chapterIndex) {
        continue;
      }
      // 批5（:123）：先按锚点文本确认这条标记在这个正文里还能不能对得上（上游 BookContentProcessEngine.kt:25-46）。
      // 存储里的偏移是创建时的，正文被替换规则或重新分段改过之后可能已经指向别的文字；
      // 对不上就用 :101-131 的三级退让重定位，仍然对不上就这一条不渲染。渲染期绝不写回存储，也不弹提示。
      const range = this.resolveMarkingRenderRange(marking);
      if (range === undefined) {
        continue;
      }
      if (range.start >= page.endPosition || range.end <= page.startPosition) {
        continue;
      }
      const item = new ReaderCanvasMarking();
      item.start = range.start;
      item.end = range.end;
      item.backgroundArgb = readerCanvasMarkingBackgroundArgb(marking);
      item.decoration = readerCanvasMarkingDecoration(marking);
      item.decorationArgb = readerCanvasArgb(marking.color, 0xFF000000);
      list.push(item);
    }
    return list;
  }

  /**
   * 批5（:123）标记渲染用的区间解析。
   *
   * 判定顺序（与上游 BookContentProcessEngine.kt:25-46 一致）：
   * 1. 当前语义正文里 `[chapterPosition, endPosition)` 取出来的文字等于 `selectedText` → 原偏移直接可用；
   * 2. 不等 → `locateAnchor` 三级退让重定位，命中就用重定位后的区间；
   * 3. 都不成 → 返回 undefined，调用方跳过这一条（不渲染，也不改存储）。
   * `selectedText` 为空的老数据（划线功能最早那批没存锚点文本）无法校验，按原偏移渲染，避免误吞已有标记。
   */
  resolveMarkingRenderRange(marking: ReaderMarking): ReaderMarkingRange | undefined {
    const content = this.localSemanticContent;
    const storedStart = Math.max(0, marking.chapterPosition);
    const storedEnd = Math.max(storedStart, marking.endPosition);
    if (marking.selectedText.length === 0 || content.length === 0) {
      return { start: storedStart, end: storedEnd };
    }
    if (content.slice(storedStart, storedEnd) === marking.selectedText) {
      return { start: storedStart, end: storedEnd };
    }
    const relocated = BookContentProcessEngine.locateAnchor(content, marking.selectedText, storedStart);
    if (relocated === undefined) {
      return undefined;
    }
    return { start: relocated.start, end: relocated.end };
  }

  /**
   * 命中排版对分页的影响（上游 `ReaderChapterBlockMeasurer.kt:376-392` 的测量口径）：
   * 字体、字重、斜体、颜色、下划线都不改行高，只有字号偏移与行上/下距会。
   * 这里把每条规则的整段命中位置转成分页器能用的度量表，`paginate` 与
   * `countPagesIncrementally` 共用，两边的页数才对得上。
   */
  buildReaderSizeOffsets(): LocalReaderSizeOffset[] {
    const list: LocalReaderSizeOffset[] = [];
    if (this.readerHighlightRanges.length === 0 && this.castOptions.bubbles.size === 0) {
      return list;
    }
    const uiContext = this.getUIContext();
    const vpScale = uiContext.vp2px(1);
    const spScale = uiContext.fp2px(1);
    for (let index = 0; index < this.readerHighlightRanges.length; index++) {
      const range = this.readerHighlightRanges[index];
      if (range === undefined) {
        continue;
      }
      const rule = range.rule;
      // 上游对 <=0 一律当「没配」，行距不会被负值吃掉。
      const padTop = Math.max(0, rule.lineSpacingTop ?? 0) * vpScale;
      const padBottom = Math.max(0, rule.lineSpacingBottom ?? 0) * vpScale;
      const extraHeight = (rule.fontSizeOffset ?? 0) * spScale;
      if (padTop === 0 && padBottom === 0 && extraHeight === 0) {
        continue;
      }
      list.push({
        start: range.start,
        endExclusive: range.endExclusive,
        extraHeight: extraHeight,
        padTop: padTop,
        padBottom: padBottom
      });
    }
    // 角色气泡的行距与字号偏移也要进这张表：上游把它们当命中样式的一部分参与测量
    // （`ReaderChapterBlockMeasurer.kt:376-392`），不进的话行高不随气泡变，字会被切。
    this.forEachCastBubbleQuote((bubble: CastBubbleStyle, from: number, to: number): void => {
      if (bubble.linePadTopPx === 0 && bubble.linePadBottomPx === 0 &&
        bubble.fontSizeOffsetPx === 0) {
        return;
      }
      list.push({
        start: from,
        endExclusive: to,
        extraHeight: bubble.fontSizeOffsetPx,
        padTop: bubble.linePadTopPx,
        padBottom: bubble.linePadBottomPx
      });
    });
    // 分页器用单调游标扫这张表，必须按起点升序；同起点时长的在前，
    // 保证短区间不会被长区间整段跳过。
    list.sort((left: LocalReaderSizeOffset, right: LocalReaderSizeOffset): number => {
      if (left.start !== right.start) { return left.start - right.start; }
      return right.endExclusive - left.endExclusive;
    });
    return list;
  }

  /**
   * 批 11：读取本书的 EPUB 行内样式 sidecar（老书无此文件，返回 null）。
   * 样式在导入时按章下标落盘到 ${booksDirectory}/${bookId}.styles.json。
   */
  epubInlineStylesForChapter(chapterIndex: number): EpubInlineStyleRange[] {
    const bookId = this.book.id;
    if (bookId.length === 0) { return []; }
    if (!this.epubStyleCache.has(bookId)) {
      let parsed: Record<string, EpubInlineStyleRange[]> | null = null;
      try {
        const context = this.getUIContext().getHostContext();
        if (context === undefined) { return []; }
        const stylesPath = `${context.filesDir}/books/${bookId}.styles.json`;
        if (fileIo.accessSync(stylesPath)) {
          const text = fileIo.readTextSync(stylesPath);
          if (text.length > 0) {
            const raw = JSON.parse(text) as Record<string, EpubInlineStyleRange[]>;
            parsed = raw;
          }
        }
      } catch (_) {
        // 格式损坏等异常按无样式处理，老书行为完全不变。
        parsed = null;
      }
      this.epubStyleCache.set(bookId, parsed);
    }
    const byChapter = this.epubStyleCache.get(bookId);
    if (byChapter === null || byChapter === undefined) { return []; }
    const ranges = byChapter[`${chapterIndex}`];
    return ranges === undefined ? [] : ranges;
  }

  /**
   * `<usehtml>` 富文本块的行内样式区间（上游 `ReaderInlineSourceStyle` → 画布区间）。
   *
   * 上游在排版期就把样式合进 `ReaderTextStyle`（`ReaderChapterBlockMeasurer.kt:329`
   * 的 `baseStyle.merge(item.style)`）；本地分页器只把样式透传到 `LocalReaderLineItem`，
   * 到画布这一层才折成 `ReaderCanvasStyleRange`，与 EPUB 行内样式走同一条注入通道。
   *
   * 字段映射逐条对齐上游 `merge`（`ReaderChapterBlockMeasurer.kt:737-746`）：颜色/底色/
   * 字重/斜体/字体族是「有值才覆盖」，字号是「倍率相乘」折算成偏移量，下划线/删除线是
   * 「或」，上下标折成基线位移（`ReaderChapterBlockMeasurer.kt:385-386`）。
   */
  buildInlineStyleRanges(): ReaderCanvasStyleRange[] {
    const out: ReaderCanvasStyleRange[] = [];
    const context = this.getUIContext();
    // 基准字号取设置值（上游无放大系数），行内字号倍率在此基础上相乘。
    const baseFontSizePx = context.fp2px(this.fontSize);
    for (let pageIndex = 0; pageIndex < this.localReaderPages.length; pageIndex++) {
      const page = this.localReaderPages[pageIndex];
      if (page === undefined) { continue; }
      for (let lineIndex = 0; lineIndex < page.lines.length; lineIndex++) {
        const line = page.lines[lineIndex];
        if (line === undefined) { continue; }
        for (let itemIndex = 0; itemIndex < line.items.length; itemIndex++) {
          const item = line.items[itemIndex];
          if (item === undefined || item.inlineStyle === undefined) { continue; }
          const style: SemanticInlineStyle = item.inlineStyle;
          if (item.endPosition <= item.startPosition) { continue; }
          const range = inlineStyleToCanvasRange(style, item.startPosition, item.endPosition,
            baseFontSizePx, readerCanvasArgb(this.getReadingTextColor(), 0xFF000000));
          out.push(range);
        }
      }
    }
    return out;
  }

  buildEpubStyleRanges(chapterIndex: number): ReaderCanvasStyleRange[] {
    const out: ReaderCanvasStyleRange[] = [];
    const styles = this.epubInlineStylesForChapter(chapterIndex);
    if (styles.length === 0) { return out; }
    let searchFrom = 0;
    for (const item of styles) {
      if (item === null || item === undefined || item.anchorText.length === 0) { continue; }
      const found = this.localSemanticContent.indexOf(item.anchorText, searchFrom);
      if (found < 0) { continue; }
      const start = found;
      const end = Math.min(this.localSemanticContent.length, start + item.anchorText.length);
      searchFrom = end;
      const range = new ReaderCanvasStyleRange();
      range.start = start;
      range.end = end;
      range.textColorArgb = item.colorArgb ?? 0;
      range.fontWeightValue = item.bold === true ? 700 : 0;
      range.italicOverride = item.italic === true ? 1 : 0;
      range.decoration = item.underline === true ? 1 : 0;
      // decorationArgb=0 时画布回退 textColorArgb；无色的下划线就用正文色。
      range.decorationArgb = 0;
      out.push(range);
    }
    return out;
  }

  buildReaderCanvasHighlights(): ReaderCanvasStyleRange[] {
    const signature = `${this.readerContentRevision}|${this.readerHighlightRanges.length}|` +
      `${this.markings.length}|${this.getChapterIndex()}|` +
      `${this.readAloudSpan.revision}|${this.readAloudSpan.start}|${this.readAloudSpan.end}|` +
      `${this.searchNavIndex}|${this.searchNavItems.length}|` +
      // 行内样式来自正文标记，正文变了 revision 就会变；这里再补页数，避免样式改动后命中旧缓存。
      `${this.localReaderPages.length}`;
    if (this.canvasHighlightSignature === signature) {
      return this.canvasHighlights;
    }
    const list: ReaderCanvasStyleRange[] = [];
    // `<usehtml>` 行内样式最先入列：它来自正文标记本身，优先级低于 EPUB sidecar 与用户规则。
    for (const inlineRange of this.buildInlineStyleRanges()) {
      list.push(inlineRange);
    }
    // 批 11：EPUB 行内样式先入列，随后 push 的用户高亮规则按数组顺序覆盖它。
    // 老书没有 sidecar，这里注入空数组，正文绘制与改动前逐字一致。
    for (const epubRange of this.buildEpubStyleRanges(this.getChapterIndex())) {
      list.push(epubRange);
    }
    for (let index = 0; index < this.readerHighlightRanges.length; index++) {
      const range = this.readerHighlightRanges[index];
      if (range === undefined) {
        continue;
      }
      const rule = range.rule;
      // 命中排版四值：上游对 <=0 一律当「没配」（LegacyReaderStyleRangeMapper.kt:210-216），
      // 负值不能变负间距，否则后续字形会往回叠。
      const uiContext = this.getUIContext();
      const vpScale = uiContext.vp2px(1);
      const spScale = uiContext.fp2px(1);
      const spaceBeforePx = Math.max(0, rule.letterSpacingBefore ?? 0) * vpScale;
      const spaceAfterPx = Math.max(0, rule.letterSpacingAfter ?? 0) * vpScale;
      const sizeOffsetPx = Math.round((rule.fontSizeOffset ?? 0) * spScale);
      // 上游把 400 当「不覆盖」：它是 View 读者的持久化默认值，
      // 当成显式覆盖会把正文粗体拉回常规（LegacyReaderStyleRangeMapper.kt:352-358）。
      const weight = rule.fontWeight ?? 400;
      const overrideWeight = weight === 400 ? 0 : weight;
      // 上游 italic 非空 Boolean，false 就是显式「不斜体」，两个方向都要覆盖。
      const overrideItalic = rule.isItalic === true ? 1 : -1;
      const families = this.highlightRuleFontFamilies(rule.fontPath);
      const hasBase = (rule.textColor ?? 0) !== 0 || (rule.bgColor ?? 0) !== 0 ||
        readerCanvasHighlightDecoration(rule.underlineMode) !== 0 || (rule.bgImage ?? '').length > 0 ||
        (rule.borderColor ?? 0) !== 0 || (rule.underlineSvgPath ?? '').length > 0;
      const hasType = families.length > 0 || sizeOffsetPx !== 0 || overrideWeight !== 0;
      const hasSpace = spaceBeforePx > 0 || spaceAfterPx > 0;
      if (!hasBase && !hasType && !hasSpace) {
        // 整条规则什么都没配（只剩 italic=false 的默认值），画出来也没有区别。
        continue;
      }
      const build = (from: number, to: number, withBefore: boolean,
        withAfter: boolean): ReaderCanvasStyleRange => {
        const item = new ReaderCanvasStyleRange();
        item.start = from;
        item.end = to;
        item.textColorArgb = rule.textColor ?? 0;
        item.backgroundArgb = rule.bgColor ?? 0;
        item.decoration = readerCanvasHighlightDecoration(rule.underlineMode);
        item.decorationArgb = rule.underlineColor ?? rule.textColor ?? 0;
        // 规则自带的下划线粗细/偏移（dp），画布按 vp 口径逐行手绘时用
        item.underlineWidthVp = rule.underlineWidth ?? 0;
        item.underlineOffsetVp = rule.underlineOffset ?? 0;
        // 自定义 SVG 下划线（mode 5）的路径串，空串表示没配
        item.underlineSvgPath = rule.underlineSvgPath ?? '';
        // 文字背景图（气泡图）：source/fit/scale 与九宫格四条切线、左右偏移
        item.bgImage = rule.bgImage ?? '';
        item.bgImageFit = rule.bgImageFit ?? 0;
        item.bgImageScale = rule.bgImageScale ?? 1;
        item.npLeft = rule.npLeft ?? 0.1;
        item.npRight = rule.npRight ?? 0.1;
        item.npTop = rule.npTop ?? 0.1;
        item.npBottom = rule.npBottom ?? 0.1;
        item.bgLengthOffsetLeft = rule.bgLengthOffsetLeft ?? 0;
        item.bgLengthOffsetRight = rule.bgLengthOffsetRight ?? 0;
        // 边框三件套是一个整体：颜色没给，粗细与圆角就不单独存在。
        item.borderColorArgb = rule.borderColor ?? 0;
        item.borderWidthPx = (rule.borderColor ?? 0) !== 0 ? (rule.borderWidth ?? 1) * vpScale : 0;
        item.borderRadiusPx = (rule.borderColor ?? 0) !== 0 ? (rule.borderRadius ?? 4) * vpScale : 0;
        // 字体替换与字号偏移（上游 spToPx，已按 fp 换算）
        item.fontFamilies = families;
        item.fontWeightValue = overrideWeight;
        item.italicOverride = overrideItalic;
        item.fontSizeOffsetPx = sizeOffsetPx;
        // 命中字距：只有首字带「字前距」、只有末字带「字后距」，
        // 段内一个字都不加——段内也加调的就是整段字号了。
        item.letterSpacingBeforePx = withBefore ? spaceBeforePx : 0;
        item.letterSpacingAfterPx = withAfter ? spaceAfterPx : 0;
        return item;
      };
      if (range.endExclusive - range.start <= 1) {
        // 单字命中：它既是首字也是末字，两边都让。
        list.push(build(range.start, range.endExclusive, true, true));
      } else {
        list.push(build(range.start, range.start + 1, true, false));
        if (range.start + 1 < range.endExclusive - 1) {
          list.push(build(range.start + 1, range.endExclusive - 1, false, false));
        }
        list.push(build(range.endExclusive - 1, range.endExclusive, false, true));
      }
    }
    const chapterIndex = this.getChapterIndex();
    for (let index = 0; index < this.markings.length; index++) {
      const marking = this.markings[index];
      if (marking === undefined || !marking.enabled || marking.chapterIndex !== chapterIndex) {
        continue;
      }
      if (marking.effect !== 'text') {
        continue;
      }
      // 划线「文字颜色」：底色与下划线由 buildReaderCanvasMarkings 单独画，这里只管字色
      const item = new ReaderCanvasStyleRange();
      item.start = marking.chapterPosition;
      item.end = marking.endPosition;
      item.textColorArgb = readerCanvasArgb(marking.color, 0);
      list.push(item);
    }
    // 角色气泡：上游 LegacyReaderStyleRangeMapper.kt:97-162 castBubbleRanges。
    // 优先级 CAST_BUBBLE_PRIORITY = 20000 高于用户标记（10000+）与高亮规则（0..n），
    // 所以压在上面那些区间之后；朗读底色与搜索命中的字色由绘制期单独取色，
    // 仍然更靠后（上游在 resolvedColorArgb 里直接返回强调色）。
    this.appendCastBubbleRanges(list);
    // 批4：正在朗读的段落底色，取强调色（上游 resolvedColorArgb = accentColor）。
    // 半透明底色压在字形之下，跟随 onSpanChange 逐段移动。
    if (this.readAloudSpan.start >= 0 && this.readAloudSpan.end > this.readAloudSpan.start) {
      const spoken = new ReaderCanvasStyleRange();
      spoken.start = this.readAloudSpan.start;
      spoken.end = Math.min(this.readAloudSpan.end, this.localSemanticContent.length);
      spoken.backgroundArgb = readerCanvasArgb(this.textAccentColor, 0x22FFB1C8) & 0x3FFFFFFF;
      list.push(spoken);
    }
    // 当前搜索命中：上游把命中区间挂在页上（`ReaderPage.kt:371-374` 的
    // `searchStart`/`searchEndInclusive`，由 `ReadBookController.kt:881-891` 从
    // 搜索选区的 anchor/focus 注入），绘制时 `ReaderCanvasSurface.kt:2996-2997`
    // 的 `resolvedColorArgb` 让命中文字取强调色——不是铺底色。
    const searchHit = this.searchNavItems[this.searchNavIndex];
    if (searchHit !== undefined && searchHit.chapterIndex === this.getChapterIndex() &&
      searchHit.matchLength > 0) {
      const hit = new ReaderCanvasStyleRange();
      hit.start = Math.max(0, searchHit.position);
      hit.end = Math.min(this.localSemanticContent.length, hit.start + searchHit.matchLength);
      hit.textColorArgb = readerCanvasArgb(this.textAccentColor, 0xFFFF4D55);
      if (hit.end > hit.start) {
        list.push(hit);
      }
    }
    this.canvasHighlightSignature = signature;
    this.canvasHighlights = list;
    return list;
  }

  /**
   * 角色气泡（上游 `LegacyReaderStyleRangeMapper.kt:97-162 castBubbleRanges`）：
   * 把每一句被引号包住、且这句的说话角色配了气泡样式的文字，展开成样式区间。
   *
   * 与上游逐条对齐的四点：
   * 1. 引号序号是**章级**的——tracker 从章首一路喂下来，`lastClosedSpan` 给的是
   *    刚闭合那一句在「本章已喂入字符流」里的绝对起止，减去本段起点才是段内下标。
   * 2. 跨段引号跳过：`start < 0` 说明这句从上一段就开了，归属由上一段决定。
   * 3. 只有句首那个 `<<名字（池）>>` 标记决定归属；没有标记的句子不套气泡。
   * 4. 首字带「字前距」、末字带「字后距」，段内不加——与高亮规则同一套口径。
   */
  appendCastBubbleRanges(list: ReaderCanvasStyleRange[]): void {
    if (!this.castOptions.enabled || this.castOptions.bubbles.size === 0) {
      return;
    }
    // 上游把 `result`（本函数调用前的既有区间）当 existing 传进去，本函数产出的
    // 新区间不参与彼此的切段计算，所以这里先快照再收集，最后一次性并入。
    const existing: ReaderCanvasStyleRange[] = [];
    for (let index = 0; index < list.length; index++) {
      const range = list[index];
      if (range !== undefined) {
        existing.push(range);
      }
    }
    const out: ReaderCanvasStyleRange[] = [];
    const vpScale = this.getUIContext().vp2px(1);
    this.forEachCastBubbleQuote((bubble: CastBubbleStyle, from: number, to: number): void => {
      this.pushCastBubbleRanges(out, existing, bubble, from, to, vpScale);
    });
    for (let index = 0; index < out.length; index++) {
      const range = out[index];
      if (range !== undefined) {
        list.push(range);
      }
    }
  }

  /**
   * 逐句扫出「被引号包住、且说话角色配了气泡」的区间，把气泡样式与原文区间交给回调。
   * 两个消费者共用：绘制期要样式区间，分页期只要行高/字号偏移。
   */
  forEachCastBubbleQuote(
    visit: (bubble: CastBubbleStyle, from: number, to: number) => void): void {
    if (!this.castOptions.enabled || this.castOptions.bubbles.size === 0) {
      return;
    }
    const document = this.localSemanticDocument;
    if (document.paragraphs.length === 0) {
      return;
    }
    const tracker = new CastQuoteTracker();
    for (let paragraphIndex = 0; paragraphIndex < document.paragraphs.length; paragraphIndex++) {
      const paragraph = document.paragraphs[paragraphIndex];
      if (paragraph === undefined || paragraph.pageBreak || paragraph.richHtml) {
        continue;
      }
      for (let partIndex = 0; partIndex < paragraph.parts.length; partIndex++) {
        const part = paragraph.parts[partIndex];
        // 只扫正文文字：虚拟缩进不是原文、图片与配乐胶囊不含引号语义。
        if (part === undefined || part.kind !== 'text' || part.leadingIndent) {
          continue;
        }
        const text = part.value;
        if (text.length === 0) {
          continue;
        }
        const base = part.startPosition;
        const origin = tracker.fedCharacters;
        for (let index = 0; index < text.length; index++) {
          tracker.feed(text[index]);
          const closed = tracker.lastClosedSpan;
          if (closed === undefined) {
            continue;
          }
          const start = closed.start - origin;
          if (start < 0) {
            continue;
          }
          const endExclusive = closed.endExclusive - origin;
          if (endExclusive <= start || endExclusive > text.length) {
            continue;
          }
          const quoted = text.substring(start, endExclusive);
          const markers = CastMarkers.findMarkers(quoted);
          const owner = markers.length > 0 ? markers[0] : undefined;
          if (owner === undefined) {
            continue;
          }
          const bubble = this.castOptions.bubbles.get(owner.name);
          if (bubble === undefined) {
            continue;
          }
          visit(bubble, base + start, base + endExclusive);
        }
      }
    }
  }

  /**
   * 把一句角色气泡展开成若干样式区间（上游 `castBubbleRanges` 里的 cuts 循环）。
   * 切线取「句首 / 句尾 / 首字后 / 末字前 / 既有区间边界」，保证每个子段内
   * 「谁是底层样式」不变，`overriddenBy` 才能在段内保持一致。
   */
  pushCastBubbleRanges(out: ReaderCanvasStyleRange[], existing: ReaderCanvasStyleRange[],
    bubble: CastBubbleStyle, from: number, to: number, vpScale: number): void {
    const cuts: number[] = [from, to];
    if (to - from > 1) {
      cuts.push(from + 1);
      cuts.push(to - 1);
    }
    for (let index = 0; index < existing.length; index++) {
      const range = existing[index];
      if (range === undefined) {
        continue;
      }
      if (range.start > from && range.start < to) {
        cuts.push(range.start);
      }
      if (range.end > from && range.end < to) {
        cuts.push(range.end);
      }
    }
    cuts.sort((left: number, right: number): number => left - right);
    const points: number[] = [];
    for (let index = 0; index < cuts.length; index++) {
      const value = cuts[index];
      if (value === undefined) {
        continue;
      }
      if (points.length === 0 || points[points.length - 1] !== value) {
        points.push(value);
      }
    }
    for (let index = 0; index + 1 < points.length; index++) {
      const pieceStart = points[index];
      const pieceEnd = points[index + 1];
      if (pieceStart === undefined || pieceEnd === undefined || pieceEnd <= pieceStart) {
        continue;
      }
      const winner = this.castBubbleWinner(existing, pieceStart);
      const item = new ReaderCanvasStyleRange();
      item.start = pieceStart;
      item.end = pieceEnd;
      // 上游 overriddenBy：角色给了才覆盖，没给沿用底层那份（`base = winner ?: cast`）。
      item.textColorArgb = bubble.colorArgb !== 0 ? bubble.colorArgb : (winner?.textColorArgb ?? 0);
      item.backgroundArgb = bubble.backgroundArgb !== 0 ? bubble.backgroundArgb :
        (winner?.backgroundArgb ?? 0);
      item.bgImage = bubble.backgroundImage.length > 0 ? bubble.backgroundImage :
        (winner?.bgImage ?? '');
      item.bgImageFit = bubble.backgroundImage.length > 0 ? bubble.backgroundImageFit :
        (winner?.bgImageFit ?? 0);
      item.bgImageScale = bubble.backgroundImage.length > 0 ? bubble.backgroundImageScale :
        (winner?.bgImageScale ?? 1);
      item.npLeft = bubble.backgroundImage.length > 0 ? bubble.ninePatchLeft : (winner?.npLeft ?? 0.1);
      item.npRight = bubble.backgroundImage.length > 0 ? bubble.ninePatchRight : (winner?.npRight ?? 0.1);
      item.npTop = bubble.backgroundImage.length > 0 ? bubble.ninePatchTop : (winner?.npTop ?? 0.1);
      item.npBottom = bubble.backgroundImage.length > 0 ? bubble.ninePatchBottom :
        (winner?.npBottom ?? 0.1);
      item.bgLengthOffsetLeft = bubble.backgroundImage.length > 0 ? bubble.lengthOffsetLeftPx :
        (winner?.bgLengthOffsetLeft ?? 0);
      item.bgLengthOffsetRight = bubble.backgroundImage.length > 0 ? bubble.lengthOffsetRightPx :
        (winner?.bgLengthOffsetRight ?? 0);
      item.borderColorArgb = bubble.borderColorArgb !== 0 ? bubble.borderColorArgb :
        (winner?.borderColorArgb ?? 0);
      item.borderWidthPx = bubble.borderColorArgb !== 0 ? bubble.borderWidthPx :
        (winner?.borderWidthPx ?? 0);
      item.borderRadiusPx = bubble.borderColorArgb !== 0 ? bubble.borderRadiusPx :
        (winner?.borderRadiusPx ?? 0);
      item.decoration = bubble.underlineMode !== 0 ? readerCanvasHighlightDecoration(bubble.underlineMode) :
        (winner?.decoration ?? 0);
      item.decorationArgb = bubble.underlineMode !== 0 ? bubble.underlineColorArgb :
        (winner?.decorationArgb ?? 0);
      item.underlineWidthVp = bubble.underlineMode !== 0 ? bubble.underlineWidthVp :
        (winner?.underlineWidthVp ?? 0);
      item.underlineOffsetVp = bubble.underlineMode !== 0 ? bubble.underlineOffsetVp :
        (winner?.underlineOffsetVp ?? 0);
      // 字体：气泡配了字体路径才换，否则沿用底层。
      if (bubble.fontPath.length > 0) {
        item.fontFamilies = this.highlightRuleFontFamilies(bubble.fontPath);
      } else {
        item.fontFamilies = winner?.fontFamilies ?? [];
      }
      // 上游把 400 当「不覆盖」：它是 View 读者的持久化默认值。
      item.fontWeightValue = bubble.fontWeight !== 400 ? bubble.fontWeight :
        (winner?.fontWeightValue ?? 0);
      item.italicOverride = bubble.italicOverride !== 0 ? bubble.italicOverride :
        (winner?.italicOverride ?? 0);
      item.fontSizeOffsetPx = bubble.fontSizeOffsetPx !== 0 ? bubble.fontSizeOffsetPx :
        (winner?.fontSizeOffsetPx ?? 0);
      // 首字带字前距、末字带字后距；角色没配字距时沿用底层那份的首尾口径。
      const castOwnsSpacing = bubble.matchSpacingBeforePx > 0 || bubble.matchSpacingAfterPx > 0;
      const isHead = pieceStart === from;
      const isTail = pieceEnd === to;
      if (castOwnsSpacing) {
        item.letterSpacingBeforePx = isHead ? bubble.matchSpacingBeforePx : 0;
        item.letterSpacingAfterPx = isTail ? bubble.matchSpacingAfterPx : 0;
      } else {
        item.letterSpacingBeforePx = winner?.letterSpacingBeforePx ?? 0;
        item.letterSpacingAfterPx = winner?.letterSpacingAfterPx ?? 0;
      }
      item.underlineSvgPath = winner?.underlineSvgPath ?? '';
      out.push(item);
    }
  }

  /** 取「最后一个覆盖该位置」的区间当底层样式（本地数组顺序即优先级）。 */
  castBubbleWinner(existing: ReaderCanvasStyleRange[],
    position: number): ReaderCanvasStyleRange | undefined {
    let winner: ReaderCanvasStyleRange | undefined = undefined;
    for (let index = 0; index < existing.length; index++) {
      const range = existing[index];
      if (range === undefined) {
        continue;
      }
      if (range.start <= position && range.end > position) {
        winner = range;
      }
    }
    return winner;
  }

  readerCanvasPageBackgroundArgb(): number {
    // 有自定义背景图时画布不压底色（否则图片被盖住），由下层的 Image 兜底
    if (this.readerBackgroundImage.length > 0) {
      return 0x00000000;
    }
    return readerCanvasArgb(this.paperColor, 0xFFFFFFFF);
  }

  /**
   * 记下正文区的实测高度并驱动一次重排。
   * 页脚搬进画布后 Canvas 本身长高了 footerReserve，调用方已把那段扣掉再传进来，
   * 所以这里拿到的仍是「一页可分多少」的口径，不会因为多一条页脚就误判重排。
   */
  syncReaderCanvasBodyHeight(heightVp: number): void {
    // 注意：Area 的 width/height 本来就是 vp（与 toDimension 的口径一致），
    // 这里绝不能再 px2vp 一次，否则分页高度会被缩小约 2.75 倍、一页只剩几行。
    if (heightVp <= 0) {
      return;
    }
    // 标题已进画布、不再占用画布外的纵向空间，首页与其余页的画布高度是同一个，
    // 不需要再对首页特殊处理（旧实现在首页跳过，是因为标题在画布之上）。
    // 亚像素（0.x vp）的测量差是正常噪声，不值得整章重排一次；1.5vp 以上才是真差异。
    if (Math.abs(heightVp - this.readerCanvasBodyHeightVp) < 1.5) {
      return;
    }
    // 批 3 确认打点：区分「第二次 rebuild 来自画布高度同步」而非图片路径。
    console.info(`[ReaderBench] canvasHeightRebuild deltaVp=${(heightVp - this.readerCanvasBodyHeightVp).toFixed(1)}`);
    this.readerCanvasBodyHeightVp = heightVp;
    this.rebuildReaderPages();
  }

  paintReaderCanvas(): void {
    if (!this.readerCanvasReady) {
      return;
    }
    if (!this.canPaintReaderCanvas()) {
      return;
    }
    // 上游 ReaderCanvasSurface.kt:1610-1615：绘制前先过 forComposedWindow，
    // 组合窗口的当前页已是刚提交的目标页时清空转场，避免新页带旧位移入场。
    const windowTransition = ReaderPageTransitionPolicy.forComposedWindow(this.turnTransition,
      this.currentPageIndex, this.turnTargetPageIndex);
    const transforms = this.turnMode === ReaderTransitionMode.NONE
      ? new ReaderTransitionTransforms()
      : ReaderPageTransitionPolicy.transforms(this.turnMode, windowTransition,
        this.getUIContext().vp2px(Math.max(1, this.readerContentWidth)));
    const request = this.buildReaderCanvasRequest(transforms);
    const canvas = this.readerCanvasContext.canvas;
    this.readerCanvasRenderer.draw(canvas, request);
    this.readerCanvasContext.invalidate();
    // 回填把手位置：拖把手时要用它判断有没有抓到，以及把菜单挪到选区上下方。
    this.canvasHandleStartX = request.selectionStartX;
    this.canvasHandleStartY = request.selectionStartY;
    this.canvasHandleEndX = request.selectionEndX;
    this.canvasHandleEndY = request.selectionEndY;
    this.canvasHandleStartTopY = request.selectionStartTopY;
    this.canvasHandleEndTopY = request.selectionEndTopY;
    if (this.canvasSelectionMenuVisible) {
      this.refreshCanvasSelectionMenuAnchor(request);
    }
  }
}
