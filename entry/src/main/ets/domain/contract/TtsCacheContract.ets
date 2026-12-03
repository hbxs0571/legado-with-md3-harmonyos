/**
 * TTS 缓存管理页契约（状态 / Intent / Effect）。
 *
 * 逐项对齐上游 `ui/book/readaloud/cache/TtsCacheContract.kt`（63 行，全文）。
 * 两个页签：音频文件（Files）与合成日志（Logs）。
 */

/** 上游 `:7 TtsCacheTab`。 */
export enum TtsCacheTab {
  FILES = 0,
  LOGS = 1
}

/**
 * 上游 `:9-20 TtsCacheUiState`（9 字段）。
 *
 * `loading` 默认 true —— 进页先显示加载态，不显示空列表。
 * `detailTitle` / `detailContent` / `showDetail` 是底部详情弹层的三个字段，
 * 两个页签共用（文件详情与日志详情都写这三项）。
 */
export interface TtsCacheUiState {
  loading: boolean;
  files: TtsCacheFileUi[];
  totalSizeBytes: number;
  logs: TtsLogEntryUi[];
  selectedTab: TtsCacheTab;
  activeDialog: TtsCacheDialog | undefined;
  detailTitle: string;
  detailContent: string;
  showDetail: boolean;
}

/** 上游 `TtsCacheUiState()` 的默认值。 */
export function emptyTtsCacheUiState(): TtsCacheUiState {
  return {
    loading: true,
    files: [],
    totalSizeBytes: 0,
    logs: [],
    selectedTab: TtsCacheTab.FILES,
    activeDialog: undefined,
    detailTitle: '',
    detailContent: '',
    showDetail: false
  };
}

/**
 * 上游 `:22-28 TtsCacheFileUi`（4 字段）：一个缓存音频文件。
 *
 * `text` 是该文件对应的原文片段（用于在列表里预览「这段合成的是哪段话」）。
 */
export interface TtsCacheFileUi {
  name: string;
  text: string;
  sizeBytes: number;
  lastModified: number;
}

/** 上游 `:30-36 TtsLogEntryUi`（4 字段）：一条合成日志。 */
export interface TtsLogEntryUi {
  timestamp: number;
  message: string;
  hasError: boolean;
  fullContent: string;
}

/** 上游 `:38-55 TtsCacheIntent` 9 类的判别值。 */
export type TtsCacheIntentKind =
  | 'LoadCache' | 'LoadLogs' | 'SelectTab' | 'DeleteFile' | 'ClearAll'
  | 'ShowClearAllDialog' | 'DismissDialog' | 'ShowFileDetail' | 'ShowLogDetail'
  | 'DismissDetail';

/**
 * 上游 `TtsCacheIntent`。
 *
 * 参数承载：
 * - `SelectTab(tab)` → `tab`；
 * - `DeleteFile(name)` → `textValue`；
 * - `ShowFileDetail(name, text, sizeBytes, lastModified)` → `textValue` + `secondText`
 *   + `numberValue` + `timestamp`；
 * - `ShowLogDetail(timestamp, fullContent)` → `timestamp` + `secondText`。
 */
export interface TtsCacheIntent {
  kind: TtsCacheIntentKind;
  textValue: string;
  secondText: string;
  numberValue: number;
  timestamp: number;
  tab: TtsCacheTab;
}

/** 上游 `LoadCache`。 */
export function ttsCacheIntentLoadCache(): TtsCacheIntent {
  return {
    kind: 'LoadCache', textValue: '', secondText: '', numberValue: 0, timestamp: 0,
    tab: TtsCacheTab.FILES
  };
}

/** 上游 `LoadLogs`。 */
export function ttsCacheIntentLoadLogs(): TtsCacheIntent {
  return {
    kind: 'LoadLogs', textValue: '', secondText: '', numberValue: 0, timestamp: 0,
    tab: TtsCacheTab.FILES
  };
}

/** 上游 `SelectTab(tab)`。 */
export function ttsCacheIntentSelectTab(tab: TtsCacheTab): TtsCacheIntent {
  return {
    kind: 'SelectTab', textValue: '', secondText: '', numberValue: 0, timestamp: 0, tab: tab
  };
}

/** 上游 `DeleteFile(name)`。 */
export function ttsCacheIntentDeleteFile(name: string): TtsCacheIntent {
  return {
    kind: 'DeleteFile', textValue: name, secondText: '', numberValue: 0, timestamp: 0,
    tab: TtsCacheTab.FILES
  };
}

/** 上游 `ClearAll`。 */
export function ttsCacheIntentClearAll(): TtsCacheIntent {
  return {
    kind: 'ClearAll', textValue: '', secondText: '', numberValue: 0, timestamp: 0,
    tab: TtsCacheTab.FILES
  };
}

/** 上游 `ShowClearAllDialog`。 */
export function ttsCacheIntentShowClearAllDialog(): TtsCacheIntent {
  return {
    kind: 'ShowClearAllDialog', textValue: '', secondText: '', numberValue: 0, timestamp: 0,
    tab: TtsCacheTab.FILES
  };
}

/** 上游 `DismissDialog`。 */
export function ttsCacheIntentDismissDialog(): TtsCacheIntent {
  return {
    kind: 'DismissDialog', textValue: '', secondText: '', numberValue: 0, timestamp: 0,
    tab: TtsCacheTab.FILES
  };
}

/** 上游 `ShowFileDetail(name, text, sizeBytes, lastModified)`。 */
export function ttsCacheIntentShowFileDetail(name: string, text: string, sizeBytes: number,
  lastModified: number): TtsCacheIntent {
  return {
    kind: 'ShowFileDetail', textValue: name, secondText: text, numberValue: sizeBytes,
    timestamp: lastModified, tab: TtsCacheTab.FILES
  };
}

/** 上游 `ShowLogDetail(timestamp, fullContent)`。 */
export function ttsCacheIntentShowLogDetail(timestamp: number, fullContent: string): TtsCacheIntent {
  return {
    kind: 'ShowLogDetail', textValue: '', secondText: fullContent, numberValue: 0,
    timestamp: timestamp, tab: TtsCacheTab.FILES
  };
}

/** 上游 `DismissDetail`。 */
export function ttsCacheIntentDismissDetail(): TtsCacheIntent {
  return {
    kind: 'DismissDetail', textValue: '', secondText: '', numberValue: 0, timestamp: 0,
    tab: TtsCacheTab.FILES
  };
}

/** 上游 `:57-59 TtsCacheEffect`：只有 `ShowToast`。 */
export interface TtsCacheEffect {
  kind: string;
  message: string;
}

/** 上游 `ShowToast(message)`。 */
export function ttsCacheEffectShowToast(message: string): TtsCacheEffect {
  return { kind: 'ShowToast', message: message };
}

/** 上游 `:61-63 TtsCacheDialog`：只有 `ClearAll`。 */
export interface TtsCacheDialog {
  kind: string;
}

/** 上游 `ClearAll`。 */
export function ttsCacheDialogClearAll(): TtsCacheDialog {
  return { kind: 'ClearAll' };
}
