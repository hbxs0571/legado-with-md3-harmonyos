/**
 * 书籍详情页契约，逐条对齐上游 `ui/book/info/BookInfoContract.kt`（397 行）。
 *
 * 平台差异（均为「上游能力在本平台不存在」或「ArkTS 语法限制」，不是简化）：
 * - `android.net.Uri` 一律换成路径字符串：本地文件选择返回沙箱路径，没有 `content://` 形态。
 * - `ImmutableList<T>` 换成 `T[]`：ArkTS 没有持久化集合，界面层用 `ForEach` 消费。
 * - `Long` 换成 `number`（本地时间戳/分组掩码都在安全整数范围内）。
 * - 上游 `BookInfoSheet`/`BookInfoDialog`/`BookInfoIntent`/`BookInfoEffect` 是 sealed interface，
 *   本地按既有写法统一成「带 `kind` 判别字段的 interface + 工厂函数」。
 * - `ConflictBookSummary`/`BookshelfConflict` 在本地是 class（`domain/model/BookshelfConflict.ets`），
 *   直接复用，不重复定义。
 */
import { Book, BookChapter } from '../../model/Book';
import { BookSource } from '../../model/BookSource';
import { SearchBook } from '../../data/entities/SearchBook';
import { ReadRecordSession } from '../../model/ReadRecord';
import { BookshelfConflict, ConflictBookSummary } from '../model/BookshelfConflict';
import { PrivateAccessState, PrivateBiometricStatus } from '../model/PrivateAccess';
import { ChangeSourceMigrationOptions } from '../usecase/ChangeSourceSearchUseCase';
import { VariableEditorUiState, variableEditorUiState } from './BookSourceEditContract';

// ------------------------------------------------------------------ 阅读记录

/**
 * 阅读记录时间线的一天，对齐上游 `data/entities/readRecord/ReadRecordTimelineDay.kt`：
 * `data class ReadRecordTimelineDay(val date: String, val sessions: List<ReadRecordSession>)`。
 *
 * 本地 `ReadRecordRepository.loadBookTimelineDays` 返回的是按天分好组的会话二维数组（不带日期），
 * 日期由 `toDateKey(session.startTime)` 现场还原——契约按上游形状表达，接入页面时补日期。
 */
export interface ReadRecordTimelineDay {
  /** 本地时区的日期，格式 yyyy-MM-dd（与 `ReadRecordDetail.date` 同口径）。 */
  date: string;
  sessions: ReadRecordSession[];
}

/** 详情页顶部的标签徽标，对齐上游 `HighlightedTag`。 */
export interface HighlightedTag {
  matchedLabels: string[];
  /** 命中的自定义标签标题；没有则为 undefined。 */
  title: string | undefined;
}

// ------------------------------------------------------------------ 书籍投影

/** 详情页展示的书籍快照，对齐上游 `BookInfoBookUi`（20 字段）。 */
export interface BookInfoBookUi {
  bookUrl: string;
  name: string;
  author: string;
  /** 真实作者（书源给出的原始作者，可能与用户改过的 `author` 不同）。 */
  realAuthor: string;
  origin: string;
  originName: string;
  coverPath: string | undefined;
  /** 分组位掩码；上游是 `Long`。 */
  group: number;
  isLocal: boolean;
  type: number;
  canUpdate: boolean;
  disableReadRecord: boolean;
  splitLongChapter: boolean;
  durChapterTitle: string | undefined;
  latestChapterTitle: string | undefined;
  totalChapterNum: number;
  durChapterIndex: number;
  durChapterPos: number;
  remark: string | undefined;
  intro: string | undefined;
}

/**
 * 对齐上游 `BookInfoBookUi.toConflictSummary()`。
 *
 * `coverUrl` 取详情页展示用的封面路径；`customCoverUrl` 上游恒为 null（详情页只拿到合成后的封面），
 * 本地 `ConflictBookSummary` 的字段是必填字符串，这里给空串表达「没有单独的原始封面」。
 */
