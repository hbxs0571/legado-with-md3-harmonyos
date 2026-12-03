/**
 * 由上游 `BackupSettings.kt` 逐条转换（见 tmp/_d_modelgen.py 的转换规则）。
 */

export interface BackupSettings {
  webDavUrl?: string;
  webDavAccount?: string;
  webDavPassword?: string;
  webDavDir?: string;
  webDavDeviceName?: string;
  syncBookProgress?: boolean;
  syncBookProgressPlus?: boolean;
  autoCheckNewBackup?: boolean;
  onlyLatestBackup?: boolean;
  backupSyncMode?: string;
  backupPath?: string | undefined;
}
