/**
 * 阅读记录页状态容器。
 *
 * 逐项对齐上游 `ui/book/readRecord/ReadRecordViewModel.kt`（385 行，全文）：
 *   - 上游 `uiState` 由 combine(loadedDataFlow, _selectedDate, _searchKey, _displayMode,
 *     readRecordEnabled) → dailyCounts/dailyTimes/filteredDetails/timelineMap
 *     → combine(skipDeleteConfirm) → combine(_repairReport) 算出；本地没有 Flow，改为
 *     「读四张表 → 内存里跑同一套投影」，动作后 refresh() 重算并回推快照。
 *   - `loadedDataFlow` 的四路 combine（details / latest / sessions / totalTime）
 *     对应本地 `loadAll` 对仓储的四次读取。
 *   - `mergeContinuousSessions`（上游 :294-314）、`durationByDate`（:350-363）、
 *     `toDateString`（:347-348）逐行照搬。
 *   - `onIntent` 14 支（上游 :178-195）、`getChapterTitle`（:316-318）、
 *     `getMergeCandidates`（:324-326）全部实现。
 *
 * 本地适配，都在代码处注明：
 *   1. **`LocalDate` → `yyyy-MM-dd` 字符串**（与 `ReadRecordOverviewContract` 同口径）。
 *   2. **`ReadRecord` → `ReadRecordSummary`**（本地汇总实体名不同，字段语义相同）。
 *   3. **Effect 带已格式化文案**：上游 `ShowMessage(@StringRes Int)`，本地用
 *      `Strings.get('read_record_deleted')` 等取出中文串。
 *   4. **写操作后重读**：上游 Room Flow 自动发射，本地仓储是命令式读取，
 *      删除/合并/清空/开关/修复后显式 `refreshFromStorage()` 重读四张表。
 */

import { Context } from '@kit.AbilityKit';
import { Book, displayCoverOf } from '../model/Book';
import { BookChapterDao } from '../data/dao/BookChapterDao';
import {
  ReadRecordDisplayMode,
  ReadRecordEffect,
  ReadRecordIntent,
  ReadRecordUiState,
  emptyReadRecordUiState,
  readRecordEffectShowMessage
} from '../domain/contract/ReadRecordContract';
import {
  ReadRecordDetail,
  ReadRecordRepairReport,
  ReadRecordSession,
  ReadRecordSummary,
  ReadTimeRecord
} from '../model/ReadRecord';
import { appContainer } from '../di/AppContainer';
import { Strings } from '../lib/Strings';

/** 上游 `CONTINUOUS_READ_SESSION_GAP_MILLIS`：连续阅读会话合并的最大间隔（20 分钟）。 */
const CONTINUOUS_READ_SESSION_GAP_MILLIS: number = 20 * 60 * 1000;

/** 会话显式拷贝（ArkTS 禁止对象展开，逐字段复制）。 */
function cloneSession(session: ReadRecordSession): ReadRecordSession {
  return {
    id: session.id,
    deviceId: session.deviceId,
    bookName: session.bookName,
    bookAuthor: session.bookAuthor,
    bookUrl: session.bookUrl,
    startTime: session.startTime,
    endTime: session.endTime,
    chapterIndex: session.chapterIndex
  };
}

/** 上游 `ReadRecordViewModel.mergeContinuousSessions`（:294-314），逐行照搬。 */
function mergeContinuousSessions(sessions: ReadRecordSession[]): ReadRecordSession[] {
  if (sessions.length === 0) { return []; }
  const merged: ReadRecordSession[] = [];
  merged.push(cloneSession(sessions[0]));
  for (let i = 1; i < sessions.length; i++) {
    const current = sessions[i];
    const last = merged[merged.length - 1];
    if (current.bookName === last.bookName && current.bookAuthor === last.bookAuthor &&
      (current.startTime - last.endTime) <= CONTINUOUS_READ_SESSION_GAP_MILLIS) {
      const next = cloneSession(last);
      next.endTime = current.endTime;
      merged[merged.length - 1] = next;
    } else {
      merged.push(cloneSession(current));
    }
  }
  return merged;
}

/** 上游 `Long.toDateString()`（:347-348）：毫秒时间戳 → 本地时区 `yyyy-MM-dd`。 */
function toDateString(timestamp: number): string {
  const date = new Date(timestamp);
  const year = date.getFullYear().toString();
  const month = (date.getMonth() + 1).toString().padStart(2, '0');
  const day = date.getDate().toString().padStart(2, '0');
  return `${year}-${month}-${day}`;
}

