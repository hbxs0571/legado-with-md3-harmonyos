/**
 * 由上游 `HomeDashboard.kt` 逐条转换（见 tmp/_d_modelgen.py 的转换规则）。
 */

export interface HomeDashboard {
  totalReadBooks: number;
  totalReadTimeMillis: number;
  todayReadTimeMillis: number;
  dailyGoalMinutes: number;
  recentBooks: HomeReadingBook[];
}

export interface HomeReadingBook {
  bookUrl: string | undefined;
  name: string;
  author: string;
  origin: string | undefined;
  coverPath: string | undefined;
  chapterTitle: string | undefined;
  chapterProgress: number | undefined;
}

/**
 * 首页看板分区，对齐上游 `enum class HomeDashboardSection(val storageValue: String)`。
 *
 * 枚举值就是落盘的字符串，成员名与 `storageValue` 的对应关系照抄上游：
 * `RecentBook` ↔ `recent_book`、`TotalReadBooks` ↔ `total_read_books`、
 * `TotalReadTime` ↔ `total_read_time`、`RecentBooks` ↔ `recent_books`、
 * `DailyGoal` ↔ `daily_goal`、`WebDavBackup` ↔ `webdav_backup`。
 */
export enum HomeDashboardSection {
  RecentBook = 'recent_book',
  TotalReadBooks = 'total_read_books',
  TotalReadTime = 'total_read_time',
  RecentBooks = 'recent_books',
  DailyGoal = 'daily_goal',
  WebDavBackup = 'webdav_backup'
}

/** 全部分区，顺序即上游 `entries` 的顺序。 */
export const ALL_HOME_DASHBOARD_SECTIONS: HomeDashboardSection[] = [
  HomeDashboardSection.RecentBook,
  HomeDashboardSection.TotalReadBooks,
  HomeDashboardSection.TotalReadTime,
  HomeDashboardSection.RecentBooks,
  HomeDashboardSection.DailyGoal,
  HomeDashboardSection.WebDavBackup
];

/** 上游 `DEFAULT_HOME_DASHBOARD_SECTIONS`：默认全部可见。 */
export const DEFAULT_HOME_DASHBOARD_SECTIONS: HomeDashboardSection[] =
  ALL_HOME_DASHBOARD_SECTIONS.slice();

/** 上游 `DEFAULT_DAILY_READING_GOAL_MINUTES`。 */
export const DEFAULT_DAILY_READING_GOAL_MINUTES: number = 30;

/** 上游 `MAX_DAILY_READING_GOAL_MINUTES`。 */
export const MAX_DAILY_READING_GOAL_MINUTES: number = 24 * 60;

/**
 * 对齐上游 `HomeDashboardSection.Companion.fromStorage`：
 * 空串 → 空集；解析后为空 → 全集（上游 `ifEmpty { entries.toSet() }`）。
 */
export function homeDashboardSectionsFromStorage(value: string): HomeDashboardSection[] {
  if (value.trim().length === 0) {
    return [];
  }
  const parsed: HomeDashboardSection[] = [];
  for (const stored of value.split(',')) {
    const trimmed = stored.trim();
    const matched = ALL_HOME_DASHBOARD_SECTIONS.find(
      (section: HomeDashboardSection) => section === trimmed);
    if (matched !== undefined && parsed.indexOf(matched) < 0) {
      parsed.push(matched);
    }
  }
  return parsed.length === 0 ? ALL_HOME_DASHBOARD_SECTIONS.slice() : parsed;
}

/**
 * 对齐上游 `entries.filter(sections::contains).joinToString(",")`：
 * 只写可见的分区，且按枚举顺序拼接。
 */
export function homeDashboardSectionsToStorage(sections: HomeDashboardSection[]): string {
  const kept: string[] = [];
  for (const section of ALL_HOME_DASHBOARD_SECTIONS) {
    if (sections.indexOf(section) >= 0) {
      kept.push(section);
    }
  }
  return kept.join(',');
}
