/**
 * 更多操作（动作分页/配置开关/排序）
 *
 * 从 `pages/ReaderPage.ets` 抽出（批12 拆分 ReaderPage，B 方案）。
 *
 * 搬迁纪律：方法体逐字照抄；页面侧的 `this.xxx` 由本类的同名访问器 / 转发方法解析，
 * 因此被搬方法体一行未改。
 */

import { AppLogSheet } from '../../../components/AppLogSheet';
import { Book } from '../../../model/Book';
import { ChapterDownloadQueue } from '../../../bookSource/ChapterDownloadQueue';
import { LocalReaderPage } from '../../../pages/LocalReaderPaginator';
import { ReadAloudAudioProgress } from '../../../data/repository/ReadAloudAudioRepository';
import { ReaderContentEditSheet } from '../../../components/ReaderContentEditSheet';
import { ReaderControlKind, isReaderActionApplicable } from '../../../data/repository/ReaderSettingsRepository';
import { ReaderMoreAction } from '../../../components/ReaderMoreActionsSheet';
import { ReaderMoreActionConfig } from '../../../data/repository/ReaderMoreActionsRepository';
import { ReaderMoreActionsSheet } from '../../../components/ReaderMoreActionsSheet';
import { ReaderTopActionController } from './ReaderTopActionController.ets';
import { Strings } from '../../../lib/Strings';
import { UiMenuItem } from '../../../components/UiMenu';
import { appContainer } from '../../../di/AppContainer';

const READER_MORE_ACTIONS: ReaderMoreAction[] = [
  { id: 'source_custom_button', label: '自定义按钮', glyph: 'profileSource', scopeLabel: '仅在线书籍', migrated: true },
  // 上游 MoreActionIds（ReadBookContract.kt:548-556）第 2-5 位：书源四项。
  // 适用性由 `isMoreActionApplicable` 复用 `isReaderActionApplicable` 判定，
  // 与顶栏/底栏同一口径（上游 ReadMenuActionDefs.kt:36-43 要求两处判定一致）。
  { id: 'source_login', label: '登录', glyph: 'profileWeb', scopeLabel: '仅在线书籍', migrated: true },
  { id: 'source_pay', label: '购买', glyph: 'profileSell', scopeLabel: '仅在线书籍', migrated: true },
  { id: 'edit_source', label: '编辑源', glyph: 'edit', scopeLabel: '仅在线书籍', migrated: true },
  { id: 'disable_source', label: '禁用源', glyph: 'lock', scopeLabel: '仅在线书籍', migrated: true },
  { id: 'change_source', label: '换源', glyph: 'swap', scopeLabel: '仅在线书籍', migrated: true },
  { id: 'refresh', label: '刷新章节', glyph: 'profileRefresh', scopeLabel: '仅在线书籍', migrated: true },
  { id: 'download', label: '离线缓存', glyph: 'cloudDownload', scopeLabel: '仅在线书籍', migrated: true },
  { id: 'audio_download', label: '听书下载', glyph: 'download', scopeLabel: '', migrated: true },
  // 上游 MoreActionIds 第 10 位 ai_chat → `ReadBookIntent.OpenAiChat`（`ReadMenuActionDefs.kt:463`）。
  { id: 'ai_chat', label: 'AI 对话', glyph: 'sparkles', scopeLabel: '', migrated: true },
  { id: 'edit_content', label: '编辑内容', glyph: 'edit', scopeLabel: '', migrated: true },
  { id: 'add_bookmark', label: '添加书签', glyph: 'bookmark', scopeLabel: '', migrated: true },
  { id: 'text_processing', label: '文本处理', glyph: 'profileFindReplace', scopeLabel: '', migrated: true },
  { id: 'reverse_content', label: '反转内容', glyph: 'swap', scopeLabel: '', migrated: true },
  { id: 're_segment', label: '重新分段', glyph: 'list', scopeLabel: '', migrated: true },
  { id: 'del_ruby', label: '删除ruby标签', glyph: 'delete', scopeLabel: '', migrated: true },
  { id: 'del_h', label: '删除h标签', glyph: 'delete', scopeLabel: '', migrated: true },
  { id: 'toc_rule', label: 'TXT 目录规则', glyph: 'profileRule', scopeLabel: '', migrated: true },
  { id: 'charset', label: '设置编码', glyph: 'info', scopeLabel: '', migrated: true },
  { id: 'image_style', label: '图片样式', glyph: 'book', scopeLabel: '', migrated: true },
  { id: 'page_anim', label: '本书翻页动画', glyph: 'profileSettings', scopeLabel: '', migrated: true },
  { id: 'simulated_reading', label: '模拟追读', glyph: 'book', scopeLabel: '', migrated: true },
  { id: 'get_progress', label: '拉取云端进度', glyph: 'profileHistory', scopeLabel: '', migrated: false },
  { id: 'cover_progress', label: '覆盖云端进度', glyph: 'profileHistory', scopeLabel: '', migrated: false },
  { id: 'highlight_rule', label: '高亮规则', glyph: 'profileRule', scopeLabel: '', migrated: true },
  { id: 'read_style', label: '阅读界面', glyph: 'profileSettings', scopeLabel: '', migrated: true },
  { id: 'bottom_button_config', label: '配置底部按钮', glyph: 'profileSettings', scopeLabel: '', migrated: true },
  { id: 'log', label: '日志', glyph: 'info', scopeLabel: '', migrated: true }
];
/**
 * 「配置更多菜单」这一条永远排在末尾。
 *
 * 为什么是函数不是模块级常量：它的 `label` 要取资源，而模块级常量在 import 期求值，
 * 那一刻 `setAppContext` 还没执行（`EntryAbility.onCreate` 才调），`Strings.get` 会抛
 * 「AppContext 尚未初始化」——真机表现为启动即崩。上游这条是在 Composable 里
 * `stringResource(R.string.more_actions_config)` 现取的，改成函数与上游时序一致。
 */
