/**
 * `HomeDashboardGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/HomeDashboardRepository.kt`（88 行）。
 *
 * 十个方法分两组：
 * - 前四个读 `ReadRecordDao`（`observeTotalReadBookCount` / `getTotalReadTime` /
 *   `observeReadTimeByDate` / `observeRecentHomeBooks`），上游对可空的聚合值统一 `?: 0L`；
 * - 后六个读写 `local_ui_status` 库的三个键（`daily_reading_goal_minutes` /
 *   `home_source_set_url` / `home_dashboard_sections`），本地收在
 *   `data/HomeDashboardSettingsRepository` 里。
 *
 * `observeRecentBooks` 的行映射照上游逐字：
 * `coverPath = customCoverUrl 为空则 coverUrl`；
 * `chapterProgress = totalChapterNum > 0 && chapterIndex != null
 *   ? (chapterIndex + 1).coerceIn(0, totalChapterNum) / totalChapterNum : null`。
 *
 * **类型差异（必须映射）**：领域接口的分区类型是 `domain/model/HomeDashboard` 的枚举
 * （`HomeDashboardSection.RecentBook` 等，值即上游 `storageValue`），
 * 本地仓储用的是驼峰字符串联合（`'recentBook'` 等，UI 侧已按它写死判断）。
 * 两套在 `toDomainSections` / `toLocalSections` 里互转，落盘口径不变。
 */
import {
  HomeDashboardSection as LocalHomeDashboardSection, HomeDashboardSettingsRepository
} from '../../data/repository/HomeDashboardSettingsRepository';
import {
  HomeDashboardSection, HomeReadingBook
} from '../../domain/model/HomeDashboard';
import { HomeRecentBookRow } from '../../data/entities/HomeRecentBookRow';
import { HomeDashboardGateway } from '../../domain/gateway/HomeDashboardGateway';
import { ReadRecordDao } from '../../data/dao/ReadRecordDao';
import { appContainer } from '../AppContainer';
import { appContext } from '../AppContext';

/** 领域枚举 → 本地驼峰联合。 */
function toLocalSections(sections: HomeDashboardSection[]): LocalHomeDashboardSection[] {
  const result: LocalHomeDashboardSection[] = [];
  for (const section of sections) {
    switch (section) {
      case HomeDashboardSection.RecentBook:
        result.push('recentBook');
        break;
      case HomeDashboardSection.TotalReadBooks:
        result.push('totalBooks');
        break;
      case HomeDashboardSection.TotalReadTime:
        result.push('totalTime');
        break;
      case HomeDashboardSection.RecentBooks:
        result.push('recentBooks');
        break;
      case HomeDashboardSection.DailyGoal:
        result.push('dailyGoal');
        break;
      case HomeDashboardSection.WebDavBackup:
        result.push('backup');
        break;
      default:
        break;
    }
  }
  return result;
}

/** 本地驼峰联合 → 领域枚举。 */
function toDomainSections(sections: LocalHomeDashboardSection[]): HomeDashboardSection[] {
  const result: HomeDashboardSection[] = [];
  for (const section of sections) {
    switch (section) {
      case 'recentBook':
        result.push(HomeDashboardSection.RecentBook);
        break;
      case 'totalBooks':
        result.push(HomeDashboardSection.TotalReadBooks);
        break;
      case 'totalTime':
        result.push(HomeDashboardSection.TotalReadTime);
        break;
      case 'recentBooks':
        result.push(HomeDashboardSection.RecentBooks);
        break;
      case 'dailyGoal':
        result.push(HomeDashboardSection.DailyGoal);
        break;
      case 'backup':
        result.push(HomeDashboardSection.WebDavBackup);
        break;
      default:
        break;
    }
  }
  return result;
}

export class HomeDashboardGatewayImpl implements HomeDashboardGateway {
  async observeTotalReadBooks(): Promise<number> {
    return ReadRecordDao.observeTotalReadBookCount(appContext());
  }

  /** 上游 `getTotalReadTime().map { it ?: 0L }`。 */
  async observeTotalReadTime(): Promise<number> {
    const total: number | undefined = await ReadRecordDao.getTotalReadTime(appContext());
    return total !== undefined ? total : 0;
  }

  /** 上游 `observeReadTimeByDate(date).map { it ?: 0L }`。 */
  async observeReadTime(date: string): Promise<number> {
    const value: number | undefined = await ReadRecordDao.observeReadTimeByDate(appContext(), date);
    return value !== undefined ? value : 0;
  }

  async observeRecentBooks(limit: number): Promise<HomeReadingBook[]> {
    const rows: HomeRecentBookRow[] = await ReadRecordDao.observeRecentHomeBooks(appContext(), limit);
    return rows.map((row: HomeRecentBookRow): HomeReadingBook => toHomeReadingBook(row));
  }

  async observeDailyGoal(defaultValue: number): Promise<number> {
    return appContainer().homeDashboardSettings.loadReadingGoal(appContext(), defaultValue);
  }

  async observeSelectedSourceSetUrl(): Promise<string | undefined> {
    return appContainer().homeDashboardSettings.loadSelectedSourceSetUrl(appContext());
  }

  async observeVisibleSections(): Promise<HomeDashboardSection[]> {
    const local: LocalHomeDashboardSection[] =
      await appContainer().homeDashboardSettings.load(appContext());
    return toDomainSections(local);
  }

  async updateDailyGoal(minutes: number): Promise<void> {
    await appContainer().homeDashboardSettings.saveReadingGoal(appContext(), minutes);
  }

  async updateSelectedSourceSetUrl(sourceUrl: string): Promise<void> {
    await appContainer().homeDashboardSettings.saveSelectedSourceSetUrl(appContext(), sourceUrl);
  }

  async updateVisibleSections(sections: HomeDashboardSection[]): Promise<void> {
    const repo: HomeDashboardSettingsRepository = appContainer().homeDashboardSettings;
    await repo.save(appContext(), toLocalSections(sections));
  }
}

/** 上游 `HomeDashboardRepository.observeRecentBooks` 里的行映射，逐字照抄。 */
function toHomeReadingBook(row: HomeRecentBookRow): HomeReadingBook {
  const coverPath: string | undefined = (row.customCoverUrl === null || row.customCoverUrl.length === 0)
    ? (row.coverUrl !== null ? row.coverUrl : undefined)
    : row.customCoverUrl;
  let chapterProgress: number | undefined = undefined;
  if (row.totalChapterNum !== null && row.totalChapterNum > 0 && row.chapterIndex !== null) {
    const index: number = Math.min(Math.max(row.chapterIndex + 1, 0), row.totalChapterNum);
    chapterProgress = index / row.totalChapterNum;
  }
  return {
    bookUrl: row.bookUrl !== null ? row.bookUrl : undefined,
    name: row.recordName,
    author: row.recordAuthor,
    origin: row.origin !== null ? row.origin : undefined,
    coverPath: coverPath,
    chapterTitle: row.chapterTitle !== null ? row.chapterTitle : undefined,
    chapterProgress: chapterProgress
  };
}
