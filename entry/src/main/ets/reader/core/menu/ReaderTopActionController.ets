/**
 * 顶部动作栏（动作分页/可见项/标题胶囊/选中态）
 *
 * 从 `pages/ReaderPage.ets` 抽出（批12 拆分 ReaderPage，B 方案）。
 *
 * 搬迁纪律：方法体逐字照抄；页面侧的 `this.xxx` 由本类的同名访问器 / 转发方法解析，
 * 因此被搬方法体一行未改。
 */

import { Book } from '../../../model/Book';
import { BookRepository } from '../../../data/repository/BookRepository';
import { ChapterDownloadQueue } from '../../../bookSource/ChapterDownloadQueue';
import { READER_ACTION_OPTIONS, ReaderActionContext, ReaderActionOption, ReaderBottomActionConfig, ReaderControlKind, isReaderActionApplicable } from '../../../data/repository/ReaderSettingsRepository';
import { ReadAloudSettingsSnapshot } from '../../../data/repository/ReadAloudSettingsRepository';
import { appContainer } from '../../../di/AppContainer';
import { pageStart } from '../navigation/ReaderPageIdentity';
import { settings } from '@kit.BasicServicesKit';

/**
 * 页面 struct 上被本簇方法引用的静态常量镜像（改名 ReaderPageStatics，
 * 避免与页面同名 struct 在类型空间冲突）。
 * struct 搬不走，但这些值是布局/标识常量，镜像后方法体只需把前缀换成本类名。
 */
class ReaderPageStatics {
  static readonly MAX_TITLE_BAR_ACTIONS: number = 6;
}

/** ReaderTopActionController 所需的宿主能力。页面侧用 struct 直接实现本接口。 */
export interface ReaderTopActionHost {
  // ---- 状态（页面 @State / @Prop / 字段的 get/set 桥）----
  getAutoPageActive(): boolean;
  getBook(): Book;
  getBookSourceCustomButton(): boolean;
  getBookSourceLoginUrl(): string;
  getBottomActions(): ReaderBottomActionConfig[];
  getBottomItemsPerRow(): number;
  getBottomRowCount(): number;
  getChapterPayable(): boolean;
  getCurrentBottomActionPage(): number;
  getEffectiveReplaceRuleIds(): number[];
  getEyeProtectionActive(): boolean;
  getMoreActionMenuId(): string;
  setMoreActionMenuId(next: string): void;
  getOverflowVisible(): boolean;
  setOverflowVisible(next: boolean): void;
  getReadAloudActive(): boolean;
  getReadAloudCapsuleSettings(): ReadAloudSettingsSnapshot;
  getReadMenuTopBarTitleCapsule(): boolean;
  getSliderProgressIndex(): number;
  getTextProcessingVisible(): boolean;
  setTextProcessingVisible(next: boolean): void;
  getTitleBarCompact(): boolean;
  getTitleBarMode(): string;
  getTopActions(): ReaderBottomActionConfig[];
  getOnDisableSource(): () => void;
  setOnDisableSource(next: () => void): void;
  getOnOpenAiChat(): () => void;
  setOnOpenAiChat(next: () => void): void;
  getOnOpenChapterSummary(): () => void;
  setOnOpenChapterSummary(next: () => void): void;
  getOnOpenAiCurrentChapterRewrite(): () => void;
  setOnOpenAiCurrentChapterRewrite(next: () => void): void;
  getOnOpenCatalog(): () => void;
  setOnOpenCatalog(next: () => void): void;
  getOnOpenChangeSource(): () => void;
  setOnOpenChangeSource(next: () => void): void;
  getOnOpenChapterPay(): () => void;
  setOnOpenChapterPay(next: () => void): void;
  getOnOpenReadAloud(): () => void;
  setOnOpenReadAloud(next: () => void): void;
  getOnOpenSearchContent(): (initialQuery?: string) => void;
  setOnOpenSearchContent(next: (initialQuery?: string) => void): void;
  getOnOpenSettings(): () => void;
  setOnOpenSettings(next: () => void): void;
  getOnOpenSourceEdit(): () => void;
  setOnOpenSourceEdit(next: () => void): void;
  getOnOpenSourceLogin(): () => void;
  setOnOpenSourceLogin(next: () => void): void;
  getOnOpenTocRule(): () => void;
  setOnOpenTocRule(next: () => void): void;
  getOnOpenVoiceCasting(): () => void;
  setOnOpenVoiceCasting(next: () => void): void;
  getOnRefreshCurrentChapter(): () => void;
  setOnRefreshCurrentChapter(next: () => void): void;
  getOnRefreshToc(): () => void;
  setOnRefreshToc(next: () => void): void;
  getOnRunSourceCustomButton(): (longClick: boolean) => void;
  setOnRunSourceCustomButton(next: (longClick: boolean) => void): void;
  getOnToggleEyeProtection(): () => void;
  setOnToggleEyeProtection(next: () => void): void;
  getOnToggleMultiRoleCast(): () => void;
  setOnToggleMultiRoleCast(next: () => void): void;
  getOnToggleUseMultiSpeaker(): () => void;
  setOnToggleUseMultiSpeaker(next: () => void): void;
  getOnToggleNightMode(): () => void;
  setOnToggleNightMode(next: () => void): void;
  getOnToggleReadAloud(): () => void;
  setOnToggleReadAloud(next: () => void): void;
  getOnTurnChapterBoundary(): (delta: number) => void;
  setOnTurnChapterBoundary(next: (delta: number) => void): void;
  getOnUnavailableAction(): (message: string) => void;
  setOnUnavailableAction(next: (message: string) => void): void;

