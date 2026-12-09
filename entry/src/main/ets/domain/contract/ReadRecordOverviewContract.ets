/**
 * 阅读总览页容器契约（状态 / Intent / Effect）。
 *
 * 逐项对齐上游 `ui/book/readRecord/ReadRecordOverviewViewModel.kt`（109 行，全文）。
 *
 * ## 上游是什么
 * - `ReadRecordOverviewUiState` 12 字段：`period` / `referenceDate` / 五个统计数 /
 *   `dailyTimeData` / `topBooks` / `dailyTopBook` / `allReadTimes` / `allReadCounts`。
 * - `ReadBookRanking(bookName, bookAuthor, readTime, coverPath)`。
 * - `ReadPeriod { DAY, WEEK, MONTH, YEAR, ALL }`。
 * - 两个内部状态 `_period` / `_referenceDate`，其余字段全部由
 *   `combine(_period, _referenceDate, repository.getAllRecordDetails(""),
 *   repository.getLatestReadRecords(""), bookRepository.getAllBooks())` 交给
 *   `GetReadRecordOverviewUseCase(period, refDate, details, latestRecords, allBooks)` 算出来。
 * - `onIntent` 三支：`SetPeriod(period)` / `NextDate` / `PreviousDate`。
 * - `nextDate()` / `prevDate()` 按当前 period 加减：DAY 天、WEEK 周、MONTH 月、YEAR 年、
 *   **ALL 原样不动**。
 * - `getBookCover(name, author)` = `bookRepository.getBookCoverByNameAndAuthor`，
 *   给榜单与日历补封面用（`BookRepository.kt:38-42` → `bookDao.getBook(name, author)?.getDisplayCover()`）。
 * - `ReadRecordOverviewEffect` 是**空接口**（上游没有任何 Effect）。
 *
 * ## 本地对应
 * - 计算逻辑已在 `data/ReadRecordOverview.ets` 里逐条照抄上游
 *   `GetReadRecordOverviewUseCase.kt`（176 行），函数名 `computeReadRecordOverview`，
 *   入参即数据、不查库，与上游 use case 同口径。本契约直接复用它的
 *   `ReadRecordOverviewState` 作为 UiState 的计算结果部分，不另造一份字段。
 * - 上游 `LocalDate` 在本地是 `yyyy-MM-dd` 字符串（`data/ReadRecordOverview.ets`
 *   全部按字符串键算，已验过日/周/月/年/总五档与热力图聚合）。
 */
import { ReadRecordOverviewState, ReadPeriod } from '../../data/model/ReadRecordOverview';

/** 上游 `ReadRecordOverviewIntent` 三支的判别值。 */
export type ReadRecordOverviewIntentKind = 'SetPeriod' | 'NextDate' | 'PreviousDate';

/** 上游 `ReadRecordOverviewIntent`。 */
export interface ReadRecordOverviewIntent {
  kind: ReadRecordOverviewIntentKind;
  /** `SetPeriod` 用；其余两支忽略。 */
  period: ReadPeriod;
}

/** 上游 `ReadRecordOverviewIntent.SetPeriod(period)`。 */
export function readRecordOverviewIntentSetPeriod(period: ReadPeriod): ReadRecordOverviewIntent {
  return { kind: 'SetPeriod', period: period };
}

/** 上游 `ReadRecordOverviewIntent.NextDate`。 */
export function readRecordOverviewIntentNextDate(): ReadRecordOverviewIntent {
  return { kind: 'NextDate', period: ReadPeriod.DAY };
}

/** 上游 `ReadRecordOverviewIntent.PreviousDate`。 */
export function readRecordOverviewIntentPreviousDate(): ReadRecordOverviewIntent {
  return { kind: 'PreviousDate', period: ReadPeriod.DAY };
}

/**
 * 上游 `ReadRecordOverviewEffect` 是空接口，本地同样留一个空接口占位，
 * 便于以后上游加 Effect 时逐条对齐，而不是现在就凭空造文案。
 */
export interface ReadRecordOverviewEffect {
  kind: string;
}

/**
 * 周期加减一档。
 *
 * 对齐上游 `nextDate()` / `prevDate()`：DAY 加一天、WEEK 加一周、MONTH 加一月、
 * YEAR 加一年、ALL 原样返回（上游 `ReadPeriod.ALL -> current`）。
 * 入参与返回都是 `yyyy-MM-dd`。
 */
export function shiftReferenceDate(referenceDate: string, period: ReadPeriod, delta: number): string {
  const parts = referenceDate.split('-');
  if (parts.length !== 3) {
    return referenceDate;
  }
  const year = Number(parts[0]);
  const month = Number(parts[1]);
  const day = Number(parts[2]);
  if (!Number.isFinite(year) || !Number.isFinite(month) || !Number.isFinite(day)) {
    return referenceDate;
  }
  const date = new Date(year, month - 1, day);
  if (period === ReadPeriod.DAY) {
    date.setDate(date.getDate() + delta);
  } else if (period === ReadPeriod.WEEK) {
    date.setDate(date.getDate() + delta * 7);
  } else if (period === ReadPeriod.MONTH) {
    // 上游 `LocalDate.plusMonths` 在月末会夹到当月最后一天（1-31 加一月 → 2-28/29）。
    // 必须先算出目标年月再夹日 —— 直接在 Date 上 setMonth 会在 31 号溢到下个月，
    // 之后再用 getMonth() 取月份就会拿到错的月份（闰年 2-29 加一年同理）。
    const totalMonths = (year * 12 + (month - 1)) + delta;
    const targetYear = Math.floor(totalMonths / 12);
    const targetMonth = totalMonths - targetYear * 12;
    const lastDay = new Date(targetYear, targetMonth + 1, 0).getDate();
    date.setFullYear(targetYear, targetMonth, Math.min(day, lastDay));
  } else if (period === ReadPeriod.YEAR) {
    // 2-29 加一年夹到 2-28，同上游 `LocalDate.plusYears` 的夹取语义。
    const targetYear = year + delta;
    const lastDay = new Date(targetYear, month, 0).getDate();
    date.setFullYear(targetYear, month - 1, Math.min(day, lastDay));
  }
  const keyYear = date.getFullYear().toString();
  const keyMonth = (date.getMonth() + 1).toString().padStart(2, '0');
  const keyDay = date.getDate().toString().padStart(2, '0');
  return `${keyYear}-${keyMonth}-${keyDay}`;
}

/** 今天的 `yyyy-MM-dd`，对齐上游 `LocalDate.now()`。 */
export function todayReferenceDate(): string {
  const now = new Date();
  const year = now.getFullYear().toString();
  const month = (now.getMonth() + 1).toString().padStart(2, '0');
  const day = now.getDate().toString().padStart(2, '0');
  return `${year}-${month}-${day}`;
}

/** 上游 `ReadRecordOverviewUiState()` 的默认值（period=DAY、referenceDate=今天、其余零值）。 */
export function emptyReadRecordOverviewUiState(): ReadRecordOverviewState {
  return {
    period: ReadPeriod.DAY,
    referenceDate: todayReferenceDate(),
    totalTime: 0,
    readingDays: 0,
    totalBooks: 0,
    finishedBooks: 0,
    readingBooks: 0,
    dailyTimeData: [],
    topBooks: [],
    dailyTopBook: new Map<string, string>(),
    allReadTimes: new Map<string, number>(),
    allReadCounts: new Map<string, number>()
  };
}

/** 本地补：计算失败时的提示（上游 use case 不抛，本地仓储读取可能失败）。 */
export const READ_RECORD_OVERVIEW_LOAD_FAILED: string = '阅读总览加载失败';