function moreActionConfigEntry(): ReaderMoreAction {
  return {
    id: 'configure_more_actions', label: Strings.get('more_actions_config'),
    glyph: 'settings', scopeLabel: '', migrated: true
  };
}

/** ReaderMoreActionController 所需的宿主能力。页面侧用 struct 直接实现本接口。 */
export interface ReaderMoreActionHost {
  // ---- 状态（页面 @State / @Prop / 字段的 get/set 桥）----
  getBook(): Book;
  getBookSourceLoginUrl(): string;
  getChapterPayable(): boolean;
  getChapterTitle(): string;
  getContent(): string;
  getCurrentPageIndex(): number;
  getDraftMoreActions(): ReaderMoreActionConfig[];
  setDraftMoreActions(next: ReaderMoreActionConfig[]): void;
  getHighlightRuleSheetVisible(): boolean;
  setHighlightRuleSheetVisible(next: boolean): void;
  getImageStyleMenuVisible(): boolean;
  setImageStyleMenuVisible(next: boolean): void;
  getLocalReaderPages(): LocalReaderPage[];
  getMoreActionConfigVisible(): boolean;
  setMoreActionConfigVisible(next: boolean): void;
  getMoreActionMenuId(): string;
  setMoreActionMenuId(next: string): void;
  getMoreActionShellTitle(): string;
  setMoreActionShellTitle(next: string): void;
  getMoreActionShellVisible(): boolean;
  setMoreActionShellVisible(next: boolean): void;
  getMoreActions(): ReaderMoreActionConfig[];
  getOverflowVisible(): boolean;
  setOverflowVisible(next: boolean): void;
  getPageAnimMenuVisible(): boolean;
  setPageAnimMenuVisible(next: boolean): void;
  getPendingBookmarkTargetPosition(): number;
  setPendingBookmarkTargetPosition(next: number): void;
  getSimReadDailyInput(): string;
  setSimReadDailyInput(next: string): void;
  getSimReadEnabled(): boolean;
  setSimReadEnabled(next: boolean): void;
  getSimReadStartChapterInput(): string;
  setSimReadStartChapterInput(next: string): void;
  getSimReadStartDate(): string;
  setSimReadStartDate(next: string): void;
  getSimulatedReadingVisible(): boolean;
  setSimulatedReadingVisible(next: boolean): void;
  getSourceMenuVisible(): boolean;
  setSourceMenuVisible(next: boolean): void;
  getTextProcessingVisible(): boolean;
  setTextProcessingVisible(next: boolean): void;
  getOnDisableSource(): () => void;
  setOnDisableSource(next: () => void): void;
  getOnOpenAiChat(): () => void;
  setOnOpenAiChat(next: () => void): void;
  getOnOpenBottomActionConfig(): () => void;
  setOnOpenBottomActionConfig(next: () => void): void;
  getOnOpenChangeSource(): () => void;
  setOnOpenChangeSource(next: () => void): void;
  getOnOpenChapterPay(): () => void;
  setOnOpenChapterPay(next: () => void): void;
  getOnOpenSettings(): () => void;
  setOnOpenSettings(next: () => void): void;
  getOnOpenSourceEdit(): () => void;
  setOnOpenSourceEdit(next: () => void): void;
  getOnOpenSourceLogin(): () => void;
  setOnOpenSourceLogin(next: () => void): void;
  getOnOpenTocRule(): () => void;
  setOnOpenTocRule(next: () => void): void;
  getOnRefreshToc(): () => void;
  setOnRefreshToc(next: () => void): void;
  getOnRunSourceCustomButton(): (longClick: boolean) => void;
  setOnRunSourceCustomButton(next: (longClick: boolean) => void): void;
  getOnSaveChapterContent(): (chapterIndex: number, title: string, body: string) => void;
  setOnSaveChapterContent(next: (chapterIndex: number, title: string, body: string) => void): void;
  getOnToggleDelTag(): (tag: number, enabled: boolean) => void;
  setOnToggleDelTag(next: (tag: number, enabled: boolean) => void): void;
  getOnToggleReSegment(): (enabled: boolean) => void;
  setOnToggleReSegment(next: (enabled: boolean) => void): void;

