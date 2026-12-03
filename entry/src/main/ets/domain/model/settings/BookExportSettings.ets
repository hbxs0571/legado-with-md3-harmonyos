/**
 * 由上游 `BookExportSettings.kt` 逐条转换（见 tmp/_d_modelgen.py 的转换规则）。
 */

export interface BookExportSettings {
  bookExportFileName?: string | undefined;
  episodeExportFileName?: string;
  exportCharset?: string;
  exportUseReplace?: boolean;
  exportToWebDav?: boolean;
  exportNoChapterName?: boolean;
  enableCustomExport?: boolean;
  exportType?: number;
  exportPictureFile?: boolean;
  parallelExportBook?: boolean;
}
