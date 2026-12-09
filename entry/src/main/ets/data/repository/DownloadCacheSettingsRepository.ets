import { AppSettingsStore, SettingsValue } from '../local/AppSettingsStore';
import { DownloadCacheSettings } from '../../domain/model/settings/DownloadCacheSettings';

/**
 * 下载缓存设置（对应上游 `FeatureSettingsRepositories.kt:66-81` 的
 * `DownloadCacheSettingsRepository` 与同文件 `toDownloadCacheSettings` / `toPrefMap`）。
 *
 * 上游的 `update` 用的是 `AppConfigStore.atomicUpdateAndAwait`（其余设置类用
 * `atomicUpdate`），语义是「写入并等待落盘」，本地 `AppSettingsStore.update`
 * 本身已经 `await flush`，两者等价。
 */

/** 上游 `BuildConfig.Cronet_Main_Version`，取值见 `legado-with-MD3/gradle.properties:43` 的 `CronetMainVersion=128.0.0.0`。 */
export const CRONET_MAIN_VERSION: string = '128.0.0.0';

/** 上游 `toDownloadCacheSettings` 里 `userAgent` 为空时的回落值。 */
export const DEFAULT_DOWNLOAD_USER_AGENT: string =
  'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/' +
  CRONET_MAIN_VERSION + ' Safari/537.36';

/** 键名逐条照抄上游 `PreferKey`（`constant/PreferKey.kt`）。 */
const KEY_BITMAP_CACHE_SIZE: string = 'bitmapCacheSize';
const KEY_IMAGE_RETAIN_NUM: string = 'imageRetainNum';
const KEY_PRE_DOWNLOAD_NUM: string = 'preDownloadNum';
const KEY_PRE_DOWNLOAD_NUM_PREV: string = 'preDownloadNumPrev';
const KEY_THREAD_COUNT: string = 'threadCount';
const KEY_CACHE_BOOK_THREAD_COUNT: string = 'cacheBookThreadCount';
const KEY_USER_AGENT: string = 'userAgent';
const KEY_CRONET: string = 'Cronet';

/** 从给定快照读整数；对应上游 `compatDsInt(key) ?: default`。 */
function readInt(values: Map<string, SettingsValue>, key: string, fallback: number): number {
  const value = values.get(key);
  return typeof value === 'number' ? Math.trunc(value) : fallback;
}

/** 从给定快照读布尔；对应上游 `compatDsBoolean(key) ?: default`。 */
function readBoolean(values: Map<string, SettingsValue>, key: string, fallback: boolean): boolean {
  const value = values.get(key);
  return typeof value === 'boolean' ? value : fallback;
}

/** 上游 `toDownloadCacheSettings` 的默认值（字段全必填时用这份）。 */
export function defaultDownloadCacheSettings(): DownloadCacheSettings {
  return {
    bitmapCacheSize: 50,
    imageRetainNum: 0,
    preDownloadNum: 10,
    preDownloadNumPrev: 0,
    threadCount: 16,
    cacheBookThreadCount: 16,
    userAgent: DEFAULT_DOWNLOAD_USER_AGENT,
    cronetEnabled: false
  };
}

/** 上游 `Preferences.toDownloadCacheSettings()` 的等价物。 */
export function downloadCacheSettingsFromValues(values: Map<string, SettingsValue>): DownloadCacheSettings {
  const defaults = defaultDownloadCacheSettings();
  const rawUserAgent = values.get(KEY_USER_AGENT);
  const userAgent = typeof rawUserAgent === 'string' && rawUserAgent.length > 0
    ? rawUserAgent
    : (defaults.userAgent as string);
  return {
    bitmapCacheSize: readInt(values, KEY_BITMAP_CACHE_SIZE, defaults.bitmapCacheSize as number),
    imageRetainNum: readInt(values, KEY_IMAGE_RETAIN_NUM, defaults.imageRetainNum as number),
    preDownloadNum: readInt(values, KEY_PRE_DOWNLOAD_NUM, defaults.preDownloadNum as number),
    preDownloadNumPrev: readInt(values, KEY_PRE_DOWNLOAD_NUM_PREV, defaults.preDownloadNumPrev as number),
    threadCount: readInt(values, KEY_THREAD_COUNT, defaults.threadCount as number),
    cacheBookThreadCount: readInt(values, KEY_CACHE_BOOK_THREAD_COUNT, defaults.cacheBookThreadCount as number),
    userAgent: userAgent,
    cronetEnabled: readBoolean(values, KEY_CRONET, defaults.cronetEnabled as boolean)
  };
}

/** 上游 `DownloadCacheSettings.toPrefMap()` 的等价物。 */
export function downloadCacheSettingsToValues(settings: DownloadCacheSettings): Map<string, SettingsValue> {
  const defaults = defaultDownloadCacheSettings();
  const values: Map<string, SettingsValue> = new Map<string, SettingsValue>();
  values.set(KEY_BITMAP_CACHE_SIZE, settings.bitmapCacheSize ?? (defaults.bitmapCacheSize as number));
  values.set(KEY_IMAGE_RETAIN_NUM, settings.imageRetainNum ?? (defaults.imageRetainNum as number));
  values.set(KEY_PRE_DOWNLOAD_NUM, settings.preDownloadNum ?? (defaults.preDownloadNum as number));
  values.set(KEY_PRE_DOWNLOAD_NUM_PREV, settings.preDownloadNumPrev ?? (defaults.preDownloadNumPrev as number));
  values.set(KEY_THREAD_COUNT, settings.threadCount ?? (defaults.threadCount as number));
  values.set(KEY_CACHE_BOOK_THREAD_COUNT, settings.cacheBookThreadCount ?? (defaults.cacheBookThreadCount as number));
  values.set(KEY_USER_AGENT, settings.userAgent ?? (defaults.userAgent as string));
  values.set(KEY_CRONET, settings.cronetEnabled ?? (defaults.cronetEnabled as boolean));
  return values;
}

export class DownloadCacheSettingsRepository {
  /** 上游 `currentSettings`：同步取当前生效快照。 */
  current(): DownloadCacheSettings {
    return downloadCacheSettingsFromValues(AppSettingsStore.current());
  }

  /** 上游 `settings: Flow<X>`：本地无 Flow，一次性取全量。 */
  async load(context: Context): Promise<DownloadCacheSettings> {
    await AppSettingsStore.load(context);
    return this.current();
  }

  /** 上游 `atomicUpdateAndAwait(read, toPrefMap, transform)`：读快照 → transform → 整份写回。 */
  async update(
    context: Context,
    transform: (value: DownloadCacheSettings) => DownloadCacheSettings
  ): Promise<void> {
    await AppSettingsStore.update(context, (values: Map<string, SettingsValue>) => {
      const current = downloadCacheSettingsFromValues(values);
      return downloadCacheSettingsToValues(transform(current));
    });
  }
}