  // ---- 页面动作 ----
  getUIContext(): UIContext;
  addCurrentPageBookmark(): void;
  downloadCurrentBook(): void;
  /** 听书下载：上游 `ReadMenuActionDefs.kt:332-333` 点击派 `ShowSheet(AudioDownload)`。 */
  openAudioDownload(): void;
  getProgressSliderMaximum(): number;
  isPageProgressMode(): boolean;
  openCharsetDialog(): void;
  toggleAutoPage(): void;
}

/** 顶部动作栏（动作分页/可见项/标题胶囊/选中态） 逻辑。构造时接管宿主引用。 */
export class ReaderTopActionController {
  private host: ReaderTopActionHost;

  constructor(host: ReaderTopActionHost) {
    this.host = host;
  }

  // ===== 访问器：把页面侧 get/set 桥成「像字段一样」的成员 =====

  get autoPageActive(): boolean {
    return this.host.getAutoPageActive();
  }

  get book(): Book {
    return this.host.getBook();
  }

  get bookSourceCustomButton(): boolean {
    return this.host.getBookSourceCustomButton();
  }

  get bookSourceLoginUrl(): string {
    return this.host.getBookSourceLoginUrl();
  }

  get bottomActions(): ReaderBottomActionConfig[] {
    return this.host.getBottomActions();
  }

  get bottomItemsPerRow(): number {
    return this.host.getBottomItemsPerRow();
  }

  get bottomRowCount(): number {
    return this.host.getBottomRowCount();
  }

  get chapterPayable(): boolean {
    return this.host.getChapterPayable();
  }

  get currentBottomActionPage(): number {
    return this.host.getCurrentBottomActionPage();
  }

  get effectiveReplaceRuleIds(): number[] {
    return this.host.getEffectiveReplaceRuleIds();
  }

  get eyeProtectionActive(): boolean {
    return this.host.getEyeProtectionActive();
  }

  get moreActionMenuId(): string {
    return this.host.getMoreActionMenuId();
  }

  set moreActionMenuId(next: string) {
    this.host.setMoreActionMenuId(next);
  }

  get overflowVisible(): boolean {
    return this.host.getOverflowVisible();
  }

  set overflowVisible(next: boolean) {
    this.host.setOverflowVisible(next);
  }

