/**
 * 首页仪表盘的界面契约。
 *
 * 逐项对齐上游 ui/main/home/HomeContract.kt（115 行）：阅读统计、最近阅读、
 * 书源组切换、仪表盘分区显隐、阅读目标、备份与恢复流程。
 *
 * 注意与 `data/HomepageContract.ets` 区分：那份对应上游 `HomepageContract.kt`（首页书城/推荐），
 * 本文件对应 `HomeContract.kt`（首页仪表盘），两者不是同一页。
 *
 * 两处平台适配：
 * 1. **`ImmutableSet<HomeDashboardSection>` → `HomeDashboardSection[]`**。本地
 *    `data/HomeDashboardSettingsRepository.ets:14` 的 `HomeDashboardSection` 是字符串联合类型
 *    （`'recentBook' | 'totalBooks' | ...`），状态整体替换、不就地改，与 `ListUiState` 的既有约定一致。
 * 2. **`ShowMessage(@StringRes messageRes: Int)` → `messageResKey: string`**。ArkTS 无 Android
 *    资源 id，换资源语义键由界面层映射文案（与 `BackupConfigContract`/`ThemeConfigContract` 同一口径）。
 */

import { Book } from '../../model/Book';
import {
  HomeDashboardSection, HOME_DASHBOARD_SECTIONS, DEFAULT_DAILY_READING_GOAL_MINUTES
} from '../../data/repository/HomeDashboardSettingsRepository';

/** 备份目标。`mode` 与上游 `HomeBackupDestination(val mode: String)` 逐一对应。 */
export enum HomeBackupDestination {
  Local = 0,
  WebDav = 1,
  LocalAndWebDav = 2
}

/** 上游 `HomeBackupDestination.mode` 的三个取值。 */
export function homeBackupDestinationMode(destination: HomeBackupDestination): string {
  if (destination === HomeBackupDestination.WebDav) {
    return 'webdav';
  }
  if (destination === HomeBackupDestination.LocalAndWebDav) {
    return 'both';
  }
  return 'local';
}

/** 上游 `HomeRecentBookUi`：最近在读的一本书。 */
export interface HomeRecentBookUi {
  /** `null` = 记录已失效（书被删了），点进去只清记录（上游 `String?`）。 */
  bookUrl?: string;
  name: string;
  author: string;
  /** `null` = 无来源（上游 `String?`）。 */
  origin?: string;
  coverPath?: string;
  /** `null` = 未读到任何章节（上游 `String?`）。 */
  chapterTitle?: string;
  /** 章节内进度 0..1；`null` = 未知（上游 `Float?`）。 */
  chapterProgress?: number;
}

/** 上游 `HomeBackupUi`：最新一份备份。 */
export interface HomeBackupUi {
  name: string;
  lastModify: number;
}

/** 上游 `HomeDialog` 两分支，用 `kind` 判别。 */
export interface HomeDialog {
  kind: string;
  /** `SetReadingGoal` 的当前分钟数。 */
  currentMinutes: number;
  /** `ConfirmRestore` 的备份名。 */
  backupName: string;
}

export function homeDialogSetReadingGoal(currentMinutes: number): HomeDialog {
  return { kind: 'SetReadingGoal', currentMinutes: currentMinutes, backupName: '' };
}

export function homeDialogConfirmRestore(backupName: string): HomeDialog {
  return { kind: 'ConfirmRestore', currentMinutes: 0, backupName: backupName };
}

/** 上游 `HomeSheet` 三分支，用 `kind` 判别（无附加字段）。 */
export interface HomeSheet {
  kind: string;
}

export function homeSheetDashboardSettings(): HomeSheet {
  return { kind: 'DashboardSettings' };
}

export function homeSheetBackupOptions(): HomeSheet {
  return { kind: 'BackupOptions' };
}

export function homeSheetRestoreOptions(): HomeSheet {
  return { kind: 'RestoreOptions' };
}

/** 上游 `HomeUiState`。 */
export interface HomeUiState {
  totalReadBooks: number;
  totalReadTimeMillis: number;
  todayReadTimeMillis: number;
  dailyGoalMinutes: number;
  /** `null` = 没有最近阅读（上游 `HomeRecentBookUi? = null`）。 */
  recentBook?: HomeRecentBookUi;
  recentBooks: HomeRecentBookUi[];
  /** 当前选中的书源组；`null` = 全部（上游 `String? = null`）。 */
  selectedSourceSetUrl?: string;
  /** 可见的仪表盘分区。 */
  visibleSections: HomeDashboardSection[];
  /** `null` = 还没读到备份信息（上游 `HomeBackupUi? = null`）。 */
  latestBackup?: HomeBackupUi;
  /** 上游默认 `true`：进页面先显示「加载中」，避免闪一下「无备份」。 */
  isBackupLoading: boolean;
  isBackupLoadError: boolean;
  isBackupActionRunning: boolean;
  activeDialog?: HomeDialog;
  activeSheet?: HomeSheet;
}

/** 上游 `HomeUiState()` 的默认值（六个分区全开、目标 30 分钟、备份加载中）。 */
export function emptyHomeUiState(): HomeUiState {
  const sections: HomeDashboardSection[] = [];
  for (const section of HOME_DASHBOARD_SECTIONS) {
    sections.push(section);
  }
  return {
    totalReadBooks: 0,
    totalReadTimeMillis: 0,
    todayReadTimeMillis: 0,
    dailyGoalMinutes: DEFAULT_DAILY_READING_GOAL_MINUTES,
    recentBook: undefined,
    recentBooks: [],
    selectedSourceSetUrl: undefined,
    visibleSections: sections,
    latestBackup: undefined,
    isBackupLoading: true,
    isBackupLoadError: false,
    isBackupActionRunning: false,
    activeDialog: undefined,
    activeSheet: undefined
  };
}

