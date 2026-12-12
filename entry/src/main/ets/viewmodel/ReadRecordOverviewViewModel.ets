/**
 * 阅读总览页状态容器。
 *
 * 逐项对齐上游 `ui/book/readRecord/ReadRecordOverviewViewModel.kt`（109 行）：
 * - 内部只有两个状态：`period` 与 `referenceDate`。
 * - 其余全部字段由 `combine(period, referenceDate, 明细, 汇总, 全部书)` 交给
 *   `GetReadRecordOverviewUseCase(period, refDate, details, latestRecords, allBooks)` 算出。
 *   本地经 `domain/usecase/GetReadRecordOverviewUseCase.execute(...)` 转交
 *   `data/model/ReadRecordOverview.ets` 的 `computeReadRecordOverview`，入参即数据、不查库，
 *   与上游 use case 同口径。
 * - `onIntent` 三支：`SetPeriod` / `NextDate` / `PreviousDate`。
 * - `NextDate` / `PreviousDate` 按当前 period 加减一档，**ALL 档原样不动**（上游
 *   `ReadPeriod.ALL -> current`）。
 * - `setPeriod` 只改 period，`referenceDate` 不动。
 *
 * ## 与上游的形态差异（不是简化）
 * 上游是 `combine(...).stateIn(WhileSubscribed(5000))` 的持续流，有订阅者时数据变了自动重算。
 * 鸿蒙侧没有 Kotlin Flow，本地改为**显式刷新**：
 * - `refresh()` 重新读明细 / 汇总 / 全部书，再重算；
 * - `applySources()` 用宿主已加载的数据直接算（省一次库读取）；
 * - 页面 `onPageShow` 调 `refresh()`，改周期 / 改日期只做局部重算（不重复打库）。
 * 触发点与上游 `WhileSubscribed` 的实际效果一致，但省掉了后台常驻订阅。
 */
import { common } from '@kit.AbilityKit';
import { AppLog } from '../lib/AppLog';
import {
  ReadPeriod,
  ReadRecordOverviewState,
  DailyTimePoint,
  ReadBookRanking,
  OverviewBookProgress
} from '../data/model/ReadRecordOverview';
import { GetReadRecordOverviewUseCase } from '../domain/usecase/GetReadRecordOverviewUseCase';
import { ReadRecordDetail, ReadRecordSummary } from '../model/ReadRecord';
import { Book } from '../model/Book';
import { ReadRecordRepository } from '../data/repository/ReadRecordRepository';
import { BookRepository } from '../data/repository/BookRepository';
import {
  READ_RECORD_OVERVIEW_LOAD_FAILED,
  ReadRecordOverviewIntent,
  emptyReadRecordOverviewUiState,
  shiftReferenceDate,
  todayReferenceDate
} from '../domain/contract/ReadRecordOverviewContract';

/** 上游 `ReadRecordOverviewUiState` 的本地可变镜像（ArkTS 不能 spread，逐字段重建）。 */
export class ReadRecordOverviewUiStateModel implements ReadRecordOverviewState {
  period: ReadPeriod;
  referenceDate: string;
  totalTime: number;
  readingDays: number;
  totalBooks: number;
  finishedBooks: number;
  readingBooks: number;
  dailyTimeData: DailyTimePoint[];
  topBooks: ReadBookRanking[];
  dailyTopBook: Map<string, string>;
  allReadTimes: Map<string, number>;
  allReadCounts: Map<string, number>;

  constructor(source?: ReadRecordOverviewState) {
    const from: ReadRecordOverviewState = source === undefined ? emptyReadRecordOverviewUiState() : source;
    this.period = from.period;
    this.referenceDate = from.referenceDate;
    this.totalTime = from.totalTime;
    this.readingDays = from.readingDays;
    this.totalBooks = from.totalBooks;
    this.finishedBooks = from.finishedBooks;
    this.readingBooks = from.readingBooks;
    this.dailyTimeData = from.dailyTimeData.map((point: DailyTimePoint) => {
      const copy: DailyTimePoint = { date: point.date, time: point.time };
      return copy;
    });
    this.topBooks = from.topBooks.map((item: ReadBookRanking) => {
      const copy: ReadBookRanking = {
        bookName: item.bookName, bookAuthor: item.bookAuthor, readTime: item.readTime
      };
      return copy;
    });
    this.dailyTopBook = new Map<string, string>(from.dailyTopBook);
    this.allReadTimes = new Map<string, number>(from.allReadTimes);
    this.allReadCounts = new Map<string, number>(from.allReadCounts);
  }

  clone(): ReadRecordOverviewUiStateModel {
    return new ReadRecordOverviewUiStateModel(this);
  }
}

/** 页面宿主传入的原始数据（对应上游 `combine` 的三个数据来源）。 */
export interface ReadRecordOverviewSources {
  details: ReadRecordDetail[];
  summaries: ReadRecordSummary[];
  books: Book[];
}

export class ReadRecordOverviewViewModel {
  private state: ReadRecordOverviewUiStateModel;
  private stateSink: ((state: ReadRecordOverviewState) => void) | undefined = undefined;
  private context: common.Context | undefined = undefined;
  private readRecord: ReadRecordRepository | undefined = undefined;
  private bookRepository: BookRepository | undefined = undefined;
  private disposed: boolean = false;
  private initialized: boolean = false;
  /** 串行链：刷新按调用顺序执行，避免连续切档时旧结果覆盖新状态。 */
  private taskChain: Promise<void> = Promise.resolve();
  /** 最近一次计算用的原始数据，供改周期 / 改日期时局部重算（不必再打库）。 */
  private lastDetails: ReadRecordDetail[] = [];
  private lastSummaries: ReadRecordSummary[] = [];
  private lastBookProgress: OverviewBookProgress[] = [];
  /** 上游 `GetReadRecordOverviewUseCase`（无构造参数，纯计算）。 */
  private overviewUseCase: GetReadRecordOverviewUseCase = new GetReadRecordOverviewUseCase();

