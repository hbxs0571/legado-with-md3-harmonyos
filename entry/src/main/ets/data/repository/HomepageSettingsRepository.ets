import { AppSettingsStore, SettingsValue } from '../local/AppSettingsStore';
import { HomepageSettings } from '../../domain/model/settings/HomepageSettings';

/**
 * 首页设置（对应上游 `data/repository/HomepageSettingsRepository.kt:14-29`）。
 *
 * 上游只有一个字段 `hiddenSourceUrlsJson`，键名是文件内的私有常量
 * `HOMEPAGE_SOURCE_HIDDEN = "homepageSourceHidden"`（不在 `PreferKey` 里）。
 * `setHiddenSourceUrlsJson` 用的是 `AppConfigStore.putAll`（异步不等待），
 * 与其它设置类的 `update(transform)` 形状不同，这里保持分开的两个入口。
 */

const KEY_HOMEPAGE_SOURCE_HIDDEN: string = 'homepageSourceHidden';

export function defaultHomepageSettings(): HomepageSettings {
  return {
    hiddenSourceUrlsJson: ''
  };
}

/** 上游 `Preferences.toHomepageSettings()` 的等价物。 */
export function homepageSettingsFromValues(values: Map<string, SettingsValue>): HomepageSettings {
  return {
    hiddenSourceUrlsJson: AppSettingsStore.readString(values, KEY_HOMEPAGE_SOURCE_HIDDEN, '')
  };
}

export class HomepageSettingsRepository {
  current(): HomepageSettings {
    return homepageSettingsFromValues(AppSettingsStore.current());
  }

  async load(context: Context): Promise<HomepageSettings> {
    await AppSettingsStore.load(context);
    return this.current();
  }

  /** 上游 `setHiddenSourceUrlsJson(value)`：`AppConfigStore.putAll(mapOf(HOMEPAGE_SOURCE_HIDDEN to value))`。 */
  async setHiddenSourceUrlsJson(context: Context, value: string): Promise<void> {
    await AppSettingsStore.update(context, (values: Map<string, SettingsValue>) => {
      values.set(KEY_HOMEPAGE_SOURCE_HIDDEN, value);
      return values;
    });
  }
}
