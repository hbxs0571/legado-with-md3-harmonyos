import { AppSettingsStore, SettingsValue } from '../local/AppSettingsStore';
import { CheckSourceSettings } from '../../domain/gateway/CheckSourceSettingsGateway';

/**
 * 书源校验设置（对应上游 `data/repository/CheckSourceSettingsRepository.kt`）。
 *
 * 两处与其它设置类不同：
 * ①`update(settings)` 是**直接传值**，不是 `update(transform)`；
 * ②上游有两条硬校验 `require(settings.timeoutMillis > 0L)`、
 *   `require(settings.checkSearch || settings.checkDiscovery)`，本地同样在写库前抛错。
 *
 * 键名照抄上游 `LocalPreferences.kt:73-78` 的 `CHECK_SOURCE_*`。
 */

const KEY_CHECK_SOURCE_TIMEOUT: string = 'checkSourceTimeout';
const KEY_CHECK_SOURCE_SEARCH: string = 'checkSearch';
const KEY_CHECK_SOURCE_DISCOVERY: string = 'checkDiscovery';
const KEY_CHECK_SOURCE_INFO: string = 'checkInfo';
const KEY_CHECK_SOURCE_CATEGORY: string = 'checkCategory';
const KEY_CHECK_SOURCE_CONTENT: string = 'checkContent';

/** 上游默认值：超时 180 秒，五项全开。 */
export function defaultCheckSourceSettings(): CheckSourceSettings {
  return {
    timeoutMillis: 180000,
    checkSearch: true,
    checkDiscovery: true,
    checkInfo: true,
    checkCategory: true,
    checkContent: true
  };
}

/** 上游 `Preferences.toSettings()` 的等价物。 */
export function checkSourceSettingsFromValues(values: Map<string, SettingsValue>): CheckSourceSettings {
  const d = defaultCheckSourceSettings();
  return {
    timeoutMillis: AppSettingsStore.readInt(values, KEY_CHECK_SOURCE_TIMEOUT, d.timeoutMillis as number),
    checkSearch: AppSettingsStore.readBoolean(values, KEY_CHECK_SOURCE_SEARCH, d.checkSearch as boolean),
    checkDiscovery: AppSettingsStore.readBoolean(values, KEY_CHECK_SOURCE_DISCOVERY, d.checkDiscovery as boolean),
    checkInfo: AppSettingsStore.readBoolean(values, KEY_CHECK_SOURCE_INFO, d.checkInfo as boolean),
    checkCategory: AppSettingsStore.readBoolean(values, KEY_CHECK_SOURCE_CATEGORY, d.checkCategory as boolean),
    checkContent: AppSettingsStore.readBoolean(values, KEY_CHECK_SOURCE_CONTENT, d.checkContent as boolean)
  };
}

export class CheckSourceSettingsRepository {
  current(): CheckSourceSettings {
    return checkSourceSettingsFromValues(AppSettingsStore.current());
  }

  async load(context: Context): Promise<CheckSourceSettings> {
    await AppSettingsStore.load(context);
    return this.current();
  }

  /** 上游 `update(settings)`：直接传值 + 两条 `require` 校验 + `putAllAndAwait`。 */
  async update(context: Context, settings: CheckSourceSettings): Promise<void> {
    const d = defaultCheckSourceSettings();
    const timeoutMillis = settings.timeoutMillis ?? (d.timeoutMillis as number);
    const checkSearch = settings.checkSearch ?? (d.checkSearch as boolean);
    const checkDiscovery = settings.checkDiscovery ?? (d.checkDiscovery as boolean);
    if (timeoutMillis <= 0) {
      throw new Error('书源校验超时必须大于 0');
    }
    if (!checkSearch && !checkDiscovery) {
      throw new Error('书源校验至少要勾选搜索或发现');
    }
    await AppSettingsStore.update(context, (values: Map<string, SettingsValue>) => {
      values.set(KEY_CHECK_SOURCE_TIMEOUT, timeoutMillis);
      values.set(KEY_CHECK_SOURCE_SEARCH, checkSearch);
      values.set(KEY_CHECK_SOURCE_DISCOVERY, checkDiscovery);
      values.set(KEY_CHECK_SOURCE_INFO, settings.checkInfo ?? (d.checkInfo as boolean));
      values.set(KEY_CHECK_SOURCE_CATEGORY, settings.checkCategory ?? (d.checkCategory as boolean));
      values.set(KEY_CHECK_SOURCE_CONTENT, settings.checkContent ?? (d.checkContent as boolean));
      return values;
    });
  }
}
