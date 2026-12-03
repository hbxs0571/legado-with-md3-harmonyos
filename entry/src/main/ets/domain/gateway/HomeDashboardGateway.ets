/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/HomeDashboardGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

import { HomeDashboardSection, HomeReadingBook } from '../model/HomeDashboard';

export interface HomeDashboardGateway {
  observeTotalReadBooks(): Promise<number>;
  observeTotalReadTime(): Promise<number>;
  observeReadTime(date: string): Promise<number>;
  observeRecentBooks(limit: number): Promise<HomeReadingBook[]>;
  observeDailyGoal(defaultValue: number): Promise<number>;
  observeSelectedSourceSetUrl(): Promise<string | undefined>;
  observeVisibleSections(): Promise<HomeDashboardSection[]>;
  updateDailyGoal(minutes: number): Promise<void>;
  updateSelectedSourceSetUrl(sourceUrl: string): Promise<void>;
  updateVisibleSections(sections: HomeDashboardSection[]): Promise<void>;
}