export function bookInfoBookUiToConflictSummary(ui: BookInfoBookUi): ConflictBookSummary {
  const summary = new ConflictBookSummary();
  summary.bookUrl = ui.bookUrl;
  summary.name = ui.name;
  summary.author = ui.author;
  summary.coverUrl = ui.coverPath !== undefined ? ui.coverPath : '';
  summary.customCoverUrl = '';
  summary.origin = ui.origin;
  summary.sourceName = ui.originName.length > 0 ? ui.originName : ui.origin;
  summary.totalChapterNum = ui.totalChapterNum;
  summary.latestChapterTitle = ui.latestChapterTitle !== undefined ? ui.latestChapterTitle : '';
  return summary;
}

/** 对齐上游 `BookInfoSourceUi`。 */
export interface BookInfoSourceUi {
  sourceUrl: string;
  hasLogin: boolean;
  hasCustomButton: boolean;
}

/** 对齐上游 `BookInfoCharacterUi`。 */
export interface BookInfoCharacterUi {
  id: string;
  name: string;
  avatarUri: string | undefined;
  role: string;
  tags: string;
  summary: string;
}

/** 对齐上游 `BookInfoKnowledgeUi`。 */
export interface BookInfoKnowledgeUi {
  id: string;
  type: string;
  title: string;
  summary: string;
}

/** 对齐上游 `BookInfoEventUi`。 */
export interface BookInfoEventUi {
  id: string;
  chapterTitle: string;
  eventTimeText: string;
  content: string;
  characterName: string;
}

/** 对齐上游 `BookInfoWebFile`（上游重写 `toString()` 返回 name，本地由界面层取 `name`）。 */
export interface BookInfoWebFile {
  url: string;
  name: string;
}

/** 对齐上游 `RelatedBooksUi`：同一作品在其他书源的搜索结果。 */
export interface RelatedBooksUi {
  key: string;
  title: string;
  url: string;
  resolvedUrl: string;
  books: SearchBook[];
}

// ------------------------------------------------------------------ 面板

/**
 * 详情页面板，对齐上游 `BookInfoSheet`（9 分支）。
 *
 * `kind` 取值：`None`/`CoverPicker`/`GroupPicker`/`ShelfDelete`/`SourcePicker`/
 * `ReadRecord`/`WebFiles`/`ArchiveEntries`/`Variable`。
 */
export interface BookInfoSheet {
  kind: string;
  /** SourcePicker：被换源的那本旧书。 */
  oldBook: Book | undefined;
  /** WebFiles / ArchiveEntries：导入后是否直接打开。 */
  openAfterImport: boolean;
  /** ArchiveEntries：压缩包路径（上游 `archiveUri: Uri`）。 */
  archiveUri: string;
  /** ArchiveEntries：包内条目名。 */
  entries: string[];
  /** Variable：变量编辑器状态。 */
  editor: VariableEditorUiState | undefined;
}

export function bookInfoSheetNone(): BookInfoSheet {
  return {
    kind: 'None', oldBook: undefined, openAfterImport: false,
    archiveUri: '', entries: [], editor: undefined
  };
}

export function bookInfoSheetCoverPicker(): BookInfoSheet {
  return {
    kind: 'CoverPicker', oldBook: undefined, openAfterImport: false,
    archiveUri: '', entries: [], editor: undefined
  };
}

export function bookInfoSheetGroupPicker(): BookInfoSheet {
  return {
    kind: 'GroupPicker', oldBook: undefined, openAfterImport: false,
    archiveUri: '', entries: [], editor: undefined
  };
}

/** 已入架书籍的删除 Sheet：其他副本 / 分组 / 删除确认。 */
export function bookInfoSheetShelfDelete(): BookInfoSheet {
  return {
    kind: 'ShelfDelete', oldBook: undefined, openAfterImport: false,
    archiveUri: '', entries: [], editor: undefined
  };
}

export function bookInfoSheetSourcePicker(oldBook: Book): BookInfoSheet {
  return {
    kind: 'SourcePicker', oldBook: oldBook, openAfterImport: false,
    archiveUri: '', entries: [], editor: undefined
  };
}

export function bookInfoSheetReadRecord(): BookInfoSheet {
  return {
    kind: 'ReadRecord', oldBook: undefined, openAfterImport: false,
    archiveUri: '', entries: [], editor: undefined
  };
}

export function bookInfoSheetWebFiles(openAfterImport: boolean): BookInfoSheet {
  return {
    kind: 'WebFiles', oldBook: undefined, openAfterImport: openAfterImport,
    archiveUri: '', entries: [], editor: undefined
  };
}

