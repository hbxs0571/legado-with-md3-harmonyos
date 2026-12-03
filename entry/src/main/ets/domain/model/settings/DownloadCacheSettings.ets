/**
 * 由上游 `DownloadCacheSettings.kt` 逐条转换（见 tmp/_d_modelgen.py 的转换规则）。
 */

export interface DownloadCacheSettings {
  bitmapCacheSize?: number;
  imageRetainNum?: number;
  preDownloadNum?: number;
  preDownloadNumPrev?: number;
  threadCount?: number;
  cacheBookThreadCount?: number;
  userAgent?: string;
  cronetEnabled?: boolean;
}
