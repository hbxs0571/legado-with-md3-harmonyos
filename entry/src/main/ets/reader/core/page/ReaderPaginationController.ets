/**
 * 分页引擎（整书/相邻章/布局键/流式/合并）
 *
 * 从 `pages/ReaderPage.ets` 抽出（批12 拆分 ReaderPage，B 方案）。
 *
 * 搬迁纪律：方法体逐字照抄；页面侧的 `this.xxx` 由本类的同名访问器 / 转发方法解析，
 * 因此被搬方法体一行未改。
 */

import { AppLog } from '../../../lib/AppLog';
import { BOOK_TYPE_IMAGE, Book, bookHasType } from '../../../model/Book';
import { BookContentProcess } from '../../../model/BookContentProcess';
import { CAST_STYLE_PLACEHOLDER, CAST_STYLE_ROLE, CastCapsuleStyleStore } from '../../cast/CastCapsuleStyleStore';
import { CastCapsuleGeometry } from '../../cast/CastCapsuleGeometry';
import { CastMarkers, CastQuoteTracker } from '../../cast/CastMarkers';
import { CastProfileEntry, LocalReaderCastLayout, LocalReaderCastOptions } from '../../cast/CastLineLayout';
import { LocalReaderPage, LocalReaderPageUnderline, LocalReaderPaginator, LocalReaderTitleBlock } from '../../../pages/LocalReaderPaginator';
import { LocalReaderSizeOffset } from '../../../pages/LocalReaderPaginator';
import { LocalSemanticDocument } from '../../../data/model/LocalTextSemantics';
import { LocalTextSemantics } from '../../../data/model/LocalTextSemantics';
import { ReadAloudSettingsSnapshot } from '../../../data/repository/ReadAloudSettingsRepository';
import { ReaderCanvasRenderController } from '../canvas/ReaderCanvasRenderController.ets';
import { ReaderCanvasRenderer } from '../../ReaderCanvasSurface';
import { ReaderCanvasSelectionController } from '../canvas/ReaderCanvasSelectionController.ets';
import { ReaderCanvasWindow, ReaderScrollCrossing, ReaderScrollPolicy, ReaderScrollResult, ReaderTransitionTransforms } from '../../ReaderCanvasSurface';
import { ReaderChapterPageCache } from '../navigation/ReaderChapterPageCache';
import { ReaderHighlightRange, ReaderHighlightRule } from '../../../model/ReaderHighlightRule';
import { ReaderHighlightRuleEngine, ruleMatchesConfig } from '../../../data/model/ReaderHighlightRuleEngine';
import { ReaderInfoController } from '../info/ReaderInfoController.ets';
import { ReaderInfoSettings, ReaderPaddingSettings } from '../../../data/repository/ReaderSettingsRepository';
import { ReaderPaginationEnvironment, ReaderPaginationEnvironmentStore, ReaderPaginationSnapshotEntry, ReaderPaginationSnapshotStore } from '../../ReaderPaginationEnvironment';
import { ReaderProgressController } from './ReaderProgressController.ets';
import { ReaderTextLayoutStyle } from '../layout/ReaderTextLayoutEngine';
import { ReaderTitleLayoutController } from './ReaderTitleLayoutController.ets';
import { ReplaceRule } from '../../../model/ReplaceRule';
import { ReplaceRuleRepository } from '../../../data/repository/ReplaceRuleRepository';
import { appContainer } from '../../../di/AppContainer';
import { buildPaginationSnapshot } from '../navigation/ReaderChapterPaginationSnapshot';
import { canTurnNext, canTurnPrevious, chapterPosition, locateChapterPage, locateOrNull, missingAdjacentChapters, rebasePageIndex } from '../navigation/ReaderPageIdentity';
import { parseCastBubbleRule } from '../../../data/model/CastBubbleRuleParser';
import { readerCanvasArgb, readerTextGlyphCount } from '../style/ReaderCanvasStyleCodec';
import { readerColumnCount } from '../../../data/model/ReaderColumnMode';
import { window } from '@kit.ArkUI';

interface ReaderIntrinsicImageSize {
  width: number;
  height: number;
}

/**
 * 某一章的角色演出取数结果。
 *
 * 上游把这三样并进 `ReaderChapterInput`（`ReaderChapterInput.kt` 的 `castRenderHash`），
 * 每个章输入自带自己的一份；本地没有章输入对象，用一个轻量结构在按章取数时搬运。
 */
class ReaderCastResolution {
  chapterIndex: number = -1;
  labels: Map<number, string> = new Map<number, string>();
  scenes: Map<number, [string, string]> = new Map<number, [string, string]>();
  options: LocalReaderCastOptions = new LocalReaderCastOptions();
}

/**
 * 页面 struct 上被本簇方法引用的静态常量镜像（改名 ReaderPageStatics，
 * 避免与页面同名 struct 在类型空间冲突）。
 * struct 搬不走，但这些值是布局/标识常量，镜像后方法体只需把前缀换成本类名。
 */
class ReaderPageStatics {
  static readonly ADJACENT_REQUEST_TIMEOUT_MS: number = 1500;
  static readonly PAGINATION_DEBOUNCE_MILLIS: number = 16;
}

/** ReaderPaginationController 所需的宿主能力。页面侧用 struct 直接实现本接口。 */
export interface ReaderPaginationHost {
  // ---- 状态（页面 @State / @Prop / 字段的 get/set 桥）----
  getAdaptSpecialStyle(): boolean;
  getBgmScenes(): Map<number, [string, string]>;
  getBook(): Book;
  getCastLabels(): Map<number, string>;
  getCastOptions(): LocalReaderCastOptions;
  getCastStyleSignature(): number;
  getChapterTitle(): string;
  getContent(): string;
  getCurrentConfigName(): string;
  getCurrentPageIndex(): number;
  setCurrentPageIndex(next: number): void;
  getFontSize(): number;
  getFullBookPageCounts(): number[];
  setFullBookPageCounts(next: number[]): void;
  getFullBookPaginationReady(): boolean;
  setFullBookPaginationReady(next: boolean): void;
  getImageSizes(): Map<string, ReaderIntrinsicImageSize>;
  getInfoSettings(): ReaderInfoSettings;
  getLetterSpacing(): number;
  getLineSpacing(): number;
  getLocalReaderPages(): LocalReaderPage[];
  setLocalReaderPages(next: LocalReaderPage[]): void;
  getLocalSemanticContent(): string;
  setLocalSemanticContent(next: string): void;
  getPaddingSettings(): ReaderPaddingSettings;
  getParagraphIndent(): string;
  getParagraphSpacing(): number;
  getPendingBookmarkTargetPosition(): number;
  setPendingBookmarkTargetPosition(next: number): void;
  getReadAloudCapsuleSettings(): ReadAloudSettingsSnapshot;
  getReaderBodyFontFamily(): string;
  getReaderBottomJustifyGap(): number;
  setReaderBottomJustifyGap(next: number): void;
  getReaderContentRevision(): number;
  setReaderContentRevision(next: number): void;
  getReaderContentWidth(): number;
  getReaderHighlightRanges(): ReaderHighlightRange[];
  setReaderHighlightRanges(next: ReaderHighlightRange[]): void;
  getReaderHighlightRules(): ReaderHighlightRule[];
  getReaderNightMode(): boolean;
  getReplaceRules(): ReplaceRule[];
  getScrollOffset(): number;
  setScrollOffset(next: number): void;
  getStartPositionPending(): boolean;
  getSystemTypefaces(): number;
  getTextBottomJustify(): boolean;
  getTextFontPath(): string;
  getTextFullJustify(): boolean;
  getTitleFontPath(): string;
  getTitleMode(): number;
  getUseZhLayout(): boolean;
  getViewportHeight(): number;
  getChapterBoundaryContinuation(): boolean;
  setChapterBoundaryContinuation(next: boolean): void;
  getChapterHandoffPending(): boolean;
  setChapterHandoffPending(next: boolean): void;
  getChapterHandoffUpward(): boolean;
  setChapterHandoffUpward(next: boolean): void;
  getDeliveredAdjacentChapters(): Set<number>;
  setDeliveredAdjacentChapters(next: Set<number>): void;
  getFullBookPaginationGeneration(): number;
  setFullBookPaginationGeneration(next: number): void;
  getImageSizesRebuildPending(): boolean;
  setImageSizesRebuildPending(next: boolean): void;
  getLocalSemanticDocument(): LocalSemanticDocument;
  setLocalSemanticDocument(next: LocalSemanticDocument): void;
  getOnBookmarkTargetConsumed(): () => void;
  setOnBookmarkTargetConsumed(next: () => void): void;
  getOnRequestAdjacentChapter(): (chapterIndex: number) => void;
  setOnRequestAdjacentChapter(next: (chapterIndex: number) => void): void;
  getPaginationRebuildDelayMillis(): number;
  setPaginationRebuildDelayMillis(next: number): void;
  getPaginationRebuildTimer(): number;
  setPaginationRebuildTimer(next: number): void;
  getPendingAdjacentChapterAt(): Map<number, number>;
  setPendingAdjacentChapterAt(next: Map<number, number>): void;
  getPendingAdjacentChapters(): Set<number>;
  setPendingAdjacentChapters(next: Set<number>): void;
  getPendingChapterScrollVp(): number;
  setPendingChapterScrollVp(next: number): void;
  getReaderBottomJustifyLineHeight(): number;
  setReaderBottomJustifyLineHeight(next: number): void;
  getReaderBottomJustifyPageHeight(): number;
  setReaderBottomJustifyPageHeight(next: number): void;
  getReaderBottomJustifyTitleLines(): number;
  setReaderBottomJustifyTitleLines(next: number): void;
  getReaderCanvasBodyHeightVp(): number;
  setReaderCanvasBodyHeightVp(next: number): void;
  getReaderCanvasRenderControllerLogic(): ReaderCanvasRenderController;
  setReaderCanvasRenderControllerLogic(next: ReaderCanvasRenderController): void;
  getReaderCanvasRenderer(): ReaderCanvasRenderer;
  setReaderCanvasRenderer(next: ReaderCanvasRenderer): void;
  getReaderCanvasSelectionControllerLogic(): ReaderCanvasSelectionController;
  setReaderCanvasSelectionControllerLogic(next: ReaderCanvasSelectionController): void;
  getReaderSizeOffsets(): LocalReaderSizeOffset[];
  setReaderSizeOffsets(next: LocalReaderSizeOffset[]): void;
  getScrollDrivenHandoffChapter(): number;
  setScrollDrivenHandoffChapter(next: number): void;

  // ---- 页面动作 ----
  getUIContext(): UIContext;
  readonly readerInfoControllerLogic: ReaderInfoController;
  readonly readerProgressControllerLogic: ReaderProgressController;
  readonly readerTitleLayoutControllerLogic: ReaderTitleLayoutController;
  boundaryPlaceholderPage(text: string, chapterIndex: number): LocalReaderPage;
  buildReaderCastLayout(fontSize: number, options: LocalReaderCastOptions): LocalReaderCastLayout | undefined;
  buildReaderPageUnderline(): LocalReaderPageUnderline | undefined;
  buildReaderTextLayoutStyle(fontSize: number): ReaderTextLayoutStyle;
  calculateReaderBottomJustifyGap(pageHeight: number, lineHeight: number, titleReservedLines: number): number;
  canTurnToNext(): boolean;
  canTurnToPrevious(): boolean;
  contentFingerprint(text: string): string;
  currentChapterPageCount(): number;
  effectiveImageStyle(): string;
  effectivePageAnim(): number;
  fetchReaderCastOptions(chapterIndex: number, multiRoleCast: boolean, bgmAssign: boolean): Promise<ReaderCastResolution | undefined>;
  getBodyContentHeight(headerReserve: number, footerReserve: number): number;
  getBodyContentWidth(): number;
  getChapterCount(): number;
  getChapterIndex(): number;
  getFullBookPaginationLayoutKey(): string;
  getReaderLetterSpacingVp(fontSize: number): number;
  getReaderTextLetterSpacingWidth(value: string, fontSize: number): number;
  hasChapterPages(chapterIndex: number): boolean;
  loadImageSizesForDocument( document: LocalSemanticDocument, sizes: Map<string, ReaderIntrinsicImageSize> ): Promise<void>;
  notifyManualNavigation(): void;
  prefetchReaderCanvasWindow(): void;
  prefetchReaderCastAvatars(): void;
  refreshReaderFontFamilies(): void;
  resolveImageAlignment(): number;
  resolveReaderColumnCount(): number;
  syncProgressIndexFromPosition(): void;
  usesCanvasScroll(): boolean;
}

/** 分页引擎（整书/相邻章/布局键/流式/合并） 逻辑。构造时接管宿主引用。 */
export class ReaderPaginationController {
  private host: ReaderPaginationHost;

  private fullBookPaginationKey: string = '';
  private paginationStreamToken: number = 0;
  private paginationUsesImagePlaceholder: boolean = false;

  constructor(host: ReaderPaginationHost) {
    this.host = host;
  }

  // ===== 访问器：把页面侧 get/set 桥成「像字段一样」的成员 =====