  get readAloudActive(): boolean {
    return this.host.getReadAloudActive();
  }

  get readAloudCapsuleSettings(): ReadAloudSettingsSnapshot {
    return this.host.getReadAloudCapsuleSettings();
  }

  get readMenuTopBarTitleCapsule(): boolean {
    return this.host.getReadMenuTopBarTitleCapsule();
  }

  get sliderProgressIndex(): number {
    return this.host.getSliderProgressIndex();
  }

  get textProcessingVisible(): boolean {
    return this.host.getTextProcessingVisible();
  }

  set textProcessingVisible(next: boolean) {
    this.host.setTextProcessingVisible(next);
  }

  get titleBarCompact(): boolean {
    return this.host.getTitleBarCompact();
  }

  get titleBarMode(): string {
    return this.host.getTitleBarMode();
  }

  get topActions(): ReaderBottomActionConfig[] {
    return this.host.getTopActions();
  }

  get onDisableSource(): () => void {
    return this.host.getOnDisableSource();
  }

  set onDisableSource(next: () => void) {
    this.host.setOnDisableSource(next);
  }

  get onOpenAiChat(): () => void {
    return this.host.getOnOpenAiChat();
  }

  set onOpenAiChat(next: () => void) {
    this.host.setOnOpenAiChat(next);
  }

  get onOpenChapterSummary(): () => void {
    return this.host.getOnOpenChapterSummary();
  }

  set onOpenChapterSummary(next: () => void) {
    this.host.setOnOpenChapterSummary(next);
  }

  get onOpenAiCurrentChapterRewrite(): () => void {
    return this.host.getOnOpenAiCurrentChapterRewrite();
  }

  set onOpenAiCurrentChapterRewrite(next: () => void) {
    this.host.setOnOpenAiCurrentChapterRewrite(next);
  }

  get onOpenCatalog(): () => void {
    return this.host.getOnOpenCatalog();
  }

  set onOpenCatalog(next: () => void) {
    this.host.setOnOpenCatalog(next);
  }

  get onOpenChangeSource(): () => void {
    return this.host.getOnOpenChangeSource();
  }

  set onOpenChangeSource(next: () => void) {
    this.host.setOnOpenChangeSource(next);
  }

  get onOpenChapterPay(): () => void {
    return this.host.getOnOpenChapterPay();
  }

  set onOpenChapterPay(next: () => void) {
    this.host.setOnOpenChapterPay(next);
  }

  get onOpenReadAloud(): () => void {
    return this.host.getOnOpenReadAloud();
  }

  set onOpenReadAloud(next: () => void) {
    this.host.setOnOpenReadAloud(next);
  }

  get onOpenSearchContent(): (initialQuery?: string) => void {
    return this.host.getOnOpenSearchContent();
  }

  set onOpenSearchContent(next: (initialQuery?: string) => void) {
    this.host.setOnOpenSearchContent(next);
  }

  get onOpenSettings(): () => void {
    return this.host.getOnOpenSettings();
  }

  set onOpenSettings(next: () => void) {
    this.host.setOnOpenSettings(next);
  }

  get onOpenSourceEdit(): () => void {
    return this.host.getOnOpenSourceEdit();
  }

  set onOpenSourceEdit(next: () => void) {
    this.host.setOnOpenSourceEdit(next);
  }

  get onOpenSourceLogin(): () => void {
    return this.host.getOnOpenSourceLogin();
  }

  set onOpenSourceLogin(next: () => void) {
    this.host.setOnOpenSourceLogin(next);
  }

  get onOpenTocRule(): () => void {
    return this.host.getOnOpenTocRule();
  }

  set onOpenTocRule(next: () => void) {
    this.host.setOnOpenTocRule(next);
  }

  get onOpenVoiceCasting(): () => void {
    return this.host.getOnOpenVoiceCasting();
  }

  set onOpenVoiceCasting(next: () => void) {
    this.host.setOnOpenVoiceCasting(next);
  }