export function bookInfoSheetArchiveEntries(archiveUri: string, entries: string[],
  openAfterImport: boolean): BookInfoSheet {
  return {
    kind: 'ArchiveEntries', oldBook: undefined, openAfterImport: openAfterImport,
    archiveUri: archiveUri, entries: entries, editor: undefined
  };
}

export function bookInfoSheetVariable(editor: VariableEditorUiState): BookInfoSheet {
  return {
    kind: 'Variable', oldBook: undefined, openAfterImport: false,
    archiveUri: '', entries: [], editor: editor
  };
}

/**
 * 详情页弹窗，对齐上游 `BookInfoDialog`（3 分支）。
 *
 * `kind` 取值：`EditRemark`/`PhotoPreview`/`UnsupportedWebFile`。
 */
export interface BookInfoDialog {
  kind: string;
  /** EditRemark：当前备注；没有则为 undefined（编辑框留空）。 */
  remark: string | undefined;
  /** PhotoPreview：图片路径。 */
  path: string;
  /** UnsupportedWebFile：无法导入的文件。 */
  webFile: BookInfoWebFile | undefined;
  /** UnsupportedWebFile：导入后是否直接打开。 */
  openAfterImport: boolean;
}

export function bookInfoDialogEditRemark(remark: string | undefined): BookInfoDialog {
  return {
    kind: 'EditRemark', remark: remark, path: '',
    webFile: undefined, openAfterImport: false
  };
}

export function bookInfoDialogPhotoPreview(path: string): BookInfoDialog {
  return {
    kind: 'PhotoPreview', remark: undefined, path: path,
    webFile: undefined, openAfterImport: false
  };
}

export function bookInfoDialogUnsupportedWebFile(webFile: BookInfoWebFile,
  openAfterImport: boolean): BookInfoDialog {
  return {
    kind: 'UnsupportedWebFile', remark: undefined, path: '',
    webFile: webFile, openAfterImport: openAfterImport
  };
}

// ------------------------------------------------------------------ 状态

/** 详情页整体状态，对齐上游 `BookInfoUiState`（41 字段）。 */
export interface BookInfoUiState {
  book: BookInfoBookUi | undefined;
  hasChapters: boolean;
  tocLoadFailed: boolean;
  webFiles: BookInfoWebFile[];
  highlightedTags: HighlightedTag[];
  kindLabels: string[];
  /** 分组名（多个用逗号连接）；没有分组时为 undefined。 */
  groupNames: string | undefined;
  hasCustomGroup: boolean;
  readRecordTotalTime: number;
  readRecordTimelineDays: ReadRecordTimelineDay[];
  inBookshelf: boolean;
  bookSource: BookSource | undefined;
  bookSourceUi: BookInfoSourceUi | undefined;
  relatedBooks: RelatedBooksUi[];
  characters: BookInfoCharacterUi[];
  knowledgeEntries: BookInfoKnowledgeUi[];
  recentEvents: BookInfoEventUi[];
  isTocLoading: boolean;
  isBusy: boolean;
  deleteAlertEnabled: boolean;
  deleteOriginal: boolean;
  showAppLogSheet: boolean;
  sheet: BookInfoSheet;
  dialog: BookInfoDialog | undefined;
  bookInfoFollowCoverColor: boolean;
  bookInfoNetworkCoverBackground: string;
  bookInfoDefaultCoverBackground: string;
  loadCoverOnlyOnWifi: boolean;
  defaultCover: string;
  defaultCoverDark: string;
  showMangaUi: boolean;
  /** 加入书架时发现的疑似重复；非空时由冲突 Sheet 决定共存还是迁移。 */
  shelfConflict: BookshelfConflict | undefined;
  isResolvingShelfConflict: boolean;
  /**
   * 书架里同一部作品的其他副本（不含本书自身）。
   *
   * 两种用途：本书未入架且非空时，入架会弹冲突 Sheet，书架按钮提前标成冲突态；
   * 本书已入架且非空时，由删除 Sheet 列出，供用户确认没删错副本 / 切到另一个副本。
   */
  shelfDuplicates: ConflictBookSummary[];
  /** 本书是否私密（单本标记 ∪ 所属私密分组）。 */
  bookPrivate: boolean;
  /** 进入本页时这本书是否需要验证（页面内刚标记私密不会立刻脱敏）。 */
  privateLockedByEntry: boolean;
  /** 本书为私密书籍且尚未解锁：详情页只显示锁定态。 */
  privateLocked: boolean;
  privateAccess: PrivateAccessState;
  /** 应用内密码解锁弹窗（生物不可用或用户选择密码时）。 */
  showPrivatePasswordDialog: boolean;
}

