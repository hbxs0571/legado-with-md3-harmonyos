import { AppSettingsStore, SettingsValue } from '../local/AppSettingsStore';
import { BackupSettings } from '../../domain/model/settings/BackupSettings';

/**
 * 备份设置（对应上游 `FeatureSettingsRepositories.kt:134-149` 的
 * `BackupSettingsRepository` 与同文件 `toBackupSettings` / `toPrefMap`）。
 *
 * 键名与本地已有的 `lib/WebDavConfig.ets` 里的 `WebDavSettings` 有重叠（WebDAV 地址、
 * 账号、密码、目录），但那是本地自建的 `legado_webdav_settings` 库，上游把这四项放在
 * 统一的 `settings` 库里。这里照上游落位；旧库的数据迁移留到专门批次。
 */

const KEY_WEB_DAV_URL: string = 'web_dav_url';
const KEY_WEB_DAV_ACCOUNT: string = 'web_dav_account';
const KEY_WEB_DAV_PASSWORD: string = 'web_dav_password';
const KEY_WEB_DAV_DIR: string = 'webDavDir';
const KEY_WEB_DAV_DEVICE_NAME: string = 'webDavDeviceName';
const KEY_SYNC_BOOK_PROGRESS: string = 'syncBookProgress';
const KEY_SYNC_BOOK_PROGRESS_PLUS: string = 'syncBookProgressPlus';
const KEY_AUTO_CHECK_NEW_BACKUP: string = 'autoCheckNewBackup';
const KEY_ONLY_LATEST_BACKUP: string = 'onlyLatestBackup';
const KEY_BACKUP_SYNC_MODE: string = 'backupSyncMode';
const KEY_BACKUP_PATH: string = 'backupUri';

export function defaultBackupSettings(): BackupSettings {
  return {
    webDavUrl: '',
    webDavAccount: '',
    webDavPassword: '',
    webDavDir: 'legado',
    webDavDeviceName: '',
    syncBookProgress: true,
    syncBookProgressPlus: false,
    autoCheckNewBackup: true,
    onlyLatestBackup: true,
    backupSyncMode: 'both',
    backupPath: undefined
  };
}

/** 上游 `Preferences.toBackupSettings()` 的等价物。 */
export function backupSettingsFromValues(values: Map<string, SettingsValue>): BackupSettings {
  const defaults = defaultBackupSettings();
  return {
    webDavUrl: AppSettingsStore.readString(values, KEY_WEB_DAV_URL, defaults.webDavUrl as string),
    webDavAccount: AppSettingsStore.readString(values, KEY_WEB_DAV_ACCOUNT, defaults.webDavAccount as string),
    webDavPassword: AppSettingsStore.readString(values, KEY_WEB_DAV_PASSWORD, defaults.webDavPassword as string),
    webDavDir: AppSettingsStore.readString(values, KEY_WEB_DAV_DIR, defaults.webDavDir as string),
    webDavDeviceName: AppSettingsStore.readString(
      values, KEY_WEB_DAV_DEVICE_NAME, defaults.webDavDeviceName as string),
    syncBookProgress: AppSettingsStore.readBoolean(
      values, KEY_SYNC_BOOK_PROGRESS, defaults.syncBookProgress as boolean),
    syncBookProgressPlus: AppSettingsStore.readBoolean(
      values, KEY_SYNC_BOOK_PROGRESS_PLUS, defaults.syncBookProgressPlus as boolean),
    autoCheckNewBackup: AppSettingsStore.readBoolean(
      values, KEY_AUTO_CHECK_NEW_BACKUP, defaults.autoCheckNewBackup as boolean),
    onlyLatestBackup: AppSettingsStore.readBoolean(
      values, KEY_ONLY_LATEST_BACKUP, defaults.onlyLatestBackup as boolean),
    backupSyncMode: AppSettingsStore.readString(
      values, KEY_BACKUP_SYNC_MODE, defaults.backupSyncMode as string),
    backupPath: AppSettingsStore.readNullableString(values, KEY_BACKUP_PATH)
  };
}

/** 上游 `BackupSettings.toPrefMap()` 的等价物。 */
export function backupSettingsToValues(settings: BackupSettings): Map<string, SettingsValue> {
  const defaults = defaultBackupSettings();
  const values: Map<string, SettingsValue> = new Map<string, SettingsValue>();
  values.set(KEY_WEB_DAV_URL, settings.webDavUrl ?? (defaults.webDavUrl as string));
  values.set(KEY_WEB_DAV_ACCOUNT, settings.webDavAccount ?? (defaults.webDavAccount as string));
  values.set(KEY_WEB_DAV_PASSWORD, settings.webDavPassword ?? (defaults.webDavPassword as string));
  values.set(KEY_WEB_DAV_DIR, settings.webDavDir ?? (defaults.webDavDir as string));
  values.set(KEY_WEB_DAV_DEVICE_NAME, settings.webDavDeviceName ?? (defaults.webDavDeviceName as string));
  values.set(KEY_SYNC_BOOK_PROGRESS, settings.syncBookProgress ?? (defaults.syncBookProgress as boolean));
  values.set(KEY_SYNC_BOOK_PROGRESS_PLUS, settings.syncBookProgressPlus ?? (defaults.syncBookProgressPlus as boolean));
  values.set(KEY_AUTO_CHECK_NEW_BACKUP, settings.autoCheckNewBackup ?? (defaults.autoCheckNewBackup as boolean));
  values.set(KEY_ONLY_LATEST_BACKUP, settings.onlyLatestBackup ?? (defaults.onlyLatestBackup as boolean));
  values.set(KEY_BACKUP_SYNC_MODE, settings.backupSyncMode ?? (defaults.backupSyncMode as string));
  // backupPath 上游是可空字段，未设置时保持未设置（不写空串，否则会与「未选择」混淆）。
  if (settings.backupPath !== undefined) {
    values.set(KEY_BACKUP_PATH, settings.backupPath);
  }
  return values;
}

export class BackupSettingsRepository {
  current(): BackupSettings {
    return backupSettingsFromValues(AppSettingsStore.current());
  }

  async load(context: Context): Promise<BackupSettings> {
    await AppSettingsStore.load(context);
    return this.current();
  }

  async update(
    context: Context,
    transform: (value: BackupSettings) => BackupSettings
  ): Promise<void> {
    await AppSettingsStore.update(context, (values: Map<string, SettingsValue>) => {
      const current = backupSettingsFromValues(values);
      return backupSettingsToValues(transform(current));
    });
  }
}
