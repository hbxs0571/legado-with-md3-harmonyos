import { preferences } from '@kit.ArkData';

/**
 * 统一设置存储（对应上游 `AppConfigStore` + `Context.dataStore`）。
 *
 * 上游把全部设置放在同一个 DataStore（`SettingsRepository.kt:30` 的
 * `preferencesDataStore(name = "settings")`）里，键名由 `constant/PreferKey.kt` 统一
 * 定义，读写都走 `AppConfigStore.putAll` / `putAllAndAwait` / `atomicUpdate`。
 *
 * 本地此前的设置是「一域一库」（`legado_lab` / `legado_cover_settings` /
 * `legado_other_settings` …，共 30 个库），与上游的单一 `settings` 库不是同一形状。
 * 本文件补上上游那个统一库：库名同为 `settings`，键名照抄 `PreferKey`，语义对齐
 * `AppConfigStore.atomicUpdate`（读快照 → transform → 差量写回，全部在同一临界区内）。
 *
 * 已经落在旧库里的数据不动（改库名会丢用户设置），迁移留到专门批次；新设置一律写这里。
 */
export type SettingsValue = string | number | boolean;

export class AppSettingsStore {
  /** 与上游 `SettingsRepository.kt:30` 的 `name = "settings"` 一致。 */
  private static readonly PREFERENCE_NAME: string = 'settings';
  /** 上游 `App.onCreate` 首行 `runBlocking { AppConfigStore.init(this) }` 的等价物。 */
  private static loaded: boolean = false;
  private static snapshot: Map<string, SettingsValue> = new Map<string, SettingsValue>();

  /** 从磁盘读一次全量快照进内存；重复调用是廉价的空转。 */
  static async load(context: Context): Promise<void> {
    if (AppSettingsStore.loaded) {
      return;
    }
    const next: Map<string, SettingsValue> = new Map<string, SettingsValue>();
    try {
      const store = await preferences.getPreferences(context, AppSettingsStore.PREFERENCE_NAME);
      const all = store.getAllSync();
      const keys = Object.keys(all);
      for (const key of keys) {
        const value = (all as Record<string, Object>)[key];
        if (typeof value === 'string' || typeof value === 'number' || typeof value === 'boolean') {
          next.set(key, value);
        }
      }
    } catch (error) {
      console.error(`统一设置读取失败：${error instanceof Error ? error.message : String(error)}`);
    }
    AppSettingsStore.snapshot = next;
    AppSettingsStore.loaded = true;
  }

  /** 同步取当前快照；未 load 过时给空表（调用方按各自的默认值兜底）。 */
  static current(): Map<string, SettingsValue> {
    return AppSettingsStore.snapshot;
  }

  static getString(key: string, fallback: string): string {
    const value = AppSettingsStore.snapshot.get(key);
    return typeof value === 'string' ? value : fallback;
  }

  static getInt(key: string, fallback: number): number {
    const value = AppSettingsStore.snapshot.get(key);
    if (typeof value === 'number') {
      return Math.trunc(value);
    }
    return fallback;
  }

  static getFloat(key: string, fallback: number): number {
    const value = AppSettingsStore.snapshot.get(key);
    return typeof value === 'number' ? value : fallback;
  }

  static getBoolean(key: string, fallback: boolean): boolean {
    const value = AppSettingsStore.snapshot.get(key);
    return typeof value === 'boolean' ? value : fallback;
  }

  // ---- 给定快照的读取器：对应上游 `compatDsInt` / `compatDsBoolean` / `compatDsString`。
  // 上游这几个函数都接收 `Preferences` 快照作隐式接收者，本地显式传 Map。

  static readInt(values: Map<string, SettingsValue>, key: string, fallback: number): number {
    const value = values.get(key);
    return typeof value === 'number' ? Math.trunc(value) : fallback;
  }

  static readFloat(values: Map<string, SettingsValue>, key: string, fallback: number): number {
    const value = values.get(key);
    return typeof value === 'number' ? value : fallback;
  }

  static readBoolean(values: Map<string, SettingsValue>, key: string, fallback: boolean): boolean {
    const value = values.get(key);
    return typeof value === 'boolean' ? value : fallback;
  }

  static readString(values: Map<string, SettingsValue>, key: string, fallback: string): string {
    const value = values.get(key);
    return typeof value === 'string' ? value : fallback;
  }

  /** 对应上游 `compatDsString(key)`（不 orEmpty），未设置时返回 undefined。 */
  static readNullableString(values: Map<string, SettingsValue>, key: string): string | undefined {
    const value = values.get(key);
    return typeof value === 'string' ? value : undefined;
  }

  /**
   * 上游 `atomicUpdate(read, toPrefMap, transform)` 的等价物。
   *
   * 上游要求 `transform` 是纯计算、快速、不挂起；这里同样只接受同步函数，
   * 差量写回在一次 `flush` 里完成，失败时内存快照不变（等价上游回滚 overlay）。
   */
  static async update(
    context: Context,
    transform: (values: Map<string, SettingsValue>) => Map<string, SettingsValue>
  ): Promise<void> {
    await AppSettingsStore.load(context);
    const before = AppSettingsStore.snapshot;
    const after = transform(new Map<string, SettingsValue>(before));
    const changed: Map<string, SettingsValue> = new Map<string, SettingsValue>();
    after.forEach((value: SettingsValue, key: string) => {
      const old = before.get(key);
      if (old !== value) {
        changed.set(key, value);
      }
    });
    if (changed.size === 0) {
      AppSettingsStore.snapshot = after;
      return;
    }
    try {
      const store = await preferences.getPreferences(context, AppSettingsStore.PREFERENCE_NAME);
      changed.forEach((value: SettingsValue, key: string) => {
        store.putSync(key, value);
      });
      await store.flush();
    } catch (error) {
      // 写失败时保留旧快照，与上游「回滚 overlay 并抛出」同义。
      console.error(`统一设置写入失败：${error instanceof Error ? error.message : String(error)}`);
      throw error as Error;
    }
    AppSettingsStore.snapshot = after;
  }

  /** 测试与「恢复出厂」用：清掉内存快照，下次 load 重新读盘。 */
  static reset(): void {
    AppSettingsStore.loaded = false;
    AppSettingsStore.snapshot = new Map<string, SettingsValue>();
  }
}