/**
 * 上游 `ReadRecordSession.durationByDate()`（:350-363）：按本地时区午夜把一条会话切到两天，
 * 返回「日期 → 该日毫秒数」。跨午夜的一条 23:50–00:20 会被切成两段。
 */
function durationByDate(session: ReadRecordSession): Map<string, number> {
  const result = new Map<string, number>();
  if (session.endTime <= session.startTime) { return result; }
  let cursor = session.startTime;
  while (cursor < session.endTime) {
    const date = new Date(cursor);
    const key = toDateString(cursor);
    const nextMidnight = new Date(date.getFullYear(), date.getMonth(), date.getDate() + 1).getTime();
    const segmentEnd = Math.min(session.endTime, nextMidnight);
    result.set(key, (result.get(key) ?? 0) + (segmentEnd - cursor));
    cursor = segmentEnd;
  }
  return result;
}

/** 修复报告的本地格式化（对齐页面既有三段文案）。 */
function formatRepairReport(report: ReadRecordRepairReport | undefined): string {
  if (report === undefined) { return ''; }
  return `合并：${report.mergedCount}，异常：${report.exceptionCount}，字段完全相同的阅读时段记录：${report.duplicateSessionCount}`;
}

export class ReadRecordViewModel {

  private state: ReadRecordUiState = emptyReadRecordUiState();
  private stateSink: ((state: ReadRecordUiState) => void) | undefined = undefined;
  private effectSink: ((effect: ReadRecordEffect) => void) | undefined = undefined;

  /** 上游三个 `MutableStateFlow`：搜索词、选中日期、修复报告。 */
  private searchKeyValue: string = '';
  private selectedDateValue: string = '';
  private repairReportValue: ReadRecordRepairReport | undefined = undefined;

  /** 上游 `_displayMode`、`readRecordEnabled`、`skipDeleteConfirm`。 */
  private displayModeValue: ReadRecordDisplayMode = ReadRecordDisplayMode.AGGREGATE;
  private readRecordEnabledValue: boolean = true;
  private skipDeleteConfirmValue: boolean = false;

  /** `loadedDataFlow` 四路 combine 的原始表。 */
  private details: ReadRecordDetail[] = [];
  private latestRecords: ReadRecordSummary[] = [];
  private sessions: ReadRecordSession[] = [];
  /** 本地视图适配：sessions 的扁平投影，页面三视图直接消费（见契约第 5 条）。 */
  private records: ReadTimeRecord[] = [];
  private totalReadTime: number = 0;

  /** 串行任务链：写库都排队，避免并发覆盖（同其余容器范式）。 */
  private taskChain: Promise<void> = Promise.resolve();

  private context: Context | undefined = undefined;

