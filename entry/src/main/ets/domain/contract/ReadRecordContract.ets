/**
 * 阅读记录页契约（状态 / Intent / Effect）。
 *
 * 逐项对齐上游 `ui/book/readRecord/ReadRecordViewModel.kt`（385 行，全文）：
 * - `ReadRecordUiState` 13 字段（上游 :41-55），逐字段一一对应；
 * - `enum DisplayMode`（上游 :57-61）；
 * - `ReadRecordIntent` 14 支（上游 :366-381）；
 * - `ReadRecordEffect` 唯一 `ShowMessage(@StringRes messageRes)`（上游 :383-385）。
 *
 * ## 本地适配
 * 1. **ImmutableMap/ImmutableList → Map/数组 + 整体替换**。本地不引
 *    `kotlinx.collections.immutable`，靠「状态对象整体替换、容器不就地改」保证等价语义。
 * 2. **`LocalDate` → `yyyy-MM-dd` 字符串**（与 `ReadRecordOverviewContract.ets` 同口径）。
 * 3. **sealed → `kind` 判别**。ArkTS 无密封类，Intent 用单接口 + 判别字段 + 扁平槽位表达
 *    （与 `AllBookmarkContract.ets` / `ReplaceRuleContract.ets` 同范式）。
 * 4. **Effect 携带已格式化文案**：上游 `ShowMessage(@StringRes Int)`，本地 VM 里
 *    `Strings.get('operation_failed')` 取出中文串放进 `message`，页面直接显示。
 * 5. **额外 `records` 字段**（本地视图适配）：上游三视图直接读 `ReadRecordDetail` /
 *    `ReadRecordSession` 两张表，本地页面读的是 `toTimelineRecords()` 投影出的扁平
 *    `ReadTimeRecord[]`。这是数据层形态差异（架构差异导致的必要新增），由 VM 在
 *    `loadAll` 里生成并随状态推送，页面因此不必再碰仓储。
 */

import { ReadRecordDetail, ReadRecordSession, ReadRecordSummary, ReadTimeRecord } from '../../model/ReadRecord';

/** 上游 `DisplayMode`（ReadRecordViewModel.kt:57-61）。 */
export enum ReadRecordDisplayMode {
  AGGREGATE = 0,
  TIMELINE = 1,
  LATEST = 2
}

/** 上游 `ReadRecordUiState`（ReadRecordViewModel.kt:41-55），13 字段。 */
export interface ReadRecordUiState {
  isLoading: boolean;
  totalReadTime: number;
  /** 上游 `groupedRecords: ImmutableMap<String, ImmutableList<ReadRecordDetail>>`，键是 `yyyy-MM-dd`。 */
  groupedRecords: Map<string, ReadRecordDetail[]>;
  /** 上游 `timelineRecords: ImmutableMap<String, ImmutableList<ReadRecordSession>>`。 */
  timelineRecords: Map<string, ReadRecordSession[]>;
  /** 上游 `latestRecords: ImmutableList<ReadRecord>`。 */
  latestRecords: ReadRecordSummary[];
  /** 本地视图适配：`toTimelineRecords(sessions)` 的扁平投影，三视图直接消费。 */
  records: ReadTimeRecord[];
  /**
   * 本地视图适配：原始全量明细表 / 汇总表。
   *
   * 上游 Screen 直接读 `groupedRecords`/`latestRecords`；本地大型直连页的合成
   * 视图计算（按月分组、热力图、合并候选）消费原始数组，故随 state 一起推送，
   * 页面因此不必再直连仓储。
   */
  details: ReadRecordDetail[];
  summaries: ReadRecordSummary[];
  /** 上游 `selectedDate: LocalDate?`，本地 `yyyy-MM-dd`，未选为 ''。 */
  selectedDate: string;
  searchKey: string;
  /** 上游 `dailyReadCounts: ImmutableMap<LocalDate, Int>`，热力图按日次数。 */
  dailyReadCounts: Map<string, number>;
  /** 上游 `dailyReadTimes: ImmutableMap<LocalDate, Long>`，热力图按日时长。 */
  dailyReadTimes: Map<string, number>;
  displayMode: ReadRecordDisplayMode;
  readRecordEnabled: boolean;
  skipDeleteConfirm: boolean;
  /** 上游 `repairReport: ReadRecordRepairReport?`，本地未有时给空串。 */
  repairReport: string;
}

/** 上游 `ReadRecordUiState()` 默认值（ReadRecordViewModel.kt:169）。 */
export function emptyReadRecordUiState(): ReadRecordUiState {
  return {
    isLoading: true,
    totalReadTime: 0,
    groupedRecords: new Map<string, ReadRecordDetail[]>(),
    timelineRecords: new Map<string, ReadRecordSession[]>(),
    latestRecords: [],
    records: [],
    details: [],
    summaries: [],
    selectedDate: '',
    searchKey: '',
    dailyReadCounts: new Map<string, number>(),
    dailyReadTimes: new Map<string, number>(),
    displayMode: ReadRecordDisplayMode.AGGREGATE,
    readRecordEnabled: true,
    skipDeleteConfirm: false,
    repairReport: ''
  };
}

/** 上游 `ReadRecordIntent`（ReadRecordViewModel.kt:366-381）14 支的判别值。 */
export type ReadRecordIntentKind =
  'Search' | 'SetDisplayMode' | 'SelectDate' | 'DeleteDetail' | 'DeleteSession' |
  'DeleteRecord' | 'ClearRecords' | 'SetEnabled' | 'SetSkipDeleteConfirm' |
  'RestoreDeleteConfirmation' | 'MergeRecords' | 'ScanRepair' | 'RepairDatabase' |
  'DismissRepairReport';