/** 空的私密访问状态：未解锁、无密码、生物不可用、总开关关闭。 */
export function bookInfoEmptyPrivateAccess(): PrivateAccessState {
  const state: PrivateAccessState = {
    isUnlocked: false,
    hasPassword: false,
    isAppStartVerified: false,
    biometricStatus: PrivateBiometricStatus.Unavailable,
    biometricEnabled: false,
    grantedBookUrls: new Set<string>(),
    grantedGroupIds: new Set<number>(),
    isEnabled: false
  };
  return state;
}

/** 对齐上游 `BookInfoUiState()` 的默认值。 */
export function emptyBookInfoUiState(): BookInfoUiState {
  return {
    book: undefined,
    hasChapters: false,
    tocLoadFailed: false,
    webFiles: [],
    highlightedTags: [],
    kindLabels: [],
    groupNames: undefined,
    hasCustomGroup: false,
    readRecordTotalTime: 0,
    readRecordTimelineDays: [],
    inBookshelf: false,
    bookSource: undefined,
    bookSourceUi: undefined,
    relatedBooks: [],
    characters: [],
    knowledgeEntries: [],
    recentEvents: [],
    isTocLoading: false,
    isBusy: false,
    deleteAlertEnabled: true,
    deleteOriginal: false,
    showAppLogSheet: false,
    sheet: bookInfoSheetNone(),
    dialog: undefined,
    bookInfoFollowCoverColor: true,
    bookInfoNetworkCoverBackground: 'on',
    bookInfoDefaultCoverBackground: 'on',
    loadCoverOnlyOnWifi: false,
    defaultCover: '',
    defaultCoverDark: '',
    showMangaUi: true,
    shelfConflict: undefined,
    isResolvingShelfConflict: false,
    shelfDuplicates: [],
    bookPrivate: false,
    privateLockedByEntry: false,
    privateLocked: false,
    privateAccess: bookInfoEmptyPrivateAccess(),
    showPrivatePasswordDialog: false
  };
}

// ------------------------------------------------------------------ 菜单动作

/** 详情页菜单动作，对齐上游 `BookInfoMenuAction`（20 值，顺序一致）。 */
export enum BookInfoMenuAction {
  CustomButton = 0,
  Edit = 1,
  Share = 2,
  Upload = 3,
  SyncRemote = 4,
  Refresh = 5,
  ReadRecord = 6,
  ToggleReadRecordDisabled = 7,
  Login = 8,
  Top = 9,
  SetSourceVariable = 10,
  SetBookVariable = 11,
  CopyBookUrl = 12,
  CopyTocUrl = 13,
  ToggleCanUpdate = 14,
  ToggleSplitLongChapter = 15,
  ToggleDeleteAlert = 16,
  ClearCache = 17,
  ShowLog = 18,
  TogglePrivate = 19
}

// ------------------------------------------------------------------ 意图

/**
 * 详情页意图，对齐上游 `BookInfoIntent`（49 分支）。
 *
 * 槽位约定：`textValue`/`secondText`/`thirdText` 存字符串，
 * `numberValue`/`secondNumber`/`thirdNumber` 存数字，`boolValue` 存布尔，
 * `menuAction`/`book`/`toc`/`source`/`options`/`summary`/`webFile`/`archiveUri`/`entries`
 * 存结构化载荷。
 */
export interface BookInfoIntent {
  kind: string;
  textValue: string;
  secondText: string;
  thirdText: string;
  numberValue: number;
  secondNumber: number;
  thirdNumber: number;
  boolValue: boolean;
  menuAction: BookInfoMenuAction;
  book: Book | undefined;
  toc: BookChapter[];
  source: BookSource | undefined;
  options: ChangeSourceMigrationOptions | undefined;
  summary: ConflictBookSummary | undefined;
  webFile: BookInfoWebFile | undefined;
  archiveUri: string;
  entries: string[];
  oldBookUrl: string;
}

