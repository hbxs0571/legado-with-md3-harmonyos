/**
 * 阅读页弹层视图族（批12 从 pages/ReaderPage.ets 的 build() 抽出）。
 *
 * 这些弹层在 build() 里是连续的一串 if，各自挂一个已抽出的子组件：
 * 自动翻页设置、更多操作、图片样式、翻页动画、模拟追读、更多操作配置/占位、
 * 日志、编辑内容、正文处理、AI 净化、AI 改写、改写要求配置、场景配乐、
 * 配乐总览、字典、音频下载、字符集、高亮规则、图片预览。
 *
 * 抽出手法沿用 `ReaderTopBarView.ets` 的既定做法：只读状态由 deps 传值，
 * 写页面 @State 一律走 deps 回调转交页面（全局 @Builder 没有 `this`，不能直接写）。
 * 渲染结构、顺序与修饰链逐字保持不变，z 序不变。
 */
import { ReaderAutoPageSettingsSheet } from '../../components/ReaderAutoPageSettingsSheet';
import { ReaderMoreActionsSheet, ReaderMoreAction } from '../../components/ReaderMoreActionsSheet';
import { ReaderImageStyleMenu } from '../../components/ReaderImageStyleMenu';
import { ReaderPageAnimMenu } from '../../components/ReaderPageAnimMenu';
import { ReaderSimulatedReadingSheet } from '../../components/ReaderSimulatedReadingSheet';
import { AppLogSheet } from '../../components/AppLogSheet';
import { ReaderContentEditSheet } from '../../components/ReaderContentEditSheet';
import { AiTextCleanSheet } from '../../components/AiTextCleanSheet';
import { AiTextRewriteSheet } from '../../components/AiTextRewriteSheet';
import { AiRewritePresetConfigSheet } from '../../components/AiRewritePresetConfigSheet';
import { ChapterSummarySheet } from '../../components/ChapterSummarySheet';
import { BgmSceneSheet } from '../../components/BgmSceneSheet';
import { BgmSceneTableSheet } from '../../components/BgmSceneTableSheet';
import { DictSheet } from '../../components/DictSheet';
import { DictIntent, DictUiState } from '../../domain/contract/DictContract';
import {
  ChangeChapterSourceIntent,
  ChangeChapterSourceUiState
} from '../../domain/contract/ChangeChapterSourceContract';
import { SearchBook } from '../../data/entities/SearchBook';
import { ChangeChapterSourceSheet } from '../../pages/ChangeChapterSourceSheet';
import { ReaderAudioDownloadSheet, AudioDownloadRow } from '../../components/ReaderAudioDownloadSheet';
import { ReaderCharsetDialog } from '../../components/ReaderCharsetDialog';
import { ReaderImagePreview } from '../../components/ReaderImagePreview';
import { ReaderTextProcessingSheet } from '../../pages/ReaderTextProcessingSheet';
import { ReaderHighlightRuleSheet } from '../../pages/ReaderHighlightRuleSheet';
import { moreActionConfigurationSheet, moreActionUnavailableSheet, ReaderMoreActionViewDeps } from './ReaderMoreActionView.ets';
import { Book } from '../../model/Book';
import { ReplaceRule } from '../../model/ReplaceRule';
import { BookContentProcess } from '../../model/BookContentProcess';
import { ReaderHighlightRule } from '../../model/ReaderHighlightRule';
import { ReaderMoreActionConfig } from '../../data/repository/ReaderMoreActionsRepository';
import { ReadAloudAudioProgress } from '../../data/repository/ReadAloudAudioRepository';
import {
  AiRewritePresetConfigUiState, AiRewritePresetUi, AiTextCleanUiState, AiTextRewriteUiState
} from '../../model/AiReadTextModels';
import { ChapterSummaryUiState } from '../../domain/contract/ReadAiContract';
import { LocalReaderPage } from '../../pages/LocalReaderPaginator';
import { ReaderMenuStyleController } from '../core/menu/ReaderMenuStyleController.ets';
import { ReaderMoreActionController } from '../core/menu/ReaderMoreActionController.ets';
import { ReaderAutoPageController } from '../core/page/ReaderAutoPageController.ets';
import { ReaderAiTextController } from '../core/ai/ReaderAiTextController';
import { ReaderBgmSceneController } from '../core/audio/ReaderBgmSceneController.ets';
import { ReaderAudioDownloadController } from '../core/audio/ReaderAudioDownloadController.ets';
import { Strings } from '../../lib/Strings';