  bindStateSink(sink: (state: ReadRecordUiState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  bindEffectSink(sink: (effect: ReadRecordEffect) => void): void {
    this.effectSink = sink;
  }

  currentState(): ReadRecordUiState {
    return this.snapshot();
  }

  /** 等当前排队的写库任务全部落地（页面切走前用）。 */
  awaitIdle(): Promise<void> {
    return this.taskChain;
  }

  /**
   * 重算一次状态，不重读四张表。
   *
   * 上游靠多条 Flow 的 combine 自动重算；本地在 `onIntent` 里只改内存字段的分支
   * （Search / SetDisplayMode / SelectDate / DismissRepairReport）必须显式调这里，
   * 否则 `publish()` 发出去的还是旧快照（同 AllBookmarkViewModel 的教训）。
   */
  refresh(): void {
    this.state = this.compose();
    this.publish();
  }

  /** 首屏加载：读偏好 + 四张表，然后跑一次 `ReadRecordUiState` 投影。 */
  initialize(context: Context): void {
    this.context = context;
    this.enqueue(async (): Promise<void> => {
      try {
        this.readRecordEnabledValue = appContainer().readRecord.isEnabled();
        this.skipDeleteConfirmValue = await appContainer().readRecord.loadSkipDeleteConfirm(context);
        const mode = await appContainer().readRecord.loadDisplayMode(context);
        this.displayModeValue = mode === 'TIMELINE'
          ? ReadRecordDisplayMode.TIMELINE
          : (mode === 'LATEST' ? ReadRecordDisplayMode.LATEST : ReadRecordDisplayMode.AGGREGATE);
        await this.loadAll(context);
      } catch (error) {
        this.state = this.compose();
        this.publish();
        return;
      }
      this.state = this.compose();
      this.publish();
    });
  }

  /** 写操作后重读四张表并重算（上游 Room Flow 自动发射的本地等价物）。 */
  private refreshFromStorage(): void {
    const context = this.context;
    if (context === undefined) { return; }
    this.enqueue(async (): Promise<void> => {
      try {
        await this.loadAll(context);
      } catch (error) {
        this.sendError(error);
      }
      this.state = this.compose();
      this.publish();
    });
  }

  /** 读四张表，对齐上游 `loadedDataFlow` 的四路 combine。 */
  private async loadAll(context: Context): Promise<void> {
    this.details = await appContainer().readRecord.loadDetails(context);
    this.latestRecords = await appContainer().readRecord.loadSummaries(context);
    this.sessions = await appContainer().readRecord.loadSessions(context);
    this.records = appContainer().readRecord.toTimelineRecords(this.sessions);
    this.totalReadTime = this.details.reduce((total: number, detail: ReadRecordDetail) =>
      total + detail.readTime, 0);
  }

  dispose(): void {
    this.stateSink = undefined;
    this.effectSink = undefined;
    this.context = undefined;
  }

  onIntent(intent: ReadRecordIntent): void {
    switch (intent.kind) {
      case 'Search':
        this.searchKeyValue = intent.textValue;
        this.refresh();
        break;
      case 'SetDisplayMode':
        this.displayModeValue = intent.modeValue;
        this.refresh();
        break;
      case 'SelectDate':
        this.selectedDateValue = intent.textValue;
        this.refresh();
        break;
      case 'DeleteDetail':
        if (intent.detailValue !== undefined) { this.deleteDetail(intent.detailValue); }
        break;
      case 'DeleteSession':
        if (intent.sessionValue !== undefined) { this.deleteSession(intent.sessionValue); }
        break;
      case 'DeleteRecord':
        if (intent.recordValue !== undefined) { this.deleteReadRecord(intent.recordValue); }
        break;
      case 'ClearRecords':
        this.clearReadRecords();
        break;
      case 'SetEnabled':
        this.setReadRecordEnabled(intent.boolValue);
        break;
      case 'SetSkipDeleteConfirm':
        this.setSkipDeleteConfirm(intent.boolValue);
        break;
      case 'RestoreDeleteConfirmation':
        this.restoreDeleteConfirmation();
        break;
      case 'MergeRecords':
        if (intent.recordValue !== undefined) {
          this.mergeReadRecords(intent.recordValue, intent.mergeSources);
        }
        break;
      case 'ScanRepair':
        this.scanRepair();
        break;
      case 'RepairDatabase':
        this.repairDatabase();
        break;
      case 'DismissRepairReport':
        this.repairReportValue = undefined;
        this.refresh();
        break;
      default:
        break;
    }
  }

  // ---------------------------------------------------------------- 查询能力

  /**
   * 上游 `getChapterTitle`（:316-318）：按书名+作者+章号取真实章名。
   * 本地 `BookChapterDao.getChapterTitleByUrlAndIndex` 要 bookUrl，先用书名作者反查在架书。
   * 反查不到或无目录时返回 undefined，页面回退「第 N 章」。
   */
  async getChapterTitle(bookName: string, bookAuthor: string,
    chapterIndex: number): Promise<string | undefined> {
    const context = this.context;
    if (context === undefined || chapterIndex < 0) { return undefined; }
    const books = await appContainer().book.loadImportedBooks(context);
    const book = books.find((item: Book) => item.title === bookName && item.author === bookAuthor);
    if (book === undefined) { return undefined; }
    try {
      return await BookChapterDao.getChapterTitleByUrlAndIndex(context, book.id, chapterIndex);
    } catch (_) {
      return undefined;
    }
  }

  /** 上游 `getBookCover`（:320-322）：按书名+作者取封面路径。 */
  async getBookCover(bookName: string, bookAuthor: string): Promise<string | undefined> {
    const context = this.context;
    if (context === undefined) { return undefined; }
    const books = await appContainer().book.loadImportedBooks(context);
    const book = books.find((item: Book) => item.title === bookName && item.author === bookAuthor);
    if (book === undefined) { return undefined; }
    return displayCoverOf(book);
  }

  /** 上游 `getMergeCandidates`（:324-326）：同书名不同作者的合并候选。 */
  async getMergeCandidates(target: ReadRecordSummary): Promise<ReadRecordSummary[]> {
    const context = this.context;
    if (context === undefined) { return []; }
    return await appContainer().readRecord.loadMergeCandidates(context, target);
  }

  // ---------------------------------------------------------------- 写操作

  private deleteDetail(detail: ReadRecordDetail): void {
    const context = this.context;
    if (context === undefined) { return; }
    this.enqueue(async (): Promise<void> => {
      try {
        await appContainer().readRecord.deleteDetailByIdKey(
          context, detail.deviceId, detail.bookName, detail.bookAuthor, detail.date);
      } catch (error) {
        this.sendError(error);
        return;
      }
      await this.loadAll(context);
      this.sendMessage('read_record_deleted');
      this.state = this.compose();
      this.publish();
    });
  }

  private deleteSession(session: ReadRecordSession): void {
    const context = this.context;
    if (context === undefined) { return; }
    this.enqueue(async (): Promise<void> => {
      try {
        await appContainer().readRecord.deleteSessionById(context, session);
      } catch (error) {
        this.sendError(error);
        return;
      }
      await this.loadAll(context);
      this.sendMessage('read_record_deleted');
      this.state = this.compose();
      this.publish();
    });
  }

  private deleteReadRecord(record: ReadRecordSummary): void {
    const context = this.context;
    if (context === undefined) { return; }
    this.enqueue(async (): Promise<void> => {
      try {
        await appContainer().readRecord.deleteSummaryByKey(context, record.bookName, record.bookAuthor);
      } catch (error) {
        this.sendError(error);
        return;
      }
      await this.loadAll(context);
      this.sendMessage('read_record_deleted');
      this.state = this.compose();
      this.publish();
    });
  }

  private clearReadRecords(): void {
    const context = this.context;
    if (context === undefined) { return; }
    this.enqueue(async (): Promise<void> => {
      try {
        await appContainer().readRecord.clearAll(context);
      } catch (error) {
        this.sendError(error);
        return;
      }
      await this.loadAll(context);
      this.sendMessage('read_records_cleared');
      this.state = this.compose();
      this.publish();
    });
  }

  private setReadRecordEnabled(enabled: boolean): void {
    const context = this.context;
    if (context === undefined) { return; }
    this.enqueue(async (): Promise<void> => {
      try {
        await appContainer().readRecord.setEnabled(context, enabled);
        this.readRecordEnabledValue = enabled;
      } catch (error) {
        this.sendError(error);
      }
      this.state = this.compose();
      this.publish();
    });
  }

  private setSkipDeleteConfirm(enabled: boolean): void {
    const context = this.context;
    if (context === undefined) { return; }
    this.enqueue(async (): Promise<void> => {
      try {
        await appContainer().readRecord.setSkipDeleteConfirm(context, enabled);
        this.skipDeleteConfirmValue = enabled;
      } catch (error) {
        this.sendError(error);
      }
      this.state = this.compose();
      this.publish();
    });
  }

  private restoreDeleteConfirmation(): void {
    const context = this.context;
    if (context === undefined) { return; }
    this.enqueue(async (): Promise<void> => {
      try {
        await appContainer().readRecord.setSkipDeleteConfirm(context, false);
        this.skipDeleteConfirmValue = false;
      } catch (error) {
        this.sendError(error);
      }
      this.sendMessage('delete_confirmation_restored');
      this.state = this.compose();
      this.publish();
    });
  }

  /** 上游 `mergeReadRecords`（:328-338）：sources 为空发失败提示，否则合并并提示成功。 */
  private mergeReadRecords(target: ReadRecordSummary, sources: ReadRecordSummary[]): void {
    if (sources.length === 0) {
      this.sendMessage('operation_failed');
      return;
    }
    const context = this.context;
    if (context === undefined) { return; }
    this.enqueue(async (): Promise<void> => {
      try {
        await appContainer().readRecord.mergeReadRecords(context, target, sources);
      } catch (error) {
        this.sendError(error);
        return;
      }
      await this.loadAll(context);
      this.sendMessage('read_records_merged');
      this.state = this.compose();
      this.publish();
    });
  }

  /** 上游 `scanRepair`（:201-208）：只读扫描，结果放 UiState。 */
  private scanRepair(): void {
    const context = this.context;
    if (context === undefined) { return; }
    this.enqueue(async (): Promise<void> => {
      try {
        this.repairReportValue = await appContainer().readRecord.scanIssues(context);
      } catch (_) {
        this.sendMessage('operation_failed');
      }
      this.state = this.compose();
      this.publish();
    });
  }

  /** 上游 `repairDatabase`（:211-220）：修复身份碰撞与重复时段，结果放 UiState。 */
  private repairDatabase(): void {
    const context = this.context;
    if (context === undefined) { return; }
    this.enqueue(async (): Promise<void> => {
      try {
        await appContainer().readRecord.repair(context);
        this.repairReportValue = await appContainer().readRecord.scanIssues(context);
        await this.loadAll(context);
      } catch (_) {
        this.sendMessage('operation_failed');
      }
      this.state = this.compose();
      this.publish();
    });
  }

  // ---------------------------------------------------------------- 内部辅助

  private sendMessage(key: string): void {
    this.effectSink?.(readRecordEffectShowMessage(Strings.get(key)));
  }

  private sendError(error: Error): void {
    this.sendMessage('operation_failed');
    void error;
  }

  private enqueue(task: () => Promise<void>): void {
    this.taskChain = this.taskChain.then(task).catch((error: Error) => {
      this.sendError(error);
    });
  }

  private snapshot(): ReadRecordUiState {
    return {
      isLoading: this.state.isLoading,
      totalReadTime: this.state.totalReadTime,
      groupedRecords: this.state.groupedRecords,
      timelineRecords: this.state.timelineRecords,
      latestRecords: this.state.latestRecords,
      records: this.state.records,
      details: this.state.details,
      summaries: this.state.summaries,
      selectedDate: this.state.selectedDate,
      searchKey: this.state.searchKey,
      dailyReadCounts: this.state.dailyReadCounts,
      dailyReadTimes: this.state.dailyReadTimes,
      displayMode: this.state.displayMode,
      readRecordEnabled: this.state.readRecordEnabled,
      skipDeleteConfirm: this.state.skipDeleteConfirm,
      repairReport: this.state.repairReport
    };
  }

  private publish(): void {
    this.stateSink?.(this.snapshot());
  }

  /**
   * 对齐上游 `uiState` 的 combine 链（:110-176）。
   *
   * - `dailyCounts`：details 按 date 分组计数；
   * - `dailyTimes`：sessions 逐条 durationByDate 按日累加；
   * - `filteredDetails`：selectedDate 非空时只留当天；
   * - `timelineMap`：sessions 按 startDate 过滤（选中日期 + 搜索词）、分组、
   *   每组 mergeContinuousSessions 后 reversed，日期倒序；
   * - 最后 combine skipDeleteConfirm 与 repairReport。
   */
  private compose(): ReadRecordUiState {
    const dateStr = this.selectedDateValue;
    const query = this.searchKeyValue.toLocaleLowerCase();

    const dailyCounts = new Map<string, number>();
    for (const detail of this.details) {
      dailyCounts.set(detail.date, (dailyCounts.get(detail.date) ?? 0) + 1);
    }

    const dailyTimes = new Map<string, number>();
    for (const session of this.sessions) {
      durationByDate(session).forEach((value: number, key: string) => {
        dailyTimes.set(key, (dailyTimes.get(key) ?? 0) + value);
      });
    }

    const filteredDetails = this.details.filter((detail: ReadRecordDetail) =>
      dateStr.length === 0 || detail.date === dateStr);

    const groupedRecords = new Map<string, ReadRecordDetail[]>();
    for (const detail of filteredDetails) {
      const list = groupedRecords.get(detail.date) ?? [];
      list.push(detail);
      groupedRecords.set(detail.date, list);
    }

    const timelineMap = new Map<string, ReadRecordSession[]>();
    for (const session of this.sessions) {
      const sDate = toDateString(session.startTime);
      if (dateStr.length > 0 && sDate !== dateStr) { continue; }
      if (query.length > 0 &&
        !session.bookName.toLocaleLowerCase().includes(query) &&
        !session.bookAuthor.toLocaleLowerCase().includes(query)) { continue; }
      const list = timelineMap.get(sDate) ?? [];
      list.push(session);
      timelineMap.set(sDate, list);
    }
    const sortedTimeline = new Map<string, ReadRecordSession[]>();
    const dates = Array.from(timelineMap.keys()).sort((left: string, right: string) =>
      right.localeCompare(left));
    for (const date of dates) {
      const merged = mergeContinuousSessions(timelineMap.get(date) ?? []).reverse();
      sortedTimeline.set(date, merged);
    }

    return {
      isLoading: false,
      totalReadTime: this.totalReadTime,
      groupedRecords: groupedRecords,
      timelineRecords: sortedTimeline,
      latestRecords: this.latestRecords,
      records: this.records,
      details: this.details,
      summaries: this.latestRecords,
      selectedDate: this.selectedDateValue,
      searchKey: this.searchKeyValue,
      dailyReadCounts: dailyCounts,
      dailyReadTimes: dailyTimes,
      displayMode: this.displayModeValue,
      readRecordEnabled: this.readRecordEnabledValue,
      skipDeleteConfirm: this.skipDeleteConfirmValue,
      repairReport: formatRepairReport(this.repairReportValue)
    };
  }
}