  // ---- 页面动作 ----
  getUIContext(): UIContext;
  readonly readerTopActionControllerLogic: ReaderTopActionController;
  addCurrentPageBookmark(): void;
  downloadCurrentBook(): void;
  getChapterIndex(): number;
  openAudioDownload(): void;
  openCharsetDialog(): void;
  openContentEditor(): void;
  openLogSheet(): void;
  reverseContentByCodePoint(content: string): string;
}

/** 更多操作（动作分页/配置开关/排序） 逻辑。构造时接管宿主引用。 */
export class ReaderMoreActionController {
  private host: ReaderMoreActionHost;

  constructor(host: ReaderMoreActionHost) {
    this.host = host;
  }

  // ===== 访问器：把页面侧 get/set 桥成「像字段一样」的成员 =====

  get book(): Book {
    return this.host.getBook();
  }

  get bookSourceLoginUrl(): string {
    return this.host.getBookSourceLoginUrl();
  }

  get chapterPayable(): boolean {
    return this.host.getChapterPayable();
  }

  get chapterTitle(): string {
    return this.host.getChapterTitle();
  }

  get content(): string {
    return this.host.getContent();
  }

  get currentPageIndex(): number {
    return this.host.getCurrentPageIndex();
  }

  get draftMoreActions(): ReaderMoreActionConfig[] {
    return this.host.getDraftMoreActions();
  }

  set draftMoreActions(next: ReaderMoreActionConfig[]) {
    this.host.setDraftMoreActions(next);
  }

  get highlightRuleSheetVisible(): boolean {
    return this.host.getHighlightRuleSheetVisible();
  }

  set highlightRuleSheetVisible(next: boolean) {
    this.host.setHighlightRuleSheetVisible(next);
  }

  get imageStyleMenuVisible(): boolean {
    return this.host.getImageStyleMenuVisible();
  }

  set imageStyleMenuVisible(next: boolean) {
    this.host.setImageStyleMenuVisible(next);
  }

  get localReaderPages(): LocalReaderPage[] {
    return this.host.getLocalReaderPages();
  }

  get moreActionConfigVisible(): boolean {
    return this.host.getMoreActionConfigVisible();
  }

  set moreActionConfigVisible(next: boolean) {
    this.host.setMoreActionConfigVisible(next);
  }

  get moreActionMenuId(): string {
    return this.host.getMoreActionMenuId();
  }

  set moreActionMenuId(next: string) {
    this.host.setMoreActionMenuId(next);
  }

  get moreActionShellTitle(): string {
    return this.host.getMoreActionShellTitle();
  }

  set moreActionShellTitle(next: string) {
    this.host.setMoreActionShellTitle(next);
  }

  get moreActionShellVisible(): boolean {
    return this.host.getMoreActionShellVisible();
  }

  set moreActionShellVisible(next: boolean) {
    this.host.setMoreActionShellVisible(next);
  }

  get moreActions(): ReaderMoreActionConfig[] {
    return this.host.getMoreActions();
  }

  get overflowVisible(): boolean {
    return this.host.getOverflowVisible();
  }

  set overflowVisible(next: boolean) {
    this.host.setOverflowVisible(next);
  }