export interface ReaderSheetLayerViewDeps {
  // ---- 控制器（弹层直接读它们的只读方法） ----
  menuStyle: ReaderMenuStyleController;
  moreActions: ReaderMoreActionController;
  autoPage: ReaderAutoPageController;
  aiText: ReaderAiTextController;
  bgmScene: ReaderBgmSceneController;
  audioDownload: ReaderAudioDownloadController;

  // ---- 自动翻页设置（上游 ReadBookSheet.AutoPageSettings） ----
  autoPageSettingsVisible: boolean;
  autoReadSpeedSeconds: number;
  onOpenCatalog: () => void;
  onOpenSettings: () => void;
  setAutoPageActive: (value: boolean) => void;
  setAutoPageSettingsVisible: (value: boolean) => void;

  // ---- 更多操作（上游 ReadBookSheet.MoreActions） ----
  controlsVisible: boolean;
  overflowVisible: boolean;
  book: Book;
  displayChapterTitle: string;
  showMenuIcon: boolean;
  moreActionMenuId: string;
  moreActionPage: number;
  getChapterIndex: () => number;
  getChapterCount: () => number;
  setMoreActionMenuId: (value: string) => void;
  setMoreActionPage: (value: number) => void;
  setOverflowVisible: (value: boolean) => void;
  setImageStyleMenuVisible: (value: boolean) => void;
  onOpenChangeSource: () => void;
  onOpenChapterChangeSource: () => void;
  onRefreshCurrentChapter: () => void;
  onRefreshAfterChapter: () => void;
  onRunSourceCustomButton: (longPress: boolean) => void;

  // ---- 图片样式 / 翻页动画 ----
  imageStyleMenuVisible: boolean;
  activeImageStyle: string;
  chooseImageStyle: (style: string) => void;
  pageAnimMenuVisible: boolean;
  selectedPageAnimIndex: () => number;
  choosePageAnim: (anim: number) => void;
  setPageAnimMenuVisible: (value: boolean) => void;

  // ---- 模拟追读（上游 ReadBookSheet.SimulatedReading） ----
  simulatedReadingVisible: boolean;
  simReadEnabled: boolean;
  simReadStartDate: string;
  simReadDailyInput: string;
  simReadStartChapterInput: string;
  onSimulatedReadingChange: (enabled: boolean, startDate: string, startChapter: number, dailyChapters: number) => void;
  onUnavailableAction: (message: string) => void;
  setSimulatedReadingVisible: (value: boolean) => void;

  // ---- 更多操作配置 / 占位 ----
  moreActionConfigVisible: boolean;
  moreActionShellVisible: boolean;
  draftMoreActions: ReaderMoreActionConfig[];
  moreActionDeps: ReaderMoreActionViewDeps;

  // ---- 日志 ----
  logSheetVisible: boolean;
  setLogSheetVisible: (value: boolean) => void;

  // ---- 编辑内容（上游 ReadBookSheet.ContentEdit） ----
  contentEditVisible: boolean;
  chapterTitle: string;
  content: string;
  adaptSpecialStyle: boolean;
  localReaderPages: LocalReaderPage[];
  currentPageIndex: number;
  setPendingBookmarkTargetPosition: (value: number) => void;
  onSaveChapterContent: (chapterIndex: number, title: string, body: string) => void;
  setContentEditVisible: (value: boolean) => void;

  // ---- 正文处理（上游 ReadBookSheet.TextProcessing） ----
  textProcessingVisible: boolean;
  replaceEnabled: boolean;
  replaceUsesDefault: boolean;
  replaceRules: ReplaceRule[];
  contentProcesses: BookContentProcess[];
  effectiveReplaceRuleIds: number[];
  onReplaceEnabledChange: (enabled: boolean) => void;
  onReplaceResetToDefault: () => void;
  onRuleEnabledChange: (id: number, enabled: boolean) => void;
  onRuleMove: (draggedId: number, anchorId: number, afterAnchor: boolean) => void;
  onContentProcessToggle: (id: string, enabled: boolean) => void;
  onContentProcessDelete: (id: string) => void;
  onOpenReplaceRules: () => void;
  setTextProcessingVisible: (value: boolean) => void;

