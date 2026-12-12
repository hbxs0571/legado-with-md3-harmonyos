/**
 * 由上游 `app/src/main/java/io/legado/app/domain/usecase/readRecord/GetReadRecordOverviewUseCase.kt`
 * （176 行）逐条转换。
 *
 * 上游形态：
 * ```
 * class GetReadRecordOverviewUseCase {
 *     operator fun invoke(period: ReadPeriod, refDate: LocalDate,
 *         details: List<ReadRecordDetail>, latestRecords: List<ReadRecord>,
 *         allBooks: List<Book>): ReadRecordOverviewUiState
 * }
 * ```
 * 无构造参数、不查 DAO——入参即数据，纯计算。本地保持同样形态：`execute` 直接转交
 * `data/model/ReadRecordOverview.ets` 的 `computeReadRecordOverview`（那份实现逐项对齐
 * 上游同一个 `invoke` 的算法：周期区间、`totalTime` 的 ALL/周期双口径、`readingDays`、
 * `totalBooks`、`readingBooks`/`finishedBooks` 的 key 匹配、`topBooks` 降序取 10、
 * `dailyTopBook` 用全量明细、`dailyTimeData` 按年聚月/按日补齐、`allReadTimes`/`allReadCounts`）。
 *
 * 算法留在 data 层而不搬进来，是因为页面还要直接用同文件的 `hourMinuteLabel`、
 * `roundedMaxTime` 与几个类型；这里只补上上游的 use case 入口，让调用方按上游的
 * 分层（ViewModel → UseCase）走，而不是直接抓 data 层函数。
 */

import {
  OverviewBookProgress,
  ReadPeriod,
  ReadRecordOverviewState,
  computeReadRecordOverview
} from '../../data/model/ReadRecordOverview';
import { ReadRecordDetail, ReadRecordSummary } from '../../model/ReadRecord';

export class GetReadRecordOverviewUseCase {
  /**
   * 上游 `operator fun invoke(period, refDate, details, latestRecords, allBooks)`。
   * `refDate` 上游是 `LocalDate`，本地用等价的 `Date`（当天的 0 点）。
   */
  execute(period: ReadPeriod, refDate: Date, details: ReadRecordDetail[],
    latestRecords: ReadRecordSummary[], allBooks: OverviewBookProgress[]): ReadRecordOverviewState {
    return computeReadRecordOverview(period, refDate, details, latestRecords, allBooks);
  }
}
