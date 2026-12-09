import { AppSettingsStore, SettingsValue } from '../local/AppSettingsStore';
import { ImportBookSettings } from '../../domain/model/settings/ImportBookSettings';

/**
 * 导入书籍设置（对应上游 `ImportBookSettingsRepository.kt:15-35` 的
 * `ImportBookSettingsRepository` 与同文件 `toImportBookSettings` / `toPrefMap`）。
 */

const KEY_IMPORT_BOOK_PATH: string = 'importBookPath';
const KEY_BOOK_IMPORT_FILE_NAME: string = 'bookImportFileName';
const KEY_LOCAL_BOOK_IMPORT_SORT: string = 'localBookImportSort';
const KEY_REMOTE_SERVER_ID: string = 'remoteServerId';

export function defaultImportBookSettings(): ImportBookSettings {
  return {
    importBookPath: undefined,
    bookImportFileName: undefined,
    localBookImportSort: 0,
    remoteServerId: 0
  };
}

/** 上游 `Preferences.toImportBookSettings()` 的等价物。 */
export function importBookSettingsFromValues(values: Map<string, SettingsValue>): ImportBookSettings {
  const defaults = defaultImportBookSettings();
  return {
    importBookPath: AppSettingsStore.readNullableString(values, KEY_IMPORT_BOOK_PATH),
    bookImportFileName: AppSettingsStore.readNullableString(values, KEY_BOOK_IMPORT_FILE_NAME),
    localBookImportSort: AppSettingsStore.readInt(
      values, KEY_LOCAL_BOOK_IMPORT_SORT, defaults.localBookImportSort as number),
    // 上游用 compatDsLong，本地 number 即双精度，量级足够承载 serverId。
    remoteServerId: AppSettingsStore.readInt(values, KEY_REMOTE_SERVER_ID, defaults.remoteServerId as number)
  };
}

/** 上游 `ImportBookSettings.toPrefMap()` 的等价物。 */
export function importBookSettingsToValues(settings: ImportBookSettings): Map<string, SettingsValue> {
  const defaults = defaultImportBookSettings();
  const values: Map<string, SettingsValue> = new Map<string, SettingsValue>();
  // 两个可空路径字段：上游 toPrefMap 会把 null 写进去（等价「清除」），本地照做。
  values.set(KEY_IMPORT_BOOK_PATH, settings.importBookPath ?? '');
  values.set(KEY_BOOK_IMPORT_FILE_NAME, settings.bookImportFileName ?? '');
  values.set(KEY_LOCAL_BOOK_IMPORT_SORT, settings.localBookImportSort ?? (defaults.localBookImportSort as number));
  values.set(KEY_REMOTE_SERVER_ID, settings.remoteServerId ?? (defaults.remoteServerId as number));
  return values;
}

export class ImportBookSettingsRepository {
  current(): ImportBookSettings {
    return importBookSettingsFromValues(AppSettingsStore.current());
  }

  async load(context: Context): Promise<ImportBookSettings> {
    await AppSettingsStore.load(context);
    return this.current();
  }

  async update(
    context: Context,
    transform: (value: ImportBookSettings) => ImportBookSettings
  ): Promise<void> {
    await AppSettingsStore.update(context, (values: Map<string, SettingsValue>) => {
      const current = importBookSettingsFromValues(values);
      return importBookSettingsToValues(transform(current));
    });
  }
}