  // ---- AI 净化 / 改写 / 改写要求配置（F-57） ----
  chapterSummaryVisible: boolean;
  chapterSummaryState: ChapterSummaryUiState;
  aiTextCleanVisible: boolean;
  aiTextCleanState: AiTextCleanUiState;
  aiTextRewriteVisible: boolean;
  aiTextRewriteState: AiTextRewriteUiState;
  aiRewritePresetConfigVisible: boolean;
  aiRewritePresetConfigState: AiRewritePresetConfigUiState;
  setAiTextRewriteState: (value: AiTextRewriteUiState) => void;

  // ---- 场景配乐 / 配乐总览 ----
  bgmSceneVisible: boolean;
  bgmSceneOrdinal: number;
  bgmSceneTableVisible: boolean;
  aiToast: (message: string) => void;
  setBgmSceneVisible: (value: boolean) => void;
  setBgmSceneTableVisible: (value: boolean) => void;

  // ---- 字典 ----
  dictVisible: boolean;
  dictWord: string;
  /** 容器状态快照（`viewmodel/DictViewModel.ets`）。 */
  dictState: DictUiState;
  /** 弹层把用户动作回传给容器，自身不改状态。 */
  onDictIntent: (intent: DictIntent) => void;
  onOpenWebPage: (url: string) => void;
  setDictVisible: (value: boolean) => void;

  // ---- 更换本章源（上游 `ReadBookSheet.ChangeChapterSource` → `ChangeChapterSourceSheet.kt`）----
  chapterChangeSourceVisible: boolean;
  /** 容器状态快照（`viewmodel/ChangeChapterSourceViewModel.ets`）。 */
  chapterChangeSourceState: ChangeChapterSourceUiState;
  onChapterChangeSourceIntent: (intent: ChangeChapterSourceIntent) => void;
  /** 上游 `bookScoreFlow(item)`；本地评分同步读，这里直接给当前值。 */
  chapterChangeSourceBookScoreOf: (book: SearchBook) => number;
  onChapterChangeSourceBookScoreClick: (book: SearchBook) => void;
  /** 上游 `onEditSource(item.origin)`：按源地址打开书源编辑页。 */
  onChapterChangeSourceEditSource: (sourceUrl: string) => void;
  /**
   * 范围筛选确认。本地 `ScopeSelectSheet` 是 draft 一次性回传，不像上游逐项发 Intent，
   * 所以由宿主直接交给容器 `applyScope` 编码落库并重搜。
   */
  onChapterChangeSourceApplyScope: (groupNames: string[], sourceNames: string[], sourceUrls: string[],
    isSourceScope: boolean) => void;
  setChapterChangeSourceVisible: (value: boolean) => void;

  // ---- 听书音频下载（D-27） ----
  audioDownloadVisible: boolean;
  audioDownloadRows: AudioDownloadRow[];
  audioDownloadProgress: ReadAloudAudioProgress;

  // ---- 字符集 ----
  charsetDialogVisible: boolean;
  charsetInput: string;
  onCharsetChange: (charset: string) => void;
  setCharsetDialogVisible: (value: boolean) => void;

  // ---- 高亮规则 ----
  highlightRuleSheetVisible: boolean;
  readerHighlightRules: ReaderHighlightRule[];
  localSemanticContent: string;
  availableConfigNames: string[];
  currentConfigName: string;
  saveReaderHighlightRules: (rules: ReaderHighlightRule[]) => Promise<ReaderHighlightRule[]>;
  setHighlightRuleSheetVisible: (value: boolean) => void;

  // ---- 图片大图预览 ----
  imagePreviewVisible: boolean;
  imagePreviewUri: string;
  closeReaderImagePreview: () => void;
}


@Builder
export function readerAutoPageSettingsSheet(deps: ReaderSheetLayerViewDeps) {
  // 面板视图搬进 ReaderAutoPageSettingsSheet；计时器与落库仍留在页面。
  ReaderAutoPageSettingsSheet({
    speedSeconds: deps.autoReadSpeedSeconds,
    onSpeedChange: (seconds: number): void => { deps.autoPage.setAutoPageSpeed(seconds); },
    onOpenCatalog: (): void => {
      deps.setAutoPageSettingsVisible(false);
      deps.onOpenCatalog();
    },
    onOpenSettings: (): void => {
      deps.setAutoPageSettingsVisible(false);
      deps.onOpenSettings();
    },
    onStop: (): void => {
      deps.setAutoPageActive(false);
      deps.setAutoPageSettingsVisible(false);
      deps.autoPage.stopAutoPageTimer();
    },
    onDismiss: (): void => { deps.setAutoPageSettingsVisible(false); }
  })
}

