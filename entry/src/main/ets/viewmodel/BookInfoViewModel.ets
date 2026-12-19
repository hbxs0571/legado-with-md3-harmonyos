/**
 * 书籍详情页状态容器（阶段B 状态容器方向）。
 *
 * 上游：`ui/book/info/BookInfoViewModel.kt`（2164 行）。本地
 * `entry/src/main/ets/pages/BookInfoPage.ets`（3620 行）此前把全部业务状态与
 * 业务方法内联在 struct、直连 appContainer() / 各仓储 / 文件 / 网络 / 剪贴板，
 * 属容器化缺口。本容器照 r453–r461 已验证范式收口：
 *
 * - 权威状态整份回推（snapshot）：页面同名镜像 @State，只读、不写 getter（E-060）。
 * - 写操作走 VM：页面 UI 的每次状态写入改为 `vm.update({ ... })`，由 VM 权威发布。
 * - 系统能力 / 页面输入 / 导航经 host 回调：@StorageProp / @Prop / 40+ 回调留在页面，
 *   VM 用 getter 实时读取，避免输入值过期。
 *
 * 不直接套 domain/contract/BookInfoContract.ets 的 BookInfoUiState：那份是上游投影
 * （BookInfoBookUi / 判别联合 Sheet/Dialog），与页面现用的 Book / RelatedBooksModule /
 * 页面自有 BookInfoWebFile 类型不通，强行对齐会牵动 build() 大量渲染表达式。
 * 故本容器定义「页面镜像视图模型」BookInfoSnapshot，逐字段照页面 48 个业务 @State。
 */
import { Context, common } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import { pasteboard } from '@kit.BasicServicesKit';
import {
  Book, BookMediaType, bookHasType, displayCoverOf,
  BOOK_TYPE_AUDIO, BOOK_TYPE_IMAGE, BOOK_TYPE_TEXT, BOOK_TYPE_WEB_FILE
} from '../model/Book';
import { BookGroup } from '../model/BookGroup';
import { BookSource } from '../model/BookSource';
import { CoverSettings } from '../data/repository/CoverSettingsRepository';
import { HighlightTagRule } from '../model/HighlightTagRule';
import { CacheManager } from '../data/repository/CacheManager';
import { BookReadRecordPanel } from '../model/ReadRecord';
import { RelatedBooksModule, RelatedBooksService } from '../bookSource/RelatedBooksService';
import { SearchBookItem } from '../bookSource/SourceModels';
import {
  ChangeCoverUiState, emptyChangeCoverUiState
} from '../domain/contract/ChangeCoverContract';
import { BookInfoWebFile, WebFileCoordinator } from '../bookSource/WebFileCoordinator';
import { ArchiveImporter } from '../data/repository/ArchiveImporter';
import { WantLauncher } from '../lib/WantLauncher';
import {
  BookSourceCallback, BookSourceButtonOutcome, CALLBACK_EVENT_CLICK_CUSTOM_BUTTON,
  CALLBACK_EVENT_CLICK_AUTHOR, CALLBACK_EVENT_LONG_CLICK_AUTHOR,
  CALLBACK_EVENT_CLICK_BOOK_NAME, CALLBACK_EVENT_LONG_CLICK_BOOK_NAME,
  CALLBACK_EVENT_CLICK_SHARE_BOOK, CALLBACK_EVENT_CLICK_CLEAR_CACHE,
  CALLBACK_EVENT_CLICK_COPY_BOOK_URL, CALLBACK_EVENT_CLICK_COPY_TOC_URL
} from '../bookSource/BookSourceCallback';
import { sharePlainText } from '../lib/SystemShare';
import { HighlightedTag, matchHighlightTags } from '../data/model/HighlightTagMatcher';
import { LocalBookRestorePlanner } from '../data/model/LocalBookRestorePlanner';
import {
  PRIVATE_UNLOCK_EVERY_TIME, PrivateBiometricStatus,
  isPrivateBook, requiresPrivateUnlock
} from '../data/repository/PrivateAccessRepository';
import { HttpClient } from '../net/HttpClient';
import { AppLog, AppLogEntry } from '../lib/AppLog';
import {
  BookCharacterEvent, BookCharacterProfile, BookKnowledgeEntry,
  BK_ROLE_MALE_LEAD, BK_ROLE_FEMALE_LEAD, BK_ROLE_MALE_SUPPORTING, BK_ROLE_FEMALE_SUPPORTING
} from '../data/repository/BookKnowledgeRepository';
import { WebDavSync } from '../lib/WebDavSync';
import { UiMenuItem } from '../components/UiMenu';
import { lerpHexColor, withAlphaHex } from '../data/model/ColorLerp';
import { BookInfoBackdropStyle, resolveBookInfoBackdropStyleFor } from '../data/model/BookInfoBackdropStyle';
import { ImageSeedColorExtractor } from '../data/model/ImageSeedColorExtractor';
import { appContainer } from '../di/AppContainer';
import { Strings } from '../lib/Strings';
import { UiStateValue } from '../lib/UiStateStore';

/**
 * 页面镜像权威快照：48 个业务 @State 一一对应（字段名与页面保持一致，便于 applySnapshot 核对）。
 * Set / Map / 数组在 ArkTS 里必须整体替换才触发 @State 刷新，每次 patch 都新建。
 */
export interface BookInfoSnapshot {
  privatePasswordInput: string;
  privatePasswordError: string;
  awaitingShelfAddition: boolean;
  showShelfRemoveHint: boolean;
  showLongPressGroupHint: boolean;
  conflictSheetVisible: boolean;
  groupSheetVisible: boolean;
  fileSizeLabel: string;
  collapsedHeader: boolean;
  backdropOpacity: number;
  coverSeedColor: string;
  readRecordPanelVisible: boolean;
  readRecordPanel: BookReadRecordPanel;
  titleExpanded: boolean;
  highlightedTags: HighlightedTag[];
  overflowVisible: boolean;
  deleteSheetVisible: boolean;
  deleteSourceChecked: boolean;
  photoPreviewVisible: boolean;
  coverSheetVisible: boolean;
  changeCoverState: ChangeCoverUiState;
  isBusy: boolean;
  remarkDialogVisible: boolean;
  remarkDraft: string;
  photoPreviewFailed: boolean;
  logSheetVisible: boolean;
  logEntries: AppLogEntry[];
  logDetailText: string;
  deleteShowCopiesList: boolean;
  variableSheetVisible: boolean;
  variableSheetTitle: string;
  variableSheetKey: string;
  variableDraft: string;
  variableComment: string;
  webFileSheetVisible: boolean;
  webFileSheetTitle: string;
  webFileCandidates: BookInfoWebFile[];
  webFileOpenAfterImport: boolean;
  webFileLoading: boolean;
  webFileArchiveUri: string;
  unsupportedVisible: boolean;
  unsupportedFileName: string;
  unsupportedOpenAfterImport: boolean;
  unsupportedFileUrl: string;
  relatedBooks: RelatedBooksModule[];
  characters: BookCharacterProfile[];
  knowledgeEntries: BookKnowledgeEntry[];
  recentEvents: BookCharacterEvent[];
}

function emptySnapshot(): BookInfoSnapshot {
  const panel: BookReadRecordPanel = { totalLabel: '0秒', days: [] };
  return {
    privatePasswordInput: '',
    privatePasswordError: '',
    awaitingShelfAddition: false,
    showShelfRemoveHint: false,
    showLongPressGroupHint: false,
    conflictSheetVisible: false,
    groupSheetVisible: false,
    fileSizeLabel: '',
    collapsedHeader: false,
    backdropOpacity: 0,
    coverSeedColor: '',
    readRecordPanelVisible: false,
    readRecordPanel: panel,
    titleExpanded: false,
    highlightedTags: [],
    overflowVisible: false,
    deleteSheetVisible: false,
    deleteSourceChecked: false,
    photoPreviewVisible: false,
    coverSheetVisible: false,
    changeCoverState: emptyChangeCoverUiState(),
    isBusy: false,
    remarkDialogVisible: false,
    remarkDraft: '',
    photoPreviewFailed: false,
    logSheetVisible: false,
    logEntries: [],
    logDetailText: '',
    deleteShowCopiesList: false,
    variableSheetVisible: false,
    variableSheetTitle: '',
    variableSheetKey: '',
    variableDraft: '',
    variableComment: '',
    webFileSheetVisible: false,
    webFileSheetTitle: '',
    webFileCandidates: [],
    webFileOpenAfterImport: false,
    webFileLoading: false,
    webFileArchiveUri: '',
    unsupportedVisible: false,
    unsupportedFileName: '',
    unsupportedOpenAfterImport: false,
    unsupportedFileUrl: '',
    relatedBooks: [],
    characters: [],
    knowledgeEntries: [],
    recentEvents: []
  };
}

/**
 * 宿主注入：Context、页面输入 getter（@Prop / @StorageProp 实时读）、页面回调转发、
 * 以及需要 ArkUI 组件能力的 UI 动作（私密密码 openCustomDialog / UiStateStore）。
 * 全部用函数类型属性，避开 arkts-no-untyped-obj-literals。
 */