  constructor() {
    this.state = new ReadRecordOverviewUiStateModel(emptyReadRecordOverviewUiState());
  }

  bindStateSink(sink: (state: ReadRecordOverviewState) => void): void {
    this.stateSink = sink;
    sink(this.snapshot());
  }

  currentState(): ReadRecordOverviewState {
    return this.snapshot();
  }

  dispose(): void {
    this.disposed = true;
    this.stateSink = undefined;
  }

  /**
   * 初始化：记下仓储并做第一次计算。
   *
   * 幂等 —— 重复调用直接返回，不重建状态。
   */
  initialize(context: common.Context, readRecord: ReadRecordRepository, bookRepository: BookRepository): void {
    if (this.initialized) {
      return;
    }
    this.initialized = true;
    this.context = context;
    this.readRecord = readRecord;
    this.bookRepository = bookRepository;
    this.enqueue(() => this.refresh());
  }

  /**
   * 用宿主已加载的数据直接算一次。
   *
   * 宿主（`pages/Index.ets`）启动时已读过明细 / 汇总 / 全部书，直接喂进来省一次库读取。
   */
  applySources(sources: ReadRecordOverviewSources): void {
    if (this.disposed) {
      return;
    }
    this.remember(sources);
    this.recompute(this.state.period, this.state.referenceDate);
  }

  /** 重新读库并重算（上游 `combine` 的显式版，见文件头）。 */
  async refresh(): Promise<void> {
    if (this.disposed) {
      return;
    }
    const context = this.context;
    const readRecord = this.readRecord;
    const bookRepository = this.bookRepository;
    if (context === undefined || readRecord === undefined || bookRepository === undefined) {
      return;
    }
    try {
      const details = await readRecord.loadDetails(context);
      const summaries = await readRecord.loadSummaries(context);
      const books = await bookRepository.loadImportedBooks(context);
      if (this.disposed) {
        return;
      }
      this.remember({ details: details, summaries: summaries, books: books });
      this.recompute(this.state.period, this.state.referenceDate);
    } catch (error) {
      AppLog.put(`${READ_RECORD_OVERVIEW_LOAD_FAILED}：${error instanceof Error ? error.message : String(error)}`);
    }
  }

  onIntent(intent: ReadRecordOverviewIntent): void {
    if (this.disposed) {
      return;
    }
    this.enqueue(() => this.applyIntent(intent));
  }

  private applyIntent(intent: ReadRecordOverviewIntent): void {
    if (intent.kind === 'SetPeriod') {
      // 上游 `setPeriod` 只改 `_period`，referenceDate 不动。
      this.recompute(intent.period, this.state.referenceDate);
      return;
    }
    const delta = intent.kind === 'NextDate' ? 1 : -1;
    const shifted = shiftReferenceDate(this.state.referenceDate, this.state.period, delta);
    if (shifted === this.state.referenceDate) {
      // ALL 档：上游 `ReadPeriod.ALL -> current`，日期不动，也就不必重算。
      return;
    }
    this.recompute(this.state.period, shifted);
  }

  /** 按给定周期与参考日期重算一次并推给 sink。 */
  private recompute(period: ReadPeriod, referenceDate: string): void {
    if (this.disposed) {
      return;
    }
    const next = this.overviewUseCase.execute(
      period,
      parseRefDate(referenceDate),
      this.lastDetails,
      this.lastSummaries,
      this.lastBookProgress
    );
    this.mutate(next);
  }

  private remember(sources: ReadRecordOverviewSources): void {
    this.lastDetails = sources.details;
    this.lastSummaries = sources.summaries;
    this.lastBookProgress = bookProgressOf(sources.books);
  }

  private enqueue(task: () => Promise<void> | void): void {
    this.taskChain = this.taskChain.then(task).catch((error: Error) => {
      AppLog.put(`${READ_RECORD_OVERVIEW_LOAD_FAILED}：${error.message}`);
    });
  }

  private snapshot(): ReadRecordOverviewState {
    return this.state.clone();
  }

  private mutate(next: ReadRecordOverviewState): void {
    if (this.disposed) {
      return;
    }
    const model = new ReadRecordOverviewUiStateModel(next);
    this.state = model;
    const sink = this.stateSink;
    if (sink !== undefined) {
      sink(model.clone());
    }
  }
}

/** 页面 `Book[]` → 统计用的进度三元组，对齐上游 use case 的 `allBooks` 用法。 */
export function bookProgressOf(books: Book[]): OverviewBookProgress[] {
  const result: OverviewBookProgress[] = [];
  for (const book of books) {
    result.push({
      bookName: book.title,
      bookAuthor: book.author,
      totalChapterNum: Number(book.chapterCount ?? '0'),
      durChapterIndex: book.chapterIndex ?? 0,
      durChapterPos: book.chapterProgress ?? 0
    });
  }
  return result;
}

/** `yyyy-MM-dd` → `Date`，非法值退回今天（与页面原 `refDate()` 的容错一致）。 */
export function parseRefDate(referenceDate: string): Date {
  const parts = referenceDate.split('-');
  if (parts.length !== 3) {
    return new Date();
  }
  const year = Number(parts[0]);
  const month = Number(parts[1]) - 1;
  const day = Number(parts[2]);
  if (!Number.isFinite(year) || !Number.isFinite(month) || !Number.isFinite(day)) {
    return new Date();
  }
  return new Date(year, month, day);
}

/** 初始参考日期（上游 `LocalDate.now()`）。 */
export function initialReferenceDate(): string {
  return todayReferenceDate();
}