@Builder
export function readerMoreActionsOverlay(deps: ReaderSheetLayerViewDeps) {
  ReaderMoreActionsSheet({
    book: deps.book,
    displayChapterTitle: deps.displayChapterTitle,
    showMenuIcon: deps.showMenuIcon,
    moreActionPages: deps.moreActions.getMoreActionPages(),
    moreActionMenuId: deps.moreActionMenuId,
    moreActionPage: deps.moreActionPage,
    chapterIndex: deps.getChapterIndex(),
    chapterCount: deps.getChapterCount(),
    menuForeground: deps.menuStyle.readerMenuForeground(),
    menuAccent: deps.menuStyle.readerMenuAccentTint(),
    menuSelectedFill: deps.menuStyle.readerMenuSelectedFill(),
    menuDivider: deps.menuStyle.readerMenuForegroundAlpha('26'),
    onMoreActionMenuIdChange: (id: string): void => { deps.setMoreActionMenuId(id); },
    onMoreActionPageChange: (page: number): void => {
      deps.setMoreActionPage(page);
      // 翻页时清掉三角展开态：展开的那一格已经不在视野里。
      deps.setMoreActionMenuId('');
    },
    onSelectAction: (action: ReaderMoreAction): void => deps.moreActions.selectMoreAction(action),
    onDismiss: (): void => {
      deps.setOverflowVisible(false);
      deps.setImageStyleMenuVisible(false);
    },
    onOpenChangeSource: (): void => deps.onOpenChangeSource(),
    onOpenChapterChangeSource: (): void => deps.onOpenChapterChangeSource(),
    onRefreshCurrentChapter: (): void => deps.onRefreshCurrentChapter(),
    onRefreshAfterChapter: (): void => deps.onRefreshAfterChapter(),
    onRunSourceCustomButton: (longPress: boolean): void => deps.onRunSourceCustomButton(longPress)
  })
}

// 图片样式菜单（批12 从本文件抽出，见 components/ReaderImageStyleMenu.ets）。
@Builder
export function readerImageStyleMenuSheet(deps: ReaderSheetLayerViewDeps) {
  ReaderImageStyleMenu({
    activeImageStyle: deps.activeImageStyle,
    onChoose: (style: string): void => deps.chooseImageStyle(style),
    onDismiss: (): void => { deps.setImageStyleMenuVisible(false); }
  })
}

// 翻页动画菜单（批12 从本文件抽出，见 components/ReaderPageAnimMenu.ets）。
@Builder
export function readerPageAnimMenuSheet(deps: ReaderSheetLayerViewDeps) {
  ReaderPageAnimMenu({
    selectedIndex: deps.selectedPageAnimIndex(),
    onChoose: (anim: number): void => deps.choosePageAnim(anim),
    onDismiss: (): void => { deps.setPageAnimMenuVisible(false); }
  })
}

@Builder
export function readerSimulatedReadingSheet(deps: ReaderSheetLayerViewDeps) {
  // 面板视图与草稿态都在 ReaderSimulatedReadingSheet 内，页面只负责显隐与落库。
  ReaderSimulatedReadingSheet({
    initialEnabled: deps.simReadEnabled,
    initialStartDate: deps.simReadStartDate,
    initialDailyChapters: deps.simReadDailyInput,
    initialStartChapter: deps.simReadStartChapterInput,
    onConfirm: (enabled: boolean, startDate: string, startChapter: number, dailyChapters: number) => {
      deps.onSimulatedReadingChange(enabled, startDate, startChapter, dailyChapters);
      deps.setOverflowVisible(false);
    },
    onInvalidDate: (message: string) => deps.onUnavailableAction(message),
    onDismiss: () => { deps.setSimulatedReadingVisible(false); }
  })
}

@Builder
export function readerMoreActionConfigSheet(deps: ReaderSheetLayerViewDeps) {
  moreActionConfigurationSheet({ deps: deps.moreActionDeps, draftMoreActions: deps.draftMoreActions })
}