function bookInfoIntentBase(kind: string): BookInfoIntent {
  return {
    kind: kind,
    textValue: '',
    secondText: '',
    thirdText: '',
    numberValue: 0,
    secondNumber: 0,
    thirdNumber: 0,
    boolValue: false,
    menuAction: BookInfoMenuAction.CustomButton,
    book: undefined,
    toc: [],
    source: undefined,
    options: undefined,
    summary: undefined,
    webFile: undefined,
    archiveUri: '',
    entries: [],
    oldBookUrl: ''
  };
}

/** 无载荷意图。 */
export function bookInfoIntentSimple(kind: string): BookInfoIntent {
  return bookInfoIntentBase(kind);
}

export function bookInfoIntentUpdateVariable(value: string): BookInfoIntent {
  const intent = bookInfoIntentBase('UpdateVariable');
  intent.textValue = value;
  return intent;
}

export function bookInfoIntentMenuAction(action: BookInfoMenuAction): BookInfoIntent {
  const intent = bookInfoIntentBase('MenuAction');
  intent.menuAction = action;
  return intent;
}

export function bookInfoIntentAuthorClick(longClick: boolean): BookInfoIntent {
  const intent = bookInfoIntentBase('AuthorClick');
  intent.boolValue = longClick;
  return intent;
}

export function bookInfoIntentBookNameClick(longClick: boolean): BookInfoIntent {
  const intent = bookInfoIntentBase('BookNameClick');
  intent.boolValue = longClick;
  return intent;
}

export function bookInfoIntentSaveCover(path: string): BookInfoIntent {
  const intent = bookInfoIntentBase('SaveCover');
  intent.textValue = path;
  return intent;
}

export function bookInfoIntentUpdateRemark(remark: string): BookInfoIntent {
  const intent = bookInfoIntentBase('UpdateRemark');
  intent.textValue = remark;
  return intent;
}

export function bookInfoIntentSelectGroup(groupId: number): BookInfoIntent {
  const intent = bookInfoIntentBase('SelectGroup');
  intent.numberValue = groupId;
  return intent;
}

export function bookInfoIntentSelectCover(coverUrl: string): BookInfoIntent {
  const intent = bookInfoIntentBase('SelectCover');
  intent.textValue = coverUrl;
  return intent;
}

/** 换源后替换本书（含迁移选项）。 */
export function bookInfoIntentReplaceWithSource(source: BookSource, book: Book,
  toc: BookChapter[], options: ChangeSourceMigrationOptions): BookInfoIntent {
  const intent = bookInfoIntentBase('ReplaceWithSource');
  intent.source = source;
  intent.book = book;
  intent.toc = toc;
  intent.options = options;
  return intent;
}

/** 把新书源作为另一本书加入书架，不动当前书。 */
export function bookInfoIntentAddSourceAsNewBook(book: Book, toc: BookChapter[]): BookInfoIntent {
  const intent = bookInfoIntentBase('AddSourceAsNewBook');
  intent.book = book;
  intent.toc = toc;
  return intent;
}

export function bookInfoIntentOpenShelfConflictBook(summary: ConflictBookSummary): BookInfoIntent {
  const intent = bookInfoIntentBase('OpenShelfConflictBook');
  intent.summary = summary;
  return intent;
}

/** 删除 Sheet：切到同名同作者的其他副本。 */
export function bookInfoIntentOpenShelfDuplicate(summary: ConflictBookSummary): BookInfoIntent {
  const intent = bookInfoIntentBase('OpenShelfDuplicate');
  intent.summary = summary;
  return intent;
}

/** 删除 Sheet：确认删除本书（Sheet 即确认框，不再弹二次确认）。 */
export function bookInfoIntentShelfDeleteConfirm(deleteOriginal: boolean): BookInfoIntent {
  const intent = bookInfoIntentBase('ShelfDeleteConfirm');
  intent.boolValue = deleteOriginal;
  return intent;
}

export function bookInfoIntentCoexistWithShelfConflict(existingBookUrl: string,
  options: ChangeSourceMigrationOptions): BookInfoIntent {
  const intent = bookInfoIntentBase('CoexistWithShelfConflict');
  intent.oldBookUrl = existingBookUrl;
  intent.options = options;
  return intent;
}