export interface BookInfoHost {
  // ---- Context 与系统能力 ----
  getContext: () => common.UIAbilityContext | undefined;
  onUnavailableAction: (message: string) => void;
  /** 界面态持久化（页面持有 UiStateStore / getUIContext().getHostContext()）。 */
  onReadUiState: (key: string, defaultValue: boolean) => boolean;
  onWriteUiState: (values: Map<string, UiStateValue>) => void;

  // ---- 页面输入 getter（实时读，主题切换 / @Prop 变化后 VM 方法读到最新值）----
  getBook: () => Book;
  getGroups: () => BookGroup[];
  getBooks: () => Book[];
  getShelfConflictCandidates: () => Book[];
  getBookSourceUrl: () => string;
  getBookSourceName: () => string;
  getDeleteAlertEnabled: () => boolean;
  getRelatedBooksAuthorFallback: () => boolean;
  getFollowCoverColor: () => boolean;
  getNetworkCoverBackground: () => string;
  getDefaultCoverBackground: () => string;
  getCoverSettings: () => CoverSettings;
  getIsNight: () => boolean;
  getHighlightTagRules: () => HighlightTagRule[];
  getThemeSecondaryContainer: () => string;
  getThemeAppBackground: () => string;
  getThemePureBlack: () => boolean;
  getThemeSurfacePrimary: () => string;
  getPrivateEnabled: () => boolean;
  getPrivateVerifyOnOpenBook: () => boolean;
  getPrivateUnlocked: () => boolean;
  getPrivateGrantedBookKeys: () => string[];
  getPrivateGrantedGroupIds: () => number[];
  getPrivateHasPassword: () => boolean;

  // ---- 需要页面 ArkUI 能力的 UI 动作 ----
  onOpenPrivatePasswordDialog: () => void;
  onClosePrivatePasswordDialog: () => void;

  // ---- 页面回调转发（40+，页面持有 Index 下发的回调）----
  onOpenRelatedBook: (item: SearchBookItem) => void;
  onOpenRelatedBooksMore: (title: string, sourceUrl: string, exploreUrl: string) => void;
  onBack: () => void;
  onOpenEditPage: () => void;
  onRead: () => void;
  onOpenCatalog: () => void;
  onOpenChangeSource: () => void;
  onOpenReadRecords: () => void;
  onLoadBookReadRecord: (book: Book) => Promise<BookReadRecordPanel>;
  onToggleDisableReadRecord: (book: Book, disabled: boolean) => void;
  onRemoveFromShelf: (deleteSource: boolean) => void;
  onTopBook: () => void;
  onRefreshBookInfo: (book: Book) => Promise<boolean>;
  onToggleDeleteAlert: () => void;
  onSearchKeyword: (keyword: string) => void;
  onSetPrivate: (book: Book, isPrivate: boolean) => void;
  onChooseCover: () => void;
  onSelectCoverUrl: (coverUrl: string) => void;
  onImportWebFile: (uri: string, openAfterImport: boolean) => Promise<void>;
  onImportWebArchiveEntries: (archiveUri: string, entryNames: string[], openAfterImport: boolean) => Promise<void>;
  onRestoreCover: () => void;
  onSaveMetadata: (title: string, author: string, category: string, description: string,
    remark: string, customTag: string, groupNames: string[], bookType: BookMediaType, fixedType: boolean) => Promise<boolean>;
  onOpenCharacterList: () => void;
  onOpenCharacterNetwork: () => void;
  onOpenKnowledgeList: () => void;
  onOpenEventList: () => void;
  onOpenCharacterDetail: (characterId: string) => void;
  onOpenSourceLogin: (sourceUrl: string) => void;
  onOpenSourceEdit: (sourceUrl: string) => void;
  onToggleCanUpdate: (canUpdate: boolean) => void;
  onBookVariableSaved: (variable: string) => void;
  onToggleSplitLongChapter: () => void;
  onAddToShelf: () => void;
  onResolveShelfConflict: (existingId: string, mode: string) => void;
  onSetBooksGroup: (bookKeys: string[], groupName: string) => void;
  onSetBooksGroups: (bookKeys: string[], groupNames: string[]) => void;
  onReloadGroups: () => void;
  onSyncFromRemote: (book: Book) => void;
  onBookUploaded: (remoteOrigin: string) => void;
  onOpenShelfDuplicate: (bookKey: string) => void;
}

export class BookInfoViewModel {
  private s: BookInfoSnapshot = emptySnapshot();
  private stateSink: ((state: BookInfoSnapshot) => void) | undefined = undefined;
  private host: BookInfoHost | undefined = undefined;
  private disposed: boolean = false;

  /** 定时器 / 挂起解锁目标 / 自动解锁去重键：非 @State，随容器存活。 */
  private shelfHintTimer: number = -1;
  private relatedBooksTimer: number = -1;
  private pendingUnlockGroupId: number = 0;
  private pendingUnlockBookKey: string = '';
  private autoUnlockBookKey: string = '';

  bindStateSink(sink: (state: BookInfoSnapshot) => void): void {
    this.stateSink = sink;
    this.publish();
  }

  bindHost(host: BookInfoHost): void {
    this.host = host;
  }

  currentState(): BookInfoSnapshot {
    return this.s;
  }

  /**
   * 页面 aboutToAppear：读四条 rememberSaveable（经 host 的 UiStateStore）、
   * 灌入界面态，再触发首屏派生计算与异步加载。
   */
  attach(): void {
    this.s.titleExpanded = this.readUi('titleExpanded', false);
    this.s.awaitingShelfAddition = this.readUi('awaitingShelfAddition', false);
    this.s.showShelfRemoveHint = this.readUi('showShelfRemoveHint', false);
    this.s.showLongPressGroupHint = this.readUi('showLongPressGroupHint', false);
    this.publish();
    this.loadFileSize();
    this.loadCoverSeedColor();
    this.refreshHighlightedTags();
    this.scheduleRelatedBooksLoad();
    this.scheduleKnowledgeLoad();
  }

  /** 页面 aboutToDisappear：写回 rememberSaveable、作废定时器与副作用。 */
  detach(): void {
    const values = new Map<string, UiStateValue>();
    values.set('titleExpanded', this.s.titleExpanded);
    values.set('awaitingShelfAddition', this.s.awaitingShelfAddition);
    values.set('showShelfRemoveHint', this.s.showShelfRemoveHint);
    values.set('showLongPressGroupHint', this.s.showLongPressGroupHint);
    if (this.host !== undefined) { this.host.onWriteUiState(values); }
    this.cancelShelfHintSequence();
    this.cancelRelatedBooksLoad();
  }