/** 上游 `HomeIntent` 的用户动作。 */
export interface HomeIntent {
  kind: string;
  /** 第一个字符串槽：`RecentHistoryBookClick` 的 bookUrl / `SelectSourceSet` 的 sourceUrl。 */
  textValue: string;
  /** 第二个字符串槽：`RestoreLocalFileSelected` 的路径 / `BackupDirectorySelected` 的路径。 */
  secondText: string;
  /** 数值槽：`UpdateReadingGoal` 的分钟数。 */
  numberValue: number;
  /** 布尔槽：`SetSectionVisible` 的可见性。 */
  boolValue: boolean;
  /** `SetSectionVisible` 的分区。 */
  section?: HomeDashboardSection;
  /** `BackupDestinationSelected` / `BackupDirectorySelected` 的目标。 */
  destination: HomeBackupDestination;
}

function intent(kind: string): HomeIntent {
  return {
    kind: kind, textValue: '', secondText: '', numberValue: 0, boolValue: false,
    section: undefined, destination: HomeBackupDestination.Local
  };
}

export function homeIntentRecentBookClick(): HomeIntent {
  return intent('RecentBookClick');
}

export function homeIntentRecentHistoryBookClick(bookUrl: string): HomeIntent {
  const it = intent('RecentHistoryBookClick');
  it.textValue = bookUrl;
  return it;
}

export function homeIntentSelectSourceSet(sourceUrl: string): HomeIntent {
  const it = intent('SelectSourceSet');
  it.textValue = sourceUrl;
  return it;
}

export function homeIntentDashboardSettingsClick(): HomeIntent {
  return intent('DashboardSettingsClick');
}

export function homeIntentSetSectionVisible(section: HomeDashboardSection, visible: boolean): HomeIntent {
  const it = intent('SetSectionVisible');
  it.section = section;
  it.boolValue = visible;
  return it;
}

export function homeIntentReadingGoalClick(): HomeIntent {
  return intent('ReadingGoalClick');
}

export function homeIntentUpdateReadingGoal(minutes: number): HomeIntent {
  const it = intent('UpdateReadingGoal');
  it.numberValue = minutes;
  return it;
}

export function homeIntentBackupClick(): HomeIntent {
  return intent('BackupClick');
}

export function homeIntentBackupDestinationSelected(destination: HomeBackupDestination): HomeIntent {
  const it = intent('BackupDestinationSelected');
  it.destination = destination;
  return it;
}

export function homeIntentBackupDirectorySelected(destination: HomeBackupDestination,
  path: string): HomeIntent {
  const it = intent('BackupDirectorySelected');
  it.destination = destination;
  it.secondText = path;
  return it;
}

export function homeIntentRestoreClick(): HomeIntent {
  return intent('RestoreClick');
}

export function homeIntentRestoreFromLocal(): HomeIntent {
  return intent('RestoreFromLocal');
}

export function homeIntentRestoreFromNetwork(): HomeIntent {
  return intent('RestoreFromNetwork');
}

export function homeIntentRestoreLocalFileSelected(path: string): HomeIntent {
  const it = intent('RestoreLocalFileSelected');
  it.secondText = path;
  return it;
}

export function homeIntentConfirmRestore(): HomeIntent {
  return intent('ConfirmRestore');
}

export function homeIntentBackupSettingsClick(): HomeIntent {
  return intent('BackupSettingsClick');
}

export function homeIntentRetryBackupInfo(): HomeIntent {
  return intent('RetryBackupInfo');
}

export function homeIntentDismissDialog(): HomeIntent {
  return intent('DismissDialog');
}

export function homeIntentDismissSheet(): HomeIntent {
  return intent('DismissSheet');
}

/** 上游 `HomeEffect` 的一次性副作用。 */
export interface HomeEffect {
  kind: string;
  /** `OpenBook` 的目标书。 */
  book?: Book;
  /** `SelectBackupDirectory` / `RequestBackupStoragePermission` 的目标。 */
  destination: HomeBackupDestination;
  /** `RequestBackupStoragePermission` 的路径。 */
  path: string;
  /** `ShowMessage` 的资源语义键。 */
  messageResKey: string;
  /** `ShowMessage` 的补充详情；`null` = 无（上游 `String? = null`）。 */
  detail?: string;
}

export function homeEffectOpenBook(book: Book): HomeEffect {
  return {
    kind: 'OpenBook', book: book, destination: HomeBackupDestination.Local, path: '',
    messageResKey: ''
  };
}

export function homeEffectOpenBackupSettings(): HomeEffect {
  return {
    kind: 'OpenBackupSettings', book: undefined, destination: HomeBackupDestination.Local, path: '',
    messageResKey: ''
  };
}

export function homeEffectSelectBackupDirectory(destination: HomeBackupDestination): HomeEffect {
  return {
    kind: 'SelectBackupDirectory', book: undefined, destination: destination, path: '',
    messageResKey: ''
  };
}

export function homeEffectRequestBackupStoragePermission(destination: HomeBackupDestination,
  path: string): HomeEffect {
  return {
    kind: 'RequestBackupStoragePermission', book: undefined, destination: destination, path: path,
    messageResKey: ''
  };
}

export function homeEffectSelectRestoreFile(): HomeEffect {
  return {
    kind: 'SelectRestoreFile', book: undefined, destination: HomeBackupDestination.Local, path: '',
    messageResKey: ''
  };
}

export function homeEffectShowMessage(messageResKey: string,
  detail: string | undefined = undefined): HomeEffect {
  return {
    kind: 'ShowMessage', book: undefined, destination: HomeBackupDestination.Local, path: '',
    messageResKey: messageResKey, detail: detail
  };
}