export function bookInfoIntentMigrateShelfConflict(existingBookUrl: string,
  options: ChangeSourceMigrationOptions): BookInfoIntent {
  const intent = bookInfoIntentBase('MigrateShelfConflict');
  intent.oldBookUrl = existingBookUrl;
  intent.options = options;
  return intent;
}

export function bookInfoIntentReplaceConflictingBook(oldBook: Book, source: BookSource,
  book: Book, toc: BookChapter[], options: ChangeSourceMigrationOptions): BookInfoIntent {
  const intent = bookInfoIntentBase('ReplaceConflictingBook');
  intent.book = book;
  intent.toc = toc;
  intent.source = source;
  intent.options = options;
  intent.oldBookUrl = oldBook.contentPath !== undefined ? oldBook.contentPath : oldBook.id;
  return intent;
}

export function bookInfoIntentSelectWebFile(webFile: BookInfoWebFile,
  openAfterImport: boolean): BookInfoIntent {
  const intent = bookInfoIntentBase('SelectWebFile');
  intent.webFile = webFile;
  intent.boolValue = openAfterImport;
  return intent;
}

export function bookInfoIntentOpenUnsupportedWebFile(webFile: BookInfoWebFile): BookInfoIntent {
  const intent = bookInfoIntentBase('OpenUnsupportedWebFile');
  intent.webFile = webFile;
  return intent;
}

export function bookInfoIntentSelectArchiveEntry(archiveUri: string, entryName: string,
  openAfterImport: boolean): BookInfoIntent {
  const intent = bookInfoIntentBase('SelectArchiveEntry');
  intent.archiveUri = archiveUri;
  intent.entries = [entryName];
  intent.boolValue = openAfterImport;
  return intent;
}

/** 相关书籍（其他书源的同名作品）点击。 */
export function bookInfoIntentRelatedBookClick(bookUrl: string, origin: string,
  name: string): BookInfoIntent {
  const intent = bookInfoIntentBase('RelatedBookClick');
  intent.textValue = bookUrl;
  intent.secondText = origin;
  intent.thirdText = name;
  return intent;
}

/** 相关书籍「查看更多」。 */
export function bookInfoIntentRelatedBooksMore(title: string, url: string): BookInfoIntent {
  const intent = bookInfoIntentBase('RelatedBooksMore');
  intent.textValue = title;
  intent.secondText = url;
  return intent;
}

export function bookInfoIntentCharacterClick(characterId: string): BookInfoIntent {
  const intent = bookInfoIntentBase('CharacterClick');
  intent.textValue = characterId;
  return intent;
}

export function bookInfoIntentSetDefaultBookTreeUri(value: string): BookInfoIntent {
  const intent = bookInfoIntentBase('SetDefaultBookTreeUri');
  intent.textValue = value;
  return intent;
}

/** 简介 HTML 中 `<button>名称@onclick:脚本</button>` 的点击。 */
export function bookInfoIntentIntroButtonClick(name: string, click: string): BookInfoIntent {
  const intent = bookInfoIntentBase('IntroButtonClick');
  intent.textValue = name;
  intent.secondText = click;
  return intent;
}

/** 简介 HTML 图片携带 `{"click":"脚本"}` 参数时的点击。 */
export function bookInfoIntentIntroImageClick(click: string): BookInfoIntent {
  const intent = bookInfoIntentBase('IntroImageClick');
  intent.textValue = click;
  return intent;
}

/** 简介 HTML 图片长按。 */
export function bookInfoIntentIntroImageLongClick(source: string): BookInfoIntent {
  const intent = bookInfoIntentBase('IntroImageLongClick');
  intent.textValue = source;
  return intent;
}

export function bookInfoIntentSubmitPrivatePassword(password: string): BookInfoIntent {
  const intent = bookInfoIntentBase('SubmitPrivatePassword');
  intent.textValue = password;
  return intent;
}

// ------------------------------------------------------------------ 效果

/**
 * 详情页一次性副作用，对齐上游 `BookInfoEffect`（20 分支）。
 *
 * 槽位：`message`/`url`/`event`/`name`/`click`/`bookUrl`/`sourceUrl`/`title`/`mimeType`/
 * `path`/`chooserTitle`/`text` 存字符串，`resultCode`/`chapterIndex` 存数字，
 * `book`/`source`/`action` 存结构化载荷。
 */