  get pageAnimMenuVisible(): boolean {
    return this.host.getPageAnimMenuVisible();
  }

  set pageAnimMenuVisible(next: boolean) {
    this.host.setPageAnimMenuVisible(next);
  }

  get pendingBookmarkTargetPosition(): number {
    return this.host.getPendingBookmarkTargetPosition();
  }

  set pendingBookmarkTargetPosition(next: number) {
    this.host.setPendingBookmarkTargetPosition(next);
  }

  get simReadDailyInput(): string {
    return this.host.getSimReadDailyInput();
  }

  set simReadDailyInput(next: string) {
    this.host.setSimReadDailyInput(next);
  }

  get simReadEnabled(): boolean {
    return this.host.getSimReadEnabled();
  }

  set simReadEnabled(next: boolean) {
    this.host.setSimReadEnabled(next);
  }

  get simReadStartChapterInput(): string {
    return this.host.getSimReadStartChapterInput();
  }

  set simReadStartChapterInput(next: string) {
    this.host.setSimReadStartChapterInput(next);
  }

  get simReadStartDate(): string {
    return this.host.getSimReadStartDate();
  }

  set simReadStartDate(next: string) {
    this.host.setSimReadStartDate(next);
  }

  get simulatedReadingVisible(): boolean {
    return this.host.getSimulatedReadingVisible();
  }

  set simulatedReadingVisible(next: boolean) {
    this.host.setSimulatedReadingVisible(next);
  }

  get sourceMenuVisible(): boolean {
    return this.host.getSourceMenuVisible();
  }

  set sourceMenuVisible(next: boolean) {
    this.host.setSourceMenuVisible(next);
  }

  get textProcessingVisible(): boolean {
    return this.host.getTextProcessingVisible();
  }