@Builder
export function readerMoreActionShellSheet(deps: ReaderSheetLayerViewDeps) {
  moreActionUnavailableSheet(deps.moreActionDeps)
}

@Builder
export function readerLogSheet(deps: ReaderSheetLayerViewDeps) {
  // 日志面板走公共组件（上游 ui/widget/components/log/AppLogSheet.kt，书架管理页同一个）。
  AppLogSheet({
    show: deps.logSheetVisible,
    onDismissRequest: () => { deps.setLogSheetVisible(false); }
  })
}

@Builder
export function readerContentEditSheet(deps: ReaderSheetLayerViewDeps) {
  // 弹层视图与编辑态在 ReaderContentEditSheet 内，页面只负责显隐与落库。
  ReaderContentEditSheet({
    initialTitle: deps.chapterTitle,
    initialContent: deps.content,
    adaptSpecialStyle: deps.adaptSpecialStyle,
    onSave: (title: string, body: string) => {
      const currentPage = deps.localReaderPages[deps.currentPageIndex];
      deps.setPendingBookmarkTargetPosition(currentPage?.startPosition ?? 0);
      deps.onSaveChapterContent(deps.getChapterIndex(), title, body);
      deps.setContentEditVisible(false);
    },
    onDismiss: () => { deps.setContentEditVisible(false); }
  })
}

@Builder
export function readerTextProcessingSheet(deps: ReaderSheetLayerViewDeps) {
  ReaderTextProcessingSheet({
    book: deps.book,
    chapterTitle: deps.displayChapterTitle,
    replaceEnabled: deps.replaceEnabled,
    replaceUsesDefault: deps.replaceUsesDefault,
    rules: deps.replaceRules,
    contentProcesses: deps.contentProcesses,
    effectiveRuleIds: deps.effectiveReplaceRuleIds,
    onReplaceEnabledChange: (enabled: boolean) => deps.onReplaceEnabledChange(enabled),
    onReplaceResetToDefault: () => deps.onReplaceResetToDefault(),
    onRuleEnabledChange: (id: number, enabled: boolean) => deps.onRuleEnabledChange(id, enabled),
    onRuleMove: (draggedId: number, anchorId: number, afterAnchor: boolean) => deps.onRuleMove(draggedId, anchorId, afterAnchor),
    onContentProcessToggle: (id: string, enabled: boolean) => deps.onContentProcessToggle(id, enabled),
    onContentProcessDelete: (id: string) => deps.onContentProcessDelete(id),
    onClose: () => deps.setTextProcessingVisible(false),
    onOpenReplaceRules: () => deps.onOpenReplaceRules(),
    onUnavailableAction: (message: string) => deps.onUnavailableAction(message)
  })
}

// 章节梗概面板（上游 `ChapterSummarySheet`）。
@Builder
export function readerChapterSummarySheet(deps: ReaderSheetLayerViewDeps) {
  ChapterSummarySheet({
    state: deps.chapterSummaryState,
    onDismiss: () => deps.aiText.closeChapterSummary(),
    onRetry: () => deps.aiText.retryChapterSummary(),
    onReasoningLevelChange: (level: string) => deps.aiText.setChapterSummaryReasoningLevel(level)
  })
}

// F-57：划词净化面板（上游 `AiTextCleanSheet`）。
@Builder
export function readerAiTextCleanSheet(deps: ReaderSheetLayerViewDeps) {
  AiTextCleanSheet({
    state: deps.aiTextCleanState,
    onDismiss: () => deps.aiText.closeAiTextClean(),
    onRetry: () => deps.aiText.runAiTextClean(),
    onConfirm: () => deps.aiText.confirmAiTextClean(),
    onReasoningLevelChange: (level: string) => deps.aiText.setAiTextCleanReasoningLevel(level)
  })
}