export interface BookInfoEffect {
  kind: string;
  message: string;
  url: string;
  event: string;
  name: string;
  click: string;
  bookUrl: string;
  sourceUrl: string;
  title: string;
  mimeType: string;
  path: string;
  chooserTitle: string;
  text: string;
  author: string;
  origin: string;
  coverPath: string;
  exploreUrl: string;
  characterId: string;
  /** Finish：返回结果码；undefined 表示不设置。 */
  resultCode: number | undefined;
  /** Finish：是否在转场动画之后返回。 */
  afterTransition: boolean;
  /** OpenReader：是否已在书架。 */
  inBookshelf: boolean;
  /** OpenReader：章节是否被换过（决定阅读器是否重载）。 */
  chapterChanged: boolean;
  book: Book | undefined;
  source: BookSource | undefined;
  action: BookInfoCallbackAction | undefined;
}

function bookInfoEffectBase(kind: string): BookInfoEffect {
  return {
    kind: kind,
    message: '', url: '', event: '', name: '', click: '',
    bookUrl: '', sourceUrl: '', title: '', mimeType: '', path: '',
    chooserTitle: '', text: '', author: '', origin: '', coverPath: '',
    exploreUrl: '', characterId: '',
    resultCode: undefined, afterTransition: false,
    inBookshelf: false, chapterChanged: false,
    book: undefined, source: undefined, action: undefined
  };
}

export function bookInfoEffectShowMessage(message: string): BookInfoEffect {
  const effect = bookInfoEffectBase('ShowMessage');
  effect.message = message;
  return effect;
}

/** 交给宿主弹出系统生物验证框（需要 Activity 承载）。 */
export function bookInfoEffectRequestBiometricUnlock(): BookInfoEffect {
  return bookInfoEffectBase('RequestBiometricUnlock');
}

/** 私密功能需要本地密码：引导去设置页。 */
export function bookInfoEffectNavigateToLocalPasswordSettings(): BookInfoEffect {
  return bookInfoEffectBase('NavigateToLocalPasswordSettings');
}

export function bookInfoEffectFinish(resultCode: number | undefined,
  afterTransition: boolean): BookInfoEffect {
  const effect = bookInfoEffectBase('Finish');
  effect.resultCode = resultCode;
  effect.afterTransition = afterTransition;
  return effect;
}

export function bookInfoEffectOpenBookInfoEdit(bookUrl: string): BookInfoEffect {
  const effect = bookInfoEffectBase('OpenBookInfoEdit');
  effect.bookUrl = bookUrl;
  return effect;
}

export function bookInfoEffectOpenToc(bookUrl: string): BookInfoEffect {
  const effect = bookInfoEffectBase('OpenToc');
  effect.bookUrl = bookUrl;
  return effect;
}

export function bookInfoEffectOpenReader(book: Book, inBookshelf: boolean,
  chapterChanged: boolean): BookInfoEffect {
  const effect = bookInfoEffectBase('OpenReader');
  effect.book = book;
  effect.inBookshelf = inBookshelf;
  effect.chapterChanged = chapterChanged;
  return effect;
}

export function bookInfoEffectOpenBookSourceEdit(sourceUrl: string): BookInfoEffect {
  const effect = bookInfoEffectBase('OpenBookSourceEdit');
  effect.sourceUrl = sourceUrl;
  return effect;
}

export function bookInfoEffectOpenSourceLogin(sourceUrl: string): BookInfoEffect {
  const effect = bookInfoEffectBase('OpenSourceLogin');
  effect.sourceUrl = sourceUrl;
  return effect;
}

export function bookInfoEffectOpenSelectBooksDir(): BookInfoEffect {
  return bookInfoEffectBase('OpenSelectBooksDir');
}

/** 上游 `OpenFile(uri: Uri, mimeType: String)`：本地 uri 换成路径字符串。 */
export function bookInfoEffectOpenFile(uri: string, mimeType: string): BookInfoEffect {
  const effect = bookInfoEffectBase('OpenFile');
  effect.url = uri;
  effect.mimeType = mimeType;
  return effect;
}

/** 书源自定义按钮/回调：交给宿主用 JS 引擎执行。 */
export function bookInfoEffectRunSourceCallback(event: string, source: BookSource | undefined,
  book: Book, action: BookInfoCallbackAction): BookInfoEffect {
  const effect = bookInfoEffectBase('RunSourceCallback');
  effect.event = event;
  effect.source = source;
  effect.book = book;
  effect.action = action;
  return effect;
}