  set textProcessingVisible(next: boolean) {
    this.host.setTextProcessingVisible(next);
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

  get onOpenBottomActionConfig(): () => void {
    return this.host.getOnOpenBottomActionConfig();
  }

  set onOpenBottomActionConfig(next: () => void) {
    this.host.setOnOpenBottomActionConfig(next);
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

  get onSaveChapterContent(): (chapterIndex: number, title: string, body: string) => void {
    return this.host.getOnSaveChapterContent();
  }

  set onSaveChapterContent(next: (chapterIndex: number, title: string, body: string) => void) {
    this.host.setOnSaveChapterContent(next);
  }

  get onToggleDelTag(): (tag: number, enabled: boolean) => void {
    return this.host.getOnToggleDelTag();
  }

  set onToggleDelTag(next: (tag: number, enabled: boolean) => void) {
    this.host.setOnToggleDelTag(next);
  }

  get onToggleReSegment(): (enabled: boolean) => void {
    return this.host.getOnToggleReSegment();
  }

  set onToggleReSegment(next: (enabled: boolean) => void) {
    this.host.setOnToggleReSegment(next);
  }

  getUIContext(): UIContext {
    return this.host.getUIContext();
  }

  get readerTopActionControllerLogic(): ReaderTopActionController {
    return this.host.readerTopActionControllerLogic;
  }

  // ===== 簇外页面方法的同名转发（方法体因此不用改） =====

  addCurrentPageBookmark(): void {
    this.host.addCurrentPageBookmark();
  }

  downloadCurrentBook(): void {
    this.host.downloadCurrentBook();
  }

  getChapterIndex(): number {
    return this.host.getChapterIndex();
  }

  openAudioDownload(): void {
    this.host.openAudioDownload();
  }

  openCharsetDialog(): void {
    this.host.openCharsetDialog();
  }

  openContentEditor(): void {
    this.host.openContentEditor();
  }

  openLogSheet(): void {
    this.host.openLogSheet();
  }

  reverseContentByCodePoint(content: string): string {
    return this.host.reverseContentByCodePoint(content);
  }

  // ===== 以下方法体逐字照抄自 ReaderPage.ets =====

  selectMoreAction(action: ReaderMoreAction): void {
    this.overflowVisible = false;
    // 选中任一动作即收起上次展开的三角态，避免下次开面板还残留高亮。
    this.moreActionMenuId = '';
    if (action.id === 'configure_more_actions') {
      this.openMoreActionConfig();
    } else if (action.id === 'add_bookmark') {
      this.addCurrentPageBookmark();
    } else if (action.id === 'edit_content') {
      this.openContentEditor();
    } else if (action.id === 'reverse_content') {
      const page = this.localReaderPages[this.currentPageIndex];
      this.pendingBookmarkTargetPosition = page?.startPosition ?? 0;
      this.onSaveChapterContent(this.getChapterIndex(), this.chapterTitle,
        this.reverseContentByCodePoint(this.content));
    } else if (action.id === 're_segment') {
      const page = this.localReaderPages[this.currentPageIndex];
      this.pendingBookmarkTargetPosition = page?.startPosition ?? 0;
      this.onToggleReSegment(this.book.reSegment !== true);
    } else if (action.id === 'del_ruby' || action.id === 'del_h') {
      const tag = action.id === 'del_ruby' ? 4 : 2;
      const enabled = ((this.book.delTag ?? 0) & tag) === 0;
      const page = this.localReaderPages[this.currentPageIndex];
      this.pendingBookmarkTargetPosition = page?.startPosition ?? 0;
      this.onToggleDelTag(tag, enabled);
    } else if (action.id === 'audio_download') {
      this.openAudioDownload();
    } else if (action.id === 'ai_chat') {
      this.onOpenAiChat();
    } else if (action.id === 'text_processing') {
      this.textProcessingVisible = true;
    } else if (action.id === 'charset') {
      this.openCharsetDialog();
    } else if (action.id === 'toc_rule') {
      this.onOpenTocRule();
    } else if (action.id === 'image_style') {
      this.imageStyleMenuVisible = true;
    } else if (action.id === 'page_anim') {
      // 上游 ReaderMoreActionsSheet.kt:207-211：page_anim 点一下直接展开单选菜单。
      this.pageAnimMenuVisible = true;
    } else if (action.id === 'simulated_reading') {
      // 打开面板时把已落库的四项灌进草稿，取消不改任何值。
      this.simReadEnabled = this.book.readSimulating === true;
      this.simReadStartDate = this.book.startDate ?? '';
      this.simReadDailyInput = `${this.book.dailyChapters ?? 3}`;
      this.simReadStartChapterInput = `${this.book.startChapter ?? 0}`;
      this.simulatedReadingVisible = true;
    } else if (action.id === 'read_style') {
      this.onOpenSettings();
    } else if (action.id === 'highlight_rule') {
      this.highlightRuleSheetVisible = true;
    } else if (action.id === 'bottom_button_config') {
      this.onOpenBottomActionConfig();
    } else if (action.id === 'change_source') {
      // 上游 MoreActionIds.change_source：整本换源（ChangeSourceSheet），与长按二级菜单「换源」同入口。
      this.onOpenChangeSource();
    } else if (action.id === 'refresh') {
      // 上游 MoreActionIds.refresh 走 ReadBookViewModel.loadChapterList：刷新的是**目录**。
      this.onRefreshToc();
    } else if (action.id === 'download') {
      this.downloadCurrentBook();
    } else if (action.id === 'log') {
      // 上游 MoreActionIds.log → AppLogSheet（书架页/详情页同一个日志面板）。
      this.openLogSheet();
    } else if (action.id === 'source_login') {
      // 上游 `ReadMenuActionDefs.kt:333-363`：source_login -> ShowLogin。
      this.onOpenSourceLogin();
    } else if (action.id === 'source_pay') {
      this.onOpenChapterPay();
    } else if (action.id === 'edit_source') {
      this.onOpenSourceEdit();
    } else if (action.id === 'disable_source') {
      this.onDisableSource();
    } else if (action.id === 'source_custom_button') {
      // 上游 `ReadMenuActionDefs.kt:337-341`：格子上点按传 false；长按由网格手势单独处理。
      this.onRunSourceCustomButton(false);
    } else {
      const option = this.getMoreAction(action.id);
      this.moreActionShellTitle = option?.label ?? action.label;
      this.moreActionShellVisible = true;
    }
  }

  /**
   * 书源下拉的条目。上游 `ReadBookMenuBarTitle.kt:639-690 ReadMenuSourceDropdown` 四项：
   * 「登录」只在书源配了 `loginUrl` 时出现，「章节付费」只在 `payVisible`（`state.chapterPayable`）时出现，
   * 「编辑源」「禁用源」恒出现。顺序与图标按上游原样。
   */
  readerSourceMenuItems(): UiMenuItem[] {
    const items: UiMenuItem[] = [];
    if (this.bookSourceLoginUrl.length > 0) {
      items.push({ key: 'source_login', title: Strings.get('login'), icon: 'profileWeb' });
    }
    if (this.chapterPayable) {
      items.push({ key: 'source_pay', title: Strings.get('chapter_pay'), icon: 'profileSell' });
    }
    items.push({ key: 'edit_source', title: Strings.get('edit_source'), icon: 'edit' });
    items.push({ key: 'disable_source', title: Strings.get('disable_source'), icon: 'lock' });
    return items;
  }

  selectReaderSourceMenuItem(key: string): void {
    // 上游每一项都是先 `onDismissRequest()` 再回调，这里保持一致。
    this.sourceMenuVisible = false;
    if (key === 'source_login') { this.onOpenSourceLogin(); return; }
    if (key === 'source_pay') { this.onOpenChapterPay(); return; }
    if (key === 'edit_source') { this.onOpenSourceEdit(); return; }
    if (key === 'disable_source') { this.onDisableSource(); }
  }

  /**
   * 「更多操作」格子的适用性。
   * 上游 `ReadMenuActionDefs.kt:36-43` 明确要求「更多操作」的 `applicable` 复用
   * `isReadMenuActionApplicable`，避免两处判定不一致；这里同样先交给共用判定，
   * 再补上「更多操作」独有的几个非菜单条目（删 ruby/h 标签、拉取/覆盖云端进度）。
   */
  isMoreActionApplicable(id: string): boolean {
    const shared: boolean = isReaderActionApplicable(id as ReaderControlKind, this.readerTopActionControllerLogic.readerActionContext());
    if (!shared) { return false; }
    // 上游 `MoreActionIds` 独有的两项：删除 ruby 标签 / 删除 h 标签，条件是本地 EPUB。
    if (id === 'del_ruby' || id === 'del_h') { return this.book.isLocal && this.book.format === 'epub'; }
    // 上游条件是 inBookshelf && isReadingProgressSyncConfigured。本地 WebDAV 已落地（lib/WebDav.ets），
    // inBookshelf 也判得出，但进度同步的读写入口尚未接入，放进格子就是个点不动的格。
    if (id === 'get_progress' || id === 'cover_progress') { return false; }
    return true;
  }

  /** 更多操作分页：每页 8 格（2 行 × 4 列），对齐上游 ReaderMoreActionsSheet.kt 的 chunked(8)。 */
  getMoreActionPages(): ReaderMoreAction[][] {
    const visible: ReaderMoreAction[] = this.getVisibleMoreActions();
    const pages: ReaderMoreAction[][] = [];
    for (let index = 0; index < visible.length; index += 8) {
      pages.push(visible.slice(index, index + 8));
    }
    return pages.length > 0 ? pages : [[]];
  }

  getVisibleMoreActions(): ReaderMoreAction[] {
    const actions: ReaderMoreAction[] = [];
    this.moreActions.forEach((config: ReaderMoreActionConfig) => {
      const action = READER_MORE_ACTIONS.find((item: ReaderMoreAction) => item.id === config.id);
      if (config.enabled && action !== undefined && this.isMoreActionApplicable(action.id)) {
        actions.push(action);
      }
    });
    return [...actions, moreActionConfigEntry()];
  }

  getMoreAction(id: string): ReaderMoreAction | undefined {
    return READER_MORE_ACTIONS.find((item: ReaderMoreAction) => item.id === id);
  }

  openMoreActionConfig(): void {
    this.draftMoreActions = this.moreActions.map((item: ReaderMoreActionConfig): ReaderMoreActionConfig => ({
      id: item.id,
      enabled: item.enabled
    }));
    this.moreActionConfigVisible = true;
  }

  /** 显式设值版：配置行的开关走这个，不做取反（上游 ConfigListEntry 的 Switch 是设值语义）。 */
  setMoreActionEnabled(id: string, enabled: boolean): void {
    this.draftMoreActions = this.draftMoreActions.map((item: ReaderMoreActionConfig): ReaderMoreActionConfig => ({
      id: item.id,
      enabled: item.id === id ? enabled : item.enabled
    }));
  }

  /** List.onMove 的回调：把第 from 项搬到 to 位（对应上游 ReorderableConfigList 的拖拽结果）。 */
  moveMoreActionTo(from: number, to: number): void {
    if (from === to || from < 0 || to < 0
      || from >= this.draftMoreActions.length || to >= this.draftMoreActions.length) {
      return;
    }
    const updated = this.draftMoreActions.slice();
    const moved = updated.splice(from, 1)[0];
    if (moved === undefined) { return; }
    updated.splice(to, 0, moved);
    this.draftMoreActions = updated;
  }
}