  get onRefreshCurrentChapter(): () => void {
    return this.host.getOnRefreshCurrentChapter();
  }

  set onRefreshCurrentChapter(next: () => void) {
    this.host.setOnRefreshCurrentChapter(next);
  }

  get onRefreshToc(): () => void {
    return this.host.getOnRefreshToc();
  }

  set onRefreshToc(next: () => void) {
    this.host.setOnRefreshToc(next);
  }

  get onRunSourceCustomButton(): (longClick: boolean) => void {
    return this.host.getOnRunSourceCustomButton();
  }

  set onRunSourceCustomButton(next: (longClick: boolean) => void) {
    this.host.setOnRunSourceCustomButton(next);
  }

  get onToggleEyeProtection(): () => void {
    return this.host.getOnToggleEyeProtection();
  }

  set onToggleEyeProtection(next: () => void) {
    this.host.setOnToggleEyeProtection(next);
  }

  get onToggleMultiRoleCast(): () => void {
    return this.host.getOnToggleMultiRoleCast();
  }

  set onToggleMultiRoleCast(next: () => void) {
    this.host.setOnToggleMultiRoleCast(next);
  }

  get onToggleUseMultiSpeaker(): () => void {
    return this.host.getOnToggleUseMultiSpeaker();
  }

  set onToggleUseMultiSpeaker(next: () => void) {
    this.host.setOnToggleUseMultiSpeaker(next);
  }

  get onToggleNightMode(): () => void {
    return this.host.getOnToggleNightMode();
  }

  set onToggleNightMode(next: () => void) {
    this.host.setOnToggleNightMode(next);
  }

  get onToggleReadAloud(): () => void {
    return this.host.getOnToggleReadAloud();
  }

