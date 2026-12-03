/**
 * 由上游 `ChangeSourceSettings.kt` 逐条转换（见 tmp/_d_modelgen.py 的转换规则）。
 */

export interface ChangeSourceSettings {
  searchScope?: string;
  checkAuthor?: boolean;
  loadInfo?: boolean;
  loadToc?: boolean;
  loadWordCount?: boolean;
  migrateChapters?: boolean;
  migrateReadingProgress?: boolean;
  migrateGroup?: boolean;
  migrateCover?: boolean;
  migrateCategory?: boolean;
  migrateRemark?: boolean;
  migrateAuthor?: boolean;
  migrateReadConfig?: boolean;
  deleteDownloadedChapters?: boolean;
}