  get adaptSpecialStyle(): boolean {
    return this.host.getAdaptSpecialStyle();
  }

  get bgmScenes(): Map<number, [string, string]> {
    return this.host.getBgmScenes();
  }

  get book(): Book {
    return this.host.getBook();
  }

  get castLabels(): Map<number, string> {
    return this.host.getCastLabels();
  }

  get castOptions(): LocalReaderCastOptions {
    return this.host.getCastOptions();
  }

  get castStyleSignature(): number {
    return this.host.getCastStyleSignature();
  }

  get chapterTitle(): string {
    return this.host.getChapterTitle();
  }

  get content(): string {
    return this.host.getContent();
  }

  get currentConfigName(): string {
    return this.host.getCurrentConfigName();
  }

  get currentPageIndex(): number {
    return this.host.getCurrentPageIndex();
  }

  set currentPageIndex(next: number) {
    this.host.setCurrentPageIndex(next);
  }

  get fontSize(): number {
    return this.host.getFontSize();
  }

  get fullBookPageCounts(): number[] {
    return this.host.getFullBookPageCounts();
  }

  set fullBookPageCounts(next: number[]) {
    this.host.setFullBookPageCounts(next);
  }

  get fullBookPaginationReady(): boolean {
    return this.host.getFullBookPaginationReady();
  }

  set fullBookPaginationReady(next: boolean) {
    this.host.setFullBookPaginationReady(next);
  }

  get imageSizes(): Map<string, ReaderIntrinsicImageSize> {
    return this.host.getImageSizes();
  }

  get infoSettings(): ReaderInfoSettings {
    return this.host.getInfoSettings();
  }

  get letterSpacing(): number {
    return this.host.getLetterSpacing();
  }

  get lineSpacing(): number {
    return this.host.getLineSpacing();
  }

  get localReaderPages(): LocalReaderPage[] {
    return this.host.getLocalReaderPages();
  }

  set localReaderPages(next: LocalReaderPage[]) {
    this.host.setLocalReaderPages(next);
  }

  get localSemanticContent(): string {
    return this.host.getLocalSemanticContent();
  }

  set localSemanticContent(next: string) {
    this.host.setLocalSemanticContent(next);
  }

  get paddingSettings(): ReaderPaddingSettings {
    return this.host.getPaddingSettings();
  }

  get paragraphIndent(): string {
    return this.host.getParagraphIndent();
  }

  get paragraphSpacing(): number {
    return this.host.getParagraphSpacing();
  }

  get pendingBookmarkTargetPosition(): number {
    return this.host.getPendingBookmarkTargetPosition();
  }

  set pendingBookmarkTargetPosition(next: number) {
    this.host.setPendingBookmarkTargetPosition(next);
  }

  get readAloudCapsuleSettings(): ReadAloudSettingsSnapshot {
    return this.host.getReadAloudCapsuleSettings();
  }

  get readerBodyFontFamily(): string {
    return this.host.getReaderBodyFontFamily();
  }

  get readerBottomJustifyGap(): number {
    return this.host.getReaderBottomJustifyGap();
  }

  set readerBottomJustifyGap(next: number) {
    this.host.setReaderBottomJustifyGap(next);
  }

  get readerContentRevision(): number {
    return this.host.getReaderContentRevision();
  }

  set readerContentRevision(next: number) {
    this.host.setReaderContentRevision(next);
  }

  get readerContentWidth(): number {
    return this.host.getReaderContentWidth();
  }

  get readerHighlightRanges(): ReaderHighlightRange[] {
    return this.host.getReaderHighlightRanges();
  }

  set readerHighlightRanges(next: ReaderHighlightRange[]) {
    this.host.setReaderHighlightRanges(next);
  }

  get readerHighlightRules(): ReaderHighlightRule[] {
    return this.host.getReaderHighlightRules();
  }

  get readerNightMode(): boolean {
    return this.host.getReaderNightMode();
  }