  set onToggleReadAloud(next: () => void) {
    this.host.setOnToggleReadAloud(next);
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

  getUIContext(): UIContext {
    return this.host.getUIContext();
  }

  // ===== 簇外页面方法的同名转发（方法体因此不用改） =====

  addCurrentPageBookmark(): void {
    this.host.addCurrentPageBookmark();
  }

  downloadCurrentBook(): void {
    this.host.downloadCurrentBook();
  }

  /** 听书下载：转发到页面的 openAudioDownload（与"更多操作"同一条面板链路）。 */
  openAudioDownload(): void {
    this.host.openAudioDownload();
  }

  getProgressSliderMaximum(): number {
    return this.host.getProgressSliderMaximum();
  }

  isPageProgressMode(): boolean {
    return this.host.isPageProgressMode();
  }

  openCharsetDialog(): void {
    this.host.openCharsetDialog();
  }

  toggleAutoPage(): void {
    this.host.toggleAutoPage();
  }

  // ===== 以下方法体逐字照抄自 ReaderPage.ets =====

  getBottomActionPages(): ReaderControlKind[][][] {
    const actions: ReaderControlKind[] = [];
    const context: ReaderActionContext = this.readerActionContext();
    this.bottomActions.forEach((item: ReaderBottomActionConfig) => {
      const option = READER_ACTION_OPTIONS.find((action: ReaderActionOption) => action.id === item.id);
      if (item.enabled && option !== undefined &&
        isReaderActionApplicable(option.id, context)) {
        actions.push(option.id);
      }
    });
    if (actions.length === 0) { return []; }
    const itemsPerRow = Math.max(2, Math.min(8, this.bottomItemsPerRow));
    const rowCount = Math.max(1, Math.min(2, this.bottomRowCount));
    const pageSize = itemsPerRow * rowCount;
    const pages: ReaderControlKind[][][] = [];
    for (let pageStart = 0; pageStart < actions.length; pageStart += pageSize) {
      const pageActions = actions.slice(pageStart, pageStart + pageSize);
      const rows: ReaderControlKind[][] = [];
      for (let rowStart = 0; rowStart < pageActions.length; rowStart += itemsPerRow) {
        rows.push(pageActions.slice(rowStart, rowStart + itemsPerRow));
      }
      pages.push(rows);
    }
    return pages.length > 0 ? pages : [[actions]];
  }

  getVisibleTopActions(): ReaderBottomActionConfig[] {
    const context: ReaderActionContext = this.readerActionContext();
    const actions: ReaderBottomActionConfig[] = this.topActions.filter((item: ReaderBottomActionConfig) => {
      const option = READER_ACTION_OPTIONS.find((candidate: ReaderActionOption) => candidate.id === item.id);
      return item.enabled && option !== undefined &&
        isReaderActionApplicable(option.id, context);
    });
    if (this.titleBarCompact) {
      // 上游 ReadMenuActionDefs.kt:506：精简顶部按钮时直接退回只显示「更多」。
      return [{ id: 'more_actions', enabled: true }];
    }
    if (actions.length > 0) {
      // 上游 `ReadMenuActionDefs.kt:76` `MAX_TITLE_BAR_ACTIONS = 6`，`:493-517` 用 `take(6)`
      // 直接丢弃第 7 个及之后的动作（上游没有溢出菜单概念），这里按同一口径截断。
      // 顺序即配置顺序：上游 `ReadMenuActionDefs.kt:493-518` 是
      // `.filter { enabled }.mapNotNull { defs }.filter { applicable }.take(6)`，不反转。
      // 原先这里写了 `reverse()`，依据是「Row 中后插入靠左」——该前提在本页不成立：
      // `readerTopActionGroup()`（`:2875`）两个分支都用 `ForEach(this.getVisibleTopActions(), …)`
      // 正序渲染，第一个元素就是最左，反转只会把「更多」顶到最左。
      return actions.slice(0, ReaderPageStatics.MAX_TITLE_BAR_ACTIONS);
    }
    return [{ id: 'more_actions', enabled: true }];
  }

  getTopActionKind(id: string): ReaderControlKind {
    const option = READER_ACTION_OPTIONS.find((candidate: ReaderActionOption) => candidate.id === id);
    return option?.id ?? 'more_actions';
  }

  /** 顶栏是否显示行内书名（非胶囊模式且模式为 "0" 或 "2"）。 */
  readerTitleInlineVisible(): boolean {
    return !this.readMenuTopBarTitleCapsule && this.titleBarMode !== '1' && this.titleBarMode !== '3';
  }

  /** 顶栏是否显示独立的书名行（模式 "1"，上游 `ReadBookMenuBarTitle.kt:239`）。 */
  readerTitleOwnLineVisible(): boolean {
    return !this.readMenuTopBarTitleCapsule && this.titleBarMode === '1';
  }

  /** 顶栏是否显示章节行（模式 "0" 或 "1"，上游 `ReadBookMenuBarTitle.kt:259`）。 */
  readerChapterLineVisible(): boolean {
    return !this.readMenuTopBarTitleCapsule &&
      (this.titleBarMode === '0' || this.titleBarMode === '1');
  }

  /** 顶栏是否显示胶囊（非模式 "3"；上游 `ReadBookMenuBarTitle.kt:198`）。 */
  readerTitleCapsuleVisible(): boolean {
    return this.readMenuTopBarTitleCapsule && this.titleBarMode !== '3';
  }

  /**
   * 底栏按钮右上角角标数。上游 `ReadBookMenuBarTool.kt:337` 只给「替换净化」按钮
   * （`replace_badge`）挂角标，值取 `state.effectiveReplaceCount` —— 即**本章真正被改写过**
   * 的规则条数（`ContentProcessor.kt:202` 只有 `mContent != tmp` 才计入），不是「已启用条数」。
   * 本地在 `BookRepository.rememberEffectiveReplaceRules` 里按章缓存同一口径。
   */
  getBottomActionBadgeCount(kind: ReaderControlKind): number {
    if (kind !== 'replace_badge') { return 0; }
    return this.effectiveReplaceRuleIds.length;
  }

  getBottomActionPageIndex(): number {
    return Math.max(0, Math.min(this.currentBottomActionPage, this.getBottomActionPages().length - 1));
  }

  getBottomActionLabel(kind: string): string {
    const option = READER_ACTION_OPTIONS.find((item: ReaderActionOption) => item.id === kind);
    return option?.label ?? kind;
  }

  selectBottomAction(kind: ReaderControlKind): void {
    if (kind === 'catalog') { this.onOpenCatalog(); }
    else if (kind === 'search') { this.onOpenSearchContent(); }
    else if (kind === 'autoPage') { this.toggleAutoPage(); }
    else if (kind === 'voice') { this.onToggleReadAloud(); }
    else if (kind === 'settings') { this.onOpenSettings(); }
    else if (kind === 'addBookmark') { this.addCurrentPageBookmark(); }
    else if (kind === 'theme') { this.onToggleNightMode(); }
    else if (kind === 'eye_protection') { this.onToggleEyeProtection(); }
    else if (kind === 'prev_chapter') { this.onTurnChapterBoundary(-1); }
    else if (kind === 'next_chapter') { this.onTurnChapterBoundary(1); }
    // 上游 `ReadMenuActionDefs.kt:443-449` 的 `replace` 与 `replace_badge` 是同一个面板，
    // 区别只在后者右上角多一枚「本章命中条数」角标。
    else if (kind === 'replace' || kind === 'replace_badge') { this.textProcessingVisible = true; }
    else if (kind === 'more_actions') { this.moreActionMenuId = ''; this.overflowVisible = true; }
    else if (kind === 'charset') { this.openCharsetDialog(); }
    else if (kind === 'toc_rule') { this.onOpenTocRule(); }
    // 上游 `ReadMenuActionDefs.kt:470-477`：点「多人朗读」/「多人配音」都直接翻转开关
    // （isActive 分别取 state.useMultiSpeaker / state.multiRoleCast）。
    else if (kind === 'multi_role_read') { this.onToggleUseMultiSpeaker(); }
    else if (kind === 'multi_role_cast') { this.onToggleMultiRoleCast(); }
    // 上游 `ReadMenuActionDefs.kt:478`：`cast_table` 无条件派 OpenBookVoiceCasting。
    else if (kind === 'cast_table') { this.onOpenVoiceCasting(); }
    // 顶栏/底栏与「更多操作」共用同一批动作实现（上游 ReadMenuActionDefs 与 MoreActionIds 同源）。
    else if (kind === 'change_source') { this.onOpenChangeSource(); }
    else if (kind === 'refresh') { this.onRefreshToc(); }
    else if (kind === 'refresh_current') { this.onRefreshCurrentChapter(); }
    else if (kind === 'download') { this.downloadCurrentBook(); }
    // 上游 `ReadMenuActionDefs.kt:332-333`：audio_download 派 `ShowSheet(AudioDownload)`。
    // 本地走页面 openAudioDownload（与"更多操作"入口 :520-521 完全同一条面板链路）。
    else if (kind === 'audio_download') { this.openAudioDownload(); }
    // 上游 `ReadMenuActionDefs.kt:333-363` 五个书源动作的分派：
    // source_login -> ShowLogin、source_pay -> PayAction、edit_source -> OpenSourceEdit、
    // disable_source -> DisableSource、ai_chat -> OpenAiChat。
    else if (kind === 'source_login') { this.onOpenSourceLogin(); }
    else if (kind === 'source_pay') { this.onOpenChapterPay(); }
    else if (kind === 'edit_source') { this.onOpenSourceEdit(); }
    else if (kind === 'disable_source') { this.onDisableSource(); }
    else if (kind === 'ai_chat') { this.onOpenAiChat(); }
    // 上游 `ReadMenuActionDefs.kt:465-469`：ai_summary / ai_rewrite 分别派
    // OpenChapterSummary / OpenAiCurrentChapterRewrite（本地两个面板都在阅读页内部）。
    else if (kind === 'ai_summary') { this.onOpenChapterSummary(); }
    else if (kind === 'ai_rewrite') { this.onOpenAiCurrentChapterRewrite(); }
    // 上游 `ReadMenuActionDefs.kt:337-341`：点「自定义按钮」传 false，长按传 true。
    else if (kind === 'source_custom_button') { this.onRunSourceCustomButton(false); }
    else { this.onUnavailableAction(this.getBottomActionLabel(kind) + '功能尚未迁移'); }
  }

  longSelectBottomAction(kind: ReaderControlKind): void {
    // 上游 `ReadMenuActionDefs.kt:395-445` 的 onLongClick：
    // `read_aloud -> OpenReadMenuRoute(ReadMenuRoute.ReadAloud)`、
    // `eye_protection -> ShowSheet(ReadBookSheet.EyeProtection)`。
    // 本地护眼开关落在阅读设置页（`ReaderSettingsPage.ets:3360-3368`），故长按进设置页。
    if (kind === 'voice') {
      this.onOpenReadAloud();
      return;
    }
    if (kind === 'eye_protection') {
      this.onOpenSettings();
      return;
    }
    // 上游 `ReadMenuActionDefs.kt:337-341`：自定义按钮的长按传 true（LONG_CLICK_CUSTOM_BUTTON）。
    if (kind === 'source_custom_button') {
      this.onRunSourceCustomButton(true);
    }
  }

  /**
   * 动作按钮是否处于激活态。上游 `ReadMenuActionDefs.kt:375-520` 的 `isActive` 只有六项：
   * `read_aloud = isReadAloudRunning`、`eye_protection = eyeProtectionActive`、
   * `auto_page = isAutoPage`、`translate = translationMode`、`multi_role_read = useMultiSpeaker`、
   * `multi_role_cast = multiRoleCast`，其余一律 false。
   *
   * 本地有状态来源的是前五项（`readAloudActive` / `eyeProtectionActive` / `autoPageActive` /
   * 朗读设置里的 `multiRoleCast` 与 `useMultiSpeaker`）；翻译本地没有对应状态字段，恒 false。
   */
  isReaderActionActive(kind: string): boolean {
    if (kind === 'autoPage' || kind === 'auto_page') { return this.autoPageActive; }
    if (kind === 'eye_protection') { return this.eyeProtectionActive; }
    if (kind === 'voice' || kind === 'read_aloud') { return this.readAloudActive; }
    if (kind === 'multi_role_read') { return this.readAloudCapsuleSettings.useMultiSpeaker === true; }
    if (kind === 'multi_role_cast') { return this.readAloudCapsuleSettings.multiRoleCast === true; }
    return false;
  }

  /**
   * 动作适用性判定的上下文：把上游 `ReadBookUiState` 的三个来源
   * （`isLocalBook` / `bookSource` / `chapterPayable`）收成一处，
   * 顶栏、浮动图标行、底栏、「更多操作」四处共用，避免判定口径漂移。
   */
  readerActionContext(): ReaderActionContext {
    return {
      isLocalBook: this.book.isLocal,
      sourceCustomButton: this.bookSourceCustomButton,
      sourceLoginUrl: this.bookSourceLoginUrl,
      chapterPayable: this.chapterPayable,
      format: this.book.format
    };
  }

  /**
   * 进度条的无障碍文案。上游 `ReadBookMenuBarBottom.kt:84-95` 用
   * `a11y_read_progress_page`（第 x / 共 y 页）或 `a11y_read_progress_chapter`（第 x / 共 y 章），
   * 选哪个看 `progressBarBehavior`（`ReadSettings.kt` 的 `progressBarBehavior`）。
   */
  getProgressAccessibilityText(): string {
    const maximum = Math.max(0, this.getProgressSliderMaximum());
    const total = maximum + 1;
    const current = Math.max(0, Math.min(maximum, Math.round(this.sliderProgressIndex))) + 1;
    if (this.isPageProgressMode()) {
      return `第 ${current} / 共 ${total} 页`;
    }
    return `第 ${current} / 共 ${total} 章`;
  }
}
