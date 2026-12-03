/**
 * 由上游 `OtherSettings.kt` 逐条转换（见 tmp/_d_modelgen.py 的转换规则）。
 */

export interface OtherSettings {
  updateToVariant?: string;
  autoCheckUpdateOnStart?: boolean;
  webServiceAutoStart?: boolean;
  autoRefresh?: boolean;
  defaultToRead?: boolean;
  notificationsPost?: boolean;
  ignoreBatteryPermission?: boolean;
  firebaseEnable?: boolean;
  defaultBookTreeUri?: string | undefined;
  antiAlias?: boolean;
  replaceEnableDefault?: boolean;
  autoClearExpired?: boolean;
  showAddToShelfAlert?: boolean;
  showMangaUi?: boolean;
  webServiceWakeLock?: boolean;
  sourceEditMaxLine?: number;
  webPort?: number;
  processText?: boolean;
  recordLog?: boolean;
  recordHeapDump?: boolean;
  audioPlayUseWakeLock?: boolean;
  importKeepName?: boolean;
  importKeepGroup?: boolean;
  importKeepEnable?: boolean;
  fontSort?: number;
  blockSourceBrowser?: boolean;
}