// F-57：划词改写面板（上游 `AiTextRewriteSheet`）。
@Builder
export function readerAiTextRewriteSheet(deps: ReaderSheetLayerViewDeps) {
  AiTextRewriteSheet({
    state: deps.aiTextRewriteState,
    onDismiss: () => deps.aiText.closeAiTextRewrite(),
    onGenerate: () => deps.aiText.generateSelectedAiTextRewrite(),
    onConfirm: () => deps.aiText.confirmAiTextRewrite(),
    onRetry: () => deps.aiText.retryAiTextRewrite(),
    onReasoningLevelChange: (level: string) => deps.aiText.setAiTextRewriteReasoningLevel(level),
    onSelectPreset: (presetId: string) => {
      const next = deps.aiText.copyAiTextRewriteState(deps.aiTextRewriteState);
      next.selectedPresetId = presetId;
      deps.setAiTextRewriteState(next);
    },
    onTemporaryInstructionChange: (instruction: string) => {
      const next = deps.aiText.copyAiTextRewriteState(deps.aiTextRewriteState);
      next.temporaryInstruction = instruction;
      deps.setAiTextRewriteState(next);
    },
    onSelectHistory: (artifactId: string) => {
      const history = deps.aiTextRewriteState.history;
      for (let index = 0; index < history.length; index++) {
        if (history[index].artifactId === artifactId) {
          const next = deps.aiText.copyAiTextRewriteState(deps.aiTextRewriteState);
          next.rewrittenText = history[index].text;
          deps.setAiTextRewriteState(next);
          break;
        }
      }
    },
    onOpenPresetConfig: () => deps.aiText.openAiRewritePresetConfig()
  })
}

// F-57：改写要求配置面板（上游 `AiRewritePresetConfigSheet`）。
@Builder
export function readerAiRewritePresetConfigSheet(deps: ReaderSheetLayerViewDeps) {
  AiRewritePresetConfigSheet({
    state: deps.aiRewritePresetConfigState,
    onDismiss: () => deps.aiText.closeAiRewritePresetConfig(),
    onStartAdd: () => deps.aiText.startAddAiRewritePreset(),
    onStartEdit: (preset: AiRewritePresetUi) => deps.aiText.startEditAiRewritePreset(preset),
    onNameChange: (name: string) => deps.aiText.setAiRewritePresetName(name),
    onInstructionChange: (instruction: string) => deps.aiText.setAiRewritePresetInstruction(instruction),
    onSavePreset: () => deps.aiText.saveAiRewritePreset(),
    onCancelEdit: () => deps.aiText.cancelAiRewritePresetEdit(),
    onRequestDelete: (preset: AiRewritePresetUi) => deps.aiText.requestDeleteAiRewritePreset(preset),
    onConfirmDelete: () => deps.aiText.deleteAiRewritePreset(),
    onDismissDelete: () => deps.aiText.dismissDeleteAiRewritePreset()
  })
}

// F-57：场景配乐（上游 `BgmSceneSheet`，主窗口内居中卡片）。
@Builder
export function readerBgmSceneSheet(deps: ReaderSheetLayerViewDeps) {
  BgmSceneSheet({
    show: deps.bgmSceneVisible,
    bookUrl: deps.book.id,
    chapterIndex: deps.getChapterIndex(),
    paragraphIndex: deps.bgmSceneOrdinal,
    onDismiss: () => { deps.setBgmSceneVisible(false); },
    onOpenTable: () => {
      deps.setBgmSceneVisible(false);
      deps.setBgmSceneTableVisible(true);
    },
    onClear: (ordinal: number) => { deps.bgmScene.deleteBgmScene(ordinal); },
    onSave: (ordinal: number, poolName: string, trackName: string, volume: number) => {
      deps.bgmScene.saveBgmScene(ordinal, poolName, trackName, volume);
    },
    onPlayFailedNotice: () => { deps.aiToast(Strings.get('cast_bgm_play_failed')); }
  })
}

// F-57：本章背景音乐总览（上游 `BgmSceneTableSheet`）。
@Builder
export function readerBgmSceneTableSheet(deps: ReaderSheetLayerViewDeps) {
  BgmSceneTableSheet({
    show: deps.bgmSceneTableVisible,
    book: deps.book,
    chapterIndex: deps.getChapterIndex(),
    chapterTitle: deps.chapterTitle,
    onDismiss: () => { deps.setBgmSceneTableVisible(false); },
    onUpdate: (ordinal: number, poolName: string, trackName: string, volume: number) => {
      deps.bgmScene.saveBgmScene(ordinal, poolName, trackName, volume);
    },
    onDelete: (ordinal: number) => { deps.bgmScene.deleteBgmScene(ordinal); }
  })
}