export function bookInfoEffectNavigateToBookInfo(name: string | undefined,
  author: string | undefined, bookUrl: string, origin: string | undefined,
  coverPath: string | undefined): BookInfoEffect {
  const effect = bookInfoEffectBase('NavigateToBookInfo');
  effect.name = name !== undefined ? name : '';
  effect.author = author !== undefined ? author : '';
  effect.bookUrl = bookUrl;
  effect.origin = origin !== undefined ? origin : '';
  effect.coverPath = coverPath !== undefined ? coverPath : '';
  return effect;
}

export function bookInfoEffectNavigateToExploreShow(title: string | undefined,
  sourceUrl: string, exploreUrl: string | undefined): BookInfoEffect {
  const effect = bookInfoEffectBase('NavigateToExploreShow');
  effect.title = title !== undefined ? title : '';
  effect.sourceUrl = sourceUrl;
  effect.exploreUrl = exploreUrl !== undefined ? exploreUrl : '';
  return effect;
}

export function bookInfoEffectOpenCharacterDetail(bookUrl: string,
  characterId: string | undefined): BookInfoEffect {
  const effect = bookInfoEffectBase('OpenCharacterDetail');
  effect.bookUrl = bookUrl;
  effect.characterId = characterId !== undefined ? characterId : '';
  return effect;
}

export function bookInfoEffectOpenCharacterNetwork(bookUrl: string): BookInfoEffect {
  const effect = bookInfoEffectBase('OpenCharacterNetwork');
  effect.bookUrl = bookUrl;
  return effect;
}

export function bookInfoEffectOpenCharacterList(bookUrl: string): BookInfoEffect {
  const effect = bookInfoEffectBase('OpenCharacterList');
  effect.bookUrl = bookUrl;
  return effect;
}

export function bookInfoEffectOpenKnowledgeList(bookUrl: string): BookInfoEffect {
  const effect = bookInfoEffectBase('OpenKnowledgeList');
  effect.bookUrl = bookUrl;
  return effect;
}

export function bookInfoEffectOpenEventList(bookUrl: string): BookInfoEffect {
  const effect = bookInfoEffectBase('OpenEventList');
  effect.bookUrl = bookUrl;
  return effect;
}

/** 简介按钮/图片触发的书源 JS 执行，由宿主（持有窗口）用书源 JS 扩展运行。 */
export function bookInfoEffectRunIntroJs(name: string, click: string,
  source: BookSource | undefined, book: Book): BookInfoEffect {
  const effect = bookInfoEffectBase('RunIntroJs');
  effect.name = name;
  effect.click = click;
  effect.source = source;
  effect.book = book;
  return effect;
}

// ------------------------------------------------------------------ 回调动作

/**
 * 书源回调的落地动作，对齐上游 `BookInfoCallbackAction`（5 分支）。
 *
 * `kind` 取值：`Search`/`ShareText`/`CopyText`/`ClearCache`/`None`。
 */
export interface BookInfoCallbackAction {
  kind: string;
  /** Search：搜索关键词。 */
  keyword: string;
  /** ShareText：分享面板标题。 */
  chooserTitle: string;
  /** ShareText / CopyText：正文。 */
  text: string;
}

function bookInfoCallbackActionBase(kind: string): BookInfoCallbackAction {
  return { kind: kind, keyword: '', chooserTitle: '', text: '' };
}

export function bookInfoCallbackSearch(keyword: string): BookInfoCallbackAction {
  const action = bookInfoCallbackActionBase('Search');
  action.keyword = keyword;
  return action;
}

export function bookInfoCallbackShareText(chooserTitle: string,
  text: string): BookInfoCallbackAction {
  const action = bookInfoCallbackActionBase('ShareText');
  action.chooserTitle = chooserTitle;
  action.text = text;
  return action;
}

export function bookInfoCallbackCopyText(text: string): BookInfoCallbackAction {
  const action = bookInfoCallbackActionBase('CopyText');
  action.text = text;
  return action;
}

export function bookInfoCallbackClearCache(): BookInfoCallbackAction {
  return bookInfoCallbackActionBase('ClearCache');
}

export function bookInfoCallbackNone(): BookInfoCallbackAction {
  return bookInfoCallbackActionBase('None');
}
