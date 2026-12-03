/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/CheckSourceSettingsGateway.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 */

export interface CheckSourceSettings {
  timeoutMillis?: number;
  checkSearch?: boolean;
  checkDiscovery?: boolean;
  checkInfo?: boolean;
  checkCategory?: boolean;
  checkContent?: boolean;
}

export interface CheckSourceSettingsGateway {
  readonly currentSettings: CheckSourceSettings;
  readonly settings: Promise<CheckSourceSettings>;
  update(settings: CheckSourceSettings): Promise<void>;
}