// F-57：字典查词（上游 `DictSheet`）。状态与动作都经容器（`viewmodel/DictViewModel.ets`）。
@Builder
export function readerDictSheet(deps: ReaderSheetLayerViewDeps) {
  DictSheet({
    show: deps.dictVisible,
    word: deps.dictWord,
    state: deps.dictState,
    onDismiss: () => { deps.setDictVisible(false); },
    onIntent: (intent: DictIntent) => { deps.onDictIntent(intent); }
  })
}

// 批10：更换本章源（上游 `ReadBookSheet.ChangeChapterSource` → `ui/book/read/sheet/ChangeChapterSourceSheet.kt`）。
// 状态与动作都经容器（`viewmodel/ChangeChapterSourceViewModel.ets`），面板只画 + 发 Intent。
@Builder
export function readerChapterChangeSourceSheet(deps: ReaderSheetLayerViewDeps) {
  ChangeChapterSourceSheet({
    state: deps.chapterChangeSourceState,
    onIntent: (intent: ChangeChapterSourceIntent): void => { deps.onChapterChangeSourceIntent(intent); },
    onDismiss: (): void => { deps.setChapterChangeSourceVisible(false); },
    bookScoreOf: (book: SearchBook): number => deps.chapterChangeSourceBookScoreOf(book),
    onBookScoreClick: (book: SearchBook): void => { deps.onChapterChangeSourceBookScoreClick(book); },
    onEditSource: (sourceUrl: string): void => { deps.onChapterChangeSourceEditSource(sourceUrl); },
    onApplyScopeConfirm: (groupNames: string[], sourceNames: string[], sourceUrls: string[],
      isSourceScope: boolean): void => {
      deps.onChapterChangeSourceApplyScope(groupNames, sourceNames, sourceUrls, isSourceScope);
    }
  })
}

// D-27：听书音频下载（上游 `ReadBookSheet.AudioDownload`）。
@Builder
export function readerAudioDownloadSheet(deps: ReaderSheetLayerViewDeps) {
  ReaderAudioDownloadSheet({
    show: deps.audioDownloadVisible,
    bookUrl: deps.audioDownload.audioDownloadBookUrl(),
    chapterCount: deps.getChapterCount(),
    currentChapterIndex: deps.getChapterIndex(),
    currentChapterTitle: deps.chapterTitle,
    rows: deps.audioDownloadRows,
    progress: deps.audioDownloadProgress,
    onDismiss: () => { deps.audioDownload.closeAudioDownload(); },
    onStart: (start: number, end: number) => { deps.audioDownload.startAudioDownload(start, end); },
    onCancel: () => { deps.audioDownload.cancelAudioDownload(); },
    onDelete: (chapterIndex: number) => { deps.audioDownload.deleteAudioDownloadChapter(chapterIndex); }
  })
}

// 设置字符集对话框（批12 从本文件抽出，见 components/ReaderCharsetDialog.ets）。
@Builder
export function readerCharsetDialogSheet(deps: ReaderSheetLayerViewDeps) {
  ReaderCharsetDialog({
    initialCharset: deps.charsetInput,
    onConfirm: (charset: string): void => {
      deps.setCharsetDialogVisible(false);
      deps.onCharsetChange(charset);
    },
    onDismiss: (): void => { deps.setCharsetDialogVisible(false); }
  })
}

@Builder
export function readerHighlightRuleSheetView(deps: ReaderSheetLayerViewDeps) {
  ReaderHighlightRuleSheet({
    rules: deps.readerHighlightRules,
    chapterLength: deps.localSemanticContent.length,
    configNames: deps.availableConfigNames,
    currentConfigName: deps.currentConfigName,
    onDismiss: () => deps.setHighlightRuleSheetVisible(false),
    onSave: (rules: ReaderHighlightRule[]): Promise<ReaderHighlightRule[]> => deps.saveReaderHighlightRules(rules)
  })
}

// 图片大图预览（批12 从本文件抽出，见 components/ReaderImagePreview.ets）。
@Builder
export function readerImagePreviewView(deps: ReaderSheetLayerViewDeps) {
  ReaderImagePreview({
    visible: deps.imagePreviewVisible,
    uri: deps.imagePreviewUri,
    onNotice: (message: string): void => deps.onUnavailableAction(message),
    onClose: (): void => deps.closeReaderImagePreview()
  })
}