  /** 页面 aboutToDisappear：断 sink/host（样板 dispose 语义）。 */
  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
    this.host = undefined;
  }

  private publish(): void {
    if (this.disposed) { return; }
    if (this.stateSink !== undefined) { this.stateSink(this.s); }
  }

  private emit(message: string): void {
    if (this.host !== undefined) { this.host.onUnavailableAction(message); }
  }

  private readUi(key: string, defaultValue: boolean): boolean {
    if (this.host === undefined) { return defaultValue; }
    return this.host.onReadUiState(key, defaultValue);
  }

  /** 命中高亮规则的标签块（与页面 displayTags/allKindLabels 同源，避免重复显示）。 */
  refreshHighlightedTags(): void {
    const host = this.host;
    if (host === undefined) { return; }
    this.update({ highlightedTags: matchHighlightTags(this.allKindLabels(), host.getHighlightTagRules()) });
  }

  /** 页面 UI 写入口：整份合并 + 回推（样板 update 语义）。 */
  update(p: Partial<BookInfoSnapshot>): void {
    this.patch(p);
    this.publish();
  }

  private patch(p: Partial<BookInfoSnapshot>): void {
    const s = this.s;
    s.privatePasswordInput = p.privatePasswordInput !== undefined ? p.privatePasswordInput : s.privatePasswordInput;
    s.privatePasswordError = p.privatePasswordError !== undefined ? p.privatePasswordError : s.privatePasswordError;
    s.awaitingShelfAddition = p.awaitingShelfAddition !== undefined ? p.awaitingShelfAddition : s.awaitingShelfAddition;
    s.showShelfRemoveHint = p.showShelfRemoveHint !== undefined ? p.showShelfRemoveHint : s.showShelfRemoveHint;
    s.showLongPressGroupHint = p.showLongPressGroupHint !== undefined ? p.showLongPressGroupHint : s.showLongPressGroupHint;
    s.conflictSheetVisible = p.conflictSheetVisible !== undefined ? p.conflictSheetVisible : s.conflictSheetVisible;
    s.groupSheetVisible = p.groupSheetVisible !== undefined ? p.groupSheetVisible : s.groupSheetVisible;
    s.fileSizeLabel = p.fileSizeLabel !== undefined ? p.fileSizeLabel : s.fileSizeLabel;
    s.collapsedHeader = p.collapsedHeader !== undefined ? p.collapsedHeader : s.collapsedHeader;
    s.backdropOpacity = p.backdropOpacity !== undefined ? p.backdropOpacity : s.backdropOpacity;
    s.coverSeedColor = p.coverSeedColor !== undefined ? p.coverSeedColor : s.coverSeedColor;
    s.readRecordPanelVisible = p.readRecordPanelVisible !== undefined ? p.readRecordPanelVisible : s.readRecordPanelVisible;
    s.readRecordPanel = p.readRecordPanel !== undefined ? p.readRecordPanel : s.readRecordPanel;
    s.titleExpanded = p.titleExpanded !== undefined ? p.titleExpanded : s.titleExpanded;
    s.highlightedTags = p.highlightedTags !== undefined ? p.highlightedTags : s.highlightedTags;
    s.overflowVisible = p.overflowVisible !== undefined ? p.overflowVisible : s.overflowVisible;
    s.deleteSheetVisible = p.deleteSheetVisible !== undefined ? p.deleteSheetVisible : s.deleteSheetVisible;
    s.deleteSourceChecked = p.deleteSourceChecked !== undefined ? p.deleteSourceChecked : s.deleteSourceChecked;
    s.photoPreviewVisible = p.photoPreviewVisible !== undefined ? p.photoPreviewVisible : s.photoPreviewVisible;
    s.coverSheetVisible = p.coverSheetVisible !== undefined ? p.coverSheetVisible : s.coverSheetVisible;
    s.changeCoverState = p.changeCoverState !== undefined ? p.changeCoverState : s.changeCoverState;
    s.isBusy = p.isBusy !== undefined ? p.isBusy : s.isBusy;
    s.remarkDialogVisible = p.remarkDialogVisible !== undefined ? p.remarkDialogVisible : s.remarkDialogVisible;
    s.remarkDraft = p.remarkDraft !== undefined ? p.remarkDraft : s.remarkDraft;
    s.photoPreviewFailed = p.photoPreviewFailed !== undefined ? p.photoPreviewFailed : s.photoPreviewFailed;
    s.logSheetVisible = p.logSheetVisible !== undefined ? p.logSheetVisible : s.logSheetVisible;
    s.logEntries = p.logEntries !== undefined ? p.logEntries : s.logEntries;
    s.logDetailText = p.logDetailText !== undefined ? p.logDetailText : s.logDetailText;
    s.deleteShowCopiesList = p.deleteShowCopiesList !== undefined ? p.deleteShowCopiesList : s.deleteShowCopiesList;
    s.variableSheetVisible = p.variableSheetVisible !== undefined ? p.variableSheetVisible : s.variableSheetVisible;
    s.variableSheetTitle = p.variableSheetTitle !== undefined ? p.variableSheetTitle : s.variableSheetTitle;
    s.variableSheetKey = p.variableSheetKey !== undefined ? p.variableSheetKey : s.variableSheetKey;
    s.variableDraft = p.variableDraft !== undefined ? p.variableDraft : s.variableDraft;
    s.variableComment = p.variableComment !== undefined ? p.variableComment : s.variableComment;
    s.webFileSheetVisible = p.webFileSheetVisible !== undefined ? p.webFileSheetVisible : s.webFileSheetVisible;
    s.webFileSheetTitle = p.webFileSheetTitle !== undefined ? p.webFileSheetTitle : s.webFileSheetTitle;
    s.webFileCandidates = p.webFileCandidates !== undefined ? p.webFileCandidates : s.webFileCandidates;
    s.webFileOpenAfterImport = p.webFileOpenAfterImport !== undefined ? p.webFileOpenAfterImport : s.webFileOpenAfterImport;
    s.webFileLoading = p.webFileLoading !== undefined ? p.webFileLoading : s.webFileLoading;
    s.webFileArchiveUri = p.webFileArchiveUri !== undefined ? p.webFileArchiveUri : s.webFileArchiveUri;
    s.unsupportedVisible = p.unsupportedVisible !== undefined ? p.unsupportedVisible : s.unsupportedVisible;
    s.unsupportedFileName = p.unsupportedFileName !== undefined ? p.unsupportedFileName : s.unsupportedFileName;
    s.unsupportedOpenAfterImport = p.unsupportedOpenAfterImport !== undefined ? p.unsupportedOpenAfterImport : s.unsupportedOpenAfterImport;
    s.unsupportedFileUrl = p.unsupportedFileUrl !== undefined ? p.unsupportedFileUrl : s.unsupportedFileUrl;
    s.relatedBooks = p.relatedBooks !== undefined ? p.relatedBooks : s.relatedBooks;
    s.characters = p.characters !== undefined ? p.characters : s.characters;
    s.knowledgeEntries = p.knowledgeEntries !== undefined ? p.knowledgeEntries : s.knowledgeEntries;
    s.recentEvents = p.recentEvents !== undefined ? p.recentEvents : s.recentEvents;
  }

  // ---- 私密锁（对齐页面 KI-REL8 / 上游 BookInfoViewModel 的 privateLocked）----

  /** 与书架同一把钥匙：书的实际 URL，避免用短 book.id 查不到授权集。 */
  private bookKeyOf(book: Book): string {
    return LocalBookRestorePlanner.bookUrlOf(book);
  }

  /** 当前所有私密分组的 id。 */
  private privateGroupIdsOf(): number[] {
    const host = this.host;
    if (host === undefined) { return []; }
    return host.getGroups()
      .filter((group: BookGroup) => group.isPrivate === true)
      .map((group: BookGroup) => group.groupId);
  }

  /** 这本书命中的第一个私密分组 id，没有则 0；单独授权时用它。 */
  private privateGroupIdOf(book: Book): number {
    const host = this.host;
    if (host === undefined) { return 0; }
    const names = book.groupNames ?? [];
    const hit = host.getGroups().find((group: BookGroup) =>
      group.isPrivate === true && names.includes(group.groupName));
    return hit === undefined ? 0 : hit.groupId;
  }

  /** 这本书现在要不要锁。判定与 BookshelfPage.isBookLocked 逐字对齐。 */
  isBookLocked(): boolean {
    const host = this.host;
    if (host === undefined) { return false; }
    if (host.getPrivateEnabled() !== true) { return false; }
    if (!host.getPrivateVerifyOnOpenBook()) { return false; }
    const book = host.getBook();
    if (!isPrivateBook(book, this.privateGroupIdsOf())) { return false; }
    if (appContainer().privateAccess.get().unlockScope === PRIVATE_UNLOCK_EVERY_TIME) {
      const key = this.bookKeyOf(book);
      const groupId = this.privateGroupIdOf(book);
      const granted = host.getPrivateGrantedBookKeys().indexOf(key) >= 0
        || (groupId > 0 && host.getPrivateGrantedGroupIds().indexOf(groupId) >= 0);
      return !granted;
    }
    if (host.getPrivateUnlocked()) { return false; }
    return requiresPrivateUnlock(this.bookKeyOf(book), this.privateGroupIdOf(book));
  }

  /** 能弹系统生物验证框。 */
  private canUseBiometricShortcut(): boolean {
    return appContainer().privateAccess.isBiometricEnabled() &&
      appContainer().privateAccess.detectBiometricStatus() === PrivateBiometricStatus.AVAILABLE;
  }

  /** 解锁成功统一收尾：按有效期授权并清空挂起目标（密码与生物两条路共用）。 */
  private completeUnlock(): void {
    const host = this.host;
    if (host === undefined) { return; }
    if (appContainer().privateAccess.get().unlockScope === PRIVATE_UNLOCK_EVERY_TIME) {
      appContainer().privateAccess.grant(this.pendingUnlockBookKey, this.pendingUnlockGroupId);
    } else {
      appContainer().privateAccess.unlock();
    }
    host.onClosePrivatePasswordDialog();
    this.pendingUnlockGroupId = 0;
    this.pendingUnlockBookKey = '';
  }

  /** 页面 onDidBuild 的 privateUnlock 副作用薄转发：同一本书只自动弹一次验证。 */
  runAutoUnlockCheck(bookId: string): void {
    if (this.isBookLocked() && this.autoUnlockBookKey !== bookId) {
      this.autoUnlockBookKey = bookId;
      this.requestPrivateUnlock();
    }
  }

  /** 请求解锁：已解锁放行 → 没设密码引导 → 能生物先弹生物（失败回落密码）→ 密码框。 */
  requestPrivateUnlock(): void {
    const host = this.host;
    if (host === undefined) { return; }
    if (!this.isBookLocked()) { return; }
    if (!host.getPrivateHasPassword()) {
      this.emit('请先到「我的 → 设置 → 隐私设置」设置本地密码');
      return;
    }
    const book = host.getBook();
    this.pendingUnlockGroupId = this.privateGroupIdOf(book);
    this.pendingUnlockBookKey = this.bookKeyOf(book);
    this.update({ privatePasswordInput: '', privatePasswordError: '' });
    if (this.canUseBiometricShortcut()) {
      appContainer().privateAccess.authenticateBiometric(
        () => { this.completeUnlock(); },
        (_message: string) => { host.onOpenPrivatePasswordDialog(); }
      );
      return;
    }
    host.onOpenPrivatePasswordDialog();
  }

  /** 校验密码；成功后按有效期授权并关框。 */
  async submitPrivatePassword(): Promise<void> {
    const host = this.host;
    if (host === undefined) { return; }
    const context = host.getContext();
    if (context === undefined) { return; }
    const ok = await appContainer().privateAccess.verifyPassword(context, this.s.privatePasswordInput);
    if (!ok) {
      host.onClosePrivatePasswordDialog();
      this.emit(Strings.get('private_unlock_password_error'));
      return;
    }
    this.completeUnlock();
  }

  // ---- 人物 / 知识 / 关联书籍异步加载 ----

  /** 三路知识数据各自守卫当前书，避免切书后旧请求回填。 */
  scheduleKnowledgeLoad(): void {
    const host = this.host;
    if (host === undefined) { return; }
    this.update({ characters: [], knowledgeEntries: [], recentEvents: [] });
    const context = host.getContext();
    const bookUrl = host.getBook().contentPath ?? '';
    if (context === undefined || bookUrl.length === 0) { return; }
    const isCurrentBook = (): boolean => (host.getBook().contentPath ?? '') === bookUrl;
    appContainer().bookKnowledge.getCharacterProfiles(context, bookUrl, 20)
      .then((rows: BookCharacterProfile[]) => { if (isCurrentBook()) { this.update({ characters: rows }); } })
      .catch((_e: Error) => { /* 空：与上游容错边界一致 */ });
    appContainer().bookKnowledge.searchKnowledgeEntries(context, bookUrl, '', undefined, undefined, 20)
      .then((rows: BookKnowledgeEntry[]) => { if (isCurrentBook()) { this.update({ knowledgeEntries: rows }); } })
      .catch((_e: Error) => { /* 空 */ });
    appContainer().bookKnowledge.getCharacterEvents(context, bookUrl, undefined, undefined, 20)
      .then((rows: BookCharacterEvent[]) => { if (isCurrentBook()) { this.update({ recentEvents: rows }); } })
      .catch((_e: Error) => { /* 空 */ });
  }

  /** 延迟 350ms 加载关联书籍，取消旧定时器；回填前比对书名与作者。 */
  scheduleRelatedBooksLoad(): void {
    this.cancelRelatedBooksLoad();
    this.update({ relatedBooks: [] });
    const host = this.host;
    if (host === undefined) { return; }
    const book = host.getBook();
    const sourceUrl = host.getBookSourceUrl().length > 0 ? host.getBookSourceUrl() : (book.origin ?? '');
    if (sourceUrl.length === 0) { return; }
    const bookUrl = book.contentPath ?? '';
    const title = book.title;
    const author = book.author;
    this.relatedBooksTimer = setTimeout(() => {
      RelatedBooksService.load(bookUrl, title, author, sourceUrl, host.getRelatedBooksAuthorFallback())
        .then((modules: RelatedBooksModule[]) => {
          const current = host.getBook();
          if (current.title === title && current.author === author) {
            this.update({ relatedBooks: modules });
          }
        })
        .catch((e: Error) => {
          AppLog.put(`关联书籍加载失败 ${e.message}`);
          const current = host.getBook();
          if (current.title === title && current.author === author) {
            this.update({ relatedBooks: [] });
          }
        });
    }, 350);
  }

  private cancelRelatedBooksLoad(): void {
    if (this.relatedBooksTimer >= 0) {
      clearTimeout(this.relatedBooksTimer);
      this.relatedBooksTimer = -1;
    }
  }

  // ---- 书架 ----

  private inBookshelf(): boolean {
    const host = this.host;
    if (host === undefined) { return false; }
    const book = host.getBook();
    return host.getBooks().some((item: Book) => appContainer().book.isSameBook(item, book));
  }

  private shelfConflictHighlight(): boolean {
    const host = this.host;
    if (host === undefined) { return false; }
    return !this.inBookshelf() && this.conflictCandidates().length > 0;
  }

  private conflictCandidates(): Book[] {
    const host = this.host;
    if (host === undefined) { return []; }
    const candidates = host.getShelfConflictCandidates();
    return candidates.length > 0 ? candidates : this.sameNameCopies();
  }

  private shelfActionLabel(): string {
    if (this.s.showShelfRemoveHint) { return Strings.get('click_to_remove'); }
    if (this.s.showLongPressGroupHint) { return Strings.get('long_press_group'); }
    if (this.inBookshelf()) { return '已在书架'; }
    if (this.shelfConflictHighlight()) { return Strings.get('bookshelf_conflict_hint'); }
    return Strings.get('add_to_bookshelf');
  }

  /** 入架引导两段提示：移除提示 1s → 长按分组提示 1s → 清掉。 */
  runShelfHintSequence(): void {
    this.cancelShelfHintSequence();
    this.update({ showShelfRemoveHint: true });
    this.shelfHintTimer = setTimeout(() => {
      this.update({ showShelfRemoveHint: false, showLongPressGroupHint: true });
      this.shelfHintTimer = setTimeout(() => {
        this.update({ showLongPressGroupHint: false });
        this.shelfHintTimer = -1;
      }, 1000);
    }, 1000);
  }

  /** 供页面 onDidBuild 的副作用 cleanup 调用（对齐上游 LaunchedEffect 的取消语义）。 */
  cancelShelfHintSequence(): void {
    if (this.shelfHintTimer >= 0) {
      clearTimeout(this.shelfHintTimer);
      this.shelfHintTimer = -1;
    }
  }

  /** 页面 @Watch('onBookPropChanged') 转发：书变了重取关联与知识。 */
  onBookPropChanged(): void {
    this.scheduleRelatedBooksLoad();
    this.scheduleKnowledgeLoad();
  }

  /** 页面 onDidBuild 的 shelfHint 副作用薄转发（对齐上游 LaunchedEffect(inBookshelf)）。 */
  runShelfHintEffect(nowOnShelf: boolean): void {
    if (this.s.awaitingShelfAddition && nowOnShelf) {
      this.update({ awaitingShelfAddition: false });
      this.runShelfHintSequence();
      return;
    }
    if (!nowOnShelf) {
      this.update({ awaitingShelfAddition: false, showShelfRemoveHint: false, showLongPressGroupHint: false });
    }
  }

  onShelfCardClick(): void {
    const host = this.host;
    if (host === undefined) { return; }
    if (this.inBookshelf()) { this.requestRemoveFromShelf(); return; }
    if (this.isWebFileBook()) { this.openWebFileSheet(false); return; }
    if (this.conflictCandidates().length > 0) { this.update({ conflictSheetVisible: true }); return; }
    this.update({ awaitingShelfAddition: true });
    host.onAddToShelf();
  }

  applyShelfConflictChoice(existingId: string, mode: string): void {
    const host = this.host;
    if (host === undefined) { return; }
    this.update({ conflictSheetVisible: false, awaitingShelfAddition: true });
    host.onResolveShelfConflict(existingId, mode);
  }

  // ---- 封面 / 背景取色 ----

  /** 是否走默认封面（对齐上游 CoilBookCover.usesDefaultBookCover）。 */
  usesDefaultCover(): boolean {
    const host = this.host;
    if (host === undefined) { return true; }
    const settings = host.getCoverSettings();
    const coverUri = host.getBook().coverUri;
    return settings.useDefaultCover || coverUri === undefined || coverUri.length === 0;
  }

  backdropStyle(): BookInfoBackdropStyle {
    const host = this.host;
    if (host === undefined) {
      return resolveBookInfoBackdropStyleFor(true, 'on', 'on');
    }
    return resolveBookInfoBackdropStyleFor(
      this.usesDefaultCover(), host.getDefaultCoverBackground(), host.getNetworkCoverBackground());
  }

  /** 加载封面种子色：跟随封面 + 展示封面 + 有封面 URI 才取。 */
  loadCoverSeedColor(): void {
    this.update({ coverSeedColor: '' });
    const host = this.host;
    if (host === undefined) { return; }
    const sourceUri = this.coverSourceUri();
    if (sourceUri.length === 0 || !this.backdropStyle().showCover || !host.getFollowCoverColor()) { return; }
    ImageSeedColorExtractor.extract(sourceUri)
      .then((color: string) => { this.update({ coverSeedColor: color }); })
      .catch((_e: Error) => { this.update({ coverSeedColor: '' }); });
  }

  /** 默认封面档取相册按 seed 选中的那张，否则取书的封面 URI。 */
  private coverSourceUri(): string {
    const host = this.host;
    if (host === undefined) { return ''; }
    if (this.usesDefaultCover()) {
      return appContainer().coverAlbum.defaultCoverPath(host.getIsNight(), host.getBook().title);
    }
    return host.getBook().coverUri ?? '';
  }

  /** 带透明度的种子叠层色（alpha 固定 0x57）。 */
  seedOverlayColor(): string {
    const base = this.seedOverlayBaseColor();
    if (base.length === 0) { return ''; }
    return `#57${base.substring(1)}`;
  }

  seedOverlayBaseColor(): string {
    const host = this.host;
    if (host === undefined) { return ''; }
    const seed = this.s.coverSeedColor;
    if (seed.length < 7) { return ''; }
    return lerpHexColor(host.getThemeSecondaryContainer(), seed, 0.42);
  }

  /** 把 alpha 拼进基色（`#AARRGGBB`，本地习惯 `#AARRGGBB` 的 hex 片段）。 */
  seedGradientColor(alpha: number): string {
    const base = this.seedOverlayBaseColor();
    if (base.length === 0) { return '#00000000'; }
    const byte = Math.max(0, Math.min(255, Math.round(alpha * 255)));
    const hex = byte.toString(16).padStart(2, '0').toUpperCase();
    return `#${hex}${base.substring(1)}`;
  }

  midGradientColor(): string {
    return this.seedOverlayBaseColor().length > 0
      ? this.seedGradientColor(0.18)
      : this.surfaceAlphaColor(0.35);
  }

  headerMidGradientColor(): string {
    const base = this.pageBaseColor();
    if (base.length !== 7) { return '#00000000'; }
    if (this.backdropStyle().applySeedOverlay && this.s.coverSeedColor.length >= 7) {
      return this.withAlphaHexLocal(lerpHexColor(base, this.s.coverSeedColor, 0.08), 0.5);
    }
    return this.withAlphaHexLocal(base, 0.5);
  }

  /** 与页面同语义：把 0..1 的 alpha 转成两位 hex 拼到 6 位色前。 */
  private withAlphaHexLocal(color: string, alpha: number): string {
    if (color.length < 7) { return color; }
    const byte = Math.max(0, Math.min(255, Math.round(alpha * 255)));
    const hex = byte.toString(16).padStart(2, '0').toUpperCase();
    return `#${hex}${color.substring(color.length - 6)}`;
  }

  /** 页底色：透明主题返回透明；纯黑模式取纯黑，否则取 surfacePrimary。 */
  pageBaseColor(): string {
    const host = this.host;
    if (host === undefined) { return '#00000000'; }
    if (host.getThemeAppBackground().length > 0) { return '#00000000'; }
    return host.getThemePureBlack() ? '#000000' : host.getThemeSurfacePrimary();
  }

  surfaceAlphaColor(alpha: number): string {
    const base = this.pageBaseColor();
    const byte = Math.max(0, Math.min(255, Math.round(alpha * 255)));
    const hex = byte.toString(16).padStart(2, '0').toUpperCase();
    return `#${hex}${base.substring(base.length - 6)}`;
  }

  // ---- 简介内嵌脚本 / 图片点击 ----

  handleIntroButtonClick(name: string, click: string): void {
    AppLog.put(`简介按钮：name=${name} click=${click}`);
    if (click.length === 0) {
      this.emit(`${name}：这个按钮没有绑定脚本`);
      return;
    }
    this.runIntroScript(name, click);
  }

  handleIntroImageClick(click: string): void {
    AppLog.put(`简介图片：click=${click}`);
    const target = click.trim();
    if (target.length === 0) { this.emit('简介图片没有绑定动作'); return; }
    if (WantLauncher.isHttpUrl(target)) { this.openUrlInBrowser(target); return; }
    this.runIntroScript('info image', target);
  }

  handleIntroImageLongClick(source: string): void {
    const target = source.trim();
    if (!WantLauncher.isHttpUrl(target)) { this.emit('这张图片没有可打开的地址'); return; }
    this.openUrlInBrowser(target);
  }

  private openUrlInBrowser(url: string): void {
    const context = this.host === undefined ? undefined : this.host.getContext();
    WantLauncher.openUrl(context, url).then((opened: boolean) => {
      if (!opened) { this.emit(`没有可用的浏览器打开：${url}`); }
    });
  }

  private runIntroScript(name: string, click: string): void {
    const host = this.host;
    if (host === undefined) { return; }
    const sourceUrl = host.getBookSourceUrl().length > 0
      ? host.getBookSourceUrl() : (host.getBook().origin ?? '');
    if (sourceUrl.length === 0 || sourceUrl === 'loc_book') {
      this.emit(`${name}：这本书没有关联书源，脚本无法执行`);
      return;
    }
    this.update({ isBusy: true });
    BookSourceCallback.runIntroJs(name, click, sourceUrl, host.getBook())
      .then((outcome: BookSourceButtonOutcome) => {
        this.update({ isBusy: false });
        this.applyButtonOutcome(name, outcome);
      })
      .catch((e: Error) => {
        this.update({ isBusy: false });
        this.emit(`${name} click error\n${e.message}`);
      });
  }

  /** 统一处理书源脚本回传：错误、剪贴板、打开 URL、toast。 */
  applyButtonOutcome(name: string, outcome: BookSourceButtonOutcome): void {
    if (outcome.error.length > 0) {
      this.emit(`${name} click error\n${outcome.error}`);
      return;
    }
    let acted = false;
    if (outcome.clipboard.length > 0) {
      pasteboard.getSystemPasteboard().setData(
        pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, outcome.clipboard));
    }
    if (WantLauncher.isHttpUrl(outcome.requestedUrl)) {
      this.openUrlInBrowser(outcome.requestedUrl);
      acted = true;
    } else if (WantLauncher.isHttpUrl(outcome.openUrl)) {
      this.openUrlInBrowser(outcome.openUrl);
      acted = true;
    }
    if (outcome.toastMessage.length > 0) {
      this.emit(outcome.toastMessage);
      acted = true;
    }
    if (!acted) { this.emit(`${name}：脚本执行完成`); }
  }

  // ---- 文件大小 / 标签 / 派生展示字段 ----

  loadFileSize(): void {
    const host = this.host;
    if (host === undefined) { return; }
    const book = host.getBook();
    const sourceSize = book.sourceSize;
    if (sourceSize !== undefined && sourceSize > 0) {
      this.update({ fileSizeLabel: this.formatFileSize(sourceSize) });
      return;
    }
    const contentPath = book.contentPath;
    if (contentPath === undefined) { return; }
    try {
      const stat = fileIo.statSync(contentPath);
      this.update({ fileSizeLabel: this.formatFileSize(stat.size) });
    } catch (_e) {
      this.update({ fileSizeLabel: '' });
    }
  }

  private formatFileSize(bytes: number): string {
    if (bytes <= 0) { return '0'; }
    const units: string[] = ['b', 'kb', 'M', 'G', 'T'];
    const digitGroups = Math.max(0, Math.min(units.length - 1,
      Math.floor(Math.log10(bytes) / Math.log10(1024))));
    const scaled = bytes / Math.pow(1024, digitGroups);
    const rounded = Math.round(scaled * 100) / 100;
    let text = `${rounded}`;
    if (!Number.isInteger(rounded)) { text = text.replace(/0+$/, ''); }
    return `${text} ${units[digitGroups] ?? 'b'}`;
  }

  getFormatLabel(): string {
    const format = this.host === undefined ? undefined : this.host.getBook().format;
    if (format === 'epub') { return 'EPUB'; }
    if (format === 'txt') { return 'TXT'; }
    if (format === 'pdf') { return 'PDF'; }
    if (format === 'mobi') { return 'MOBI'; }
    if (format === 'umd') { return 'UMD'; }
    return '';
  }

  getBookTypeName(): string {
    const host = this.host;
    if (host === undefined) { return ''; }
    const format = this.getFormatLabel();
    if (format.length > 0) { return format; }
    const type = host.getBook().type ?? 0;
    if (bookHasType(type, BOOK_TYPE_AUDIO)) { return '有声书'; }
    if (bookHasType(type, BOOK_TYPE_IMAGE)) { return Strings.get('manga'); }
    if (!host.getBook().isLocal && bookHasType(type, BOOK_TYPE_TEXT)) { return '小说'; }
    if (bookHasType(type, BOOK_TYPE_WEB_FILE)) { return Strings.get('web_file'); }
    return '';
  }

  getCustomTags(): string[] {
    const host = this.host;
    const raw = host === undefined ? '' : (host.getBook().customTag ?? '');
    return raw.split(/[\n,，]/).map((tag: string) => tag.trim()).filter((tag: string) => tag.length > 0);
  }

  /** 非高亮标签：与高亮区同源，命中高亮的标签不再重复显示。 */
  regularKindLabels(): string[] {
    const highlights = this.s.highlightedTags;
    return this.allKindLabels().filter((label: string) => {
      for (const tag of highlights) {
        if (tag.matchedLabels.includes(label)) { return false; }
      }
      return true;
    });
  }

  allKindLabels(): string[] {
    const host = this.host;
    if (host === undefined) { return []; }
    const book = host.getBook();
    const fileSizePattern = /^\d[\d,.]*\s*(b|kb|mb|gb|tb|k|m|g|t)$/i;
    const wordCountPattern = /^.*?\d.*字$/;
    const kinds = (book.category ?? '').split(/[\n,，]/)
      .map((item: string) => item.trim())
      .filter((item: string) => item.length > 0
        && !fileSizePattern.test(item) && !wordCountPattern.test(item));
    if (book.isLocal) {
      const typeName = this.getBookTypeName();
      if (typeName.length > 0 && !kinds.includes(typeName)) { kinds.unshift(typeName); }
      const size = this.s.fileSizeLabel;
      if (size.length > 0) { kinds.push(size); }
    }
    const wordCount = (book.wordCount ?? '').trim();
    if (wordCount.length > 0) { kinds.push(wordCount); }
    return Array.from(new Set(kinds.concat(this.getCustomTags())));
  }

  groupNameLabel(): string {
    const host = this.host;
    if (host === undefined) { return ''; }
    const names = host.getBook().groupNames;
    if (names !== undefined && names.length > 0) { return names.join(','); }
    const single = host.getBook().groupName;
    if (single !== undefined && single.trim().length > 0) { return single.trim(); }
    return '';
  }

  statusLabel(): string {
    const host = this.host;
    if (host === undefined) { return '书籍详情'; }
    const book = host.getBook();
    if (appContainer().book.isBodyMissing(book)) { return 'Android 备份 · 正文缺失'; }
    return book.isLocal ? '本地书籍' : '书籍详情';
  }

  originNameLabel(): string {
    const host = this.host;
    if (host === undefined) { return ''; }
    const book = host.getBook();
    if (!book.isLocal) {
      const name = host.getBookSourceName();
      return name.length > 0 ? name : '';
    }
    if ((book.originFileName ?? '').length > 0) { return book.originFileName ?? ''; }
    if ((book.androidOriginalPath ?? '').length > 0) { return book.androidOriginalPath ?? ''; }
    if ((book.contentPath ?? '').length > 0) {
      return appContainer().book.getFileName(book.contentPath ?? '');
    }
    return '';
  }

  sourceLabel(): string {
    const host = this.host;
    if (host === undefined) { return '未知来源'; }
    const book = host.getBook();
    if (book.isLocal) { return '本地文件'; }
    const name = host.getBookSourceName();
    if (name.length > 0) { return name; }
    const path = book.androidOriginalPath ?? '';
    return path.length > 0 ? path : '未知来源';
  }

  onOriginClick(): void {
    const host = this.host;
    if (host === undefined || host.getBook().isLocal) { return; }
    this.emit(`来源：${this.sourceLabel()}`);
  }

  readStateLabel(): string {
    const host = this.host;
    if (host === undefined) { return '未读'; }
    const book = host.getBook();
    const chapterIndex = book.chapterIndex ?? 0;
    const position = book.progress ?? 0;
    if (chapterIndex === 0 && position <= 0) { return '未读'; }
    const total = this.getChapterTotal();
    if (total > 0 && chapterIndex + 1 >= total) { return '已读完'; }
    return `已读 ${chapterIndex + 1} 章`;
  }

  private sameNameCopies(): Book[] {
    const host = this.host;
    if (host === undefined) { return []; }
    const book = host.getBook();
    return host.getBooks().filter((item: Book) =>
      !appContainer().book.isSameBook(item, book) && item.title === book.title);
  }

  private bookKey(book: Book): string {
    return book.contentPath ?? book.androidOriginalPath ?? book.id;
  }

  getChapterTotal(): number {
    const host = this.host;
    if (host === undefined) { return 0; }
    const saved = Number(host.getBook().chapterCount ?? '0');
    return saved > 0 ? saved : 0;
  }

  getReadChapterNumber(): number {
    const host = this.host;
    if (host === undefined) { return 0; }
    const book = host.getBook();
    if ((book.progress ?? 0) <= 0 && (book.chapterProgress ?? 0) <= 0) { return 0; }
    return (book.chapterIndex ?? 0) + 1;
  }

  deleteSourcesText(): string {
    const copies = this.conflictCandidates();
    const names = copies.slice(0, 3).map((item: Book) =>
      (item.origin ?? '').length > 0 ? item.origin ?? '' : Strings.get('local'));
    return names.join('】、【') + (copies.length > 3 ? '等' : '');
  }

  // ---- 面板动作 ----

  requestRemoveFromShelf(): void {
    const host = this.host;
    if (host === undefined) { return; }
    const deleteOriginal = appContainer().otherSettings.get().deleteBookOriginal;
    if (!host.getDeleteAlertEnabled()) {
      host.onRemoveFromShelf(deleteOriginal);
      return;
    }
    this.update({ deleteSourceChecked: deleteOriginal, deleteSheetVisible: true });
  }

  openPhotoPreview(): void {
    const host = this.host;
    if (host === undefined) { return; }
    const uri = displayCoverOf(host.getBook()) ?? '';
    if (uri.length === 0) { this.emit('这本书没有封面'); return; }
    this.update({ photoPreviewFailed: false, photoPreviewVisible: true });
  }

  /** 换封面面板由页面持有的 ChangeCoverViewModel 处理，这里只经 host 转交。 */
  openCoverSheet(): void {
    this.update({ coverSheetVisible: true });
  }

  chooseCoverCandidate(coverUrl: string): void {
    const host = this.host;
    if (host === undefined) { return; }
    this.update({ coverSheetVisible: false });
    host.onSelectCoverUrl(coverUrl);
  }

  searchByTitle(): void {
    const host = this.host;
    if (host === undefined) { return; }
    const title = host.getBook().title;
    this.runCallbackThen(CALLBACK_EVENT_CLICK_BOOK_NAME, title, () => {
      if (title.length > 0) { host.onSearchKeyword(title); }
    });
  }

  searchByTitleLong(): void {
    const host = this.host;
    if (host === undefined) { return; }
    const title = host.getBook().title;
    this.runCallbackThen(CALLBACK_EVENT_LONG_CLICK_BOOK_NAME, title, () => {
      if (title.length > 0) { host.onSearchKeyword(title); }
    });
  }

  searchByAuthorWith(longClick: boolean): void {
    const host = this.host;
    if (host === undefined) { return; }
    const author = host.getBook().author.trim();
    if (author.length === 0) { this.emit('作者未知，无法搜索作者'); return; }
    const event = longClick ? CALLBACK_EVENT_LONG_CLICK_AUTHOR : CALLBACK_EVENT_CLICK_AUTHOR;
    this.runCallbackThen(event, author, () => { host.onSearchKeyword(author); });
  }

  /** 有书源先跑回调脚本，脚本未处理再走默认动作；无书源直接默认。 */
  private runCallbackThen(event: string, resultText: string, defaultAction: () => void): void {
    const host = this.host;
    if (host === undefined) { return; }
    const sourceUrl = host.getBookSourceUrl().length > 0
      ? host.getBookSourceUrl() : (host.getBook().origin ?? '');
    if (sourceUrl.length === 0 || sourceUrl === 'loc_book') { defaultAction(); return; }
    BookSourceCallback.callBackBtn(event, sourceUrl, host.getBook(), undefined, resultText)
      .then((outcome: BookSourceButtonOutcome) => {
        if (outcome.error.length > 0) {
          AppLog.put(`${event} 回调出错：${outcome.error}`);
          return;
        }
        if (outcome.handled) {
          this.applyButtonOutcome(event, outcome);
        } else {
          this.applyButtonOutcome(event, outcome);
          defaultAction();
        }
      })
      .catch((e: Error) => { AppLog.put(`${event} 回调异常：${e.message}`); });
  }

  async openReadRecordPanel(): Promise<void> {
    const host = this.host;
    if (host === undefined) { return; }
    const panel = await host.onLoadBookReadRecord(host.getBook());
    this.update({ readRecordPanel: panel, readRecordPanelVisible: true });
  }

  // ---- 溢出菜单 ----

  overflowItems(): UiMenuItem[] {
    const host = this.host;
    if (host === undefined) { return []; }
    const book = host.getBook();
    const items: UiMenuItem[] = [
      { key: 'custom_button', title: Strings.get('custom_button') },
      { key: 'edit', title: Strings.get('edit') },
      { key: 'refresh', title: Strings.get('refresh') },
      { key: 'read_record', title: Strings.get('read_record') },
      { key: 'book_disable_read_record', title: Strings.get('book_disable_read_record'),
        selected: book.disableReadRecord === true },
      { key: 're_sync_webdav', title: Strings.get('re_sync_webdav') },
      { key: 'upload_to_remote', title: Strings.get('upload_to_remote') },
      { key: 'login', title: Strings.get('login') },
      { key: 'set_source_variable', title: Strings.get('set_source_variable') },
      { key: 'set_book_variable', title: Strings.get('set_book_variable') },
      { key: 'copy_book_url', title: Strings.get('copy_book_url') },
      { key: 'copy_toc_url', title: Strings.get('copy_toc_url') },
      { key: 'to_top', title: Strings.get('to_top') },
      { key: 'allow_update', title: '允许更新', selected: book.canUpdate !== false },
      { key: 'split_long_chapter', title: '拆分超长章节', selected: book.splitLongChapter !== false },
      { key: 'delete_alert', title: Strings.get('delete_alert'), selected: host.getDeleteAlertEnabled() },
      { key: 'clear_cache', title: Strings.get('clear_cache') },
      { key: 'log', title: Strings.get('log') },
      { key: 'private', title: book.isPrivate === true ? '取消私密标记' : '标记为私密',
        selected: book.isPrivate === true }
    ];
    return items.filter((item: UiMenuItem) =>
      item.key !== 'allow_update' || book.isLocal !== true);
  }

  private overflowTitleOf(key: string): string {
    const hit = this.overflowItems().find((item: UiMenuItem) => item.key === key);
    return hit === undefined ? key : hit.title;
  }

  onOverflowSelect(key: string): void {
    const host = this.host;
    if (host === undefined) { return; }
    this.update({ overflowVisible: false });
    const book = host.getBook();
    switch (key) {
      case 'edit': host.onOpenEditPage(); break;
      case 'refresh': void host.onRefreshBookInfo(book); break;
      case 'read_record': void this.openReadRecordPanel(); break;
      case 'share_book': this.shareBook(); break;
      case 'book_disable_read_record': host.onToggleDisableReadRecord(book, book.disableReadRecord !== true); break;
      case 'copy_book_url': this.copyBookUrl(); break;
      case 'copy_toc_url': this.copyTocUrl(); break;
      case 'login': this.openSourceLogin(); break;
      case 'set_source_variable': this.openSourceVariableSheet(); break;
      case 'set_book_variable': this.openBookVariableSheet(); break;
      case 'upload_to_remote': this.uploadBook(); break;
      case 're_sync_webdav': host.onSyncFromRemote(book); break;
      case 'allow_update': host.onToggleCanUpdate(book.canUpdate === false); break;
      case 'to_top': host.onTopBook(); break;
      case 'split_long_chapter': host.onToggleSplitLongChapter(); break;
      case 'delete_alert': host.onToggleDeleteAlert(); break;
      case 'clear_cache': this.clearBookCache(); break;
      case 'log': this.openLogSheet(); break;
      case 'private': host.onSetPrivate(book, book.isPrivate !== true); break;
      case 'custom_button': this.runCustomButton(); break;
      default: this.emit(`${this.overflowTitleOf(key)} 未接入`); break;
    }
  }

  private runCustomButton(): void {
    const host = this.host;
    if (host === undefined) { return; }
    const sourceUrl = host.getBookSourceUrl().length > 0
      ? host.getBookSourceUrl() : (host.getBook().origin ?? '');
    if (sourceUrl.length === 0 || sourceUrl === 'loc_book') {
      this.emit('这本书没有关联书源，自定义按钮没有脚本可执行');
      return;
    }
    this.update({ isBusy: true });
    BookSourceCallback.callBackBtn(CALLBACK_EVENT_CLICK_CUSTOM_BUTTON, sourceUrl, host.getBook(), undefined)
      .then((outcome: BookSourceButtonOutcome) => {
        this.update({ isBusy: false });
        if (!outcome.ok && outcome.error.length > 0) {
          this.emit(`自定义按钮 click error\n${outcome.error}`);
          return;
        }
        if (outcome.ok) { this.applyButtonOutcome(Strings.get('custom_button'), outcome); }
      })
      .catch((e: Error) => {
        this.update({ isBusy: false });
        this.emit(`自定义按钮 click error\n${e.message}`);
      });
  }

  /** 源变量面板：读书源 URL 与 CacheManager 变量，交给页面渲染。 */
  async openSourceVariableSheet(): Promise<void> {
    const host = this.host;
    if (host === undefined) { return; }
    const sourceUrl = host.getBook().origin ?? '';
    if (sourceUrl.length === 0) { this.emit('这本书没有关联书源'); return; }
    const matched = appContainer().bookSource.getAll().find((item: BookSource) =>
      item.bookSourceUrl === sourceUrl);
    if (matched === undefined) { this.emit('找不到这本书的书源'); return; }
    const context = host.getContext();
    const variable = context === undefined ? '' : await CacheManager.getVariable(context, sourceUrl);
    const comment = (matched.variableComment ?? '').length > 0
      ? matched.variableComment ?? '' : '源变量，可在js中通过source.getVariable()获取';
    this.update({
      variableSheetTitle: Strings.get('set_source_variable'),
      variableSheetKey: sourceUrl,
      variableDraft: variable,
      variableComment: comment,
      variableSheetVisible: true
    });
  }

  /** 书籍变量面板：只取 variable JSON 的 custom 字段。 */
  async openBookVariableSheet(): Promise<void> {
    const host = this.host;
    if (host === undefined) { return; }
    let custom = '';
    try {
      const parsed = JSON.parse(host.getBook().variable ?? '{}') as Record<string, Object>;
      if (typeof parsed['custom'] === 'string') { custom = parsed['custom'] as string; }
    } catch (_e) { /* 空：坏 JSON 等同没有书籍变量 */ }
    this.update({
      variableSheetTitle: Strings.get('set_book_variable'),
      variableSheetKey: host.getBook().id,
      variableDraft: custom,
      variableComment: '书籍变量，可在js中通过book.getVariable("custom")获取',
      variableSheetVisible: true
    });
  }

  /** 保存变量面板：源变量走 CacheManager，书籍变量写回书籍 variable。 */
  async saveVariableSheet(): Promise<void> {
    const host = this.host;
    if (host === undefined) { return; }
    const context = host.getContext();
    if (context === undefined) { return; }
    const variable = this.s.variableDraft;
    const key = this.s.variableSheetKey;
    const sourceUrl = host.getBook().origin ?? '';
    const isBusyBefore = this.s.isBusy;
    this.update({ isBusy: true });
    try {
      if (key === sourceUrl && sourceUrl.length > 0) {
        const found = appContainer().bookSource.getAll().find((item: BookSource) =>
          item.bookSourceUrl === sourceUrl);
        if (found === undefined) { this.emit('找不到这本书的书源'); return; }
        await CacheManager.putVariable(context, sourceUrl, variable);
      } else {
        const parsed: Record<string, string | number> = {};
        try {
          const existing = JSON.parse(host.getBook().variable ?? '{}') as Record<string, string | number>;
          Object.keys(existing).forEach((k: string) => { parsed[k] = existing[k]; });
        } catch (_e) { /* 空：坏 JSON 重建 */ }
        parsed['custom'] = variable;
        const updated = appContainer().book.copyBook(host.getBook());
        updated.variable = JSON.stringify(parsed);
        await appContainer().book.saveImportedBooks(context, [updated]);
        host.onBookVariableSaved(updated.variable);
      }
      this.update({ variableSheetVisible: false });
      this.emit('变量已保存');
    } catch (error) {
      this.emit(`保存变量失败：${error instanceof Error ? error.message : String(error)}`);
    } finally {
      this.update({ isBusy: isBusyBefore });
    }
  }

  private copyBookUrl(): void {
    const host = this.host;
    if (host === undefined) { return; }
    const book = host.getBook();
    const url = (book.androidOriginalPath ?? '').length > 0
      ? book.androidOriginalPath ?? '' : (book.contentPath ?? '');
    if (url.length === 0) { this.emit('这本书没有可拷贝的路径'); return; }
    this.runCallbackThen(CALLBACK_EVENT_CLICK_COPY_BOOK_URL, url, () => {
      pasteboard.getSystemPasteboard().setData(
        pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, url))
        .then(() => { this.emit('已拷贝书籍路径'); })
        .catch((_e: Error) => { this.emit('拷贝失败，剪贴板不可用'); });
    });
  }

  private copyTocUrl(): void {
    const host = this.host;
    if (host === undefined) { return; }
    const url = host.getBook().tocUrl ?? '';
    if (url.length === 0) { this.emit('本地书籍没有目录链接'); return; }
    this.runCallbackThen(CALLBACK_EVENT_CLICK_COPY_TOC_URL, url, () => {
      pasteboard.getSystemPasteboard().setData(
        pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, url))
        .then(() => { this.emit('已复制目录链接'); })
        .catch((_e: Error) => { this.emit('复制失败，剪贴板不可用'); });
    });
  }

  shareBook(): void {
    const host = this.host;
    if (host === undefined) { return; }
    const text = BookSourceCallback.shareTextOf(host.getBook());
    this.runCallbackThen(CALLBACK_EVENT_CLICK_SHARE_BOOK, text, () => {
      const context = host.getContext();
      if (context === undefined) { this.copyShareFallback(text); return; }
      sharePlainText(context, text, host.getBook().title).then((shown: boolean) => {
        if (!shown) { this.copyShareFallback(text); }
      });
    });
  }

  private copyShareFallback(text: string): void {
    pasteboard.getSystemPasteboard().setData(
      pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text))
      .then(() => { this.emit('已复制书名与链接'); })
      .catch((_e: Error) => { this.emit('分享失败，剪贴板不可用'); });
  }

  private openSourceLogin(): void {
    const host = this.host;
    if (host === undefined) { return; }
    const sourceUrl = host.getBook().origin ?? '';
    if (sourceUrl.length === 0 || sourceUrl === 'loc_book') {
      this.emit('本地书籍没有书源，无法登录');
      return;
    }
    host.onOpenSourceLogin(sourceUrl);
  }

  private openSourceEdit(): void {
    const host = this.host;
    if (host === undefined) { return; }
    const sourceUrl = host.getBook().origin ?? '';
    if (sourceUrl.length === 0 || sourceUrl === 'loc_book') {
      this.emit('本地书籍没有书源变量');
      return;
    }
    host.onOpenSourceEdit(sourceUrl);
  }

  private uploadBook(): void {
    const host = this.host;
    if (host === undefined) { return; }
    const localPath = host.getBook().contentPath ?? '';
    if (localPath.length === 0) { this.emit('本地书籍没有正文文件'); return; }
    const fileName = localPath.substring(localPath.lastIndexOf('/') + 1);
    const context = host.getContext();
    if (context === undefined) { this.emit('上传失败，无法获取应用上下文'); return; }
    WebDavSync.uploadBookToRemote(context, localPath, fileName)
      .then((remote: string) => {
        AppLog.put(`[BookInfoPage] 已上传：${fileName} → ${remote}`);
        host.onBookUploaded(remote);
        this.emit(`已上传：${fileName}`);
      })
      .catch((e: Error) => {
        AppLog.put(`[BookInfoPage] 上传失败：${fileName} → ${e.message}`);
        this.emit(`上传失败：${e.message}`);
      });
  }

  private clearBookCache(): void {
    this.runCallbackThen(CALLBACK_EVENT_CLICK_CLEAR_CACHE, '', () => {
      appContainer().book.clearChapterCache();
      this.emit('已清理缓存');
    });
  }

  private openLogSheet(): void {
    this.update({ logEntries: AppLog.getAll(), logSheetVisible: true });
  }

  // ---- 人物 / 知识派生 ----

  characterRoleLabel(role: string): string {
    if (role === BK_ROLE_MALE_LEAD) { return '男主'; }
    if (role === BK_ROLE_FEMALE_LEAD) { return '女主'; }
    if (role === BK_ROLE_MALE_SUPPORTING) { return '男配'; }
    if (role === BK_ROLE_FEMALE_SUPPORTING) { return '女配'; }
    return '';
  }

  characterTagsText(profile: BookCharacterProfile): string {
    const raw = profile.tagsJson ?? '';
    const cleaned = raw.replace(/[\[\]"]/g, ' ').trim();
    if (cleaned.length === 0) { return ''; }
    return cleaned.split(',').map((tag: string) => tag.trim())
      .filter((tag: string) => tag.length > 0).join(' · ');
  }

  hasKnowledgeSection(): boolean {
    return this.s.characters.length > 0
      || this.s.knowledgeEntries.length > 0
      || this.s.recentEvents.length > 0;
  }

  eventTitleOf(event: BookCharacterEvent): string {
    const name = this.characterNameOf(event.characterId);
    const parts: string[] = [];
    if (name.length > 0) { parts.push(name); }
    if ((event.chapterTitle ?? '').length > 0) { parts.push(event.chapterTitle ?? ''); }
    return parts.length > 0 ? parts.join(' · ') : Strings.get('event_detail');
  }

  characterNameOf(id: string): string {
    const hit = this.s.characters.find((item: BookCharacterProfile) => item.id === id);
    return hit === undefined ? '' : hit.name;
  }

  // ---- 网页书文件 ----

  isWebFileBook(): boolean {
    const host = this.host;
    return host !== undefined && bookHasType(host.getBook().type ?? 0, BOOK_TYPE_WEB_FILE);
  }

  /** 打开网页书文件清单面板：先重置状态再异步加载。 */
  openWebFileSheet(openAfterImport: boolean): void {
    const host = this.host;
    if (host === undefined) { return; }
    this.update({
      webFileOpenAfterImport: openAfterImport,
      webFileSheetTitle: Strings.get('download_and_import_file'),
      webFileCandidates: [],
      webFileArchiveUri: '',
      webFileSheetVisible: true,
      webFileLoading: true
    });
    WebFileCoordinator.loadFiles(host.getBook())
      .then((files: BookInfoWebFile[]) => {
        this.update({ webFileCandidates: files, webFileLoading: false });
      })
      .catch((e: Error) => {
        this.update({ webFileCandidates: [], webFileLoading: false });
        AppLog.put(`读取网页书文件清单失败：${e.message}`);
      });
  }

  /** 选文件：支持正文 → 下载后导入；压缩包 → 列条目，单条直接导入、多条展开选择；其余 → 打开方式。 */
  async selectWebFile(file: BookInfoWebFile): Promise<void> {
    const host = this.host;
    if (host === undefined) { return; }
    if (WebFileCoordinator.isSupportedFile(file.name)) {
      const isBusyBefore = this.s.isBusy;
      this.update({ isBusy: true });
      try {
        const downloaded = await this.downloadWebFile(file);
        if (downloaded.length === 0) { return; }
        await host.onImportWebFile(downloaded, this.s.webFileOpenAfterImport);
        this.update({ webFileSheetVisible: false });
      } finally {
        this.update({ isBusy: isBusyBefore });
      }
      return;
    }
    if (WebFileCoordinator.isArchiveFile(file.name)) {
      const isBusyBefore = this.s.isBusy;
      this.update({ isBusy: true });
      try {
        const downloaded = await this.downloadWebFile(file);
        if (downloaded.length === 0) { return; }
        const context = host.getContext();
        if (context === undefined) {
          this.emit('无法访问本地存储');
          return;
        }
        const entries = await ArchiveImporter.listBookEntries(context, downloaded);
        if (entries.length <= 1) {
          await host.onImportWebArchiveEntries(downloaded, entries, this.s.webFileOpenAfterImport);
          this.update({ webFileSheetVisible: false });
          return;
        }
        this.update({
          webFileArchiveUri: downloaded,
          webFileSheetTitle: Strings.get('import_select_book'),
          webFileCandidates: entries.map((name: string): BookInfoWebFile => ({ url: downloaded, name }))
        });
      } catch (e) {
        this.emit(e instanceof Error ? `读取压缩包失败：${e.message}` : '读取压缩包失败');
      } finally {
        this.update({ isBusy: isBusyBefore });
      }
      return;
    }
    this.update({
      unsupportedFileName: file.name,
      unsupportedFileUrl: file.url,
      unsupportedOpenAfterImport: this.s.webFileOpenAfterImport,
      unsupportedVisible: true
    });
  }

  async selectArchiveEntry(entryName: string): Promise<void> {
    const host = this.host;
    if (host === undefined) { return; }
    const archiveUri = this.s.webFileArchiveUri;
    if (archiveUri.length === 0) { return; }
    const isBusyBefore = this.s.isBusy;
    this.update({ isBusy: true });
    await host.onImportWebArchiveEntries(archiveUri, [entryName], this.s.webFileOpenAfterImport);
    this.update({ webFileSheetVisible: false, isBusy: isBusyBefore });
  }

  /** 下载到 cacheDir/webfile：HTTP 非 2xx 与异常都回空串。 */
  async downloadWebFile(file: BookInfoWebFile): Promise<string> {
    const host = this.host;
    if (host === undefined) { return ''; }
    const context = host.getContext();
    if (context === undefined) { this.emit('下载失败：无法访问本地存储'); return ''; }
    const dir = `${context.cacheDir}/webfile`;
    const target = `${dir}/${WebFileCoordinator.safeFileName(file.name)}`;
    try { fileIo.mkdirSync(dir, true); } catch (_e) { /* 目录已存在 */ }
    try {
      const response = await HttpClient.downloadToFile(file.url, target);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        this.emit(`下载失败：HTTP ${response.statusCode}`);
        return '';
      }
      return target;
    } catch (error) {
      this.emit(`下载失败：${error instanceof Error ? error.message : String(error)}`);
      return '';
    }
  }

  /** 打开方式：下载后用 WantLauncher 交给外部应用。 */
  async openUnsupportedFile(): Promise<void> {
    const host = this.host;
    if (host === undefined) { return; }
    const url = this.s.unsupportedFileUrl;
    const name = this.s.unsupportedFileName;
    this.update({ unsupportedVisible: false });
    if (url.length === 0) { return; }
    const isBusyBefore = this.s.isBusy;
    this.update({ isBusy: true });
    const downloaded = await this.downloadWebFile({ url, name } as BookInfoWebFile);
    if (downloaded.length === 0) { this.update({ isBusy: isBusyBefore }); return; }
    const context = host.getContext();
    const opened = await WantLauncher.openFile(context, downloaded);
    if (!opened) { this.emit('没有可打开该文件的应用'); }
    this.update({ isBusy: isBusyBefore });
  }

  // ===== METHODS_APPEND_ANCHOR =====
}
