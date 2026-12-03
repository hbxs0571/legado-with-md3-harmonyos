/**
 * 首页看板聚合（上游 `domain/usecase/HomeDashboardUseCase.kt`，91 行）。
 *
 * 上游用 `Flow.combine` 把五个数据源合起来，并在 `currentDate()` 里自己排「跨零点重取今日阅读时长」：
 * ```
 * val todayReadTime = currentDate().flatMapLatest(gateway::observeReadTime)
 * combine(observeTotalReadBooks, observeTotalReadTime, todayReadTime,
 *         observeRecentBooks(RECENT_BOOK_LIMIT),
 *         observeDailyGoal(DEFAULT_DAILY_READING_GOAL_MINUTES)) { ... }
 * ```
 * `currentDate()` 是个 `while (true)` 的 flow：先 emit 当天日期串，再 `delay` 到次日零点
 * （下限 1000ms）后重新 emit，`distinctUntilChanged()` 保证同一天只往下游发一次。
 *
 * **本地平台适配（不是简化）**：本地网关的 `observe*` 全是一次性 `Promise`（无 Flow，见
 * `domain/gateway/HomeDashboardGateway.ets` 的转换约定），因此本类提供
 * - `snapshot()`：取一次完整快照，等价于上游 Flow 的第一个值；
 * - `startObserving(onChange, intervalMs)`：按固定间隔重取快照，**并且跨零点时立即重取**
 *   —— 对应上游 `currentDate()` 的跨日重发。返回停止函数（上游靠 `collect` 取消）。
 *
 * `dailyGoalMinutes` 上游在合并时就 `coerceIn(1, MAX)`，本类在 `snapshot()` 与
 * `updateDailyGoal()` 两处都夹，理由同上：越界值落盘后会让进度条算出 >100% 或负数。
 */
import { HomeDashboardGateway } from '../gateway/HomeDashboardGateway';
import {
  DEFAULT_DAILY_READING_GOAL_MINUTES, HomeDashboard, HomeDashboardSection, HomeReadingBook,
  MAX_DAILY_READING_GOAL_MINUTES
} from '../model/HomeDashboard';

/** 上游 `private companion object { RECENT_BOOK_LIMIT = 7 }`。 */
export const RECENT_BOOK_LIMIT: number = 7;
/** 上游 `MIN_DATE_REFRESH_DELAY_MILLIS = 1_000L`。 */
export const MIN_DATE_REFRESH_DELAY_MILLIS: number = 1000;
/** 本地默认刷新间隔：一分钟。上游是「数据源变化即推」，本地只能轮询。 */
export const DEFAULT_DASHBOARD_REFRESH_MILLIS: number = 60000;

/** 本地日期串（上游 `LocalDate.toString()`，形如 `2026-12-04`）。 */
export function homeDashboardToday(now: number = Date.now()): string {
  const date = new Date(now);
  const month: string = (date.getMonth() + 1).toString().padStart(2, '0');
  const day: string = date.getDate().toString().padStart(2, '0');
  return `${date.getFullYear()}-${month}-${day}`;
}

export class HomeDashboardUseCase {

  private readonly gateway: HomeDashboardGateway;

  constructor(gateway: HomeDashboardGateway) {
    this.gateway = gateway;
  }

  /** 取一次完整快照（上游 `observe()` 的首个值）。 */
  async snapshot(): Promise<HomeDashboard> {
    const totalBooks: number = await this.gateway.observeTotalReadBooks();
    const totalTime: number = await this.gateway.observeTotalReadTime();
    const todayTime: number = await this.gateway.observeReadTime(homeDashboardToday());
    const recentBooks: HomeReadingBook[] = await this.gateway.observeRecentBooks(RECENT_BOOK_LIMIT);
    const dailyGoal: number = await this.gateway.observeDailyGoal(DEFAULT_DAILY_READING_GOAL_MINUTES);
    return {
      totalReadBooks: totalBooks,
      totalReadTimeMillis: totalTime,
      todayReadTimeMillis: todayTime,
      dailyGoalMinutes: clampDailyGoal(dailyGoal),
      recentBooks: recentBooks
    };
  }

  /**
   * 按间隔重取快照，跨零点时立即重取（上游 `currentDate()` 的跨日重发）。
   *
   * @returns 停止函数；调用后不再回调。
   */
  startObserving(onChange: (dashboard: HomeDashboard) => void,
    intervalMs: number = DEFAULT_DASHBOARD_REFRESH_MILLIS): () => void {
    let stopped: boolean = false;
    let lastDate: string = homeDashboardToday();
    let timer: number = -1;

    const tick = async (): Promise<void> => {
      if (stopped) {
        return;
      }
      const today: string = homeDashboardToday();
      const dateChanged: boolean = today !== lastDate;
      lastDate = today;
      // 跨日时 `observeReadTime(today)` 的入参变了，必须重取；同一天内也照常刷新（数据可能已变）。
      const dashboard: HomeDashboard = await this.snapshot();
      if (!stopped) {
        onChange(dashboard);
      }
      if (stopped) {
        return;
      }
      const delayMs: number = Math.max(MIN_DATE_REFRESH_DELAY_MILLIS,
        dateChanged ? 0 : intervalMs);
      timer = setTimeout(() => {
        tick();
      }, delayMs);
    };

    tick();
    return () => {
      stopped = true;
      if (timer >= 0) {
        clearTimeout(timer);
        timer = -1;
      }
    };
  }

  /** 上游 `updateDailyGoal`：夹到 `[1, MAX_DAILY_READING_GOAL_MINUTES]` 后落库。 */
  async updateDailyGoal(minutes: number): Promise<void> {
    await this.gateway.updateDailyGoal(clampDailyGoal(minutes));
  }

  /** 上游 `observeSelectedSourceSetUrl()` 的首个值。 */
  async selectedSourceSetUrl(): Promise<string | undefined> {
    return this.gateway.observeSelectedSourceSetUrl();
  }

  /** 上游 `observeVisibleSections()` 的首个值。 */
  async visibleSections(): Promise<HomeDashboardSection[]> {
    return this.gateway.observeVisibleSections();
  }

  async updateSelectedSourceSetUrl(sourceUrl: string): Promise<void> {
    await this.gateway.updateSelectedSourceSetUrl(sourceUrl);
  }

  async updateVisibleSections(sections: HomeDashboardSection[]): Promise<void> {
    await this.gateway.updateVisibleSections(sections);
  }
}

/** 上游 `minutes.coerceIn(1, MAX_DAILY_READING_GOAL_MINUTES)`。 */
function clampDailyGoal(minutes: number): number {
  if (!Number.isFinite(minutes)) {
    return DEFAULT_DAILY_READING_GOAL_MINUTES;
  }
  const rounded: number = Math.trunc(minutes);
  if (rounded < 1) {
    return 1;
  }
  return rounded > MAX_DAILY_READING_GOAL_MINUTES ? MAX_DAILY_READING_GOAL_MINUTES : rounded;
}