/**
 * 单一 intent 结构 + `kind` 判别（同 `AllBookmarkIntent` 范式）。
 *
 * 槽位分工：
 * - `textValue` —— Search 的查询词 / SelectDate 的日期
 * - `boolValue` —— SetEnabled / SetSkipDeleteConfirm 的开关
 * - `modeValue` —— SetDisplayMode 的档位
 * - `detailValue` / `sessionValue` / `recordValue` —— 三条删除支的目标
 * - `mergeSources` —— MergeRecords 的来源记录列表
 */
export interface ReadRecordIntent {
  kind: ReadRecordIntentKind;
  textValue: string;
  boolValue: boolean;
  modeValue: ReadRecordDisplayMode;
  detailValue: ReadRecordDetail | undefined;
  sessionValue: ReadRecordSession | undefined;
  recordValue: ReadRecordSummary | undefined;
  mergeSources: ReadRecordSummary[];
}

function readRecordIntent(kind: ReadRecordIntentKind): ReadRecordIntent {
  return {
    kind: kind,
    textValue: '',
    boolValue: false,
    modeValue: ReadRecordDisplayMode.AGGREGATE,
    detailValue: undefined,
    sessionValue: undefined,
    recordValue: undefined,
    mergeSources: []
  };
}

/** 上游 `ReadRecordIntent.Search(query)`。 */
export function readRecordIntentSearch(query: string): ReadRecordIntent {
  const it = readRecordIntent('Search');
  it.textValue = query;
  return it;
}

/** 上游 `ReadRecordIntent.SetDisplayMode(mode)`。 */
export function readRecordIntentSetDisplayMode(mode: ReadRecordDisplayMode): ReadRecordIntent {
  const it = readRecordIntent('SetDisplayMode');
  it.modeValue = mode;
  return it;
}

/** 上游 `ReadRecordIntent.SelectDate(date)`，本地传 `yyyy-MM-dd`，清空传 ''。 */
export function readRecordIntentSelectDate(date: string): ReadRecordIntent {
  const it = readRecordIntent('SelectDate');
  it.textValue = date;
  return it;
}

/** 上游 `ReadRecordIntent.DeleteDetail(detail)`。 */
export function readRecordIntentDeleteDetail(detail: ReadRecordDetail): ReadRecordIntent {
  const it = readRecordIntent('DeleteDetail');
  it.detailValue = detail;
  return it;
}

/** 上游 `ReadRecordIntent.DeleteSession(session)`。 */
export function readRecordIntentDeleteSession(session: ReadRecordSession): ReadRecordIntent {
  const it = readRecordIntent('DeleteSession');
  it.sessionValue = session;
  return it;
}

/** 上游 `ReadRecordIntent.DeleteRecord(record)`。 */
export function readRecordIntentDeleteRecord(record: ReadRecordSummary): ReadRecordIntent {
  const it = readRecordIntent('DeleteRecord');
  it.recordValue = record;
  return it;
}

/** 上游 `ReadRecordIntent.ClearRecords`。 */
export function readRecordIntentClearRecords(): ReadRecordIntent {
  return readRecordIntent('ClearRecords');
}

/** 上游 `ReadRecordIntent.SetEnabled(enabled)`。 */
export function readRecordIntentSetEnabled(enabled: boolean): ReadRecordIntent {
  const it = readRecordIntent('SetEnabled');
  it.boolValue = enabled;
  return it;
}

/** 上游 `ReadRecordIntent.SetSkipDeleteConfirm(enabled)`。 */
export function readRecordIntentSetSkipDeleteConfirm(enabled: boolean): ReadRecordIntent {
  const it = readRecordIntent('SetSkipDeleteConfirm');
  it.boolValue = enabled;
  return it;
}

/** 上游 `ReadRecordIntent.RestoreDeleteConfirmation`。 */
export function readRecordIntentRestoreDeleteConfirmation(): ReadRecordIntent {
  return readRecordIntent('RestoreDeleteConfirmation');
}

/** 上游 `ReadRecordIntent.MergeRecords(target, sources)`。 */
export function readRecordIntentMergeRecords(target: ReadRecordSummary,
  sources: ReadRecordSummary[]): ReadRecordIntent {
  const it = readRecordIntent('MergeRecords');
  it.recordValue = target;
  it.mergeSources = sources;
  return it;
}

/** 上游 `ReadRecordIntent.ScanRepair`。 */
export function readRecordIntentScanRepair(): ReadRecordIntent {
  return readRecordIntent('ScanRepair');
}

/** 上游 `ReadRecordIntent.RepairDatabase`。 */
export function readRecordIntentRepairDatabase(): ReadRecordIntent {
  return readRecordIntent('RepairDatabase');
}

/** 上游 `ReadRecordIntent.DismissRepairReport`。 */
export function readRecordIntentDismissRepairReport(): ReadRecordIntent {
  return readRecordIntent('DismissRepairReport');
}

/**
 * 上游 `ReadRecordEffect`（唯一 `ShowMessage`）。
 *
 * 上游携带 `@StringRes Int`，本地 `message` 是 VM 里 `Strings.get(...)` 取出的文案。
 */
export interface ReadRecordEffect {
  kind: string;
  message: string;
}

export function readRecordEffectShowMessage(message: string): ReadRecordEffect {
  return { kind: 'ShowMessage', message: message };
}