  get replaceRules(): ReplaceRule[] {
    return this.host.getReplaceRules();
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

  get systemTypefaces(): number {
    return this.host.getSystemTypefaces();
  }

  get textBottomJustify(): boolean {
    return this.host.getTextBottomJustify();
  }

  get textFontPath(): string {
    return this.host.getTextFontPath();
  }

  get textFullJustify(): boolean {
    return this.host.getTextFullJustify();
  }

  get titleFontPath(): string {
    return this.host.getTitleFontPath();
  }

  get titleMode(): number {
    return this.host.getTitleMode();
  }

  get useZhLayout(): boolean {
    return this.host.getUseZhLayout();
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

  get chapterHandoffPending(): boolean {
    return this.host.getChapterHandoffPending();
  }

  set chapterHandoffPending(next: boolean) {
    this.host.setChapterHandoffPending(next);
  }

  get chapterHandoffUpward(): boolean {
    return this.host.getChapterHandoffUpward();
  }

  set chapterHandoffUpward(next: boolean) {
    this.host.setChapterHandoffUpward(next);
  }

  get deliveredAdjacentChapters(): Set<number> {
    return this.host.getDeliveredAdjacentChapters();
  }

  set deliveredAdjacentChapters(next: Set<number>) {
    this.host.setDeliveredAdjacentChapters(next);
  }

  get fullBookPaginationGeneration(): number {
    return this.host.getFullBookPaginationGeneration();
  }

  set fullBookPaginationGeneration(next: number) {
    this.host.setFullBookPaginationGeneration(next);
  }

  get imageSizesRebuildPending(): boolean {
    return this.host.getImageSizesRebuildPending();
  }

  set imageSizesRebuildPending(next: boolean) {
    this.host.setImageSizesRebuildPending(next);
  }

  get localSemanticDocument(): LocalSemanticDocument {
    return this.host.getLocalSemanticDocument();
  }

  set localSemanticDocument(next: LocalSemanticDocument) {
    this.host.setLocalSemanticDocument(next);
  }

  get onBookmarkTargetConsumed(): () => void {
    return this.host.getOnBookmarkTargetConsumed();
  }

  set onBookmarkTargetConsumed(next: () => void) {
    this.host.setOnBookmarkTargetConsumed(next);
  }

  get onRequestAdjacentChapter(): (chapterIndex: number) => void {
    return this.host.getOnRequestAdjacentChapter();
  }

  set onRequestAdjacentChapter(next: (chapterIndex: number) => void) {
    this.host.setOnRequestAdjacentChapter(next);
  }

  get paginationRebuildDelayMillis(): number {
    return this.host.getPaginationRebuildDelayMillis();
  }

  set paginationRebuildDelayMillis(next: number) {
    this.host.setPaginationRebuildDelayMillis(next);
  }

  get paginationRebuildTimer(): number {
    return this.host.getPaginationRebuildTimer();
  }

  set paginationRebuildTimer(next: number) {
    this.host.setPaginationRebuildTimer(next);
  }

  get pendingAdjacentChapterAt(): Map<number, number> {
    return this.host.getPendingAdjacentChapterAt();
  }

  set pendingAdjacentChapterAt(next: Map<number, number>) {
    this.host.setPendingAdjacentChapterAt(next);
  }

  get pendingAdjacentChapters(): Set<number> {
    return this.host.getPendingAdjacentChapters();
  }

  set pendingAdjacentChapters(next: Set<number>) {
    this.host.setPendingAdjacentChapters(next);
  }

  get pendingChapterScrollVp(): number {
    return this.host.getPendingChapterScrollVp();
  }

  set pendingChapterScrollVp(next: number) {
    this.host.setPendingChapterScrollVp(next);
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

  get readerSizeOffsets(): LocalReaderSizeOffset[] {
    return this.host.getReaderSizeOffsets();
  }

  set readerSizeOffsets(next: LocalReaderSizeOffset[]) {
    this.host.setReaderSizeOffsets(next);
  }

  get scrollDrivenHandoffChapter(): number {
    return this.host.getScrollDrivenHandoffChapter();
  }

  set scrollDrivenHandoffChapter(next: number) {
    this.host.setScrollDrivenHandoffChapter(next);
  }

  getUIContext(): UIContext {
    return this.host.getUIContext();
  }

  get readerInfoControllerLogic(): ReaderInfoController {
    return this.host.readerInfoControllerLogic;
  }

  get readerProgressControllerLogic(): ReaderProgressController {
    return this.host.readerProgressControllerLogic;
  }

  get readerTitleLayoutControllerLogic(): ReaderTitleLayoutController {
    return this.host.readerTitleLayoutControllerLogic;
  }

  // ===== 簇外页面方法的同名转发（方法体因此不用改） =====

  boundaryPlaceholderPage(text: string, chapterIndex: number): LocalReaderPage {
    return this.host.boundaryPlaceholderPage(text, chapterIndex);
  }

  buildReaderCastLayout(fontSize: number, options: LocalReaderCastOptions = this.castOptions): LocalReaderCastLayout | undefined {
    return this.host.buildReaderCastLayout(fontSize, options);
  }

  buildReaderPageUnderline(): LocalReaderPageUnderline | undefined {
    return this.host.buildReaderPageUnderline();
  }

  buildReaderTextLayoutStyle(fontSize: number): ReaderTextLayoutStyle {
    return this.host.buildReaderTextLayoutStyle(fontSize);
  }

  calculateReaderBottomJustifyGap(pageHeight: number, lineHeight: number, titleReservedLines: number): number {
    return this.host.calculateReaderBottomJustifyGap(pageHeight, lineHeight, titleReservedLines);
  }

  canTurnToNext(): boolean {
    return this.host.canTurnToNext();
  }

  canTurnToPrevious(): boolean {
    return this.host.canTurnToPrevious();
  }

  contentFingerprint(text: string): string {
    return this.host.contentFingerprint(text);
  }

  currentChapterPageCount(): number {
    return this.host.currentChapterPageCount();
  }

  effectiveImageStyle(): string {
    return this.host.effectiveImageStyle();
  }

  effectivePageAnim(): number {
    return this.host.effectivePageAnim();
  }

  fetchReaderCastOptions(chapterIndex: number, multiRoleCast: boolean, bgmAssign: boolean): Promise<ReaderCastResolution | undefined> {
    return this.host.fetchReaderCastOptions(chapterIndex, multiRoleCast, bgmAssign);
  }

  getBodyContentHeight(headerReserve: number, footerReserve: number): number {
    return this.host.getBodyContentHeight(headerReserve, footerReserve);
  }

  getBodyContentWidth(): number {
    return this.host.getBodyContentWidth();
  }

  getChapterCount(): number {
    return this.host.getChapterCount();
  }

  getChapterIndex(): number {
    return this.host.getChapterIndex();
  }

  getFullBookPaginationLayoutKey(): string {
    return this.host.getFullBookPaginationLayoutKey();
  }

  getReaderLetterSpacingVp(fontSize: number): number {
    return this.host.getReaderLetterSpacingVp(fontSize);
  }

  getReaderTextLetterSpacingWidth(value: string, fontSize: number): number {
    return this.host.getReaderTextLetterSpacingWidth(value, fontSize);
  }

  hasChapterPages(chapterIndex: number): boolean {
    return this.host.hasChapterPages(chapterIndex);
  }

  loadImageSizesForDocument( document: LocalSemanticDocument, sizes: Map<string, ReaderIntrinsicImageSize> ): Promise<void> {
    return this.host.loadImageSizesForDocument(document, sizes);
  }

  notifyManualNavigation(): void {
    this.host.notifyManualNavigation();
  }

  prefetchReaderCanvasWindow(): void {
    this.host.prefetchReaderCanvasWindow();
  }

  prefetchReaderCastAvatars(): void {
    this.host.prefetchReaderCastAvatars();
  }

  refreshReaderFontFamilies(): void {
    this.host.refreshReaderFontFamilies();
  }

  resolveImageAlignment(): number {
    return this.host.resolveImageAlignment();
  }

  resolveReaderColumnCount(): number {
    return this.host.resolveReaderColumnCount();
  }

  syncProgressIndexFromPosition(): void {
    this.host.syncProgressIndexFromPosition();
  }

  usesCanvasScroll(): boolean {
    return this.host.usesCanvasScroll();
  }

  // ===== 以下方法体逐字照抄自 ReaderPage.ets =====

  /**
   * 把已排好的整章页装进阅读页（#1013 从 `rebuildReaderPages` 原样抽出）。
   *
   * 抽出来的唯一目的是让流式分页（`startReaderPaginationStreaming`）在整章排完后
   * 复用同一段落位逻辑——同步路径与流式路径的落点必须一模一样，抄第二份必然走偏。
   * 段内代码逐字节搬运，只把 `paginatedPages` / `cachedPages` / `paginationCacheKey` /
   * `onlyImageSizesChanged` / `pageHeight` / `lineHeight` 改成形参。
   *
   * @returns 定位段的起始时间戳，供调用方的 `[ReaderBench]` 计时日志续算。
   */
  applyReaderPages(paginatedPages: LocalReaderPage[],
    cachedPages: LocalReaderPage[] | undefined, paginationCacheKey: string,
    onlyImageSizesChanged: boolean, pageHeight: number, lineHeight: number): number {
    const context = this.getUIContext();
    const nextPages: LocalReaderPage[] = [];
    for (let pageIndex = 0; pageIndex < paginatedPages.length; pageIndex++) {
      const page = paginatedPages[pageIndex];
      if (page !== undefined) { nextPages.push(page); }
    }
    // 批5：本章页表排好后留一份内存快照（最多 3 章），换回同章且布局键未变时直接复用。
    if (cachedPages === undefined && nextPages.length > 0) {
      ReaderChapterPageCache.put(paginationCacheKey, nextPages);
    }
    // 页层批次 4：拼跨章窗口页表（当前章 ±1 章 + 当前章新排页），
    // 邻章页来自换章时保留的旧页；后续定位一律在窗口表上按页身份查下标。
    const chapterIndex = this.getChapterIndex();
    const mergedPages = this.mergeChapterPages(nextPages, chapterIndex);
    // 页层批次 4：还没排出来的那一侧补一张占位页进页表，让手指不抬也能滚过去。
    this.insertBoundaryPlaceholders(mergedPages, chapterIndex);
    const positionStartedAt = Date.now();
    const percentPosition = Math.round(this.localSemanticContent.length * (this.book.chapterProgress ?? 0) / 100);
    let targetPosition = percentPosition;
    if (this.pendingBookmarkTargetPosition >= 0) {
      targetPosition = this.pendingBookmarkTargetPosition;
    } else if (this.startPositionPending) {
      targetPosition = 0;
    } else {
      // 阅读位置只有一套语义：durChapterPos 存字符坐标，渲染前换算一次。
      // 旧的 readerPositionVersion 已随迁移删除，存量位置在搬迁时折进了 durChapterPos。
      const savedPosition = Math.max(0, this.book.androidCharacterPosition ?? 0);
      if (savedPosition > 0) {
        targetPosition = LocalTextSemantics.toRenderPosition(this.localSemanticDocument, savedPosition);
      }
    }
    // 阅读位置 0% 落本章第一页——单图模式下第一页是标题页，
    // 不能被 startPosition 比较跳过（标题页与正文首页的 startPosition 都是 0）。
    // 页层批次 4：滚动模式下「重排不能动阅读位置」。
    //
    // 滚动模式的权威位置是 `currentPageIndex + scrollOffset`（每帧由手势直接改），
    // 而下面按 `book.androidCharacterPosition` 的定位走的是**宿主回传的进度**，
    // 那条链路有 250ms 节流（`updateProgress`），天然比手势滞后。只要滚动途中发生
    // 一次重排（图片尺寸异步到达、`displayChapterTitle` 定稿、正文区尺寸变化都会触发），
    // 就会拿几百毫秒前的旧字符坐标把画面拽回上一页——用户看到的就是「页码在一张
    // 之内来回跳几次才真正翻过去」。
    //
    // 所以滚动模式在没有外部跳转意图时一律按页身份保持当前页；一旦有书签跳转、
    // 章首待处理、换章交接，仍走下面那套按目标位置的定位。
    const previousPage = this.localReaderPages[this.currentPageIndex];
    // 滚动驱动换章：位置已经由 `currentPageIndex` 表达（用户就是这么滚进来的），
    // 重建后必须按页身份接回同一页，否则会落回新章首页，视觉上倒跳。
    // 标记存章号：从「滚进邻章页」到「宿主把该章正文送到」之间可能还夹着几次
    // 仍是旧章的重建，那几次也必须按页身份守住位置，不能把下标拽回旧章。
    const previousPageChapter = previousPage?.chapterIndex ?? 0;
    // 外部跳转意图（书签跳转、章首待处理）拥有位置决定权，滚动驱动标记让位。
    // 标记**不在正文送达后立刻清**：换章之后还会夹着若干次重排（图片尺寸到达、
    // 正文区尺寸变化），那几次也必须守住位置，否则每一次都会按宿主回传的整章
    // 百分比把画面拽回去——设备上的「回跳」就是这么来的。真正的清零点有三个：
    // 换书（`onBookChanged`）、滚进别的一章（下面按章号改写）、外部跳转意图（这里）。
    if (this.scrollDrivenHandoffChapter >= 0 &&
      (this.pendingBookmarkTargetPosition >= 0 || this.startPositionPending)) {
      this.scrollDrivenHandoffChapter = -1;
    }
    const scrollDrivenHandoff = this.usesCanvasScroll() && this.scrollDrivenHandoffChapter >= 0 &&
      previousPage !== undefined && previousPageChapter === this.scrollDrivenHandoffChapter;
    const keepScrollPosition = this.usesCanvasScroll() &&
      this.pendingBookmarkTargetPosition < 0 && !this.startPositionPending &&
      previousPage !== undefined &&
      (scrollDrivenHandoff ||
        (previousPageChapter === chapterIndex &&
          !this.chapterHandoffPending && !this.chapterBoundaryContinuation));
    let pageIndex = keepScrollPosition
      ? rebasePageIndex(mergedPages, previousPage?.chapterIndex ?? 0, previousPage?.pageIndex ?? 0)
      : -1;
    if (pageIndex < 0) {
      pageIndex = locateChapterPage(mergedPages, chapterIndex, 0);
      if (targetPosition > 0) {
        const located = locateOrNull(mergedPages, chapterIndex, targetPosition);
        if (located >= 0) { pageIndex = located; }
      }
    }
    // 页表插入 / 删除 / 换章后旧下标失效：定位没命中时按旧页身份重查一次
    // （`rebasePageIndex`，`ReaderPageNavigator.kt:32-33`），仍找不到才落章首。
    if (pageIndex < 0) {
      const rebased = previousPage === undefined ? -1
        : rebasePageIndex(mergedPages, previousPage.chapterIndex ?? 0, previousPage.pageIndex ?? 0);
      pageIndex = rebased >= 0 ? rebased : 0;
    }
    // KI-REL1：向上翻章时落到新章最后一页，与上游「往回翻落章末」一致
    // （ReadBookController.kt:1387-1389 注释：往回翻时邻章排好的页直接接上）。
    // `locateChapterPage` 内部 coerceIn，传窗口表长度即钳到本章末页。
    const isChapterHandoff = this.chapterHandoffPending;
    if (this.chapterHandoffUpward && this.pendingBookmarkTargetPosition < 0 && !this.startPositionPending) {
      const last = locateChapterPage(mergedPages, chapterIndex, mergedPages.length);
      if (last >= 0) { pageIndex = last; }
    }
    this.chapterHandoffUpward = false;
    this.chapterHandoffPending = false;
    this.localReaderPages = mergedPages;
    this.currentPageIndex = pageIndex;
    // KI-REL1：换章后滚动偏移归零。连续滚动的偏移是「当前页之前的页高之和 + 页内偏移」，
    // 页表换了之后旧偏移对新章没有意义，不清掉新章一开篇就停在中间。
    // 但滚动到章界触发的交接是例外：越界那点余量本来就是「该往新章推多远」，
    // 归零等于把手指还没抬起的位移丢掉，用户就得松手重滑（对齐上游直接续写 scrollOffset）。
    if (!this.usesCanvasScroll()) {
      this.scrollOffset = 0;
    } else if (scrollDrivenHandoff) {
      // 滚动驱动换章：`currentPageIndex` 已经指到邻章那一页，`scrollOffset` 也是
      // 相对那一页顶边的真实位移，两者一起构成用户看到的位置。这里**什么都不动**，
      // 重建后画面就停在原处——这是「首尾相连」的关键。
      console.info(`[ReaderBench] scrollDriven land pageIdx=${this.currentPageIndex} ` +
        `scrollOffset=${this.scrollOffset}`);
    } else if (isChapterHandoff || this.chapterBoundaryContinuation) {
      // 落点是新章某页，余量必须钳在「这一页自己能滚的范围」内。快速甩动时
      // 一帧的 delta 可能比整页还高，不钳就会滚过页底露出空白（此时页表里没有
      // 下一页可接，因为 localReaderPages 只装本章）。
      const landingPage = this.localReaderPages[this.currentPageIndex];
      if (landingPage !== undefined) {
        const landingRequest = this.readerCanvasRenderControllerLogic.buildReaderCanvasRequest(new ReaderTransitionTransforms());
        const landingExtent = this.readerCanvasRenderer.pageScrollExtent(
          landingPage, this.currentPageIndex, landingRequest);
        // pageScrollExtent 按 layout.vpScale 算的是 px，余量存的是 vp；
        // 不换算就把 px 当 vp 钳会让钳位形同虚设，快速甩动时越过页底露白。
        const landingExtentVp = context.px2vp(landingExtent);
        // 余量已是「相对落点页顶边的位移」：向下换章为负（落在新页偏下），
        // 向上换章也为负（落在上一页偏下），两端都钳在 `[-landingExtentVp, 0]`。
        this.scrollOffset = Math.max(-landingExtentVp, Math.min(0, this.pendingChapterScrollVp));
      }
      console.info(`[ReaderBench] handoff landed scrollOffset=${this.scrollOffset} pending=${this.pendingChapterScrollVp}`);
    }
    this.pendingChapterScrollVp = 0;
    this.chapterBoundaryContinuation = false;
    this.readerBottomJustifyPageHeight = pageHeight;
    this.readerBottomJustifyLineHeight = lineHeight;
    // 标题已进块流、算进页容量，底部对齐不再需要额外扣掉标题预留。
    this.readerBottomJustifyTitleLines = 0;
    this.readerBottomJustifyGap = this.calculateReaderBottomJustifyGap(pageHeight, lineHeight, 0);
    // 排版结果变了，画布要按新页重画，并把四页窗口里会用到的图先解进缓存。
    // 上游 ReaderCanvasSurface.kt:414-430 在翻页前就把 current/next/previous/nextPlus 的图全部预载，
    // 注释原文「翻页前先把 LRU 解好，绘制期直读必然命中，新页就不会出现『有字无气泡』的那一两帧」。
    this.readerCanvasRenderer.clearParagraphs();
    this.prefetchReaderCanvasWindow();
    this.readerCanvasRenderControllerLogic.paintReaderCanvas();
    // 页层批次 4：本章页表已就位，看看邻章页齐不齐；缺哪侧就向宿主开口要一章。
    // 放在 paintReaderCanvas 之后：预读是纯副作用，不能挡住本帧的重绘。
    this.prefetchAdjacentChapters();
    return positionStartedAt;
  }

  rebuildReaderPages(forceProgressCommit: boolean = false,
    onlyImageSizesChanged: boolean = false): void {
    const startedAt = Date.now();
    // P3-E：在线书 isLocal=false，但同样要走画布排版；这里只看视口是否就绪，
    // 不再以 isLocal 拒绝（原移植把 isLocal 当成「能否排版」，上游并无此约束）。
    if (this.readerContentWidth <= 0 || this.viewportHeight <= 0) {
      // KI-REL1：换章交接期间不清空页表。上游任何时刻都有 pages.current
      // （`ReaderCanvasSurface.kt:254` 的 `pages.current ?: return` 只是「没有就不画」），
      // 本地若在这里清空，视口一时为 0 就会让画布整屏空白——那正是闪烁。
      // 保留上一章的页当过渡帧，等视口就绪后这次重排会重跑并整表替换。
      if (!this.chapterHandoffPending) {
        // 页层批次 4：整窗清空——`localReaderPages` 是跨章窗口表，
        // 换书 / 非交接的早返回要把邻章缓存页一并丢弃，并把页表内下标归位，
        // 否则旧下标会落在新页表之外的空位上。
        this.localReaderPages = [];
        this.currentPageIndex = 0;
        this.readerBottomJustifyGap = 0;
      }
      // 视口还没就绪就早退，这帧不排页；交接进行中余量要留到下一次重排消费。
      if (!this.chapterBoundaryContinuation) { this.pendingChapterScrollVp = 0; }
      return;
    }
    const context = this.getUIContext();
    const measureUtils = context.getMeasureUtils();
    // 字号直接取设置值，与上游 `LegacyReaderPaginationStyleFactory.kt:34` 一致（无放大系数）。
    const fontSize = this.fontSize;
    const width = this.getBodyContentWidth();
    const baseLineHeight = appContainer().readerFont.measureLineHeight(context, this.readerBodyFontFamily, fontSize);
    const lineHeight = Math.max(1, baseLineHeight * this.lineSpacing / 10);
    const infoHeaderReserve = this.readerInfoControllerLogic.isReaderHeaderVisible() ? this.readerInfoControllerLogic.getReaderInfoReserve(true) : 0;
    const infoFooterReserve = this.readerInfoControllerLogic.isReaderFooterVisible() ? this.readerInfoControllerLogic.getReaderInfoReserve(false) : 0;
    const formulaPageHeight = this.getBodyContentHeight(infoHeaderReserve, infoFooterReserve);
    // 画布实测高度优先：公式算的预留比实际占位小，只用公式会让最后一行被画布下边缘裁掉。
    const pageHeight = this.readerCanvasBodyHeightVp > 0
      ? Math.max(lineHeight, Math.min(formulaPageHeight, this.readerCanvasBodyHeightVp))
      : Math.max(lineHeight, formulaPageHeight);
    // Android 段距范围为 0–20，每一档按行高的十分之一计算。
    const paragraphSpacing = baseLineHeight * this.paragraphSpacing / 10;
    // 朗读会话的排版环境（上游 `ReadBook.paginationEnvironment`）：把本轮实测的字号 /
    // 行高 / 页高 / 段距与一个分页闭包登记到进程级壳，供
    // `ReadAloudBookSession.prepareChapter()` 在阅读页不在前台时按同一套参数排版。
    // 参数直接捕获上面这几个 const，保证与内联分页逐项同参，不另算一遍。
    this.registerReaderPaginationEnvironment(width, pageHeight, lineHeight, paragraphSpacing,
      fontSize, infoHeaderReserve, infoFooterReserve);
    // 只有图片尺寸到齐时，语义解析与高亮匹配的输入完全没变，直接复用上一轮结果。
    // 复用的前提是上一轮真的解析过（paragraphs 非空），否则退回全量。
    const semanticsStartedAt = Date.now();
    const reuseSemantic = onlyImageSizesChanged && this.localSemanticDocument.paragraphs.length > 0;
    const document = reuseSemantic
      ? this.localSemanticDocument
      : LocalTextSemantics.parse(this.content, this.paragraphIndent, this.adaptSpecialStyle,
        this.castLabels, this.bgmScenes);
    if (!reuseSemantic) {
      this.localSemanticContent = document.content;
      const nextRanges = ReaderHighlightRuleEngine.findBodyRanges(
        document.content, this.readerHighlightRules, this.currentConfigName);
      if (nextRanges.length !== this.readerHighlightRanges.length) {
        this.readerContentRevision++;
      }
      this.readerHighlightRanges = nextRanges;
      this.readerSizeOffsets = this.readerCanvasRenderControllerLogic.buildReaderSizeOffsets();
      this.localSemanticDocument = document;
    }
    // 图片尺寸是异步量的，开书那一两秒里通常还没到齐。
    // 旧实现只要有一张缺尺寸就整章分页作废、退回「整章滚动」，等尺寸到了再切回分页，
    // 带图章节因此要经历两轮排版切换。上游 ReaderChapterBlockMeasurer.kt:457-462 的处理是
    // `placeholderExtent = lineHeight.coerceAtLeast(1f)`，用行高做正方形占位继续排版，
    // 尺寸到达后再按新尺寸重排一次——排版只有一套，切换时不会整页跳。
    const paginationImageSizes = new Map<string, ReaderIntrinsicImageSize>(this.imageSizes);
    const placeholderExtent = Math.max(1, lineHeight);
    let placeholderUsed = false;
    for (let paragraphIndex = 0; paragraphIndex < document.paragraphs.length; paragraphIndex++) {
      const paragraph = document.paragraphs[paragraphIndex];
      if (paragraph === undefined) { continue; }
      for (let partIndex = 0; partIndex < paragraph.parts.length; partIndex++) {
        const part = paragraph.parts[partIndex];
        if (part?.kind === 'image' && !paginationImageSizes.has(part.value)) {
          paginationImageSizes.set(part.value, { width: placeholderExtent, height: placeholderExtent });
          placeholderUsed = true;
        }
      }
    }
    this.paginationUsesImagePlaceholder = placeholderUsed;
    // 章标题进块流（上游标题是带 `isTitle` 的普通文本块，`ReaderPaginator.kt:1112-1116`）。
    // 标题不再是「首屏预留几行」——预留会让标题脱离排版流，滚动模式下不跟着滚（KI-REL2）。
    const singleImageStyle = this.effectiveImageStyle() === 'SINGLE';
    // 页层批次 4：正文标题块必须走 `resolvePaginationTitle`，与邻章预排同一口径。
    //
    // 之前这里吃默认参数 `displayChapterTitle`：换章时 `content` 先到、标题是异步
    // `ReplaceRuleRepository.applyTitle` 之后才赋值，于是第一次重排用的是**上一章的
    // 标题**，第二次重排才换成新标题。而邻章预排用的是章节缓存里的真标题。
    // 两边标题不同 → 标题块宽度/行数不同 → 页数不同（实测第 3 章预排 6 页、真页 7 页），
    // 页表整表替换时正文整体错位，用户看到的跨章那一下「跳」就是它。
    const titleBlock = this.readerTitleLayoutControllerLogic.buildReaderTitleBlock(context, width, lineHeight,
      document.content.length, singleImageStyle, this.readerTitleLayoutControllerLogic.resolvePaginationTitle(this.getChapterIndex()));
    // 批5：已排章的内存快照。只缓存最贵的 paginate 产物，语义解析/高亮/定位/绘制
    // 副作用全部照常走——任务书骨架里在复用分支调 onReaderContentChanged() 会递归
    // 触发本方法，故不采用那条路径。布局键排除单调递增的 revision，换回同章才能命中。
    // 图片尺寸参与排版（未到齐时用行高占位），编进键避免占位页被当成最终页复用。
    const imageSizeKey = Array.from(paginationImageSizes.entries())
      .map((entry: [string, ReaderIntrinsicImageSize]) =>
        `${entry[0]}:${entry[1].width}x${entry[1].height}`).sort().join(',');
    const paginationCacheKey = ReaderChapterPageCache.key(
      this.book.contentPath ?? '', this.getChapterIndex(),
      this.getPaginationLayoutKey(0) + '|imgs=' + imageSizeKey +
      '|body=' + this.contentFingerprint(this.content));
    const cachedPages = ReaderChapterPageCache.get(paginationCacheKey);
    const paginateStartedAt = Date.now();
    // 流式分页（#1013）：只在「没有缓存页」且「正文够长」时走。短章同步排完比起一轮
    // 异步更快（8000 字约 16 页，是同步排开始肉眼可见的门槛）；缓存命中时本来就不用排。
    if (cachedPages === undefined && this.content.length > 8000) {
      this.startReaderPaginationStreaming(document, width, pageHeight, lineHeight, paragraphSpacing,
        fontSize, paginationImageSizes, titleBlock, paginationCacheKey, onlyImageSizesChanged,
        forceProgressCommit);
      return;
    }
    const paginatedPages = cachedPages ?? this.paginateChapterPages(document,
      this.getChapterIndex(), paginationImageSizes, titleBlock,
      width, pageHeight, lineHeight, paragraphSpacing, fontSize);
    const positionStartedAt = this.applyReaderPages(paginatedPages, cachedPages,
      paginationCacheKey, onlyImageSizesChanged, pageHeight, lineHeight);
    // 批 1 计时：只取时间戳 + 打日志，不改任何分支。positionMs 含定位/钳位/预解图/重绘，
    // 正是要观察的渲染开销。任务模板的 paginateMs 实为「语义解析段」，故另补 paginatorMs
    // 标出真正的 LocalReaderPaginator.paginate 耗时，便于判定最大项。
    console.info(`[ReaderBench] rebuild semanticsMs=${semanticsStartedAt - startedAt} ` +
      `paginateMs=${paginateStartedAt - semanticsStartedAt} ` +
      `positionMs=${Date.now() - paginateStartedAt} ` +
      `pages=${this.localReaderPages.length} onlyImages=${onlyImageSizesChanged} ` +
      `reuseSemantic=${reuseSemantic} paginatorMs=${positionStartedAt - paginateStartedAt} ` +
      `renderMs=${Date.now() - positionStartedAt} ` +
      `title=[${this.readerTitleLayoutControllerLogic.resolvePaginationTitle(this.getChapterIndex())}] ` +
      `contentLen=${document.content.length} chPages=${this.currentChapterPageCount()}`);
    this.finishReaderPagination(forceProgressCommit);
  }

  /**
   * 把一段滚动位移落到 scrollOffset 上，越过页边界就换窗口。
   *
   * 上游 `applyScrollResult`：跨页时若邻页还没排好（新窗口为 null），
   * 这次越界偏移是相对邻页坐标系的，直接写会把当前页画到页外，所以钳回边界。
   */
  applyReaderScrollDelta(deltaPx: number): boolean {
    const pages = this.localReaderPages;
    if (pages.length === 0) {
      return false;
    }
    const context = this.getUIContext();
    const request = this.readerCanvasRenderControllerLogic.buildReaderCanvasRequest(new ReaderTransitionTransforms());
    // B-06：滚动视口取正文区高，与页 extent 同源。
    //
    // 上游 `ReaderCanvasSurface.kt:1899-1900` 的 `scrollViewportExtentPx()` 是
    // `(contentBottomPx - contentTopPx).coerceAtLeast(1f)`，即去掉页眉页脚后的正文可视高；
    // 本地原用整窗 `viewportHeight`，比它多出页眉页脚的高度。而 `ReaderScrollPolicy.apply`
    // 的边界分支落点是 `Math.min(0, viewportExtentPx - currentExtentPx)`——视口越大这个差
    // 越常为正，被 `Math.min(0, …)` 抹成 0（页顶）；用正文区高才会得到负值（页底对齐屏幕底）。
    const viewportExtentPx = Math.max(1, request.layout.bodyHeightPx);
    const window = request.window;
    const current = window.current;
    if (current === undefined) {
      return false;
    }
    const currentExtentPx = this.readerCanvasRenderer.pageScrollExtent(current.page, current.pageIndex, request);
    const previousExtentPx = window.previous === undefined ? 0
      : this.readerCanvasRenderer.pageScrollExtent(window.previous.page, window.previous.pageIndex, request);
    // B-07：滚动越界的「有上/下一页」按**业务语义**放行，不按页表。
    //
    // 上游 `ReaderPageNavigator.kt:121-126` 是 `window.next != null || hasNextChapter`；
    // 注释 `:111-119` 专门写明：邻章排版滞后时只看窗口会「把可翻的边界误判成书末，
    // 点按/拖拽只弹没有下一页且不再触发装载，形成死端」。本地两处封装
    // `canTurnToPrevious()` / `canTurnToNext()`（本文件 `:4877-4894`）就是这条语义，
    // 横向拖动与点击翻页都在用；只有这里手写了页表判断，丢掉了「或还有邻章」那一半。
    const hasPreviousPage = this.canTurnToPrevious();
    const hasNextPage = this.canTurnToNext();
    const result: ReaderScrollResult = ReaderScrollPolicy.apply(
      context.vp2px(this.scrollOffset), deltaPx, previousExtentPx, currentExtentPx,
      viewportExtentPx, hasPreviousPage, hasNextPage);
    // B-07：撞边界且业务上已经没有下一页/上一页时，才钳住并记账。
    //
    // 这两段原先嵌在 `crossing === NEXT` / `PREVIOUS` 分支内、前置条件分别是
    // `!hasNextPage` / `!hasPreviousPage`；而 `ReaderScrollPolicy.apply` 只在
    // `hasNext` / `hasPrevious` 为真时才返回 crossing（见 `reader/ReaderCanvasSurface.ets`
    // 的 `ReaderScrollPolicy.apply`：`hasNext` 为真时两条边界分支都走不到），所以那两个
    // 分支恒不可达——`pendingChapterScrollVp` 在章末永远不写、换章请求永远不发。
    // 改成独立分支后，判据是「没给 crossing、撞了边界、业务上没有下一页」。
    if (result.crossing === ReaderScrollCrossing.NONE && result.hitBoundary && !hasNextPage) {
      // 书里确实没有下一页：这里是真边界。
      //
      // 2026-11-29 修（滚动回弹）：这里原本把「画面位置」与「换章余量」混成一个
      // `clampedOffsetVp`，导致换章后落点多跳整整一页高 —— 用户看到的就是松手弹回。
      // 两者语义不同，必须分开算：
      //   · `scrollOffset`（画面位置）停在当前页边界，对齐上游 `applyScrollResult`
      //     的 `minOf(0f, viewport - extent)`（`ReaderCanvasSurface.kt:642-652`）：
      //     页比视口高就停在页底、页比视口矮就停在页顶，不再跟着手指滚出页外。
      //   · `pendingChapterScrollVp`（换章余量）只记「越过页底多少」，让新章落点
      //     接在用户真正滑到的地方。
      const currentExtentVp = context.px2vp(currentExtentPx);
      const rawOffsetVp = this.scrollOffset + context.px2vp(deltaPx);
      this.scrollOffset = context.px2vp(Math.min(0, viewportExtentPx - currentExtentPx));
      this.pendingChapterScrollVp = rawOffsetVp + currentExtentVp;
      this.chapterBoundaryContinuation = true;
      this.readerCanvasRenderControllerLogic.paintReaderCanvas();
      // 后面还有下一章才需要换章；全书末页就只是滚到头。
      return this.getChapterIndex() + 1 < this.getChapterCount();
    }
    if (result.crossing === ReaderScrollCrossing.NONE && result.hitBoundary && !hasPreviousPage) {
      // 章首：向上换章的镜像分支。
      // 与章末同一套：把「越过首页顶边多少」带进新章，否则落定后会跳回顶部。
      //
      // 位移口径同样换成带上下限的单调值：向上滚 `scrollOffset` 为正，
      // 上限是「上一张页刚好顶到屏幕顶」= `previousExtentVp`，下限 0。
      // 这样手指向上时上一张页（邻章真页或占位页）会真的从上面滑进来，
      // 而不是靠 crossing 残差把画面拽回去。
      //
      // 落点（2026-11-29 修第二轮）：余量必须与 `scrollOffset` 用同一个坐标系。
      //
      // 跨到上一页时，`ReaderScrollPolicy.apply` 给的残差是
      // `next - previousExtentPx`（`reader/ReaderCanvasSurface.ets:415`），
      // 也就是 `rawOffsetVp - previousExtentVp` —— **一定是负值**：向上翻到上一页，
      // 视线落在那一页偏下的位置，`scrollOffset` 为负才对得上
      // `readerScrollAbsoluteOffset()` 的 `before - scrollOffset`。
      //
      // 旧实现记的是 `Math.min(previousExtentVp, rawOffsetVp)`（正值），而落点钳位是
      // `Math.min(0, pendingChapterScrollVp)` ⇒ 正值被抹成 0 ⇒ 向上换章落在上一章
      // 末页**顶部**。用户手指还在往上推、画面却跳回顶部，这就是「向上滑也回弹」。
      // 原注释把这件事记成「本轮不追求精确」，是错的：坐标符号错了，不是精度问题。
      const previousExtentVp = context.px2vp(previousExtentPx);
      const rawOffsetVp = this.scrollOffset + context.px2vp(deltaPx);
      // 画面停在页顶（上游 `applyScrollResult` 在 PREVIOUS 且邻页未就绪时直接 `0f`，
      // `ReaderCanvasSurface.kt:647-651`），余量只记「越过页顶多少」并换算到上一页坐标。
      this.scrollOffset = 0;
      this.pendingChapterScrollVp = rawOffsetVp - previousExtentVp;
      this.chapterBoundaryContinuation = true;
      this.readerCanvasRenderControllerLogic.paintReaderCanvas();
      return this.getChapterIndex() > 0;
    }
    if (result.crossing === ReaderScrollCrossing.NEXT) {
      // B-07：邻章业务上存在但排版未就绪（上游 `applyScrollResult` 的 `newWindow == null` 支，
      // `ReaderCanvasSurface.kt:642-652`）。这次越界位移是相对邻页坐标系的，直接写会把
      // 当前页画到页外；停在当前页边界（等同 `ReaderScrollPolicy` 的 bottom 语义），
      // 装载完成后 `current.id` 变化会归零偏移，同时记下位移并发换章请求。
      if (window.next === undefined) {
        const currentExtentVp = context.px2vp(currentExtentPx);
        const rawOffsetVp = this.scrollOffset + context.px2vp(deltaPx);
        // 同上（2026-11-29 修）：画面停在页底，余量只记越过量。
        this.scrollOffset = context.px2vp(Math.min(0, viewportExtentPx - currentExtentPx));
        this.pendingChapterScrollVp = rawOffsetVp + currentExtentVp;
        this.chapterBoundaryContinuation = true;
        this.readerCanvasRenderControllerLogic.paintReaderCanvas();
        return this.getChapterIndex() + 1 < this.getChapterCount();
      }
      // 推进到下一页：下标 +1 即视觉上的下一页（页表按 (chapterIndex, pageIndex) 升序）。
      this.currentPageIndex = this.currentPageIndex + 1;
      this.readerCanvasSelectionControllerLogic.resetCanvasSelectionState();
      // 位移照常落到新页上（`result.offsetPx` 是相对新页顶边的残差）。
      this.scrollOffset = context.px2vp(result.offsetPx);
      this.readerCanvasRenderControllerLogic.paintReaderCanvas();
      this.notifyManualNavigation();
      // 滚进邻章的页：位置已经落在邻章正文上，但宿主 `book.chapterIndex` /
      // `content` 还停在旧章。这里只标记「这次换章是滚动驱动的」，让重建时
      // 按页身份保住位置（见 `rebuildReaderPages` 的 `scrollDrivenChapterHandoff`），
      // 再由调用方发 `onTurnChapterBoundary` 让正文跟上。位置一秒都不动。
      const landed = chapterPosition(pages, this.currentPageIndex);
      if (landed !== undefined && landed.chapterIndex !== this.getChapterIndex()) {
        this.scrollDrivenHandoffChapter = landed.chapterIndex;
        this.chapterBoundaryContinuation = true;
        return true;
      }
      // 推进到同章下一页：不换章，返回值只表示「要发换章请求」。
      return false;
    } else if (result.crossing === ReaderScrollCrossing.PREVIOUS) {
      // 推进到上一页（镜像）：跨进上一章的页同样只标记、不改阅读位置。
      this.currentPageIndex = this.currentPageIndex - 1;
      this.readerCanvasSelectionControllerLogic.resetCanvasSelectionState();
      this.scrollOffset = context.px2vp(result.offsetPx);
      this.readerCanvasRenderControllerLogic.paintReaderCanvas();
      const landed = chapterPosition(pages, this.currentPageIndex);
      if (landed !== undefined && landed.chapterIndex !== this.getChapterIndex()) {
        this.scrollDrivenHandoffChapter = landed.chapterIndex;
        this.chapterBoundaryContinuation = true;
        return true;
      }
      return false;
    }
    this.scrollOffset = context.px2vp(result.offsetPx);
    this.readerCanvasRenderControllerLogic.paintReaderCanvas();
    // 普通滚动（没跨页）不需要换章；hitBoundary 已在上面两个独立分支处理。
    return false;
  }

  async paginateFullBookPages(key: string, generation: number): Promise<void> {
    console.info(`[ReaderBench] fullBookPagination started gen=${generation}`);
    const context = this.getUIContext();
    // 角色演出两个开关：全书逐章分页要按章取标签，否则页数与逐章排版不等。
    const multiRoleCast = this.readAloudCapsuleSettings.multiRoleCast === true;
    const bgmAssign = this.readAloudCapsuleSettings.bgmAssign === true;
    const measureUtils = context.getMeasureUtils();
    // 字号直接取设置值，与上游 `LegacyReaderPaginationStyleFactory.kt:34` 一致（无放大系数）。
    const fontSize = this.fontSize;
    const width = this.getBodyContentWidth();
    const baseLineHeight = appContainer().readerFont.measureLineHeight(context, this.readerBodyFontFamily, fontSize);
    const lineHeight = Math.max(1, baseLineHeight * this.lineSpacing / 10);
    const infoHeaderReserve = this.readerInfoControllerLogic.isReaderHeaderVisible() ? this.readerInfoControllerLogic.getReaderInfoReserve(true) : 0;
    const infoFooterReserve = this.readerInfoControllerLogic.isReaderFooterVisible() ? this.readerInfoControllerLogic.getReaderInfoReserve(false) : 0;
    const pageHeight = Math.max(lineHeight, this.getBodyContentHeight(infoHeaderReserve, infoFooterReserve));
    const paragraphSpacing = baseLineHeight * this.paragraphSpacing / 10;
    const imageSizes = new Map<string, ReaderIntrinsicImageSize>(this.imageSizes);
    const glyphWidths = new Map<string, number>();
    let scannedGlyphCount = 0;
    let measuredGlyphCount = 0;
    const yieldToUi = async (): Promise<void> => {
      await new Promise<void>((resolve: () => void) => setTimeout(resolve, 0));
    };
    const cacheGlyphWidths = async (text: string): Promise<void> => {
      let cursor = 0;
      while (cursor < text.length) {
        const codePoint = text.codePointAt(cursor);
        const nextCursor = cursor + (codePoint !== undefined && codePoint > 0xFFFF ? 2 : 1);
        const glyph = text.substring(cursor, nextCursor);
        if (!glyphWidths.has(glyph)) {
          const width = appContainer().readerFont.measureTextWidth(
            context, glyph, this.readerBodyFontFamily, fontSize, this.readerTitleLayoutControllerLogic.getReaderFontWeight());
          glyphWidths.set(glyph, width + this.getReaderLetterSpacingVp(fontSize));
          measuredGlyphCount++;
          if (measuredGlyphCount % 8 === 0) { await yieldToUi(); }
        }
        cursor = nextCursor;
        scannedGlyphCount++;
        if (scannedGlyphCount % 512 === 0) { await yieldToUi(); }
      }
    };
    const cacheDocumentGlyphWidths = async (document: LocalSemanticDocument): Promise<void> => {
      for (let paragraphIndex = 0; paragraphIndex < document.paragraphs.length; paragraphIndex++) {
        const paragraph = document.paragraphs[paragraphIndex];
        if (paragraph === undefined) { continue; }
        for (let partIndex = 0; partIndex < paragraph.parts.length; partIndex++) {
          const part = paragraph.parts[partIndex];
          if (part?.kind === 'text') { await cacheGlyphWidths(part.value); }
        }
        if (paragraphIndex % 8 === 7) { await yieldToUi(); }
      }
    };
    const measureFromGlyphCache = (text: string): number => {
      let totalWidth = 0;
      let cursor = 0;
      while (cursor < text.length) {
        const codePoint = text.codePointAt(cursor);
        const nextCursor = cursor + (codePoint !== undefined && codePoint > 0xFFFF ? 2 : 1);
        totalWidth += glyphWidths.get(text.substring(cursor, nextCursor)) ?? 0;
        cursor = nextCursor;
      }
      return totalWidth;
    };
    const inlineImageWidth = appContainer().readerFont.measureTextWidth(
      context, '袮', this.readerBodyFontFamily, fontSize, this.readerTitleLayoutControllerLogic.getReaderFontWeight()) +
      this.getReaderLetterSpacingVp(fontSize);
    const pageCounts: number[] = [];
    await appContainer().book.forEachChapter(this.book, async (
      chapterContent: string,
      chapterIndex: number
    ): Promise<boolean> => {
      // 切到滚动模式后逐章检查一次，及时打断已在跑的全书分页（沿用现有循环返回，不另造取消机制）。
      if (this.effectivePageAnim() === 3 || generation !== this.fullBookPaginationGeneration ||
        key !== this.getFullBookPaginationLayoutKey()) {
        return false;
      }
      const chapterRows = appContainer().book.cachedChapters(this.book);
      const rawTitle = chapterRows[chapterIndex]?.title ??
        (chapterIndex === this.getChapterIndex() ? this.chapterTitle : '');
      const displayTitle = await appContainer().replaceRule.applyTitle(this.book, rawTitle);
      // 全书页数必须与逐章排版同口径：胶囊会改行高与断行，不按章取标签就会少算页。
      const chapterCast = (multiRoleCast || bgmAssign)
        ? await this.fetchReaderCastOptions(chapterIndex, multiRoleCast, bgmAssign)
        : undefined;
      const document = LocalTextSemantics.parse(chapterContent, this.paragraphIndent,
        this.adaptSpecialStyle,
        chapterCast !== undefined ? chapterCast.labels : new Map<number, string>(),
        chapterCast !== undefined ? chapterCast.scenes : new Map<number, [string, string]>());
      await cacheDocumentGlyphWidths(document);
      await this.loadImageSizesForDocument(document, imageSizes);
      const titleBlock = this.readerTitleLayoutControllerLogic.buildReaderTitleBlock(context, width, lineHeight,
        document.content.length, this.effectiveImageStyle() === 'SINGLE', displayTitle);
      const pageCount = chapterIndex === this.getChapterIndex() && this.localReaderPages.length > 0
        ? this.currentChapterPageCount()
        : await LocalReaderPaginator.countPagesIncrementally(
          document,
          width,
          pageHeight,
          lineHeight,
          paragraphSpacing,
          (text: string): number => measureFromGlyphCache(text),
          imageSizes,
          this.effectiveImageStyle(),
          context.px2vp(80),
          inlineImageWidth,
          // 标题已进块流，首屏不再预留行。
          0,
          this.resolveReaderColumnCount(),
          this.readerSizeOffsets,
          titleBlock,
          // 与当页排版同一套样式，否则全书画布页数会和实际翻页数对不上。
          this.buildReaderTextLayoutStyle(fontSize),
          // 胶囊同理：宽度/行高都影响页数，必须与逐章排版传同一份。
          this.buildReaderCastLayout(fontSize,
            chapterCast !== undefined ? chapterCast.options : new LocalReaderCastOptions()),
          // HTML 富文本块的额外行距用原始设置值（上游 `LegacyReaderChapterPaginator.kt:280-281`）。
          this.paragraphSpacing, this.lineSpacing / 10,
      this.resolveImageAlignment(),
      // 段落级富文本的 margin 来自 AOSP span（px），分页器全链路是 vp，
      // 用 px2vp(1) 作换算系数（上游 `ReaderPaginator.kt:722-745` 直接用 px 扣宽）。
      context.px2vp(1)
        );
      // 标题页已由分页器的 titlePageBreakAfter 产出，不再额外 +1。
      pageCounts.push(pageCount);
      return true;
    });
    const expectedChapterCount = Math.max(1, appContainer().book.cachedChapterTitles(this.book).length);
    if (generation === this.fullBookPaginationGeneration && key === this.getFullBookPaginationLayoutKey() &&
      pageCounts.length === expectedChapterCount) {
      this.fullBookPageCounts = pageCounts;
      this.fullBookPaginationReady = true;
    }
  }

  async paginateAdjacentChapter(adjacentChapter: number, content: string): Promise<void> {
    const currentChapter = this.getChapterIndex();
    const startedAt = Date.now();
    const context = this.getUIContext();
    const multiRoleCast = this.readAloudCapsuleSettings.multiRoleCast === true;
    const bgmAssign = this.readAloudCapsuleSettings.bgmAssign === true;
    const adjacentCast = (multiRoleCast || bgmAssign)
      ? await this.fetchReaderCastOptions(adjacentChapter, multiRoleCast, bgmAssign)
      : undefined;
    // 取数期间可能已经换章或改了视口，条件不再成立就丢掉这次结果。
    if (Math.abs(adjacentChapter - this.getChapterIndex()) !== 1 ||
      this.readerContentWidth <= 0 || this.viewportHeight <= 0) {
      return;
    }
    const castLabels = adjacentCast !== undefined ? adjacentCast.labels : new Map<number, string>();
    const bgmScenes = adjacentCast !== undefined ? adjacentCast.scenes : new Map<number, [string, string]>();
    // 排版输入必须与 rebuildReaderPages 完全一致，否则邻章页的行高/页高与本章不同，
    // 堆叠起来就会出现「跨章那一跳高度突变」。
    // 字号直接取设置值：上游 `LegacyReaderPaginationStyleFactory.kt:34` 只有
    // `ReadBookConfig.textSize.toFloat().spToPx()`，没有任何放大系数。
    const fontSize = this.fontSize;
    const width = this.getBodyContentWidth();
    const baseLineHeight = appContainer().readerFont.measureLineHeight(
      context, this.readerBodyFontFamily, fontSize);
    const lineHeight = Math.max(1, baseLineHeight * this.lineSpacing / 10);
    const infoHeaderReserve = this.readerInfoControllerLogic.isReaderHeaderVisible() ? this.readerInfoControllerLogic.getReaderInfoReserve(true) : 0;
    const infoFooterReserve = this.readerInfoControllerLogic.isReaderFooterVisible() ? this.readerInfoControllerLogic.getReaderInfoReserve(false) : 0;
    const formulaPageHeight = this.getBodyContentHeight(infoHeaderReserve, infoFooterReserve);
    const pageHeight = this.readerCanvasBodyHeightVp > 0
      ? Math.max(lineHeight, Math.min(formulaPageHeight, this.readerCanvasBodyHeightVp))
      : Math.max(lineHeight, formulaPageHeight);
    const paragraphSpacing = baseLineHeight * this.paragraphSpacing / 10;
    const document = LocalTextSemantics.parse(content, this.paragraphIndent,
      this.adaptSpecialStyle, castLabels, bgmScenes);
    // 邻章页本来就只用于「跨章那几帧」，等真换过去时 `loadContentImageSizes` 会重排一次。
    const adjacentImageSizes = new Map<string, ReaderIntrinsicImageSize>();
    const placeholderExtent = Math.max(1, lineHeight);
    for (let paragraphIndex = 0; paragraphIndex < document.paragraphs.length; paragraphIndex++) {
      const paragraph = document.paragraphs[paragraphIndex];
      if (paragraph === undefined) { continue; }
      for (let partIndex = 0; partIndex < paragraph.parts.length; partIndex++) {
        const part = paragraph.parts[partIndex];
        if (part?.kind === 'image' && !adjacentImageSizes.has(part.value)) {
          adjacentImageSizes.set(part.value, { width: placeholderExtent, height: placeholderExtent });
        }
      }
    }
    const singleImageStyle = this.effectiveImageStyle() === 'SINGLE';
    // 标题块必须用**邻章自己的标题**：之前传空串，邻章首页就没有标题块，
    // 与换章后宿主送来的真页（带标题）排版不一致——页表整表替换时正文会整体
    // 位移一截，用户看到的就是跨章那一下「跳」。章标题从章节缓存里取，同步可得。
    const adjacentTitle = this.readerTitleLayoutControllerLogic.resolvePaginationTitle(adjacentChapter);
    const titleBlock = this.readerTitleLayoutControllerLogic.buildReaderTitleBlock(context, width, lineHeight,
      document.content.length, singleImageStyle, adjacentTitle);
    const pages = LocalReaderPaginator.paginate(
      document,
      width,
      pageHeight,
      lineHeight,
      paragraphSpacing,
      (text: string): number => {
        return appContainer().readerFont.measureTextWidthForPagination(
          context, text, this.readerBodyFontFamily, fontSize, this.readerTitleLayoutControllerLogic.getReaderFontWeight()) +
          this.getReaderTextLetterSpacingWidth(text, fontSize);
      },
      adjacentImageSizes,
      this.effectiveImageStyle(),
      context.px2vp(80),
      (appContainer().readerFont.measureTextWidth(context, '袮', this.readerBodyFontFamily, fontSize) +
        this.getReaderLetterSpacingVp(fontSize)),
      0,
      this.textFullJustify,
      this.resolveReaderColumnCount(),
      this.readerSizeOffsets,
      titleBlock,
      this.buildReaderTextLayoutStyle(fontSize),
      adjacentChapter,
      this.textBottomJustify,
      this.usesCanvasScroll(),
      this.buildReaderPageUnderline(),
      // 邻章用自己的标签与配置排（上游每个章输入自带 castLabels）。
      this.buildReaderCastLayout(fontSize,
        adjacentCast !== undefined ? adjacentCast.options : new LocalReaderCastOptions()),
      // HTML 富文本块的额外行距用原始设置值（上游 `LegacyReaderChapterPaginator.kt:280-281`）。
      this.paragraphSpacing, this.lineSpacing / 10,
      this.resolveImageAlignment(),
      // 段落级富文本的 margin 来自 AOSP span（px），分页器全链路是 vp，
      // 用 px2vp(1) 作换算系数（上游 `ReaderPaginator.kt:722-745` 直接用 px 扣宽）。
      context.px2vp(1)
    );
    // 当前页身份必须在 merge 之前取：merge 会重排页表，下标会变。
    const currentPage = this.localReaderPages[this.currentPageIndex];
    const currentPageChapter = currentPage?.chapterIndex ?? currentChapter;
    const currentPageChapterIndex = currentPage?.pageIndex ?? 0;
    // 不能用 mergeChapterPages：它的语义是「用新页替换 chapterIndex 那一章的旧页」，
    // 而这里的 pages 属于邻章，传邻章号会把当前章的页整章丢掉、把邻章页算进
    // 当前章页码（实测页码变成 18/24）。邻章合并只换邻章那一章。
    this.localReaderPages = this.mergeAdjacentChapterPages(pages, adjacentChapter);
    // 页表重排后当前页下标会漂，按页身份重新定位一次；找不到才退回原下标。
    const rebased = rebasePageIndex(this.localReaderPages, currentPageChapter, currentPageChapterIndex);
    if (rebased >= 0 && rebased !== this.currentPageIndex) { this.currentPageIndex = rebased; }
    this.deliveredAdjacentChapters.add(adjacentChapter);
    this.readerCanvasRenderer.clearParagraphs();
    this.readerCanvasRenderControllerLogic.paintReaderCanvas();
    console.info(`[ReaderBench] adjacentPaginated chapter=${adjacentChapter} ` +
      `pages=${pages.length} ms=${Date.now() - startedAt} title=[${adjacentTitle}]`);
  }

  /**
   * 单章分页的唯一实参清单（#1013 抽出 `LocalReaderPaginator.paginate` 的调用点）。
   *
   * 抽出来有两个用处：
   * ① `rebuildReaderPages` 与朗读会话的重排（`ReaderPaginationEnvironment.paginate`）
   *    必须逐项同参，否则同一章会排出两套页数；
   * ② 上游把「怎么排」收在 `ReaderAndroidPaginationStyle` 里由环境携带，本地收在这个方法里。
   */
  paginateChapterPages(document: LocalSemanticDocument, chapterIndex: number,
    imageSizes: Map<string, ReaderIntrinsicImageSize>,
    titleBlock: LocalReaderTitleBlock | undefined,
    width: number, pageHeight: number, lineHeight: number,
    paragraphSpacing: number, fontSize: number): LocalReaderPage[] {
    const context = this.getUIContext();
    return LocalReaderPaginator.paginate(
      document,
      width,
      pageHeight,
      lineHeight,
      paragraphSpacing,
      (text: string): number => {
        return appContainer().readerFont.measureTextWidthForPagination(
          context, text, this.readerBodyFontFamily, fontSize, this.readerTitleLayoutControllerLogic.getReaderFontWeight()) +
          this.getReaderTextLetterSpacingWidth(text, fontSize);
      },
      imageSizes,
      this.effectiveImageStyle(),
      context.px2vp(80),
      (appContainer().readerFont.measureTextWidth(context, '袮', this.readerBodyFontFamily, fontSize) +
        this.getReaderLetterSpacingVp(fontSize)),
      // 标题已进流，首屏不再预留任何行。
      0,
      this.textFullJustify,
      this.resolveReaderColumnCount(),
      this.readerSizeOffsets,
      titleBlock,
      // 断行交给系统原生文本引擎，样式必须与绘制正文同一套。
      this.buildReaderTextLayoutStyle(fontSize),
      // 页身份的章号（页层批次 3）：单章页表只填字段、不改行为。
      chapterIndex,
      this.textBottomJustify,
      this.usesCanvasScroll(),
      this.buildReaderPageUnderline(),
      this.buildReaderCastLayout(fontSize),
      // HTML 富文本块的额外行距用原始设置值（上游 `LegacyReaderChapterPaginator.kt:280-281`）。
      this.paragraphSpacing, this.lineSpacing / 10,
      this.resolveImageAlignment(),
      // 段落级富文本的 margin 来自 AOSP span（px），分页器全链路是 vp，
      // 用 px2vp(1) 作换算系数（上游 `ReaderPaginator.kt:722-745` 直接用 px 扣宽）。
      context.px2vp(1)
    );
  }

  /**
   * 把本轮实测的排版参数登记给朗读会话（上游 `ReadBook.paginationEnvironment`）。
   *
   * 为什么必须在这里登记而不是让朗读侧自己算：页高是「公式值」与「画布实测值」的较小者
   * （见 `readerCanvasBodyHeightVp` 的注释），只有阅读页知道画布量到多少；行高、段距、
   * 列数、图片样式同理。朗读会话在阅读页退到后台后要重排同一章，必须用同一套参数，
   * 否则会排出与屏幕上不同的页数，朗读进度和页位置就对不上。
   */
  registerReaderPaginationEnvironment(width: number, pageHeight: number,
    lineHeight: number, paragraphSpacing: number, fontSize: number,
    headerExtent: number, footerExtent: number): void {
    const environment: ReaderPaginationEnvironment = {
      contentWidth: width,
      contentHeight: pageHeight,
      lineHeight: lineHeight,
      paragraphSpacing: paragraphSpacing,
      fontSize: fontSize,
      imageStyle: this.effectiveImageStyle(),
      columnCount: this.resolveReaderColumnCount(),
      titleMode: this.titleMode,
      paragraphIndent: this.paragraphIndent,
      adaptSpecialStyle: this.adaptSpecialStyle,
      textFullJustify: this.textFullJustify,
      styleName: this.currentConfigName,
      headerExtent: headerExtent,
      footerExtent: footerExtent,
      paginate: (document: LocalSemanticDocument, chapterIndex: number): LocalReaderPage[] => {
        // 图片尺寸：朗读侧重排的章可能不是当前章，非当前章一律按行高占位
        // （与 `paginateAdjacentChapter` 同一口径；当前章用已量到的真实尺寸）。
        const imageSizes = new Map<string, ReaderIntrinsicImageSize>();
        const placeholderExtent = Math.max(1, lineHeight);
        const useMeasured = chapterIndex === this.getChapterIndex();
        for (let paragraphIndex = 0; paragraphIndex < document.paragraphs.length; paragraphIndex++) {
          const paragraph = document.paragraphs[paragraphIndex];
          if (paragraph === undefined) { continue; }
          for (let partIndex = 0; partIndex < paragraph.parts.length; partIndex++) {
            const part = paragraph.parts[partIndex];
            if (part?.kind !== 'image' || imageSizes.has(part.value)) { continue; }
            const measured = useMeasured ? this.imageSizes.get(part.value) : undefined;
            imageSizes.set(part.value, measured !== undefined ? measured
              : { width: placeholderExtent, height: placeholderExtent });
          }
        }
        // 标题块按目标章自己的标题建：换章后标题不同，块宽/行数不同，页数就不同
        // （`rebuildReaderPages` 与 `paginateAdjacentChapter` 都已按这个口径做）。
        const titleBlock = this.readerTitleLayoutControllerLogic.buildReaderTitleBlock(this.getUIContext(), width, lineHeight,
          document.content.length, this.effectiveImageStyle() === 'SINGLE',
          this.readerTitleLayoutControllerLogic.resolvePaginationTitle(chapterIndex));
        return this.paginateChapterPages(document, chapterIndex, imageSizes, titleBlock,
          width, pageHeight, lineHeight, paragraphSpacing, fontSize);
      }
    };
    ReaderPaginationEnvironmentStore.register(environment);
  }

  /**
   * 排版布局键的本体。revision 参数化是为了给章节快照键复用同一套排版输入
   * （字号/行距/边距/字体/列数/页面尺寸/替换规则等），但排除 readerContentRevision：
   * 它每次换章/规则变更都单调递增，含它做章快照键会让换回同一章永远 miss。
   */
  getPaginationLayoutKey(revision: number): string {
    const replaceKey = JSON.stringify([
      appContainer().replaceRule.isBookEnabled(this.book),
      this.replaceRules.map((rule: ReplaceRule) => [
        rule.id, rule.name, rule.pattern, rule.replacement, rule.scope,
        rule.scopeTitle, rule.scopeContent, rule.excludeScope, rule.isEnabled,
        rule.isRegex, rule.timeoutMillisecond, rule.order
      ])
    ]);
    const processKey = JSON.stringify(appContainer().bookContentProcess.getAll()
      .filter((process: BookContentProcess) => process.bookUrl === this.book.id)
      .sort((left: BookContentProcess, right: BookContentProcess) =>
        left.id < right.id ? -1 : left.id > right.id ? 1 : 0)
      .map((process: BookContentProcess) => [
        process.id, process.chapterIndex, process.kind, process.stage, process.target,
        process.anchorJson, process.actionJson, process.styleJson, process.sourceContentHash,
        process.enabled, process.sortOrder, process.status, process.schemaVersion, process.updatedAt
      ]));
    const chapterKey = JSON.stringify([
      appContainer().book.cachedChapterTitles(this.book),
      appContainer().book.cachedChapterOffsets(this.book)
    ]);
    return [
      this.book.id, this.book.contentPath ?? '', revision, this.fontSize,
      this.textFontPath, this.titleFontPath, this.systemTypefaces,
      this.paragraphSpacing, this.lineSpacing, this.letterSpacing, this.paragraphIndent,
      // adaptSpecialStyle 决定 [newpage] 与 <usehtml> 是否被识别，直接改变段落结构；
      // 章页快照键固定用 revision=0，revision 自增拦不住，必须自己进键。
      this.adaptSpecialStyle,
      this.readerContentWidth, this.viewportHeight, this.effectiveImageStyle(), this.resolveReaderColumnCount(),
      JSON.stringify(this.paddingSettings),
      this.useZhLayout, this.effectivePageAnim(),
      this.infoSettings.headerMode, this.infoSettings.footerMode,
      this.infoSettings.headerFont, this.infoSettings.footerFont,
      this.infoSettings.headerFontSize, this.infoSettings.footerFontSize, this.infoSettings.applyHeaderStyle,
      chapterKey, replaceKey, processKey,
      // 角色演出：开关、标签规模、样式代际都会改变胶囊宽度与行高，进而改变断行与页数；
      // 不进键的话关掉开关后缓存的旧页仍带着胶囊（上游 CastRenderOptions.signatureFor
      // 同用途，把这几项一起 hash 进 castRenderHash）。
      this.castOptions.enabled ? 1 : 0,
      this.castLabels.size, this.bgmScenes.size, this.castStyleSignature,
      // 角色气泡换图/切线/左右偏移会改变九宫格拉伸与行距，分页时解析的气泡不能沿用。
      this.castOptions.bubbles.size,
      this.readerNightMode ? 1 : 0
    ].join('|');
  }

  /**
   * 流式分页外壳（#1013 / #1015）：起一轮异步排版，每排出一页就刷新页表。
   *
   * 三条不变量：
   * ① `rebuildReaderPages` 保持同步（全文 20 处同步调用），本方法立刻返回，
   *    本帧仍显示上一轮页表；
   * ② 令牌 `paginationStreamToken` 保证换章/重排时旧轮次自己停下，不残留旧页；
   * ③ 流式失败（`shouldAbort` 之外的真异常）退回同步重排一次，不把整章留空。
   *
   * #1015：滚动模式下当前页由 `currentPageIndex + scrollOffset` 决定，页表变长不影响
   * 当前帧，逐页重绘纯属浪费——每 4 页刷一次即可；翻页模式每页都要看见，必须逐页刷。
   * 上游 `ReaderPartialPagePolicy.kt:27-42 shouldPublishPage` 服务的是「窗口是不可变快照、
   * 何时换窗」，本地 onPage 本来就是每页到就刷，照搬那套判据只会刷得更少、首屏更慢。
   */
  startReaderPaginationStreaming(document: LocalSemanticDocument, width: number,
    pageHeight: number, lineHeight: number, paragraphSpacing: number, fontSize: number,
    imageSizes: Map<string, ReaderIntrinsicImageSize>,
    titleBlock: LocalReaderTitleBlock | undefined, paginationCacheKey: string,
    onlyImageSizesChanged: boolean, forceProgressCommit: boolean): void {
    const token = ++this.paginationStreamToken;
    const context = this.getUIContext();
    const streamed: LocalReaderPage[] = [];
    let paintedCount = 0;
    const publish = (page: LocalReaderPage): void => {
      if (this.paginationStreamToken !== token) { return; }
      streamed.push(page);
      this.localReaderPages = streamed.slice();
      if (this.usesCanvasScroll()) {
        // 滚动模式：每 4 页刷一次，前 4 页逐页刷（首屏要尽快看见字）。
        if (streamed.length <= 4 || streamed.length - paintedCount >= 4) {
          paintedCount = streamed.length;
          this.readerCanvasRenderControllerLogic.paintReaderCanvas();
        }
        return;
      }
      this.readerCanvasRenderControllerLogic.paintReaderCanvas();
    };
    void LocalReaderPaginator.paginateStreaming(
      document, width, pageHeight, lineHeight, paragraphSpacing,
      (value: string): number => {
        return appContainer().readerFont.measureTextWidthForPagination(
          context, value, this.readerBodyFontFamily, fontSize, this.readerTitleLayoutControllerLogic.getReaderFontWeight()) +
          this.getReaderTextLetterSpacingWidth(value, fontSize);
      },
      imageSizes,
      this.effectiveImageStyle(),
      context.px2vp(80),
      (appContainer().readerFont.measureTextWidth(context, '袮', this.readerBodyFontFamily, fontSize) +
        this.getReaderLetterSpacingVp(fontSize)),
      // 标题已进流，首屏不再预留任何行。
      0,
      publish,
      (): boolean => this.paginationStreamToken !== token,
      this.textFullJustify,
      this.resolveReaderColumnCount(),
      this.readerSizeOffsets,
      titleBlock,
      this.buildReaderTextLayoutStyle(fontSize),
      this.getChapterIndex(),
      this.textBottomJustify,
      this.usesCanvasScroll(),
      this.buildReaderPageUnderline(),
      this.buildReaderCastLayout(fontSize),
      // HTML 富文本块的额外行距用原始设置值（上游 `LegacyReaderChapterPaginator.kt:280-281`）。
      this.paragraphSpacing, this.lineSpacing / 10,
      this.resolveImageAlignment(),
      // 段落级富文本的 margin 来自 AOSP span（px），分页器全链路是 vp，
      // 用 px2vp(1) 作换算系数（上游 `ReaderPaginator.kt:722-745` 直接用 px 扣宽）。
      context.px2vp(1)
    ).then((pages: LocalReaderPage[]): void => {
      if (this.paginationStreamToken !== token) { return; }
      const positionStartedAt = this.applyReaderPages(pages, undefined,
        paginationCacheKey, onlyImageSizesChanged, pageHeight, lineHeight);
      console.info(`[ReaderBench] streaming pages=${pages.length} ` +
        `renderMs=${Date.now() - positionStartedAt} contentLen=${document.content.length} ` +
        `chPages=${this.currentChapterPageCount()}`);
      this.finishReaderPagination(forceProgressCommit);
    }).catch((error: Error): void => {
      if (this.paginationStreamToken !== token) { return; }
      AppLog.put(`流式分页失败，退回同步：${error.message}`);
      console.error(`[ReaderBench] streaming failed: ${error.message}`);
      this.rebuildReaderPages(forceProgressCommit);
    });
  }

  /**
   * 向宿主请求预排邻章正文（页层批次 4）。
   *
   * 滚动与分页模式都做：翻到章末时下一章已在内存，翻章不用现场读盘+排版。
   *
   * 上游 `ReaderChapterInputWindow` 三槽常驻（ReadBook.kt:157、:796-807）：
   * previous / current / next 同时在内存里，往任一侧翻都已经有正文。这里因此
   * 两侧都发请求，而不是像早前那样「一次只请求一章、优先下一章」——只热一侧时
   * 往另一侧翻仍要现场读盘，跨章那一跳就慢半拍。
   *
   * 两种情况不请求：已在途且未超时（`pendingAdjacentChapters`）、已经下发过且
   * 页还在（`deliveredAdjacentChapters` + `hasChapterPages`）。目标章越界自然
   * 不在候选里。
   */
  prefetchAdjacentChapters(): void {
    // 批7：原来只在画布滚动模式下预排（非滚动模式直接 return）。
    // 分页模式同样受益于邻章预热：翻到章末时下一章已在内存，不用现场读盘+排版。
    // 上游对应机制是 ensureBoundaryPlaceholderPages（ReadBookController.kt:1085）+
    // 换章时 promote（:2935-2955），本项只借「先热邻章」这一点。
    // 主体逻辑（hasChapterPages / 在途超时 / onRequestAdjacentChapter）不依赖滚动窗口，
    // 探针已在分页模式验证：不崩、不串章、换章前邻章页已就绪。
    // P3-E：在线书也预热邻章（正文由提供器缓存优先，重复请求不重复抓网）。
    const currentChapter = this.getChapterIndex();
    // 上游 `ReadBook.kt:1921-1923`：`prefetchNextChapterEnabled get() = preDownloadNum > 0`、
    // `prefetchPrevChapterEnabled get() = preDownloadNumPrev > 0`，注释原话「相邻章预取跟随
    // 「向后 / 向前预下载」设置：该方向为 0 就不预取相邻章」（用在 `:1123`/`:1153`/`:1187`/
    // `:1387-1388`/`:1407-1408`/`:1433`/`:1436`/`:1830`）。本地字段方向：
    // `preloadBehind` = `preDownloadNum`（向后）、`preloadAhead` = `preDownloadNumPrev`（向前）。
    const cacheSettings = appContainer().cacheSettings.get();
    const candidates: number[] = [];
    if (cacheSettings.preloadBehind > 0) {
      candidates.push(currentChapter + 1);
    }
    if (cacheSettings.preloadAhead > 0) {
      candidates.push(currentChapter - 1);
    }
    const now = Date.now();
    for (const target of candidates) {
      if (target < 0 || target >= this.getChapterCount()) { continue; }
      if (this.hasChapterPages(target)) { continue; }
      // 请求只在路上，不是永久放弃：宿主可能因为「这一章刚刚变成正文」、
      // 章节标题还没读出来等原因静默不回应，回应对阅读页就是永不到达。
      // 早前只比章号，一旦这种静默发生，在途记录会一直停在那个章号上，
      // 之后每次 rebuild 都被这一句挡掉，邻章再也排不出来——章末就只能滚进
      // 一张空白承接页，跨章那一下自然不是首尾相连。这里给在途请求设一个
      // 超时窗口，过了就允许重发。
      const pendingAt = this.pendingAdjacentChapterAt.get(target);
      if (this.pendingAdjacentChapters.has(target) && pendingAt !== undefined &&
        now - pendingAt < ReaderPageStatics.ADJACENT_REQUEST_TIMEOUT_MS) {
        continue;
      }
      // 只判「下发过」不够：页表窗口是 ±1 章（`mergeChapterPages`），
      // 往前读两章之后，目标章那批页已经被淘汰，此时若仍按 delivered 记账
      // 跳过，这一章就永远不再请求 —— 往回跨章时页表里没有它的页，只能靠
      // 占位页承接，跨章那一下就不是首尾相连。所以与 `onAdjacentChapterChanged`
      // 里的判据保持一致：下发过**且页还在**才跳过。
      if (this.deliveredAdjacentChapters.has(target) && this.hasChapterPages(target)) { continue; }
      this.pendingAdjacentChapters.add(target);
      this.pendingAdjacentChapterAt.set(target, now);
      console.info(`[ReaderBench] adjacentRequest chapter=${target} from=${currentChapter}`);
      this.onRequestAdjacentChapter(target);
    }
  }

  requestFullBookPagination(): void {
    // 批 2 验收打点：needs=1 说明页脚确实配了「全文页数」类占位符，
    // skipScroll=1 说明本次是滚动模式、全书分页被跳过（改前会照跑不误）。
    console.info(`[ReaderBench] fullBookPagination skipScroll=${this.effectivePageAnim() === 3 ? 1 : 0} needs=${this.needsFullBookPageData() ? 1 : 0}`);
    // 滚动模式的进度不走页数（getWholeBookPageIndex / getWholeBookPageCount 直接返回 -1），
    // 全书逐章分页算完没人读，却会占住排版线程，是换章顿挫的来源之一。
    // 并入早退：既不再启动，也借现有代际清理打断正在跑的任务并清掉已算结果。
    if (!this.needsFullBookPageData() || !this.book.isLocal || this.book.contentPath === undefined ||
      this.effectivePageAnim() === 3) {
      if (this.fullBookPaginationKey !== '' || this.fullBookPageCounts.length > 0) {
        this.fullBookPaginationGeneration++;
        this.fullBookPaginationKey = '';
        this.fullBookPageCounts = [];
        this.fullBookPaginationReady = false;
      }
      return;
    }
    if (this.readerContentWidth <= 0 || this.viewportHeight <= 0) { return; }
    const key = this.getFullBookPaginationLayoutKey();
    if (this.fullBookPaginationKey === key) { return; }
    // 批5：排版输入变了，旧章快照全部作废，否则拿旧页表套新字号。
    ReaderChapterPageCache.clear();
    this.fullBookPaginationKey = key;
    this.fullBookPaginationReady = false;
    this.fullBookPageCounts = [];
    const generation = ++this.fullBookPaginationGeneration;
    this.paginateFullBookPages(key, generation).catch(() => {
      if (generation === this.fullBookPaginationGeneration) {
        this.fullBookPaginationKey = '';
        this.fullBookPageCounts = [];
        this.fullBookPaginationReady = false;
      }
    });
  }

  needsFullBookPageData(): boolean {
    const values: number[] = [
      this.infoSettings.tipHeaderLeft, this.infoSettings.tipHeaderMiddle, this.infoSettings.tipHeaderRight,
      this.infoSettings.tipFooterLeft, this.infoSettings.tipFooterMiddle, this.infoSettings.tipFooterRight
    ];
    const templates: string[] = [
      this.infoSettings.customTipHeaderLeft, this.infoSettings.customTipHeaderMiddle,
      this.infoSettings.customTipHeaderRight, this.infoSettings.customTipFooterLeft,
      this.infoSettings.customTipFooterMiddle, this.infoSettings.customTipFooterRight
    ];
    for (let index = 0; index < values.length; index++) {
      const value = values[index] ?? 0;
      const template = templates[index] ?? '';
      if (value === 19 || value === 20 || (value === 18 &&
        (template.includes('{FullPageIndex}') || template.includes('{FullPageSize}')))) {
        return true;
      }
    }
    return false;
  }

  /**
   * 拼跨章窗口页表（对应上游 `retainChapterWindow`，
   * `ReaderPageNavigator.kt:36-43`）：保留当前章 ±1 章的页，当前章一律用本次
   * 新排的页，邻章页来自换章时 `onReaderContentChanged` 保留下来的旧页
   * （本轮不预取、不流式发布、不做增量分页）。
   *
   * 上游还保留 `it.id.chapterIndex == displayedChapterIndex` 的显示章；本地
   * displayedChapterIndex 恒等于当前章，已落在 ±1 范围内，故不另设参数。
   * 结果按 (chapterIndex, pageIndex) 升序，保证 `ReaderCanvasWindow.of()` 的
   * previous/current/next 连续、`locateOrNull` 的 break 成立。
   * `retainChapterWindow` 按任务书不单独暴露，就地写在这里。
   */
  mergeChapterPages(
    currentChapterPages: LocalReaderPage[], chapterIndex: number): LocalReaderPage[] {
    const windowPages: LocalReaderPage[] = [];
    for (const page of this.localReaderPages) {
      const pageChapter = page.chapterIndex ?? 0;
      // 当前章用新排的页，旧页表里同章的页一律丢弃，避免新旧页混用。
      if (pageChapter === chapterIndex) { continue; }
      if (pageChapter < chapterIndex - 1 || pageChapter > chapterIndex + 1) { continue; }
      windowPages.push(page);
    }
    for (const page of currentChapterPages) {
      windowPages.push(page);
    }
    windowPages.sort((left: LocalReaderPage, right: LocalReaderPage): number => {
      const chapterDelta = (left.chapterIndex ?? 0) - (right.chapterIndex ?? 0);
      if (chapterDelta !== 0) { return chapterDelta; }
      return (left.pageIndex ?? 0) - (right.pageIndex ?? 0);
    });
    return windowPages;
  }

  /**
   * 把某一章的页换进窗口页表（页层批次 4，邻章预排专用）。
   *
   * 与 `mergeChapterPages` 的区别：那个是「当前章整章替换」——新页属于
   * `chapterIndex`，同章的旧页一律丢弃。邻章预排的新页**不属于当前章**，
   * 用它会把当前章页删光。这里只替换 `chapterIndex` 那一章的旧页，
   * 其余章原样保留，当前章的页与下标一个都不动。
   *
   * 结果同样按 (chapterIndex, pageIndex) 升序，保证窗口四页连续。
   */
  mergeAdjacentChapterPages(
    chapterPages: LocalReaderPage[], chapterIndex: number): LocalReaderPage[] {
    const merged: LocalReaderPage[] = [];
    for (const page of this.localReaderPages) {
      if ((page.chapterIndex ?? 0) === chapterIndex) { continue; }
      merged.push(page);
    }
    for (const page of chapterPages) {
      merged.push(page);
    }
    merged.sort((left: LocalReaderPage, right: LocalReaderPage): number => {
      const chapterDelta = (left.chapterIndex ?? 0) - (right.chapterIndex ?? 0);
      if (chapterDelta !== 0) { return chapterDelta; }
      return (left.pageIndex ?? 0) - (right.pageIndex ?? 0);
    });
    return merged;
  }

  /**
   * 章边界占位页：把「还没有正文的那一侧」变成页表里的一张真页（页层批次 4）。
   *
   * 批 2 让「已经排进页表的邻章」有画面，但首次进章、预读还没回来的时候，
   * 章末之外仍然什么都没有——滚到头就没有页可以承接。这里在页表两端各补一张，
   * 让滚动位移算得到它、画布堆得下它。
   *
   * **章的归属是整件事的关键**：占位页的 `chapterIndex` 填「目标章」章号，
   * 不是当前章。填当前章会让 `chapterPosition()` 把它算进本章页数（页码变成
   * 「第 N 页 / 共 N+1 页」、进度分母偏大）；填目标章则让 `chapterPosition`
   * 按章过滤时绕开它，而 `mergeChapterPages` / `mergeAdjacentChapterPages`
   * 在真页到达时按章整体丢弃，占位页自动清理。
   *
   * 只补真缺的那一侧：已有真页就不补，免得真页和占位页同时存在。
   */
  insertBoundaryPlaceholders(pages: LocalReaderPage[], chapterIndex: number): void {
    if (!this.usesCanvasScroll()) { return; }
    // B-101 已接入：判定收敛到 ReaderPageIdentity.missingAdjacentChapters
    // （上游 ReaderPageNavigator.kt:82-92）——「书里存在、页表里完全没有这一章」才补；
    // 占位页本身算「已有」，否则每次重建都会越补越多。
    // 取本章第一张**真页**当锚点：`missingAdjacentChapters` 对占位页返回空表。
    let anchorIndex = -1;
    for (let index = 0; index < pages.length; index++) {
      const page = pages[index];
      if (page === undefined) { continue; }
      if ((page.chapterIndex ?? 0) === chapterIndex && page.messageText === undefined) {
        anchorIndex = index;
        break;
      }
    }
    if (anchorIndex < 0) { return; }
    for (const missingChapter of missingAdjacentChapters(pages, anchorIndex, this.getChapterCount())) {
      if (missingChapter > chapterIndex) {
        pages.push(this.boundaryPlaceholderPage('', missingChapter));
      } else {
        pages.unshift(this.boundaryPlaceholderPage('', missingChapter));
      }
    }
  }

  /**
   * 排版收尾：进度上报、整书页数请求、书签目标消费（#1013 从 `rebuildReaderPages` 抽出）。
   *
   * 同步路径与流式路径都要跑这一步，抽出来避免两条路径的收尾动作分叉。
   */
  finishReaderPagination(forceProgressCommit: boolean): void {
    // 书签目标必须在清空之前取：清空后再判就永远是「没消费过」。
    const consumedBookmarkTarget = this.pendingBookmarkTargetPosition >= 0;
    this.pendingBookmarkTargetPosition = -1;
    if (this.effectivePageAnim() !== 3 && forceProgressCommit) {
      this.readerProgressControllerLogic.reportReaderPageProgress();
    } else {
      this.syncProgressIndexFromPosition();
    }
    this.requestFullBookPagination();
    // 页表已定型，登记给朗读会话（上游 `ReadBook.readerPagination` 在每次换页表后更新）。
    this.registerReaderPaginationSnapshot();
    if (consumedBookmarkTarget) { this.onBookmarkTargetConsumed(); }
    // 页表定型后预取本章出现的头像（上游 CastRenderOptions.kt:56-59 在 load 时就预热）。
    this.prefetchReaderCastAvatars();
  }

  /** 防抖调度：同一轮内多次调用只留最后一次真正的重排。 */
  scheduleReaderPaginationRebuild(): void {
    this.refreshReaderFontFamilies();
    if (this.paginationRebuildTimer >= 0) {
      clearTimeout(this.paginationRebuildTimer);
    }
    const delay = this.paginationRebuildDelayMillis;
    this.paginationRebuildDelayMillis = ReaderPageStatics.PAGINATION_DEBOUNCE_MILLIS;
    this.paginationRebuildTimer = setTimeout(() => {
      this.paginationRebuildTimer = -1;
      // 这一轮如果只有图片尺寸变了，语义解析与高亮结果都没变，跳过那两步只重分页。
      const incremental = this.imageSizesRebuildPending;
      this.imageSizesRebuildPending = false;
      // 批 3 确认打点：标记这次 rebuild 来自防抖合并回调（@Prop 批量更新）。
      console.info(`[ReaderBench] debouncedRebuild incremental=${incremental}`);
      this.rebuildReaderPages(false, incremental);
    }, delay);
  }

  /**
   * 把本章页表登记给朗读会话（上游 `ReadBook.readerPagination(index)`）。
   *
   * 只在页表定型后登记（`finishReaderPagination`），流式分页中途不登记——
   * 半张页表算出来的页起点会把朗读进度定位到错误的位置。
   */
  registerReaderPaginationSnapshot(): void {
    const chapterIndex = this.getChapterIndex();
    const chapterPages: LocalReaderPage[] = [];
    for (let index = 0; index < this.localReaderPages.length; index++) {
      const page = this.localReaderPages[index];
      if (page === undefined) { continue; }
      if ((page.chapterIndex ?? chapterIndex) === chapterIndex) { chapterPages.push(page); }
    }
    if (chapterPages.length === 0) {
      ReaderPaginationSnapshotStore.register(undefined);
      return;
    }
    const entry: ReaderPaginationSnapshotEntry = {
      bookUrl: this.book.contentPath ?? '',
      chapterIndex: chapterIndex,
      snapshot: buildPaginationSnapshot(chapterPages, chapterIndex,
        this.localSemanticContent.length, this.readerContentRevision),
      pages: chapterPages,
      body: this.localSemanticContent
    };
    ReaderPaginationSnapshotStore.register(entry);
  }

  /**
   * 模拟追读下的可读章数。未开启时返回 undefined（调用方用真实章数）。
   * 上游 Book.simulatedTotalChapterNum()，见 help/book/BookExtensions.kt:709-731：
   *   chaptersToUnlock = max(0, startChapter + daysPassed * dailyChapters)
   *   result = min(totalChapterNum, chaptersToUnlock)
   * daysPassed = startDate.daysUntil(today) + 1，解析失败或未设置都回落到 1。
   */
  simulatedChapterCount(realCount: number): number | undefined {
    if (this.book.readSimulating !== true) {
      return undefined;
    }
    const start = this.book.startDate;
    let daysPassed = 1;
    if (start !== undefined && start.length >= 10) {
      const parts = start.split('-');
      const year = Number(parts[0]);
      const month = Number(parts[1]);
      const day = Number(parts[2]);
      if (Number.isInteger(year) && Number.isInteger(month) && Number.isInteger(day)) {
        // 自己拆年月日再 Date.UTC：Date.parse('yyyy-MM-dd') 按 UTC 解析，
        // 与 Date.now() 的本地口径混用会跨时区偏一天。
        const startUtc = Date.UTC(year, month - 1, day);
        const now = new Date();
        const todayUtc = Date.UTC(now.getFullYear(), now.getMonth(), now.getDate());
        daysPassed = Math.max(1, Math.floor((todayUtc - startUtc) / 86400000) + 1);
      }
    }
    const startChapter = Math.max(0, this.book.startChapter ?? 0);
    const daily = Math.max(0, this.book.dailyChapters ?? 3);
    const unlock = Math.max(0, startChapter + daysPassed * daily);
    // realCount 必须是真实章数；追到最新就停在这里。
    return Math.min(realCount, unlock);
  }
}
